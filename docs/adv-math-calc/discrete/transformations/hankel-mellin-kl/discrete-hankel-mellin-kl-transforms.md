Scope: Exhaustive catalog of discrete Hankel, Mellin and data-adaptive transforms and their inverses: the quasi-discrete Hankel transform on Bessel-zero grids (matrix, exact cases nu = +-1/2, measured orthogonality defect and accuracy, Hankel sampling theorem, Parseval weights), tables of zeros of J_nu and J_nu' with Fourier-Bessel and Dini series coefficients and norms, Ogata quadrature and FFTLog on logarithmic grids (Hamilton's parameters q and k0*r0, low-ringing condition, bias, wrap-around, unitary case, measured errors), the discrete Mellin transform by logarithmic resampling with exact Poisson aliasing, Mellin convolution on grids, Fourier-Mellin (log-polar) invariants and discrete scale/rotation registration, the discrete Karhunen-Loeve transform (derivation, optimality theorem, closed-form eigenstructure of AR(1) and Kac-Murdock-Szego matrices, DCT as asymptotic KLT), PCA and SVD transforms with Eckart-Young optimality, ICA, NMF and sparse-coding transforms with their identifiability and uniqueness statements, eigenstructure of Toeplitz, Hankel, circulant and Hilbert matrices with Szego theorems and Gray's circulant approximation, the discrete Zak and Weil-Brezin transforms, Slepian (DPSS) sequences with the tridiagonal commuting matrix, eigenvalue concentration tables, multitaper facts and the prolate spheroidal link, the discrete orthogonal polynomial transforms (Gram-Chebyshev, Krawtchouk, Charlier, Meixner, Hahn: weights, recurrences, norms, duality, fast and stable evaluation), and a part of advanced fallback and approximation methods (randomized, incremental and streaming SVD/PCA with error bounds, Nystrom and sketching, Lanczos and block Krylov, fast Hankel and special-function transforms, fast orthogonal-polynomial transforms, stable large-order Bessel zeros).

==================== QUASI-DISCRETE HANKEL TRANSFORM AND BESSEL-ZERO GRIDS ====================

Hankel convention and truncation to a disk:
Hankel pair used in this catalog: F(k) = integral(0..inf) f(r)*J_nu(k*r)*r dr and f(r) = integral(0..inf) F(k)*J_nu(k*r)*k dk for nu > -1 (self-reciprocal, no 2*pi factor); Plancherel: integral(0..inf) abs(f)**2 r dr = integral(0..inf) abs(F)**2 k dk
Two-dimensional link: for f(x,y) = f(r)*e**(i*nu*theta) the 2D Fourier transform with kernel e**(-i*k.x) is 2*pi*(-i)**nu*e**(i*nu*phi)*F(k) with F the order-nu transform above (nu = 0: F_2D(k) = 2*pi*F(k)); with the 2*pi*rho convention F_GSG(rho) = 2*pi*F(2*pi*rho)
Fourier-Bessel coefficients are Hankel samples: if f is supported in [0, R] and f(r) = sum_(m>=1) c_m*J_nu(j_(nu,m)*r/R) then F(j_(nu,m)/R) = (R**2/2)*J_(nu+1)(j_(nu,m))**2*c_m (exact, from the orthogonality integral of J_nu on the zero grid)
Fourier-Bessel Parseval (exact): for f supported in [0, R], integral(0..R) f(r)**2 r dr = (2/R**2)*sum_(m>=1) F(j_(nu,m)/R)**2/J_(nu+1)(j_(nu,m))**2; for f(r) = exp(-r**2/2), R = 8, nu = 0 and 40 terms: (2/R**2)*sum F**2/J_1**2 = 0.5000000000000001 versus integral exp(-r**2) r dr = 1/2 (verified)
Weights of the Parseval identity: w_m = 2/(R**2*J_(nu+1)(j_(nu,m))**2) -> pi*k_m/R as m -> inf because J_(nu+1)(j_(nu,m))**2 ~ 2/(pi*j_(nu,m)); the zero grid k_m = j_(nu,m)/R has spacing -> pi/R, so sum w_m*G(k_m) is a radial Riemann sum for integral G(k) k dk
Hankel sampling theorem (verified): if F(k) = 0 for k > K (and f is the order-nu transform of F) then f(r) = sum_(m>=1) f(j_(nu,m)/K)*2*j_(nu,m)*J_nu(K*r)/(J_(nu+1)(j_(nu,m))*(j_(nu,m)**2 - K**2*r**2)); test nu = 0, K = 1, f = 2*J_2(r)/r**2 (F = 1 - k**2): r = 0.7 exact 0.239947, partial sums 5/10/30 terms 0.239783/0.239924/0.239946; r = 2.3 exact 0.156489, 0.156479/0.156488/0.1564894
Hankel sampling nodes: the nodes are j_(nu,m)/K (nonuniform, spacing -> pi/K) so a Hankel-bandlimited function is determined by samples on the zero grid; the Shannon case nu = +-1/2 recovers uniform sampling with spacing pi/K of the sine/cosine transforms (nu = 1/2: nodes m*pi/K)

Quasi-discrete Hankel transform (Guizar-Sicairos and Gutierrez-Vega 2004; Yu, Zhang and others for the symmetric form):
QDHT grids: r_m = j_(nu,m)*R/S and k_m = j_(nu,m)/R for m = 1..N with S = j_(nu,N+1) (nu > -1); the outer radius R and the cutoff k_max = S/R are linked, so R*k_max = S = j_(nu,N+1) ~ (N + nu/2 + 3/4)*pi
QDHT matrix: T_mn = 2*J_nu(j_(nu,m)*j_(nu,n)/S)/(S*abs(J_(nu+1)(j_(nu,m)))*abs(J_(nu+1)(j_(nu,n)))), m, n = 1..N; T is exactly symmetric (T = T**T) for every nu > -1 (verified, entries equal to the last bit)
QDHT forward transform: F(k_m) = (R**2/S)*abs(J_(nu+1)(j_(nu,m)))*sum_(n=1..N) T_mn*f(r_n)/abs(J_(nu+1)(j_(nu,n))) (approximation to the order-nu Hankel transform of a function supported in [0, R] and bandlimited to k_max)
QDHT inverse transform: f(r_m)/abs(J_(nu+1)(j_(nu,m))) = (S/R**2)*sum_n T_mn*F(k_n)/abs(J_(nu+1)(j_(nu,n))); the same matrix T serves both directions (symmetric and involutory up to a measured defect)
Derivation: f on [0, R] = sum_n c_n*J_nu(j_(nu,n)*r/R) with c_n = 2*F(k_n)/(R**2*J_(nu+1)(j_(nu,n))**2); evaluating at r_m = j_(nu,m)*R/S gives f(r_m) = sum_n c_n*J_nu(j_(nu,m)*j_(nu,n)/S), truncated at n = N because F(k) is assumed zero beyond k_N+1 = S/R
Exact case nu = 1/2 (verified to 1e-15): T_mn = sqrt(2/(N+1))*sin(pi*m*n/(N+1)), the orthonormal DST-I, with r_m = m*R/(N+1) and k_m = m*pi/R; T**2 = I exactly, so the QDHT of order 1/2 is the sine transform pair on a uniform grid (see the DST catalog)
Exact case nu = -1/2 (verified to 1e-15): T_mn = sqrt(2/(N+1/2))*cos(pi*(m - 1/2)*(n - 1/2)/(N + 1/2)), the orthonormal cosine transform with half-integer shifts and denominator N + 1/2 (DCT-VIII form in the real trigonometric catalog), nodes r_m = (m - 1/2)*R/(N + 1/2); T**2 = I exactly
Explicit matrix N = 3, nu = 0 (S = j_(0,4) = 11.791534439): T has rows (0.592049, 0.679211, 0.433762), (0.679211, -0.130842, -0.722185), (0.433762, -0.722185, 0.538788); eigenvalues 0.9999999988, 0.9999954324, -0.9999998011 (computed)
Orthogonality is exact only for nu = +-1/2: for other orders T is symmetric with eigenvalues close to +-1 but T**2 differs from I; this corrects the common statement that the QDHT matrix is exactly its own inverse

