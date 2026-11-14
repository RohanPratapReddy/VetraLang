Scope: Exhaustive catalog of Mellin transforms and inverse Mellin transforms: definition, fundamental strip of holomorphy, pointwise and L**2 inversion (Bromwich, Plancherel, Parseval), relations to the bilateral Laplace, Fourier, Laplace, Stieltjes, Hankel and cosine/sine transforms and to Dirichlet series, operational properties (scaling, power and logarithm multiplication, x -> 1/x, power substitution, Euler operator, derivative and integral rules, multiplicative convolution, correlation and product theorems, strip translation, analytic continuation and pole-to-asymptotics dictionary), a numerically checked pair table (powers and truncated powers, rational and algebraic functions, logarithms and inverse trigonometric functions, exponentials, Gaussians, erf/erfc, trigonometric and hyperbolic kernels, Bose-Einstein/Fermi-Dirac/theta kernels, Gamma/Beta/zeta/eta/Lerch/polylogarithm, Bessel J/Y/I/K, Struve, Airy, exponential integrals, hypergeometric 1F1/2F1/0F1, Meijer G and Fox H, orthogonal polynomial weights), Dirichlet series of arithmetic functions (mu, phi, sigma_k, Lambda, d, 1/zeta) with Perron's formula and the prime/divisor/partition asymptotics, Mellin-Barnes integrals, Barnes lemmas and Ramanujan's master theorem, harmonic sums and Flajolet-Odlyzko type asymptotics, Lindelof/Phragmen-Lindelof convexity, probability (products, ratios, moments, Zipf/power-law/log-normal/Gamma/Beta/Weibull/Pareto/stable laws), PDE (wedge, Euler and crack problems), finance (Black-Scholes, Asian options, Dufresne), analytic number theory (Riemann xi, Hecke), fast Mellin transform and Fourier-Mellin image descriptors, scale-equivariant machine learning, multidimensional and distributional Mellin transforms, zeta regularization and Paley-Wiener/Hardy-Titchmarsh type theorems.

Forward Mellin Transform: M{f}(s) = F(s) = int_(0..inf) x**(s - 1) * f(x) dx, analytic in fundamental strip alpha < Re(s) < beta
Inverse Mellin Transform (Bromwich): f(x) = (1 / (2*pi*i)) * int_(c - i*inf..c + i*inf) x**(-s) * F(s) ds (c in (alpha, beta))
Bilateral Laplace & Fourier Equivalence: sub x = e**(-t) => M{f}(s) = L_B{f(e**(-t))}(s) = F{f(e**(-t))}(-i*s)
Linearity: M{a*f + b*g}(s) = a*F(s) + b*G(s) on intersection of strips
Scaling Property (a > 0): M{f(a*x)}(s) = a**(-s) * F(s) (strip unchanged)
Power Multiplication (Shift in s): M{x**a * f(x)}(s) = F(s + a) (strip shifted: alpha - Re(a) < Re(s) < beta - Re(a))
Argument Power (p != 0): M{f(x**p)}(s) = (1 / abs(p)) * F(s / p) (x**(-1) gives F(-s), strip (-beta, -alpha))
Euler Differential Operator: M{(x * d/dx)**n f(x)}(s) = (-s)**n * F(s) (provided boundary terms vanish)
n-th Derivative Rule: M{f^(n)(x)}(s) = (-1)**n * (Gamma(s)/Gamma(s - n)) * F(s - n)
Integration Rule: M{int_(0..x) f(t) dt}(s) = -(1/s) * F(s + 1); M{int_(x..inf) f(t) dt}(s) = (1/s) * F(s + 1)
Multiplicative Mellin Convolution: (f *_* g)(x) = int_(0..inf) f(t)*g(x/t)*(dt/t) => M{f *_* g}(s) = F(s)*G(s)
Parseval-Mellin Formula: int_(0..inf) f(x)*g(x) dx = (1/(2*pi*i)) * int_(c - i*inf..c + i*inf) F(s)*G(1 - s) ds


Mellin Transform Pairs Table:

| time / radial function f(x) (x > 0) | Mellin transform M{f}(s) & fundamental strip |
|---|---|
| **Elementary & Algebraic Pairs** | |
| Delta impulse delta(x - x_0) (x_0 > 0) | x_0**(s - 1), entire in C |
| Truncated power x**a * H(1 - x) | 1 / (s + a), Re(s) > -Re(a) |
| Tail power x**a * H(x - 1) | -1 / (s + a), Re(s) < -Re(a) |
| (1 + x)**(-1) | pi / sin(pi*s), 0 < Re(s) < 1 |
| (1 + x)**(-a) (Re(a) > 0) | B(s, a - s) = Gamma(s)*Gamma(a - s)/Gamma(a), 0 < Re(s) < Re(a) |
| (1 - x)**(a - 1) * H(1 - x) (Re(a) > 0) | B(s, a) = Gamma(s)*Gamma(a)/Gamma(s + a), Re(s) > 0 |
| ln(1 + x) | pi / (s * sin(pi*s)), -1 < Re(s) < 0 |
| **Exponential, Trigonometric & Zeta Pairs** | |
| e**(-a*x) (Re(a) > 0) | a**(-s) * Gamma(s), Re(s) > 0 (Cahen-Mellin integral) |
| e**(-a*x**2) (a > 0) | (1/2) * a**(-s/2) * Gamma(s/2), Re(s) > 0 |
| sin(a*x) (a > 0) | a**(-s) * Gamma(s) * sin(pi*s / 2), -1 < Re(s) < 1 |
| cos(a*x) (a > 0) | a**(-s) * Gamma(s) * cos(pi*s / 2), 0 < Re(s) < 1 |
| (e**x - 1)**(-1) (Bose-Einstein) | Gamma(s) * zeta(s), Re(s) > 1 |
| (e**x + 1)**(-1) (Fermi-Dirac) | (1 - 2**(1 - s)) * Gamma(s) * zeta(s), Re(s) > 0 |
| **Special Function Pairs** | |
| Bessel J_nu(a*x) (a > 0) | (2**(s-1) * a**(-s) * Gamma((s+nu)/2)) / Gamma((nu-s)/2 + 1), -Re(nu) < Re(s) < 3/2 |
| Modified Bessel K_nu(a*x) (a > 0) | 2**(s-2) * a**(-s) * Gamma((s+nu)/2) * Gamma((s-nu)/2), Re(s) > abs(Re(nu)) |
| Complementary error function erfc(x) | Gamma((s + 1)/2) / (sqrt(pi) * s), Re(s) > 0 |

==================== MELLIN-BARNES INTEGRALS, RAMANUJAN MASTER THEOREM, HARMONIC SUMS & WEDGE PDES ====================

Advanced Mellin Asymptotic & Analytic Theorems:

Ramanujan's Master Theorem: if f(x) = sum_(k=0..inf) (phi(k)/k!)*(-x)**k near 0, then M{f}(s) = Gamma(s)*phi(-s)
Singularity-to-Asymptotics Dictionary: pole of order m+1 of F(s) at s = s_0 left of strip contributes (-1)**m/m! * res * x**(-s_0) * (ln x)**m as x -> 0+
Harmonic Sum Theorem: M{sum_k lambda_k * f(mu_k * x)}(s) = (sum_k lambda_k * mu_k**(-s)) * F(s) (separates weights & base)
Mellin-Barnes Representation: express hypergeometric, Meijer G, and Fox H functions as Bromwich integrals of Gamma products

Advanced Mellin Table:

| advanced Mellin / asymptotic structure | transform / expansion / application |
|---|---|
| Wedge / Sector Laplace PDE r**2*u_rr + r*u_r + u_(tt) = 0 | Mellin wrt r transforms to U_tt + s**2 * U = 0 (simple ODE in angle theta) |
| Meijer G-function G_(p,q)^(m,n)(x \| a_p; b_q) | inverse Mellin of prod Gamma(b_j+s)*prod Gamma(1-a_j-s) / (prod Gamma(1-b_j-s)*prod Gamma(a_j+s)) |
| Jacobi theta function theta(t) = sum_(n>=1) e**(-n**2*pi*t) | M{theta}(s) = pi**(-s) * Gamma(s) * zeta(2*s) (proves Riemann zeta functional equation) |
| Binary divide-and-conquer / trie harmonic sum | M{sum_(k>=0) f(2**k * x)}(s) = F(s) / (1 - 2**(-s)) (oscillatory log-periodic poles at 2*pi*i*k/ln 2) |

==================== DEFINITION, FUNDAMENTAL STRIP, INVERSION THEOREMS AND TRANSFORM RELATIONS ====================

