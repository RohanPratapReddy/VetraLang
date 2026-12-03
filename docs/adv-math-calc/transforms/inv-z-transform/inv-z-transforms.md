Convention: Contour Inversion Z**(-1){X(z)}[n] = x[n] = (1/(2*pi*i)) * oint_C X(z) * z**(n - 1) dz, where C is a counterclockwise closed contour inside the annular ROC r_1 < |z| < r_2 enclosing the origin. ROC |z| > R gives a causal (right-sided) sequence; ROC |z| < R gives an anti-causal (left-sided) sequence.

Linearity: Z**(-1){a*X(z) + b*Y(z)}[n] -> a*x[n] + b*y[n]
Contour Integral Inversion: Z**(-1){X(z)}[n] -> (1/(2*pi*i)) * oint_C X(z) * z**(n - 1) dz (C inside ROC)
Cauchy Residue Inversion (n >= 0): Z**(-1){X(z)}[n] -> sum_(z_k inside C) Res(X(z) * z**(n - 1), z = z_k)
Cauchy Residue Inversion (n < 0, outside poles): Z**(-1){X(z)}[n] -> -sum_(z_k outside C) Res(X(z) * z**(n - 1), z = z_k)
Power Series / Laurent Expansion: X(z) = sum_(n=-inf..inf) x[n] * z**(-n) on ROC -> coefficient of z**(-n) is x[n]
Time Shift (Delay): Z**(-1){z**(-k) * X(z)}[n] -> x[n - k]
z-Scaling (Exponential Modulation): Z**(-1){X(z / a)}[n] -> a**n * x[n]
z-Reversal (Time Reversal): Z**(-1){X(1 / z)}[n] -> x[-n]
z-Differentiation: Z**(-1){-z * dX(z)/dz}[n] -> n * x[n]
z-Product (Time Convolution): Z**(-1){X(z) * Y(z)}[n] -> (x * y)[n] = sum_(k=-inf..inf) x[k] * y[n - k]
Partial Fractions (Simple Pole, causal |z| > |a|): Z**(-1){A / (1 - a*z**(-1))}[n] -> A * a**n * u[n]
Partial Fractions (Simple Pole, anti-causal |z| < |a|): Z**(-1){A / (1 - a*z**(-1))}[n] -> -A * a**n * u[-n - 1]
Partial Fractions (Repeated Pole order k, |z| > |a|): Z**(-1){A / (1 - a*z**(-1))**k}[n] -> A * C(n + k - 1, k - 1) * a**n * u[n]
Partial Fractions (Complex Conjugate Poles, |z| > r): Z**(-1){(1 - r*cos(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2))}[n] -> r**n * cos(w0*n) * u[n]
Partial Fractions (Complex Conjugate Sine, |z| > r): Z**(-1){(r*sin(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2))}[n] -> r**n * sin(w0*n) * u[n]
Improper Rational (long division): polynomial part sum_(k=0..M) b_k*z**(-k) -> sum_(k=0..M) b_k * delta[n - k]
DTFT Inversion Specialization (|z|=1 in ROC): x[n] -> (1/(2*pi)) * integral(-pi..pi) X(e**(i*w)) * e**(i*w*n) dw


Inverse Z-Transforms Table:

| expression X(z) (with ROC) | inverse z-transform x[n] |
|----------------------------|--------------------------|
| **Impulses, steps, powers, and poles** | |
| 1 | delta[n] |
| z**(-k) (k >= 0) | delta[n - k] |
| z**k (k > 0) | delta[n + k] |
| 1 / (1 - z**(-1)) = z / (z - 1) (\|z\| > 1) | u[n] |
| 1 / (1 - z**(-1)) (\|z\| < 1) | -u[-n - 1] |
| (1 - z**(-N)) / (1 - z**(-1)) | u[n] - u[n - N] (rectangular pulse 0..N-1) |
| z**(-1) / (1 - z**(-1))**2 = z / (z - 1)**2 (\|z\| > 1) | n * u[n] |
| z*(z + 1) / (z - 1)**3 (\|z\| > 1) | n**2 * u[n] |
| 1 / (1 - a*z**(-1)) = z / (z - a) (\|z\| > \|a\|) | a**n * u[n] |
| 1 / (1 - a*z**(-1)) (\|z\| < \|a\|) | -a**n * u[-n - 1] |
| a*z**(-1) / (1 - a*z**(-1))**2 = a*z / (z - a)**2 (\|z\| > \|a\|) | n * a**n * u[n] |
| 1 / (1 - a*z**(-1))**k (\|z\| > \|a\|) | C(n + k - 1, k - 1) * a**n * u[n] |
| (1 - a**2) / ((1 - a*z**(-1))*(1 - a*z)) (\|a\| < \|z\| < 1/\|a\|) | a**\|n\| |
| **Exponentials, logarithms, and trig** | |
| e**(a / z) (\|z\| > 0) | a**n / n! * u[n] |
| -ln(1 - z**(-1)) = ln(z / (z - 1)) (\|z\| > 1) | 1 / n * u[n - 1] |
| ln(z / (z - a)) (\|z\| > \|a\|) | a**n / n * u[n - 1] |
| (1 - cos(w0)*z**(-1)) / (1 - 2*cos(w0)*z**(-1) + z**(-2)) (\|z\| > 1) | cos(w0*n) * u[n] |
| sin(w0)*z**(-1) / (1 - 2*cos(w0)*z**(-1) + z**(-2)) (\|z\| > 1) | sin(w0*n) * u[n] |
| (1 - r*cos(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)) (\|z\| > \|r\|) | r**n * cos(w0*n) * u[n] |
| r*sin(w0)*z**(-1) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)) (\|z\| > \|r\|) | r**n * sin(w0*n) * u[n] |
| **Matrix, Generating Function, and Special Sequences** | |
| z * (z*I - A)**(-1) (\|z\| > rho(A)) | A**n * u[n] (matrix power) |
| C * (z*I - A)**(-1) * B + D | C * A**(n-1) * B * u[n - 1] + D * delta[n] (LTI impulse response) |
| z / (z**2 - z - 1) (\|z\| > phi) | F_n * u[n] (Fibonacci) |
| e**((a/2)*(z + 1/z)) (\|z\| > 0) | I_n(a) (Modified Bessel) |
| (1 + z**(-1))**N | C(N, n) * u[n] |

==================== INVERTED Z-TRANSFORM CATALOG COVERAGE ====================

Every X(z) -> x[n] pair inverted verbatim from z-transforms.md (including rational, PGF, Sentinel sampled activations, FIR/IIR, and ARMA/Kalman).

Inverted Catalog Pairs (from z-transforms.md):

| expression X(z) | inverse z-transform x[n] |
|-----------------|--------------------------|
| 1, all z in C | delta[n] |
| z**(-k), \|z\| > 0 | delta[n - k] (k >= 0) |
| z**k, \|z\| < inf | delta[n + k] (k > 0) |
| 1 / (1 - z**(-1)) = z / (z - 1), \|z\| > 1 | u[n] (unit step, n >= 0) |
| 1 / (1 - z**(-1)), \|z\| < 1 | -u[-n - 1] (anti-causal step) |
| (1 - z**(-N)) / (1 - z**(-1)), \|z\| > 0 | u[n] - u[n - N] (rectangular pulse 0..N-1) |
| z**(-1) / (1 - z**(-1))**2 = z / (z - 1)**2, \|z\| > 1 | n * u[n] (unit ramp) |
| z*(z + 1) / (z - 1)**3, \|z\| > 1 | n**2 * u[n] |
| (-z * d/dz)**k (z / (z - 1)), \|z\| > 1 | n**k * u[n] |
| 1 / (1 - a*z**(-1))**k = z**k / (z - a)**k, \|z\| > \|a\| | C(n + k - 1, k - 1) * a**n * u[n] |
| (1 + z**(-1))**N, \|z\| > 0 | C(N, n) * u[n] |
| 1 / (1 - a*z**(-1)) = z / (z - a), \|z\| > \|a\| | a**n * u[n] |
| 1 / (1 - a*z**(-1)), \|z\| < \|a\| | -a**n * u[-n - 1] |
| a*z**(-1) / (1 - a*z**(-1))**2 = a*z / (z - a)**2, \|z\| > \|a\| | n * a**n * u[n] |
| (1 - a**2) / ((1 - a*z**(-1))*(1 - a*z)), \|a\| < \|z\| < 1/\|a\| | a**\|n\| (\|a\| < 1) |
| e**(a / z), \|z\| > 0 | a**n / n! * u[n] |
| -ln(1 - z**(-1)) = ln(z / (z - 1)), \|z\| > 1 | 1 / n * u[n - 1] |
| ln(z / (z - a)), \|z\| > \|a\| | a**n / n * u[n - 1] |
| -ln(1 - z**(-1)) / (1 - z**(-1)), \|z\| > 1 | H_n * u[n - 1] (harmonic numbers) |
| (1 - cos(w0)*z**(-1)) / (1 - 2*cos(w0)*z**(-1) + z**(-2)), \|z\| > 1 | cos(w0*n) * u[n] |
| sin(w0)*z**(-1) / (1 - 2*cos(w0)*z**(-1) + z**(-2)), \|z\| > 1 | sin(w0*n) * u[n] |
| (1 - r*cos(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)), \|z\| > \|r\| | r**n * cos(w0*n) * u[n] |
| r*sin(w0)*z**(-1) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)), \|z\| > \|r\| | r**n * sin(w0*n) * u[n] |
| (1 - cosh(a)*z**(-1)) / (1 - 2*cosh(a)*z**(-1) + z**(-2)), \|z\| > e**(\|a\|) | cosh(a*n) * u[n] |
| sinh(a)*z**(-1) / (1 - 2*cosh(a)*z**(-1) + z**(-2)), \|z\| > e**(\|a\|) | sinh(a*n) * u[n] |
| z / (z**2 - z - 1), \|z\| > (1 + sqrt(5))/2 | F_n * u[n] (Fibonacci) |
| (1 - sqrt(1 - 4/z)) / (2/z), \|z\| > 4 | C_n * u[n] (Catalan numbers) |
| z / sqrt(z**2 - 2*x*z + 1), \|z\| > 1 | P_n(x) * u[n] (Legendre) |
| z*(z - x) / (z**2 - 2*x*z + 1), \|z\| > 1 | T_n(x) * u[n] (Chebyshev 1st kind) |
| z**2 / (z**2 - 2*x*z + 1), \|z\| > 1 | U_n(x) * u[n] (Chebyshev 2nd kind) |
| (z / (z - 1)) * e**(-x / (z - 1)), \|z\| > 1 | L_n(x) * u[n] (Laguerre) |
| e**((a/2)*(z + 1/z)), \|z\| > 0 | I_n(a) (Modified Bessel, bilateral) |
| e**(lambda * (z**(-1) - 1)), \|z\| > 0 | Poisson(lambda) PMF (z -> 1/z for PGF) |
| (1 - p + p*z**(-1))**N, \|z\| > 0 | Binomial(N, p) PMF |
| p*z**(-1) / (1 - (1 - p)*z**(-1)), \|z\| > 1 - p | Geometric(p) PMF (support >= 1) |
| (p / (1 - (1 - p)*z**(-1)))**r, \|z\| > 1 - p | NegativeBinomial(r, p) PMF |
| T * z / (z - 1)**2, \|z\| > 1 | ReLU(n*T) * u[n] |
| z * (z*I - A)**(-1), \|z\| > rho(A) | A**n * u[n] (matrix) |
| z / (z + 1), \|z\| > 1 | (-1)**n * u[n] |
| -z / (z + 1)**2, \|z\| > 1 | n * (-1)**n * u[n] |
| z / ((z - a)*(z - b)), \|z\| > max(\|a\|, \|b\|) | (a**n - b**n) / (a - b) * u[n] |
| z**2 / (z**2 + 1), \|z\| > 1 | cos(pi*n/2) * u[n] |
| z / (z**2 + 1), \|z\| > 1 | sin(pi*n/2) * u[n] |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ReLU | ReLU (=ReLUActivation): max(0,z); z=ai*x+bi |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ELU | ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SLU | SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ReSP | ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PReNU | PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for NLReLU | NLReLU: log(a*max(0,z)+1); z=ai*x+bi |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SineReLU | SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for MinSin | MinSin: sin(z) if z>=0 else z; z=ai*x+bi |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for VLU | VLU: max(0,z)+a*sin(b*z); z=ai*x+bi |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for SoftModT | SoftModT: z*tanh(z/a); z=ai*x+bi |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for SigLU | SigLU: z if z>=0 else tanh(z); z=ai*x+bi |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SaRa | SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for REU | REU: z if z>=0 else a*z*exp(z); z=ai*x+bi |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ADA | ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LADA | LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for OAF | OAF: max(0,z)+z*sigma(z); z=ai*x+bi |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FlattedTSwish | FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePU | RePU: z**p if z>=0 else 0; z=ai*x+bi |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogLU | LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for Sigmoid | Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GainSigmoidActivation | GainSigmoidActivation: gain/(1+alpha*exp(-beta*x)) |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for Tanh | Tanh / TanhActivation: gain*tanh(a*x+b) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ArcTanActivation | ArcTanActivation: gain*atan(a*x+b) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SigmoidAlgebraic | SigmoidAlgebraic: sigma(t) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TripleStateSigmoidActivation | TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SRSActivation | SRSActivation: x/(x/a+exp(-x/b)) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SCActivation | SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HexpoActivation | HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SincSigmoid | SincSigmoid: sin(sigma(x))/sigma(x) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SigmoidGumbelActivation | SigmoidGumbelActivation: sigma(x)*exp(-exp(-x)) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for NewSigmoidActivation | NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x)) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RootASigmoidActivation | RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x))) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogLogActivation | LogLogActivation / Gompertz: exp(-exp(-x)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CLogLogActivation | CLogLogActivation: 1-exp(-exp(-x)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CLogLogMActivation | CLogLogMActivation: 1-sc*exp(-pw*exp(-x)) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SechSigActivation | SechSigActivation: (x+1/cosh(x))*sigma(x) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PSechSigActivation | PSechSigActivation: (x+a/cosh(x+a))*sigma(x) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TanhSigActivation | TanhSigActivation: (x+tanh(x))*sigma(x) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PTanhSigActivation | PTanhSigActivation: (x+a*tanh(x+a))*sigma(x) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MSAF | MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RootSigActivation | RootSigActivation: a*x/(1+sqrt(1+(a*x)**2)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for VariantRootSigActivation | VariantRootSigActivation: x/(abs(x)+a) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for StretchedExponential | StretchedExponential: exp(-abs(x)**beta) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for BetaSoftplus | BetaSoftplus: log(1+exp(bb*x))/bb |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for AlgebraicSigmoid | AlgebraicSigmoid: x/sqrt(1+x**2) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for S3 | S3: sigma(x) if x<0 else x/(1+abs(x)) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for S4 | S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SILU | SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GainSILUActivation | GainSILUActivation: x*gain/(1+alpha*exp(-beta*x)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GELU | GELU / GELUActivation (erf): x*Phi(u) |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for GELUActivation | GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3))) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GELUActivation | GELUActivation (sigmoid approx): x*sigma(1.702*x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SGELUActivation | SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2))) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CaLUActivation | CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LaLUActivation | LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CoLUActivation | CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TripleStateSwishActivation | TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GeneralizedSwishActivation | GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ExponentialSwishActivation | ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for DerivativeSigmoidActivation | DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GiSHActivation | GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for LogishActivation | LogishActivation: z*log(1+sigma(z)); z=a*x+b |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogLogishActivation | LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ExpExpishActivation | ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SelfArctanActivation | SelfArctanActivation: z*atan(z); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PLogishActivation | PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for PhishActivation | PhishActivation: z*tanh(z*Phi(z)); z=a*x+b |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SuishActivation | SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for TSReLUActivation | TSReLUActivation: z*tanh(sigma(z)); z=a*x+b |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for TBSReLUActivation | TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for LogSigmoidActivation | LogSigmoidActivation: log(sigma(z)); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for dSiLUActivation | dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for DoubleSiLUActivation | DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MSiLUActivation | MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TSiLUActivation | TSiLUActivation: tanh(z*sigma(z)); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ASiLUActivation | ASiLUActivation: atan(z*sigma(z)); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SwATActivation | SwATActivation: z*sigma(atan(z)); z=a*x+b |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for RSechActivation | RSechActivation: z/cosh(z); z=a*x+b |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for LiSHTActivation | LiSHTActivation: z*tanh(z); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SoftPlusActivation | SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SmishActivation | SmishActivation: a*zz*tanh(log(1+sigma(b*zz))) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MishActivation | MishActivation: z*tanh(log(1+exp(z))); z=a*x+b |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhExpActivation | TanhExpActivation: z*tanh(exp(z)); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SerfActivation | SerfActivation: z*erf(log(1+exp(z))); z=a*x+b |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EANAFActivation | EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SinSigActivation | SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SiELUActivation | SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MaxSig | MaxSig: max(x, sigma(x)) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ThLU | ThLU: x if x >= 0 else tanh(x/2) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for DiffELU | DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SELU | SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326 |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RSigELU | RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1 |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RSigELUD | RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1 |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for HardReLUE | HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1 |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ELiSH | ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HardELiSH | HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for LSReLU | LSReLU: x/(1+\|x\|) for x <= 0; x for 0 < x < b; log(a*x+1) + \|log(a*b+1) - b\| for x >= b |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for EACU | EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \|a\|**x)) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for LReLU | LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0 |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for IpLU | IpLU: x for x >= 0 else 1/(1+\|x\|**a) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PoLU | PoLU: x for x >= 0 else (1-x)**(-a) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftmaxActivation | SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for BetaSoftmaxActivation | BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftMax2d | SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftMin | SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogSumExp | LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Sparsemax | Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\|S\|, S = {i: 1 + k*x_(k) > sum_{j<=k} x_(j)} |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Entmax1_5 | Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1 |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EntmaxBisect | EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SQMAX | SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SoftPlus | SoftPlus: ln(1 + e**x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Exponential | Exponential: e**(-x) |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ETanh | ETanh: a*e**x*tanh(x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Symexp | Symexp: sign(x)*(e**\|x\| - 1) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LAF | LAF: 1 + sign(x)*ln(\|x\|) |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for LogCosh | LogCosh: ln(cosh(x)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GudermannianFunction | GudermannianFunction: (2/pi)*atan(sinh(x)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Arctid | Arctid: atan(x)**2 - x |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CombHSine | CombHSine: sinh(a*x) + asinh(a*x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ModifiedArcSinh | ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\|x\|) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HyperSinh | HyperSinh: sinh(x)/3 for x > 0 else x**3/4 |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for HcLSH | HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for HybridReLUSigmoid | HybridReLUSigmoid: relu(x) + x*sigma(x) |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for Snake | Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SBAF | SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PUAF | PUAF: \|x\|**a for x > c; \|x\|**a*g(x) for -c <= x <= c, g = (c+x)**b/((c+x)**b + (c-x)**b); 0 for x < -c |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ArandaOrdaz | ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PMAF | PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PRBF | PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \|x\| > a else exp(-(x/b)**2) |
| rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for Polyexp | Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Wave | Wave: (1 - x**2)*e**(-a*x**2) |
| rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for NCU | NCU: x - x**3 |
| rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for SPOCU | SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3 |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Probit | Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Logit | Logit: ln(x/(1-x)) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SmoothHardTanh | SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for NIPUNA | NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0 |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for Sinc | Sinc: sin(pi*x)/(pi*x), f(0)=1 |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for MexicanHatTanh | MexicanHatTanh: tanh(x)*cos(omega*x) |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for WaveletActivation | WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for UniversalQuantumActivation | UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u} |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MultiQuadratic | MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e] |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for InverseMultiQuadratic | InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e] |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ChaoticActivations | ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1) |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ChaoticActivations | ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim) |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ChaoticActivations | ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim) |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ECTR | ECTR: mode regular: max(tanh(ln(\|x\|+eps)), relu(x)) = x for x > 0; (x**2-1)/(x**2+1) for x < -1; 0 for -1 <= x <= 0; mode lstm: a*(tanh(x**2) + relu(x)) |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for KDAC | KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for kWTA | kWTA: x_i if i in topk(x, k, dim) else 0 |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for VBAF | VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for VAFSplineInterpolationAF | VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for DY_ReLU | DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RandNNAcT | RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \|\|x-b\|\|_2 over dim (keepdim); step: y = 1[a*x+b<=0]; mod: y = sqrt(r**2 + b**2), r = \|\|x-a\|\|_2 |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for KernelAcT | KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for EIS_General | EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for EIS1 | EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for EIS2 | EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EIS3 | EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6) |
| fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalAdaptiveAF | FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalSoftPlus | FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z)) |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for FractionalTanh | FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalSILU1 | FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalSILU2 | FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z) |
| fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalGELU1 | FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2))) |
| fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalGELU2 | FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z) |
| fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalELU | FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalALU | FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FractionalReLU | FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FractionalLReLU | FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5 |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FractionalPReLU | FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5 |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ApproxFractionalALU | ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for LAAF | LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for NeuronAdaptiveAF | NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SpecialNAF | SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MTLU | MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for CPN | CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for Variant_CPN | Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LuTU | LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for Variant_LuTU | Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Maxout | Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Maxout_ | Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ABU | ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MoGU_ | MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MinMaxABU | MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TCA | TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TCAv2 | TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for APAF | APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GABU | GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for DeepKroneckerNN | DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for RowdyAF | RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SLAF | SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i |
| rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for ChPAF | ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i |
| rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for LPAF | LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i |
| rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for HPAF | HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MoGU | MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for FourierSeries | FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PAU | PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SafePAU | SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RPAU | RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ERA | ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator) |
| rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for OPAU | OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SafeOPAU | SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ARBF | ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PGELU | PGELU: y = x*Phi(x/a), per-element a |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GEU | GEU: y = Phi(x/a), per-element a (Gaussian error unit) |
| fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for SGT | SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for MeLU | MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for APLU | APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for APALU | APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SPLASH | SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for MBA | MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SIAF | SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SplineInterpolationAF | SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TruG | TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ARiA | ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params |
| fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for MWF | MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ExpCos | ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered) |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for AdaptiveGabor | AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for IterativeRefractoryReLU | IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for RefractoryReLU | RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for OGAB | OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for RationalTanh5_4 | RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for AdACT | AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for MetaACON | MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16 |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for PReLU | PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FunPReLU | FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SAU | SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SMU | SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2 |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ErfReLU | ErfReLU: x if x>=0 else a*erf(x) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RMAF | RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for PVLU | PVLU: relu(x) + a*sin(b*x) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for HexaReLU | HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for NParameterSplineReLU | NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftExponential | SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PDELU | PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EDELU | EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for PELU | PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for AdaptiveCombinationReLU | AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePSKU | RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePSHU | RePSHU: 2*x - RePSKU(x) if x>=b else 0 |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePSU | RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PFPLUS | PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ReLTanh | ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5] |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for BLU | BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ReBLU | ReBLU: BLU(x) if x>0 else 0 |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for AOAF | AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for DReLU | DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ChaoticReLU | ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for AELU | AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for SAVEInspiredSin | SAVEInspiredSin: a*sin(b*x+c) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SAVEInspiredExp | SAVEInspiredExp: a*e**(b*x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SAVEInspiredPow | SAVEInspiredPow: a*x**(1-b) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredPowReLU | SAVEInspiredPowReLU: a*relu(x)**b |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SAVEInspiredExpSig | SAVEInspiredExpSig: e**x/(1+e**(-a*x)) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredLinDiv | SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d)) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredFuncReLU | SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredReluFunc | SAVEInspiredReluFunc: relu(f_1(x)*f_2(x)) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for AdaptiveSigmoid | AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2 |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ASSF | ASSF: sigma(a*x) |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhSoft | TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TanhSoft1 | TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1 |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhSoft2 | TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8 |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhSoft3 | TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1 |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PSF | PSF: sigma(x)**m |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GRA | GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8 |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TunedSoftmax | TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LNORM | LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GLSoftmax | GLSoftmax: softmax(LNORM(x)) over dim |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PNORM | PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GPSoftmax | GPSoftmax: softmax(PNORM(x)) over dim |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for FunctionalSoftMax | FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MSRF | MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for StepPlus | StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for BipolarPlus | BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SReLUPlus | SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TSAFPlus | TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HardShrinkPlus | HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MeLUPlus | MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ELUPlus | ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SignReLU | SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SignReLUPlus | SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MishPlus | MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for AdaptiveSwish | AdaptiveSwish: x*sigma(a*x) (uses ASSF) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ACON_B | ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ACORN_C | ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PATS | PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for AQuLU | AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SinLU | SinLU: (x + a*sin(b*x))*sigma(x) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ErfAct | ErfAct: x*erf(a*e**(b*x)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PSerf | PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Swim | Swim: 0.5*x*(1 + a*x/sqrt(1+x**2)) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexActivation | ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ModReLU | ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for zReLU | zReLU: z if 0<=arg(z)<=pi/2 else 0 |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexSigmoid | ComplexSigmoid: 1/(1+e**(-z)) (holomorphic) |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ComplexTanh | ComplexTanh: sinh(z)/cosh(z) (holomorphic) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexSiLU | ComplexSiLU: z*sigma(z) (holomorphic) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexSoftplus | ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexMish | ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus) |
| sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ComplexGELU | ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexSoftsign | ComplexSoftsign: z/(1+abs(z)) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexGLU | ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexLogSigmoid | ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log) |
| rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ComplexSinc | ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexSoftmax | ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexLogSoftmax | ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexCustomStringActivationLayer | ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ConvolutionActivation | ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GatedLinearUnits | GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GLUActivation | GLUActivation: f1(x1)*f2(x2) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GTUActivation | GTUActivation: tanh(x1)*sigma(x2) |
| sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ReGLUActivation | ReGLUActivation: x1*relu(x2) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GEGLUActivation | GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SwiGLUActivation | SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EGLUActivation | EGLUActivation: x1*e**(-x2**2) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LiGLUActivation | LiGLUActivation: x1*x2 (bilinear) |
| sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SEGLUActivation | SEGLUActivation: sigma(x1)*e**(x2) |
| sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CustomStringActivationLayer | CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k |
| sum_(k=0..M) b_k * z**(-k) | FIR polynomial sum_(k=0..M) b_k * delta[n - k] |
| B(z) / A(z) = (sum b_k z**(-k)) / (1 + sum a_k z**(-k)) | IIR rational filter |
| C * (z*I - A)**(-1) * B + D | Discrete-time state-space (A, B, C, D) |
| symbol X(e**(i*w)) = sum a_k * e**(-i*k*w) (Z-transform on \|z\|=1) | Toeplitz operator T(a) |
| Theta(z) / Phi(z) | ARMA(p, q) innovation filter |
| S_yy(z) = sigma_e**2 * H(z) * H(1/z) | Kalman steady-state spectral factorization |


