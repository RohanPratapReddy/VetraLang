Conventions: Bilateral Z{x[n]}(z) = X(z) = sum_(n=-inf..inf) x[n]*z**(-n) (ROC: r_1 < |z| < r_2); Unilateral Z_+{x[n]}(z) = sum_(n=0..inf) x[n]*z**(-n) (ROC: |z| > R). Laplace-to-Z sampling: z = e**(s*T); DTFT specialization: z = e**(i*w) on unit circle |z| = 1.

Linearity: Z{a*x[n] + b*y[n]}(z) -> a*X(z) + b*Y(z), ROC >= ROC(x) intersect ROC(y)
DTFT Specialization: X(z = e**(i*w)) -> DTFT{x[n]}(w) (when unit circle |z| = 1 lies in ROC)
Laplace Sampling Relation: Z{x(n*T)}(z) -> L{sum x(n*T)*delta(t - n*T)}(s) with z = e**(s*T)
Time Delay (Bilateral): Z{x[n - k]}(z) -> z**(-k) * X(z)
Time Delay (Unilateral, k > 0): Z_+{x[n - k]}(z) -> z**(-k)*X_+(z) + sum_(m=1..k) x[-m]*z**(m - k)
Time Advance (Unilateral, k > 0): Z_+{x[n + k]}(z) -> z**k * X_+(z) - sum_(m=0..k-1) x[m] * z**(k - m)
Scaling in z-Domain: Z{a**n * x[n]}(z) -> X(z / a), ROC: |a|*r_1 < |z| < |a|*r_2
Time Reversal: Z{x[-n]}(z) -> X(1 / z), ROC: 1/r_2 < |z| < 1/r_1
Complex Conjugation: Z{x*[n]}(z) -> X*(z*)
z-Domain Differentiation (n multiplication): Z{n * x[n]}(z) -> -z * dX(z)/dz
nth z-Domain Differentiation: Z{n**k * x[n]}(z) -> (-z * d/dz)**k X(z)
Accumulation (Discrete Integral): Z{sum_(k=-inf..n) x[k]}(z) -> X(z) / (1 - z**(-1))
Forward Difference: Z_+{Delta x[n]}(z) -> (z - 1)*X_+(z) - z*x[0]
Backward Difference: Z{nabla x[n]}(z) -> (1 - z**(-1)) * X(z)
Convolution in Time: Z{(x * y)[n]}(z) -> X(z) * Y(z)
Multiplication in Time: Z{x[n] * y[n]}(z) -> (1/(2*pi*i)) * oint_C X(v)*Y(z/v) * v**(-1) dv
Initial Value Theorem (causal): x[0] -> lim_(z->inf) X(z)
Final Value Theorem (causal): lim_(n->inf) x[n] -> lim_(z->1) (1 - z**(-1)) * X(z) (poles of (1-z**(-1))*X(z) inside |z| < 1)
Parseval's Theorem: sum_(n=-inf..inf) x[n]*y*[n] -> (1/(2*pi*i)) * oint_C X(v)*Y*(1/v*) * v**(-1) dv


Z-Transforms Table:

| expression (sequence x[n]) | z-transform X(z) and ROC |
|----------------------------|--------------------------|
| **Impulses, steps, powers, and factorials** | |
| delta[n] | 1, all z in C |
| delta[n - k] (k >= 0) | z**(-k), \|z\| > 0 |
| delta[n + k] (k > 0) | z**k, \|z\| < inf |
| u[n] (unit step, n >= 0) | 1 / (1 - z**(-1)) = z / (z - 1), \|z\| > 1 |
| -u[-n - 1] (anti-causal step) | 1 / (1 - z**(-1)), \|z\| < 1 |
| u[n] - u[n - N] (rectangular pulse 0..N-1) | (1 - z**(-N)) / (1 - z**(-1)), \|z\| > 0 |
| n * u[n] (unit ramp) | z**(-1) / (1 - z**(-1))**2 = z / (z - 1)**2, \|z\| > 1 |
| n**2 * u[n] | z*(z + 1) / (z - 1)**3, \|z\| > 1 |
| n**k * u[n] | (-z * d/dz)**k (z / (z - 1)), \|z\| > 1 |
| C(n + k - 1, k - 1) * a**n * u[n] | 1 / (1 - a*z**(-1))**k = z**k / (z - a)**k, \|z\| > \|a\| |
| C(N, n) * u[n] | (1 + z**(-1))**N, \|z\| > 0 |
| **Exponentials and logarithms** | |
| a**n * u[n] | 1 / (1 - a*z**(-1)) = z / (z - a), \|z\| > \|a\| |
| -a**n * u[-n - 1] | 1 / (1 - a*z**(-1)), \|z\| < \|a\| |
| n * a**n * u[n] | a*z**(-1) / (1 - a*z**(-1))**2 = a*z / (z - a)**2, \|z\| > \|a\| |
| a**\|n\| (\|a\| < 1) | (1 - a**2) / ((1 - a*z**(-1))*(1 - a*z)), \|a\| < \|z\| < 1/\|a\| |
| a**n / n! * u[n] | e**(a / z), \|z\| > 0 |
| 1 / n * u[n - 1] | -ln(1 - z**(-1)) = ln(z / (z - 1)), \|z\| > 1 |
| a**n / n * u[n - 1] | ln(z / (z - a)), \|z\| > \|a\| |
| H_n * u[n - 1] (harmonic numbers) | -ln(1 - z**(-1)) / (1 - z**(-1)), \|z\| > 1 |
| **Trigonometric and hyperbolic** | |
| cos(w0*n) * u[n] | (1 - cos(w0)*z**(-1)) / (1 - 2*cos(w0)*z**(-1) + z**(-2)), \|z\| > 1 |
| sin(w0*n) * u[n] | sin(w0)*z**(-1) / (1 - 2*cos(w0)*z**(-1) + z**(-2)), \|z\| > 1 |
| r**n * cos(w0*n) * u[n] | (1 - r*cos(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)), \|z\| > \|r\| |
| r**n * sin(w0*n) * u[n] | r*sin(w0)*z**(-1) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)), \|z\| > \|r\| |
| cosh(a*n) * u[n] | (1 - cosh(a)*z**(-1)) / (1 - 2*cosh(a)*z**(-1) + z**(-2)), \|z\| > e**(\|a\|) |
| sinh(a*n) * u[n] | sinh(a)*z**(-1) / (1 - 2*cosh(a)*z**(-1) + z**(-2)), \|z\| > e**(\|a\|) |
| **Special discrete sequences and generating functions** | |
| F_n * u[n] (Fibonacci) | z / (z**2 - z - 1), \|z\| > (1 + sqrt(5))/2 |
| C_n * u[n] (Catalan numbers) | (1 - sqrt(1 - 4/z)) / (2/z), \|z\| > 4 |
| P_n(x) * u[n] (Legendre) | z / sqrt(z**2 - 2*x*z + 1) (branch with sqrt ~ z as z -> inf; \|x\| <= 1), \|z\| > 1 |
| T_n(x) * u[n] (Chebyshev 1st kind) | z*(z - x) / (z**2 - 2*x*z + 1), \|z\| > 1 |
| U_n(x) * u[n] (Chebyshev 2nd kind) | z**2 / (z**2 - 2*x*z + 1), \|z\| > 1 |
| L_n(x) * u[n] (Laguerre) | (z / (z - 1)) * e**(-x / (z - 1)), \|z\| > 1 |
| I_n(a) (Modified Bessel, bilateral) | e**((a/2)*(z + 1/z)), \|z\| > 0 |

==================== ADVANCED ====================

Advanced Z-Transform Rules:

Multidimensional Z-Transform: Z_d{x[n_1..n_d]}(z_1..z_d) -> sum x[n_1..n_d] * prod_k z_k**(-n_k)
Matrix Power Sequence: Z_+{A**n * u[n]}(z) -> (I - z**(-1)*A)**(-1) = z*(z*I - A)**(-1), |z| > rho(A)
Discrete LTI Transfer Matrix: H(z) -> C * (z*I - A)**(-1) * B + D
Bilinear (Tustin) s-to-z Map: s -> (2/T) * (1 - z**(-1)) / (1 + z**(-1))
Probability Generating Function: G_X(z) = E[z**X] -> Z_+{p_k}(1 / z)
Discrete Fractional Difference: Z{Delta**alpha x[n]}(z) -> (1 - z**(-1))**alpha * X(z)
Chirp Z-Transform (Bluestein): X(z_k) = sum x[n]*A**(-n)*W**(n*k) -> O(N log N) via FFT

Probability, Activation, and Matrix Z-Transforms:

| expression | z-transform X(z) |
|------------|------------------|
| Poisson(lambda) PMF (z -> 1/z for PGF) | e**(lambda * (z**(-1) - 1)), \|z\| > 0 |
| Binomial(N, p) PMF | (1 - p + p*z**(-1))**N, \|z\| > 0 |
| Geometric(p) PMF (support >= 1) | p*z**(-1) / (1 - (1 - p)*z**(-1)), \|z\| > 1 - p |
| NegativeBinomial(r, p) PMF | (p / (1 - (1 - p)*z**(-1)))**r, \|z\| > 1 - p |
| ReLU(n*T) * u[n] | T * z / (z - 1)**2, \|z\| > 1 |
| A**n * u[n] (matrix) | z * (z*I - A)**(-1), \|z\| > rho(A) |

==================== Z-TRANSFORM CALCULATOR COVERAGE ====================

Core Z-Transform Calculator Rules:

Linearity: Z{a*x + b*y} -> a*Z{x} + b*Z{y}
Delay: Z{x[n-k]*u[n-k]} -> z**(-k)*X(z)
Advance: Z_+{x[n+1]} -> z*X(z) - z*x[0]
Damping: Z{a**n * x[n]} -> X(z / a)
n-Multiplier: Z{n * x[n]} -> -z * dX/dz
Convolution: Z{x * y} -> X(z) * Y(z)

Rational & Sampled Pairs:

| expression | z-transform X(z) |
|------------|------------------|
| (-1)**n * u[n] | z / (z + 1), \|z\| > 1 |
| n * (-1)**n * u[n] | -z / (z + 1)**2, \|z\| > 1 |
| (a**n - b**n) / (a - b) * u[n] | z / ((z - a)*(z - b)), \|z\| > max(\|a\|, \|b\|) |
| cos(pi*n/2) * u[n] | z**2 / (z**2 + 1), \|z\| > 1 |
| sin(pi*n/2) * u[n] | z / (z**2 + 1), \|z\| > 1 |

==================== SENTINEL ACTIVATION LIBRARY (deep_learning/activations) ====================

Scope: Sampled causal Z-transforms Z_+{f(n*T)*u[n]}(z) for all 318 Sentinel activation families from derivatives.md / integrals.md / fourier-transforms.md / laplace-transforms.md.

Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants)

| expression | sampled z-transform X(z) and ROC |
|------------|----------------------------------|
| **ReLU family (z = ai*x+bi; derivatives are wrt x; Parametric* variants identical with per-channel ai,bi)** | |
| ReLU (=ReLUActivation): max(0,z); z=ai*x+bi | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ReLU |
| ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ELU |
| SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SLU |
| ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ReSP |
| PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PReNU |
| NLReLU: log(a*max(0,z)+1); z=ai*x+bi | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for NLReLU |
| SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SineReLU |
| MinSin: sin(z) if z>=0 else z; z=ai*x+bi | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for MinSin |
| VLU: max(0,z)+a*sin(b*z); z=ai*x+bi | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for VLU |
| SoftModT: z*tanh(z/a); z=ai*x+bi | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for SoftModT |
| SigLU: z if z>=0 else tanh(z); z=ai*x+bi | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for SigLU |
| SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SaRa |
| REU: z if z>=0 else a*z*exp(z); z=ai*x+bi | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for REU |
| ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ADA |
| LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LADA |
| OAF: max(0,z)+z*sigma(z); z=ai*x+bi | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for OAF |
| FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FlattedTSwish |
| RePU: z**p if z>=0 else 0; z=ai*x+bi | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePU |
| LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogLU |
| **Sigmoid family** | |
| Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for Sigmoid |
| GainSigmoidActivation: gain/(1+alpha*exp(-beta*x)) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GainSigmoidActivation |
| Tanh / TanhActivation: gain*tanh(a*x+b) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for Tanh |
| ArcTanActivation: gain*atan(a*x+b) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ArcTanActivation |
| SigmoidAlgebraic: sigma(t) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SigmoidAlgebraic |
| TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TripleStateSigmoidActivation |
| SRSActivation: x/(x/a+exp(-x/b)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SRSActivation |
| SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SCActivation |
| HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HexpoActivation |
| SincSigmoid: sin(sigma(x))/sigma(x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SincSigmoid |
| SigmoidGumbelActivation: sigma(x)*exp(-exp(-x)) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SigmoidGumbelActivation |
| NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x)) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for NewSigmoidActivation |
| RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x))) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RootASigmoidActivation |
| LogLogActivation / Gompertz: exp(-exp(-x)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogLogActivation |
| CLogLogActivation: 1-exp(-exp(-x)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CLogLogActivation |
| CLogLogMActivation: 1-sc*exp(-pw*exp(-x)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CLogLogMActivation |
| SechSigActivation: (x+1/cosh(x))*sigma(x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SechSigActivation |
| PSechSigActivation: (x+a/cosh(x+a))*sigma(x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PSechSigActivation |
| TanhSigActivation: (x+tanh(x))*sigma(x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TanhSigActivation |
| PTanhSigActivation: (x+a*tanh(x+a))*sigma(x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PTanhSigActivation |
| MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MSAF |
| RootSigActivation: a*x/(1+sqrt(1+(a*x)**2)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RootSigActivation |
| VariantRootSigActivation: x/(abs(x)+a) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for VariantRootSigActivation |
| StretchedExponential: exp(-abs(x)**beta) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for StretchedExponential |
| BetaSoftplus: log(1+exp(bb*x))/bb | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for BetaSoftplus |
| AlgebraicSigmoid: x/sqrt(1+x**2) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for AlgebraicSigmoid |
| S3: sigma(x) if x<0 else x/(1+abs(x)) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for S3 |
| S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for S4 |
| **Weighted sigmoid family (z = a*x+b; derivatives wrt x)** | |
| SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SILU |
| GainSILUActivation: x*gain/(1+alpha*exp(-beta*x)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GainSILUActivation |
| GELU / GELUActivation (erf): x*Phi(u) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GELU |
| GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3))) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for GELUActivation |
| GELUActivation (sigmoid approx): x*sigma(1.702*x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GELUActivation |
| SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2))) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SGELUActivation |
| CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CaLUActivation |
| LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LaLUActivation |
| CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CoLUActivation |
| TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TripleStateSwishActivation |
| GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GeneralizedSwishActivation |
| ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ExponentialSwishActivation |
| DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for DerivativeSigmoidActivation |
| GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GiSHActivation |
| LogishActivation: z*log(1+sigma(z)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for LogishActivation |
| LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogLogishActivation |
| ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ExpExpishActivation |
| SelfArctanActivation: z*atan(z); z=a*x+b | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SelfArctanActivation |
| PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PLogishActivation |
| PhishActivation: z*tanh(z*Phi(z)); z=a*x+b | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for PhishActivation |
| SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SuishActivation |
| TSReLUActivation: z*tanh(sigma(z)); z=a*x+b | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for TSReLUActivation |
| TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for TBSReLUActivation |
| LogSigmoidActivation: log(sigma(z)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for LogSigmoidActivation |
| dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for dSiLUActivation |
| DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for DoubleSiLUActivation |
| MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MSiLUActivation |
| TSiLUActivation: tanh(z*sigma(z)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TSiLUActivation |
| ASiLUActivation: atan(z*sigma(z)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ASiLUActivation |
| SwATActivation: z*sigma(atan(z)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SwATActivation |
| RSechActivation: z/cosh(z); z=a*x+b | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for RSechActivation |
| LiSHTActivation: z*tanh(z); z=a*x+b | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for LiSHTActivation |
| SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SoftPlusActivation |
| SmishActivation: a*zz*tanh(log(1+sigma(b*zz))) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SmishActivation |
| MishActivation: z*tanh(log(1+exp(z))); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MishActivation |
| TanhExpActivation: z*tanh(exp(z)); z=a*x+b | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhExpActivation |
| SerfActivation: z*erf(log(1+exp(z))); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SerfActivation |
| EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EANAFActivation |
| SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SinSigActivation |
| SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SiELUActivation |



Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families

| expression | sampled z-transform X(z) and ROC |
|------------|----------------------------------|
| **MaxSig family (x := ai*x+bi pre-affine; d/dx_in = ai * d/dx)** | |
| MaxSig: max(x, sigma(x)) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MaxSig |
| ThLU: x if x >= 0 else tanh(x/2) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ThLU |
| DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for DiffELU |
| SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326 | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SELU |
| RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1 | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RSigELU |
| RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1 | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RSigELUD |
| HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1 | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for HardReLUE |
| ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ELiSH |
| HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HardELiSH |
| LSReLU: x/(1+\|x\|) for x <= 0; x for 0 < x < b; log(a*x+1) + \|log(a*b+1) - b\| for x >= b | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for LSReLU |
| EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \|a\|**x)) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for EACU |
| LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0 | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for LReLU |
| IpLU: x for x >= 0 else 1/(1+\|x\|**a) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for IpLU |
| PoLU: x for x >= 0 else (1-x)**(-a) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PoLU |
| **Softmax family (Jacobians; p = softmax output over dim; s = support indicator)** | |
| SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftmaxActivation |
| BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for BetaSoftmaxActivation |
| SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftMax2d |
| SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftMin |
| LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogSumExp |
| Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\|S\|, S = {i: 1 + k*x_(k) > sum_{j<=k} x_(j)} | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Sparsemax |
| Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1 | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Entmax1_5 |
| EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EntmaxBisect |
| **Square-based family** | |
| SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SQMAX |
| **Misc: exp/log/special/pow** | |
| SoftPlus: ln(1 + e**x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SoftPlus |
| Exponential: e**(-x) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Exponential |
| ETanh: a*e**x*tanh(x) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ETanh |
| Symexp: sign(x)*(e**\|x\| - 1) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Symexp |
| LAF: 1 + sign(x)*ln(\|x\|) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LAF |
| LogCosh: ln(cosh(x)) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for LogCosh |
| GudermannianFunction: (2/pi)*atan(sinh(x)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GudermannianFunction |
| Arctid: atan(x)**2 - x | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Arctid |
| CombHSine: sinh(a*x) + asinh(a*x) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CombHSine |
| ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\|x\|) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ModifiedArcSinh |
| HyperSinh: sinh(x)/3 for x > 0 else x**3/4 | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HyperSinh |
| HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for HcLSH |
| HybridReLUSigmoid: relu(x) + x*sigma(x) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for HybridReLUSigmoid |
| Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for Snake |
| SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SBAF |
| PUAF: \|x\|**a for x > c; \|x\|**a*g(x) for -c <= x <= c, g = (c+x)**b/((c+x)**b + (c-x)**b); 0 for x < -c | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PUAF |
| ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ArandaOrdaz |
| PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PMAF |
| PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \|x\| > a else exp(-(x/b)**2) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PRBF |
| Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i | rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for Polyexp |
| Wave: (1 - x**2)*e**(-a*x**2) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Wave |
| NCU: x - x**3 | rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for NCU |
| SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3 | rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for SPOCU |
| **Misc: probability / inverse special functions** | |
| Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Probit |
| Logit: ln(x/(1-x)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Logit |
| **Misc: sigmoid/softplus-based** | |
| SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SmoothHardTanh |
| NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0 | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for NIPUNA |
| **Misc: trig / Sinc / wavelets / RBF** | |
| Sinc: sin(pi*x)/(pi*x), f(0)=1 | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for Sinc |
| MexicanHatTanh: tanh(x)*cos(omega*x) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for MexicanHatTanh |
| WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t) | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for WaveletActivation |
| UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u} | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for UniversalQuantumActivation |
| MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e] | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MultiQuadratic |
| InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e] | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for InverseMultiQuadratic |
| **Misc: chaotic maps** | |
| ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ChaoticActivations |
| ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim) | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ChaoticActivations |
| ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim) | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ChaoticActivations |
| ECTR: mode regular: max(tanh(ln(\|x\|+eps)), relu(x)) = x for x > 0; (x**2-1)/(x**2+1) for x < -1; 0 for -1 <= x <= 0; mode lstm: a*(tanh(x**2) + relu(x)) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ECTR |
| **Misc: KDAC / kWTA / reductions** | |
| KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for KDAC |
| kWTA: x_i if i in topk(x, k, dim) else 0 | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for kWTA |
| VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for VBAF |



Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup)

| expression | sampled z-transform X(z) and ROC |
|------------|----------------------------------|
| **Adaptive/ComplexActivations: sums of learned units, maxout-style, kernel** | |
| VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for VAFSplineInterpolationAF |
| DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for DY_ReLU |
| RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \|\|x-b\|\|_2 over dim (keepdim); step: y = 1[a*x+b<=0]; mod: y = sqrt(r**2 + b**2), r = \|\|x-a\|\|_2 | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RandNNAcT |
| KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for KernelAcT |
| **Adaptive/EIS: exponential-integral-style rational/softplus family** | |
| EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for EIS_General |
| EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for EIS1 |
| EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for EIS2 |
| EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EIS3 |
| **Adaptive/FractionallyAdaptive: Grunwald-Letnikov fractional derivatives (Gamma-weighted)** | |
| FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k | fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalAdaptiveAF |
| FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z)) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalSoftPlus |
| FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for FractionalTanh |
| FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalSILU1 |
| FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalSILU2 |
| FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2))) | fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalGELU1 |
| FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z) | fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalGELU2 |
| FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1) | fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalELU |
| FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalALU |
| FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FractionalReLU |
| FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5 | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FractionalLReLU |
| FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5 | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FractionalPReLU |
| ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ApproxFractionalALU |
| **Adaptive/LocallyAdaptive: base wrapper** | |
| LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for LAAF |
| **Adaptive/NeuronAdaptive: multi-term per-element learned** | |
| NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for NeuronAdaptiveAF |
| SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SpecialNAF |
| **Adaptive/Piecewise: piecewise-linear, lookup tables, maxout** | |
| MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MTLU |
| CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for CPN |
| Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for Variant_CPN |
| LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LuTU |
| Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for Variant_LuTU |
| Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Maxout |
| Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Maxout_ |
| **Adaptive/Mixture: ensembles of base activations f_i (frozen), N terms** | |
| ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ABU |
| MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MoGU_ |
| MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MinMaxABU |
| TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TCA |
| TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TCAv2 |
| APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for APAF |
| GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GABU |
| DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for DeepKroneckerNN |
| RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for RowdyAF |
| SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SLAF |
| ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i | rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for ChPAF |
| LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i | rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for LPAF |
| HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i | rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for HPAF |
| MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MoGU |
| FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency) | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for FourierSeries |
| PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PAU |
| SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SafePAU |
| RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RPAU |
| ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ERA |
| OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i) | rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for OPAU |
| SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SafeOPAU |
| **Adaptive/Misc: special-function, spline, RBF, kernel and iterative units** | |
| ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ARBF |
| PGELU: y = x*Phi(x/a), per-element a | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PGELU |
| GEU: y = Phi(x/a), per-element a (Gaussian error unit) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GEU |
| SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents | fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for SGT |
| MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for MeLU |
| APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for APLU |
| APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for APALU |
| SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SPLASH |
| MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for MBA |
| SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SIAF |
| SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SplineInterpolationAF |
| TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TruG |
| ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ARiA |
| MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d | fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for MWF |
| ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered) | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ExpCos |
| AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for AdaptiveGabor |
| IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for IterativeRefractoryReLU |
| RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for RefractoryReLU |
| OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for OGAB |
| RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for RationalTanh5_4 |
| AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for AdACT |
| MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16 | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for MetaACON |


Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units

