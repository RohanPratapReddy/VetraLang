Scope: Finite-difference calculus, the discrete counterpart of differential calculus: the operators E, Delta, nabla, delta, mu, D and the summation and integral operators with their full algebra (exact relations, series in h*D, powers, Leibniz, product, quotient and chain rules, summation by parts), differences of standard sequences and functions, falling and rising factorials and Stirling and Lah numbers as change of basis, difference tables and error propagation, Newton, Gauss, Stirling, Bessel and Everett interpolation with coefficient polynomials and error terms, divided differences (symmetry, Leibniz, Hermite-Genocchi, confluent, Hermite interpolation), Lagrange and barycentric forms with Lebesgue constants and conditioning, finite-difference approximations of derivatives (central, forward, backward, staggered and boundary stencils to high order with error constants, modified wavenumbers, Fornberg weights on arbitrary grids, compact Pade/Lele schemes, DRP optimised stencils, non-uniform and stretched grids), summation-by-parts operators, several variables, lattices and groups, umbral calculus, truncation versus round-off analysis; the final part collects fallback and approximation methods (error-controlled step and stencil selection, complex-step and hyper-dual differences, spectral differentiation matrices, Richardson-Romberg, Savitzky-Golay and regularised differentiation, RBF-FD and moving least squares, algorithmic differentiation, Jacobian colouring). All formulas are written for a step h; for h = 1 they are identities for sequences.


==================== FINITE-DIFFERENCE CALCULUS: OPERATORS AND OPERATOR ALGEBRA ====================


Operator Definitions and Conventions:

Step and Grid Convention: Functions f(x) are sampled on x_j = x_0 + j*h (h > 0 the step); operators act on f at x, and index form uses f_j = f(x_0 + j*h); all formulas below hold for any h, and for h = 1 they read as identities for sequences (f_j) indexed by integers
Shift Operator E: E f(x) = f(x + h), E**p f(x) = f(x + p*h) for any real p (E**(-1) f(x) = f(x - h), E**0 = I identity operator); E is invertible on all functions on the lattice, its spectrum on exponentials is E e**(a*x) = e**(a*h)*e**(a*x)
Forward Difference Operator Delta: Delta f(x) = f(x + h) - f(x) = (E - 1) f(x); on sequences (Delta f)_j = f_(j+1) - f_j
Backward Difference Operator nabla: nabla f(x) = f(x) - f(x - h) = (1 - E**(-1)) f(x); on sequences (nabla f)_j = f_j - f_(j-1)
Central Difference Operator delta: delta f(x) = f(x + h/2) - f(x - h/2) = (E**(1/2) - E**(-1/2)) f(x); uses half-step points, so delta**(2m) maps the grid x_0 + j*h to itself and delta**(2m+1) maps it to the half-step grid
Mean (Average) Operator mu: mu f(x) = (f(x + h/2) + f(x - h/2))/2 = (E**(1/2) + E**(-1/2))/2 f(x); mu**2 f(x) = (f(x+h) + 2*f(x) + f(x-h))/4
Differentiation Operator D: D f(x) = f'(x); acts on analytic f via Taylor series: E**p = e**(p*h*D) (Lagrange shift operator)
Summation (Antidifference) Operator: Sigma = Delta**(-1): Delta F = f means F(x) = Sigma f(x) = sum_(k=0..(x-a)/h - 1) f(a + k*h) + C(x) with C(x + h) = C(x) any h-periodic function (the discrete analogue of the arbitrary constant)
Integral Operator J: J f(x) = integral(a..x) f(t) dt = D**(-1) f; related to the summation operator by Delta J f(x) = integral(x..x+h) f(t) dt, and Sigma = (e**(h*D) - 1)**(-1) = (h*D)**(-1) - 1/2 + sum_(k>=1) B_(2k) (h*D)**(2k - 1)/(2k)! (Euler-Maclaurin, asymptotic)
Higher Forward Differences Notation: Delta**n f_j = Delta(Delta**(n-1) f_j), Delta**0 = I; for step h the notation Delta_h**n is used when the step is not clear; Delta_h**n f(x) -> h**n f**(n)(x) as h -> 0 for f in C**n
Operator Algebra Validity: E, Delta, nabla, delta, mu, I commute with each other and with all polynomials and power series in them (translation-invariant operators on the lattice); they act as multiplication by e**(a*h) - 1, 1 - e**(-a*h), 2*sinh(a*h/2), cosh(a*h/2) on the eigenfunctions e**(a*x)
Symbols of the Difference Operators: On e**(i*k*x) the symbols are E -> e**(i*k*h), Delta -> e**(i*k*h) - 1, nabla -> 1 - e**(-i*k*h), delta -> 2*i*sin(k*h/2), mu -> cos(k*h/2), D -> i*k, so that delta/h approximates i*k with modified wavenumber (2/h)*sin(k*h/2) (see the dispersion chapter)
Time-Scale Reading: On the time scale T = h*Z, Delta/h is the delta (forward) derivative f^Delta, nabla/h the nabla derivative f^nabla; on T = R both reduce to D (see the q-time-scale and difference-equations sibling catalogs)

Relations Between E, Delta, nabla, delta, mu:

Delta in Terms of E: Delta = E - 1; E = 1 + Delta
nabla in Terms of E: nabla = 1 - E**(-1) = (E - 1)/E; E**(-1) = 1 - nabla; E = (1 - nabla)**(-1)
delta in Terms of E: delta = E**(1/2) - E**(-1/2) = (E - 1)/E**(1/2); delta**2 = E - 2 + E**(-1)
mu in Terms of E: mu = (E**(1/2) + E**(-1/2))/2; mu*delta = (E - E**(-1))/2
Delta-nabla Link: nabla = Delta*E**(-1) = E**(-1)*Delta; Delta = nabla*E = nabla/(1 - nabla); nabla = Delta/(1 + Delta)
delta-Delta-nabla Link: delta = Delta*E**(-1/2) = nabla*E**(1/2); delta f(x) = Delta f(x - h/2) = nabla f(x + h/2)
Second Central Difference: delta**2 = Delta*nabla = nabla*Delta = Delta - nabla; delta**2 f(x) = f(x + h) - 2*f(x) + f(x - h)
Sum of Forward and Backward: Delta + nabla = 2*mu*delta; (Delta + nabla) f(x) = f(x + h) - f(x - h)
mu Squared Identity: mu**2 = 1 + delta**2/4; hence mu = (1 + delta**2/4)**(1/2) = cosh(h*D/2)
Half-Shift Identity: E**(1/2) = mu + delta/2; E**(-1/2) = mu - delta/2; E**(1/2) * E**(-1/2) = I gives mu**2 - delta**2/4 = 1
Delta in Terms of delta and mu: Delta = delta**2/2 + mu*delta = delta*(delta/2 + mu) = delta*E**(1/2)
nabla in Terms of delta and mu: nabla = -delta**2/2 + mu*delta = delta*(mu - delta/2) = delta*E**(-1/2)
delta in Terms of Delta: delta = Delta*(1 + Delta)**(-1/2); delta**2 = Delta**2/(1 + Delta)
delta in Terms of nabla: delta = nabla*(1 - nabla)**(-1/2); delta**2 = nabla**2/(1 - nabla)
mu in Terms of Delta: mu = (1 + Delta/2)*(1 + Delta)**(-1/2) = (2 + Delta)/(2*sqrt(1 + Delta))
mu in Terms of nabla: mu = (1 - nabla/2)*(1 - nabla)**(-1/2)
E in Terms of delta: E = 1 + delta**2/2 + delta*sqrt(1 + delta**2/4); E**(1/2) = delta/2 + sqrt(1 + delta**2/4)
Hyperbolic Forms: delta = 2*sinh(h*D/2); mu = cosh(h*D/2); mu*delta = sinh(h*D); delta**2 = 2*(cosh(h*D) - 1); Delta = e**(h*D) - 1; nabla = 1 - e**(-h*D)
Logarithmic Forms of hD: h*D = ln E = ln(1 + Delta) = -ln(1 - nabla) = 2*arcsinh(delta/2) = arcsinh(mu*delta) = 2*ln(delta/2 + sqrt(1 + delta**2/4))
Shift by Real Power (Newton Series): E**p = (1 + Delta)**p = sum_(k=0..inf) C(p, k) Delta**k, so f(x + p*h) = sum_(k>=0) C(p, k) Delta**k f(x) (Newton forward series; terminates for polynomial f or integer p >= 0)
Backward Shift Series: E**p = (1 - nabla)**(-p) = sum_(k=0..inf) C(p + k - 1, k) nabla**k, so f(x + p*h) = sum_(k>=0) p*(p+1)*...*(p+k-1)/k! * nabla**k f(x)
Central Shift Series: E**p = (mu + delta/2)**(2p) expanded in delta gives Gauss, Stirling and Everett-type series (see interpolation part)
Binomial Theorem for Operators: (E - 1)**n = sum_(k=0..n) (-1)**(n-k) C(n,k) E**k; (1 - E**(-1))**n = sum_(k=0..n) (-1)**k C(n,k) E**(-k); (E**(1/2) - E**(-1/2))**n = sum_(k=0..n) (-1)**k C(n,k) E**(n/2 - k)
Operator Inverse Delta**(-1): Delta**(-1) = (E - 1)**(-1) = -(1 - E)**(-1) = -sum_(k>=0) E**k (formal, when the sum converges) or = sum_(k>=1) E**(-k) = E**(-1)*(1 - E**(-1))**(-1) = nabla**(-1) E**(-1) (when f -> 0 fast at -inf)
Annihilators: Delta**n annihilates exactly the polynomials of degree < n (on Z or R); (E - a) annihilates a**x; (E - a)**n annihilates x**k * a**x for k < n; delta**(2n) annihilates even-lattice polynomials of degree < 2n
Order Relation Delta to D: Delta = h*D + (h*D)**2/2 + (h*D)**3/6 + ... = h*D*(1 + h*D/2 + (h*D)**2/6 + ...); nabla = h*D - (h*D)**2/2 + (h*D)**3/6 - ...; delta = h*D + (h*D)**3/24 + (h*D)**5/1920 + ...; mu = 1 + (h*D)**2/8 + (h*D)**4/384 + ...

Derivative Operators as Difference Series:

| operator identity (h = step) | series (valid on analytic f within the convergence radius) |
|---|---|
| **h**n*D**n in powers of forward Delta** | |
| h*D | Delta - (1/2)*Delta**2 + (1/3)*Delta**3 - (1/4)*Delta**4 + (1/5)*Delta**5 - (1/6)*Delta**6 + (1/7)*Delta**7 + ... |
| h**2*D**2 | Delta**2 - Delta**3 + (11/12)*Delta**4 - (5/6)*Delta**5 + (137/180)*Delta**6 - (7/10)*Delta**7 + (363/560)*Delta**8 + ... |
| h**3*D**3 | Delta**3 - (3/2)*Delta**4 + (7/4)*Delta**5 - (15/8)*Delta**6 + (29/15)*Delta**7 - (469/240)*Delta**8 + (29531/15120)*Delta**9 + ... |
| h**4*D**4 | Delta**4 - 2*Delta**5 + (17/6)*Delta**6 - (7/2)*Delta**7 + (967/240)*Delta**8 - (89/20)*Delta**9 + (4523/945)*Delta**10 + ... |
| h**5*D**5 | Delta**5 - (5/2)*Delta**6 + (25/6)*Delta**7 - (35/6)*Delta**8 + (1069/144)*Delta**9 - (285/32)*Delta**10 + (31063/3024)*Delta**11 + ... |
| h**6*D**6 | Delta**6 - 3*Delta**7 + (23/4)*Delta**8 - 9*Delta**9 + (3013/240)*Delta**10 - (781/48)*Delta**11 + (242537/12096)*Delta**12 + ... |
| **h**n*D**n in powers of backward nabla** | |
| h*D | nabla + (1/2)*nabla**2 + (1/3)*nabla**3 + (1/4)*nabla**4 + (1/5)*nabla**5 + (1/6)*nabla**6 + (1/7)*nabla**7 + ... |
| h**2*D**2 | nabla**2 + nabla**3 + (11/12)*nabla**4 + (5/6)*nabla**5 + (137/180)*nabla**6 + (7/10)*nabla**7 + (363/560)*nabla**8 + ... |
| h**3*D**3 | nabla**3 + (3/2)*nabla**4 + (7/4)*nabla**5 + (15/8)*nabla**6 + (29/15)*nabla**7 + (469/240)*nabla**8 + (29531/15120)*nabla**9 + ... |
| h**4*D**4 | nabla**4 + 2*nabla**5 + (17/6)*nabla**6 + (7/2)*nabla**7 + (967/240)*nabla**8 + (89/20)*nabla**9 + (4523/945)*nabla**10 + ... |
| h**5*D**5 | nabla**5 + (5/2)*nabla**6 + (25/6)*nabla**7 + (35/6)*nabla**8 + (1069/144)*nabla**9 + (285/32)*nabla**10 + (31063/3024)*nabla**11 + ... |
| h**6*D**6 | nabla**6 + 3*nabla**7 + (23/4)*nabla**8 + 9*nabla**9 + (3013/240)*nabla**10 + (781/48)*nabla**11 + (242537/12096)*nabla**12 + ... |
| **h**n*D**n in powers of central delta (even n)** | |
| h**2*D**2 | delta**2 - (1/12)*delta**4 + (1/90)*delta**6 - (1/560)*delta**8 + (1/3150)*delta**10 - (1/16632)*delta**12 + (1/84084)*delta**14 + ... |
| h**4*D**4 | delta**4 - (1/6)*delta**6 + (7/240)*delta**8 - (41/7560)*delta**10 + (479/453600)*delta**12 - (59/277200)*delta**14 + (266681/6054048000)*delta**16 + ... |
| h**6*D**6 | delta**6 - (1/4)*delta**8 + (13/240)*delta**10 - (139/12096)*delta**12 + (37/15120)*delta**14 - (4201/7983360)*delta**16 + (3739217/32691859200)*delta**18 + ... |
| h**8*D**8 | delta**8 - (1/3)*delta**10 + (31/360)*delta**12 - (311/15120)*delta**14 + (2473/518400)*delta**16 - (4679/4276800)*delta**18 + (5839219/23351328000)*delta**20 + ... |
| **h**n*D**n in central delta and mu (odd n)** | |
| h*D | mu*(delta - (1/6)*delta**3 + (1/30)*delta**5 - (1/140)*delta**7 + (1/630)*delta**9 - (1/2772)*delta**11 + ...) |
| h**3*D**3 | mu*(delta**3 - (1/4)*delta**5 + (7/120)*delta**7 - (41/3024)*delta**9 + (479/151200)*delta**11 - (59/79200)*delta**13 + ...) |
| h**5*D**5 | mu*(delta**5 - (1/3)*delta**7 + (13/144)*delta**9 - (139/6048)*delta**11 + (37/6480)*delta**13 - (4201/2993760)*delta**15 + ...) |
| h**7*D**7 | mu*(delta**7 - (5/12)*delta**9 + (31/240)*delta**11 - (311/8640)*delta**13 + (2473/259200)*delta**15 - (4679/1900800)*delta**17 + ...) |
| **h**n*D**n in odd central delta without mu (staggered grid)** | |
| h*D | delta - (1/24)*delta**3 + (3/640)*delta**5 - (5/7168)*delta**7 + (35/294912)*delta**9 - (63/2883584)*delta**11 + ... |
| h**3*D**3 | delta**3 - (1/8)*delta**5 + (37/1920)*delta**7 - (3229/967680)*delta**9 + (10679/17203200)*delta**11 - (550499/4541644800)*delta**13 + ... |
| **Difference powers in h*D** | |
| Delta | (h*D) + (1/2)*(h*D)**2 + (1/6)*(h*D)**3 + (1/24)*(h*D)**4 + (1/120)*(h*D)**5 + (1/720)*(h*D)**6 + ... |
| Delta**2 | (h*D)**2 + (h*D)**3 + (7/12)*(h*D)**4 + (1/4)*(h*D)**5 + (31/360)*(h*D)**6 + (1/40)*(h*D)**7 + ... |
| Delta**3 | (h*D)**3 + (3/2)*(h*D)**4 + (5/4)*(h*D)**5 + (3/4)*(h*D)**6 + (43/120)*(h*D)**7 + (23/160)*(h*D)**8 + ... |
| Delta**4 | (h*D)**4 + 2*(h*D)**5 + (13/6)*(h*D)**6 + (5/3)*(h*D)**7 + (81/80)*(h*D)**8 + (37/72)*(h*D)**9 + ... |
| Delta**5 | (h*D)**5 + (5/2)*(h*D)**6 + (10/3)*(h*D)**7 + (25/8)*(h*D)**8 + (331/144)*(h*D)**9 + (45/32)*(h*D)**10 + ... |
| Delta**6 | (h*D)**6 + 3*(h*D)**7 + (19/4)*(h*D)**8 + (21/4)*(h*D)**9 + (1087/240)*(h*D)**10 + (259/80)*(h*D)**11 + ... |
| nabla**2 | (h*D)**2 - (h*D)**3 + (7/12)*(h*D)**4 - (1/4)*(h*D)**5 + (31/360)*(h*D)**6 + ... |
| nabla**3 | (h*D)**3 - (3/2)*(h*D)**4 + (5/4)*(h*D)**5 - (3/4)*(h*D)**6 + (43/120)*(h*D)**7 + ... |
| nabla**4 | (h*D)**4 - 2*(h*D)**5 + (13/6)*(h*D)**6 - (5/3)*(h*D)**7 + (81/80)*(h*D)**8 + ... |
| delta**2 | (h*D)**2 + (1/12)*(h*D)**4 + (1/360)*(h*D)**6 + (1/20160)*(h*D)**8 + (1/1814400)*(h*D)**10 + ... |
| delta**3 | (h*D)**3 + (1/8)*(h*D)**5 + (13/1920)*(h*D)**7 + (41/193536)*(h*D)**9 + (671/154828800)*(h*D)**11 + ... |
| delta**4 | (h*D)**4 + (1/6)*(h*D)**6 + (1/80)*(h*D)**8 + (17/30240)*(h*D)**10 + (31/1814400)*(h*D)**12 + ... |
| delta**6 | (h*D)**6 + (1/4)*(h*D)**8 + (7/240)*(h*D)**10 + (2/945)*(h*D)**12 + (13/120960)*(h*D)**14 + ... |
| **Stirling-number form of the series** | |
| (e**t - 1)**n / n! | sum_(m>=n) S(m, n) t**m / m! (S = Stirling numbers of the second kind), so Delta**n = n! * sum_(m>=n) S(m, n) (h*D)**m / m! |
| (ln(1 + x))**n / n! | sum_(m>=n) s(m, n) x**m / m! (s = signed Stirling numbers of the first kind), so h**n*D**n = n! * sum_(m>=n) s(m, n) Delta**m / m! |
| (-ln(1 - x))**n / n! | sum_(m>=n) \|s(m, n)\| x**m / m!, so h**n*D**n = n! * sum_(m>=n) \|s(m, n)\| nabla**m / m! |
| **Gregory, Adams and BDF coefficients from the series** | |
| Gregory coefficients: Delta/ln(1 + Delta) = (e**(h*D) - 1)/(h*D) inverse | 1 + (1/2)*Delta - (1/12)*Delta**2 + (1/24)*Delta**3 - (19/720)*Delta**4 + (3/160)*Delta**5 - (863/60480)*Delta**6 + (275/24192)*Delta**7 + ... ; hence integral(x..x+h) f(t) dt = h*sum_k G_k Delta**k f(x) with G_k = 1, 1/2, -1/12, 1/24, -19/720, 3/160, -863/60480, 275/24192 (Gregory quadrature coefficients) |
| Adams-Moulton coefficients gamma*_k: nabla/(-ln(1 - nabla)) | y(x+h) - y(x) = h*sum_k gamma*_k nabla**k f(x+h), gamma*_k = 1, -1/2, -1/12, -1/24, -19/720, -3/160, -863/60480 (for ODE y' = f) |
| Adams-Bashforth coefficients gamma_k: nabla/((1 - nabla)*(-ln(1 - nabla))) | y(x+h) - y(x) = h*sum_k gamma_k nabla**k f(x), gamma_k = 1, 1/2, 5/12, 3/8, 251/720, 95/288, 19087/60480 |
| BDF from nabla series | sum_(j=1..k) nabla**j y_(n+1)/j = h*f_(n+1) (k-step backward differentiation formula, order k, from h*D = -ln(1 - nabla)); k = 1 backward Euler, k = 2: (3/2)*y_(n+1) - 2*y_n + (1/2)*y_(n-1) = h*f_(n+1) |
| Midpoint (cell-average) series: delta/(2*arcsinh(delta/2)) | integral(x-h/2..x+h/2) f(t) dt = h*(f + delta**2 f/24 - 17*delta**4 f/5760 + 367*delta**6 f/967680 - ...)  (since delta/D = h*delta/(h*D)) |

Powers, Compositions and Explicit Sums of Difference Operators:

Explicit Forward Difference: Delta**n f(x) = sum_(k=0..n) (-1)**(n-k) C(n,k) f(x + k*h); Delta**n f(x) = 0 for all x iff f is a polynomial of degree < n on the lattice (n = 1: constants)
Explicit Backward Difference: nabla**n f(x) = sum_(k=0..n) (-1)**k C(n,k) f(x - k*h)
Explicit Central Difference: delta**n f(x) = sum_(k=0..n) (-1)**k C(n,k) f(x + (n/2 - k)*h) (grid points x + j*h for even n, half-integer offsets for odd n)
Shift as Sum of Differences: f(x + n*h) = sum_(k=0..n) C(n,k) Delta**k f(x); f(x - n*h) = sum_(k=0..n) (-1)**k C(n,k) nabla**k f(x)
Relabelling of Forward and Backward Differences: nabla**n f(x) = Delta**n f(x - n*h) = Delta**n E**(-n) f(x); delta**n f(x) = Delta**n f(x - n*h/2)
Composition Law: Delta**m Delta**n = Delta**(m+n); the same for nabla, delta; Delta**m nabla**n = nabla**n Delta**m; Delta**n = E**n nabla**n; delta**(2n) = Delta**n nabla**n
Mean Value Theorem for Differences: f in C**n[x, x + n*h]: Delta**n f(x) = h**n f**(n)(xi) for some xi in (x, x + n*h); also Delta**n f(x) = h**n integral(0..n) M_n(t) f**(n)(x + t*h) dt with M_n the cardinal B-spline of order n (M_n >= 0, integral M_n = 1)
Peano Kernel Representation: Delta**n f(x) = integral f**(n)(t) K(t) dt, K(t) = h**(n-1)*M_n((t - x)/h), supported on [x, x + n*h]; hence \|Delta**n f(x)\| <= h**n * max \|f**(n)\| on [x, x + n*h]
Differences of Polynomials Lose Degree: if p has degree m and leading coefficient a_m then Delta p has degree m - 1 with leading coefficient m*h*a_m; Delta**m p = m! * h**m * a_m (constant) and Delta**(m+1) p = 0
Differences of Constants and Linear: Delta c = 0; Delta (a*x + b) = a*h; Delta**n (a*x + b) = 0 for n >= 2
Difference Operator Linearity: Delta(a*f + b*g) = a*Delta f + b*Delta g; the same for nabla, delta, mu, E (all linear, shift-invariant)

Product, Quotient and Chain Rules for Differences:

Product Rule (forward, two forms): Delta(f*g)(x) = f(x)*Delta g(x) + g(x+h)*Delta f(x) = f(x)*Delta g(x) + g(x)*Delta f(x) + Delta f(x)*Delta g(x)
Product Rule (backward): nabla(f*g)(x) = f(x)*nabla g(x) + g(x-h)*nabla f(x) = f*nabla g + g*nabla f - nabla f * nabla g
Product Rule (central): delta(f*g)(x) = mu f(x)*delta g(x) + mu g(x)*delta f(x); mu(f*g)(x) = mu f(x)*mu g(x) + delta f(x)*delta g(x)/4
Leibniz Rule for Delta**n: Delta**n (f*g)(x) = sum_(k=0..n) C(n,k) Delta**k f(x) * Delta**(n-k) g(x + k*h)
Leibniz Rule for nabla**n: nabla**n (f*g)(x) = sum_(k=0..n) C(n,k) nabla**k f(x) * nabla**(n-k) g(x - k*h)
Leibniz in Operator Form: Delta**n (f*g) = sum_(k=0..n) C(n,k) (Delta**k f) * (E**k Delta**(n-k) g); the extra shift E**k (absent in the differential Leibniz rule) vanishes as h -> 0
Quotient Rule (forward): Delta(f/g)(x) = (g(x)*Delta f(x) - f(x)*Delta g(x)) / (g(x)*g(x+h)) when g(x) != 0 and g(x+h) != 0
Quotient Rule (backward): nabla(f/g)(x) = (g(x)*nabla f(x) - f(x)*nabla g(x)) / (g(x)*g(x-h))
Quotient Rule (central): delta(f/g)(x) = (mu g(x)*delta f(x) - mu f(x)*delta g(x)) / (g(x + h/2)*g(x - h/2))
Reciprocal Rule: Delta(1/g)(x) = -Delta g(x) / (g(x)*g(x+h)); nabla(1/g)(x) = -nabla g(x)/(g(x)*g(x-h))
Chain Rule for Integer Inner Step: if G(n+1) - G(n) = m (positive integer) then Delta[f(G(n))] = sum_(k=1..m) C(m,k) Delta**k f (G(n)) (Newton series with unit step in f, exact)
Chain Rule for Affine Inner Function: Delta_h [f(a*x + b)] = (Delta_(a*h) f)(a*x + b); in general Delta_h**n [f(a*x+b)] = (Delta_(a*h)**n f)(a*x + b)
Chain Rule General Form: Delta [f(g(x))] = f(g(x) + Delta g(x)) - f(g(x)) = sum_(k>=1) f**(k)(g(x)) (Delta g(x))**k / k! (f analytic with convergent Taylor series); for a first-order estimate Delta[f o g] = f'(xi)*Delta g(x) with xi between g(x) and g(x+h) (mean value theorem)
Exponential Twist Rule: Delta**n (a**x f(x)) = a**x (a*E - 1)**n f(x) for step h = 1 and n >= 0; in particular Delta(a**x f(x)) = a**x (a*f(x+1) - f(x))
Multiplication by x: Delta(x*f(x)) = x*Delta f(x) + f(x + h)*h; Delta**n (x*f(x)) = x*Delta**n f(x) + n*h*Delta**(n-1) f(x + h)

Summation by Parts and Fundamental Theorems:

Fundamental Theorem of Summation Calculus: sum_(k=a..b-1) Delta F(k) = F(b) - F(a) (h = 1, integer a < b); sum_(k=a+1..b) nabla F(k) = F(b) - F(a); sum_(k=a..b-1) f(k) = F(b) - F(a) where Delta F = f
Summation by Parts (forward): sum_(k=a..b-1) f(k)*Delta g(k) = f(b)*g(b) - f(a)*g(a) - sum_(k=a..b-1) g(k+1)*Delta f(k)
Summation by Parts (backward): sum_(k=a+1..b) f(k)*nabla g(k) = f(b)*g(b) - f(a)*g(a) - sum_(k=a+1..b) g(k-1)*nabla f(k)
Abel Transformation: with A_k = sum_(j=0..k) a_j: sum_(k=0..n) a_k*b_k = A_n*b_n - sum_(k=0..n-1) A_k*(b_(k+1) - b_k)
Abel-Dirichlet Test: sum a_k*b_k converges if the partial sums A_n of (a_k) are bounded and (b_k) is monotone with b_k -> 0 (Dirichlet), or if sum a_k converges and (b_k) monotone bounded (Abel); follows from the Abel transformation
Discrete Green Identity (second difference): sum_(k=1..n-1) (f_k*(g_(k+1) - 2*g_k + g_(k-1)) - g_k*(f_(k+1) - 2*f_k + f_(k-1))) = (f_(n-1)*g_n - g_(n-1)*f_n) - (f_0*g_1 - g_0*f_1) (Lagrange identity for the second difference)
Telescoping Square Identity: sum_(k=0..n-1) (f_(k+1) - f_k)*(f_(k+1) + f_k) = f_n**2 - f_0**2 (telescoping of Delta(f**2) = Delta f * (f + E f), the discrete analogue of the integral of 2 f f')
Delta of Square: Delta(f**2) = (Delta f)*(f + E f) = 2*f*Delta f + (Delta f)**2; Delta(f*g) with g = f gives the discrete analogue of d(f**2) = 2 f df
Sum of Squares of Differences (Dirichlet energy): sum_(k=0..n-1) (Delta f_k)**2 = -sum_(k=1..n-1) f_k*delta**2 f_k + f_n*(f_n - f_(n-1)) - f_0*(f_1 - f_0) (discrete integration by parts for the energy)

==================== DIFFERENCES OF STANDARD FUNCTIONS, SEQUENCES AND FACTORIAL BASES ====================


Differences of Elementary Functions:

| function f(x), step h | difference (n >= 0 unless stated; checked numerically) |
|---|---|
| **Exponentials** | |
| Delta**n a**x | (a**h - 1)**n * a**x (a > 0); eigenfunction of Delta with eigenvalue a**h - 1 |
| nabla**n a**x | (1 - a**(-h))**n * a**x |
| delta**n a**x | (a**(h/2) - a**(-h/2))**n * a**x = (2*sinh(h*ln(a)/2))**n * a**x |
| mu a**x | ((a**(h/2) + a**(-h/2))/2) * a**x = cosh(h*ln(a)/2) * a**x |
| Delta**n e**(a*x) | (e**(a*h) - 1)**n * e**(a*x) (any complex a) |
| delta**n e**(a*x) | (2*sinh(a*h/2))**n * e**(a*x) |
| Delta**n (-1)**j (sequence) | (-2)**n * (-1)**j (alternating sequence, eigenvalue -2) |
| Delta**n (e**(a*x) sin(b*x)) | Im[(e**((a + i*b)*h) - 1)**n * e**((a + i*b)*x)] (damped/growing sinusoid; real a, b) |
| **Circular functions** | |
| Delta**n sin(a*x + b) | (2*sin(a*h/2))**n * sin(a*x + b + n*(a*h + pi)/2) |
| Delta**n cos(a*x + b) | (2*sin(a*h/2))**n * cos(a*x + b + n*(a*h + pi)/2) |
| nabla**n sin(a*x + b) | (2*sin(a*h/2))**n * sin(a*x + b + n*(pi - a*h)/2) |
| nabla**n cos(a*x + b) | (2*sin(a*h/2))**n * cos(a*x + b + n*(pi - a*h)/2) |
| delta**n sin(a*x + b) | (2*sin(a*h/2))**n * sin(a*x + b + n*pi/2) (the n-th central difference rotates the phase by pi/2 per step; delta sin = 2*sin(a*h/2) cos(a*x+b)) |
| delta**n cos(a*x + b) | (2*sin(a*h/2))**n * cos(a*x + b + n*pi/2) |
| mu sin(a*x + b), mu cos(a*x + b) | cos(a*h/2) sin(a*x + b), cos(a*h/2) cos(a*x + b) (mu**n multiplies by cos(a*h/2)**n) |
| Delta**n cosh(a*x + b) | ((e**(a*h) - 1)**n * e**(a*x+b) + (e**(-a*h) - 1)**n * e**(-a*x-b))/2 |
| delta**n sinh(a*x + b) | (2*sinh(a*h/2))**n * sinh(a*x + b) (n even), (2*sinh(a*h/2))**n * cosh(a*x + b) (n odd) |
| delta**n cosh(a*x + b) | (2*sinh(a*h/2))**n * cosh(a*x + b) (n even), (2*sinh(a*h/2))**n * sinh(a*x + b) (n odd) |
| **Powers and falling or rising factorial functions** | |
| Delta x**2, Delta**2 x**2 | 2*x*h + h**2, 2*h**2 (Delta**n x**2 = 0 for n >= 3) |
| Delta x**3, Delta**2 x**3, Delta**3 x**3 | 3*h*x**2 + 3*h**2*x + h**3, 6*h**2*x + 6*h**3, 6*h**3 |
| Delta x**4 .. Delta**4 x**4 | 4*h*x**3 + 6*h**2*x**2 + 4*h**3*x + h**4; 12*h**2*x**2 + 24*h**3*x + 14*h**4; 24*h**3*x + 36*h**4; 24*h**4 |
| Delta**n x^falling(m) (x^falling(m) = x(x-1)...(x-m+1)) | m!/(m-n)! * x^falling(m-n) for n <= m, 0 for n > m; with step h: Delta_h x^falling_h(m) = m*h*x^falling_h(m-1), x^falling_h(m) = x(x-h)...(x-(m-1)h) |
| Delta**n x^rising(m) (x^rising(m) = x(x+1)...(x+m-1)) | m!/(m-n)! * (x+n)^rising(m-n) for n <= m, 0 for n > m; in particular Delta x^rising(m) = m*(x+1)^rising(m-1) |
| nabla**n x^rising(m) | m!/(m-n)! * x^rising(m-n) for n <= m (nabla x^rising(m) = m*x^rising(m-1)); nabla**n x^falling(m) = m!/(m-n)! * (x-n)^falling(m-n) |
| Delta x^falling(-m), x^falling(-m) = 1/((x+1)(x+2)...(x+m)), m >= 1 | -m * x^falling(-m-1) (the falling-factorial rule Delta x^falling(m) = m x^falling(m-1) extends to negative integer m); Delta**n x^falling(-m) = (-1)**n * m^rising(n) / ((x+1)...(x+m+n)) |
| **Binomial coefficients, reciprocals and harmonic numbers** | |
| Delta**n C(x, k) | C(x, k - n) (Pascal rule Delta C(x,k) = C(x, k-1), h = 1; zero for n > k); with real x via C(x,k) = x^falling(k)/k! |
| nabla**n C(x, k) | C(x - n, k - n) (nabla C(x,k) = C(x-1, k-1)) |
| Delta**n (1/x), h = 1 | (-1)**n n! / (x(x+1)...(x+n)) = (-1)**n n!/x^rising(n+1) |
| Delta_h**n (1/x), step h | (-1)**n n! h**n / (x(x+h)(x+2h)...(x+n*h)) |
| Delta**n ln(x) | sum_(k=0..n) (-1)**(n-k) C(n,k) ln(x + k*h) = ln prod_k (x + k*h)**((-1)**(n-k) C(n,k)); Delta ln x = ln(1 + h/x); asymptotically (-1)**(n-1) (n-1)! h**n / x**n (x -> inf) |
| Delta ln Gamma(x), Delta Gamma(x), Delta psi(x) | ln x; (x - 1)*Gamma(x); 1/x (h = 1; psi = digamma); hence Delta**n psi(x) = Delta**(n-1) (1/x) and Delta psi**(k)(x) = (-1)**k k! / x**(k+1) |
| Delta [Gamma(x + a)/Gamma(x + b)] | (a - b) * Gamma(x + a)/Gamma(x + b + 1) (h = 1; a, b not poles); gives the n-th difference Delta**n [Gamma(x+a)/Gamma(x+b)] = (a-b)^falling(n) Gamma(x+a)/Gamma(x+b+n) |
| Delta H_x, Delta**n H_x | Delta H_x = 1/(x+1) (H_x = psi(x+1) + gamma, h = 1); Delta**n H_x = (-1)**(n-1) (n-1)!/((x+1)(x+2)...(x+n)) for n >= 1; at x = 0: Delta**n H_0 = (-1)**(n-1)/n |
| Delta H_x**(2), Delta(x*H_x), sum of harmonic numbers | Delta H_x**(2) = 1/(x+1)**2; Delta(x H_x) = H_x + 1; sum_(k=0..n-1) H_k = n*H_n - n (check: n = 3: 0 + 1 + 3/2 = 5/2 = 3*(11/6) - 3 ... = 5/2) |
| **Geometric and polynomial times exponential** | |
| Delta(x*r**x), h = 1 | r**x * ((r - 1)*x + r); Delta**n (x*r**x) = r**x*(r-1)**(n-1)*((r-1)*x + n*r) |
| Sigma r**x (indefinite sum, r != 1, h = 1) | r**x/(r - 1) + C; sum_(k=a..b-1) r**k = (r**b - r**a)/(r - 1) |
| Sigma x*r**x (r != 1, h = 1) | r**x*(x/(r - 1) - r/(r - 1)**2) + C; for r = 1: Sigma x = x*(x-1)/2 = C(x,2) |

Falling and Rising Factorial Basis:

Falling Factorial Definition: x^falling(n) = x(x-1)(x-2)...(x-n+1) (n factors, x^falling(0) = 1), also written x_(n) or (x)_n; x^falling(n) = n!*C(x,n); with step h: x^falling_h(n) = x(x-h)...(x-(n-1)h)
Rising Factorial Definition: x^rising(n) = x(x+1)...(x+n-1) = (x)^(n) = Gamma(x+n)/Gamma(x) (Pochhammer symbol (x)_n in the special-function literature); x^rising(n) = (-1)**n (-x)^falling(n) = (x+n-1)^falling(n)
Falling Factorial Differences: Delta x^falling(n) = n*x^falling(n-1), nabla x^falling(n) = n*(x-1)^falling(n-1); Delta**k x^falling(n) = n^falling(k) x^falling(n-k)
Antidifference of Falling Factorials: Sigma x^falling(n) = x^falling(n+1)/(n+1) + C (n != -1); sum_(k=a..b-1) k^falling(n) = (b^falling(n+1) - a^falling(n+1))/(n+1); n = -1: Sigma 1/(x+1) = psi(x+1) = H_x + const
Newton Series (forward): f(x) = sum_(k>=0) Delta**k f(0) * C(x,k) (h = 1; exact for polynomials of degree d with k <= d, and for any f on x = 0, 1, 2, ... as a finite sum f(n) = sum_(k=0..n) C(n,k) Delta**k f(0)); the finite-difference analogue of the Maclaurin series
Newton Series Uniqueness: a function on the nonnegative integers has exactly one expansion f(n) = sum_(k=0..n) a_k*C(n,k), with a_k = Delta**k f(0) = sum_(j=0..k) (-1)**(k-j) C(k,j) f(j) (binomial transform pair; the inverse is f(n) = sum C(n,k) a_k)
Binomial Transform Involution: if b_n = sum_(k=0..n) (-1)**k C(n,k) a_k then a_n = sum_(k=0..n) (-1)**k C(n,k) b_k (the signed binomial transform is an involution; a_n -> (-1)**n Delta**n a_0 pair)
Stirling Number Definition (second kind): S(n,k) = number of partitions of an n-set into k nonempty blocks = (1/k!) sum_(j=0..k) (-1)**(k-j) C(k,j) j**n = Delta**k [x**n] at x = 0 divided by k!
Stirling Basis Change (powers to falling): x**n = sum_(k=0..n) S(n,k) x^falling(k); equivalently Delta**k x**n at x = 0 equals k! S(n,k) (Newton series of x**n)
Stirling Basis Change (falling to powers): x^falling(n) = sum_(k=0..n) s(n,k) x**k with s(n,k) = (-1)**(n-k) c(n,k), c(n,k) = unsigned Stirling numbers of the first kind (permutations of n with k cycles)
Rising Factorial to Powers: x^rising(n) = sum_(k=0..n) c(n,k) x**k (unsigned first-kind numbers, all terms positive); generating polynomial of cycles: x^rising(n) = sum over permutations of x**cycles
Powers to Rising Factorials: x**n = sum_(k=0..n) (-1)**(n-k) S(n,k) x^rising(k)
Lah Numbers (rising to falling): x^rising(n) = sum_(k=1..n) L(n,k) x^falling(k) with L(n,k) = C(n-1,k-1) n!/k! (unsigned Lah numbers); L(n,k) counts partitions of an n-set into k nonempty ordered lists
Stirling Inversion Orthogonality: sum_(k) S(n,k) s(k,m) = sum_(k) s(n,k) S(k,m) = delta_(n,m) (the matrices of Stirling numbers of the first (signed) and second kind are mutually inverse lower triangular matrices)
Stirling Recurrences (both kinds): S(n,k) = k*S(n-1,k) + S(n-1,k-1); c(n,k) = (n-1)*c(n-1,k) + c(n-1,k-1); s(n,k) = -(n-1)*s(n-1,k) + s(n-1,k-1); boundary values S(0,0) = c(0,0) = 1, S(n,0) = c(n,0) = 0 for n >= 1
Stirling Row Sum Identities: sum_k S(n,k) = B_n (Bell number); sum_k c(n,k) = n!; sum_k s(n,k) = 0 for n >= 2 (x^falling(n) at x = 1); sum_k s(n,k)*(-1)**k = (-1)**n n! (x^falling(n) at x = -1)
Stirling Generating Functions: sum_(n>=k) S(n,k) t**n/n! = (e**t - 1)**k/k!; sum_(n>=k) s(n,k) t**n/n! = (ln(1+t))**k/k!; sum_(n>=k) c(n,k) t**n/n! = (-ln(1-t))**k/k!; sum_n S(n,k) t**n = t**k / ((1-t)(1-2t)...(1-k*t))
Stirling Numbers via Differences: k! S(n,k) = Delta**k x**n at x = 0 = sum_(j=0..k) (-1)**(k-j) C(k,j) j**n; Dobinski: B_n = (1/e) sum_(k>=0) k**n/k!
Binomial Difference Sum (Euler): sum_(k=0..n) (-1)**k C(n,k) k**m = 0 for 0 <= m < n, = (-1)**n n! for m = n, = (-1)**n n! S(m,n) for m >= n (x**m through the falling basis); also sum (-1)**k C(n,k) = 0 (n >= 1)
Reciprocal Binomial Alternating Sum: sum_(k=0..n) (-1)**k C(n,k)/(x + k) = n!/(x(x+1)...(x+n)) (x not in {0, -1, ..., -n}; partial fractions of Delta**n of 1/x); sum_(k=0..n) (-1)**k C(n,k)/(k+1) = 1/(n+1)
Harmonic Binomial Sum: sum_(k=1..n) (-1)**k C(n,k) H_k = -1/n (n >= 1), equivalent to Delta**n H_0 = (-1)**(n-1)/n; its binomial inverse: sum_(k=1..n) (-1)**(k-1) C(n,k)/k = H_n
Rao Uppuluri-Carpenter Numbers: sum_(k=0..n) (-1)**(n-k) C(n,k) B_k = Delta**n B at 0 = number of partitions of an n-set with no singleton block: 1, 0, 1, 1, 4, 11, 41, 162 (n = 0..7); inverse binomial transform of the Bell numbers
Derangement Numbers as Differences: Delta**n x! at x = 0 = sum_(k=0..n) (-1)**(n-k) C(n,k) k! = D_n (derangements of n objects: 1, 0, 1, 2, 9, 44, 265, ...)

Basis Conversion Tables:

| polynomial | expansion (exact; checked by polynomial arithmetic) |
|---|---|
| **x**n in falling factorials (coefficients S(n,k))** | |
| x**1 | x^falling(1) |
| x**2 | x^falling(1) + x^falling(2) |
| x**3 | x^falling(1) + 3*x^falling(2) + x^falling(3) |
| x**4 | x^falling(1) + 7*x^falling(2) + 6*x^falling(3) + x^falling(4) |
| x**5 | x^falling(1) + 15*x^falling(2) + 25*x^falling(3) + 10*x^falling(4) + x^falling(5) |
| x**6 | x^falling(1) + 31*x^falling(2) + 90*x^falling(3) + 65*x^falling(4) + 15*x^falling(5) + x^falling(6) |
| x**7 | x^falling(1) + 63*x^falling(2) + 301*x^falling(3) + 350*x^falling(4) + 140*x^falling(5) + 21*x^falling(6) + x^falling(7) |
| x**8 | x^falling(1) + 127*x^falling(2) + 966*x^falling(3) + 1701*x^falling(4) + 1050*x^falling(5) + 266*x^falling(6) + 28*x^falling(7) + x^falling(8) |
| x**9 | x^falling(1) + 255*x^falling(2) + 3025*x^falling(3) + 7770*x^falling(4) + 6951*x^falling(5) + 2646*x^falling(6) + 462*x^falling(7) + 36*x^falling(8) + x^falling(9) |
| x**10 | x^falling(1) + 511*x^falling(2) + 9330*x^falling(3) + 34105*x^falling(4) + 42525*x^falling(5) + 22827*x^falling(6) + 5880*x^falling(7) + 750*x^falling(8) + 45*x^falling(9) + x^falling(10) |
| x**11 | x^falling(1) + 1023*x^falling(2) + 28501*x^falling(3) + 145750*x^falling(4) + 246730*x^falling(5) + 179487*x^falling(6) + 63987*x^falling(7) + 11880*x^falling(8) + 1155*x^falling(9) + 55*x^falling(10) + x^falling(11) |
| x**12 | x^falling(1) + 2047*x^falling(2) + 86526*x^falling(3) + 611501*x^falling(4) + 1379400*x^falling(5) + 1323652*x^falling(6) + 627396*x^falling(7) + 159027*x^falling(8) + 22275*x^falling(9) + 1705*x^falling(10) + 66*x^falling(11) + x^falling(12) |
| **x^falling(n) in powers (signed Stirling numbers of the first kind)** | |
| x^falling(2) | x**2 - x |
| x^falling(3) | x**3 - 3*x**2 + 2*x |
| x^falling(4) | x**4 - 6*x**3 + 11*x**2 - 6*x |
| x^falling(5) | x**5 - 10*x**4 + 35*x**3 - 50*x**2 + 24*x |
| x^falling(6) | x**6 - 15*x**5 + 85*x**4 - 225*x**3 + 274*x**2 - 120*x |
| x^falling(7) | x**7 - 21*x**6 + 175*x**5 - 735*x**4 + 1624*x**3 - 1764*x**2 + 720*x |
| x^falling(8) | x**8 - 28*x**7 + 322*x**6 - 1960*x**5 + 6769*x**4 - 13132*x**3 + 13068*x**2 - 5040*x |
| x^falling(9) | x**9 - 36*x**8 + 546*x**7 - 4536*x**6 + 22449*x**5 - 67284*x**4 + 118124*x**3 - 109584*x**2 + 40320*x |
| x^falling(10) | x**10 - 45*x**9 + 870*x**8 - 9450*x**7 + 63273*x**6 - 269325*x**5 + 723680*x**4 - 1172700*x**3 + 1026576*x**2 - 362880*x |
| **x^rising(n) in powers (unsigned Stirling numbers of the first kind)** | |
| x^rising(2) | x**2 + x |
| x^rising(3) | x**3 + 3*x**2 + 2*x |
| x^rising(4) | x**4 + 6*x**3 + 11*x**2 + 6*x |
| x^rising(5) | x**5 + 10*x**4 + 35*x**3 + 50*x**2 + 24*x |
| x^rising(6) | x**6 + 15*x**5 + 85*x**4 + 225*x**3 + 274*x**2 + 120*x |
| x^rising(7) | x**7 + 21*x**6 + 175*x**5 + 735*x**4 + 1624*x**3 + 1764*x**2 + 720*x |
| x^rising(8) | x**8 + 28*x**7 + 322*x**6 + 1960*x**5 + 6769*x**4 + 13132*x**3 + 13068*x**2 + 5040*x |
| **x**n in rising factorials** | |
| x**2 | -x^rising(1) + x^rising(2) |
| x**3 | x^rising(1) - 3*x^rising(2) + x^rising(3) |
| x**4 | -x^rising(1) + 7*x^rising(2) - 6*x^rising(3) + x^rising(4) |
| x**5 | x^rising(1) - 15*x^rising(2) + 25*x^rising(3) - 10*x^rising(4) + x^rising(5) |
| x**6 | -x^rising(1) + 31*x^rising(2) - 90*x^rising(3) + 65*x^rising(4) - 15*x^rising(5) + x^rising(6) |
| x**7 | x^rising(1) - 63*x^rising(2) + 301*x^rising(3) - 350*x^rising(4) + 140*x^rising(5) - 21*x^rising(6) + x^rising(7) |
| x**8 | -x^rising(1) + 127*x^rising(2) - 966*x^rising(3) + 1701*x^rising(4) - 1050*x^rising(5) + 266*x^rising(6) - 28*x^rising(7) + x^rising(8) |
| **x^rising(n) in falling factorials (Lah numbers)** | |
| x^rising(2) | 2*x^falling(1) + 1*x^falling(2) |
| x^rising(3) | 6*x^falling(1) + 6*x^falling(2) + 1*x^falling(3) |
| x^rising(4) | 24*x^falling(1) + 36*x^falling(2) + 12*x^falling(3) + 1*x^falling(4) |
| x^rising(5) | 120*x^falling(1) + 240*x^falling(2) + 120*x^falling(3) + 20*x^falling(4) + 1*x^falling(5) |
| x^rising(6) | 720*x^falling(1) + 1800*x^falling(2) + 1200*x^falling(3) + 300*x^falling(4) + 30*x^falling(5) + 1*x^falling(6) |
| x^rising(7) | 5040*x^falling(1) + 15120*x^falling(2) + 12600*x^falling(3) + 4200*x^falling(4) + 630*x^falling(5) + 42*x^falling(6) + 1*x^falling(7) |
| x^rising(8) | 40320*x^falling(1) + 141120*x^falling(2) + 141120*x^falling(3) + 58800*x^falling(4) + 11760*x^falling(5) + 1176*x^falling(6) + 56*x^falling(7) + 1*x^falling(8) |
| **Special values of Stirling numbers** | |
| S(n,1), S(n,2), S(n,3) | 1; 2**(n-1) - 1; (3**n - 3*2**n + 3)/6 |
| S(n,n-1), S(n,n-2), S(n,n-3) | C(n,2); C(n,3) + 3*C(n,4); C(n,4) + 10*C(n,5) + 15*C(n,6) |
| c(n,1), c(n,2) | (n-1)!; (n-1)! * H_(n-1) (H = harmonic number) |
| c(n,n-1), c(n,n-2), c(n,n-3) | C(n,2); (3n-1)*C(n,3)/4; C(n,2)*C(n,4) |
| **Bell numbers B_n = sum_k S(n,k)** | |
| B_0 .. B_12 | 1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147, 115975, 678570, 4213597 |
| **Binomial transform pairs** | |
| Delta**n at 0 of 2**k, 3**k, r**k | 1; 2**n; (r - 1)**n |
| Newton series of k, k**2, k**3 (Delta**n at 0 as coefficients of C(k,n)) | k = C(k,1); k**2 = C(k,1) + 2*C(k,2); k**3 = C(k,1) + 6*C(k,2) + 6*C(k,3) |

Difference Table First Entries:

| sequence a_k (k >= 0) | Delta**n a_0 for n = 0, 1, 2, ... (exact) |
|---|---|
| **Polynomial and combinatorial sequences** | |
| k**2 | 0, 1, 2, then 0 |
| k**3 | 0, 1, 6, 6, then 0 |
| k**4 | 0, 1, 14, 36, 24, then 0 |
| k**5 | 0, 1, 30, 150, 240, 120, then 0 |
| k(k+1)/2 (triangular) | 0, 1, 1, then 0 |
| C(k+2,3) (tetrahedral) | 0, 1, 2, 1, then 0 |
| Fibonacci F_k | 0, 1, -1, 2, -3, 5, -8, 13, -21, 34, -55, ... |
| Lucas L_k | 2, -1, 3, -4, 7, -11, 18, -29, 47, -76, 123, ... |
| k! | 1, 0, 1, 2, 9, 44, 265, 1854, 14833, 133496, 1334961, ... |
| Catalan C_k = C(2k,k)/(k+1) (differences are the Riordan numbers) | 1, 0, 1, 1, 3, 6, 15, 36, 91, 232, 603, ... |
| Bell B_k | 1, 0, 1, 1, 4, 11, 41, 162, 715, 3425, 17722, ... |
| central binomial C(2k,k) (differences are the central trinomial coefficients) | 1, 1, 3, 7, 19, 51, 141, 393, 1107, 3139, 8953, ... |
| derangements D_k | 1, -1, 2, -2, 8, 8, 112, 656, 5504, 49024, 491264, ... |
| 2**k - 1 | 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, ... |
| k*2**k | 0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, ... |
| (-1)**k*k | 0, -1, 4, -12, 32, -80, 192, -448, 1024, -2304, 5120, ... |
| Motzkin M_k (differences are the Catalan numbers at even n, 0 at odd n) | 1, 0, 1, 0, 2, 0, 5, 0, 14, 0, 42, ... |
| 1/(k+1) | 1, -1/2, 1/3, -1/4, 1/5, -1/6, 1/7, -1/8, 1/9, -1/10, 1/11, ... |
| H_k (harmonic) | 0, 1, -1/2, 1/3, -1/4, 1/5, -1/6, 1/7, -1/8, 1/9, -1/10, ... |
| Fibonacci and Lucas closed forms | Delta**n F_k = F_(k-n), Delta**n L_k = L_(k-n) (extended to negative index by F_(-m) = (-1)**(m+1) F_m, L_(-m) = (-1)**m L_m); hence Delta**n F_0 = (-1)**(n+1) F_n, Delta**n L_0 = (-1)**n L_n |

==================== INTERPOLATION FORMULAS AND DIVIDED DIFFERENCES ====================


Interpolation Formulas on Equally Spaced Nodes:

Setting and Notation: nodes x_j = x_0 + j*h, f_j = f(x_j), interpolation point x = x_0 + p*h (p real, the fractional index); Delta**k f_j, nabla**k f_j, delta**k f_j denote tabulated differences; every formula below is the unique interpolation polynomial through its stated node set (so a formula truncated after term k reproduces polynomials of degree <= number of nodes - 1 exactly)
Newton Forward Formula: f(x_0 + p*h) = sum_(k=0..n) C(p,k) Delta**k f_0 + R_n, R_n = h**(n+1) * p(p-1)...(p-n)/(n+1)! * f**(n+1)(xi) (xi in the hull of x_0..x_n and x); nodes x_0..x_n
Newton Backward Formula: f(x_n + p*h) = sum_(k=0..n) C(p+k-1,k) nabla**k f_n + R_n, C(p+k-1,k) = p(p+1)...(p+k-1)/k!, R_n = h**(n+1) * p(p+1)...(p+n)/(n+1)! * f**(n+1)(xi); nodes x_0..x_n (usually p <= 0 near the end of the table)
Gauss Forward Formula: f_p = f_0 + C(p,1) Delta f_0 + C(p,2) Delta**2 f_(-1) + C(p+1,3) Delta**3 f_(-1) + C(p+1,4) Delta**4 f_(-2) + C(p+2,5) Delta**5 f_(-2) + ... (general term C(p + floor((k-1)/2), k) Delta**k f_(-floor(k/2))); nodes added in the order 0, 1, -1, 2, -2, ...
Gauss Backward Formula: f_p = f_0 + C(p,1) Delta f_(-1) + C(p+1,2) Delta**2 f_(-1) + C(p+1,3) Delta**3 f_(-2) + C(p+2,4) Delta**4 f_(-2) + C(p+2,5) Delta**5 f_(-3) + ... (general term C(p + floor(k/2), k) Delta**k f_(-ceil(k/2))); nodes added in the order 0, -1, 1, -2, 2, ...
Stirling Formula: f_p = f_0 + p*mu*delta f_0 + (p**2/2!)*delta**2 f_0 + (p(p**2-1)/3!)*mu*delta**3 f_0 + (p**2(p**2-1)/4!)*delta**4 f_0 + (p(p**2-1)(p**2-4)/5!)*mu*delta**5 f_0 + ...; arithmetic mean of Gauss forward and backward; truncated after delta**(2m) it interpolates the 2m+1 nodes x_(-m)..x_m; best for \|p\| <= 1/4 (coefficients smallest)
Bessel Formula: f_p = mu f_(1/2) + (p - 1/2) delta f_(1/2) + (p(p-1)/2!) mu*delta**2 f_(1/2) + ((p-1/2)p(p-1)/3!) delta**3 f_(1/2) + ((p+1)p(p-1)(p-2)/4!) mu*delta**4 f_(1/2) + ((p-1/2)(p+1)p(p-1)(p-2)/5!) delta**5 f_(1/2) + ...; here mu f_(1/2) = (f_0 + f_1)/2; truncated after delta**(2m+1) it interpolates x_(-m)..x_(m+1); best for 1/4 <= p <= 3/4; at p = 1/2 all odd-difference terms vanish, giving the midpoint formula f_(1/2) = mu f_(1/2) - (1/8) mu*delta**2 f_(1/2) + (3/128) mu*delta**4 f_(1/2) - ...
Everett Formula: f_p = q f_0 + p f_1 + C(q+1,3) delta**2 f_0 + C(p+1,3) delta**2 f_1 + C(q+2,5) delta**4 f_0 + C(p+2,5) delta**4 f_1 + ... with q = 1 - p; general term E_(2m)(q) delta**(2m) f_0 + F_(2m)(p) delta**(2m) f_1, E_(2m)(q) = C(q+m,2m+1), F_(2m)(p) = C(p+m,2m+1); uses only even differences (Bessel with odd terms eliminated); truncated after delta**(2m) it interpolates x_(-m)..x_(m+1)
Laplace-Everett Formula: name for the Everett formula in the Laplace form f_p = q f_0 + p f_1 + sum_(m>=1) [C(q+m,2m+1) delta**(2m) f_0 + C(p+m,2m+1) delta**(2m) f_1]; it is the two-point (linear) interpolation in p corrected by even central differences, and is used in tables that tabulate only delta**2, delta**4 (Comrie throwback uses a modified second difference to absorb delta**4)
Everett from Bessel: Everett is obtained from Bessel by substituting delta**(2m+1) f_(1/2) = delta**(2m) f_1 - delta**(2m) f_0 and collecting even differences at each end; the two formulas agree identically (same nodes, same polynomial)
Interpolation Error for Central Formulas: if the formula is exact on node set S = {x_j}, error = f**(\|S\|)(xi)/\|S\|! * prod_(j in S) (x - x_j); for p fixed the product is smallest at the centre of S, which is why Stirling is used near p = 0, Bessel near p = 1/2
Which Formula Where (selection rule): Newton forward for x near the start of the table (p small and positive, needs differences at x_0); Newton backward for x near the end; Gauss forward/backward and Stirling for x in the middle with -1/4 <= p <= 1/4; Bessel for 1/4 <= p <= 3/4; Everett when only even differences are tabulated; always at the cost of needing 2m or 2m+1 neighbouring nodes
Derivative from Stirling and Bessel Series: f'(x_0) = (1/h)*(mu*delta f_0 - (1/6) mu*delta**3 f_0 + (1/30) mu*delta**5 f_0 - ...); f'(x_(1/2)) = (1/h)*(delta f_(1/2) - (1/24) delta**3 f_(1/2) + (3/640) delta**5 f_(1/2) - ...) (the central derivative series of the operator chapter, obtained by differentiating the Stirling and Bessel formulas at p = 0 and p = 1/2)
Inverse Interpolation: given y = f(x) between tabulated values, solve for p from a truncated Newton/Everett formula by fixed-point iteration p_(m+1) = (y - f_0 - sum_(k>=2) C(p_m,k) Delta**k f_0)/Delta f_0 (converges when \|Delta**2 f / Delta f\| is small), or interpolate x as a function of y by Lagrange/divided differences on the pairs (f_j, x_j) when f is monotone
Aitken-Neville Scheme: P_(i..i+k)(x) = ((x - x_i) P_(i+1..i+k)(x) - (x - x_(i+k)) P_(i..i+k-1)(x))/(x_(i+k) - x_i); builds the value of the interpolating polynomial at a single x in O(n**2) flops without forming coefficients; Neville is the same recursion tabulated by rows

Interpolation Coefficient Polynomials in p:

| coefficient | expanded polynomial in p (multiplying the stated difference) |
|---|---|
| **Newton forward coefficients C(p,k)** | |
| C(p,2) | (1/2)*p**2 - (1/2)*p |
| C(p,3) | (1/6)*p**3 - (1/2)*p**2 + (1/3)*p |
| C(p,4) | (1/24)*p**4 - (1/4)*p**3 + (11/24)*p**2 - (1/4)*p |
| C(p,5) | (1/120)*p**5 - (1/12)*p**4 + (7/24)*p**3 - (5/12)*p**2 + (1/5)*p |
| C(p,6) | (1/720)*p**6 - (1/48)*p**5 + (17/144)*p**4 - (5/16)*p**3 + (137/360)*p**2 - (1/6)*p |
| C(p,7) | (1/5040)*p**7 - (1/240)*p**6 + (5/144)*p**5 - (7/48)*p**4 + (29/90)*p**3 - (7/20)*p**2 + (1/7)*p |
| **Newton backward coefficients C(p+k-1,k)** | |
| C(p+1,2) | (1/2)*p**2 + (1/2)*p |
| C(p+2,3) | (1/6)*p**3 + (1/2)*p**2 + (1/3)*p |
| C(p+3,4) | (1/24)*p**4 + (1/4)*p**3 + (11/24)*p**2 + (1/4)*p |
| C(p+4,5) | (1/120)*p**5 + (1/12)*p**4 + (7/24)*p**3 + (5/12)*p**2 + (1/5)*p |
| C(p+5,6) | (1/720)*p**6 + (1/48)*p**5 + (17/144)*p**4 + (5/16)*p**3 + (137/360)*p**2 + (1/6)*p |
| C(p+6,7) | (1/5040)*p**7 + (1/240)*p**6 + (5/144)*p**5 + (7/48)*p**4 + (29/90)*p**3 + (7/20)*p**2 + (1/7)*p |
| **Gauss forward coefficients C(p+floor((k-1)/2),k)** | |
| k = 2: multiplies Delta**2 f_(-1) | (1/2)*x**2 - (1/2)*x |
| k = 3: multiplies Delta**3 f_(-1) | (1/6)*x**3 - (1/6)*x |
| k = 4: multiplies Delta**4 f_(-2) | (1/24)*x**4 - (1/12)*x**3 - (1/24)*x**2 + (1/12)*x |
| k = 5: multiplies Delta**5 f_(-2) | (1/120)*x**5 - (1/24)*x**3 + (1/30)*x |
| k = 6: multiplies Delta**6 f_(-3) | (1/720)*x**6 - (1/240)*x**5 - (1/144)*x**4 + (1/48)*x**3 + (1/180)*x**2 - (1/60)*x |
| k = 7: multiplies Delta**7 f_(-3) | (1/5040)*x**7 - (1/360)*x**5 + (7/720)*x**3 - (1/140)*x |
| k = 8: multiplies Delta**8 f_(-4) | (1/40320)*x**8 - (1/10080)*x**7 - (1/2880)*x**6 + (1/720)*x**5 + (7/5760)*x**4 - (7/1440)*x**3 - (1/1120)*x**2 + (1/280)*x |
| **Gauss backward coefficients C(p+floor(k/2),k)** | |
| k = 2: multiplies Delta**2 f_(-1) | (1/2)*p**2 + (1/2)*p |
| k = 3: multiplies Delta**3 f_(-2) | (1/6)*p**3 - (1/6)*p |
| k = 4: multiplies Delta**4 f_(-2) | (1/24)*p**4 + (1/12)*p**3 - (1/24)*p**2 - (1/12)*p |
| k = 5: multiplies Delta**5 f_(-3) | (1/120)*p**5 - (1/24)*p**3 + (1/30)*p |
| k = 6: multiplies Delta**6 f_(-3) | (1/720)*p**6 + (1/240)*p**5 - (1/144)*p**4 - (1/48)*p**3 + (1/180)*p**2 + (1/60)*p |
| k = 7: multiplies Delta**7 f_(-4) | (1/5040)*p**7 - (1/360)*p**5 + (7/720)*p**3 - (1/140)*p |
| k = 8: multiplies Delta**8 f_(-4) | (1/40320)*p**8 + (1/10080)*p**7 - (1/2880)*p**6 - (1/720)*p**5 + (7/5760)*p**4 + (7/1440)*p**3 - (1/1120)*p**2 - (1/280)*p |
| **Stirling coefficients** | |
| k = 2: multiplies delta**2 f_0 | (1/2)*p**2 |
| k = 3: multiplies mu*delta**3 f_0 | (1/6)*p**3 - (1/6)*p |
| k = 4: multiplies delta**4 f_0 | (1/24)*p**4 - (1/24)*p**2 |
| k = 5: multiplies mu*delta**5 f_0 | (1/120)*p**5 - (1/24)*p**3 + (1/30)*p |
| k = 6: multiplies delta**6 f_0 | (1/720)*p**6 - (1/144)*p**4 + (1/180)*p**2 |
| k = 7: multiplies mu*delta**7 f_0 | (1/5040)*p**7 - (1/360)*p**5 + (7/720)*p**3 - (1/140)*p |
| k = 8: multiplies delta**8 f_0 | (1/40320)*p**8 - (1/2880)*p**6 + (7/5760)*p**4 - (1/1120)*p**2 |
| **Bessel coefficients** | |
| k = 1: multiplies delta**1 f_(1/2) | p - 1/2 |
| k = 2: multiplies mu*delta**2 f_(1/2) | (1/2)*p**2 - (1/2)*p |
| k = 3: multiplies delta**3 f_(1/2) | (1/6)*p**3 - (1/4)*p**2 + (1/12)*p |
| k = 4: multiplies mu*delta**4 f_(1/2) | (1/24)*p**4 - (1/12)*p**3 - (1/24)*p**2 + (1/12)*p |
| k = 5: multiplies delta**5 f_(1/2) | (1/120)*p**5 - (1/48)*p**4 + (1/48)*p**2 - (1/120)*p |
| k = 6: multiplies mu*delta**6 f_(1/2) | (1/720)*p**6 - (1/240)*p**5 - (1/144)*p**4 + (1/48)*p**3 + (1/180)*p**2 - (1/60)*p |
| k = 7: multiplies delta**7 f_(1/2) | (1/5040)*p**7 - (1/1440)*p**6 - (1/1440)*p**5 + (1/288)*p**4 - (1/1440)*p**3 - (1/360)*p**2 + (1/840)*p |
| k = 8: multiplies mu*delta**8 f_(1/2) | (1/40320)*p**8 - (1/10080)*p**7 - (1/2880)*p**6 + (1/720)*p**5 + (7/5760)*p**4 - (7/1440)*p**3 - (1/1120)*p**2 + (1/280)*p |
| **Everett coefficients E_(2m)(q) = C(q+m,2m+1), F_(2m)(p) = C(p+m,2m+1)** | |
| m = 1: C(t+1,3), t = q or p, multiplies delta**2 f_0 (t = q) and delta**2 f_1 (t = p) | (1/6)*t**3 - (1/6)*t |
| m = 2: C(t+2,5), t = q or p, multiplies delta**4 f_0 (t = q) and delta**4 f_1 (t = p) | (1/120)*t**5 - (1/24)*t**3 + (1/30)*t |
| m = 3: C(t+3,7), t = q or p, multiplies delta**6 f_0 (t = q) and delta**6 f_1 (t = p) | (1/5040)*t**7 - (1/360)*t**5 + (7/720)*t**3 - (1/140)*t |
| m = 4: C(t+4,9), t = q or p, multiplies delta**8 f_0 (t = q) and delta**8 f_1 (t = p) | (1/362880)*t**9 - (1/12096)*t**7 + (13/17280)*t**5 - (41/18144)*t**3 + (1/630)*t |
| m = 5: C(t+5,11), t = q or p, multiplies delta**10 f_0 (t = q) and delta**10 f_1 (t = p) | (1/39916800)*t**11 - (1/725760)*t**9 + (31/1209600)*t**7 - (139/725760)*t**5 + (479/907200)*t**3 - (1/2772)*t |

Divided Differences:

Divided Difference Definition: f[x_0] = f(x_0); f[x_0,...,x_k] = (f[x_1,...,x_k] - f[x_0,...,x_(k-1)])/(x_k - x_0) for distinct nodes (the order of nodes is arbitrary by symmetry)
Explicit Sum Formula: f[x_0,...,x_k] = sum_(j=0..k) f(x_j) / prod_(i != j) (x_j - x_i) = sum_j f(x_j)/omega'(x_j), omega(x) = prod_(i=0..k)(x - x_i); also the leading coefficient of the degree-k interpolating polynomial
Symmetry: f[x_0,...,x_k] is a symmetric function of its k+1 arguments; it is also linear in f; f[x_0..x_k] = 0 for all nodes iff the k+1 values lie on a polynomial of degree < k
Newton Form of the Interpolating Polynomial: p_n(x) = sum_(k=0..n) f[x_0,...,x_k] prod_(i=0..k-1) (x - x_i); adding a node x_(n+1) adds only the term f[x_0..x_(n+1)] prod_(i<=n)(x - x_i) (incremental construction in O(n) work per node)
Interpolation Error in Divided Differences: f(x) - p_n(x) = f[x_0,...,x_n,x] prod_(i=0..n) (x - x_i) = f**(n+1)(xi)/(n+1)! prod_(i=0..n)(x - x_i), xi in the hull of x_0..x_n and x (f in C**(n+1))
Mean Value Theorem for Divided Differences: f[x_0,...,x_k] = f**(k)(xi)/k! for some xi in (min x_i, max x_i) when f in C**k; consequently f[x,...,x] (k+1 equal nodes) = f**(k)(x)/k! (confluent case, defines divided differences with repeated nodes)
Hermite-Genocchi Formula: f[x_0,...,x_k] = integral over the standard simplex {t_i >= 0, t_1 + ... + t_k <= 1} of f**(k)(t_0 x_0 + t_1 x_1 + ... + t_k x_k) dt_1...dt_k with t_0 = 1 - sum_(i>=1) t_i (f in C**k; valid also with repeated nodes; volume of the simplex 1/k!)
Peano-Curry-Schoenberg Representation: f[x_0,...,x_k] = (1/k!) integral M(t \| x_0,...,x_k) f**(k)(t) dt with M the B-spline of order k (degree k-1) on the knots x_0..x_k, M >= 0, integral M = 1
Leibniz Rule for Divided Differences: (f*g)[x_0,...,x_k] = sum_(j=0..k) f[x_0,...,x_j] * g[x_j,...,x_k] (Steffensen; the discrete analogue of the product rule)
Divided Differences of Monomials: x**n [x_0,...,x_k] = h_(n-k)(x_0,...,x_k) (complete homogeneous symmetric polynomial of degree n-k in the k+1 nodes) for n >= k, and 0 for n < k; in particular x**k [x_0..x_k] = 1
Divided Difference of the Reciprocal: (1/x)[x_0,...,x_k] = (-1)**k / (x_0 x_1 ... x_k); more generally (1/(z - x))[x_0,...,x_k] = 1/prod_(i=0..k)(z - x_i) (the Cauchy kernel; basis of partial-fraction and Pade interpolation)
Divided Differences of Exponentials: e**(a x) [x_0,...,x_k] = a**k e**(a x_0) * integral over the simplex of e**(a sum t_i (x_i - x_0)) dt (Hermite-Genocchi); for equispaced nodes x_j = x_0 + j*h: e**(a x)[x_0..x_k] = ((e**(a h) - 1)/h)**k e**(a x_0)/k!
Divided Differences and Equally Spaced Differences: for x_j = x_0 + j*h: f[x_0,...,x_k] = Delta**k f_0/(k! h**k) = nabla**k f_k/(k! h**k) = delta**k f_(k/2)/(k! h**k)
Derivative Weights from Divided Differences: the unique weights w_j with sum_j w_j f(x_j) = f**(n-1)(x) for all polynomials of degree <= n-1 on n nodes are w_j = (n-1)!/prod_(i != j)(x_j - x_i), i.e. (n-1)! f[x_0..x_(n-1)] written out; the highest derivative available from n nodes (the weights chapter shows the same numbers from Fornberg's algorithm)
Divided Difference as Derivative of Interpolant: differentiating the Newton form: p_n'(x) = sum_(k=1..n) f[x_0..x_k] d/dx prod_(i<k)(x - x_i); in general p_n**(k)(x) = k! * p_n[x,...,x] with k+1 copies of x (confluent divided difference of the interpolating polynomial)
Partial Derivative Rule: partial/partial x_0 of f[x_0,...,x_k] = f[x_0,x_0,x_1,...,x_k] (differentiation with respect to a node adds that node once more)
Divided Difference Table Algorithm: tabulate columns f[x_i], f[x_i,x_(i+1)], ..., in n(n+1)/2 divisions and n(n+1) subtractions; evaluation of the Newton form by nested (Horner-like) multiplication in n multiplications; Leja or increasing-distance ordering of the nodes stabilises the evaluation
Divided Differences and Derivatives of Order k: k! f[x_0,...,x_k] approximates f**(k) with f**(k)(xi) = k! f[x_0..x_k] exactly for some xi in the hull, hence O(h) error for general nodes and O(h**2) error at the centroid of the nodes (e.g. symmetric three-point f''(x) ~ 2 f[x-h,x,x+h])
Hermite Interpolation (confluent Newton form): for nodes z_0 <= z_1 <= ... with repetition equal to (m_i) the polynomial H(x) = sum_k f[z_0..z_k] prod_(i<k)(x - z_i) satisfies H**(r)(x_i) = f**(r)(x_i), r < m_i; with n distinct nodes each doubled: error f(x) - H(x) = f**(2n)(xi)/(2n)! prod_(i=1..n) (x - x_i)**2
Cubic Hermite Basis: on [x_0,x_1], h = x_1 - x_0, t = (x - x_0)/h: H(x) = h_00(t) f_0 + h*h_10(t) f_0' + h_01(t) f_1 + h*h_11(t) f_1' with h_00 = (1 + 2t)(1 - t)**2, h_10 = t(1 - t)**2, h_01 = t**2 (3 - 2t), h_11 = t**2 (t - 1); error f**(4)(xi)/4! (x - x_0)**2 (x - x_1)**2
Taylor Polynomial as Confluent Limit: all nodes equal to a: Newton form becomes sum_k f**(k)(a)/k! (x - a)**k (Taylor polynomial); with remainder f[a,...,a,x](x - a)**(n+1) = Taylor remainder in divided-difference form
Lagrange Basis Polynomials: l_j(x) = prod_(k != j) (x - x_k)/(x_j - x_k) = omega(x)/((x - x_j) omega'(x_j)); l_j(x_i) = delta_ij; interpolation p(x) = sum_j f_j l_j(x)
Lagrange Basis Identities: sum_j l_j(x) = 1; sum_j l_j(x) x_j**m = x**m (m <= n); sum_j l_j(x) (x_j - x)**m = 0 for 1 <= m <= n (all Lagrange sums reproduce polynomials of degree <= n)
Barycentric Weights: w_j = 1/prod_(k != j)(x_j - x_k) = 1/omega'(x_j); first form p(x) = omega(x) sum_j (w_j/(x - x_j)) f_j; second form p(x) = (sum_j w_j f_j/(x - x_j)) / (sum_j w_j/(x - x_j)) (needs sum_j l_j = 1; O(n) per evaluation after O(n**2) setup; Higham: forward stable for nodes with small Lebesgue constant)
Barycentric Weights for Equispaced Nodes: x_j = x_0 + j*h (n+1 nodes): w_j proportional to (-1)**j C(n,j) (exact weights (-1)**(n-j) C(n,j)/(n! h**n)); weights vary by a factor ~2**n, which makes the barycentric formula ill-conditioned for large n on equispaced grids
Barycentric Weights for Chebyshev Points: first kind x_j = cos((2j+1)*pi/(2n+2)): w_j = (-1)**j sin((2j+1)*pi/(2n+2)); second kind (Chebyshev-Lobatto) x_j = cos(j*pi/n): w_j = (-1)**j * (1/2 for j = 0, n; 1 otherwise) up to a common factor
Berrut Rational Interpolant: barycentric formula with w_j = (-1)**j has no real poles for any real node set and interpolates; rate O(h) for equispaced nodes (first Berrut interpolant)
Floater-Hormann Weights (equispaced): blended rational interpolant of degree d (0 <= d <= n): w_k = (-1)**(k-d) sum_(i=max(k-d,0)..min(k,n-d)) C(d, k-i); d = 0 gives (-1)**k (Berrut), d = n gives the polynomial weights (-1)**(k-n) C(n,k); no real poles, error O(h**(d+1)), stable on equispaced nodes
Vandermonde Determinant: det[x_i**j]_(i,j=0..n) = prod_(0 <= i < j <= n) (x_j - x_i) (nonzero iff nodes distinct)
Vandermonde Matrix Cost: solving V a = f (monomial coefficients) costs O(n**2) (Bjorck-Pereyra) versus O(n**3) for generic LU; Newton coefficients are the stable intermediate; the condition number of V for equispaced nodes grows exponentially in n
Hilbert Matrix Determinant: det H_n = c_n**4 / c_(2n) with H_n = [1/(i+j-1)], c_n = prod_(i=1..n-1) i! (e.g. det H_3 = 1/2160, det H_4 = 1/6048000); the Gram matrix of monomials 1..x**(n-1) on [0,1], inverse has integer entries
Hilbert Matrix Condition Number: kappa_2(H_n) ~ (1 + sqrt(2))**(4n + 4)/(2**(15/4) sqrt(pi n)) = O(e**(3.5255 n)) (Szego, Todd); exact kappa_1(H_n) = 748, 28375, 943656, 29070279 for n = 3, 4, 5, 6
Runge Phenomenon: for f(x) = 1/(1 + 25 x**2) on [-1,1] polynomial interpolation at equispaced nodes diverges as n -> inf for \|x\| > 0.7266... (Runge); max errors 0.433, 1.92, 2.11, 59.8 (n = 5, 10, 15, 20: computed)
Lebesgue Constant (equispaced): Lambda_n = max_x sum_j \|l_j(x)\| ~ 2**(n+1)/(e n ln n) for n+1 equispaced nodes on [-1,1] (Trefethen-Weideman); computed Lambda_n = 3.106, 29.9, 512.3, 1.099e+04 for n = 5, 10, 15, 20
Lebesgue Constant (Chebyshev): Lambda_n <= (2/pi) ln(n+1) + 1 for the n+1 Chebyshev points of the first kind (and close to the minimal possible value (2/pi) ln n + O(1) of Erdos); computed Lambda_n = 2.104, 2.489, 2.901, 3.327 for n = 5, 10, 20, 40
Interpolation Error Bound via Lebesgue Constant: \|f - p_n\| <= (1 + Lambda_n) * E_n(f) where E_n(f) = best uniform approximation error by polynomials of degree <= n; p_n is within a factor 1 + Lambda_n of the best approximation
Chebyshev Node Optimality: among n+1 nodes in [-1,1] the zeros of T_(n+1) minimise max_x \|prod (x - x_i)\|, equal to 2**(-n); error \|f - p_n\| <= max\|f**(n+1)\|/(2**n (n+1)!)

Condition Numbers of Interpolation Matrices (exact):

| matrix | condition number (exact rational computation) |
|---|---|
| **Hilbert matrices kappa_1 = kappa_inf** | |
| H_3 = [1/(i+j-1)] | 748 |
| H_4 = [1/(i+j-1)] | 28375 |
| H_5 = [1/(i+j-1)] | 943656 |
| H_6 = [1/(i+j-1)] | 29070279 |
| H_7 = [1/(i+j-1)] | 1970389773/2 |
| H_8 = [1/(i+j-1)] | 33872791095 |
| **Vandermonde matrices V = [x_i**j] on equispaced nodes in [0,1], kappa_inf** | |
| n = 3 nodes i/2 | 24 (approx 24) |
| n = 4 nodes i/3 | 216 (approx 216) |
| n = 5 nodes i/4 | 5120/3 (approx 1707) |
| n = 6 nodes i/5 | 12500 (approx 1.25e+04) |
| n = 8 nodes i/7 | 36572032/45 (approx 8.127e+05) |
| **Determinants of Hilbert matrices** | |
| det H_1 | 1 |
| det H_2 | 1/12 |
| det H_3 | 1/2160 |
| det H_4 | 1/6048000 |
| det H_5 | 1/266716800000 |
| det H_6 | 1/186313420339200000 |

==================== FINITE-DIFFERENCE APPROXIMATIONS OF DERIVATIVES ====================


Finite-Difference Weights: Definitions and Fornberg Algorithm:

Finite-Difference Approximation: h**(-d) sum_j w_j f(x + o_j*h) approximates f**(d)(x); the weights w_j are chosen so the formula is exact for polynomials up to degree n-1 on n nodes; the formal order p is the smallest p with error C*h**p*f**(d+p)(x) + ... (C the leading error constant)
Moment Conditions: weights satisfy sum_j w_j o_j**k = d! delta_(k,d) for k = 0..n-1 (Vandermonde system with right-hand side d!*e_d); the error constant is C = (1/(d+p)!) sum_j w_j o_j**(d+p) where d+p is the first index k > d with a nonzero moment
Weights via Lagrange Derivative: w_j = l_j^(d)(0) h**d for the Lagrange basis on the offsets; equivalently the d-th derivative of the interpolating polynomial through the stencil nodes; for d = n-1 (highest derivative) w_j = (n-1)!/prod_(i != j)(o_j - o_i)
Order of Accuracy of Central Stencils: a symmetric stencil on offsets -m..m (2m+1 points) approximates f**(d) with order 2m for d = 1 (and generally order 2m - d + 1 for d odd, 2m - d + 2 for d even): the symmetry kills the next odd error term
Fornberg Algorithm: computes the weights c[i][k] of the k-th derivative at point z on nodes x_0..x_n for k = 0..m in O(n**2 m) operations and numerically stably (no Vandermonde solve): for each new node i, c1_i = prod_(j<i)(x_i - x_j) bookkeeping, c[i][k] = (c1/c2)(k c[i-1][k-1] - (x_(i-1) - z) c[i-1][k]) and c[j][k] = ((x_i - z) c[j][k] - k c[j][k-1])/(x_i - x_j) for j < i; all derivative orders up to m come from one sweep (Fornberg 1988; Math. Comp. 51)
Fornberg Recurrence (exact statement): with weights c_(i,j)^(k) on the first i+1 nodes: c_(i,i)^(k) = (prod_(j<i)(x_(i-1) - x_j)/prod_(j<i)(x_i - x_j)) * (k c_(i-1,i-1)^(k-1) - (x_(i-1) - z) c_(i-1,i-1)^(k)); c_(i,j)^(k) = ((x_i - z) c_(i-1,j)^(k) - k c_(i-1,j)^(k-1))/(x_i - x_j), j < i
Fornberg Cost and Use: one call gives all weights for the derivative orders 0..m at one evaluation point; a full differentiation matrix with stencil size s on N points costs O(N s**2 m); the weights for z = nodes of a staggered grid, one-sided boundary stencils and nonuniform grids all use the same routine; interpolation weights are the k = 0 column
Weights are Exact Rational on Rational Grids: on integer offsets the weights are rational with denominators dividing lcm of the first n factorial-type numbers (e.g. 5-point first derivative denominators 12, 7-point 60, 9-point 840, 11-point 2520); the verified tables below are computed in exact rational arithmetic and cross-checked by solving the Vandermonde system
Backward and Reflected Stencils: if w_j are weights on offsets o_j for derivative order d, then the reflected stencil on offsets -o_j has weights (-1)**d w_j; so every backward stencil is the reflected forward stencil with sign (-1)**d (backward first-derivative weights are the negatives of the reversed forward weights)
Stencil Composition: composing a first-difference stencil with itself gives a wide second-derivative stencil (e.g. D_0 D_0 f = (f_(i+2) - 2 f_i + f_(i-2))/(4 h**2)) with an extra null space (the odd-even decoupled sawtooth mode); narrow second-derivative stencils avoid it
Richardson Combination of Central Differences: with D_h = (f(x+h) - f(x-h))/(2h): (4 D_h - D_(2h))/3 = (-f(x+2h) + 8 f(x+h) - 8 f(x-h) + f(x-2h))/(12 h) (4th order, the 5-point stencil); generally D^(1)_h = D_h, D^(m+1)_h = (4**m D^(m)_h - D^(m)_(2h))/(4**m - 1)

Central Difference Stencils on a Uniform Grid:

| derivative and accuracy order p (central, offsets -m..m) | weights w_(-m..m) in h**(-d) sum_j w_j f(x + j*h) ; leading error constant: approximation - exact = C*h**p*f**(d+p)(x) + O(h**(p+2)) |
|---|---|
| **Central stencils for f**(1)** | |
| d = 1, p = 2 (3 points) | w = [-1/2, 0, 1/2]; C = 1/6 |
| d = 1, p = 4 (5 points) | w = [1/12, -2/3, 0, 2/3, -1/12]; C = -1/30 |
| d = 1, p = 6 (7 points) | w = [-1/60, 3/20, -3/4, 0, 3/4, -3/20, 1/60]; C = 1/140 |
| d = 1, p = 8 (9 points) | w = [1/280, -4/105, 1/5, -4/5, 0, 4/5, -1/5, 4/105, -1/280]; C = -1/630 |
| d = 1, p = 10 (11 points) | w = [-1/1260, 5/504, -5/84, 5/21, -5/6, 0, 5/6, -5/21, 5/84, -5/504, 1/1260]; C = 1/2772 |
| d = 1, p = 12 (13 points) | w = [1/5544, -1/385, 1/56, -5/63, 15/56, -6/7, 0, 6/7, -15/56, 5/63, -1/56, 1/385, -1/5544]; C = -1/12012 |
| d = 1, p = 14 (15 points) | w = [-1/24024, 7/10296, -7/1320, 7/264, -7/72, 7/24, -7/8, 0, 7/8, -7/24, 7/72, -7/264, 7/1320, -7/10296, 1/24024]; C = 1/51480 |
| **Central stencils for f**(2)** | |
| d = 2, p = 2 (3 points) | w = [1, -2, 1]; C = 1/12 |
| d = 2, p = 4 (5 points) | w = [-1/12, 4/3, -5/2, 4/3, -1/12]; C = -1/90 |
| d = 2, p = 6 (7 points) | w = [1/90, -3/20, 3/2, -49/18, 3/2, -3/20, 1/90]; C = 1/560 |
| d = 2, p = 8 (9 points) | w = [-1/560, 8/315, -1/5, 8/5, -205/72, 8/5, -1/5, 8/315, -1/560]; C = -1/3150 |
| d = 2, p = 10 (11 points) | w = [1/3150, -5/1008, 5/126, -5/21, 5/3, -5269/1800, 5/3, -5/21, 5/126, -5/1008, 1/3150]; C = 1/16632 |
| d = 2, p = 12 (13 points) | w = [-1/16632, 2/1925, -1/112, 10/189, -15/56, 12/7, -5369/1800, 12/7, -15/56, 10/189, -1/112, 2/1925, -1/16632]; C = -1/84084 |
| **Central stencils for f**(3)** | |
| d = 3, p = 2 (5 points) | w = [-1/2, 1, 0, -1, 1/2]; C = 1/4 |
| d = 3, p = 4 (7 points) | w = [1/8, -1, 13/8, 0, -13/8, 1, -1/8]; C = -7/120 |
| d = 3, p = 6 (9 points) | w = [-7/240, 3/10, -169/120, 61/30, 0, -61/30, 169/120, -3/10, 7/240]; C = 41/3024 |
| d = 3, p = 8 (11 points) | w = [41/6048, -1261/15120, 541/1120, -4369/2520, 1669/720, 0, -1669/720, 4369/2520, -541/1120, 1261/15120, -41/6048]; C = -479/151200 |
| d = 3, p = 10 (13 points) | w = [-479/302400, 19/840, -643/4200, 4969/7560, -4469/2240, 1769/700, 0, -1769/700, 4469/2240, -4969/7560, 643/4200, -19/840, 479/302400]; C = 59/79200 |
| **Central stencils for f**(4)** | |
| d = 4, p = 2 (5 points) | w = [1, -4, 6, -4, 1]; C = 1/6 |
| d = 4, p = 4 (7 points) | w = [-1/6, 2, -13/2, 28/3, -13/2, 2, -1/6]; C = -7/240 |
| d = 4, p = 6 (9 points) | w = [7/240, -2/5, 169/60, -122/15, 91/8, -122/15, 169/60, -2/5, 7/240]; C = 41/7560 |
| d = 4, p = 8 (11 points) | w = [-41/7560, 1261/15120, -541/840, 4369/1260, -1669/180, 1529/120, -1669/180, 4369/1260, -541/840, 1261/15120, -41/7560]; C = -479/453600 |
| d = 4, p = 10 (13 points) | w = [479/453600, -19/1050, 643/4200, -4969/5670, 4469/1120, -1769/175, 37037/2700, -1769/175, 4469/1120, -4969/5670, 643/4200, -19/1050, 479/453600]; C = 59/277200 |
| **Central stencils for f**(5)** | |
| d = 5, p = 2 (7 points) | w = [-1/2, 2, -5/2, 0, 5/2, -2, 1/2]; C = 1/3 |
| d = 5, p = 4 (9 points) | w = [1/6, -3/2, 13/3, -29/6, 0, 29/6, -13/3, 3/2, -1/6]; C = -13/144 |
| d = 5, p = 6 (11 points) | w = [-13/288, 19/36, -87/32, 13/2, -323/48, 0, 323/48, -13/2, 87/32, -19/36, 13/288]; C = 139/6048 |
| d = 5, p = 8 (13 points) | w = [139/12096, -121/756, 3125/3024, -3011/756, 33853/4032, -1039/126, 0, 1039/126, -33853/4032, 3011/756, -3125/3024, 121/756, -139/12096]; C = -37/6480 |
| **Central stencils for f**(6)** | |
| d = 6, p = 2 (7 points) | w = [1, -6, 15, -20, 15, -6, 1]; C = 1/4 |
| d = 6, p = 4 (9 points) | w = [-1/4, 3, -13, 29, -75/2, 29, -13, 3, -1/4]; C = -13/240 |
| d = 6, p = 6 (11 points) | w = [13/240, -19/24, 87/16, -39/2, 323/8, -1023/20, 323/8, -39/2, 87/16, -19/24, 13/240]; C = 139/12096 |
| d = 6, p = 8 (13 points) | w = [-139/12096, 121/630, -3125/2016, 3011/378, -33853/1344, 1039/21, -44473/720, 1039/21, -33853/1344, 3011/378, -3125/2016, 121/630, -139/12096]; C = -37/15120 |

One-Sided (Forward) Difference Stencils on a Uniform Grid:

| derivative and accuracy order p (forward, offsets 0..d+p-1) | weights w_(0..d+p-1) in h**(-d) sum_j w_j f(x + j*h) ; leading error constant C (approximation - exact = C*h**p*f**(d+p)(x) + ...) |
|---|---|
| **Forward stencils for f**(1)** | |
| d = 1, p = 1 (2 points) | w = [-1, 1]; C = 1/2 |
| d = 1, p = 2 (3 points) | w = [-3/2, 2, -1/2]; C = -1/3 |
| d = 1, p = 3 (4 points) | w = [-11/6, 3, -3/2, 1/3]; C = 1/4 |
| d = 1, p = 4 (5 points) | w = [-25/12, 4, -3, 4/3, -1/4]; C = -1/5 |
| d = 1, p = 5 (6 points) | w = [-137/60, 5, -5, 10/3, -5/4, 1/5]; C = 1/6 |
| d = 1, p = 6 (7 points) | w = [-49/20, 6, -15/2, 20/3, -15/4, 6/5, -1/6]; C = -1/7 |
| d = 1, p = 7 (8 points) | w = [-363/140, 7, -21/2, 35/3, -35/4, 21/5, -7/6, 1/7]; C = 1/8 |
| d = 1, p = 8 (9 points) | w = [-761/280, 8, -14, 56/3, -35/2, 56/5, -14/3, 8/7, -1/8]; C = -1/9 |
| **Forward stencils for f**(2)** | |
| d = 2, p = 1 (3 points) | w = [1, -2, 1]; C = 1 |
| d = 2, p = 2 (4 points) | w = [2, -5, 4, -1]; C = -11/12 |
| d = 2, p = 3 (5 points) | w = [35/12, -26/3, 19/2, -14/3, 11/12]; C = 5/6 |
| d = 2, p = 4 (6 points) | w = [15/4, -77/6, 107/6, -13, 61/12, -5/6]; C = -137/180 |
| d = 2, p = 5 (7 points) | w = [203/45, -87/5, 117/4, -254/9, 33/2, -27/5, 137/180]; C = 7/10 |
| d = 2, p = 6 (8 points) | w = [469/90, -223/10, 879/20, -949/18, 41, -201/10, 1019/180, -7/10]; C = -363/560 |
| d = 2, p = 7 (9 points) | w = [29531/5040, -962/35, 621/10, -4006/45, 691/8, -282/5, 2143/90, -206/35, 363/560]; C = 761/1260 |
| d = 2, p = 8 (10 points) | w = [6515/1008, -4609/140, 5869/70, -6289/45, 6499/40, -265/2, 6709/90, -967/35, 3407/560, -761/1260]; C = -7129/12600 |
| **Forward stencils for f**(3)** | |
| d = 3, p = 1 (4 points) | w = [-1, 3, -3, 1]; C = 3/2 |
| d = 3, p = 2 (5 points) | w = [-5/2, 9, -12, 7, -3/2]; C = -7/4 |
| d = 3, p = 3 (6 points) | w = [-17/4, 71/4, -59/2, 49/2, -41/4, 7/4]; C = 15/8 |
| d = 3, p = 4 (7 points) | w = [-49/8, 29, -461/8, 62, -307/8, 13, -15/8]; C = -29/15 |
| d = 3, p = 5 (8 points) | w = [-967/120, 638/15, -3929/40, 389/3, -2545/24, 268/5, -1849/120, 29/15]; C = 469/240 |
| d = 3, p = 6 (9 points) | w = [-801/80, 349/6, -18353/120, 2391/10, -1457/6, 4891/30, -561/8, 527/30, -469/240]; C = -29531/15120 |
| d = 3, p = 7 (10 points) | w = [-4523/378, 42417/560, -62511/280, 72569/180, -19557/40, 3273/8, -84307/360, 12303/140, -5469/280, 29531/15120]; C = 1303/672 |
| d = 3, p = 8 (11 points) | w = [-84095/6048, 79913/840, -347769/1120, 400579/630, -71689/80, 3591/4, -461789/720, 22439/70, -119601/1120, 161353/7560, -1303/672]; C = -16103/8400 |
| **Forward stencils for f**(4)** | |
| d = 4, p = 1 (5 points) | w = [1, -4, 6, -4, 1]; C = 2 |
| d = 4, p = 2 (6 points) | w = [3, -14, 26, -24, 11, -2]; C = -17/6 |
| d = 4, p = 3 (7 points) | w = [35/6, -31, 137/2, -242/3, 107/2, -19, 17/6]; C = 7/2 |
| d = 4, p = 4 (8 points) | w = [28/3, -111/2, 142, -1219/6, 176, -185/2, 82/3, -7/2]; C = -967/240 |
| d = 4, p = 5 (9 points) | w = [1069/80, -1316/15, 15289/60, -2144/5, 10993/24, -4772/15, 2803/20, -536/15, 967/240]; C = 89/20 |
| d = 4, p = 6 (10 points) | w = [285/16, -7667/60, 24901/60, -4013/5, 122249/120, -5273/6, 10279/20, -2939/15, 10579/240, -89/20]; C = -4523/945 |
| d = 4, p = 7 (11 points) | w = [341693/15120, -663941/3780, 264767/420, -433739/315, 728587/360, -62549/30, 273431/180, -242639/315, 435893/1680, -197741/3780, 4523/945]; C = 7645/1512 |
| **Forward stencils for f**(5)** | |
| d = 5, p = 1 (6 points) | w = [-1, 5, -10, 10, -5, 1]; C = 5/2 |
| d = 5, p = 2 (7 points) | w = [-7/2, 20, -95/2, 60, -85/2, 16, -5/2]; C = -25/6 |
| d = 5, p = 3 (8 points) | w = [-23/3, 295/6, -135, 1235/6, -565/3, 207/2, -95/3, 25/6]; C = 35/6 |
| d = 5, p = 4 (9 points) | w = [-27/2, 575/6, -895/3, 1065/2, -1790/3, 2581/6, -195, 305/6, -35/6]; C = -1069/144 |
| d = 5, p = 5 (10 points) | w = [-3013/144, 7807/48, -6787/12, 13873/12, -36769/24, 32773/24, -9823/12, 3817/12, -3487/48, 1069/144]; C = 285/32 |
| d = 5, p = 6 (11 points) | w = [-8591/288, 6041/24, -92771/96, 13349/6, -163313/48, 43319/12, -129067/48, 8321/6, -45449/96, 6947/72, -285/32]; C = -31063/3024 |
| d = 5, p = 7 (12 points) | w = [-242537/6048, 1102859/3024, -9261503/6048, 3951097/1008, -6846503/1008, 601607/72, -1070587/144, 2407429/504, -4371359/2016, 2000239/3024, -737251/6048, 31063/3024]; C = 139381/12096 |

Boundary and Biased Stencils (offsets -s..N-1-s):

| derivative d, N points, s points to the left | weights w_(-s..N-1-s) ; leading error constant C and order p |
|---|---|
| **Biased stencils for f**(1)** | |
| d = 1, N = 3, s = 1 | w = [-1/2, 0, 1/2]; p = 2, C = 1/6 |
| d = 1, N = 4, s = 1 | w = [-1/3, -1/2, 1, -1/6]; p = 3, C = -1/12 |
| d = 1, N = 5, s = 1 | w = [-1/4, -5/6, 3/2, -1/2, 1/12]; p = 4, C = 1/20 |
| d = 1, N = 5, s = 2 | w = [1/12, -2/3, 0, 2/3, -1/12]; p = 4, C = -1/30 |
| d = 1, N = 6, s = 1 | w = [-1/5, -13/12, 2, -1, 1/3, -1/20]; p = 5, C = -1/30 |
| d = 1, N = 6, s = 2 | w = [1/20, -1/2, -1/3, 1, -1/4, 1/30]; p = 5, C = 1/60 |
| d = 1, N = 7, s = 1 | w = [-1/6, -77/60, 5/2, -5/3, 5/6, -1/4, 1/30]; p = 6, C = 1/42 |
| d = 1, N = 7, s = 2 | w = [1/30, -2/5, -7/12, 4/3, -1/2, 2/15, -1/60]; p = 6, C = -1/105 |
| d = 1, N = 7, s = 3 | w = [-1/60, 3/20, -3/4, 0, 3/4, -3/20, 1/60]; p = 6, C = 1/140 |
| **Biased stencils for f**(2)** | |
| d = 2, N = 4, s = 1 | w = [1, -2, 1, 0]; p = 2, C = 1/12 |
| d = 2, N = 5, s = 1 | w = [11/12, -5/3, 1/2, 1/3, -1/12]; p = 3, C = -1/12 |
| d = 2, N = 5, s = 2 | w = [-1/12, 4/3, -5/2, 4/3, -1/12]; p = 4, C = -1/90 |
| d = 2, N = 6, s = 1 | w = [5/6, -5/4, -1/3, 7/6, -1/2, 1/12]; p = 4, C = 13/180 |
| d = 2, N = 6, s = 2 | w = [-1/12, 4/3, -5/2, 4/3, -1/12, 0]; p = 4, C = -1/90 |
| d = 2, N = 7, s = 1 | w = [137/180, -49/60, -17/12, 47/18, -19/12, 31/60, -13/180]; p = 5, C = -11/180 |
| d = 2, N = 7, s = 2 | w = [-13/180, 19/15, -7/3, 10/9, 1/12, -1/15, 1/90]; p = 5, C = 1/90 |
| d = 2, N = 7, s = 3 | w = [1/90, -3/20, 3/2, -49/18, 3/2, -3/20, 1/90]; p = 6, C = 1/560 |
| d = 2, N = 8, s = 1 | w = [7/10, -7/18, -27/10, 19/4, -67/18, 9/5, -1/2, 11/180]; p = 6, C = 29/560 |
| d = 2, N = 8, s = 2 | w = [-11/180, 107/90, -21/10, 13/18, 17/36, -3/10, 4/45, -1/90]; p = 6, C = -47/5040 |
| d = 2, N = 8, s = 3 | w = [1/90, -3/20, 3/2, -49/18, 3/2, -3/20, 1/90, 0]; p = 6, C = 1/560 |
| **Biased stencils for f**(3)** | |
| d = 3, N = 4, s = 1 | w = [-1, 3, -3, 1]; p = 1, C = 1/2 |
| d = 3, N = 5, s = 1 | w = [-3/2, 5, -6, 3, -1/2]; p = 2, C = -1/4 |
| d = 3, N = 5, s = 2 | w = [-1/2, 1, 0, -1, 1/2]; p = 2, C = 1/4 |
| d = 3, N = 6, s = 1 | w = [-7/4, 25/4, -17/2, 11/2, -7/4, 1/4]; p = 3, C = 1/8 |
| d = 3, N = 6, s = 2 | w = [-1/4, -1/4, 5/2, -7/2, 7/4, -1/4]; p = 3, C = -1/8 |
| d = 3, N = 7, s = 1 | w = [-15/8, 7, -83/8, 8, -29/8, 1, -1/8]; p = 4, C = -7/120 |
| d = 3, N = 7, s = 2 | w = [-1/8, -1, 35/8, -6, 29/8, -1, 1/8]; p = 4, C = 1/15 |
| d = 3, N = 7, s = 3 | w = [1/8, -1, 13/8, 0, -13/8, 1, -1/8]; p = 4, C = -7/120 |
| **Biased stencils for f**(4)** | |
| d = 4, N = 5, s = 1 | w = [1, -4, 6, -4, 1]; p = 1, C = 1 |
| d = 4, N = 5, s = 2 | w = [1, -4, 6, -4, 1]; p = 2, C = 1/6 |
| d = 4, N = 6, s = 1 | w = [2, -9, 16, -14, 6, -1]; p = 2, C = -5/6 |
| d = 4, N = 6, s = 2 | w = [1, -4, 6, -4, 1, 0]; p = 2, C = 1/6 |
| d = 4, N = 7, s = 1 | w = [17/6, -14, 57/2, -92/3, 37/2, -6, 5/6]; p = 3, C = 2/3 |
| d = 4, N = 7, s = 2 | w = [5/6, -3, 7/2, -2/3, -3/2, 1, -1/6]; p = 3, C = -1/6 |
| d = 4, N = 7, s = 3 | w = [-1/6, 2, -13/2, 28/3, -13/2, 2, -1/6]; p = 4, C = -7/240 |

Staggered-Grid Stencils (data at half-integer offsets):

| derivative at x, data at x + (j + 1/2)*h | weights on offsets -(2m-1)/2..(2m-1)/2 ; error constant |
|---|---|
| **Staggered stencils for f**(0) (midpoint interpolation)** | |
| d = 0, p = 2 (2 points) | w = [1/2, 1/2]; offsets -1/2,1/2; C = 1/8 |
| d = 0, p = 4 (4 points) | w = [-1/16, 9/16, 9/16, -1/16]; offsets -3/2,-1/2,1/2,3/2; C = -3/128 |
| d = 0, p = 6 (6 points) | w = [3/256, -25/256, 75/128, 75/128, -25/256, 3/256]; offsets -5/2,-3/2,-1/2,1/2,3/2,5/2; C = 5/1024 |
| d = 0, p = 8 (8 points) | w = [-5/2048, 49/2048, -245/2048, 1225/2048, 1225/2048, -245/2048, 49/2048, -5/2048]; offsets -7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2; C = -35/32768 |
| d = 0, p = 10 (10 points) | w = [35/65536, -405/65536, 567/16384, -2205/16384, 19845/32768, 19845/32768, -2205/16384, 567/16384, -405/65536, 35/65536]; offsets -9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2; C = 63/262144 |
| d = 0, p = 12 (12 points) | w = [-63/524288, 847/524288, -5445/524288, 22869/524288, -38115/262144, 160083/262144, 160083/262144, -38115/262144, 22869/524288, -5445/524288, 847/524288, -63/524288]; offsets -11/2,-9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2,11/2; C = -231/4194304 |
| **Staggered stencils for f**(1)** | |
| d = 1, p = 2 (2 points) | w = [-1, 1]; offsets -1/2,1/2; C = 1/24 |
| d = 1, p = 4 (4 points) | w = [1/24, -9/8, 9/8, -1/24]; offsets -3/2,-1/2,1/2,3/2; C = -3/640 |
| d = 1, p = 6 (6 points) | w = [-3/640, 25/384, -75/64, 75/64, -25/384, 3/640]; offsets -5/2,-3/2,-1/2,1/2,3/2,5/2; C = 5/7168 |
| d = 1, p = 8 (8 points) | w = [5/7168, -49/5120, 245/3072, -1225/1024, 1225/1024, -245/3072, 49/5120, -5/7168]; offsets -7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2; C = -35/294912 |
| d = 1, p = 10 (10 points) | w = [-35/294912, 405/229376, -567/40960, 735/8192, -19845/16384, 19845/16384, -735/8192, 567/40960, -405/229376, 35/294912]; offsets -9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2; C = 63/2883584 |
| d = 1, p = 12 (12 points) | w = [63/2883584, -847/2359296, 5445/1835008, -22869/1310720, 12705/131072, -160083/131072, 160083/131072, -12705/131072, 22869/1310720, -5445/1835008, 847/2359296, -63/2883584]; offsets -11/2,-9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2,11/2; C = -231/54525952 |
| **Staggered stencils for f**(2)** | |
| d = 2, p = 2 (4 points) | w = [1/2, -1/2, -1/2, 1/2]; offsets -3/2,-1/2,1/2,3/2; C = 5/24 |
| d = 2, p = 4 (6 points) | w = [-5/48, 13/16, -17/24, -17/24, 13/16, -5/48]; offsets -5/2,-3/2,-1/2,1/2,3/2,5/2; C = -259/5760 |
| d = 2, p = 6 (8 points) | w = [259/11520, -499/2304, 1299/1280, -1891/2304, -1891/2304, 1299/1280, -499/2304, 259/11520]; offsets -7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2; C = 3229/322560 |
| d = 2, p = 8 (10 points) | w = [-3229/645120, 589/10240, -1135/3584, 26611/23040, -4561/5120, -4561/5120, 26611/23040, -1135/3584, 589/10240, -3229/645120]; offsets -9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2; C = -117469/51609600 |
| d = 2, p = 10 (12 points) | w = [117469/103219200, -1573861/103219200, 287101/2949120, -553309/1376256, 12978949/10321920, -2306749/2457600, -2306749/2457600, 12978949/10321920, -553309/1376256, 287101/2949120, -1573861/103219200, 117469/103219200]; offsets -11/2,-9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2,11/2; C = 7156487/13624934400 |
| **Staggered stencils for f**(3)** | |
| d = 3, p = 2 (4 points) | w = [-1, 3, -3, 1]; offsets -3/2,-1/2,1/2,3/2; C = 1/8 |
| d = 3, p = 4 (6 points) | w = [1/8, -13/8, 17/4, -17/4, 13/8, -1/8]; offsets -5/2,-3/2,-1/2,1/2,3/2,5/2; C = -37/1920 |
| d = 3, p = 6 (8 points) | w = [-37/1920, 499/1920, -1299/640, 1891/384, -1891/384, 1299/640, -499/1920, 37/1920]; offsets -7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2; C = 3229/967680 |
| d = 3, p = 8 (10 points) | w = [3229/967680, -1767/35840, 681/1792, -26611/11520, 13683/2560, -13683/2560, 26611/11520, -681/1792, 1767/35840, -3229/967680]; offsets -9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2; C = -10679/17203200 |

Modified Wavenumber of Central Stencils:

| stencil | modified wavenumber kappa'(kappa) (kappa = k*h); series and resolving limit kappa_r (|kappa' - kappa| <= 0.01, computed) |
|---|---|
| **First derivative kappa' = sum_(j>0) 2*a_j*sin(j*kappa)** | |
| central d = 1, p = 2 | kappa' = kappa - (1/6)*kappa**3 + (1/120)*kappa**5 + ...; kappa_r = 0.392 (16.0 points per wavelength) |
| central d = 1, p = 4 | kappa' = kappa - (1/30)*kappa**5 + (1/252)*kappa**7 + ...; kappa_r = 0.798 (7.9 points per wavelength) |
| central d = 1, p = 6 | kappa' = kappa - (1/140)*kappa**7 + (1/720)*kappa**9 + ...; kappa_r = 1.084 (5.8 points per wavelength) |
| central d = 1, p = 8 | kappa' = kappa - (1/630)*kappa**9 + (1/2310)*kappa**11 + ...; kappa_r = 1.291 (4.9 points per wavelength) |
| central d = 1, p = 10 | kappa' = kappa - (1/2772)*kappa**11 + (5/39312)*kappa**13 + ...; kappa_r = 1.447 (4.3 points per wavelength) |
| central d = 1, p = 12 | kappa' = kappa - (1/12012)*kappa**13 + (1/27720)*kappa**15 + ...; kappa_r = 1.570 (4.0 points per wavelength) |
| **Second derivative (kappa'')**2 = -(w_0 + 2*sum_(j>0) w_j*cos(j*kappa))** | |
| central d = 2, p = 2 | (kappa'')**2 = kappa**2 - (1/12)*kappa**4 + (1/360)*kappa**6 + ...; kappa_r = 0.622 |
| central d = 2, p = 4 | (kappa'')**2 = kappa**2 - (1/90)*kappa**6 + (1/1008)*kappa**8 + ...; kappa_r = 1.150 |
| central d = 2, p = 6 | (kappa'')**2 = kappa**2 - (1/560)*kappa**8 + (1/3600)*kappa**10 + ...; kappa_r = 1.482 |
| central d = 2, p = 8 | (kappa'')**2 = kappa**2 - (1/3150)*kappa**10 + (1/13860)*kappa**12 + ...; kappa_r = 1.704 |
| central d = 2, p = 10 | (kappa'')**2 = kappa**2 - (1/16632)*kappa**12 + (5/275184)*kappa**14 + ...; kappa_r = 1.864 |
| central d = 2, p = 12 | (kappa'')**2 = kappa**2 - (1/84084)*kappa**14 + ...; kappa_r = 1.985 |
| **Staggered first derivative kappa' = 2*sum a_j*sin((j-1/2)*kappa)** | |
| staggered d = 1, p = 2 | kappa' = kappa - (1/24)*kappa**3 + (1/1920)*kappa**5 + ...; kappa_r = 0.622 |
| staggered d = 1, p = 4 | kappa' = kappa - (3/640)*kappa**5 + (1/3584)*kappa**7 + ...; kappa_r = 1.183 |
| staggered d = 1, p = 6 | kappa' = kappa - (5/7168)*kappa**7 + (25/294912)*kappa**9 + ...; kappa_r = 1.523 |
| staggered d = 1, p = 8 | kappa' = kappa - (35/294912)*kappa**9 + (49/2162688)*kappa**11 + ...; kappa_r = 1.745 |
| staggered d = 1, p = 10 | kappa' = kappa - (63/2883584)*kappa**11 + (315/54525952)*kappa**13 + ...; kappa_r = 1.903 |
| staggered d = 1, p = 12 | kappa' = kappa - (231/54525952)*kappa**13 + (121/83886080)*kappa**15 + ...; kappa_r = 2.022 |
| **Modified wavenumber facts** | |
| Second-order central first derivative | kappa' = sin(kappa) (max 1 at kappa = pi/2, zero at kappa = pi: the 2h sawtooth is invisible to the stencil); kappa'' squared = 2 - 2 cos(kappa) = 4 sin(kappa/2)**2 |
| Spectral limit of central schemes | as the stencil half-width m -> inf the central first-derivative weights tend to a_j = (-1)**(j+1)/j and kappa' -> kappa on \|kappa\| < pi (the sinc/Fourier pseudo-spectral derivative on a periodic grid) |
| Phase and group velocity error | for u_t + c u_x = 0 with semi-discrete central scheme: phase speed c*kappa'/kappa, group speed c*d(kappa')/d(kappa); second-order central gives group speed c*cos(kappa) (negative for kappa > pi/2: wave packets travel backwards) |
| Points per wavelength rule | a p-th order central scheme needs about 2*pi/kappa_r points per wavelength for 1 percent error; kappa_r grows with p (computed kappa_r: 0.39 for p = 2 up to 1.57 for p = 12, see the table) |
| Dispersion error of one-sided upwind schemes | one-sided first-order stencils have complex kappa': forward difference kappa' = sin(kappa) + i*(1 - cos(kappa)), backward difference kappa' = sin(kappa) - i*(1 - cos(kappa)); the imaginary part 2*sin(kappa/2)**2 is numerical dissipation (for u_t + c u_x = 0 with c > 0 the backward stencil damps, the forward stencil amplifies) |

Compact (Pade, Lele) Schemes: Definitions:

Compact First-Derivative Family (Lele 1992): beta f'_(i-2) + alpha f'_(i-1) + f'_i + alpha f'_(i+1) + beta f'_(i+2) = a (f_(i+1) - f_(i-1))/(2h) + b (f_(i+2) - f_(i-2))/(4h) + c (f_(i+3) - f_(i-3))/(6h); implicit: a banded linear system for the f' values (tridiagonal when beta = 0, solved by the Thomas algorithm in O(N), pentadiagonal otherwise, cyclic variants for periodic grids)
Modified Wavenumber of the Compact Family: kappa'(kappa) = (a sin(kappa) + (b/2) sin(2 kappa) + (c/3) sin(3 kappa)) / (1 + 2 alpha cos(kappa) + 2 beta cos(2 kappa)) with kappa = k*h (substitute f = e**(i k x)); a rational function, hence the spectral-like resolution at fixed stencil width
Lele Order Conditions (first derivative): Taylor matching gives a + b + c = 1 + 2 alpha + 2 beta (2nd order), a + 4 b + 9 c = 6 (alpha + 4 beta) (4th), a + 16 b + 81 c = 10 (alpha + 16 beta) (6th), a + 64 b + 729 c = 14 (alpha + 64 beta) (8th), a + 256 b + 6561 c = 18 (alpha + 256 beta) (10th); with beta = c = 0 the 4th-order family is a = 2 (alpha + 2)/3, b = (4 alpha - 1)/3 and 6th order is reached exactly at alpha = 1/3
Lele Second-Derivative Family: alpha f''_(i-1) + f''_i + alpha f''_(i+1) = a (f_(i+1) - 2 f_i + f_(i-1))/h**2 + b (f_(i+2) - 2 f_i + f_(i-2))/(4 h**2) + c (f_(i+3) - 2 f_i + f_(i-3))/(9 h**2), with (kappa'')**2 = (2a (1 - cos kappa) + (b/2)(1 - cos 2 kappa) + (2c/9)(1 - cos 3 kappa))/(1 + 2 alpha cos kappa + 2 beta cos 2 kappa)
Compact Midpoint Interpolation Family: alpha f_(i-1/2) + f_(i+1/2) + alpha f_(i+3/2) = a (f_i + f_(i+1))/2 + b (f_(i-1) + f_(i+2))/2 (+ c (f_(i-2) + f_(i+3))/2) with symbol 1 + 2 alpha cos(kappa) = a cos(kappa/2) + b cos(3 kappa/2) + c cos(5 kappa/2); used for staggered-to-collocated transfer and for compact filters
Compact Schemes Are Global: the derivative at one node depends on all f_j through the inverse of the banded matrix (decay rate ~ lambda**\|i-j\| with \|lambda\| = 2 - sqrt(3) = 0.268 for the Pade alpha = 1/4 matrix); truncation errors computed with periodic or boundary-closed systems; parallel solvers use domain decomposition with a Schur complement or the parallel-cyclic reduction algorithm
Diagonal Dominance and Invertibility: the tridiagonal matrix tridiag(alpha, 1, alpha) is strictly diagonally dominant for \|alpha\| < 1/2, so the Thomas algorithm is stable; at alpha = 1/2 it is singular on odd-even modes; Lele schemes with alpha near 1/2 (e.g. the pentadiagonal 10th order, alpha = 1/2) rely on the beta terms for invertibility
Compact Filters (Lele 1992, Gaitonde-Visbal): low-pass filter alpha_f f^_(i-1) + f^_i + alpha_f f^_(i+1) = sum_(n=0..N) (a_n/2)(f_(i+n) + f_(i-n)) with transfer function T(kappa) = (sum a_n cos(n kappa))/(1 + 2 alpha_f cos kappa), a_0 = (11 + 10 alpha_f)/16, a_1 = (15 + 34 alpha_f)/32, a_2 = (-3 + 6 alpha_f)/16, a_3 = (1 - 2 alpha_f)/32 (6th order, -1/2 < alpha_f < 1/2, T(pi) = 0)

Compact First-Derivative Schemes (verified):

| scheme | coefficients; accuracy; modified wavenumber series; resolution kappa_r (|kappa' - kappa| <= 0.01, computed) |
|---|---|
| **Lele first-derivative family** | |
| explicit 2nd order (alpha = beta = 0) | alpha = 0, beta = 0, a = 1, b = 0, c = 0; order 2, error C = 1/6 (approx - exact = C*h**2*f**(3)); kappa' = kappa - (1/6)*kappa**3 + (1/120)*kappa**5 + ...; kappa_r = 0.392 |
| explicit 4th order (alpha = beta = 0) | alpha = 0, beta = 0, a = 4/3, b = -1/3, c = 0; order 4, error C = -1/30 (approx - exact = C*h**4*f**(5)); kappa' = kappa - (1/30)*kappa**5 + (1/252)*kappa**7 + ...; kappa_r = 0.798 |
| explicit 6th order (alpha = beta = 0) | alpha = 0, beta = 0, a = 3/2, b = -3/5, c = 1/10; order 6, error C = 1/140 (approx - exact = C*h**6*f**(7)); kappa' = kappa - (1/140)*kappa**7 + (1/720)*kappa**9 + ...; kappa_r = 1.084 |
| Pade tridiagonal 4th order (alpha = 1/4) | alpha = 1/4, beta = 0, a = 3/2, b = 0, c = 0; order 4, error C = -1/180 (approx - exact = C*h**4*f**(5)); kappa' = kappa - (1/180)*kappa**5 - (1/1512)*kappa**7 + ...; kappa_r = 1.093 |
| tridiagonal 4th order (alpha = 2/5, one-parameter member a = 2(alpha+2)/3, b = (4 alpha - 1)/3) | alpha = 2/5, beta = 0, a = 8/5, b = 1/5, c = 0; order 4, error C = 1/270 (approx - exact = C*h**4*f**(5)); kappa' = kappa + (1/270)*kappa**5 - (1/6804)*kappa**7 + ...; kappa_r = 1.242 |
| tridiagonal 6th order (alpha = 1/3) | alpha = 1/3, beta = 0, a = 14/9, b = 1/9, c = 0; order 6, error C = 1/2100 (approx - exact = C*h**6*f**(7)); kappa' = kappa - (1/2100)*kappa**7 - (1/18000)*kappa**9 + ...; kappa_r = 1.486 |
| tridiagonal 8th order with c (alpha = 3/8) | alpha = 3/8, beta = 0, a = 25/16, b = 1/5, c = -1/80; order 8, error C = -1/17640 (approx - exact = C*h**8*f**(9)); kappa' = kappa - (1/17640)*kappa**9 - (1/226380)*kappa**11 + ...; kappa_r = 1.723 |
| pentadiagonal 8th order (alpha = 4/9, beta = 1/36) | alpha = 4/9, beta = 1/36, a = 40/27, b = 25/54, c = 0; order 8, error C = -1/44100 (approx - exact = C*h**8*f**(9)); kappa' = kappa - (1/44100)*kappa**9 - (1/226380)*kappa**11 + ...; kappa_r = 1.824 |
| pentadiagonal 10th order (alpha = 1/2, beta = 1/20) | alpha = 1/2, beta = 1/20, a = 17/12, b = 101/150, c = 1/100; order 10, error C = 1/582120 (approx - exact = C*h**10*f**(11)); kappa' = kappa - (1/582120)*kappa**11 - (1/2751840)*kappa**13 + ...; kappa_r = 2.021 |

Compact Second-Derivative and Interpolation Schemes (verified):

| scheme | coefficients; accuracy; modified wavenumber; resolution |
|---|---|
| **Lele second-derivative family** | |
| explicit 2nd order | alpha = 0, beta = 0, a = 1, b = 0, c = 0; order 2; (kappa'')**2 = kappa**2 - (1/12)*kappa**4 + (1/360)*kappa**6 + ...; kappa_r = 0.622 |
| tridiagonal 4th order (alpha = 1/10) | alpha = 1/10, beta = 0, a = 6/5, b = 0, c = 0; order 4; (kappa'')**2 = kappa**2 - (1/240)*kappa**6 - (1/6048)*kappa**8 + ...; kappa_r = 1.351 |
| tridiagonal 6th order (alpha = 2/11) | alpha = 2/11, beta = 0, a = 12/11, b = 3/11, c = 0; order 6; (kappa'')**2 = kappa**2 - (23/75600)*kappa**8 - (1/54000)*kappa**10 + ...; kappa_r = 1.777 |
| pentadiagonal 8th order (alpha = 344/1179, beta = 23/2358) | alpha = 344/1179, beta = 23/2358, a = 320/393, b = 310/393, c = 0; order 8; (kappa'')**2 = kappa**2 - (79/4762800)*kappa**10 - (2633/1320248160)*kappa**12 + ...; kappa_r = 2.092 |
| **Compact midpoint interpolation (staggered to collocated)** | |
| 4th order (alpha = 1/6) | alpha = 1/6, a = 4/3, b = 0 (weights a/2 on f_i, f_(i+1) and b/2 on f_(i-1), f_(i+2)); ratio of symbols = 1 - 1/128*kappa**4 + ... (order 4) |
| 6th order (alpha = 3/10) | alpha = 3/10, a = 3/2, b = 1/10 (weights a/2 on f_i, f_(i+1) and b/2 on f_(i-1), f_(i+2)); ratio of symbols = 1 - 1/2048*kappa**6 + ... (order 6) |
| **Boundary closures (one-sided compact)** | |
| first-derivative boundary closure, alpha = 0: f'_0 = (f_1 - f_0)/h | coefficients (a, b, ...) = [-1, 1]; exact for polynomials of degree <= 1 (order 1) |
| first-derivative boundary closure, alpha = 0: f'_0 explicit 3-point | coefficients (a, b, ...) = [-3/2, 2, -1/2]; exact for polynomials of degree <= 2 (order 2) |
| first-derivative boundary closure, alpha = 2: f'_0 + 2 f'_1 = (a f_0 + b f_1 + c f_2)/h | coefficients (a, b, ...) = [-5/2, 2, 1/2]; exact for polynomials of degree <= 3 (order 3) |
| first-derivative boundary closure, alpha = 3: f'_0 + 3 f'_1 = (a f_0 + b f_1 + c f_2 + d f_3)/h | coefficients (a, b, ...) = [-17/6, 3/2, 3/2, -1/6]; exact for polynomials of degree <= 4 (order 4) |
| second-derivative boundary closure f''_0 + 11 f''_1 = (a f_0 + b f_1 + c f_2 + d f_3)/h**2 | a = 13, b = -27, c = 15, d = -1; exact for polynomials of degree <= 4 (checked), third-order accurate truncation |

Dispersion-Relation-Preserving (DRP) Optimised Stencils:

| scheme | coefficients a_j (f'_i ~ (1/h) sum_j a_j f_(i+j), a_(-j) = -a_j, a_0 = 0); accuracy; resolution |
|---|---|
| Tam-Webb 7-point DRP (4th order conditions imposed, remaining freedom optimised over kappa) | a_1..a_3 = 0.770882380518, -0.166705904415, 0.020843142770 (fractions of 10**12 as quoted); sum_j j a_j reproduces 1 to 1e-9; kappa_r(0.01) = 1.247, kappa_r(0.001) = 1.059; compare central 6th order (7 points): 1.084 |
| Bogey-Bailly 11-point DRP (4th order, optimised) | a_1..a_5 = 0.872756993962, -0.286511173973, 0.090320001280, -0.020779405824, 0.002484594688 (fractions of 10**12 as quoted); sum_j j a_j reproduces 1 to 1e-9; kappa_r(0.01) = 1.742, kappa_r(0.001) = 1.573; compare central 6th order (7 points): 1.084 |

Summation-by-Parts (SBP) Operators:

SBP Definition (Kreiss-Scherer): a matrix D approximating d/dx on the grid x_0..x_(N-1) is an SBP operator if D = H**(-1) Q with H symmetric positive definite (the norm, defines (u,v)_H = u^T H v) and Q + Q^T = B = diag(-1, 0, ..., 0, 1); equivalently (D u, v)_H + (u, D v)_H = u_(N-1) v_(N-1) - u_0 v_0, the discrete integration by parts
SBP Energy Estimate: for u_t + D u = (boundary penalty terms) the identity d/dt \|\|u\|\|_H**2 = -(u_(N-1)**2 - u_0**2) + penalty terms gives a semidiscrete energy estimate without any assumption on the interior stencil; simultaneous approximation terms (SAT) impose boundary and interface conditions weakly while preserving the estimate
Accuracy Pairs (diagonal norm): diagonal-norm SBP first-derivative operators with interior order 2p have boundary-closure order p: (2,1), (4,2), (6,3), (8,4) (Kreiss-Scherer 1974, Strand 1994); block-norm (non-diagonal H) operators reach boundary order 2p-1 (Strand 1994), with the cost of non-diagonal quadrature; global convergence rate is p+1 for diagonal norms
SBP Norm as Quadrature: H = h*diag(h_i) acts as a quadrature rule: sum_i H_ii f(x_i) approximates integral f; exactness degree = 1 for the 2nd-order trapezoidal norm and 3 for the 4th-order diagonal norm (computed on a 16-point grid); 1^T H D u = u_(N-1) - u_0 holds for all u (exact telescoping)
SBP Second Derivative (Mattsson-Nordstrom): D_2 = H**(-1) (-M + B S) with M = D_1^T H D_1 + R symmetric positive semidefinite (narrow-stencil variants give M = D^T H C D for a positive diagonal C) and S a boundary first-derivative stencil; (u, D_2 v)_H = -u^T M v + u_(N-1) (S v)_(N-1) - u_0 (S v)_0 (discrete Green identity)
SBP Properties of the Operators Below: both operators are exact for constants and linear functions in all rows (D 1 = 0, D x = 1), the 4th-order operator is exact for polynomials of degree 2 in the boundary rows and degree 4 in interior rows; the SBP identity H D + D^T H = diag(-1,0,...,0,1) was checked exactly on 12 and 16 point grids; h scaling: D -> D/h, H -> h H
SBP Operators on Curvilinear Grids: with metric J (volume), H_J = J H and D_x = J**(-1) (D)(metric terms): the SBP property is preserved when the metric terms satisfy discrete geometric conservation laws (freestream preservation); skew-symmetric splitting of variable-coefficient convective terms mimics integration by parts: (1/2)(D(a u) + a D u) is energy stable

SBP Operator Matrices (exact, h = 1):

| operator | content |
|---|---|
| **Second-order SBP first derivative (N >= 3)** | |
| norm H (times h) | diag(1/2, 1, 1, ..., 1, 1/2) (trapezoidal rule) |
| rows of D (times 1/h) | row 0: [-1, 1, 0, ...]; interior row i: [-1/2, 0, 1/2] on columns i-1..i+1; row N-1: [..., 0, -1, 1] |
| Q = H D | Q = (1/2) times the antisymmetric central difference matrix, plus -1/2 at (0,0) and +1/2 at (N-1,N-1); Q + Q^T = diag(-1,0,...,0,1) |
| **Fourth-order SBP first derivative (N >= 8)** | |
| norm H (times h) | diag(17/48, 59/48, 43/48, 49/48, 1, ..., 1, 49/48, 43/48, 59/48, 17/48) |
| row 0 of D (times 1/h) on columns 0..3 | [-24/17, 59/34, -4/17, -3/34] |
| row 1 of D (times 1/h) on columns 0..2 | [-1/2, 0, 1/2] |
| row 2 of D (times 1/h) on columns 0..4 | [4/43, -59/86, 0, 59/86, -4/43] |
| row 3 of D (times 1/h) on columns 0..5 | [3/98, 0, -59/98, 0, 32/49, -4/49] |
| row 4 of D (times 1/h) on columns 2..6 | [1/12, -2/3, 0, 2/3, -1/12] |
| row 5 of D (times 1/h) on columns 3..7 | [1/12, -2/3, 0, 2/3, -1/12] |
| rows 4 .. N-5 of D (times 1/h) | interior fourth-order central stencil [1/12, -2/3, 0, 2/3, -1/12] on columns i-2..i+2 (rows 4 and 5 are already interior, the antisymmetry of Q fixes their entries); the last 4 rows are the mirror image with sign change: D[N-1-i][N-1-j] = -D[i][j] |
| Accuracy of the 4th-order operator | exact for degree <= 4 in interior rows (central), degree <= 2 in rows 0..3 (and 12..15 for N = 16); boundary truncation error O(h**2) in rows 0..3, global rate O(h**3) for energy-stable problems (diagonal norm) |

Non-Uniform and Stretched Grids:

| stencil | weights and error |
|---|---|
| **Three-point formulas, h1 = x_i - x_(i-1), h2 = x_(i+1) - x_i** | |
| first derivative, 3 points | f'(x_i) ~ -h2/(h1 (h1 + h2)) f_(i-1) + (h2 - h1)/(h1 h2) f_i + h1/(h2 (h1 + h2)) f_(i+1); error +(h1 h2/6) f'''(x_i) + O(h**3) (second order for any smooth grid) |
| second derivative, 3 points | f''(x_i) ~ 2/(h1 (h1 + h2)) f_(i-1) - 2/(h1 h2) f_i + 2/(h2 (h1 + h2)) f_(i+1); error ((h2 - h1)/3) f'''(x_i) + ((h1**2 - h1 h2 + h2**2)/12) f''''(x_i) + ...; the leading term is first order unless h2 = h1 |
| second derivative on smoothly varying grid | if h2 - h1 = O(h**2) (a smooth map x(xi) with uniform xi-spacing: h2 - h1 = x'' dxi**2 + ...) the first-order error term is O(h**2) (supraconvergence, Kreiss-Manteuffel-Swartz-Wendroff-White: second-order global convergence despite first-order truncation) |
| First-derivative weights on an arbitrary grid (any number of points) | w_j = l_j'(x_i) = prod_(m != j, i)(x_i - x_m) / prod_(m != j)(x_j - x_m) for j != i, and w_i = sum_(k != i) 1/(x_i - x_k) (differentiation matrix entries from the Lagrange basis); order n-1 for n points, order n for symmetric placement |
| stretched-grid derivative by coordinate map | x = x(xi), f_x = f_xi / x_xi, f_xx = (f_xixi - (x_xixi/x_xi) f_xi)/x_xi**2; central differences in xi (uniform step) of both factors give second-order schemes in x (metric terms from analytic x(xi) or from the same differences) |
| Geometric stretching grid x_(i+1) - x_i = r (x_i - x_(i-1)) | with ratio r = h2/h1: first-derivative weights (-r/(1+r), (r-1)/r, 1/(r(1+r)))/h1; second-derivative weights (2/(1+r), -2/r, 2/(r(1+r)))/h1**2; error constant for f'': (r - 1) h1/3 (first order in h1 unless r - 1 = O(h1)) |
| Second-derivative stencil with weights summing to zero and exactness of quadratics | any non-uniform second-derivative stencil on n points has order n-2 in general (n-1 for symmetric spacing, since the odd error term vanishes); at the boundary one-sided non-uniform stencils lose one order relative to the interior |
| Lagrange differentiation matrix D_ij on arbitrary nodes | D_ij = (w_j/w_i)/(x_i - x_j) for i != j, D_ii = -sum_(j != i) D_ij (barycentric weights w); D_ij f_j gives the derivative of the interpolating polynomial (rows sum to zero); second derivative D^(2) = D**2 (or Fornberg weights for local stencils) |

==================== SEVERAL VARIABLES, LATTICES, UMBRAL CALCULUS ====================


Finite Differences of Several Variables:

| stencil (step h in each direction) | weights and error |
|---|---|
| **Mixed and Laplacian stencils in 2D** | |
| mixed second derivative f_xy (4 points) | (f(x+h,y+k) - f(x+h,y-k) - f(x-h,y+k) + f(x-h,y-k))/(4 h k) = mu_x delta_x mu_y delta_y f/(h k) type central product, error (h**2 f_xxxy + k**2 f_xyyy)/6 + O(h**4) (moment check exact: weights +-1/4 at the corners) |
| 5-point Laplacian | (f(x+h,y) + f(x-h,y) + f(x,y+h) + f(x,y-h) - 4 f(x,y))/h**2 = Delta f + (h**2/12)(f_xxxx + f_yyyy) + O(h**4); stencil [[0,1,0],[1,-4,1],[0,1,0]]/h**2; symbol -4 (sin**2(kx h/2) + sin**2(ky h/2))/h**2 |
| 9-point Laplacian (compact, isotropic error) | (1/(6h**2)) [4 (E + W + N + S) + (NE + NW + SE + SW) - 20 f_c] = Delta f + (h**2/12) Delta**2 f + O(h**4) (error is a multiple of the biharmonic, so rotationally symmetric); stencil weights 4/6 edges, 1/6 corners, -20/6 centre |
| Mehrstellen (Collatz) 4th-order Poisson | (1/(6h**2)) [4 (E+W+N+S) + (NE+NW+SE+SW) - 20 u_c] = (1/12)(8 f_c + f_E + f_W + f_N + f_S) for Delta u = f: error O(h**4) because the h**2 Delta**2 u/12 term equals h**2 Delta f/12 = (1/12)(f_E + f_W + f_N + f_S - 4 f_c) up to O(h**4) |
| 13-point biharmonic Delta**2 | (20 u_c - 8 (E+W+N+S) + 2 (NE+NW+SE+SW) + (EE + WW + NN + SS))/h**4 = Delta**2 u + O(h**2) (moment check exact: weights sum to 0, fourth moments x**4 -> 24, x**2 y**2 -> 8 as required for u_xxxx + 2 u_xxyy + u_yyyy) |
| Rotated (diagonal) 5-point Laplacian | (f(x+h,y+h) + f(x+h,y-h) + f(x-h,y+h) + f(x-h,y-h) - 4 f)/(2 h**2) = Delta f + (h**2/12)(f_xxxx + 6 f_xxyy + f_yyyy) + O(h**4); the 9-point stencil is 2/3 of the 5-point plus 1/3 of the rotated 5-point (weights 4/6, 1/6, -20/6) |
| **3D Laplacian stencils** | |
| 7-point Laplacian | (sum of the 6 face neighbours - 6 f)/h**2 = Delta f + (h**2/12)(f_xxxx + f_yyyy + f_zzzz) + ...; second order |
| 19-point Laplacian | (1/(6h**2)) [2 (6 faces) + (12 edges) - 24 f_c]: weights 2/6 faces, 1/6 edges, -24/6 centre; error (h**2/12) Delta**2 f (isotropic, moment checked) |
| 27-point Laplacian | (1/(30 h**2)) [14 (6 faces) + 3 (12 edges) + (8 corners) - 128 f_c]: error (h**2/12) Delta**2 f (isotropic, moment checked) |
| **Gradient, Hessian, Jacobian by differences** | |
| Gradient by central differences | df/dx_i ~ (f(x + h e_i) - f(x - h e_i))/(2h), O(h**2), 2n function evaluations; forward version n evaluations (+1 shared) O(h) |
| Hessian by central differences | H_ii ~ (f(x+h e_i) - 2 f(x) + f(x - h e_i))/h**2, H_ij ~ (f(x+h e_i+h e_j) - f(x+h e_i - h e_j) - f(x - h e_i + h e_j) + f(x - h e_i - h e_j))/(4 h**2) (O(h**2)); total 2 n**2 + 1 evaluations including f(x) |
| Hessian by forward differences | H_ij ~ (f(x+h e_i+h e_j) - f(x+h e_i) - f(x+h e_j) + f(x))/h**2 (O(h)); evaluations (n+1)(n+2)/2 after exploiting symmetry (and f(x+2h e_i) for the diagonal) |
| Directional derivative | D_v f(x) ~ (f(x + h v) - f(x - h v))/(2 h) = grad f . v + O(h**2) for any direction v (one pair of evaluations regardless of dimension; the basis of Jacobian-vector products by differences) |
| Jacobian-vector product by differences | J(x) v ~ (F(x + h v) - F(x - h v))/(2 h) (central, O(h**2), 2 evaluations) or (F(x + h v) - F(x))/h with h ~ sqrt(eps)(1 + \|x\|)/\|v\| (forward, 1 extra evaluation); the cost of a full dense Jacobian is n evaluations (forward) before colouring |
| Taylor expansion in several variables | f(x + h) = sum_(k>=0) (h . grad)**k f(x)/k! = exp(h . grad) f(x): the multivariate shift operator E_h = exp(sum_i h_i D_i) = product of the 1D shifts E_i**(h_i/step_i) |
| Tensor-product difference operators | D_x (x) I and I (x) D_y act on a vectorised grid u = vec(U) as Kronecker products; Delta_h = D_xx (x) I + I (x) D_yy; eigenvectors are products of 1D eigenvectors and eigenvalues add (Kronecker sum) |
| Eigenvalues of the 1D Dirichlet second-difference matrix | tridiag(1,-2,1)/h**2 of size N has eigenvalues -(4/h**2) sin**2(j*pi/(2(N+1))) with eigenvectors sin(i j pi/(N+1)), j = 1..N; condition number cot**2(pi/(2(N+1))) ~ 4 (N+1)**2/pi**2 |
| Eigenvalues of the 2D five-point Dirichlet Laplacian | lambda_(jk) = -(4/h**2)(sin**2(j pi/(2(N+1))) + sin**2(k pi/(2(N+1)))), j,k = 1..N (sum of 1D eigenvalues); condition number of the discrete Poisson matrix cot**2(pi/(2(N+1))) again (same extreme ratio) |
| Fast Poisson solver by DST | because the eigenvectors are sines, the 5-point Poisson problem on an N x N grid is solved exactly by a 2D DST-I, a division by lambda_(jk) and the inverse DST in O(N**2 log N) operations (see the real trigonometric transforms catalog) |

Difference Operators on Lattices and Groups:

Difference Operators on Z**d: (Delta_i f)(n) = f(n + e_i) - f(n), (nabla_i f)(n) = f(n) - f(n - e_i); Delta_i and Delta_j commute; the discrete gradient is (Delta_1,...,Delta_d), the discrete Laplacian Delta_h = sum_i nabla_i Delta_i = sum_i (E_i + E_i**(-1) - 2) with symbol -4 sum_i sin**2(k_i/2)
Symbol on the Torus (Z/NZ)**d: on functions on Z_N the shift E is the circulant permutation matrix with eigenvalues e**(2 pi i j/N) and DFT eigenvectors; Delta has eigenvalues e**(2 pi i j/N) - 1, delta**2 has eigenvalues -4 sin**2(pi j/N), j = 0..N-1 (periodic discrete Laplacian, zero mode j = 0)
Cycle and Path Graph Laplacians: cycle C_N: Laplacian eigenvalues 2 - 2 cos(2 pi j/N), j = 0..N-1; path P_N (Neumann ends): 2 - 2 cos(pi j/N), j = 0..N-1; path with Dirichlet ends: 2 - 2 cos(pi j/(N+1)), j = 1..N; all are the second-difference matrix with corresponding boundary rows
Graph Laplacian as Difference Operator: L = D - A = sum_(edges {u,v}) (e_u - e_v)(e_u - e_v)^T = B B^T with B the oriented incidence matrix (discrete gradient), so (L f)(u) = sum_(v ~ u)(f(u) - f(v)) = -(discrete divergence of the discrete gradient); on Z**d with edge weights 1 it is minus the sum of second central differences (see the discrete vector calculus sibling)
Hypercube Laplacian: on {0,1}**n with Delta_i f(x) = f(x + e_i) - f(x) (addition mod 2): Delta_i**2 = -2 Delta_i, Walsh functions chi_S(x) = (-1)**(S.x) are eigenfunctions: Delta_i chi_S = -2 chi_S for i in S, 0 otherwise; the graph Laplacian eigenvalues are 2\|S\| with multiplicity C(n,\|S\|)
Cayley Graph and Group Difference Operators: for a finite abelian group G with generating set S = S^(-1), (Delta_S f)(g) = sum_(s in S) (f(g + s) - f(g)) is diagonalised by the characters chi of G with eigenvalues sum_(s in S)(chi(s) - 1) (real parts <= 0); for non-abelian G use irreducible representations (block diagonalisation)
Discrete Fourier Diagonalisation of Constant-Coefficient Difference Operators: any shift-invariant difference operator P(E) acts on a function on Z_N as the DFT multiplier P(e**(2 pi i j/N)); P(E) f = g is solved in O(N log N) by dividing DFT coefficients when P does not vanish at a root of unity (see the discrete Fourier catalog)
Lattice Summation Operators: on Z: Sigma = Delta**(-1) acts by f -> partial sums; its symbol 1/(e**(i k) - 1) is singular at k = 0 (the antidifference defined up to constants); on Z_N it exists only on mean-zero functions (sum_(m) Delta f(m) = 0 on a periodic grid)
Periodic Summation-by-Parts Identity: on Z_N: sum_m f(m) (Delta g)(m) = -sum_m (nabla f)(m) g(m) (no boundary terms); equivalently Delta^T = -nabla for the circulant matrices, and sum_m f delta**2 g = sum_m g delta**2 f

Umbral Calculus and Delta Operators:

Delta Operator (Rota): a shift-invariant operator Q on polynomials (commuting with E**a) with Q x = nonzero constant and Q(1) = 0; examples D, Delta, nabla, delta; every delta operator is Q = f(D) with f(0) = 0, f'(0) != 0
Basic Sequence of a Delta Operator: the unique polynomial sequence p_n (deg p_n = n) with p_0 = 1, p_n(0) = 0 (n >= 1), Q p_n = n p_(n-1); for Q = D: x**n; for Delta: x^falling(n); for nabla: x^rising(n); for delta: central factorials x^[n] = x (x + n/2 - 1)^falling(n-1); each satisfies the binomial type identity p_n(x + y) = sum_k C(n,k) p_k(x) p_(n-k)(y)
Binomial-Type Identity (Vandermonde): (x + y)^falling(n) = sum_(k=0..n) C(n,k) x^falling(k) y^falling(n-k) (Chu-Vandermonde); also (x+y)^rising(n) = sum_k C(n,k) x^rising(k) y^rising(n-k); equivalent to C(x+y,n) = sum_k C(x,k) C(y,n-k)
Central Factorial Powers: x^[n] = x (x + n/2 - 1)(x + n/2 - 2)...(x - n/2 + 1) (n factors, h = 1); delta x^[n] = n x^[n-1], x^[2m] = x**2 (x**2 - 1)(x**2 - 4)...(x**2 - (m-1)**2), x^[2m+1] = x (x**2 - 1/4)(x**2 - 9/4)...(x**2 - (m - 1/2)**2) (m >= 1)
Appell Sequences: A_n with A_n' = n A_(n-1) (basic operator D); the Bernoulli polynomials are the Appell sequence B_n(x) = (D/(e**D - 1)) x**n, equivalently Delta B_n = n x**(n-1) (the Delta-image of the Appell property)
Bernoulli Polynomials via Delta: B_n(x + 1) - B_n(x) = n x**(n-1), B_n(x) = sum_k C(n,k) B_k x**(n-k); thus Delta B_n = n x**(n-1) and Sigma x**(n-1) = B_n(x)/n (antidifference of a power); generating function t e**(x t)/(e**t - 1) = sum_n B_n(x) t**n/n!; B_1 = -1/2 convention
Faulhaber Formula: sum_(k=0..n-1) k**m = (B_(m+1)(n) - B_(m+1)(0))/(m+1) = (1/(m+1)) sum_(j=0..m) C(m+1,j) B_j n**(m+1-j) (B_1 = -1/2); the discrete antiderivative of x**m evaluated through the Bernoulli polynomial (see the discrete sums sibling for the full table)
Euler Polynomials via Sum Operator: E_n(x + 1) + E_n(x) = 2 x**n, so E_n(x) = (2/(e**D + 1)) x**n; alternating sums: sum_(k=0..n-1) (-1)**k k**m = (E_m(0) - (-1)**n E_m(n))/2 (Boole summation)
Gregory Coefficients as Integrals: G_n = integral(0..1) C(x,n) dx: G_0..G_7 = 1, 1/2, -1/12, 1/24, -19/720, 3/160, -863/60480, 275/24192 (Bernoulli numbers of the second kind); integral(x..x+h) f = h sum_n G_n Delta**n f(x) is the Gregory (Newton-Cotes) forward quadrature
Euler-Maclaurin Formula (operator form): sum_(k=a..b-1) f(k) = integral(a..b) f - (f(b) - f(a))/2 + sum_(j=1..m) B_(2j)/(2j)! (f**(2j-1)(b) - f**(2j-1)(a)) + R_m, from Delta**(-1) = 1/(e**D - 1) = D**(-1) - 1/2 + sum_j B_(2j) D**(2j-1)/(2j)!; exact (finite sum) when f is a polynomial of degree <= 2m
Mullin-Rota Transfer Principle: the umbral map x**n -> p_n(x) turns identities for powers into identities for the basic sequence of Q; e.g. (D x**n = n x**(n-1)) -> (Delta x^falling(n) = n x^falling(n-1)); Taylor f(x+a) = sum a**n D**n f/n! -> Newton f(x + a) = sum a^falling(n) Delta**n f/n! (a integer or general in the Newton series)
Sheffer Sequences and Binomial Type: a polynomial sequence is of binomial type iff its generating function is e**(x g(t)) with g a delta series; basic sequences of the delta operators Delta (falling), nabla (rising), D (monomials) and the Abel polynomials x (x - a n)**(n-1) (basic for the operator E**a D... with Q = D e**(-a D)) are the standard examples
Abel Polynomials: A_n(x; a) = x (x - a n)**(n-1) is the basic sequence of the delta operator Q = D e**(a D); binomial type: A_n(x + y; a) = sum_k C(n,k) A_k(x;a) A_(n-k)(y;a); Abel identity (x + y)**n = sum_k C(n,k) x (x - k a)**(k-1) (y + k a)**(n-k)
Lagrange-Buermann Link to Delta Operators: if Q = f(D) is a delta operator with compositional inverse f^(-1) = g then its basic sequence has generating function sum p_n(x) t**n/n! = e**(x g(t)) (Rota-Roman); for Delta: g(t) = ln(1 + t), recovering x^falling(n) (generating function (1 + t)**x)

Umbral Polynomial Tables:

| polynomial | expansion (exact; checked) |
|---|---|
| **Bernoulli numbers B_n (B_1 = -1/2)** | |
| B_0 .. B_20 | 1, -1/2, 1/6, 0, -1/30, 0, 1/42, 0, -1/30, 0, 5/66, 0, -691/2730, 0, 7/6, 0, -3617/510, 0, 43867/798, 0, -174611/330 |
| **Bernoulli polynomials B_n(x)** | |
| B_2(x) | x**2 - x + 1/6 |
| B_3(x) | x**3 - (3/2)*x**2 + (1/2)*x |
| B_4(x) | x**4 - 2*x**3 + x**2 - 1/30 |
| B_5(x) | x**5 - (5/2)*x**4 + (5/3)*x**3 - (1/6)*x |
| B_6(x) | x**6 - 3*x**5 + (5/2)*x**4 - (1/2)*x**2 + 1/42 |
| B_7(x) | x**7 - (7/2)*x**6 + (7/2)*x**5 - (7/6)*x**3 + (1/6)*x |
| B_8(x) | x**8 - 4*x**7 + (14/3)*x**6 - (7/3)*x**4 + (2/3)*x**2 - 1/30 |
| **Euler polynomials E_n(x)** | |
| E_1(x) | x - 1/2 |
| E_2(x) | x**2 - x |
| E_3(x) | x**3 - (3/2)*x**2 + 1/4 |
| E_4(x) | x**4 - 2*x**3 + x |
| E_5(x) | x**5 - (5/2)*x**4 + (5/2)*x**2 - 1/2 |
| E_6(x) | x**6 - 3*x**5 + 5*x**3 - 3*x |
| E_7(x) | x**7 - (7/2)*x**6 + (35/4)*x**4 - (21/2)*x**2 + 17/8 |
| **Euler numbers E_n(1/2) * 2**n** | |
| values for n = 0..10 | 1, 0, -1, 0, 5, 0, -61, 0, 1385, 0, -50521 |
| **Central factorials x^[n] (h = 1)** | |
| x^[2] | x**2 |
| x^[3] | x**3 - (1/4)*x |
| x^[4] | x**4 - x**2 |
| x^[5] | x**5 - (5/2)*x**3 + (9/16)*x |
| x^[6] | x**6 - 5*x**4 + 4*x**2 |
| x^[7] | x**7 - (35/4)*x**5 + (259/16)*x**3 - (225/64)*x |
| **Powers in central factorial basis x**n = sum T(n,k) x^[k]** | |
| x**2 | x^[2] |
| x**3 | x^[3] + 1/4*x^[1] |
| x**4 | x^[4] + x^[2] |
| x**5 | x^[5] + 5/2*x^[3] + 1/16*x^[1] |
| x**6 | x^[6] + 5*x^[4] + x^[2] |
| x**7 | x^[7] + 35/4*x^[5] + 91/16*x^[3] + 1/64*x^[1] |
| x**8 | x^[8] + 14*x^[6] + 21*x^[4] + x^[2] |
| **Gregory coefficients G_n = integral(0..1) C(x,n) dx** | |
| G_8 .. G_11 | -33953/3628800, 8183/1036800, -3250433/479001600, 4671/788480 |