==================== EXTENDED INVERSE Z-TRANSFORM HANDBOOK: INVERSION METHODS, ROC FAMILIES, PAIRS, NUMERICS, ASYMPTOTICS, COMBINATORICS AND ESTIMATION ====================

Inversion Integral, Contour and Residue Methods (Extended):

Inversion Integral Over a Circle: x[n] = (1/(2*pi))*integral(-pi..pi) X(r*e**(i*theta))*(r*e**(i*theta))**n dtheta for any r inside the ROC (the circle |z| = r, positively oriented)
Why the Circle Must Lie in the ROC: X(z) is the Laurent series sum x[n]*z**(-n) only inside the annulus; the Cauchy integral formula for Laurent coefficients (1/(2*pi*i))*oint X(z)*z**(n - 1) dz returns x[n] only for contours inside it, and a different annulus returns a different sequence
Uniqueness Check by Orthogonality: (1/(2*pi*i))*oint z**(m - n - 1) dz = delta[m - n] on a circle around the origin, which is why termwise integration of the Laurent series isolates x[n]
Residue Theorem Form (Causal, ROC |z| > R): x[n] = sum over all poles p_k of X(z)*z**(n - 1) of Res_(z = p_k) [X(z)*z**(n - 1)] (all poles lie inside the contour, including those at z = 0 for n < 1)
Residue Theorem Form (Anti-Causal, ROC |z| < r): x[n] = -sum over all poles of X(z)*z**(n - 1) outside the contour (including a possible pole at z = inf) of Res[X(z)*z**(n - 1)]
Residue Theorem Form (Two-Sided Annulus): x[n] = sum over poles inside the contour of Res for n of both signs; equivalently minus the sum over poles outside the contour; the two sums agree because the total sum of residues (including z = inf) of a rational function is zero
Residue at a Simple Pole: Res_(z = p)[X(z)*z**(n - 1)] = lim_(z->p) (z - p)*X(z)*z**(n - 1) = p**(n - 1)*lim (z - p)*X(z)
Residue at a Pole of Order m: Res_(z = p)[X(z)*z**(n - 1)] = (1/(m - 1)!)*d**(m - 1)/dz**(m - 1) [(z - p)**m*X(z)*z**(n - 1)] at z = p
Pole at z = 0 of X(z)*z**(n - 1): the factor z**(n - 1) has a pole of order 1 - n at the origin for n <= 0 (order m + 1 - n if X(z) has a pole of order m there); its residue must be included for those n
Residue at z = 0 for Negative or Small n: for X(z) = P(z)/Q(z) analytic at 0, Res_(z = 0)[X(z)*z**(n - 1)] = (1/(-n)!)*d**(-n)X/dz**(-n)(0) when n <= 0 (the Taylor coefficient of X at z = 0)
Residue at z = inf: Res_(z = inf) f(z) = -Res_(w = 0) [f(1/w)/w**2]; for X(z)*z**(n - 1) with X(z) ~ c*z**m as z -> inf the residue at infinity is nonzero only when n - 1 + m >= -1
Sum of All Residues: for a rational function f(z), sum over finite poles of Res + Res_(z = inf) = 0, so an inversion can use whichever side has fewer poles
Choosing Inside Versus Outside Poles: the result can be computed either from the residues at the poles inside the contour or as minus the residues at those outside (including z = inf); pick the set with fewer or simpler poles
Causality From Residues: if X(z) is rational and proper (deg numerator <= deg denominator in z) with ROC \|z\| > R, then for n < 0 the function X(z)*z**(n - 1) = O(1/z**2) at infinity, the residues at all finite poles sum to zero, and x[n] = 0
First Nonzero Sample (Causal Rational): for X(z) = B(z)/A(z) with polynomials in z of degrees M <= N and leading coefficients b_M and a_N, the first nonzero sample is x[N - M] = b_M/a_N (ROC \|z\| > R)
Contour Integral by the Argument Principle (Counting Poles): the number of poles minus zeros of X inside a contour C equals (1/(2*pi*i))*oint X'(z)/X(z) dz (used to locate the ROC boundary numerically)
Inverse of z**(-k) Delays by Residues: X(z) = z**(-k)*Y(z): x[n] = y[n - k] (the residue at z = 0 of z**(n - 1 - k)*Y(z) shifts the index)
Inverse via Differentiation in z: if X(z) = -z*dY/dz then x[n] = n*y[n]; inversely y[n] = x[n]/n for n != 0 (y[0] fixed by Y(inf) or Y(0))
Inverse via Integration in z: Y(z) = integral(z..inf) X(v)/v dv <-> y[n] = x[n]/n (n >= 1), Y(z) = z*integral(z..inf) X(v)*v**(-2) dv <-> y[n] = x[n]/(n + 1)
Inverse of X(z**M) (Upsampling): y[n] = x[n/M] if M divides n, else 0; ROC |z| in r_1**(1/M)..r_2**(1/M)
Inverse of the M-fold Polyphase Component: Z**(-1){(1/M)*sum_(k=0..M-1) X(W_M**k*z)}[n] = x[n] if M divides n, else 0
Inverse of X(-z): (-1)**n*x[n]; Inverse of X(e**(i*w0)*z): e**(-i*w0*n)*x[n]; Inverse of X(1/z): x[-n]
Inverse of Products of Transforms With Different ROCs: if X(z)*Y(z) is taken on the intersection of the ROCs the inverse is the convolution x * y; if the intersection is empty the convolution sum diverges (no z-transform)
Inverse of Conjugate-Symmetric Transforms: X(z*) = X*(z) implies real x[n]; X(1/z) = X(z) implies even x[n]; X(1/z) = -X(z) implies odd x[n]

Power-Series, Long-Division and Recurrence Expansions:

Long Division Principle (Causal): expand X(z) = B(z**(-1))/A(z**(-1)) in powers of z**(-1) by polynomial long division with ascending powers; the quotient coefficients are x[0], x[1], x[2], ... (ROC |z| > R)
Long Division Principle (Anti-Causal): expand X(z) in ascending powers of z (divide numerator and denominator written in ascending powers of z); the coefficient of z**m is x[-m] (ROC |z| < r)
Recursion for Quotient Coefficients: for A(w) = 1 + a_1*w + ... + a_N*w**N and B(w) = b_0 + ... + b_M*w**M (w = z**(-1)): x[n] = b_n - sum_(k=1..min(n, N)) a_k*x[n - k] with b_n = 0 for n > M
Matrix Form of the Recursion: x = T(A)**(-1)*b with T(A) the lower-triangular Toeplitz matrix of A (first column (1, a_1, ..., a_N, 0, ...)); the inverse of a lower-triangular Toeplitz matrix is again lower-triangular Toeplitz
Expansion in Both Directions for a Two-Sided ROC: split X(z) into a part analytic outside the inner circle (expand in z**(-1)) and a part analytic inside the outer circle (expand in z); partial fractions provide the split
Binomial Series: (1 + u)**s = sum_(n>=0) C(s, n)*u**n for |u| < 1, with C(s, n) = s*(s - 1)*...*(s - n + 1)/n!; with u = c*z**(-1) it inverts (1 + c*z**(-1))**s, |z| > |c|
Negative Binomial Series: (1 - u)**(-s) = sum_(n>=0) (s)_n*u**n/n!, (s)_n = s*(s + 1)*...*(s + n - 1) = Gamma(s + n)/Gamma(s); inverts (1 - a*z**(-1))**(-s) to Gamma(n + s)*a**n/(Gamma(s)*n!)
Logarithmic Series: -ln(1 - u) = sum_(n>=1) u**n/n; ln(1 + u) = sum_(n>=1) (-1)**(n + 1)*u**n/n (inverts -ln(1 - a*z**(-1)) to a**n/n*u[n - 1])
Exponential Series: e**u = sum u**n/n!; inverts e**(a/z) to a**n/n!*u[n] (ROC |z| > 0, essential singularity at z = 0)
Square-Root Series: sqrt(1 - 4*u) = 1 - 2*sum_(n>=1) C_(n - 1)*u**n with Catalan numbers C_k; sqrt(1 - u) inverts to C(1/2, n)*(-1)**n
Reciprocal Square Root: (1 - 4*u)**(-1/2) = sum C(2*n, n)*u**n; (1 - 2*x*u + u**2)**(-1/2) = sum P_n(x)*u**n (Legendre generating function)
Lagrange-Type Generating Functions: (1 - 2*x*u + u**2)**(-1) = sum U_n(x)*u**n (Chebyshev second kind); (1 - x*u)/(1 - 2*x*u + u**2) = sum T_n(x)*u**n (first kind)
Arctangent and Related Series: arctan(u) = sum (-1)**k*u**(2k + 1)/(2k + 1); arctanh(u) = sum u**(2k + 1)/(2k + 1); inverts X(z) = arctan(1/z) to (-1)**k/(2k + 1) at n = 2k + 1
Secant and Tangent: sec(u) = sum E_(2k)*u**(2k)/(2k)! and tan(u) = sum T_(2k+1)*u**(2k + 1)/(2k + 1)! (Euler zigzag numbers 1, 1, 2, 5, 16, 61, 272, ...), radius pi/2 in u (ROC \|z\| > 2/pi for u = 1/z)
Bernoulli Series: u/(e**u - 1) = sum B_n*u**n/n! (B_1 = -1/2); inverts X(z) = (1/z)/(e**(1/z) - 1) to B_n/n! (ROC |z| > 1/(2*pi))
Product of Series (Convolution): X(z)*Y(z) inverts to (x * y)[n] = sum_k x[k]*y[n - k]; for causal sequences the sum runs over 0 <= k <= n
Power of a Series: X(z)**m inverts to the m-fold convolution power; by the Miller recursion, if X = sum x_n*w**n (x_0 != 0), then the coefficients c_n of X**m satisfy c_0 = x_0**m, c_n = (1/(n*x_0))*sum_(k=1..n) (m*k - n + k)*x_k*c_(n - k)
Reciprocal of a Series: 1/X inverts to the convolution inverse c_n = -(1/x_0)*sum_(k=1..n) x_k*c_(n - k), c_0 = 1/x_0 (x_0 != 0)
Composition: X(Y(z)) for Y(inf) = 0 expands via Faa di Bruno; e**(X) inverts to the exponential (Bell) polynomial combination; useful for exp, 1/(1 - X), ln(1 - X)
Derivative of a Series: d/dz of sum x[n]*z**(-n) inverts to -sum n*x[n]*z**(-n - 1), i.e. dX/dz <-> -(n - 1)*x[n - 1]
Hadamard Product Inversion: the series sum x[n]*y[n]*z**(-n) is the termwise product; obtained from X and Y by (1/(2*pi*i))*oint X(v)*Y(z/v) dv/v
Difference Equation From a Rational X(z): X(z) = B(z**(-1))/A(z**(-1)) is the z-transform of the solution of A * x = B * delta, i.e. x[n] = -sum_(k=1..N) a_k*x[n - k] + b_n; the first N values (0..N - 1) act as initial conditions
Truncation Error of Series Inversion: the first L values from long division are exact; they are the quickest way to inspect an unknown sequence (e.g. 1/(1 - z**(-1) - z**(-2)) gives 1, 1, 2, 3, 5, 8, ...)

Partial-Fraction Expansion Tables (z-form and z**(-1)-form, every case):

Two Equivalent Expansion Conventions: (A) expand X(z)/z in partial fractions in z, then multiply by z (basis terms z/(z - p)); (B) expand X(z) in partial fractions in z**(-1) (basis terms 1/(1 - p*z**(-1))); both give the same x[n] and both require the correct ROC to choose causal or anti-causal terms
Pitfall 1 (Wrong Basis): 1/(z - a) is NOT z/(z - a); z/(z - a) <-> a**n*u[n] while 1/(z - a) = z**(-1)*z/(z - a) <-> a**(n - 1)*u[n - 1] (a delay by one sample)
Pitfall 2 (Forgetting the Division by z): the constants in A/(z - p) obtained from X(z) directly are not the weights of z/(z - p); use X(z)/z when the basis is z/(z - p), otherwise the coefficients are off by a factor p**(-1) and a delay
Pitfall 3 (ROC Ignored): z/(z - a) is a**n*u[n] for |z| > |a| but -a**n*u[-n - 1] for |z| < |a|; a pole inside the ROC annulus boundary side decides the term, not the pole's magnitude alone
Pitfall 4 (Improper Fractions): if deg numerator >= deg denominator (in z for the z-form) first divide: the polynomial part gives finitely many delta terms, not a pole term; in the z**(-1) form the same happens when the numerator degree in z**(-1) is >= the denominator degree
Pitfall 5 (Poles at the Origin): factors z**k in the denominator (or numerator) of X(z) are delays or advances, not poles of the sequence; pull them out before expanding: X(z) = z**(-k)*Y(z) <-> x[n] = y[n - k]
Case 1 (Distinct Real Poles, z**(-1) Form): X(z) = sum_k A_k/(1 - p_k*z**(-1)), A_k = [(1 - p_k*z**(-1))*X(z)] at z = p_k -> x[n] = sum_k A_k*p_k**n*u[n] (ROC |z| > max |p_k|)
Case 1 (Distinct Real Poles, z Form): X(z)/z = sum_k C_k/(z - p_k), C_k = [(z - p_k)*X(z)/z] at z = p_k -> X(z) = sum C_k*z/(z - p_k), x[n] = sum C_k*p_k**n*u[n] (plus C_0*delta[n] if X(z)/z has a pole at 0: C_0 = X(0))
Case 2 (Repeated Real Pole of Order m, z**(-1) Form): sum_(j=1..m) A_j/(1 - p*z**(-1))**j <-> sum_(j=1..m) A_j*C(n + j - 1, j - 1)*p**n*u[n] (ROC \|z\| > \|p\|); the weights A_j follow from matching coefficients or from the derivative formula of the z form below
Case 2 (Repeated Real Pole of Order m, z Form): X(z)/z = sum_(j=1..m) C_j/(z - p)**j + (other poles); z/(z - p)**j <-> C(n, j - 1)*p**(n - j + 1)*u[n] (for j = 1: p**n; j = 2: n*p**(n - 1); j = 3: n*(n - 1)*p**(n - 2)/2)
Repeated Pole Coefficient Formula: for X(z)/z = F(z)/(z - p)**m with F analytic at p, C_j = (1/(m - j)!)*F**(m - j)(p) (j = 1..m), where F^(k) is the k-th derivative
Case 3 (Complex-Conjugate Poles p = r*e**(+-i*w0), Real Coefficients): A/(1 - p*z**(-1)) + conj(A)/(1 - conj(p)*z**(-1)) <-> 2*\|A\|*r**n*cos(w0*n + arg A)*u[n] (ROC \|z\| > r)
Case 3 (Conjugate Pair as a Real Quadratic): (b_0 + b_1*z**(-1))/(1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)) <-> r**n*(b_0*cos(w0*n) + ((b_1 + b_0*r*cos(w0))/(r*sin(w0)))*sin(w0*n))*u[n]
Case 3 (z Form With Conjugate Pair): z*(z*cos(phi) - r*cos(w0 - phi))/(z**2 - 2*r*cos(w0)*z + r**2) <-> r**n*cos(w0*n + phi)*u[n]
Case 4 (Irreducible Quadratic Factor): a quadratic z**2 + b*z + c with b**2 < 4*c has poles r*e**(+-i*w0) with r = sqrt(c), cos(w0) = -b/(2*sqrt(c)); its numerator linear term is matched to the cos and sin responses above
Case 5 (Improper X(z)): X(z) = Q(z) + R(z)/D(z) with Q a polynomial in z (advances) or in z**(-1) (delays): the polynomial part inverts to deltas, R/D to the pole terms
Case 6 (Pole at the Origin Plus Others): X(z) = c/z**k + sum A_i/(1 - p_i*z**(-1)) <-> c*delta[n - k] + sum A_i*p_i**n*u[n]
Case 7 (Pole at z = 1, Integrator): A/(1 - z**(-1)) <-> A*u[n] (ROC |z| > 1) or -A*u[-n - 1] (|z| < 1); double pole at 1: A/(1 - z**(-1))**2 <-> A*(n + 1)*u[n]
Case 8 (Poles on the Unit Circle, p = e**(+-i*w0)): A/(1 - e**(i*w0)*z**(-1)) + conj(A)/(1 - e**(-i*w0)*z**(-1)) <-> 2*\|A\|*cos(w0*n + arg A)*u[n] (ROC \|z\| > 1; not absolutely summable, the DTFT exists only as a distribution)
Case 9 (Pole at -1): A/(1 + z**(-1)) <-> A*(-1)**n*u[n]; A/(1 + z**(-1))**2 <-> A*(n + 1)*(-1)**n*u[n]
Case 10 (Poles of Equal Magnitude, Different ROC Sides): splits into causal terms for the poles on the inner side and anti-causal terms for those on the outer side relative to the chosen annulus
Case 11 (Real Pole Outside the Unit Circle, Stable Choice): 1/(1 - a*z**(-1)) with |a| > 1 and ROC containing the unit circle (|z| < |a|) inverts to -a**n*u[-n - 1] = -sum_(m>=1) a**(-m)*delta[n + m] (decaying for n -> -inf)
Cover-Up Method (Heaviside) for Simple Poles: A_k = lim_(z->p_k) (z - p_k)*X(z)/z for the z form, or (1 - p_k*z**(-1))*X(z)\|_(z = p_k) for the z**(-1) form
Matching Coefficients Method: clear denominators and equate coefficients of equal powers of z (or z**(-1)); a linear system of size equal to the denominator degree
Heaviside With Complex Poles: compute the coefficient A at the complex pole p with the same cover-up formula; the conjugate pole has coefficient A*
Verification By Initial and Final Values: x[0] = lim_(z->inf) X(z) and lim_(n->inf) x[n] = lim_(z->1) (1 - z**(-1))*X(z) (if all poles of (1 - z**(-1))*X(z) are inside the unit circle) give two quick checks of any PFE result
Verification By Sum: sum_n x[n] = X(1) when z = 1 lies in the ROC; sum_n (-1)**n*x[n] = X(-1); weighted sums sum n*x[n] = -X'(1)
Exponential Mode Counting: the number of exponential modes (counting multiplicity) of the sequence equals the number of poles of X(z) in the finite plane excluding z = 0