| expression | sampled z-transform X(z) and ROC |
|------------|----------------------------------|
| **Adaptive/Relu** | |
| PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for PReLU |
| FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FunPReLU |
| SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SAU |
| SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2 | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SMU |
| ErfReLU: x if x>=0 else a*erf(x) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ErfReLU |
| RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RMAF |
| PVLU: relu(x) + a*sin(b*x) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for PVLU |
| HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for HexaReLU |
| NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for NParameterSplineReLU |
| SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftExponential |
| PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PDELU |
| EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EDELU |
| PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for PELU |
| AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for AdaptiveCombinationReLU |
| RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePSKU |
| RePSHU: 2*x - RePSKU(x) if x>=b else 0 | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePSHU |
| RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePSU |
| PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PFPLUS |
| ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5] | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ReLTanh |
| BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for BLU |
| ReBLU: BLU(x) if x>0 else 0 | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ReBLU |
| AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for AOAF |
| DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for DReLU |
| ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ChaoticReLU |
| AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for AELU |
| **Adaptive/SAVEInspiredActivations** | |
| SAVEInspiredSin: a*sin(b*x+c) | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for SAVEInspiredSin |
| SAVEInspiredExp: a*e**(b*x) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SAVEInspiredExp |
| SAVEInspiredPow: a*x**(1-b) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SAVEInspiredPow |
| SAVEInspiredPowReLU: a*relu(x)**b | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredPowReLU |
| SAVEInspiredExpSig: e**x/(1+e**(-a*x)) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SAVEInspiredExpSig |
| SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d)) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredLinDiv |
| SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredFuncReLU |
| SAVEInspiredReluFunc: relu(f_1(x)*f_2(x)) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredReluFunc |
| **Adaptive/Sigmoid** | |
| AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2 | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for AdaptiveSigmoid |
| ASSF: sigma(a*x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ASSF |
| TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhSoft |
| TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1 | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TanhSoft1 |
| TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8 | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhSoft2 |
| TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1 | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhSoft3 |
| PSF: sigma(x)**m | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PSF |
| GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8 | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GRA |
| **Adaptive/Softmax** | |
| TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TunedSoftmax |
| LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LNORM |
| GLSoftmax: softmax(LNORM(x)) over dim | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GLSoftmax |
| PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PNORM |
| GPSoftmax: softmax(PNORM(x)) over dim | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GPSoftmax |
| FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for FunctionalSoftMax |
| **Adaptive/SquareRoot** | |
| MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MSRF |
| StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for StepPlus |
| BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for BipolarPlus |
| SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SReLUPlus |
| TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TSAFPlus |
| HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HardShrinkPlus |
| MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MeLUPlus |
| ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ELUPlus |
| SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SignReLU |
| SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SignReLUPlus |
| MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MishPlus |
| **Adaptive/WeightedSigmoid** | |
| AdaptiveSwish: x*sigma(a*x) (uses ASSF) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for AdaptiveSwish |
| ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ACON_B |
| ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ACORN_C |
| PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PATS |
| AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for AQuLU |
| SinLU: (x + a*sin(b*x))*sigma(x) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SinLU |
| ErfAct: x*erf(a*e**(b*x)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ErfAct |
| PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PSerf |
| Swim: 0.5*x*(1 + a*x/sqrt(1+x**2)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Swim |
| **Complex** | |
| ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexActivation |
| ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ModReLU |
| zReLU: z if 0<=arg(z)<=pi/2 else 0 | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for zReLU |
| ComplexSigmoid: 1/(1+e**(-z)) (holomorphic) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexSigmoid |
| ComplexTanh: sinh(z)/cosh(z) (holomorphic) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ComplexTanh |
| ComplexSiLU: z*sigma(z) (holomorphic) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexSiLU |
| ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexSoftplus |
| ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexMish |
| ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option) | sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ComplexGELU |
| ComplexSoftsign: z/(1+abs(z)) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexSoftsign |
| ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexGLU |
| ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexLogSigmoid |
| ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire) | rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ComplexSinc |
| ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexSoftmax |
| ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexLogSoftmax |
| ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexCustomStringActivationLayer |
| **ConvolutionActivations** | |
| ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ConvolutionActivation |
| **GatedLinearUnits** | |
| GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GatedLinearUnits |
| GLUActivation: f1(x1)*f2(x2) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GLUActivation |
| GTUActivation: tanh(x1)*sigma(x2) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GTUActivation |
| ReGLUActivation: x1*relu(x2) | sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ReGLUActivation |
| GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GEGLUActivation |
| SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SwiGLUActivation |
| EGLUActivation: x1*e**(-x2**2) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EGLUActivation |
| LiGLUActivation: x1*x2 (bilinear) | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LiGLUActivation |
| SEGLUActivation: sigma(x1)*e**(x2) | sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SEGLUActivation |
| CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k | sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CustomStringActivationLayer |





==================== POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND ====================

Advanced Domain Z-Transforms:

| expression | z-transform |
|------------|-------------|
| FIR polynomial sum_(k=0..M) b_k * delta[n - k] | sum_(k=0..M) b_k * z**(-k) |
| IIR rational filter | B(z) / A(z) = (sum b_k z**(-k)) / (1 + sum a_k z**(-k)) |
| Discrete-time state-space (A, B, C, D) | C * (z*I - A)**(-1) * B + D |
| Toeplitz operator T(a) | symbol X(e**(i*w)) = sum a_k * e**(-i*k*w) (Z-transform on \|z\|=1) |
| ARMA(p, q) innovation filter | Theta(z) / Phi(z) |
| Kalman steady-state spectral factorization | S_yy(z) = sigma_e**2 * H(z) * H(1/z) |


==================== EXTENDED Z-TRANSFORM HANDBOOK: THEORY, PAIRS, SYSTEMS, ALGORITHMS, STOCHASTIC, MULTIDIMENSIONAL AND ML ====================

Z-Transform Definitions, Existence and ROC Theory (Extended):

Two-Sided Z-Transform Definition: X(z) = sum_(n=-inf..inf) x[n]*z**(-n), defined at those z in C where the series converges absolutely (a Laurent series in z)
One-Sided (Unilateral) Z-Transform Definition: X_+(z) = sum_(n=0..inf) x[n]*z**(-n) = two-sided transform of x[n]*u[n]; ROC is an exterior |z| > R_+ (including z = inf)
Unilateral Equals Bilateral For Causal Sequences: x[n] = 0 for n < 0 -> X_+(z) = X(z) with the same ROC
Laurent Splitting of the Two-Sided Transform: X(z) = X_c(z) + X_a(z), X_c(z) = sum_(n=0..inf) x[n]*z**(-n) converges for |z| > R_c, X_a(z) = sum_(n=-inf..-1) x[n]*z**(-n) converges for |z| < R_a; ROC = {R_c < |z| < R_a} (empty if R_c >= R_a)
Cauchy-Hadamard Radii of Convergence: R_c = limsup_(n->inf) \|x[n]\|**(1/n), 1/R_a = limsup_(n->inf) \|x[-n]\|**(1/n)
ROC Is an Annulus: ROC = {z: r_1 < \|z\| < r_2}, 0 <= r_1 < r_2 <= inf, or empty; behavior on the boundary circles must be checked separately
ROC Contains No Poles: X(z) is analytic (holomorphic) inside the ROC, so no pole of X(z) lies in the ROC; for rational X(z) the ROC boundaries are pole magnitudes
Number of Possible ROCs of a Rational X(z): a rational X(z) whose poles have k distinct magnitudes admits k + 1 annular regions (including the interior disc and the exterior region), each giving a different sequence
Right-Sided Sequence ROC: x[n] = 0 for n < N_1 -> ROC = {\|z\| > r_1}; includes z = inf iff N_1 >= 0
Left-Sided Sequence ROC: x[n] = 0 for n > N_2 -> ROC = {\|z\| < r_2}; includes z = 0 iff N_2 <= 0
Causal Sequence ROC: x[n] = 0 for n < 0 -> ROC = {\|z\| > r_1} including z = inf, and x[0] = X(inf)
Anti-Causal Sequence ROC: x[n] = 0 for n > 0 -> ROC = {\|z\| < r_2} including z = 0, and x[0] = X(0)
Finite-Duration Sequence ROC: x[n] = 0 outside N_1 <= n <= N_2 -> ROC is the whole plane except z = 0 (excluded iff N_2 > 0) and z = inf (excluded iff N_1 < 0)
Two-Sided Infinite Sequence ROC: x[n] nonzero for arbitrarily large positive and negative n -> ROC is an annulus r_1 < \|z\| < r_2 (possibly empty, e.g. for x[n] = 1 for all n, which has no ordinary z-transform)
Absolute Summability and the Unit Circle: sum \|x[n]\| < inf -> the series converges absolutely on \|z\| = 1 and X(e**(i*w)) is the DTFT; for rational X(z) the unit circle lies in the ROC iff the sequence is absolutely summable
BIBO Stability via ROC: an LTI system with impulse response h[n] is BIBO stable iff sum \|h[n]\| < inf; for a rational H(z) this holds iff the ROC contains the unit circle
Causal Stable Rational Systems: a causal rational H(z) is BIBO stable iff all poles satisfy \|p\| < 1 (poles strictly inside the unit circle)
Anti-Causal Stable Rational Systems: an anti-causal rational H(z) is stable iff all poles satisfy \|p\| > 1
ROC of a Sum: ROC{a*x[n] + b*y[n]} contains ROC(x) intersect ROC(y); it can be larger when poles cancel (a*X(z) + b*Y(z) may have fewer poles)
ROC of a Convolution: ROC{x * y} contains ROC(x) intersect ROC(y); pole-zero cancellation can enlarge it
ROC of a Product x[n]*y[n]: contains r_1x*r_1y < \|z\| < r_2x*r_2y when both ROCs are annuli
ROC of a Time Shift: unchanged except that z = 0 and z = inf may be added or removed
ROC of a**n*x[n]: \|a\|*r_1 < \|z\| < \|a\|*r_2 (annulus scaled by \|a\|)
ROC of Time Reversal x[-n]: 1/r_2 < \|z\| < 1/r_1
ROC of n*x[n] and of x[n]/n: the same annulus as for x[n] (differentiation and integration in z preserve the ROC)
ROC of Accumulation sum_(k<=n) x[k]: contains ROC(x) intersect {\|z\| > 1}
ROC of Upsampling x[n/L] (zero stuffing): r_1**(1/L) < \|z\| < r_2**(1/L)
ROC of Downsampling x[M*n]: r_1**M < \|z\| < r_2**M
ROC of Complex Conjugate x*[n]: the same as ROC(x)
Uniqueness Theorem: X(z) together with its ROC determines x[n] uniquely (Laurent coefficients of a function analytic in an annulus are unique); the same algebraic X(z) with different ROCs gives different sequences
Existence Condition (Exponential Order): if \|x[n]\| <= M*R**n for n >= 0 then X_+(z) converges absolutely for \|z\| > R; sequences growing faster than any exponential (e.g. n!) have no ordinary z-transform
Analyticity and Termwise Differentiation: X(z) is holomorphic in the interior of the ROC and may be differentiated term by term there
Pole at z = inf: X(z) has a pole of order m at z = inf iff x[n] = 0 for n < -m and x[-m] != 0 (non-causal advance terms z**m)
Pole at z = 0: X(z) has a pole of order m at z = 0 iff x[n] = 0 for n > m and x[m] != 0 (delay terms z**(-m)); FIR sequences have only poles at z = 0 and z = inf
Zeros and Poles Counting: a nonzero rational X(z) = K*z**(-k)*prod(1 - c_j*z**(-1))/prod(1 - d_j*z**(-1)) has equally many zeros and poles on the extended plane C union {inf}
Real Sequences: x[n] real <-> X(z*) = X*(z); poles and zeros occur in complex-conjugate pairs
Even Sequences: x[n] = x[-n] <-> X(z) = X(1/z); poles and zeros occur in reciprocal pairs (z_0, 1/z_0)
Odd Sequences: x[n] = -x[-n] <-> X(1/z) = -X(z)
Conjugate-Reversal Symmetry: x*[-n] <-> X*(1/z*), ROC 1/r_2 < \|z\| < 1/r_1
Even and Odd Parts: Z{(x[n] + x[-n])/2} = (X(z) + X(1/z))/2 and Z{(x[n] - x[-n])/2} = (X(z) - X(1/z))/2 on the symmetric annulus
Real and Imaginary Part of a Sequence: Z{Re x[n]} = (X(z) + X*(z*))/2, Z{i*Im x[n]} = (X(z) - X*(z*))/2
Z-Transform in the Variable w = 1/z: X(z) = sum_n x[n]*w**n; for a causal sequence this is a power series in w and x[n] = (1/n!)*d**n X(1/w)/dw**n at w = 0
Inversion Integral (reference): x[n] = (1/(2*pi*i))*oint_C X(z)*z**(n - 1) dz, C a positively oriented circle inside the ROC (see the inverse catalog for methods)
Z-Transform Evaluated at z = 1 and z = -1: X(1) = sum_n x[n] and X(-1) = sum_n (-1)**n*x[n] whenever 1 and -1 lie in the ROC (or by Abel summation at the boundary)
Sum of Even-Indexed and Odd-Indexed Terms: sum_k x[2k] = (X(1) + X(-1))/2 and sum_k x[2k + 1] = (X(1) - X(-1))/2 when both z = 1 and z = -1 lie in the ROC
Value at the Origin of the Unit Circle: x[0] = (1/(2*pi)) * integral(-pi..pi) X(e**(i*w)) dw when the unit circle lies in the ROC

Z-Transform Properties and Theorems (Extended):

Time Delay (Unilateral, k = 1): Z_+{x[n - 1]}(z) -> z**(-1)*X_+(z) + x[-1]
Time Delay (Unilateral, k = 2): Z_+{x[n - 2]}(z) -> z**(-2)*X_+(z) + x[-2] + x[-1]*z**(-1)
Time Advance (Unilateral, k = 1): Z_+{x[n + 1]}(z) -> z*X_+(z) - z*x[0]
Time Advance (Unilateral, k = 2): Z_+{x[n + 2]}(z) -> z**2*X_+(z) - z**2*x[0] - z*x[1]
Delay of a Causal Sequence (Unilateral): x[n] = 0 for n < 0 -> Z_+{x[n - k]} = z**(-k)*X_+(z) for every k >= 0 (no initial-condition terms)
Bilateral Time Advance: Z{x[n + k]}(z) -> z**k*X(z), ROC unchanged except possibly z = 0 and z = inf
Linearity With Differing ROC: ROC{a*x + b*y} contains the intersection of the ROCs and can be larger; example a**n*u[n] - a**n*u[n - 1] = delta[n]: z/(z - a) - a/(z - a) = 1, ROC enlarges from \|z\| > \|a\| to all z
Scaling by Complex a**n (Frequency Rotation): Z{e**(i*w0*n)*x[n]}(z) -> X(e**(-i*w0)*z) (rotation of the z-plane by w0)
Modulation by cos(w0*n): Z{cos(w0*n)*x[n]}(z) -> (X(e**(i*w0)*z) + X(e**(-i*w0)*z))/2
Modulation by sin(w0*n): Z{sin(w0*n)*x[n]}(z) -> (X(e**(-i*w0)*z) - X(e**(i*w0)*z))/(2*i)
Alternating Sign: Z{(-1)**n*x[n]}(z) -> X(-z), ROC rotated by pi (same annulus)
Time Reversal Combined With Shift: Z{x[k - n]}(z) -> z**(-k)*X(1/z), ROC 1/r_2 < \|z\| < 1/r_1
Division by n (x[0] = 0 or index n >= 1): Z{x[n]/n}(z) -> integral(z..inf) X(v)/v dv (path inside the ROC; Y(inf) = 0)
Division by n + k (causal x, k > 0): Z{x[n]/(n + k)}(z) -> z**k * integral(z..inf) X(v)*v**(-k - 1) dv
Division by n + 1 (causal x): Z{x[n]/(n + 1)}(z) -> z * integral(z..inf) X(v)*v**(-2) dv (example: x = u[n] gives z*ln(z/(z - 1)))
Second Falling Factorial: Z{n*(n - 1)*x[n]}(z) -> z**2*X''(z) + 2*z*X'(z)
Falling Factorial Rule: Z{n*(n - 1)*...*(n - k + 1)*x[n]}(z) -> w**k * d**k X(1/w)/dw**k evaluated at w = 1/z (k-th factorial-moment operator)
k-th Backward Difference: Z{nabla**k x[n]}(z) -> (1 - z**(-1))**k * X(z)
k-th Forward Difference (Unilateral): Z_+{Delta**k x[n]}(z) -> (z - 1)**k * X_+(z) - z*sum_(j=0..k-1) (z - 1)**(k - 1 - j)*(Delta**j x)[0]
Binomial Transform Rule: b[n] = sum_(k=0..n) C(n,k)*a[k] <-> B(w) = (1/(1 - w))*A(w/(1 - w)) for A(w) = sum a[n]*w**n, B(w) = sum b[n]*w**n, w = 1/z
Inverse Binomial Transform Rule: a[n] = sum_(k=0..n) (-1)**(n - k)*C(n,k)*b[k] <-> A(w) = (1/(1 + w))*B(w/(1 + w)), w = 1/z
Correlation Theorem: r_xy[l] = sum_n x[n]*y*[n - l] <-> R_xy(z) = X(z)*Y*(1/z*), ROC contains ROC(x) intersect {z: 1/z* in ROC(y)}
Autocorrelation Theorem: r_xx[l] = sum_n x[n]*x*[n - l] <-> R_xx(z) = X(z)*X*(1/z*); on \|z\| = 1: R_xx(e**(i*w)) = \|X(e**(i*w))\|**2 >= 0
Parseval on the Unit Circle: sum_n \|x[n]\|**2 = (1/(2*pi)) * integral(-pi..pi) \|X(e**(i*w))\|**2 dw (x in l**2)
Generalized Parseval: sum_n x[n]*y*[n] = (1/(2*pi)) * integral(-pi..pi) X(e**(i*w))*Y*(e**(i*w)) dw
Complex Convolution on the Unit Circle: Z{x[n]*y[n]} at z = e**(i*w) -> (1/(2*pi)) * integral(-pi..pi) X(e**(i*theta))*Y(e**(i*(w - theta))) dtheta (periodic convolution of DTFTs)
Upsampling (Zero Stuffing, Expander): x_up[n] = x[n/L] if L divides n else 0 <-> X(z**L)
Downsampling (Decimator): y[n] = x[M*n] <-> Y(z) = (1/M)*sum_(k=0..M-1) X(e**(-i*2*pi*k/M)*z**(1/M))
Downsampling After Upsampling: (down M)(up M) = identity: x[n] -> x_up[M*n] = x[n]
Zero-Order-Hold Interpolation by L: x_zoh[n] = x[floor(n/L)] <-> X(z**L)*(1 - z**(-L))/(1 - z**(-1))
Linear Interpolation by L (triangular kernel of width 2L - 1): <-> X(z**L)*(1/L)*(1 - z**L)*(1 - z**(-L))/((1 - z)*(1 - z**(-1))) (non-causal, advance by L - 1)
Even and Odd Polyphase Components: x[n] = x_e + x_o, X(z) = X_0(z**2) + z**(-1)*X_1(z**2), X_0 = Z{x[2n]}, X_1 = Z{x[2n + 1]}
M-Component Polyphase: X(z) = sum_(k=0..M-1) z**(-k)*X_k(z**M), X_k(z) = Z{x[M*n + k]}
Roots-of-Unity Filter: sum_(k=0..M-1) X(W**k*z) = M * sum_n x[M*n]*z**(-M*n), W = e**(-i*2*pi/M) (selects every M-th sample)
Time Expansion With Offset: Z{x[n/L - m]} -> z**(-L*m)*X(z**L)
Initial Value Theorem Higher Orders (causal): x[1] = lim_(z->inf) z*(X(z) - x[0]), x[k] = lim_(z->inf) z**k*(X(z) - sum_(m=0..k-1) x[m]*z**(-m))
Initial Value Theorem for Right-Sided With Advance: x[n] = 0 for n < -m -> x[-m] = lim_(z->inf) z**(-m)*X(z)
Final Value Theorem Conditions: lim_(n->inf) x[n] exists (finite) iff (1 - z**(-1))*X(z) has all poles strictly inside the unit circle; then the limit is lim_(z->1) (1 - z**(-1))*X(z)
Final Value Theorem Counterexample: x[n] = (-1)**n*u[n], (1 - z**(-1))*z/(z + 1) = (z - 1)/(z + 1) has a pole on \|z\| = 1 so the theorem does not apply (x[n] has no limit even though the formula returns 0)
Final Value of a Step Response: s[n] -> H(1) as n -> inf for a causal stable rational H(z) (DC gain)
Abel Limit Theorem: if sum x[n] converges then sum_n x[n] = lim_(r->1-) sum x[n]*r**n, i.e. X(1) = lim_(z->1+) X(z) along real z > 1
Tauberian Direction (Karamata): if x[n] >= 0 and X(z) ~ 1/(1 - z**(-1)) as z -> 1+ (real), then sum_(k<=n) x[k] ~ n as n -> inf
Z-Transform of Product With a Polynomial Sequence: Z{p(n)*x[n]}(z) -> p(-z*d/dz) X(z) for every polynomial p
Accumulation Dual (Division by 1 - z**(-1)): Z{sum_(k=-inf..n) x[k]}(z) -> X(z)/(1 - z**(-1)), ROC contains ROC(x) intersect {\|z\| > 1}
Summation of Series via Z-Transform: sum_(k=0..n) k*a**k = Z**(-1){a*z**2/((z - a)**2*(z - 1))}, ROC \|z\| > max(1, \|a\|)
Z-Transform of Convolution Powers: Z{x*x*...*x (m factors)}(z) -> X(z)**m, ROC contains ROC(x)
Z-Transform of Autoconvolution Inverse (Sequence Inverse): the sequence x**(-1) with (x * x**(-1))[n] = delta[n] has transform 1/X(z) on a region where X(z) != 0; it exists as causal sequence iff x[0] != 0 (for causal x)
Z-Transform Is Analytic in Parameter: for x[n] = f(n; theta) smooth in theta and uniformly dominated, d/dtheta X(z; theta) = Z{d f/d theta}(z)
Hankel and Toeplitz Link: the Toeplitz matrix T with entries T_(jk) = x[j - k] has symbol X(e**(i*w)) (Z-transform on \|z\| = 1); the Hankel matrix H_(jk) = x[j + k + 1] has finite rank r iff the causal part of X(z) is rational of degree r (Kronecker theorem)

Z-Transform Relations to Laplace, DTFT, DFT, Generating Functions and Other Transforms:

Laplace Transform of the Sampled Signal: x_s(t) = sum_n x_c(n*T)*delta(t - n*T) -> L{x_s}(s) = sum_n x_c(n*T)*e**(-s*n*T) = X(z) at z = e**(s*T)
Poisson Summation Link (Aliasing): X(e**(s*T)) = (1/T)*sum_(k=-inf..inf) X_c(s - i*2*pi*k/T) (impulse sampling; the n = 0 sample is weighted x_c(0)/2 at a jump discontinuity)
s-Plane to z-Plane Map: z = e**(s*T) maps the left half-plane Re(s) < 0 to the unit disc \|z\| < 1, the axis Re(s) = 0 to \|z\| = 1, the right half-plane to \|z\| > 1; the map is 2*pi*i/T-periodic in s, so every horizontal strip of height 2*pi/T covers the z-plane once
Pole Mapping Under Sampling: a continuous pole p of H_c(s) maps to the discrete pole e**(p*T) (impulse invariance, step invariance, matched-Z)
Constant Damping and Frequency Loci: poles z = e**(-zeta*w_n*T)*e**(+-i*w_n*T*sqrt(1 - zeta**2)): constant zeta gives logarithmic spirals, constant w_n gives curves in the unit disc; time constant tau gives \|z\| = e**(-T/tau)
DTFT as Z-Transform on the Unit Circle: X(e**(i*w)) = sum_n x[n]*e**(-i*w*n), 2*pi-periodic in w, defined (absolutely) when the unit circle lies in the ROC
DTFT of Non-Summable Sequences (Distributions): u[n] -> 1/(1 - e**(-i*w)) + pi*sum_k delta(w - 2*pi*k); 1 -> 2*pi*sum_k delta(w - 2*pi*k); e**(i*w0*n) -> 2*pi*sum_k delta(w - w0 - 2*pi*k) (no ordinary z-transform ROC, defined only as distributions on \|z\| = 1)
Inverse DTFT: x[n] = (1/(2*pi)) * integral(-pi..pi) X(e**(i*w))*e**(i*w*n) dw
DFT as Samples of the Z-Transform: for x[n] supported on 0 <= n <= N - 1, X[k] = X(z)\|_(z = e**(i*2*pi*k/N)), k = 0..N-1 (N equally spaced points on the unit circle)
DFT of Samples on a Circle of Radius r: X(r*e**(i*2*pi*k/N)) = DFT{x[n]*r**(-n)}[k]; r < 1 or r > 1 can be used for sequences not absolutely summable on the unit circle
Frequency Sampling and Time Aliasing: sampling X(e**(i*w)) at w_k = 2*pi*k/N yields the DFT of the N-periodic summation x_N[n] = sum_(m=-inf..inf) x[n + m*N]
Reconstruction of X(z) From Its DFT (Finite x): X(z) = ((1 - z**(-N))/N) * sum_(k=0..N-1) X[k]/(1 - e**(i*2*pi*k/N)*z**(-1)) (frequency-sampling interpolation)
Generating Function Dictionary: ordinary generating function A(t) = sum_(n>=0) a_n*t**n <-> Z_+{a}(z) = A(1/z); the ROC \|z\| > R corresponds to the disc of convergence \|t\| < 1/R
Exponential Generating Function Link: E(t) = sum_(n>=0) a_n*t**n/n! gives Z_+{a_n/n!}(z) = E(1/z) and the Borel/Laplace relation A(t) = integral(0..inf) e**(-u)*E(t*u) du (formal, when convergent)
Fourier Series Link: a 2*pi-periodic function F(theta) = sum_n c_n*e**(i*n*theta) is the Z-transform sum_n c_n*z**(-n) on z = e**(-i*theta); Fourier coefficients are the sequence values c_n = x[n]
Laurent Series Link: x[n] = coefficient of z**(-n) of the Laurent expansion of X(z) in the annulus of convergence (Cauchy integral formula for Laurent coefficients)
Taylor Series Link (Causal Sequences): X(1/w) = sum_(n>=0) x[n]*w**n is the Taylor series at w = 0; x[n] = X(1/w)^(n)(0)/n!; the radius of convergence in w is 1/R_c
Mellin Transform Link (Ramanujan Master Theorem): if f(t) = sum_(k>=0) phi(k)*(-t)**k/k! then integral(0..inf) t**(s - 1)*f(t) dt = Gamma(s)*phi(-s) under growth conditions (reads coefficients of a power series as a Mellin transform)
Mellin Convolution and Hadamard Product: the Hadamard (termwise) product of power series corresponds to (1/(2*pi*i))*oint A(t/v)*B(v) dv/v, i.e. the z-domain complex convolution of x[n]*y[n]
Z-Transform as Laplace-Stieltjes Transform: X(e**s) = integral(0..inf) e**(-s*t) dF(t) with F(t) = sum_(n<=t) x[n] (a purely atomic measure on the integers)
Laplace Transform of the Piecewise-Constant (Zero-Order-Hold) Signal: x_h(t) = x[floor(t/T)] -> L{x_h}(s) = ((1 - e**(-s*T))/s)*X(e**(s*T))
Laplace Transform of the Linearly Interpolated Signal (First-Order Hold, Non-Causal): L(s) = ((1 - e**(-s*T))**2/(T*s**2))*e**(s*T)*X(e**(s*T))
Hilbert Transform Pair for Causal Sequences: for x[n] real and causal with X(e**(i*w)) = X_R(w) + i*X_I(w): x[n] = 2*x_e[n]*u[n] - x_e[0]*delta[n] and X_I is the (discrete) Hilbert transform of X_R (discrete Kramers-Kronig)
Z-Transform and Dirichlet Series: sum_(n>=1) x[n]*n**(-s) is the Dirichlet series and sum_(n>=1) x[n]*e**(-t*n) is the Laplace-Stieltjes form of the same atomic measure (x[n] = 1 gives zeta(s) and 1/(e**t - 1))
Z-Transform and Newton Series: sequences x[n] = sum_(k>=0) c_k*C(n,k) (Newton series, c_k = Delta**k x[0]) have X_+(z) = sum_k c_k*z/(z - 1)**(k + 1), ROC \|z\| > 1 for polynomial case

Extended Z-Transform Pair Tables (each pair states its ROC):

| sequence x[n] | z-transform X(z) and ROC |
|---|---|
| **Shifted, reflected and windowed steps and impulses** | |
| u[n - k] (k >= 0, shown for k = 3) | z**(-3)/(1 - z**(-1)) = z**(-2)/(z - 1), ROC: \|z\| > 1 |
| u[n + k] (k > 0, shown for k = 2) | z**2/(1 - z**(-1)) = z**3/(z - 1), ROC: \|z\| > 1 (two-sided support n >= -2, so z = inf excluded) |
| u[-n] (reflected step, n <= 0) | 1/(1 - z), ROC: \|z\| < 1 |
| u[-n - 1] (n <= -1) | z/(1 - z) = -1/(1 - z**(-1)), ROC: \|z\| < 1 |
| u[n - N1] - u[n - N2] (0 <= N1 < N2, shown N1 = 2, N2 = 7) | (z**(-2) - z**(-7))/(1 - z**(-1)), ROC: z != 0 (finite duration) |
| delta[n - k] + delta[n + k] (shown k = 3) | z**3 + z**(-3), ROC: 0 < \|z\| < inf |
| delta[n] - delta[n - 1] (first difference of impulse) | 1 - z**(-1), ROC: \|z\| > 0 |
| x[n] = 1 for \|n\| <= M (symmetric rectangle, shown M = 3) | z**3*(1 - z**(-7))/(1 - z**(-1)) = z**3 + z**2 + z + 1 + z**(-1) + z**(-2) + z**(-3), ROC: 0 < \|z\| < inf |
| 1 - \|n\|/N for \|n\| <= N (Bartlett/triangular, shown N = 4) | (1/4)*(1 - z**4)*(1 - z**(-4))/((1 - z)*(1 - z**(-1))), ROC: 0 < \|z\| < inf |
| x[n] = n for 0 <= n <= N-1 (shown N = 5) | z**(-1)*(1 - 5*z**(-4) + 4*z**(-5))/(1 - z**(-1))**2, ROC: z != 0 (finite duration) |
| x[n] = a**n for 0 <= n <= N-1 (shown a = 0.6, N = 6) | (1 - 0.6**6*z**(-6))/(1 - 0.6*z**(-1)), ROC: z != 0 (finite duration) |
| (-1)**n * (u[n] - u[n - N]) (alternating pulse, shown N = 4) | (1 - z**(-4))/(1 + z**(-1)), ROC: z != 0 |
| u[n] - 2*u[n - 1] + u[n - 2] (second difference of step) = delta[n] - delta[n - 1] | 1 - z**(-1), ROC: \|z\| > 0 |
| **Powers, polynomial sequences and binomial coefficients** | |
| (n + 1) * u[n] | z**2/(z - 1)**2 = 1/(1 - z**(-1))**2, ROC: \|z\| > 1 |
| n**3 * u[n] | z*(z**2 + 4*z + 1)/(z - 1)**4, ROC: \|z\| > 1 |
| n**4 * u[n] | z*(z**3 + 11*z**2 + 11*z + 1)/(z - 1)**5, ROC: \|z\| > 1 |
| n**5 * u[n] | z*(z**4 + 26*z**3 + 66*z**2 + 26*z + 1)/(z - 1)**6, ROC: \|z\| > 1 |
| n**k * u[n] (Eulerian form, k >= 1; A(k,j) Eulerian numbers, shown k = 6) | z*(z**5 + 57*z**4 + 302*z**3 + 302*z**2 + 57*z + 1)/(z - 1)**7 = sum_(j=0..k-1) A(k,j)*z**(j+1)/(z - 1)**(k+1), ROC: \|z\| > 1 |
| C(n, k) * u[n] (k = 2: n(n-1)/2) | z/(z - 1)**3 = z**(-2)/(1 - z**(-1))**3, ROC: \|z\| > 1 |
| C(n, k) * u[n] (general k >= 0) | z/(z - 1)**(k + 1) = z**(-k)/(1 - z**(-1))**(k + 1) (shown k = 3), ROC: \|z\| > 1 |
| C(n + 1, 2) * u[n] = n(n + 1)/2 * u[n] (triangular numbers) | z**2/(z - 1)**3, ROC: \|z\| > 1 |
| C(n + 3, 3) * u[n] (tetrahedral numbers) | z**4/(z - 1)**4 = 1/(1 - z**(-1))**4, ROC: \|z\| > 1 |
| n(n + 1)(2n + 1)/6 * u[n] (sum of squares 0..n) | z**2*(z + 1)/(z - 1)**4, ROC: \|z\| > 1 |
| (n(n + 1)/2)**2 * u[n] (sum of cubes 0..n) | z**2*(z**2 + 4*z + 1)/(z - 1)**5, ROC: \|z\| > 1 |
| (2n + 1) * u[n] (odd numbers) | z*(z + 1)/(z - 1)**2, ROC: \|z\| > 1 |
| (n - 1) * u[n - 1] (delayed ramp) | 1/(z - 1)**2, ROC: \|z\| > 1 |
| n(n - 1)(n - 2) * u[n] | 6*z/(z - 1)**4, ROC: \|z\| > 1 |
| C(n, k) * a**(n - k) * u[n] (shown k = 2, a = 0.6) | z/(z - a)**3 = z**(-2)/(1 - a*z**(-1))**3, ROC: \|z\| > \|a\| |
| (-1)**n * n**2 * u[n] | -z*(z - 1)/(z + 1)**3, ROC: \|z\| > 1 |
| Newton basis expansion: p(n) = 3 + 2n + C(n,2) shown for n**2/2 + 3n/2 + 3 | 3*z/(z - 1) + 2*z/(z - 1)**2 + z/(z - 1)**3, ROC: \|z\| > 1 |
| x[n] = 2**n * u[n] | z/(z - 2), ROC: \|z\| > 2 |
| x[n] = (1/2)**n * u[n] | z/(z - 1/2) = 1/(1 - 0.5*z**(-1)), ROC: \|z\| > 1/2 |
| x[n] = (-1/2)**n * u[n] | z/(z + 1/2), ROC: \|z\| > 1/2 |
| x[n] = 3**n * u[n] | z/(z - 3), ROC: \|z\| > 3 |
| **Exponential, binomial and shifted-exponential variants** | |
| a**(n - 1) * u[n - 1] | 1/(z - a) = z**(-1)/(1 - a*z**(-1)), ROC: \|z\| > \|a\| |
| a**n * u[n - 1] | a/(z - a), ROC: \|z\| > \|a\| |
| a**(n + 1) * u[n] | a*z/(z - a), ROC: \|z\| > \|a\| |
| a**(n - k) * u[n - k] (shown k = 3) | z**(-3)*z/(z - a) = z**(-2)/(z - a), ROC: \|z\| > \|a\| |
| n * a**(n - 1) * u[n] | z/(z - a)**2, ROC: \|z\| > \|a\| |
| (n + 1) * a**n * u[n] | z**2/(z - a)**2 = 1/(1 - a*z**(-1))**2, ROC: \|z\| > \|a\| |
| (n + 1)(n + 2)/2 * a**n * u[n] | z**3/(z - a)**3 = 1/(1 - a*z**(-1))**3, ROC: \|z\| > \|a\| |
| C(n + k, k) * a**n * u[n] (shown k = 4) | z**5/(z - a)**5 = 1/(1 - a*z**(-1))**5, ROC: \|z\| > \|a\| |
| n**2 * a**n * u[n] | a*z*(z + a)/(z - a)**3, ROC: \|z\| > \|a\| |
| n**3 * a**n * u[n] | a*z*(z**2 + 4*a*z + a**2)/(z - a)**4, ROC: \|z\| > \|a\| |
| n**4 * a**n * u[n] | a*z*(z**3 + 11*a*z**2 + 11*a**2*z + a**3)/(z - a)**5, ROC: \|z\| > \|a\| |
| (a**(n+1) - b**(n+1))/(a - b) * u[n] (a != b) | z**2/((z - a)*(z - b)) = 1/((1 - a*z**(-1))*(1 - b*z**(-1))), ROC: \|z\| > max(\|a\|, \|b\|) |
| (n + 1)*a**n * u[n] = limit b -> a of the previous entry | z**2/(z - a)**2, ROC: \|z\| > \|a\| |
| a**n * u[n] + b**n * u[n] (sum of two causal exponentials) | z*(2*z - a - b)/((z - a)*(z - b)), ROC: \|z\| > max(\|a\|, \|b\|) |
| a**n * u[-n] (n <= 0) | a/(a - z) = 1/(1 - z/a), ROC: \|z\| < \|a\| |
| (1/a)**n * u[n] = a**(-n) * u[n] (a != 0) | z/(z - 1/a), ROC: \|z\| > 1/\|a\| |
| a**n * u[n] + b**n * u[-n - 1] (\|a\| < \|b\|, two-sided; shown a = 0.6, b = -0.8) | z*(a - b)/((z - a)*(z - b)) = z*1.4/((z - 0.6)*(z + 0.8)), ROC: \|a\| < \|z\| < \|b\|, i.e. 0.6 < \|z\| < 0.8 |
| **Sinusoids, damped sinusoids and hyperbolic sequences (extended)** | |
| cos(w0*n + phi) * u[n] | z*(z*cos(phi) - cos(w0 - phi))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1 |
| sin(w0*n + phi) * u[n] | z*(z*sin(phi) + sin(w0 - phi))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1 |
| e**(i*w0*n) * u[n] (complex exponential) | z/(z - e**(i*w0)) = 1/(1 - e**(i*w0)*z**(-1)), ROC: \|z\| > 1 |
| cos(w0*n) * u[n] (standard form in z) | z*(z - cos(w0))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1 |
| sin(w0*n) * u[n] (standard form in z) | z*sin(w0)/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1 |
| cos(w0*n + phi) * u[n] at phi = pi/2 (equals -sin(w0*n)*u[n]) | -z*sin(w0)/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1 |
| cos(pi*n/3) * u[n] | z*(z - 1/2)/(z**2 - z + 1), ROC: \|z\| > 1 |
| sin(pi*n/3) * u[n] | (sqrt(3)/2)*z/(z**2 - z + 1), ROC: \|z\| > 1 |
| cos(pi*n/4) * u[n] | z*(z - sqrt(2)/2)/(z**2 - sqrt(2)*z + 1), ROC: \|z\| > 1 |
| sin(pi*n/4) * u[n] | (sqrt(2)/2)*z/(z**2 - sqrt(2)*z + 1), ROC: \|z\| > 1 |
| cos(pi*n/6) * u[n] | z*(z - sqrt(3)/2)/(z**2 - sqrt(3)*z + 1), ROC: \|z\| > 1 |
| sin(pi*n/6) * u[n] | (1/2)*z/(z**2 - sqrt(3)*z + 1), ROC: \|z\| > 1 |
| cos(2*pi*n/3) * u[n] | z*(z + 1/2)/(z**2 + z + 1), ROC: \|z\| > 1 |
| sin(2*pi*n/3) * u[n] | (sqrt(3)/2)*z/(z**2 + z + 1), ROC: \|z\| > 1 |
| cos(w0*n)**2 * u[n] | z/(2*(z - 1)) + z*(z - cos(2*w0))/(2*(z**2 - 2*cos(2*w0)*z + 1)), ROC: \|z\| > 1 |
| sin(w0*n)**2 * u[n] | z/(2*(z - 1)) - z*(z - cos(2*w0))/(2*(z**2 - 2*cos(2*w0)*z + 1)), ROC: \|z\| > 1 |
| sin(w0*n)*cos(w1*n) * u[n] (w1 = 0.5, product-to-sum) | (1/2)*[Z{sin((w0 + w1)*n)u[n]} + Z{sin((w0 - w1)*n)u[n]}], ROC: \|z\| > 1 |
| n*cos(w0*n) * u[n] | z*(cos(w0)*z**2 - 2*z + cos(w0))/(z**2 - 2*cos(w0)*z + 1)**2, ROC: \|z\| > 1 |
| n*sin(w0*n) * u[n] | sin(w0)*z*(z**2 - 1)/(z**2 - 2*cos(w0)*z + 1)**2, ROC: \|z\| > 1 |
| r**n * cos(w0*n) * u[n] (standard form in z) | z*(z - r*cos(w0))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r |
| r**n * sin(w0*n) * u[n] (standard form in z) | r*sin(w0)*z/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r |
| r**n * cos(w0*n + phi) * u[n] | z*(z*cos(phi) - r*cos(w0 - phi))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r |
| r**n * sin(w0*n + phi) * u[n] | z*(z*sin(phi) + r*sin(w0 - phi))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r |
| n*r**n*cos(w0*n) * u[n] | (1/2)*[p*z/(z - p)**2 + conj(p)*z/(z - conj(p))**2] with p = r*e**(i*w0), ROC: \|z\| > r |
| n*r**n*sin(w0*n) * u[n] | (1/(2*i))*[p*z/(z - p)**2 - conj(p)*z/(z - conj(p))**2] with p = r*e**(i*w0), ROC: \|z\| > r |
| cosh(b*n) * u[n] (b real) | z*(z - cosh(b))/(z**2 - 2*cosh(b)*z + 1), ROC: \|z\| > e**(\|b\|) |
| sinh(b*n) * u[n] (b real) | sinh(b)*z/(z**2 - 2*cosh(b)*z + 1), ROC: \|z\| > e**(\|b\|) |
| a**n * cosh(b*n) * u[n] | z*(z - a*cosh(b))/(z**2 - 2*a*cosh(b)*z + a**2), ROC: \|z\| > \|a\|*e**(\|b\|) |
| a**n * sinh(b*n) * u[n] | a*sinh(b)*z/(z**2 - 2*a*cosh(b)*z + a**2), ROC: \|z\| > \|a\|*e**(\|b\|) |
| (a**n + b**n)/2 * u[n] = even-weighted exponentials | z*(2*z - a - b)/(2*(z - a)*(z - b)), ROC: \|z\| > max(\|a\|, \|b\|) |
| cos(w0*n) * (-1)**n * u[n] = cos((w0 + pi)*n) * u[n] | z*(z + cos(w0))/(z**2 + 2*cos(w0)*z + 1), ROC: \|z\| > 1 |
| -r**n * cos(w0*n) * u[-n - 1] (anti-causal) | z*(z - r*cos(w0))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| < r |
| -r**n * sin(w0*n) * u[-n - 1] (anti-causal) | r*sin(w0)*z/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| < r |
| -sin(w0*n) * u[-n - 1] (anti-causal sinusoid) | sin(w0)*z/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| < 1 |
| -cos(w0*n) * u[-n - 1] (anti-causal cosinusoid) | z*(z - cos(w0))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| < 1 |
| **Two-sided and anti-causal counterparts with their ROC** | |
| -n*a**n * u[-n - 1] (anti-causal ramp-exponential) | a*z/(z - a)**2, ROC: \|z\| < \|a\| |
| -(n + 1)*a**n * u[-n - 1] (anti-causal, double pole) | z**2/(z - a)**2, ROC: \|z\| < \|a\| |
| -C(n + 2, 2)*a**n * u[-n - 3] (anti-causal, triple pole) | z**3/(z - a)**3, ROC: \|z\| < \|a\| |
| -n * u[-n - 1] (anti-causal ramp) | z/(z - 1)**2, ROC: \|z\| < 1 |
| -n**2 * u[-n - 1] | z*(z + 1)/(z - 1)**3, ROC: \|z\| < 1 |
| -(a**n - b**n)/(a - b) * u[-n - 1] (anti-causal, \|z\| < min(\|a\|,\|b\|)) | z/((z - a)*(z - b)), ROC: \|z\| < min(\|a\|, \|b\|) |
| x[n] = a**n for n >= 0 and 0 for n < 0 reflected: a**(-n) * u[-n] | 1/(1 - a*z) = (1/a)/((1/a) - z), ROC: \|z\| < 1/\|a\| (requires \|a\| < 1 for the unit circle to lie inside) |
| a**\|n\| (two-sided, \|a\| < 1), alternate form | 1/(1 - a*z**(-1)) + a*z/(1 - a*z), ROC: \|a\| < \|z\| < 1/\|a\| |
| b**\|n\| * cos(w0*n) (two-sided, \|b\| < 1) | C(z) + C(1/z) - 1 with C(z) = (1 - b*cos(w0)*z**(-1))/(1 - 2*b*cos(w0)*z**(-1) + b**2*z**(-2)), ROC: \|b\| < \|z\| < 1/\|b\| |
| Two-sided sequence: (1/2)**n for n >= 0 and 2**n for n < 0, i.e. 2**(-\|n\|) | -(3/2)*z/((z - 1/2)*(z - 2)), ROC: 1/2 < \|z\| < 2 |
| **Special integer sequences: Fibonacci family, Catalan family, partitions, divisors, Stirling numbers** | |
| F_(n+1) * u[n] (shifted Fibonacci) | z**2/(z**2 - z - 1), ROC: \|z\| > (1 + sqrt(5))/2 |
| F_(n-1) * u[n - 1] (delayed Fibonacci) | 1/(z**2 - z - 1) = z**(-1) * Z{F_n u[n]}, ROC: \|z\| > (1 + sqrt(5))/2 |
| L_n * u[n] (Lucas numbers, L_0 = 2, L_1 = 1) | z*(2*z - 1)/(z**2 - z - 1), ROC: \|z\| > (1 + sqrt(5))/2 |
| P_n * u[n] (Pell numbers 0, 1, 2, 5, 12, ...) | z/(z**2 - 2*z - 1), ROC: \|z\| > 1 + sqrt(2) |
| J_n = (2**n - (-1)**n)/3 * u[n] (Jacobsthal numbers) | z/((z - 2)*(z + 1)) = z/(z**2 - z - 2), ROC: \|z\| > 2 |
| T_n * u[n] (Tribonacci 0, 0, 1, 1, 2, 4, 7, ...) | z/(z**3 - z**2 - z - 1), ROC: \|z\| > 1.8392867552 (real root of z**3 = z**2 + z + 1) |
| F_n**2 * u[n] (squared Fibonacci) | z*(z - 1)/((z + 1)*(z**2 - 3*z + 1)), ROC: \|z\| > (3 + sqrt(5))/2 |
| F_n * F_(n+1) * u[n] | z**2/((z + 1)*(z**2 - 3*z + 1)), ROC: \|z\| > (3 + sqrt(5))/2 |
| sum_(k=0..n) F_k * u[n] = (F_(n+2) - 1) * u[n] | z**2/((z - 1)*(z**2 - z - 1)), ROC: \|z\| > (1 + sqrt(5))/2 |
| C_n * u[n] (Catalan numbers) equivalent form | z*(1 - sqrt(1 - 4/z))/2, ROC: \|z\| > 4 |
| comb(2n, n) * u[n] (central binomial coefficients) | 1/sqrt(1 - 4*z**(-1)) = sqrt(z/(z - 4)), ROC: \|z\| > 4 (principal branch, tends to 1 as z -> inf) |
| M_n * u[n] (Motzkin numbers 1, 1, 2, 4, 9, 21, ...) | (z**2/2)*(1 - 1/z - sqrt(1 - 2/z - 3/z**2)), ROC: \|z\| > 3 |
| S_n * u[n] (large Schroeder numbers 1, 2, 6, 22, 90, ...) | (z/2)*(1 - 1/z - sqrt(1 - 6/z + 1/z**2)), ROC: \|z\| > 3 + 2*sqrt(2) |
| D(n,n) * u[n] (central Delannoy numbers 1, 3, 13, 63, ...) | 1/sqrt(1 - 6*z**(-1) + z**(-2)), ROC: \|z\| > 3 + 2*sqrt(2) |
| (B_n/n!) * u[n] (Bernoulli numbers, B_1 = -1/2) | z**(-1)/(e**(z**(-1)) - 1), ROC: \|z\| > 1/(2*pi) (nearest singularity of t/(e**t - 1) at t = +-2*pi*i) |
| (D_n/n!) * u[n] (derangements, D_n = subfactorial) | z*e**(-1/z)/(z - 1), ROC: \|z\| > 1 |
| p(n) * u[n] (integer partitions 1, 1, 2, 3, 5, 7, 11, ...) | prod_(k=1..inf) 1/(1 - z**(-k)), ROC: \|z\| > 1 |
| d(n) * u[n - 1] (number of divisors, Lambert series) | sum_(k=1..inf) z**(-k)/(1 - z**(-k)), ROC: \|z\| > 1 |
| S(n, 2) * u[n] (Stirling numbers of the second kind, fixed k = 2) | z**(-2)/((1 - z**(-1))*(1 - 2*z**(-1))) = 1/((z - 1)*(z - 2)), ROC: \|z\| > 2 |
| S(n, 3) * u[n] (Stirling numbers of the second kind, fixed k = 3) | z**(-3)/((1 - z**(-1))*(1 - 2*z**(-1))*(1 - 3*z**(-1))) = 1/((z - 1)*(z - 2)*(z - 3)), ROC: \|z\| > 3 |
| S(n, k) * u[n] (general fixed k >= 0) | prod_(j=1..k) 1/(z - j) (shown k = 4, \|z\| > 4), ROC: \|z\| > k |
| **Logarithmic, harmonic, factorial and special-function sequences (extended)** | |
| 1/(n + 1) * u[n] | z*ln(z/(z - 1)) = -z*ln(1 - z**(-1)), ROC: \|z\| > 1 |
| a**n/(n + 1) * u[n] | (z/a)*ln(z/(z - a)), ROC: \|z\| > \|a\| |
| (-1)**n/(n + 1) * u[n] | z*ln(1 + z**(-1)), ROC: \|z\| > 1 |
| (-1)**(n + 1)/n * u[n - 1] | ln(1 + z**(-1)), ROC: \|z\| > 1 |
| 1/(n*(n + 1)) * u[n - 1] | 1 + (z - 1)*ln(1 - z**(-1)), ROC: \|z\| > 1 |
| 1/(2n + 1) * u[n] | sqrt(z)*artanh(1/sqrt(z)) = (sqrt(z)/2)*ln((sqrt(z) + 1)/(sqrt(z) - 1)), ROC: \|z\| > 1 (real z > 1 shown; analytic for \|z\| > 1 with principal sqrt) |
| 1/n**2 * u[n - 1] | Li_2(1/z) (dilogarithm), ROC: \|z\| > 1 (also converges on \|z\| = 1) |
| n**(-s) * u[n - 1] (s a complex constant) | Li_s(1/z) (polylogarithm), ROC: \|z\| > 1 |
| a**n/n**s * u[n - 1] (shown s = 2) | Li_s(a/z), ROC: \|z\| > \|a\| |
| n * a**n/n! * u[n] = a**n/(n - 1)! * u[n - 1] | (a/z)*e**(a/z), ROC: \|z\| > 0 |
| 1/(2n)! * u[n] | cosh(z**(-1/2)), ROC: \|z\| > 0 |
| 1/(2n + 1)! * u[n] | sqrt(z)*sinh(z**(-1/2)), ROC: \|z\| > 0 |
| (-1)**n/(2n)! * u[n] | cos(z**(-1/2)), ROC: \|z\| > 0 |
| (-1)**n/(2n + 1)! * u[n] | sqrt(z)*sin(z**(-1/2)), ROC: \|z\| > 0 |
| sum_(k=0..n) 1/k! * u[n] (partial sums of e) | z*e**(1/z)/(z - 1), ROC: \|z\| > 1 |
| (s)_n/n! * a**n * u[n] (s real, (s)_n = Gamma(s + n)/Gamma(s) rising factorial; shown s = 1.5) | (1 - a*z**(-1))**(-s), ROC: \|z\| > \|a\| |
| C(s, n) * u[n] (generalized binomial coefficients, s real non-integer; shown s = 2.5) | (1 + z**(-1))**s, ROC: \|z\| > 1 |
| q**(n**2) (two-sided Gaussian sequence, \|q\| < 1; Jacobi theta function) | prod_(m=1..inf) (1 - q**(2*m))*(1 + q**(2*m - 1)*z)*(1 + q**(2*m - 1)*z**(-1)) (Jacobi triple product), ROC: 0 < \|z\| < inf |
| n/(n + 1) * u[n] = u[n] - u[n]/(n + 1) | z/(z - 1) + z*ln(1 - z**(-1)), ROC: \|z\| > 1 |
| **Window sequences (finite duration, z != 0)** | |
| rectangular window w[n] = 1, 0 <= n <= N - 1 | (1 - z**(-N))/(1 - z**(-1)) = sum_(n=0..N-1) z**(-n), ROC: z != 0 |
| periodic Hann window w[n] = 0.5 - 0.5*cos(2*pi*n/N), 0 <= n <= N - 1 (shown N = 8) | (1 - z**(-N))*[0.5/(1 - z**(-1)) - 0.25/(1 - e**(i*theta)*z**(-1)) - 0.25/(1 - e**(-i*theta)*z**(-1))], theta = 2*pi/N, ROC: z != 0 |
| Hamming window w[n] = 0.54 - 0.46*cos(2*pi*n/N), 0 <= n <= N - 1 (periodic form; symmetric form uses N - 1 in the denominator, shown N = 8) | (1 - z**(-N))*[0.54/(1 - z**(-1)) - 0.23/(1 - e**(i*theta)*z**(-1)) - 0.23/(1 - e**(-i*theta)*z**(-1))], theta = 2*pi/N, ROC: z != 0 |
| Blackman window w[n] = 0.42 - 0.5*cos(2*pi*n/N) + 0.08*cos(4*pi*n/N), 0 <= n <= N - 1 (shown N = 8) | (1 - z**(-N))*[0.42/(1 - z**(-1)) - 0.25*S_1(z) + 0.04*S_2(z)], S_k(z) = 1/(1 - e**(i*k*theta)*z**(-1)) + 1/(1 - e**(-i*k*theta)*z**(-1)), theta = 2*pi/N, ROC: z != 0 |
| general cosine-sum window w[n] = sum_(k=0..K) a_k*cos(2*pi*k*n/N), 0 <= n <= N - 1 (shown K = 3, a = 0.35875, -0.48829, 0.14128, -0.01168: Blackman-Harris 4-term, N = 6) | (1 - z**(-N))*[a_0/(1 - z**(-1)) + sum_(k=1..K) (a_k/2)*S_k(z)], ROC: z != 0 |
| triangular (Bartlett) causal window w[n] = 1 - \|n - M\|/M for 0 <= n <= 2M (shown M = 3) | z**(-3)*(1/3)*(1 - z**3)*(1 - z**(-3))/((1 - z)*(1 - z**(-1))), ROC: z != 0 |
| Hann-windowed exponential w[n]*a**n, w periodic Hann (shown N = 8, a = 0.6) | W(z/a) with W the periodic Hann transform above, ROC: z != 0 |
| **Periodic sequences, combs and alternating sequences** | |
| x[n] = x[n + N] for n >= 0 (causal periodic; period 4 with first period (0, 1, 2, 3), i.e. n mod 4) | X_1(z)/(1 - z**(-N)), X_1(z) = sum_(n=0..N-1) x[n]*z**(-n) = (z**(-1) + 2*z**(-2) + 3*z**(-3))/(1 - z**(-4)), ROC: \|z\| > 1 |
| sum_(k=0..inf) delta[n - k*N] (causal Kronecker comb of period N, shown N = 5) | 1/(1 - z**(-N)) = z**N/(z**N - 1), ROC: \|z\| > 1 |
| square wave: 1 for n mod 2N < N, 0 otherwise, n >= 0 (shown N = 3) | 1/((1 - z**(-1))*(1 + z**(-N))) = (1 - z**(-N))/((1 - z**(-1))*(1 - z**(-2*N))), ROC: \|z\| > 1 |
| (1 + (-1)**n)/2 * u[n] (indicator of even n) | 1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| > 1 |
| (1 - (-1)**n)/2 * u[n] (indicator of odd n) | z**(-1)/(1 - z**(-2)) = z/(z**2 - 1), ROC: \|z\| > 1 |
| (-1)**n * x[n] (alternating-sign modulation) for x[n] = a**n * u[n] | 1/(1 + a*z**(-1)) = z/(z + a), ROC: \|z\| > \|a\| |
| x[n] = 1 if n mod 3 == 1 else 0 (n >= 0) | z**(-1)/(1 - z**(-3)), ROC: \|z\| > 1 |
| geometric sawtooth x[n] = a**(n mod 3), n >= 0 | (1 + a*z**(-1) + a**2*z**(-2))/(1 - z**(-3)), ROC: \|z\| > 1 |
| n*a**n*(1 + (-1)**n)/2 * u[n] (n*a**n on even n only) | (1/2)*[a*z/(z - a)**2 - a*z/(z + a)**2] = 2*a**2*z**(-2)/(1 - a**2*z**(-2))**2, ROC: \|z\| > \|a\| |
| **Sampled-continuous equivalences: samples x[n] = x_c(n*T) of standard x_c(t) (T sampling period)** | |
| x_c(t) = e**(-a*t)*u(t), x[n] = e**(-a*n*T)*u[n] | z/(z - e**(-a*T)), ROC: \|z\| > e**(-a*T) |
| x_c(t) = t*u(t), x[n] = n*T*u[n] | T*z/(z - 1)**2, ROC: \|z\| > 1 |
| x_c(t) = t**2*u(t)/2, x[n] = (n*T)**2/2 * u[n] | T**2*z*(z + 1)/(2*(z - 1)**3), ROC: \|z\| > 1 |
| x_c(t) = t*e**(-a*t)*u(t) | T*e**(-a*T)*z/(z - e**(-a*T))**2, ROC: \|z\| > e**(-a*T) |
| x_c(t) = cos(W*t)*u(t) | z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1 |
| x_c(t) = sin(W*t)*u(t) | sin(W*T)*z/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1 |
| x_c(t) = e**(-a*t)*cos(W*t)*u(t) | z*(z - e**(-a*T)*cos(W*T))/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T) |
| x_c(t) = e**(-a*t)*sin(W*t)*u(t) | e**(-a*T)*sin(W*T)*z/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T) |
| x_c(t) = cosh(b*t)*u(t) (b real) | z*(z - cosh(b*T))/(z**2 - 2*cosh(b*T)*z + 1), ROC: \|z\| > e**(\|b\|*T) |
| x_c(t) = (1 - e**(-a*t))*u(t) (step response of a/(s + a)) | z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1 |
| x_c(t) = (1 - cos(W*t))/W**2 (step response of 1/(s**2 + W**2)) | (1/W**2)*[z/(z - 1) - z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1)], ROC: \|z\| > 1 |
| x_c(t) = t*u(t)/a - (1 - e**(-a*t))/a**2 (step response of 1/(s*(s + a))) | (1/a)*T*z/(z - 1)**2 - (1/a**2)*z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1 |
| **Zero-order-hold (step-invariant) equivalents G(z) = (1 - z**(-1)) * Z{step response of G(s)}** | |
| G(s) = 1/s (integrator) | T/(z - 1), ROC: \|z\| > 1 |
| G(s) = 1/s**2 (double integrator) | T**2*(z + 1)/(2*(z - 1)**2), ROC: \|z\| > 1 |
| G(s) = 1/s**3 | T**3*(z**2 + 4*z + 1)/(6*(z - 1)**3), ROC: \|z\| > 1 |
| G(s) = 1/(s + a), a != 0 | (1 - e**(-a*T))/(a*(z - e**(-a*T))), ROC: \|z\| > e**(-a*T) |
| G(s) = a/(s + a) | (1 - e**(-a*T))/(z - e**(-a*T)), ROC: \|z\| > e**(-a*T) |
| G(s) = 1/(s*(s + a)) (ZOH, unsimplified form) | (1/a)*T/(z - 1) - (1/a**2)*(1 - e**(-a*T))/(z - e**(-a*T)), ROC: \|z\| > 1 |
| G(s) = 1/(s**2 + W**2) | (1 - cos(W*T))*(z + 1)/(W**2*(z**2 - 2*cos(W*T)*z + 1)), ROC: \|z\| > 1 |
| G(s) = W/(s**2 + W**2) | (1 - cos(W*T))*(z + 1)/(W*(z**2 - 2*cos(W*T)*z + 1)), ROC: \|z\| > 1 |
| G(s) = 1/(s*(s**2 + W**2)) | (1 - z**(-1))*(T*z/(z - 1)**2 - (sin(W*T)/W)*z/(z**2 - 2*cos(W*T)*z + 1))/W**2, ROC: \|z\| > 1 |
| G(s) = 1/(s + a)**2 | ((1 - e**(-a*T))*(z - e**(-a*T)) - a*T*e**(-a*T)*(z - 1))/(a**2*(z - e**(-a*T))**2), ROC: \|z\| > e**(-a*T) |
| **Impulse-invariance equivalents H(z) = Z{T*h_c(n*T)} of H_c(s) (T sampling period)** | |
| H_c(s) = 1/(s + a) (h_c = e**(-a*t)) | T/(1 - e**(-a*T)*z**(-1)) = T*z/(z - e**(-a*T)), ROC: \|z\| > e**(-a*T) |
| H_c(s) = 1/(s + a)**2 (h_c = t*e**(-a*t)) | T**2*e**(-a*T)*z/(z - e**(-a*T))**2, ROC: \|z\| > e**(-a*T) |
| H_c(s) = W/(s**2 + W**2) (h_c = sin(W*t)) | T*sin(W*T)*z/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1 |
| H_c(s) = s/(s**2 + W**2) (h_c = cos(W*t)) | T*z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1 |
| H_c(s) = W/((s + a)**2 + W**2) (h_c = e**(-a*t)*sin(W*t)) | T*e**(-a*T)*sin(W*T)*z/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T) |
| H_c(s) = (s + a)/((s + a)**2 + W**2) (h_c = e**(-a*t)*cos(W*t)) | T*z*(z - e**(-a*T)*cos(W*T))/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T) |
| H_c(s) = 1/s (h_c = u(t), sampled with h_c(0) = 1) | T*z/(z - 1), ROC: \|z\| > 1 |
| H_c(s) = 1/(s*(s + a)) (h_c = (1 - e**(-a*t))/a) | (T/a)*z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1 |
| H_c(s) = 1/((s + a)*(s + b)) (h_c = (e**(-a*t) - e**(-b*t))/(b - a), a != b; shown a = 1.2, b = 3.1) | T*(z/(z - e**(-a*T)) - z/(z - e**(-b*T)))/(b - a), ROC: \|z\| > max(e**(-a*T), e**(-b*T)) |
| **Probability mass functions as Z-transforms (Z{p_k}(z) = G_X(1/z), G_X(s) = E[s**X])** | |
| Bernoulli(p): p_0 = 1 - p, p_1 = p | 1 - p + p*z**(-1), ROC: z != 0 |
| Binomial(N, p): p_k = C(N,k)*p**k*(1 - p)**(N - k) (shown N = 6) | (1 - p + p*z**(-1))**N, ROC: z != 0 |
| Poisson(lambda): p_k = e**(-lambda)*lambda**k/k! | e**(lambda*(z**(-1) - 1)), ROC: z != 0 |
| Geometric(p) on {0, 1, 2, ...}: p_k = p*(1 - p)**k | p/(1 - (1 - p)*z**(-1)) = p*z/(z - (1 - p)), ROC: \|z\| > 1 - p |
| Geometric(p) on {1, 2, ...}: p_k = p*(1 - p)**(k - 1) | p*z**(-1)/(1 - (1 - p)*z**(-1)) = p/(z - (1 - p)), ROC: \|z\| > 1 - p |
| NegativeBinomial(r, p) counting failures: p_k = C(k + r - 1, k)*p**r*(1 - p)**k (shown r = 3) | (p/(1 - (1 - p)*z**(-1)))**r, ROC: \|z\| > 1 - p |
| NegativeBinomial(r, p) counting trials: p_k = C(k - 1, r - 1)*p**r*(1 - p)**(k - r), k >= r (shown r = 3) | (p*z**(-1)/(1 - (1 - p)*z**(-1)))**r, ROC: \|z\| > 1 - p |
| Discrete uniform on {0, ..., N - 1}: p_k = 1/N (shown N = 6) | (1 - z**(-N))/(N*(1 - z**(-1))), ROC: z != 0 |
| Discrete uniform on {a, ..., b}: p_k = 1/(b - a + 1) (shown a = 2, b = 5) | (z**(-2) - z**(-6))/(4*(1 - z**(-1))), ROC: z != 0 |
| Logarithmic(q): p_k = -q**k/(k*ln(1 - q)), k >= 1 (shown q = 0.3) | ln(1 - q*z**(-1))/ln(1 - q), ROC: \|z\| > q |
| Zero-truncated Poisson(lambda): p_k = lambda**k*e**(-lambda)/(k!*(1 - e**(-lambda))), k >= 1 | (e**(lambda/z) - 1)/(e**lambda - 1), ROC: z != 0 |
| Shifted Poisson: p_k = e**(-lambda)*lambda**(k - 1)/(k - 1)!, k >= 1 | z**(-1)*e**(lambda*(z**(-1) - 1)), ROC: z != 0 |
| Poisson(lambda) thinned with retention probability p (binomial thinning) is Poisson(lambda*p) | e**(lambda*p*(z**(-1) - 1)), ROC: z != 0 |
| Poisson(lambda) delayed by 2 slots | z**(-2)*e**(lambda*(z**(-1) - 1)), ROC: z != 0 |
| sum of independent Binomial(N1, p) and Binomial(N2, p) is Binomial(N1 + N2, p) (N1 = 2, N2 = 4) | (1 - p + p*z**(-1))**2 * (1 - p + p*z**(-1))**4, ROC: z != 0 |
| **Random-process sequences: autocorrelation sequences and power spectral densities (S_xx(z) = Z{R_xx[k]})** | |
| white noise: R_xx[k] = sigma**2 * delta[k] | sigma**2, ROC: all z in C |
| AR(1) process x[n] = a*x[n - 1] + e[n] (var e = sigma**2, \|a\| < 1): R_xx[k] = sigma**2*a**\|k\|/(1 - a**2) | sigma**2/((1 - a*z**(-1))*(1 - a*z)), ROC: \|a\| < \|z\| < 1/\|a\| |
| MA(1) process x[n] = e[n] + theta*e[n - 1]: R_xx[0] = (1 + theta**2)*sigma**2, R_xx[+-1] = theta*sigma**2 (theta = 0.6) | sigma**2*(1 + theta*z**(-1))*(1 + theta*z) = sigma**2*(theta*z + 1 + theta**2 + theta*z**(-1)), ROC: 0 < \|z\| < inf |
| sampled random telegraph / first-order Gauss-Markov: R_xx(tau) = sigma**2*e**(-2*lambda*\|tau\|) sampled at T gives rho**\|k\| with rho = e**(-2*lambda*T) | sigma**2*(1 - rho**2)/((1 - rho*z**(-1))*(1 - rho*z)) (since Z{rho**\|k\|} = (1 - rho**2)/((1 - rho*z**(-1))*(1 - rho*z))), ROC: \|rho\| < \|z\| < 1/\|rho\| |
| Bernoulli(p) i.i.d. process: R[k] = p**2 + p*(1 - p)*delta[k] | fluctuation part C[k] = p*(1 - p)*delta[k] -> p*(1 - p) (flat PSD); the constant mean part p**2 has no ordinary z-transform (periodized 2*pi*p**2*delta(w) on \|z\| = 1 only), ROC: C: all z; mean part: distribution on \|z\| = 1 |
| **Same X(z), different ROC, different sequence (worked families)** | |
| (2**n - 1)*u[n] | z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: \|z\| > 2 (causal) |
| -u[n] - 2**n*u[-n - 1] | z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: 1 < \|z\| < 2 (two-sided) |
| (1 - 2**n)*u[-n - 1] | z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: \|z\| < 1 (anti-causal) |
| (-(1/3)*(1/2)**n + (4/3)*2**n)*u[n] | 1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: \|z\| > 2 (causal) |
| -(1/3)*(1/2)**n*u[n] - (4/3)*2**n*u[-n - 1] | 1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: 1/2 < \|z\| < 2 (two-sided) |
| ((1/3)*(1/2)**n - (4/3)*2**n)*u[-n - 1] | 1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: \|z\| < 1/2 (anti-causal) |
| (1 + (-1)**n)/2 * u[n]  (indicator of even n >= 0) | 1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| > 1 (causal) |
| -(1 + (-1)**n)/2 * u[-n - 1]  (minus indicator of even n <= -2) | 1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| < 1 (anti-causal) |
| (2/sqrt(3))*sin(2*pi*n/3)*u[n] | z/(z**2 + z + 1) = z**(-1)/(1 + z**(-1) + z**(-2)), ROC: \|z\| > 1 (causal; poles e**(+-2*pi*i/3)) |
| -(2/sqrt(3))*sin(2*pi*n/3)*u[-n - 1] | z/(z**2 + z + 1) = z**(-1)/(1 + z**(-1) + z**(-2)), ROC: \|z\| < 1 (anti-causal) |
| 2**(n/2)*sin(pi*n/4)*u[n] | z/(z**2 - 2*z + 2) (poles 1 +- i, radius sqrt(2), angle pi/4), ROC: \|z\| > sqrt(2) (causal) |
| -2**(n/2)*sin(pi*n/4)*u[-n - 1] | z/(z**2 - 2*z + 2) (poles 1 +- i, radius sqrt(2), angle pi/4), ROC: \|z\| < sqrt(2) (anti-causal) |
| (4**(-n) + n*2**(1 - n))*u[n] | z**3/((z - 1/2)**2*(z - 1/4)) (repeated + simple pole, X(z)/z = 1/(z - 1/4) + 1/(z - 1/2)**2), ROC: \|z\| > 1/2 (causal) |
| delta[n + 1] + (1/2)*delta[n] + (5/4)*(1/2)**(n - 1)*u[n - 1] | (z**2 + 1)/(z - 1/2) (improper: z + 1/2 + (5/4)/(z - 1/2)), ROC: \|z\| > 1/2, z = inf excluded (non-causal, one advance) |
| delta[n] | (1 - 0.5*z**(-1))/(1 - 0.5*z**(-1)) (pole-zero cancellation) = 1, ROC: all z in C (the ROC is larger than for the uncancelled pole) |
| delta[n] + (1/2)*delta[n - 1] (cancellation of pole at z = 1/2 by a zero) | (1 - 0.25*z**(-2))/(1 - 0.5*z**(-1)) = 1 + 0.5*z**(-1), ROC: \|z\| > 0 |
| (4/3)*(1/2)**\|n\| | 4/3 * (3/4)/((1 - 0.5*z**(-1))*(1 - 0.5*z)) = 1/((1 - 0.5*z**(-1))*(1 - 0.5*z)), ROC: 1/2 < \|z\| < 2 |