| nu and N | max abs(T**2 - I) (QDHT matrix computed with 60-digit Bessel evaluation) |
|---|---|
| **Orthogonality defect of T** | |
| nu = 0, N = 4 / 8 / 16 | 3.89e-6 / 7.20e-7 / 1.08e-7 |
| nu = 1, N = 4 / 8 / 16 | 9.05e-6 / 1.85e-6 / 2.97e-7 |
| nu = 2, N = 4 / 8 / 16 | 3.63e-5 / 8.01e-6 / 1.37e-6 |
| nu = 1/2 and nu = -1/2, N = 4 / 8 / 16 | below 1e-15 (exact orthogonality) |

| nu, N | max error of the QDHT of exp(-r**2/2) (nu = 0, F = exp(-k**2/2)) and r*exp(-r**2/2) (nu = 1, F = k*exp(-k**2/2)) at the nodes k_m, R = 8 (computed) |
|---|---|
| **Accuracy versus N (spectral convergence, f(R) = 3e-14)** | |
| nu = 0, N = 8 / 12 / 16 / 20 | 7.3e-4 / 5.0e-7 / 3.0e-11 / 3.3e-16 |
| nu = 1, N = 8 / 12 / 16 / 20 | 1.4e-3 / 9.6e-7 / 5.4e-11 / 2.4e-15 |
Accuracy law (measured): the error is below the neglected spectral tail F(S/R) = exp(-(S/R)**2/2), with S/R = 3.437, 5.007, 6.578, 8.149 and F(S/R) = 2.7e-3, 3.6e-6, 4.0e-10, 3.8e-15 for nu = 0 and N = 8, 12, 16, 20 (measured errors 7.3e-4, 5.0e-7, 3.0e-11, 3.3e-16: ratios 0.27, 0.14, 0.075 and roundoff-limited at N = 20)
Grid geometry: the nodes r_m = j_(nu,m)*R/S are asymptotically uniform with spacing pi*R/S = pi/k_max (the Nyquist spacing of the bandlimit k_max = S/R), the first node r_1 = j_(nu,1)*R/S is positive so r = 0 is never a node
Aliasing statement: values of F above k_max are folded into the transform because the matrix assumes a finite Fourier-Bessel series; unlike the DFT the folding is not periodic but is controlled by the decay of the Bessel coefficients (algebraic m**(-1/2) if f(R) != 0, m**(-5/2) if f(R) = 0 smooth)
Cost: O(N**2) per transform with a precomputed N x N matrix (one matrix-vector product), storage N**2; no fast (FFT) algorithm exists for the exact QDHT, see the fallback part for FFTLog and the Hale-Townsend fast Hankel transform

Other discrete Hankel matrices and variants:
Baddour-Chouinard discrete Hankel transform (2015): uses the discrete orthogonality of J_nu on the zero grid with S = j_(nu,N) and a non-symmetric matrix Y_mn = (2/j_(nu,N))*J_nu(j_(nu,m)*j_(nu,n)/j_(nu,N))/J_(nu+1)(j_(nu,n))**2; rescaling the rows and columns by abs(J_(nu+1)(j_(nu,m))) gives a symmetric matrix of the same form as the QDHT T (with S = j_(nu,N))
Radial convolution on the QDHT grid: for order 0 the 2D convolution of radial functions f and g has Hankel transform 2*pi*F*G (continuous statement); on the grid apply the forward QDHT to f and g, multiply pointwise, divide by 1/(2*pi) factors as needed and apply the inverse QDHT, which is accurate only to the QDHT accuracy
Radial derivative and Laplacian in the QDHT domain: the radial Laplacian (1/r) d/dr (r d/dr) - nu**2/r**2 acts as multiplication by -k_m**2 on the Fourier-Bessel coefficients, so the radial Laplacian on the QDHT grid is approximated by the matrix T*diag(-k_m**2)*T up to the same scalings as the transform (used for beam propagation and axisymmetric Helmholtz solves)
Free-space propagation of an axisymmetric field: Fresnel/angular-spectrum propagation over distance z multiplies F(k_m) by exp(-i*z*k_m**2/(2*k0)) (paraxial) or exp(i*z*sqrt(k0**2 - k_m**2)) (angular spectrum), with the QDHT in place of the 2D FFT (O(N**2) versus O(N**2 log N) on the full Cartesian grid)
Hankel transform of non-integer order: the QDHT is defined for every nu > -1 (the zero grid exists), whereas the 2D Fourier route needs nu integer; for nu = 1/2 and nu = -1/2 the spherical-Bessel (3D radial) transforms reduce to DST/DCT-type transforms of r*f(r)
Three-dimensional radial transform: for f(r) in 3D, F(k) = (4*pi/k)*integral f(r)*sin(k*r)*r dr, i.e. 4*pi times a DST-I of r*f(r) divided by k (the nu = 1/2 QDHT), exactly on the grid r_m = m*R/(N+1), k_m = m*pi/R

==================== ZEROS OF BESSEL FUNCTIONS, FOURIER-BESSEL AND DINI SERIES ====================

