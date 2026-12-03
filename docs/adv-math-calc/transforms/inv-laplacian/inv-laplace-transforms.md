Convention: Bromwich Inversion L**(-1){F(s)}(t) = f(t) = (1/(2*pi*i)) * integral(c - i*inf..c + i*inf) F(s) * e**(s*t) ds, where c > sigma_0 lies in the ROC. For t < 0 (unilateral), f(t) = 0; for bilateral, ROC strip sigma_1 < c < sigma_2 determines causal (right-sided) vs anti-causal (left-sided) parts.

Linearity: L**(-1){a*F(s) + b*G(s)}(t) -> a*f(t) + b*g(t)
Bromwich Contour Integral: L**(-1){F(s)}(t) -> (1/(2*pi*i)) * lim_(T->inf) integral(c-i*T..c+i*T) F(s)*e**(s*t) ds (c > sigma_0)
Cauchy Residue Inversion (meromorphic F(s)): L**(-1){F(s)}(t) -> sum_(k) Res(F(s)*e**(s*t), s = s_k) * H(t)
First Shift (s-Shift -> Exponential Modulation): L**(-1){F(s - a)}(t) -> e**(a*t) * f(t)
Second Shift (Exponential Delay -> Time Shift): L**(-1){e**(-a*s) * F(s)}(t) -> f(t - a) * H(t - a) (a >= 0)
Time Scaling: L**(-1){F(a*s)}(t) -> (1/a) * f(t / a) (a > 0)
s-Multiplication (Time Differentiation): L**(-1){s*F(s) - f(0-)}(t) -> f'(t)
s-Division (Time Integration): L**(-1){F(s) / s}(t) -> integral(0-..t) f(tau) dtau
s-Differentiation: L**(-1){F^(n)(s)}(t) -> (-t)**n * f(t)
s-Integration: L**(-1){integral(s..inf) F(u) du}(t) -> f(t) / t
Product in s (Time Convolution): L**(-1){F(s) * G(s)}(t) -> (f * g)(t) = integral(0..t) f(tau)*g(t - tau) dtau
Partial Fractions (Simple Real Pole): L**(-1){A / (s - r)}(t) -> A * e**(r*t) * H(t)
Partial Fractions (Repeated Pole order m): L**(-1){A / (s - r)**m}(t) -> A * t**(m-1) / (m-1)! * e**(r*t) * H(t)
Partial Fractions (Complex Conjugate Poles): L**(-1){(A*s + B) / ((s + a)**2 + w**2)}(t) -> e**(-a*t) * (A*cos(w*t) + ((B - A*a)/w)*sin(w*t)) * H(t)
Improper Rational (deg P >= deg Q): polynomial division P(s)/Q(s) = sum c_k*s**k + R(s)/Q(s) -> sum c_k*delta^(k)(t) + L**(-1){R(s)/Q(s)}(t)
Post-Widder Real Inversion Formula: f(t) -> lim_(k->inf) ((-1)**k / k!) * (k / t)**(k+1) * F^(k)(k / t)
Lerch's Uniqueness Theorem: L{f} = L{g} on Re(s) > sigma_0 -> f(t) = g(t) almost everywhere for t >= 0
Fourier Inversion Specialization: when c = 0 is in ROC, Bromwich integral reduces to (1/(2*pi)) * integral(-inf..inf) F(i*w)*e**(i*w*t) dw


Inverse Laplace Transforms Table:

| expression F(s) (with ROC) | inverse laplace transform f(t) |
|----------------------------|--------------------------------|
| **Constants, poles, powers, and delays** | |
| 1 | delta(t) |
| e**(-a*s) (a >= 0) | delta(t - a) |
| s**n (n >= 0 integer) | delta^(n)(t) |
| 1 / s (Re(s) > 0) | 1 = H(t) |
| e**(-a*s) / s (Re(s) > 0) | H(t - a) |
| 1 / s**2 (Re(s) > 0) | t * H(t) |
| 1 / s**(n+1) (n >= 0 integer, Re(s) > 0) | t**n / n! * H(t) |
| 1 / s**p (p > 0 real, Re(s) > 0) | t**(p - 1) / Gamma(p) * H(t) |
| 1 / sqrt(s) (Re(s) > 0) | 1 / sqrt(pi * t) * H(t) |
| 1 / s**(3/2) (Re(s) > 0) | 2 * sqrt(t / pi) * H(t) |
| (1 - e**(-s*T)) / s | rect((t - T/2) / T) (pulse on [0, T]) |
| (1 / s) * tanh(s*T / 4) | Square wave (period T, +-1) |
| **Exponentials and rational poles** | |
| 1 / (s - a) (Re(s) > Re(a)) | e**(a*t) * H(t) |
| 1 / (s - a) (Re(s) < Re(a), bilateral) | -e**(a*t) * H(-t) |
| 1 / (s + a) (Re(s) > -Re(a)) | e**(-a*t) * H(t) |
| 1 / (s - a)**2 (Re(s) > Re(a)) | t * e**(a*t) * H(t) |
| 1 / (s - a)**(n+1) (Re(s) > Re(a)) | t**n / n! * e**(a*t) * H(t) |
| 1 / (s + a)**p (p > 0) | t**(p-1) * e**(-a*t) / Gamma(p) * H(t) |
| 1 / ((s - a)*(s - b)) (a != b) | (e**(a*t) - e**(b*t)) / (a - b) * H(t) |
| s / ((s - a)*(s - b)) (a != b) | (a*e**(a*t) - b*e**(b*t)) / (a - b) * H(t) |
| 2*a / (a**2 - s**2) (-a < Re(s) < a, bilateral) | e**(-a*\|t\|) |
| sqrt(pi/a) * e**(s**2 / (4*a)) (bilateral) | e**(-a*t**2) |
| **Logarithms and branch cuts** | |
| -ln(s) / s - gamma_E / s | ln(t) * H(t) |
| ln((s + a) / (s + b)) | (e**(-b*t) - e**(-a*t)) / t * H(t) |
| ln((s**2 + a**2) / s**2) | 2 * (1 - cos(a*t)) / t * H(t) |
| ln((s + a) / (s - a)) (Re(s) > \|a\|) | 2 * sinh(a*t) / t * H(t) |
| **Trigonometric and damped oscillatory** | |
| 1 / (s**2 + w**2) | sin(w*t) / w * H(t) |
| s / (s**2 + w**2) | cos(w*t) * H(t) |
| 1 / ((s + a)**2 + w**2) | e**(-a*t) * sin(w*t) / w * H(t) |
| (s + a) / ((s + a)**2 + w**2) | e**(-a*t) * cos(w*t) * H(t) |
| 2*w*s / (s**2 + w**2)**2 | t * sin(w*t) * H(t) |
| (s**2 - w**2) / (s**2 + w**2)**2 | t * cos(w*t) * H(t) |
| 1 / (s**2 + w**2)**2 | (sin(w*t) - w*t*cos(w*t)) / (2*w**3) * H(t) |
| atan(w / s) | sin(w*t) / t * H(t) |
| **Hyperbolic** | |
| 1 / (s**2 - a**2) (Re(s) > \|a\|) | sinh(a*t) / a * H(t) |
| s / (s**2 - a**2) (Re(s) > \|a\|) | cosh(a*t) * H(t) |
| 1 / ((s + b)**2 - a**2) | e**(-b*t) * sinh(a*t) / a * H(t) |
| (s + b) / ((s + b)**2 - a**2) | e**(-b*t) * cosh(a*t) * H(t) |
| **Special functions and diffusion kernels** | |
| 1 / sqrt(s**2 + a**2) | J_0(a*t) * H(t) |
| (sqrt(s**2 + a**2) - s)**n / sqrt(s**2 + a**2) | a**n * J_n(a*t) * H(t) |
| 1 / sqrt(s**2 - a**2) (Re(s) > \|a\|) | I_0(a*t) * H(t) |
| e**(-a * sqrt(s)) (a > 0) | a * e**(-a**2 / (4*t)) / (2*sqrt(pi)*t**(3/2)) * H(t) |
| e**(-a * sqrt(s)) / s (a >= 0) | erfc(a / (2*sqrt(t))) * H(t) |
| e**(-a * sqrt(s)) / sqrt(s) (a >= 0) | e**(-a**2 / (4*t)) / sqrt(pi*t) * H(t) |
| e**(s**2 / (4*a**2)) * erfc(s / (2*a)) / s | erf(a*t) * H(t) |
| s**(alpha - 1) / (s**alpha + a) | E_alpha(-a * t**alpha) * H(t) (Mittag-Leffler) |
| (s - 1)**n / s**(n+1) | L_n(t) * H(t) (Laguerre polynomial) |
| atan(1/s) / s | Si(t) * H(t) |

==================== ADVANCED ====================

Advanced Inverse Laplace & Numerical Bromwich Rules:

Matrix Resolvent Inversion: L**(-1){(s*I - A)**(-1)}(t) -> e**(t*A) * H(t) (via spectral / Cayley-Hamilton / Pade)
LTI Transfer Matrix Inversion: L**(-1){C*(s*I - A)**(-1)*B + D}(t) -> C * e**(t*A) * B * H(t) + D * delta(t)
Fractional Power Inversion (alpha > 0): L**(-1){s**(-alpha) * F(s)}(t) -> I**alpha f(t) = (1/Gamma(alpha)) * integral(0..t) (t - tau)**(alpha-1) * f(tau) dtau
Talbot Contour Deformation: deform Bromwich line Re(s)=c into parabolic/cotangent contour wrapping negative real axis for O(e**(-alpha*N)) convergence
Gaver-Stehfest Real-Axis Algorithm: f(t) ≈ (ln(2)/t) * sum_(k=1..2M) V_k * F(k*ln(2)/t)
Fourier-Series (Weeks / Dubner-Abate) Inversion: f(t) ≈ (e**(c*t)/T) * (F(c)/2 + sum_(k=1..N) Re(F(c + i*k*pi/T)*e**(i*k*pi*t/T)))

Inverted Catalog Pairs (all F(s) -> f(t) from laplace-transforms.md):

| expression F(s) | inverse laplace transform f(t) |
|-----------------|--------------------------------|
| 1, all s in C | delta(t) |
| e**(-a*s), all s in C | delta(t - a) (a >= 0) |
| s**n, all s in C | delta^(n)(t) |
| 1 / s, Re(s) > 0 | 1 = H(t) (unit step) |
| e**(-a*s) / s, Re(s) > 0 | H(t - a) (a >= 0) |
| 1 / s**2, Re(s) > 0 | t (unit ramp) |
| n! / s**(n+1), Re(s) > 0 | t**n (n >= 0 integer) |
| Gamma(p + 1) / s**(p+1), Re(s) > 0 | t**p (p > -1 real) |
| sqrt(pi / s), Re(s) > 0 | 1 / sqrt(t) |
| sqrt(pi) / (2 * s**(3/2)), Re(s) > 0 | sqrt(t) |
| (1 - e**(-s*T)) / s, all s | rect((t - T/2) / T) (pulse on [0, T]) |
| (1 / s) * tanh(s*T / 4), Re(s) > 0 | Square wave (period T, +-1) |
| 1/(T*s**2) - e**(-s*T)/(s*(1 - e**(-s*T))), Re(s) > 0 | Sawtooth wave (period T, t/T mod 1) |
| 1 / (s - a), Re(s) > Re(a) | e**(a*t) |
| 1 / (s + a), Re(s) > -Re(a) | e**(-a*t) |
| 1 / (s - a)**2, Re(s) > Re(a) | t * e**(a*t) |
| n! / (s - a)**(n+1), Re(s) > Re(a) | t**n * e**(a*t) |
| Gamma(p + 1) / (s + a)**(p+1), Re(s) > -Re(a) | t**p * e**(-a*t) (p > -1) |
| (1/2)*sqrt(pi/a)*e**(s**2/(4*a))*erfc(s/(2*sqrt(a))), all s | e**(-a*t**2) (causal, a > 0) |
| sqrt(pi/a) * e**(s**2 / (4*a)), all s | e**(-a*t**2) (bilateral, a > 0) |
| 2*a / (a**2 - s**2), -a < Re(s) < a | e**(-a*\|t\|) (bilateral, a > 0) |
| 1 / ((s - a)*(s - b)), Re(s) > max(Re(a), Re(b)) | (e**(a*t) - e**(b*t)) / (a - b) |
| -(ln(s) + gamma_E) / s, Re(s) > 0 | ln(t) |
| ((ln(s) + gamma_E)**2 + pi**2/6) / s, Re(s) > 0 | ln(t)**2 |
| (n! / s**(n+1)) * (H_n - gamma_E - ln(s)), Re(s) > 0 | t**n * ln(t) |
| e**(a*s) * E_1(a*s) / s, Re(s) > 0 | ln(1 + t/a) (a > 0) |
| w / (s**2 + w**2), Re(s) > 0 | sin(w*t) |
| s / (s**2 + w**2), Re(s) > 0 | cos(w*t) |
| w / ((s + a)**2 + w**2), Re(s) > -Re(a) | e**(-a*t) * sin(w*t) |
| (s + a) / ((s + a)**2 + w**2), Re(s) > -Re(a) | e**(-a*t) * cos(w*t) |
| 2*w*s / (s**2 + w**2)**2, Re(s) > 0 | t * sin(w*t) |
| (s**2 - w**2) / (s**2 + w**2)**2, Re(s) > 0 | t * cos(w*t) |
| atan(w / s), Re(s) > 0 | sin(w*t) / t |
| 2*w**2 / (s * (s**2 + 4*w**2)), Re(s) > 0 | sin(w*t)**2 |
| (s**2 + 2*w**2) / (s * (s**2 + 4*w**2)), Re(s) > 0 | cos(w*t)**2 |
| a / (s**2 - a**2), Re(s) > \|Re(a)\| | sinh(a*t) |
| s / (s**2 - a**2), Re(s) > \|Re(a)\| | cosh(a*t) |
| a / ((s + b)**2 - a**2), Re(s) > \|Re(a)\| - Re(b) | e**(-b*t) * sinh(a*t) |
| (s + b) / ((s + b)**2 - a**2), Re(s) > \|Re(a)\| - Re(b) | e**(-b*t) * cosh(a*t) |
| (1/(2*a))*(psi((s+2*a)/(4*a)) - psi(s/(4*a))) - 1/s, Re(s) > 0 | tanh(a*t) |
| (1/(2*a))*(psi((s+3*a)/(4*a)) - psi((s+a)/(4*a))), Re(s) > -a | sech(a*t) |
| 1 / s**2, Re(s) > 0; bilateral: 2 / s**2 does not converge globally (split +-t) | \|t\| (causal = t) |
| 1 / s, Re(s) > 0; bilateral: 2/s on imaginary axis P.V. | sign(t) (causal = 1) |
| e**(-s) / (s * (1 - e**(-s))), Re(s) > 0 | floor(t) |
| 1 / (s * (1 - e**(-s))), Re(s) > 0 | ceil(t) |
| 1/s**2 - e**(-s)/(s*(1 - e**(-s))), Re(s) > 0 | frac(t) = t - floor(t) |
| 1 / sqrt(s**2 + a**2), Re(s) > \|Im(a)\| | J_0(a*t) (Bessel 1st kind) |
| (sqrt(s**2 + a**2) - s)**n / (a**n * sqrt(s**2 + a**2)), Re(s) > \|Im(a)\| | J_n(a*t) (n >= 0) |
| 1 / sqrt(s**2 - a**2), Re(s) > \|Re(a)\| | I_0(a*t) (Modified Bessel) |
| (s - sqrt(s**2 - a**2))**n / (a**n * sqrt(s**2 - a**2)), Re(s) > \|Re(a)\| | I_n(a*t) (n >= 0) |
| acosh(s / a) / sqrt(s**2 - a**2) (s > a > 0) | K_0(a*t) |
| (1 / s) * e**(s**2 / (4*a**2)) * erfc(s / (2*a)), Re(s) > 0 | erf(a*t) |
| sqrt(a) / (s * sqrt(s + a)), Re(s) > 0 | erf(sqrt(a*t)) |
| (1 / s) * e**(-a * sqrt(s)), Re(s) > 0 | erfc(a / (2*sqrt(t))) (a >= 0) |
| (1 / s) * atan(1 / s), Re(s) > 0 | Si(t) |
| -ln(1 + s**2) / (2 * s), Re(s) > 0 | Ci(t) |
| -ln(1 + s/a) / s, Re(s) > 0 | Ei(-a*t) (a > 0) |
| (s - 1)**n / s**(n+1), Re(s) > 0 | L_n(t) (Laguerre polynomial) |
| s**(alpha - 1) / (s**alpha + a), Re(s) > \|a\|**(1/alpha) | E_alpha(-a*t**alpha) (Mittag-Leffler) |
| s**n * F(s) - sum_(k=0..n-1) s**(n-1-k) * f^(k)(0-) | f^(n)(t) |
| (-1)**n * F^(n)(s) | t**n * f(t) |
| n! / (s - a)**(n+1) | t**n * e**(a*t) |
| (s - 1)**n / s**(n+1) | L_n(t) |
| 1 / s**2, Re(s) > 0 | ReLU(t) = max(0, t) (causal) |
| sum_(n=0..inf) (-1)**n / (s + n) = (1/(2*s)) + ... (digamma form), Re(s) > 0 | sigmoid s(t) (causal) |
| 1/s**2 + sum_(n=1..inf) (-1)**(n-1) / (n*(s + n)), Re(s) > 0 | Softplus(t) = ln(1 + e**t) (causal) |
| 1 / s**2, Re(s) > 0 | ELU(t) (causal = t) |
| lambda / (s + lambda), Re(s) > -lambda | Exponential(lambda) PDF |
| (beta / (s + beta))**alpha, Re(s) > -beta | Gamma(alpha, beta) PDF |
| e**(-mu*s + (1/2)*sigma**2*s**2), all s | Normal(mu, sigma) PDF (bilateral) |
| e**(lambda * (e**(-s) - 1)), all s | Poisson(lambda) PMF (discrete) |
| (e**(-a*s) - e**(-b*s)) / (s*(b - a)), all s | Uniform(a, b) PDF (0 <= a < b) |
| E[e**(-s*X_t)] = e**(-t * Psi(s)), Re(s) >= 0 | Levy subordinator X_t (Laplace exponent Psi) |
| (s*I - A)**(-1), Re(s) > alpha(A) | e**(t*A) (matrix exponential) |
| s*(s**2*I + A**2)**(-1) / A*(s**2*I + A**2)**(-1) | cos(t*A) / sin(t*A) (matrix) |
| 1 / sqrt(s), Re(s) > 0 | 1 / sqrt(pi*t) |
| 1 / s**(3/2), Re(s) > 0 | 2 * sqrt(t / pi) |
| e**(-a*sqrt(s)) / sqrt(s), a >= 0 | e**(-a**2 / (4*t)) / sqrt(pi*t) |
| e**(-a*sqrt(s)), a > 0 | a * e**(-a**2 / (4*t)) / (2*sqrt(pi)*t**(3/2)) |
| sqrt(pi)*a / (2*s**(3/2)) * e**(-a**2 / (4*s)) | sin(a*sqrt(t)) |
| e**(-a**2 / (4*s)) / sqrt(s) | cos(a*sqrt(t)) / sqrt(pi*t) |
| Gamma(n + 1/2) / s**(n + 1/2) | t**(n - 1/2) |
| (1/2) * ln((s + a) / (s - a)), Re(s) > \|a\| | sinh(a*t) / t |
| ln((s - b) / (s - a)), Re(s) > max(a, b) | (e**(a*t) - e**(b*t)) / t |
| (1/2) * ln((s**2 + b**2) / (s**2 + a**2)), Re(s) > 0 | (cos(a*t) - cos(b*t)) / t |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ReLU | ReLU (=ReLUActivation): max(0,z); z=ai*x+bi |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ELU | ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SLU | SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ReSP | ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PReNU | PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for NLReLU | NLReLU: log(a*max(0,z)+1); z=ai*x+bi |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SineReLU | SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for MinSin | MinSin: sin(z) if z>=0 else z; z=ai*x+bi |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for VLU | VLU: max(0,z)+a*sin(b*z); z=ai*x+bi |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for SoftModT | SoftModT: z*tanh(z/a); z=ai*x+bi |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for SigLU | SigLU: z if z>=0 else tanh(z); z=ai*x+bi |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SaRa | SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for REU | REU: z if z>=0 else a*z*exp(z); z=ai*x+bi |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ADA | ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LADA | LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for OAF | OAF: max(0,z)+z*sigma(z); z=ai*x+bi |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FlattedTSwish | FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePU | RePU: z**p if z>=0 else 0; z=ai*x+bi |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LogLU | LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for Sigmoid | Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GainSigmoidActivation | GainSigmoidActivation: gain/(1+alpha*exp(-beta*x)) |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for Tanh | Tanh / TanhActivation: gain*tanh(a*x+b) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ArcTanActivation | ArcTanActivation: gain*atan(a*x+b) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SigmoidAlgebraic | SigmoidAlgebraic: sigma(t) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TripleStateSigmoidActivation | TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SRSActivation | SRSActivation: x/(x/a+exp(-x/b)) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SCActivation | SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for HexpoActivation | HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SincSigmoid | SincSigmoid: sin(sigma(x))/sigma(x) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SigmoidGumbelActivation | SigmoidGumbelActivation: sigma(x)*exp(-exp(-x)) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NewSigmoidActivation | NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x)) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RootASigmoidActivation | RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x))) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogLogActivation | LogLogActivation / Gompertz: exp(-exp(-x)) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CLogLogActivation | CLogLogActivation: 1-exp(-exp(-x)) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CLogLogMActivation | CLogLogMActivation: 1-sc*exp(-pw*exp(-x)) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SechSigActivation | SechSigActivation: (x+1/cosh(x))*sigma(x) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PSechSigActivation | PSechSigActivation: (x+a/cosh(x+a))*sigma(x) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TanhSigActivation | TanhSigActivation: (x+tanh(x))*sigma(x) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PTanhSigActivation | PTanhSigActivation: (x+a*tanh(x+a))*sigma(x) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MSAF | MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RootSigActivation | RootSigActivation: a*x/(1+sqrt(1+(a*x)**2)) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for VariantRootSigActivation | VariantRootSigActivation: x/(abs(x)+a) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for StretchedExponential | StretchedExponential: exp(-abs(x)**beta) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for BetaSoftplus | BetaSoftplus: log(1+exp(bb*x))/bb |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AlgebraicSigmoid | AlgebraicSigmoid: x/sqrt(1+x**2) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for S3 | S3: sigma(x) if x<0 else x/(1+abs(x)) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for S4 | S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SILU | SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GainSILUActivation | GainSILUActivation: x*gain/(1+alpha*exp(-beta*x)) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GELU | GELU / GELUActivation (erf): x*Phi(u) |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for GELUActivation | GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3))) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GELUActivation | GELUActivation (sigmoid approx): x*sigma(1.702*x) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SGELUActivation | SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2))) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CaLUActivation | CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LaLUActivation | LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CoLUActivation | CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TripleStateSwishActivation | TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GeneralizedSwishActivation | GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ExponentialSwishActivation | ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for DerivativeSigmoidActivation | DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GiSHActivation | GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for LogishActivation | LogishActivation: z*log(1+sigma(z)); z=a*x+b |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogLogishActivation | LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ExpExpishActivation | ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SelfArctanActivation | SelfArctanActivation: z*atan(z); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PLogishActivation | PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for PhishActivation | PhishActivation: z*tanh(z*Phi(z)); z=a*x+b |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SuishActivation | SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for TSReLUActivation | TSReLUActivation: z*tanh(sigma(z)); z=a*x+b |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for TBSReLUActivation | TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for LogSigmoidActivation | LogSigmoidActivation: log(sigma(z)); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for dSiLUActivation | dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for DoubleSiLUActivation | DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MSiLUActivation | MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TSiLUActivation | TSiLUActivation: tanh(z*sigma(z)); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ASiLUActivation | ASiLUActivation: atan(z*sigma(z)); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SwATActivation | SwATActivation: z*sigma(atan(z)); z=a*x+b |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for RSechActivation | RSechActivation: z/cosh(z); z=a*x+b |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for LiSHTActivation | LiSHTActivation: z*tanh(z); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SoftPlusActivation | SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SmishActivation | SmishActivation: a*zz*tanh(log(1+sigma(b*zz))) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MishActivation | MishActivation: z*tanh(log(1+exp(z))); z=a*x+b |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhExpActivation | TanhExpActivation: z*tanh(exp(z)); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SerfActivation | SerfActivation: z*erf(log(1+exp(z))); z=a*x+b |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EANAFActivation | EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SinSigActivation | SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SiELUActivation | SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MaxSig | MaxSig: max(x, sigma(x)) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ThLU | ThLU: x if x >= 0 else tanh(x/2) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for DiffELU | DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x)) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SELU | SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326 |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RSigELU | RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1 |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RSigELUD | RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1 |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HardReLUE | HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1 |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ELiSH | ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HardELiSH | HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LSReLU | LSReLU: x/(1+\|x\|) for x <= 0; x for 0 < x < b; log(a*x+1) + \|log(a*b+1) - b\| for x >= b |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for EACU | EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \|a\|**x)) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LReLU | LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0 |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for IpLU | IpLU: x for x >= 0 else 1/(1+\|x\|**a) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PoLU | PoLU: x for x >= 0 else (1-x)**(-a) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SoftmaxActivation | SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for BetaSoftmaxActivation | BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SoftMax2d | SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SoftMin | SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogSumExp | LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Sparsemax | Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\|S\|, S = {i: 1 + k*x_(k) > sum_{j<=k} x_(j)} |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Entmax1_5 | Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1 |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for EntmaxBisect | EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SQMAX | SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SoftPlus | SoftPlus: ln(1 + e**x) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Exponential | Exponential: e**(-x) |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ETanh | ETanh: a*e**x*tanh(x) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Symexp | Symexp: sign(x)*(e**\|x\| - 1) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LAF | LAF: 1 + sign(x)*ln(\|x\|) |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for LogCosh | LogCosh: ln(cosh(x)) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GudermannianFunction | GudermannianFunction: (2/pi)*atan(sinh(x)) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Arctid | Arctid: atan(x)**2 - x |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CombHSine | CombHSine: sinh(a*x) + asinh(a*x) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ModifiedArcSinh | ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\|x\|) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HyperSinh | HyperSinh: sinh(x)/3 for x > 0 else x**3/4 |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for HcLSH | HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HybridReLUSigmoid | HybridReLUSigmoid: relu(x) + x*sigma(x) |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Snake | Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SBAF | SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PUAF | PUAF: \|x\|**a for x > c; \|x\|**a*g(x) for -c <= x <= c, g = (c+x)**b/((c+x)**b + (c-x)**b); 0 for x < -c |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ArandaOrdaz | ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PMAF | PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PRBF | PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \|x\| > a else exp(-(x/b)**2) |
| finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for Polyexp | Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Wave | Wave: (1 - x**2)*e**(-a*x**2) |
| finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for NCU | NCU: x - x**3 |
| finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for SPOCU | SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3 |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Probit | Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Logit | Logit: ln(x/(1-x)) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SmoothHardTanh | SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NIPUNA | NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0 |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Sinc | Sinc: sin(pi*x)/(pi*x), f(0)=1 |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for MexicanHatTanh | MexicanHatTanh: tanh(x)*cos(omega*x) |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for WaveletActivation | WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for UniversalQuantumActivation | UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u} |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MultiQuadratic | MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e] |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for InverseMultiQuadratic | InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e] |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ChaoticActivations | ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1) |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ChaoticActivations | ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim) |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ChaoticActivations | ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim) |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ECTR | ECTR: mode regular: max(tanh(ln(\|x\|+eps)), relu(x)) = x for x > 0; (x**2-1)/(x**2+1) for x < -1; 0 for -1 <= x <= 0; mode lstm: a*(tanh(x**2) + relu(x)) |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for KDAC | KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for kWTA | kWTA: x_i if i in topk(x, k, dim) else 0 |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for VBAF | VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for VAFSplineInterpolationAF | VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for DY_ReLU | DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RandNNAcT | RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \|\|x-b\|\|_2 over dim (keepdim); step: y = 1[a*x+b<=0]; mod: y = sqrt(r**2 + b**2), r = \|\|x-a\|\|_2 |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for KernelAcT | KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS_General | EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS1 | EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS2 | EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EIS3 | EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6) |
| fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalAdaptiveAF | FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSoftPlus | FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z)) |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for FractionalTanh | FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSILU1 | FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSILU2 | FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z) |
| fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalGELU1 | FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2))) |
| fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalGELU2 | FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z) |
| fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalELU | FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalALU | FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalReLU | FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalLReLU | FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5 |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalPReLU | FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5 |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ApproxFractionalALU | ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LAAF | LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NeuronAdaptiveAF | NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SpecialNAF | SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MTLU | MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for CPN | CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for Variant_CPN | Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LuTU | LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Variant_LuTU | Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Maxout | Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Maxout_ | Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ABU | ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MoGU_ | MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MinMaxABU | MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for TCA | TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for TCAv2 | TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for APAF | APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GABU | GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for DeepKroneckerNN | DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for RowdyAF | RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SLAF | SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i |
| finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for ChPAF | ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i |
| finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for LPAF | LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i |
| finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for HPAF | HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for MoGU | MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for FourierSeries | FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PAU | PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SafePAU | SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i)) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RPAU | RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ERA | ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator) |
| finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for OPAU | OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SafeOPAU | SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ARBF | ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PGELU | PGELU: y = x*Phi(x/a), per-element a |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GEU | GEU: y = Phi(x/a), per-element a (Gaussian error unit) |
| fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for SGT | SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MeLU | MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for APLU | APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for APALU | APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SPLASH | SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MBA | MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SIAF | SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SplineInterpolationAF | SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TruG | TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ARiA | ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params |
| fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for MWF | MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ExpCos | ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered) |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for AdaptiveGabor | AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for IterativeRefractoryReLU | IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for RefractoryReLU | RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for OGAB | OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for RationalTanh5_4 | RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for AdACT | AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MetaACON | MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16 |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PReLU | PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FunPReLU | FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SAU | SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SMU | SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2 |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ErfReLU | ErfReLU: x if x>=0 else a*erf(x) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RMAF | RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PVLU | PVLU: relu(x) + a*sin(b*x) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HexaReLU | HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for NParameterSplineReLU | NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SoftExponential | SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PDELU | PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EDELU | EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PELU | PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AdaptiveCombinationReLU | AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSKU | RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSHU | RePSHU: 2*x - RePSKU(x) if x>=b else 0 |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSU | RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PFPLUS | PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ReLTanh | ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5] |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for BLU | BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ReBLU | ReBLU: BLU(x) if x>0 else 0 |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AOAF | AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for DReLU | DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ChaoticReLU | ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AELU | AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for SAVEInspiredSin | SAVEInspiredSin: a*sin(b*x+c) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SAVEInspiredExp | SAVEInspiredExp: a*e**(b*x) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SAVEInspiredPow | SAVEInspiredPow: a*x**(1-b) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredPowReLU | SAVEInspiredPowReLU: a*relu(x)**b |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SAVEInspiredExpSig | SAVEInspiredExpSig: e**x/(1+e**(-a*x)) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredLinDiv | SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d)) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredFuncReLU | SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredReluFunc | SAVEInspiredReluFunc: relu(f_1(x)*f_2(x)) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AdaptiveSigmoid | AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2 |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ASSF | ASSF: sigma(a*x) |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft | TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TanhSoft1 | TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1 |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft2 | TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8 |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft3 | TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1 |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PSF | PSF: sigma(x)**m |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GRA | GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8 |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for TunedSoftmax | TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LNORM | LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GLSoftmax | GLSoftmax: softmax(LNORM(x)) over dim |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PNORM | PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GPSoftmax | GPSoftmax: softmax(PNORM(x)) over dim |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for FunctionalSoftMax | FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MSRF | MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for StepPlus | StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for BipolarPlus | BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SReLUPlus | SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for TSAFPlus | TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HardShrinkPlus | HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MeLUPlus | MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ELUPlus | ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SignReLU | SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SignReLUPlus | SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MishPlus | MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AdaptiveSwish | AdaptiveSwish: x*sigma(a*x) (uses ASSF) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ACON_B | ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ACORN_C | ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PATS | PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for AQuLU | AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SinLU | SinLU: (x + a*sin(b*x))*sigma(x) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ErfAct | ErfAct: x*erf(a*e**(b*x)) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PSerf | PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Swim | Swim: 0.5*x*(1 + a*x/sqrt(1+x**2)) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ComplexActivation | ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ModReLU | ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for zReLU | zReLU: z if 0<=arg(z)<=pi/2 else 0 |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSigmoid | ComplexSigmoid: 1/(1+e**(-z)) (holomorphic) |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ComplexTanh | ComplexTanh: sinh(z)/cosh(z) (holomorphic) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSiLU | ComplexSiLU: z*sigma(z) (holomorphic) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSoftplus | ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexMish | ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus) |
| causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ComplexGELU | ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ComplexSoftsign | ComplexSoftsign: z/(1+abs(z)) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexGLU | ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexLogSigmoid | ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log) |
| rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ComplexSinc | ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexSoftmax | ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexLogSoftmax | ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexCustomStringActivationLayer | ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ConvolutionActivation | ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GatedLinearUnits | GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GLUActivation | GLUActivation: f1(x1)*f2(x2) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GTUActivation | GTUActivation: tanh(x1)*sigma(x2) |
| causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ReGLUActivation | ReGLUActivation: x1*relu(x2) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GEGLUActivation | GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SwiGLUActivation | SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable) |
| erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EGLUActivation | EGLUActivation: x1*e**(-x2**2) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LiGLUActivation | LiGLUActivation: x1*x2 (bilinear) |
| causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SEGLUActivation | SEGLUActivation: sigma(x1)*e**(x2) |
| causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CustomStringActivationLayer | CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k |
| sum_(k=0..n) a_k * k! / s**(k+1), Re(s) > 0 | Polynomial sum_(k=0..n) a_k * t**k |
| (s - 1)**n / s**(n+1), Re(s) > 0 | Laguerre L_n(t) |
| (sqrt(s**2 + a**2) - s)**n / (a**n * sqrt(s**2 + a**2)) | Bessel J_n(a*t) |
| (s*I - A)**(-1), Re(s) > max Re(lambda(A)) | Matrix exponential e**(t*A) |
| Y(s) = C*(s*I - A)**(-1)*B * U(s) | LTI system y(t) = integral(0..t) C*e**((t-tau)*A)*B*u(tau) dtau |
| discrete bilateral Laplace-Mellin transform of sum a_n * delta(t - ln n) | Dirichlet series sum a_n * n**(-s) (t = ln n) |
| Z-transform X(z) evaluated at z = e**(s*T) | Sampled signal sum x[n]*delta(t - n*T) |
| integral(0..inf) f(t) * e_(-s)(sigma(t), 0) Delta t | Time-scale Laplace transform L_T{f}(s) |
| E[e**(-s*W_t)] = e**((1/2)*t*s**2) | Brownian motion W_t (bilateral/MGF) |
| E[e**(-s*X_t)] = e**(-t * (a*s + integral(0..inf) (1 - e**(-s*x)) nu(dx))) | Levy-Khintchine Laplace exponent |