ROC-Dependent Inverses (One Rational X(z), Several Sequences):

Rule of Annuli: poles of X(z) with distinct magnitudes divide the plane into rings; the chosen ring fixes, for each pole, whether it contributes a causal term (pole inside the inner boundary) or an anti-causal term (pole outside the outer boundary)
Causal Term From a Pole Inside the ROC's Inner Boundary: the pole magnitude is smaller than every |z| in the ROC -> A*p**n*u[n]
Anti-Causal Term From a Pole Outside the Outer Boundary: the pole magnitude is larger than every |z| in the ROC -> -A*p**n*u[-n - 1]
Counting Sequences: a rational X(z) with k distinct pole magnitudes has k + 1 possible ROCs (k - 1 annuli plus the interior disc and the exterior); exactly one of them contains the unit circle (if no pole is on it), and that sequence is the stable one
Stable Inverse Selection: take the ROC containing |z| = 1: poles inside the unit circle give causal terms, poles outside give anti-causal terms (always decaying exponentials)
Causal Choice Is Unstable If Some Pole Is Outside the Unit Circle: x[n] = A*p**n*u[n] with |p| > 1 grows; the stable inverse of the same X(z) is two-sided
Single Pole Family: 1/(1 - a*z**(-1)): \|z\| > \|a\| -> a**n*u[n]; \|z\| < \|a\| -> -a**n*u[-n - 1]
Two Real Poles Family: 1/((1 - a*z**(-1))*(1 - b*z**(-1))) with \|a\| < \|b\|: causal for |z| > |b| (a**(n+1) - b**(n+1))/(a - b)*u[n]; two-sided for |a| < |z| < |b| (a**(n+1)*u[n] + b**(n+1)*u[-n - 1])/(a - b); anti-causal for |z| < |a| -(a**(n+1) - b**(n+1))/(a - b)*u[-n - 1]
Three Poles Family: three simple poles with magnitudes r_1 < r_2 < r_3 give four sequences (causal, two two-sided, anti-causal); the pole terms switch from causal to anti-causal one pole at a time as the annulus moves inward
Poles of Equal Magnitude: poles p and -p (or conjugates) switch together; a ROC cannot separate them
Boundary Cases: on the circle |z| = |p| the series generally diverges; the inverse is defined only for the open annuli (the boundary needs distribution theory, e.g. u[n] <-> 1/(1 - e**(-i*w)) + pi*delta(w))
Zeros Do Not Affect the ROC: only poles bound the ROC; a zero that cancels a pole enlarges it (the cancelled pole disappears from the sequence)
ROC Equal to the Whole Extended Plane: X(z) analytic at z = 0, z = inf and every finite z must be a constant, so the only such sequence is c*delta[n]; any other finite-length sequence excludes z = 0 and/or z = inf
Left-Sided and Right-Sided Components of a Two-Sided Inverse: x[n] = x_R[n]*u[n] + x_L[n]*u[-n - 1]; the transforms of the two parts are analytic outside and inside, respectively, and X(z) = X_R(z) + X_L(z)

Extended Inverse Z-Transform Pair Tables (ROC assumption selects the sequence):