Rational Systems: Transfer Function, Stability, Difference Equations and Structures:

Difference Equation and Transfer Function: y[n] + sum_(k=1..N) a_k*y[n - k] = sum_(k=0..M) b_k*x[n - k] -> H(z) = Y(z)/X(z) = (sum_(k=0..M) b_k*z**(-k))/(1 + sum_(k=1..N) a_k*z**(-k)) (initial rest)
Alternative Sign Convention: y[n] = sum_(k=0..M) b_k*x[n - k] - sum_(k=1..N) a_k*y[n - k] is the same system; MATLAB/SciPy filter(b, a, x) uses a_0 = 1 and the transfer function B(z)/A(z) in powers of z**(-1)
Poles and Zeros: H(z) = z**(N - M)*(sum_(k=0..M) b_k*z**(M - k))/(z**N + sum_(k=1..N) a_k*z**(N - k)); zeros are the roots of the numerator polynomial, poles the roots of the denominator polynomial, plus N - M extra zeros at z = 0 if N > M or M - N extra poles at z = 0 if M > N
Impulse Response: h[n] = Z**(-1){H(z)}; for distinct poles p_k, h[n] = sum_k A_k*p_k**n*u[n] (plus FIR terms delta[n - j] when M >= N), A_k = lim_(z->p_k) (1 - p_k*z**(-1))*H(z)
Step Response: s[n] = sum_(k=-inf..n) h[k] <-> S(z) = H(z)/(1 - z**(-1)); steady state s[inf] = H(1) for stable H
Frequency Response: H(e**(i*w)) = \|H\|*e**(i*arg H); magnitude response \|H(e**(i*w))\|, phase response arg H, group delay tau_g(w) = -d arg H(e**(i*w))/dw
Geometric Pole-Zero Formula: \|H(e**(i*w))\| = \|b_0\|*prod_k \|e**(i*w) - z_k\| / prod_k \|e**(i*w) - p_k\| (distances from the point e**(i*w) on the unit circle to zeros and poles)
Sinusoidal Steady State: x[n] = cos(w0*n + phi) -> y[n] = \|H(e**(i*w0))\|*cos(w0*n + phi + arg H(e**(i*w0))) after transients (stable system)
DC Gain and Nyquist Gain: H(1) = sum h[n] (DC), H(-1) = sum (-1)**n*h[n] (Nyquist frequency w = pi)
Second-Order Stability Triangle: poles of z**2 + a_1*z + a_2 lie strictly inside the unit circle iff \|a_2\| < 1 and \|a_1\| < 1 + a_2
Jury Condition (Quadratic): D(z) = z**2 + a_1*z + a_2 is Schur stable iff D(1) = 1 + a_1 + a_2 > 0, D(-1) = 1 - a_1 + a_2 > 0 and \|a_2\| < 1
Jury Condition (Cubic): D(z) = z**3 + a_1*z**2 + a_2*z + a_3 is Schur stable iff D(1) > 0, D(-1) < 0, \|a_3\| < 1 and \|1 - a_3**2\| > \|a_2 - a_3*a_1\|
Jury Test (General): for D(z) = a_0*z**n + ... + a_n with a_0 > 0 the necessary conditions are D(1) > 0, (-1)**n*D(-1) > 0 and \|a_n\| < a_0; the Jury table rows b_k = a_0*a_k - a_n*a_(n - k) (k = 0..n-1), c_k, ... must satisfy \|b_0\| > \|b_(n-1)\|, \|c_0\| > \|c_(n-2)\|, ... continuing until a row with three entries remains (all inequalities together are necessary and sufficient)
Schur-Cohn Test (Step-Down): for A_n(z) = 1 + sum a_k*z**(-k), set k_n = a_n and a_j^(m-1) = (a_j^(m) - k_m*a_(m-j)^(m))/(1 - k_m**2); all roots lie in \|z\| < 1 iff \|k_m\| < 1 for m = n, n-1, ..., 1
Schur-Cohn Equivalent (Reflection Coefficients): A stable minimum-phase polynomial A(z) corresponds one-to-one to a sequence of reflection (PARCOR) coefficients k_1..k_n in (-1, 1)
Routh via Bilinear Transform: substitute z = (1 + w)/(1 - w) (so \|z\| < 1 <-> Re(w) < 0) in D(z), multiply by (1 - w)**n and apply the Routh-Hurwitz array to the result
Lyapunov Stability (Discrete): x[k + 1] = A*x[k] is asymptotically stable iff for some (every) Q = Q^T > 0 the Stein equation A^T*P*A - P = -Q has a unique solution P = P^T > 0; equivalently rho(A) < 1
Lyapunov Series Solution: P = sum_(k=0..inf) (A^T)**k * Q * A**k when rho(A) < 1
Eigenvalue Criterion: x[k + 1] = A*x[k] with A in R**(n x n): A**k -> 0 iff rho(A) < 1; bounded iff rho(A) <= 1 and unit-modulus eigenvalues are semisimple (simple Jordan blocks)
Marginal Stability: poles on the unit circle that are simple give bounded impulse response but not BIBO stability (bounded input can excite resonance, e.g. 1/(1 - z**(-1)) accumulator)
Homogeneous Solution (Distinct Roots): y_h[n] = sum_k c_k*p_k**n for distinct characteristic roots p_k of z**N + a_1*z**(N - 1) + ... + a_N = 0
Homogeneous Solution (Repeated Root of Multiplicity m): terms (c_0 + c_1*n + ... + c_(m-1)*n**(m - 1))*p**n
Homogeneous Solution (Complex Pair p = r*e**(+-i*w)): r**n*(c_1*cos(w*n) + c_2*sin(w*n))
Homogeneous Solution (Root at Zero): a root p = 0 contributes only a finite transient (terms vanish after the multiplicity-th step)
Particular Solution by Undetermined Coefficients: forcing x[n] = c**n requires y_p = K*c**n with K = B(c)/A(c) when c is not a characteristic root; if c is a characteristic root of multiplicity m use K*n**m*c**n (resonance)
Unilateral Solution With Initial Conditions (Second Order): y[n] + a_1*y[n - 1] + a_2*y[n - 2] = x[n], n >= 0 -> Y_+(z) = (X_+(z) - a_1*y[-1] - a_2*y[-2] - a_2*y[-1]*z**(-1))/(1 + a_1*z**(-1) + a_2*z**(-2))
Unilateral Solution With Initial Conditions (First Order): y[n] - a*y[n - 1] = x[n], n >= 0 -> Y_+(z) = (X_+(z) + a*y[-1])/(1 - a*z**(-1))
Zero-Input and Zero-State Response: Y_+(z) = (initial-condition polynomial)/A(z) + (B(z)/A(z))*X_+(z); the first term is the zero-input response, the second the zero-state response
Natural and Forced Response: natural response = terms with the poles of H(z); forced response = terms with the poles of X(z) (poles cancelling give a disappearing natural mode)
Fibonacci Recurrence via Z: F[n] = F[n - 1] + F[n - 2], F[0] = 0, F[1] = 1 -> F(z) = z**(-1)/(1 - z**(-1) - z**(-2)) = z/(z**2 - z - 1), F[n] = (phi**n - (-1/phi)**n)/sqrt(5), phi = (1 + sqrt(5))/2
Growth Recursion (Compound Interest): y[n] = (1 + r)*y[n - 1] + x[n] -> H(z) = 1/(1 - (1 + r)*z**(-1)), pole at 1 + r (not BIBO stable for r > 0)
Moving Average: y[n] = (1/M)*sum_(k=0..M-1) x[n - k] -> H(z) = (1 - z**(-M))/(M*(1 - z**(-1))), zeros at the M-th roots of unity except z = 1
Accumulator (Discrete Integrator): y[n] = y[n - 1] + x[n] -> H(z) = 1/(1 - z**(-1)) = z/(z - 1), pole at z = 1
Trapezoidal Integrator: y[n] = y[n - 1] + (T/2)*(x[n] + x[n - 1]) -> H(z) = (T/2)*(1 + z**(-1))/(1 - z**(-1)) (bilinear image of 1/s)
Backward-Difference Differentiator: y[n] = (x[n] - x[n - 1])/T -> H(z) = (1 - z**(-1))/T, \|H(e**(i*w))\| = (2/T)*\|sin(w/2)\|
Central-Difference Differentiator: y[n] = (x[n + 1] - x[n - 1])/(2*T) -> H(z) = (z - z**(-1))/(2*T), H(e**(i*w)) = i*sin(w)/T
Leaky Integrator / Exponential Smoothing: y[n] = (1 - alpha)*y[n - 1] + alpha*x[n] -> H(z) = alpha/(1 - (1 - alpha)*z**(-1)), pole 1 - alpha, DC gain 1, 3 dB cutoff cos(w_c) = 1 - alpha**2/(2*(1 - alpha))
Feedforward Comb: y[n] = x[n] + g*x[n - D] -> H(z) = 1 + g*z**(-D), zeros at z = (-g)**(1/D)*e**(i*2*pi*k/D)
Feedback (IIR) Comb: y[n] = x[n] + g*y[n - D] -> H(z) = 1/(1 - g*z**(-D)), poles at \|g\|**(1/D)*e**(i*2*pi*k/D) (stable iff \|g\| < 1)
DC Blocker: H(z) = (1 - z**(-1))/(1 - R*z**(-1)), 0 < R < 1 (R near 1), zero at DC and pole at R
Notch Filter: H(z) = (1 - 2*cos(w0)*z**(-1) + z**(-2))/(1 - 2*R*cos(w0)*z**(-1) + R**2*z**(-2)) with zeros on the unit circle at e**(+-i*w0) and poles at R*e**(+-i*w0)
Resonator: H(z) = 1/(1 - 2*R*cos(w0)*z**(-1) + R**2*z**(-2)), peak near w0 for R close to 1
First-Order All-Pass: H(z) = (z**(-1) - a*)/(1 - a*z**(-1)), \|a\| < 1, \|H(e**(i*w))\| = 1 for all w; pole at a, zero at 1/a*
General All-Pass: H_ap(z) = z**(-N)*A*(1/z*)/A(z) = prod_k (z**(-1) - p_k*)/(1 - p_k*z**(-1)) for A(z) = prod (1 - p_k*z**(-1)); \|H_ap\| = 1 on \|z\| = 1
All-Pass Properties: poles and zeros are reflections about the unit circle; \|H_ap\| < 1 for \|z\| > 1 and > 1 for \|z\| < 1 when stable; phase is strictly decreasing and group delay positive; a cascade of all-pass sections is all-pass
Minimum-Phase System: all poles and zeros inside \|z\| < 1 (stable causal with stable causal inverse); among systems with the same \|H(e**(i*w))\| it has the smallest group delay and the most energy concentrated near n = 0
Maximum-Phase System: all zeros outside \|z\| = 1 (FIR: time-reverse of a minimum-phase FIR)
Minimum-Phase / All-Pass Decomposition: H(z) = H_min(z)*H_ap(z), where H_min has every zero of H reflected inside the unit circle and H_ap collects the reflected zeros
Magnitude-Equivalent Systems: reflecting a zero z_0 to 1/z_0* multiplies \|H(e**(i*w))\| by the constant \|z_0\| (changes only the phase and energy delay)
Linear-Phase FIR Symmetry: h[n] = h[M - n] (symmetric) or h[n] = -h[M - n] (antisymmetric) give H(e**(i*w)) = e**(-i*w*M/2)*A(w) (symmetric) or i*e**(-i*w*M/2)*A(w) (antisymmetric) with real amplitude A(w)
Linear-Phase Type I: symmetric, M even; A(w) = h[M/2] + 2*sum_(k=1..M/2) h[M/2 - k]*cos(k*w); no forced zeros
Linear-Phase Type II: symmetric, M odd; A(w) = 2*sum_(k=1..(M+1)/2) h[(M+1)/2 - k]*cos(w*(k - 1/2)); forced zero at z = -1 (cannot be a highpass)
Linear-Phase Type III: antisymmetric, M even; A(w) = 2*sum_(k=1..M/2) h[M/2 - k]*sin(k*w); forced zeros at z = 1 and z = -1 (Hilbert transformers, differentiators)
Linear-Phase Type IV: antisymmetric, M odd; A(w) = 2*sum_(k=1..(M+1)/2) h[(M+1)/2 - k]*sin(w*(k - 1/2)); forced zero at z = 1 (cannot be a lowpass)
Linear-Phase Zero Constellations: zeros of a linear-phase FIR occur in reciprocal and conjugate sets (z_0, 1/z_0, z_0*, 1/z_0*); real zeros off the unit circle come in pairs (r, 1/r), zeros on the unit circle may be single
Constant Group Delay: linear-phase FIR of length M + 1 has group delay M/2 samples (integer for M even, half-integer for M odd)
Generalized Linear Phase: H(e**(i*w)) = A(w)*e**(i*(beta - alpha*w)) with alpha = M/2 and beta = 0 or pi/2 (types I-IV), constant group delay alpha
Direct Form I: separate delay line for the feedforward (b_k) and feedback (a_k) parts: M + N delays
Direct Form II (Canonical): shared delay line w[n] = x[n] - sum a_k*w[n - k], y[n] = sum b_k*w[n - k]: max(M, N) delays
Transposed Direct Forms: reversing all branches of a signal-flow graph and swapping input and output preserves the transfer function; transposed DF-II has state updates s_k[n + 1] = b_k*x[n] - a_k*y[n] + s_(k+1)[n]
Cascade Form: H(z) = G*prod_(j=1..J) (1 + b_(1j)*z**(-1) + b_(2j)*z**(-2))/(1 + a_(1j)*z**(-1) + a_(2j)*z**(-2)) (second-order sections, SOS); pairing poles with nearest zeros and ordering by pole radius reduces overflow and noise
Parallel Form: H(z) = c + sum_k (r_k)/(1 - p_k*z**(-1)) (real-coefficient sections combine conjugate pairs); partial-fraction implementation
Lattice FIR Structure: A_m(z) = A_(m-1)(z) + k_m*z**(-m)*A_(m-1)(1/z) (step-up recursion) with reflection coefficients k_m; the all-pole lattice implements 1/A_n(z) and is stable iff \|k_m\| < 1
Lattice-Ladder (Gray-Markel) IIR: all-pole lattice with tap weights c_m on the backward signals realizes a general rational H(z) = B(z)/A(z)
Frequency-Sampling Structure: FIR H(z) = ((1 - z**(-N))/N)*sum_(k=0..N-1) H[k]/(1 - e**(i*2*pi*k/N)*z**(-1)) (comb in series with parallel resonators; poles cancelled by comb zeros exactly in theory)
State-Space Realization: x[n + 1] = A*x[n] + B*u[n], y[n] = C*x[n] + D*u[n] -> H(z) = C*(z*I - A)**(-1)*B + D; the realization is not unique (similarity transformations T: (T**(-1)*A*T, T**(-1)*B, C*T, D))
Controllable Canonical Form: for H(z) = (b_1*z**(n-1) + ... + b_n)/(z**n + a_1*z**(n-1) + ... + a_n): A = companion matrix with last row (-a_n, ..., -a_1) (first rows shifted identity), B = e_n, C = (b_n, ..., b_1)
Observable Canonical Form: the transpose (A^T, C^T, B^T, D) realizes the same transfer function
Coefficient Quantization Sensitivity: pole movement dp_k/da_j = -p_k**(N - j)/prod_(l != k) (p_k - p_l), large when poles cluster; hence high-order direct forms are replaced by cascade or parallel forms
Roundoff Noise in Direct Form: noise power gain sum_n h_e[n]**2 where h_e is the impulse response from each rounding point to the output
Limit Cycles: zero-input oscillations caused by quantization in recursive filters (granular and overflow types); saturation arithmetic removes overflow oscillations in second-order sections that satisfy the Ebert-Mazo-Taylor condition
Frequency Response of FIR Moving Average: H(e**(i*w)) = e**(-i*w*(M - 1)/2)*sin(M*w/2)/(M*sin(w/2)) (Dirichlet kernel), nulls at w = 2*pi*k/M
Group Delay Formula: tau_g(w) = Re(sum_n n*h[n]*e**(-i*w*n)/H(e**(i*w))); for a rational H(z) = K*prod(z - z_k)/prod(z - p_k) with N_z zeros and N_p poles (origin included), tau_g(w) = (N_p - N_z)/2 + (1/2)*[sum_k (1 - \|p_k\|**2)/\|e**(i*w) - p_k\|**2 - sum_k (1 - \|z_k\|**2)/\|e**(i*w) - z_k\|**2]
Group Delay of a First-Order All-Pass: tau_g(w) = (1 - a**2)/(1 + a**2 - 2*a*cos(w)) for H(z) = (z**(-1) - a)/(1 - a*z**(-1)), real a
Bounded-Real and Positive-Real: H(z) is bounded-real (\|H\| <= 1 on \|z\| >= 1) iff passive/contractive; the discrete bounded-real lemma gives an LMI in the state-space (A, B, C, D) realization
Energy and H2 Norm: \|\|H\|\|_2**2 = sum_n \|h[n]\|**2 = (1/(2*pi))*integral(-pi..pi) \|H(e**(i*w))\|**2 dw = trace(D*D^T + C*P*C^T) with P solving A*P*A^T - P = -B*B^T (stable A)
H-infinity Norm: \|\|H\|\|_inf = sup_w \|H(e**(i*w))\|; submultiplicative under cascade and equals the l2-induced gain
Spectral Factorization of a Rational Spectrum: S(z) = sigma**2*B(z)*B(1/z)/(A(z)*A(1/z)) with B, A minimum-phase (zeros and poles inside the unit circle); the factor sigma**2*B(z)/A(z) is the innovations (whitening) filter