==================== PDE, MATRIX, AND STOCHASTIC INVERSE LAPLACE ====================

Domain-Specific Inverse Laplace Table:

| expression F(s) | inverse laplace transform f(t) |
|-----------------|--------------------------------|
| e**(-x * sqrt(s / alpha)) / s (Heat PDE, x > 0) | erfc(x / (2 * sqrt(alpha * t))) * H(t) |
| e**(-x * sqrt(s**2 + a**2) / c) (Wave/Telegrapher) | shifted delta + Bessel I_1 kernel for t > x/c |
| s*(s**2*I + A**2)**(-1) (matrix) | cos(t * A) * H(t) |
| A*(s**2*I + A**2)**(-1) (matrix) | sin(t * A) * H(t) |
| (beta / (s + beta))**alpha | Gamma(alpha, beta) PDF |
| e**(-t * Psi(s)) (Levy subordinator) | transition density p_t(x) on [0, inf) |

==================== BROMWICH INVERSION THEORY, CONDITIONS, AND RESIDUE METHODS ====================

Bromwich Integral Conditions And Contour Deformation:

Bromwich Inversion Theorem: if f is of exponential order sigma_0 with F = L{f} and f is of bounded variation near t, then for every c > sigma_0, (1/(2*pi*i)) * PV integral(c-i*inf..c+i*inf) F(s)*e**(s*t) ds = (f(t+) + f(t-))/2 for t > 0, = f(0+)/2 at t = 0, and = 0 for t < 0
Independence Of c: the Bromwich value does not depend on c in (sigma_0, inf) because F is analytic in Re(s) > sigma_0 and F(s)*e**(s*t) decays on the horizontal segments joining two vertical lines (Cauchy)
Absolute Convergence Condition: if integral(-inf..inf) abs(F(c + i*w)) dw < inf then f(t) = (e**(c*t)/(2*pi)) integral F(c + i*w)*e**(i*w*t) dw is continuous and abs(f(t)) <= C*e**(c*t); F = O(abs(s)**(-2)) as abs(s) -> inf suffices
Conditional Convergence: if only F(s) = O(1/abs(s)) the integral converges as a principal value (Dirichlet-Jordan) with f(0+)/2 at the jump at t = 0; a limit F(s) -> f(0+)/s corresponds to a jump of f at 0
Necessary Conditions On F: if F is the transform of a locally integrable function of exponential order then F is analytic in a right half-plane and F(sigma) -> 0 as sigma -> +inf; F(s) = 1, s, e**s, sqrt(s) are therefore not transforms of ordinary functions
Impulsive Part From Behaviour At Infinity: F(s) -> c != 0 as s -> inf means f contains c*delta(t); F(s) ~ c*s**n gives c*delta^(n)(t) (strictly proper rational F gives a locally integrable f)
Causality Of The Inverse: the unilateral inverse is zero for t < 0; the bilateral inverse depends on the ROC strip (poles left of the strip give causal parts, poles right of the strip give anti-causal parts)
Bilateral Inversion By ROC: for rational B(s) the inverse is sum over poles left of the ROC of e**(p*t)*H(t) terms (residues, causal) minus residues of poles right of the ROC times e**(p*t)*H(-t); e.g. 1/((s + 1)*(s - 1)) has three inverses for Re(s) > 1, -1 < Re(s) < 1, Re(s) < -1
Bilateral Inversion Example: 1/((s + 1)*(s - 1)) on -1 < Re(s) < 1 is -(1/2)*e**(-abs(t)); on Re(s) > 1 it is sinh(t)*H(t); on Re(s) < -1 it is -sinh(t)*H(-t)
Jordan Lemma Condition: if F(s) -> 0 uniformly on the arc C_R = {abs(s - c) = R, Re(s) <= c} (for example abs(F) <= M/R**k, k > 0) then integral over C_R of F(s)*e**(s*t) ds -> 0 for t > 0
Closing To The Left: for t > 0, if F is meromorphic with F -> 0 on large left arcs, f(t) = sum over all poles s_k of Res(F(s)*e**(s*t), s_k); for t < 0 close to the right and obtain 0 (no singularities right of the line)
Closing For Entire Exponentials: for factors e**(-a*s) (a > 0) the left arc estimate holds only for t > a; for t < a one closes to the right and the inverse vanishes (second shifting theorem derived from the Bromwich integral)
Residue At A Simple Pole: Res(F(s)*e**(s*t), s_0) = lim_(s->s_0) (s - s_0)*F(s)*e**(s_0*t); for F = P/Q with Q(s_0) = 0 != Q'(s_0) this is P(s_0)*e**(s_0*t)/Q'(s_0)
Residue At A Pole Of Order m: Res(F(s)*e**(s*t), s_0) = (1/(m-1)!) * lim_(s->s_0) d**(m-1)/ds**(m-1) [(s - s_0)**m * F(s) * e**(s*t)]
Heaviside Expansion Theorem: F = P/Q with deg P < deg Q and distinct simple roots s_k of Q gives f(t) = sum_k P(s_k)*e**(s_k*t)/Q'(s_k) * H(t)
Heaviside Expansion Zero Root: if Q(s) = s*R(s) the pole at 0 contributes the constant P(0)/R(0) (the final value when all other poles are in the open LHP)
Heaviside Cover-Up Rule: the coefficient of 1/(s - s_k) in the partial fraction expansion of a simple pole is lim_(s->s_k) (s - s_k)*F(s) (cover the factor and evaluate)
Heaviside Repeated Poles: for a pole of order m at s_k, F = sum_(j=1..m) A_(k,j)/(s - s_k)**j + ..., A_(k,j) = (1/(m-j)!) d**(m-j)/ds**(m-j) [(s - s_k)**m * F(s)] at s_k, and f = sum A_(k,j)*t**(j-1)*e**(s_k*t)/(j-1)!
Complex Conjugate Pole Pair: if F has real coefficients and a simple pole at p = alpha + i*beta with residue coefficient A, the pair contributes 2*e**(alpha*t)*(Re(A)*cos(beta*t) - Im(A)*sin(beta*t))
Real Symmetry: F(conj(s)) = conj(F(s)) iff f is real-valued
Partial Fraction Existence: every proper rational function is a unique sum of terms A/(s - p)**j (complex poles p) or, over the reals, terms A/(s - p)**j and (B*s + C)/(s**2 + b*s + c)**j with b**2 < 4*c
Quadratic Factor Inverse: (B*s + C)/((s + a)**2 + w**2) -> e**(-a*t)*(B*cos(w*t) + ((C - a*B)/w)*sin(w*t))*H(t) (w > 0)
Repeated Quadratic Factor: 1/((s + a)**2 + w**2)**2 -> e**(-a*t)*(sin(w*t) - w*t*cos(w*t))/(2*w**3)*H(t)
Table Of Cases: distinct real poles give sums of e**(-a_k*t); a repeated real pole of order m gives t**(j-1)*e**(-a*t) for j <= m; complex pairs give damped sinusoids; repeated complex pairs give t**(j-1)*e**(-a*t)*(cos, sin)(w*t)
Convolution Method: L**(-1){F(s)*G(s)} = (f * g)(t) = integral(0..t) f(u)*g(t - u) du; useful when F or G is not rational, e.g. L**(-1){1/(s*sqrt(s))} = 1 * (1/sqrt(pi*t)) = 2*sqrt(t/pi)
Series Inversion: if F(s) = sum_(n>=0) a_n/s**(n+1) converges for abs(s) > R then f(t) = sum_(n>=0) a_n*t**n/n! is entire of exponential type at most R
Series Inversion Fractional Powers: F(s) = sum_n a_n*s**(-nu_n) with nu_n > 0 gives f(t) = sum_n a_n*t**(nu_n - 1)/Gamma(nu_n), when the series converges suitably
Large s To Small t: if F(s) ~ sum_n a_n/s**(lambda_n + 1) as s -> inf (lambda_n increasing, > -1) then f(t) ~ sum_n a_n*t**(lambda_n)/Gamma(lambda_n + 1) as t -> 0+ (inverse Watson lemma; requires regularity of f)
Small s To Large t: if F(s) ~ c*s**(-rho) as s -> 0+ with rho > 0 and f eventually monotone then f(t) ~ c*t**(rho - 1)/Gamma(rho) as t -> inf (Karamata, monotone density)
Rightmost Singularity Dominates: if F has its rightmost singularity at s_0 with F(s) ~ A*(s - s_0)**(-beta) then f(t) ~ A*t**(beta - 1)*e**(s_0*t)/Gamma(beta) as t -> inf (beta not in -N)
Hankel Contour Formula: 1/Gamma(z) = (1/(2*pi*i)) integral over the Hankel contour (from -inf below the cut, around 0, back to -inf above) of e**u*u**(-z) du, giving L**(-1){s**(-z)} = t**(z-1)/Gamma(z) for all complex z
Branch Cut Inversion: for F with a branch cut on (-inf, 0] and no other singularities, f(t) = (1/(2*pi*i)) integral(0..inf) [F(r*e**(-i*pi)) - F(r*e**(i*pi))]*e**(-r*t) dr, provided the small circle around 0 contributes nothing (s*F(s) -> 0 as s -> 0)
Branch Cut Real Form: if F(conj(s)) = conj(F(s)) then f(t) = (1/pi) integral(0..inf) Im(F(r*e**(-i*pi)))*e**(-r*t) dr (cut contribution), plus residues of poles off the cut
Branch Cut Example: F(s) = 1/sqrt(s): F(r*e**(-i*pi)) = i/sqrt(r), so f(t) = (1/pi) integral(0..inf) r**(-1/2)*e**(-r*t) dr = 1/sqrt(pi*t)
Branch Cut Example Log: F(s) = ln(s)/s with cut on (-inf, 0]: contributions from the cut and the pole at 0 combine to -(ln(t) + gamma_E)*H(t)
Stieltjes Inversion Formula: if F(s) = integral(0..inf) mu(dx)/(s + x) then mu has density (1/pi)*Im F(-x - i*eps) as eps -> 0+, and L**(-1){F}(t) = integral(0..inf) e**(-x*t) mu(dx)
Essential Singularity At 0: F(s) = e**(a/s) has f(t) = delta(t) + sqrt(a/t)*I_1(2*sqrt(a*t)); the residue of e**(a/s)*e**(s*t) at the essential singularity s = 0 is sum_(k>=0) a**(k+1)*t**k/(k!*(k+1)!)
Essential Singularity Oscillatory: F(s) = e**(-a/s) has f(t) = delta(t) - sqrt(a/t)*J_1(2*sqrt(a*t)); F(s) = e**(-a/s)/s has f(t) = J_0(2*sqrt(a*t))
Essential Singularity At Infinity: F(s) = e**(-a*sqrt(s)) is analytic off the cut with F -> 0 along the right axis but not on the left arc, so the Bromwich integral is deformed to the Hankel contour wrapping the negative real axis
Infinitely Many Poles: F(s) = 1/(s*cosh(a*sqrt(s))) is meromorphic in s with poles s = 0 and s_n = -((2*n + 1)*pi/(2*a))**2; its inverse is a sum of exponentials (large-time series) equal to 2*sum (-1)**n*erfc((2*n + 1)*a/(2*sqrt(t))) (small-time series)
Delay Factor Inversion Window: F(s) = e**(-a*s)/(s + b) has inverse 0 for t < a and e**(-b*(t - a)) for t > a; the infinite sum of left-arc contributions is invalid for t < a
Mittag-Leffler Residue Form: for F(s) = s**(alpha - 1)/(s**alpha + a) with 0 < alpha < 2 the inverse is E_alpha(-a*t**alpha) = (1/alpha)*sum over roots s_k = a**(1/alpha)*e**(i*pi*(2*k + 1)/alpha), abs(arg) < pi, of e**(s_k*t), plus the Hankel branch-cut integral (sin(alpha*pi)/pi) integral(0..inf) r**(alpha-1)*e**(-r*t)*a/(r**(2*alpha) + 2*a*r**alpha*cos(alpha*pi) + a**2) dr
Initial And Final Values In The Inverse: lim_(t->0+) f(t) = lim_(s->inf) s*F(s) and lim_(t->inf) f(t) = lim_(s->0) s*F(s) (when the conditions of the corresponding theorems hold) serve as consistency checks on any inverse
Parseval Check: integral(0..inf) abs(f(t))**2 dt = (1/(2*pi)) integral(-inf..inf) abs(F(i*w))**2 dw when F is analytic in Re(s) >= 0 (f in L2); useful to test a computed inverse
Moment Check: integral(0..inf) f(t) dt = F(0) and integral(0..inf) t*f(t) dt = -F'(0), when these converge
Inverse Of Derivative And Integral: L**(-1){s*F(s) - f(0-)} = f'(t) and L**(-1){F(s)/s} = integral(0-..t) f(u) du; L**(-1){F'(s)} = -t*f(t); L**(-1){F(s)/s**n} = repeated integral
Inverse Of A Product With Exponential: L**(-1){e**(-a*s)*F(s)} = f(t - a)*H(t - a) for a >= 0; for a < 0 the factor e**(-a*s) is a time advance and F must decay faster than any exponential for causality to be restored
Variable Coefficient ODE Reduction: a polynomial coefficient t**m turns into an m-th derivative in s (L{t**m*y} = (-1)**m*Y^(m)), so the order of the equation in s equals the degree of the coefficients; e.g. t*y'' + y' + t*y = 0 gives (s**2 + 1)*Y' + s*Y = 0, Y = 1/sqrt(s**2 + 1), y = J_0(t)
Matrix Resolvent Contour Formula: e**(t*A) = (1/(2*pi*i)) integral over a contour enclosing the spectrum of e**(t*s)*(s*I - A)**(-1) ds (Dunford-Taylor); equal to the Bromwich inverse of the resolvent
Matrix Function From Spectrum: for diagonalisable A = V*Lambda*V**(-1), L**(-1){(s*I - A)**(-1)} = V*e**(t*Lambda)*V**(-1); for a Jordan block of size m at lambda the entries are t**(j)*e**(lambda*t)/j!, j < m
Cayley Hamilton Route: e**(t*A) = sum_(k=0..n-1) c_k(t)*A**k with c_k determined from e**(lambda*t) and its derivatives at the eigenvalues (Lagrange-Sylvester interpolation)
Transfer Function Realisation: given a strictly proper rational G(s) = N(s)/D(s), the impulse response g = L**(-1){G} is sum of modes e**(p_k*t) (times polynomials for repeated poles); a minimal state-space model has dimension deg D