Structure and asymptotics of the zeros of J_nu:
Zeros of J_nu: for nu > -1 all zeros of J_nu are real and simple, symmetric about the origin; j_(nu,m) denotes the m-th positive zero (m = 1, 2, ...) and the first zero satisfies j_(nu,1) > nu (j_(0,1) = 2.404825557695773)
Interlacing: j_(nu,m) < j_(nu+1,m) < j_(nu,m+1) for nu > -1 (verified for nu = 0 versus 1, m = 1..7), and j_(nu,m) increases with nu for every m
Spacing of zeros: j_(nu,m+1) - j_(nu,m) -> pi as m -> inf, from below when abs(nu) < 1/2 (nu = 0: 3.11525, 3.13365, 3.13781, 3.13938, ...) and from above when abs(nu) > 1/2 (nu = 1: 3.18388, 3.15788, 3.15022, ...; nu = 2: 3.28162, 3.20260, ...); for nu = +-1/2 the spacing is exactly pi
Closed forms: j_(1/2,m) = m*pi and j_(-1/2,m) = (m - 1/2)*pi (verified to 1e-30); J_(1/2)(x) = sqrt(2/(pi*x))*sin(x), J_(-1/2)(x) = sqrt(2/(pi*x))*cos(x); j_(3/2,m) are the positive roots of tan(x) = x
McMahon expansion (DLMF 10.21.19, verified against Newton-refined zeros): j_(nu,m) ~ beta - (mu - 1)/(8*beta) - 4*(mu - 1)*(7*mu - 31)/(3*(8*beta)**3) - 32*(mu - 1)*(83*mu**2 - 982*mu + 3779)/(15*(8*beta)**5) - ... with beta = (m + nu/2 - 1/4)*pi and mu = 4*nu**2; accurate for m >> nu
Rayleigh sums (verified by 200000-term sums with McMahon tail): sum_(m>=1) 1/j_(nu,m)**2 = 1/(4*(nu + 1)) and sum_(m>=1) 1/j_(nu,m)**4 = 1/(16*(nu + 1)**2*(nu + 2)) for nu > -1; nu = 0: 1/4 and 1/32; nu = 1: 1/8 and 1/192; nu = 2: 1/12 and 1/576
Hadamard product: J_nu(z) = ((z/2)**nu/Gamma(nu + 1))*prod_(m>=1) (1 - z**2/j_(nu,m)**2) for nu > -1; the Rayleigh sums are its logarithmic-derivative expansion at z = 0
Derivative at a zero: J_nu'(j_(nu,m)) = -J_(nu+1)(j_(nu,m)) = J_(nu-1)(j_(nu,m)) (verified to 1e-35 for nu = 0, 1, 2); the sign of J_(nu+1)(j_(nu,m)) is (-1)**(m+1) for nu > -1
Large-m size of the weights: J_(nu+1)(j_(nu,m))**2 ~ 2/(pi*j_(nu,m)) so the Fourier-Bessel norms behave like those of sine series with the frequency j_(nu,m) (nu = 0, m = 6: J_1**2 = 0.035243 versus 2/(pi*j) = 0.035229)
Counting function: the m-th zero is ~ (m + nu/2 - 1/4)*pi, so the number of zeros of J_nu in (0, x] is the integer part of x/pi - nu/2 + 1/4 + O(1/x) as x -> inf, which fixes the space-bandwidth number N = S/pi - nu/2 - 3/4 + O(1/S) of the QDHT with S = j_(nu,N+1)
Zeros of the derivative: j_(nu,m)' denotes the m-th positive zero of J_nu'(x) (nu > -1, m >= 1, for nu = 0 it is j_(1,m)); one has nu < j_(nu,1)' < j_(nu,1) for nu > 0 and j_(nu,m)' < j_(nu,m) < j_(nu,m+1)'
McMahon for derivative zeros (verified, nu = 1, 2, 3, m = 2, 4, 6): j_(nu,m)' ~ beta' - (mu + 3)/(8*beta') - 4*(7*mu**2 + 82*mu - 9)/(3*(8*beta')**3) - ... with beta' = (m + nu/2 - 3/4)*pi; errors with 1 / 2 / 3 terms for nu = 1, m = 4: 7.5e-2 / 7.0e-4 / 8.8e-6

| zero family | first eight values, 10 decimals (computed with 50-digit Newton refinement) |
|---|---|
| **Zeros of J_nu (m = 1..8)** | |
| j_(0,m) | 2.4048255577, 5.5200781103, 8.6537279129, 11.7915344390, 14.9309177085, 18.0710639679, 21.2116366299, 24.3524715307 |
| j_(1,m) | 3.8317059702, 7.0155866698, 10.1734681351, 13.3236919363, 16.4706300509, 19.6158585105, 22.7600843806, 25.9036720876 |
| j_(2,m) | 5.1356223018, 8.4172441404, 11.6198411721, 14.7959517824, 17.9598194950, 21.1169970530, 24.2701123136, 27.4205735500 |
| j_(3,m) | 6.3801618959, 9.7610231300, 13.0152007217, 16.2234661603, 19.4094152264, 22.5827295931, 25.7481666993, 28.9083507809 |
| j_(10,1), j_(20,1), j_(50,1) | 14.475500686555, 25.417140814073, 57.116899160119 |
| **Zeros of J_nu' (m = 1..6)** | |
| j_(0,m)' = j_(1,m) | 3.8317059702, 7.0155866698, 10.1734681351, 13.3236919363, 16.4706300509, 19.6158585105 |
| j_(1,m)' | 1.8411837813, 5.3314427735, 8.5363163663, 11.7060049026, 14.8635886339, 18.0155278627 |
| j_(2,m)' | 3.0542369282, 6.7061331942, 9.9694678231, 13.1703708560, 16.3475223183, 19.5129127825 |
| j_(3,m)' | 4.2011889412, 8.0152365984, 11.3459243107, 14.5858482862, 17.7887478661, 20.9724769365 |
| **Weights at the zeros (m = 1..6)** | |
| J_1(j_(0,m)) | 0.5191474973, -0.3402648066, 0.2714522999, -0.2324598314, 0.2065464331, -0.1877288030 |
| J_2(j_(1,m)) | 0.4027593957, -0.3001157525, 0.2497048771, -0.2183594072, 0.1964653715, -0.1800633753 |
| 2/J_1(j_(0,m))**2 | 7.42076137, 17.27411994, 27.14206863, 37.01128459, 46.88075496, 56.75030154 |
| 2/J_2(j_(1,m))**2 | 12.32930609, 22.20508362, 32.07568547, 41.94557790, 51.81529418, 61.68495069 |

| nu, m | absolute error of the McMahon partial sums with 1, 2, 3, 4 terms (computed against Newton-refined zeros) |
|---|---|
| **McMahon error table** | |
| nu = 0, m = 1 | 4.9e-2, 4.4e-3, 1.8e-3, 1.6e-3 |
| nu = 0, m = 5 | 8.4e-3, 2.4e-5, 3.2e-7, 1.0e-8 |
| nu = 0, m = 10 | 4.1e-3, 2.8e-6, 9.1e-9, 7.1e-11 |
| nu = 1, m = 5 | 2.3e-2, 5.0e-6, 1.8e-7, 4.9e-9 |
| nu = 2, m = 10 | 5.6e-2, 8.2e-5, 2.1e-7, 7.1e-10 |
| nu = 10, m = 1 | 3.6, 0.83, 0.34, 0.17 (the expansion is useless for m <= nu) |
| nu = 10, m = 10 | 1.1, 3.1e-2, 1.7e-3, 1.2e-4 |
Olver expansion for the first zero (DLMF 10.21.32, verified): j_(nu,1) ~ nu + 1.8557571*nu**(1/3) + 1.033150*nu**(-1/3) - 0.00397*nu**(-1) - 0.0908*nu**(-5/3) + 0.043*nu**(-7/3); errors after 3 / 6 terms: nu = 2: 2.2e-2 / 4.4e-4; nu = 10: 2.2e-3 / 1.1e-6; nu = 50: 2.1e-4 / 2.9e-8