Digital Filter Design:

Impulse Invariance: h[n] = T*h_c(n*T); for H_c(s) = sum_k A_k/(s - p_k): H(z) = sum_k A_k*T/(1 - e**(p_k*T)*z**(-1)); poles map by z_k = e**(p_k*T), zeros do not map by the same rule
Impulse Invariance Aliasing: H(e**(i*w)) = sum_(k=-inf..inf) H_c(i*(w + 2*pi*k)/T); the design is only suitable for band-limited (lowpass, bandpass) responses, not for highpass
Step Invariance (ZOH Equivalent): H(z) = (1 - z**(-1))*sum over the poles p of H_c(s)/s of Res_(s = p)[(H_c(s)/s)/(1 - e**(s*T)*z**(-1))] (equivalently (1 - z**(-1))*Z{step response of H_c sampled at n*T})
Bilinear Transform: s = (2/T)*(1 - z**(-1))/(1 + z**(-1)), z = (1 + s*T/2)/(1 - s*T/2); maps Re(s) < 0 to \|z\| < 1 and the axis s = i*W to the unit circle exactly once (no aliasing)
Bilinear Frequency Warping: W = (2/T)*tan(w/2), w = 2*arctan(W*T/2) (digital w in (-pi, pi) <-> analog W in (-inf, inf)); low frequencies map nearly linearly (W*T ~ w)
Bilinear Prewarping: to place the analog critical frequency W_c at the digital w_c, design with W_c' = (2/T)*tan(w_c/2); equivalently use s = (W_c/tan(w_c/2))*(1 - z**(-1))/(1 + z**(-1))
Bilinear: Analog Zeros at Infinity: analog zeros at s = inf map to z = -1 (Nyquist), giving factors (1 + z**(-1)) in the numerator
Bilinear Order Counting: an N-th order analog all-pole lowpass becomes an N-th order digital filter with N zeros at z = -1
Backward Euler (Backward Difference) Map: s = (1 - z**(-1))/T, z = 1/(1 - s*T); maps the left half-plane into the disc \|z - 1/2\| < 1/2 (stable but poles squeezed toward the origin); the axis s = i*W maps to the circle \|z - 1/2\| = 1/2
Forward Euler (Forward Difference) Map: s = (z - 1)/T, z = 1 + s*T; maps the left half-plane to Re(z) < 1, so stable analog poles can map outside the unit circle (stability not preserved)
Matched-Z Method: poles and finite zeros s = q map to z = e**(q*T); zeros at s = inf are placed at z = -1 (or omitted), and the gain is matched at a reference frequency (usually DC)
First-Order Lowpass via Bilinear (Prewarped): K = tan(w_c/2): H(z) = K*(1 + z**(-1))/((1 + K) + (K - 1)*z**(-1)), DC gain 1, \|H(e**(i*w_c))\|**2 = 1/2
Second-Order Butterworth Lowpass via Bilinear (Prewarped): K = tan(w_c/2): H(z) = K**2*(1 + z**(-1))**2/((1 + sqrt(2)*K + K**2) + 2*(K**2 - 1)*z**(-1) + (1 - sqrt(2)*K + K**2)*z**(-2)), DC gain 1, \|H(e**(i*w_c))\|**2 = 1/2
Butterworth Analog Prototype: \|H_c(i*W)\|**2 = 1/(1 + (W/W_c)**(2*N)); poles s_k = W_c*e**(i*pi*(2*k + N - 1)/(2*N)), k = 1..N (left half-plane), maximally flat at W = 0
Butterworth Order: N >= log((10**(A_s/10) - 1)/(10**(A_p/10) - 1))/(2*log(W_s/W_p)) for passband attenuation A_p dB at W_p and stopband attenuation A_s dB at W_s
Chebyshev Type I: \|H_c(i*W)\|**2 = 1/(1 + eps**2*T_N(W/W_p)**2), equiripple passband, monotone stopband; N >= arccosh(sqrt((10**(A_s/10) - 1)/(10**(A_p/10) - 1)))/arccosh(W_s/W_p), eps = sqrt(10**(A_p/10) - 1)
Chebyshev Type II (Inverse Chebyshev): \|H_c(i*W)\|**2 = 1/(1 + 1/(eps**2*T_N(W_s/W)**2)), monotone passband, equiripple stopband, finite zeros on the imaginary axis
Elliptic (Cauer): \|H_c(i*W)\|**2 = 1/(1 + eps**2*R_N(xi, W/W_p)**2) with R_N an elliptic rational function; equiripple in both bands, minimum order for given specifications, transition steepest
Bessel Prototype: H_c(s) = theta_N(0)/theta_N(s/W_0) with reverse Bessel polynomial theta_N; maximally flat group delay at W = 0 (the bilinear transform does not preserve the flat delay)
Lowpass-to-Lowpass Digital Transformation: Z**(-1) -> (z**(-1) - alpha)/(1 - alpha*z**(-1)) with alpha = sin((w_p - w_c)/2)/sin((w_p + w_c)/2) maps a prototype lowpass of cutoff w_p to cutoff w_c (all-pass substitution)
Lowpass-to-Highpass Digital Transformation: Z**(-1) -> -(z**(-1) + alpha)/(1 + alpha*z**(-1)) with alpha = -cos((w_p + w_c)/2)/cos((w_p - w_c)/2) (prototype cutoff w_p, highpass cutoff w_c)
Lowpass-to-Bandpass and Bandstop Digital Transformations: Z**(-1) -> second-order all-pass in z**(-1) (Constantinides), with parameters from the band edges w_1, w_2: alpha = cos((w_2 + w_1)/2)/cos((w_2 - w_1)/2)
Window Method (FIR): h[n] = h_d[n]*w[n], h_d[n] = sin(w_c*(n - M/2))/(pi*(n - M/2)) for the ideal linear-phase lowpass of cutoff w_c, w[n] a window of length M + 1; the frequency response is the periodic convolution of the ideal response with W(e**(i*w))
Gibbs Phenomenon: truncating the ideal response with a rectangular window leaves a peak overshoot of about 8.95 percent of the jump, independent of M
Window Properties (approx., M + 1 taps): rectangular peak sidelobe -13 dB, minimum stopband attenuation 21 dB; Hann -31 dB / 44 dB; Hamming -41 dB / 53 dB; Blackman -57 dB / 74 dB; transition width about 1.8*pi/M, 6.2*pi/M, 6.6*pi/M, 11*pi/M respectively
Kaiser Window: w[n] = I_0(beta*sqrt(1 - ((n - M/2)/(M/2))**2))/I_0(beta), 0 <= n <= M; beta = 0.1102*(A - 8.7) for A > 50, 0.5842*(A - 21)**0.4 + 0.07886*(A - 21) for 21 <= A <= 50, 0 for A < 21
Kaiser Order Estimate: M ~ (A - 8)/(2.285*Delta_w) for stopband attenuation A dB and transition width Delta_w (rad/sample)
Parks-McClellan (Remez) Equiripple Design: minimizes the weighted Chebyshev error max \|W(w)*(A(w) - D(w))\| over the bands; by the alternation theorem the optimum amplitude (r + 1 cosine/sine coefficients) has at least r + 2 extremal frequencies of alternating error sign
Kaiser FIR Order Estimate (Equiripple): M ~ (-10*log10(delta_1*delta_2) - 13)/(14.6*Delta_f) with Delta_f = Delta_w/(2*pi) (passband ripple delta_1, stopband ripple delta_2)
Least-Squares FIR Design: minimize integral W(w)*\|A(w) - D(w)\|**2 dw; closed-form (weighted normal equations, Toeplitz plus Hankel structure); optimal in energy but not equiripple
Frequency-Sampling FIR Design: choose H[k] on the grid w_k = 2*pi*k/N (with linear-phase constraints), h[n] = (1/N)*sum H[k]*e**(i*2*pi*k*n/N); transition samples reduce stopband ripple
Ideal Hilbert Transformer: h[n] = 2/(pi*n) for n odd, 0 for n even (equivalently (2/(pi*n))*sin**2(pi*n/2)), H(e**(i*w)) = -i*sgn(w) on (-pi, pi); realized by type III or IV FIR
Ideal Digital Differentiator: H(e**(i*w)) = i*w on (-pi, pi), h[n] = cos(pi*n)/n for n != 0 and h[0] = 0
Ideal Fractional Delay: H(e**(i*w)) = e**(-i*w*D), h[n] = sinc(n - D) = sin(pi*(n - D))/(pi*(n - D)); FIR approximations use windowing or Lagrange interpolation; IIR approximation: Thiran all-pass
Thiran All-Pass Fractional Delay: H(z) = z**(-N)*A(1/z)/A(z), A(z) = 1 + sum_(k=1..N) a_k*z**(-k), a_k = (-1)**k*C(N,k)*prod_(n=0..N) (D - N + n)/(D - N + k + n); maximally flat group delay equal to D at w = 0; stable for D > N - 1
Thiran First Order: a_1 = -(D - 1)/(D + 1), H(z) = (a_1 + z**(-1))/(1 + a_1*z**(-1)), group delay at w = 0 equal to D
Raised-Cosine / Nyquist Pulse Condition: p[n] with sum_k P(e**(i*(w - 2*pi*k/M))) = const (Nyquist(M) filter) <-> p[M*n] = delta[n] (zero ISI at the symbol rate)
Digital Resonator Design (Pole Placement): poles at r*e**(+-i*w0) with r = 1 - B/2 (B the 3 dB bandwidth in rad/sample, approximate for small B)
Notch Bandwidth Design: zeros at e**(+-i*w0), poles at r*e**(+-i*w0), r ~ 1 - B/2; the 3 dB notch width is approximately B
Peaking and Shelving Filters (Audio EQ Biquads): H(z) = (b_0 + b_1*z**(-1) + b_2*z**(-2))/(a_0 + a_1*z**(-1) + a_2*z**(-2)) derived from analog prototypes by bilinear transform with prewarping at the center frequency
Zero-Phase Filtering: forward-backward filtering y = reverse(filter(h, reverse(filter(h, x)))) has frequency response \|H(e**(i*w))\|**2 (zero phase, squared magnitude, doubled order effective), requires non-causal batch processing
Spectral Transformations Preserve Stability: any substitution Z**(-1) -> all-pass function maps the unit disc to itself and preserves stability; non-all-pass substitutions generally do not