| X(z) with its ROC | inverse z-transform x[n] |
|---|---|
| **Shifted, reflected and windowed steps and impulses (inverse direction)** | |
| z**(-3)/(1 - z**(-1)) = z**(-2)/(z - 1), ROC: \|z\| > 1 | u[n - k] (k >= 0, shown for k = 3) |
| z**2/(1 - z**(-1)) = z**3/(z - 1), ROC: \|z\| > 1 (two-sided support n >= -2, so z = inf excluded) | u[n + k] (k > 0, shown for k = 2) |
| 1/(1 - z), ROC: \|z\| < 1 | u[-n] (reflected step, n <= 0) |
| z/(1 - z) = -1/(1 - z**(-1)), ROC: \|z\| < 1 | u[-n - 1] (n <= -1) |
| (z**(-2) - z**(-7))/(1 - z**(-1)), ROC: z != 0 (finite duration) | u[n - N1] - u[n - N2] (0 <= N1 < N2, shown N1 = 2, N2 = 7) |
| z**3 + z**(-3), ROC: 0 < \|z\| < inf | delta[n - k] + delta[n + k] (shown k = 3) |
| 1 - z**(-1), ROC: \|z\| > 0 | delta[n] - delta[n - 1] (first difference of impulse) |
| z**3*(1 - z**(-7))/(1 - z**(-1)) = z**3 + z**2 + z + 1 + z**(-1) + z**(-2) + z**(-3), ROC: 0 < \|z\| < inf | x[n] = 1 for \|n\| <= M (symmetric rectangle, shown M = 3) |
| (1/4)*(1 - z**4)*(1 - z**(-4))/((1 - z)*(1 - z**(-1))), ROC: 0 < \|z\| < inf | 1 - \|n\|/N for \|n\| <= N (Bartlett/triangular, shown N = 4) |
| z**(-1)*(1 - 5*z**(-4) + 4*z**(-5))/(1 - z**(-1))**2, ROC: z != 0 (finite duration) | x[n] = n for 0 <= n <= N-1 (shown N = 5) |
| (1 - 0.6**6*z**(-6))/(1 - 0.6*z**(-1)), ROC: z != 0 (finite duration) | x[n] = a**n for 0 <= n <= N-1 (shown a = 0.6, N = 6) |
| (1 - z**(-4))/(1 + z**(-1)), ROC: z != 0 | (-1)**n * (u[n] - u[n - N]) (alternating pulse, shown N = 4) |
| **Powers, polynomial sequences and binomial coefficients (inverse direction)** | |
| z**2/(z - 1)**2 = 1/(1 - z**(-1))**2, ROC: \|z\| > 1 | (n + 1) * u[n] |
| z*(z**2 + 4*z + 1)/(z - 1)**4, ROC: \|z\| > 1 | n**3 * u[n] |
| z*(z**3 + 11*z**2 + 11*z + 1)/(z - 1)**5, ROC: \|z\| > 1 | n**4 * u[n] |
| z*(z**4 + 26*z**3 + 66*z**2 + 26*z + 1)/(z - 1)**6, ROC: \|z\| > 1 | n**5 * u[n] |
| z*(z**5 + 57*z**4 + 302*z**3 + 302*z**2 + 57*z + 1)/(z - 1)**7 = sum_(j=0..k-1) A(k,j)*z**(j+1)/(z - 1)**(k+1), ROC: \|z\| > 1 | n**k * u[n] (Eulerian form, k >= 1; A(k,j) Eulerian numbers, shown k = 6) |
| z/(z - 1)**3 = z**(-2)/(1 - z**(-1))**3, ROC: \|z\| > 1 | C(n, k) * u[n] (k = 2: n(n-1)/2) |
| z/(z - 1)**(k + 1) = z**(-k)/(1 - z**(-1))**(k + 1) (shown k = 3), ROC: \|z\| > 1 | C(n, k) * u[n] (general k >= 0) |
| z**2/(z - 1)**3, ROC: \|z\| > 1 | C(n + 1, 2) * u[n] = n(n + 1)/2 * u[n] (triangular numbers) |
| z**4/(z - 1)**4 = 1/(1 - z**(-1))**4, ROC: \|z\| > 1 | C(n + 3, 3) * u[n] (tetrahedral numbers) |
| z**2*(z + 1)/(z - 1)**4, ROC: \|z\| > 1 | n(n + 1)(2n + 1)/6 * u[n] (sum of squares 0..n) |
| z**2*(z**2 + 4*z + 1)/(z - 1)**5, ROC: \|z\| > 1 | (n(n + 1)/2)**2 * u[n] (sum of cubes 0..n) |
| z*(z + 1)/(z - 1)**2, ROC: \|z\| > 1 | (2n + 1) * u[n] (odd numbers) |
| 1/(z - 1)**2, ROC: \|z\| > 1 | (n - 1) * u[n - 1] (delayed ramp) |
| 6*z/(z - 1)**4, ROC: \|z\| > 1 | n(n - 1)(n - 2) * u[n] |
| z/(z - a)**3 = z**(-2)/(1 - a*z**(-1))**3, ROC: \|z\| > \|a\| | C(n, k) * a**(n - k) * u[n] (shown k = 2, a = 0.6) |
| -z*(z - 1)/(z + 1)**3, ROC: \|z\| > 1 | (-1)**n * n**2 * u[n] |
| 3*z/(z - 1) + 2*z/(z - 1)**2 + z/(z - 1)**3, ROC: \|z\| > 1 | Newton basis expansion: p(n) = 3 + 2n + C(n,2) shown for n**2/2 + 3n/2 + 3 |
| z/(z - 2), ROC: \|z\| > 2 | x[n] = 2**n * u[n] |
| z/(z - 1/2) = 1/(1 - 0.5*z**(-1)), ROC: \|z\| > 1/2 | x[n] = (1/2)**n * u[n] |
| z/(z + 1/2), ROC: \|z\| > 1/2 | x[n] = (-1/2)**n * u[n] |
| z/(z - 3), ROC: \|z\| > 3 | x[n] = 3**n * u[n] |
| **Exponential, binomial and shifted-exponential variants (inverse direction)** | |
| 1/(z - a) = z**(-1)/(1 - a*z**(-1)), ROC: \|z\| > \|a\| | a**(n - 1) * u[n - 1] |
| a/(z - a), ROC: \|z\| > \|a\| | a**n * u[n - 1] |
| a*z/(z - a), ROC: \|z\| > \|a\| | a**(n + 1) * u[n] |
| z**(-3)*z/(z - a) = z**(-2)/(z - a), ROC: \|z\| > \|a\| | a**(n - k) * u[n - k] (shown k = 3) |
| z/(z - a)**2, ROC: \|z\| > \|a\| | n * a**(n - 1) * u[n] |
| z**2/(z - a)**2 = 1/(1 - a*z**(-1))**2, ROC: \|z\| > \|a\| | (n + 1) * a**n * u[n] |
| z**3/(z - a)**3 = 1/(1 - a*z**(-1))**3, ROC: \|z\| > \|a\| | (n + 1)(n + 2)/2 * a**n * u[n] |
| z**5/(z - a)**5 = 1/(1 - a*z**(-1))**5, ROC: \|z\| > \|a\| | C(n + k, k) * a**n * u[n] (shown k = 4) |
| a*z*(z + a)/(z - a)**3, ROC: \|z\| > \|a\| | n**2 * a**n * u[n] |
| a*z*(z**2 + 4*a*z + a**2)/(z - a)**4, ROC: \|z\| > \|a\| | n**3 * a**n * u[n] |
| a*z*(z**3 + 11*a*z**2 + 11*a**2*z + a**3)/(z - a)**5, ROC: \|z\| > \|a\| | n**4 * a**n * u[n] |
| z**2/((z - a)*(z - b)) = 1/((1 - a*z**(-1))*(1 - b*z**(-1))), ROC: \|z\| > max(\|a\|, \|b\|) | (a**(n+1) - b**(n+1))/(a - b) * u[n] (a != b) |
| z**2/(z - a)**2, ROC: \|z\| > \|a\| | (n + 1)*a**n * u[n] = limit b -> a of the previous entry |
| z*(2*z - a - b)/((z - a)*(z - b)), ROC: \|z\| > max(\|a\|, \|b\|) | a**n * u[n] + b**n * u[n] (sum of two causal exponentials) |
| a/(a - z) = 1/(1 - z/a), ROC: \|z\| < \|a\| | a**n * u[-n] (n <= 0) |
| z/(z - 1/a), ROC: \|z\| > 1/\|a\| | (1/a)**n * u[n] = a**(-n) * u[n] (a != 0) |
| z*(a - b)/((z - a)*(z - b)) = z*1.4/((z - 0.6)*(z + 0.8)), ROC: \|a\| < \|z\| < \|b\|, i.e. 0.6 < \|z\| < 0.8 | a**n * u[n] + b**n * u[-n - 1] (\|a\| < \|b\|, two-sided; shown a = 0.6, b = -0.8) |
| **Sinusoids, damped sinusoids and hyperbolic sequences (extended) (inverse direction)** | |
| z*(z*cos(phi) - cos(w0 - phi))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1 | cos(w0*n + phi) * u[n] |
| z*(z*sin(phi) + sin(w0 - phi))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1 | sin(w0*n + phi) * u[n] |
| z/(z - e**(i*w0)) = 1/(1 - e**(i*w0)*z**(-1)), ROC: \|z\| > 1 | e**(i*w0*n) * u[n] (complex exponential) |
| z*(z - cos(w0))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1 | cos(w0*n) * u[n] (standard form in z) |
| z*sin(w0)/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1 | sin(w0*n) * u[n] (standard form in z) |
| -z*sin(w0)/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1 | cos(w0*n + phi) * u[n] at phi = pi/2 (equals -sin(w0*n)*u[n]) |
| z*(z - 1/2)/(z**2 - z + 1), ROC: \|z\| > 1 | cos(pi*n/3) * u[n] |
| (sqrt(3)/2)*z/(z**2 - z + 1), ROC: \|z\| > 1 | sin(pi*n/3) * u[n] |
| z*(z - sqrt(2)/2)/(z**2 - sqrt(2)*z + 1), ROC: \|z\| > 1 | cos(pi*n/4) * u[n] |
| (sqrt(2)/2)*z/(z**2 - sqrt(2)*z + 1), ROC: \|z\| > 1 | sin(pi*n/4) * u[n] |
| z*(z - sqrt(3)/2)/(z**2 - sqrt(3)*z + 1), ROC: \|z\| > 1 | cos(pi*n/6) * u[n] |
| (1/2)*z/(z**2 - sqrt(3)*z + 1), ROC: \|z\| > 1 | sin(pi*n/6) * u[n] |
| z*(z + 1/2)/(z**2 + z + 1), ROC: \|z\| > 1 | cos(2*pi*n/3) * u[n] |
| (sqrt(3)/2)*z/(z**2 + z + 1), ROC: \|z\| > 1 | sin(2*pi*n/3) * u[n] |
| z/(2*(z - 1)) + z*(z - cos(2*w0))/(2*(z**2 - 2*cos(2*w0)*z + 1)), ROC: \|z\| > 1 | cos(w0*n)**2 * u[n] |
| z/(2*(z - 1)) - z*(z - cos(2*w0))/(2*(z**2 - 2*cos(2*w0)*z + 1)), ROC: \|z\| > 1 | sin(w0*n)**2 * u[n] |
| (1/2)*[Z{sin((w0 + w1)*n)u[n]} + Z{sin((w0 - w1)*n)u[n]}], ROC: \|z\| > 1 | sin(w0*n)*cos(w1*n) * u[n] (w1 = 0.5, product-to-sum) |
| z*(cos(w0)*z**2 - 2*z + cos(w0))/(z**2 - 2*cos(w0)*z + 1)**2, ROC: \|z\| > 1 | n*cos(w0*n) * u[n] |
| sin(w0)*z*(z**2 - 1)/(z**2 - 2*cos(w0)*z + 1)**2, ROC: \|z\| > 1 | n*sin(w0*n) * u[n] |
| z*(z - r*cos(w0))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r | r**n * cos(w0*n) * u[n] (standard form in z) |
| r*sin(w0)*z/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r | r**n * sin(w0*n) * u[n] (standard form in z) |
| z*(z*cos(phi) - r*cos(w0 - phi))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r | r**n * cos(w0*n + phi) * u[n] |
| z*(z*sin(phi) + r*sin(w0 - phi))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r | r**n * sin(w0*n + phi) * u[n] |
| (1/2)*[p*z/(z - p)**2 + conj(p)*z/(z - conj(p))**2] with p = r*e**(i*w0), ROC: \|z\| > r | n*r**n*cos(w0*n) * u[n] |
| (1/(2*i))*[p*z/(z - p)**2 - conj(p)*z/(z - conj(p))**2] with p = r*e**(i*w0), ROC: \|z\| > r | n*r**n*sin(w0*n) * u[n] |
| z*(z - cosh(b))/(z**2 - 2*cosh(b)*z + 1), ROC: \|z\| > e**(\|b\|) | cosh(b*n) * u[n] (b real) |
| sinh(b)*z/(z**2 - 2*cosh(b)*z + 1), ROC: \|z\| > e**(\|b\|) | sinh(b*n) * u[n] (b real) |
| z*(z - a*cosh(b))/(z**2 - 2*a*cosh(b)*z + a**2), ROC: \|z\| > \|a\|*e**(\|b\|) | a**n * cosh(b*n) * u[n] |
| a*sinh(b)*z/(z**2 - 2*a*cosh(b)*z + a**2), ROC: \|z\| > \|a\|*e**(\|b\|) | a**n * sinh(b*n) * u[n] |
| z*(z + cos(w0))/(z**2 + 2*cos(w0)*z + 1), ROC: \|z\| > 1 | cos(w0*n) * (-1)**n * u[n] = cos((w0 + pi)*n) * u[n] |
| z*(z - r*cos(w0))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| < r | -r**n * cos(w0*n) * u[-n - 1] (anti-causal) |
| r*sin(w0)*z/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| < r | -r**n * sin(w0*n) * u[-n - 1] (anti-causal) |
| sin(w0)*z/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| < 1 | -sin(w0*n) * u[-n - 1] (anti-causal sinusoid) |
| z*(z - cos(w0))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| < 1 | -cos(w0*n) * u[-n - 1] (anti-causal cosinusoid) |
| **Two-sided and anti-causal counterparts with their ROC (inverse direction)** | |
| a*z/(z - a)**2, ROC: \|z\| < \|a\| | -n*a**n * u[-n - 1] (anti-causal ramp-exponential) |
| z**2/(z - a)**2, ROC: \|z\| < \|a\| | -(n + 1)*a**n * u[-n - 1] (anti-causal, double pole) |
| z**3/(z - a)**3, ROC: \|z\| < \|a\| | -C(n + 2, 2)*a**n * u[-n - 3] (anti-causal, triple pole) |
| z/(z - 1)**2, ROC: \|z\| < 1 | -n * u[-n - 1] (anti-causal ramp) |
| z*(z + 1)/(z - 1)**3, ROC: \|z\| < 1 | -n**2 * u[-n - 1] |
| z/((z - a)*(z - b)), ROC: \|z\| < min(\|a\|, \|b\|) | -(a**n - b**n)/(a - b) * u[-n - 1] (anti-causal, \|z\| < min(\|a\|,\|b\|)) |
| 1/(1 - a*z) = (1/a)/((1/a) - z), ROC: \|z\| < 1/\|a\| (requires \|a\| < 1 for the unit circle to lie inside) | x[n] = a**n for n >= 0 and 0 for n < 0 reflected: a**(-n) * u[-n] |
| 1/(1 - a*z**(-1)) + a*z/(1 - a*z), ROC: \|a\| < \|z\| < 1/\|a\| | a**\|n\| (two-sided, \|a\| < 1), alternate form |
| C(z) + C(1/z) - 1 with C(z) = (1 - b*cos(w0)*z**(-1))/(1 - 2*b*cos(w0)*z**(-1) + b**2*z**(-2)), ROC: \|b\| < \|z\| < 1/\|b\| | b**\|n\| * cos(w0*n) (two-sided, \|b\| < 1) |
| -(3/2)*z/((z - 1/2)*(z - 2)), ROC: 1/2 < \|z\| < 2 | Two-sided sequence: (1/2)**n for n >= 0 and 2**n for n < 0, i.e. 2**(-\|n\|) |
| **Special integer sequences: Fibonacci family, Catalan family, partitions, divisors, Stirling numbers (inverse direction)** | |
| z**2/(z**2 - z - 1), ROC: \|z\| > (1 + sqrt(5))/2 | F_(n+1) * u[n] (shifted Fibonacci) |
| 1/(z**2 - z - 1) = z**(-1) * Z{F_n u[n]}, ROC: \|z\| > (1 + sqrt(5))/2 | F_(n-1) * u[n - 1] (delayed Fibonacci) |
| z*(2*z - 1)/(z**2 - z - 1), ROC: \|z\| > (1 + sqrt(5))/2 | L_n * u[n] (Lucas numbers, L_0 = 2, L_1 = 1) |
| z/(z**2 - 2*z - 1), ROC: \|z\| > 1 + sqrt(2) | P_n * u[n] (Pell numbers 0, 1, 2, 5, 12, ...) |
| z/((z - 2)*(z + 1)) = z/(z**2 - z - 2), ROC: \|z\| > 2 | J_n = (2**n - (-1)**n)/3 * u[n] (Jacobsthal numbers) |
| z/(z**3 - z**2 - z - 1), ROC: \|z\| > 1.8392867552 (real root of z**3 = z**2 + z + 1) | T_n * u[n] (Tribonacci 0, 0, 1, 1, 2, 4, 7, ...) |
| z*(z - 1)/((z + 1)*(z**2 - 3*z + 1)), ROC: \|z\| > (3 + sqrt(5))/2 | F_n**2 * u[n] (squared Fibonacci) |
| z**2/((z + 1)*(z**2 - 3*z + 1)), ROC: \|z\| > (3 + sqrt(5))/2 | F_n * F_(n+1) * u[n] |
| z**2/((z - 1)*(z**2 - z - 1)), ROC: \|z\| > (1 + sqrt(5))/2 | sum_(k=0..n) F_k * u[n] = (F_(n+2) - 1) * u[n] |
| z*(1 - sqrt(1 - 4/z))/2, ROC: \|z\| > 4 | C_n * u[n] (Catalan numbers) equivalent form |
| 1/sqrt(1 - 4*z**(-1)) = sqrt(z/(z - 4)), ROC: \|z\| > 4 (principal branch, tends to 1 as z -> inf) | comb(2n, n) * u[n] (central binomial coefficients) |
| (z**2/2)*(1 - 1/z - sqrt(1 - 2/z - 3/z**2)), ROC: \|z\| > 3 | M_n * u[n] (Motzkin numbers 1, 1, 2, 4, 9, 21, ...) |
| (z/2)*(1 - 1/z - sqrt(1 - 6/z + 1/z**2)), ROC: \|z\| > 3 + 2*sqrt(2) | S_n * u[n] (large Schroeder numbers 1, 2, 6, 22, 90, ...) |
| 1/sqrt(1 - 6*z**(-1) + z**(-2)), ROC: \|z\| > 3 + 2*sqrt(2) | D(n,n) * u[n] (central Delannoy numbers 1, 3, 13, 63, ...) |
| z**(-1)/(e**(z**(-1)) - 1), ROC: \|z\| > 1/(2*pi) (nearest singularity of t/(e**t - 1) at t = +-2*pi*i) | (B_n/n!) * u[n] (Bernoulli numbers, B_1 = -1/2) |
| z*e**(-1/z)/(z - 1), ROC: \|z\| > 1 | (D_n/n!) * u[n] (derangements, D_n = subfactorial) |
| prod_(k=1..inf) 1/(1 - z**(-k)), ROC: \|z\| > 1 | p(n) * u[n] (integer partitions 1, 1, 2, 3, 5, 7, 11, ...) |
| sum_(k=1..inf) z**(-k)/(1 - z**(-k)), ROC: \|z\| > 1 | d(n) * u[n - 1] (number of divisors, Lambert series) |
| z**(-2)/((1 - z**(-1))*(1 - 2*z**(-1))) = 1/((z - 1)*(z - 2)), ROC: \|z\| > 2 | S(n, 2) * u[n] (Stirling numbers of the second kind, fixed k = 2) |
| z**(-3)/((1 - z**(-1))*(1 - 2*z**(-1))*(1 - 3*z**(-1))) = 1/((z - 1)*(z - 2)*(z - 3)), ROC: \|z\| > 3 | S(n, 3) * u[n] (Stirling numbers of the second kind, fixed k = 3) |
| prod_(j=1..k) 1/(z - j) (shown k = 4, \|z\| > 4), ROC: \|z\| > k | S(n, k) * u[n] (general fixed k >= 0) |
| **Logarithmic, harmonic, factorial and special-function sequences (extended) (inverse direction)** | |
| z*ln(z/(z - 1)) = -z*ln(1 - z**(-1)), ROC: \|z\| > 1 | 1/(n + 1) * u[n] |
| (z/a)*ln(z/(z - a)), ROC: \|z\| > \|a\| | a**n/(n + 1) * u[n] |
| z*ln(1 + z**(-1)), ROC: \|z\| > 1 | (-1)**n/(n + 1) * u[n] |
| ln(1 + z**(-1)), ROC: \|z\| > 1 | (-1)**(n + 1)/n * u[n - 1] |
| 1 + (z - 1)*ln(1 - z**(-1)), ROC: \|z\| > 1 | 1/(n*(n + 1)) * u[n - 1] |
| sqrt(z)*artanh(1/sqrt(z)) = (sqrt(z)/2)*ln((sqrt(z) + 1)/(sqrt(z) - 1)), ROC: \|z\| > 1 (real z > 1 shown; analytic for \|z\| > 1 with principal sqrt) | 1/(2n + 1) * u[n] |
| Li_2(1/z) (dilogarithm), ROC: \|z\| > 1 (also converges on \|z\| = 1) | 1/n**2 * u[n - 1] |
| Li_s(1/z) (polylogarithm), ROC: \|z\| > 1 | n**(-s) * u[n - 1] (s a complex constant) |
| Li_s(a/z), ROC: \|z\| > \|a\| | a**n/n**s * u[n - 1] (shown s = 2) |
| (a/z)*e**(a/z), ROC: \|z\| > 0 | n * a**n/n! * u[n] = a**n/(n - 1)! * u[n - 1] |
| cosh(z**(-1/2)), ROC: \|z\| > 0 | 1/(2n)! * u[n] |
| sqrt(z)*sinh(z**(-1/2)), ROC: \|z\| > 0 | 1/(2n + 1)! * u[n] |
| cos(z**(-1/2)), ROC: \|z\| > 0 | (-1)**n/(2n)! * u[n] |
| sqrt(z)*sin(z**(-1/2)), ROC: \|z\| > 0 | (-1)**n/(2n + 1)! * u[n] |
| z*e**(1/z)/(z - 1), ROC: \|z\| > 1 | sum_(k=0..n) 1/k! * u[n] (partial sums of e) |
| (1 - a*z**(-1))**(-s), ROC: \|z\| > \|a\| | (s)_n/n! * a**n * u[n] (s real, (s)_n = Gamma(s + n)/Gamma(s) rising factorial; shown s = 1.5) |
| (1 + z**(-1))**s, ROC: \|z\| > 1 | C(s, n) * u[n] (generalized binomial coefficients, s real non-integer; shown s = 2.5) |
| prod_(m=1..inf) (1 - q**(2*m))*(1 + q**(2*m - 1)*z)*(1 + q**(2*m - 1)*z**(-1)) (Jacobi triple product), ROC: 0 < \|z\| < inf | q**(n**2) (two-sided Gaussian sequence, \|q\| < 1; Jacobi theta function) |
| z/(z - 1) + z*ln(1 - z**(-1)), ROC: \|z\| > 1 | n/(n + 1) * u[n] = u[n] - u[n]/(n + 1) |
| **Window sequences (finite duration, z != 0) (inverse direction)** | |
| (1 - z**(-N))/(1 - z**(-1)) = sum_(n=0..N-1) z**(-n), ROC: z != 0 | rectangular window w[n] = 1, 0 <= n <= N - 1 |
| (1 - z**(-N))*[0.5/(1 - z**(-1)) - 0.25/(1 - e**(i*theta)*z**(-1)) - 0.25/(1 - e**(-i*theta)*z**(-1))], theta = 2*pi/N, ROC: z != 0 | periodic Hann window w[n] = 0.5 - 0.5*cos(2*pi*n/N), 0 <= n <= N - 1 (shown N = 8) |
| (1 - z**(-N))*[0.54/(1 - z**(-1)) - 0.23/(1 - e**(i*theta)*z**(-1)) - 0.23/(1 - e**(-i*theta)*z**(-1))], theta = 2*pi/N, ROC: z != 0 | Hamming window w[n] = 0.54 - 0.46*cos(2*pi*n/N), 0 <= n <= N - 1 (periodic form; symmetric form uses N - 1 in the denominator, shown N = 8) |
| (1 - z**(-N))*[0.42/(1 - z**(-1)) - 0.25*S_1(z) + 0.04*S_2(z)], S_k(z) = 1/(1 - e**(i*k*theta)*z**(-1)) + 1/(1 - e**(-i*k*theta)*z**(-1)), theta = 2*pi/N, ROC: z != 0 | Blackman window w[n] = 0.42 - 0.5*cos(2*pi*n/N) + 0.08*cos(4*pi*n/N), 0 <= n <= N - 1 (shown N = 8) |
| (1 - z**(-N))*[a_0/(1 - z**(-1)) + sum_(k=1..K) (a_k/2)*S_k(z)], ROC: z != 0 | general cosine-sum window w[n] = sum_(k=0..K) a_k*cos(2*pi*k*n/N), 0 <= n <= N - 1 (shown K = 3, a = 0.35875, -0.48829, 0.14128, -0.01168: Blackman-Harris 4-term, N = 6) |
| z**(-3)*(1/3)*(1 - z**3)*(1 - z**(-3))/((1 - z)*(1 - z**(-1))), ROC: z != 0 | triangular (Bartlett) causal window w[n] = 1 - \|n - M\|/M for 0 <= n <= 2M (shown M = 3) |
| W(z/a) with W the periodic Hann transform above, ROC: z != 0 | Hann-windowed exponential w[n]*a**n, w periodic Hann (shown N = 8, a = 0.6) |
| **Periodic sequences, combs and alternating sequences (inverse direction)** | |
| X_1(z)/(1 - z**(-N)), X_1(z) = sum_(n=0..N-1) x[n]*z**(-n) = (z**(-1) + 2*z**(-2) + 3*z**(-3))/(1 - z**(-4)), ROC: \|z\| > 1 | x[n] = x[n + N] for n >= 0 (causal periodic; period 4 with first period (0, 1, 2, 3), i.e. n mod 4) |
| 1/(1 - z**(-N)) = z**N/(z**N - 1), ROC: \|z\| > 1 | sum_(k=0..inf) delta[n - k*N] (causal Kronecker comb of period N, shown N = 5) |
| 1/((1 - z**(-1))*(1 + z**(-N))) = (1 - z**(-N))/((1 - z**(-1))*(1 - z**(-2*N))), ROC: \|z\| > 1 | square wave: 1 for n mod 2N < N, 0 otherwise, n >= 0 (shown N = 3) |
| 1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| > 1 | (1 + (-1)**n)/2 * u[n] (indicator of even n) |
| z**(-1)/(1 - z**(-2)) = z/(z**2 - 1), ROC: \|z\| > 1 | (1 - (-1)**n)/2 * u[n] (indicator of odd n) |
| 1/(1 + a*z**(-1)) = z/(z + a), ROC: \|z\| > \|a\| | (-1)**n * x[n] (alternating-sign modulation) for x[n] = a**n * u[n] |
| z**(-1)/(1 - z**(-3)), ROC: \|z\| > 1 | x[n] = 1 if n mod 3 == 1 else 0 (n >= 0) |
| (1 + a*z**(-1) + a**2*z**(-2))/(1 - z**(-3)), ROC: \|z\| > 1 | geometric sawtooth x[n] = a**(n mod 3), n >= 0 |
| (1/2)*[a*z/(z - a)**2 - a*z/(z + a)**2] = 2*a**2*z**(-2)/(1 - a**2*z**(-2))**2, ROC: \|z\| > \|a\| | n*a**n*(1 + (-1)**n)/2 * u[n] (n*a**n on even n only) |
| **Sampled-continuous equivalences: samples x[n] = x_c(n*T) of standard x_c(t) (T sampling period) (inverse direction)** | |
| z/(z - e**(-a*T)), ROC: \|z\| > e**(-a*T) | x_c(t) = e**(-a*t)*u(t), x[n] = e**(-a*n*T)*u[n] |
| T*z/(z - 1)**2, ROC: \|z\| > 1 | x_c(t) = t*u(t), x[n] = n*T*u[n] |
| T**2*z*(z + 1)/(2*(z - 1)**3), ROC: \|z\| > 1 | x_c(t) = t**2*u(t)/2, x[n] = (n*T)**2/2 * u[n] |
| T*e**(-a*T)*z/(z - e**(-a*T))**2, ROC: \|z\| > e**(-a*T) | x_c(t) = t*e**(-a*t)*u(t) |
| z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1 | x_c(t) = cos(W*t)*u(t) |
| sin(W*T)*z/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1 | x_c(t) = sin(W*t)*u(t) |
| z*(z - e**(-a*T)*cos(W*T))/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T) | x_c(t) = e**(-a*t)*cos(W*t)*u(t) |
| e**(-a*T)*sin(W*T)*z/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T) | x_c(t) = e**(-a*t)*sin(W*t)*u(t) |
| z*(z - cosh(b*T))/(z**2 - 2*cosh(b*T)*z + 1), ROC: \|z\| > e**(\|b\|*T) | x_c(t) = cosh(b*t)*u(t) (b real) |
| z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1 | x_c(t) = (1 - e**(-a*t))*u(t) (step response of a/(s + a)) |
| (1/W**2)*[z/(z - 1) - z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1)], ROC: \|z\| > 1 | x_c(t) = (1 - cos(W*t))/W**2 (step response of 1/(s**2 + W**2)) |
| (1/a)*T*z/(z - 1)**2 - (1/a**2)*z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1 | x_c(t) = t*u(t)/a - (1 - e**(-a*t))/a**2 (step response of 1/(s*(s + a))) |
| **Impulse-invariance equivalents H(z) = Z{T*h_c(n*T)} of H_c(s) (T sampling period) (inverse direction)** | |
| T/(1 - e**(-a*T)*z**(-1)) = T*z/(z - e**(-a*T)), ROC: \|z\| > e**(-a*T) | H_c(s) = 1/(s + a) (h_c = e**(-a*t)) |
| T**2*e**(-a*T)*z/(z - e**(-a*T))**2, ROC: \|z\| > e**(-a*T) | H_c(s) = 1/(s + a)**2 (h_c = t*e**(-a*t)) |
| T*sin(W*T)*z/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1 | H_c(s) = W/(s**2 + W**2) (h_c = sin(W*t)) |
| T*z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1 | H_c(s) = s/(s**2 + W**2) (h_c = cos(W*t)) |
| T*e**(-a*T)*sin(W*T)*z/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T) | H_c(s) = W/((s + a)**2 + W**2) (h_c = e**(-a*t)*sin(W*t)) |
| T*z*(z - e**(-a*T)*cos(W*T))/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T) | H_c(s) = (s + a)/((s + a)**2 + W**2) (h_c = e**(-a*t)*cos(W*t)) |
| T*z/(z - 1), ROC: \|z\| > 1 | H_c(s) = 1/s (h_c = u(t), sampled with h_c(0) = 1) |
| (T/a)*z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1 | H_c(s) = 1/(s*(s + a)) (h_c = (1 - e**(-a*t))/a) |
| T*(z/(z - e**(-a*T)) - z/(z - e**(-b*T)))/(b - a), ROC: \|z\| > max(e**(-a*T), e**(-b*T)) | H_c(s) = 1/((s + a)*(s + b)) (h_c = (e**(-a*t) - e**(-b*t))/(b - a), a != b; shown a = 1.2, b = 3.1) |
| **Probability mass functions as Z-transforms (Z{p_k}(z) = G_X(1/z), G_X(s) = E[s**X]) (inverse direction)** | |
| 1 - p + p*z**(-1), ROC: z != 0 | Bernoulli(p): p_0 = 1 - p, p_1 = p |
| (1 - p + p*z**(-1))**N, ROC: z != 0 | Binomial(N, p): p_k = C(N,k)*p**k*(1 - p)**(N - k) (shown N = 6) |
| e**(lambda*(z**(-1) - 1)), ROC: z != 0 | Poisson(lambda): p_k = e**(-lambda)*lambda**k/k! |
| p/(1 - (1 - p)*z**(-1)) = p*z/(z - (1 - p)), ROC: \|z\| > 1 - p | Geometric(p) on {0, 1, 2, ...}: p_k = p*(1 - p)**k |
| p*z**(-1)/(1 - (1 - p)*z**(-1)) = p/(z - (1 - p)), ROC: \|z\| > 1 - p | Geometric(p) on {1, 2, ...}: p_k = p*(1 - p)**(k - 1) |
| (p/(1 - (1 - p)*z**(-1)))**r, ROC: \|z\| > 1 - p | NegativeBinomial(r, p) counting failures: p_k = C(k + r - 1, k)*p**r*(1 - p)**k (shown r = 3) |
| (p*z**(-1)/(1 - (1 - p)*z**(-1)))**r, ROC: \|z\| > 1 - p | NegativeBinomial(r, p) counting trials: p_k = C(k - 1, r - 1)*p**r*(1 - p)**(k - r), k >= r (shown r = 3) |
| (1 - z**(-N))/(N*(1 - z**(-1))), ROC: z != 0 | Discrete uniform on {0, ..., N - 1}: p_k = 1/N (shown N = 6) |
| (z**(-2) - z**(-6))/(4*(1 - z**(-1))), ROC: z != 0 | Discrete uniform on {a, ..., b}: p_k = 1/(b - a + 1) (shown a = 2, b = 5) |
| ln(1 - q*z**(-1))/ln(1 - q), ROC: \|z\| > q | Logarithmic(q): p_k = -q**k/(k*ln(1 - q)), k >= 1 (shown q = 0.3) |
| (e**(lambda/z) - 1)/(e**lambda - 1), ROC: z != 0 | Zero-truncated Poisson(lambda): p_k = lambda**k*e**(-lambda)/(k!*(1 - e**(-lambda))), k >= 1 |
| z**(-1)*e**(lambda*(z**(-1) - 1)), ROC: z != 0 | Shifted Poisson: p_k = e**(-lambda)*lambda**(k - 1)/(k - 1)!, k >= 1 |
| **Random-process sequences: autocorrelation sequences and power spectral densities (S_xx(z) = Z{R_xx[k]}) (inverse direction)** | |
| sigma**2/((1 - a*z**(-1))*(1 - a*z)), ROC: \|a\| < \|z\| < 1/\|a\| | AR(1) process x[n] = a*x[n - 1] + e[n] (var e = sigma**2, \|a\| < 1): R_xx[k] = sigma**2*a**\|k\|/(1 - a**2) |
| sigma**2*(1 + theta*z**(-1))*(1 + theta*z) = sigma**2*(theta*z + 1 + theta**2 + theta*z**(-1)), ROC: 0 < \|z\| < inf | MA(1) process x[n] = e[n] + theta*e[n - 1]: R_xx[0] = (1 + theta**2)*sigma**2, R_xx[+-1] = theta*sigma**2 (theta = 0.6) |
| **Same X(z), different ROC, different sequence (worked families) (inverse direction)** | |
| z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: \|z\| > 2 (causal) | (2**n - 1)*u[n] |
| z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: 1 < \|z\| < 2 (two-sided) | -u[n] - 2**n*u[-n - 1] |
| z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: \|z\| < 1 (anti-causal) | (1 - 2**n)*u[-n - 1] |
| 1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: \|z\| > 2 (causal) | (-(1/3)*(1/2)**n + (4/3)*2**n)*u[n] |
| 1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: 1/2 < \|z\| < 2 (two-sided) | -(1/3)*(1/2)**n*u[n] - (4/3)*2**n*u[-n - 1] |
| 1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: \|z\| < 1/2 (anti-causal) | ((1/3)*(1/2)**n - (4/3)*2**n)*u[-n - 1] |
| 1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| > 1 (causal) | (1 + (-1)**n)/2 * u[n]  (indicator of even n >= 0) |
| 1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| < 1 (anti-causal) | -(1 + (-1)**n)/2 * u[-n - 1]  (minus indicator of even n <= -2) |
| z/(z**2 + z + 1) = z**(-1)/(1 + z**(-1) + z**(-2)), ROC: \|z\| > 1 (causal; poles e**(+-2*pi*i/3)) | (2/sqrt(3))*sin(2*pi*n/3)*u[n] |
| z/(z**2 + z + 1) = z**(-1)/(1 + z**(-1) + z**(-2)), ROC: \|z\| < 1 (anti-causal) | -(2/sqrt(3))*sin(2*pi*n/3)*u[-n - 1] |
| z/(z**2 - 2*z + 2) (poles 1 +- i, radius sqrt(2), angle pi/4), ROC: \|z\| > sqrt(2) (causal) | 2**(n/2)*sin(pi*n/4)*u[n] |
| z/(z**2 - 2*z + 2) (poles 1 +- i, radius sqrt(2), angle pi/4), ROC: \|z\| < sqrt(2) (anti-causal) | -2**(n/2)*sin(pi*n/4)*u[-n - 1] |
| z**3/((z - 1/2)**2*(z - 1/4)) (repeated + simple pole, X(z)/z = 1/(z - 1/4) + 1/(z - 1/2)**2), ROC: \|z\| > 1/2 (causal) | (4**(-n) + n*2**(1 - n))*u[n] |
| (z**2 + 1)/(z - 1/2) (improper: z + 1/2 + (5/4)/(z - 1/2)), ROC: \|z\| > 1/2, z = inf excluded (non-causal, one advance) | delta[n + 1] + (1/2)*delta[n] + (5/4)*(1/2)**(n - 1)*u[n - 1] |
| (1 - 0.5*z**(-1))/(1 - 0.5*z**(-1)) (pole-zero cancellation) = 1, ROC: all z in C (the ROC is larger than for the uncancelled pole) | delta[n] |
| (1 - 0.25*z**(-2))/(1 - 0.5*z**(-1)) = 1 + 0.5*z**(-1), ROC: \|z\| > 0 | delta[n] + (1/2)*delta[n - 1] (cancellation of pole at z = 1/2 by a zero) |
| 4/3 * (3/4)/((1 - 0.5*z**(-1))*(1 - 0.5*z)) = 1/((1 - 0.5*z**(-1))*(1 - 0.5*z)), ROC: 1/2 < \|z\| < 2 | (4/3)*(1/2)**\|n\| |
| **Partial fractions in the z form (X(z)/z expanded) versus the z**(-1) form: worked examples with pitfalls** | |
| 1/((z - 1/2)*(z - 1/3)) = 6/(z - 1/2) - 6/(z - 1/3), ROC: \|z\| > 1/2 (causal) | 6*((1/2)**(n - 1) - (1/3)**(n - 1))*u[n - 1] (pitfall: 1/(z - a) <-> a**(n - 1)*u[n - 1], NOT a**n*u[n]) |
| z**2/((z - 1/2)*(z - 1/3)) = 3*z/(z - 1/2) - 2*z/(z - 1/3), ROC: \|z\| > 1/2 (causal) | (3*(1/2)**n - 2*(1/3)**n)*u[n] (expand X(z)/z, then multiply by z) |
| 1/((1 - 0.5*z**(-1))*(1 - (1/3)*z**(-1))) = 3/(1 - 0.5*z**(-1)) - 2/(1 - (1/3)*z**(-1)), ROC: \|z\| > 1/2 (causal) | (3*(1/2)**n - 2*(1/3)**n)*u[n] (same sequence from the z**(-1) form) |
| z/((z - 1)*(z - 1/2)**2) = 4*z/(z - 1) - 4*z/(z - 1/2) - 2*z/(z - 1/2)**2, ROC: \|z\| > 1 | (4 - (4 + 4*n)*(1/2)**n)*u[n] (repeated pole: X(z)/z = 4/(z - 1) - 4/(z - 1/2) - 2/(z - 1/2)**2) |
| 1/((1 - z**(-1))*(1 - z**(-1) + 0.5*z**(-2))) = 2/(1 - z**(-1)) + (-1 + z**(-1))/(1 - z**(-1) + 0.5*z**(-2)), ROC: \|z\| > 1 | (2 - 2**(-n/2)*(cos(pi*n/4) - sin(pi*n/4)))*u[n] (complex-conjugate pair 1/2 +- i/2, radius 1/sqrt(2), angle pi/4) |
| z**3/(z - 1/2) = z**2 + z/2 + 1/4 + (1/8)/(z - 1/2), ROC: \|z\| > 1/2 (non-causal: two advances) | delta[n + 2] + (1/2)*delta[n + 1] + (1/4)*delta[n] + (1/8)*(1/2)**(n - 1)*u[n - 1] (improper: long division by z - 1/2) |
| 1/(z**2*(z - 1/2)) = z**(-3)/(1 - 0.5*z**(-1)), ROC: \|z\| > 1/2 | (1/2)**(n - 3)*u[n - 3] (residues at the pole z = 0 cancel for n = 0, 1, 2) |
| **Inverse of classic ROC families with symbolic poles a, b (\|a\| < \|b\|)** | |
| z**2/((z - a)*(z - b)) = 1/((1 - a*z**(-1))*(1 - b*z**(-1))), ROC: \|z\| > \|b\| (causal, \|b\| > \|a\|) | (a**(n + 1) - b**(n + 1))/(a - b)*u[n] |
| z**2/((z - a)*(z - b)), ROC: \|a\| < \|z\| < \|b\| (two-sided) | a**(n + 1)/(a - b)*u[n] + b**(n + 1)/(a - b)*u[-n - 1] |
| z**2/((z - a)*(z - b)), ROC: \|z\| < \|a\| (anti-causal) | -(a**(n + 1) - b**(n + 1))/(a - b)*u[-n - 1] |
| **Inverses of standard digital filters (transfer function to impulse response)** | |
| 1/(1 - 2*R*cos(w0)*z**(-1) + R**2*z**(-2)), ROC: \|z\| > R | R**n*sin((n + 1)*w0)/sin(w0)*u[n] (resonator impulse response; shown R = 0.8, w0 = 0.9) |
| (1 - z**(-1))/(1 - R*z**(-1)), ROC: \|z\| > R | delta[n] + (R - 1)*R**(n - 1)*u[n - 1] (DC blocker, shown R = 0.9) |
| (z**(-1) - a)/(1 - a*z**(-1)), ROC: \|z\| > \|a\| | -a*delta[n] + (1 - a**2)*a**(n - 1)*u[n - 1] (first-order all-pass, shown a = 0.6) |
| 1/(1 - g*z**(-D)), ROC: \|z\| > \\|g\\|**(1/D) | sum_(k>=0) g**k*delta[n - k*D] (feedback comb, shown g = 0.7, D = 3) |
| ((1 - z**(-3))/(1 - z**(-1)))**2 = (1 + z**(-1) + z**(-2))**2, ROC: z != 0 | 1, 2, 3, 2, 1 at n = 0..4 (CIC with R*M = 3, N = 2 stages: triangular response) |
| (1 - z**(-4))/(4*(1 - z**(-1))), ROC: z != 0 | 1/M for 0 <= n < M (moving average, shown M = 4) |
| alpha/(1 - (1 - alpha)*z**(-1)), ROC: \|z\| > 1 - alpha | alpha*(1 - alpha)**n*u[n] (exponential smoothing, shown alpha = 0.3) |
| **Deconvolution, inverse filtering and minimum-phase factorization examples** | |
| 1/(1 - 0.5*z**(-1)), ROC: \|z\| > 1/2 | (1/2)**n*u[n] (inverse filter of H(z) = 1 - 0.5*z**(-1), minimum phase, causal stable) |
| 1/(1 - 2*z**(-1)), ROC: \|z\| < 2 (contains the unit circle) | -2**n*u[-n - 1] (inverse filter of H(z) = 1 - 2*z**(-1), zero outside the unit circle: stable inverse is anti-causal) |
| **Inverse z-transforms of non-rational functions (logarithm, square root, exponential, fractional powers, inverse trigonometric)** | |
| sqrt(1 - z**(-1)), ROC: \|z\| > 1 | C(1/2, n)*(-1)**n = -C(2n, n)/((2n - 1)*4**n) (n >= 0) |
| (1 - a*z**(-1))**(-1/2), ROC: \|z\| > \|a\| | C(2n, n)*(a/4)**n*u[n] (shown a = 0.6) |
| (1 + a*z**(-1))**s, ROC: \|z\| > \|a\| (finite polynomial if s is a non-negative integer) | C(s, n)*a**n (shown s = 3/2, a = 0.6) |
| 1/sqrt(z**2 - 1) = z**(-1)*(1 - z**(-2))**(-1/2), ROC: \|z\| > 1 | C(2k, k)/4**k at n = 2k + 1, 0 at even n |
| ln(1 - z**(-2)), ROC: \|z\| > 1 | -1/k at n = 2k (k >= 1), 0 otherwise |
| arctan(1/z), ROC: \|z\| > 1 | (-1)**k/(2k + 1) at n = 2k + 1, 0 at even n |
| arctanh(1/z) = (1/2)*ln((z + 1)/(z - 1)), ROC: \|z\| > 1 | 1/(2k + 1) at n = 2k + 1, 0 at even n |
| e**(a/z + b/z**2), ROC: \|z\| > 0 | sum_(k=0..floor(n/2)) a**(n - 2k)*b**k/((n - 2k)!*k!) (shown a = 0.6, b = 0.5) |
| exp(e**(1/z) - 1), ROC: \|z\| > 0 | B_n/n! (Bell numbers divided by n!, B_0 = 1) |
| 1/cos(1/z) = sec(1/z), ROC: \|z\| > 2/pi | s_k at n = 2k, where sec(t) = sum s_k*t**(2k) (s_0 = 1, s_1 = 1/2, s_2 = 5/24, s_3 = 61/720), 0 at odd n |
| cosh(z**(-1)) = (e**(1/z) + e**(-1/z))/2, ROC: \|z\| > 0 | 1/(2k)! at n = 2k, 0 at odd n |
| z*ln(1 + a*z**(-1))/a, ROC: \|z\| > \|a\| | (-1)**n*a**n*u[n]/(n + 1) (shown a = 0.6) |
| 2*z*ln(z/(z - 1/2)), ROC: \|z\| > 1/2 | (1/2)**n/(n + 1)*u[n] |
| Li_(-1)(a/z) = (a/z)/(1 - a/z)**2 = a*z/(z - a)**2, ROC: \|z\| > \|a\| | n*a**n*u[n] (polylogarithm form: n**k*a**n has transform Li_(-k)(a/z)) |

