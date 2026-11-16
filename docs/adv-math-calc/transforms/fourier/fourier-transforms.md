Convention: F{f(t)}(w) = F(w) = integral(-inf..inf) f(t) * e**(-i*w*t) dt; Inverse: f(t) = (1/(2*pi)) * integral(-inf..inf) F(w) * e**(i*w*t) dw. (Ordinary frequency f = w/(2*pi): replace w -> 2*pi*f; unitary: multiply by 1/sqrt(2*pi)).

Linearity: F{a*f(t) + b*g(t)}(w) -> a*F(w) + b*G(w)
Time Shifting: F{f(t - t0)}(w) -> e**(-i*w*t0) * F(w)
Frequency Shifting (Modulation): F{e**(i*w0*t) * f(t)}(w) -> F(w - w0)
Time Scaling (a != 0): F{f(a*t)}(w) -> (1 / |a|) * F(w / a)
Time Reversal: F{f(-t)}(w) -> F(-w)
Complex Conjugation: F{f*(t)}(w) -> F*(-w)
Duality: F{F(t)}(w) -> 2*pi * f(-w)
Time Differentiation (1st): F{f'(t)}(w) -> i*w * F(w)
Time Differentiation (nth): F{f^(n)(t)}(w) -> (i*w)**n * F(w)
Frequency Differentiation (t multiplication): F{t * f(t)}(w) -> i * F'(w)
Frequency Differentiation (nth): F{t**n * f(t)}(w) -> i**n * F^(n)(w)
Time Integration: F{integral(-inf..t) f(tau) dtau}(w) -> F(w) / (i*w) + pi * F(0) * delta(w)
Convolution in Time: F{(f * g)(t)}(w) -> F(w) * G(w)
Multiplication in Time (Convolution in Freq): F{f(t) * g(t)}(w) -> (1/(2*pi)) * (F * G)(w)
Parseval / Plancherel Theorem: integral(-inf..inf) |f(t)|**2 dt -> (1/(2*pi)) * integral(-inf..inf) |F(w)|**2 dw
Cross-Correlation: F{integral(-inf..inf) f*(tau)*g(tau+t) dtau}(w) -> F*(w) * G(w)
Autocorrelation (Wiener-Khinchin): F{R_ff(t)}(w) -> |F(w)|**2
Poisson Summation Formula: sum_(n=-inf..inf) f(n*T) -> (1/T) * sum_(k=-inf..inf) F(2*pi*k/T)
Cosine Modulation: F{f(t) * cos(w0*t)}(w) -> (1/2) * (F(w - w0) + F(w + w0))
Sine Modulation: F{f(t) * sin(w0*t)}(w) -> (1/(2*i)) * (F(w - w0) - F(w + w0))


Fourier Transforms Table:

| expression | fourier transform F(w) |
|------------|------------------------|
| **Constants, impulses, and powers** | |
| 1 (constant) | 2*pi * delta(w) |
| C (constant) | 2*pi*C * delta(w) |
| delta(t) | 1 |
| delta(t - t0) | e**(-i*w*t0) |
| delta'(t) | i*w |
| delta^(n)(t) | (i*w)**n |
| t | 2*pi*i * delta'(w) |
| t**n (n >= 0 integer) | 2*pi * i**n * delta^(n)(w) |
| H(t) (Heaviside step) | 1/(i*w) + pi*delta(w) |
| sign(t) | 2 / (i*w) = -2*i / w (P.V.) |
| 1 / t (P.V.) | -i*pi * sign(w) |
| 1 / t**2 | -pi * \|w\| |
| \|t\| | -2 / w**2 (tempered distribution) |
| 1 / sqrt(\|t\|) | sqrt(2*pi / \|w\|) |
| \|t\|**(-a) (0 < a < 1) | 2 * Gamma(1-a) * sin(pi*a/2) * \|w\|**(a-1) |
| rect(t / T) (1 for \|t\|<T/2, 0 else) | T * sin(w*T/2) / (w*T/2) = T * sinc_norm(w*T/(2*pi)) |
| tri(t / T) (1-\|t\|/T for \|t\|<T) | T * (sin(w*T/2) / (w*T/2))**2 |
| III_T(t) = sum_n delta(t - n*T) (Dirac comb) | (2*pi/T) * sum_k delta(w - 2*pi*k/T) |
| **Exponentials** | |
| e**(i*w0*t) | 2*pi * delta(w - w0) |
| e**(-a*t) * H(t) (Re(a) > 0) | 1 / (a + i*w) |
| e**(a*t) * H(-t) (Re(a) > 0) | 1 / (a - i*w) |
| e**(-a*\|t\|) (Re(a) > 0) | 2*a / (a**2 + w**2) |
| t * e**(-a*t) * H(t) (Re(a) > 0) | 1 / (a + i*w)**2 |
| t**n * e**(-a*t) * H(t) (Re(a) > 0) | n! / (a + i*w)**(n+1) |
| e**(-a*t**2) (Re(a) > 0) | sqrt(pi / a) * e**(-w**2 / (4*a)) |
| e**(-t**2 / 2) | sqrt(2*pi) * e**(-w**2 / 2) (Gaussian eigenfunction) |
| t * e**(-a*t**2) (Re(a) > 0) | -i*w*sqrt(pi) / (2*a**(3/2)) * e**(-w**2 / (4*a)) |
| e**(i*a*t**2) (chirp, a > 0) | sqrt(pi / a) * e**(i*pi/4) * e**(-i*w**2 / (4*a)) |
| e**(-a*t) * sin(w0*t) * H(t) | w0 / ((a + i*w)**2 + w0**2) |
| e**(-a*t) * cos(w0*t) * H(t) | (a + i*w) / ((a + i*w)**2 + w0**2) |
| **Logarithms and rational forms** | |
| 1 / (t**2 + a**2) (a > 0) | (pi / a) * e**(-a*\|w\|) |
| t / (t**2 + a**2) (a > 0) | -i*pi * sign(w) * e**(-a*\|w\|) |
| 1 / (a + i*t) (a > 0) | 2*pi * e**(a*w) * H(-w) |
| 1 / (a - i*t) (a > 0) | 2*pi * e**(-a*w) * H(w) |
| 1 / (t**2 + a**2)**2 (a > 0) | (pi / (2*a**3)) * (1 + a*\|w\|) * e**(-a*\|w\|) |
| ln(\|t\|) | -pi / \|w\| - 2*pi*gamma_E * delta(w) |
| ln(t**2 + a**2) (a > 0) | -2*pi * e**(-a*\|w\|) / \|w\| (for w != 0) |
| **Trigonometric** | |
| cos(w0*t) | pi * (delta(w - w0) + delta(w + w0)) |
| sin(w0*t) | -i*pi * (delta(w - w0) - delta(w + w0)) |
| cos(w0*t) * H(t) | pi/2*(delta(w-w0)+delta(w+w0)) + i*w / (w0**2 - w**2) |
| sin(w0*t) * H(t) | pi/(2*i)*(delta(w-w0)-delta(w+w0)) + w0 / (w0**2 - w**2) |
| sin(a*t) / t | pi * rect(w / (2*a)) (a > 0) |
| (sin(a*t) / t)**2 | pi * a * tri(w / (2*a)) (a > 0) |
| cos(a*t**2) (a > 0) | sqrt(pi / (2*a)) * (cos(w**2/(4*a)) + sin(w**2/(4*a))) |
| sin(a*t**2) (a > 0) | sqrt(pi / (2*a)) * (cos(w**2/(4*a)) - sin(w**2/(4*a))) |
| **Inverse trigonometric** | |
| atan(a*t) (a > 0) | -i*pi * e**(-\|w\|/a) / w (P.V.) |
| atan(1 / t) | -i*pi * (1 - e**(-\|w\|)) / w (P.V.) |
| **Hyperbolic** | |
| sech(a*t) (a > 0) | (pi / a) * sech(pi*w / (2*a)) |
| sech(a*t)**2 (a > 0) | (pi*w / a**2) * csch(pi*w / (2*a)) |
| csch(a*t) (a > 0, P.V.) | -(i*pi / a) * tanh(pi*w / (2*a)) |
| tanh(a*t) (a > 0, P.V.) | -(i*pi / a) * csch(pi*w / (2*a)) |
| coth(a*t) (a > 0, P.V.) | -(i*pi / a) * coth(pi*w / (2*a)) |
| **Absolute value, sign, rounding** | |
| \|t\| | -2 / w**2 |
| sign(t) | 2 / (i*w) |
| floor(t) - t + 1/2 (sawtooth) | -sum_(k != 0) (i / k) * delta(w - 2*pi*k) |
| frac(t) - 1/2 | sum_(k != 0) (i / k) * delta(w - 2*pi*k) |
| **Special functions** | |
| J_0(a*t) (a > 0) | 2 / sqrt(a**2 - w**2) * rect(w / (2*a)) |
| J_n(a*t) (a > 0, n >= 0) | 2*(-i)**n * T_n(w/a) / sqrt(a**2 - w**2) * rect(w / (2*a)) |
| K_0(a*\|t\|) (a > 0) | pi / sqrt(w**2 + a**2) |
| erf(a*t) (a > 0) | (2 / (i*w)) * e**(-w**2 / (4*a**2)) (P.V.) |
| Ai(t) (Airy) | e**(i * w**3 / 3) |
| Si(a*t) (a > 0) | -(i*pi / w) * rect(w / (2*a)) |
| Ci(a*\|t\|) (a > 0) | -pi / \|w\| * (1 - rect(w / (2*a))) |

Higher-order patterns (nth derivative / nth moment in Fourier domain):

| expression | fourier transform |
|------------|-------------------|
| f^(n)(t) | (i*w)**n * F(w) |
| t**n * f(t) | i**n * F^(n)(w) |
| (-i*t)**n * f(t) | F^(n)(w) |
| H_n(t) * e**(-t**2/2) (Hermite-Gaussian) | sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2/2) |
| t**n * e**(-a*t) * H(t) | n! / (a + i*w)**(n+1) |
| delta^(n)(t) | (i*w)**n |

==================== ADVANCED ====================

Notation: F(w) = F{f(t)}(w); F(k) = integral_(R**n) f(x)*e**(-i*k.x) d^n x; phi = std normal PDF; Phi = std normal CDF; s(x) = sigmoid(x); H(x) = Heaviside step; delta = Dirac delta; j_n = spherical Bessel.

Advanced Fourier Rules:

nD Fourier Transform: F{f(x)}(k) -> integral_(R**n) f(x) * e**(-i * k . x) d^n x
nD Inverse Fourier Transform: f(x) -> (1/(2*pi)**n) * integral_(R**n) F(k) * e**(i * k . x) d^n k
Affine Coordinate Transform (invertible A): F{f(A*x + b)}(k) -> |det A|**(-1) * e**(i * k . (A**(-1)*b)) * F(A**(-T) * k)
Gradient Symbol: F{grad f(x)}(k) -> i * k * F(k)
Divergence Symbol: F{div V(x)}(k) -> i * k . V_hat(k)
Curl Symbol (3D): F{curl V(x)}(k) -> i * k x V_hat(k)
Laplacian Symbol: F{Laplacian f(x)}(k) -> -||k||**2 * F(k)
Biharmonic Symbol: F{Laplacian**2 f(x)}(k) -> ||k||**4 * F(k)
Fractional Laplacian Symbol: F{(-Laplacian)**(alpha/2) f(x)}(k) -> ||k||**alpha * F(k)
Hilbert Transform Symbol: F{H[f](t)}(w) -> -i * sign(w) * F(w)
Riesz Transform Symbol: F{R_j[f](x)}(k) -> -i * (k_j / ||k||) * F(k)
Radial / Hankel Transform (R**n, f(x)=g(||x||)): F(k) -> (2*pi)**(n/2) * ||k||**(1-n/2) * integral(0..inf) g(r) * J_(n/2-1)(||k||*r) * r**(n/2) dr
Fourier Slice Theorem (Radon Transform R f): F_1D{R f(theta, s)}(w) -> F_nD(w * theta)
Fractional Fourier Transform (angle alpha): FrFT_alpha{f}(u) -> sqrt((1 - i*cot(alpha))/(2*pi)) * e**(i*u**2*cot(alpha)/2) * integral f(t)*e**(i*t**2*cot(alpha)/2 - i*u*t*csc(alpha)) dt
Short-Time Fourier Transform (STFT): STFT{f}(tau, w) -> integral(-inf..inf) f(t) * g*(t - tau) * e**(-i*w*t) dt
Continuous Wavelet Transform (CWT): W_psi f(a, b) -> (1/sqrt(|a|)) * integral f(t) * psi*((t - b)/a) dt
Discrete-Time Fourier Transform (DTFT): X(e**(i*w)) -> sum_(n=-inf..inf) x[n] * e**(-i*w*n)
Discrete Fourier Transform (DFT, length N): X[k] -> sum_(n=0..N-1) x[n] * e**(-2*pi*i*k*n/N)
Inverse DFT (IDFT): x[n] -> (1/N) * sum_(k=0..N-1) X[k] * e**(2*pi*i*k*n/N)
Circular Convolution (DFT): DFT{x *_N y}[k] -> X[k] * Y[k]
Paley-Wiener Theorem: f supported in [-R, R] <=> F(z) entire of exponential type <= R
Bochner's Theorem: F(w) positive-definite & continuous <=> F(w) = F{mu}(w) for finite Borel measure mu >= 0
Sobolev Norm in k-Space: ||f||_(H**s)**2 -> (1/(2*pi)**n) * integral_(R**n) (1 + ||k||**2)**s * |F(k)|**2 d^n k
Wiener-Khinchin (Stationary Process): S_XX(w) -> F{R_XX(tau)}(w) >= 0

Activation Functions (machine learning, tempered distribution / spectral forms):

| expression | fourier transform F(w) |
|------------|------------------------|
| sigmoid s(x) = 1/(1+e**(-x)) | pi*delta(w) - i*pi * csch(pi*w) |
| s(x) * (1 - s(x)) = s'(x) | (pi*w) * csch(pi*w) |
| tanh(x) | -i*pi * csch(pi*w / 2) |
| sech(x)**2 = tanh'(x) | (pi*w) * csch(pi*w / 2) |
| ReLU(x) = max(0, x) | -1/w**2 + i*pi*delta'(w) |
| H(x) (Heaviside step, ReLU') | 1/(i*w) + pi*delta(w) |
| LeakyReLU(x) = x if x>0 else a*x | -(1 - a)/w**2 + (1 + a)*i*pi*delta'(w) |
| Softplus(x) = ln(1 + e**x) | -pi / (w * sinh(pi*w)) + i*pi*delta'(w) (distribution) |
| GELU(x) = x * Phi(x) | -e**(-w**2/2) * (1 + w**2) / w**2 + i*pi*delta'(w) |
| SiLU / Swish(x) = x * s(x) | i*pi*delta'(w) - pi**2 * coth(pi*w)*csch(pi*w) |
| Gaussian(x) = e**(-x**2) | sqrt(pi) * e**(-w**2 / 4) |
| Sinc(x) = sin(x) / x | pi * rect(w / 2) |
| Sinusoid(x) = sin(x) | -i*pi * (delta(w - 1) - delta(w + 1)) |
| Cosine(x) = cos(x) | pi * (delta(w - 1) + delta(w + 1)) |
| Absolute(x) = \|x\| | -2 / w**2 |
| Softsign(x) = x / (1 + \|x\|) | -2*i*sign(w) * (1/\|w\| - Ci(\|w\|)*sin(\|w\|) - (pi/2 - Si(\|w\|))*cos(w)) (P.V.) |

Softmax & Loss Functions (spectral domain):

| expression | fourier transform / spectral form |
|------------|-----------------------------------|
| MSE(y_hat, y) = integral \|y_hat(t) - y(t)\|**2 dt | (1/(2*pi)) * integral \|Y_hat(w) - Y(w)\|**2 dw (Parseval) |
| L2 Sobolev loss \|\|D**s(y_hat - y)\|\|**2 | (1/(2*pi)) * integral \|w\|**(2*s) * \|Y_hat(w) - Y(w)\|**2 dw |
| Spectral Convergence Loss | \|\| \|Y_hat(w)\| - \|Y(w)\| \|\|_F / \|\| \|Y(w)\| \|\|_F |
| Characteristic Function MMD Loss | integral \|phi_P(w) - phi_Q(w)\|**2 * mu(dw) |
| Huber'(x, d) (clipped linear) | -2*i * sin(w*d) / w**2 |

Statistics and Probability (Characteristic Functions phi_X(w) = F{f_X}(-w) = E[e**(i*w*X)]):

| expression | fourier transform F(w) (use -w for phi_X) |
|------------|-------------------------------------------|
| Normal(mu, sigma) PDF | e**(-i*mu*w - (1/2)*sigma**2*w**2) |
| Exponential(lambda) PDF | lambda / (lambda + i*w) |
| Gamma(alpha, beta) PDF | (1 + i*w/beta)**(-alpha) |
| Chi-squared(k) PDF | (1 + 2*i*w)**(-k/2) |
| Cauchy(x0, gamma) PDF | e**(-i*x0*w - gamma*\|w\|) |
| Laplace(mu, b) PDF | e**(-i*mu*w) / (1 + b**2*w**2) |
| Uniform(a, b) PDF | (e**(-i*w*a) - e**(-i*w*b)) / (i*w*(b - a)) |
| Triangular(-a, a) PDF | (sin(w*a/2) / (w*a/2))**2 |
| Poisson(lambda) PMF | e**(lambda * (e**(-i*w) - 1)) |
| Binomial(n, p) PMF | (1 - p + p*e**(-i*w))**n |
| Geometric(p) PMF | p / (1 - (1-p)*e**(-i*w)) |
| Alpha-Stable(alpha, c) symmetric | e**(-\|c*w\|**alpha) |
| Beta(a, b) PDF | 1F1(a; a+b; -i*w) |
| Student-t(nu) PDF | (K_(nu/2)(sqrt(nu)*\|w\|) * (sqrt(nu)*\|w\|)**(nu/2)) / (Gamma(nu/2) * 2**(nu/2 - 1)) |

Special Functions:

| expression | fourier transform F(w) |
|------------|------------------------|
| J_0(a*t) (a > 0) | 2 * rect(w/(2*a)) / sqrt(a**2 - w**2) |
| J_n(a*t) (a > 0) | 2*(-i)**n * T_n(w/a) * rect(w/(2*a)) / sqrt(a**2 - w**2) |
| j_0(a*t) = sin(a*t)/(a*t) | (pi / a) * rect(w / (2*a)) |
| j_n(a*t) (spherical Bessel) | (pi / a) * (-i)**n * P_n(w/a) * rect(w / (2*a)) |
| K_0(a*\|t\|) (a > 0) | pi / sqrt(w**2 + a**2) |
| Ai(t) (Airy) | e**(i * w**3 / 3) |
| P_n(t) * rect(t/2) (Legendre) | 2 * (-i)**n * j_n(w) |
| T_n(t) / sqrt(1-t**2) * rect(t/2) (Chebyshev) | pi * (-i)**n * J_n(w) |
| H_n(t) * e**(-t**2/2) (Hermite-Gaussian) | sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2/2) |
| L_n(t) * e**(-t/2) * H(t) (Laguerre) | (i*w - 1/2)**n / (i*w + 1/2)**(n+1) |
| erf(a*t) | (2/(i*w)) * e**(-w**2 / (4*a**2)) |
| t**(alpha-1) * H(t) (0 < Re(alpha) < 1) | Gamma(alpha) * (i*w)**(-alpha) |
| Si(a*t) | -(i*pi / w) * rect(w / (2*a)) |
| e**(-a*t**2) * cos(b*t) | (1/2)*sqrt(pi/a)*(e**(-(w-b)**2/(4*a)) + e**(-(w+b)**2/(4*a))) |

Vector and Matrix Calculus (k-space / spectral forms):

| expression | fourier transform |
|------------|-------------------|
| grad f(x) | i * k * F(k) |
| div V(x) | i * k . V_hat(k) |
| curl V(x) (R**3) | i * k x V_hat(k) |
| Laplacian f(x) | -\|\|k\|\|**2 * F(k) |
| 1 / \|\|x\|\| (3D Newtonian kernel) | 4*pi / \|\|k\|\|**2 |
| e**(-m*\|\|x\|\|) / \|\|x\|\| (3D Yukawa kernel) | 4*pi / (\|\|k\|\|**2 + m**2) |
| Helmholtz decomposition in k-space | V_hat_long = (k . V_hat)*k / \|\|k\|\|**2; V_hat_trans = V_hat - V_hat_long |
| e**(t*A) * H(t) (matrix exponential) | (i*w*I - A)**(-1) (for Hurwitz A) |

==================== FOURIER TRANSFORM CALCULATOR COVERAGE ====================

Every rule and function family supported by symbolic Fourier transform calculators, with shift/scale/modulation parameters (a > 0, w0, t0 real constants).

Core Fourier Rules (explicit forms):

Linearity: F{a*u(t) + b*v(t)} -> a*U(w) + b*V(w)
Time Shift: F{u(t - t0)} -> e**(-i*w*t0) * U(w)
Frequency Shift: F{e**(i*w0*t) * u(t)} -> U(w - w0)
Scaling: F{u(a*t)} -> (1/|a|) * U(w/a)
Derivative: F{u'(t)} -> i*w * U(w)
nth Derivative: F{u^(n)(t)} -> (i*w)**n * U(w)
t-Multiplication: F{t * u(t)} -> i * U'(w)
Convolution: F{(u * v)(t)} -> U(w) * V(w)
Duality: F{U(t)} -> 2*pi * u(-w)


Basic and Algebraic:

| expression | fourier transform F(w) |
|------------|------------------------|
| 1 | 2*pi * delta(w) |
| delta(t) | 1 |
| delta(t - t0) | e**(-i*w*t0) |
| t**n | 2*pi * i**n * delta^(n)(w) |
| H(t) | 1/(i*w) + pi*delta(w) |
| sign(t) | 2 / (i*w) |
| rect(t / T) | T * sin(w*T/2) / (w*T/2) |
| tri(t / T) | T * (sin(w*T/2) / (w*T/2))**2 |
| 1 / (t**2 + a**2) | (pi / a) * e**(-a*\|w\|) |
| t / (t**2 + a**2) | -i*pi * sign(w) * e**(-a*\|w\|) |
| 1 / t | -i*pi * sign(w) |
| \|t\|**(-1/2) | sqrt(2*pi / \|w\|) |

Exponentials and Logarithms:

| expression | fourier transform F(w) |
|------------|------------------------|
| e**(-a*t) * H(t) | 1 / (a + i*w) |
| e**(-a*\|t\|) | 2*a / (a**2 + w**2) |
| t**n * e**(-a*t) * H(t) | n! / (a + i*w)**(n+1) |
| e**(-a*t**2) | sqrt(pi/a) * e**(-w**2 / (4*a)) |
| e**(i*w0*t) | 2*pi * delta(w - w0) |
| ln(\|t\|) | -pi / \|w\| - 2*pi*gamma_E * delta(w) |

Trigonometry:

| expression | fourier transform F(w) |
|------------|------------------------|
| cos(w0*t) | pi * (delta(w - w0) + delta(w + w0)) |
| sin(w0*t) | -i*pi * (delta(w - w0) - delta(w + w0)) |
| sin(a*t) / t | pi * rect(w / (2*a)) |
| (sin(a*t) / t)**2 | pi * a * tri(w / (2*a)) |
| cos(a*t**2) | sqrt(pi/(2*a)) * (cos(w**2/(4*a)) + sin(w**2/(4*a))) |
| sin(a*t**2) | sqrt(pi/(2*a)) * (cos(w**2/(4*a)) - sin(w**2/(4*a))) |

Inverse Trigonometry:

| expression | fourier transform F(w) |
|------------|------------------------|
| atan(a*t) | -i*pi * e**(-\|w\|/a) / w |

Hyperbolic:

| expression | fourier transform F(w) |
|------------|------------------------|
| sech(a*t) | (pi / a) * sech(pi*w / (2*a)) |
| sech(a*t)**2 | (pi*w / a**2) * csch(pi*w / (2*a)) |
| tanh(a*t) | -(i*pi / a) * csch(pi*w / (2*a)) |
| csch(a*t) | -(i*pi / a) * tanh(pi*w / (2*a)) |
| coth(a*t) | -(i*pi / a) * coth(pi*w / (2*a)) |

Inverse Hyperbolic:

| expression | fourier transform F(w) |
|------------|------------------------|
| asinh(t) (tempered dist.) | -(2*i / w) * K_0(\|w\|) (P.V., via derivative 1/sqrt(t**2+1) -> 2*K_0(\|w\|)) |

Error Functions:

| expression | fourier transform F(w) |
|------------|------------------------|
| erf(a*t) | (2 / (i*w)) * e**(-w**2 / (4*a**2)) |
| erfc(a*t) | 2*pi*delta(w) - (2 / (i*w)) * e**(-w**2 / (4*a**2)) |
| e**(-a*t**2) * erf(b*t) | -i * sqrt(pi/a) * e**(-w**2/(4*a)) * erfi(b*w / (2*sqrt(a*(a+b**2)))) |

Gamma and Beta:

| expression | fourier transform F(w) |
|------------|------------------------|
| t**(alpha-1) * H(t) (0 < Re(alpha) < 1) | Gamma(alpha) * (i*w)**(-alpha) |
| \|t\|**(alpha-1) (0 < Re(alpha) < 1) | 2 * Gamma(alpha) * cos(pi*alpha/2) * \|w\|**(-alpha) |

Lambert W, Polygamma and Integral Functions:

| expression | fourier transform F(w) |
|------------|------------------------|
| Si(a*t) | -(i*pi / w) * rect(w / (2*a)) |
| Ci(a*\|t\|) | -pi / \|w\| * (1 - rect(w / (2*a))) |
| 1 / sqrt(t**2 + a**2) | 2 * K_0(a*\|w\|) |
| 1 / sqrt(a**2 - t**2) * rect(t / (2*a)) | pi * J_0(a*w) |


==================== SENTINEL ACTIVATION LIBRARY (deep_learning/activations) ====================

Scope: Fourier transforms (tempered-distribution, spectral, and windowed-FFT forms) of all 318 Sentinel activation families from derivatives.md and integrals.md.

Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants)

| expression | fourier transform F(w) |
|------------|------------------------|
| **ReLU family (z = ai*x+bi; derivatives are wrt x; Parametric* variants identical with per-channel ai,bi)** | |
| ReLU (=ReLUActivation): max(0,z); z=ai*x+bi | (1/\|ai\|)*e**(i*w*bi/ai) * (-1/(w/ai)**2 + i*pi*delta'(w/ai)) (tempered distribution) |
| ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi | (1/\|ai\|)*e**(i*w*bi/ai) * (-1/(w/ai)**2 + 1/(a*(1 + i*w/ai)) + ...) (tempered distribution) |
| SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SLU) |
| ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ReSP) |
| PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PReNU |
| NLReLU: log(a*max(0,z)+1); z=ai*x+bi | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for NLReLU |
| SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SineReLU |
| MinSin: sin(z) if z>=0 else z; z=ai*x+bi | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for MinSin |
| VLU: max(0,z)+a*sin(b*z); z=ai*x+bi | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for VLU |
| SoftModT: z*tanh(z/a); z=ai*x+bi | tempered distribution (-i*pi*csch / STFT-windowed FFT for SoftModT) |
| SigLU: z if z>=0 else tanh(z); z=ai*x+bi | tempered distribution (-i*pi*csch / STFT-windowed FFT for SigLU) |
| SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SaRa |
| REU: z if z>=0 else a*z*exp(z); z=ai*x+bi | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for REU |
| ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ADA |
| LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LADA |
| OAF: max(0,z)+z*sigma(z); z=ai*x+bi | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for OAF) |
| FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FlattedTSwish) |
| RePU: z**p if z>=0 else 0; z=ai*x+bi | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePU |
| LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage) | -(2*i / w) * ((pi/2 - Si(\|w\|))*sin(\|w\|) - Ci(\|w\|)*cos(w)) (tempered distribution via LogLU' = 1/(1+\|x\|)) |
| **Sigmoid family** | |
| Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta) | gain * e**(-i*w*alpha) * (pi*delta(w) - i*pi*beta*csch(pi*beta*w)) |
| GainSigmoidActivation: gain/(1+alpha*exp(-beta*x)) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GainSigmoidActivation) |
| Tanh / TanhActivation: gain*tanh(a*x+b) | (gain/\|a\|)*e**(i*w*b/a) * (-i*pi*csch(pi*w/(2*a))) |
| ArcTanActivation: gain*atan(a*x+b) | (gain/\|a\|)*e**(i*w*b/a) * (-i*pi*e**(-\|w/a\|)/(w/a)) (P.V.) |
| SigmoidAlgebraic: sigma(t) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SigmoidAlgebraic) |
| TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TripleStateSigmoidActivation) |
| SRSActivation: x/(x/a+exp(-x/b)) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SRSActivation |
| SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SCActivation) |
| HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for HexpoActivation |
| SincSigmoid: sin(sigma(x))/sigma(x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SincSigmoid) |
| SigmoidGumbelActivation: sigma(x)*exp(-exp(-x)) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SigmoidGumbelActivation) |
| NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x)) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NewSigmoidActivation) |
| RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x))) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RootASigmoidActivation) |
| LogLogActivation / Gompertz: exp(-exp(-x)) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LogLogActivation |
| CLogLogActivation: 1-exp(-exp(-x)) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CLogLogActivation |
| CLogLogMActivation: 1-sc*exp(-pw*exp(-x)) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CLogLogMActivation |
| SechSigActivation: (x+1/cosh(x))*sigma(x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SechSigActivation) |
| PSechSigActivation: (x+a/cosh(x+a))*sigma(x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PSechSigActivation) |
| TanhSigActivation: (x+tanh(x))*sigma(x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TanhSigActivation) |
| PTanhSigActivation: (x+a*tanh(x+a))*sigma(x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PTanhSigActivation) |
| MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MSAF) |
| RootSigActivation: a*x/(1+sqrt(1+(a*x)**2)) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RootSigActivation |
| VariantRootSigActivation: x/(abs(x)+a) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for VariantRootSigActivation |
| StretchedExponential: exp(-abs(x)**beta) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for StretchedExponential) |
| BetaSoftplus: log(1+exp(bb*x))/bb | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for BetaSoftplus) |
| AlgebraicSigmoid: x/sqrt(1+x**2) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AlgebraicSigmoid) |
| S3: sigma(x) if x<0 else x/(1+abs(x)) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for S3) |
| S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for S4) |
| **Weighted sigmoid family (z = a*x+b; derivatives wrt x)** | |
| SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SILU) |
| GainSILUActivation: x*gain/(1+alpha*exp(-beta*x)) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GainSILUActivation |
| GELU / GELUActivation (erf): x*Phi(u) | -e**(-w**2/2)*(1 + w**2)/w**2 + i*pi*delta'(w) (tempered distribution) |
| GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3))) | tempered distribution (-i*pi*csch / STFT-windowed FFT for GELUActivation) |
| GELUActivation (sigmoid approx): x*sigma(1.702*x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GELUActivation) |
| SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2))) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SGELUActivation |
| CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CaLUActivation |
| LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LaLUActivation |
| CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CoLUActivation |
| TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TripleStateSwishActivation) |
| GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GeneralizedSwishActivation) |
| ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ExponentialSwishActivation) |
| DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for DerivativeSigmoidActivation) |
| GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GiSHActivation |
| LogishActivation: z*log(1+sigma(z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LogishActivation) |
| LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LogLogishActivation |
| ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ExpExpishActivation |
| SelfArctanActivation: z*atan(z); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SelfArctanActivation |
| PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PLogishActivation) |
| PhishActivation: z*tanh(z*Phi(z)); z=a*x+b | tempered distribution (-i*pi*csch / STFT-windowed FFT for PhishActivation) |
| SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SuishActivation |
| TSReLUActivation: z*tanh(sigma(z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TSReLUActivation) |
| TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b | tempered distribution (-i*pi*csch / STFT-windowed FFT for TBSReLUActivation) |
| LogSigmoidActivation: log(sigma(z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LogSigmoidActivation) |
| dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for dSiLUActivation) |
| DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for DoubleSiLUActivation) |
| MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MSiLUActivation) |
| TSiLUActivation: tanh(z*sigma(z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TSiLUActivation) |
| ASiLUActivation: atan(z*sigma(z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ASiLUActivation) |
| SwATActivation: z*sigma(atan(z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SwATActivation) |
| RSechActivation: z/cosh(z); z=a*x+b | tempered distribution (-i*pi*csch / STFT-windowed FFT for RSechActivation) |
| LiSHTActivation: z*tanh(z); z=a*x+b | tempered distribution (-i*pi*csch / STFT-windowed FFT for LiSHTActivation) |
| SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SoftPlusActivation) |
| SmishActivation: a*zz*tanh(log(1+sigma(b*zz))) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SmishActivation) |
| MishActivation: z*tanh(log(1+exp(z))); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MishActivation) |
| TanhExpActivation: z*tanh(exp(z)); z=a*x+b | tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhExpActivation) |
| SerfActivation: z*erf(log(1+exp(z))); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SerfActivation) |
| EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EANAFActivation |
| SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SinSigActivation) |
| SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SiELUActivation) |



Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families

| expression | fourier transform F(w) |
|------------|------------------------|
| **MaxSig family (x := ai*x+bi pre-affine; d/dx_in = ai * d/dx)** | |
| MaxSig: max(x, sigma(x)) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MaxSig) |
| ThLU: x if x >= 0 else tanh(x/2) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ThLU) |
| DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x)) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for DiffELU |
| SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326 | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SELU |
| RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1 | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RSigELU) |
| RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1 | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RSigELUD) |
| HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1 | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for HardReLUE |
| ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ELiSH) |
| HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HardELiSH |
| LSReLU: x/(1+\|x\|) for x <= 0; x for 0 < x < b; log(a*x+1) + \|log(a*b+1) - b\| for x >= b | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LSReLU |
| EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \|a\|**x)) | tempered distribution (-i*pi*csch / STFT-windowed FFT for EACU) |
| LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0 | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LReLU |
| IpLU: x for x >= 0 else 1/(1+\|x\|**a) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for IpLU |
| PoLU: x for x >= 0 else (1-x)**(-a) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PoLU |
| **Softmax family (Jacobians; p = softmax output over dim; s = support indicator)** | |
| SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k) | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftmaxActivation |
| BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k) | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for BetaSoftmaxActivation |
| SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftMax2d |
| SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k) | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftMin |
| LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x) | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for LogSumExp |
| Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\|S\|, S = {i: 1 + k*x_(k) > sum_{j<=k} x_(j)} | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Sparsemax |
| Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1 | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Entmax1_5 |
| EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection) | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for EntmaxBisect |
| **Square-based family** | |
| SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SQMAX |
| **Misc: exp/log/special/pow** | |
| SoftPlus: ln(1 + e**x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SoftPlus) |
| Exponential: e**(-x) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Exponential |
| ETanh: a*e**x*tanh(x) | tempered distribution (-i*pi*csch / STFT-windowed FFT for ETanh) |
| Symexp: sign(x)*(e**\|x\| - 1) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Symexp |
| LAF: 1 + sign(x)*ln(\|x\|) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for LAF |
| LogCosh: ln(cosh(x)) | tempered distribution (-i*pi*csch / STFT-windowed FFT for LogCosh) |
| GudermannianFunction: (2/pi)*atan(sinh(x)) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GudermannianFunction |
| Arctid: atan(x)**2 - x | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Arctid |
| CombHSine: sinh(a*x) + asinh(a*x) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CombHSine |
| ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\|x\|) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ModifiedArcSinh |
| HyperSinh: sinh(x)/3 for x > 0 else x**3/4 | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HyperSinh |
| HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x | tempered distribution (-i*pi*csch / STFT-windowed FFT for HcLSH) |
| HybridReLUSigmoid: relu(x) + x*sigma(x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for HybridReLUSigmoid) |
| Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for Snake |
| SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SBAF |
| PUAF: \|x\|**a for x > c; \|x\|**a*g(x) for -c <= x <= c, g = (c+x)**b/((c+x)**b + (c-x)**b); 0 for x < -c | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PUAF |
| ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ArandaOrdaz |
| PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PMAF |
| PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \|x\| > a else exp(-(x/b)**2) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PRBF |
| Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i | spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for Polyexp |
| Wave: (1 - x**2)*e**(-a*x**2) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Wave |
| NCU: x - x**3 | spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for NCU |
| SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3 | spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for SPOCU |
| **Misc: probability / inverse special functions** | |
| Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Probit |
| Logit: ln(x/(1-x)) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Logit |
| **Misc: sigmoid/softplus-based** | |
| SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SmoothHardTanh) |
| NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0 | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NIPUNA) |
| **Misc: trig / Sinc / wavelets / RBF** | |
| Sinc: sin(pi*x)/(pi*x), f(0)=1 | pi * rect(w / 2) |
| MexicanHatTanh: tanh(x)*cos(omega*x) | tempered distribution (-i*pi*csch / STFT-windowed FFT for MexicanHatTanh) |
| WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t) | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for WaveletActivation |
| UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u} | tempered distribution (-i*pi*csch / STFT-windowed FFT for UniversalQuantumActivation) |
| MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e] | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MultiQuadratic |
| InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e] | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for InverseMultiQuadratic |
| **Misc: chaotic maps** | |
| ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ChaoticActivations) |
| ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim) | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ChaoticActivations |
| ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim) | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ChaoticActivations |
| ECTR: mode regular: max(tanh(ln(\|x\|+eps)), relu(x)) = x for x > 0; (x**2-1)/(x**2+1) for x < -1; 0 for -1 <= x <= 0; mode lstm: a*(tanh(x**2) + relu(x)) | tempered distribution (-i*pi*csch / STFT-windowed FFT for ECTR) |
| **Misc: KDAC / kWTA / reductions** | |
| KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w) | tempered distribution (-i*pi*csch / STFT-windowed FFT for KDAC) |
| kWTA: x_i if i in topk(x, k, dim) else 0 | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for kWTA |
| VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for VBAF |



Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup)