Multirate Systems, Sampled-Data Systems and Digital Control:

Noble Identity for Decimation: (down M) following a filter H(z**M) equals the filter H(z) following (down M); filtering by H(z**M) before decimation costs M times more than H(z) after
Noble Identity for Interpolation: a filter H(z) preceding an expander (up L) equals the expander followed by the filter H(z**L)
Type I Polyphase Decomposition: H(z) = sum_(k=0..M-1) z**(-k)*E_k(z**M), E_k(z) = sum_n h[M*n + k]*z**(-n)
Type II Polyphase Decomposition: H(z) = sum_(k=0..M-1) z**(-(M - 1 - k))*R_k(z**M), R_k = E_(M-1-k)
Polyphase Decimator: y[m] = sum_k (E_k * x_k)[m] with x_k[m] = x[M*m - k]; every branch runs at the low rate, cutting computation by about M
Polyphase Interpolator: the L polyphase components of the interpolation filter run at the low rate and their outputs are interleaved (commutator)
Sample-Rate Conversion by L/M: expander (up L), lowpass filter H(z) of gain L and cutoff min(pi/L, pi/M), decimator (down M); output Y(z) = (1/M)*sum_(k=0..M-1) G(W_M**k*z**(1/M)) with G(z) = H(z)*X(z**L), W_M = e**(-i*2*pi/M)
Spectrum After Expansion: x_up[n] = x[n/L] -> X_up(e**(i*w)) = X(e**(i*w*L)): L compressed images of the baseband in (-pi, pi)
Spectrum After Decimation: y[n] = x[M*n] -> Y(e**(i*w)) = (1/M)*sum_(k=0..M-1) X(e**(i*(w - 2*pi*k)/M)): aliasing unless X is band-limited to \|w\| < pi/M
CIC (Cascaded Integrator-Comb) Filter: H(z) = ((1 - z**(-R*M))/(1 - z**(-1)))**N (decimation factor R, differential delay M, N stages); multiplier-free, DC gain (R*M)**N
CIC Frequency Response: \|H(e**(i*w))\| = \|sin(w*R*M/2)/sin(w/2)\|**N, nulls at w = 2*pi*k/(R*M) (the aliasing bands folded onto the baseband after decimation by R)
CIC Register Growth (Hogenauer): output word length B_in + ceil(N*log2(R*M)) bits; integrators may overflow harmlessly in two's-complement arithmetic because the combined result is modulo-consistent
Half-Band Filter: h[2*n] = 0 for n != 0 and h[0] = 1/2 -> H(z) + H(-z) = 1; for zero-phase half-band A(w) + A(pi - w) = 1, so passband and stopband edges are symmetric about pi/2 and the stopband and passband ripples are equal
Nyquist (L-th Band) Filter: h[L*n] = delta[n] (up to scale) <-> sum_(k=0..L-1) H(W_L**k*z) = L, W_L = e**(-i*2*pi/L)
Two-Channel Filter Bank (Analysis/Synthesis): output = (1/2)*[H_0(z)*G_0(z) + H_1(z)*G_1(z)]*X(z) + (1/2)*[H_0(-z)*G_0(z) + H_1(-z)*G_1(z)]*X(-z) (distortion transfer T(z) plus aliasing term)
Alias Cancellation Conditions: G_0(z) = H_1(-z) and G_1(z) = -H_0(-z) remove the X(-z) term identically
Perfect Reconstruction Condition: T(z) = (1/2)*[H_0(z)*H_1(-z) - H_1(z)*H_0(-z)] = c*z**(-d) (pure delay) after alias cancellation
QMF (Quadrature Mirror) Filters: H_1(z) = H_0(-z), G_0 = H_0(z), G_1 = -H_0(-z); alias-free, T(z) = (1/2)*(H_0(z)**2 - H_0(-z)**2), exact PR only for trivial (two-tap) FIR cases
Conjugate Quadrature (Orthogonal PR) Filters: H_1(z) = -z**(-(L - 1))*H_0(-1/z), G_0(z) = z**(-(L - 1))*H_0(1/z), G_1(z) = z**(-(L - 1))*H_1(1/z) (L even); PR iff \|H_0(e**(i*w))\|**2 + \|H_0(e**(i*(w + pi)))\|**2 = 2 (power complementary)
Haar Filter Bank Example: H_0(z) = (1 + z**(-1))/sqrt(2), H_1(z) = (1 - z**(-1))/sqrt(2); \|H_0\|**2 + \|H_1\|**2 = 2 on the unit circle and the bank reconstructs with delay 1
Polyphase Matrix Form of PR: E(z) the 2x2 analysis polyphase matrix, R(z) the synthesis matrix: R(z)*E(z) = z**(-d)*I is PR; paraunitary E(z) (E~(z)*E(z) = I) gives orthogonal banks, lossless lattices parametrize them
Lifting Scheme: any two-channel PR FIR filter bank factors into lifting steps (predict P, update U): s = x_even + U(d), d = x_odd - P(x_even) (inverse trivially by reversing signs)
Zero-Order-Hold Equivalent (Step-Invariant): G(z) = (1 - z**(-1))*Z{G(s)/s} = ((z - 1)/z)*Z{L**(-1){G(s)/s}(t = n*T)}; exact for piecewise-constant inputs
ZOH State-Space Equivalent: x[n + 1] = A_d*x[n] + B_d*u[n], A_d = e**(A*T), B_d = integral(0..T) e**(A*tau) dtau * B, C_d = C, D_d = D; G(z) = C*(z*I - A_d)**(-1)*B_d + D
Matrix Exponential Block Trick: exp([[A, B], [0, 0]]*T) = [[A_d, B_d], [0, I]] (computes A_d and B_d simultaneously)
ZOH Equivalent For Invertible A: B_d = A**(-1)*(A_d - I)*B
Tustin (Bilinear) State-Space Equivalent: A_d = (I - h*A/2)**(-1)*(I + h*A/2), B_d = sqrt(h)*(I - h*A/2)**(-1)*B, C_d = sqrt(h)*C*(I - h*A/2)**(-1), D_d = D + (h/2)*C*(I - h*A/2)**(-1)*B
First-Order Hold Equivalent (Triangle Hold): G(z) = ((z - 1)**2/(T*z))*Z{G(s)/s**2}, predictive (non-causal) or delayed variants
Sampled-Data Poles Under ZOH: the poles of G(z) are e**(p*T) for the poles p of G(s); the zeros of G(z) do not map by e**(q*T) in general (sampling zeros appear for relative degree >= 2 and tend to the zeros of the ZOH polynomial as T -> 0)
Sampling Zeros (Astrom-Hagander-Sternby): for G(s) of relative degree r, as T -> 0 the extra discrete zeros approach the roots of the Euler-Frobenius-type polynomial: r = 2: z = -1; r = 3: z = -2 +- sqrt(3) (one outside the unit circle)
Modified Z-Transform: F(z, m) = sum_(n>=0) f((n + m)*T)*z**(-n), 0 <= m < 1; example f(t) = e**(-a*t): F(z, m) = e**(-a*m*T)*z/(z - e**(-a*T))
Delayed Sampling With Fractional Delay: for a delay tau = (l + theta)*T with 0 < theta < 1, Z{f(n*T - tau)}(z) = z**(-(l + 1))*F(z, 1 - theta); an integer delay d contributes z**(-d) (poles at the origin)
Delay Systems in Closed Loop: a plant G(z)*z**(-d) has characteristic polynomial A(z)*z**d + K*B(z); each unit of delay adds a pole at the origin and tightens the stability margin
Pulse Transfer Function of Cascaded Sampled Elements: G_1(z)*G_2(z) if a sampler separates them; Z{G_1(s)*G_2(s)} (a single transform of the product) if not
Closed-Loop Sampled Transfer Function: T(z) = C(z)*G(z)/(1 + C(z)*G(z)) for unity feedback with sampler and ZOH inside the loop
Discrete PID (Positional Form): u[n] = K_p*e[n] + K_i*T*sum_(k=0..n) e[k] + (K_d/T)*(e[n] - e[n - 1]); C(z) = K_p + K_i*T*z/(z - 1) + (K_d/T)*(z - 1)/z (backward-rectangle integral and backward difference)
Discrete PID (Velocity Form): u[n] - u[n - 1] = K_p*(e[n] - e[n - 1]) + K_i*T*e[n] + (K_d/T)*(e[n] - 2*e[n - 1] + e[n - 2]) (incremental, anti-windup friendly)
Discrete PID With Tustin Integral: C(z) = K_p + K_i*(T/2)*(z + 1)/(z - 1) + (K_d/T)*(z - 1)/z (the derivative may be low-pass filtered by a first-order section with pole at e**(-T/T_f))
Deadbeat State Feedback: choose K so that A - B*K is nilpotent ((A - B*K)**n = 0), characteristic polynomial z**n; the state reaches zero in at most n steps for controllable (A, B)
Ackermann's Formula (Pole Placement): K = [0 ... 0 1]*C_ctrb**(-1)*phi(A) with phi the desired characteristic polynomial and C_ctrb the controllability matrix
Output Deadbeat (Finite Settling) Design: choose the closed-loop transfer function M(z) = z**(-d)*(polynomial in z**(-1)) with d >= delay of G; controller D(z) = M(z)/(G(z)*(1 - M(z))); unstable poles and zeros of G must be kept in M (not cancelled)
Controllability Matrix: C = [B, A*B, ..., A**(n-1)*B] has rank n iff the pair (A, B) is controllable (every state reachable in n steps)
Observability Matrix: O = [C; C*A; ...; C*A**(n-1)] has rank n iff (A, C) is observable (state recoverable from n outputs)
PBH Test: (A, B) controllable iff rank [lambda*I - A, B] = n for every eigenvalue lambda of A; (A, C) observable iff rank [lambda*I - A; C] = n
Gramians (Discrete): W_c = sum_(k>=0) A**k*B*B^T*(A^T)**k solves A*W_c*A^T - W_c = -B*B^T; W_o = sum_(k>=0) (A^T)**k*C^T*C*A**k solves A^T*W_o*A - W_o = -C^T*C (stable A)
Minimal Realization: (A, B, C, D) is minimal iff controllable and observable iff C*(z*I - A)**(-1)*B has no pole-zero cancellation in the representation; the McMillan degree equals the dimension n
Kalman Decomposition: any realization splits into controllable-observable, controllable-unobservable, uncontrollable-observable and uncontrollable-unobservable parts; the transfer function only sees the first
Discrete LQR (Algebraic Riccati): u = -K*x with K = (R + B^T*P*B)**(-1)*B^T*P*A and P = A^T*P*A - A^T*P*B*(R + B^T*P*B)**(-1)*B^T*P*A + Q (DARE)
Discrete Kalman Filter: predict x^- = A*x + B*u, P^- = A*P*A^T + Q_w; update K = P^-*C^T*(C*P^-*C^T + R_v)**(-1), x = x^- + K*(y - C*x^-), P = (I - K*C)*P^-; steady-state P^- solves the dual DARE
Innovations Representation: the steady-state Kalman filter in predicted-state form whitens y: y[n] = H_i(z)*e[n] with H_i(z) = I + C*(z*I - A)**(-1)*A*K (K the steady-state filter gain), so S_yy(z) = H_i(z)*S_e*H_i(1/z)^T (minimum-phase factorization)
Root Locus (Discrete) Rules: the locus of 1 + K*G(z) = 0 follows the same angle and magnitude rules as in the s-plane (n - m asymptotes with centroid (sum p - sum z)/(n - m), angles (2*k + 1)*pi/(n - m), real-axis segments left of an odd number of real poles/zeros, breakaway where dK/dz = 0) but the stability boundary is the unit circle
Critical Gain via Jury: the maximum stable gain K_max is the smallest K > 0 at which 1 + K*G(z) acquires a root on \|z\| = 1 (at z = 1, z = -1 or a complex pair) and equals the first violated Jury inequality
Nyquist Criterion (Discrete): N encirclements of -1 by G(e**(i*w)) (w from 0 to 2*pi) satisfy Z = N + P where P counts open-loop poles with \|z\| > 1 and Z closed-loop poles outside the unit circle
Discrete Bode Plots by w-Transform: z = (1 + w*T/2)/(1 - w*T/2), w = i*v, v = (2/T)*tan(w_d*T/2); standard analog Bode design in the w-plane followed by mapping back
Sampling-Period Rules: a common choice is T between 0.1/w_b and 0.5/w_b for a dominant closed-loop bandwidth w_b (roughly 10 to 20 samples per rise time); anti-aliasing filtering must attenuate content above pi/T
Zero-Order-Hold Phase Lag: the ZOH contributes approximately a delay of T/2 (frequency response e**(-i*w*T/2)*sinc(w*T/2)), reducing phase margin by w_c*T/2 radians at crossover
Smith Predictor (Discrete): C_s(z) = C(z)/(1 + C(z)*G_0(z)*(1 - z**(-d))) for plant G_0(z)*z**(-d); removes the delay from the characteristic equation for a perfect plant model
Internal Model Control (Discrete): Q(z) approximates the plant inverse with a low-pass filter; C(z) = Q(z)/(1 - Q(z)*G_m(z)); right-half-plane (outside-unit-circle) zeros and delays must be factored out before inversion
Dahlin's Controller: closed loop (1 - e**(-T/tau))*z**(-d - 1)/(1 - e**(-T/tau)*z**(-1)) for a first-order specification; ringing poles of D(z) appear when G has zeros near z = -1
Ripple-Free Deadbeat Condition: intersample ripple vanishes iff the control signal u[n] settles to a constant in finite time, which requires the closed-loop numerator to contain the plant zeros (and an integrator in C or G for a nonzero steady-state input)
Digital PLL Linear Model: loop filter F(z) = K_p + K_i/(1 - z**(-1)) and numerically controlled oscillator N(z) = z**(-1)/(1 - z**(-1)) with phase-detector gain K_d give open loop L(z) = K_d*F(z)*N(z) and closed-loop phase transfer H(z) = L(z)/(1 + L(z)) (type-2 loop, zero steady-state frequency error)
Time-Varying and Periodic Systems: for N-periodic A[n], the lifted (monodromy) matrix Phi = A[N - 1]*...*A[0] determines stability (spectral radius < 1)
Linear Switched Systems: a family of stable A_i need not be stable under arbitrary switching; a common quadratic Lyapunov function P (A_i^T*P*A_i - P < 0 for all i) guarantees stability

Algorithms Built on the Z-Transform: Goertzel, Chirp Z-Transform, DFT, Spectral Estimation:

DFT From the Z-Transform: X[k] = X(e**(i*2*pi*k/N)) (N samples on the unit circle); the FFT factors z**N - 1 = (z**(N/2) - 1)*(z**(N/2) + 1) recursively (decimation in time and frequency)
Goertzel Algorithm: s[n] = x[n] + 2*cos(2*pi*k/N)*s[n - 1] - s[n - 2] for n = 0..N - 1, then one more step with x[N] = 0, X[k] = s[N] - e**(-i*2*pi*k/N)*s[N - 1]; the resonator 1/(1 - 2*cos(2*pi*k/N)*z**(-1) + z**(-2)) needs 1 real multiply per sample
Goertzel Transfer Function: H_k(z) = (1 - e**(-i*2*pi*k/N)*z**(-1))/(1 - 2*cos(2*pi*k/N)*z**(-1) + z**(-2)) = 1/(1 - e**(i*2*pi*k/N)*z**(-1)); the output at time N equals X[k]
Generalized Goertzel (Non-Integer Frequency): the same recursion with cos(w) in place of cos(2*pi*k/N) evaluates X(e**(i*w)) at one arbitrary w
Chirp Z-Transform (CZT): X_k = sum_(n=0..N-1) x[n]*A**(-n)*W**(n*k), k = 0..M-1, evaluates X(z) on the spiral z_k = A*W**(-k); A = A_0*e**(i*theta_0), W = W_0*e**(-i*phi_0)
Bluestein Identity: n*k = (n**2 + k**2 - (k - n)**2)/2 -> X_k = W**(k**2/2)*sum_n [x[n]*A**(-n)*W**(n**2/2)]*W**(-(k - n)**2/2): one convolution with a chirp, computed by FFT of length >= N + M - 1 (O((N + M)*log(N + M)))
CZT Uses: zoom FFT (narrow-band analysis), evaluation of X(z) off the unit circle (pole/root finding), arbitrary-length DFT (prime N) through Bluestein, Fractional Fourier transform with A = 1, W = e**(-i*2*pi*alpha/N)
Sliding DFT: S_k[n] = sum_(m=0..N-1) x[n - m]*e**(i*2*pi*k*m/N) obeys S_k[n] = e**(i*2*pi*k/N)*S_k[n - 1] + x[n] - x[n - N] (comb 1 - z**(-N) followed by the resonator 1/(1 - e**(i*2*pi*k/N)*z**(-1)))
Zero-Padding Interpretation: padding x[n] with zeros to length L > N samples the same X(e**(i*w)) at L points (interpolation of the DTFT, not new information)
Frequency Resolution and Windowing: the DTFT of the windowed finite record is X(e**(i*w)) convolved with W(e**(i*w)); mainlobe width sets resolution (about 4*pi/N for rectangular, wider for tapered windows)
Periodogram: P(w) = (1/N)*\|sum_(n=0..N-1) x[n]*e**(-i*w*n)\|**2 = sum_(k=-(N-1)..N-1) r^[k]*e**(-i*w*k) with biased autocorrelation estimate r^[k]; asymptotically unbiased, not consistent (variance ~ S(w)**2)
Welch / Bartlett Averaging: average K windowed periodograms of (overlapping) segments: variance reduced by about 1/K at the cost of frequency resolution
Blackman-Tukey Estimator: P_BT(w) = sum_(k=-M..M) w_l[k]*r^[k]*e**(-i*w*k), lag window w_l of length 2*M + 1 (smoothed periodogram)
Yule-Walker Equations: for AR(p) x[n] + sum_(k=1..p) a_k*x[n - k] = e[n]: r[m] + sum_k a_k*r[m - k] = sigma**2*delta[m] (m >= 0); S_xx(z) = sigma**2/(A(z)*A(1/z))
Levinson-Durbin Recursion: k_m = -(r[m] + sum_(j=1..m-1) a_j^(m-1)*r[m - j])/E_(m-1), a_j^(m) = a_j^(m-1) + k_m*a_(m-j)^(m-1), a_m^(m) = k_m, E_m = (1 - k_m**2)*E_(m-1); \|k_m\| < 1 for every positive-definite Toeplitz r (stable AR polynomial)
Maximum-Entropy Spectrum: among all spectra consistent with the autocorrelations r[0..p] the AR(p) spectrum S(w) = E_p/\|A_p(e**(i*w))\|**2 maximizes the entropy rate
Burg's Method: estimates reflection coefficients by minimizing the sum of forward and backward prediction error powers; guaranteed \|k_m\| <= 1 (stable model)
ARMA Spectrum: S_xx(z) = sigma**2*B(z)*B(1/z)/(A(z)*A(1/z)); parameter estimation by the modified Yule-Walker, Durbin or Prony methods
Prony's Method: model x[n] = sum_(k=1..p) c_k*z_k**n; the z_k are roots of the linear-prediction polynomial 1 + sum a_j*z**(-j) fitted so that x[n] + sum a_j*x[n - j] = 0 (n >= p) and the c_k follow from a Vandermonde solve; equivalent to a rational X(z) of degree p
Matrix Pencil / ESPRIT / MUSIC Link: the poles z_k = e**(i*w_k - d_k) of x[n] = sum c_k*z_k**n are eigenvalues of the shift-invariance relation of the Hankel matrix of x; signal subspace dimension p
Wiener Filter (Noncausal): H(z) = S_xd(z)/S_xx(z); causal Wiener-Hopf solution H(z) = (1/S_xx^+(z))*[S_xd(z)/S_xx^-(z)]_+ with the spectral factorization S_xx = S_xx^+*S_xx^-
Complex Cepstrum: x^[n] = (1/(2*pi*i))*oint log X(z)*z**(n - 1) dz (log X(z) analytic on the unit circle); real cepstrum c[n] = (1/(2*pi))*integral log\|X(e**(i*w))\|*e**(i*w*n) dw = (x^[n] + x^[-n])/2
Minimum-Phase Reconstruction from the Magnitude: for minimum-phase x, x^[n] = 2*c[n] for n > 0, x^[0] = c[0], x^[n] = 0 for n < 0 (folding the real cepstrum)
Cepstral Recursion: for causal minimum-phase x with x[0] = 1: x^[n] = x[n] - sum_(k=1..n-1) (k/n)*x^[k]*x[n - k], n >= 1
Homomorphic Deconvolution: convolution x = s * h becomes addition of cepstra x^ = s^ + h^; liftering separates the slowly varying part (vocal tract) from the pitch excitation
Hilbert Transform and Analytic Signal: z_a[n] = x[n] + i*H{x}[n] has one-sided spectrum Z_a(e**(i*w)) = 2*X(e**(i*w)) for 0 < w < pi, 0 for -pi < w < 0 (Z transform on the unit circle; computed by the type III/IV FIR or FFT)

Probability Generating Functions, Random Sequences, Markov Chains, Queues and Renewal Sequences:

PGF Definition: G_X(s) = E[s**X] = sum_(k>=0) p_k*s**k for a nonnegative-integer random variable X; Z_+{p_k}(z) = G_X(1/z), ROC \|z\| > 1 at least (absolute convergence for \|s\| <= 1)
Normalization and Probabilities: G_X(1) = 1 and p_k = G_X^(k)(0)/k!
Mean via Derivative at 1: E[X] = G_X'(1)
Factorial Moments: E[X*(X - 1)*...*(X - k + 1)] = G_X^(k)(1) (k-th derivative at s = 1, finite iff the moment exists)
Variance: Var(X) = G_X''(1) + G_X'(1) - G_X'(1)**2
Cumulant Generating Function: K_X(t) = ln G_X(e**t); the mean, variance, ... are its derivatives at t = 0
Sum of Independent Variables: G_(X+Y)(s) = G_X(s)*G_Y(s); the PMF of X + Y is the convolution p_X * p_Y (Z-transform product)
Sum of n Independent Identical Copies: G(s)**n; Binomial(N, p) is the N-fold product of Bernoulli(p)
Random Sum (Compound Distribution): S = X_1 + ... + X_N with N independent of the iid X_i: G_S(s) = G_N(G_X(s)); E[S] = E[N]*E[X], Var(S) = E[N]*Var(X) + Var(N)*E[X]**2
Poisson Binomial (Heterogeneous Bernoullis): G(s) = prod_(i=1..n) (1 - p_i + p_i*s)
Thinning: retaining each point of X independently with probability p: G_thin(s) = G_X(1 - p + p*s); Poisson(lambda) thins to Poisson(lambda*p)
Tail Sums: sum_(k>=0) P(X > k)*s**k = (1 - G_X(s))/(1 - s) and E[X] = sum_(k>=0) P(X > k)
Moments of Standard Laws From PGFs: Bernoulli(p): mean p, variance p*(1 - p); Binomial(N, p): mean N*p, variance N*p*(1 - p); Poisson(lambda): mean lambda, variance lambda; Geometric (support 0, 1, ...): mean (1 - p)/p, variance (1 - p)/p**2; NegativeBinomial(r, p) (failures): mean r*(1 - p)/p, variance r*(1 - p)/p**2
Poisson Limit of the Binomial: (1 - p + p*s)**N with N*p -> lambda tends to e**(lambda*(s - 1)) (PGF convergence implies convergence in distribution)
Continuity Theorem for PGFs: G_(X_n)(s) -> G(s) for all s in [0, 1] (G a PGF) iff X_n -> X in distribution
Galton-Watson Branching Process: Z_(n+1) = sum_(i=1..Z_n) xi_i with offspring PGF f(s): G_n(s) = f(G_(n-1)(s)) (n-fold composition), E[Z_n] = m**n with m = f'(1); extinction probability is the smallest root of s = f(s) in [0, 1] (equal to 1 iff m <= 1)
Discrete-Time Markov Chain Distributions: pi_(n+1) = pi_n*P; Z_+{pi_n}(z) = pi_0*(I - z**(-1)*P)**(-1) = z*pi_0*(z*I - P)**(-1), ROC \|z\| > 1; Z_+{P**n}(z) = z*(z*I - P)**(-1)
Stationary Distribution via the Pole at z = 1: for an irreducible aperiodic finite chain z = 1 is a simple pole of z*(z*I - P)**(-1) with rank-one residue 1*pi, so P**n -> 1*pi (every row converges to the stationary distribution pi, pi*P = pi)
Two-State Chain: P = [[1 - p, p], [q, 1 - q]] has eigenvalues 1 and 1 - p - q; P**n = (1/(p + q))*[[q, p], [q, p]] + ((1 - p - q)**n/(p + q))*[[p, -p], [-q, q]]; stationary distribution (q, p)/(p + q)
Absorbing Chain: P = [[Q, R], [0, I]] gives fundamental matrix N = (I - Q)**(-1) = sum Q**n (expected visits), absorption probabilities B = N*R, mean absorption time N*1; N is the Z-transform of Q**n at z = 1 (z*(z*I - Q)**(-1) at z = 1 gives (I - Q)**(-1))
Spectral Gap and Mixing: the second-largest eigenvalue modulus \|lambda_2\| < 1 governs the geometric rate of convergence \|\|pi_n - pi\|\| = O(\|lambda_2\|**n)
First-Passage Generating Function: f_ij(s) = sum_n P(first hit j at time n | start i)*s**n; the transition generating function P_ij(s) = sum_n p_ij^(n)*s**n satisfies P_ij(s) = delta_ij + f_ij(s)*P_jj(s)
Renewal Sequence: u_n = P(renewal at time n), u_0 = 1, u_n = sum_(k=1..n) f_k*u_(n-k); U(s) = 1/(1 - F(s)); the state is recurrent iff F(1) = 1 iff U(1) = infinity
Renewal Theorem (Erdos-Feller-Pollard): for an aperiodic recurrent renewal sequence u_n -> 1/mu with mu = F'(1) = sum k*f_k (u_n -> 0 if mu = infinity)
Simple Random Walk (up probability p, down q = 1 - p): return-to-origin probabilities u_(2n) = C(2n, n)*(p*q)**n, U(s) = 1/sqrt(1 - 4*p*q*s**2); first return F(s) = 1 - sqrt(1 - 4*p*q*s**2); recurrent iff p = q = 1/2 (F(1) = 1 - \|p - q\|)
First Passage to +1 (Simple Random Walk): F_1(s) = (1 - sqrt(1 - 4*p*q*s**2))/(2*q*s), satisfying F_1 = p*s + q*s*F_1**2; hitting probability min(1, p/q)
M/M/1 Stationary Number In System: PGF Pi(z) = (1 - rho)/(1 - rho*z), rho = lambda/mu < 1: geometric distribution P(N = n) = (1 - rho)*rho**n, mean rho/(1 - rho), variance rho/(1 - rho)**2
M/G/1 Pollaczek-Khinchine Transform: PGF of the number in system at departures Pi(z) = (1 - rho)*(1 - z)*A(z)/(A(z) - z) with A(z) = B~(lambda*(1 - z)) the PGF of arrivals during one service (B~ the service-time Laplace transform), rho = A'(1) < 1
M/G/1 Mean Queue Length: E[N] = rho + (lambda**2*E[S**2])/(2*(1 - rho)) (Pollaczek-Khinchine mean formula; S service time)
Birth-Death Chain Stationary Law: pi_n = pi_0*prod_(k=1..n) (lambda_(k-1)/mu_k) (detailed balance); normalizing sum gives the generating function of the stationary distribution (zeta-type partition function)
Lindley Recursion: W_(n+1) = max(0, W_n + X_n); the stationary waiting time is W = max_(n>=0) S_n (maximum of the random walk S_n = X_0 + ... + X_(n-1)), whose transform is given by Spitzer's identity
Poisson Process Counting Sequence: P(N_t = k) = e**(-lambda*t)*(lambda*t)**k/k!, PGF e**(lambda*t*(s - 1)); inter-arrival times exponential; after sampling at step T the increments are iid Poisson(lambda*T)
Compound Poisson PGF: S_t = sum_(i=1..N_t) X_i: G_S(s) = exp(lambda*t*(G_X(s) - 1)) (Panjer recursion for p_k: k*g_k = lambda*t*sum_(j=1..k) j*f_j*g_(k-j))
Panjer Recursion: if the claim-count PMF satisfies q_k = (a + b/k)*q_(k-1) (Poisson a = 0, b = lambda; Binomial; NegBinomial) then the compound PMF obeys g_k = (1/(1 - a*f_0))*sum_(j=1..k) (a + b*j/k)*f_j*g_(k-j)
Autocorrelation of an i.i.d. Sequence: R[k] = sigma**2*delta[k] + mu**2 (all k): the covariance part has the flat PSD sigma**2 (white), the mean part contributes 2*pi*mu**2*delta(w) on the unit circle
Power Spectral Density (Wiener-Khinchin, Discrete): S_xx(e**(i*w)) = sum_k R_xx[k]*e**(-i*w*k) = Z{R_xx}\|_(z = e**(i*w)); R_xx[k] = (1/(2*pi))*integral S_xx(e**(i*w))*e**(i*w*k) dw; variance R_xx[0] = (1/(2*pi))*integral S_xx dw
Filtering a Wide-Sense-Stationary Sequence: S_yy(z) = H(z)*H*(1/z*)*S_xx(z); cross-spectrum S_yx(z) = H(z)*S_xx(z); output variance = (sigma**2/(2*pi))*integral \|H\|**2 dw for white input
Poisson Counting Autocovariance: Cov(N_n, N_m) = lambda*T*min(n, m) (independent increments, variance grows linearly so no stationary spectrum)
Bernoulli Process: X_n iid Bernoulli(p): partial sums Binomial(n, p); PGF of S_n = (1 - p + p*s)**n; generating function of success times is geometric
Random Telegraph Signal (Sampled): switching rate lambda, R(k*T) = e**(-2*lambda*\|k\|*T) -> geometric autocorrelation rho**\|k\|, rho = e**(-2*lambda*T), S(z) = (1 - rho**2)/((1 - rho*z**(-1))*(1 - rho*z))
Ornstein-Uhlenbeck / AR(1) Exact Discretization: dx = -theta*x dt + sigma dW sampled at T is AR(1) with coefficient e**(-theta*T) and innovation variance sigma**2*(1 - e**(-2*theta*T))/(2*theta)
Spectral Factorization of an Autocorrelation Z-Transform: any rational S(z) = S(1/z) >= 0 on \|z\| = 1 factors as S(z) = sigma**2*H(z)*H(1/z) with H minimum-phase monic (Wold decomposition; innovations filter)