==================== EXTENDED INVERSE LAPLACE PAIR TABLES (NUMERICALLY CHECKED) ====================

Extended Inverse Laplace Pair Table:

| expression F(s) (with ROC) | inverse laplace transform f(t) |
|----------------------------|--------------------------------|
| **Partial fractions with distinct real poles** | |
| (s + c)/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b) | ((c - a)*e**(-a*t) - (c - b)*e**(-b*t))/(b - a) (t > 0; zero for t < 0) |
| s/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct) | -a*e**(-a*t)/((b - a)*(c - a)) - b*e**(-b*t)/((a - b)*(c - b)) - c*e**(-c*t)/((a - c)*(b - c)) (t > 0; zero for t < 0) |
| s**2/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct) | a**2*e**(-a*t)/((b - a)*(c - a)) + b**2*e**(-b*t)/((a - b)*(c - b)) + c**2*e**(-c*t)/((a - c)*(b - c)) (t > 0; zero for t < 0) |
| 1/(s*(s + a)*(s + b)), Re(s) > max(0, -a, -b) (a != b, a, b != 0) | 1/(a*b) + e**(-a*t)/(a*(a - b)) + e**(-b*t)/(b*(b - a)) (t > 0; zero for t < 0) |
| 1/(s*(s + a)*(s + b)*(s + c)), Re(s) > 0 (a, b, c distinct and positive) | 1/(a*b*c) - e**(-a*t)/(a*(b - a)*(c - a)) - e**(-b*t)/(b*(a - b)*(c - b)) - e**(-c*t)/(c*(a - c)*(b - c)) (t > 0; zero for t < 0) |
| **Partial fractions with repeated real poles** | |
| 1/((s + a)**2*(s + b)), Re(s) > -min(a, b) (a != b) | e**(-b*t)/(b - a)**2 + e**(-a*t)*(t/(b - a) - 1/(b - a)**2) (t > 0; zero for t < 0) |
| s/((s + a)**2*(s + b)), Re(s) > -min(a, b) (a != b) | e**(-a*t)*((1 - a*t)/(b - a) + a/(b - a)**2) - b*e**(-b*t)/(a - b)**2 (t > 0; zero for t < 0) |
| 1/(s**3*(s + a)), Re(s) > max(0, -a) | (a**2*t**2/2 - a*t + 1 - e**(-a*t))/a**3 (t > 0; zero for t < 0) |
| 1/(s*(s + a)**3), Re(s) > max(0, -a) | (1 - e**(-a*t)*(1 + a*t + (a*t)**2/2))/a**3 (t > 0; zero for t < 0) |
| s**2/(s + a)**3, Re(s) > -a | e**(-a*t)*(1 - 2*a*t + (a*t)**2/2) (t > 0; zero for t < 0) |
| s/(s + a)**3, Re(s) > -a | e**(-a*t)*(t - a*t**2/2) (t > 0; zero for t < 0) |
| 1/(s + a)**4, Re(s) > -a | t**3*e**(-a*t)/6 (t > 0; zero for t < 0) |
| **Partial fractions with irreducible quadratic factors** | |
| 1/(s**2 + 2*p*s + q), Re(s) > -p (q > p**2; poles -p +- i*sqrt(q - p**2)) | e**(-p*t)*sin(sqrt(q - p**2)*t)/sqrt(q - p**2) (t > 0; zero for t < 0) |
| 1/(s**2 + 2*p*s + q), Re(s) > -p + sqrt(p**2 - q) (p**2 > q, two real poles) | e**(-p*t)*sinh(sqrt(p**2 - q)*t)/sqrt(p**2 - q) (t > 0; zero for t < 0) |
| 1/(s**2 + 2*p*s + p**2), Re(s) > -p (p**2 = q, double real pole) | t*e**(-p*t) (t > 0; zero for t < 0) |
| (2*s + 3)/(s**2 + 2*p*s + q), Re(s) > -p (A*s + B form with A = 2, B = 3; q > p**2) | e**(-p*t)*(2*cos(sqrt(q - p**2)*t) + ((3 - 2*p)/sqrt(q - p**2))*sin(sqrt(q - p**2)*t)) (t > 0; zero for t < 0) |
| 1/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a) | (e**(-a*t) - cos(w*t) + (a/w)*sin(w*t))/(a**2 + w**2) (t > 0; zero for t < 0) |
| s/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a) | (-a*e**(-a*t) + a*cos(w*t) + w*sin(w*t))/(a**2 + w**2) (t > 0; zero for t < 0) |
| s**2/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b) | (a*sin(a*t) - b*sin(b*t))/(a**2 - b**2) (t > 0; zero for t < 0) |
| 1/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b, a, b > 0) | (sin(a*t)/a - sin(b*t)/b)/(b**2 - a**2) (t > 0; zero for t < 0) |
| 1/(s*(s**2 + w**2)), Re(s) > 0 | (1 - cos(w*t))/w**2 (t > 0; zero for t < 0) |
| 1/(s**2 + w**2)**2, Re(s) > 0 | (sin(w*t) - w*t*cos(w*t))/(2*w**3) (t > 0; zero for t < 0) |
| 1/(s**2 + w**2)**3, Re(s) > 0 | (3*sin(w*t) - 3*w*t*cos(w*t) - w**2*t**2*sin(w*t))/(8*w**5) (t > 0; zero for t < 0) |
| **Rational functions with exponential delays** | |
| e**(-T*s)/(s + a), Re(s) > -a (T >= 0) | e**(-a*(t - T))*H(t - T) (t > 0; zero for t < 0) |
| e**(-T*s)/(s*(s + a)), Re(s) > max(0, -a) (T >= 0) | (1 - e**(-a*(t - T)))/a*H(t - T) (t > 0; zero for t < 0) |
| e**(-T*s)/(s**2 + w**2), Re(s) > 0 (T >= 0) | sin(w*(t - T))/w*H(t - T) (t > 0; zero for t < 0) |
| 1/(s*(1 - e**(-s*T))), Re(s) > 0 (T > 0; staircase) | sum_(n=0..floor(t/T)) 1 = floor(t/T) + 1 (t > 0; zero for t < 0) |
| 1/((s + a)*(1 - e**(-s*T))), Re(s) > 0 (T > 0) | sum_(n=0..floor(t/T)) e**(-a*(t - n*T)) (t > 0; zero for t < 0) |
| 1/(s + b*e**(-a*s)), Re(s) > s_0 where s_0 is the largest real part of the roots of s + b*e**(-a*s) = 0 (delay-differential resolvent) | sum_(k=0..floor(t/a)) (-b)**k*(t - k*a)**k/k! (t > 0; zero for t < 0) |
| 1/(s + 1 - e**(-s)), Re(s) > 0 (resolvent of y' + y = y(t - 1)) | sum_(k=0..floor(t)) (t - k)**k*e**(-(t - k))/k! (t > 0; zero for t < 0) |
| e**(-T*s)/sqrt(s**2 + a**2), Re(s) > 0 (T >= 0) | J_0(a*(t - T))*H(t - T) (t > 0; zero for t < 0) |
| **Branch-cut and fractional-power functions** | |
| 1/sqrt(s + a), Re(s) > -a | e**(-a*t)/sqrt(pi*t) (t > 0; zero for t < 0) |
| 1/sqrt(s*(s + a)), Re(s) > 0 (a > 0) | e**(-a*t/2)*I_0(a*t/2) (t > 0; zero for t < 0) |
| sqrt(s + a) - sqrt(s + b), Re(s) > -min(a, b) | (e**(-b*t) - e**(-a*t))/(2*sqrt(pi)*t**(3/2)) (t > 0; zero for t < 0) |
| 1 - e**(-a/s), Re(s) > 0 (a > 0; so L**(-1){e**(-a/s)} = delta(t) - sqrt(a/t)*J_1(2*sqrt(a*t))) | sqrt(a/t)*J_1(2*sqrt(a*t)) (t > 0; zero for t < 0) |
| s**(-p)/(s - a), Re(s) > max(0, a) (p > -1; E_(1,p+1) Mittag-Leffler) | t**p*E_(1,p + 1)(a*t) (t > 0; zero for t < 0) |
| 1/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0) | t*J_1(a*t)/a (t > 0; zero for t < 0) |
| **Series inversions of hyperbolic-argument functions (residues and Hankel/branch forms)** | |
| 1/(s*cosh(a*sqrt(s))), Re(s) > -pi**2/(4*a**2) (residues at s = 0 and s_n = -((2*n + 1)*pi/(2*a))**2) | 1 - (4/pi)*sum_(n=0..inf) ((-1)**n/(2*n + 1))*e**(-(2*n + 1)**2*pi**2*t/(4*a**2)) (t > 0; zero for t < 0) |
| 1/(s*cosh(a*sqrt(s))), Re(s) > -pi**2/(4*a**2) (small-time series from 1/cosh(a*sqrt(s)) = 2*sum_(n>=0) (-1)**n*e**(-(2*n+1)*a*sqrt(s))) | 2*sum_(n=0..inf) (-1)**n*erfc((2*n + 1)*a/(2*sqrt(t))) (t > 0; zero for t < 0) |
| sinh(x*sqrt(s))/(s*sinh(a*sqrt(s))), Re(s) > -pi**2 (slab with u(0) = 0, u(a) = 1; checked with x = 0.4, a = 1) | x/a + (2/pi)*sum_(n=1..inf) ((-1)**n/n)*sin(n*pi*x/a)*e**(-n**2*pi**2*t/a**2) (t > 0; zero for t < 0) |
| cosh(x*sqrt(s))/(s*cosh(a*sqrt(s))), Re(s) > -pi**2/4 (u_x(0) = 0, u(a) = 1; checked with x = 0.4, a = 1) | 1 + (4/pi)*sum_(n=0..inf) ((-1)**(n+1)/(2*n + 1))*cos((2*n + 1)*pi*x/(2*a))*e**(-(2*n + 1)**2*pi**2*t/(4*a**2)) (t > 0; zero for t < 0) |
| **System responses (time-domain inverses of standard transfer functions)** | |
| 1/(s*(tau*s + 1)), Re(s) > 0 (tau > 0; first-order step response) | 1 - e**(-t/tau) (t > 0; zero for t < 0) |
| 1/(s**2*(tau*s + 1)), Re(s) > 0 (tau > 0; first-order ramp response) | t - tau*(1 - e**(-t/tau)) (t > 0; zero for t < 0) |
| 1/(tau*s + 1), Re(s) > -1/tau (tau > 0; first-order impulse response) | e**(-t/tau)/tau (t > 0; zero for t < 0) |
| 1/(tau*s + 1)**n, Re(s) > -1/tau (n identical lags in series, n integer >= 1) | t**(n - 1)*e**(-t/tau)/((n - 1)!*tau**n) (t > 0; zero for t < 0) |
| 1/(s*(tau*s + 1)*(0.4*s + 1)), Re(s) > 0 (two distinct lags, tau != 0.4; step response) | 1 - (tau*e**(-t/tau) - 0.4*e**(-t/0.4))/(tau - 0.4) (t > 0; zero for t < 0) |
| (1 + a*T*s)/(s*(1 + T*s)), Re(s) > 0 (lead or lag compensator step response; initial value a, final value 1) | 1 + (a - 1)*e**(-t/T) (t > 0; zero for t < 0) |
| (1 - T*s)/(s*(1 + T*s)), Re(s) > 0 (non-minimum-phase step response: starts at -1, ends at +1) | 1 - 2*e**(-t/T) (t > 0; zero for t < 0) |
| (1 - T*s/2)/(s*(1 + T*s/2)), Re(s) > 0 (step response of the first-order Pade approximation of a delay T; undershoot -1 at t = 0+) | 1 - 2*e**(-2*t/T) (t > 0; zero for t < 0) |
| s/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn (0 < zeta < 1; band-pass numerator s) | e**(-zeta*wn*t)*(cos(wn*sqrt(1 - zeta**2)*t) - zeta/sqrt(1 - zeta**2)*sin(wn*sqrt(1 - zeta**2)*t)) (t > 0; zero for t < 0) |
| w/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a) (first-order system driven by sin(w*t): transient e**(-a*t) plus steady state) | (w*e**(-a*t) - w*cos(w*t) + a*sin(w*t))/(a**2 + w**2) (t > 0; zero for t < 0) |
| K/(s*(tau*s + 1)), Re(s) > 0 (DC-motor speed step response with gain K) | K*(1 - e**(-t/tau)) (t > 0; zero for t < 0) |
| **Additional inversions of special-function and hyperbolic-type transforms** | |
| (s - sqrt(s**2 - a**2))**nu/(nu*a**nu), Re(s) > a (nu > 0, a > 0) | I_nu(a*t)/t (t > 0; zero for t < 0) |
| sqrt(s**2 + a**2) - s, Re(s) > 0 (a > 0) | a*J_1(a*t)/t (t > 0; zero for t < 0) |
| ln(1 + a/s)/s, Re(s) > 0 (a > 0; Ein(x) = integral(0..x) (1 - e**(-u))/u du) | Ein(a*t) = gamma_E + ln(a*t) + E1(a*t) (t > 0; zero for t < 0) |
| ln((s**2 + a**2)/(s**2 + b**2)), Re(s) > 0 (a, b real) | 2*(cos(b*t) - cos(a*t))/t (t > 0; zero for t < 0) |
| 1/(s*sinh(a*s)), Re(s) > 0 (a > 0; 1/sinh(a*s) = 2*sum_(n>=0) e**(-(2*n+1)*a*s)) | 2*floor((t/a + 1)/2) (t > 0; zero for t < 0) |
| 1/(s*cosh(a*s)), Re(s) > 0 (a > 0; equals 2 on (a, 3*a), 0 on (3*a, 5*a), 2 on (5*a, 7*a), ...) | 2*(floor((t/a + 1)/2) % 2) (t > 0; zero for t < 0) |
| e**(-a*sqrt(s))/(sqrt(s)*(sqrt(s) + b)), Re(s) > 0 (a >= 0, b >= 0) | e**(a*b + b**2*t)*erfc(a/(2*sqrt(t)) + b*sqrt(t)) (t > 0; zero for t < 0) |
| e**(-a*sqrt(s))/(sqrt(s) + b), Re(s) > 0 (a >= 0, b >= 0) | e**(-a**2/(4*t))/sqrt(pi*t) - b*e**(a*b + b**2*t)*erfc(a/(2*sqrt(t)) + b*sqrt(t)) (t > 0; zero for t < 0) |
| (s + a)**(-mu)*(s + b)**(-nu), Re(s) > -min(a, b) (mu, nu > 0) | t**(mu + nu - 1)*e**(-a*t)*1F1(nu; mu + nu; (a - b)*t)/Gamma(mu + nu) (t > 0; zero for t < 0) |
| 1/sqrt((s + a)*(s + b)), Re(s) > -min(a, b) | e**(-(a + b)*t/2)*I_0((a - b)*t/2) (t > 0; zero for t < 0) |
| **Powers, polynomials, and shifted powers** | |
| 2/s**3, Re(s) > 0 | t**2 (t > 0; zero for t < 0) |
| 6/s**4, Re(s) > 0 | t**3 (t > 0; zero for t < 0) |
| 1/s**(n+1), Re(s) > 0 (n integer >= 0) | t**n / n! (t > 0; zero for t < 0) |
| 1/s**n, Re(s) > 0 (n integer >= 1) | t**(n - 1) / (n - 1)! (t > 0; zero for t < 0) |
| s**(-p), Re(s) > 0 (p > 0) | t**(p - 1) / Gamma(p) (t > 0; zero for t < 0) |
| Gamma(4/3) / s**(4/3), Re(s) > 0 | t**(1/3) (t > 0; zero for t < 0) |
| Gamma(2/3) / s**(2/3), Re(s) > 0 | t**(-1/3) (t > 0; zero for t < 0) |
| sqrt(pi/s), Re(s) > 0 | t**(-1/2) (t > 0; zero for t < 0) |
| 3*sqrt(pi)/(4*s**(5/2)), Re(s) > 0 | t**(3/2) (t > 0; zero for t < 0) |
| 15*sqrt(pi)/(8*s**(7/2)), Re(s) > 0 | t**(5/2) (t > 0; zero for t < 0) |
| Gamma(3/4) / s**(3/4), Re(s) > 0 | t**(-1/4) (t > 0; zero for t < 0) |
| 2/s**3 + 2*a/s**2 + a**2/s, Re(s) > 0 (a real) | (t + a)**2 (t > 0; zero for t < 0) |
| 2*e**(-a*s)/s**3, Re(s) > 0 (a >= 0) | (t - a)**2 * H(t - a) (t > 0; zero for t < 0) |
| e**(-a*s)/s**2, Re(s) > 0 (a >= 0) | (t - a) * H(t - a) (t > 0; zero for t < 0) |
| e**(-a*s)/s**(n+1), Re(s) > 0 (a >= 0, n integer >= 0) | (t - a)**n / n! * H(t - a) (t > 0; zero for t < 0) |
| e**(-a*s) * s**(-p), Re(s) > 0 (a >= 0, p > 0) | (t - a)**(p - 1) / Gamma(p) * H(t - a) (t > 0; zero for t < 0) |
| e**(-a*s) * (a/s + 1/s**2), Re(s) > 0 (a >= 0) | t * H(t - a) (t > 0; zero for t < 0) |
| (e**(-a*s) - e**(-b*s))/s, all s (0 <= a < b) | H(t - a) - H(t - b) (t > 0; zero for t < 0) |
| 2/s**3 + 3/s**2 + 5/s, Re(s) > 0 | t**2 + 3*t + 5 (t > 0; zero for t < 0) |
| 1/s + 3/s**2 + 6/s**3 + 6/s**4, Re(s) > 0 | (1 + t)**3 (t > 0; zero for t < 0) |
| e**(-a*s) * (a**2/s + 2*a/s**2 + 2/s**3), Re(s) > 0 (a >= 0) | t**2 * H(t - a) (t > 0; zero for t < 0) |
| **Exponential combinations and complex exponentials** | |
| a/(s*(s + a)), Re(s) > max(0, -a) | 1 - e**(-a*t) (t > 0; zero for t < 0) |
| 1/(s*(s + a)), Re(s) > max(0, -a) | (1 - e**(-a*t))/a (t > 0; zero for t < 0) |
| a/(s*(s - a)), Re(s) > max(0, a) | e**(a*t) - 1 (t > 0; zero for t < 0) |
| (b - a)/((s + a)*(s + b)), Re(s) > -min(a, b) | e**(-a*t) - e**(-b*t) (t > 0; zero for t < 0) |
| 1/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b) | (e**(-a*t) - e**(-b*t))/(b - a) (t > 0; zero for t < 0) |
| s/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b) | (b*e**(-b*t) - a*e**(-a*t))/(b - a) (t > 0; zero for t < 0) |
| 1/(s + a)**3, Re(s) > -a | t**2 * e**(-a*t) / 2 (t > 0; zero for t < 0) |
| 1/(s*(s + a)**2), Re(s) > max(0, -a) | (1 - e**(-a*t)*(1 + a*t))/a**2 (t > 0; zero for t < 0) |
| 1/(s**2*(s + a)), Re(s) > max(0, -a) | (a*t - 1 + e**(-a*t))/a**2 (t > 0; zero for t < 0) |
| s/(s + a)**2, Re(s) > -a | e**(-a*t)*(1 - a*t) (t > 0; zero for t < 0) |
| s/(s - a)**2, Re(s) > a | e**(a*t)*(1 + a*t) (t > 0; zero for t < 0) |
| 1/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct) | e**(-a*t)/((b - a)*(c - a)) + e**(-b*t)/((a - b)*(c - b)) + e**(-c*t)/((a - c)*(b - c)) (t > 0; zero for t < 0) |
| 1/(s - i*w), Re(s) > 0 (w real) | e**(i*w*t) (t > 0; zero for t < 0) |
| 1/(s - a - i*w), Re(s) > a | e**((a + i*w)*t) (t > 0; zero for t < 0) |
| 1/(s - i*w)**2, Re(s) > 0 | t*e**(i*w*t) (t > 0; zero for t < 0) |
| n!/(s - i*w)**(n+1), Re(s) > 0 (n integer >= 0) | t**n * e**(i*w*t) (t > 0; zero for t < 0) |
| 1/((s - a)*(s - a - b)), Re(s) > max(a, a + b) (b != 0) | e**(a*t) * (e**(b*t) - 1)/b (t > 0; zero for t < 0) |
| **Trigonometric products, powers, and phase shifts** | |
| (s*sin(phi) + w*cos(phi))/(s**2 + w**2), Re(s) > 0 | sin(w*t + phi) (t > 0; zero for t < 0) |
| (s*cos(phi) - w*sin(phi))/(s**2 + w**2), Re(s) > 0 | cos(w*t + phi) (t > 0; zero for t < 0) |
| w/(s**2 + 4*w**2), Re(s) > 0 | sin(w*t)*cos(w*t) (t > 0; zero for t < 0) |
| 2*a*b*s/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0 | sin(a*t)*sin(b*t) (t > 0; zero for t < 0) |
| s*(s**2 + a**2 + b**2)/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0 | cos(a*t)*cos(b*t) (t > 0; zero for t < 0) |
| a*(s**2 + a**2 - b**2)/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0 | sin(a*t)*cos(b*t) (t > 0; zero for t < 0) |
| 6*w**3/((s**2 + w**2)*(s**2 + 9*w**2)), Re(s) > 0 | sin(w*t)**3 (t > 0; zero for t < 0) |
| s*(s**2 + 7*w**2)/((s**2 + w**2)*(s**2 + 9*w**2)), Re(s) > 0 | cos(w*t)**3 (t > 0; zero for t < 0) |
| 24*w**4/(s*(s**2 + 4*w**2)*(s**2 + 16*w**2)), Re(s) > 0 | sin(w*t)**4 (t > 0; zero for t < 0) |
| 3/(8*s) + s/(2*(s**2 + 4*w**2)) + s/(8*(s**2 + 16*w**2)), Re(s) > 0 | cos(w*t)**4 (t > 0; zero for t < 0) |
| 2*w*(3*s**2 - w**2)/(s**2 + w**2)**3, Re(s) > 0 | t**2 * sin(w*t) (t > 0; zero for t < 0) |
| 2*s*(s**2 - 3*w**2)/(s**2 + w**2)**3, Re(s) > 0 | t**2 * cos(w*t) (t > 0; zero for t < 0) |
| 24*w*s*(s**2 - w**2)/(s**2 + w**2)**4, Re(s) > 0 | t**3 * sin(w*t) (t > 0; zero for t < 0) |
| 6*(s**4 - 6*s**2*w**2 + w**4)/(s**2 + w**2)**4, Re(s) > 0 | t**3 * cos(w*t) (t > 0; zero for t < 0) |
| s/(s**2 + w**2)**2, Re(s) > 0 | t*sin(w*t)/(2*w) (t > 0; zero for t < 0) |
| s**2/(s**2 + w**2)**2, Re(s) > 0 | (sin(w*t) + w*t*cos(w*t))/(2*w) (t > 0; zero for t < 0) |
| s/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b) | (cos(a*t) - cos(b*t))/(b**2 - a**2) (t > 0; zero for t < 0) |
| 1/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b) | (sin(a*t)/a - sin(b*t)/b)/(b**2 - a**2) (t > 0; zero for t < 0) |
| w**2/(s*(s**2 + w**2)), Re(s) > 0 | 1 - cos(w*t) (t > 0; zero for t < 0) |
| 1/(s*(s**2 + w**2)), Re(s) > 0 | (1 - cos(w*t))/w**2 (t > 0; zero for t < 0) |
| 1/(s**2*(s**2 + w**2)), Re(s) > 0 | (w*t - sin(w*t))/w**3 (t > 0; zero for t < 0) |
| w*e**(-T*s)/(s**2 + w**2), Re(s) > 0 (T >= 0) | sin(w*(t - T)) * H(t - T) (t > 0; zero for t < 0) |
| e**(-T*s)*(w*cos(w*T) + s*sin(w*T))/(s**2 + w**2), Re(s) > 0 (T >= 0) | sin(w*t) * H(t - T) (t > 0; zero for t < 0) |
| e**(-T*s)*(s*cos(w*T) - w*sin(w*T))/(s**2 + w**2), Re(s) > 0 (T >= 0) | cos(w*t) * H(t - T) (t > 0; zero for t < 0) |
| sqrt(pi)*sqrt(sqrt(s**2 + w**2) - s)/(sqrt(2)*sqrt(s**2 + w**2)), Re(s) > 0 | sin(w*t)/sqrt(t) (t > 0; zero for t < 0) |
| sqrt(pi)*sqrt(sqrt(s**2 + w**2) + s)/(sqrt(2)*sqrt(s**2 + w**2)), Re(s) > 0 | cos(w*t)/sqrt(t) (t > 0; zero for t < 0) |
| (1/4)*ln(((s**2 + (a + b)**2)/(s**2 + (a - b)**2))), Re(s) > 0 | sin(a*t)*sin(b*t)/t (t > 0; zero for t < 0) |
| (1/2)*(atan((a + b)/s) + atan((a - b)/s)), Re(s) > 0 | sin(a*t)*cos(b*t)/t (t > 0; zero for t < 0) |
| (1/4)*ln(1 + 4*w**2/s**2), Re(s) > 0 | sin(w*t)**2/t (t > 0; zero for t < 0) |
| (1/2)*ln(1 + w**2/s**2), Re(s) > 0 | (1 - cos(w*t))/t (t > 0; zero for t < 0) |
| atan(w/s)/w, Re(s) > 0 | sin(w*t)/(w*t) (t > 0; zero for t < 0) |
| **Damped oscillations and second-order responses** | |
| 2*w*(s + a)/((s + a)**2 + w**2)**2, Re(s) > -a | e**(-a*t)*t*sin(w*t) (t > 0; zero for t < 0) |
| ((s + a)**2 - w**2)/((s + a)**2 + w**2)**2, Re(s) > -a | e**(-a*t)*t*cos(w*t) (t > 0; zero for t < 0) |
| 2*w*(3*(s + a)**2 - w**2)/((s + a)**2 + w**2)**3, Re(s) > -a | e**(-a*t)*t**2*sin(w*t) (t > 0; zero for t < 0) |
| (a**2 + w**2)/(s*((s + a)**2 + w**2)), Re(s) > max(0, -a) | 1 - e**(-a*t)*(cos(w*t) + (a/w)*sin(w*t)) (t > 0; zero for t < 0) |
| ((s + a)*sin(phi) + w*cos(phi))/((s + a)**2 + w**2), Re(s) > -a | e**(-a*t)*sin(w*t + phi) (t > 0; zero for t < 0) |
| wn**2/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn (0 < zeta < 1) | e**(-zeta*wn*t) * sin(wn*sqrt(1 - zeta**2)*t) * wn/sqrt(1 - zeta**2) (t > 0; zero for t < 0) |
| wn**2/(s*(s**2 + 2*zeta*wn*s + wn**2)), Re(s) > 0 (0 < zeta < 1; unit-step response of an underdamped 2nd-order system) | 1 - e**(-zeta*wn*t)*(cos(wn*sqrt(1 - zeta**2)*t) + zeta/sqrt(1 - zeta**2)*sin(wn*sqrt(1 - zeta**2)*t)) (t > 0; zero for t < 0) |
| wn**2/(s*(s + wn)**2), Re(s) > 0 (critically damped step response) | (1 - (1 + wn*t)*e**(-wn*t)) (t > 0; zero for t < 0) |
| wn**2/(s + wn)**2, Re(s) > -wn (critically damped impulse response) | wn**2*t*e**(-wn*t) (t > 0; zero for t < 0) |
| wn**2/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn + wn*sqrt(zeta**2 - 1) (zeta > 1, overdamped) | wn/sqrt(zeta**2 - 1) * e**(-zeta*wn*t) * sinh(wn*sqrt(zeta**2 - 1)*t) (t > 0; zero for t < 0) |
| **Hyperbolic products and powers** | |
| 2*a*w*s/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a | sinh(a*t)*sin(w*t) (t > 0; zero for t < 0) |
| s*(s**2 - a**2 + w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a | cosh(a*t)*cos(w*t) (t > 0; zero for t < 0) |
| a*(s**2 - a**2 - w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a | sinh(a*t)*cos(w*t) (t > 0; zero for t < 0) |
| w*(s**2 + a**2 + w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a | cosh(a*t)*sin(w*t) (t > 0; zero for t < 0) |
| 2*a**2*s/(s**4 + 4*a**4), Re(s) > a | sin(a*t)*sinh(a*t) (t > 0; zero for t < 0) |
| s**3/(s**4 + 4*a**4), Re(s) > a | cos(a*t)*cosh(a*t) (t > 0; zero for t < 0) |
| a*(s**2 + 2*a**2)/(s**4 + 4*a**4), Re(s) > a | sin(a*t)*cosh(a*t) (t > 0; zero for t < 0) |
| a*(s**2 - 2*a**2)/(s**4 + 4*a**4), Re(s) > a | cos(a*t)*sinh(a*t) (t > 0; zero for t < 0) |
| (s**2 - 2*a**2)/(s*(s**2 - 4*a**2)), Re(s) > 2*a (a > 0) | cosh(a*t)**2 (t > 0; zero for t < 0) |
| 2*a**2/(s*(s**2 - 4*a**2)), Re(s) > 2*a (a > 0) | sinh(a*t)**2 (t > 0; zero for t < 0) |
| 2*a*s/(s**2 - a**2)**2, Re(s) > a (a > 0) | t*sinh(a*t) (t > 0; zero for t < 0) |
| (s**2 + a**2)/(s**2 - a**2)**2, Re(s) > a (a > 0) | t*cosh(a*t) (t > 0; zero for t < 0) |
| a**3/(s**4 - a**4), Re(s) > a (a > 0) | (sinh(a*t) - sin(a*t))/2 (t > 0; zero for t < 0) |
| a*s**2/(s**4 - a**4), Re(s) > a (a > 0) | (sinh(a*t) + sin(a*t))/2 (t > 0; zero for t < 0) |
| a**2*s/(s**4 - a**4), Re(s) > a (a > 0) | (cosh(a*t) - cos(a*t))/2 (t > 0; zero for t < 0) |
| s**3/(s**4 - a**4), Re(s) > a (a > 0) | (cosh(a*t) + cos(a*t))/2 (t > 0; zero for t < 0) |
| a**2/(s**2*(s**2 - a**2)), Re(s) > a (a > 0) | sinh(a*t)/a - t (t > 0; zero for t < 0) |
| 1/(s*(s**2 - a**2)), Re(s) > a (a > 0) | (cosh(a*t) - 1)/a**2 (t > 0; zero for t < 0) |
| 1/(s**2*(s**2 - a**2)), Re(s) > a (a > 0) | (sinh(a*t) - a*t)/a**3 (t > 0; zero for t < 0) |
| **Square-root arguments, exponentials of 1/t, and error functions** | |
| sqrt(pi/s)*e**(-2*sqrt(a*s)), Re(s) > 0 (a >= 0) | e**(-a/t)/sqrt(t) (t > 0; zero for t < 0) |
| sqrt(pi/a)*e**(-2*sqrt(a*s)), Re(s) > 0 (a > 0) | e**(-a/t)/t**(3/2) (t > 0; zero for t < 0) |
| 2*sqrt(a/s)*K_1(2*sqrt(a*s)), Re(s) > 0 (a > 0; K_1 modified Bessel) | e**(-a/t) (t > 0; zero for t < 0) |
| (sqrt(pi)/(2*s**(3/2)))*(1 + 2*sqrt(a*s))*e**(-2*sqrt(a*s)), Re(s) > 0 (a >= 0) | sqrt(t)*e**(-a/t) (t > 0; zero for t < 0) |
| a/(s*sqrt(s + a**2)), Re(s) > 0 (a > 0) | erf(a*sqrt(t)) (t > 0; zero for t < 0) |
| 1/s - a/(s*sqrt(s + a**2)), Re(s) > 0 (a > 0) | erfc(a*sqrt(t)) (t > 0; zero for t < 0) |
| (1 - e**(-a*sqrt(s)))/s, Re(s) > 0 (a >= 0) | erf(a/(2*sqrt(t))) (t > 0; zero for t < 0) |
| 1/(sqrt(s)*(sqrt(s) + a)), Re(s) > 0 (a >= 0) | e**(a**2*t)*erfc(a*sqrt(t)) (t > 0; zero for t < 0) |
| a/(sqrt(s)*(s - a**2)), Re(s) > a**2 (a > 0) | e**(a**2*t)*erf(a*sqrt(t)) (t > 0; zero for t < 0) |
| 1/(sqrt(s) + a), Re(s) > 0 (a >= 0) | 1/sqrt(pi*t) - a*e**(a**2*t)*erfc(a*sqrt(t)) (t > 0; zero for t < 0) |
| sqrt(s)/(s - a**2), Re(s) > a**2 (a > 0) | 1/sqrt(pi*t) + a*e**(a**2*t)*erf(a*sqrt(t)) (t > 0; zero for t < 0) |
| e**(-a*sqrt(s))/s, Re(s) > 0 (a >= 0) | erfc(a/(2*sqrt(t))) (t > 0; zero for t < 0) |
| e**(-a*sqrt(s))/s**(3/2), Re(s) > 0 (a >= 0) | 2*sqrt(t/pi)*e**(-a**2/(4*t)) - a*erfc(a/(2*sqrt(t))) (t > 0; zero for t < 0) |
| e**(-a*sqrt(s))/sqrt(s), Re(s) > 0 (a >= 0) | e**(-a**2/(4*t))/sqrt(pi*t) (t > 0; zero for t < 0) |
| sqrt(pi*a)*e**(a*s**2)*erfc(s*sqrt(a)), all s (a > 0) | e**(-t**2/(4*a)) (t > 0; zero for t < 0) |
| sqrt(a)/(sqrt(s)*(s - a)), Re(s) > a (a > 0) | e**(a*t) * erf(sqrt(a*t)) (t > 0; zero for t < 0) |
| 2*atan(sqrt(a/s))/sqrt(pi*s), Re(s) > 0 (a > 0) | erf(sqrt(a*t))/sqrt(t) (t > 0; zero for t < 0) |
| **Bessel functions of the first and second kind** | |
| e**(-a/s)/s, Re(s) > 0 (a real) | J_0(2*sqrt(a*t)) (t > 0; zero for t < 0) |
| e**(a/s)/s, Re(s) > 0 (a real) | I_0(2*sqrt(a*t)) (t > 0; zero for t < 0) |
| sqrt(pi/s)*e**(-a/(2*s))*I_0(a/(2*s)), Re(s) > 0 | J_0(2*sqrt(a*t))/sqrt(t) (t > 0; zero for t < 0) |
| s**(-nu - 1)*e**(-1/s), Re(s) > 0 (nu > -1) | t**(nu/2)*J_nu(2*sqrt(t)) (t > 0; zero for t < 0) |
| s**(-nu - 1)*e**(1/s), Re(s) > 0 (nu > -1) | t**(nu/2)*I_nu(2*sqrt(t)) (t > 0; zero for t < 0) |
| a**(-nu)*(sqrt(s**2 + a**2) - s)**nu/sqrt(s**2 + a**2), Re(s) > 0 (nu > -1, a > 0) | J_nu(a*t) (t > 0; zero for t < 0) |
| a**(-nu)*(s - sqrt(s**2 - a**2))**nu/sqrt(s**2 - a**2), Re(s) > a (nu > -1, a > 0) | I_nu(a*t) (t > 0; zero for t < 0) |
| 2**nu*Gamma(nu + 1/2)*a**nu/(sqrt(pi)*(s**2 + a**2)**(nu + 1/2)), Re(s) > 0 (nu > -1/2, a > 0) | t**nu*J_nu(a*t) (t > 0; zero for t < 0) |
| 2**nu*Gamma(nu + 1/2)*a**nu/(sqrt(pi)*(s**2 - a**2)**(nu + 1/2)), Re(s) > a (nu > -1/2, a > 0) | t**nu*I_nu(a*t) (t > 0; zero for t < 0) |
| s/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0) | t*J_0(a*t) (t > 0; zero for t < 0) |
| s/(s**2 - a**2)**(3/2), Re(s) > a (a > 0) | t*I_0(a*t) (t > 0; zero for t < 0) |
| (sqrt(s**2 + a**2) - s)/(a*sqrt(s**2 + a**2)), Re(s) > 0 (a > 0) | J_1(a*t) (t > 0; zero for t < 0) |
| 1 - s/sqrt(s**2 + a**2), Re(s) > 0 (a > 0) | a*J_1(a*t) (t > 0; zero for t < 0) |
| (sqrt(s**2 + a**2) - s)/a, Re(s) > 0 (a > 0) | J_1(a*t)/t (t > 0; zero for t < 0) |
| (sqrt(s**2 + a**2) - s)**nu/(nu*a**nu), Re(s) > 0 (nu > 0, a > 0) | J_nu(a*t)/t (t > 0; zero for t < 0) |
| ln(((s + sqrt(s**2 + b**2)))/((s + sqrt(s**2 + a**2)))), Re(s) > 0 (a, b > 0) | (J_0(a*t) - J_0(b*t))/t (t > 0; zero for t < 0) |
| 1/sqrt((s + b)**2 + a**2), Re(s) > -b (a > 0) | e**(-b*t)*J_0(a*t) (t > 0; zero for t < 0) |
| 1/sqrt((s + b)**2 - a**2), Re(s) > a - b (a > 0) | e**(-b*t)*I_0(a*t) (t > 0; zero for t < 0) |
| a**(-nu)*(sqrt((s + b)**2 + a**2) - (s + b))**nu/sqrt((s + b)**2 + a**2), Re(s) > -b (nu > -1, a > 0) | e**(-b*t)*J_nu(a*t) (t > 0; zero for t < 0) |
| (2/(pi*sqrt(s**2 + 4*a**2)))*K(2*a/sqrt(s**2 + 4*a**2)), Re(s) > 0 (K complete elliptic integral of the first kind, modulus convention) | J_0(a*t)**2 (t > 0; zero for t < 0) |
| e**(b*(s - sqrt(s**2 + a**2)))/sqrt(s**2 + a**2), Re(s) > 0 (a > 0, b >= 0) | J_0(a*sqrt(t**2 + 2*b*t)) (t > 0; zero for t < 0) |
| 1/(s*sqrt(s**2 + a**2)), Re(s) > 0 (a > 0) | integral(0..t) J_0(a*u) du (t > 0; zero for t < 0) |
| a**2/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0) | a*t*J_1(a*t) (t > 0; zero for t < 0) |
| acosh(s/a)/sqrt(s**2 - a**2), Re(s) > -a (a > 0; principal branch, equals arccos(s/a)/sqrt(a**2 - s**2) for -a < s < a) | K_0(a*t) (t > 0; zero for t < 0) |
| **Special functions: Si, Ci, Ei, E1, Dawson, Fresnel-type** | |
| atan(a/s)/s, Re(s) > 0 (a > 0) | Si(a*t) (t > 0; zero for t < 0) |
| -ln(1 + s**2/a**2)/(2*s), Re(s) > 0 (a > 0) | Ci(a*t) (t > 0; zero for t < 0) |
| ln(1 + s/a)/s, Re(s) > 0 (a > 0; E1(x) = integral(x..inf) e**(-u)/u du) | E1(a*t) (t > 0; zero for t < 0) |
| ln(s/a)/(s - a), Re(s) > 0 (a > 0) | e**(a*t)*E1(a*t) (t > 0; zero for t < 0) |
| -ln(1 + s/a)/s, Re(s) > 0 (a > 0) | Ei(-a*t) (t > 0; zero for t < 0) |
| atan(1/(s + a)), Re(s) > -a | sin(t)/t * e**(-a*t) (t > 0; zero for t < 0) |
| ln(1 + a/s), Re(s) > max(0, -a) (a > -s) | (1 - e**(-a*t))/t (t > 0; zero for t < 0) |
| ln((s + b)/(s + a)), Re(s) > -min(a, b) | (e**(-a*t) - e**(-b*t))/t (t > 0; zero for t < 0) |
| (1/2)*ln(1 - a**2/s**2), Re(s) > a (a > 0) | (1 - cosh(a*t))/t (t > 0; zero for t < 0) |
| **Orthogonal polynomials** | |
| 1/s, Re(s) > 0 | L_0(t) (t > 0; zero for t < 0) |
| (s - 1)/s**2, Re(s) > 0 | L_1(t) (t > 0; zero for t < 0) |
| (s - 1)**n/s**(n + 1), Re(s) > 0 (Laguerre polynomial, n integer >= 0) | L_n(t) (t > 0; zero for t < 0) |
| (s - a)**n/s**(n + 1), Re(s) > 0 (a > 0) | L_n(a*t) (t > 0; zero for t < 0) |
| (s + b - a)**n/(s + b)**(n + 1), Re(s) > -b | e**(-b*t)*L_n(a*t) (t > 0; zero for t < 0) |
| **Mittag-Leffler, Prabhakar, and fractional-order kernels** | |
| s**(alpha - beta)/(s**alpha + a), Re(s) > a**(1/alpha) (alpha > 0, beta > 0, a > 0; E_(alpha,beta) two-parameter Mittag-Leffler) | t**(beta - 1)*E_(alpha,beta)(-a*t**alpha) (t > 0; zero for t < 0) |
| 1/(s**alpha + a), Re(s) > a**(1/alpha) (alpha > 0, a > 0) | t**(alpha - 1)*E_(alpha,alpha)(-a*t**alpha) (t > 0; zero for t < 0) |
| a/(s*(s**alpha + a)), Re(s) > a**(1/alpha) (alpha > 0, a > 0) | 1 - E_(alpha,1)(-a*t**alpha) (t > 0; zero for t < 0) |
| s**(alpha - beta)/(s**alpha - w), Re(s) > abs(w)**(1/alpha) (alpha, beta > 0, w real) | t**(beta - 1)*E_(alpha,beta)(w*t**alpha) (t > 0; zero for t < 0) |
| s**(alpha*gam - beta)/(s**alpha - w)**gam, Re(s) > abs(w)**(1/alpha) (Prabhakar kernel, alpha, beta, gam > 0; E^gam_(alpha,beta)(z) = sum_(k>=0) (gam)_k z**k/(k! Gamma(alpha*k + beta))) | t**(beta - 1)*E^gam_(alpha,beta)(w*t**alpha) (t > 0; zero for t < 0) |
| a**(nu/2)*s**(-nu - 1)*e**(-a/s), Re(s) > 0 (nu > -1, a > 0) | t**(nu/2)*J_nu(2*sqrt(a*t)) (t > 0; zero for t < 0) |
| a**(nu/2)*s**(-nu - 1)*e**(a/s), Re(s) > 0 (nu > -1, a > 0) | t**(nu/2)*I_nu(2*sqrt(a*t)) (t > 0; zero for t < 0) |
| **Hypergeometric and theta-function transforms** | |
| Gamma(beta)*s**(-beta)*(1 - k/s)**(-alpha), Re(s) > max(0, k) (beta > 0; 1F1 confluent hypergeometric) | t**(beta - 1)*1F1(alpha; beta; k*t) (t > 0; zero for t < 0) |
| Gamma(beta)*s**(-beta)*e**(k/s), Re(s) > 0 (beta > 0; 0F1(;beta;z) = Gamma(beta)*z**((1-beta)/2)*I_(beta-1)(2*sqrt(z))) | t**(beta - 1)*0F1(; beta; k*t) (t > 0; zero for t < 0) |
| Gamma(gam)*s**(-gam)*2F1(alpha, gam; beta; k/s), Re(s) > max(0, k) (gam > 0; 2F1 Gauss hypergeometric, \|k/s\| < 1) | t**(gam - 1)*1F1(alpha; beta; k*t) (t > 0; zero for t < 0) |
| sqrt(pi/s)*coth(sqrt(pi*s)), Re(s) > 0 (Jacobi theta; uses sum_(n in Z) 1/(n**2 + x**2) = pi*coth(pi*x)/x) | sum_(n=-inf..inf) e**(-pi*n**2*t) = theta_3(0; e**(-pi*t)) (t > 0; zero for t < 0) |
| (pi*coth(pi*sqrt(s))/sqrt(s) - 1/s)/2, Re(s) > -1 | sum_(n=1..inf) e**(-n**2*t) (t > 0; zero for t < 0) |
| **Periodic waves, staircases, and finite pulses** | |
| w/((s**2 + w**2)*(1 - e**(-pi*s/w))), Re(s) > 0 (w > 0) | max(sin(w*t), 0) (half-wave rectified sine) |
| w*coth(pi*s/(2*w))/(s**2 + w**2), Re(s) > 0 (w > 0) | abs(sin(w*t)) (full-wave rectified sine) |
| tanh(a*s/2)/s**2, Re(s) > 0 (a > 0) | Triangle wave (slope +-1, period 2a, f = t on [0, a], 2*a - t on [a, 2*a]) |
| 1/s**2 - a*e**(-a*s)/(s*(1 - e**(-a*s))), Re(s) > 0 (a > 0) | Sawtooth reset ramp f = t mod a (t > 0; zero for t < 0) |
| tanh(a*s/2)/s, Re(s) > 0 (a > 0) | Square wave (+1, -1, half-period a) = (-1)**floor(t/a) |
| 1/(s*(1 + e**(-a*s))), Re(s) > 0 (a > 0) | Unipolar square wave (1 on [0, a), 0 on [a, 2a), period 2a) |
| (1 - e**(-b*s))/(s*(1 - e**(-T*s))), Re(s) > 0 (here d = b = 0.7, T = 1.5) | Pulse train (height 1, width d, period T, 0 < d < T) |
| 1/(s*(e**(a*s) - 1)), Re(s) > 0 (a > 0) | Staircase floor(t/a) |
| 1/(s*(1 - e**(-a*s))), Re(s) > 0 (a > 0) | Staircase ceil(t/a) |
| 1/(s*(1 - b*e**(-s))), Re(s) > max(0, ln(abs(b))) (geometric staircase) | sum_(n=0..inf) b**n * H(t - n) (t > 0; zero for t < 0) |
| w*(1 + e**(-pi*s/w))/(s**2 + w**2), all s (w > 0) | Gate sine (sin(w*t) on [0, pi/w], 0 elsewhere) (t > 0; zero for t < 0) |
| (1 - e**(-a*s))**2/s**2, all s (a > 0) | Triangular pulse (t on [0, a], 2*a - t on [a, 2*a], 0 after) |
| (1 - e**(-a*s))/s**2, Re(s) > 0 (a > 0) | Saturating ramp min(t, a) (t > 0; zero for t < 0) |
| 1/s - (1 - e**(-a*s))/(a*s**2), all s (a > 0) | Falling ramp pulse (1 - t/a on [0, a], 0 after) |
| (1 - e**(-a*s))/(a*s**2) - e**(-a*s)/s, all s (a > 0) | Rising ramp pulse (t/a on [0, a], 0 after) |
| (1 - e**(-(s + b)*T))/(s + b), all s (s != -b; T > 0) | Exponential pulse e**(-b*t) on [0, T] |
| (2*pi**2/T**2)*(1 - e**(-s*T))/(s*(s**2 + 4*pi**2/T**2)), all s (T > 0) | Raised-cosine pulse (1 - cos(2*pi*t/T))/2 on [0, T] |
| **Logarithms, reciprocals, and rational-in-t functions** | |
| Gamma(p + 1)*(psi(p + 1) - ln(s))/s**(p + 1), Re(s) > 0 (p > -1; psi digamma) | t**p*ln(t) (t > 0; zero for t < 0) |
| -sqrt(pi/s)*(gamma_E + 2*ln(2) + ln(s)), Re(s) > 0 | t**(-1/2)*ln(t) (t > 0; zero for t < 0) |
| -(gamma_E + ln(s + a))/(s + a), Re(s) > -a | e**(-a*t)*ln(t) (t > 0; zero for t < 0) |
| (1 - gamma_E - ln(s))/s**2, Re(s) > 0 | t*ln(t) (t > 0; zero for t < 0) |
| -(gamma_E + ln(s/a))/s, Re(s) > 0 (a > 0) | ln(a*t) (t > 0; zero for t < 0) |
| e**(a*s)*E1(a*s), Re(s) > 0 (a > 0) | 1/(t + a) (t > 0; zero for t < 0) |
| 1/a - s*e**(a*s)*E1(a*s), Re(s) > 0 (a > 0) | 1/(t + a)**2 (t > 0; zero for t < 0) |
| sqrt(pi/s)*e**(a*s)*erfc(sqrt(a*s)), Re(s) > 0 (a > 0) | 1/sqrt(t + a) (t > 0; zero for t < 0) |
| (Ci(a*s)*sin(a*s) - si(a*s)*cos(a*s))/a, Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2) | 1/(t**2 + a**2) (t > 0; zero for t < 0) |
| -Ci(a*s)*cos(a*s) - si(a*s)*sin(a*s), Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2) | t/(t**2 + a**2) (t > 0; zero for t < 0) |
| (2/s)*(ln(a) - cos(a*s)*Ci(a*s) - sin(a*s)*si(a*s)), Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2) | ln(t**2 + a**2) (t > 0; zero for t < 0) |
| (psi((s + 2)/2) - psi((s + 1)/2))/2, Re(s) > -1 | 1/(1 + e**t) (t > 0; zero for t < 0) |
| (psi((s + 1)/2) - psi(s/2))/2, Re(s) > 0 | 1/(1 + e**(-t)) (t > 0; zero for t < 0) |
| psi_1(s + 1), Re(s) > -1 (psi1 = trigamma function) | t/(e**t - 1) (t > 0; zero for t < 0) |
| **Square-root arguments (continued)** | |
| e**(a/s)/sqrt(s), Re(s) > 0 (a > 0) | cosh(2*sqrt(a*t))/sqrt(pi*t) (t > 0; zero for t < 0) |
| e**(-a/s)/sqrt(s), Re(s) > 0 (a > 0) | cos(2*sqrt(a*t))/sqrt(pi*t) (t > 0; zero for t < 0) |
| e**(a/s)/s**(3/2), Re(s) > 0 (a > 0) | sinh(2*sqrt(a*t))/sqrt(pi*a) (t > 0; zero for t < 0) |
| sqrt(pi)*a*e**(a**2/(4*s))/(2*s**(3/2)), Re(s) > 0 (a real) | sinh(a*sqrt(t)) (t > 0; zero for t < 0) |
| 1/s - a*sqrt(pi)*e**(a**2/(4*s))*erfc(a/(2*sqrt(s)))/(2*s**(3/2)), Re(s) > 0 (a >= 0) | e**(-a*sqrt(t)) (t > 0; zero for t < 0) |
| e**(-a**2/(4*s))/s, Re(s) > 0 (a real) | J_0(a*sqrt(t)) (t > 0; zero for t < 0) |
| e**(a**2/(4*s))/s, Re(s) > 0 (a real) | I_0(a*sqrt(t)) (t > 0; zero for t < 0) |
| 1/(2*a) - (s/(4*a))*sqrt(pi/a)*e**(s**2/(4*a))*erfc(s/(2*sqrt(a))), all s (a > 0) | t*e**(-a*t**2) (t > 0; zero for t < 0) |
| **Probability densities and Laplace-Stieltjes transforms (E[e**(-s*X)] = integral f_X(t) e**(-s*t) dt)** | |
| (lam/(s + lam))**k, Re(s) > -lam (k integer >= 1) | Erlang(k, lam) PDF lam**k*t**(k-1)*e**(-lam*t)/(k-1)! |
| a*b/((s + a)*(s + b)), Re(s) > -min(a, b) | Hypoexponential (two stages, rates a != b) PDF a*b*(e**(-a*t) - e**(-b*t))/(b - a) |
| q*a/(s + a) + (1 - q)*b/(s + b), Re(s) > -min(a, b) (0 <= q <= 1) | Hyperexponential (two phases) PDF q*a*e**(-a*t) + (1 - q)*b*e**(-b*t) |
| (1 + 2*s)**(-k/2), Re(s) > -1/2 (k > 0) | Chi-square(k) PDF t**(k/2 - 1)*e**(-t/2)/(2**(k/2)*Gamma(k/2)) |
| e**((lam/mu)*(1 - sqrt(1 + 2*mu**2*s/lam))), Re(s) > -lam/(2*mu**2) (mu, lam > 0) | Inverse Gaussian(mu, lam) PDF sqrt(lam/(2*pi*t**3))*e**(-lam*(t - mu)**2/(2*mu**2*t)) |
| e**(-sqrt(2*c*s)), Re(s) >= 0 (c > 0; stable law of index 1/2) | Levy(c) PDF sqrt(c/(2*pi))*t**(-3/2)*e**(-c/(2*t)) |
| 1F1(alpha; alpha + beta; -s), all s | Beta(alpha, beta) PDF t**(alpha - 1)*(1 - t)**(beta - 1)/B(alpha, beta) on (0, 1) |
| (s + lam + mu - sqrt((s + lam + mu)**2 - 4*lam*mu))/(2*lam), Re(s) > -(sqrt(lam) - sqrt(mu))**2 (busy-period LST B(s); checked numerically with lam = 0.7, mu = 1.3) | M/M/1 busy period density (arrival lam, service mu) e**(-(lam + mu)*t)*I_1(2*sqrt(lam*mu)*t)/(t*sqrt(lam/mu)) (t > 0; zero for t < 0) |
| (mu - lam)/(s + mu - lam), Re(s) > -(mu - lam) (lam < mu; checked with mu = 1.3, lam = 0.7) | M/M/1 sojourn-time density (mu - lam)*e**(-(mu - lam)*t) (t > 0; zero for t < 0) |
| lam*e**(-d*s)/(s + lam), Re(s) > -lam (shift d >= 0; checked with d = 0.9) | Shifted exponential PDF lam*e**(-lam*(t - d))*H(t - d) |
| 1/(1 + b*s)**2, Re(s) > -1/b | Gamma(2, 1/b) PDF t*e**(-t/b)/b**2 |
| q*lam/(s + lam) + (1 - q)*lam**2/(s + lam)**2, Re(s) > -lam | Mixture of Erlang-1 and Erlang-2 (weights q, 1 - q, rate lam) (t > 0; zero for t < 0) |
| (1 - e**(-s))/s, all s | Uniform(0, 1) PDF |
| ((1 - e**(-c*s))/(c*s))**2, all s (c > 0; equals the LST of the sum of two independent Uniform(0, c)) | Triangular(0, c, 2c) PDF |