| expression | fourier transform F(w) |
|------------|------------------------|
| **Adaptive/ComplexActivations: sums of learned units, maxout-style, kernel** | |
| VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for VAFSplineInterpolationAF) |
| DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for DY_ReLU |
| RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \|\|x-b\|\|_2 over dim (keepdim); step: y = 1[a*x+b<=0]; mod: y = sqrt(r**2 + b**2), r = \|\|x-a\|\|_2 | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RandNNAcT) |
| KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for KernelAcT |
| **Adaptive/EIS: exponential-integral-style rational/softplus family** | |
| EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS_General) |
| EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS1) |
| EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS2) |
| EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EIS3 |
| **Adaptive/FractionallyAdaptive: Grunwald-Letnikov fractional derivatives (Gamma-weighted)** | |
| FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k | fractional-order symbol (i*w)**alpha * F_base(w) for FractionalAdaptiveAF |
| FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z)) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSoftPlus) |
| FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z) | tempered distribution (-i*pi*csch / STFT-windowed FFT for FractionalTanh) |
| FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSILU1) |
| FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSILU2) |
| FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2))) | fractional-order symbol (i*w)**alpha * F_base(w) for FractionalGELU1 |
| FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z) | fractional-order symbol (i*w)**alpha * F_base(w) for FractionalGELU2 |
| FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1) | fractional-order symbol (i*w)**alpha * F_base(w) for FractionalELU |
| FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalALU) |
| FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalReLU |
| FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5 | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalLReLU |
| FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5 | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalPReLU |
| ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ApproxFractionalALU) |
| **Adaptive/LocallyAdaptive: base wrapper** | |
| LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LAAF) |
| **Adaptive/NeuronAdaptive: multi-term per-element learned** | |
| NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NeuronAdaptiveAF) |
| SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SpecialNAF) |
| **Adaptive/Piecewise: piecewise-linear, lookup tables, maxout** | |
| MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MTLU |
| CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for CPN) |
| Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for Variant_CPN) |
| LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LuTU |
| Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for Variant_LuTU |
| Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Maxout |
| Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Maxout_ |
| **Adaptive/Mixture: ensembles of base activations f_i (frozen), N terms** | |
| ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ABU |
| MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MoGU_ |
| MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for MinMaxABU |
| TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for TCA |
| TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for TCAv2 |
| APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for APAF |
| GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GABU) |
| DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for DeepKroneckerNN |
| RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for RowdyAF |
| SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SLAF |
| ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i | spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for ChPAF |
| LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i | spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for LPAF |
| HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i | spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for HPAF |
| MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for MoGU |
| FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency) | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for FourierSeries |
| PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PAU |
| SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i)) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SafePAU |
| RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RPAU |
| ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ERA |
| OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i) | spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for OPAU |
| SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SafeOPAU |
| **Adaptive/Misc: special-function, spline, RBF, kernel and iterative units** | |
| ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ARBF |
| PGELU: y = x*Phi(x/a), per-element a | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PGELU |
| GEU: y = Phi(x/a), per-element a (Gaussian error unit) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GEU |
| SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents | fractional-order symbol (i*w)**alpha * F_base(w) for SGT |
| MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for MeLU |
| APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for APLU |
| APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for APALU |
| SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SPLASH |
| MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for MBA |
| SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SIAF |
| SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SplineInterpolationAF) |
| TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TruG) |
| ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ARiA |
| MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d | fractional-order symbol (i*w)**alpha * F_base(w) for MWF |
| ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered) | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ExpCos |
| AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for AdaptiveGabor |
| IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for IterativeRefractoryReLU |
| RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for RefractoryReLU |
| OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for OGAB |
| RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant) | tempered distribution (-i*pi*csch / STFT-windowed FFT for RationalTanh5_4) |
| AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0) | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for AdACT |
| MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16 | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MetaACON) |


Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units

| expression | fourier transform F(w) |
|------------|------------------------|
| **Adaptive/Relu** | |
| PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PReLU |
| FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FunPReLU |
| SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SAU |
| SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2 | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SMU |
| ErfReLU: x if x>=0 else a*erf(x) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ErfReLU |
| RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RMAF) |
| PVLU: relu(x) + a*sin(b*x) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PVLU |
| HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for HexaReLU |
| NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for NParameterSplineReLU |
| SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SoftExponential |
| PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PDELU |
| EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EDELU |
| PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PELU |
| AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveCombinationReLU) |
| RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSKU |
| RePSHU: 2*x - RePSKU(x) if x>=b else 0 | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSHU |
| RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSU |
| PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PFPLUS |
| ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5] | tempered distribution (-i*pi*csch / STFT-windowed FFT for ReLTanh) |
| BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for BLU |
| ReBLU: BLU(x) if x>0 else 0 | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ReBLU |
| AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for AOAF |
| DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for DReLU |
| ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ChaoticReLU |
| AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AELU) |
| **Adaptive/SAVEInspiredActivations** | |
| SAVEInspiredSin: a*sin(b*x+c) | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for SAVEInspiredSin |
| SAVEInspiredExp: a*e**(b*x) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SAVEInspiredExp |
| SAVEInspiredPow: a*x**(1-b) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SAVEInspiredPow |
| SAVEInspiredPowReLU: a*relu(x)**b | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredPowReLU |
| SAVEInspiredExpSig: e**x/(1+e**(-a*x)) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SAVEInspiredExpSig) |
| SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d)) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredLinDiv |
| SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredFuncReLU |
| SAVEInspiredReluFunc: relu(f_1(x)*f_2(x)) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredReluFunc |
| **Adaptive/Sigmoid** | |
| AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2 | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveSigmoid) |
| ASSF: sigma(a*x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ASSF) |
| TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped) | tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft) |
| TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1 | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TanhSoft1) |
| TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8 | tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft2) |
| TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1 | tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft3) |
| PSF: sigma(x)**m | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PSF) |
| GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8 | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GRA |
| **Adaptive/Softmax** | |
| TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x) | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for TunedSoftmax |
| LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for LNORM |
| GLSoftmax: softmax(LNORM(x)) over dim | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for GLSoftmax |
| PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PNORM |
| GPSoftmax: softmax(PNORM(x)) over dim | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for GPSoftmax |
| FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8) | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for FunctionalSoftMax |
| **Adaptive/SquareRoot** | |
| MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MSRF |
| StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for StepPlus |
| BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for BipolarPlus |
| SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SReLUPlus |
| TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for TSAFPlus |
| HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HardShrinkPlus |
| MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MeLUPlus |
| ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ELUPlus |
| SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SignReLU |
| SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SignReLUPlus |
| MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MishPlus |
| **Adaptive/WeightedSigmoid** | |
| AdaptiveSwish: x*sigma(a*x) (uses ASSF) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveSwish) |
| ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ACON_B) |
| ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ACORN_C) |
| PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PATS) |
| AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for AQuLU |
| SinLU: (x + a*sin(b*x))*sigma(x) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SinLU) |
| ErfAct: x*erf(a*e**(b*x)) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ErfAct |
| PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PSerf |
| Swim: 0.5*x*(1 + a*x/sqrt(1+x**2)) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Swim |
| **Complex** | |
| ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase | 2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexActivation |
| ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ModReLU |
| zReLU: z if 0<=arg(z)<=pi/2 else 0 | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for zReLU |
| ComplexSigmoid: 1/(1+e**(-z)) (holomorphic) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSigmoid) |
| ComplexTanh: sinh(z)/cosh(z) (holomorphic) | tempered distribution (-i*pi*csch / STFT-windowed FFT for ComplexTanh) |
| ComplexSiLU: z*sigma(z) (holomorphic) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSiLU) |
| ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSoftplus) |
| ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexMish) |
| ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option) | tempered distribution (-i*pi*csch / STFT-windowed FFT for ComplexGELU) |
| ComplexSoftsign: z/(1+abs(z)) | 2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexSoftsign |
| ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexGLU) |
| ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexLogSigmoid) |
| ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire) | weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ComplexSinc |
| ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept) | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for ComplexSoftmax |
| ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0) | multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for ComplexLogSoftmax |
| ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k | 2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexCustomStringActivationLayer |
| **ConvolutionActivations** | |
| ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ConvolutionActivation |
| **GatedLinearUnits** | |
| GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GatedLinearUnits |
| GLUActivation: f1(x1)*f2(x2) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GLUActivation |
| GTUActivation: tanh(x1)*sigma(x2) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GTUActivation) |
| ReGLUActivation: x1*relu(x2) | piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ReGLUActivation |
| GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GEGLUActivation |
| SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SwiGLUActivation) |
| EGLUActivation: x1*e**(-x2**2) | Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EGLUActivation |
| LiGLUActivation: x1*x2 (bilinear) | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for LiGLUActivation |
| SEGLUActivation: sigma(x1)*e**(x2) | tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SEGLUActivation) |
| CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k | tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CustomStringActivationLayer |





==================== POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND ====================

Scope: polynomial/orthogonal-basis spectra, nD vector-calculus k-space symbols, tempered distributions, tensor/matrix FFT & resolvents, finite/number-theoretic Fourier sums, and discrete/DTFT/DFT/stochastic spectral representations.

Polynomial Space:

| expression | fourier transform |
|------------|-------------------|
| sum_(k=0..n) a_k * t**k (on R) | 2*pi * sum_(k=0..n) a_k * i**k * delta^(k)(w) |
| t**n * rect(t / 2) | 2 * i**n * d^n/dw^n (sin(w)/w) |
| Legendre P_n(t) * rect(t / 2) | 2 * (-i)**n * j_n(w) (spherical Bessel) |
| Chebyshev T_n(t) / sqrt(1-t**2) * rect(t / 2) | pi * (-i)**n * J_n(w) |
| Hermite H_n(t) * e**(-t**2 / 2) | sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2 / 2) |
| Laguerre L_n(t) * e**(-t/2) * H(t) | (i*w - 1/2)**n / (i*w + 1/2)**(n+1) |
| Polynomial multiplication p(t)*q(t) via FFT | IFFT(FFT(p) * FFT(q)) in O(N log N) |

Vector Space and Vector Calculus (Euclidean R**n unless noted):

| expression | fourier transform |
|------------|-------------------|
| grad f(x) | i * k * F(k) |
| div V(x) | i * k . V_hat(k) |
| curl V(x) (R**3) | i * k x V_hat(k) |
| Laplacian f(x) | -\|\|k\|\|**2 * F(k) |
| Poisson equation Laplacian u = -rho | U(k) = rho_hat(k) / \|\|k\|\|**2 |
| Helmholtz equation (Laplacian + k0**2) u = -f | U(k) = F(k) / (\|\|k\|\|**2 - k0**2) |
| Heat equation du/dt = alpha * Laplacian u | U(t, k) = U(0, k) * e**(-alpha * \|\|k\|\|**2 * t) |
| Wave equation d2u/dt2 = c**2 * Laplacian u | U(t, k) = U(0,k)*cos(c*\|\|k\|\|*t) + U_t(0,k)*sin(c*\|\|k\|\|*t)/(c*\|\|k\|\|) |
| Schrodinger i*du/dt = -(1/2)*Laplacian u | U(t, k) = U(0, k) * e**(-i * \|\|k\|\|**2 * t / 2) |
| Radon Transform R f(theta, s) (Fourier Slice) | F_1D{R f(theta, .)}(w) = F_nD(w * theta) |

Function Spaces and Tempered Distributions:

| expression | fourier transform |
|------------|-------------------|
| Schwartz space S(R**n) | F: S(R**n) -> S(R**n) is a topological isomorphism |
| L**2(R**n) (Plancherel) | F: L**2 -> L**2 is unitary up to (2*pi)**(n/2) |
| Tempered distributions S'(R**n) | <F{T}, phi> = <T, F{phi}> |
| Sobolev space H**s(R**n) | f in H**s <=> (1 + \|\|k\|\|**2)**(s/2) * F(k) in L**2(R**n) |
| P.V.(1 / x) | -i*pi * sign(w) |
| \|x\|**(alpha - n) (Riesz potential, 0 < alpha < n) | c_(n,alpha) * \|\|k\|\|**(-alpha) |

Tensors (nD FFT and spectral tensor fields):

| expression | fourier transform |
|------------|-------------------|
| nD Tensor FFT over axes (d_1..d_r) | X_hat[k_1..k_r] = sum x[n_1..n_r] * prod_m e**(-2*pi*i*k_m*n_m/N_m) |
| Mode-m Tensor-Matrix product + FFT | commutes with FFT along other modes |
| Covariant Laplacian on compact manifold M | spectral expansion f = sum_j <f, phi_j> * phi_j, Laplacian phi_j = -lambda_j * phi_j |

Matrices (circulant diagonalization, resolvents, spectral measures):

| expression | fourier transform |
|------------|-------------------|
| Circulant matrix C(c) | C = F* * diag(FFT(c)) * F (diagonalized by DFT matrix F) |
| Block-circulant BCCB matrix | diagonalized by 2D DFT |
| Toeplitz matrix-vector product T*v | embed in 2N circulant -> O(N log N) via FFT |
| e**(t*A) * H(t) | (i*w*I - A)**(-1) (resolvent for Hurwitz A) |
| LTI system y = C * e**(t*A) * B * H(t) + D*delta(t) | H(i*w) = C * (i*w*I - A)**(-1) * B + D |
| 2D Image / Kernel I(x, y) | 2D DFT I_hat(u, v) = sum_x sum_y I(x,y)*e**(-2*pi*i*(u*x/M + v*y/N)) |

Number Theory and Discrete Structures:

| expression | fourier transform |
|------------|-------------------|
| Finite Fourier Transform on Z/N Z | f_hat(k) = sum_(n=0..N-1) f(n) * e**(-2*pi*i*k*n/N) |
| Quadratic Gauss sum g(a; p) | sum_(n=0..p-1) e**(2*pi*i*a*n**2/p) |
| Ramanujan sum c_q(n) | sum_(1<=a<=q, gcd(a,q)=1) e**(2*pi*i*a*n/q) |
| Gauss sum of Dirichlet character chi | tau(chi) = sum_(a=1..q) chi(a) * e**(2*pi*i*a/q) |
| Theta function modularity (Poisson summation) | sum_n e**(-pi*t*n**2) = (1/sqrt(t)) * sum_k e**(-pi*k**2/t) |
| Mellin-Fourier transform on R_+^* | M[f](s) = integral(0..inf) x**(s-1)*f(x) dx = F{f(e**u)}(i*s) |

Discrete, q-, Time-Scale and Stochastic Calculus:

| expression | fourier transform |
|------------|-------------------|
| DTFT of x[n] | X(e**(i*w)) = sum_(n=-inf..inf) x[n] * e**(-i*w*n) |
| DTFT of delta[n - n0] | e**(-i*w*n0) |
| DTFT of a**n * u[n] (\|a\| < 1) | 1 / (1 - a*e**(-i*w)) |
| DTFT of rect_N[n] (0 <= n < N) | e**(-i*w*(N-1)/2) * sin(w*N/2) / sin(w/2) |
| Z-Transform on unit circle z = e**(i*w) | X(z)\|_(z=e**(i*w)) = DTFT{x[n]}(w) |
| Walsh-Hadamard Transform on F_2**n | f_hat(u) = sum_(x in F_2**n) f(x) * (-1)**(u . x) |
| Stationary process X_t (Cramer spectral rep.) | X_t = integral(-inf..inf) e**(i*w*t) dZ(w), E[\|dZ(w)\|**2] = dF_X(w) |
| Levy process characteristic exponent | E[e**(i*w*X_t)] = e**(t * psi(w)) (Levy-Khintchine formula) |
| Fractional Brownian Motion H in (0,1) | spectral density S(w) ~ \|w\|**(-(2*H + 1)) |

==================== CONVENTIONS, THEOREMS AND PROPERTIES (EXTENDED) ====================

Scope: extended handbook coverage of the continuous Fourier transform on R and R**n: all normalization and sign conventions with conversion rules, existence/inversion/Plancherel/Hausdorff-Young/Paley-Wiener/Bochner/Wiener theorems, every standard property and symmetry rule, moments and uncertainty principles, exhaustive pair tables (algebraic, exponential, Gaussian, trigonometric, windows, special functions, generalized functions), characteristic functions and Levy-Khintchine, multidimensional/radial transforms, sine/cosine/Hartley/Hilbert transforms, DTFT/DFT/FFT with operation counts, Fourier series, Poisson summation and sampling, time-frequency analysis, Fourier analysis on groups, spectral estimation, PDE/ODE kernels, optics/NMR/crystallography/quantum bridges and machine-learning bridges. Default convention (unless stated): F(w) = integral f(t)*e**(-i*w*t) dt, f(t) = (1/(2*pi)) integral F(w) e**(i*w*t) dw.

