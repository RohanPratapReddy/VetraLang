Convention: F**(-1){F(w)}(t) = f(t) = (1/(2*pi)) * integral(-inf..inf) F(w) * e**(i*w*t) dw, inverse to F(w) = integral(-inf..inf) f(t) * e**(-i*w*t) dt. (Ordinary frequency f = w/(2*pi): f(t) = integral F_f(f)*e**(2*pi*i*f*t) df; unitary: 1/sqrt(2*pi)).

Linearity: F**(-1){a*F(w) + b*G(w)}(t) -> a*f(t) + b*g(t)
Frequency Shift (Time Modulation): F**(-1){F(w - w0)}(t) -> e**(i*w0*t) * f(t)
Time Shift (Phase Slope): F**(-1){e**(-i*w*t0) * F(w)}(t) -> f(t - t0)
Frequency Scaling (a != 0): F**(-1){F(a*w)}(t) -> (1 / |a|) * f(t / a)
Frequency Reversal: F**(-1){F(-w)}(t) -> f(-t)
Complex Conjugation: F**(-1){F*(w)}(t) -> f*(-t)
Hermitian Symmetry (real f(t)): F(-w) = F*(w) -> F**(-1){F(w)}(t) is real-valued
Even-Real Symmetry: F(w) real & even -> f(t) real & even
Odd-Imaginary Symmetry: F(w) pure imaginary & odd -> f(t) real & odd
Duality (Inverse): F**(-1){f(w)}(t) -> (1/(2*pi)) * F(-t)
i*w Multiplication (Time Differentiation): F**(-1){i*w * F(w)}(t) -> f'(t)
(i*w)**n Multiplication: F**(-1){(i*w)**n * F(w)}(t) -> f^(n)(t)
Frequency Differentiation: F**(-1){F'(w)}(t) -> -i*t * f(t)
nth Frequency Differentiation: F**(-1){F^(n)(w)}(t) -> (-i*t)**n * f(t)
Division by i*w (Time Integration): F**(-1){F(w)/(i*w) + pi*F(0)*delta(w)}(t) -> integral(-inf..t) f(tau) dtau
Frequency Product (Time Convolution): F**(-1){F(w) * G(w)}(t) -> (f * g)(t) = integral(-inf..inf) f(tau)*g(t - tau) dtau
Frequency Convolution (Time Product): F**(-1){(F * G)(w)}(t) -> 2*pi * f(t) * g(t)
Fourier Inversion Theorem (L**1): f in L**1 and F in L**1 -> f(t) = (1/(2*pi)) * integral(-inf..inf) F(w)*e**(i*w*t) dw a.e.
Plancherel L**2 Inversion: f_R(t) = (1/(2*pi)) * integral(-R..R) F(w)*e**(i*w*t) dw -> f(t) in L**2 as R -> inf
Dirichlet Condition 1 (Absolute Integrability): integral(-inf..inf) |f(t)| dt < inf (or periodic on [-T/2, T/2]: integral |f(t)| dt < inf)
Dirichlet Condition 2 (Bounded Variation): f(t) has a finite number of local extrema on any bounded interval
Dirichlet Condition 3 (Finite Discontinuities): f(t) has at most finitely many jump discontinuities on any bounded interval
Dirichlet Pointwise Convergence Theorem: under Dirichlet conditions, F**(-1){F(w)}(t) converges to (1/2)*(f(t+) + f(t-)) at every t (and f(t) where continuous)
Dini's Convergence Test: integral(0..delta) |(f(t+u) + f(t-u) - 2*S)/u| du < inf -> Fourier integral/series at t converges to S
Jordan's Convergence Test: f of bounded variation in a neighborhood of t -> converges to (1/2)*(f(t+) + f(t-))
Riemann-Lebesgue Lemma: f in L**1(R) -> F(w) -> 0 as |w| -> inf
Gibbs Phenomenon (Jump Discontinuity): truncated inversion at jump Delta_f overshoots by (1/pi)*Si(pi) - 1/2 ≈ 0.08949 * Delta_f (~8.95% of jump)
Cesaro / Fejer Mean Inversion (eliminates Gibbs): lim_(R->inf) (1/(2*pi)) * integral(-R..R) (1 - |w|/R) * F(w) * e**(i*w*t) dw = (1/2)*(f(t+) + f(t-)) >= 0 when f >= 0
Whittaker-Shannon Sampling Reconstruction: bandlimited F(w) = 0 for |w| > pi*f_s -> f(t) = sum_(n=-inf..inf) f(n*T_s) * sinc((t - n*T_s)/T_s)


Inverse Fourier Transforms & Special Signals Table:

| expression (spectrum F(w) or signal) | inverse fourier transform f(t) / property |
|--------------------------------------|-------------------------------------------|
| **Dirichlet, Fejer, and Special Signals** | |
| Dirichlet kernel D_N(t) = sum_(k=-N..N) e**(i*k*t) | sin((N + 1/2)*t) / sin(t/2); F**(-1) of discrete boxcar [-N..N] |
| Continuous Dirichlet kernel (1/(2*pi)) * integral(-W..W) e**(i*w*t) dw | W / pi * sin(W*t) / (W*t) = (W / pi) * sinc_norm(W*t / pi) |
| Fejer kernel F_N(t) = (1/N) * sum_(n=0..N-1) D_n(t) | (1/N) * (sin(N*t/2) / sin(t/2))**2 >= 0 (non-negative Cesaro kernel) |
| Continuous Fejer kernel (1/(2*pi)) * integral(-W..W) (1 - \|w\|/W)*e**(i*w*t) dw | (W / (2*pi)) * (sin(W*t/2) / (W*t/2))**2 >= 0 |
| Poisson kernel P_r(t) = sum_(n=-inf..inf) r**\|n\| * e**(i*n*t) (0 <= r < 1) | (1 - r**2) / (1 - 2*r*cos(t) + r**2) |
| Lanczos sigma-factor (Gibbs damping): sinc(w / W) | smooths step-response overshoot via windowing |
| Raised-cosine spectrum (roll-off beta) | sinc(t/T) * cos(pi*beta*t/T) / (1 - (2*beta*t/T)**2) |
| Ideal low-pass filter H_LP(w) = rect(w / (2*W)) | (W / pi) * sin(W*t) / (W*t) |
| Ideal high-pass filter H_HP(w) = 1 - rect(w / (2*W)) | delta(t) - (W / pi) * sin(W*t) / (W*t) |
| Ideal band-pass filter rect((w-w0)/(2W)) + rect((w+w0)/(2W)) | (2*W / pi) * cos(w0*t) * sin(W*t) / (W*t) |
| Ideal Hilbert transformer -i * sign(w) | 1 / (pi * t) (P.V.) |
| Analytic signal filter 2 * H(w) (1 + sign(w)) | delta(t) + i / (pi * t) |
| Gaussian window e**(-a*w**2) (a > 0) | (1 / (2*sqrt(pi*a))) * e**(-t**2 / (4*a)) |
| Blackman / Hann / Hamming spectral window | linear combination of shifted Dirichlet/sinc kernels |
| **Constants, impulses, and powers (exact opposites of Fourier table)** | |
| 2*pi * delta(w) | 1 |
| 1 | delta(t) |
| e**(-i*w*t0) | delta(t - t0) |
| i*w | delta'(t) |
| (i*w)**n | delta^(n)(t) |
| 2*pi*i * delta'(w) | t |
| 2*pi * i**n * delta^(n)(w) | t**n |
| 1/(i*w) + pi*delta(w) | H(t) (Heaviside step) |
| 2 / (i*w) (P.V.) | sign(t) |
| -i*pi * sign(w) | 1 / t (P.V.) |
| -pi * \|w\| | 1 / t**2 |
| -2 / w**2 | \|t\| |
| sqrt(2*pi / \|w\|) | 1 / sqrt(\|t\|) |
| T * sin(w*T/2) / (w*T/2) | rect(t / T) |
| T * (sin(w*T/2) / (w*T/2))**2 | tri(t / T) |
| (2*pi/T) * sum_k delta(w - 2*pi*k/T) | III_T(t) = sum_n delta(t - n*T) (Dirac comb) |
| **Exponentials and rationals** | |
| 2*pi * delta(w - w0) | e**(i*w0*t) |
| 1 / (a + i*w) (Re(a) > 0) | e**(-a*t) * H(t) |
| 1 / (a - i*w) (Re(a) > 0) | e**(a*t) * H(-t) |
| 2*a / (a**2 + w**2) (Re(a) > 0) | e**(-a*\|t\|) |
| 1 / (a + i*w)**2 (Re(a) > 0) | t * e**(-a*t) * H(t) |
| n! / (a + i*w)**(n+1) (Re(a) > 0) | t**n * e**(-a*t) * H(t) |
| sqrt(pi / a) * e**(-w**2 / (4*a)) | e**(-a*t**2) |
| e**(-w**2 / 2) | (1 / sqrt(2*pi)) * e**(-t**2 / 2) |
| (pi / a) * e**(-a*\|w\|) (a > 0) | 1 / (t**2 + a**2) |
| -i*pi * sign(w) * e**(-a*\|w\|) (a > 0) | t / (t**2 + a**2) |
| 2*pi * e**(a*w) * H(-w) (a > 0) | 1 / (a + i*t) |
| (pi / (2*a**3)) * (1 + a*\|w\|) * e**(-a*\|w\|) | 1 / (t**2 + a**2)**2 |
| **Trigonometric, Hyperbolic, and Special** | |
| pi * (delta(w - w0) + delta(w + w0)) | cos(w0*t) |
| -i*pi * (delta(w - w0) - delta(w + w0)) | sin(w0*t) |
| pi * rect(w / (2*a)) (a > 0) | sin(a*t) / t |
| pi * a * tri(w / (2*a)) (a > 0) | (sin(a*t) / t)**2 |
| (pi / a) * sech(pi*w / (2*a)) | sech(a*t) |
| (pi*w / a**2) * csch(pi*w / (2*a)) | sech(a*t)**2 |
| -(i*pi / a) * csch(pi*w / (2*a)) | tanh(a*t) |
| -(i*pi / a) * tanh(pi*w / (2*a)) | csch(a*t) |
| 2 * rect(w/(2*a)) / sqrt(a**2 - w**2) | J_0(a*t) |
| pi / sqrt(w**2 + a**2) | K_0(a*\|t\|) |
| (2 / (i*w)) * e**(-w**2 / (4*a**2)) | erf(a*t) |
| e**(i * w**3 / 3) | Ai(t) (Airy function) |
| -(i*pi / w) * rect(w / (2*a)) | Si(a*t) |

Higher-order patterns (inverse nth-order frequency rules):

| expression | inverse fourier transform |
|------------|---------------------------|
| (i*w)**n * F(w) | f^(n)(t) |
| F^(n)(w) | (-i*t)**n * f(t) |
| sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2/2) | H_n(t) * e**(-t**2/2) |
| n! / (a + i*w)**(n+1) | t**n * e**(-a*t) * H(t) |
| (i*w)**n | delta^(n)(t) |

==================== ADVANCED ====================

Advanced Inverse Fourier Rules:

nD Inverse Fourier Transform: F**(-1){F(k)}(x) -> (1/(2*pi)**n) * integral_(R**n) F(k) * e**(i * k . x) d^n k
Inverse Gradient Symbol: F**(-1){i*k * F(k)}(x) -> grad f(x)
Inverse Divergence Symbol: F**(-1){i*k . V_hat(k)}(x) -> div V(x)
Inverse Curl Symbol (3D): F**(-1){i*k x V_hat(k)}(x) -> curl V(x)
Inverse Laplacian Symbol: F**(-1){-||k||**2 * F(k)}(x) -> Laplacian f(x)
Inverse Riesz Potential (0 < alpha < n): F**(-1){||k||**(-alpha) * F(k)}(x) -> c_(n,alpha) * integral f(y)/||x-y||**(n-alpha) d^n y
Inverse Hilbert Transform: F**(-1){-i*sign(w) * F(w)}(t) -> H[f](t) = (1/pi) * P.V. integral f(tau)/(t - tau) dtau
Kramers-Kronig Causal Reconstruction: Re F(w) = (1/pi)*P.V. integral Im F(u)/(w-u) du (for causal f(t) = 0, t < 0, F analytic in Im w < 0)
Inverse Radon (Filtered Backprojection): f(x) -> (1/2) * (2*pi)**(1-n) * integral_(S**(n-1)) F_1D**(-1){|w|**(n-1) * F_1D{R f(theta, .)}(w)}(x . theta) dtheta (theta over the full sphere; n = 2 gives 1/(4*pi) over the full circle, 1/(2*pi) over half of it)
Inverse Fractional FT: FrFT_(-alpha){FrFT_alpha{f}} -> f
Inverse STFT (Overlap-Add / Griffin-Lim): f(t) -> (1 / ||g||_2**2) * iint STFT(tau, w) * g(t - tau) * e**(i*w*t) dw dtau / (2*pi)
Inverse CWT (Calderon Admissibility): f(t) -> (1 / C_psi) * iint W_psi f(a, b) * psi_ab(t) da db / a**2
Inverse DTFT: x[n] -> (1/(2*pi)) * integral(-pi..pi) X(e**(i*w)) * e**(i*w*n) dw
Inverse DFT (IDFT / IFFT): x[n] -> (1/N) * sum_(k=0..N-1) X[k] * e**(2*pi*i*k*n/N)
Perron Inverse Mellin (Dirichlet series): sum_(n<=x) a_n -> (1/(2*pi*i)) * integral(c-i*inf..c+i*inf) F(s)*x**s/s ds

Activation, Loss, Probability, Special, and Vector/Matrix Inverse Spectra:

| expression | inverse fourier transform |
|------------|---------------------------|
| pi*delta(w) - i*pi*csch(pi*w) | sigmoid s(x) = 1/(1 + e**(-x)) |
| (pi*w) * csch(pi*w) | s(x) * (1 - s(x)) |
| -i*pi * csch(pi*w / 2) | tanh(x) |
| (pi*w) * csch(pi*w / 2) | sech(x)**2 |
| -1/w**2 + i*pi*delta'(w) | ReLU(x) = max(0, x) |
| -pi/(w*sinh(pi*w)) + i*pi*delta'(w) | Softplus(x) = ln(1 + e**x) |
| e**(-i*mu*w - (1/2)*sigma**2*w**2) | Normal(mu, sigma) PDF |
| lambda / (lambda + i*w) | Exponential(lambda) PDF = lambda*e**(-lambda*t)*H(t) |
| (1 + i*w/beta)**(-alpha) | Gamma(alpha, beta) PDF |
| e**(-i*x0*w - gamma*\|w\|) | Cauchy(x0, gamma) PDF |
| e**(-i*mu*w) / (1 + b**2*w**2) | Laplace(mu, b) PDF |
| (e**(-i*w*a) - e**(-i*w*b)) / (i*w*(b-a)) | Uniform(a, b) PDF |
| e**(-\|c*w\|**alpha) | Symmetric alpha-Stable PDF |
| 4*pi / \|\|k\|\|**2 (3D) | 1 / \|\|x\|\| (Newtonian potential) |
| 4*pi / (\|\|k\|\|**2 + m**2) (3D) | e**(-m*\|\|x\|\|) / \|\|x\|\| (Yukawa potential) |
| (i*w*I - A)**(-1) (Hurwitz A) | e**(t*A) * H(t) (matrix exponential) |
| 2 * (-i)**n * j_n(w) | P_n(t) * rect(t / 2) |
| pi * (-i)**n * J_n(w) | T_n(t) / sqrt(1 - t**2) * rect(t / 2) |
| (i*w - 1/2)**n / (i*w + 1/2)**(n+1) | L_n(t) * e**(-t/2) * H(t) |
| Gamma(alpha) * (i*w)**(-alpha) | t**(alpha-1) * H(t) |

==================== INVERSE FOURIER CALCULATOR COVERAGE ====================

Every pair from fourier-transforms.md inverted verbatim (F(w) -> f(t)), plus Dirichlet/Cesaro/Sampling convergence forms.

Inverted Catalog Pairs (from fourier-transforms.md):