Fundamental Strip: the set of s = sigma + i*t for which int_0^inf x**(sigma - 1)*abs(f(x)) dx < inf is a vertical strip alpha < Re(s) < beta (possibly empty or a half-plane); the strip is determined by the behavior of f at 0 (f = O(x**(-alpha - eps))) and at infinity (f = O(x**(-beta + eps)))
Analyticity: F(s) = M{f}(s) is holomorphic in the open fundamental strip, and F(sigma + i*t) -> 0 as abs(t) -> inf uniformly on compact sigma-intervals (Riemann-Lebesgue lemma for the Mellin transform)
Empty Strip Examples: f = 1 and f = e**x have no fundamental strip (no s with convergence); f = sin(x) and f = cos(x) are transformable only in conditionally convergent or Abel-summed senses
Two-Sided Behavior and Strip: f(x) ~ c_0*x**(a) at 0 and f(x) ~ c_inf*x**(-b) at infinity gives strip -a < Re(s) < b; the poles of F at s = -a and s = b with residues c_0 and -c_inf
Pointwise Inversion Theorem: f piecewise smooth (locally of bounded variation) on (0, inf) and x**(c - 1)*f(x) in L**1((0, inf), dx) => (f(x+) + f(x-))/2 = (1/(2*pi*i)) lim_(T->inf) int_(c-i*T)^(c+i*T) F(s)*x**(-s) ds; absolutely convergent when F(c + i*t) in L**1(dt)
Inversion Contour Independence: the inverse integral is independent of c in (alpha, beta); shifting the contour across poles of the continuation of F adds residues x**(-s_j) (asymptotic expansions of f)
Mellin-Plancherel Theorem: M is a unitary map (up to the factor 1/sqrt(2*pi)) from L**2((0, inf), x**(2*c - 1) dx) onto L**2(Re(s) = c); int_0^inf abs(f(x))**2*x**(2*c - 1) dx = (1/(2*pi)) int_(-inf)^inf abs(F(c + i*t))**2 dt (c = 1/2 is the unitary line for L**2(dx))
Mellin-Parseval Formula (General Line): int_0^inf f(x)*g(x)*x**(c - 1) dx = (1/(2*pi*i)) int_(Re(s) = c') F(s)*G(c - s) ds with c' and c - c' in the respective strips
Hausdorff-Young for the Mellin Transform: f in L**p((0, inf), x**(p*c - 1) dx), 1 <= p <= 2 => F(c + i*t) in L**q(dt), 1/p + 1/q = 1, with norm bound inherited from the Fourier transform in the logarithmic variable
Mellin as Bilateral Laplace Transform: with x = e**(-t), M{f}(s) = int_(-inf)^inf f(e**(-t))*e**(-s*t) dt = L_B{f(e**(-t))}(s); strips correspond to regions of convergence
Mellin as Fourier Transform: F(c + i*w) = F_t{f(e**(-t))*e**(-c*t)}(w) with F_t{g}(w) = int g(t)*e**(-i*w*t) dt (exponentially weighted Fourier transform in the logarithmic variable)
Mellin-Dirichlet Series Relation: for A(s) = sum_(n>=1) a_n*n**(-s) and F(x) = sum_n a_n*f(n*x): M{F}(s) = A(s)*M{f}(s) (Dirichlet series of the weights times the Mellin transform of the base function); Perron: A(s)/s = M{sum_n a_n*H(1 - n*x)}(s)
Mellin-Laplace Relation: M{L f}(s) = Gamma(s)*M{f}(1 - s) where (L f)(p) = int_0^inf e**(-p*x)*f(x) dx; Laplace transform = Mellin multiplier Gamma(s) after reflection s -> 1 - s
Mellin-Stieltjes Relation: M{S f}(s) = (pi/sin(pi*s))*M{f}(1 - s) for the Stieltjes transform (S f)(y) = int_0^inf f(x)/(x + y) dx (0 < Re(s) < 1)
Mellin-Fourier Cosine and Sine Relations: M{F_c f}(s) = Gamma(s)*cos(pi*s/2)*M{f}(1 - s) and M{F_s f}(s) = Gamma(s)*sin(pi*s/2)*M{f}(1 - s) (cosine and sine transforms are Mellin multipliers)
Mellin-Hankel Relation: M{H_nu f}(s) = 2**(s-1)*Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) * M{f}(2 - s) for H_nu f(k) = int_0^inf f(r)*J_nu(k*r)*r dr
Fourier-Mellin Transform: for f(r, theta) in polar coordinates, FM_f(s, m) = int_0^inf int_0^(2*pi) f(r, theta)*r**(s - 1)*e**(-i*m*theta) dtheta dr; scaling f(a*r, theta + alpha) multiplies it by a**(-s)*e**(-i*m*alpha)
Multidimensional Mellin Transform: F(s_1, ..., s_n) = int_(R_+**n) x_1**(s_1 - 1) ... x_n**(s_n - 1)*f(x_1, ..., x_n) dx; strip becomes a tube domain in C**n; applies to products of independent variables, Mellin convolution in n variables
Mellin Transform of Distributions: M{delta(x - a)}(s) = a**(s - 1) (entire); M{delta**(k)(x - a)}(s) = (-1)**k*(s - 1)(s - 2) ... (s - k)*a**(s - 1 - k); regularized by test functions of the form x**(s - 1) in D(0, inf); extends to the Zemanian-type space (Mellin analogue of the Fourier-Laplace transform of Schwartz distributions)

Mellin Operational Rules:

Scaling Property (Both Directions): M{f(a*x)}(s) = a**(-s)*F(s) and M{f(x/a)}(s) = a**s*F(s) for a > 0 (strip unchanged)
Power Scaling (Dilation by Power): M{f(x**p)}(s) = (1/abs(p))*F(s/p) (p != 0; the strip (alpha, beta) of F becomes p*(alpha, beta), reflected for p < 0)
Inversion x -> 1/x: M{f(1/x)}(s) = F(-s); strip (-beta, -alpha)
Power Multiplication: M{x**a*f(x)}(s) = F(s + a) (strip shifted by -a); a may be complex
Logarithm Multiplication: M{(ln x)**n * f(x)}(s) = F**(n)(s) (derivative in s); e.g. M{ln(x)*e**(-x)}(s) = Gamma'(s) = Gamma(s)*psi(s)
Euler Operator: M{x*f'(x)}(s) = -s*F(s) provided x**s*f(x) -> 0 at both ends; M{(x*d/dx)**n f}(s) = (-s)**n*F(s)
Euler Operator with Shifted Parameter: M{(x*d/dx + a)*f}(s) = (a - s)*F(s); M{prod_(j=1..n) (x*d/dx + a_j) f}(s) = prod (a_j - s)*F(s)
Derivative Rule: M{f'(x)}(s) = -(s - 1)*F(s - 1) (boundary terms vanish); M{f^(n)(x)}(s) = (-1)**n*(Gamma(s)/Gamma(s - n))*F(s - n)
Weighted Derivative Rule: M{x**n*f^(n)(x)}(s) = (-1)**n*(Gamma(s + n)/Gamma(s))*F(s) = (-1)**n*s*(s + 1) ... (s + n - 1)*F(s) (Mellin symbol of the Cauchy-Euler operators)
Second-Order Euler Operator: M{x**2*f''(x)}(s) = s*(s + 1)*F(s), M{x*f'(x)}(s) = -s*F(s), so M{x**2*f'' + a*x*f' + b*f}(s) = (s**2 + (1 - a)*s + b)*F(s)
Integration Rule (From 0): M{int_0^x f(t) dt}(s) = -(1/s)*F(s + 1), valid when s + 1 lies in the strip of f and Re(s) < 0
Integration Rule (To Infinity): M{int_x^inf f(t) dt}(s) = (1/s)*F(s + 1) (Re(s) > 0)
Integration Rule with Weight: M{(1/x) int_0^x f(t) dt}(s) = F(s)/(1 - s) (Hardy operator symbol), M{int_x^inf f(t) dt/t}(s) = F(s)/s
Multiplicative (Mellin) Convolution: (f * g)(x) = int_0^inf f(t)*g(x/t) dt/t; M{f * g}(s) = F(s)*G(s) (common strip)
Mellin Convolution Properties: commutative, associative, f * delta(x - 1) = f, f * delta(x - a) = f(x/a); the convolution of f(x) and x**p is x**p * M{f}(-p) (power functions are eigenfunctions)
Mellin Correlation: (f o g)(x) = int_0^inf f(t*x)*g(t) dt; M{f o g}(s) = F(s)*G(1 - s)
Mellin Product Theorem (Convolution in s): M{f(x)*g(x)}(s) = (1/(2*pi*i)) int_(c-i*inf)^(c+i*inf) F(w)*G(s - w) dw
Strip Translation: multiplying by x**a shifts the strip by -a; scaling by a leaves the strip; x -> 1/x reflects the strip s -> -s; x -> x**p scales it by p
Continuation Rule: subtracting the leading small-x terms c_k*x**(a_k)*H(1 - x) from f moves the left edge of the strip past s = -a_k (where F has the pole c_k/(s + a_k)); iterating continues F to the left through all poles
Analytic Continuation Across Poles: for f ~ sum c_k*x**(a_k) as x -> 0+, F(s) continues meromorphically to Re(s) > -a_N with simple poles at s = -a_k and residues c_k (poles of higher order for terms x**a (ln x)**m)
Behavior at Infinity: for f ~ sum d_k*x**(-b_k) as x -> +inf, F(s) continues to the right with poles at s = b_k and residues -d_k
Residue-Asymptotics Dictionary (Two Ends): a pole of order m + 1 of F at s_0 with principal part c*(s - s_0)**(-m-1) contributes (-1)**m*c*x**(-s_0)*(ln x)**m/m! to f(x) as x -> 0+ when s_0 lies to the left of the strip, and the negative of that term as x -> +inf when s_0 lies to the right
Mellin Transform of Logarithmic Terms: f(x) = x**a*(ln(1/x))**m*H(1 - x) has F(s) = m!/(s + a)**(m+1) (Re(s) > -Re(a))

Extended Mellin Transform Pairs Table:

| function f(x) or operation (x > 0) | Mellin transform / result and strip of validity |
|---|---|
| **Powers, rational and algebraic functions** | |
| (1 + x**2)**(-a) (Re(a) > 0) | (1/2)*B(s/2, a - s/2) = Gamma(s/2)*Gamma(a - s/2)/(2*Gamma(a)), 0 < Re(s) < 2*Re(a) |
| 1/(1 + x**p) (p > 0) | (pi/p)/sin(pi*s/p), 0 < Re(s) < p |
| 1/(1 + x)**2 | Gamma(s)*Gamma(2 - s) = (1 - s)*pi/sin(pi*s), 0 < Re(s) < 2 |
| 1/(a + x) (a > 0) | pi*a**(s-1)/sin(pi*s), 0 < Re(s) < 1 |
| 1/(a**2 + x**2) (a > 0) | (pi/2)*a**(s-2)/sin(pi*s/2), 0 < Re(s) < 2 |
| x/(1 + x**2) | (pi/2)/sin(pi*(s + 1)/2) = (pi/2)/cos(pi*s/2), -1 < Re(s) < 1 |
| x**b/(1 + x)**a | B(s + b, a - s - b), 0 < Re(s + b) < Re(a) |
| (1 - x**2)**(a-1)*H(1 - x) (Re(a) > 0) | (1/2)*B(s/2, a), Re(s) > 0 |
| x**b*(1 - x)**(a-1)*H(1 - x) | B(s + b, a), Re(s + b) > 0, Re(a) > 0 |
| (x - 1)**(-a)*H(x - 1) (0 < Re(a) < 1) | B(1 - a, a - s), Re(s) < Re(a) |
| (ln(1/x))**(a-1)*H(1 - x) (Re(a) > 0) | Gamma(a)/s**a, Re(s) > 0 |
| H(1 - x) (step on (0, 1)) | 1/s, Re(s) > 0 |
| H(x - 1) (step on (1, inf)) | -1/s, Re(s) < 0 |
| H(x - a) - H(x - b) (0 < a < b, indicator of [a, b]) | (b**s - a**s)/s, all s (entire) |
| x**c for 0 < x < 1 and x**(-d) for x > 1 (c, d > 0, two-sided power) | 1/(s + c) + 1/(d - s), -c < Re(s) < d (pole pair on both sides of the strip) |
| **Logarithms and inverse trigonometric functions** | |
| ln(1 + 1/x) | pi/(s*sin(pi*s)), 0 < Re(s) < 1 |
| ln(1 + x**2) | pi/(s*sin(pi*s/2)), -2 < Re(s) < 0 |
| ln abs(1 - x) | (pi/s)*cot(pi*s), -1 < Re(s) < 0 |
| ln abs((1 + x)/(1 - x)) | (pi/s)*tan(pi*s/2), -1 < Re(s) < 1, s != 0 |
| arctan(x) | -pi/(2*s*cos(pi*s/2)), -1 < Re(s) < 0 |
| arctan(1/x) = pi/2 - arctan(x) | pi/(2*s*cos(pi*s/2)), 0 < Re(s) < 1 |
| arctan(x)/x | -pi/(2*(s - 1)*cos(pi*(s - 1)/2)), 0 < Re(s) < 1 |
| ln(x)*f(x) for f = 1/(1 + x) | F'(s) = d/ds [pi/sin(pi*s)] = -pi**2*cos(pi*s)/sin(pi*s)**2, 0 < Re(s) < 1 |
| ln(x)**2/(1 + x) | F''(s) = pi**3*(1 + cos(pi*s)**2)/sin(pi*s)**3, 0 < Re(s) < 1 |
| (ln x)**n * e**(-x) | Gamma**(n)(s), the n-th derivative of Gamma, Re(s) > 0; n = 1: Gamma(s)*psi(s) |
| **Exponentials, Gaussians and error functions** | |
| e**(-a*x**p) (a > 0, p > 0) | Gamma(s/p)*a**(-s/p)/p, Re(s) > 0 |
| e**(-x**2/2) | 2**(s/2 - 1)*Gamma(s/2), Re(s) > 0 |
| e**(-1/x) (inverse exponential) | Gamma(-s), Re(s) < 0 (from f(1/x) rule) |
| e**(-a*x - b/x) (a, b > 0) | 2*(b/a)**(s/2)*K_s(2*sqrt(a*b)), all s |
| e**(-x - 1/x) | 2*K_s(2), all s |
| 1 - e**(-x) | -Gamma(s), -1 < Re(s) < 0 |
| e**(-x) - 1 + x | Gamma(s), -2 < Re(s) < -1 |
| erfc(x) | Gamma((s + 1)/2)/(sqrt(pi)*s), Re(s) > 0 |
| erf(x) | -Gamma((s + 1)/2)/(sqrt(pi)*s), -1 < Re(s) < 0 |
| e**(x**2)*erfc(x) | Gamma(s/2)/(2*cos(pi*s/2)), 0 < Re(s) < 1 (Mittag-Leffler E_(1/2)(-x)) |
| E_alpha(-x) (Mittag-Leffler function, 0 < alpha < 1) | Gamma(s)*Gamma(1 - s)/Gamma(1 - alpha*s), 0 < Re(s) < 1 |
| E_1(x) = int_x^inf e**(-t)/t dt | Gamma(s)/s, Re(s) > 0 |
| Gamma(a, x) (upper incomplete Gamma) | Gamma(a + s)/s, Re(s) > max(0, -Re(a)) |
| gamma(a, x) (lower incomplete Gamma) | -Gamma(a + s)/s, -Re(a) < Re(s) < 0 |
| e**(-x)*L_n^(alpha)(x) (Laguerre) | Gamma(s)*(alpha + 1 - s)_n/n!, Re(s) > 0 (Pochhammer symbol (c)_n) |
| **Trigonometric and hyperbolic functions (Abel-summed where conditionally convergent)** | |
| sin(x) | Gamma(s)*sin(pi*s/2), -1 < Re(s) < 1 |
| cos(x) | Gamma(s)*cos(pi*s/2), 0 < Re(s) < 1 |
| 1 - cos(x) | -Gamma(s)*cos(pi*s/2), -2 < Re(s) < 0 |
| sin(x)**2 | -2**(-s-1)*Gamma(s)*cos(pi*s/2), -2 < Re(s) < 0 |
| sin(x)/x | Gamma(s - 1)*sin(pi*(s - 1)/2) = -Gamma(s - 1)*cos(pi*s/2), 0 < Re(s) < 2 |
| cos(x**2) | (1/2)*Gamma(s/2)*cos(pi*s/4), 0 < Re(s) < 2 |
| sin(x**2) | (1/2)*Gamma(s/2)*sin(pi*s/4), -2 < Re(s) < 2 |
| e**(-x)*sin(x) | Gamma(s)*sin(pi*s/4)/2**(s/2), Re(s) > -1 |
| e**(-x)*cos(x) | Gamma(s)*cos(pi*s/4)/2**(s/2), Re(s) > 0 |
| 1/(e**x - 1) - 1/x + 1/2 | Gamma(s)*zeta(s), -1 < Re(s) < 0 |
| x/(e**x - 1) | Gamma(s + 1)*zeta(s + 1), Re(s) > 0 |
| e**x/(e**x - 1)**2 = 1/(4*sinh(x/2)**2) | Gamma(s)*zeta(s - 1), Re(s) > 2 |
| 1/sinh(x) | 2*(1 - 2**(-s))*Gamma(s)*zeta(s), Re(s) > 1 |
| 1/cosh(x) | 2*Gamma(s)*beta(s) (Dirichlet beta), Re(s) > 0 |
| 1/cosh(x)**2 | 2**(2 - s)*Gamma(s)*eta(s - 1), Re(s) > 0 |
| 1 - tanh(x) = 2/(e**(2*x) + 1) | 2**(1 - s)*(1 - 2**(1 - s))*Gamma(s)*zeta(s), Re(s) > 0 |
| x/sinh(x) | 2*(1 - 2**(-s-1))*Gamma(s + 1)*zeta(s + 1), Re(s) > 0 |
| 1/(1 + e**x) | (1 - 2**(1 - s))*Gamma(s)*zeta(s) = Gamma(s)*eta(s), Re(s) > 0 |
| 1/(e**x - 1) | Gamma(s)*zeta(s), Re(s) > 1 |
| x**(a-1)/(e**x - 1) | Gamma(s + a - 1)*zeta(s + a - 1), Re(s + a) > 2 |
| 1/(e**x - 1) with e**x replaced by e**(x**2) (e**(x**2) - 1)**(-1) | (1/2)*Gamma(s/2)*zeta(s/2), Re(s) > 2 |
| **Bessel, Struve, Airy and exponential-integral families** | |
| J_nu(a*x) | 2**(s-1)*a**(-s)*Gamma((s + nu)/2)/Gamma(1 + (nu - s)/2), -Re(nu) < Re(s) < 3/2 |
| J_nu(x)**2 | Gamma((1 - s)/2)*Gamma(nu + s/2)/(2*sqrt(pi)*Gamma(1 - s/2)*Gamma(1 + nu - s/2)), -2*Re(nu) < Re(s) < 1 |
| Y_nu(x) | -(2**(s-1)/pi)*Gamma((s + nu)/2)*Gamma((s - nu)/2)*cos((s - nu)*pi/2), abs(Re(nu)) < Re(s) < 3/2 |
| Y_0(x) | -(2**(s-1)/pi)*Gamma(s/2)**2*cos(pi*s/2), 0 < Re(s) < 3/2 |
| K_nu(a*x) | 2**(s-2)*a**(-s)*Gamma((s + nu)/2)*Gamma((s - nu)/2), Re(s) > abs(Re(nu)) |
| K_0(x) | 2**(s-2)*Gamma(s/2)**2, Re(s) > 0 |
| e**(-x)*I_nu(x) | Gamma(1/2 - s)*Gamma(s + nu)/(2**s*sqrt(pi)*Gamma(1 + nu - s)), -Re(nu) < Re(s) < 1/2 |
| x**nu*K_nu(x) (nu > -1/2) | 2**(s + nu - 2)*Gamma(s/2 + nu)*Gamma(s/2), Re(s) > 0 |
| Struve H_0(x) - Y_0(x) = (2/pi) int_0^inf e**(-x*t)/sqrt(1 + t**2) dt | (1/pi)*Gamma(s)*Gamma(s/2)*Gamma((1 - s)/2)/sqrt(pi), 0 < Re(s) < 1 |
| Struve H_0(x) | (2**(s-1)/pi)*Gamma(s/2)**2*sin(pi*s/2)*tan(pi*s/2), 0 < Re(s) < 1 |
| Ai(x) (x > 0) | Gamma(s)/(3**((s+2)/3)*Gamma((s + 2)/3)), Re(s) > 0 |
| Ai(x) check values | s = 1: int_0^inf Ai(x) dx = 1/3; s = 2: int_0^inf x*Ai(x) dx = -Ai'(0) = 3**(-4/3)/Gamma(4/3) = 0.25882 |
| Si(x) = int_0^x sin(t)/t dt | -Gamma(s)*sin(pi*s/2)/s, -1 < Re(s) < 0 |
| Ci(x) = -int_x^inf cos(t)/t dt | -Gamma(s)*cos(pi*s/2)/s, 0 < Re(s) < 1 |
| si(x) = Si(x) - pi/2 = -int_x^inf sin(t)/t dt | -Gamma(s)*sin(pi*s/2)/s, 0 < Re(s) < 1 |
| Ei(-x) = -E_1(x) | -Gamma(s)/s, Re(s) > 0 |
| Li_a(-x) (polylogarithm of negative argument) | pi/((-s)**a*sin(pi*s)), -1 < Re(s) < 0 (a = 0: -x/(1 + x), a = 1: -ln(1 + x)) |
| Li_a(e**(-x)) = sum_(n>=1) e**(-n*x)/n**a | Gamma(s)*zeta(s + a), Re(s) > max(0, 1 - Re(a)) |
| 1F1(a; b; -x) (Kummer) | Gamma(b)*Gamma(s)*Gamma(a - s)/(Gamma(a)*Gamma(b - s)), 0 < Re(s) < Re(a) |
| 2F1(a, b; c; -x) (Gauss) | Gamma(c)*Gamma(s)*Gamma(a - s)*Gamma(b - s)/(Gamma(a)*Gamma(b)*Gamma(c - s)), 0 < Re(s) < min(Re(a), Re(b)) |
| 0F1(; b; -x) = Gamma(b)*x**((1-b)/2)*J_(b-1)(2*sqrt(x)) | Gamma(b)*Gamma(s)/Gamma(b - s), 0 < Re(s) < b/2 + 1/4 |
| U(a, b, x) (Tricomi confluent hypergeometric) | Gamma(s)*Gamma(a - s)*Gamma(1 + s - b)/(Gamma(a)*Gamma(1 + a - b)), max(0, Re(b) - 1) < Re(s) < Re(a) |
| **Meijer G, Fox H and orthogonal-polynomial weights** | |
| G_(0,1)^(1,0)(x \| -; b) = x**b*e**(-x) | Gamma(b + s), Re(s) > -Re(b) |
| G_(1,1)^(1,1)(x \| 1 - a; 0) = Gamma(a)*(1 + x)**(-a) | Gamma(s)*Gamma(a - s), 0 < Re(s) < Re(a) |
| G_(0,2)^(1,0)(x \| a, b) = x**((a+b)/2)*J_(a-b)(2*sqrt(x)) | Gamma(a + s)/Gamma(1 - b - s) (strip convergence conditional) |
| G_(0,2)^(2,0)(x \| a, b) = 2*x**((a+b)/2)*K_(a-b)(2*sqrt(x)) | Gamma(a + s)*Gamma(b + s), Re(s) > -min(Re(a), Re(b)) |
| G_(1,2)^(1,1)(x \| 1 - a; 0, 1 - b) = (Gamma(a)/Gamma(b))*1F1(a; b; -x) | Gamma(s)*Gamma(a - s)/Gamma(b - s) |
| G_(2,2)^(1,2)(x \| 1 - a, 1 - b; 0, 1 - c) = (Gamma(a)*Gamma(b)/Gamma(c))*2F1(a, b; c; -x) | Gamma(s)*Gamma(a - s)*Gamma(b - s)/Gamma(c - s) |
| G_(p,q)^(m,n)(x \| a_p; b_q) general definition | (1/(2*pi*i)) int_L prod_(j<=m) Gamma(b_j + s)*prod_(j<=n) Gamma(1 - a_j - s)/(prod_(j>m) Gamma(1 - b_j - s)*prod_(j>n) Gamma(a_j + s)) x**(-s) ds (Mellin transform = the Gamma quotient) |
| Fox H_(p,q)^(m,n)(x \| (a_j, A_j); (b_j, B_j)) | Mellin transform prod Gamma(b_j + B_j*s)*prod Gamma(1 - a_j - A_j*s)/(prod Gamma(1 - b_j - B_j*s)*prod Gamma(a_j + A_j*s)) (generalizes Meijer G to scaled arguments) |
| Mittag-Leffler E_(alpha, beta)(-x) as Fox H_(1,2)^(1,1) | Mellin transform Gamma(s)*Gamma(1 - s)/Gamma(beta - alpha*s), 0 < Re(s) < 1 |
| x**a*(1 - x)**b*H(1 - x) (Jacobi weight) | B(s + a, b + 1), Re(s + a) > 0, Re(b) > -1 |
| x**a*e**(-x) (Gamma weight) | Gamma(s + a), Re(s) > -Re(a) |
| x**a*(1 + x)**(-a-b) (beta prime weight) | B(s + a, b - s), -Re(a) < Re(s) < Re(b) |
| e**(-x**2)*H_(2*m)(x) (Hermite weight, even order) | (-1)**m*2**(2*m-1)*Gamma(s/2)*((1 - s)/2)_m, Re(s) > 0 (from H_(2m)(x) = (-1)**m*2**(2m)*m!*L_m^(-1/2)(x**2)); m = 1: (s - 1)*Gamma(s/2) |

Additional Elementary and Logarithmic Pairs Table:

| function f(x) or operation (x > 0) | Mellin transform / result and strip of validity |
|---|---|
| **Further elementary, logarithmic and polylogarithm-type pairs (numerically checked)** | |
| x**b*e**(-a*x**2) (a > 0) | (1/2)*a**(-(s + b)/2)*Gamma((s + b)/2), Re(s + b) > 0 |
| (1 + x**p)**(-a) (p > 0, a > 0) | (1/p)*B(s/p, a - s/p), 0 < Re(s) < p*Re(a) |
| x**b/(1 + x**p)**a | (1/p)*B((s + b)/p, a - (s + b)/p), 0 < Re(s + b) < p*Re(a) |
| x/(1 + x**2)**2 | (1/2)*B((s + 1)/2, 2 - (s + 1)/2) = (1/2)*Gamma((s + 1)/2)*Gamma((3 - s)/2), -1 < Re(s) < 3 |
| 1/(x**2 + 2*x*cos(phi) + 1) (abs(phi) < pi) | pi*sin((1 - s)*phi)/(sin(phi)*sin(pi*s)), 0 < Re(s) < 2 |
| ln(1 - e**(-x)) | -Gamma(s)*zeta(s + 1), Re(s) > 0 |
| ln(1 + e**(-x)) | Gamma(s)*eta(s + 1), Re(s) > 0 (eta = Dirichlet eta) |
| coth(x) - 1 = 2/(e**(2*x) - 1) | 2**(1 - s)*Gamma(s)*zeta(s), Re(s) > 1 |
| arctan(x**2) | -pi/(2*s*cos(pi*s/4)), -2 < Re(s) < 0 (power-scaling rule with p = 2) |
| K_(1/2)(x) = sqrt(pi/(2*x))*e**(-x) | sqrt(pi/2)*Gamma(s - 1/2), Re(s) > 1/2 (consistent with the K_nu formula at nu = 1/2) |
| 1/(1 + x)**3 | Gamma(s)*Gamma(3 - s)/2, 0 < Re(s) < 3 |
| x**(-1/2)*e**(-x) (gamma weight a = -1/2) | Gamma(s - 1/2), Re(s) > 1/2 |
| f(x) = 1/(1 + x**2)**(1/2) (x**(-1) tail) | (1/2)*B(s/2, 1/2 - s/2) = Gamma(s/2)*Gamma((1 - s)/2)/(2*sqrt(pi)), 0 < Re(s) < 1 |
| H(1 - x)*(1 - x**2)**(-1/2) | (sqrt(pi)/2)*Gamma(s/2)/Gamma((s + 1)/2), Re(s) > 0 (= int_0^(pi/2) sin(t)**(s-1) dt) |

Statistical Physics and Theta-Type Mellin Values Table:

| function f(x) or operation (x > 0) | Mellin transform / result and strip of validity |
|---|---|
| **Statistical-physics integrals and theta-type series as Mellin values** | |
| int_0^inf x**3/(e**x - 1) dx (Stefan-Boltzmann) | Gamma(4)*zeta(4) = pi**4/15 |
| int_0^inf x**2/(e**x - 1) dx (photon number) | Gamma(3)*zeta(3) = 2*zeta(3) |
| int_0^inf x/(e**x - 1) dx | Gamma(2)*zeta(2) = pi**2/6 |
| int_0^inf x**(1/2)/(e**x - 1) dx (Bose-Einstein condensation integral) | Gamma(3/2)*zeta(3/2) = (sqrt(pi)/2)*zeta(3/2) |
| int_0^inf x**(1/2)/(e**x + 1) dx (Fermi gas integral) | Gamma(3/2)*eta(3/2) = (sqrt(pi)/2)*(1 - 2**(-1/2))*zeta(3/2) |
| int_0^inf x/(e**x + 1) dx | Gamma(2)*eta(2) = pi**2/12 |
| int_0^inf x**2/(e**x + 1) dx | Gamma(3)*eta(3) = (3/2)*zeta(3) |
| int_0^inf x**3/(e**x + 1) dx | Gamma(4)*eta(4) = 7*pi**4/120 |
| int_0^inf x**(s-1)*e**x/(e**x - 1)**2 dx (specific-heat integral) | Gamma(s)*zeta(s - 1); s = 3: 2*zeta(2) = pi**2/3; s = 4: 6*zeta(3) |
| e**x/(e**x + 1)**2 = 1/(4*cosh(x/2)**2) | Gamma(s)*eta(s - 1), Re(s) > 0 |
| sum_(n in Z) e**(-pi*n**2*x) - 1 = 2*psi(x) | 2*pi**(-s)*Gamma(s)*zeta(2*s), Re(s) > 1/2 (theta function, Riemann's second proof of the functional equation) |
| Lambert series sum_(n>=1) 1/(e**(n*x) - 1) | Gamma(s)*zeta(s)**2, Re(s) > 1 (divisor-function generating series) |
| Lambert series sum_(n>=1) n/(e**(n*x) - 1) | Gamma(s)*zeta(s)*zeta(s - 1), Re(s) > 2 (sigma_1 generating series) |
| Lambert series sum_(n>=1) mu(n)/(e**(n*x) - 1) | = e**(-x) by Mobius inversion; Mellin transform Gamma(s)*zeta(s)/zeta(s) = Gamma(s) |
| Mellin transform of x-dependent geometric sums sum_(k>=0) f(q**k*x) (0 < q < 1) | F(s)/(1 - q**s), poles at s = 2*pi*i*m/ln(1/q) (log-periodic oscillations of q-series) |

Worked Operational Applications Table:

| function f(x) or operation (x > 0) | Mellin transform / result and strip of validity |
|---|---|
| **Worked applications of the operational rules (each checked numerically)** | |
| Scaling: M{e**(-a*x)}(s) with a = 2.3 | a**(-s)*Gamma(s) = 2.3**(-s)*Gamma(s) |
| Power multiplication: M{x**a*e**(-x)}(s) | Gamma(s + a), strip Re(s) > -Re(a) |
| Euler operator: M{x*d/dx e**(-x)}(s) | -s*Gamma(s) = -Gamma(s + 1) (matches M{-x*e**(-x)}) |
| Hardy operator on e**(-x): (1/x) int_0^x e**(-t) dt = (1 - e**(-x))/x | Gamma(s)/(1 - s) = -Gamma(s - 1), 0 < Re(s) < 1 |
| Logarithm multiplication: M{ln(x)*e**(-x)}(s) | Gamma'(s) = Gamma(s)*psi(s) |
| Mellin convolution: (e**(-x) * e**(-x))(x) = int_0^inf e**(-t - x/t) dt/t | 2*K_0(2*sqrt(x)), M = Gamma(s)**2 |
| Mellin convolution: (1/(1 + x) * 1/(1 + x))(x) = int_0^inf dt/((1 + t)*(t + x)) | ln(x)/(x - 1) with M = (pi/sin(pi*s))**2, 0 < Re(s) < 1 |
| Product theorem (convolution in s): M{e**(-x)*e**(-x)}(s) | (1/(2*pi*i)) int Gamma(w)*Gamma(s - w) dw = 2**(-s)*Gamma(s) (also Barnes beta integral) |
| Parseval-Mellin: int_0^inf e**(-x)*e**(-x) dx = 1/2 | (1/(2*pi*i)) int_(Re(s)=1/2) Gamma(s)*Gamma(1 - s) ds = (1/2)*int_(-inf)^inf dt/cosh(pi*t) = 1/2 |
| Parseval-Mellin with a Gaussian: int_0^inf e**(-x**2)*e**(-x**2) dx = sqrt(pi/8) | (1/(2*pi*i)) int_(Re(s)=1/2) F(s)*F(1 - s) ds with F(s) = Gamma(s/2)/2 |
| Plancherel on the line Re(s) = 1/2: f = e**(-x) | int_0^inf e**(-2*x) x**0 dx = 1/2 = (1/(2*pi)) int_(-inf)^inf abs(Gamma(1/2 + i*t))**2 dt = (1/(2*pi)) int_(-inf)^inf pi/cosh(pi*t) dt |
| Inverse transform residues: f(x) = (1/(2*pi*i)) int Gamma(s)*x**(-s) ds closed to the left | sum_(n>=0) (-1)**n*x**n/n! = e**(-x) (Cahen-Mellin) |
| Inverse transform of pi/sin(pi*s) (0 < c < 1) | (1/(2*pi*i)) int pi/sin(pi*s)*x**(-s) ds = 1/(1 + x); closing left gives sum (-x)**n, closing right gives sum (-1)**n*x**(-n-1) (the two series of 1/(1 + x)) |
| Inverse transform of Gamma(s)*Gamma(a - s)/Gamma(a) | (1 + x)**(-a) for any a > 0 and 0 < c < a |
| Inverse transform of Gamma(s)**2 | 2*K_0(2*sqrt(x)) (x > 0) |

==================== NUMERICS, SIGNAL AND IMAGE PROCESSING, MACHINE LEARNING AND ANALYTIC NUMBER THEORY ====================

Discrete Mellin Transform via the Logarithmic Grid: with x = e**u, F(c + i*w) = int_(-inf)^inf f(e**u)*e**(c*u)*e**(i*w*u) du; sample f at x_k = x_0*e**(k*h), apply the trapezoid rule and the FFT in k, giving F on the vertical line Re(s) = c at frequencies w_m = 2*pi*m/(N*h) (cost O(N log N))
Fast Mellin Transform Accuracy: trapezoid error decays geometrically for f(e**u)*e**(c*u) analytic in a strip around the real u-axis (exponential decay at both ends); aliasing requires the log-spectrum to be band-limited, and truncation requires decay at x_0 and x_0*e**(N*h)
Fast Mellin Inversion: f(x_k) = (x_k**(-c)/(2*pi)) int F(c + i*w)*e**(-i*w*u_k) dw by an inverse FFT of F(c + i*w_m) on a uniform w-grid; the contour Re(s) = c must lie in the fundamental strip
Mellin Convolution by FFT: (f * g)(e**u) = int f(e**v)*g(e**(u - v)) dv is an ordinary convolution of the log-grid samples (the measure dt/t becomes dv), so it is computed by FFT in O(N log N)
Scale-Invariance of the Mellin Magnitude: M{f(a*x)}(c + i*w) = a**(-c)*e**(-i*w*ln a)*F(c + i*w); the magnitude on Re(s) = 0 (when it converges) is exactly scale invariant, and on Re(s) = 1/2 for the energy-normalized scaling f -> sqrt(a)*f(a*x) only the phase changes
Fourier-Mellin Invariants (Casasent-Psaltis): for an image g(x, y), the modulus of the 2D Fourier transform is translation invariant; resampling it in log-polar coordinates turns rotation by alpha and scaling by a into a translation (alpha, ln a); a second Fourier transform magnitude yields a translation, rotation and scale invariant descriptor
Mellin-Fourier Shift Detection: scale a and rotation alpha between two images are the peak of the phase correlation of their log-polar resampled spectrum magnitudes (Reddy-Chatterji registration)
Fourier-Mellin Transform on the Plane: F_M(s, m) = int_0^inf int_0^(2*pi) f(r, theta)*r**(s - 1)*e**(-i*m*theta) dtheta dr with s = c + i*w; invariants A_m(w) = abs(F_M(c + i*w, m)) up to a**(-c); unitary at c = 1 for L**2(R**2)
Scale-Covariant Neural Layers: layers acting by Mellin convolution commute with dilations x -> a*x; log-polar resampling turns rotations and scalings of images into translations, so ordinary convolutions on the log-polar grid become scale- and rotation-equivariant
Mellin Features for Power-Law Learning Curves: neural scaling laws L(N) ~ c*N**(-alpha) + L_inf correspond to a pole of the Mellin transform of the loss curve at s = alpha; log-periodic corrections correspond to poles on a vertical line (discrete scale invariance)
Mellin Transform of the Logistic Function: M{1/(1 + e**x)}(s) = Gamma(s)*eta(s), Re(s) > 0 (eta = Dirichlet eta function); the sigmoid 1/(1 + e**(-x)) on x < 0 reduces to this by x -> -x
Mellin Transform of Heavy-Tailed Distributions: tail exponent alpha (P(X > x) ~ c*x**(-alpha)) is the right-most pole of E[X**(s-1)] at s = alpha + 1 (Tauberian: simple pole <=> regular variation)
Tauberian Theorem (Wiener-Ikehara, Mellin Form): F(s) = int_1^inf f(x)*x**(-s - 1) dx with f nondecreasing and F(s) - c/(s - 1) continuous on Re(s) >= 1 => f(x) ~ c*x; used with zeta for the prime number theorem
Perron's Formula: sum_(n<=x) a_n = (1/(2*pi*i)) int_(c-i*inf)^(c+i*inf) A(s)*x**s/s ds (c > sigma_a, x not an integer; half the last term at integers); truncated form has error O(x**c/T * sum abs(a_n)/n**c)
Perron Formula for the Mobius Function: M(x) = sum_(n<=x) mu(n) = (1/(2*pi*i)) int x**s/(s*zeta(s)) ds; the Riemann hypothesis is equivalent to M(x) = O(x**(1/2 + eps)) via the poles of 1/zeta at the zeros
Perron Formula for the Euler Phi Function: sum_(n<=x) phi(n) = (1/(2*pi*i)) int zeta(s - 1)/zeta(s)*x**s/s ds = 3*x**2/pi**2 + O(x*ln x) (residues at s = 2 and s = 0)
Perron Formula for the Divisor Function: sum_(n<=x) d(n) = (1/(2*pi*i)) int zeta(s)**2*x**s/s ds: double pole at s = 1 gives x*ln(x) + (2*gamma_E - 1)*x, remaining error O(x**(1/3)) (Voronoi)
Perron Formula for Primes: psi(x) = sum_(n<=x) Lambda(n) = (1/(2*pi*i)) int -(zeta'(s)/zeta(s))*x**s/s ds = x - sum_rho x**rho/rho - ln(2*pi) - (1/2)*ln(1 - x**(-2)) (x not a prime power)
Riemann's Functional Equation by Mellin Transform: with psi(x) = sum_(n>=1) e**(-pi*n**2*x), the Jacobi relation 2*psi(x) + 1 = x**(-1/2)*(2*psi(1/x) + 1) gives pi**(-s/2)*Gamma(s/2)*zeta(s) = 1/(s*(s - 1)) + int_1^inf psi(x)*(x**(s/2 - 1) + x**((1 - s)/2 - 1)) dx, symmetric under s -> 1 - s
Mellin Transform of the Theta Function: int_0^inf (theta_3(0, e**(-pi*x)) - 1)/2 * x**(s/2 - 1) dx = pi**(-s/2)*Gamma(s/2)*zeta(s), Re(s) > 1 (the Mellin transform of psi evaluated at s/2)
Hecke's Converse Theorem: a Dirichlet series with functional equation and suitable growth is the Mellin transform of a modular form: L(f, s) = (2*pi)**s*M{f(i*y) - a_0}(s)/Gamma(s); the Mellin transform of f(i*y) over y in (0, inf) encodes the L-function
Mellin Transform of Cusp Forms: Lambda(f, s) = (2*pi)**(-s)*Gamma(s)*L(f, s) = int_0^inf f(i*y)*y**(s - 1) dy, entire with Lambda(f, k - s) = (-1)**(k/2)*Lambda(f, s) for level one weight k
Riemann-Mellin Formula for Xi: xi(s) = (1/2)*s*(s - 1)*pi**(-s/2)*Gamma(s/2)*zeta(s) = 1/2 + (s*(s - 1)/2) int_1^inf psi(x)*(x**(s/2 - 1) + x**((1 - s)/2 - 1)) dx (entire and symmetric, xi(s) = xi(1 - s))
Mellin Transform and Euler Product: sum_n a_n*n**(-s) with a_n multiplicative has Euler product prod_p (1 + a_p*p**(-s) + a_(p**2)*p**(-2*s) + ...), and the Mellin transform of the harmonic sum factorizes accordingly
Dirichlet Convolution and Mellin Product: (a * b)(n) = sum_(d | n) a(d)*b(n/d) has Dirichlet series A(s)*B(s), the discrete analogue of the Mellin convolution theorem
Partition Generating Function by Mellin Analysis: ln P(e**(-x)) = sum_(n,k>=1) e**(-n*k*x)/k has Mellin transform Gamma(s)*zeta(s)*zeta(s + 1) (Re(s) > 1); poles at s = 1, 0, -1 give ln P(e**(-x)) = pi**2/(6*x) + (1/2)*ln(x/(2*pi)) - x/24 + O(e**(-4*pi**2/x)) as x -> 0+
Mellin Transform of the Bernoulli-Type Kernel: int_0^inf x**(s-1)*(1/(e**(2*pi*x) - 1) - 1/(2*pi*x) + 1/2) dx = (2*pi)**(-s)*Gamma(s)*zeta(s), -1 < Re(s) < 0
Mellin Transform of Orthogonal Polynomials on (0, inf): Laguerre L_n^(alpha) with weight x**alpha*e**(-x): M{x**alpha*e**(-x)*L_n^(alpha)(x)}(s) = Gamma(s + alpha)*(1 - s)_n/n!
Mellin Transform of Shifted Legendre Polynomials: int_0^1 x**(s-1)*P_n(1 - 2*x) dx = (1 - s)_n/(s)_(n+1) (Re(s) > 0; Pochhammer symbols; n = 1: (1 - s)/(s*(s + 1)))

Dirichlet Series, Probability, Transform Relations, Finance, Mellin-Barnes and Harmonic Sum Table:

| function f(x) or operation (x > 0) | Mellin transform / result and strip of validity |
|---|---|
| **Dirichlet series of arithmetic functions (Mellin transforms of harmonic sums sum_n a(n)*f(n*x))** | |
| sum_(n>=1) e**(-n*x) | Gamma(s)*zeta(s), Re(s) > 1 |
| sum_(n>=1) mu(n)*e**(-n*x) | Gamma(s)/zeta(s), Re(s) > 1 |
| sum_(n>=1) phi(n)*e**(-n*x) | Gamma(s)*zeta(s - 1)/zeta(s), Re(s) > 2 |
| sum_(n>=1) sigma_k(n)*e**(-n*x) (k >= 0) | Gamma(s)*zeta(s)*zeta(s - k), Re(s) > k + 1 |
| sum_(n>=1) d(n)*e**(-n*x) (divisor function) | Gamma(s)*zeta(s)**2, Re(s) > 1 |
| sum_(n>=1) Lambda(n)*e**(-n*x) (von Mangoldt) | -Gamma(s)*zeta'(s)/zeta(s), Re(s) > 1 |
| sum_(n>=1) lambda(n)*e**(-n*x) (Liouville) | Gamma(s)*zeta(2*s)/zeta(s), Re(s) > 1 |
| sum_(n>=1) abs(mu(n))*e**(-n*x) (squarefree indicator) | Gamma(s)*zeta(s)/zeta(2*s), Re(s) > 1 |
| sum_(n>=1) 2**omega(n)*e**(-n*x) | Gamma(s)*zeta(s)**2/zeta(2*s), Re(s) > 1 |
| sum_(n>=1) (-1)**(n-1)*e**(-n*x) | Gamma(s)*eta(s) = Gamma(s)*(1 - 2**(1-s))*zeta(s), Re(s) > 0 |
| sum_(n>=1) e**(-n**2*x) | Gamma(s)*zeta(2*s), Re(s) > 1/2 |
| sum_(n>=1) n**a*e**(-n*x) | Gamma(s)*zeta(s - a), Re(s) > a + 1 |
| sum_(n>=1) sigma_k(n)*e**(-n*x)/n**k | Gamma(s)*zeta(s)*zeta(s + k), Re(s) > 1 |
| sum_(n>=1) chi(n)*e**(-n*x) (Dirichlet character chi) | Gamma(s)*L(s, chi), Re(s) > 1 (Re(s) > 0 if chi is nonprincipal); chi_4: sum = e**(-x)/(1 + e**(-2*x)) = 1/(2*cosh(x)) and M = Gamma(s)*beta(s) |
| sum_(n>=0) z**n*e**(-(n + a)*x) (Lerch series) | Gamma(s)*Phi(z, s, a) (Lerch transcendent), Re(s) > 1 (abs(z) <= 1) |
| sum_(n>=0) e**(-(n + a)*x) = e**(-a*x)/(1 - e**(-x)) | Gamma(s)*zeta(s, a) (Hurwitz zeta), Re(s) > 1, a > 0 |
| sum_(n>=1) H(1 - n*x) = floor(1/x) | zeta(s)/s, Re(s) > 1 (Perron: M of a counting function = Dirichlet series divided by s) |
| sum_(n<=1/x) a(n) = sum_n a(n)*H(1 - n*x) | A(s)/s, Re(s) > sigma_a, with A(s) = sum a(n)*n**(-s) |
| fractional part {1/x} | -zeta(s)/s, 0 < Re(s) < 1 |
| fractional part {x} | zeta(-s)/s, -1 < Re(s) < 0 |
| floor(x) for x > 0 | not Mellin-transformable (grows like x) ; floor(1/x) has M = zeta(s)/s |
| sum_(n>=1) f(n*x) with f(x) = 1/(1 + x**2) | M = (pi/2)*zeta(s)/sin(pi*s/2), 1 < Re(s) < 2 |
| **Mellin transforms of probability densities (moment functions E[X**(s-1)])** | |
| Exponential(1): e**(-x) | Gamma(s), Re(s) > 0; moments E[X**n] = n! |
| Gamma(k, theta): x**(k-1)*e**(-x/theta)/(Gamma(k)*theta**k) | theta**(s-1)*Gamma(k + s - 1)/Gamma(k), Re(s) > 1 - k |
| Beta(a, b): x**(a-1)*(1 - x)**(b-1)*H(1 - x)/B(a, b) | B(a + s - 1, b)/B(a, b), Re(s) > 1 - a |
| Beta prime(a, b): x**(a-1)*(1 + x)**(-a-b)/B(a, b) | B(a + s - 1, b - s + 1)/B(a, b), 1 - a < Re(s) < b + 1 |
| Weibull(k, lambda): (k/lambda)*(x/lambda)**(k-1)*e**(-(x/lambda)**k) | lambda**(s-1)*Gamma(1 + (s - 1)/k), Re(s) > 1 - k |
| Pareto(x_m, alpha): alpha*x_m**alpha/x**(alpha+1) for x >= x_m | alpha*x_m**(s-1)/(alpha + 1 - s), Re(s) < alpha + 1 |
| Inverse Gamma(k, theta): theta**k*x**(-k-1)*e**(-theta/x)/Gamma(k) | theta**(s-1)*Gamma(k - s + 1)/Gamma(k), Re(s) < k + 1 |
| Log-normal(mu, sigma**2): e**(-(ln x - mu)**2/(2*sigma**2))/(x*sigma*sqrt(2*pi)) | e**(mu*(s - 1) + sigma**2*(s - 1)**2/2), all s |
| Half-normal: sqrt(2/pi)*e**(-x**2/2) | 2**((s - 1)/2)*Gamma(s/2)/sqrt(pi), Re(s) > 0 |
| Half-Cauchy: 2/(pi*(1 + x**2)) | 1/sin(pi*s/2), 0 < Re(s) < 2 (only moments of order < 1 exist) |
| Chi-square(k): x**(k/2-1)*e**(-x/2)/(2**(k/2)*Gamma(k/2)) | 2**(s-1)*Gamma(k/2 + s - 1)/Gamma(k/2), Re(s) > 1 - k/2 |
| F(d_1, d_2) (ratio of scaled chi-squares) | (d_2/d_1)**(s-1)*Gamma(d_1/2 + s - 1)*Gamma(d_2/2 - s + 1)/(Gamma(d_1/2)*Gamma(d_2/2)), 1 - d_1/2 < Re(s) < d_2/2 + 1 |
| Positive alpha-stable X (E[e**(-lambda*X)] = e**(-lambda**alpha), 0 < alpha < 1) | E[X**(s-1)] = Gamma(1 - (s - 1)/alpha)/Gamma(2 - s), Re(s) < alpha + 1 (Zolotarev) |
| Mittag-Leffler distribution (X = S**(-alpha), S positive alpha-stable) | E[X**(s-1)] = Gamma(s)/Gamma(1 + alpha*(s - 1)), Re(s) > 0 (moments E[X**n] = n!/Gamma(1 + alpha*n)) |
| Product Z = X*Y of independent positive variables | f_Z(z) = int_0^inf f_X(t)*f_Y(z/t) dt/t (Mellin convolution); M_Z(s) = M_X(s)*M_Y(s) |
| Ratio Z = X/Y of independent positive variables | M_Z(s) = M_X(s)*M_Y(2 - s); f_Z(z) = int_0^inf f_X(z*t)*f_Y(t)*t dt |
| Power Z = X**p (p != 0) | M_Z(s) = M_X(p*(s - 1) + 1) (E[Z**(s-1)] = E[X**(p*(s-1))]) |
| Product of n independent U(0, 1) variables | density (ln(1/z))**(n-1)/(n - 1)! on (0, 1), Mellin transform 1/s**n, Re(s) > 0 |
| Ratio of two independent Exp(1) variables | density 1/(1 + z)**2 (beta prime(1, 1)), M = Gamma(s)*Gamma(2 - s) = M_X(s)*M_X(2 - s) |
| Gamma(a + b) * Beta(a, b) = Gamma(a) (independent factors) | Gamma(a + b + s - 1)/Gamma(a + b) * B(a + s - 1, b)/B(a, b) = Gamma(a + s - 1)/Gamma(a) |
| Product of independent Gamma(a)*Gamma(b) | M(s) = Gamma(a + s - 1)*Gamma(b + s - 1)/(Gamma(a)*Gamma(b)); density 2*z**((a+b)/2 - 1)*K_(a-b)(2*sqrt(z))/(Gamma(a)*Gamma(b)) (Bessel K) |
| Product of independent log-normals | log-normal with added mu and sigma**2 (M multiplies, exponents add) |
| Benford law (first digit and scale invariance) | a scale-invariant density on [1, 10) is proportional to 1/x: P(d) = log10(1 + 1/d); Mellin transform of the mantissa density has poles at s = 2*pi*i*k/ln(10) |
| Zipf/power-law pmf p_n = n**(-a)/zeta(a) | Dirichlet series: sum_n p_n*n**(-w) = zeta(a + w)/zeta(a); moments E[N**(s-1)] = zeta(a - s + 1)/zeta(a), finite iff Re(s) < a |
| Moment determinacy of the log-normal | M(s) = e**(mu*(s-1) + sigma**2*(s-1)**2/2) is entire but the law is not determined by its moments (Heyde 1963): Mellin transform on a vertical line vs moments on the integer lattice |
| **Mellin transforms in the sciences (PDE, finance, number theory)** | |
| Black-Scholes PDE V_t + (sigma**2/2)*S**2*V_SS + r*S*V_S - r*V = 0 under Mellin transform in S | V~_tau = [(sigma**2/2)*s*(s + 1) - r*(s + 1)]*V~ (tau = T - t), an ODE in tau for each s (M{S**2*V_SS} = s*(s + 1)*V~, M{S*V_S} = -s*V~) |
| Mellin transform of the put payoff (K - S)**+ | K**(s+1)/(s*(s + 1)), Re(s) > 0 |
| Mellin transform of the call payoff (S - K)**+ | K**(s+1)/(s*(s + 1)), Re(s) < -1 |
| Black-Scholes European put by Mellin inversion | P(S) = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) S**(-s)*K**(s+1)/(s*(s + 1))*e**(T*((sigma**2/2)*s*(s + 1) - r*(s + 1))) ds, c > 0 (Gaussian decay in Im s; equals K*e**(-r*T)*Phi(-d_2) - S*Phi(-d_1)) |
| Black-Scholes European call by Mellin inversion | C(S) = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) S**(-s)*K**(s+1)/(s*(s + 1))*e**(T*(...)) ds, c < -1 (same integrand with the contour left of -1; put-call parity relates the two) |
| Geometric Asian option (continuous averaging) | closed form: log-normal average with variance sigma**2*T/3 and drift (r - sigma**2/2)/2 - sigma**2/12 (Black-Scholes on the geometric mean) |
| Arithmetic Asian option via Mellin-Barnes | price expressed through the Mellin transform of the density of A = (1/T) int_0^T S_t dt (Geman-Yor Laplace transform, Mellin-Barnes series in the moments E[A**n]) |
| Dufresne identity | int_0^inf e**(2*B_t - 2*mu*t) dt has the law of 1/(2*gamma_mu) with gamma_mu ~ Gamma(mu, 1), mu > 0 (Mellin transform of an inverse-gamma law) |
| Mellin transform of the log-normal sum (Milevsky-Posner) | reciprocal-gamma approximation: sum of correlated log-normals ~ 1/Gamma matched by the first two Mellin moments |
| Mellin transform and moments of option payoffs | E[(S_T)**(s)] = M of the density at s + 1 for geometric Brownian motion: exp(s*(ln S_0 + (r - sigma**2/2)*T) + s**2*sigma**2*T/2) |
| Cauchy-Euler equation x**2*u'' + a*x*u' + b*u = 0 | Mellin transform: (s*(s + 1) - a*s + b)*U(s) = 0 up to boundary terms; power solutions x**(-s_k) with s_k roots of s**2 + (1 - a)*s + b = 0 |
| Inhomogeneous Euler equation x**2*u'' + a*x*u' + b*u = f(x) | U(s) = F(s)/(s*(s + 1) - a*s + b) = F(s)/(s**2 + (1 - a)*s + b); u(x) = (1/(2*pi*i)) int x**(-s)*U(s) ds, a Mellin convolution of f with a power kernel |
| Laplace equation in a wedge 0 < theta < alpha: u_rr + u_r/r + u_thetatheta/r**2 = 0 | M_r: s**2*U + U_thetatheta = 0, U = A(s)*cos(s*theta) + B(s)*sin(s*theta); boundary data at theta = 0, alpha give the Mellin symbol |
| Stress singularity at a crack or corner (Williams eigenproblem) | Mellin in r gives s from sin(2*s*alpha) = +- s*sin(2*alpha); stress ~ r**(s - 1), re-entrant corners give Re(s) < 1 (singular) |
| Stieltjes transform S f(y) = int_0^inf f(x)/(x + y) dx | M[S f](s) = (pi/sin(pi*s))*M[f](1 - s), 0 < Re(s) < 1 (Mellin multiplier pi/sin(pi*s)) |
| Laplace transform L f(p) = int_0^inf e**(-p*x)*f(x) dx | M[L f](s) = Gamma(s)*M[f](1 - s) |
| Fourier cosine transform F_c f(y) = int_0^inf f(x)*cos(x*y) dx | M[F_c f](s) = Gamma(s)*cos(pi*s/2)*M[f](1 - s), 0 < Re(s) < 1 |
| Fourier sine transform F_s f(y) = int_0^inf f(x)*sin(x*y) dx | M[F_s f](s) = Gamma(s)*sin(pi*s/2)*M[f](1 - s), -1 < Re(s) < 1 |
| Hankel transform H_nu f(k) = int_0^inf f(r)*J_nu(k*r)*r dr | M[H_nu f](s) = 2**(s-1)*Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) * M[f](2 - s) |
| Hilbert-type / Hardy-Hilbert operator (T f)(y) = int_0^inf f(x)/(x + y) dx | Mellin multiplier pi/sin(pi*s) at the line Re(s) = 1/2, norm pi on L**2(0, inf) (Hilbert inequality) |
| Hardy operator (H f)(x) = (1/x) int_0^x f(t) dt | Mellin multiplier 1/(1 - s), Re(s) < 1; norm p/(p - 1) on L**p (Hardy inequality) |
| Dual Hardy operator (H* f)(x) = int_x^inf f(t)/t dt | Mellin multiplier 1/s, Re(s) > 0 |
| Cesaro-type operator (C f)(x) = int_0^1 f(x*t) dt | Mellin multiplier 1/(1 - s) |
| Riemann-Liouville fractional integral I**a f(x) = (1/Gamma(a)) int_0^x (x - t)**(a-1)*f(t) dt | M[I**a f](s) = Gamma(1 - a - s)/Gamma(1 - s) * M[f](s + a), Re(s) < 1 - Re(a) |
| Erdelyi-Kober operator I_(eta, alpha) f(x) = (x**(-eta-alpha)/Gamma(alpha)) int_0^x t**eta*(x - t)**(alpha-1)*f(t) dt | M[I f](s) = Gamma(eta + 1 - s)/Gamma(eta + alpha + 1 - s) * M[f](s) |
| Weyl fractional integral W**a f(x) = (1/Gamma(a)) int_x^inf (t - x)**(a-1)*f(t) dt | M[W**a f](s) = Gamma(s)/Gamma(s + a) * M[f](s + a), Re(s) > 0 |
| Mellin-Barnes in Feynman integrals (Symanzik) | 1/(A + B)**lambda = (1/(2*pi*i)) int Gamma(-z)*Gamma(lambda + z)/Gamma(lambda)*B**z*A**(-lambda-z) dz; splits a propagator sum into powers (one-loop and two-loop integrals) |
| **Mellin-Barnes integrals, Barnes lemmas and Ramanujan's master theorem** | |
| Cahen-Mellin integral | e**(-x) = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) Gamma(s)*x**(-s) ds (c > 0); residues at s = -n are (-1)**n*x**n/n! |
| Mellin-Barnes for (1 + x)**(-a) | (1 + x)**(-a) = (1/(2*pi*i*Gamma(a))) int Gamma(s)*Gamma(a - s)*x**(-s) ds, 0 < c < Re(a) |
| Barnes first lemma | (1/(2*pi*i)) int_(-i*inf..i*inf) Gamma(a + s)*Gamma(b + s)*Gamma(c - s)*Gamma(d - s) ds = Gamma(a + c)*Gamma(a + d)*Gamma(b + c)*Gamma(b + d)/Gamma(a + b + c + d) (contour separates the poles of Gamma(a + s), Gamma(b + s) from those of Gamma(c - s), Gamma(d - s)) |
| Barnes second lemma | (1/(2*pi*i)) int Gamma(a + s)*Gamma(b + s)*Gamma(c + s)*Gamma(d - s)*Gamma(e - s)/Gamma(a + b + c + d + e + s) ds = Gamma(a + d)*Gamma(a + e)*Gamma(b + d)*Gamma(b + e)*Gamma(c + d)*Gamma(c + e)/(Gamma(a + b + d + e)*Gamma(a + c + d + e)*Gamma(b + c + d + e)) |
| Ramanujan's master theorem | f(x) = sum_(k>=0) phi(k)*(-x)**k/k! => int_0^inf x**(s-1)*f(x) dx = Gamma(s)*phi(-s) (under growth conditions on phi in Re(k) >= -delta, Carlson-type) |
| Ramanujan master theorem example (1 + x)**(-a) | phi(k) = (a)_k = Gamma(a + k)/Gamma(a): M = Gamma(s)*Gamma(a - s)/Gamma(a) |
| Ramanujan master theorem example e**(-x) | phi(k) = 1: M = Gamma(s) |
| Ramanujan master theorem example 1/(1 + x) | phi(k) = k!: M = Gamma(s)*Gamma(1 - s) = pi/sin(pi*s) |
| Ramanujan master theorem example x**(nu/2)*J_nu(2*sqrt(x)) | phi(k) = 1/Gamma(k + nu + 1): M = Gamma(s)/Gamma(nu + 1 - s) |
| Ramanujan master theorem example 1F1(a; b; -x) | phi(k) = (a)_k/(b)_k: M = Gamma(s)*Gamma(a - s)*Gamma(b)/(Gamma(a)*Gamma(b - s)) |
| Ramanujan master theorem for the Mittag-Leffler function E_alpha(-x) | phi(k) = k!/Gamma(alpha*k + 1): M = Gamma(s)*Gamma(1 - s)/Gamma(1 - alpha*s) |
| Mellin-Barnes integral for 2F1(a, b; c; -x) | 2F1(a, b; c; -x) = (Gamma(c)/(Gamma(a)*Gamma(b))) (1/(2*pi*i)) int Gamma(s)*Gamma(a - s)*Gamma(b - s)/Gamma(c - s) x**(-s) ds (closing right: series in 1/x with poles at s = a + n, b + n) |
| Meijer G-function (definition) | G_(p,q)^(m,n)(x \| a_p; b_q) = (1/(2*pi*i)) int_L prod_(j=1..m) Gamma(b_j + s)*prod_(j=1..n) Gamma(1 - a_j - s)/(prod_(j=m+1..q) Gamma(1 - b_j - s)*prod_(j=n+1..p) Gamma(a_j + s)) x**(-s) ds |
| Meijer G convergence regions | for p + q < 2*(m + n): L is a vertical line and the integral converges absolutely for abs(arg x) < (m + n - (p + q)/2)*pi; for p + q = 2*(m + n) conditional convergence on abs(arg x) = 0 under parameter conditions |
| Meijer G multiplicative convolution | int_0^inf G_(p,q)^(m,n)(a*t)*G_(p',q')^(m',n')(b*x/t) dt/t = G-function of order (p + p', q + q') with (m + m', n + n') (Mellin transforms multiply) |
| Multiplication theorem for Mellin-Barnes: Slater theorem (series at 0) | closing the contour to the left gives G_(p,q)^(m,n)(x) = sum over poles of the Gamma(b_j + s) of residues x**(b_j + k) (generalized hypergeometric series pFq(-x), when poles are simple) |
| Asymptotic expansion at infinity from poles to the right | poles of F(s) at s = s_j to the right of the strip give f(x) ~ -sum_j Res(x**(-s)*F(s), s_j) as x -> +inf (sign from clockwise closure) |
| **Harmonic sums, singularity analysis and convexity (Flajolet-Gourdon-Dumas, Lindelof)** | |
| Harmonic sum theorem | F(x) = sum_k lambda_k*f(mu_k*x) => M{F}(s) = (sum_k lambda_k*mu_k**(-s))*M{f}(s) (Dirichlet series in the frequencies mu_k, valid where both factors converge) |
| Direct mapping theorem | if f(x) ~ sum_k c_k*x**(a_k) (ln x)**(m_k) as x -> 0+ then M{f}(s) has poles at s = -a_k (order m_k + 1) with the corresponding singular expansions; a pole contributes to F in the continuation to the left of the fundamental strip |
| Converse mapping theorem | F(s) meromorphic in Re(s) <= c with F(s) = O(abs(s)**(-r)), r > 1, along vertical lines (finitely many poles) => f(x) = -sum_poles Res(F(s)*x**(-s)) + O(x**(-c)) as x -> 0+ (Flajolet-Gourdon-Dumas) |
| Mellin asymptotics for sum_(n>=1) e**(-n*x) (x -> 0+) | M = Gamma(s)*zeta(s): poles at s = 1 (residue 1) and s = -n (residue (-1)**n*zeta(-n)/n!) => sum ~ 1/x - 1/2 + x/12 - x**3/720 + ... (asymptotic, not convergent) |
| Mellin asymptotics for theta sum_(n>=1) e**(-n**2*x) (x -> 0+) | M = Gamma(s)*zeta(2*s): poles at s = 1/2 (residue sqrt(pi)/2) and s = 0 (residue -1/2) => (1/2)*sqrt(pi/x) - 1/2 + O(x**A) for every A (zeta(-2k) = 0) |
| Digital-sum harmonic series sum_(k>=0) e**(-2**k*x) (x -> 0+) | M = Gamma(s)/(1 - 2**(-s)): double pole at s = 0 and simple poles at s = 2*pi*i*k/ln 2 => log2(1/x) + 1/2 - gamma_E/ln(2) + P(log2 x) with P periodic of mean 0, \|P\| ~ 1e-6 (Fourier coefficients Gamma(2*pi*i*k/ln 2)/ln 2) |
| Binary divide-and-conquer recurrence T(n) = 2*T(n/2) + n | harmonic sum sum_k 2**k*f(n/2**k): F(s)/(1 - 2**(1 - s)) => oscillating n*log2(n) + n*P(log2 n) (log-periodic fluctuation) when poles on Re(s) = 1 |
| Lindelof representation of alternating sums | sum_(n>=1) (-1)**n*F(n) = -(1/(2*i)) int_(c-i*inf..c+i*inf) F(s)/sin(pi*s) ds (c in (0, 1) for F decaying; Lindelof 1905 contour integral, equivalent to the pi/sin(pi*s) kernel of the residues catalog) |
| Lindelof sum representation for sum_n F(n)*x**n | Mellin-Barnes form: sum_(n>=0) F(n)*(-x)**n = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) (pi/sin(pi*s))*F(-s)*x**(-s) ds, 0 < c < 1 (poles of the kernel at s = -n) |
| Convexity bound via Phragmen-Lindelof for Mellin transforms | if F is analytic in a strip a <= Re(s) <= b of finite order and abs(F(a + i*t)) = O(abs(t)**alpha), abs(F(b + i*t)) = O(abs(t)**beta) then abs(F(sigma + i*t)) = O(abs(t)**(alpha*(b - sigma)/(b - a) + beta*(sigma - a)/(b - a))) (log-convexity of the Lindelof function mu(sigma)) |
| Lindelof function of zeta | mu(sigma) = limsup ln abs(zeta(sigma + i*t))/ln t: mu(sigma) = 0 for sigma >= 1, mu(sigma) = 1/2 - sigma for sigma <= 0, convex, so mu(sigma) <= (1 - sigma)/2 on [0, 1] (convexity bound); Lindelof hypothesis mu(1/2) = 0 |
| Mellin transform and decay in vertical strips | f analytic in the sector abs(arg x) < theta with abs(f) = O(abs(x)**(-c)) uniformly => abs(F(c + i*t)) = O(e**(-theta*abs(t))) (exponential decay along vertical lines; Mellin analogue of Paley-Wiener) |
| Inverse statement (Paley-Wiener-Mellin) | F analytic in a strip with abs(F(c + i*t)) = O(e**(-theta*abs(t))) uniformly in compact sub-strips <=> f extends analytically to the sector abs(arg x) < theta |