Combinatorial Generating Functions and Linear Recurrences (Z-Transform Dictionary w = 1/z):

OGF Sum and Scaling: [w**n] (A + c*B) = a_n + c*b_n; shifting [w**n] w**k*A(w) = a_(n-k)
OGF Product: [w**n] A(w)*B(w) = sum_(k=0..n) a_k*b_(n-k) (convolution; the Z-transform convolution theorem)
OGF Reciprocal: if a_0 != 0, 1/A(w) = sum c_n*w**n with c_0 = 1/a_0, c_n = -(1/a_0)*sum_(k=1..n) a_k*c_(n-k)
OGF Power: [w**n] A(w)**m by J.C.P. Miller recursion: c_0 = a_0**m, c_n = (1/(n*a_0))*sum_(k=1..n) (m*k - n + k)*a_k*c_(n-k) (for A = sum a_n*w**n, a_0 != 0, C = A**m)
OGF Derivative and Integral: w*A'(w) <-> n*a_n; integral(0..w) A(t) dt <-> a_(n-1)/n; (A(w) - a_0)/w <-> a_(n+1)
OGF Composition: A(B(w)) with B(0) = 0 composes sequences; exp(B(w)) = sum_n (w**n/n!)*Y_n(1!*b_1, 2!*b_2, ..., n!*b_n) with Y_n the complete Bell polynomials
Exponential Generating Function Product: if A(t) = sum a_n*t**n/n!, B(t) = sum b_n*t**n/n!, then A*B = sum (sum_k C(n,k)*a_k*b_(n-k))*t**n/n! (binomial convolution)
Multisection (Downsampling): sum_n a_(M*n + r)*w**(M*n + r) = (1/M)*sum_(j=0..M-1) W_M**(-j*r)*A(W_M**j*w), W_M = e**(2*pi*i/M)
Hadamard Product: sum a_n*b_n*w**n = (1/(2*pi*i))*oint A(v)*B(w/v)*dv/v (the complex-convolution property of the Z-transform)
Rational OGF and Linear Recurrence: A(w) = P(w)/Q(w) with Q(0) = 1, deg Q = d, deg P < d <-> a_n = -sum_(k=1..d) q_k*a_(n-k) for n >= deg P + 1 (constant-coefficient linear recurrence of order d)
Kronecker's Theorem: a sequence satisfies a linear recurrence with constant coefficients iff its OGF is rational iff the Hankel matrices (a_(i+j))_(i,j>=0) have finite rank (equal to the minimal recurrence order)
Berlekamp-Massey: finds the shortest linear recurrence generating a finite prefix a_0..a_(2*d - 1) in O(d**2) operations (equivalently the minimal rational Z-transform / Pade approximant)
Cayley-Hamilton and Companion Matrix: a_n = e_1^T*C**n*a_init where C is the companion matrix of the characteristic polynomial; C**n is the inverse Z-transform of z*(z*I - C)**(-1)
Closed-Form Solution of a Linear Recurrence (All Root Cases): characteristic roots r_j with multiplicities m_j give a_n = sum_j p_j(n)*r_j**n with deg p_j = m_j - 1 (distinct real: constants; repeated: polynomial in n; complex pair r*e**(+-i*theta): r**n*(alpha*cos(n*theta) + beta*sin(n*theta)); root 0: finite transient)
Inhomogeneous Recurrence With Polynomial or Exponential Forcing: a_n - r*a_(n-1) = f(n): particular solution has the same form as f (polynomial of degree deg f if r != 1, degree deg f + 1 if r = 1; c**n gives K*c**n if c != r and K*n*c**n if c = r)
Binet-Type Formula (Order 2, Distinct Roots): a_n = (a_1 - r_2*a_0)/(r_1 - r_2)*r_1**n + (r_1*a_0 - a_1)/(r_1 - r_2)*r_2**n for a_n = (r_1 + r_2)*a_(n-1) - r_1*r_2*a_(n-2)
Order 2, Double Root: a_n = (a_0 + n*(a_1/r - a_0))*r**n for a_n = 2*r*a_(n-1) - r**2*a_(n-2), r != 0
Cyclic Recurrences and Roots of Unity: a_n = a_(n-N) has OGF P(w)/(1 - w**N) and period N (see the periodic-sequence pairs)
Catalan Numbers via Lagrange Inversion: A = C - 1 satisfies A = w*(1 + A)**2, so [w**n] A = (1/n)*[u**(n-1)] (1 + u)**(2*n) = C(2*n, n - 1)/n = C_n = C(2*n, n)/(n + 1)
Lagrange Inversion Theorem: if T(w) = w*phi(T(w)) with phi(0) != 0 then [w**n] H(T(w)) = (1/n)*[u**(n-1)] H'(u)*phi(u)**n for n >= 1
Cayley Tree Function: T(w) = w*e**T(w) = sum_(n>=1) n**(n-1)*w**n/n! (rooted labeled trees), radius of convergence 1/e
Catalan OGF: C(w) = (1 - sqrt(1 - 4*w))/(2*w) satisfies C = 1 + w*C**2; the Z-transform of C_n is C(1/z) = (z/2)*(1 - sqrt(1 - 4/z)), \|z\| > 4; S-fraction C(w) = 1/(1 - w/(1 - w/(1 - ...)))
Motzkin OGF: M(w) = (1 - w - sqrt(1 - 2*w - 3*w**2))/(2*w**2), M = 1 + w*M + w**2*M**2; M_n = sum_k C(n, 2*k)*C_k
Large Schroeder OGF: S(w) = (1 - w - sqrt(1 - 6*w + w**2))/(2*w), S = 1 + w*S + w*S**2; S_n = 1, 2, 6, 22, 90, 394, ...; small Schroeder s_n = S_n/2 (n >= 1) = 1, 3, 11, 45, 197, ...
Narayana Numbers: N(n, k) = (1/n)*C(n, k)*C(n, k - 1), sum_(k=1..n) N(n, k) = C_n; bivariate OGF sum_(n>=1) sum_k N(n,k)*t**k*w**n satisfies G = w*(1 + G)*(t + G)
Delannoy Numbers: sum_(m,n>=0) D(m, n)*x**m*y**n = 1/(1 - x - y - x*y); central D(n, n) has OGF 1/sqrt(1 - 6*w + w**2)
Binomial Coefficient OGFs: sum_(n>=k) C(n, k)*w**n = w**k/(1 - w)**(k + 1); sum_k C(n, k)*y**k = (1 + y)**n; sum_(m,n) C(m + n, m)*x**m*y**n = 1/(1 - x - y)
Central Binomial and Related: sum C(2*n, n)*w**n = 1/sqrt(1 - 4*w); sum C(2*n, n)*w**n/(n + 1) = (1 - sqrt(1 - 4*w))/(2*w); sum C(2*n + 1, n)*w**n = (1/(2*w))*(1/sqrt(1 - 4*w) - 1)
Partition Numbers: sum p(n)*w**n = prod_(k>=1) 1/(1 - w**k); distinct parts prod (1 + w**k); parts at most m: prod_(k=1..m) 1/(1 - w**k); Euler's pentagonal theorem prod (1 - w**k) = sum_(k=-inf..inf) (-1)**k*w**(k*(3*k - 1)/2)
Compositions of n: sum 2**(n - 1)*w**n = w/(1 - 2*w) (all compositions); compositions into k parts: (w/(1 - w))**k, coefficient C(n - 1, k - 1)
Binary Strings Avoiding Two Consecutive Ones: (1 + w)/(1 - w - w**2), counts F_(n+2) (Fibonacci)
Bell Numbers and Stirling Numbers (Exponential Generating Functions): sum B_n*t**n/n! = e**(e**t - 1); sum S(n, k)*t**n/n! = (e**t - 1)**k/k!; sum c(n, k)*t**n/n! = (-ln(1 - t))**k/k! (unsigned Stirling numbers of the first kind)
Derangements and Involutions (EGF): sum D_n*t**n/n! = e**(-t)/(1 - t); involutions e**(t + t**2/2)
Eulerian Numbers: A(n, m) (permutations of n elements with m descents): sum_(n>=0) sum_m A(n, m)*t**m*w**n/n! = (t - 1)/(t - e**((t - 1)*w)); they supply the numerators in the Z-transform of n**k*u[n] (see the Eulerian form)
Binomial Transform of a Sequence: b_n = sum_(k=0..n) C(n, k)*a_k <-> B(w) = (1/(1 - w))*A(w/(1 - w)); the inverse is a_n = sum_k (-1)**(n - k)*C(n, k)*b_k <-> A(w) = (1/(1 + w))*B(w/(1 + w))
J-Fraction (Jacobi Continued Fraction): A(w) = a_0/(1 - b_0*w - lambda_1*w**2/(1 - b_1*w - lambda_2*w**2/(1 - ...))) with orthogonal-polynomial recurrence coefficients; Motzkin: M(w) = 1/(1 - w - w**2/(1 - w - w**2/(1 - ...))), i.e. M = 1/(1 - w - w**2*M)

Multidimensional Z-Transform:

Two-Dimensional Z-Transform Definition: X(z_1, z_2) = sum_(n_1=-inf..inf) sum_(n_2=-inf..inf) x[n_1, n_2]*z_1**(-n_1)*z_2**(-n_2); N-dimensional: X(z_1..z_N) = sum x[n_1..n_N]*prod_k z_k**(-n_k)
2-D ROC: a set of pairs (z_1, z_2) described by (\|z_1\|, \|z_2\|); in log coordinates (ln\|z_1\|, ln\|z_2\|) the ROC is a convex region (Reinhardt domain, logarithmically convex)
Separable Sequences: x[n_1, n_2] = x_1[n_1]*x_2[n_2] <-> X(z_1, z_2) = X_1(z_1)*X_2(z_2), ROC = ROC_1 x ROC_2 (product of annuli)
Quarter-Plane (First-Quadrant) Support: x[n_1, n_2] = 0 unless n_1 >= 0, n_2 >= 0 -> ROC is (\|z_1\|, \|z_2\|) in an upper-right orthant region (exterior in both variables)
2-D Shift Property: x[n_1 - k_1, n_2 - k_2] <-> z_1**(-k_1)*z_2**(-k_2)*X(z_1, z_2)
2-D Convolution Theorem: (x ** y)[n_1, n_2] <-> X(z_1, z_2)*Y(z_1, z_2)
2-D Scaling and Modulation: a**n_1*b**n_2*x[n_1, n_2] <-> X(z_1/a, z_2/b); (-1)**(n_1 + n_2)*x <-> X(-z_1, -z_2)
2-D Differentiation: n_1*x[n_1, n_2] <-> -z_1*dX/dz_1; n_2*x <-> -z_2*dX/dz_2
2-D Time Reversal and Transposition: x[-n_1, -n_2] <-> X(1/z_1, 1/z_2); x[n_2, n_1] <-> X(z_2, z_1)
2-D Impulse and Step: delta[n_1 - a, n_2 - b] <-> z_1**(-a)*z_2**(-b) (all z_1, z_2 != 0 if a, b >= 0); u[n_1]*u[n_2] <-> 1/((1 - z_1**(-1))*(1 - z_2**(-1))), \|z_1\| > 1, \|z_2\| > 1
2-D Exponential: a**n_1*b**n_2*u[n_1]*u[n_2] <-> 1/((1 - a*z_1**(-1))*(1 - b*z_2**(-1))), \|z_1\| > \|a\|, \|z_2\| > \|b\|
Non-Separable Binomial Sequence: x[n_1, n_2] = C(n_1 + n_2, n_1)*p**n_1*q**n_2 (n_1, n_2 >= 0) <-> 1/(1 - p*z_1**(-1) - q*z_2**(-1)), ROC \|p/z_1\| + \|q/z_2\| < 1
Finite Support 2-D Sequences: polynomial in z_1**(-1), z_2**(-1) (and z_1, z_2 if non-causal); ROC z_1, z_2 != 0 (and != inf as applicable)
2-D DTFT and 2-D DFT: X(e**(i*w_1), e**(i*w_2)) is the Z-transform on the torus \|z_1\| = \|z_2\| = 1; X[k_1, k_2] = X(e**(i*2*pi*k_1/N_1), e**(i*2*pi*k_2/N_2)) for x supported on 0..N_1 - 1, 0..N_2 - 1
Row-Column Separability of the DFT: the 2-D DFT is a 1-D DFT along each row followed by a 1-D DFT along each column (cost N**2*log N for an N x N image)
2-D Rational Transfer Function: H(z_1, z_2) = B(z_1, z_2)/A(z_1, z_2) with B, A polynomials in z_1**(-1), z_2**(-1); recursive computation is along a quarter-plane or nonsymmetric half-plane support
2-D Stability (Shanks-Treitel-Justice): a first-quadrant recursive filter H = 1/A(z_1, z_2), A = sum_(n_1,n_2>=0) a[n_1,n_2]*z_1**(-n_1)*z_2**(-n_2) with a[0, 0] = 1, is BIBO stable iff A(z_1, z_2) != 0 for all \|z_1\| >= 1, \|z_2\| >= 1 (no zeros in the closed exterior polydisc)
Huang's Reduction: the 2-D stability test reduces to (i) A(z_1, z_2) != 0 on \|z_1\| = 1, \|z_2\| >= 1 (equivalently 1-D conditions for each z_1 on the unit circle) and (ii) A(z_1, z_2) != 0 for \|z_1\| >= 1, z_2 = inf (the 1-D polynomial in z_1 formed from the n_2 = 0 coefficients has all roots inside the unit circle)
Failure of the Fundamental Theorem of Algebra in 2-D: a generic bivariate polynomial does not factor into lower-degree factors; zeros form continuous surfaces; stability of a cascade is not decided by factor-by-factor tests
McClellan Transformation: a 1-D zero-phase filter A(w) = sum_k a_k*cos(k*w) becomes a 2-D zero-phase filter by cos(w) -> F(w_1, w_2) = (-1 + cos(w_1) + cos(w_2) + cos(w_1)*cos(w_2))/2 (circularly nearly symmetric), A(F(w_1, w_2)) = sum_k a_k*T_k(F(w_1, w_2)), T_k Chebyshev polynomials
5-Point Laplacian in the 2-D Z-Domain: kernel with z_1, z_1**(-1), z_2, z_2**(-1) at the four neighbors and -4 at center: H(z_1, z_2) = z_1 + z_1**(-1) + z_2 + z_2**(-1) - 4, frequency response 2*cos(w_1) + 2*cos(w_2) - 4
Separable Image Kernels: Sobel (x-direction) = [1, 2, 1]^T*[1, 0, -1] <-> (1 + 2*z_2**(-1) + z_2**(-2))*(1 - z_1**(-2)); box filter of size M x M <-> ((1 - z_1**(-M))/(1 - z_1**(-1)))*((1 - z_2**(-M))/(1 - z_2**(-1)))/M**2
N-D Convolution as Polynomial Product: multivariate polynomial multiplication; evaluated at product-grid roots of unity it is the N-D FFT convolution (Kronecker substitution reduces N-D to 1-D)
N-D Multivariate Generating Function Identity: sum_(m_1..m_N >= 0) multinomial(m_1 + ... + m_N; m_1, ..., m_N)*prod x_k**m_k = 1/(1 - x_1 - ... - x_N)
Fornasini-Marchesini and Roesser State-Space Models: Roesser: [x^h[i + 1, j]; x^v[i, j + 1]] = [[A_1, A_2], [A_3, A_4]]*[x^h; x^v] + [B_1; B_2]*u; transfer function H(z_1, z_2) = C*(diag(z_1*I, z_2*I) - A)**(-1)*B + D; stability iff det(diag(z_1*I, z_2*I) - A) != 0 on \|z_1\| >= 1, \|z_2\| >= 1
Quadrant Filter vs Nonsymmetric Half-Plane Support: a first-quadrant filter H(z_1, z_2) = B/A with A having support in the first quadrant is causal in the raster-scan order; half-plane filters (support n_2 > 0 or n_2 = 0, n_1 >= 0) offer extra flexibility in spectral factorization of 2-D spectra
2-D Spectral Factorization: a 2-D nonnegative spectrum S(w_1, w_2) = \|H(e**(i*w_1), e**(i*w_2))\|**2 admits a half-plane factorization (via the 1-D cepstrum along n_1 per n_2) but generally not a finite-order rational one

Machine-Learning and Optimization Links (Sequences, Recurrences and Z-Transform Poles):

Exponential Moving Average (EMA): y[n] = (1 - alpha)*y[n - 1] + alpha*x[n] = beta*y[n - 1] + (1 - beta)*x[n] (beta = 1 - alpha) -> H(z) = (1 - beta)/(1 - beta*z**(-1)), pole at beta, impulse response (1 - beta)*beta**n*u[n], DC gain 1
EMA Time Constant and Window: tau = -1/ln(beta) ~ 1/(1 - beta) samples; effective averaging window 1/(1 - beta); weight of the sample k steps back is (1 - beta)*beta**k
EMA Frequency Response: \|H(e**(i*w))\|**2 = (1 - beta)**2/(1 - 2*beta*cos(w) + beta**2), a first-order low-pass with 3 dB cutoff cos(w_c) = (4*beta - 1 - beta**2)/(2*beta), w_c ~ 1 - beta for beta near 1
EMA Bias Correction: starting from y[-1] = 0 gives E[y[n]] = (1 - beta**(n + 1))*mu for a constant-mean input; dividing by 1 - beta**(n + 1) removes the initialization bias (used in Adam, written with step t = n + 1)
EMA Noise Variance: for iid input with variance sigma**2, Var(y) = sigma**2*(1 - beta)/(1 + beta) (the power gain sum h[n]**2 = (1 - beta)**2/(1 - beta**2))
Heavy-Ball (Polyak) Momentum: v[n] = beta*v[n - 1] + g[n], theta[n + 1] = theta[n] - eta*v[n] -> V(z)/G(z) = 1/(1 - beta*z**(-1)), pole beta, DC gain 1/(1 - beta) (effective learning rate eta/(1 - beta))
Momentum on Quadratics (Characteristic Roots): for g = lambda*theta the heavy-ball iteration has characteristic polynomial z**2 - (1 + beta - eta*lambda)*z + beta; stable iff \|beta\| < 1 and 0 < eta*lambda < 2*(1 + beta); complex roots of modulus sqrt(beta) when (1 + beta - eta*lambda)**2 < 4*beta
Optimal Heavy-Ball Parameters (Quadratics, Polyak): eta = 4/(sqrt(L) + sqrt(mu))**2, beta = ((sqrt(L) - sqrt(mu))/(sqrt(L) + sqrt(mu)))**2 with spectrum in [mu, L]; asymptotic rate (sqrt(kappa) - 1)/(sqrt(kappa) + 1) per step, kappa = L/mu
Nesterov Momentum (PyTorch Form): v[n] = beta*v[n - 1] + g[n], d[n] = g[n] + beta*v[n] -> D(z)/G(z) = (1 + beta - beta*z**(-1))/(1 - beta*z**(-1)) (a zero at beta/(1 + beta) added to the momentum pole)
Momentum Noise Gain: for iid gradient noise of variance sigma**2 the velocity v has variance sigma**2/(1 - beta**2); with the (1 - beta) normalization of the filter the variance is sigma**2*(1 - beta)/(1 + beta)
Adam First Moment: m[n] = beta_1*m[n - 1] + (1 - beta_1)*g[n]: low-pass with pole beta_1 (default 0.9, window about 10 steps); bias-corrected m^[n] = m[n]/(1 - beta_1**n)
Adam Second Moment: v[n] = beta_2*v[n - 1] + (1 - beta_2)*g[n]**2: low-pass on the squared gradient with pole beta_2 (default 0.999, window about 1000 steps); bias-corrected v^[n] = v[n]/(1 - beta_2**n)
Adam Update: theta[n] = theta[n - 1] - eta*m^[n]/(sqrt(v^[n]) + eps); a ratio of two EMA filters of g and g**2 (adaptive normalization by the running RMS)
RMSProp: v[n] = rho*v[n - 1] + (1 - rho)*g[n]**2, update eta*g/(sqrt(v) + eps): the same single-pole filter as Adam's second moment with pole rho
Adagrad Accumulator: G[n] = G[n - 1] + g[n]**2, H(z) = 1/(1 - z**(-1)) (integrator, pole at z = 1 = no forgetting); effective step eta/sqrt(G[n])
Weight EMA / Polyak-Ruppert Averaging: theta_ema[n] = beta*theta_ema[n - 1] + (1 - beta)*theta[n] is the EMA low-pass of the weight trajectory (decay beta ~ 0.999 to 0.9999); uniform averaging is the boxcar filter (1/N)*sum z**(-k)
Lookahead / Slow-Weights: every k steps phi <- phi + alpha*(theta_k - phi): an EMA of the fast weights sampled at period k with effective pole (1 - alpha)
Gradient Clipping and Momentum: clipping is nonlinear; the linear-filter view applies to the unclipped regime
Learning-Rate Schedule - Constant: eta[n] = eta_0*u[n] -> eta_0*z/(z - 1), \|z\| > 1
Learning-Rate Schedule - Linear Warmup Then Constant: eta[n] = eta_max*min(n/N_w, 1) = (eta_max/N_w)*(n*u[n] - (n - N_w)*u[n - N_w]) -> (eta_max/N_w)*z**(-1)*(1 - z**(-N_w))/(1 - z**(-1))**2, \|z\| > 1
Learning-Rate Schedule - Exponential Decay: eta[n] = eta_0*gamma**n*u[n] -> eta_0/(1 - gamma*z**(-1)), \|z\| > \|gamma\|
Learning-Rate Schedule - Step Decay: eta[n] = eta_0*gamma**floor(n/S)*u[n] -> eta_0*(1 - z**(-S))/((1 - z**(-1))*(1 - gamma*z**(-S))), \|z\| > 1 for \|gamma\| < 1
Learning-Rate Schedule - Linear Decay to Zero: eta[n] = eta_0*(1 - n/T) for 0 <= n <= T and 0 afterwards = eta_0*(u[n] - (n*u[n] - (n - T)*u[n - T])/T) -> eta_0*(1/(1 - z**(-1)) - z**(-1)*(1 - z**(-T))/(T*(1 - z**(-1))**2)), \|z\| > 1 (finite duration, polynomial in z**(-1))
Learning-Rate Schedule - Cosine Decay: eta[n] = eta_min + (eta_max - eta_min)*(1 + cos(pi*n/T))/2 for 0 <= n <= T: finite duration, X(z) = sum_(n=0..T) eta[n]*z**(-n), a polynomial in z**(-1) of degree T (the cosine part by two geometric series with ratios e**(+-i*pi/T)*z**(-1))
Learning-Rate Schedule - Inverse Square Root (Transformer / Noam): eta[n] = eta_0/sqrt(n + 1) -> eta_0*z*Li_(1/2)(1/z) (polylogarithm), \|z\| > 1; Noam: eta[n] = d**(-1/2)*min(n**(-1/2), n*N_w**(-3/2))
Learning-Rate Schedule - Polynomial Decay: eta[n] = eta_0*(1 - n/T)**p, 0 <= n <= T: finite-duration polynomial-in-n sequence, transform sum eta[n]*z**(-n) (a polynomial in z**(-1))
Learning-Rate Schedule - Cyclical (Triangular) and Sawtooth: periodic with period P: Z = X_1(z)/(1 - z**(-P)) with X_1 the transform of one period
Learning-Rate Schedule - Cosine With Warm Restarts: sum of shifted raised-cosine pieces; transform = X_1(z)/(1 - z**(-T)) for equal-length cycles
Recurrence-to-Convolution Duality: y[n] = a*y[n - 1] + b*x[n] <=> y = h * x with kernel h[n] = b*a**n*u[n]; the recurrent form costs O(L) sequentially (or O(L) work, O(log L) depth by parallel scan), the convolutional form O(L*log L) by FFT
Parallel Scan for Linear Recurrences: h[n] = A_n*h[n - 1] + b_n composes by the associative operator (A_2, b_2) o (A_1, b_1) = (A_2*A_1, A_2*b_1 + b_2), enabling O(log L) depth
Linear State-Space Layer (Continuous to Discrete): x'(t) = A*x + B*u, y = C*x -> ZOH discretization x[n] = A_d*x[n - 1] + B_d*u[n], A_d = e**(A*Delta), B_d = A**(-1)*(A_d - I)*B (A invertible), y[n] = C*x[n]
Bilinear Discretization (S4): A_d = (I - Delta*A/2)**(-1)*(I + Delta*A/2), B_d = (I - Delta*A/2)**(-1)*Delta*B (the S4 convention) with the same C
SSM Convolution Kernel: K[n] = C*A_d**n*B_d (n = 0..L - 1), y = K * u; transfer function H(z) = C*(z*I - A_d)**(-1)*B_d + D with poles = eigenvalues of A_d = e**(Delta*lambda_i(A)) (inside the unit circle iff Re(lambda_i) < 0)
SSM Truncated Generating Function (S4): K^(z) = sum_(l=0..L-1) K[l]*z**l = C*(I - (A_d*z)**L)*(I - A_d*z)**(-1)*B_d; evaluated at the L-th roots of unity it equals the DFT of the kernel and is computed through a Cauchy kernel (S4) instead of explicit matrix powers
Diagonal SSM (S4D / S5): with A = diag(lambda_1..lambda_N) the kernel is K[n] = sum_i c_i*b_i*(e**(Delta*lambda_i))**n (a sum of N decaying complex exponentials, a Vandermonde matrix times coefficients); S5 uses the parallel scan on the diagonal recurrence
HiPPO-LegS and Stability: HiPPO matrices have eigenvalues with Re < 0 so all discrete poles satisfy \|e**(Delta*lambda)\| < 1; the Delta parameter sets each pole radius and hence the memory timescale 1/(Delta*\|Re(lambda)\|)
Selective SSM (Mamba) Discretization: A_d[n] = e**(Delta[n]*A), B_d[n] = (Delta[n]*A)**(-1)*(e**(Delta[n]*A) - I)*Delta[n]*B[n] ~ Delta[n]*B[n] (Euler approximation used in practice); time-varying, so there is no convolution form and the scan is used
Mamba-2 / SSD Semiseparable Form: with scalar decay a_t per head, y = M*x with M_(ij) = C_i**T*B_j*prod_(k=j+1..i) a_k for i >= j (a 1-semiseparable mask times a low-rank matrix); equals causal linear attention with a decay mask
Linear Recurrent Unit (LRU): h[n] = lambda*h[n - 1] + gamma*B*x[n] with diagonal complex lambda = e**(-e**nu + i*theta) (so \|lambda\| < 1 by construction) and gamma = sqrt(1 - \|lambda\|**2) (variance-preserving normalization for white input)
LRU Stability Parameterization: \|lambda\| = e**(-e**nu) in (0, 1); radius concentrated in a ring [r_min, r_max] at initialization to set the memory range; the phase theta in [0, 2*pi) sets oscillation frequency
RWKV Time-Mixing (WKV): wkv[n] = (sum_(i<n) e**(-(n - 1 - i)*w + k_i)*v_i + e**(u + k_n)*v_n)/(sum_(i<n) e**(-(n - 1 - i)*w + k_i) + e**(u + k_n)); the exponentially weighted numerator and denominator are single-pole filters with pole e**(-w) and the current token receives a bonus u
RetNet Retention: S_n = gamma*S_(n - 1) + K_n**T*V_n, y_n = Q_n*S_n (decay pole gamma in (0, 1), per-head); the parallel form multiplies the attention matrix by the decay mask D_(nm) = gamma**(n - m) for n >= m
Linear Attention as an Integrator: S_n = S_(n - 1) + phi(k_n)*v_n**T, z_n = z_(n - 1) + phi(k_n), y_n = phi(q_n)**T*S_n/(phi(q_n)**T*z_n): a recurrence with pole at z = 1 (no forgetting); decay gates (GLA, Mamba-2) move the pole inside the unit circle
Leaky-Integrator RNN Cell: h[n] = (1 - a)*h[n - 1] + a*tanh(W*x[n]) (leak a in (0, 1]): exponential smoothing of the activations with pole 1 - a (liquid / echo-state style)
Gated Recurrence as a Time-Varying Pole: LSTM cell c[n] = f[n]*c[n - 1] + i[n]*g[n]; GRU h[n] = (1 - z[n])*h[n - 1] + z[n]*h_tilde[n]; the forget/update gate plays the role of the pole location (instantaneous pole in [0, 1])
Vanishing and Exploding Gradients: backpropagation through the linear recurrence h[n] = lambda*h[n - 1] + x[n] gives dh[n]/dh[n - k] = lambda**k (impulse response h[k] = lambda**k); \|lambda\| < 1 decays, \|lambda\| > 1 explodes; for the matrix case the singular values of A**k govern the rate
Backprop Through Time as the Adjoint System: for a linear filter y = h * x the gradient with respect to the input is the correlation with the kernel: dL/dx[n] = sum_k h[k]*dL/dy[n + k], i.e. the anti-causal system H(1/z) (adjoint)
Residual Connection as a Transfer Function: y = x + F(x) for a linear F has H(z) = 1 + F(z); a stack of L residual blocks multiplies as prod_l (1 + F_l(z)) (an unrolled Euler step of an ODE when F is small)
Causal 1-D Convolution Layer as an FIR Filter: y[n] = sum_(k=0..K-1) w[k]*x[n - k] <-> H(z) = sum_(k=0..K-1) w[k]*z**(-k); left padding with K - 1 zeros makes it causal
Dilated Convolution: dilation d replaces z by z**d: H(z**d) (the kernel upsampled with zeros); receptive field (K - 1)*d + 1; stacked dilations 1, 2, 4, ... give exponential receptive-field growth (WaveNet)
Strided Convolution and Pooling: stride s equals filtering followed by the decimator (down s), producing aliasing unless the kernel is low-pass (anti-aliased pooling uses a blur filter before the decimator)
Transposed Convolution: expander (up s) followed by an FIR filter (zero-stuffing then filtering); checkerboard artifacts correspond to the polyphase components of the kernel having unequal sums
Receptive Field and Effective Kernel of a Stack: the composition of L convolution layers (without nonlinearity) has the polynomial product H(z) = prod_l H_l(z**(d_l)) with kernel length 1 + sum_l (K_l - 1)*d_l*(stride products)
Sinusoidal Positional Encoding: PE(pos, 2*i) = sin(pos*omega_i), PE(pos, 2*i + 1) = cos(pos*omega_i), omega_i = 10000**(-2*i/d): pure sinusoids with Z-transform z*sin(omega_i)/(z**2 - 2*cos(omega_i)*z + 1); a shift by k positions is a rotation by the angle k*omega_i (time-shift property)
Rotary Position Embedding (RoPE): rotates the pair (q_(2i), q_(2i+1)) by the angle pos*omega_i; the inner product <R_m q, R_n k> depends only on m - n, a convolutional (Toeplitz) structure with the Fourier modes e**(i*omega_i*(m - n))
Cumulative Sum Layer: y[n] = sum_(k<=n) x[k] <-> H(z) = 1/(1 - z**(-1)); first-difference layer y[n] = x[n] - x[n - 1] <-> 1 - z**(-1) (inverse pair)
ALiBi / Exponential Decay Bias: attention bias -m*(n - k) (linear in distance) equals exponential weights e**(-m*(n - k)), an EMA-type kernel with pole e**(-m) on the key-position axis
Hawkes Process (Discrete): intensity lambda[n] = mu + sum_(k>=1) phi[k]*N[n - k]; mean rate E[N] = mu/(1 - Phi(1)) with Phi(1) = sum phi[k] < 1 (stationarity); the Z-transform of the kernel phi controls the spectrum S(z) = mu/(1 - Phi(1))*1/\|1 - Phi(z)\|**2 on \|z\| = 1
Batch Statistics as EMA: BatchNorm running mean/variance m <- (1 - momentum)*m + momentum*batch_stat is an EMA with pole 1 - momentum (PyTorch momentum 0.1 gives window about 10 batches)
Sliding Window Averages: SMA of length W is the boxcar FIR (1 - z**(-W))/(W*(1 - z**(-1))); EMA with beta = 1 - 2/(W + 1) has comparable lag (about (W - 1)/2 samples)
Group Delay of EMA: for pole beta the group delay at DC is beta/(1 - beta) samples; boxcar of length W has (W - 1)/2
Online Variance (Welford) Recurrence: mean_n = mean_(n-1) + (x_n - mean_(n-1))/n is the EMA with time-varying gain 1/n (pole (n - 1)/n -> 1, i.e. an integrator in the limit)
Discrete Diffusion / Linear Gaussian Forward Process: x_t = sqrt(1 - beta_t)*x_(t-1) + sqrt(beta_t)*eps is a time-varying first-order recursion; for constant beta the pole is sqrt(1 - beta) and the marginal variance tends to 1
Learning-Rate Warmup as Filtering Lag: a linear warmup of N_w steps is the transform of a ramp; the delayed start corresponds to a group delay of N_w/2 steps relative to a step input
Loss-Curve Smoothing: plotting an EMA of the loss with smoothing weight beta introduces a lag of beta/(1 - beta) steps; zero-phase (forward-backward) EMA removes the lag

