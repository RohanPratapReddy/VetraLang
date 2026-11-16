Scope: Exhaustive catalog of complex analysis residues and contour integration: Cauchy-Goursat theorem, integral and derivative formulas, Morera, Liouville, maximum modulus, Schwarz, identity and Picard theorems; Laurent series and singularity classification; residue formulas (simple, order-m, via Laurent, quotient P/Q, at infinity, logarithmic derivative, change of variables) and residues of rational, exponential, trigonometric, hyperbolic, Gamma, Beta, digamma, zeta, Bessel, theta and elliptic functions; Cauchy's Residue Theorem and its proof ideas; argument principle, Rouche, Hurwitz, Jensen, Lagrange inversion, Mittag-Leffler, Weierstrass and Hadamard factorization; a numerically checked contour integral evaluation catalog (trigonometric, rational, Fourier-type with Jordan's lemma, Gaussian, Fresnel, Dirichlet, Frullani, principal values, keyhole, logarithmic, branch cut on [-1, 1], hyperbolic and rectangle contours); sums and series by residues (zeta(2k), alternating, Lerch, Abel-Plana, Poisson); Bromwich, inverse Z, Fourier and Hilbert transforms, Kramers-Kronig, Sokhotski-Plemelj, Plemelj-Privalov, Riemann-Hilbert and Perron/circle-method links; Riemann surfaces, Abelian differentials and Riemann-Roch; multivariable (Grothendieck, Leray, Poincare, Euler-Jacobi) residues; Laplace, Watson, stationary phase, steepest descent, Stokes phenomenon, Airy and singularity-analysis asymptotics; residues in physics (Feynman propagators, Green's functions, scattering, Matsubara sums, Nyquist); numerics (contour quadrature, Talbot, Cauchy-integral eigensolvers FEAST/Beyn, AAA, vector fitting) and ML/signal links.

Cauchy's Integral Theorem: f holomorphic on simply connected D => oint_gamma f(z) dz = 0 for every closed contour gamma in D
Cauchy's Integral & Derivative Formula: f^(n)(z_0) = (n! / (2*pi*i)) * oint_gamma f(z) / (z - z_0)**(n+1) dz
Laurent Series & Singularity Classification: f(z) = sum_(-inf..inf) c_n*(z - z_0)**n; c_(-n)=0 (removable), c_(-m)!=0 finite (pole order m), infinitely many negative terms (essential)
Cauchy's Residue Theorem: oint_gamma f(z) dz = 2*pi*i * sum_k Ind_gamma(z_k) * Res(f, z_k); Res(f, z_0) = c_(-1)
Simple Pole Residue Formula: Res(f, z_0) = lim_(z->z_0) (z - z_0)*f(z); for P(z)/Q(z) with simple zero Q(z_0)=0, Q'(z_0)!=0 => P(z_0) / Q'(z_0)
Order-m Pole Residue Formula: Res(f, z_0) = (1 / (m - 1)!) * lim_(z->z_0) d^(m-1)/dz^(m-1) ((z - z_0)**m * f(z))
Residue at Infinity: Res(f, inf) = -Res((1/z**2)*f(1/z), 0); sum of all residues on Riemann sphere C_hat equals 0
Jordan's Lemma: for f(z) -> 0 uniformly on upper semicircle C_R and w > 0, lim_(R->inf) int_(C_R) f(z)*e**(i*w*z) dz = 0
Indented Semicircle (Fractional Residue Lemma): small arc of angle theta around simple pole z_0 contributes i * theta * Res(f, z_0) (positive orientation)
Argument Principle & Rouche's Theorem: (1/(2*pi*i)) * oint (f'/f) dz = N - P (counted with multiplicity)
Logarithmic Derivative Residue: Res(f'/f, z_0) = +m (zero of order m) or -m (pole of order m)


Residues & Contour Integration Table:

| singularity / contour integral type | residue / contour evaluation |
|---|---|
| **Singularity & Residue Computations** | |
| Removable singularity (lim_(z->z_0) f(z) finite) | Res(f, z_0) = 0 |
| Simple pole 1 / (z - z_0) | Res = 1 |
| Double pole g(z) / (z - z_0)**2 | Res = g'(z_0) |
| Essential singularity e**(1/z) at z = 0 | Res = 1 (from Laurent series 1 + 1/z + 1/(2!z**2) + ...) |
| csc(z) = 1 / sin(z) at z_k = k*pi | Res = (-1)**k |
| cot(z) at z_k = k*pi | Res = 1 |
| **Canonical Real & Complex Contours** | |
| Unit circle trig int_(0..2*pi) R(cos t, sin t) dt | sub z = e**(i*t), cos t = (z + 1/z)/2, sin t = (z - 1/z)/(2*i), dt = dz/(i*z) => 2*pi*i * sum_(abs(z_k)<1) Res |
| Rational improper int_(-inf..inf) P(x)/Q(x) dx (deg Q >= deg P + 2) | 2*pi*i * sum_(Im(z_k)>0) Res(P/Q, z_k) |
| Fourier integral int_(-inf..inf) f(x)*e**(i*w*x) dx (w > 0) | 2*pi*i * sum_(Im(z_k)>0) Res(f(z)*e**(i*w*z), z_k) (Jordan's lemma) |
| Indented P.V. Dirichlet int_(-inf..inf) sin(x)/x dx | Im(P.V. int e**(i*z)/z dz) = pi (half-residue at z = 0) |
| Keyhole branch-cut int_(0..inf) x**(a-1)/(1 + x) dx (0 < a < 1) | 2*pi*i * Res(-1) / (1 - e**(2*pi*i*a)) = pi / sin(pi*a) |
| Logarithmic branch-cut int_(0..inf) ln(x) / (x**2 + a**2) dx (a > 0) | pi * ln(a) / (2 * a) (keyhole or upper-semicircle with indentation) |
| Rectangular shift int_(-inf..inf) e**(a*x) / (1 + e**x) dx (0 < a < 1) | pi / sin(pi*a) (rectangle Im(z) in [0, 2*pi]) |
| Hankel / Dogbone contour for Gamma(z) | 1 / Gamma(z) = (1/(2*pi*i)) * int_H e**t * t**(-z) dt (analytic continuation to all C) |
| **Series Summation & Transform Inversion** | |
| Infinite sum sum_(-inf..inf) f(n) (f(n) = O(1/n**2)) | -sum_(poles of f) Res(pi * cot(pi*z) * f(z), z_k) |
| Alternating sum sum_(-inf..inf) (-1)**n * f(n) | -sum_(poles of f) Res(pi * csc(pi*z) * f(z), z_k) |
| Inverse Laplace Bromwich integral | f(t) = sum_(poles) Res(e**(s*t) * F(s), s_k) (for t > 0, closing left) |

==================== RIEMANN SURFACES, MITTAG-LEFFLER, SOKHOTSKI-PLEMELJ, STEEPEST DESCENT & MULTIVARIABLE RESIDUES ====================

Advanced Complex & Asymptotic Theorems:

Mittag-Leffler Pole Expansion: meromorphic f(z) with simple poles a_n and residues b_n decomposes as f(z) = f(0) + sum b_n*(1/(z-a_n) + 1/a_n) + entire(z)
Compact Riemann Surface Residue Theorem: sum of residues of any meromorphic 1-form omega on compact Riemann surface M equals 0
Method of Steepest Descent (Saddle-Point): deform contour through saddle z_0 (phi'(z_0)=0) along constant-Im(phi) steepest path => sqrt(2*pi/(-lambda*phi''(z_0)))*g(z_0)*e**(lambda*phi(z_0))
Stationary Phase Approximation: int g(x)*e**(i*lambda*phi(x)) dx ~ sqrt(2*pi/(lambda*abs(phi''(x_0)))) * g(x_0) * e**(i*lambda*phi(x_0) + i*sgn(phi'')*pi/4)
Grothendieck / Multivariable Point Residue: Res_z((g dz_1 ^ ... ^ dz_n)/(f_1*...*f_n)) for isolated common zero of n holomorphic functions in C**n

Advanced Residue & Asymptotic Table:

| advanced residue / asymptotic method | formula / condition |
|---|---|
| Sokhotski-Plemelj boundary values on R | lim_(eps->0+) 1 / (x - x_0 +- i*eps) = P.V.(1/(x - x_0)) -+ i*pi*delta(x - x_0) |
| Stirling's asymptotic Gamma(z + 1) via saddle point | sqrt(2*pi*z) * (z / e)**z * (1 + 1/(12*z) + ...) |
| Airy function Ai(x) asymptotics via steepest descent | (1 / (2*sqrt(pi)*x**(1/4))) * e**(-(2/3)*x**(3/2)) (x -> +inf) |
| Darboux / singularity analysis of Taylor coefficients | [z**n] f(z) ~ asymptotic from dominant singularity of f(z) on circle of convergence |

==================== FOUNDATIONS: CAUCHY THEORY, MODULUS PRINCIPLES, SINGULARITIES AND RESIDUE CALCULUS RULES ====================

Cauchy-Goursat Theorem (Triangle Form): f holomorphic on open D and T a closed triangle in D => oint_(boundary of T) f(z) dz = 0 (basis of all Cauchy theory, no continuity of f' needed)
Cauchy Integral Formula (Values): f holomorphic on and inside a positively oriented simple closed contour gamma, z_0 inside => f(z_0) = (1/(2*pi*i)) * oint_gamma f(z)/(z - z_0) dz
Cauchy Estimates: f holomorphic on abs(z - z_0) <= R with abs(f) <= M on the circle => abs(f^(n)(z_0)) <= n! * M / R**n
Mean Value Property: f holomorphic on closed disk => f(z_0) = (1/(2*pi)) * integral(0..2*pi) f(z_0 + r*e**(i*t)) dt (average over any circle in the disk)
Cauchy Integral Formula for the Disk Complement: f holomorphic outside gamma and at infinity, z_0 outside => (1/(2*pi*i)) oint_gamma f(z)/(z - z_0) dz = -f(z_0) + f(inf) (gamma positively oriented)
Winding Number: Ind_gamma(a) = (1/(2*pi*i)) * oint_gamma dz/(z - a) (integer; constant on components of C minus gamma; zero on the unbounded component)
Homology Form of Cauchy's Theorem: gamma null-homologous in D (Ind_gamma(a) = 0 for all a not in D) => oint_gamma f(z) dz = 0 for f holomorphic on D
Morera's Theorem: f continuous on open D with oint_(boundary of T) f dz = 0 for every closed triangle T in D => f holomorphic on D (converse of Cauchy-Goursat)
Morera Limit Corollary: locally uniform limit of holomorphic functions is holomorphic (Weierstrass), and derivatives converge locally uniformly
Liouville's Theorem: bounded entire function is constant (Cauchy estimate with n = 1: abs(f'(z_0)) <= M/R -> 0)
Generalized Liouville: entire f with abs(f(z)) <= C*(1 + abs(z))**n is a polynomial of degree <= n
Fundamental Theorem of Algebra: every nonconstant polynomial has a root in C (apply Liouville to 1/p, or the argument principle on a large circle)
Maximum Modulus Principle: f holomorphic and nonconstant on a domain D => abs(f) has no local maximum in D; on bounded D with f continuous on the closure max abs(f) is attained on the boundary
Minimum Modulus Principle: f holomorphic on D with no zeros and nonconstant => abs(f) has no local minimum in D
Phragmen-Lindelof Principle: f holomorphic in a sector of opening pi/alpha, abs(f) <= 1 on the boundary and abs(f(z)) <= C*e**(abs(z)**beta) with beta < alpha => abs(f) <= 1 inside
Schwarz Lemma: f holomorphic on the unit disk with f(0) = 0 and abs(f) <= 1 => abs(f(z)) <= abs(z) and abs(f'(0)) <= 1 (equality iff f is a rotation)
Open Mapping Theorem: nonconstant holomorphic f maps open sets to open sets (local form w = z**m after a change of coordinates)
Identity Theorem: holomorphic f on a domain with zeros accumulating at a point of D is identically zero (zeros of nonzero f are isolated with finite order)
Laurent Coefficient Formula: c_n = (1/(2*pi*i)) * oint f(z)/(z - z_0)**(n+1) dz on a circle in the annulus r < abs(z - z_0) < R; expansion unique in each annulus
Principal Part: sum_(n<0) c_n*(z - z_0)**n; f minus principal part is holomorphic in the full disk; Res(f, z_0) = c_(-1)
Riemann Removable Singularity Theorem: f holomorphic and bounded on a punctured disk => singularity removable (f(z)*(z - z_0) -> 0 suffices)
Pole Criterion: abs(f(z)) -> inf as z -> z_0 iff z_0 is a pole; order m = least integer with (z - z_0)**m * f(z) bounded
Casorati-Weierstrass Theorem: near an essential singularity the image of every punctured neighborhood is dense in C
Great Picard Theorem: near an essential singularity f takes every complex value infinitely often with at most one exception
Zero of Order m: f(z) = (z - z_0)**m * g(z), g(z_0) != 0; then 1/f has a pole of order m and f'/f = m/(z - z_0) + holomorphic
Meromorphic Function: holomorphic except isolated poles; on the Riemann sphere a meromorphic function is rational; entire with a pole (or removable) at infinity is a polynomial
Isolated Singularity at Infinity: f(z) has the type (removable, pole of order m, essential) of f(1/w) at w = 0; Laurent expansion in abs(z) > R
Residue Linearity: Res(a*f + b*g, z_0) = a*Res(f, z_0) + b*Res(g, z_0)
Residue of a Derivative: Res(f', z_0) = 0 for any f meromorphic at z_0 (the derivative has no 1/z term)
Residue of Logarithmic Derivative Product: Res(g*f'/f, z_0) = ord_(z_0)(f) * g(z_0) for g holomorphic at z_0
Residue Change of Variables: Res_(z=a)[ f(h(z)) * h'(z) ] = ord_a(h - h(a)) * Res_(w=h(a)) f(w) for h holomorphic and nonconstant near a
Residue at a Pole of Order m (Derivative Form): f(z) = g(z)/(z - a)**m with g holomorphic => Res(f, a) = g^(m-1)(a)/(m - 1)!
Residue at a Double Pole: Res(g/(z - a)**2, a) = g'(a); for f with double pole use lim_(z->a) d/dz [ (z - a)**2 * f(z) ]
Residue at a Triple Pole: Res(g/(z - a)**3, a) = g''(a)/2
Residue of g/f at a Simple Zero of f: Res(g/f, a) = g(a)/f'(a)
Residue of g/f at a Double Zero of f: Res(g/f, a) = 2*g'(a)/f''(a) - 2*g(a)*f'''(a)/(3*f''(a)**2)
Residue of 1/f at a Double Zero of f: Res(1/f, a) = -2*f'''(a)/(3*f''(a)**2)
Residue of 1/f at a Triple Zero of f: with f = c_3*w**3 + c_4*w**4 + c_5*w**5 + ... (w = z - a, c_3 != 0), Res(1/f, a) = (c_4**2 - c_3*c_5)/c_3**3
Residue via Laurent Division: for f = A(z)/B(z) with B(z) = b_m*(z - a)**m + b_(m+1)*(z - a)**(m+1) + ... compute 1/B as a power series (long division) and multiply by A
Quotient Rule for Simple Poles in Products: if f has a simple pole at a with residue r and g is holomorphic at a, then Res(f*g, a) = r*g(a)
Product of Two Simple Poles at the Same Point: Res(f*g, a) with f = r_f/(z - a) + F, g = r_g/(z - a) + G equals r_f*G(a) + r_g*F(a)
Residue of a Rational Function (Partial Fractions): R(z) = polynomial + sum_(a, k) A_(a,k)/(z - a)**k, Res(R, a) = A_(a,1)
Sum of Finite Residues of a Rational Function: sum_a Res(P/Q, a) = lim_(z->inf) z*P(z)/Q(z) = (leading coefficient of P)/(leading coefficient of Q) when deg Q = deg P + 1, and 0 when deg Q >= deg P + 2
Residue Theorem Proof Idea: excise disjoint small circles around the poles, apply Cauchy's theorem on the multiply connected domain, and use oint (z - a)**n dz = 2*pi*i*delta_(n,-1)
Residue Theorem on the Riemann Sphere: for f meromorphic on C_hat with finitely many poles, sum over all poles (including infinity) of Res(f dz) = 0
Residue at Infinity via Coefficients: for f(z) = sum_n c_n*z**n in abs(z) > R, Res(f, inf) = -c_(-1); the integral over a large positively oriented circle equals -2*pi*i*Res(f, inf)
Large Circle Integral: for f holomorphic outside a compact set, (1/(2*pi*i)) oint_(abs(z)=R) f dz = c_(-1) = -Res(f, inf) (R large)
Residue of f(z) at Zero from Taylor Coefficient: Res(f(z)/z**(n+1), 0) = f^(n)(0)/n! = [z**n] f(z)
Residue Integration by Parts: for formal Laurent series Res(f*g') = -Res(f'*g) (follows from Res of a derivative = 0)
Cauchy Principal Value of a Closed Contour with Pole on It: indenting by a small arc of angle theta gives Res contribution i*theta*Res (half-residue theta = pi)

Laurent and Taylor Expansion Table:

| expression | result and conditions |
|---|---|
| **Laurent and Taylor expansions at 0 (principal parts give residues)** | |
| 1/sin(z) | 1/z + z/6 + 7*z**3/360 + 31*z**5/15120 + ... (0 < abs(z) < pi) |
| cot(z) | 1/z - z/3 - z**3/45 - 2*z**5/945 - z**7/4725 - ... (0 < abs(z) < pi) |
| 1/sin(z)**2 | 1/z**2 + 1/3 + z**2/15 + 2*z**4/189 + ... (0 < abs(z) < pi) |
| tan(z) | z + z**3/3 + 2*z**5/15 + 17*z**7/315 + ... (abs(z) < pi/2) |
| sec(z) | 1 + z**2/2 + 5*z**4/24 + 61*z**6/720 + ... (abs(z) < pi/2); coefficients E_(2k)/(2k)! with \|E\| |
| sech(z) | 1 - z**2/2 + 5*z**4/24 - 61*z**6/720 + ... (abs(z) < pi/2); sum_n E_n*z**n/n! |
| 1/(e**z - 1) | 1/z - 1/2 + z/12 - z**3/720 + z**5/30240 - ... (0 < abs(z) < 2*pi); sum_n B_n*z**(n-1)/n! |
| z/(e**z - 1) | sum_(n>=0) B_n*z**n/n! = 1 - z/2 + z**2/12 - z**4/720 + ... (abs(z) < 2*pi) |
| coth(z) | 1/z + z/3 - z**3/45 + 2*z**5/945 - ... (0 < abs(z) < pi) |
| 1/sinh(z) | 1/z - z/6 + 7*z**3/360 - 31*z**5/15120 + ... |
| z/sin(z) | 1 + z**2/6 + 7*z**4/360 + 31*z**6/15120 + ... (removable at 0) |
| 1/(1 - cos(z)) | 2/z**2 + 1/6 + z**2/120 + ... (0 < abs(z) < 2*pi) |
| 1/(z - sin(z)) | 6/z**3 + 3/(10*z) + 11*z/1400 + ... (punctured disk up to the nearest nonzero root of z = sin(z)) |
| e**(1/z) | sum_(n>=0) z**(-n)/n! (0 < abs(z) < inf): infinitely many negative powers |
| 1/(1 - z)*e**(1/z) principal part check, 0 < abs(z) < 1 | coefficient of z**(-n) is sum_(m>=n) 1/m! |
| Gamma(z) | 1/z - gamma_E + (gamma_E**2/2 + pi**2/12)*z + ... (0 < abs(z) < 1) |
| Gamma(z) near z = -n | (-1)**n/n! * (1/(z + n) + psi(n + 1) + O(z + n)), psi(n + 1) = -gamma_E + H_n |
| 1/Gamma(z) | z + gamma_E*z**2 + (gamma_E**2/2 - pi**2/12)*z**3 + ... (entire) |
| psi(z) = Gamma'(z)/Gamma(z) | -1/z - gamma_E + zeta(2)*z - zeta(3)*z**2 + ... (0 < abs(z) < 1) |
| ln(Gamma(1 + z)) | -gamma_E*z + sum_(k>=2) (-1)**k*zeta(k)*z**k/k (abs(z) < 1) |
| zeta(s) at s = 1 | 1/(s - 1) + gamma_E - gamma_1*(s - 1) + ... (Stieltjes constants gamma_n; gamma_1 = -0.0728158...) |
| 1/cos(z) near z = pi/2 | -1/(z - pi/2) - (z - pi/2)/6 - 7*(z - pi/2)**3/360 - ... |
| pi*cot(pi*z) | 1/z - 2*sum_(k>=1) zeta(2*k)*z**(2*k-1) (0 < abs(z) < 1) |
| pi/sin(pi*z) | 1/z + 2*sum_(k>=1) (1 - 2**(1-2*k))*zeta(2*k)*z**(2*k-1) (0 < abs(z) < 1) |
| pi**2/sin(pi*z)**2 | 1/z**2 + 2*sum_(k>=1) (2*k - 1)*zeta(2*k)*z**(2*k-2) = 1/z**2 + pi**2/3 + pi**4*z**2/15 + ... |
| Weierstrass wp(z; g_2, g_3) | 1/z**2 + g_2*z**2/20 + g_3*z**4/28 + g_2**2*z**6/1200 + ... (0 < abs(z) < smallest lattice vector) |
| Weierstrass zeta_W(z) | 1/z - g_2*z**3/60 - g_3*z**5/140 - ... |
| J_0(1/z) | sum_(k>=0) (-1)**k/(4**k*(k!)**2) * z**(-2*k) (essential singularity at 0) |
| (1 + z)**a (binomial series) | sum_(n>=0) binom(a, n)*z**n (abs(z) < 1) |
| ln(1 + z) | sum_(n>=1) (-1)**(n+1)*z**n/n (abs(z) < 1) |
| arctan(z) | z - z**3/3 + z**5/5 - ... (abs(z) < 1) |
| 1/(1 - z - z**2) (Fibonacci) | sum_(n>=0) F_(n+1) z**n (abs(z) < 1/phi) |
| (1 - sqrt(1 - 4*z))/(2*z) (Catalan) | sum_(n>=0) C_n z**n, C_n = binom(2n, n)/(n + 1) (abs(z) < 1/4) |
| 1/sqrt(1 - 4*z) | sum_(n>=0) binom(2n, n) z**n (abs(z) < 1/4) |

Residues of Standard Functions Table:

| expression | result and conditions |
|---|---|
| **Residues of rational functions** | |
| 1/(z**2 + 1) at z = i | Res = 1/(2*i) = -i/2 |
| 1/(z**2 + 1) at z = -i | Res = -1/(2*i) = i/2 |
| 1/(z**2 + a**2) at z = i*a (a > 0) | Res = 1/(2*i*a) |
| 1/(z**2 - a**2) at z = +-a (a != 0) | Res = +-1/(2*a) |
| 1/(z - a)**m at z = a (m >= 2) | Res = 0 (only m = 1 gives 1) |
| 1/((z - a)*(z - b)) at z = a (a != b) | Res = 1/(a - b) |
| 1/(z*(z - 1)) at z = 0 and at z = 1 | Res = -1 and +1 (sum 0) |
| 1/(z**2*(z - 1)) at z = 0 | Res = -1 (Laurent -1/z**2 - 1/z - 1 - ...) |
| 1/(z**2*(z - 1)) at z = 1 | Res = 1 |
| 1/(z**n + 1) at z_k = e**(i*(2*k+1)*pi/n) | Res = -z_k/n |
| 1/(z**n - 1) at z_k = e**(2*pi*i*k/n) | Res = z_k/n |
| 1/(z**4 + 1) at z = e**(i*pi/4) | Res = -e**(i*pi/4)/4 = -(1 + i)/(4*sqrt(2)) |
| 1/(z**2 + 1)**2 at z = i | Res = -i/4 |
| 1/(z**2 + a**2)**2 at z = i*a | Res = -i/(4*a**3) |
| 1/(z**2 + 1)**3 at z = i | Res = -3*i/16 |
| 1/(z**2 + a**2)**3 at z = i*a | Res = -3*i/(16*a**5) |
| z/(z**2 + 1)**2 at z = i | Res = 0 (double pole, g = z/(z + i)**2 has g'(i) = 0) |
| z**2/(z**2 + 1)**2 at z = i | Res = -i/4 |
| z**2/(z**4 + 1) at z = e**(i*pi/4) | Res = z_k**2/(4*z_k**3) = 1/(4*z_k) = e**(-i*pi/4)/4 |
| z/((z - 1)*(z - 2)*(z - 3)) at z = 2 | Res = 2/((2 - 1)*(2 - 3)) = -2 |
| P(z)/Q(z), simple zero z_0 of Q with distinct roots | Res = P(z_0)/Q'(z_0); for Q = prod (z - z_j): Res = P(z_0)/prod_(j != 0) (z_0 - z_j) |
| 1/(z**3*(z + 1)) at z = 0 | Res = 1 (from 1/z**3 * (1 - z + z**2 - ...)) |
| 1/(z**3*(z + 1)) at z = -1 | Res = -1 |
| 1/(z**2*(z**2 + 1)) at z = 0 | Res = 0 (even function) |
| 1/(z*(z**2 + 1)) at z = 0, i, -i | Res = 1, -1/2, -1/2 (sum 0) |
| z**2/((z - 1)**2*(z + 2)) at z = 1 | Res = d/dz[z**2/(z + 2)] at 1 = (2*z*(z + 2) - z**2)/(z + 2)**2 = 5/9 |
| 1/(z**2 - 2*z + 2) at z = 1 + i | Res = 1/(2*i) = -i/2 (roots 1 +- i) |
| 1/(z**3 + 1) at z = -1 | Res = 1/(3*z**2) = 1/3 |
| (z**2 + 1)/(z**3 - z) at z = 0, 1, -1 | Res = -1, 1, 1 (partial fractions -1/z + 1/(z-1) + 1/(z+1)) |
| 1/(1 - z)**2 * 1/z at z = 1 | Res = -1 (d/dz of 1/z at 1) |
| **Residues of exponential, trigonometric, hyperbolic functions (essential and pole cases)** | |
| e**z / z at z = 0 | Res = 1 |
| e**z / z**n at z = 0 (n >= 1) | Res = 1/(n - 1)! |
| e**(a*z) / z**n at z = 0 (n >= 1) | Res = a**(n-1)/(n - 1)! |
| e**(1/z) at z = 0 | Res = 1 |
| e**(a/z) at z = 0 | Res = a (all of Laurent: sum a**k / (k! z**k)) |
| e**(1/z**2) at z = 0 | Res = 0 (only even negative powers) |
| z**n * e**(1/z) at z = 0 (n >= 0) | Res = 1/(n + 1)! |
| e**(1/z)/(1 - z) at z = 0 (disk abs(z) < 1) | Res = e - 1 (sum_(m>=1) 1/m!) |
| e**(z + 1/z) at z = 0 | Res = I_1(2) = 1.5906368546... (generating function of I_n) |
| sin(1/z) at z = 0 | Res = 1 |
| cos(1/z) at z = 0 | Res = 0 |
| z**2 * sin(1/z) at z = 0 | Res = -1/6 |
| sin(1/z)/(1 - z) at z = 0 (disk abs(z) < 1) | Res = sum_(k>=0) (-1)**k/(2*k + 1)! = sin(1) |
| cos(1/z)/(1 - z) at z = 0 (disk abs(z) < 1) | Res = sum_(k>=1) (-1)**k/(2*k)! = cos(1) - 1 |
| e**(i*w*z)/(z**2 + 1) at z = i (w real) | Res = e**(-w)/(2*i) |
| e**(i*w*z)/(z**2 + a**2) at z = i*a (a > 0) | Res = e**(-a*w)/(2*i*a) |
| e**(z)/(z*(z - 1)) at z = 0 and z = 1 | Res = -1 and e |
| e**z/(z**2 + 1) at z = i | Res = e**i/(2*i) = (sin 1 - i*cos 1)/2 |
| 1/(z - sin(z)) at z = 0 | Res = 3/10 (z - sin z = z**3/6 - z**5/120 + ...) |
| 1/(z**2*(e**z - 1)) at z = 0 | Res = B_2/2! = 1/12 |
| 1/(e**z - 1) at z = 2*pi*i*k (k integer) | Res = 1 |
| 1/(e**z + 1) at z = i*pi*(2*k + 1) | Res = -1 |
| e**(a*z)/(1 + e**z) at z = i*pi (0 < a < 1) | Res = -e**(i*pi*a) |
| 1/(e**z - 1)**2 at z = 0 | Res = -1 (1/z**2 - 1/z + 5/12 - ...) |
| z/(e**z - 1) at z = 0 | removable: Res = 0, value 1 |
| 1/(z*(e**z - 1)) at z = 0 | Res = B_1 = -1/2 |
| 1/(z**3*(e**z - 1)) at z = 0 | Res = B_3/3! = 0 |
| 1/(z**4*(e**z - 1)) at z = 0 | Res = B_4/4! = -1/720 |
| e**(t*z)/(z**2*(e**z - 1)) at z = 0 (Bernoulli polynomial) | Res = B_2(t)/2! = (t**2 - t + 1/6)/2 |
| e**(t*z)/(z*(e**z - 1)) at z = 0 | Res = B_1(t) = t - 1/2 |
| tan(z) at z = (k + 1/2)*pi | Res = -1 |
| cot(z) at z = k*pi (k integer) | Res = 1 |
| sec(z) at z = (k + 1/2)*pi | Res = (-1)**(k+1) |
| sec(z) at z = 3*pi/2 (k = 1) | Res = +1 |
| csc(z) at z = k*pi | Res = (-1)**k |
| tanh(z) at z = i*pi*(k + 1/2) | Res = 1 |
| coth(z) at z = i*pi*k | Res = 1 |
| csch(z) at z = i*pi*k | Res = (-1)**k |
| sech(z) at z = i*pi*(k + 1/2) | Res = -i*(-1)**k |
| pi*cot(pi*z) at z = n (integer) | Res = 1 |
| pi/sin(pi*z) at z = n | Res = (-1)**n |
| pi*tan(pi*z) at z = n + 1/2 | Res = -1 |
| pi/cos(pi*z) at z = n + 1/2 | Res = (-1)**(n+1) |
| pi*cot(pi*z)/z**2 at z = 0 | Res = -2*zeta(2) = -pi**2/3 (pi*cot(pi*z) = 1/z - 2*sum_(k>=1) zeta(2k)*z**(2k-1)) |
| pi*cot(pi*z)/z**(2k) at z = 0 | Res = -2*zeta(2*k) (k >= 1) |
| cot(z)/z**2 at z = 0 | Res = -1/3 |
| cot(z)/z at z = 0 | Res = 0 (1/z**2 - 1/3 - ...) |
| cot(z)/z**4 at z = 0 | Res = -1/45 |
| cot(z)/z**6 at z = 0 | Res = -2/945 |
| 1/sin(z)**2 at z = k*pi | Res = 0 (double pole with Laurent 1/(z - k*pi)**2 + 1/3 + ...) |
| 1/(z*sin(z)) at z = 0 | Res = 0 (1/z**2 + 1/6 + ...) |
| 1/(z**2*sin(z)) at z = 0 | Res = 1/6 |
| 1/(z**4*sin(z)) at z = 0 | Res = 7/360 (1/sin z = 1/z + z/6 + 7*z**3/360 + ...) |
| 1/(z**5*sin(z)) at z = 0 | Res = 0 (1/sin z is odd, so 1/(z**5 sin z) is even) |
| 1/(z**3*sin(z)) at z = 0 | Res = 0 (1/z**4 + 1/(6*z**2) + 7/360 + ...) |
| 1/sin(z)**3 at z = 0 | Res = 1/2 (1/z**3 + 1/(2z) + ...) |
| cos(z)/sin(z)**2 at z = 0 | Res = 0 (cos/sin**2 = -d/dz(1/sin z) is a derivative, so no 1/z term) |
| 1/(1 - cos(z)) at z = 0 | Res = 0 (even function 2/z**2 + 1/6 + ...) |
| 1/(z*(1 - cos z)) at z = 0 | Res = 1/6 (2/z**3 + 1/(6z) + ...) |
| 1/(z**2*cos(z)) at z = pi/2 | Res = -1/(z**2*sin(z)) at pi/2 = -4/pi**2 |
| tan(z)/z**2 at z = 0 | Res = 1 (1/z + z/3 + ...) |
| tan(z)/z**4 at z = 0 | Res = 1/3 |
| z/sin(z)**2 at z = 0 | Res = 1 (z/sin**2 z = 1/z + z/3 + ...) |
| 1/(sin(z)*cos(z)) at z = 0 (equals 2/sin(2z)) | Res = 1 |
| sin(z)/z**4 at z = 0 | Res = -1/6 |
| cos(z)/z**3 at z = 0 | Res = -1/2 |
| sinh(z)/z**4 at z = 0 | Res = 1/6 |
| sech(z)/z**3 at z = 0 | Res = E_2/2! = -1/2 (sech z = 1 - z**2/2 + 5*z**4/24 - ...) |
| sech(z)/z**5 at z = 0 | Res = E_4/4! = 5/24 |
| 1/(z**2 + 1) * 1/(e**z + 1) at z = i | Res = 1/(2*i*(e**i + 1)) |
| **Residues of Gamma, Beta, zeta, digamma and related special functions** | |
| Gamma(z) at z = -n (n = 0, 1, 2, ...) | Res = (-1)**n/n! |
| Gamma(z) at z = 0 | Res = 1 |
| Gamma(z) at z = -1 | Res = -1 |
| Gamma(z) at z = -3 | Res = -1/6 |
| Gamma(z + a) at z = -a - n | Res = (-1)**n/n! |
| Gamma(2*z) at z = -n/2 | Res = (-1)**n/(2*n!) |
| Gamma(z)*Gamma(1 - z) = pi/sin(pi*z) at z = n | Res = (-1)**n |
| Gamma(z)*Gamma(a - z) at z = -n (a not a nonpositive integer) | Res = (-1)**n*Gamma(a + n)/n! |
| Beta function B(z, a) = Gamma(z)*Gamma(a)/Gamma(z + a) at z = -n | Res = (-1)**n * (a - 1)*(a - 2)*...*(a - n)/n! = (-1)**n * binom(a - 1, n) |
| Gamma(z)**2 at z = 0 | Res = -2*gamma_E (Gamma = 1/z - gamma_E + ...) |
| Gamma(z)*x**(-z) at z = -n (x > 0) | Res = (-1)**n * x**n/n! (Mellin-Barnes residues) |
| Gamma(z)*Gamma(a - z)*x**(-z) at z = -n | Res = (-1)**n*Gamma(a + n)*x**n/n! |
| Gamma(z)/Gamma(z + a) at z = -n | Res = (-1)**n/(n!*Gamma(a - n)) (simple poles unless a - n in {0, -1, ...}) |
| 1/Gamma(z) | entire: no poles, zeros at 0, -1, -2, ... and Res = 0 everywhere |
| digamma psi(z) = Gamma'(z)/Gamma(z) at z = -n | Res = -1 (n = 0, 1, 2, ...) |
| trigamma psi'(z) at z = -n | Res = 0 (principal part 1/(z + n)**2 + regular) |
| psi(z)*Gamma(z) = Gamma'(z) at z = 0 | Res = 0 (psi*Gamma = Gamma'; Laurent -1/z**2 + 0/z + ...) |
| Gamma'(z) at z = -n | Res = 0 (double pole, derivative of (-1)**n/(n!(z+n))) |
| zeta(s) at s = 1 | Res = 1 (zeta(s) = 1/(s - 1) + gamma_E + ...) |
| zeta(s)*Gamma(s) at s = 1 | Res = 1 (Gamma(1) = 1) |
| zeta(s)*Gamma(s) at s = -n | Res = (-1)**n*zeta(-n)/n! = B_(n+1)/(n + 1)! (with B_1 = -1/2): -1/2, 1/12, 0, -1/720, ... |
| zeta'(s)/zeta(s) at s = 1 | Res = -1 (simple pole of zeta gives log-derivative residue -1) |
| zeta'(s)/zeta(s) at a zero rho of multiplicity m | Res = +m (nontrivial zeros rho, trivial zeros -2*n with m = 1) |
| -zeta'(s)/zeta(s) * x**s/s at s = 1 | Res = x (leading term of the explicit formula for psi(x) = sum_(n<=x) Lambda(n)) |
| -zeta'(s)/zeta(s) * x**s/s at s = 0 | Res = -zeta'(0)/zeta(0) = -ln(2*pi) |
| -zeta'(s)/zeta(s) * x**s/s at s = rho (nontrivial zero) | Res = -x**rho/rho (zero of multiplicity m contributes -m*x**rho/rho) |
| Gamma(s)*zeta(s)*x**(-s) at s = 1 | Res = 1/x (the 1/(e**x - 1) ~ 1/x behavior) |
| Gamma(s/2)*pi**(-s/2)*zeta(s) = Lambda(s) at s = 0, 1 | Res = -1, +1 (simple poles; Lambda(s) = Lambda(1 - s)) |
| **Residues of Bessel, theta and elliptic functions** | |
| J_0(z)/z at z = 0 | Res = 1 |
| J_1(z)/z**2 at z = 0 | Res = 1/2 |
| J_n(z)/z**(n+1) at z = 0 (integer n >= 0) | Res = 1/(2**n*n!) |
| J_1(1/z) at z = 0 (essential) | Res = 1/2 |
| J_0(1/z) at z = 0 (essential) | Res = 0 (only even negative powers) |
| e**((x/2)*(t - 1/t)) at t = 0 (generating function of J_n) | Res_(t=0) t**(-n-1)*e**((x/2)*(t - 1/t)) = J_n(x) (Schlaefli-Laurent) |
| e**((x/2)*(t + 1/t)) at t = 0 (generating function of I_n) | Res_(t=0) t**(-n-1)*e**((x/2)*(t + 1/t)) = I_n(x) |
| Hankel function H_n^(1)(z), Neumann Y_n(z) at z = 0 | not an isolated singularity: logarithmic branch point (Y_0 ~ (2/pi)*ln(z/2)), no residue defined; use a cut |
| K_nu(z) at z = 0 | branch point z**(-nu) / ln z (nu integer): residue undefined; K_nu is analytic on C minus (-inf, 0] |
| Weierstrass wp(z) at z = 0 | Res = 0 (double pole 1/z**2; wp(z) = 1/z**2 + g_2*z**2/20 + g_3*z**4/28 + ...) |
| wp'(z) at z = 0 | Res = 0 (triple pole -2/z**3) |
| Weierstrass zeta zeta_W(z) at lattice points | Res = 1 (zeta_W' = -wp) |
| Jacobi sn(u, k) at u = i*K' | Res = 1/k (sn is odd; at 2K + iK' the residue is -1/k) |
| Jacobi cn(u, k) at u = i*K' | Res = -i/k (at 2K + iK' the residue is +i/k) |
| Jacobi dn(u, k) at u = i*K' | Res = -i (period 2K, so also -i at 2K + iK') |
| theta_1'(z)/theta_1(z) at zeros of theta_1 (z = m*pi + n*pi*tau) | Res = +1 (logarithmic derivative of an entire function with simple zeros) |
| 1/theta_1(z\|tau) at z = 0 | Res = 1/theta_1'(0\|tau) = 1/(theta_2(0)*theta_3(0)*theta_4(0)) |
| Sum of residues of an elliptic function in a period parallelogram | = 0 (consequence of the residue theorem and periodicity); hence order >= 2 |
| **Residues at infinity and of logarithmic derivatives** | |
| f(z) = z**n, n >= 0 at z = inf | Res(f, inf) = -Res(z**(-n-2), 0) = 0 for n != -1; Res(1/z, inf) = -1 |
| f(z) = 1/z at z = inf | Res = -1 (coefficient of 1/z is c_(-1); Res_inf = -c_(-1) of expansion at inf) |
| f(z) = z/(z**2 + 1) at inf | Res = -1 (z/(z**2+1) ~ 1/z) |
| f(z) = P(z)/Q(z), deg Q = deg P + 1 | Res(f, inf) = -(leading coeff P)/(leading coeff Q) and sum of finite residues equals the same ratio |
| f(z) = P(z)/Q(z), deg Q >= deg P + 2 | Res(f, inf) = 0 and the finite residues sum to 0 |
| e**z at inf | essential singularity, Res = 0 (no 1/z term in z**n/n! expansion at inf: Res_inf = 0) |
| e**(1/z) at z = inf | regular at inf (value 1); Res(e**(1/z), inf) = -1 (coefficient of 1/z) |
| f(z) = z**k * e**(1/z) at inf | Res_inf = -1/(k + 1)! (the only finite singularity is 0 with Res_0 = 1/(k+1)!, and all residues sum to 0) |
| f'/f at a zero of order m | Res = m |
| f'/f at a pole of order m | Res = -m |
| g*f'/f at a zero or pole of f (g analytic) | Res = (ord_a f)*g(a) |
| f'/f at infinity for polynomial of degree n | Res(f'/f, inf) = -n |
| z*f'/f at zero of order m (zero at a) | Res = m*a (sum of zeros: (1/(2*pi*i))*oint z*f'/f dz = sum of zeros - sum of poles inside) |
| f(z) = (z - a)**m * h(z), h(a) != 0, h analytic | Res(f'/f, a) = m |

==================== ARGUMENT PRINCIPLE, ROUCHE, HURWITZ, LAGRANGE INVERSION, MITTAG-LEFFLER AND WEIERSTRASS ====================

Argument Principle (General Form): f meromorphic inside and on gamma (no zeros or poles on gamma), g holomorphic => (1/(2*pi*i)) oint_gamma g*f'/f dz = sum_(zeros a) m_a*g(a) - sum_(poles b) n_b*g(b) (multiplicity counted, times winding numbers)
Argument Principle (Counting): g = 1 => (1/(2*pi*i)) oint_gamma f'/f dz = Z - P; equals the winding number of the image curve f(gamma) around 0
Power Sums of Zeros: (1/(2*pi*i)) oint z**k * f'/f dz = sum of a_j**k over zeros minus the same over poles (Newton identities then recover the polynomial; basis of Delves-Lyness zero finders)
Rouche's Theorem: f, h holomorphic on and inside gamma with abs(h(z)) < abs(f(z)) on gamma => f and f + h have the same number of zeros inside gamma
Symmetric Rouche (Dog-on-a-Leash): abs(f - g) < abs(f) + abs(g) on gamma => f and g have the same number of zeros inside gamma
Rouche Corollary (Winding Version): f, g with abs(f - g) < abs(f) on gamma have equal winding numbers of f(gamma) and g(gamma) around 0
Hurwitz's Theorem (Zeros): f_n holomorphic on D converging locally uniformly to f not identically zero => for every closed disk in D with f nonvanishing on its boundary, f_n has the same number of zeros there as f for large n
Hurwitz's Theorem (Nonvanishing): f_n nonvanishing and f_n -> f locally uniformly on a domain => f is nonvanishing or identically zero
Hurwitz's Theorem (Univalence): f_n univalent and f_n -> f locally uniformly on a domain => f univalent or constant
Continuity of Roots: simple roots of an analytic family p(z, t) depend analytically on t; multiple roots split as Puiseux series in t**(1/m); argument principle on a small circle counts them
Open Mapping via Argument Principle: for f(a) = w_0 and small circle gamma around a, the number of solutions of f = w with w near w_0 equals ord_a(f - w_0) (local degree)
Jensen's Formula: f holomorphic on abs(z) <= r, f(0) != 0, zeros a_k in abs(z) < r => (1/(2*pi)) integral(0..2*pi) ln abs(f(r*e**(i*t))) dt = ln abs(f(0)) + sum_k ln(r/abs(a_k))
Jensen Corollary (Zero Count Bound): N(r) = number of zeros in abs(z) <= r satisfies N(r) <= (ln max_(abs(z)=e*r) abs(f) - ln abs(f(0))) (e = 2.718...) for entire f
Lagrange Inversion Theorem: w = z/phi(z) with phi holomorphic, phi(0) != 0 => inverse z(w) = sum_(n>=1) (w**n/n) * [z**(n-1)] phi(z)**n
Lagrange-Burmann Formula: [w**n] H(z(w)) = (1/n) * [z**(n-1)] (H'(z) * phi(z)**n) for n >= 1, and H(0) for n = 0
Lagrange Inversion in Residue Form: [w**n] z(w) = (1/n) * Res_(z=0) phi(z)**n / z**n = (1/(2*pi*i*n)) oint phi(z)**n/z**n dz
Lagrange Inversion (Alternate Form): if z = f^(-1)(w) with f(z) = z + O(z**2), then [w**n] z(w) = (1/n) * Res_(z=0) f(z)**(-n), n >= 1
Lagrange Inversion for Powers: [w**n] z(w)**k = (k/n) * [z**(n-k)] phi(z)**n for n >= k >= 1 (counts trees/forests)
Mittag-Leffler Theorem: for discrete set {a_n} and prescribed principal parts P_n(1/(z - a_n)) there exists meromorphic f with exactly these principal parts; f = sum_n (P_n(z) - p_n(z)) + entire where p_n are Taylor polynomials making the series converge
Mittag-Leffler Expansion (Simple Poles, Bounded Contours): if f has simple poles a_n with residues b_n and abs(f) <= M on circles C_(R_k) (R_k -> inf) then f(z) = f(0) + sum_n b_n*(1/(z - a_n) + 1/a_n)
Mittag-Leffler Expansion (Decaying Case): if f(z) -> 0 uniformly on circles C_(R_k) then f(z) = sum_n b_n/(z - a_n)
Weierstrass Factorization Theorem: entire f with zeros a_n (multiplicity counted) and order m at 0 is f(z) = z**m * e**(g(z)) * prod_n E_(p_n)(z/a_n) with entire g and suitable integers p_n
Weierstrass Elementary Factor: E_p(u) = (1 - u)*exp(u + u**2/2 + ... + u**p/p), E_0(u) = 1 - u; abs(1 - E_p(u)) <= abs(u)**(p+1) for abs(u) <= 1
Weierstrass Existence Theorem: every discrete sequence of complex numbers (with repetitions) is the zero set of some entire function; every divisor on an open set U in C is principal
Hadamard Factorization Theorem: entire f of finite order rho has genus at most rho; f(z) = z**m * e**(P(z)) * prod E_p(z/a_n) with deg P <= rho and p = floor(rho)
Hadamard Product for Sine: sin(pi*z) = pi*z*prod_(n>=1) (1 - z**2/n**2) (genus 0 in z**2, order 1)
Hadamard Product for Cosine: cos(pi*z) = prod_(n>=0) (1 - 4*z**2/(2*n + 1)**2)
Hadamard Product for 1/Gamma: 1/Gamma(z) = z*e**(gamma_E*z)*prod_(n>=1) (1 + z/n)*e**(-z/n) (order 1, genus 1)
Hadamard Product for Sinh and Cosh: sinh(pi*z) = pi*z*prod (1 + z**2/n**2); cosh(pi*z) = prod_(n>=0) (1 + 4*z**2/(2*n + 1)**2)
Hadamard Product for the Entire xi Function: xi(s) = xi(0)*prod_rho (1 - s/rho) over nontrivial zeta zeros rho paired as rho and 1 - rho (order 1)
Order and Type of Entire Functions: order rho = limsup ln ln M(r)/ln r with M(r) = max_(abs(z)=r) abs(f); e**z has order 1, e**(z**n) order n, sin and cos order 1, 1/Gamma order 1, Mittag-Leffler E_a(z) has order 1/a
Borel-Caratheodory Inequality: max_(abs(z)=r) abs(f) <= (2*r/(R - r)) * max_(abs(z)=R) Re f + ((R + r)/(R - r)) * abs(f(0)) (r < R)
Weierstrass Preparation Theorem: f holomorphic near 0 with f(0, ..., 0, z_n) of order m => f = unit * (z_n**m + a_1(z')*z_n**(m-1) + ... + a_m(z')) (one-variable root counting by argument principle)
Cauchy Transform of a Divisor (Logarithmic Derivative): f meromorphic with divisor sum m_k*[a_k] has f'/f = sum m_k/(z - a_k) + entire when f is of finite order with Hadamard product
Zeros of Derivatives (Gauss-Lucas): zeros of p' lie in the convex hull of the zeros of p (via p'/p = sum 1/(z - a_k) and a half-plane separation argument)
Enestroem-Kakeya Theorem: p(z) = a_0 + ... + a_n*z**n with 0 < a_0 <= a_1 <= ... <= a_n has all zeros in abs(z) <= 1; with a_0 >= ... >= a_n > 0 all zeros lie in abs(z) >= 1
Routh-Hurwitz via Argument Principle: number of zeros of a real polynomial in Re(z) > 0 equals (n - net phase change of p(i*y) as y runs -inf..inf, divided by pi)/2 (Cauchy index form)
Nyquist Stability Criterion: closed-loop system 1 + L(s) = 0 has Z = N + P right-half-plane poles, P = open-loop RHP poles, N = clockwise encirclements of -1 by L(i*w) along the Nyquist contour
Zeros of Entire Functions of Exponential Type (Cartwright): if f has exponential type and abs(f(x)) integrable on R then zeros have density determined by the indicator diagram

Branch Cuts, Zero Counting, Lagrange Inversion and Inverse Transforms Table:

| expression | result and conditions |
|---|---|
| **Branch cut on an interval and slit contours** | |
| int_(-1..1) dx/((x + a)*sqrt(1 - x**2)) (a > 1) | pi/sqrt(a**2 - 1) |
| int_(-1..1) sqrt(1 - x**2)/(x + a) dx (a > 1) | pi*(a - sqrt(a**2 - 1)) |
| int_(-1..1) dx/((1 + x**2)*sqrt(1 - x**2)) | pi/sqrt(2) |
| int_(-1..1) sqrt(1 - x**2)/(1 + x**2) dx | pi*(sqrt(2) - 1) |
| int_(-1..1) dx/((x**2 + a**2)*sqrt(1 - x**2)) (a > 0) | pi/(a*sqrt(1 + a**2)) |
| int_(0..1) x**(a-1)*(1 - x)**(-a)/(x + c) dx (0 < a < 1, c > 0) | pi*c**(a-1)/(sin(pi*a)*(1 + c)**a) |
| Joukowski map z = (w + 1/w)/2 | maps abs(w) > 1 conformally onto C minus [-1, 1]; sqrt(z**2 - 1) = (w - 1/w)/2 is single valued; int_(-1..1) f(x)/sqrt(1 - x**2) dx reduces to a circle integral in w |
| Chebyshev weight integral int_(-1..1) T_n(x)/(sqrt(1 - x**2)*(x - a)) dx (a notin [-1, 1]) | -pi*(a - sqrt(a**2 - 1))**n/sqrt(a**2 - 1) for a > 1 |
| **Counting zeros: argument principle and Rouche** | |
| p(z) = z**5 + 3*z + 1 | 1 zero in abs(z) < 1 (abs(3*z) = 3 > abs(z**5 + 1) <= 2 on the circle); all 5 zeros in abs(z) < 2 |
| p(z) = z**4 - 5*z + 1 | 1 zero in abs(z) < 1 and 4 zeros in abs(z) < 2 (Rouche with 5*z, then with z**4) |
| p(z) = z**7 - 2*z**5 + 6*z**3 - z + 1 | 3 zeros in abs(z) < 1 (abs(6*z**3) = 6 > 1 + 2 + 1 + 1 = 5) |
| p(z) = z**4 + 6*z + 3 | 1 zero in abs(z) < 1 and 3 zeros in 1 < abs(z) < 2 (abs(z**4) = 16 > 15 on abs(z) = 2) |
| Dominant leading coefficient abs(a_n) > sum_(k<n) abs(a_k) | all n zeros of a_n*z**n + ... + a_0 lie in abs(z) < 1 (Rouche with a_n*z**n); dually, dominant constant term abs(a_0) > sum_(k>0) abs(a_k) gives no zeros in abs(z) <= 1 |
| e**z = a*z**n (a > e, n >= 1) | exactly n roots in abs(z) < 1 (abs(a*z**n) = a > e >= abs(e**z) on the circle) |
| f(z) = z**n - 1 on abs(z) = 1 | f has n zeros on the circle; (1/(2*pi*i))*oint z*f'/f dz over abs(z) = 2 equals sum of zeros = 0 (n >= 2) |
| p(z) = z**4 + z**3 + 1 (Rouche on abs(z) = 3/2) | all 4 zeros satisfy abs(z) < 3/2 (abs(z**4) = 5.06 > 3.375 + 1 on abs(z) = 1.5) |
| **Lagrange inversion examples** | |
| Tree function T(x) = x*e**T(x)  (z = w/phi(z), phi(z) = e**z) | T(x) = sum_(n>=1) n**(n-1)*x**n/n! (radius 1/e); [x**n] T = (1/n)*[z**(n-1)] e**(n*z) = n**(n-1)/n! |
| Lambert W(x): W*e**W = x | W(x) = sum_(n>=1) (-n)**(n-1)*x**n/n! (abs(x) < 1/e) |
| Catalan generating function C = 1 + x*C**2 | [x**n] C = (1/(n+1))*binom(2*n, n) (substitute z = C - 1, phi(z) = (1 + z)**2) |
| Ternary-tree series z = x*(1 + z)**3 | [x**n] z = (1/n)*binom(3*n, n - 1) (1, 3, 12, 55, 273, ...) by Lagrange inversion with phi(z) = (1 + z)**3 |
| Generalized Lagrange (Burmann) formula | if w = z/phi(z), then [w**n] H(z(w)) = (1/n)*[z**(n-1)] (H'(z)*phi(z)**n) for n >= 1 (and H(0) for n = 0) |
| Lagrange inversion as a residue | [w**n] z(w) = (1/n)*Res_(z=0) phi(z)**n/z**n (n >= 1); alternative (1/(2*pi*i*n))*oint phi(z)**n/z**n dz |
| Series reversion: w = z - z**2 gives z | z = w + w**2 + 2*w**3 + 5*w**4 + ... (Catalan numbers via phi(z) = 1/(1 - z)) |
| Series reversion of w = sin(z) | z = arcsin(w) = w + w**3/6 + 3*w**5/40 + ... (phi(z) = z/sin z) |
| **Inverse Laplace and inverse Z-transform by residues** | |
| L^(-1){1/(s*(s + 1))}(t) | Res at s = 0 and s = -1: 1 - e**(-t) (t > 0) |
| L^(-1){1/(s**2*(s + 1))}(t) | t - 1 + e**(-t) (t > 0) |
| L^(-1){1/(s**2 + a**2)**2}(t) | (sin(a*t) - a*t*cos(a*t))/(2*a**3) (t > 0) |
| L^(-1){s/(s**2 + a**2)**2}(t) | t*sin(a*t)/(2*a) (t > 0) |
| L^(-1){1/((s + 1)*(s + 2)*(s + 3))}(t) | e**(-t)/2 - e**(-2*t) + e**(-3*t)/2 (t > 0) |
| L^(-1){1/(s**2 + 2*s + 5)}(t) | e**(-t)*sin(2*t)/2 (t > 0) |
| L^(-1){1/(s - a)**n}(t) | t**(n-1)*e**(a*t)/(n - 1)! (pole of order n, derivative formula) |
| Heaviside expansion (simple poles) | L^(-1){P(s)/Q(s)}(t) = sum_k P(s_k)*e**(s_k*t)/Q'(s_k) (deg P < deg Q, Q with simple roots s_k) |
| Heaviside expansion (pole of order m at s_0) | contribution (1/(m - 1)!) d^(m-1)/ds^(m-1) [(s - s_0)**m * F(s) * e**(s*t)] at s = s_0 = e**(s_0*t) * polynomial in t of degree m - 1 |
| Z^(-1){1/(1 - a*z**(-1))}[n] (abs(z) > abs(a)) | a**n*u[n]; Res_(z=a) z**(n-1)*z/(z - a) = a**n |
| Z^(-1){1/(1 - a*z**(-1))**2}[n] (abs(z) > abs(a)) | (n + 1)*a**n*u[n] |
| Z^(-1){z/(z - a)**2}[n] | n*a**(n-1)*u[n] |
| Z^(-1){z/((z - 1)*(z - 2))}[n] for the ROC abs(z) > 2 | 2**n - 1 for n >= 0 (residues at z = 1 and z = 2) |
| Z^(-1){X(z)}[n] contour formula | x[n] = (1/(2*pi*i))*oint_C X(z)*z**(n-1) dz over a circle inside the ROC; for n >= 0 and X rational: sum of residues of X(z)*z**(n-1) at all poles inside C (including z = 0 for n small) |
| Z^(-1){1/(z - a)}[n] (abs(z) > abs(a)) | a**(n-1)*u[n-1] (Res of z**(n-1)/(z - a) at a, and at 0 for n = 0 cancels) |

==================== CONTOUR INTEGRAL TECHNIQUES AND EVALUATION CATALOG ====================

Estimation (ML) Lemma: abs(int_C f dz) <= max_C abs(f) * length(C)
Large Arc Lemma: if z*f(z) -> A uniformly as abs(z) -> inf on the arc theta_1 <= arg z <= theta_2 then int_(C_R) f dz -> i*A*(theta_2 - theta_1); in particular z*f(z) -> 0 kills the arc integral
Small Arc Lemma: if (z - a)*f(z) -> A uniformly as z -> a on the arc theta_1 <= arg(z - a) <= theta_2 then int_(c_eps) f dz -> i*A*(theta_2 - theta_1) as eps -> 0 (positive orientation)
Jordan's Lemma (Sharp Form): f continuous on upper arc C_R with max abs(f) = M_R -> 0, w > 0 => abs(int_(C_R) f(z)*e**(i*w*z) dz) <= pi*M_R/w (uses sin(t) >= 2*t/pi on [0, pi/2])
Jordan's Lemma (Sectors and Other Half-Planes): for w < 0 close in the lower half-plane (clockwise, factor -2*pi*i); for e**(a*z) with Re(a*z) -> -inf on the arc the same argument applies
Rational Integrals over R (Existence): P/Q with no real poles and deg Q >= deg P + 2 => int_(-inf..inf) P/Q dx = 2*pi*i * sum_(Im(z_k)>0) Res = -2*pi*i * sum_(Im(z_k)<0) Res
Fourier Integrals over R (Existence): P/Q with no real poles and deg Q >= deg P + 1 => int_(-inf..inf) (P/Q)*e**(i*w*x) dx = 2*pi*i * sum_(Im>0) Res (w > 0), and = -2*pi*i * sum_(Im<0) Res (w < 0)
Cosine and Sine Integrals: int f(x)*cos(w*x) dx = Re and int f(x)*sin(w*x) dx = Im of int f(x)*e**(i*w*x) dx for real-valued f (take real and imaginary parts after evaluation)
Principal Value Definition: P.V. int_(-inf..inf) f dx = lim_(R->inf, eps->0+) (int_(-R)^(x_0-eps) + int_(x_0+eps)^R) f dx for a singular point x_0 on the axis
Principal Value with Real Simple Poles: f = P/Q with simple real poles x_j and deg Q >= deg P + 2 => P.V. int_(-inf..inf) f dx = 2*pi*i * sum_(Im>0) Res + pi*i * sum_(real x_j) Res
Principal Value Fourier Integrals: P.V. int_(-inf..inf) f(x)*e**(i*w*x) dx = 2*pi*i * sum_(Im>0) Res + pi*i * sum_(real) Res (w > 0, Jordan lemma, simple real poles)
Unit Circle Substitution: z = e**(i*t), dt = dz/(i*z), cos t = (z + 1/z)/2, sin t = (z - 1/z)/(2*i), cos(n*t) = (z**n + z**(-n))/2; poles inside abs(z) < 1 only
Half-Range Trigonometric Integrals: for even integrands int_(0..pi) R(cos t) dt = (1/2) int_(0..2*pi) R(cos t) dt; for functions of tan(t/2) use u = tan(t/2) (Weierstrass substitution) instead
Keyhole Contour (Power Kernel): int_0^inf x**(a-1) R(x) dx = (2*pi*i/(1 - e**(2*pi*i*a))) * sum_k Res(z**(a-1) R(z), z_k) with arg z in (0, 2*pi), valid for 0 < Re(a) < order of decay of R and R without poles on [0, inf)
Keyhole Contour (Logarithm Kernel I): int_0^inf R(x) dx = -sum_k Res(R(z)*Log(z), z_k) with Log(z) = ln abs(z) + i*arg z, 0 < arg z < 2*pi (R real, decay O(1/x**2), no poles on [0, inf))
Keyhole Contour (Logarithm Kernel II): int_0^inf R(x)*ln(x) dx = -(1/2) Re sum_k Res(R(z)*Log(z)**2, z_k) (same conditions)
Sector Contour (Wedge): integrate over the boundary of 0 < arg z < 2*pi/n to get int_0^inf R(x**n) dx or int_0^inf dx/(1 + x**n) = (2*pi*i/(1 - e**(2*pi*i/n))) * Res(1/(1+z**n), e**(i*pi/n)) = (pi/n)/sin(pi/n)
Sector Contour (Fresnel Type): boundary of 0 < arg z < pi/4 with integrand e**(i*z**2) (or e**(-z**2) rotated); arc vanishes by Jordan-type estimate, ray gives e**(i*pi/4)*int_0^inf e**(-t**2) dt
Rectangular Contour (Periodic Kernels): integrand with f(z + 2*pi*i) = c*f(z) (such as e**(a*z)/(1 + e**z)) integrated over the rectangle with sides Im z = 0 and Im z = 2*pi; (1 - c)*int = 2*pi*i * sum Res
Gaussian Shift Contour: integral of e**(-a*z**2) along Im z = c versus the real axis differs by zero (analytic, rectangular contour); gives the Fourier transform of a Gaussian
Joukowski Substitution: x = cos t turns sqrt(1 - x**2) integrals into trigonometric integrals int_(0..pi) over t, then z = e**(i*t) maps to the unit circle
Semicircle with Branch Point for Log Integrals: R real, even, O(1/x**2), no real poles => 2*int_0^inf R(x)*ln(x) dx + i*pi*int_0^inf R(x) dx = 2*pi*i * sum_(Im z_k>0) Res(R(z)*Log(z), z_k) with Log(z) = ln abs(z) + i*arg z, -pi/2 < arg z < 3*pi/2
Dogbone Contour (Slit on [-1, 1]): sqrt(z**2 - 1) analytic on C minus [-1, 1] with boundary values +-i*sqrt(1 - x**2) on the two banks; integrals of f(x)*sqrt(1 - x**2) over [-1, 1] equal half the contour integral around the slit minus residues outside
Indentation Direction: an upper-half-plane indentation (clockwise small semicircle) around a simple real pole contributes -i*pi*Res, so P.V. int = 2*pi*i * sum_(Im>0) Res + i*pi * sum_(real) Res; a lower indentation (counterclockwise) includes the pole with +i*pi*Res and gives the same P.V.
Even Integrands on a Half-Line: for f even, int_0^inf f dx = (1/2) int_(-inf..inf) f dx; for f odd times sin(w*x) use the Fourier-type contour and take the imaginary part
Hankel Loop Representation of Gamma: Gamma(z) = (1/(e**(2*pi*i*z) - 1)) * int_(+inf)^((0+)) e**(-t) * t**(z-1) dt (loop from +inf, circling 0 counterclockwise, back to +inf, arg t from 0 to 2*pi; valid for z not an integer)
Summation Kernel pi*cot(pi*z) Bound: abs(cot(pi*z)) <= coth(pi/2) on the squares with vertices (N + 1/2)*(+-1 +- i), uniformly in N; simple poles at integers with residue 1/pi times pi = 1
Summation Kernel pi/sin(pi*z) Bound: abs(1/sin(pi*z)) is bounded by an absolute constant on the same squares, uniformly in N; residue of pi/sin(pi*z) at z = n is (-1)**n
Indented Contour at a Branch Point: small circle of radius eps at z = 0 contributes O(eps**(Re(a))) for a power kernel z**(a-1) and vanishes when Re(a) > 0
Contour for Integrals with Log and Rational Kernel on R: int_(-inf..inf) ln(x**2 + a**2)/(x**2 + b**2) dx = (2*pi/b) ln(a + b) (a, b > 0), from upper semicircle with branch cuts from i*a upward
Cauchy Principal Value Integrals with Power Kernels: P.V. int_0^inf x**(a-1)/(1 - x) dx = pi*cot(pi*a) (0 < a < 1) via the keyhole with indentations at z = 1
Integrals Around Poles on the Contour (Sokhotski Decomposition): int f(x)/(x - x_0 +- i*eps) dx -> P.V. int f/(x - x_0) dx -+ i*pi*f(x_0) as eps -> 0+
Residue Method for Sums of Type sum f(n): integrate pi*cot(pi*z)*f(z) (or pi/sin(pi*z) for alternating, pi*tan(pi*z) for half-integers) over large circles C_N and show the integral -> 0
Summation Kernel pi*tan(pi*z): residue -1 at z = n + 1/2; sums over half-integers sum f(n + 1/2) = sum_poles Res(pi*tan(pi*z)*f(z))
Summation Kernel pi/cos(pi*z): residue (-1)**(n+1) at z = n + 1/2; alternating sums over half-integers (Leibniz series)
Summation Theorem (Sum over Integers): f meromorphic on C with z*f(z) -> 0 on circles C_N => sum_(n in Z, n not a pole) f(n) = -sum_(poles a of f) Res(pi*cot(pi*z)*f(z), a)
Summation Theorem (Alternating): same hypotheses => sum_(n in Z) (-1)**n * f(n) = -sum_(poles a) Res(pi/sin(pi*z) * f(z), a)
Summation with Poles at Integers: f with poles at integers modifies the formula by using higher-order residues of pi*cot(pi*z)*f(z); principal parts of pi*cot(pi*z) at n give the 1/(z - n) + 0 + ... expansion
Abel-Plana Formula: sum_(n=0..inf) f(n) = int_0^inf f(x) dx + f(0)/2 + i*int_0^inf (f(i*t) - f(-i*t))/(e**(2*pi*t) - 1) dt (f analytic in Re z >= 0 with growth bound)
Abel-Plana for Alternating Sums: sum_(n=0..inf) (-1)**n * f(n) = f(0)/2 + i*int_0^inf (f(i*t) - f(-i*t))/(2*sinh(pi*t)) dt
Euler-Maclaurin via Contours: sum_(n=a..b) f(n) = int_a^b f dx + (f(a) + f(b))/2 + sum_(k=1..m) B_(2k)/(2k)! * (f^(2k-1)(b) - f^(2k-1)(a)) + R_m (remainder expressed with periodized Bernoulli function)
Poisson Summation via Residues: sum_(n in Z) f(n) = sum_(k in Z) f_hat(k) (f_hat(k) = int f(x)*e**(-2*pi*i*k*x) dx), equivalent to residues of pi*cot(pi*z)*f(z) on both half-planes
Contour Integral for Sums over Roots: sum_k g(z_k) over roots of an analytic f inside gamma equals (1/(2*pi*i)) oint g*f'/f dz (argument principle with weights)
Mellin-Barnes Bridge: (1/(2*pi*i)) int_(c-i*inf..c+i*inf) Gamma(s)*x**(-s) ds = e**(-x); closing left sums residues (-1)**n*x**n/n! at s = -n
Gamma Integrals by Residues: int_(-inf..inf) e**(i*w*t)/(cosh t)**s dt = 2**(s-1)*Gamma((s + i*w)/2)*Gamma((s - i*w)/2)/Gamma(s) (s > 0)
Beta Integral by Residues: int_(-inf..inf) e**(a*x)/(1 + e**x)**b dx = B(a, b - a) = Gamma(a)*Gamma(b - a)/Gamma(b) (0 < a < b)
Cauchy-Type Integral Equation Solved by Contours: P.V. int_(-1..1) phi(t)/(t - x) dt = f(x) has inversion phi(x) = -(1/(pi**2*sqrt(1 - x**2))) * P.V. int_(-1..1) sqrt(1 - t**2) f(t)/(t - x) dt + C/sqrt(1 - x**2) (airfoil equation)

Contour Integral Evaluation Catalog Table:

| expression | result and conditions |
|---|---|
| **Trigonometric integrals over [0, 2*pi] (unit-circle substitution)** | |
| int_(0..2*pi) dt/(a + b*cos(t)) (a > abs(b)) | 2*pi/sqrt(a**2 - b**2) |
| int_(0..2*pi) dt/(a + b*sin(t)) (a > abs(b)) | 2*pi/sqrt(a**2 - b**2) |
| int_(0..2*pi) dt/(a + b*cos(t))**2 (a > abs(b)) | 2*pi*a/(a**2 - b**2)**(3/2) |
| int_(0..2*pi) dt/(a + b*cos(t))**3 (a > abs(b)) | pi*(2*a**2 + b**2)/(a**2 - b**2)**(5/2) |
| int_(0..2*pi) cos(n*t)/(a + b*cos(t)) dt (a > abs(b), n >= 0) | (2*pi/sqrt(a**2 - b**2)) * ((sqrt(a**2 - b**2) - a)/b)**n |
| int_(0..2*pi) dt/(1 - 2*p*cos(t) + p**2) (abs(p) < 1) | 2*pi/(1 - p**2) |
| int_(0..2*pi) dt/(1 - 2*p*cos(t) + p**2) (abs(p) > 1) | 2*pi/(p**2 - 1) |
| int_(0..2*pi) cos(n*t)/(1 - 2*p*cos(t) + p**2) dt (abs(p) < 1, n >= 0) | 2*pi*p**n/(1 - p**2) |
| int_(0..2*pi) sin(n*t)*sin(t)/(1 - 2*p*cos(t) + p**2) dt (abs(p) < 1, n >= 1) | pi*(p**(n-1) - p**(n+1))/(1 - p**2) = pi*p**(n-1) |
| int_(0..2*pi) sin(t)**2/(a + b*cos(t)) dt (a > abs(b) > 0) | 2*pi*(a - sqrt(a**2 - b**2))/b**2 |
| int_(0..2*pi) cos(t)/(a + b*cos(t)) dt (a > abs(b) > 0) | (2*pi/b) * (1 - a/sqrt(a**2 - b**2)) |
| int_(0..2*pi) dt/(a + sin(t)**2) (a > 0) | 2*pi/sqrt(a*(a + 1)) |
| int_(0..2*pi) dt/(a**2*cos(t)**2 + b**2*sin(t)**2) (a, b > 0) | 2*pi/(a*b) |
| int_(0..2*pi) cos(t)**(2*n) dt | 2*pi*binom(2*n, n)/4**n = 2*pi*(2*n - 1)!!/(2*n)!! |
| int_(0..2*pi) e**(cos(t)) * cos(sin(t) - n*t) dt (n >= 0 integer) | 2*pi/n! |
| int_(0..2*pi) e**(a*cos(t)) cos(n*t) dt | 2*pi*I_n(a) |
| int_(0..2*pi) ln(a + b*cos(t)) dt (a >= abs(b) > 0) | 2*pi*ln((a + sqrt(a**2 - b**2))/2) |
| int_(0..pi) ln(1 - 2*p*cos(t) + p**2) dt | 0 for abs(p) <= 1; 2*pi*ln(abs(p)) for abs(p) >= 1 |
| int_(0..pi) ln(1 - 2*p*cos(t) + p**2) dt (abs(p) > 1, second case) | 2*pi*ln(abs(p)) |
| int_(0..2*pi) dt/(5 - 4*cos(t)) (a = 5, b = 4) | 2*pi/3 |
| **Rational integrals over the real line (semicircle closed in the upper half-plane)** | |
| int_(-inf..inf) dx/(1 + x**2) | pi |
| int_(-inf..inf) dx/(x**2 + a**2) (a > 0) | pi/a |
| int_(-inf..inf) dx/(1 + x**2)**(n+1) | pi*(2*n)!/(4**n*(n!)**2) = pi*binom(2*n, n)/4**n |
| int_(-inf..inf) dx/(x**2 + a**2)**2 (a > 0) | pi/(2*a**3) |
| int_(-inf..inf) dx/(x**2 + a**2)**3 (a > 0) | 3*pi/(8*a**5) |
| int_(-inf..inf) dx/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0) | pi/(a*b*(a + b)) |
| int_(-inf..inf) x**2 dx/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0) | pi/(a + b) |
| int_(-inf..inf) dx/(1 + x**4) | pi/sqrt(2) |
| int_(-inf..inf) x**2 dx/(1 + x**4) | pi/sqrt(2) |
| int_(-inf..inf) dx/(x**4 + a**4) (a > 0) | pi/(sqrt(2)*a**3) |
| int_(-inf..inf) dx/(1 + x**6) | 2*pi/3 |
| int_(-inf..inf) x**2 dx/(1 + x**6) | pi/3 |
| int_(0..inf) dx/(1 + x**n) (n > 1) | (pi/n)/sin(pi/n) |
| int_(0..inf) dx/(1 + x**2)**n (n >= 1) | (pi/2)*(2*n - 2)!/(2**(2*n - 2)*((n - 1)!)**2) |
| int_(-inf..inf) dx/(x**2 + b*x + c) (b**2 < 4*c) | 2*pi/sqrt(4*c - b**2) |
| int_(-inf..inf) dx/(x**2 - 2*x + 2) | pi (shift x -> x + 1) |
| int_(-inf..inf) dx/(x**4 + x**2 + 1) | pi/sqrt(3) |
| int_(-inf..inf) (x**2 + 1)/(x**4 + 1) dx | pi*sqrt(2) |
| int_(-inf..inf) x**2 dx/(x**2 + 1)**3 | pi/8 |
| int_(-inf..inf) x**2 dx/(x**2 + a**2)**2 (a > 0) | pi/(2*a) |
| **Fourier-type integrals (Jordan lemma) and Laplace-type kernels** | |
| int_(-inf..inf) cos(w*x)/(x**2 + a**2) dx (a > 0) | pi*e**(-a*abs(w))/a |
| int_(-inf..inf) e**(i*w*x)/(x**2 + a**2) dx (a > 0) | pi*e**(-a*abs(w))/a (real and even in w) |
| int_(0..inf) cos(w*x)/(x**2 + a**2) dx (a > 0, w >= 0) | pi*e**(-a*w)/(2*a) |
| int_(-inf..inf) x*sin(w*x)/(x**2 + a**2)**2 dx (a > 0, w > 0) | pi*w*e**(-a*w)/(2*a) |
| int_(-inf..inf) cos(w*x)/(x**2 + a**2)**2 dx (a > 0) | pi*(1 + a*abs(w))*e**(-a*abs(w))/(2*a**3) |
| int_(-inf..inf) cos(w*x)/((x**2 + a**2)*(x**2 + b**2)) dx (a != b, a, b > 0) | (pi/(b**2 - a**2))*(e**(-a*abs(w))/a - e**(-b*abs(w))/b) |
| int_(-inf..inf) cos(w*x)/(x**4 + 1) dx (w real) | (pi/sqrt(2))*e**(-abs(w)/sqrt(2))*(cos(w/sqrt(2)) + sin(abs(w)/sqrt(2))) |
| int_(-inf..inf) x*sin(w*x)/(x**2 + a**2) dx (a > 0, w > 0) | pi*e**(-a*w) (conditionally convergent; Jordan lemma) |
| int_(-inf..inf) e**(i*w*x)/(x - z_0) dx (w > 0, Im(z_0) > 0) | 2*pi*i*e**(i*w*z_0); equals 0 when Im(z_0) < 0 |
| int_(-inf..inf) e**(i*w*x)/(x - x_0 - i*eps) dx (w > 0) | 2*pi*i*e**(i*w*x_0)*e**(-w*eps) (eps > 0), -> 2*pi*i*e**(i*w*x_0) as eps -> 0+ |
| int_(0..inf) sin(x)/(x*(x**2 + a**2)) dx (a > 0) | (pi/(2*a**2))*(1 - e**(-a)) |
| int_(0..inf) (1 - cos(w*x))/x**2 dx (w real) | pi*abs(w)/2 (via PV of e**(i*w*z) - 1)/z**2) |
| int_(-inf..inf) sin(x)**2/x**2 dx | pi (via (1 - e**(2*i*z))/z**2 indented contour) |
| int_(-inf..inf) sin(a*x)*sin(b*x)/x**2 dx (a, b > 0) | pi*min(a, b) |
| int_(-inf..inf) (sin(x)/x)**3 dx | 3*pi/4 |
| int_(-inf..inf) (sin(x)/x)**4 dx | 2*pi/3 |
| **Gaussian, Fresnel, Dirichlet and Frullani-type integrals by contour deformation** | |
| int_(-inf..inf) e**(-a*x**2 + i*b*x) dx (Re(a) > 0) | sqrt(pi/a)*e**(-b**2/(4*a)) (shift x -> x + i*b/(2*a), rectangle contour) |
| int_(0..inf) e**(-x**2)*cos(2*b*x) dx | (sqrt(pi)/2)*e**(-b**2) |
| int_(0..inf) cos(x**2) dx = int_(0..inf) sin(x**2) dx (Fresnel) | sqrt(pi/8) (sector of angle pi/4, integrand e**(i*z**2)) |
| int_(0..inf) cos(a*x**2) dx (a > 0) | (1/2)*sqrt(pi/(2*a)) |
| int_(0..inf) sin(a*x**2) dx (a > 0) | (1/2)*sqrt(pi/(2*a)) |
| int_(-inf..inf) e**(i*a*x**2) dx (a > 0) | sqrt(pi/a)*e**(i*pi/4) |
| int_(0..inf) sin(x)/x dx (Dirichlet) | pi/2 (indented contour for e**(i*z)/z, PV and half-residue) |
| int_(0..inf) sin(a*x)/x dx | (pi/2)*sgn(a) |
| int_(0..inf) x**(a-1)*e**(i*x) dx (0 < a < 1) | Gamma(a)*e**(i*pi*a/2) (rotate to positive imaginary axis) |
| int_(0..inf) x**(a-1)*cos(x) dx (0 < a < 1) | Gamma(a)*cos(pi*a/2) |
| int_(0..inf) x**(a-1)*sin(x) dx (-1 < a < 1) | Gamma(a)*sin(pi*a/2) |
| int_(0..inf) (e**(-a*x) - e**(-b*x))/x dx (a, b > 0, Frullani) | ln(b/a) |
| int_(0..inf) (f(a*x) - f(b*x))/x dx (Frullani, f(0) and f(inf) finite) | (f(0) - f(inf))*ln(b/a) |
| int_(0..inf) (cos(a*x) - cos(b*x))/x dx (a, b > 0) | ln(b/a) |
| int_(0..inf) (e**(-a*x) - cos(b*x))/x dx (a, b > 0) | ln(b/a) |
| int_(0..inf) (e**(-x) - e**(-2*x))/x dx | ln(2) |
| **Branch-cut (keyhole) and logarithmic integrals** | |
| int_(0..inf) x**(a-1)/(1 + x) dx (0 < a < 1) | pi/sin(pi*a) |
| int_(0..inf) x**(a-1)/(x + c) dx (0 < a < 1, c > 0) | pi*c**(a-1)/sin(pi*a) |
| int_(0..inf) x**(a-1)/(1 + x**2) dx (0 < a < 2) | (pi/2)/sin(pi*a/2) |
| int_(0..inf) x**(a-1)/(1 + x**n) dx (0 < a < n) | (pi/n)/sin(pi*a/n) |
| int_(0..inf) x**(a-1)/(1 + x)**b dx (0 < a < b) | B(a, b - a) = Gamma(a)*Gamma(b - a)/Gamma(b) |
| int_(0..inf) x**(a-1)/(x**2 + 2*x*cos(phi) + 1) dx (-pi < phi < pi, 0 < a < 2) | pi*sin((1 - a)*phi)/(sin(phi)*sin(pi*a)) |
| int_(0..inf) x**(a-1)/(1 - x) dx (0 < a < 1, Cauchy PV) | pi*cot(pi*a) |
| int_(0..inf) x**(a-1)/(1 - x**2) dx (0 < a < 2, Cauchy PV) | (pi/2)*cot(pi*a/2) (0 < a < 2) |
| int_(0..inf) x**(a-1)*ln(x)/(1 + x) dx (0 < a < 1) | -pi**2*cos(pi*a)/sin(pi*a)**2 |
| int_(0..inf) ln(x)/(x**2 + a**2) dx (a > 0) | pi*ln(a)/(2*a) |
| int_(0..inf) ln(x)/(x**2 + 1) dx | 0 (x -> 1/x symmetry) |
| int_(0..inf) ln(x)/(x**2 - 1) dx | pi**2/4 |
| int_(0..inf) ln(x)/(x**2 + 1)**2 dx | -pi/4 |
| int_(0..inf) ln(x)/(x**n + 1) dx (n > 1) | -pi**2*cos(pi/n)/(n**2*sin(pi/n)**2) |
| int_(0..inf) ln(x)/(x**2 + x + 1) dx | 0 (symmetry x -> 1/x) |
| int_(0..inf) ln(x)/(1 + x)**2 dx | 0 |
| int_(0..inf) ln(x)**2/(x**2 + 1) dx | pi**3/8 |
| int_(0..inf) ln(x)**2/(x**2 + a**2) dx (a > 0) | (pi/(2*a))*(ln(a)**2 + pi**2/4) |
| int_(0..inf) ln(1 + x**2)/(1 + x**2) dx | pi*ln(2) |
| int_(0..inf) ln(1 + x)/(1 + x**2) dx | pi*ln(2)/4 + G (Catalan) |
| int_(0..inf) ln(x)/(x**3 + 1) dx (check n = 3) | -2*pi**2/27 |
| int_(0..inf) ln(x**2 + a**2)/(x**2 + b**2) dx (a, b > 0) | (pi/b)*ln(a + b) |
| int_(0..inf) x**(a-1)/(e**x - 1) dx (a > 1) | Gamma(a)*zeta(a) (contour: Hankel loop) |
| int_(0..pi/2) ln(sin(t)) dt = int_(0..pi/2) ln(cos(t)) dt | -(pi/2)*ln(2) (from int_(0..2*pi) ln(abs(1 - e**(i*t))) dt = 0) |
| **Hyperbolic kernels and rectangle contours** | |
| int_(-inf..inf) e**(a*x)/(1 + e**x) dx (0 < a < 1) | pi/sin(pi*a) (rectangle height 2*pi*i) |
| int_(-inf..inf) dx/cosh(x) | pi |
| int_(-inf..inf) e**(i*w*x)/cosh(x) dx | pi/cosh(pi*w/2) |
| int_(-inf..inf) cos(w*x)/cosh(pi*x) dx | 1/cosh(w/2) |
| int_(-inf..inf) e**(i*w*x)/cosh(x)**2 dx | pi*w/sinh(pi*w/2) |
| int_(-inf..inf) dx/cosh(x)**2 | 2 |
| int_(0..inf) x/sinh(x) dx | pi**2/4 |
| int_(0..inf) x/(e**x - 1) dx | pi**2/6 = zeta(2) |
| int_(0..inf) x**3/(e**x - 1) dx | pi**4/15 = Gamma(4)*zeta(4) |
| int_(0..inf) x/(e**x + 1) dx | pi**2/12 |
| int_(0..inf) x**2/cosh(x)**2 dx | pi**2/12 |
| int_(-inf..inf) x*e**(a*x)/(1 + e**x) dx (0 < a < 1) | -pi**2*cos(pi*a)/sin(pi*a)**2 |
| **Infinite sums and series by residues (pi*cot and pi*csc kernels)** | |
| sum_(n=-inf..inf) 1/(n**2 + a**2) (a > 0) | (pi/a)*coth(pi*a) |
| sum_(n=1..inf) 1/(n**2 + a**2) (a > 0) | (pi*a*coth(pi*a) - 1)/(2*a**2) |
| sum_(n=-inf..inf) (-1)**n/(n**2 + a**2) (a > 0) | pi/(a*sinh(pi*a)) |
| sum_(n=-inf..inf) 1/(n + a)**2 (a not integer) | pi**2/sin(pi*a)**2 |
| sum_(n=-inf..inf) 1/(n + a) (symmetric limit, a not integer) | pi*cot(pi*a) |
| sum_(n=-inf..inf) (-1)**n/(n + a) (symmetric limit) | pi/sin(pi*a) |
| sum_(n=1..inf) 1/(n**2 - a**2) (a not integer) | 1/(2*a**2) - pi*cot(pi*a)/(2*a) |
| sum_(n=1..inf) (-1)**n/(n**2 - a**2) (a not integer) | 1/(2*a**2) - pi/(2*a*sin(pi*a)) |
| sum_(n=-inf..inf) 1/(n**2 + a**2)**2 (a > 0) | pi*coth(pi*a)/(2*a**3) + pi**2/(2*a**2*sinh(pi*a)**2) |
| sum_(n=1..inf) 1/(n**2*(n**2 + a**2)) (a > 0) | (1/a**2)*(pi**2/6 - (pi*a*coth(pi*a) - 1)/(2*a**2)) |
| sum_(n=-inf..inf) 1/(n**2 + n + 1) | (2*pi/sqrt(3))*tanh(pi*sqrt(3)/2) |
| sum_(n=-inf..inf) 1/((n + a)**2 + b**2) (b > 0) | (pi/b)*sinh(2*pi*b)/(cosh(2*pi*b) - cos(2*pi*a)) |
| sum_(n=1..inf) 1/n**2 = zeta(2) | pi**2/6 |
| sum_(n=1..inf) 1/n**4 = zeta(4) | pi**4/90 |
| sum_(n=1..inf) 1/n**6 = zeta(6) | pi**6/945 |
| sum_(n=1..inf) 1/n**8 = zeta(8) | pi**8/9450 |
| sum_(n=1..inf) 1/n**10 = zeta(10) | pi**10/93555 |
| sum_(n=1..inf) 1/n**12 = zeta(12) | 691*pi**12/638512875 |
| zeta(2*k) in closed form (k >= 1) | (-1)**(k+1)*B_(2k)*(2*pi)**(2*k)/(2*(2*k)!) (residue of pi*cot(pi*z)/z**(2k) at 0 equals -2*zeta(2k)) |
| sum_(n=1..inf) (-1)**(n+1)/n**2 = eta(2) | pi**2/12 |
| sum_(n=1..inf) (-1)**(n+1)/n**4 = eta(4) | 7*pi**4/720 |
| sum_(n=1..inf) 1/(2*n - 1)**2 | pi**2/8 |
| sum_(n=1..inf) 1/(2*n - 1)**4 | pi**4/96 |
| sum_(n=0..inf) (-1)**n/(2*n + 1) (Leibniz) | pi/4 (residue of pi*sec... kernel pi/cos(pi*z)/(2*z+1)) |
| sum_(n=0..inf) (-1)**n/(2*n + 1)**3 | pi**3/32 |
| sum_(n=0..inf) (-1)**n/(2*n + 1)**5 | 5*pi**5/1536 |
| sum_(n=-inf..inf) 1/(n**2 + a**2) with a -> 0 on n != 0 | sum_(n >= 1) 1/n**2 = pi**2/6 (limit of (pi*a*coth(pi*a) - 1)/(2*a**2)) |
| sum_(n=1..inf) 1/(n**2 + 1) | (pi*coth(pi) - 1)/2 = 1.0766740474... |
| sum_(n=1..inf) 1/(n*(n + 1)) | 1 (telescoping; residues of pi*cot(pi*z)/(z*(z+1))) |
| sum_(n=1..inf) (-1)**n/(n**2 - a**2) (a not integer) | 1/(2*a**2) - pi/(2*a*sin(pi*a)) |
| sum_(n=1..inf) 1/(n**2 + a**2)**2 (a > 0) | (1/2)*(pi*coth(pi*a)/(2*a**3) + pi**2/(2*a**2*sinh(pi*a)**2) - 1/a**4) |
| sum_(n=-inf..inf) 1/((n**2 + a**2)*(n**2 + b**2)) (a != b, a, b > 0) | (1/(b**2 - a**2))*(pi*coth(pi*a)/a - pi*coth(pi*b)/b) |
| sum_(n=-inf..inf) (-1)**n/(n + a)**2 | pi**2*cos(pi*a)/sin(pi*a)**2 |
| sum_(n=-inf..inf) 1/(n + a)**3 (symmetric) | pi**3*cos(pi*a)/sin(pi*a)**3 |
| pi*cot(pi*z) (Mittag-Leffler partial fractions) | 1/z + sum_(n=1..inf) 2*z/(z**2 - n**2) (z not an integer) |
| sum_(n=1..inf) cos(n*t)/(n**2 + a**2) (0 <= t <= 2*pi) | (pi/(2*a))*cosh(a*(pi - t))/sinh(pi*a) - 1/(2*a**2) |

==================== TRANSFORMS BY RESIDUES, PRINCIPAL VALUES, HILBERT TRANSFORM, KRAMERS-KRONIG, SOKHOTSKI-PLEMELJ AND PERRON ====================

Bromwich Inversion Integral: f(t) = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) F(s)*e**(s*t) ds with c right of all singularities; close left for t > 0 (sum of residues) and right for t < 0 (zero for causal F)
Bromwich Closing Condition: F(s) -> 0 uniformly on the left arcs (Jordan-type, e**(s*t) bounded by e**(c*t) there) so the arc integral vanishes for t > 0; for e**(-s*T)*F(s) close left only when t > T
Laplace Inversion with Branch Cut: F(s) = s**(-a) (a > 0) has a branch point at 0; deform the Bromwich line into a Hankel loop around the negative real axis to get L^(-1){s**(-a)}(t) = t**(a-1)/Gamma(a), in particular 1/sqrt(pi*t) for a = 1/2
Laplace Inversion with Infinitely Many Poles: periodic structure of poles gives Fourier-series type answers (sum_k Res(F(s)*e**(s*t), s_k) converges conditionally; use symmetric partial sums)
Inverse Z-Transform by Residues: x[n] = (1/(2*pi*i)) oint X(z)*z**(n-1) dz over a circle in the ROC = sum of residues of X(z)*z**(n-1) inside; for n < 0 poles at z = 0 contribute
Inverse Z-Transform (Anti-Causal Case): ROC abs(z) < r: x[n] = -sum of residues of X(z)*z**(n-1) outside the circle (including infinity)
Inverse Fourier Transform by Residues: f(x) = (1/(2*pi)) int F(w)*e**(i*w*x) dw = i * sum_(Im(w_k)>0) Res(F(w)*e**(i*w*x)) for x > 0 and -i * sum_(Im<0) Res for x < 0 (Jordan lemma)
Fourier Transform of a Rational Function: int_(-inf..inf) P(x)/Q(x) * e**(-i*w*x) dx with deg Q >= deg P + 1: close in the lower half-plane for w > 0 (factor -2*pi*i) and in the upper half-plane for w < 0
Fourier Transform of the Lorentzian: int_(-inf..inf) e**(-i*w*x)/(x**2 + a**2) dx = pi*e**(-a*abs(w))/a (a > 0): two-sided exponential decays in w
Fourier Transform of the Poisson Kernel: int_(-inf..inf) (a/(pi*(x**2 + a**2))) * e**(-i*w*x) dx = e**(-a*abs(w)) (characteristic function of the Cauchy distribution)
Laplace Transform of sin(t)/t: int_0^inf e**(-s*t)*sin(t)/t dt = arctan(1/s) (s > 0), equal to pi/2 - arctan(s)
Hilbert Transform Definition: (H f)(y) = (1/pi) P.V. int_(-inf..inf) f(x)/(y - x) dx; Fourier multiplier -i*sgn(w) (convention f_hat(w) = int f*e**(-i*w*x) dx), H**2 = -I, H unitary on L**2(R)
Hilbert Transform by Residues: f = Re(F) with F analytic in the upper half-plane and decaying => H f = Im F (analytic signal f + i*H f extends holomorphically to Im z > 0)
Analytic Signal: f_a = f + i*H f has Fourier spectrum 2*f_hat(w) for w > 0 and 0 for w < 0 (positive-frequency part), the basis of instantaneous amplitude and phase
Hilbert Transform of Boundary Values: u + i*v holomorphic in the upper half-plane, bounded and decaying => v = H u and u = -H v + constant (Schwarz-Poisson relations)
Plemelj Formulae (Cauchy Integral): F(z) = (1/(2*pi*i)) int_Gamma phi(t)/(t - z) dt with phi Holder on a smooth arc => F^+(t_0) - F^-(t_0) = phi(t_0), F^+(t_0) + F^-(t_0) = (1/(pi*i)) P.V. int_Gamma phi(t)/(t - t_0) dt (+ = left side of oriented Gamma)
Sokhotski-Plemelj Distribution Identity: 1/(x - x_0 +- i*0) = P.V. 1/(x - x_0) -+ i*pi*delta(x - x_0) as distributions on R
Sokhotski-Plemelj for Fourier: int_0^inf e**(i*w*x) dx = pi*delta(w) + i*P.V.(1/w) (Fourier transform of the Heaviside function H(x))
Plemelj-Privalov Theorem: phi in C**(0, alpha) (Holder, 0 < alpha < 1) on a smooth contour => Cauchy integral F^+ and F^- are in C**(0, alpha) up to the contour and the singular integral operator S phi = (1/(pi*i)) P.V. int phi/(t - t_0) dt maps C**(0, alpha) to itself
Plemelj-Privalov Endpoint Case: for alpha = 1 (Lipschitz) the Cauchy integral is only Holder of every order below 1 (logarithmic loss); for L**p, 1 < p < inf, the Cauchy singular operator is bounded (M. Riesz)
Singular Integral Operator Involution: for S phi(t_0) = (1/(pi*i)) P.V. int_Gamma phi(t)/(t - t_0) dt on a smooth closed contour and Holder phi, S**2 = I (Plemelj formulas applied twice); the Poincare-Bertrand formula gives the order exchange of two P.V. integrals
Riemann-Hilbert Problem (Scalar, Additive): F^+(t) - F^-(t) = g(t) on Gamma with F -> 0 at infinity has the unique solution F(z) = (1/(2*pi*i)) int g(t)/(t - z) dt
Riemann-Hilbert Problem (Scalar, Multiplicative): F^+ = G*F^- on a closed contour with G Holder, nonvanishing and of winding number 0, F -> 1 at infinity, has the solution F(z) = exp((1/(2*pi*i)) int ln G(t)/(t - z) dt) (Plemelj: the exponent jumps by ln G)
Wiener-Hopf Factorization: K(w) = K^+(w)*K^-(w) with K^+ analytic and nonvanishing in Im w > 0, K^- in Im w < 0, obtained from ln K = (ln K)^+ + (ln K)^- by Cauchy integrals (Liouville then closes the argument)
Kramers-Kronig Relations: chi analytic in Im w > 0 and decaying: Re chi(w) = (1/pi) P.V. int Im chi(w')/(w' - w) dw', Im chi(w) = -(1/pi) P.V. int Re chi(w')/(w' - w) dw' (causality of the response, e**(-i*w*t) convention)
Kramers-Kronig on the Half-Line: for real response (chi(-w) = conj(chi(w))): Re chi(w) = (2/pi) P.V. int_0^inf w'*Im chi(w')/(w'**2 - w**2) dw', Im chi(w) = -(2*w/pi) P.V. int_0^inf Re chi(w')/(w'**2 - w**2) dw'
Kramers-Kronig for the Refractive Index: n(w) - 1 = (c/pi) P.V. int_0^inf alpha(w')/(w'**2 - w**2) dw' (alpha = absorption coefficient)
Dispersion Relation with One Subtraction: Re chi(w) = Re chi(w_0) + ((w - w_0)/pi) P.V. int Im chi(w')/((w' - w)*(w' - w_0)) dw' (improves convergence when chi does not decay)
Sum Rule (High-Frequency Limit): chi(w) ~ -A/w**2 as w -> inf implies int_0^inf w'*Im chi(w') dw' = pi*A/2 (f-sum rule type, from the Kramers-Kronig integral at large w)
Titchmarsh Theorem: for f in L**2(R) the following are equivalent: (a) f_hat(w) = 0 for w < 0; (b) f is the boundary value of a function in the Hardy class H**2 of the upper half-plane; (c) f and its Hilbert transform satisfy H f = -i f (or the Kramers-Kronig pair)
Paley-Wiener Theorem (Fourier Support): f in L**2 has f_hat supported in [-a, a] iff f extends to an entire function of exponential type a with L**2 restriction to R; f_hat supported in [0, inf) iff f extends to H**2 of the upper half-plane
Poisson Integral Formula: u(x + i*y) = (1/pi) int y*f(t)/((x - t)**2 + y**2) dt harmonic extension of f to Im z > 0 (real part of Cauchy-type integral); for the unit disk u(r*e**(i*theta)) = (1/(2*pi)) int (1 - r**2)/(1 - 2*r*cos(theta - phi) + r**2) f(phi) dphi
Schwarz Integral Formula: F(z) = (1/(2*pi*i)) int_0^(2*pi) ((e**(i*phi) + z)/(e**(i*phi) - z)) * u(phi) dphi + i*c holomorphic in the disk with Re F = u on the boundary
Conjugate Function on the Circle: v(theta) = (1/(2*pi)) P.V. int u(phi)*cot((theta - phi)/2) dphi; for u = cos(n*theta) the conjugate is sin(n*theta)
Perron's Formula: sum_(n<=x) a_n = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) A(s)*x**s/s ds (A(s) = sum a_n*n**(-s), c > abscissa of absolute convergence, x not an integer; weight a_x/2 at integers); residues at poles of A(s)*x**s/s give main terms
Perron Formula for the Summatory Function of Primes: psi(x) = sum_(n<=x) Lambda(n) = x - sum_rho x**rho/rho - ln(2*pi) - (1/2)*ln(1 - x**(-2)) (explicit formula, residues of -zeta'/zeta(s)*x**s/s)
Perron Formula for the Divisor Function: sum_(n<=x) d(n) = x*ln(x) + (2*gamma_E - 1)*x + Delta(x) with Delta(x) = O(x**(1/3)) (double pole of zeta(s)**2*x**s/s at s = 1)
Prime Number Theorem via Residues: psi(x) ~ x (hence pi(x) ~ x/ln(x)) follows from the simple pole of zeta(s) at s = 1 (main term x in Perron's formula) and zeta(1 + i*t) != 0 for real t (Wiener-Ikehara or contour shifting)
Wiener-Ikehara Tauberian Theorem: if A(s) = int_1^inf f(x) x**(-s-1) dx with f nondecreasing and A(s) - c/(s - 1) extends continuously to Re s >= 1, then f(x) ~ c*x
Hardy-Littlewood Circle Method: coefficients a_n = (1/(2*pi*i)) oint F(z)/z**(n+1) dz split into major arcs near rational points e**(2*pi*i*h/k) where residue-like singular behavior dominates (Hardy-Ramanujan p(n) ~ e**(pi*sqrt(2*n/3))/(4*n*sqrt(3)))
Rademacher Series for Partitions: p(n) = (1/(pi*sqrt(2))) sum_(k>=1) A_k(n)*sqrt(k) d/dn [ sinh((pi/k)*sqrt((2/3)*(n - 1/24)))/sqrt(n - 1/24) ] (circle method with exact residue-type contributions)

Hilbert and Dispersion Pairs Table:

| function f(x) | Hilbert transform (H f)(y) = (1/pi) P.V. int f(x)/(y - x) dx |
|---|---|
| **Hilbert transform pairs** | |
| cos(x) | sin(y) |
| sin(x) | -cos(y) |
| e**(i*x) | -i*e**(i*y) (positive frequency is multiplied by -i) |
| 1/(1 + x**2) | y/(1 + y**2) |
| x/(1 + x**2) | -1/(1 + y**2) |
| a/(x**2 + a**2) (a > 0) | y/(y**2 + a**2) |
| x/(x**2 + a**2) (a > 0) | -a/(y**2 + a**2) |
| sin(x)/x | (1 - cos(y))/y |
| delta(x) | 1/(pi*y) |
| 1/x (P.V.) | -pi*delta(y) |
| constant | 0 |
| rect: 1 for abs(x) < 1, else 0 | (1/pi)*ln(abs((y + 1)/(y - 1))) |
| e**(-x**2) | (2/sqrt(pi)) * D(y) with D the Dawson function e**(-y**2)*int_0^y e**(t**2) dt |
| **Dispersion relation pairs (Kramers-Kronig, e**(-i*w*t) convention)** | |
| chi(w) = 1/(w_0**2 - w**2 - i*gamma*w) (damped oscillator) | analytic in Im w > 0 (poles at w = -i*gamma/2 +- sqrt(w_0**2 - gamma**2/4)), so Re chi and Im chi satisfy the K-K pair |
| chi(w) = 1/(w_0 - w - i*gamma) (Lorentz line) | Im chi = gamma/((w_0 - w)**2 + gamma**2) and Re chi = (w_0 - w)/((w_0 - w)**2 + gamma**2) form a Hilbert pair |
| Drude conductivity sigma(w) = sigma_0/(1 - i*w*tau) | Re sigma = sigma_0/(1 + w**2*tau**2), Im sigma = sigma_0*w*tau/(1 + w**2*tau**2); K-K holds, with int_(-inf..inf) Re sigma dw = pi*sigma_0/tau |
| Debye relaxation epsilon(w) = epsilon_inf + (epsilon_s - epsilon_inf)/(1 - i*w*tau) | K-K pair between epsilon'(w) and epsilon''(w) = (epsilon_s - epsilon_inf)*w*tau/(1 + w**2*tau**2) |
| Fourier transform of a causal function chi(t) = H(t)*e**(-gamma*t)*sin(w_0*t)/w_0 | 1/((w_0**2 + gamma**2) - w**2 - 2*i*gamma*w) with poles at w = -i*gamma +- w_0 (analytic in Im w > -gamma, e**(i*w*t) convention) |

==================== RIEMANN SURFACES, ABELIAN DIFFERENTIALS AND MULTIVARIABLE RESIDUES ====================

Residue of a Meromorphic 1-Form: Res_p(omega) = (1/(2*pi*i)) oint_(small loop around p) omega, independent of the local coordinate (f(z) dz transforms with the Jacobian)
Residue Theorem on a Compact Riemann Surface (Detailed): M compact, omega meromorphic 1-form => sum_(p in M) Res_p(omega) = 0 (Stokes on M minus small disks)
No Single Simple Pole for a Differential: no meromorphic 1-form on a compact Riemann surface has exactly one simple pole and no other poles (the residue sum would be nonzero)
Meromorphic Function with One Simple Pole: exists iff the surface has genus 0 (degree-one map to the sphere); on genus g >= 1 a function with a single pole has order >= 2 (Weierstrass gap sequence)
Degree of Divisor of a Function: for meromorphic f != 0 on compact M, deg(div f) = sum_p ord_p(f) = 0 (number of zeros equals number of poles; argument principle on M)
Residues of the Logarithmic Differential: Res_p(df/f) = ord_p(f), so sum_p ord_p(f) = 0 follows from the residue theorem
Degree of the Canonical Divisor: a meromorphic 1-form has deg(div omega) = 2*g - 2 (g = genus); the sphere has -2, the torus 0
Riemann-Roch Theorem: l(D) - l(K - D) = deg(D) - g + 1, with l(D) = dim of meromorphic functions f with div f + D >= 0 and K the canonical divisor
Serre Duality (Residue Pairing): H**1(M, O(D)) and H**0(M, Omega(-D)) are dual under (class of (f_p), omega) -> sum_p Res_p(f_p * omega) (adelic or principal-part representation)
Abelian Differentials of the First Kind: holomorphic 1-forms; dimension g; on the torus C/(Z + tau*Z) the form dz
Abelian Differentials of the Second Kind: meromorphic 1-forms with all residues zero (principal parts have no 1/z terms); example wp(z) dz
Abelian Differentials of the Third Kind: meromorphic 1-forms with simple poles and nonzero residues; omega_(P,Q) has residues +1 at P and -1 at Q and zero a-periods (normalized)
Riemann Bilinear Relations (Holomorphic): for closed 1-forms omega, eta on a genus g surface with canonical homology basis (a_i, b_i), int_M omega ^ eta = sum_i (int_(a_i) omega * int_(b_i) eta - int_(b_i) omega * int_(a_i) eta)
Riemann Bilinear Relation (Second Kind): holomorphic omega, second-kind eta, f local primitive of omega: sum_i (A_i(omega) B_i(eta) - B_i(omega) A_i(eta)) = 2*pi*i * sum_p Res_p(f * eta)
Period Matrix Positivity: normalized holomorphic forms with a-periods delta_ij have symmetric b-period matrix tau with Im tau positive definite (Riemann bilinear relations applied to omega ^ conj(omega))
Abel's Theorem: divisor D on a compact surface is principal iff deg D = 0 and its Abel-Jacobi image sum_i int_(P_0)^(P_i) omega_k = 0 in the Jacobian C**g / (Z**g + tau*Z**g)
Residue Theorem for Elliptic Functions: sum of residues of an elliptic function over a period parallelogram is zero; order >= 2; sum of zeros minus sum of poles is a lattice point (Abel)
Weierstrass Curve: (wp')**2 = 4*wp**3 - g_2*wp - g_3 and (x, y) = (wp(z), wp'(z)) uniformizes y**2 = 4*x**3 - g_2*x - g_3; dx/y = dz holomorphic of the first kind
Hyperelliptic Differentials: y**2 = P(x), deg P = 2g + 1 or 2g + 2 square-free: holomorphic differentials x**k dx/y, k = 0, ..., g - 1; x**k dx/y for k >= g have poles at infinity
Residue at Infinity for Algebraic Functions: Res_inf (R(x, y) dx) computed in the local parameter t at the point(s) over x = inf (t = 1/x unramified, t = x**(-1/2) at a branch point)
Residue Theorem for Algebraic Function Integrals: sum over all points of the Riemann surface of R(x, sqrt(P(x))) dx of residues vanishes; for P of degree 2 this reduces to rational parametrizations
Branched Cover Residue Formula (Trace): for a finite holomorphic map pi: M -> N of degree d and 1-form omega on M, Res_q(trace(omega)) = sum_(p in pi**(-1)(q)) Res_p(omega) (residues are compatible with traces)
Poincare-Lelong Equation: (i/pi) partial partial-bar ln abs(f) = sum_a m_a*delta_a in C for meromorphic f (delta_a Dirac mass, m_a = order); residues of f'/f are the point masses
Grothendieck Residue (Definition): for f = (f_1, ..., f_n) with isolated common zero 0, Res_0 [g dz_1 ^ ... ^ dz_n / (f_1 ... f_n)] = (1/(2*pi*i)**n) int_Gamma g dz_1 ^ ... ^ dz_n/(f_1 ... f_n), Gamma = {abs(f_j) = eps_j} oriented by d(arg f_1) ^ ... ^ d(arg f_n) >= 0
Grothendieck Residue (Simple Zero): if the Jacobian J(0) = det(df_i/dz_j)(0) != 0 then Res_0 [g dz/(f_1 ... f_n)] = g(0)/J(0)
Grothendieck Residue (Monomial Case): Res_0 [g dz_1 ^ ... ^ dz_n / (z_1**(a_1) ... z_n**(a_n))] = coefficient of z_1**(a_1 - 1) ... z_n**(a_n - 1) in g
Grothendieck Transformation Law: if g_i = sum_j A_ij*f_j with A holomorphic matrix, then Res_0 [h*det(A) dz/(g_1 ... g_n)] = Res_0 [h dz/(f_1 ... f_n)]
Local Duality (Residue Pairing): the pairing (g, h) -> Res_0 [g*h dz/(f_1 ... f_n)] on the local algebra O_0/(f_1, ..., f_n) is nondegenerate (Gorenstein duality)
Jacobian Residue Equals Local Multiplicity: Res_0 [ J(z) dz/(f_1 ... f_n) ] = dim_C O_0/(f_1, ..., f_n) = local degree of f at 0
Euler-Jacobi Formula: f_1, ..., f_n polynomials of degrees d_i with no common zero at infinity, g polynomial of degree <= sum(d_i - 1) - 1 => sum over common zeros P of Res_P[g dz/(f_1 ... f_n)] = 0 (sum of g(P)/J(P) for simple zeros)
Global Residue Theorem (Griffiths-Harris): for compact complex manifold X, sections f_i of line bundles with isolated common zeros and appropriate degree conditions, the sum of local Grothendieck residues equals an intersection-theoretic number
Poincare Residue (Hypersurface): omega = g dz_1 ^ ... ^ dz_n/h with {h = 0} smooth and partial h/partial z_1 != 0: Res_(h=0) omega = g dz_2 ^ ... ^ dz_n/(partial h/partial z_1) restricted to {h = 0} (up to an orientation sign convention)
Leray Residue Form: omega = (dh/h) ^ psi + theta with psi, theta holomorphic near the hypersurface => Res omega = psi restricted to {h = 0}, and oint_(tube over cycle gamma) omega = 2*pi*i * int_gamma Res omega
Leray Residue Theorem: the tube map tau: H_(k)(Z) -> H_(k+1)(X minus Z) gives int_(tau(gamma)) omega = 2*pi*i * int_gamma Res omega
Logarithmic Forms and Residue Sequence: 0 -> Omega**p_X -> Omega**p_X(log D) -> Omega**(p-1)_D -> 0 is exact for a smooth divisor D (residue map = Poincare residue)
Normal Crossings Residue: Res of (dz_1/z_1) ^ (dz_2/z_2) along {z_1 = z_2 = 0} equals 1 (iterated residue, order of iteration matters up to sign)
Iterated Residues: Res_(z_1=0) Res_(z_2=0) depends on the order when the polar divisor is not normal crossing; for F = 1/(z_1*(z_1 - z_2)) the order (z_1 first, then z_2) gives -1 while (z_2 first, then z_1) gives 0
Multidimensional Cauchy Integral Formula (Polydisc): f holomorphic on a neighborhood of the closed polydisc, f(z) = (1/(2*pi*i)**n) int_(torus) f(w)/((w_1 - z_1) ... (w_n - z_n)) dw
Bochner-Martinelli Kernel: f(z) = int_(boundary of D) f(w) K(w, z) for holomorphic f on D in C**n, K(w, z) = (n-1)!/(2*pi*i)**n * sum_j (-1)**(j-1) (conj(w_j) - conj(z_j)) d(conj w) ^ dw / abs(w - z)**(2n)
Coleff-Herrera Residue Current: Res[1/(f_1 ... f_n)] = lim of the integral of phi * partial-bar(1/f_1) ^ ... ^ partial-bar(1/f_n) over a admissible tube, equals Grothendieck residue on test forms
Residue Calculus for Integrals over Tubes: int_(abs(z_1)=r_1, ..., abs(z_n)=r_n) F dz = (2*pi*i)**n * (coefficient extraction): [z_1**(-1) ... z_n**(-1)] of the Laurent expansion in the Reinhardt annulus
Diagonal of a Rational Generating Function: for F(x, y) = sum f_(m,n) x**m y**n, sum_n f_(n,n) z**n = (1/(2*pi*i)) oint F(t, z/t) dt/t = sum of residues of F(t, z/t)/t at the poles t(z) with t(z) -> 0 as z -> 0 (algebraic function of z, MacMahon constant-term method)
Coefficients of Rational Generating Functions: for n large enough that P(x)/(Q(x)*x**(n+1)) = O(x**(-2)) at infinity, [x**n] P(x)/Q(x) = -sum_(poles a != 0 of Q) Res(P(x)/(Q(x)*x**(n+1)), a) (total of all residues, including 0 and infinity, vanishes)

==================== ASYMPTOTICS: LAPLACE, WATSON, STATIONARY PHASE, STEEPEST DESCENT, STOKES PHENOMENON AND SINGULARITY ANALYSIS ====================

Laplace's Method (Interior Maximum): integral(a..b) g(x)*e**(lambda*phi(x)) dx ~ g(x_0)*e**(lambda*phi(x_0))*sqrt(2*pi/(lambda*abs(phi''(x_0)))) as lambda -> +inf (phi has a unique interior maximum at x_0, phi''(x_0) < 0, g(x_0) != 0)
Laplace's Method (Endpoint Maximum): maximum at x = a with phi'(a) < 0 => integral(a..b) g*e**(lambda*phi) dx ~ g(a)*e**(lambda*phi(a))/(lambda*abs(phi'(a))); if phi'(a) = 0 then half of the interior Gaussian value
Watson's Lemma: f(t) = sum_(n>=0) a_n*t**((n + beta)/alpha - 1) near 0 (alpha, beta > 0), f of at most exponential growth => integral(0..inf) f(t)*e**(-lambda*t) dt ~ sum_n a_n*Gamma((n + beta)/alpha)/lambda**((n + beta)/alpha) as lambda -> inf
Watson's Lemma (Integer Case): f(t) ~ sum a_n*t**(n + b) (b > -1) => int_0^inf f(t) e**(-s*t) dt ~ sum a_n * Gamma(n + b + 1)/s**(n + b + 1) as s -> +inf
Method of Stationary Phase (Interior): int g(x)*e**(i*lambda*phi(x)) dx ~ g(x_0)*sqrt(2*pi/(lambda*abs(phi''(x_0))))*e**(i*lambda*phi(x_0) + i*(pi/4)*sgn(phi''(x_0))) at a nondegenerate stationary point
Method of Stationary Phase (Endpoint): without interior stationary points int_a^b g(x)*e**(i*lambda*phi(x)) dx ~ [g(x)*e**(i*lambda*phi(x))/(i*lambda*phi'(x))] evaluated from a to b (leading term, phi' != 0 at the endpoints)
Kelvin's Method of Stationary Phase Application: group velocity d w/d k arises as the stationary point of k*x - w(k)*t (waves at x/t = w'(k))
Method of Steepest Descent: for int_C g(z)*e**(lambda*f(z)) dz deform C through saddles f'(z_0) = 0 along paths of constant Im f, leading term sqrt(2*pi/(-lambda*f''(z_0)))*g(z_0)*e**(lambda*f(z_0)) with the branch of sqrt chosen by the direction of the path
Saddle Point Direction: the steepest descent direction at z_0 is arg(z - z_0) = (pi - arg f''(z_0))/2 (mod pi); the two directions are opposite
Lefschetz Thimble Decomposition: integration cycle = sum n_k*J_k over steepest descent cycles J_k of saddles z_k (Picard-Lefschetz, multiplicities n_k from intersections with ascent cycles)
Higher-Order Saddle Point Terms: int g*e**(lambda*f) dz ~ e**(lambda*f(z_0))*sqrt(2*pi/(-lambda*f''(z_0)))*(g(z_0) + c_1/lambda + c_2/lambda**2 + ...) with c_k polynomial in the Taylor coefficients of f and g at z_0 divided by powers of f''(z_0)
Coalescing Saddles (Airy Case): two saddles with f(z) ~ -z**3/3 + t*z merge at t = 0 and the uniform approximation is an Airy function Ai(lambda**(2/3)*t)
Stokes Phenomenon: coefficient of a subdominant exponential in an asymptotic expansion jumps across a Stokes line (maximal dominance of the other exponential); smoothed by the error function with the Berry transition (Stokes multiplier switches on like (1/2)*(1 + erf(...)))
Airy Function Contour Representation: Ai(z) = (1/(2*pi*i)) int_(inf*e**(-i*pi/3))^(inf*e**(i*pi/3)) e**(t**3/3 - z*t) dt, also Ai(x) = (1/pi) int_0^inf cos(t**3/3 + x*t) dt
Airy Asymptotics (Positive Axis): Ai(x) ~ e**(-zeta)/(2*sqrt(pi)*x**(1/4)) * sum_(k>=0) (-1)**k*u_k/zeta**k, Bi(x) ~ e**(zeta)/(sqrt(pi)*x**(1/4)) * sum u_k/zeta**k as x -> +inf, zeta = (2/3)*x**(3/2), u_0 = 1, u_1 = 5/72
Airy Asymptotics (Negative Axis): Ai(-x) ~ (1/(sqrt(pi)*x**(1/4))) * sin(zeta + pi/4), Bi(-x) ~ (1/(sqrt(pi)*x**(1/4))) * cos(zeta + pi/4) as x -> +inf, zeta = (2/3)*x**(3/2)
Airy Stokes Lines: the expansion of Ai(z) in abs(arg z) < pi has Stokes lines at arg z = +-2*pi/3 (where the exponentially small e**(+zeta) switches on) and anti-Stokes lines at arg z = +-pi/3 (where the two exponentials have equal size)
Stirling Series (Binet Form): ln Gamma(z) ~ (z - 1/2)*ln z - z + (1/2)*ln(2*pi) + sum_(k>=1) B_(2k)/(2*k*(2*k - 1)*z**(2*k-1)) as abs(z) -> inf in abs(arg z) < pi
Stirling Series for Factorials: n! ~ sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12*n) + 1/(288*n**2) - 139/(51840*n**3) - ...)
Hankel Contour Method for Coefficients: [z**n] f(z) = (1/(2*pi*i)) int_H f(z) z**(-n-1) dz with H wrapping the dominant singularity; with f(z) = (1 - z/rho)**(-alpha) gives rho**(-n) n**(alpha-1)/Gamma(alpha)
Darboux's Method: f(z) = (1 - z)**(-alpha)*g(z) with g analytic in a larger disk => [z**n] f ~ n**(alpha-1)/Gamma(alpha) * g(1) (1 + O(1/n)) for alpha not in {0, -1, -2, ...}
Flajolet-Odlyzko Transfer Theorem: f(z) analytic in a Delta-domain at rho and f(z) = O(abs(1 - z/rho)**(-alpha) (ln(1/(1 - z/rho)))**beta) => [z**n] f(z) = O(rho**(-n)*n**(alpha-1)*(ln n)**beta); same with ~ for asymptotic equivalents
Singularity Analysis (Square-Root Type): [z**n] (1 - z)**(1/2) ~ -n**(-3/2)/(2*sqrt(pi)), [z**n] (1 - z)**(-1/2) ~ n**(-1/2)/sqrt(pi)
Singularity Analysis (Logarithmic): [z**n] ln(1/(1 - z)) = 1/n exactly; [z**n] (1 - z)**(-1) ln(1/(1 - z)) = H_n ~ ln(n) + gamma_E
Saddle-Point Method for Coefficients: [z**n] f(z) = (1/(2*pi*i)) oint f(z) z**(-n-1) dz ~ f(r)/(r**n*sqrt(2*pi*B(r))) with r the saddle (r*f'(r)/f(r) = n) and B(r) the variance parameter (admissible functions of Hayman)
Hayman Admissibility Example: f(z) = e**z has saddle r = n, B = n and [z**n] e**z = 1/n! ~ e**n/(n**n*sqrt(2*pi*n)) (Stirling)
Perron-Type Evaluation of Harmonic Sums: sum_(k>=0) a_k*f(k*x) as x -> 0 via Mellin transform and residues of F(s)*A(s)*x**(-s) (poles of F(s) and of the Dirichlet series A(s))
Uniform Asymptotics (Bessel Large Order): J_nu(nu*z) ~ e**(nu*(sqrt(1 - z**2) - ln((1 + sqrt(1 - z**2))/z)))/sqrt(2*pi*nu*sqrt(1 - z**2)) for 0 < z < 1 (Debye), via saddle of the Sommerfeld integral
Bessel Large-Argument Asymptotics: J_nu(x) ~ sqrt(2/(pi*x))*cos(x - nu*pi/2 - pi/4), Y_nu(x) ~ sqrt(2/(pi*x))*sin(x - nu*pi/2 - pi/4), H_nu^(1)(x) ~ sqrt(2/(pi*x))*e**(i*(x - nu*pi/2 - pi/4)) as x -> +inf
Modified Bessel Large-Argument Asymptotics: I_nu(x) ~ e**x/sqrt(2*pi*x)*(1 - (4*nu**2 - 1)/(8*x) + ...), K_nu(x) ~ sqrt(pi/(2*x))*e**(-x)*(1 + (4*nu**2 - 1)/(8*x) + ...) as x -> +inf
Legendre Large-Degree Asymptotics (Laplace-Heine): P_n(cos(theta)) ~ sqrt(2/(pi*n*sin(theta)))*cos((n + 1/2)*theta - pi/4) as n -> inf, 0 < theta < pi (steepest descent on Laplace's integral)

Asymptotic Methods Table:

| function / integral | asymptotic result and conditions |
|---|---|
| **Laplace and Watson type integrals** | |
| int_0^inf e**(-lambda*t)/(1 + t) dt | 1/lambda - 1/lambda**2 + 2!/lambda**3 - 3!/lambda**4 + ... (lambda -> +inf, Watson) |
| E_1(x) = int_x^inf e**(-t)/t dt | (e**(-x)/x)*(1 - 1/x + 2!/x**2 - 3!/x**3 + ...) (x -> +inf) |
| erfc(x) | (e**(-x**2)/(x*sqrt(pi)))*(1 - 1/(2*x**2) + 3/(4*x**4) - 15/(8*x**6) + ...) (x -> +inf) |
| int_0^1 e**(-lambda*x**2) dx | (1/2)*sqrt(pi/lambda) + O(e**(-lambda)) (lambda -> +inf) |
| int_0^(pi/2) e**(-lambda*sin(t)) dt | 1/lambda + 1/lambda**3 + 9/lambda**5 + ... (Watson with sin t = t - t**3/6 ...) |
| int_0^inf t**(-1/2)*e**(-lambda*(t + 1/t)) dt | sqrt(pi/lambda)*e**(-2*lambda) (exact, a K_(1/2) integral) |
| Gamma(lambda + 1) = int_0^inf t**lambda e**(-t) dt | sqrt(2*pi*lambda)*(lambda/e)**lambda*(1 + 1/(12*lambda) + 1/(288*lambda**2) + ...) |
| **Coefficient asymptotics** | |
| binom(2*n, n) | 4**n/sqrt(pi*n)*(1 - 1/(8*n) + 1/(128*n**2) + ...) |
| Catalan C_n = binom(2*n, n)/(n + 1) | 4**n/(sqrt(pi)*n**(3/2))*(1 - 9/(8*n) + ...) |
| p(n) (partitions) | e**(pi*sqrt(2*n/3))/(4*n*sqrt(3)) (Hardy-Ramanujan, 1918) |
| [z**n] (1 - z)**(-alpha) | n**(alpha-1)/Gamma(alpha)*(1 + alpha*(alpha - 1)/(2*n) + ...) |
| Bernoulli B_(2n) | (-1)**(n+1)*2*(2*n)!/(2*pi)**(2*n) * zeta(2*n), so abs(B_(2n)) ~ 4*sqrt(pi*n)*(n/(pi*e))**(2*n) |
| [z**n] 1/(1 - z - z**2) | F_(n+1) ~ phi**(n+1)/sqrt(5) with phi = (1 + sqrt(5))/2 (simple pole nearest origin) |
| **Special functions** | |
| Ai(x), x -> +inf | e**(-(2/3)*x**(3/2))/(2*sqrt(pi)*x**(1/4)) |
| Bi(x), x -> +inf | e**((2/3)*x**(3/2))/(sqrt(pi)*x**(1/4)) |
| Ai(-x), x -> +inf | sin((2/3)*x**(3/2) + pi/4)/(sqrt(pi)*x**(1/4)) |
| J_nu(x), x -> +inf | sqrt(2/(pi*x))*cos(x - nu*pi/2 - pi/4) |
| Zeros of J_nu | j_(nu,k) ~ (k + nu/2 - 1/4)*pi - (4*nu**2 - 1)/(8*(k + nu/2 - 1/4)*pi) + ... (McMahon) |
| K_nu(x), x -> +inf | sqrt(pi/(2*x))*e**(-x) |
| Gamma(z) (Stirling), abs(z) -> inf | sqrt(2*pi/z)*(z/e)**z*(1 + 1/(12*z) + ...) |

==================== RESIDUES IN PHYSICS, ENGINEERING, SIGNAL PROCESSING AND PROBABILITY ====================

Feynman Propagator (Scalar Field): D_F(x) = int d**4p/(2*pi)**4 * i*e**(-i*p.x)/(p**2 - m**2 + i*eps); the p**0 integral closes in the lower half-plane for t > 0 (pole p**0 = omega_p - i*eps) giving the positive-energy mode sum int d**3p/((2*pi)**3*2*omega_p) e**(-i*omega_p*t + i*p.x)
Feynman iepsilon Prescription: poles at p**0 = +-(omega_p - i*eps) put positive-energy poles below and negative-energy poles above the real axis; time ordering = Wick rotation p**0 -> i*p_E**0 allowed by the pole locations
Retarded Green's Function: G_R(w) = 1/(w_0**2 - (w + i*eps)**2) has poles at w = +-w_0 - i*eps (lower half-plane): G_R(t) = H(t)*sin(w_0*t)/w_0 by closing in the lower half-plane for t > 0
Advanced Green's Function: G_A(w) = 1/(w_0**2 - (w - i*eps)**2) with poles at w = +-w_0 + i*eps (upper half-plane); G_A(t) = -H(-t)*sin(w_0*t)/w_0 and G_R - G_A = 2*pi*i*sgn(w)*delta(w**2 - w_0**2) (spectral function)
Causality and Analyticity: response function chi(t) = 0 for t < 0 and bounded <=> chi(w) analytic in Im w > 0 (Titchmarsh); poles in the lower half-plane encode damped modes (quasi-normal modes, resonances)
Helmholtz Green's Function (3D): G(r) = e**(i*k*r)/(4*pi*r) = (1/(2*pi)**3) int e**(i*q.r)/(k**2 - q**2 + i*eps) d**3q; the radial q integral by residues at q = k + i*eps
Helmholtz Green's Function (2D): G(rho) = (i/4) H_0^(1)(k*rho); (1D): G(x) = (i/(2*k)) e**(i*k*abs(x)) (poles of 1/(k**2 - q**2 + i*eps) at q = +-(k + i*eps))
Yukawa Potential by Residues: int d**3q/(2*pi)**3 e**(i*q.r)/(q**2 + mu**2) = e**(-mu*r)/(4*pi*r); the angular integral gives sin(q*r)/(q*r) and the radial integral closes in the upper half-plane at q = i*mu
Free Schrodinger Propagator: K(x, t) = int dk/(2*pi) e**(i*k*x - i*hbar*k**2*t/(2*m)) = sqrt(m/(2*pi*i*hbar*t)) e**(i*m*x**2/(2*hbar*t)) (Gaussian integral with Fresnel rotation)
Spectral Representation of the Resolvent: G(E) = (E - H)**(-1) = sum_n |n><n|/(E - E_n); Res_(E=E_n) G = |n><n| (spectral projector), and Tr Res = degeneracy
Lippmann-Schwinger Resolvents: G^+-(E) = (E - H +- i*eps)**(-1) boundary values; G^+ - G^- = -2*pi*i*delta(E - H) (Sokhotski-Plemelj), density of states rho(E) = -(1/pi) Im Tr G^+(E)
Local Density of States: rho_i(E) = -(1/pi) Im G^+_(ii)(E) = sum_n abs(<i|n>)**2 delta(E - E_n)
Riesz Projection (Holomorphic Functional Calculus): P = (1/(2*pi*i)) oint_gamma (z - A)**(-1) dz is the spectral projector onto the eigenspaces of A with eigenvalues inside gamma; f(A) = (1/(2*pi*i)) oint f(z) (z - A)**(-1) dz
Dunford Integral and Jordan Blocks: for eigenvalue lambda with Jordan block J of size m, (1/(2*pi*i)) oint f(z) (z - J)**(-1) dz = sum_(k<m) f^(k)(lambda)/k! * N**k (N nilpotent shift); residues extract f and its derivatives
Bound States and Poles of the S-matrix: bound states correspond to simple poles of S(k) on the positive imaginary k-axis (k = i*kappa); Jost function F(k) zeros there; resonances are poles in the lower half k-plane (Re k > 0, Im k < 0)
Breit-Wigner Resonance: S(E) = (E - E_r - i*Gamma/2)/(E - E_r + i*Gamma/2); cross-section sigma ~ (Gamma/2)**2/((E - E_r)**2 + (Gamma/2)**2); pole at E_r - i*Gamma/2 with residue -i*Gamma (width Gamma = hbar/lifetime)
Levinson's Theorem: delta_l(0) - delta_l(inf) = n_l*pi (number of bound states, via argument principle on the Jost function in Im k > 0)
Field-Strength Renormalization (Kallen-Lehmann): full propagator near the physical mass G(p) ~ i*Z/(p**2 - m**2 + i*eps), Z = residue = 1 - int rho_c(mu**2) dmu**2 with 0 <= Z <= 1 (rho_c = continuum spectral density); LSZ reduction multiplies each external leg by sqrt(Z)
Matsubara Frequency Sums (Fermions): T*sum_n g(i*omega_n) with omega_n = (2*n + 1)*pi*T equals +sum over poles z_k of g of Res(g(z)*n_F(z), z_k), n_F(z) = 1/(e**(z/T) + 1) (n_F has residue -T at i*omega_n); example T*sum_n 1/(omega_n**2 + e**2) = tanh(e/(2*T))/(2*e)
Matsubara Frequency Sums (Bosons): T*sum_n g(i*nu_n) with nu_n = 2*n*pi*T equals -sum over poles z_k of g of Res(g(z)*n_B(z), z_k), n_B(z) = 1/(e**(z/T) - 1) (residue +T at i*nu_n); example T*sum_n 1/(nu_n**2 + w**2) = coth(w/(2*T))/(2*w)
Thermal Green's Function Analytic Continuation: G(i*omega_n) = int dE A(E)/(i*omega_n - E) continued to G^R(E) = G(i*omega_n -> E + i*eps), A(E) = -(1/pi) Im G^R(E) (spectral function)
Casimir Energy via Argument Principle: the zero-point energy sum (hbar/2) sum_n w_n = (hbar/(4*pi*i)) oint w * d ln F(w) over the mode condition F(w) = 0; rotating the contour to the imaginary axis w = i*xi gives E = (hbar/(2*pi)) int_0^inf ln F(i*xi) dxi (Lifshitz)
Landau Damping (Vlasov Plasma): dispersion eps(k, w) = 1 - (w_p**2/k**2) int (df/dv)/(v - w/k) dv with the Landau contour passing below the pole v = w/k for Im w > 0 and continuation; damping rate from the residue pi*i*f'(w/k)
Nyquist Plot and Stability: closed-loop poles are zeros of 1 + L(s); Z = N + P with N clockwise encirclements of -1; encirclement count by the argument principle on the Nyquist contour (indented around poles on the imaginary axis)
Transfer Function Pole-Residue Form: H(s) = sum_k r_k/(s - p_k) (+ direct term) => impulse response h(t) = sum_k r_k*e**(p_k*t) (t >= 0); r_k = lim (s - p_k) H(s); residues with complex-conjugate pairs give damped sinusoids
Discrete-Time Pole-Residue Form: H(z) = sum_k r_k z/(z - p_k) => h[n] = sum_k r_k p_k**n (n >= 0); BIBO stability iff all abs(p_k) < 1
Bode Gain-Phase Relation: for minimum-phase H(s), ln abs(H(i*w)) and arg H(i*w) are Hilbert-transform pairs (Kramers-Kronig for ln H analytic in Re s > 0)
Characteristic Function and Residues: phi(t) = E[e**(i*t*X)]; the density f(x) = (1/(2*pi)) int phi(t) e**(-i*t*x) dt by residues of rational phi; Cauchy distribution phi(t) = e**(-a*abs(t))
Stieltjes Transform of the Cauchy Density: int a/(pi*(x**2 + a**2))/(z - x) dx = 1/(z + i*a) for Im z > 0 (close in the lower half x-plane, single pole x = -i*a)
Blasius Theorem: F_x - i*F_y = (i*rho/2) oint (dw/dz)**2 dz over the body contour with complex potential w(z); evaluated by residues (the integrand has a double pole at infinity)
Kutta-Joukowski Theorem: lift per unit span L = rho*U*Gamma (circulation Gamma = oint velocity.dl) from the residue of (dw/dz)**2 at infinity, dw/dz = U + Gamma/(2*pi*i*z) + ...
Complex Velocity Circulation and Flux: oint (dw/dz) dz = Gamma + i*Q (circulation plus i times net source flux) = 2*pi*i*Res(dw/dz); point vortex w = (Gamma/(2*pi*i))*ln z, point source w = (Q/(2*pi))*ln z
Electrostatic Complex Potential: Phi + i*Psi analytic; line charge lambda at z_0 gives Phi = -(lambda/(2*pi*epsilon_0)) ln abs(z - z_0), residue of E = E_x - i*E_y at the charge = lambda/(2*pi*epsilon_0)
Wiener-Khinchin and Spectral Factorization: rational spectrum S(w) = sigma**2 * B(i*w)*B(-i*w)/(A(i*w)*A(-i*w)): factorization by splitting poles into upper and lower half-planes yields the causal minimum-phase filter
Prony and Matrix Pencil Methods: y(t) = sum_k r_k e**(s_k*t) estimated from samples by the zeros of the Prony polynomial (poles z_k = e**(s_k*T)), then residues r_k by linear least squares

==================== NUMERICS: CONTOUR QUADRATURE, CAUCHY-INTEGRAL EIGENSOLVERS, RATIONAL APPROXIMATION AND ML/SIGNAL LINKS ====================

Trapezoid Rule on a Circle (Spectral Accuracy): for f analytic in an annulus around the circle abs(z - z_0) = r, (1/N) sum_(k=0..N-1) f(z_0 + r*w**k) with w = e**(2*pi*i/N) approximates the mean (1/(2*pi)) int f dt with error O(rho**(-N)), rho = ratio to the nearest singularity radius
Numerical Residue by Trapezoid: Res(f, z_0) ~ (1/N) sum_(k=0..N-1) (z_k - z_0) f(z_k), z_k = z_0 + r*e**(2*pi*i*k/N), accurate to machine precision once N exceeds the singularity distance ratio; radius r must exclude other poles
Laurent Coefficients by FFT: c_n ~ (1/(N*r**n)) sum_(k=0..N-1) f(z_0 + r*w**k) * w**(-k*n); aliasing error from c_(n+N)*r**N and c_(n-N)*r**(-N)
Taylor Coefficients by FFT (Lyness-Moler): f^(n)(z_0)/n! ~ (1/(N*r**n)) sum_k f(z_0 + r*w**k) w**(-k*n), stable for analytic f since the transform is unitary up to scaling
Cauchy Integral Derivatives: f^(n)(z_0) ~ n!/(N*r**n) * sum_k f(z_0 + r*w**k)*w**(-k*n); error from n-dependent aliasing; r near the radius of convergence trades truncation error against roundoff
Complex-Step Derivative: f'(x) ~ Im f(x + i*h)/h for real-analytic f, error O(h**2) and no subtractive cancellation (a special case of Cauchy integral differentiation)
Talbot Contour for Numerical Laplace Inversion: f(t) = (1/(2*pi*i)) int_B F(s) e**(s*t) ds with B the Talbot curve s(theta) = (N/t)(0.5017*theta*cot(0.6407*theta) - 0.6122 + 0.2645*i*theta), -pi < theta < pi (Weideman); the N-point trapezoid rule in theta converges geometrically in N
Bromwich-Talbot Convergence: the deformed contour wraps the negative real axis (singularities of F) and is justified by Cauchy's theorem when F decays in the left half-plane; error governed by the distance of the nearest singularity of F to the contour
Matrix Functions by Contour Integrals: f(A) = (1/(2*pi*i)) oint_gamma f(z) (z*I - A)**(-1) dz approximated by sum_j w_j f(z_j) (z_j*I - A)**(-1) with conformal-map quadrature nodes (Hale-Higham-Trefethen); accuracy geometric in the number of nodes
Rational Approximation of exp and Square Roots (Caratheodory-Fejer): best rational approximants give pole-residue forms r(z) = sum w_j/(z - z_j) used in exponential integrators and fractional matrix powers
Spectral Projector by Quadrature (FEAST): P = (1/(2*pi*i)) oint (z*I - A)**(-1) dz ~ sum_j w_j (z_j*I - A)**(-1) onto eigenvectors with eigenvalues inside gamma; FEAST iterates Rayleigh-Ritz on span(P*Y)
Sakurai-Sugiura Method: moments mu_k = (1/(2*pi*i)) oint z**k*u* (z*I - A)**(-1) v dz yield the eigenvalues inside gamma as eigenvalues of a Hankel pencil H_1 - lambda*H_0 (block version for degenerate eigenvalues)
Beyn's Contour Integral Method (Nonlinear Eigenproblems): for T(z)*x = 0, compute A_0 = (1/(2*pi*i)) oint T(z)**(-1) V dz and A_1 = (1/(2*pi*i)) oint z*T(z)**(-1) V dz; with the SVD A_0 = V_0 S W_0*, the eigenvalues inside gamma are those of V_0* A_1 W_0 S**(-1)
Delves-Lyness Zero Finding: count N = (1/(2*pi*i)) oint f'/f dz; power sums s_k = (1/(2*pi*i)) oint z**k f'/f dz for k = 1..N then Newton identities give the polynomial whose roots are the zeros inside gamma
Winding-Number Zero Counting Numerically: unwrap the phase of f along the contour; N - P = (total phase change)/(2*pi), requiring sampling dense enough that consecutive phase increments are below pi
Roots of Polynomials by Contour Integrals: split the plane by circles of radius r, count by argument principle, refine annuli by bisection of the radius (Schonhage splitting circle method)
AAA Algorithm (Nakatsukasa-Sete-Trefethen): barycentric rational r(z) = (sum_j w_j*f_j/(z - z_j))/(sum_j w_j/(z - z_j)); greedy support point selection with SVD for weights; poles from a generalized eigenvalue problem
AAA Residue Formula: pole p of r = n/d has Res(r, p) = n(p)/d'(p) with n(p) = sum_j w_j f_j/(p - z_j) and d'(p) = -sum_j w_j/(p - z_j)**2
Froissart Doublets: spurious pole-zero pairs of Pade and AAA approximants with near-zero residue (the pole is cancelled by a nearby zero); remove poles whose residue is below the tolerance times the function norm
Pade Approximants and Residues: [L/M] approximant of f at 0 matches L + M + 1 Taylor coefficients; Pade poles converge to the singularities (Montessus de Ballore for meromorphic f, Stahl for branch cuts)
Vector Fitting (Gustavsen-Semlyen): iteratively relocates poles to fit H(s) ~ sum r_k/(s - p_k) + d + s*e from frequency samples via a linearized problem with weights sigma(s) = 1 + sum c_k/(s - a_k); residues are recovered by linear least squares
Loewner Framework: data-driven interpolation (s_i, H(s_i)) produces a descriptor realization whose poles and residues give H(s) = C (sE - A)**(-1) B; rational Krylov and AAA are special cases
Resolvent Trace and Eigenvalue Density: m(z) = (1/n) Tr (A - z)**(-1) has a simple pole at each eigenvalue lambda_j with residue -1/n; density by Stieltjes inversion rho(x) = (1/pi) Im m(x + i*0+)
Stieltjes Transform: s(z) = int dmu(x)/(x - z) for Im z != 0; inversion mu((a, b)) = lim_(eps->0+) (1/pi) int_a^b Im s(x + i*eps) dx (Sokhotski-Plemelj)
Stieltjes Transform of the Semicircle Law (radius 2): s(z) = (-z + sqrt(z**2 - 4))/2 with branch sqrt(z**2 - 4) ~ z at infinity; density rho(x) = sqrt(4 - x**2)/(2*pi)
Stieltjes Transform of Marchenko-Pastur: for ratio c, s(z) solves c*z*s**2 + (z + c - 1)*s + 1 = 0 (right branch with s ~ -1/z); density sqrt((b - x)*(x - a))/(2*pi*c*x) on [a, b] = [(1 - sqrt(c))**2, (1 + sqrt(c))**2]
R-Transform and Free Convolution: R_mu(w) = s^(-1)(-w) - 1/w for the Cauchy transform G = -s; R_(mu boxplus nu) = R_mu + R_nu (inversion of the Cauchy transform = contour inversion in the w-plane)
Complex-Valued Neural Networks and Liouville: a bounded entire activation is constant (Liouville), so complex networks use split activations or non-holomorphic (modReLU, Wirtinger calculus) activations; singularities cannot be avoided by holomorphic bounded maps
Rational Activation Functions: activation sigma(x) = P(x)/Q(x) (Pade-type, learned coefficients) has poles off the real axis; its pole-residue form sigma(x) = polynomial + sum r_k/(x - p_k) controls smoothness and growth (Boulle-Nakatsukasa-Townsend rational neural networks)
Cauchy Integral Differentiation in ML Pipelines: f'(x) = (1/(2*pi*i)) oint f(z)/(z - x)**2 dz gives numerically stable derivatives of black-box analytic maps (complex-step differentiation for gradients without cancellation)
Spectral Graph Filters by Contour Integrals: g(L) = (1/(2*pi*i)) oint g(z) (z*I - L)**(-1) dz evaluated by solving shifted linear systems; rational (ARMA) graph filters = pole-residue graph filters
Koopman and DMD Spectral Measures: resolvent (K - z)**(-1) boundary values and Poisson smoothing recover spectral measures (ResDMD); eigenvalues of the Koopman operator inside a contour via Cauchy projector
Transfer Function Realization from Poles and Residues: SISO modal form A = diag(p_k), B = 1, C = (r_k) realizes H(s) = sum r_k/(s - p_k); balanced truncation and modal truncation keep dominant poles by residue magnitude
Signal Sampling and Residues: sum over poles of the Z-transform (inverse Z by residues) gives exact finite-order recurrences x[n + m] + a_1 x[n + m - 1] + ... = 0 (linear recurrence solutions via partial fractions)
Digital Filter Design by Residues: impulse invariance H(z) = sum r_k/(1 - e**(p_k*T)*z**(-1)) maps analog poles p_k and residues r_k to digital poles and residues
Saddlepoint Density Approximation: for cumulant generating function K(t), f(x) ~ e**(K(t_x) - t_x*x)/sqrt(2*pi*K''(t_x)) with K'(t_x) = x (steepest descent of the Fourier-Laplace inversion integral); Laplace approximation of posteriors is the same method at the mode
Lugannani-Rice Formula: tail probability P(X > x) ~ 1 - Phi(w) + phi(w)*(1/u - 1/w) with w = sign(t)*sqrt(2*(t*x - K(t))), u = t*sqrt(K''(t)), t the saddlepoint of K'(t) = x (saddlepoint method for CDFs)
Characteristic Function Inversion by Contours (Gil-Pelaez): F(x) = 1/2 - (1/pi) int_0^inf Im(e**(-i*t*x)*phi(t))/t dt; residue evaluation for rational phi and numerical contour deformation (option pricing in Heston and affine models)

==== FALLBACK AND APPROXIMATION METHODS: RESIDUES ====

Diagnosis - Which Residue Fallback Applies (checked items marked chk):
Residue fallback ladder: 1 simple pole of g/h with h'(a) known -> g(a)/h'(a) (table); 2 pole of order m with g analytic -> Taylor jet of g to order m-1 (Leibniz or truncated power series) instead of m-1 symbolic derivatives; 3 essential singularity, infinitely many poles, or no usable formula -> numerical Cauchy coefficient a_(-1) = (1/(2 pi i)) closed integral f dz by trapezoid on a circle (FFT form); 4 pole positions unknown -> locate by argument-principle counting, Delves-Lyness moments, AAA or Pade, then extract residues; 5 samples only (no formula) -> AAA, vector fitting or Loewner; 6 operator-valued resolvent -> Beyn, FEAST or Sakurai-Sugiura; 7 integral with a large parameter -> steepest descent or saddle numerics; 8 infinite residue sum -> Mittag-Leffler truncation with acceleration; 9 rigorous answer needed -> interval Cauchy with Rouche count.
Decision feature table for residues: analytic annulus width ratio R/rho decides the trapezoid point count N (about ln(1/tol)/ln(R/r)); spread of |f| on the circle decides rounding amplification; cluster of poles with spacing d decides whether to integrate around the cluster (stable total residue) or around single poles (ill-conditioned); branch points on the contour force a keyhole or Hankel contour instead of a circle.
Closed-form-failure signs: Laurent series with infinitely many negative powers (essential singularity, e.g. exp(1/z) has a_(-1)=1 though no pole), cut along the integration path, pole accumulation points (Picard), integrand with sqrt or log of the variable, and parameter-dependent pole sets with no solved equation (roots of transcendental D(z)=0).
Cost model for a residue: one trapezoid residue costs N evaluations of f (no derivative of f); a Laurent block of K coefficients costs one FFT of length N >= 2K costing O(N log N); an m-th order pole by Taylor jet costs O(m**2) per elementary operation of f; a contour eigen-solver costs K shifted solves of size n times the probing block width.
Precision rule: a residue computed from samples on |z|=r has rounding error about eps*max(abs(f))*r on the circle, so choose r where max|f| is smallest relative to |a_(-1)| (saddle radius for entire f with essential singularity: r with r*f'(r)/f(r) = -1 balance), and verify by recomputing with N doubled (error square: geometric rate means the doubled-N difference estimates the old error).
Two-radius check: compute the residue on two radii r1,r2 inside the same annulus and compare; agreement to tolerance certifies no pole between them and bounds aliasing; disagreement of order 2 pi i signals a missed singularity (one pole of residue 1 changes the integral by 1).
Backward-error view: residue of f at a computed from a perturbed f is the exact residue of a nearby function; the quantity a_(-1) is a linear functional of f, so its relative error is bounded by eps*(integral of abs(f)\|dz\|/(2 pi))/\|a_(-1)\| (this is the condition number of the integral).
When not to use contours: f available only on a real line or with noise (use Pade, AAA or Prony with SVD truncation); f with essential singularity exactly on the contour (no annulus, no convergence); pole distance less than 1e-8 r (use local rational fit or change contour).

Trapezoid Contour Integral Residue Evaluation (chk = pure Python checks):
Trapezoid rule on a circle (residue form): for f analytic in annulus rho<\|z\|<R and rho<r<R, Res_(z=0) f = a_(-1) ~ (1/N) sum_(j=0..N-1) f(r w**j) r w**j with w=exp(2 pi i/N); this is the N-point rectangle rule of a periodic analytic integrand, no derivatives of f needed; chk N=8,16,32 on e**z/z**3 + 1/(z-2) gave errors 3.9e-3, 1.5e-5, 2.3e-10.
Trapezoid error identity: the N-point estimate of a_k equals a_k + sum_(m!=0) a_(k+mN) r**(mN); for the residue (k=-1) error = a_(N-1) r**N + a_(-N-1) r**(-N) + higher aliases; the leading alias coefficient is the exact constant of the error (chk: 2**(-8)/(1-2**(-8)) matched for 1/(1-z/2), N=8).
Exponential convergence law: error = O((r/R)**N + (rho/r)**N) with R the nearest singularity outside and rho the nearest inside; to reach tolerance tol use N = ceil(ln(1/tol)/ln(min(R/r, r/rho))); chk: pole at 2 and r=1 gives error ~ 0.5**N exactly.
Optimal radius rule: with annulus rho<\|z\|<R the balanced circle r = sqrt(rho*R) gives error O((rho/R)**(N/2)), i.e. rate sqrt(rho/R) per node; centred disc (rho=0) allows r->R(1-delta) with N ~ ln(1/tol)/delta.
Strip form of the law (Trefethen-Weideman 2014): for a 2pi-periodic integrand analytic and bounded by M in the strip \|Im t\|<a the N-point trapezoid error is at most 4 pi M/(e**(aN)-1) = O(M e**(-aN)); for the circle parametrisation a = ln(R/r), giving the same rate.
Trapezoid vs Gauss on a circle: on a closed analytic curve the trapezoid rule is within a factor of about 2 in exponent of Gauss-Legendre (Gauss rate e**(-2aN) in the non-periodic setting but the periodic trapezoid already achieves e**(-aN) with equispaced nodes, so no Gauss rule is used on closed analytic loops).
Number of evaluations versus high-order Taylor: a_(-1) of an m-th order pole via circle needs N ~ 20 to 40 points for tol 1e-15 independent of m provided the circle is well inside the analyticity annulus; symbolic m-1 derivatives grows exponentially in expression size.
Rounding amplification: with M(r)=max over circle of abs(f), the computed a_k has rounding error about eps*M(r)/r**k; for a_(-1) that is eps*M(r)*r; when f is large on the contour but a_(-1) small (cancellation), enlarge the relative accuracy by moving r to the minimum of M(r)*r**(-k) (log-convex in ln r by Hadamard three circles).
Hadamard three-circles consequence: ln M(r) is a convex function of ln r, so the function r -> M(r)/r**k has a single minimum and the optimal r is found by golden-section on ln r with 2 or 3 trial circles at cost 3N evaluations.
Conformal and non-circular contours: for singularities in an elongated region use an ellipse or a conformally mapped circle z = phi(w), integral = trapezoid in w with extra factor phi'(w); the exponential rate is then governed by the Bernstein or Faber ellipse parameter.
Close-pole failure: with pole at distance delta from the circle (delta<<r) the error is exp(-N delta/r) so N ~ (r/delta) ln(1/tol); remedy is to move the circle, subtract the pole analytically using a local pole fit, or apply a nonuniform periodic quadrature (Helsing-Ojala style near-singular integration).
Residue at a pole located approximately: if the pole lies at a known approximate point a0 with error less than 0.5 of the nearest other singularity distance, centre the circle at a0 with radius such that the pole is inside; the residue estimate is insensitive to the centre but sensitive to the pole position relative to the circle only through (rho/r)**N.
Non-simple or unknown order: the same integral returns the full coefficient a_(-1) for any pole order and any essential singularity inside the annulus-inner disc, as long as no other singularity lies inside the circle; to separate several poles inside use partial contours or moment methods.
Integer rounding for logarithmic derivative: the integral (1/(2 pi i)) closed f'/f dz on the same trapezoid grid is the zero-minus-pole count and must be an integer; error larger than 0.1 flags too few points or a singularity near the contour (chk: 64 points gave 0.9999999999999999 for 2 zeros and 1 pole).
Lyness-Moler formula: the Taylor coefficient or derivative f**(k)(a)/k! ~ (1/(N h**k)) sum_j f(a + h w**j) w**(-jk), error a_(k+N) h**N + rounding eps*M(h)/h**k; chk: N=16,h=0.5 for exp at 0.3 gave 2.2e-16 against 2.2e-11 for a central difference with step 1e-5.
Lyness-Moler versus finite difference: the contour derivative has no cancellation of the form eps/h and order N, while the central difference has best error eps**(2/3) ~ 1e-11; the contour form needs complex-valued analytic f and 2N real function costs unless f is real on the real axis (then symmetry halves the nodes).
Lyness-Moler complex-step relation: the complex-step derivative Im f(x+ih)/h is the N=2 member of the same family restricted to real-analytic f; contour of N nodes extends it to higher derivatives (up to k about N/2) and to complex arguments.
Optimal h for contour derivatives: minimise a_(k+N) h**N + eps*M/h**k, giving h about (eps*M*k/(N*a_(k+N)))**(1/(N+k)); with N=32 the optimum is near the radius of convergence times 0.3 to 0.5 and the attained error is about eps.
Rounding error cancellation between nodes in f'': residues a_(-1) of f/(z-a)**m reduce to a Taylor coefficient of g: Res = g**(m-1)(a)/(m-1)!, computed as the trapezoid mean of g(a+h w**j) w**(-j(m-1)) / h**(m-1); stable for m up to about 30 with h near the convergence radius half.
Aliasing control by extended grid: compute the DFT with N and 2N points and take the difference; the difference of the two estimates equals the alias term of the smaller grid up to the next alias, giving a computable a posteriori bound.
Complex-conjugate symmetry shortcut: if f(conj z)=conj f(z) and the contour is a circle centred on the real axis then only the upper half nodes are needed and a_(-1) is real: halves the cost (N/2+1 evaluations).
Principal-value and indented contour residue contributions: a simple pole on the integration line contributes pi i Res (indent semicircle), a pole of order m>=2 has no principal value (use Hadamard finite part); numeric indentation by a small semicircle of radius eps has error O(eps) unless the semicircle integral is taken exactly.

FFT Laurent and Taylor Coefficient Extraction:
FFT Laurent block: with samples f_j = f(r w**j), j=0..N-1, the DFT c_k = (1/N) sum_j f_j w**(-jk) estimates r**k a_k, so a_k ~ c_k/r**k for k=-N/2..N/2-1 in one O(N log N) transform; one FFT returns the entire Laurent window around a_(-1), the principal part and the first Taylor terms.
Aliasing error of the Laurent block: c_k/r**k = a_k + sum_(m!=0) a_(k+mN) r**(mN); error is smallest in the middle of the window (k near 0) and grows toward the window edges, so only use roughly the central half of the N coefficients when a_k decays only like rho**(-k).
Coefficient decay diagnostic: plot log abs(a_k r**k) against k; straight slopes with ratio r/R on the right and rho/r on the left certify an annulus; a floor at eps*M(r) is the rounding limit and the coefficients below the floor are noise (chk with 1/(1-z/2): floor at 1e-16 only after k about 50).
Taylor coefficients of entire or meromorphic f by FFT: choose r about half the nearest singularity, N=64 to 256; the relative error of a_k is eps*M(r)/(r**k abs(a_k)) so high k fail when abs(a_k) r**k < eps*M(r); use two radii to cover low and high k.
Radius-dependent scaling: for entire f of order 1 the useful Taylor degree via FFT is bounded by about k <= r*(\|ln eps\|)/... (the Hayman saddle: a_k r**k peaks at k = r*f'(r)/f(r)); choose r so that this peak sits at the wanted k and the coefficient is then recovered to near full relative accuracy.
Hayman saddle radius rule: for a_k of f entire with positive coefficients, the radius r_k solving r f'(r)/f(r)=k minimises M(r)/r**k and gives a_k <= f(r_k)/r_k**k with a_k ~ f(r_k)/(r_k**k sqrt(2 pi b(r_k))), b = r (d/dr)(r f'/f), valid for Hayman-admissible f (exp, polynomials of exp, Bell-type generating functions).
Partial sum extraction of a_(-1) for Laurent with negative powers only: use r<<R and an FFT of modest size N=32; the aliasing error is the next negative coefficients a_(-1-N) r**(-N), so for exp(1/z) (a_(-1-N)=1/(N+1)!) N=16 gives 5e-15 at r=1.
Real-line reduction by Chebyshev: if f is only known on [-1,1] and analytic in a Bernstein ellipse of parameter rho, the Chebyshev coefficients decay like rho**(-k); poles nearest the interval show up as geometric tail and the nearest pole is read from the decay rate and the oscillation phase.
Singularity location from coefficient ratios (Domb-Sykes / ratio test): a_(k+1)/a_k -> 1/z_0 for nearest singularity z_0, error O(1/k) for algebraic branch, geometric for poles of fixed order; the plot of ratio against 1/k extrapolates z_0 and the exponent (slope gives -(1+alpha)) for local behaviour (z0-z)**alpha.
Flajolet-Odlyzko transfer theorem: if f is analytic in a Delta-domain at its smallest singularity z_0 with f ~ (1-z/z_0)**(-alpha) then a_n ~ z_0**(-n) n**(alpha-1)/Gamma(alpha) (1+O(1/n)); gives coefficient asymptotics (hence residue-sum tails) for algebraic singularities that have no residue.
Darboux method: a_n for f = g(z) (1-z/z_0)**(-alpha) with g analytic in a larger disc has full asymptotic expansion in n**(alpha-1-j); error of the m-term expansion is O(n**(alpha-m-1)) provided the singularity is unique on its circle.
Saddle-point coefficient asymptotics for essential singularities (Flajolet-Sedgewick): a_n = (1/(2 pi i)) closed f z**(-n-1) dz ~ f(r)/(r**n sqrt(2 pi b(r))) with r from r f'(r)/f(r)=n; checks entire functions such as exp(exp(z)-1) (Bell numbers) with relative error O(1/n); fails for functions with several comparable saddles (multiply by periodic factors).
Cauchy coefficient estimate: for any r<R abs(a_k) <= M(r)/r**k; this is the cheapest rigorous bound for the size of a residue term or the tail of a Laurent series and is the basis of interval Cauchy methods.

Delves-Lyness and Argument Principle Counting (pole and zero location):
Delves-Lyness count: N_zeros - N_poles (multiplicity) inside a simple closed curve C = (1/(2 pi i)) closed f'/f dz = winding number of f(C) around 0; the trapezoid on a circle converges geometrically with the same (rho/R) law as for residues, and the integer rounding gives an exact count once error < 1/2.
Delves-Lyness moments: s_k = (1/(2 pi i)) closed z**k f'(z)/f(z) dz = sum zeros z_j**k - sum poles p_j**k (with multiplicity); for f analytic (no poles) the s_k are power sums of the zeros inside C (chk: zeros 0.3,-0.2 and pole 0.1 gave s_0=1, s_1=0, s_2=0.12 = 0.09+0.04-0.01).
Newton identities step: from the power sums s_1..s_N of N zeros the elementary symmetric functions follow by e_k = (1/k) sum_(i=1..k) (-1)**(i-1) e_(k-i) s_i; the zeros are the roots of x**N - e_1 x**(N-1) + e_2 x**(N-2) - ...; exact in exact arithmetic.
Newton-identity ill-conditioning: the map from power sums to roots is exponentially ill-conditioned in N (condition ~ growth like 2**N or worse for clustered zeros), so Delves-Lyness is used with N <= 5 to 8 zeros per region and the region is subdivided when the count exceeds that threshold.
Adaptive subdivision (Delves-Lyness strategy): count zeros in a rectangle by the trapezoid on its boundary; if the count is above the threshold or the integer rounding error test fails, bisect the rectangle along the longer side and recurse; terminate at rectangles with 1 to 3 zeros and polish with Newton or Muller.
Argument-increment step control: sample the boundary adaptively so that consecutive values f(z_j), f(z_(j+1)) have arg change below pi/4 (use Im log(f(z_(j+1))/f(z_j))); if the change exceeds the limit halve the step, which guarantees an exact winding number even for rapidly varying f (Johnson, Henrici).
Failure of the argument principle: a zero or pole on or within about 1e-3 of the boundary spoils the count (arg jumps by pi), and a pole-zero near-cancellation with distance below the step makes the integrand f'/f nearly zero; remedy is to shift the contour and recompute.
Kravanja-Van Barel method: from N moments mu_k = (1/(2 pi i)) closed z**k f'/f dz (k=0..2N-1, computed by the trapezoid rule with sufficient nodes) form the Hankel pencil and use formal orthogonal polynomials, or the generalized eigenvalue problem H_N^< - lambda H_N = 0, whose eigenvalues are the zeros inside C; avoids Newton identities and is the algorithmic base of ZEAL; cost O(M N) function-and-derivative evaluations plus O(N**3).
Kravanja-Van Barel multiplicity handling: the Hankel determinant of order N is singular when N exceeds the number of distinct zeros; the rank of H_N (via SVD with threshold about 1e-8) gives the number of distinct zeros and a second set of moments with weights gives multiplicities.
Kravanja-Van Barel accuracy bounds: each computed zero is accurate to about the trapezoid error amplified by the condition number of the Hankel matrix; follow with 1 or 2 Newton steps (quadratic convergence) to remove the amplification, and with the circular-contour variant use the rescaling z -> (z-c)/rho to keep zeros inside the unit disc.
Zero finding in a disc by moments with Newton polishing: recommended recipe is count (trapezoid, 32 to 128 points), moments (up to 2N), Hankel eigenvalues, Newton on f, confirm count by repeating the contour on a slightly larger circle (the count must not change).
Counting poles of a function with essential singularity: if the integrand f'/f has the essential singularity inside C the integral loses meaning (infinite zeros or poles accumulate); a count that varies with N or with the radius is the diagnostic.
Rouche theorem numerics: if abs(f - g) < abs(g) on C then f and g have the same number of zeros inside; verify on a fine grid with interval arithmetic or Lipschitz bound (grid spacing h with Lipschitz constant L requires margin > L h/2), which converts a floating-point counting argument into a certificate.
Turing's method for zeta-type counts: N(T) = (1/pi) arg Xi(1/2+iT) + 1 plus an upper bound on the arg error gives a rigorous count of zeros of the zeta function on the critical line up to height T when Gram points are used (Backlund bound); a standard fallback when the contour is a long rectangle and arg cannot be traced continuously.
Muller method for complex roots: quadratic interpolation through three iterates, convergence order about 1.84, no derivative needed, handles complex roots from real starting values; used to polish roots once the contour has isolated them.
Halley-style polishing from contour data: refine a pole or zero using Newton on f/f' (quadratic) or Halley (cubic) with f'' by the same Cauchy formula; for a multiple zero use Newton on f/f' (still quadratic) since f/f' has simple zeros at all roots and f'/f has simple poles with residue = multiplicity.
Chebyshev colleague-matrix zeros: for f analytic in a Bernstein ellipse of parameter rho, the zeros inside the ellipse are captured by the eigenvalues of the colleague matrix of the Chebyshev interpolant with error ~ rho**(-N); O(N**3) with balancing, standard in Chebfun for real and complex root finding.
Subdivision for roots of the colleague matrix (Boyd): split [-1,1] into pieces of about 50 nodes when degree exceeds about 100 to avoid loss of root accuracy; spurious roots outside the interval flagged by the Bernstein ellipse of the piece.

Pole and Residue Recovery from Samples (Rational Approximation):
AAA algorithm (Nakatsukasa-Sete-Trefethen 2018): barycentric form r(z) = sum_j w_j f_j/(z-z_j) / sum_j w_j/(z-z_j) over m support points chosen greedily at the maximum residual on sample set Z (M points), weights as the right singular vector of smallest singular value of the Loewner matrix on the remaining points; cost O(M m**3), typical stopping tol 1e-13 relative to max abs f.
AAA pole and residue extraction: poles are the m-1 finite eigenvalues of the (m+1)x(m+1) generalized arrowhead eigenproblem [0, w**T; 1, diag(z_j)] - lambda diag(0,1,...); residue at pole p is N(p)/D'(p) = sum w_j f_j/(p-z_j) / (-sum w_j/(p-z_j)**2); chk: 3 support points on f=1/(z-1)+2/(z-3) returned poles 1,3 with residues 1,2 to 1e-12.
AAA recovery law: for f meromorphic with poles outside the sampled set the poles inside a few sample-set diameters are found accurately (typical 1e-8 to 1e-12) while poles far from the samples are inaccurate; accuracy of a pole falls as it moves away from Z.
Froissart doublets in AAA: pole-zero pairs with near-zero residue (abs residue < 1e-10 * max abs f) appear when the degree exceeds the true number of poles or when tol is below noise; the cleanup procedure removes the doublet, recomputes the weights on the reduced support set (least squares) and checks the error; do not interpret doublets as physical poles.
AAA with noisy data: set tol to the noise level (about 3 to 10 sigma); the number of retained poles equals the number needed to fit to the noise and the near-pole residues degrade as noise/ distance; for poles close to real axis a set of samples on the real line alone suffices for the nearest poles only.
AAA-Lawson: after AAA, a few Lawson iterations reweight the least squares to approximate minimax error; typically 10 to 20 iterations improve max error by factor 2 to 10 in the near-equioscillation regime; unstable when poles are very close to samples.
AAA on a contour for nonlinear eigenvalue problems (Nakatsukasa-Sete-Trefethen; Lietaert-Meerbergen-Pérez-Michiels-Vandewalle 2022 AAA-NLEP): sample the matrix function F(z) on a contour, fit scalar entries or a set function with a rational R(z), build a linearization, and solve the generalized eigenproblem; cost O(n**2) scalar AAA plus n m small.
Set-valued AAA (Lietaert et al.): fit a vector or matrix valued f(z) = (f_1(z)..f_p(z)) with one common set of poles by taking the Loewner matrix of all components stacked; reduces residue extraction for p functions to one pole search plus p linear solves.
Pade approximant [L/M] definition: for f = sum c_k z**k choose polynomials P_L, Q_M with f Q - P = O(z**(L+M+1)); Q solves a Toeplitz system of size M with entries c_(L-M+1..L+M); cost O(M**2) by Levinson or O(M log**2 M) fast Toeplitz; residues of the Pade poles are P(p)/Q'(p).
de Montessus de Ballore theorem: if f is meromorphic in the disc \|z\|<R with exactly M poles (with multiplicity) then [L/M] with fixed M converges locally uniformly as L->inf to f in \|z\|<R minus poles, and Pade poles converge to f poles at rate (\|p_j\|/R)**L; practical consequence for residue recovery from Taylor data.
Pade poles and residues convergence: residues at Pade poles converge with the same geometric factor as the poles; with L=M, the first few poles inside a disc of radius R/2 are accurate to digits log10(2)*M.
Baker-Gammel-Wills failure: the Pade table for general meromorphic f does not converge uniformly outside poles (Lubinsky showed the Baker-Gammel-Wills conjecture false in general, true for a subsequence version) so uniform convergence cannot be assumed in non-meromorphic settings.
Froissart doublets in Pade: spurious pole-zero pairs of about the same location with tiny residue appear in the presence of rounding or noise; robust Pade by SVD (Gonnet-Guttel-Trefethen 2013) truncates singular values of the Toeplitz matrix below tol, deleting doublets.
Pade-Hermite and Hermite-Pade: given several functions f_1..f_n find polynomials p_0..p_n of degrees d_i with sum p_i f_i = O(z**(sum d_i+n)); includes simultaneous approximation (type II) and gives algebraic approximants for functions with branch points, replacing poles by algebraic roots with the branch point accuracy better than Pade.
Quadratic and Hermite-Pade for branch points: Shafer quadratic approximant solves P f**2 + Q f + R = 0 with polynomial P,Q,R; the branch points are the zeros of the discriminant Q**2 - 4PR and the approximant represents cuts that Pade replaces by chains of poles (cut simulated by pole accumulation along the cut).
Stahl theorem for Pade of branch cuts: diagonal Pade poles accumulate on the unique minimal-capacity cut (the S-contour) of the function; poles of Pade approximants therefore indicate branch cut locations and a pole-line of equally spaced residues signals a cut, not true poles.
Loewner framework (Mayo-Antoulas 2007): from data (z_i, f_i) and (w_j, g_j) the Loewner matrix L_(ij) = (f_i - g_j)/(z_i - w_j) and shifted Loewner give a minimal rational realisation; rank of L (SVD gap) equals the McMillan degree; AAA is the Loewner approach with greedy interpolation points.
Loewner rank test for pole count: the singular value gap of L between sigma_n and sigma_(n+1) exceeding about 1e4 gives the number n of poles; noise raises the floor sigma_(n+1) ~ noise level.
Vector fitting (Gustavsen-Semlyen 1999): fit f(s) ~ sum r_k/(s-a_k) + d + s h by iteratively relocating poles: solve a linear least-squares problem for sigma(s) = 1 + sum c_k/(s-a_k) and new poles = zeros of sigma = eigenvalues of A - b c**T; converges in 3 to 10 iterations for smooth data and gives stable passive-enforceable models in circuit and EM data.
Vector fitting relaxed and orthonormal variants: relaxed vector fitting allows d_sigma free (removes bias), orthonormal vector fitting uses an orthonormal rational basis to cure the ill-conditioning of the partial fraction basis when poles cluster; the condition number of the least squares problem is reduced from 1e12 to near 1e2 in clustered cases.
Vector fitting stability enforcement: flip unstable poles s -> -conj(s) after each iteration; the residue passivity is checked a posteriori by the Hamiltonian eigenvalue test of the model; failure is common with poles at nearly the same frequency.
RKFIT (Berljafa-Guttel): rational Krylov fitting for matrix-valued data F(A) b by orthonormal rational Krylov spaces with pole relocation; solves nonlinear least squares for the poles by iteration, using O(n m**2) work.
Prony method: for f_n = sum_(j=1..M) c_j z_j**n the z_j are the roots of the polynomial whose coefficients solve the Hankel system H a = -h; the c_j then follow by Vandermonde solve; exact for noiseless data and extremely ill-conditioned if the z_j cluster or lie near the unit circle.
Matrix pencil / ESPRIT (Hua-Sarkar): form the rectangular Hankel matrix of 2M+ samples, SVD-truncate to rank M, and take the eigenvalues of the shifted pencil as the z_j; error roughly noise * sqrt(N)/(sigma_M) (Cramer-Rao-near) and much better than Prony in noise.
Beylkin-Monzon exponential sum approximation: approximate f on N points by sum of M exponentials with prescribed accuracy via the Hankel matrix SVD with singular value threshold and a rootfinding of the singular vector polynomial; M scales like log(1/eps) for smooth f and gives a data-driven alternative to Pade for Laplace-type residue sums.
Thiele continued fraction: rational interpolation of a function through sample points yields a continued fraction whose convergents are rational interpolants; the poles arise from inverse differences; unstable with noise (use barycentric forms with SVD weights).
Floater-Hormann barycentric rational interpolation: poles-free on a real interval, convergence O(h**(d+1)) in the equispaced case and a stable alternative when the target has no pole to recover, differing from AAA which intentionally places poles.
Stable barycentric evaluation: use the second (true) barycentric formula with weights w_j and special handling of nodes; the evaluation is forward stable (Higham) and errors near a pole are bounded since w_j/(z-z_j) pairs cancel in the ratio.

Contour Integral Eigenvalue and Resolvent Methods:
Beyn contour method (2012): for a holomorphic matrix function T(z) with k eigenvalues inside C, form A_p = (1/(2 pi i)) closed z**p T(z)**(-1) V^ dz for p=0,1 with random n x l probe V^ (l >= k), compute SVD A_0 = V_0 Sigma_0 W_0^H, B = V_0^H A_1 W_0 Sigma_0**(-1) and take eig(B); convergence of the quadrature is exponential in the number of nodes K (error O(rho**(-K)) on Gauss or trapezoid) and the eigenvalue error is the quadrature error times the condition of the block.
Beyn rank detection: the number of eigenvalues inside is the numerical rank of A_0 (SVD gap); choose l >= k (take l = 1.5 k or at least the largest geometric multiplicity) and rerun with larger l if the SVD shows no gap or the last singular value is not small; cost K shifted LU solves of size n with l right hand sides.
Beyn failure modes: eigenvalues close to the contour (error exp(-K delta/rho)), probe V^ nearly orthogonal to some invariant subspaces (lost eigenvalue), defective eigenvalues needing l larger than multiplicity, and ill-conditioned T(z) on the contour making the solves inaccurate.
Beyn higher-moment variant: use A_0..A_(2p-1) and a block Hankel pencil to treat higher multiplicity or more eigenvalues than probe width (l p >= k), giving error reduction through block size at the cost of longer contour moment storage.
FEAST (Polizzi 2009): compute the spectral projector P = (1/(2 pi i)) closed (zI - A)**(-1) dz by K quadrature nodes (Gauss-Legendre K = 8 to 16), apply to a subspace Y of m0 columns, Rayleigh-Ritz on the filtered subspace; each iteration contracts the subspace error by max over outside eigenvalues of abs(f(lambda_out))/abs(f(lambda_in)) with f the rational filter, typically 1e-3 to 1e-6 per iteration, and m0 >= 1.5 * (eigenvalue count) is standard.
FEAST convergence law: subspace iteration with rational filter rho(lambda) = sum_j omega_j/(z_j - lambda); the error after l iterations is about (max_(out) abs rho / min_(in) abs rho)**l, so eigenvalues near the interval edge converge slowly and the number of nodes K controls the filter transition width.
FEAST non-Hermitian and nonlinear extensions: use a contour surrounding a complex region and left and right search spaces (non-Hermitian FEAST) or the nonlinear FEAST (Gavin-Miedlar-Polizzi) with contour integration of T(z)**(-1); rates are governed by the same filter ratio with an oblique projector.
FEAST failure modes: wrong m0 (too small loses eigenvalues, too large costs more), poles of the resolvent (eigenvalues) near quadrature nodes causing blowup of one term, and missed eigenvalues with eigenvector orthogonal to the random start; run two seeds and compare counts as diagnostic.
Sakurai-Sugiura (SS) method: block moments mu_k = U^H (1/(2 pi i)) closed z**k (zB - A)**(-1) V dz for k=0..2M-1, then solve a Hankel generalized eigenproblem built from block Hankel matrices H_M and H_M^<; the eigenvalues in C are the eigenvalues of the pencil; CIRR (Sakurai-Tadano 2007) replaces the Hankel pencil by Rayleigh-Ritz on the filtered block, stable and equivalent to FEAST in convergence.
SS parameter selection: number of right-hand sides L, moment degree M, nodes N satisfy L M >= (number of eigenvalues in C); stability requires N >= 16 to 32 and singular value truncation at 1e-12 relative; failure when LM is too small (some eigenvalues missed) or too large (spurious eigenvalues which a residual check removes).
Resolvent evaluation sharing: with the shifted systems (z_j I - A) x = v solved by shifted Krylov (multishift CG/GMRES) all K shifts share one Krylov space, giving O(m n) work for m iterations independent of K for the dominant part; relevant for large sparse A.
Contour integral eigen-solver parallel structure: the K nodes are independent solves, giving trivial scalability (K-fold) plus parallel LU; the main cost is K LU factorisations of dimension n (sparse direct) and this beats shift-invert Lanczos when interior eigenvalue counts reach hundreds.
Nonlinear eigenvalue problem (NEP) by AAA/CORK linearization: approximate T(z) by a rational function in a region, linearize by a companion-type pencil (CORK, Van Beeumen-Meerbergen-Michiels) of size n m and apply rational Krylov; contour methods avoid the linearization but need the solves.
Pole search by residual inverse iteration and Newton on T: from the contour approximation of an eigenpair refine by Newton (quadratic) or residual inverse iteration (linear but cheap), checking that the refined eigenvalue stays in the contour.
Spectral projector from contour for matrix functions: f(A) = (1/(2 pi i)) closed f(z)(zI - A)**(-1) dz is evaluated by trapezoid on a circle or conformal contour; Hale-Higham-Trefethen (2008) for spectrum in [m,M] with a contour mapped by elliptic functions gives error about exp(-2 pi**2 K/(ln(M/m)+3)) with K nodes (textbook claim, not checked here), so condition number kappa=M/m costs only ln kappa in K.
Contour integral for the matrix sign, square root and exponential: Talbot or conformal-map contours give K=10 to 20 solves for 1e-10; compare with Zolotarev rational approximants (same exponential rate in ln kappa) which need K about log kappa log(1/eps).
Eigenvalue counting by stochastic trace estimation: number of eigenvalues in C = trace of the projector P estimated by Hutchinson with p random vectors, relative error about 1/sqrt(p k); used to set the subspace size before FEAST (Di Napoli-Polizzi-Saad).

Steepest Descent and Saddle Point Numerics:
Steepest descent for I(lambda) = integral g(z) e**(lambda f(z)) dz: deform the contour through saddles f'(z_0)=0 along paths where Im f is constant and Re f decreases fastest; leading term I ~ g(z_0) sqrt(2 pi/(-lambda f''(z_0))) e**(lambda f(z_0)) with relative error O(1/lambda), and the full expansion has coefficients from derivatives of g and f at z_0 (DLMF 2.4 and 2.3(iv)).
Next correction term of the saddle expansion: I = sqrt(2 pi/(-lambda f2)) e**(lambda f0) [g0 + (1/lambda)(-g2/(2 f2) + g1 f3/(2 f2**2) - ... )] with f_k = f**(k)(z_0)/k!; the exact coefficients are given by the Bleistein-Handelsman or Bender-Orszag Gaussian-moment formula of the inverse series; check by repeating with doubled lambda (error ratio 2**-2 or 2**-1 for even terms).
Numerical steepest descent (Huybrechs-Vandewalle 2006): evaluate each steepest path by Gauss-Laguerre with n nodes, converting the oscillatory integral into non-oscillatory exponential decay integrals; the error decreases with lambda like lambda**(-(2n+1)) for a non-stationary endpoint in the textbook analysis (not re-measured here), so cost decreases as lambda grows.
Numerical steepest descent for stationary points of order r: Gauss-Laguerre on the half-path with variable change p = (z - z_0)**(r+1) has error O(lambda**(-(2n+1)/(r+1))); implementation needs the path found by Newton on f(z)=f(z_0) + i s and then Gauss rule nodes z_j via the same inverse.
Steepest descent path computation: follow dz/ds = -conj(f'(z))/abs(f'(z)) (gradient flow of Re f) or solve f(z(s)) = f(z_0) - s by Newton from the previous point; risk: paths run to infinity in different valleys and a saddle connection (Stokes line) requires adding contributions of two saddles.
Stokes phenomenon numerics: when the steepest path from one endpoint hits another saddle (Stokes line), the coefficient of the subdominant exponential jumps; the smooth transition is Berry's error function (smoothed Stokes) with width sqrt(lambda); resurgent numerics use the Borel plane singularities.
Two coalescing saddles: uniform expansion via the Airy function (Chester-Friedman-Ursell) with canonical variable zeta**3/3 - zeta... valid through the coalescence, non-uniform saddle formula blows up as saddles approach with relative error O(1) at zero separation.
Endpoint and algebraic-singularity contributions: add the endpoint term (Watson lemma) with relative order lambda**(-1/2) and branch point term for g with (z-a)**beta; the combined sum has error from truncation after the leading term of each.
Laplace's method: for real I = integral g(t) e**(lambda f(t)) dt with a unique interior maximum f''<0: I ~ g(t_0) sqrt(2 pi/(lambda abs f''(t_0))) e**(lambda f(t_0)); first correction O(1/lambda); checks Stirling n! ~ sqrt(2 pi n) (n/e)**n with relative error 1/(12 n).
Watson lemma: integral from 0 to infinity of t**(alpha-1) sum a_k t**k e**(-lambda t) dt ~ sum a_k Gamma(alpha+k)/lambda**(alpha+k), Poincare-type asymptotic series, divergent in general; truncate at the smallest term with error comparable to that term (optimal truncation).
Optimal truncation and Borel summation: for a factorially divergent series sum a_k/lambda**k with a_k ~ k! A**(-k) the best truncation index is k ~ A lambda and the accuracy is e**(-A lambda); Borel sum evaluated by Pade of the Borel transform (Borel-Pade) removes the exponential limit when the Borel transform is meromorphic and no singularity lies on the integration ray.
Method of stationary phase: I = integral g e**(i lambda phi) dt ~ g(t_0) sqrt(2 pi/(lambda abs phi''(t_0))) e**(i lambda phi(t_0) + i pi/4 sign phi''(t_0)); relative error O(1/lambda); fails for degenerate stationary points (phi''=0 gives Airy-type lambda**(-1/3) scaling).
Modified steepest descent for contour integrals over unbounded cuts: for Hankel loop integrals use the contour that wraps the cut and the saddles, with the cut contribution evaluated by Gauss-Laguerre or Gauss-Jacobi.
Birkhoff-Olver exponentially improved remainder: after truncation near the smallest term the remainder is itself an integral equal to (smoothed) Stokes multiplier times an exponentially small series, giving error e**(-2 A lambda) from one extra Borel-type resummation (Berry-Howls hyperasymptotics, Olde Daalhuis-Olver).
Hyperasymptotic expansions: re-expand the remainder with the residue-type expansions at adjacent saddles (Berry-Howls); accuracy beyond optimal truncation, each level cuts the error to roughly the square root of the preceding exponent, evaluate for confluent hypergeometric as in DLMF 2.7.
Uniform asymptotics with a coalescing pole: for saddle near a pole, the leading term involves the complementary error function times the pole residue (Van der Waerden method), the non-uniform saddle plus pole formula with residue is inaccurate by O(1) when the saddle is near the pole.
Pole contribution crossing a steepest descent path: when deforming the contour a pole crossed contributes (+-) 2 pi i Res(g e**(lambda f), pole) exactly and must be added (including the sign by orientation); omission produces an error of order the residue, an essentially exponential term, usually recognised by the failure of the saddle approximation to match the check integral.

Talbot, Bromwich and Hankel Contours (inverse Laplace residue sums):
Bromwich integral and residue theorem: f(t) = (1/(2 pi i)) integral over Re s = c of F(s) e**(st) ds, closing left gives f(t) = sum Res(F(s)e**(st)) over all singularities of F; with infinitely many poles the sum is a convergent series for t>0 whose truncation error is the tail of the residue series.
Talbot contour (Talbot 1979): deform the Bromwich line into a path s(theta) = sigma + mu theta (cot(alpha theta) + i nu) with the end bending into the left half plane where e**(st) decays; the trapezoid rule on theta converges geometrically, with N points error about exp(-1.3 N)-class rate (cited from Weideman; textbook claim, not checked).
Fixed Talbot (Abate-Valko 2004): f(t) ~ (r/M) [0.5 F(r) e**(rt) + sum_(k=1..M-1) Re( e**(t s_k) (1 + i sigma_k) F(s_k) ) ], with s_k = r k (cot(k pi/M) + i), r = 2M/(5t), sigma_k = k pi/M + (k pi/M cot(k pi/M) - 1) cot(k pi/M); precision about 0.6 M digits with M evaluations of F (using multiprecision of 1.1 M digits); fails for F with poles in right half plane and for non-analytic data.
Weideman optimised Talbot contour: s(theta) = (N/t)(0.5017 theta cot(0.6407 theta) - 0.6122 + 0.2645 i theta), -pi<theta<pi, giving error roughly 1.3 times better exponent than the Abate-Valko choice and N=16 sufficient for 1e-10 for F analytic off the negative real axis (standard constants; not re-verified here).
Parabolic and hyperbolic contours (Weideman-Trefethen 2007): z(theta) = N/t (0.1309 - 0.1194 theta**2 + 0.2500 i theta) for the parabola and z = N/t (1 + sin(0.6122 + 0.5017 theta... ) for the hyperbola; hyperbolic contours (Weideman-Trefethen) give rates up to about 3.2 per node in the weakly-sectorial singularity case; use when F has branch point on negative axis and singularities in a sector of angle.
Weeks method: expand f in Laguerre functions via Cauchy integral of F on the circle; trapezoid on the circle with FFT gives Laguerre coefficients; accuracy exponentially in N when F is analytic outside a disc, needs optimum scaling b and sigma, error depends strongly on sigma (use Weideman 1999 parameter selection) and requires smooth f.
Crump and Durbin Fourier series inversion: f(t) ~ (e**(ct)/T)[Re F(c)/2 + sum Re(F(c+ik pi/T) e**(i k pi t/T))] with error about e**(-2cT) and acceleration by epsilon algorithm; for t < T/2 it is cheap but gives only 4 to 8 digits and the sum over poles convergence requires a Wynn epsilon.
de Hoog-Knight-Stokes: Fourier series for the Bromwich integral with the quotient-difference (continued fraction) acceleration rather than epsilon; 2M+1 terms with M=20 usually gives 1e-8 for smooth f; fails near discontinuities of f (Gibbs-like ringing near t=T) and for F with unbounded growth in the right half plane.
Stehfest with precision law: f(t) ~ (ln 2/t) sum_(k=1..2n) V_k F(k ln 2/t) with Salzer-type weights V_k; needs about 2.2 n digits of arithmetic and attains about 0.9 n digits (for smooth non-oscillatory f); fails for oscillatory f (use Talbot, de Hoog).
Residue series truncation for inverse Laplace: for F with poles s_k=-a_k+-i b_k the residue sum sum e**(s_k t) r_k converges like e**(-a_k t) for t>0, so the tail after K poles is below e**(-a_(K+1) t) sum abs r_k and the series is useless near t=0 (slow); use the Talbot contour or Euler-Maclaurin at small t.
Hankel contour for functions with branch point at 0: f(t) = (1/(2 pi i)) integral over a Hankel contour around the negative real axis; evaluate by splitting into cut-side integrals plus a circle; keyhole numerics need Gauss-Jacobi (alpha equal to singularity exponent) to avoid the endpoint singularity.
Luke-type Weeks and Talbot for fractional functions: F(s) = s**(-alpha) etc. has no poles, only a branch cut; Talbot with s(theta) curving left of the cut yields 1e-12 with N=32 while residue methods are inapplicable.
Inversion diagnostic: compute with two methods (Talbot N and de Hoog M) or with Talbot at N and 2N; agreement to 1e-8 certifies; discrepancy indicates singularities to the right or noise in F; the error of Talbot with noise delta in F is delta times the contour length factor about N.

Infinite Residue Sums, Mittag-Leffler and Acceleration:
Mittag-Leffler expansion: for f meromorphic with poles a_k and residues r_k and suitable decay f(z) = f(0) + sum_k r_k (1/(z - a_k) + 1/a_k) (or without subtraction if f -> 0 along contours); truncation to the K nearest poles gives error bounded by sum_(k>K) abs(r_k) abs(z)/(abs(a_k) abs(z - a_k)).
Truncation error law of residue sums: for poles a_k ~ k pi and abs(r_k) = O(1) the tail after K terms is O(1/K), the regularised form pairing (a_k, -a_k) gives O(1/K**2); the tail is accelerated by the Euler-Maclaurin tail or a Richardson step in 1/K, doubling the order.
Residue sum by pole pairs: combine conjugate pairs r_k/(z-a_k) + conj r_k/(z - conj a_k) to a real term to avoid cancellation and halve memory; for cot or Gamma-type poles use sum over n of 1/(z-n) paired as 2z/(z**2-n**2).
Richardson on residue sums: if S_K = S + c K**(-p) + ... then 2**p S_(2K) - S_K over 2**p-1 removes the leading error; with unknown p estimate from three terms p ~ log2((S_K - S_(K/2))/(S_(2K)-S_K)) (Aitken style) and iterate for the Romberg-like table.
Aitken delta-squared and Wynn epsilon for residue sums: Aitken works for geometric tails, the Wynn epsilon table gives Pade-equivalent acceleration with 2k+1 terms giving the [k/k] Pade at the series variable; fails for logarithmic convergence (sum of 1/k**s) where epsilon gives only slow gains (use Levin u or Richardson).
Levin transform u: S_n ~ S + omega_n sum_(j<k) c_j/(n+1)**j with omega_n = (n+1) a_n; accelerates logarithmically convergent sums (sum of residues r_k ~ k**-s) and alternating ones; sensitive to rounding at high order (amplification about 2**k).
Euler-Maclaurin tail for residue sums: sum_(k>=K) g(k) = integral from K to infinity of g + g(K)/2 - sum B_(2j)/(2j)! g**(2j-1)(K) with remainder O(g**(2p)(K)) when g is smooth; used where the residue magnitude r(k) is an analytic function of k; error per term decreases rapidly in K.
Abel-Plana formula: sum_(n>=0) f(n) = integral_0^inf f + f(0)/2 + i integral_0^inf (f(it) - f(-it))/(e**(2 pi t) - 1) dt for f analytic in Re z >= 0 with growth conditions, replacing a slowly convergent sum with an integral of rapidly decaying integrand.
Residue theorem for sums: sum_n f(n) = -sum over poles a of f of Res(pi cot(pi z) f(z), z=a) when f decays faster than 1/z on large circles; for alternating sums replace cot by csc; for the cutoff version the arc contribution is bounded by ML lemma and must be added to the error budget.
Sommerfeld-Watson transformation: convert partial wave sum sum_l (2l+1) a_l P_l(cos theta) to a contour integral and sum over Regge poles lambda_k(E): series converges rapidly for large theta; truncation error bounded by the first neglected Regge pole residue; fails for theta near 0 (use direct sum).
Poisson and Voronoi summation: sum_n f(n) = sum_k F(2 pi k); transforms a slowly decaying sum of residues into a rapidly converging dual; condition: f analytic in a strip of width a gives error e**(-2 pi a) per term on the dual side.
Lindelof residue sums: for sums over lattice points of a function with known singularities use the integral over a circle of radius R and the residue of cot with the bound abs(cot(pi z)) < coth(pi/2) on squares; reduces to evaluation at the circle at cost O(N).
Zeta-regularised and Ramanujan sums of residue series: for divergent sums of residues that arise as formal expansions (Casimir energies) sum a_n n**(-s) analytically continued; used with caution and checked by the Abel-Plana subtraction.
Kramers-Kronig numerics: for causal response chi(omega) analytic in the upper half plane, Re chi(omega) = (1/pi) PV integral Im chi(omega')/(omega' - omega) d omega'; evaluated by subtraction of the singularity or Hilbert transform via FFT with O(N log N) cost; endpoint truncation tail needs extrapolation, error O(1/omega_max) unless the tail is modelled (sum rule).
Principal value quadrature by singularity subtraction: PV integral from a to b of f(x)/(x-c) = integral (f(x)-f(c))/(x-c) dx + f(c) ln((b-c)/(c-a)) with the first integral smooth, exact quadrature rules (Gauss-Legendre) converge geometrically for analytic f.
Hunter-Okecha PV quadrature (subtraction form with Gauss-Legendre): PV integral over [-1,1] of f(x)/(x-c) dx = integral of (f(x)-f(c))/(x-c) dx + f(c) ln((1-c)/(1+c)) for -1<c<1; apply the n-point Gauss-Legendre rule to the smooth first term, which is exact when f is a polynomial of degree at most 2n; error geometric in n for analytic f; the difference quotient is evaluated stably as a divided difference when x_j is within about 1e-8 of c, since the cancellation loses digits like eps/|x_j-c|.
Hadamard finite-part and higher order poles on the path: finite-part integral of f/(x-c)**2 is defined by integration by parts or the Hadamard limit; numerical evaluation by Kolm-Rokhlin or Gauss with analytic subtraction; no principal value exists.

Branch Cuts and Keyhole Contours:
Keyhole contour for integrals of x**(a-1) R(x) over the positive axis: integral_0^inf x**(a-1) R(x) dx = (2 pi i/(1 - e**(2 pi i a))) sum Res(z**(a-1) R(z)) with z**(a-1) = exp((a-1) log z) on arg in (0, 2 pi); valid for 0<Re a<(pole order), R rational with no poles on the positive axis; the factor magnitude pi/sin(pi a) blows up as a -> integer (use the limit via derivative).
Numerical keyhole: evaluate the two lips and a small circle radius eps; the circle contributes O(eps**(Re a)) and the large arc O(R**(Re a - pole degree)); choose eps, R by tolerance; the lip integrals have endpoint singularities (x**(a-1)) treated by Gauss-Jacobi or the double exponential rule.
Double exponential (tanh-sinh) for endpoint singularities of cut integrals: error O(exp(-c N/ln N)) with N nodes, insensitive to integrable algebraic or logarithmic endpoint singularities; fails if singularities lie inside the interval or near the real axis (distance d: needs N ~ (pi/d)).
Gauss-Jacobi node approach: integral (1-x)**alpha (1+x)**beta f(x) dx with f analytic uses n-point Gauss-Jacobi with error O(rho**(-2n)); nodes via Golub-Welsch (O(n**2)) or Hale-Townsend (O(n)); the fallback when the branch power is known.
Hankel contour for Gamma: 1/Gamma(z) = (1/(2 pi i)) integral over Hankel loop e**t t**(-z) dt valid for all z; trapezoid on a deformed Hankel loop (hyperbola or Talbot shape) converges geometrically and gives machine accuracy with 20 to 30 nodes for Re z moderate; fails for large abs(z) because of cancellation (use Stirling then).
Branch point as limit of poles: Pade poles accumulate on a cut; their residues approach the cut discontinuity density (Stahl); use to detect the cut and to evaluate the jump from pole positions and residues sum_k r_k/(z - p_k) -> (1/(2 pi i)) integral jump/(s-z) ds.
Cut discontinuity from residues: for f with a cut on [a,b] the Cauchy integral f(z) = (1/(2 pi i)) integral_a^b [f(x+i0) - f(x-i0)]/(x - z) dx; compute by the trapezoid in conformal variable; endpoint singularities at branch points handled by Gauss-Jacobi.
Polylog and log-singular cuts: crossing the cut changes the branch by 2 pi i times the winding; always track the winding number during continuation (analytic continuation along the contour, not by principal branch) otherwise sign errors give errors of 2 pi i in integrals; diagnostic check by closing the contour.
Continuous logarithm tracking: compute log f along the contour by accumulating Im log(f_(j+1)/f_j) so that the branch is continuous; the step must keep each increment below pi (adaptive), identical to the argument-principle step control.
Residue at a branch point and generalized residue: for f = g(z)(z-a)**beta with non-integer beta the contour integral around a is zero (small circle) if Re beta > -1; no residue exists; Puiseux series in (z-a)**(1/q) have coefficient of (z-a)**(-1) as a formal residue only for integer q cases; check by circle integral that is branch-dependent.
Contour deformation around cuts: when the integrand has cuts along the real axis the contour is pushed to the line with Im z = h and the integral evaluated by trapezoid for strip analytic f with error exp(-2 pi d/h') (Sinc quadrature with step h and strip half-width d gives exp(-2 pi d/h)).
Sinc quadrature for line integrals over analytic strips: trapezoid rule h sum_{k=-N..N} f(k h) with strip half-width d and decay |f(x)| <= exp(-alpha |x|); discretisation error O(exp(-2 pi d/h)) and truncation error O(exp(-alpha N h)); balancing them at h = sqrt(2 pi d/(alpha N)) gives error O(exp(-sqrt(2 pi d alpha N))); this is the real-line analogue of the circle trapezoid rule for periodic integrands; failure mode: a singularity inside the strip fixes d and caps the rate.

Validated Enclosures and Rigorous Residues:
Interval Cauchy residue: a_(-1) = (1/(2 pi i)) closed f dz bounded by the trapezoid sum with quadrature error bound plus truncated Laurent coefficient bounds: abs(error) <= 2 M(r) (r/R)**N/(1-(r/R)**N) where M(r) is an interval-arithmetic bound of abs f on the circle.
Rigorous trapezoid error bound (Petras / Johansson): for f analytic on the annulus 1/rho < |z| < rho with |f| <= M, the N-point trapezoid rule on the unit circle approximates the mean of f with error at most 2 M rho**(-N)/(1 - rho**(-N)); ball arithmetic (Arb) integrates f along a path by adaptive Gauss-Legendre with an analytic error bound and returns a ball containing the true integral with certified radius.
Arb rigorous integration of holomorphic functions (Johansson 2017): adaptive Gauss-Legendre with bisection and an a priori bound using the maximum on an ellipse around each interval; certified 100-digit contour integrals in seconds for functions with hundred-digit accuracy requirement; used to compute residues certified.
Taylor models for the integrand bound: M(r) bound by Taylor models of f over a disc panel of the circle, with remainder interval, much tighter (order K**-1) than naive interval evaluation which has overestimation O(width); needed when f is large near cancellation.
Rigorous pole location by interval Newton and Krawczyk: for f analytic in a box the Krawczyk operator K(X) = c - Y f(c) + (I - Y f'(X))(X - c) verifies existence and uniqueness of a zero if K(X) is in interior of X; works on complex plane as a 2D real system with complexified interval arithmetic.
Rigorous count by Rouche on a polygon: for contour C subdivided into panels, certify abs(f - g) < abs(g) by interval arithmetic on each panel; success gives the exact number of zeros inside C; for g = (z - c)**n it certifies n zeros in a disc around c (certified root clusters).
Validated eigenvalue enclosures from contour integrals: verified Beyn/FEAST uses a posteriori Bauer-Fike or Krawczyk residual bounds: for computed approximate eigenpair (lambda, x) with residual r = T(lambda) x the nearest eigenvalue is within norm(r) cond; combine with trace counting for completeness proof.
Validated residue by Rouche plus contour: certify that exactly one pole is in the disc by Rouche and then enclose the residue as the interval Cauchy integral; this gives a rigorous interval for g(a)/h'(a) independent of any closed form.
Condition number of simple pole location: pole of g/h at a with h'(a)!=0 moves by delta h/h'(a) under perturbation delta h, so the conditioning is 1/abs(h'(a)); residue g(a)/h'(a) has relative condition abs(g'(a)/g(a)) abs(delta a)+abs(h''(a)/h'(a)) abs(delta a) + ..., so ill-conditioned for nearly coincident poles where h'(a) -> 0.
Cluster conditioning and the total residue: m poles in a cluster of diameter d have residues of size about 1/d**(m-1) with cancellation to O(1) total; the individual residues have condition number about d**(-(m-1)) but the sum of residues in the cluster is the integral over a loop around the whole cluster and is well conditioned (chk: 1/(z**3 - 1e-9) cluster of three poles gave total residue 3e-17 from 32 circle samples, individual residues are 1e6 in size).
Multiple pole splitting under perturbation: an m-fold pole splits into m simple poles at distance about (eps)**(1/m) and residues of size eps**(-(m-1)/m); never compute the residue of a multiple pole by locating simple poles numerically: integrate around the whole cluster.
Partial fraction conditioning: converting a rational function to partial fractions from coefficients is exponentially ill-conditioned for degree above 20 with real poles (the Wilkinson effect); use poles from eigenvalues (balanced companion matrix, Aberth-Ehrlich, MPSolve) and residues from the formula r_k = p(a_k)/q'(a_k) with multiplicity, or the barycentric representation.
Residue by derivative with complex arithmetic: Res = g(a)/h'(a) with h' by Lyness-Moler contour (no cancellation) or automatic differentiation (exact up to rounding); naive finite difference in h' loses eps**(1/2) of accuracy.
Precision escalation: if two radii or two N disagree beyond tolerance repeat with doubled precision (double-double, quad, mpmath style) since the rounding amplification eps*M(r)/abs(a) is the only source of non-geometric error; a 2x precision increase reveals whether the answer was rounding-limited.

High-Order Poles Without Symbolic Differentiation:
Residue at an m-th order pole via Taylor jet: write f(z) = g(z)/(z-a)**m, compute the Taylor series of g at a to degree m-1 by truncated power series arithmetic (add, multiply by Cauchy product O(m**2), divide by recurrence O(m**2), exp, log, sin and cos by ODE recurrences O(m**2)) and read c_(m-1); cost O(m**2) per primitive operation versus exponential growth of symbolic differentiation.
Truncated power series recurrence (Griewank-Walther): for u = exp(v) u_k = (1/k) sum_(j=1..k) j v_j u_(k-j); for u = log v u_k = (v_k - (1/k) sum_(j=1..k-1) j u_j v_(k-j))/v_0; for u = v**p: k v_0 u_k = sum_(j=1..k) (p j - (k-j)) v_j u_(k-j); each costs O(k) per coefficient, O(m**2) for m coefficients.
Leibniz alternative: for f = g h with h simple (e.g. exp) (m-1)th derivative of g h at a is sum_(j) binomial(m-1,j) g**(j) h**(m-1-j); cost O(m) products once the derivative lists are known; numerically stable in the Taylor-coefficient form (no binomial growth) i.e. use c_k = sum g_j h_(k-j).
Faa di Bruno and Bell polynomial form: derivatives of composite g(u(z)) are given by Bell polynomials B_(n,k)(u',u'',...); costs exponential in n if enumerated and O(n**2) by the power-series recurrence (Taylor coefficient of g o u via Riordan arrays); avoid explicit Bell expansions beyond n about 10.
Series composition by Brent-Kung: Taylor coefficients of g(u(z)) of length m can be composed in O(m**(1.5) log m) ring operations (baby-step giant-step), or O(m log**2 m) by Kinoshita-Li (2024), which matters for very high-order poles (m >= 1000) in power series arithmetic.
Residue by Lagrange inversion: if the pole structure comes from u(z) = z**m times analytic w(z) the residue of F(u(z)) reduces to a Lagrange-Burmann coefficient [t**(m-1)] ... computed by the Lagrange inversion formula n [z**n] H(z)**k... (see Lagrange inversion entries of the existing catalog); avoids derivative towers for composite essential or branch structures.
Complex-step and hyper-dual numbers: complex-step gives first derivatives to machine precision for real analytic f (no subtractive cancellation), hyper-dual numbers extend to second derivatives exactly; neither extends efficiently to order above 3 so Taylor jets or contour derivatives are used for high order poles.
High-order numerical differentiation failure: central differences for the k-th derivative have optimal error about eps**(2/(k+2)) so order m=8 loses 80 percent of the digits; the Taylor jet or Lyness-Moler contour keeps full accuracy (error order eps).
Pole of unknown order: detect m by comparing the contour integrals of (z-a)**k f(z) for k=0,1,2..; the first k at which the circle integral of (z-a)**k f converges to zero (as N doubles) when k>=m, or by the Laurent block (FFT) negative-power coefficient pattern; the largest negative index with non-negligible coefficient is m.
Residue of products and quotients with many factors: use logarithmic derivative recurrence: if f has poles of order m_i at a_i then Res(f f'... ) but for sum-of-residue formulas use the identity Res_(z=a) f'/f = order (integer) and Res f g'/g = sum of m_i g(a_i) (Newton-type) for the moment formulation.
Residue at infinity and change of variable: Res_(z=inf) f = -Res_(w=0) w**(-2) f(1/w); the sum of all finite residues plus the residue at infinity is zero; use to replace a large circle computation by a small one when infinity is less singular (chk by trapezoid: both sides agree to 1e-16).
Series acceleration by contour for polynomial denominators: for rational f = P/Q with deg Q = n the sum of residues of f z**k is a linear recurrence; evaluated by the Chebyshev-Prony fit of the sequence mu_k = sum_j r_j a_j**k with the Hankel pencil (see Prony method) when roots are known only through moments.

Failure Modes and Diagnostic Table for Residue Fallbacks:
Failure catalogue of the trapezoid residue: (1) pole near circle -> slow geometric decay, diagnose with N doubling; (2) missing singularity -> integral off by an integer multiple of residue, diagnose with two radii; (3) circle cuts a branch cut -> a step in log tracking, diagnose with the continuous log winding; (4) f large on circle -> rounding floor eps*M(r)*r; (5) f not analytic (noise, tables) -> error floor at noise, no exponential decay.
Failure catalogue of AAA and Pade: spurious poles (Froissart doublets) near sample region, missing poles beyond the sample hull, loss of accuracy at tol below eps scale, branch-cut simulation by pole chains (equally spaced residues on a curve), and unstable behaviour for noisy data without SVD truncation.
Failure catalogue of Delves-Lyness: more than 8 zeros in one region (Newton identities blow up); zero or pole on the contour; multiple zeros and nearby zero-pole pairs (zero-pole cancellation) which the count sums to zero; function evaluated with absolute error larger than the distance to the nearest zero times the residue; remedy: subdivide, shift the contour, use Kravanja-Van Barel.
Failure catalogue of contour eigen-solvers: probe misses, closeness to contour, spurious eigenvalues from over-sized subspace (residual test T(lambda)x < tol removes them), eigenvalue counts that change with the quadrature (diagnostic), and the need for a doubled number of nodes to confirm.
Failure catalogue of steepest descent: coalescing saddles (Airy), poles near the path (error function correction), Stokes lines (jump of subdominant terms), unbounded valley change (wrong saddle chosen) and infinite series divergence beyond optimal truncation.
Failure catalogue of residue sums: logarithmic convergence of the sum, oscillating series (Gibbs), accumulation of rounding in Wynn epsilon table (two to four extra digits lost per column) and poles of the summand coinciding with sample integers (cot poles).
Selection table by data type: formula known and analytic annulus -> trapezoid or Taylor jet; only samples on a curve -> AAA, Loewner, vector fitting; time series of exponentials -> Prony or matrix pencil; matrix function F(z) -> Beyn or FEAST; large parameter -> saddle; infinite sum -> Mittag-Leffler plus acceleration; rigorous result -> interval Cauchy plus Rouche.
Cross-method consistency test: compare the residue from the trapezoid (N), a Pade of Taylor data (L=M) and AAA on the same samples; three agreeing digits is the default acceptance and any pair disagreeing identifies which assumption (analyticity, rank, sample region) is violated.
Diagnostic of residue magnitude versus noise: a residue r_k below noise level times the distance to the samples (about delta/ distance) is not resolved and should be declared absent; sorting residues by abs(r_k)/(distance to data hull) shows the gap between physical and spurious poles.
Method cost summary: trapezoid N evaluations (about 20 to 60 for 1e-15); FFT Laurent O(N log N); Taylor jet O(m**2); Delves-Lyness count N points per region plus O(N_zeros**3); AAA O(M m**3); Beyn K solves of size n; Talbot N=16 to 32 evaluations of F; saddle O(1) per saddle; Abel-Plana single integral.
Sibling catalog pointers: for Gauss-Kronrod and double exponential rules see Gauss-Kronrod rule (NUM) in the derivatives catalog; for Laplace inversion tables see the Laplace transforms catalog; for Pade and rational approximation theory see the functional-approx catalog (rational and Pade entries); for FFT cost laws see the FFT fallback part.
