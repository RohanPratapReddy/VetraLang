Conventions: Unilateral L{f(t)}(s) = F(s) = integral(0-..inf) f(t)*e**(-s*t) dt (ROC: Re(s) > sigma_0); Bilateral B{f(t)}(s) = integral(-inf..inf) f(t)*e**(-s*t) dt (ROC: sigma_1 < Re(s) < sigma_2). Superset of Fourier: B{f(t)}(i*w) = F{f(t)}(w) when 0 is in the ROC.

Linearity: L{a*f(t) + b*g(t)}(s) -> a*F(s) + b*G(s), ROC >= ROC(f) intersect ROC(g)
Fourier Specialization (Bilateral): B{f(t)}(s = i*w) -> F{f(t)}(w) (when i*w axis lies in ROC)
Time Shifting (Causal, a >= 0): L{f(t - a) * H(t - a)}(s) -> e**(-a*s) * F(s)
Frequency Shifting (s-Shift): L{e**(a*t) * f(t)}(s) -> F(s - a), ROC: Re(s) > sigma_0 + Re(a)
Time Scaling (a > 0): L{f(a*t)}(s) -> (1 / a) * F(s / a), ROC: Re(s) > a * sigma_0
First Derivative: L{f'(t)}(s) -> s * F(s) - f(0-)
Second Derivative: L{f''(t)}(s) -> s**2 * F(s) - s * f(0-) - f'(0-)
nth Derivative: L{f^(n)(t)}(s) -> s**n * F(s) - sum_(k=0..n-1) s**(n-1-k) * f^(k)(0-)
s-Domain Differentiation (t multiplication): L{t * f(t)}(s) -> -F'(s)
nth s-Domain Differentiation: L{t**n * f(t)}(s) -> (-1)**n * F^(n)(s)
Time Integration: L{integral(0-..t) f(tau) dtau}(s) -> F(s) / s
s-Domain Integration (t division): L{f(t) / t}(s) -> integral(s..inf) F(u) du
Time Convolution: L{(f * g)(t)}(s) -> F(s) * G(s)
s-Domain Convolution (Time Product): L{f(t) * g(t)}(s) -> (1/(2*pi*i)) * integral(c-i*inf..c+i*inf) F(u)*G(s - u) du
Periodic Function (period T > 0): L{f(t)}(s) -> (1 / (1 - e**(-s*T))) * integral(0..T) f(t)*e**(-s*t) dt
Initial Value Theorem: lim_(t->0+) f(t) -> lim_(s->inf) s * F(s)
Final Value Theorem: lim_(t->inf) f(t) -> lim_(s->0) s * F(s) (poles of s*F(s) in open LHP)
Exponential Order Existence: |f(t)| <= M*e**(sigma_0*t) for t >= 0 -> L{f}(s) converges absolutely for Re(s) > sigma_0


Laplace Transforms Table:

| expression | laplace transform F(s) and ROC |
|------------|--------------------------------|
| **Constants, impulses, steps, and powers** | |
| delta(t) | 1, all s in C |
| delta(t - a) (a >= 0) | e**(-a*s), all s in C |
| delta^(n)(t) | s**n, all s in C |
| 1 = H(t) (unit step) | 1 / s, Re(s) > 0 |
| H(t - a) (a >= 0) | e**(-a*s) / s, Re(s) > 0 |
| t (unit ramp) | 1 / s**2, Re(s) > 0 |
| t**n (n >= 0 integer) | n! / s**(n+1), Re(s) > 0 |
| t**p (p > -1 real) | Gamma(p + 1) / s**(p+1), Re(s) > 0 |
| 1 / sqrt(t) | sqrt(pi / s), Re(s) > 0 |
| sqrt(t) | sqrt(pi) / (2 * s**(3/2)), Re(s) > 0 |
| rect((t - T/2) / T) (pulse on [0, T]) | (1 - e**(-s*T)) / s, all s |
| Square wave (period T, +-1) | (1 / s) * tanh(s*T / 4), Re(s) > 0 |
| Sawtooth wave (period T, t/T mod 1) | 1/(T*s**2) - e**(-s*T)/(s*(1 - e**(-s*T))), Re(s) > 0 |
| **Exponentials** | |
| e**(a*t) | 1 / (s - a), Re(s) > Re(a) |
| e**(-a*t) | 1 / (s + a), Re(s) > -Re(a) |
| t * e**(a*t) | 1 / (s - a)**2, Re(s) > Re(a) |
| t**n * e**(a*t) | n! / (s - a)**(n+1), Re(s) > Re(a) |
| t**p * e**(-a*t) (p > -1) | Gamma(p + 1) / (s + a)**(p+1), Re(s) > -Re(a) |
| e**(-a*t**2) (causal, a > 0) | (1/2)*sqrt(pi/a)*e**(s**2/(4*a))*erfc(s/(2*sqrt(a))), all s |
| e**(-a*t**2) (bilateral, a > 0) | sqrt(pi/a) * e**(s**2 / (4*a)), all s |
| e**(-a*\|t\|) (bilateral, a > 0) | 2*a / (a**2 - s**2), -a < Re(s) < a |
| (e**(a*t) - e**(b*t)) / (a - b) | 1 / ((s - a)*(s - b)), Re(s) > max(Re(a), Re(b)) |
| **Logarithms** | |
| ln(t) | -(ln(s) + gamma_E) / s, Re(s) > 0 |
| ln(t)**2 | ((ln(s) + gamma_E)**2 + pi**2/6) / s, Re(s) > 0 |
| t**n * ln(t) | (n! / s**(n+1)) * (H_n - gamma_E - ln(s)), Re(s) > 0 |
| ln(1 + t/a) (a > 0) | e**(a*s) * E_1(a*s) / s, Re(s) > 0 |
| **Trigonometric** | |
| sin(w*t) | w / (s**2 + w**2), Re(s) > 0 |
| cos(w*t) | s / (s**2 + w**2), Re(s) > 0 |
| e**(-a*t) * sin(w*t) | w / ((s + a)**2 + w**2), Re(s) > -Re(a) |
| e**(-a*t) * cos(w*t) | (s + a) / ((s + a)**2 + w**2), Re(s) > -Re(a) |
| t * sin(w*t) | 2*w*s / (s**2 + w**2)**2, Re(s) > 0 |
| t * cos(w*t) | (s**2 - w**2) / (s**2 + w**2)**2, Re(s) > 0 |
| sin(w*t) / t | atan(w / s), Re(s) > 0 |
| sin(w*t)**2 | 2*w**2 / (s * (s**2 + 4*w**2)), Re(s) > 0 |
| cos(w*t)**2 | (s**2 + 2*w**2) / (s * (s**2 + 4*w**2)), Re(s) > 0 |
| **Hyperbolic** | |
| sinh(a*t) | a / (s**2 - a**2), Re(s) > \|Re(a)\| |
| cosh(a*t) | s / (s**2 - a**2), Re(s) > \|Re(a)\| |
| e**(-b*t) * sinh(a*t) | a / ((s + b)**2 - a**2), Re(s) > \|Re(a)\| - Re(b) |
| e**(-b*t) * cosh(a*t) | (s + b) / ((s + b)**2 - a**2), Re(s) > \|Re(a)\| - Re(b) |
| tanh(a*t) | (1/(2*a))*(psi((s+2*a)/(4*a)) - psi(s/(4*a))) - 1/s, Re(s) > 0 |
| sech(a*t) | (1/(2*a))*(psi((s+3*a)/(4*a)) - psi((s+a)/(4*a))), Re(s) > -a |
| **Absolute value, sign, rounding** | |
| \|t\| (causal = t) | 1 / s**2, Re(s) > 0; bilateral: 2 / s**2 does not converge globally (split +-t) |
| sign(t) (causal = 1) | 1 / s, Re(s) > 0; bilateral: 2/s on imaginary axis P.V. |
| floor(t) | e**(-s) / (s * (1 - e**(-s))), Re(s) > 0 |
| ceil(t) | 1 / (s * (1 - e**(-s))), Re(s) > 0 |
| frac(t) = t - floor(t) | 1/s**2 - e**(-s)/(s*(1 - e**(-s))), Re(s) > 0 |
| **Special functions** | |
| J_0(a*t) (Bessel 1st kind) | 1 / sqrt(s**2 + a**2), Re(s) > \|Im(a)\| |
| J_n(a*t) (n >= 0) | (sqrt(s**2 + a**2) - s)**n / (a**n * sqrt(s**2 + a**2)), Re(s) > \|Im(a)\| |
| I_0(a*t) (Modified Bessel) | 1 / sqrt(s**2 - a**2), Re(s) > \|Re(a)\| |
| I_n(a*t) (n >= 0) | (s - sqrt(s**2 - a**2))**n / (a**n * sqrt(s**2 - a**2)), Re(s) > \|Re(a)\| |
| K_0(a*t) | acosh(s / a) / sqrt(s**2 - a**2) (s > a > 0) |
| erf(a*t) | (1 / s) * e**(s**2 / (4*a**2)) * erfc(s / (2*a)), Re(s) > 0 |
| erf(sqrt(a*t)) | sqrt(a) / (s * sqrt(s + a)), Re(s) > 0 |
| erfc(a / (2*sqrt(t))) (a >= 0) | (1 / s) * e**(-a * sqrt(s)), Re(s) > 0 |
| Si(t) | (1 / s) * atan(1 / s), Re(s) > 0 |
| Ci(t) | -ln(1 + s**2) / (2 * s), Re(s) > 0 |
| Ei(-a*t) (a > 0) | -ln(1 + s/a) / s, Re(s) > 0 |
| L_n(t) (Laguerre polynomial) | (s - 1)**n / s**(n+1), Re(s) > 0 |
| E_alpha(-a*t**alpha) (Mittag-Leffler) | s**(alpha - 1) / (s**alpha + a), Re(s) > \|a\|**(1/alpha) |

Higher-order patterns (nth derivative / nth power):

| expression | laplace transform |
|------------|-------------------|
| f^(n)(t) | s**n * F(s) - sum_(k=0..n-1) s**(n-1-k) * f^(k)(0-) |
| t**n * f(t) | (-1)**n * F^(n)(s) |
| t**n * e**(a*t) | n! / (s - a)**(n+1) |
| L_n(t) | (s - 1)**n / s**(n+1) |

==================== ADVANCED ====================

Advanced Laplace Rules:

Bilateral Laplace & Fourier Superset: B{f(t)}(s) -> integral(-inf..inf) f(t)*e**(-s*t) dt; B{f}(i*w) = F{f}(w)
Multidimensional Laplace: L_n{f(x)}(s) -> integral_(R_+**n) f(x) * e**(-s . x) d^n x
Matrix Exponential Resolvent: L{e**(t*A)}(s) -> (s*I - A)**(-1), Re(s) > max Re(lambda_i(A))
LTI State-Space Transfer Matrix: L{C*e**(t*A)*B + D*delta(t)}(s) -> C * (s*I - A)**(-1) * B + D
Riemann-Liouville Fractional Derivative: L{D**alpha f(t)}(s) -> s**alpha * F(s) - sum_(k=0..m-1) s**k * (D**(alpha-1-k) f)(0+)
Caputo Fractional Derivative: L{C_D**alpha f(t)}(s) -> s**alpha * F(s) - sum_(k=0..m-1) s**(alpha-1-k) * f^(k)(0+)
Riemann-Liouville Fractional Integral: L{I**alpha f(t)}(s) -> s**(-alpha) * F(s)
Moment Generating Function Relation: M_X(t) = E[e**(t*X)] -> B{f_X}(-t) = L{f_X}(-t) (for X >= 0)
Abel Integral Equation Solution: integral(0..t) f(tau)/(t - tau)**alpha dtau = g(t) -> F(s) = G(s) * s**(1-alpha) / Gamma(1-alpha)
Heat Equation (PDE -> ODE in x): du/dt = k*u_xx -> s*U(x, s) - u(x, 0) = k * U_xx(x, s)
Wave Equation (PDE -> ODE in x): u_tt = c**2*u_xx -> s**2*U(x, s) - s*u(x,0) - u_t(x,0) = c**2 * U_xx(x, s)

Activation, Loss, Probability, Special, and Matrix Laplace Pairs:

| expression | laplace transform F(s) |
|------------|------------------------|
| ReLU(t) = max(0, t) (causal) | 1 / s**2, Re(s) > 0 |
| sigmoid s(t) (causal) | sum_(n=0..inf) (-1)**n / (s + n) = (1/(2*s)) + ... (digamma form), Re(s) > 0 |
| Softplus(t) = ln(1 + e**t) (causal) | 1/s**2 + sum_(n=1..inf) (-1)**(n-1) / (n*(s + n)), Re(s) > 0 |
| ELU(t) (causal = t) | 1 / s**2, Re(s) > 0 |
| Exponential(lambda) PDF | lambda / (s + lambda), Re(s) > -lambda |
| Gamma(alpha, beta) PDF | (beta / (s + beta))**alpha, Re(s) > -beta |
| Normal(mu, sigma) PDF (bilateral) | e**(-mu*s + (1/2)*sigma**2*s**2), all s |
| Poisson(lambda) PMF (discrete) | e**(lambda * (e**(-s) - 1)), all s |
| Uniform(a, b) PDF (0 <= a < b) | (e**(-a*s) - e**(-b*s)) / (s*(b - a)), all s |
| Levy subordinator X_t (Laplace exponent Psi) | E[e**(-s*X_t)] = e**(-t * Psi(s)), Re(s) >= 0 |
| e**(t*A) (matrix exponential) | (s*I - A)**(-1), Re(s) > alpha(A) |
| cos(t*A) / sin(t*A) (matrix) | s*(s**2*I + A**2)**(-1) / A*(s**2*I + A**2)**(-1) |

==================== LAPLACE TRANSFORM CALCULATOR COVERAGE ====================

Core Laplace Calculator Rules:

Linearity: L{a*f + b*g} -> a*L{f} + b*L{g}
First Shift: L{e**(a*t)*f(t)} -> F(s - a)
Second Shift: L{f(t-a)*H(t-a)} -> e**(-a*s)*F(s)
Derivative: L{f^(n)(t)} -> s**n*F(s) - sum s**(n-1-k)*f^(k)(0-)
Integral: L{integral(0..t) f(u) du} -> F(s) / s
t**n Multiplier: L{t**n * f(t)} -> (-1)**n * d^n/ds^n F(s)
1/t Divisor: L{f(t) / t} -> integral(s..inf) F(u) du
Convolution: L{f * g} -> F(s) * G(s)

Additional Calculator Pairs:

| expression | laplace transform F(s) |
|------------|------------------------|
| 1 / sqrt(pi*t) | 1 / sqrt(s), Re(s) > 0 |
| 2 * sqrt(t / pi) | 1 / s**(3/2), Re(s) > 0 |
| e**(-a**2 / (4*t)) / sqrt(pi*t) | e**(-a*sqrt(s)) / sqrt(s), a >= 0 |
| a * e**(-a**2 / (4*t)) / (2*sqrt(pi)*t**(3/2)) | e**(-a*sqrt(s)), a > 0 |
| sin(a*sqrt(t)) | sqrt(pi)*a / (2*s**(3/2)) * e**(-a**2 / (4*s)) |
| cos(a*sqrt(t)) / sqrt(pi*t) | e**(-a**2 / (4*s)) / sqrt(s) |
| t**(n - 1/2) | Gamma(n + 1/2) / s**(n + 1/2) |
| sinh(a*t) / t | (1/2) * ln((s + a) / (s - a)), Re(s) > \|a\| |
| (e**(a*t) - e**(b*t)) / t | ln((s - b) / (s - a)), Re(s) > max(a, b) |
| (cos(a*t) - cos(b*t)) / t | (1/2) * ln((s**2 + b**2) / (s**2 + a**2)), Re(s) > 0 |

==================== SENTINEL ACTIVATION LIBRARY (deep_learning/activations) ====================

Scope: Unilateral causal and bilateral Laplace transforms (with ROC) for all 318 Sentinel activation families from derivatives.md / integrals.md / fourier-transforms.md.

Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants)

| expression | laplace transform F(s) and ROC |
|------------|--------------------------------|
| **ReLU family (z = ai*x+bi; derivatives are wrt x; Parametric* variants identical with per-channel ai,bi)** | |
| ReLU (=ReLUActivation): max(0,z); z=ai*x+bi | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ReLU |
| ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ELU |
| SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SLU |
| ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ReSP |
| PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PReNU |
| NLReLU: log(a*max(0,z)+1); z=ai*x+bi | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for NLReLU |
| SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SineReLU |
| MinSin: sin(z) if z>=0 else z; z=ai*x+bi | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for MinSin |
| VLU: max(0,z)+a*sin(b*z); z=ai*x+bi | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for VLU |
| SoftModT: z*tanh(z/a); z=ai*x+bi | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for SoftModT |
| SigLU: z if z>=0 else tanh(z); z=ai*x+bi | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for SigLU |
| SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SaRa |
| REU: z if z>=0 else a*z*exp(z); z=ai*x+bi | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for REU |
| ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ADA |
| LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LADA |
| OAF: max(0,z)+z*sigma(z); z=ai*x+bi | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for OAF |
| FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FlattedTSwish |
| RePU: z**p if z>=0 else 0; z=ai*x+bi | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePU |
| LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LogLU |
| **Sigmoid family** | |
| Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for Sigmoid |
| GainSigmoidActivation: gain/(1+alpha*exp(-beta*x)) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GainSigmoidActivation |
| Tanh / TanhActivation: gain*tanh(a*x+b) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for Tanh |
| ArcTanActivation: gain*atan(a*x+b) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ArcTanActivation |
| SigmoidAlgebraic: sigma(t) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SigmoidAlgebraic |
| TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TripleStateSigmoidActivation |
| SRSActivation: x/(x/a+exp(-x/b)) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SRSActivation |
| SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SCActivation |
| HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for HexpoActivation |
| SincSigmoid: sin(sigma(x))/sigma(x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SincSigmoid |
| SigmoidGumbelActivation: sigma(x)*exp(-exp(-x)) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SigmoidGumbelActivation |
| NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x)) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NewSigmoidActivation |
| RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x))) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RootASigmoidActivation |
| LogLogActivation / Gompertz: exp(-exp(-x)) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogLogActivation |
| CLogLogActivation: 1-exp(-exp(-x)) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CLogLogActivation |
| CLogLogMActivation: 1-sc*exp(-pw*exp(-x)) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CLogLogMActivation |
| SechSigActivation: (x+1/cosh(x))*sigma(x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SechSigActivation |
| PSechSigActivation: (x+a/cosh(x+a))*sigma(x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PSechSigActivation |
| TanhSigActivation: (x+tanh(x))*sigma(x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TanhSigActivation |
| PTanhSigActivation: (x+a*tanh(x+a))*sigma(x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PTanhSigActivation |
| MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MSAF |
| RootSigActivation: a*x/(1+sqrt(1+(a*x)**2)) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RootSigActivation |
| VariantRootSigActivation: x/(abs(x)+a) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for VariantRootSigActivation |
| StretchedExponential: exp(-abs(x)**beta) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for StretchedExponential |
| BetaSoftplus: log(1+exp(bb*x))/bb | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for BetaSoftplus |
| AlgebraicSigmoid: x/sqrt(1+x**2) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AlgebraicSigmoid |
| S3: sigma(x) if x<0 else x/(1+abs(x)) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for S3 |
| S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for S4 |
| **Weighted sigmoid family (z = a*x+b; derivatives wrt x)** | |
| SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SILU |
| GainSILUActivation: x*gain/(1+alpha*exp(-beta*x)) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GainSILUActivation |
| GELU / GELUActivation (erf): x*Phi(u) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GELU |
| GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3))) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for GELUActivation |
| GELUActivation (sigmoid approx): x*sigma(1.702*x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GELUActivation |
| SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2))) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SGELUActivation |
| CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CaLUActivation |
| LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LaLUActivation |
| CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CoLUActivation |
| TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TripleStateSwishActivation |
| GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GeneralizedSwishActivation |
| ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ExponentialSwishActivation |
| DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for DerivativeSigmoidActivation |
| GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GiSHActivation |
| LogishActivation: z*log(1+sigma(z)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for LogishActivation |
| LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogLogishActivation |
| ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ExpExpishActivation |
| SelfArctanActivation: z*atan(z); z=a*x+b | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SelfArctanActivation |
| PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PLogishActivation |
| PhishActivation: z*tanh(z*Phi(z)); z=a*x+b | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for PhishActivation |
| SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SuishActivation |
| TSReLUActivation: z*tanh(sigma(z)); z=a*x+b | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for TSReLUActivation |
| TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for TBSReLUActivation |
| LogSigmoidActivation: log(sigma(z)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for LogSigmoidActivation |
| dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for dSiLUActivation |
| DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for DoubleSiLUActivation |
| MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MSiLUActivation |
| TSiLUActivation: tanh(z*sigma(z)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TSiLUActivation |
| ASiLUActivation: atan(z*sigma(z)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ASiLUActivation |
| SwATActivation: z*sigma(atan(z)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SwATActivation |
| RSechActivation: z/cosh(z); z=a*x+b | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for RSechActivation |
| LiSHTActivation: z*tanh(z); z=a*x+b | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for LiSHTActivation |
| SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SoftPlusActivation |
| SmishActivation: a*zz*tanh(log(1+sigma(b*zz))) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SmishActivation |
| MishActivation: z*tanh(log(1+exp(z))); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MishActivation |
| TanhExpActivation: z*tanh(exp(z)); z=a*x+b | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhExpActivation |
| SerfActivation: z*erf(log(1+exp(z))); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SerfActivation |
| EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EANAFActivation |
| SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SinSigActivation |
| SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SiELUActivation |



Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families

| expression | laplace transform F(s) and ROC |
|------------|--------------------------------|
| **MaxSig family (x := ai*x+bi pre-affine; d/dx_in = ai * d/dx)** | |
| MaxSig: max(x, sigma(x)) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MaxSig |
| ThLU: x if x >= 0 else tanh(x/2) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ThLU |
| DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x)) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for DiffELU |
| SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326 | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SELU |
| RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1 | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RSigELU |
| RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1 | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RSigELUD |
| HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1 | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HardReLUE |
| ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ELiSH |
| HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HardELiSH |
| LSReLU: x/(1+\|x\|) for x <= 0; x for 0 < x < b; log(a*x+1) + \|log(a*b+1) - b\| for x >= b | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LSReLU |
| EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \|a\|**x)) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for EACU |
| LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0 | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LReLU |
| IpLU: x for x >= 0 else 1/(1+\|x\|**a) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for IpLU |
| PoLU: x for x >= 0 else (1-x)**(-a) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PoLU |
| **Softmax family (Jacobians; p = softmax output over dim; s = support indicator)** | |
| SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SoftmaxActivation |
| BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for BetaSoftmaxActivation |
| SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SoftMax2d |
| SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SoftMin |
| LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogSumExp |
| Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\|S\|, S = {i: 1 + k*x_(k) > sum_{j<=k} x_(j)} | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Sparsemax |
| Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1 | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Entmax1_5 |
| EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for EntmaxBisect |
| **Square-based family** | |
| SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SQMAX |
| **Misc: exp/log/special/pow** | |
| SoftPlus: ln(1 + e**x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SoftPlus |
| Exponential: e**(-x) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Exponential |
| ETanh: a*e**x*tanh(x) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ETanh |
| Symexp: sign(x)*(e**\|x\| - 1) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Symexp |
| LAF: 1 + sign(x)*ln(\|x\|) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LAF |
| LogCosh: ln(cosh(x)) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for LogCosh |
| GudermannianFunction: (2/pi)*atan(sinh(x)) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GudermannianFunction |
| Arctid: atan(x)**2 - x | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Arctid |
| CombHSine: sinh(a*x) + asinh(a*x) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CombHSine |
| ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\|x\|) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ModifiedArcSinh |
| HyperSinh: sinh(x)/3 for x > 0 else x**3/4 | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HyperSinh |
| HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for HcLSH |
| HybridReLUSigmoid: relu(x) + x*sigma(x) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HybridReLUSigmoid |
| Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Snake |
| SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SBAF |
| PUAF: \|x\|**a for x > c; \|x\|**a*g(x) for -c <= x <= c, g = (c+x)**b/((c+x)**b + (c-x)**b); 0 for x < -c | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PUAF |
| ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ArandaOrdaz |
| PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PMAF |
| PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \|x\| > a else exp(-(x/b)**2) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PRBF |
| Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i | finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for Polyexp |
| Wave: (1 - x**2)*e**(-a*x**2) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Wave |
| NCU: x - x**3 | finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for NCU |
| SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3 | finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for SPOCU |
| **Misc: probability / inverse special functions** | |
| Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Probit |
| Logit: ln(x/(1-x)) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Logit |
| **Misc: sigmoid/softplus-based** | |
| SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SmoothHardTanh |
| NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0 | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NIPUNA |
| **Misc: trig / Sinc / wavelets / RBF** | |
| Sinc: sin(pi*x)/(pi*x), f(0)=1 | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Sinc |
| MexicanHatTanh: tanh(x)*cos(omega*x) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for MexicanHatTanh |
| WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t) | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for WaveletActivation |
| UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u} | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for UniversalQuantumActivation |
| MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e] | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MultiQuadratic |
| InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e] | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for InverseMultiQuadratic |
| **Misc: chaotic maps** | |
| ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ChaoticActivations |
| ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim) | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ChaoticActivations |
| ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim) | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ChaoticActivations |
| ECTR: mode regular: max(tanh(ln(\|x\|+eps)), relu(x)) = x for x > 0; (x**2-1)/(x**2+1) for x < -1; 0 for -1 <= x <= 0; mode lstm: a*(tanh(x**2) + relu(x)) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ECTR |
| **Misc: KDAC / kWTA / reductions** | |
| KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for KDAC |
| kWTA: x_i if i in topk(x, k, dim) else 0 | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for kWTA |
| VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for VBAF |



Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup)

