Constant Multiple Rule: integral(c * f(x) dx) -> c * integral(f(x) dx)
Sum Rule: integral((f(x) + g(x)) dx) -> integral(f(x) dx) + integral(g(x) dx)
Difference Rule: integral((f(x) - g(x)) dx) -> integral(f(x) dx) - integral(g(x) dx)
Integration by Parts (Product Opposite): integral(f(x) * g'(x) dx) -> f(x) * g(x) - integral(f'(x) * g(x) dx)
Quotient Integration by Parts: integral(f'(x) / g(x) dx) -> f(x) / g(x) + integral(f(x) * g'(x) / g(x)**2 dx)
Reciprocal Derivative Rule: integral(-f'(x) / (f(x)**2) dx) -> 1 / f(x) + C
Inverse Function Integration (Laisant): integral(f**(-1)(y) dy) -> y * f**(-1)(y) - F(f**(-1)(y)) + C, where F' = f
u-Substitution (Chain Rule Opposite): integral(f'(g(x)) * g'(x) dx) -> f(g(x)) + C
Power Rule (n != -1): integral(f(x)**n * f'(x) dx) -> f(x)**(n+1) / (n+1) + C
Logarithmic Rule (n = -1): integral(f'(x) / f(x) dx) -> ln(|f(x)|) + C
Exponential Chain Opposite: integral(f'(x) * e**f(x) dx) -> e**f(x) + C
Triple Integration by Parts: integral(f' * g * h dx) -> f * g * h - integral(f * g' * h dx) - integral(f * g * h' dx)
Repeated Integration by Parts (Tabular / Bernoulli): integral(u * v^(n) dx) -> sum(k=0..n-1) (-1)**k * u^(k) * v^(n-1-k) + (-1)**n * integral(u^(n) * v dx)
Sum Rule (n terms): integral((f1 + f2 + ... + fn) dx) -> integral(f1 dx) + integral(f2 dx) + ... + integral(fn dx)
Linearity: integral((a*f(x) + b*g(x)) dx) -> a * integral(f(x) dx) + b * integral(g(x) dx)
Parametric Integration: integral(y dx) -> integral(y(t) * x'(t) dt)
Exact Differential (Implicit Opposite): integral(M dx + N dy) -> F(x, y) + C, when dM/dy = dN/dx (dF/dx = M, dF/dy = N)
Fundamental Theorem Part 1: integral(a..x) f'(t) dt -> f(x) - f(a)
Fundamental Theorem Part 2 (Newton-Leibniz): integral(a..b) f'(x) dx -> f(b) - f(a)
Leibniz Integral Rule Opposite (Feynman's Trick): d/da integral(c..d) F(a, x) dx = integral(c..d) (dF/da) dx -> integrate wrt a to recover integral(c..d) F(a, x) dx


Integrals Table:

| expression | integral |
|------------|----------|
| **Constants and powers** | |
| 0 | C |
| 1 | x + C |
| k (constant) | k * x + C |
| x | x**2 / 2 + C |
| x**2 | x**3 / 3 + C |
| x**3 | x**4 / 4 + C |
| x**n (n != -1) | x**(n+1) / (n+1) + C |
| 1 / x | ln(\|x\|) + C |
| 1 / x**2 | -1 / x + C |
| 1 / x**n (n != 1) | -1 / ((n-1) * x**(n-1)) + C |
| sqrt(x) | (2/3) * x**(3/2) + C |
| cbrt(x) | (3/4) * x**(4/3) + C |
| x**(1/n) | (n / (n+1)) * x**((n+1)/n) + C |
| 1 / sqrt(x) | 2 * sqrt(x) + C |
| 1 / x**(2/3) | 3 * cbrt(x) + C |
| 1 / x**(3/2) | -2 / sqrt(x) + C |
| **Exponentials** | |
| e**x | e**x + C |
| e**(k*x) | e**(k*x) / k + C |
| e**(-x) | -e**(-x) + C |
| x * e**(x**2) | (1/2) * e**(x**2) + C |
| e**(x**2) | (sqrt(pi)/2) * erfi(x) + C |
| f'(x) * e**f(x) | e**f(x) + C |
| a**x (a > 0, a != 1) | a**x / ln(a) + C |
| a**(k*x) | a**(k*x) / (k * ln(a)) + C |
| f'(x) * a**f(x) | a**f(x) / ln(a) + C |
| x * e**x | (x - 1) * e**x + C |
| (x + 1) * e**x | x * e**x + C |
| x**x * (ln(x) + 1) | x**x + C |
| x**x | no elementary closed form; series sum_(n=0..inf) integral(x**n * ln(x)**n / n! dx) |
| **Logarithms** | |
| ln(x) | x * ln(x) - x + C |
| ln(\|x\|) | x * ln(\|x\|) - x + C |
| ln(k*x) | x * ln(k*x) - x + C |
| ln(x) + 1 | x * ln(x) + C |
| f'(x) / f(x) | ln(\|f(x)\|) + C |
| ln(x**n) | n * (x * ln(x) - x) + C |
| log_b(x) | (x * ln(x) - x) / ln(b) + C |
| 1 / (x * ln(b)) | log_b(\|x\|) + C |
| log10(x) | (x * ln(x) - x) / ln(10) + C |
| log2(x) | (x * ln(x) - x) / ln(2) + C |
| 1 / (x * ln(x)) | ln(\|ln(x)\|) + C |
| ln(ln(x)) | x * ln(ln(x)) - li(x) + C |
| x * ln(x) | (x**2 / 2) * ln(x) - x**2 / 4 + C |
| ln(x)**2 | x * ln(x)**2 - 2*x*ln(x) + 2*x + C |
| **Trigonometric** | |
| sin(x) | -cos(x) + C |
| cos(x) | sin(x) + C |
| tan(x) | -ln(\|cos(x)\|) + C = ln(\|sec(x)\|) + C |
| cot(x) | ln(\|sin(x)\|) + C |
| sec(x) | ln(\|sec(x) + tan(x)\|) + C |
| csc(x) | -ln(\|csc(x) + cot(x)\|) + C = ln(\|tan(x/2)\|) + C |
| sec(x)**2 | tan(x) + C |
| csc(x)**2 | -cot(x) + C |
| sec(x) * tan(x) | sec(x) + C |
| csc(x) * cot(x) | -csc(x) + C |
| sin(k*x) | -cos(k*x) / k + C |
| cos(k*x) | sin(k*x) / k + C |
| tan(k*x) | -ln(\|cos(k*x)\|) / k + C |
| f'(x) * cos(f(x)) | sin(f(x)) + C |
| f'(x) * sin(f(x)) | -cos(f(x)) + C |
| f'(x) * sec(f(x))**2 | tan(f(x)) + C |
| sin(x)**2 | x/2 - sin(2*x)/4 + C |
| cos(x)**2 | x/2 + sin(2*x)/4 + C |
| sin(2*x) | -cos(2*x) / 2 + C = sin(x)**2 + C |
| **Inverse trigonometric** | |
| asin(x) | x * asin(x) + sqrt(1 - x**2) + C |
| acos(x) | x * acos(x) - sqrt(1 - x**2) + C |
| atan(x) | x * atan(x) - (1/2) * ln(1 + x**2) + C |
| acot(x) | x * acot(x) + (1/2) * ln(1 + x**2) + C |
| asec(x) | x * asec(x) - sign(x) * ln(\|x + sqrt(x**2 - 1)\|) + C |
| acsc(x) | x * acsc(x) + sign(x) * ln(\|x + sqrt(x**2 - 1)\|) + C |
| 1 / sqrt(1 - x**2) | asin(x) + C |
| -1 / sqrt(1 - x**2) | acos(x) + C |
| 1 / (1 + x**2) | atan(x) + C |
| -1 / (1 + x**2) | acot(x) + C |
| 1 / (\|x\| * sqrt(x**2 - 1)) | asec(x) + C |
| -1 / (\|x\| * sqrt(x**2 - 1)) | acsc(x) + C |
| f'(x) / sqrt(1 - f(x)**2) | asin(f(x)) + C |
| f'(x) / (1 + f(x)**2) | atan(f(x)) + C |
| **Hyperbolic** | |
| sinh(x) | cosh(x) + C |
| cosh(x) | sinh(x) + C |
| tanh(x) | ln(cosh(x)) + C |
| coth(x) | ln(\|sinh(x)\|) + C |
| sech(x) | atan(sinh(x)) + C = 2 * atan(e**x) + C |
| csch(x) | ln(\|tanh(x/2)\|) + C |
| sech(x)**2 | tanh(x) + C |
| csch(x)**2 | -coth(x) + C |
| sech(x) * tanh(x) | -sech(x) + C |
| csch(x) * coth(x) | -csch(x) + C |
| sinh(k*x) | cosh(k*x) / k + C |
| cosh(k*x) | sinh(k*x) / k + C |
| f'(x) * cosh(f(x)) | sinh(f(x)) + C |
| f'(x) * sinh(f(x)) | cosh(f(x)) + C |
| f'(x) * sech(f(x))**2 | tanh(f(x)) + C |
| **Inverse hyperbolic** | |
| asinh(x) | x * asinh(x) - sqrt(x**2 + 1) + C |
| acosh(x) | x * acosh(x) - sqrt(x**2 - 1) + C, x > 1 |
| atanh(x) | x * atanh(x) + (1/2) * ln(1 - x**2) + C, \|x\| < 1 |
| acoth(x) | x * acoth(x) + (1/2) * ln(x**2 - 1) + C, \|x\| > 1 |
| asech(x) | x * asech(x) + asin(x) + C, 0 < x < 1 |
| acsch(x) | x * acsch(x) + sign(x) * asinh(x) + C, x != 0 |
| 1 / sqrt(x**2 + 1) | asinh(x) + C = ln(x + sqrt(x**2 + 1)) + C |
| 1 / sqrt(x**2 - 1) | acosh(x) + C = ln(\|x + sqrt(x**2 - 1)\|) + C |
| 1 / (1 - x**2) | atanh(x) + C (\|x\| < 1); acoth(x) + C (\|x\| > 1); (1/2)*ln(\|(1+x)/(1-x)\|) + C |
| 1 / (x * sqrt(1 - x**2)) | -asech(x) + C, 0 < x < 1 |
| 1 / (\|x\| * sqrt(1 + x**2)) | -acsch(x) + C, x != 0 |
| **Absolute value, sign, rounding** | |
| \|x\| | x * \|x\| / 2 + C = (1/2) * sign(x) * x**2 + C |
| sign(x) | \|x\| + C |
| x / \|x\| | \|x\| + C |
| floor(x) | x * floor(x) - floor(x) * (floor(x) + 1) / 2 + C |
| ceil(x) | x * ceil(x) - ceil(x) * (ceil(x) - 1) / 2 + C |
| round(x) | piecewise linear antiderivative on half-integer intervals |
| frac(x) = x - floor(x) | x**2 / 2 - x * floor(x) + floor(x) * (floor(x) + 1) / 2 + C |
| **Special functions** | |
| erf(x) | x * erf(x) + e**(-x**2) / sqrt(pi) + C |
| erfc(x) | x * erfc(x) - e**(-x**2) / sqrt(pi) + C |
| (2 / sqrt(pi)) * e**(-x**2) | erf(x) + C |
| sin(x) / x | Si(x) + C |
| cos(x) / x | Ci(x) + C |
| e**x / x | Ei(x) + C |
| 1 / ln(x) | li(x) + C |
| Gamma(x) * psi(x) | Gamma(x) + C |
| psi(x) (digamma) | ln(Gamma(x)) + C |
| psi_1(x) (trigamma) | psi(x) + C |
| W(x) (Lambert W) | x * (W(x) - 1 + 1/W(x)) + C = (W(x)**2 - W(x) + 1) * e**(W(x)) + C |
| W'(x) | W(x) + C |
| **Common combinations** | |
| x**n * e**x | e**x * sum_(k=0..n) (-1)**k * n!/(n-k)! * x**(n-k) + C (n >= 0 integer); -(-1)**(-n) * Gamma(n+1, -x) + C |
| (n * x**(n-1) + x**n) * e**x | x**n * e**x + C |
| e**x * sin(x) | e**x * (sin(x) - cos(x)) / 2 + C |
| e**x * cos(x) | e**x * (sin(x) + cos(x)) / 2 + C |
| x * sin(x) | sin(x) - x * cos(x) + C |
| x * cos(x) | cos(x) + x * sin(x) + C |
| tan(x) / x | no elementary closed form; series sum_(n=1..inf) (-1)**(n-1) * 2**(2n)*(2**(2n)-1)*B_(2n) * x**(2n-1) / ((2n-1)*(2n)!) + C |
| ln(x) / x | ln(x)**2 / 2 + C |
| 1 / (x + 1)**2 | -1 / (x + 1) + C = x / (x + 1) + C' |
| x / (x + 1) | x - ln(\|x + 1\|) + C |
| 1 / (1 + x**2)**2 | x / (2*(1 + x**2)) + (1/2) * atan(x) + C |
| x / sqrt(x**2 + 1) | sqrt(x**2 + 1) + C |
| sqrt(x**2 + 1) | (x/2) * sqrt(x**2 + 1) + (1/2) * asinh(x) + C |
| -x / sqrt(1 - x**2) | sqrt(1 - x**2) + C |
| sqrt(1 - x**2) | (x/2) * sqrt(1 - x**2) + (1/2) * asin(x) + C |
| f'(x) / (2 * sqrt(f(x))) | sqrt(f(x)) + C |
| 1 / (sin(x) * cos(x)) | ln(\|tan(x)\|) + C |
| 1 / (1 + e**(-x)) (sigmoid) | ln(1 + e**x) + C = softplus(x) + C |
| s(x) * (1 - s(x)) | s(x) + C |
| ln(1 + e**x) (softplus) | -Li_2(-e**x) + C |
| 1 - tanh(x)**2 | tanh(x) + C |
| 1 / (a**2 + x**2) | (1/a) * atan(x/a) + C |
| 1 / (x**2 - a**2) | (1/(2*a)) * ln(\|(x - a)/(x + a)\|) + C |
| 1 / sqrt(a**2 - x**2) | asin(x/a) + C |
| sqrt(a**2 - x**2) | (x/2) * sqrt(a**2 - x**2) + (a**2 / 2) * asin(x/a) + C |

Higher-order patterns (n-fold repeated integral):

| expression | n-fold integral (I^n f)(x) |
|------------|----------------------------|
| Cauchy repeated integral formula | I^n f(x) = (1 / (n-1)!) * integral(a..x) (x - t)**(n-1) * f(t) dt |
| x**m | m! / (m+n)! * x**(m+n) + polynomial of degree n-1 |
| e**(k*x) | e**(k*x) / k**n + polynomial of degree n-1 |
| C**x | C**x / ln(C)**n + polynomial of degree n-1 |
| ln(x) | x**n / n! * (ln(x) - H_n) + polynomial of degree n-1 |
| 1 / x (for n >= 1) | x**(n-1) / (n-1)! * (ln(\|x\|) - H_(n-1)) + polynomial of degree n-1 |
| sin(x) | sin(x - n*pi/2) + polynomial of degree n-1 |
| cos(x) | cos(x - n*pi/2) + polynomial of degree n-1 |
| sinh(x) | sinh(x) for even n, cosh(x) for odd n (+ polynomial of degree n-1) |
| cosh(x) | cosh(x) for even n, sinh(x) for odd n (+ polynomial of degree n-1) |

==================== ADVANCED ====================

Notation: s(x) = 1/(1+e**(-x)) (sigmoid); softplus(x) = ln(1+e**x); Phi = standard normal CDF; phi = standard normal PDF = e**(-x**2/2)/sqrt(2*pi); psi = digamma; psi_m = polygamma of order m (psi_1 = trigamma); gamma_E = Euler-Mascheroni constant; Li_n = polylogarithm; delta_ij = Kronecker delta; delta(x) = Dirac delta; H(x) = Heaviside step.


Advanced Integration Rules:

Second Integration by Parts (n=2): integral(f(x) * g''(x) dx) -> f(x) * g'(x) - f'(x) * g(x) + integral(f''(x) * g(x) dx)
Cauchy Formula for Repeated Integration (Faa di Bruno Opposite): I^n f(x) -> (1/(n-1)!) * integral(a..x) (x - t)**(n-1) * f(t) dt
Taylor Theorem with Integral Remainder: f(x) - sum_(k=0..n) f^(k)(a)/k! * (x-a)**k -> (1/n!) * integral(a..x) (x - t)**n * f^(n+1)(t) dt
Inverse Function Integral (Laisant / Young): integral(a..b) f(x) dx + integral(f(a)..f(b)) f**(-1)(y) dy -> b*f(b) - a*f(a)
Parametric Arc-Length & Area: L = integral(t0..t1) sqrt(x'(t)**2 + y'(t)**2) dt; Area = integral(t0..t1) y(t) * x'(t) dt
Multivariable Change of Variables (Jacobian Opposite): integral_D f(x) dx -> integral_U f(g(u)) * |det(J_g(u))| du
Fubini-Tonelli Theorem: integral_(X x Y) f(x, y) d(x, y) -> integral_X (integral_Y f(x, y) dy) dx = integral_Y (integral_X f(x, y) dx) dy
Line Integral of Gradient (Fundamental Theorem for Line Integrals): integral_C grad f(r) . dr -> f(r(b)) - f(r(a))
Line Integral (Scalar Field): integral_C f(r) ds -> integral(a..b) f(r(t)) * ||r'(t)|| dt
Green's Theorem (2D): oint_dD (P dx + Q dy) -> iint_D (dQ/dx - dP/dy) dx dy
Stokes' Theorem (3D): oint_dS F . dr -> iint_S (curl F) . dS
Gauss Divergence Theorem: iiint_V (div F) dV -> oiint_dV F . dS
Reynolds Transport Theorem (Integral Form): d/dt integral_Omega(t) f dV -> integral_Omega(t) (df/dt) dV + integral_dOmega(t) f * (v_b . n) dS
Differentiation Under the Integral Sign (Feynman's Trick): d/da integral(c..d) F(a, x) dx -> integral(c..d) (dF/da) dx
Jacobi's Formula Opposite (Log-Det Integral): integral(0..t) tr(A(s)**(-1) * A'(s)) ds -> ln(det(A(t)) / det(A(0)))
Matrix Exponential Integral: integral(0..t) e**(s*A) ds -> A**(-1) * (e**(t*A) - I) (invertible A); sum_(k=0..inf) t**(k+1)/(k+1)! * A**k (general)
Trace Linearity of Integral: integral tr(A(t)) dt -> tr(integral A(t) dt)
Kronecker & Hadamard Integral Linearity: integral (A ⊗ B(t)) dt -> A ⊗ integral B(t) dt; integral (A ⊙ B(t)) dt -> A ⊙ integral B(t) dt
Logarithmic Derivative Integration: integral (f'/f) dx -> ln(|f(x)|) + C
Log-Sum Product Derivative Integration: integral sum_i (fi'/fi) dx -> ln(|f1 * ... * fn|) + C
Fractional Integral (Riemann-Liouville, order a > 0): I**a f(x) -> (1 / Gamma(a)) * integral(0..x) (x - t)**(a-1) * f(t) dt
Fractional Power Rule (Riemann-Liouville): I**a x**n -> Gamma(n+1) / Gamma(n+a+1) * x**(n+a)
Complex Contour Integral (Cauchy Integral Theorem): oint_C f(z) dz -> 0 (f holomorphic on and inside C)
Cauchy Integral Formula: f(z0) -> (1 / (2*pi*i)) * oint_C f(z) / (z - z0) dz
Residue Theorem: oint_C f(z) dz -> 2 * pi * i * sum_k Res(f, z_k)
Wirtinger / Green-Pompeiu Formula: f(z0) -> (1/(2*pi*i)) * (oint_dD f(z)/(z-z0) dz - iint_D (df/dz_conj)/(z-z0) dz_conj ^ dz)
Ito Stochastic Integral Opposite: integral(0..T) ((f_t + mu*f_x + 0.5*sigma**2*f_xx) dt + sigma*f_x dW_t) -> f(T, X_T) - f(0, X_0)
Ito Isometry: E[(integral(0..T) H_t dW_t)**2] -> E[integral(0..T) H_t**2 dt]
Stratonovich Integral (Chain Rule Preserved): integral(0..T) f'(X_t) o dX_t -> f(X_T) - f(X_0)
Gauss-Legendre Quadrature (n-point): integral(-1..1) f(x) dx -> sum_(i=1..n) w_i * f(x_i), exact for deg <= 2n-1
Simpson's Rule (Composite): integral(a..b) f(x) dx -> (h/3) * (f(x0) + 4*sum_odd f(x_i) + 2*sum_even f(x_i) + f(xn)), error O(h**4)
Trapezoidal Rule (Composite): integral(a..b) f(x) dx -> h * (0.5*f(a) + sum_(i=1..n-1) f(x_i) + 0.5*f(b)), error O(h**2)
Monte Carlo Integration: integral_V f(x) dx -> (Vol(V)/N) * sum_(i=1..N) f(x_i), std error O(1/sqrt(N))


Activation Functions (machine learning):

| expression | integral |
|------------|----------|
| sigmoid s(x) = 1/(1+e**(-x)) | ln(1 + e**x) + C = softplus(x) + C |
| s(x) * (1 - s(x)) | s(x) + C |
| tanh(x) | ln(cosh(x)) + C |
| 1 - tanh(x)**2 = sech(x)**2 | tanh(x) + C |
| ReLU(x) = max(0, x) | (1/2) * max(0, x)**2 + C |
| H(x) (Heaviside step, ReLU') | max(0, x) + C |
| LeakyReLU(x) = x if x>0 else a*x | (1/2)*x**2 if x>0 else (a/2)*x**2 + C |
| ELU(x) = x if x>0 else a*(e**x - 1) | x**2/2 if x>=0 else a*(e**x - x - 1) + C |
| SELU(x) = lambda * ELU(x, alpha) | lambda * (x**2/2 if x>=0 else alpha*(e**x - x - 1)) + C |
| CELU(x) = max(0,x) + min(0, a*(e**(x/a)-1)) | x**2/2 if x>=0 else a**2 * e**(x/a) - a*x - a**2 + C |
| GELU(x) = x * Phi(x) | (1/2)*(x**2 - 1)*Phi(x) + (x/2)*phi(x) + C |
| SiLU / Swish(x) = x * s(x) | x * ln(1 + e**x) + Li_2(-e**x) + C |
| Swish-beta(x) = x * s(beta*x) | (x/beta)*ln(1 + e**(beta*x)) + Li_2(-e**(beta*x))/beta**2 + C |
| Mish(x) = x * tanh(softplus(x)) | no elementary closed form; numeric quadrature |
| Softplus(x) = ln(1 + e**x) | -Li_2(-e**x) + C |
| Softsign(x) = x / (1 + \|x\|) | \|x\| - ln(1 + \|x\|) + C |
| 1 / (1 + \|x\|)**2 | x / (1 + \|x\|) + C |
| Hardtanh(x) = clip(x, -1, 1) | -x - 1/2 (x<-1); x**2/2 (-1<=x<=1); x - 1/2 (x>1) + C |
| Hardsigmoid(x) = clip((x+3)/6, 0, 1) | 0 (x<-3); (x+3)**2/12 (-3<=x<=3); x (x>3) + C |
| Hardswish(x) = x * Hardsigmoid(x) | 0 (x<-3); x**3/18 + x**2/4 + 3/4 (-3<=x<=3); x**2/2 (x>3) + C |
| ReLU6(x) = clip(x, 0, 6) | 0 (x<0); x**2/2 (0<=x<=6); 6*x - 18 (x>6) + C |
| ISRU(x) = x / sqrt(1 + a*x**2) | sqrt(1 + a*x**2) / a + C |
| ISRLU(x) = x if x>=0 else x/sqrt(1+a*x**2) | x**2/2 if x>=0 else (sqrt(1+a*x**2)-1)/a + C |
| SQNL(x) = clip(2*x - sign(x)*x**2, -1, 1) | piecewise cubic on [-2, 2], linear outside + C |
| BentIdentity(x) = (sqrt(x**2+1)-1)/2 + x | (x*sqrt(x**2+1) + asinh(x))/4 - x/2 + x**2/2 + C |
| ArcTan(x) = atan(x) | x * atan(x) - (1/2)*ln(1 + x**2) + C |
| Gaussian(x) = e**(-x**2) | (sqrt(pi)/2) * erf(x) + C |
| Quadratic(x) = a*x**2 + b*x + c | (a/3)*x**3 + (b/2)*x**2 + c*x + C |
| Sinusoid(x) = sin(x) | -cos(x) + C |
| Sinc(x) = sin(x) / x | Si(x) + C |
| Cosine(x) = cos(x) | sin(x) + C |
| Absolute(x) = \|x\| | (1/2) * x * \|x\| + C |
| LogSigmoid(x) = -softplus(-x) | -Li_2(-e**(-x)) + C |
| Tanhshrink(x) = x - tanh(x) | x**2 / 2 - ln(cosh(x)) + C |
| Softshrink(x, l) = sign(x)*max(\|x\|-l, 0) | sign(x)*(max(\|x\|-l, 0)**2)/2 + C |
| Hardshrink(x, l) = x if \|x\|>l else 0 | x**2/2 if \|x\|>l else 0 (up to jump constants) + C |
| Threshold(x, th, val) | x**2/2 if x>th else val*x + C |
| RReLU(x) | x**2/2 if x>=0 else (a/2)*x**2 + C |
| GLU(a, b) = a * s(b) | wrt a: (a**2/2)*s(b) + C; wrt b: a*ln(1+e**b) + C |
| SwiGLU(a, b) = a * swish(b) | wrt a: (a**2/2)*swish(b) + C; wrt b: a*(b*ln(1+e**b) + Li_2(-e**b)) + C |
| GeGLU(a, b) = a * GELU(b) | wrt a: (a**2/2)*GELU(b) + C; wrt b: a*((b**2-1)*Phi(b)/2 + b*phi(b)/2) + C |

Softmax Family (vector z, s = softmax(z), s_i = e**(z_i) / sum_k e**(z_k)):

| expression | integral |
|------------|----------|
| softmax(z) (vector field wrt z) | LogSumExp(z) + C = ln(sum_k e**(z_k)) + C |
| line integral integral_C softmax(z) . dz | ln(sum_k e**(z_k(b))) - ln(sum_k e**(z_k(a))) |
| s_i * (delta_ij - s_j) (softmax Jacobian wrt z_j) | s_i(z) + C |
| softmax(z / T) (temperature T) | T * ln(sum_k e**(z_k / T)) + C |
| sparsemax(z) | (1/2) * (\|\|z\|\|**2 - \|\|z - sparsemax(z)\|\|**2) + C (convex conjugate potential) |
| entmax_alpha(z) | Tsallis entropy conjugate Omega_alpha*(z) + C |
| log_softmax(z)_i = z_i - logsumexp(z) | line integral wrt z_i: z_i**2/2 - integral logsumexp(z) dz_i |
| s_i - y_i (cross-entropy gradient wrt z) | CE(y, s(z)) + C = -sum_i y_i * z_i + logsumexp(z) + C |

Loss Functions:

| expression | integral |
|------------|----------|
| 2 * (y_hat - y) (MSE gradient) | (y_hat - y)**2 + C |
| (y_hat - y)**2 (MSE) | (y_hat - y)**3 / 3 + C |
| sign(y_hat - y) (MAE subgradient) | \|y_hat - y\| + C |
| \|y_hat - y\| (MAE) | (y_hat - y) * \|y_hat - y\| / 2 + C |
| Huber'(e, d) = e if \|e\|<=d else d*sign(e) | Huber(e, d) + C = (e**2/2 if \|e\|<=d else d*(\|e\| - d/2)) + C |
| Huber(e, d) | e**3/6 (\|e\|<=d); sign(e)*d*(e**2/2 - d*\|e\|/2 + d**2/6) (\|e\|>d) + C |
| tanh(e) (LogCosh gradient) | ln(cosh(e)) + C |
| ln(cosh(e)) (LogCosh) | (1/2)*e**2 - e*ln(2) + (1/2)*Li_2(-e**(-2*e)) + C (e >= 0) |
| s(z) - y (BCE with logits gradient) | -(y*z - ln(1 + e**z)) + C |
| -(y/p - (1-y)/(1-p)) (BCE gradient) | -(y*ln(p) + (1-y)*ln(1-p)) + C |
| -(y/p) (Cross-Entropy gradient wrt p) | -y * ln(p) + C |
| ln(p / q) + 1 (KL(p\|\|q) gradient wrt p) | p * ln(p / q) + C |
| -q / p (KL(q\|\|p) gradient wrt p) | -q * ln(p) + C |
| Hinge(y, z) = max(0, 1 - y*z) | -(1 - y*z)**2 / (2*y) if 1 - y*z > 0 else 0 + C |
| SquaredHinge(y, z) = max(0, 1 - y*z)**2 | -(1 - y*z)**3 / (3*y) if 1 - y*z > 0 else 0 + C |
| Wasserstein-1 (1D empirical) | integral(-inf..inf) \|F_P(x) - F_Q(x)\| dx |
| Wasserstein-p (1D) | (integral(0..1) \|F_P**(-1)(u) - F_Q**(-1)(u)\|**p du)**(1/p) |
| Cosine similarity loss 1 - <u,v>/(\|\|u\|\| \|\|v\|\|) | gradient integral wrt u recovers 1 - cos_sim(u, v) + C |
| Charbonnier sqrt(e**2 + eps**2) | (e/2)*sqrt(e**2 + eps**2) + (eps**2/2)*asinh(e/eps) + C |

Statistics and Probability:

| expression | integral |
|------------|----------|
| phi(x) = e**(-x**2/2) / sqrt(2*pi) (std normal PDF) | Phi(x) + C = (1/2)*(1 + erf(x/sqrt(2))) + C |
| integral(-inf..inf) e**(-a*x**2) dx (a > 0) | sqrt(pi / a) |
| integral(-inf..inf) e**(-a*x**2 + b*x + c) dx (a > 0) | sqrt(pi / a) * e**(b**2/(4*a) + c) |
| integral(-inf..inf) x**(2n) * phi(x) dx (even moment) | (2n - 1)!! = (2n)! / (2**n * n!) |
| integral(-inf..inf) x**(2n+1) * phi(x) dx (odd moment) | 0 |
| Normal(mu, sigma) PDF | (1/2) * (1 + erf((x - mu)/(sigma * sqrt(2)))) + C |
| Exponential(lambda) PDF = lambda*e**(-lambda*x) | 1 - e**(-lambda*x) + C (x >= 0) |
| Gamma(alpha, beta) PDF | gamma_inc(alpha, beta*x) / Gamma(alpha) + C (x >= 0) |
| Beta(alpha, beta) PDF | I_x(alpha, beta) + C = B(x; alpha, beta) / B(alpha, beta) + C |
| Cauchy(x0, gamma) PDF = 1/(pi*gamma*(1 + ((x-x0)/gamma)**2)) | (1/pi) * atan((x - x0)/gamma) + 1/2 + C |
| Laplace(mu, b) PDF = (1/(2b))*e**(-\|x-mu\|/b) | 1/2 + (1/2)*sign(x-mu)*(1 - e**(-\|x-mu\|/b)) + C |
| Logistic(mu, s) PDF | 1 / (1 + e**(-(x - mu)/s)) + C |
| Weibull(k, lambda) PDF | 1 - e**(-(x/lambda)**k) + C (x >= 0) |
| Pareto(xm, alpha) PDF = alpha*xm**alpha / x**(alpha+1) | 1 - (xm/x)**alpha + C (x >= xm) |
| LogNormal(mu, sigma) PDF | (1/2)*(1 + erf((ln(x) - mu)/(sigma*sqrt(2)))) + C (x > 0) |
| Student-t(nu) PDF | (1/2) + x*Gamma((nu+1)/2)/(sqrt(nu*pi)*Gamma(nu/2)) * 2F1(1/2, (nu+1)/2; 3/2; -x**2/nu) + C |
| Differential entropy: -integral p(x)*ln(p(x)) dx | Normal: (1/2)*ln(2*pi*e*sigma**2); Exp: 1 - ln(lambda); Uniform(a,b): ln(b-a) |
| Moment Generating Function M_X(t) | integral(-inf..inf) e**(t*x) * f_X(x) dx |
| Characteristic Function phi_X(t) | integral(-inf..inf) e**(i*t*x) * f_X(x) dx |
| Expectation E[g(X)] | integral(-inf..inf) g(x) * dF_X(x) |
| KL Divergence D_KL(P \|\| Q) | integral p(x) * ln(p(x) / q(x)) dx |
| Fisher Information I(theta) | integral ((d/dtheta ln p(x\|theta))**2) * p(x\|theta) dx |

Special Functions:

| expression | integral |
|------------|----------|
| Gamma(x) * psi(x) | Gamma(x) + C |
| ln(Gamma(x)) | integral(0..x) ln(Gamma(t)) dt = Barnes G-function relation: (x-1)*ln(Gamma(x)) - ln(G(x)) + ... |
| psi(x) (digamma) | ln(Gamma(x)) + C |
| psi_m(x) (polygamma m >= 1) | psi_(m-1)(x) + C |
| Gamma(a, x) (upper incomplete gamma) | x * Gamma(a, x) - Gamma(a+1, x) + C |
| gamma(a, x) (lower incomplete gamma) | x * gamma(a, x) - gamma(a+1, x) + C |
| B(x, y) (integral rep) | integral(0..1) t**(x-1) * (1-t)**(y-1) dt |
| B(x; a, b) (incomplete beta) | integral(0..x) t**(a-1) * (1-t)**(b-1) dt |
| erf(x) | x * erf(x) + e**(-x**2) / sqrt(pi) + C |
| erfc(x) | x * erfc(x) - e**(-x**2) / sqrt(pi) + C |
| erfi(x) | x * erfi(x) - e**(x**2) / sqrt(pi) + C |
| Dawson F(x) = e**(-x**2) * integral(0..x) e**(t**2) dt | integral(0..x) F(t) dt = (x**2/2) * 2F2(1,1; 3/2,2; -x**2) |
| J_0(x) (Bessel 1st kind order 0) | x*J_0(x) + (pi*x/2)*(J_1(x)*H_0(x) - J_0(x)*H_1(x)) + C (H_n = Struve) |
| J_1(x) | -J_0(x) + C |
| x**n * J_(n-1)(x) | x**n * J_n(x) + C |
| x**(-n) * J_(n+1)(x) | -x**(-n) * J_n(x) + C |
| Y_1(x) (Bessel 2nd kind) | -Y_0(x) + C |
| I_1(x) (Modified Bessel 1st kind) | I_0(x) + C |
| K_1(x) (Modified Bessel 2nd kind) | -K_0(x) + C |
| x**n * I_(n-1)(x) | x**n * I_n(x) + C |
| x**n * K_(n-1)(x) | -x**n * K_n(x) + C |
| Ai(x) (Airy) | pi*(Ai(x)*Gi'(x) - Ai'(x)*Gi(x)) + C (Scorer Gi); integral(0..inf) Ai(t) dt = 1/3 |
| Ai'(x) | Ai(x) + C |
| Bi'(x) | Bi(x) + C |
| x * Ai(x) | Ai'(x) + C |
| x * Bi(x) | Bi'(x) + C |
| P_n(x) (Legendre) | (P_(n+1)(x) - P_(n-1)(x)) / (2*n + 1) + C (n >= 1) |
| T_n(x) (Chebyshev 1st kind) | (T_(n+1)(x)/(n+1) - T_(n-1)(x)/(n-1)) / 2 + C (n >= 2) |
| U_n(x) (Chebyshev 2nd kind) | T_(n+1)(x) / (n + 1) + C |
| H_n(x) (physicist Hermite) | H_(n+1)(x) / (2*(n + 1)) + C |
| He_n(x) (probabilist Hermite) | He_(n+1)(x) / (n + 1) + C |
| L_n(x) (Laguerre) | L_n(x) - L_(n+1)(x) + C |
| 1 / sqrt((1 - x**2)*(1 - k**2*x**2)) | F(asin(x), k) + C (elliptic integral 1st kind) |
| sqrt(1 - k**2*x**2) / sqrt(1 - x**2) | E(asin(x), k) + C (elliptic integral 2nd kind) |
| K(k) (complete elliptic 1st kind) | integral(0..pi/2) dtheta / sqrt(1 - k**2 * sin(theta)**2) |
| E(k) (complete elliptic 2nd kind) | integral(0..pi/2) sqrt(1 - k**2 * sin(theta)**2) dtheta |
| Li_n(x) / x | Li_(n+1)(x) + C |
| ln(1 - x) / x | -Li_2(x) + C |
| Li_2(x) (dilogarithm) | x * Li_2(x) - (1 - x) * ln(1 - x) - x + C |
| Si(x) | x * Si(x) + cos(x) + C |
| Ci(x) | x * Ci(x) - sin(x) + C |
| Shi(x) | x * Shi(x) - cosh(x) + C |
| Chi(x) | x * Chi(x) - sinh(x) + C |
| Ei(x) | x * Ei(x) - e**x + C |
| li(x) | x * li(x) - Ei(2*ln(x)) + C |
| S(x) (Fresnel sine) | x * S(x) + cos(pi*x**2/2) / pi + C |
| C(x) (Fresnel cosine) | x * C(x) - sin(pi*x**2/2) / pi + C |
| sin(pi*x**2 / 2) | S(x) + C |
| cos(pi*x**2 / 2) | C(x) + C |
| 2F1(a, b; c; x) | ((c - 1) / ((a - 1)*(b - 1))) * 2F1(a-1, b-1; c-1; x) + C |
| 1F1(a; b; x) | ((b - 1) / (a - 1)) * 1F1(a-1; b-1; x) + C |
| zeta(s) wrt s | no elementary closed form; s - sum_(n=2..inf) 1/(n**s * ln(n)) + C (s > 1) |
| W(x) (Lambert W) | x * (W(x) - 1 + 1/W(x)) + C |

Vector and Matrix Calculus (antiderivatives and scalar potentials):

| expression | integral / potential |
|------------|----------------------|
| a (constant vector field wrt x) | a^T * x + C |
| 2 * x (wrt x) | x^T * x + C = \|\|x\|\|_2**2 + C |
| x / \|\|x\|\|_2 (wrt x) | \|\|x\|\|_2 + C |
| p * \|\|x\|\|_2**(p-2) * x (wrt x) | \|\|x\|\|_2**p + C |
| sign(x) (wrt x) | \|\|x\|\|_1 + C |
| (A + A^T) * x (wrt x) | x^T * A * x + C |
| A * y (wrt x) | x^T * A * y + C |
| A^T * (A*x - b) (wrt x) | (1/2) * \|\|A*x - b\|\|_2**2 + C |
| -(x - a) / \|\|x - a\|\|_2**3 (wrt x) | 1 / \|\|x - a\|\|_2 + C (Newtonian potential) |
| x / \|\|x\|\|_2**2 (wrt x) | ln(\|\|x\|\|_2) + C |
| A^T (constant matrix wrt X) | tr(A * X) + C |
| A (constant matrix wrt X) | tr(X^T * A) + C |
| (A + A^T) * X (wrt X) | tr(X^T * A * X) + C |
| A^T * B^T (wrt X) | tr(A * X * B) + C |
| 2 * X^T (wrt X) | tr(X**2) + C |
| n * (X^T)**(n-1) (wrt X) | tr(X**n) + C |
| X**(-T) (wrt X, det(X) > 0) | ln(det(X)) + C = tr(ln(X)) + C |
| det(X) * X**(-T) (wrt X) | det(X) + C |
| (e**X)^T (wrt X) | tr(e**X) + C |
| e**(t*A) (wrt t) | A**(-1) * (e**(t*A) - I) + C (invertible A) |
| integral(0..inf) e**(s*A) * Q * e**(s*A^T) ds | P solving Lyapunov A*P + P*A^T + Q = 0 (Hurwitz A) |

==================== INTEGRAL CALCULATOR COVERAGE ====================

Every rule and function family supported by step-by-step integral calculators (Risch / Maxima / Rubi-style), with substitution forms (u = u(x), v = v(x), du = u'(x) dx). a, b, c, n, k are constants.

Core Integration Rules (explicit forms):

Constant Factor Rule: integral(c * u dx) -> c * integral(u dx)
Sum Rule: integral((u + v) dx) -> integral(u dx) + integral(v dx)
Difference Rule: integral((u - v) dx) -> integral(u dx) - integral(v dx)
Integration by Parts: integral(u * dv) -> u * v - integral(v * du)
u-Substitution: integral(f(u(x)) * u'(x) dx) -> F(u(x)) + C, where F' = f
Partial Fractions Decomposition: integral(P(x)/Q(x) dx) -> polynomial + sum A_i/(x-r_i)**k + sum (B_j*x + C_j)/(x**2 + p_j*x + q_j)**m
Trigonometric Substitution: sqrt(a**2-x**2) -> x=a*sin(t); sqrt(a**2+x**2) -> x=a*tan(t); sqrt(x**2-a**2) -> x=a*sec(t)
Weierstrass (Half-Angle) Substitution: t = tan(x/2) -> sin(x)=2t/(1+t**2), cos(x)=(1-t**2)/(1+t**2), dx=2/(1+t**2) dt
Negation: integral(-u dx) -> -integral(u dx)
Symmetry on [-a, a]: even f(-x)=f(x) -> 2*integral(0..a) f(x) dx; odd f(-x)=-f(x) -> 0


Basic and Algebraic:

| expression | integral |
|------------|----------|
| 0 | C |
| a (constant) | a * x + C |
| x | x**2 / 2 + C |
| a * x + b | a * x**2 / 2 + b * x + C |
| x**n (n != -1) | x**(n+1) / (n+1) + C |
| (a*x + b)**n (n != -1) | (a*x + b)**(n+1) / (a * (n+1)) + C |
| 1 / (a*x + b) | ln(\|a*x + b\|) / a + C |
| 1 / (a*x + b)**n (n != 1) | -1 / (a * (n-1) * (a*x + b)**(n-1)) + C |
| 1 / (x**2 + a**2) | (1/a) * atan(x/a) + C |
| 1 / (x**2 - a**2) | (1/(2*a)) * ln(\|(x - a)/(x + a)\|) + C |
| 1 / (a**2 - x**2) | (1/(2*a)) * ln(\|(a + x)/(a - x)\|) + C |
| x / (x**2 + a**2) | (1/2) * ln(x**2 + a**2) + C |
| x / (x**2 - a**2) | (1/2) * ln(\|x**2 - a**2\|) + C |
| 1 / ((x - a)*(x - b)) (a != b) | (1/(a - b)) * ln(\|(x - a)/(x - b)\|) + C |
| 1 / (x**2 + a**2)**2 | x / (2*a**2*(x**2 + a**2)) + (1/(2*a**3)) * atan(x/a) + C |
| sqrt(a*x + b) | (2 / (3*a)) * (a*x + b)**(3/2) + C |
| 1 / sqrt(a*x + b) | (2/a) * sqrt(a*x + b) + C |
| 1 / sqrt(a**2 - x**2) | asin(x/a) + C (a > 0) |
| 1 / sqrt(x**2 + a**2) | asinh(x/a) + C = ln(x + sqrt(x**2 + a**2)) + C |
| 1 / sqrt(x**2 - a**2) | ln(\|x + sqrt(x**2 - a**2)\|) + C |
| sqrt(a**2 - x**2) | (x/2) * sqrt(a**2 - x**2) + (a**2 / 2) * asin(x/a) + C |
| sqrt(x**2 + a**2) | (x/2) * sqrt(x**2 + a**2) + (a**2 / 2) * ln(x + sqrt(x**2 + a**2)) + C |
| sqrt(x**2 - a**2) | (x/2) * sqrt(x**2 - a**2) - (a**2 / 2) * ln(\|x + sqrt(x**2 - a**2)\|) + C |
| 1 / (x * sqrt(x**2 - a**2)) | (1/a) * asec(\|x\|/a) + C |
| 1 / (x * sqrt(a**2 - x**2)) | -(1/a) * ln((a + sqrt(a**2 - x**2))/\|x\|) + C |
| 1 / (x * sqrt(x**2 + a**2)) | -(1/a) * ln((a + sqrt(x**2 + a**2))/\|x\|) + C |
| u'(x) * u(x)**n (n != -1) | u(x)**(n+1) / (n+1) + C |
| u'(x) / u(x) | ln(\|u(x)\|) + C |
| u'(x) / sqrt(u(x)) | 2 * sqrt(u(x)) + C |
| x**x * (ln(x) + 1) | x**x + C |

Exponentials and Logarithms:

| expression | integral |
|------------|----------|
| e**x | e**x + C |
| e**(a*x + b) | e**(a*x + b) / a + C |
| a**x | a**x / ln(a) + C |
| a**(k*x) | a**(k*x) / (k * ln(a)) + C |
| u'(x) * e**u(x) | e**u(x) + C |
| u'(x) * a**u(x) | a**u(x) / ln(a) + C |
| x * e**(a*x) | (a*x - 1) * e**(a*x) / a**2 + C |
| x**2 * e**(a*x) | (a**2*x**2 - 2*a*x + 2) * e**(a*x) / a**3 + C |
| x**n * e**(a*x) | e**(a*x) * sum_(k=0..n) (-1)**k * n!/((n-k)! * a**(k+1)) * x**(n-k) + C |
| e**(a*x) * sin(b*x) | e**(a*x) * (a*sin(b*x) - b*cos(b*x)) / (a**2 + b**2) + C |
| e**(a*x) * cos(b*x) | e**(a*x) * (a*cos(b*x) + b*sin(b*x)) / (a**2 + b**2) + C |
| 1 / (1 + e**x) | x - ln(1 + e**x) + C |
| 1 / (a + b*e**(c*x)) | x/a - ln(\|a + b*e**(c*x)\|)/(a*c) + C |
| ln(x) | x * ln(x) - x + C |
| ln(a*x + b) | ((a*x + b)/a) * ln(a*x + b) - x + C |
| x**n * ln(x) (n != -1) | x**(n+1) / (n+1) * (ln(x) - 1/(n+1)) + C |
| ln(x) / x | ln(x)**2 / 2 + C |
| ln(x)**n / x (n != -1) | ln(x)**(n+1) / (n+1) + C |
| 1 / (x * ln(x)) | ln(\|ln(x)\|) + C |
| log_b(x) | (x * ln(x) - x) / ln(b) + C |
| ln(x)**n | x * sum_(k=0..n) (-1)**k * n!/(n-k)! * ln(x)**(n-k) + C |

Trigonometry (u = u(x)):

| expression | integral |
|------------|----------|
| sin(x) | -cos(x) + C |
| cos(x) | sin(x) + C |
| tan(x) | -ln(\|cos(x)\|) + C |
| cot(x) | ln(\|sin(x)\|) + C |
| sec(x) | ln(\|sec(x) + tan(x)\|) + C |
| csc(x) | -ln(\|csc(x) + cot(x)\|) + C |
| sec(x)**2 | tan(x) + C |
| csc(x)**2 | -cot(x) + C |
| sec(x) * tan(x) | sec(x) + C |
| csc(x) * cot(x) | -csc(x) + C |
| sin(x)**2 | x/2 - sin(2*x)/4 + C |
| cos(x)**2 | x/2 + sin(2*x)/4 + C |
| tan(x)**2 | tan(x) - x + C |
| cot(x)**2 | -cot(x) - x + C |
| sec(x)**3 | (1/2) * (sec(x)*tan(x) + ln(\|sec(x) + tan(x)\|)) + C |
| csc(x)**3 | -(1/2) * (csc(x)*cot(x) + ln(\|csc(x) + cot(x)\|)) + C |
| sin(x)**n (reduction) | -(1/n)*sin(x)**(n-1)*cos(x) + ((n-1)/n)*integral(sin(x)**(n-2) dx) |
| cos(x)**n (reduction) | (1/n)*cos(x)**(n-1)*sin(x) + ((n-1)/n)*integral(cos(x)**(n-2) dx) |
| tan(x)**n (reduction) | tan(x)**(n-1)/(n-1) - integral(tan(x)**(n-2) dx) |
| sec(x)**n (reduction) | sec(x)**(n-2)*tan(x)/(n-1) + ((n-2)/(n-1))*integral(sec(x)**(n-2) dx) |
| sin(a*x) * cos(b*x) (a != +-b) | -cos((a+b)*x)/(2*(a+b)) - cos((a-b)*x)/(2*(a-b)) + C |
| sin(a*x) * sin(b*x) (a != +-b) | sin((a-b)*x)/(2*(a-b)) - sin((a+b)*x)/(2*(a+b)) + C |
| cos(a*x) * cos(b*x) (a != +-b) | sin((a-b)*x)/(2*(a-b)) + sin((a+b)*x)/(2*(a+b)) + C |
| u'(x) * sin(u(x)) | -cos(u(x)) + C |
| u'(x) * cos(u(x)) | sin(u(x)) + C |
| u'(x) * sec(u(x))**2 | tan(u(x)) + C |

Inverse Trigonometry:

| expression | integral |
|------------|----------|
| asin(x) | x * asin(x) + sqrt(1 - x**2) + C |
| acos(x) | x * acos(x) - sqrt(1 - x**2) + C |
| atan(x) | x * atan(x) - (1/2) * ln(1 + x**2) + C |
| acot(x) | x * acot(x) + (1/2) * ln(1 + x**2) + C |
| asec(x) | x * asec(x) - sign(x) * ln(\|x + sqrt(x**2 - 1)\|) + C |
| acsc(x) | x * acsc(x) + sign(x) * ln(\|x + sqrt(x**2 - 1)\|) + C |
| asin(x/a) | x * asin(x/a) + sqrt(a**2 - x**2) + C (a > 0) |
| atan(x/a) | x * atan(x/a) - (a/2) * ln(a**2 + x**2) + C |
| x * atan(x) | ((x**2 + 1)/2) * atan(x) - x/2 + C |
| x * asin(x) | ((2*x**2 - 1)/4) * asin(x) + (x/4) * sqrt(1 - x**2) + C |
| u'(x) / sqrt(1 - u(x)**2) | asin(u(x)) + C |
| u'(x) / (1 + u(x)**2) | atan(u(x)) + C |

Hyperbolic:

| expression | integral |
|------------|----------|
| sinh(x) | cosh(x) + C |
| cosh(x) | sinh(x) + C |
| tanh(x) | ln(cosh(x)) + C |
| coth(x) | ln(\|sinh(x)\|) + C |
| sech(x) | atan(sinh(x)) + C = 2*atan(e**x) + C |
| csch(x) | ln(\|tanh(x/2)\|) + C |
| sech(x)**2 | tanh(x) + C |
| csch(x)**2 | -coth(x) + C |
| sech(x) * tanh(x) | -sech(x) + C |
| csch(x) * coth(x) | -csch(x) + C |
| sinh(x)**2 | sinh(2*x)/4 - x/2 + C |
| cosh(x)**2 | sinh(2*x)/4 + x/2 + C |
| tanh(x)**2 | x - tanh(x) + C |
| coth(x)**2 | x - coth(x) + C |
| u'(x) * sinh(u(x)) | cosh(u(x)) + C |
| u'(x) * cosh(u(x)) | sinh(u(x)) + C |

Inverse Hyperbolic:

| expression | integral |
|------------|----------|
| asinh(x) | x * asinh(x) - sqrt(x**2 + 1) + C |
| acosh(x) | x * acosh(x) - sqrt(x**2 - 1) + C (x > 1) |
| atanh(x) | x * atanh(x) + (1/2) * ln(1 - x**2) + C (\|x\| < 1) |
| acoth(x) | x * acoth(x) + (1/2) * ln(x**2 - 1) + C (\|x\| > 1) |
| asech(x) | x * asech(x) + asin(x) + C (0 < x < 1) |
| acsch(x) | x * acsch(x) + sign(x) * asinh(x) + C (x != 0) |
| u'(x) / sqrt(u(x)**2 + 1) | asinh(u(x)) + C |
| u'(x) / sqrt(u(x)**2 - 1) | acosh(u(x)) + C |
| u'(x) / (1 - u(x)**2) | atanh(u(x)) + C (\|u\| < 1) |

Error Functions (erf family; z = z(x)):

| expression | integral |
|------------|----------|
| e**(-x**2) | (sqrt(pi)/2) * erf(x) + C |
| e**(x**2) | (sqrt(pi)/2) * erfi(x) + C |
| e**(-a*x**2) (a > 0) | (1/2) * sqrt(pi/a) * erf(sqrt(a)*x) + C |
| e**(-a*x**2 - b*x - c) (a > 0) | (1/2)*sqrt(pi/a)*e**(b**2/(4*a) - c)*erf(sqrt(a)*(x + b/(2*a))) + C |
| erf(x) | x * erf(x) + e**(-x**2) / sqrt(pi) + C |
| erfc(x) | x * erfc(x) - e**(-x**2) / sqrt(pi) + C |
| erfi(x) | x * erfi(x) - e**(x**2) / sqrt(pi) + C |
| x * erf(x) | ((2*x**2 - 1)/4)*erf(x) + (x/(2*sqrt(pi)))*e**(-x**2) + C |
| erf(a*x + b) | (x + b/a)*erf(a*x + b) + e**(-(a*x + b)**2)/(a*sqrt(pi)) + C |
| z'(x) * e**(-z(x)**2) | (sqrt(pi)/2) * erf(z(x)) + C |

Gamma and Beta (u = u(x)):

| expression | integral |
|------------|----------|
| Gamma(x) * psi(x) | Gamma(x) + C |
| psi(x) | ln(Gamma(x)) + C |
| psi_1(x) | psi(x) + C |
| psi_n(x) (n >= 1) | psi_(n-1)(x) + C |
| u'(x) * Gamma(u(x)) * psi(u(x)) | Gamma(u(x)) + C |
| u'(x) * psi(u(x)) | ln(Gamma(u(x))) + C |
| integral(0..inf) t**(x-1) * e**(-t) dt | Gamma(x) (Re(x) > 0) |
| integral(0..1) t**(x-1) * (1-t)**(y-1) dt | B(x, y) = Gamma(x)*Gamma(y)/Gamma(x+y) |

Lambert W, Polygamma:

| expression | integral |
|------------|----------|
| W(x) | x * (W(x) - 1 + 1/W(x)) + C = (W(x)**2 - W(x) + 1) * e**(W(x)) + C |
| W(x) / x | W(x) + W(x)**2 / 2 + C |
| 1 / (x * (1 + W(x))) | ln(W(x)) + C |
| W(e**x) | W(e**x) + W(e**x)**2 / 2 + C |
| psi_m(a*x + b) (m >= 1) | psi_(m-1)(a*x + b) / a + C |

Integral Functions (Fresnel, Polylogarithm, Si/Ci/Shi/Chi) and Definite Benchmarks:

| expression | integral |
|------------|----------|
| sin(x) / x | Si(x) + C |
| cos(x) / x | Ci(x) + C |
| sinh(x) / x | Shi(x) + C |
| cosh(x) / x | Chi(x) + C |
| e**x / x | Ei(x) + C |
| 1 / ln(x) | li(x) + C |
| sin(pi*x**2 / 2) | S(x) + C (Fresnel S) |
| cos(pi*x**2 / 2) | C(x) + C (Fresnel C) |
| S(x) | x * S(x) + cos(pi*x**2/2) / pi + C |
| C(x) | x * C(x) - sin(pi*x**2/2) / pi + C |
| Li_n(x) / x | Li_(n+1)(x) + C |
| ln(1 - x) / x | -Li_2(x) + C |
| integral(0..inf) sin(x)/x dx (Dirichlet) | pi / 2 |
| integral(0..inf) (sin(x)/x)**2 dx | pi / 2 |
| integral(0..inf) e**(-x**2) dx (Gaussian) | sqrt(pi) / 2 |
| integral(0..inf) sin(x**2) dx (Fresnel) | sqrt(pi / 8) |
| integral(0..inf) cos(x**2) dx (Fresnel) | sqrt(pi / 8) |
| integral(0..inf) (f(a*x) - f(b*x))/x dx (Frullani) | (f(inf) - f(0)) * ln(a / b) |
| integral(0..pi/2) sin(x)**n dx (Wallis) | sqrt(pi)/2 * Gamma((n+1)/2) / Gamma(n/2 + 1) |
| integral(0..inf) x**(s-1) / (e**x - 1) dx | Gamma(s) * zeta(s) (Re(s) > 1) |
| integral(0..inf) x**(s-1) / (e**x + 1) dx | (1 - 2**(1-s)) * Gamma(s) * zeta(s) (Re(s) > 0) |
| integral(0..1) x**(-x) dx (Sophomore's dream) | sum_(n=1..inf) n**(-n) |
| integral(0..1) x**x dx (Sophomore's dream 2) | sum_(n=1..inf) (-1)**(n-1) * n**(-n) |


==================== SENTINEL ACTIVATION LIBRARY (deep_learning/activations) ====================

Scope: antiderivatives (indefinite integrals) and Fundamental Theorem opposites of all 318 Sentinel activation families from derivatives.md. Format: | RegistryName: formula | integral and notes |

Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants)

| expression | integral and notes |
|------------|--------------------|
| **ReLU family (z = ai*x+bi; derivatives are wrt x; Parametric* variants identical with per-channel ai,bi)** | |
| ReLU (=ReLUActivation): max(0,z); z=ai*x+bi | (1/ai) * (0.5*z**2 if z>0 else 0) + C; inverse FTC: integral(f'(x) dx) = ReLU(x) + C |
| ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi | (1/ai) * (0.5*z**2 if z>=0 else (exp(z)-z-1)/a) + C; inverse FTC: integral(f'(x) dx) = ELU(x) + C |
| SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi | (1/ai) * (0.5*a*z**2 if z>=0 else -b*Li_2(-exp(z))-c*z) + C; inverse FTC: integral(f'(x) dx) = SLU(x) + C |
| ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi | (1/ai) * (0.5*a*z**2+z*log(2) if z>=0 else -Li_2(-exp(z))) + C; inverse FTC: integral(f'(x) dx) = ReSP(x) + C |
| PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi | (1/ai) * (0.5*z**2 - a*((z+1)*log(z+1)-z) if z>=0 else 0) + C; inverse FTC: integral(f'(x) dx) = PReNU(x) + C |
| NLReLU: log(a*max(0,z)+1); z=ai*x+bi | (1/ai) * (((a*z+1)*log(a*z+1)-a*z)/a if z>0 else 0) + C; inverse FTC: integral(f'(x) dx) = NLReLU(x) + C |
| SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi | (1/ai) * (0.5*z**2 if z>=0 else -a*(cos(z)+sin(z))) + C; inverse FTC: integral(f'(x) dx) = SineReLU(x) + C |
| MinSin: sin(z) if z>=0 else z; z=ai*x+bi | (1/ai) * (-cos(z) if z>=0 else 0.5*z**2) + C; inverse FTC: integral(f'(x) dx) = MinSin(x) + C |
| VLU: max(0,z)+a*sin(b*z); z=ai*x+bi | (1/ai) * ((0.5*z**2 if z>0 else 0) - (a/b)*cos(b*z)) + C; inverse FTC: integral(f'(x) dx) = VLU(x) + C |
| SoftModT: z*tanh(z/a); z=ai*x+bi | (1/ai) * (z*a*log(cosh(z/a)) - integral(a*log(cosh(z/a)) dz)) + C; series/quadrature; inverse FTC: integral(f'(x) dx) = SoftModT(x) + C |
| SigLU: z if z>=0 else tanh(z); z=ai*x+bi | (1/ai) * (0.5*z**2 if z>=0 else log(cosh(z))) + C; inverse FTC: integral(f'(x) dx) = SigLU(x) + C |
| SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi | (1/ai) * (0.5*z**2 if z>=0 else integral(z/(1+a*exp(-b*z)) dz)) + C; polylog/quadrature for z<0; inverse FTC: integral(f'(x) dx) = SaRa(x) + C |
| REU: z if z>=0 else a*z*exp(z); z=ai*x+bi | (1/ai) * (0.5*z**2 if z>=0 else a*(z-1)*exp(z)) + C; inverse FTC: integral(f'(x) dx) = REU(x) + C |
| ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi | (1/ai) * (-exp(-a*z+b)/a if z>=0 else 0) + C; inverse FTC: integral(f'(x) dx) = ADA(x) + C |
| LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi | (1/ai) * (-exp(-a*z+b)/a if z>=0 else 0.5*c*z**2) + C; inverse FTC: integral(f'(x) dx) = LADA(x) + C |
| OAF: max(0,z)+z*sigma(z); z=ai*x+bi | (1/ai) * ((0.5*z**2 if z>0 else 0) + z*log(1+exp(z)) + Li_2(-exp(z))) + C; inverse FTC: integral(f'(x) dx) = OAF(x) + C |
| FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi | (1/ai) * ((z*log(1+exp(z)) + Li_2(-exp(z)) + T*z) if z>0 else T*z) + C; inverse FTC: integral(f'(x) dx) = FlattedTSwish(x) + C |
| RePU: z**p if z>=0 else 0; z=ai*x+bi | (1/ai) * (z**(p+1)/(p+1) if z>=0 else 0) + C (p != -1); inverse FTC: integral(f'(x) dx) = RePU(x) + C |
| LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage) | sign(x) * ((1+\|x\|)*log(1+\|x\|) - \|x\|) + C; inverse FTC: integral(f'(x) dx) = LogLU(x) + C |
| **Sigmoid family** | |
| Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta) | gain * beta * log(1 + exp((x-alpha)/beta)) + C; inverse FTC: integral(f'(x) dx) = Sigmoid(x) + C |
| GainSigmoidActivation: gain/(1+alpha*exp(-beta*x)) | (gain/beta) * log(alpha + exp(beta*x)) + C; inverse FTC: integral(f'(x) dx) = GainSigmoidActivation(x) + C |
| Tanh / TanhActivation: gain*tanh(a*x+b) | (gain/a) * log(cosh(a*x+b)) + C; inverse FTC: integral(f'(x) dx) = Tanh(x) + C |
| ArcTanActivation: gain*atan(a*x+b) | (gain/a) * ((a*x+b)*atan(a*x+b) - 0.5*log(1+(a*x+b)**2)) + C; inverse FTC: integral(f'(x) dx) = ArcTanActivation(x) + C |
| SigmoidAlgebraic: sigma(t) | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = SigmoidAlgebraic(x) + C |
| TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TripleStateSigmoidActivation(x) + C |
| SRSActivation: x/(x/a+exp(-x/b)) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SRSActivation(x) + C |
| SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a | (-Li_2(-exp(a*x)) + Li_2(-exp(a*(x-b)))) / a**2 + C; inverse FTC: integral(f'(x) dx) = SCActivation(x) + C |
| HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1) | -c*(d*exp(-x/d)+x) if x<0 else a*(b*exp(-x/b)+x) + C; inverse FTC: integral(f'(x) dx) = HexpoActivation(x) + C |
| SincSigmoid: sin(sigma(x))/sigma(x) | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = SincSigmoid(x) + C |
| SigmoidGumbelActivation: sigma(x)*exp(-exp(-x)) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SigmoidGumbelActivation(x) + C |
| NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x)) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = NewSigmoidActivation(x) + C |
| RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x))) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = RootASigmoidActivation(x) + C |
| LogLogActivation / Gompertz: exp(-exp(-x)) | -Ei(-exp(-x)) + C (Gompertz integral); inverse FTC: integral(f'(x) dx) = LogLogActivation(x) + C |
| CLogLogActivation: 1-exp(-exp(-x)) | x + Ei(-exp(-x)) + C; inverse FTC: integral(f'(x) dx) = CLogLogActivation(x) + C |
| CLogLogMActivation: 1-sc*exp(-pw*exp(-x)) | x + sc * Ei(-pw*exp(-x)) + C; inverse FTC: integral(f'(x) dx) = CLogLogMActivation(x) + C |
| SechSigActivation: (x+1/cosh(x))*sigma(x) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SechSigActivation(x) + C |
| PSechSigActivation: (x+a/cosh(x+a))*sigma(x) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PSechSigActivation(x) + C |
| TanhSigActivation: (x+tanh(x))*sigma(x) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhSigActivation(x) + C |
| PTanhSigActivation: (x+a*tanh(x+a))*sigma(x) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PTanhSigActivation(x) + C |
| MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3) | a*x + sum_(i=1..3) log(1+exp(x-b_i)) + C; inverse FTC: integral(f'(x) dx) = MSAF(x) + C |
| RootSigActivation: a*x/(1+sqrt(1+(a*x)**2)) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = RootSigActivation(x) + C |
| VariantRootSigActivation: x/(abs(x)+a) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = VariantRootSigActivation(x) + C |
| StretchedExponential: exp(-abs(x)**beta) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = StretchedExponential(x) + C |
| BetaSoftplus: log(1+exp(bb*x))/bb | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = BetaSoftplus(x) + C |
| AlgebraicSigmoid: x/sqrt(1+x**2) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = AlgebraicSigmoid(x) + C |
| S3: sigma(x) if x<0 else x/(1+abs(x)) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = S3(x) + C |
| S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = S4(x) + C |
| **Weighted sigmoid family (z = a*x+b; derivatives wrt x)** | |
| SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SILU(x) + C |
| GainSILUActivation: x*gain/(1+alpha*exp(-beta*x)) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GainSILUActivation(x) + C |
| GELU / GELUActivation (erf): x*Phi(u) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = GELU(x) + C |
| GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3))) | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GELUActivation(x) + C |
| GELUActivation (sigmoid approx): x*sigma(1.702*x) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GELUActivation(x) + C |
| SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2))) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SGELUActivation(x) + C |
| CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = CaLUActivation(x) + C |
| LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LaLUActivation(x) + C |
| CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = CoLUActivation(x) + C |
| TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b)) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TripleStateSwishActivation(x) + C |
| GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GeneralizedSwishActivation(x) + C |
| ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ExponentialSwishActivation(x) + C |
| DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = DerivativeSigmoidActivation(x) + C |
| GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GiSHActivation(x) + C |
| LogishActivation: z*log(1+sigma(z)); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LogishActivation(x) + C |
| LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LogLogishActivation(x) + C |
| ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ExpExpishActivation(x) + C |
| SelfArctanActivation: z*atan(z); z=a*x+b | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SelfArctanActivation(x) + C |
| PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PLogishActivation(x) + C |
| PhishActivation: z*tanh(z*Phi(z)); z=a*x+b | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PhishActivation(x) + C |
| SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SuishActivation(x) + C |
| TSReLUActivation: z*tanh(sigma(z)); z=a*x+b | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = TSReLUActivation(x) + C |
| TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = TBSReLUActivation(x) + C |
| LogSigmoidActivation: log(sigma(z)); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LogSigmoidActivation(x) + C |
| dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = dSiLUActivation(x) + C |
| DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = DoubleSiLUActivation(x) + C |
| MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = MSiLUActivation(x) + C |
| TSiLUActivation: tanh(z*sigma(z)); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TSiLUActivation(x) + C |
| ASiLUActivation: atan(z*sigma(z)); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ASiLUActivation(x) + C |
| SwATActivation: z*sigma(atan(z)); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SwATActivation(x) + C |
| RSechActivation: z/cosh(z); z=a*x+b | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = RSechActivation(x) + C |
| LiSHTActivation: z*tanh(z); z=a*x+b | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LiSHTActivation(x) + C |
| SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SoftPlusActivation(x) + C |
| SmishActivation: a*zz*tanh(log(1+sigma(b*zz))) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SmishActivation(x) + C |
| MishActivation: z*tanh(log(1+exp(z))); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = MishActivation(x) + C |
| TanhExpActivation: z*tanh(exp(z)); z=a*x+b | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhExpActivation(x) + C |
| SerfActivation: z*erf(log(1+exp(z))); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SerfActivation(x) + C |
| EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EANAFActivation(x) + C |
| SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = SinSigActivation(x) + C |
| SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SiELUActivation(x) + C |



Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families

| expression | integral and notes |
|------------|--------------------|
| **MaxSig family (x := ai*x+bi pre-affine; d/dx_in = ai * d/dx)** | |
| MaxSig: max(x, sigma(x)) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = MaxSig(x) + C |
| ThLU: x if x >= 0 else tanh(x/2) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ThLU(x) + C |
| DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x)) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = DiffELU(x) + C |
| SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326 | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SELU(x) + C |
| RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1 | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = RSigELU(x) + C |
| RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1 | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = RSigELUD(x) + C |
| HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1 | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = HardReLUE(x) + C |
| ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ELiSH(x) + C |
| HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = HardELiSH(x) + C |
| LSReLU: x/(1+\|x\|) for x <= 0; x for 0 < x < b; log(a*x+1) + \|log(a*b+1) - b\| for x >= b | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = LSReLU(x) + C |
| EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \|a\|**x)) | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EACU(x) + C |
| LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0 | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = LReLU(x) + C |
| IpLU: x for x >= 0 else 1/(1+\|x\|**a) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = IpLU(x) + C |
| PoLU: x for x >= 0 else (1-x)**(-a) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = PoLU(x) + C |
| **Softmax family (Jacobians; p = softmax output over dim; s = support indicator)** | |
| SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k) | LogSumExp-type convex potential F(x) with grad F = SoftmaxActivation(x) (or line integral along path); inverse FTC: integral(J dx) = SoftmaxActivation(x) + C |
| BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k) | LogSumExp-type convex potential F(x) with grad F = BetaSoftmaxActivation(x) (or line integral along path); inverse FTC: integral(J dx) = BetaSoftmaxActivation(x) + C |
| SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map | LogSumExp-type convex potential F(x) with grad F = SoftMax2d(x) (or line integral along path); inverse FTC: integral(J dx) = SoftMax2d(x) + C |
| SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k) | LogSumExp-type convex potential F(x) with grad F = SoftMin(x) (or line integral along path); inverse FTC: integral(J dx) = SoftMin(x) + C |
| LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x) | LogSumExp-type convex potential F(x) with grad F = LogSumExp(x) (or line integral along path); inverse FTC: integral(J dx) = LogSumExp(x) + C |
| Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\|S\|, S = {i: 1 + k*x_(k) > sum_{j<=k} x_(j)} | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Sparsemax(x) + C |
| Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1 | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = Entmax1_5(x) + C |
| EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection) | LogSumExp-type convex potential F(x) with grad F = EntmaxBisect(x) (or line integral along path); inverse FTC: integral(J dx) = EntmaxBisect(x) + C |
| **Square-based family** | |
| SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SQMAX(x) + C |
| **Misc: exp/log/special/pow** | |
| SoftPlus: ln(1 + e**x) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SoftPlus(x) + C |
| Exponential: e**(-x) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = Exponential(x) + C |
| ETanh: a*e**x*tanh(x) | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ETanh(x) + C |
| Symexp: sign(x)*(e**\|x\| - 1) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Symexp(x) + C |
| LAF: 1 + sign(x)*ln(\|x\|) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = LAF(x) + C |
| LogCosh: ln(cosh(x)) | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LogCosh(x) + C |
| GudermannianFunction: (2/pi)*atan(sinh(x)) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = GudermannianFunction(x) + C |
| Arctid: atan(x)**2 - x | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Arctid(x) + C |
| CombHSine: sinh(a*x) + asinh(a*x) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = CombHSine(x) + C |
| ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\|x\|) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = ModifiedArcSinh(x) + C |
| HyperSinh: sinh(x)/3 for x > 0 else x**3/4 | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = HyperSinh(x) + C |
| HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = HcLSH(x) + C |
| HybridReLUSigmoid: relu(x) + x*sigma(x) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = HybridReLUSigmoid(x) + C |
| Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = Snake(x) + C |
| SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SBAF(x) + C |
| PUAF: \|x\|**a for x > c; \|x\|**a*g(x) for -c <= x <= c, g = (c+x)**b/((c+x)**b + (c-x)**b); 0 for x < -c | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = PUAF(x) + C |
| ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ArandaOrdaz(x) + C |
| PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PMAF(x) + C |
| PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \|x\| > a else exp(-(x/b)**2) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PRBF(x) + C |
| Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = Polyexp(x) + C |
| Wave: (1 - x**2)*e**(-a*x**2) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = Wave(x) + C |
| NCU: x - x**3 | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = NCU(x) + C |
| SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3 | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = SPOCU(x) + C |
| **Misc: probability / inverse special functions** | |
| Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = Probit(x) + C |
| Logit: ln(x/(1-x)) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Logit(x) + C |
| **Misc: sigmoid/softplus-based** | |
| SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SmoothHardTanh(x) + C |
| NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0 | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = NIPUNA(x) + C |
| **Misc: trig / Sinc / wavelets / RBF** | |
| Sinc: sin(pi*x)/(pi*x), f(0)=1 | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = Sinc(x) + C |
| MexicanHatTanh: tanh(x)*cos(omega*x) | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = MexicanHatTanh(x) + C |
| WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t) | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = WaveletActivation(x) + C |
| UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u} | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = UniversalQuantumActivation(x) + C |
| MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e] | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = MultiQuadratic(x) + C |
| InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e] | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = InverseMultiQuadratic(x) + C |
| **Misc: chaotic maps** | |
| ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ChaoticActivations(x) + C |
| ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim) | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = ChaoticActivations(x) + C |
| ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim) | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = ChaoticActivations(x) + C |
| ECTR: mode regular: max(tanh(ln(\|x\|+eps)), relu(x)) = x for x > 0; (x**2-1)/(x**2+1) for x < -1; 0 for -1 <= x <= 0; mode lstm: a*(tanh(x**2) + relu(x)) | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ECTR(x) + C |
| **Misc: KDAC / kWTA / reductions** | |
| KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = KDAC(x) + C |
| kWTA: x_i if i in topk(x, k, dim) else 0 | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = kWTA(x) + C |
| VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = VBAF(x) + C |



Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup)

| expression | integral and notes |
|------------|--------------------|
| **Adaptive/ComplexActivations: sums of learned units, maxout-style, kernel** | |
| VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = VAFSplineInterpolationAF(x) + C |
| DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = DY_ReLU(x) + C |
| RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \|\|x-b\|\|_2 over dim (keepdim); step: y = 1[a*x+b<=0]; mod: y = sqrt(r**2 + b**2), r = \|\|x-a\|\|_2 | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = RandNNAcT(x) + C |
| KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = KernelAcT(x) + C |
| **Adaptive/EIS: exponential-integral-style rational/softplus family** | |
| EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EIS_General(x) + C |
| EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EIS1(x) + C |
| EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EIS2(x) + C |
| EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EIS3(x) + C |
| **Adaptive/FractionallyAdaptive: Grunwald-Letnikov fractional derivatives (Gamma-weighted)** | |
| FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z)) | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z) | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0) | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z) | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2))) | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z) | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1) | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = FractionalReLU(x) + C |
| FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5 | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = FractionalLReLU(x) + C |
| FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5 | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = FractionalPReLU(x) + C |
| ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| **Adaptive/LocallyAdaptive: base wrapper** | |
| LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = LAAF(x) + C |
| **Adaptive/NeuronAdaptive: multi-term per-element learned** | |
| NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = NeuronAdaptiveAF(x) + C |
| SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = SpecialNAF(x) + C |
| **Adaptive/Piecewise: piecewise-linear, lookup tables, maxout** | |
| MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = MTLU(x) + C |
| CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = CPN(x) + C |
| Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = Variant_CPN(x) + C |
| LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = LuTU(x) + C |
| Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = Variant_LuTU(x) + C |
| Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Maxout(x) + C |
| Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Maxout_(x) + C |
| **Adaptive/Mixture: ensembles of base activations f_i (frozen), N terms** | |
| ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = ABU(x) + C |
| MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = MoGU_(x) + C |
| MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a | LogSumExp-type convex potential F(x) with grad F = MinMaxABU(x) (or line integral along path); inverse FTC: integral(J dx) = MinMaxABU(x) + C |
| TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TCA(x) + C |
| TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i | LogSumExp-type convex potential F(x) with grad F = TCAv2(x) (or line integral along path); inverse FTC: integral(J dx) = TCAv2(x) + C |
| APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = APAF(x) + C |
| GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GABU(x) + C |
| DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = DeepKroneckerNN(x) + C |
| RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = RowdyAF(x) + C |
| SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SLAF(x) + C |
| ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = ChPAF(x) + C |
| LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = LPAF(x) + C |
| HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = HPAF(x) + C |
| MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = MoGU(x) + C |
| FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency) | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = FourierSeries(x) + C |
| PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = PAU(x) + C |
| SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i)) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SafePAU(x) + C |
| RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = RPAU(x) + C |
| ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator) | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = ERA(x) + C |
| OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i) | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = OPAU(x) + C |
| SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SafeOPAU(x) + C |
| **Adaptive/Misc: special-function, spline, RBF, kernel and iterative units** | |
| ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ARBF(x) + C |
| PGELU: y = x*Phi(x/a), per-element a | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = PGELU(x) + C |
| GEU: y = Phi(x/a), per-element a (Gaussian error unit) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GEU(x) + C |
| SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = MeLU(x) + C |
| APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = APLU(x) + C |
| APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = APALU(x) + C |
| SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SPLASH(x) + C |
| MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = MBA(x) + C |
| SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SIAF(x) + C |
| SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SplineInterpolationAF(x) + C |
| TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TruG(x) + C |
| ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ARiA(x) + C |
| MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d | Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f |
| ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered) | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = ExpCos(x) + C |
| AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = AdaptiveGabor(x) + C |
| IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = IterativeRefractoryReLU(x) + C |
| RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = RefractoryReLU(x) + C |
| OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear | LogSumExp-type convex potential F(x) with grad F = OGAB(x) (or line integral along path); inverse FTC: integral(J dx) = OGAB(x) + C |
| RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant) | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = RationalTanh5_4(x) + C |
| AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0) | LogSumExp-type convex potential F(x) with grad F = AdACT(x) (or line integral along path); inverse FTC: integral(J dx) = AdACT(x) + C |
| MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16 | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = MetaACON(x) + C |


Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units

| expression | integral and notes |
|------------|--------------------|
| **Adaptive/Relu** | |
| PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = PReLU(x) + C |
| FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = FunPReLU(x) + C |
| SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SAU(x) + C |
| SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2 | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SMU(x) + C |
| ErfReLU: x if x>=0 else a*erf(x) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = ErfReLU(x) + C |
| RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = RMAF(x) + C |
| PVLU: relu(x) + a*sin(b*x) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = PVLU(x) + C |
| HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = HexaReLU(x) + C |
| NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = NParameterSplineReLU(x) + C |
| SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SoftExponential(x) + C |
| PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = PDELU(x) + C |
| EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EDELU(x) + C |
| PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = PELU(x) + C |
| AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = AdaptiveCombinationReLU(x) + C |
| RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = RePSKU(x) + C |
| RePSHU: 2*x - RePSKU(x) if x>=b else 0 | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = RePSHU(x) + C |
| RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = RePSU(x) + C |
| PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = PFPLUS(x) + C |
| ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5] | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ReLTanh(x) + C |
| BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = BLU(x) + C |
| ReBLU: BLU(x) if x>0 else 0 | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = ReBLU(x) + C |
| AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = AOAF(x) + C |
| DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = DReLU(x) + C |
| ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = ChaoticReLU(x) + C |
| AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = AELU(x) + C |
| **Adaptive/SAVEInspiredActivations** | |
| SAVEInspiredSin: a*sin(b*x+c) | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = SAVEInspiredSin(x) + C |
| SAVEInspiredExp: a*e**(b*x) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SAVEInspiredExp(x) + C |
| SAVEInspiredPow: a*x**(1-b) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SAVEInspiredPow(x) + C |
| SAVEInspiredPowReLU: a*relu(x)**b | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SAVEInspiredPowReLU(x) + C |
| SAVEInspiredExpSig: e**x/(1+e**(-a*x)) | orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = SAVEInspiredExpSig(x) + C |
| SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d)) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SAVEInspiredLinDiv(x) + C |
| SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SAVEInspiredFuncReLU(x) + C |
| SAVEInspiredReluFunc: relu(f_1(x)*f_2(x)) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SAVEInspiredReluFunc(x) + C |
| **Adaptive/Sigmoid** | |
| AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2 | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = AdaptiveSigmoid(x) + C |
| ASSF: sigma(a*x) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ASSF(x) + C |
| TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped) | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhSoft(x) + C |
| TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1 | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhSoft1(x) + C |
| TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8 | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhSoft2(x) + C |
| TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1 | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhSoft3(x) + C |
| PSF: sigma(x)**m | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PSF(x) + C |
| GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8 | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = GRA(x) + C |
| **Adaptive/Softmax** | |
| TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x) | LogSumExp-type convex potential F(x) with grad F = TunedSoftmax(x) (or line integral along path); inverse FTC: integral(J dx) = TunedSoftmax(x) + C |
| LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim | LogSumExp-type convex potential F(x) with grad F = LNORM(x) (or line integral along path); inverse FTC: integral(J dx) = LNORM(x) + C |
| GLSoftmax: softmax(LNORM(x)) over dim | LogSumExp-type convex potential F(x) with grad F = GLSoftmax(x) (or line integral along path); inverse FTC: integral(J dx) = GLSoftmax(x) + C |
| PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = PNORM(x) + C |
| GPSoftmax: softmax(PNORM(x)) over dim | LogSumExp-type convex potential F(x) with grad F = GPSoftmax(x) (or line integral along path); inverse FTC: integral(J dx) = GPSoftmax(x) + C |
| FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8) | LogSumExp-type convex potential F(x) with grad F = FunctionalSoftMax(x) (or line integral along path); inverse FTC: integral(J dx) = FunctionalSoftMax(x) + C |
| **Adaptive/SquareRoot** | |
| MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = MSRF(x) + C |
| StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = StepPlus(x) + C |
| BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = BipolarPlus(x) + C |
| SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SReLUPlus(x) + C |
| TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = TSAFPlus(x) + C |
| HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = HardShrinkPlus(x) + C |
| MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = MeLUPlus(x) + C |
| ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = ELUPlus(x) + C |
| SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SignReLU(x) + C |
| SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps) | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SignReLUPlus(x) + C |
| MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = MishPlus(x) + C |
| **Adaptive/WeightedSigmoid** | |
| AdaptiveSwish: x*sigma(a*x) (uses ASSF) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = AdaptiveSwish(x) + C |
| ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ACON_B(x) + C |
| ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ACORN_C(x) + C |
| PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PATS(x) + C |
| AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = AQuLU(x) + C |
| SinLU: (x + a*sin(b*x))*sigma(x) | termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = SinLU(x) + C |
| ErfAct: x*erf(a*e**(b*x)) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ErfAct(x) + C |
| PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PSerf(x) + C |
| Swim: 0.5*x*(1 + a*x/sqrt(1+x**2)) | radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = Swim(x) + C |
| **Complex** | |
| ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexActivation(x) + C |
| ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = ModReLU(x) + C |
| zReLU: z if 0<=arg(z)<=pi/2 else 0 | piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = zReLU(x) + C |
| ComplexSigmoid: 1/(1+e**(-z)) (holomorphic) | log(1 + exp(z)) + C (holomorphic branch); inverse FTC: integral(f'(x) dx) = ComplexSigmoid(x) + C |
| ComplexTanh: sinh(z)/cosh(z) (holomorphic) | log(cosh(z)) + C (holomorphic branch); inverse FTC: integral(f'(x) dx) = ComplexTanh(x) + C |
| ComplexSiLU: z*sigma(z) (holomorphic) | z * log(1 + exp(z)) + Li_2(-exp(z)) + C (holomorphic); inverse FTC: integral(f'(x) dx) = ComplexSiLU(x) + C |
| ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexSoftplus(x) + C |
| ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexMish(x) + C |
| ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option) | log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexGELU(x) + C |
| ComplexSoftsign: z/(1+abs(z)) | erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexSoftsign(x) + C |
| ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b) | log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexGLU(x) + C |
| ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log) | -Li_2(-exp(-z)) + C (holomorphic); inverse FTC: integral(f'(x) dx) = ComplexLogSigmoid(x) + C |
| ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire) | Si(pi*z) / pi + C (entire); inverse FTC: integral(f'(x) dx) = ComplexSinc(x) + C |
| ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept) | logsumexp(\|z\|) potential in magnitude; phase-preserving; inverse FTC: integral(f'(x) dx) = ComplexSoftmax(x) + C |
| ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0) | line integral wrt \|z\|; logsumexp(\|z\|) potential; inverse FTC: integral(f'(x) dx) = ComplexLogSoftmax(x) + C |
| ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k | complex contour / Wirtinger antiderivative (path-independent if d f/dz* = 0); inverse FTC: integral(f'(z) dz) = ComplexCustomStringActivationLayer(z) + C |
| **ConvolutionActivations** | |
| ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = ConvolutionActivation(x) + C |
| **GatedLinearUnits** | |
| GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f) | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = GatedLinearUnits(x) + C |
| GLUActivation: f1(x1)*f2(x2) | wrt x1: F1(x1)*f2(x2) + C; wrt x2: f1(x1)*F2(x2) + C (F_i' = f_i); inverse FTC: integral(f'(x) dx) = GLUActivation(x) + C |
| GTUActivation: tanh(x1)*sigma(x2) | wrt x1: log(cosh(x1))*sigma(x2) + C; wrt x2: tanh(x1)*log(1+exp(x2)) + C; inverse FTC: integral(f'(x) dx) = GTUActivation(x) + C |
| ReGLUActivation: x1*relu(x2) | wrt x1: 0.5*x1**2*relu(x2) + C; wrt x2: x1*0.5*max(0,x2)**2 + C; inverse FTC: integral(f'(x) dx) = ReGLUActivation(x) + C |
| GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable) | wrt x1: 0.5*x1**2*GELU(x2) + C; wrt x2: x1*(0.5*(x2**2-1)*Phi(x2)+0.5*x2*phi(x2)) + C; inverse FTC: integral(f'(x) dx) = GEGLUActivation(x) + C |
| SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable) | wrt x1: 0.5*x1**2*x2*sigma(x2) + C; wrt x2: x1*(x2*log(1+exp(x2))+Li_2(-exp(x2))) + C; inverse FTC: integral(f'(x) dx) = SwiGLUActivation(x) + C |
| EGLUActivation: x1*e**(-x2**2) | wrt x1: 0.5*x1**2*exp(-x2**2) + C; wrt x2: 0.5*sqrt(pi)*x1*erf(x2) + C; inverse FTC: integral(f'(x) dx) = EGLUActivation(x) + C |
| LiGLUActivation: x1*x2 (bilinear) | wrt x1: 0.5*x1**2*x2 + C; wrt x2: 0.5*x1*x2**2 + C; inverse FTC: integral(f'(x) dx) = LiGLUActivation(x) + C |
| SEGLUActivation: sigma(x1)*e**(x2) | wrt x1: log(1+exp(x1))*exp(x2) + C; wrt x2: sigma(x1)*exp(x2) + C; inverse FTC: integral(f'(x) dx) = SEGLUActivation(x) + C |
| CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k | antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = CustomStringActivationLayer(x) + C |





==================== POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND ====================

Scope: antiderivatives, definite/surface/volume integrals, potentials, inverse variational functionals, discrete/q-/time-scale summation opposites, and stochastic integrals matching every domain in derivatives.md Part 5.

Polynomial Space:

| expression | integral / analogue |
|------------|---------------------|
| p(x) = sum_(k=0..n) a_k * x**k | sum_(k=0..n) (a_k / (k+1)) * x**(k+1) + C |
| p(x) in Horner form | x * (a_0 + x*(a_1/2 + x*(a_2/3 + ...))) + C |
| p(x) in Taylor basis sum a_k (x-c)**k | sum_(k=0..n) (a_k / (k+1)) * (x - c)**(k+1) + C |
| Bernstein basis B_(i,n)(t) on [0, 1] | integral(0..1) B_(i,n)(t) dt = 1 / (n + 1); indefinite: (1/(n+1)) * sum_(j=i+1..n+1) B_(j,n+1)(t) + C |
| Legendre P_n(x) | (P_(n+1)(x) - P_(n-1)(x)) / (2*n + 1) + C (n >= 1); integral(-1..1) P_m(x)*P_n(x) dx = 2*delta_mn / (2*n + 1) |
| Chebyshev 1st kind T_n(x) | (T_(n+1)(x)/(n+1) - T_(n-1)(x)/(n-1)) / 2 + C (n >= 2); integral(-1..1) T_m*T_n / sqrt(1-x**2) dx = (pi/2)*delta_mn (pi for m=n=0) |
| Chebyshev 2nd kind U_n(x) | T_(n+1)(x) / (n + 1) + C; integral(-1..1) U_m*U_n * sqrt(1-x**2) dx = (pi/2)*delta_mn |
| Hermite H_n(x) (physicist) | H_(n+1)(x) / (2*(n + 1)) + C; integral(-inf..inf) H_m*H_n * e**(-x**2) dx = sqrt(pi) * 2**n * n! * delta_mn |
| Laguerre L_n(x) | L_n(x) - L_(n+1)(x) + C; integral(0..inf) L_m*L_n * e**(-x) dx = delta_mn |
| Jacobi P_n^(alpha, beta)(x) | 2*(n+alpha+beta) / ((n+alpha+beta+1)*(2n+alpha+beta)) ... via Rodrigues / raising |
| Gauss-Legendre / Clenshaw-Curtis quadrature | exact for all polynomials up to degree 2n-1 (Gauss) or n (Clenshaw-Curtis) |
| Multivariate monomial x**alpha = prod x_i**a_i over simplex Delta_n | prod(a_i!) / (n + sum a_i)! |
| Multivariate monomial x**(2*a) over unit sphere S**(n-1) | 2 * prod Gamma(a_i + 1/2) / Gamma(sum a_i + n/2) |
| Multivariate monomial x**(2*a) over unit ball B**n | 2 * prod Gamma(a_i + 1/2) / ((n + 2*sum a_i) * Gamma(sum a_i + n/2)) |
| Rational function P(x) / Q(x) (Hermite reduction) | rational part R(x) + transcendental logarithmic part sum c_j * ln(x - r_j) + C |
| Symmetric power sum p_k(x) = sum x_i**k | partial integral wrt x_i: x_i**(k+1)/(k+1) + C |

Vector Space and Vector Calculus (Euclidean R**n unless noted):

| expression | integral / analogue |
|------------|---------------------|
| Linear map L(x) = A x | line integral along r(t): integral(0..1) (A*r(t)) . r'(t) dt; potential (1/2)*x^T*A*x if A symmetric |
| Conservative vector field F = grad phi | integral_C F . dr = phi(b) - phi(a) (path-independent); phi(x) = integral(0..1) F(t*x) . x dt |
| Exactness / Poincare lemma (star-shaped domain) | dF_i/dx_j = dF_j/dx_i (curl F = 0 in R**3) <=> F = grad phi |
| Arc length of curve r(t), t in [a, b] | L = integral(a..b) \|\|r'(t)\|\| dt |
| Scalar line integral integral_C f ds | integral(a..b) f(r(t)) * \|\|r'(t)\|\| dt |
| Vector line integral (work / circulation) integral_C F . dr | integral(a..b) F(r(t)) . r'(t) dt |
| Surface area of r(u, v) over D | iint_D \|\|r_u x r_v\|\| du dv |
| Scalar surface integral iint_S f dS | iint_D f(r(u, v)) * \|\|r_u x r_v\|\| du dv |
| Vector flux integral iint_S F . dS | iint_D F(r(u, v)) . (r_u x r_v) du dv |
| Green's Theorem (2D) | oint_dD (P dx + Q dy) = iint_D (dQ/dx - dP/dy) dx dy |
| Green's Area Formula | Area(D) = (1/2) * oint_dD (x dy - y dx) = oint_dD x dy = -oint_dD y dx |
| Stokes' Theorem (3D) | oint_dS F . dr = iint_S (curl F) . dS |
| Gauss Divergence Theorem (R**n) | iiint_V (div F) dV = oiint_dV F . n dS |
| Green's First Identity | iiint_V (u * Laplacian v + grad u . grad v) dV = oiint_dV u * (grad v . n) dS |
| Green's Second Identity | iiint_V (u * Laplacian v - v * Laplacian u) dV = oiint_dV (u * dv/dn - v * du/dn) dS |
| Helmholtz Decomposition (decaying F in R**3) | F = -grad phi + curl A, where phi(x) = (1/(4*pi)) * iiint div F(y)/\|\|x-y\|\| dV, A(x) = (1/(4*pi)) * iiint curl F(y)/\|\|x-y\|\| dV |
| Biot-Savart Law (inverse of curl B = mu_0 J) | B(x) = (mu_0/(4*pi)) * iiint (J(y) x (x-y)) / \|\|x-y\|\|**3 dV |
| Newtonian / Coulomb Potential (inverse of Laplacian phi = -rho) | phi(x) = (1/(4*pi)) * iiint rho(y) / \|\|x-y\|\| dV (in R**3) |
| Generalized Stokes' Theorem (differential forms) | integral_M d omega = integral_(dM) omega |
| Spherical coordinates Jacobian | dV = r**2 * sin(theta) dr dtheta dphi |
| Cylindrical coordinates Jacobian | dV = r dr dtheta dz |

Function Spaces and Functional Integrals (Calculus of Variations, Distributions):

| expression | integral / analogue |
|------------|---------------------|
| Euler-Lagrange inverse (from ODE to action) | S[q] = integral(t0..t1) L(t, q, q') dt where dL/dq - d/dt(dL/dq') = 0 |
| Dirichlet energy (inverse of -Laplacian u = f) | J[u] = integral_Omega ((1/2)*\|\|grad u\|\|**2 - f*u) dx |
| p-Laplacian energy (inverse of -div(\|grad u\|^(p-2) grad u)) | J_p[u] = (1/p) * integral_Omega \|\|grad u\|\|**p dx |
| Total variation functional | TV(u) = integral_Omega \|\|grad u\|\| dx (or sup integral u div phi dx, \|\|phi\|\|_inf <= 1) |
| Dirac delta delta(x) | antiderivative: H(x) + C (Heaviside step); integral(-inf..inf) f(x)*delta(x - a) dx = f(a) |
| Heaviside step H(x) | antiderivative: max(0, x) + C = x * H(x) + C |
| delta'(x) (distributional derivative of delta) | antiderivative: delta(x) + C; integral f(x)*delta'(x-a) dx = -f'(a) |
| delta^(n)(x) | antiderivative: delta^(n-1)(x) + C; integral f(x)*delta^(n)(x-a) dx = (-1)**n * f^(n)(a) |
| 1 / x (Cauchy principal value) | P.V. integral(-a..b) f(x)/x dx = lim_(eps->0+) (integral(-a..-eps) + integral(eps..b)) f(x)/x dx |
| Hilbert Transform H[f](x) | (1/pi) * P.V. integral(-inf..inf) f(t) / (x - t) dt |
| Weak antiderivative in Sobolev space W**(1,p) | u(x) = u(a) + integral(a..x) u'(t) dt (absolutely continuous representative) |
| Lebesgue integral integral f d mu | sup { sum c_i * mu(E_i) : 0 <= sum c_i * 1_(E_i) <= f } |
| Bochner integral (Banach-space valued) | limit of integrals of simple Banach-valued functions; \|\|integral f d mu\|\| <= integral \|\|f\|\| d mu |
| Haar integral on compact group G | unique left-invariant Radon probability measure integral_G f(g*x) d mu(x) = integral_G f(x) d mu(x) |
| Wiener path integral | integral_(C[0,T]) F(w) dW(w) (Brownian bridge / Feynman-Kac formula) |
| Feynman path integral (formal) | integral D[q] exp((i/hbar) * S[q]) |

Tensors (index notation, Einstein summation; T, S tensors, g = metric):

| expression | integral / analogue |
|------------|---------------------|
| Riemannian volume integral | integral_M f * sqrt(\|det g\|) d^n x |
| Divergence theorem on Riemannian manifold | integral_M (nabla_i V^i) sqrt(\|det g\|) d^n x = integral_(dM) V^i n_i dS |
| Gauss-Bonnet Theorem (2D closed surface M) | integral_M K dA = 2 * pi * chi(M) (K = Gaussian curvature, chi = Euler characteristic) |
| Einstein-Hilbert Action | S_EH[g] = (1/(16*pi*G)) * integral_M (R - 2*Lambda) * sqrt(-det g) d^4 x |
| Yang-Mills Action | S_YM[A] = -(1/4) * integral tr(F_(mu nu) F^(mu nu)) * sqrt(-det g) d^4 x |
| Chern-Simons Action (3D) | S_CS[A] = (k/(4*pi)) * integral_M tr(A ^ dA + (2/3) A ^ A ^ A) |
| Geodesic length functional | L[gamma] = integral(0..1) sqrt(g_ij(gamma) * gamma'^i * gamma'^j) dt |
| Covariant antiderivative along curve gamma(t) | parallel transport P_(t0->t) + integral(t0..t) P_(s->t)(nabla_t T(s)) ds |
| Contraction commutes with integral | integral C(T) d mu = C(integral T d mu) |
| Tensor-product linearity | integral (A ⊗ T(t)) dt = A ⊗ integral T(t) dt |

Matrices (scalar functions and matrix-valued functions; X is n x n unless stated):

| expression | integral / analogue |
|------------|---------------------|
| I (identity map wrt X) | X + C |
| e**(t*A) wrt t | A**(-1) * (e**(t*A) - I) + C (invertible A); sum_(k=0..inf) t**(k+1)/(k+1)! * A**k + C |
| X * e**(t*X) wrt t | e**(t*X) + C |
| integral(0..1) e**(s*X) * E * e**((1-s)*X) ds | Frechet derivative L_exp(X)[E] (Duhamel's formula) |
| integral(0..inf) (X + s*I)**(-1) * E * (X + s*I)**(-1) ds | Frechet derivative L_log(X)[E] |
| integral(0..inf) e**(s*A) * Q * e**(s*A^T) ds | Lyapunov solution P (A*P + P*A^T + Q = 0, Hurwitz A) |
| integral(0..inf) e**(s*A) * C * e**(s*B) ds | Sylvester solution X (A*X + X*B + C = 0) |
| tr(X**(n-1))^T wrt X | tr(X**n) / n + C |
| A^T * B^T wrt X | tr(A * X * B) + C |
| X**(-T) wrt X | ln(det(X)) + C = tr(ln(X)) + C |
| det(X) * X**(-T) wrt X | det(X) + C |
| e**(X^T) wrt X | tr(e**X) + C |
| f'(X)^T wrt X | tr(f(X)) + C |
| Magnus expansion (solution of Y' = A(t)*Y) | Y(t) = exp(Omega(t)) * Y(0), Omega_1 = integral(0..t) A(s) ds, Omega_2 = (1/2)*integral(0..t) ds1 integral(0..s1) [A(s1), A(s2)] ds2 |
| Dyson series (time-ordered exponential) | T exp(integral(0..t) A(s) ds) = I + sum_(n=1..inf) integral(0..t) dt1 ... integral(0..t_(n-1)) A(t1)...A(tn) dtn |
| Haar integral on U(n) / O(n) (Weingarten calculus) | integral_U(n) U_i1j1 ... U*_k1l1 dU via Weingarten functions Wg(sigma, n) |
| Gaussian Unitary Ensemble (GUE) matrix integral | Z_N = integral exp(-(N/2)*tr(H**2)) dH |

Number Theory and Discrete Structures:

| expression | integral / analogue |
|------------|---------------------|
| Indefinite sum (discrete opposite of Delta f(x)) | sum f(x) = F(x) + C where Delta F(x) = F(x+1) - F(x) = f(x) |
| Abel Summation (Summation by Parts) | sum_(k=m..n) a_k * b_k = A_n * b_n - A_(m-1) * b_m - sum_(k=m..n-1) A_k * (b_(k+1) - b_k) |
| Euler-Maclaurin Summation Formula | sum_(k=a+1..b) f(k) = integral(a..b) f(x) dx + sum_(k=1..p) (B_k/k!)*(f^(k-1)(b) - f^(k-1)(a)) + R_p |
| Dirichlet series antiderivative wrt s: -a_n * ln(n) * n**(-s) | a_n * n**(-s) + C (termwise) |
| Dirichlet series integral wrt s (n >= 2) | integral sum_(n>=2) a_n * n**(-s) ds = -sum_(n>=2) a_n / (ln(n) * n**s) + C |
| zeta(s) Mellin integral representation | zeta(s) = (1 / Gamma(s)) * integral(0..inf) x**(s-1) / (e**x - 1) dx (Re(s) > 1) |
| Perron's Formula (summatory function from Dirichlet series) | sum_(n<=x) a_n = (1/(2*pi*i)) * integral(c-i*inf..c+i*inf) F(s) * x**s / s ds |
| Mellin Transform M[f](s) | integral(0..inf) x**(s-1) * f(x) dx |
| Inverse Mellin Transform | (1/(2*pi*i)) * integral(c-i*inf..c+i*inf) x**(-s) * M[f](s) ds |
| Volkenborn p-adic integral | integral_(Z_p) f(x) dx = lim_(n->inf) p**(-n) * sum_(j=0..p**n-1) f(j) |
| Cauchy Coefficient Extraction integral | [z**n] f(z) = (1/(2*pi*i)) * oint f(z) / z**(n+1) dz |
| Mobius Inversion (discrete integral/derivative pair) | g(n) = sum_(d\|n) f(d) <=> f(n) = sum_(d\|n) mu(d) * g(n/d) |

Discrete, q-, Time-Scale and Stochastic Calculus:

| expression | integral / analogue |
|------------|---------------------|
| Fundamental Theorem of Sum Calculus | sum_(k=a..b-1) Delta f(k) = f(b) - f(a) |
| x**(n falling) discrete antiderivative | x**((n+1) falling) / (n + 1) + C (n != -1) |
| a**x discrete antiderivative | a**x / (a - 1) + C (a != 1) |
| 2**x discrete antiderivative | 2**x + C |
| C(x, k) discrete antiderivative | C(x, k + 1) + C |
| 1 / (x + 1) discrete antiderivative | H_x + C (harmonic number) |
| ln(x) discrete antiderivative | ln(Gamma(x)) + C |
| x * x! discrete antiderivative | x! + C |
| sin(a*x) discrete antiderivative | -cos(a*(x - 1/2)) / (2 * sin(a/2)) + C |
| cos(a*x) discrete antiderivative | sin(a*(x - 1/2)) / (2 * sin(a/2)) + C |
| Jackson q-integral | integral(0..x) f(t) d_q t = (1 - q) * x * sum_(k=0..inf) q**k * f(q**k * x) |
| q-power antiderivative: x**n | x**(n+1) / [n+1]_q + C, [n]_q = (1 - q**n)/(1 - q) |
| Time-scale delta integral | integral(a..b) f^Delta(t) Delta t = f(b) - f(a) |
| Time-scale nabla integral | integral(a..b) f^nabla(t) nabla t = f(b) - f(a) |
| Ito stochastic integral | I_T(H) = integral(0..T) H_t dW_t = lim sum H_(t_i) * (W_(t_(i+1)) - W_(t_i)) |
| Ito integral of W_t dW_t | (1/2) * (W_T**2 - T) |
| Stratonovich integral of W_t o dW_t | (1/2) * W_T**2 |
| Skorokhod integral | adjoint of Malliavin derivative D: E[F * delta(u)] = E[<DF, u>_H] |
| Riemann-Liouville fractional integral I**a f(x) | (1 / Gamma(a)) * integral(0..x) (x - t)**(a-1) * f(t) dt |
| Weyl fractional integral W**(-a) f(x) | (1 / Gamma(a)) * integral(x..inf) (t - x)**(a-1) * f(t) dt |
| Lebesgue-Stieltjes integral | integral f(x) dg(x) |
| Choquet integral (non-additive capacity mu) | integral(0..inf) mu({x : f(x) >= t}) dt |
| Sugeno integral (fuzzy measure mu) | sup_(alpha in [0,1]) min(alpha, mu({x : f(x) >= alpha})) |
| Kantorovich dual integral (optimal transport) | sup_(phi + psi <= c) (integral phi d mu + integral psi d nu) |

==================== INDEFINITE INTEGRAL HANDBOOK (GRADSHTEYN-RYZHIK STYLE EXTENSION) ====================

Extension part: additional indefinite-integral families (partial-fraction cases, radicals, Euler and Chebyshev substitutions, trig/hyperbolic powers and products, reduction formulas, inverse functions, logs, x**n times transcendental functions, quadratic radicals in all sign cases), each with the domain on which the antiderivative is valid (all results + C; a, b, c, p, q, m, n are constants, a > 0 unless stated).


Rational Functions and Partial-Fraction Cases (extension):

| expression | result |
|---|---|
| **Quadratic denominators by discriminant** | |
| 1 / (x**2 + a*x + b) (4*b > a**2) | (2/sqrt(4*b - a**2)) * atan((2*x + a)/sqrt(4*b - a**2)) + C |
| 1 / (x**2 + a*x + b) (a**2 > 4*b) | (1/sqrt(a**2 - 4*b)) * ln(\|(2*x + a - sqrt(a**2 - 4*b))/(2*x + a + sqrt(a**2 - 4*b))\|) + C |
| 1 / (x**2 + a*x + b) (a**2 = 4*b) | -2 / (2*x + a) + C |
| 1 / (a*x**2 + b*x + c) (4*a*c > b**2) | (2/sqrt(4*a*c - b**2)) * atan((2*a*x + b)/sqrt(4*a*c - b**2)) + C |
| (p*x + q) / (x**2 + a**2) | (p/2) * ln(x**2 + a**2) + (q/a) * atan(x/a) + C |
| (p*x + q) / (x**2 + a*x + b) (4*b > a**2) | (p/2) * ln(x**2 + a*x + b) + ((2*q - a*p)/sqrt(4*b - a**2)) * atan((2*x + a)/sqrt(4*b - a**2)) + C |
| (p*x + q) / (x**2 + a*x + b)**2 (4*b > a**2) | -p/(2*(x**2 + a*x + b)) + ((2*q - a*p)/(4*b - a**2)) * ((2*x + a)/(x**2 + a*x + b) + (4/sqrt(4*b - a**2)) * atan((2*x + a)/sqrt(4*b - a**2))) / 2 + C |
| **Powers of x**2 + a**2 and x**2 - a**2** | |
| 1 / (x**2 + a**2)**3 | x / (4*a**2*(x**2 + a**2)**2) + 3*x / (8*a**4*(x**2 + a**2)) + 3*atan(x/a) / (8*a**5) + C |
| x / (x**2 + a**2)**2 | -1 / (2*(x**2 + a**2)) + C |
| x**2 / (x**2 + a**2)**2 | -x / (2*(x**2 + a**2)) + atan(x/a) / (2*a) + C |
| x**2 / (x**2 + a**2)**3 | -x / (4*(x**2 + a**2)**2) + x / (8*a**2*(x**2 + a**2)) + atan(x/a) / (8*a**3) + C |
| 1 / (x**2 - a**2)**2 | -x / (2*a**2*(x**2 - a**2)) - (1/(4*a**3)) * ln(\|(x - a)/(x + a)\|) + C |
| x**2 / (x**2 - a**2)**2 | -x / (2*(x**2 - a**2)) + (1/(4*a)) * ln(\|(x - a)/(x + a)\|) + C |
| 1 / (x**2 + a**2)**4 | x/(6*a**2*(x**2 + a**2)**3) + 5*x/(24*a**4*(x**2 + a**2)**2) + 5*x/(16*a**6*(x**2 + a**2)) + 5*atan(x/a)/(16*a**7) + C |
| I_n = integral(dx/(x**2 + a**2)**n) (recurrence, n >= 2) | I_n = x / (2*(n-1)*a**2*(x**2 + a**2)**(n-1)) + ((2*n - 3)/(2*(n-1)*a**2)) * I_(n-1), I_1 = atan(x/a)/a |
| J_n = integral(dx/(x**2 - a**2)**n) (recurrence, n >= 2) | J_n = -x / (2*(n-1)*a**2*(x**2 - a**2)**(n-1)) - ((2*n - 3)/(2*(n-1)*a**2)) * J_(n-1), J_1 = (1/(2*a)) * ln(\|(x - a)/(x + a)\|) |
| **Simple poles, double poles and mixed denominators** | |
| 1 / (x*(x + a)) | (1/a) * ln(\|x/(x + a)\|) + C |
| 1 / (x**2*(x + a)) | -1/(a*x) + (1/a**2) * ln(\|(x + a)/x\|) + C |
| 1 / (x*(x + a)**2) | 1/(a*(x + a)) + (1/a**2) * ln(\|x/(x + a)\|) + C |
| 1 / (x*(x**2 + a**2)) | (1/(2*a**2)) * ln(x**2/(x**2 + a**2)) + C |
| 1 / (x**2*(x**2 + a**2)) | -1/(a**2*x) - atan(x/a)/a**3 + C |
| 1 / (x*(x**2 - a**2)) (x > a) | (1/(2*a**2)) * ln(\|(x**2 - a**2)/x**2\|) + C |
| 1 / (x**2*(x**2 - a**2)) | 1/(a**2*x) + (1/(2*a**3)) * ln(\|(x - a)/(x + a)\|) + C |
| 1 / ((x - a)**2*(x - b)) (a != b) | -1/((a - b)*(x - a)) - (1/(a - b)**2) * ln(\|(x - a)/(x - b)\|) + C |
| 1 / ((x + a)*(x + b)*(x + c)) (a, b, c distinct, x > 0) | ln(x + a)/((b - a)*(c - a)) + ln(x + b)/((a - b)*(c - b)) + ln(x + c)/((a - c)*(b - c)) + C |
| x / ((x + a)*(x + b)) (a != b) | (a*ln(\|x + a\|) - b*ln(\|x + b\|))/(a - b) + C |
| (a*x + b) / (c*x + d) (c != 0) | (a/c)*x + ((b*c - a*d)/c**2) * ln(\|c*x + d\|) + C |
| 1 / (x*(x**3 + a)) (a > 0; general n: (1/(n*a)) * ln(x**n/(x**n + a))) | (1/(3*a)) * ln(x**3/(x**3 + a)) + C |
| x**2 / (x**3 + a**3) | (1/3) * ln(x**3 + a**3) + C |
| x**3 / (x**4 + a**4) | (1/4) * ln(x**4 + a**4) + C |
| (2*x + a) / (x**2 + a*x + b) | ln(\|x**2 + a*x + b\|) + C |
| **Cubic and quartic denominators** | |
| 1 / (x**3 + a**3) | (1/(6*a**2)) * ln((x + a)**2/(x**2 - a*x + a**2)) + (1/(sqrt(3)*a**2)) * atan((2*x - a)/(sqrt(3)*a)) + C |
| 1 / (x**3 - a**3) (x > a) | (1/(6*a**2)) * ln((x - a)**2/(x**2 + a*x + a**2)) - (1/(sqrt(3)*a**2)) * atan((2*x + a)/(sqrt(3)*a)) + C |
| x / (x**3 + a**3) | (1/(6*a)) * ln((x**2 - a*x + a**2)/(x + a)**2) + (1/(sqrt(3)*a)) * atan((2*x - a)/(sqrt(3)*a)) + C |
| x / (x**3 - a**3) (x > a) | (1/(6*a)) * ln((x - a)**2/(x**2 + a*x + a**2)) + (1/(sqrt(3)*a)) * atan((2*x + a)/(sqrt(3)*a)) + C |
| 1 / (x**4 + a**4) | (1/(4*sqrt(2)*a**3)) * ln((x**2 + sqrt(2)*a*x + a**2)/(x**2 - sqrt(2)*a*x + a**2)) + (1/(2*sqrt(2)*a**3)) * (atan(sqrt(2)*x/a + 1) + atan(sqrt(2)*x/a - 1)) + C |
| x**2 / (x**4 + a**4) | (1/(4*sqrt(2)*a)) * ln((x**2 - sqrt(2)*a*x + a**2)/(x**2 + sqrt(2)*a*x + a**2)) + (1/(2*sqrt(2)*a)) * (atan(sqrt(2)*x/a + 1) + atan(sqrt(2)*x/a - 1)) + C |
| x / (x**4 + a**4) | atan(x**2/a**2) / (2*a**2) + C |
| 1 / (x**4 - a**4) | (1/(4*a**3)) * ln(\|(x - a)/(x + a)\|) - atan(x/a)/(2*a**3) + C |
| x**2 / (x**4 - a**4) | (1/(4*a)) * ln(\|(x - a)/(x + a)\|) + atan(x/a)/(2*a) + C |
| (x**2 + 1) / (x**4 + 1) (x > 0 (add pi/sqrt(2) across x = 0)) | (1/sqrt(2)) * atan((x**2 - 1)/(sqrt(2)*x)) + C |
| (x**2 - 1) / (x**4 + 1) | (1/(2*sqrt(2))) * ln((x**2 - sqrt(2)*x + 1)/(x**2 + sqrt(2)*x + 1)) + C |
| 1 / (x**4 + x**2 + 1) | (1/4) * ln((x**2 + x + 1)/(x**2 - x + 1)) + (1/(2*sqrt(3))) * (atan((2*x + 1)/sqrt(3)) + atan((2*x - 1)/sqrt(3))) + C |
| 1 / (x**4 + 1)**2 | x/(4*(x**4 + 1)) + (3/4) * (1/(4*sqrt(2))) * ln((x**2 + sqrt(2)*x + 1)/(x**2 - sqrt(2)*x + 1)) + (3/4) * (1/(2*sqrt(2))) * (atan(sqrt(2)*x + 1) + atan(sqrt(2)*x - 1)) + C |
| (x**4 + 1) / (x**6 + 1) | atan(x) + atan(x**3)/3 + C |
| 1 / (x**6 + 1) | (1/3)*atan(x) + (1/(4*sqrt(3)))*ln((x**2 + sqrt(3)*x + 1)/(x**2 - sqrt(3)*x + 1)) + (1/6)*(atan(2*x + sqrt(3)) + atan(2*x - sqrt(3))) + C |
| 1 / (x**3 + x) | ln(x) - ln(x**2 + 1)/2 + C |
| 1 / (x**5 + x) | ln(x)/1 - ln(x**4 + 1)/4 + C |
| 1 / (x**2*(x**2 + 1)**2) | -1/x - 3*atan(x)/2 - x/(2*(x**2 + 1)) + C |
| (x**2 + 2) / (x**2 + 1)**2 | (3/2)*atan(x) + x/(2*(x**2 + 1)) + C |

Radicals - sqrt(a**2 +- x**2), sqrt(x**2 - a**2), Euler Substitutions, Chebyshev Binomial Differentials (extension):

| expression | result |
|---|---|
| **Basic radical forms (three sign cases; valid on 0 < x < a for a**2 - x**2, x > a for x**2 - a**2)** | |
| sqrt(a**2 - x**2) (\|x\| < a) | (x/2)*sqrt(a**2 - x**2) + (a**2/2)*asin(x/a) + C |
| sqrt(a**2 + x**2) | (x/2)*sqrt(a**2 + x**2) + (a**2/2)*asinh(x/a) + C |
| sqrt(x**2 - a**2) (x > a) | (x/2)*sqrt(x**2 - a**2) - (a**2/2)*ln(x + sqrt(x**2 - a**2)) + C |
| 1 / sqrt(a**2 - x**2) (\|x\| < a) | asin(x/a) + C |
| 1 / sqrt(a**2 + x**2) (equals ln(x + sqrt(x**2 + a**2)) - ln(a)) | asinh(x/a) + C |
| 1 / sqrt(x**2 - a**2) (x > a) | ln(x + sqrt(x**2 - a**2)) + C |
| x / sqrt(a**2 - x**2) (\|x\| < a) | -sqrt(a**2 - x**2) + C |
| x / sqrt(a**2 + x**2) | sqrt(a**2 + x**2) + C |
| x / sqrt(x**2 - a**2) (x > a) | sqrt(x**2 - a**2) + C |
| x**2 / sqrt(a**2 - x**2) (\|x\| < a) | -(x/2)*sqrt(a**2 - x**2) + (a**2/2)*asin(x/a) + C |
| x**2 / sqrt(a**2 + x**2) | (x/2)*sqrt(a**2 + x**2) - (a**2/2)*asinh(x/a) + C |
| x**2 / sqrt(x**2 - a**2) (x > a) | (x/2)*sqrt(x**2 - a**2) + (a**2/2)*ln(x + sqrt(x**2 - a**2)) + C |
| x**3 / sqrt(a**2 + x**2) | (x**2 - 2*a**2)*sqrt(a**2 + x**2)/3 + C |
| x**3 / sqrt(a**2 - x**2) (\|x\| < a) | -(x**2 + 2*a**2)*sqrt(a**2 - x**2)/3 + C |
| x * sqrt(a**2 - x**2) (\|x\| < a) | -(a**2 - x**2)**(3/2)/3 + C |
| x * sqrt(a**2 + x**2) | (a**2 + x**2)**(3/2)/3 + C |
| x**2 * sqrt(a**2 - x**2) (\|x\| < a) | (x/8)*(2*x**2 - a**2)*sqrt(a**2 - x**2) + (a**4/8)*asin(x/a) + C |
| x**2 * sqrt(a**2 + x**2) | (x/8)*(2*x**2 + a**2)*sqrt(a**2 + x**2) - (a**4/8)*asinh(x/a) + C |
| x**2 * sqrt(x**2 - a**2) (x > a) | (x/8)*(2*x**2 - a**2)*sqrt(x**2 - a**2) - (a**4/8)*ln(x + sqrt(x**2 - a**2)) + C |
| **Three-halves powers** | |
| (a**2 - x**2)**(3/2) (\|x\| < a) | (x/8)*(5*a**2 - 2*x**2)*sqrt(a**2 - x**2) + (3*a**4/8)*asin(x/a) + C |
| (a**2 + x**2)**(3/2) | (x/8)*(2*x**2 + 5*a**2)*sqrt(a**2 + x**2) + (3*a**4/8)*asinh(x/a) + C |
| (x**2 - a**2)**(3/2) (x > a) | (x/8)*(2*x**2 - 5*a**2)*sqrt(x**2 - a**2) + (3*a**4/8)*ln(x + sqrt(x**2 - a**2)) + C |
| 1 / (a**2 - x**2)**(3/2) (\|x\| < a) | x / (a**2*sqrt(a**2 - x**2)) + C |
| 1 / (a**2 + x**2)**(3/2) | x / (a**2*sqrt(a**2 + x**2)) + C |
| 1 / (x**2 - a**2)**(3/2) (x > a) | -x / (a**2*sqrt(x**2 - a**2)) + C |
| x / (a**2 - x**2)**(3/2) (\|x\| < a) | 1 / sqrt(a**2 - x**2) + C |
| x / (a**2 + x**2)**(3/2) | -1 / sqrt(a**2 + x**2) + C |
| x**2 / (a**2 + x**2)**(3/2) | -x/sqrt(a**2 + x**2) + asinh(x/a) + C |
| x**2 / (a**2 - x**2)**(3/2) (\|x\| < a) | x/sqrt(a**2 - x**2) - asin(x/a) + C |
| 1 / (a**2 + x**2)**(5/2) | x/(3*a**2*(a**2 + x**2)**(3/2)) + 2*x/(3*a**4*sqrt(a**2 + x**2)) + C |
| **Radical over x and x**2** | |
| sqrt(a**2 - x**2) / x (0 < x < a) | sqrt(a**2 - x**2) - a*ln((a + sqrt(a**2 - x**2))/x) + C |
| sqrt(a**2 + x**2) / x (x > 0) | sqrt(a**2 + x**2) - a*ln((a + sqrt(a**2 + x**2))/x) + C |
| sqrt(x**2 - a**2) / x (x > a) | sqrt(x**2 - a**2) - a*acos(a/x) + C |
| sqrt(a**2 - x**2) / x**2 (0 < x < a) | -sqrt(a**2 - x**2)/x - asin(x/a) + C |
| sqrt(a**2 + x**2) / x**2 (x > 0) | -sqrt(a**2 + x**2)/x + asinh(x/a) + C |
| sqrt(x**2 - a**2) / x**2 (x > a) | -sqrt(x**2 - a**2)/x + ln(x + sqrt(x**2 - a**2)) + C |
| sqrt(a**2 - x**2) / x**3 (0 < x < a) | -sqrt(a**2 - x**2)/(2*x**2) + (1/(2*a))*ln((a + sqrt(a**2 - x**2))/x) + C |
| sqrt(a**2 + x**2) / x**3 (x > 0) | -sqrt(a**2 + x**2)/(2*x**2) - (1/(2*a))*ln((a + sqrt(a**2 + x**2))/x) + C |
| 1 / (x*sqrt(a**2 - x**2)) (0 < x < a) | -(1/a)*ln((a + sqrt(a**2 - x**2))/x) + C |
| 1 / (x*sqrt(a**2 + x**2)) (x > 0) | -(1/a)*ln((a + sqrt(a**2 + x**2))/x) + C |
| 1 / (x*sqrt(x**2 - a**2)) (x > a) | (1/a)*acos(a/x) + C |
| 1 / (x**2*sqrt(a**2 - x**2)) (0 < x < a) | -sqrt(a**2 - x**2)/(a**2*x) + C |
| 1 / (x**2*sqrt(a**2 + x**2)) (x > 0) | -sqrt(a**2 + x**2)/(a**2*x) + C |
| 1 / (x**2*sqrt(x**2 - a**2)) (x > a) | sqrt(x**2 - a**2)/(a**2*x) + C |
| 1 / (x**3*sqrt(x**2 - a**2)) (x > a) | sqrt(x**2 - a**2)/(2*a**2*x**2) + acos(a/x)/(2*a**3) + C |
| 1 / (x**4*sqrt(a**2 + x**2)) (x > 0) | (2*x**2 - a**2)*sqrt(a**2 + x**2)/(3*a**4*x**3) + C |
| **Radical times rational factor** | |
| sqrt(a**2 - x**2) / (a**2 + x**2) (\|x\| < a) | -asin(x/a) + sqrt(2)*atan(sqrt(2)*x/sqrt(a**2 - x**2)) + C |
| 1 / ((x**2 + a**2)*sqrt(x**2 + b**2)) (b > a > 0) | atan(x*sqrt(b**2 - a**2)/(a*sqrt(x**2 + b**2)))/(a*sqrt(b**2 - a**2)) + C |
| 1 / ((x**2 + a**2)*sqrt(x**2 - a**2)) (x > a) | -(1/(2*sqrt(2)*a**2))*ln((sqrt(2)*x/sqrt(x**2 - a**2) - 1)/(sqrt(2)*x/sqrt(x**2 - a**2) + 1)) + C |
| sqrt(x + a) (x > -a) | (2/3)*(x + a)**(3/2) + C |
| x * sqrt(x + a) (x > -a) | (2/15)*(3*x - 2*a)*(x + a)**(3/2) + C |
| x / sqrt(x + a) (x > -a) | (2/3)*(x - 2*a)*sqrt(x + a) + C |
| sqrt(x) / (x + a) (x >= 0) | 2*sqrt(x) - 2*sqrt(a)*atan(sqrt(x/a)) + C |
| 1 / (sqrt(x) * (x + a)) (x > 0) | (2/sqrt(a))*atan(sqrt(x/a)) + C |
| 1 / (sqrt(x + a) + sqrt(x + b)) (a != b) | (2/(3*(a - b)))*((x + a)**(3/2) - (x + b)**(3/2)) + C |
| 1 / (x*sqrt(1 + x)) (x > 0) | ln((sqrt(1 + x) - 1)/(sqrt(1 + x) + 1)) + C |
| 1 / (x*sqrt(x - 1)) (x > 1) | 2*atan(sqrt(x - 1)) + C |
| 1 / (1 + sqrt(x)) (x > 0) | 2*sqrt(x) - 2*ln(1 + sqrt(x)) + C |
| 1 / (x + sqrt(x)) (x > 0) | 2*ln(1 + sqrt(x)) + C |
| 1 / (1 + cbrt(x)) (x > 0) | 3*(cbrt(x)**2/2 - cbrt(x) + ln(1 + cbrt(x))) + C |
| sqrt(1 + sqrt(x)) (x > 0) | (4/5)*(1 + sqrt(x))**(5/2) - (4/3)*(1 + sqrt(x))**(3/2) + C |
| 1 / (sqrt(x) + cbrt(x)) (x > 0) | 2*sqrt(x) - 3*cbrt(x) + 6*x**(1/6) - 6*ln(1 + x**(1/6)) + C |
| sqrt((a + x)/(a - x)) (\|x\| < a) | a*asin(x/a) - sqrt(a**2 - x**2) + C |
| sqrt((a - x)/(a + x)) (\|x\| < a) | a*asin(x/a) + sqrt(a**2 - x**2) + C |
| sqrt((x - a)/(x + a)) (x > a) | sqrt(x**2 - a**2) - a*ln(x + sqrt(x**2 - a**2)) + C |
| 1 / sqrt(x*(x + a)) (x > 0) | 2*ln(sqrt(x) + sqrt(x + a)) + C |
| 1 / sqrt(x*(a - x)) (0 < x < a) | 2*asin(sqrt(x/a)) + C |
| sqrt(x*(a - x)) (0 < x < a) | ((x - a/2)/2)*sqrt(x*(a - x)) + (a**2/8)*asin((2*x - a)/a) + C |
| sqrt(x/(a - x)) (0 < x < a) | a*asin(sqrt(x/a)) - sqrt(x*(a - x)) + C |
| sqrt(x/(a + x)) | sqrt(x*(a + x)) - a*ln(sqrt(x) + sqrt(x + a)) + C |
| x * sqrt((a - x)/(a + x)) (\|x\| < a) | (x/2 - a)*sqrt(a**2 - x**2) - (a**2/2)*asin(x/a) + C |

General Quadratic Radicals R = a*x**2 + b*x + c (all sign cases) and Euler/Chebyshev Rules:

| expression | result |
|---|---|
| **Standard integrals of 1/sqrt(R) and sqrt(R)** | |
| 1 / sqrt(a*x**2 + b*x + c) (a > 0, R > 0) | (1/sqrt(a))*ln(2*sqrt(a*(a*x**2 + b*x + c)) + 2*a*x + b) + C |
| 1 / sqrt(a*x**2 + b*x + c) (a < 0, b**2 > 4*a*c, R > 0) | -(1/sqrt(-a))*asin((2*a*x + b)/sqrt(b**2 - 4*a*c)) + C |
| 1 / sqrt(a*x**2 + b*x + c) (a > 0, 4*a*c > b**2) | (1/sqrt(a))*asinh((2*a*x + b)/sqrt(4*a*c - b**2)) + C |
| 1 / sqrt(a*x**2 + b*x + c) (a > 0, b**2 > 4*a*c, 2*a*x + b > sqrt(b**2 - 4*a*c)) | (1/sqrt(a))*acosh((2*a*x + b)/sqrt(b**2 - 4*a*c)) + C |
| sqrt(a*x**2 + b*x + c) (a > 0, 4*a*c > b**2) | ((2*a*x + b)/(4*a))*sqrt(a*x**2 + b*x + c) + ((4*a*c - b**2)/(8*a**(3/2)))*asinh((2*a*x + b)/sqrt(4*a*c - b**2)) + C |
| sqrt(a*x**2 + b*x + c) (a < 0, b**2 > 4*a*c, R > 0) | ((2*a*x + b)/(4*a))*sqrt(a*x**2 + b*x + c) + ((4*a*c - b**2)/(8*(-a)**(3/2)))*asin((2*a*x + b)/sqrt(b**2 - 4*a*c)) + C |
| x / sqrt(a*x**2 + b*x + c) (a > 0, 4*a*c > b**2) | sqrt(a*x**2 + b*x + c)/a - (b/(2*a))*asinh((2*a*x + b)/sqrt(4*a*c - b**2))/sqrt(a) + C |
| x / sqrt(a*x**2 + b*x + c) (a < 0, R > 0) | sqrt(a*x**2 + b*x + c)/a + (b/(2*a*sqrt(-a)))*asin((2*a*x + b)/sqrt(b**2 - 4*a*c)) + C |
| x**2 / sqrt(x**2 + b*x + c) (4*c > b**2) | ((2*x - 3*b)/4)*sqrt(x**2 + b*x + c) + ((3*b**2 - 4*c)/8)*asinh((2*x + b)/sqrt(4*c - b**2)) + C |
| 1 / (a*x**2 + b*x + c)**(3/2) (4*a*c != b**2, R > 0) | 2*(2*a*x + b)/((4*a*c - b**2)*sqrt(a*x**2 + b*x + c)) + C |
| (a*x**2 + b*x + c)**(3/2) (a > 0, 4*a*c > b**2) | ((2*a*x + b)*(8*a*(a*x**2 + b*x + c) + 3*(4*a*c - b**2))/(64*a**2))*sqrt(a*x**2 + b*x + c) + (3*(4*a*c - b**2)**2/(128*a**(5/2)))*asinh((2*a*x + b)/sqrt(4*a*c - b**2)) + C |
| 1 / (x*sqrt(a*x**2 + b*x + c)) (c > 0, x > 0) | -(1/sqrt(c))*ln((2*c + b*x + 2*sqrt(c)*sqrt(a*x**2 + b*x + c))/x) + C |
| 1 / (x*sqrt(a*x**2 + b*x + c)) (c < 0, b**2 > 4*a*c, x > 0) | (1/sqrt(-c))*asin((b*x + 2*c)/(abs(x)*sqrt(b**2 - 4*a*c))) + C |
| 1 / ((x + p)*sqrt(x**2 + a**2)) (x + p > 0) | -(1/sqrt(p**2 + a**2))*ln((a**2 - p*x + sqrt(p**2 + a**2)*sqrt(x**2 + a**2))/(x + p)) + C |
| (a*x + b)/sqrt(x**2 + c) (c > 0) | a*sqrt(x**2 + c) + b*asinh(x/sqrt(c)) + C |
| **Euler substitutions for integral R(x, sqrt(a*x**2 + b*x + c)) dx (R rational)** | |
| Euler substitution 1 (a > 0) : sqrt(a*x**2 + b*x + c) = t - sqrt(a)*x | x = (t**2 - c)/(b + 2*sqrt(a)*t), dx = 2*(sqrt(a)*t**2 + b*t + sqrt(a)*c)/(b + 2*sqrt(a)*t)**2 dt, integrand becomes rational in t |
| Euler substitution 2 (c > 0) : sqrt(a*x**2 + b*x + c) = x*t + sqrt(c) | x = (2*sqrt(c)*t - b)/(a - t**2), integrand becomes rational in t |
| Euler substitution 3 (real roots x1, x2 of a*x**2 + b*x + c) : sqrt(a*(x - x1)*(x - x2)) = t*(x - x1) | x = (a*x2 - x1*t**2)/(a - t**2), integrand becomes rational in t |
| Trigonometric substitution for sqrt(a**2 - x**2) | x = a*sin(t), sqrt = a*cos(t), dx = a*cos(t) dt (\|t\| <= pi/2) |
| Trigonometric substitution for sqrt(a**2 + x**2) | x = a*tan(t) or x = a*sinh(t), sqrt = a*sec(t) or a*cosh(t) |
| Trigonometric substitution for sqrt(x**2 - a**2) | x = a*sec(t) or x = a*cosh(t), sqrt = a*tan(t) or a*sinh(t) (x > a) |
| Completion of the square | a*x**2 + b*x + c = a*((x + b/(2*a))**2 + (4*a*c - b**2)/(4*a**2)), reduces any quadratic radical to one of the three basic forms |
| Rationalization of linear fractional radical | integral R(x, ((a*x + b)/(c*x + d))**(1/n)) dx: t**n = (a*x + b)/(c*x + d) gives a rational integrand |
| Rationalization of fractional powers | integral R(x, x**(p1/q1), ..., x**(pk/qk)) dx: x = t**N with N = lcm(q1..qk) gives a rational integrand |
| **Chebyshev binomial differentials integral x**m * (a + b*x**n)**p dx (m, n, p rational)** | |
| Chebyshev theorem (1853) | integral x**m*(a + b*x**n)**p dx is elementary if and only if at least one of p, (m+1)/n, (m+1)/n + p is an integer (a, b != 0, n != 0) |
| Case p integer | substitution x = t**N, N = denominator of m and n (after expanding if p >= 0): rational integrand |
| Case (m+1)/n integer | substitution a + b*x**n = t**s, s = denominator of p: rational integrand |
| Case (m+1)/n + p integer | substitution a*x**(-n) + b = t**s, s = denominator of p: rational integrand |
| Beta-function form of binomial differential | integral x**m*(1 - x**n)**p dx over [0,1] = (1/n)*Beta((m+1)/n, p+1) (m > -1, n > 0, p > -1) |
| x**3 * sqrt(1 + x**2) (m = 3, n = 2, p = 1/2: (m+1)/n = 2 integer) | (3*x**2 - 2)*(1 + x**2)**(3/2)/15 + C |
| x**5 / sqrt(1 + x**3) ((m+1)/n = 2 integer) | (2/9)*(1 + x**3)**(3/2) - (2/3)*sqrt(1 + x**3) + C |
| 1 / (x*sqrt(1 + x**3)) (m = -1, n = 3, p = -1/2: (m+1)/n = 0) | (1/3)*ln((sqrt(1 + x**3) - 1)/(sqrt(1 + x**3) + 1)) + C |
| 1 / (x**2*(1 + x**2)**(3/2)) ((m+1)/n + p = -1/2 - 3/2 = -2 integer) | -(1 + 2*x**2)/(x*sqrt(1 + x**2)) + C |
| 1 / (x**4*sqrt(1 + x**2)) ((m+1)/n + p = -3/2 - 1/2 = -2 integer) | (2*x**2 - 1)*sqrt(1 + x**2)/(3*x**3) + C |
| 1 / sqrt(1 + x**(1/2)) (m = 0, n = 1/2, p = -1/2: (m+1)/n = 2 integer) | (4/3)*(sqrt(x) - 2)*sqrt(1 + sqrt(x)) + C |
| x**(1/3) / (1 + x**(2/3)) (x > 0) | (3/2)*(x**(2/3) - ln(1 + x**(2/3))) + C |
| x**(-2/3) / (1 + x**(2/3))**(1/2) (x > 0) | 3*asinh(x**(1/3)) + C |

Trigonometric and Hyperbolic Antiderivatives (extension):

| expression | result |
|---|---|
| **Powers of sin and cos** | |
| sin(x)**3 | -cos(x) + cos(x)**3/3 + C |
| cos(x)**3 | sin(x) - sin(x)**3/3 + C |
| sin(x)**4 | 3*x/8 - sin(2*x)/4 + sin(4*x)/32 + C |
| cos(x)**4 | 3*x/8 + sin(2*x)/4 + sin(4*x)/32 + C |
| sin(x)**5 | -cos(x) + 2*cos(x)**3/3 - cos(x)**5/5 + C |
| cos(x)**5 | sin(x) - 2*sin(x)**3/3 + sin(x)**5/5 + C |
| sin(x)**6 | 5*x/16 - 15*sin(2*x)/64 + 3*sin(4*x)/64 - sin(6*x)/192 + C |
| cos(x)**6 | 5*x/16 + 15*sin(2*x)/64 + 3*sin(4*x)/64 + sin(6*x)/192 + C |
| sin(x)**7 | -cos(x) + cos(x)**3 - 3*cos(x)**5/5 + cos(x)**7/7 + C |
| sin(x)**2 * cos(x)**2 | x/8 - sin(4*x)/32 + C |
| sin(x)**3 * cos(x)**2 | -cos(x)**3/3 + cos(x)**5/5 + C |
| sin(x)**2 * cos(x)**3 | sin(x)**3/3 - sin(x)**5/5 + C |
| sin(x)**3 * cos(x)**3 | sin(x)**4/4 - sin(x)**6/6 + C |
| sin(x)**4 * cos(x)**2 | x/16 - sin(2*x)/64 - sin(4*x)/64 + sin(6*x)/192 + C |
| sin(x)**2 * cos(x)**4 | x/16 + sin(2*x)/64 - sin(4*x)/64 - sin(6*x)/192 + C |
| sin(x) * cos(x) | sin(x)**2/2 + C |
| sin(x)**5 * cos(x) (general: sin(x)**n * cos(x) -> sin(x)**(n+1)/(n+1), n != -1) | sin(x)**6/6 + C |
| cos(x)**4 * sin(x) (general: cos(x)**n * sin(x) -> -cos(x)**(n+1)/(n+1), n != -1) | -cos(x)**5/5 + C |
| **Tangent, cotangent, secant, cosecant powers** | |
| tan(x) (\|x\| < pi/2) | -ln(cos(x)) + C |
| tan(x)**3 | tan(x)**2/2 + ln(cos(x)) + C |
| tan(x)**4 | tan(x)**3/3 - tan(x) + x + C |
| tan(x)**5 | tan(x)**4/4 - tan(x)**2/2 - ln(cos(x)) + C |
| cot(x) (0 < x < pi) | ln(sin(x)) + C |
| cot(x)**3 | -cot(x)**2/2 - ln(sin(x)) + C |
| sec(x) (\|x\| < pi/2) | ln(sec(x) + tan(x)) + C |
| sec(x)**4 | tan(x) + tan(x)**3/3 + C |
| sec(x)**5 | sec(x)**3*tan(x)/4 + (3/8)*sec(x)*tan(x) + (3/8)*ln(sec(x) + tan(x)) + C |
| sec(x)**2 * tan(x) | sec(x)**2/2 + C |
| sec(x)**3 * tan(x) | sec(x)**3/3 + C |
| sec(x) * tan(x)**2 | (sec(x)*tan(x) - ln(sec(x) + tan(x)))/2 + C |
| sec(x)**2 * tan(x)**2 | tan(x)**3/3 + C |
| csc(x) (0 < x < pi) | ln(tan(x/2)) + C |
| csc(x)**2 * cot(x) | -csc(x)**2/2 + C |
| csc(x)**4 | -cot(x) - cot(x)**3/3 + C |
| 1 / (sin(x)**2 * cos(x)**2) | tan(x) - cot(x) + C |
| 1 / (sin(x) * cos(x)**2) | sec(x) + ln(tan(x/2)) + C |
| 1 / (sin(x)**2 * cos(x)) | -csc(x) + ln(sec(x) + tan(x)) + C |
| cos(x)**2 / sin(x) | ln(tan(x/2)) + cos(x) + C |
| sin(x)**2 / cos(x) | ln(sec(x) + tan(x)) - sin(x) + C |
| sin(x)**3 / cos(x) | -sin(x)**2/2 - ln(cos(x)) + C |
| cos(x)**3 / sin(x) | cos(x)**2/2 + ln(sin(x)) + C |
| **Product-to-sum integrals with distinct frequencies (a != +-b)** | |
| sin(a*x) * sin(b*x) | sin((a - b)*x)/(2*(a - b)) - sin((a + b)*x)/(2*(a + b)) + C |
| cos(a*x) * cos(b*x) | sin((a - b)*x)/(2*(a - b)) + sin((a + b)*x)/(2*(a + b)) + C |
| sin(a*x) * cos(b*x) | -cos((a + b)*x)/(2*(a + b)) - cos((a - b)*x)/(2*(a - b)) + C |
| sin(a*x)**2 | x/2 - sin(2*a*x)/(4*a) + C |
| cos(a*x)**2 | x/2 + sin(2*a*x)/(4*a) + C |
| sin(a*x) * cos(a*x) | -cos(2*a*x)/(4*a) + C |
| sin(x) * sin(2*x) * sin(3*x) | -cos(2*x)/8 - cos(4*x)/16 + cos(6*x)/24 + C |
| cos(x) * cos(2*x) * cos(3*x) | x/4 + sin(2*x)/8 + sin(4*x)/16 + sin(6*x)/24 + C |
| **Linear fractions of sin and cos** | |
| 1 / (1 + cos(x)) | tan(x/2) + C |
| 1 / (1 - cos(x)) | -cot(x/2) + C |
| 1 / (1 + sin(x)) | tan(x/2 - pi/4) + C |
| 1 / (1 - sin(x)) | tan(x/2 + pi/4) + C |
| 1 / (sin(x) + cos(x)) | ln(tan(x/2 + pi/8))/sqrt(2) + C |
| 1 / (a + b*cos(x)) (a > \|b\|, \|x\| < pi) | (2/sqrt(a**2 - b**2))*atan(sqrt((a - b)/(a + b))*tan(x/2)) + C |
| 1 / (a + b*cos(x)) (b > a > 0) | (1/sqrt(b**2 - a**2))*ln((sqrt(b + a) + sqrt(b - a)*tan(x/2))/(sqrt(b + a) - sqrt(b - a)*tan(x/2))) + C |
| 1 / (a + b*sin(x)) (a > \|b\|, \|x\| < pi) | (2/sqrt(a**2 - b**2))*atan((a*tan(x/2) + b)/sqrt(a**2 - b**2)) + C |
| sin(x) / (a + b*cos(x)) (a + b*cos(x) > 0) | -ln(a + b*cos(x))/b + C |
| cos(x) / (a + b*sin(x)) (a + b*sin(x) > 0) | ln(a + b*sin(x))/b + C |
| 1 / (a**2*sin(x)**2 + b**2*cos(x)**2) (\|x\| < pi/2) | atan(a*tan(x)/b)/(a*b) + C |
| 1 / (a**2*cos(x)**2 - b**2*sin(x)**2) (a > b*tan(x)) | ln((a + b*tan(x))/(a - b*tan(x)))/(2*a*b) + C |
| 1 / (1 + sin(x)**2) (\|x\| < pi/2) | atan(sqrt(2)*tan(x))/sqrt(2) + C |
| 1 / (1 + cos(x)**2) (\|x\| < pi/2) | atan(tan(x)/sqrt(2))/sqrt(2) + C |
| 1 / (1 + 3*sin(x)**2) (\|x\| < pi/2) | atan(2*tan(x))/2 + C |
| (a*sin(x) + b*cos(x)) / (c*sin(x) + d*cos(x)) (c*sin(x) + d*cos(x) > 0) | ((a*c + b*d)*x + (b*c - a*d)*ln(c*sin(x) + d*cos(x)))/(c**2 + d**2) + C |
| 1 / (a + b*tan(x)) (a*cos(x) + b*sin(x) > 0) | (a*x + b*ln(a*cos(x) + b*sin(x)))/(a**2 + b**2) + C |
| sin(x) / (1 + sin(x)) | x - tan(x/2 - pi/4) + C |
| cos(x) / (1 + cos(x)) | x - tan(x/2) + C |
| 1 / (1 + tan(x)) | (x + ln(cos(x) + sin(x)))/2 + C |
| 1 / sqrt(1 + sin(x)) (\|x\| < pi/2) | sqrt(2)*ln(tan(x/4 + pi/8)) + C |
| 1 / sqrt(1 + cos(x)) (\|x\| < pi) | sqrt(2)*ln(tan(x/4 + pi/4)) + C |
| sqrt(1 - cos(x)) (0 < x < 2*pi) | -2*sqrt(2)*cos(x/2) + C |
| sqrt(1 + cos(x)) (\|x\| < pi) | 2*sqrt(2)*sin(x/2) + C |
| sqrt(1 + sin(x)) (\|x\| < pi/2) | -2*sqrt(1 - sin(x)) + C |
| sqrt(1 - sin(x)) (\|x\| < pi/2) | 2*sqrt(1 + sin(x)) + C |
| **Hyperbolic powers and products** | |
| sinh(x)**3 | cosh(x)**3/3 - cosh(x) + C |
| cosh(x)**3 | sinh(x) + sinh(x)**3/3 + C |
| sinh(x)**4 | sinh(4*x)/32 - sinh(2*x)/4 + 3*x/8 + C |
| cosh(x)**4 | sinh(4*x)/32 + sinh(2*x)/4 + 3*x/8 + C |
| sinh(x)*cosh(x) | sinh(x)**2/2 + C |
| sinh(x)**2 * cosh(x)**2 | sinh(4*x)/32 - x/8 + C |
| tanh(x)**3 | ln(cosh(x)) - tanh(x)**2/2 + C |
| coth(x) (x > 0) | ln(sinh(x)) + C |
| coth(x)**2 (x > 0) | x - coth(x) + C |
| 1 / cosh(x) (equals 2*atan(tanh(x/2)) = gd(x), the Gudermannian) | atan(sinh(x)) + C |
| 1 / cosh(x)**2 | tanh(x) + C |
| 1 / cosh(x)**3 | (sinh(x)/cosh(x)**2 + atan(sinh(x)))/2 + C |
| 1 / sinh(x) (x > 0) | ln(tanh(x/2)) + C |
| 1 / sinh(x)**2 (x > 0) | -coth(x) + C |
| sinh(x) / cosh(x)**2 | -1/cosh(x) + C |
| cosh(x) / sinh(x)**2 (x > 0) | -1/sinh(x) + C |
| 1 / (sinh(x)*cosh(x)) (x > 0) | ln(tanh(x)) + C |
| 1 / (1 + cosh(x)) | tanh(x/2) + C |
| 1 / (cosh(x) - 1) (x > 0) | -coth(x/2) + C |
| 1 / (1 + sinh(x)) (x > 0.3) | ln((exp(x) + 1 - sqrt(2))/(exp(x) + 1 + sqrt(2)))/sqrt(2) + C |
| sinh(x)**2 / cosh(x) | sinh(x) - atan(sinh(x)) + C |
| 1 / (a + b*cosh(x)) (a > b >= 0) | (2/sqrt(a**2 - b**2))*atanh(sqrt((a - b)/(a + b))*tanh(x/2)) + C |
| 1 / (a + b*cosh(x)) (b > a > -b) | (2/sqrt(b**2 - a**2))*atan(sqrt((b - a)/(b + a))*tanh(x/2)) + C |
| 1 / (a + b*sinh(x)) (a != 0) | (1/sqrt(a**2 + b**2))*ln(\|(a*tanh(x/2) - b + sqrt(a**2 + b**2))/(a*tanh(x/2) - b - sqrt(a**2 + b**2))\|) + C |
| 1 / (cosh(x) + sinh(x)) | -exp(-x) + C |
| cosh(x) / (a + b*sinh(x)) (a + b*sinh(x) > 0) | ln(a + b*sinh(x))/b + C |
| sinh(x) / (a + b*cosh(x)) (a + b*cosh(x) > 0) | ln(a + b*cosh(x))/b + C |
| sinh(a*x) * sinh(b*x) (a != +-b) | sinh((a + b)*x)/(2*(a + b)) - sinh((a - b)*x)/(2*(a - b)) + C |
| cosh(a*x) * cosh(b*x) (a != +-b) | sinh((a + b)*x)/(2*(a + b)) + sinh((a - b)*x)/(2*(a - b)) + C |
| sinh(a*x) * cosh(b*x) (a != +-b) | cosh((a + b)*x)/(2*(a + b)) + cosh((a - b)*x)/(2*(a - b)) + C |
| sinh(x) * sin(x) | (cosh(x)*sin(x) - sinh(x)*cos(x))/2 + C |
| cosh(x) * cos(x) | (sinh(x)*cos(x) + cosh(x)*sin(x))/2 + C |
| sinh(x) * cos(x) | (cosh(x)*cos(x) + sinh(x)*sin(x))/2 + C |
| cosh(x) * sin(x) | (sinh(x)*sin(x) - cosh(x)*cos(x))/2 + C |
| **Hyperbolic and trigonometric functions times x**n** | |
| x * sinh(x) | x*cosh(x) - sinh(x) + C |
| x * cosh(x) | x*sinh(x) - cosh(x) + C |
| x**2 * sinh(x) | x**2*cosh(x) - 2*x*sinh(x) + 2*cosh(x) + C |
| x**2 * cosh(x) | x**2*sinh(x) - 2*x*cosh(x) + 2*sinh(x) + C |
| x**3 * sinh(x) | x**3*cosh(x) - 3*x**2*sinh(x) + 6*x*cosh(x) - 6*sinh(x) + C |
| x * sinh(a*x) | x*cosh(a*x)/a - sinh(a*x)/a**2 + C |
| x * tanh(x)**2 | x**2/2 - x*tanh(x) + ln(cosh(x)) + C |
| x / cosh(x)**2 | x*tanh(x) - ln(cosh(x)) + C |
| x / sinh(x)**2 (x > 0) | -x*coth(x) + ln(sinh(x)) + C |
| x**2 * sin(x) | 2*x*sin(x) + (2 - x**2)*cos(x) + C |
| x**2 * cos(x) | 2*x*cos(x) + (x**2 - 2)*sin(x) + C |
| x**3 * sin(x) | -x**3*cos(x) + 3*x**2*sin(x) + 6*x*cos(x) - 6*sin(x) + C |
| x**3 * cos(x) | x**3*sin(x) + 3*x**2*cos(x) - 6*x*sin(x) - 6*cos(x) + C |
| x**4 * sin(x) | -x**4*cos(x) + 4*x**3*sin(x) + 12*x**2*cos(x) - 24*x*sin(x) - 24*cos(x) + C |
| x * sin(a*x) | sin(a*x)/a**2 - x*cos(a*x)/a + C |
| x * cos(a*x) | cos(a*x)/a**2 + x*sin(a*x)/a + C |
| x**2 * sin(a*x) | (2*x/a**2)*sin(a*x) + (2/a**3 - x**2/a)*cos(a*x) + C |
| x**2 * cos(a*x) | (2*x/a**2)*cos(a*x) + (x**2/a - 2/a**3)*sin(a*x) + C |
| x * sin(x)**2 | x**2/4 - x*sin(2*x)/4 - cos(2*x)/8 + C |
| x * cos(x)**2 | x**2/4 + x*sin(2*x)/4 + cos(2*x)/8 + C |
| x * sin(x) * cos(x) | sin(2*x)/8 - x*cos(2*x)/4 + C |
| x / sin(x)**2 (0 < x < pi) | -x*cot(x) + ln(sin(x)) + C |
| x / cos(x)**2 (\|x\| < pi/2) | x*tan(x) + ln(cos(x)) + C |
| x * sec(x) * tan(x) (\|x\| < pi/2) | x*sec(x) - ln(sec(x) + tan(x)) + C |
| x / (1 + cos(x)) (\|x\| < pi) | x*tan(x/2) + 2*ln(cos(x/2)) + C |
| x / (1 - cos(x)) (0 < x < 2*pi) | -x*cot(x/2) + 2*ln(sin(x/2)) + C |
| x * cos(x) / sin(x)**2 (0 < x < pi) | -x/sin(x) + ln(tan(x/2)) + C |
| x * sin(x) / cos(x)**2 (\|x\| < pi/2) | x/cos(x) - ln(sec(x) + tan(x)) + C |
| sin(x) / x**2 (x > 0) | -sin(x)/x + Ci(x) + C |

Exponential-Trigonometric, Inverse-Function and Logarithmic Antiderivatives (extension):

| expression | result |
|---|---|
| **Exponential times trigonometric/hyperbolic** | |
| e**(a*x) * sin(x)**2 | e**(a*x)/(2*a) - e**(a*x)*(a*cos(2*x) + 2*sin(2*x))/(2*(a**2 + 4)) + C |
| e**(a*x) * cos(x)**2 | e**(a*x)/(2*a) + e**(a*x)*(a*cos(2*x) + 2*sin(2*x))/(2*(a**2 + 4)) + C |
| e**(a*x) * sin(x) * cos(x) | e**(a*x)*(a*sin(2*x) - 2*cos(2*x))/(2*(a**2 + 4)) + C |
| e**(a*x) * sin(x)**3 | e**(a*x)*(3*(a*sin(x) - cos(x))/(a**2 + 1) - (a*sin(3*x) - 3*cos(3*x))/(a**2 + 9))/4 + C |
| e**x * (cos(x) - sin(x)) | e**x*cos(x) + C |
| e**x * (sin(x) + cos(x)) | e**x*sin(x) + C |
| e**(-x) * sin(x) | -e**(-x)*(sin(x) + cos(x))/2 + C |
| e**(-x) * cos(x) | e**(-x)*(sin(x) - cos(x))/2 + C |
| x * e**(a*x) * sin(b*x) | e**(a*x)*(x*(a*sin(b*x) - b*cos(b*x))/(a**2 + b**2) - ((a**2 - b**2)*sin(b*x) - 2*a*b*cos(b*x))/(a**2 + b**2)**2) + C |
| e**x * tan(x) + e**x * sec(x)**2 | e**x*tan(x) + C |
| e**(a*x) * sinh(b*x) (a != +-b) | e**(a*x)*(a*sinh(b*x) - b*cosh(b*x))/(a**2 - b**2) + C |
| e**(a*x) * cosh(b*x) (a != +-b) | e**(a*x)*(a*cosh(b*x) - b*sinh(b*x))/(a**2 - b**2) + C |
| e**x / (1 + e**x) | ln(1 + e**x) + C |
| 1 / (1 - e**x) | x - ln(\|1 - e**x\|) + C |
| 1 / (e**x + e**(-x)) | atan(e**x) + C |
| 1 / (e**x - e**(-x)) | ln(\|(e**x - 1)/(e**x + 1)\|)/2 + C |
| e**x / (e**(2*x) + a**2) | atan(e**x/a)/a + C |
| 1 / (a + b*e**(c*x)) (a != 0, a + b*e**(c*x) > 0) | (x - ln(a + b*e**(c*x))/c)/a + C |
| 1 / (e**(2*x) - 1) | ln(\|1 - e**(-2*x)\|)/2 + C |
| 1 / sqrt(e**x - 1) | 2*atan(sqrt(e**x - 1)) + C |
| 1 / sqrt(1 + e**x) | ln((sqrt(1 + e**x) - 1)/(sqrt(1 + e**x) + 1)) + C |
| sqrt(1 + e**x) | 2*sqrt(1 + e**x) + ln((sqrt(1 + e**x) - 1)/(sqrt(1 + e**x) + 1)) + C |
| e**x * sqrt(1 + e**x) | (2/3)*(1 + e**x)**(3/2) + C |
| e**x * (x - 1) / x**2 | e**x / x + C |
| e**x * (1 + x*ln(x)) / x (x > 0) | e**x*ln(x) + C |
| e**x * (x**2 + 1)/(x + 1)**2 (x != -1) | e**x*(x - 1)/(x + 1) + C |
| **Exponential times powers of x** | |
| x**3 * e**(a*x) | e**(a*x)*(a**3*x**3 - 3*a**2*x**2 + 6*a*x - 6)/a**4 + C |
| x**4 * e**(a*x) | e**(a*x)*(a**4*x**4 - 4*a**3*x**3 + 12*a**2*x**2 - 24*a*x + 24)/a**5 + C |
| x**5 * e**(-x) | -e**(-x)*(x**5 + 5*x**4 + 20*x**3 + 60*x**2 + 120*x + 120) + C |
| x * e**(-a*x**2) | -e**(-a*x**2)/(2*a) + C |
| x**3 * e**(-x**2) | -e**(-x**2)*(x**2 + 1)/2 + C |
| x**5 * e**(-x**2) | -e**(-x**2)*(x**4 + 2*x**2 + 2)/2 + C |
| x**2 * e**(-x**2) | -x*e**(-x**2)/2 + sqrt(pi)*erf(x)/4 + C |
| x**2 * e**(x**2) | x*e**(x**2)/2 - sqrt(pi)*erfi(x)/4 + C |
| e**(-x**2/2) (Gaussian CDF kernel: Phi(x) = 1/2 + erf(x/sqrt(2))/2) | sqrt(pi/2)*erf(x/sqrt(2)) + C |
| e**(x) / x (x > 0) | Ei(x) + C |
| e**(-x) / x (x > 0 (Ei(-x) = -E1(x))) | Ei(-x) + C |
| e**(a*x) / x (x > 0, a > 0) | Ei(a*x) + C |
| e**x / x**2 (x > 0) | -e**x/x + Ei(x) + C |
| e**x / x**3 (x > 0) | -e**x/(2*x**2) - e**x/(2*x) + Ei(x)/2 + C |
| e**(x) / (x + a) (x + a > 0) | e**(-a)*Ei(x + a) + C |
| 1 / ln(x) (x > 1) | li(x) + C |
| x / ln(x) (x > 1) | li(x**2) + C |
| x**(a - 1) / ln(x) (x > 1, a > 0) | li(x**a) + C |
| 1 / (x*ln(x)) (x > 1) | ln(ln(x)) + C |
| 1 / (x*ln(x)**2) (x > 1) | -1/ln(x) + C |
| 1 / (x*ln(x)**3) (x > 1; general n != 1: 1/(x*ln(x)**n) -> -1/((n - 1)*ln(x)**(n - 1))) | -1/(2*ln(x)**2) + C |
| **Inverse trigonometric functions (x in (-1, 1) where needed)** | |
| asin(x/a) (\|x\| < a) | x*asin(x/a) + sqrt(a**2 - x**2) + C |
| acos(x/a) (\|x\| < a) | x*acos(x/a) - sqrt(a**2 - x**2) + C |
| x * acos(x) | (x**2/2 - 1/4)*acos(x) - x*sqrt(1 - x**2)/4 + C |
| x**2 * asin(x) | x**3*asin(x)/3 + (x**2 + 2)*sqrt(1 - x**2)/9 + C |
| x**2 * acos(x) | x**3*acos(x)/3 - (x**2 + 2)*sqrt(1 - x**2)/9 + C |
| x**2 * atan(x) | x**3*atan(x)/3 - x**2/6 + ln(1 + x**2)/6 + C |
| x**3 * atan(x) | (x**4 - 1)*atan(x)/4 - x**3/12 + x/4 + C |
| asin(x)**2 | x*asin(x)**2 + 2*sqrt(1 - x**2)*asin(x) - 2*x + C |
| acos(x)**2 | x*acos(x)**2 - 2*sqrt(1 - x**2)*acos(x) - 2*x + C |
| asin(x) / x**2 | -asin(x)/x - ln((1 + sqrt(1 - x**2))/x) + C |
| atan(x) / x**2 | -atan(x)/x + ln(x) - ln(1 + x**2)/2 + C |
| atan(x) / (1 + x**2) | atan(x)**2/2 + C |
| asin(x) / sqrt(1 - x**2) | asin(x)**2/2 + C |
| acos(x) / sqrt(1 - x**2) | -acos(x)**2/2 + C |
| x * asin(x) / sqrt(1 - x**2) | x - sqrt(1 - x**2)*asin(x) + C |
| asin(x) / (1 - x**2)**(3/2) | x*asin(x)/sqrt(1 - x**2) + ln(1 - x**2)/2 + C |
| atan(x) / (1 + x**2)**(3/2) | (x*atan(x) + 1)/sqrt(1 + x**2) + C |
| asin(sqrt(x)) (0 < x < 1) | (x - 1/2)*asin(sqrt(x)) + sqrt(x*(1 - x))/2 + C |
| atan(sqrt(x)) (x > 0) | (x + 1)*atan(sqrt(x)) - sqrt(x) + C |
| atan(x) / x**3 | -atan(x)/(2*x**2) - 1/(2*x) - atan(x)/2 + C |
| x * atan(x) / (1 + x**2)**2 | -atan(x)/(2*(1 + x**2)) + x/(4*(1 + x**2)) + atan(x)/4 + C |
| atan(1/x) (x > 0) | x*atan(1/x) + ln(1 + x**2)/2 + C |
| asin(1/x) (x > 1) | x*asin(1/x) + ln(x + sqrt(x**2 - 1)) + C |
| acot(x) (acot(x) = pi/2 - atan(x)) | x*acot(x) + ln(1 + x**2)/2 + C |
| acos(1/x) (x > 1 (asec x = acos(1/x))) | x*acos(1/x) - ln(x + sqrt(x**2 - 1)) + C |
| asin(1/x) / x**2 (x > 1) | -asin(1/x)/x - sqrt(1 - 1/x**2) + C |
| **Inverse hyperbolic functions** | |
| acosh(x) (x > 1) | x*acosh(x) - sqrt(x**2 - 1) + C |
| atanh(x) (\|x\| < 1) | x*atanh(x) + ln(1 - x**2)/2 + C |
| acoth(x) (\|x\| > 1) | x*acoth(x) + ln(x**2 - 1)/2 + C |
| asech(x) (0 < x < 1) | x*asech(x) + asin(x) + C |
| acsch(x) (x > 0) | x*acsch(x) + asinh(x) + C |
| x * asinh(x) | ((2*x**2 + 1)*asinh(x) - x*sqrt(1 + x**2))/4 + C |
| x * acosh(x) (x > 1) | ((2*x**2 - 1)*acosh(x) - x*sqrt(x**2 - 1))/4 + C |
| x * atanh(x) (\|x\| < 1) | (x**2 - 1)*atanh(x)/2 + x/2 + C |
| x**2 * asinh(x) | x**3*asinh(x)/3 - (x**2 - 2)*sqrt(1 + x**2)/9 + C |
| asinh(x) / sqrt(1 + x**2) | asinh(x)**2/2 + C |
| acosh(x) / sqrt(x**2 - 1) (x > 1) | acosh(x)**2/2 + C |
| atanh(x) / (1 - x**2) (\|x\| < 1) | atanh(x)**2/2 + C |
| asinh(x) / x**2 | -asinh(x)/x - ln((1 + sqrt(1 + x**2))/x) + C |
| asinh(x)**2 | x*asinh(x)**2 - 2*sqrt(1 + x**2)*asinh(x) + 2*x + C |
| atanh(x) / x**2 (0 < x < 1) | -atanh(x)/x + ln(x) - ln(1 - x**2)/2 + C |
| **Logarithms and powers of logarithms** | |
| ln(x)**3 | x*(ln(x)**3 - 3*ln(x)**2 + 6*ln(x) - 6) + C |
| ln(x)**4 | x*(ln(x)**4 - 4*ln(x)**3 + 12*ln(x)**2 - 24*ln(x) + 24) + C |
| ln(a*x) | x*ln(a*x) - x + C |
| ln(a*x + b) (a*x + b > 0) | (a*x + b)*ln(a*x + b)/a - x + C |
| ln(x) / x (x > 0) | ln(x)**2/2 + C |
| ln(x)**2 / x (x > 0) | ln(x)**3/3 + C |
| ln(x) / x**2 (x > 0) | -(ln(x) + 1)/x + C |
| ln(x) / sqrt(x) (x > 0) | 2*sqrt(x)*ln(x) - 4*sqrt(x) + C |
| x**2 * ln(x) | x**3*ln(x)/3 - x**3/9 + C |
| x**3 * ln(x) | x**4*ln(x)/4 - x**4/16 + C |
| x**5 * ln(x) (x > 0; general n != -1: x**n * ln(x) -> x**(n+1) * (ln(x)/(n+1) - 1/(n+1)**2)) | x**6*ln(x)/6 - x**6/36 + C |
| x * ln(x)**2 | x**2*ln(x)**2/2 - x**2*ln(x)/2 + x**2/4 + C |
| x**2 * ln(x)**2 | x**3*ln(x)**2/3 - 2*x**3*ln(x)/9 + 2*x**3/27 + C |
| x**(-1/2) * ln(x)**2 | 2*sqrt(x)*(ln(x)**2 - 4*ln(x) + 8) + C |
| ln(x) / (1 + x)**2 (x > 0) | x*ln(x)/(1 + x) - ln(1 + x) + C |
| ln(1 + x) (x > -1) | (1 + x)*ln(1 + x) - x + C |
| ln(1 - x) (x < 1) | -(1 - x)*ln(1 - x) - x + C |
| ln(1 + x**2) | x*ln(1 + x**2) - 2*x + 2*atan(x) + C |
| ln(a**2 + x**2) | x*ln(a**2 + x**2) - 2*x + 2*a*atan(x/a) + C |
| ln(a**2 - x**2) (\|x\| < a) | x*ln(a**2 - x**2) - 2*x + a*ln((a + x)/(a - x)) + C |
| ln(x**2 - a**2) (x > a) | x*ln(x**2 - a**2) - 2*x + a*ln((x + a)/(x - a)) + C |
| ln(x + sqrt(1 + x**2)) | x*asinh(x) - sqrt(1 + x**2) + C |
| ln(x + sqrt(x**2 - 1)) (x > 1) | x*acosh(x) - sqrt(x**2 - 1) + C |
| ln(sqrt(1 + x)) | ((1 + x)*ln(1 + x) - x)/2 + C |
| ln(1 + sqrt(x)) (x > 0) | (x - 1)*ln(1 + sqrt(x)) - x/2 + sqrt(x) + C |
| x * ln(1 + x**2) | (x**2 + 1)*ln(1 + x**2)/2 - x**2/2 + C |
| x * ln((1 + x)/(1 - x)) (\|x\| < 1) | ((x**2 - 1)/2)*ln((1 + x)/(1 - x)) + x + C |

Reduction Formulas (extension):

| expression | result |
|---|---|
| **Trigonometric and hyperbolic reduction formulas** | |
| integral sin(x)**n dx (n >= 2) | -sin(x)**(n-1)*cos(x)/n + ((n-1)/n) * integral sin(x)**(n-2) dx |
| integral cos(x)**n dx (n >= 2) | cos(x)**(n-1)*sin(x)/n + ((n-1)/n) * integral cos(x)**(n-2) dx |
| integral tan(x)**n dx (n >= 2) | tan(x)**(n-1)/(n-1) - integral tan(x)**(n-2) dx |
| integral cot(x)**n dx (n >= 2) | -cot(x)**(n-1)/(n-1) - integral cot(x)**(n-2) dx |
| integral sec(x)**n dx (n >= 2) | sec(x)**(n-2)*tan(x)/(n-1) + ((n-2)/(n-1)) * integral sec(x)**(n-2) dx |
| integral csc(x)**n dx (n >= 2) | -csc(x)**(n-2)*cot(x)/(n-1) + ((n-2)/(n-1)) * integral csc(x)**(n-2) dx |
| integral sin(x)**m * cos(x)**n dx (m + n != 0), raising sin | -sin(x)**(m-1)*cos(x)**(n+1)/(m+n) + ((m-1)/(m+n)) * integral sin(x)**(m-2)*cos(x)**n dx |
| integral sin(x)**m * cos(x)**n dx (m + n != 0), lowering cos | sin(x)**(m+1)*cos(x)**(n-1)/(m+n) + ((n-1)/(m+n)) * integral sin(x)**m*cos(x)**(n-2) dx |
| integral sin(x)**m / cos(x)**n dx (n != 1) | sin(x)**(m+1)/((n-1)*cos(x)**(n-1)) - ((m-n+2)/(n-1)) * integral sin(x)**m/cos(x)**(n-2) dx |
| integral dx / sin(x)**n (n >= 2) | -cos(x)/((n-1)*sin(x)**(n-1)) + ((n-2)/(n-1)) * integral dx/sin(x)**(n-2) |
| integral dx / cos(x)**n (n >= 2) | sin(x)/((n-1)*cos(x)**(n-1)) + ((n-2)/(n-1)) * integral dx/cos(x)**(n-2) |
| integral sinh(x)**n dx (n >= 2) | sinh(x)**(n-1)*cosh(x)/n - ((n-1)/n) * integral sinh(x)**(n-2) dx |
| integral cosh(x)**n dx (n >= 2) | cosh(x)**(n-1)*sinh(x)/n + ((n-1)/n) * integral cosh(x)**(n-2) dx |
| integral tanh(x)**n dx (n >= 2) | -tanh(x)**(n-1)/(n-1) + integral tanh(x)**(n-2) dx |
| integral sech(x)**n dx (n >= 2) | sech(x)**(n-2)*tanh(x)/(n-1) + ((n-2)/(n-1)) * integral sech(x)**(n-2) dx |
| **Exponential, polynomial and logarithmic reduction formulas** | |
| integral x**n * e**(a*x) dx | x**n*e**(a*x)/a - (n/a) * integral x**(n-1)*e**(a*x) dx (a != 0) |
| closed form of integral x**n * e**(a*x) dx | e**(a*x) * sum_(k=0..n) (-1)**(n-k) * n!/k! * x**k / a**(n-k+1) (a != 0, n integer >= 0) |
| integral x**n * sin(a*x) dx | -x**n*cos(a*x)/a + (n/a) * integral x**(n-1)*cos(a*x) dx |
| integral x**n * cos(a*x) dx | x**n*sin(a*x)/a - (n/a) * integral x**(n-1)*sin(a*x) dx |
| integral x**n * sinh(a*x) dx | x**n*cosh(a*x)/a - (n/a) * integral x**(n-1)*cosh(a*x) dx |
| integral x**n * cosh(a*x) dx | x**n*sinh(a*x)/a - (n/a) * integral x**(n-1)*sinh(a*x) dx |
| integral e**(a*x) * sin(x)**n dx (n >= 2) | e**(a*x)*sin(x)**(n-1)*(a*sin(x) - n*cos(x))/(a**2 + n**2) + (n*(n-1)/(a**2 + n**2)) * integral e**(a*x)*sin(x)**(n-2) dx |
| integral e**(a*x) * cos(x)**n dx (n >= 2) | e**(a*x)*cos(x)**(n-1)*(a*cos(x) + n*sin(x))/(a**2 + n**2) + (n*(n-1)/(a**2 + n**2)) * integral e**(a*x)*cos(x)**(n-2) dx |
| integral ln(x)**n dx | x*ln(x)**n - n * integral ln(x)**(n-1) dx |
| integral x**m * ln(x)**n dx (m != -1) | x**(m+1)*ln(x)**n/(m+1) - (n/(m+1)) * integral x**m*ln(x)**(n-1) dx |
| integral ln(x)**n / x dx (n != -1) | ln(x)**(n+1)/(n+1) |
| integral x**n * e**(-x**2) dx (n >= 2) | -x**(n-1)*e**(-x**2)/2 + ((n-1)/2) * integral x**(n-2)*e**(-x**2) dx |
| integral (asin x)**n dx (n >= 2) | x*(asin x)**n + n*sqrt(1 - x**2)*(asin x)**(n-1) - n*(n-1) * integral (asin x)**(n-2) dx |
| integral (acos x)**n dx (n >= 2) | x*(acos x)**n - n*sqrt(1 - x**2)*(acos x)**(n-1) - n*(n-1) * integral (acos x)**(n-2) dx |
| integral x**n * asin(x) dx (n != -1) | x**(n+1)*asin(x)/(n+1) - (1/(n+1)) * integral x**(n+1)/sqrt(1 - x**2) dx |
| integral x**n * atan(x) dx (n != -1) | x**(n+1)*atan(x)/(n+1) - (1/(n+1)) * integral x**(n+1)/(1 + x**2) dx |
| **Algebraic reduction formulas** | |
| integral (x**2 + a**2)**p dx (p != -1/2) | x*(x**2 + a**2)**p/(2*p + 1) + (2*p*a**2/(2*p + 1)) * integral (x**2 + a**2)**(p-1) dx |
| integral (a**2 - x**2)**p dx (p != -1/2) | x*(a**2 - x**2)**p/(2*p + 1) + (2*p*a**2/(2*p + 1)) * integral (a**2 - x**2)**(p-1) dx |
| integral x**m * (a + b*x**n)**p dx (reduce m) | x**(m-n+1)*(a + b*x**n)**(p+1)/(b*(m + n*p + 1)) - (a*(m - n + 1)/(b*(m + n*p + 1))) * integral x**(m-n)*(a + b*x**n)**p dx |
| integral x**m * (a + b*x**n)**p dx (reduce p) | x**(m+1)*(a + b*x**n)**p/(m + n*p + 1) + (a*n*p/(m + n*p + 1)) * integral x**m*(a + b*x**n)**(p-1) dx |
| integral x**n / sqrt(1 - x**2) dx (n >= 2) | -x**(n-1)*sqrt(1 - x**2)/n + ((n-1)/n) * integral x**(n-2)/sqrt(1 - x**2) dx |
| integral x**n / sqrt(x**2 + a**2) dx (n >= 2) | x**(n-1)*sqrt(x**2 + a**2)/n - (a**2*(n-1)/n) * integral x**(n-2)/sqrt(x**2 + a**2) dx |
| integral dx / (x**n * sqrt(x**2 + a**2)) dx (n >= 2) | -sqrt(x**2 + a**2)/(a**2*(n-1)*x**(n-1)) - ((n-2)/(a**2*(n-1))) * integral dx/(x**(n-2)*sqrt(x**2 + a**2)) |
| integral (a*x**2 + b*x + c)**(n + 1/2) dx | (2*a*x + b)*R**(n + 1/2)/(4*a*(n + 1)) + ((2*n + 1)*(4*a*c - b**2)/(8*a*(n + 1))) * integral R**(n - 1/2) dx, R = a*x**2 + b*x + c |
| integral dx / (x**2 + a**2)**n (n >= 2) | x/(2*(n-1)*a**2*(x**2 + a**2)**(n-1)) + ((2*n-3)/(2*(n-1)*a**2)) * integral dx/(x**2 + a**2)**(n-1) |
| Ostrogradsky method | integral P(x)/Q(x) dx = A(x)/B(x) + integral C(x)/D(x) dx where B = gcd(Q, Q'), D = Q/B, deg A < deg B, deg C < deg D (algebraic part found by solving a linear system) |
| Hermite reduction | any rational integrand is reduced by Hermite reduction to a rational part plus a log part with squarefree denominator (rational part algebraic, computable by gcd only) |
| Rothstein-Trager | the logarithmic part of integral A/D dx (D squarefree, deg A < deg D) is sum over roots c_i of R(z) = resultant_x(D, A - z*D') of c_i * ln(gcd(D, A - c_i*D')) |
| Lazard-Rioboo-Trager | computes the same logarithmic part using subresultant polynomial remainder sequences, with output in the smallest algebraic extension needed |
| **Linear first-order and parameter reductions** | |
| integral e**(a*x) * P(x) dx (P polynomial of degree n) | e**(a*x) * sum_(k=0..n) (-1)**k * P^(k)(x)/a**(k+1) (a != 0) |
| integral P(x) * sin(a*x) dx | -cos(a*x) * sum_(k=0..) (-1)**k*P^(2k)(x)/a**(2k+1) + sin(a*x) * sum_(k=0..) (-1)**k*P^(2k+1)(x)/a**(2k+2) (a != 0) |
| integral P(x) * cos(a*x) dx | sin(a*x) * sum_(k=0..) (-1)**k*P^(2k)(x)/a**(2k+1) + cos(a*x) * sum_(k=0..) (-1)**k*P^(2k+1)(x)/a**(2k+2) (a != 0) |
| integral P(x) * ln(x) dx (P polynomial, Q' = P, Q(0) = 0) | Q(x)*ln(x) - integral Q(x)/x dx |
| Method of undetermined coefficients (exponential-polynomial) | integral e**(a*x)*P(x) dx = e**(a*x)*Q(x) with deg Q = deg P and a*Q + Q' = P |

Non-Elementary Integrals and Their Special-Function Forms, Risch and Liouville (extension):

| expression | result |
|---|---|
| **Integrals defining special functions (all verified by differentiation)** | |
| sin(x**2) (S_F(z) = integral(0..z) sin(pi*t**2/2) dt (Fresnel S)) | sqrt(pi/2)*S_F(x*sqrt(2/pi)) + C |
| cos(x**2) (C_F(z) = integral(0..z) cos(pi*t**2/2) dt (Fresnel C)) | sqrt(pi/2)*C_F(x*sqrt(2/pi)) + C |
| x**2 * erf(x) | (x**3/3)*erf(x) + (x**2 + 1)*e**(-x**2)/(3*sqrt(pi)) + C |
| erf(x) * e**(-x**2) | sqrt(pi)*erf(x)**2/4 + C |
| (e**x - 1) / x (x > 0 (plus constant gamma_E for the entire function Ein form)) | Ei(x) - ln(x) + C |
| sinh(x) / x (Shi(x) = integral(0..x) sinh(t)/t dt) | Shi(x) + C |
| cosh(x) / x (x > 0, Chi(x) = gamma_E + ln(x) + integral(0..x) (cosh(t) - 1)/t dt) | Chi(x) + C |
| cos(x) / x (x > 0, Ci(x) = gamma_E + ln(x) + integral(0..x) (cos(t) - 1)/t dt) | Ci(x) + C |
| (cos(x) - 1) / x (x > 0 (Cin(x) = -(this))) | Ci(x) - ln(x) - gamma_E + C |
| sin(x) / x**3 (x > 0) | -sin(x)/(2*x**2) - cos(x)/(2*x) - Si(x)/2 + C |
| sin(x) / x (Si(x) = integral(0..x) sin(t)/t dt, odd entire function, Si(inf) = pi/2) | Si(x) + C |
| cos(x) / x**2 (x > 0) | -cos(x)/x - Si(x) + C |
| x / (e**x - 1) (x > 0) | x*ln(1 - e**(-x)) - Li2(e**(-x)) + C |
| ln(1 - x) / x (\|x\| < 1) | -Li2(x) + C |
| ln(1 + x) / x (x > -1) | -Li2(-x) + C |
| ln(x) / (1 - x) (0 < x < 1) | -ln(x)*ln(1 - x) - Li2(x) + C |
| ln(x) / (1 + x) (0 < x < 1) | ln(x)*ln(1 + x) + Li2(-x) + C |
| ln(1 + x) / (1 + x) (elementary, shown for contrast) | ln(1 + x)**2/2 + C |
| atan(x) / x (inverse tangent integral Ti2(x) = integral(0..x) atan(t)/t dt = (Li2(i*x) - Li2(-i*x))/(2*i)) | Ti2(x) + C |
| integral dx / sqrt(1 - k**2 * sin(x)**2) | F(x \| m) = integral(0..x) dt/sqrt(1 - m*sin(t)**2), m = k**2 (incomplete elliptic integral of the first kind) |
| integral sqrt(1 - k**2 * sin(x)**2) dx | E(x \| m) = integral(0..x) sqrt(1 - m*sin(t)**2) dt (second kind) |
| integral dx / ((1 - n*sin(x)**2) * sqrt(1 - m*sin(x)**2)) | Pi(n; x \| m) (third kind) |
| integral dx / sqrt((1 - t**2)*(1 - m*t**2)) | F(asin(t) \| m), t = sin(x) (Legendre form, \|t\| < 1) |
| integral dx / sqrt(1 - x**4) | F(asin(x) \| -1) = (1/sqrt(2)) * F(acos((1 - x**2)/(1 + x**2)) \| 1/2), lemniscatic, \|x\| < 1 |
| integral dx / sqrt(1 + x**4) | (1/2) * F(2*atan(x) \| 1/2) (x real) |
| integral dx / sqrt(1 - x**3) | elliptic (equianharmonic case, modulus k = sin(75 deg) or sin(15 deg) according to the reduction used), no elementary antiderivative |
| integral dx / sqrt(a*x**3 + b*x**2 + c*x + d) | elliptic integral of the first kind via the Weierstrass substitution x = P(u) form (cubic under the root, no elementary antiderivative) |
| integral sqrt(sin(x)) dx | -2*E(pi/4 - x/2 \| 2) |
| integral dx / sqrt(sin(x)) | -2*F(pi/4 - x/2 \| 2) |
| integral x**x dx | no elementary or standard special-function antiderivative; integral(0..1) x**x dx = sum_(n>=1) (-1)**(n+1) / n**n = 0.78343... |
| integral tan(x)/x dx | non-elementary, no standard name; series sum_(n>=1) 2**(2n)*(2**(2n)-1)*abs(B_(2n))*x**(2n-1)/((2n-1)*(2n)!) for \|x\| < pi/2 |
| integral x**(s-1) * e**(-x) dx | -Gamma(s, x) + C, Gamma(s, x) = integral(x..inf) t**(s-1)*e**(-t) dt (upper incomplete gamma, x > 0) |
| integral(0..x) t**(s-1) * e**(-t) dt | gamma(s, x) (lower incomplete gamma, Re(s) > 0); gamma(s,x) + Gamma(s,x) = Gamma(s) |
| integral(0..x) t**(a-1) * (1-t)**(b-1) dt | B(x; a, b) (incomplete beta, 0 <= x <= 1, a, b > 0); regularized I_x(a,b) = B(x; a, b)/B(a, b) |
| integral x**n * J_n(x) dx with n = 0 | integral x*J_0(x) dx = x*J_1(x); in general integral x**(n+1)*J_n(x) dx = x**(n+1)*J_(n+1)(x) |
| integral x**(-n) * J_(n+1)(x) dx | -x**(-n)*J_n(x), since d/dx[x**(-n)*J_n(x)] = -x**(-n)*J_(n+1)(x) |
| integral J_0(x) dx | x*J_0(x) + (pi*x/2)*(J_1(x)*H_0(x) - J_0(x)*H_1(x)) with H_n the Struve functions (non-elementary in Bessel functions alone) |
| integral J_1(x) dx | -J_0(x) |
| integral J_(n+1)(x) dx | integral J_(n-1)(x) dx - 2*J_n(x), since J_(n-1) - J_(n+1) = 2*J_n'(x) |
| Airy function integrals | integral x*Ai(x) dx = Ai'(x) (since Ai'' = x*Ai); integral(0..inf) Ai(t) dt = 1/3, integral(-inf..0) Ai(t) dt = 2/3, integral(-inf..inf) Ai(t) dt = 1 |
| integral K_0(x) dx (x > 0) | (pi*x/2)*(K_0(x)*L_(-1)(x) + K_1(x)*L_0(x)) with L_n modified Struve functions |
| integral e**x/x**n dx (n >= 2 integer) | -e**x/((n-1)*x**(n-1)) + (1/(n-1)) * integral e**x/x**(n-1) dx, base case integral e**x/x dx = Ei(x) |
| integral(-inf..x) e**t/t dt (x < 0) | Ei(x) = -E_1(-x); for x > 0 the integral is the Cauchy principal value |
| Exponential integral E_n | E_n(x) = integral(1..inf) e**(-x*t)/t**n dt = x**(n-1)*Gamma(1-n, x) (x > 0, n = 0,1,2,...) |
| Logarithmic integral | li(x) = PV integral(0..x) dt/ln(t) = Ei(ln(x)) (x > 1); li(2) = 1.0451637801...; Li(x) = li(x) - li(2) |
| Dilogarithm | Li2(x) = -integral(0..x) ln(1 - t)/t dt = sum_(k>=1) x**k/k**2 (\|x\| <= 1); Li2(1) = pi**2/6, Li2(-1) = -pi**2/12 |
| Polylogarithm | Li_s(x) = (1/Gamma(s)) * integral(0..inf) t**(s-1)/(e**t/x - 1) dt (Re(s) > 0, x not in [1, inf)); d/dx Li_s(x) = Li_(s-1)(x)/x |
| **Liouville theorem, Risch algorithm and decision procedures** | |
| Liouville theorem (1835) | if f in a differential field K has an elementary antiderivative then integral f dx = v0 + sum_i c_i*ln(v_i) with v_i in K, c_i constants, v0 in K (K contains all constants) |
| Liouville criterion for f(x)*e**g(x) | integral f*e**g dx is elementary (f, g rational, g nonconstant) iff there is a rational h with h' + g'*h = f; then the integral equals h*e**g |
| Application: erf | integral e**(-x**2) dx is not elementary: h' - 2*x*h = 1 has no rational solution h (degree comparison) |
| Application: Ei | integral e**x/x dx is not elementary: h' + h = 1/x has no rational solution |
| Application: sin(x)/x | integral sin(x)/x dx is not elementary: write sin x = Im e**(i*x), Liouville criterion on e**(i*x)/x fails |
| Application: x**x, ln(ln x), 1/ln x | integral 1/ln(x) dx = li(x) is not elementary (exponential tower x = e**t reduces to integral e**t/t dt) |
| Risch algorithm (1969) | decides in finite steps whether an elementary function in a tower of exp, log, algebraic extensions has an elementary antiderivative and computes it; transcendental case via Risch differential equation y' + f*y = g |
| Risch differential equation | y' + f*y = g (f, g in the base field) is solved by degree bounds (Bronstein) and the Rothstein-Trager / Hermite reduction on the base field; no solution implies non-elementary |
| Rational (Hermite + Rothstein-Trager) case | every rational function has an elementary antiderivative = rational part + sum c_i*ln(v_i) (c_i algebraic) |
| Risch-Norman heuristic | parallel ansatz method (used in Maple/Mathematica fallback): integral f dx = sum over a finite basis of unknown-coefficient terms, solved as a linear system; incomplete for algebraic cases |
| Trager algorithm | integration of algebraic functions via divisors on the curve y**n = f(x); elementary iff a multiple of the logarithmic divisor is principal (torsion test on the Jacobian) |
| Rubi / table-driven integration | rule-based integrator: applies pattern rules for integrand forms (binomial, trinomial, trig, exponential) in a fixed order of precedence |
| Meijer G-function integration | in suitable parameter ranges the integral of a product of Meijer G-functions is again a Meijer G-function (Mellin-Barnes / Slater); used by computer algebra for definite integrals |

==================== DEFINITE INTEGRAL HANDBOOK (GAUSSIAN, BETA-GAMMA, LOG-TRIG, ZETA-TYPE; EXTENSION) ====================

Extension part: definite integrals with closed forms (parameters a, b, c, s, n as stated), checked numerically where an absolutely convergent quadrature is possible; oscillatory conditionally convergent integrals are stated with their convergence conditions.


Gaussian Integrals and Moments (extension):

| expression | result |
|---|---|
| **Basic Gaussian integrals (a > 0)** | |
| integral(0..inf) e**(-a*x**2) (a > 0) | sqrt(pi/a)/2 |
| integral(-inf..inf) e**(-a*x**2) (a > 0) | sqrt(pi/a) |
| integral(-inf..inf) x**2 * e**(-a*x**2) (a > 0) | sqrt(pi)/(2*a**(3/2)) |
| integral(-inf..inf) x**4 * e**(-a*x**2) (a > 0) | 3*sqrt(pi)/(4*a**(5/2)) |
| integral(-inf..inf) x**6 * e**(-a*x**2) (a > 0) | 15*sqrt(pi)/(8*a**(7/2)) |
| integral(0..inf) x**6 * e**(-a*x**2) (a > 0, general: integral(0..inf) x**(2n)*e**(-a*x**2) dx = Gamma(n + 1/2)/(2*a**(n + 1/2))) | Gamma(7/2)/(2*a**(7/2)) |
| integral(0..inf) x**(s-1) * e**(-a*x**2) (Re(s) > 0, a > 0) | Gamma(s/2)/(2*a**(s/2)) |
| integral(0..inf) x * e**(-a*x**2) (a > 0) | 1/(2*a) |
| integral(0..inf) x**3 * e**(-a*x**2) (a > 0) | 1/(2*a**2) |
| integral(0..inf) x**5 * e**(-x**2) (integral(0..inf) x**(2n+1)*e**(-x**2) dx = n!/2, here n = 2) | 1 |
| integral(-inf..inf) e**(-x**2/2) (normalization of the standard normal density) | sqrt(2*pi) |
| integral(-inf..inf) x**2 * e**(-x**2/2) (unit variance) | sqrt(2*pi) |
| integral(-inf..inf) x**4 * e**(-x**2/2) (fourth moment 3 of the standard normal) | 3*sqrt(2*pi) |
| integral(-inf..inf) e**(-a*x**2 + b*x) (a > 0, b real (or complex)) | sqrt(pi/a)*e**(b**2/(4*a)) |
| integral(-inf..inf) x * e**(-a*x**2 + b*x) (a > 0) | (b/(2*a))*sqrt(pi/a)*e**(b**2/(4*a)) |
| integral(-inf..inf) x**2 * e**(-a*x**2 + b*x) (a > 0) | sqrt(pi/a)*e**(b**2/(4*a))*(1/(2*a) + b**2/(4*a**2)) |
| integral(-inf..inf) e**(-a*x**2) * cos(b*x) (a > 0 (Gaussian is its own Fourier transform)) | sqrt(pi/a)*e**(-b**2/(4*a)) |
| integral(0..inf) e**(-a*x**2) * cos(b*x) (a > 0) | sqrt(pi/a)*e**(-b**2/(4*a))/2 |
| integral(0..inf) x * e**(-a*x**2) * sin(b*x) (a > 0) | (b/(4*a))*sqrt(pi/a)*e**(-b**2/(4*a)) |
| integral(0..inf) x**2 * e**(-a*x**2) * cos(b*x) (a > 0) | sqrt(pi)*(2*a - b**2)*e**(-b**2/(4*a))/(8*a**(5/2)) |
| integral(0..inf) e**(-a*x**2) * ln(x) (a > 0) | -(sqrt(pi/a)/4)*(gamma_E + ln(4*a)) |
| integral(0..inf) e**(-x**2) * ln(x) (a = 1) | -(sqrt(pi)/4)*(gamma_E + 2*ln(2)) |
| integral(0..inf) e**(-x**2) / (x**2 + a**2) (a > 0) | (pi/(2*a))*e**(a**2)*erfc(a) |
| integral(0..inf) e**(-a*x**2 - b/x**2) (a, b > 0 (Cauchy-Schlomilch)) | (1/2)*sqrt(pi/a)*e**(-2*sqrt(a*b)) |
| integral(0..inf) e**(-(x - a/x)**2) (a > 0 (Cauchy-Schlomilch substitution)) | sqrt(pi)/2 |
| integral(0..inf) e**(-x**2 - a**2/x**2) (a > 0) | (sqrt(pi)/2)*e**(-2*a) |
| integral(0..inf) x * e**(-x**2) * erf(a*x) (a real) | a/(2*sqrt(1 + a**2)) |
| integral(-inf..inf) erf(a*x) * e**(-x**2) (odd integrand) | 0 |
| integral(0..inf) e**(-x**2) * erf(a*x) (a real) | atan(a)/sqrt(pi) |
| integral(0..inf) e**(-a*x) / sqrt(x) (a > 0) | sqrt(pi/a) |
| integral(0..inf) e**(-a*x) * x**(s-1) (Re(s) > 0, a > 0) | Gamma(s)/a**s |
| integral(0..inf) e**(-a*sqrt(x)) (a > 0) | 2/a**2 |
| integral(0..inf) e**(-x) / sqrt(x) (Gamma(1/2)) | sqrt(pi) |
| integral(0..inf) e**(-x**2) * cosh(a*x) (a real) | sqrt(pi)*e**(a**2/4)/2 |
| integral(0..inf) e**(-a*x**2) * x**2 (a > 0) | sqrt(pi)/(4*a**(3/2)) |
| integral(0..inf) e**(-x**4) (= Gamma(1/4)/4) | Gamma(5/4) |
| integral(0..inf) e**(-x**n) (n > 0, here n = 3) | Gamma(1 + 1/n) |
| integral(-inf..inf) 1 / (1 + x**2) (Cauchy density normalization) | pi |
| integral(-inf..inf) 1 / (1 + x**2)**(3/2) | 2 |
| integral(-inf..inf) 1 / (1 + x**2)**n (n > 1/2, here n = 3) | sqrt(pi)*Gamma(n - 1/2)/Gamma(n) |
| integral(0..inf) 1 / (a**2 + x**2)**2 (a > 0) | pi/(4*a**3) |
| integral(0..inf) 1 / (x**2 + a**2)**(n+1) (a > 0, here n = 3) | sqrt(pi)*Gamma(n + 1/2)/(2*Gamma(n + 1)*a**(2*n + 1)) |

Wallis, Trigonometric Beta and Periodic Definite Integrals (extension):

| expression | result |
|---|---|
| **Wallis integrals and trigonometric Beta forms** | |
| integral(0..pi/2) sin(x)**2 | pi/4 |
| integral(0..pi/2) sin(x)**4 | 3*pi/16 |
| integral(0..pi/2) sin(x)**6 | 5*pi/32 |
| integral(0..pi/2) sin(x)**8 | 35*pi/256 |
| integral(0..pi/2) sin(x)**3 | 2/3 |
| integral(0..pi/2) sin(x)**5 | 8/15 |
| integral(0..pi/2) sin(x)**7 | 16/35 |
| integral(0..pi/2) sin(x)**9 | 128/315 |
| integral(0..pi/2) sin(x)**n (n > -1, here n = 3.4 interpolating Wallis) | (sqrt(pi)/2)*Gamma((n + 1)/2)/Gamma(n/2 + 1) |
| integral(0..pi/2) sin(x)**p * cos(x)**q (p, q > -1, here p = 1.4, q = 2.2) | Gamma((p + 1)/2)*Gamma((q + 1)/2)/(2*Gamma((p + q)/2 + 1)) |
| integral(0..pi/2) sin(x)**(2*a - 1) * cos(x)**(2*b - 1) (a, b > 0 (trigonometric Beta form)) | Beta(a, b)/2 |
| integral(0..pi) sin(x)**(2*n) (n integer, here n = 3 (Wallis over [0, pi])) | pi*binom(2*n, n)/4**n |
| integral(0..pi) sin(x)**4 | 3*pi/8 |
| integral(0..pi) cos(x)**2 | pi/2 |
| integral(0..2*pi) sin(x)**2 * cos(x)**2 | pi/4 |
| integral(0..2*pi) cos(x)**(2*n) (n integer, here n = 3) | 2*pi*binom(2*n, n)/4**n |
| integral(0..pi) 1 / (a + b*cos(x)) (a > \|b\|) | pi/sqrt(a**2 - b**2) |
| integral(0..2*pi) 1 / (a + b*cos(x))**2 (a > \|b\|) | 2*pi*a/(a**2 - b**2)**(3/2) |
| integral(0..2*pi) 1 / (a + b*sin(x)) (a > \|b\|) | 2*pi/sqrt(a**2 - b**2) |
| integral(0..pi) 1 / (1 + a*cos(x)) (\|a\| < 1) | pi/sqrt(1 - a**2) |
| integral(0..pi/2) 1 / (a**2 * cos(x)**2 + b**2 * sin(x)**2) (a, b > 0) | pi/(2*a*b) |
| integral(0..2*pi) 1 / (a**2 * cos(x)**2 + b**2 * sin(x)**2) (a, b > 0) | 2*pi/(a*b) |
| integral(0..pi/2) cos(x) / sqrt(1 - a**2*sin(x)**2) (0 < a < 1) | asin(a)/a |
| integral(0..pi/2) sin(x) / sqrt(1 - a**2*cos(x)**2) (0 < a < 1) | asin(a)/a |
| integral(0..pi) x * sin(x) / (a + b*cos(x)) (a > b > 0) | (pi/b)*ln((a + sqrt(a**2 - b**2))/(2*(a - b))) |

Beta, Gamma, Frullani and Logarithmic Definite Integrals (extension):

| expression | result |
|---|---|
| **Beta and Gamma integrals** | |
| integral(0..1) x**(a-1) * (1-x)**(b-1) (a, b > 0) | Beta(a, b) |
| integral(0..inf) x**(a-1) / (1 + x)**(a + b) (a, b > 0) | Beta(a, b) |
| integral(0..inf) x**(s-1) / (1 + x) (0 < s < 1) | pi/sin(pi*s) |
| integral(0..inf) x**(s-1) / (1 + x**n) (0 < s < n, here s = 1.5, n = 3) | pi/(n*sin(pi*s/n)) |
| integral(0..inf) 1 / (1 + x**n) (n > 1, here n = 3) | (pi/n)/sin(pi/n) |
| integral(0..inf) 1 / (1 + x**2) | pi/2 |
| integral(0..inf) 1 / (1 + x**4) | pi/(2*sqrt(2)) |
| integral(0..inf) 1 / (1 + x**6) | pi/3 |
| integral(0..inf) x**2 / (1 + x**4) | pi/(2*sqrt(2)) |
| integral(0..inf) x**(s-1) / (1 + x)**2 (0 < s < 2, s != 1, here s = 0.4) | (1 - s)*pi/sin(pi*s) |
| integral(0..inf) x**(s-1) / (x**2 + 2*x*cos(t) + 1) (0 < s < 2, 0 < t < pi) | pi*sin((1 - s)*t)/(sin(pi*s)*sin(t)) |
| integral(0..1) 1 / sqrt(1 - x**n) (n > 0, here n = 3) | sqrt(pi)*Gamma(1 + 1/n)/Gamma(1/2 + 1/n) |
| integral(0..1) 1 / sqrt(1 - x**4) (lemniscate constant varpi/2 = 1.31102877...) | Gamma(1/4)**2/(4*sqrt(2*pi)) |
| integral(0..inf) 1 / sqrt(1 + x**4) (= 1.85407467730...) | Gamma(1/4)**2/(4*sqrt(pi)) |
| integral(0..1) (1 - x**a)**b (a > 0, b > -1) | Beta(1/a, b + 1)/a |
| integral(0..1) x**(a-1) * (ln(1/x))**(s-1) (a > 0, s > 0) | Gamma(s)/a**s |
| integral(0..1) (ln(1/x))**(s-1) (s > 0) | Gamma(s) |
| integral(0..1) (-ln(x))**n (n = 3 integer: n!) | fact(3) |
| integral(0..1) x**a * (-ln(x))**s (a > -1, s > -1) | Gamma(s + 1)/(a + 1)**(s + 1) |
| integral(0..1) x**x dx (sophomore's dream) | sum_(n>=1) (-1)**(n+1)/n**n = 0.7834305107... |
| integral(0..1) (1 - x)**(a-1) * x**(b-1) * x**c (a, b + c > 0) | Beta(a, b + c) |
| integral(0..1) sqrt(x*(1 - x)) | pi/8 |
| integral(0..1) x**(a-1) * (1 - x)**(b-1) / (x + c)**(a + b) (a, b > 0, c > 0) | Beta(a, b)/((1 + c)**a * c**b) |
| integral(0..inf) (x**(a-1) + x**(b-1)) / (1 + x)**(a + b) (a, b > 0) | 2*Beta(a, b) |
| integral(0..1) (x**(a-1) + x**(b-1)) / (1 + x)**(a + b) (a, b > 0 (half-range of the symmetric form)) | Beta(a, b) |
| integral(0..1) 1 / (sqrt(x) * sqrt(1 - x)) (arcsine law normalization) | pi |
| integral(0..inf) x**(s-1) * ln(x) * e**(-x) (Re(s) > 0 (derivative of Gamma(s) wrt s)) | Gamma(s)*psi(s) |
| integral(0..inf) x**(s-1) * ln(x)**2 * e**(-x) (Re(s) > 0) | Gamma(s)*(psi(s)**2 + psi1(s)) |
| integral(0..inf) x**(s-1) * ln(x) / (1 + x) (0 < s < 1) | -pi**2*cos(pi*s)/sin(pi*s)**2 |
| integral(0..inf) e**(-x) * ln(x) (Gamma'(1)) | -gamma_E |
| integral(0..inf) e**(-x) * ln(x)**2 (Gamma''(1)) | gamma_E**2 + pi**2/6 |
| integral(0..inf) x**2 * e**(-x) * ln(x) (Gamma'(3) = 2*psi(3)) | 3 - 2*gamma_E |
| **Frullani integrals** | |
| integral(0..inf) (e**(-a*x) - e**(-b*x))/x (a, b > 0) | ln(b/a) |
| integral(0..inf) (atan(a*x) - atan(b*x))/x (a, b > 0) | (pi/2)*ln(a/b) |
| integral(0..inf) (1/(1 + a*x) - 1/(1 + b*x))/x (a, b > 0; f(0) = 1, f(inf) = 0) | ln(b/a) |
| integral(0..inf) (e**(-a*x**2) - e**(-b*x**2))/x (a, b > 0) | ln(b/a)/2 |
| integral(0..inf) e**(-x) * (1 - e**(-a*x))/x (a > -1) | ln(1 + a) |

Logarithmic, Zeta-Type, Bose-Fermi and Catalan Integrals (extension):

| expression | result |
|---|---|
| **Logarithm integrals on [0, 1]** | |
| integral(0..1) ln(x)/(1 - x) | -pi**2/6 |
| integral(0..1) ln(x)/(1 + x) | -pi**2/12 |
| integral(0..1) ln(1 + x)/x | pi**2/12 |
| integral(0..1) ln(1 - x)/x | -pi**2/6 |
| integral(0..1) ln(x)*ln(1 - x) | 2 - pi**2/6 |
| integral(0..1) ln(x)**2/(1 + x) | 3*zeta(3)/2 |
| integral(0..1) ln(x)**2/(1 - x) | 2*zeta(3) |
| integral(0..1) ln(x)**3/(1 - x) (= -6*zeta(4)) | -pi**4/15 |
| integral(0..1) ln(x)**3/(1 + x) (= -6*eta(4)) | -7*pi**4/120 |
| integral(0..1) ln(x)/(1 - x**2) | -pi**2/8 |
| integral(0..1) ln(x)/(1 + x**2) (G = Catalan's constant 0.9159655941...) | -G |
| integral(0..1) ln(1 + x**2)/x | pi**2/24 |
| integral(0..1) atan(x)/x | G |
| integral(0..1) ln(1 + x)/(1 + x**2) | pi*ln(2)/8 |
| integral(0..inf) ln(1 + x)/(1 + x**2) | pi*ln(2)/4 + G |
| integral(0..1) ln(1 - x)/(1 + x) | (ln(2)**2)/2 - pi**2/12 |
| integral(0..1) ln(1 + x)*ln(1 - x)/x | -5*zeta(3)/8 |
| integral(0..1) ln(1 + x)**2/x | zeta(3)/4 |
| integral(0..1) ln(1 - x)**2/x | 2*zeta(3) |
| integral(0..1) ln(x)**2 | 2 |
| integral(0..1) ln(x)**n (n = 3 integer: (-1)**n * n!) | (-1)**3*fact(3) |
| integral(0..1) x**a * ln(x) (a > -1) | -1/(a + 1)**2 |
| integral(0..1) ln(x)**n/(1 - x) (n = 3: (-1)**n * n! * zeta(n + 1)) | (-1)**3*fact(3)*zeta(4) |
| integral(0..1) ln(x)**n/(1 + x) (n = 3: (-1)**n * n! * eta(n + 1)) | (-1)**3*fact(3)*eta(4) |
| integral(0..1) ln(ln(1/x)) (Gamma'(1)) | -gamma_E |
| integral(0..1) 1/sqrt(ln(1/x)) (Gamma(1/2)) | sqrt(pi) |
| integral(0..1) ln(1/(1 - x)) / x | pi**2/6 |
| integral(0..1) x**(a-1)/(1 + x) (a > 0) | (psi((a + 1)/2) - psi(a/2))/2 |
| integral(0..1) (1 - x**(a-1))/(1 - x) (a > 0 (digamma integral representation)) | psi(a) + gamma_E |
| **Integrals over [0, inf) giving zeta, eta and Dirichlet beta values** | |
| integral(0..inf) x/(e**x - 1) | pi**2/6 |
| integral(0..inf) x**2/(e**x - 1) | 2*zeta(3) |
| integral(0..inf) x**3/(e**x - 1) | pi**4/15 |
| integral(0..inf) x**5/(e**x - 1) | 8*pi**6/63 |
| integral(0..inf) x**(s-1)/(e**x - 1) (Re(s) > 1) | Gamma(s)*zeta(s) |
| integral(0..inf) x**(s-1)/(e**x + 1) (Re(s) > 0, eta(s) = (1 - 2**(1-s))*zeta(s)) | Gamma(s)*eta(s) |
| integral(0..inf) 1/(e**x + 1) | ln(2) |
| integral(0..inf) x/(e**x + 1) | pi**2/12 |
| integral(0..inf) x**2/(e**x + 1) | 3*zeta(3)/2 |
| integral(0..inf) x**3/(e**x + 1) | 7*pi**4/120 |
| integral(0..inf) x**(s-1)*e**x/(e**x - 1)**2 (Re(s) > 2) | Gamma(s)*zeta(s - 1) |
| integral(0..inf) x**(s-1)*e**x/(e**x + 1)**2 (Re(s) > 1) | Gamma(s)*eta(s - 1) |
| integral(0..inf) x**2*e**x/(e**x - 1)**2 (Debye / Einstein kernel) | pi**2/3 |
| integral(0..inf) x**2*e**x/(e**x + 1)**2 | pi**2/6 |
| integral(0..inf) x**4*e**x/(e**x - 1)**2 (specific heat of a photon gas kernel) | 4*pi**4/15 |
| integral(0..inf) x/sinh(x) | pi**2/4 |
| integral(0..inf) x**(s-1)/sinh(x) (Re(s) > 1) | 2*(1 - 2**(-s))*Gamma(s)*zeta(s) |
| integral(0..inf) x**2/sinh(x)**2 | pi**2/6 |
| integral(0..inf) x/cosh(x) | 2*G |
| integral(0..inf) 1/cosh(x) | pi/2 |
| integral(0..inf) 1/cosh(x)**2 | 1 |
| integral(0..inf) x**2/cosh(x)**2 | pi**2/12 |
| integral(0..inf) x/(cosh(x) + 1) | 2*ln(2) |
| integral(0..inf) x**2/cosh(x) | pi**3/8 |
| integral(0..inf) 1/(e**x + e**(-x) + 2*cos(t)) (0 < t < pi) | t/(2*sin(t)) |
| integral(0..inf) x/(e**x - e**(-x)) | pi**2/8 |
| integral(0..inf) 1/(cosh(x) + cos(t)) (0 < t < pi) | t/sin(t) |
| integral(0..inf) sin(x)*e**(-x)/x | pi/4 |
| integral(0..inf) x/(e**(2*pi*x) - 1) (Binet / Ramanujan form, B_2/4) | 1/24 |
| integral(0..inf) x**3/(e**(2*pi*x) - 1) (\|B_4\|/8) | 1/240 |

Euler Log-Trigonometric, Dirichlet, Fresnel and Oscillatory Definite Integrals (extension):

| expression | result |
|---|---|
| **Euler log-sine and log-cosine integrals** | |
| integral(0..pi/2) ln(sin(x)) | -pi*ln(2)/2 |
| integral(0..pi/2) ln(cos(x)) | -pi*ln(2)/2 |
| integral(0..pi) ln(sin(x)) | -pi*ln(2) |
| integral(0..pi/2) ln(tan(x)) | 0 |
| integral(0..pi) ln(1 + cos(x)) | -pi*ln(2) |
| integral(0..pi) ln(1 - cos(x)) | -pi*ln(2) |
| integral(0..pi/4) ln(1 + tan(x)) | pi*ln(2)/8 |
| integral(0..pi/2) ln(sin(x))**2 | (pi/2)*(ln(2)**2 + pi**2/12) |
| integral(0..pi/2) ln(sin(x))*ln(cos(x)) | (pi/2)*ln(2)**2 - pi**3/48 |
| integral(0..pi/2) sin(x)*ln(sin(x)) | ln(2) - 1 |
| integral(0..pi/2) cos(x)*ln(sin(x)) | -1 |
| integral(0..pi/2) sin(x)**2*ln(sin(x)) | (pi/8)*(1 - 2*ln(2)) |
| integral(0..pi) x*ln(sin(x)) | -pi**2*ln(2)/2 |
| integral(0..pi/2) x*ln(sin(x)) | (7/16)*zeta(3) - (pi**2/8)*ln(2) |
| integral(0..pi/2) x/tan(x) | pi*ln(2)/2 |
| integral(0..pi/2) x**2/sin(x)**2 | pi*ln(2) |
| integral(0..pi/2) x/sin(x) | 2*G |
| integral(0..pi/2) x/(1 + sin(x)) | ln(2) |
| integral(0..pi/2) ln(a**2*sin(x)**2 + b**2*cos(x)**2) (a, b > 0) | pi*ln((a + b)/2) |
| integral(0..pi) ln(a + b*cos(x)) (a >= \|b\|, here a = 3, b = 1.2) | pi*ln((a + sqrt(a**2 - b**2))/2) |
| integral(0..pi) ln(1 - 2*a*cos(x) + a**2) (\|a\| <= 1) | 0 |
| integral(0..pi) ln(1 - 2*a*cos(x) + a**2) (a > 1) | 2*pi*ln(a) |
| integral(0..pi/2) ln(1 + a*cos(x))/cos(x) (\|a\| <= 1) | (pi**2/8) - acos(a)**2/2 |
| integral(0..pi/2) ln(1 + a*sin(x)**2) (a > -1) | pi*ln((1 + sqrt(1 + a))/2) |
| integral(0..inf) ln(x)/(1 + x**2) | 0 |
| integral(0..inf) ln(x)/(x**2 - 1) dx | pi**2/4 (twice the [0,1] value pi**2/8, by x -> 1/x) |
| integral(0..inf) ln(x)/(x**2 + a**2) (a > 0) | pi*ln(a)/(2*a) |
| integral(0..inf) ln(x)**2/(1 + x**2) | pi**3/8 |
| integral(0..inf) ln(x)/(1 + x)**2 | 0 |
| integral(0..inf) ln(x)/(x**2 + x + 1) | 0 |
| integral(0..inf) ln(1 + x**2)/(1 + x**2) | pi*ln(2) |
| integral(0..inf) ln(1 + x**2)/x**2 | pi |
| integral(0..inf) atan(x)/(x*(1 + x**2)) | pi*ln(2)/2 |
| integral(0..inf) atan(x)/x**(3/2) | pi*sqrt(2) |
| **Dirichlet, Fresnel and related conditionally convergent integrals (convergence conditions stated)** | |
| integral(0..inf) sin(x)/x dx | pi/2 (conditionally convergent, Dirichlet integral; not absolutely convergent) |
| integral(0..inf) sin(a*x)/x dx | (pi/2)*sign(a) (a real, a != 0) |
| integral(-inf..inf) sin(x)/x dx | pi (principal value at infinity, symmetric limit) |
| integral(0..inf) sin(x)**2/x**2 dx | pi/2 (absolutely convergent) |
| integral(0..inf) sin(x)**3/x dx | pi/4 |
| integral(0..inf) sin(x)**4/x**2 dx | pi/4 |
| integral(0..inf) sin(x)**3/x**3 dx | 3*pi/8 |
| integral(0..inf) (sin(x)/x)**4 dx | pi/3 |
| integral(0..inf) (sin(x)/x)**n dx (n >= 2) | pi/(2*(n-1)!) * sum_(k=0..floor(n/2)) (-1)**k * binom(n,k) * (n/2 - k)**(n-1) |
| integral(0..inf) sin(a*x)*sin(b*x)/x**2 dx | (pi/2)*min(a, b) (a, b > 0) |
| integral(0..inf) sin(a*x)*cos(b*x)/x dx | pi/2 if a > b >= 0; pi/4 if a = b; 0 if 0 <= a < b |
| integral(0..inf) (cos(a*x) - cos(b*x))/x dx | ln(b/a) (a, b > 0, Frullani with oscillating f) |
| integral(0..inf) (cos(a*x) - cos(b*x))/x**2 dx | (pi/2)*(b - a) (a, b > 0) |
| integral(0..inf) (1 - cos(x))/x**2 dx | pi/2 |
| integral(0..inf) (1 - cos(a*x))/x**2 dx | pi*a/2 (a > 0) |
| integral(0..inf) x*sin(a*x)/(x**2 + b**2) dx | (pi/2)*e**(-a*b) (a, b > 0, conditionally convergent) |
| integral(0..inf) cos(a*x)/(x**2 + b**2) dx | (pi/(2*b))*e**(-a*b) (a >= 0, b > 0) |
| integral(0..inf) sin(a*x)/(x*(x**2 + b**2)) dx | (pi/(2*b**2))*(1 - e**(-a*b)) (a >= 0, b > 0) |
| integral(0..inf) cos(a*x)/(1 + x**2)**n dx | sqrt(pi)*(a/2)**(n - 1/2)*K_(n - 1/2)(a)/Gamma(n) (a > 0, n > 0), K Macdonald function |
| integral(0..inf) sin(x**2) dx | sqrt(pi/8) (Fresnel, conditionally convergent) |
| integral(0..inf) cos(x**2) dx | sqrt(pi/8) (Fresnel) |
| integral(0..inf) sin(a*x**2) dx | (1/2)*sqrt(pi/(2*a)) (a > 0) |
| integral(0..inf) cos(a*x**2) dx | (1/2)*sqrt(pi/(2*a)) (a > 0) |
| integral(-inf..inf) e**(i*a*x**2) dx | sqrt(pi/\|a\|)*e**(i*pi*sign(a)/4) (a real, a != 0, Fresnel-Gauss) |
| integral(0..inf) x**(s-1)*sin(x) dx | Gamma(s)*sin(pi*s/2) (-1 < Re(s) < 1) |
| integral(0..inf) x**(s-1)*cos(x) dx | Gamma(s)*cos(pi*s/2) (0 < Re(s) < 1) |
| integral(0..inf) sin(x)/sqrt(x) dx | sqrt(pi/2) |
| integral(0..inf) cos(x)/sqrt(x) dx | sqrt(pi/2) |
| integral(0..inf) sin(x**p) dx | Gamma(1 + 1/p)*sin(pi/(2*p)) (p > 1) |
| integral(0..inf) cos(x**p) dx | Gamma(1 + 1/p)*cos(pi/(2*p)) (p > 1) |
| integral(0..inf) sin(x)/x**s dx | Gamma(1 - s)*cos(pi*s/2) (0 < s < 2, s != 1) |
| integral(0..inf) e**(-a*x)*sin(b*x)/x dx | atan(b/a) (a > 0, b real) |
| integral(0..inf) e**(-a*x)*(1 - cos(b*x))/x dx | (1/2)*ln(1 + b**2/a**2) (a > 0) |
| integral(0..inf) e**(-a*x)*cos(b*x) dx | a/(a**2 + b**2) (a > 0) |
| integral(0..inf) e**(-a*x)*sin(b*x) dx | b/(a**2 + b**2) (a > 0) |
| integral(0..inf) x*e**(-a*x)*sin(b*x) dx | 2*a*b/(a**2 + b**2)**2 (a > 0) |
| integral(0..inf) x*e**(-a*x)*cos(b*x) dx | (a**2 - b**2)/(a**2 + b**2)**2 (a > 0) |
| integral(0..inf) x**(s-1)*e**(-a*x)*cos(b*x) dx | Gamma(s)*cos(s*atan(b/a))/(a**2 + b**2)**(s/2) (a > 0, Re(s) > 0) |
| integral(0..inf) x**(s-1)*e**(-a*x)*sin(b*x) dx | Gamma(s)*sin(s*atan(b/a))/(a**2 + b**2)**(s/2) (a > 0, Re(s) > -1) |

Named Integral Theorems and Evaluation Techniques (extension):

| expression | result |
|---|---|
| **Master theorems and classical named integrals** | |
| Glasser master theorem | integral(-inf..inf) F(x - sum_(k=1..n) a_k/(x - b_k)) dx = integral(-inf..inf) F(x) dx (a_k > 0, b_k real, F integrable) |
| Glasser theorem, one-term case | integral(-inf..inf) F(x - a/x) dx = integral(-inf..inf) F(x) dx (a > 0); e.g. F = e**(-x**2) gives integral e**(-(x - a/x)**2) dx = sqrt(pi) |
| Cauchy-Schlomilch transformation | integral(0..inf) F((x - a/x)**2) dx = integral(0..inf) F(x**2) dx (a > 0) |
| Ahmed integral | integral(0..1) atan(sqrt(x**2 + 2))/((x**2 + 1)*sqrt(x**2 + 2)) dx = 5*pi**2/96 |
| Borwein integrals (sinc products) | integral(0..inf) prod_(k=0..n) sinc(x/(2k+1)) dx = pi/2 for n = 0..6 (denominators 1, 3, ..., 13); for n = 7 (denominator 15) it equals pi/2 - 6.9e-11*pi (not pi/2) |
| Borwein condition | integral(0..inf) prod_(k=0..n) sinc(a_k*x) dx = pi/(2*a_0) holds as long as sum_(k>=1) a_k <= a_0 (a_k > 0) |
| Ramanujan master theorem | if f(x) = sum_(k>=0) phi(k)*(-x)**k/k! then integral(0..inf) x**(s-1)*f(x) dx = Gamma(s)*phi(-s) (0 < Re(s) < delta, with growth conditions on phi) |
| Ramanujan master theorem example | f(x) = 1/(1 + x) = sum (-x)**k, phi(k) = k!, giving integral(0..inf) x**(s-1)/(1 + x) dx = Gamma(s)*Gamma(1 - s) = pi/sin(pi*s) |
| Mellin-Barnes representation | (1 + x)**(-a) = (1/(2*pi*i)) * integral(c-i*inf..c+i*inf) Gamma(s)*Gamma(a - s)/Gamma(a) * x**(-s) ds (0 < c < Re(a)) |
| Feynman differentiation under the integral sign | d/dt integral(a(t)..b(t)) f(x, t) dx = f(b, t)*b'(t) - f(a, t)*a'(t) + integral(a(t)..b(t)) (df/dt)(x, t) dx |
| Feynman trick example 1 | I(t) = integral(0..inf) e**(-x**2)*cos(t*x) dx: I'(t) = -(t/2)*I(t), I(0) = sqrt(pi)/2, hence I(t) = (sqrt(pi)/2)*e**(-t**2/4) |
| Feynman trick example 2 | I(t) = integral(0..inf) sin(x)/x * e**(-t*x) dx: I'(t) = -1/(1 + t**2), I(inf) = 0, hence I(t) = pi/2 - atan(t) and I(0) = pi/2 |
| Feynman trick example 3 | I(t) = integral(0..1) (x**t - 1)/ln(x) dx: I'(t) = 1/(t + 1), I(0) = 0, hence I(t) = ln(1 + t) (t > -1) |
| Feynman trick example 4 | I(t) = integral(0..pi/2) ln(1 + t*cos(x))/cos(x) dx: I'(t) = integral dx/(1 + t*cos x) = acos(t)/sqrt(1 - t**2), so I(t) = pi**2/8 - acos(t)**2/2 |
| Leibniz rule validity | differentiation under the integral sign is valid if f and df/dt are continuous, or dominated by an integrable g(x) uniformly in t (dominated convergence) |
| Laplace's integral for Legendre | P_n(x) = (1/pi) * integral(0..pi) (x + sqrt(x**2 - 1)*cos(t))**n dt (n = 0, 1, 2, ...; x complex off [-1, 1]) |
| Schlafli integral for P_n | P_n(z) = (1/(2*pi*i)) * oint (t**2 - 1)**n/(2**n*(t - z)**(n+1)) dt (contour around z) |
| Poisson integral for Bessel | J_nu(x) = (x/2)**nu/(sqrt(pi)*Gamma(nu + 1/2)) * integral(-1..1) (1 - t**2)**(nu - 1/2)*e**(i*x*t) dt (Re(nu) > -1/2) |
| Bessel integral (integer order) | J_n(x) = (1/pi) * integral(0..pi) cos(n*t - x*sin(t)) dt (n integer) |
| Jacobi-Anger expansion | e**(i*x*sin(t)) = sum_(n=-inf..inf) J_n(x)*e**(i*n*t) |
| Sonine-Gegenbauer / Weber | integral(0..inf) e**(-a**2*x**2)*J_nu(b*x)*x**(nu+1) dx = b**nu/(2*a**2)**(nu+1) * e**(-b**2/(4*a**2)) (a > 0, Re(nu) > -1) |
| Weber exponential-Bessel integral | integral(0..inf) e**(-a*x)*J_0(b*x) dx = 1/sqrt(a**2 + b**2) (a > 0, b real) |
| Laplace transform of J_nu | integral(0..inf) e**(-a*x)*J_nu(b*x) dx = b**(-nu)*(sqrt(a**2 + b**2) - a)**nu/sqrt(a**2 + b**2) (a > 0, b > 0, Re(nu) > -1) |
| Sonine first finite integral | integral(0..pi/2) J_mu(z*sin(t))*sin(t)**(mu+1)*cos(t)**(2*nu+1) dt = 2**nu*Gamma(nu + 1)*z**(-nu-1)*J_(mu+nu+1)(z) (Re(mu) > -1, Re(nu) > -1) |
| Weber-Schafheitlin discontinuous integral (a > b > 0) | integral(0..inf) J_mu(a*t)*J_nu(b*t)*t**(-lambda) dt = b**nu*Gamma((mu + nu - lambda + 1)/2)/(2**lambda*a**(nu - lambda + 1)*Gamma((mu - nu + lambda + 1)/2)*Gamma(nu + 1)) * 2F1((nu + mu - lambda + 1)/2, (nu - mu - lambda + 1)/2; nu + 1; b**2/a**2) (Re(mu + nu + 1) > Re(lambda) > -1; the case a < b follows by swapping (mu, a) with (nu, b)) |
| Weber-Schafheitlin, lambda = 1 case | integral(0..inf) J_nu(a*t)*J_nu(b*t)/t dt = 1/(2*nu) * (b/a)**nu for 0 < b < a, 1/(2*nu)*(a/b)**nu for 0 < a < b, 1/(2*nu) for a = b (Re(nu) > 0) |
| Hankel's repeated integral (orthogonality of Bessel) | integral(0..inf) x*J_nu(a*x)*J_nu(b*x) dx = delta(a - b)/a (a, b > 0, Re(nu) > -1/2, delta Dirac) |
| Mehler-Dirichlet formula | P_n(cos(theta)) = (sqrt(2)/pi) * integral(0..theta) cos((n + 1/2)*phi)/sqrt(cos(phi) - cos(theta)) dphi (0 < theta < pi) |
| Mehler-Dirichlet, second form | P_n(cos(theta)) = (sqrt(2)/pi) * integral(theta..pi) sin((n + 1/2)*phi)/sqrt(cos(theta) - cos(phi)) dphi (0 < theta < pi) |
| Mehler-Fock transform | f(x) = integral(0..inf) tau*tanh(pi*tau)*P_(-1/2+i*tau)(x)*F(tau) dtau, F(tau) = integral(1..inf) f(x)*P_(-1/2+i*tau)(x) dx (conical functions) |
| Mehler formula for Hermite | sum_(n>=0) H_n(x)*H_n(y)*(w/2)**n/n! = (1 - w**2)**(-1/2) * exp((2*x*y*w - (x**2 + y**2)*w**2)/(1 - w**2)) (\|w\| < 1) |
| Hardy-Hille formula (Laguerre) | sum_(n>=0) n!/Gamma(n + alpha + 1) * L_n^(alpha)(x)*L_n^(alpha)(y)*w**n = (x*y*w)**(-alpha/2)/(1 - w) * exp(-(x + y)*w/(1 - w)) * I_alpha(2*sqrt(x*y*w)/(1 - w)) (\|w\| < 1, alpha > -1) |

Orthogonality, Normalization and Weighted Integrals of Special Functions (extension):

| expression | result |
|---|---|
| **Verified normalization integrals (n fixed numerically in the integrand)** | |
| integral(0..1) atan(sqrt(x**2 + 2))/((x**2 + 1)*sqrt(x**2 + 2)) (Ahmed's integral) | 5*pi**2/96 |
| integral(-1..1) LegendreP(3, x)**2 (integral P_n**2 = 2/(2n+1), n = 3) | 2/7 |
| integral(-1..1) LegendreP(2, x)*LegendreP(4, x) (orthogonality of Legendre polynomials) | 0 |
| integral(-1..1) LegendreP(4, x)**2 (n = 4) | 2/9 |
| integral(-1..1) x*LegendreP(3, x)*LegendreP(4, x) (recurrence: x*P_n = ((n+1)*P_(n+1) + n*P_(n-1))/(2n+1), integral = 2*(n+1)/((2n+1)*(2n+3)) for n = 3) | 8/63 |
| integral(-1..1) x**2*LegendreP(2, x) (moment of P_2) | 4/15 |
| integral(-1..1) (1 - x**2)*LegendreP(3, x)**2 (integral(1 - x**2)*P_n**2 = 4*(n**2 + n - 1)/((2n-1)*(2n+1)*(2n+3)), here n = 3) | 44/315 |
| integral(-inf..inf) HermiteH(3, x)**2*e**(-x**2) (integral H_n**2*e**(-x**2) = 2**n*n!*sqrt(pi), n = 3) | 2**3*fact(3)*sqrt(pi) |
| integral(-inf..inf) HermiteH(2, x)*HermiteH(4, x)*e**(-x**2) (orthogonality of Hermite polynomials (physicists)) | 0 |
| integral(-inf..inf) x*HermiteH(3, x)*HermiteH(4, x)*e**(-x**2) (from x*H_n = H_(n+1)/2 + n*H_(n-1)) | 2**4*fact(4)*sqrt(pi)/2 |
| integral(0..inf) LaguerreL(3, x)**2*e**(-x) (Laguerre normalization, n = 3) | 1 |
| integral(0..inf) LaguerreL(2, x)*LaguerreL(4, x)*e**(-x) | 0 |
| integral(0..inf) x*LaguerreL(3, x)**2*e**(-x) (integral x*L_n**2*e**(-x) = 2n + 1 for n = 3) | 7 |
| integral(-1..1) ChebyshevT(3, x)**2/sqrt(1 - x**2) (Chebyshev T_n: pi/2 (n >= 1), pi (n = 0)) | pi/2 |
| integral(-1..1) ChebyshevT(2, x)*ChebyshevT(5, x)/sqrt(1 - x**2) | 0 |
| integral(-1..1) ChebyshevU(3, x)**2*sqrt(1 - x**2) (Chebyshev U_n normalization) | pi/2 |
| integral(-1..1) ChebyshevT(4, x)/sqrt(1 - x**2) | 0 |
| integral(-1..1) x**2/sqrt(1 - x**2) | pi/2 |
| integral(-1..1) x**4/sqrt(1 - x**2) | 3*pi/8 |
| integral(-1..1) sqrt(1 - x**2) | pi/2 |
| integral(-1..1) (1 - x**2)**(3/2) | 3*pi/8 |
| integral(-1..1) (1 - x**2)**(n - 1/2) (n > -1/2, here n = 3) | sqrt(pi)*Gamma(n + 1/2)/Gamma(n + 1) |
| integral(-1..1) (1 - x)**a * (1 + x)**b (a, b > -1 (Jacobi weight total mass)) | 2**(a + b + 1)*Beta(a + 1, b + 1) |
| integral(-1..1) (1 - x**2)**(a - 1/2) (a > -1/2 (Gegenbauer weight total mass)) | sqrt(pi)*Gamma(a + 1/2)/Gamma(a + 1) |
| integral(0..inf) BesselJ(0, x)*e**(-a*x) (a > 0, Bessel J_0 (b = 1)) | 1/sqrt(a**2 + 1) |
| integral(0..40) BesselJ(1, x) (integral(0..X) J_1 = 1 - J_0(X), here X = 40) | 1 - BesselJ(0, 40) |
| integral(0..5) BesselJ(0, x)*x (integral(0..X) x*J_0 = X*J_1(X)) | 5*BesselJ(1, 5) |
| integral(0..4) x*BesselJ(2, x)**2 (integral(0..X) x*J_nu**2 = (X**2/2)*(J_nu**2 - J_(nu-1)*J_(nu+1)), nu = 2, X = 4) | 8*(BesselJ(2, 4)**2 - BesselJ(1, 4)*BesselJ(3, 4)) |
| integral(0..3) BesselJ(0, x)**2*x (integral(0..X) x*J_0**2 = (X**2/2)*(J_0**2 + J_1**2)) | (9/2)*(BesselJ(0, 3)**2 + BesselJ(1, 3)**2) |
| **Orthogonality and normalization relations (general n, m)** | |
| Legendre P_n | integral(-1..1) P_m(x)*P_n(x) dx = 2/(2*n + 1) * delta_mn; integral(-1..1) x*P_n*P_(n+1) dx = 2*(n+1)/((2n+1)*(2n+3)) |
| Associated Legendre P_l^m | integral(-1..1) P_l^m(x)*P_k^m(x) dx = 2*(l + m)!/((2*l + 1)*(l - m)!) * delta_lk |
| Spherical harmonics | integral(0..2*pi) integral(0..pi) conj(Y_l^m(theta, phi))*Y_(l')^(m')(theta, phi)*sin(theta) dtheta dphi = delta_(l l')*delta_(m m') |
| Hermite H_n (physicists) | integral(-inf..inf) H_m(x)*H_n(x)*e**(-x**2) dx = sqrt(pi)*2**n*n! * delta_mn |
| Hermite He_n (probabilists) | integral(-inf..inf) He_m(x)*He_n(x)*e**(-x**2/2) dx = sqrt(2*pi)*n! * delta_mn |
| Hermite functions | integral(-inf..inf) psi_m(x)*psi_n(x) dx = delta_mn for psi_n(x) = (2**n*n!*sqrt(pi))**(-1/2)*H_n(x)*e**(-x**2/2) (harmonic oscillator eigenfunctions) |
| Laguerre L_n | integral(0..inf) L_m(x)*L_n(x)*e**(-x) dx = delta_mn |
| Generalized Laguerre L_n^(alpha) | integral(0..inf) x**alpha*e**(-x)*L_m^(alpha)(x)*L_n^(alpha)(x) dx = Gamma(n + alpha + 1)/n! * delta_mn (alpha > -1) |
| Hydrogen radial normalization | integral(0..inf) r**2*R_(nl)(r)**2 dr = 1 with R_(nl) ~ (2r/(n*a0))**l*e**(-r/(n*a0))*L_(n-l-1)^(2l+1)(2r/(n*a0)), using integral x**(2l+2)*e**(-x)*(L_(n-l-1)^(2l+1))**2 dx = 2n*(n+l)!/(n-l-1)! |
| Chebyshev T_n | integral(-1..1) T_m*T_n/sqrt(1 - x**2) dx = pi if m = n = 0; pi/2 if m = n >= 1; 0 if m != n |
| Chebyshev U_n | integral(-1..1) U_m*U_n*sqrt(1 - x**2) dx = (pi/2)*delta_mn |
| Chebyshev of third and fourth kind | integral(-1..1) V_m*V_n*sqrt((1 + x)/(1 - x)) dx = pi*delta_mn; integral(-1..1) W_m*W_n*sqrt((1 - x)/(1 + x)) dx = pi*delta_mn |
| Jacobi P_n^(alpha, beta) | integral(-1..1) (1 - x)**alpha*(1 + x)**beta*P_m^(alpha, beta)*P_n^(alpha, beta) dx = 2**(alpha + beta + 1)*Gamma(n + alpha + 1)*Gamma(n + beta + 1)/((2*n + alpha + beta + 1)*n!*Gamma(n + alpha + beta + 1)) * delta_mn (alpha, beta > -1) |
| Gegenbauer C_n^(lambda) | integral(-1..1) (1 - x**2)**(lambda - 1/2)*C_m^(lambda)*C_n^(lambda) dx = pi*2**(1 - 2*lambda)*Gamma(n + 2*lambda)/(n!*(n + lambda)*Gamma(lambda)**2) * delta_mn (lambda > -1/2, lambda != 0) |
| Bessel J_nu orthogonality (Fourier-Bessel) | integral(0..1) x*J_nu(j_(nu,k)*x)*J_nu(j_(nu,l)*x) dx = (1/2)*J_(nu+1)(j_(nu,k))**2 * delta_kl (j_(nu,k) the k-th positive zero of J_nu, nu > -1) |
| Lommel integral | integral x*J_nu(a*x)*J_nu(b*x) dx = x*(b*J_nu(a*x)*J_(nu-1)(b*x) - a*J_(nu-1)(a*x)*J_nu(b*x))/(a**2 - b**2) (a != b) |
| Lommel integral (a = b) | integral x*J_nu(a*x)**2 dx = (x**2/2)*(J_nu(a*x)**2 - J_(nu-1)(a*x)*J_(nu+1)(a*x)) |
| Trigonometric system | integral(-pi..pi) cos(m*x)*cos(n*x) dx = pi*delta_mn (m, n >= 1), 2*pi for m = n = 0; integral(-pi..pi) sin(m*x)*sin(n*x) dx = pi*delta_mn; integral(-pi..pi) sin(m*x)*cos(n*x) dx = 0 |
| Complex exponentials | integral(0..2*pi) e**(i*m*x)*e**(-i*n*x) dx = 2*pi*delta_mn |
| Walsh and Haar systems | integral(0..1) w_m(x)*w_n(x) dx = delta_mn (Walsh), Haar functions h_(j,k) orthonormal on [0, 1] |
| Zernike polynomials | integral(0..2*pi) integral(0..1) Z_n^m*Z_(n')^(m') rho drho dphi = pi*(1 + delta_(m0))/(2*(n + 1)) * delta_(nn')*delta_(mm') (unit disk; with normalization R_n^m(1) = 1) |
| Sturm-Liouville orthogonality | integral(a..b) w(x)*y_m(x)*y_n(x) dx = 0 for distinct eigenvalues of -(p*y')' + q*y = lambda*w*y with self-adjoint boundary conditions |
| Rodrigues formula (Legendre) | P_n(x) = (1/(2**n*n!)) * d**n/dx**n (x**2 - 1)**n |
| Rodrigues formulas (Hermite, Laguerre) | H_n(x) = (-1)**n*e**(x**2)*d**n/dx**n e**(-x**2); L_n(x) = (e**x/n!)*d**n/dx**n (x**n*e**(-x)) |
| Generating functions | sum P_n(x)*t**n = (1 - 2*x*t + t**2)**(-1/2); sum H_n(x)*t**n/n! = e**(2*x*t - t**2); sum L_n(x)*t**n = e**(-x*t/(1 - t))/(1 - t); sum T_n(x)*t**n = (1 - x*t)/(1 - 2*x*t + t**2) |

Elliptic Integrals, AGM, Selberg, Mehta, Dixon-Anderson and Barnes Lemmas (extension):

| expression | result |
|---|---|
| **Complete elliptic integrals (parameter m = k**2; K(m) = integral(0..pi/2) dt/sqrt(1 - m*sin(t)**2), E(m) = integral(0..pi/2) sqrt(1 - m*sin(t)**2) dt)** | |
| integral(0..pi/2) 1/sqrt(1 - m*sin(x)**2) (0 <= m < 1) | K(m) |
| integral(0..pi/2) sqrt(1 - m*sin(x)**2) (0 <= m <= 1) | Ecomp(m) |
| integral(0..1) 1/sqrt((1 - x**2)*(1 - m*x**2)) (0 <= m < 1 (Legendre form)) | K(m) |
| integral(0..1) sqrt((1 - m*x**2)/(1 - x**2)) (0 <= m <= 1) | Ecomp(m) |
| integral(0..1) 1/sqrt(1 - x**4) (lemniscate constant: = Gamma(1/4)**2/(4*sqrt(2*pi))) | K(1/2)/sqrt(2) |
| integral(0..pi/2) 1/sqrt(a**2*cos(x)**2 + b**2*sin(x)**2) (a, b > 0 (Gauss)) | pi/(2*AGM(a, b)) |
| integral(0..inf) 1/sqrt((x**2 + a**2)*(x**2 + b**2)) (a, b > 0 (Gauss, second form)) | pi/(2*AGM(a, b)) |
| integral(-inf..inf) 1/sqrt((a**2 + x**2)*(b**2 + x**2)) (a, b > 0) | pi/AGM(a, b) |
| integral(0..1) K(x**2) (integral(0..1) K(k) dk = 2*G (G = Catalan)) | 2*G |
| integral(0..1) Ecomp(x**2) (integral(0..1) E(k) dk = 1/2 + G) | 1/2 + G |
| integral(0..1) x*K(x**2) (integral(0..1) k*K(k) dk = 1) | 1 |
| integral(0..1) x*Ecomp(x**2) (integral(0..1) k*E(k) dk = 2/3) | 2/3 |
| integral(0..1) K(x**2)/(1 + x) (integral(0..1) K(k)/(1 + k) dk) | pi**2/8 |
| integral(0..1) pi/(2*AGM(1, x)) (integral(0..1) K'(k) dk with K'(k) = K(sqrt(1 - k**2)) = pi/(2*AGM(1, k))) | pi**2/4 |
| Elliptic K, E as series | K(m) = (pi/2) * sum_(n>=0) (binom(2n,n)/4**n)**2 * m**n; E(m) = (pi/2) * sum_(n>=0) (binom(2n,n)/4**n)**2 * m**n/(1 - 2n) (\|m\| < 1) |
| Elliptic K, E special values | K(0) = E(0) = pi/2; K(1/2) = Gamma(1/4)**2/(4*sqrt(pi)) = 1.8540746773; E(1/2) = pi**(3/2)/Gamma(1/4)**2 + Gamma(1/4)**2/(8*sqrt(pi)) = 1.3506438810 (m = k**2 = 1/2) |
| Legendre relation | E(m)*K(1 - m) + E(1 - m)*K(m) - K(m)*K(1 - m) = pi/2 (0 < m < 1) |
| Landen / AGM relation | K(m) = pi/(2*AGM(1, sqrt(1 - m))); E(m) = K(m)*(1 - sum_(n>=0) 2**(n-1)*c_n**2) with c_0**2 = m, c_(n+1) = (a_n - b_n)/2 |
| Gauss constant and lemniscate | 1/AGM(1, sqrt(2)) = 0.8346268... (Gauss constant G_c = varpi/pi), varpi = 2*integral(0..1) dt/sqrt(1 - t**4) = 2.6220575543 |
| AGM definition | a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n), AGM(a, b) = lim a_n = lim b_n; quadratic convergence; AGM(a, b) = pi/(2 * integral(0..pi/2) dt/sqrt(a**2*cos(t)**2 + b**2*sin(t)**2)) |
| AGM and logarithm (Gauss-Brent-Salamin) | pi/(2*AGM(1, 4/s)) = ln(s) + O(s**(-2)*ln(s)) as s -> inf; ln(s) is computed by choosing s*2**m large and subtracting m*ln(2) |
| Gauss-Legendre-Salamin pi algorithm | a_0 = 1, b_0 = 1/sqrt(2), t_0 = 1/4, p_0 = 1; a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n), t_(n+1) = t_n - p_n*(a_n - a_(n+1))**2, p_(n+1) = 2*p_n; pi ~ (a_(n+1) + b_(n+1))**2/(4*t_(n+1)) |
| Perimeter of an ellipse | P = 4*a*E(e**2), e = sqrt(1 - b**2/a**2) (semi-axes a >= b); Ramanujan approx P ~ pi*(3*(a + b) - sqrt((3*a + b)*(a + 3*b))) |
| Period of the pendulum | T = 4*sqrt(L/g)*K(sin(theta0/2)**2) (amplitude theta0, m = sin(theta0/2)**2); small-amplitude T ~ 2*pi*sqrt(L/g)*(1 + theta0**2/16 + ...) |
| Addition theorem for sn | sn(u + v) = (sn(u)*cn(v)*dn(v) + sn(v)*cn(u)*dn(u))/(1 - m*sn(u)**2*sn(v)**2), hence F(phi1 \| m) + F(phi2 \| m) = F(phi3 \| m) with phi3 = am(u + v) (Euler addition theorem) |
| Jacobi elliptic functions from F | u = F(phi \| m) = integral(0..phi) dt/sqrt(1 - m*sin(t)**2); sn(u) = sin(phi), cn(u) = cos(phi), dn(u) = sqrt(1 - m*sin(phi)**2) |
| Jacobi sn period | sn(u + 4*K) = sn(u), cn(u + 4*K) = cn(u), dn(u + 2*K) = dn(u), sn(u + 2*i*K') = sn(u) (K = K(m), K' = K(1 - m)) |
| Complete elliptic integral of the third kind | Pi(n \| m) = integral(0..pi/2) dt/((1 - n*sin(t)**2)*sqrt(1 - m*sin(t)**2)) (n < 1); Pi(0 \| m) = K(m), Pi(m \| m) = E(m)/(1 - m) |
| Heuman Lambda and Jacobi Zeta | Z(phi \| m) = E(phi \| m) - (E(m)/K(m))*F(phi \| m); Z is odd and has period pi; Lambda_0(phi \| m) = (2/pi)*(K(m)*E(phi \| 1 - m) - (K(m) - E(m))*F(phi \| 1 - m)) |
| Derivatives of K and E | dK/dm = (E(m) - (1 - m)*K(m))/(2*m*(1 - m)); dE/dm = (E(m) - K(m))/(2*m) |
| Elliptic integral hypergeometric forms | K(m) = (pi/2)*2F1(1/2, 1/2; 1; m); E(m) = (pi/2)*2F1(-1/2, 1/2; 1; m) |
| Nome and theta functions | q = e**(-pi*K(1-m)/K(m)); K(m) = (pi/2)*theta_3(0, q)**2; sqrt(m) = theta_2(0, q)**2/theta_3(0, q)**2 |
| **Selberg, Mehta, Dixon-Anderson, Aomoto and Barnes** | |
| Selberg integral | S_n(alpha, beta, gamma) = integral over [0,1]**n of prod_i x_i**(alpha-1)*(1 - x_i)**(beta-1) * prod_(i<j) \|x_i - x_j\|**(2*gamma) dx = prod_(j=0..n-1) Gamma(alpha + j*gamma)*Gamma(beta + j*gamma)*Gamma(1 + (j+1)*gamma)/(Gamma(alpha + beta + (n + j - 1)*gamma)*Gamma(1 + gamma)) (Re(alpha) > 0, Re(beta) > 0, Re(gamma) > -min(1/n, Re(alpha)/(n-1), Re(beta)/(n-1))) |
| Selberg integral, n = 1 | S_1(alpha, beta, gamma) = Gamma(alpha)*Gamma(beta)/Gamma(alpha + beta) = B(alpha, beta) |
| Selberg integral, n = 2 | S_2(alpha, beta, gamma) = Gamma(alpha)*Gamma(beta)*Gamma(alpha + gamma)*Gamma(beta + gamma)*Gamma(1 + gamma)*Gamma(1 + 2*gamma)/(Gamma(alpha + beta + gamma)*Gamma(alpha + beta + 2*gamma)*Gamma(1 + gamma)**2) |
| Aomoto integral | integral over [0,1]**n of prod_(i=1..k) x_i * (Selberg integrand) dx = S_n(alpha, beta, gamma) * prod_(j=1..k) (alpha + (n - j)*gamma)/(alpha + beta + (2*n - j - 1)*gamma) |
| Mehta integral (Gaussian Selberg limit) | (2*pi)**(-n/2) * integral over R**n of prod_(i<j) \|x_i - x_j\|**(2*gamma) * e**(-sum_i x_i**2/2) dx = prod_(j=1..n) Gamma(1 + j*gamma)/Gamma(1 + gamma) |
| Mehta integral, GOE/GUE/GSE | gamma = 1/2, 1, 2 give the normalization of the joint eigenvalue densities of GOE, GUE, GSE: Z_n(gamma) = (2*pi)**(n/2) * prod_(j=1..n) Gamma(1 + j*gamma)/Gamma(1 + gamma) |
| Laguerre-Selberg integral | integral over [0,inf)**n of prod_i x_i**(alpha-1)*e**(-x_i) * prod_(i<j) \|x_i - x_j\|**(2*gamma) dx = prod_(j=0..n-1) Gamma(alpha + j*gamma)*Gamma(1 + (j+1)*gamma)/Gamma(1 + gamma) |
| Dyson circular integral (constant term identity) | (1/(2*pi)**n) * integral over [0,2*pi]**n of prod_(i<j) \|e**(i*t_i) - e**(i*t_j)\|**(2*gamma) dt = Gamma(1 + n*gamma)/Gamma(1 + gamma)**n (Dyson's constant term identity, CUE: gamma = 1 gives n!) |
| Dixon-Anderson integral | for a_1 < ... < a_n and interlacing t_1, ..., t_(n-1) (a_i < t_i < a_(i+1)): integral prod_(i<j) \|t_i - t_j\| * prod_(i,j) \|t_i - a_j\|**(s_j - 1) dt = prod_j Gamma(s_j)/Gamma(sum_j s_j) * prod_(i<j) (a_j - a_i)**(s_i + s_j - 1) (s_j > 0) |
| Barnes first lemma | (1/(2*pi*i)) * integral(-i*inf..i*inf) Gamma(a + s)*Gamma(b + s)*Gamma(c - s)*Gamma(d - s) ds = Gamma(a + c)*Gamma(a + d)*Gamma(b + c)*Gamma(b + d)/Gamma(a + b + c + d) (contour separates the poles of Gamma(a+s)Gamma(b+s) from those of Gamma(c-s)Gamma(d-s)) |
| Barnes second lemma | (1/(2*pi*i)) * integral Gamma(a + s)*Gamma(b + s)*Gamma(c + s)*Gamma(d - s)*Gamma(e - s)/Gamma(a + b + c + d + e + s) ds = Gamma(a + d)*Gamma(a + e)*Gamma(b + d)*Gamma(b + e)*Gamma(c + d)*Gamma(c + e)/(Gamma(a + b + d + e)*Gamma(a + c + d + e)*Gamma(b + c + d + e)) |
| de Branges-Wilson integral | (1/(4*pi)) * integral(-inf..inf) \|Gamma(a + i*x)*Gamma(b + i*x)*Gamma(c + i*x)*Gamma(d + i*x)/Gamma(2*i*x)\|**2 dx = Gamma(a + b)*Gamma(a + c)*Gamma(a + d)*Gamma(b + c)*Gamma(b + d)*Gamma(c + d)/Gamma(a + b + c + d) (Re of a, b, c, d > 0) |
| Ramanujan beta integral | integral(-inf..inf) dx/(Gamma(a + x)*Gamma(b + x)*Gamma(c - x)*Gamma(d - x)) = Gamma(a + b + c + d - 3)/(Gamma(a + c - 1)*Gamma(a + d - 1)*Gamma(b + c - 1)*Gamma(b + d - 1)) (Re(a + b + c + d) > 3) |
| Dirichlet integral (simplex) | integral over {x_i >= 0, sum x_i <= 1} of prod_i x_i**(a_i - 1) dx = prod_i Gamma(a_i)/Gamma(1 + sum_i a_i) |
| integral(-inf..inf) 1/(Gamma(2 + x)*Gamma(2 + x)*Gamma(2 - x)*Gamma(2 - x)) (Ramanujan beta integral with a = b = c = d = 2) | Gamma(5)/(Gamma(3)**4) |
| integral(-inf..inf) (1 if x == 0 else (pi*x/sinh(pi*x))**2)/(2*pi) (Barnes first lemma with a = b = c = d = 1 (integrand is the value at x = 0: 1/(2*pi))) | 1/6 |
| Selberg S_2(alpha, beta, gamma) at alpha = 3/2, beta = 2, gamma = 1 (numerical check of the n = 2 formula) | S_2 = Gamma(alpha)*Gamma(beta)*Gamma(alpha + gamma)*Gamma(beta + gamma)*Gamma(1 + 2*gamma)/(Gamma(alpha + beta + gamma)*Gamma(alpha + beta + 2*gamma)*Gamma(1 + gamma)) |

Contour-Derived Integrals, Cauchy Principal Values and Hadamard Finite Parts (extension):

| expression | result |
|---|---|
| **Residue-theorem evaluations (checked numerically where absolutely convergent)** | |
| integral(-inf..inf) 1/(x**2 + a**2) (a > 0 (residue at i*a)) | pi/a |
| integral(-inf..inf) 1/(x**2 + a**2)**2 (a > 0) | pi/(2*a**3) |
| integral(-inf..inf) 1/(x**4 + 1) | pi/sqrt(2) |
| integral(-inf..inf) 1/(x**4 + a**4) (a > 0) | pi/(sqrt(2)*a**3) |
| integral(-inf..inf) 1/(x**6 + 1) | 2*pi/3 |
| integral(-inf..inf) 1/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0) | pi/(a*b*(a + b)) |
| integral(-inf..inf) x**2/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0) | pi/(a + b) |
| integral(-inf..inf) 1/(x**2 + 2*x*cos(t) + 1) (0 < t < pi) | pi/sin(t) |
| integral(-inf..inf) 1/(x**2 - 2*x + 5) (poles at 1 +- 2i) | pi/2 |
| integral(-inf..inf) cos(k*x)/(x**2 + a**2) dx | pi*e**(-k*a)/a (a > 0, k real, conditionally evaluated by closing the contour in the upper half-plane for k >= 0) |
| integral(-inf..inf) cos(x)/(x**4 + 1) | (pi/sqrt(2))*e**(-1/sqrt(2))*(cos(1/sqrt(2)) + sin(1/sqrt(2))) |
| integral(-inf..inf) x*sin(k*x)/(x**2 + a**2) dx | pi*e**(-k*a) (a > 0, k > 0; conditionally convergent, equals -d/dk of the cosine formula) |
| integral(-inf..inf) 1/cosh(x) | pi |
| integral(-inf..inf) cos(k*x)/cosh(x) (k real) | pi/cosh(pi*k/2) |
| integral(-inf..inf) cos(k*x)/cosh(x)**2 (k real, k != 0) | pi*k/sinh(pi*k/2) |
| integral(0..inf) sin(k*x)/sinh(x) (k real) | (pi/2)*tanh(pi*k/2) |
| integral(-inf..inf) cos(k*x)/(e**x + e**(-x) + 2*cos(t)) (0 < t < pi, k > 0) | pi*sinh(k*t)/(sin(t)*sinh(pi*k)) |
| integral(-inf..inf) e**(a*x)/(1 + e**x) (0 < a < 1) | pi/sin(pi*a) |
| integral(-inf..inf) e**(a*x)/cosh(x) (\|a\| < 1) | pi/cos(pi*a/2) |
| integral(-inf..inf) 1 if x == 0 else x/sinh(x) (integrand equals 1 at x = 0) | pi**2/2 |
| **Keyhole, rectangular and sector contour results** | |
| Keyhole contour for x**(s-1)/(1 + x) | integral(0..inf) x**(s-1)/(1 + x) dx = pi/sin(pi*s) (0 < Re(s) < 1) |
| Keyhole contour for R(x)*ln(x) | integral(0..inf) R(x) dx = -sum Res[R(z)*log(z)] (log branch with arg in (0, 2*pi), R rational with no poles on the positive axis and decay faster than 1/x) |
| Keyhole contour for x**a/(x**2 + 1) | integral(0..inf) x**a/(1 + x**2) dx = pi/(2*cos(pi*a/2)) (\|a\| < 1) |
| Keyhole contour for x**a/(1 + x)**2 | integral(0..inf) x**a/(1 + x)**2 dx = pi*a/sin(pi*a) (-1 < a < 1; value 1 at a = 0 by continuity) |
| Indented contour (Dirichlet) | integral(-inf..inf) e**(i*x)/x dx (principal value) = i*pi, hence integral(0..inf) sin(x)/x dx = pi/2 |
| Rectangular contour (Gauss/Mordell) | integral(-inf..inf) e**(a*x)/cosh(pi*x) dx = 1/cos(a/2) (\|a\| < pi) |
| Fresnel via sector contour | integral(0..inf) e**(i*x**2) dx = (sqrt(pi)/2)*e**(i*pi/4) |
| Gaussian via contour shift | integral(-inf..inf) e**(-(x + i*b)**2) dx = sqrt(pi) for all real b, giving integral e**(-x**2)*cos(2*b*x) dx = sqrt(pi)*e**(-b**2) |
| Jordan's lemma | if f(z) -> 0 uniformly on the upper semicircle C_R, then lim_(R->inf) integral over C_R of f(z)*e**(i*a*z) dz = 0 for a > 0 |
| Estimation lemma (ML inequality) | \|integral_C f(z) dz\| <= max_C \|f\| * length(C) |
| Residue theorem | oint_C f(z) dz = 2*pi*i * sum_k Res(f, z_k) (z_k inside C, f meromorphic, C positively oriented simple closed) |
| Residue at a simple pole | Res(f, z0) = lim_(z->z0) (z - z0)*f(z); for f = g/h with simple zero of h: Res = g(z0)/h'(z0) |
| Residue at a pole of order m | Res(f, z0) = (1/(m-1)!) * lim_(z->z0) d**(m-1)/dz**(m-1) [(z - z0)**m*f(z)] |
| Residue at infinity | Res(f, inf) = -Res((1/z**2)*f(1/z), 0); sum of all residues including infinity = 0 |
| Argument principle | (1/(2*pi*i)) * oint f'(z)/f(z) dz = N - P (zeros minus poles inside C, counted with multiplicity) |
| Rouche theorem | if \|f - g\| < \|g\| on C then f and g have the same number of zeros inside C |
| Cauchy integral formula | f(a) = (1/(2*pi*i)) * oint f(z)/(z - a) dz; f**(n)(a) = n!/(2*pi*i) * oint f(z)/(z - a)**(n+1) dz |
| Trigonometric integrals by z = e**(i*t) | integral(0..2*pi) R(cos t, sin t) dt = oint R((z + 1/z)/2, (z - 1/z)/(2*i)) dz/(i*z) over \|z\| = 1 |
| Contour evaluation: sum of series | sum_(n=-inf..inf) f(n) = -sum Res[pi*cot(pi*z)*f(z)] over the poles of f (f decays faster than 1/z) |
| Contour evaluation: alternating sums | sum_(n=-inf..inf) (-1)**n*f(n) = -sum Res[pi*csc(pi*z)*f(z)] over the poles of f |
| Abel-Plana formula | sum_(n=0..inf) f(n) = integral(0..inf) f(x) dx + f(0)/2 + i*integral(0..inf) (f(i*t) - f(-i*t))/(e**(2*pi*t) - 1) dt (f analytic in Re z >= 0 with growth conditions) |
| **Cauchy principal values and Plemelj-Sokhotski** | |
| Cauchy principal value (definition) | PV integral(a..b) f(x) dx = lim_(eps->0+) [integral(a..c-eps) f dx + integral(c+eps..b) f dx] for a < c < b, f singular at c |
| Principal value at infinity | PV integral(-inf..inf) f(x) dx = lim_(R->inf) integral(-R..R) f(x) dx |
| PV of 1/x | PV integral(-1..1) dx/x = 0; PV integral(-a..b) dx/x = ln(b/a) (a, b > 0) |
| PV of 1/(x - a) | PV integral(c..d) dx/(x - a) = ln((d - a)/(a - c)) (c < a < d) |
| PV of x**(s-1)/(1 - x) | PV integral(0..inf) x**(s-1)/(1 - x) dx = pi*cot(pi*s) (0 < Re(s) < 1) |
| PV of an odd rational function | PV integral(-inf..inf) dx/(x*(x**2 + 1)) = 0 (odd integrand) |
| PV with the semicircle | PV integral(-1..1) sqrt(1 - x**2)/(x - a) dx = -pi*a (\|a\| < 1) |
| PV with the Chebyshev weight | PV integral(-1..1) dx/((x - a)*sqrt(1 - x**2)) = 0 (\|a\| < 1); PV integral(-1..1) T_n(x)/((x - a)*sqrt(1 - x**2)) dx = pi*U_(n-1)(a) (n >= 1, \|a\| < 1) |
| PV with the second-kind weight | PV integral(-1..1) sqrt(1 - x**2)*U_(n-1)(x)/(x - a) dx = -pi*T_n(a) (n >= 1, \|a\| < 1) |
| PV Cauchy kernel with logarithm | PV integral(0..inf) ln(x)/(x**2 - 1) dx = pi**2/4 (no singularity at x = 1: removable) |
| PV of sin/cos kernels | PV integral(-inf..inf) cos(a*x)/x dx = 0; PV integral(-inf..inf) sin(a*x)/x dx = pi*sign(a) |
| PV of exponential | PV integral(-inf..inf) e**(i*a*x)/(x - b) dx = i*pi*sign(a)*e**(i*a*b) |
| Plemelj-Sokhotski formula | lim_(eps->0+) 1/(x - a +- i*eps) = PV 1/(x - a) -+ i*pi*delta(x - a) (distributions) |
| Plemelj formulas for Cauchy integrals | Phi(z) = (1/(2*pi*i)) * integral_Gamma phi(t)/(t - z) dt: Phi_+(t0) - Phi_-(t0) = phi(t0), Phi_+(t0) + Phi_-(t0) = (1/(pi*i)) * PV integral_Gamma phi(t)/(t - t0) dt |
| Hilbert transform | (H f)(y) = (1/pi) * PV integral(-inf..inf) f(x)/(y - x) dx; H(cos) = sin, H(sin) = -cos, H(1/(1 + x**2)) = x/(1 + x**2), H(sin(x)/x) = (1 - cos(x))/x |
| Hilbert transform properties | H(H f) = -f; H is an isometry on L2(R) (Plancherel), multiplier -i*sign(xi) in Fourier space; Kramers-Kronig: Re chi(w) = (1/pi) PV integral Im chi(w')/(w' - w) dw' |
| Finite Hilbert transform inversion (Tricomi) | if (1/pi) PV integral(-1..1) f(t)/(t - x) dt = g(x) then f(x) = -(1/(pi*sqrt(1 - x**2))) PV integral(-1..1) sqrt(1 - t**2)*g(t)/(t - x) dt + C/(sqrt(1 - x**2)) |
| Hadamard finite part (power singularity) | f.p. integral(0..1) x**s dx = 1/(s + 1) for s != -1 (analytic continuation in s) |
| Hadamard finite part examples | f.p. integral(0..1) dx/x**2 = -1; f.p. integral(0..1) x**(-3/2) dx = -2; f.p. integral(-1..1) dx/x**2 = -2 |
| Hadamard finite part with a pole of order 2 | f.p. integral(-1..1) dx/(x - a)**2 = -2/(1 - a**2) (\|a\| < 1), obtained as d/da PV integral(-1..1) dx/(x - a) |
| Hadamard finite part definition | f.p. integral(a..b) f(x)/(x - c)**(n+1) dx = lim_(eps->0) [integral over \|x - c\| > eps - divergent terms in eps**(-k)] (a < c < b) |
| Hadamard / Cauchy relation | f.p. integral(a..b) f(x)/(x - c)**2 dx = d/dc PV integral(a..b) f(x)/(x - c) dx (f smooth, a < c < b) |
| Finite part and analytic regularization | integral(0..inf) x**(s-1)*f(x) dx continued analytically in s to Re(s) < 0 equals the Hadamard finite part with poles at s = -k of residue f^(k)(0)/k! (Mellin transform of f smooth at 0) |

Improper Integrals and Convergence Tests (extension):

| expression | result |
|---|---|
| **Definitions and basic convergence tests** | |
| Improper integral, infinite interval | integral(a..inf) f(x) dx = lim_(b->inf) integral(a..b) f(x) dx (f locally Riemann integrable); converges iff the limit exists and is finite |
| Improper integral, singular endpoint | integral(a..b) f(x) dx = lim_(c->a+) integral(c..b) f(x) dx when f is unbounded near a |
| Cauchy criterion | integral(a..inf) f converges iff for every eps > 0 there is M with \|integral(u..v) f\| < eps for all v > u > M |
| Comparison test | if 0 <= f <= g on [a, inf) and integral g converges then integral f converges; if integral f diverges then integral g diverges |
| Limit comparison test | f, g > 0 with lim f(x)/g(x) = L in (0, inf) as x -> inf: integral f and integral g converge or diverge together |
| p-test at infinity | integral(1..inf) dx/x**p converges iff p > 1 (value 1/(p-1)) |
| p-test at zero | integral(0..1) dx/x**p converges iff p < 1 (value 1/(1-p)) |
| Logarithmic p-test | integral(2..inf) dx/(x*(ln x)**p) converges iff p > 1 (value (ln 2)**(1-p)/(p-1)); integral(0..1/2) dx/(x*\|ln x\|**p) converges iff p > 1 |
| Bertrand integral at infinity | integral(e..inf) dx/(x**a*(ln x)**b) converges iff a > 1, or a = 1 and b > 1 |
| Exponential decay test | if \|f(x)\| <= C*e**(-c*x) (c > 0) for large x then integral(a..inf) f converges absolutely |
| Absolute convergence implies convergence | if integral \|f\| converges then integral f converges and \|integral f\| <= integral \|f\| |
| Conditional convergence | integral converges but integral \|f\| diverges, e.g. integral(1..inf) sin(x)/x dx converges conditionally (integral \|sin x\|/x diverges like (2/pi) ln b) |
| Dirichlet test | if F(x) = integral(a..x) f is bounded and g is monotone decreasing to 0 (g' continuous or g monotone), then integral(a..inf) f(x)*g(x) dx converges |
| Abel test | if integral(a..inf) f converges and g is bounded and monotone, then integral(a..inf) f(x)*g(x) dx converges |
| Dirichlet test example | integral(1..inf) sin(x)/x**p dx converges for p > 0 (absolutely for p > 1, conditionally for 0 < p <= 1); same for cos(x)/x**p |
| Fresnel convergence | integral(0..inf) sin(x**2) dx converges (substitution u = x**2 gives integral sin(u)/(2*sqrt(u)) du, Dirichlet test), but sin(x**2) does not tend to 0 as x -> inf |
| Convergence without f -> 0 | convergence of integral(a..inf) f does not imply f(x) -> 0 (e.g. sin(x**2)) nor boundedness (tall narrow spikes with summable areas); for uniformly continuous f convergence does imply f -> 0 |
| Gamma function convergence | integral(0..inf) x**(s-1)*e**(-x) dx converges iff Re(s) > 0 |
| Beta function convergence | integral(0..1) x**(a-1)*(1-x)**(b-1) dx converges iff Re(a) > 0 and Re(b) > 0 |
| Mellin transform of 1/(1 + x) | integral(0..inf) x**(s-1)/(1 + x) dx converges iff 0 < Re(s) < 1 |
| Integral test for series | for f >= 0 decreasing, sum_(n>=1) f(n) converges iff integral(1..inf) f converges; remainder bound integral(N+1..inf) f <= sum_(n>N) f(n) <= integral(N..inf) f |
| Euler-Maclaurin / Cauchy integral estimate | sum_(n=1..N) f(n) = integral(1..N) f dx + (f(1) + f(N))/2 + integral(1..N) (frac(x) - 1/2)*f'(x) dx |
| Improper versus Lebesgue integrals | for f >= 0 the improper (Riemann) integral and the Lebesgue integral agree; for sign-changing f, Lebesgue integrability requires absolute convergence of the improper integral |
| Frullani integral conditions | integral(0..inf) (f(a*x) - f(b*x))/x dx = (f(0) - f(inf))*ln(b/a) if f is continuous with limits f(0), f(inf) (a, b > 0); if f(inf) does not exist the formula can fail |
| Cauchy-Schlomilch convergence | integral(0..inf) f((x - 1/x)**2) dx = integral(0..inf) f(x**2) dx whenever the right side converges |
| Abel-Dini theorem | if sum a_n diverges (a_n > 0) with partial sums s_n then sum a_n/s_n diverges and sum a_n/s_n**2 converges; integral analogue integral f/F and integral f/F**2 |
| Cesaro-type integral mean | if f(x) -> L as x -> inf then (1/X) integral(0..X) f(x) dx -> L (integral average converges to the limit) |
| Riemann-Lebesgue lemma | if f is in L1(R) then integral f(x)*e**(i*k*x) dx -> 0 as \|k\| -> inf |
| Monotone integrand and its derivative | if f >= 0 is decreasing and integral(a..inf) f converges then x*f(x) -> 0 as x -> inf |
| Integration of a power series term by term (Abel) | if sum a_n converges then integral(0..1) sum a_n*x**n dx = sum a_n/(n+1) (Abel's theorem at the endpoint) |
| Improper multiple integrals | for f >= 0, integral over R**n converges iff the limit along any exhaustion by compact sets converges; for sign-changing f only absolute convergence is exhaustion-independent |
| Radial test in R**n | integral over \|x\| > 1 of dx/\|x\|**p converges iff p > n; integral over \|x\| < 1 of dx/\|x\|**p converges iff p < n |
| Riemann-Stieltjes improper | integral(a..inf) f dg = lim_(b->inf) integral(a..b) f dg, convergence tests analogous with g of bounded variation |
| Convergence of Fourier-type integrals | integral(0..inf) cos(x**a) dx and integral(0..inf) sin(x**a) dx converge for a > 1 (substitution u = x**a and the Dirichlet test), and for 0 < a <= 1 they diverge |
| Convergence of Euler integrals | integral(0..inf) sin(x)/(x**a) dx converges for 0 < a < 2 (at 0 requires a < 2; at infinity requires a > 0) |
| Bounded variation and oscillation | if f is of bounded variation on [a, inf) with f -> 0 then integral(a..inf) f(x)*sin(x) dx converges |
| Hadamard finite-part convergence | integrals integral f/x**(n+1) with f smooth diverge for f(0) != 0 but admit a finite part (see Hadamard finite parts); PV exists for f Holder continuous (alpha > 0) near 0 |
| **Standard divergent and borderline examples** | |
| Divergent: 1/x | integral(1..inf) dx/x = inf; integral(0..1) dx/x = inf (logarithmic divergences both sides) |
| Divergent: sin and cos | integral(0..inf) sin(x) dx and integral(0..inf) cos(x) dx diverge (oscillate), but are Abel-summable: lim_(e->0) integral(0..inf) e**(-e*x)*sin(x) dx = 1, lim integral e**(-e*x)*cos(x) dx = 0 |
| Abel (regularized) integral | integral(0..inf) f(x) dx := lim_(e->0+) integral(0..inf) e**(-e*x)*f(x) dx assigns finite values to divergent oscillating integrals |
| Cauchy PV is not an improper integral | PV integral(-1..1) dx/x = 0 but integral(-1..1) dx/x diverges as an improper integral (both one-sided limits infinite) |
| Borderline: ln(x)/x | integral(1..inf) ln(x)/x dx = inf; integral(1..inf) ln(x)/x**2 dx = 1; integral(1..inf) ln(x)/x**p dx = 1/(p-1)**2 (p > 1) |
| Borderline: 1/(x*ln(x)) | integral(2..inf) dx/(x*ln(x)) = inf; integral(2..inf) dx/(x*ln(x)**2) = 1/ln(2) |
| Borderline: e**(-x**p) | integral(0..inf) e**(-x**p) dx = Gamma(1 + 1/p) for p > 0; converges for every p > 0 |
| Borderline: x**a*e**(-x) | integral(0..inf) x**a*e**(-x) dx = Gamma(a + 1) for a > -1; diverges at 0 for a <= -1 |
| Borderline: sin(x)/sqrt(x) and sin(x)*sqrt(x) | integral(1..inf) sin(x)/sqrt(x) dx converges conditionally; integral(1..inf) sin(x)*sqrt(x) dx diverges in the improper sense (but is Abel summable) |
| Sophomore-type singular integral | integral(0..1) x**(-x) dx = sum_(n>=1) 1/n**n = 1.2912859971 |
| Euler's constant as improper integrals | gamma_E = -integral(0..inf) e**(-x)*ln(x) dx = integral(0..1) (1 - e**(-x) - e**(-1/x))/x dx = integral(0..inf) (1/(1 + x) - e**(-x))/x dx |

Multiple Integrals - Fubini, Jacobians, Volumes, Moments and Normalizations (extension):

| expression | result |
|---|---|
| **Fubini-Tonelli and change of variables** | |
| Tonelli theorem | for measurable f >= 0 on X x Y (sigma-finite measures): integral_(X x Y) f d(mu x nu) = integral_X (integral_Y f dnu) dmu = integral_Y (integral_X f dmu) dnu (values in [0, inf]) |
| Fubini theorem | if integral_(X x Y) \|f\| < inf then both iterated integrals exist, are finite and equal the double integral |
| Fubini counterexample | f(x, y) = (x**2 - y**2)/(x**2 + y**2)**2 on [0,1]**2: integral(0..1) integral(0..1) f dy dx = pi/4 but integral(0..1) integral(0..1) f dx dy = -pi/4 (f not absolutely integrable) |
| Change of variables (Jacobian) | integral_(g(U)) f(x) dx = integral_U f(g(u)) \|det Dg(u)\| du (g injective C1 diffeomorphism, det Dg != 0) |
| Inverse Jacobian | det D(g**(-1))(x) = 1/det Dg(g**(-1)(x)); chain rule det D(g o h) = det Dg(h) * det Dh |
| Linear change of variables | integral f(A*u + b) du = (1/\|det A\|) * integral f(x) dx (A invertible) |
| Polar coordinates | x = r*cos(t), y = r*sin(t): dx dy = r dr dt (r >= 0, 0 <= t < 2*pi) |
| Generalized polar coordinates | x = a*r*cos(t), y = b*r*sin(t): dx dy = a*b*r dr dt (ellipse x**2/a**2 + y**2/b**2 <= 1 maps to r <= 1) |
| Cylindrical coordinates | x = r*cos(t), y = r*sin(t), z = z: dV = r dr dt dz |
| Spherical coordinates (physics: theta polar, phi azimuth) | x = r*sin(theta)*cos(phi), y = r*sin(theta)*sin(phi), z = r*cos(theta): dV = r**2*sin(theta) dr dtheta dphi (0 <= theta <= pi, 0 <= phi < 2*pi) |
| Hyperspherical coordinates in R**n | x_1 = r*cos(p_1), x_2 = r*sin(p_1)*cos(p_2), ..., x_(n-1) = r*prod_(k<n-1) sin(p_k)*cos(p_(n-1)), x_n = r*prod_(k<=n-1) sin(p_k): dV = r**(n-1)*sin(p_1)**(n-2)*sin(p_2)**(n-3)*...*sin(p_(n-2)) dr dp_1 ... dp_(n-1) (p_k in [0, pi] for k < n-1, p_(n-1) in [0, 2*pi)) |
| Polar integration formula in R**n | integral_(R**n) f(x) dx = integral(0..inf) r**(n-1) * (integral_(S**(n-1)) f(r*w) dS(w)) dr; for radial f: = S_(n-1) * integral(0..inf) f(r)*r**(n-1) dr with S_(n-1) = 2*pi**(n/2)/Gamma(n/2) |
| Elliptic coordinates (2D) | x = a*cosh(u)*cos(v), y = a*sinh(u)*sin(v): dx dy = a**2*(sinh(u)**2 + sin(v)**2) du dv = a**2*(cosh(2*u) - cos(2*v))/2 du dv |
| Parabolic coordinates (2D) | x = (s**2 - t**2)/2, y = s*t: dx dy = (s**2 + t**2) ds dt |
| Parabolic coordinates (3D, rotational) | x = s*t*cos(p), y = s*t*sin(p), z = (t**2 - s**2)/2: dV = s*t*(s**2 + t**2) ds dt dp |
| Prolate spheroidal coordinates | x = a*sinh(m)*sin(n)*cos(p), y = a*sinh(m)*sin(n)*sin(p), z = a*cosh(m)*cos(n): dV = a**3*sinh(m)*sin(n)*(sinh(m)**2 + sin(n)**2) dm dn dp |
| Oblate spheroidal coordinates | x = a*cosh(m)*cos(n)*cos(p), y = a*cosh(m)*cos(n)*sin(p), z = a*sinh(m)*sin(n): dV = a**3*cosh(m)*cos(n)*(sinh(m)**2 + sin(n)**2) dm dn dp |
| Toroidal coordinates | x = a*sinh(tau)*cos(p)/(cosh(tau) - cos(s)), y = a*sinh(tau)*sin(p)/(cosh(tau) - cos(s)), z = a*sin(s)/(cosh(tau) - cos(s)): dV = a**3*sinh(tau)/(cosh(tau) - cos(s))**3 dtau ds dp |
| Bispherical coordinates | x = a*sin(s)*cos(p)/(cosh(tau) - cos(s)), y = a*sin(s)*sin(p)/(cosh(tau) - cos(s)), z = a*sinh(tau)/(cosh(tau) - cos(s)): dV = a**3*sin(s)/(cosh(tau) - cos(s))**3 dtau ds dp |
| Orthogonal curvilinear coordinates | dV = h_1*h_2*h_3 du1 du2 du3 with scale factors h_i = \|dr/du_i\|; gradient (1/h_i) d/du_i; Laplacian = (1/(h1*h2*h3)) sum_i d/du_i (h1*h2*h3/h_i**2 * d/du_i) |
| Matrix change of variables (symmetric) | for S = L*L^T (Cholesky, L lower triangular with positive diagonal) in the space of n x n symmetric positive definite matrices: dS = 2**n * prod_(i=1..n) l_ii**(n - i + 1) dL |
| Eigenvalue decomposition Jacobian | for symmetric X = Q*diag(l)*Q^T: dX = prod_(i<j) \|l_i - l_j\| dl (Q**T dQ) (Haar measure on O(n)); for Hermitian: prod (l_i - l_j)**2; for quaternionic: prod \|l_i - l_j\|**4 |
| Polar decomposition and SVD Jacobians | for real m x n X = U*diag(s)*V^T (m >= n): dX = prod_(i<j) (s_i**2 - s_j**2) * prod_i s_i**(m - n) ds (U^T dU)(V^T dV) |
| Inverse matrix Jacobian | d(X**(-1)) = \|det X\|**(-2n) dX (general n x n), \|det X\|**(-(n+1)) dX (symmetric n x n) |
| Linear map on matrices | for Y = A*X*B (X m x n): dY = \|det A\|**n * \|det B\|**m dX; for symmetric Y = A*X*A^T: dY = \|det A\|**(n+1) dX |
| Moment map substitutions | for Gamma-type integrals use x_i = t*u_i with sum u_i = 1: prod dx_i = t**(n-1) dt du_1...du_(n-1) |
| **Volumes, areas, Gamma-function formulas** | |
| Volume of the unit n-ball V_n (n = 5 check) | V_n = pi**(n/2)/Gamma(n/2 + 1): V_1 = 2, V_2 = pi, V_3 = 4*pi/3, V_4 = pi**2/2, V_5 = 8*pi**2/15, V_6 = pi**3/6, V_7 = 16*pi**3/105, V_8 = pi**4/24 |
| Volume of the unit 7-ball | V_7 = 16*pi**3/105 = 4.7247659704 |
| Surface area of the unit sphere S**(n-1) in R**n (n = 6) | S_(n-1) = 2*pi**(n/2)/Gamma(n/2) = n*V_n: S_1 = 2*pi, S_2 = 4*pi, S_3 = 2*pi**2, S_4 = 8*pi**2/3, S_5 = pi**3 |
| Surface area of the unit 3-sphere S**3 (n = 4) | S_3 = 2*pi**2 |
| Relation V_n = S_(n-1)/n (n = 4) | V_4 = pi**2/2 |
| Ball of radius R | V_n(R) = V_n*R**n, S_(n-1)(R) = n*V_n*R**(n-1); dV_n/dR = S_(n-1)(R) |
| Maximum of the unit ball volume | V_n is maximal at n = 5 (V_5 = 5.2638...); V_n -> 0 superexponentially; S_(n-1) maximal at n = 7 (S_6 = 33.0734...) |
| Ball of the l_p norm | Vol{x in R**n: sum \|x_i\|**p <= 1} = (2*Gamma(1 + 1/p))**n/Gamma(1 + n/p) (p > 0); p = 2 gives V_n, p = 1 gives 2**n/n!, p -> inf gives 2**n |
| Ellipsoid | Vol{x**2/a_1**2 + ... + x_n**2/a_n**2 <= 1} = V_n * a_1 * ... * a_n; in R**3: (4/3)*pi*a*b*c |
| Simplex | Vol{x_i >= 0, sum x_i <= 1} = 1/n!; regular simplex with edge a: Vol = a**n * sqrt(n + 1)/(n! * 2**(n/2)) |
| Cross-polytope and cube | Vol(cross-polytope sum \|x_i\| <= 1) = 2**n/n!; Vol([-1, 1]**n) = 2**n; Vol(unit cube) = 1; ratio ball/cube V_n/2**n -> 0 |
| Cone and pyramid | V = (1/n) * base area * height (in R**n: base (n-1)-volume times height divided by n); circular cone V = pi*r**2*h/3, lateral area pi*r*sqrt(r**2 + h**2) |
| Frustum of a cone | V = pi*h*(R**2 + R*r + r**2)/3, lateral area pi*(R + r)*sqrt((R - r)**2 + h**2) |
| Spherical cap and zone | cap of height h: V = pi*h**2*(3*R - h)/3, curved area 2*pi*R*h; zone between planes at distance h: area 2*pi*R*h (Archimedes hat-box) |
| Spherical sector and segment | sector with cap height h: V = 2*pi*R**2*h/3; ball segment between parallel planes: V = pi*h*(3*a**2 + 3*b**2 + h**2)/6 (a, b radii of the plane sections) |
| Torus | V = 2*pi**2*R*r**2, surface area 4*pi**2*R*r (R distance from axis to tube center, r tube radius; Pappus) |
| Paraboloid of revolution | V = pi*R**2*h/2 for the solid under z = h*(1 - rho**2/R**2); lateral area (pi*R/(6*h**2))*((R**2 + 4*h**2)**(3/2) - R**3) |
| Steinmetz solids | two cylinders of radius r with perpendicular axes: V = 16*r**3/3, surface 16*r**2; three mutually perpendicular: V = 8*(2 - sqrt(2))*r**3, surface 24*(2 - sqrt(2))*r**2 |
| Lens and spherical wedge | spherical wedge of dihedral angle a: V = (2/3)*a*R**3, area 2*a*R**2 |
| Ellipse and ellipsoid areas | ellipse area pi*a*b; ellipsoid surface area has no elementary closed form (elliptic integrals; for spheroids closed forms with asin/ln) |
| Surface of a spheroid | prolate (a > c): S = 2*pi*c**2*(1 + (a/(c*e))*asin(e)), e**2 = 1 - c**2/a**2; oblate (a < c): S = 2*pi*c**2*(1 + ((1 - e**2)/e)*atanh(e)), e**2 = 1 - a**2/c**2 (c equatorial semi-axis) |
| Gaussian volume / surface integral | integral(R**n) e**(-\|x\|**2) dx = pi**(n/2); derivation of V_n: pi**(n/2) = S_(n-1) * integral(0..inf) r**(n-1)*e**(-r**2) dr = S_(n-1)*Gamma(n/2)/2 |
| **Moments of inertia (mass M, uniform density) and centroids** | |
| Solid sphere radius R, axis through center | I = (2/5)*M*R**2 |
| Thin spherical shell radius R | I = (2/3)*M*R**2 |
| Solid cylinder radius R, height h | about the symmetry axis I = M*R**2/2; about a transverse axis through the center I = M*(3*R**2 + h**2)/12 |
| Hollow cylinder (inner R1, outer R2) | about the axis I = M*(R1**2 + R2**2)/2; thin ring I = M*R**2 |
| Thin rod length L | about the center (perpendicular) I = M*L**2/12; about an end I = M*L**2/3 |
| Disk radius R | about the axis I = M*R**2/2; about a diameter I = M*R**2/4 |
| Rectangular plate a x b | about the perpendicular axis through the center I = M*(a**2 + b**2)/12; about a central in-plane axis parallel to side b: I = M*a**2/12 |
| Rectangular cuboid a x b x c | about the central axis parallel to c: I = M*(a**2 + b**2)/12 |
| Solid cone radius R, height h | about the axis I = 3*M*R**2/10; about a transverse axis through the apex I = 3*M*(R**2/4 + h**2)/5; about a transverse axis through the center of mass I = 3*M*(R**2 + h**2/4)/20 |
| Solid ellipsoid semi-axes a, b, c | about the a-axis I = M*(b**2 + c**2)/5 |
| Solid torus (R center radius, r tube radius) | about the symmetry axis I = M*(R**2 + 3*r**2/4); about a diameter I = M*(R**2/2 + 5*r**2/8) |
| Solid hemisphere radius R | about the symmetry axis and about any diameter of the flat face I = (2/5)*M*R**2; about a parallel axis through the center of mass (distance 3*R/8 from the flat face) I = (83/320)*M*R**2 |
| Parallel axis theorem (Steiner) | I = I_cm + M*d**2 (d distance between parallel axes) |
| Perpendicular axis theorem | for a planar lamina I_z = I_x + I_y |
| Inertia tensor | I_ij = integral rho(r)*(\|r\|**2*delta_ij - x_i*x_j) dV; principal axes diagonalize it; I_n = n^T I n for an axis direction n |
| Radius of gyration | k = sqrt(I/M) |
| Centroid of a semicircular lamina | at distance 4*R/(3*pi) from the diameter; semicircular arc: 2*R/pi |
| Centroid of a circular sector (half-angle a) | at distance 2*R*sin(a)/(3*a) from the center; circular arc: R*sin(a)/a |
| Centroid of a triangle | at one third of the height from each side (intersection of medians); of a trapezoid with parallel sides a, b: h*(a + 2*b)/(3*(a + b)) from side a |
| Centroid of a solid hemisphere / hemispherical shell | 3*R/8 and R/2 from the flat face |
| Centroid of a solid cone / lateral surface of a cone | h/4 and h/3 from the base (height h) |
| Centroid of a circular segment (half-angle a) | at distance 4*R*sin(a)**3/(3*(2*a - sin(2*a))) from the center |
| Centroid of the parabolic region under y = x**2 on [0, 1] | (3/4, 3/10); area 1/3 |
| Pappus centroid theorem (first) | surface of revolution area = 2*pi*rbar*L where rbar is the distance of the centroid of the generating curve (length L) from the axis |
| Pappus centroid theorem (second) | volume of revolution V = 2*pi*rbar*A (A area of the plane region, rbar distance of its centroid from the axis not crossing the region) |
| Cavalieri principle | two solids with equal cross-sectional areas at every height have equal volume; V = integral(a..b) A(z) dz |
| Shell and washer methods | V = pi*integral(a..b) (f(x)**2 - g(x)**2) dx (washers); V = 2*pi*integral(a..b) x*\|f(x)\| dx (shells, 0 <= a < b) |
| Steiner formula (convex bodies) | Vol(K + r*B) = sum_(j=0..n) binom(n, j)*W_j(K)*r**j (quermassintegrals W_j), e.g. in the plane A(K + r*B) = A + P*r + pi*r**2 |
| Steiner formula in R**3 | Vol(K + r*B) = V + S*r + M*r**2 + (4*pi/3)*r**3 (S surface area, M integral of mean curvature) |
| Cauchy surface-area formula | mean projected area of a convex body in R**3 = S/4; mean width relates to the integral of mean curvature M = 2*pi*w |
| Isoperimetric inequality | L**2 >= 4*pi*A in the plane (equality for the disk); S**3 >= 36*pi*V**2 in R**3; in R**n: S**n >= n**n*V_n*V**(n-1) |
| Gaussian moments of a ball | (1/V_n) integral over the unit ball of x_1**2 dx = 1/(n + 2); integral over the unit ball of \|x\|**2 dx = n*V_n/(n + 2) |
| Mean distance integrals | mean distance between two random points in the unit disk: 128/(45*pi) = 0.9054; in the unit square: (2 + sqrt(2) + 5*ln(1 + sqrt(2)))/15 = 0.5214; in a unit ball: 36/35 |
| **Dirichlet, Liouville and Gaussian multivariate integrals** | |
| Dirichlet integral (simplex Sigma x_i <= 1) | integral prod_i x_i**(a_i - 1) dx_1 ... dx_n over {x_i >= 0, sum x_i <= 1} = prod_(i=1..n) Gamma(a_i)/Gamma(1 + sum_i a_i) (a_i > 0) |
| Dirichlet integral (hyperplane sum = 1) | integral prod_(i=1..n) x_i**(a_i - 1) over {x_i >= 0, sum x_i = 1} (surface measure dx_1 ... dx_(n-1)) = prod_i Gamma(a_i)/Gamma(sum_i a_i) |
| Liouville integral | integral over {x_i >= 0, sum x_i <= 1} of f(sum x_i)*prod x_i**(a_i - 1) dx = (prod_i Gamma(a_i)/Gamma(sum_i a_i)) * integral(0..1) f(t)*t**(sum a_i - 1) dt |
| Liouville integral on the orthant | integral over x_i >= 0 of f(sum x_i)*prod x_i**(a_i - 1) dx = (prod_i Gamma(a_i)/Gamma(sum_i a_i)) * integral(0..inf) f(t)*t**(sum a_i - 1) dt |
| Monomial integrals over the sphere | integral_(S**(n-1)) x_1**(2*k_1)*...*x_n**(2*k_n) dS = 2*prod_i Gamma(k_i + 1/2)/Gamma(sum_i k_i + n/2) (k_i >= 0; odd powers integrate to 0) |
| Second moments on the sphere | integral_(S**(n-1)) x_i*x_j dS = delta_ij * S_(n-1)/n; fourth moments: integral x_i*x_j*x_k*x_l dS = S_(n-1)/(n*(n+2)) * (delta_ij*delta_kl + delta_ik*delta_jl + delta_il*delta_jk) |
| Gaussian integral with a quadratic form | integral_(R**n) e**(-x^T A x/2 + b^T x) dx = (2*pi)**(n/2)*det(A)**(-1/2)*e**(b^T A**(-1) b/2) (A symmetric positive definite) |
| Gaussian integral, complex symmetric | integral_(R**n) e**(-x^T A x/2 + i*b^T x) dx = (2*pi)**(n/2)*det(A)**(-1/2)*e**(-b^T A**(-1) b/2) (Re A positive definite) |
| Gaussian moments (Isserlis / Wick theorem) | E[x_(i1)*...*x_(i2k)] = sum over pairings of prod E[x_a*x_b] for x ~ N(0, Sigma); odd moments vanish; E[x**4] = 3*sigma**4 |
| Gaussian expectation of exponential of a quadratic | E[e**(x^T B x/2)] = det(I - B*Sigma)**(-1/2) for x ~ N(0, Sigma) when I - Sigma**(1/2) B Sigma**(1/2) > 0 |
| Gaussian integral over a ball | P(\|x\|**2 <= r**2) for x ~ N(0, I_n) = gamma(n/2, r**2/2)/Gamma(n/2) (regularized lower incomplete gamma; chi-square cdf) |
| Wishart normalization | integral over symmetric positive definite S of \|S\|**((nu - p - 1)/2)*e**(-tr(Sigma**(-1) S)/2) dS = 2**(nu*p/2)*Gamma_p(nu/2)*\|Sigma\|**(nu/2) (nu > p - 1) |
| Multivariate Gamma function | Gamma_p(a) = integral over S > 0 of e**(-tr S)*\|S\|**(a - (p+1)/2) dS = pi**(p*(p-1)/4)*prod_(j=1..p) Gamma(a + (1 - j)/2) (Re(a) > (p - 1)/2) |
| Inverse-Wishart normalization | integral over S > 0 of \|S\|**(-(nu + p + 1)/2)*e**(-tr(Psi*S**(-1))/2) dS = 2**(nu*p/2)*Gamma_p(nu/2)*\|Psi\|**(-nu/2) |
| Matrix-variate beta integral | integral over 0 < S < I of \|S\|**(a - (p+1)/2)*\|I - S\|**(b - (p+1)/2) dS = Gamma_p(a)*Gamma_p(b)/Gamma_p(a + b) |
| Dirichlet distribution normalization | integral over the simplex of prod x_i**(alpha_i - 1) dx = prod Gamma(alpha_i)/Gamma(alpha_0), alpha_0 = sum alpha_i; mean alpha_i/alpha_0, variance alpha_i*(alpha_0 - alpha_i)/(alpha_0**2*(alpha_0 + 1)) |
| Multivariate beta function | B(alpha_1, ..., alpha_n) = prod Gamma(alpha_i)/Gamma(sum alpha_i) |
| Multivariate Student-t normalization | integral_(R**p) (1 + x^T x/nu)**(-(nu + p)/2) dx = (pi*nu)**(p/2)*Gamma(nu/2)/Gamma((nu + p)/2) (nu > 0) |
| Stable integral over R**n | integral_(R**n) (1 + \|x\|**2)**(-s) dx = pi**(n/2)*Gamma(s - n/2)/Gamma(s) (s > n/2) |
| Riesz potential kernel integral | integral_(\|x\| < 1) \|x\|**(-a) dx = S_(n-1)/(n - a) (a < n); Newtonian kernel a = n - 2 |
| Convolution of Gaussians | N(m1, s1**2) * N(m2, s2**2) = N(m1 + m2, s1**2 + s2**2): integral e**(-(x-y-m1)**2/(2*s1**2))*e**(-(y-m2)**2/(2*s2**2)) dy/(2*pi*s1*s2) = e**(-(x-m1-m2)**2/(2*(s1**2 + s2**2)))/sqrt(2*pi*(s1**2 + s2**2)) |
| Product of Gaussians | N(x; a, A)*N(x; b, B) = N(a; b, A + B)*N(x; c, C) with C = (A**(-1) + B**(-1))**(-1), c = C*(A**(-1)*a + B**(-1)*b) |
| Gaussian marginalization | integral N(x; m, S)*N(y; A*x + c, T) dx = N(y; A*m + c, T + A*S*A^T) |
| **Feynman and Schwinger parameter formulas, loop integrals** | |
| Feynman parameters (two factors) | 1/(A*B) = integral(0..1) dx/(x*A + (1 - x)*B)**2 (A, B > 0 or on the same side of 0) |
| Feynman parameters (generalized two factors) | 1/(A**a*B**b) = (Gamma(a + b)/(Gamma(a)*Gamma(b))) * integral(0..1) x**(a-1)*(1 - x)**(b-1)/(x*A + (1 - x)*B)**(a + b) dx (Re a, Re b > 0) |
| Feynman parameters (n factors) | 1/(A_1*...*A_n) = (n - 1)! * integral over the simplex x_i >= 0, sum x_i = 1 of dx/(x_1*A_1 + ... + x_n*A_n)**n |
| Feynman parameters (n factors, powers) | 1/prod_i A_i**(a_i) = (Gamma(sum a_i)/prod_i Gamma(a_i)) * integral over the simplex of prod_i x_i**(a_i - 1)/(sum_i x_i*A_i)**(sum a_i) dx |
| Schwinger parametrization | 1/A**s = (1/Gamma(s)) * integral(0..inf) t**(s-1)*e**(-t*A) dt (Re s > 0, Re A > 0) |
| Schwinger parametrization of products | 1/(A_1*...*A_n) = integral over t_i >= 0 of e**(-sum t_i*A_i) dt_1...dt_n |
| Euclidean loop integral | integral d**d k/(2*pi)**d * 1/(k**2 + D)**n = Gamma(n - d/2)/((4*pi)**(d/2)*Gamma(n)) * D**(d/2 - n) |
| Euclidean loop integral with k**2 | integral d**d k/(2*pi)**d * k**2/(k**2 + D)**n = (d/2)*Gamma(n - d/2 - 1)/((4*pi)**(d/2)*Gamma(n)) * D**(d/2 - n + 1) |
| Euclidean loop integral with k_mu k_nu | integral d**d k/(2*pi)**d * k_mu*k_nu/(k**2 + D)**n = (delta_(mu nu)/2)*Gamma(n - d/2 - 1)/((4*pi)**(d/2)*Gamma(n)) * D**(d/2 - n + 1) |
| Massless one-loop bubble in d dimensions | integral d**d k/(2*pi)**d * 1/(k**2*(k + p)**2) = Gamma(2 - d/2)*Gamma(d/2 - 1)**2/((4*pi)**(d/2)*Gamma(d - 2)) * (p**2)**(d/2 - 2) |
| General massless one-loop (G-function) | integral d**d k/(pi**(d/2)) * 1/(k**2)**a/((k - p)**2)**b = (p**2)**(d/2 - a - b) * Gamma(d/2 - a)*Gamma(d/2 - b)*Gamma(a + b - d/2)/(Gamma(a)*Gamma(b)*Gamma(d - a - b)) |
| Dimensional regularization of scale-free integrals | integral d**d k * (k**2)**(-s) = 0 (formally); integral d**d k e**(-a*k**2) = (pi/a)**(d/2) |
| Gamma-function pole expansion | Gamma(eps) = 1/eps - gamma_E + O(eps); (4*pi)**eps*Gamma(eps) = 1/eps - gamma_E + ln(4*pi) + O(eps) (MS-bar subtractions) |
| Wick rotation | integral d**d k_M * 1/(k_M**2 - m**2 + i*eps)**n = i*(-1)**n * integral d**d k_E * 1/(k_E**2 + m**2)**n (k0 = i*k_E0) |
| Radial Gaussian-type loop integral | integral(0..inf) k**(d-1)/(k**2 + D)**n dk = (D**(d/2 - n)/2)*Gamma(d/2)*Gamma(n - d/2)/Gamma(n) |
| **Potentials and fields of standard bodies (G gravitational constant, k = 1/(4*pi*eps0))** | |
| Potential of a point mass or charge | phi(r) = -G*M/r (gravity) or k*q/r (Coulomb); field g = -G*M/r**2 r_hat, E = k*q/r**2 r_hat |
| Thin spherical shell (radius R, mass M) | potential -G*M/r for r >= R, constant -G*M/R for r <= R; field zero inside (Newton shell theorem), G*M/r**2 outside |
| Solid uniform sphere (radius R, mass M) | potential -G*M/r for r >= R; -G*M*(3*R**2 - r**2)/(2*R**3) for r <= R; field magnitude G*M*r/R**3 inside; gravitational binding energy 3*G*M**2/(5*R) |
| Uniformly charged sphere | E = k*Q*r/R**3 (r < R), k*Q/r**2 (r > R); potential k*Q*(3*R**2 - r**2)/(2*R**3) inside, k*Q/r outside; electrostatic energy 3*k*Q**2/(5*R) |
| Infinite line charge/mass (density lambda) | field magnitude 2*k*lambda/r (E) or 2*G*lambda/r (g); potential -2*k*lambda*ln(r/r0) |
| Infinite plane sheet (density sigma) | E = sigma/(2*eps0) on each side; parallel plate capacitor E = sigma/eps0 between the plates, C = eps0*A/d |
| Thin ring (radius a) on the axis | potential -G*M/sqrt(a**2 + z**2) (or k*Q/sqrt(a**2 + z**2)); axial field magnitude G*M*z/(a**2 + z**2)**(3/2) |
| Thin disk (radius a, surface density sigma) on the axis | potential 2*pi*G*sigma*(\|z\| - sqrt(z**2 + a**2)); axial field 2*pi*G*sigma*(1 - \|z\|/sqrt(z**2 + a**2)) toward the disk |
| Finite line segment (length L, density lambda) | potential at perpendicular distance d from the midpoint: -G*lambda*ln((sqrt(L**2/4 + d**2) + L/2)/(sqrt(L**2/4 + d**2) - L/2)) |
| Solid cylinder on the axis | field of a cylinder (radius a, length L, density rho) at axial distance z from the near end follows by integrating the disk field: g = 2*pi*G*rho*(L + sqrt(z**2 + a**2) - sqrt((z + L)**2 + a**2)) |
| Electric dipole | phi = p*cos(theta)/(4*pi*eps0*r**2); E_r = 2*p*cos(theta)/(4*pi*eps0*r**3), E_theta = p*sin(theta)/(4*pi*eps0*r**3) |
| Multipole expansion | 1/\|r - r'\| = sum_(l>=0) (r'**l/r**(l+1))*P_l(cos(gamma)) for r > r'; phi(r) = sum_(l,m) (4*pi/(2*l+1))*q_lm*Y_lm(theta, phi)/r**(l+1) |
| Poisson equation and Green function | nabla**2 phi = -rho/eps0 has solution phi(r) = (1/(4*pi*eps0)) * integral rho(r')/\|r - r'\| dV'; Green function in R**3: G = 1/(4*pi*\|r - r'\|), in R**2: -ln\|r - r'\|/(2*pi), in R**n: 1/((n - 2)*S_(n-1)*\|r - r'\|**(n-2)) |
| Coulomb self-energy of a continuous charge | U = (1/2) integral rho*phi dV = (eps0/2) integral \|E\|**2 dV |
| Gauss law | oint E . dA = Q_enc/eps0; gravitational form: oint g . dA = -4*pi*G*M_enc |
| Biot-Savart law | B(r) = (mu0/(4*pi)) * integral I dl' x (r - r')/\|r - r'\|**3 |
| Straight finite wire | B = mu0*I*(sin(a2) - sin(a1))/(4*pi*d) at perpendicular distance d, angles a1, a2 to the ends; infinite wire B = mu0*I/(2*pi*d) |
| Circular current loop on its axis | B_z = mu0*I*a**2/(2*(a**2 + z**2)**(3/2)); at the center B = mu0*I/(2*a) |
| Solenoid | B = mu0*n*I inside an infinite solenoid (n turns per unit length); finite solenoid on the axis B = (mu0*n*I/2)*(cos(a1) + cos(a2)) |
| Helmholtz coil | two loops radius a separated by a: B at the midpoint = (4/5)**(3/2)*mu0*I/a = 0.7155*mu0*I/a (uniform to O(z**4)) |
| Ampere law | oint B . dl = mu0*I_enc |
| Magnetic vector potential | A(r) = (mu0/(4*pi)) * integral J(r')/\|r - r'\| dV'; B = curl A; Coulomb gauge div A = 0 |
| Poisson kernel for the disk | u(r, t) = (1/(2*pi)) * integral(0..2*pi) (1 - r**2)/(1 - 2*r*cos(t - s) + r**2) f(s) ds solves the Laplace equation in the unit disk with boundary value f (r < 1) |
| Poisson kernel for the upper half-plane | u(x, y) = (1/pi) * integral(-inf..inf) y/((x - s)**2 + y**2) f(s) ds (y > 0) |
| Poisson kernel for the ball in R**n | u(x) = ((1 - \|x\|**2)/S_(n-1)) * integral_(S**(n-1)) f(w)/\|x - w\|**n dS(w) (\|x\| < 1) |
| Poisson kernel integrates to 1 | (1/(2*pi)) * integral(0..2*pi) (1 - r**2)/(1 - 2*r*cos(t) + r**2) dt = 1 (0 <= r < 1) |
| Newton's theorem on spheres | average of 1/\|x - w\| over the unit sphere S**2 equals 1/max(\|x\|, 1) |
| Mean value property | harmonic u: u(x) = (1/\|S_r\|) integral_(S_r(x)) u dS = (1/V(B_r)) integral_(B_r(x)) u dV |
| Poisson kernel numeric check (r = 0.6) | (1/(2*pi)) * integral(0..2*pi) P_r(t) dt = 1 |

Line, Surface and Volume Integrals, Vector-Calculus Theorems (extension):

| expression | result |
|---|---|
| **Arc length, area and curve integrals (numerically verified where marked)** | |
| integral(0..1) sqrt(1 + 4*x**2) (arc length of y = x**2 on [0, 1]) | (2*sqrt(5) + asinh(2))/4 |
| integral(0..1) sqrt(1 + (e**x - e**(-x))**2/4) (catenary y = cosh(x), arc length on [0, 1]) | sinh(1) |
| integral(0..1) sqrt(1 + (9/4)*x) (semicubical parabola y = x**(3/2), arc length on [0, 1]) | (8/27)*((13/4)**(3/2) - 1) |
| integral(0..2*pi) 2*abs(sin(x/2)) (cycloid x = t - sin t, y = 1 - cos t, one arch: length 8 (8*a for radius a), area 3*pi*a**2) | 8 |
| integral(0..pi) 2*cos(x/2) (half of the cardioid r = 1 + cos(t) (0 <= t <= pi); full length 8*a, full area 3*pi*a**2/2) | 4 |
| integral(0..2*pi) (1/2)*(1 + cos(x))**2 (cardioid area (1/2) integral r**2 dt) | 3*pi/2 |
| integral(0..pi/2) 3*sin(x)*cos(x) (one quarter of the astroid x = cos(t)**3, y = sin(t)**3; full length 6*a) | 3/2 |
| integral(0..2*pi) 3*sin(x)**2*cos(x)**4 (astroid area = 3*pi*a**2/8 (integral of x dy)) | 3*pi/8 |
| integral(0..2*pi) a*sqrt(1 + x**2) (Archimedean spiral r = a*t, arc length on [0, 2*pi]) | a*(pi*sqrt(1 + 4*pi**2) + asinh(2*pi)/2) |
| integral(0..2*pi) sqrt(1 + b**2)*a*e**(b*x) (logarithmic spiral r = a*e**(b*t), arc length on [0, 2*pi]) | a*sqrt(1 + b**2)*(e**(2*pi*b) - 1)/b |
| integral(0..2*pi) sqrt(a**2 + b**2) (helix (a*cos t, a*sin t, b*t), one turn) | 2*pi*sqrt(a**2 + b**2) |
| integral(0..pi/4) 4/sqrt(cos(2*x)) (lemniscate r**2 = cos(2*t) (a = 1): total length 4*integral(0..pi/4) dt/sqrt(cos 2t) = 2*varpi = 5.2441151) | 2*K(1/2)*sqrt(2) |
| integral(0..pi/4) cos(2*x) (lemniscate area: (1/2) integral r**2 dt over one loop = a**2/2, total a**2) | 1/2 |
| integral(0..2*pi) sqrt(a**2*sin(x)**2 + b**2*cos(x)**2) (ellipse perimeter (semi-axes a, b) = 4*max(a, b)*E(m), m = 1 - (min/max)**2) | 4*max(a, b)*Ecomp(1 - min(a, b)**2/max(a, b)**2) |
| integral(0..1) 2*pi*x*sqrt(1 + 4*x**2) (paraboloid z = x**2 + y**2 over the unit disk: area (surface of revolution of y = x**2)) | (pi/6)*(5*sqrt(5) - 1) |
| integral(-1..1) 2*pi*sqrt(1 - x**2)*(1/sqrt(1 - x**2)) (unit sphere area as surface of revolution 2*pi*y*sqrt(1 + y'**2) with y = sqrt(1 - x**2)) | 4*pi |
| integral(0..1) pi*x**2 (cone volume pi*r**2*h/3 with r = x, h = 1 (disk method)) | pi/3 |
| integral(1..inf) pi*(1/x)**2 (Gabriel's horn volume (y = 1/x, x >= 1)) | pi |
| Arc length of a graph | L = integral(a..b) sqrt(1 + f'(x)**2) dx; parametric L = integral sqrt(x'(t)**2 + y'(t)**2) dt; polar L = integral sqrt(r**2 + r'(t)**2) dt; space curve L = integral \|r'(t)\| dt |
| Curvature and torsion | kappa = \|r' x r''\|/\|r'\|**3; plane graph kappa = \|f''\|/(1 + f'**2)**(3/2); torsion tau = (r' . (r'' x r'''))/\|r' x r''\|**2 |
| Total curvature (Fenchel) | integral kappa ds >= 2*pi for closed space curves, = 2*pi for plane convex curves; Gauss-Bonnet for plane: integral kappa ds = 2*pi*(turning number) |
| Area enclosed by a plane curve | A = (1/2) oint (x dy - y dx) = oint x dy = -oint y dx; polar A = (1/2) integral r**2 dt |
| Shoelace formula | polygon area A = (1/2) \|sum_(i=1..n) (x_i*y_(i+1) - x_(i+1)*y_i)\| (vertices in order, indices mod n) |
| Area of a surface of revolution | about the x-axis S = 2*pi*integral(a..b) f(x)*sqrt(1 + f'(x)**2) dx; parametric S = 2*pi*integral y(t)*sqrt(x'**2 + y'**2) dt |
| Surface area of a graph | S = double integral sqrt(1 + f_x**2 + f_y**2) dx dy; parametric S = double integral \|r_u x r_v\| du dv; implicit F(x, y, z) = 0: S = double integral \|grad F\|/\|F_z\| dx dy |
| Surface area of a sphere and torus (parametric) | sphere \|r_theta x r_phi\| = R**2*sin(theta), S = 4*pi*R**2; torus \|r_u x r_v\| = r*(R + r*cos(u)), S = 4*pi**2*R*r |
| Helicoid and catenoid | helicoid r(u, v) = (u*cos v, u*sin v, c*v): \|r_u x r_v\| = sqrt(u**2 + c**2); catenoid x = c*cosh(v/c): both minimal surfaces (H = 0), local isometry between them |
| Surface area of the cone | lateral S = pi*r*sqrt(r**2 + h**2) = pi*r*l; sector unrolling angle 2*pi*r/l |
| Scalar line integral | integral_C f ds = integral(a..b) f(r(t))*\|r'(t)\| dt, independent of parametrization and orientation |
| Vector line integral (work) | integral_C F . dr = integral(a..b) F(r(t)) . r'(t) dt, changes sign under reversal of orientation |
| Scalar surface integral | double integral_S f dS = double integral_D f(r(u, v))*\|r_u x r_v\| du dv |
| Flux integral | double integral_S F . n dS = double integral_D F(r(u, v)) . (r_u x r_v) du dv (orientation from r_u x r_v) |
| Volume integral | triple integral_V f dV = integral integral integral f(x(u))*\|det(dx/du)\| du |
| Fundamental theorem for line integrals | integral_C grad(phi) . dr = phi(r(b)) - phi(r(a)); closed curves give 0 |
| Conservative field test | F = (P, Q) on a simply connected domain is conservative iff dP/dy = dQ/dx; in R**3 iff curl F = 0; then phi(x, y) = integral(x0..x) P(s, y0) ds + integral(y0..y) Q(x, t) dt |
| Green theorem (circulation form) | oint_(dD) (P dx + Q dy) = double integral_D (dQ/dx - dP/dy) dA (D bounded by a positively oriented piecewise smooth simple closed curve) |
| Green theorem (flux form) | oint_(dD) (P dy - Q dx) = double integral_D (dP/dx + dQ/dy) dA, i.e. oint F . n ds = double integral div F dA |
| Green identities | integral_V (u*laplacian(v) + grad u . grad v) dV = oint_(dV) u*(dv/dn) dS; integral_V (u*laplacian(v) - v*laplacian(u)) dV = oint_(dV) (u*dv/dn - v*du/dn) dS |
| Stokes theorem | oint_(dS) F . dr = double integral_S (curl F) . n dS (oriented compatibly: right-hand rule) |
| Gauss divergence theorem | oint_(dV) F . n dS = triple integral_V div F dV (outward normal, V bounded with piecewise smooth boundary) |
| Generalized Stokes theorem | integral_(dM) omega = integral_M d(omega) (oriented compact manifold M with boundary, omega smooth (n-1)-form) |
| Kelvin-Stokes, Gauss, Green as special cases | k = 1 (n = 2, 3): Stokes/Green; k = 2: divergence theorem; k = 0: fundamental theorem of calculus |
| Cauchy-Riemann links | f = u + i*v analytic iff u_x = v_y, u_y = -v_x; then oint f dz = oint (u dx - v dy) + i*oint (v dx + u dy) = 0 by Green's theorem on simply connected domains |
| Cauchy theorem from Green | oint f dz = 2*i * double integral (df/dz_bar) dA (Pompeiu formula form), zero for analytic f (df/dz_bar = 0) |
| Complex line integral | integral_C f(z) dz = integral(a..b) f(gamma(t))*gamma'(t) dt; oint_(\|z - a\| = r) (z - a)**n dz = 2*pi*i if n = -1, else 0 (integer n) |
| Divergence and curl in curvilinear coordinates | cylindrical div F = (1/r) d(r*F_r)/dr + (1/r) dF_t/dt + dF_z/dz; spherical div F = (1/r**2) d(r**2*F_r)/dr + (1/(r*sin(theta))) d(sin(theta)*F_theta)/dtheta + (1/(r*sin(theta))) dF_phi/dphi |
| Flux of the radial field through a sphere | oint r_hat/r**2 . n dS = 4*pi (solid angle of the full sphere); flux through any closed surface enclosing the origin is 4*pi, and 0 if the origin is outside |
| Flux of position vector | oint_(dV) r . n dS = 3*Vol(V) (divergence 3); circulation of F = (-y, x)/2 around a plane curve = area enclosed |
| Circulation of a rigid rotation | F = omega x r: curl F = 2*omega, circulation around a loop of area A with normal n is 2*omega.n*A |
| Flux of a constant field | oint F . n dS = 0 over closed surfaces for constant F (div F = 0); flux through a flat surface of area A with normal n is F . n * A |
| Helmholtz decomposition | F = -grad(phi) + curl(A) with phi = (1/(4*pi)) integral div F(r')/\|r - r'\| dV', A = (1/(4*pi)) integral curl F(r')/\|r - r'\| dV' (F decaying at infinity) |
| Solid angle | Omega = double integral_S (r . n)/\|r\|**3 dS; for a cone of half-angle a: 2*pi*(1 - cos(a)); full sphere 4*pi; a small disk of area A at distance d on axis: A/d**2; a rectangle a x b at height h over its corner: atan(a*b/(h*sqrt(a**2 + b**2 + h**2))) |
| Gauss-Bonnet theorem | integral_M K dA + integral_(dM) k_g ds = 2*pi*chi(M); for closed surfaces integral K dA = 2*pi*chi (sphere 4*pi, torus 0) |
| Gaussian curvature of standard surfaces | sphere K = 1/R**2; cylinder 0; torus K = cos(u)/(r*(R + r*cos(u))); pseudosphere K = -1/a**2; hyperboloid of one sheet K < 0 |
| Coarea formula | integral_(R**n) f \|grad u\| dx = integral_R (integral_(u = t) f dH**(n-1)) dt (u Lipschitz) |
| Divergence theorem for a ball | integral_(B_r) laplacian(u) dV = oint_(S_r) du/dn dS; d/dr (mean value of u on S_r) = (1/(S_(n-1) r**(n-1))) integral_(B_r) laplacian(u) dV |

Numerical Integration - Quadrature Rules, Nodes, Weights and Error Terms (extension):

| expression | result |
|---|---|
| **Newton-Cotes rules (h = (b - a)/n) with error terms** | |
| Rectangle / left-right rule | integral(a..b) f ~ h*sum_(i=0..n-1) f(a + i*h); error (b - a)*h*f'(xi)/2 (first order) |
| Midpoint rule | M = h*sum_(i=0..n-1) f(a + (i + 1/2)*h); integral - M = (b - a)*h**2*f''(xi)/24 |
| Trapezoid rule | T = h*(f_0/2 + f_1 + ... + f_(n-1) + f_n/2); integral - T = -(b - a)*h**2*f''(xi)/12 |
| Simpson rule (n even) | S = (h/3)*(f_0 + 4*f_1 + 2*f_2 + 4*f_3 + ... + 4*f_(n-1) + f_n); integral - S = -(b - a)*h**4*f''''(xi)/180 |
| Simpson 3/8 rule | (3*h/8)*(f_0 + 3*f_1 + 3*f_2 + f_3) on [a, a + 3h]; error -(3/80)*h**5*f''''(xi) |
| Boole rule | (2*h/45)*(7*f_0 + 32*f_1 + 12*f_2 + 32*f_3 + 7*f_4) on [a, a + 4h]; error -(8/945)*h**7*f**(6)(xi) |
| Newton-Cotes closed rules, weights | n = 1: 1/2, 1/2; n = 2: 1/6, 4/6, 1/6; n = 3: 1/8, 3/8, 3/8, 1/8; n = 4: 7/90, 32/90, 12/90, 32/90, 7/90; n = 5: 19/288, 75/288, 50/288, 50/288, 75/288, 19/288 (times b - a) |
| Newton-Cotes degree of exactness | closed rule with n + 1 points is exact for degree n (n odd) or n + 1 (n even); weights have mixed signs for n >= 8 (unstable) |
| Newton-Cotes open rules | midpoint: integral(x0..x2) f = 2*h*f_1 + h**3*f''(xi)/3; two-point: integral(x0..x3) f = (3*h/2)*(f_1 + f_2) + (3/4)*h**3*f''(xi); Milne: integral(x0..x4) f = (4*h/3)*(2*f_1 - f_2 + 2*f_3) + (14/45)*h**5*f''''(xi) |
| Composite trapezoid error (Euler-Maclaurin) | T_h - integral = sum_(k=1..m) B_(2k)*h**(2k)/(2k)! * (f**(2k-1)(b) - f**(2k-1)(a)) + R_m, B_2 = 1/6, B_4 = -1/30, B_6 = 1/42 |
| Euler-Maclaurin formula | sum_(i=a..b) f(i) = integral(a..b) f dx + (f(a) + f(b))/2 + sum_(k=1..m) B_(2k)/(2k)! * (f**(2k-1)(b) - f**(2k-1)(a)) + R_m, with \|R_m\| <= (2*zeta(2m)/(2*pi)**(2m)) * integral(a..b) \|f**(2m)(x)\| dx |
| Trapezoid for periodic functions | if f is analytic and periodic then T_n converges geometrically: error = O(e**(-a*n)) in a strip of half-width a; for f in C**k periodic: O(n**(-k-1)) |
| Trapezoid on the real line for analytic f | integral(-inf..inf) f dx - h*sum_(n) f(n*h) = O(e**(-2*pi*d/h)) for f analytic and integrable in the strip \|Im z\| < d |
| Richardson extrapolation | if A(h) = A + c_1*h**p + c_2*h**(2p) + ... then (2**p*A(h/2) - A(h))/(2**p - 1) = A + O(h**(2p)) (p the order of the leading error) |
| Romberg integration | R(k, 0) = trapezoid with 2**k panels; R(k, m) = (4**m*R(k, m-1) - R(k-1, m-1))/(4**m - 1); R(k, 1) = Simpson, R(k, 2) = Boole; error O(h**(2m+2)) |
| Aitken delta-squared / Bulirsch-Stoer | extrapolation in h**2 (or h) from sequence A(h_i) by rational or polynomial extrapolation to h = 0 |
| Adaptive Simpson | accept the interval if \|S(a, c) + S(c, b) - S(a, b)\| <= 15*eps; error estimate (S_2 - S_1)/15 gives Richardson-improved value S_2 + (S_2 - S_1)/15 |
| Adaptive Gauss-Kronrod | error estimate \|G_n - K_(2n+1)\|, bisect the interval with the largest error until total error < tolerance (QUADPACK qags with epsilon-algorithm extrapolation) |
| **Gauss-Legendre rule: nodes x_i (roots of P_n), weights w_i = 2/((1 - x_i**2)*P_n'(x_i)**2) on [-1, 1]** | |
| Gauss-Legendre n = 1 | node 0, weight 2 (midpoint rule); exact to degree 1 |
| Gauss-Legendre n = 2 | nodes +-1/sqrt(3) = +-0.5773502692, weights 1, 1; exact to degree 3 |
| Gauss-Legendre n = 3 | nodes 0, +-sqrt(3/5) = +-0.7745966692, weights 8/9, 5/9; exact to degree 5 |
| Gauss-Legendre n = 4 | nodes +-0.3399810436, +-0.8611363116, weights 0.6521451549, 0.3478548451 (= (18 +- sqrt(30))/36); exact to degree 7 |
| Gauss-Legendre n = 5 | nodes 0, +-0.5384693101, +-0.9061798459, weights 0.5688888889 (= 128/225), 0.4786286705, 0.2369268851; exact to degree 9 |
| Gauss-Legendre error | integral - G_n = (b - a)**(2n+1)*(n!)**4/((2n + 1)*((2n)!)**3) * f**(2n)(xi); general interval x = (a + b)/2 + (b - a)*t/2, weights scale by (b - a)/2 |
| Check: Gauss-Legendre n = 3, integral x**4 over [-1, 1] | 2/5 (exact: rule integrates x**4 exactly, 4 <= 5) |
| Check: Gauss-Legendre n = 4, integral x**6 over [-1, 1] | 2/7 (exact since 6 <= 7) |
| Check: Gauss-Legendre n = 5, integral x**8 over [-1, 1] | 2/9 (exact since 8 <= 9) |
| Gauss-Chebyshev (first kind) | integral(-1..1) f(x)/sqrt(1 - x**2) dx ~ (pi/n)*sum_(k=1..n) f(cos((2k - 1)*pi/(2n))); error pi*f**(2n)(xi)/(2**(2n-1)*(2n)!) |
| Gauss-Chebyshev (second kind) | integral(-1..1) f(x)*sqrt(1 - x**2) dx ~ (pi/(n + 1))*sum_(k=1..n) sin(k*pi/(n + 1))**2*f(cos(k*pi/(n + 1))) |
| Gauss-Jacobi | integral(-1..1) (1 - x)**a*(1 + x)**b*f(x) dx ~ sum w_i*f(x_i), x_i roots of P_n^(a, b); handles endpoint singularities of algebraic type (a, b > -1) |
| Gauss-Laguerre | integral(0..inf) e**(-x)*x**a*f(x) dx ~ sum w_i*f(x_i), x_i roots of L_n^(a); n = 2: nodes 2 - sqrt(2), 2 + sqrt(2), weights (2 + sqrt(2))/4, (2 - sqrt(2))/4 |
| Gauss-Laguerre n = 3 | nodes 0.4157745568, 2.2942803603, 6.2899450829; weights 0.7110930099, 0.2785177336, 0.0103892565 (a = 0) |
| Gauss-Hermite | integral(-inf..inf) e**(-x**2)*f(x) dx ~ sum w_i*f(x_i), x_i roots of H_n; n = 2: +-1/sqrt(2), weights sqrt(pi)/2; n = 3: 0, +-sqrt(3/2), weights 2*sqrt(pi)/3, sqrt(pi)/6; n = 4: +-0.5246476233, +-1.6506801239, weights 0.8049140900, 0.0813128354 |
| Gauss-Hermite (probabilists) | integral f(x)*e**(-x**2/2) dx/sqrt(2*pi) ~ sum w_i*f(x_i) with He_n roots; n = 2: +-1, weights 1/2; n = 3: 0, +-sqrt(3), weights 2/3, 1/6 |
| Check: Gauss-Hermite n = 3, integral x**4*e**(-x**2) = 3*sqrt(pi)/4 | 3*sqrt(pi)/4 (exact since 4 <= 5) |
| Check: Gauss-Laguerre n = 2, integral x**3*e**(-x) = 6 | 6 (exact since 3 <= 3) |
| Check: Gauss-Laguerre n = 3, integral x**5*e**(-x) = 120 | 120 (exact since 5 <= 5) |
| Gauss-Lobatto (endpoints included) | n points exact to degree 2n - 3; n = 3: nodes -1, 0, 1, weights 1/3, 4/3, 1/3 (Simpson); n = 4: +-1, +-1/sqrt(5), weights 1/6, 5/6; n = 5: 0, +-sqrt(3/7), +-1, weights 32/45, 49/90, 1/10 |
| Gauss-Radau (one endpoint) | n points exact to degree 2n - 2; n = 2 (endpoint -1): nodes -1, 1/3, weights 1/2, 3/2; n = 3: nodes -1, (1 - sqrt(6))/5, (1 + sqrt(6))/5, weights 2/9, (16 + sqrt(6))/18, (16 - sqrt(6))/18 |
| Check: Gauss-Radau n = 2 exact for x**2 on [-1, 1] | 2/3 (exact since 2 <= 2) |
| Check: Gauss-Lobatto n = 4 exact for x**4 | 2/5 (exact since 4 <= 5) |
| Gauss-Kronrod G7-K15 | 15-point Kronrod rule (nodes 0, +-0.2077849550, +-0.4058451514, +-0.5860872355, +-0.7415311856, +-0.8648644234, +-0.9491079123, +-0.9914553711) reuses the 7 Gauss nodes; the Gauss-Kronrod difference estimates the error |
| Gauss-Kronrod G3-K7 | K7 nodes 0, +-0.4342437493, +-0.7745966692, +-0.9604912687, weights 0.4509165387, 0.4013974148, 0.2684880899, 0.1046562260; the 3-point Gauss rule (nodes 0, +-0.7745966692) is embedded |
| Check: Kronrod K7 integrates x**10 over [-1, 1] exactly | 2/11 (degree of exactness is at least 3n + 1 = 10 for n = 3, in fact 3n + 2 = 11 for odd n) |
| Gauss-Kronrod degree of exactness | K_(2n+1) is exact to degree 3n + 1 (n even) or 3n + 2 (n odd) |
| Patterson nested rules | sequence of nested Gauss-Kronrod-type extensions with 1, 3, 7, 15, 31, 63, 127, 255 points; the 255-point rule is exact for degree 383; each step reuses all previous nodes |
| Clenshaw-Curtis rule | nodes x_k = cos(k*pi/n), k = 0..n; weights from the discrete cosine expansion w_k = (c_k/n)*(1 - sum_(j=1..floor(n/2)) b_j*cos(2*j*k*pi/n)/(4*j**2 - 1)) with b_j = 1 (j = n/2), 2 otherwise, c_k = 1 (k = 0, n), 2 otherwise; exact to degree n; n = 2: weights 1/3, 4/3, 1/3 |
| Clenshaw-Curtis vs Gauss | for analytic f the error is comparable to Gauss-Legendre with about half the points (Trefethen); nested under n -> 2n; FFT-computable in O(n log n) |
| Fejer rules | first rule: nodes x_k = cos((2k - 1)*pi/(2n)), weights w_k = (2/n)*(1 - 2*sum_(j=1..floor(n/2)) cos(j*(2k - 1)*pi/n)/(4*j**2 - 1)); second rule: nodes cos(k*pi/n), k = 1..n-1 (interior of Clenshaw-Curtis); all weights positive |
| Check: Clenshaw-Curtis n = 4 exact for x**4 | 2/5 (weights 1/15, 8/15, 4/5, 8/15, 1/15 at nodes 1, cos(pi/4), 0, -cos(pi/4), -1) |
| Double-exponential (tanh-sinh) | x = tanh((pi/2)*sinh(t)), dx/dt = (pi/2)*cosh(t)/cosh((pi/2)*sinh(t))**2; integral(-1..1) f dx = h*sum_k w_k*f(x_k) with doubly exponential decay of weights: error O(e**(-c*n/ln n)); handles endpoint singularities |
| Exp-sinh and sinh-sinh | [0, inf): x = exp((pi/2)*sinh(t)); (-inf, inf): x = sinh((pi/2)*sinh(t)); Gauss-type convergence for integrands analytic in the interior and algebraic/exponential decay |
| IMT / variable transformation | x = phi(t) = integral_0^t exp(-1/(s(1-s))) ds / const makes all endpoint derivatives vanish, giving fast trapezoid convergence for integrands with endpoint singularities |
| Gauss quadrature via eigenvalues (Golub-Welsch) | nodes are the eigenvalues of the Jacobi matrix with diagonal a_k and off-diagonal sqrt(b_k) from the three-term recurrence p_(k+1) = (x - a_k)*p_k - b_k*p_(k-1); weights w_i = mu_0*v_(i1)**2 (first component of the normalized eigenvector) |
| Modified moments / Stieltjes procedure | recurrence coefficients of orthogonal polynomials for a weight w follow from discretized Stieltjes or Chebyshev algorithm; Gautschi software for non-classical weights |
| **Oscillatory, singular, multidimensional and stochastic quadrature** | |
| Filon quadrature | integral(a..b) f(x)*cos(w*x) dx with f replaced by a piecewise quadratic interpolant on 2n panels: h*(alpha*(f_b*sin(w*b) - f_a*sin(w*a)) + beta*C_even + gamma*C_odd), theta = w*h, alpha = (theta**2 + theta*sin(theta)*cos(theta) - 2*sin(theta)**2)/theta**3, beta = 2*(theta*(1 + cos(theta)**2) - 2*sin(theta)*cos(theta))/theta**3, gamma = 4*(sin(theta) - theta*cos(theta))/theta**3 |
| Filon limit theta -> 0 | alpha -> 0, beta -> 2/3, gamma -> 4/3 (Simpson weights), so Filon reduces to Simpson for small w*h |
| Levin collocation | integral f(x)*e**(i*w*x) dx = [p(x)*e**(i*w*x)] with p solving p' + i*w*g'*p = f by collocation; error decreases as w grows (cost independent of frequency) |
| Levin-type and steepest descent | for integral f(x)*e**(i*w*g(x)) dx, deformation into the complex plane gives O(w**(-1/2)) stationary-point contributions and O(w**(-k)) endpoint contributions; Filon-Clenshaw-Curtis combines exactness for the oscillator with CC nodes |
| Method of stationary phase | integral f(x)*e**(i*w*g(x)) dx ~ sqrt(2*pi/(w*\|g''(x0)\|))*f(x0)*e**(i*w*g(x0) + i*pi*sign(g''(x0))/4) (w -> inf, g'(x0) = 0) |
| Laplace method | integral e**(-w*h(x)) f(x) dx ~ f(x0)*e**(-w*h(x0))*sqrt(2*pi/(w*h''(x0))) (h has a unique interior minimum at x0, h''(x0) > 0, w -> inf) |
| Watson lemma | integral(0..inf) e**(-w*t)*t**(a-1)*f(t) dt ~ sum_(n>=0) f**(n)(0)*Gamma(a + n)/(n!*w**(a + n)) (w -> inf, a > 0) |
| Endpoint singularities by substitution | for f(x) = x**a*g(x) on [0, 1] use x = t**(1/(a+1)) (or Gauss-Jacobi); for logarithmic singularities use x = t**m with m large or product integration |
| Duffy transformation | singularity at the corner of a triangle is removed by (x, y) = (u, u*v) with Jacobian u; for 1/\|x\| kernels in 2D: integral over the triangle 0 <= y <= x <= 1 of g(x, y)/sqrt(x**2 + y**2) dy dx = integral(0..1) integral(0..1) g(u, u*v)/sqrt(1 + v**2) du dv |
| Cauchy principal value quadrature | PV integral f(x)/(x - c) dx via subtraction: integral (f(x) - f(c))/(x - c) dx + f(c)*ln((b - c)/(c - a)); Gauss-Chebyshev with the weight 1/sqrt(1 - x**2) handles PV of Chebyshev-weighted integrals exactly (Hunter, Gauss-Kronrod-Patterson for PV) |
| Hadamard finite part quadrature | f.p. integral f(x)/(x - c)**2 dx by differentiating the PV rule (Kutt, Hunter) or product integration with splines |
| Product integration | integral w(x)*f(x) dx ~ sum w_i*f(x_i) with weights from exact integration of the interpolation polynomial against w (singular w, oscillatory w) |
| Tensor-product rule | Q_d(f) = (Q_1 x ... x Q_1)(f) uses n**d points; error O(n**(-r)) per direction but cost exponential in d (curse of dimensionality) |
| Smolyak sparse grid | A(q, d) = sum_(q-d+1 <= \|i\| <= q) (-1)**(q - \|i\|)*binom(d - 1, q - \|i\|)*(Q_(i_1) x ... x Q_(i_d)); N = O(2**q*q**(d-1)) points; error O(N**(-r)*(log N)**((d-1)*(r+1))) for mixed smoothness r |
| Cubature (Gauss product / Stroud / Genz-Malik) | degree-m exact formulas on the simplex, cube, ball and sphere with positive weights; Genz-Malik degree-7 rule uses 2**d + 2*d**2 + 2*d + 1 points |
| Lebedev quadrature on the sphere | octahedral-symmetry rules with N points exact for spherical harmonics up to degree L (e.g. 26 points to L = 7, 302 points to L = 29) |
| Spherical designs | a spherical t-design is a point set with (1/N) sum f(x_i) = (1/S) integral f dS for all polynomials of degree <= t (icosahedron vertices form a 5-design on S**2) |
| Monte Carlo integration | I ~ (V/N) sum f(x_i), x_i uniform in a region of volume V; unbiased, standard error sigma_f*V/sqrt(N), independent of dimension (central limit theorem) |
| Quasi-Monte Carlo | Koksma-Hlawka inequality \|I - (1/N) sum f(x_i)\| <= V_HK(f)*D*_N(x_1, ..., x_N); low-discrepancy sequences (Halton, Sobol, Faure, Niederreiter) have D*_N = O((log N)**d/N) |
| Discrepancy of van der Corput | N*D*_N <= ln(N)/(3*ln(2)) + 1 for the base-2 van der Corput sequence; radical inverse phi_b(n) = sum_k d_k*b**(-k-1) for n = sum_k d_k*b**k |
| Halton and Sobol sequences | Halton uses distinct prime bases (2, 3, 5, ...) per coordinate; Sobol uses base 2 with direction numbers from primitive polynomials; both extensible, Sobol satisfies property A/A' in low dimension |
| Randomized QMC | random shifts (Cranley-Patterson), digital shifts and Owen scrambling give unbiased estimators with error variance O(N**(-3)*(log N)**(d-1)) for smooth f (Owen) |
| Rank-1 lattice rule | Q(f) = (1/N) sum_(k=0..N-1) f(frac(k*z/N)), z in Z**d generating vector; Korobov z = (1, a, a**2, ...) mod N; worst-case error in the Korobov space of smoothness alpha: O(N**(-alpha/2 + eps)); component-by-component (CBC) construction |
| Importance sampling | I = integral f(x)*p(x) dx = E_q[f(X)*p(X)/q(X)] with X ~ q; optimal q* proportional to \|f\|*p with variance zero for f >= 0 (needs the answer); weights w = p/q, effective sample size (sum w)**2/(sum w**2) |
| Control variates | I ~ (1/N) sum (f(x_i) - c*(g(x_i) - E g)), optimal c = Cov(f, g)/Var(g), variance reduced by the factor 1 - rho(f, g)**2 |
| Antithetic variates | (1/(2N)) sum (f(x_i) + f(1 - x_i)) has variance (1 + rho)*Var(f)/(2N), rho = Corr(f(U), f(1 - U)) <= 0 for monotone f |
| Stratified sampling | split the domain into K strata with probabilities p_k, sample n_k points each: variance sum p_k**2*sigma_k**2/n_k, minimized by n_k proportional to p_k*sigma_k (Neyman allocation); never worse than plain MC |
| Latin hypercube sampling | one sample per stratum in every coordinate; Var(LHS) <= (N/(N - 1))*Var(plain MC) (Owen) and the additive part of f is integrated with variance o(1/N) |
| Multilevel Monte Carlo | E[P_L] = E[P_0] + sum_(l=1..L) E[P_l - P_(l-1)]; with level variances V_l ~ 2**(-b*l) and cost C_l ~ 2**(c*l), total cost O(eps**(-2)) when b > c (Giles) |
| Markov chain Monte Carlo | Metropolis-Hastings accepts a proposal x' ~ q(x'\|x) with probability min(1, pi(x')*q(x\|x')/(pi(x)*q(x'\|x))); estimator variance sigma**2*tau_int/N with tau_int the integrated autocorrelation time |
| Nested sampling and bridge sampling | evidence Z = integral L(theta)*pi(theta) dtheta = integral(0..1) L(X) dX with X the prior mass above a likelihood level; bridge sampling Z_1/Z_0 = E_(p_0)[alpha*q_1]/E_(p_1)[alpha*q_0] for any weight function alpha (unnormalized densities q_i, normalized p_i) |
| Spectral integration | integral(-1..1) f dx = sum_k a_k*I_k with Chebyshev coefficients f = sum a_k*T_k and I_k = 0 (k odd), 2/(1 - k**2) (k even); integral of T_k over [-1,1]: (1 + (-1)**k)/(1 - k**2) |
| Chebyshev antiderivative | integral T_n dx = T_(n+1)/(2*(n + 1)) - T_(n-1)/(2*(n - 1)) (n >= 2), integral T_0 dx = T_1, integral T_1 dx = T_2/4 + C (spectral integration matrix) |
| Interpolatory error constant | for polynomial interpolation at the Chebyshev-Lobatto points, \|f - p_n\|_inf <= (2/pi*ln(n) + 1)*dist(f, P_n); quadrature error <= 4*dist(f, P_(n)) when weights are positive |
| Bernstein-ellipse convergence | for f analytic in the ellipse E_rho (foci +-1, semi-axes sum rho) with \|f\| <= M, Gauss and Clenshaw-Curtis errors are O(M*rho**(-2n)) and O(M*rho**(-n)) respectively |

Measure-Theoretic, Generalized and Stochastic Integrals (extension):

| expression | result |
|---|---|
| **Riemann, Darboux, Stieltjes, Lebesgue and generalized integrals** | |
| Riemann integral | f is Riemann integrable on [a, b] iff for every eps there is a partition P with U(f, P) - L(f, P) < eps iff f is bounded and its discontinuity set has Lebesgue measure zero (Lebesgue criterion) |
| Darboux sums | L(f, P) = sum m_i*(x_i - x_(i-1)), U(f, P) = sum M_i*(x_i - x_(i-1)); lower integral = sup_P L, upper integral = inf_P U; integrable iff equal |
| Riemann-Stieltjes integral | integral f dg = lim sum f(t_i)*(g(x_i) - g(x_(i-1))); exists for f continuous and g of bounded variation; = integral f*g' dx if g is C1; integration by parts integral f dg + integral g df = f*g\|_a^b |
| Riemann-Stieltjes with a step function | if g = sum c_k*H(x - a_k) then integral f dg = sum c_k*f(a_k) (f continuous at a_k); with g = floor: integral(0..n) f d(floor x) = sum_(k=1..n) f(k) |
| Lebesgue integral (simple functions) | integral s dmu = sum a_k*mu(A_k) for s = sum a_k*1_(A_k) >= 0; integral f dmu = sup over simple 0 <= s <= f; integral f = integral f+ - integral f- when one is finite |
| Lebesgue vs Riemann | every Riemann integrable function is Lebesgue integrable with the same value; the Dirichlet function 1_Q is Lebesgue integrable (integral 0) but not Riemann integrable |
| Monotone convergence theorem | 0 <= f_n increasing to f pointwise a.e. implies integral f_n dmu increases to integral f dmu |
| Fatou lemma | for f_n >= 0: integral liminf f_n dmu <= liminf integral f_n dmu; reverse Fatou with an integrable dominator: limsup integral f_n <= integral limsup f_n |
| Dominated convergence theorem | f_n -> f a.e. and \|f_n\| <= g with integral g < inf implies integral f_n -> integral f and integral \|f_n - f\| -> 0 |
| Vitali convergence theorem | f_n -> f a.e. with (f_n) uniformly integrable and tight implies f_n -> f in L1; equivalent to uniform integrability on finite measure spaces |
| Scheffe lemma | f_n -> f a.e., f_n, f >= 0 with integral f_n -> integral f < inf implies f_n -> f in L1 (convergent densities converge in total variation) |
| Fubini-Tonelli | see multiple integrals; Tonelli for f >= 0 measurable w.r.t. product sigma-algebra, Fubini for f in L1(mu x nu) |
| Radon-Nikodym theorem | if nu << mu (both sigma-finite) there is f >= 0 with nu(A) = integral_A f dmu; f = dnu/dmu; chain rule dnu/dlambda = (dnu/dmu)*(dmu/dlambda); change of measure E_nu[X] = E_mu[X*dnu/dmu] |
| Lebesgue decomposition | every sigma-finite nu decomposes uniquely as nu = nu_a + nu_s with nu_a << mu and nu_s perpendicular to mu |
| Change of variables for pushforward measures | integral g d(T_# mu) = integral g(T(x)) dmu(x); for T a diffeomorphism of R**n: T_# (f dx) has density f(T**(-1)(y))*\|det D(T**(-1))(y)\| |
| Layer-cake representation | integral f dmu = integral(0..inf) mu({f > t}) dt (f >= 0); E[X] = integral(0..inf) P(X > t) dt; integral f**p = p*integral(0..inf) t**(p-1)*mu({f > t}) dt |
| Integration by parts in measure form | for right-continuous BV functions F, G: F(b)*G(b) - F(a)*G(a) = integral_((a,b]) F(t-) dG(t) + integral_((a,b]) G(t) dF(t); for continuous F or G this is the usual formula |
| Bochner integral | for f: X -> B (Banach) strongly measurable, f is Bochner integrable iff integral \|f\| dmu < inf; integral f dmu = lim integral s_n dmu for simple s_n with \|s_n\| <= 2\|f\|; \|integral f\| <= integral \|f\|; bounded operators commute with the integral |
| Pettis integral | f is Pettis integrable if x*(f) is integrable for all x* in the dual and there is x_E with x*(x_E) = integral_E x*(f) dmu; weaker than Bochner, equal for separable Banach spaces when integral \|f\| < inf |
| Henstock-Kurzweil (gauge) integral | f is HK-integrable on [a, b] with value I if for every eps there is a gauge delta(t) > 0 such that \|sum f(t_i)*(x_i - x_(i-1)) - I\| < eps for all delta-fine tagged partitions; every derivative F' is HK-integrable with integral F'\|_a^b = F(b) - F(a) |
| Henstock-Kurzweil vs Lebesgue | f is Lebesgue integrable iff f and \|f\| are HK integrable; the improper Dirichlet integral of sin(x)/x on [0, inf) is HK-integrable but not Lebesgue integrable |
| Daniell integral | start with a vector lattice L of functions and a positive linear functional I on L with I(f_n) -> 0 whenever f_n decreases to 0; extend to the Daniell-integrable class by monotone limits; equivalent to Lebesgue integration w.r.t. the induced measure (Stone-Daniell) |
| Riesz-Markov-Kakutani | every positive linear functional on C_c(X) (X locally compact Hausdorff) is integral f dmu for a unique regular Borel measure mu |
| Choquet integral | integral f dc = integral(0..inf) c({f > t}) dt for a monotone set function (capacity) c; coincides with Lebesgue integral when c is additive; comonotone additive |
| Sugeno integral | integral f d mu = sup_(t in [0, 1]) min(t, mu({f >= t})) for fuzzy measure mu (non-additive, max-min analogue of the Lebesgue integral) |
| Kolmogorov extension theorem | consistent finite-dimensional distributions on a Polish space define a unique probability measure on the product space (basis for the existence of stochastic processes) |
| Lp spaces and integration norms | \|f\|_p = (integral \|f\|**p dmu)**(1/p) (1 <= p < inf), \|f\|_inf = ess sup \|f\|; L**p complete (Riesz-Fischer); simple functions are dense for p < inf |
| Absolute continuity and the fundamental theorem for Lebesgue integrals | F is absolutely continuous on [a, b] iff F(x) = F(a) + integral(a..x) F' dt with F' in L1 (F' exists a.e.) |
| Lebesgue differentiation theorem | for f in L1_loc(R**n): lim_(r->0) (1/\|B_r(x)\|) integral_(B_r(x)) f dy = f(x) for almost every x |
| Egorov and Lusin theorems | Egorov: a.e. convergence on a finite-measure space is uniform off sets of arbitrarily small measure; Lusin: a measurable function is continuous on a closed set of measure > b - a - eps |
| Product measure and Lebesgue measure scaling | lambda_n(A*T) = \|det T\|*lambda_n(A) for linear T; lambda_n(r*A) = r**n*lambda_n(A); Cantor set has Lebesgue measure 0, Hausdorff dimension ln 2/ln 3 |
| Disintegration (conditional measures) | mu(dx, dy) = mu_x(dy)*mu_1(dx) with regular conditional probabilities; E[f(X, Y)] = integral (integral f(x, y) mu_x(dy)) mu_1(dx) |
| Convolution and Young inequality | (f * g)(x) = integral f(x - y)*g(y) dy; \|f * g\|_r <= \|f\|_p*\|g\|_q for 1/p + 1/q = 1 + 1/r (1 <= p, q, r <= inf) |
| **Stochastic integrals and path integrals** | |
| Wiener integral | for deterministic f in L2[0, T]: integral(0..T) f(t) dW_t ~ N(0, integral f**2 dt); Cov(integral f dW, integral g dW) = integral f*g dt |
| Ito integral (definition) | integral(0..T) H_t dW_t = L2-lim sum H_(t_i)*(W_(t_(i+1)) - W_(t_i)) (left endpoint) for adapted H with E integral H**2 dt < inf; martingale with zero mean |
| Ito isometry | E[(integral(0..T) H_t dW_t)**2] = E[integral(0..T) H_t**2 dt]; polarized: E[integral H dW * integral K dW] = E[integral H*K dt] |
| Ito integral of W dW | integral(0..T) W_t dW_t = (W_T**2 - T)/2 (note the Ito correction -T/2 relative to the Newton-Leibniz value W_T**2/2) |
| Ito integral of W**2 dW and t dW | integral(0..T) W_t**2 dW_t = W_T**3/3 - integral(0..T) W_t dt; integral(0..T) t dW_t = T*W_T - integral(0..T) W_t dt |
| Quadratic variation | [W, W]_t = t, [W, t] = 0, [t, t] = 0 (multiplication table dW*dW = dt, dW*dt = 0, dt*dt = 0); [X, X]_t = integral sigma**2 ds for dX = mu dt + sigma dW |
| Ito formula | for dX = mu dt + sigma dW and f in C**(1,2): df(t, X) = (f_t + mu*f_x + sigma**2*f_xx/2) dt + sigma*f_x dW; multi-dimensional: df = f_t dt + grad f . dX + (1/2) sum (sigma sigma^T)_ij f_(x_i x_j) dt |
| Ito formula for geometric Brownian motion | dS = mu*S dt + sigma*S dW gives S_t = S_0*exp((mu - sigma**2/2)*t + sigma*W_t); E[S_t] = S_0*e**(mu*t); ln S_t ~ N(ln S_0 + (mu - sigma**2/2)*t, sigma**2*t) |
| Stratonovich integral | integral H o dW = lim sum (H_(t_i) + H_(t_(i+1)))/2 * (W_(t_(i+1)) - W_(t_i)) = integral H dW + (1/2)*[H, W]; integral W o dW = W_T**2/2 (ordinary calculus rules hold) |
| Ito-Stratonovich conversion | for dX = sigma(X) o dW the Ito equation is dX = (1/2)*sigma*sigma' dt + sigma dW; for time-dependent noise integrals add the covariation term (1/2) d[sigma(X), W] |
| Malliavin integration by parts | E[<DF, h>] = E[F*integral h dW]; Clark-Ocone formula F = E[F] + integral E[D_t F \| F_t] dW_t |
| Wiener chaos expansion | F in L2(Omega) = sum_(n>=0) I_n(f_n) with multiple Wiener-Ito integrals I_n and symmetric kernels f_n; I_n(h**(otimes n)) = \|h\|**n*H_n(W(h)/\|h\|) (Hermite polynomials); E[I_n(f)*I_m(g)] = n!*<f, g>*delta_nm |
| Burkholder-Davis-Gundy inequality | c_p*E[[M]_T**(p/2)] <= E[sup_(t<=T) \|M_t\|**p] <= C_p*E[[M]_T**(p/2)] for continuous local martingales and p > 0 |
| Girsanov theorem | if Z_t = exp(-integral theta dW - (1/2) integral theta**2 dt) is a martingale then under dQ = Z_T dP the process W_t + integral(0..t) theta ds is a Brownian motion; Novikov condition E[exp((1/2) integral theta**2)] < inf |
| Martingale representation | every square-integrable martingale of the Brownian filtration is M_t = M_0 + integral(0..t) H dW for a unique predictable H in L2 |
| Doob-Meyer and Ito integral against semimartingales | X = M + A (local martingale + finite variation); integral H dX = integral H dM + integral H dA for predictable locally bounded H; integration by parts X_t Y_t = X_0 Y_0 + integral X_- dY + integral Y_- dX + [X, Y] |
| Ito integral against Poisson / Levy noise | dX = integral z*N~(dt, dz); Ito formula includes the jump term f(X_- + z) - f(X_-) - f'(X_-)*z with Levy measure nu(dz) |
| Feynman-Kac formula | u(t, x) = E[g(X_T) * exp(integral(t..T) c(X_s) ds) \| X_t = x] solves u_t + mu*u_x + (sigma**2/2)*u_xx + c*u = 0 with u(T, x) = g(x) (dX = mu dt + sigma dW) |
| Feynman-Kac for the heat equation | u_t = (1/2)*u_xx + V(x)*u, u(0, x) = g(x): u(t, x) = E_x[g(W_t)*exp(integral(0..t) V(W_s) ds)] |
| Black-Scholes via Feynman-Kac | V(t, S) = e**(-r*(T - t)) * E^Q[payoff(S_T)] with dS = r*S dt + sigma*S dW^Q; the Black-Scholes PDE V_t + (sigma**2*S**2/2)*V_SS + r*S*V_S - r*V = 0 |
| Feynman path integral (definition) | K(x_b, t_b; x_a, t_a) = integral D[x] exp(i*S[x]/hbar) with S = integral (m*xdot**2/2 - V(x)) dt = lim (m/(2*pi*i*hbar*eps))**(N/2) integral prod dx_k exp((i/hbar) sum eps*(m*((x_(k+1) - x_k)/eps)**2/2 - V)) |
| Free-particle propagator | K(x_b, t; x_a, 0) = sqrt(m/(2*pi*i*hbar*t))*exp(i*m*(x_b - x_a)**2/(2*hbar*t)) (one dimension); in d dimensions power d/2 |
| Harmonic-oscillator propagator (Mehler kernel) | K(x_b, t; x_a, 0) = sqrt(m*omega/(2*pi*i*hbar*sin(omega*t))) * exp(i*m*omega*((x_a**2 + x_b**2)*cos(omega*t) - 2*x_a*x_b)/(2*hbar*sin(omega*t))) |
| Euclidean (imaginary-time) harmonic oscillator kernel | K_E(x_b, x_a; tau) = sqrt(m*omega/(2*pi*hbar*sinh(omega*tau))) * exp(-m*omega*((x_a**2 + x_b**2)*cosh(omega*tau) - 2*x_a*x_b)/(2*hbar*sinh(omega*tau))); trace Z = sum_n e**(-beta*hbar*omega*(n + 1/2)) = 1/(2*sinh(beta*hbar*omega/2)) |
| Gaussian path integral | integral D[x] exp(-(1/2)*<x, A x> + <J, x>) = det(A)**(-1/2)*exp((1/2)*<J, A**(-1) J>) (zeta-regularized determinant); Wick's theorem for correlation functions <x(t)x(s)> = A**(-1)(t, s) |
| Killed Brownian motion in an interval (method of images) | heat kernel p_t(x, y) = (2*pi*t)**(-1/2)*exp(-(x - y)**2/(2*t)); transition density of Brownian motion killed outside [a, b]: sum_n (p_t(x, y + 2*n*(b - a)) - p_t(x, 2*b - y + 2*n*(b - a))) |
| Gaussian measures | mu = N(m, C) on a separable Hilbert space with trace-class covariance C: characteristic functional exp(i<m, h> - <C h, h>/2); Cameron-Martin space = C**(1/2) H; shifts by non-Cameron-Martin elements give mutually singular measures (Feldman-Hajek) |
| Cameron-Martin theorem | for h in the Cameron-Martin space, d mu_h/d mu (x) = exp(<h, x>_(CM) - \|h\|**2_(CM)/2) (Wiener measure shifted by a deterministic path with finite energy) |
| Schilder theorem (large deviations) | P(sqrt(eps)*W in A) ~ exp(-(1/eps)*inf_(phi in A) (1/2) integral phi'**2 dt) as eps -> 0 (rate function = half the Dirichlet energy) |

Integral Inequalities (extension):

| expression | result |
|---|---|
| **Classical integral inequalities (all on a measure space unless stated)** | |
| Cauchy-Schwarz | \|integral f*g dmu\|**2 <= (integral \|f\|**2 dmu)*(integral \|g\|**2 dmu); equality iff f, g linearly dependent a.e. |
| Holder | integral \|f*g\| dmu <= \|f\|_p*\|g\|_q for 1/p + 1/q = 1, 1 <= p, q <= inf; generalized: \|prod f_i\|_r <= prod \|f_i\|_(p_i) for sum 1/p_i = 1/r |
| Minkowski | \|f + g\|_p <= \|f\|_p + \|g\|_p (1 <= p <= inf); reverse for 0 < p < 1 with f, g >= 0; integral Minkowski (integral \|integral F(x, y) dy\|**p dx)**(1/p) <= integral (integral \|F(x, y)\|**p dx)**(1/p) dy |
| Jensen | for convex phi and probability measure: phi(integral f dmu) <= integral phi(f) dmu; for concave reversed; equality iff f is constant a.e. (strictly convex phi) |
| Jensen consequences | AM-GM exp(integral ln f) <= integral f; exp(E[X]) <= E[e**X]; (E\|X\|)**2 <= E[X**2]; ln E[X] >= E[ln X] |
| Lyapunov inequality | (E\|X\|**r)**(1/r) <= (E\|X\|**s)**(1/s) for 0 < r < s (probability measure); log-convexity of s -> ln integral \|f\|**s |
| Chebyshev integral inequality | if f, g are both increasing (or both decreasing) on [a, b]: (1/(b-a))*integral f*g >= ((1/(b-a))*integral f)*((1/(b-a))*integral g); reversed if one increases and the other decreases |
| Chebyshev sum inequality | for a_1 <= ... <= a_n and b_1 <= ... <= b_n: (1/n) sum a_i*b_i >= ((1/n) sum a_i)*((1/n) sum b_i) |
| Markov inequality | mu({\|f\| >= t}) <= (1/t) integral \|f\| dmu (t > 0); Chebyshev: P(\|X - E X\| >= t) <= Var(X)/t**2 |
| Young inequality (products) | a*b <= a**p/p + b**q/q for a, b >= 0, 1/p + 1/q = 1; equality iff a**p = b**q |
| Young inequality (functions, Legendre) | a*b <= integral(0..a) f + integral(0..b) f**(-1) for continuous strictly increasing f with f(0) = 0 (equality iff b = f(a)) |
| Young convolution inequality | \|f * g\|_r <= C*\|f\|_p*\|g\|_q for 1/p + 1/q = 1 + 1/r; sharp constant (Beckner, Brascamp-Lieb) C = (A_p*A_q/A_r)**n with A_p = (p**(1/p)/p'**(1/p'))**(1/2) |
| Hardy inequality | integral(0..inf) (F(x)/x)**p dx <= (p/(p - 1))**p * integral(0..inf) f(x)**p dx for F(x) = integral(0..x) f, p > 1, f >= 0; the constant (p/(p-1))**p is sharp |
| Hardy inequality (derivative form) | integral(0..inf) \|u(x)/x\|**2 dx <= 4 * integral(0..inf) \|u'(x)\|**2 dx for u(0) = 0, u in H1; in R**n: integral \|u\|**2/\|x\|**2 dx <= (4/(n - 2)**2) integral \|grad u\|**2 dx (n >= 3) |
| Hardy-Littlewood-Polya (Schur-Hilbert type) | if K(x, y) >= 0 is symmetric and homogeneous of degree -1 and kappa = integral(0..inf) K(1, t)*t**(-1/p) dt < inf then integral integral f(x)*g(y)*K(x, y) dx dy <= kappa*\|f\|_p*\|g\|_q (1/p + 1/q = 1); K = 1/(x + y) gives kappa = pi/sin(pi/p) (Hilbert's inequality for p = 2) |
| Hilbert inequality | sum_(m,n>=1) a_m*b_n/(m + n) <= pi*(sum a_m**2)**(1/2)*(sum b_n**2)**(1/2); integral version integral integral f(x)*g(y)/(x + y) dx dy <= pi*\|f\|_2*\|g\|_2 (constant pi sharp) |
| Hardy-Littlewood maximal inequality | \|Mf\|_p <= C_(n,p)*\|f\|_p for p > 1 and weak type (1,1): \|{Mf > t}\| <= (3**n/t)*\|f\|_1 |
| Hardy-Littlewood-Sobolev inequality | \|I_a f\|_q <= C*\|f\|_p with 1/q = 1/p - a/n (0 < a < n, 1 < p < q < inf) for the Riesz potential I_a f = integral f(y)/\|x - y\|**(n - a) dy |
| Sobolev inequality | \|u\|_(p*) <= C*\|grad u\|_p for u in W**(1,p)(R**n), 1 <= p < n, p* = n*p/(n - p); sharp (Aubin-Talenti) constant with extremals u = (1 + \|x\|**2)**(-(n-2)/2) for p = 2 |
| Gagliardo-Nirenberg inequality | \|u\|_q <= C*\|grad u\|_p**theta*\|u\|_r**(1 - theta) for 1/q = theta*(1/p - 1/n) + (1 - theta)/r (0 <= theta <= 1) |
| Poincare inequality | \|u - u_Omega\|_(L2(Omega)) <= C_P*\|grad u\|_(L2(Omega)) with u_Omega the mean (Omega bounded connected Lipschitz); sharp constant C_P = 1/sqrt(mu_2) with mu_2 the first nonzero Neumann eigenvalue; interval of length L: C_P = L/pi |
| Poincare-Friedrichs inequality | \|u\|_(L2(Omega)) <= C_F*\|grad u\|_(L2(Omega)) for u in H1_0(Omega), C_F = 1/sqrt(lambda_1) (first Dirichlet eigenvalue); interval of length L: C_F = L/pi |
| Wirtinger inequality | integral(0..2*pi) f**2 <= integral(0..2*pi) f'**2 for 2*pi-periodic f with integral f = 0 (equality for a*cos(x) + b*sin(x)); Dirichlet version integral(0..pi) f**2 <= integral(0..pi) f'**2 for f(0) = f(pi) = 0 |
| Opial inequality | integral(0..h) \|f*f'\| dx <= (h/4)*integral(0..h) f'**2 dx for f absolutely continuous with f(0) = 0 (constant h/4 sharp); with f(0) = f(h) = 0: integral \|f*f'\| <= (h/4)*integral f'**2 as well |
| Hermite-Hadamard inequality | for convex f on [a, b]: f((a + b)/2) <= (1/(b - a))*integral(a..b) f dx <= (f(a) + f(b))/2; reversed for concave f |
| Hermite-Hadamard for example f = e**x | e**((a + b)/2) <= (e**b - e**a)/(b - a) <= (e**a + e**b)/2 (logarithmic mean between the geometric and arithmetic means of e**a, e**b) |
| Jensen-Steffensen inequality | for convex phi and monotone x_1 <= ... <= x_n with weights w_i satisfying 0 <= W_k <= W_n (partial sums): phi(sum w_i*x_i/W_n) <= sum w_i*phi(x_i)/W_n (weights need not be nonnegative) |
| Steffensen inequality | if f decreasing on [a, b] with 0 <= g <= 1 and L = integral g: integral(b-L..b) f <= integral(a..b) f*g <= integral(a..a+L) f |
| Markov-Bernstein inequalities | for a polynomial p of degree n: \|p'\|_inf <= n**2*\|p\|_inf on [-1, 1] (Markov); \|p'(x)\| <= n*\|p\|_inf/sqrt(1 - x**2) (Bernstein); equality for Chebyshev polynomials T_n |
| Gruss inequality | if m <= f <= M and p <= g <= P on [a, b]: \|(1/(b - a))*integral f*g - (1/(b - a))*integral f * (1/(b - a))*integral g\| <= (M - m)*(P - p)/4 (constant 1/4 sharp) |
| Gronwall inequality (differential form) | if u' <= beta(t)*u + alpha(t) then u(t) <= u(a)*exp(integral(a..t) beta) + integral(a..t) alpha(s)*exp(integral(s..t) beta) ds |
| Gronwall inequality (integral form) | if u(t) <= alpha(t) + integral(a..t) beta(s)*u(s) ds with beta >= 0 then u(t) <= alpha(t) + integral(a..t) alpha(s)*beta(s)*exp(integral(s..t) beta) ds; for constant alpha: u(t) <= alpha*exp(integral(a..t) beta); for nondecreasing alpha: u(t) <= alpha(t)*exp(integral(a..t) beta) |
| Bihari-LaSalle inequality | if u(t) <= c + integral(a..t) beta(s)*w(u(s)) ds with w > 0 nondecreasing, then G(u(t)) <= G(c) + integral(a..t) beta with G(r) = integral(r0..r) ds/w(s) |
| Bellman-Gronwall for discrete sums | u_n <= a + sum_(k<n) b_k*u_k implies u_n <= a*prod_(k<n) (1 + b_k) <= a*exp(sum_(k<n) b_k) |
| Minkowski determinant / Brunn-Minkowski | Vol(A + B)**(1/n) >= Vol(A)**(1/n) + Vol(B)**(1/n) for nonempty compact A, B in R**n; Prekopa-Leindler: if h((1-t)x + t*y) >= f(x)**(1-t)*g(y)**t then integral h >= (integral f)**(1-t)*(integral g)**t |
| Logarithmic Sobolev inequality (Gross) | integral f**2 ln(f**2) dgamma - (integral f**2 dgamma) ln(integral f**2 dgamma) <= 2*integral \|grad f\|**2 dgamma for the standard Gaussian measure gamma (dimension-free) |
| Gaussian Poincare inequality | Var_gamma(f) <= integral \|grad f\|**2 dgamma for the standard Gaussian measure; Efron-Stein: Var(f(X_1, ..., X_n)) <= (1/2) sum E[(f - f_i')**2] |
| Pinsker inequality | \|P - Q\|_TV <= sqrt(KL(P \|\| Q)/2); Csiszar-Kullback-Pinsker: integral \|p - q\| <= sqrt(2*KL) |
| Entropy and information inequalities | KL(p \|\| q) = integral p*ln(p/q) >= 0 (Gibbs, from Jensen); data processing KL(Tp \|\| Tq) <= KL(p \|\| q); Shannon entropy power inequality N(X + Y) >= N(X) + N(Y) |
| Bernstein and Chernoff bounds | P(X >= t) <= inf_(s>0) e**(-s*t)*E[e**(s*X)]; Hoeffding: P(S_n - E S_n >= t) <= exp(-2*t**2/sum (b_i - a_i)**2) |
| Bessel and Parseval inequalities | for an orthonormal system e_k: sum \|<f, e_k>\|**2 <= \|f\|**2, equality (Parseval) iff the system is complete |
| Isoperimetric (Wirtinger proof) | for a closed plane curve of length L enclosing area A: L**2 >= 4*pi*A (equality for a circle) |
| Trace and Sobolev trace inequality | \|u\|_(L2(dOmega))**2 <= C*\|u\|_(L2(Omega))*\|u\|_(H1(Omega)) for bounded Lipschitz Omega |
| Agmon inequality | \|u\|_(L_inf)**2 <= C*\|u\|_(L2)*\|u\|_(H1) in one dimension (u in H1(R)) |
| Ladyzhenskaya inequality | \|u\|_(L4(R**2))**2 <= C*\|u\|_(L2)*\|grad u\|_(L2) (2D); \|u\|_(L4(R**3))**4 <= C*\|u\|_(L2)*\|grad u\|_(L2)**3 |
| Hausdorff-Young inequality | \|f^\|_(p') <= \|f\|_p for 1 <= p <= 2 and 1/p + 1/p' = 1 (Fourier transform); sharp constant (Beckner) (p**(1/p)/p'**(1/p'))**(n/2) |
| Plancherel and Parseval for Fourier transform | \|f^\|_2 = \|f\|_2 (unitary normalization); integral f*conj(g) = integral f^*conj(g^) |
| Riesz-Thorin interpolation | if T is bounded L**(p0) -> L**(q0) with norm M0 and L**(p1) -> L**(q1) with norm M1 then T is bounded L**(p_t) -> L**(q_t) with norm <= M0**(1-t)*M1**t, 1/p_t = (1-t)/p0 + t/p1 |
| Marcinkiewicz interpolation | if T is weak-type (p0, q0) and (p1, q1) (sublinear) then T is strong type (p_t, q_t) for 0 < t < 1 (p_t <= q_t) |
| Schur test | integral operator Tf(x) = integral K(x, y) f(y) dy is bounded on L**2 if integral \|K(x, y)\| dy <= A and integral \|K(x, y)\| dx <= B: \|T\| <= sqrt(A*B) |
| Weighted Cauchy-Schwarz example | (integral(0..1) f)**2 <= integral(0..1) f**2; (integral(a..b) f)**2 <= (b - a) integral(a..b) f**2; (integral f*g)**2 <= integral w*f**2 * integral g**2/w for w > 0 |

Integral Representations of Special Functions (extension):

| expression | result |
|---|---|
| **Gamma, Beta, zeta and related (numerically checked rows marked in the expression column)** | |
| integral(0..inf) x**(s-1)*e**(-x) (Euler integral of the second kind, Re(s) > 0) | Gamma(s) |
| integral(0..1) x**(a-1)*(1-x)**(b-1) (Euler integral of the first kind, Re(a), Re(b) > 0) | Gamma(a)*Gamma(b)/Gamma(a + b) |
| integral(0..inf) x**(s-1)/(e**x - 1) (Riemann integral for zeta, Re(s) > 1) | Gamma(s)*zeta(s) |
| integral(0..inf) x**(s-1)/(e**x + 1) (Dirichlet eta, Re(s) > 0) | Gamma(s)*eta(s) |
| integral(0..inf) (1/(1 + x) - e**(-x))/x (Euler constant) | gamma_E |
| integral(0..inf) (e**(-x) - e**(-s*x)) / (1 - e**(-x)) (psi(s) = -gamma_E + integral(0..inf) (e**(-x) - e**(-s*x))/(1 - e**(-x)) dx (Gauss), s = 2.5) | psi(s) + gamma_E |
| integral(0..inf) x*e**(-s*x)/(1 - e**(-x)) (trigamma psi_1(s) = integral(0..inf) x*e**(-s*x)/(1 - e**(-x)) dx) | psi1(s) |
| integral(0..inf) x**(s-1)*e**(-x)*ln(x) (dGamma/ds) | Gamma(s)*psi(s) |
| integral(0..1) (1 - x)**(a-1)*x**(b-1)*ln(x) (dB/db) | Beta(a, b)*(psi(b) - psi(a + b)) |
| integral(0..inf) x**(s-1)/(1 + x)**(s + t) (Beta function, second form) | Gamma(s)*Gamma(t)/Gamma(s + t) |
| integral(0..pi/2) sin(x)**(2*s-1)*cos(x)**(2*t-1) (trigonometric Beta form) | Gamma(s)*Gamma(t)/(2*Gamma(s + t)) |
| integral(-1..1) (1 - x**2)**(s-1) (Re(s) > 0) | sqrt(pi)*Gamma(s)/Gamma(s + 1/2) |
| **Bessel, Airy, error function, elliptic, hypergeometric (checked by quadrature)** | |
| integral(0..pi) cos(n*x - s*sin(x)) (Bessel's integral: J_n(x) = (1/pi) integral(0..pi) cos(n*t - x*sin t) dt, n = 3, x = s = 2.5) | pi*BesselJ(3, s) |
| integral(0..pi) cos(s*cos(x)) (J_0(x) = (1/pi) integral(0..pi) cos(x*cos t) dt, x = s = 2.5) | pi*BesselJ(0, s) |
| integral(0..pi) e**(s*cos(x))*cos(n*x) (modified Bessel I_n(x) = (1/pi) integral(0..pi) e**(x*cos t)*cos(n*t) dt) | pi*BesselI(3, s) |
| integral(0..inf) e**(-s*cosh(x))*cosh(n*x) (K_n(x) = integral(0..inf) e**(-x*cosh t)*cosh(n*t) dt (x > 0)) | BesselK(3, s) |
| integral(-1..1) (1 - x**2)**(n - 1/2)*cos(s*x) (Poisson integral for J_n (n = 3 here), (x/2)**n J_n form) | sqrt(pi)*Gamma(n + 1/2)*(2/s)**n*BesselJ(n, s) |
| integral(0..s) e**(-x**2) (erf(z) = (2/sqrt(pi)) integral(0..z) e**(-t**2) dt) | sqrt(pi)*erf(s)/2 |
| integral(0..1) e**(-s**2*(1 + x**2))/(1 + x**2) (erf(z)**2 = 1 - (4/pi) integral(0..1) e**(-z**2*(1 + t**2))/(1 + t**2) dt (z = s = 2.5)) | (pi/4)*(1 - erf(s)**2) |
| integral(0..pi/2) e**(-s**2/(2*sin(x)**2)) (Craig formula: Q(s) = (1/pi) integral(0..pi/2) e**(-s**2/(2*sin(t)**2)) dt = erfc(s/sqrt(2))/2 (s > 0)) | (pi/2)*erfc(s/sqrt(2)) |
| integral(0..pi/2) 1/sqrt(1 - m*sin(x)**2) (m = 0.4) | K(m) |
| integral(0..pi/2) sqrt(1 - m*sin(x)**2) (m = 0.4) | Ecomp(m) |
| Hankel contour for 1/Gamma | 1/Gamma(s) = (1/(2*pi*i)) * integral_H e**t*t**(-s) dt (H: from -inf below the negative axis, around 0, back to -inf above; entire in s) |
| Binet formula for ln Gamma | ln Gamma(z) = (z - 1/2)*ln(z) - z + ln(2*pi)/2 + 2*integral(0..inf) arctan(t/z)/(e**(2*pi*t) - 1) dt (Re z > 0) |
| Binet first formula | ln Gamma(z) = (z - 1/2)*ln(z) - z + ln(2*pi)/2 + integral(0..inf) (1/2 - 1/t + 1/(e**t - 1))*e**(-z*t)/t dt (Re z > 0) |
| Malmsten / Raabe integrals | integral(0..1) ln Gamma(x) dx = ln(2*pi)/2; integral(a..a+1) ln Gamma(x) dx = a*ln(a) - a + ln(2*pi)/2 (a >= 0, Raabe) |
| Hermite integral for the Hurwitz zeta | zeta(s, a) = a**(-s)/2 + a**(1-s)/(s - 1) + 2*integral(0..inf) sin(s*arctan(t/a))/((a**2 + t**2)**(s/2)*(e**(2*pi*t) - 1)) dt (Re a > 0) |
| Zeta via Mellin transform of theta | pi**(-s/2)*Gamma(s/2)*zeta(s) = 1/(s*(s - 1)) + integral(1..inf) (x**(s/2 - 1) + x**(-s/2 - 1/2))*psi(x) dx with psi(x) = sum_(n>=1) e**(-pi*n**2*x); xi(s) = s*(s - 1)*pi**(-s/2)*Gamma(s/2)*zeta(s)/2 satisfies xi(s) = xi(1 - s) |
| Hurwitz zeta | zeta(s, a) = (1/Gamma(s)) * integral(0..inf) t**(s-1)*e**(-a*t)/(1 - e**(-t)) dt (Re s > 1, Re a > 0) |
| Polygamma | psi**(m)(z) = (-1)**(m+1)*integral(0..inf) t**m*e**(-z*t)/(1 - e**(-t)) dt (m >= 1, Re z > 0) |
| Dirichlet beta and Catalan | beta(s) = (1/Gamma(s)) * integral(0..inf) x**(s-1)*e**(-x)/(1 + e**(-2*x)) dx (Re s > 0); G = beta(2) = integral(0..1) atan(x)/x dx = -integral(0..1) ln(x)/(1 + x**2) dx = 0.9159655942 |
| Lerch transcendent | Phi(z, s, a) = (1/Gamma(s)) * integral(0..inf) t**(s-1)*e**(-a*t)/(1 - z*e**(-t)) dt (Re a > 0, Re s > 0, z not in [1, inf)) |
| Hypergeometric Euler integral | 2F1(a, b; c; z) = (Gamma(c)/(Gamma(b)*Gamma(c - b))) * integral(0..1) t**(b-1)*(1 - t)**(c-b-1)*(1 - z*t)**(-a) dt (Re c > Re b > 0, z not in [1, inf)) |
| Confluent hypergeometric | 1F1(a; b; z) = (Gamma(b)/(Gamma(a)*Gamma(b - a))) * integral(0..1) e**(z*t)*t**(a-1)*(1 - t)**(b-a-1) dt (Re b > Re a > 0); U(a, b, z) = (1/Gamma(a)) * integral(0..inf) e**(-z*t)*t**(a-1)*(1 + t)**(b-a-1) dt (Re a > 0, Re z > 0) |
| Whittaker functions | W_(k, m)(z) = (z**(m + 1/2)*e**(-z/2)/Gamma(1/2 + m - k)) * integral(0..inf) e**(-z*t)*t**(m - k - 1/2)*(1 + t)**(m + k - 1/2) dt (Re(m - k) > -1/2, Re z > 0) |
| Legendre functions | P_nu(cos(theta)) = (1/pi) * integral(0..pi) (cos(theta) + i*sin(theta)*cos(t))**nu dt; P_n(x) = (1/pi) * integral(0..pi) (x + sqrt(x**2 - 1)*cos(t))**n dt; Q_n(x) = (1/2) * integral(-1..1) P_n(t)/(x - t) dt (Neumann formula, x outside [-1, 1]) |
| Legendre second kind | Q_nu(x) = integral(0..inf) dt/(x + sqrt(x**2 - 1)*cosh(t))**(nu + 1) (x > 1, Re nu > -1) |
| Hermite and Laguerre integral representations | H_n(x) = (2**n/sqrt(pi)) * integral(-inf..inf) (x + i*t)**n*e**(-t**2) dt; L_n(x) = (1/(2*pi*i)) * oint e**(-x*t/(1 - t))/((1 - t)*t**(n+1)) dt |
| Airy functions | Ai(x) = (1/pi) * integral(0..inf) cos(t**3/3 + x*t) dt = (1/(2*pi*i)) * integral_(contour) e**(t**3/3 - x*t) dt; Bi(x) = (1/pi) * integral(0..inf) (e**(-t**3/3 + x*t) + sin(t**3/3 + x*t)) dt; Ai(0) = 3**(-2/3)/Gamma(2/3) = 0.3550280539 |
| Airy function as an oscillatory integral | integral(-inf..inf) e**(i*(t**3/3 + x*t)) dt = 2*pi*Ai(x); asymptotics Ai(x) ~ e**(-(2/3)*x**(3/2))/(2*sqrt(pi)*x**(1/4)) as x -> +inf |
| Error function representations | erf(x) = (2/sqrt(pi)) integral(0..x) e**(-t**2) dt; Craig: erfc(x) = (2/pi) integral(0..pi/2) e**(-x**2/sin(t)**2) dt (x >= 0); erfc(x) = (2*e**(-x**2)/pi) integral(0..inf) e**(-x**2*t**2)/(1 + t**2) dt (x >= 0) |
| Fresnel integrals | S(x) = integral(0..x) sin(pi*t**2/2) dt, C(x) = integral(0..x) cos(pi*t**2/2) dt; S(inf) = C(inf) = 1/2; the Cornu (Euler) spiral (C(t), S(t)) has arc length t and curvature pi*t |
| Exponential integral E_1 | E_1(x) = integral(x..inf) e**(-t)/t dt = integral(1..inf) e**(-x*t)/t dt = integral(0..inf) e**(-t)/(t + x) dt (x > 0); E_1(x) = -gamma_E - ln(x) - sum_(k>=1) (-x)**k/(k*k!) |
| Sine/cosine integrals | Si(x) = integral(0..x) sin(t)/t dt, Ci(x) = -integral(x..inf) cos(t)/t dt = gamma_E + ln(x) + integral(0..x) (cos(t) - 1)/t dt; Si(inf) = pi/2, auxiliary functions f(x) = integral(0..inf) sin(t)/(t + x) dt, g(x) = integral(0..inf) cos(t)/(t + x) dt |
| Dilogarithm special values | Li_2(1) = pi**2/6, Li_2(-1) = -pi**2/12, Li_2(1/2) = pi**2/12 - ln(2)**2/2, Li_2(i) real part -pi**2/48, imaginary part G (Catalan) |
| Clausen function | Cl_2(t) = -integral(0..t) ln(2*sin(x/2)) dx = sum_(k>=1) sin(k*t)/k**2; Cl_2(pi/2) = G; max at pi/3: Cl_2(pi/3) = 1.0149416064 |
| Lambert W | W(x) solves W*e**W = x; integral W(x) dx = x*(W(x) - 1 + 1/W(x)) + C; integral(0..e) W(x) dx = e - 1 |
| Beta incomplete and hypergeometric link | B(x; a, b) = (x**a/a)*2F1(a, 1 - b; a + 1; x); regularized I_x(a, b) is the binomial cdf: I_p(k + 1, n - k) = P(Bin(n, p) >= k + 1) |
| Incomplete gamma | gamma(s, x) = integral(0..x) t**(s-1)*e**(-t) dt, Gamma(s, x) = integral(x..inf) t**(s-1)*e**(-t) dt; chi-square cdf F(x; k) = gamma(k/2, x/2)/Gamma(k/2); Gamma(n + 1, x) = n!*e**(-x)*sum_(j=0..n) x**j/j! (n integer) |
| Struve and Anger functions | H_nu(x) = (2*(x/2)**nu/(sqrt(pi)*Gamma(nu + 1/2))) * integral(0..pi/2) sin(x*cos(t))*sin(t)**(2*nu) dt (Re nu > -1/2); Anger J_nu(x) = (1/pi) integral(0..pi) cos(nu*t - x*sin(t)) dt |
| Theta function and Jacobi transformation | theta_3(0, e**(-pi*t)) = sum_n e**(-pi*n**2*t) satisfies theta_3(0, e**(-pi/t)) = sqrt(t)*theta_3(0, e**(-pi*t)); Poisson summation sum_n f(n) = sum_k f^(k) |
| Barnes G and Gauss multiplication | Gamma(n*z) = (2*pi)**((1 - n)/2)*n**(n*z - 1/2)*prod_(k=0..n-1) Gamma(z + k/n); Legendre duplication Gamma(z)*Gamma(z + 1/2) = 2**(1 - 2*z)*sqrt(pi)*Gamma(2*z) |

Probability, Statistics and Information-Theory Integrals (extension):

| expression | result |
|---|---|
| **Expectations, moments and characteristic functions (checked by quadrature)** | |
| integral(-inf..inf) exp(-x**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (normal density normalization (sigma > 0)) | 1 |
| integral(-inf..inf) x**2*exp(-(x - mu)**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (second moment of N(mu, sigma**2)) | mu**2 + sigma**2 |
| integral(-inf..inf) exp(t*x)*exp(-x**2/2)/sqrt(2*pi) (moment generating function of N(0, 1)) | exp(t**2/2) |
| integral(-inf..inf) cos(t*x)*exp(-x**2/2)/sqrt(2*pi) (characteristic function of N(0, 1)) | exp(-t**2/2) |
| integral(0..inf) cos(t*x)*lam*exp(-lam*x) (real part of the exponential characteristic function lam/(lam - i*t)) | lam**2/(lam**2 + t**2) |
| integral(0..inf) sin(t*x)*lam*exp(-lam*x) (imaginary part of lam/(lam - i*t)) | lam*t/(lam**2 + t**2) |
| integral(0..inf) exp(t*x)*lam*exp(-lam*x) (MGF of Exp(lam), t < lam) | lam/(lam - t) |
| integral(0..inf) x**(k-1)*exp(-x/theta)/(Gamma(k)*theta**k) (Gamma(k, theta) density normalization (k = 2.5, theta = 0.5)) | 1 |
| integral(0..inf) x*x**(k-1)*exp(-x/theta)/(Gamma(k)*theta**k) (mean of Gamma(k, theta)) | k*theta |
| integral(0..1) x**(a-1)*(1-x)**(b-1)/Beta(a, b) (Beta(a, b) density normalization) | 1 |
| integral(0..1) x*x**(a-1)*(1-x)**(b-1)/Beta(a, b) (mean of Beta(a, b)) | a/(a + b) |
| integral(0..1) (x - a/(a + b))**2*x**(a-1)*(1-x)**(b-1)/Beta(a, b) (variance of Beta(a, b)) | a*b/((a + b)**2*(a + b + 1)) |
| integral(0..inf) exp(-(log(x) - mu)**2/(2*sigma**2))/(x*sigma*sqrt(2*pi)) (lognormal density normalization) | 1 |
| integral(0..inf) x*exp(-(log(x) - mu)**2/(2*sigma**2))/(x*sigma*sqrt(2*pi)) (lognormal mean) | exp(mu + sigma**2/2) |
| integral(-inf..inf) 1/(pi*(1 + x**2)) (standard Cauchy density normalization; the mean does not exist (integral x/(pi*(1 + x**2)) diverges logarithmically)) | 1 |
| integral(-inf..inf) cos(t*x)/(pi*(1 + x**2)) dx | e**(-\|t\|) (characteristic function of the standard Cauchy distribution; conditionally evaluated by residues) |
| integral(-inf..inf) Gamma((nu + 1)/2)/(sqrt(nu*pi)*Gamma(nu/2))*(1 + x**2/nu)**(-(nu + 1)/2) (Student t density normalization (nu = 3.4)) | 1 |
| integral(-inf..inf) x**2*Gamma((nu + 1)/2)/(sqrt(nu*pi)*Gamma(nu/2))*(1 + x**2/nu)**(-(nu + 1)/2) (variance of Student t (nu > 2; nu = 3.4)) | nu/(nu - 2) |
| integral(0..inf) x**(k/2 - 1)*exp(-x/2)/(2**(k/2)*Gamma(k/2)) (chi-square density normalization (k = 3 here)) | 1 |
| integral(-inf..inf) exp(-x)*exp(-exp(-x)) (Gumbel density normalization) | 1 |
| integral(-inf..inf) x*exp(-x)*exp(-exp(-x)) (mean of the standard Gumbel distribution) | gamma_E |
| integral(0..inf) (k/lam)*(x/lam)**(k-1)*exp(-(x/lam)**k) (Weibull density normalization (k = 1.4, lam = 1.2)) | 1 |
| integral(0..inf) x*(k/lam)*(x/lam)**(k-1)*exp(-(x/lam)**k) (Weibull mean) | lam*Gamma(1 + 1/k) |
| integral(0..inf) exp(-x/b)/(2*b) (half of the Laplace density e**(-\|x\|/b)/(2*b) (b = 1.3), total mass 1) | 1/2 |
| integral(-inf..inf) exp(-x)/(1 + exp(-x))**2 (logistic density normalization) | 1 |
| integral(-inf..inf) x**2*exp(-x)/(1 + exp(-x))**2 (variance of the standard logistic distribution) | pi**2/3 |
| integral(-inf..inf) (1/2)*(1 + erf(x/sqrt(2)))*exp(-x**2/2)/sqrt(2*pi) (E[Phi(Z)] = 1/2 for Z ~ N(0, 1)) | 1/2 |
| integral(-inf..inf) (1/2)*(1 + erf(x/sqrt(2)))*exp(-(x - mu)**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (probit integral: E[Phi(X)] = Phi(mu/sqrt(1 + sigma**2)) for X ~ N(mu, sigma**2)) | (1/2)*(1 + erf(mu/sqrt(1 + sigma**2)/sqrt(2))) |
| integral(-inf..inf) (1/(1 + exp(-x)))*exp(-x**2/2)/sqrt(2*pi) (E[sigmoid(Z)] = 1/2 by symmetry) | 1/2 |
| Moments of the normal distribution | E[Z**(2k)] = (2k - 1)!! = (2k)!/(2**k*k!), E[Z**(2k+1)] = 0; E\|Z\|**p = 2**(p/2)*Gamma((p + 1)/2)/sqrt(pi) |
| Moments of the lognormal | E[X**n] = exp(n*mu + n**2*sigma**2/2); Var = (e**(sigma**2) - 1)*e**(2*mu + sigma**2); the lognormal is not determined by its moments |
| Moments of Gamma, Beta, chi-square | Gamma(k, theta): E[X**n] = theta**n*Gamma(k + n)/Gamma(k); Beta(a, b): E[X**n] = B(a + n, b)/B(a, b); chi-square(k): E[X**n] = 2**n*Gamma(k/2 + n)/Gamma(k/2) |
| Student t moments | E\|T\|**r = nu**(r/2)*Gamma((r + 1)/2)*Gamma((nu - r)/2)/(sqrt(pi)*Gamma(nu/2)) for r < nu; infinite for r >= nu |
| Characteristic functions (table) | N(mu, s**2): e**(i*mu*t - s**2*t**2/2); Exp(lam): lam/(lam - i*t); Gamma(k, theta): (1 - i*theta*t)**(-k); uniform(a, b): (e**(i*b*t) - e**(i*a*t))/(i*(b - a)*t); Poisson(lam): exp(lam*(e**(i*t) - 1)); Cauchy: e**(-gamma*\|t\|); Laplace(b): 1/(1 + b**2*t**2); chi-square(k): (1 - 2*i*t)**(-k/2); binomial(n, p): (1 - p + p*e**(i*t))**n |
| Inversion and Levy continuity | f(x) = (1/(2*pi)) integral phi(t)*e**(-i*t*x) dt if phi in L1; Gil-Pelaez: F(x) = 1/2 - (1/pi) integral(0..inf) Im(e**(-i*t*x)*phi(t))/t dt; Levy: phi_n -> phi pointwise with phi continuous at 0 implies weak convergence |
| Moment generating function and cumulants | M(t) = E[e**(t*X)], K(t) = ln M(t), cumulants kappa_n = K**(n)(0); N(mu, s**2): kappa_1 = mu, kappa_2 = s**2, kappa_n = 0 (n >= 3); Poisson(lam): kappa_n = lam; Exp(lam): kappa_n = (n - 1)!/lam**n |
| Convolution identities | sum of independent N(m_i, s_i**2) is N(sum m_i, sum s_i**2); Gamma(k_1, theta) + Gamma(k_2, theta) = Gamma(k_1 + k_2, theta); chi-square(k_1) + chi-square(k_2) = chi-square(k_1 + k_2); Cauchy(a_1) + Cauchy(a_2) = Cauchy(a_1 + a_2) |
| Order statistics density | f_(k:n)(x) = (n!/((k - 1)!*(n - k)!))*F(x)**(k-1)*(1 - F(x))**(n-k)*f(x); E[U_(k:n)] = k/(n + 1) for uniform samples (Beta(k, n - k + 1)) |
| Transformations of densities | if Y = g(X) monotone: f_Y(y) = f_X(g**(-1)(y))*\|d g**(-1)/dy\|; Box-Muller: (sqrt(-2*ln U_1)*cos(2*pi*U_2), sqrt(-2*ln U_1)*sin(2*pi*U_2)) are independent N(0, 1) |
| Bayes theorem for densities | p(theta \| x) = p(x \| theta)*p(theta)/integral p(x \| theta')*p(theta') dtheta'; evidence Z = integral p(x \| theta)*p(theta) dtheta |
| Conjugate evidence: Gaussian-Gaussian | integral N(y; theta, s**2)*N(theta; m, t**2) dtheta = N(y; m, s**2 + t**2); posterior N(theta; (y/s**2 + m/t**2)/(1/s**2 + 1/t**2), (1/s**2 + 1/t**2)**(-1)) |
| Conjugate evidence: Beta-Binomial | integral binom(n, k)*p**k*(1 - p)**(n-k)*Beta_pdf(p; a, b) dp = binom(n, k)*B(a + k, b + n - k)/B(a, b); posterior Beta(a + k, b + n - k) |
| Conjugate evidence: Dirichlet-Multinomial | integral multinomial(n; p)*Dir(p; alpha) dp = (n!/prod n_i!)*Gamma(alpha_0)/Gamma(alpha_0 + n)*prod Gamma(alpha_i + n_i)/Gamma(alpha_i) |
| Conjugate evidence: Gamma-Poisson | integral Poisson(k; lam)*Gamma(lam; a, b) dlam = Gamma(k + a)/(Gamma(a)*k!)*(b/(1 + b))**a*(1/(1 + b))**k (negative binomial) |
| Conjugate evidence: Normal-Inverse-Gamma | marginal likelihood of n Gaussian observations with unknown mean and variance is a multivariate Student t; integral N(y; mu, sigma**2)*N(mu; m, sigma**2/kappa)*InvGamma(sigma**2; a, b) = t_(2a)(y; m, (b/a)*(1 + 1/kappa)) |
| Laplace approximation | integral exp(-n*f(theta)) dtheta ~ exp(-n*f(theta0))*(2*pi/n)**(d/2)*\|H\|**(-1/2) with H = Hessian of f at its minimum theta0; relative error O(1/n); Bayesian evidence ln Z ~ ln p(x \| theta_MAP) + ln p(theta_MAP) + (d/2) ln(2*pi) - (1/2) ln\|H_A\| |
| BIC from the Laplace approximation | ln Z ~ ln p(x \| theta_hat) - (d/2)*ln(n) + O(1) (unit-information prior); BIC = -2*ln p(x \| theta_hat) + d*ln(n) |
| Laplace approximation with Stirling | n! = integral(0..inf) t**n*e**(-t) dt ~ sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12*n) + ...) |
| Evidence lower bound (ELBO) | ln p(x) = ELBO(q) + KL(q(z) \|\| p(z \| x)), ELBO = E_q[ln p(x, z)] - E_q[ln q(z)] = E_q[ln p(x \| z)] - KL(q(z) \|\| p(z)); ELBO <= ln p(x) |
| ELBO with Gaussian posterior and standard normal prior | KL(N(mu, diag(s**2)) \|\| N(0, I)) = (1/2) sum_j (mu_j**2 + s_j**2 - 1 - ln s_j**2) (VAE regularizer) |
| Gaussian expected log-likelihood | E_(z ~ N(m, s**2))[ln N(x; z, v)] = -(1/2)*ln(2*pi*v) - ((x - m)**2 + s**2)/(2*v) |
| Reparameterization gradient | grad_phi E_(z ~ q_phi)[f(z)] = E_(eps ~ N(0, I))[grad_phi f(mu_phi + sigma_phi*eps)]; score-function (REINFORCE) estimator E[f(z)*grad ln q_phi(z)] |
| KL between Gaussians | KL(N(m_1, s_1**2) \|\| N(m_2, s_2**2)) = ln(s_2/s_1) + (s_1**2 + (m_1 - m_2)**2)/(2*s_2**2) - 1/2; multivariate: (1/2)*(tr(S_2**(-1)*S_1) + (m_2 - m_1)^T*S_2**(-1)*(m_2 - m_1) - d + ln(det S_2/det S_1)) |
| Differential entropies | Gaussian (1/2)*ln(2*pi*e*s**2); multivariate (1/2)*ln((2*pi*e)**d*det S); exponential 1 - ln(lam); uniform(a, b) ln(b - a); Laplace(b) 1 + ln(2*b); logistic(s) ln(s) + 2; Cauchy(gamma) ln(4*pi*gamma); Gamma(k, theta) k + ln(theta) + ln Gamma(k) + (1 - k)*psi(k); Beta(a, b) ln B(a, b) - (a - 1)*psi(a) - (b - 1)*psi(b) + (a + b - 2)*psi(a + b) |
| Maximum-entropy distributions | given mean and variance on R: Gaussian; on [0, inf) with given mean: exponential; on a bounded interval: uniform; given E ln X and E X on (0, inf): gamma |
| Mutual information of a bivariate Gaussian | I(X; Y) = -(1/2)*ln(1 - rho**2) (rho the correlation); I(X; Y) = H(X) + H(Y) - H(X, Y) = KL(p_(XY) \|\| p_X*p_Y) |
| Jensen-Shannon divergence and Renyi entropy | JSD(P, Q) = (1/2)*KL(P \|\| M) + (1/2)*KL(Q \|\| M), M = (P + Q)/2, bounded by ln 2; Renyi H_a(p) = (1/(1 - a))*ln integral p**a dx, a -> 1 gives Shannon; Gaussian: H_a = (1/2)*ln(2*pi*s**2) + ln(a)/(2*(a - 1)) |
| Fisher information and Cramer-Rao | I(theta) = E[(d ln p/d theta)**2] = -E[d**2 ln p/d theta**2]; N(theta, s**2): 1/s**2; Poisson(lam): 1/lam; Bernoulli(p): 1/(p*(1 - p)); Var(estimator) >= 1/(n*I(theta)); Fisher metric on Gaussians |
| Exponential family log-partition | p(x \| theta) = h(x)*exp(theta^T*T(x) - A(theta)), A(theta) = ln integral h(x)*exp(theta^T*T(x)) dx; grad A = E[T], Hessian A = Cov[T]; Gaussian A = mu**2/(2*s**2) + ln s; Poisson A = e**theta; Bernoulli A = ln(1 + e**theta); Gamma A = ln Gamma(k) - k*ln(-theta) |
| Exponential-family KL | KL(p_theta1 \|\| p_theta2) = A(theta2) - A(theta1) - (theta2 - theta1)^T*grad A(theta1) (Bregman divergence of the log-partition) |
| Cross-entropy of Gaussians | H(p, q) = -integral p*ln q = ln(s_q*sqrt(2*pi)) + (s_p**2 + (m_p - m_q)**2)/(2*s_q**2) |
| Wasserstein distance between Gaussians | W_2**2(N(m_1, S_1), N(m_2, S_2)) = \|m_1 - m_2\|**2 + tr(S_1 + S_2 - 2*(S_2**(1/2)*S_1*S_2**(1/2))**(1/2)); 1D W_2**2 = (m_1 - m_2)**2 + (s_1 - s_2)**2 |
| Hellinger and Bhattacharyya | BC(p, q) = integral sqrt(p*q); Gaussians: BC = sqrt(2*s_1*s_2/(s_1**2 + s_2**2))*exp(-(m_1 - m_2)**2/(4*(s_1**2 + s_2**2))); H**2 = 1 - BC |
| Chernoff information and large deviations | C(P, Q) = -min_(0 <= s <= 1) ln integral p**s*q**(1-s) dx; Cramer theorem P(S_n/n >= a) ~ exp(-n*I(a)), I(a) = sup_t (t*a - K(t)) |
| Characteristic function of the sum and Fourier | phi_(X+Y) = phi_X*phi_Y for independent X, Y; density of the sum is the convolution f_X * f_Y; Fourier transform of a product is a convolution |
| Expected maximum of Gaussians | E[max(Z_1, ..., Z_n)] ~ sqrt(2*ln n) - (ln ln n + ln(4*pi))/(2*sqrt(2*ln n)); E[max(Z_1, Z_2)] = 1/sqrt(pi); E[max(0, Z)] = 1/sqrt(2*pi) |
| Gaussian tail integrals | integral(a..inf) e**(-x**2/2) dx/sqrt(2*pi) = Q(a) = erfc(a/sqrt(2))/2 <= e**(-a**2/2)/2 (a >= 0); Mills ratio bounds a/(1 + a**2)*phi(a) < Q(a) < phi(a)/a (a > 0) |
| Truncated normal moments | for Z ~ N(0, 1) truncated to (a, b): E = (phi(a) - phi(b))/(Phi(b) - Phi(a)); Var = 1 + (a*phi(a) - b*phi(b))/(Phi(b) - Phi(a)) - ((phi(a) - phi(b))/(Phi(b) - Phi(a)))**2 |
| Stein lemma | E[(Z - mu)*g(Z)] = sigma**2*E[g'(Z)] for Z ~ N(mu, sigma**2); E[Z*g(Z)] = E[g'(Z)] for Z ~ N(0, 1) |
| Bivariate normal orthant probability | P(X > 0, Y > 0) = 1/4 + asin(rho)/(2*pi); E[sign(X)*sign(Y)] = (2/pi)*asin(rho) (Sheppard) |
| Owen T and bivariate normal | T(h, a) = (1/(2*pi)) integral(0..a) exp(-h**2*(1 + x**2)/2)/(1 + x**2) dx; Phi_2(h, k; rho) tabulated via Owen T |

Machine-Learning Integrals - Activations, Kernels, Neural-Network Gaussian Expectations (extension):

| expression | result |
|---|---|
| **Antiderivatives of activation functions (differentiation-checked)** | |
| 1/(1 + e**(-x)) (sigmoid -> softplus) | ln(1 + e**x) + C |
| (1/(1 + e**(-x)))**2 (sigmoid squared) | ln(1 + e**x) - 1/(1 + e**(-x)) + C |
| e**(-x)/(1 + e**(-x))**2 (sigmoid derivative s(x)*(1 - s(x))) | 1/(1 + e**(-x)) + C |
| tanh(x) (tanh -> log-cosh) | ln(cosh(x)) + C |
| 1 - tanh(x)**2 (sech**2) | tanh(x) + C |
| ln(1 + e**x) (softplus antiderivative, x < 0 (series region); Li2(z) dilogarithm) | -Li2(-e**x) + C |
| x/(1 + e**(-x)) (SiLU/Swish antiderivative, x < 0) | x*ln(1 + e**x) + Li2(-e**x) + C |
| x*(1/(1 + e**(-x)))*(1 - 1/(1 + e**(-x))) (x*s'(x)) | x/(1 + e**(-x)) - ln(1 + e**x) + C |
| (1/2)*x*(1 + erf(x/sqrt(2))) (GELU(x) = x*Phi(x) exactly) | ((x**2 - 1)/4)*(1 + erf(x/sqrt(2))) + x*e**(-x**2/2)/(2*sqrt(2*pi)) + C |
| (1/2)*(1 + erf(x/sqrt(2))) (Phi(x) antiderivative = x*Phi(x) + phi(x)) | (x/2)*(1 + erf(x/sqrt(2))) + e**(-x**2/2)/sqrt(2*pi) + C |
| x*e**(-x**2/2)/sqrt(2*pi) (x*phi(x)) | -e**(-x**2/2)/sqrt(2*pi) + C |
| erf(x) (erf activation antiderivative) | x*erf(x) + e**(-x**2)/sqrt(pi) + C |
| **Gaussian expectations of activations (z ~ N(0, s2), checked by quadrature with sigma = 1.3, s = sigma)** | |
| integral(0..inf) x*exp(-x**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (E[ReLU(z)] = integral(0..inf) z*density for z ~ N(0, sigma**2)) | sigma/sqrt(2*pi) |
| integral(-inf..inf) max(0, x)**2*exp(-x**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (E[ReLU(z)**2] = sigma**2/2) | sigma**2/2 |
| integral(-inf..inf) x*(1/2)*(1 + erf(x/sqrt(2)))*exp(-x**2/2)/sqrt(2*pi) (E[GELU(z)] for z ~ N(0, 1): by Stein's lemma E[z*Phi(z)] = E[phi(z)] = 1/(2*sqrt(pi))) | 1/(2*sqrt(pi)) |
| integral(-inf..inf) erf(x)**2*exp(-x**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (E[erf(z)**2] for z ~ N(0, sigma**2): NNGP kernel of erf networks) | (2/pi)*asin(2*sigma**2/(1 + 2*sigma**2)) |
| integral(-inf..inf) (1/(1 + exp(-x)))*exp(-x**2/2)/sqrt(2*pi) (E[sigmoid(z)] = 1/2 by symmetry) | 1/2 |
| integral(-inf..inf) (1/(1 + exp(-(a*x))))*exp(-x**2/2)/sqrt(2*pi) (E[sigmoid(a*z)] = 1/2 for any a) | 1/2 |
| integral(-inf..inf) (1/2)*(1 + erf(a*x/sqrt(2)))*exp(-x**2/2)/sqrt(2*pi) (E[Phi(a*z)] = 1/2) | 1/2 |
| integral(-inf..inf) exp(x)*exp(-x**2/2)/sqrt(2*pi) (E[e**z] (lognormal mean)) | exp(1/2) |
| integral(a..inf) (x - a)*exp(-x**2/2)/sqrt(2*pi) (E[(z - a)_+] = phi(a) - a*(1 - Phi(a)) (hinge / Black-Scholes expected payoff, a = 1.7)) | exp(-a**2/2)/sqrt(2*pi) - a*(1 - (1/2)*(1 + erf(a/sqrt(2)))) |
| integral(0..inf) 2*x*exp(-x**2/2)/sqrt(2*pi) (E\|z\| = 2*integral(0..inf) z*phi(z) dz = sqrt(2/pi)) | sqrt(2/pi) |
| integral(-inf..inf) max(0, x)*x*exp(-x**2/2)/sqrt(2*pi) (E[z*ReLU(z)] = E[ReLU'(z)] = P(z > 0) = 1/2 (Stein lemma)) | 1/2 |
| **Arc-cosine, NNGP, NTK, Gaussian-process and attention kernels** | |
| Arc-cosine kernel of degree 0 (step activation) | k_0(x, y) = E_w[H(w.x)*H(w.y)] = (pi - theta)/(2*pi), theta = angle(x, y), w ~ N(0, I) |
| Arc-cosine kernel of degree 1 (ReLU) | E_w[relu(w.x)*relu(w.y)] = (1/(2*pi))*\|x\|*\|y\|*(sin(theta) + (pi - theta)*cos(theta)), w ~ N(0, I); theta = arccos(x.y/(\|x\|\|y\|)) (Cho-Saul) |
| Arc-cosine kernel of degree 2 | E_w[relu(w.x)**2*relu(w.y)**2] = (1/(2*pi))*\|x\|**2*\|y\|**2*(3*sin(theta)*cos(theta) + (pi - theta)*(1 + 2*cos(theta)**2)) |
| Arc-cosine kernel, general degree | k_n(x, y) = 2*E_w[Theta(w.x)*Theta(w.y)*(w.x)**n*(w.y)**n] = (1/pi)*\|x\|**n*\|y\|**n*J_n(theta) with J_n(theta) = (-1)**n*(sin(theta))**(2n+1)*((1/sin(theta))*d/dtheta)**n ((pi - theta)/sin(theta)); J_0 = pi - theta, J_1 = sin(theta) + (pi - theta)*cos(theta), J_2 = 3*sin(theta)*cos(theta) + (pi - theta)*(1 + 2*cos(theta)**2) |
| ReLU NNGP / NTK recursion | for a depth-L fully connected ReLU network with weight variance sigma_w**2 and bias variance sigma_b**2: K^(l+1)(x, y) = sigma_b**2 + (sigma_w**2/(2*pi))*sqrt(K^l(x, x)*K^l(y, y))*(sin(theta^l) + (pi - theta^l)*cos(theta^l)); NTK Theta^(l+1) = K^(l+1) + sigma_w**2*Theta^l*E[relu'(u)*relu'(v)], E[relu'*relu'] = (pi - theta^l)/(2*pi) |
| erf NNGP kernel | E[erf(u)*erf(v)] = (2/pi)*arcsin(2*K_12/sqrt((1 + 2*K_11)*(1 + 2*K_22))) for (u, v) ~ N(0, K) (Williams 1997) |
| Probit (Phi) NNGP kernel | E[Phi(u)*Phi(v)] = 1/4 + (1/(2*pi))*arcsin(K_12/sqrt((1 + K_11)*(1 + K_22))) for (u, v) ~ N(0, K) |
| Heaviside correlation (Sheppard) | E[sign(u)*sign(v)] = (2/pi)*arcsin(rho) for unit-variance bivariate normal (u, v) with correlation rho |
| Gaussian expectation of a product of linear/ReLU | E[relu(u)*v] = Cov(u, v)/2 for jointly Gaussian zero-mean (u, v) (Stein: E[v*relu(u)] = Cov(u, v)*E[relu'(u)] = Cov(u, v)/2) |
| Mean-field Gaussian integral for networks | q^(l+1) = sigma_w**2 * integral Dz phi(sqrt(q^l)*z)**2 + sigma_b**2 with Dz = e**(-z**2/2) dz/sqrt(2*pi); correlation map c^(l+1) = (sigma_w**2 * integral Dz_1 Dz_2 phi(u_1)*phi(u_2) + sigma_b**2)/q^(l+1), u_1 = sqrt(q)*z_1, u_2 = sqrt(q)*(c*z_1 + sqrt(1 - c**2)*z_2) (Poole et al, Schoenholz et al) |
| Gaussian-process kernel from Bochner | k(tau) = integral e**(i*omega*tau)*S(omega) domega (Bochner theorem: stationary positive definite kernels are Fourier transforms of nonnegative measures); RBF k = e**(-tau**2/(2*l**2)) has S = N(0, 1/l**2) |
| Matern kernel spectral density | k_nu(r) = (2**(1 - nu)/Gamma(nu))*(sqrt(2*nu)*r/l)**nu*K_nu(sqrt(2*nu)*r/l); spectral density S(omega) proportional to (2*nu/l**2 + omega**2)**(-(nu + d/2)); nu = 1/2: exponential e**(-r/l); nu = 3/2: (1 + sqrt(3)*r/l)*e**(-sqrt(3)*r/l); nu -> inf: RBF |
| Random Fourier features | k(x - y) = E_(omega ~ S, b ~ U[0, 2*pi])[2*cos(omega.x + b)*cos(omega.y + b)]; approximation error O(1/sqrt(D)) in D features (Rahimi-Recht) |
| Performer / positive random features | exp(q.k) = E_(w ~ N(0, I))[exp(w.q - \|q\|**2/2)*exp(w.k - \|k\|**2/2)]; softmax attention kernel exp(q.k/sqrt(d)) = exp(\|q\|**2/(2*sqrt(d)))*exp(\|k\|**2/(2*sqrt(d)))*exp(-\|q - k\|**2/(2*sqrt(d))) |
| Softmax attention as a kernel smoother | out(q) = sum_i K(q, k_i)*v_i/sum_i K(q, k_i) with K = exp(q.k/sqrt(d)) is the Nadaraya-Watson estimator; the continuous limit is out(q) = integral K(q, k)*v(k) dmu(k)/integral K(q, k) dmu(k) |
| Attention with Gaussian keys | if keys k ~ N(m, S) and values v(k) = A*k: E[softmax-weighted v] with weights exp(q.k) equals A*(m + S*q) (exponential tilting of a Gaussian) |
| Log-sum-exp and softmax integrals | integral exp(x.t) dN(t; m, S) = exp(x.m + x^T*S*x/2); softmax normalizer Z(x) = sum e**(x_i), log Z convex with grad = softmax, Hessian = diag(p) - p*p^T |
| Gumbel-max trick | argmax_i (x_i + G_i) with G_i iid standard Gumbel has distribution softmax(x); E[max_i (x_i + G_i)] = ln sum e**(x_i) + gamma_E |
| Integral probability metrics | MMD**2(P, Q) = E[k(x, x')] - 2*E[k(x, y)] + E[k(y, y')] with kernel mean embeddings; Gaussian kernel with P = N(m_1, s_1**2), Q = N(m_2, s_2**2) in 1D: E k(x, y) = sqrt(h**2/(h**2 + s_1**2 + s_2**2))*exp(-(m_1 - m_2)**2/(2*(h**2 + s_1**2 + s_2**2))) |
| Optimal transport duality | W_c(mu, nu) = inf_pi integral c dpi = sup_(phi(x) + psi(y) <= c(x, y)) (integral phi dmu + integral psi dnu) (Kantorovich); W_1 dual with 1-Lipschitz f: sup (E_mu f - E_nu f) |
| Diffusion models and score matching integrals | denoising score matching: E[\|s_theta(x_t, t) + eps/sigma_t\|**2] with x_t = alpha_t*x_0 + sigma_t*eps; Gaussian marginals p_t = N(alpha_t*m, alpha_t**2*S + sigma_t**2*I); reverse SDE drift f - g**2*grad ln p_t |
| Gaussian-mixture integrals | integral N(x; m_1, S_1)*N(x; m_2, S_2) dx = N(m_1; m_2, S_1 + S_2) (overlap); entropy of a mixture has no closed form but bounded by the Gaussian-overlap (Kolchinsky-Tracey) bounds |
| Dropout / noise expectations | E[(x*z/p)**2] = x**2/p for z ~ Bernoulli(p); Gaussian dropout x*(1 + sqrt((1 - p)/p)*eps) preserves the mean; expected loss under input noise eps ~ N(0, s**2) adds the Tikhonov term s**2*\|grad f\|**2/2 |
| Cross-entropy and logistic loss integrals | E_(x ~ N(mu, s**2))[ln(1 + e**(-y*x))] has no closed form; bound by Jensen ln(1 + e**(-y*mu + s**2/2)); the probit approximation sigma(x) ~ Phi(lam*x) with lam = sqrt(pi/8) gives E[sigma(x)] ~ sigma(mu/sqrt(1 + pi*s**2/8)) |
| Positional encoding and Fourier features | inner product of sinusoidal encodings sum_k cos(omega_k*(t - s)) = Re sum e**(i*omega_k*(t - s)): kernel depends only on t - s; for omega_k log-spaced it approximates a stationary kernel (Bochner) |

Statistical-Mechanics and Physics Integrals (extension):

| expression | result |
|---|---|
| **Planck, Stefan-Boltzmann, Wien, Debye, Bose and Fermi integrals (numerically checked)** | |
| integral(0..inf) x**3/(e**x - 1) (Planck energy-density integral: u = (pi**2*k**4/(15*hbar**3*c**3))*T**4) | pi**4/15 |
| integral(0..inf) x**2/(e**x - 1) (photon number density n = (2*zeta(3)/pi**2)*(k*T/(hbar*c))**3) | 2*zeta(3) |
| integral(0..inf) x**4*e**x/(e**x - 1)**2 (photon-gas heat capacity kernel (d u/d T)) | 4*pi**4/15 |
| integral(0..inf) x**5/(e**x - 1) (Wien-type moment for the photon number flux) | 8*pi**6/63 |
| integral(0..inf) x**3/(e**x + 1) (fermionic analogue: (7/8)*pi**4/15) | 7*pi**4/120 |
| integral(0..inf) x**2/(e**x + 1) (fermion number integral (3/4)*2*zeta(3)) | 3*zeta(3)/2 |
| integral(0..inf) x**4*e**x/(e**x - 1)**2 (Debye low-temperature limit: C_V = (12*pi**4/5)*N*k*(T/theta_D)**3 = 9*N*k*(T/theta_D)**3 * (4*pi**4/15)) | 4*pi**4/15 |
| integral(0..inf) 4*pi*x**2*(a/(2*pi))**(3/2)*exp(-a*x**2/2) (Maxwell-Boltzmann speed distribution normalization (a = m/(k*T) = 1.7)) | 1 |
| integral(0..inf) x*4*pi*x**2*(a/(2*pi))**(3/2)*exp(-a*x**2/2) (mean speed sqrt(8*k*T/(pi*m))) | sqrt(8/(pi*a)) |
| integral(0..inf) x**2*4*pi*x**2*(a/(2*pi))**(3/2)*exp(-a*x**2/2) (mean square speed 3*k*T/m) | 3/a |
| integral(0..pi) (1 + cos(x)**2)/2*sin(x)*2*pi (Thomson cross-section in units of r_e**2: sigma_T = 8*pi*r_e**2/3) | 8*pi/3 |
| integral(-inf..inf) (gamma/2)**2/((x - e0)**2 + (gamma/2)**2) (Breit-Wigner / Lorentzian line: integral = pi*Gamma/2 (peak 1 at E = E0)) | pi*gamma/2 |
| integral(0..inf) x**2/sinh(x)**2 (Fermi-gas / Sommerfeld kernel) | pi**2/6 |
| integral(0..inf) x**2*e**x/(e**x + 1)**2 (Sommerfeld expansion second-order coefficient: integral x**2*(-f'(x)) = pi**2/6) | pi**2/6 |
| integral(-inf..inf) e**x/(e**x + 1)**2 (integral of -df/dE over all E (Fermi function step-width kernel)) | 1 |
| integral(-inf..inf) x**2*e**x/(e**x + 1)**2 (integral over the full line of x**2*(-f') = pi**2/3) | pi**2/3 |
| integral(0..inf) x**(1/2)/(e**x + 1) (3D Fermi gas density integral, eta(3/2) = (1 - 2**(-1/2))*zeta(3/2)) | Gamma(3/2)*eta(3/2) |
| integral(0..inf) x**(1/2)/(e**x - 1) (Bose-Einstein condensation: n*lambda_T**3 = zeta(3/2) = 2.612 at T_c) | Gamma(3/2)*zeta(3/2) |
| integral(0..inf) x**(3/2)/(e**x - 1) (energy integral of an ideal Bose gas) | Gamma(5/2)*zeta(5/2) |
| **Partition functions, thermodynamic and scattering integrals** | |
| Classical ideal gas partition function | Z_1 = (1/h**3) integral d**3 q d**3 p exp(-beta*p**2/(2*m)) = V/lambda**3 with thermal wavelength lambda = h/sqrt(2*pi*m*k*T); Z_N = Z_1**N/N!; free energy F = -N*k*T*(ln(V/(N*lambda**3)) + 1) |
| Harmonic oscillator partition functions | classical: Z = k*T/(hbar*omega); quantum: Z = 1/(2*sinh(beta*hbar*omega/2)); mean energy U = (hbar*omega/2)*coth(beta*hbar*omega/2); heat capacity C = k*(x/(2*sinh(x/2)))**2 with x = hbar*omega/(k*T) |
| Einstein and Debye solids | Einstein C_V = 3*N*k*x**2*e**x/(e**x - 1)**2; Debye C_V = 9*N*k*(T/theta_D)**3*integral(0..theta_D/T) x**4*e**x/(e**x - 1)**2 dx; low T: (12*pi**4/5)*N*k*(T/theta_D)**3; high T: 3*N*k (Dulong-Petit) |
| Planck law | spectral energy density u(nu) = (8*pi*h*nu**3/c**3)/(e**(h*nu/(k*T)) - 1); total u = (8*pi**5*k**4/(15*h**3*c**3))*T**4 = a*T**4; Stefan-Boltzmann sigma = a*c/4 = pi**2*k**4/(60*hbar**3*c**2) = 5.670e-8 W m**-2 K**-4 |
| Wien displacement law | maximum of x**3/(e**x - 1) at x = 4.96511 solving x = 5*(1 - e**(-x)); lambda_max*T = hc/(4.96511*k) = 2.8978e-3 m K; in frequency 2.82144*k*T/h |
| Rayleigh-Jeans and Wien limits | u(nu) ~ 8*pi*nu**2*k*T/c**3 for h*nu << k*T; u(nu) ~ (8*pi*h*nu**3/c**3)*e**(-h*nu/(k*T)) for h*nu >> k*T |
| Fermi-Dirac integral | F_j(eta) = (1/Gamma(j + 1)) integral(0..inf) t**j/(e**(t - eta) + 1) dt = -Li_(j+1)(-e**eta) (j > -1); F_0(eta) = ln(1 + e**eta); F_j(eta) -> e**eta (eta -> -inf), eta**(j+1)/Gamma(j + 2) (eta -> +inf) |
| Sommerfeld expansion | integral(0..inf) H(e)*f(e) de = integral(0..mu) H(e) de + (pi**2/6)*(k*T)**2*H'(mu) + (7*pi**4/360)*(k*T)**4*H'''(mu) + ... (f the Fermi function, H smooth with H(0) = 0) |
| Fermi gas (3D) | N = (V/(2*pi**2))*(2*m/hbar**2)**(3/2)*integral(0..inf) e**(1/2)/(e**((e - mu)/(k*T)) + 1) de; T = 0: E_F = (hbar**2/(2*m))*(3*pi**2*n)**(2/3), energy U = (3/5)*N*E_F, pressure P = (2/5)*n*E_F; electronic heat capacity C = (pi**2/2)*N*k*(k*T/E_F) |
| Bose-Einstein integrals | g_s(z) = Li_s(z) = (1/Gamma(s)) integral(0..inf) t**(s-1)/(e**t/z - 1) dt; BEC critical temperature k*T_c = (2*pi*hbar**2/m)*(n/zeta(3/2))**(2/3); condensate fraction N_0/N = 1 - (T/T_c)**(3/2) |
| Photon gas | U = (pi**2/15)*V*(k*T)**4/(hbar*c)**3, P = U/(3*V), S = (4/3)*U/T, F = -U/3; radiation pressure P = (4*sigma/(3*c))*T**4 |
| Canonical partition function as a Laplace transform | Z(beta) = integral g(E)*e**(-beta*E) dE with density of states g(E); g(E) = Laplace inverse; microcanonical-to-canonical via steepest descent: ln Z ~ S(E*)/k - beta*E*, E* solving 1/T = dS/dE |
| Quartic integral | integral(-inf..inf) exp(-a*x**2 - b*x**4) dx = (1/2)*sqrt(a/b)*exp(a**2/(8*b))*K_(1/4)(a**2/(8*b)) (a > 0, b > 0) |
| Ising model transfer matrix | Z_N = lambda_+**N + lambda_-**N with lambda_pm = e**(beta*J)*cosh(beta*h) +- sqrt(e**(2*beta*J)*sinh(beta*h)**2 + e**(-2*beta*J)); free energy per site f = -k*T*ln(lambda_+) |
| Onsager critical temperature | sinh(2*J/(k*T_c)) = 1, i.e. k*T_c = 2*J/ln(1 + sqrt(2)) = 2.269185*J; free energy f = -k*T*(ln 2 + (1/(2*pi**2)) integral(0..pi) integral(0..pi) ln(cosh(2*K)**2 - sinh(2*K)*(cos(t) + cos(s))) dt ds) |
| Virial coefficients | B_2(T) = -(1/2) integral (e**(-beta*u(r)) - 1) d**3 r = -2*pi*integral(0..inf) (e**(-beta*u(r)) - 1) r**2 dr; hard spheres B_2 = 2*pi*sigma**3/3; Lennard-Jones via the Gamma function and Kummer series |
| Rutherford scattering | dsigma/dOmega = (Z_1*Z_2*e**2/(4*E))**2/sin(theta/2)**4 (Gaussian units with e**2 -> e**2/(4*pi*eps0)); total cross-section diverges for the unscreened Coulomb potential (integral dOmega/sin**4(theta/2) diverges at theta -> 0) |
| Scattering by a hard sphere | low energy sigma = 4*pi*a**2 (s-wave); high energy sigma -> 2*pi*a**2 (geometric plus diffraction); partial wave sigma = (4*pi/k**2) sum_l (2*l + 1)*sin(delta_l)**2 |
| Born approximation | f(theta) = -(m/(2*pi*hbar**2)) integral V(r)*e**(i*(k - k').r) d**3 r; Yukawa V = g*e**(-mu*r)/r: f = -2*m*g/(hbar**2*(mu**2 + q**2)), q = 2*k*sin(theta/2); screened Coulomb Rutherford limit mu -> 0 |
| Optical theorem | sigma_tot = (4*pi/k)*Im f(0); unitarity of the S-matrix; partial-wave unitarity \|S_l\| = 1 for elastic scattering |
| Thomson and Klein-Nishina cross sections | Thomson: dsigma/dOmega = (r_e**2/2)*(1 + cos(theta)**2), sigma_T = 8*pi*r_e**2/3 = 6.652e-29 m**2; Klein-Nishina total sigma = 2*pi*r_e**2*((1 + k)/k**2*(2*(1 + k)/(1 + 2*k) - ln(1 + 2*k)/k) + ln(1 + 2*k)/(2*k) - (1 + 3*k)/(1 + 2*k)**2), k = h*nu/(m*c**2) |
| Cross section and rate integrals | N = L * sigma (events = integrated luminosity times cross-section); sigma = integral (dsigma/dOmega) dOmega = 2*pi*integral(0..pi) (dsigma/dOmega) sin(theta) dtheta for azimuthal symmetry |
| Two-body phase space | Phi_2 = integral d**3 p_1/((2*pi)**3*2*E_1) d**3 p_2/((2*pi)**3*2*E_2) (2*pi)**4*delta**4(P - p_1 - p_2) = \|p*\|/(4*pi*sqrt(s)) = (1/(8*pi))*sqrt(1 - 4*m**2/s) for equal masses m, \|p*\| the momentum in the CM frame |
| Density of states | free particle in d dimensions: g(E) = (V*S_(d-1)/(2*(2*pi)**d))*(2*m/hbar**2)**(d/2)*E**(d/2 - 1); 3D: g(E) = (V/(4*pi**2))*(2*m/hbar**2)**(3/2)*sqrt(E); 2D constant m*A/(2*pi*hbar**2); photon g(omega) = V*omega**2/(pi**2*c**3) |
| Poisson kernel and Green function in electrostatics | potential in the unit ball with boundary data f: u(x) = integral_(S**2) (1 - \|x\|**2)/(4*pi*\|x - w\|**3) f(w) dS(w) (n = 3); Dirichlet Green function by the method of images G = 1/(4*pi)(1/\|x - y\| - R/(\|y\|*\|x - R**2*y/\|y\|**2\|)) |
| Quantum expectation integrals | hydrogen <r> = (3*n**2 - l*(l + 1))*a0/2 for state (n, l); <1/r> = 1/(n**2*a0); ground state <r> = 3*a0/2, <r**2> = 3*a0**2; integral(0..inf) r**n*e**(-2*r/a0) dr = n!*(a0/2)**(n+1) |
| Harmonic oscillator expectation values | <x**2> = (hbar/(2*m*omega))*(2*n + 1), <x**4> = (hbar/(2*m*omega))**2*(6*n**2 + 6*n + 3), <p**2> = (m*hbar*omega/2)*(2*n + 1); matrix element <n\|x\|n+1> = sqrt((n + 1)*hbar/(2*m*omega)) |
| Particle in a box integrals | psi_n = sqrt(2/L)*sin(n*pi*x/L): <x> = L/2, <x**2> = L**2*(1/3 - 1/(2*n**2*pi**2)), integral(0..L) psi_m*psi_n dx = delta_mn |
| Casimir effect (zeta regularization) | ideal parallel plates separation a: energy per area E/A = -pi**2*hbar*c/(720*a**3), force per area F/A = -pi**2*hbar*c/(240*a**4) (attractive); from (1/2) sum_n omega_n with the Riemann value zeta(-3) = 1/120 |

Integral Equations (extension):

| expression | result |
|---|---|
| **Volterra, Fredholm, Abel, Wiener-Hopf, singular and resolvent kernels** | |
| Volterra equation of the second kind | u(x) = f(x) + lambda*integral(a..x) K(x, t)*u(t) dt; unique continuous solution for continuous K, f for every lambda; Neumann series u = sum_(n>=0) lambda**n*K**n f, converging absolutely |
| Volterra equation of the first kind | f(x) = integral(a..x) K(x, t)*u(t) dt, f(a) = 0; if K(x, x) != 0 differentiate: f'(x) = K(x, x)*u(x) + integral(a..x) K_x(x, t)*u(t) dt (second kind) |
| Volterra with difference kernel (convolution) | u(x) = f(x) + lambda*integral(0..x) k(x - t)*u(t) dt: Laplace transform gives U(s) = F(s)/(1 - lambda*K(s)) (Laplace convolution theorem) |
| Volterra example: exponential kernel | u(x) = 1 + integral(0..x) u(t) dt has solution u = e**x; u(x) = 1 + lambda*integral(0..x) e**(x - t)*u(t) dt has solution u = (1 + lambda*e**((1 + lambda)*x))/(1 + lambda) (lambda != -1), from u' = (1 + lambda)*u - 1, u(0) = 1 |
| Volterra to ODE | u(x) = f(x) + integral(0..x) (x - t)*u(t) dt is equivalent to u'' = f'' + u, u(0) = f(0), u'(0) = f'(0) with solution u = f + integral(0..x) sinh(x - t)*f(t) dt |
| Resolvent kernel (Volterra) | u = f + lambda*integral R(x, t; lambda)*f(t) dt with R = sum_(n>=1) lambda**(n-1)*K_n(x, t), K_1 = K, K_(n+1)(x, t) = integral(t..x) K(x, s)*K_n(s, t) ds (iterated kernels); K = 1: R = e**(lambda*(x - t)) |
| Fredholm equation of the second kind | u(x) = f(x) + lambda*integral(a..b) K(x, t)*u(t) dt; Fredholm alternative: either unique solution for every f, or lambda is an eigenvalue and solvability requires f orthogonal to the null space of the adjoint kernel |
| Fredholm determinant and resolvent | D(lambda) = exp(-sum_(n>=1) lambda**n*tr(K**n)/n), R(x, t; lambda) = D(x, t; lambda)/D(lambda), u = f + lambda*integral R(x, t; lambda)*f(t) dt (zeros of D are the characteristic values) |
| Neumann series | u = sum_(n>=0) lambda**n*K**n f converges in L2 for \|lambda\|*\|K\|_(HS) < 1, \|K\|_(HS)**2 = integral integral \|K\|**2; error after N terms <= (\|lambda\|*\|K\|)**N*\|f\|/(1 - \|lambda\|*\|K\|) |
| Degenerate (separable) kernel | K(x, t) = sum_(i=1..n) a_i(x)*b_i(t): u(x) = f(x) + lambda*sum c_i*a_i(x) with the linear system (I - lambda*A)*c = F, A_ij = integral b_i*a_j, F_i = integral b_i*f |
| Fredholm example (separable) | u(x) = x + lambda*integral(0..1) x*t*u(t) dt: u(x) = x/(1 - lambda/3) for lambda != 3 (characteristic value 3); homogeneous solution u = x at lambda = 3 |
| Hilbert-Schmidt theorem | for symmetric L2 kernel: K(x, t) = sum_n mu_n*phi_n(x)*phi_n(t) (Mercer for continuous positive kernels, uniform convergence), eigenfunctions phi_n orthonormal; u = sum <f, phi_n>/(1 - lambda*mu_n) phi_n |
| Mercer theorem | continuous symmetric positive semidefinite K on a compact set: K(x, t) = sum mu_n*phi_n(x)*phi_n(t) uniformly with mu_n >= 0, sum mu_n = integral K(x, x) dx (trace); basis of kernel methods and Karhunen-Loeve expansion |
| Karhunen-Loeve expansion | for a centered process with covariance K: X(t) = sum sqrt(mu_n)*xi_n*phi_n(t), xi_n uncorrelated unit variance; Brownian motion on [0, 1]: K = min(s, t), mu_n = 1/((n - 1/2)*pi)**2, phi_n = sqrt(2)*sin((n - 1/2)*pi*t) |
| Eigenvalues of the min kernel | integral(0..1) min(x, t)*phi(t) dt = mu*phi(x): phi'' = -phi/mu, phi(0) = 0, phi'(1) = 0 gives mu_n = 1/((n - 1/2)*pi)**2; sum mu_n = integral(0..1) x dx = 1/2 |
| Fredholm equation of the first kind | f(x) = integral K(x, t)*u(t) dt is ill-posed (compact operator): solution exists iff the Picard condition sum \|<f, psi_n>\|**2/sigma_n**2 < inf; regularization (Tikhonov u_alpha = (K*K + alpha*I)**(-1)*K*f, truncated SVD) |
| Abel integral equation | f(x) = integral(0..x) u(t)/(x - t)**alpha dt (0 < alpha < 1) has the solution u(x) = (sin(pi*alpha)/pi)*d/dx integral(0..x) f(t)/(x - t)**(1 - alpha) dt (f(0) = 0) |
| Abel equation (alpha = 1/2) | f(x) = integral(0..x) u(t)/sqrt(x - t) dt gives u(x) = (1/pi)*d/dx integral(0..x) f(t)/sqrt(x - t) dt (f(0) = 0) |
| Abel equation example | integral(0..x) u(t)/sqrt(x - t) dt = x**m (m > 0) has solution u(x) = (Gamma(m + 1)/(sqrt(pi)*Gamma(m + 1/2)))*x**(m - 1/2); for m = 1: u = (2/pi)*sqrt(x) |
| Abel inversion (tomography) | for radially symmetric f(r): projection F(y) = 2*integral(y..inf) f(r)*r/sqrt(r**2 - y**2) dr has inverse f(r) = -(1/pi)*integral(r..inf) F'(y)/sqrt(y**2 - r**2) dy |
| Generalized Abel / Riemann-Liouville inversion | I**a u = f with I**a u(x) = (1/Gamma(a))*integral(0..x) (x - t)**(a-1)*u(t) dt has the solution u = D**a f = d/dx I**(1-a) f |
| Wiener-Hopf equation | u(x) = f(x) + integral(0..inf) k(x - t)*u(t) dt (x > 0): factorize 1 - K^(xi) = Phi_+(xi)*Phi_-(xi) with Phi_pm analytic in the upper/lower half-plane; u^ = Phi_+**(-1)*[Phi_-**(-1) f^]_+ (Wiener-Hopf factorization via Cauchy integrals) |
| Wiener-Hopf factor by Cauchy integral | ln Phi_+(xi) = (1/(2*pi*i)) integral ln(1 - K^(s))/(s - xi) ds over a contour in Im s = 0+ (Phi_+ analytic and nonzero in Im xi > 0); index (winding number) must vanish for solvability |
| Singular integral equation of Cauchy type | a*u(x) + (b/(pi*i))*PV integral(Gamma) u(t)/(t - x) dt = f(x): with a**2 - b**2 != 0 a regularizing operator reduces it to a Fredholm equation of the second kind (Noether theory, index kappa) |
| Airfoil equation | (1/pi) PV integral(-1..1) u(t)/(t - x) dt = f(x), -1 < x < 1: general solution u(x) = -(1/(pi*sqrt(1 - x**2))) PV integral(-1..1) sqrt(1 - t**2) f(t)/(t - x) dt + C/sqrt(1 - x**2) (Tricomi); bounded solution requires integral f(t)/sqrt(1 - t**2) dt = 0 |
| Carleman equation | a*u(x) + (b/pi) PV integral(-inf..inf) u(t)/(t - x) dt = f(x) solved by the Hilbert transform: Fourier multiplier a + i*b*sign(xi) |
| Hammerstein equation | u(x) = f(x) + integral(a..b) K(x, t)*g(t, u(t)) dt; existence by Schauder/Banach fixed point when g is Lipschitz in u with small constant relative to \|K\| |
| Urysohn and nonlinear Volterra | u(x) = f(x) + integral(a..x) F(x, t, u(t)) dt: unique local solution if F Lipschitz in u (Picard iteration), global if linear growth; example u(x) = 1 + integral(0..x) u(t)**2 dt has solution u = 1/(1 - x) on x < 1 |
| Integro-differential equation example | u'(x) = f(x) + integral(0..x) K(x - t)*u(t) dt (Volterra type): Laplace transform s*U - u(0) = F + K^*U gives U = (F + u(0))/(s - K^(s)) |
| Renewal equation | m(t) = F(t) + integral(0..t) m(t - s) dF(s) (renewal function of a renewal process): Laplace-Stieltjes m^(s) = F^(s)/(1 - F^(s)); for exponential F: m(t) = lambda*t |
| Lippmann-Schwinger equation | psi(x) = phi(x) + integral G_0(x, x')*V(x')*psi(x') dx' (Fredholm of the second kind); Born series psi = sum (G_0 V)**n phi; G_0 = e**(i*k*r)/(4*pi*r) up to constants in 3D |
| Love equation (circular plate capacitor) | u(x) - (1/pi)*integral(-1..1) (d/(d**2 + (x - t)**2))*u(t) dt = 1 for -1 <= x <= 1 (d = plate separation / radius), solved by a convergent Neumann series since the kernel norm is below 1 |
| Green function solution of BVPs | boundary value problem -u'' = f, u(0) = u(1) = 0 is equivalent to u(x) = integral(0..1) G(x, t)*f(t) dt with G(x, t) = x*(1 - t) for x <= t, t*(1 - x) for x >= t (compact symmetric positive kernel, eigenvalues 1/(n*pi)**2) |
| Integral equation for eigenvalue problems | Sturm-Liouville problem L y = lambda*w*y with Green function G of L: y(x) = lambda*integral G(x, t)*w(t)*y(t) dt (Fredholm homogeneous equation); eigenvalues 1/mu_n of the compact integral operator |

Fractional Integrals, q-Integrals and Lattice Sums (extension):

| expression | result |
|---|---|
| **Fractional integrals and derivatives (a > 0, Re alpha > 0)** | |
| Riemann-Liouville fractional integral | (I_a+**alpha f)(x) = (1/Gamma(alpha)) integral(a..x) (x - t)**(alpha - 1) f(t) dt; semigroup I**alpha I**beta = I**(alpha + beta); I**1 = ordinary integral |
| Riemann-Liouville integral of a power | I_0+**alpha x**beta = (Gamma(beta + 1)/Gamma(beta + alpha + 1)) x**(beta + alpha) (beta > -1); I**alpha 1 = x**alpha/Gamma(alpha + 1) |
| Riemann-Liouville integral of exponential | I_(-inf)+**alpha e**(lambda*x) = lambda**(-alpha)*e**(lambda*x) (Re lambda > 0): the Weyl-type fractional integral of e**(lambda*x) |
| Riemann-Liouville fractional derivative | D_a+**alpha f = (d/dx)**n I_a+**(n - alpha) f, n = ceil(alpha); D**alpha x**beta = (Gamma(beta + 1)/Gamma(beta - alpha + 1)) x**(beta - alpha); D**alpha 1 = x**(-alpha)/Gamma(1 - alpha) != 0 |
| Caputo fractional derivative | (C D_a+**alpha f)(x) = I_a+**(n - alpha) f**(n) = (1/Gamma(n - alpha)) integral(a..x) (x - t)**(n - alpha - 1) f**(n)(t) dt, n = ceil(alpha); C D**alpha 1 = 0; C D**alpha x**beta = (Gamma(beta + 1)/Gamma(beta - alpha + 1)) x**(beta - alpha) for beta > n - 1 |
| Riemann-Liouville vs Caputo | C D**alpha f = D**alpha (f - sum_(k<n) f**(k)(a)*(x - a)**k/k!); they agree when f**(k)(a) = 0 for k < n |
| Caputo derivative of the exponential and Mittag-Leffler | C D_0+**alpha E_alpha(lambda*x**alpha) = lambda*E_alpha(lambda*x**alpha) with E_alpha(z) = sum_(k>=0) z**k/Gamma(alpha*k + 1); E_1 = e**z, E_2(z) = cosh(sqrt(z)); solution of C D**alpha y = lambda*y, y(0) = 1 |
| Mittag-Leffler function integrals | E_(alpha, beta)(z) = sum_(k>=0) z**k/Gamma(alpha*k + beta); integral(0..inf) e**(-s*t)*t**(beta - 1)*E_(alpha, beta)(lambda*t**alpha) dt = s**(alpha - beta)/(s**alpha - lambda) (Re s > \|lambda\|**(1/alpha)) |
| Weyl fractional integral | (W**(-alpha) f)(x) = (1/Gamma(alpha)) integral(x..inf) (t - x)**(alpha - 1) f(t) dt (right-sided); for periodic f with zero mean the Weyl integral acts on Fourier modes as (i*k)**(-alpha) |
| Liouville left-sided fractional integral on R | I_+**alpha f(x) = (1/Gamma(alpha)) integral(-inf..x) (x - t)**(alpha - 1) f(t) dt; Fourier symbol (i*xi)**(-alpha) |
| Riesz potential | (I_alpha f)(x) = (1/gamma_(n, alpha)) integral_(R**n) f(y)/\|x - y\|**(n - alpha) dy with gamma_(n, alpha) = pi**(n/2)*2**alpha*Gamma(alpha/2)/Gamma((n - alpha)/2) (0 < alpha < n); Fourier symbol \|xi\|**(-alpha); I_2 = (-Laplacian)**(-1) (Newtonian potential) |
| Riesz fractional derivative and fractional Laplacian | (-Delta)**(s) f = F**(-1)[\|xi\|**(2s) f^]; singular integral form (-Delta)**s f(x) = c_(n, s) PV integral (f(x) - f(y))/\|x - y\|**(n + 2*s) dy with c_(n, s) = 4**s*Gamma(n/2 + s)/(pi**(n/2)*\|Gamma(-s)\|) |
| Hadamard fractional integral | (J_0+**alpha f)(x) = (1/Gamma(alpha)) integral(0..x) (ln(x/t))**(alpha - 1) f(t) dt/t (alpha > 0); J_0+**alpha x**beta = beta**(-alpha)*x**beta (beta > 0); generates fractional powers of the dilation operator x*d/dx |
| Erdelyi-Kober integral | (I_(eta, alpha) f)(x) = (x**(-alpha - eta)/Gamma(alpha)) integral(0..x) (x - t)**(alpha - 1)*t**eta*f(t) dt (alpha > 0, eta real); I_(eta, alpha) x**beta = (Gamma(eta + beta + 1)/Gamma(eta + beta + alpha + 1)) x**beta |
| Erdelyi-Kober operator (power-scaled form) | (I**(eta, alpha)_(sigma) f)(x) = (sigma/Gamma(alpha)) x**(-sigma*(eta + alpha)) integral(0..x) (x**sigma - t**sigma)**(alpha - 1)*t**(sigma*eta + sigma - 1)*f(t) dt; composition law I**(eta, alpha) I**(eta + alpha, beta) = I**(eta, alpha + beta) |
| Fractional integral by Mellin transform | Mellin transform M[I_0+**alpha f](s) = (Gamma(1 - alpha - s)/Gamma(1 - s)) M[f](s + alpha) (Re(s + alpha) < 1); Riemann-Liouville integral is a Mellin multiplier |
| Fractional integral of a Gaussian | (1/Gamma(alpha)) integral(0..inf) u**(alpha - 1)*e**(-(x - u)**2) du is a parabolic-cylinder (Hermite/Weber) function of order -alpha (non-elementary for general alpha); alpha = 1: (sqrt(pi)/2)*(1 + erf(x)) |
| Fractional calculus of the Gamma function / beta integrals | integral(0..x) (x - t)**(a - 1)*t**(b - 1) dt = B(a, b)*x**(a + b - 1) (Re a, Re b > 0): the Beta integral underlies the RL power rule |
| Fractional Fundamental theorem | D_a+**alpha I_a+**alpha f = f; I_a+**alpha D_a+**alpha f = f - sum_(k=1..n) ((x - a)**(alpha - k)/Gamma(alpha - k + 1)) * (D**(alpha - k) f)(a+) (n = ceil(alpha)) |
| Fractional Taylor/Leibniz formula | D**alpha (f*g) = sum_(k>=0) binom(alpha, k) D**(alpha - k) f * g**(k) (Leibniz for fractional order); generalized Taylor series f(x) = sum_k c_k (x - a)**(k*alpha) (Caputo / Mittag-Leffler type) |
| Grunwald-Letnikov derivative | D**alpha f(x) = lim_(h->0) h**(-alpha) sum_(k=0..floor((x - a)/h)) (-1)**k*binom(alpha, k)*f(x - k*h); coincides with Riemann-Liouville for f in C**n (weights binom(alpha, k) via Gamma(k - alpha)/(Gamma(-alpha)*k!)) |
| Fractional diffusion kernel | u_t = D_alpha (-Laplacian)**(alpha/2) u has the Fourier solution u^(xi, t) = e**(-D*\|xi\|**alpha*t) (symmetric alpha-stable Levy kernel, 0 < alpha <= 2, alpha = 2: Gaussian, alpha = 1: Cauchy) |
| Fractional integral and Hardy-Littlewood-Sobolev | I_alpha: L**p(R**n) -> L**q(R**n) bounded for 1/q = 1/p - alpha/n, 1 < p < n/alpha (Hardy-Littlewood-Sobolev, fractional integration theorem) |
| Abel integral equation as fractional integral | the Abel equation integral(0..x) u(t)/(x - t)**(1 - alpha) dt = f(x) is I**alpha u = f/Gamma(alpha); solution u = Gamma(alpha)*D**alpha f |
| **Jackson q-integral and q-calculus** | |
| Jackson q-integral (0, x] | integral(0..x) f(t) d_q t = (1 - q)*x*sum_(k=0..inf) q**k*f(q**k*x) (0 < q < 1); integral(0..1) f d_q t -> integral(0..1) f dt as q -> 1 |
| Jackson q-integral (a, b] | integral(a..b) f(t) d_q t = integral(0..b) f d_q t - integral(0..a) f d_q t; infinite range integral(0..inf) f(t) d_q t = (1 - q)*sum_(k=-inf..inf) q**k*f(q**k) |
| q-derivative | D_q f(x) = (f(x) - f(q*x))/((1 - q)*x) (x != 0); D_q x**n = [n]_q*x**(n - 1) with [n]_q = (1 - q**n)/(1 - q); q -> 1 recovers d/dx |
| Fundamental theorem of q-calculus | integral(0..x) D_q f(t) d_q t = f(x) - f(0+) (f continuous at 0); D_q integral(0..x) f d_q t = f(x) |
| q-integral of powers | integral(0..x) t**n d_q t = x**(n + 1)/[n + 1]_q, [n + 1]_q = (1 - q**(n + 1))/(1 - q) (n != -1) |
| q-integral of the q-exponential | e_q(x) = sum x**n/[n]_q! = prod_(k>=0) 1/(1 - (1 - q)*q**k*x) (\|x\| < 1/(1 - q)); D_q e_q(a*x) = a*e_q(a*x); integral(0..x) e_q(t) d_q t = e_q(x) - 1 (with a = 1) |
| q-integration by parts | integral(a..b) f(t)*D_q g(t) d_q t = [f*g]_a^b - integral(a..b) D_q f(t)*g(q*t) d_q t |
| q-Beta integral | B_q(a, b) = integral(0..1) t**(a - 1)*(q*t; q)_inf/(q**b*t; q)_inf d_q t = Gamma_q(a)*Gamma_q(b)/Gamma_q(a + b) with Gamma_q(z) = (q; q)_inf*(1 - q)**(1 - z)/(q**z; q)_inf |
| q-Gamma function | Gamma_q(z + 1) = [z]_q*Gamma_q(z); Gamma_q(n + 1) = [n]_q!; Gamma_q(z) -> Gamma(z) as q -> 1^-; q-Gamma integral Gamma_q(z) = integral(0..1/(1 - q)) t**(z - 1)*E_q(-q*t) d_q t |
| q-Binomial theorem | sum_(n>=0) ((a; q)_n/(q; q)_n) x**n = (a*x; q)_inf/(x; q)_inf (\|x\| < 1, \|q\| < 1); Euler: e_q(x) = 1/(((1 - q)*x; q)_inf), E_q(x) = ((-(1 - q)*x; q)_inf) |
| Askey-Wilson integral | (1/(2*pi)) integral(0..pi) (e**(2*i*t), e**(-2*i*t); q)_inf/prod_(j=1..4) (a_j*e**(i*t), a_j*e**(-i*t); q)_inf dt = (a_1*a_2*a_3*a_4; q)_inf/((q; q)_inf*prod_(j<k) (a_j*a_k; q)_inf) (\|a_j\| < 1, \|q\| < 1) |
| Discrete (sum) calculus | Delta f(x) = f(x + 1) - f(x), sum_(k=a..b-1) Delta f(k) = f(b) - f(a); Delta x**(n falling) = n*x**((n - 1) falling); summation by parts sum f*Delta g = [f*g] - sum Delta f(k)*g(k + 1) |
| **Lattice and Madelung sums as integrals (sums over Z**n excluding the origin)** | |
| Epstein zeta and theta representation | Z(s) = sum'_(n in Z**d) \|n\|**(-2*s) = (pi**s/Gamma(s)) integral(0..inf) t**(s - 1)*(theta(t)**d - 1) dt with theta(t) = sum_(n in Z) e**(-pi*n**2*t); theta(1/t) = sqrt(t)*theta(t) |
| Two-dimensional lattice sum | sum'_((m, n) in Z**2) 1/(m**2 + n**2)**s = 4*zeta(s)*beta(s) (Re s > 1); s = 2: 4*zeta(2)*G = 6.0268120396 (G = Catalan) |
| Alternating 2D lattice sum (2D Madelung) | sum'_((m, n)) (-1)**(m + n)/(m**2 + n**2)**s = -4*eta(s)*beta(s) (s > 1/2); s = 1/2: -1.6155426267 (2D square-lattice Madelung constant) |
| Three-dimensional Madelung constants | sum'_((i, j, k) in Z**3) (-1)**(i + j + k)/sqrt(i**2 + j**2 + k**2) = -1.7475645946 (NaCl); CsCl lattice 1.7626747731 (nearest-neighbour units); zincblende 1.6380550533; wurtzite 1.6413 |
| One-dimensional Madelung sum | sum'_(n in Z) (-1)**n/\|n\| = -2*ln(2) (alternating chain; conditionally convergent: Evjen grouping) |
| Sum over the integers | sum_(n in Z) 1/(n**2 + a**2) = (pi/a)*coth(pi*a) (a > 0); sum_(n in Z) 1/(n + a)**2 = pi**2/sin(pi*a)**2; sum_(n in Z) (-1)**n/(n**2 + a**2) = pi/(a*sinh(pi*a)) |
| Poisson summation formula | sum_(n in Z) f(n) = sum_(k in Z) f^(k) with f^(k) = integral f(x)*e**(-2*pi*i*k*x) dx; sum_(n in Z) e**(-pi*t*n**2) = t**(-1/2)*sum_(k in Z) e**(-pi*k**2/t) |
| Poisson summation applied to a Gaussian lattice sum | sum_(n in Z) e**(-(n + x)**2/(2*s**2)) = sqrt(2*pi)*s*sum_(k in Z) e**(-2*pi**2*s**2*k**2)*e**(2*pi*i*k*x) |
| Ewald summation | sum_R 1/\|r + R\| = sum_R erfc(sqrt(alpha)*\|r + R\|)/\|r + R\| + (4*pi/V) sum_(G != 0) e**(-G**2/(4*alpha) + i*G.r)/G**2 - pi/(V*alpha) (real-space plus reciprocal-space sums with a neutralizing background; uses 1/r = erfc(sqrt(alpha)*r)/r + erf(sqrt(alpha)*r)/r and Poisson summation; V the cell volume, R direct lattice, G reciprocal lattice) |
| Lattice Green function (simple cubic) | G(0) = (1/(2*pi)**3) integral over [-pi, pi]**3 d**3 k/(3 - cos(kx) - cos(ky) - cos(kz)) = W/3 = 0.5054620197 with W the Watson integral below; Polya return probability of the 3D simple random walk p = 1 - 1/W = 0.3405373296; the 2D square-lattice analogue diverges logarithmically (recurrent walk) |
| Watson integrals | (1/pi**3) integral(0..pi)**3 d**3 k/(1 - (cos kx + cos ky + cos kz)/3) = 1.516386059 (simple cubic); Polya random walk return probability p = 1 - 1/1.516386 = 0.3405373296 in 3D; closed form (sqrt(6)/(32*pi**3))*Gamma(1/24)*Gamma(5/24)*Gamma(7/24)*Gamma(11/24) |
| Bloch/Brillouin zone average | (1/V_BZ) integral_BZ f(k) d**d k over the first Brillouin zone; density of states g(E) = (1/V_BZ) integral delta(E - E(k)) d**d k; tight-binding chain E = -2*t*cos(k): g(E) = 1/(pi*sqrt(4*t**2 - E**2)) |

==================== FALLBACK AND APPROXIMATION METHODS: INTEGRALS ====================

Fallback Diagnosis - Which Method Fills Which Rung When No Closed Form Matches (checked in pure Python):

| expression | result |
|---|---|
| **Feature probes (one pass, shared samples)** | |
| Chebyshev-coefficient degree probe | sample f at the 2**k+1 Chebyshev-Lobatto points (k = 3..9), DCT to coefficients a_j, accept when the last three coefficients are below tol*max\|a\|; measured degree needed for 1e-14: e**x 13 (n=16), 1/(1+x**2) 36 (n=64), sin(20x) 47 (n=64), 1/(1+25x**2) 164 (n=256); \|x\| and sqrt(1.0001+x) never converge by n=512 (cost 2n+1 evaluations per level, nested, O(n log n) with an FFT) |
| Coefficient decay law reads the singularity | a_j ~ C*rho**(-j) geometric: analytic, rho = nearest-singularity Bernstein-ellipse parameter (Runge 1/(1+25x**2): poles at +-i/5, rho = 0.2 + sqrt(1.04) = 1.2198); a_j ~ j**(-k-1) algebraic: derivative of order k has a jump or cusp (\|x\|: a_j ~ j**(-2), even j only); no decay below 1e-3: oscillatory or discontinuous, use the oscillation/discontinuity probes |
| Gauss-Legendre error rate from the same rho | error ~ rho**(-2n) (Runge: 8 -> 16 points error 4.1e-2 -> 1.8e-3, ratio per 8 points 23 against rho**(-16) = 0.042 predicted); so the points needed are n = ln(1/tol)/(2 ln rho) |
| Endpoint-exponent probe | on the dyadic ladder of panels [2**-k, 2**-(k-1)] the panel integrals of f = x**a satisfy I_(k+1)/I_k = 2**-(a+1) exactly; for f = x**a*g(x) the ratio tends to it, so a = -1 - log2(I_(k+1)/I_k) selects Gauss-Jacobi, a power substitution or a double-exponential rule |
| Interior-singularity probe | the panel of the adaptive tree whose local error estimate stays largest under bisection locates the point c; split there and treat c as an endpoint. Tanh-sinh through an interior singularity fails (abs(x-1/3)**(-1/2) on [0,1]: errors 2.6e-1, 1.8, 3.5e-1 at levels 3, 5, 7) while the split at 1/3 gives 2.7e-15 |
| Oscillation count probe | count sign changes of f (or of omega*g') on a fine grid; N_osc = omega*(b - a)/(2*pi) cycles for e**(i*omega*g) with g = x; measured for cos(w*x) on [0,1] with Gauss-Legendre: error below 1e-10 needs n = 25 for w = 50 and n = 41 for w = 100 (n about w/2 for 1e-16), while n = w/pi + 4 (about 2 points per cycle) gives only 2.3e-5 and 8.2e-7; rule of thumb n >= w/2 + 10 per unit length |
| Tail-decay probe on infinite range | fit log\|f\| against x, log x: linear (exponential, rate c) selects exp-sinh or Gauss-Laguerre (scale x/c); against log x with slope -p selects algebraic transform x = tan t or x = (1+t)/(1-t); Gauss-Laguerre on 1/(1+x**2) has error 6.1e-2, 2.8e-2, 1.4e-2, 6.6e-3, 3.2e-3 for n = 5..80 (half per doubling: algebraic tail defeats it) |
| Cancellation probe | compute I+ = integral(max(f, 0)) and I- = integral(max(-f, 0)) with the same rule; condition kappa = (I+ + I-)/abs(I+ - I-); expected loss log10(kappa) digits: switch to a positive-weight rule (Gauss, tanh-sinh) or to the analytic rewriting (Filon/Levin) when kappa > 1e6 |
| Conditioning of the rule itself | condition number = sum of absolute weights / (b - a): Gauss and Clenshaw-Curtis 1.0 (all weights positive), closed Newton-Cotes n = 8: 2.90, n = 14: 40.7, n = 20: 1088, n = 30: 4.2e5, n = 40: 2.2e8; any rule with condition above 1e4 is excluded from the ladder |
| **Selection table: feature -> method (fills the rung)** | |
| Smooth analytic, finite interval | N2 Gauss-Legendre or Clenshaw-Curtis with the degree from the Chebyshev probe; cost n evaluations, error rho**(-2n) |
| Analytic periodic or on the whole line | trapezoid rule (not a Gauss rule): error exp(-2*pi*d/h) for strip half-width d; nothing beats it per node |
| Endpoint algebraic or logarithmic singularity | tanh-sinh (N4) or Gauss-Jacobi/Gauss-log product rule with exact singular weight; measured 49 nodes give 1e-13 for ln x, x**-0.9 |
| Singularity exponent below -0.98 | double-exponential truncation fails (see the truncation entry); substitute x = t**m with m = 1/(a+1) first, or integrate the singular part analytically (Frobenius expansion) |
| Many mild singularities or unknown structure | N3 global adaptive Gauss-Kronrod 7-15 with epsilon-algorithm (QAGS) and a priority queue on the local error estimate |
| Oscillatory finite interval | Levin collocation or Filon-type with endpoint-derivative moments; cost independent of omega |
| Oscillatory semi-infinite | integrate between zeros and extrapolate (Wynn epsilon or Levin u), or rotate the contour (numerical steepest descent) |
| Principal value | Hunter Gauss rule (exact to degree 2n) or singularity subtraction; Hadamard finite part by differentiating the PV rule or subtracting two Taylor terms |
| Dimension 2 to 7, smooth | Genz-Malik degree-7 embedded rule with fourth-difference axis selection; simplex: Grundmann-Moller |
| Dimension above 7, smooth and low effective dimension | rank-1 lattice (CBC) or Sobol with Brownian-bridge/PCA ordering; anisotropic Smolyak up to about d = 10 |
| Dimension above 7, rough or probabilistic | MC with importance sampling or MLMC; seed stated and standard error reported |
| Only samples available | spline/Gregory corrected trapezoid (known grid) or Bayesian quadrature (expensive evaluations, noise) |
| Rigorous bound requested | Taylor-model or derivative-enclosure Gauss error bound; floating-point answers are stamped Quadrature with err_is_rigorous = 0 |
| **Stopping and stamp rules** | |
| Two-method comparison stop | accept only when two independent rules (different node sets) agree within tol: e.g. G7 against K15 on the same panel, or tanh-sinh level L against L-1; the second-difference estimate is honest only after convergence is observed (digits roughly double per DE level) |
| Digit-doubling check | DE level difference e_L = abs(T_L - T_(L-1)) must satisfy e_L ~ e_(L-1)**2 in the converged regime; if the ratio of log e stalls (~1) the rule is not in its asymptotic regime: refine or change rule |
| False-convergence guard | a rule that samples a function only at points where it is almost zero reports success with a wrong value (adaptive Simpson on exp(-1e4*(x-0.3)**2) over [0,1]: returns 4.9e-12, true 1.772e-2); require a minimum of 2 levels beyond the first agreement and a random-offset check point (two shifted copies of the rule must agree) |

Fallback Double-Exponential and Sinc Quadrature - Implementation Details and Failure Modes (checked in pure Python):

| expression | result |
|---|---|
| **Tanh-sinh implementation** | |
| Tanh-sinh nodes and weights in complementary form | x(t) = 1/(1 + exp(-pi*sinh t)), 1 - x(t) = 1/(1 + exp(pi*sinh t)) computed separately, weight w(t) = pi*cosh(t)*x*(1 - x); I = h*sum_k w(k*h)*f(x_k, 1 - x_k) on [0, 1]; the integrand receives both x and 1 - x |
| Why the complement is mandatory | forming 1 - x in floating point returns exactly 0 for t above about 3.2 and gives a division by zero or nan for f = 1/sqrt(x*(1 - x)); with the complement the same rule returns pi to 1e-15 from level 2 (49 nodes) |
| Measured digits per level (h = 2**-L, 13 -> 781 nodes) | ln x: errors 2.4e-2, 1.0e-5, 1.5e-13, 0 for L = 0..3; x**-0.9: 2.5e-3, 3.2e-7, 3.6e-15 (L = 2, 49 nodes); sqrt(x): 2.0e-2, 8.1e-6, 1.7e-13, 2e-16; ln x/sqrt(1 - x): 5.1e-3, 1.8e-6, 1.2e-14; the digit count roughly doubles per level (e_L ~ e_(L-1)**2) |
| Node count law | nodes = 2*t_max/h + 1 with t_max about 6.5 for double precision (x reaches 1e-300); h halving doubles the nodes and doubles the correct digits: error O(exp(-c*N/ln N)) for f analytic on the open interval |
| Truncation range and the exponent limit | the sum is cut when exp(-pi*sinh t) underflows (u = pi*sinh t above 700); the omitted mass for f = x**a is about (e**-700)**(a+1)/(a+1): for a = -0.99 it is 100*e**-7 = 9.1e-2 (measured error 9.0e-2 at every level); for a = -0.9 it is 1e-30 (invisible) |
| Fix for exponents near -1 | integrate in the variable s = x**(a+1) (the substitution maps x**a dx to ds/(a+1)), or add the analytic tail 100*x_min**0.01 for the cut part |
| Interior singularity or kink | the double-exponential decay is at the endpoints only; a singularity inside the interval is a failure (errors up to 1.8 above): split at it so it becomes an endpoint |
| Oscillatory integrand | tanh-sinh sums 2**L*13 values of a function with many sign changes: error stays at the cancellation level; use Filon/Levin or Ooura-Mori |
| Nested levels reuse | level L+1 adds only the odd nodes: total cost of a level sequence equals the cost of the finest level plus 0 recomputation; the level-to-level difference is the error estimate (conservative by one level) |
| Weights positive, no cancellation | all weights are positive so the rule has condition number 1 and loses no digits to the weights |
| **Exp-sinh and sinh-sinh implementation** | |
| Exp-sinh on [0, inf) | x = exp((pi/2)*sinh t), dx = (pi/2)*cosh(t)*x dt; for integrands decaying like exp(-x): int e**-x/sqrt(x) = sqrt(pi) with errors 1.3e-4, 3.4e-6, 2.5e-11, 9e-16 at levels 1..4; 1/(1+x**2): 1e-8 at level 1, 4e-16 at level 2 |
| Exp-sinh with slow algebraic decay | (1+x)**-1.1 on [0, inf) (exact value 10): error 5e-8 at level 1 then 1e-14, 2e-14, 6e-14, 1e-13 at levels 2..5: slow decay needs x up to e**(pi/2*sinh 6) so weights times values reach the cancellation floor of 1e-13; rescale x = s*u with s the decay scale |
| Exp-sinh with exponential decay rate c | for f ~ e**(-c*x) the scale x = (1/c)*exp(...) should be used; otherwise the nodes sit at the wrong magnitude and levels are wasted |
| Sinh-sinh on (-inf, inf) | x = sinh((pi/2)*sinh t), weight (pi/2)*cosh(t)*cosh((pi/2)*sinh t); e**(-x**2) -> sqrt(pi) with errors 5.6e-2, 3.8e-5, 3.6e-7, 1.5e-12, 2e-16 at levels 1..5; 1/(1+x**2) -> pi: 2e-8 at level 1, 4e-16 at level 2 |
| Cost versus Gauss-Hermite on the line | for e**(-x**2) Gauss-Hermite with 20 points is exact to 1e-14 (degree 39), sinh-sinh needs 2*4/2**-5 = 257 nodes for 1e-16: DE is the safe default for unknown decay, Gauss-Hermite the cheap rule for a known Gaussian weight |
| **Trapezoid on the real line and Sinc** | |
| Trapezoid on R error law | integral over R minus h*sum f(k*h) = O(exp(-2*pi*d/h)) for f analytic in the strip abs(Im z) < d with integrable boundary values; for the Gaussian the leading error is 2*sqrt(pi)*exp(-pi**2/h**2): measured 1.834e-4 (h = 1), 6.34e-9 (h = 0.7), predicted equal to 4 digits |
| Step choice from the strip | h = 2*pi*d/ln(1/tol) gives the error tol; for the Gaussian the formula is replaced by exp(-pi**2/h**2) and h = 0.5 already reaches 1e-16 (2 nodes per unit length; measured 2.2e-16) |
| Single versus double exponential, same integrand | for int_0^1 ln x dx with x = 1/(1+exp(-t)) (single exponential, Sinc): 21, 41, 81, 161 nodes give 1.1e-2, 1.5e-3, 3.0e-7, 2.7e-15; tanh-sinh gives 1.5e-13 with 49 nodes and below 1e-16 with 97: error exp(-c*sqrt(N)) against exp(-c*N/ln N) |
| Sinc error exponent | for f analytic in the strip of half-width d with endpoint algebraic behaviour exponent alpha: Sinc error exp(-sqrt(pi*d*alpha*N)) with h = sqrt(pi*d/(alpha*N)); double-exponential error exp(-c*N/ln N) (Stenger; Takahasi-Mori, Sugihara) |
| Ooura-Mori transform for Fourier integrals | int_0^inf f(x)*sin(omega*x) dx with x = M*psi(t)/omega with a double-exponentially saturating psi (psi(t) -> t for t -> +inf and -> 0 double-exponentially for t -> -inf), M = pi/h: nodes approach the zeros of sin double-exponentially so the alternating tail terms are weighted away; convergence O(exp(-c*N/ln N)) for f algebraically decaying and analytic (textbook statement, Ooura-Mori 1999) |
| Ogata Hankel quadrature with Bessel zeros | int_0^inf f(x)*J_nu(x) dx ~ pi*sum_k w_k*f(pi*psi(h*xi_k)/h)*J_nu(pi*psi(h*xi_k)/h)*psi'(h*xi_k), xi_k = j_(nu,k)/pi, w_k = Y_nu(pi*xi_k)/J_(nu+1)(pi*xi_k), psi(t) = t*tanh((pi/2)*sinh t); for nu = 1/2 (closed-form Bessel) and f = x**(3/2)/(1+x**2): errors 2.3e-2, 1.1e-2, 5.6e-4, 3.0e-5 for h = 0.2, 0.1, 0.05, 0.025 (converging, not yet in the geometric regime at these h) |
| Ogata weights at nu = 1/2 | w_k = 1 for every k (Y_(1/2)(k*pi)/J_(3/2)(k*pi) = 1): a closed-form check of an implementation before using nu = 0 |

Fallback Adaptive Kronrod, Nested Rules and Epsilon-Algorithm Extrapolation (QUADPACK-style, checked in pure Python):

| expression | result |
|---|---|
| **Gauss-Kronrod panel and error estimate** | |
| G7-K15 panel arithmetic | K15 nodes x_j (8 values, x_7 = 0) and weights from the Kronrod table, G7 embedded on the 7 odd-indexed nodes; 15 evaluations per panel give both values; verified exactness of K15 to degree 22 (x**22 error 4e-17) and failure at degree 24 (error 5.7e-9 on [-1, 1]) |
| QUADPACK error scaling | raw estimate e = abs(K15 - G7)*h; reported error = resasc*min(1, (200*e/resasc)**1.5) with resasc = h*sum w_j*abs(f_j - mean): the 1.5 power encodes that the Gauss error is much smaller than e when e is small (superlinear estimate), and the min() keeps the cap at resasc for unresolved panels |
| Higher-order Kronrod panels | G10-K21 (QAGS default), G15-K31, G20-K41, G25-K51, G30-K61: select by key = 1..6; use G7-K15 for oscillatory or singular integrands (more panels), K61 for smooth ones (fewer panels); cost 2n+1 per panel |
| Kronrod extension existence | the 2n+1 point Kronrod extension of an n-point Gauss rule has real interior nodes and positive weights for Legendre and Gegenbauer weights; for Gauss-Hermite and Gauss-Laguerre weights the extension fails for n large (Kahaner-Monegato), so adaptive error estimation on infinite ranges uses the transformed finite-interval rule (QAGI) |
| Patterson nested sequence | add 2n+2 nodes to a (2n+1)-point Gauss-Kronrod rule repeatedly: 1, 3, 7, 15, 31, 63, 127, 255, 511 points with degrees of exactness 1, 5, 11, 23, 47, 95, 191, 383, 767 (QNG uses the 21, 43, 87-point members); all nodes of a member are reused by the next member |
| **Global adaptive loop (QAG)** | |
| Priority-queue bisection | keep the interval list ordered by local error; bisect the worst panel, recompute both halves with the same rule, update total = total - old + left + right and err = err - old_err + left_err + right_err; stop when err <= max(abs_tol, rel_tol*abs(total)); cost O(log m) per step with a heap and 30 evaluations per bisection with K15 |
| Measured cost on endpoint singularities | x**-0.9 on [0, 1]: 6015 evaluations (200 bisections) for 1e-6 and 11535 (384 bisections) for 1e-10: bisection halves toward the singularity, one panel per factor 2**-0.1, geometrically many panels; ln x/sqrt(x): 1305 and 2205 evaluations; sqrt(x): 195 and 465 |
| True error versus estimate | measured true/estimate ratios: sqrt(x) 2.6e-8 true against 4.5e-7 estimated; ln x/sqrt(x) 6.2e-7 against 8.8e-7; x**-0.9 4.7e-6 against 9.5e-7 (estimate below the true error by 5x): the estimate is only a heuristic when a singularity dominates, which is why QAGS adds the extrapolation test below |
| Adaptive Simpson failure | 3-sample start accepts a narrow peak as zero: exp(-1e4*(x-0.3)**2) on [0, 1] returns 4.9e-12 with the 15*tol test passed, true value sqrt(pi)/100 = 1.7725e-2; the same integrand on adaptive G7-K15 returns 1.7725e-2 (195 evaluations): 15 samples per panel are the minimum sampling for a peak of width 1e-2 |
| Peak narrower than the panel sampling | a Gaussian of width 1e-3 inside one K15 panel is found only because its weight shows in a node; guarantee requires either a known scale (initial panelization at the scale) or two random shifts of the initial panels |
| **Epsilon algorithm extrapolation (QAGS)** | |
| Wynn epsilon recurrence | eps_(-1)^(n) = 0, eps_0^(n) = S_n, eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)); the even columns eps_(2k)^(n) are the Shanks transforms e_k(S_n): exact for sequences S_n = S + sum_(i=1..k) a_i*r_i**n (k geometric terms); cost O(m**2) for m terms, 3 flops per entry |
| Why it fits endpoint singularities | the integrals over [2**-j, 1] of x**-0.9 form a geometric sequence in j: 12 dyadic K15 panels (180 evaluations) give raw error 4.35 and eps_2 error 8e-14; for ln x/sqrt(x) the same ladder gives 3.2e-1 raw, 3.1e-2 at eps_2, 5e-14 at eps_4: the 180 evaluations replace the 6015 of plain bisection |
| QAGS bookkeeping | after each bisection level the sum of the large intervals (those not yet small enough to be in the tail class) is appended to the extrapolation table; the table holds 50 entries; extrapolation is used only if the extrapolated change is smaller than the unextrapolated estimate in the last three steps (roundoff and divergence tests) |
| Noise amplification | the denominator eps_k^(n+1) - eps_k^(n) is a difference of noisy values: noise of size delta in S_n produces noise delta/(difference)**2 in the next column; stop at the column of smallest successive change (measured on sin(x)/x cycle sums: eps columns reach 1e-12 then stagnate) and guard 1/0 by returning the previous column |
| Levin u-transform alternative | T_k^(n) = sum_(j=0..k) (-1)**j*binom(k, j)*((n + j + beta)/(n + k + beta))**(k-1)*S_(n+j)/omega_(n+j) divided by the same sum without S, omega_n = (n + beta)*(S_n - S_(n-1)); on the 16 half-cycle partial integrals of sin(x)/x (value pi/2): k = 4, 8, 10, 12 give 3.2e-5, 2.8e-10, 5.4e-14, 8.9e-16 (better than Wynn for alternating series with unknown rate) |
| Sidi mW and W transforms | for integrals int_0^inf f(x)*e**(i*omega*x) dx with f algebraic at infinity the partial integrals between zeros obey an asymptotic form A(x_n) = I + x_n*sum_k beta_k/x_n**k; the W transform solves for I exactly using the integrand value at x_n and is the standard fallback when Levin stagnates (textbook statement, Sidi) |
| Euler transformation of alternating tails | repeated averaging of consecutive partial sums (binomial) gains a constant factor per averaging for smooth alternating terms: use it only as a cheap baseline against Wynn on sign-alternating cycle integrals |
| **Clenshaw-Curtis and Fejer rules** | |
| CC weights by cosine sums | n even, nodes cos(k*pi/n): w_k = (c_k/n)*sum_(j=0..n/2) b_j/(1 - 4*j**2)*cos(2*j*k*pi/n), c = 1 at the ends, 2 inside, b_j = 1 at j = 0, n/2, 2 elsewhere; weights all positive, minimum 1.59e-2 (n = 8), 2.44e-4 (n = 64) |
| CC weights by FFT (Waldvogel) | the same weights from one real FFT of length n in O(n log n); Fejer-1 and Fejer-2 weights by the same trick; usable for n above 1e5 where the O(n**2) sum is too slow |
| CC degree of exactness | n+1 nodes integrate degree n exactly (n = 16: x**16 error 4e-17, x**17 5e-17, x**18 3.1e-8); for analytic f the worst case is Gauss with about half the nodes (degree 2n-1 against n); measured on e**x: CC with 9 points 2.0e-11 against Gauss with 5 points 8.2e-10, both 4.4e-16 at 17 and 9 points |
| CC on non-smooth integrands | CC is better than Gauss for abs(x): error 6.45e-3, 1.61e-3, 4.0e-4, 1.0e-4 at n = 16, 32, 64, 128 (O(n**-2)); Trefethen: for integrands with limited smoothness CC and Gauss are equal, the 2n-degree advantage of Gauss exists only for analytic f |
| Nested doubling | CC node sets for n and 2n share all nodes of n: the error estimate by n against 2n costs only n new evaluations; Gauss-Legendre sets are never nested |
| **Gauss node computation costs** | |
| Newton on Legendre nodes | initial guess x_i = cos(pi*(i - 1/4)/(n + 1/2)), then Newton with the three-term recurrence: measured mean 3.8, 3.24, 3.01 iterations for n = 10, 50, 200 (maximum 4), cost O(n) per iteration per node, total O(n**2) |
| Glaser-Liu-Rokhlin and Bogaert | GLR O(n) via Taylor stepping of the Legendre ODE from the origin; Bogaert (2014) asymptotic expansions give each node and weight in O(1) with 1e-16 accuracy for n above about 100: use for very large n |
| Romberg diagonal on smooth and singular integrands | exp(x) on [0, 1]: diagonal errors 1.4e-1, 5.8e-4, 8.6e-7, 3.4e-10, 3.3e-14, 2.2e-16 (k = 0..5, 2**k panels); sqrt(x): 1.7e-1, 2.9e-2, 8.9e-3, 3.1e-3, 1.1e-3, 3.8e-4, 1.3e-4, 4.7e-5, 1.7e-5: ratio 2.8 per row = order 1.5, Richardson with the h**2 assumption never improves it |
| Richardson with the correct exponent | for f = sqrt(x) the trapezoid error expansion starts at h**1.5 (coefficient zeta(-1/2) = -0.207886, measured (T - I)/h**1.5 = -0.1975, -0.2027, -0.2053 for n = 16, 64, 256); eliminating h**1.5 gives 2.6e-5, 6.5e-6, 1.6e-6 against 4.5e-4, 1.6e-4, 5.6e-5 for the wrong exponent 2 and 1.1e-3, 4.0e-4, 1.4e-4 raw |

Fallback Generalized Gauss Rules, Moment-Based Construction and Singular Weights (checked in pure Python):

| expression | result |
|---|---|
| **Jacobi-matrix construction (Golub-Welsch)** | |
| Eigenvalue construction | nodes = eigenvalues of the symmetric tridiagonal Jacobi matrix J_n (diagonal alpha_k, off-diagonal sqrt(beta_k)), weights w_i = mu_0*(first component of the i-th normalized eigenvector)**2; implemented with implicit QL (tqli) in O(n**2) with only the first eigenvector row tracked; reproduces the Newton-computed Legendre n = 8 weights to 4e-16 |
| Recurrence coefficients verified | Legendre alpha_k = 0, beta_k = k**2/(4*k**2 - 1), mu_0 = 2; Hermite alpha_k = 0, beta_k = k/2, mu_0 = sqrt(pi); Laguerre(a) alpha_k = 2k + 1 + a, beta_k = k*(k + a), mu_0 = Gamma(a + 1); Jacobi(a, b) alpha_0 = (b - a)/(a + b + 2), alpha_k = (b**2 - a**2)/((2k + a + b)*(2k + a + b + 2)), beta_k = 4*k*(k + a)*(k + b)*(k + a + b)/((2k + a + b)**2*(2k + a + b + 1)*(2k + a + b - 1)), mu_0 = 2**(a+b+1)*Gamma(a+1)*Gamma(b+1)/Gamma(a+b+2); each checked by exact integration of monomials to degree 2n - 1 |
| Gauss-Hermite n = 20 | extreme node 5.387480890011, smallest weight 2.2294e-13, sum of weights equals sqrt(pi) to 2e-16, exact to degree 2n - 1 = 39 (x**38 checked, relative error 1e-14); weights underflow double precision for n of a few hundred: carry w_i*exp(x_i**2) instead and divide the integrand by the Gaussian |
| Gauss-Laguerre n = 15 | weights sum to 1 within 1e-15, exact for x**29*exp(-x) to 4e-15; for large n the smallest weights underflow (use scaled weights w*exp(x)) |
| Gauss-Jacobi for endpoint singularities | weight (1 - x)**a*(1 + x)**b with a = -0.9, b = 0: error for cos(x)*(1 - x)**-0.9 on [-1, 1] (reference 6.62139333914629): n = 4: 5.7e-7, n = 6: 3.0e-12, n = 8: 1.8e-15; plain Gauss-Legendre with 8, 16, 64, 256 points leaves errors 3.3, 2.9, 2.2, 1.7 (order n**(-(2(a+1))) = n**-0.2) |
| Error law of Gauss rules with a weight | n-point rule, f analytic in the Bernstein ellipse of parameter rho: error O(rho**(-2n)) independent of the singular weight; for f with an endpoint singularity of its own (not in the weight) the order drops to n**(-2(alpha+1)) |
| **Orthogonal polynomials from moments** | |
| Chebyshev algorithm (ordinary moments) | from moments m_0..m_(2n-1) the recurrence coefficients: sigma_(k,l) = sigma_(k-1,l+1) - alpha_(k-1)*sigma_(k-1,l) - beta_(k-1)*sigma_(k-2,l), alpha_k = sigma_(k,k+1)/sigma_(k,k) - sigma_(k-1,k)/sigma_(k-1,k-1), beta_k = sigma_(k,k)/sigma_(k-1,k-1); exact in rational arithmetic |
| Gauss rule for the weight -ln x on (0, 1) | moments m_k = 1/(k + 1)**2 give 6 nodes 0.021634, 0.129583, 0.314020, 0.538657, 0.756915, 0.922669; exact for x**k, k <= 11 (errors 1e-17), fails at k = 12 (4.1e-8); int_0^1 (-ln x) e**x dx: errors 1.8e-4, 3.7e-7, 4.1e-10, 8.9e-16 for n = 2, 3, 4, 6, while plain 6-point Gauss-Legendre has 1.5e-2 and 24 points 1.1e-3 (the logarithm limits Gauss-Legendre to O(n**-2)) |
| Ill-conditioning of ordinary moments | the map from moments to recurrence coefficients is exponentially ill-conditioned (Gautschi): in double precision the Chebyshev algorithm on m_k = 1/(k+1)**2 has coefficient error 3e-11 (n = 6), 1.4e-5 (n = 10), 2.5 (n = 14), 4.1 (n = 18): do not use it above n = 8 in floating point |
| Stable replacements | modified Chebyshev algorithm with modified moments (Legendre or Chebyshev polynomial moments, error growth only polynomial), discretized Stieltjes procedure, or the Lanczos/RKPW algorithm on a discrete measure built by a fine composite Gauss rule; costs O(n*N) with N discrete points |
| Product (Gaussian) rule for logarithmic weights | weight -ln x on (0, 1), weight x**a*(-ln x)**b or ln(1/x)*x**a: generalized Gaussian rules (Gautschi, Ma-Rokhlin-Wandzura, Yarvin-Rokhlin) for singularities of type x**a*ln x use about n = 8..30 nodes for 1e-15 independent of the singularity |
| Generalized Gaussian quadrature for singular functions | nodes and weights chosen to integrate a Chebyshev system (x**a_k and x**b_k*ln x) exactly: n nodes integrate 2n of them on [0, 1]; precomputed tables for log, x**a and x**a*ln x are the fast path of boundary-integral solvers |
| Alpert and Kapur-Rokhlin end corrections | trapezoid with end-correction weights for integrands with x**a or ln x singularities at an endpoint: Alpert hybrid rules of order 2, 4, 6, 8.. add a few to a few tens of auxiliary nodes near the singular end and leave the uniform interior grid untouched; Kapur-Rokhlin corrections for log singularities have order 2, 6, 10 (textbook statements) |
| Telles and polynomial endpoint transformations | x = t**m with m >= (p + 1)/(a + 1) turns x**a dx into t**(m*(a+1) - 1) dt, an integrand of class C**p; Telles cubic transform for a near-singularity concentrates nodes near the singular point (use when the singular point lies just outside the interval) |
| **Gauss rules on unbounded ranges** | |
| Adaptive (Laplace-centered) Gauss-Hermite | substitute x = mu + sqrt(2)*sigma*t with mu the integrand mode and sigma**-2 = -(ln f)''(mu): for exp(-50*(x-3)**2) plain 20-point Gauss-Hermite returns 5.99e-2 against the exact 0.2506628 (centered at 0 the nodes miss the peak), the adaptive rule returns 0.2506628275 (exact to 10 digits) |
| Hermite on non-smooth integrands | integral of abs(x)*exp(-x**2) = 1: errors 4.3e-2, 2.1e-2, 1.0e-2, 5.2e-3 for n = 10, 20, 40, 80 (order n**-1): a kink defeats Gauss: split at the kink (here int_0^inf x*exp(-x**2) dx = 1/2 is one Gauss-Laguerre node after u = x**2) |
| Laguerre on algebraic tails | int_0^inf 1/(1+x**2): error 6.1e-2, 2.8e-2, 1.4e-2, 6.6e-3, 3.2e-3 (n = 5..80) because the integrand times exp(x) is not a polynomial-like function; the substitution x = tan t turns it into a constant and Gauss-Legendre is exact (2e-16) with 5 nodes |
| Gaussian expectations in d dimensions | E[g(Z)] for Z standard normal in R**d with tensor Gauss-Hermite uses n**d points: exact to degree 2n - 1 per coordinate; use sparse Smolyak-Gauss-Hermite or QMC with the inverse normal map above d = 4 |
| Gauss rules for matrix functions | u**T*f(A)*u = sum_i w_i*f(theta_i) with theta_i the eigenvalues of the Lanczos tridiagonal T_k (k steps on A and u) and w_i the squared first eigenvector components times norm(u)**2: exact for polynomials of degree 2k - 1 in A; error estimate by the Gauss-Radau rule (prescribed node at an eigenvalue bound) bracketing the value (Golub-Meurant) |

Fallback Highly Oscillatory Integrals - Levin, Filon-Type, Steepest Descent and Extrapolation (checked in pure Python):

| expression | result |
|---|---|
| **Failure of fixed rules** | |
| Gauss-Legendre against the frequency | int_0^1 e**x*e**(i*w*x) dx (exact (e**(1+i*w) - 1)/(1 + i*w)): 20 points give 6.3e-16 at w = 10 but 6.3e-1 at w = 100 and 2.1e-1 at w = 1000; 60 points give 1e-15 at w = 100 and still 2.3e-1 at w = 1000: the node count must grow like w/2 (cost O(w), error independent of smoothness) |
| Cost model of the fallback family | Levin and Filon-type cost O(1) or O(log w) in w and their error decreases with w (see rows below); steepest descent likewise; generic quadrature costs O(w) evaluations |
| **Levin collocation implementation** | |
| Method | int_a^b f(x)*e**(i*w*g(x)) dx = [p(x)*e**(i*w*g(x))]_a^b with p solving p' + i*w*g'(x)*p = f; expand p in n Chebyshev polynomials T_j on the interval and collocate at the n Chebyshev-Lobatto points: one dense complex solve of size n (cost O(n**3), n = 4..12) |
| Measured errors, g = x, f = e**x | n = 4: 3.1e-4 (w = 10), 2.6e-6 (100), 2.3e-8 (1000), 4.8e-11 (10000); n = 8: 3.8e-10, 1.3e-11, 1.2e-13, 2.4e-16; n = 12: 0 to 3.5e-18 for w = 10..10000: error falls as w grows (p is smooth, about f/(i*w*g')) |
| Nonlinear phase | g = x**2 + x, f = e**x, n = 10 nodes: errors 6.1e-8 (w = 50) and 7.4e-10 (w = 500) against a 1500-point reference |
| Failure at stationary points | when g' has a zero in [a, b] the ODE for p is singular there: int_(-1)^1 e**(i*w*x**2) dx with Levin n = 14 has errors 3.8e-1, 1.8e-1, 8.9e-2 for w = 20, 100, 400: split at the stationary point and use an endpoint expansion plus the stationary term, or the steepest-descent rule |
| Collocation system | the matrix is (2/(b - a))*D + i*w*diag(g'(x_k)) with D the Chebyshev differentiation matrix: for small w it degenerates to differentiation (which annihilates constants), so use a plain Gauss rule below w of order n and Levin above; solve with pivoted complex LU |
| Levin-type for Bessel and vector kernels | for kernels y' = A(x)*y (e.g. Bessel pairs, Airy) the Levin ODE becomes a vector system p' + A**T p = f with collocation of a vector p; applicable to oscillators with known first-order system (Olver) |
| **Filon-type and asymptotic endpoint expansions** | |
| Endpoint asymptotic series | int_0^1 f*e**(i*w*x) dx ~ sum_(m=0..M) (-1)**m/(i*w)**(m+1)*(f**(m)(1)*e**(i*w) - f**(m)(0)): error O(w**(-M-2)); f = e**x measured: w = 50: M = 0: 7.1e-4, 1: 1.4e-5, 2: 2.8e-7, 4: 1.1e-10, 8: 2.0e-17; w = 10 needs M = 8 to reach 3.6e-10 (asymptotic: do not take M above w) |
| Filon-type (Iserles-Norsett) | replace f by the Hermite interpolant matching f, f', ..., f**(s-1) at both endpoints (and optional interior nodes) and integrate the polynomial times e**(i*w*g) exactly via moments: error O(w**(-s-1)), independent of the number of oscillations; the moments mu_k = int x**k*e**(i*w*x) dx are computed by the recurrence mu_k = (e**(i*w) - k*mu_(k-1))/(i*w) |
| Moment recurrence stability | forward moment recurrence mu_k = (e**(i*w) - k*mu_(k-1))/(i*w) amplifies error by k/w per step: stable for w above k, unstable for w below the degree: use Oliver backward recurrence for Chebyshev moments or switch to Levin there |
| Classical Filon (Simpson-based) | int f*cos(w*x) with f replaced by a quadratic over each pair of panels, weights alpha, beta, gamma functions of theta = w*h; for theta -> 0 reduces to Simpson; error O(h**4*f'''') independent of w for fixed theta; for abs(theta) below about 1/6 the weights alpha, beta, gamma must be evaluated by their Taylor series to avoid cancellation (catalog: Filon quadrature) |
| Filon-Clenshaw-Curtis | f interpolated at Chebyshev points (Dominguez-Graham-Smyshlyaev), modified moments int T_j(x)*e**(i*w*x) dx by a stable three-term recurrence; error O(w**-2) at fixed n and exponentially small in n for analytic f; cost O(n log n + moments) |
| **Numerical steepest descent** | |
| Contour deformation for amplitude f analytic | int_0^1 f(x)*e**(i*w*x) dx = int_0^(i*inf) - int_1^(1+i*inf): both pieces are exponentially decaying: (i/w)*int_0^inf f(i*p/w)*e**-p dp - e**(i*w)*(i/w)*int_0^inf f(1 + i*p/w)*e**-p dp, each by n-point Gauss-Laguerre; cost 2n evaluations independent of w |
| Measured accuracy for f = 1/(1+x) | n = 8 and 16 Gauss-Laguerre nodes: errors 9.4e-8 and 6.0e-11 at w = 5; 1.5e-14 and 3.5e-17 at w = 20; 1.2e-16 at w = 100 and 1.7e-15 at w = 1000: accuracy improves with w (the pole at x = -1 is far from the steepest-descent paths in scaled variable) |
| Airy function by contour | Ai(x) = (1/(2*pi*i))*int exp(t**3/3 - x*t) dt over the contour from infinity*exp(-i*pi/3) to infinity*exp(i*pi/3), parametrized t = r*exp(+-i*pi/3) so that t**3 = -r**3: 120-point Gauss-Legendre on r in [0, 7] gives Ai(0) = 0.355028053887817, Ai(1) = 0.135292416312881 (to 1e-15) and Ai(-2) = 0.22740742820169, where the real-line oscillatory integral is conditionally convergent |
| Coalescing stationary points (uniform asymptotics) | int exp(i*w*(t**3/3 + a*t)) dt = 2*pi*w**(-1/3)*Ai(a*w**(2/3)): near-degenerate stationary points (a -> 0) need the Airy-type uniform expansion (Bleistein-Handelsman); the plain stationary-phase sum has terms 1/sqrt(abs(g'')) blowing up as a -> 0 |
| Stationary point plus endpoints | int_(-1)^1 e**(i*w*x**2) dx ~ sqrt(pi/w)*e**(i*pi/4) + e**(i*w)/(i*w): errors 5.0e-2, 1.0e-2, 2.5e-3 with the stationary term alone (O(1/w)) and 1.2e-3, 5.0e-5, 3.1e-6 with the endpoint term added (O(w**-2)) at w = 20, 100, 400 |
| Path choice rule | from each endpoint or stationary point follow the steepest-descent path of Re(i*g): the path along which Im(g) = const gives a monotone integrand and Gauss-Laguerre in the variable s = Re(i*g) - Re(i*g(point)); poles crossed during deformation contribute their residues (add by Cauchy) |
| **Extrapolation on oscillatory infinite integrals** | |
| Wynn on half-period integrals (QAWF-like) | int_0^inf cos(x)/(1 + x**2) dx = pi/(2e) = 0.57786367489546: partial integrals over [(k - 1/2)*pi, (k + 1/2)*pi] (16-point Gauss each) have error 4.2e-4 after 16 cycles; the Wynn epsilon table gives 1.1e-6, 1.2e-8, 3.5e-10, 2.3e-11, 3.3e-12, 9.3e-13, 5.1e-13 for even columns (roundoff floor 1e-13) |
| Wynn on sin(x)/x | partial integrals over [k*pi, (k+1)*pi]: 16 cycles give 2.0e-2 error; eps columns 2.3e-5, 1.5e-7, 2.7e-9, 1.3e-10, 1.3e-11, 2.8e-12, 1.2e-12 (value pi/2); the Levin u-transform with k = 12 reaches 8.9e-16 |
| Choice of cycle boundaries | integrate between consecutive zeros (or half-periods of the phase) so the partial sums alternate with a smooth envelope: a regular alternating sequence is exactly what Shanks and Levin accelerate |
| Fourier integrals of nonsmooth amplitude | an amplitude with an algebraic endpoint singularity x**a gives terms w**(-a-1)*Gamma(a+1)*e**(i*pi*(a+1)/2): handle with a Gauss-Jacobi Filon rule (weight x**a) and endpoint expansions with half-integer powers |
| Bessel-kernel integrals at large argument | int f(x)*J_nu(w*x) dx: write J_nu = (H1 + H2)/2 and rotate each Hankel part to the upper and lower half plane (exponential decay), or use Ogata with the Bessel zeros (see double-exponential chapter) or FFTLog (log-spaced FFT of the Mellin-convolution form) for transforms over many decades |
| Quasi-discrete Hankel transform | sampling at x_k = j_(nu,k)/S and k-space points with the Bessel-zero Fourier-Bessel matrix gives an orthogonal N x N transform for band-limited f (Guizar-Sicairos and Gutierrez-Vega); cost O(N**2) (or FFT-based O(N log N) variants), no oscillatory quadrature |

Fallback Cauchy Principal Value, Hadamard Finite Part, Weak and Near Singularities (checked in pure Python):

| expression | result |
|---|---|
| **Principal value rules** | |
| Hunter PV Gauss rule | PV int_(-1)^1 f(x)/(x - lambda) dx ~ sum_i w_i*f(x_i)/(x_i - lambda) - 2*f(lambda)*Q_n(lambda)/P_n(lambda), Q_n the Legendre function of the second kind (Q_0 = (1/2)*ln((1 + lambda)/(1 - lambda)), Q_1 = lambda*Q_0 - 1, (k + 1)*Q_(k+1) = (2k + 1)*lambda*Q_k - k*Q_(k-1)), P_n the Legendre polynomial; follows from PV int P_n/(x - lambda) dx = -2*Q_n(lambda); the n-point rule is exact for polynomials of degree up to 2n (n = 5: errors 1e-16 through x**10, 2.9e-3 at x**11) |
| Hunter rule measured | f = e**x, lambda = 0.3: n = 2, 4, 6, 8 give errors 1.6e-3, 3.4e-8, 1.2e-13, 5.8e-15 (the singularity-subtraction rule below gives the same values); for lambda = 0.9, 0.99, 0.999 the 8-point rule has 1.1e-14, 1.2e-14, 3.6e-15: no loss when lambda approaches an endpoint |
| Singularity subtraction | PV int f/(x - lambda) = int (f(x) - f(lambda))/(x - lambda) dx + f(lambda)*ln((1 - lambda)/(1 + lambda)); the first integrand is smooth (value f'(lambda) at the node) so any Gauss rule applies; error equals that of Gauss on the divided difference; nodes must not coincide with lambda (replace the removable point by f'(lambda)) |
| Symmetric pairing | PV int_(-1)^1 f(x)/x dx = int_0^1 (f(x) - f(-x))/x dx: for f = e**x equals 2*Shi(1) = 2.1145017508; integrand smooth, use Gauss-Legendre (checked) |
| Gauss rule failure on a PV integrand | applying n-point Gauss directly to f(x)/(x - lambda) with lambda not a node returns an error of size w_i*f/(x_i - lambda) for the nearest node: never use plain Gauss on the pole kernel (the Hunter correction term is the missing piece) |
| PV on a contour (complex pole) | pole at lambda on the path: integrate f(z)/(z - lambda) by subtraction as above plus i*pi*f(lambda) for the half residue when deforming around the pole (small semicircle, sign by orientation) |
| PV over a half-line | PV int_0^inf f(x)/(x - lambda) dx: split at 2*lambda, subtract, map the tail by x = 1/t; for f = x**(a-1) closed form -pi*lambda**(a-1)*cot(pi*a) (0 < a < 1) is the check |
| **Hadamard finite part** | |
| Definition and rule | f.p. int_(-1)^1 f(x)/(x - lambda)**2 dx = d/dlambda PV int f/(x - lambda) dx; computed by subtracting f(lambda) + f'(lambda)*(x - lambda): = int (f - f(lambda) - f'(lambda)*(x - lambda))/(x - lambda)**2 dx + f'(lambda)*ln((1 - lambda)/(1 + lambda)) - f(lambda)*(1/(1 - lambda) + 1/(1 + lambda)) |
| Hadamard finite part measured | f = e**x, lambda = 0.3: finite part -2.5459299161 against the derivative of the PV rule by central difference -2.5459299562 (4e-8 difference from the finite-difference step); the divided-difference integrand must use the analytic limit f''(lambda)/2 at the node |
| Power-type finite part | f.p. int_0^1 x**(-3/2) dx = -2 (drop the divergent term epsilon**(-1/2)); generally f.p. int_0^1 x**(-p) dx = 1/(1 - p) for non-integer p > 1 by analytic continuation; integer p needs the logarithmic term |
| Hypersingular kernels in BEM | 1/r**3 kernels on surface patches: Sauter-Schwab regularizing transformations map the four-dimensional singular integral to a smooth integrand times analytic Jacobian factors; use Gauss-Jacobi in the radial Duffy variable |
| **Weakly singular kernels** | |
| Kress quadrature for the periodic log kernel | int_0^(2*pi) ln(4*sin(((t - s)/2))**2)*f(s) ds ~ sum_(j=0..2n-1) R_j(t)*f(t_j), t_j = j*pi/n, R_j(t) = -(2*pi/n)*sum_(m=1..n-1) cos(m*(t - t_j))/m - (pi/n**2)*cos(n*(t - t_j)): for f = e**(cos s), t = 0.3 errors 8.1e-4, 2.2e-9, 1.8e-15 at n = 4, 8, 16 (spectral); the naive trapezoid rule on the same kernel at 32, 128, 512 points has errors 7.1e-1, 9.7e-2, 4.3e-2 |
| Duffy transformation (corner singularity on a simplex) | triangle 0 < y < x < 1 with (x, y) = (u, u*v), Jacobian u: int 1/sqrt(x**2 + y**2) = asinh(1) = 0.881373587; Gauss-Legendre in (u, v): errors 1.6e-6, 4.8e-12, 2.2e-16 for n = 4, 8, 16 (the radial singularity cancels against the Jacobian); a midpoint cell sum on the original triangle has 1.3e-2, 3.1e-3, 7.9e-4 at n = 16, 64, 256 (O(h)) |
| Duffy in d dimensions | corner singularity r**(-alpha) of the simplex with alpha < d: map by the collapsed coordinates, Jacobian r**(d-1) times a smooth angular part; the integrand becomes r**(d-1-alpha) times smooth: Gauss-Jacobi in r with weight r**(d-1-alpha) is exact for polynomial angular dependence |
| Polar and spherical coordinates | disk singularity 1/r: in polar coordinates the Jacobian r cancels it exactly (int_(disk) 1/r dA = 2*pi); ball r**-2 singularity in R**3: Jacobian r**2 gives a constant radial weight; the angular integral uses the spherical product rule |
| Product integration for a weakly singular kernel | int_a^b k(x, y)*f(y) dy with k(x, y) = ln abs(x - y) or abs(x - y)**(-s): interpolate f by piecewise polynomial of degree p and integrate the kernel times each Lagrange basis function exactly (analytic moments); error O(h**(p+1)) uniformly in x; the Nystrom matrix entries are the moments |
| Cauchy and near-singular line integrals | evaluation point at distance d above a boundary panel: product integration with Taylor or log moments is exact in the analytic case; Gauss-Legendre degrades from rho**(-2n) with rho = d/L + sqrt((d/L)**2 + 1) (conformal image of the pole): subdivide the panel until the ellipse parameter is large enough for the target tolerance |
| Near-singular transformations | Telles, Sidi and sinh transformations cluster nodes near the near-singularity; the error constant depends on the distance as above: cost n(d) = ln(1/tol)/(2*ln(rho)) |
| Kernel subtraction on the whole line | int f(x)/sqrt(abs(x - c)) dx: subtract f(c) times the exactly known integral of the kernel over the interval, apply Gauss to the difference (order n**-3 for Lipschitz f) or use the substitution x - c = +-t**2 |
| Interior algebraic singularity | split at c and use the endpoint rules on both sides; abs(x - 1/3)**(-1/2) over [0, 1] exact 2*(sqrt(1/3) + sqrt(2/3)) = 2.3775: tanh-sinh after the split gives 2.7e-15 (without the split the error is O(1)) |

Fallback Multidimensional Deterministic Cubature - Embedded Rules, Simplex, Sparse Grids and Spherical Products (checked in pure Python):

| expression | result |
|---|---|
| **Genz-Malik embedded degree-7/5 rule** | |
| Point set and weights (cube [-1, 1]**d, volume-normalized to 1) | lambda_2 = sqrt(9/70), lambda_3 = lambda_4 = sqrt(9/10), lambda_5 = sqrt(9/19); points: centre (weight w1 = (12824 - 9120*d + 400*d**2)/19683), 2d points +-lambda_2*e_i (w2 = 980/6561), 2d points +-lambda_3*e_i (w3 = (1820 - 400*d)/19683), 2d*(d-1) points +-lambda_4*(+-e_i +-e_j) (w4 = 200/19683), 2**d vertices +-lambda_5 (w5 = 6859/(19683*2**d)); total 2**d + 2*d**2 + 2*d + 1 points (17, 33, 93 for d = 2, 3, 5); weights sum to 1 to 1e-12 |
| Embedded degree-5 rule | same points except the 2**d vertices, weights v1 = (729 - 950*d + 50*d**2)/729, v2 = 245/486, v3 = (265 - 100*d)/1458, v4 = 25/729; verified on all monomials of total degree <= 8 for d = 3: degree-7 rule exact through degree 7 (errors 0 at degree 5 and 7, 1.4e-17 at 6), fails at degree 8 (4.7e-3); degree-5 rule exact through 5, fails at 6 (3.7e-2) |
| Negative centre weight | w1 = -0.194 (d = 2), -0.556 (d = 3), -1.157 (d = 5): the centre weight (and for d >= 5 also w3 = (1820 - 400*d)/19683) is negative; the sum of absolute weights (roundoff amplification) is 1.39, 2.11, 3.50, 5.59 for d = 2, 3, 5, 7: acceptable for adaptive use but it grows with d |
| Error estimate and conservative bias | f = 1/(1 + 3*r**2) on [-1, 1]**3 (reference by a 24**3 Gauss rule): degree-7 error -7.2e-2, degree-5 error -3.8e-1, estimate abs(Q7 - Q5) = 3.1e-1 (overestimates the Q7 error by 4x, which is the safe direction) |
| Subdivision axis by fourth differences | for each axis i compute D_i = abs(f(c + lambda_3*e_i) + f(c - lambda_3*e_i) - 2*f(c) - (lambda_3/lambda_2)**2*(f(c + lambda_2*e_i) + f(c - lambda_2*e_i) - 2*f(c))) with (lambda_3/lambda_2)**2 = 7: the second-difference cancels and D_i measures the fourth derivative along i; bisect the axis of largest D_i: this makes the adaptive subdivision anisotropic (cost per region 2**d + 2*d**2 + 2*d + 1 evaluations) |
| Range of use | d from 2 to about 7: for d > 7 the 2**d vertex nodes dominate (d = 10: 1245 points per region); switch to Smolyak, lattice or MC for larger d; for d = 1 use Gauss-Kronrod |
| **Simplex rule (Grundmann-Moller)** | |
| Formula | degree 2*s + 1 on the d-simplex (volume 1/d!): Q = sum_(i=0..s) (-1)**i*2**(-2*s)*(d + 2*s - 2*i + 1)**(2*s+1)/(i!*(d + 2*s - i + 1)!) * sum over beta in N**(d+1), sum beta = s - i, of f(((2*beta_1 + 1)/(d + 2*s - 2*i + 1), ..., (2*beta_d + 1)/(d + 2*s - 2*i + 1))) |
| Verified exactness and point counts | d = 2: s = 0..3 use 1, 4, 10, 20 points (binomial(s + d + 1, d + 1)), integrate 1 exactly and every monomial of degree <= 2*s + 1 to 7e-18, fail at degree 2*s + 2 (2.8e-2, 2.2e-3, 1.9e-4, 1.7e-5); d = 3: 1, 5, 15, 35 points with errors 6.3e-3, 4.2e-4, 3.4e-5, 2.9e-6 at degree 2*s + 2 |
| Properties | weights alternate in sign (i odd negative), points interior to the simplex, nested in s only through the family; dimension-independent construction: use in d = 2..10 where tensor Gauss-Jacobi would need n**d points |
| Collapsed-coordinate (Stroud conical) alternative | map the simplex to the cube by (x_1, ..., x_d) from the Duffy (collapsed) coordinates and apply Gauss-Jacobi in each collapsed variable with weights (1 - u_k)**(d-k): n**d points, exact degree 2n - 1, positive weights, preferred when positive weights are required |
| **Smolyak sparse grids** | |
| Combination formula | A(q, d) = sum_(q-d+1 <= abs(i) <= q) (-1)**(q - abs(i))*binomial(d - 1, q - abs(i))*(Q_(i_1) x ... x Q_(i_d)) with i_k >= 1; using Gauss-Legendre rules of 2**i - 1 points (verified), points counted without merging: d = 5: q = 5: 1, q = 6: 16, q = 7: 141, q = 8: 906 points |
| Measured convergence | f = exp(x_1 + x_2/2 + ... + x_5/5) on [0, 1]**5 (exact product of k*(e**(1/k) - 1), k = 1..5): errors 2.0e-1 (1 point), 2.9e-3 (16), 1.6e-5 (141), 3.7e-8 (906); the tensor Gauss rule with 2, 3, 4 points per direction needs 32, 243, 1024 points for degrees 3, 5, 7 per coordinate |
| Degree of exactness | with 2**i - 1 point Gauss levels in d = 4: q = 5, 6, 7 integrate every monomial of total degree <= 3, 5, 7 exactly (13, 95, 515 points): total degree 2*(q - d) + 1; the sparse grid reproduces the polynomial space of total degree, tensor reproduces the full tensor space |
| Error law | for mixed smoothness r (all mixed derivatives to order r bounded) error O(N**-r*(ln N)**((d-1)*(r+1))) with N = O(2**q*q**(d-1)/(d-1)!) points; for analytic f exponential in N**(1/d) at best: curse removed only for functions with small effective (ANOVA superposition) dimension |
| Nested versus non-nested level sets | Clenshaw-Curtis or Gauss-Patterson levels are nested (points shared between levels, fewer distinct evaluations at equal q); Gauss-Legendre levels are not nested but have higher exactness per point |
| Dimension-adaptive Smolyak | Gerstner-Griebel: grow the index set one multi-index at a time by the largest local error indicator (surplus norm) with an admissibility check (all backward neighbours present): finds the active dimensions automatically; cost grows only with effective dimension |
| Anisotropic weights | levels weighted by w_k (sum w_k*i_k <= q): w_k proportional to the decay rate of the integrand in direction k (from the ANOVA first-order terms); the dimension of the active index set becomes the effective dimension |
| High-dimensional model representation (HDMR) | f = f_0 + sum f_i + sum f_ij + ...; anchored (cut-HDMR) terms cost about binomial(d, k)*m**k evaluations for truncation order k with m points per axis; effective dimension in the superposition sense is the order k capturing 99% of the variance |
| **Spherical and radial products** | |
| Gauss-trapezoid product on S**2 | Gauss-Legendre in z with n nodes times trapezoid in phi with m = 2*n nodes: exact for polynomials of total degree 2*n - 1 on the sphere; verified on x**p: n = 3 (18 points) exact through x**4, fails at x**6 (8e-3); n = 4 (32 points) through x**6; n = 5 (50 points) through x**8, errors 4e-4 at x**10 (even moments x**p average 1/(p+1)) |
| Lebedev against product rules | Lebedev (octahedral symmetry) reaches degree L with about (L + 1)**2/3 points against (L + 1)**2/2 for the Gauss-trapezoid product: use Lebedev for rotational averages up to degree 131 |
| Ball by spherical coordinates | integral over the unit ball in R**d = int_0^1 r**(d-1) (int over S**(d-1)) dr: Gauss-Jacobi in r with weight r**(d-1) and the spherical rule: exact degree min of the two rules; polynomials times Gaussian weights use the Gauss-Laguerre in r**2 |
| Standard normal in R**d | E g(Z) = (radial chi_d variable) x (uniform direction): for rotation-symmetric g one-dimensional Gauss-Laguerre in r**2 with a = d/2 - 1 (Gauss-Laguerre with parameter) is exact for polynomial radial profiles |
| Tensor cost accounting | n**d points; d = 6 with 8 points per direction needs 262144 evaluations: choose the Smolyak, Genz-Malik or QMC (any N) alternative beyond 1e5 evaluations |
| Nested 1D loops | an adaptive one-dimensional rule nested d times costs (n**d) and its errors multiply: tolerance of the innermost rules must be tol/(d*(b - a)**(d-1)) (useful only for d <= 3) |

Fallback Quasi-Monte Carlo, Lattice Rules, Variance Reduction and Multilevel Estimators (checked in pure Python):

| expression | result |
|---|---|
| **Digital nets (Sobol)** | |
| Direction numbers and Gray-code update | x_k^(j) = x_(k-1)^(j) XOR v_c^(j) with c the index of the lowest zero bit of k - 1, v_i = m_i*2**(bits - i); dimension 1: m_i = 1 (van der Corput); dimension 2 (primitive polynomial x + 1, degree s = 1, m_1 = 1): m_i = m_(i-1) XOR 2*m_(i-1): 1, 3, 5, 15, 17, 51, ...; first points (0, 0), (0.5, 0.5), (0.75, 0.25), (0.25, 0.75), (0.375, 0.375), (0.875, 0.875) (verified); higher dimensions use tabulated Joe-Kuo direction numbers; one XOR per point and per dimension |
| Net property check | the first 2**m Sobol points in dimension 2 form a (0, m, 2)-net: every elementary interval 2**-i by 2**-(m-i) holds exactly one point (verified for m = 2..6): quality parameter t = 0, which is why N must be a power of 2 for the full stratification |
| Measured rate | f = x*e**x*y*e**y on [0, 1]**2 (exact 1): Sobol errors 3.7e-2, 1.0e-2, 2.7e-3, 6.4e-4, 1.4e-4 for N = 64, 256, 1024, 4096, 16384 (order N**-1, plain MC N**-1/2); indicator of the quarter disk (exact pi/4): errors 7.6e-3, 4.9e-4, 4.8e-5 for N = 2**8, 2**12, 2**16 (rate between N**-0.8 and N**-1; for indicator functions randomized nets guarantee only O(N**-(1/2 + 1/(2d)))) |
| Randomization | digital random shift (XOR with a fixed random word) or Owen scrambling gives unbiased estimators with an a posteriori standard error from m independent replicates (m = 8..32); Owen scrambling gives variance O(N**-3*(ln N)**(d-1)) for smooth integrands (gain of N**-1.5 in the error); never report the unrandomized QMC error as a confidence interval |
| Effective dimension and path construction | for Gaussian paths with n steps the standard (time-step) construction gives the first normal only 1/4 of Var W(1/2) while the Brownian-bridge construction W(1) = z_0, midpoints by conditioning gives 1/2 (verified: covariance min(t_i, t_j) reproduced to 0.0 for n = 8); PCA construction puts the largest eigenvalue first (optimal by variance explained); use bridge or PCA with QMC whenever d > 20 |
| Direction numbers and projections | the two-dimensional projections of Sobol points with the original direction numbers can be poor for higher index pairs: use Joe-Kuo numbers (optimized for the quality of two-dimensional projections) or weighted-discrepancy criteria when only a few dimension groups matter |
| **Rank-1 lattice rules with CBC construction** | |
| Rule and error criterion | Q(f) = (1/N)*sum_(k=0..N-1) f(frac(k*z/N)), N prime, f in the weighted Korobov space with smoothness alpha = 2 and weights gamma_j: shift-averaged worst-case error e**2(z) = -1 + (1/N)*sum_k prod_j (1 + gamma_j*2*pi**2*B_2(frac(k*z_j/N))), B_2(x) = x**2 - x + 1/6 |
| CBC algorithm | choose z_1 = 1, then z_2 .. z_d one at a time minimizing e**2 over z_j in {1..N-1} with the previous components fixed; naive cost O(N**2*d), fast CBC (FFT of a circulant matrix, Nuyens-Cools) O(N*d*ln N); the resulting rule has e = O(N**(-1 + delta)) (rate alpha/2 for smoothness alpha) with a constant independent of d for product weights with sufficiently fast decay (Sloan-Wozniakowski) |
| Measured (d = 6, gamma_j = 1/j**2, f = prod(1 + 3*B_2(x_j)/j)) | N = 127: z = (1, 98, 54, 22, 13, 46), worst-case e = 1.7e-1; N = 251: 1.0e-1; N = 509: 6.1e-2; N = 1021: z = (1, 374, 428, 453, 240, 251), e = 3.6e-2; actual errors: unshifted 1.8e-3, 7.0e-4, 2.0e-4, 7.3e-5; mean over 10 random shifts 1.9e-5, 1.8e-5, 1.3e-6, 6.4e-7; plain MC at N = 127, 509, 1021: 1.9e-2, 1.3e-2, 9.8e-3 |
| Reading the numbers | the proven worst-case e overestimates the actual error by 10**3 on this smooth integrand; the rate in the pre-asymptotic range is about N**-0.75 against the asymptotic N**-1 |
| Periodization | lattice and trapezoid-type rules need periodic integrands: apply the tent transform phi(x) = 1 - abs(2*x - 1) (preserves the integral, rate N**-1 for alpha = 1 smoothness) or the polynomial/sine transforms x -> x**3*(10 - 15*x + 6*x**2) for smooth non-periodic f |
| Embedded and extensible lattices | extensible lattice sequences (Hickernell-Hong-L'Ecuyer-Lemieux) provide nested point sets for N, 2N, 4N, ... with one generating vector; combine with a random shift to get an error estimate at each doubling |
| Higher-order digital nets | Dick interlacing of Sobol nets achieves error O(N**-alpha*(ln N)**(alpha*d)) for alpha-smooth f with a modified construction; use when f has more than one derivative (textbook statement) |
| **Plain Monte Carlo variance reduction (measured)** | |
| Importance sampling for a rare event | P(Z > 4) = 3.167124e-5: shifted Gaussian proposal N(4, 1) with weight exp(-4*x + 8): N = 2e5 gives 3.1649e-5 with relative standard error 4.7e-3 against plain MC 3.0e-5 with relative error about 0.4 (sqrt(1/(N*p))); gain in variance about 7000 |
| Optimal shift | relative standard error for shifts mu = 2, 3, 4, 5 at N = 1e5: 2.3e-2, 9.7e-3, 6.7e-3, 8.4e-3: minimum near the threshold (exponential tilting with mu = threshold, the cross-entropy optimum for the Gaussian family is mu = E[Z given Z > 4] = 4.22) |
| Self-normalized importance weights and effective sample size | I ~ sum w_i*f(x_i)/sum w_i with w = p/q known up to a constant: bias O(1/N), variance reduced when w is bounded; effective sample size N_eff = (sum w_i)**2/sum w_i**2 and the estimator is unusable when N_eff < 30 |
| Defensive mixture | q = (1 - epsilon)*q_0 + epsilon*p guarantees w <= 1/epsilon and a finite variance even when the tails of q_0 are lighter than p |
| Antithetic and control variates | I = int_0^1 e**x dx with N = 4000: standard deviation of the estimator 7.8e-3 (plain), 1.5e-3 (antithetic u, 1 - u), 1.1e-3 (control variate g(u) = u with the estimated coefficient c = Cov(f, g)/Var(g)); variance gains 27x (antithetic) and 50x (control variate); the antithetic gain at equal evaluation count is 1/(1 + rho) with rho = Corr(f(U), f(1 - U)) = -0.968 for e**u, predicted 31 |
| Stratification with Neyman allocation | strata of probability p_k with within-stratum standard deviations sigma_k: allocate n_k proportional to p_k*sigma_k; variance (sum p_k*sigma_k)**2/N, never above the plain MC variance |
| Sample size from a pilot run | N = (z_(1 - alpha/2)*sigma_hat/epsilon)**2 from a pilot of 1000 samples; the cost to halve the error is 4x for MC, 2x for QMC (smooth), constant for the lattice at the next prime |
| Multilevel Monte Carlo estimator | E[P_L] = E[P_0] + sum_(l=1..L) E[P_l - P_(l-1)] with coupled fine and coarse samples (same Brownian increments); Euler discretization of dS = S*(0.05 dt + 0.2 dW), payoff max(S_T - 1, 0): V_l = var(P_l - P_(l-1)) = 1.8e-2 (l = 0), 2.7e-4, 1.4e-4, 7.3e-5, 4.0e-5, 2.0e-5, 1.0e-5 (l = 1..6): halves per level (beta = 1) while the cost doubles (gamma = 1) |
| MLMC complexity theorem (Giles) | with E[P_l - P] = O(2**(-alpha*l)), V_l = O(2**(-beta*l)), cost C_l = O(2**(gamma*l)), alpha >= min(beta, gamma)/2: total cost O(eps**-2) if beta > gamma, O(eps**-2*(ln eps)**2) if beta = gamma (this example, plain MC would cost O(eps**-3)), O(eps**(-2 - (gamma - beta)/alpha)) if beta < gamma |
| Optimal level samples | N_l = ceil(2*eps**-2*sqrt(V_l/C_l)*sum_k sqrt(V_k*C_k)): estimated from 100 pilot samples per level; bias controlled by the weak-error extrapolation to choose L: stop when abs(mean(P_L - P_(L-1))) < eps/sqrt(2)*(2**alpha - 1) |
| Multilevel QMC and quasi-MLMC | replace the plain samples at each level by randomized Sobol or lattice points: when the level differences are smooth the cost exponent improves from eps**-2 toward eps**-1 (Giles-Waterhouse) |
| **Gaussian probabilities and normal-orthant integrals** | |
| Genz transformation (separation of variables) | P(a < X < b) for X ~ N(0, Sigma) with the Cholesky factor L: x_i = L_ii*Phi**-1(w_i*(e_i - d_i) + d_i) sequentially, the integrand f(w) = prod (e_i - d_i) on the unit cube of dimension n - 1; apply a (randomized) QMC rule and variable reordering (smallest probability interval first) |
| Orthant probability measured | equicorrelated trivariate orthant probability rho = 0.5 (exact 1/4): single-replicate absolute errors for N = 100, 400, 1600: Richtmyer-lattice QMC 2.8e-4, 4.3e-4, 8.3e-5; plain MC 6.6e-3, 2.0e-3, 9.4e-5 (the QMC advantage is visible at small N and needs replicates to measure) |
| Reordering and early exits | sort variables by increasing conditional probability (Gibson-Glasbey-Elston) so the first integration variable carries the largest variance; Genz-Bretz also uses the rank-1 lattice with a random shift and error estimate by replicates |
| Seed and reproducibility rule | every Monte Carlo or randomized-QMC result is stamped with its seed, generator and number of replicates; counter-based generators (Philox, Threefry) give independent streams per task without sequence overlap |

Fallback Periodic, Euler-Maclaurin and Endpoint-Corrected Rules, Series Integration and Convolution Quadrature (checked in pure Python):

| expression | result |
|---|---|
| **Trapezoid in its optimal regime** | |
| Geometric convergence on periodic analytic integrands | int_0^(2*pi) e**(cos x) dx = 2*pi*I_0(1) = 7.95492652: errors 3.4e-2, 2.8e-4, 1.3e-6, 3.5e-9, 6.5e-12, 0 for n = 4, 6, 8, 10, 12, 16 (about 3 digits per 2 nodes); e**(10*cos x): 2.1e-5 at n = 16 then 7e-16 at n = 32: n must exceed the effective bandwidth (about 10 + a few) |
| Ellipse perimeter as a diagnostic | periodic integrand sqrt(4*sin(t)**2 + cos(t)**2) over [0, 2*pi] (perimeter 9.688448220547675): trapezoid errors 8.8e-3, 3.6e-5, 1.9e-9, 0 for n = 8, 16, 32, 64: geometric with ratio rho**-n, rho set by the complex singularities where 4*sin**2 + cos**2 = 0 |
| Non-smooth periodic integrand | abs(sin t) over a period (exact 4): errors 2.1e-1, 5.2e-2, 1.3e-2, 3.2e-3, 8.0e-4 for n = 8..128 (order n**-2): the kinks at the zeros must coincide with nodes or be split |
| Rule | for periodic or whole-line analytic integrands the trapezoid rule is optimal (error exp(-2*pi*d/h)) and positive-weight; do not use Simpson (weights 4/3, 2/3 destroy the geometric convergence: order stays 4) or Gauss there |
| **Euler-Maclaurin corrections** | |
| Endpoint-corrected trapezoid with exact derivatives | T_h - h**2/12*(f'(b) - f'(a)) + h**4/720*(f'''(b) - f'''(a)) - ...: f = exp(sin x) on [0, 2]: errors 2.65e-3 (T), 1.25e-6 (one correction), 2.1e-9 (two corrections) at n = 16 with measured orders 2.00, 4.00, 6.00 over n = 16, 32, 64 |
| Gregory rule (derivative-free endpoint correction) | T_h + h*sum_(j=1..k) c_j*(nabla**j f_n + (-1)**j*Delta**j f_0), c = (-1/12, -1/24, -19/720, -3/160, -863/60480): measured errors on exp(sin x) over [0, 2], n = 16, 32, 64: k = 0: 2.65e-3, 6.6e-4, 1.65e-4 (order 2.00); k = 1: 8.1e-5, 9.3e-6, 1.1e-6 (3.1); k = 2: 2.2e-5, 1.4e-6, 9.1e-8 (3.95); k = 3: 2.1e-6, 4.7e-8, 1.2e-9 (5.4); k = 4: 5.1e-7, 1.2e-8, 2.1e-10 (5.4 to 5.8) |
| Gregory use | for tabulated data on a uniform grid with no derivative information: order about min(k + 2, 6) in practice, cost k end differences; the correction weights have mixed sign and grow with k (use k <= 4) |
| Euler-Maclaurin tail of a series | sum_(k=N..inf) 1/k**2 = 1/N + 1/(2*N**2) + sum_j B_(2j)/N**(2j+1): with N = 10 errors in zeta(2): 1.7e-4 (two terms), 3.3e-7, 2.3e-9, 3.3e-11, 7.3e-13 (adding B_2 .. B_8 terms) |
| Navot expansion for endpoint singularities | for f = x**a*g(x) the trapezoid error expands in powers h**(a + k + 1) with coefficients zeta(-a - k)*g^(k)(0)/k!: a = 1/2: leading coefficient zeta(-1/2) = -0.207886 (measured -0.1975, -0.2027, -0.2053 at n = 16, 64, 256); Richardson must eliminate the exponents h**1.5, h**2, h**2.5 ... in turn (see Richardson with the correct exponent) |
| **Series and termwise integration** | |
| Termwise integration conditions | int sum f_k = sum int f_k holds if the series converges uniformly on [a, b], or if sum int abs(f_k) < infinity (Fubini-Tonelli), or by monotone convergence for f_k >= 0; failing that, use a power series within the radius of convergence only |
| Alternating series tail bound | for monotone decreasing terms the error is below the first omitted term: Si(1) = int_0^1 sin(x)/x dx = sum (-1)**k/((2k+1)*(2k+1)!) = 0.946083070367183: after 1..6 terms the error 5.39e-2, 1.64e-3, 2.80e-5, 3.04e-7, 2.27e-9, 1.23e-11 is bracketed by the next terms 5.56e-2, 1.67e-3, 2.83e-5, 3.06e-7, 2.28e-9, 1.24e-11 (bound sharp to 1%) |
| Sophomore series | int_0^1 x**x dx = sum_(n>=1) (-1)**(n+1)*n**-n = 0.7834305107121: 11 terms give 1.1e-13, the next term 1.1e-13 is the bound |
| Series versus quadrature crossover | termwise Taylor integration costs one flop per term but needs radius of convergence above the interval half-length; the number of terms needed grows like ln(1/tol)/ln(R/h_int) and diverges as the interval half-length h_int approaches the radius R: then subdivide (re-expand at the panel centres) or switch to Gauss |
| Asymptotic series integration | termwise integration of an asymptotic (divergent) series is valid to the optimal truncation only (smallest term index about the large parameter): e**w*E_1(w) = int_0^inf e**(-w*t)/(1 + t) dt with w = 10 (value 0.0915633339): terms (-1)**k*k!/w**(k+1) are smallest at k = 9 and the truncation error 1.8e-5 is below that term 3.6e-5 |
| Stirling-corrected Laplace method | Gamma(n + 1) = sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12*n) + 1/(288*n**2) + ...): relative error of the leading term 1.65e-2, 8.3e-3, 4.2e-3 at n = 5, 10, 20 (equal to 1/(12*n)); with the first correction 1.2e-4, 3.2e-5, 8.3e-6; with both 2.1e-5, 2.7e-6, 3.4e-7: Laplace-method accuracy by adding order terms (series in 1/n) |
| **Convolution quadrature and fractional integrals** | |
| Lubich convolution quadrature | (I**alpha f)(t_n) = h**alpha*sum_(j=0..n) omega_(n-j)*f(t_j) with omega_k the Taylor coefficients of (delta(zeta))**(-alpha), delta the generating polynomial of a stable linear multistep method (delta = 1 - zeta backward Euler order 1; delta = 3/2 - 2*zeta + zeta**2/2 BDF2 order 2); coefficients by the recurrence k*d_0*g_k = sum_(j=1..min(k,2)) (-alpha*j - (k - j))*d_j*g_(k-j) |
| Measured orders | I**(1/2) t at t = 1 (exact 1/Gamma(5/2) = 0.752253): BDF2 CQ errors 1.9e-4, 4.7e-5, 1.2e-5, 2.9e-6 for h = 1/16..1/128 (order 2.0), backward Euler 1.75e-2, 8.8e-3, 4.4e-3, 2.2e-3 (order 1.0); for f(t) = 1 (f(0) not zero) BDF2 drops to order 1: 1.7e-2, 8.8e-3, 4.4e-3, 2.2e-3 against exact 1/Gamma(3/2) = 1.128379: correction terms t**(alpha-1) must be added for non-vanishing f(0) (Lubich starting weights) |
| Use | Volterra convolution integral equations with weakly singular kernels (fractional derivatives, memory kernels): cost O(N**2) direct, O(N log**2 N) by the fast FFT-based CQ (Hairer-Lubich-Schlichtmann) |

Fallback Tabulated, Noisy and Black-Box Integrands - Irregular Grids, Spline, Bayesian and Kernel Quadrature (checked in pure Python):

| expression | result |
|---|---|
| **Irregular-grid rules** | |
| Three-point non-uniform Simpson | on [x_0, x_2] with h_0 = x_1 - x_0, h_1 = x_2 - x_1: (h_0 + h_1)/6*((2 - h_1/h_0)*f_0 + (h_0 + h_1)**2/(h_0*h_1)*f_1 + (2 - h_0/h_1)*f_2); exact for degree 2 (errors 1e-16 through x**2, 5.5e-2 at x**3 on [0, 1.1] with the middle node at 0.3) |
| Measured on random grids | f = exp(sin(2x)) on [0, 2], uniform random nodes, mean of 30 grids: trapezoid 2.0e-2, 4.0e-3, 1.2e-3, 2.8e-4, 5.0e-5 and non-uniform Simpson 5.6e-3, 8.4e-4, 1.2e-4, 1.4e-5, 1.1e-6 for n = 20, 40, 80, 160, 320 (trapezoid order 2, Simpson order about 3 because of the largest gap, uniform grids give 4) |
| Cubic Hermite (derivative-corrected) trapezoid | sum_i h_i*(f_i + f_(i+1))/2 - h_i**2/12*(f'_(i+1) - f'_i): local error O(h**5), global O(h**4) when derivatives are supplied; with derivatives estimated by finite differences the correction is only as accurate as the difference formula (use order-4 stencils or the Gregory rule instead) |
| Gaps and outliers | local irregularity (a gap larger than 5 median spacings) dominates the error: report the per-interval contribution h_i**3*abs(f'') estimate to find where more samples are needed |
| Cubic spline integration | integrate the not-a-knot or complete cubic spline interpolant exactly panel by panel: sum h_i*(f_i + f_(i+1))/2 - h_i**3*(M_i + M_(i+1))/24 with M_i the spline second derivatives (solved by a tridiagonal system, O(n)); global error O(h**4) on smooth data and the spline end conditions affect only the end panels |
| Monotone interpolants (PCHIP, Akima) | integrate the shape-preserving cubic exactly: preserves monotonicity and positivity and avoids spline overshoot on sharp transitions; the order is reduced at local extrema where the slope is set to zero |
| Smoothing splines and noisy data | Reinsch penalized spline with the smoothing parameter chosen by generalized cross-validation, then integrate the fitted spline exactly: trades noise variance against smoothing bias |
| **Noise propagation** | |
| Variance of a quadrature sum | for independent noise of standard deviation sigma on every sample the integral has variance sigma**2*sum w_i**2: trapezoid on n panels h = (b - a)/n gives std sigma*h*sqrt(n - 1/2) (measured 6.1e-2, 2.0e-2, 6.5e-3 against 6.2e-2, 2.0e-2, 6.3e-3 for sigma = 0.1, n = 10, 100, 1000): decays like n**(-1/2): noise is averaged, not amplified, by positive-weight rules |
| Rules with negative weights | variance sigma**2*sum w_i**2 grows with the weight magnitudes: closed Newton-Cotes n = 20 has sum abs(w) = 1088 so one noisy sample dominates: use only positive-weight rules on noisy data |
| Numerical differentiation counterpart | integration smooths noise, differentiation amplifies it by 1/h: integrate rather than differentiate whenever the target quantity allows it (cumulative integrals, weak formulations) |
| **Bayesian and kernel quadrature** | |
| Bayesian quadrature estimate | Gaussian-process prior with kernel k: I_hat = z**T*K**-1*f(x), z_i = int k(x, x_i) dmu(x) (the kernel mean), variance int int k dmu dmu - z**T*K**-1*z; the weights w = K**-1*z are the optimal worst-case weights in the RKHS; cost O(n**3) for the solve, kernel mean closed-form for Gaussian kernels with uniform or Gaussian measure |
| Kernel mean for the Gaussian kernel, uniform measure on [0, 1] | z_i = l*sqrt(pi/2)*(erf((1 - x_i)/(l*sqrt(2))) + erf(x_i/(l*sqrt(2)))) for k(x, y) = exp(-(x - y)**2/(2*l**2)) |
| Gaussian-kernel BQ measured | f = exp(x)*sin(3x) on [0, 1] (exact (e*(sin 3 - 3*cos 3) + 3)/10), midpoint nodes, l = 0.3: n = 4, 6, 8, 10 errors 1.5e-2, 3.3e-3, 5.6e-4, 7.5e-5 (weights positive, sum of absolute weights 0.99-1.00); n = 12: 8.1e-6 at l = 0.3, 1.1e-3 at l = 0.1, 1.5e-1 at l = 0.03 (lengthscale below the node spacing 1/12: the posterior collapses to zero away from nodes) |
| Instability for large lengthscale | n = 12, l = 1.0: error 2.9e-7 but sum abs(w) = 9.0; l = 3.0: error 1.2e-5 and sum abs(w) = 14: the kernel matrix is numerically singular and weights oscillate; a nugget 1e-10 restores sum abs(w) = 1.00 at the price of a larger error (4.1e-6, 4.1e-5) |
| Hyperparameters | set the lengthscale by maximizing the marginal likelihood on the pilot samples (or cross-validation), and normalize f to zero mean and unit variance; the posterior variance is only meaningful when the model fits |
| Kernel herding and sequential Bayesian quadrature | choose the next point x_(n+1) = argmax of the (weighted) kernel-mean embedding discrepancy, which gives error O(1/n) in finite-dimensional RKHS and O(n**-1/2) in general; sequential BQ picks the point that reduces the posterior variance of I most per evaluation |
| Stein control functionals and Stein kernels | with a Stein-operator kernel the kernel mean is zero (no integration over mu needed): exact quadrature for a density known up to a constant using only samples and score evaluations (Oates-Girolami-Chopin); use when the measure is a posterior |
| Nystrom and low-rank BQ for large n | replace K by a rank-m approximation (m = 100..1000 pivots) to reduce the O(n**3) cost to O(n*m**2); the variance bound is only upper (conservative) |
| When BQ wins | expensive integrands, budget of order 100 evaluations, smooth integrand with known length scale, or noise present: BQ is beaten by Gauss and QMC when evaluations are cheap (they do not pay O(n**3)) |
| Black-box integrands with discrete outputs | integrand available only through a simulator: use QMC with a randomized shift if the dependence on the random inputs is continuous, plain or importance-sampled MC if not; stamp the seed |

Fallback Symbolic Extensions - Special-Function Reduction, Mellin-Barnes, Meijer G, Risch Decisions and Certified Enclosures (checked in pure Python):

| expression | result |
|---|---|
| **Elliptic reduction with Carlson symmetric forms** | |
| Carlson forms definitions | R_F(x, y, z) = (1/2)*int_0^inf dt/sqrt((t + x)*(t + y)*(t + z)); R_D(x, y, z) = (3/2)*int_0^inf dt/((t + z)**(3/2)*sqrt((t + x)*(t + y))); R_J(x, y, z, p) and R_C(x, y) are the other two kernels; every integral of a rational function of x and the square root of a cubic or quartic reduces to R_F, R_D, R_J, R_C (no Legendre normal form or modulus transformation needed) |
| Duplication algorithm | x, y, z <- (x + lam)/4, (y + lam)/4, (z + lam)/4 with lam = sqrt(x*y) + sqrt(y*z) + sqrt(z*x), until X = 1 - x/mu, Y, Z (mu the mean) are below (tol)**(1/6); then R_F = (1 - E2/10 + E3/14 + E2**2/24 - 3*E2*E3/44)/sqrt(mu) with E2 = X*Y - Z**2, E3 = X*Y*Z (X + Y + Z = 0): the arguments approach their mean by a factor 4 each iteration (linear, ratio 1/4) and the series truncation error is O(max(abs X)**6) |
| Carlson K(m) measured | K(m) = R_F(0, 1 - m, 1): m = 0.5, 0.9, 0.99, 0.999999 give 1.854074677301372, 2.578092113348173, 3.695637362989875, 8.294051463601063 in 5, 6, 6, 7 iterations (AGM pi/(2*AGM(1, sqrt(1 - m))) agrees to 2e-15; Gauss quadrature of the defining integral 1.8540746773013719); near m = 1 K ~ ln(4/sqrt(1 - m)) = 8.29405 for m = 1 - 1e-6 |
| Complete E and R_D | E(m) = R_F(0, 1 - m, 1) - (m/3)*R_D(0, 1 - m, 1): m = 0.5 gives 1.3506438810476757 (reference 1.350643881047675); R_D(0.2, 0.7, 0.5) = 3.239852176 by duplication against 3.239852178 by 400-point Gauss quadrature (the quadrature is limited by the algebraic tail) |
| AGM and Landen alternatives | AGM gives K and the arc length of an ellipse in about 5 iterations for double precision (quadratic convergence); Landen/Gauss transformations descending or ascending the modulus; use the Carlson forms for incomplete integrals and complex arguments (no branch problems for positive reals) |
| Reduction of hyperelliptic and higher genus | integrals on a curve of genus g > 1 do not reduce to elliptic integrals in general (Abel): evaluate by contour integrals of the holomorphic differentials with the period matrix by Gauss rules on well-chosen paths (Riemann surfaces numerics) |
| **Hypergeometric and Meijer G representations** | |
| Euler integral for 2F1 | 2F1(a, b; c; z) = Gamma(c)/(Gamma(b)*Gamma(c - b))*int_0^1 t**(b-1)*(1 - t)**(c-b-1)*(1 - z*t)**(-a) dt for Re c > Re b > 0, z not in [1, inf): a = 1/2, b = 1, c = 5/2, z = 0.7: quadrature 0.808794 and beta times series 0.808793 (agree to the quadrature limit 1e-6 caused by the (1 - t)**(1/2) endpoint; Gauss-Jacobi removes it) |
| Matching an integrand to a hypergeometric | an integral int t**(b-1)*(1 - t)**(c-b-1)*(1 - z*t)**(-a) dt over [0, 1] is B(b, c - b)*2F1(a, b; c; z); powers of linear factors over a finite interval map to Euler's integral by an affine change of variable: the reduction replaces numerical quadrature by the series, evaluated by the convergence regions z in [-1, 1) (series), z -> 1 - z, 1/z, z/(z - 1) transformations otherwise |
| Meijer G definition | G^(m,n)_(p,q)(x\| a; b) = (1/(2*pi*i))*int_L prod_(j=1..m) Gamma(b_j - s)*prod_(j=1..n) Gamma(1 - a_j + s)/(prod_(j=m+1..q) Gamma(1 - b_j + s)*prod_(j=n+1..p) Gamma(a_j - s)) x**s ds; examples e**-x = G^(1,0)_(0,1)(x\| ; 0), (1 + x)**-a = (1/Gamma(a))*G^(1,1)_(1,1)(x\| 1 - a; 0), sin x = sqrt(pi)*G^(1,0)_(0,2)(x**2/4\| ; 1/2, 0) |
| Numerical evaluation of Meijer G by the Mellin-Barnes line | trapezoid on the vertical line s = c + i*t with h = 0.02, T = 40: e**-x = (1/(2*pi*i))*int Gamma(s)*x**(-s) ds gives errors 2.2e-16, 5.0e-16, 1.5e-16 for x = 0.5, 1, 3 (line Re s = 1): the integrand decays like exp(-delta*pi*abs(t)) with delta = m + n - (p + q)/2 (delta = 1/2 here), so the line is truncated at T = ln(1/tol)/(delta*pi) and the trapezoid converges geometrically in 1/h; complex gamma by the Lanczos formula (g = 7, 9 coefficients) |
| Mellin Parseval | int_0^inf f(x)*g(x) dx = (1/(2*pi*i))*int F(s)*G(1 - s) ds: f = e**-x, g = 1/(1 + x), F = Gamma(s), G(1 - s) = pi/sin(pi*s) on Re s = 1/2 gives 0.5963473623231933 (exact e*E_1(1) = 0.596347362323194): the integral of a product turns into a single line integral of known gamma functions |
| Mellin convolution | h(z) = int_0^inf f(x)*g(z/x) dx/x has Mellin transform F(s)*G(s): evaluate by the product of two table transforms and one numerical inverse (Meijer G or the line integral above) |
| Slater's theorem | closing the contour on the poles of Gamma(b_j - s) gives G as a sum of generalized hypergeometric series sum_j (residue series): valid when the series converge (abs(x) < 1 for p = q or all x for p < q); gives exact series for the fallback value |
| Fox H function | the same with arbitrary positive powers A_j, B_j in the gamma arguments: arises for products of power-law kernels with different exponents; evaluate by the Mellin-Barnes line with the same trapezoid, and by residue series when A_j = B_j = 1 |
| **Differentiation under the integral and parameter integrals** | |
| Feynman trick (checked) | I(a) = int_0^1 (x**a - 1)/ln x dx; dI/da = int x**a dx = 1/(1 + a), so I(a) = ln(1 + a): Gauss quadrature at a = 1 gives 0.69314728 against ln 2 = 0.69314718 (1e-7 from the log endpoint) and the finite-difference derivative 0.5000000004 against the quadrature of the derivative integrand 0.5 |
| Leibniz rule with variable limits | d/dt int_(a(t))^(b(t)) f(x, t) dx = f(b, t)*b' - f(a, t)*a' + int partial_t f dx: F(t) = int_0^(t**2) sin(x*t)/x dx at t = 1.3: formula 1.86982676837 against central difference 1.86982676762 |
| Validity condition | differentiation under the integral requires partial_t f continuous and dominated by an integrable g(x) uniformly in t (dominated convergence); failure example: F(t) = int_0^inf (1/t)*exp(-x/t) dx = 1 for t > 0 while f(x, t) -> 0 pointwise as t -> 0+ (F(1e-3) = 1.000): the limit and the integral cannot be interchanged |
| Differentiating a quadrature | for fixed nodes the derivative of the rule equals the rule applied to the derivative integrand (the operations commute); for rules whose nodes depend on the parameter (double-exponential with a parameter-dependent scale, adaptive subdivision) differentiate the integrand and re-run the rule, never differentiate through the adaptive decisions |
| Holonomic integrals (creative telescoping) | I(t) = int F(x, t) dx with F holonomic satisfies a linear ODE in t with polynomial coefficients (Zeilberger-Almkvist algorithm, Chyzak): the ODE plus initial values give I(t) by series or rigorous numerical analytic continuation (Mezzarobba) to thousands of digits |
| Asymptotic parameter regimes | large parameter: Laplace/stationary phase/Watson; small parameter: Taylor in the parameter inside the integral (regular) or matched splitting at the boundary-layer scale (singular); double expansions by a Mellin-Barnes split of the integrand |
| **Decision statements for elementary integrals** | |
| Liouville criterion for exponential amplitudes | if f in a differential field K has an elementary antiderivative then f = v_0' + sum c_i*v_i'/v_i with v_i in K (constants c_i): the necessary and sufficient form for elementary integrability; for f = r(x)*e**g(x) with r, g rational: the integral is elementary iff the Risch equation y' + g'*y = r has a rational solution y (then the integral equals y*e**g) |
| Verified example | (1 + 2*x**2)*e**(x**2): y = x solves y' + 2*x*y = 1 + 2*x**2, integral x*e**(x**2) (quadrature on [0, 1.2] 5.064834980396 against 1.2*e**1.44 = 5.064834980396); for e**(x**2) alone y' + 2*x*y = 1 has no rational solution (degree argument: a polynomial solution of degree k gives left side of degree k + 1 > 0) so the integral is non-elementary (erfi) |
| Hermite reduction and Rothstein-Trager | rational f = A/B: Hermite reduction splits int A/B = P/Q + int C/D with D squarefree; Rothstein-Trager gives the logarithmic part as sum over the roots of R(z) = resultant_x(C - z*D', D): int 1/(x**2 - 2) = (1/(2*sqrt(2)))*ln abs((x - sqrt 2)/(x + sqrt 2)), 0.15634507541 by quadrature on [3, 5] against 0.15634507541 closed form; Hermite check int_0^2 1/(x**2 + 1)**2 = [x/(2*(x**2 + 1)) + atan(x)/2] = 0.75357435890 (both) |
| Lazard-Rioboo-Trager subresultant form | avoid algebraic number fields by computing the subresultant chain: the log terms are expressed with factors of the squarefree resultant and gcds from the subresultants: smaller coefficient swell than the naive splitting field |
| Risch algorithm structure | transcendental tower: integrate by recursion on the top generator (logarithmic: polynomial part and Liouville log terms; exponential: Risch differential equation y' + f*y = g with degree bounds); algebraic extensions: Trager/Bronstein with divisor torsion test; decision is complete for elementary functions (integral exists in finite terms or proof of none) |
| Risch-Norman and parallel Risch heuristics | ansatz with unknown coefficients for the polynomial/log/exp structure and linear algebra over the constants: finds elementary antiderivatives fast but never proves non-elementarity; use as the fast path before the full decision procedure |
| Non-elementary special-function reductions | the standard outputs of the non-elementary decision: erf/erfi (e**(+-x**2)), Si/Ci (sin x/x, cos x/x), Ei/li (e**x/x, 1/ln x), Fresnel (e**(i*x**2)), incomplete gamma (x**a*e**-x), incomplete beta, polylogarithms (ln(1 - x)/x), elliptic integrals (algebraic with a cubic or quartic), x**x and x**(1/x) (no closed form, series sum (-1)**(n+1)*n**-n) |
| **Validated numerics** | |
| Taylor-model enclosure of an integral | e**(-x**2) = sum (-1)**k*x**(2k)/k! integrated exactly on [0, 1] with a remainder bound: [lower, upper] = sum_(k<=N) (-1)**k/(k!*(2k+1)) +- 1/((N+1)!*(2N+3)): widths 9.3e-3, 2.6e-5, 2.6e-8, 1.2e-11 for N = 3, 6, 9, 12, each interval containing int_0^1 e**(-x**2) = 0.746824132812427 (rational arithmetic, no rounding) |
| Monotone interval Riemann sum | for monotone f: h*sum f(x_(i+1)) <= I <= h*sum f(x_i): width h*abs(f(a) - f(b)): 6.32e-2, 6.32e-3, 6.32e-4 for n = 10, 100, 1000 on e**(-x**2): first order only: use only as a last-resort certificate |
| Gauss error bound (Peano-Davis) | n-point Gauss on [-1, 1]: abs(error) <= 2**(2n+1)*(n!)**4/((2n + 1)*((2n)!)**3)*max abs(f**(2n)) with the 2n-th derivative enclosed by automatic differentiation on intervals: f = e**x, n = 5: bound 2.2e-9, actual 8.3e-10 (ratio 2.7); rigorous when the derivative enclosure and the arithmetic are outward-rounded |
| Bernstein-ellipse bound | f analytic and bounded by M on the ellipse E_rho: abs(I - G_n) <= 64*M/(15*(rho**2 - 1)*rho**(2n)) for Gauss (Trefethen, ATAP Theorem 19.3): the basis of rigorous adaptive Gauss-Legendre in ball arithmetic (Petras; Johansson): choose n and the subdivision from rho and M, with the integrand evaluated in ball arithmetic |
| Dependency problem | the natural interval extension of x - x on [0, 1] is [-1, 1]: interval quadrature of a sum with repeated variables overestimates; Taylor models (Makino-Berz) and affine arithmetic cancel the first-order dependency; Lohner QR wrapping control matters for ODE-based enclosures |
| Rigorous floating-point | to certify a floating-point result use directed rounding on every operation (or ball arithmetic Arb), not the two-method comparison: two agreeing methods remain a numerical stamp (`Quadrature`, err_is_rigorous = 0) |

Fallback Contour, Surface and Integral-Equation Evaluation (checked in pure Python):

| expression | result |
|---|---|
| **Numerical contour integrals** | |
| Trapezoid on a circle | (1/(2*pi*i))*oint g(z) dz over abs(z - c) = R with g analytic in an annulus: error O(rho**-N) with rho the ratio of the nearest singularities across the circle; zero-counting integral N(g) = (1/(2*pi*i))*oint g'/g dz for g = (z - 0.3 - 0.2i)(z + 0.4 - 0.1i)(z - 0.1 + 0.5i)(z - 2.5), R = 1: errors 3.7e-3, 2.2e-5, 4.4e-10, 8.9e-16 for N = 8, 16, 32, 64 (rate 0.51**N set by the root nearest the circle); round to the nearest integer once the error is below 0.1 |
| Root recovery from contour moments | s_k = (1/(2*pi*i))*oint z**k*g'(z)/g(z) dz = sum of z_j**k over the roots inside (k = 0, 1, 2, 3 with N = 64): Newton identities e_1 = s_1, e_2 = (e_1*s_1 - s_2)/2, e_3 = (e_2*s_1 - e_1*s_2 + s_3)/3 give the polynomial whose roots (Durand-Kerner, 60 iterations) agree with the true roots to 1e-12; for m roots the first m moments suffice, for multiple roots use the Hankel-pencil (Kravanja-Van Barel) or Beyn contour eigen-solver (see Fallback eigenproblem methods) |
| Contour derivatives (Cauchy) | f**(n)(0) = n!/(2*pi*i)*oint f(z)/z**(n+1) dz = n!/N*sum_j f(z_j)/z_j**n with N nodes: needs N > n (aliasing otherwise: n = 10, N = 8 error 1.8e6); e**z, n = 10, R = 1: errors 9.3e-11 (N = 16) and 1.4e-9 (N = 32) from roundoff n!*eps*max abs f/R**n |
| Radius selection for Cauchy derivatives | roundoff amplification n!*max_(abs z = R) abs f/R**n: for f = e**z the bound e**R/R**n is minimal at R = n; too small R = 1e-3 returns -3.8e20 for the tenth derivative and R = 50 returns 6.1e9 (cancellation): choose R by minimizing max abs f/R**n on the circle |
| Real integrals by closing contours numerically | for int over R of a meromorphic function decaying faster than 1/abs(z) close in the half plane and sum 2*pi*i*Res; numerically: integrate on a large semicircle only if the decay is not enough, and compute residues by small-circle trapezoid (the same Cauchy formula with N = 16) |
| Inverse Laplace transforms | Talbot, Weeks and de Hoog contour methods are numerical Bromwich integrals (see the Laplace transform catalog), accurate to 10-12 digits with 20-40 evaluations when the transform is analytic off the negative real axis |
| **Curves, surfaces and manifolds** | |
| Closed analytic curves | parametrize periodically and use the trapezoid rule in the parameter: arc length of the ellipse a = 2, b = 1 (9.688448220547675) with errors 8.8e-3, 3.6e-5, 1.9e-9, 0 for n = 8, 16, 32, 64; Gauss on a non-periodic parametrization loses the geometric rate |
| Surface of revolution and parametric surfaces | area = int int sqrt(E*G - F**2) du dv with E, F, G the first fundamental form: sphere: Gauss-Legendre in the polar angle times trapezoid in azimuth is exact (4*pi to 1e-15 with 6 x 12 points); the apparent pole singularity sin(theta) is a smooth factor in theta |
| Polyhedral approximation of area | the inscribed triangulation of the unit sphere (n latitude x 2n longitude bands) has relative area deficit 3.18e-2, 8.0e-3, 2.0e-3 for n = 8, 16, 32: O(h**2) from below (ratio 4 per doubling); one Richardson step (4*A_2n - A_n)/3 gives deficits 7.9e-5 and 5.2e-6 (order 4) |
| Sampling uniform on a manifold | S**(d-1): normalized Gaussian vector; ball: direction times r = U**(1/d); surfaces by rejection with the area density or by the parametrization with a density correction sqrt(E*G - F**2): Monte Carlo error O(N**-1/2) independent of the embedding dimension |
| Implicit surfaces and level sets | delta-function smoothing int f*delta_eps(phi)*abs(grad phi) dx with width eps proportional to h is first-order accurate; a cut-cell or marching-simplex surface reconstruction gives O(h**2); an exact parametrization is preferred when available |
| Stokes and divergence as certificates | verify a computed flux by the divergence theorem: int_V div F dV against oint F.n dS computed with independent quadratures on the volume and surface: agreement to 1e-10 is a strong check of both discretizations |
| **Integral equations (evaluation level)** | |
| Nystrom method | replace int k(x, y)*u(y) dy by sum w_j*k(x, x_j)*u(x_j) and solve the linear system (I - lambda*K_w)*u = f at the nodes; error equals the quadrature error for k*u; rank-1 kernel k = x*y on [0, 1] with u = 1 + int k*u: 2, 3, 5-point Gauss reproduce u = 1 + 3*x/4 to 4e-16 |
| Kernel with a kink | k = min(x, y) (Brownian covariance): the top eigenvalue 4/pi**2 computed by Nystrom with symmetric weight scaling sqrt(w_i)*k*sqrt(w_j): errors 1.9e-3, 5.0e-4, 1.3e-4 for n = 8, 16, 32 (order 2, not the Gauss order): split the interval at the diagonal or use panel-wise Gauss (kink at the panel boundary) |
| Fredholm determinant | det(I - lambda*K) ~ det(delta_ij - lambda*sqrt(w_i)*k(x_i, x_j)*sqrt(w_j)) with Gauss weights (Bornemann): analytic kernel exp(-(x - y)**2), lambda = 0.7: errors 1.7e-6, 4.4e-10, 4.3e-14, 5.6e-17 for n = 4, 6, 8, 10 (exponential); rank-1 xy: exact 2/3; kink kernel min(x, y), lambda = 1 (exact cos 1): 8.0e-4, 2.1e-4, 5.5e-5, 1.4e-5 for n = 8..64 (order 2) |
| Volterra equations of the second kind | trapezoid product rule u_i = (f_i + h*(u_0/2 + sum_(j=1..i-1) u_j))/(1 - h*k_(ii)/2): for u(x) = 1 + int_0^x u dt (exact e**x): errors 8.9e-4, 2.2e-4, 5.5e-5, 1.4e-5 for n = 16..128 (order 2); weakly singular Volterra kernels use convolution quadrature (previous chapter) |
| First kind and ill-posed equations | int k(x, y)*u(y) dy = f(x) is ill-posed (Picard criterion: coefficients of f must decay faster than the singular values of k): Tikhonov (K**T*K + alpha*I) u = K**T*f with alpha chosen by the discrepancy principle or the L-curve; truncated SVD; the condition number of the Nystrom matrix grows without bound with n |
| Fast evaluation of the matrix-vector products | N x N Nystrom systems solved by GMRES need O(N**2) per iteration: use the fast multipole method, hierarchical matrices (H-matrix) or butterfly compression for oscillatory kernels to reach O(N log N) |
| Collocation versus Galerkin | collocation: unknowns at nodes, matrix entries need one singular integral each; Galerkin: double integral per entry (more expensive, symmetric positive definite for symmetric kernels and giving optimal norm convergence) |

Fallback Floating-Point Kernels for Quadrature - Summation, Stable Evaluation and Vectorized Loops (checked in pure Python):

| expression | result |
|---|---|
| **Summation of the weighted sample values** | |
| Error bounds by method | naive recursive sum: abs error <= (n - 1)*u*sum abs(x_i); pairwise (cascade) sum: <= ceil(log2 n)*u*sum abs(x_i); Kahan: (2*u + O(n*u**2))*sum abs(x_i); Neumaier: <= u*abs(sum) + O(n**2*u**2)*sum abs(x_i) (u = 2**-53); doubled precision double-double: O(u**2) |
| Neumaier step | t = s + x; if abs(s) >= abs(x): c += (s - t) + x else c += (x - t) + s; s = t; result s + c: handles the case where the new term exceeds the running sum (Kahan's original loses it); cost 4 extra flops per term, no extra memory |
| Measured on mixed-scale data | 1e5 values random sign, magnitudes 1e-8..1e8 (condition sum abs/abs sum = 2.6e2): naive error 4.8e-5, pairwise 1.2e-6, Neumaier 0.0 (exact to the last bit); 1e6 additions of 0.1: naive error 1.33e-6 (worst-case bound (n - 1)*u*sum = 1.1e-5), pairwise 0, Neumaier 0 |
| Which to use in a quadrature loop | pairwise (blocks of 8..64 then a binary tree) costs the same as naive and is vectorizable; Neumaier when the condition exceeds 1e4 (oscillatory integrals, tanh-sinh tails summed from 1e-300 upwards); sum the panel results in ascending magnitude or in a fixed tree so the result is reproducible across thread counts |
| Deterministic parallel reduction | fixed block size and fixed combination tree: the result is bitwise identical for any number of threads; atomic floating-point accumulation is not deterministic and breaks the stamp comparison between two runs |
| **Stable evaluation of integrands near their singular points** | |
| Cancellation near a removable point | (1 - cos x)/x**2 at x = 1e-8 evaluates to 0.0 in double precision; 2*sin(x/2)**2/x**2 gives 0.5; at x = 1e-5 the naive form has error 4.1e-8 against 4.2e-12 for the stable form: the endpoint nodes of double-exponential rules sit at 1e-300 so integrands must be written in cancellation-free forms |
| expm1 and log1p forms | (e**x - 1)/x at 1e-8: 0.9999999939 against 1.0000000050 with expm1(x)/x; ln(1 + 1e-17) = 0.0 against 1e-17 with log1p: apply to integrands such as (x**a - 1)/ln x, ln(1 + x)/x, (1 - e**-x)/x |
| Complementary variable | pass 1 - x as a second argument computed from the transformation (see tanh-sinh): integrands with sqrt(1 - x), (1 - x)**a, ln(1 - x) near x = 1 lose all digits otherwise |
| Argument reduction for periodic integrands | evaluate sin, cos of (omega*x) after reducing omega*x mod 2*pi in extended precision (Cody-Waite) when omega*x > 1e5: the relative error of the argument omega*x*u becomes an absolute phase error omega*x*u in the integrand |
| **Fast evaluation of the interpolants used by integrators** | |
| Barycentric Lagrange | p(x) = sum w_k*f_k/(x - x_k) divided by sum w_k/(x - x_k) with weights (-1)**k (halved at the ends) at Chebyshev-Lobatto points: O(n) per evaluation, forward-stable (Higham): degree 200 interpolant of 1/(1 + 25*x**2) has maximum error 1.8e-15 on 7 test points; no Vandermonde system, no Runge instability at Chebyshev nodes |
| Clenshaw recurrence for Chebyshev sums | b_k = 2*x*b_(k+1) - b_(k+2) + a_k, p = x*b_1 - b_2 + a_0 for sum a_j*T_j(x): 2 multiplications per coefficient, backward-stable; degree 59 sum agrees with the cosine form to 0.0; use the modified (Reinsch) recurrence near x = +-1 where the 2x factor makes the plain form lose digits |
| Integral of a Chebyshev series | int_(-1)^1 sum a_j*T_j = sum_(j even) 2*a_j/(1 - j**2): for e**x with n = 16 the result has error 4.4e-16; integration of the series is a dot product with fixed weights (Clenshaw-Curtis in coefficient space), cost O(n) after the O(n log n) DCT |
| Vectorization and batching | evaluate the integrand over a whole panel as one array call (SIMD width 4 for AVX2 doubles, 8 for AVX-512): 15 nodes of a K15 panel = 4 AVX2 vectors (padded to 16) or 2 AVX-512 vectors; nodes and weights are precomputed constant tables per rule (struct of arrays); the adaptive loop works on batches of 8-32 panels per iteration to amortize the vector call overhead |
| Table reuse across levels | tanh-sinh and Clenshaw-Curtis tables are nested by level: store only the new nodes of each level (about half of the 781 nodes of level 6 are new); Gauss-Legendre tables are keyed by n and computed once (Newton cost O(n**2) or Bogaert O(n)) |
| Precision of the integrand | when the integrand is evaluated in single precision, the quadrature error floor is 6e-8 times sum abs(w_i*f_i): accumulate in double and use a single-precision rule only when the requested tolerance is above 1e-5 |

Fallback Counterexamples - Where Each Method Fails and the Stable Alternative (checked in pure Python):

| expression | result |
|---|---|
| **Polynomial interpolatory rules** | |
| Newton-Cotes divergence (Runge) | closed Newton-Cotes with n intervals on int_(-1)^1 1/(1 + 25*x**2) dx = (2/5)*atan(5) = 0.5493603: errors -7.5e-2, -2.5e-1, 3.9e-1, 1.0, -5.9, 1.5e2, -4.9e3 for n = 4, 8, 10, 14, 20, 30, 40: divergence with oscillating sign, because the weights grow (sum abs(w) = 2.0, 2.9, 6.1, 40.7, 1088, 4.2e5, 2.2e8) and the interpolating polynomial diverges at the ends; fix: composite low order, Gauss, or Clenshaw-Curtis |
| Gauss against composite Simpson on the same integrand | Gauss-Legendre with 8, 16, 32, 64, 128 points: 4.1e-2, 1.8e-3, 3.1e-6, 9.3e-12, 0 (geometric, rho = 1.2198); composite Simpson with 16, 32, 64, 128, 256 panels: 2.7e-3, 1.8e-5, 9.1e-9, 5.2e-10, 3.3e-11 (order 4 asymptotically, ratio 16 from 128 to 256 panels): Gauss reaches 9.3e-12 with 64 points where Simpson needs more than 256 panels |
| Gauss on an endpoint power singularity | f = x**a on [0, 1]: errors n**(-2*(a + 1)): a = -1/2: 1.0e-1, 5.3e-2, 2.7e-2, 1.3e-2 for n = 8..64 (order 1); a = 1/2: 1.7e-4 .. 3.8e-7 (order 2.9); a = 3/2: 1.9e-6 .. 7.4e-11 (order 4.9): the singular order is read off the slope, and the fix is Gauss-Jacobi or a power substitution |
| Gauss on a discontinuity | step at 0.1 on [-1, 1] (exact 0.9): errors 1.0e-1, 5.3e-2, 2.3e-2, 1.7e-2 for n = 10, 20, 40, 80 (order about 1, no monotone decay: depends on node position); kink abs(x - 0.1): 2.5e-3, 8.7e-4, 7.3e-6, 1.6e-4 (erratic): split at the discontinuity (located by the adaptive error estimate) |
| Termwise integration outside the radius of convergence | int_0^2 1/(1 + x**2) dx = atan 2 = 1.1071: termwise partial sums of sum (-1)**k*2**(2k+1)/(2k+1) are 2.0, -0.667, 5.733, -12.55, 44.34, -141.8 (radius of convergence 1 < 2): divergent; re-expand about the panel centre (x = 1: radius sqrt 2) or integrate numerically |
| **Extrapolation and series acceleration** | |
| Epsilon algorithm on a logarithmically convergent sequence | S_n = sum_(k<=n) 1/k**2 (limit pi**2/6, error ~1/n): the Wynn even columns for n = 1..16 give errors 6.1e-2 (raw), 3.2e-2, 2.3e-2, 1.8e-2, 1.6e-2, 1.4e-2, 1.4e-2, 1.3e-2: no acceleration (the sequence is not a sum of geometric terms); Levin u-transform with k = 2, 4, 6, 8, 10, 12 gives 6.0e-3, 2.0e-5, 3.2e-8, 3.1e-9, 5.0e-11, 7.9e-12: select the transform by the convergence type (geometric -> Wynn, logarithmic or algebraic -> Levin u or Richardson in 1/n) |
| Richardson with a wrong exponent | trapezoid on sqrt(x) with the h**2 assumption: error 4.5e-4 (against 1.1e-3 raw), improvement 2.5x instead of the 40x of the correct exponent 1.5: determine the exponents from the endpoint-exponent probe first |
| Romberg on singular integrands | sqrt(x): 1.7e-5 after 9 rows (513 evaluations, order 1.5 only) against exp(x): 2.2e-16 after 6 rows (33 evaluations) |
| **Singular and oscillatory integrals** | |
| Tanh-sinh with exponent below -0.98 | int_0^1 x**-0.99 dx = 100: result 99.91 (error 9.0e-2) at every level because the cut mass 100*e**-7 is dropped; the cure is the substitution x = u**100 or adding the analytic tail |
| Tanh-sinh through an interior singularity | abs(x - 1/3)**-0.5 on [0, 1]: errors 2.6e-1, 1.8, 3.5e-1 (random with the node alignment); split gives 2.7e-15 |
| Levin at a stationary point | int_(-1)^1 e**(i*w*x**2) dx: 14-node Levin error 3.8e-1, 1.8e-1, 8.9e-2 at w = 20, 100, 400 (error decays only like w**-1/2 because the collocation of a singular ODE is wrong near x = 0); fix: split and use the stationary-phase term plus endpoint terms (errors 1.2e-3, 5.0e-5, 3.1e-6) |
| Gauss-Laguerre and Hermite on slowly decaying or non-smooth integrands | see the generalized-Gauss chapter: algebraic tails and kinks give O(n**-1) errors (6.1e-2 to 3.2e-3 for n = 5..80) |
| Fixed Gauss at high frequency | 20 and 60 points on int_0^1 e**x*e**(i*w*x) dx at w = 1000: errors 2.1e-1 and 2.3e-1 (fewer than 2 points per cycle gives no information): the cost is O(w) |
| **Stochastic methods** | |
| Infinite-variance integrand in plain MC | int_0^1 x**-0.75 dx = 4: the variance integral of x**-1.5 diverges; median absolute errors 4.3e-1, 3.5e-1, 1.1e-1 for N = 1e3, 1e4, 1e5 (not the N**-1/2 law: the central limit theorem fails); the substitution x = u**4 makes the integrand the constant 4 (zero variance): inspect the integrand's tail exponent before choosing MC |
| Unrandomized QMC error bars | a single unshifted lattice or Sobol set has no error estimate and its error is not typical: N = 1021 unshifted 7.3e-5 against 6.4e-7 averaged over random shifts: report the standard deviation over randomized replicates |
| Plain MLMC when the payoff is discontinuous | for an indicator payoff with Euler coupling the level variance decays only like 2**(-l/2) (beta = 1/2 < gamma = 1): complexity eps**(-2.5) instead of eps**-2: smooth the payoff (conditional expectation) or use a multilevel method with adaptive refinement near the discontinuity |
| Importance sampling with the wrong tail | proposal with lighter tails than the integrand gives infinite variance (weights p/q unbounded): check that p/q is bounded or use the defensive mixture |
| **Multidimensional** | |
| Tensor product in high dimension | n**d points: 5 points per direction in d = 10 needs 9.8e6 evaluations; Genz-Malik with d = 10 needs 1245 points per region; Smolyak or QMC for d above 7 |
| Genz-Malik outside its range | the center weight is negative and the 2**d vertex nodes dominate for d above 7; the embedded error estimate is conservative (4x on the test above) and not a bound |
| Duffy without the Jacobian | applying the collapsed coordinates but forgetting the Jacobian u (or the singularity exponent in Gauss-Jacobi) gives an integrand that is still singular and a rule converging at O(h) instead of exponentially (midpoint on the original triangle: 1.3e-2, 3.1e-3, 7.9e-4) |
| **Data and certification** | |
| Negative-weight rules on noisy data | closed Newton-Cotes n = 20 has sum abs(w) = 1088 on 21 points (total weight 2): the largest weight is at least 52, so noise sigma on one sample becomes at least 52*sigma in the integral; use positive-weight rules |
| Bayesian quadrature with a poor lengthscale | l = 0.03 on 12 nodes at spacing 1/12: error 1.5e-1 and the posterior mean falls to zero between nodes; l = 3: weights with sum abs(w) = 14: choose by marginal likelihood |
| Cauchy-integral derivative | N <= n nodes alias (n = 10, N = 8: 1.8e6 error); radius too small or too large amplifies roundoff by 1e20 or 1e10 |
| Floating-point agreement is not a proof | two agreeing quadratures can both be wrong when the integrand has a feature narrower than both samplings (adaptive Simpson returned 4.9e-12 for 1.77e-2; only a rigorous bound such as the Taylor-model or Gauss-derivative enclosure certifies) |

Fallback Adaptive Monte Carlo Families, Pade-Borel Resummation of Integral Series and Multivariate Laplace Asymptotics (checked in pure Python):

| expression | result |
|---|---|
| **Adaptive Monte Carlo integrators (Cuba family)** | |
| VEGAS adaptive importance sampling | separable density g(x) = prod_k g_k(x_k) piecewise constant on nb bins per axis; per iteration accumulate d_i = sum (f*J)**2 per bin, smooth, compress with ((d_i/D - 1)/ln(d_i/D))**alpha (alpha = 1.5 damping) and redraw the bin edges to equalize the damped weights; combine iterations by inverse-variance weights discarding the first (warm-up); cost O(N*d) per iteration, memory O(d*nb) |
| VEGAS measured | f = 100*exp(-100*((x - 0.3)**2 + (y - 0.6)**2))/pi on [0, 1]**2 (integral 1): plain MC with N = 1e5: 0.9996 with standard error 1.2e-2; VEGAS 50 bins, 6 iterations of N = 2e4: iteration standard errors 2.7e-2, 3.7e-3, 2.3e-3, 2.2e-3, 2.4e-3, 2.3e-3 and the combined result 1.002 +- 1.1e-3 (variance gain about 120 at equal evaluations) |
| Where VEGAS fails | non-separable structure (a ridge along a diagonal, or several well-separated peaks in distinct coordinate combinations): the product density cannot follow it and the variance stalls; use a multi-channel mapping, Suave (VEGAS in recursively subdivided regions with importance by the region's variance) or Divonne (stratification by partitioning, then cubature in regions) |
| Cuhre | deterministic: globally adaptive subdivision with degree-7/5 (d = 2), 9/7 (d = 3 or higher by Genz-Malik) embedded rules (see the Genz-Malik entry); preferred for smooth integrands with d <= 5 |
| Choice among Cuba routines | Cuhre: smooth, d <= 5; Vegas: high dimension with a separable peak; Suave: mixed; Divonne: peaked or discontinuous with a known number of peaks; the error estimate of MC routines is a statistical one (report the chi-square per degree of freedom across iterations: above 2 means the estimate is unreliable) |
| **Pade and Borel resummation of divergent integral series** | |
| Pade for a Stieltjes series | the divergent series e**w*E_1(w) ~ sum (-1)**k*k!/w**(k+1) is a Stieltjes series (moments of a positive measure): its diagonal Pade approximants [n/n] converge to the integral for every w > 0: at w = 1 (best truncation error of the asymptotic series 4.0e-1) the [n/n] approximants of sum (-1)**k*k!*t**k give errors 1.9e-2, 2.5e-3, 4.7e-4, 1.1e-4, 3.2e-5, 9.9e-6 for n = 2, 4, 6, 8, 10, 12 (exact e*E_1(1) = 0.5963473623) |
| Borel-Laplace summation of factorial series | for a_k ~ k! write B(s) = sum a_k*s**k/k! (convergent near s = 0), then f = int_0^inf e**-s*B(s*t) ds: for sum (-1)**k*k!*t**k, B(s) = 1/(1 + s) and f(t) = int_0^inf e**-s/(1 + s*t) ds reproduces the function exactly; singularities of B on the positive real axis (renormalon-type) make the sum ambiguous by an imaginary part exp(-1/t) |
| Borel-Pade and conformal Borel maps | continue B(s) beyond its radius of convergence by Pade (or by a conformal map of the cut plane) before the Laplace integral: needed when B has a finite radius and the series is long (tens of terms); numerical stability needs extended precision for the Pade solve (Hankel conditioning) |
| Optimal truncation and superasymptotics | truncate at the smallest term (index about the large parameter, term size e**-w*sqrt(2*pi/w)) and then resum the remainder by Berry's smoothing (error function in the term index) to reach exponentially small accuracy beyond all orders |
| **Multivariate Laplace and saddle-point integrals** | |
| Laplace formula in d dimensions | int e**(-w*h(x)) f(x) d**d x ~ (2*pi/w)**(d/2)*f(x_0)*e**(-w*h(x_0))/sqrt(det H(x_0)) for h with a unique nondegenerate interior minimum x_0 and Hessian H; relative correction O(1/w) with an explicit second term from the third and fourth derivatives of h and the second derivative of f |
| Degenerate and boundary maxima | quartic minimum h ~ x**4: factor Gamma(1/4)/(2*(w*c)**(1/4)) in place of the Gaussian; boundary minimum with h'(a) > 0 gives half the Gaussian factor and a different power of w; handle by the substitution that makes h linear (Watson lemma) |
| Adaptive Gauss-Hermite as the numerical Laplace method | center at the mode and scale by the Hessian (the entry in the generalized Gauss chapter): 20-point rule recovers the Gaussian to 1e-10 where the uncentered rule has 76% error; in d dimensions a tensor or sparse rule on the whitened variables (Hessian Cholesky) |
| Integrals with several saddle points | sum contributions of every contributing saddle (those through which the steepest-descent path passes); Stokes phenomena switch contributions on and off across Stokes lines: after crossing a line a subdominant saddle can appear with a smoothly switched-on coefficient (erfc smoothing, Berry) |

Fallback Integration as an ODE, Nested Sparse Counts, Spectral Antiderivatives and Stochastic Integrals (checked in pure Python):

| expression | result |
|---|---|
| **Quadrature through an embedded Runge-Kutta pair on y' = f(x)** | |
| Dormand-Prince 5(4) as a quadrature rule | nodes c = (0, 1/5, 3/10, 4/5, 8/9, 1, 1), order-5 weights b = (35/384, 0, 500/1113, 125/192, -2187/6784, 11/84, 0) and embedded order-4 weights b_hat = (5179/57600, 0, 7571/16695, 393/640, -92097/339200, 187/2100, 1/40): verified exact rational arithmetic: b integrates x**0..x**4 exactly (degree 4, error 1.9e-4 at x**5), b_hat through x**3 (2.6e-4 at x**4); FSAL (c_7 = 1 and the seventh stage is the first of the next step) gives 6 evaluations per step; the sum of absolute weights is 1.645 |
| Step controller | accept if abs(q5 - q4) <= tol*h/(b - a); new step h*min(5, max(0.2, 0.9*(tol_h/err)**(1/5))); measured on f = e**x: tol 1e-6: 4 steps (24 evaluations) with true error 1.6e-8; tol 1e-10: 24 steps (156 evaluations), error 3.7e-13 |
| Cost against Gauss-Kronrod | sqrt(x) on [0, 1]: tol 1e-10 needs 188 steps, 34 rejected, 1332 evaluations (error 1.4e-12) against 465 evaluations for adaptive G7-K15; sin(30x): 539 steps and 3360 evaluations (error 4e-14): a degree-4 rule per 6 evaluations is far less efficient than degree 22 per 15: use the RK pair only when the integral is one component of an ODE system (dense output, event location, shared stepping) |
| Gauss collocation equivalence | the s-stage Gauss-Legendre implicit Runge-Kutta method applied to y' = f(x) reproduces the s-point Gauss rule (order 2s) and the Radau IIA and Lobatto IIIA families reproduce Radau and Lobatto quadrature: stage values give the antiderivative at the nodes at no extra cost |
| Integrals depending on a parameter as ODE systems | append the integral to the state: y' = f(x, p), s' = df/dp (variational equations) to get the sensitivity of the integral by the same step sequence: cost 2x for one parameter (forward) or the adjoint for many (see the derivative-methods catalog) |
| **Nested sparse grids (Clenshaw-Curtis levels 2**l + 1 points)** | |
| Unique point counts (level 0..4) | d = 1: 1, 3, 5, 9, 17; d = 2: 1, 5, 13, 29, 65; d = 3: 1, 7, 25, 69, 177; d = 4: 1, 9, 41, 137, 401 (verified by set union of the nested Smolyak index set); the full tensor grid at level 4 has 289, 4913, 83521 points for d = 2, 3, 4: sparse is 4.4x, 28x, 208x smaller |
| Genz-Keister nested Gauss-Hermite | nested extension of the Hermite rule with 1, 3, 9, 19, 35 points for degrees of exactness 1, 5, 15, 29, 51 (textbook table values): the standard ingredient of sparse grids on R**d with the Gaussian weight |
| Gauss-Patterson in sparse grids | nested 1, 3, 7, 15, 31, 63 points with degrees 1, 5, 11, 23, 47, 95 (about 1.5 times the number of points against 2 for Gauss): fewer distinct points than Clenshaw-Curtis levels at equal degree, check the sign of the weights of the member used when positivity is needed |
| **Spectral antiderivative and cumulative integrals** | |
| Chebyshev antiderivative coefficient recurrence | from f = sum a_j*T_j: int f dx = sum b_j*T_j with b_j = (a_(j-1) - a_(j+1))/(2*j) for j >= 2, b_1 = a_0 - a_2/2, and b_0 fixed so that the antiderivative vanishes at -1; for e**x with n = 16 the cumulative integral has maximum error 1.7e-16 over the interval (cost O(n log n)); the cumulative trapezoid is only O(h**2) |
| Chebfun-style splitting | non-smooth f is split at detected breakpoints and each piece resolved by its own Chebyshev expansion (degree from the plateau test); the integral is the sum of the piecewise weighted coefficient sums |
| **Stochastic integrals (evaluation level)** | |
| Ito versus Stratonovich Riemann sums | int_0^1 W dW: left-point sums (Ito) equal (W_1**2 - 1)/2 + error with rms 1.81e-1, 9.0e-2, 4.3e-2, 2.3e-2 for N = 16, 64, 256, 1024 (predicted sqrt(h/2) = 1.77e-1, 8.8e-2, 4.4e-2, 2.2e-2: half-order); the midpoint sums converge to the Stratonovich value W_1**2/2 to 1e-15 for every N (the difference is the quadratic variation correction (1 - sum dW**2)/2 removed exactly) |
| Strong order of Euler and Milstein | geometric Brownian motion dX = 0.5*X dt + X dW over [0, 1], mean absolute error against the exact solution (4000 paths): Euler 3.3e-1, 2.3e-1, 1.7e-1, 1.2e-1, 7.8e-2 for N = 8, 16, 32, 64, 128 (order 1/2); Milstein 9.7e-2, 4.8e-2, 2.7e-2, 1.4e-2, 6.7e-3 (order 1): the iterated integral int W dW supplies the missing second-order term 0.5*sigma*sigma'*(dW**2 - h) |
| Multidimensional iterated integrals | Milstein in several driving noises needs the Levy areas int (W_i dW_j - W_j dW_i): not exactly computable from increments in d >= 2 unless the diffusion fields commute (commutative noise) or the areas are simulated (Gaines-Lyons, Wiktorsson); use the Euler or the derivative-free Platen scheme otherwise |