Numerical Inversion of Z-Transforms (FFT on a Circle, Abate-Whitt, Error Bounds, Aliasing):

Inverse DFT on a Circle (Trapezoidal Rule): choose a radius r inside the ROC and M points; x~[n] = r**n*(1/M)*sum_(k=0..M-1) X(r*e**(i*2*pi*k/M))*e**(i*2*pi*k*n/M), n = 0..M - 1 (one FFT of length M)
Aliasing Error of the Circle Rule: x~[n] = sum_(m=-inf..inf) x[n + m*M]*r**(-m*M); for a causal sequence the error is e[n] = sum_(m>=1) x[n + m*M]*r**(-m*M)
Aliasing Bound (Causal, Exponential Order): if \|x[l]\| <= C*R**l and r > R then \|e[n]\| <= C*R**n*(R/r)**M/(1 - (R/r)**M); the error decays geometrically in M, so larger r or larger M helps
Aliasing Bound for the Circle \|z\| = 1: if r = 1 lies in the ROC and \|x[l]\| decays like rho**\|l\| the error is O(rho**M); sequences with slowly decaying tails (polynomial decay) need M much larger than the support of interest
Two-Sided Sequences: the same formula returns the periodized sequence x_M[n] = sum_m x[n + m*M]*r**(-m*M); for n in the window -M/2..M/2 - 1 read negative indices as n - M
Round-Off Amplification: the computed value carries an absolute error of about eps*r**n*max_k \|X(r*e**(i*theta_k))\| (eps machine precision); for r > 1 the error is amplified by r**n, for r < 1 the aliasing term r**(-M) grows; the optimum r balances the two (r**(2*M) ~ 1/eps scaling)
Choice of Radius: the aliasing error shrinks like (R/r)**M as r grows above R while the round-off amplification grows like r**n, so r is chosen slightly above R (or r = 1 when the unit circle lies in the ROC) and M is increased until the result stabilizes
Zero-Padding and Resolution: using M > n_max + 1 points only reduces aliasing; the values for n >= M are not recovered (they alias onto n mod M)
Abate-Whitt Fourier-Series Method (Generating Functions): for A(w) = sum a_n*w**n and 0 < rho < radius of convergence, a_n ~ (1/(2*n*rho**n))*[A(rho) + (-1)**n*A(-rho) + 2*sum_(j=1..n-1) (-1)**j*Re A(rho*e**(i*pi*j/n))] using 2*n trapezoid points with w = 1/z
Abate-Whitt Aliasing Error: the error of the 2*n-point rule is e_a = sum_(k>=1) a_(n + 2*n*k)*rho**(2*n*k); if \|a_l\| <= C*R**(-l) then \|e_a\| <= C*R**(-n)*(rho/R)**(2*n)/(1 - (rho/R)**(2*n))
Abate-Whitt Scaling and Round-Off: choosing rho/R = 10**(-gamma/(2*n)) makes the relative aliasing error about 10**(-gamma) while dividing by rho**n amplifies round-off by about 10**(gamma/2), so gamma is chosen near half the working digits
Cauchy Integral by Gauss-Legendre or Clenshaw-Curtis on the Circle: smooth periodic integrand, exponential convergence of the trapezoid rule; no gain from higher-order rules on a full circle
Numerical Inversion of Laplace Transforms via z (Link): the Laplace transform inversion by the Fourier-series (Dubner-Abate/Crump) method evaluates the Z-transform of the sampled inverse: f(t_n) ~ (e**(a*t_n)/T)*[F(a)/2 + sum_(k>=1) Re(F(a + i*k*pi/T)*e**(i*k*pi*t_n/T))] with aliasing error sum_j f(t_n + 2*j*T)*e**(-2*a*j*T)
Talbot Contour and Weeks Method (Related Laplace Inversion): Talbot deforms the Bromwich contour to a cotangent-type curve for exponential convergence; Weeks expands in Laguerre functions
Inverse by Evaluating at Roots of Unity When X Is a Polynomial: for a finite sequence of length N, X(e**(i*2*pi*k/N)) for k = 0..N - 1 determines x[n] exactly (IDFT, no aliasing)
Inverse of a Rational X(z) by Filtering: run the difference equation A * x = B * delta for n samples (O(n*N) operations); numerically stable for stable poles, unstable if a pole is outside the unit circle and the causal ROC is selected
Stability of Recursive Inversion: for ROC \|z\| > R the forward recursion is numerically stable only if all poles have \|p\| <= 1; for a two-sided stable inverse run the causal recursion for the poles inside the unit circle and the backward recursion for those outside
Truncation of Infinite Impulse Responses: for a stable causal h[n] with poles of maximum modulus rho, truncating at L samples gives the tail error sum_(n>L) \|h[n]\| ~ C*rho**L/(1 - rho); choose L ~ ln(eps)/ln(rho)
Pade Approximation From the Series: matching x[0..p + q] to a rational X(z) = B/A of degree (q, p) (the Pade table, solved by a Toeplitz system for the denominator); exact if x[n] is generated by a rational transform of that degree
Poles on the Unit Circle in Numerical Inversion: for poles exactly on \|z\| = 1 the circle rule must use a radius slightly off the circle (r > 1 for the causal inverse) to avoid evaluating X at a pole

Asymptotics of Coefficients (Singularity Analysis, Darboux, Flajolet-Odlyzko, Saddle Point):