==================== ZETA REGULARIZATION, EULER-MACLAURIN, SADDLE-POINT INVERSION AND FURTHER THEOREMS ====================

Zeta-Regularized Euler-Maclaurin Expansion: for f smooth with rapid decay at infinity, sum_(n>=1) f(n*x) ~ (1/x) int_0^inf f(t) dt + sum_(k>=0) zeta(-k)*f^(k)(0)*x**k/k! as x -> 0+ (poles of zeta(s)*F(s)*x**(-s) at s = 1 and s = -k)
Euler-Maclaurin Equivalence: with F(s) = M{f}(s) the series above is the residue expansion at s = 1 (main term F(1)/x) and at s = -k (terms zeta(-k)*(-1)**k*F-residue); zeta(-k) = -B_(k+1)/(k + 1) reproduces the Bernoulli numbers
Heat Kernel Zeta Function: zeta_A(s) = sum_n lambda_n**(-s) = (1/Gamma(s)) int_0^inf t**(s-1)*Tr(e**(-t*A)) dt; a heat-trace expansion Tr e**(-t*A) ~ sum_k a_k*t**((k - d)/2) gives poles of zeta_A at s = (d - k)/2 with residue a_k/Gamma((d - k)/2)
Zeta-Regularized Determinant: det A = e**(-zeta_A'(0)) and zeta_A(0) = a_d - dim ker A; the regularized sum sum_(n>=1) n = zeta(-1) = -1/12 enters the zero-point energy (1/2)*sum n of a string
Casimir Sum by Mellin Regularization: sum_(n>=1) n*e**(-n*eps) = 1/eps**2 - 1/12 + O(eps**2), so the finite part equals zeta(-1) = -1/12 (poles of Gamma(s)*zeta(s - 1) at s = 2 and s = -1)
Gamma Function as a Mellin Transform: Gamma(s) = M{e**(-x)}(s); the functional equation Gamma(s + 1) = s*Gamma(s) is the Euler-operator rule M{x*d/dx e**(-x)}(s) = -s*Gamma(s) = M{-x*e**(-x)}(s), and the reflection formula Gamma(s)*Gamma(1 - s) = pi/sin(pi*s) = M{1/(1 + x)}(s)
Beta Function as a Mellin Transform: B(s, b) = M{(1 - x)**(b-1)*H(1 - x)}(s) and B(s + a, b - s) = M{x**a*(1 + x)**(-a-b)}(s); the identity B(a, b) = Gamma(a)*Gamma(b)/Gamma(a + b) follows from the convolution theorem applied to x**a*e**(-x) and x**b*e**(-x)
Mellin-Barnes Inversion by Saddle Point: for large x, (1/(2*pi*i)) int Gamma(s)*x**(-s) ds is dominated by the saddle at s = x (Stirling: Gamma(s)*x**(-s) ~ sqrt(2*pi/s)*(s/(e*x))**s), recovering e**(-x); the same method gives the large-x behavior of Meijer G-functions
Closing Left vs Closing Right: for F(s)*x**(-s) the vertical integral is evaluated by residues to the left (series in powers of x, convergent for small x when the left poles are simple and Gamma-type decay holds) and to the right (series in inverse powers, valid for large x)
Barnes Beta Integral (Limit Case): (1/(2*pi*i)) int_(Re(s)=c) Gamma(a + s)*Gamma(b - s) ds = 2**(-(a + b))*Gamma(a + b) for -a < c < b (the Mellin product theorem for x**a*e**(-x) and x**b*e**(-x) at x = 1)
Mellin Transform of Sums (Not Multiplicative): the Mellin transform diagonalizes products and ratios of independent positive variables, whereas sums require the Laplace or characteristic function; Mellin-Barnes bridges via M{L f}(s) = Gamma(s)*M{f}(1 - s)
Paley-Wiener Theorem for the Mellin Transform: f in L**2((0, inf), dx) vanishes for x > 1 iff F(s) = M{f}(s) belongs to the Hardy space H**2 of the half-plane Re(s) > 1/2 (sup over sigma > 1/2 of int abs(F(sigma + i*t))**2 dt is finite); the substitution x = e**(-u) transports the classical Paley-Wiener theorem
Mellin Transform Uniqueness: if F(s) = 0 on a vertical line inside the fundamental strip then f = 0 almost everywhere (injectivity of the Fourier transform in the logarithmic variable)
Carlson's Theorem: an entire function F of exponential type less than pi along the imaginary direction that vanishes at the nonnegative integers is identically zero; justifies Ramanujan's master theorem (phi is determined by its integer values)
Wiener Tauberian Theorem on the Multiplicative Group: translates are dense iff the Mellin transform has no zeros on the line Re(s) = c; underlies Tauberian theorems for Dirichlet series (Wiener-Ikehara)
Mellin Transform on Spaces of Distributions with Compact Support in (0, inf): for u of compact support, M{u}(s) = <u, x**(s - 1)> is entire of exponential type (Paley-Wiener-Schwartz for the multiplicative group)
Mellin Transform of Radial Functions in R**n: for f(abs(x)) the n-dimensional Mellin transform over R_+**n reduces to Gamma-weighted one-dimensional transforms; M{f(abs(x))}(s) over the polar variable r: int_(R**n) abs(x)**(s - n) f(abs(x)) dx = omega_n*M{f}(s) with omega_n the area of the unit sphere
Mellin Transform in Polar Coordinates (Plane): integrals int_(R**2) abs(x)**(s - 2) f(x) dx = int_0^(2*pi) M_r{f(r, theta)}(s) dtheta (Riesz potentials, Fourier-Mellin transform of angular harmonics)
Multiple Mellin-Barnes Representations: Appell functions F_1, ..., F_4, Horn functions and Lauricella functions have multiple Mellin-Barnes integrals with products of Gamma functions and powers x**(-s)*y**(-t) of the variables
Slater's Theorem: if the poles of Gamma(b_j + s) (j <= m) are simple (b_j - b_k not an integer), closing the contour to the left expresses G_(p,q)^(m,n)(x) as a sum of m generalized hypergeometric series pFq in x multiplied by x**(b_h)