==================== FALLBACK AND APPROXIMATION METHODS: Z TRANSFORM ====================

Z Fallback Diagnosis And Method Selection (checked items marked checked, others are standard results):
Z fallback ladder: Use when X(z)=sum_n x[n] z^(-n) has no table row or property match. 1 x[n] is a finite sequence -> exact polynomial in 1/z. 2 x[n] is a sum of c n^k a^n -> table plus shift and differentiation rules. 3 x[n] is a sampled analytic signal -> sampled-data map from the Laplace catalog (impulse, step, matched, bilinear). 4 x[n] from a recurrence -> rational by the difference-equation catalog. 5 only samples of X on circles needed -> truncated sum with FFT or chirp evaluation. 6 a rational model of finite order wanted from data -> Prony, Steiglitz-McBride, Pade, vector fitting, AAA. 7 stability question -> Jury or Schur-Cohn on the denominator, never root-finding of a high-degree monomial-basis polynomial alone. 8 implementation in fixed point -> second-order sections, lattice, scaling analysis.
Z decision features: finite or infinite support, causal or two-sided, growth radius R of |x[n]|^(1/n), noise level, required dynamic range in dB, order of a rational model, closeness of poles to the unit circle (distance 1-|p| sets conditioning), dimension d, and whether only a value, only a stability verdict, or a whole model is required.
Cost model for a Z evaluation: one Horner pass costs N complex multiply-adds per point z, so M points cost N*M; an FFT on a circle of radius r with M points costs O(M log M) after N<=M input scalings x[n] r^(-n); Bluestein chirp evaluation of M arbitrary points on an arc costs O((N+M) log(N+M)) with three FFTs of size L>=N+M-1; Goertzel gives one point at N real multiplies per sample plus a final complex step.
Closed-form-failure signs for Z sums: terms with n^p, p non-integer, log n, n!, binomial(n,n/2) type central terms, products of exponentials of n^2 (theta type), data given only as samples, x[n] defined by a non-linear recurrence, or a two-sided sequence whose two halves have disjoint radii (no ROC).
Two-method check for Z values: evaluate X(z) by the truncated sum and by the rational surrogate (or by two different truncation lengths N and 2N); accept when the difference is under tolerance at three points spread over the ROC, one near the inner boundary. Checked, N=16 FFT inversion errors in the inverse part agree with the next aliased term to 20 percent.
Z method ranking by dynamic range: for 60 dB or less use FFT on the unit circle after a mild exponential window; for 100 dB or more use circle radius r<1 inside the ROC with scaling r^(-n) in extended precision; for 200 dB or more use arbitrary-precision rational arithmetic or interval truncation with a tail bound.

Truncated And Windowed Z-Sum Evaluation:
Truncation tail bound for causal x: if |x[n]|<=C rho^n for n>=N and |z|>rho then |X(z)-sum_(n<N) x[n]z^(-n)| <= C (rho/|z|)^N /(1-rho/|z|); choose N = ceil(ln(C/(tol(1-rho/|z|)))/ln(|z|/rho)). Checked on x[n]=0.9^n: tail at |z|=1, N=100 equals 0.9^100/(0.1)=2.7e-4 times 1.0 as stated.
Required length near the ROC boundary: N grows like ln(1/tol)/ln(|z|/rho) ~ ln(1/tol)/(|z|/rho-1); at |z|=1.01 rho for 1e-12 accuracy N is about 2800; use a convergence accelerator (Wynn epsilon, Pade of the partial sums in 1/z) or move to a rational surrogate instead of lengthening N.
Cesaro and Fejer window evaluation on the unit circle: weighting x[n] by (1-|n|/N) turns the partial sum into the Fejer mean, non-negative kernel, no Gibbs overshoot, error O(1/N) for jump-type spectra versus ringing of 9 percent of the jump for the rectangular truncation; use when X(e^jw) has a discontinuity (ideal filters).
Smooth taper (Kaiser, Gaussian, exponential) truncation: window w[n] with sidelobe level S dB makes the leakage error floor S below the main lobe at the cost of main-lobe width 2 beta/N type broadening; Kaiser beta=0.1102(A-8.7) for A>50 dB (standard Kaiser design formula, unchecked here).
Exponential weighting as radius shift: replacing x[n] by x[n]r^(-n) evaluates X on |z|=r; for 1/z pole radius p the unit-circle sum diverges when r<p, so shift r>p and divide the result of the later inverse by r^n; conditioning cost is the amplification r^(-n) for noise and round-off, up to r^(-N) at the last sample.
Aliasing error of an M-point FFT evaluation of a length-N sequence: the M samples X(r e^(2 pi j k/M)) are exact DFT values of the M-periodised sequence sum_m x[n+mM] r^(-mM); when N<=M there is no aliasing, otherwise the error is the first alias term x[n+M] r^(-M) (checked in the inverse-Z part).
Zero-padding for dense plotting of X(e^jw): padding to M>=8N gives smooth interpolation (Dirichlet kernel) but adds no information; frequency resolution of the true spectrum stays 2 pi/N; peaks located by parabolic interpolation on log-magnitude have error O((1/M)^2) in the bin-fraction for a locally quadratic peak.
Horner versus power-table evaluation: Horner in 1/z has backward error bounded by gamma_(2N) sum |x[n]||z|^(-n), stable when |z|>=1; for |z|<1 the terms grow and the rescaled Horner in z (reverse polynomial) is the stable direction; choose the direction so the largest partial term is first.
Compensated Horner (error-free transformations): evaluates polynomials near multiple roots with result as accurate as 2x working precision, relative error u + gamma_(2N)^2 cond(p,z), cost about 11 N flops; use for Z polynomials with clustered roots near the unit circle.
Clenshaw-type evaluation in a Chebyshev or Faber basis: for X analytic in an annulus the Laurent series converges geometrically, and a Chebyshev-Fourier expansion on a circle of radius r evaluated by Clenshaw avoids the r^(-n) amplification of the monomial form; cost 2N per point.
Sample-and-hold of the sum on a Cauchy contour: evaluating X on several circles r_1,r_2 and checking that the Laurent coefficients computed from each agree is a direct test that both circles lie in the ROC (see ROC detection chapter).
Kahan-Babuska-Neumaier summation for the Z sum: reduces the summation error from O(N u) to O(u + N u^2) sum|x[n]||z|^(-n); essential for N>1e6 samples with alternating signs near z=-1.

ROC Detection And Convergence Radius Estimation:
Cauchy-Hadamard numerical estimate: R = limsup |x[n]|^(1/n); estimate from the tail by R_hat = max over n in [N/2,N] of |x[n]|^(1/n); converges only like (C^(1/n)) = exp(ln C/n), so the relative bias is ln C/(N ln R); error O(1/N) for pure geometric tail and O(ln N/N) for polynomially corrected tails n^k a^n.
Ratio test estimate: R_hat = lim |x[n]/x[n+1]|; exact in the limit for a unique dominant pole, error O(1/n) for n^k a^n (ratio is a(1+k/n)), and fails (oscillates or has no limit) when complex conjugate poles share the radius; use the second-order version below.
Second-order ratio test for conjugate poles: with s_n=x[n+1]/x[n] and the Hankel determinant x[n]^2 - x[n-1]x[n+1] one obtains p^2 from x[n+1]x[n-1]-x[n]^2 over x[n]x[n-2]-x[n-1]^2 in the pure damped sinusoid case; gives the radius to near machine precision for exact rank-2 data (standard Prony reduction, unchecked numerically).
Domb-Sykes plot for the singularity of the generating function: plot x[n]/x[n-1] against 1/n; the intercept at 1/n=0 is 1/R and the slope gives the singularity exponent: x[n]~n^(g-1) R^(-n) gives ratio R^(-1)(1+(g-1)/n); error O(1/n^2) after linear extrapolation, a Richardson step in 1/n.
Richardson on ratios: with r_n = x[n]/x[n-1] and r_n = r(1+c/n+d/n^2) the combination n r_n - (n-1) r_(n-1) cancels c and has error O(1/n^2); repeat once more for O(1/n^3) (Levin-type sequence transformations for general behaviour).
Pade-Hermite detection of singularities of X(1/z): form Pade [L/M] approximants of X at z=inf using the first L+M+1 samples; zeros of the denominator track the nearest singularities; stable ones (persisting across (L,M) changes) are poles, spurious pole-zero pairs (Froissart doublets) appear with noise and are removed by tolerance on residue size relative to nearest zero distance.
Froissart doublet filter: a Pade pole q_k and zero within distance eps_d of each other with residue |r_k|<eps_r max|r| is noise; remove by SVD-truncated Hankel (tolerance sigma_(k+1)/sigma_1) before extraction; standard in AAA and Hankel-SVD rational methods.
Hankel rank test for a rational sequence: the Hankel matrix H_(ij)=x[i+j] of a sequence with McMillan degree n has rank exactly n; numerical rank by SVD with threshold tol sigma_1 detects the degree; the singular-value gap sigma_n/sigma_(n+1) measures identifiability and must exceed noise to signal ratio.
Two-sided ROC from both tails: split x into causal part x_+ (n>=0) and anticausal part x_- (n<0); radii R_+ = limsup |x_+[n]|^(1/n), R_- = liminf |x_-[-n]|^(-1/n); ROC is R_+<|z|<R_-, empty when R_+>=R_-, which is the detection of a non-existent two-sided Z transform; check by fitting each tail separately.
Unit-circle membership test: stable (BIBO) sequence iff sum|x[n]|<inf iff ROC contains |z|=1; numerical diagnostic is the monotone partial sum of |x[n]| over doubling blocks; geometric growth of blocks by a factor <1 indicates convergence, a factor >=1 divergence.
Growth rate from the log-slope: fit ln|x[n]| against n by least squares over a window where no zero crossings occur; slope gives ln R^(-1); use the envelope (Hilbert magnitude or local maxima) for oscillating tails; standard error of slope ~ sigma/(N^(3/2)) for N points with log-noise sigma.
ROC under operations: rule table is exact (x[n-k] keeps the ROC except 0 or inf, a^n x[n] scales by |a|, x[-n] inverts, convolution intersects, multiplication in n gives the product-ROC annulus R1 S1 < |z| < R2 S2); use these to predict the ROC before any numerical evaluation and compare with the measured radius as a diagnostic.
Rational ROC from poles: the ROC of a rational X(z) is bounded by pole moduli only; distinct annuli give distinct sequences of the same X(z); numerical stability diagnostic is the minimum pole modulus gap, since two poles at nearly equal modulus make the annulus thin and the two-sided inverse sensitive.

Prony, Steiglitz-McBride And Exponential Fitting To Get Rational Models:
Prony method (least squares): for x[n] = sum over k=1 to p of c_k z_k^n solve the linear prediction x[n] = -(a_1 x[n-1] + a_2 x[n-2] + up to a_p x[n-p]) for n=p to N-1 by least squares, the roots of the polynomial z^p + a_1 z^(p-1) + up to a_p give the z_k, then solve the Vandermonde system for c_k; cost O(N p^2 + p^3); exact for noiseless exponentials (checked: poles 0.9 and 0.5 recovered to 5e-14 from 8 samples).
Prony noise sensitivity: the estimator is biased in noise because the regression matrix contains noisy x; checked with Gaussian noise of standard deviation 1e-2 on a two-pole signal of amplitude 2 and 1: pole 0.5 moved to 0.504 (0.8 percent), pole 0.9 to 0.9024; with 1e-6 noise the errors were 3e-6 and 2e-7; error grows like the inverse of the Vandermonde conditioning of the true poles.
Total least squares Prony (Kumaresan-Tufts SVD): replace the least-squares solve by a rank-p truncated SVD of the (N-L)xL+1 Hankel matrix with L about N/3 to 2N/3 (forward-backward prediction), then roots of the polynomial built from the signal subspace; reduces bias to O(noise^2) and attains the Cramer-Rao bound at high signal-to-noise ratio; cost O(N L^2).
Matrix pencil method (Hua-Sarkar): from Hankel matrices Y1, Y2 (shifted by one column) the poles are the generalised eigenvalues of Y2 - lambda Y1 after SVD projection to rank p; no polynomial rooting, more robust than Prony for noisy data, variance close to the Cramer-Rao bound for SNR above the threshold; cost O(N L^2).
ESPRIT for damped exponentials: signal subspace U of the Hankel matrix, rotation Psi = (U_up)^+ U_down, poles = eig(Psi); invariance holds exactly for noiseless data; sensitivity is governed by the condition number of the pole Vandermonde and by the gap sigma_p/sigma_(p+1).
Model-order selection: choose p from the singular value gap or from the criteria AIC = N ln(residual variance) + 2 (2p) and MDL = N ln(residual variance) + (2p) ln N; both are standard; AIC overfits for small N, MDL is consistent for large N.
Steiglitz-McBride iteration: fit y[n] to B(z)/A(z) by repeating (a) filter input u and output y by 1/A_(i-1)(z), (b) solve linear least squares for B_i and A_i on the filtered data; at a fixed point the gradient of the true output-error criterion vanishes only when data are noise-free, otherwise the estimate is biased unless the model is correct and noise is white at the output; cost O(N (p+q)^2) per iteration.
Steiglitz-McBride stationary points: for exact rational data of matching order the iteration converges to the true model in one step when started with A_0=1 only if the data are impulse responses of an all-pole system; in general convergence needs 3 to 10 iterations and may stall at a local minimum for poles near the unit circle; monitor the change of the denominator and stop below 1e-8.
Output-error Gauss-Newton refinement: after Steiglitz-McBride start, minimise sum (y[n]-B/A u[n])^2 by Gauss-Newton with the exact sensitivity filters (1/A)u shifted for each coefficient; quadratic convergence near the optimum, cost O(N (p+q)) per iteration; guard with Levenberg-Marquardt and a stability projection (reflect poles outside the unit circle).
Instrumental-variable (refined IV) for noisy outputs: regress on delayed-input instruments uncorrelated with output noise, giving consistent estimates for white and coloured output noise; variance larger than the maximum likelihood estimate by a factor that depends on pole proximity, about a factor 2 to 5 typical.
Kalman and extended-Kalman recursive fitting: treat the unknown parameters (poles, residues) as state with random walk, linearise the measurement x[n]=sum c_k z_k^n; recursion cost O(p^2) per sample and tracks time-varying poles; fails with divergence when the initial covariance underestimates the pole error; use an unscented or square-root form for stability.
Variable projection for sums of exponentials: eliminate the linear residues c by projection and optimise only the p nonlinear poles with Gauss-Newton (Golub-Pereyra Kaufman form); reduced problem has fewer local minima and the Kaufman Jacobian saves a factor 2 in cost; standard for exponential fitting with p up to 20.
Exponential-sum compression of kernels (Beylkin-Monzon): approximate a smooth positive sequence x[n] by sum c_k z_k^n with p ~ O(log(1/eps)) terms found by Hankel SVD on a suitable grid; cost O(N p) per use of recurrence evaluation instead of O(N) kernel storage; relative accuracy eps in the whole range, poles real and positive for completely monotone kernels.
Conditioning of exponential fitting: the Vandermonde matrix of p poles on the unit circle with minimum separation delta has condition number about 1+2pi/(N delta) for N>1/delta (Moitra bound, standard); resolution below 1/N in angle is possible only with noise-to-signal below (delta N)^(-2p) type limits (super-resolution cliff).
Harmonic inversion by filter diagonalisation: diagonalise the Hankel pair (U0,U1) of the Krylov matrices from the signal over a window of the Fourier spectrum; yields frequencies and damping with accuracy far beyond the Fourier resolution when the model is exact; cost O(M^3) with M the number of poles in the window.
Whitened SVD denoising (Cadzow): iteratively project the Hankel matrix onto rank-p then average anti-diagonals; converges linearly to a rank-p Hankel matrix in noise below SNR threshold; each iteration costs one truncated SVD, O(L N p) with randomised SVD; common pre-step before Prony.

Pade And Rational Approximation Of X(z):
Pade [L/M] from series coefficients: with X(z)=sum_(n>=0) x[n] w^n, w=1/z, choose denominator q_0=1 by solving the Toeplitz system sum_(m=1..M) q_m x[k-m] = -x[k], k=L+1..L+M, numerator by convolution; cost O(M^3) (or O(M^2) Levinson-Durbin); exact when the sequence is rational with degree at most (L,M).
Pade conditioning: coefficient Toeplitz condition number grows like exp(c M) for poles near |w|=1; use the SVD-regularised variant (Gonnet-Guettel-Trefethen robust Pade) to remove Froissart doublets; checked sequence 2*0.9^n+0.5^n is recovered exactly with M=2.
Pade-Borel and Pade-Laplace for divergent sequence sums: for x[n] with factorial growth the Z sum diverges for every z; Borel sum with Pade of the Borel transform gives a finite value; error bounded by the Pade convergence only under Stieltjes or Hamburger moment conditions; otherwise the result is a heuristic.
Levy linearised rational fit on frequency data: minimise sum |D(w_k) H_k - N(w_k)|^2 over polynomial coefficients; linear least squares, cost O(K (p+q)^2); biased toward high frequencies because of the weight |D|; correct by iteration.
Sanathanan-Koerner iteration: weight the Levy residual by 1/|D_(i-1)(w_k)| and repeat; converges to the weighted nonlinear least squares solution when it converges; typical 5 to 15 iterations; failure by stagnation when pole-zero cancellations occur; use orthogonal vector bases (Forsythe, Chebyshev, partial-fraction) to avoid ill-conditioning.
Vector fitting (Gustavsen-Semlyen): iterate relocation of poles by solving sigma(s)H(s) = N(s) with sigma and N in the partial-fraction basis with the current poles; the new poles are zeros of sigma (eigenvalues of A - b c^T/d); cost O(K p^2) per iteration with QR; handles thousands of frequencies and p up to hundreds; enforce passivity or stability after fitting; for the Z plane apply to w=e^(jw) and reflect unstable poles.
Barycentric rational interpolation (AAA, Nakatsukasa-Sete-Trefethen): greedy selection of support points to minimise the residual over a sample set, representation r(z)=sum w_j f_j/(z-z_j) over sum w_j/(z-z_j), weights from the smallest right singular vector; cost O(M m^3) for m terms and M samples; machine-precision accuracy typical, poles may include spurious Froissart pairs removed by cleanup.
Loewner-matrix interpolation (Mayo-Antoulas): build Loewner and shifted Loewner matrices from left and right interpolation data; the rank of the Loewner matrix gives the McMillan degree and the descriptor realisation (E,A,B,C) interpolates exactly; cost O(k^3) via SVD; handles MIMO tangential data and noise via truncation.
Rational Krylov and moment matching: matching the first 2m moments of H about w=0 by Lanczos on (A,b,c) yields the m-th Pade approximant implicitly (PVL), stable for the Arnoldi (one-sided) variant that matches m moments; no explicit moment computation, avoiding the exponentially bad moment conditioning.
Optimal Hankel norm approximation (AAK): for stable H of McMillan degree n the best approximation of degree k in Hankel norm has error exactly sigma_(k+1); the H-infinity error is bounded by the sum of the remaining singular values; cost O(n^3); realises a state-space reduction with a rigorous bound.
Balanced truncation error law: truncating a stable system at order r gives the H-infinity error at most 2 sum_(k>r) sigma_k and at least sigma_(r+1); cost O(n^3) dense or O(n r^2) with low-rank ADI Gramians for large n; discrete form uses the Stein equation A P A^T - P + B B^T = 0.
Thiran fractional-delay all-pass for non-integer d: D(1/z) = sum over k=0 to N of (-1)^k C(N,k) prod over n=0 to N of (d-N+n)/(d-N+k+n) z^(-k) with H(z) = z^(-N) D(z)/D(1/z) as the all-pass (denominator D, reversed numerator); maximally flat group delay equal to d at w=0, always stable for d>N-1; phase error O(w^(2N+1)).
Allpass and Laguerre expansion for sequences with slow decay: expand X(z) in Laguerre functions with pole a (|a|<1); the coefficient sequence decays geometrically at rate ((p-a)/(1-a p)) for pole p, so a well-chosen a gives a short model; optimal a minimises the sum of the squared coefficients (Fu-Dumont rule).
Orthonormal basis functions (Kautz, GOBF): choose a set of fixed poles as a basis of the model space and fit linear coefficients; convergence rate set by max_k |(p-a_k)/(1-a_k p)| for a pole p; reduces the nonlinear fit to one linear least squares; sensitivity to pole choice small when a_k is within the pole cluster.
Rational approximation of irrational transfer functions: the discrete fractional operator (1-z^(-1))^alpha approximated by Oustaloup-type zero-pole recursion or Pade of the binomial series, error ripple below 1 dB over the chosen band with 5 poles per decade; outside the band the slope is lost.

Two-Sided And Bilateral Sequences:
Bilateral splitting: X(z)=X_+(z)+X_-(z) with X_+ analytic outside radius R_+ and X_- analytic inside R_-; evaluate X_+ by the causal sum in 1/z and X_- by the anticausal sum in z, each with its own truncation bound; the ROC is the annulus and the evaluation must lie inside it.
Annulus Laurent coefficient via two circles: for a function known on |z|=r_1 and |z|=r_2 both in the ROC, the coefficient x[n] is the same on both within the aliasing errors; their difference is a built-in error estimator (r_1^n times DFT_1 versus r_2^n times DFT_2).
Two-sided sequences with different ROC: the same rational X(z) has distinct sequences for each annulus; always attach the ROC or the causality condition; failure mode is treating unit-circle evaluation as legitimate when the circle is not in the annulus (the DTFT then does not exist).
Time-reversal and causality fix: for an anticausal-only sequence substitute z -> 1/z and treat as causal; cost zero; check by comparing ROC reciprocals (R -> 1/R).
Hilbert-transform pair between real and imaginary parts: for a causal sequence the DTFT real and imaginary parts are discrete Hilbert pairs; used to reconstruct a missing phase or a missing symmetric part with FFT of cost O(N log N) and aliasing error from the spectral truncation.
Wiener-Hopf (spectral) factorisation of a two-sided sequence: S(z) = G(z) G(1/z) with G minimum phase, computed by the cepstral method (log, causal fold, exp) at cost O(N log N) or by the Bauer or Schur algorithm; failure when S has zeros on the unit circle (spectrum not strictly positive).
Autocorrelation to minimum-phase factor by Levinson-Durbin: reflection coefficients k_m with |k_m|<1 iff the autocorrelation sequence is positive definite; cost O(p^2), numerically stable in the lattice form, gives the all-pole spectral factor 1/A(z).
Cepstral minimum-phase reconstruction: c_hat[n] = 2 c[n] for n>0, c[0] for n=0, 0 for n<0, then H=exp(FFT(c_hat)); aliasing error r^(-M) for a minimum-phase decay rate r and M-point FFT; use at least 8 times the effective length.
Fast two-sided evaluation: the bilateral transform of a sequence with finite support [-A,B] equals z^A times a polynomial of degree A+B in 1/z, evaluated with one Horner pass of length A+B+1; the single-sided truncation is exact.