==================== NUMERICAL INVERSION OF THE LAPLACE TRANSFORM ====================

Numerical Inversion Algorithms, Parameters, and Error Behaviour:

Numerical Inversion Problem: given samples or a program for F(s) in a half-plane, approximate f(t) at chosen t > 0; the difficulty is that real-axis data determine f only through an ill-posed operation, so complex samples (Talbot, Fourier-series, Euler, de Hoog) or exact arithmetic (Stehfest, Post-Widder) are required
Post Widder Formula: f(t) = lim_(k->inf) ((-1)**k/k!) * (k/t)**(k+1) * F^(k)(k/t), valid at continuity points of f; for F = 1/(s + 1) the k-th approximant is (1 + t/k)**(-(k+1)) -> e**(-t)
Post Widder Error: the k-th approximant f_k(t) = f(t) + c_1(t)/k + c_2(t)/k**2 + ... for smooth f, so convergence is only O(1/k) (logarithmic in work)
Post Widder Extrapolation (Salzer): f(t) ~ sum_(j=1..n) ((-1)**(n-j)*j**n/(j!*(n-j)!)) * f_j(t) with f_j the Post-Widder approximants, which removes the first n-1 error terms of the 1/k expansion (for F = 1/(s + 1), t = 1, n = 6 it gives 0.367872 versus e**(-1) = 0.367879)
Post Widder Practical Limit: it needs high-order derivatives of F, which are numerically unstable in floating point; use symbolic derivatives or multiprecision arithmetic
Gaver Functionals: f_n(t) = (n*ln(2)/t)*binomial(2*n, n)*sum_(k=0..n) (-1)**k*binomial(n, k)*F((n + k)*ln(2)/t) -> f(t) as n -> inf, again with an O(1/n) error expansion
Gaver Stehfest Algorithm: f(t) ~ (ln(2)/t) * sum_(k=1..N) V_k*F(k*ln(2)/t) with N even and V_k = (-1)**(k + N/2) * sum_(j=floor((k+1)/2)..min(k, N/2)) j**(N/2)*(2*j)!/((N/2 - j)!*j!*(j - 1)!*(k - j)!*(2*j - k)!)
Stehfest Weights N = 12: V_1..V_12 = -1/60, 961/60, -1247, 82663/3, -1579685/6, 13241387/10, -58375583/15, 21159859/3, -16010673/2, 11105661/2, -10777536/5, 1796256/5 (sum of V_k is 0)
Stehfest Properties: uses only real values of F (N evaluations), works well for smooth non-oscillatory f; error grows for oscillatory f such as sin(t) (N = 12 gives 0.0320 at t = 3 versus sin(3) = 0.1411) and for discontinuous f
Stehfest Precision Requirement: the weights alternate in sign with maximal magnitude about 10**(0.6*N) (8.0e6 for N = 12), so roughly 0.6*N digits are lost to cancellation and the working precision must exceed the target accuracy by that amount; in double precision the useful range is N around 10 to 16
Stehfest Is Salzer Acceleration Of Gaver: the V_k come from Salzer's Richardson-type extrapolation of Gaver's sequence, which improves the O(1/n) convergence dramatically for smooth f (Gaver n = 10 gives 0.348 for e**(-1) = 0.368, Stehfest N = 12 gives 0.36788)
Fixed Talbot Method: f(t) ~ (2/(5*t)) * sum_(k=0..M-1) Re[gamma_k*F(delta_k/t)] with delta_0 = 2*M/5, delta_k = (2*k*pi/5)*(cot(k*pi/M) + i), gamma_0 = e**(delta_0)/2, gamma_k = (1 + i*(k*pi/M)*(1 + cot(k*pi/M)**2) - i*cot(k*pi/M))*e**(delta_k)
Talbot Accuracy: the fixed Talbot formula gains about 0.6*M correct digits using M complex evaluations of F, provided the working precision is at least about M digits; for F = 1/(s + 1) and M = 24 the error at t = 1 is below 1e-12
Talbot Original Contour: s(theta) = r*theta*(cot(theta) + i), -pi < theta < pi, with r = 2*M/(5*t); the contour starts and ends in the left half-plane, wraps the negative real axis and keeps abs(e**(s*t)) small away from the singularities
Talbot Requirements: F must be analytic outside a neighbourhood of the negative real axis (poles, branch cuts on the negative axis); it handles sqrt(s), ln(s), s**alpha and delays e**(-a*s) for t > a poorly or only with modified contours
Talbot Deformed Contours: Bromwich line deformed to a Hankel-type contour (parabola, hyperbola or cotangent) lets the integrand decay like e**(-c*abs(theta)) so a trapezoid or midpoint rule converges geometrically in the number of nodes
Fourier Series Dubner Abate: f(t) ~ (e**(c*t)/T) * (F(c)/2 + sum_(k=1..N) Re[F(c + i*k*pi/T)*e**(i*k*pi*t/T)]) for 0 < t < 2*T; trapezoid rule on the Bromwich line with step pi/T
Fourier Series Discretisation Error: the periodisation (aliasing) error is sum_(k>=1) e**(-2*k*c*T)*(f(2*k*T + t) + e**(2*c*t)*f(2*k*T - t)); with c = A/(2*t), T = t it is about e**(-A) times the size of f (A = 18.4 gives about 1e-8)
Euler Algorithm Abate Whitt: f(t) ~ sum_(k=0..m) binomial(m, k)*2**(-m)*s_(n + k)(t) with s_n(t) = (e**(A/2)/(2*t))*Re F(A/(2*t)) + (e**(A/2)/t) * sum_(k=1..n) (-1)**k*Re F((A + 2*k*pi*i)/(2*t)); standard values A = 18.4, n = 15, m = 11 (27 complex evaluations of F per t)
Euler Algorithm Check: for F = 1/(s + 1) and F = 1/(s**2 + 1) with A = 18.4, n = 15, m = 11 the values at t = 0.5, 1, 3 agree with e**(-t) and sin(t) to about 1e-8
Euler Summation: repeated averaging (binomial weights) of the partial sums of an alternating series accelerates convergence; it is the acceleration used in the Euler algorithm and in Crump's epsilon-algorithm variants
Epsilon And QD Acceleration: Crump and de Hoog accelerate the Fourier series with the epsilon algorithm or the quotient-difference (continued fraction) algorithm; de Hoog-Knight-Stokes uses 2*M + 1 terms with parameters T about 2*t_max and c slightly above the abscissa of convergence
De Hoog Algorithm: for time 0 < t < 2*T evaluate F(c + i*k*pi/T), k = 0..2*M, build the continued-fraction coefficients by the qd algorithm, and evaluate the Pade-type approximant at z = e**(i*pi*t/T); robust for oscillatory and discontinuous f
Weeks Method: expand f(t) = e**(sigma*t) * sum_(n>=0) a_n*e**(-b*t)*L_n(2*b*t) with Laguerre polynomials; since L{e**(-b*t)*L_n(2*b*t)}(s) = (s - b)**n/(s + b)**(n+1), the a_n are Taylor coefficients of a Moebius-transformed F, computed by FFT on a circle
Weeks Parameters: sigma must exceed the abscissa of convergence and b controls the Laguerre scale; optimal (sigma, b) can be found by minimising a bound on the truncation error (Weideman); effective for smooth f
Bromwich Quadrature With Midpoint Rule: for the Talbot contour s(theta) the integrand is analytic and periodic in theta, so the midpoint rule on N points has error O(e**(-c*N)) (geometric)
Choice Of c: for Fourier-series methods take c about sigma_0 + (ln(1/eps))/(2*T) to balance discretisation error e**(-2*c*T) against growth e**(c*t) of the integrand and loss of precision
Cost Comparison: Stehfest N real evaluations of F per t; Talbot M complex evaluations per t; Euler 27 complex evaluations per t; de Hoog 2*M + 1 complex evaluations shared over all t in (0, 2*T) (so cheap for many t)
Applicability Summary: Stehfest for smooth monotone f and real F; Talbot for F analytic off the negative axis; Euler and de Hoog for general F including oscillation; Weeks for smooth f; Post-Widder only in exact arithmetic
Inversion Of Rational Functions With Delays: for F(s) = R(s)*e**(-a*s) invert R and shift by a; for F = N(s)/(D(s) + M(s)*e**(-a*s)) expand in the geometric series sum_k (-M*e**(-a*s)/D)**k and shift term by term (valid where abs(M*e**(-a*s)/D) < 1)
Numerical Inversion Of Sqrt Type Functions: for F containing sqrt(s) or s**alpha use a Talbot or Hankel contour wrapping the cut; fixed Talbot in double precision gives about 11 to 12 digits for e**(-sqrt(s)) at t = 1 (error 5e-12 at M = 16, 2e-13 at M = 24 against e**(-1/4)/(2*sqrt(pi)))
Numerical Inversion Of Bessel Type Functions: F(s) = 1/sqrt(s**2 + 1) has poles at s = +-i, so Bromwich needs c > 0; Euler and de Hoog handle it; Stehfest converges slowly because J_0 oscillates
Detecting Discontinuities: at a jump f(t_0) the Fourier-series methods converge to (f(t_0+) + f(t_0-))/2 with Gibbs oscillations of about 9 percent; Talbot loses accuracy near t = a for delays e**(-a*s)
Error Estimation: run the algorithm with two parameter sets (M and M + 4, or A and A + 2) and compare; agreement to d digits indicates about d correct digits unless the discretisation and rounding errors cancel by accident
Vector And Matrix Inversion: for F matrix valued (resolvent (s*I - A)**(-1)) invert entrywise; for e**(t*A) the Talbot contour gives geometric convergence in the number of linear solves (Schmelzer-Trefethen)
Laguerre And Chebyshev Spectral Inversion: expansion in Laguerre functions e**(-t/2)*L_n(t) gives L{e**(-t/2)*L_n(t)}(s) = (s - 1/2)**n/(s + 1/2)**(n+1); coefficient recovery needs F on the unit-circle image of the Moebius map
Padé Inversion: replace F by a rational Pade approximant at a chosen expansion point and invert exactly by partial fractions; accurate near the expansion regime in t, may introduce spurious poles
Prony And Exponential Sum Inversion: approximate f by sum_j c_j*e**(-lambda_j*t) with K terms from samples; its transform sum c_j/(s + lambda_j) has K poles, and conditioning worsens rapidly with K (Laplace exponential-sum fitting)