Fourier-Bessel (Dirichlet) series on (0, R) in discrete form:
Fourier-Bessel series: f(r) = sum_(m>=1) c_m*J_nu(j_(nu,m)*r/R) on (0, R) with c_m = (2/(R**2*J_(nu+1)(j_(nu,m))**2))*integral(0..R) f(r)*J_nu(j_(nu,m)*r/R)*r dr (nu > -1); the functions J_nu(j_(nu,m)*r/R) are orthogonal in L2((0, R), r dr) and complete
Orthogonality relation: integral(0..1) J_nu(j_(nu,m)*r)*J_nu(j_(nu,n)*r)*r dr = (1/2)*J_(nu+1)(j_(nu,m))**2*delta_mn (nu > -1)
Coefficients of r**nu: integral(0..1) r**(nu+1)*J_nu(j*r) dr = J_(nu+1)(j)/j gives c_m = 2/(j_(nu,m)*J_(nu+1)(j_(nu,m))) for f(r) = r**nu on (0, 1) (nu = 0: f = 1, verified: c_1..c_4 = 1.60197470, -1.06479926, 0.85139919, -0.72964524)
Coefficients of r**nu*(1 - r**2): by Sonine's integral c_m = 8*(nu + 1)/(j_(nu,m)**3*J_(nu+1)(j_(nu,m))); nu = 0 verified by 60-point Gauss-Legendre quadrature: c_1..c_4 = 1.10802226, -0.13977751, 0.04547647, -0.02099090
Decay of coefficients: c_m = O(m**(-1/2)) for f(R) != 0 (the series converges slowly and the value at r = R is 0, a Gibbs-type endpoint effect), O(m**(-5/2)) if f(R) = 0 and f is smooth with f'(R) != 0, faster with more boundary compatibility; nonzero f(0) is fine for nu = 0
Convergence theorem: for f piecewise smooth with integral abs(f)*sqrt(r) dr finite the series converges to (f(r+) + f(r-))/2 on (0, R) (Hankel's expansion theorem, nu >= -1/2), and uniformly on compact subsets where f is continuous
Discrete Fourier-Bessel transform (DFBT): c_m approximated by quadrature on r_n = j_(nu,n)*R/S, i.e. the QDHT with the weights 2/(S*J_(nu+1)(j_(nu,n))**2) (see the QDHT part); the exact statement is the relation F(k_m) = (R**2/2)*J_(nu+1)(j_(nu,m))**2*c_m
Special orders: nu = 1/2 gives the Fourier sine series on (0, R) with frequencies m*pi/R (J_(1/2)(m*pi*r/R)*sqrt(r) ~ sin); nu = -1/2 gives the cosine series with frequencies (m - 1/2)*pi/R; nu = 3/2 corresponds to the radial 3D problem with tan(x) = x eigenvalues
Eigenfunction origin: J_nu(j_(nu,m)*r/R) solves r**2 u'' + r u' + (lambda*r**2 - nu**2) u = 0 with u(0) bounded and u(R) = 0; lambda_m = (j_(nu,m)/R)**2 are the Dirichlet eigenvalues of the radial Laplacian (drum membrane modes for nu = integer)
Drum eigenvalue counting: the Dirichlet eigenvalues of the unit disk are (j_(nu,m))**2 with multiplicity 1 for nu = 0 and 2 for nu >= 1 (sine and cosine angular factors); the lowest are j_(0,1)**2 = 5.7832, j_(1,1)**2 = 14.682 (twice), j_(2,1)**2 = 26.375 (twice), j_(0,2)**2 = 30.471 (computed)
Parseval for Fourier-Bessel: integral(0..R) f**2 r dr = (R**2/2)*sum_m c_m**2*J_(nu+1)(j_(nu,m))**2 (verified in the Hankel form in the QDHT part)

Dini series, Neumann series and Robin boundary conditions:
Dini series (Robin): f(r) = sum_m d_m*J_nu(kappa_m*r/R) where kappa_m are the positive roots of kappa*J_nu'(kappa) + H*J_nu(kappa) = 0 (H a real constant); orthogonality of J_nu(kappa_m*r/R) in L2((0, R), r dr) holds because the problem is self-adjoint
Dini norm: integral(0..1) J_nu(kappa*r)**2*r dr = (1/2)*(J_nu'(kappa)**2 + (1 - nu**2/kappa**2)*J_nu(kappa)**2); coefficients d_m = integral f*J_nu(kappa_m r) r dr divided by that norm (verified for nu = 0, H = 1: orthogonality of the first four roots to 1e-12 and the norm formula to 1e-11)
Dini roots for nu = 0, H = 1, R = 1 (verified): J_0(kappa) = kappa*J_1(kappa) at kappa = 1.2557837118, 4.0794777108, 7.1557991746, 10.2709853619
Root counting for Dini series: if H + nu > 0 all roots are real and positive and the series is complete; if H + nu = 0 the root kappa = 0 must be adjoined with the eigenfunction r**nu (norm R**(2*nu+2)/(2*nu+2), the limit of J_nu(kappa*r)/kappa**nu; nu = 0 gives the constant function with norm 1/2 at R = 1); if H + nu < 0 there is one purely imaginary pair of roots and a modified-Bessel (I_nu) eigenfunction in the expansion
Neumann series (H = 0): kappa_m = j_(nu,m)'; norm (1/2)*(1 - nu**2/kappa_m**2)*J_nu(kappa_m)**2; for nu = 0 the root kappa = 0 (constant function, norm 1/2, coefficient 2*integral f r dr) must be added; nu = 0 norms (1/2)*J_0(j_(1,m))**2 = 0.08110757, 0.04503473, 0.03117626, 0.02384042 for m = 1..4 (verified)
Limit H -> inf recovers the Dirichlet roots j_(nu,m), H = 0 recovers the Neumann roots j_(nu,m)'; for H > 0 and nu > 0 the m-th Dini root lies in (j_(nu,m)', j_(nu,m)); for nu = 0 it lies in (j_(1,m-1), j_(0,m)) with j_(1,0) = 0 (H = 1: 1.2558 in (0, 2.4048), 4.0795 in (3.8317, 5.5201))
Dini series for the radial heat equation with convective boundary: u(r, t) = sum_m d_m*J_0(kappa_m*r/R)*exp(-alpha*kappa_m**2*t/R**2) where kappa_m*J_1(kappa_m) = Bi*J_0(kappa_m) with the Biot number Bi = H (nu = 0, Bi = 1: the roots above)
Zero tables as a discrete grid: the exact discrete orthogonality needed by the QDHT (sum over n of weights times J_nu products) is the finite-N version of the orthogonality relation above and holds exactly only for nu = +-1/2, where it is the DST/DCT orthogonality

==================== OGATA QUADRATURE, FFTLOG AND HANKEL TRANSFORMS ON LOGARITHMIC GRIDS ====================

Ogata double-exponential quadrature for Hankel integrals (Ogata 2005):
Ogata formula (verified): integral(0..inf) f(x)*J_nu(x) dx ~ pi*sum_(k=1..N) w_k*f(x_k)*J_nu(x_k)*psi'(h*xi_k) with xi_k = j_(nu,k)/pi, w_k = Y_nu(pi*xi_k)/J_(nu+1)(pi*xi_k), x_k = pi*psi(h*xi_k)/h, psi(t) = t*tanh((pi/2)*sinh(t)), psi'(t) = tanh((pi/2)*sinh t) + (pi/2)*t*cosh(t)*(1 - tanh((pi/2)*sinh t)**2) (nu > -1)
Double-exponential map: psi(t) = t - 2*t/(1 + exp(pi*sinh t)) (identity, verified), so x_k - j_(nu,k) = -2*j_(nu,k)/(1 + exp(pi*sinh(h*xi_k))): the nodes converge double-exponentially to the Bessel zeros, J_nu(x_k) and the terms decay double-exponentially, and the sum is truncated after N with h*N of order a few units (nu = 0 slow-decay test h*N = 4 in the table below)
Weights for half-integer orders: w_k = 1 for nu = 1/2 and nu = -1/2 (Y_(1/2) = -J_(-1/2), Y_(-1/2) = J_(1/2); verified to 1e-30), so the formula reduces to the double-exponential formula of Ooura-Mori type for sine and cosine integrals
Scaling to arbitrary k: integral(0..inf) f(r)*J_nu(k*r)*r dr = k**(-2)*integral(0..inf) f(x/k)*x*J_nu(x) dx, hence one quadrature per output k with N evaluations of f; the nodes x_k and the factors w_k*J_nu(x_k)*psi'(h*xi_k) depend only on (nu, h, N) and can be tabulated once (the same idea as precomputed Hankel digital-filter coefficients)
Error behaviour: the discretisation error decreases faster than any power of h (double-exponential transform of an analytic integrand); on integral x*exp(-x**2/2)*J_0(x) dx = exp(-1/2) the error is 3.0e-3, 3.3e-4, 2.9e-7, 9.4e-12 for h = 1/16, 1/32, 1/64, 1/128 (N = 24)
Cost and limits: O(N) evaluations of f and J_nu per output k, O(N) precomputed constants; for f without decay at infinity (1/x) it needs h*N ~ 4 and large-x Bessel evaluations, while for Gaussian-like f only the nodes with x_k below the effective support matter
Digital-filter Hankel transforms (Anderson, Johansen-Sorensen, Key): F(k_j) = sum_i f(r_i)*W_(j-i) on a logarithmic grid with tabulated filter weights W (hundreds of points) obtained by the same log-grid convolution principle as FFTLog; accurate to about 1e-6 to 1e-10 for smooth f (recalled, not machine-verified here)

| test integral (exact value) | Ogata results (computed with 110-digit Bessel evaluation) |
|---|---|
| **nu = 0, f = x*exp(-x**2/2), exact exp(-1/2) = 0.606530659712633** | |
| h = 1/16, 1/32, 1/64, 1/128 (N = 24) | errors 3.0e-3, 3.3e-4, 2.9e-7, 9.4e-12 |
| **nu = 1, f = x**2*exp(-x**2/2), exact exp(-1/2)** | |
| h = 1/16, 1/32, 1/64 (N = 24) | errors 1.5e-2, 5.6e-4, 9.8e-7 |
| **nu = 0, f = x/(x**2 + 1), exact K_0(1) = 0.421024438240708** | |
| h = 1/8 with N = 32; h = 1/16 with N = 64 | errors 1.9e-2, 2.0e-4 (f decays only like 1/x) |

FFTLog algorithm for biased Hankel transforms on a logarithmic grid (Talman 1978, Hamilton 2000 appendix B):
Biased Hankel pair (Hamilton eqs. 155-156): a~(k) = integral(0..inf) a(r)*(k*r)**q*J_mu(k*r)*k dr and a(r) = integral(0..inf) a~(k)*(k*r)**(-q)*J_mu(k*r)*r dk; with a = A*r**(-q), a~ = A~*k**q it is equivalent to the unbiased pair A~(k) = integral A(r)*J_mu(k*r)*k dr, A(r) = integral A~(k)*J_mu(k*r)*r dk (order mu any real number > -1)
Mellin kernel of the Hankel transform: U_mu(x) = integral(0..inf) t**x*J_mu(t) dt = 2**x*Gamma((mu + 1 + x)/2)/Gamma((mu + 1 - x)/2), valid (conditionally) for -mu - 1 < Re(x) < 1/2; hence the allowed bias range -mu - 1 < q < 1/2; abs(U_mu(i*y)) = 1 for real y (verified for mu = -1/2, 0, 1/2, 1, 5/2)
Logarithmic grid: r_n = r0*exp(n*Delta), k_n = k0*exp(n*Delta) for n = -N/2..N/2-1, with period L = N*Delta in ln r and ln k; the data a_n = A(r_n)*r_n**(-q) is treated as one period of a function periodic in ln r (Siegman 1977: with k*r = exp(ln k + ln r) the Hankel transform is a convolution in ln r)
FFTLog multiplier: u_m = (k0*r0)**(-2*pi*i*m/L)*U_mu(q + 2*pi*i*m/L) for m = -N/2..N/2-1, with u_(-N/2) replaced by its real part when N is even (Hamilton eq. 175); u_(-m) = conj(u_m) so the output is real for real input
FFTLog algorithm (five steps): bias a_n = A_n*r_n**(-q); c_m = (1/N)*sum_n a_n*exp(-2*pi*i*m*n/N); multiply c_m*u_m; a~_n = sum_m c_m*u_m*exp(-2*pi*i*m*n/N); unbias A~_n = a~_n*k_n**(-q); cost 2 FFTs of length N plus N complex Gamma evaluations, O(N log N) (implementation verified against the closed-form pairs in the tables below)
Exactness: FFTLog returns the exact continuous biased Hankel transform of any a(r) that is a trigonometric polynomial of ln r with at most N frequencies (up to machine precision), for arbitrary real order mu; as a pure power law A = r**p with bias q = p only m = 0 contributes and A~(k) = k**(-p)*2**p*Gamma((mu + 1 + p)/2)/Gamma((mu + 1 - p)/2) exactly (verified: mu = 0.7, p = -0.3 and 0.2, N = 64, relative error 1.9e-15 and 7.1e-15 on the whole grid)
Inverse FFTLog: divide by u_m instead of multiplying (same five steps); with the low-ringing choice below the inverse equals the forward transform with q replaced by -q (Hamilton eq. 185), otherwise they differ only in the Nyquist coefficient m = N/2 for even N
Singular cases: the forward transform is singular when mu + 1 + q = 0 (inverse: mu + 1 - q = 0) because u_0 = U_mu(q) has a pole, reflecting a divergence of the continuous transform; FFTLog sets the infinite additive constant to zero and warns; for even N the inverse is also singular if u_(N/2) is purely imaginary (avoided by low ringing)
Low-ringing condition (Hamilton eq. 184-186): choose k0*r0 so that u_(N/2) is real, i.e. ln(k0*r0) = (L/(pi*N))*arg U_mu(q + i*pi*N/L) + n*L/N for any integer n (that is, a multiple of one notch Delta = L/N is free); the condition makes the sequence u_m fold smoothly across the period boundary (verified: abs(Im u_(N/2))/abs(u_(N/2)) below 6e-16 for the values in the table)
Symmetry of the low-ringing condition: arg U_mu(q + i*y) = arg U_mu(-q + i*y) (conjugation of the Gamma ratio), so the same ln(k0*r0) is low-ringing for the forward transform with bias q and for the inverse with bias -q (verified: mu = 0.3, q = +-0.5 give -0.037688 both)
Choosing among the low-ringing values: the solutions are spaced by exactly one notch Delta, so some solution lies within Delta/2 of any target ln(k0*r0) (typically 0); FFTLog and scipy.fft.fhtoffset pick the nearest one
Shift property (verified to 3e-16): increasing ln(k0*r0) by one notch cyclically shifts the output by one index (A~_n -> A~_(n-1) in Hamilton's convention); non-integer notch changes interpolate band-limited in ln k
Unitary case: for q = 0 and low-ringing k0*r0 the multiplier has abs(u_m) = 1 and u_(-m) = conj(u_m) with u_(N/2) real, so the transform of the sequence is a real orthogonal matrix and an involution; verified N = 32, Delta = 0.25, mu = 0.8: max abs(M**2 - I) = 1.5e-15 and max abs(M**T*M - I) = 1.5e-15, whereas for k0*r0 = 1 (not low-ringing) max abs(M**T*M - I) = 3.1e-2
Orthogonal matrices commute with matrix operations: for the unitary low-ringing q = 0 transform, the transform of a product, inverse or eigendecomposition of matrices equals the same operation on the transformed matrices (Hamilton B.6), useful for covariance matrices of power spectra and correlation functions
Fourier special cases: J_(1/2)(x) = sqrt(2/(pi*x))*sin x and J_(-1/2)(x) = sqrt(2/(pi*x))*cos x, so mu = 1/2 gives sine and mu = -1/2 cosine transforms on logarithmic grids; mu = l + 1/2 gives the spherical-Bessel (3D radial) transforms; the order mu may be any real number
Wrap-around (aliasing): the periodic ends of the grid fold small-r behaviour into large-r behaviour and vice versa, so A must decay (or be removed by the bias) at both ends of the grid; Hamilton's example: a power spectrum transformed with 96 points over r = 1e-3 to 1e3 h**-1 Mpc disagrees with the 768-point range 1e-6 to 1e6 near both edges (constant 1e-5 versus a negative power law), and an FFT sine transform with 1023 linear points rings at about +-5 percent
Resolution requirement: a_n must be band-limited in ln r to the frequency pi/Delta, so features narrower than a few notches (oscillation like cos(r) up to r_max needs Delta < pi/r_max) are not represented; extending the range with zero padding or with a power-law extrapolation reduces wrap-around at the cost of N
Choice of bias q: pick q so that a(r) = A(r)*r**(-q) is close to a periodic function of ln r (A power-law at both ends with exponents differing by the bias); measured on A = r*exp(-r**2/2), mu = 0, N = 128, Delta = 0.1 (error on k in [1e-2, 5]): q = 0.4: 7.3e-2, q = 0: 4.3e-4, q = -0.2: 1.6e-4, q = -0.4: 2.2e-3, q = -0.6: 2.8e-2; the bias is not automatically beneficial and must stay inside -mu - 1 < q < 1/2
Direct logarithmic trapezoid for Hankel integrals: A~(k) = Delta*sum_n A(r_n)*J_mu(k*r_n)*r_n**2 (the Jacobian of r = e**s with integrand on a log grid) converges exponentially in 1/Delta for analytic decaying A (Poisson aliasing, see the Mellin part) and costs O(N) per output k; FFTLog is its O(N log N) evaluation for all k in a log grid at once
scipy.fft.fht (SciPy documentation): computes A(k) = integral a(r)*J_mu(k*r)*k dr (note the integrand k dr, not r dr) of a real periodic logarithmically spaced array a_j = a(r_j), r_j = r_c*exp((j - j_c)*dln) with centre index j_c = (n - 1)/2 (half-integral for even n); outputs on k_j = k_c*exp((j - j_c)*dln); parameters (a, dln, mu, offset = 0.0, bias = 0.0), k_c*r_c = exp(offset) with the default k_c*r_c = 1; ifht inverts; fhtoffset(dln, mu, initial = 0.0, bias = 0) returns the low-ringing offset nearest to initial
SciPy bias statement: with bias q != 0 the function computes a discrete version of A(k) = integral a_q(r)*(k*r)**q*J_mu(k*r)*k dr with a_q(r) = a(r)*(k*r)**(-q), and biasing helps when a_q is close to a periodic sequence in log r (the equivalent of Hamilton's bias)
Hankel transform in the Mellin domain: for A~(k) = integral A(r)*J_mu(k*r)*k dr one has M[A~](s) = U_mu(s)*M[A](-s) (Fubini: integral k**s*J_mu(k*r) dk = r**(-s-1)*U_mu(s)), valid for -mu - 1 < Re(s) < 1/2 where M[A](-s) exists; on a log grid this is multiplication by the sampled U_mu in the Fourier variable of ln r, which is the content of FFTLog

| mu, grid | max error of FFTLog on A = r**(mu+1)*exp(-r**2/2) -> k**(mu+1)*exp(-k**2/2), k in [1e-2, 5], q = 0 (computed); first with k0*r0 = 1, then with the nearest low-ringing value |
|---|---|
| **Accuracy and wrap-around versus the logarithmic range (r0 = 1, range = exp(+-N*Delta/2))** | |
| mu = 0: N = 64, Delta = 0.2 (range e**+-6.4) | 5.1e-4, 4.1e-4 (ln(k0*r0) = -0.04516 at low ringing) |
| mu = 0: N = 128, Delta = 0.1 (e**+-6.4) | 5.2e-4, 4.3e-4 (ln(k0*r0) = 0.04748) |
| mu = 0: N = 256, Delta = 0.1 (e**+-12.8) | 7.9e-9, 1.9e-11 |
| mu = 1: N = 64, Delta = 0.2 | 2.0e-5, 2.5e-6 (ln(k0*r0) = 0.05282) |
| mu = 1: N = 128, Delta = 0.1 | 7.7e-7, 7.7e-7 (ln(k0*r0) = -0.00302) |
| mu = 1: N = 256, Delta = 0.1 | 1.1e-11, 7.6e-12 |
| mu = 1/2: N = 64, Delta = 0.2 | 1.7e-5, 1.7e-5 (ln(k0*r0) = 0.00434) |
| mu = 1/2: N = 128, Delta = 0.1 | 2.0e-5, 2.1e-5 (ln(k0*r0) = -0.02764) |
| mu = 1/2: N = 256, Delta = 0.1 | 4.2e-11, 2.2e-12 |
| mu = 1/2 with A = sqrt(r)*exp(-r), exact sqrt(2*k/pi)*k/(1 + k**2), k in [1e-2, 20], N = 256, Delta = 0.1 | 7.5e-9 |
| **Low-ringing values ln(k0*r0) nearest to 0 (computed from the formula, N, Delta, q)** | |
| mu = 0, q = 0, N = 128, Delta = 0.1 | 0.047484 |
| mu = 1, q = 0, N = 128, Delta = 0.1 | -0.003023 |
| mu = 1/2, q = 0, N = 128, Delta = 0.1 | -0.027643 |
| mu = 0, q = -0.9, N = 128, Delta = 0.1 | 0.047073 |
| mu = 2, q = 0.3, N = 64, Delta = 0.2 | -0.053431 |
| mu = 0.3, q = -0.5 and q = +0.5, N = 128, Delta = 0.1 | -0.037688 for both signs of q |
Error mechanism seen in the table: at range e**+-6.4 the error of the Gaussian family is about 0.26 to 0.30 times r_min**(mu+1) with r_min = e**-6.4 = 1.66e-3 (measured 4.3e-4 for mu = 0, 2.0e-5 for mu = 1/2, 7.7e-7 for mu = 1), the size of the jump of the small-r tail A ~ r**(mu+1) at the period boundary; doubling the logarithmic range to e**+-12.8 removes about five decimal digits for mu = 0, while changing k0*r0 changes the error only by a factor of a few

==================== DISCRETE MELLIN TRANSFORM, MELLIN CONVOLUTION AND FOURIER-MELLIN INVARIANTS ====================

Discrete Mellin transform by logarithmic resampling (continuous statements in the Mellin catalog are not repeated):
Mellin as a two-sided Laplace transform: M f(s) = integral(0..inf) f(x)*x**(s-1) dx = integral(-inf..inf) f(e**u)*e**(s*u) du; with s = c + i*omega the integral is the Fourier transform of g(u) = f(e**u)*e**(c*u) at -omega, so c must lie in the fundamental strip of f
Log-grid discrete Mellin transform (DMT): sample u_k = u0 + k*h, x_k = exp(u_k) = x0*e**(k*h) for k = 0..N-1 and set M_m = h*exp((c + i*omega_m)*u0)*sum_(k=0..N-1) f(x_k)*e**(c*k*h)*exp(2*pi*i*m*k/N) with omega_m = 2*pi*m/(N*h); one FFT of length N gives N samples of M f on the line Re s = c, spacing 2*pi/(N*h)
Inverse DMT (exact for sequences periodic in k): f_k = e**(-c*k*h)*(1/(N*h))*sum_(m=0..N-1) M_m*exp(-(c + i*omega_m)*u0)*exp(-2*pi*i*m*k/N), the inverse of the forward sum above (an ordinary inverse DFT of the rescaled spectrum, then the weight e**(-c*k*h))
Exact aliasing identity (Poisson summation in u, verified): h*sum_(k=-inf..inf) f(e**(k*h))*e**(s*k*h) = sum_(m=-inf..inf) M f(s + 2*pi*i*m/h) whenever the integrand g(u) = f(e**u)*e**(s*u) is smooth and decays so that both sides converge; the log-grid trapezoid sum is therefore the true Mellin transform plus the Mellin transform at the shifted points s + 2*pi*i*m/h, m != 0
Alias size for f(x) = exp(-x) (M f = Gamma): the error of the trapezoid is sum_(m != 0) Gamma(s + 2*pi*i*m/h), dominated by 2*Re of the m = 1 term, about 2*abs(Gamma(s + 2*pi*i/h)) ~ exp(-pi**2/h)*(2*pi/h)**(Re(s) - 1/2)*2*sqrt(2*pi), exponentially small in 1/h because Gamma decays like exp(-pi*abs(t)/2) on vertical lines
Truncation error: restricting k to a finite range [0, N-1] drops the tails integral(0..x0) f x**(c-1) dx and integral(x_(N-1)..inf) f x**(c-1) dx, so the strip parameter c is chosen so that f*x**(c-1) decays at both ends (or both tails are subtracted analytically)
Resampling from a uniform grid: f is usually known on x_j = j*dx; the exponential grid needs interpolation (cubic spline, sinc, Chebyshev or exact local polynomial) whose error must be below the target because the DMT amplifies errors at small x by x**(c-1); oversampling the log grid with h = O(1) already gives the exponential accuracy above, so interpolation dominates the error budget
Scale as a shift on the grid (verified to 1e-13): sampling f(a*x) with a = e**(j*h) is the cyclic shift f_k -> f_(k+j) of the log sequence, so |M_m| is unchanged and M_m picks up the phase exp(2*pi*i*j*m/N); scale changes that are not multiples of h need interpolation in k
Mellin scale identities used on the grid: M[f(a*x)](s) = a**(-s)*M f(s); M[x**b*f(x)](s) = M f(s + b); M[f(1/x)](s) = M f(-s); M[x*f'(x)](s) = -s*M f(s); M[f(x**p)](s) = (1/abs(p))*M f(s/p) for p != 0 (strip rescaled)
Scale invariance of the magnitude: abs(M[a**c*f(a*x)](c + i*omega)) = abs(M f(c + i*omega)) for a > 0 (the factor abs(a**(-i*omega)) = 1), so the Mellin spectrum on the line Re s = c, with the amplitude factor a**c, is a scale-invariant signature of f
Mellin-Plancherel on a line: integral(0..inf) abs(f(x))**2*x**(2*c - 1) dx = (1/(2*pi))*integral(-inf..inf) abs(M f(c + i*omega))**2 d omega; on the grid the log-sequence energy sum_k h*abs(f(x_k))**2*x_k**(2*c) equals (1/(N*h))*sum_m abs(M_m)**2 for periodic sequences (Parseval for the DFT)
Scale transform (Cohen 1993): D(c) = (1/sqrt(2*pi))*integral(0..inf) f(t)*t**(-1/2)*e**(-i*c*ln t) dt is the Mellin transform on the line Re s = 1/2 normalised to be unitary (energy-preserving) from L2(0, inf) to L2(R); its fast discrete form (Williams-Zalubas) resamples exponentially and applies an FFT; its magnitude is invariant to time scaling (recalled)

| s, h | log-grid trapezoid value of h*sum e**(s*k*h)*exp(-e**(k*h)) and its error versus Gamma(s) (computed) |
|---|---|
| **Gamma(2) = 1** | |
| h = 2 | 0.8359057386, error 1.6e-1 (alias estimate 2*abs(Gamma(2 + 2*pi*i/h)) = 0.211) |
| h = 1 | 1.0016264048, error 1.6e-3 (alias estimate 4.1e-3) |
| h = 1/2 | 0.9999994688, error 5.3e-7 (alias estimate 6.0e-7) |
| **Gamma(1/2 + i) = 0.3006945997 - 0.4249678513*i** | |
| h = 2 | 0.3759219663 - 0.3801470144*i, error 8.8e-2 |
| h = 1 | 0.3001314896 - 0.4247170489*i, error 6.2e-4 |
| h = 1/2 | 0.3006945997 - 0.4249678513*i (error 3.3e-8) |

Mellin convolution on grids:
Mellin (multiplicative) convolution: (f * g)(x) = integral(0..inf) f(x/y)*g(y) dy/y, commutative, associative and distributive, with M(f * g) = M f * M g on the common strip; it is the group convolution of the multiplicative group (0, inf)
Reduction to ordinary convolution: with F(u) = f(e**u)*e**(c*u) and G(u) = g(e**u)*e**(c*u) one has (f * g)(e**u)*e**(c*u) = integral F(u - v)*G(v) dv, so the discrete Mellin convolution is a cyclic convolution of the log-sampled sequences F_k, G_k (weighted by e**(c*k*h)) evaluated with FFTs in O(N log N)
Discrete Mellin convolution on a grid: (f * g)(x_j) ~ h*sum_k f(x_(j-k))*g(x_k) with x_k = e**(k*h) (trapezoid; the difference of indices is the quotient of arguments); verified for f = g = exp(-x): the exact value at x = 1 is 2*K_0(2) = 0.2277877455 and the sums for h = 1, 1/2, 1/4 give errors 1.9e-5, 7.2e-9 and below 1e-16
Product theorem on the grid (verified): h*sum_k e**(1.5*k*h)*(h*sum_j exp(-e**(k*h)/e**(j*h) - e**(j*h))) with h = 1/4 equals 0.7853981634 = Gamma(3/2)**2 = pi/4 to 1e-12, i.e. M(exp(-x) * exp(-x))(3/2) = Gamma(3/2)**2
Mellin correlation (second kind): integral(0..inf) f(x*y)*g(y) dy has Mellin transform M f(s)*M g(1 - s); on the log grid it is a cross-correlation of the log sequences, so scale registration by Mellin correlation reduces to ordinary correlation
Dilation covariance: a linear operator T is a Mellin convolution operator (commutes with all dilations f(x) -> f(a*x)) iff it is diagonal in the Mellin domain; on the grid the dilation group is the cyclic group of shifts of the log sequence, whose characters are the DFT modes
Sampling of scale-invariant kernels: kernels K(x, y) = k(x/y)/y give dense matrices K_ij = k(x_i/x_j)/x_j on the grid which are Toeplitz in log coordinates (K_ij depends only on i - j after the weights), so products with K cost O(N log N) by FFT, the multiplicative analogue of Toeplitz-by-FFT products
Hankel transform on the grid as a Mellin correlation: A~(k) = integral A(r)*J_mu(k*r)*k dr is a Mellin correlation (second kind) of A with the kernel J_mu, hence an ordinary convolution of the log sequences after reversing the log axis, which is exactly the structure FFTLog exploits (see the FFTLog part)
Power-law data and Mellin poles: if f ~ x**(-a) as x -> inf and f ~ x**b as x -> 0 the fundamental strip is -b < Re s < a, so a log-grid DMT is valid only for c inside that strip and the tails dictate the periodic wrap-around error of the grid exactly as for FFTLog

Fourier-Mellin transform and log-polar registration (discrete):
Fourier-Mellin invariant (Casasent-Psaltis, Reddy-Chatterji): for g(x) = f(A*x - t) with A = a*R_alpha (a > 0 scale, R_alpha rotation) the 2D Fourier modulus is abs(G(k)) = a**(-2)*abs(F(R_alpha*k/a)) (translation drops out), so in log-polar coordinates (lambda = ln rho, phi) it satisfies abs(G)(lambda, phi) = a**(-2)*abs(F)(lambda - ln a, phi + alpha)
Rotation and scale become a translation (ln a, alpha) of the log-polar modulus; for real images abs(F(-k)) = abs(F(k)) so alpha is determined only modulo pi (180-degree ambiguity), and sampling the half plane phi in [0, pi) suffices
Registration algorithm: (1) window both images; (2) FFT2 and modulus; (3) high-pass emphasis, for example the Reddy-Chatterji filter H(xi, eta) = (1 - X(xi)*X(eta))*(2 - X(xi)*X(eta)) with X(t) = cos(pi*t) on -1/2 <= t <= 1/2 (recalled); (4) resample the modulus on a log-polar grid; (5) phase-correlate to get (ln a, alpha); (6) correct rotation and scale and phase-correlate again for the translation t; cost O(M**2 log M) for M x M images
Phase correlation (Kuglin-Hines): for g(x) = f(x - t) circularly shifted, ifft(F*conj(G)/abs(F*conj(G))) is exactly the Kronecker delta at t (for nonvanishing spectra); with noise or non-circular shifts the peak is blurred and a window plus a small regulariser is used
Log-polar sampling grid: rho_j = rho_0*e**(j*Delta), theta_l = 2*pi*l/L (l = 0..L-1); a rotation by a multiple of 2*pi/L is an exact cyclic shift in l, a scaling by e**(i*Delta) a shift in j (not cyclic: the missing rows are lost, so overlap shrinks with the scale); resolution is Delta in ln a and 2*pi/L in alpha
Scale and rotation resolution: with R radial and L angular samples over rho in [rho_min, rho_max] the grid step is Delta = ln(rho_max/rho_min)/(R - 1) in ln a, so a 1 percent scale change needs Delta <= 0.01 or sub-sample peak interpolation; the angular step is 360/L degrees (L = 360 gives 1 degree)
Sub-sample estimation: parabola or 1D fits of the correlation peak give subgrid shifts, and frequency-domain fits of the phase of the cross-power spectrum (Foroosh) recover fractional shifts of the log-polar images with error well below one sample for moderate noise
Sampling the log-polar grid needs interpolation (bilinear/bicubic/sinc/Lanczos) of the modulus in the Cartesian frequency plane; the near-origin singularity of the log-polar grid (rho_min cutoff) and the corner regions outside the unit disc make this the dominant error source
Log-polar images and ordinary convolution networks: a convolution over (ln rho, phi) is equivariant to scalings and rotations of the input image about the origin; the discrete version is exact for cyclic shifts in phi and approximate (boundary loss) in ln rho
Mellin-invariant descriptors: for a radial profile f(r) the normalised Mellin magnitudes abs(M f(c + i*omega_m))/abs(M f(c)) are scale invariant; with polar angular Fourier coefficients they give the Fourier-Mellin descriptor (rotation invariants from the angular modulus, scale invariants from the radial Mellin modulus), used for shape retrieval
Analytic Fourier-Mellin transform (Ghorbel): the Mellin transform with a real part c > 0 of the radial variable in polar coordinates, A_f(m, omega) = (1/2*pi)*integral integral f(r, theta)*r**(c - i*omega)*e**(-i*m*theta) dtheta dr/r, whose modulus is invariant to rotation and scale for suitable c (statement as published, not verified here)

Multiplicative group transforms (the exactly discrete Mellin analogue):
Dirichlet characters as the Mellin transform of (Z/qZ)*: for f on the reduced residues mod q define f^(chi) = sum_(a mod q) f(a)*conj(chi(a)) over the phi(q) Dirichlet characters chi; then f(a) = (1/phi(q))*sum_chi f^(chi)*chi(a), and the multiplicative convolution (f * g)(a) = sum_(b*c = a) f(b)*g(c) has transform f^*g^ (verified for q = 7: product theorem to 4e-15, inversion to 7e-16)
Discrete logarithm as logarithmic resampling: (Z/qZ)* for prime q is cyclic of order q - 1 with generator g; relabelling a = g**k turns the multiplicative convolution into a cyclic convolution of length q - 1 (an ordinary DFT of the sequence f(g**k)), exactly Rader's reduction and the discrete counterpart of x = e**u
Dirichlet convolution on N: (a * b)(n) = sum_(d | n) a(d)*b(n/d) has Dirichlet series A(s)*B(s) with A(s) = sum a(n)*n**(-s); the Mobius function inverts the constant function under this convolution (mu * 1 = delta_1)
Abel summation (Mellin form of Dirichlet series): sum_(n>=1) a_n*n**(-s) = s*integral(1..inf) A(x)*x**(-s-1) dx with A(x) = sum_(n <= x) a_n, so a Dirichlet series is s times the Mellin transform of the summatory function at -s; for a_n = 1 this is zeta(s) = s*integral floor(x)*x**(-s-1) dx (Re s > 1)
Perron formula (inverse of the above): A(x) = (1/(2*pi*i))*integral(c-i*T..c+i*T) D(s)*x**s/s ds + E(x, T) with c > max(0, abscissa of absolute convergence), D(s) the Dirichlet series, and a truncation error E that tends to 0 as T -> inf (the exact bound is in Montgomery-Vaughan and not reproduced here); at a jump of A the integral converges to the midpoint value