Exponential Growth Rate: for A(w) = sum a_n*w**n with radius of convergence R, limsup \|a_n\|**(1/n) = 1/R (Cauchy-Hadamard); the dominant singularities lie on |w| = R
Pringsheim's Theorem: if a_n >= 0 then w = R (positive real axis) is a singularity of A(w), so the growth rate is controlled by the smallest positive singularity
Simple Pole Asymptotics: if A(w) has a simple pole at w = zeta (dominant) with A(w) ~ c/(1 - w/zeta), then a_n ~ c*zeta**(-n); exponentially small remainder if other singularities are farther
Pole of Order m: A(w) ~ c/(1 - w/zeta)**m -> a_n ~ c*n**(m - 1)*zeta**(-n)/(m - 1)!
Rational Z-Transform: x[n] for X(z) rational is a sum of terms polynomial(n)*p**n; the asymptotics are dominated by the pole of largest modulus with highest multiplicity: x[n] ~ c*n**(m - 1)*p**n/(m - 1)!
Dominant Complex Poles: a conjugate pair r*e**(+-i*w0) of largest modulus gives oscillating asymptotics x[n] ~ 2*\|c\|*r**n*cos(w0*n + arg c) (times n**(m - 1)/(m - 1)!); several dominant poles of equal modulus give a periodic pattern
Algebraic Singularity (Darboux): if A(w) = (1 - w/zeta)**(-alpha)*g(w) with g analytic in |w| < |zeta| + eps, g(zeta) != 0 and alpha not in {0, -1, -2, ...} then a_n ~ g(zeta)*zeta**(-n)*n**(alpha - 1)/Gamma(alpha)
Binomial Coefficient Asymptotics: [w**n](1 - w)**(-alpha) = C(n + alpha - 1, n) ~ n**(alpha - 1)/Gamma(alpha) (alpha not a non-positive integer); full expansion n**(alpha - 1)/Gamma(alpha)*(1 + alpha*(alpha - 1)/(2*n) + ...)
Square-Root Singularity: [w**n](1 - w/zeta)**(1/2) ~ -zeta**(-n)/(2*sqrt(pi)*n**(3/2)) (alpha = -1/2)
Flajolet-Odlyzko Transfer Theorem (Delta-Domain): if A is analytic in a Delta-domain (a disc of radius larger than |zeta| minus a wedge at zeta) and A(w) = O((1 - w/zeta)**(-alpha)) as w -> zeta in Delta, then [w**n]A = O(zeta**(-n)*n**(alpha - 1)); the same with o or ~ replacing O when A(w) = o(...) or A(w) ~ ...
Transfer With Logarithms: [w**n](1 - w)**(-alpha)*(1/w*ln(1/(1 - w)))**beta ~ n**(alpha - 1)/Gamma(alpha)*(ln n)**beta for alpha not a non-positive integer (and beta any real constant)
Transfer for Integer Alpha With Logarithm: [w**n]ln(1/(1 - w)) = 1/n; [w**n](1/(1 - w))*ln(1/(1 - w)) = H_n ~ ln n + gamma
Scaling Rule for Singularities at zeta: replace w by w/zeta (so [w**n]A(w) = zeta**(-n)*[u**n]A(zeta*u)); several singularities on the circle contribute additive terms each of the form above with their own zeta_j**(-n)
Catalan Numbers: C_n = C(2*n, n)/(n + 1) ~ 4**n/(sqrt(pi)*n**(3/2)) (from the square-root singularity of (1 - sqrt(1 - 4*w))/(2*w) at w = 1/4)
Central Binomial Coefficients: C(2*n, n) ~ 4**n/sqrt(pi*n) (from (1 - 4*w)**(-1/2))
Motzkin Numbers: M_n ~ (3*sqrt(3)/(2*sqrt(pi)))*3**n/n**(3/2) (singularity at w = 1/3)
Schroeder Numbers: large Schroeder S_n grow like (3 + 2*sqrt(2))**n times n**(-3/2) (square-root singularity at w = 3 - 2*sqrt(2) of sqrt(1 - 6*w + w**2))
Fibonacci: F_n = (phi**n - (-1/phi)**n)/sqrt(5) ~ phi**n/sqrt(5) (simple pole of w/(1 - w - w**2) at w = 1/phi), error term exponentially smaller
Partition Numbers (Hardy-Ramanujan): p(n) ~ e**(pi*sqrt(2*n/3))/(4*n*sqrt(3)); the OGF prod 1/(1 - w**k) has the unit circle as natural boundary (circle method / modular transformation, not a Delta-domain argument)
Saddle-Point Method (General): [w**n]A(w) = (1/(2*pi*i))*oint A(w)*w**(-n - 1) dw; with the saddle w_0 > 0 solving w_0*A'(w_0)/A(w_0) = n, a_n ~ A(w_0)*w_0**(-n)/sqrt(2*pi*b(w_0)) with b(w) = w*d/dw[w*A'(w)/A(w)] (Hayman admissible A, aperiodic)
Saddle Point for the Exponential: [w**n]e**w = 1/n! ~ e**n/(sqrt(2*pi*n)*n**n) (saddle w_0 = n; Stirling's formula)
Saddle Point for Involutions: [w**n]e**(w + w**2/2) = I_n/n! with I_n ~ (1/sqrt(2))*(n/e)**(n/2)*e**(sqrt(n) - 1/4)
Saddle Point for Bell Numbers: B_n/n! = [w**n]e**(e**w - 1) with saddle at w_0*e**(w_0) = n; ln B_n = n*(ln n - ln ln n - 1 + o(1))
Hayman Admissibility: entire functions e**(P(w)) with P a nonconstant polynomial with nonnegative coefficients (and products of admissible functions) satisfy the Gaussian saddle-point approximation with relative error o(1)
Large Powers: [w**n] g(w)*h(w)**n ~ g(w_0)*(h(w_0)/w_0)**n/sqrt(2*pi*n*w_0**2*phi''(w_0)) with phi(w) = ln(h(w)/w) and w_0 the positive root of w*h'(w) = h(w) (h with nonnegative coefficients); h = (1 + w)**2, g = 1, w_0 = 1 gives C(2*n, n) ~ 4**n/sqrt(pi*n)
Central Limit From PGF: a sum of n iid variables has PMF [w**k]G(w)**n; the saddle-point/local limit theorem gives the Gaussian approximation with mean n*mu and variance n*sigma**2
Meromorphic Functions: for a meromorphic A with poles zeta_1, zeta_2, ... the expansion a_n = sum_j Res-terms (polynomial in n)*zeta_j**(-n) is convergent when the contour at infinity is controlled (exponentially small error after the first few poles)
Z-Domain Reading: for nonnegative x[n] with X(z) = A(1/z) the largest pole modulus R (on the positive real axis by Pringsheim) gives the growth rate, and x[n] ~ c*R**n*n**(alpha - 1) when A has an algebraic singularity of type (1 - R/z)**(-alpha) there
Periodic Fluctuations: when singularities zeta*e**(2*pi*i*k/d) of equal modulus occur, the leading term is multiplied by a d-periodic factor (e.g. even/odd index behaviour of x[n] = (1 + (-1)**n)/2)

Combinatorial Classes and Standard Constructions (Inverse Direction: from the Transform to the Counting Sequence):

Sequence Construction: SEQ(A) has OGF 1/(1 - A(w)) (A(0) = 0); coefficient extraction by the reciprocal-series recursion c_n = sum_(k=1..n) a_k*c_(n - k)
Cycle Construction (Labelled): CYC(A) has EGF ln(1/(1 - A(t))); Set Construction (Labelled): SET(A) has EGF e**(A(t)); Product (Labelled): EGF product (binomial convolution of the counts)
Multiset Construction (Unlabelled): MSET(A) has OGF exp(sum_(k>=1) A(w**k)/k) = prod_(n>=1) (1 - w**n)**(-a_n) (Euler transform); Powerset PSET(A): exp(sum_(k>=1) (-1)**(k - 1)*A(w**k)/k) = prod (1 + w**n)**(a_n)
Cycle Construction (Unlabelled): CYC(A) has OGF sum_(k>=1) (phi(k)/k)*ln(1/(1 - A(w**k))) (phi Euler's totient)
Plane Binary Trees: B = w*(1 + B)**2 gives B_n = C_n (Catalan numbers 1, 2, 5, 14, ... for n = 1, 2, 3, 4, ...) with 1 + B = (1 - sqrt(1 - 4*w))/(2*w)
Plane General Trees: T = w/(1 - T) gives T_n = C_(n - 1) (Catalan) with OGF (1 - sqrt(1 - 4*w))/2
Dyck Paths and Ballot Sequences: counted by C_n with OGF C(w) satisfying C = 1 + w*C**2
Motzkin Paths: M(w) = 1 + w*M + w**2*M**2, M_n = 1, 1, 2, 4, 9, 21, 51, 127, ...
Schroeder Paths: S(w) = 1 + w*S + w*S**2, S_n = 1, 2, 6, 22, 90, 394, ...
Rooted Labelled Trees (Cayley): T(w) = w*e**T(w), n**(n - 1) trees on n labelled vertices with EGF T; unrooted: n**(n - 2)
Integer Compositions with Parts in a Set P: OGF 1/(1 - sum_(p in P) w**p); for parts {1, 2} Fibonacci F_(n+1), for parts {1, 2, 3} Tribonacci
Compositions With Allowed Parts {1, 3, 4}: OGF 1/(1 - w - w**3 - w**4), recurrence c_n = c_(n - 1) + c_(n - 3) + c_(n - 4)
Binary Words Avoiding a Pattern: avoiding 11: (1 + w)/(1 - w - w**2); avoiding 111: (1 + w + w**2)/(1 - w - w**2 - w**3) (Tribonacci-type)
Autocorrelation Method (Guibas-Odlyzko): the OGF of binary words avoiding a pattern p of length k with autocorrelation polynomial c(w) is c(w)/(w**k + (1 - 2*w)*c(w))
Integer Partitions: OGF prod_(k>=1) 1/(1 - w**k); parts of size at most m: prod_(k=1..m) 1/(1 - w**k) (rational, quasi-polynomial coefficients of degree m - 1)
Partitions Into Distinct Parts and Odd Parts: prod (1 + w**k) = prod 1/(1 - w**(2*k - 1)) (Euler's identity, coefficients 1, 1, 1, 2, 2, 3, 4, 5, 6, 8, ...)
Set Partitions: Bell numbers B_n/n! = [t**n] e**(e**t - 1); exact values by Dobinski's formula B_n = (1/e)*sum_(k>=0) k**n/k!
Permutations by Cycle Type and Fixed Points: derangements D_n = n!*sum_(k=0..n) (-1)**k/k! (from EGF e**(-t)/(1 - t)); permutations with all cycles of length <= m: EGF exp(sum_(j<=m) t**j/j)
Lattice Paths With Steps in a Set: for steps (1, 0), (0, 1), (1, 1) the Delannoy numbers; the generating function 1/(1 - x - y - x*y) gives D(m, n) = sum_k C(m, k)*C(n, k)*2**k
Walks on the Integers With Steps +-1 Returning to 0: C(2*n, n) paths of length 2*n (OGF 1/sqrt(1 - 4*w)); staying nonnegative: C_n (Dyck)
Counting Walks in a Graph: the number of walks of length n between vertices i and j is [A**n]_(ij), with OGF [(I - w*A)**(-1)]_(ij) (= z-transform of A**n in w = 1/z); the growth rate is the spectral radius of the adjacency matrix
Exponential Formula and Connected Structures: if connected labelled structures have EGF C(t) then all structures have EGF e**(C(t)); inverse: C(t) = ln of the full EGF (log of an EGF is the generating function of connected components)
Euler Transform Recursion: with c_k = sum_(d divides k) d*a_d the coefficients b_n of prod (1 - w**n)**(-a_n) satisfy n*b_n = sum_(k=1..n) c_k*b_(n - k); solving c_n = n*b_n - sum_(k=1..n-1) c_k*b_(n - k) and then Mobius inversion a_n = (1/n)*sum_(d divides n) mu(n/d)*c_d recovers the counts a_n from b_n
Mobius and Dirichlet Links: sum_(n>=1) x[n]*w**n/(1 - w**n) = sum_(m>=1) (sum_(d|m) x[d])*w**m (Lambert series), inverted by Mobius inversion x[m] = sum_(d|m) mu(m/d)*y[d]

Transfer Functions to Impulse Responses, Inverse Filtering, Equalization, Factorization, Parametric Estimation and Realization:

Zero-Forcing Equalizer: W(z) = 1/H(z); causal stable iff H is minimum phase (zeros inside the unit circle); for zeros outside, the stable inverse is anti-causal (implement with delay and truncation)
Noise Enhancement of the Zero-Forcing Equalizer: output noise power sigma**2*(1/(2*pi))*integral \|1/H(e**(i*w))\|**2 dw, large where H has near-zeros on the unit circle
MMSE (Wiener) Linear Equalizer: W(e**(i*w)) = H*(e**(i*w))/(\|H(e**(i*w))\|**2 + sigma_n**2/sigma_x**2) for white input of power sigma_x**2 and white noise sigma_n**2; reduces to the zero-forcing inverse as sigma_n**2 -> 0
MMSE Equalizer z-Domain Form: W(z) = S_xx(z)*H*(1/z*)/(S_xx(z)*H(z)*H*(1/z*) + S_nn(z)) (non-causal; the causal part is obtained by Wiener-Hopf spectral factorization)
Wiener-Hopf Causal Solution: W(z) = (1/Phi^+(z))*[S_xd(z)/Phi^-(z)]_+ with S_yy(z) = Phi^+(z)*Phi^-(z), Phi^+ minimum phase, Phi^-(z) = Phi^+*(1/z*), and [.]_+ the causal part (inverse z-transform, keep n >= 0)
Decision-Feedback Equalizer: feedforward filter F(z) and feedback filter 1 - B(z) with B(z) causal monic; the minimum MSE uses the spectral factorization of S_yy + noise; the feedback part cancels postcursor ISI without noise enhancement
Minimum-Phase Factorization of a Polynomial: for H(z) = G*prod(1 - c_k*z**(-1)) with some \|c_k\| > 1, replace each such zero c_k by 1/conj(c_k) and compensate with an all-pass section: H = H_min*H_ap; example 1 - 2*z**(-1) = [2*(1 - 0.5*z**(-1))]*[(0.5 - z**(-1))/(1 - 0.5*z**(-1))]
Spectral Factorization of a Laurent Polynomial: S(z) = sum_(k=-M..M) r[k]*z**(-k) with r[-k] = r[k] and S(e**(i*w)) > 0 factors as S(z) = g**2*B(z)*B(1/z) with B monic minimum phase; roots come in reciprocal pairs (z_0, 1/z_0) and B takes those inside the unit circle
Example of Spectral Factorization: S(z) = 5 + 2*z + 2*z**(-1) = 4*(1 + 0.5*z**(-1))*(1 + 0.5*z) (roots -2 and -1/2); minimum-phase factor 2*(1 + 0.5*z**(-1)), innovation variance 4 for the monic form 1 + 0.5*z**(-1)
Cepstral (Homomorphic) Spectral Factorization: from c[n] = IDFT log S(e**(i*w)): causal part c_+[n] = c[0]/2*delta[n] + c[n]*u[n - 1], log Phi^+(z) = sum c_+[n]*z**(-n), Phi^+(z) = exp(...); numerically via FFT (Kolmogorov factorization)
Kolmogorov-Szego Formula: the one-step prediction error variance of a stationary Gaussian process is sigma_e**2 = exp((1/(2*pi))*integral(-pi..pi) ln S(e**(i*w)) dw) (geometric mean of the spectrum)
Wold Decomposition: a purely nondeterministic stationary sequence is x[n] = sum_(k>=0) h[k]*e[n - k] with e white and H(z) = Phi^+(z) minimum phase monic
Inverse of ARMA Models (Invertibility): the ARMA(p, q) process A(z)*x = B(z)*e has the inverse filter e = (A(z)/B(z))*x causal stable iff the zeros of B(z) lie inside the unit circle (invertible); the Z-transform of the pi-weights is A(z)/B(z)
AR and MA Coefficient Sequences from Rational Transforms: psi-weights (MA infinity) = Z**(-1){B(z)/A(z)}, pi-weights (AR infinity) = Z**(-1){A(z)/B(z)}; long division of the two series gives each
Prony's Method (Inverse Problem): given x[0..2p - 1] find x[n] = sum_(k=1..p) c_k*z_k**n: solve the linear-prediction equations sum_(j=0..p) a_j*x[n - j] = 0 (n = p..2p - 1), take the roots z_k of sum a_j*z**(p - j), then the Vandermonde system for c_k (exactly the partial-fraction data of the rational X(z))
Prony With Noise (Least Squares, Total Least Squares): overdetermined linear prediction with SVD truncation (Kumaresan-Tufts), Hankel low-rank approximation (Cadzow) before root finding
Pade / ARMA Parameter Estimation From Z-Transform Data: given x[0..p + q], solve the Toeplitz system for the denominator a from the equations for n = q + 1..q + p, then b_n = sum_j a_j*x[n - j] for n = 0..q (numerator)
Yule-Walker Inverse: AR coefficients from r[0..p]: solve the Toeplitz system R*a = -r[1..p], variance r[0] + sum a_k*r[k]; Levinson-Durbin gives reflection coefficients with \|k_m\| < 1 iff the sequence r is positive definite
Hankel Matrix and Ho-Kalman Realization: from Markov parameters h[1], h[2], ... (h[k] = C*A**(k - 1)*B) build H = [h[i + j - 1]] (i, j = 1..N); rank n = McMillan degree; SVD H = U*S*V^T, then A = S**(-1/2)*U^T*H_shift*V*S**(-1/2) (H_shift = [h[i + j]]), B = first m columns of S**(1/2)*V^T, C = first p rows of U*S**(1/2)
Eigensystem Realization Algorithm (ERA): Ho-Kalman applied to noisy impulse-response data with SVD truncation; model order from the singular-value gap
Kung's Method / SVD Realization: the same factorization with the shifted Hankel matrix; poles are eigenvalues of A, and the discrete-time poles map to continuous poles by s = ln(z)/T
State-Space Canonical Forms from H(z): controllable canonical form (companion A, B = e_n), observable form (transpose), diagonal/Jordan form from the partial-fraction expansion (modal form), cascade of first- and second-order sections; all realize the same impulse response
Realization From the Impulse Response of a Rational System: the impulse response h[n] = C*A**(n - 1)*B (n >= 1), h[0] = D, so the Z-transform of h is C*(z*I - A)**(-1)*B + D (inverse problem: Hankel factorization above)
Inverse System Realization (State-Space): for D invertible the inverse of (A, B, C, D) is (A - B*D**(-1)*C, B*D**(-1), -D**(-1)*C, D**(-1)); its poles are the zeros of the original system, stable iff the original is minimum phase
Left and Right Inverses of FIR Matrices: a polyphase FIR matrix E(z) has an FIR inverse iff det E(z) is a monomial c*z**(-k) (unimodular), as in lifting-based perfect-reconstruction filter banks
Bezout Identity for Perfect Reconstruction: FIR synthesis filters G_0, G_1 with G_0*H_0 + G_1*H_1 = z**(-d) exist iff the polynomials H_0, H_1 have no common zero (Bezout); solved by the extended Euclidean algorithm
Deconvolution by Long Division: the exact inverse of a finite sequence h under convolution is the series 1/H(z); for H(z) = 1 + 0.5*z**(-1) it is (-0.5)**n*u[n] (ROC |z| > 1/2)
Regularized (Tikhonov) Deconvolution: x^ = argmin \|\|y - h*x\|\|**2 + lambda*\|\|x\|\|**2 has frequency response H*/(\|H\|**2 + lambda) (the MMSE equalizer with lambda = sigma_n**2/sigma_x**2)
Richardson-Lucy and Iterative Deconvolution: x^(k+1) = x^(k)*(h~ * (y/(h * x^(k)))) with h~[n] = h[-n] (the adjoint filter H(1/z)); the fixed point maximizes the Poisson likelihood
Blind Deconvolution Ambiguities: from the output alone H(z) is determined only up to a scale and a delay and, for second-order statistics, only up to the all-pass factor (minimum phase factorization is unique)
Inverse Sampling and Reconstruction Links: Shannon reconstruction x_c(t) = sum_n x[n]*sinc((t - n*T)/T) for band-limited x_c; the DTFT X(e**(i*w)) = (1/T)*sum_k X_c(i*(w + 2*pi*k)/T) is inverted to X_c(i*W) = T*X(e**(i*W*T)) on |W| < pi/T
Impulse-Invariance Inverse (Digital to Analog): a pole p_k of H(z) maps back to the analog pole s_k = ln(p_k)/T + i*2*pi*m/T (the choice of m is the aliasing ambiguity; principal branch m = 0), residues A_k = r_k/T for H(z) = sum r_k/(1 - p_k*z**(-1))
ZOH Inverse (Digital to Analog State-Space): A = (1/T)*ln(A_d) (principal matrix logarithm, requires no eigenvalue of A_d on the closed negative real axis), B = A*(A_d - I)**(-1)*B_d, C = C_d, D = D_d
Bilinear Inverse (Digital to Analog State-Space): A = (2/T)*(A_d - I)*(A_d + I)**(-1) (requires -1 not an eigenvalue of A_d); transfer function inverse s = (2/T)*(z - 1)/(z + 1)
Inverse Pole Mapping and Aliasing: z = e**(s*T) is many-to-one, so the inverse s = ln(z)/T is multivalued with spacing 2*pi*i/T; only the primary strip \|Im s\| < pi/T is unambiguous (Nyquist sampling theorem)
Matrix Logarithm Branch Problem: eigenvalues of A_d on the negative real axis correspond to oscillation at exactly half the sampling frequency and have no real-matrix logarithm in general; the continuous-time equivalent is not unique
Discrete-to-Continuous Sequence Interpolation by the Inverse Transform: given X(z) of samples of a causal exponentially decaying x_c(t) = sum A_k*e**(s_k*t), the Z-transform is sum A_k/(1 - e**(s_k*T)*z**(-1)); inversion yields back the exponentials' samples exactly

==================== FALLBACK AND APPROXIMATION METHODS: INVERSE Z TRANSFORM ====================

Inverse Z Fallback Diagnosis And Method Selection (checked items marked checked, others are standard results):
Inverse Z fallback ladder: Use when x[n] = (1/(2 pi j)) closed integral of X(z) z^(n-1) dz has no table row and partial fractions are unavailable or ill-conditioned. 1 X rational with well-separated simple poles -> residues. 2 X rational with clustered or repeated poles, or high degree -> state-space or companion-matrix powers, never explicit residues. 3 only the first N samples wanted -> power-series long division or the recurrence. 4 X known only through values (numerical, noisy, irrational) -> Cauchy contour inversion by FFT on a circle of radius r in the ROC. 5 far-tail n large -> singularity analysis (Darboux, Flajolet-Odlyzko, saddle point). 6 X given by data samples of x already -> deconvolution, cepstrum, Wiener-Hopf factors. 7 certified result -> interval arithmetic on the contour sum or exact rational recursion.
Inverse Z decision features: rational or not, degree and clustering of poles (minimum separation delta, maximum multiplicity m), distance of the nearest singularity to the unit circle, causal versus two-sided ROC, number of samples wanted N, dynamic range of x[n] over the range, noise in X, and whether the answer is wanted as values, a closed form or an asymptotic law.
Cost model for inverse Z: one length-M FFT on a circle costs O(M log M) and returns M coefficients; long division costs O(N p) for a degree-p denominator and N outputs; state-space powers cost O(N n^2) by recursion or O(n^3 + N n^2) with a stored decomposition; Ho-Kalman costs O(L^2 K) for an SVD of an L by K Hankel matrix; residue methods cost O(p^2) to O(p^3) for root finding plus O(N p) for evaluation.
Closed-form-failure signs for inverse Z: nonrational X (square roots, logs, fractional powers of 1/z), repeated poles of multiplicity above 4 in double precision, poles within 1e-4 of each other, residue sizes differing by more than 1e8 across poles, denominators of degree above 20 in monomial basis, and X known only on a grid.
Two-method check for inverse Z: compute x[0..N-1] by the FFT-circle method with two radii r_1,r_2 or two sizes M and 2M and by the recurrence; accept when the agreement is within tolerance for n up to the largest index required; the forward Z transform of the result (round-trip) must match X at three test points in the ROC.
Precision law summary for inverse Z: the FFT-circle error is about u r^(-n) max|X| |ROC-amplification| plus the aliasing r^(-M) x[n+M]; the recurrence error grows like |max pole|^n relative growth of rounding perturbations when the pole outside the ROC side dominates; state-space powers lose cond(V) digits for eigenvector matrix V.

Power-Series Long Division And Recurrence Inversion:
Long division of N(w)/D(w), w=1/z, D(0)=1: x[n] = b[n] - sum over m=1 to p of d[m] x[n-m], with b[n]=0 for n>deg N and x[n]=0 for n<0; cost O(N p) flops for N outputs; exact in integer or rational arithmetic when coefficients are integers (D(0)=1 keeps the divisions out); verifies a closed-form residue result at the first terms.
Forward recursion stability: errors of the recurrence evolve with the characteristic roots of D, so the numerical error grows like rho_max^n/|x[n]| relative, where rho_max is the largest root modulus; stable when the true x[n] is dominated by the same root (causal ROC outside the largest pole), unstable when the sequence is a subdominant solution; checked: x[n+1]=2.5x[n]-x[n-1] started from x=1, 0.5 (true 0.5^n) with 1e-12 perturbation gives 1.47 at n=40.
Backward recursion for anticausal sequences: if the ROC is inside the smallest pole, run the recurrence in decreasing n from the high-order coefficients; error amplifies with the smallest root modulus in reverse, so the direction must match the ROC.
Miller backward recurrence for the minimal solution: to compute a subdominant sequence start from far index with arbitrary values and recur backward, then normalise by a known value (the ratio of the minimal to the dominant solution decays like (rho_min/rho_max)^n); error at index n is about (rho_min/rho_max)^(N-n) of the starting error, so N-n of 40 gives full double precision for ratio 0.3; standard for Bessel-type recurrences and rational x[n] with two real poles.
Olver's algorithm for inhomogeneous recurrences: solve the tridiagonal-like boundary value problem in a window with end conditions at index N and a normalisation, using Gaussian elimination in O(N) with a stopping rule that tracks the pivot growth; stable for minimal solutions where forward recursion fails.
Recurrence from holonomic (D-finite) generating function: if X satisfies a linear ODE with polynomial coefficients in z, the coefficients satisfy a P-recursive recurrence with polynomial coefficients in n of order equal to the ODE degree; evaluate x[n] in O(N) operations over the integers or rationals; or by binary splitting in O(M(N) log N) bit operations for huge n (M the multiplication cost).
Binary splitting for the n-th coefficient of a P-recursive sequence: write x[n] as an entry of a product of N polynomial matrices and multiply in a balanced tree; cost O(M(n log n) log n) bit operations versus O(n^2 log n) for the sequential form; used when n exceeds 1e4 and exact digits are wanted.
Newton iteration for power-series inverse and exponential: 1/D(w) mod w^N by the iteration g <- g(2 - D g) doubling the number of correct terms each step, cost O(M(N)) total with fast multiplication; exp and log of series by the same scheme; gives x[n] for a rational X with huge N without sequential recursion.
Fast series division by FFT multiplication: for N above about 1000 the division N(w)/D(w) of truncated series is done by Newton inversion and FFT multiplication with cost O(N log N); the rounding error is the FFT error O(u log N) times max|x| and is not safe when coefficients span more than 1e8 in magnitude (use number-theoretic transforms with exact integers).
Number-theoretic transform exact division: for integer coefficients below a bound B the result mod a prime P>2B*N is exact; chinese remainder with several primes gives exact big results; cost O(N log N) per prime.
Linear recurrence jump by polynomial arithmetic (Fiduccia): x[n] equals the linear combination of x[0..p-1] with the coefficients of w^n mod the characteristic polynomial; computed by repeated squaring modulo D, cost O(M(p) log n); gives a single far coefficient without computing the earlier ones.
Kitamasa and Bostan-Mori algorithm: x[n] = [w^n] N(w)/D(w) obtained by the recursion N(w)D(-w) over D(w)D(-w) halving the index at each step; cost O(M(p) log n) and constant memory O(p); handles n up to 1e18 modulo a prime.
Matrix-power evaluation of recurrence: x[n] = c^T A^n b with companion A; repeated squaring costs O(p^3 log n) for a dense A, O(p^2 log n) with a companion exploiting structure; floating-point rounding errors grow like cond of the power map, so use exact arithmetic when n is large.
Truncation of the long division tail: for a rational X with pole radius rho the remainder after N terms of the series decays like rho^N; choose N to reach tolerance eps as N = ceil(ln(eps/C)/ln(rho)); for rho 0.99 and eps 1e-10 this is 2300 samples.

Numerical Contour Inversion On Circles With FFT:
Cauchy circle inversion: x[n] = r^(-n)(1/M) sum over k=0 to M-1 of X(r e^(2 pi j k/M)) e^(2 pi j k n/M) is the M-point inverse DFT of the samples on |z|=r; exact up to aliasing x_hat[n] = sum over integers m of x[n+mM] r^(-mM) r^(0); cost O(M log M) per circle.
Aliasing error law of the circle method: for causal x with |x[n]| <= C rho^n, the error at index n<M is about x[n+M] r^(-M) of order C (rho/r)^M rho^n; requires r>rho; checked: X=1/((1-0.5/z)(1-0.9/z)), n=5: M=16, r=1 error 0.302 versus leading alias 0.246; M=32 error 0.0472 versus 0.0456; M=16, r=1.2 error 0.01345 versus 0.01332.
Choice of radius: total error budget is aliasing (rho/r)^M plus roundoff amplification u r^(-n); with target eps for all n<N set r = rho eps^(-1/M) so that (rho/r)^M = eps, valid when u r^(-N) stays below eps; for r=1 and rho=0.9 this needs M >= ln(1/eps)/ln(1/0.9), about 87 for eps 1e-4.
Roundoff amplification: the error in x[n] from rounding of X samples is about u max|X| r^(-n) times (log M factor); relative error grows like r^(-n) when r<1 (small radius) and shrinks for r>1; choose r>=1 when the ROC permits, otherwise accept the loss of n log10(1/r) digits and compensate by extended precision.
Contour radius near a pole: when the nearest pole has modulus rho close to the circle, the samples of X vary like 1/(r-rho) and the trapezoid error is only (rho/r)^M; M must satisfy M >= ln(1/eps)/(1-rho/r) approximately, so a pole at relative gap 0.01 and eps 1e-8 needs M about 1840 (checked arithmetic: 18.4/0.01).
Two-radius error estimator: compute x_hat from circles r_1 and r_2 both in the ROC; the difference at index n is about x[n+M](r_1^(-M) - r_2^(-M)) and serves as a computable aliasing bound without knowing x[n+M]; cost doubles.
Richardson on M for aliasing: x_hat_M[n] - x_hat_(2M)[n] approximates the alias x[n+M] r^(-M); subtract to obtain the next-order accuracy, since the alias of the 2M version is the next term; cost 1.5 times.
Contour inversion for two-sided sequences: the same sum on |z|=r gives x[n] for -M/2<n<M/2 with alias from both sides; the radius must lie in the annulus; the error is the largest of the two alias tails (rho_+/r)^(M/2) and (r/rho_-)^(M/2).
Complex-conjugate symmetry saving: for real x the samples at r e^(-j w) are conjugates, so only M/2+1 evaluations of X are needed and a real-input FFT of half cost computes x; cost saving factor 2.
Trapezoidal rule exponential convergence: for X analytic in an annulus rho<|z|<R the circle trapezoid with M points has relative error O((r_1/r_2)^M) in the annulus, which is geometrically convergent and spectral; the saturation level is the roundoff floor u max|X|/|x[n]| and cannot be improved by increasing M.
Adaptive circle radius for each index n: choose r_n minimising r^(-n) max over |z|=r of |X|, the saddle radius where r d/dr ln M(r) = n, with M(r) the maximum modulus estimated from the circle samples; gives relative error O(u) uniformly in n and avoids amplification; cost one circle per index range.
Cauchy estimate for coefficients at large n: |x[n]| <= r^(-n) max over the circle of |X|; the sharpest bound over r is attained at the saddle r_n where r d/dr ln M(r) = n; use this as an a priori bound for sizing the dynamic range before inverting.
Numerical Laurent expansion about an essential or branch singularity: for X with a branch cut inside the unit disc choose r larger than the singularities; coefficients are then exact up to aliasing; for singularities at radius larger than r they appear in the anticausal part and the result is the Laurent series of the other annulus.
Talbot-type contour for the Z side: when X has branch cuts across the unit circle deform the contour by the Laplace Talbot map mapped through z = e^(sT); convergence is about 1.3 digits per node as in the Laplace Talbot method (see the Laplace inverse fallback part); not checked for Z.

Lanczos, Abate-Whitt And Weeks Analogues For Z:
Lanczos or Fourier-series method for the Z side: since z = e^(sT) maps the Laplace Bromwich strip to circles, the Abate-Whitt Fourier series method (trapezoid on the Bromwich line, Euler summation of the alternating tail) becomes the circle trapezoid above; the Euler acceleration step corresponds to summing aliased terms with an alternating sign and halves the error per extra term.
Euler summation of the alias series: alias terms x[n+mM] r^(-mM) alternate in sign if the circle is replaced by shifting the sampling grid by half a sample (points r e^(2 pi j (k+1/2)/M)) which yields (-1)^m factors; using the binomial Euler average of the first K partial sums accelerates the alias bound from (rho/r)^M to about 2^(-K) times the first term (standard Abate-Whitt device, unchecked for Z).
Weeks-type expansion in Laguerre functions: expand x[n] = sum over k of a_k l_k[n] in the discrete Laguerre basis with parameter a and get a_k by FFT of X on the circle through the all-pass map; convergence geometric with rate set by the distance of the nearest singularity in the mapped plane; cost O(M log M); the parameter a is chosen by Weideman's rule to balance truncation and roundoff.
Generalised Laguerre to Z by bilinear map: the substitution z = (1+s)/(1-s) turns the unit disc into the left half plane so that the Laplace Weeks method applies; sensitivity of the Weeks coefficients is at the roundoff u times the integrand peak; method fails for sequences with sinusoidal components near the unit circle because the Laguerre expansion converges algebraically.
Pade acceleration of the alias sum: treat the sequence of circle-inversion estimates for different M as a sequence and apply the epsilon algorithm; the error contracts for analytic X; practical gain of 3 to 6 digits for r close to rho.
Talbot, Stehfest and Gaver analogues are Laplace methods: the Gaver-Stehfest value needs about 2.2 M digits of working precision for M terms and is for Laplace only; for sequences the analogue is the exact FFT method because the Z contour is compact: no counterpart of Stehfest is needed; failure note only.
Hankel contour for the exponential tail of sequences: for x[n] decaying like n^(-a) rho^n the loop integral around the branch cut returns the algebraic prefactor; implemented with Gauss-Laguerre quadrature of the discontinuity across the cut; the error is exponentially small in the number of nodes for analytic cut data (see the singularity analysis part).
Inverse Z from samples of X with random locations: when X is only known at scattered points inside the ROC, fit Laurent coefficients by least squares on the monomial basis or by a rational fit (AAA) and then invert the rational surrogate; ill conditioned for non-circular sampling, use a Faber or Chebyshev basis on the sampling region.
Inverse by regularised Fourier on a noisy circle: noise epsilon in X gives noise epsilon r^(-n) in x[n]; Tikhonov truncation of the FFT index (cut the highest frequencies in x) or low-pass in n restores stability; trade bias h^2 for variance epsilon^2 r^(-2n)/M.
Bromwich-like contour for the Z domain: for functions with branch cuts on the negative real axis use the circle of radius larger than the cut endpoint and add the cut integral separately; numerically separates the oscillatory term and the monotone term and removes the dominant error.

Partial Fractions With Clustered Poles And Their Alternatives:
Residue conditioning: for simple poles p_i the residue is N(p_i)/D'(p_i) with D'(p_i)=product over j not i of (p_i-p_j); condition number of the residue scales like 1/min separation to the power (cluster size - 1); with 6 poles within 1e-2 the residue amplitude is about 1e10 and cancellations lose 10 digits.
Repeated-pole formulas: a pole of multiplicity m yields terms binomial(n+k,k) p^n with coefficients from derivatives of order up to m-1; the derivative evaluation is unstable for m>4 in double precision (numerical differentiation of a high-order quotient); use exact arithmetic or the state-space route.
Splitting into clusters: group poles into clusters of radius below delta, compute the cluster as a lumped block with the matrix function f(A_c)=A_c^n of the small block; error O(delta^m) removed by evaluating the block Jordan or Schur form; cost O(sum m_c^3).
Companion-matrix power: x[n] = c^T C^n e_1 with the companion C of the denominator; stable only for normal-like C; the companion matrix is highly non-normal and sensitive (pseudospectrum large), so forward errors grow like kappa(V) rho^n for the eigenvector matrix V; fine for small n or when pole separation is large.
Schur-form matrix function: compute the Schur form A = Q T Q^* with a reordering into clusters (Bartels-Stewart, Parlett recurrence with block Sylvester solves) and evaluate A^n by the Schur-Parlett algorithm; backward stable for blocked clusters of controlled size; cost O(n^3) once, O(n^2) per power.
Krylov evaluation of A^n b: Arnoldi or Lanczos with m steps gives A^n b ~ V_m (H_m)^n e_1 ||b||; the error is bounded by the best polynomial approximation of t^n on the spectrum of A, geometric with rate set by the numerical range; cost O(m nnz(A) + m^2 n) for sparse A of size n; useful when A is large and sparse or the transfer function comes from a network.
Chebyshev polynomial evaluation of the n-th power: when the spectrum of A lies in [a,b] (real) use A^n = sum of the Chebyshev expansion of t^n, which converges in about sqrt(n) terms by the nature of the Chebyshev series of t^n (n-th power approximation error geometric after m>sqrt(n)); matrix-vector cost O(sqrt(n) nnz).
Contour integral matrix function: A^n b = (1/(2 pi j)) closed integral of z^n (zI-A)^(-1) b dz on a circle of radius r around the spectrum by trapezoid with M points, one sparse solve per point; error geometric in M; parallel in M; this is the circle method in state-space form and avoids eigenvalues entirely (see Contour methods for matrix functions in the matrix catalog).
Rational Krylov for A^n: use shift and invert (A - sigma I)^(-1) with poles distributed in the complement of the spectrum; convergence rate set by the logarithmic capacity of the spectrum and poles (Zolotarev numbers), much faster than polynomial Krylov for clustered spectrum; cost one sparse factorisation per shift.
Explicit partial fractions via the Lagrange-Hermite formula: x[n] = sum over poles of the polynomial in n times p^n; for distinct poles the unique stable evaluation uses barycentric weights computed through log-sum-exp to avoid overflow (weights w_i = 1/prod (p_i-p_j) computed in the log domain); useful when p up to 100 and separation exceeds 1e-2.
Stable computation of x[n] for complex conjugate pairs: use the real second-order form 2 |c| rho^n cos(n theta + phi) with c = residue; avoid separate complex conjugate evaluations; saves a factor 2 and keeps x real exactly.
Alternatives to rooting for the denominator: the Schur or lattice parametrisation of D by reflection coefficients is perfectly conditioned (|k|<1); the recursion for x[n] in the lattice form avoids root finding; failure when poles are cluster-near the unit circle (k near 1).
Aberth-Ehrlich and MPSolve polynomial rooting as the explicit residue prerequisite: cubic convergence per root with a posteriori inclusion discs (Gerschgorin type), cost O(p^2) per sweep and O(p) sweeps; certified inclusion radii give the residue error bound |r_i| <= |N|/(prod |p_i-p_j|) times radius ratio; use when explicit poles are needed to 1e-12 for clustered cases.
Diagnosis by pseudospectral radius: if the eps pseudospectral radius with eps=u ||D|| exceeds the unit circle, the roots computed in double precision cannot certify causality or stability; the residue-based inverse is then unreliable and only matrix-power or exact arithmetic results should be trusted.

Rational Reduction, Pade And State-Space Realisation Before Inversion:
Pade reduction of X(w): replace X by its [L/M] approximant with L+M+1 matched coefficients; the first L+M+1 values of x are reproduced exactly and later ones by the model; cost O(M^2) by Levinson; error in x[n] after the matched range is governed by the next Pade residual; fails with Froissart doublets in noise (see the Z part).
Ho-Kalman realisation from impulse response data: from the Hankel matrix H with entries x[i+j+1] of size L by K compute the SVD H = U S V^T and truncate to rank n; then A = S_n^(-1/2) U_n^T H_shift V_n S_n^(-1/2) with H_shift the Hankel matrix of x[i+j+2], B the first columns of S_n^(1/2) V_n^T and C the first rows of U_n S_n^(1/2); recovers an order-n realisation exactly for noiseless rank-n data; cost O(L K min(L,K)).
Eigensystem Realisation Algorithm (ERA, Juang-Pappa): the Ho-Kalman algorithm with the SVD truncation for noisy data and with the choice of L and K about N/2; error in the poles is O(noise/sigma_n) times condition number of the realisation; diagnostics are the Hankel singular values and the residual of the reconstructed impulse response.
Silverman realisation: for a rank-factorised Hankel matrix via row-reduction and permutation to find the minimal order realisation from exact data, cost O(n^3) but numerically fragile with noise; prefer SVD forms for numerical data.
Balanced truncation after realisation: compute the controllability and observability Gramians by Stein equations A P A^T - P + B B^T=0, then balance and truncate; Hankel singular values sigma_i give an a priori H-infinity error bound 2 sum_(k>r) sigma_k; cost O(n^3); needed to reduce a high-order realisation before computing the impulse response by matrix powers.
Impulse response from state space: x[n] = C A^(n-1) B for n>=1 and D for n=0; recursion s_(k+1)=A s_k costs n^2 per step (or n for banded and diagonal blocks); for a diagonalised system x[n] = sum c_i v_i^T b p_i^n costs n per sample; use the block diagonal Schur (real) form for stability and cost 2n per step.
Doubling and squaring for far indices: compute A^(2^k) by repeated squaring and apply to the state vector; cost O(n^3 log n) for index n, with growth of rounding error like log n u kappa; apply when n above 1e5 for a stable A; for A with spectral radius near 1 prefer exact arithmetic or extended precision.
Subspace identification (N4SID, MOESP): estimate realisation directly from input-output data through the projection of block Hankel matrices; each SVD costs O(L^2 N); results are consistent under white noise; failure when the excitation is not persistently exciting of sufficient order.
Matrix-valued X(z): Ho-Kalman works for MIMO with block Hankel matrices; the minimal order is the McMillan degree; cost O(mL pK min(mL,pK)) for m inputs and p outputs.
Minimum-phase and all-pass factorisation before inversion: if X = X_min X_ap the inverse transform is the convolution of the two component sequences; the all-pass part has unit modulus on the unit circle and acts as a pure delay-dispersion; the min-phase factor from the cepstrum.
Truncation to FIR by Hankel-norm optimality: the best FIR of order N for an IIR x[n] in the l2 sense is the truncation itself; for the best H-infinity FIR approximation solve a Nehari problem (cost O(n^3)) for the error equal to the Hankel singular value of the tail.
Conversion of a rational X(z) to a sum of exponentials with accuracy control: if a pole is clustered with a zero the residue is small and the term can be dropped with error |r_i| |p_i|^n/(1-|p_i|); drop a pole-zero pair when |p_i - z_j| < 1e-8 times the pole scale.

FFT-Based Deconvolution, Cepstrum And Homomorphic Methods:
Frequency-domain deconvolution: for y = h * x recover x = IFFT(FFT(y)/FFT(h)) with M>=len(y); noise blowup where |H(e^jw)| is small; Wiener regularisation X_hat = conj(H) Y/(|H|^2 + lambda) with lambda = noise-to-signal ratio, bias-variance trade-off; cost O(M log M); circular wrap-around is the aliasing error and is removed by padding to len(x)+len(h)-1.
Inverse of a causal minimum-phase filter by recursion: 1/H(z) is causal and stable iff H is minimum phase; the inverse coefficients follow from the recursion g[0]=1/h[0], g[n] = -(1/h[0]) sum over m=1 to n of h[m] g[n-m]; cost O(N p); fails (growing g) when H has a zero outside the unit circle.
Inverse of a non-minimum-phase filter: split into minimum phase and maximum-phase factors; the minimum-phase part is inverted causally, the maximum-phase part anticausally (stable noncausal inverse); realised by a finite delay D and FIR truncation with error geometric in D, rate max(|zeros inside|,1/|zeros outside|)^D.
Complex cepstrum: c[n] = IFFT(log X(e^jw)) with log = ln|X| + j arg, arg unwrapped; the sequence x is recovered by x = IFFT(exp(FFT(c))); aliasing error from the finite FFT is the cepstral tail beyond M/2, which decays like pole and zero radii^n/n.
Phase unwrapping failure modes: the unwrapped phase is wrong when the phase step between samples exceeds pi (zeros near the unit circle, sharp transitions); the symptom is a spurious linear-phase term that must be removed by estimating the delay n_0 = -arg X(e^(j pi))/pi; improve by an adaptive unwrapper (Tribolet) with step halving until the increment is below pi, cost growing with the density of zeros near the circle.
Zeros on the unit circle: log|X| diverges and the cepstrum is undefined; the cure is the exponential weighting x[n] r^n (shifting the zero off the circle) with r=0.995 to 0.9999, error amplification r^(-n) in the inverse; the practical cepstral deconvolution uses r close to 1 and a delay estimate.
Real cepstrum minimum-phase construction: c_hat[n] = c[n] for n=0, 2c[n] for 0<n<M/2, 0 for n>M/2, then H_min = exp(FFT(c_hat)); the magnitude is exactly |X|, the phase is the minimum phase one; aliasing error r^(-M) as stated; cost 4 FFTs.
Homomorphic deconvolution of convolution of two signals: cepstrum of the product is the sum of the cepstra, so separation by liftering (a window in the quefrency domain) removes one factor; success when the two cepstra have disjoint support in quefrency (for example the vocal tract versus the pitch pulses).
Blind deconvolution by cepstral zero-padding: use the fact that the complex cepstrum of a short FIR h has a decay 1/n, hence is separable from long signals; error of the separation proportional to the overlap of supports.
Deconvolution by Toeplitz solve: the convolution matrix is Toeplitz and the problem T x = y solved by Levinson (O(N^2)) or by the preconditioned conjugate gradient with circulant preconditioner (O(N log N) per iteration, rapid convergence for smooth symbols); the condition number of T is bounded by max|H|/min|H| of the symbol.
Tikhonov and truncated SVD regularisation of inverse convolution: x_lambda = (T^T T + lambda I)^(-1) T^T y, bias grows with lambda and variance is noise^2 times the sum of sigma_k^2/(sigma_k^2+lambda)^2; choose lambda by the discrepancy principle, the L-curve or generalised cross-validation; cost one FFT in the circulant case.
Sparse deconvolution (L1, matching pursuit, iterative shrinkage): minimise ||y - h*x||^2 + lambda ||x||_1 by ISTA with step 1/L and L = max|H|^2 (convergence rate O(1/k)), FISTA accelerates to O(1/k^2); each iteration costs two FFTs; recovers spikes when the support separation exceeds the Rayleigh limit and the relative noise is small (spike-train recovery guarantee of Candes-Fernandez-Granda, minimum separation 2/N, standard, unchecked here).
Prony-based inverse for spike trains: recover x[n] = sum c_k delta[n - n_k] from 2K Fourier samples by annihilating filters (Prony); exact in the noiseless case with cost O(K^3); condition improves with the separation in the exponent; noise breaks the method when the separation is below 1/N.
Wiener-Hopf deconvolution with causality constraint: the optimal causal filter has the transfer function [S_xy/G_-]_+ /G_+ where G_+ is the spectral factor of the observations; cost O(N log N) with cepstral factors; error equals the integral of the strictly anticausal part, unreducible.
Homomorphic phase recovery for min-phase check: test whether the signal is minimum phase by the identity c[n]=0 for n<0 up to tolerance of the complex cepstrum; an alternative numeric test is the Hilbert relation between log|X| and arg X (both computed by FFT) with the aliasing floor given above.

Inverse Of Long, Noisy Or Sampled Data And Truncation Estimates:
Noise amplification law: if the samples of X on |z|=r contain independent noise of standard deviation s, the coefficient x[n] has noise s r^(-n)/sqrt(M) per index; the signal-to-noise ratio of x[n] drops like r^n |x[n]|/s, so small circles destroy the tail; use the larger radius allowed by the ROC to preserve SNR.
Data windowing for inverse of long sequences: a sequence longer than M is recovered in blocks using overlap-add of the circle method with block size M and overlap L (L>=filter memory); aliasing control is the same as above with the block length; cost O((N/(M-L)) M log M).
Truncation tail estimate for inverse sums: the neglected part of the sum over n>=N of x[n] z^(-n) is bounded by |x[N]| |z|^(-N)/(1-rho/|z|) for geometric decay; compare the last few terms with the geometric extrapolation (ratio test) to certify the choice of N.
Tail extrapolation by an AR model: fit an AR model of order p to the last N/2 samples (Burg or covariance method) and extend the sequence; the error of the prediction grows like the largest root modulus; for decaying sequences it provides a stable extension and avoids the Gibbs ripple of truncation.
Truncated-sequence spectrum correction: the Fourier transform of the truncated sequence is the true one convolved with the Dirichlet kernel; apply a window or extrapolate to reduce the leakage by the factors in the windowing entries of the Z part.
Estimating the asymptotic tail from the first coefficients: fit a model x[n] ~ C n^(a) rho^n (1 + b/n) to the last few samples by least squares in log; parameters from the Domb-Sykes plot (see the Z part); error O(1/n^2) after the Richardson step; use when the sequence is known up to n=100 and values up to 1e4 are wanted.
Generating function extrapolation by Pade-Hermite: use the first N terms to build a [N/2/N/2] approximant of X, then compute x[n] for n>N from its rational recurrence; the extrapolated terms are accurate when the singular structure is polar and have errors growing like the neglected branch cut mass.
Differential approximants for singular series: X satisfies a linear ODE with polynomial coefficients of order K and degree d fitted to N terms, giving a P-recursive recurrence for the later coefficients and the critical exponent at the nearest singularity; recovers algebraic singularities (Guttmann, standard in series analysis).
Noisy sparse sequences: if x has few nonzero elements (compressed sensing) with N below the Nyquist count, use L1 minimisation on the partial FFT data (restricted isometry property needs about s log(N/s) samples for s spikes), recovery stable with error O(noise) times a constant; failure when the support is not random or the noise is large.
Low-rank recovery of Hankel structured sequences: a sequence of rank r (sum of r exponentials) can be recovered from O(r log^2 N) random samples by nuclear-norm minimisation on the Hankel matrix; solved by ADMM with an SVD per iteration; or by Cadzow alternating projections with cost O(N r L) per iteration; failure when poles are closer than 1/N.
Missing-data interpolation by Prony or Pade: given samples with gaps, fit the exponential model on contiguous segments (or by the matrix pencil with a gap-aware Hankel completion) then evaluate in the gaps; error proportional to noise times the model conditioning; fails when a gap exceeds the model memory p.
Kalman smoothing for streaming inverse Z: with a state-space model fit the sequence with a fixed-interval smoother; cost O(N n^3) in the generic form and O(N n^2) with sequential processing; the covariance output provides the uncertainty of every x[n].
Inverse Z for probability generating functions: x[n] = Pr(N=n) is non-negative and sums to 1; use the circle method at r=1 (PGF analytic on the closed disc) with M=2^k >= max support; negativity of an inverted value below -u certifies numerical error; mass-preserving renormalisation sum x = X(1) = 1; cost O(M log M).
Probability tails by the saddle-point radius: choose the radius as the saddle of ln X(r) - n ln r (equal to the mean matched exponential tilting) to reduce the relative error of the tail probability; the tilted circle makes the integrand roughly constant in phase and gives about u relative accuracy uniformly (Daniels, Abate-Whitt, standard).

Asymptotics, Singularity Analysis And Tail Laws:
Darboux method: if X(w) = (1-w/w_0)^(-a) g(w) with g analytic in a larger disc then x[n] ~ g(w_0) n^(a-1) w_0^(-n)/Gamma(a) (1+ O(1/n)); the same with several singularities on the radius of convergence adds sinusoidal oscillations of n; valid for a not a non-positive integer; see discrete limits-and-asymptotics.
Flajolet-Odlyzko transfer theorem: for delta-domain analytic X with local expansion X ~ (1-w/w_0)^(-a) the coefficients satisfy x[n] ~ w_0^(-n) n^(a-1)/Gamma(a) with relative error O(1/n); applies to logarithmic factors with terms n^(a-1)(ln n)^b; failure when a Delta-domain does not exist (natural boundary).
Saddle point method for entire or fast-growing X: x[n] ~ X(r_n) r_n^(-n)/sqrt(2 pi b(r_n)) with r_n the root of r X'(r)/X(r)=n and b the second derivative of the log; error O(1/n) for admissible (Hayman) functions; fails when the saddle is not unique (multiple saddles on the circle give oscillations).
Hayman admissibility: if X is of Hayman class the above expansions hold with relative error O(n^(-1/2)) in the Gaussian form; checked class includes exp, products and compositions; the diagnostic is the minimum of the modulus on the circle only at the real axis.
Meinardus theorem for partitions-type X(w) = prod (1-w^k)^(-a_k): asymptotics from the Dirichlet series of the exponents; the classical Hardy-Ramanujan p(n) ~ exp(pi sqrt(2n/3))/(4 n sqrt 3) follows (standard, unchecked).
Circle method (Hardy-Littlewood-Ramanujan): near-root-of-unity major arcs on |z|=r produce the main terms and the minor arcs bound the rest; used for coefficients of modular-type generating functions; gives the exact formula for partitions (Rademacher), with error that shrinks as O(n^(-1/4)) truncated after N terms; use when X is modular.
Rational X asymptotics: x[n] = sum over dominant poles of polynomial times p^n; the error after keeping the K largest poles is O(|p_(K+1)|^n); the diagnosis of dominance ratio rho_2/rho_1 decides when the asymptotic is accurate: n>ln(1/eps)/ln(rho_1/rho_2).
Mellin-Perron and Mellin transform for sums over multiplicative structure: for sequences from Dirichlet generating functions use Perron's formula and a rectangle contour; error from the truncation of the height T is O(x ln x/T); standard in number-theoretic coefficient extraction.
Tauberian theorems: if x[n]>=0 and X(w) ~ (1-w)^(-a) as w approaches 1 from below then the partial sums behave like n^a/Gamma(a+1) (Hardy-Littlewood-Karamata); the conclusion is only about averages, not about x[n] itself unless the monotonicity condition holds.
Ratio and root diagnostics for the dominant singularity: when asymptotic estimates are used with numerical coefficients compare x[n+1]/x[n] with rho^(-1)(1+(a-1)/n); mismatch above 5 percent at n=100 signals the wrong exponent or a nearby second singularity.
Inverse Z of delayed and shifted data: x[n-d] is the same inverse with an index shift; fractional delay maps to sinc interpolation of the integer-delay sequence with error decaying like 1/n for the ideal sinc (use windowed sinc or Thiran allpass to limit the tail).
Matrix asymptotics: A^n ~ lambda^n (right eigenvector)(left eigenvector)^T/(left^T right) for a simple dominant eigenvalue; relative error O((|lambda_2|/|lambda|)^n) and a transient growth bounded by the Kreiss constant for non-normal A; Jordan blocks give polynomial prefactors n^(m-1) lambda^n/(m-1)!.
Warning on circular asymptotics: Darboux or Flajolet-Odlyzko estimates are in the exponent n, not uniform in x; checked numerically by comparison with the exact coefficient and the first correction O(1/n) before use.

Validated Numerics, Round-Trip Checks And Certification:
Round-trip check: the forward Z transform of the computed x[0..N-1] evaluated at three points |z|>rho must equal X(z) to within the tail bound plus the roundoff; a failure above 1e-8 relative localises a defective index range by comparing partial sums.
Interval Cauchy contour: evaluating X on the contour with interval arithmetic and summing with the rigorous aliasing bound C (rho/r)^M yields a certified enclosure of x[n]; the cost is a factor 5 to 20 over floating point and the width of the enclosure is dominated by the dependency problem (use Taylor models for the sum).
Arb ball arithmetic style rigour: x[n] by the balanced residue sum with mid-radius balls tracks error bounds automatically; the failure mode is overestimation in cancellation, controlled by raising the working precision by the log10 of the largest residue.
Exact rational recursion: for integer polynomial N and D with D(0)=1 the coefficients x[n] are integers and the recurrence is exact; growth of the integer size is about n log2(rho) bits; check floating-point results against exact values at n=10, 100, 1000.
A posteriori residual for rational inverses: substitute x into D(w) X_hat(w) - N(w) and examine the coefficients to order N; the residual is zero to roundoff when the recursion is correct; the residual sequence is an exact backward error for the computed result.
Backward error of the circle method: the computed x_hat is the exact inverse of a perturbed X with relative perturbation O(u log M); the forward error is cond times this where cond = r^(-n) max|X|/|x[n]| as given above; report both.
Condition number of inversion at index n: kappa_n = max_(|z|=r) |X| r^(-n)/|x[n]|, minimised over r in the ROC (Cauchy bound); a value above 1/u means the entry cannot be computed to any digit with that radius; exploit the freedom of r or use extended precision.
Comparison of two independent methods: circle FFT at r=rho(1+delta) versus the recurrence/Fiduccia power at the same index, agreement within tolerance at n=N/4, N/2, N and a randomly chosen index; disagreement indicates the wrong ROC (the recurrence assumes causality).
Regression anchors: x[n] = (0.9^(n+1) - 0.5^(n+1))/0.4 for X = 1/((1-0.5/z)(1-0.9/z)) gives x[5] = (0.531441 - 0.015625)/0.4 = 1.28954, matching the recursion x[n] = 1.4 x[n-1] - 0.45 x[n-2] with x[0]=1, x[1]=1.4.
Stability anchors for recurrences: the recursion x[n]=1.4x[n-1]-0.45x[n-2] has characteristic roots 0.9 and 0.5 and is stable forward for the dominant solution; the same recursion run backward blows up at rate 1/0.5 per step for the minimal-solution content.
Unit tests for the contour method: use a pure delay X=z^(-k) (circle returns a one-hot x with error u), X=1/(1-a/z) (geometric, the alias law above), a two-sided annulus sequence, and a pole at 0.99 (checks that M must grow like 1/(1-rho)).

Standard Routines And Known Failure Cases (Inverse Z):
Routine - FFT circle inversion: sample X at M points of radius r, inverse FFT, scale by r^(-n); parameters M and r chosen from the aliasing and amplification laws above; error estimators the two-radius difference and Richardson on M; known failure when the ROC is unknown or when X has a pole on the circle.
Routine - polynomial long division with exact arithmetic: use for rational X with integer coefficients and moderate N; known failure when the number of digits grows beyond memory for N above 1e5.
Routine - state-space power with Schur form: use for high degree or clustered poles; backward stable; known failure when A has eigenvalues on the unit circle with Jordan blocks (polynomial growth, sensitivity to perturbation like eps^(1/m)).
Routine - residue method with certified roots: Aberth-Ehrlich (MPSolve) roots with inclusion discs then residues by the barycentric form; known failure for multiplicity above 4 in double precision.
Routine - cepstral deconvolution: log of FFT, unwrap, fold, exp; known failure with zeros on or very near the unit circle and with phase wrapping errors.
Routine - Ho-Kalman or ERA realisation: SVD of the Hankel matrix; known failure when the Hankel singular value gap is smaller than the noise.
Routine - Levinson-Durbin for AR extension: O(p^2); known failure when the autocorrelation matrix is nearly singular (poles on the circle).
Counterexample - zero crossing of the unit circle: X = 1/(1 - z^(-1)) has a pole on the unit circle and no unit-circle inverse by FFT (aliasing does not decay, alias error r^(-M) with r=1 stays 1); the cure is r=1.01 and the removal of the geometric factor.
Counterexample - clustered poles: six poles within 1e-2 of 0.95 give residues of size 1e10 and a loss of 10 digits; the state-space Schur block form recovers 14 digits because it never forms residues.
Counterexample - non-minimum-phase deconvolution: the causal recursion for 1/H with a zero at 1.1 diverges as 1.1^n; the cure is the two-sided split with a truncated anticausal part.
Counterexample - wrong ROC: the same X=1/(1-0.9/z) inverts to 0.9^n u[n] for |z|>0.9 and to -0.9^n u[-n-1] for |z|<0.9; an FFT-circle with r=0.5 returns the second answer only if aliasing is accounted for as anticausal, otherwise the output is the causal one wrapped incorrectly; always attach the ROC.
Counterexample - M too small for a pole near the circle: with rho=0.99, r=1, M=64 the aliasing 0.99^64=0.53 of the value; no useful digit; the law M ~ ln(1/eps)/(1-rho/r) needs M about 1840 for eps 1e-8.

Inverse Z Cross References And Sibling Catalog Pointers:
Z solution of recurrences: see the difference-equations catalog under adv-math-calc/discrete/calculus/difference-equations and the discrete-summation catalog for the exact solution of linear and P-recursive recurrences; this part only adds numerical fallbacks.
DFT, DTFT and FFT fallbacks: see the dtft-and-sampling, dft-transforms and fft-algorithms catalogs under adv-math-calc/discrete/transformations for aliasing, zero-padding and prime-length FFTs used by the circle method; not duplicated.
Laplace inverse fallbacks: see the Laplace inverse fallback part for Talbot, Weeks, de Hoog, Stehfest and the precision laws, of which the circle method above is the Z analogue.
Forward Z fallbacks: see the Z fallback part (truncated evaluation, Prony, Steiglitz-McBride, Jury, chirp-z, quantisation) for the forward direction and stability tests.
Asymptotics of coefficients: Darboux, singularity analysis and saddle point are stated here at entry level; the full catalogue is the discrete limits-and-asymptotics catalog.
Partial fractions and residues: the exact decomposition rules and the residue theorem are in the partial-fractions and residues fallback parts and catalogs; this part states only the clustered-pole and conditioning cases.
Functional approximation: polynomial, rational and spline approximants are in the functional-approx catalog under adv-math-calc/math/functional-approx; entries here use them by name only.

Further Inverse Z Methods For Special Structure And High Performance:
Toeplitz-plus-Hankel and circulant embedding: x[n] for a rational symbol with banded structure can be recovered by embedding in a circulant of size M>=N+p and solving by FFT; cost O(M log M); the error is the wrap-around of the impulse response tail, geometric in M with the pole radius.
Overlap-save inverse for streaming filters: realise the inverse of 1/D(z) as an IIR block recursion with block FFT, using the state-transfer matrix A^B for block size B; cost O(B log B + p^2) per block; stable for stable D and loses accuracy like cond of A^B for large B.
Parallel-prefix evaluation of recurrences: x[n] = a_n x[n-1] + b_n is a linear map composition; a parallel scan over 2x2 affine maps evaluates all n in O(N) work and O(log N) depth; rounding error grows like log N u times the condition of the products; the same applies for order p with p+1 by p+1 matrices.
Block-Toeplitz Levinson inverse for MIMO: matrix-valued recurrence with matrix reflection coefficients; cost O(m^3 p^2) for m channels and order p; fails when the matrix autocorrelation is singular (coincident poles across channels).
Inverse by generating-function differentiation: x[n] = (1/n!) d^n/dw^n X(w) at w=0, evaluated by automatic Taylor arithmetic (jets) of order N at cost O(N^2) per forward pass, or O(N log N) with FFT-based series arithmetic; no contour and no roots; exact in exact arithmetic; error accumulates only by roundoff, relative growth about N u for rational X.
Taylor-mode automatic differentiation for non-rational X: compose elementary series (exp, log, power, sqrt) by the Newton and recurrence formulas (for exp: n E[n] = sum over k of k X[k] E[n-k]); cost O(N^2) per composition in the naive form; verified behaviour is exact coefficients up to rounding for functions analytic at w=0.
Lagrange inversion for compositional inverses: if X(w) = f(g(w)) with known series f,g and g(0)=0, g'(0) nonzero, then the coefficients of the compositional inverse follow from [w^n] g^(-1)(w) = (1/n)[t^(n-1)] (t/g(t))^n; cost O(N^2) via series powers; used for implicit generating functions and tree-type enumerations.
Kernel summation by exponential splitting: a long-memory kernel x[n] ~ n^(-a) is approximated by a sum of K exponentials rho_k^n with K = O(log(1/eps) log N) so that convolution with x uses O(K) per sample recursion; accuracy eps uniformly on [1,N] (Beylkin-Monzon style, unchecked for this exact count).
Rational reduction with a posteriori error: after balanced truncation to order r compute the l1 error bound of the impulse response as sum over n of |x[n]-x_r[n]| <= (the H-infinity bound) times sqrt(N) at worst for N samples; use the bound to choose r such that the tail error is below the target.
Lattice inverse by Schur recursion: from the autocorrelation sequence recover reflection coefficients and the inverse filter; every step has |k_m|<1 for a valid positive definite sequence; a step with |k_m| at or above 1 gives a diagnostic of non-positive-definiteness (noise or truncation).
Variable-radius circle method for exponentially varying coefficients: split the index range into dyadic blocks [2^j, 2^(j+1)) and use a separate circle radius r_j (the saddle radius) for each block, cost O(M log M) per block; this keeps the relative error near u across the whole range even for coefficients varying by 100 orders of magnitude.
Exact big-number coefficient by modular FFT: for integer-coefficient rational X the n-th coefficient mod several primes by the Bostan-Mori recursion, combined by the Chinese remainder theorem; cost O(M(p) log n) per prime; needed when the coefficients exceed 2^53.
Sensitivity of the inverse to coefficient perturbations: for X = N/D with root p_i the change of x[n] due to dD_k equals n p_i^(n-1) times the pole shift dp_i times residue; the relative error grows linearly in n times the pole shift, so a pole error of 1e-10 at n=1e4 gives a relative error 1e-6; use this as a diagnostic of the needed pole accuracy for a target n.
Poles outside the unit circle with causal inverse: x[n] grows geometrically and the FFT circle with r>rho is the only choice; the dynamic range rho^n is the main difficulty and requires scaling or logarithmic representation of x[n] (store mantissa and exponent) to avoid overflow beyond n about 700/ln(rho) in double precision.
Logarithmic-scale evaluation of coefficients: compute ln|x[n]| directly from the saddle point formula or from log-sum-exp over residues in the complex logarithm form; avoids overflow and underflow; error in the log equals the relative error of x[n]; exact sign and phase are tracked separately.
Time-varying (periodically varying) systems: lift to a block system over the period P and invert the monodromy matrix function; the eigenvalues of the product of P transition matrices (Floquet multipliers) replace poles; cost O(P n^3); stable inverse only when the Floquet multipliers are inside the disc.
Ensemble and uncertainty propagation: for coefficient uncertainty use polynomial chaos or Monte Carlo on the pole locations and propagate through the closed form or the recursion; the standard error decays like 1/sqrt(K) for K samples; stratify by pole region when the uncertainty set straddles the unit circle.