Inverse Problems, Regularisation, And Completely Monotone Recognition:

Hadamard Ill-Posedness: the map f -> F = L{f} is injective but not boundedly invertible; f_n(t) = sin(n*t) has transform n/(s**2 + n**2) with sup norm 1/n -> 0 while f_n stays of norm 1, so arbitrarily small data errors produce arbitrarily large errors in f
Compact Operator View: for data on a finite interval s in [s_1, s_2] with s_1 > 0, K f(s) = integral(0..inf) e**(-s*t) f(t) dt from L2(0, inf) to L2(s_1, s_2) is Hilbert-Schmidt (integral of 1/(2*s) ds < inf), hence compact with exponentially decaying singular values and the inverse problem is severely ill-posed
Picard Condition: a solution of K f = F exists in L2 iff sum_n abs(<F, u_n>)**2/sigma_n**2 < inf for the singular system (sigma_n, u_n, v_n) of K
Tikhonov Regularisation: f_alpha = argmin_f ||K f - F_delta||**2 + alpha*||f||**2 = (K*K + alpha*I)**(-1) K* F_delta; filter factors sigma_n**2/(sigma_n**2 + alpha)
Tikhonov With Smoothness: replace ||f||**2 by ||f''||**2 or ||L f||**2 to damp oscillations; with a nonnegativity constraint f >= 0 this is the NNLS formulation used in CONTIN-type programs
Truncated SVD: f_k = sum_(n<=k) <F_delta, u_n>/sigma_n * v_n with truncation level k chosen from the noise level
Discrepancy Principle: choose alpha so that ||K f_alpha - F_delta|| = delta (noise level), giving convergence rate O(delta**(2*mu/(2*mu + 1))) under source conditions
L-Curve And GCV: other parameter choices: corner of the log-log curve (||K f_alpha - F_delta||, ||f_alpha||), or minimiser of the generalised cross-validation functional
Maximum Entropy Inversion: maximise S[f] = -integral f(t)*ln(f(t)/m(t)) dt subject to integral e**(-s_j*t) f(t) dt = F_j (j = 1..J); the solution is f(t) = m(t)*exp(-sum_j lambda_j*e**(-s_j*t)) with Lagrange multipliers lambda_j
Exponential Sum Fitting Conditioning: Laplace data at integer s_j correspond (x = e**(-t)) to Hausdorff moments, with Hilbert-matrix conditioning growing like 10**(1.5*J) in the number J of data
Relaxation Spectrum Example: stress relaxation G(t) = integral H(tau)*e**(-t/tau) d ln(tau) is a Laplace transform in 1/tau, and spectral recovery (CONTIN, Tikhonov, MaxEnt) is the inverse Laplace problem; similar problems occur in NMR T2 relaxometry and dynamic light scattering g1(tau) = integral G(Gamma)*e**(-Gamma*tau) dGamma
Euclidean Correlator Example: lattice-field correlators C(tau) = integral rho(omega)*e**(-omega*tau) d omega with rho >= 0 are Laplace transforms of spectral densities; extracting rho(omega) is the inverse Laplace problem
Stieltjes Continued Fraction Link: a Stieltjes function F(s) = integral mu(dx)/(s + x) with a determinate moment problem has a J-fraction expansion F(s) = m_0/(s - b_0 - a_1**2/(s - b_1 - ...)) whose convergents are the diagonal Pade approximants of F and converge for s off the support of mu
Completely Monotone Test: F is the Laplace transform of a positive function or measure iff F is completely monotone on (0, inf) (Bernstein-Widder); f(t) = sin(t) fails since F = 1/(s**2 + 1) has F'' = (6*s**2 - 2)/(s**2 + 1)**3 which changes sign
Completely Monotone Examples: 1/(s + a)**p (p > 0, a >= 0), e**(-a*sqrt(s)), ln(1 + 1/s), e**(-t*phi(s)) with phi Bernstein, 1/phi(s) with phi Bernstein; each is the transform of a nonnegative measure
Bernstein Function Reciprocal: if phi is a nonzero Bernstein function then 1/phi is completely monotone, i.e. L{U}(s) = 1/phi(s) for the potential measure U of the subordinator with Laplace exponent phi
Complete Bernstein Functions: phi is complete Bernstein iff phi(s)/s is Stieltjes; examples s**alpha (0 < alpha <= 1), ln(1 + s), s/(s + a); their reciprocals are Stieltjes functions
Subordinator Transition Density: e**(-t*phi(s)) = integral e**(-s*x) p_t(dx) with p_t a probability measure on [0, inf); phi(s) = s**alpha (0 < alpha < 1) gives the one-sided alpha-stable law whose density is obtained by the Hankel/branch-cut formula
Inverse Of Laplace Exponent s**alpha: L**(-1){e**(-t*s**alpha)}(x) = (1/pi) sum_(k>=1) ((-1)**(k+1)/k!) * Gamma(alpha*k + 1)*sin(pi*alpha*k)*t**k/x**(alpha*k + 1) (Pollard series for 0 < alpha < 1, x > 0)
Inverse Of Linear Combination Of Powers: L**(-1){1/(s**alpha + a)} = t**(alpha - 1)*E_(alpha,alpha)(-a*t**alpha) (completely monotone for 0 < alpha <= 1); the same function is the relaxation kernel of fractional models
Network Of Exponential Kernels: a nonnegative sum of exponentials K(t) = sum_j c_j*e**(-lambda_j*t) has rational (Stieltjes-type) transform sum_j c_j/(s + lambda_j), is completely monotone, and K(abs(t - t')) is a positive-definite kernel on R (each e**(-lambda*abs(tau)) is, and positive-definite kernels are closed under nonnegative mixtures); mixtures approximate power-law memory
State Space Kernel Inversion: for H(s) = C*(s*I - A)**(-1)*B the kernel is K(t) = L**(-1){H}(t) = C*e**(t*A)*B; with diagonal A the modal form K(t) = sum_n C_n*B_n*e**(lambda_n*t) is what S4D and S5 evaluate (Vandermonde structure e**(lambda_n*t_k))
Transfer Function Fitting: given a measured kernel K(t) or frequency samples H(i*w), rational approximation (Vector Fitting, AAA, Loewner, balanced truncation) yields a low-order H whose inverse transform is a sum of modes; this is the system-identification route to long-convolution layers
Matrix Exponential For Neural ODEs: for h' = W*h, h(t) = e**(t*W)*h(0) = L**(-1){(s*I - W)**(-1)}*h(0); Talbot or scaling-and-squaring Pade evaluates it, and eigenvalues of W with Re(lambda) > 0 imply exponential growth of the hidden state
Fractional Neural Dynamics: Caputo fractional neural ODE C_D**alpha h = W*h has solution h(t) = E_alpha(t**alpha*W)*h(0) = L**(-1){s**(alpha - 1)*(s**alpha*I - W)**(-1)}*h(0); power-law memory replaces exponential decay
Laplace Domain Learning: methods that learn the Laplace-domain operator (neural operators acting on F(s)) must invert numerically; Stehfest is unstable under network noise, Talbot and de Hoog are preferred, and errors in F amplify according to the ill-posedness above

==================== INVERSION RECIPES, DISTRIBUTIONAL INVERSES, AND CHANGE-OF-VARIABLE RULES ====================

Residue Recipes, Distributional Inverses, And Variable Substitutions:

Residue Of Sine Transform: w/(s**2 + w**2) has simple poles at s = +-i*w with residues e**(+-i*w*t)/(+-2*i), summing to sin(w*t)
Residue Of Damped Sine Transform: 1/((s + a)**2 + w**2) has poles -a +- i*w with residues e**((-a +- i*w)*t)/(+-2*i*w), summing to e**(-a*t)*sin(w*t)/w
Residue At Double Pole: Res(e**(s*t)/(s + a)**2, s = -a) = t*e**(-a*t); at a triple pole t**2*e**(-a*t)/2
Residue At Origin Of 1 Over s^n: Res(e**(s*t)/s**n, s = 0) = t**(n-1)/(n-1)!
Residue Leibniz Form: if F(s) = G(s)/(s - p)**m with G analytic at p then the residue of F*e**(s*t) at p equals e**(p*t) * sum_(j=0..m-1) (G^(j)(p)/j!) * t**(m-1-j)/(m-1-j)!
Zero Pole Cancellation: a numerator zero at a pole removes that mode, e.g. (s + 1)/((s + 1)*(s + 2)) = 1/(s + 2) -> e**(-2*t); in state-space terms an uncontrollable or unobservable mode
Pole Location Dictionary: pole at s = 0 gives a constant or ramp term; real negative pole decays; real positive pole grows e**(p*t); imaginary pair gives undamped oscillation; complex pair with Re < 0 damped oscillation, with Re > 0 growing oscillation
Scale And Shift Substitution: L**(-1){F(a*s + b)}(t) = (1/a)*e**(-b*t/a)*f(t/a) (a > 0)
Inverse Of F(sqrt(s)): if F(p) = integral(0..inf) e**(-p*u) phi(u) du then L**(-1){F(sqrt(s))}(t) = (1/(2*sqrt(pi)*t**(3/2))) integral(0..inf) u*e**(-u**2/(4*t))*phi(u) du (example: F(p) = 1/p, phi = 1 gives 1/sqrt(pi*t))
Inverse Of F(s)/s**n By Repeated Integration: L**(-1){F(s)/s**n}(t) = integral(0..t) (t - u)**(n-1)/(n-1)! f(u) du
Inverse Of s**n F(s): L**(-1){s**n*F(s)} = f^(n)(t)*H(t) + sum_(k=0..n-1) f^(k)(0+)*delta^(n-1-k)(t) (classical derivative for t > 0 plus the impulses produced by the initial values; distributional derivative of f*H)
Inverse Of Exponential In 1/s: L**(-1){e**(-a/s)} = delta(t) - sqrt(a/t)*J_1(2*sqrt(a*t)) and L**(-1){e**(a/s)} = delta(t) + sqrt(a/t)*I_1(2*sqrt(a*t))
Inverse Of Hyperbolic Functions Of s: 1/cosh(s) = 2*sum_(n>=0) (-1)**n*e**(-(2*n + 1)*s) -> 2*sum (-1)**n*delta(t - (2*n + 1)); 1/sinh(s) -> 2*sum_(n>=0) delta(t - (2*n + 1)); coth(s) -> delta(t) + 2*sum_(n>=1) delta(t - 2*n)
Inverse Of Geometric Series In Delays: 1/(1 + e**(-s)) = sum_(n>=0) (-1)**n*e**(-n*s) -> sum_(n>=0) (-1)**n*delta(t - n) (alternating comb); e**(-s)/(1 - e**(-s)) -> sum_(n>=1) delta(t - n)
Inverse Of Fractional Power s**alpha: L**(-1){s**alpha} = t**(-alpha-1)/Gamma(-alpha) in the sense of Hadamard finite part (alpha not in N), the kernel of the fractional derivative of order alpha
Inverse Of A Product Of Powers: L**(-1){(s + a)**(-mu)*(s + b)**(-nu)} = (t**(mu+nu-1)*e**(-a*t)/Gamma(mu + nu)) * 1F1(nu; mu + nu; (a - b)*t) for mu, nu > 0; for mu = nu = 1/2 this is e**(-(a+b)*t/2)*I_0((a - b)*t/2)
Inverse Of Reciprocal Of A Laplace Exponent: if phi is Bernstein then L**(-1){1/phi(s)} is the potential measure U of the subordinator (U(dx) = integral(0..inf) P(X_t in dx) dt)
Inverse Of Rational Function With Equal Degrees: F(s) = (b_n*s**n + ...)/(s**n + ...) = b_n + (strictly proper part), so f(t) = b_n*delta(t) + L**(-1){strictly proper part}
Inverse Of Matrix Fraction: L**(-1){N(s)*D(s)**(-1)} for polynomial matrices is C*e**(t*A)*B for any minimal realisation (A, B, C) of the proper part
Inverse Of Integral Of Transform Over s: L**(-1){integral(s..inf) F(u) du} = f(t)/t whenever f(t)/t is locally integrable at 0 (f(0+) = 0 or f(t) = O(t))
Distributional Inverse At t = 0: the inverse of F(s) = s**n/(s + a) is delta^(n-1)(t) - a*delta^(n-2)(t) + ... + (-a)**(n-1)*delta(t) + (-a)**n*e**(-a*t)*H(t) (polynomial division)
Inverse Of Proper Rational By Polynomial Division: s**2/(s + a) = s - a + a**2/(s + a) -> delta'(t) - a*delta(t) + a**2*e**(-a*t)*H(t)
Table Of Initial Value Checks: for strictly proper F(s) = P/Q with deg Q - deg P = r, f(0+) = 0 for r >= 2, f(0+) = lead coefficient ratio for r = 1, and f^(r-1)(0+) = b_m/a_n
Relative Degree And Smoothness: if F(s) = O(s**(-r)) as s -> inf then f*H is r - 2 times continuously differentiable and its derivative of order r - 1 has a jump of size lim_(s->inf) s**r*F(s) at t = 0 (r = 1: f jumps, r = 2: f continuous with a kink)
Initial Slope From Transfer Function: g'(0+) = lim_(s->inf) s*(s*G(s) - g(0+)) for the impulse response of a proper system without direct term
Inverse Laplace Of Series Resolvent: L**(-1){sum_k A**k/s**(k+1)} = sum_k A**k*t**k/k! = e**(t*A) for all A (entire in t)
Stability From Inverse: for a proper rational F, f is absolutely integrable iff f -> 0 iff all poles lie in the open left half-plane; poles on the imaginary axis give bounded (simple) or unbounded (repeated) non-decaying terms, and poles in the right half-plane give exponential growth
Paley Wiener Theorem: f in L2(0, inf) iff F is analytic on Re(s) > 0 with sup_(sigma>0) integral abs(F(sigma + i*w))**2 dw < inf (F in H2 of the right half-plane); then norm(f)_2**2 = (1/(2*pi)) integral abs(F(i*w))**2 dw
Paley Wiener Compact Support: f in L2 with support in [0, T] iff F is entire, square integrable on the imaginary axis, and abs(F(s)) <= C*e**(T*max(0, -Re(s))) (entire function of exponential type T)
Compact Support Growth Bound: for f supported on [0, T], F is entire and abs(F(s)) <= (integral abs(f)) * e**(T*max(0, -Re(s))); the Bromwich integral gives the same f for every real c
Titchmarsh Convolution Theorem: if f and g are locally integrable on [0, inf) and f * g = 0 on [0, T] then there are a, b >= 0 with a + b >= T, f = 0 on [0, a), g = 0 on [0, b); consequence for inverse: supports add under products of transforms
Operational Calculus Of Mikusinski: the convolution ring of causal locally integrable functions has no zero divisors (Titchmarsh theorem), so its field of fractions of convolution quotients contains the differentiation operator s as 1/(H(t)), giving a rigorous algebraic inverse Laplace calculus for rational and exponential operators
Heaviside Operational Calculus Example: with p = d/dt, 1/(p + a) acts on an input u as convolution with e**(-a*t)*H(t); applied to the impulse it returns e**(-a*t)*H(t) = L**(-1){1/(s + a)}; (p**2 + w**2)**(-1) applied to the impulse gives sin(w*t)*H(t)/w and applied to the unit step gives (1 - cos(w*t))*H(t)/w**2

==================== FALLBACK AND APPROXIMATION METHODS: INVERSE LAPLACE ====================

Fallback Diagnosis - Which Inversion Algorithm Applies (items marked chk were machine-checked in pure Python on F=1/(s+1), 1/(s^2+1), 1/sqrt(s+1)):
Inversion fallback ladder: use this order when no table row, partial-fraction, shift or convolution rule gives f(t): 1 F rational -> residues by poles (exact, see partial-fractions catalogs); 2 F with few simple branch points -> Hankel contour or Talbot-type deformed contour; 3 F analytic in a sector and smooth f -> Talbot (fixed, Weideman optimized, or hyperbolic) at precision of about 0.6 digits per node; 4 only real-axis values of F available -> Gaver-Stehfest or Gaver-Wynn-rho with multiprecision (needs about 1.1 N working digits, chk); 5 f oscillatory or discontinuous -> Euler (Abate-Whitt) or de Hoog with Fourier series on a vertical line; 6 many t values needed -> Dubner-Abate/Durbin FFT or Weeks; 7 F known only at samples or noisy -> rational fit then residues (AAA, vector fitting) or regularised exponential fit; 8 time-stepping with kernels -> convolution quadrature (Lubich); 9 certification -> two-method comparison plus Cauchy trapezoid error bound.
Decision feature table for inversion: smoothness class of f (analytic, piecewise smooth, with jumps), oscillation frequency omega relative to the time scale, singularity locus of F (poles on the imaginary axis, branch cuts on the negative axis, essential singularities such as e^(-sqrt s) or e^(-s tau)), tail behaviour (exponential or algebraic), number of t values, availability of F on the complex plane versus the real axis only, and the multiprecision budget.
Closed-form-failure signs for inversion: F with irrational branch points mixed with poles, F with infinitely many poles of an essential nature (coth(sqrt s) type), F given by quadrature or by a numerical ODE solve in s, F containing delays e^(-s tau) with large tau (jump trains), and F known only as data on a line.
Cost model for inversion: Talbot costs M complex evaluations of F per t (M = 16 to 64), Stehfest costs N real evaluations (N = 10 to 30) but needs N to 2N digits of multiprecision, Euler costs 2 to 3 times 15 to 40 complex evaluations, de Hoog costs 2M+1 evaluations shared by all t in a window, FFT methods cost N log N for N equispaced t, Weeks costs N evaluations shared by all t, convolution quadrature costs O(N log N) per step window.
Precision rule for inversion: every algorithm that samples F on a contour amplifies rounding by the size of e^(zt) F(z) on the contour relative to |f(t)|, so the usable digits are digits_working - log10(amplification); Talbot in double precision caps near 12 to 14 digits, Stehfest has amplification about 10^(1.1 N) and needs multiprecision, Euler has amplification about e^(A/2) (A = ln 10 times the target digits).
Two-method check for inversion: always invert by two unrelated algorithms (for example Talbot at M and M+8 nodes and Euler with A and A+2) and accept only when the two agree to the tolerance on the whole t grid; a single-method result is not an error estimate, as Stehfest on oscillatory data can be wrong in the first digit with no warning (chk, error 1e-3 for sin 3t at N=22 even with 60 digits).

Fixed Talbot And Optimized Talbot Contours:
Abate-Valko fixed Talbot: f(t) = (2/(5t)) sum_(k=0)^(M-1) Re[gamma_k F(delta_k/t)], delta_0 = 2M/5, delta_k = (2 k pi/5)(cot(k pi/M) + i), gamma_0 = e^(delta_0)/2, gamma_k = (1 + i (k pi/M)(1 + cot^2(k pi/M)) - i cot(k pi/M)) e^(delta_k);; error behaves like 10^(-0.6 M): in an equivalent implementation M=16 gave 3e-12 to 4e-12, M=24 gave 1e-14 to 3e-13 and M=32 gave 7e-12 to 2e-11 (rounding takes over because e^(delta_0) = e^(2M/5) grows) (chk).
Fixed Talbot precision law: working precision must exceed the target by about 0.4 M digits (cancellation of terms of size e^(0.4 M)), so M = 32 at 16 digits yields only 11 digits (chk) and multiprecision with M + 10 digits yields M*0.6 digits; Abate-Valko give 0.6 M digits at precision M.
Weideman-Trefethen optimized Talbot contour: z(theta) = (N/t)(0.5017 theta cot(0.6407 theta) - 0.6122 + 0.2645 i theta) with the trapezoid rule at midpoints theta_k = -pi + (k+1/2) h, h = 2 pi/N, f(t) = (h/(2 pi i)) sum e^(z t) F(z) z'(theta); measured here for F = 1/sqrt(s+1) at t=1: N=8 gives 4e-6, N=12 gives 6e-9, N=16 gives 2e-12, N=24 gives 1e-14 (chk, about 10^(-0.8 N)); published worst-case rate is slower (about 3.9^(-N)), constants 0.5017, 0.6407, 0.6122, 0.2645 reproduced from memory and confirmed by these tests.
Talbot contour failure on imaginary-axis poles: for F=1/(s^2+1), t=3 the same optimized contour at N=24 reaches only 1e-6 (chk) because the poles at +-i lie close to the contour whose width at theta=0 is set by N/t; use more nodes, a contour shifted right of the poles (hyperbolic or parabolic variants with margin), or Euler.
Talbot applicability condition: F must be analytic in the plane outside a wedge around the negative real axis (no singularities in the sector enclosed by the left-opening curve); poles with large imaginary parts relative to t (oscillation omega t above about 10) degrade accuracy since the contour cannot enclose them in the required wedge; scaling N with omega t is necessary.
Talbot choice of N versus t: nodes scale as (N/t) so a single N gives accuracy for all t in a window only if t_max/t_min is below about 10 (decade rule); wider ranges should be split into windows of one decade each and N set at the cost of M(t) computed per window, reusing F values only within the window.
Talbot with multiprecision for extreme digits: set working digits D = 1.5 N and take N = 1.7 times target digits; this reaches 30 to 50 digits with N around 60 to 90 and is the recommended fallback when Stehfest cannot reach the accuracy because of its cost in digits (Abate-Valko 2004).
Talbot error estimate: the discretization error equals the sum of aliased copies f_N(t) - f(t) = sum_(k>=1) of the residual with magnitude e^(-c N) times |F| scale; estimate by running N and N+4 and taking the difference of the two outputs, which overestimates the error of the N+4 result by the geometric factor.

Weideman Parabolic And Hyperbolic Contours:
Parabolic contour: z(theta) = (N/t)(0.1309 - 0.1194 theta^2 + 0.2500 i theta), integrate by trapezoid in theta over (-pi, pi) with step 2 pi/N; geometric convergence in N for F analytic off a left-opening sector, slightly slower than the hyperbola; the constants are those of Weideman-Trefethen 2007 (not machine-checked here).
Hyperbolic contour: z(theta) = mu (1 + sin(i theta - alpha)) with mu = 4.4921 N/t, alpha = 1.1721 (optimized for Re z -> -inf behaviour) gives about 3.89^(-N) convergence; the contour opens to the left with asymptotic angle 2 alpha, which lets it avoid poles with large imaginary parts better than the Talbot cotangent form at same cost (Weideman 2006, constants not machine-checked).
Sector-adapted hyperbola for oscillatory poles: choose the opening angle phi larger than the argument of the nearest singularity of F relative to the negative axis and set mu = N/t; this allows poles at argument up to phi to remain enclosed, while a smaller opening angle makes the sum diverge exponentially, failure test is a growth of terms |e^(zt) F(z)| away from the contour.
Weideman-Trefethen parameter selection by optimisation: for F analytic in a sector of half-angle d around the negative real axis the optimal contour parameters (alpha, mu) minimise the error constant e^(-c(d) N) with c(d) increasing with d; if d is unknown, use the table values for d about 1.1 radians and verify by the scale test of the parameter robustness entry.
Contour truncation criterion: the trapezoid in theta over (-pi, pi) discards tails of the Hankel-like integral of size |e^(z(theta) t) F(z)| at |theta| = pi; accept when the ratio of the end term to the central term is below the tolerance, otherwise increase N; failure when F grows exponentially in the left half plane (e^(-s tau) with tau > 0 requires t > tau handling).
Direct Cauchy-integral Bromwich with trapezoid: f(t) = (1/(2 pi i)) integral over the Bromwich line is a non-compact analytic integral; the trapezoid rule in the Bromwich variable w = sigma + i y converges only algebraically (O(1/N) decays from oscillatory tails) while the same trapezoid on a deformed closed-form contour converges geometrically; the principle behind all modern algorithms is conformal contour deformation (Trefethen-Weideman-Schmelzer 2006).
Rational approximation viewpoint of Talbot quadrature: contour quadrature of the Bromwich integral equals the rational approximation r(z) = sum w_k/(z - z_k) of e^z on the negative real axis; the optimal rational approximation (Caratheodory-Fejer) converges as 9.28903^(-n) (Gonchar-Rakhmanov constant); the best contour quadratures reach about 3.89^(-N) and the CF method gives the sharp limit.
Parameter robustness test of contour methods: recompute with the contour scaled by factors 0.8 and 1.25; results agreeing to the tolerance show that the integral is dominated by the contour and not by missed singularities; disagreement signals a pole inside the sector or branch cuts crossing the contour (see ROC diagnostics chapter).
Cauchy transform and Bessel-type F: for F with Bessel functions of sqrt(s) (heat conduction in a cylinder) the contour must avoid all zeros of the denominator on the negative axis, which are real, so the Talbot-type wedge condition is satisfied exactly and N=16 to 24 gives 1e-10 (typical use case, unchecked).

Gaver-Stehfest And Gaver-Wynn-Rho:
Gaver-Stehfest formula: f(t) ~ (ln 2/t) sum_(k=1)^N V_k F(k ln 2/t), V_k = (-1)^(k+N/2) sum_(j=floor((k+1)/2))^(min(k,N/2)) j^(N/2) (2j)!/((N/2-j)! j! (j-1)! (k-j)! (2j-k)!) with N even; uses only real F values, which makes it the method of last resort when only real-axis data is available.
Stehfest precision law: the V_k alternate in sign and have size up to 10^(0.9 N); working precision must be about 1.1 N digits to keep the sum, giving about 0.5 N correct digits for smooth non-oscillatory f; measured for F=1/(s+1) at t=1: N=18 needs 18 digits to reach 1.5e-9 (14 digits gives 1.6e-4), N=26 needs 28 digits to reach 2e-13 (18 digits gives 5e-3) (chk).
Stehfest accuracy versus N: with enough precision, N=10 gives 9e-5, N=14 gives 9e-7, N=18 gives 5e-9, N=26 gives 7e-14 (chk, F=1/(s+1), t=1), roughly 0.5 N digits; beyond N of 30 the result stops improving unless the function is very smooth and precision is raised accordingly.
Stehfest failure on oscillation: for F = 1/(s^2+1) at t=3 the error is 0.24 (N=10), 2e-2 (N=16), 1e-3 (N=22) even at 60 digits (chk), because the algorithm samples on the real axis where oscillation information is lost and convergence needs omega t small (omega t below about 1 for 4 digits); use Euler or Talbot for any oscillatory f.
Stehfest failure on discontinuity: for f with a jump such as u(t-1) the Gaver sequence converges only like 1/n away from the jump and not at all at the jump, so the result has 2 to 3 digits at best (unchecked); use Euler or the Fourier-series method with Lanczos sigma smoothing, or split at the jump using the delay factor in F.
Gaver functionals and Gaver-Wynn-rho: the Gaver functional f_n(t) = (n ln 2/t) C(2n,n) sum_(k=0)^n (-1)^k C(n,k) F((n+k) ln 2/t) has expansion in 1/n and is accelerated by the Wynn rho algorithm (rho_(k+1)^(n) = rho_(k-1)^(n+1) + k/(rho_k^(n+1) - rho_k^(n))); Abate-Valko give multiprecision digits law: precision about 2.1 M for M accelerated terms (unchecked constant), accuracy exponential in M for smooth f.
Stehfest-like methods with optimal scale: the factor ln 2 is chosen for monotone f; for oscillatory or sharply peaked f a different scale parameter q (replace ln 2 by q) and different weights ("Stehfest-Valko") partially compensate, but no choice cures oscillatory failure; diagnostic is the plot of f_n against n showing oscillating errors.
Cost of Stehfest in multiprecision: N real function evaluations at precision 1.1 N digits cost O(N M(D)) with D=1.1 N digits, so N=40 at 45 digits is cheap with a big-number library, but F must itself be computed in D digits (a hidden cost when F is built by quadrature).
Choice between Talbot and Stehfest: Talbot needs complex F and gives 0.6 digits per node at double precision limit 13 digits; Stehfest needs real F and gives 0.5 digits per node but only for non-oscillatory functions; whenever F can be evaluated at complex points, Talbot is the better first choice.

Euler (Abate-Whitt), Fourier-Series And De Hoog Methods:
Euler algorithm (Abate-Whitt): f(t) ~ (e^(A/2)/t) [ (1/2) Re F(A/(2t)) + sum_(k=1)^(infinity) (-1)^k Re F((A + 2 k pi i)/(2t)) ] with the alternating series accelerated by Euler summation (binomial average of partial sums S_n through S_(n+m) with weights C(m,j)/2^m); aliasing error about e^(-A); n=15, m=11 and A=18.4 gave 3e-9 for e^(-t) and 3e-9 for sin t at t=3 (chk).
Euler algorithm parameters and cost: A = ln(10) times the target digits (A=18.4 for 8 digits); n+m about 26 evaluations of F (complex) for 8 digits, 40 for 12 digits; the amplification is e^(A/2), so double precision caps near 12 to 13 digits; working precision must be digits + A/(2 ln 10) digits, which is why multiprecision is needed for more than 12 digits.
Euler algorithm domain of validity: works for oscillatory and for discontinuous f away from jumps; f must be of bounded exponential order; the error constant involves the nearest singularity at distance from the Bromwich line, so poles with large imaginary parts decrease accuracy proportionally to their size times t.
Durbin and Dubner-Abate Fourier-series inversion: f(t) = (e^(at)/T)[ F(a)/2 + sum_(k>=1) Re(F(a + i k pi/T) e^(i k pi t/T)) ] for 0 < t < 2T with aliasing error e^(-2 a T)|f| bound and tail of the series decaying like the decay of F; the plain series converges only like 1/k when f(0+) != 0 (chk: 1.5e-3 at N=400 and 1.5e-2 at N=40 for F=1/(s+1), a=2), and requires acceleration (epsilon, Euler, Cohen) to be usable.
Dubner-Abate cosine form for f(t)=0 for t<0: f(t) = (2 e^(at)/T)[ Re F(a)/2 + sum_(k>=1) Re F(a + i k pi/T) cos(k pi t/T) ], with the period 2T and a chosen so that e^(-2 a T) is about the tolerance (a = 18.4/(2T) typically); the FFT evaluates all t_j = j T/N (cost O(N log N)) but the aliasing error and the 1/N truncation must both be controlled.
Crump and de Hoog acceleration of the Fourier series: apply the epsilon algorithm or the quotient-difference algorithm to the partial sums of the Fourier series, convergence becoming geometric for smooth f; Crump (1976) used epsilon, de Hoog-Knight-Stokes (1982) uses continued fraction evaluation with 2M+1 terms and a recurrence that is stable for the whole t range.
de Hoog-Knight-Stokes algorithm: choose T larger than the largest t (T about 2 t_max), alpha slightly above the abscissa (alpha = 0 for bounded f, a = alpha - ln(tol)/(2T)), compute Fourier coefficients c_k = F(a + i k pi/T), form the quotient-difference continued fraction of the power series sum c_k z^k, evaluate the continued fraction at z = e^(i pi t/T) with the recurrence A_n = A_(n-1) + d_n z A_(n-2); cost 2M+1 evaluations of F shared among all t < 2T; M = 20 to 40 for 8 digits.
de Hoog failure modes: poles on the Bromwich line cause breakdown in the quotient-difference scheme (zero divisor in e_k), branch cuts on the imaginary axis degrade the continued fraction convergence, and for t near 2T the series wraps around; always take T >= 2.5 t_max and compare with M+10 terms.
Wynn epsilon acceleration of Fourier-series Laplace inversion: the transformed sequence converges geometrically for smooth f with rate set by the nearest singularity of the Fourier-coefficient generating function; breakdown of the epsilon table with exactly equal consecutive terms yields division by zero, treat by the Wynn special rule (set eps = 1e60 and skip) or switch to the rho algorithm (see Wynn epsilon algorithm in the sequences catalog).
Cohen-Villegas-Zagier acceleration of alternating series: for sum (-1)^k a_k with a_k the moments of a positive measure, d = (3+sqrt 8)^n, d = (d + 1/d)/2, b = -1, c = -d, s = 0, then for k = 0 to n-1: c = b - c, s = s + c a_k, b = (k+n)(k-n) b/((k+1/2)(k+1)), result s/d with error of order (3+sqrt 8)^(-n) = 5.83^(-n): chk n=14 gives 1.5e-13 on sum (-1)^k/(k+1) = ln 2 and n=6 gives 1e-6.
Euler transform of an inversion series versus Cohen: Euler binomial averaging reaches 1e-8 with 26 terms and handles non-monotone coefficients, Cohen reaches 1e-13 with 14 terms but requires the series to be alternating with a_k a moment sequence (totally monotone), failing otherwise; use Euler when unsure of the structure.
Lanczos sigma factors against the Gibbs phenomenon: multiply Fourier terms by sigma_k = sin(pi k/N)/(pi k/N) to reduce the overshoot at jumps from 9% to under 1% at the price of smearing the jump over width 2T/N; combine with Euler summation when the function has isolated jumps.
Fejer (Cesaro) summation as a variant: weight Fourier terms by (1 - k/N) to enforce positivity of the Dirichlet kernel replacement, producing non-oscillatory but only first-order accurate results O(1/N); used for density inversion of probability distributions where non-negativity must be preserved, with the option of Richardson extrapolation of order 2.
Heaviside train and delays in the Fourier method: for F with e^(-s tau) factors, the inverse is delayed by tau, so choose T > tau + t_max to avoid wrap-around, and the aliasing term at t near tau becomes the main error; subtract the delayed jump analytically when the delay structure is known.

Laguerre, Jacobi, Weeks, Papoulis And Series Methods:
Weeks method: write f(t) = e^(sigma t) sum_(n>=0) a_n e^(-b t) L_n(2 b t); then F(s) = sum_n a_n (s - sigma - b)^n/(s - sigma + b)^(n+1), so a_n are the Taylor coefficients in w of Phi(w) = (2b/(1-w)) F(sigma + b (1+w)/(1-w)), computed by the trapezoid rule on |w| = r (FFT of length 2N, radius r<1 with r^N about epsilon), then f(t) is summed by the Laguerre three-term recurrence; cost N evaluations of F shared by all t.
Weeks error law and parameters: the coefficients a_n decay like r^n where r is set by the singularities of F relative to the circle map; for F with singularities only at Re s <= sigma0, choose sigma slightly above sigma0 and b of order 1 over the time scale (b = N/(2 t_max) is a starting rule); convergence is geometric for smooth f, but if F has singularities on the line Re s = sigma0 (oscillatory with unit modulus) the coefficients decay only algebraically.
Weideman improvement of Weeks: replace the trapezoid on the unit circle by a trapezoid on a deformed contour in w; allows optimal (sigma, b) from a small search (about 20 trial evaluations) giving 10 to 12 digits for N=64 for functions with branch cuts; the failure case of Weeks (poles close to the unit circle) is the generator of the parameter search.
Abate-Choudhury-Whitt Laguerre method (probability setting): scale the Laguerre expansion with (sigma, b) chosen by the Cauchy-integral bound of the coefficients and use FFT to compute them; for probability densities the weak positivity is lost by truncation and error is governed by the tail of Laguerre coefficients, diagnosed by the monotone tail ratio |a_(n+1)/a_n|.
Laguerre series on t versus on log t: for f with t^p endpoint singularity the Laguerre series converges only algebraically (n^(-p-1)); replace t by log-variable x = ln t and use Hermite expansion, or factor out t^p by generalized Laguerre L_n^(p), which has transform F with factor (s-1/2)^n/(s+1/2)^(n+p+1).
Jacobi series inversion: expansion of f(t) in Jacobi polynomials in e^(-t) with weight (1-x)^alpha x^beta has coefficients as finite combinations of F at s = beta + 1 + k (integers), giving a method that uses F on a discrete real set; ill-conditioned (Hilbert-matrix type) and limited to about 10 terms at double precision.
Papoulis method: write f(t) = sum_(n=0)^(N) c_n P_n(2 e^(-t) - 1) in shifted Legendre polynomials of e^(-t) and find c_n from values F(k+1), k = 0 to N; the linear system is triangular but its condition grows exponentially, so it needs 2N digits and is only advisable for N below 12 with multiprecision (historical method, one of the standard class in Cohen's review).
Post-Widder inversion: f(t) = lim_(n->inf) ((-1)^n/n!) (n/t)^(n+1) F^(n)(n/t) with error O(1/n); needs derivatives of F of order n (obtained by Taylor jets or Cauchy circle integrals at n/t), accelerated by Salzer or Richardson to 6 digits at n = 15 to 25; needs high precision since derivatives are huge; chiefly of value when F^(n) has closed form.
Termwise inversion of a convergent large-s expansion: if F(s) = sum_(n>=0) c_n s^(-n-1) converges for |s| > R then f(t) = sum c_n t^n/n! is entire of order 1 with exact termwise inversion; evaluate with scaled summation and Pade acceleration for moderate t, cost O(N) with error from the tail of the series; failure when the series has finite radius and F has a branch point at infinity (t^(p) terms present).
Piessens-type Bessel or Chebyshev series inversion: for F analytic at infinity apply series acceleration to c_n t^n/n! (Bessel-function majorants of Piessens) giving good accuracy for t up to about 5/R, then switch to contour methods for larger t; method is exact for rational F with all poles inside |s| < R, and fails for F with essential singularity at infinity.
Chebyshev and spectral collocation inversion: represent f on [0,T] by a Chebyshev interpolant with coefficients determined by solving the linear system F(s_j) = sum a_n phi_n(s_j) at points s_j (Gauss-Laguerre like on the real axis); conditioning grows exponentially, so use complex s_j on a vertical line and least squares, resulting in error 1e-8 at N = 30 for analytic f (unchecked).
Wavelet and sinc-based inversion (Sinc-Laplace): f(t) = sum over sinc nodes of F values with Cauchy-type weights (Stenger's Sinc method with transformed variable t = e^x); error exp(-c sqrt N) for analytic f, works with real s only on mapped nodes at the cost of an N by N Toeplitz solve; used when F is computed by a boundary integral solver.
Rational approximation to the exponential for exponential-integrator-style inversion: replace e^(zt) by its best rational approximation on the negative real axis (CF, order n gives 9.29^(-n)) and invert F(s)=sum residues r_k F(z_k/t)/t, giving a method with n complex evaluations of F and error 1e-14 at n=14 (Trefethen-Weideman-Schmelzer; constants standard, unchecked).

Rational Approximation Of F Then Residues:
AAA rational fit then residue inversion: fit F by r(s) = sum_(j=1)^m w_j f_j/(s - s_j) / sum w_j/(s - s_j) on sample points (AAA, greedy support points, tolerance 1e-13), extract poles p_j and residues r_j by the generalized eigenproblem, then f(t) = sum r_j e^(p_j t); cost O(N m^3) and exponentially accurate when F is analytic outside a compact set, fails if the fit puts poles in the right half plane (spurious Froissart doublets) which must be discarded by residue size.
Vector fitting for Laplace inversion: iterate the pole relocation pole <- eigenvalues of A - b c^T on samples of F along the imaginary axis (Gustavsen-Semlyen), then solve for residues; convergence in 3 to 10 iterations, stability enforced by flipping poles into the left half plane (preserves |F(i w)|), gives f as a sum of decaying exponentials directly; failure for branch cuts needs many poles (30 to 100), the error decreases like exp(-c sqrt p).
Loewner-framework inversion: from F samples at left and right interpolation points build the Loewner matrix and shifted Loewner matrix, take the SVD rank at tolerance, and obtain a realisation (E, A, b, c) with F(s) = c^T (sE - A)^(-1) b, from which f(t) = c^T e^(E^(-1) A t) E^(-1) b is available at every t cheaply; certificates come from the singular-value gap.
Rational Krylov or Lanczos on the realisation: for large systems F(s) = c^T (sI-A)^(-1) b, compute f(t) = c^T e^(At) b by Krylov exponential (Lanczos, m = 30 to 100) with a posteriori error bound; it replaces numerical inversion by direct time-domain evaluation (see exponential integrators in the ODE catalog).
Pade-Laplace inversion: from the Taylor coefficients of F(s) at a point (or of f at 0) form the [m/m] Pade approximant of F, then invert it exactly by residues (Longman method), accurate for t up to about the distance scale of the nearest singularity of F in a conformal sense; failure for branch cuts where Pade approximants have an accumulation of poles on the cut (spurious but accurate in the sense of Stahl).
Prony and matrix-pencil exponential fit of F samples: assume f(t) = sum c_j e^(p_j t) and fit F(s_k) = sum c_j/(s_k - p_j) by the Loewner or Prony approach; works on exact data for p of 5 to 20 exponentials, but with noise level e the number of resolvable exponentials is of order ln(1/e) (rule of thumb, e.g. 3 to 4 at 1e-3) and the poles are ill-conditioned for clustered exponents.
Sum-of-exponentials inverse via Hankel SVD: form the Hankel matrix of samples of f, take the best rank-p approximant (AAK, error sigma_(p+1)) to compress an inverse transform into p exponentials; relevant when f is available from a first numerical inversion on a grid and a compact fast-evaluable representation is wanted.
Rational approximation of branch-cut functions: for F = sqrt(s+1) or log s the optimal rational approximants on the cut have error exp(-c sqrt p) (Newman-type) with poles accumulating exponentially near the branch point, so the exponential sum for f(t) captures only a finite window t in [t_min, t_max] with t_max/t_min below 1e6 for p about 40.
Condition of the residue extraction: residues of closely spaced poles are large and of opposite signs, with growth like (pole spacing)^(-1), so f computed as sum r_j e^(p_j t) loses digits log10(max|r_j|/|f|); remedy is to merge pole clusters or to compute f by the Cauchy integral around the cluster instead.
AAA inverse for data measured with noise: apply AAA with a tolerance equal to the noise level (not smaller) and use the Froissart doublet cleanup (remove poles whose residue relative to their distance to the nearest support point is below 1e-8), since noise-driven doublets would otherwise show up as spurious fast oscillations in f.

Method Choice By Function Class (Precision And Cancellation Laws):
Smooth non-oscillatory f with poles or cuts on the negative real axis: fixed Talbot or Weideman-Trefethen contour with N=16 to 32 gives 10 to 14 digits in double precision, Stehfest with 1.1 N digits of multiprecision is the fallback if only real F values exist (chk numbers above).
Oscillatory f (poles at +-i omega): Euler (Abate-Whitt) with A=18.4 gives 8 digits when omega t below about 40 with 26 evaluations (chk 3e-9 at omega t = 3), Talbot with doubled N, de Hoog with T = 2.5 t_max; Stehfest and Gaver fail (chk: 1e-3 at N=22).
Piecewise smooth f with jumps: Fourier-series methods with Lanczos sigma or Euler give 4 to 6 digits away from jumps and 50 percent of the jump at the jump point (the Gibbs mid-value property), Talbot gives garbage near the jump; locate the jump by the delays in F (e^(-s tau)) and invert pieces separately.
Heavy-tailed f with algebraic decay t^(-q): F has a branch point at the origin of type s^(q-1); Talbot and Weideman handle it well (the branch cut is on the negative axis), accuracy of 12 digits with N=24 for t in [0.1, 1000]; Stehfest also works but with 0.5 N digits.
F with a branch cut along the imaginary axis (oscillatory tails with continuous frequency): the Bromwich line cannot be moved right of the cut so contour deformation to the left is blocked; use Fourier-series methods with acceleration or Weeks with large N, and treat the cut integral explicitly by quadrature (Hankel-like integral along the cut with Gauss-Jacobi).
F with an essential singularity at infinity such as e^(-sqrt s) or exp(-tau s): contour must be placed so that Re(s tau) stays positive on the contour; for t < tau the true f vanishes and numerical methods produce noise of size equal to the aliasing error, so test the t < tau region against zero to validate the contour.
Large-t asymptotics versus numerics: for t above the scale where f is below 1e-12 times its maximum, the numerical methods with fixed relative scaling (N/t) lose all digits in the absolute sense but retain relative accuracy only with Talbot (relative error is uniform in t), whereas Stehfest and Euler degrade; for the tail read the leading branch or pole contribution analytically (Watson inverse).
Small-t behaviour: f(t) at t of order 1e-6 relative to the time scale requires evaluating F at |s| = 1e6 scale where F is asymptotic; use the large-s Watson expansion inverted termwise (t^(p) coefficients) and match to the numerical value at t = 0.1 to validate.
Precision requirement table: Stehfest N digits 1.1 N, Gaver-Wynn-rho about 2 M, Talbot about 0.4 N extra digits, Euler about A/(2 ln 10) extra digits, de Hoog about 2 digits above target, Weeks about 2 digits above target, Papoulis 2 N digits, Post-Widder about n digits; choose a multiprecision working digit count from this table.
Cancellation laws summary: Stehfest sum terms up to 10^(0.9 N) with result of order 1 so loss 0.9 N digits; Euler sum has factor e^(A/2) so loss A/(2 ln 10) digits; Talbot loss 0.4 N digits; Dubner-Abate and de Hoog lose about a digit or two from the e^(a t) factor with a t of order 18 over the window; all losses are exponent growth of weights, hence reduce the contour width when digits are short.
Cost versus accuracy law: reaching 8 digits for smooth f costs about 16 evaluations (Talbot), 26 evaluations (Euler), 20 real evaluations at 22 digits (Stehfest), 30 to 40 (de Hoog, shared over all t), so the cheapest per t for a single t is Talbot, the cheapest per t for many t is de Hoog or Weeks.

Ill-Posedness, Noise And Regularisation:
Ill-posedness law of Laplace inversion from real-line data: the singular values of the Laplace operator on L2(0,inf) decay faster than any power (exponentially for finite intervals, singular value about e^(-c n)) so the inverse is unbounded; data noise of relative size e restricts the resolution to about ln(1/e)/c exponentials or features, a hard limit regardless of algorithm (Bertero-Boccacci).
Tikhonov regularisation of discretised Laplace inversion: discretise f on a log-spaced grid, A_ij = w_j e^(-s_i t_j), solve min ||A f - F||^2 + lambda^2 ||L f||^2 with L the identity or second difference; choose lambda by the discrepancy principle (residual about noise norm) or the L-curve; cost O(n^3) via SVD, error behaves like e^(1/2) at best with source conditions; produces smoothed peaks and cannot recover narrow spikes.
Truncated SVD and generalised cross-validation: truncate singular values below sigma_k < e sigma_1, typically leaving 4 to 8 retained modes for 1e-3 noise; the minimal-norm solution is stable and the GCV function V(k) = ||r_k||^2/(n-k)^2 picks k without knowing the noise level; fails for non-Gaussian outliers (use robust loss).
Non-negative least squares and CONTIN: for f(t) = integral e^(-t u) rho(u) du with rho >= 0 (relaxation or decay spectra), use NNLS (Lawson-Hanson) with a smoothness penalty (Provencher CONTIN with Tikhonov L2 penalty and F-test selection of lambda), producing sparse spiky solutions in the absence of the penalty and smooth ones with it; cost O(n^3), no tuning of the number of exponentials.
Maximum entropy regularisation: maximise -sum rho_j ln(rho_j/m_j) subject to chi-square constraint, giving positive spectra and avoiding negative lobes; solve by Newton on the dual (n variables), converges in 20 to 50 iterations; known bias towards the prior m and failure to resolve peaks closer than a factor of about 3 in the decay rate.
Sparse exponential recovery by Prony and L1: when f is a sum of few exponentials, fit by variable projection (Golub-Pereyra eliminate linear coefficients, optimise p by Levenberg-Marquardt starting from Prony or matrix-pencil estimates) or by L1 minimisation on a dictionary of exponentials (basis pursuit); the number of terms is set by the BIC or the residual; the fit is unique only when the decay rates are separated by about 1.5 times the resolution limit.
Bayesian inversion of noisy Laplace data: posterior over spectra with Gaussian prior (Gaussian process on log t) and Gaussian noise gives the Tikhonov solution as the mean and a posterior covariance (A^T A/s^2 + L^T L/tau^2)^(-1); posterior width quantifies resolution at each t, and hierarchical estimation of tau by marginal likelihood or MCMC; cost O(n^3).
Regularisation parameter by the discrepancy principle: accept the largest lambda with ||A f_lambda - F|| <= delta (known noise norm delta times 1.1); convergence rate O(delta^(2/3)) at best for Tikhonov under source conditions; if delta is not known use GCV or the L-curve corner, both of which can fail in the small-noise limit.
Data-only inversion using Laplace-domain truncation: when F is available only on a finite interval of s in [s_min, s_max], the spectrum can be recovered only on t in [1/s_max, 1/s_min]; extrapolating outside is not determined by the data; report the determined window and weight the prior outside.
Laplace inversion by deconvolution in log variables: put s = e^x, t = e^(-y), the Laplace integral becomes a convolution in log variables so the inverse is a deconvolution, solved by FFT with Wiener filter (Wiener gain |H|^2/(|H|^2 + noise-to-signal)), with exponentially decaying |H| at high frequencies causing the resolution limit; cost O(n log n).
Gaussian-process and neural-network regularised inversion: parametrise f by a GP or small network with positivity and smoothness; regularise via the loss on Laplace-domain residuals; benefits are smoothness priors and uncertainty, risks are over-smoothing and hallucinated features, so always validate on synthetic data with the same noise model and the same sampling.
Resolution test by synthetic spectra: check the algorithm on two exponentials with decay-rate ratio 1.5, 2, 3 and noise 1e-3, 1e-4 and report which ratios are resolved; typical outcome at 1e-3 noise is ratio of about 3, at 1e-5 about 1.5, a calibration table that tells whether a data set supports the requested model.

Time-Domain Computation: ODE Solves And Convolution Quadrature:
Direct time-domain computation as an alternative to inversion: if F(s) is a rational (transfer-function) or a generator-resolvent expression, solve the equivalent ODE with an adaptive stiff solver (Radau or BDF with dense output) instead of inverting, accuracy set by the ODE tolerance (1e-10 feasible); numerical inversion is preferred only when F has branch cuts or irrational parts with no finite state-space.
Lubich convolution quadrature (CQ): y_n = sum_(k=0)^n omega_(n-k) g_k with weights omega_j = (1/(2 pi i)) integral of F(delta(zeta)/h) zeta^(-j-1) dzeta, computed by FFT on circle |zeta| = lambda with lambda^(2N) = machine epsilon; delta(zeta) is the generating function of a stable multistep method (BDF1: 1 - zeta, BDF2: (1-zeta) + (1-zeta)^2/2); order p of the method if g is smooth and vanishes at 0, needs only F in the right half plane.
CQ measured behaviour: for F=1/(s+1) and unit step input, BDF1 error halves with N doubling (4.6e-3, 2.3e-3, 1.2e-3 at N=16, 32, 64), BDF2 shows ratio about 2.3 per doubling (3.7e-3, 1.5e-3, 6.5e-4) because the input does not vanish at t=0 (order reduction, cause not isolated numerically; full order 2 needs compatibility of g at t=0) (chk).
Fast and oblivious CQ: the history convolution costs O(N^2) naively; Hairer-Lubich-Schlichtenmaier fast CQ evaluates F at O(log N) shifted points with memory O(log N) and total cost O(N log N) for N steps by splitting the history into dyadic blocks and approximating each by a contour quadrature of the Laplace symbol; the contour parameters are the hyperbolic Talbot parameters of the block.
Runge-Kutta convolution quadrature: use the stability function matrix of an A-stable stiffly accurate Runge-Kutta method (Radau IIA) in place of delta(zeta), giving order up to 2m-1 at m stages with stage order m, which keeps the order for non-smooth data much better than BDF; weights computed by FFT of matrix-valued F((Delta(zeta)/h)) of size m by m (Lubich-Ostermann).
Stability and failure of CQ: it is unconditionally stable if F is analytic and polynomially bounded in the right half plane and the method is A-stable; fails for F analytic only in a sector (hyperbolic type, wave equation) with BDF of order above 2 since BDF3+ is not A-stable, so use Radau IIA there.
Precision of CQ weights: the Cauchy FFT at radius lambda amplifies rounding by lambda^(-j) with lambda = eps^(1/(2N)), thus weights at j up to N have rounding error eps^(1/2) = 1e-8 for double precision, so CQ achieves only 8 digits unless the weights are computed in higher precision or a lambda closer to 1 is used with a larger N-block.
Fractional integration and anomalous diffusion by CQ: Riemann-Liouville integral of order alpha has F(s)=s^(-alpha) and CQ weights from BDF generating function (1-zeta)^(-alpha) via the binomial recurrence omega_j = omega_(j-1) (j - 1 + alpha)/j, giving order 1 or via BDF2 order 2; direct and CQ results coincide to rounding.
Boundary integral equations in the time domain through CQ: scattering and heat problems with Laplace-domain boundary operators K(s) lead to a time-stepping with matrices K(delta(zeta_l)/h) at N complex frequencies, each a Helmholtz-type boundary solve; cost N independent solves for a block of N steps, embarrassingly parallel; error O(h^p) for smooth incident data.
Time-domain methods by interpolation of the Laplace-domain solution: compute the PDE solution u(x,s) at M shifted frequencies (parallel) and combine with Talbot weights to obtain u(x,t) at all x; accuracy is that of the contour rule (12 digits at M=24 for diffusion), each frequency is an independent elliptic solve, the standard approach for parabolic problems without time-stepping errors.
Exponential integrators as inverse transform for linear problems: u(t) = e^(tL) u0 is the inverse transform of (sI-L)^(-1)u0, computed by Krylov (Lanczos/Arnoldi) with m=30 to 100 or by Talbot with 16 to 24 shifted solves; the Talbot variant is easily parallel while Krylov needs 1 matrix action per step (see exponential integrators in the ODE catalog).

Region Of Convergence And Singularity-Location Diagnostics:
Bromwich line placement: c must exceed the abscissa sigma_c of F with margin; for contour methods place the contour so that all singularities of F lie to the left of the contour; a rule c = sigma_c + 1/t_max keeps the Fourier-series factor e^(c t) below e at t_max and balances aliasing and amplification.
Pade-based singularity locator: from Taylor coefficients of F at a real point s0 > sigma_c compute the [m/m] Pade approximant; its poles with the smallest |s - s0| approximate the nearest singularities (poles exactly, branch points as accumulation of poles on a cut); use to place the Bromwich line and estimate the sector angle required by Talbot-type contours.
Argument principle count of singularities: the winding number of F(s) along a closed curve gives zeros minus poles inside; evaluating F at 200 points on a contour in the half plane detects unsuspected poles; contour methods that cross unseen poles produce errors of the size of the residue times e^(pt).
Test for singularity on the line by cycle behaviour of Fourier coefficients: if F has a pole on the Bromwich line then the Fourier series terms F(a + i k pi/T) tend to a nonzero oscillation without decay; the de Hoog quotient-difference table breakdown and the Euler series nonconvergence both signal it, fix is to increase a above the pole.
Sector angle test for Talbot-type methods: sample F on rays arg s = pi - d for d from 0.1 to pi/2 and test boundedness by sup norms; the largest d with F analytic and polynomially bounded defines the usable opening angle of the contour; contour parameters (mu, alpha) are then set from d and N.
Branch point location by monodromy: evaluate F along a small circle around a candidate point and compare F values after one loop; a jump identifies a branch point and its order (square root: sign change after one loop); this is the sole numerical test that distinguishes pole from branch point when Pade is inconclusive.
Singularity at the origin and algebraic terms: F ~ s^(-beta) at s -> 0 gives f ~ t^(beta-1)/Gamma(beta) for large t (Tauberian); inversion methods with contour scale N/t handle this automatically, but Stehfest with a fixed scale needs F at very small s, so the method degrades for beta < 1 (relative accuracy below 4 digits at t > 1e3).
Detecting growth faster than exponential: if F(s) is analytic for all s but |F| grows along the real axis as s -> -infinity at a rate beyond e^(tau |s|), f has support delay tau (F = e^(-s tau) G); numeric methods with N/t scaling at t < tau produce noise of order 1e-N rather than zero, a useful self-test that the contour is valid.

Asymptotic Inversion And Saddle-Point Methods:
Watson inverse for small t: if F(s) ~ sum_n a_n s^(-n-beta) as s -> infinity then f(t) ~ sum_n a_n t^(n+beta-1)/Gamma(n+beta) as t -> 0+ (termwise inversion, convergent when the F series converges at infinity, otherwise asymptotic with first-omitted-term error); at t=0.01 two to four terms give 1e-8 for typical diffusion symbols, validating the numerical inversion in that window.
Large-t pole and branch asymptotics: the rightmost singularity of F determines f(t) for large t; a simple pole at p gives r e^(pt), a branch point of type (s-p)^(-beta) gives e^(pt) t^(beta-1)/Gamma(beta); combine the leading terms with the numerical inversion by matching at a moderate t where both are accurate; error equals the next singularity relative contribution e^((p2-p)t).
Saddle-point (steepest descent) inversion for large t: deform the Bromwich line through the saddle s0 solving d/ds [s t + ln F(s)] = 0 with leading term f(t) ~ e^(s0 t) F(s0)/sqrt(2 pi phi''(s0)) where phi''(s0) = d^2/ds^2 (s t + ln F); relative error O(1/t), accurate for smooth positive f such as densities; fails near caustics where two saddles coalesce, where an Airy-type uniform expansion applies.
Daniels saddlepoint density approximation: for a probability transform F(s) = E e^(-sX) the density is f(x) ~ e^(K(s0) + s0 x)/sqrt(2 pi K''(s0)) with K = ln F and K'(s0) = -x; relative error O(1/n) for sums of n variables, with renormalisation making it exact for gamma and normal families; failure for lattice or multimodal densities (error 10 to 30 percent).
Lugannani-Rice tail formula: P(X > x) ~ 1 - Phi(w) + phi(w)(1/u - 1/w) with w = sign(s0) sqrt(2(s0 x - K(s0))) and u = s0 sqrt(K''(s0)), uniformly accurate in the tail with relative error O(1/n) and no inversion integral; singular at s0 = 0 (mean of X) where the formula is replaced by a cancellation-free limit expression.
Tauberian inversion theorem for monotone f: Karamata gives f(t) ~ t^(beta-1) L(t)/Gamma(beta) if F ~ s^(-beta) L(1/s) and f is eventually monotone; the Tauberian condition cannot be dropped (counterexample: a non-monotone f with fluctuating factor 1 + sin t can have the same Abelian behaviour of F without f having a limit); use as a plausibility check for the large-t tail of numerical inversions.
Hankel contour for inversion of branch-cut transforms: f(t) = (1/(2 pi i)) integral over a contour wrapping the negative real axis, which for F = s^(-nu) gives t^(nu-1)/Gamma(nu) exactly and for F(s) = G(sqrt s) reduces to a real integral of Im F along the cut: f(t) = (1/pi) integral_0^inf e^(-u t) Im F(u e^(-i pi)) du, evaluated by Gauss-Laguerre (smooth) or double exponential, with no oscillation at all.
Cut-integral inversion for sums of poles and cut: when F has finitely many poles and a negative-axis cut, f = sum of pole residues + the real cut integral; this splitting gives the best efficiency (cut integral monotone and positive) and complete control of the long-time term; the cost is the pole location needed first (use Pade or argument principle).
Inversion of F containing e^(-sqrt s x) (diffusion Green function): f(t) = x/(2 sqrt(pi t^3)) e^(-x^2/(4t)) for F = e^(-x sqrt s) exactly (table), while for F = e^(-x sqrt s) G(s) with G rational the answer is a convolution evaluated by the Hankel real integral with Gauss-Laguerre; avoids any contour oscillation, accurate to 1e-12 with n=40 (unchecked count).
Bessel-type transfer functions in cylindrical geometry: inversion by residues at the real negative zeros of J_0 (infinite series) converges fast for t above 0.1 L^2/D but poorly for small t; for small t apply Watson inverse or Talbot with N=24, switching at a crossover t_c chosen where both agree to 1e-10 (the dual-series strategy).
Heaviside expansion and its numerical use: for F = P(s)/Q(s) with simple roots f = sum P(a_k)/Q'(a_k) e^(a_k t); for polynomial of high degree (above 15) roots are ill-conditioned so compute roots through companion eigenvalues with balancing and refine by Newton in higher precision; an alternative is the Talbot contour that never needs roots.

Multidimensional And Special-Structure Inversion:
Multidimensional Laplace inversion by nested Fourier series: f(t_1 through t_d) = repeated Euler or Durbin sums over the grid (a + i k_j pi/T_j) with the aliasing error e^(-2 a_j T_j) per axis (Choudhury-Lucantoni-Whitt); cost M^d evaluations (M about 30), so practical for d up to 3 or 4; precision loss e^(A/2) per axis multiplies, which restricts d by double precision.
Multidimensional Talbot-type contour rule: apply the one-dimensional deformed contour in each variable with sizes N_j scaled by the time t_j; the cost N^d is reduced by sparse (Smolyak) combination to about N (log N)^(d-1) for functions of bounded mixed smoothness; failure when mixed singularities (poles in s1+s2) lie near the contour, requiring skewed contours.
Inversion of F(s1, s2) with a product structure: if F = sum_k A_k(s1) B_k(s2) (separable low rank, found by SVD of samples), invert each factor with 1D methods, f = sum_k a_k(t1) b_k(t2) with cost 2 r N instead of N^2; works when the rank r (set by the singular value decay) is below 10.
Inversion for fractional PDEs with Mittag-Leffler: u(x,t) = sum_k phi_k(x) E_(alpha,1)(-lam_k t^alpha) with E evaluated by the contour inversion of s^(alpha-1)/(s^alpha + lam), using the Talbot-type contour around the negative axis with N=64 (Garrappa); for large |z| the asymptotic series of E replaces the contour to avoid cancellation (switch at |z| about 1e2, unchecked).
Inversion with a periodic or lattice structure: for F(s) = G(s)/(1 - e^(-sT)) the inverse is a periodic extension of the inverse of G on one period; invert G only on [0,T] and extend (exact), removing the poles on the imaginary axis that damage Talbot and Euler accuracy.
Systems with commensurate delays: F(s) = sum_k G_k(s) e^(-k s tau) gives f(t) = sum_k g_k(t - k tau) u(t - k tau) a finite sum at each t, each term inverted separately; contour methods on the full F lose accuracy as t/tau grows because of oscillation of e^(-s tau) on the contour, so use this exact splitting whenever the delay structure is explicit.
Inversion of Laplace-Stieltjes transforms: for F(s) = integral e^(-sx) dG(x) of a distribution function the inversion recovers G by F(s)/s; with lattice supports, use the probability generating function route and FFT (Abate-Whitt probability-density methods) with the aliasing error e^(-A) and the preservation of non-negativity when weights are applied.
Inversion of the transform of a function of a matrix: f(t) = e^(tA) b by Talbot with shifted sparse solves (z_k I - A)^(-1) b; the cost is N sparse solves independent and parallel, and the accuracy is that of the scalar Talbot rule on the spectrum of A, requiring the spectrum to lie in the sector inside the contour (non-normal A: pseudospectra, not spectra, define the sector, see Region of Convergence chapter).
Inversion of the transform of a nonlinear functional (Laplace on Volterra series): apply the multivariate inverse in the variables and then set all t_j equal to t (association of variables), implementable by successive one-dimensional inversions with polynomial factor splitting; cost grows exponentially in the order, so truncate at order 3.
Inversion to retrieve a density from moment data: given integer moments (a Hamburger or Stieltjes problem) use Gauss quadrature from the Jacobi matrix (Golub-Welsch) for a discrete measure approximation, with ill-conditioning exp(n) in moments, so use orthogonal polynomial moments (modified moments) with condition about linear instead.

Heavy-Tail And Probability Inversion:
Density from the characteristic function by Laplace-Fourier duality: the density f(x) = (1/pi) integral_0^inf Re(e^(-i u x) phi(u)) du is a cosine transform; the Laplace inversion methods apply with s = -i u after analytic continuation and the same acceleration (Euler or Talbot), cost 30 to 60 evaluations per x; a failure is branch cuts in the continuation that cross the contour (stable laws).
Heavy-tailed distributions via Talbot on Laplace-Stieltjes: for Pareto or lognormal tails F has a branch point at the origin or an essential singularity, the contour must keep Re s > 0 away from the origin; at x of order 1e6 times scale, Euler-type methods lose all digits while Talbot-type keep 10 digits with N=32 (qualitative, unchecked), because the contour scale is proportional to 1/x.
Renewal function and busy period inversion: the renewal density has Laplace transform A/(1-A) with A the interarrival transform; invert by Euler with A=18.4 and 30 terms to get 8 digits (Abate-Whitt), and test results through the elementary renewal theorem m(t)/t -> 1/mu for large t.
Waiting-time distribution in M/G/1 and G/G/1 queues: invert the Pollaczek-Khinchine transform s(1-rho)/(s - lambda(1 - B(s))) by Euler or Talbot; poles near the origin (heavy traffic rho near 1) produce an exponential tail with decay rate close to zero, so inversion needs a small contour real part; cost scaling grows like 1/(1-rho) (diagnostic: slow decay).
First passage time and Levy process densities: for first passage of Brownian motion with drift F(s) = exp(x(mu - sqrt(mu^2 + 2 s))), the branch point at s = -mu^2/2 is inside the Talbot sector; measured behaviour N=24 reaches 1e-12 (unchecked) while Stehfest at N=18 reaches 1e-6 due to the algebraic tail t^(-3/2).
Cumulative probability by integrating the transform: the distribution function has transform F(s)/s, avoiding the cancellation of integrating the density numerically; the singularity at s = 0 of F(s)/s is a pole that moves the Bromwich line to c > 0, so f is obtained directly in monotone form.
Positivity preserving inversion: Fejer smoothing, Laguerre expansion with positive weights, or Bernstein-polynomial (Post-Widder in the discrete form) inversion keep f >= 0; costs one order of accuracy (1/N at best) relative to Euler but avoids negative probabilities that break downstream algorithms.
Gaver-Stehfest for completely monotone f: when f is a mixture of exponentials (relaxation spectra) f is completely monotone and the Gaver sequence is monotone converging, so successive extrapolation errors have sign and 2 to 3 terms of the rho algorithm give 1e-8; the method is best suited to this class and fails for non-monotone f.
Inversion in actuarial ruin and Lundberg series: ruin probability has transform with a pole at the Lundberg coefficient R giving psi(u) ~ C e^(-R u); compute C from the residue and invert the remainder numerically by Euler, with error smaller than the residue ratio; ensures the long-time exponent is correct to full precision, not merely approximated.
Mixed pole-and-cut inversion for the Black-Scholes-Merton type transforms (Laplace in log strike): the branch points are real and the contour is a vertical line between the strip edges; Fourier-Euler methods give 8 digits with 40 evaluations, but the evaluation points must lie in the strip of analyticity, which is the ROC of the pricing transform (checked by requiring finite exponential moments).

Error Estimation, Certification And Standard-Routine Failure Cases:
Two-method comparison protocol: compute f_1(t) by Talbot at N and f_2(t) by Euler at A=18.4; report |f_1 - f_2| as the error estimate only if both are expected to have error below it; if not, the discrepancy is a valid warning rather than a bound; accept when both methods and N, N+8 variants agree within the tolerance on 5 values of t spread in a log grid.
Parameter-variation error estimate within one method: change the free parameter (Talbot N to N+4, Euler A to A+2, de Hoog M to M+10, Weeks b to b/2 and sigma upward) and use the maximum change as an error estimate, a robust diagnostic because discretisation errors of different parameter choices are independent in sign.
Aliasing error bound for Fourier-series inversion: |f_approx(t) - f(t)| <= sum_(k>=1) e^(-2 a T k)|f(2 k T + t)| (aliasing), which for bounded f is at most M e^(-2 a T)/(1 - e^(-2 a T)); this is the quantitative reason why A = 2 a T = 18.4 gives 8 digits and why the Bromwich line has to be pushed to the right of the abscissa.
Cauchy trapezoid error bound: for f(t) = (1/(2 pi i)) integral over a closed analytic contour parametrised by theta, the trapezoid error with N nodes is bounded by C rho^(-N) where rho is the width of the analyticity strip in the parameter theta; computing rho from the nearest singularity gives a-priori N for the target tolerance, after which a posteriori checks remain necessary.
Backward error for numerical inversion: the output f_N(t) is the exact inversion of a perturbed F with relative perturbation e^(-cN) on the contour, so it is accurate wherever the inverse map has moderate condition at t (condition number about e^(sigma_c t) for Bromwich methods), failing at large t unless relative accuracy methods (Talbot with N/t scaling) are used.
Interval and ball arithmetic inversion: evaluate F(z_k) as complex balls (Arb-like) and sum the contour rule with certified truncation bound of the form sup|e^(zt) F| times the bound for the geometric factor; yields rigorous enclosures at cost about 10 times the double-precision rule; the sole way to certify digits for derived data and conformal map constants.
Mixed precision strategy: evaluate F at double precision for the first-stage contour (N=24) and in higher precision only when the two-parameter comparison fails; saves 80 percent of cost in the typical case where F is cheap and cancellations are mild, and ensures consistent reporting of lost digits log10(max|weights|/|f|).
Failure case list for standard routines: (a) Stehfest on oscillatory f, (b) Euler with poles on the Bromwich line, (c) Talbot with poles of large imaginary part relative to N/t, (d) de Hoog when T is too small (wrap-around), (e) Weeks when F has singularities on the circle |w|=1, (f) Dubner-Abate with F decaying like 1/s (1/N truncation), (g) CQ with BDF3 or higher on hyperbolic problems; each has a diagnostic given in its entry.
Precision escalation recipe: repeat the inversion with working precision doubled (16, 32, 64 digits) and the same algorithm parameters; the number of unchanged digits equals the usable accuracy, if less than the target then the algorithm parameters need to grow (N or M increased by 50 percent) and the precision accordingly (Stehfest N+10 means 11 extra digits).
Comparison table for one time t=1 with F=1/(s+1) in double precision (chk): fixed Talbot M=24 about 1e-14 to 1e-13, optimized Talbot N=24 about 1e-14, Euler (15+11 terms, A=18.4) about 3e-9, Stehfest N=18 with 30 digits about 5e-9, Stehfest N=26 with 30 digits about 7e-14, Durbin Fourier series N=400 about 1e-3 (a=1): the Fourier series without acceleration is the worst.
Sensitivity of the inversion to noise in F: the inversion of F + e G with G bounded by 1 on the contour gives error up to e times the sum of absolute weights, equal to about e^(0.4 N) for Talbot (hence double precision rounding eps=1e-16 limits N to about 35), e^(A/2) for Euler, and 10^(0.9 N) for Stehfest, the quantity that tells which inversion can be applied to measured F.
Reporting convention for numerical inversion: return f, the method with parameters, the two-method difference, the digits lost to cancellation and the distance of the contour from the nearest singularity estimate; a bare value without these is not accepted as an inverse transform in this catalog.
Links to sibling catalogs: the forward fallbacks (abscissa estimation, quadrature of the Laplace integral, rational surrogates) are in FB_laplace in the laplace catalog, the FFT-based and Fourier-series machinery in FB_fft and FB_dft, the Fourier-side inversion fallbacks in FB_inv-fourier, the residue extraction in the FALLBACK part of the residues catalog, and the sampled-data Laplace counterparts in the discrete-laplace catalog.

Hybrid, Adaptive And Parameter-Free Inversion Strategies:
Adaptive Talbot with automatic N: start with N=16, compute N and 1.5 N, double until the relative difference falls below tol or the lost-digit estimate log10(max|weights|/|f|) exceeds the working precision minus the target digits; return the failure flag rather than a value in the latter case, a cheap fully automatic scheme used in multiprecision libraries.
Window splitting in t: split the t range into decade windows [10^j, 10^(j+1)], choose the contour scale (N/t) per window, reuse F samples inside a window only, and total cost per window N evaluations; with 6 decades and N=24, cost is 144 complex evaluations for all t, while a single contour for the whole range would need N above 60 and lose digits.
Method switching rule by omega t: estimate omega as the largest imaginary part of the poles found by the Pade locator; if omega t < 1 use Stehfest or Gaver (if only real F), if 1 <= omega t < 50 use Euler or Talbot with N=24 + 0.5 omega t, if omega t >= 50 use the exact pole contribution plus Euler of the remainder; thresholds are rules of thumb consistent with checked cases above (unchecked beyond them).
Combined pole subtraction and numerical inversion: subtract the rapidly oscillating or slowly decaying pole terms r_k e^(p_k t) exactly (F_rest = F - sum r_k/(s - p_k)) and invert the smoother remainder numerically; improves Talbot accuracy by removing poles close to the contour, error then controlled by the distance of the next singularity.
Richardson extrapolation across contour scales: results from N and N+4 differ by a geometric factor; the Aitken delta-squared of three consecutive N values accelerates the contour rule when the error is geometric with a single dominating singularity, typical gain 2 to 3 digits for 1/3 additional cost, spoiled if two singularities of equal distance interfere.
Conformal-map based universal contour for unknown singularity class: use a Talbot-like contour parameter family and perform a small grid search of (mu, alpha) on 10 trial values minimising the difference between N and N+4 outputs at three sample t values; the Weideman-Trefethen parameter selection by optimisation and the two-radius test are both special cases of this scheme.
Exponential sum splitting at long times: compute f(t) for t < t0 by contour methods, and for t > t0 by the fitted sum of exponentials or the pole-and-cut asymptotics from the Pade locator; matching error at t0 is the discrepancy of the two representations, which must be below tol, otherwise move t0 or raise the number of retained poles.
Fourier-series inversion with automatic acceleration choice: compute the Fourier coefficients F(a + i k pi/T) for k up to 2M, then apply both Euler, epsilon and quotient-difference accelerations and select the answer with the smallest self-difference over the last three iterates; choice is automatic and cheap since the F samples are shared (cost 2M+1 evaluations).
Dynamic range check: the ratio |f| max over |f(t)| at the evaluation point sets the relative accuracy lost for absolute-accuracy methods (Euler, de Hoog, Dubner-Abate have uniform absolute error about e^(-A) times max over the window), so for decaying f at late time the relative accuracy is poor unless the window is moved; Talbot with scale N/t has uniform relative error.
Cost accounting for F that is itself expensive (PDE solve per s): the number of F evaluations matters more than anything: Talbot 16 to 24, Euler 26 to 40, de Hoog 41 to 81 (shared by all t), Stehfest 10 to 30 real values, Weeks 32 to 128 shared; for expensive F with one t pick Talbot, with many t pick de Hoog or Weeks, with real-only F pick Stehfest or Gaver-Wynn-rho.
Parallel strategy: the evaluations of F at contour points are independent and embarrassingly parallel (N tasks); with conjugate symmetry only half of the points are evaluated (N/2), and Euler or Talbot complex pairs reduce cost by half again for real f and real-symmetric F; the sum has deterministic order requirements for reproducibility (sum in fixed order).
Symmetry and reality checks: for real-valued f the contour sum has imaginary part of order rounding, so a large imaginary residue (above 1e-8 times |f|) signals a wrong branch of F (principal branch must be conjugate-symmetric, F(conj s) = conj F(s)); the diagnostic costs nothing and catches the commonest implementation error.
Initial and final value checks of an inversion result: compare f(t_min) with lim s F(s) as s -> infinity (Abelian initial value, if the limit exists) and f(t_max) with lim s F(s) as s -> 0 (final value if poles are in the left half plane); mismatch beyond tol means F was mis-implemented or the contour missed a singularity.
Tail normalisation check for probability densities: integral_0^inf f = F(0) = 1 and mean = -F'(0); check these to the tolerance by quadrature over the window of the inversion, which is a direct test of the aliasing and truncation of the whole procedure.
Inverse Laplace of F with parametric dependence (derivative with respect to a parameter): differentiate under the contour sum (derivative of F w.r.t. parameter at every node by complex step or jet) rather than finite differences of f; cost one extra F evaluation per parameter per node, accuracy equals the rule's, which gives sensitivities of f at the same relative accuracy.
Inverse Laplace inside optimisation loops: precompute the contour nodes z_k/t and weights for the fixed grid of t values, so each evaluation of f costs N evaluations of F plus a dot product; for repeated F with changing parameters, vectorise over nodes and over t, and reuse complex powers; typical throughput exceeds 1e6 inversions per second for rational F.
Software-independent reference implementation sizes: a fixed Talbot is 15 lines, Euler (Abate-Whitt) 20 lines, Stehfest 30 lines with precomputed V_k in rational arithmetic, de Hoog 70 lines, Weeks 60 lines with FFT; the checks in this part use direct implementations of the first three, reproducing the published digit counts.
Stehfest coefficients in exact rational arithmetic: V_k are integers (after the factor of 1/(N/2)!) so compute them with exact integers (Python big integers) to avoid cancellation, then perform the sum with a decimal or rational type at 1.1 N digits; this is what the digit-law measurements above did.
Gaver-Stehfest coefficient size: max |V_k| grows roughly like 10^(0.4 N) to 10^(0.9 N) (growth exponent not measured separately here), and the measured need of about N digits of working precision at N=18 and 1.1 N at N=26 is the indirect evidence of that cancellation (chk through the precision threshold).
Numerical differentiation of results: derivatives f'(t) are better inverted from sF(s) - f(0) (derivative property) than by differencing the numerical f, since the differenced result amplifies errors by 1/h; for the derivative of a Talbot rule, differentiating the contour sum with respect to t analytically (factor z) gives the same accuracy as f itself.
Termination criteria for series-based inversions: stop the Weeks or Laguerre series when three consecutive terms are below tol times the running sum and the coefficient sequence is monotone; if the coefficients have not begun to decay after N=128, the singularities are on the unit circle and parameters (sigma, b) must be changed rather than N increased.
Interplay with the discrete catalogs: sampled-data inversion (z-transform recovery of samples f(kT) by the Cauchy integral on a circle, FFT of F(z)) is the discrete-laplace counterpart: the same trapezoid-on-a-circle principle with error ratio r^N and rounding amplification r^(-N) (choose r = eps^(1/(2N))), see the discrete-laplace catalog for the z-domain chapters.
Special-function closed forms that avoid inversion: when F is a Meijer G or hypergeometric symbol, the inverse is the Meijer G with parameters shifted (reverse of the forward rule); evaluate by Mellin-Barnes with contour parallel to the imaginary axis and exponentially decaying integrand (cost 40 to 80 nodes), often faster and more accurate than a generic Bromwich method.
Validation suite for inversion routines: use the pairs 1/(s+1) -> e^(-t), 1/(s^2+1) -> sin t, 1/sqrt(s+1) -> e^(-t)/sqrt(pi t), e^(-sqrt s)/s -> erfc(1/(2 sqrt t)), 1/(s sqrt s) -> 2 sqrt(t/pi), and e^(-s)/s -> u(t-1); the last two catch algebraic tail and jump failures, and a method failing any must say which in its reported limits.