| expression (F(w)) | inverse fourier transform f(t) |
|-------------------|--------------------------------|
| 2*pi * delta(w) | 1 (constant) |
| 2*pi*C * delta(w) | C (constant) |
| 1 | delta(t) |
| e**(-i*w*t0) | delta(t - t0) |
| i*w | delta'(t) |
| (i*w)**n | delta^(n)(t) |
| 2*pi*i * delta'(w) | t |
| 2*pi * i**n * delta^(n)(w) | t**n (n >= 0 integer) |
| 1/(i*w) + pi*delta(w) | H(t) (Heaviside step) |
| 2 / (i*w) = -2*i / w (P.V.) | sign(t) |
| -i*pi * sign(w) | 1 / t (P.V.) |
| -pi * | 1 / t**2 |
| t |  |
| t | 1 / sqrt( |
| t | rect(t / T) (1 for |
| t | tri(t / T) (1- |
| (2*pi/T) * sum_k delta(w - 2*pi*k/T) | III_T(t) = sum_n delta(t - n*T) (Dirac comb) |
| 2*pi * delta(w - w0) | e**(i*w0*t) |
| 1 / (a + i*w) | e**(-a*t) * H(t) (Re(a) > 0) |
| 1 / (a - i*w) | e**(a*t) * H(-t) (Re(a) > 0) |
| t | e**(-a* |
| 1 / (a + i*w)**2 | t * e**(-a*t) * H(t) (Re(a) > 0) |
| n! / (a + i*w)**(n+1) | t**n * e**(-a*t) * H(t) (Re(a) > 0) |
| sqrt(pi / a) * e**(-w**2 / (4*a)) | e**(-a*t**2) (Re(a) > 0) |
| sqrt(2*pi) * e**(-w**2 / 2) (Gaussian eigenfunction) | e**(-t**2 / 2) |
| -i*w*sqrt(pi) / (2*a**(3/2)) * e**(-w**2 / (4*a)) | t * e**(-a*t**2) (Re(a) > 0) |
| sqrt(pi / a) * e**(i*pi/4) * e**(-i*w**2 / (4*a)) | e**(i*a*t**2) (chirp, a > 0) |
| w0 / ((a + i*w)**2 + w0**2) | e**(-a*t) * sin(w0*t) * H(t) |
| (a + i*w) / ((a + i*w)**2 + w0**2) | e**(-a*t) * cos(w0*t) * H(t) |
| (pi / a) * e**(-a* | 1 / (t**2 + a**2) (a > 0) |
| -i*pi * sign(w) * e**(-a* | t / (t**2 + a**2) (a > 0) |
| 2*pi * e**(a*w) * H(-w) | 1 / (a + i*t) (a > 0) |
| 2*pi * e**(-a*w) * H(w) | 1 / (a - i*t) (a > 0) |
| (pi / (2*a**3)) * (1 + a* | 1 / (t**2 + a**2)**2 (a > 0) |
| t | ln( |
| -2*pi * e**(-a* | ln(t**2 + a**2) (a > 0) |
| pi * (delta(w - w0) + delta(w + w0)) | cos(w0*t) |
| -i*pi * (delta(w - w0) - delta(w + w0)) | sin(w0*t) |
| pi/2*(delta(w-w0)+delta(w+w0)) + i*w / (w0**2 - w**2) | cos(w0*t) * H(t) |
| pi/(2*i)*(delta(w-w0)-delta(w+w0)) + w0 / (w0**2 - w**2) | sin(w0*t) * H(t) |
| pi * rect(w / (2*a)) (a > 0) | sin(a*t) / t |
| pi * a * tri(w / (2*a)) (a > 0) | (sin(a*t) / t)**2 |
| sqrt(pi / (2*a)) * (cos(w**2/(4*a)) + sin(w**2/(4*a))) | cos(a*t**2) (a > 0) |
| sqrt(pi / (2*a)) * (cos(w**2/(4*a)) - sin(w**2/(4*a))) | sin(a*t**2) (a > 0) |
| -i*pi * e**(- | atan(a*t) (a > 0) |
| -i*pi * (1 - e**(- | atan(1 / t) |
| (pi / a) * sech(pi*w / (2*a)) | sech(a*t) (a > 0) |
| (pi*w / a**2) * csch(pi*w / (2*a)) | sech(a*t)**2 (a > 0) |
| -(i*pi / a) * tanh(pi*w / (2*a)) | csch(a*t) (a > 0, P.V.) |
| -(i*pi / a) * csch(pi*w / (2*a)) | tanh(a*t) (a > 0, P.V.) |
| -(i*pi / a) * coth(pi*w / (2*a)) | coth(a*t) (a > 0, P.V.) |
| 2 / (i*w) | sign(t) |
| -sum_(k != 0) (i / k) * delta(w - 2*pi*k) | floor(t) - t + 1/2 (sawtooth) |
| sum_(k != 0) (i / k) * delta(w - 2*pi*k) | frac(t) - 1/2 |
| 2 / sqrt(a**2 - w**2) * rect(w / (2*a)) | J_0(a*t) (a > 0) |
| 2*(-i)**n * T_n(w/a) / sqrt(a**2 - w**2) * rect(w / (2*a)) | J_n(a*t) (a > 0, n >= 0) |
| t | K_0(a* |
| (2 / (i*w)) * e**(-w**2 / (4*a**2)) (P.V.) | erf(a*t) (a > 0) |
| e**(i * w**3 / 3) | Ai(t) (Airy) |
| -(i*pi / w) * rect(w / (2*a)) | Si(a*t) (a > 0) |
| t | Ci(a* |
| (i*w)**n * F(w) | f^(n)(t) |
| i**n * F^(n)(w) | t**n * f(t) |
| F^(n)(w) | (-i*t)**n * f(t) |
| sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2/2) | H_n(t) * e**(-t**2/2) (Hermite-Gaussian) |
| n! / (a + i*w)**(n+1) | t**n * e**(-a*t) * H(t) |
| pi*delta(w) - i*pi * csch(pi*w) | sigmoid s(x) = 1/(1+e**(-x)) |
| (pi*w) * csch(pi*w) | s(x) * (1 - s(x)) = s'(x) |
| -i*pi * csch(pi*w / 2) | tanh(x) |
| (pi*w) * csch(pi*w / 2) | sech(x)**2 = tanh'(x) |
| -1/w**2 + i*pi*delta'(w) | ReLU(x) = max(0, x) |
| 1/(i*w) + pi*delta(w) | H(x) (Heaviside step, ReLU') |
| -(1 - a)/w**2 + (1 + a)*i*pi*delta'(w) | LeakyReLU(x) = x if x>0 else a*x |
| -pi / (w * sinh(pi*w)) + i*pi*delta'(w) (distribution) | Softplus(x) = ln(1 + e**x) |
| -e**(-w**2/2) * (1 + w**2) / w**2 + i*pi*delta'(w) | GELU(x) = x * Phi(x) |
| i*pi*delta'(w) - pi**2 * coth(pi*w)*csch(pi*w) | SiLU / Swish(x) = x * s(x) |
| sqrt(pi) * e**(-w**2 / 4) | Gaussian(x) = e**(-x**2) |
| pi * rect(w / 2) | Sinc(x) = sin(x) / x |
| -i*pi * (delta(w - 1) - delta(w + 1)) | Sinusoid(x) = sin(x) |
| pi * (delta(w - 1) + delta(w + 1)) | Cosine(x) = cos(x) |
| x | Absolute(x) = |
| x | Softsign(x) = x / (1 + |
| y_hat(t) - y(t) | MSE(y_hat, y) = integral |
|  | L2 Sobolev loss |
|  | Spectral Convergence Loss |
| integral | Characteristic Function MMD Loss |
| -2*i * sin(w*d) / w**2 | Huber'(x, d) (clipped linear) |
| e**(-i*mu*w - (1/2)*sigma**2*w**2) | Normal(mu, sigma) PDF |
| lambda / (lambda + i*w) | Exponential(lambda) PDF |
| (1 + i*w/beta)**(-alpha) | Gamma(alpha, beta) PDF |
| (1 + 2*i*w)**(-k/2) | Chi-squared(k) PDF |
| e**(-i*x0*w - gamma* | Cauchy(x0, gamma) PDF |
| e**(-i*mu*w) / (1 + b**2*w**2) | Laplace(mu, b) PDF |
| (e**(-i*w*a) - e**(-i*w*b)) / (i*w*(b - a)) | Uniform(a, b) PDF |
| (sin(w*a/2) / (w*a/2))**2 | Triangular(-a, a) PDF |
| e**(lambda * (e**(-i*w) - 1)) | Poisson(lambda) PMF |
| (1 - p + p*e**(-i*w))**n | Binomial(n, p) PMF |
| p / (1 - (1-p)*e**(-i*w)) | Geometric(p) PMF |
| e**(- | Alpha-Stable(alpha, c) symmetric |
| 1F1(a; a+b; -i*w) | Beta(a, b) PDF |
| (K_(nu/2)(sqrt(nu)* | Student-t(nu) PDF |
| 2 * rect(w/(2*a)) / sqrt(a**2 - w**2) | J_0(a*t) (a > 0) |
| 2*(-i)**n * T_n(w/a) * rect(w/(2*a)) / sqrt(a**2 - w**2) | J_n(a*t) (a > 0) |
| (pi / a) * rect(w / (2*a)) | j_0(a*t) = sin(a*t)/(a*t) |
| (pi / a) * (-i)**n * P_n(w/a) * rect(w / (2*a)) | j_n(a*t) (spherical Bessel) |
| 2 * (-i)**n * j_n(w) | P_n(t) * rect(t/2) (Legendre) |
| pi * (-i)**n * J_n(w) | T_n(t) / sqrt(1-t**2) * rect(t/2) (Chebyshev) |
| (i*w - 1/2)**n / (i*w + 1/2)**(n+1) | L_n(t) * e**(-t/2) * H(t) (Laguerre) |
| (2/(i*w)) * e**(-w**2 / (4*a**2)) | erf(a*t) |
| Gamma(alpha) * (i*w)**(-alpha) | t**(alpha-1) * H(t) (0 < Re(alpha) < 1) |
| -(i*pi / w) * rect(w / (2*a)) | Si(a*t) |
| (1/2)*sqrt(pi/a)*(e**(-(w-b)**2/(4*a)) + e**(-(w+b)**2/(4*a))) | e**(-a*t**2) * cos(b*t) |
| i * k * F(k) | grad f(x) |
| i * k . V_hat(k) | div V(x) |
| i * k x V_hat(k) | curl V(x) (R**3) |
| - | Laplacian f(x) |
|  | 1 / |
|  | e**(-m* |
| V_hat_long = (k . V_hat)*k / | Helmholtz decomposition in k-space |
| (i*w*I - A)**(-1) (for Hurwitz A) | e**(t*A) * H(t) (matrix exponential) |
| 2*pi * delta(w) | 1 |
| 2*pi * i**n * delta^(n)(w) | t**n |
| 1/(i*w) + pi*delta(w) | H(t) |
| T * sin(w*T/2) / (w*T/2) | rect(t / T) |
| T * (sin(w*T/2) / (w*T/2))**2 | tri(t / T) |
| (pi / a) * e**(-a* | 1 / (t**2 + a**2) |
| -i*pi * sign(w) * e**(-a* | t / (t**2 + a**2) |
| -i*pi * sign(w) | 1 / t |
| 1 / (a + i*w) | e**(-a*t) * H(t) |
| sqrt(pi/a) * e**(-w**2 / (4*a)) | e**(-a*t**2) |
| pi * rect(w / (2*a)) | sin(a*t) / t |
| pi * a * tri(w / (2*a)) | (sin(a*t) / t)**2 |
| sqrt(pi/(2*a)) * (cos(w**2/(4*a)) + sin(w**2/(4*a))) | cos(a*t**2) |
| sqrt(pi/(2*a)) * (cos(w**2/(4*a)) - sin(w**2/(4*a))) | sin(a*t**2) |
| -i*pi * e**(- | atan(a*t) |
| (pi / a) * sech(pi*w / (2*a)) | sech(a*t) |
| (pi*w / a**2) * csch(pi*w / (2*a)) | sech(a*t)**2 |
| -(i*pi / a) * csch(pi*w / (2*a)) | tanh(a*t) |
| -(i*pi / a) * tanh(pi*w / (2*a)) | csch(a*t) |
| -(i*pi / a) * coth(pi*w / (2*a)) | coth(a*t) |
| -(2*i / w) * K_0( | asinh(t) (tempered dist.) |
| (2 / (i*w)) * e**(-w**2 / (4*a**2)) | erf(a*t) |
| 2*pi*delta(w) - (2 / (i*w)) * e**(-w**2 / (4*a**2)) | erfc(a*t) |
| -i * sqrt(pi/a) * e**(-w**2/(4*a)) * erfi(b*w / (2*sqrt(a*(a+b**2)))) | e**(-a*t**2) * erf(b*t) |
| 2 * K_0(a* | 1 / sqrt(t**2 + a**2) |
| pi * J_0(a*w) | 1 / sqrt(a**2 - t**2) * rect(t / (2*a)) |
| (1/ | ReLU (=ReLUActivation): max(0,z); z=ai*x+bi |
| (1/ | ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SLU) | SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ReSP) | ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PReNU | PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for NLReLU | NLReLU: log(a*max(0,z)+1); z=ai*x+bi |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SineReLU | SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for MinSin | MinSin: sin(z) if z>=0 else z; z=ai*x+bi |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for VLU | VLU: max(0,z)+a*sin(b*z); z=ai*x+bi |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for SoftModT) | SoftModT: z*tanh(z/a); z=ai*x+bi |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for SigLU) | SigLU: z if z>=0 else tanh(z); z=ai*x+bi |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SaRa | SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for REU | REU: z if z>=0 else a*z*exp(z); z=ai*x+bi |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ADA | ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LADA | LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for OAF) | OAF: max(0,z)+z*sigma(z); z=ai*x+bi |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FlattedTSwish) | FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePU | RePU: z**p if z>=0 else 0; z=ai*x+bi |
| -2*i * (Ci( | LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage) |
| gain * e**(-i*w*alpha) * (pi*delta(w) - i*pi*beta*csch(pi*beta*w)) | Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GainSigmoidActivation) | GainSigmoidActivation: gain/(1+alpha*exp(-beta*x)) |
| (gain/ | Tanh / TanhActivation: gain*tanh(a*x+b) |
| (gain/ | ArcTanActivation: gain*atan(a*x+b) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SigmoidAlgebraic) | SigmoidAlgebraic: sigma(t) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TripleStateSigmoidActivation) | TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SRSActivation | SRSActivation: x/(x/a+exp(-x/b)) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SCActivation) | SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for HexpoActivation | HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SincSigmoid) | SincSigmoid: sin(sigma(x))/sigma(x) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SigmoidGumbelActivation) | SigmoidGumbelActivation: sigma(x)*exp(-exp(-x)) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NewSigmoidActivation) | NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x)) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RootASigmoidActivation) | RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x))) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LogLogActivation | LogLogActivation / Gompertz: exp(-exp(-x)) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CLogLogActivation | CLogLogActivation: 1-exp(-exp(-x)) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CLogLogMActivation | CLogLogMActivation: 1-sc*exp(-pw*exp(-x)) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SechSigActivation) | SechSigActivation: (x+1/cosh(x))*sigma(x) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PSechSigActivation) | PSechSigActivation: (x+a/cosh(x+a))*sigma(x) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TanhSigActivation) | TanhSigActivation: (x+tanh(x))*sigma(x) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PTanhSigActivation) | PTanhSigActivation: (x+a*tanh(x+a))*sigma(x) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MSAF) | MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RootSigActivation | RootSigActivation: a*x/(1+sqrt(1+(a*x)**2)) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for VariantRootSigActivation | VariantRootSigActivation: x/(abs(x)+a) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for StretchedExponential) | StretchedExponential: exp(-abs(x)**beta) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for BetaSoftplus) | BetaSoftplus: log(1+exp(bb*x))/bb |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AlgebraicSigmoid) | AlgebraicSigmoid: x/sqrt(1+x**2) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for S3) | S3: sigma(x) if x<0 else x/(1+abs(x)) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for S4) | S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SILU) | SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GainSILUActivation | GainSILUActivation: x*gain/(1+alpha*exp(-beta*x)) |
| -e**(-w**2/2)*(1 + w**2)/w**2 + i*pi*delta'(w) (tempered distribution) | GELU / GELUActivation (erf): x*Phi(u) |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for GELUActivation) | GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3))) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GELUActivation) | GELUActivation (sigmoid approx): x*sigma(1.702*x) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SGELUActivation | SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2))) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CaLUActivation | CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LaLUActivation | LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CoLUActivation | CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TripleStateSwishActivation) | TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GeneralizedSwishActivation) | GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ExponentialSwishActivation) | ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for DerivativeSigmoidActivation) | DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GiSHActivation | GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LogishActivation) | LogishActivation: z*log(1+sigma(z)); z=a*x+b |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LogLogishActivation | LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ExpExpishActivation | ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SelfArctanActivation | SelfArctanActivation: z*atan(z); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PLogishActivation) | PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for PhishActivation) | PhishActivation: z*tanh(z*Phi(z)); z=a*x+b |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SuishActivation | SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TSReLUActivation) | TSReLUActivation: z*tanh(sigma(z)); z=a*x+b |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for TBSReLUActivation) | TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LogSigmoidActivation) | LogSigmoidActivation: log(sigma(z)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for dSiLUActivation) | dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for DoubleSiLUActivation) | DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MSiLUActivation) | MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TSiLUActivation) | TSiLUActivation: tanh(z*sigma(z)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ASiLUActivation) | ASiLUActivation: atan(z*sigma(z)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SwATActivation) | SwATActivation: z*sigma(atan(z)); z=a*x+b |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for RSechActivation) | RSechActivation: z/cosh(z); z=a*x+b |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for LiSHTActivation) | LiSHTActivation: z*tanh(z); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SoftPlusActivation) | SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SmishActivation) | SmishActivation: a*zz*tanh(log(1+sigma(b*zz))) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MishActivation) | MishActivation: z*tanh(log(1+exp(z))); z=a*x+b |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhExpActivation) | TanhExpActivation: z*tanh(exp(z)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SerfActivation) | SerfActivation: z*erf(log(1+exp(z))); z=a*x+b |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EANAFActivation | EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SinSigActivation) | SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SiELUActivation) | SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MaxSig) | MaxSig: max(x, sigma(x)) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ThLU) | ThLU: x if x >= 0 else tanh(x/2) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for DiffELU | DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x)) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SELU | SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326 |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RSigELU) | RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1 |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RSigELUD) | RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1 |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for HardReLUE | HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1 |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ELiSH) | ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HardELiSH | HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LSReLU | LSReLU: x/(1+\ |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for EACU) | EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \ |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LReLU | LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0 |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for IpLU | IpLU: x for x >= 0 else 1/(1+\ |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PoLU | PoLU: x for x >= 0 else (1-x)**(-a) |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftmaxActivation | SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k) |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for BetaSoftmaxActivation | BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k) |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftMax2d | SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftMin | SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k) |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for LogSumExp | LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Sparsemax | Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\ |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Entmax1_5 | Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1 |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for EntmaxBisect | EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SQMAX | SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SoftPlus) | SoftPlus: ln(1 + e**x) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Exponential | Exponential: e**(-x) |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for ETanh) | ETanh: a*e**x*tanh(x) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Symexp | Symexp: sign(x)*(e**\ |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for LAF | LAF: 1 + sign(x)*ln(\ |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for LogCosh) | LogCosh: ln(cosh(x)) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GudermannianFunction | GudermannianFunction: (2/pi)*atan(sinh(x)) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Arctid | Arctid: atan(x)**2 - x |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CombHSine | CombHSine: sinh(a*x) + asinh(a*x) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ModifiedArcSinh | ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\ |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HyperSinh | HyperSinh: sinh(x)/3 for x > 0 else x**3/4 |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for HcLSH) | HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for HybridReLUSigmoid) | HybridReLUSigmoid: relu(x) + x*sigma(x) |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for Snake | Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SBAF | SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PUAF | PUAF: \ |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ArandaOrdaz | ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PMAF | PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PRBF | PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \ |
| spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for Polyexp | Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Wave | Wave: (1 - x**2)*e**(-a*x**2) |
| spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for NCU | NCU: x - x**3 |
| spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for SPOCU | SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3 |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Probit | Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Logit | Logit: ln(x/(1-x)) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SmoothHardTanh) | SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NIPUNA) | NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0 |
| pi * rect(w / 2) | Sinc: sin(pi*x)/(pi*x), f(0)=1 |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for MexicanHatTanh) | MexicanHatTanh: tanh(x)*cos(omega*x) |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for WaveletActivation | WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t) |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for UniversalQuantumActivation) | UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u} |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MultiQuadratic | MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e] |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for InverseMultiQuadratic | InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e] |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ChaoticActivations) | ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1) |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ChaoticActivations | ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim) |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ChaoticActivations | ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim) |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for ECTR) | ECTR: mode regular: max(tanh(ln(\ |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for KDAC) | KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for kWTA | kWTA: x_i if i in topk(x, k, dim) else 0 |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for VBAF | VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for VAFSplineInterpolationAF) | VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for DY_ReLU | DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RandNNAcT) | RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \ |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for KernelAcT | KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS_General) | EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS1) | EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS2) | EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EIS3 | EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6) |
| fractional-order symbol (i*w)**alpha * F_base(w) for FractionalAdaptiveAF | FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSoftPlus) | FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z)) |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for FractionalTanh) | FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSILU1) | FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSILU2) | FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z) |
| fractional-order symbol (i*w)**alpha * F_base(w) for FractionalGELU1 | FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2))) |
| fractional-order symbol (i*w)**alpha * F_base(w) for FractionalGELU2 | FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z) |
| fractional-order symbol (i*w)**alpha * F_base(w) for FractionalELU | FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalALU) | FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalReLU | FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalLReLU | FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5 |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalPReLU | FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5 |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ApproxFractionalALU) | ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LAAF) | LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NeuronAdaptiveAF) | NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SpecialNAF) | SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MTLU | MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for CPN) | CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for Variant_CPN) | Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LuTU | LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for Variant_LuTU | Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Maxout | Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Maxout_ | Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ABU | ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MoGU_ | MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0) |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for MinMaxABU | MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for TCA | TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for TCAv2 | TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for APAF | APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GABU) | GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for DeepKroneckerNN | DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for RowdyAF | RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SLAF | SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i |
| spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for ChPAF | ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i |
| spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for LPAF | LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i |
| spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for HPAF | HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for MoGU | MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for FourierSeries | FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PAU | PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SafePAU | SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i)) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RPAU | RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ERA | ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator) |
| spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for OPAU | OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SafeOPAU | SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ARBF | ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PGELU | PGELU: y = x*Phi(x/a), per-element a |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GEU | GEU: y = Phi(x/a), per-element a (Gaussian error unit) |
| fractional-order symbol (i*w)**alpha * F_base(w) for SGT | SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for MeLU | MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for APLU | APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for APALU | APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SPLASH | SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for MBA | MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SIAF | SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SplineInterpolationAF) | SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TruG) | TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ARiA | ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params |
| fractional-order symbol (i*w)**alpha * F_base(w) for MWF | MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ExpCos | ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered) |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for AdaptiveGabor | AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for IterativeRefractoryReLU | IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for RefractoryReLU | RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for OGAB | OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for RationalTanh5_4) | RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant) |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for AdACT | AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MetaACON) | MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16 |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PReLU | PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FunPReLU | FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SAU | SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SMU | SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2 |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ErfReLU | ErfReLU: x if x>=0 else a*erf(x) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RMAF) | RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PVLU | PVLU: relu(x) + a*sin(b*x) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for HexaReLU | HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for NParameterSplineReLU | NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SoftExponential | SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PDELU | PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EDELU | EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PELU | PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveCombinationReLU) | AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSKU | RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSHU | RePSHU: 2*x - RePSKU(x) if x>=b else 0 |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSU | RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PFPLUS | PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for ReLTanh) | ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5] |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for BLU | BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ReBLU | ReBLU: BLU(x) if x>0 else 0 |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for AOAF | AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for DReLU | DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ChaoticReLU | ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AELU) | AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for SAVEInspiredSin | SAVEInspiredSin: a*sin(b*x+c) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SAVEInspiredExp | SAVEInspiredExp: a*e**(b*x) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SAVEInspiredPow | SAVEInspiredPow: a*x**(1-b) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredPowReLU | SAVEInspiredPowReLU: a*relu(x)**b |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SAVEInspiredExpSig) | SAVEInspiredExpSig: e**x/(1+e**(-a*x)) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredLinDiv | SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d)) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredFuncReLU | SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredReluFunc | SAVEInspiredReluFunc: relu(f_1(x)*f_2(x)) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveSigmoid) | AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2 |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ASSF) | ASSF: sigma(a*x) |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft) | TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TanhSoft1) | TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1 |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft2) | TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8 |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft3) | TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1 |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PSF) | PSF: sigma(x)**m |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GRA | GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8 |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for TunedSoftmax | TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x) |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for LNORM | LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for GLSoftmax | GLSoftmax: softmax(LNORM(x)) over dim |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PNORM | PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for GPSoftmax | GPSoftmax: softmax(PNORM(x)) over dim |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for FunctionalSoftMax | FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MSRF | MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for StepPlus | StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for BipolarPlus | BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SReLUPlus | SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for TSAFPlus | TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HardShrinkPlus | HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MeLUPlus | MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ELUPlus | ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SignReLU | SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SignReLUPlus | SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MishPlus | MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveSwish) | AdaptiveSwish: x*sigma(a*x) (uses ASSF) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ACON_B) | ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ACORN_C) | ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PATS) | PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for AQuLU | AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SinLU) | SinLU: (x + a*sin(b*x))*sigma(x) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ErfAct | ErfAct: x*erf(a*e**(b*x)) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PSerf | PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Swim | Swim: 0.5*x*(1 + a*x/sqrt(1+x**2)) |
| 2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexActivation | ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ModReLU | ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for zReLU | zReLU: z if 0<=arg(z)<=pi/2 else 0 |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSigmoid) | ComplexSigmoid: 1/(1+e**(-z)) (holomorphic) |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for ComplexTanh) | ComplexTanh: sinh(z)/cosh(z) (holomorphic) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSiLU) | ComplexSiLU: z*sigma(z) (holomorphic) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSoftplus) | ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexMish) | ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus) |
| tempered distribution (-i*pi*csch / STFT-windowed FFT for ComplexGELU) | ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option) |
| 2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexSoftsign | ComplexSoftsign: z/(1+abs(z)) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexGLU) | ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexLogSigmoid) | ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log) |
| weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ComplexSinc | ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire) |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for ComplexSoftmax | ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept) |
| multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for ComplexLogSoftmax | ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0) |
| 2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexCustomStringActivationLayer | ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ConvolutionActivation | ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GatedLinearUnits | GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GLUActivation | GLUActivation: f1(x1)*f2(x2) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GTUActivation) | GTUActivation: tanh(x1)*sigma(x2) |
| piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ReGLUActivation | ReGLUActivation: x1*relu(x2) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GEGLUActivation | GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SwiGLUActivation) | SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable) |
| Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EGLUActivation | EGLUActivation: x1*e**(-x2**2) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for LiGLUActivation | LiGLUActivation: x1*x2 (bilinear) |
| tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SEGLUActivation) | SEGLUActivation: sigma(x1)*e**(x2) |
| tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CustomStringActivationLayer | CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k |
| 2*pi * sum_(k=0..n) a_k * i**k * delta^(k)(w) | sum_(k=0..n) a_k * t**k (on R) |
| 2 * i**n * d^n/dw^n (sin(w)/w) | t**n * rect(t / 2) |
| 2 * (-i)**n * j_n(w) (spherical Bessel) | Legendre P_n(t) * rect(t / 2) |
| pi * (-i)**n * J_n(w) | Chebyshev T_n(t) / sqrt(1-t**2) * rect(t / 2) |
| sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2 / 2) | Hermite H_n(t) * e**(-t**2 / 2) |
| (i*w - 1/2)**n / (i*w + 1/2)**(n+1) | Laguerre L_n(t) * e**(-t/2) * H(t) |
| IFFT(FFT(p) * FFT(q)) in O(N log N) | Polynomial multiplication p(t)*q(t) via FFT |
| U(k) = rho_hat(k) / | Poisson equation Laplacian u = -rho |
| U(k) = F(k) / ( | Helmholtz equation (Laplacian + k0**2) u = -f |
| U(t, k) = U(0, k) * e**(-alpha * | Heat equation du/dt = alpha * Laplacian u |
| U(t, k) = U(0,k)*cos(c* | Wave equation d2u/dt2 = c**2 * Laplacian u |
| U(t, k) = U(0, k) * e**(-i * | Schrodinger i*du/dt = -(1/2)*Laplacian u |
| F_1D{R f(theta, .)}(w) = F_nD(w * theta) | Radon Transform R f(theta, s) (Fourier Slice) |
| F: S(R**n) -> S(R**n) is a topological isomorphism | Schwartz space S(R**n) |
| F: L**2 -> L**2 is unitary up to (2*pi)**(n/2) | L**2(R**n) (Plancherel) |
| <F{T}, phi> = <T, F{phi}> | Tempered distributions S'(R**n) |
| f in H**s <=> (1 + | Sobolev space H**s(R**n) |
| -i*pi * sign(w) | P.V.(1 / x) |
| x |  |
| X_hat[k_1..k_r] = sum x[n_1..n_r] * prod_m e**(-2*pi*i*k_m*n_m/N_m) | nD Tensor FFT over axes (d_1..d_r) |
| commutes with FFT along other modes | Mode-m Tensor-Matrix product + FFT |
| spectral expansion f = sum_j <f, phi_j> * phi_j, Laplacian phi_j = -lambda_j * phi_j | Covariant Laplacian on compact manifold M |
| C = F* * diag(FFT(c)) * F (diagonalized by DFT matrix F) | Circulant matrix C(c) |
| diagonalized by 2D DFT | Block-circulant BCCB matrix |
| embed in 2N circulant -> O(N log N) via FFT | Toeplitz matrix-vector product T*v |
| (i*w*I - A)**(-1) (resolvent for Hurwitz A) | e**(t*A) * H(t) |
| H(i*w) = C * (i*w*I - A)**(-1) * B + D | LTI system y = C * e**(t*A) * B * H(t) + D*delta(t) |
| 2D DFT I_hat(u, v) = sum_x sum_y I(x,y)*e**(-2*pi*i*(u*x/M + v*y/N)) | 2D Image / Kernel I(x, y) |
| f_hat(k) = sum_(n=0..N-1) f(n) * e**(-2*pi*i*k*n/N) | Finite Fourier Transform on Z/N Z |
| sum_(n=0..p-1) e**(2*pi*i*a*n**2/p) | Quadratic Gauss sum g(a; p) |
| sum_(1<=a<=q, gcd(a,q)=1) e**(2*pi*i*a*n/q) | Ramanujan sum c_q(n) |
| tau(chi) = sum_(a=1..q) chi(a) * e**(2*pi*i*a/q) | Gauss sum of Dirichlet character chi |
| sum_n e**(-pi*t*n**2) = (1/sqrt(t)) * sum_k e**(-pi*k**2/t) | Theta function modularity (Poisson summation) |
| M[f](s) = integral(0..inf) x**(s-1)*f(x) dx = F{f(e**u)}(i*s) | Mellin-Fourier transform on R_+^* |
| X(e**(i*w)) = sum_(n=-inf..inf) x[n] * e**(-i*w*n) | DTFT of x[n] |
| e**(-i*w*n0) | DTFT of delta[n - n0] |
| a | DTFT of a**n * u[n] ( |
| e**(-i*w*(N-1)/2) * sin(w*N/2) / sin(w/2) | DTFT of rect_N[n] (0 <= n < N) |
| X(z) | Z-Transform on unit circle z = e**(i*w) |
| f_hat(u) = sum_(x in F_2**n) f(x) * (-1)**(u . x) | Walsh-Hadamard Transform on F_2**n |
| X_t = integral(-inf..inf) e**(i*w*t) dZ(w), E[ | Stationary process X_t (Cramer spectral rep.) |
| E[e**(i*w*X_t)] = e**(t * psi(w)) (Levy-Khintchine formula) | Levy process characteristic exponent |
| spectral density S(w) ~ | Fractional Brownian Motion H in (0,1) |

==================== SENTINEL ACTIVATION LIBRARY (INVERSE SPECTRA) ====================

Inverse Fourier reconstruction of all 318 Sentinel activation families via tempered-distribution inversion, Fejer Cesaro regularization (suppressing Gibbs overshoot at kinks/jumps), and windowed IFFT.

Activation Inverse Rules:

| expression | inverse fourier transform |
|------------|---------------------------|
| Tempered spectrum F{ReLU_family}(w) | exact piecewise linear/ReLU activation (Cesaro-regularized at kink z=0) |
| Tempered spectrum F{Sigmoid_family}(w) | exact smooth sigmoid/tanh/softplus activation via contour/residue poles at w = i*n |
| Bandlimited activation spectrum F(w)*rect(w/(2*W)) | Gibbs-oscillating approximation; Fejer window (1-\|w\|/W) restores positivity/monotonicity |
| Windowed STFT/FFT activation spectrum | overlap-add IFFT reconstruction with O(N log N) complexity |

==================== POLYNOMIAL, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND ====================

Inverse Spectral Transforms across Advanced Domains:

| expression | inverse fourier transform |
|------------|---------------------------|
| IFFT(FFT(p) * FFT(q)) | exact polynomial product p(t) * q(t) in O(N log N) |
| U(k) = rho_hat(k) / \|\|k\|\|**2 (3D) | Poisson solution u(x) = (1/(4*pi)) * iiint rho(y)/\|\|x-y\|\| d^3 y |
| U(t, k) = U(0, k) * e**(-alpha*\|\|k\|\|**2*t) | Heat kernel convolution u(t, x) = (4*pi*alpha*t)**(-n/2) * integral e**(-\|\|x-y\|\|**2/(4*alpha*t)) u_0(y) d^n y |
| U(t, k) = U(0, k) * e**(-i*\|\|k\|\|**2*t/2) | Schrodinger free propagator evolution |
| IFFT_nD(X_hat) | exact nD tensor x[n_1..n_r] |
| F* * diag(lambda) * F | circulant matrix C(IFFT(lambda)) |
| H(i*w) = C * (i*w*I - A)**(-1) * B + D | LTI impulse response h(t) = C * e**(t*A) * B * H(t) + D * delta(t) |
| IDFT on Z/N Z: (1/N) sum f_hat(k)*e**(2*pi*i*k*n/N) | f(n) (exact discrete Dirichlet inversion) |
| IDTFT: (1/(2*pi)) * integral(-pi..pi) X(e**(i*w)) * e**(i*w*n) dw | x[n] (converges under discrete Dirichlet conditions; Gibbs ~8.95% at spectral edges) |
| Inverse Walsh-Hadamard on F_2**n | (1/2**n) * sum_(u in F_2**n) f_hat(u) * (-1)**(u . x) |
| Cramer spectral integral | X_t = integral(-inf..inf) e**(i*w*t) dZ(w) |

==================== INVERSION THEORY, RECOVERY AND INVERSE PROBLEMS (EXTENDED) ====================

Scope: extended handbook coverage of Fourier inversion: formulas in every normalization with conditions (L**1, L**2, pointwise, summability, distributions, measures), contour and residue inversion with Jordan's lemma, partial fractions and table lookup, inverses of products and fractional/branch-cut spectra, inverse of generalized functions, inverse DTFT/DFT/FFT and fast algorithms, inverse STFT/wavelet/Wigner/Zak/LCT, phase retrieval (Gerchberg-Saxton, Fienup, minimum phase, uniqueness), deconvolution (Wiener, Tikhonov, iterative), ill-posed inverse problems and regularization, tomography (Radon, central slice, filtered back-projection filters), inverse NUFFT, super-resolution, Prony/matrix pencil, band-limited extrapolation, multidimensional and radial inversion, numerical inversion (characteristic functions, Laplace, option pricing) and imaging/ML reconstruction. Default convention A: f(t) = (1/(2*pi)) integral F(w) e**(i*w*t) dw with F(w) = integral f(t) e**(-i*w*t) dt; spectrum columns are written in w.

Inversion in convention A: f(t) = (1/(2*pi)) * integral(-inf..inf) F(w) * e**(i*w*t) dw
Inversion in convention B (ordinary frequency): f(t) = integral F_B(xi) * e**(2*pi*i*xi*t) dxi, F_B(xi) = F_A(2*pi*xi); to invert a convention-A spectrum written in xi substitute w = 2*pi*xi and multiply dw by 2*pi
Inversion in convention C (unitary): f(t) = (1/sqrt(2*pi)) * integral F_C(w) e**(i*w*t) dw, F_C = F_A/sqrt(2*pi)
Inversion in convention D (plus sign in forward kernel, physics): f(t) = (1/(2*pi)) * integral F_D(w) e**(-i*w*t) dw; the pair f(t) <-> F_A(w) reads f(t) <-> F_A(-w)
Inverse as adjoint and unitary map: F**(-1) = F* / (2*pi) in convention A; F_C**(-1) = F_C* (unitary) and F_C**(-1) f(t) = (F_C f)(-t); F**(-1) f = (1/(2*pi)) * conj(F{conj(f)})
Inverse by reflection: F**(-1){F}(t) = (1/(2*pi)) * F{F}(-t) = (1/(2*pi)) * F{F(-.)}(t): any forward routine inverts a spectrum by evaluating at -t and dividing by 2*pi
Inverse by conjugation: F**(-1){F}(t) = (1/(2*pi)) * conj(F{conj(F)}(t)): conjugate the spectrum, apply the forward transform, conjugate and scale
Inversion theorem (L**1 pair): f in L**1 and F in L**1 -> f(t) = (1/(2*pi)) integral F e**(i*w*t) dw for almost every t, and at every t where f is continuous (f equals a continuous function a.e.)
Inversion of the Fourier transform of an L**1 function without F in L**1: only symmetric limits exist in general: f(t) = lim_(R->inf) (1/(2*pi)) integral(-R..R) F(w) e**(i*w*t) dw at points of smoothness (Dirichlet-Jordan)
Plancherel inversion (L**2): for f in L**2 the truncated inverse f_R(t) = (1/(2*pi)) integral(-R..R) F e**(i*w*t) dw converges to f in L**2 as R -> inf (limit in the mean), and ||f_R - f||_2**2 = (1/(2*pi)) integral(\|w\| > R) \|F\|**2 dw
Carleson inversion theorem: for f in L**p(R), 1 < p <= 2, the symmetric partial inverse integrals converge to f almost everywhere (Carleson-Hunt, L**2 case Carleson 1966)
Dirichlet kernel representation: f_R(t) = (f * D_R)(t) with D_R(t) = sin(R*t)/(pi*t) (convention A); integral D_R = 1 but ||D_R||_1 = infinity (growth like (4/pi**2)*ln(R*L) on (-L, L)), the source of Gibbs and of the failure of L**1 inversion
Lebesgue constants for the Fourier integral: ||D_R||_(L**1(-L, L)) ~ (4/pi**2)*ln(R*L) + O(1), so partial inverse integrals are not uniformly bounded on continuous functions (du Bois-Reymond type divergence at a point exists)
Riemann localization principle: convergence of the inversion integral at t depends only on the values of f in an arbitrarily small neighbourhood of t
Dini inversion test: if integral(0..delta) \|f(t + u) + f(t - u) - 2*s\|/u du < inf then the partial inverse integral at t converges to s
Jordan inversion test: f in L**1 of bounded variation near t -> partial inverse integral converges to (f(t+) + f(t-))/2
Lipschitz / Holder inversion test: f in L**1 and \|f(t + u) - f(t)\| <= C*\|u\|**a (0 < a <= 1) near t -> partial inverse integral converges to f(t)
Fourier integral theorem: f(t) = (1/(2*pi)) integral(-inf..inf) dw e**(i*w*t) integral(-inf..inf) f(s) e**(-i*w*s) ds for piecewise smooth f in L**1, with (f(t+) + f(t-))/2 at jumps
Cosine and sine Fourier integral theorems: f(t) = (2/pi) integral(0..inf) cos(w*t) dw integral(0..inf) f(s) cos(w*s) ds (even extension), analogously for sine (odd extension), mean of limits at jumps
Cesaro (Fejer) summability of the inversion integral: sigma_R f(t) = (1/(2*pi)) integral(-R..R) (1 - \|w\|/R) F(w) e**(i*w*t) dw = (f * K_R)(t), K_R(t) = (1 - cos(R*t))/(pi*R*t**2) >= 0, integral K_R = 1; sigma_R f -> f in L**p (1 <= p < inf) and uniformly for f in C_0, to the mean (f(t+) + f(t-))/2 at jumps
Abel-Poisson summability of the inversion integral: A_y f(t) = (1/(2*pi)) integral e**(-y*\|w\|) F(w) e**(i*w*t) dw = (P_y * f)(t) with Poisson kernel P_y(t) = y/(pi*(t**2 + y**2)); A_y f -> f as y -> 0+ at Lebesgue points, in L**p, and harmonic in the upper half plane
Gauss-Weierstrass summability of the inversion integral: W_s f(t) = (1/(2*pi)) integral e**(-s*w**2) F(w) e**(i*w*t) dw = (G_s * f)(t) with G_s(t) = e**(-t**2/(4*s))/(2*sqrt(pi*s)); W_s f -> f as s -> 0+ (solution of the heat equation u_s = u_tt with u(0) = f)
Riesz means of order delta: R_R**delta f(t) = (1/(2*pi)) integral(-R..R) (1 - \|w\|/R)**delta F(w) e**(i*w*t) dw; positive kernel for delta >= 1; delta = 1 is Cesaro, delta -> 0 is the sharp truncation
Lanczos sigma-smoothed inversion: multiply F(w) by sinc(w/R) = sin(w/R)/(w/R) on \|w\| < R; this replaces the sharp truncation (Gibbs overshoot about 9 percent of the jump) by a smoother cutoff with much smaller ringing, at the price of a wider transition
Smooth cutoff inversion: replacing the sharp window by a Schwartz cutoff chi(w/R) (chi = 1 near 0) gives the approximate identity R*(F**(-1)chi)(R*t) with integrable kernel and no Gibbs phenomenon
Inversion in S and S': F is a topological isomorphism of S(R**n) with inverse (2*pi)**(-n) times the transform with the opposite sign; on S' inversion is defined by <F**(-1)T, phi> = <T, F**(-1)phi>
Inversion for compactly supported distributions: F{u} = entire function; the inverse integral converges only in the sense of distributions (Paley-Wiener-Schwartz)
Fourier-Stieltjes inversion (measures): for a finite complex Borel measure mu with mu_hat(w) = integral e**(-i*w*t) dmu(t): mu((a, b)) + (mu({a}) + mu({b}))/2 = lim_(T->inf) (1/(2*pi)) integral(-T..T) (e**(i*w*b) - e**(i*w*a))/(i*w) * mu_hat(w) dw
Atoms from the transform: mu({t}) = lim_(T->inf) (1/(2*T)) integral(-T..T) mu_hat(w) e**(i*w*t) dw (Wiener theorem)
Bochner inversion: positive-definite continuous phi(t) = integral e**(i*w*t) dmu(w) with unique finite measure mu >= 0; mu is recovered by Levy's formula applied to phi
Inversion on the circle (Fourier series): f(t) = sum_k c_k e**(i*k*t) in L**2; Dirichlet-Jordan pointwise; Fejer uniform for continuous f; Carleson a.e. for f in L**2
Inversion of the Fourier transform of a radial function (n dimensions): g(r) = (2*pi)**(-n/2) * r**(1 - n/2) * integral(0..inf) F(kappa) J_(n/2 - 1)(kappa*r) kappa**(n/2) dkappa (the Hankel transform is its own inverse up to the factor (2*pi)**(-n))
Inversion on R**n: f(x) = (2*pi)**(-n) * integral F(k) e**(i*k.x) d**n k; polar form (2*pi)**(-n) * integral_(S**(n-1)) integral(0..inf) F(kappa*omega) e**(i*kappa*omega.x) kappa**(n-1) dkappa d omega
Inversion via heat/Poisson semigroup (approximate identity): f = lim_(eps->0) F**(-1)[e**(-eps*\|k\|**a) F] with a = 2 (Gauss-Weierstrass) or a = 1 (Abel-Poisson), valid in L**p, p < inf
Uniqueness of the inversion: if F = 0 for f in L**1 then f = 0 a.e.; the Fourier transform is injective on L**1, L**2, S', measures; it is not surjective onto C_0
Range characterization: the image of L**1 in C_0 is a proper dense subspace (open mapping); no simple description of F(L**1), but Hardy-space and Paley-Wiener descriptions exist for subclasses
Lack of surjectivity example: F(w) = tanh(w)/ln(e + \|w\|) is odd, continuous and tends to 0, yet it is not the transform of any L**1 function because for odd transforms of L**1 functions integral(1..inf) F(w)/w dw must converge, while here it diverges like integral dw/(w*ln w)
Riemann-Lebesgue consequence for inversion: if F in L**1 then f is continuous and f(t) -> 0 as \|t\| -> inf
Decay-smoothness duality for inversion: F in C**m with F, F', ..., F**(m) in L**1 implies \|f(t)\| <= C/(1 + \|t\|)**m; F with exponential decay e**(-a*\|w\|) implies f analytic in the strip \|Im t\| < a
Support from analytic continuation: F entire of exponential type tau with L**2 restriction to R implies f supported in [-tau, tau] (Paley-Wiener)
Causality from analyticity: F analytic and L**2-bounded in Im w < 0 iff f(t) = 0 for t < 0 (Hardy space H**2 of the lower half plane in convention A)
Time-limited and band-limited signals: no nonzero f has both f and F compactly supported (corollary of Paley-Wiener); inversion of a band-limited F yields an entire function of exponential type
Wiener lemma on the line: if F = c + F{g} with g in L**1, c != 0 and F(w) != 0 for every real w then 1/F = 1/c + F{h} with h in L**1; deconvolution by f is then stable in L**1
Gelfand inversion on L**1: F is injective on L**1 because the Gelfand transform of the semisimple Banach algebra L**1(R) is the Fourier transform
Hausdorff-Young inversion: G in L**q(R), 1 <= q <= 2, 1/p + 1/q = 1 -> ||F**(-1)G||_p <= (2*pi)**(-1/q) * ||G||_q in convention A (norm 1 in convention B); no such bound for q > 2
Inversion with a Bessel potential: f = G_s * g where F{g} = (1 + w**2)**(s/2) F{f}: gains/loses s derivatives; f in H**s iff (1 + w**2)**(s/2) F in L**2
Inversion and differentiation: f(t)^(n) = (1/(2*pi)) integral (i*w)**n F(w) e**(i*w*t) dw if \|w\|**n F in L**1; smoothness of f equals decay of F
Inversion and integration: if F(0) = 0 and F(w)/w in L**1 then (1/(2*pi)) integral F(w)/(i*w) e**(i*w*t) dw = integral(-inf..t) f(s) ds (antiderivative vanishing at -inf)


Contour and residue inversion (rules):

Closing-contour rule for t > 0: e**(i*w*t) decays for Im w > 0, so close the inversion contour in the upper half plane: f(t) = i * sum of Res_(w_k in Im w > 0) [F(w) e**(i*w*t)] (counterclockwise orientation gives 2*pi*i, times 1/(2*pi))
Closing-contour rule for t < 0: e**(i*w*t) decays for Im w < 0, so close in the lower half plane: f(t) = -i * sum of Res_(w_k in Im w < 0) [F(w) e**(i*w*t)] (clockwise orientation)
Jordan's lemma: if F is analytic in Im w >= 0 outside finitely many poles and F(w) -> 0 uniformly as \|w\| -> inf in the closed upper half plane, then for t > 0 the integral over the large semicircle C_R of F(w) e**(i*w*t) dw tends to 0 as R -> inf (bound pi/t * max_(C_R) \|F\|)
Jordan's lemma for the lower half plane: the same for t < 0 with F decaying in Im w <= 0
Causality in this convention: F(w) = 1/(a + i*w) (a > 0) has its pole at w = i*a in the upper half plane; for t > 0 closing upward gives f(t) = e**(-a*t), for t < 0 closing downward encloses no pole so f(t) = 0; causal signals have spectra analytic in Im w < 0 with all singularities in Im w >= 0
Simple pole contribution: if F has a simple pole at w_k with residue r_k = lim (w - w_k) F(w), then the contribution to f(t) for t > 0 (pole in Im w > 0) is i * r_k * e**(i*w_k*t)
Pole of order m: contribution i * (1/(m-1)!) * d**(m-1)/dw**(m-1) [ (w - w_k)**m F(w) e**(i*w*t) ] at w = w_k (t > 0, Im w_k > 0)
Real poles on the axis: principal value plus half residues: P.V. integral = 2*pi*i * (sum of residues in the open upper half plane) + pi*i * (sum of residues on the real axis) for t > 0; the prescription w -> w -+ i*0 selects causal or anticausal parts
Indented contour: a simple pole on the real axis contributes half of a full residue (semicircular indentation, pi*i*Res); the choice of indentation above or below defines the boundary value 1/(w -+ i*0)
Branch cuts: for F(w) with branch points on the positive imaginary axis (for example (i*w)**(-alpha), e**(-a*sqrt(i*w))) deform the contour around the cut (Hankel-type contour); the inversion integral becomes a real Laplace-type integral of the discontinuity of F across the cut times e**(-s*t)
Link with the Laplace transform: if L(s) = integral(0..inf) f(t) e**(-s*t) dt converges for Re s > sigma0 with sigma0 < 0 then F(w) = L(i*w) and f(t) = (1/(2*pi*i)) * integral(c - i*inf..c + i*inf) L(s) e**(s*t) ds for every c > sigma0 (Bromwich); the Fourier inversion is the case c = 0
Residue theorem for rational F(w) = P(w)/Q(w): if deg Q >= deg P + 1 (so F -> 0) then f(t) = i * sum_(Im w_k > 0) Res [F e**(i*w*t)] for t > 0 and f(t) = -i * sum_(Im w_k < 0) Res [F e**(i*w*t)] for t < 0; if deg Q = deg P a delta term c*delta(t) (c = lim F(w) as w -> inf) is added
Partial fractions inversion: write F(w) = c + sum_k sum_(j=1..m_k) A_(k,j)/(a_k + i*w)**j with Re a_k > 0 (causal) then f(t) = c*delta(t) + sum_k sum_j A_(k,j) t**(j-1) e**(-a_k t)/(j-1)! for t > 0
Partial fractions in the variable s = i*w: any proper rational F(w) = P(i*w)/Q(i*w) with poles s_k of Q: f(t) = sum_k Res_(s = s_k)[P(s)/Q(s) * e**(s*t)] H(t) when Re s_k < 0 for all k (stable causal system)
Heaviside cover-up for simple poles: residue at s_k of P(s)/Q(s) equals P(s_k)/Q'(s_k), so f(t) = sum_k P(s_k)/Q'(s_k) * e**(s_k*t) * H(t)
Mixed-time functions (poles on both sides): for F(w) = sum of terms with poles in Im w > 0 (decaying for t > 0 from e**(i*w_k*t)) and Im w < 0 (for t < 0): the inverse is two-sided with different analytic forms on t > 0 and t < 0 (example: 1/(w**2 + a**2) -> e**(-a*\|t\|)/(2*a))
Delay factor: e**(-i*w*T)*F(w) (T > 0) inverts to f(t - T); in the contour argument the exponent is e**(i*w*(t - T)), so the closing direction switches at t = T instead of t = 0
Convergence on the real axis: for F = O(1/\|w\|) the inverse converges conditionally (Dirichlet); F = O(1/w**2) gives absolute convergence and continuous f; faster decay gives smoother f
Asymptotics of f(t) as t -> inf from singularities of F: a pole at w = i*a gives e**(-a*t); a branch point at w = i*a with F ~ (w - i*a)**(beta) gives t**(-beta - 1)*e**(-a*t) (Darboux/Watson lemma); an algebraic singularity on the real axis gives power-law decay
Asymptotics of f(t) from the behaviour of F near w = 0: F(w) ~ c*(i*w)**(-alpha) gives f ~ c*t**(alpha - 1)/Gamma(alpha) as t -> inf (Tauberian)
Stationary phase for oscillatory spectra: F(w) = A(w) e**(i*phi(w)): f(t) ~ A(w_s) sqrt(2*pi/(\|phi''(w_s)\|)) e**(i*(phi(w_s) + w_s*t +- pi/4))/(2*pi) at the stationary point phi'(w_s) = -t
Saddle point for dispersive waves (inverse transform of e**(i*(k*x - omega(k)*t))): u(x, t) = (1/(2*pi)) integral U0(k) e**(i*(k*x - omega(k)*t)) dk ~ stationary at the group velocity x/t = omega'(k)

Rational and meromorphic spectra, F(w) -> f(t) (convention A; a, b, w0 > 0 unless noted):

| spectrum F(w) | inverse transform f(t) |
|---------------|------------------------|
| **Even rational spectra (two-sided exponentials and polynomials times them)** | |
| 1/(w**2 + a**2) | e**(-a*\|t\|)/(2*a) |
| 1/(w**2 + a**2)**2 | (1 + a*\|t\|)*e**(-a*\|t\|)/(4*a**3) |
| 1/(w**2 + a**2)**3 | (3 + 3*a*\|t\| + a**2*t**2)*e**(-a*\|t\|)/(16*a**5) |
| 1/(w**2 + a**2)**n (n >= 1) | e**(-a*\|t\|)/(2**(2*n - 1) * (n-1)! * a**(2*n - 1)) * sum_(k=0..n-1) ((2*n - 2 - k)!/(k!*(n - 1 - k)!)) * (2*a*\|t\|)**k |
| w**2/(w**2 + a**2)**2 | (1 - a*\|t\|)*e**(-a*\|t\|)/(4*a) |
| w**2/(w**2 + a**2) | delta(t) - (a/2)*e**(-a*\|t\|) |
| (w**2 + b**2)/(w**2 + a**2) | delta(t) + ((b**2 - a**2)/(2*a))*e**(-a*\|t\|) |
| 1/((w**2 + a**2)*(w**2 + b**2)) (a != b) | (e**(-a*\|t\|)/a - e**(-b*\|t\|)/b) / (2*(b**2 - a**2)) |
| 1/(w**4 + a**4) | e**(-a*\|t\|/sqrt(2)) * (cos(a*t/sqrt(2)) + sin(a*\|t\|/sqrt(2))) / (2*sqrt(2)*a**3) |
| w**2/(w**4 + a**4) | e**(-a*\|t\|/sqrt(2)) * (cos(a*t/sqrt(2)) - sin(a*\|t\|/sqrt(2))) / (2*sqrt(2)*a) |
| 1/(w**4 + 4*b**4) | e**(-b*\|t\|) * (cos(b*t) + sin(b*\|t\|)) / (8*b**3) |
| 1/(w**2 + a**2) times cos(a0*w) | (e**(-a*\|t - a0\|) + e**(-a*\|t + a0\|))/(4*a) |
| PV 1/(w0**2 - w**2) | sin(w0*\|t\|)/(2*w0) |
| w/(w**2 + a**2) (P.V.) | (i/2)*sign(t)*e**(-a*\|t\|) |
| w/(w**2 + a**2)**2 (P.V.) | (i/(4*a))*t*e**(-a*\|t\|) |
| **Causal rational spectra (poles in Im w > 0 in the variable w, i.e. s = i*w in the left half plane)** | |
| 1/((a + i*w)*(b + i*w)) (a != b) | (e**(-a*t) - e**(-b*t)) * H(t) / (b - a) |
| 1/(a + i*w)**n (n >= 1) | t**(n-1) * e**(-a*t) * H(t) / (n-1)! |
| 1/(a - i*w)**n (n >= 1) | (-t)**(n-1) * e**(a*t) * H(-t) / (n-1)! |
| 1/((a + i*w)**2 + b**2) | e**(-a*t) * sin(b*t) * H(t) / b |
| i*w/((a + i*w)**2 + b**2) | e**(-a*t) * (cos(b*t) - (a/b)*sin(b*t)) * H(t) |
| 1/(w0**2 - w**2 + 2*i*zeta*w0*w), 0 < zeta < 1 (damped oscillator) | e**(-zeta*w0*t) * sin(w_d*t) * H(t) / w_d, w_d = w0*sqrt(1 - zeta**2) |
| 1/(w0**2 - w**2 + 2*i*w0*w) (critical damping, zeta = 1) | t * e**(-w0*t) * H(t) |
| 1/(w0**2 - w**2 + 2*i*zeta*w0*w), zeta > 1 (overdamped) | e**(-zeta*w0*t) * sinh(w0*sqrt(zeta**2 - 1)*t) * H(t) / (w0*sqrt(zeta**2 - 1)) |
| 1/(1 + i*w*tau) (Debye relaxation, RC low-pass) | e**(-t/tau) * H(t) / tau |
| 1/((i*w)**2/w_c**2 + sqrt(2)*i*w/w_c + 1) (2nd-order Butterworth low-pass) | sqrt(2)*w_c * e**(-w_c*t/sqrt(2)) * sin(w_c*t/sqrt(2)) * H(t) |
| (a - i*w)/(a + i*w) (all-pass) | -delta(t) + 2*a*e**(-a*t)*H(t) |
| (a + i*w)/(b + i*w) | delta(t) + (a - b)*e**(-b*t)*H(t) |
| i*w/(a + i*w) | delta(t) - a*e**(-a*t)*H(t) |
| 1/((i*w + 0)*(a + i*w)) | (1 - e**(-a*t)) * H(t) / a (step response of a first-order low-pass) |
| 1/(i*w + 0)**n | t**(n-1) * H(t) / (n-1)! |
| 1/(i*w + 0) | H(t) (equals 1/(i*w) + pi*delta(w) in the distributional sense) |
| w0/((a + i*w)**2 + w0**2) | e**(-a*t) * sin(w0*t) * H(t) |
| 1/(1 + (i*w)**2) with w replaced by w - i*0 (undamped oscillator, causal prescription) | sin(t) * H(t) |
| e**(-i*w*T)/(a + i*w) | e**(-a*(t - T)) * H(t - T) |
| **Gaussian, exponential and hyperbolic spectra** | |
| e**(-w**2/(2*sigma**2)) | sigma * e**(-sigma**2*t**2/2) / sqrt(2*pi) |
| w**2 * e**(-a*w**2) | (1/(2*sqrt(pi*a))) * (1/(2*a) - t**2/(4*a**2)) * e**(-t**2/(4*a)) |
| e**(-a*\|w\|) | a/(pi*(a**2 + t**2)) |
| sign(w)*e**(-a*\|w\|) | i*t/(pi*(a**2 + t**2)) |
| \|w\|*e**(-a*\|w\|) | (a**2 - t**2)/(pi*(a**2 + t**2)**2) |
| e**(-a*\|w\|) * cos(b*w) | (a/(2*pi)) * (1/(a**2 + (t + b)**2) + 1/(a**2 + (t - b)**2)) |
| H(w) * e**(-a*w) | 1/(2*pi*(a - i*t)) |
| H(-w) * e**(a*w) | 1/(2*pi*(a + i*t)) |
| e**(i*a*w**2) | e**(i*pi/4) * e**(-i*t**2/(4*a)) / (2*sqrt(pi*a)) |
| e**(-i*a*w**2) | e**(-i*pi/4) * e**(i*t**2/(4*a)) / (2*sqrt(pi*a)) |
| sech(w) | (1/2)*sech(pi*t/2) |
| sech(pi*w/(2*a)) | (a/pi)*sech(a*t) |
| sech(w)**2 | t/(2*sinh(pi*t/2)) |
| pi*w/sinh(pi*w) | 1/(4*cosh(t/2)**2) (logistic density) |
| (pi*w/a**2) / sinh(pi*w/(2*a)) | sech(a*t)**2 |
| 1/cosh(w) combined with e**(i*w*T) | (1/2)*sech(pi*(t + T)/2) |
| e**(-\|w\|**alpha), 0 < alpha <= 2 | symmetric alpha-stable density: alpha = 1 gives 1/(pi*(1 + t**2)); alpha = 2 gives e**(-t**2/4)/(2*sqrt(pi)); otherwise (1/pi)*integral(0..inf) e**(-u**alpha) cos(u*t) du |
| e**(-\|w\|**alpha) for alpha > 2 | not a positive-definite spectrum: the inverse takes negative values (not a probability density) |
| (1 + w**2)**(-s) (s > 0) | (1/(sqrt(pi)*Gamma(s))) * (\|t\|/2)**(s - 1/2) * K_(s-1/2)(\|t\|) (Matern / Bessel kernel) |
| (1 + w**2)**(-1) , (1 + w**2)**(-3/2) | e**(-\|t\|)/2 ; \|t\|*K_1(\|t\|)/pi |
| 1/sqrt(a**2 + w**2) | K_0(a*\|t\|)/pi |
| K_0(a*\|w\|) | 1/(2*sqrt(t**2 + a**2)) |
| J_0(a*w) | rect(t/(2*a)) / (pi*sqrt(a**2 - t**2)) |
| J_1(w)/w | sqrt(1 - t**2) * rect(t/2) / pi |
| sin(a*w)/w | (1/2)*rect(t/(2*a)) |
| (sin(a*w)/w)**2 | (a/2) * tri(t/(2*a)) |
| (1 - cos(a*w))/w**2 | (1/2)*max(a - \|t\|, 0) |
| (1 - cos(a*w))/w | (i/2)*sign(t)*rect(t/(2*a)) (P.V.) |
| cos(a*w) | (delta(t - a) + delta(t + a))/2 |
| sin(a*w) | (delta(t + a) - delta(t - a))/(2*i) |
| w*e**(-w**2/2) | i*t*e**(-t**2/2)/sqrt(2*pi) |
| H_n(w)*e**(-w**2/2) (physicists' Hermite, n >= 0) | i**n * H_n(t) * e**(-t**2/2) / sqrt(2*pi) |
| log: ln(w**2 + a**2) (t != 0) | -e**(-a*\|t\|)/\|t\| |
| ln\|w\| (finite part) | -1/(2*\|t\|) - gamma_E*delta(t) |
| atan(w) | i*e**(-\|t\|)/(2*t) (P.V.) |
| Voigt spectrum e**(-sigma**2*w**2/2 - gamma*\|w\|) | Re[w_F((t + i*gamma)/(sigma*sqrt(2)))] / (sigma*sqrt(2*pi)), w_F the Faddeeva function e**(-z**2)*erfc(-i*z) (Voigt profile) |

Branch-cut and fractional spectra (causal inverses, t > 0 unless noted):

| spectrum F(w) | inverse transform f(t) |
|---------------|------------------------|
| (i*w + 0)**(-alpha) (alpha > 0) | t**(alpha - 1) * H(t) / Gamma(alpha) (Riemann-Liouville integral kernel) |
| (a + i*w)**(-nu) (Re nu > 0, a > 0) | t**(nu - 1) * e**(-a*t) * H(t) / Gamma(nu) |
| (i*w)**alpha (alpha not a nonnegative integer; fractional derivative) | t**(-alpha - 1) * H(t) / Gamma(-alpha) (Hadamard finite part) |
| 1/sqrt(i*w + 0) | H(t)/sqrt(pi*t) |
| sqrt(i*w) | -H(t) / (2*sqrt(pi)*t**(3/2)) (finite part) |
| e**(-a*sqrt(i*w)) (a > 0) | a * e**(-a**2/(4*t)) * H(t) / (2*sqrt(pi)*t**(3/2)) (Levy-Smirnov density) |
| e**(-a*sqrt(i*w))/sqrt(i*w) | e**(-a**2/(4*t)) * H(t) / sqrt(pi*t) |
| e**(-a*sqrt(b + i*w)) | a * e**(-b*t - a**2/(4*t)) * H(t) / (2*sqrt(pi)*t**(3/2)) |
| 1/(1 + (i*w)**alpha), 0 < alpha <= 1 | t**(alpha - 1) * E_(alpha, alpha)(-t**alpha) * H(t) (Mittag-Leffler function E_(a, b)(z) = sum_k z**k/Gamma(a*k + b)) |
| 1/((i*w)**alpha + b) | t**(alpha - 1) * E_(alpha, alpha)(-b*t**alpha) * H(t) |
| (i*w)**(alpha - beta)/((i*w)**alpha + b) | t**(beta - 1) * E_(alpha, beta)(-b*t**alpha) * H(t) |
| 1/(1 + (i*w*tau)**alpha) (Cole-Cole relaxation) | t**(alpha - 1) * E_(alpha, alpha)(-(t/tau)**alpha) * H(t) / tau**alpha |
| 1/(1 + i*w)**(1/2) | H(t) * e**(-t) / sqrt(pi*t) |
| (1 - e**(-i*w*T))/(i*w) | rect((t - T/2)/T) (boxcar of width T starting at 0) |
| (1 - e**(-i*w*T))**2/(i*w + 0)**2 | triangular pulse: t on [0, T], 2*T - t on [T, 2*T], 0 elsewhere (equals t*H(t) - 2*(t - T)*H(t - T) + (t - 2*T)*H(t - 2*T), peak T at t = T) |
| e**(-i*w*T)*(1 + i*w*tau)**(-1) | e**(-(t - T)/tau) * H(t - T)/tau (delayed first-order lag) |
| Bessel low-pass filter H(s) = 3/(s**2 + 3*s + 3) at s = i*w | (2*sqrt(3)) * e**(-3*t/2) * sin(sqrt(3)*t/2) * H(t) |
| e**(i*w)*E_1(i*w) (E_1 exponential integral, boundary value on Re s = 0 of e**s*E_1(s)) | H(t)/(1 + t) (since integral(0..inf) e**(-s*t)/(1 + t) dt = e**s*E_1(s)) |
| ln(1 + i*w) | -e**(-t)*H(t)/t (finite part at t = 0; from L{(e**(-b*t) - e**(-a*t))/t} = ln((s + a)/(s + b))) |


Inverse transforms of products, shifts and spectral operations (convention A, f = F**(-1)F, g = F**(-1)G):

| spectrum | inverse transform |
|----------|-------------------|
| F(w)*G(w) | (f * g)(t) = integral f(s) g(t - s) ds |
| (F conv G)(w) = integral F(u) G(w - u) du | 2*pi * f(t) * g(t) |
| F(a*w) (a != 0) | f(t/a)/\|a\| |
| F(w - w0) | e**(i*w0*t) * f(t) |
| e**(-i*w*T) * F(w) | f(t - T) |
| F'(w) | -i*t*f(t) |
| F**(n)(w) | (-i*t)**n * f(t) |
| i*w*F(w), (i*w)**n * F(w) | f'(t), f**(n)(t) |
| F(w)/(i*w + 0) | integral(-inf..t) f(s) ds (running integral, boundary value from Im w < 0) |
| w**2*F(w) | -f''(t) |
| F(w)/(w**2 + a**2) | (f * e**(-a*\|.\|)/(2*a))(t): solution u of -u'' + a**2*u = f |
| F(w)/(a + i*w) | (f * e**(-a*t)*H(t))(t) = integral(-inf..t) e**(-a*(t - s)) f(s) ds (first-order causal lag) |
| F(w) * (1 - e**(-i*w*T)) | f(t) - f(t - T) (backward difference) |
| F(w) * (e**(i*w*T) - e**(-i*w*T))/(2*i) = F(w)*sin(w*T) | (f(t + T) - f(t - T))/(2*i) |
| F(w) * sin(w*T/2)/(w*T/2) | (1/T) * integral(t - T/2..t + T/2) f(s) ds (moving average of width T) |
| F(w) * e**(-s*w**2) (s > 0) | (f * G_s)(t), G_s(t) = e**(-t**2/(4*s))/(2*sqrt(pi*s)) (heat semigroup, Gaussian smoothing) |
| F(w) * e**(-y*\|w\|) (y > 0) | (f * P_y)(t), P_y(t) = y/(pi*(t**2 + y**2)) (Poisson integral, harmonic extension) |
| F(w) * sign(w) | i*H[f](t), H the Hilbert transform (1/pi) P.V. integral f(s)/(t - s) ds |
| F(w) * (-i*sign(w)) | H[f](t) |
| F(w) * \|w\| | H[f'](t) = (-Laplacian)**(1/2) f (half-derivative, Dirichlet-to-Neumann map) |
| F(w) * H(w) (one-sided spectrum) | (f(t) + i*H[f](t))/2 (analytic signal divided by 2) |
| F(w) * 2*H(w) | f(t) + i*H[f](t) (analytic signal) |
| F(w) * (1 + w**2)**(-s/2) | (G_s * f)(t) with the Bessel kernel G_s (Bessel potential, s > 0) |
| F(w) * \|w\|**(-alpha) (0 < alpha < 1) | (1/(2*Gamma(alpha)*cos(pi*alpha/2))) * integral f(s) \|t - s\|**(alpha - 1) ds (Riesz potential in 1D) |
| F(w) * (a + i*w)**(-nu) | (f * t**(nu - 1) e**(-a*t) H(t)/Gamma(nu))(t) |
| F(-w) | f(-t) |
| conj(F(w)) | conj(f(-t)) |
| conj(F(-w)) | conj(f(t)) |
| F(w) real and even | f real and even |
| F(w) real and odd | f purely imaginary and odd |
| F(w) purely imaginary and odd | f real and odd |
| F(w) Hermitian (F(-w) = conj(F(w))) | f real |
| sum_k F(w - k*w0) (periodized spectrum) | (2*pi/w0) * f(t) * sum_n delta(t - 2*pi*n/w0) (ideal sampling of f in time with spacing 2*pi/w0) |
| F(w) * sum_k delta(w - k*w0) (spectrum sampling) | (1/w0) * sum_n f(t + 2*pi*n/w0) (periodization of f with period 2*pi/w0, by Poisson summation) |
| mean value and area | integral F(w) dw = 2*pi*f(0); F(0) = integral f(t) dt; integral \|F\|**2 dw = 2*pi * integral \|f\|**2 dt |
| interpolation property | F(w) = 0 for \|w\| > W implies f is entire of exponential type W and f(t) = sum_n f(n*pi/W) * sin(W*t - n*pi)/(W*t - n*pi) |

Inverse transforms of generalized functions (distributions) in the frequency variable:

| spectrum | inverse transform f(t) |
|----------|------------------------|
| delta(w) | 1/(2*pi) |
| delta(w - w0) | e**(i*w0*t)/(2*pi) |
| delta**(n)(w) | (-i*t)**n/(2*pi) |
| delta(w**2 - a**2) (a > 0) | cos(a*t)/(2*pi*a) |
| w**n | (-i)**n * delta**(n)(t) |
| sum_k delta(w - k*w0) (frequency comb) | (1/w0) * sum_n delta(t - 2*pi*n/w0) (time comb of spacing 2*pi/w0) |
| sum_k c_k * delta(w - k*w0) | (1/(2*pi)) * sum_k c_k * e**(i*k*w0*t) (periodic function, Fourier series with coefficients c_k/(2*pi)) |
| P.V. 1/w | (i/2)*sign(t) |
| P.V. 1/(w - w0) | (i/2)*sign(t)*e**(i*w0*t) |
| 1/(w - i*0) | i*H(t) |
| 1/(w + i*0) | -i*H(-t) |
| 1/(w - w0 - i*0) | i*H(t)*e**(i*w0*t) |
| 1/(w - w0 + i*0) | -i*H(-t)*e**(i*w0*t) |
| 1/(w - i*0)**n | i**n * t**(n-1) * H(t)/(n-1)! |
| 1/(w + i*0)**n | (-i)**n * (-t)**(n-1) * H(-t)/(n-1)! |
| H(w) (frequency step) | delta(t)/2 + i/(2*pi*t) (P.V.) |
| sign(w) | i/(pi*t) (P.V.) |
| \|w\| | -1/(pi*t**2) (finite part) |
| \|w\|**s (s not an even integer, s != -1, -3, ...) | -sin(pi*s/2)*Gamma(s + 1)*\|t\|**(-s - 1)/pi |
| \|w\|**(-a) (0 < a < 1) | sin(pi*a/2)*Gamma(1 - a)*\|t\|**(a - 1)/pi |
| Pf 1/\|w\| | -(gamma_E + ln\|t\|)/pi |
| w_+**lam = w**lam*H(w) (lam != -1, -2, ...) | Gamma(lam + 1) * \|t\|**(-lam - 1) * e**(i*pi*(lam + 1)*sign(t)/2) / (2*pi) |
| w**n * H(w) (n integer >= 0) | n! * (-i*t + 0)**(-n-1)/(2*pi) |
| 1/(w**2 - a**2 - i*0) (outgoing, a > 0) | i*e**(i*a*\|t\|)/(2*a) |
| 1/(w**2 - a**2 + i*0) (incoming) | -i*e**(-i*a*\|t\|)/(2*a) |
| P.V. 1/(w**2 - a**2) (a > 0) | -sin(a*\|t\|)/(2*a) (standing-wave Green function; average of the outgoing and incoming ones) |
| e**(i*a*w) , e**(-i*a*w) | delta(t + a) , delta(t - a) |
| e**(i*a*w**2) | e**(i*pi/4) * e**(-i*t**2/(4*a))/(2*sqrt(pi*a)) |
| sin(a*w)/(pi*w) (a > 0) | rect(t/(2*a))/(2*pi) |
| polynomial P(w) | P(-i*d/dt) delta(t) (finite-order differential operator applied to delta) |
| rational R(w) with poles on the real axis | sum of principal-value terms plus delta/step terms: poles at real w_k contribute (i/2)*sign(t)*Res*e**(i*w_k*t) (P.V.) plus cos/sin standing waves; boundary values select causal (w - i*0) or anticausal (w + i*0) |
| bounded measure dmu(w) | (1/(2*pi)) * integral e**(i*w*t) dmu(w) (positive-definite function if mu >= 0) |
| tempered distribution u in S' | f = F**(-1)u defined by <f, phi> = <u, F**(-1)phi>; growth of u at infinity limits smoothness of f |
| u with compact support in w | f is an entire function of exponential type with at most polynomial growth on R |


Inverse DTFT, DFT and FFT algorithms:

| statement | formula / algorithm |
|-----------|---------------------|
| inverse DTFT | x[n] = (1/(2*pi)) * integral(-pi..pi) X(e**(i*w)) e**(i*w*n) dw; X in L**2(-pi, pi) iff x in l**2; X continuous (absolutely summable x) iff x in l**1 is sufficient |
| inverse DTFT of the ideal low-pass | X = 1 on \|w\| < w_c (period 2*pi) -> x[n] = sin(w_c*n)/(pi*n) (n != 0), x[0] = w_c/pi |
| inverse DTFT of the ideal high-pass | X = 1 on w_c < \|w\| <= pi -> x[n] = delta[n] - sin(w_c*n)/(pi*n) |
| inverse DTFT of the ideal band-pass | X = 1 on w_1 < \|w\| < w_2 -> x[n] = (sin(w_2*n) - sin(w_1*n))/(pi*n) |
| inverse DTFT of the ideal differentiator i*w on (-pi, pi) | x[n] = cos(pi*n)/n = (-1)**n/n for n != 0, x[0] = 0 |
| inverse DTFT of the ideal Hilbert transformer -i*sign(w) | x[n] = (1 - cos(pi*n))/(pi*n) = 2/(pi*n) for odd n, 0 for even n |
| inverse DTFT of a rational spectrum | partial fractions in z**(-1) = e**(-i*w): 1/(1 - a*z**(-1)) -> a**n*u[n] (\|a\| < 1), then shifts; poles outside the unit circle give anticausal terms -a**n*u[-n-1] |
| inverse z-transform on the unit circle | x[n] = (1/(2*pi*i)) * contour integral X(z) z**(n-1) dz over \|z\| = 1 (region of convergence must contain the unit circle for the DTFT to exist) |
| inverse DFT (IDFT) | x[n] = (1/N) * sum_(k=0..N-1) X[k] * e**(2*pi*i*k*n/N), n = 0..N-1 |
| IDFT via the forward DFT (conjugation) | x = conj(DFT(conj(X)))/N |
| IDFT via the forward DFT (swap trick) | x = swap(DFT(swap(X)))/N, swap exchanges real and imaginary parts (no extra memory) |
| IDFT via the forward DFT (index reversal) | x[n] = DFT(X)[(-n) mod N]/N |
| unitary scaling | with the factor 1/sqrt(N) in both directions the DFT matrix is unitary: F**(-1) = F^H |
| IDFT of a conjugate-symmetric spectrum | X[N - k] = conj(X[k]) iff x real; a real-output inverse FFT (complex-to-real, c2r) needs only N/2 + 1 bins and half the work |
| c2r packing | with real x: Z[k] = (X[k] + conj(X[N/2 - k]))/2 + (i/2)*e**(2*pi*i*k/N)*(X[k] - conj(X[N/2 - k])) for k = 0..N/2 - 1; then IDFT_(N/2)(Z)[n] = x[2*n] + i*x[2*n + 1] (the half-length IDFT carries its own 1/(N/2) factor) |
| time aliasing from frequency sampling | IDFT of X[k] = X(e**(2*pi*i*k/N)) (N samples of the DTFT) gives x_p[n] = sum_r x[n + r*N], the periodic aliasing of x; exact recovery iff x is supported on N consecutive samples |
| frequency-sampling filter design | desired response H_d(w) sampled at w_k = 2*pi*k/N (linear phase e**(-i*pi*k*(N-1)/N)); h[n] = IDFT; transition samples optimized to reduce ripple |
| window method for FIR design | h[n] = h_d[n] * w[n] with h_d the (shifted) ideal impulse response and w a window (Kaiser, Hamming, ...): the inverse DTFT of the ideal response truncated by w |
| zero-padded spectrum and time interpolation | padding the DFT spectrum with zeros in the middle (splitting the Nyquist bin) and inverting yields band-limited interpolation of x by the padding factor |
| IDFT of the DFT of a zero-padded sequence | recovers the zeros: IDFT_M(DFT_M(x padded)) = x padded; IDFT_N of N of the M spectral samples gives only the aliased sequence |
| IDCT | x = DCT-III(X) scaled: for orthonormal DCT-II the inverse is the transpose (orthogonal matrix); unnormalized DCT-II inverse is (2/N) * DCT-III with the 1/2 weight on the zeroth coefficient |
| IDST, IDHT, IWHT | IDHT = DHT/N (the Hartley transform is its own inverse up to 1/N); inverse WHT = WHT/N; inverse DST-II = scaled DST-III |
| IMDCT with time-domain aliasing cancellation | y[n] = sum_k X[k] cos((pi/N)*(n + 1/2 + N/2)*(k + 1/2)), windowed and overlap-added with 50 percent overlap: aliasing terms cancel when w[n]**2 + w[n + N]**2 = 1 (Princen-Bradley) |
| inverse 2D DFT | x[m, n] = (1/(M*N)) sum_(u, v) X[u, v] e**(2*pi*i*(u*m/M + v*n/N)): row-column IFFTs |
| circulant system C*x = b | x = IDFT(DFT(b)/DFT(c)) when all DFT(c) are nonzero: O(N log N) solve |
| Toeplitz system via circulant embedding / preconditioning | embed in a 2N circulant for products; solve T*x = b by preconditioned conjugate gradient with a circulant preconditioner (Strang or T. Chan), O(N log N) per iteration with superlinear convergence for Wiener-class symbols |
| inverse of a Toeplitz matrix | Gohberg-Semencul formula: T**(-1) expressed with two triangular Toeplitz matrices built from the first and last columns of T**(-1): products in O(N log N) |
| numerical error of the IFFT | same as the forward FFT: relative rms error O(eps*sqrt(log N)); round trip IFFT(FFT(x)) = x up to this error |
| inverse FFT counts | an N-point IFFT costs the same as an FFT (plus N scalings by 1/N, usually folded into the last stage or into the filter spectrum) |
| conditioning of partial inverse DFT | recovering a sequence supported on T from a block of consecutive frequencies Omega is governed by the discrete prolate spheroidal (Slepian) operator: about \|T\|*\|Omega\|/N eigenvalues are near 1 and the rest decay exponentially, so the inverse problem is severely ill-conditioned beyond that number of degrees of freedom |
| recovery from erased samples (Donoho-Stark) | if the DFT of x is supported on a set Omega and a set E of samples is erased, x is uniquely determined by the remaining samples whenever \|E\|*\|Omega\| < N (since \|\|P_E P_Omega\|\|**2 <= \|E\|*\|Omega\|/N < 1) |

Inverse of time-frequency, wavelet and linear canonical transforms:

| transform | inversion formula |
|-----------|-------------------|
| inverse STFT, continuous | f(s) = (1/(2*pi*\|\|g\|\|_2**2)) * double integral V_g f(t, w) g(s - t) e**(i*w*s) dw dt, with V_g f(t, w) = integral f(u) conj(g(u - t)) e**(-i*w*u) du |
| inverse STFT, discrete overlap-add | x[n] = sum_m w_s[n - m*R] * IDFT(X_m)[n - m*R] / sum_m w_a[n - m*R] * w_s[n - m*R]; perfect reconstruction needs the denominator to be a nonzero constant (NOLA/COLA conditions) |
| COLA condition (analysis window only) | sum_m w[n - m*R] = constant for all n (R the hop): rectangular R = N, Hann R = N/2 or N/4, Hamming R = N/2 or N/4 |
| NOLA (nonzero overlap-add) condition for analysis and synthesis windows | sum_m w_a[n - m*R]*w_s[n - m*R] != 0 for all n: guarantees stable weighted-overlap-add reconstruction |
| Griffin-Lim inverse STFT from magnitude | iterate X_(k+1) = STFT(ISTFT(\|X\| * e**(i*arg X_k))): monotonically decreases the inconsistency \|\|\|X\| - \|STFT(x)\|\|; converges to a local optimum, phase accurate up to sign/shift ambiguities |
| STFT consistency | an array X is the STFT of some signal iff X = STFT(ISTFT(X)) (reproducing kernel equation: X(t, w) = (1/(2*pi*\|\|g\|\|**2)) double integral X(t', w') K(t, w; t', w') dt' dw') |
| Gabor expansion inversion | f = sum_(m, n) <f, g_(m,n)> * gamma_(m,n) with gamma = dual window (S**(-1) g) for a Gabor frame; Wexler-Raz biorthogonality <gamma, g_(m/b, n/a)> = a*b*delta |
| Zak transform inversion | f(t) = (1/sqrt(a)) * integral(0..1) Z_a f(t, w) dw (with Z_a f(t, w) = sqrt(a) sum_k f(t + k*a) e**(-2*pi*i*k*w)) |
| inverse Wigner distribution (up to a phase) | f(t) * conj(f(0)) = (1/(2*pi)) * integral W_f(t/2, w) e**(i*w*t) dw: a signal is determined by its Wigner distribution up to a constant phase factor |
| inverse ambiguity function | W_f is the symplectic 2D Fourier transform of A_f: W_f(t, w) = (1/(2*pi)) double integral A_f(tau, nu) e**(i*(nu*t - w*tau)) dtau dnu |
| inverse Cohen-class distribution | not unique in general: for kernel phi with zeros the signal cannot be recovered; with phi never zero f is recovered up to a phase from the 2D inverse transform of C_f/phi |
| inverse CWT (Calderon) | f(t) = (1/C_psi) * double integral W_psi f(a, b) * \|a\|**(-1/2) * psi((t - b)/a) da db/a**2 (C_psi = integral \|Psi(w)\|**2/\|w\| dw) |
| inverse discrete wavelet transform | x = sum_k c_(J,k) phi_(J,k) + sum_(j <= J, k) d_(j,k) psi_(j,k): synthesis with the reconstruction filters; perfect reconstruction iff H(w)*conj(H~(w)) + H(w + pi)*conj(H~(w + pi)) = 2 (biorthogonal conditions) |
| inverse fractional Fourier transform | F_(-alpha) F_alpha = I: the inverse is the fractional transform of angle -alpha (kernel the complex conjugate) |
| inverse linear canonical transform | for (a, b; c, d) the inverse LCT has parameter matrix (d, -b; -c, a) |
| inverse Hilbert transform | H**(-1) = -H on L**2 (zero-mean for L**p, p < inf): f = -H[H[f]] |
| inverse Hartley transform | f(t) = (1/(2*pi)) * integral H(w) cas(w*t) dw (self-inverse up to 2*pi) |
| inverse Mellin transform | f(x) = (1/(2*pi*i)) * integral(c - i*inf..c + i*inf) M(s) x**(-s) ds (Fourier inversion in the variable log x) |
| inverse Hankel transform | f(r) = integral(0..inf) F(kappa) J_nu(kappa*r) kappa dkappa (self-reciprocal pair H_nu H_nu = I) |
| inverse Fourier-Bessel / Hankel for radial functions in R**n | g(r) = (2*pi)**(-n/2) * r**(1 - n/2) * integral F(kappa) J_(n/2 - 1)(kappa*r) kappa**(n/2) dkappa |
| inverse Abel transform | if g(y) = 2 * integral(y..inf) f(r) r dr/sqrt(r**2 - y**2) then f(r) = -(1/pi) * integral(r..inf) g'(y) dy/sqrt(y**2 - r**2) |
| Abel-Fourier-Hankel cycle | for radial f in R**2 the 1D Fourier transform of its Abel transform (line-integral projection) equals the 2D transform: F_1[A f](k) = 2*pi * integral(0..inf) f(r) J_0(k*r) r dr (central slice theorem); inversion by the Hankel transform followed by the inverse Abel formula |
| inverse Radon transform (parallel beam, 2D) | f(x, y) = (1/(4*pi**2)) integral(0..pi) integral(-inf..inf) \|w\| * G(theta, w) e**(i*w*(x*cos(theta) + y*sin(theta))) dw dtheta, G(theta, w) = F_1{R f(theta, .)}(w) |
| inverse Radon, Hilbert form (2D) | f(x) = (1/(2*pi)) * integral(0..pi) H[d/ds R f(theta, s)](x.theta) dtheta (Radon inversion via the Hilbert transform of the derivative of the projection) |
| inverse Radon in R**n | f(x) = (1/2) * (2*pi)**(1 - n) * integral_(S**(n-1)) F_1**(-1){\|w\|**(n-1) F_1{R f(theta, .)}(w)}(x.theta) d theta; local (differential operator) for odd n, nonlocal (Hilbert transform) for even n |
| inverse quantum Fourier transform | QFT**(-1) = QFT^dagger: run the QFT circuit in reverse with conjugated phase gates (O(n**2) gates) |
| inverse Fourier transform on a finite abelian group | f(g) = (1/\|G\|) * sum_(chi in G^) f^(chi) chi(g) |
| inverse Fourier transform on a nonabelian finite group | f(g) = (1/\|G\|) * sum_rho d_rho * tr(rho(g**(-1)) f^(rho)) |
| inverse spherical harmonic transform | f(theta, phi) = sum_(l, m) f_lm Y_lm(theta, phi), f_lm = integral f conj(Y_lm) d Omega; fast algorithms O(L**2 log**2 L) |


Phase retrieval, minimum phase and spectral factorization:

| statement | formula / algorithm |
|-----------|---------------------|
| phase retrieval problem | recover f (or x) from \|F\| alone (plus constraints such as support, positivity, known intensity in another plane); the autocorrelation f star f = IFT(\|F\|**2) is always available (Patterson function) |
| trivial ambiguities | f(t) -> e**(i*phi)*f(t), f(t) -> f(t - t0), f(t) -> conj(f(-t)) all have the same Fourier magnitude (global phase, translation, conjugate-flip); solutions are unique only modulo these |
| one-dimensional non-uniqueness | a finite sequence of length N has a polynomial z-transform with N - 1 zeros; reflecting any subset of zeros z_k -> 1/conj(z_k) keeps \|F\| (up to a constant factor), giving up to 2**(N - 1) zero-reflection choices (some related by the trivial ambiguities) with the same magnitude |
| two-dimensional uniqueness (Bruck-Sodin, Hayes) | a 2D (or higher) finitely supported signal whose z-transform is irreducible over the complex polynomials is uniquely determined by \|F\| up to the trivial ambiguities; irreducible polynomials are generic, so almost all 2D signals are unique |
| oversampling condition | sampling \|F\| at least twice per dimension (oversampling ratio > 2 in each dimension, i.e. autocorrelation support covered) is needed to capture the autocorrelation; the number of intensity data must exceed the number of unknowns (in 2D about twice as many) |
| Gerchberg-Saxton algorithm | iterate: F_k = FFT(g_k); G_k = \|F_known\| * F_k/\|F_k\|; g'_k = IFFT(G_k); g_(k+1) = P_support(g'_k) (or replace the magnitude by the known object-plane magnitude); the error \|\|\|F_k\| - \|F\|\|_2 is non-increasing |
| error reduction (Fienup) | same as Gerchberg-Saxton with a support/positivity constraint in object space: g_(k+1) = P_S P_M g_k; equivalent to alternating projections onto the Fourier-magnitude set M and the object constraint set S; monotone but stagnates in local minima |
| hybrid input-output (HIO) | g_(k+1)(t) = g'_k(t) if t satisfies the object constraints, g_k(t) - beta*g'_k(t) otherwise (beta ~ 0.5 to 1); escapes stagnation, not monotone |
| difference map (Elser) | x_(k+1) = x_k + beta*(P_A(f_B(x_k)) - P_B(f_A(x_k))) with f_A(x) = P_A(x) - (P_A(x) - x)/beta and f_B(x) = P_B(x) + (P_B(x) - x)/beta; fixed points give solutions of the intersection problem; beta = 1 reduces to Douglas-Rachford |
| relaxed averaged alternating reflections (RAAR) | x_(k+1) = beta*(x_k + R_S R_M x_k)/2 + (1 - beta)*P_M x_k with reflections R = 2P - I; more robust than HIO in the presence of noise |
| Douglas-Rachford splitting for phase retrieval | x_(k+1) = (x_k + R_S R_M x_k)/2; converges for convex sets, serves as a heuristic for the nonconvex magnitude constraint |
| charge flipping (Oszlanyi-Suto) | flip the sign of electron density below a threshold delta, Fourier transform, keep the calculated phases with the observed amplitudes (zero for unobserved reflections), inverse transform, repeat; ab initio crystal structure solution without prior phases |
| shrinkwrap | HIO or RAAR with the support updated periodically by thresholding a Gaussian-blurred current estimate (self-consistent support) |
| Wirtinger flow | minimize f(z) = (1/(2m)) sum_r (\|a_r^H z\|**2 - y_r)**2 by gradient descent from a spectral initialization; converges linearly to the global solution for Gaussian measurements with m >= C*n*log n samples (Candes-Li-Soltanolkotabi) |
| PhaseLift | lift to the rank-one matrix X = x*x^H, solve min trace(X) s.t. \|a_r^H X a_r\| = y_r, X >= 0 (semidefinite program): exact recovery for m >= C*n random Gaussian measurements (Candes-Strohmer-Voroninski) |
| PhaseCut | semidefinite relaxation min over unit-modulus phases u of u^H M u with M = diag(b)(I - A A^+)diag(b) for measurements b = \|A x\| (Waldspurger-d'Aspremont-Mallat) |
| ptychography (PIE, ePIE) | scanning a localized probe with overlapping illuminated regions (overlap about 60 to 70 percent) gives redundant Fourier-magnitude data; update object O_(k+1) = O_k + alpha*conj(P)*(psi' - psi)/max\|P\|**2 and the probe analogously; uniqueness follows from the overlap |
| Fourier ptychography | LED-array illumination shifts the object spectrum in the pupil; synthetic aperture NA_total = NA_objective + NA_illumination; phase retrieval by sequential or alternating projections combining low-resolution intensity images |
| holography and phase from two planes | off-axis hologram resolves phase by the carrier frequency; two or more intensity planes (Gerchberg-Saxton, Fienup) or the transport-of-intensity equation k*dI/dz = -div(I*grad phi) recover phase |
| transport-of-intensity equation | k * dI/dz = -div(I * grad(phi)) for paraxial fields of intensity I and phase phi; for nearly uniform I = I0: Laplacian(phi) = -k*(dI/dz)/I0, solved by FFT as phi = (k/I0) * F**(-1)[F{dI/dz}/\|w\|**2] (zero frequency excluded) |
| Hilbert transform relation for minimum phase | for F analytic and zero-free in Im w < 0 (causal minimum-phase, convention A) with ln F of controlled growth: arg F(w) = -H[ln\|F\|](w) with H the Hilbert transform in the variable w (check: F = 1/(a + i*w) gives ln\|F\| = -ln(a**2 + w**2)/2 and arg F = -atan(w/a)); the magnitude determines the minimum-phase phase uniquely |
| cepstrum | c[n] = IDFT(log \|X[k]\|) (real cepstrum); complex cepstrum c^[n] = IDFT(log X[k]) with unwrapped phase |
| minimum-phase reconstruction from the magnitude | fold the real cepstrum: c_min[0] = c[0], c_min[n] = 2*c[n] for 0 < n < N/2, c_min[N/2] = c[N/2], c_min[n] = 0 for n > N/2; then X_min = exp(DFT(c_min)); the result has the prescribed magnitude and zeros inside the unit circle |
| homomorphic deconvolution | log of the spectrum turns convolution into addition: x1 * x2 -> c^1 + c^2; separate in the quefrency domain, exponentiate back |
| Fejer-Riesz theorem | a trigonometric polynomial r(w) = sum_(k=-n..n) r_k e**(i*k*w) >= 0 on the circle can be written r(w) = \|p(e**(i*w))\|**2 with a polynomial p of degree n (zeros of p can be chosen in the closed unit disc: minimum phase factor) |
| Kolmogorov-Szego spectral factorization | a spectral density S(w) with integral ln S(w) dw > -inf factors as S = \|H(e**(i*w))\|**2 with H analytic and zero-free in the unit disc (outer function): H = exp((1/(4*pi)) integral (e**(i*w) + z)/(e**(i*w) - z) ln S(w) dw) |
| Szego-Kolmogorov prediction error | minimal one-step prediction error variance sigma_p**2 = exp((1/(2*pi)) integral(-pi..pi) ln S(w) dw) |
| Wiener-Hopf factorization | S(w) = S_+(w)*S_-(w) with S_+ analytic in the upper half plane (causal) and S_- = conj(S_+); causal Wiener filter H = (1/S_+) * [S_xd/S_-]_+ where [.]_+ is the causal projection (partial fractions, causal part) |
| uniqueness of the phase from analyticity | an entire function of exponential type with zeros reflected across the real axis has the same magnitude on R: uniqueness in the Paley-Wiener class requires extra information (Walther 1963) |

Deconvolution and linear inverse filters (model y = h * x + n, Y = H X + N in frequency):

| method | formula |
|--------|---------|
| naive inverse filter | X_hat(w) = Y(w)/H(w): noise amplified by 1/\|H\|; undefined at zeros of H; unstable for band-limited or decaying H |
| noise amplification of the inverse filter | E\|X_hat - X\|**2 = integral S_n(w)/\|H(w)\|**2 dw/(2*pi): diverges when \|H\| decays at the rate of the noise-free signal spectrum |
| Wiener deconvolution filter | G(w) = conj(H(w))/(\|H(w)\|**2 + S_n(w)/S_x(w)); X_hat = G*Y minimizes E\|x - x_hat\|**2 over linear shift-invariant filters |
| Wiener filter with constant noise-to-signal ratio | G = conj(H)/(\|H\|**2 + K), K = sigma_n**2/sigma_x**2 (the common regularized inverse filter) |
| minimum mean-square error of the Wiener filter | MSE = (1/(2*pi)) * integral S_x*S_n/(\|H\|**2*S_x + S_n) dw |
| Wiener denoising (H = 1) | G = S_x/(S_x + S_n): attenuates frequencies where the signal-to-noise ratio is low |
| orthogonality principle | the error x - x_hat is uncorrelated with the data y for the Wiener solution: S_(xy) = G * S_yy |
| Tikhonov regularization | X_lambda = argmin \|\|h*x - y\|\|**2 + lambda*\|\|L x\|\|**2 -> X_lambda(w) = conj(H)*Y/(\|H\|**2 + lambda*\|L(w)\|**2); L = I gives the Wiener filter with K = lambda, L = derivative gives \|L\|**2 = w**2 |
| Tikhonov with smoothness penalty | X_lambda = conj(H)*Y/(\|H\|**2 + lambda*(1 + w**2)**s): filters out high frequencies faster than white-noise Wiener; Sobolev regularization |
| truncated spectral inverse | X_hat = Y/H for \|H(w)\| > eps, 0 otherwise (spectral cutoff = truncated SVD in the Fourier domain) |
| Landweber iteration | x_(k+1) = x_k + tau*h^* * (y - h * x_k), 0 < tau < 2/max\|H\|**2: spectrum X_k = (1 - (1 - tau*\|H\|**2)**k) * Y/H, a polynomial spectral filter; k acts as regularization parameter |
| Van Cittert iteration | x_(k+1) = x_k + (y - h * x_k): the case tau = 1 with H real in [0, 1] |
| conjugate gradients on the normal equations (CGLS) | regularization by early stopping: iterate k plays the role of lambda; each iteration costs two FFT convolutions |
| Richardson-Lucy (Poisson noise) | x_(k+1) = x_k * [ h^~ * (y/(h * x_k)) ] (elementwise, h^~(t) = h(-t)): preserves positivity and total flux, increases the Poisson likelihood monotonically; amplifies noise at large k |
| Morozov discrepancy principle | choose lambda so that \|\|h * x_lambda - y\|\| = delta (noise level): for Tikhonov regularization with source condition x in range((K*K)**mu), 0 < mu <= 1, the error is O(delta**(2*mu/(2*mu + 1))) |
| L-curve and GCV | L-curve: corner of the log-log plot of \|\|x_lambda\|\| versus \|\|h * x_lambda - y\|\|; generalized cross-validation GCV(lambda) = \|\|(I - A_lambda) y\|\|**2/(trace(I - A_lambda))**2 minimized over lambda |
| Picard condition | the problem K x = y with singular system (sigma_k, u_k, v_k) has a solution in L**2 iff sum_k \|<y, u_k>\|**2/sigma_k**2 < inf; noisy coefficients violate it beyond the noise floor |
| Fourier singular values of convolution | for K = h * (periodic), singular values are \|H(w_k)\|, singular functions e**(i*w_k*t): the Tikhonov filter factors are \|H\|**2/(\|H\|**2 + lambda) |
| Hadamard well-posedness | existence, uniqueness, continuous dependence on data; Fourier-multiplier inverses 1/H with \|H\| -> 0 at inf violate the third condition |
| degree of ill-posedness | symbol decaying like \|w\|**(-a) (a > 0) gives a mildly ill-posed problem (Radon a = 1/2, integration a = 1, Abel a = 1/2); symbol e**(-c*\|w\|**p) (heat equation backward, Laplace inversion, Gaussian blur) gives a severely ill-posed problem |
| blur transfer functions | Gaussian blur e**(-sigma**2*\|k\|**2/2); motion blur of length L: sinc(w*L/2)*e**(-i*w*L/2) (zeros at w = 2*pi*n/L: information lost); defocus (pillbox of radius R): 2*J_1(\|k\|*R)/(\|k\|*R) (zeros at roots of J_1) |
| blind deconvolution ambiguities | y = h * x is invariant under x -> a*x(. - s), h -> h(. + s)/a and under mixing of common factors in the z-transform; uniqueness needs priors (sparsity, positivity, minimum support, low rank) |
| matched filter | the linear filter maximizing the output SNR at time T for known signal s in noise of spectrum S_n is H(w) = c * conj(S(w)) * e**(-i*w*T)/S_n(w); output SNR = (1/(2*pi)) integral \|S\|**2/S_n dw |
| inverse filtering of the backward heat equation | u(0) = F**(-1)[e**(D*k**2*t) U(t)]: noise amplified by e**(D*k**2*t); truncating at \|k\| <= k_c = sqrt(ln(1/delta)/(D*t)) bounds the amplification by 1/delta and gives only logarithmic stability: error ~ (ln(1/delta))**(-p/2) for solutions bounded in H**p |
| deconvolution with total variation (Rudin-Osher-Fatemi) | min_x \|\|h * x - y\|\|**2/2 + lambda*TV(x): edge-preserving; solved by primal-dual splitting using FFT for the convolution step |
| plug-and-play and unrolled FFT solvers | ADMM or half-quadratic splitting alternate an FFT-domain Wiener-type solve X = F**(-1)[(conj(H)Y + rho*Z_hat)/(\|H\|**2 + rho)] with a denoiser step (learned prior) |
| Wiener-Hopf causal deconvolution | for causal H the optimal causal estimator uses the spectral factorization of \|H\|**2*S_x + S_n and the causal projection of the cross-spectrum |
| Kalman-Bucy as the recursive Wiener filter | for rational spectra the causal Wiener filter equals the steady-state Kalman filter (algebraic Riccati equation) |


Tomography, Radon inversion and filtered back-projection filters (ordinary frequency nu used for the ramp filter, convention B unless stated; g_theta(s) = R f(theta, s)):

| statement | formula |
|-----------|---------|
| Radon transform (2D) | R f(theta, s) = integral f(s*cos(theta) - u*sin(theta), s*sin(theta) + u*cos(theta)) du = line integral along the line x.theta = s |
| central slice theorem | F_1{R f(theta, .)}(w) = F_2{f}(w*cos(theta), w*sin(theta)) (1D transform of a projection equals the 2D transform along a line through the origin at angle theta) |
| direct Fourier reconstruction | interpolate the polar samples F_2{f}(w*theta) to a Cartesian grid (gridding or the pseudo-polar FFT) and apply the 2D inverse FFT |
| back-projection operator | (R# g)(x) = integral(0..pi) g(theta, x.theta) dtheta (adjoint of R); R# R f = f * (1/\|x\|) in 2D (blurring kernel 2/\|x\| over theta in [0, 2*pi), 1/\|x\| over [0, pi)) |
| filtered back-projection (parallel beam) | f(x, y) = integral(0..pi) Q_theta(x*cos(theta) + y*sin(theta)) dtheta, Q_theta(s) = integral S_theta(nu) \|nu\| e**(2*pi*i*nu*s) dnu with S_theta = F{g_theta} (Kak-Slaney form) |
| FBP as filtering of projections | Q_theta = g_theta * h with the ramp-filter kernel h = F**(-1){\|nu\|} = -1/(2*pi**2*s**2) (finite part); then back-project |
| ramp filter in angular frequency | H(w) = \|w\|/(4*pi**2) in convention A with f = integral_0^pi integral G \|w\| e**(i*w*s) dw dtheta/(4*pi**2) |
| Ram-Lak (ramp) filter | H(nu) = \|nu\| for \|nu\| <= 1/(2*tau) (sampling interval tau): kernel h[0] = 1/(4*tau**2), h[n] = 0 (n even, n != 0), h[n] = -1/(pi**2*n**2*tau**2) (n odd) |
| Shepp-Logan filter | H(nu) = \|nu\| * sin(pi*nu*tau)/(pi*nu*tau): kernel h[n] = -2/(pi**2*tau**2*(4*n**2 - 1)) for all integer n (h[0] = 2/(pi**2*tau**2)) |
| cosine filter | H(nu) = \|nu\| * cos(pi*nu*tau) for \|nu\| <= 1/(2*tau) |
| generalized Hamming / Hann filters | H(nu) = \|nu\| * (alpha + (1 - alpha)*cos(2*pi*nu*tau)) with alpha = 0.54 (Hamming) or 0.5 (Hann) for \|nu\| <= 1/(2*tau) |
| Butterworth filter | H(nu) = \|nu\| / (1 + (\|nu\|/nu_c)**(2*n)) with cutoff nu_c and order n |
| effect of the window on resolution and noise | the apodized ramp suppresses high-frequency noise (noise variance amplified by \|nu\|**2 in the plain ramp) at the cost of resolution; Ram-Lak has the highest resolution and noise, Hann the lowest |
| sampling requirement | for an object of diameter D resolved to detector spacing tau: number of projections over 180 degrees N_theta ~ (pi/2) * N_detector (= pi*D/(2*tau)); fewer views give streak artifacts |
| fan-beam FBP (equiangular, source distance D) | weight each projection by D*cos(gamma), convolve with g(gamma) = (1/2)*(gamma/sin(gamma))**2 * h(gamma), back-project with the weight 1/L(x, beta)**2 (L the source-to-pixel distance) |
| Helgason-Ludwig range conditions | g(theta, s) = R f(theta, s) for f in S iff g is even (g(theta + pi, -s) = g(theta, s)), rapidly decaying, and each moment integral s**k g(theta, s) ds is a homogeneous polynomial of degree k in (cos(theta), sin(theta)) |
| ill-posedness of the Radon inversion | R is smoothing of order (n - 1)/2 in Sobolev scales: \|\|R f\|\|_(H**(s + (n-1)/2)) ~ \|\|f\|\|_(H**s); the inversion amplifies noise by \|w\|**((n-1)/2) (the ramp filter); mildly ill-posed |
| limited-angle tomography | with angular range < pi (missing wedge), F_2{f} is unknown in a double cone: stable reconstruction impossible; streaks along missing directions; singularities with normals in the missing range are invisible (microlocal analysis) |
| interior and truncated problems | exact interior (region-of-interest) reconstruction is non-unique without extra knowledge (Natterer; Kudo et al.); lambda-tomography recovers edges via (-Laplacian)**(1/2) R# R f |
| Tuy data sufficiency (cone-beam) | exact 3D reconstruction needs every plane through the object to meet the source orbit; Grangeat/Katsevich formulas, Feldkamp-Davis-Kress approximation for circular orbits |
| Radon transform in 3D (plane integrals) | f(x) = -(1/(8*pi**2)) * Laplacian_x integral_(S**2) R f(theta, x.theta) d theta (local inversion; contrast with the nonlocal 2D formula) |
| iterative tomography | ART (Kaczmarz): x_(k+1) = x_k + lambda*(y_i - a_i.x_k) a_i/\|\|a_i\|\|**2; SIRT: x_(k+1) = x_k + C*A^T*R*(y - A*x_k); MLEM (Poisson, PET): x_(k+1) = x_k * A^T(y/(A*x_k)) / (A^T*1); OSEM for acceleration |
| attenuated Radon transform (SPECT) | inversion by Novikov's explicit formula (2002) for the attenuation a(x) known |
| diffraction tomography | Fourier diffraction theorem: the 1D Fourier transform of the scattered field measured on a line gives the 3D object spectrum on a semicircle (2D) or spherical cap (3D) of radius k0 (Ewald sphere): O(k0*(s_hat - s_hat_0)) |
| X-ray CT reconstruction quality | cupping/beam hardening: polychromatic beams break the linearity of the Radon model; Hounsfield unit HU = 1000*(mu - mu_water)/mu_water |

Super-resolution, line spectra recovery and band-limited extrapolation:

| statement | formula / result |
|-----------|------------------|
| Prony's method | K exponentials x[n] = sum_k c_k z_k**n are determined by 2K samples: solve the Hankel system for the annihilating polynomial p(z) = prod (z - z_k) = sum a_j z**j (a_K = 1), find its roots z_k, then solve the Vandermonde system for c_k |
| annihilating filter | the filter a with sum_j a_j x[n + j] = 0 for all n annihilates the K-term exponential sum; its roots are the nodes z_k = e**(i*w_k) (frequencies) |
| matrix pencil (Hua-Sarkar) | Y0 = [x[i + j]], Y1 = [x[i + j + 1]] (Hankel, size L x (N - L)): the signal poles z_k are the nonzero generalized eigenvalues of Y1 - z*Y0 (rank K); more robust than Prony in noise |
| ESPRIT for line spectra | rotational invariance of the signal subspace: Psi = (U_1^H U_1)**(-1) U_1^H U_2 with U_1, U_2 the first/last rows of the signal subspace basis; z_k = eigenvalues of Psi |
| MUSIC for line spectra | pseudo-spectrum 1/\|\|P_noise e(w)\|\|**2 on a frequency grid; peaks at the true frequencies |
| Vandermonde conditioning (Moitra 2015) | for M consecutive samples and nodes e**(2*pi*i*theta_k) with wrap-around separation Delta = min \|theta_j - theta_k\| (in cycles) and M > 1/Delta + 1: M - 1/Delta - 1 <= sigma_min**2 and sigma_max**2 <= M + 1/Delta - 1; below the Rayleigh limit Delta < 1/M the condition number grows exponentially in the size of the clusters |
| super-resolution factor (SRF) | SRF = (Rayleigh length)/(minimum separation); for s sources clustered within a Rayleigh cell the minimax error in recovering them from noisy band-limited data scales like noise * SRF**(2*s - 1) (Demanet-Nguyen): polynomial degradation with exponent 2*s - 1 |
| Candes-Fernandez-Granda minimal separation | for a measure sum_k c_k delta(t - t_k) on the circle [0, 1) observed through the Fourier coefficients at integer frequencies \|k\| <= f_c, total-variation norm minimization recovers it exactly if min_(j != k) \|t_j - t_k\| >= 2/f_c (improved by Fernandez-Granda to about 1.26/f_c) |
| dual certificate and atomic norm | exact recovery by min \|\|mu\|\|_TV s.t. F_n mu = y holds iff a dual trigonometric polynomial q(t) with \|q\| <= 1, q(t_k) = sign(c_k) exists; equivalent to a semidefinite program via the Carathéodory-Toeplitz lemma (Tang-Bhaskar-Shah-Recht) |
| Carathéodory-Toeplitz | a positive semidefinite Toeplitz matrix of rank r < n has a unique Vandermonde decomposition sum_(k=1..r) p_k*v(w_k)*v(w_k)^H with distinct nodes w_k |
| Cadzow denoising | alternately project a noisy data vector onto Hankel-structured matrices and onto rank K by SVD; restores the low-rank line-spectrum structure |
| sparse spike deconvolution | min \|\|x\|\|_1 s.t. \|\|h * x - y\|\|_2 <= eps; stable if the spikes are separated by more than the resolution cell of h (Rayleigh length); Beurling LASSO in the measure space |
| Papoulis-Gerchberg extrapolation | band-limited f with spectrum in [-W, W] known on [-T, T]: iterate f_(k+1) = P_T[f_0] + (1 - P_T) P_W f_k (P_W = band-limiting by FFT, P_T = restoring the known data); converges to the unique band-limited extrapolation in the noiseless case |
| analytic continuation and extrapolation instability | a band-limited f is entire, so its values on [-T, T] determine it everywhere, but with data noise of level delta the extrapolation error grows exponentially with the distance (like delta*e**(c*W*\|t\|)) beyond [-T, T]: logarithmic stability, only a bounded distance is recoverable |
| Slepian prolate expansion | band-limited f is expanded in prolate spheroidal wave functions psi_n, orthogonal on both R and [-T, T]; from data on [-T, T] the coefficients are c_n = (1/lambda_n(c)) integral(-T..T) f psi_n with lambda_n(c) falling super-exponentially for n > 2*c/pi (c = W*T): truncating the expansion regularizes the extrapolation |
| missing samples in band-limited signals | a bandlimited signal sampled above Nyquist with a missing set of samples is recoverable if the density of the remaining samples exceeds the Nyquist density (Beurling); iterative Marvasti/Papoulis-Gerchberg-type solver with the sinc-kernel projections |
| spectral extrapolation by linear prediction (AR / maximum entropy) | Burg's maximum-entropy spectrum matches the first p + 1 autocorrelation lags and maximizes the entropy rate integral ln S dw: extends the autocorrelation sequence beyond the measured lags by r[m] = -sum a_k r[m - k] |
| Fourier ptychography and synthetic aperture | stitching shifted pupil regions in the Fourier plane extends the cutoff from NA_obj/lambda to (NA_obj + NA_illum)/lambda; resolution gain by phase retrieval |
| structured illumination microscopy | frequency mixing moves high-frequency object information into the passband: O_hat(k - k_pattern) recovered by 3 phases per orientation; resolution improves by a factor of up to 2 |
| stimulated emission depletion and localization microscopy | non-linear and sparsity-based ways around the diffraction limit; localization precision sigma ~ s/sqrt(N) for N detected photons (PSF width s) |

Inverse NUFFT and recovery from irregular Fourier data:

| statement | formula / algorithm |
|-----------|---------------------|
| forward and adjoint NUFFT | A x = (sum_n x_n e**(-i*w_j*n))_j for nonuniform w_j; adjoint A^H y = (sum_j y_j e**(i*w_j*n))_n; A^H A is a Toeplitz matrix with entries sum_j e**(i*w_j*(n - m)) |
| adjoint is not the inverse | A^H A = Toeplitz of the point density of the samples; direct adjoint reconstruction produces blurring unless the samples are density compensated: A^H W y with weights W |
| density compensation (Jackson, Pipe-Menon, Voronoi) | weights w_j proportional to the area of the Voronoi cell of sample j, or Pipe-Menon iteration w <- w/(C*w) with C the convolution (gridding) operator; makes A^H W A approximately the identity |
| least-squares inverse NUFFT | x = argmin \|\|A x - y\|\|_W**2 solved by conjugate gradients on A^H W A (Toeplitz: each iteration two FFTs of length 2N via circulant embedding, no gridding) |
| iterative inversion of nonuniform samples (Feichtinger-Groechenig) | Voronoi-weighted iteration x_(k+1) = x_k + P(y - A x_k) converges for sampling sets with density above the Nyquist density and bounded gaps (Beurling density) |
| Kadec and Beurling sampling criteria | for PW_W (spectrum in [-W, W]) sample points t_n with \|t_n - n*pi/W\| <= L < pi/(4*W) give a Riesz basis of exponentials (Kadec 1/4); a separated set with lower uniform Beurling density larger than W/pi (for example all gaps smaller than pi/W) is a set of stable sampling |
| recovery from polar Fourier samples | pseudo-polar FFT (Averbuch et al.) is an exactly invertible, fast approximation of the polar transform; used in rotation-invariant reconstruction (MRI radial, CT) |
| radial MRI and spiral MRI | k-space trajectories k(t) = (gamma/2*pi) integral G dt; reconstruct by gridding (NUFFT adjoint) with density compensation followed by 2D IFFT; undersampling produces streaks rather than coherent aliasing, favourable to compressed sensing |
| type 1 and type 2 inverse problems | inverse type 1 (nonuniform points to uniform modes) is solved by CG on the type 2/type 1 composition; computing cost O(N log N + M log(1/eps)) per iteration |
| Lagrange interpolation for nonuniform samples | f(t) = sum_n f(t_n) * G(t)/(G'(t_n)*(t - t_n)) with G(t) = prod (1 - t/t_k) (entire function of exponential type); stable only for regular enough t_n |
| sampling with unknown locations | recovery of K Diracs from 2K Fourier coefficients (finite rate of innovation) by annihilating filters; noise robustness limited by the Cramer-Rao bound |

Numerical inversion and probabilistic inversion:

| statement | formula / algorithm |
|-----------|---------------------|
| trapezoidal inversion of a spectrum | f(x) ~ (dw/(2*pi)) * sum_k F(k*dw) e**(i*k*dw*x) = periodization of f with period 2*pi/dw (aliasing error: sum over images f(x + 2*pi*m/dw)); choose dw < 2*pi/(support length) |
| FFT grid relations | with N points, spectral spacing dw and time spacing dt: dt*dw = 2*pi/N; truncation at \|w\| <= N*dw/2 gives time resolution 2*pi/(N*dw) = dt |
| truncation error and windowing of the spectrum | truncating F at W gives Dirichlet ringing (Gibbs, 9 percent overshoot at jumps of f); taper F with a window (Hann, Gaussian) or use Fejer/Cesaro means |
| Filon-type quadrature for oscillatory inverse integrals | integral F(w) e**(i*w*t) dw with F interpolated by piecewise polynomials and the exponential integrated exactly: error independent of t*dw (unlike plain Simpson) |
| characteristic function to density (lattice case) | for integer-valued X: P(X = k) = (1/(2*pi)) * integral(-pi..pi) phi(w) e**(-i*w*k) dw ~ (1/N) sum_(j=0..N-1) phi(2*pi*j/N) e**(-2*pi*i*j*k/N): an N-point IFFT of samples of phi (with aliasing P(X = k mod N)) |
| distribution of a sum of independent integer variables | phi_S = prod phi_(X_i): IFFT of the product of FFTs of the probability vectors gives the convolution; compound Poisson: IFFT[exp(lambda*(phi_Y(w) - 1))] |
| Gil-Pelaez with numerical integration | F(x) = 1/2 - (1/pi) integral(0..inf) Im(e**(-i*w*x) phi(w))/w dw; the integrand is regular at 0 (limit E[X] - x) and decays with phi; use adaptive Gauss-Kronrod |
| Carr-Madan FFT option pricing | call value C(k) = (e**(-alpha*k)/pi) integral(0..inf) e**(-i*v*k) psi(v) dv with psi(v) = e**(-r*T) phi_T(v - (alpha + 1)*i) / (alpha**2 + alpha - v**2 + i*(2*alpha + 1)*v), k = ln K, damping alpha > 0 with E[S_T**(alpha + 1)] < inf; evaluated on a log-strike grid by FFT |
| COS method (Fang-Oosterlee) | density f(x) ~ sum'_(k=0..N-1) A_k cos(k*pi*(x - a)/(b - a)), A_k = (2/(b - a)) * Re(phi(k*pi/(b - a)) * e**(-i*k*pi*a/(b - a))) (first term halved), with [a, b] covering the effective support; exponential convergence for smooth densities |
| deconvolution kernel density estimator | for Y = X + eps with known error characteristic function phi_eps: f_hat_X(x) = (1/(2*pi)) integral e**(-i*w*x) phi_Y_hat(w) K_hat(h*w)/phi_eps(w) dw (Stefanski-Carroll, Fan); rates: ordinary smooth eps give polynomial rates in n, Gaussian eps give only (log n)**(-s/2) |
| Durbin / Crump / Dubner-Abate Laplace inversion | f(t) ~ (e**(a*t)/T) * [Re(F(a))/2 + sum_(k>=1) Re(F(a + i*k*pi/T) e**(i*k*pi*t/T))] for 0 < t < 2*T: Fourier series on [0, 2*T] with the contour shift a (error e**(-2*a*T) related to aliasing); accelerate with epsilon-algorithm (Crump) or Euler summation (Abate-Whitt) |
| Talbot contour (numerical Laplace/Fourier-Laplace inversion) | deform the Bromwich line to a curve wrapping the negative real axis and apply the trapezoidal rule in the contour parameter: geometric (exponential) convergence in the number of nodes with a fixed contour shape; suited to F(s) analytic away from the negative real axis (Weideman-Trefethen) |
| inverse FFT for series of distributions with atoms | atoms produce non-decaying phi (Gibbs, slow convergence); remove atoms analytically (subtract their contribution e**(i*w*x_j)) before inversion |
| SAR image formation | the range-compressed phase history is a (2D) Fourier transform of the ground reflectivity on an annulus sector; polar format algorithm or Stolt-interpolated omega-k algorithm followed by a 2D IFFT |
| pulse compression (radar) | inverse transform of S(w)*conj(S_ref(w)): matched filtering of a linear FM chirp of bandwidth B and duration T gives a sinc-shaped peak of width 1/B (compression ratio T*B) |
| FTIR spectroscopy | interferogram I(x) = integral B(nu) cos(2*pi*nu*x) dnu (path difference x); spectrum B(nu) = 2 integral(0..L) I(x) cos(2*pi*nu*x) dx; resolution about 1/L (L maximal path difference), apodization to suppress sinc leakage, Mertz phase correction for asymmetric interferograms |
| NMR spectrum from FID | S(w) = integral(0..T) s(t) e**(-i*w*t) dt (complex FFT of the quadrature FID); apodization with e**(-lb*pi*t) (Lorentzian broadening) or a Gaussian; zero filling; phase correction phi0 + phi1*w |
| MRI image reconstruction | fully sampled Cartesian k-space: image = IFFT2 of the complex k-space (centre of k-space carries contrast, periphery carries detail); undersampled: zero-filled IFFT has the aliasing point-spread function IFFT2(mask) |
| compressed-sensing MRI | min_x \|\|F_u x - y\|\|_2**2/2 + lambda*\|\|Psi x\|\|_1 with F_u the undersampled Fourier operator and Psi a wavelet/TV sparsifying transform; solved by proximal gradient (ISTA/FISTA) with IFFT/FFT per iteration |
| data consistency in learned MRI reconstruction | x_(k+1) = F**(-1)[ M * y + (1 - M) * F(x_net) ] replaces the sampled k-space entries by the acquired values (for noise-free data); unrolled networks (VarNet, MoDL) alternate denoiser and data-consistency (conjugate gradient) layers |
| holographic reconstruction | back-propagate the complex hologram field by the angular spectrum transfer function with z -> -z (or the conjugate): U_0 = F**(-1)[F{U_z} * H**(-1)], with evanescent components cut off |
| vocoders and neural audio inversion | the inverse STFT (overlap-add of IFFT frames) reconstructs waveforms from magnitude-phase spectrograms; mel spectrograms are inverted by the mel pseudo-inverse followed by Griffin-Lim or a neural vocoder (HiFi-GAN, iSTFTNet) |
| inverse FNO / spectral layers | a Fourier neural operator layer applies FFT, multiplication by a learned truncated complex weight on the lowest modes, and IFFT; the IFFT output is real by Hermitian symmetry of the retained modes |
| inverse of random Fourier features | the kernel k(x - y) is recovered as E[z(x).z(y)] by Bochner's theorem; given a kernel the spectral density is its inverse Fourier transform p(w) = (2*pi)**(-d) integral k(delta) e**(-i*w.delta) d delta |
| Fourier-domain filtering design: impulse response from frequency response | h(t) = F**(-1){H(w)}; causal realizability requires the Paley-Wiener condition integral \|ln\|H(w)\|\|/(1 + w**2) dw < inf; zero-phase FIR from a sampled magnitude by IDFT |
| quantum momentum to position representation | psi(x) = (2*pi*hbar)**(-1/2) integral psi_tilde(p) e**(i*p*x/hbar) dp |
| crystallography: electron density from structure factors | rho(x) = (1/V) sum_(hkl) F(hkl) e**(-2*pi*i*(h*x + k*y + l*z)); with phases unknown use direct methods or the charge-flipping algorithm; a Fourier synthesis with calculated phases and observed amplitudes (F_obs, phi_calc) gives the electron-density map; difference maps (F_obs - F_calc) e**(i*phi_calc) |


Multidimensional and radial inversion formulas (R**n, f(x) = (2*pi)**(-n) integral F(k) e**(i*k.x) d**n k, kappa = \|k\|, r = \|x\|):

| spectrum F(k) | inverse transform f(x) |
|---------------|------------------------|
| e**(-\|k\|**2/(4*a)) (a > 0) | (a/pi)**(n/2) * e**(-a*r**2) (inverse of the transform (pi/a)**(n/2) e**(-kappa**2/(4*a)) of e**(-a*r**2), divided by (pi/a)**(n/2)) |
| e**(-t*\|k\|**2) (t > 0, heat semigroup) | (4*pi*t)**(-n/2) * e**(-r**2/(4*t)) (heat kernel) |
| e**(-t*\|k\|) (t > 0, Poisson semigroup) | Gamma((n + 1)/2)/pi**((n + 1)/2) * t/(r**2 + t**2)**((n + 1)/2) (Poisson kernel of the half space) |
| e**(-t*\|k\|**alpha) (0 < alpha <= 2) | density of the rotationally symmetric alpha-stable law in R**n (heat kernel of (-Laplacian)**(alpha/2)); positive, with tails ~ t*r**(-n-alpha) for alpha < 2 |
| (1 + \|k\|**2)**(-alpha/2) (alpha > 0) | Bessel kernel G_alpha(x) = (1/Gamma(alpha/2)) integral(0..inf) s**(alpha/2 - 1) e**(-s) (4*pi*s)**(-n/2) e**(-r**2/(4*s)) ds, positive and integrable with integral 1 |
| 1/(\|k\|**2 + m**2) in R**3 | e**(-m*r)/(4*pi*r) (Yukawa) |
| 1/(\|k\|**2 + m**2) in R**2 | K_0(m*r)/(2*pi) |
| 1/(\|k\|**2 + m**2) in R**1 | e**(-m*\|x\|)/(2*m) |
| 1/\|k\|**2 in R**3 | 1/(4*pi*r) (Newtonian kernel) |
| 1/\|k\|**2 in R**n (n >= 3) | Gamma(n/2 - 1)/(4*pi**(n/2)) * r**(2 - n) = r**(2 - n)/((n - 2)*omega_(n-1)), omega_(n-1) = 2*pi**(n/2)/Gamma(n/2) |
| 1/\|k\|**alpha (0 < alpha < n) | Gamma((n - alpha)/2)/(pi**(n/2) * 2**alpha * Gamma(alpha/2)) * r**(alpha - n) (Riesz potential kernel) |
| \|k\|**alpha (alpha > -n, alpha not an even nonnegative integer) | 2**alpha * Gamma((n + alpha)/2)/(pi**(n/2) * Gamma(-alpha/2)) * r**(-n - alpha) (finite part) |
| 1/(\|k\|**2 - m**2 - i*0) in R**3 | e**(i*m*r)/(4*pi*r) (outgoing Helmholtz Green function) |
| 1/(\|k\|**2 - m**2 - i*0) in R**2 | (i/4) * H_0**(1)(m*r) |
| 1/(\|k\|**2 - m**2 - i*0) in R**1 | i*e**(i*m*\|x\|)/(2*m) |
| e**(-i*t*\|k\|**2) in R**n (free Schrodinger) | (4*pi*i*t)**(-n/2) * e**(i*r**2/(4*t)) (principal branch of the root, distributional) |
| sin(c*t*\|k\|)/(c*\|k\|) in R**3 | delta(r - c*t)/(4*pi*c**2*t) (Kirchhoff kernel: sharp spherical wavefront, Huygens principle); the kernel cos(c*t*\|k\|) inverts to its time derivative d/dt [delta(r - c*t)/(4*pi*c**2*t)] |
| sin(c*t*\|k\|)/(c*\|k\|) in R**2 | 1/(2*pi*c*sqrt(c**2*t**2 - r**2)) for r < c*t, 0 for r > c*t (Poisson, no sharp Huygens) |
| (2*pi*R/kappa)**(n/2) * J_(n/2)(R*kappa) (transform of the ball indicator) | 1 for r < R, 0 for r > R (the inverse integral converges conditionally; spherical partial sums can diverge for n >= 2, Fefferman) |
| sigma_hat(k) = (2*pi)**(n/2) * J_(n/2 - 1)(kappa)/kappa**(n/2 - 1) (transform of the unit-sphere surface measure sigma) | sigma(x) = surface measure of the unit sphere S**(n-1) (singular measure; the inverse integral converges only in the sense of distributions) |
| e**(-kappa) in R**n | Poisson kernel c_n/(1 + r**2)**((n + 1)/2), c_n = Gamma((n + 1)/2)/pi**((n + 1)/2) |
| polynomial times Gaussian P_l(k) e**(-a*kappa**2) (P_l harmonic homogeneous of degree l) | i**l * (4*pi*a)**(-n/2) * (1/(2*a))**l * P_l(x) * e**(-r**2/(4*a)) |
| radial F(kappa) (Hankel inversion, n = 3) | f(r) = (1/(2*pi**2*r)) * integral(0..inf) F(kappa) * kappa * sin(kappa*r) dkappa |
| radial F(kappa) (Hankel inversion, n = 2) | f(r) = (1/(2*pi)) * integral(0..inf) F(kappa) * J_0(kappa*r) * kappa dkappa |
| radial F(kappa) (Hankel inversion, n = 1) | f(x) = (1/pi) * integral(0..inf) F(kappa) cos(kappa*x) dkappa |
| polar-coordinate inversion in R**2 | f(r, theta) = (1/(2*pi)) * sum_(m = -inf..inf) i**m e**(i*m*theta) * integral(0..inf) F_m(kappa) J_m(kappa*r) kappa dkappa, where F(kappa, phi) = sum_m F_m(kappa) e**(i*m*phi) (angular Fourier series in the frequency plane) |
| Funk-Hecke / spherical harmonic expansion of F(k) in R**3 | F(k) = sum_(l, m) F_lm(kappa) Y_lm(k_hat) -> f(x) = (1/(2*pi**2)) * sum_(l, m) i**l Y_lm(x_hat) integral(0..inf) F_lm(kappa) j_l(kappa*r) kappa**2 dkappa |
| partial Fourier inversion (one variable) | for F(k_1, ..., k_n) invert only in k_j: g(x_j, k_rest) = (1/(2*pi)) integral F e**(i*k_j*x_j) dk_j (used for Fourier transforms in time of PDE solutions) |
| separable spectra F(k) = prod_j F_j(k_j) | f(x) = prod_j f_j(x_j) with f_j = F**(-1)F_j |
| anisotropic scaling F(A**T k) (A invertible) | f(A**(-1) x)/\|det A\| (affine change of variables) |
| Fourier slice inversion in R**n | f(x) = (2*pi)**(-n) integral_(S**(n-1)) integral(0..inf) G(theta, w) e**(i*w*theta.x) w**(n-1) dw d theta with G(theta, w) = F_1{R f(theta, .)}(w): reconstruction from projections |
| inverse transform on the torus T**n | f(x) = sum_(k in Z**n) c_k e**(i*k.x); partial sums over cubes converge in L**p (1 < p < inf) and a.e. for L**2 (Fefferman, Carleson-Hunt in each variable), while spherical sums can fail |
| inverse transform on a lattice L with dual lattice L* | f(x) = (1/vol(R**n/L*)) * sum_(k in L*) c_k e**(i*k.x) for L-periodic f (Fourier series on R**n/L) |
| inverse transform on the sphere S**(n-1) | f = sum_l sum_m f_lm Y_lm with Gegenbauer addition theorem: projection onto degree-l harmonics Z_l f(x) = (dim H_l/\|S**(n-1)\|) integral f(y) C_l^((n-2)/2)(x.y)/C_l^((n-2)/2)(1) dy |