| expression | laplace transform F(s) and ROC |
|------------|--------------------------------|
| **Adaptive/ComplexActivations: sums of learned units, maxout-style, kernel** | |
| VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for VAFSplineInterpolationAF |
| DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for DY_ReLU |
| RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \|\|x-b\|\|_2 over dim (keepdim); step: y = 1[a*x+b<=0]; mod: y = sqrt(r**2 + b**2), r = \|\|x-a\|\|_2 | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RandNNAcT |
| KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for KernelAcT |
| **Adaptive/EIS: exponential-integral-style rational/softplus family** | |
| EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS_General |
| EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS1 |
| EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS2 |
| EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EIS3 |
| **Adaptive/FractionallyAdaptive: Grunwald-Letnikov fractional derivatives (Gamma-weighted)** | |
| FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k | fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalAdaptiveAF |
| FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z)) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSoftPlus |
| FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for FractionalTanh |
| FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSILU1 |
| FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSILU2 |
| FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2))) | fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalGELU1 |
| FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z) | fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalGELU2 |
| FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1) | fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalELU |
| FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalALU |
| FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalReLU |
| FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5 | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalLReLU |
| FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5 | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalPReLU |
| ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ApproxFractionalALU |
| **Adaptive/LocallyAdaptive: base wrapper** | |
| LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LAAF |
| **Adaptive/NeuronAdaptive: multi-term per-element learned** | |
| NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NeuronAdaptiveAF |
| SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SpecialNAF |
| **Adaptive/Piecewise: piecewise-linear, lookup tables, maxout** | |
| MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MTLU |
| CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for CPN |
| Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for Variant_CPN |
| LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LuTU |
| Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Variant_LuTU |
| Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Maxout |
| Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Maxout_ |
| **Adaptive/Mixture: ensembles of base activations f_i (frozen), N terms** | |
| ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ABU |
| MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MoGU_ |
| MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MinMaxABU |
| TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for TCA |
| TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for TCAv2 |
| APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for APAF |
| GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GABU |
| DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for DeepKroneckerNN |
| RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for RowdyAF |
| SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SLAF |
| ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i | finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for ChPAF |
| LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i | finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for LPAF |
| HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i | finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for HPAF |
| MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for MoGU |
| FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency) | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for FourierSeries |
| PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PAU |
| SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i)) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SafePAU |
| RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RPAU |
| ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ERA |
| OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i) | finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for OPAU |
| SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SafeOPAU |
| **Adaptive/Misc: special-function, spline, RBF, kernel and iterative units** | |
| ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ARBF |
| PGELU: y = x*Phi(x/a), per-element a | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PGELU |
| GEU: y = Phi(x/a), per-element a (Gaussian error unit) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GEU |
| SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents | fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for SGT |
| MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MeLU |
| APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for APLU |
| APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for APALU |
| SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SPLASH |
| MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MBA |
| SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SIAF |
| SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SplineInterpolationAF |
| TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TruG |
| ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ARiA |
| MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d | fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for MWF |
| ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered) | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ExpCos |
| AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for AdaptiveGabor |
| IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for IterativeRefractoryReLU |
| RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for RefractoryReLU |
| OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for OGAB |
| RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for RationalTanh5_4 |
| AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for AdACT |
| MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16 | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MetaACON |


Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units

| expression | laplace transform F(s) and ROC |
|------------|--------------------------------|
| **Adaptive/Relu** | |
| PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PReLU |
| FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FunPReLU |
| SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SAU |
| SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2 | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SMU |
| ErfReLU: x if x>=0 else a*erf(x) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ErfReLU |
| RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RMAF |
| PVLU: relu(x) + a*sin(b*x) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PVLU |
| HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HexaReLU |
| NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for NParameterSplineReLU |
| SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SoftExponential |
| PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PDELU |
| EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EDELU |
| PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PELU |
| AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AdaptiveCombinationReLU |
| RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSKU |
| RePSHU: 2*x - RePSKU(x) if x>=b else 0 | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSHU |
| RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSU |
| PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PFPLUS |
| ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5] | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ReLTanh |
| BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for BLU |
| ReBLU: BLU(x) if x>0 else 0 | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ReBLU |
| AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AOAF |
| DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for DReLU |
| ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ChaoticReLU |
| AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AELU |
| **Adaptive/SAVEInspiredActivations** | |
| SAVEInspiredSin: a*sin(b*x+c) | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for SAVEInspiredSin |
| SAVEInspiredExp: a*e**(b*x) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SAVEInspiredExp |
| SAVEInspiredPow: a*x**(1-b) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SAVEInspiredPow |
| SAVEInspiredPowReLU: a*relu(x)**b | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredPowReLU |
| SAVEInspiredExpSig: e**x/(1+e**(-a*x)) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SAVEInspiredExpSig |
| SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d)) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredLinDiv |
| SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredFuncReLU |
| SAVEInspiredReluFunc: relu(f_1(x)*f_2(x)) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredReluFunc |
| **Adaptive/Sigmoid** | |
| AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2 | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AdaptiveSigmoid |
| ASSF: sigma(a*x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ASSF |
| TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft |
| TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1 | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TanhSoft1 |
| TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8 | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft2 |
| TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1 | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft3 |
| PSF: sigma(x)**m | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PSF |
| GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8 | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GRA |
| **Adaptive/Softmax** | |
| TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for TunedSoftmax |
| LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LNORM |
| GLSoftmax: softmax(LNORM(x)) over dim | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GLSoftmax |
| PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PNORM |
| GPSoftmax: softmax(PNORM(x)) over dim | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GPSoftmax |
| FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for FunctionalSoftMax |
| **Adaptive/SquareRoot** | |
| MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MSRF |
| StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for StepPlus |
| BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for BipolarPlus |
| SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SReLUPlus |
| TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for TSAFPlus |
| HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HardShrinkPlus |
| MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MeLUPlus |
| ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ELUPlus |
| SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SignReLU |
| SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SignReLUPlus |
| MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MishPlus |
| **Adaptive/WeightedSigmoid** | |
| AdaptiveSwish: x*sigma(a*x) (uses ASSF) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AdaptiveSwish |
| ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ACON_B |
| ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ACORN_C |
| PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PATS |
| AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for AQuLU |
| SinLU: (x + a*sin(b*x))*sigma(x) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SinLU |
| ErfAct: x*erf(a*e**(b*x)) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ErfAct |
| PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PSerf |
| Swim: 0.5*x*(1 + a*x/sqrt(1+x**2)) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Swim |
| **Complex** | |
| ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ComplexActivation |
| ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ModReLU |
| zReLU: z if 0<=arg(z)<=pi/2 else 0 | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for zReLU |
| ComplexSigmoid: 1/(1+e**(-z)) (holomorphic) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSigmoid |
| ComplexTanh: sinh(z)/cosh(z) (holomorphic) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ComplexTanh |
| ComplexSiLU: z*sigma(z) (holomorphic) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSiLU |
| ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSoftplus |
| ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexMish |
| ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option) | causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ComplexGELU |
| ComplexSoftsign: z/(1+abs(z)) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ComplexSoftsign |
| ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexGLU |
| ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexLogSigmoid |
| ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire) | rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ComplexSinc |
| ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexSoftmax |
| ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexLogSoftmax |
| ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexCustomStringActivationLayer |
| **ConvolutionActivations** | |
| ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ConvolutionActivation |
| **GatedLinearUnits** | |
| GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GatedLinearUnits |
| GLUActivation: f1(x1)*f2(x2) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GLUActivation |
| GTUActivation: tanh(x1)*sigma(x2) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GTUActivation |
| ReGLUActivation: x1*relu(x2) | causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ReGLUActivation |
| GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GEGLUActivation |
| SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SwiGLUActivation |
| EGLUActivation: x1*e**(-x2**2) | erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EGLUActivation |
| LiGLUActivation: x1*x2 (bilinear) | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LiGLUActivation |
| SEGLUActivation: sigma(x1)*e**(x2) | causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SEGLUActivation |
| CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k | causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CustomStringActivationLayer |





==================== POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND ====================

Advanced Domain Laplace Transforms:

| expression | laplace transform |
|------------|-------------------|
| Polynomial sum_(k=0..n) a_k * t**k | sum_(k=0..n) a_k * k! / s**(k+1), Re(s) > 0 |
| Laguerre L_n(t) | (s - 1)**n / s**(n+1), Re(s) > 0 |
| Bessel J_n(a*t) | (sqrt(s**2 + a**2) - s)**n / (a**n * sqrt(s**2 + a**2)) |
| Matrix exponential e**(t*A) | (s*I - A)**(-1), Re(s) > max Re(lambda(A)) |
| LTI system y(t) = integral(0..t) C*e**((t-tau)*A)*B*u(tau) dtau | Y(s) = C*(s*I - A)**(-1)*B * U(s) |
| Dirichlet series sum a_n * n**(-s) (t = ln n) | discrete bilateral Laplace-Mellin transform of sum a_n * delta(t - ln n) |
| Sampled signal sum x[n]*delta(t - n*T) | Z-transform X(z) evaluated at z = e**(s*T) |
| Time-scale Laplace transform L_T{f}(s) | integral(0..inf) f(t) * e_(-s)(sigma(t), 0) Delta t |
| Brownian motion W_t (bilateral/MGF) | E[e**(-s*W_t)] = e**((1/2)*t*s**2) |
| Levy-Khintchine Laplace exponent | E[e**(-s*X_t)] = e**(-t * (a*s + integral(0..inf) (1 - e**(-s*x)) nu(dx))) |

==================== EXTENDED LAPLACE PAIR TABLES (NUMERICALLY CHECKED) ====================

Extended Laplace Pair Table:

| expression | laplace transform F(s) and ROC |
|------------|--------------------------------|
| **Powers, polynomials, and shifted powers** | |
| t**2 | 2/s**3, Re(s) > 0 |
| t**3 | 6/s**4, Re(s) > 0 |
| t**n / n! | 1/s**(n+1), Re(s) > 0 (n integer >= 0) |
| t**(n - 1) / (n - 1)! | 1/s**n, Re(s) > 0 (n integer >= 1) |
| t**(p - 1) / Gamma(p) | s**(-p), Re(s) > 0 (p > 0) |
| t**(1/3) | Gamma(4/3) / s**(4/3), Re(s) > 0 |
| t**(-1/3) | Gamma(2/3) / s**(2/3), Re(s) > 0 |
| t**(-1/2) | sqrt(pi/s), Re(s) > 0 |
| t**(3/2) | 3*sqrt(pi)/(4*s**(5/2)), Re(s) > 0 |
| t**(5/2) | 15*sqrt(pi)/(8*s**(7/2)), Re(s) > 0 |
| t**(-1/4) | Gamma(3/4) / s**(3/4), Re(s) > 0 |
| (t + a)**2 | 2/s**3 + 2*a/s**2 + a**2/s, Re(s) > 0 (a real) |
| (t - a)**2 * H(t - a) | 2*e**(-a*s)/s**3, Re(s) > 0 (a >= 0) |
| (t - a) * H(t - a) | e**(-a*s)/s**2, Re(s) > 0 (a >= 0) |
| (t - a)**n / n! * H(t - a) | e**(-a*s)/s**(n+1), Re(s) > 0 (a >= 0, n integer >= 0) |
| (t - a)**(p - 1) / Gamma(p) * H(t - a) | e**(-a*s) * s**(-p), Re(s) > 0 (a >= 0, p > 0) |
| t * H(t - a) | e**(-a*s) * (a/s + 1/s**2), Re(s) > 0 (a >= 0) |
| H(t - a) - H(t - b) | (e**(-a*s) - e**(-b*s))/s, all s (0 <= a < b) |
| t**2 + 3*t + 5 | 2/s**3 + 3/s**2 + 5/s, Re(s) > 0 |
| (1 + t)**3 | 1/s + 3/s**2 + 6/s**3 + 6/s**4, Re(s) > 0 |
| t**2 * H(t - a) | e**(-a*s) * (a**2/s + 2*a/s**2 + 2/s**3), Re(s) > 0 (a >= 0) |
| **Exponential combinations and complex exponentials** | |
| 1 - e**(-a*t) | a/(s*(s + a)), Re(s) > max(0, -a) |
| (1 - e**(-a*t))/a | 1/(s*(s + a)), Re(s) > max(0, -a) |
| e**(a*t) - 1 | a/(s*(s - a)), Re(s) > max(0, a) |
| e**(-a*t) - e**(-b*t) | (b - a)/((s + a)*(s + b)), Re(s) > -min(a, b) |
| (e**(-a*t) - e**(-b*t))/(b - a) | 1/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b) |
| (b*e**(-b*t) - a*e**(-a*t))/(b - a) | s/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b) |
| t**2 * e**(-a*t) / 2 | 1/(s + a)**3, Re(s) > -a |
| (1 - e**(-a*t)*(1 + a*t))/a**2 | 1/(s*(s + a)**2), Re(s) > max(0, -a) |
| (a*t - 1 + e**(-a*t))/a**2 | 1/(s**2*(s + a)), Re(s) > max(0, -a) |
| e**(-a*t)*(1 - a*t) | s/(s + a)**2, Re(s) > -a |
| e**(a*t)*(1 + a*t) | s/(s - a)**2, Re(s) > a |
| e**(-a*t)/((b - a)*(c - a)) + e**(-b*t)/((a - b)*(c - b)) + e**(-c*t)/((a - c)*(b - c)) | 1/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct) |
| e**(i*w*t) | 1/(s - i*w), Re(s) > 0 (w real) |
| e**((a + i*w)*t) | 1/(s - a - i*w), Re(s) > a |
| t*e**(i*w*t) | 1/(s - i*w)**2, Re(s) > 0 |
| t**n * e**(i*w*t) | n!/(s - i*w)**(n+1), Re(s) > 0 (n integer >= 0) |
| e**(a*t) * (e**(b*t) - 1)/b | 1/((s - a)*(s - a - b)), Re(s) > max(a, a + b) (b != 0) |
| **Trigonometric products, powers, and phase shifts** | |
| sin(w*t + phi) | (s*sin(phi) + w*cos(phi))/(s**2 + w**2), Re(s) > 0 |
| cos(w*t + phi) | (s*cos(phi) - w*sin(phi))/(s**2 + w**2), Re(s) > 0 |
| sin(w*t)*cos(w*t) | w/(s**2 + 4*w**2), Re(s) > 0 |
| sin(a*t)*sin(b*t) | 2*a*b*s/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0 |
| cos(a*t)*cos(b*t) | s*(s**2 + a**2 + b**2)/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0 |
| sin(a*t)*cos(b*t) | a*(s**2 + a**2 - b**2)/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0 |
| sin(w*t)**3 | 6*w**3/((s**2 + w**2)*(s**2 + 9*w**2)), Re(s) > 0 |
| cos(w*t)**3 | s*(s**2 + 7*w**2)/((s**2 + w**2)*(s**2 + 9*w**2)), Re(s) > 0 |
| sin(w*t)**4 | 24*w**4/(s*(s**2 + 4*w**2)*(s**2 + 16*w**2)), Re(s) > 0 |
| cos(w*t)**4 | 3/(8*s) + s/(2*(s**2 + 4*w**2)) + s/(8*(s**2 + 16*w**2)), Re(s) > 0 |
| t**2 * sin(w*t) | 2*w*(3*s**2 - w**2)/(s**2 + w**2)**3, Re(s) > 0 |
| t**2 * cos(w*t) | 2*s*(s**2 - 3*w**2)/(s**2 + w**2)**3, Re(s) > 0 |
| t**3 * sin(w*t) | 24*w*s*(s**2 - w**2)/(s**2 + w**2)**4, Re(s) > 0 |
| t**3 * cos(w*t) | 6*(s**4 - 6*s**2*w**2 + w**4)/(s**2 + w**2)**4, Re(s) > 0 |
| t*sin(w*t)/(2*w) | s/(s**2 + w**2)**2, Re(s) > 0 |
| (sin(w*t) + w*t*cos(w*t))/(2*w) | s**2/(s**2 + w**2)**2, Re(s) > 0 |
| (cos(a*t) - cos(b*t))/(b**2 - a**2) | s/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b) |
| (sin(a*t)/a - sin(b*t)/b)/(b**2 - a**2) | 1/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b) |
| 1 - cos(w*t) | w**2/(s*(s**2 + w**2)), Re(s) > 0 |
| (1 - cos(w*t))/w**2 | 1/(s*(s**2 + w**2)), Re(s) > 0 |
| (w*t - sin(w*t))/w**3 | 1/(s**2*(s**2 + w**2)), Re(s) > 0 |
| sin(w*(t - T)) * H(t - T) | w*e**(-T*s)/(s**2 + w**2), Re(s) > 0 (T >= 0) |
| sin(w*t) * H(t - T) | e**(-T*s)*(w*cos(w*T) + s*sin(w*T))/(s**2 + w**2), Re(s) > 0 (T >= 0) |
| cos(w*t) * H(t - T) | e**(-T*s)*(s*cos(w*T) - w*sin(w*T))/(s**2 + w**2), Re(s) > 0 (T >= 0) |
| sin(w*t)/sqrt(t) | sqrt(pi)*sqrt(sqrt(s**2 + w**2) - s)/(sqrt(2)*sqrt(s**2 + w**2)), Re(s) > 0 |
| cos(w*t)/sqrt(t) | sqrt(pi)*sqrt(sqrt(s**2 + w**2) + s)/(sqrt(2)*sqrt(s**2 + w**2)), Re(s) > 0 |
| sin(a*t)*sin(b*t)/t | (1/4)*ln(((s**2 + (a + b)**2)/(s**2 + (a - b)**2))), Re(s) > 0 |
| sin(a*t)*cos(b*t)/t | (1/2)*(atan((a + b)/s) + atan((a - b)/s)), Re(s) > 0 |
| sin(w*t)**2/t | (1/4)*ln(1 + 4*w**2/s**2), Re(s) > 0 |
| (1 - cos(w*t))/t | (1/2)*ln(1 + w**2/s**2), Re(s) > 0 |
| sin(w*t)/(w*t) | atan(w/s)/w, Re(s) > 0 |
| **Damped oscillations and second-order responses** | |
| e**(-a*t)*t*sin(w*t) | 2*w*(s + a)/((s + a)**2 + w**2)**2, Re(s) > -a |
| e**(-a*t)*t*cos(w*t) | ((s + a)**2 - w**2)/((s + a)**2 + w**2)**2, Re(s) > -a |
| e**(-a*t)*t**2*sin(w*t) | 2*w*(3*(s + a)**2 - w**2)/((s + a)**2 + w**2)**3, Re(s) > -a |
| 1 - e**(-a*t)*(cos(w*t) + (a/w)*sin(w*t)) | (a**2 + w**2)/(s*((s + a)**2 + w**2)), Re(s) > max(0, -a) |
| e**(-a*t)*sin(w*t + phi) | ((s + a)*sin(phi) + w*cos(phi))/((s + a)**2 + w**2), Re(s) > -a |
| e**(-zeta*wn*t) * sin(wn*sqrt(1 - zeta**2)*t) * wn/sqrt(1 - zeta**2) | wn**2/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn (0 < zeta < 1) |
| 1 - e**(-zeta*wn*t)*(cos(wn*sqrt(1 - zeta**2)*t) + zeta/sqrt(1 - zeta**2)*sin(wn*sqrt(1 - zeta**2)*t)) | wn**2/(s*(s**2 + 2*zeta*wn*s + wn**2)), Re(s) > 0 (0 < zeta < 1; unit-step response of an underdamped 2nd-order system) |
| (1 - (1 + wn*t)*e**(-wn*t)) | wn**2/(s*(s + wn)**2), Re(s) > 0 (critically damped step response) |
| wn**2*t*e**(-wn*t) | wn**2/(s + wn)**2, Re(s) > -wn (critically damped impulse response) |
| wn/sqrt(zeta**2 - 1) * e**(-zeta*wn*t) * sinh(wn*sqrt(zeta**2 - 1)*t) | wn**2/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn + wn*sqrt(zeta**2 - 1) (zeta > 1, overdamped) |
| **Hyperbolic products and powers** | |
| sinh(a*t)*sin(w*t) | 2*a*w*s/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a |
| cosh(a*t)*cos(w*t) | s*(s**2 - a**2 + w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a |
| sinh(a*t)*cos(w*t) | a*(s**2 - a**2 - w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a |
| cosh(a*t)*sin(w*t) | w*(s**2 + a**2 + w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a |
| sin(a*t)*sinh(a*t) | 2*a**2*s/(s**4 + 4*a**4), Re(s) > a |
| cos(a*t)*cosh(a*t) | s**3/(s**4 + 4*a**4), Re(s) > a |
| sin(a*t)*cosh(a*t) | a*(s**2 + 2*a**2)/(s**4 + 4*a**4), Re(s) > a |
| cos(a*t)*sinh(a*t) | a*(s**2 - 2*a**2)/(s**4 + 4*a**4), Re(s) > a |
| cosh(a*t)**2 | (s**2 - 2*a**2)/(s*(s**2 - 4*a**2)), Re(s) > 2*a (a > 0) |
| sinh(a*t)**2 | 2*a**2/(s*(s**2 - 4*a**2)), Re(s) > 2*a (a > 0) |
| t*sinh(a*t) | 2*a*s/(s**2 - a**2)**2, Re(s) > a (a > 0) |
| t*cosh(a*t) | (s**2 + a**2)/(s**2 - a**2)**2, Re(s) > a (a > 0) |
| (sinh(a*t) - sin(a*t))/2 | a**3/(s**4 - a**4), Re(s) > a (a > 0) |
| (sinh(a*t) + sin(a*t))/2 | a*s**2/(s**4 - a**4), Re(s) > a (a > 0) |
| (cosh(a*t) - cos(a*t))/2 | a**2*s/(s**4 - a**4), Re(s) > a (a > 0) |
| (cosh(a*t) + cos(a*t))/2 | s**3/(s**4 - a**4), Re(s) > a (a > 0) |
| sinh(a*t)/a - t | a**2/(s**2*(s**2 - a**2)), Re(s) > a (a > 0) |
| (cosh(a*t) - 1)/a**2 | 1/(s*(s**2 - a**2)), Re(s) > a (a > 0) |
| (sinh(a*t) - a*t)/a**3 | 1/(s**2*(s**2 - a**2)), Re(s) > a (a > 0) |
| **Square-root arguments, exponentials of 1/t, and error functions** | |
| e**(-a/t)/sqrt(t) | sqrt(pi/s)*e**(-2*sqrt(a*s)), Re(s) > 0 (a >= 0) |
| e**(-a/t)/t**(3/2) | sqrt(pi/a)*e**(-2*sqrt(a*s)), Re(s) > 0 (a > 0) |
| e**(-a/t) | 2*sqrt(a/s)*K_1(2*sqrt(a*s)), Re(s) > 0 (a > 0; K_1 modified Bessel) |
| sqrt(t)*e**(-a/t) | (sqrt(pi)/(2*s**(3/2)))*(1 + 2*sqrt(a*s))*e**(-2*sqrt(a*s)), Re(s) > 0 (a >= 0) |
| erf(a*sqrt(t)) | a/(s*sqrt(s + a**2)), Re(s) > 0 (a > 0) |
| erfc(a*sqrt(t)) | 1/s - a/(s*sqrt(s + a**2)), Re(s) > 0 (a > 0) |
| erf(a/(2*sqrt(t))) | (1 - e**(-a*sqrt(s)))/s, Re(s) > 0 (a >= 0) |
| e**(a**2*t)*erfc(a*sqrt(t)) | 1/(sqrt(s)*(sqrt(s) + a)), Re(s) > 0 (a >= 0) |
| e**(a**2*t)*erf(a*sqrt(t)) | a/(sqrt(s)*(s - a**2)), Re(s) > a**2 (a > 0) |
| 1/sqrt(pi*t) - a*e**(a**2*t)*erfc(a*sqrt(t)) | 1/(sqrt(s) + a), Re(s) > 0 (a >= 0) |
| 1/sqrt(pi*t) + a*e**(a**2*t)*erf(a*sqrt(t)) | sqrt(s)/(s - a**2), Re(s) > a**2 (a > 0) |
| erfc(a/(2*sqrt(t))) | e**(-a*sqrt(s))/s, Re(s) > 0 (a >= 0) |
| 2*sqrt(t/pi)*e**(-a**2/(4*t)) - a*erfc(a/(2*sqrt(t))) | e**(-a*sqrt(s))/s**(3/2), Re(s) > 0 (a >= 0) |
| e**(-a**2/(4*t))/sqrt(pi*t) | e**(-a*sqrt(s))/sqrt(s), Re(s) > 0 (a >= 0) |
| e**(-t**2/(4*a)) | sqrt(pi*a)*e**(a*s**2)*erfc(s*sqrt(a)), all s (a > 0) |
| e**(a*t) * erf(sqrt(a*t)) | sqrt(a)/(sqrt(s)*(s - a)), Re(s) > a (a > 0) |
| erf(sqrt(a*t))/sqrt(t) | 2*atan(sqrt(a/s))/sqrt(pi*s), Re(s) > 0 (a > 0) |
| **Bessel functions of the first and second kind** | |
| J_0(2*sqrt(a*t)) | e**(-a/s)/s, Re(s) > 0 (a real) |
| I_0(2*sqrt(a*t)) | e**(a/s)/s, Re(s) > 0 (a real) |
| J_0(2*sqrt(a*t))/sqrt(t) | sqrt(pi/s)*e**(-a/(2*s))*I_0(a/(2*s)), Re(s) > 0 |
| t**(nu/2)*J_nu(2*sqrt(t)) | s**(-nu - 1)*e**(-1/s), Re(s) > 0 (nu > -1) |
| t**(nu/2)*I_nu(2*sqrt(t)) | s**(-nu - 1)*e**(1/s), Re(s) > 0 (nu > -1) |
| J_nu(a*t) | a**(-nu)*(sqrt(s**2 + a**2) - s)**nu/sqrt(s**2 + a**2), Re(s) > 0 (nu > -1, a > 0) |
| I_nu(a*t) | a**(-nu)*(s - sqrt(s**2 - a**2))**nu/sqrt(s**2 - a**2), Re(s) > a (nu > -1, a > 0) |
| t**nu*J_nu(a*t) | 2**nu*Gamma(nu + 1/2)*a**nu/(sqrt(pi)*(s**2 + a**2)**(nu + 1/2)), Re(s) > 0 (nu > -1/2, a > 0) |
| t**nu*I_nu(a*t) | 2**nu*Gamma(nu + 1/2)*a**nu/(sqrt(pi)*(s**2 - a**2)**(nu + 1/2)), Re(s) > a (nu > -1/2, a > 0) |
| t*J_0(a*t) | s/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0) |
| t*I_0(a*t) | s/(s**2 - a**2)**(3/2), Re(s) > a (a > 0) |
| J_1(a*t) | (sqrt(s**2 + a**2) - s)/(a*sqrt(s**2 + a**2)), Re(s) > 0 (a > 0) |
| a*J_1(a*t) | 1 - s/sqrt(s**2 + a**2), Re(s) > 0 (a > 0) |
| J_1(a*t)/t | (sqrt(s**2 + a**2) - s)/a, Re(s) > 0 (a > 0) |
| J_nu(a*t)/t | (sqrt(s**2 + a**2) - s)**nu/(nu*a**nu), Re(s) > 0 (nu > 0, a > 0) |
| (J_0(a*t) - J_0(b*t))/t | ln(((s + sqrt(s**2 + b**2)))/((s + sqrt(s**2 + a**2)))), Re(s) > 0 (a, b > 0) |
| e**(-b*t)*J_0(a*t) | 1/sqrt((s + b)**2 + a**2), Re(s) > -b (a > 0) |
| e**(-b*t)*I_0(a*t) | 1/sqrt((s + b)**2 - a**2), Re(s) > a - b (a > 0) |
| e**(-b*t)*J_nu(a*t) | a**(-nu)*(sqrt((s + b)**2 + a**2) - (s + b))**nu/sqrt((s + b)**2 + a**2), Re(s) > -b (nu > -1, a > 0) |
| J_0(a*t)**2 | (2/(pi*sqrt(s**2 + 4*a**2)))*K(2*a/sqrt(s**2 + 4*a**2)), Re(s) > 0 (K complete elliptic integral of the first kind, modulus convention) |
| J_0(a*sqrt(t**2 + 2*b*t)) | e**(b*(s - sqrt(s**2 + a**2)))/sqrt(s**2 + a**2), Re(s) > 0 (a > 0, b >= 0) |
| integral(0..t) J_0(a*u) du | 1/(s*sqrt(s**2 + a**2)), Re(s) > 0 (a > 0) |
| a*t*J_1(a*t) | a**2/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0) |
| K_0(a*t) | acosh(s/a)/sqrt(s**2 - a**2), Re(s) > -a (a > 0; principal branch, equals arccos(s/a)/sqrt(a**2 - s**2) for -a < s < a) |
| **Special functions: Si, Ci, Ei, E1, Dawson, Fresnel-type** | |
| Si(a*t) | atan(a/s)/s, Re(s) > 0 (a > 0) |
| Ci(a*t) | -ln(1 + s**2/a**2)/(2*s), Re(s) > 0 (a > 0) |
| E1(a*t) | ln(1 + s/a)/s, Re(s) > 0 (a > 0; E1(x) = integral(x..inf) e**(-u)/u du) |
| e**(a*t)*E1(a*t) | ln(s/a)/(s - a), Re(s) > 0 (a > 0) |
| Ei(-a*t) | -ln(1 + s/a)/s, Re(s) > 0 (a > 0) |
| sin(t)/t * e**(-a*t) | atan(1/(s + a)), Re(s) > -a |
| (1 - e**(-a*t))/t | ln(1 + a/s), Re(s) > max(0, -a) (a > -s) |
| (e**(-a*t) - e**(-b*t))/t | ln((s + b)/(s + a)), Re(s) > -min(a, b) |
| (1 - cosh(a*t))/t | (1/2)*ln(1 - a**2/s**2), Re(s) > a (a > 0) |
| **Orthogonal polynomials** | |
| L_0(t) | 1/s, Re(s) > 0 |
| L_1(t) | (s - 1)/s**2, Re(s) > 0 |
| L_n(t) | (s - 1)**n/s**(n + 1), Re(s) > 0 (Laguerre polynomial, n integer >= 0) |
| L_n(a*t) | (s - a)**n/s**(n + 1), Re(s) > 0 (a > 0) |
| e**(-b*t)*L_n(a*t) | (s + b - a)**n/(s + b)**(n + 1), Re(s) > -b |
| **Mittag-Leffler, Prabhakar, and fractional-order kernels** | |
| t**(beta - 1)*E_(alpha,beta)(-a*t**alpha) | s**(alpha - beta)/(s**alpha + a), Re(s) > a**(1/alpha) (alpha > 0, beta > 0, a > 0; E_(alpha,beta) two-parameter Mittag-Leffler) |
| t**(alpha - 1)*E_(alpha,alpha)(-a*t**alpha) | 1/(s**alpha + a), Re(s) > a**(1/alpha) (alpha > 0, a > 0) |
| 1 - E_(alpha,1)(-a*t**alpha) | a/(s*(s**alpha + a)), Re(s) > a**(1/alpha) (alpha > 0, a > 0) |
| t**(beta - 1)*E_(alpha,beta)(w*t**alpha) | s**(alpha - beta)/(s**alpha - w), Re(s) > abs(w)**(1/alpha) (alpha, beta > 0, w real) |
| t**(beta - 1)*E^gam_(alpha,beta)(w*t**alpha) | s**(alpha*gam - beta)/(s**alpha - w)**gam, Re(s) > abs(w)**(1/alpha) (Prabhakar kernel, alpha, beta, gam > 0; E^gam_(alpha,beta)(z) = sum_(k>=0) (gam)_k z**k/(k! Gamma(alpha*k + beta))) |
| t**(nu/2)*J_nu(2*sqrt(a*t)) | a**(nu/2)*s**(-nu - 1)*e**(-a/s), Re(s) > 0 (nu > -1, a > 0) |
| t**(nu/2)*I_nu(2*sqrt(a*t)) | a**(nu/2)*s**(-nu - 1)*e**(a/s), Re(s) > 0 (nu > -1, a > 0) |
| **Hypergeometric and theta-function transforms** | |
| t**(beta - 1)*1F1(alpha; beta; k*t) | Gamma(beta)*s**(-beta)*(1 - k/s)**(-alpha), Re(s) > max(0, k) (beta > 0; 1F1 confluent hypergeometric) |
| t**(beta - 1)*0F1(; beta; k*t) | Gamma(beta)*s**(-beta)*e**(k/s), Re(s) > 0 (beta > 0; 0F1(;beta;z) = Gamma(beta)*z**((1-beta)/2)*I_(beta-1)(2*sqrt(z))) |
| t**(gam - 1)*1F1(alpha; beta; k*t) | Gamma(gam)*s**(-gam)*2F1(alpha, gam; beta; k/s), Re(s) > max(0, k) (gam > 0; 2F1 Gauss hypergeometric, \|k/s\| < 1) |
| sum_(n=-inf..inf) e**(-pi*n**2*t) = theta_3(0; e**(-pi*t)) | sqrt(pi/s)*coth(sqrt(pi*s)), Re(s) > 0 (Jacobi theta; uses sum_(n in Z) 1/(n**2 + x**2) = pi*coth(pi*x)/x) |
| sum_(n=1..inf) e**(-n**2*t) | (pi*coth(pi*sqrt(s))/sqrt(s) - 1/s)/2, Re(s) > -1 |
| **Periodic waves, staircases, and finite pulses** | |
| max(sin(w*t), 0) (half-wave rectified sine) | w/((s**2 + w**2)*(1 - e**(-pi*s/w))), Re(s) > 0 (w > 0) |
| abs(sin(w*t)) (full-wave rectified sine) | w*coth(pi*s/(2*w))/(s**2 + w**2), Re(s) > 0 (w > 0) |
| Triangle wave (slope +-1, period 2a, f = t on [0, a], 2*a - t on [a, 2*a]) | tanh(a*s/2)/s**2, Re(s) > 0 (a > 0) |
| Sawtooth reset ramp f = t mod a | 1/s**2 - a*e**(-a*s)/(s*(1 - e**(-a*s))), Re(s) > 0 (a > 0) |
| Square wave (+1, -1, half-period a) = (-1)**floor(t/a) | tanh(a*s/2)/s, Re(s) > 0 (a > 0) |
| Unipolar square wave (1 on [0, a), 0 on [a, 2a), period 2a) | 1/(s*(1 + e**(-a*s))), Re(s) > 0 (a > 0) |
| Pulse train (height 1, width d, period T, 0 < d < T) | (1 - e**(-b*s))/(s*(1 - e**(-T*s))), Re(s) > 0 (here d = b = 0.7, T = 1.5) |
| Staircase floor(t/a) | 1/(s*(e**(a*s) - 1)), Re(s) > 0 (a > 0) |
| Staircase ceil(t/a) | 1/(s*(1 - e**(-a*s))), Re(s) > 0 (a > 0) |
| sum_(n=0..inf) b**n * H(t - n) | 1/(s*(1 - b*e**(-s))), Re(s) > max(0, ln(abs(b))) (geometric staircase) |
| Gate sine (sin(w*t) on [0, pi/w], 0 elsewhere) | w*(1 + e**(-pi*s/w))/(s**2 + w**2), all s (w > 0) |
| Triangular pulse (t on [0, a], 2*a - t on [a, 2*a], 0 after) | (1 - e**(-a*s))**2/s**2, all s (a > 0) |
| Saturating ramp min(t, a) | (1 - e**(-a*s))/s**2, Re(s) > 0 (a > 0) |
| Falling ramp pulse (1 - t/a on [0, a], 0 after) | 1/s - (1 - e**(-a*s))/(a*s**2), all s (a > 0) |
| Rising ramp pulse (t/a on [0, a], 0 after) | (1 - e**(-a*s))/(a*s**2) - e**(-a*s)/s, all s (a > 0) |
| Exponential pulse e**(-b*t) on [0, T] | (1 - e**(-(s + b)*T))/(s + b), all s (s != -b; T > 0) |
| Raised-cosine pulse (1 - cos(2*pi*t/T))/2 on [0, T] | (2*pi**2/T**2)*(1 - e**(-s*T))/(s*(s**2 + 4*pi**2/T**2)), all s (T > 0) |
| **Logarithms, reciprocals, and rational-in-t functions** | |
| t**p*ln(t) | Gamma(p + 1)*(psi(p + 1) - ln(s))/s**(p + 1), Re(s) > 0 (p > -1; psi digamma) |
| t**(-1/2)*ln(t) | -sqrt(pi/s)*(gamma_E + 2*ln(2) + ln(s)), Re(s) > 0 |
| e**(-a*t)*ln(t) | -(gamma_E + ln(s + a))/(s + a), Re(s) > -a |
| t*ln(t) | (1 - gamma_E - ln(s))/s**2, Re(s) > 0 |
| ln(a*t) | -(gamma_E + ln(s/a))/s, Re(s) > 0 (a > 0) |
| 1/(t + a) | e**(a*s)*E1(a*s), Re(s) > 0 (a > 0) |
| 1/(t + a)**2 | 1/a - s*e**(a*s)*E1(a*s), Re(s) > 0 (a > 0) |
| 1/sqrt(t + a) | sqrt(pi/s)*e**(a*s)*erfc(sqrt(a*s)), Re(s) > 0 (a > 0) |
| 1/(t**2 + a**2) | (Ci(a*s)*sin(a*s) - si(a*s)*cos(a*s))/a, Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2) |
| t/(t**2 + a**2) | -Ci(a*s)*cos(a*s) - si(a*s)*sin(a*s), Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2) |
| ln(t**2 + a**2) | (2/s)*(ln(a) - cos(a*s)*Ci(a*s) - sin(a*s)*si(a*s)), Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2) |
| 1/(1 + e**t) | (psi((s + 2)/2) - psi((s + 1)/2))/2, Re(s) > -1 |
| 1/(1 + e**(-t)) | (psi((s + 1)/2) - psi(s/2))/2, Re(s) > 0 |
| t/(e**t - 1) | psi_1(s + 1), Re(s) > -1 (psi1 = trigamma function) |
| **Square-root arguments (continued)** | |
| cosh(2*sqrt(a*t))/sqrt(pi*t) | e**(a/s)/sqrt(s), Re(s) > 0 (a > 0) |
| cos(2*sqrt(a*t))/sqrt(pi*t) | e**(-a/s)/sqrt(s), Re(s) > 0 (a > 0) |
| sinh(2*sqrt(a*t))/sqrt(pi*a) | e**(a/s)/s**(3/2), Re(s) > 0 (a > 0) |
| sinh(a*sqrt(t)) | sqrt(pi)*a*e**(a**2/(4*s))/(2*s**(3/2)), Re(s) > 0 (a real) |
| e**(-a*sqrt(t)) | 1/s - a*sqrt(pi)*e**(a**2/(4*s))*erfc(a/(2*sqrt(s)))/(2*s**(3/2)), Re(s) > 0 (a >= 0) |
| J_0(a*sqrt(t)) | e**(-a**2/(4*s))/s, Re(s) > 0 (a real) |
| I_0(a*sqrt(t)) | e**(a**2/(4*s))/s, Re(s) > 0 (a real) |
| t*e**(-a*t**2) | 1/(2*a) - (s/(4*a))*sqrt(pi/a)*e**(s**2/(4*a))*erfc(s/(2*sqrt(a))), all s (a > 0) |
| **Probability densities and Laplace-Stieltjes transforms (E[e**(-s*X)] = integral f_X(t) e**(-s*t) dt)** | |
| Erlang(k, lam) PDF lam**k*t**(k-1)*e**(-lam*t)/(k-1)! | (lam/(s + lam))**k, Re(s) > -lam (k integer >= 1) |
| Hypoexponential (two stages, rates a != b) PDF a*b*(e**(-a*t) - e**(-b*t))/(b - a) | a*b/((s + a)*(s + b)), Re(s) > -min(a, b) |
| Hyperexponential (two phases) PDF q*a*e**(-a*t) + (1 - q)*b*e**(-b*t) | q*a/(s + a) + (1 - q)*b/(s + b), Re(s) > -min(a, b) (0 <= q <= 1) |
| Chi-square(k) PDF t**(k/2 - 1)*e**(-t/2)/(2**(k/2)*Gamma(k/2)) | (1 + 2*s)**(-k/2), Re(s) > -1/2 (k > 0) |
| Inverse Gaussian(mu, lam) PDF sqrt(lam/(2*pi*t**3))*e**(-lam*(t - mu)**2/(2*mu**2*t)) | e**((lam/mu)*(1 - sqrt(1 + 2*mu**2*s/lam))), Re(s) > -lam/(2*mu**2) (mu, lam > 0) |
| Levy(c) PDF sqrt(c/(2*pi))*t**(-3/2)*e**(-c/(2*t)) | e**(-sqrt(2*c*s)), Re(s) >= 0 (c > 0; stable law of index 1/2) |
| Beta(alpha, beta) PDF t**(alpha - 1)*(1 - t)**(beta - 1)/B(alpha, beta) on (0, 1) | 1F1(alpha; alpha + beta; -s), all s |
| M/M/1 busy period density (arrival lam, service mu) e**(-(lam + mu)*t)*I_1(2*sqrt(lam*mu)*t)/(t*sqrt(lam/mu)) | (s + lam + mu - sqrt((s + lam + mu)**2 - 4*lam*mu))/(2*lam), Re(s) > -(sqrt(lam) - sqrt(mu))**2 (busy-period LST B(s); checked numerically with lam = 0.7, mu = 1.3) |
| M/M/1 sojourn-time density (mu - lam)*e**(-(mu - lam)*t) | (mu - lam)/(s + mu - lam), Re(s) > -(mu - lam) (lam < mu; checked with mu = 1.3, lam = 0.7) |
| Shifted exponential PDF lam*e**(-lam*(t - d))*H(t - d) | lam*e**(-d*s)/(s + lam), Re(s) > -lam (shift d >= 0; checked with d = 0.9) |
| Gamma(2, 1/b) PDF t*e**(-t/b)/b**2 | 1/(1 + b*s)**2, Re(s) > -1/b |
| Mixture of Erlang-1 and Erlang-2 (weights q, 1 - q, rate lam) | q*lam/(s + lam) + (1 - q)*lam**2/(s + lam)**2, Re(s) > -lam |
| Uniform(0, 1) PDF | (1 - e**(-s))/s, all s |
| Triangular(0, c, 2c) PDF | ((1 - e**(-c*s))/(c*s))**2, all s (c > 0; equals the LST of the sum of two independent Uniform(0, c)) |
| **Additional inversions of special-function and hyperbolic-type transforms** | |
| I_nu(a*t)/t | (s - sqrt(s**2 - a**2))**nu/(nu*a**nu), Re(s) > a (nu > 0, a > 0) |
| a*J_1(a*t)/t | sqrt(s**2 + a**2) - s, Re(s) > 0 (a > 0) |
| Ein(a*t) = gamma_E + ln(a*t) + E1(a*t) | ln(1 + a/s)/s, Re(s) > 0 (a > 0; Ein(x) = integral(0..x) (1 - e**(-u))/u du) |
| 2*(cos(b*t) - cos(a*t))/t | ln((s**2 + a**2)/(s**2 + b**2)), Re(s) > 0 (a, b real) |
| 2*floor((t/a + 1)/2) | 1/(s*sinh(a*s)), Re(s) > 0 (a > 0; 1/sinh(a*s) = 2*sum_(n>=0) e**(-(2*n+1)*a*s)) |
| 2*(floor((t/a + 1)/2) % 2) | 1/(s*cosh(a*s)), Re(s) > 0 (a > 0; equals 2 on (a, 3*a), 0 on (3*a, 5*a), 2 on (5*a, 7*a), ...) |
| e**(a*b + b**2*t)*erfc(a/(2*sqrt(t)) + b*sqrt(t)) | e**(-a*sqrt(s))/(sqrt(s)*(sqrt(s) + b)), Re(s) > 0 (a >= 0, b >= 0) |
| e**(-a**2/(4*t))/sqrt(pi*t) - b*e**(a*b + b**2*t)*erfc(a/(2*sqrt(t)) + b*sqrt(t)) | e**(-a*sqrt(s))/(sqrt(s) + b), Re(s) > 0 (a >= 0, b >= 0) |
| t**(mu + nu - 1)*e**(-a*t)*1F1(nu; mu + nu; (a - b)*t)/Gamma(mu + nu) | (s + a)**(-mu)*(s + b)**(-nu), Re(s) > -min(a, b) (mu, nu > 0) |
| e**(-(a + b)*t/2)*I_0((a - b)*t/2) | 1/sqrt((s + a)*(s + b)), Re(s) > -min(a, b) |
| **Partial fractions with distinct real poles** | |
| ((c - a)*e**(-a*t) - (c - b)*e**(-b*t))/(b - a) | (s + c)/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b) |
| -a*e**(-a*t)/((b - a)*(c - a)) - b*e**(-b*t)/((a - b)*(c - b)) - c*e**(-c*t)/((a - c)*(b - c)) | s/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct) |
| a**2*e**(-a*t)/((b - a)*(c - a)) + b**2*e**(-b*t)/((a - b)*(c - b)) + c**2*e**(-c*t)/((a - c)*(b - c)) | s**2/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct) |
| 1/(a*b) + e**(-a*t)/(a*(a - b)) + e**(-b*t)/(b*(b - a)) | 1/(s*(s + a)*(s + b)), Re(s) > max(0, -a, -b) (a != b, a, b != 0) |
| 1/(a*b*c) - e**(-a*t)/(a*(b - a)*(c - a)) - e**(-b*t)/(b*(a - b)*(c - b)) - e**(-c*t)/(c*(a - c)*(b - c)) | 1/(s*(s + a)*(s + b)*(s + c)), Re(s) > 0 (a, b, c distinct and positive) |
| **Partial fractions with repeated real poles** | |
| e**(-b*t)/(b - a)**2 + e**(-a*t)*(t/(b - a) - 1/(b - a)**2) | 1/((s + a)**2*(s + b)), Re(s) > -min(a, b) (a != b) |
| e**(-a*t)*((1 - a*t)/(b - a) + a/(b - a)**2) - b*e**(-b*t)/(a - b)**2 | s/((s + a)**2*(s + b)), Re(s) > -min(a, b) (a != b) |
| (a**2*t**2/2 - a*t + 1 - e**(-a*t))/a**3 | 1/(s**3*(s + a)), Re(s) > max(0, -a) |
| (1 - e**(-a*t)*(1 + a*t + (a*t)**2/2))/a**3 | 1/(s*(s + a)**3), Re(s) > max(0, -a) |
| e**(-a*t)*(1 - 2*a*t + (a*t)**2/2) | s**2/(s + a)**3, Re(s) > -a |
| e**(-a*t)*(t - a*t**2/2) | s/(s + a)**3, Re(s) > -a |
| t**3*e**(-a*t)/6 | 1/(s + a)**4, Re(s) > -a |
| **Partial fractions with irreducible quadratic factors** | |
| e**(-p*t)*sin(sqrt(q - p**2)*t)/sqrt(q - p**2) | 1/(s**2 + 2*p*s + q), Re(s) > -p (q > p**2; poles -p +- i*sqrt(q - p**2)) |
| e**(-p*t)*sinh(sqrt(p**2 - q)*t)/sqrt(p**2 - q) | 1/(s**2 + 2*p*s + q), Re(s) > -p + sqrt(p**2 - q) (p**2 > q, two real poles) |
| t*e**(-p*t) | 1/(s**2 + 2*p*s + p**2), Re(s) > -p (p**2 = q, double real pole) |
| e**(-p*t)*(2*cos(sqrt(q - p**2)*t) + ((3 - 2*p)/sqrt(q - p**2))*sin(sqrt(q - p**2)*t)) | (2*s + 3)/(s**2 + 2*p*s + q), Re(s) > -p (A*s + B form with A = 2, B = 3; q > p**2) |
| (e**(-a*t) - cos(w*t) + (a/w)*sin(w*t))/(a**2 + w**2) | 1/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a) |
| (-a*e**(-a*t) + a*cos(w*t) + w*sin(w*t))/(a**2 + w**2) | s/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a) |
| (a*sin(a*t) - b*sin(b*t))/(a**2 - b**2) | s**2/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b) |
| (sin(a*t)/a - sin(b*t)/b)/(b**2 - a**2) | 1/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b, a, b > 0) |
| (1 - cos(w*t))/w**2 | 1/(s*(s**2 + w**2)), Re(s) > 0 |
| (sin(w*t) - w*t*cos(w*t))/(2*w**3) | 1/(s**2 + w**2)**2, Re(s) > 0 |
| (3*sin(w*t) - 3*w*t*cos(w*t) - w**2*t**2*sin(w*t))/(8*w**5) | 1/(s**2 + w**2)**3, Re(s) > 0 |
| **Rational functions with exponential delays** | |
| e**(-a*(t - T))*H(t - T) | e**(-T*s)/(s + a), Re(s) > -a (T >= 0) |
| (1 - e**(-a*(t - T)))/a*H(t - T) | e**(-T*s)/(s*(s + a)), Re(s) > max(0, -a) (T >= 0) |
| sin(w*(t - T))/w*H(t - T) | e**(-T*s)/(s**2 + w**2), Re(s) > 0 (T >= 0) |
| sum_(n=0..floor(t/T)) 1 = floor(t/T) + 1 | 1/(s*(1 - e**(-s*T))), Re(s) > 0 (T > 0; staircase) |
| sum_(n=0..floor(t/T)) e**(-a*(t - n*T)) | 1/((s + a)*(1 - e**(-s*T))), Re(s) > 0 (T > 0) |
| sum_(k=0..floor(t/a)) (-b)**k*(t - k*a)**k/k! | 1/(s + b*e**(-a*s)), Re(s) > s_0 where s_0 is the largest real part of the roots of s + b*e**(-a*s) = 0 (delay-differential resolvent) |
| sum_(k=0..floor(t)) (t - k)**k*e**(-(t - k))/k! | 1/(s + 1 - e**(-s)), Re(s) > 0 (resolvent of y' + y = y(t - 1)) |
| J_0(a*(t - T))*H(t - T) | e**(-T*s)/sqrt(s**2 + a**2), Re(s) > 0 (T >= 0) |
| **Branch-cut and fractional-power functions** | |
| e**(-a*t)/sqrt(pi*t) | 1/sqrt(s + a), Re(s) > -a |
| e**(-a*t/2)*I_0(a*t/2) | 1/sqrt(s*(s + a)), Re(s) > 0 (a > 0) |
| (e**(-b*t) - e**(-a*t))/(2*sqrt(pi)*t**(3/2)) | sqrt(s + a) - sqrt(s + b), Re(s) > -min(a, b) |
| sqrt(a/t)*J_1(2*sqrt(a*t)) | 1 - e**(-a/s), Re(s) > 0 (a > 0; so L**(-1){e**(-a/s)} = delta(t) - sqrt(a/t)*J_1(2*sqrt(a*t))) |
| t**p*E_(1,p + 1)(a*t) | s**(-p)/(s - a), Re(s) > max(0, a) (p > -1; E_(1,p+1) Mittag-Leffler) |
| t*J_1(a*t)/a | 1/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0) |
| **System responses (time-domain inverses of standard transfer functions)** | |
| 1 - e**(-t/tau) | 1/(s*(tau*s + 1)), Re(s) > 0 (tau > 0; first-order step response) |
| t - tau*(1 - e**(-t/tau)) | 1/(s**2*(tau*s + 1)), Re(s) > 0 (tau > 0; first-order ramp response) |
| e**(-t/tau)/tau | 1/(tau*s + 1), Re(s) > -1/tau (tau > 0; first-order impulse response) |
| t**(n - 1)*e**(-t/tau)/((n - 1)!*tau**n) | 1/(tau*s + 1)**n, Re(s) > -1/tau (n identical lags in series, n integer >= 1) |
| 1 - (tau*e**(-t/tau) - 0.4*e**(-t/0.4))/(tau - 0.4) | 1/(s*(tau*s + 1)*(0.4*s + 1)), Re(s) > 0 (two distinct lags, tau != 0.4; step response) |
| 1 + (a - 1)*e**(-t/T) | (1 + a*T*s)/(s*(1 + T*s)), Re(s) > 0 (lead or lag compensator step response; initial value a, final value 1) |
| 1 - 2*e**(-t/T) | (1 - T*s)/(s*(1 + T*s)), Re(s) > 0 (non-minimum-phase step response: starts at -1, ends at +1) |
| 1 - 2*e**(-2*t/T) | (1 - T*s/2)/(s*(1 + T*s/2)), Re(s) > 0 (step response of the first-order Pade approximation of a delay T; undershoot -1 at t = 0+) |
| e**(-zeta*wn*t)*(cos(wn*sqrt(1 - zeta**2)*t) - zeta/sqrt(1 - zeta**2)*sin(wn*sqrt(1 - zeta**2)*t)) | s/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn (0 < zeta < 1; band-pass numerator s) |
| (w*e**(-a*t) - w*cos(w*t) + a*sin(w*t))/(a**2 + w**2) | w/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a) (first-order system driven by sin(w*t): transient e**(-a*t) plus steady state) |
| K*(1 - e**(-t/tau)) | K/(s*(tau*s + 1)), Re(s) > 0 (DC-motor speed step response with gain K) |


==================== LAPLACE FOUNDATIONS, EXISTENCE, UNIQUENESS, AND TAUBERIAN THEORY ====================

Definitions, Convergence, and Analyticity:

One-Sided Laplace Definition: L{f}(s) = integral(0-..inf) f(t)*e**(-s*t) dt = lim_(R->inf) integral(0-..R) f(t)*e**(-s*t) dt, s = sigma + i*w (lower limit 0- keeps impulses at the origin)
Two-Sided Laplace Definition: B{f}(s) = integral(-inf..inf) f(t)*e**(-s*t) dt = L{f(t)*H(t)}(s) + L{f(-t)*H(t)}(-s), defined only on a vertical strip sigma_1 < Re(s) < sigma_2 (the strip may be empty)
Abscissa Of Convergence: sigma_c = inf{Re(s): integral(0..inf) f(t)*e**(-s*t) dt converges}; the integral converges for Re(s) > sigma_c and diverges for Re(s) < sigma_c (behaviour on the line Re(s) = sigma_c varies)
Abscissa Of Absolute Convergence: sigma_a = inf{Re(s): integral(0..inf) abs(f(t))*e**(-Re(s)*t) dt < inf}; always sigma_c <= sigma_a
Nonnegative Functions: if f(t) >= 0 then sigma_c = sigma_a and F(sigma) is real, positive, decreasing and convex for real sigma > sigma_c
Landau Pringsheim Theorem: if f(t) >= 0 and sigma_c is finite then s = sigma_c is a singular point of F(s) (F cannot be continued analytically to a neighbourhood of sigma_c)
Existence Theorem: f piecewise continuous on every [0, R] with abs(f(t)) <= M*e**(sigma_0*t) for t >= T -> L{f}(s) exists (absolutely) for Re(s) > sigma_0
Exponential Order Definition: f is of exponential order sigma_0 if limsup_(t->inf) ln(abs(f(t)))/t = sigma_0 (inf of admissible growth rates); then sigma_a <= sigma_0
Sufficient But Not Necessary: exponential order is sufficient not necessary: f(t) = 2*t*e**(t**2)*cos(e**(t**2)) = d/dt sin(e**(t**2)) is not of exponential order, yet L{f}(s) = s*L{sin(e**(t**2))}(s) - sin(1) exists for Re(s) > 0
Non-Existence Examples: e**(t**2), e**(e**t) and 1/t have no Laplace transform (divergent for every real s, or non-integrable at t = 0); t**(-1/2) and ln(t) do have one
Analyticity: F(s) is holomorphic in the open half-plane Re(s) > sigma_c and F^(n)(s) = integral(0..inf) (-t)**n * f(t) * e**(-s*t) dt for Re(s) > sigma_c
Decay At Infinity: if f is locally integrable and the integral converges absolutely at some s_0 then F(s) -> 0 as Re(s) -> +inf uniformly in Im(s) (fails for f = delta(t), where F = 1)
Boundedness On Vertical Lines: for Re(s) = sigma > sigma_a, abs(F(sigma + i*w)) <= integral(0..inf) abs(f(t))*e**(-sigma*t) dt = F_abs(sigma)
Riemann Lebesgue For Laplace: if integral(0..inf) abs(f(t))*e**(-sigma*t) dt < inf then F(sigma + i*w) -> 0 as abs(w) -> inf (no decay in w if f has a delta component)
Uniqueness Theorem (Lerch): if f, g are locally integrable of exponential order and L{f}(s_n) = L{g}(s_n) at s_n = s_0 + n*h (n = 0, 1, 2, ..., h > 0) then f = g almost everywhere on [0, inf); if f, g are continuous, f = g everywhere
Identity Theorem For Transforms: F holomorphic on Re(s) > sigma_c; F = G on a set with an accumulation point in the half-plane -> F = G on the half-plane, so values on any real interval determine the transform
Null Functions: f = g almost everywhere (e.g. differing at countably many points) gives the same Laplace transform; uniqueness is only modulo null functions
Real Line Determination: knowing L{f}(s) for all real s > sigma_0 determines f (a.e.) because F extends holomorphically to Re(s) > sigma_0 and Bromwich inversion applies
Initial Value Theorem Conditions: if f is continuous at 0+ with f(0+) finite and f' has a Laplace transform then f(0+) = lim_(s->inf, s real) s*F(s); if f contains delta(t) the limit is infinite
Initial Value Of Derivative: f'(0+) = lim_(s->inf) s*(s*F(s) - f(0+)) provided f' is of exponential order and f'(0+) exists
Initial Value Singular Behaviour: if f(t) ~ c*t**p as t -> 0+ (p > -1) then F(s) ~ c*Gamma(p + 1)/s**(p+1) as s -> +inf (Watson/Abelian form of the initial value theorem)
Final Value Theorem Conditions: if s*F(s) is analytic on Re(s) >= 0 (all poles of F in the open left half-plane except at most a simple pole at s = 0) then lim_(t->inf) f(t) = lim_(s->0+) s*F(s)
Final Value Failure Imaginary Poles: f(t) = sin(t) has s*F(s) = s/(s**2 + 1) -> 0 as s -> 0 but sin(t) has no limit as t -> inf (poles on the imaginary axis violate the hypothesis)
Final Value Failure Right Poles: f(t) = e**t has s*F(s) = s/(s - 1) -> 0 as s -> 0+ yet f(t) -> inf (pole in the right half-plane)
Abelian Final Value: if lim_(t->inf) f(t) = L exists then lim_(s->0+) s*F(s) = L (Abelian direction; the converse needs a Tauberian condition)
Cesaro Mean Version: if (1/T)*integral(0..T) f(t) dt -> L as T -> inf then s*F(s) -> L as s -> 0+ (Abelian theorem for mean values)
Value At Zero Of Integral: lim_(s->0+) F(s) = integral(0..inf) f(t) dt whenever the improper integral converges (Abel's theorem for Laplace integrals)
Moments From Transform: integral(0..inf) t**n * f(t) dt = (-1)**n * F^(n)(0) when the moment exists and F is n times differentiable at 0 from the right
Bilateral ROC Is A Strip: the region of convergence of B{f} is a vertical strip (possibly a half-plane, the whole plane, or empty) and contains no singularity of B{f}
Bilateral Right-Sided Signal: f(t) = 0 for t < t_0 -> ROC is a right half-plane Re(s) > sigma_1 (or empty)
Bilateral Left-Sided Signal: f(t) = 0 for t > t_0 -> ROC is a left half-plane Re(s) < sigma_2 (or empty)
Bilateral Finite Duration: f supported on [t_1, t_2] and integrable -> B{f}(s) is entire (ROC = whole plane)
Bilateral Needs ROC: the pair (B{f}(s), ROC) determines f: e**(-t)*H(t) and -e**(-t)*H(-t) both have B = 1/(s + 1), with ROC Re(s) > -1 and Re(s) < -1 respectively
Bilateral Strip Example: B{e**(-abs(t))}(s) = 1/(1 + s) + 1/(1 - s) = 2/(1 - s**2) for -1 < Re(s) < 1 (right-sided part needs Re(s) > -1, left-sided part needs Re(s) < 1)
Stable Causal Systems: for a causal f with sigma_a < 0 the Fourier transform equals F(i*w); if sigma_a = 0 only a generalised (distributional) Fourier transform exists, e.g. F{H(t)}(w) = pi*delta(w) + 1/(i*w) while L{H}(s) = 1/s
Laplace To Fourier Rule: F{f}(w) = L{f}(s = i*w) exactly when f is causal, absolutely integrable (sigma_a < 0); otherwise one takes the boundary value lim_(sigma->0+) L{f}(sigma + i*w) in the sense of distributions
Mellin Via Bilateral Laplace: M{f}(z) = integral(0..inf) t**(z-1) f(t) dt = B{f(e**(-x))}(z)
Laplace Of Composition With Exponential: L{f(e**(-t))}(s) = integral(0..1) u**(s-1) f(u) du, the Mellin transform restricted to (0, 1)
Mellin Transform Of A Laplace Transform: integral(0..inf) s**(z-1) F(s) ds = Gamma(z) * integral(0..inf) t**(-z) f(t) dt = Gamma(z) * M{f}(1 - z), 0 < Re(z) < 1 (when both integrals converge)
Parseval Goldstein: integral(0..inf) F(s) g(s) ds = integral(0..inf) f(t) G(t) dt for f, g with transforms F, G (Fubini on e**(-s*t))
Stieltjes As Iterated Laplace: S{f}(x) = integral(0..inf) f(t)/(x + t) dt = L{L{f}}(x), because 1/(x + t) = integral(0..inf) e**(-u*(x + t)) du
Hankel Link: integral(0..inf) e**(-s*r) J_0(k*r) dr = 1/sqrt(s**2 + k**2) and integral(0..inf) e**(-s*r) J_0(k*r) r dr = s/(s**2 + k**2)**(3/2) (Laplace in the radial variable of the Hankel kernel)
Borel Transform Link: a formal series sum_(n>=0) a_n z**n has Borel sum (1/z) * integral(0..inf) e**(-t/z) * B(t) dt with B(t) = sum_(n>=0) a_n t**n/n! (a Laplace transform of the Borel transform B)
Z-Transform Link: L{sum_(n>=0) x[n]*delta(t - n*T)}(s) = sum_(n>=0) x[n]*e**(-n*s*T) = X(z)|_(z = e**(s*T)), mapping the left half s-plane to the unit disc abs(z) < 1
Pole Map s To z: a continuous pole at s = p becomes the discrete pole z = e**(p*T) under impulse-invariant sampling; stability (Re(p) < 0) <-> abs(z) < 1
Carlson Theorem: if g is holomorphic for Re(z) >= 0, abs(g(z)) <= C*e**(tau*abs(z)) and abs(g(i*y)) <= C*e**(c*abs(y)) with c < pi, and g(n) = 0 for n = 0, 1, 2, ..., then g == 0 (the uniqueness principle behind continuation of Mellin and Laplace interpolation)
Laplace Stieltjes Transform: for a function A of bounded variation, L-S{A}(s) = integral(0-..inf) e**(-s*t) dA(t); L-S of a positive measure mu on [0, inf) is the Laplace transform of mu
Laplace Transform Of A Measure: (L mu)(s) = integral(0..inf) e**(-s*t) mu(dt), finite for Re(s) > sigma_c(mu); L mu determines mu uniquely (the measure version of Lerch's theorem)
Completely Monotone Function: phi on (0, inf) with (-1)**n * phi^(n)(s) >= 0 for all n >= 0 and s > 0
Bernstein Widder Theorem: phi is completely monotone on (0, inf) iff phi(s) = integral(0..inf) e**(-s*t) mu(dt) for a unique positive measure mu on [0, inf); phi(0+) = mu([0, inf))
Hausdorff Bernstein Widder Link: moments m_n = integral(0..1) x**n nu(dx) with x = e**(-t) give m_n = (L mu)(n); completely monotone sequences correspond to Laplace transforms of measures at the integers
Bernstein Function: phi(s) = a + b*s + integral(0..inf) (1 - e**(-s*t)) nu(dt) with a, b >= 0 and a Levy measure nu with integral min(1, t) nu(dt) < inf (Levy-Khintchine form); phi' is completely monotone
Composition Rule: if f is completely monotone and phi is a Bernstein function then f(phi(s)) is completely monotone; the exponential e**(-t*phi(s)) is the Laplace transform of a subordinator
Stieltjes Function: S(s) = a/s + b + integral(0..inf) mu(dt)/(s + t); holomorphic on C minus (-inf, 0], maps the upper half-plane to the lower half-plane, and is completely monotone on (0, inf)
Stieltjes Function Characterisation: S is a Stieltjes function iff S is holomorphic on C minus (-inf, 0], Im(S(s)) <= 0 for Im(s) > 0, and S(s) >= 0 for s > 0; equivalently S is the iterated Laplace transform L{L{mu}} of a positive measure, i.e. the Laplace transform of a completely monotone function
Logarithmically Convex Property: for f >= 0, ln F(sigma) is a convex function of real sigma > sigma_c (Cauchy-Schwarz), hence F(sigma)*F(sigma') >= F((sigma + sigma')/2)**2
Moment Generating Function Relation: M_X(u) = E[e**(u*X)] = L-S{P(X <= t)}(-u); for X >= 0 the Laplace-Stieltjes transform E[e**(-s*X)] is finite for all Re(s) >= 0
Cumulant Generating Function: K(u) = ln M_X(u); the n-th cumulant is kappa_n = (-1)**n * d^n/ds^n ln E[e**(-s*X)] at s = 0
Moments From LST: E[X**n] = (-1)**n * d^n/ds^n E[e**(-s*X)] at s = 0 (when finite); E[X] = -F'(0), Var(X) = (ln F)''(0)
Laplace Of Sum Of Independent Variables: E[e**(-s*(X + Y))] = E[e**(-s*X)] * E[e**(-s*Y)] (product of LSTs); the PDF of X + Y is the convolution of the PDFs
Random Sum Of Variables: S = X_1 + ... + X_N with N independent of the iid X_i and LST phi(s): E[e**(-s*S)] = G_N(phi(s)), G_N the probability generating function of N

Properties And Operational Rules (Extended):

Scaling With Shift: L{f(a*t - b)*H(a*t - b)}(s) = (1/a) * e**(-b*s/a) * F(s/a) (a > 0, b >= 0)
Non-Causal Shift To The Left: L{f(t + a)}(s) = e**(a*s) * (F(s) - integral(0..a) f(t)*e**(-s*t) dt) (a > 0)
Complex Frequency Shift: L{e**(-i*w*t) * f(t)}(s) = F(s + i*w); L{e**((a + i*w)*t) * f(t)}(s) = F(s - a - i*w)
Modulation Theorem Cosine: L{f(t)*cos(w*t)}(s) = (F(s - i*w) + F(s + i*w))/2
Modulation Theorem Sine: L{f(t)*sin(w*t)}(s) = (F(s - i*w) - F(s + i*w))/(2*i)
Hyperbolic Modulation: L{f(t)*cosh(a*t)}(s) = (F(s - a) + F(s + a))/2 and L{f(t)*sinh(a*t)}(s) = (F(s - a) - F(s + a))/2
Derivative With Jump Discontinuities: classical derivative of f with jumps at t_k > 0: L{f'}(s) = s*F(s) - f(0+) - sum_k (f(t_k+) - f(t_k-))*e**(-s*t_k); the distributional derivative adds sum_k (jump_k)*delta(t - t_k) and gives s*F(s) - f(0-)
Derivative Of Delayed Function: L{f'(t - a)*H(t - a)}(s) = e**(-a*s) * (s*F(s) - f(0+)) (a >= 0)
Derivatives Of Delta: L{delta^(n)(t - a)}(s) = s**n * e**(-a*s) (a >= 0, n >= 0)
Repeated Integration: L{integral(0..t) (t - u)**(n-1)/(n-1)! f(u) du}(s) = F(s)/s**n (Cauchy formula for the n-fold integral)
Repeated s-Integration (Division By t^n): L{f(t)/t**n}(s) = (1/(n-1)!) * integral(s..inf) (u - s)**(n-1) F(u) du when f(t)/t**n is integrable at 0
Division By t Condition: L{f(t)/t}(s) = integral(s..inf) F(u) du requires lim_(t->0+) f(t)/t to be finite (e.g. sin(t)/t); otherwise the integral diverges
Parameter Differentiation: L{d/da f(t, a)}(s) = d/da L{f(t, a)}(s) (Leibniz rule; e.g. d/da of 1/(s + a) = -1/(s + a)**2 gives L{t*e**(-a*t)} = 1/(s + a)**2)
Convolution Theorem Conditions: if integral(0..inf) abs(f)*e**(-sigma*t) dt and the same for g converge for sigma > sigma_0, then f*g has the same property and L{f*g} = F*G on Re(s) > sigma_0
Convolution Of Powers: t**(a-1) * t**(b-1) = B(a, b) * t**(a+b-1) (a, b > 0), matching Gamma(a)*Gamma(b)/s**(a+b) = B(a, b)*Gamma(a+b)/s**(a+b)
Duhamel Formula: L{d/dt integral(0..t) f(t - u) g(u) du}(s) = s*F(s)*G(s); the response to input g of a system with step response f(t) is f(0)*g(t) + integral(0..t) f'(t - u) g(u) du
Complex Convolution Conditions: L{f*g}(s) = (1/(2*pi*i)) integral(c-i*inf..c+i*inf) F(u) G(s - u) du with sigma_f < c < Re(s) - sigma_g
Plancherel Form: integral(0..inf) abs(f(t))**2 * e**(-2*sigma*t) dt = (1/(2*pi)) * integral(-inf..inf) abs(F(sigma + i*w))**2 dw (sigma > sigma_c)
Antiperiodic Function: f(t + T) = -f(t) -> L{f}(s) = (1/(1 + e**(-s*T))) * integral(0..T) f(t)*e**(-s*t) dt
Periodic Extension Of Window: if g is supported on [0, T] and f = sum_(n>=0) g(t - n*T) then L{f}(s) = L{g}(s)/(1 - e**(-s*T))
Periodic Function Times Exponential: if f has period T then L{e**(-a*t) f(t)}(s) = (1/(1 - e**(-(s+a)*T))) * integral(0..T) f(t)*e**(-(s+a)*t) dt
Transform Of Integral Of Periodic Function: if f is T-periodic with zero mean then the antiderivative g(t) = integral(0..t) f is T-periodic and L{g} = F(s)/s
Fractional Integral: L{I**alpha f}(s) = F(s)/s**alpha for alpha > 0, where I**alpha f(t) = (1/Gamma(alpha)) integral(0..t) (t - u)**(alpha-1) f(u) du
Fractional Derivative Of A Power: D**alpha t**p = Gamma(p + 1) * t**(p - alpha)/Gamma(p + 1 - alpha) (p > -1, Riemann-Liouville), consistent with s**alpha * Gamma(p + 1)/s**(p+1)
Riemann Liouville Derivative Low Order: for 0 < alpha < 1, L{D**alpha f}(s) = s**alpha * F(s) - (I**(1-alpha) f)(0+); the Caputo form is s**alpha * F(s) - s**(alpha - 1) * f(0+)
Caputo Relaxation Equation: C_D**alpha y = -lambda*y (0 < alpha <= 1), y(0) = y_0 -> Y(s) = y_0 * s**(alpha - 1)/(s**alpha + lambda), y(t) = y_0 * E_alpha(-lambda*t**alpha)
Delay Differential Equation Characteristic Equation: y'(t) = -b*y(t - a) -> s + b*e**(-a*s) = 0, solved by s_k = W_k(-a*b)/a (Lambert W branches); the DDE has infinitely many roots
Delay Equation Laplace Solution: y' = -b*y(t - a) with history y = phi on [-a, 0]: Y(s) = (phi(0) - b*e**(-a*s) * integral(-a..0) phi(u)*e**(-s*u) du)/(s + b*e**(-a*s))
Stability Of The Delay Equation: y' = -b*y(t - a) (b > 0) is asymptotically stable iff a*b < pi/2 (Hayes), with purely imaginary roots at a*b = pi/2
Lambert W Transform Note: W(t) grows like ln(t) - ln(ln(t)) so its Laplace transform exists for Re(s) > 0 but has no elementary closed form (series via Lagrange inversion: W(x) = sum_(n>=1) (-n)**(n-1) x**n/n!, abs(x) < 1/e)
Dirac Comb: L{sum_(n>=0) delta(t - n*T)}(s) = 1/(1 - e**(-s*T)), Re(s) > 0 (T > 0)
Alternating Dirac Comb: L{sum_(n>=0) (-1)**n * delta(t - n*T)}(s) = 1/(1 + e**(-s*T)), Re(s) > 0
Weighted Dirac Comb: L{sum_(n>=0) c**n * delta(t - n*T)}(s) = 1/(1 - c*e**(-s*T)), Re(s) > ln(abs(c))/T
Comb Derivative: L{sum_(n>=0) delta'(t - n*T)}(s) = s/(1 - e**(-s*T)), Re(s) > 0
Two-Sided Dirac Comb: B{sum_(n in Z) delta(t - n*T)}(s) = sum_(n in Z) e**(-n*s*T), which converges nowhere in the s-plane; only on s = i*w as the distribution (2*pi/T) sum_k delta(w - 2*pi*k/T)
Laplace Of The Gamma Function Kernel: L{t**(p-1) * e**(-t)}(s) = Gamma(p)/(s + 1)**p, and at s = 0 this is the Euler integral Gamma(p)
Euler Beta From Convolution: L{integral(0..t) u**(a-1) (t - u)**(b-1) du} = Gamma(a)*Gamma(b)/s**(a+b), hence the integral equals B(a, b)*t**(a+b-1)
Hurwitz Zeta Integral: L{t**(p-1)/(1 - e**(-t))}(s) = Gamma(p)*zeta(p, s) for Re(s) > 0, p > 1 (Hurwitz zeta); the Riemann zeta is the case s = 1: zeta(p) = (1/Gamma(p)) integral(0..inf) t**(p-1)/(e**t - 1) dt
Digamma Integral Representation: psi(s) = ln(s) + integral(0..inf) (1/t - 1/(1 - e**(-t))) e**(-s*t) dt, Re(s) > 0
Gamma Function Laplace Bridge: Gamma(s) = integral(0..inf) t**(s-1) e**(-t) dt is the Mellin transform of e**(-t) and also the value at u = 1 of the Laplace transform of t**(s-1)

==================== LAPLACE SOLUTION OF ODE, PDE, INTEGRAL, DELAY, AND FRACTIONAL PROBLEMS ====================

Worked Families For Ordinary And Integro-Differential Equations:

| problem (initial conditions at t = 0-) | Laplace-domain solution and inverse |
|---|---|
| **First- and second-order linear ODE** | |
| y' + a*y = f(t), y(0) = y_0 | Y(s) = (y_0 + F(s))/(s + a); y(t) = y_0*e**(-a*t) + integral(0..t) e**(-a*(t-u)) f(u) du |
| y' + a*y = H(t), y(0) = 0 | Y(s) = 1/(s*(s + a)); y(t) = (1 - e**(-a*t))/a |
| y' - a*y = e**(b*t), y(0) = 0 (b != a) | Y(s) = 1/((s - a)*(s - b)); y(t) = (e**(a*t) - e**(b*t))/(a - b) |
| y'' + w**2*y = f(t), y(0) = y_0, y'(0) = v_0 | Y(s) = (s*y_0 + v_0 + F(s))/(s**2 + w**2); y(t) = y_0*cos(w*t) + (v_0/w)*sin(w*t) + (1/w)*integral(0..t) sin(w*(t-u)) f(u) du |
| y'' - a**2*y = f(t), y(0) = y_0, y'(0) = v_0 | Y(s) = (s*y_0 + v_0 + F(s))/(s**2 - a**2); y(t) = y_0*cosh(a*t) + (v_0/a)*sinh(a*t) + (1/a)*integral(0..t) sinh(a*(t-u)) f(u) du |
| y'' + 2*a*y' + (a**2 + w**2)*y = 0, y(0) = y_0, y'(0) = v_0 | Y(s) = ((s + 2*a)*y_0 + v_0)/((s + a)**2 + w**2); y(t) = e**(-a*t)*(y_0*cos(w*t) + ((v_0 + a*y_0)/w)*sin(w*t)) |
| y'' + w**2*y = cos(w*t), y(0) = y'(0) = 0 (resonance) | Y(s) = s/(s**2 + w**2)**2; y(t) = t*sin(w*t)/(2*w), amplitude grows linearly |
| y'' + w**2*y = sin(w*t), y(0) = y'(0) = 0 (resonance) | Y(s) = w/(s**2 + w**2)**2; y(t) = (sin(w*t) - w*t*cos(w*t))/(2*w**2) |
| y'' + w_0**2*y = cos(w*t), y(0) = y'(0) = 0 (w != w_0, beats) | Y(s) = s/((s**2 + w_0**2)*(s**2 + w**2)); y(t) = (cos(w*t) - cos(w_0*t))/(w_0**2 - w**2) |
| y'' + 2*zeta*w_n*y' + w_n**2*y = w_n**2*H(t), zero IC (0 < zeta < 1) | Y(s) = w_n**2/(s*(s**2 + 2*zeta*w_n*s + w_n**2)); y(t) = 1 - e**(-zeta*w_n*t)*(cos(w_d*t) + (zeta*w_n/w_d)*sin(w_d*t)), w_d = w_n*sqrt(1 - zeta**2) |
| y''' - y = 0, y(0) = 1, y'(0) = y''(0) = 0 | Y(s) = s**2/(s**3 - 1); y(t) = (1/3)*(e**t + 2*e**(-t/2)*cos(sqrt(3)*t/2)) |
| y'''' - y = 0, y(0) = 1, y'(0) = y''(0) = y'''(0) = 0 | Y(s) = s**3/(s**4 - 1); y(t) = (cosh(t) + cos(t))/2 |
| y'' + y = delta(t - a), zero IC (a >= 0) | Y(s) = e**(-a*s)/(s**2 + 1); y(t) = sin(t - a)*H(t - a) |
| y'' + y = H(t - a) - H(t - b), zero IC (0 <= a < b) | Y(s) = (e**(-a*s) - e**(-b*s))/(s*(s**2 + 1)); y(t) = (1 - cos(t - a))*H(t - a) - (1 - cos(t - b))*H(t - b) |
| y' + y = sum_(n>=0) delta(t - n), y(0-) = 0 | Y(s) = 1/((s + 1)*(1 - e**(-s))); y(t) = sum_(n=0..floor(t)) e**(-(t - n)) = (1 - e**(-(floor(t) + 1)))/(1 - e**(-1))*e**(-(t - floor(t))) |
| y' + y = sin(t), y(0) = 0 | Y(s) = 1/((s + 1)*(s**2 + 1)); y(t) = (e**(-t) + sin(t) - cos(t))/2 |
| y'' + 3*y' + 2*y = e**(-t), zero IC | Y(s) = 1/((s + 1)**2*(s + 2)); y(t) = (t - 1)*e**(-t) + e**(-2*t) |
| **Variable coefficients** | |
| t*y'' + y' + t*y = 0, y(0) = 1 (Bessel of order 0) | -(s**2 + 1)*Y' - s*Y = 0, Y(s) = 1/sqrt(s**2 + 1); y(t) = J_0(t) |
| t*y'' + (1 - t)*y' + n*y = 0, y(0) = 1 (Laguerre) | y(t) = L_n(t), Y(s) = (s - 1)**n/s**(n+1), n integer >= 0 |
| t*y'' + 2*y' + t*y = 0, y(0) = y_0 (spherical Bessel j_0) | -(s**2 + 1)*Y' - y_0 = 0, Y(s) = y_0*atan(1/s); y(t) = y_0*sin(t)/t |
| y'' - t*y = 0 (Airy equation) | s**2*Y(s) - s*y(0) - y'(0) + Y'(s) = 0, first-order in s; Y(s) = e**(-s**3/3)*(C + integral (s*y(0) + y'(0))*e**(s**3/3) ds) |
| y'' + t*y' + y = 0 | Transform: s**2*Y - s*y(0) - y'(0) - (s*Y)' + Y = 0 (reduces to first order), e.g. y = e**(-t**2/2) solves it |
| **Systems, convolution and integral equations** | |
| x' = A*x + B*u, x(0) = x_0 | X(s) = (s*I - A)**(-1)*(x_0 + B*U(s)); x(t) = e**(t*A)*x_0 + integral(0..t) e**((t-u)*A) B u(u) du |
| x' = A*x, A = [[0, 1], [-w**2, 0]] | e**(t*A) = L**(-1){(s*I - A)**(-1)} = [[cos(w*t), sin(w*t)/w], [-w*sin(w*t), cos(w*t)]] |
| x' = A*x, A = [[a, 1], [0, a]] (Jordan block) | (s*I - A)**(-1) = [[1/(s - a), 1/(s - a)**2], [0, 1/(s - a)]]; e**(t*A) = e**(a*t)*[[1, t], [0, 1]] |
| Volterra equation of the second kind y(t) = f(t) + integral(0..t) k(t - u) y(u) du | Y(s) = F(s)/(1 - K(s)); resolvent kernel r with R(s) = K(s)/(1 - K(s)) and y = f + r*f |
| y(t) = 1 + integral(0..t) sin(t - u) y(u) du | Y(s) = (s**2 + 1)/s**3; y(t) = 1 + t**2/2 |
| Volterra equation of the first kind integral(0..t) k(t - u) y(u) du = f(t) | Y(s) = F(s)/K(s) (ill-posed when K(s) decays at infinity) |
| Abel equation integral(0..t) y(u)/sqrt(t - u) du = f(t) | Y(s) = sqrt(s)*F(s)/sqrt(pi); y(t) = (1/pi) d/dt integral(0..t) f(u)/sqrt(t - u) du |
| Generalised Abel integral(0..t) y(u)/(t - u)**alpha du = f(t), 0 < alpha < 1 | Y(s) = s**(1 - alpha)*F(s)/Gamma(1 - alpha); y(t) = (sin(pi*alpha)/pi) d/dt integral(0..t) f(u)/(t - u)**(1-alpha) du |
| y' + a*y + b*integral(0..t) y(u) du = f(t), y(0) = y_0 | Y(s) = s*(y_0 + F(s))/(s**2 + a*s + b) |
| Integro-differential y'(t) = -y(t) + integral(0..t) e**(-2*(t - u)) y(u) du, y(0) = 1 | Y(s) = 1/(s + 1 - 1/(s + 2)) = (s + 2)/(s**2 + 3*s + 1) |
| Renewal equation m(t) = G(t) + integral(0..t) m(t - u) dG(u) | M*(s) = G*(s)/(1 - G*(s)) (G* = Laplace-Stieltjes transform) |
| Volterra with power kernel y(t) = 1 - integral(0..t) y(u)/sqrt(t - u) du | Y(s) = 1/(s + sqrt(pi)*sqrt(s)) |
| **Delay, neutral and fractional ODE** | |
| y'(t) + y(t) = y(t - 1) + delta(t), y = 0 for t < 0 | Y(s) = 1/(s + 1 - e**(-s)); y(t) = sum_(k=0..floor(t)) (t - k)**k*e**(-(t - k))/k! |
| Caputo fractional relaxation C_D**alpha y + lambda*y = f, 0 < alpha <= 1 | Y(s) = (s**(alpha-1)*y_0 + F(s))/(s**alpha + lambda); y = y_0*E_alpha(-lambda*t**alpha) + integral(0..t) (t-u)**(alpha-1)*E_(alpha,alpha)(-lambda*(t-u)**alpha) f(u) du |
| Fractional oscillator C_D**alpha y + lambda*y = 0, 1 < alpha < 2, y(0) = y_0, y'(0) = v_0 | Y(s) = (s**(alpha-1)*y_0 + s**(alpha-2)*v_0)/(s**alpha + lambda); y = y_0*E_alpha(-lambda*t**alpha) + v_0*t*E_(alpha,2)(-lambda*t**alpha) |
| Bagley-Torvik type a*y'' + b*C_D**(3/2) y + c*y = f(t), zero IC | Y(s) = F(s)/(a*s**2 + b*s**(3/2) + c) |
| Fractional relaxation of order beta in the memory kernel y' = -integral(0..t) (t - u)**(beta-1)/Gamma(beta) y(u) du (0 < beta < 1) | s*Y - y_0 = -s**(-beta)*Y; Y(s) = y_0*s**(beta)/(s**(beta + 1) + 1) |

Worked Families For Partial Differential Equations (Laplace In Time):

| problem (u = u(x, t), zero initial data unless stated) | Laplace-domain solution U(x, s) and inverse |
|---|---|
| **Heat and diffusion** | |
| u_t = k*u_xx, x > 0, u(0, t) = u_0, u(x, 0) = 0 | U = u_0*e**(-x*sqrt(s/k))/s; u = u_0*erfc(x/(2*sqrt(k*t))) |
| u_t = k*u_xx, x > 0, u(0, t) = g(t), u(x, 0) = 0 | U = G(s)*e**(-x*sqrt(s/k)); u = integral(0..t) g(tau)*x*e**(-x**2/(4*k*(t - tau)))/(2*sqrt(pi*k)*(t - tau)**(3/2)) dtau |
| u_t = k*u_xx, x > 0, u_x(0, t) = -q (constant flux), u(x, 0) = 0 | U = q*sqrt(k)*e**(-x*sqrt(s/k))/s**(3/2); u = q*(2*sqrt(k*t/pi)*e**(-x**2/(4*k*t)) - x*erfc(x/(2*sqrt(k*t)))) |
| u_t = k*u_xx, x > 0, u(0, t) = 0, u(x, 0) = u_0 | U = (u_0/s)*(1 - e**(-x*sqrt(s/k))); u = u_0*erf(x/(2*sqrt(k*t))) |
| u_t = k*u_xx - lambda*u, x > 0, u(0, t) = u_0, u(x, 0) = 0 | U = u_0*e**(-x*sqrt((s + lambda)/k))/s (shift s -> s + lambda in the kernel) |
| u_t + v*u_x = k*u_xx (advection-diffusion), x > 0, u(0, t) = u_0, u(x, 0) = 0 | U = (u_0/s)*e**(x*(v - sqrt(v**2 + 4*k*s))/(2*k)) |
| u_t = k*u_xx, 0 < x < L, u(0, t) = u(L, t) = 0, u(x, 0) = u_0 | U = (u_0/s)*(1 - (sinh(q*(L - x)) + sinh(q*x))/sinh(q*L)), q = sqrt(s/k); u = (4*u_0/pi)*sum_(n odd) sin(n*pi*x/L)*e**(-k*n**2*pi**2*t/L**2)/n |
| u_t = k*u_xx, 0 < x < L, u(0, t) = u_1, u(L, t) = u_2, u(x, 0) = 0 | U = (u_1*sinh(q*(L - x)) + u_2*sinh(q*x))/(s*sinh(q*L)), q = sqrt(s/k) |
| Cylinder u_t = k*(u_rr + u_r/r), r < a, u(a, t) = 0, u(r, 0) = u_0 | U = (u_0/s)*(1 - I_0(r*q)/I_0(a*q)), q = sqrt(s/k); u = 2*u_0*sum_(n>=1) J_0(j_n*r/a)*e**(-k*j_n**2*t/a**2)/(j_n*J_1(j_n)), j_n zeros of J_0 |
| Sphere u_t = k*(u_rr + 2*u_r/r), r < a, u(a, t) = 0, u(r, 0) = u_0 | U = (u_0/s)*(1 - a*sinh(q*r)/(r*sinh(q*a))), q = sqrt(s/k); u = (2*a*u_0/(pi*r))*sum_(n>=1) ((-1)**(n+1)/n)*sin(n*pi*r/a)*e**(-k*n**2*pi**2*t/a**2) |
| Infinite line u_t = k*u_xx, u(x, 0) = delta(x) | U = e**(-abs(x)*sqrt(s/k))/(2*sqrt(k*s)); u = e**(-x**2/(4*k*t))/sqrt(4*pi*k*t) |
| Time-fractional diffusion D_t**alpha u = D*u_xx (Caputo, 0 < alpha <= 1), u(x, 0) = delta(x) | U = s**(alpha/2 - 1)*e**(-abs(x)*s**(alpha/2)/sqrt(D))/(2*sqrt(D)) (Mainardi M-Wright function in x) |
| **Waves, strings, and telegraph equations** | |
| u_tt = c**2*u_xx, x > 0, u(0, t) = g(t), u(x, 0) = u_t(x, 0) = 0 | U = G(s)*e**(-x*s/c); u = g(t - x/c)*H(t - x/c) |
| u_tt = c**2*u_xx, 0 < x < L, u(0, t) = 0, u(L, t) = g(t), zero ICs | U = G(s)*sinh(s*x/c)/sinh(s*L/c) = G(s)*sum_(k>=0) (e**(-s*((2*k+1)*L - x)/c) - e**(-s*((2*k+1)*L + x)/c)) |
| u_tt = c**2*u_xx, u(x, 0) = f(x), u_t(x, 0) = g(x) on the line | U = (1/(2*c*s))*integral(-inf..inf) (s*f(xi) + g(xi))*e**(-abs(x - xi)*s/c) d xi; u = (f(x - c*t) + f(x + c*t))/2 + (1/(2*c))*integral(x-c*t..x+c*t) g |
| Distortionless line u_tt + 2*a*u_t + a**2*u = c**2*u_xx, x > 0, u(0, t) = g(t) | U = G(s)*e**(-(s + a)*x/c); u = e**(-a*x/c)*g(t - x/c)*H(t - x/c) |
| Telegraph u_tt + 2*a*u_t = c**2*u_xx, x > 0, u(0, t) = delta(t) | U = e**(-(x/c)*sqrt(s**2 + 2*a*s)); u = e**(-a*t)*(delta(t - x/c) + (a*x/c)*I_1(a*sqrt(t**2 - x**2/c**2))/sqrt(t**2 - x**2/c**2)*H(t - x/c)) |
| Kernel identity L{a*k*I_1(a*sqrt(t**2 - k**2))/sqrt(t**2 - k**2)*H(t - k)}(s) | e**(-k*sqrt(s**2 - a**2)) - e**(-k*s), Re(s) > a (k > 0) |
| Klein-Gordon u_tt - c**2*u_xx + m**2*u = 0, x > 0, u(0, t) = g(t) | U = G(s)*e**(-(x/c)*sqrt(s**2 + m**2)); kernel delta(t - x/c) - (m*x/c)*J_1(m*sqrt(t**2 - x**2/c**2))/sqrt(t**2 - x**2/c**2)*H(t - x/c) |
| Longitudinal impact on a semi-infinite bar: u_tt = c**2*u_xx, u_x(0, t) = -P/(E*A)*H(t) | U = (c*P/(E*A))*e**(-x*s/c)/s**2; u = (c*P/(E*A))*(t - x/c)*H(t - x/c) |
| **Elliptic and mixed problems (Laplace in t, transform in x or r)** | |
| Heat equation u_t = k*u_xx with u(x, 0) = u_0 (Laplace in t only) | Laplace in t converts u_t to s*U, leaving the Helmholtz equation U_xx - (s/k)*U = -u_0/k; modified Bessel I_nu, K_nu in radial geometry |

==================== TRANSFER FUNCTIONS, CONTROL, CIRCUITS, AND STOCHASTIC SYSTEMS ====================

Transfer Functions, Stability, And Control Rules:

Transfer Function Definition: G(s) = Y(s)/U(s) with zero initial conditions; for x' = A*x + B*u, y = C*x + D*u, G(s) = C*(s*I - A)**(-1)*B + D and the impulse response is g(t) = C*e**(t*A)*B*H(t) + D*delta(t)
Poles And Zeros: poles are the roots of the denominator of G (eigenvalues of A for a minimal realisation), zeros are the roots of the numerator (invariant zeros of (A, B, C, D))
BIBO Stability: a proper rational G is BIBO stable iff all poles lie in the open left half-plane iff g is absolutely integrable (g in L1)
Internal Stability: x' = A*x is asymptotically stable iff Re(lambda_i(A)) < 0 for all i, equivalently the resolvent (s*I - A)**(-1) is analytic on Re(s) >= 0
Marginal Stability: simple poles on the imaginary axis (no right-half-plane poles) give bounded but non-decaying impulse response (e.g. 1/(s**2 + w**2)); repeated imaginary poles give unbounded response (e.g. 1/(s**2 + w**2)**2)
Routh Hurwitz Quadratic: s**2 + a_1*s + a_0 has both roots in the open LHP iff a_1 > 0 and a_0 > 0
Routh Hurwitz Cubic: s**3 + a_2*s**2 + a_1*s + a_0 is Hurwitz iff a_2, a_1, a_0 > 0 and a_2*a_1 > a_0
Routh Hurwitz Quartic: s**4 + a_3*s**3 + a_2*s**2 + a_1*s + a_0 is Hurwitz iff all a_i > 0, a_3*a_2 > a_1 and a_3*a_2*a_1 > a_1**2 + a_3**2*a_0
Routh Array Rule: the number of sign changes in the first column of the Routh array equals the number of roots in the open right half-plane (regular case, no zero in the first column)
Hurwitz Determinants: p(s) = a_0*s**n + a_1*s**(n-1) + ... with a_0 > 0 is Hurwitz iff all leading principal minors Delta_1, ..., Delta_n of the Hurwitz matrix are positive
Necessary Condition: a Hurwitz polynomial has all coefficients of the same sign and none vanishing (necessary, sufficient only for degree <= 2)
Nyquist Criterion: with P open-loop poles in the open RHP and N clockwise encirclements of -1 by L(i*w), -inf < w < inf (with indentations), the number of closed-loop RHP poles is Z = N + P; stable iff N = -P
Bode Gain Phase Relation: for a minimum-phase G, phase(w_0) = (1/pi) * integral(-inf..inf) (d ln abs(G)/du) * ln(coth(abs(u)/2)) du with u = ln(w/w_0), so the phase is determined by the gain slope (about -90 degrees per -20 dB/decade)
Kramers Kronig Relations: for causal stable G, Re G(w_0) = G(inf) + (2/pi) * P integral(0..inf) w*Im G(w)/(w**2 - w_0**2) dw and Im G(w_0) = -(2*w_0/pi) * P integral(0..inf) (Re G(w) - G(inf))/(w**2 - w_0**2) dw
Minimum Phase System: all poles and zeros in the open LHP; G(s) minimum phase iff g and its inverse system are both causal and stable; all-pass factors (s - z)/(s + z) add phase lag without changing magnitude
Gain And Phase Margins: gain margin GM = 1/abs(L(i*w_pc)) at arg L(i*w_pc) = -pi; phase margin PM = pi + arg L(i*w_gc) at abs(L(i*w_gc)) = 1
Sensitivity Functions: S = 1/(1 + L), T = L/(1 + L), S + T = 1 (L = loop transfer function); S is the transfer from reference/disturbance to error
Bode Sensitivity Integral: if L has relative degree >= 2 and unstable poles p_k then integral(0..inf) ln abs(S(i*w)) dw = pi * sum_k Re(p_k) (equal to 0 for open-loop stable systems; waterbed effect)
Steady State Error Constants: unity feedback e_ss = lim_(s->0) s*R(s)/(1 + L(s)); step 1/(1 + K_p), K_p = L(0); ramp 1/K_v, K_v = lim s*L(s); parabola 1/K_a, K_a = lim s**2*L(s)
System Type: type n = number of free integrators in L(s); type 0 has finite step error, type 1 zero step and finite ramp error, type 2 zero ramp and finite parabola error
Root Locus Angle Condition: s is on the locus of 1 + K*G(s) = 0 (K > 0) iff arg G(s) = (2*k + 1)*pi; breakaway points satisfy dK/ds = 0
Root Locus Asymptotes: for n poles and m zeros there are n - m asymptotes at angles (2*k + 1)*pi/(n - m) meeting at the centroid (sum poles - sum zeros)/(n - m)
Lead Compensator: C(s) = K*(1 + a*T*s)/(1 + T*s), a > 1; maximum phase lead phi_m = asin((a - 1)/(a + 1)) at w_m = 1/(T*sqrt(a))
Lag Compensator: C(s) = K*(1 + a*T*s)/(1 + T*s), 0 < a < 1; raises low-frequency gain by 1/a with little phase loss near crossover
PID Controller Ideal: C(s) = K_p + K_i/s + K_d*s = K_p*(1 + 1/(T_i*s) + T_d*s); with derivative filter C(s) = K_p + K_i/s + K_d*s/(1 + T_f*s)
Ziegler Nichols Ultimate Gain Rules: with ultimate gain K_u and period P_u: P: K_p = 0.5*K_u; PI: K_p = 0.45*K_u, T_i = P_u/1.2; PID: K_p = 0.6*K_u, T_i = P_u/2, T_d = P_u/8
Closed Loop With Unity Feedback: T(s) = C*G/(1 + C*G); characteristic equation 1 + C(s)*G(s) = 0
First Order Step Response: G = K/(tau*s + 1): y(t) = K*(1 - e**(-t/tau)); 10-90 percent rise time tau*ln(9) = 2.197*tau; 2 percent settling time tau*ln(50) = 3.912*tau
Second Order Step Metrics: G = w_n**2/(s**2 + 2*zeta*w_n*s + w_n**2), 0 < zeta < 1: overshoot exp(-pi*zeta/sqrt(1 - zeta**2)), peak time pi/(w_n*sqrt(1 - zeta**2)), 2 percent settling about 4/(zeta*w_n)
Second Order Frequency Response: resonant peak M_r = 1/(2*zeta*sqrt(1 - zeta**2)) at w_r = w_n*sqrt(1 - 2*zeta**2) for zeta < 1/sqrt(2); phase margin of the loop w_n**2/(s*(s + 2*zeta*w_n)) is atan(2*zeta/sqrt(sqrt(1 + 4*zeta**4) - 2*zeta**2)), about 100*zeta degrees for zeta < 0.6
Dominant Pole Approximation (rule of thumb): the pole pair closest to the imaginary axis dominates the transient if other poles lie at least five times farther left
Time Delay Transfer Function: pure delay G(s) = e**(-s*T), abs(G(i*w)) = 1, phase -w*T (linear, unbounded), irrational so not realisable by a finite state-space model
Pade Approximation First Order: e**(-s*T) ~ (1 - s*T/2)/(1 + s*T/2), error O((s*T)**3), introduces a right-half-plane zero at s = 2/T
Pade Approximation Second Order: e**(-s*T) ~ (1 - s*T/2 + (s*T)**2/12)/(1 + s*T/2 + (s*T)**2/12)
Pade Approximation General: [n/n] Pade of e**(-x) is sum_(k=0..n) (-1)**k * c_k * x**k / sum_(k=0..n) c_k * x**k with c_k = (2*n - k)!*n!/((2*n)!*k!*(n - k)!)
Smith Predictor: for plant G*e**(-s*T) the predictor loop has characteristic equation 1 + C*G = 0 (delay removed from the loop) when the model is exact
Resolvent Series: (s*I - A)**(-1) = sum_(k>=0) A**k/s**(k+1) for abs(s) > spectral radius of A
Markov Parameters: G(s) = D + sum_(k>=0) C*A**k*B/s**(k+1), so C*A**k*B is the k-th Markov parameter (g(t) = sum C*A**k*B*t**k/k!)
Characteristic Polynomial: det(s*I - A) = s**n + c_(n-1)*s**(n-1) + ... + c_0 with c_(n-1) = -trace(A), c_0 = (-1)**n*det(A)
Faddeev LeVerrier: (s*I - A)**(-1) = (sum_(k=0..n-1) s**(n-1-k)*B_k)/det(s*I - A) with B_0 = I and B_k = A*B_(k-1) + c_(n-k)*I
Controllability: (A, B) controllable iff rank [B, A*B, ..., A**(n-1)*B] = n iff rank [s*I - A, B] = n for every eigenvalue s of A (PBH test)
Observability: (A, C) observable iff rank [C; C*A; ...; C*A**(n-1)] = n iff rank [s*I - A; C] = n for every eigenvalue s of A
Minimal Realisation: (A, B, C) is minimal iff controllable and observable iff the degree of G equals n (no pole-zero cancellation in C*(s*I - A)**(-1)*B)
Ackermann Formula: for single-input (A, B) controllable, state feedback u = -K*x with K = [0, ..., 0, 1] * [B, A*B, ..., A**(n-1)*B]**(-1) * phi(A) places closed-loop poles at the roots of phi
Lyapunov Equation: A is Hurwitz iff for every Q > 0 the equation A^T*P + P*A = -Q has a unique solution P > 0, given by P = integral(0..inf) e**(t*A^T)*Q*e**(t*A) dt
Controllability Gramian: W_c = integral(0..inf) e**(t*A)*B*B^T*e**(t*A^T) dt solves A*W_c + W_c*A^T + B*B^T = 0 for Hurwitz A
H2 Norm: norm(G)_2**2 = (1/(2*pi)) integral(-inf..inf) trace(G(i*w)^H*G(i*w)) dw = trace(C*W_c*C^T) for strictly proper stable G
H Infinity Norm: norm(G)_inf = sup_w sigma_max(G(i*w)); equals the L2 -> L2 induced norm of the system
LQR Riccati Equation: minimising integral(x^T*Q*x + u^T*R*u) dt gives u = -K*x with K = R**(-1)*B^T*P and A^T*P + P*A - P*B*R**(-1)*B^T*P + Q = 0
Kalman Bucy Filter: dual Riccati A*P + P*A^T - P*C^T*V**(-1)*C*P + W = 0 with gain L = P*C^T*V**(-1)
Parametrisation Of Stabilising Controllers: all stabilising controllers of a stable plant G are C = Q/(1 - G*Q) with Q stable (Youla-Kucera parametrisation)

Laplace Circuit Analysis And Common Filters:

| element or circuit | s-domain model or response |
|---|---|
| **Impedances and initial-condition sources** | |
| Resistor R | V(s) = R*I(s), impedance R |
| Inductor L with i(0-) | V(s) = s*L*I(s) - L*i(0-); impedance s*L in series with a source L*i(0-) opposing the current, or in parallel with a current source i(0-)/s |
| Capacitor C with v(0-) | V(s) = I(s)/(s*C) + v(0-)/s; impedance 1/(s*C) in series with a source v(0-)/s, or in parallel with a current source C*v(0-) |
| Mutual inductance M | V_1 = s*L_1*I_1 + s*M*I_2 - L_1*i_1(0-) - M*i_2(0-) (and symmetric for V_2) |
| Ideal transformer turns ratio n:1 | V_1 = n*V_2, I_1 = -I_2/n, impedance reflected by n**2 |
| Thevenin equivalent in the s-domain | Z_th(s) = V_oc(s)/I_sc(s); transfer functions are the same linear algebra as resistive networks with impedances |
| **RLC responses** | |
| Series RC step response v_C(t) | V_C(s) = V/(s*(1 + R*C*s)); v_C(t) = V*(1 - e**(-t/(R*C))) |
| Series RL step response i(t) | I(s) = V/(s*(R + s*L)); i(t) = (V/R)*(1 - e**(-R*t/L)) |
| Series RLC, v_C/v_in | H(s) = 1/(L*C*s**2 + R*C*s + 1); w_0 = 1/sqrt(L*C), zeta = (R/2)*sqrt(C/L), Q = (1/R)*sqrt(L/C) = 1/(2*zeta) |
| Series RLC step current (zero IC) | I(s) = V/(L*(s**2 + (R/L)*s + 1/(L*C))); for R = 0, i(t) = V*sqrt(C/L)*sin(t/sqrt(L*C)) |
| Series RLC step voltage across C, R = 0 | v_C(t) = V*(1 - cos(t/sqrt(L*C))) |
| Series RLC damping classes | R**2 < 4*L/C underdamped (complex poles), R**2 = 4*L/C critical (double pole at -R/(2*L)), R**2 > 4*L/C overdamped (real poles) |
| Parallel RLC, v/i_in | Z(s) = s/(C*s**2 + s/R + 1/L); zeta = (1/(2*R))*sqrt(L/C) |
| LC tank, impulse current I_0*delta(t) | V(s) = I_0*s/(C*(s**2 + 1/(L*C))); v(t) = (I_0/C)*cos(t/sqrt(L*C)) |
| RC lowpass | H(s) = 1/(1 + s*R*C), corner w_c = 1/(R*C), step response 1 - e**(-t/(R*C)) |
| CR highpass | H(s) = s*R*C/(1 + s*R*C), impulse response delta(t) - e**(-t/(R*C))/(R*C) |
| Lossless transmission line, length l, speed v, load Z_L | Z_in(s) = Z_0*(Z_L + Z_0*tanh(s*tau))/(Z_0 + Z_L*tanh(s*tau)), tau = l/v |
| Charged capacitor into resistor | I(s) = v_0/(R*(s + 1/(R*C))); i(t) = (v_0/R)*e**(-t/(R*C)) |
| **Op-amp stages** | |
| Inverting integrator | H(s) = -1/(R*C*s) |
| Differentiator | H(s) = -R*C*s |
| Inverting first-order lowpass | H(s) = -(R_f/R_i)/(1 + s*R_f*C) |
| Sallen-Key lowpass (unity gain) | H(s) = 1/(R_1*R_2*C_1*C_2*s**2 + C_2*(R_1 + R_2)*s + 1) |
| **Standard filter prototypes** | |
| Butterworth order n (cutoff w_c = 1) | abs(H(i*w))**2 = 1/(1 + w**(2*n)); poles s_k = exp(i*pi*(2*k + n - 1)/(2*n)), k = 1..n |
| Butterworth n = 2 | H(s) = 1/(s**2 + sqrt(2)*s + 1) |
| Butterworth n = 3 | H(s) = 1/((s + 1)*(s**2 + s + 1)) |
| Chebyshev type I | abs(H(i*w))**2 = 1/(1 + eps**2*T_n(w)**2), T_n Chebyshev polynomial; ripple in the passband |
| Bessel (maximally flat delay) n = 2 | H(s) = 3/(s**2 + 3*s + 3) (normalised to unit low-frequency delay) |
| Notch filter | H(s) = (s**2 + w_0**2)/(s**2 + (w_0/Q)*s + w_0**2) |
| Second-order bandpass | H(s) = (w_0/Q)*s/(s**2 + (w_0/Q)*s + w_0**2), peak gain 1 at w_0 |

Stochastic Systems, Queues, Renewal, And Phase-Type Transforms:

Compound Poisson Process: S_t = sum_(i=1..N_t) X_i with rate lambda, jump LST phi(s): E[e**(-s*S_t)] = exp(lambda*t*(phi(s) - 1)); with Exp(beta) jumps this is exp(-lambda*t*s/(s + beta))
Poisson Process Arrival Times: the n-th arrival time of a rate-lambda process has LST (lambda/(s + lambda))**n (Erlang)
Renewal Function Transform: for inter-arrival LST F*(s), the renewal function m(t) = E[N(t)] has L{m}(s) = F*(s)/(s*(1 - F*(s))) and the renewal density has transform F*(s)/(1 - F*(s))
Renewal Theorem Via Tauberian: s -> 0+ behaviour L{m}(s) ~ 1/(mu*s**2) (mu = mean inter-arrival time) gives m(t) ~ t/mu (elementary renewal theorem)
Residual Life LST: for renewal process with inter-arrival LST F*(s) and mean mu, the stationary residual lifetime has LST (1 - F*(s))/(mu*s)
M/G/1 Pollaczek Khinchine: waiting-time LST in queue W_q*(s) = (1 - rho)*s/(s - lambda + lambda*B*(s)), rho = lambda*E[B], B*(s) the service-time LST
M/M/1 Waiting Time LST: W_q*(s) = (1 - rho)*(s + mu)/(s + mu - lambda), rho = lambda/mu < 1; sojourn time T*(s) = (mu - lambda)/(s + mu - lambda), i.e. exponential(mu - lambda)
M/M/1 Busy Period LST: B*(s) = (s + lambda + mu - sqrt((s + lambda + mu)**2 - 4*lambda*mu))/(2*lambda), satisfying the Takacs fixed point B*(s) = mu/(s + lambda + mu - lambda*B*(s)) for exponential service
M/G/1 Busy Period Functional Equation: B*(s) = S*(s + lambda - lambda*B*(s)) (Takacs), S* the service-time LST; mean busy period E[S]/(1 - rho)
M/G/1 Queue Length PGF: P(z) = (1 - rho)*(1 - z)*S*(lambda*(1 - z))/(S*(lambda*(1 - z)) - z) (embedded chain at departures)
Phase-Type Distribution PH(alpha, S): CDF 1 - alpha*e**(t*S)*1, PDF alpha*e**(t*S)*s_0 with s_0 = -S*1, and LST alpha*(s*I - S)**(-1)*s_0 + (1 - alpha*1) (matrix-exponential distribution)
Phase-Type Moments: E[X**n] = (-1)**n*n!*alpha*S**(-n)*1; the Erlang(k, lambda) case has S = -lambda*I + lambda*superdiagonal, alpha = (1, 0, ..., 0)
Rational LST Class: distributions with rational LST (matrix-exponential class) include phase-type, hyperexponential, Erlang, Coxian, and mixtures; the LST determines the law (Lerch)
Mixture Of Distributions: E[e**(-s*X)] = sum_i p_i*phi_i(s) for a mixture, and the product of LSTs for a convolution (independent sum)
Geometric Sum Of Exponentials: S = X_1 + ... + X_N with N ~ Geometric(p) on {1, 2, ...} and X_i ~ Exp(lambda): LST p*lambda/(s + p*lambda), so S ~ Exp(p*lambda)
Binomial Count: N ~ Binomial(n, p): E[e**(-s*N)] = (1 - p + p*e**(-s))**n
Negative Binomial Count: N ~ NegBin(r, p) (failures before r-th success): E[e**(-s*N)] = (p/(1 - (1 - p)*e**(-s)))**r
Geometric Count: N ~ Geometric(p) on {0, 1, ...}: E[e**(-s*N)] = p/(1 - (1 - p)*e**(-s))
Poisson Count: N ~ Poisson(lambda): E[e**(-s*N)] = exp(lambda*(e**(-s) - 1)); mixed Poisson with random rate Lambda has LST L_Lambda(1 - e**(-s))
Cauchy Distribution Note: the two-sided transform of the Cauchy density 1/(pi*(1 + t**2)) diverges for every real s != 0 (no exponential moments); only the characteristic function e**(-abs(w)) exists
Lognormal Note: E[e**(-s*X)] exists for Re(s) >= 0 for X lognormal but has no elementary closed form, and the moment generating function E[e**(u*X)] is infinite for every u > 0
Pareto LST: for density alpha*x_m**alpha*t**(-alpha-1) on t >= x_m, E[e**(-s*T)] = alpha*(x_m*s)**alpha*Gamma(-alpha, x_m*s) (upper incomplete gamma)
Positive Stable Law: for 0 < alpha < 1 there is a distribution on [0, inf) with E[e**(-s*X)] = exp(-c*s**alpha) (c > 0); alpha = 1/2 is the Levy law and alpha = 1 degenerate
Laplace Distribution Disambiguation: the Laplace (double exponential) density e**(-abs(x - mu)/b)/(2*b) has bilateral transform e**(-mu*s)/(1 - b**2*s**2) for abs(Re(s)) < 1/b and characteristic function e**(i*mu*w)/(1 + b**2*w**2)

==================== TAUBERIAN THEORY, ASYMPTOTICS, NUMERICS, AND MACHINE-LEARNING BRIDGES ====================

Abelian And Tauberian Theorems, Asymptotics, And Numerical Aspects Of The Forward Transform:

Abelian Theorem Large t: if f(t) ~ c*t**rho as t -> inf (rho > -1) then F(s) ~ c*Gamma(rho + 1)/s**(rho + 1) as s -> 0+
Abelian Theorem Small t: if f(t) ~ c*t**rho as t -> 0+ (rho > -1) then F(s) ~ c*Gamma(rho + 1)/s**(rho + 1) as s -> +inf
Hardy Littlewood Karamata Tauberian Theorem: if f >= 0 (or U(t) = integral(0..t) f is nondecreasing) and F(s) ~ c*s**(-rho) as s -> 0+ with rho > 0, then integral(0..t) f(u) du ~ c*t**rho/Gamma(rho + 1) as t -> inf
Karamata With Slowly Varying Function: for a positive measure dU with Laplace transform finite for s > 0 and rho >= 0, L{dU}(s) ~ s**(-rho)*ell(1/s) as s -> 0+ iff U(t) ~ t**rho*ell(t)/Gamma(rho + 1) as t -> inf (ell slowly varying); same equivalence for s -> inf and t -> 0+
Monotone Density Corollary: if additionally f is eventually monotone and F(s) ~ c*s**(-rho) with rho > 0 then f(t) ~ c*t**(rho - 1)/Gamma(rho) (monotone density theorem)
Tauber Original Theorem: if sum a_n*x**n -> A as x -> 1- and n*a_n -> 0 then sum a_n converges to A
Hardy Littlewood Tauberian For Series: a_n >= 0 and sum_(n>=0) a_n*e**(-n*s) ~ c/s**rho as s -> 0+ (rho > 0) implies sum_(n<=N) a_n ~ c*N**rho/Gamma(rho + 1)
Hardy Littlewood One-Sided Tauberian: if sum a_n*x**n -> A as x -> 1- and n*a_n >= -K then sum a_n converges to A
Littlewood Tauberian Theorem: if sum a_n*x**n -> A as x -> 1- and a_n = O(1/n) then sum a_n converges to A
Wiener Tauberian Theorem: if k in L1(R) has nowhere vanishing Fourier transform and f in L-inf with (k*f)(x) -> c*integral(k) as x -> inf then (h*f)(x) -> c*integral(h) for every h in L1(R)
Wiener Ikehara Theorem: if a_n >= 0 and sum a_n*n**(-s) converges for Re(s) > 1 and F(s) - c/(s - 1) extends continuously to Re(s) >= 1, then sum_(n<=x) a_n ~ c*x (implies the prime number theorem)
Watson Lemma: if f(t) ~ sum_(n>=0) a_n*t**(lambda_n) as t -> 0+ with -1 < lambda_0 < lambda_1 < ... then F(s) ~ sum_(n>=0) a_n*Gamma(lambda_n + 1)/s**(lambda_n + 1) as s -> +inf (abs(arg(s)) < pi/2)
Watson Lemma Example: integral(0..inf) e**(-s*t)/(1 + t) dt = e**s*E_1(s) ~ sum_(n>=0) (-1)**n*n!/s**(n+1) as s -> +inf (divergent asymptotic series)
Watson Lemma Example Two: L{J_0(t)}(s) = 1/sqrt(s**2 + 1) ~ 1/s - 1/(2*s**3) + 3/(8*s**5) - ... as s -> inf, matching J_0(t) = 1 - t**2/4 + t**4/64 - ...
Large t From Singularities: the dominant singularity of F at s = s_0 with F(s) ~ A*(s - s_0)**(-beta) gives f(t) ~ A*t**(beta - 1)*e**(s_0*t)/Gamma(beta) (Darboux-type transfer for inverse Laplace)
Laplace Method For Integrals: integral e**(M*phi(x)) g(x) dx over a neighbourhood of an interior maximum x_0 of phi (phi''(x_0) < 0, g(x_0) != 0) ~ g(x_0)*e**(M*phi(x_0))*sqrt(2*pi/(M*abs(phi''(x_0)))) as M -> inf (Laplace's asymptotic method, a different topic from the Laplace transform)
Laplace Approximation (Different Topic): in Bayesian inference the posterior is approximated by N(theta_MAP, H**(-1)) with H the Hessian of -ln posterior at the mode, and the evidence by (2*pi)**(d/2)*det(H)**(-1/2)*p(D, theta_MAP) (Laplace's method, not the Laplace transform)
Laplace Smoothing Disambiguation: additive (Laplace) smoothing (n_i + alpha)/(N + alpha*d) of counts is a probability estimator, not an integral transform
Laplace Operator Disambiguation: the Laplacian Delta = sum d**2/dx_i**2, the graph Laplacian L = D - A and the Laplace-Beltrami operator are differential or matrix operators, not the integral transform of this catalog
Laplace Kernel Disambiguation: the Laplace kernel k(x, y) = exp(-norm(x - y)/sigma) is a positive-definite kernel whose Fourier spectral density is multivariate Cauchy/Student; it is a positive-definite kernel, not itself a Laplace transform
Laplace Features Of Positive Definite Kernels: a function of the form k(tau) = integral(0..inf) e**(-s*tau) mu(ds) (completely monotone) defines a positive-definite kernel on R**d through k(norm(x - y)) when mu is a positive measure (Schoenberg's theorem; sqrt is a Bernstein function so psi(sqrt(t)) stays completely monotone), covering exp(-a*tau) and (1 + tau)**(-p), p > 0
Numerical Evaluation Gauss Laguerre: L{f}(s) = integral(0..inf) f(t)*e**(-s*t) dt = (1/s) integral(0..inf) f(u/s)*e**(-u) du ~ (1/s) sum_(j=1..N) w_j*f(x_j/s) with Gauss-Laguerre nodes x_j and weights w_j
Numerical Evaluation Trapezoid On Imaginary Axis: for a Fourier-type evaluation, L{f}(sigma + i*w) = integral(0..inf) (f(t)*e**(-sigma*t))*e**(-i*w*t) dt computed by FFT of the damped function on a uniform grid
Discrete Time Approximation: for piecewise constant f_k on [k*h, (k+1)*h) the transform is ((1 - e**(-s*h))/s) * sum_k f_k*e**(-s*k*h), a Z-transform at z = e**(s*h) times a zero-order hold factor
Sampled Data Relation: the Laplace transform of the sampled signal sum f(n*T)*delta(t - n*T) is F*(s) = (1/T) sum_(k in Z) F(s + i*k*2*pi/T) + f(0+)/2 (Poisson summation; aliasing)
Zero Order Hold: the ZOH of period T has transfer function (1 - e**(-s*T))/s; discretisation of G(s) with ZOH: G_d(z) = (1 - z**(-1))*Z{G(s)/s}
Bilinear Tustin Map: s = (2/T)*(z - 1)/(z + 1) maps the open left half-plane onto abs(z) < 1; frequency warping w_a = (2/T)*tan(w_d*T/2)
Impulse Invariance Map: z = e**(s*T) maps a strip of width 2*pi/T onto the z-plane and preserves stability, but aliases the frequency response
Matched Z Map: poles and zeros are mapped by z = e**(s*T), gain matched at a chosen frequency
Prony Exponential Fitting: a signal sum_(k=1..K) c_k*e**(s_k*t) has Laplace transform sum c_k/(s - s_k); identifying (c_k, s_k) from samples (Prony, matrix pencil, ESPRIT) is the discrete inverse-Laplace problem and is ill-conditioned for close exponents
Moment Matching Reduction: expanding G(s) = sum_(k>=0) m_k*s**k at s = 0 (moments m_k = (-1)**k*integral t**k g(t) dt/k!) and matching q moments by a [q-1/q] Pade approximant gives a reduced model of order q (Pade via Lanczos/Krylov, PVL)

Machine Learning And Signal Processing Bridges:

State Space Sequence Model Kernel: x' = A*x + B*u, y = C*x has transfer function H(s) = C*(s*I - A)**(-1)*B and convolution kernel K(t) = C*e**(t*A)*B*H(t), so y = K*u (basis of S4, S4D, S5 and related long-convolution models)
Diagonal SSM Kernel: A = diag(lambda_n), K(t) = sum_n C_n*B_n*e**(lambda_n*t), H(s) = sum_n C_n*B_n/(s - lambda_n); stability requires Re(lambda_n) < 0 (S4D / S5 initialisations with Re(lambda_n) = -1/2 and Im(lambda_n) = pi*n)
Discretisation Of SSM Zero Order Hold: with step Delta, A_bar = e**(Delta*A), B_bar = A**(-1)*(A_bar - I)*B, kernel K_bar_k = C*A_bar**k*B_bar (the Z-transform of K_bar is C*(z*I - A_bar)**(-1)*B_bar)
Discretisation Of SSM Bilinear: A_bar = (I - Delta*A/2)**(-1)*(I + Delta*A/2), B_bar = (I - Delta*A/2)**(-1)*Delta*B (Tustin; the discretisation used in S4)
SSM Kernel Via Generating Function: the truncated generating function sum_(k=0..L-1) K_bar_k*z**k can be evaluated at the L-th roots of unity and inverted by an inverse FFT (S4 uses a Cauchy-kernel/Woodbury evaluation of this resolvent for diagonal-plus-low-rank A)
HiPPO Legendre Matrix: HiPPO-LegS has A_nk = -sqrt(2*n + 1)*sqrt(2*k + 1) for n > k, A_nn = -(n + 1), A_nk = 0 for n < k, so the state x(t) holds the Legendre coefficients of the input history; the continuous system x' = A*x/t + B*u/t is time-scaled, a Laplace-type scale-invariant ODE
Linear Recurrent Unit Pole: h_(k+1) = lambda*h_k + B*u_k with lambda = exp(-exp(nu) + i*theta) is the sampled pole z = e**(s*Delta) for s = -exp(nu)/Delta + i*theta/Delta (decay and rotation parameterise s)
Exponentially Decaying Positional Encodings: replacing e**(i*w*n) by (gamma*e**(i*theta))**n = e**(s*n) with s = ln(gamma) + i*theta gives relative-position encodings with decay (xPos, RetNet decay); s = i*w recovers the sinusoidal (Fourier) encoding
Sinusoidal Encoding As Imaginary-Axis Laplace Features: PE(pos, 2*i) = sin(pos*w_i), PE(pos, 2*i + 1) = cos(pos*w_i) with w_i = 10000**(-2*i/d) are samples of e**(i*w_i*pos), i.e. L-kernel evaluated on the imaginary axis; inner products depend only on position difference
Completely Monotone Temporal Kernels: a decay kernel k(tau) = sum_j c_j*e**(-s_j*tau) with c_j >= 0, s_j > 0 is completely monotone (Bernstein); mixtures of exponential features approximate power-law memory k(tau) = tau**(-p) = (1/Gamma(p)) integral(0..inf) s**(p-1)*e**(-s*tau) ds
Neural ODE Linearisation: h' = W*h gives h(t) = e**(t*W)*h(0) and resolvent (s*I - W)**(-1); stability iff Re(lambda_i(W)) < 0; near a fixed point h* the Jacobian J = d f/d h at h* controls local stability the same way
Linear RNN Spectral View: h_(k+1) = W*h_k + U*x_k has transfer function (z*I - W)**(-1)*U (Z-transform) and is stable iff the spectral radius of W is below 1, the discrete image of the left half-plane condition
Gradient Vanishing And Poles: for the linear system x' = A*x, the Jacobian of x(T) wrt x(0) is e**(T*A) with singular values e**(T*Re(lambda_i)) for normal A, so Re(lambda) < 0 gives vanishing and Re(lambda) > 0 exploding gradients
Laplace Domain PINN: for a linear time-dependent PDE the transform removes the time derivative, e.g. u_t = k*u_xx becomes s*U - u_0 = k*U_xx; a network U_theta(x, s) is trained on residuals for sampled s and the solution recovered by numerical inversion (Talbot, Stehfest)
Laplace Transform Of Training Dynamics: gradient flow theta' = -H*(theta - theta*) with a symmetric positive semidefinite Hessian H has L{theta - theta*}(s) = (s*I + H)**(-1)*(theta_0 - theta*), so each mode decays as e**(-lambda_i*t)
Linear Filter Of Optimiser: momentum SGD on a quadratic with step h and momentum beta has the z-domain characteristic polynomial z**2 - (1 + beta - h*lambda)*z + beta, stable iff 0 < h*lambda < 2*(1 + beta) and abs(beta) < 1
Exponential Moving Average Transfer: y_k = (1 - beta)*x_k + beta*y_(k-1) has H(z) = (1 - beta)/(1 - beta*z**(-1)), the discrete counterpart of the first-order lowpass 1/(tau*s + 1) with beta = e**(-h/tau)
Moment Generating Functions In ML: for X >= 0 the LST E[e**(-s*X)] gives Chernoff bounds P(X >= a) <= inf_(u>0) e**(-u*a)*E[e**(u*X)]
Laplace Transform Of The Softmax Normalisation: for logits z the partition function sum_i e**(z_i) is the bilateral transform of the empirical measure sum_i delta(t - z_i) at s = -1 (log-sum-exp is the log of a two-sided Laplace transform)
Laplace Mechanism Disambiguation: the Laplace mechanism of differential privacy adds Laplace(0, Delta_1/epsilon) noise (a probability distribution, density e**(-abs(x)/b)/(2*b)), not an integral transform of the data

==================== FALLBACK AND APPROXIMATION METHODS: LAPLACE ====================

Fallback Diagnosis - Which Forward-Laplace Method Applies (statements marked unchecked are standard textbook results):
Forward Laplace fallback ladder: Use this order when F(s)=integral_0^inf e^(-st) f(t) dt has no table row or rule match: 1 piecewise exponential-polynomial f -> exact finite integrals per piece (shift and delay rules); 2 periodic f -> one-period integral over (1-e^(-sT)); 3 f given by a differential equation or series -> term-by-term (Watson) or ODE for F; 4 f smooth, nonoscillatory, decaying -> Gauss-Laguerre or double-exponential quadrature; 5 f oscillatory (cos or sin of omega t) -> Filon-type, Levin or Ooura-Mori; 6 f sampled or noisy -> exact piecewise integration, FFT or NUFFT, or exponential fit; 7 only s large or s small needed -> Watson, Laplace method, Tauberian estimates; 8 a rational or low-order surrogate needed -> Pade, Krylov moment matching, sum of exponentials; 9 irrational or fractional symbol -> Oustaloup or CRONE rational fit; 10 certified result -> interval quadrature with a rigorous tail bound.
Decision feature table for the forward transform: decay rate of f (exponential rate a gives abscissa a), endpoint behaviour at t=0 (t^p with p non-integer ruins polynomial rules), oscillation frequency omega relative to Im s, singularities of f at finite t>0 (split the interval), dimension d, noise level, and whether s is real, complex, or a whole vertical line.
Closed-form-failure signs for the forward transform: integrand with t^p log t or non-integer p mixed with transcendental factors, f containing special functions of non-matching argument (Bessel of t^2, erf of sqrt t products), f(t) given only by data or by ODE solve, f with growth faster than any exponential (no abscissa, transform does not exist), and f with infinitely many delta or jump terms.
Cost model for a forward Laplace value: one Gauss-Laguerre rule of n nodes costs n evaluations of f per real s; the same nodes scaled by 1/s serve every s, so a vertical line of M abscissas costs n*M complex multiplies after n evaluations of f; an FFT-based line costs O(N log N) for N samples; an adaptive Gauss-Kronrod run costs 15 to 21 evaluations per accepted subinterval.
Precision rule for the forward transform: the truncation error of a half-line integral cut at T is at most max|f| e^(-(Re s - a)T)/(Re s - a), so choose T = (ln(1/tol)+ln max|f|)/(Re s - a); near the abscissa a the cut must grow without bound, so shift: transform e^(-ct) f(t) with c chosen to flatten growth.
Two-method check for the forward transform: evaluate F(s) by two unrelated rules (for example Gauss-Laguerre n and 2n, or Gauss-Laguerre against double-exponential), accept when agreement is within tolerance at three values of s spread over the target region, and compare the Tauberian limits s F(s) at s large and small with f(0+) and f(infinity) when known.

Exact Extensions That Stay Symbolic (Laplace Transform):
Piecewise exponential-polynomial integration: f given piecewise as sum of c t^k e^(bt) on [t_j,t_(j+1)] has F(s) = sum of exact incomplete-gamma-free terms (finite sums k!/(s-b)^(k+1) e^(-(s-b)t) times a degree-k polynomial in t), cost O(K*deg) per piece; no quadrature needed and exact in any precision.
Periodic function reduction: f(t+T)=f(t) gives F(s) = (1/(1-e^(-sT))) integral_0^T e^(-st) f(t) dt, converting the half line to one finite integral; poles at s = 2 pi i k/T explain the slow oscillatory tails and set the abscissa 0.
Delta and derivative-of-delta bookkeeping: with lower limit 0- one has L{delta^(n)}(s)=s^n, L{f'}=sF-f(0-), and a jump J at t0 contributes J e^(-s t0)/s; failing to carry the 0- convention is the commonest source of a wrong initial-value term.
Mellin-Barnes representation of F: when f has Mellin transform M[f](z), then the Laplace transform has Mellin transform Gamma(z) M[f](1-z), so F(s) = (1/(2 pi i)) integral Gamma(z) M[f](1-z) s^(-z) dz, and closing the contour to the left or right gives convergent residue series for small or large s (checked for f=e^(-t): residues of Gamma give 1/s).
Meijer G passage: L{ t^(b-1) G^(m,n)_(p,q)(w t | a ; b_j) }(s) = s^(-b) G^(m,n+1)_(p+1,q)(w/s | 1-b, a ; b_j), valid for Re s large; a Meijer G or Fox H integrand therefore has a Meijer G or Fox H transform, with parameter list shifted by one slot (standard result, not machine-checked here).
Ramanujan master theorem route: if f(t) = sum_k (-1)^k phi(k) t^k / k! then M[f](z) = Gamma(z) phi(-z); chained with the Mellin-Barnes entry it transforms any series whose coefficients extend analytically in k (growth below exp(pi*abs(k)) required).
Mittag-Leffler pairs: L{t^(b-1) E_(a,b)(-lam t^a)} = s^(a-b)/(s^a + lam) for Re s > lam^(1/a), which turns fractional-order relaxation kernels and stretched Cole-Cole responses into exact algebraic symbols even though f(t) itself needs a series.
Convolution and product via Parseval: L{f g}(s) = (1/(2 pi i)) integral over Re z = c of F(z) G(s-z) dz with c in the abscissa strip of F and Re s - c in that of G; evaluate by closing the contour when one factor is rational, otherwise by trapezoid on the vertical line (exponential accuracy for analytic F).
Differentiation in s: L{t^n f} = (-1)^n F^(n)(s) lets a product with a power of t be reduced to a derivative of a known simpler transform; for non-integer power use the Riemann-Liouville integral of F (Erdelyi-Kober form).
Stieltjes-integral reformulation: Laplace transform of a Stieltjes function f(t)=integral_0^inf e^(-tu) rho(u) du is F(s)=integral rho(u)/(s+u) du, a Stieltjes transform, so Pade convergence and Gauss quadrature in the measure rho apply (see the Stieltjes chapter below).
Inverse-power kernel by a Laplace integral: t^(-a)=(1/Gamma(a)) integral_0^inf u^(a-1) e^(-tu) du reduces a power-law kernel to a superposition of exponentials, the key step of sum-of-exponentials fitting and of Lubich-style fast convolution (see Sum-of-exponentials chapter).
Differential-equation route for F: if f is holonomic (satisfies a linear ODE with polynomial coefficients of degree d and order r) then F is holonomic in s with an ODE of order at most d and degree at most r, obtainable by the algebraic Laplace-Fourier map t -> -d/ds, d/dt -> s; solve with Frobenius at s=infinity (Watson series) when no closed form exists.
Transformation to a table case by scaling or shift: e^(-ct) f(t) replaces s by s+c, f(t/a) gives a F(as), and f(t-a)u(t-a) gives e^(-as)F(s); a numerical failure at the abscissa is often cured by one such shift before applying any quadrature.

Numerical Laplace Integral Quadrature:
Gauss-Laguerre rule for the Laplace integral: with x = s t, F(s) = (1/s) integral e^(-x) f(x/s) dx ~ (1/s) sum_(i=1)^n w_i f(x_i/s), nodes x_i the roots of the Laguerre polynomial L_n, w_i = x_i/((n+1)^2 L_(n+1)(x_i)^2); exact for f polynomial of degree 2n-1 and error (n!)^2 f^(2n)(xi)/(2n)! s^(-1) scaling; excellent when f is entire of low order, useless when f has a finite-t singularity or grows like e^(at) with a close to s.
Gauss-Laguerre failure modes: node range grows like 4n so x_i/s reaches 4n/s and f must be accurate there; weights underflow in double precision near n about 170 (use scaled weights w_i e^(x_i)); f with endpoint power t^p, p non-integer, converges only like n^(-p-1) (algebraic), so switch to generalized Gauss-Laguerre with weight x^p e^(-x).
Generalized Gauss-Laguerre rule: weight x^alpha e^(-x), alpha > -1, absorbs a known endpoint power t^alpha, restores exponential convergence for g(t)=t^alpha h(t) with h analytic, nodes by Golub-Welsch eigenproblem of the Jacobi matrix with diagonal 2k+alpha+1 and off-diagonal sqrt(k(k+alpha)), cost O(n^2) for the eigenvalue solve and O(n) per evaluation of F.
Scaling and shift for Gauss-Laguerre: replace f(t) by e^(-ct) f(t) with c = s_real/2 so the effective weight e^(-(s-c)t) matches the decay of the transformed integrand; an n=20 rule then typically reaches 1e-12 for entire f with growth rate below s/2 (unchecked rule of thumb).
Double-exponential quadrature on the half line (Takahasi-Mori): substitute t = exp(u - exp(-u)) for integrands decaying exponentially (Laplace case) and trapezoid in u with step h; error behaves like exp(-c N/ln N) for N nodes if f is analytic in a sector around the positive axis, handling endpoint singularities t^p log t without any special treatment, cost 60 to 150 evaluations for double precision.
Ooura-Mori double-exponential for oscillatory Laplace integrals: for integrands e^(-st) g(t) e^(i w t) use t = (pi/w) u / (1 - exp(-2u - alpha(1-e^(-u)) - beta(e^u - 1))) with alpha, beta of order 1 tied to the decay rate, so nodes cluster near zeros of the oscillation and the trapezoid sum converges like exp(-c N/ln N) independent of w; fails when g has singularities on the positive axis.
Sinc quadrature on a half line: substitute t = exp(u) and apply the trapezoid in u with step h = pi sqrt(2/(a N)) for f analytic in a strip of width a; error is exp(-pi sqrt(2 a N)) (single exponential, slower than double exponential), robust for algebraic endpoint singularities and for integrands with unknown but smooth log-variable behaviour.
Filon-type quadrature for oscillatory Laplace integrals: for integrands with e^(i w t) factor, interpolate the smooth part f by a quadratic on each panel of width h and integrate against e^(-(s-i w)t) exactly; error is O(h^4 f'''' ) uniformly in w (Filon-Simpson), so panels need not resolve the oscillation, only f; stability requires w h not near multiples of 2 pi in the textbook trigonometric form (use the series form for small w h).
Filon-Clenshaw-Curtis and Levin collocation: use Chebyshev interpolation of f on panels with modified moments of e^(-(s-i w)t) from a three-term recurrence (Filon-Clenshaw-Curtis), or solve the Levin ODE p' + (i w - s) p = f by collocation; cost O(m) per panel with m collocation points, error decreasing like m^(-2) (Levin) to exponentially (Chebyshev) and in both cases improving rather than degrading with w.
Adaptive Gauss-Kronrod on a half line with singular endpoint: map [0,inf) by t = x/(1-x) (quadrature of QUADPACK QAGI type) and bisect with a 15-point Kronrod rule, estimating error by the Gauss-Kronrod difference to the power 1.5, and apply the Wynn epsilon algorithm to subinterval sums (QAGS-style) when an endpoint singularity t^p appears; see Gauss-Kronrod rule (NUM).
Tail splitting for the Laplace half line: split the integral at T chosen from the decay rate, integrate [0,T] by a panel rule and the remainder by an asymptotic expansion f ~ c t^p e^(at) (incomplete gamma function exact integral), reducing the truncation error from algebraic to a controlled term when decay is slow (abscissa close to Re s).
Summation of alternating oscillatory tails: when e^(-st) f(t) decays slowly with sign alternation, integrate between zeros of the oscillation and accelerate the alternating series of partial integrals with the Euler transform or Wynn epsilon (Longman method); gain is typically 6 to 10 digits from 15 terms.
Laguerre-function expansion of f: write f(t) = sum_n a_n e^(-t/2) L_n(t), then F(s) = sum_n a_n (s-1/2)^n/(s+1/2)^(n+1); the coefficients are the Taylor coefficients in w=(s-1/2)/(s+1/2) of F, so a spectrum on a data set is a Cauchy-FFT problem and the map sends the half plane Re s > 1/2 to the unit disc (Weeks setting, see Weeks method in the inverse catalog).
Chebyshev expansion on a truncated interval: approximate e^(-st) f(t) on [0,T] by Chebyshev interpolation (chebfun-style adaptive degree), integrate exactly with Clenshaw-Curtis weights; geometric convergence rate rho^(-m) with rho set by the nearest singularity of f in the complex t plane; cost m evaluations and O(m log m) with the FFT, error estimate from the coefficient tail.
Contour integration in t for analytic f: rotate the ray [0,inf) to e^(i theta) [0,inf) when f is analytic in the sector, so e^(-st) oscillation is converted to decay (valid if Re(s e^(i theta)) > 0 and f has no singularities in the wedge); for f = exp(i t^2) this converts a conditionally convergent integral into a Gaussian and removes the failure of direct quadrature.

Transform of Tabulated Or Noisy Data:
Exact piecewise-linear transform of samples: for samples f_k at t_k with linear interpolation, F(s) = sum_k f_k w_k(s) where the weights are the exact integrals of hat functions times e^(-st), equal to (e^(-s t_(k-1)) - 2 e^(-s t_k) + e^(-s t_(k+1)))/(h s^2) for uniform grid; error O(h^2 f'' /s) and the weights remain accurate when s h is not small, unlike the naive rectangle rule that loses all accuracy once |s| h approaches 1.
Cubic-spline or Hermite exact weights: replacing linear by cubic interpolation gives O(h^4) with weights from the exact integral of each cubic times e^(-st) (a closed form with powers s^(-1) through s^(-4)); cancellation makes the closed form lose digits for |s| h < 0.1, where the Taylor series form of the weights must be used instead (unchecked switch value).
FFT evaluation of F along a vertical line: sample g(t)=e^(-sigma t) f(t) at N points of spacing h and compute F(sigma + i w_m) at w_m = 2 pi m/(N h) by FFT, with Filon-type end corrections; valid for |w| below pi/h (Nyquist), cost O(N log N); aliasing error is the transform of g beyond the Nyquist band and decays only like the smoothness of g (jump at t=0 gives 1/w tails), see FFT Fallback part (fallback) in the DFT and FFT catalogs.
Nonuniform data via NUFFT: for irregularly timed samples, F(sigma + i w_m) = sum_j f_j e^(-sigma t_j) e^(-i w_m t_j) is a type-1 nonuniform transform evaluated by NUFFT (Dutt-Rokhlin, Greengard-Lee) at cost O(N log N + M log(1/eps)), against O(N M) direct; spreading kernels of width 12 to 16 reach 1e-12.
Truncated record correction: a record ending at T omits integral_T^inf, bounded by max|f| e^(-(sigma-a)T)/(sigma-a); append an exponential tail f ~ c e^(-lambda t) fitted to the last decade of data and add c e^(-(s+lambda)T)/(s+lambda), which converts an O(e^(-sigma T)) truncation error into the tail-fit error.
Noise amplification in forward transform of data: for white noise of variance v the transform variance is v h sum_k e^(-2 sigma t_k) = v h/(1-e^(-2 sigma h)) which is bounded, so the forward transform is a well-conditioned smoother (contrast with inversion, see inv-laplace noisy-data chapter); large sigma weights only early samples and sigma small averages long records.
Prony and matrix-pencil exponential fitting of data: model f(t_k) = sum_(j=1)^p c_j z_j^k, solve the Hankel linear prediction system for the polynomial whose roots are z_j (Prony), or the generalized eigenproblem of two shifted Hankel matrices (matrix pencil), and then F(s) = sum_j c_j h/(1 - z_j e^(-sh)) exactly; cost O(p^3 + N p^2); noise makes Prony biased, so use the pencil or total least squares with SVD truncation at the noise floor.
Adamyan-Arov-Krein and Beylkin-Monzon compression of exponential sums: from a sum of M exponentials with M large, the Hankel singular values sigma_k of the sample matrix give the best p-term approximation within sigma_(p+1) in the 2-norm; the compressed model gives a low-order rational F(s) with p poles and certified uniform error, cost O(M^3) or O(M^2 log M) with Lanczos.
Rational fit of tabulated F(s) values: AAA, vector fitting and Loewner interpolation recover a rational function from samples of F on the imaginary axis; see AAA algorithm (functional-approx) and the Rational fit then residues chapter in the inverse catalog; pole stability constraint Re p < 0 is enforced by flipping unstable poles, which preserves magnitude.
Chebyshev-Laguerre expansion of measured f: compute a_n by Gauss-Laguerre quadrature of e^(-t/2) f(t) L_n(t) and sum rational terms for F; spectral accuracy for smooth f and automatic Parseval error estimate sum_(n>N) a_n^2 (valid in the weighted L2 sense only); breaks for f with finite-t jumps, where coefficients decay as n^(-1/2).
Derivative data without differencing: to obtain L{f'} = s F - f(0-) from noisy samples, transform the samples first and apply the rule in the s domain, whose noise gain is bounded as shown above, whereas differencing the samples before the transform amplifies noise by 1/h.
Smoothing-spline or Savitzky-Golay prefilter before quadrature: a local polynomial fit of order p and window m reduces white noise variance by about (p+1)/m while keeping moments up to order p exact, so low-order Laplace moments (which control F near s large and small) are preserved to O(h^(p+1)).
Moment-based approach for small s: F(s) = sum_(k=0)^K (-s)^k m_k/k! with m_k = integral t^k f dt computed from data by Gauss quadrature; geometric convergence needs s below the Cauchy radius (distance to the nearest singularity of F), and noise in high-order moments grows like T^k, so use K <= radius*T-based cap.

Series, Asymptotic And Extrapolation Methods (Forward Transform):
Watson lemma for large s: if f(t) ~ sum_(n>=0) a_n t^((n+lam)/mu - 1) as t -> 0+ and f is of exponential order, then F(s) ~ sum_n a_n Gamma((n+lam)/mu) s^(-(n+lam)/mu) as s -> inf in the sector |arg s| < pi/2; the series is asymptotic, divergent in general, with error of order of the first omitted term when s is large (DLMF 2.3(ii)).
Watson lemma optimal truncation and Borel summation: for f with a convergent small-t series of finite radius R the Watson series has terms a_n n!/s^(n+1) ~ n!/(R s)^n, so the smallest term at n about R s has size e^(-R s); error floor e^(-R s) is exponentially small, and Borel-Laplace resummation recovers more accuracy at moderate s (use Pade-Borel).
Laplace method for large-parameter integrals: for integrals integral_a^b g(t) e^(-s phi(t)) dt with phi having a single interior minimum at t0 (phi'(t0)=0, phi''(t0)>0) the leading term is g(t0) sqrt(2 pi/(s phi''(t0))) e^(-s phi(t0)), with relative error O(1/s); an endpoint minimum with phi'(a) > 0 gives g(a) e^(-s phi(a))/(s phi'(a)).
Higher-order Laplace method coefficients: the relative correction at order 1/s involves g'', phi''', phi'''' at t0; the standard form is 1 + (1/s)( g''/(2 g phi'') - g' phi'''/(2 g phi''^2) - phi''''/(8 phi''^2) + 5 phi'''^2/(24 phi''^3) ) (unchecked here), and two to three terms usually reach 1e-6 for s above 20.
Steepest descent for oscillatory and complex s: when s or phi is complex, deform the path in t to a path of steepest descent of Re(s phi), where the integrand is non-oscillatory and positive in modulus; saddle points are zeros of phi', and Stokes lines mark where the dominant saddle changes (DLMF 2.4 and 2.7).
Small-s expansion from the Cauchy radius: F(s) near s=0 is analytic only if f decays exponentially; otherwise, for algebraic decay f ~ c t^(-q), the small-s expansion contains the non-analytic term c Gamma(1-q) s^(q-1) alongside integer powers, and its presence tells which fractional power of s survives (Mellin transform singular-expansion method).
Initial-value Tauberian estimate: if f has a limit at 0+ then f(0+) = lim_(s->inf) s F(s), and more generally f ~ a t^(p) at 0 gives F ~ a Gamma(p+1) s^(-p-1) (Abelian direction, exact); with only F available, the reverse direction needs a monotonicity or one-sided bound on f (Hardy-Littlewood, Karamata).
Final-value estimate and its failure: f(infinity) = lim_(s->0) s F(s) holds only if every pole of sF has Re < 0 (or a simple pole at the origin); for F = 1/(s^2+1) the limit s F -> 0 exists although sin t has no limit, so always inspect the pole set before trusting a final value.
Karamata Tauberian theorem: for nonnegative f with F(s) ~ s^(-rho) L(1/s) as s -> 0+ (L slowly varying, rho >= 0), the integral of f up to t is ~ t^rho L(t)/Gamma(rho+1) as t -> inf; with f eventually monotone one may differentiate and get f ~ t^(rho-1) L(t)/Gamma(rho) (the key tool for heavy tails and renewal asymptotics).
Complete monotonicity test (Bernstein): F is the Laplace transform of a nonnegative measure iff (-1)^k F^(k)(s) >= 0 for all k and s>0; checking the first 10 derivatives by finite differences at three points is a necessary screen before attempting a positive-measure fit or a Stieltjes representation.
Richardson extrapolation on step size for quadrature of the Laplace integral: with trapezoid on exact panels of step h the error expansion has only even powers when f is smooth and decays, so Romberg tableau lifts order 2 to 4, 6, 8 at one extra column per halving; not valid when f has endpoint singularities t^p (error powers h^(p+1) then appear).
Wynn epsilon and Levin u on partial integrals: apply the epsilon algorithm to the sequence S_n = integral_0^(t_n) e^(-st) f(t) dt for slowly convergent tails (f ~ t^(-q) e^(i w t)); Levin u transform uses remainder estimate (n+1) a_n and is stable for logarithmic sequences where epsilon fails (see Wynn epsilon algorithm, Levin transforms in the sequences and series catalogs).
Abscissa-aware shift of Watson series: for f(t)=e^(at) g(t) with g having a small-t series, the Watson series is for G(s-a); expanding in 1/(s-a) rather than 1/s yields the correct large-s radius, and the tell-tale of omitting this is a series whose terms start to grow already at n of order a/s.

Pade, Rational And Sum-Of-Exponentials Approximation:
Pade approximation of F at s = infinity: from the Taylor coefficients of f at 0, F(s) = sum_n f^(n)(0)/s^(n+1) is a series in 1/s; the diagonal [m/m] Pade approximant in 1/s matches 2m coefficients, usually has all poles in the left half plane for completely monotone f, and gives f back as a sum of m exponentials (Laplace-Pade method).
Pade approximation of F at s = 0: moment matching F(s) = sum (-s)^k m_k/k! gives a rational model reproducing the first 2m moments; poles may lie in the right half plane even if the true system is stable, so check stability and remove or reflect unstable poles (AWE failure mode, loss of passivity).
Asymptotic waveform evaluation and Pade via Lanczos: for transfer function H(s) = c^T (s E - A)^(-1) b of order n, the Lanczos process with block start vectors b and c generates a tridiagonal T_m with H_m(s) matching 2m moments of H, stable where explicit moment Pade (AWE) loses accuracy beyond m about 8 in double precision (PVL, Feldmann-Freund).
Arnoldi and PRIMA passive reduction: two-sided congruence projection onto the Krylov space K_m((A^(-1)E),A^(-1)b) gives a reduced model that matches m moments and preserves passivity for RLC systems (Odabasioglu-Celik-Pileggi); cost m sparse solves, memory m n; error is not bounded a priori, check by comparing Bode plots of two orders.
Balanced truncation error bound: for stable systems the H-infinity error of the order-m reduced model satisfies ||H - H_m|| <= 2 sum_(k>m) sigma_k with sigma_k the Hankel singular values, cost O(n^3) dense (square-root algorithm) or low-rank ADI Gramians for sparse systems.
Iterative rational Krylov algorithm (IRKA): finds the H2-optimal reduced model by iterating interpolation points to the mirror images of the current reduced poles (sigma_i <- -lambda_i(A_m)); convergence is typically 5 to 20 sweeps, with local optimality conditions H(-lambda_i)=H_m(-lambda_i) and H'(-lambda_i)=H_m'(-lambda_i).
Sum-of-exponentials approximation of a completely monotone kernel: for f(t)=integral e^(-tu) rho(u) du fit f(t) on [delta,1] by sum_(j=1)^p c_j e^(-u_j t) with nodes from trapezoid in u = e^x (Beylkin-Monzon) or optimal nodes (Braess-Hackbusch for 1/t, error decays geometrically in p); typical p of 20 to 40 gives 1e-10 over four decades, and p grows only like log(1/eps) log(1/delta).
Laplace transform of sum-of-exponentials fit: since L{e^(-u t)} = 1/(s+u), the fit yields an immediately usable rational approximation of F with real negative simple poles (a Stieltjes-type structure that guarantees positivity and passivity), and the residue positivity c_j > 0 is a certificate when the fit is by nonnegative least squares.
Pade delay approximation e^(-s tau): the diagonal [n/n] Pade of e^(-x) has error (n!)^2 x^(2n+1)/((2n)!(2n+1)!) (1/12 x^3 for n=1), is all-pass (unit modulus on the imaginary axis), and needs n of order |w|tau/2 + log(1/eps) to represent frequencies up to w; failure: n=1 or 2 gives phase error above 10 degrees past w tau about 2.
Delay with Thiran or rational-in-time approximations: for fixed bandwidth w_max use the Pade pair with the right half plane zeros (non-minimum phase) kept, or Thiran all-pass sections in discrete time; never approximate a delay by a low-order minimum-phase rational, since the right-half-plane zero pairs are essential to the phase.
Time-delay transfer functions with neutral parts: for F(s) = N(s)/(D(s) + sum e^(-s tau_k) D_k(s)) use root tracking of the quasi-polynomial by Chebyshev interpolation on pseudo-spectral discretization (Breda-Maset-Vermiglio) with spectral accuracy and about 20 to 40 collocation points per delay.
Rational approximation of irrational symbols by Zolotarev or AAA: sqrt(s) and log s on a frequency band [wa,wb] are approximated by degree-n rational functions with error decaying like exp(-c n/ln(wb/wa)) with c of order pi^2 (unchecked, Zolotarev theory); AAA over a logarithmic grid gives near-optimal poles automatically.
Hankel and Loewner realization from samples of F: arrange samples F(i w_k) in a Loewner matrix with left and right interpolation points, the SVD rank gives the order, and the realization is exact at all data points (Mayo-Antoulas); advantages over fits: no iteration, certificates by singular value gap.
Stieltjes continued fraction for completely monotone F: F(s) equals the Stieltjes continued fraction with positive coefficients c_k (c0/(s+) then c1/(1+) then c2/(s+) alternating, truncated at any depth) and its convergents yield monotone convergents bracketing F(s) from above and below, so each pair of convergents is a rigorous two-sided enclosure for s>0 (Stieltjes-Pade theory); use as a certified fallback when moments are known exactly.

Fractional-Order And Irrational Transfer Functions:
Oustaloup recursive approximation of s^alpha: for band [wb,wh] and order 2N+1, s^alpha ~ K prod_(k=-N)^N (s + w'_k)/(s + w_k) with w'_k = wb (wh/wb)^((k+N+(1-alpha)/2)/(2N+1)), w_k = wb (wh/wb)^((k+N+(1+alpha)/2)/(2N+1)), K = wh^alpha; ripple of the gain error about 1 dB with N=2 per decade for |alpha| < 1; fails outside the band (slope reverts to 0 or integer order) and for alpha near an integer where poles and zeros cancel.
Modified Oustaloup with band-edge correction: multiply the Oustaloup product by the factor (d s^2 + b wh s)/(d (1-alpha) s^2 + b wh s + d alpha) with common defaults b=10 and d=9, which removes the large gain ripple at the band edges and improves the in-band phase fit at the cost of a slightly higher order (default values are the widely used choice, not machine-checked here).
Matsuda-Fujii continued fraction of s^alpha: fit a continued fraction to samples |(j w)^alpha| at logarithmically spaced w; the result is a rational approximation of order 2 to 8 with real poles and zeros, exact at the sample points and requiring no band optimisation; weak when alpha<0 near -1 where the sample gain slope forces poles to cluster.
CRONE approximation: approximate a fractional-order or complex-order symbol over a band by a recursive distribution of real (or complex-conjugate) poles and zeros with common geometric ratio rho = (wh/wb)^(1/N); the benefit is phase flatness (iso-damping, gain-insensitive overshoot), at the price of an order of about 4 to 5 per decade of frequency.
Carlson-Halijak and Halley iteration for s^(1/q): rational iteration G_(i+1) = G_i ((q-m) G_i^2 + (q+m) F)/((q+m) G_i^2 + (q-m) F) approximates F^(m/q) with cubic convergence; the sqrt case is the Halley recursion y(y^2+3F)/(3y^2+F); each pass doubles or triples the degree of the rational function, so at most 3 passes before model reduction is needed.
Continued fraction expansion of sqrt(1+x) for diffusive symbols: sqrt(s+1) and sqrt(s) have continued fractions with real negative poles interlacing zeros, and truncation at order n agrees with the function to O(x^(n+1/2)); applied to RC line transfer functions this reproduces the Foster ladder structure and is passive by construction.
Diffusive representation of irrational operators: write F(s) = integral_0^inf mu(u)/(s+u) du (for example s^(-1/2) has mu(u) = u^(-1/2)/pi), discretise by Gauss-Jacobi or log-spaced trapezoid in u, giving a sum of first-order lags with positive weights (stable and passive); error exp(-c sqrt n) for sinc spacing, and the low-frequency end needs u down to 1/T.
Weighted-least-squares fit of F over a band: minimise sum_k w_k |F(i w_k) - R(i w_k)|^2 with R rational using Sanathanan-Koerner iteration or vector fitting (Gustavsen-Semlyen); convergence in 3 to 10 iterations, stability enforced by pole flipping, failure when starting poles are poorly spaced (use logarithmic start).
Mittag-Leffler function numerical evaluation: E_(a,b)(z) for |z| moderate is summed by Taylor, for large |z| by the asymptotic exponential series or by a numerically inverted Laplace transform (Garrappa 2015 uses Talbot on the Laplace form), matching what a fractional-order system simulation needs; cost 40 to 100 terms or 32 contour nodes (unchecked).
Grunwald-Letnikov and Lubich fractional memory: the time-domain fractional operator s^alpha is the generating-function convolution sum_k (-1)^k C(alpha,k) f(t-kh)/h^alpha with O(h) accuracy, or order p by Lubich weights from the generating function (delta(z))^alpha; memory cost O(n) per step is cut to O(log n) with sum-of-exponentials quadrature of the history (Lopez-Fernandez-Palencia-Schaedle), see inverse catalog Lubich chapter.
Frequency-domain check of a fractional fit: compare |R(i w)| and arg R(i w) with w^alpha and alpha pi/2 over the band on 20 points per decade; accept when gain error < 0.5 dB and phase error < 2 degrees (engineering acceptance, adjust per application); report out-of-band behaviour explicitly since the rational model has integer slope there.

Region Of Convergence And Abscissa Estimation:
Abscissa from the growth of data: sigma_c = limsup_(t->inf) ln|integral_0^t f| / t for non-absolutely convergent cases, and sigma_a = limsup ln|f(t)|/t for absolute convergence; estimate from a log-linear fit of the envelope of f on the last decade of the record and report the interval of the two.
Landau-Pringsheim principle: for nonnegative f the real point sigma_c is a singularity of F(s); locating it by Pade approximant poles of F around a real expansion point gives sigma_c without ever evaluating the integral near divergence, and a pole of the Pade approximant that is real and nearest to the right identifies the abscissa.
Ratio of moments estimator: for nonnegative f with exponential tail e^(-sigma t), the ratio m_(k+1)/(k m_k) of moments tends to 1/sigma_c, so a plot of that ratio against k gives the abscissa with error 1/k; the estimate breaks for tails dominated by sub-exponential factors t^p.
Strip of analyticity for two-sided transforms: for bilateral Laplace integrals the strip a < Re s < b comes from both tails, e.g. f=e^(-t^2) has the entire plane and f=1/(1+t^2) the strip |Re s| < 0 only; determine each edge by a one-sided growth fit, and check that the integrals converge at an interior point before use.
Numerical test for existence of the transform at a point: evaluate the truncated integral at T, 2T, 4T; if the values do not stabilise and the increments do not drop at least geometrically, the point lies left of the abscissa and the integral is invalid (not merely hard), a case where all quadrature fails by definition.
Exponential order from Phragmen-Lindelof: if F is analytic in a half plane and bounded there by C/(1+|s|^2) then f exists and is continuous of exponential order below the half-plane edge; use to certify the abscissa by bounding F on a vertical line, a common check for transfer functions from circuit simulators.
Relationship of poles and abscissa for rational F: the abscissa is the maximum real part among poles, with a pole of order m at a giving f ~ t^(m-1) e^(at); numerical pole location by companion eigenvalues is ill-conditioned for multiple poles, with errors of order eps^(1/m).
Bromwich line placement rule: the Bromwich line Re s = c must satisfy c > sigma_c with margin; an estimated abscissa with uncertainty delta needs c = sigma_c + max(delta, 1/T) for target time horizon T, a rule used by all inversion algorithms in the inverse catalog (see ROC diagnostics there).

Multidimensional, Sparse And Stochastic Methods:
Tensor-product Gauss-Laguerre for multivariate Laplace transform: F(s_1 through s_d) = prod_k (1/s_k) times the sum over index tuples of the products of weights w_(i_k) times f(x_(i_1)/s_1 through x_(i_d)/s_d); cost n^d evaluations, error stays at the one-dimensional level for functions analytic in each variable, impractical beyond d about 5.
Smolyak sparse-grid Laplace quadrature: combine nested or Gauss-Laguerre rules with Smolyak level l, reducing cost from n^d to O(n (log n)^(d-1)) for functions of bounded mixed derivatives; error O(n^(-r) (log n)^((d-1)(r+1))), losing efficiency when variables are strongly coupled (anisotropic grids help).
Quasi-Monte Carlo for random Laplace functionals: for E[e^(-s X)] with X=g(U), U uniform in [0,1]^d, a rank-1 lattice rule with n points (component-by-component constructed, product weights) gives error O(n^(-1+delta)) for functions of bounded mixed variation, versus n^(-1/2) for plain Monte Carlo, cost n evaluations; failure when g is unbounded or the integrand has kinks near boundaries.
Exponential tilting importance sampling: for E[e^(-sX)] with X heavy-tailed or rare-event dominated, sample under the tilted measure q_theta(x) proportional to e^(-theta x) p(x) with theta solving the saddle equation; reduces variance by orders of magnitude for s large (Siegmund, Cramer family), diagnostic is the effective sample size above 100.
Laplace transform of the lognormal distribution: no closed form exists; integral exp(-s e^(mu + sigma z)) phi(z) dz is evaluated by Gauss-Hermite after shifting the Gaussian to the saddle z0 where s sigma e^(mu+sigma z0) = -z0 type balance (Asmussen-Jensen-Rojas-Nieto approach), or by Talbot-type contour on the analytic continuation, accuracy 1e-12 with 30 nodes (statement unchecked).
Choudhury-Lucantoni-Whitt multi-dimensional transform inversion pair: the d-dimensional forward transform of a probability density along d vertical lines is evaluated via d nested Euler summations with error control by two-level comparison; cost M^d terms (M about 2 times 20), which sets the practical dimension limit near 3 to 4.
Fast sparse-matrix Laplace transforms of Markov and phase-type models: for phase-type distribution with generator T and initial vector a, F(s) = a (sI - T)^(-1) t0 is evaluated by one sparse solve per s (or one Krylov process serving all s via shift invariance: K_m(T,t0) is independent of s), cost m matrix-vector products for all s on a line.
Krylov subspace method for resolvent b^T (sI - A)^(-1) c: build the Lanczos tridiagonal T_m once and evaluate e1^T (sI - T_m)^(-1) e1 for all s at O(m) each, accuracy governed by Gauss-quadrature theory: the error equals the error of an m-node Gauss rule for the spectral measure, exponentially small when s is far from the spectrum.
Randomised moment estimates in high dimension: Hutchinson trace estimators with Rademacher vectors approximate trace of (sI - A)^(-1) with variance ||resolvent||_F^2, cost p solves for p probes, relative error about 1/sqrt(p) (Hutch++ attains O(1/p) with low-rank deflation).
Renewal and queueing transforms with intractable integrals: for G/G/1 waiting-time transforms from Pollaczek-Khinchine one solves the Wiener-Hopf factorization numerically by evaluating a contour integral (Abate-Whitt via Spitzer identity) with exponential accuracy, avoiding any need for closed-form service-time transforms.
Stochastic computation of Laplace transform of path functionals: E exp(-s integral_0^T V(X_t) dt) is the Feynman-Kac transform solving a PDE; either solve the PDE in s (elliptic problem for resolvent) or simulate paths with control variates, giving cost trade-off 1/eps^2 paths versus 1/eps^(d/2) mesh points.

Special-Function, Product And Convolution Cases:
Laplace transform of a Bessel-family argument t^2: L{J_0(a t^2)} has no elementary closed form; use the Mellin-Barnes route F(s) = sum_k (-1)^k (a/2)^(2k) (4k)!/((k!)^2 s^(4k+1)) as an asymptotic Watson series for s large, accurate when a/s^2 small (divergent series, optimum at k about s^2/(4a)).
Erfc and incomplete-gamma products: L{erfc(a/(2 sqrt t))} = e^(-a sqrt s)/s is tabulated, while L{erf(sqrt t) t^p} for non-integer p requires hypergeometric 2F1 forms; evaluate with series for |s|>1 or by Gauss-Jacobi quadrature in the substituted variable u = sqrt(t).
Laplace transform of a product f(t) g(t) by exponential-sum surrogate: approximate g by a sum of m exponentials and use L{f e^(-u_j t)}(s) = F(s+u_j) so the transform becomes a short sum over a known F; failure when g has oscillation without matching complex u_j, so use a complex exponential fit.
Laplace transform of the convolution of two data-only functions: L{f*g}=F G, so transform each by exact piecewise methods and multiply, avoiding the O(N^2) convolution in the time domain and the aliasing of FFT convolution.
Laplace transform of f(t)/t and of integrals in t: L{f/t} = integral_s^inf F(u) du requires the tail of F to be integrable; if F ~ c/s the integral diverges (f(0) nonzero), a diagnostic of a non-existent transform; compute by integrating F on [s, s+L] and adding the Watson tail.
Fox H function route: L{ t^(b-1) H^(m,n)_(p,q)(w t^k) } is again a Fox H function with the extra parameter pair (1-b,k) in the numerator list, so fractional-power arguments (stretched exponentials, Mittag-Leffler products) have closed forms in terms of H; numerical evaluation by the Mellin-Barnes integral with Talbot-type contour (Garrappa-Gorenflo style).
Random-sum compound transforms: for compound Poisson sums the transform is exp(lambda (phi(s)-1)) with phi the jump transform; when phi has no closed form evaluate phi by quadrature, and use the exp-form to preserve a certified positive-real bound on exponent via interval arithmetic.
Laplace transform of a delayed argument composite f(t-g(t)): no rule applies; discretise on a grid and apply exact piecewise weights, or expand g to first order in a time-varying delay and use variable-delay Pade chains (Pade chains of delay length above 10 are ill-conditioned).
Stieltjes function transform of power times log: L{t^p ln t} = (Gamma'(p+1) - Gamma(p+1) ln s)/s^(p+1), so any log factors reduce to derivatives of the Gamma function with respect to the exponent; for powers of log use higher derivatives obtained by Taylor jets (complex-step or Faa di Bruno), see derivative catalog jet entries.
Compositional rules for subordinated processes: if f(t) = integral_0^inf g(u) h(t,u) du the Laplace transform commutes with the subordination, F(s) = integral g(u) H(s,u) du; for Levy subordinators H = e^(-u psi(s)) with psi the Laplace exponent so F(s) = G-hat(psi(s)), a one-line closed form that needs no numerical transform at all.

Certification And Error Control For Forward Transforms:
Interval arithmetic for the Laplace integral: bound the tail by the monotone envelope M e^(-(Re s - a)T)/(Re s - a) and the finite part by validated Gauss-Legendre with an interval remainder from the 2n-th derivative bound, producing a guaranteed enclosure of F(s); cost about 5 to 10 times the unvalidated rule.
Residual check against a known neighbour: verify L{f'} = sF - f(0) numerically to the tolerance for the computed F, which independently tests the integrand evaluation and the quadrature rule, with failure of the identity at a given s revealing endpoint or discontinuity mistakes.
A posteriori estimate for adaptive Laplace quadrature: the local error estimate is |G_n - K_(2n+1)|^(3/2) scaled by the global tolerance factor, accepting a panel when local error is below tol * (panel length / total length); monitor rejected panel count, which above 30% signals a singularity.
Convergence monitoring of Gauss-Laguerre: compare n and 2n results and use the change as a pessimistic error estimate; for non-nested rules each doubling costs full evaluation, so prefer Gauss-Kronrod-Patterson extensions when rules need adaptive nesting (see Patterson rule, NUM).
Backward error viewpoint for sampled transforms: the computed F is the exact transform of a perturbed f with relative perturbation at most the quadrature error divided by the L1 weight, so a transform computed to 1e-10 is acceptable as data for downstream inversion only if the inversion amplification (see inv catalog) times 1e-10 is within the accuracy goal.
Cross-validation by two unrelated routes: compare the Gauss-Laguerre value with a double-exponential value on s in {0.5,2,8} and the Watson large-s series at s=50; disagreement beyond 1e-8 at any point triggers a diagnostic message, typically a mislocated singularity or a mistaken abscissa.
Condition number of the forward transform: perturbation delta f of relative size e in L1 norm weighted by e^(-sigma t) changes F by at most e times the weighted norm, so the forward map is well-conditioned in the weighted L1 norm, whereas as a map from F-values back to f it is exponentially ill-conditioned (see inverse catalog ill-posedness).

Software-Independent Standard Routines And Known Failures:
QUADPACK QAGI pattern for half lines: variable change t = (1-x)/x, 15-point Gauss-Kronrod on panels, Wynn epsilon over panel sums; known failure on oscillatory integrands e^(-st) cos(w t) with w much larger than s, where the epsilon extrapolation gives false confidence; QAWF-type Fourier integrals use integration between zeros plus epsilon.
QUADPACK QAWC and QAWS analogues for singular weights: when f has Cauchy-type or algebraic-logarithmic endpoint weights t^p ln t, product integration with modified Chebyshev moments handles them in O(n) per panel without loss; verify by comparing with the double-exponential result.
Double-exponential half-line rule counts: a rule with step h=1/8 and about 60 to 80 nodes reaches 1e-10 for e^(-t) type decay; if the integrand decays only algebraically use the variant t = exp(pi/2 sinh u) (the algebraic-decay form) which needs 100 to 200 nodes; failure for oscillatory tails of constant amplitude.
Counter-example for Gauss-Laguerre: f(t) = 1/(1+t^2) at s=1 has poles at t = +-i, so the n-point rule converges only algebraically (error well above 1e-6 for n=20, unchecked numerically) while a double-exponential rule reaches 1e-12 near 60 nodes; analyticity on the half line is not enough, f must be entire or of low growth order.
Counter-example for the final value theorem: F=1/(s^2+1) gives s F -> 0 as s -> 0 while sin t has no limit, and F=1/(s(s-1)) gives s F -> -1 while f grows like e^t; the theorem needs every pole of sF in the open left half plane, which one pole computation verifies before use.
FFT-based transform pitfalls: window leakage from truncation (jump at T) gives 1/w tails in F; apply a smooth taper such as sin^2 on the last 10% of the record or subtract the exponential tail model first, accepting bias O(taper width) in the low-frequency part.
Arbitrary-precision requirement for series methods: Watson-type and moment series involve cancellations of size e^(R s) or T^k/k!, so evaluate with working precision of at least digits(goal) + 0.43 R s digits, a rule that is exactly what multiprecision libraries use to give certified values.
Method selection summary for the forward transform: smooth decaying nonoscillatory -> Gauss-Laguerre n=20 to 40 after scaling; endpoint singular -> generalized Gauss-Laguerre or double-exponential; oscillatory -> Filon or Ooura-Mori; data only -> exact piecewise weights or NUFFT; large s only -> Watson; rational surrogate wanted -> Pade or sum-of-exponentials; irrational symbol -> Oustaloup or diffusive representation; high dimension -> sparse grid or QMC; certified -> interval Gauss with tail bound.

Quadrature On Special Weights And Half-Line Reformulations (Forward Transform):
Gauss-Jacobi on a compactified half line: substitute u = e^(-t) to map [0,inf) to (0,1] giving F(s) = integral_0^1 u^(s-1) f(-ln u) du, an integral with algebraic endpoint weight u^(s-1) that Gauss-Jacobi with beta = s-1 integrates exactly for polynomial f(-ln u); good for integer s and f polynomial in t, breaks when f(-ln u) has a logarithmic singularity at u=0 (then converges like n^(-2) only).
Generalized Gauss-Laguerre via Golub-Welsch cost: forming the n by n Jacobi matrix and solving the symmetric tridiagonal eigenproblem costs O(n^2), and weights come from the first components of the eigenvectors squared times mu_0 = Gamma(alpha+1); for n above 100 use the Glaser-Liu-Rokhlin O(n) asymptotic node computation to avoid accumulation of eigenvalue errors.
Gauss-Radau on the half line for a known value at the origin: fix a node at t=0 (Radau-Laguerre) when f(0+) is known and endpoint accuracy is needed, exact to degree 2n-2, error constant slightly larger than Gauss-Laguerre but removes the dependence on how well the polynomial fits f near the origin.
Stieltjes-Wigert and Pollaczek type weights for lognormal-like f: when f(t) = e^(-(ln t)^2/(2 v)) type, the natural orthogonal polynomials are Stieltjes-Wigert (indeterminate moment problem), so polynomial quadrature in t is non-convergent; transform in ln t and apply Gauss-Hermite or trapezoid, converging geometrically in the log variable.
Trapezoid in the log variable for decaying algebraic-singular f: with t = e^x the integral becomes integral e^(x) e^(-s e^x) f(e^x) dx whose integrand has double-exponential decay on the right and e^x on the left, so a truncated trapezoid with 70 to 100 nodes at h=0.25 reaches 1e-10 for algebraic endpoint power behaviour (unchecked count).
Hybrid rule for t^p singular and exponential tail: split at t=T0, use generalized Gauss-Laguerre with weight t^p below T0 scaled to the unit interval (Gauss-Jacobi) and Gauss-Laguerre on the tail; the cut location T0 balances n_J and n_L and is typically 2 to 3 mean decay lengths.
Quadrature with a known jump discontinuity set: for f with J jumps at ordered times t_1 through t_J integrate each smooth piece by its own rule (a jump anywhere inside a Gauss panel reduces its convergence to O(n^(-1))), and locate jumps by sorting zero crossings of an indicator or by differencing the data; the Gibbs effect of a missed jump limits accuracy to the jump size over n.
Integration by parts for weakly singular tails: raising the power of 1/s via L{f} = f(0)/s + L{f'}/s repeatedly produces an expansion with remainder integral of f^(k) e^(-st)/s^k, valid when f is differentiable k times and gives an error bound |remainder| <= sup|f^(k)|/s^(k+1) (for f^(k) bounded on [0,inf)) usable as a certified truncation for s large.
Exponentially weighted Chebyshev-Laguerre mapped quadrature: transform t = L (1+y)/(1-y) to the open interval (-1,1) and apply Gauss-Jacobi or Chebyshev on y with map parameter L tuned so the integrand's decay length equals L (Boyd rational Chebyshev TB_n functions), convergence geometric for f analytic in a half plane.
Clenshaw-Curtis on the mapped half line: with t = L(1+y)/(1-y), the nested Clenshaw-Curtis points allow reuse of data by doubling n (cost n+1 new evaluations at each doubling) and an integrated error estimate from coefficient decay; its main limitation is the endpoint y=1 where e^(-st) has an essential-singularity-like cutoff.
Adaptive Patterson nested Gauss rule: Gauss-Kronrod-Patterson extensions 1-3-7-15-31-63-127-255 points reuse every earlier node, offering degree-of-exactness up to 382 at 255 points and a built-in sequence of error estimates for smooth panels (see Patterson rule in the NUM part).
Multiple s values at once: for a family of M Laplace parameters with a common integrand f, use one common set of nodes in t (a quadrature adapted to the worst s) and apply M weight vectors; total cost n evaluations of f plus nM exponentials, which is the main saving over restarting quadrature for each s.

Series Resummation, Borel And Matching For Transform Asymptotics:
Borel-Laplace summation of a divergent Watson series: replace a_n n!/s^(n+1) by the Borel transform B(z) = sum a_n z^n, continue analytically (with Pade) beyond its radius, and recover F by integral_0^inf e^(-s z) B(z) dz along a direction avoiding Stokes rays; accuracy improves from e^(-R s) floor to 1e-10 at small s, failure on the Stokes line where the sum is ambiguous.
Pade-Borel and conformal-map Borel for resummation: map the Borel plane to the unit disc to move singularities away from the integration path (conformal Borel) and resum by Pade; the cost is a handful of rational evaluations plus one quadrature, giving gains of 4 to 8 digits over optimal truncation for factorially divergent series.
Hyperasymptotic (Berry-Howls) improvement: after truncating at the smallest term the remainder is itself a Stieltjes-type integral expressible as a late-term series with smooth Stokes multiplier (terminant); one hyperasymptotic stage reduces the error from e^(-R s) to e^(-2 R s) (standard idea of exponentially improved asymptotics, unchecked).
Smoothing across Stokes lines: the Stokes multiplier jumps from 0 to 1 across the Stokes ray in the sense of erfc(sigma), with width sqrt(s); apply Berry smoothing of the multiplier by an error function of width sqrt(s) in the angle, to avoid a discontinuity in the evaluated transform when s crosses the ray.
Matched asymptotics for the transform of a boundary-layer f: when f has two scales t ~ eps and t ~ 1, compute F by an inner Watson series (large s) and an outer small-s expansion and join at s about 1/sqrt(eps) using an additive composite, error O(eps) in the overlap, valid for f = g(t) + h(t/eps).
Differential-equation based transform of an asymptotic series: L{f} satisfies the transformed ODE; find the formal solution at s = infinity (Frobenius with power s^(-nu)) which reproduces the Watson series coefficients in O(n) operations without any integration, preferable when f(t) is only known through an ODE.
Euler transform for slowly convergent alternating Watson sums: replace sum (-1)^k a_k by iterated averages of partial sums (Euler-van Wijngaarden), cutting N terms to about 10 for 10 digits when a_k is smooth and positive; fails when a_k is oscillatory or has logarithmic decay (use Levin u).
Laplace method in several dimensions: for integral over R^d of g e^(-s phi), the leading term is g(x0) (2 pi/s)^(d/2) det(Hess phi(x0))^(-1/2) e^(-s phi(x0)), degenerate Hessians (det small) need the Pearcey-type uniform expansion; cost one Newton solve for x0 and one Hessian.
Uniform asymptotics for coalescing saddles: when two critical points merge, replace the Gaussian by an Airy function (Chester-Friedman-Ursell cubic map) so that the expansion remains accurate through the transition, with relative error O(1/s) uniformly (DLMF 2.8).
Asymptotic expansions with algebraic-logarithmic terms: for f ~ t^p ln t near 0 the Watson series acquires ln s terms with coefficients from derivatives of the Gamma function; the check is a numeric Richardson estimate of s^(p+1) F(s) against the closed form at s = 10, 20, 40.
Moment-generating function Cramer series: for f a probability density, ln F(-s) expansion in cumulants gives a convergent series only within the Cauchy radius of F at the origin; outside, use the saddle-point approximation of the density and Lugannani-Rice formula for tail probabilities (error O(1/n)).
Spot-checked numerical anchors for the forward transform: at s=1 the transform of e^(-t) is 1/2, of cos t is 1/2, and of 1/sqrt(pi t) is 1, so any new quadrature rule is tested first on these three at s in {0.5,1,4}, where the endpoint singular case must converge at the rate predicted for its reformulation.

Transform By Differential Equations, Matrices And Operators:
State augmentation for transforms of ODE solutions: when f(t) is the output of x' = A x + g, y = c^T x, the transform is F(s) = c^T (sI - A)^(-1) (x0 + G(s)) and needs no time-domain solve; for nonlinear x' = N(x) augment with the quadrature state q' = e^(-st) f(t), so F(s) = q(infinity) is obtained from one ODE integration to T (with embedded RK pair, FSAL, dense output) at the cost of one solve per s.
Matrix function Laplace transform: L{e^(At)} = (sI - A)^(-1) and L{f(A t)} for entire f is a rational-in-A series; evaluate by Krylov projection of the resolvent (m about 20 to 60) or by contour quadrature of the resolvent on a Hankel contour with 16 to 32 shifted solves, cost m sparse solves, exponential accuracy in the number of nodes.
Laplace transform of an operator semigroup: for a generator A of a C0-semigroup the Hille-Yosida identity (sI-A)^(-1) = L{T(t)} holds for Re s above the growth bound, so resolvent bounds ||(sI-A)^(-1)|| <= M/(Re s - w)^k certify the abscissa; non-normal A gives transient growth where the resolvent norm greatly exceeds 1/dist(s,spectrum).
Pseudospectral bound for a non-normal system: ||(sI-A)^(-1)|| large on a set near the imaginary axis signals that the abscissa from eigenvalues underestimates transient behaviour; compute the epsilon-pseudospectrum by shifted solves on a grid, with cost one SVD estimate or inverse Lanczos per grid point.
Evaluation of F(s) from a PDE: for time-dependent PDE u_t = L u with source, the transform U(s,x) solves the elliptic problem (s - L) U = u0 + S, so one spatial discretisation solve per s replaces time stepping; cost is that of a Helmholtz solve with complex shift, for which multigrid or shifted-Laplacian preconditioners keep iteration count independent of mesh size.
Transform of a delay differential system: for x'(t) = A x(t) + B x(t-tau) the symbol is (sI - A - B e^(-s tau))^(-1); solve through the characteristic matrix with one dense solve per s, and locate the rightmost characteristic root by pseudo-spectral discretisation to read off the abscissa.
Boundary integral representation of resolvents: for exterior Helmholtz and heat problems the Laplace-domain Green function has a closed form; evaluate the layer potentials with fast multipole or fast direct solvers for complex wavenumber, costing O(N log N) per s (see senior PDE catalogs for the integral-equation formulations).
Fast Laplace transform of piecewise-polynomial data by Taylor-jet differentiation: when f is given by a short Taylor expansion at each knot, F(s) is a sum over panels of e^(-s t_j) times sums of jet coefficients f_j^(k)/k! times I_k(s,h), where I_k = integral_0^h t^k e^(-st) dt is a lower incomplete gamma function; stable evaluation uses the recurrence in k with starting error e^(-s h) and downward stabilisation for |s| h < 1.
Transform of a Green's function expansion by eigenfunctions: u(x,t) = sum a_k phi_k(x) e^(-lam_k t) has U(s,x) = sum a_k phi_k(x)/(s+lam_k) with the sum accelerated by the Mittag-Leffler pole-sum rule or by Euler-Maclaurin of the spectral density; truncation at lam_K needs the Weyl-law count K ~ (lam_K)^(d/2).
Symbolic checking by a second table route: compute the same F(s) by rules (shift, scale, derivative, integration) from a related catalog pair and compare numerically at three complex s on a line; the check detects incorrect branch of fractional powers (s^(1/2) principal branch cut along the negative real axis) which is the most common slip.
Branch conventions for irrational symbols: all functions of s (sqrt(s), log s, s^alpha) use the principal branch with cut on (-inf,0]; for inversion the Hankel or Talbot contour must not cross the cut, so a Bromwich-type contour wraps around the origin (see inverse catalog branch cut chapter).
Complex-step and jet differentiation of F with respect to s: derivatives F^(k)(s) needed for moments and for t^k f transforms are obtained by Cauchy integral on a small circle (trapezoid with 16 to 32 points, exponential accuracy) rather than by finite differences, which lose 8 digits at the second derivative.

Method Selection By Function Class And Precision Law Summary (Forward Transform):
Entire f of low order and decaying: Gauss-Laguerre, error super-geometric in n (order-1 growth n=15 reaches double precision); cost n; precision need: none beyond double.
f with endpoint power and exponential decay: generalized Gauss-Laguerre or Gauss-Jacobi on the compactified variable; algebraic singularities cost no accuracy; verify by n to 2n comparison.
f oscillatory with frequency much greater than the decay rate: Filon, Levin, Ooura-Mori; cost independent of frequency; failure when oscillation phase is nonlinear without stationary phase handling (use Bleistein-Handelsman or Iserles-Norsett).
f algebraic decay (t^(-q), 1 < q < 2): quadrature on [0,T] plus asymptotic tail with c t^(-q) integral; the tail estimate has relative error O(1/T); the abscissa is 0 and the transform is non-analytic at the origin.
f entire of exponential type larger than the Laplace line: the integral diverges; shift the line right until convergent; no numerical quadrature repairs divergence, only analytic continuation of F by Pade from a convergent region.
f known by series only (small t): Watson for large s, then Pade or Borel for moderate s, then two-sided check against quadrature on [0,T] with the tail estimate.
f a data record: exact piecewise weights, NUFFT for irregular, Prony or pencil if an exponential structure is suspected, always with a tail model.
Heavy tailed probability density: no abscissa to the left of 0; F is not analytic at s=0 and moments are infinite; Karamata and Tauberian estimates relate tail index to the singular expansion (s^alpha with 0<alpha<1 means tail t^(-alpha-1)).
Transform of a sum of N components: linearity applied block-wise with block diagonal summation; to keep cost O(N + n M) evaluate each family by its own best rule and add; do not merge into one quadrature, since the worst component sets the node count.
Transform of a periodic-modulated decay f(t) = e^(-at) p(t): expand p in Fourier series and use shift rule per harmonic, F(s) = sum c_k/(s+a - i k w); truncation at |k| <= K where |c_K| < tol, giving a rational surrogate with 2K+1 poles on a vertical line.
Precision law of the finite-difference check at the abscissa: when s approaches the abscissa a with Re s - a = d the quadrature needs T of order ln(1/tol)/d, hence n of order T for Gauss-Laguerre; below d of 1e-3 the work grows like 1e3 and a shift-and-analytic-continuation strategy is cheaper.
Number of terms in a Laplace-domain rational surrogate: expect p of 8 to 12 poles for 1e-6 in a 3-decade band for a smooth transfer function, p of 40 for 1e-10 over 8 decades with logarithmic spacing; larger p demands multiprecision or barycentric forms to avoid ill-conditioned partial fractions.

Laplace Transform Validation Anchors And Cost Laws:
Known-pair test suite for any new transform routine: e^(-t), t^(1/2) (F = sqrt(pi)/(2 s^(3/2))), sin(t)/t (F = arctan(1/s)), J0(t) (F = 1/sqrt(s^2+1)), and erfc(1/(2 sqrt t)) (F = e^(-sqrt s)/s); a routine that passes the first three but fails J0 usually mishandles complex or branch arguments.
Order law for Gauss-Laguerre versus double-exponential: for entire f Gauss-Laguerre error decreases faster than any geometric rate, while double-exponential decays like exp(-c N/ln N) and sinc like exp(-c sqrt N); at equal node count of 60 the typical ranking for entire smooth f is Gauss-Laguerre best, for endpoint singular f double-exponential best.
Cost law for NUFFT line evaluation versus direct: N samples and M frequencies cost O(N M) direct and O(N log N + M log(1/eps)) fast, break-even near N M about 1e5 in practice (platform dependent, unchecked).
Dependence of FFT-based transform accuracy on the shift sigma: the aliasing error scales like e^(-sigma T)-type tail at the right end and e^(sigma T) amplification of noise at the left in the inverse direction; in the forward direction pick sigma at least a few multiples of the decay rate so the record decays by 1e-12 by T.
Sampling-theorem condition for FFT transform: F(sigma + i w) for |w| up to W requires sample spacing h <= pi/W; for a signal with content beyond W the transform near W is contaminated by folded content with magnitude of the tail of F above W, estimated by the decay of the last 10% of spectral values.
Complexity of rational surrogate construction: vector fitting costs O(N p^2) per iteration (N samples, p poles), AAA costs O(N p^3) total, Loewner costs O(N^3) in the worst case with randomised SVD reducing to O(N k^2); choose AAA when F is smooth with few features and vector fitting for multi-port data.
Test of positivity and passivity of a fitted F: check Re F(i w) >= 0 on a fine grid or Hamiltonian eigenvalues for positive-real certificates, and the fitted poles in the left half plane; non-passive fits cause blow-ups in later transient simulation, so enforcement (Gustavsen-Semlyen perturbation) is part of the method.
Reporting convention for numerical forward transforms: always return F, the abscissa estimate used, the tail bound, and the two-method difference, so downstream inversion knows the usable accuracy; entries without these are untrusted.
Precision floor of numerical forward transforms: absolute error is at least eps_machine * integral e^(-sigma t) |f| dt because of rounding in the sum, not smaller than 1e-16 times the L1 norm; for F with small values compared to its L1 norm (strong cancellation in oscillatory f) the relative error is eps times that ratio.
Relation to discrete catalogs: the discrete counterpart (Z-transform via e^(sT) = z, sampled-data and starred transform, bilinear map s = (2/T)(z-1)/(z+1)) is treated in the discrete-laplace catalog; this part gives the continuous fallbacks and refers to its chapters for the sampled-data aliasing law F*(s) = (1/T) sum_k F(s + i 2 pi k/T).
Link to Fourier fallbacks: the forward Laplace transform on the line Re s = sigma is the Fourier transform of e^(-sigma t) f(t), so the entries of FB_fourier (oscillatory quadrature, Filon, NUFFT, windowing and aliasing laws) apply with the damping shift; this catalog adds only the abscissa handling and the half-line reformulations.