Sampled-Data Relations And Their Error Laws:
Impulse invariance map: H(z) = T sum_k c_k/(1-e^(p_k T) z^(-1)) from H(s) = sum_k c_k/(s-p_k); the digital response is the aliased sum H(e^(jwT)) = sum over integers m of H_c(j(w+2 pi m/T)); the error equals the first alias H_c(j(w-2 pi/T)) and is bounded by the stop-band level at fs/2, not improvable by increasing order; reject for high-pass or band-reject prototypes.
Impulse invariance DC gain correction: DC gain of the mapped filter is T sum c_k/(1-e^(p_k T)) not H(0); scale by the ratio H_c(0) to H_d(1); the rule is exact when the half-sample term x(0) of the response is not double counted: for a system with a jump at t=0 subtract c/2 sum_k.
Step invariance (zero-order-hold equivalent): H_zoh(z) = (1-z^(-1)) Z{H(s)/s sampled}; exact at the sample instants for piecewise-constant input; magnitude error from the hold is the sinc factor sin(wT/2)/(wT/2), phase lag wT/2; error O(wT)^2 in magnitude, one half-sample delay in phase.
First-order-hold (triangle) equivalent: H_foh(z) = ((z-1)^2/(T z)) Z{H(s)/s^2}; non-causal when implemented as a ramp interpolation of the next sample, causal predictive FOH adds a one-sample delay; magnitude error O((wT)^2) instead of the hold phase lag; use when the signal is smooth and the lag matters.
Matched-Z method: map each s-plane pole and zero to z=e^(sT); gain matched at a chosen frequency (DC by default); exact for the pole locations but zeros at infinity map to z=-1 only if added by hand, otherwise the magnitude collapses at the Nyquist; frequency-response error of the order (wT)^2 for the first-order case; unsafe for sampling interval T comparable to the fastest time constant.
Matched-Z correction zeros: for a relative degree r of the analogue system insert r-1 zeros at z=-1 and fix the gain; this restores the Nyquist behaviour of the match; zeros at e^(sT) of nonminimum-phase zeros remain nonminimum-phase and give a poor map for stiff dynamics.
Bilinear transform: s=(2/T)(z-1)/(z+1); maps the left half plane exactly onto the unit disc, so stability is preserved for every T; no aliasing, but frequency warping w_a = (2/T) tan(w_d T/2); checked at w_d T = 2: w_a T = 3.115, so a 1.557 times stretch; relation w_d = (2/T) arctan(w_a T/2) compresses the band.
Prewarping rule: to place a digital critical frequency w_c exactly use the replacement s -> w_c/tan(w_c T/2) (z-1)/(z+1); one frequency is exact, others are warped by w_a(w_d) with local ratio 1/(1-(w_d T)^2/12) near zero (relative error O((wT)^2/12) for small w).
Bilinear accuracy law: the map equals the (1,1) Pade approximant of e^(sT) ~ (1+sT/2)/(1-sT/2); its relative error is (sT)^3/12 at leading order, so integration is trapezoidal with local error O(T^3); with truncated frequency band wT<0.3 the magnitude error is below 1 percent for typical low-pass.
Bilinear for state-space systems: the discrete system A_d=(I-A T/2)^(-1)(I+A T/2), B_d=sqrt(T)(I-A T/2)^(-1)B, C_d=sqrt(T) C (I-A T/2)^(-1), D_d=D+C (I-A T/2)^(-1) B T/2 preserves the controllability gramian structure up to scaling and the Hankel singular values; cost O(n^3).
Exact discretisation by the matrix exponential: A_d=e^(A T), B_d=integral_0^T e^(A tau) dtau B computed by the block exponential [[A,B],[0,0]] T (Van Loan); for zero-order hold this is exact at the samples; uses scaling and squaring with Pade order 13 (about 2 n^3 times (s+7) flops) and stays accurate unless ||A T|| is huge.
Forward and backward difference maps (Euler): s=(1-z^(-1))/T maps the left half plane to a disc centred at 1/2 and does not preserve stability for T>2 Re(-1/p); backward map s=(z-1)/(Tz) preserves stability but is dissipative: poles are pulled inside, error O(T) in the pole location; use only for crude control prototypes.
Higher-order integrator maps (Al-Alaoui, Simpson mix, Tick): s=(1/T) times the weighted mixture of forward and bilinear rules, relative magnitude error O((wT)^3) with weight 0.75 trapezoid + 0.25 backward; useful when a differentiator is needed and the bilinear map warps too much.
Pole-zero invariance versus frequency response matching: give the three controlling facts for each digital design map: stability (preserved for impulse, bilinear, matched, ZOH with stable analogue plant), response match (exact on the frequency axis only for bilinear after prewarping), time response match (exact at samples for ZOH and impulse input).
Aliasing error bound for sampled spectra: |H_d(e^(jwT)) - H_c(jw)/T| <= (1/T) sum_(m not 0) |H_c(j(w+2 pi m/T))|; for a rolloff of order n in the stop band this is O((wT/(2 pi))^n) beyond the pass band; use an anti-alias filter of order at least ceil(log(10^(A/20))/log(fs/f_pass-1)) for attenuation A dB.
Multi-rate mapping for sampled-data systems with non-uniform time grids: lift the input over a period of N sub-steps to a block system (lifting, Bamieh-Pearson); stability equals the eigenvalues of the monodromy matrix inside the disc; cost O(n^3 N); needed when T varies periodically.
Delay in sampled-data models: the continuous delay tau = (d + eps) T with 0<=eps<1 yields an augmented state of d+1 sample delays and the modified Z (advanced) transform factor e^(-eps sT) mapped through the zero-order hold; exact at the samples for ZOH inputs (Franklin-Powell-Workman modified Z).

Multirate, Polyphase And Filter-Bank Fallbacks:
Noble identities: (down-sample by M after filter H(z^M)) equals (filter H(z) after down-sample by M) and the dual for up-sampling; used to move filters across rate changers and cut cost by the factor M.
Polyphase decomposition: H(z)=sum_(m=0..M-1) z^(-m) E_m(z^M); a decimator by M with an FIR of length L costs L/M multiply-adds per output sample instead of L; a CIC or half-band stage in the chain costs 1 add per sample per stage and has no multiplier.
Cascaded integrator-comb (CIC) filter of order K, rate change R and differential delay D: H(z) = ((1-z^(-RD))/(1-z^(-1)))^K; DC gain (RD)^K needs K log2(RD) extra bits (Hogenauer register pruning bounds the safe truncation per stage); the pass-band droop is the K-th power of sin(w RD/2)/(RD sin(w/2)) and is compensated by a short inverse-sinc FIR.
Multistage decimation design: factor M = M_1 M_2 and so on with the transition-band specification relaxed in each stage; the cost-minimising factorisation puts the largest rate change first (about 8 to 16 for typical input), total cost below the single-stage design by factors 10 to 100.
Half-band filters: every other coefficient is zero except the centre, so only about N/4 distinct multipliers are needed; allows rate change by 2; design by Remez with the half-band constraint, symmetric stop and pass band ripple.
Perfect-reconstruction filter banks: PR iff the polyphase matrix E(z) is a paraunitary or unimodular matrix function; the lattice factorisation product of orthogonal rotations and delays realises every length-2K paraunitary two-channel bank (Vaidyanathan), always PR even after coefficient quantisation.
Multirate system aliasing diagnosis: after down-sample by M the spectrum overlaps copies at 2 pi k/M; a filter of stopband attenuation A dB reduces the alias power to 10^(-A/10) relative; verify by measuring the in-band error of a tone placed in the first alias band.
Fractional delay by Farrow structure: output y = sum_m C_m(z) mu^m with mu in [0,1) and a bank of fixed FIR sub-filters; polynomial order M gives error O(f^(M+1)) low-pass and run-time cost M multiply-adds per tap; used with continuously variable delay without redesign.
Sample-rate conversion by rational ratio L/M: up-sample by L, filter at cutoff pi/max(L,M), down-sample by M; the polyphase implementation costs (filter length)/L multiply-adds per output sample; an irrational ratio uses Farrow interpolation.
Lagrange and spline interpolators for resampling: Lagrange of order N has error O(f^(N+1)) at low frequency but passband droop and image leakage, spline-based B-spline filter with prefilter has L2 error O(h^(n+1)) for B-spline order n; the prefilter is an IIR recursive filter of cost O(1) per sample with poles z=-0.268 for cubic.

Lattice, Ladder And Numerical Structures With Quantisation Failure Modes:
Direct-form sensitivity law: pole displacement under coefficient perturbation da_k is dp_i = - p_i^(N-k) da_k / prod_(j not i)(p_i - p_j); sensitivity grows exponentially with the number of clustered poles N, so direct form of order above 4 or 6 fails at 16-bit coefficients for narrow band filters; use cascades or parallel sums.
Cascade of second-order sections: pair each pole with the nearest zero, order the sections by increasing peak gain (Jackson, Schuessler rules), scale each section by the L-infinity or L2 norm of its predecessor to avoid overflow while keeping noise low; quantisation noise at the output is minimised with ordering that puts the highest-Q poles first (rule of thumb, case dependent).
Parallel-form sections: sum of second-order sections with independent coefficient sensitivities, no zero sensitivity coupling, noise scales with the sum of the section noise gains; best for sharp resonators but poor for stop band depth since zero positions depend on the sum of all sections.
Coupled-form (Gold-Rader) resonator: state update with sin and cos coefficients (r cos theta, r sin theta) gives pole radius r exactly independent of angle quantisation and uniform pole grid; uses 4 multiplications instead of 2 but removes the bunching of poles near z=1 that appears in the direct form.
Normalised lattice and wave digital filters: the lattice with reflection coefficients |k|<1 is stable by construction and has bounded internal gain; the normalised form has orthogonal sections giving L2 gain 1 and a roundoff noise gain near the minimum at the cost of 4 multiplications per section.
Lattice-ladder conversion: from A(z) by the step-down (Levinson) recursion k_m = a_m^(m), a_j^(m-1) = (a_j^(m) - k_m a_(m-j)^(m))/(1-k_m^2); fails numerically when |k_m| nears 1 (pole near the unit circle), loss of digits about -log10(1-|k_m|^2).
State-space balanced realisations: realisation with Gramians equal to diag(sigma) minimises the L2 scaling and roundoff noise; for fixed-point use the input-normal or Hankel-balanced forms; the noise gain is bounded by the sum of Hankel singular values (Mullis-Roberts).
Optimal state-space realisation by Hwang-Mullis-Roberts: minimises roundoff noise under the L2-scaling constraint, with cost O(n^3) for the design; noise power reduced by a factor up to 100 relative to direct form for narrow-band elliptical filters.
Error-feedback quantisation: feed the quantisation error e[n] back through a filter F(z) so that the noise transfer function is (1 - F(z))(chosen zeros at the pass band); reduces in-band noise power at the expense of out-of-band noise, typically used in sigma-delta and in high-Q IIR; stability bound limits the feedback gains.
Fixed-point scaling rules: L1 norm bound for no overflow for any bounded input, scale = 1/||h||_1; L2 bound for white-like inputs (common compromise, overflow occasionally); L-infinity for sinusoids; choose by the signal type and a probability budget for overflow.
Limit cycles - zero-input: granular limit cycles in the recursion y[n]=Q(a_1 y[n-1]+a_2 y[n-2]) have amplitude bound |y|<=0.5 LSB/(1-|a_1|-|a_2|) for rounding (Parker-Hess bound), amplitude O(1/(1-rho)) for pole radius rho; eliminated by magnitude truncation in the state (passive) form for second-order sections.
Limit cycles - overflow: with two's complement wrap-around, second-order sections can oscillate over the whole dynamic range; saturation arithmetic removes these overflow oscillations for every initial state when the section coefficients satisfy |a_2|<=1 and |a_1|<=1-a_2 (Ebert-Mazo-Taylor type condition, standard, unchecked); use saturation in all sections.
Dead-band effect for first-order sections: y=Q(a y), rounding, the dead band is |y| <= 0.5/(1-|a|) LSB; the dead band spans larger amplitudes near |a|=1 and the output is stuck at nonzero; remedy: dither, magnitude truncation, or increase of wordlength by the required log2 of the dead band.
Dithered quantisation: adding triangular-PDF dither of one LSB peak removes limit cycles and makes the quantisation error uncorrelated with the signal, at the cost of noise variance 1/4 LSB^2 versus 1/12 LSB^2 for plain rounding (4.8 dB more).
Roundoff noise gain of a section: the output noise variance equals sigma_e^2 times the sum of h_e[n]^2 over the noise-to-output path; for a high-Q direct-form II section the gain grows like 1/(1-rho^2) for pole radius rho (standard, unchecked); transposed direct form II with a double-length accumulator moves the quantisation to a single point.
Floating-point filters: relative error u per operation, forward error bound kappa_total n u for stable forms; denormal slowdown (factor 50 to 100) is avoided by adding a tiny DC offset or flush-to-zero; the pole radius quantisation near 1 is relative so the effective radius resolution 1-rho ~ u.
Pole clustering failure mode: eigenvalue sensitivity to perturbation of a polynomial coefficient of magnitude eps is about eps^(1/m) for an m-fold cluster; for m=6 in double precision about 1e-3 absolute; this is why monomial-basis rooting fails for high-order IIR and why cascade or state-space eigenvalue computations are used instead.
Transposition and structure equivalence: all linear structures with the same transfer function are related by a similarity transform; numerical differences are only in the scaling, noise gain and sensitivity; design the realisation first (Hankel-balanced) and the structure second.

Stability Tests For Z Polynomials:
Jury test for a polynomial of degree n with a_0>0: necessary conditions P(1)>0, (-1)^n P(-1)>0, |a_n|<a_0, then n-2 further inequalities |b_0|>|b_(n-1)| from the Jury table whose rows are 2x2 determinants of the previous row and its reverse; all conditions hold iff all roots lie inside the unit disc; cost O(n^2) multiplications, no root-finding; checked for degree 2 on a 61 by 61 coefficient grid: zero mismatches against roots.
Jury table row recurrence: row_(k+1)[j] = det([[row_k[0], row_k[n-k-j]],[row_k[n-k], row_k[j]]]) and the test requires |row_k[0]| > |row_k[n-k]| at each stage; row elements shrink in magnitude near the stability boundary and a rounding error larger than the leading element means the verdict is unreliable (failure mode near the unit circle).
Schur-Cohn test via reflection coefficients: backward Levinson recursion with k_m = a_m^(m)/a_0^(m) requires |k_m|<1 for all m; same cost O(n^2) as Jury, numerically more stable because each step is an orthogonal-type rotation of the polynomial; k_m signs and magnitudes serve as diagnostics of how many roots lie outside (number of sign changes of 1-|k|^2).
Root count outside the disc: with the Schur-Cohn leading minors D_1 to D_n, the number of roots outside the unit circle equals the number of sign changes in the sequence 1, D_1, D_2, up to D_n (counted by the standard inertia rule); cost O(n^3) with determinants or O(n^2) with the reflection recursion.
Schur-Cohn-Fujiwara Bezout matrix test: the Bezoutian of p(z) and its reversal has positive definite form iff all roots inside the disc; Cholesky costs n^3/3 and fails (non-positive pivot) at the first instability; the pivot sequence is a quantitative margin measure.
Lyapunov criterion: matrix A is Schur stable iff for every Q>0 the Stein equation A^T P A - P = -Q has a unique P>0; solution by Bartels-Stewart in O(n^3) or by the doubling algorithm P_(k+1)=P_k + A_k^T P_k A_k, A_(k+1)=A_k^2 with quadratic convergence; failure when rho(A) near 1 (the doubling needs about log2(1/(1-rho)) steps).
Stability by eigenvalues of the companion or state matrix: use balanced QR eigenvalue computation of the companion matrix (cost 10 n^3 flops) with checking of the largest modulus; the computed eigenvalues are exact for a perturbed matrix of relative size u times norm, so a modulus 1 - 1e-12 is not trustworthy in double precision.
Unit-circle crossing diagnostics: p(e^(jw)) = 0 for real w happens when the real and imaginary parts of e^(-j n w/2) p(e^(jw)) both vanish; the number of crossings found by Sturm sequence on the pair of real polynomials (symmetric and antisymmetric parts) gives the exact number of unit-circle roots; used by Schur-Cohn with parameter dependence (stability margin).
Argument principle count: the number of roots inside the unit disc equals the winding number of p(e^(jw)) around 0 divided by 2 pi; evaluating p on M points with M>6 n gives a correct count if the phase increment per step stays below pi, which fails for roots within distance 2 pi/M of the circle; refine locally by adaptive subdivision.
Robust stability - Kharitonov for discrete time: Kharitonov's four polynomials apply to the continuous-time case; for the discrete case use the bilinear transform to the left half plane, the interval polynomial family becomes a polytopic family, and the Edge theorem (Bartlett-Hollot-Lin) checks only the edges of the polytope: check each of the edges (2^n x n) by a one-parameter Schur-Cohn sweep.
Robust stability - the Tsypkin-Polyak plot: for the interval family check the polynomial frequency-response set; stability iff the plot of the complex-valued function of w for the four extreme polynomials does not touch the origin and the angle is monotone; cost one frequency sweep of K points times 4 polynomials.
Mu analysis and structured singular value for uncertain discrete systems: stability iff the peak over w of mu(M(e^(jw))) < 1 on the unit circle; upper bound via D-scaling by LMI or by the iterative D-K fit; the grid resolution needed is about the inverse of the resonance width (1-rho) to avoid missing a peak.
Gershgorin and spectral radius bounds: rho(A) <= ||A||_inf and the Gelfand formula rho(A) = lim ||A^k||^(1/k); the convergence is slow O(ln(c)/k); the sufficient test ||A^k|| < 1 for a small k (power-norm test) certifies Schur stability without any eigenvalue computation and is robust to roundoff.
Stability margin as a pseudo-spectral radius: the epsilon-pseudospectral radius rho_eps(A) = max{|z| : sigma_min(zI-A) <= eps}; for a non-normal A it exceeds the spectral radius by up to eps times the condition number of the eigenvector matrix; computed by the criss-cross algorithm with cost O(n^3) per iteration and quadratic convergence; use when transient growth matters.
Transient growth bound for non-normal systems: ||A^k|| <= kappa(V) rho^k for a diagonalisable A; the Kreiss constant K(A) = sup_(|z|>1) (|z|-1)||(zI-A)^(-1)|| gives the sharp bound K <= sup_k ||A^k|| <= e n K (Kreiss matrix theorem); diagnose transient overshoot before accepting an asymptotically stable realisation.
Sturm-sequence real root count on [-1,1] after the Mobius map: map the disc condition to real-line root counts using the Joukowski substitution x = (z + 1/z)/2 for self-reciprocal polynomials; only half-degree real polynomial remains; exact integer arithmetic gives certified stability in rational coefficients.
Monotonic parameter sweep of stability boundaries (D-decomposition): the boundary in parameter space is the image of the unit circle: solve p(e^(jw), k)=0 for k real or complex; plot the curve, count roots inside by the Neimark-Sacker type parametrised crossing; cost one 1D sweep for each parameter.
Certified stability by interval arithmetic: apply the Jury inequalities with interval coefficients; any interval containing zero for a leading determinant means no verdict; for exact coefficient families the result is a proof; cost O(n^2) interval operations.

Spectral Estimation And Contour Evaluation With Chirp And Goertzel Methods:
Goertzel recursion: s[n] = x[n] + 2 cos(w) s[n-1] - s[n-2], one-point DFT at w after N samples X(e^jw) = s[N-1] - e^(-jw) s[N-2]; cost N real multiplies per frequency versus N log N for the full FFT, wins when fewer than about log2 N frequencies are needed.
Goertzel stability: the double pole on the unit circle makes the recursion marginally stable; the rounding error grows like N^(3/2) u in the worst case (linear plus the resonance gain); the second-order recursion at w near 0 or pi suffers cancellation and the Reinsch (modified Goertzel) form removes it (reduces the error to O(N u)); use extended accumulators for N>1e5.
Sliding DFT and generalised Goertzel on non-integer frequencies: X_k[n+1] = e^(j w_k) (X_k[n] + x[n+N] - x[n]) updates one bin in O(1) per sample; error accumulates linearly with the number of updates, so reset or damp with a factor r<1 (r^N sets the memory); the damped version corresponds to evaluation on circle radius r.
Chirp-z transform evaluation: X(z_k) = sum x[n] A^(-n) W^(nk) with z_k = A W^(-k); Bluestein identity nk = (n^2 + k^2 - (k-n)^2)/2 turns it into one convolution computed by FFT of size L >= N + M - 1 (power of two or fast size); cost three FFTs; arcs of angle wide as 2 pi evaluate at any spacing; accuracy O(u log L) relative to the peak magnitude.
Chirp-z accuracy failure modes: W^(n^2/2) with large n loses angle accuracy because n^2 u rad is lost: compute the phase as pi (n^2 mod 2 M)/M in integers first to avoid error growth, the error then stays O(u) (standard practice, checked in principle); |W|>1 chirp magnification gives the dynamic range loss of |W|^(N^2/2).
Zoom FFT on a band: to evaluate X on [w_1,w_2] with M points one can either decimate by modulation plus low-pass plus decimation (cost O(N log N)) or use the chirp-z; chirp-z is exact on the band; the zoom by decimation has an alias floor set by the low-pass stop band.
Contour evaluation of X at points on the arc for root finding: the zeros of a polynomial in z that lie near a circle can be located by sampling log|p| and arg p on the circle with the chirp-z and refining with Newton; cost O(n log n) per arc; used to locate poles near the unit circle.
Pole location by a spiral chirp sampling: choosing r_k = r_0 g^k a spiral with growth g crossing the ROC boundary reveals the divergence of the sum at the boundary as a sharp growth in |X|; the pole radius is the radius where |X| doubles within 1 percent step; accuracy O(step).
Spectral estimation lines by periodogram versus parametric methods: the periodogram variance is the spectrum squared and does not decrease with N (inconsistent); Welch averaging of K segments reduces variance by K and costs K FFTs of size N/K; frequency resolution loss factor K; use a multitaper (Slepian, K=2NW-1 tapers) for a bias-variance optimum.
Parametric Yule-Walker AR spectrum: solve the Toeplitz Yule-Walker system of order p by Levinson (O(p^2)), spectrum sigma^2/|A(e^jw)|^2; biased for sharp peaks with short data; Burg's method estimates reflection coefficients directly from data (min forward/backward error), always stable (|k|<1) and has better resolution for short records; cost O(N p).
Capon and MUSIC pseudospectra: MUSIC uses the noise subspace of the covariance matrix, peak location accuracy beyond the Fourier resolution for sinusoids in white noise, cost O(L^3) for the eigen-decomposition; fails (merged peaks) when sinusoids are closer than about 2 pi/N or when noise is coloured.
Spectral leakage and bias: sidelobe fall-off of the window sets the dynamic range; the Hann window decays 18 dB per octave with first sidelobe -31 dB, Blackman-Harris -92 dB, Dolph-Chebyshev with chosen constant sidelobe; resolution (3 dB main lobe) 0.89 to 1.9 bins; choose window by the amplitude ratio of the strongest and weakest component.

Multidimensional Z Transform Fallbacks:
Separable evaluation: for X(z1,z2) = sum x[n1,n2] z1^(-n1) z2^(-n2) evaluate along n1 by Horner or FFT for every n2 then along n2; cost O(N1 N2 (log N1 + log N2)) with FFT versus O(N1^2 N2^2) direct; exact for any array x.
Multidimensional ROC and stability: the ROC is a log-convex Reinhardt domain; stability (BIBO) requires the unit torus inside it; for first-quadrant sequences it is B(z1,z2)=0 free over the closed torus and also on the closed polydisc |z1|>=1, |z2|>=1 (Huang, Shanks et al.).
Two-dimensional stability test (Huang-Anderson-Jury): B(z1,z2) has no zeros in the closed exterior polydisc iff (1) B(z1,infinity) has no zeros with |z1|>=1 and (2) B(z1,z2) has no zeros with |z1|>=1 for every |z2|=1; the practical test counts, on a fine grid of z2 on the unit circle, the roots in z1 outside the disc; reliable only to the grid resolution (failure when the zero set approaches the torus tangentially).
Fast 2D stability tests by Schur-Cohn with polynomial entries: replace scalar Schur-Cohn by the Schur-Cohn matrix in z2 evaluated by Sturm sequence on the real trigonometric polynomial det over the unit circle; exact in integers, cost O(n^6) naive but about O(n^4) with Bezoutian reuse.
Two-dimensional Pade and rational fitting: Chisholm and Levin approximants use the product Pade and fit by nonlinear least squares; approximants of the total-degree type need exponentially many coefficients in dimension d (curse of dimensionality) and are used up to d=3.
Tensor-train and low-rank separable approximation of a multidimensional Z sum: X(z1,z2,z3) is approximated by a sum over r=1 to R of products of one-variable functions X_i^r(z_i), with TT rank R by SVD on unfoldings, storage O(d N R^2), evaluation cost O(d N R^2); good when x has fast decaying singular values (smooth sequences); fails for local singularities.
Multidimensional Cauchy inversion by FFT: d-dimensional DFT on tori of radii r_i with aliasing term sum over (m not 0) x[n+M m] r^(-M m); error product of per-axis geometric factors, cost O(M^d d log M); choose each r_i inside its own ROC projection.
Multidimensional recursion and wavefront causality: for a two-dimensional recursive filter the output is computed in raster scan if the support is a quadrant, in a wedge or half-plane for the others (non-symmetric half-plane filters); the nonsymmetric half-plane order permits a causal recursion with stable computation and is less restricted than the quadrant.
McClellan transformation: maps a 1D zero-phase filter H(cos w) to 2D by substituting cos w -> sum_(m,n) t[m,n] cos(m w1) cos(n w2); preserves the equiripple property; cost per output sample equals the number of terms in the Chebyshev expansion times the transformation kernel size, typically 9 for the 3x3 kernel.
Spectral factorisation in 2D: no finite-order polynomial factorisation exists in general (Bernstein, a 2D polynomial is generically irreducible); approximate with cepstral factorisation on quarter planes, aliasing error geometric in the FFT size; the exact finite factorisation exists only for separable cases.

Validation Anchors, Cost Laws And Software-Independent Standard Routines (Z Transform):
Anchor - geometric sequence: x[n]=0.9^n, n>=0 gives X=1/(1-0.9/z); truncation at N=100 and z=1 leaves a tail 0.9^100/0.1 = 2.66e-4 (checked by formula); use as the first diagnostic of any truncated evaluator.
Anchor - aliasing by FFT inversion: for X=1/((1-0.5/z)(1-0.9/z)), N=16 samples, r=1, x[5] error 0.302 with predicted leading alias 0.246, N=32 error 0.047 versus 0.0456, N=16 r=1.2 error 0.01345 versus 0.01332 (all checked in pure Python).
Anchor - bilinear warping: at w_d T = 2 the analogue prewarp w_a T = 2 tan(1) = 3.115 (checked), which is 55.7 percent more than the digital value, and the compression of an analogue band of 0 to infinity into 0 to pi is exact.
Anchor - Prony recovery: samples of 2 (0.9)^n + (0.5)^n for n=0..7 give the recurrence poles 0.9 and 0.5 within 5e-14 (checked), and 1e-2 Gaussian noise moves the smaller pole by 0.8 percent (checked).
Anchor - Jury versus roots: the quadratic z^2 + a1 z + a2 is stable iff |a2|<1 and |a1|<1+a2; checked on all grid points a1,a2 in [-3,3] step 0.1 with zero disagreement against root moduli (points with a root modulus within 1e-9 of 1 excluded).
Anchor - unstable forward recursion: x[n+1]=2.5 x[n]-x[n-1] with x[0]=1, x[1]=0.5 has the exact solution 0.5^n but a 1e-12 perturbation of x[1] grows to 1.47 at n=40 (checked), the dominant root 2 amplifies by 2^n.
Cost law summary for Z evaluation: Horner O(N M), Goertzel O(N) per frequency, FFT O(M log M) on a circle, chirp-z O((N+M) log(N+M)) on an arc, Prony O(N p^2), matrix pencil and ESPRIT O(N L^2), Pade O(M^2) by Levinson, vector fitting O(K p^2) per iteration, AAA O(M m^3), Jury O(n^2), Lyapunov O(n^3).
Standard routine - Levinson-Durbin: order recursion for Toeplitz systems; each step computes k_m = -(r[m] + sum a_j r[m-j])/E_(m-1) and E_m = E_(m-1)(1-k_m^2); O(p^2) flops; stable in the sense of the Cybenko analysis when the matrix is well conditioned, loses digits like cond(T) otherwise.
Standard routine - companion-matrix root finder: balanced Hessenberg QR on the companion matrix gives all roots at O(n^3) cost with backward error O(u ||p||); for a polynomial with coefficient range above 1e10 first scale z by the geometric mean of the extreme roots, estimated by the Newton polygon.
Standard routine - Parks-McClellan (Remez exchange) and least squares FIR design: referenced to the digital-filter-design part of the Z catalog by name; the Z fallback selects it when the specified magnitude has no rational form; error equiripple, order estimate N ~ (-10 log10(d1 d2) - 13)/(14.6 df) (Kaiser formula, standard, unchecked).
Known failure - unit-circle evaluation of a pole outside: when the true ROC excludes the unit circle the truncated unit-circle sum diverges or oscillates with a 1/r^N growth; the symptom is a partial sum growing geometrically with N; the cure is the shift to r inside the ROC.
Known failure - high-order direct-form IIR: the pole sensitivity law above makes a 10th order narrow-band filter in double precision give pole errors of 1e-3 or worse and instability; the cure is cascaded second-order sections computed by the factorisation of poles in extended precision.
Known failure - Pade of noisy data: the denominator of a [L/M] Pade of noisy samples shows Froissart pairs and spurious poles inside the disc; the signature is poles whose residues are below the noise level; the cure is SVD regularisation or total least squares.
Known failure - bilinear map at high frequency: a sharp analogue peak at w_a with w_a T>3 is warped into a digital peak at 2 arctan(w_a T/2)/T < pi/T so that fine details are compressed and the quality factor changes; the cure is prewarping at the peak or oversampling by 2 to 4.
Known failure - chirp-z phase loss: using W^(n^2/2) in floating point with n up to 1e6 loses 12 digits of phase; the cure is exact integer reduction of n^2 modulo 2M before forming the angle.
Known failure - Jury on near-unstable polynomials: when the leading Jury row element has a magnitude within rounding error of the last element the verdict is not reliable; cross-check with the Schur-Cohn reflection coefficients and with pseudospectra (rho_eps with eps = u ||p||).

Z Cross References And Sibling Catalog Pointers:
Z solution of recurrences and difference equations: see the difference-equations catalog under adv-math-calc/discrete/calculus/difference-equations (Z-transform solution of linear recurrences, characteristic roots, forced response) and the discrete-summation catalog; not duplicated here.
DTFT, sampling and DFT fallbacks: see the dtft-and-sampling, dft-transforms and fft-algorithms catalogs under adv-math-calc/discrete/transformations (periodised spectra, leakage, zero-padding, Bluestein and Rader prime-length FFT, sliding DFT); this part adds only the Z-plane contour aspects.
Discrete Laplace transform relation: see the discrete-laplace-transforms catalog; the map z=e^(sT) used in sampled-data design above is stated there as an identity.
Laplace-domain fallbacks: for inverse of sampled analogue systems and Pade, Krylov or sum-of-exponentials fits in the s-plane see the Laplace fallback part; this part concerns the z-plane analogues only.
Generating-function asymptotics: Darboux, singularity analysis and saddle-point estimates for the coefficients of a series in 1/z are in the discrete limits-and-asymptotics catalog and the inverse-Z fallback part; this part concerns evaluation and stability, not coefficient asymptotics.
Functional approximation pointers: polynomial, rational (Remez, Pade), spline and neural approximants of the underlying function are in the functional-approx catalog under adv-math-calc/math/functional-approx; entries here only state how to use them on Z-plane data.