Convention A (angular, non-unitary, this file's default): F_A(w) = integral(-inf..inf) f(t)*e**(-i*w*t) dt; inverse f(t) = (1/(2*pi)) * integral F_A(w)*e**(i*w*t) dw
Convention B (ordinary frequency xi, unitary, no 2*pi in the inverse): F_B(xi) = integral f(t)*e**(-2*pi*i*xi*t) dt; inverse f(t) = integral F_B(xi)*e**(2*pi*i*xi*t) dxi; F_B(xi) = F_A(2*pi*xi)
Convention C (unitary angular): F_C(w) = (1/sqrt(2*pi)) * integral f(t)*e**(-i*w*t) dt; inverse f(t) = (1/sqrt(2*pi)) * integral F_C(w)*e**(i*w*t) dw; F_C(w) = F_A(w)/sqrt(2*pi)
Convention D (physics, plus sign in forward kernel): F_D(w) = integral f(t)*e**(+i*w*t) dt; F_D(w) = F_A(-w); time-reversal of every sign-dependent entry (i*w <-> -i*w, e**(-i*w*t0) <-> e**(+i*w*t0))
Convention E (general a, b): F(w) = sqrt(\|b\|/(2*pi)**(1-a)) * integral f(t)*e**(i*b*w*t) dt (Mathematica FourierParameters {a,b}); inverse uses sqrt(\|b\|/(2*pi)**(1+a)) and e**(-i*b*w*t)
Conversion A to B: F_B(xi) = F_A(2*pi*xi); to recover A from a B table replace xi by w/(2*pi)
Conversion A to C: divide every A-entry by sqrt(2*pi); convolution theorem becomes F_C{f*g} = sqrt(2*pi)*F_C{f}*F_C{g}, product theorem F_C{f*g} = (1/sqrt(2*pi))*(F_C{f} conv F_C{g})
Conversion A to D (sign flip): F_D(w) = F_A(-w); a pair f(t) <-> F(w) in A reads f(t) <-> F(-w) in D; real-even and real-odd symmetries unchanged for even signals, odd transforms change sign
Conversion table for the delta function: A: F{1} = 2*pi*delta(w); B: F{1} = delta(xi); C: F{1} = sqrt(2*pi)*delta(w)
Conversion table for the Gaussian: A: e**(-t**2/2) <-> sqrt(2*pi)*e**(-w**2/2); B: e**(-pi*t**2) <-> e**(-pi*xi**2); C: e**(-t**2/2) <-> e**(-w**2/2) (self-dual in B and C only)
Conversion table for differentiation: A: f' <-> i*w*F; B: f' <-> 2*pi*i*xi*F_B; C: f' <-> i*w*F_C
Conversion table for convolution: A: f*g <-> F*G; B: f*g <-> F_B*G_B; C: f*g <-> sqrt(2*pi)*F_C*G_C
Conversion table for Parseval: A: integral \|f\|**2 dt = (1/(2*pi)) integral \|F\|**2 dw; B and C: integral \|f\|**2 = integral \|F\|**2 (unitary)
Conversion table for duality: A: F{F(t)} = 2*pi*f(-w); B: F{F_B(t)} = f(-xi); C: F{F_C(t)} = f(-w)
Conversion table for the Dirac comb: A: III_T <-> (2*pi/T)*III_(2*pi/T)(w); B: III_T <-> (1/T)*III_(1/T)(xi); C: III_T <-> (sqrt(2*pi)/T)*III_(2*pi/T)(w)
Fourier operator powers (convention B or C): F**2 f(t) = f(-t), F**4 = identity, spectrum {1, -i, -1, i}, eigenfunctions are the Hermite functions with eigenvalue (-i)**n
Fourier operator eigenvalues in convention A: A/sqrt(2*pi) has eigenvalues (-i)**n with eigenfunctions h_n(t) = H_n(t)*e**(-t**2/2) (physicists' Hermite H_n)
Existence (classical): f in L**1(R) -> F is bounded, \|F(w)\| <= ||f||_1, F is uniformly continuous on R
Riemann-Lebesgue lemma: f in L**1(R) -> F(w) -> 0 as \|w\| -> inf (C_0 range; the map L**1 -> C_0 is injective, not surjective)
Uniqueness theorem: f, g in L**1 with F_f = F_g everywhere -> f = g almost everywhere
Inversion theorem (L**1): f in L**1 and F in L**1 -> f(t) = (1/(2*pi)) integral F(w)*e**(i*w*t) dw at every point of continuity (a.e. in general)
Pointwise inversion at jumps: f in L**1 piecewise smooth -> (1/(2*pi)) * PV integral F e**(i*w*t) dw = (f(t+) + f(t-))/2
Plancherel theorem: F extends from L**1 intersect L**2 to a bijective isometry of L**2(R) (unitary after 1/sqrt(2*pi)); ||F||_2**2 = 2*pi*||f||_2**2 in convention A
Parseval identity (inner product form): integral f(t)*conj(g(t)) dt = (1/(2*pi)) * integral F(w)*conj(G(w)) dw
Parseval product identity: integral f(t)*g(t) dt = (1/(2*pi)) * integral F(w)*G(-w) dw; also integral f*G dt = integral F*g dw (multiplication formula)
Hausdorff-Young inequality: 1 <= p <= 2, 1/p + 1/q = 1 -> ||F{f}||_q <= ||f||_p in convention B (norm 1); no such bound for p > 2
Babenko-Beckner (sharp Hausdorff-Young): 1 < p <= 2, 1/p + 1/q = 1 -> ||F_B{f}||_q <= A_p**n * ||f||_p in R**n with A_p = sqrt(p**(1/p)/q**(1/q)) < 1 (convention B), equality for Gaussians; A_1 = A_2 = 1
Young inequality for convolution: ||f*g||_r <= ||f||_p ||g||_q for 1/p + 1/q = 1 + 1/r, 1 <= p,q,r <= inf (sharp constant by Beckner-Brascamp-Lieb: Gaussian extremizers)
Paley-Wiener (L**2 form): f in L**2(R) has F supported in [-W, W] iff f extends to an entire function of exponential type <= W with f restricted to R in L**2
Paley-Wiener (Schwartz form): F in C_c-infinity supported in [-W, W] iff f entire with \|f(z)\| <= C_N*(1+\|z\|)**(-N)*e**(W*\|Im z\|) for every N
Paley-Wiener-Schwartz theorem: a distribution u has compact support (in convex hull ball radius W) iff F{u} is entire with polynomial growth times e**(W*\|Im z\|)
Paley-Wiener (Hardy-space form): f in L**2(R) vanishes for t < 0 iff F(w) is the boundary value of a function in H**2 of the lower half-plane Im w < 0 (convention A, kernel e**(-i*w*t))
Paley-Wiener criterion for causal factorization: \|F\| in L**2 with integral \|log\|F(w)\|\|/(1 + w**2) dw < inf -> exists a causal (minimum-phase) F_+ with \|F_+\| = \|F\| a.e.
Bochner theorem (positive-definite functions): continuous phi on R**n is positive-definite iff phi(x) = integral e**(i*k.x) dmu(k) for a finite non-negative Borel measure mu
Bochner-Schwartz theorem: a tempered distribution is positive-definite iff its Fourier transform is a non-negative tempered measure
Bochner theorem for characteristic functions: phi is the characteristic function of a probability law iff phi continuous, phi(0) = 1, positive-definite (Levy continuity theorem for convergence)
Levy continuity theorem: X_n -> X in distribution iff phi_n(w) -> phi(w) pointwise with phi continuous at w = 0
Polya criterion: phi even, phi(0) = 1, convex and decreasing on (0, inf), phi(w) -> 0 as w -> inf, implies phi is a characteristic function (mixture of triangular laws)
Wiener-Khinchin theorem: for wide-sense stationary X with continuous autocovariance R(tau), S(w) = integral R(tau)*e**(-i*w*tau) dtau >= 0 exists as a spectral measure (Bochner) and R(tau) = (1/(2*pi)) integral S(w) e**(i*w*tau) dw
Wiener Tauberian theorem: if F{f}(w) != 0 for all w (f in L**1) then translates of f span a dense subspace of L**1; equivalent form for convolution operators
Wiener lemma (absolutely convergent Fourier series): if f has absolutely convergent Fourier series and f != 0 on the circle then 1/f has absolutely convergent Fourier series
Wiener-Levy theorem: F analytic on a neighborhood of the range of an absolutely convergent Fourier series f -> F(f) has absolutely convergent Fourier series
Wiener algebra: A(T) = {f : sum \|c_n\| < inf} is a Banach algebra under pointwise product with norm sum \|c_n\| (Fourier image of l**1 convolution algebra)
Gelfand transform of L**1(R): the maximal ideal space of the convolution algebra L**1(R) is R (characters e**(-i*w*t)), and the Gelfand transform is the Fourier transform
Linearity (extended): F{sum a_k*f_k} = sum a_k*F_k for finite sums; extends to absolutely convergent series sum \|a_k\|*||f_k||_1 < inf and to L**2 limits
Scaling/dilation (nD): F{f(A*x)}(k) = F(A**(-T)*k)/\|det A\|; for A = a*I in R**n: F(k/a)/\|a\|**n
Shift in frequency (modulation) in nD: F{e**(i*k0.x)*f(x)}(k) = F(k - k0)
Shift in time in nD: F{f(x - x0)}(k) = e**(-i*k.x0)*F(k)
Reflection / parity: F{f(-x)} = F(-k); radial functions have radial transforms (parity invariant)
Conjugation: F{conj(f)}(w) = conj(F(-w)); so f real iff F(-w) = conj(F(w)) (Hermitian symmetry)
Differentiation theorem (distributional): F{u'} = i*w*F{u} holds for every tempered distribution u; F{u**(n)} = (i*w)**n*F{u}
Differentiation theorem (classical): f in C**n with f, f', ..., f**(n) in L**1 -> F{f**(n)} = (i*w)**n*F and \|F(w)\| <= C/(1+\|w\|)**n (decay rate from smoothness)
Smoothness-decay duality: f in L**1 with t**n f in L**1 -> F in C**n (and F**(k) = F{(-i*t)**k f}); f in C**n with f**(k) in L**1 -> \|F(w)\| = o(\|w\|**(-n))
Integration theorem: F{integral(-inf..t) f} = F(w)/(i*w) + pi*F(0)*delta(w); if F(0) = 0 (zero mean) and f in L**1 the antiderivative F(w)/(i*w) is classical
Repeated integration: for I**n f = f * (t_+**(n-1)/(n-1)!) one has F{I**n f}(w) = F(w) * (i*w + 0)**(-n) (boundary value from Im w < 0, delta terms at w = 0)
Convolution theorem (L**1): f, g in L**1 -> f*g in L**1 and F{f*g} = F*G pointwise; also valid when f in L**1, g in L**2
Convolution theorem (distributions): u in S', phi in S -> F{u*phi} = F{u}*F{phi}; for u in E' (compact support) and v in S': F{u*v} = F{u}*F{v}
Product theorem: F{f*g} = (1/(2*pi))*(F conv G) for f, g in L**2 (both in L**2, product in L**1)
Cross-correlation theorem: F{f star g}(w) = conj(F(w))*G(w) with (f star g)(t) = integral conj(f(tau))*g(t + tau) dtau
Autocorrelation theorem: F{f star f}(w) = \|F(w)\|**2 >= 0; positive-definiteness of autocorrelations
Convolution identities: f*delta = f; f*delta' = f'; f*delta(. - a) = f(. - a); (f*g)' = f'*g = f*g'; supp(f*g) subset supp f + supp g
Convolution algebra: L**1(R) is a commutative Banach algebra without unit; approximate identities phi_eps(t) = phi(t/eps)/eps with integral phi = 1 satisfy phi_eps*f -> f in L**p (p < inf)
Duality (full): F{F{f}}(t) = 2*pi*f(-t); any pair f <-> F gives F(t) <-> 2*pi*f(-w); for even f: F(t) <-> 2*pi*f(w)
Symmetry table (f real): F(-w) = conj(F(w)); Re F even, Im F odd, \|F\| even, arg F odd
Symmetry table (f real and even): F real and even
Symmetry table (f real and odd): F purely imaginary and odd
Symmetry table (f purely imaginary): F(-w) = -conj(F(w)); Re F odd, Im F even
Symmetry table (f imaginary and even): F purely imaginary and even
Symmetry table (f imaginary and odd): F real and odd
Symmetry table (f even complex): F even; (f odd complex): F odd
Symmetry table (f Hermitian: f(-t) = conj(f(t))): F real
Symmetry table (f anti-Hermitian: f(-t) = -conj(f(t))): F purely imaginary
Decomposition: f = f_e + f_o with f_e = (f(t) + f(-t))/2, f_o = (f(t) - f(-t))/2 -> F = 2*integral(0..inf) f_e cos(w*t) dt - 2*i*integral(0..inf) f_o sin(w*t) dt
Real-signal reconstruction: f(t) = (1/pi) * integral(0..inf) [A(w)*cos(w*t) - B(w)*sin(w*t)] dw with F = A + i*B (A = Re F, B = Im F)
Moment theorem (angular, convention A): integral t**n f(t) dt = i**n * F**(n)(0); in convention B: integral t**n f(t) dt = (i/(2*pi))**n * F_B**(n)(0)
Moment theorem (area): integral f(t) dt = F(0); first moment: integral t f(t) dt = i*F'(0); centroid t_bar = i*F'(0)/F(0)
Moment expansion: for f with finite moments, F(w) = sum_(n) (-i*w)**n*m_n/n! (Taylor series of the moment-generating form) when the series converges
Frequency-domain moments (dual): integral w**n F(w) dw = 2*pi * (-i)**n * f**(n)(0) (convention A); integral F(w) dw = 2*pi*f(0)
Energy theorem (Rayleigh): E = integral \|f\|**2 dt = (1/(2*pi)) integral \|F\|**2 dw; Gaussian pulses give equality of time and frequency spread product
Duration and bandwidth definitions (RMS): Delta_t**2 = integral (t - t_bar)**2 \|f\|**2 dt / E; Delta_w**2 = integral (w - w_bar)**2 \|F\|**2 dw / (2*pi*E)
Heisenberg-Pauli-Weyl uncertainty principle: Delta_t * Delta_w >= 1/2 (convention A, RMS widths of \|f\|**2 and \|F\|**2/(2*pi)); equality iff f(t) = c*e**(i*w0*t)*e**(-a*(t - t0)**2) with real a > 0 (modulated Gaussian, no chirp)
Heisenberg uncertainty in convention B: sigma_t * sigma_xi >= 1/(4*pi) with equality iff f Gaussian
Heisenberg inequality (integral form, convention C): ||t*f||_2 * ||w*F_C||_2 >= (1/2)*||f||_2**2 for f in the domain
Robertson-Schrodinger uncertainty (quantum form): sigma_A*sigma_B >= (1/2)*\|<[A,B]>\| with A = t, B = -i d/dt, [A,B] = i -> sigma_t*sigma_w >= 1/2
Hirschman entropic uncertainty: ||f||_2 = 1, convention B -> h(\|f\|**2) + h(\|F_B\|**2) >= log(e/2) per dimension (Shannon differential entropies, nats), sharper than Heisenberg
Beckner entropic uncertainty (sharp): obtained by differentiating the Babenko-Beckner inequality at p = 2; equality iff f is a Gaussian (centered at any point, any modulation)
Bialynicki-Birula-Mycielski inequality: S_x + S_p >= n*(1 + ln(pi)) (hbar = 1, convention C unitary, entropies in nats) equivalent to Hirschman-Beckner
Donoho-Stark uncertainty principle: if f in L**2 is eps_T-concentrated on T and F is eps_W-concentrated on W then \|T\|*\|W\| >= 2*pi*(1 - eps_T - eps_W)**2 (convention A, measure of sets)
Donoho-Stark (support form): f != 0 in L**2 -> \|supp f\| * \|supp F\| >= 2*pi (angular) or >= 1 in convention B (support sizes, no zero-measure exceptions)
Discrete (Donoho-Stark) uncertainty on Z/N: x != 0 -> \|supp x\| * \|supp X\| >= N for the DFT
Tao uncertainty principle (prime N): x != 0 in C**N, N prime -> \|supp x\| + \|supp X\| >= N + 1
Elad-Bruckstein mutual coherence form: x = Phi*a = Psi*b two representations -> \|a\|_0 + \|b\|_0 >= 2/mu with mu the mutual coherence of the pair of bases (Fourier and spikes: mu = 1/sqrt(N))
Hardy uncertainty principle: if \|f(t)\| <= C*e**(-pi*a*t**2) and \|F_B(xi)\| <= C*e**(-pi*b*xi**2) with a*b > 1 then f = 0; a*b = 1 gives f = c*e**(-pi*a*t**2); a*b < 1 gives infinitely many solutions
Beurling uncertainty principle: integral integral \|f(x)\|*\|F_B(y)\|*e**(2*pi*\|x*y\|) dx dy < inf implies f = 0
Benedicks theorem: f in L**1 with supp f and supp F both of finite measure -> f = 0 (a function and its transform cannot both have support of finite measure)
Amrein-Berthier theorem: for sets S, Sigma of finite measure ||f||_2**2 <= C(\|S\|*\|Sigma\|)*(||f||_(L**2(R minus S))**2 + ||F||_(L**2(R minus Sigma))**2)
Logvinenko-Sereda / Nazarov: for f with spectrum in an interval of length W and a relatively dense set E: integral_E \|f\|**2 >= c(W,E) integral \|f\|**2 (spectral support gives lower bound on any thick set)
Landau-Pollak-Slepian: the operator of time limiting to [-T, T] and band-limiting to [-W, W] has about 2*W*T/pi significant eigenvalues (angular W); prolate spheroidal wave functions are its eigenfunctions
Slepian-Pollak concentration: with c = W*T the largest eigenvalue lambda_0(c) -> 1 super-exponentially; number of eigenvalues > 1/2 is floor(2*c/pi) + O(log c)
Fourier restriction (Tomas-Stein): for 1 <= p <= 2(n+1)/(n+3) the restriction of F{f} to the unit sphere S**(n-1) is bounded L**p(R**n) -> L**2(S**(n-1))
Stein-Tomas extension: f in L**2(S**(n-1)) -> (f dsigma)^ in L**q(R**n) for q >= 2(n+1)/(n-1)
Fourier multiplier theorem (Mikhlin): if m satisfies \|d**a m(xi)\| <= C_a \|xi\|**(-\|a\|) for \|a\| <= floor(n/2) + 1 then T_m f = F**(-1)(m F f) is bounded on L**p(R**n) for 1 < p < inf
Hormander-Mikhlin multiplier condition: m in C**k with k > n/2 and sup_R R**(2*\|a\|-n) integral_(R<\|xi\|<2R) \|d**a m\|**2 dxi < inf is sufficient for L**p boundedness
Marcinkiewicz multiplier theorem (R**1): m of bounded variation on dyadic intervals and bounded -> T_m bounded on L**p(R) for 1 < p < inf
Sobolev embedding via Fourier: s > n/2 -> H**s(R**n) subset C_0(R**n) because integral \|F\| dk <= C*||f||_(H**s) (Cauchy-Schwarz with (1+\|k\|**2)**(-s) integrable)
Sobolev trace theorem (Fourier proof): u in H**s(R**n), s > 1/2 -> restriction to hyperplane in H**(s-1/2)(R**(n-1))
Bernstein inequality: if supp F subset [-W, W] then ||f'||_p <= W*||f||_p for 1 <= p <= inf, with equality for f = e**(i*W*t) in the sup-norm sense
Nikolskii inequality: supp F subset [-W, W] -> ||f||_q <= C*(W)**(1/p - 1/q)*||f||_p for 1 <= p <= q <= inf
Plancherel-Polya inequality: f entire of exponential type W bounded in L**p(R) -> sum_n \|f(x_n)\|**p <= C*||f||_p**p for a W-separated sequence
Hilbert transform of band-limited signals: H[f] has the same spectral support as f and ||H[f]||_2 = ||f||_2; H**2 = -I on L**2(R)

Corrected and extended one-dimensional pairs, algebraic and exponential families (convention A):

| expression f(t) | fourier transform F(w) |
|-----------------|------------------------|
| **Corrected Cauchy-type pairs (analytic half-plane forms)** | |
| 1 / (a + i*t) (a > 0), correct version of the pair listed in the main table | 2*pi * e**(a*w) * H(-w) (supported on w < 0) |
| 1 / (a - i*t) (a > 0), correct version of the pair listed in the main table | 2*pi * e**(-a*w) * H(w) (supported on w > 0) |
| 1 / (a - i*t)**n (a > 0, n >= 1) | 2*pi * w**(n-1) * e**(-a*w) * H(w) / (n-1)! |
| 1 / (a + i*t)**n (a > 0, n >= 1) | 2*pi * (-w)**(n-1) * e**(a*w) * H(-w) / (n-1)! |
| 1 / (t + i*0) (boundary value from Im t > 0) | -2*pi*i * H(w) |
| 1 / (t - i*0) (boundary value from Im t < 0) | 2*pi*i * H(-w) |
| 1 / (t + i*a)**n (a > 0, n >= 1) | (-i)**n * 2*pi * w**(n-1) * e**(-a*w) * H(w) / (n-1)! |
| 1 / (t - i*a)**n (a > 0, n >= 1) | i**n * 2*pi * (-w)**(n-1) * e**(a*w) * H(-w) / (n-1)! |
| **Two-sided exponentials and Lorentzians** | |
| \|t\| * e**(-a*\|t\|) (a > 0) | 2*(a**2 - w**2) / (a**2 + w**2)**2 |
| t**2 * e**(-a*\|t\|) (a > 0) | 4*a*(a**2 - 3*w**2) / (a**2 + w**2)**3 |
| t**n * e**(-a*\|t\|) (a > 0, n integer >= 0) | n! * ((a + i*w)**(-(n+1)) + (-1)**n * (a - i*w)**(-(n+1))) |
| sign(t) * e**(-a*\|t\|) (a > 0) | -2*i*w / (a**2 + w**2) |
| e**(-a*\|t\|) * cos(w0*t) (a > 0) | a / (a**2 + (w - w0)**2) + a / (a**2 + (w + w0)**2) |
| e**(-a*\|t\|) * sin(w0*t) (a > 0) | -i*a * (1/(a**2 + (w - w0)**2) - 1/(a**2 + (w + w0)**2)) |
| e**(-a*\|t\|) * e**(i*w0*t) (a > 0) | 2*a / (a**2 + (w - w0)**2) |
| e**(-a*t) * H(t) * H(T - t) (a complex, 0 < t < T window) | (1 - e**(-(a + i*w)*T)) / (a + i*w) |
| (t**2 + a**2)**(-s) (a > 0, s > 0) | 2*sqrt(pi)/Gamma(s) * (\|w\|/(2*a))**(s - 1/2) * K_(s-1/2)(a*\|w\|) |
| 1 / (t**2 + a**2)**3 (a > 0) | pi * (3 + 3*a*\|w\| + a**2*w**2) * e**(-a*\|w\|) / (8*a**5) |
| 1 / (t**2 + a**2)**(3/2) (a > 0) | 2*\|w\| * K_1(a*\|w\|) / a |
| t**2 / (t**2 + a**2)**2 (a > 0) | (pi/(2*a)) * (1 - a*\|w\|) * e**(-a*\|w\|) |
| 1 / ((t - b)**2 + a**2) (a > 0, b real) | (pi/a) * e**(-i*b*w) * e**(-a*\|w\|) |
| 1 / ((t**2 + a**2)*(t**2 + b**2)) (a, b > 0, a != b) | pi/(b**2 - a**2) * (e**(-a*\|w\|)/a - e**(-b*\|w\|)/b) |
| 1 / (t**4 + a**4) (a > 0) | pi * e**(-a*\|w\|/sqrt(2)) * (cos(a*w/sqrt(2)) + sin(a*\|w\|/sqrt(2))) / (sqrt(2)*a**3) |
| P.V. 1 / (t**2 - a**2) (a > 0) | -(pi/a) * sin(a*\|w\|) |
| ln((t**2 + a**2)/(t**2 + b**2)) (a, b > 0) | -2*pi*(e**(-a*\|w\|) - e**(-b*\|w\|)) / \|w\| (w != 0) |
| t**(nu-1) * e**(-a*t) * H(t) (a > 0, Re nu > 0) | Gamma(nu) * (a + i*w)**(-nu) (principal branch) |
| \|t\|**(nu-1) * e**(-a*\|t\|) (a > 0, nu > 0) | 2*Gamma(nu) * (a**2 + w**2)**(-nu/2) * cos(nu*atan(w/a)) |
| E_1(a*\|t\|) (exponential integral, a > 0) | (2/w) * atan(w/a) |
| K_nu(a*\|t\|) (a > 0, \|nu\| < 1) | pi * cosh(nu*asinh(w/a)) / (cos(pi*nu/2) * sqrt(a**2 + w**2)) |
| e**(a*t) / (1 + e**t) (0 < a < 1) | pi / sin(pi*(a - i*w)) |
| 1 / (cosh(t) + cos(alpha)) (\|alpha\| < pi) | 2*pi * sinh(alpha*w) / (sin(alpha) * sinh(pi*w)) |
| 1 / (1 + cosh(t)) = 1/(2*cosh(t/2)**2) | 2*pi*w / sinh(pi*w) |
| t * sech(a*t) (a > 0) | -i*pi**2 * sech(pi*w/(2*a)) * tanh(pi*w/(2*a)) / (2*a**2) |
| t / sinh(t) | (pi**2/2) * sech(pi*w/2)**2 |
| sin(a*t) / sinh(b*t) (a real, b > 0) | (pi/b) * sinh(pi*a/b) / (cosh(pi*a/b) + cosh(pi*w/b)) |
| cos(a*t) / cosh(b*t) (a real, b > 0) | (2*pi/b) * cosh(pi*a/(2*b)) * cosh(pi*w/(2*b)) / (cosh(pi*a/b) + cosh(pi*w/b)) |

Gaussian family, chirps, Hermite and Mexican-hat pairs (convention A unless noted):

| expression f(t) | fourier transform F(w) |
|-----------------|------------------------|
| e**(-t**2/(2*sigma**2)) (sigma > 0) | sigma*sqrt(2*pi) * e**(-sigma**2*w**2/2) |
| e**(-t**2/(2*sigma**2)) / (sigma*sqrt(2*pi)) (normal pdf) | e**(-sigma**2*w**2/2) (self-reciprocal widths: sigma_t*sigma_w = 1) |
| e**(-pi*t**2) | e**(-w**2/(4*pi)) (convention B: e**(-pi*xi**2), self-dual) |
| t**2 * e**(-a*t**2) (Re a > 0) | sqrt(pi/a) * (1/(2*a) - w**2/(4*a**2)) * e**(-w**2/(4*a)) |
| e**(-a*t**2 + b*t) (Re a > 0, b complex) | sqrt(pi/a) * e**((b - i*w)**2/(4*a)) |
| e**(-(a - i*b)*t**2) (a > 0, b real) | sqrt(pi/(a - i*b)) * e**(-w**2/(4*(a - i*b))) (principal square root) |
| e**(-(t - t0)**2/(2*sigma**2)) * e**(i*w0*t) | sigma*sqrt(2*pi) * e**(-i*(w - w0)*t0) * e**(-sigma**2*(w - w0)**2/2) |
| e**(-i*a*t**2) (a > 0, chirp, opposite sign) | sqrt(pi/a) * e**(-i*pi/4) * e**(i*w**2/(4*a)) |
| e**(i*pi*t**2) | e**(i*pi/4) * e**(-i*w**2/(4*pi)) (Fresnel/Gauss-Fresnel self-reciprocity) |
| rect(t/T) * e**(i*alpha*t**2) (linear FM pulse, alpha > 0) | e**(-i*w**2/(4*alpha)) * (sqrt(pi)/(2*sqrt(alpha))) * e**(i*pi/4) * (erf(e**(-i*pi/4)*sqrt(alpha)*(T/2 - w/(2*alpha))) + erf(e**(-i*pi/4)*sqrt(alpha)*(T/2 + w/(2*alpha)))) |
| Gaussian convolution N(mu1, s1**2) * N(mu2, s2**2) densities | N(mu1 + mu2, s1**2 + s2**2) density (product of Gaussian spectra) |
| H_n(t) * e**(-t**2) (physicists' Hermite) | sqrt(pi) * (-i*w)**n * e**(-w**2/4) |
| d**n/dt**n e**(-t**2/2) | sqrt(2*pi) * (i*w)**n * e**(-w**2/2) |
| (1 - t**2) * e**(-t**2/2) (Mexican hat, Ricker wavelet) | sqrt(2*pi) * w**2 * e**(-w**2/2) |
| e**(i*w0*t) * e**(-t**2/2) (Morlet wavelet, unnormalized) | sqrt(2*pi) * e**(-(w - w0)**2/2) |
| He_n(t) * e**(-t**2/2) (probabilists' Hermite, equals (-1)**n d**n/dt**n e**(-t**2/2)) | sqrt(2*pi) * (-i*w)**n * e**(-w**2/2) (not an eigenfunction of F for n >= 1) |
| d**n/dt**n e**(-a*t**2) | (i*w)**n * sqrt(pi/a) * e**(-w**2/(4*a)) |

Time-limited, polynomial-window and pulse pairs (convention A):

| expression f(t) | fourier transform F(w) |
|-----------------|------------------------|
| t * rect(t) (rect = 1 on \|t\| < 1/2) | i * (w*cos(w/2) - 2*sin(w/2)) / w**2 |
| cos(pi*t/T) * rect(t/T) (cosine pulse, \|t\| < T/2) | (2*T/pi) * cos(w*T/2) / (1 - (w*T/pi)**2) |
| sin(pi*t/T) on 0 < t < T (half-sine pulse) | pi*T * (1 + e**(-i*w*T)) / (pi**2 - w**2*T**2) |
| cos(pi*t/T)**2 * rect(t/T) (Hann pulse, \|t\| < T/2) | T * sin(w*T/2) / (w*T) / (1 - (w*T/(2*pi))**2) |
| (1 - t**2) on \|t\| < 1 (parabolic pulse) | 4*(sin(w) - w*cos(w)) / w**3 |
| (3/4)*(1 - t**2) on \|t\| < 1 (Epanechnikov kernel) | 3*(sin(w) - w*cos(w)) / w**3 |
| (1 - t**2)**(nu - 1/2) on \|t\| < 1 (nu > -1/2) | sqrt(pi) * Gamma(nu + 1/2) * (2/\|w\|)**nu * J_nu(\|w\|) |
| sqrt(1 - t**2) on \|t\| < 1 (Wigner semicircle) | pi * J_1(w) / w |
| 1 / sqrt(1 - t**2) on \|t\| < 1 (arcsine law) | pi * J_0(w) |
| U_n(t) * sqrt(1 - t**2) on \|t\| < 1 (Chebyshev 2nd kind) | pi * (n + 1) * (-i)**n * J_(n+1)(w) / w |
| C_n^(lam)(t) * (1 - t**2)**(lam - 1/2) on \|t\| < 1 (Gegenbauer, lam > 0) | pi * 2**(1 - lam) * Gamma(n + 2*lam) / (n! * Gamma(lam)) * (-i)**n * J_(n+lam)(w) / w**lam |
| trapezoid = rect_(T1) * rect_(T2) / T2 (T1 > T2, plateau height 1) | 4 * sin(w*T1/2) * sin(w*T2/2) / (w**2 * T2) |
| e**(-a*t) on 0 < t < T, 0 elsewhere | (1 - e**(-(a + i*w)*T)) / (a + i*w) |
| cardinal B-spline of order n, B_n = rect conv ... conv rect (n factors, unit width) | (sin(w/2) / (w/2))**n (support \|t\| < n/2) |
| rect(t/T) * (a0 + a1*cos(2*pi*t/T)) (generalized cosine window) | a0*R(w) + (a1/2)*(R(w - 2*pi/T) + R(w + 2*pi/T)), R(w) = T*sin(w*T/2)/(w*T/2) |
| t**n * rect(t) (n integer >= 0) | i**n * d**n/dw**n [2*sin(w/2)/w] |
| (1 - cos(a*t)) / t**2 (a > 0) | pi * max(a - \|w\|, 0) |
| (1 - cos(a*t)) / t (a > 0, P.V.) | -i*pi * sign(w) * rect(w/(2*a)) |
| delta(t - T) + delta(t + T) - 2*delta(t) (second difference) | 2*(cos(w*T) - 1) = -4*sin(w*T/2)**2 |

Trigonometric, modulated and oscillatory pairs (convention A):

| expression f(t) | fourier transform F(w) |
|-----------------|------------------------|
| cos(w0*t)**2 | pi*delta(w) + (pi/2) * (delta(w - 2*w0) + delta(w + 2*w0)) |
| sin(w0*t)**2 | pi*delta(w) - (pi/2) * (delta(w - 2*w0) + delta(w + 2*w0)) |
| cos(w0*t)**3 | (3*pi/4) * (delta(w - w0) + delta(w + w0)) + (pi/4) * (delta(w - 3*w0) + delta(w + 3*w0)) |
| cos(w1*t) * cos(w2*t) | (pi/2) * (delta(w - w1 - w2) + delta(w + w1 + w2) + delta(w - w1 + w2) + delta(w + w1 - w2)) |
| sin(w0*t + phi) | -i*pi * (e**(i*phi)*delta(w - w0) - e**(-i*phi)*delta(w + w0)) |
| cos(w0*t + phi) | pi * (e**(i*phi)*delta(w - w0) + e**(-i*phi)*delta(w + w0)) |
| \|sin(w0*t)\| (full-wave rectified, period pi/w0) | 4*delta(w) - 4 * sum_(k=1..inf) (delta(w - 2*k*w0) + delta(w + 2*k*w0)) / (4*k**2 - 1) |
| \|cos(w0*t)\| (full-wave rectified) | 4*delta(w) + 4 * sum_(k=1..inf) (-1)**(k+1) * (delta(w - 2*k*w0) + delta(w + 2*k*w0)) / (4*k**2 - 1) |
| rect(t/T) * cos(w0*t) | (T/2) * (sin((w - w0)*T/2)/((w - w0)*T/2) + sin((w + w0)*T/2)/((w + w0)*T/2)) |
| cos(a*t) / (t**2 + b**2) (a real, b > 0) | (pi/(2*b)) * (e**(-b*\|w - a\|) + e**(-b*\|w + a\|)) |
| sin(a*t) / (t**2 + b**2) (b > 0) | -i*pi/(2*b) * (e**(-b*\|w - a\|) - e**(-b*\|w + a\|)) |
| t * sin(a*t) / (t**2 + b**2) (b > 0) | -(pi/2) * (sign(w - a)*e**(-b*\|w - a\|) - sign(w + a)*e**(-b*\|w + a\|)) |
| sin(a*t) * cos(b*t) / t (a > 0) | (pi/2) * (rect((w - b)/(2*a)) + rect((w + b)/(2*a))) |
| sin(a*t) / (pi*t) (a > 0) | rect(w/(2*a)) (ideal low-pass impulse response) |
| sum_(k=-N..N) e**(i*k*t) = sin((N + 1/2)*t) / sin(t/2) (Dirichlet kernel) | 2*pi * sum_(k=-N..N) delta(w - k) |
| sin(N*t/2)**2 / (N*sin(t/2)**2) (Fejer kernel, N >= 1) | 2*pi * sum_(k=-(N-1)..N-1) (1 - \|k\|/N) * delta(w - k) |
| (1 - r**2) / (1 - 2*r*cos(t) + r**2) (Poisson kernel, 0 <= r < 1) | 2*pi * sum_(k=-inf..inf) r**\|k\| * delta(w - k) |
| cos(a*sin(t)) (a real) | 2*pi * (J_0(a)*delta(w) + sum_(k=1..inf) J_(2*k)(a) * (delta(w - 2*k) + delta(w + 2*k))) (Jacobi-Anger) |
| e**(i*a*cos(t)) (a real) | 2*pi * sum_(n=-inf..inf) i**n * J_n(a) * delta(w - n) (Jacobi-Anger plane-wave expansion) |
| e**(i*(a*t + b*sin(w_m*t))) (frequency/phase modulation, b real) | 2*pi * sum_(n=-inf..inf) J_n(b) * delta(w - a - n*w_m) (sideband n has amplitude J_n(b); Carson bandwidth ~ 2*(b + 1)*w_m) |

Window functions with spectral constants (periodic windows, N = 64, bins = 1/N cycles per sample; values computed numerically, 3 dB bandwidth and ENBW in DFT bins, sidelobe = highest sidelobe relative to the main lobe):

| window w[n], 0 <= n < N | coherent gain, ENBW, 3 dB bandwidth, highest sidelobe, notes |
|-------------------------|-----------------------------------------------------------------|
| **Standard cosine-sum windows** | |
| rectangular (boxcar): w = 1 | CG = 1; ENBW = 1.000; 3 dB BW = 0.886; highest sidelobe = -13.3 dB; sidelobe decay 6 dB/octave; spectrum Dirichlet kernel sin(N*w/2)/sin(w/2) |
| Hann (Hanning): 0.5 - 0.5*cos(2*pi*n/N) | CG = 0.5; ENBW = 1.500; 3 dB BW = 1.440; highest sidelobe = -31.5 dB; decay 18 dB/octave |
| Hamming (0.54, 0.46): 0.54 - 0.46*cos(2*pi*n/N) | CG = 0.54; ENBW = 1.363; 3 dB BW = 1.302; highest sidelobe = -42.5 dB; decay 6 dB/octave (discontinuous at the ends) |
| Hamming a0 = 25/46 = 0.5435 (zero placed at the first sidelobe peak) | highest sidelobe = -41.5 dB (computed, N = 64); coefficient 0.53836/0.46164 (equiripple optimum) gives highest sidelobe = -42.9 dB; the rounded 0.54/0.46 gives -42.5 dB |
| Blackman (0.42, 0.50, 0.08): 0.42 - 0.5*cos(2*pi*n/N) + 0.08*cos(4*pi*n/N) | CG = 0.42; ENBW = 1.727; 3 dB BW = 1.644; highest sidelobe = -58.1 dB; decay 18 dB/octave |
| exact Blackman (a0, a1, a2) = (7938, 9240, 1430)/18608 | CG = 0.4266; ENBW = 1.694; 3 dB BW = 1.609; highest sidelobe = -67.3 dB; first two sidelobes cancelled |
| Blackman-Harris 4-term (0.35875, 0.48829, 0.14128, 0.01168) | CG = 0.3588; ENBW = 2.004; 3 dB BW = 1.899; highest sidelobe = -92.0 dB |
| Nuttall 4-term (0.355768, 0.487396, 0.144232, 0.012604) | CG = 0.3558; ENBW = 2.021; 3 dB BW = 1.915; highest sidelobe = -93.3 dB; continuous first derivative |
| flat-top (5-term: 0.21557895, 0.41663158, 0.277263158, 0.083578947, 0.006947368) | CG = 0.2156; ENBW = 3.770; 3 dB BW = 3.724; highest sidelobe = -88.2 dB; amplitude error < 0.01 dB at all bin offsets (scalloping loss ~ 0); coefficient set normalized so that peak = 1 |
| general cosine-sum window sum_(k=0..K) (-1)**k * a_k * cos(2*pi*k*n/N) | spectrum sum of shifted Dirichlet kernels: W(w) = sum (-1)**k * (a_k/2) * (D(w - 2*pi*k/N) + D(w + 2*pi*k/N)); CG = a_0; ENBW = N * sum(w**2) / (sum w)**2 = (a_0**2 + (1/2)*sum_(k>=1) a_k**2) / a_0**2 |
| **Triangular, parabolic and sine windows** | |
| Bartlett (triangular): 1 - \|2*n/N - 1\| | CG = 0.5; ENBW = 1.334; 3 dB BW = 1.276; highest sidelobe = -26.5 dB; decay 12 dB/octave; spectrum = square of Dirichlet-type kernel (autoconvolution of rectangle of length N/2) |
| Welch (parabolic): 1 - ((n - N/2)/(N/2))**2 | CG = 0.667; ENBW = 1.201; 3 dB BW = 1.155; highest sidelobe = -21.3 dB |
| sine (cosine) window: sin(pi*n/N) | CG = 0.637 (2/pi); ENBW = 1.234; 3 dB BW = 1.189; highest sidelobe = -23.0 dB; decay 12 dB/octave |
| **Parametric windows** | |
| Kaiser, beta = 6: I_0(beta*sqrt(1 - (2*n/N - 1)**2)) / I_0(beta) | CG = 0.500; ENBW = 1.467; 3 dB BW = 1.402; highest sidelobe = -43.7 dB |
| Kaiser, beta = 8 | CG = 0.436; ENBW = 1.666; 3 dB BW = 1.585; highest sidelobe = -58.8 dB |
| Kaiser, beta = 10 | CG = 0.391; ENBW = 1.845; 3 dB BW = 1.752; highest sidelobe = -74.1 dB |
| Kaiser continuous window w(t) = I_0(beta*sqrt(1 - (2*t/T)**2))/I_0(beta), \|t\| < T/2 | W(w) = T * sinh(sqrt(beta**2 - (w*T/2)**2)) / (I_0(beta) * sqrt(beta**2 - (w*T/2)**2)); becomes sin(sqrt((w*T/2)**2 - beta**2)) / sqrt(...) form beyond the main lobe (\|w*T/2\| > beta) |
| Kaiser design (stopband attenuation A dB) | beta = 0.1102*(A - 8.7) for A > 50; beta = 0.5842*(A - 21)**0.4 + 0.07886*(A - 21) for 21 <= A <= 50; beta = 0 for A < 21 (empirical Kaiser formulas); filter order M ~ (A - 7.95)/(2.285*Delta_omega) (omega normalized to radians per sample) |
| Gaussian window exp(-(1/2)*((n - N/2)/(sigma*N/2))**2), sigma = 0.4 | CG = 0.495; ENBW = 1.446; 3 dB BW = 1.373; highest sidelobe ~ -43 dB (limited by truncation) |
| Gaussian window, sigma = 0.3 | CG = 0.376; ENBW = 1.884; 3 dB BW = 1.772; highest sidelobe ~ -64 dB (limited by truncation) |
| Gaussian window continuous: e**(-t**2/(2*s**2)) | FT sqrt(2*pi)*s*e**(-s**2*w**2/2); the only window family attaining the Heisenberg bound sigma_t*sigma_w = 1/2 (minimum time-frequency area) |
| Tukey (tapered cosine), alpha = 0.25 | CG = 0.875; ENBW = 1.102; 3 dB BW = 1.007; highest sidelobe = -13.6 dB; alpha = 0 rectangular, alpha = 1 Hann |
| Tukey, alpha = 0.5 | CG = 0.750; ENBW = 1.222; 3 dB BW = 1.150; highest sidelobe = -15.1 dB |
| Tukey definition (0 <= alpha <= 1) | w(x) = (1/2)*(1 + cos((2*pi/alpha)*(x - alpha/2))) for 0 <= x < alpha/2; 1 for alpha/2 <= x <= 1 - alpha/2; mirrored for x > 1 - alpha/2 (x = n/N) |
| Dolph-Chebyshev, sidelobe level R = 60 dB | CG = 0.473; ENBW = 1.537; 3 dB BW = 1.463; all sidelobes exactly -60 dB (equiripple, minimum main-lobe width for the given sidelobe level) |
| Dolph-Chebyshev, R = 80 dB | CG = 0.410; ENBW = 1.762; 3 dB BW = 1.672; all sidelobes exactly -80 dB |
| Dolph-Chebyshev definition (N points, R dB) | W[k] = T_(N-1)(x0*cos(pi*k/N)) / T_(N-1)(x0), x0 = cosh(arccosh(10**(R/20))/(N - 1)); w[n] = IDFT of W (real, symmetric); T_m is the Chebyshev polynomial of the first kind |
| Taylor window (nbar, SLL) | near-in sidelobes at the design level SLL, remaining sidelobes decaying; compromise between Dolph-Chebyshev and Hann for sampled apertures |
| Lanczos window sinc(2*n/N - 1) (normalized sinc) | highest sidelobe = -26.4 dB (computed, N = 64); used as the sigma-factor in Fourier series (Lanczos sigma approximation: coefficients multiplied by sinc(k/m)) |
| Poisson (exponential) window exp(-\|n - N/2\|/(N/2) * D/8.69) | tau = (N/2)/(D/8.69) decay, D = target dB decay at the edge; spectrum is Lorentzian-like, sidelobe decay 6 dB/octave |
| Hann-Poisson window = Hann * Poisson | sidelobes decay faster than either; used when the segment edge value must vanish smoothly |
| raised-cosine (Hann) continuous window rect(t/T) * cos(pi*t/T)**2 | W(w) = (T/2) * sin(w*T/2)/(w*T/2) / (1 - (w*T/(2*pi))**2); zeros at w = 2*pi*k/T, k = +-2, +-3, ...; sidelobes decay 1/w**3 |
| Bohman window (1 - \|x\|)*cos(pi*x) + sin(pi*\|x\|)/pi, \|x\| <= 1 | continuous with continuous first derivative; sidelobes decay 1/w**4 |
| Parzen (de la Vallee-Poussin) window | piecewise cubic B-spline of 4 factors (rectangle autoconvolved 4 times); spectrum sinc**4; sidelobes strictly positive and decay 24 dB/octave; highest sidelobe ~ -53 dB |
| window overlap-add condition | COLA (constant overlap-add), checked numerically for N = 64: periodic Hann is exactly COLA for hop R = N/2, N/4; periodic Hamming exactly for R = N/2, N/4; periodic Blackman exactly for R = N/4 but not for R = N/2 (ripple 0.32 on window scale 1); Bartlett for R = N/2; rectangular for R dividing N |
| scalloping loss (worst case, offset 0.5 bin) | rectangular 3.92 dB; Hann 1.42 dB; Hamming 1.78 dB; Blackman 1.10 dB; Blackman-Harris 4-term 0.83 dB; flat-top ~ 0.01 dB |
| window figures of merit | ENBW = N*sum(w**2)/(sum w)**2 bins; processing gain PG = 1/ENBW; coherent gain CG = sum(w)/N; lower ENBW means better noise resolution, lower sidelobes mean better dynamic range |
| equivalent-noise bandwidth in Hz | B_n = ENBW * f_s / N; noise power in a bin = sigma**2 * sum(w**2) (white noise sigma**2); a tone of amplitude A shows peak amplitude A*sum(w)/2 in the one-sided spectrum |


Bessel, Airy, Voigt and related special-function pairs (convention A):

| expression f(t) | fourier transform F(w) |
|-----------------|------------------------|
| J_nu(a*\|t\|) / \|t\|**nu (a > 0, nu > -1/2) | 2*sqrt(pi) * (a**2 - w**2)**(nu - 1/2) / ((2*a)**nu * Gamma(nu + 1/2)) for \|w\| < a, 0 for \|w\| > a |
| J_nu(a*\|t\|) / \|t\| (a > 0, nu > 0) | (2/nu) * cos(nu*asin(w/a)) for \|w\| < a; (2/nu) * cos(pi*nu/2) / (\|w\|/a + sqrt(w**2/a**2 - 1))**nu for \|w\| > a |
| J_1(a*t) / t (a > 0) | 2*sqrt(1 - w**2/a**2) * rect(w/(2*a)) |
| Y_0(a*\|t\|) (a > 0) | 0 for \|w\| < a; -2/sqrt(w**2 - a**2) for \|w\| > a |
| Ai(t) * e**(a*t) (a real) | e**((a - i*w)**3 / 3) |
| Ai(-t) | e**(-i*w**3/3) (reflection of the Ai spectrum) |
| Voigt profile = Gaussian(sigma) * Lorentzian(gamma) (convolution of unit-area pdfs) | e**(-sigma**2*w**2/2 - gamma*\|w\|) |
| Lorentzian L_gamma(t) = (gamma/pi)/(t**2 + gamma**2) | e**(-gamma*\|w\|) |
| Lorentzian convolution L_g1 * L_g2 | e**(-(g1 + g2)*\|w\|), i.e. L_(g1 + g2) (additivity of Cauchy laws) |
| pseudo-Voigt eta*L_gamma + (1 - eta)*N(0, sigma**2) | eta*e**(-gamma*\|w\|) + (1 - eta)*e**(-sigma**2*w**2/2) (linear mix, not an exact Voigt) |
| Dawson function D(t) = e**(-t**2) * integral(0..t) e**(s**2) ds | -(i*pi/2) * sign(w) * e**(-w**2/4) (from H[e**(-t**2)] = (2/sqrt(pi))*D(t)) |
| Hilbert transform of the Gaussian H[e**(-t**2)](t) | (2/sqrt(pi)) * D(t) with spectrum -i*sign(w)*sqrt(pi)*e**(-w**2/4) |

Distributions, delta calculus and generalized functions (convention A):

| expression | fourier transform / rule |
|------------|--------------------------|
| **Dirac delta calculus** | |
| delta(a*t) (a != 0) | 1/\|a\| |
| delta(t**2 - a**2) (a != 0) | cos(a*w)/\|a\| (equals (delta(t - a) + delta(t + a))/(2*\|a\|)) |
| delta(g(t)) with simple zeros t_k | sum_k delta(t - t_k)/\|g'(t_k)\|, spectrum sum_k e**(-i*w*t_k)/\|g'(t_k)\| |
| delta^(n)(t - t0) | (i*w)**n * e**(-i*w*t0) |
| f(t) * delta(t - a) | f(a) * delta(t - a) (f smooth) |
| f(t) * delta'(t) | f(0)*delta'(t) - f'(0)*delta(t) |
| t**n * delta^(m)(t) (n <= m) | (-1)**n * m!/(m - n)! * delta^(m - n)(t); zero if n > m |
| delta(t) * e**(i*a*t) | delta(t) (since e**(i*a*0) = 1), spectrum 1 |
| e**(i*a*t) (a real) | 2*pi*delta(w - a) |
| sum_(n=0..N-1) delta(t - n*T) (finite comb) | e**(-i*w*(N - 1)*T/2) * sin(N*w*T/2) / sin(w*T/2) |
| sum_(n=0..inf) delta(t - n*T) (one-sided comb) | pi * sum_k delta(w*T - 2*pi*k) + 1/2 - (i/2)*cot(w*T/2) (cot understood as P.V.) |
| sum_n (-1)**n * delta(t - n*T) (alternating comb) | (2*pi/T) * sum_k delta(w - (2*k + 1)*pi/T) |
| Dirac comb III(t) = sum_n delta(t - n) | 2*pi * sum_k delta(w - 2*pi*k) = 2*pi*III(w/(2*pi)); in convention B self-dual: III <-> III |
| III(t/T) = T * III_T(t) | comb of period 2*pi/T with weight 2*pi: 2*pi*T*sum_k delta(T*w - 2*pi*k) |
| f(t) * III_T(t) (ideal sampling) | (1/T) * sum_k F(w - 2*pi*k/T) (periodized spectrum, aliasing) |
| f * III_T (periodization of f) | (2*pi/T) * sum_k F(2*pi*k/T) * delta(w - 2*pi*k/T) |
| **Boundary values and finite parts** | |
| 1/(t - i*0) = P.V. 1/t + i*pi*delta(t) (Sokhotski-Plemelj) | 2*pi*i*H(-w) |
| 1/(t + i*0) = P.V. 1/t - i*pi*delta(t) | -2*pi*i*H(w) |
| (t + i*0)**lam (lam not a nonnegative integer) | 2*pi * e**(i*pi*lam/2) * w_+**(-lam - 1) / Gamma(-lam) with w_+ = w*H(w) |
| (t - i*0)**lam (lam not a nonnegative integer) | 2*pi * e**(-i*pi*lam/2) * w_-**(-lam - 1) / Gamma(-lam) with w_- = (-w)*H(-w) |
| t_+**lam = t**lam * H(t) (lam != -1, -2, ...) | Gamma(lam + 1) * (i*w + 0)**(-lam - 1) = Gamma(lam + 1) * \|w\|**(-lam - 1) * e**(-i*pi*(lam + 1)*sign(w)/2) |
| t_-**lam = (-t)**lam * H(-t) (lam != -1, -2, ...) | Gamma(lam + 1) * (-i*w + 0)**(-lam - 1) = Gamma(lam + 1) * \|w\|**(-lam - 1) * e**(i*pi*(lam + 1)*sign(w)/2) |
| t_+**n / n! (n integer >= 0) | (i*w + 0)**(-n - 1) |
| \|t\|**s (s not an even nonnegative integer, s != -1, -3, ...) | -2*sin(pi*s/2) * Gamma(s + 1) * \|w\|**(-s - 1) |
| sign(t) * \|t\|**s (s not an odd integer >= 1, s != -2, -4, ...) | -2*i*cos(pi*s/2) * Gamma(s + 1) * sign(w) * \|w\|**(-s - 1) |
| Pf 1/\|t\| (finite part) | -2*gamma_E - 2*ln\|w\| |
| Pf 1/t**2 (Hadamard finite part) | -pi*\|w\| |
| P.V. 1/t | -i*pi*sign(w) |
| Pf 1/t**3 | i*pi*w*\|w\|/2 |
| \|t\|**(-1/2) | sqrt(2*pi/\|w\|) (self-reciprocal under the unitary convention C) |
| \|t\|**(-s) (0 < s < 1) | 2*Gamma(1 - s) * sin(pi*s/2) * \|w\|**(s - 1) |
| **Homogeneity and tempered distributions** | |
| homogeneous distribution of degree lam in R**n | F is homogeneous of degree -n - lam; parity is preserved (even <-> even, odd <-> odd) |
| tempered distribution T (S' dual of S) | <F{T}, phi> = <T, F{phi}>; F: S' -> S' is a linear bijection, continuous in the weak-* topology |
| compactly supported distribution u in E' | F{u}(w) = <u, e**(-i*w*t)> is an entire function of w of exponential type with polynomial growth on R (Paley-Wiener-Schwartz) |
| u in S' and phi in S (convolution of a distribution with a Schwartz function) | F{u*phi} = F{phi} * F{u} (pointwise product with the Schwartz function F{phi}; u*phi is smooth and tempered) |
| x**k * u(x) | (i*d/dw)**k F{u}(w) |
| u**(k)(x) | (i*w)**k F{u}(w) |
| e**(t) , e**(t**2), e**(\|t\|) | not tempered distributions (exponential growth); no classical Fourier transform |
| polynomial * e**(i*a*t) | 2*pi * sum_k c_k * i**k * delta^(k)(w - a) (finite sum of derivatives of delta) |
| periodic distribution with Fourier coefficients c_k, period T | (2*pi) * sum_k c_k * delta(w - 2*pi*k/T) (c_k of polynomial growth) |
| Schwartz space S(R**n) | F: S -> S is a topological isomorphism with F**4 = (2*pi)**(2n) * I in convention A (I in convention B/C) |
| C_c-infinity(R**n) subset S(R**n) | F{phi} is real-analytic (entire) and not compactly supported unless phi = 0 |
| Gaussians and Hermite functions | belong to S; Hermite functions h_n are an orthogonal basis of L**2(R) and eigenfunctions of F |
| L**1 and L**2 relations | S subset L**1 intersect L**2; F on L**1 intersect L**2 extends to a unitary map on L**2 (Plancherel); on L**p (1 < p < 2) F maps into L**q, q = p/(p - 1) |
| Schwartz kernel / pseudodifferential symbol | (Op(a) f)(x) = (2*pi)**(-n) * integral e**(i*x.k) * a(x, k) * F{f}(k) dk; a = a(k) gives Fourier multipliers |


Multidimensional and radial Fourier transforms (convention A in R**n with F(k) = integral f(x) e**(-i*k.x) d**n x, r = \|x\|, kappa = \|k\|):

| expression f(x) | fourier transform F(k) |
|-----------------|------------------------|
| **Gaussians, exponentials and kernels** | |
| e**(-a*\|x\|**2) (a > 0) | (pi/a)**(n/2) * e**(-kappa**2/(4*a)) |
| e**(-pi*\|x\|**2) (convention B, xi in place of k/(2*pi)) | e**(-pi*\|xi\|**2) (self-dual in every dimension) |
| e**(-\|x\|**2/2) | (2*pi)**(n/2) * e**(-kappa**2/2) |
| e**(-x^T A x / 2), A symmetric positive-definite | (2*pi)**(n/2) / sqrt(det A) * e**(-k^T A**(-1) k / 2) |
| e**(-a*\|x\|) (a > 0) | 2**n * pi**((n-1)/2) * Gamma((n+1)/2) * a / (a**2 + kappa**2)**((n+1)/2) |
| e**(-\|x\|) in R**3 | 8*pi / (1 + kappa**2)**2 |
| e**(-\|x\|) in R**2 | 2*pi / (1 + kappa**2)**(3/2) |
| (1 + \|x\|**2)**(-(n+1)/2) (Cauchy/Poisson kernel profile) | pi**((n+1)/2) / Gamma((n+1)/2) * e**(-kappa) |
| (1 + \|x\|**2)**(-s) (s > 0) | 2*pi**(n/2)/Gamma(s) * (kappa/2)**(s - n/2) * K_(n/2 - s)(kappa) |
| \|x\|**(-(n - alpha)) (Riesz potential kernel, 0 < alpha < n) | pi**(n/2) * 2**alpha * Gamma(alpha/2) / Gamma((n - alpha)/2) * kappa**(-alpha) |
| \|x\|**(-alpha) (0 < alpha < n) | pi**(n/2) * 2**(n - alpha) * Gamma((n - alpha)/2) / Gamma(alpha/2) * kappa**(alpha - n) |
| 1/\|x\| in R**3 (Coulomb) | 4*pi / kappa**2 |
| 1/\|x\|**2 in R**3 | 2*pi**2 / kappa |
| 1/\|x\|**(n-2) in R**n (n >= 3, Newtonian kernel) | (n - 2) * omega_(n-1) / kappa**2, omega_(n-1) = 2*pi**(n/2)/Gamma(n/2) area of unit sphere |
| -(1/(2*pi)) * ln\|x\| in R**2 (fundamental solution of -Laplacian) | 1/kappa**2 (modulo delta terms at k = 0) |
| e**(-m*\|x\|) / (4*pi*\|x\|) in R**3 (Yukawa) | 1 / (kappa**2 + m**2) |
| K_0(m*\|x\|) / (2*pi) in R**2 | 1 / (kappa**2 + m**2) |
| e**(-m*\|x\|) / (2*m) in R**1 | 1 / (k**2 + m**2) |
| e**(i*m*\|x\|) / (4*pi*\|x\|) in R**3 (outgoing Helmholtz Green function) | 1 / (kappa**2 - m**2 - i*0) |
| i*H_0**(1)(m*\|x\|)/4 in R**2 (outgoing Helmholtz Green function) | 1 / (kappa**2 - m**2 - i*0) |
| Bessel kernel G_alpha: (1/Gamma(alpha/2)) * integral(0..inf) t**(alpha/2 - 1) e**(-t) (4*pi*t)**(-n/2) e**(-r**2/(4*t)) dt | (1 + kappa**2)**(-alpha/2) (Bessel potential, alpha > 0, positive kernel with integral 1) |
| heat kernel (4*pi*t)**(-n/2) * e**(-r**2/(4*t)) | e**(-t*kappa**2) |
| Schrodinger kernel (4*pi*i*t)**(-n/2) * e**(i*r**2/(4*t)) | e**(-i*t*kappa**2) (distributional, principal branch of the root) |
| **Indicators, shells and spherical functions** | |
| indicator of ball 1_(r < R) | (2*pi*R/kappa)**(n/2) * J_(n/2)(R*kappa) |
| 1_(r < R) in R**1, R**2, R**3 | 2*sin(R*k)/k ; 2*pi*R*J_1(R*kappa)/kappa ; 4*pi*(sin(R*kappa) - R*kappa*cos(R*kappa))/kappa**3 |
| surface measure delta(r - R) on sphere of radius R | (2*pi)**(n/2) * R**(n/2) * kappa**(1 - n/2) * J_(n/2 - 1)(R*kappa) |
| unit sphere measure sigma in R**3 | 4*pi * sin(kappa)/kappa |
| unit circle measure in R**2 | 2*pi * J_0(kappa) |
| radial function g(r) in R**n | F(kappa) = (2*pi)**(n/2) * kappa**(1 - n/2) * integral(0..inf) g(r) * J_(n/2 - 1)(kappa*r) * r**(n/2) dr (Hankel transform of order n/2 - 1) |
| radial g in R**3 | F(kappa) = (4*pi/kappa) * integral(0..inf) g(r) * sin(kappa*r) * r dr |
| radial g in R**2 | F(kappa) = 2*pi * integral(0..inf) g(r) * J_0(kappa*r) * r dr |
| Bochner-Hecke: f(x) = P_l(x) * g(r), P_l harmonic homogeneous polynomial of degree l | F(k) = (-i)**l * (2*pi)**(n/2) * P_l(k) * kappa**(-l - n/2 + 1) * integral(0..inf) g(r) * J_(l + n/2 - 1)(kappa*r) * r**(l + n/2) dr |
| P_l(x) * e**(-a*\|x\|**2) (harmonic homogeneous P_l of degree l) | (-i)**l * (pi/a)**(n/2) * (2*a)**(-l) * P_l(k) * e**(-kappa**2/(4*a)) |
| Funk-Hecke: f(x) = g(r)*Y_l(omega) with spherical harmonic Y_l | F(k) = (-i)**l * Y_l(k_hat) * (2*pi)**(n/2) * kappa**(-n/2 + 1) * integral g(r) * J_(l + n/2 - 1)(kappa*r) * r**(n/2) dr |
| plane-wave expansion in R**3 | e**(i*k.x) = 4*pi * sum_(l=0..inf) i**l * j_l(kappa*r) * sum_(m=-l..l) Y_lm(x_hat) * conj(Y_lm(k_hat)) |
| plane-wave expansion in R**2 (Jacobi-Anger) | e**(i*kappa*r*cos(theta)) = sum_(n=-inf..inf) i**n * J_n(kappa*r) * e**(i*n*theta) |
| **Product, separability and vector fields** | |
| f(x)*g(y) (separable in R**n x R**m) | F(k)*G(l) |
| f(R x), R in O(n) | F(R k) (rotation covariance; radial functions have radial transforms) |
| f(x/s), s > 0 | s**n * F(s*k) |
| x_j * f(x) | i * dF/dk_j |
| partial_j f | i * k_j * F |
| x^alpha * partial^beta f (multi-indices) | (i*d/dk)**alpha [ (i*k)**beta * F ] |
| P(D) u = f (constant-coefficient differential operator, symbol P(i*k)) | U(k) = F(k)/P(i*k) wherever P(i*k) != 0; fundamental solutions by regularization (Malgrange-Ehrenpreis) |
| Riesz transform R_j f | -i * k_j/kappa * F(k) |
| Riesz potential I_alpha f = (-Laplacian)**(-alpha/2) f | kappa**(-alpha) * F(k) = convolution with c_(n,alpha) * \|x\|**(alpha - n), c_(n,alpha) = Gamma((n - alpha)/2)/(pi**(n/2)*2**alpha*Gamma(alpha/2)) |
| fractional Laplacian (-Laplacian)**(s) f, 0 < s < 1 | kappa**(2*s) * F(k) = c_(n,s) * P.V. integral (f(x) - f(y))/\|x - y\|**(n + 2*s) dy |
| Helmholtz projection of a vector field | longitudinal part k (k.V_hat)/kappa**2, transverse part V_hat - k (k.V_hat)/kappa**2 |
| Fourier transform of a homogeneous harmonic polynomial P_l times r**(-n - l + alpha) | proportional to P_l(k) * kappa**(-alpha - l) (Hecke-Bochner identity for homogeneous kernels) |
| Radon transform central slice theorem | F_1(R_theta f)(w) = F_n f(w*theta) (1D transform of projection equals nD transform on the line through origin) |
| Fourier transform of a lattice sum sum_(m in Z**n) delta(x - m) | (2*pi)**n * sum_(m in Z**n) delta(k - 2*pi*m) (n-dimensional Poisson summation) |
| lattice L with dual lattice L* = {k : k.x in 2*pi*Z for x in L} | sum_(x in L) f(x) = (1/vol(R**n/L)) * sum_(k in L*) F(k) (Poisson summation for lattices; theta function identity) |

Sine, cosine and Hartley transforms, Mellin and Laplace relations, Hilbert transform and analytic signal:

| expression | transform / relation |
|------------|----------------------|
| **Cosine and sine transforms (F_c f(w) = integral(0..inf) f(t) cos(w t) dt, F_s f(w) = integral(0..inf) f(t) sin(w t) dt)** | |
| inversion of cosine and sine transforms | f(t) = (2/pi) * integral(0..inf) F_c(w) cos(w t) dw = (2/pi) * integral(0..inf) F_s(w) sin(w t) dw (f continuous, absolutely integrable; mean of one-sided limits at jumps) |
| relation to F | F{f_even}(w) = 2*F_c f(w); F{f_odd}(w) = -2*i*F_s f(w), where f_even/f_odd are the even/odd extensions of f from t > 0 |
| derivatives | F_c{f'}(w) = w*F_s{f}(w) - f(0); F_s{f'}(w) = -w*F_c{f}(w); F_c{f''}(w) = -w**2*F_c{f}(w) - f'(0); F_s{f''}(w) = -w**2*F_s{f}(w) + w*f(0) |
| e**(-a*t) (a > 0) | F_c = a/(a**2 + w**2); F_s = w/(a**2 + w**2) |
| 1/(t**2 + a**2) (a > 0) | F_c = (pi/(2*a)) * e**(-a*w) (w > 0) |
| t/(t**2 + a**2) (a > 0) | F_s = (pi/2) * e**(-a*w) (w > 0) |
| e**(-a*t**2) (a > 0) | F_c = (1/2)*sqrt(pi/a)*e**(-w**2/(4*a)) |
| t * e**(-a*t**2) (a > 0) | F_s = w*sqrt(pi)/(4*a**(3/2)) * e**(-w**2/(4*a)) |
| t**(s - 1) (0 < s < 1) | F_c = Gamma(s)*cos(pi*s/2)*w**(-s); F_s = Gamma(s)*sin(pi*s/2)*w**(-s) (w > 0) |
| 1/sqrt(t) | F_c = F_s = sqrt(pi/(2*w)) (w > 0) |
| sin(a*t)/t (a > 0) | F_c = pi/2 for w < a, pi/4 for w = a, 0 for w > a |
| e**(-a*t)/t | F_s = atan(w/a) (a > 0); F_c diverges |
| J_0(a*t) (a > 0) | F_c = 1/sqrt(a**2 - w**2) for 0 < w < a, 0 for w > a; F_s = 0 for 0 < w < a, 1/sqrt(w**2 - a**2) for w > a |
| e**(-a*t) * cos(b*t) (a > 0) | F_c = (1/2)*(a/(a**2 + (w - b)**2) + a/(a**2 + (w + b)**2)) |
| **Hartley transform (cas(x) = cos(x) + sin(x))** | |
| definition | H(w) = integral f(t) cas(w t) dt for real f; inverse f(t) = (1/(2*pi)) * integral H(w) cas(w t) dw (self-inverse up to the factor 2*pi) |
| relation to Fourier | H(w) = Re F(w) - Im F(w); F(w) = (H(w) + H(-w))/2 - i*(H(w) - H(-w))/2 for real f |
| convolution theorem | H{f*g}(w) = (1/2) * [H_f(w)*H_g(w) + H_f(-w)*H_g(w) + H_f(w)*H_g(-w) - H_f(-w)*H_g(-w)] |
| shift theorem | H{f(t - a)}(w) = H(w)*cos(w*a) + H(-w)*sin(w*a) |
| even and odd f | for even f: H(w) = 2*F_c{f}(w) (cosine transform of f restricted to t > 0); for odd f: H(w) = 2*F_s{f}(w) |
| discrete Hartley transform (DHT) | H[k] = sum_(n=0..N-1) x[n] * cas(2*pi*k*n/N); inverse x[n] = (1/N) * sum_k H[k] * cas(2*pi*k*n/N); X[k] = (H[k] + H[N-k])/2 - i*(H[k] - H[N-k])/2 |
| Gaussian pair | e**(-t**2/2) <-> sqrt(2*pi) * e**(-w**2/2) (real even: Hartley = Fourier) |
| **Discrete cosine and sine transforms** | |
| DCT-I | X[k] = (1/2)*(x[0] + (-1)**k * x[N-1]) + sum_(n=1..N-2) x[n] cos(pi*k*n/(N-1)), k = 0..N-1 (even extension about both end samples) |
| DCT-II (the standard "DCT") | X[k] = sum_(n=0..N-1) x[n] * cos(pi*k*(2*n + 1)/(2*N)); orthonormal version scales by sqrt(2/N) and X[0] by 1/sqrt(2) |
| DCT-III (inverse of DCT-II) | x[n] = (1/2)*X[0] + sum_(k=1..N-1) X[k] * cos(pi*k*(2*n + 1)/(2*N)), inverse pair scaled by 2/N |
| DCT-IV | X[k] = sum_(n=0..N-1) x[n] * cos(pi*(2*k + 1)*(2*n + 1)/(4*N)) (self-inverse up to 2/N; basis of the MDCT) |
| DCT-II through the DFT | X[k] = (1/2)*e**(-i*pi*k/(2*N)) * DFT_(2N){y}[k], with y[n] = x[n] for n < N and y[2*N - 1 - n] = x[n] (even-symmetric extension, half-sample shifted) |
| DST-II | X[k] = sum_(n=0..N-1) x[n] * sin(pi*(k + 1)*(2*n + 1)/(2*N)), k = 0..N-1 |
| MDCT (modified DCT, TDAC) | X[k] = sum_(n=0..2N-1) x[n] * cos((pi/N)*(n + 1/2 + N/2)*(k + 1/2)), k = 0..N-1; time-domain aliasing cancels in overlap-add with Princen-Bradley windows w[n]**2 + w[n+N]**2 = 1 |
| DCT energy compaction (Markov-1 source) | DCT-II approaches the Karhunen-Loeve transform for first-order Markov signals with correlation rho -> 1 |
| 2D DCT (JPEG 8 x 8 block) | X[u,v] = (1/4)*C(u)*C(v) * sum_(x,y) f[x,y] cos((2*x+1)*u*pi/16) cos((2*y+1)*v*pi/16), C(0) = 1/sqrt(2), else 1 |
| **Mellin and Laplace relations** | |
| Mellin transform | M[f](s) = integral(0..inf) x**(s-1) f(x) dx = F{f(e**u)}(w = i*s) = integral f(e**u) e**(s*u) du |
| Mellin on a vertical line | M[f](c + i*w) = F{e**(c*u) f(e**u)}(-w) (Fourier transform in the logarithmic variable) |
| Mellin inversion | f(x) = (1/(2*pi*i)) * integral(c - i*inf .. c + i*inf) x**(-s) M[f](s) ds |
| Mellin of cos and sin | M[cos](s) = Gamma(s)*cos(pi*s/2) (0 < Re s < 1); M[sin](s) = Gamma(s)*sin(pi*s/2) (-1 < Re s < 1) |
| Mellin of cosine transform | M[F_c f](s) = Gamma(s)*cos(pi*s/2) * M[f](1 - s) |
| Mellin of e**(-x), e**(-x**2), 1/(1 + x) | Gamma(s) (Re s > 0); Gamma(s/2)/2 (Re s > 0); pi/sin(pi*s) (0 < Re s < 1) |
| Mellin convolution | (f conv g)(x) = integral(0..inf) f(x/y) g(y) dy/y -> M[f](s) * M[g](s); Mellin product: M[f(x)*g(x)](s) = (1/(2*pi*i)) * integral M[f](z) M[g](s - z) dz |
| two-sided Laplace and Fourier | F(w) = L_II{f}(s = i*w) with L_II{f}(s) = integral f(t) e**(-s*t) dt, whenever the abscissa strip contains the imaginary axis |
| one-sided Laplace and Fourier (causal f) | F(w) = L{f}(s = i*w) when f(t) = 0 for t < 0, f in L**1; poles of F in the open lower half-plane Im w < 0 (stable systems) |
| analytic continuation | F(w) analytic for Im w < 0 iff f causal (Paley-Wiener); F(w) analytic for Im w > 0 iff f anticausal |
| Fourier transform of an exponentially growing causal signal | e**(b*t)*H(t) (b > 0) has no Fourier transform; use the Laplace transform for Re s > b |
| **Hilbert transform and analytic signal** | |
| definition | H[f](t) = (1/pi) * P.V. integral f(tau)/(t - tau) dtau = (f * 1/(pi*t))(t); symbol -i*sign(w) |
| inverse | H**(-1) = -H on L**2: H[H[f]] = -f; inverse formula f(t) = -(1/pi) * P.V. integral H[f](tau)/(t - tau) dtau |
| cos(a*t) (a > 0) | sin(a*t) |
| sin(a*t) (a > 0) | -cos(a*t) |
| e**(i*a*t) (a > 0) | -i*e**(i*a*t) (analytic signal component keeps phase shift -pi/2) |
| 1/(1 + t**2) | t/(1 + t**2) |
| delta(t) | 1/(pi*t) |
| rect(t) (= 1 for \|t\| < 1/2) | (1/pi) * ln\|(t + 1/2)/(t - 1/2)\| |
| sin(a*t)/t (a > 0) | (1 - cos(a*t))/t |
| e**(-t**2) | (2/sqrt(pi)) * D(t), D Dawson function |
| sign(t) (defined modulo an additive constant) | (2/pi) * ln\|t\| + const (from spectrum -i*sign(w)*2/(i*w) = -2/\|w\| and F{ln\|t\|} ~ -pi/\|w\|) |
| algebra | H commutes with translations and positive dilations; H[f(-t)](t) = -H[f](-t); H is an isometry of L**2 with adjoint H* = -H (skew-adjoint); annihilates constants |
| derivative commutation | H[f'] = (H[f])' |
| Hilbert transform on the circle (conjugate function) | f ~ sum c_k e**(i*k*t) -> f_tilde ~ sum (-i*sign(k)) * c_k * e**(i*k*t) (conjugate series) |
| M. Riesz theorem | H bounded on L**p(R) for 1 < p < inf, with norm cot(pi/(2*max(p, p'))) (Pichorides); unbounded on L**1 and L**inf |
| Kolmogorov weak type | H: L**1 -> weak-L**1, \|{ \|H f\| > lambda }\| <= C * \|\|f\|\|_1 / lambda |
| analytic signal | z(t) = f(t) + i*H[f](t); spectrum Z(w) = 2*F(w)*H(w) (one-sided); z(t) = (1/pi) * integral(0..inf) F(w) e**(i*w*t) dw for real f |
| envelope, instantaneous phase and frequency | A(t) = \|z(t)\|, phi(t) = arg z(t), omega_i(t) = phi'(t) = (f*H[f]' - f'*H[f])/(f**2 + H[f]**2) |
| Bedrosian theorem | H[f(t)*g(t)] = f(t)*H[g](t) if F is supported in \|w\| <= a and G in \|w\| > a (low-pass factor times high-pass factor) |
| Kramers-Kronig relations (causal f, F analytic in Im w < 0) | Re F(w) = (1/pi) * P.V. integral Im F(u)/(w - u) du; Im F(w) = -(1/pi) * P.V. integral Re F(u)/(w - u) du |
| Hilbert transform of band-limited signals and the Bedrosian product | single-sideband modulation: s(t) = m(t)*cos(w_c*t) - H[m](t)*sin(w_c*t) has spectrum only for w > w_c when M is band-limited to \|w\| < w_c |


Characteristic functions phi_X(w) = E[e**(i*w*X)] = F{f_X}(-w) of standard distributions (phi_X(w) uses e**(+i*w*x), the forward transform F{f_X}(w) is phi_X(-w)):

| distribution | characteristic function phi(w) |
|--------------|--------------------------------|
| **Discrete laws** | |
| degenerate at c | e**(i*w*c) |
| Bernoulli(p) | 1 - p + p*e**(i*w) |
| Rademacher (+1 or -1 with probability 1/2) | cos(w) |
| Binomial(n, p) | (1 - p + p*e**(i*w))**n |
| Poisson(lambda) | e**(lambda*(e**(i*w) - 1)) |
| Geometric(p), support {1, 2, ...} (trials until first success) | p*e**(i*w) / (1 - (1 - p)*e**(i*w)) |
| Geometric(p), support {0, 1, ...} (failures before first success) | p / (1 - (1 - p)*e**(i*w)) |
| Negative binomial NB(r, p), failures before r-th success | (p / (1 - (1 - p)*e**(i*w)))**r |
| discrete uniform on {a, a+1, ..., b} | (e**(i*a*w) - e**(i*(b + 1)*w)) / ((b - a + 1) * (1 - e**(i*w))) |
| logarithmic series (0 < p < 1) | ln(1 - p*e**(i*w)) / ln(1 - p) |
| Skellam(mu1, mu2) (difference of independent Poissons) | e**(-(mu1 + mu2) + mu1*e**(i*w) + mu2*e**(-i*w)) |
| compound Poisson sum_(j=1..N) Y_j, N ~ Poisson(lambda) | e**(lambda*(phi_Y(w) - 1)) |
| **Continuous laws on the line** | |
| Uniform(a, b) | (e**(i*w*b) - e**(i*w*a)) / (i*w*(b - a)) |
| Uniform(-a, a) | sin(a*w) / (a*w) |
| Normal N(mu, sigma**2) | e**(i*mu*w - sigma**2*w**2/2) |
| Exponential(rate lambda) | lambda / (lambda - i*w) |
| Gamma(shape k, scale theta) | (1 - i*theta*w)**(-k) |
| Erlang(k, rate lambda) | (1 - i*w/lambda)**(-k) |
| Chi-squared(k) | (1 - 2*i*w)**(-k/2) |
| Noncentral chi-squared(k, lambda) | exp(i*w*lambda/(1 - 2*i*w)) / (1 - 2*i*w)**(k/2) |
| Laplace(mu, b) | e**(i*mu*w) / (1 + b**2*w**2) |
| Cauchy(x0, gamma) | e**(i*x0*w - gamma*\|w\|) |
| symmetric triangular on [-a, a] (width 2a, peak at 0) | (sin(a*w/2) / (a*w/2))**2 |
| triangular(a, b, c) (min a, mode c, max b) | -2*((b - c)*e**(i*a*w) - (b - a)*e**(i*c*w) + (c - a)*e**(i*b*w)) / ((b - a)*(c - a)*(b - c)*w**2) |
| Logistic(mu, s) | e**(i*mu*w) * pi*s*w / sinh(pi*s*w) |
| hyperbolic secant distribution f(x) = (1/2)*sech(pi*x/2) | sech(w) |
| Gumbel (maximum type, location mu, scale beta) | Gamma(1 - i*beta*w) * e**(i*mu*w) |
| Rayleigh(sigma) | 1 - sigma*w*e**(-sigma**2*w**2/2) * sqrt(pi/2) * (erfi(sigma*w/sqrt(2)) - i) |
| Wigner semicircle on [-R, R] | 2*J_1(R*w) / (R*w) |
| arcsine distribution on [-1, 1] | J_0(w) |
| Student t(nu) | K_(nu/2)(sqrt(nu)*\|w\|) * (sqrt(nu)*\|w\|)**(nu/2) / (Gamma(nu/2) * 2**(nu/2 - 1)) (nu = 1 gives e**(-\|w\|)) |
| Beta(alpha, beta) on [0, 1] | 1F1(alpha; alpha + beta; i*w) |
| Inverse Gaussian(mu, lambda) | exp((lambda/mu)*(1 - sqrt(1 - 2*i*mu**2*w/lambda))) |
| Pareto(x_m, alpha) | alpha * (-i*x_m*w)**alpha * Gamma(-alpha, -i*x_m*w) (incomplete Gamma function) |
| Weibull, lognormal | no elementary closed form (series / Mellin-Barnes); the lognormal law is moment-indeterminate |
| von Mises(mu, kappa) on the circle (integer frequency n) | E[e**(i*n*theta)] = e**(i*n*mu) * I_n(kappa) / I_0(kappa) |
| wrapped normal on the circle | E[e**(i*n*theta)] = e**(i*n*mu - n**2*sigma**2/2) |
| sum of N independent Cauchy(0, gamma) divided by N | Cauchy(0, gamma) again (stable, alpha = 1) |
| stable law S(alpha, beta, c, delta) (alpha != 1) | exp(i*delta*w - \|c*w\|**alpha * (1 - i*beta*sign(w)*tan(pi*alpha/2))) |
| stable law S(1, beta, c, delta) | exp(i*delta*w - \|c*w\| * (1 + i*beta*(2/pi)*sign(w)*ln\|w\|)) |
| variance-gamma(mu, sigma, nu, theta) | e**(i*mu*w) * (1 - i*theta*nu*w + sigma**2*nu*w**2/2)**(-1/nu) |
| normal inverse Gaussian | e**(i*mu*w) * exp(delta*(sqrt(alpha**2 - beta**2) - sqrt(alpha**2 - (beta + i*w)**2))) |
| **Multivariate and general rules** | |
| multivariate normal N(mu, Sigma) | exp(i*mu.w - (1/2)*w^T*Sigma*w) |
| multivariate Student, elliptical laws | exp(i*mu.w) * psi(w^T*Sigma*w) (characteristic generator psi) |
| independent sum X + Y | phi_(X+Y)(w) = phi_X(w)*phi_Y(w); mixtures: phi = sum p_j*phi_j |
| affine map a*X + b | e**(i*b*w) * phi_X(a*w) |
| moments | E[X**n] = (-i)**n * phi**(n)(0) when the moment exists; E[X**n] finite for even n iff phi has a derivative of order n at 0 |
| cumulants | ln phi(w) = sum_(n>=1) kappa_n * (i*w)**n / n! (valid near 0 when moments exist) |
| basic properties | phi(0) = 1; \|phi(w)\| <= 1; phi(-w) = conj(phi(w)); phi uniformly continuous; phi real iff X symmetric |
| lattice distribution | \|phi(w0)\| = 1 for some w0 != 0 iff X is supported on a lattice a + (2*pi/\|w0\|)*Z |
| inversion (density) | if integral \|phi\| dw < inf then X has a continuous density f(x) = (1/(2*pi)) * integral e**(-i*w*x) phi(w) dw |
| Levy inversion (distribution function) | F(b) - F(a) = lim_(T->inf) (1/(2*pi)) * integral(-T..T) (e**(-i*w*a) - e**(-i*w*b)) / (i*w) * phi(w) dw at continuity points a < b |
| Gil-Pelaez inversion | F(x) = 1/2 - (1/pi) * integral(0..inf) Im(e**(-i*w*x) * phi(w)) / w dw at continuity points |
| atoms | P(X = x) = lim_(T->inf) (1/(2*T)) * integral(-T..T) e**(-i*w*x) phi(w) dw |
| Wiener theorem on atoms | sum_x P(X = x)**2 = lim (1/(2*T)) * integral(-T..T) \|phi(w)\|**2 dw |
| Cramer-Wold device | X_n -> X in distribution in R**d iff a.X_n -> a.X for all a in R**d (characteristic functions in directions) |
| Levy continuity theorem | phi_n -> phi pointwise with phi continuous at 0 implies X_n -> X in law |
| central limit theorem (iid, mean 0, variance sigma**2) | phi_(S_n/(sigma*sqrt(n)))(w) = phi(w/(sigma*sqrt(n)))**n -> e**(-w**2/2) |
| Berry-Esseen bound | sup_x \|F_n(x) - Phi(x)\| <= C*E\|X\|**3 / (sigma**3*sqrt(n)), with C < 0.4748 |
| Esseen smoothing inequality | sup_x \|F(x) - G(x)\| <= (1/pi)*integral(-T..T) \|phi_F - phi_G\|/\|w\| dw + 24*sup\|G'\|/(pi*T) |
| Bochner characterization | phi is a characteristic function iff continuous, phi(0) = 1, positive-definite: sum_(j,k) c_j*conj(c_k)*phi(w_j - w_k) >= 0 |
| Polya sufficient condition | phi(0) = 1, even, convex on (0, inf), decreasing, phi -> 0 at inf, then phi is a characteristic function |
| non-characteristic example | e**(-\|w\|**alpha) is a characteristic function iff 0 < alpha <= 2 |
| Marcinkiewicz theorem | exp(P(w)) with polynomial P is a characteristic function only if deg P <= 2 (Gaussian) |
| Cramer decomposition | if X + Y is Gaussian with X, Y independent then both X and Y are Gaussian |
| Levy-Khintchine formula | infinitely divisible law iff phi(w) = exp(i*gamma*w - sigma**2*w**2/2 + integral_(R minus 0) (e**(i*w*x) - 1 - i*w*x*1_(\|x\| < 1)) nu(dx)), with nu a Levy measure integral min(1, x**2) nu(dx) < inf, sigma >= 0 |
| Levy-Khintchine, Kolmogorov form (finite variance) | ln phi(w) = i*gamma*w + integral (e**(i*w*x) - 1 - i*w*x)/x**2 dK(x), K a finite measure (K({0}) gives the Gaussian part) |
| Levy-Khintchine, Levy process | E[e**(i*w*X_t)] = e**(t*psi(w)) with the same exponent psi; psi(w) = i*gamma*w - sigma**2*w**2/2 + integral (e**(i*w*x) - 1 - i*w*x*1_(\|x\| < 1)) nu(dx) |
| Levy measure of the Gamma(alpha, beta) law | nu(dx) = alpha * x**(-1) * e**(-beta*x) dx on x > 0 (so phi = (1 - i*w/beta)**(-alpha)) |
| Levy measure of the Cauchy(0, gamma) law | nu(dx) = (gamma/pi) * dx/x**2, sigma = 0 |
| Levy measure of alpha-stable laws | nu(dx) = (c_+ * 1_(x > 0) + c_- * 1_(x < 0)) * \|x\|**(-1 - alpha) dx, 0 < alpha < 2 |
| Levy measure of the Poisson(lambda) law | nu = lambda * delta_1 with gamma = 0 (the jump at 1 lies outside the truncation \|x\| < 1, so no compensator) |
| Levy measure of the Laplace(0, b) law (symmetric variance gamma) | nu(dx) = e**(-\|x\|/b) / \|x\| dx |
| self-decomposable laws | phi(w) = phi(c*w) * phi_c(w) for every 0 < c < 1 with phi_c a characteristic function (Levy measure has density k(x)/\|x\| with k monotone on each half-line) |
| Gaussian processes and white noise | white noise W has covariance functional E[<W, f> <W, g>] = <f, g>, Fourier phi(f) = e**(-\|\|f\|\|_2**2/2) |

Fourier series on the circle and torus (period 2*pi unless stated; c_k = (1/(2*pi)) integral(-pi..pi) f(t) e**(-i*k*t) dt, f ~ sum_k c_k e**(i*k*t)):

| expression | series / coefficients / result |
|------------|-------------------------------|
| **Coefficient forms and identities** | |
| real form | f ~ a_0/2 + sum_(k>=1) (a_k cos(k t) + b_k sin(k t)), a_k = (1/pi) integral f cos(k t) dt, b_k = (1/pi) integral f sin(k t) dt; a_k = c_k + c_(-k), b_k = i*(c_k - c_(-k)) |
| general period T | f ~ sum c_k e**(2*pi*i*k*t/T), c_k = (1/T) integral over a period of f(t) e**(-2*pi*i*k*t/T) dt; spectrum lines at w_k = 2*pi*k/T |
| relation to the Fourier transform | c_k = (1/T) * F_T(2*pi*k/T) where F_T is the FT of one period (truncated to [0, T)); periodic f has FT 2*pi*sum_k c_k delta(w - 2*pi*k/T) |
| Parseval (series) | (1/(2*pi)) integral(-pi..pi) \|f\|**2 dt = sum_k \|c_k\|**2 = \|a_0\|**2/4 + (1/2) sum_(k>=1) (a_k**2 + b_k**2) |
| Bessel inequality | sum_k \|c_k\|**2 <= (1/(2*pi)) integral \|f\|**2, equality for all f in L**2 (completeness of the trigonometric system) |
| Riesz-Fischer theorem | for every square-summable sequence (c_k) there is f in L**2 with those Fourier coefficients |
| convolution (circle) | (f * g)(t) = (1/(2*pi)) integral f(s) g(t - s) ds has coefficients c_k(f) * c_k(g); product f*g has coefficients (c(f) conv c(g))_k |
| differentiation | f' ~ sum i*k*c_k e**(i*k*t) for f absolutely continuous periodic with f' in L**2; coefficients of f'' are -k**2*c_k |
| integration | if c_0 = 0 then F(t) = integral(0..t) f ~ C + sum_(k != 0) (c_k/(i*k)) e**(i*k*t), and the series converges uniformly |
| translation and modulation | f(t - a) -> e**(-i*k*a)*c_k; e**(i*m*t)*f(t) -> c_(k - m) |
| symmetry | f real -> c_(-k) = conj(c_k); f even -> sine terms vanish (b_k = 0), f odd -> cosine terms vanish (a_k = 0) |
| half-wave symmetry f(t + pi) = -f(t) | only odd harmonics appear (c_k = 0 for even k) |
| quarter-wave symmetry (f odd and f(pi - t) = f(t)) | f ~ sum_(k odd) b_k sin(k t) with b_k = (4/pi) integral(0..pi/2) f(t) sin(k t) dt; even harmonics vanish |
| **Coefficient decay and regularity** | |
| f in L**1 | c_k -> 0 as \|k\| -> inf (Riemann-Lebesgue lemma on the circle) |
| f of bounded variation | c_k = O(1/\|k\|) |
| f in C**m with f**(m) in L**1 (periodic) | c_k = o(\|k\|**(-m)) |
| f absolutely continuous, f' in L**2 | sum \|c_k\| <= \|c_0\| + sqrt(sum 1/k**2)*\|\|f'\|\|_2 < inf, so the series converges absolutely and uniformly (Bernstein theorem) |
| f Holder continuous of order a > 1/2 | sum \|c_k\| < inf (Bernstein); Wiener algebra A(T) membership |
| f analytic in the strip \|Im t\| < a | \|c_k\| <= C*e**(-a*\|k\|); conversely exponential decay gives analyticity in a strip |
| Sobolev regularity | f in H**s(T) iff sum (1 + k**2)**s * \|c_k\|**2 < inf; f in H**s with s > 1/2 is continuous |
| **Standard series (period 2*pi)** | |
| square wave sign(sin t) | (4/pi) * sum_(k=1,3,5,...) sin(k t)/k |
| sawtooth f(t) = t on (-pi, pi) | 2 * sum_(k>=1) (-1)**(k+1) * sin(k t)/k |
| sawtooth f(t) = (pi - t)/2 on (0, 2*pi) | sum_(k>=1) sin(k t)/k |
| triangle wave f(t) = \|t\| on [-pi, pi] | pi/2 - (4/pi) * sum_(k=1,3,5,...) cos(k t)/k**2 |
| parabola f(t) = t**2 on [-pi, pi] | pi**2/3 + 4 * sum_(k>=1) (-1)**k * cos(k t)/k**2 |
| t**3 - pi**2*t on [-pi, pi] | 12 * sum_(k>=1) (-1)**k * sin(k t)/k**3 |
| full-wave rectified \|sin t\| | 2/pi - (4/pi) * sum_(k>=1) cos(2*k*t)/(4*k**2 - 1) |
| full-wave rectified \|cos t\| | 2/pi + (4/pi) * sum_(k>=1) (-1)**(k+1) * cos(2*k*t)/(4*k**2 - 1) |
| half-wave rectified max(sin t, 0) | 1/pi + (1/2)*sin t - (2/pi) * sum_(k>=1) cos(2*k*t)/(4*k**2 - 1) |
| e**(a*t) on (-pi, pi) (a real) | c_k = sinh(a*pi) * (-1)**k / (pi*(a - i*k)); e**(a*t) = (sinh(a*pi)/pi) * sum_k (-1)**k * e**(i*k*t)/(a - i*k) |
| cosh(a*t) on [-pi, pi] (a != 0) | sinh(a*pi)/(a*pi) + (2*a*sinh(a*pi)/pi) * sum_(k>=1) (-1)**k * cos(k t)/(a**2 + k**2) |
| sinh(a*t) on (-pi, pi) | (2*sinh(a*pi)/pi) * sum_(k>=1) (-1)**(k+1) * k*sin(k t)/(a**2 + k**2) |
| cos(a*t) on [-pi, pi] (a not an integer) | sin(a*pi)/(a*pi) + (2*a*sin(a*pi)/pi) * sum_(k>=1) (-1)**k * cos(k t)/(a**2 - k**2) |
| pulse train: 1 for \|t\| < tau/2 in period T | c_k = (tau/T) * sin(pi*k*tau/T)/(pi*k*tau/T) |
| Dirac comb of period 2*pi | (1/(2*pi)) * sum_k e**(i*k*t) (c_k = 1/(2*pi)) |
| Poisson kernel P_r(t) = (1 - r**2)/(1 - 2*r*cos t + r**2) | sum_k r**\|k\| * e**(i*k*t) (0 <= r < 1) |
| Dirichlet kernel D_N(t) = sin((N + 1/2) t)/sin(t/2) | sum_(k=-N..N) e**(i*k*t) |
| Fejer kernel F_N(t) = (1/N) * (sin(N*t/2)/sin(t/2))**2 | sum_(k=-(N-1)..N-1) (1 - \|k\|/N) * e**(i*k*t) (non-negative, mean 1) |
| conjugate Dirichlet kernel | (cos(t/2) - cos((N + 1/2) t)) / (2*sin(t/2)) = sum_(k=1..N) sin(k t) |
| cot(t/2)/2 conjugate Poisson kernel | (1/2)*cot(t/2) = sum_(k>=1) sin(k t) (Abel sense); Q_r(t) = 2*r*sin(t)/(1 - 2*r*cos t + r**2) = 2*sum_(k>=1) r**k * sin(k t) |
| Weierstrass (Gauss) kernel / heat kernel on circle | sum_k e**(-k**2*s) * e**(i*k*t) = theta function; solves u_s = u_tt, u(0) = delta |
| ln\|2*sin(t/2)\| | -sum_(k>=1) cos(k t)/k |
| -ln(1 - r*e**(i*t)) | sum_(k>=1) r**k * e**(i*k*t)/k (\|r\| <= 1, r*e**(i*t) != 1) |
| **Series values and sums from Fourier series** | |
| t**2 at t = pi (Basel problem) | sum_(k>=1) 1/k**2 = pi**2/6 |
| sawtooth at t = pi/2 (Leibniz) | 1 - 1/3 + 1/5 - ... = pi/4 |
| triangle at t = 0 | sum_(k odd) 1/k**2 = pi**2/8 |
| t**2 at t = 0 | sum_(k>=1) (-1)**(k+1)/k**2 = pi**2/12 |
| Parseval for t**2 | sum_(k>=1) 1/k**4 = pi**4/90 |
| Parseval for the triangle wave | sum_(k odd) 1/k**4 = pi**4/96 |
| Parseval for the sawtooth t | sum_(k>=1) 1/k**2 = pi**2/6 (second derivation) |
| cosh(a*t) at t = pi | sum_(k>=1) 1/(a**2 + k**2) = (pi*a*coth(pi*a) - 1)/(2*a**2) |
| cos(a*t) at t = pi | pi*cot(pi*a) = 1/a + sum_(k>=1) 2*a/(a**2 - k**2) (partial fractions of the cotangent) |
| parabola t**3 - pi**2*t at t = pi/2 | sum_(k>=0) (-1)**k/(2*k + 1)**3 = pi**3/32 |
| **Convergence theory** | |
| Dirichlet-Jordan theorem | f of bounded variation near t -> S_N f(t) -> (f(t+) + f(t-))/2; uniform on closed intervals of continuity |
| Dini test | integral(0..delta) \|f(t + u) + f(t - u) - 2*s\|/u du < inf -> S_N f(t) -> s |
| Lipschitz / Holder test | f Holder continuous at t of any order > 0 -> S_N f(t) -> f(t) |
| du Bois-Reymond | there are continuous functions whose Fourier series diverge at a point (Lebesgue constants unbounded) |
| Lebesgue constants | L_N = (1/(2*pi)) integral \|D_N\| = (4/pi**2) * ln N + O(1); \|\|S_N f\|\|_inf <= L_N \|\|f\|\|_inf is sharp |
| Kolmogorov example | there is f in L**1(T) whose Fourier series diverges almost everywhere (indeed everywhere, Kolmogorov 1926) |
| Carleson-Hunt theorem | f in L**p(T), 1 < p <= inf (in particular L**2) -> S_N f(t) -> f(t) almost everywhere; maximal inequality \|\|sup_N \|S_N f\|\|\|_p <= C_p \|\|f\|\|_p |
| Riesz theorem (L**p convergence) | f in L**p(T), 1 < p < inf -> \|\|S_N f - f\|\|_p -> 0; fails for p = 1 and p = inf |
| Fejer theorem | f continuous -> sigma_N f = F_N * f -> f uniformly (Cesaro (C,1) means: sigma_N f = (1/N) sum_(n<N) S_n f); at a jump sigma_N f(t) -> (f(t+) + f(t-))/2 |
| Cesaro (C,1) mean in coefficients | sigma_N f = sum_(\|k\| < N) (1 - \|k\|/N) c_k e**(i*k*t); non-negative kernel, no Gibbs overshoot |
| Abel-Poisson summation | A_r f(t) = sum r**\|k\| c_k e**(i*k*t) = P_r * f -> f at every Lebesgue point as r -> 1-; harmonic extension to the unit disc |
| Riesz means (order delta) | R_N**delta f = sum_(\|k\| < N) (1 - \|k\|/N)**delta c_k e**(i*k*t); positive kernel for delta >= 1 |
| de la Vallee-Poussin means | V_N f = 2*sigma_(2N) f - sigma_N f: trigonometric polynomial of degree 2N - 1 reproducing polynomials of degree <= N, uniformly bounded (norm <= 3) |
| Gibbs phenomenon | at a jump of size J the partial sums S_N overshoot by J*(Si(pi)/pi - 1/2) = 0.0895*J (about 9 percent of the jump) on each side, not decreasing with N; overshoot position pi/(N + 1/2) from the jump |
| Gibbs constant | (2/pi)*Si(pi) = 1.17898 (peak of partial sums of the sign(sin t) square wave of height 1) |
| Lanczos sigma factors | multiply c_k by sin(pi*k/N)/(pi*k/N) (k < N): replaces the sharp truncation by a smoothed one and strongly reduces Gibbs ringing at the cost of a wider transition |
| Wirtinger inequality | f periodic C**1, integral f = 0 -> integral f**2 <= integral f'**2 (equality for a*cos t + b*sin t); proved by Parseval |
| isoperimetric inequality (Hurwitz proof) | L**2 >= 4*pi*A for a closed planar curve of length L and area A, with equality iff a circle |
| Weyl equidistribution criterion | (x_n) equidistributed mod 1 iff (1/N) sum_(n<=N) e**(2*pi*i*h*x_n) -> 0 for all integers h != 0 |
| heat equation on the circle | u_t = alpha*u_xx, u(0) = sum c_k e**(i*k*x) -> u(t, x) = sum c_k * e**(-alpha*k**2*t) * e**(i*k*x) |
| wave equation on [0, L] (Dirichlet) | u(t, x) = sum_(k>=1) (A_k cos(k*pi*c*t/L) + B_k sin(k*pi*c*t/L)) sin(k*pi*x/L) with A_k, B_k from the initial data sine coefficients |
| Laplace equation in the unit disc | u(r, theta) = sum c_k r**\|k\| e**(i*k*theta) = (P_r * f)(theta) (Poisson integral formula) |
| half-range expansions on (0, L) | even extension: cosine series a_k = (2/L) integral(0..L) f cos(k*pi*t/L) dt; odd extension: sine series b_k = (2/L) integral(0..L) f sin(k*pi*t/L) dt |
| torus T**n | f ~ sum_(k in Z**n) c_k e**(i*k.x), c_k = (2*pi)**(-n) integral f e**(-i*k.x) dx; Parseval sum \|c_k\|**2 = mean of \|f\|**2; square (cubic) partial sums have Dirichlet kernel prod_j D_N(x_j); spherical partial sums can diverge (Fefferman ball multiplier) |
| Fourier series on the circle group | characters e_k(t) = e**(i*k*t), dual group Z; Pontryagin duality T <-> Z |


Discrete-time Fourier transform (DTFT, X(w) = sum_n x[n] e**(-i*w*n), 2*pi-periodic):

| expression x[n] or rule | DTFT / result |
|-------------------------|---------------|
| **Pairs** | |
| delta[n - n0] | e**(-i*w*n0) |
| 1 (all n) | 2*pi * sum_k delta(w - 2*pi*k) |
| e**(i*w0*n) | 2*pi * sum_k delta(w - w0 - 2*pi*k) |
| cos(w0*n) | pi * sum_k (delta(w - w0 - 2*pi*k) + delta(w + w0 - 2*pi*k)) |
| a**n * u[n] (\|a\| < 1) | 1/(1 - a*e**(-i*w)) |
| -a**n * u[-n-1] (\|a\| > 1) | 1/(1 - a*e**(-i*w)) (same expression, different region of convergence) |
| a**\|n\| (\|a\| < 1) | (1 - a**2)/(1 - 2*a*cos(w) + a**2) |
| (n + 1) * a**n * u[n] (\|a\| < 1) | 1/(1 - a*e**(-i*w))**2 |
| n * a**n * u[n] (\|a\| < 1) | a*e**(-i*w)/(1 - a*e**(-i*w))**2 |
| r**n * cos(w0*n) * u[n] (\|r\| < 1) | (1 - r*cos(w0)*e**(-i*w)) / (1 - 2*r*cos(w0)*e**(-i*w) + r**2*e**(-2*i*w)) |
| r**n * sin(w0*n) * u[n] (\|r\| < 1) | r*sin(w0)*e**(-i*w) / (1 - 2*r*cos(w0)*e**(-i*w) + r**2*e**(-2*i*w)) |
| u[n] (unit step) | 1/(1 - e**(-i*w)) + pi * sum_k delta(w - 2*pi*k) |
| rect: 1 for \|n\| <= M | sin((2*M + 1)*w/2) / sin(w/2) (Dirichlet kernel) |
| rect: 1 for 0 <= n < N | e**(-i*w*(N-1)/2) * sin(N*w/2)/sin(w/2) |
| triangle (Bartlett) 1 - \|n\|/M for \|n\| < M | (1/M) * (sin(M*w/2)/sin(w/2))**2 |
| sin(w_c*n)/(pi*n) (ideal low-pass impulse response, w_c < pi) | 1 for \|w\| < w_c, 0 for w_c < \|w\| <= pi (periodic extension) |
| ideal discrete Hilbert transformer h[n] = 2/(pi*n) for odd n, 0 for even n | -i*sign(w) on (-pi, pi) |
| Hann window 0.5 - 0.5*cos(2*pi*n/N) on 0 <= n < N | 0.5*D(w) - 0.25*(D(w - 2*pi/N) + D(w + 2*pi/N)), D the length-N Dirichlet kernel with linear phase |
| x[n] = (-1)**n | 2*pi * sum_k delta(w - pi - 2*pi*k) |
| **Properties** | |
| time shift | x[n - n0] -> e**(-i*w*n0)*X(w) |
| frequency shift | e**(i*w0*n)*x[n] -> X(w - w0) |
| time reversal | x[-n] -> X(-w) |
| conjugation | conj(x[n]) -> conj(X(-w)) |
| differentiation in frequency | n*x[n] -> i*dX/dw |
| accumulation | sum_(k<=n) x[k] -> X(w)/(1 - e**(-i*w)) + pi*X(0)*sum_k delta(w - 2*pi*k) |
| convolution theorem | (x * y)[n] -> X(w)*Y(w) |
| multiplication theorem | x[n]*y[n] -> (1/(2*pi)) * integral(-pi..pi) X(theta)*Y(w - theta) dtheta (periodic convolution) |
| Parseval | sum_n \|x[n]\|**2 = (1/(2*pi)) * integral(-pi..pi) \|X(w)\|**2 dw |
| upsampling (zero insertion) by L | x[n/L] if L divides n else 0 -> X(L*w) |
| downsampling by M | y[n] = x[M*n] -> (1/M) * sum_(m=0..M-1) X((w - 2*pi*m)/M) (aliasing) |
| symmetry for real x | X(-w) = conj(X(w)); \|X\| even, arg X odd |
| group delay | tau(w) = -d(arg X(w))/dw; linear phase X = A(w)*e**(-i*w*(N-1)/2) with real A gives constant delay (N-1)/2 samples |
| z-transform on the unit circle | X(e**(i*w)) = X(z) at z = e**(i*w), valid if the region of convergence contains \|z\| = 1 |
| sampling of a continuous signal x[n] = x_c(n*T) | X(e**(i*w*T)) = (1/T) * sum_k X_c(w - 2*pi*k/T) (Poisson summation) |
| inversion | x[n] = (1/(2*pi)) * integral(-pi..pi) X(w) e**(i*w*n) dw |
| existence | x in l**1 -> X continuous; x in l**2 -> X in L**2(-pi, pi) (Parseval, Riesz-Fischer) |
| linear-phase FIR types (length M + 1) | type I: symmetric, M even; type II: symmetric, M odd (zero at w = pi); type III: antisymmetric, M even (zeros at w = 0, pi); type IV: antisymmetric, M odd (zero at w = 0) |

Discrete Fourier transform (DFT, X[k] = sum_(n=0..N-1) x[n] W**(k*n), W = e**(-2*pi*i/N)) pairs and properties:

| expression | result |
|------------|--------|
| delta[n] | X[k] = 1 |
| 1 | X[k] = N*delta[k] |
| e**(2*pi*i*k0*n/N) | N*delta[k - k0] |
| A*cos(2*pi*k0*n/N) (integer k0, 0 < k0 < N/2) | (N*A/2) * (delta[k - k0] + delta[k - (N - k0)]) |
| A*sin(2*pi*k0*n/N) | (N*A/(2*i)) * (delta[k - k0] - delta[k - (N - k0)]) |
| a**n (a complex) | (1 - a**N)/(1 - a*W**k) |
| ramp x[n] = n | N*(-1/2 + (i/2)*cot(pi*k/N)) for k != 0; N*(N - 1)/2 for k = 0 |
| rectangular pulse of length L (1 for 0 <= n < L) | e**(-i*pi*k*(L - 1)/N) * sin(pi*k*L/N)/sin(pi*k/N) for k != 0; L for k = 0 |
| x[n] = (-1)**n (N even) | N*delta[k - N/2] |
| periodic Hann w[n] = 0.5 - 0.5*cos(2*pi*n/N) | X[0] = N/2, X[1] = X[N-1] = -N/4, all other bins 0 |
| periodic Hamming 0.54 - 0.46*cos(2*pi*n/N) | X[0] = 0.54*N, X[1] = X[N-1] = -0.23*N, other bins 0 |
| Zadoff-Chu / quadratic chirp x[n] = e**(i*pi*n**2/N) (N even) | \|X[k]\| = sqrt(N) for all k (flat spectrum, constant amplitude, zero circular autocorrelation CAZAC) |
| Zadoff-Chu root u (N odd, gcd(u, N) = 1) x[n] = e**(-i*pi*u*n*(n + 1)/N) | constant amplitude and the DFT is again a Zadoff-Chu sequence times a unimodular constant |
| quadratic Gauss sum sum_(n=0..N-1) e**(2*pi*i*n**2/N) (N >= 1) | sqrt(N)*(1 + i)*(1 + i**(-N))/2: equals (1 + i)*sqrt(N) for N = 0 mod 4, sqrt(N) for N = 1 mod 4, 0 for N = 2 mod 4, i*sqrt(N) for N = 3 mod 4 (Gauss) |
| linearity and periodicity | DFT is linear; X[k + N] = X[k]; x[n + N] = x[n] by definition of the periodic extension |
| circular shift | x[(n - m) mod N] -> W**(k*m)*X[k] |
| modulation | e**(2*pi*i*m*n/N)*x[n] -> X[(k - m) mod N] |
| circular convolution | sum_m x[m]*y[(n - m) mod N] -> X[k]*Y[k] |
| circular correlation | sum_m conj(x[m])*y[(m + n) mod N] -> conj(X[k])*Y[k] |
| product | x[n]*y[n] -> (1/N) * (X circularly convolved with Y)[k] |
| Parseval | sum \|x[n]\|**2 = (1/N) * sum \|X[k]\|**2 |
| conjugate symmetry (real x) | X[N - k] = conj(X[k]); X[0] and X[N/2] (N even) real; N real numbers in, N/2 + 1 complex bins out |
| even and odd real x | real even x[n] = x[N - n] -> real even X; real odd -> imaginary odd X |
| time reversal | x[(-n) mod N] -> X[(-k) mod N] |
| duality | DFT{X}[n] = N * x[(-n) mod N] |
| DFT matrix F[k, n] = W**(k*n) | F*F^H = N*I (unitary up to sqrt(N)); F**2 = N*P with P the index-reversal permutation; F**4 = N**2*I |
| spectrum of F/sqrt(N) | eigenvalues in {1, -1, -i, i}; multiplicities for N = 4m, 4m+1, 4m+2, 4m+3: (m+1, m, m, m-1), (m+1, m, m, m), (m+1, m+1, m, m), (m+1, m+1, m+1, m) for the eigenvalues (1, -1, -i, i) |
| circulant matrix C with first column c | C = F**(-1) * diag(F c) * F; eigenvalues lambda_k = sum_n c[n] W**(k*n) with eigenvectors e**(2*pi*i*k*n/N)/sqrt(N); C*x = IDFT(DFT(c)*DFT(x)) |
| determinant and inverse of a circulant | det C = prod_k lambda_k; C**(-1) is circulant with spectrum 1/lambda_k if all lambda_k != 0 |
| Toeplitz matrix-vector product | embed an N x N Toeplitz matrix in a 2N x 2N circulant, product in O(N log N) via FFT |
| Toeplitz asymptotics (Szego) | eigenvalues of N x N Hermitian Toeplitz T_N(a) are distributed like the symbol a(w) = sum t_k e**(i*k*w) as N -> inf |
| zero-padding | appending zeros to length M > N gives X_M[k] = DTFT of the windowed signal at w = 2*pi*k/M: interpolation of the spectrum, no new information, resolution 2*pi/N unchanged |
| frequency resolution | bin spacing f_s/N; two tones resolved by a rectangular window when separated by more than about 1 bin (f_s/N) and by about 2 bins for Hann |
| spectral leakage | a tone at non-integer bin k0 + delta spreads over all bins with magnitude \|sin(pi*delta)\|/\|sin(pi*(k - k0 - delta)/N)\| (times A/2 for amplitude A), rectangular window sidelobes decay 6 dB/octave |
| coherent sampling | integer number of cycles in the record gives no leakage with a rectangular window (use N and f_0 with f_0*N/f_s integer) |
| picket-fence effect and scalloping | a tone between bins is underestimated by up to 3.92 dB (rectangular window), 1.42 dB (Hann), 0.01 dB (flat-top) |
| frequency interpolation (parabolic / Jacobsen) | delta ~ Re[(X[k-1] - X[k+1]) / (2*X[k] - X[k-1] - X[k+1])] for the peak bin k (Jacobsen estimator, rectangular window) |
| time interpolation by zero-padding spectrum | inserting (L - 1)*N zeros in the middle of the spectrum (Nyquist bin split) and inverse transform yields band-limited interpolation by L |
| 2D DFT | X[u, v] = sum_(m=0..M-1) sum_(n=0..N-1) x[m, n] e**(-2*pi*i*(u*m/M + v*n/N)); separable: N 1D DFTs along rows and M along columns; BCCB matrices diagonalized |
| DFT of length N = N1*N2 | index maps n = N2*n1 + n2, k = k1 + N1*k2 give X[k1 + N1*k2] = sum_(n2) W_N**(n2*k1) W_(N2)**(n2*k2) sum_(n1) x[N2*n1 + n2] W_(N1)**(n1*k1) (Cooley-Tukey decimation in time) |

Fast Fourier transform algorithms and exact operation counts (N = transform length, complex data unless stated):

| algorithm | cost / structure |
|-----------|------------------|
| direct DFT | N**2 complex multiplications and N*(N - 1) complex additions |
| radix-2 decimation in time or frequency (N = 2**m) | (N/2)*log2(N) butterflies; N*log2(N) complex additions; (N/2)*log2(N) complex twiddle multiplications including multiplications by 1 |
| radix-2: nontrivial multiplications | (N/2)*log2(N) - (N - 1) after dropping multiplications by W**0 = 1; (N/2)*(log2(N) - 3) + 2 after also dropping multiplications by +-1, +-i (N >= 4) |
| radix-2 real operation count | about 5*N*log2(N) real flops (10 per butterfly: complex multiply 6 flops + two complex adds 4 flops) |
| radix-4 (N = 4**m) | about 3/8*N*log2(N) complex multiplications (25 percent fewer than radix-2) and about 4.25*N*log2(N) real flops |
| split-radix (N = 2**m) | exactly 4*N*log2(N) - 6*N + 8 real additions plus multiplications (N >= 2), the classical lowest count for powers of two |
| Johnson-Frigo modified split-radix (2007) | about (34/9)*N*log2(N) real flops by rescaling the twiddle factors, improving the split-radix 4*N*log2(N) leading term |
| radix-2**2, radix-2**3 (single-path delay feedback) | same multiplication count as radix-4 / radix-8 with radix-2 butterflies; common in hardware pipelines |
| mixed radix N = N1*N2 (Cooley-Tukey) | N1 DFTs of length N2, N twiddle multiplications, N2 DFTs of length N1: about N*(N1 + N2 + 1) complex multiplications with naive sub-DFTs |
| Good-Thomas prime-factor algorithm (gcd(N1, N2) = 1) | index maps n = (N2*n1 + N1*n2) mod N, k via the Chinese remainder theorem: a true 2D DFT N1 x N2 with no twiddle factors |
| Winograd Fourier transform algorithm (WFTA) | nests Winograd short-N modules (N = 2, 3, 4, 5, 7, 8, 9, 16) over coprime factors; minimizes multiplications at the cost of more additions and irregular structure |
| Rader algorithm (N prime p) | X[g**(-q)] = x[0] + sum_(r=0..p-2) x[g**r]*W**(g**(r - q)): a cyclic convolution of length p - 1 (g primitive root mod p), done by FFTs of length p - 1 or zero-padded to length >= 2*p - 3 |
| Bluestein chirp-z algorithm (any N) | n*k = (n**2 + k**2 - (k - n)**2)/2 gives X[k] = W**(k**2/2) * sum_n (x[n]*W**(n**2/2)) * W**(-(k - n)**2/2); linear convolution via FFTs of size M >= 2*N - 1 (power of two): 2 FFTs of length M per transform (the chirp spectrum is precomputed) plus 2*N chirp multiplications, O(N*log N) for every N including primes |
| chirp z-transform (CZT) | X(z_k) = sum_n x[n]*z_k**(-n) with z_k = A*W0**(-k) for k = 0..K-1: K points on a spiral/arc computed by the same convolution trick, O((N + K)*log(N + K)) |
| real-input FFT (packing) | form z[n] = x[2*n] + i*x[2*n + 1] (N/2 complex points), one length-N/2 complex FFT Z, then X[k] = (Z[k] + conj(Z[N/2 - k]))/2 - (i/2)*W**k*(Z[k] - conj(Z[N/2 - k])): half the cost of a complex FFT |
| two real sequences with one complex FFT | z = x1 + i*x2: X1[k] = (Z[k] + conj(Z[N - k]))/2, X2[k] = (Z[k] - conj(Z[N - k]))/(2*i) |
| inverse FFT via forward FFT | IDFT(X) = (1/N)*conj(DFT(conj(X))), or swap real and imaginary parts before and after: IDFT(X) = (1/N)*swap(DFT(swap(X))) |
| Stockham autosort and bit reversal | in-place radix-2 requires a bit-reversal permutation (N/2 swaps at most); Stockham algorithms avoid it using out-of-place ping-pong buffers |
| four-step and six-step FFT | N = N1*N2: column FFTs, twiddle, transpose, row FFTs (cache-friendly, good for large N and distributed memory; communication volume of 3 transposes in the six-step form) |
| 2D and nD FFT | row-column method: cost N1*N2*(log2 N1 + log2 N2) = N1*N2*log2(N1*N2) times the 1D constant; vector-radix variants reduce multiplications by about 25 percent in 2D |
| pruned FFT | when only K outputs (or only L nonzero inputs) are needed: cost O(N*log K) |
| fractional (Bailey-Swarztrauber) FFT | computes sum_n x[n]*e**(-2*pi*i*alpha*n*k) for any alpha by Bluestein convolution: O(N*log N) |
| sparse FFT (Hassanieh-Indyk-Katabi-Price, sFFT) | for k-sparse spectra: O(k*log N) time for exactly sparse, O(k*log N*log(N/k)) for approximately sparse; hashing of frequencies into buckets with flat-window filters and spectrum permutation |
| FFAST / sparse-graph codes | k-sparse N-point DFT from O(k) samples and O(k*log k) operations with high probability (Pawar-Ramchandran) |
| Type 1 NUFFT (nonuniform points to uniform modes) | f_k = sum_(j=1..M) c_j e**(-i*k*x_j), k = -N/2..N/2 - 1: O(N*log N + M*(log(1/eps))**d) work by gridding with a spreading kernel, FFT on an oversampled grid (sigma = 2) and deconvolution |
| Type 2 NUFFT (uniform modes to nonuniform points) | c_j = sum_k f_k e**(i*k*x_j): adjoint of type 1, same complexity |
| Type 3 NUFFT (nonuniform to nonuniform) | f_k = sum_j c_j e**(i*s_k*x_j): O(M + N + (X*S)**d*log(X*S)) |
| exponential-of-semicircle kernel (FINUFFT) | phi(z) = exp(beta*(sqrt(1 - z**2) - 1)) with width w = ceil(log10(1/eps)) + 1 points and beta = 2.3*w (about 1 digit per point of kernel width) |
| FFT rounding error | floating-point relative rms error O(eps*sqrt(log N)) (worst case O(eps*log N)) with accurate twiddle factors, versus O(eps*sqrt(N)) rms for direct summation of the DFT |
| FFT lower bounds | Omega(N*log N) known only for restricted models (Morgenstern 1973: linear algorithms with bounded multipliers); no superlinear lower bound known for general models; best upper bound O(N*log N) |
| FFT-based linear convolution | for lengths L and M: choose FFT size N >= L + M - 1; 3 FFTs of size N and N pointwise products: cost about 3*(N/2)*log2(N) complex multiplications versus L*M direct; breakeven near min(L, M) ~ 30 to 100 |
| overlap-add | split input into blocks of length B, FFT size N >= B + M - 1; the M - 1 trailing samples of each block output are added to the next block's output; filter FFT precomputed |
| overlap-save | blocks of N input samples overlapping by M - 1; keep the last N - M + 1 outputs of each circular convolution (discard the first M - 1 aliased outputs) |
| optimal block size | minimizes N*log2(N)/(N - M + 1) per output sample: N ~ 4*M to 8*M for moderate M |
| FFT multiplication of integers (Schonhage-Strassen) | multiplying n-digit integers in O(n*log n*log log n); Furer and Harvey-van der Hoeven reach O(n*log n) |
| polynomial multiplication via FFT | evaluate at the N-th roots of unity (N >= deg p + deg q + 1), multiply pointwise, interpolate: O(N*log N) |
| number-theoretic transform (NTT) | DFT over Z/pZ with p = c*2**k + 1 and a primitive 2**k-th root of unity (for example p = 998244353 = 119*2**23 + 1, primitive root 3): exact convolution mod p in O(N*log N) |


Poisson summation, sampling theory and compressed sensing:

| statement | formula / condition |
|-----------|---------------------|
| Poisson summation (Schwartz or suitable decay f, f_hat) | sum_n f(n*T + t0) = (1/T) * sum_k F(2*pi*k/T) * e**(2*pi*i*k*t0/T) (convention A); in convention B: sum_n f(n) = sum_k f_hat(k) |
| Poisson summation, Gaussian case (theta function) | sum_n e**(-pi*t*n**2) = t**(-1/2) * sum_k e**(-pi*k**2/t) (t > 0) |
| Poisson summation, Lorentzian case | sum_n a/(a**2 + n**2) = pi * coth(pi*a) (a > 0) |
| Poisson summation, two-sided exponential | sum_n e**(-a*\|n\|) = coth(a/2) = (1 + e**(-a))/(1 - e**(-a)) |
| Poisson summation, triangle | sum_n tri(n/N) = N for integer N >= 1, equivalently N*sum_k sinc**2(N*k) = N (normalized sinc) |
| Shannon-Whittaker-Kotelnikov sampling theorem | f band-limited to \|w\| <= W (F = 0 outside, f in L**2): for T <= pi/W, f(t) = sum_n f(n*T) * sin(pi*(t - n*T)/T) / (pi*(t - n*T)/T) with convergence in L**2 and uniformly |
| Nyquist rate | f_N = 2*B samples per second for a real signal with highest frequency B hertz; Nyquist frequency f_s/2 = B for sampling rate f_s |
| Nyquist-Shannon with a spectral line at the band edge | sampling at exactly 2*B fails for sin(2*pi*B*t) (all samples zero); strict inequality f_s > 2*B is required in general |
| aliasing frequency map | a tone at f is observed at f_a = \|f - m*f_s\| with m = round(f/f_s); folding about f_s/2 |
| aliasing in the spectrum | sampled spectrum X_s(w) = (1/T) * sum_k X(w - 2*pi*k/T); overlap if the spectrum extends beyond +-pi/T |
| aliasing error bound (Brown / Piranashvili) | \|f(t) - (sampling series)(t)\| <= (1/pi) * integral(\|w\| > pi/T) \|F(w)\| dw for f with absolutely integrable F |
| anti-aliasing and reconstruction filter | ideal low-pass H(w) = T*rect(w*T/(2*pi)); reconstruction kernel sinc(t/T); zero-order hold has H(w) = T*sinc(w*T/2)*e**(-i*w*T/2), droop 3.92 dB at f_s/2 |
| oversampling | oversampling ratio OSR = f_s/(2*B); relaxes anti-alias filter transition band to (f_s - 2*B); quantization noise spread over f_s/2, in-band SQNR gain 3.01 dB per octave of OSR (0.5 bit) |
| ideal quantizer SQNR | SQNR = 6.02*B_bits + 1.76 dB for a full-scale sine and uniform B_bits quantizer |
| sigma-delta noise shaping of order L | in-band quantization noise power falls as OSR**(-(2*L + 1)); SQNR improves by 6.02*L + 3.01 dB per doubling of the oversampling ratio (L-th order loop, ideal quantizer model) |
| bandpass sampling | band [f_L, f_H] with B = f_H - f_L is alias-free iff 2*f_H/n <= f_s <= 2*f_L/(n - 1) for an integer n with 1 <= n <= floor(f_H/B); minimum f_s = 2*f_H/floor(f_H/B) |
| quadrature (I/Q) sampling | complex baseband signal of bandwidth B sampled at f_s >= B (complex samples), equivalent to 2*B real samples per second |
| Landau density theorem | a set Lambda of sampling for band-limited functions with spectrum in [-W, W] must have lower Beurling density D**-(Lambda) >= W/pi; sets of uniqueness need D**+ >= W/pi |
| Kadec 1/4 theorem | if \|lambda_n - n\| <= L < 1/4 then {e**(i*lambda_n*t)} is a Riesz basis of L**2(-pi, pi); 1/4 is sharp (Ingham counterexample lambda_n = n - sign(n)/4) |
| Papoulis generalized sampling | a band-limited signal is determined by samples of M independent linear filtered versions (channels) each at 1/M of the Nyquist rate; derivative sampling: f and f' at rate Nyquist/2: f(t) = sum_n [f(2*n*T) + (t - 2*n*T)*f'(2*n*T)] * sinc**2((t - 2*n*T)/(2*T)) |
| sampling of time-limited signals | f supported on [0, L]: spectrum samples at spacing 2*pi/L determine f (dual form of the sampling theorem) |
| finite-rate-of-innovation sampling | signals with K Diracs (2*K degrees of freedom) are recovered from 2*K Fourier coefficients by annihilating filter / Prony methods (Vetterli-Marziliano-Blu) |
| sampling jitter | rms timing jitter sigma_t limits SNR at input frequency f to -20*log10(2*pi*f*sigma_t) dB |
| restricted isometry property (RIP) of order k | (1 - delta_k)*\|\|x\|\|_2**2 <= \|\|A*x\|\|_2**2 <= (1 + delta_k)*\|\|x\|\|_2**2 for all k-sparse x |
| basis pursuit recovery | min \|\|x\|\|_1 subject to A*x = y recovers every k-sparse x if delta_(2*k) < sqrt(2) - 1 (Candes 2008) |
| mutual coherence condition | mu(A) = max_(i != j) \|<a_i, a_j>\|/(\|\|a_i\|\| \|\|a_j\|\|); basis pursuit and OMP recover k-sparse x if k < (1 + 1/mu)/2; for the identity-Fourier pair mu = 1/sqrt(N) |
| random partial Fourier measurements | m >= C*k*log**4(N) random DFT samples give RIP (Rudelson-Vershynin; log factor improved by later work); Candes-Romberg-Tao: m ~ k*log N samples suffice for exact recovery with high probability |
| Gaussian measurement bound | m >= C*k*log(N/k) rows with i.i.d. Gaussian entries give RIP with high probability |
| Prony / annihilating filter | K complex exponentials sum_k c_k z_k**n are recovered from 2*K consecutive samples by solving a K x K Toeplitz system for the polynomial with roots z_k |
| compressive spectral estimation | sparse spectra from far fewer than N samples: LASSO / basis pursuit denoising min \|\|x\|\|_1 + (1/(2*lambda))*\|\|y - A*x\|\|_2**2 with A = partial DFT |
| Johnson-Lindenstrauss via Fourier | randomized Hadamard transform + subsampling (fast JL transform, Ailon-Chazelle) embeds n points in O(log n/eps**2) dimensions in O(d*log d) time |

Time-frequency analysis (STFT, Gabor, Wigner, ambiguity, wavelets, fractional and linear canonical transforms, Zak transform, frames):

| object | definition / result |
|--------|---------------------|
| STFT (window g) | V_g f(t, w) = integral f(s) conj(g(s - t)) e**(-i*w*s) ds; spectrogram \|V_g f\|**2 |
| STFT inversion | f(s) = (1/\|\|g\|\|_2**2) * (1/(2*pi)) * double integral V_g f(t, w) g(s - t) e**(i*w*s) dw dt |
| STFT Moyal / orthogonality formula | double integral V_g1 f1 * conj(V_g2 f2) dt dw = 2*pi * <f1, f2> * conj(<g1, g2>) |
| STFT of the Gaussian window | V_g f with g = e**(-t**2/2) is, up to a Gaussian factor, an entire function (Bargmann transform) of z = t + i*w |
| Gabor limit | Delta_t * Delta_f >= 1/(4*pi) (equality for Gaussian); each Gabor atom occupies phase-space area >= 1/2 (in the (t, w) plane Delta_t*Delta_w >= 1/2) |
| Gabor system G(g, a, b) | {e**(2*pi*i*m*b*t) g(t - n*a)}; a frame requires a*b <= 1; for a*b = 1 it can be an orthonormal basis (Gabor basis) |
| frame definition | A*\|\|f\|\|**2 <= sum_k \|<f, g_k>\|**2 <= B*\|\|f\|\|**2; canonical dual frame S**(-1)*g_k with frame operator S |
| Balian-Low theorem | if G(g, a, b) with a*b = 1 is a Riesz basis of L**2(R) then (integral t**2 \|g\|**2) * (integral w**2 \|G\|**2) = inf: no well-localized orthonormal Gabor basis exists |
| Wexler-Raz / Ron-Shen duality | gamma is a dual window of g for the lattice (a, b) iff <gamma, g_(m/b, n/a)> = (a*b) * delta_m * delta_n for the adjoint lattice (1/b, 1/a) |
| Janssen representation | Gabor frame operator S = (1/(a*b)) * sum_(m, n) <g, g_(m/b, n/a)> * pi(m/b, n/a) |
| Zak transform | Z_a f(t, w) = sqrt(a) * sum_k f(t + k*a) e**(-2*pi*i*k*w) (period a in t, 1 in w); quasi-periodic: Z f(t + a, w) = e**(2*pi*i*w) * Z f(t, w), Z f(t, w + 1) = Z f(t, w) |
| Zak transform isometry | Z_a: L**2(R) -> L**2([0, a) x [0, 1)) unitary; Gabor system with a*b = 1 reduces to multiplication in the Zak domain |
| Wigner-Ville distribution | W_f(t, w) = integral f(t + tau/2) conj(f(t - tau/2)) e**(-i*w*tau) dtau |
| WVD marginals (definition above) | (1/(2*pi)) * integral W_f(t, w) dw = \|f(t)\|**2; integral W_f(t, w) dt = \|F(w)\|**2; double integral W_f dt dw = 2*pi*\|\|f\|\|_2**2 |
| WVD of f(t) = e**(-t**2/(2*sigma**2)) | W(t, w) = 2*sigma*sqrt(pi) * e**(-t**2/sigma**2 - sigma**2*w**2) (positive); Hudson theorem: a pure-state Wigner distribution is non-negative iff f is a generalized (chirped) Gaussian |
| WVD of a linear chirp e**(i*a*t**2/2) | 2*pi*delta(w - a*t): ideal localization on the instantaneous frequency line |
| WVD cross terms | for f = f1 + f2: W_f = W_f1 + W_f2 + 2*Re W_(f1, f2); cross terms oscillate midway between auto-terms (quadratic interference) |
| Moyal formula (Wigner distribution as defined above) | double integral W_f(t, w) * conj(W_g(t, w)) dt dw = 2*pi * \|<f, g>\|**2 |
| ambiguity function | A_f(tau, nu) = integral f(t + tau/2) conj(f(t - tau/2)) e**(-i*nu*t) dt; W_f is the symplectic 2D Fourier transform of A_f |
| ambiguity function properties | \|A_f(tau, nu)\| <= A_f(0, 0) = \|\|f\|\|_2**2; A_f(-tau, -nu) = conj(A_f(tau, nu)); radar uncertainty: (1/(2*pi)) * double integral \|A_f\|**2 dtau dnu = \|\|f\|\|_2**4 |
| Cohen class | C_f(t, w) = (1/(2*pi)) * triple integral e**(i*theta*(u - t) - i*tau*w) * phi(theta, tau) * f(u + tau/2) * conj(f(u - tau/2)) du dtau dtheta; kernel phi = 1: Wigner; Choi-Williams phi = exp(-theta**2*tau**2/sigma); Born-Jordan phi = sin(theta*tau/2)/(theta*tau/2); spectrogram: phi = ambiguity function of the window |
| spectrogram as smoothed Wigner | \|V_g f(t, w)\|**2 = (1/(2*pi)) * double integral W_f(u, v) * W_g(u - t, v - w) du dv |
| continuous wavelet transform | W_psi f(a, b) = \|a\|**(-1/2) * integral f(t) conj(psi((t - b)/a)) dt; admissibility C_psi = integral \|Psi(w)\|**2/\|w\| dw < inf (implies Psi(0) = 0) |
| CWT reconstruction | f(t) = (1/C_psi) * double integral W_psi f(a, b) * \|a\|**(-1/2) * psi((t - b)/a) da db / a**2 (Calderon) |
| CWT energy conservation (a in R minus 0) | double integral \|W_psi f(a, b)\|**2 da db/a**2 = C_psi * \|\|f\|\|_2**2 with C_psi = integral \|Psi(w)\|**2/\|w\| dw over all w (one-sided C_psi for a > 0 only) |
| Morlet wavelet | psi(t) = pi**(-1/4) * e**(i*w0*t) * e**(-t**2/2) (w0 >= 5 for approximate admissibility); center frequency w0/a at scale a |
| Mexican hat wavelet | psi(t) = (2/(sqrt(3)*pi**(1/4))) * (1 - t**2) * e**(-t**2/2); Psi(w) proportional to w**2*e**(-w**2/2) |
| Haar wavelet (+1 on [0, 1/2), -1 on [1/2, 1)) | Psi(w) = 4*i*e**(-i*w/2) * sin(w/4)**2 / w |
| Shannon wavelet | Psi(w) = e**(-i*w/2) for pi <= \|w\| < 2*pi, 0 otherwise; psi(t) = (sin(2*pi*(t - 1/2)) - sin(pi*(t - 1/2)))/(pi*(t - 1/2)) |
| multiresolution scaling relation | phi(t) = sqrt(2) * sum_k h[k]*phi(2*t - k); Phi(w) = H(w/2)*Phi(w/2)/sqrt(2) with H(w) = sum h[k] e**(-i*k*w); orthonormality: \|H(w)\|**2 + \|H(w + pi)\|**2 = 2 |
| fractional Fourier transform (angle alpha) | F_alpha f(u) = sqrt((1 - i*cot(alpha))/(2*pi)) * integral f(t) * exp(i*(t**2 + u**2)*cot(alpha)/2 - i*u*t/sin(alpha)) dt; alpha = pi/2 is the Fourier transform (convention C) |
| fractional Fourier transform properties | F_a * F_b = F_(a + b); F_0 = I; F_(2*pi) = I; F_pi f(t) = f(-t); eigenfunctions are Hermite-Gauss functions h_n with eigenvalue e**(-i*n*alpha); the Wigner distribution rotates by angle alpha in the (t, w) plane |
| linear canonical transform (LCT) with (a, b; c, d), a*d - b*c = 1, b != 0 | L f(u) = (1/sqrt(2*pi*i*b)) * integral f(t) exp((i/(2*b))*(a*t**2 - 2*u*t + d*u**2)) dt; composition law is matrix multiplication (metaplectic representation, up to a sign) |
| special cases of the LCT | (a, b; c, d) = (0, 1; -1, 0): Fourier transform (convention C, times the unimodular constant e**(-i*pi/4)); (cos(alpha), sin(alpha); -sin(alpha), cos(alpha)): fractional FT; (1, z; 0, 1): Fresnel transform (free-space propagation); (1, 0; c, 1): chirp multiplication (thin lens); (m, 0; 0, 1/m): scaling |
| ambiguity and Wigner under LCT | the Wigner distribution transforms covariantly: W_(L f)(u, v) = W_f(d*u - b*v, -c*u + a*v) (symplectic change of variables) |
| Hermite-Gaussian modes in Gaussian optics | h_n(t) = H_n(t)*e**(-t**2/2) are eigenfunctions of every fractional FT; Laguerre-Gauss modes are the polar analog in 2D |
| Kohn-Nirenberg and Weyl quantization | the Wigner distribution is the Weyl symbol of the rank-one operator f (x) conj(f); symbol calculus for pseudodifferential operators on phase space |

Fourier analysis on groups and Boolean functions:

| statement | formula / condition |
|-----------|---------------------|
| Pontryagin duality | for a locally compact abelian group G the dual G^ = Hom(G, T) is again locally compact abelian and G^^ is canonically isomorphic to G; Fourier transform f^(chi) = integral_G f(g) conj(chi(g)) dg |
| dual groups | R^ = R (characters e**(i*w*t)); T^ = Z; Z^ = T; (Z/N)^ = Z/N; (G x H)^ = G^ x H^; Q_p^ ~ Q_p; discrete G has compact dual |
| Plancherel and inversion on G | with Haar measures dual-normalized: \|\|f\|\|_(L**2(G)) = \|\|f^\|\|_(L**2(G^)); f(g) = integral_(G^) f^(chi) chi(g) dchi |
| convolution theorem on G | (f * h)^ = f^ * h^ for f, h in L**1(G); L**1(G) is a Banach algebra whose Gelfand spectrum is G^ |
| Z/N | f^(k) = sum_n f(n) e**(-2*pi*i*k*n/N): the DFT; characters chi_k(n) = e**(2*pi*i*k*n/N) |
| Z/N1 x Z/N2 x ... x Z/Nr | f^(k) = sum_n f(n) e**(-2*pi*i*sum_j k_j*n_j/N_j): multidimensional DFT; by the Chinese remainder theorem Z/(N1*N2) ~ Z/N1 x Z/N2 when gcd(N1, N2) = 1 (Good-Thomas) |
| Walsh-Hadamard transform on F_2**n | f^(u) = sum_(x) f(x) (-1)**(u.x); inverse f(x) = 2**(-n) * sum_u f^(u) (-1)**(u.x); Hadamard matrix H_(2**n) = H_2 tensor ... tensor H_2, H*H^T = 2**n*I |
| fast Walsh-Hadamard transform | n*2**n additions/subtractions, no multiplications (butterfly (a, b) -> (a + b, a - b) per stage) |
| Walsh functions | W_k(t) = prod_j r_j(t)**(k_j) over Rademacher functions r_j (k_j binary digits of the Gray-code index); orthonormal basis of L**2[0, 1], ordered by sequency (number of sign changes) |
| bent functions | f: F_2**n -> F_2 (n even) is bent iff \|f^(u)\| = 2**(n/2) for every u in the +-1 form; maximal distance from affine functions (2**(n-1) - 2**(n/2 - 1)) |
| Parseval for Boolean functions | for F: {-1, 1}**n -> R, E[F**2] = sum_S F^(S)**2, with F^(S) = E[F(x)*chi_S(x)], chi_S(x) = prod_(i in S) x_i |
| influence | Inf_i(F) = sum_(S contains i) F^(S)**2; total influence I(F) = sum_S \|S\|*F^(S)**2 |
| noise stability | Stab_rho(F) = E[F(x)*F(y)] for rho-correlated x, y = sum_S rho**\|S\| * F^(S)**2 |
| Linial-Mansour-Nisan (LMN) theorem | AC**0 circuits of depth d and size M have Fourier weight above degree t at most 2*M*2**(-t**(1/d)/20) (Fourier concentration on low degree) |
| BLR linearity test | f: F_2**n -> F_2 accepted with probability 1/2 + (1/2) * sum_S f^(S)**3 (in +-1 form); acceptance 1 - eps implies f is eps-close to a linear function |
| Kushilevitz-Mansour / Goldreich-Levin | find all Fourier coefficients of magnitude >= theta of a Boolean function using membership queries in poly(n, 1/theta) time |
| KKL theorem | a balanced Boolean function has an influence at least c*log(n)/n (Kahn-Kalai-Linial), through hypercontractivity of the noise operator |
| hypercontractive inequality (Bonami-Beckner) | for T_rho f = sum rho**\|S\| f^(S) chi_S: \|\|T_rho f\|\|_q <= \|\|f\|\|_p whenever rho <= sqrt((p - 1)/(q - 1)), 1 < p <= q |
| non-abelian finite group G | irreducible unitary representations rho with dimensions d_rho; sum_rho d_rho**2 = \|G\|; number of irreps = number of conjugacy classes |
| Fourier transform on a finite group | f^(rho) = sum_g f(g) rho(g) (matrix valued); inversion f(g) = (1/\|G\|) * sum_rho d_rho * tr(rho(g**(-1)) f^(rho)); Plancherel sum_g \|f(g)\|**2 = (1/\|G\|) * sum_rho d_rho * \|\|f^(rho)\|\|_HS**2 |
| convolution on a non-abelian group | (f * h)^(rho) = f^(rho)*h^(rho) (matrix product, order matters) |
| symmetric group S_n | irreducibles indexed by partitions lambda of n; dim by hook length formula d_lambda = n!/prod hooks; sum d_lambda**2 = n!; fast transforms O(n**2*n!) type (Clausen, Maslen-Rockmore) |
| compact group (Peter-Weyl) | L**2(G) = direct sum over irreps of d_rho copies of V_rho (x) V_rho*; matrix coefficients form an orthogonal basis with norm**2 = 1/d_rho |
| SO(3) | irreps D**l of dimension 2*l + 1 (Wigner D-matrices); f = sum_l (2*l + 1) tr(f^_l * D**l(g)) (up to normalization of Haar measure) |
| sphere S**2 | spherical harmonics Y_lm are the Fourier basis; f = sum f_lm Y_lm, f_lm = integral f conj(Y_lm); fast spherical harmonic transform (Driscoll-Healy) O(L**2*log**2 L) for bandlimit L |
| Gauss sum over finite fields and Dirichlet characters | tau(chi) = sum_(a mod q) chi(a)*e**(2*pi*i*a/q); \|tau(chi)\| = sqrt(q) for primitive chi; Dirichlet characters are the Fourier basis of functions on (Z/q)* |
| quantum Fourier transform on Z/N (N = 2**n) | QFT\|j> = N**(-1/2) sum_k e**(2*pi*i*j*k/N) \|k>; circuit of n Hadamards and n*(n - 1)/2 controlled-phase gates plus swaps: O(n**2) gates versus O(n*2**n) classical FFT |
| Tate thesis | Fourier analysis on the adele group A_Q with local-global functional equation of zeta/L-functions as Poisson summation on A_Q / Q |


Spectral estimation (power spectral density of stationary signals):

| method | definition / statistical properties |
|--------|-------------------------------------|
| periodogram | P(w) = \|sum_(n=0..N-1) x[n] e**(-i*w*n)\|**2 / N; E[P(w)] = (1/(2*pi)) * integral S(theta) F_N(w - theta) dtheta with F_N the Fejer kernel (biased, resolution about 2*pi/N) |
| periodogram variance | var P(w) -> S(w)**2 for Gaussian x (w != 0, pi): the periodogram is not a consistent estimator; chi-squared with 2 degrees of freedom |
| Bartlett method | average of K non-overlapping periodograms of length N/K: variance S(w)**2/K, resolution reduced by K |
| Welch method | overlapping windowed segments (typically 50 percent overlap with Hann): S_W(w) = (1/(K*U)) * sum_k \|sum_n w[n] x_k[n] e**(-i*w*n)\|**2 with U = sum w**2; variance about S**2/K_eff with K between the number of non-overlapping segments and twice that (overlapping segments are correlated) |
| Blackman-Tukey correlogram | S_BT(w) = sum_(m=-M..M) w[m] r_hat[m] e**(-i*w*m), r_hat[m] the biased autocorrelation estimate (1/N) sum x[n+m] conj(x[n]); non-negative for a window with non-negative transform |
| biased vs unbiased autocorrelation | biased r_hat has lag-N weights (N - \|m\|)/N, giving a positive semidefinite sequence and non-negative periodogram; the unbiased estimate may give negative spectrum estimates |
| Wiener-Khinchin (discrete) | S(w) = sum_m r[m] e**(-i*w*m) with r[m] = E[x[n + m] conj(x[n])]; P(w)/N-normalized periodogram equals the transform of the biased autocorrelation estimate |
| Thomson multitaper | S_mt(w) = (1/K) * sum_(k=0..K-1) \|sum_n v_k[n] x[n] e**(-i*w*n)\|**2 with Slepian (DPSS) tapers v_k of time-half-bandwidth product NW, K <= 2*NW - 1; resolution 2*W, variance S**2/K, small bias from the energy outside the band |
| DPSS / Slepian sequences | eigenvectors of the N x N matrix A[m, n] = sin(2*pi*W*(m - n))/(pi*(m - n)); eigenvalues lambda_k close to 1 for k < 2*N*W, falling to 0 beyond |
| parametric AR estimate | S(w) = sigma**2 / \|1 + sum_(k=1..p) a_k e**(-i*k*w)\|**2; coefficients from Yule-Walker equations R*a = -r (Toeplitz), Burg's maximum-entropy recursion (reflection coefficients \|k_m\| < 1), covariance or modified-covariance least squares |
| Capon (minimum variance) | S_C(w) = 1/(e(w)^H R**(-1) e(w)) with steering vector e(w) = (1, e**(i*w), ..., e**(i*(M-1)*w)) |
| MUSIC pseudospectrum | P(w) = 1/(e(w)^H E_n E_n^H e(w)) with E_n the noise-subspace eigenvectors of the covariance matrix; peaks at the p signal frequencies (super-resolution, M > p) |
| ESPRIT | frequencies from the eigenvalues of Psi = (E_s1^H E_s1)**(-1) E_s1^H E_s2, the rotational invariance of the signal subspace between shifted submatrices: w_k = arg(eig_k(Psi)) |
| Pisarenko / minimum norm | frequencies from the roots on the unit circle of the polynomial built from the eigenvector of the smallest eigenvalue (Pisarenko) or minimum-norm noise-subspace vector |
| Cramer-Rao bound for one real sinusoid in white noise | var(omega_hat) >= 12*sigma**2 / (A**2 * N*(N**2 - 1)) (radians per sample, A amplitude, N samples; scales as N**(-3)) |
| Cramer-Rao bound for amplitude and phase | var(A_hat) >= 2*sigma**2/N; var(phi_hat) >= 4*sigma**2*(2*N - 1)/(A**2*N*(N + 1)) for the real sinusoid (frequency also unknown) |
| Rayleigh resolution | frequencies separated by less than about f_s/N are not resolved by the periodogram with a rectangular window; main lobe width 2*f_s/N between nulls |
| cross-spectrum and coherence | S_xy(w) = sum r_xy[m] e**(-i*w*m); magnitude-squared coherence C_xy(w) = \|S_xy\|**2/(S_xx*S_yy) in [0, 1]; transfer function estimate H_1 = S_xy/S_xx |
| Lomb-Scargle periodogram | spectrum of unevenly sampled data with the tau-offset trick: P(w) = (1/2) [ (sum x cos(w(t - tau)))**2/sum cos**2(w(t - tau)) + (sum x sin(w(t - tau)))**2/sum sin**2(w(t - tau)) ], tan(2*w*tau) = sum sin(2*w*t)/sum cos(2*w*t) |
| spectral leakage and dynamic range | with sidelobe level L dB, a tone 60 dB weaker is detectable at bin distance d only if the window's sidelobe at d is below -60 dB: Hann (-31.5 dB highest, 18 dB/octave) vs Blackman-Harris 4-term (-92 dB) |
| detrending, averaging and DC | subtract the mean before windowing; a nonzero mean creates a DC line spreading with the window main lobe |

Fourier methods for ODEs and PDEs with standard kernels (convention A, F(k) = integral f e**(-i*k*x) dx):

| equation / operator | solution in Fourier space and kernel |
|---------------------|--------------------------------------|
| ODE y' + a*y = f(t) | Y(w) = F(w)/(a + i*w); y = h * f with h(t) = e**(-a*t)*H(t) |
| ODE y'' + 2*zeta*w0*y' + w0**2*y = f(t) | Y(w) = F(w)/(w0**2 - w**2 + 2*i*zeta*w0*w); h(t) = e**(-zeta*w0*t)*sin(w_d*t)/w_d * H(t), w_d = w0*sqrt(1 - zeta**2) (zeta < 1); h = t*e**(-w0*t)*H(t) (zeta = 1) |
| overdamped oscillator (zeta > 1) | h(t) = e**(-zeta*w0*t)*sinh(w0*sqrt(zeta**2 - 1)*t)/(w0*sqrt(zeta**2 - 1)) * H(t) |
| frequency response magnitude of the oscillator | \|H(i*w)\| = 1/sqrt((w0**2 - w**2)**2 + 4*zeta**2*w0**2*w**2); peak at w_r = w0*sqrt(1 - 2*zeta**2) for zeta < 1/sqrt(2), peak value 1/(2*zeta*w0**2*sqrt(1 - zeta**2)) |
| steady-state driven response y'' + w0**2*y = cos(w*t) | y = cos(w*t)/(w0**2 - w**2) (resonance at w = w0; secular growth t*sin(w0*t)/(2*w0)) |
| general linear ODE P(D)y = f with constant coefficients | Y(w) = F(w)/P(i*w); impulse response h = F**(-1)[1/P(i*w)] when P has no zeros on the imaginary axis; poles in Im w < 0 give a causal h |
| Green's function of -d**2/dx**2 + m**2 on R | G(x) = e**(-m*\|x\|)/(2*m) |
| heat equation u_t = D*u_xx | u(t, x) = (4*pi*D*t)**(-1/2) * integral e**(-(x - y)**2/(4*D*t)) u0(y) dy; spectrum e**(-D*k**2*t) |
| heat equation in R**n | kernel (4*pi*D*t)**(-n/2) * e**(-\|x\|**2/(4*D*t)); mass conserved, maximum principle, smoothing to C-infinity for t > 0 |
| heat equation with drift u_t + c*u_x = D*u_xx | spectrum e**(-(i*c*k + D*k**2)*t): Gaussian kernel translated by c*t |
| heat equation with decay u_t = D*u_xx - lambda*u | multiply the heat kernel by e**(-lambda*t) |
| backward heat equation | spectrum e**(+D*k**2*t): ill-posed (exponential amplification of high frequencies); regularize by truncation or Tikhonov filter |
| fractional diffusion u_t = -(-Laplacian)**(alpha/2) u | spectrum e**(-t*\|k\|**alpha): kernel is the symmetric alpha-stable density (alpha = 1 Cauchy/Poisson kernel, alpha = 2 Gaussian) |
| half-plane Laplace problem u_xx + u_yy = 0, y > 0, u(x, 0) = f(x) | U(k, y) = F(k)*e**(-\|k\|*y); u = P_y * f with Poisson kernel P_y(x) = y/(pi*(x**2 + y**2)) |
| half-space Laplace problem in R**n x (0, inf) | kernel P_y(x) = Gamma((n + 1)/2)/pi**((n + 1)/2) * y/(\|x\|**2 + y**2)**((n + 1)/2) |
| strip problem u_xx + u_yy = 0, 0 < y < H, u(x, 0) = f, u(x, H) = 0 | U(k, y) = F(k)*sinh(\|k\|*(H - y))/sinh(\|k\|*H) |
| wave equation u_tt = c**2*u_xx | d'Alembert: u = (f(x - c*t) + f(x + c*t))/2 + (1/(2*c)) * integral(x - c*t..x + c*t) g(s) ds; spectrum F(k)*cos(c*k*t) + G(k)*sin(c*k*t)/(c*k) |
| wave equation in R**3 | Kirchhoff formula: u(t, x) = d/dt (t * M_(c*t)[f](x)) + t * M_(c*t)[g](x), M_r the spherical mean; kernel sin(c*\|k\|*t)/(c*\|k\|) transforms to a delta on the sphere \|x\| = c*t divided by 4*pi*c**2*t (Huygens principle) |
| wave equation in R**2 | Poisson formula, kernel (1/(2*pi*c)) * 1/sqrt(c**2*t**2 - \|x\|**2) for \|x\| < c*t (no Huygens principle, wake) |
| Klein-Gordon u_tt = c**2*u_xx - m**2*u | dispersion w(k) = sqrt(c**2*k**2 + m**2); spectrum cos(w(k)*t), sin(w(k)*t)/w(k) |
| free Schrodinger i*u_t = -u_xx | spectrum e**(-i*k**2*t); kernel (4*pi*i*t)**(-1/2) * e**(i*x**2/(4*t)); \|u\| decay t**(-1/2) (dispersive estimate) |
| linearized KdV / Airy u_t + u_xxx = 0 | spectrum e**(i*k**3*t); kernel (3*t)**(-1/3) * Ai(x/(3*t)**(1/3)) |
| Burgers via Cole-Hopf | u_t + u*u_x = nu*u_xx with u = -2*nu*(ln phi)_x gives the heat equation phi_t = nu*phi_xx |
| Stokes problem / Navier-Stokes projection | pressure P(k) = i*k.(F(k))/\|k\|**2 solves the Poisson equation; Leray projection Pi(k) = I - k k^T/\|k\|**2 |
| Poisson equation -Laplacian u = f on R**3 | U(k) = F(k)/\|k\|**2; u = (1/(4*pi)) integral f(y)/\|x - y\| dy |
| Poisson equation on the torus (periodic) | u_k = f_k/\|k\|**2 for k != 0, solvable iff the mean of f vanishes |
| Helmholtz equation (Laplacian + k0**2) u = -f | U(k) = F(k)/(\|k\|**2 - k0**2 - i*0): outgoing Green function e**(i*k0*r)/(4*pi*r) in R**3 |
| biharmonic equation Laplacian**2 u = f | U(k) = F(k)/\|k\|**4 (plate bending; Green function in R**2: r**2*ln(r)/(8*pi)) |
| Black-Scholes via the heat equation | substitution x = ln S, tau = T - t, u = e**(a*x + b*tau)*V reduces to u_tau = (sigma**2/2)*u_xx |
| pseudo-spectral method | spatial derivatives via FFT: d**n u/dx**n = IFFT[(i*k)**n * FFT(u)] with exponential accuracy for periodic analytic u; dealiasing by the 2/3 rule (zero modes \|k\| > N/3) for quadratic nonlinearities |
| exponential time differencing (ETD1) | for u_t = L*u + N(u) with Fourier symbol L(k): u_hat(t + h) = e**(h*L)*u_hat(t) + h*phi_1(h*L)*N_hat(u(t)), phi_1(z) = (e**z - 1)/z (ETDRK4 for stiff PDEs, Cox-Matthews / Kassam-Trefethen) |
| spectral differentiation matrix | on N equispaced periodic nodes (N even): D_(jk) = (1/2)*(-1)**(j - k)*cot((j - k)*h/2) for j != k, 0 on the diagonal, h = 2*pi/N |
| convergence of spectral methods | for analytic data the error decays like O(e**(-c*N)) (spectral accuracy); for f in C**m periodic, O(N**(-m)) |
| Gaussian filter for image smoothing | multiply the image spectrum by e**(-sigma**2*\|k\|**2/2); equals convolution with the normalized Gaussian of standard deviation sigma |

Optics, imaging and scattering:

| statement | formula |
|-----------|---------|
| Fraunhofer diffraction | far field (z >> a**2/lambda): U(x, y) proportional to F{t}(f_x = x/(lambda*z), f_y = y/(lambda*z)) with t the aperture transmission; intensity I = \|F{t}\|**2 |
| single slit of width a | I(x) = I0 * sinc**2(pi*a*x/(lambda*z)), sinc(u) = sin(u)/u; first null at x = lambda*z/a |
| double slit width a, separation d | I = I0 * sinc**2(pi*a*x/(lambda*z)) * cos**2(pi*d*x/(lambda*z)) |
| N-slit grating of period d | I = I0 * (single-slit sinc**2 factor) * (sin(N*pi*d*x/(lambda*z))/sin(pi*d*x/(lambda*z)))**2; principal maxima at d*sin(theta) = m*lambda |
| circular aperture of diameter D | Airy pattern I(r) = I0 * (2*J_1(pi*D*r/(lambda*z))/(pi*D*r/(lambda*z)))**2; first dark ring radius r = 1.22*lambda*z/D; angular radius 1.22*lambda/D |
| rectangular aperture a x b | I = I0 * sinc**2(pi*a*x/(lambda*z)) * sinc**2(pi*b*y/(lambda*z)) |
| Gaussian beam focused by a lens (waist w_0 at the lens, focal length f) | focal waist w_f = lambda*f/(pi*w_0) (Fourier transform of a Gaussian is a Gaussian) |
| Fresnel diffraction | U(x, y, z) = (e**(i*k*z)/(i*lambda*z)) * integral U0(xi, eta) * exp(i*k*((x - xi)**2 + (y - eta)**2)/(2*z)) dxi deta = convolution with the Fresnel kernel |
| Fresnel in Fourier form | U = F**(-1)[ F{U0} * H ], H(f_x, f_y) = e**(i*k*z) * exp(-i*pi*lambda*z*(f_x**2 + f_y**2)) (paraxial transfer function) |
| angular spectrum method (exact scalar) | H(f_x, f_y) = exp(i*2*pi*z*sqrt(1/lambda**2 - f_x**2 - f_y**2)); evanescent waves for f_x**2 + f_y**2 > 1/lambda**2 decay as exp(-2*pi*z*sqrt(f**2 - 1/lambda**2)) |
| Fresnel number | N_F = a**2/(lambda*z); N_F << 1 Fraunhofer, N_F ~ 1 Fresnel, N_F >> 1 geometric optics |
| Fourier-transforming property of a thin lens | field in the back focal plane U_f(x, y) = (1/(i*lambda*f)) * F{U_in}(x/(lambda*f), y/(lambda*f)) (input in the front focal plane, up to a constant phase) |
| 4f system (two lenses) | image = F**(-1)[F{input} * P] with P the filter in the Fourier plane (spatial filtering, pupil function); coherent imaging is linear in complex amplitude |
| coherent transfer function | H_c(f_x, f_y) = P(lambda*d_i*f_x, lambda*d_i*f_y) (pupil function scaled by wavelength and image distance); cutoff f_c = NA/lambda |
| incoherent imaging | I_img = I_obj * PSF with PSF = \|h\|**2, h = F**(-1)[P]; optical transfer function OTF = F{PSF}/integral PSF = autocorrelation of the pupil, normalized |
| MTF and cutoff | MTF = \|OTF\| for a diffraction-limited circular pupil: (2/pi)*(arccos(s) - s*sqrt(1 - s**2)), s = f/f_c, f_c = 2*NA/lambda (incoherent cutoff twice the coherent cutoff NA/lambda) |
| Rayleigh and Abbe resolution | Rayleigh criterion 0.61*lambda/NA (Airy first minimum), Abbe limit lambda/(2*NA) (coherent cutoff periodicity lambda/NA for a grating) |
| Strehl ratio | S = \|integral exp(i*phi(x)) P(x) dx\|**2/(integral P)**2 ~ exp(-sigma_phi**2) (Marechal approximation, sigma_phi rms wavefront error in radians) |
| defocus and aberrations | pupil P(x) * exp(i*2*pi*W(x)/lambda); PSF = \|F{P e**(i*2*pi*W/lambda)}\|**2; Zernike polynomials describe W |
| Talbot effect | a grating of period p reimages itself at z_T = 2*p**2/lambda (Talbot distance) and half-period shifted copies at z_T/2 |
| optical hologram and off-axis reconstruction | hologram I = \|R + O\|**2; the spectrum has three lobes (DC, +1, -1) separated by the carrier frequency; filter and inverse transform recovers O |
| space-bandwidth product | SBP = (extent) x (bandwidth) ~ number of resolvable points; the Fourier plane sampling interval is lambda*z/(N*dx) |
| X-ray / electron scattering in the Born approximation | scattered amplitude proportional to the Fourier transform of the scattering potential at the momentum transfer q = k' - k, \|q\| = (4*pi/lambda)*sin(theta); I(q) = \|F(q)\|**2 |
| SAXS: Guinier approximation | I(q) = I(0) * exp(-q**2*R_g**2/3) for q*R_g < 1.3; R_g the radius of gyration |
| SAXS: Porod law | I(q) ~ 2*pi*(Delta_rho)**2*S/V * q**(-4) for sharp interfaces at large q |
| SAXS: form factor of a homogeneous sphere radius R | F(q) = 3*(sin(q*R) - q*R*cos(q*R))/(q*R)**3 (normalized ball transform); I(q) = F**2 |
| Debye scattering formula | I(q) = sum_i sum_j f_i f_j sin(q*r_ij)/(q*r_ij) (orientationally averaged, atoms i, j with separation r_ij) |
| crystal structure factor | F(hkl) = sum_j f_j * exp(2*pi*i*(h*x_j + k*y_j + l*z_j)) (crystallographic sign convention, fractional coordinates) |
| electron density from structure factors | rho(x, y, z) = (1/V) * sum_(hkl) F(hkl) * exp(-2*pi*i*(h*x + k*y + l*z)) |
| Friedel's law | rho real implies F(-h, -k, -l) = conj(F(h, k, l)); \|F\| centrosymmetric even |
| Patterson function | P(u) = (1/V) * sum_(hkl) \|F(hkl)\|**2 * exp(-2*pi*i*(h*u + k*v + l*w)) = autocorrelation of rho; peaks at interatomic vectors; phase information discarded |
| phase problem | detectors measure \|F\|**2 only; direct methods (Sayre equation, tangent formula), Patterson/heavy-atom, molecular replacement and iterative projection algorithms recover phases |
| Bragg's law and Laue condition | 2*d*sin(theta) = n*lambda; reciprocal lattice vector G: k' - k = G (Laue); a_i . b_j = 2*pi*delta_ij in physics convention (no 2*pi in crystallographic convention) |
| fcc / bcc extinction rules | fcc: reflections only if h, k, l are all even or all odd; bcc: only if h + k + l is even (structure-factor sums over basis atoms vanish otherwise) |
| Debye-Waller factor | scattering factor multiplied by exp(-B*(sin(theta)/lambda)**2) = exp(-8*pi**2*<u**2>*(sin(theta)/lambda)**2), B the temperature factor |
| NMR: free induction decay | s(t) = sum_j A_j * e**(i*w_j*t) * e**(-t/T2_j); FT gives Lorentzian lines with half-width 1/T2 (angular) and full width at half maximum 1/(pi*T2) hertz |
| NMR: Lorentzian line shapes | complex Lorentzian 1/(1/T2 + i*(w - w0)): absorption T2/(1 + (w - w0)**2*T2**2), dispersion -(w - w0)*T2**2/(1 + (w - w0)**2*T2**2); phase correction by e**(i*phi) |
| NMR: apodization and zero filling | exponential multiplication e**(-lb*pi*t) broadens lines by lb hertz and trades resolution for SNR; zero filling interpolates the spectrum; spectral width = 1/dwell time (quadrature detection) |
| 2D NMR | S(t1, t2) -> double Fourier transform to S(w1, w2); frequency discrimination by States or TPPI; Nyquist per dimension set by the increment t1 spacing |
| MRI: k-space signal | s(k) = integral rho(r) * exp(-2*pi*i*k.r) d**3 r with k(t) = (gamma/(2*pi)) * integral(0..t) G(t') dt'; image rho = IFFT of s |
| MRI: field of view and resolution | FOV = 1/delta_k; pixel size delta_x = FOV/N = 1/(2*k_max) for N samples over [-k_max, k_max); aliasing (wrap-around) when the object exceeds the FOV |
| MRI: partial Fourier and Hermitian symmetry | real rho gives s(-k) = conj(s(k)); half-Fourier (homodyne) acquires about 55 to 62 percent of k-space and recovers the rest by conjugate symmetry with phase correction |
| MRI: parallel imaging | SENSE unfolds aliased images using coil sensitivities (linear system per pixel); GRAPPA interpolates missing k-space lines with learned kernels; acceleration factor R limited by the geometry factor g |
| MRI: Gibbs ringing | truncation of k-space produces sinc ringing at edges (9 percent overshoot); reduce with Hamming/Hann filtering at the cost of resolution |


Quantum mechanics and field theory in momentum space:

| statement | formula |
|-----------|---------|
| momentum-space wavefunction | psi_tilde(p) = (2*pi*hbar)**(-1/2) * integral psi(x) e**(-i*p*x/hbar) dx; inverse psi(x) = (2*pi*hbar)**(-1/2) * integral psi_tilde(p) e**(i*p*x/hbar) dp; unitary: integral \|psi\|**2 dx = integral \|psi_tilde\|**2 dp |
| position and momentum eigenstates | <x\|p> = (2*pi*hbar)**(-1/2) * e**(i*p*x/hbar); <p\|p'> = delta(p - p'); <x\|x'> = delta(x - x') |
| momentum operator | p = -i*hbar*d/dx in position space; p = multiplication in momentum space; x = i*hbar*d/dp in momentum space |
| Heisenberg uncertainty | sigma_x * sigma_p >= hbar/2, equality for the Gaussian psi(x) ~ e**(-x**2/(4*sigma**2)) with sigma_p = hbar/(2*sigma) |
| free-particle propagation | psi_tilde(p, t) = psi_tilde(p, 0) * e**(-i*p**2*t/(2*m*hbar)); psi(x, t) = integral K(x - y, t) psi(y, 0) dy with K = sqrt(m/(2*pi*i*hbar*t)) * e**(i*m*x**2/(2*hbar*t)) |
| Gaussian wave packet spreading | sigma(t) = sigma_0 * sqrt(1 + (hbar*t/(2*m*sigma_0**2))**2) (position width), momentum width constant |
| harmonic oscillator | energy eigenfunctions are Hermite functions, which are eigenfunctions of the Fourier transform: psi_n_tilde(p) = (-i)**n * psi_n(p) in units m*omega/hbar = 1 |
| hydrogen ground state in momentum space | psi_tilde(p) = (2*sqrt(2)/pi) * (a0/hbar)**(3/2) / (1 + a0**2*p**2/hbar**2)**2 (Fock; normalized in d**3 p); momentum density ~ (1 + a0**2*p**2/hbar**2)**(-4) |
| Bloch theorem | psi_k(x) = e**(i*k*x) u_k(x) with u periodic: u_k(x) = sum_G c_(k+G) e**(i*G*x) over reciprocal lattice vectors G; plane-wave basis for band structure |
| Brillouin zone and band structure | crystal momentum k defined modulo reciprocal lattice vectors; E_n(k) periodic in k; free-electron bands E = hbar**2*(k + G)**2/(2*m) |
| Born approximation scattering amplitude | f(theta) = -(m/(2*pi*hbar**2)) * integral V(r) e**(-i*q.r) d**3 r = -(m/(2*pi*hbar**2)) * V_tilde(q), q = k' - k, \|q\| = 2*k*sin(theta/2) |
| Born approximation for the Yukawa potential V = g*e**(-mu*r)/r | f = -2*m*g/(hbar**2*(q**2 + mu**2)); dsigma/dOmega = (2*m*g/hbar**2)**2/(q**2 + mu**2)**2 |
| Rutherford scattering (mu -> 0, Gaussian units, charges Z*e and Z'*e) | dsigma/dOmega = (Z*Z'*e**2/(4*E))**2 / sin**4(theta/2) with E the kinetic energy (the Born result equals the classical one) |
| partial-wave expansion | f(theta) = sum_l (2*l + 1) * (e**(2*i*delta_l) - 1)/(2*i*k) * P_l(cos(theta)); optical theorem sigma_tot = (4*pi/k) * Im f(0) |
| Fermi's golden rule | transition rate Gamma = (2*pi/hbar) * \|<f\|V\|i>\|**2 * rho(E_f), with <f\|V\|i> a Fourier transform of the interaction matrix element for plane waves |
| Wigner function | W(x, p) = (1/(pi*hbar)) * integral psi*(x + y) psi(x - y) e**(2*i*p*y/hbar) dy; marginals integral W dp = \|psi(x)\|**2, integral W dx = \|psi_tilde(p)\|**2 |
| Feynman propagator for a scalar field | integral d**4p/(2*pi)**4 * i/(p**2 - m**2 + i*eps) * e**(-i*p.x) = <0\|T phi(x) phi(0)\|0> |
| Coulomb potential from the photon propagator | static potential V(r) = integral d**3q/(2*pi)**3 * (e**2/q**2) e**(i*q.r) = e**2/(4*pi*r) (Heaviside-Lorentz units) |
| Yukawa potential from a massive exchange boson | integral d**3q/(2*pi)**3 * g**2/(q**2 + mu**2) e**(i*q.r) = g**2*e**(-mu*r)/(4*pi*r), range 1/mu |
| mode expansion of a free scalar field | phi(x) = integral d**3p/((2*pi)**3*sqrt(2*omega_p)) * (a_p e**(i*p.x) + a_p^dagger e**(-i*p.x)), omega_p = sqrt(p**2 + m**2) |
| structure factor of a liquid and pair correlation | S(q) = 1 + rho * integral (g(r) - 1) e**(-i*q.r) d**3 r; measured in neutron or X-ray diffraction |
| quantum Fourier transform and phase estimation | QFT\|j> = N**(-1/2) * sum_k e**(2*pi*i*j*k/N) \|k>; phase estimation reads the eigenphase of a unitary from the QFT of the counting register; Shor's algorithm finds periods of modular exponentiation via QFT |

Machine learning and signal-processing bridges:

| topic | Fourier statement |
|-------|-------------------|
| Bochner and random Fourier features (Rahimi-Recht) | shift-invariant kernel k(x - y) = integral p(w) e**(i*w.(x - y)) dw; features z(x) = sqrt(2/D) * (cos(w_j.x + b_j))_(j=1..D), w_j ~ p, b_j ~ Uniform[0, 2*pi]: E[z(x).z(y)] = k(x - y) |
| Gaussian kernel exp(-\|\|x - y\|\|**2/(2*sigma**2)) | spectral density p(w) = N(0, sigma**(-2) I) |
| Laplace kernel exp(-\|\|x - y\|\|_1/sigma) | product of Cauchy densities (spectral measure of the Laplace kernel) |
| Matern kernel with smoothness nu | spectral density proportional to (2*nu/ell**2 + \|\|w\|\|**2)**(-(nu + d/2)): multivariate Student-t |
| random Fourier feature approximation error | sup over a compact set of diameter R of \|z(x).z(y) - k(x - y)\| <= eps holds with D = O((d/eps**2)*log(sigma_p*R/eps)) features with high probability |
| orthogonal random features and Fastfood | replace the Gaussian matrix by S*H*G*Pi*H*B (Hadamard H, diagonal Gaussian G, permutation Pi, signs B, scaling S): O(D*log d) time and O(D) memory |
| positive random features (Performer) | softmax kernel exp(q.k) = E_(w~N(0, I)) [exp(w.q - \|\|q\|\|**2/2) * exp(w.k - \|\|k\|\|**2/2)] gives linear-time attention; FAVOR+ uses orthogonal random projections |
| Fourier neural operator (FNO) | v_(t+1)(x) = sigma(W*v_t(x) + F**(-1)(R * F v_t)(x)), R a learned complex multiplier on the lowest k_max Fourier modes per channel; layer cost O(N log N) per channel pair via FFT (Li et al.) |
| adaptive Fourier neural operator (AFNO) and global filter networks | token mixing by multiplication in the 2D Fourier domain with learned filters: O(N log N) mixing instead of O(N**2) attention |
| FNet | replaces self-attention by a parameter-free 2D DFT (sequence and hidden dimensions, real part kept); about 80 percent faster training on GPUs while retaining roughly 92 to 97 percent of BERT accuracy on GLUE |
| sinusoidal positional encoding (Transformer) | PE(pos, 2*i) = sin(pos/10000**(2*i/d)), PE(pos, 2*i + 1) = cos(pos/10000**(2*i/d)); PE(pos + k) is a rotation (linear function) of PE(pos) in every sin-cos pair: [cos(w*k), sin(w*k); -sin(w*k), cos(w*k)] |
| rotary position embedding (RoPE) | rotates query/key pairs by angle pos*theta_i, theta_i = 10000**(-2*i/d): the inner product depends only on the relative position through e**(i*theta*(m - n)) |
| Fourier feature mapping for coordinate networks (Tancik et al.) | gamma(v) = (cos(2*pi*B*v), sin(2*pi*B*v)), rows of B ~ N(0, sigma**2); the NTK becomes stationary with tunable bandwidth, overcoming spectral bias |
| NeRF positional encoding | gamma(p) = (sin(2**0*pi*p), cos(2**0*pi*p), ..., sin(2**(L-1)*pi*p), cos(2**(L-1)*pi*p)) per coordinate, L = 10 for position and L = 4 for direction in the original paper |
| SIREN | sin activation with w0 = 30 in the first layer; derivatives of sin networks are sin networks, representing signals and their derivatives with high-frequency detail |
| spectral bias (frequency principle) | gradient-trained networks fit low-frequency components of the target first (Rahaman et al., Xu et al.); ReLU network Fourier spectrum decays like \|k\|**(-(d + 1)) |
| NTK eigenfunctions on the sphere or torus | spherical harmonics / Fourier modes diagonalize a rotation-invariant NTK; the eigenvalue decays polynomially with frequency, so high frequencies are learned slowly |
| spectral normalization (Miyato et al.) | W / sigma(W) with sigma(W) the largest singular value (power iteration), enforcing 1-Lipschitz layers |
| singular values of convolution layers (Sedghi-Gupta-Long) | for circular convolution with an n x n input, c_in channels and kernel K, the singular values are the union of the singular values of the c_out x c_in matrices FFT2(K)[u, v], one per frequency (u, v) |
| FFT convolution in CNNs | convolution of N inputs with a kernel of size K costs O(N*K) directly and O(N log N) via FFT; FFT wins for large K (about K >= 15 to 50 in practice), Winograd for small K |
| long-convolution sequence models (S4, Hyena) | y = h * u with a kernel h of length L: computed by FFT in O(L log L): y = IFFT(FFT(h, 2L) * FFT(u, 2L)) truncated to L; S4 generates h from a structured state-space model (HiPPO initialization, Cauchy-kernel evaluation of the transfer function) |
| Hyena operator | order-N recurrence of long convolutions with implicitly parameterized filters (small MLP of sin features) and elementwise gating, subquadratic O(N*L*log L) |
| FlashFFTConv | fused FFT convolution via Monarch decomposition to use tensor cores; kernel fusion hides the memory traffic of the 3 FFTs |
| Fourier loss and frequency-aware losses | focal frequency loss, spectral loss on log-magnitude of STFT (multi-resolution STFT loss) used in audio synthesis; Parseval: L2 in time equals L2 in frequency |
| upsampling artifacts in generative models | transposed convolutions and nearest-neighbour upsampling create periodic spectral replicas; spectral discrepancies reveal GAN images (Durall et al.) |
| mel spectrogram and MFCC | mel(f) = 2595*log10(1 + f/700); mel filterbank applied to \|STFT\|**2; MFCC = DCT-II of the log mel energies (keep first 13 coefficients) |
| Griffin-Lim phase reconstruction | iterate X_(k+1) = P_C(P_A(X_k)) with P_A imposing the measured STFT magnitude and P_C projecting onto consistent STFTs (STFT of ISTFT); converges to a local minimum of the spectral convergence error |
| JPEG compression | 8 x 8 block DCT-II, quantization of coefficients with a perceptual table, zigzag and entropy coding; energy compaction of DCT approximates the Karhunen-Loeve transform for Markov-1 images |
| graph Fourier transform | for a graph Laplacian L = U*Lambda*U^T: x_hat = U^T*x, filters g(Lambda) in the spectral domain; ChebNet approximates g(L) by Chebyshev polynomials of L to avoid the eigen-decomposition |
| grokking of modular addition | small transformers trained on (a + b) mod p learn embeddings of sin/cos at a few key frequencies and compute the answer by trigonometric identities, a discrete Fourier multiplication algorithm (Nanda et al.) |
| Autoformer / FEDformer | autocorrelation computed by FFT through the Wiener-Khinchin theorem: R(tau) = IFFT(\|FFT(x)\|**2); FEDformer attends in a random subset of Fourier modes |
| low-degree Fourier concentration in learning | LMN: functions computed by AC0 circuits are learnable from random examples in quasi-polynomial time by estimating low-degree Fourier coefficients; parities have all weight on a single high-degree coefficient and are hard for gradient methods |
| randomized smoothing and Fourier analysis of certified robustness | smoothing by Gaussian noise multiplies the spectrum by e**(-sigma**2*\|\|w\|\|**2/2) and suppresses high-frequency (adversarial) components |
| diffusion models in the frequency domain | forward noise adds white Gaussian noise (flat spectrum) while natural images have 1/\|\|k\|\|**2 power spectra, so high frequencies are destroyed first (spectral autoregression view of diffusion) |
| power spectrum of natural images | S(k) ~ 1/\|\|k\|\|**alpha with alpha ~ 2 (scale invariance); phase carries most perceptual structure (phase swap experiment) |

==================== FALLBACK AND APPROXIMATION METHODS: FOURIER ====================


Fourier Fallback Diagnosis - Choosing a Method When No Catalog Row Applies:
Fourier diagnosis step 1 table lookup first: try linearity, shift, scaling, modulation, differentiation, convolution, Parseval, Poisson and the Gaussian/rect/sinc/exp(-a\|x\|)/sech rows; if f is a finite sum or product of catalog rows use those; only when no reduction exists move to the ladder below.
Fourier diagnosis step 2 decay test: if f in L1 and smooth the integral converges absolutely and trapezoid-FFT is spectrally accurate; if f ~ x**(-p) with 0<p<=1 (conditionally convergent, e.g. sin(x)/x) use oscillatory-tail methods (Longman, Ooura-Mori, epsilon); if f is a polynomial/power growth or non-decaying use distributional methods (regularization, Abel summation).
Fourier diagnosis step 3 smoothness test: decay of F(w) is set by the least smooth point of f: a jump gives O(1/w), a kink O(1/w**2), a singularity \|x-x0\|**a gives O(w**(-a-1)), analytic in a strip of half-width s gives O(exp(-s*w)); use this to choose h (aliasing) and the window length (leakage) before computing anything.
Fourier diagnosis step 4 oscillation test: a phase f(x)*e**(i*g(x)) with g' large over the range means the integrand has about (g(b)-g(a))/(2*pi) cycles; with more than about 10 cycles use Filon, Levin or steepest descent (cost independent of frequency) instead of any rule that needs several points per cycle.
Fourier diagnosis step 5 data test: uniformly sampled -> FFT with windowing; non-uniform -> NUFFT, gridding or Lomb-Scargle; noisy -> Wiener, multitaper, regularized deconvolution; compressively sampled -> L1 recovery; analytic f known only through values -> exponential-sum fits (Prony, ESPRIT, AAA).
Fourier diagnosis step 6 dimension test: d=1 any method; d=2,3 radial symmetry reduces to a Hankel transform (QDHT, Ogata, FFTLog); general d with d>=4 use FFT grids at cost O(N**d log N) only while N**d fits memory, otherwise sparse grids, Monte Carlo with importance sampling on the frequency or lattice rules (see Fourier Quadrature Higher Dimension).
Fourier fallback accuracy ladder: closed form (exact) > Poisson-summation-corrected trapezoid on analytic f (error exp(-2*pi*s/h)) > Filon/Levin/steepest descent (error improves with w) > Gauss-Kronrod with oscillation handling (needs several points per cycle) > Monte Carlo (error N**(-1/2)); choose the first rung whose hypotheses hold, and always confirm with a second independent method at one frequency.
Fourier a posteriori test set: (a) Parseval ratio sum\|F\|**2 dw/2pi versus sum\|f\|**2 dx, (b) inverse round trip error, (c) h and 2h comparison (error of the finer is about the difference divided by 2**p-1 for order p), (d) evaluate at w=0 where F(0)=integral f, (e) check Hermitian symmetry F(-w)=conj(F(w)) for real f, (f) compare against the asymptotic series at the largest frequencies.

Oscillatory Quadrature of the Fourier Integral (Filon, Levin, Hermite-Filon):
Filon quadrature (classical): for I = integral(a..b) f(x)*e**(i*w*x) dx replace f by a piecewise polynomial interpolant (linear: Filon-trapezoid, quadratic: Filon-Simpson) and integrate the product exactly with closed-form moments; error is O(h**2) (linear) or O(h**4) (quadratic) times f'' or f'''' and does not grow with w, whereas Simpson on the full integrand needs h*w << 1; checked: for integral(0..1) e**x*sin(200x), N=10 Filon-linear error 1e-6 versus Simpson error 4e-2.
Filon failure mode cancellation: the moments of e**(i*w*x) over a cell contain terms like (1-cos(w*h))/w and (sin(w*h)-w*h*cos(w*h))/w**2; for w*h < about 0.1 these cancel catastrophically (relative error eps/(w*h)**3) so switch to the Taylor series of the moments for small w*h; this is the standard safeguard in every Filon code.
Filon-Clenshaw-Curtis (Piessens-Poleunis, QUADPACK QAWO idea): approximate f on a panel by a degree-N Chebyshev interpolant in O(N log N), obtain the modified moments integral T_k(x) e**(i*w*x) dx by a three-term recurrence solved with Oliver's backward algorithm or the Gentleman form; for analytic f the error decays geometrically in N, independent of w; cost O(N log N + N) per panel; fails when f has a singularity close to the panel (bisect adaptively, estimate error by comparing N and N/2).
Filon-type method with endpoint derivatives (Iserles-Norsett): replace f by its Hermite interpolant matching the values of f and of its first s-1 derivatives at each endpoint; the quadrature is exact moments of e**(i*w*x) against a polynomial and its error is O(w**(-s-1)) for fixed f, so accuracy improves as w grows (an asymptotic method); cost O(s**2) per integral regardless of w; unusable when derivatives of f at the ends are unavailable (use finite differences only for small s).
Filon-type with interior nodes at orthogonal-polynomial zeros (Iserles-Norsett, Gauss-Filon style): choosing interior nodes as zeros of the orthogonal polynomial for the moment functional raises the order of the w-asymptotic error beyond that of endpoint-only nodes (textbook statement, order not machine-checked here); the moments for general weights must be computed by Chebyshev modified-moment recurrences.
Levin collocation method: seek p with p'(x) + i*w*g'(x)*p(x) = f(x) so that integral f*e**(i*w*g) = [p*e**(i*w*g)] from a to b; collocate p as a polynomial of degree n-1 at n points (for g(x)=x the linear system is well conditioned for Chebyshev points); error spectral for analytic f and independent of w; cost O(n**3) per panel, n of order 8 to 30; failure mode: a stationary point g'=0 inside the interval makes the system singular and the accuracy collapses (use Olver's GMRES variant or steepest descent).
Levin-type with stationary points (Olver, Evans-Webster): treat the collocation system with a basis that is not polynomials, or use a Levin method after splitting the interval at the stationary points x0 so that on each side g' does not vanish; the contribution of the stationary point is O(w**(-1/2)) and must be integrated with the substitution g(x)-g(x0)=t**2.
Levin method for oscillatory vector systems (Olver 2006): the integral integral f(x)^T * exp(i*w*G(x)) dx for a vector of oscillators (Bessel, Airy) is reduced to the ODE system y' + A(x) y = f(x), solved by collocation; applies to J_nu(w*x) and Airy products; requires the oscillator to satisfy a linear ODE with rational coefficients.
Bessel-type oscillatory quadrature (Hankel-type integrals): integral f(x) J_nu(w*x) dx has the tail J_nu(z) ~ sqrt(2/(pi*z))*cos(z-nu*pi/2-pi/4) so use the Hankel splitting into H1 and H2 pieces, then complex-contour or Levin treatment of each; fixed-quadrature alternative Ogata (zeros of J_nu); see Hankel Reduction and Fourier-Bessel and Ogata Quadrature below.
Stationary-phase aware panel splitting: for integral f(x)*e**(i*w*g(x)) dx split at every zero of g'(x); on panels without stationary points use Filon or Levin, on the stationary-point panel use the quadratic substitution or steepest descent; saves a factor of order w**(1/2) in work over uniform subdivision.
Gauss-Kronrod for oscillatory integrands: adaptive G7K15 on a panel resolves about 2 cycles per 15 points, so the work is proportional to the number of cycles and the achievable accuracy is limited by cancellation (the sum of absolute terms divided by \|I\|); use QAWO-type Clenshaw-Curtis weights for fixed w and QAGS with extrapolation only when the integrand has endpoint singularities; failure: reported error estimate is unreliable when two Kronrod rules agree by accident on a periodic integrand.
Extrapolation of the cell-sum (Sidi, Levin u, Wynn epsilon): integrate between consecutive zeros or half-periods, giving an alternating series sum a_k whose partial sums are accelerated by the Levin u transform or the Wynn epsilon algorithm; for non-alternating monotone series use the Sidi mW transformation; accuracy of 10 to 14 digits from 10 to 30 cells for f algebraic at infinity; failure: f with its own oscillation incommensurate with e**(i*w*x) (use the generalized W transformation with the right sign pattern).
Longman method (1956): sum of integrals over half periods of sin or cos with the Euler transformation on the alternating series; equivalent to a one-parameter extrapolation; adequate for f smooth and monotone at infinity; error control: stop when two successive Euler orders agree; breaks when f has sign changes or logarithmic singularities in the tail.
Ooura-Mori double-exponential formula for integral(0..inf) f(x)*sin(w*x) dx: substitute x = (pi/(w*h))*phi(t) with phi(t) = t/(1-exp(-2t-alpha*(1-exp(-t))-beta*(exp(t)-1))) (double-exponential decay of nodes onto zeros of the sine); sum h*f(x_k)*sin(w*x_k)*(pi/(w*h))*phi'(k*h) and the nodes cluster toward the zeros so that the tail is decimated; error exp(-c*N/log N); cost N of order 20 to 100 evaluations independent of w; valid when f is analytic and of at most algebraic growth in a sector; fails if f has singularities near the positive real axis.
Ogata quadrature (2005, Hankel and sine/cosine type): integral(0..inf) f(x)*J_nu(x) dx ~ pi*sum_k w_nu(k)*f(pi*psi(h*xi_nu(k))/h)*J_nu(pi*psi(h*xi_nu(k))/h)*psi'(h*xi_nu(k)) with xi_nu(k) = j_nu(k)/pi (zeros of J_nu) and psi(t) = t*tanh((pi/2)*sinh t); a few dozen nodes give 10 to 15 digits when f is analytic in a sector; h controls the discretization error and the node count is N~ 1/h.
Sinc-quadrature (Stenger) for Fourier integrals on the real line: with f analytic in a strip of half-width d, the trapezoid rule with step h achieves error of order exp(-2*pi*d/h) and, after a conformal map to the line, exp(-c*sqrt(N)) for endpoint-singular integrands; combined with Poisson summation this is the theory behind spectrally accurate FFT approximations of F(w).
Contour deformation (numerical steepest descent, Huybrechs-Vandewalle): for f analytic, deform [a,b] to the steepest-descent paths h_a, h_b from the endpoints and h_x0 from each stationary point where Im(g) is constant and Re(i*g) decays exponentially; integrate each path with Gauss-Laguerre or generalized Gauss-Laguerre rules; the error decreases as w grows (about w**(-(2n+1)) for n points on endpoint paths; textbook statement, unchecked) and the cost is independent of w; requires analytic continuation of f and fails near poles or branch cuts crossing the deformed path (add residue or branch-cut integrals).
Steepest-descent for an F(w) with exponential-type f: if f(x)=exp(-q(x)) with q polynomial then F(w) is an Airy-type or Pearcey-type integral; use the saddle points of q(x)+i*w*x (solutions of q'(x) = -i*w) and the connection coefficients for the Stokes sectors; the number of contributing saddles changes across Stokes lines and the omitted saddle produces the exponentially small terms.
Pole and branch-cut capture: when deforming the Fourier contour to the upper (lower) half-plane for w>0 (w<0) include residues at poles of f(z): F(w) = 2*pi*i*sum Res(f(z)*e**(-i*w*z)) in the lower half-plane for w>0 when f decays; for branch cuts add the discontinuity integral along the cut, evaluated by Gauss-Laguerre in the imaginary variable; Jordan lemma requires \|f(z)\| -> 0 on the large arc.
Fourier of piecewise-analytic f: split at breakpoints, use the exact-moment recursion F(w) = sum_j [f(x_j-) - f(x_j+)] e**(-i*w*x_j)/(i*w) + (1/(i*w)) * FT(f'): each integration by parts adds a power of 1/w and the boundary terms are exactly the jumps of f and of its derivatives; truncating after m terms gives an asymptotic series with error O(w**(-m-1)) times the m-th jump magnitude; this is the cheapest accurate method for large w.
Weakly singular endpoint integrands integral(0..1) x**a*f(x)*e**(i*w*x) dx, a>-1: use generalized Gauss-Jacobi rules, or the incomplete-gamma expansion f(x) = sum c_k x**k giving sum c_k * gamma-type moments integral(0..1) x**(a+k) e**(i*w*x) dx = incomplete gamma Gamma(a+k+1, -i*w)*(-i*w)**(-(a+k+1)) (lower incomplete); error geometric in the number of terms when f is entire and w*R<1; for large w use the asymptotic expansion in 1/w.
Cauchy principal value Fourier integral (f with a pole on the real axis): PV integral f(x) e**(-i*w*x) dx = limit of the symmetric exclusion; compute by subtracting the singular part: integral (f(x)-r/(x-x0))*e**(-i*w*x) dx + r*PV integral e**(-i*w*x)/(x-x0) dx and the second integral equals -i*pi*sign(w)*r*e**(-i*w*x0) in the PV sense; the regular remainder is computed by any oscillatory rule.
Hadamard finite part Fourier integral (strong singularity 1/(x-x0)**2): FP value equals the derivative of the PV integral with respect to x0 and the transform of the generalized function pf 1/x**2 is -pi*\|w\|; compute by Taylor subtraction of the first two terms of f at x0 and add the exact FP of the model piece; the FP value is not the limit of symmetric cutoffs and differs from it by the term 2*f(x0)/eps that is dropped.
Logarithmic endpoint singularity ( log(x) factor ): use the generalized Gauss rule of Kolm-Rokhlin or Gauss with logarithmic weight; Filon-type extension with moments integral x**k*log(x)*e**(i*w*x) dx obtained by differentiating the gamma-type moment with respect to the exponent; the double exponential substitution x = exp(pi/2*sinh t) (Takahasi-Mori) also handles it at 10 to 12 digits.

FFT-Based Approximation of the Fourier Transform (Aliasing, Leakage, Windows):
Poisson aliasing law: the trapezoid sum h*sum_k f(k*h)*e**(-i*w*k*h) equals sum_m F(w+2*pi*m/h) so the error of the discrete approximation to F(w) is the aliased sum over m != 0; for f analytic in a strip \|Im x\| < s it is of order exp(-2*pi*s/h); checked: f=exp(-x**2/2), w=1, h=1 gives error 2e-6, h=0.5 gives 2e-16 (consistent with exp(-(2*pi/h-w)**2/2) in Gaussian units).
Aliasing remedy rule: choose h so that \|F(w)\| < tol for all \|w\| >= pi/h - w_max (alias-free band); for f with unknown decay estimate F's decay from successive halvings of h and stop when the spectrum at the Nyquist edge is under tol relative to its peak.
Truncation (window) error law: truncating f to \|x\| <= L adds an error equal to the tail transform; for f ~ 1/(1+x**2) the error at frequency w is about (1/(w*L**2))*sin(w*L) (checked: w=2, L=10, 40, 160 gives 8.6e-3, 6.2e-4, 1.7e-5, a decay near L**(-2)), so slowly decaying tails need either a tail correction (asymptotic integral) or a much longer window than the main lobe suggests.
Leakage law: a rectangular window of length T convolves F with a Dirichlet kernel of main-lobe width 4*pi/T and sidelobes decaying 6 dB per octave with first sidelobe -13.3 dB; leakage error is O(1/(T*\|w-w0\|)) from a distant line at w0; any smooth taper changes this to O(1/(T*\|w-w0\|)**(k+1)) for taper smoothness k.
Window table with measured constants: rectangular first sidelobe -13 dB, equivalent noise bandwidth (ENBW) 1.00 bin, null-to-null main lobe 2 bins; Hann -31.5 dB, ENBW 1.50, main lobe 4; Hamming -43 dB, ENBW 1.36, main lobe 4; Blackman -58 dB, ENBW 1.73, main lobe 6; Blackman-Harris four-term -92 dB, ENBW 2.00, main lobe 8; Kaiser(beta) sidelobe about -20*log10 of a function of beta with beta=8.6 giving about -90 dB; choose by required dynamic range versus resolution.
Zero-padding law: padding the data from N to M samples evaluates the same band-limited DTFT on a finer grid dw = 2*pi/(M*h) (sinc interpolation of the spectrum) and does not add information or resolution; use it to locate peaks (parabolic interpolation of the log magnitude gives frequency error of order 0.01 bin for a Hann window and 20 dB signal-to-noise) and to make the circular convolution linear, not to separate close lines.
Resolution criterion: two lines are separable when their spacing exceeds about the main-lobe half-width (1 bin for the rectangular window, 2 bins for Hann) and have amplitude ratio within the sidelobe level; below that use parametric estimators (Prony, MUSIC, ESPRIT, matrix pencil) which achieve resolution beyond 1/T at SNR cost (Cramer-Rao bound scale 1/(T*sqrt(SNR))).
Centered data and phase rule: compute F(w) = e**(-i*w*x0)*h*sum f(x0+k*h)*e**(-i*w*k*h) and apply fftshift/ifftshift consistently; a wrong origin multiplies the spectrum by a linear phase e**(i*w*delta) and is the most frequent bug; verify by checking that the transform of an even function is real.
Scaling to physical units: F(w_k) with w_k = 2*pi*k/(N*h) is approximated by h*e**(-i*w_k*x_0)*FFT(f)[k]; the factor h turns the sum into an integral and forgetting it changes the amplitude by exactly 1/h; Parseval check: sum\|F\|**2*dw/(2*pi) equals sum\|f\|**2*h to the aliasing error.
Double sampling of derivatives for non-periodic data: when f is not periodic on the window the end jump makes the spectrum decay as 1/w (checked by Gibbs) and the FFT result has O(h) error per the Euler-Maclaurin term (f(b)-f(a))/2 at the ends; remedies are tapering, the endpoint-corrected trapezoid, Fourier continuation, or the Chebyshev/Filon route.
Euler-Maclaurin endpoint correction of the FFT-trapezoid: for non-periodic smooth g(x)=f(x)*e**(-i*w*x) the trapezoid error is h**2/12*(g'(b)-g'(a)) - h**4/720*(g'''(b)-g'''(a)) plus higher odd-derivative terms; subtracting the first m terms using derivatives of f at the ends (known analytically or by Richardson) gives error O(h**(2m+2)); cost O(m) extra per frequency (with g' = (f' - i*w*f)*e**(-i*w*x) so the corrections are O(w**2*h**2) and need w*h < 1).
Dahlquist-Gragg style corrected trapezoid (Gregory-type end weights for FFT use): modify the first and last p weights of the trapezoid by the Gregory coefficients (1/2, 1/12, 1/24, 19/720, 3/160 for the first five) so the rule has order p+1 for non-periodic f, without derivative information; the corrected sum is the FFT of weighted data plus O(p) end terms evaluated directly at each frequency, giving O(N log N + p*N).
Kapur-Rokhlin and Alpert end corrections: for integrands with endpoint singularities x**a (non-integer a) the trapezoid has error O(h**(a+1)); Alpert hybrid rules replace the end weights and nodes with tabulated values and recover order 2*m while keeping the central uniform grid so that the FFT still applies; coefficients are tabulated per a and order, not derivable in a line.
Fourier continuation (Bruno-Lyon FC-Gram, Huybrechs): extend a non-periodic function smoothly to a periodic one on a larger interval with a precomputed Gram polynomial blend, then FFT; achieves spectral accuracy at cost O(N log N) with a constant overhead of about 1.2 to 2 in length; the continuation is non-unique and error depends on the extension length and on the number of Gram points (about 5 to 8).
Fourier extension (Boyd, Huybrechs-Adcock-Hansen): approximate f on [-1,1] by a Fourier series on [-T,T], T>1, via least squares; the system is ill-conditioned (condition about exp(c*N)) but regularization by truncated SVD at tolerance eps gives a stable approximation with error about eps and a rate exp(-c*N) for analytic f; cost O(N**2 log N) with the fast algorithm of Matthysen-Huybrechs.
Gibbs phenomenon law: the partial Fourier sum near a jump overshoots by the constant (Si(pi)/pi-1/2) = 0.0895 of the jump height and the width of the overshoot shrinks like 1/N but its height does not; the same applies to sampled-FFT reconstructions of discontinuous f; verify by computing Si(pi) = 1.8519.
Lanczos sigma filter: multiply the k-th coefficient by sinc(k/(N+1)) = sin(pi*k/(N+1))/(pi*k/(N+1)); reduces the Gibbs overshoot to about 1.2 percent of the jump at cost of broadening the transition to about 2*pi/N; equivalent to averaging the partial sum over a window of width 2*pi/N; convergence is O(1/N) near the jump and spectral away from it only for smoother filters.
Fejer (Cesaro) mean: the sigma_N partial sum with coefficients (1-\|k\|/(N+1)) has a nonnegative kernel (Fejer kernel) so it never overshoots and converges uniformly for continuous f; the penalty is rate O(1/N) even for smooth f (saturation); use it for positivity (probability density, power spectrum) not for accuracy.
Jackson and Vandeven filters: Jackson kernel (nonnegative, order O(1/N**2) for Lipschitz f) and the exponential filter sigma(eta) = exp(-alpha*eta**p), eta=k/N, alpha=-ln(eps_machine)=36 for double precision, with p>=2 even integer (Vandeven theory: error exp(-c*N*dist) away from the jump for filter order p proportional to sqrt(N)); choose p about 8 to 16 for N=64 to 256.
Gegenbauer reprojection (Gottlieb-Shu): from the first N Fourier coefficients of a piecewise analytic f recover exponential accuracy on each smooth piece by projecting onto Gegenbauer polynomials C_m**lambda with lambda=m=beta*N and beta about 0.2; breaks if the jump positions are not known to within about 1/N (locate edges by concentration factors); diagnostics: the reconstruction error decays like exp(-c*N) only when m < alpha*N for the interval geometry.
Edge detection by concentration factors (Gelb-Tadmor): the conjugate-sum S_N^sigma f(x) = sum -i*sign(k)*sigma(k/N)*f_hat(k)*e**(i*k*x) approximates the jump function [f](x) with error O(1/N)-type at non-edges; the polynomial concentration factors sigma(eta) = pi*eta, trigonometric sin(pi*eta)*pi/Si(pi) or exponential sigma(eta) = C*eta*exp(1/(alpha*eta*(eta-1))) trade resolution against noise.
Eckhoff polynomial method: for jump locations known, correct the Fourier series using jump magnitudes [f**(m)] computed from the high-frequency tail of the coefficients; error O(N**(-m-1)) away from jumps; gives uniform convergence near the jump after the correction polynomial is added; unstable for large m (use m <= about 10).

Fractional, Chirp and Sinc-Interpolation Alternatives:
Fractional Fourier transform (continuous): F_alpha f(u) = sqrt((1-i*cot(alpha))/(2*pi)) * integral exp(i*(u**2+x**2)/2*cot(alpha) - i*u*x*csc(alpha)) f(x) dx, F_(pi/2) = Fourier; discrete fast algorithm by chirp multiplication, one convolution via FFT and a second chirp: cost O(N log N) with a 4N-length padded FFT, accuracy limited by the oversampling needed to resolve the chirp (sample count at least twice the time-bandwidth product).
Fractional FFT for a zoomed spectrum (chirp-z / Bluestein-type): evaluate F on the grid w_k = w0 + k*dw with dw independent of the sample spacing using w_k*x_j = (k**2+j**2-(k-j)**2)/2*dw*h; this is the standard zoom transform: cost 3 FFTs of length >= N+K-1; gives K spectral samples of a narrow band with no wasted resolution and no need to zero-pad to N*h*dw/(2*pi) points.
Sinc-interpolation of the transform (Whittaker-Shannon in frequency): if f is supported on [-L,L] then F is entire of exponential type L and F(w) = sum F(m*pi/L) sinc(L*w/pi - m); truncating to \|m\| <= M has error decaying slowly (about 1/M) so use oversampled (pi/(q*L)) data with a smooth kernel (raised cosine, Kaiser) for geometric decay in M.
Shannon and Paley-Wiener bounds: f in PW_sigma (spectrum in [-sigma,sigma]) is determined by f(k*pi/sigma) and the truncated cardinal series has error at most about ||f||_inf * (some constant)/sqrt(M) for bounded f, much smaller for oversampled and regularized (Gaussian-regularized) cardinal series, whose error decays as exp(-c*m) with c about pi*(1-1/q)/2 for oversampling q and m kernel terms (Strohmer-Tanner form; constant unchecked).
Uncertainty trade-off rule: for window length T and bandwidth B the time-bandwidth product satisfies T*B >= 1/2 (rms widths: sigma_t*sigma_w >= 1/2, equality for Gaussians); a signal limited to both can only be approximated: prolate spheroidal wave functions give the optimal energy concentration, with about 2*T*B eigenvalues near 1 (Landau-Pollak) and a sharp roll-off to zero over O(log(T*B)) indices.
Slepian multitaper estimator: use K = 2*N*W - 1 discrete prolate spheroidal sequences as tapers, average the K eigenspectra; variance reduces by about 1/K and bias is controlled by the bandwidth W (resolution 2*W/N); the DPSS are computed as eigenvectors of a symmetric tridiagonal matrix at cost O(N log N) with Lanczos and are robust where the Hann window leaks.
Zak/Gabor alternative for non-stationary f: when F(w) is not the right object because frequency content varies with x, use the STFT (window g, resolution trade by Heisenberg), Gabor frames (critical density ab=1 not stable, oversample ab<=1/2 for stable dual windows), wavelets (constant-Q) or the Wigner-Ville distribution (quadratic, interference terms); see the catalogs under transforms for those transforms.
Window design for the STFT of a chirp: the instantaneous frequency of exp(i*c*x**2/2) is c*x so a Gaussian window of width sigma gives the best concentration at sigma = c**(-1/2) and the smeared spectral width is about sqrt(c); fractional-FT order alpha = -arctan(c) compacts the chirp to a single frequency (rotation of the time-frequency plane).

Non-Uniform Sampling and Gridding:
NUFFT type 1 (non-uniform points to uniform modes): f_k = sum_j c_j*e**(i*s*k*x_j) evaluated by spreading c_j onto an oversampled fine grid with a compact kernel phi, FFT of the fine grid, and deconvolution by dividing by phi_hat(k); cost O(N log N + M*w**d) with kernel width w = log10(1/eps)+1 for the exponential-of-semicircle (ES) kernel at upsampling sigma = 2 (documented FINUFFT parameters); error eps at w about 7 digits per 8 grid points.
NUFFT type 2 (uniform modes to non-uniform points) and type 3 (non-uniform to non-uniform): type 2 is the adjoint of type 1 (deconvolve, FFT, interpolate with the same kernel); type 3 combines a type 1 on a rescaled grid and a type 2 and costs O(N log N + M) with the space-bandwidth product replacing the grid size; the tolerance eps is relative to the l2 norm, not pointwise.
Exponential of semicircle kernel (Barnett-Magland-af Klinteberg): phi(z) = exp(beta*(sqrt(1-z**2)-1)) on \|z\| <= 1 with beta = 2.30*w, width w grid points, for upsampling sigma = 2; its Fourier transform decays as needed for error about 10**(-w+1) and it has about the same spreading cost as Kaiser-Bessel with a cheaper evaluation (no Bessel function); failure: for sigma = 1.25 the width must rise by about 1.6 times at the same eps and then beta changes (beta = gamma*pi*w*(1-1/(2*sigma)) with gamma about 0.97).
Gaussian and Kaiser-Bessel kernels: Greengard-Lee Gaussian spreading needs width about 2x larger than ES at sigma=2 for the same eps; Kaiser-Bessel with beta=pi*sqrt((w/sigma)**2*(sigma-1/2)**2-0.8) (Beatty rule) is near-optimal; min-max interpolation (Fessler-Sutton) is optimal per accuracy but needs a per-grid table; choose ES or KB for new code.
Dutt-Rokhlin and Fourier-series interpolation NUFFT: interpolate F by a truncated Taylor-like local expansion in the exponentials; the original NUFFT had cost O(N log N + M*log(1/eps)) with worse constants than modern kernel spreading; keep only for matching legacy results.
Gridding (radio astronomy, MRI) with density compensation: convolve non-uniform samples with kernel and divide by sample density; use Voronoi cell areas, Jackson weights or iterative Pipe-Menon weights (w <- w/(C*w) with C the convolution matrix); the reconstruction is the adjoint F**H W y, not the inverse, so image ghosts remain without iterative refinement; PSF-based diagnostic: the gridding point-spread function should be a delta to within kernel error.
Least-squares non-uniform Fourier inversion: minimize \|F x - y\|**2 + lambda*R(x) with conjugate gradient on the normal equations F**H W F x = F**H W y; each iteration uses one NUFFT type 2 and one type 1 or a Toeplitz embedding (circulant FFT of the Gram kernel, cost 2 FFTs of size 2N per iteration in 1D); the iteration count is the regularizer (semi-convergence); condition number grows with the largest gap among x_j.
Margolis-Eldar and Feichtinger-Groechenig non-uniform sampling: reconstruction of a bandlimited function from irregular samples is stable if the maximum gap is below the Nyquist (Beurling density D > 1 for PW_pi up to unit scale) and Voronoi weighting gives convergence of the Feichtinger-Groechenig iteration with rate delta*Omega/pi < 1 where delta is the maximal gap and Omega the bandwidth; the Margolis-Eldar optimal-weight formulation gives the same stability conditions in the Toeplitz setting.
Lomb-Scargle periodogram: for samples (t_j, y_j) with arbitrary spacing P(w) = (1/2) * { [sum y_j*cos(w*(t_j-tau))]**2 / sum cos**2(w*(t_j-tau)) + [sum y_j*sin(w*(t_j-tau))]**2 / sum sin**2(w*(t_j-tau)) } with tan(2*w*tau) = sum sin(2*w*t_j)/sum cos(2*w*t_j); it equals the least-squares sinusoid fit; exact evaluation costs O(N*K); Press-Rybicki extirpolation reduces it to O(N log N) with error about 1e-3 at 4 point extirpolation.
Generalized Lomb-Scargle with floating mean and per-point weights (Zechmeister-Kuerster): add a constant offset in the fit and weights 1/sigma_j**2; remedy for the bias when the data mean is not removed or the phase coverage is incomplete; false alarm probability P(Z > z) about 1-(1-exp(-z))**M for M independent frequencies (Horne-Baliunas); the spectral window (sampling pattern) creates aliases at 1/Delta_t spacing diagnostic.
Compressed sensing recovery for sparse spectra: for a k-sparse F in dimension N sampled at m random points of the inverse DFT, m about C*k*log(N) (or k*log**4(N) in the worst-case theory) suffices for l1 recovery (basis pursuit) when the restricted isometry holds; algorithms: orthogonal matching pursuit O(k*m*N), CoSaMP, ISTA/FISTA with NUFFT; failure: off-grid frequencies (basis mismatch) cause leakage, use atomic-norm or super-resolution (Candes-Fernandez-Granda separation 2/T).
Super-resolution by atomic norm and Prony-type methods: for spikes with separation above 2/T (T = observation length) exact recovery from low-frequency data via total-variation-norm minimization (semidefinite program of size N+1) is stable with noise amplification growing like the super-resolution factor to the power 2*(lambda-1) (lambda = number of clustered spikes); below the separation condition conditioning is exponentially bad (about exp(c*lambda)).
Barycentric (rational) NUFFT interpolation for few non-uniform targets: for M much smaller than N evaluate F at the targets through the barycentric formula on a Chebyshev grid of oversampled FFT values at O(N log N + M*q) with q the interpolation degree; competitive when the kernel width would exceed q.
Sparse FFT (sFFT, Hassanieh-Indyk-Katabi-Price, and the Sparse DFT) for exactly or approximately k-sparse N-point spectra: sub-linear runtime O(k*log N) through bucketization (aliasing by subsampling plus random permutations); see the parts DFT and FFT of discrete/transformations for details; for the continuous transform it applies after sampling at the rate dictated by the support.

Asymptotic and Singularity-Based Approximations of F(w) for Large w:
Integration-by-parts expansion: for f in C**(m) with f**(j) integrable and endpoints/jumps at x_1..x_J, F(w) = sum_{j=0..m-1} (1/(i*w))**(j+1) * sum_J ([f**(j)](x_J) * e**(-i*w*x_J)) + O(w**(-m-1)) where [f**(j)](x_J) = f**(j)(x_J-) - f**(j)(x_J+); first nonzero jump determines the leading decay; when all derivatives are continuous F decays faster than any power (the decay then reflects analytic width).
Algebraic singularity contribution (Lighthill): if f(x) ~ A*(x-x0)_+**a + B*(x-x0)_-**a near x0 (a > -1, non-integer), then F(w) ~ Gamma(a+1)*e**(-i*w*x0) * (A*(i*w)**(-(a+1)) + B*(-i*w)**(-(a+1))) for w -> +inf; logarithmic singularities replace the gamma factor by its derivative; checked on x**a: F(w) = Gamma(a+1)/(i*w)**(a+1) for one-sided; use to predict the asymptotic tail before choosing h.
Stationary-phase leading term: integral f(x)*e**(i*w*g(x)) dx ~ sum_{x0: g'(x0)=0} f(x0)*sqrt(2*pi/(w*\|g''(x0)\|))*e**(i*w*g(x0) + i*(pi/4)*sign(g''(x0))) for w -> inf; the first correction is relative O(1/w) with explicit coefficient involving f'', g''', g'''' (Erdelyi); error is the O(1/w) relative correction plus the endpoint terms O(1/w) absolute which dominate when no stationary point exists in the interior.
Uniform asymptotics (Chester-Friedman-Ursell, Bleistein) for coalescing saddle points: when two stationary points merge (g' and g'' vanish) the stationary-phase formula diverges; use the cubic transformation to an Airy integral: result in Ai(-w**(2/3)*zeta) and Ai' with a smooth map zeta(x0 parameters); gives uniform error O(1/w) across the transition and is essential near caustics and turning points.
Watson lemma for the Laplace-type endpoint: integral(0..inf) e**(-w*t) t**(a-1) sum c_k t**k dt ~ sum c_k Gamma(a+k)/w**(a+k) for w -> inf (Re a > 0); the Fourier case follows by w -> i*w and a rotation of the contour, valid when f is analytic in a sector containing the rotated ray; this is the method by which the singularity table above is proved.
Method of steepest descent (Debye) for e**(w*phi(z)): the leading term sqrt(2*pi/(w*\|phi''(z0)\|)) * e**(w*phi(z0)) per saddle, relative error series 1 + c1/w + c2/w**2 + O(w**(-3)); Stokes phenomenon: the coefficient of a subdominant saddle jumps across the Stokes line by a Stokes multiplier (half-jump on the line), so a continued asymptotic formula cannot be used across it without hyperasymptotics (Berry-Howls).
Borel summation of divergent asymptotic series from the Fourier asymptotics: when the series sum a_k/w**k diverges factorially (a_k ~ k!/A**k) truncate at the smallest term k about A*w, with remaining error exp(-A*w) (optimal truncation); Borel-Pade or Berry smoothing of the Stokes switch gives error beyond all orders; failure: the Borel transform singularity on the positive axis makes the sum non-unique (lateral Borel sums differ by an exponentially small imaginary part).
Hyperasymptotics and exponential improvement (Dingle, Berry-Howls): re-expand the remainder of a truncated series as a new Borel-type integral with its own error cut; repeated levels reach error exp(-k*A*w) at the k-th level; practical value when the exponential terms are the answer (transseries with sectors); cost requires the late-term (resurgent) coefficients, available for Airy-type but not for general f.
Pade approximation of the asymptotic series: construct [L/M] Pade of sum a_k z**k with z = 1/w and L+M+1 terms; for series with Stieltjes structure (moment of a positive measure) convergence is monotone and error bounds follow from Pade bracketing; improves accuracy 2 to 6 digits over plain truncation at moderate w; failure: spurious poles (Froissart doublets) near the evaluation point.
Poisson-summed saddle expansion for lattice sums of oscillatory terms (Berry-Mount, Voronoi): sums sum_n f(n)*e**(i*w*n) are converted to an integral plus a sum over m of transforms of f at shifted frequencies w+2*pi*m so that only the m with a stationary point contribute; used when the direct sum is over a long range; the wrap-around frequencies w+2*pi*m are the alias contributions.

Rational, Exponential-Sum and Prony-Type Approximation:
Exponential sum approximation of a decaying kernel: approximate f(x) by sum_{j=1..M} c_j*exp(-a_j*x) (Beylkin-Monzon, Hankel-matrix balanced truncation); then the Fourier or Laplace transform is the rational function sum c_j/(a_j+i*w), exact for the model, evaluated in O(M) per frequency; for completely monotone f the best M-term approximation to error eps needs M about log(1/eps)*log(range) terms.
Beylkin-Monzon modified Prony / Hankel SVD (approximation of f(k*h) = sum c_j*z_j**k): build the Hankel matrix H_(k,l) = f((k+l)*h), compute its SVD or Takagi factorization, take the singular vector at the singular value near eps to read the polynomial whose roots are z_j; the nodes are accurate to about eps/sigma_min conditioning and the method succeeds when the singular values drop to below eps within about 2M, fails when the dominant roots are clustered (condition exp(cM)).
Matrix pencil and ESPRIT estimation of exponentials: form the shifted Hankel matrices Y_0, Y_1 and compute generalized eigenvalues of Y_1 v = lambda*Y_0 v to get z_j = exp(-a_j*h); more stable than polynomial-rooting Prony; noise sensitivity about 1/sigma_M(Y_0); cost O(N*L**2) for pencil parameter L between N/3 and N/2; the amplitudes follow from a Vandermonde least-squares solve.
Prony failure modes: ill-conditioned root-finding when z_j lie near the unit circle with spacing under 1/N (separation condition), noise causing spurious extra exponentials (overestimate the model order, then drop modes with tiny amplitude), nonexponential f (finite-order model error remains); diagnostics: singular values of the Hankel matrix before truncation, residual of the fit, stability under noise resampling.
Gaussian sum approximation (sum of Gaussians): approximating 1/r, r**(-s) or a radially symmetric f by sum c_j*exp(-a_j*r**2) with M about O(log(1/eps)*log(R/r_min)) terms (Beylkin-Monzon, Hackbusch) turns the Fourier transform into a sum of Gaussians in frequency with an analytic expression (pi/a_j)**(d/2)*exp(-w**2/(4*a_j)); used for Ewald-type methods and kernel-independent fast Fourier approximations; the band-limited cut gives the FFT-friendly kernel.
Rational approximation (AAA, Pade-Hermite) of F(w): the AAA algorithm (Nakatsukasa-Sete-Trefethen) builds a barycentric rational of type (m,m) by greedy support point choice with linear least squares, to error near the noise level in O(m**3*N) time; the poles of F identify the exponents in f (inverse transform by residues); fails when F has a branch cut (poles accumulate along the cut, giving a spurious Poisson cloud).
Chebyshev/Remez approximation for F(w) on a finite band: when F(w) is wanted only for \|w\| <= W at moderate accuracy tabulate the transform on Chebyshev nodes (cost M quadratures) and interpolate by the barycentric formula with error exp(-c*M) for analytic F; for functions F with oscillation (because f has compact support of length L) require M about L*W*e/2 + log(1/eps) nodes.
Rational Fourier transform of Pade inputs: if f has a Pade/rational representation in a half-plane, F(w) is a finite sum of exponentials times polynomial; the Fourier series of a piecewise rational function reduces to ratios of trigonometric polynomials and the exact transform reduces to residue sums; the approximation f ~ r(x) is stable only when the poles of r stay off the real axis by a margin larger than the sample step.
Fourier-Pade (Fourier-Pade approximation of Geer): replace the truncated Fourier series of a non-periodic analytic function by a rational function in e**(i*x) of type [N/M] built by Pade on the Fourier coefficients; error decay exp(-c*N) with rate not restricted by periodic boundary conditions (no Gibbs for piecewise analytic f); sensitive to coefficient noise through the Hankel conditioning.
Meijer G and Mellin-Barnes route: if f(x) is a G-function (G**(m,n)_(p,q)) then F(w) is another G-function with the argument inverted and parameters mapped by the Fourier-Mellin rule; the numerical evaluation uses the Mellin-Barnes contour integral integral of a quotient of gamma functions times z**s ds/(2*pi*i) with steepest descent or the residue series (convergent for p<q and small \|z\| or large \|z\| in the dual form); applies to Bessel, Struve, Airy, hypergeometric-type f; the connection formula must be applied across \|arg z\| = (m+n-(p+q)/2)*pi.
Fox H and Mellin route for non-integer exponents: for f = x**a*e**(-x**b) the Mellin transform is a gamma quotient and the Fourier transform is a Fox H-function; numerical evaluation by the residue series (convergent for 0<b<1 or large w) or by the Mellin-Barnes quadrature on a vertical line with trapezoid in the imaginary direction, which converges exponentially because of the gamma decay.
Special function reduction: Fourier transforms of x**(a)*K_nu(x), J_nu(x)/x**mu, Bessel products and exp(i*x**2) reduce to hypergeometric functions 2F1, 1F1, confluent U (the table of Erdelyi and Gradshteyn-Ryzhik); evaluate them with the connection formulas valid at the actual argument region (series near zero, asymptotic expansion for large argument, Pade-uniform otherwise), not by plain Taylor summation, which loses all digits for \|z\| beyond about 20.
Fresnel-integral reductions: the transform of e**(i*a*x**2) is sqrt(pi/(-i*a))*e**(i*w**2/(4*a)) (a real nonzero, exact via Gaussian continuation); windows of finite length lead to Fresnel integrals C(z), S(z) evaluated by the Boersma/Cody rational approximations, or by continued fractions for large z where cancellation is severe.

Distributional and Regularized Transforms:
Abel and Gauss regularization of non-integrable f: F(w) = limit_(eps->0) integral f(x)*e**(-eps*x**2)*e**(-i*w*x) dx (Gauss) or e**(-eps*\|x\|) (Abel) gives the tempered-distribution transform for polynomially bounded f: 1 -> 2*pi*delta(w), x**n -> 2*pi*i**n*delta**(n)(w), e**(i*a*x) -> 2*pi*delta(w-a); numerically replace delta by a Gaussian of width eps and choose eps about the frequency resolution 2*pi/T.
Hadamard finite part and homogeneous distributions: pf \|x\|**a with a not equal to -1, -3, -5 (odd negative integers): FT is -2*sin(pi*a/2)*Gamma(a+1)*\|w\|**(-a-1); sign(x)\|x\|**a: -2i*cos(pi*a/2)*Gamma(a+1)*sign(w)*\|w\|**(-a-1) valid for a not equal to -2, -4, -6; at the exceptional exponents the transforms contain logarithms: FT of pf 1/\|x\| is -2*(log\|w\|+gamma) + const; use these as building blocks for f with power-law behaviour.
Principal value 1/x and Heaviside: FT of PV(1/x) is -i*pi*sign(w); FT of H(x) is pi*delta(w) + 1/(i*w) (PV); numerical form: transform of H(x)*e**(-eps*x) = 1/(eps+i*w), then let eps -> 0 as a limit in the sense of distributions; direct FFT on a finite window reproduces the PV through a Dirichlet kernel and shows Gibbs oscillations.
Gaussian regularization with error control: for f polynomially growing replace f by f*e**(-x**2/(2*sigma**2)) and the transform becomes a convolution of F with a Gaussian of width 1/sigma: F_sigma = (F * G_(1/sigma)); error in the weak sense is O(sigma**(-2)) for smooth test functions and the result is stable to evaluate by FFT; choose sigma with sigma*T_window large enough that the truncation is below tolerance.
Fourier transform of a periodic function or of a train: f(x+P)=f(x) has the transform sum_k 2*pi*c_k*delta(w-2*pi*k/P); a sampled version is a line spectrum, and the finite-window computation shows lines broadened to the window kernel width, so peak height reads the amplitude only when the window contains an integer number of periods (otherwise scalloping loss up to 3.9 dB for rectangular, 1.42 dB for Hann).
Poisson summation as an exact fallback for lattice sums: sum_n f(n) = sum_k F(2*pi*k) for f, F decaying; use it to accelerate slowly convergent series: if F decays much faster than f the right side converges in few terms (Gaussian with sigma large: both sides converge, theta-function identity); the two-sided trapezoid error exp(-2*pi*s/h) above is the same statement.
Fourier transform of a tempered measure with fractal support (Cantor, Weierstrass): decay of F(w) is not O(1/w) in general; Rajchman property and Fourier dimension give the average decay \|F(w)\|**2 ~ w**(-D_F) in mean; numerical FFT of the measure requires box-counting-based resolution and gives only mean spectral exponents, not pointwise values; check with the transform of the middle-third Cantor measure prod cos(w/3**k).
Sampling theorem for tempered distributions (Schwartz-Paley-Wiener): a distribution with compactly supported FT of support in [-B,B] is determined by samples at spacing pi/B only when it is a function of bounded growth; with delta functions the samples are ill defined and one must sample after convolution with a test function (smoothing), which then fixes the unit of resolution.

Noisy Data, Deconvolution and Spectral Estimation:
Wiener filter: given y = h*x + n estimate X by X_hat = conj(H)*S_x/(\|H\|**2*S_x + S_n) * Y; minimizes expected squared error for stationary signal and noise with known power spectral densities; cost O(N log N); failure: when S_x or S_n are misestimated (sensitive when \|H\| is near zero and S_x/S_n is large), producing ringing; diagnostics: the residual spectrum Y - H*X_hat should look like S_n.
Tikhonov-regularized Fourier deconvolution: X_hat = conj(H)*Y/(\|H\|**2 + lambda) with lambda chosen by the L-curve, the discrepancy principle (\|y - h*x\| = sigma*sqrt(N)) or generalized cross-validation; the noise amplification per frequency is at most 1/(2*sqrt(lambda)) and the bias in each frequency is the factor lambda/(\|H\|**2+lambda) times the true spectrum; relation to Wiener: lambda = S_n/S_x.
Welch, Bartlett and Blackman-Tukey spectral estimators: Welch (averaged windowed periodograms with 50 percent overlap on Hann) reduces variance roughly in proportion to the number of segments (about 1.8 times the non-overlapped count for a Hann window at 50 percent overlap) at the price of resolution 1/segment length; use when noise power estimation dominates; the plain periodogram has 100 percent standard error whatever N.
Multitaper and Thomson adaptive weights: with K tapers the estimator S(w) = sum d_k**2*\|y_k(w)\|**2/sum d_k**2 with adaptive weights d_k(w) = sqrt(lambda_k)*S(w)/(lambda_k*S(w)+(1-lambda_k)*sigma**2) bounding broadband bias; the F-test for harmonic lines compares the line amplitude with the local multitaper background and is distributed F(2,2K-2).
Autoregressive (maximum entropy, Burg) spectrum: fit an AR(p) model by Burg's algorithm (stable, lattice, O(N*p)); spectrum S(w) = sigma**2/\|1+sum a_k*e**(-i*k*w)\|**2 has resolution beyond 1/T for short records; failure: order selection (use AIC/MDL) and line splitting (spurious double peaks) for sinusoids in noise at high SNR; the AR estimate of line height is not proportional to power.
Cadzow denoising and total-least-squares Hankel projection: alternate between projecting the Hankel matrix of the data onto rank-M and averaging anti-diagonals; converges in about 10 iterations to a rank-M Hankel matrix; improves SNR for sums of M exponentials at cost O(N*L*M) via randomized SVD; diagnostic: the singular value gap sigma_M/sigma_(M+1).
Noise bias of the periodogram magnitude: for a spectral line with amplitude A in noise of variance sigma**2 the periodogram magnitude follows a noncentral chi-square law with positive bias of one noise power; estimate the unbiased power with the noncentral correction and prefer the amplitude from complex demodulation or the least-squares sinusoid at the located frequency (Cramer-Rao bound for a real sinusoid of amplitude A in noise variance sigma**2: frequency variance about 12*sigma**2/(A**2*N**3) rad**2 per sample**2; constants depend on convention).
Phase noise and the reading of a complex transform: the phase of F(w) has meaning only where \|F\|>noise; with additive noise of standard deviation s the phase error is about s/\|F\|; unwrap phase along w with a continuity criterion and a margin (Itoh), or fit the group delay by the smoothed derivative of the phase; fails when the sample spacing is above the true phase slope (delay larger than T/2).
Sparse-in-frequency deconvolution (CLEAN, l1): CLEAN iteratively subtracts a fraction (loop gain 0.1) of the peak convolved with the PSF until the residual is noise-level; it is a matching pursuit (greedy l1-type) and gives sparse models; the l1 and TV variants (FISTA) give convergence O(1/k**2) in objective; diagnostic: residual whiteness and absence of structure in the dirty-beam sidelobes.

Higher Dimension, Hankel Reduction and Radial Symmetry:
Hankel reduction of the radial Fourier transform: for f(x)=f(r) in R**d, F(k) = (2*pi)**(d/2) * k**(-(d/2-1)) * integral(0..inf) f(r)*J_(d/2-1)(k*r)*r**(d/2) dr; d=2 gives the Hankel transform of order 0 and d=3 the sine-transform form 4*pi/k * integral f(r)*sin(k*r)*r dr; reduces the d-dimensional cost to a 1D oscillatory integral with Bessel kernel.
Quasi-discrete Hankel transform (Guizar-Sicairos-Gutierrez-Vega, QDHT): sample at zeros j_k of J_nu with the orthogonal matrix Y_(mn) = (2/S)*J_nu(j_m*j_n/S)/(\|J_(nu+1)(j_n)\|*\|J_(nu+1)(j_m)\|) with S = j_(N+1); cost O(N**2) matrix product with machine-precision unitarity; accurate for band-limited and compact f when N is large enough that j_N/ (2 pi) exceeds the bandwidth; no fast algorithm (O(N**2)) but robust.
FFTLog (Hamilton 2000): the Hankel transform integral f(r) J_nu(k*r) r dr is a convolution in log r, so sample at log-spaced points, FFT, multiply by the analytic Mellin kernel (gamma-function ratio) and inverse FFT; cost O(N log N); needs a bias exponent q to avoid poles in the gamma ratio; ringing for f not power-law at the ends is controlled by the low-ringing condition (choice of the central k*r) and by padding.
Ogata-Hankel quadrature (see above) for single frequencies: zeros-based double-exponential rule, cost O(N_nodes) per frequency, convergent for any f analytic in a sector, preferred for a few frequencies; QDHT or FFTLog preferred for the whole spectrum.
Hankel transform via asymptotic splitting (Cree-Bones, Siegman): for a long oscillatory tail J_nu(z) ~ sqrt(2/(pi*z))*(cos(chi)*P(z) - sin(chi)*Q(z)), chi = z - nu*pi/2 - pi/4; integrate up to the point where the Hankel asymptotic series (error below eps) applies, then switch to cell-sum with epsilon-algorithm; the switch point is about z > max(nu**2, 25)/2 for 12 digits.
Two- and three-dimensional Fourier by tensor FFT: cost O(N**d log N) in memory N**d; row-column decomposition; aliasing and leakage laws are separable (error is the sum of the 1D errors); the Gibbs phenomenon is directional (a jump across an oblique line gives a halo of radius 1/N along the normal); use anisotropic windows (Gaussian taper in each dimension) to control it.
Fourier quadrature higher dimension: for d>=4 and F(k)=integral f(x)e**(-i*k.x) dx over a bounded domain use rank-1 lattice rules (error O(N**(-alpha+eps)) for functions in Korobov spaces of smoothness alpha, N points, with component-by-component constructed generating vectors), Smolyak sparse grids (error O(N**(-r)*(log N)**((d-1)(r+1))), points O(N*(log N)**(d-1))) or Monte Carlo with importance sampling (error N**(-1/2), independent of d); oscillation forces N proportional to the number of cycles per dimension.
Spherical harmonic and Fourier-Bessel expansion: plane wave e**(i*k.x) = 4*pi*sum_l i**l*j_l(k*r)*sum_m Y_lm(khat)*conj(Y_lm(xhat)) (3D) reduces the transform of a function with expansion f(r,theta,phi)=sum f_lm(r)*Y_lm to F_lm(k)=4*pi*(-i)**l * integral f_lm(r)*j_l(k*r)*r**2 dr; truncation at l_max about k*R + 10 gives error super-exponentially small for l > e*k*R/2 (Bessel decay); fast spherical harmonic transforms cost O(N**2 log**2 N) for N**2 sample points.
Radon (projection-slice) route: the d-dimensional Fourier transform on a line through the origin equals the 1D transform of the Radon projection onto that line; used in tomography (filtered back-projection with Ram-Lak or Shepp-Logan filters; angular sampling theorem requires about pi*N/2 projections for N detector samples); when only a few projections are available use algebraic or TV-regularized reconstruction.
Polar and spiral Fourier sampling: Fourier data on radial lines or spirals need non-uniform FFT (type 1/2 with density compensation) or the pseudo-polar FFT (Averbuch et al.), which is exact in the sense of a unique interpolation-free fast algorithm with a fast inverse in O(N**2 log N) for an N x N image; the linogram and pseudo-polar grids avoid kernel error entirely.
Fourier transform on non-Euclidean groups and sphere: the transform on the circle, torus, sphere and SO(3) uses the characters, spherical harmonics and Wigner D-functions respectively with the fast algorithms of Driscoll-Healy (O(N log**2 N) per degree, sampling theorem with 2L samples per angle) rather than approximating by the Euclidean transform; accuracy 1e-13 requires care in recurrence for associated Legendre functions (use the normalized three-term recurrence in the appropriate direction).
Windowed local Fourier (Gabor, STFT) numerical rule: a window w of length L and hop H=L/4 gives redundancy 4 and stable analysis/synthesis with the canonical dual window; Gaussian window of standard deviation sigma_t gives time-frequency uncertainty at the Heisenberg limit; diagnostics: reconstruction error of the overlap-add synthesis less than 1e-12 when sum of squared windows is constant.
Validated numerics for the Fourier integral: enclose F(w) by interval arithmetic (Arb rigorous integration with Gauss-Legendre nodes and Taylor bounds, mid-radius with a bound on f''), or by the a posteriori bound from the Poisson-summation tail (rigorous bound on sum_(m != 0) \|F(w+2*pi*m/h)\| from a bound on f's analyticity strip); cost 10 to 100 times plain double; used for computer-assisted proofs and for reference tables.
Rigorous truncation bound: for f with \|f(x)\| <= C*\|x\|**(-p) (p>1) the tail contribution to F(w) is at most 2*C*L**(1-p)/(p-1); with one integration by parts for oscillatory tails the bound improves to the order C*L**(-p)/\|w\|, so the window length needed for tolerance tol is L about (C/(w*tol))**(1/p) when w is large.
Rigorous aliasing bound: for f analytic in the strip \|Im x\| < s with integral \|f(x+i*t)\| dx <= M for \|t\| < s, \|trapezoid(h) - F(w)\| <= 2*M*e**(\|w\|*s)*e**(-2*pi*s/h)/(1-e**(-2*pi*s/h)) where e**(\|w\|*s) is the growth of the shifted integrand (the factor cosh or exp(w*s) shows why the grid must be refined for large w); verified by the Gaussian example above in order of magnitude.
Condition number of the Fourier transform: the unitary transform has condition 1, but the evaluation of F(w) from samples has absolute error amplification of order T for window length T in an l1 sense (h*sum \|f\| error) and the relative condition number at a frequency where F is small is \|\|f\|\|_1/\|F(w)\|; this is why high-dynamic-range spectra need windows with low sidelobes before the arithmetic is the limit.
Cancellation in Fourier quadrature: the integral of f*e**(-i*w*x) can be smaller than the integral of \|f\| by a factor exp(-s*w) (analytic) so the relative accuracy of any sampling method is at best eps_machine*exp(s*w) in the tail of the spectrum; for dynamic range beyond 1e16 use Filon with high-precision moments, Levin or steepest descent with extended precision, or the asymptotic series.
Round-trip diagnostic (forward then inverse): the discrete round trip is exact to machine precision (cost O(N log N)) and therefore proves only the self-consistency of the pair, not the accuracy of the approximation of the continuous transform; use independent checks (known transform pair, Parseval with a coarser grid, derivative identity F(f')=i*w*F(f), shift and scaling identities).
Differentiation identity as a check: F(f')(w) = i*w*F(f)(w) holds for the continuous transform and for the discrete one in the periodic case with the same error order as the transform itself; for a non-periodic f it gives a direct measure of the endpoint leakage (the discrepancy equals (f(b)*e**(-i*w*b) - f(a)*e**(-i*w*a))).

Routine-Level Algorithms and Parameter Rules (Method Descriptions, Not Libraries):
QAWO-type fixed-frequency integrator: on [a,b] with weight cos(w*x) or sin(w*x) use 25-point Clenshaw-Curtis with modified moments (cell by cell); if the panel has w*(b-a)/2 > 4 use moment tables on a bisected interval hierarchy (lengths (b-a)/2**k) precomputed once per frequency; the error estimate compares the 25-point and 13-point rules; adequate up to about 10**3 cycles per panel set with cost proportional to log2(cycles).
QAWF-type Fourier integral on a half-line: split [a,inf) into cycles of length 2*pi/w (or an integer multiple c), integrate each cycle with the QAWO routine, then accelerate the partial sums with the Wynn epsilon algorithm; stopping when the epsilon estimate changes by less than the tolerance; fails for f decaying slower than 1/x**0.5 combined with oscillation in f, and when f has singularities at large x.
Frequency-dependent step rule: choose the panel length h_p so that the Filon moments are well conditioned (w*h_p between 0.1 and 20) and the interpolation of f has error under tol: h_p = min(c_f(tol), 20/w); for frequency sweeps reuse the interpolation of f (cost O(N log N) once) and recompute only the moments (O(N) per frequency).
Fast evaluation of many frequencies of one smooth f (Filon-sweep): for K frequencies the cost is O(N*K) with N interpolation points; the same result by FFT costs O(N log N) but only on a regular grid in w, so the Filon-sweep wins when frequencies are irregular and K is below N log N / N; for K above that use NUFFT type 3.
Legendre-expansion Fourier of a compactly supported smooth f on [-1,1]: for f = sum_k a_k*P_k(x) (Legendre coefficients) F(w) = 2*sum_k a_k*(-i)**k*j_k(w) with spherical Bessel functions j_k; truncating at k about ceil(e*w/2) + log(1/eps) terms gives machine accuracy since j_k(w) decays super-exponentially for k > e*w/2; cost O(n) per frequency using a stable recurrence for j_k (see the caution below).
Legendre-Bessel evaluation caution: j_k(w) for k > w underflows and the upward recurrence is unstable for k > w; use Miller's backward recurrence normalized by sin(w)/w, otherwise the sum silently loses digits when the expansion order exceeds w.
Gaussian-window Fourier (Gabor) evaluation with fast Gauss transform: F_g(w) = integral f(x)*e**(-(x-t)**2/(2*s**2))*e**(-i*w*x) dx for many t and w is a convolution of f with a Gaussian chirp family evaluated by the NUFFT-based fast Gauss transform in O((N+K) log) operations; error eps with about log(1/eps) terms per coordinate.
Unequal tail and aliasing budget: split the error budget tol into tol_trunc + tol_alias + tol_quad; for smooth f choose L from tail decay (tol/3) then h from the strip width s: h = 2*pi*s/ln(3/tol); the resulting grid has N = 2*L/h points; checked scaling with the Gaussian example: tol=1e-8 needs h about 0.9 and N about 18 for L=8.
Adaptive frequency refinement for features: when F(w) has narrow peaks of width delta compute the coarse FFT, locate peaks, then refine locally by zoom (chirp-z) with spacing delta/8 over the width, cost about 3 FFT of the zoom length per peak versus a global increase in the FFT size by the factor (global spacing)/(zoom spacing); all peaks share the original sample set.
Reference-grade evaluation: use extended precision with 2 digits more than the target in the moment recurrences of Filon, otherwise the loss from cancellation exp(s*w) in the tail of the spectrum consumes the answer; Arb-style rigorous quadrature uses Taylor models of order 20 to 60 on subintervals of length about 1/(w+1).
Quadrature-free route through the Laplace transform: if f(x)=0 for x<0 and f has a rational or known Laplace transform L(s) then F(w) = L(i*w) (the Fourier line is the boundary of the half-plane of convergence), valid when the abscissa of convergence is below 0 (or by Abel limit if it equals 0); see the Laplace catalog for the entry; numerical Laplace inversion corresponds to the inverse fallbacks in the INVERSE FOURIER part.
Route through the Hilbert transform: for causal f the real and imaginary parts of F(w) are a Hilbert pair, Im F = -H[Re F]; use it to reconstruct the missing part from half the data (error from truncation of the Hilbert integral of order tail/(w-w_max)) and as a consistency check on measured spectra (Kramers-Kronig).
Route through the z-transform and the DTFT: for f(x)=sum a_k*delta(x-k*h) the transform is the DTFT sum a_k*e**(-i*w*k*h), 2*pi/h periodic; for band-limited f(x) sampled above the Nyquist rate it equals (1/h)*F(w) on the base band; the sampling-theory fallbacks live in DTFT AND SAMPLING of discrete/transformations.
Fourier transform of a product of oscillatory factors f = a(x)*e**(i*p(x)) with polynomial p: F(w) is the integral with phase p(x)-w*x; for quadratic p exact by Gaussian continuation, for cubic p an Airy function, for quartic p the Pearcey function; for higher p use steepest descent with the saddle points of p'(x)=w, and the number of saddles that contribute is the number of real roots of p'(x)=w for the real-line deformation.
Window-length selection by stationarity: for a chirp-like signal with instantaneous frequency slope c the window length that maximises concentration is T about 1/sqrt(c); for a stationary line spectrum use the longest window the data allows (resolution 1/T and variance of the line estimate 1/T**3).
Interpolation-free peak estimation (Jacobsen, Quinn, Candan): the fractional bin offset of a peak from the DFT values X_(k-1), X_k, X_(k+1) is delta = Re(X_(k-1)-X_(k+1))/(2*X_k - X_(k-1) - X_(k+1)) for the rectangular window (Jacobsen estimator), with a small bias vanishing at integer and half integer offsets and error about 1e-3 bin at SNR 40 dB; window-specific correction factors are required for Hann.
Quadrature error estimate by Richardson on the trapezoid: for the non-periodic trapezoid with expansion in h**2, Romberg extrapolation T_(m,k) gives order h**(2m) as long as the integrand is smooth and w*h < 1; for the Fourier integral the optimal extrapolation level is limited to m about ln(1/eps)/2 because the Euler-Maclaurin derivatives grow like w**(2m).
Sampling-rate selection from the quantitative decay: if \|F(w)\| <= C*exp(-s*\|w\|) estimate s from the log-slope of a pilot transform; the grid step needed for error tol is h = pi/(w_c) with w_c = (1/s)*ln(C/tol) (the frequency beyond which the aliased tail is below tol); in practice double h until the DFT at the highest bins stops changing to tol/10.
Frequency-domain truncation for transform pairs: if F is wanted only up to w_max and f is smooth, down-sampling f by lowpass filter before the FFT (decimation by factor D with a polyphase FIR) reduces the cost from O(N log N) to O((N/D) log(N/D) + N*taps/D); filter transition width must be under the guard band (w_N - w_max) with stopband attenuation at least the target dynamic range.

Failure Counterexamples and Safe Reformulations for Fourier Evaluation:
Counterexample sin(x)/x on a finite window: truncating at L gives a transform with Gibbs ripple of 9 percent of the jump at w=1 whatever L; the rectangle transform is exactly 2*pi*[\|w\|<1] in distribution sense and the finite-window FFT converges only in L2, so pointwise checks at the jump w=1 return pi, the mid value.
Counterexample 1/sqrt(\|x\|) singular at the origin: the trapezoid with a grid point at 0 is undefined and with the midpoint grid has error O(h**(1/2)); use the transform pair FT(\|x\|**(-1/2)) = sqrt(2*pi)*\|w\|**(-1/2) after subtracting a singular model, or the graded mesh x_k = h*k**q with q = 2/(a+1) so the error becomes O(h**2).
Counterexample f = exp(i*x**2/2)*chirp with unbounded frequency: sampling at step h aliases the chirp at x > pi/h, so a window of half-length L needs h < pi/L; failing this, the FFT shows a mirrored spectrum folded around the Nyquist frequency; detect it by repeating with h/2 and seeing the spectrum change in the folded region.
Counterexample sparse lines not on the grid: a sinusoid of frequency 10.5 bins in a rectangular window spreads with scalloping loss 3.92 dB and sidelobes -13 dB; reading its amplitude from the maximum bin gives a 36 percent underestimate; remedy: flat-top window (scalloping below 0.01 dB) or the least-squares line fit.
Counterexample a heavy-tailed f ~ 1/x: F has a jump at w=0 (sign function); a window of length T makes a smooth transition of width 2*pi/T so the value at w=0 is the average of both limits; reporting F(0)=integral f fails because the integral does not converge absolutely (use PV or Abel).
Safe reformulation for tiny dynamic range: if the spectrum falls below the arithmetic floor (1e-16 of the peak), compute the transform of the derivative f' multiplied by 1/(i*w) or the subtracted version f - f_model with f_model having a known transform; the reduction in cancellation is by the size of the model-removed part of f.
Safe reformulation for pole near the axis: for f with a pole at x0+i*s with small s the trapezoid error exp(-2*pi*s/h) forces tiny h; subtract the pole part r/(x-x0-i*s) whose transform is known (2*pi*i*r*e**(-i*w*(x0+i*s)) for w with the right sign and zero otherwise) and apply the rule to the smooth remainder.
Safe reformulation for oscillation with large phase: write f(x)*e**(i*w*g(x)) with the substitution u = g(x) when g is monotone so that the oscillation is uniform e**(i*w*u); then use Filon or the FFT on the u-grid, nonuniform in x (the mapped integrand is f(x(u))/g'(x(u)), singular where g' vanishes, handled by splitting at the stationary points).
Safe reformulation for large aspect ratio (narrow f in x, wide in frequency): the transform of a pulse of width a has width 1/a; compute with a fine h of order a/20 on a short window and a zoom transform for the band of interest rather than a huge FFT; the ratio of costs is the time-bandwidth product.
Safe reformulation for the amplitude of discrete data: the DFT of a real sinusoid of amplitude A gives N*A/2 at the bin so amplitude spectra require division by the window coherent gain (sum w / N: 1 for rectangular, 0.5 for Hann, 0.54 for Hamming, 0.42 for Blackman) and power spectra require division by the sum of squared window values.
Safe reformulation for transforms at frequency zero: F(0) = integral f is best computed by Gauss rules adapted to f, not as the DC bin of an FFT of a truncated window when the tail is heavy; add the tail integral estimated from a fitted power law c/x**p (error of the fit becomes the residual).
Safe reformulation for even/odd symmetry: for even real f the transform is the real cosine transform F(w) = 2*integral(0..inf) f(x)*cos(w*x) dx and the DCT-I on a half-grid gives the same result with half the cost and half the memory; the DCT-II/III pair with midpoint sampling has boundary symmetric extension which avoids the Gibbs from the end jump; for odd f use the DST.
Safe reformulation for Hermitian structure: real f gives F(-w)=conj(F(w)) so the real-to-complex FFT halves memory and work; losing the symmetry flags (the user passes a complex array with zero imaginary part) wastes a factor of 2 and exposes the pair to asymmetric round-off of order eps.
Tolerance semantics: a transform with relative error eps in the max norm of F cannot resolve components below eps*max\|F\|; the relative error in the l2 sense is a stronger demand when the tail carries energy; report both the max-norm and the l2 error budgets when comparing two methods.
Cost comparison table in words: FFT with N points O(5*N*log2(N)) flops and delivers N frequencies; Filon with n interpolation nodes per panel O(n) per frequency for K frequencies O(n*K); Levin O(n**3) per frequency; steepest descent O(n_g) per frequency with n_g about 10 to 20 points per path, which wins for large w; NUFFT O(M*w**d + N**d log) ; choose by the number of frequencies K versus the number of samples N.
Frequency-domain sampling of a time-limited function: for f supported in [-L,L], F(w) is determined by samples at spacing pi/L and the FFT with padded length M = (2*L/h)*q (q>=1) gives F on the grid of spacing pi/(L*q); at q=1 the samples already carry full information, higher q only interpolates.
Lack of positivity: FFT-based approximations of the transform of a nonnegative f (characteristic function) can violate \|F(w)\| <= F(0) by up to the aliasing error; for probability applications clip to the Bochner-admissible set or compute the transform of the Fejer-smoothed data (nonnegative kernel keeps positive definiteness).
Check against the uncertainty principle: for a computed pair (f,F) verify that the rms width product sigma_x*sigma_w >= 1/2 (Heisenberg); violations signal a mistaken scaling (the h factor), a wrong frequency unit (cycles versus radians per unit: factor 2*pi) or truncated data.
Unit convention table: the three common conventions F(w) = integral f e**(-i*w*x) dx (inverse 1/(2*pi)), F(nu) = integral f e**(-2*pi*i*nu*x) dx (inverse without factor) and the unitary 1/sqrt(2*pi) form differ by factors of 2*pi and sqrt(2*pi); convert numerical results with w = 2*pi*nu and the corresponding scale before comparing with the catalog rows, which use the first convention.
Rounding behavior of the FFT approximation: the FFT has relative error about 0.5*log2(N)*eps in rms for a good implementation (backward stable with accurate twiddles) so a 2**20 point transform loses about 10*eps worth, 1e-15; unaccurate twiddle tables (recursive generation) degrade this to N**(1/2)*eps or worse; check by round trip on random data (error should stay below 1e-15 for N up to 1e6 in double).
Backward-error view of the oscillatory quadrature: the computed value is the exact transform of a nearby function f+df with norm of df bounded by the interpolation error; for Filon-type rules \|df\| is the interpolation error of f and does not depend on w, which is why they are backward stable uniformly in frequency while Gauss rules are not.
Final fallback checklist for Fourier evaluation: (1) reduce by catalog rules, (2) classify decay and smoothness, (3) pick the quadrature or FFT rung, (4) predict the error with the Poisson, truncation and leakage laws, (5) validate with Parseval, derivative identity and a second method, (6) report the dynamic range reached.
Budget rule for time-frequency choice: if stationary use a long window with a low-leakage taper or the multitaper estimator, if drifting use STFT with window T about 1/sqrt(rate of frequency change), if self-similar use wavelets; the catalogs under transforms list those transforms.
Pointer rule to the discrete catalogs: finite sequences, prime or awkward lengths, sparse spectra, pruned outputs and fault-tolerant checksums are handled by the entries Rader, Bluestein, sparse FFT, pruned FFT and ABFT of the discrete/transformations parts; do not apply them to the continuous transform until it has been sampled.
Windowed truncation of a spectrum for later inversion: the choice of window and h made here fixes the support and band assumptions used by the inverse fallbacks, so record T, h, window and zero-padding factor together with F.
Diagnostic of last resort: transform a known analytic test function with the same h, L and window and compare with the closed form; the measured error curve versus w serves as the empirical error bar for the unknown f.
