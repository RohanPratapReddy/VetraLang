Scope: Exhaustive Partial Fraction Expansion (PFE) catalog over R, C, Q, F_q[x], Z, Laplace s-domain, Z-transform, Fourier w-domain, meromorphic Mittag-Leffler series, matrix resolvents, and multivariate Leinartas decompositions: existence and uniqueness theorems, every decomposition case (distinct, repeated, irreducible quadratic, mixed, improper, complex factors), every method (equate coefficients, Heaviside, derivative/residue, limit, Lagrange/Hermite, Bezout, Horner), parametric and numeric worked families, roots-of-unity and cyclotomic denominators, Mittag-Leffler pole expansions of trigonometric, hyperbolic, Gamma and digamma functions, integration of rational functions (Hermite-Ostrogradsky, Rothstein-Trager, Lazard-Rioboo-Trager, Bronstein) with antiderivatives and definite integrals, inverse Laplace and inverse Z-transforms, generating functions and linear recurrences, Pade approximants and continued fractions, residue and contour links, symbolic algorithms, finite-field and multivariate decompositions, numerical conditioning, and signal/control/machine-learning uses (transfer functions, Foster/Cauer, AAA, Loewner, vector fitting, resolvents, state-space models).

Euclidean Polynomial Division (Improper -> Proper): deg(P) >= deg(Q) -> P(x)/Q(x) = S(x) + R(x)/Q(x), with deg(R) < deg(Q)
Existence & Uniqueness (PID / UFD): Q(x) = c * prod_i Q_i(x)**m_i (coprime irreducibles) -> unique R(x)/Q(x) = sum_i sum_(j=1..m_i) A_(ij)(x) / Q_i(x)**j, deg(A_(ij)) < deg(Q_i)
Heaviside Cover-Up Rule (Simple Pole r): A_r = R(r) / Q'(r) = lim_(x->r) (x - r) * R(x) / Q(x)
Repeated Linear Pole Rule (order m at r): A_j = (1 / (m - j)!) * d**(m-j)/dx**(m-j) [ (x - r)**m * R(x) / Q(x) ] |_(x=r) for j = 1..m
Irreducible Quadratic Rule (over R): (x**2 + p*x + q)**m -> sum_(j=1..m) (B_j*x + C_j) / (x**2 + p*x + q)**j, p**2 - 4*q < 0
Complex-to-Real Pairing: A/(x - (a + i*b)) + A*/(x - (a - i*b)) -> (2*Re(A)*(x - a) - 2*Im(A)*b) / ((x - a)**2 + b**2)
Symmetric / Lagrange Interpolation PFE: deg(P) < n, distinct r_1..r_n -> P(x)/prod(x - r_i) = sum_(i=1..n) (P(r_i) / prod_(j!=i)(r_i - r_j)) / (x - r_i)
Logarithmic Derivative PFE: Q'(x) / Q(x) -> sum_i m_i / (x - r_i) (exact over C)
Clearing Denominators (Undetermined Coefficients): equate R(x) = sum A_ij(x) * (Q(x) / Q_i(x)**j) and solve linear system in coefficients
Bezout Coprime Splitting: gcd(U, V) = 1 -> S*U + T*V = 1 -> 1/(U*V) = T/U + S/V


Partial Fraction Expansion Table:

| expression | partial fraction expansion |
|------------|----------------------------|
| **Distinct linear factors** | |
| 1 / ((x - a)*(x - b)) (a != b) | 1/(a - b) * (1/(x - a) - 1/(x - b)) |
| (p*x + q) / ((x - a)*(x - b)) (a != b) | ((p*a + q)/(a - b))/(x - a) + ((p*b + q)/(b - a))/(x - b) |
| 1 / (x**2 - a**2) | (1/(2*a)) * (1/(x - a) - 1/(x + a)) |
| x / (x**2 - a**2) | (1/2) * (1/(x - a) + 1/(x + a)) |
| 1 / ((x - a)*(x - b)*(x - c)) | 1/((a-b)*(a-c)*(x-a)) + 1/((b-a)*(b-c)*(x-b)) + 1/((c-a)*(c-b)*(x-c)) |
| 1 / (x * (x + a)) | (1/a) * (1/x - 1/(x + a)) |
| 1 / (x * (x**2 - a**2)) | -1/(a**2*x) + 1/(2*a**2*(x - a)) + 1/(2*a**2*(x + a)) |
| **Repeated linear factors** | |
| 1 / (x * (x - a)**2) | 1/(a**2*x) - 1/(a**2*(x - a)) + 1/(a*(x - a)**2) |
| x / (x - a)**2 | 1/(x - a) + a/(x - a)**2 |
| x**2 / (x - a)**3 | 1/(x - a) + 2*a/(x - a)**2 + a**2/(x - a)**3 |
| 1 / ((x - a)**2 * (x - b)**2) | 1/(a-b)**2 * (1/(x-a)**2 + 1/(x-b)**2) - 2/(a-b)**3 * (1/(x-a) - 1/(x-b)) |
| (x + c) / ((x - a)*(x - b)**2) | (a+c)/((a-b)**2*(x-a)) - (a+c)/((a-b)**2*(x-b)) + (b+c)/((b-a)*(x-b)**2) |
| P(x) / (x - r)**m (Taylor shift) | sum_(k=0..deg P) (P^(k)(r) / k!) / (x - r)**(m - k) |
| **Irreducible quadratics over R and complex splitting over C** | |
| 1 / (x**2 + a**2) (over C) | 1/(2*i*a) * (1/(x - i*a) - 1/(x + i*a)) |
| x / (x**2 + a**2) (over C) | (1/2) * (1/(x - i*a) + 1/(x + i*a)) |
| 1 / (x * (x**2 + a**2)) | 1/(a**2*x) - x/(a**2*(x**2 + a**2)) |
| 1 / ((x - r)*(x**2 + a**2)) | 1/((r**2+a**2)*(x - r)) - (x + r)/((r**2+a**2)*(x**2 + a**2)) |
| 1 / ((x**2 + a**2)*(x**2 + b**2)) (a != b) | 1/(b**2 - a**2) * (1/(x**2 + a**2) - 1/(x**2 + b**2)) |
| 1 / (x**4 + a**4) (Sophie Germain over R) | (1/(2*sqrt(2)*a**3)) * ((x + a*sqrt(2))/(x**2 + sqrt(2)*a*x + a**2) - (x - a*sqrt(2))/(x**2 - sqrt(2)*a*x + a**2)) |
| 1 / (x**3 - a**3) | 1/(3*a**2*(x - a)) - (x + 2*a)/(3*a**2*(x**2 + a*x + a**2)) |
| 1 / (x**3 + a**3) | 1/(3*a**2*(x + a)) - (x - 2*a)/(3*a**2*(x**2 - a*x + a**2)) |
| 1 / (x**4 - a**4) | 1/(4*a**3)*(1/(x-a) - 1/(x+a)) - 1/(2*a**2*(x**2 + a**2)) |
| 1 / (x**n - 1) (over C, omega = e**(2*pi*i/n)) | (1/n) * sum_(k=0..n-1) omega**k / (x - omega**k) |
| 1 / (x**n + 1) (over C, zeta_k = e**(i*pi*(2k+1)/n)) | -(1/n) * sum_(k=0..n-1) zeta_k / (x - zeta_k) |
| **Repeated irreducible quadratics & improper rationals** | |
| x**2 / (x**2 + a**2)**2 | 1/(x**2 + a**2) - a**2/(x**2 + a**2)**2 |
| 1 / (x * (x**2 + a**2)**2) | 1/(a**4*x) - x/(a**4*(x**2 + a**2)) - x/(a**2*(x**2 + a**2)**2) |
| (x**2 + 1) / (x - 1) (improper) | x + 1 + 2/(x - 1) |
| x**3 / (x**2 + a**2) (improper) | x - a**2*x / (x**2 + a**2) |
| x**n / (x - a) (improper) | sum_(k=0..n-1) a**k * x**(n-1-k) + a**n / (x - a) |

==================== DOMAIN-SPECIFIC PARTIAL FRACTIONS (INTEGRAL, LAPLACE, Z, FOURIER) ====================

Domain PFE Rules:

Hermite-Ostrogradsky Rational Integration: integral P(x)/Q(x) dx -> P_1(x)/Q_1(x) + integral P_2(x)/Q_2(x) dx (Q_2 square-free, Q_1 = gcd(Q, Q'))
Laplace s-Domain PFE: F(s) = sum A_k/(s - p_k) + sum B_kj/(s - p_k)**j + sum (C_l*s + D_l)/((s+a_l)**2 + w_l**2) -> direct sum of exponentials & damped sinusoids
Z-Transform z**(-1)-Domain PFE: expand X(z)/z (or X(z) in z**(-1)) -> sum A_k/(1 - p_k*z**(-1)) + sum B_kj/(1 - p_k*z**(-1))**j
Fourier / Spectral Factorization PFE: S(w) = N(w**2)/D(w**2) -> H(i*w)*H(-i*w) with all poles of H in LHP

Domain PFE Table:

| expression | partial fraction / domain consequence |
|------------|---------------------------------------|
| integral A / (x - r) dx | A * ln(\|x - r\|) + C |
| integral A / (x - r)**m dx (m >= 2) | -A / ((m - 1) * (x - r)**(m - 1)) + C |
| integral (B*x + C) / ((x + a)**2 + b**2) dx | (B/2)*ln((x+a)**2 + b**2) + ((C - B*a)/b)*atan((x+a)/b) + C_0 |
| L**(-1){A / (s - r)**m} | A * t**(m - 1) / (m - 1)! * e**(r*t) * H(t) |
| L**(-1){(A*s + B) / ((s + a)**2 + w**2)} | e**(-a*t) * (A*cos(w*t) + ((B - A*a)/w)*sin(w*t)) * H(t) |
| Z**(-1){A / (1 - p*z**(-1))**k} (\|z\| > \|p\|) | A * C(n + k - 1, k - 1) * p**n * u[n] |
| Z**(-1){A / (1 - p*z**(-1))} (\|z\| < \|p\|) | -A * p**n * u[-n - 1] |

==================== MEROMORPHIC, MATRIX, MULTIVARIATE, AND NUMBER-THEORETIC PFE ====================

Advanced PFE Rules:

Mittag-Leffler Meromorphic PFE: f(z) = f(0) + sum_(n=1..inf) b_n * (1/(z - a_n) + 1/a_n) (simple poles a_n with residues b_n)
Matrix Resolvent Spectral PFE: (s*I - A)**(-1) -> sum_(k=1..r) sum_(j=1..m_k) (A - lambda_k*I)**(j-1) * P_k / (s - lambda_k)**j (P_k = eigenprojections)
MIMO LTI Gilbert Modal PFE: H(s) = C*(s*I - A)**(-1)*B + D -> D + sum_k R_k / (s - lambda_k) (distinct eigenvalues)
Leinartas Theorem (Multivariate PFE): P(x) / prod Q_i(x)**m_i -> sum of fractions whose denominators have algebraically independent zero sets or <= n factors
Integer / Telescoping PFE: 1 / (n*(n + k)) -> (1/k) * (1/n - 1/(n + k))
Finite-Field PFE over F_q[x]: same Euclidean + Bezout + formal-derivative structure; multiplicity <= char(F_q) uses Hasse derivatives

Meromorphic, Matrix, and Discrete PFE Table:

| expression | partial fraction expansion |
|------------|----------------------------|
| pi * cot(pi*z) | 1/z + sum_(n=1..inf) 2*z / (z**2 - n**2) |
| pi * tan(pi*z) | sum_(n=0..inf) 2*z / ((n + 1/2)**2 - z**2) |
| pi * csc(pi*z) | 1/z + sum_(n=1..inf) (-1)**n * 2*z / (z**2 - n**2) |
| pi * sec(pi*z) | sum_(n=0..inf) (-1)**n * (2*n + 1) / ((n + 1/2)**2 - z**2) |
| pi**2 / sin(pi*z)**2 | sum_(n=-inf..inf) 1 / (z - n)**2 |
| coth(z) | 1/z + sum_(n=1..inf) 2*z / (z**2 + n**2*pi**2) |
| psi(z) + gamma_E (digamma) | sum_(n=0..inf) (1/(n + 1) - 1/(z + n)) |
| 1 / (n*(n + 1)) (telescoping) | 1/n - 1/(n + 1) |
| 1 / (n*(n + 1)*...*(n + k)) | (1/k) * (1/(n*...*(n+k-1)) - 1/((n+1)*...*(n+k))) |
| a / (p*q) (coprime p, q in Z; u*q + v*p = a) | u/p + v/q (Egyptian / Farey splitting) |
| (s*I - A)**(-1) (diagonalizable A = V*diag(lambda)*V**(-1)) | sum_(k=1..n) (v_k * w_k^T) / (s - lambda_k) |
| P(x, y) / ((x - a)*(y - b)) (bivariate) | already Leinartas-reduced (2 independent hyperplanes) |
| 1 / (x * y * (x + y)) (bivariate dependent) | requires algebraic identity or Groebner/Leinartas reduction |

==================== PARTIAL FRACTIONS: EXISTENCE, UNIQUENESS, AND THE FULL RULE SET ====================


Foundations and Decomposition Rules:

Partial Fraction Theorem over a Field K: for P, Q in K[x], Q != 0, there are unique polynomials S, A_(ij) with P/Q = S + sum_i sum_(j=1..m_i) A_(ij)/Q_i**j where Q = c*prod Q_i**m_i is the factorization into monic irreducibles over K and deg(A_(ij)) < deg(Q_i)
Polynomial Part Uniqueness: S = quotient of P by Q (Euclidean division P = S*Q + R, deg R < deg Q); S = 0 iff deg P < deg Q (proper fraction)
Number of Unknowns: a proper P/Q has exactly deg(Q) free coefficients in its partial fraction form (sum over i of m_i*deg(Q_i) = deg Q), so equating coefficients gives a square linear system with a unique solution
Existence Proof Sketch (Bezout): gcd(U, V) = 1 -> S*U + T*V = 1 -> P/(U*V) = P*T/U + P*S/V; iterate over coprime factors, then reduce each numerator mod its denominator and expand in Q_i-adic digits
Q_i-adic Expansion of a Numerator: for R with deg R < m*deg(Q_i): R = sum_(j=0..m-1) A_(m-j) * Q_i**j with deg(A_k) < deg(Q_i) (repeated division by Q_i) -> R/Q_i**m = sum_(j=1..m) A_j/Q_i**j
Irreducibles over C: Q_i(x) = x - r_i only (fundamental theorem of algebra): P/Q = S + sum_i sum_(j=1..m_i) A_(ij)/(x - r_i)**j with constants A_(ij) in C
Irreducibles over R: Q_i is linear (x - r) or an irreducible quadratic x**2 + p*x + q with p**2 - 4*q < 0: numerators are constants A for linear, B*x + C for quadratic
Irreducibles over Q: Q_i are the irreducible factors over Q (cyclotomic factors Phi_d, Eisenstein-type polynomials, etc.) and may have any degree; numerators have degree < deg Q_i
Irreducibles over F_p: Q_i are irreducible over F_p (degrees divide structure of x**(p**k) - x); P/Q has the same shape; the formal derivative can vanish (Q' = 0 when Q is a p-th power)
Distinct Real Linear Factors: P/((x - r_1)...(x - r_n)) with deg P < n -> sum_i A_i/(x - r_i), A_i = P(r_i)/prod_(j!=i)(r_i - r_j)
Repeated Linear Factor: P/((x - r)**m * G(x)) with G(r) != 0 -> sum_(j=1..m) A_j/(x - r)**j + (terms of G), A_(m-k) = (1/k!) * d**k/dx**k [P(x)/G(x)] at x = r, k = 0..m-1
Irreducible Quadratic Factor: P/((x**2 + p*x + q) * G(x)) -> (B*x + C)/(x**2 + p*x + q) + (terms of G), p**2 - 4*q < 0
Repeated Irreducible Quadratic: P/((x**2 + p*x + q)**m * G(x)) -> sum_(j=1..m) (B_j*x + C_j)/(x**2 + p*x + q)**j + (terms of G)
Mixed Factors: the decomposition is the sum of the contributions of each factor type separately; unknown coefficient count = deg Q
Improper Fraction: deg P >= deg Q -> first divide (long or synthetic division): P/Q = S + R/Q, then decompose R/Q; S has degree deg P - deg Q
Complex Linear Factors (conjugate pairs): for real P, Q the coefficient at the conjugate pole is the complex conjugate: A_(ij)(conj r) = conj(A_(ij)(r)); real form: 2*Re(A/(x - r)**j)
Real Form of a Conjugate Pair (simple): A/(x - (a + i*b)) + conj(A)/(x - (a - i*b)) = (2*Re(A)*(x - a) - 2*Im(A)*b)/((x - a)**2 + b**2)
Real Form of a Conjugate Pair (order j): A/(x - r)**j + conj(A)/(x - conj(r))**j = 2*Re(A*(x - conj(r))**j)/((x - a)**2 + b**2)**j, r = a + i*b
Method - Equate Coefficients: multiply by Q, expand, equate coefficients of x**k for k = 0..deg Q - 1 -> linear system in the unknowns; always solvable and unique
Method - Substitution of Values: substitute deg Q convenient values of x (roots of Q first) into P = sum A * (Q/Q_i**j); roots of Q kill all but one group of terms
Method - Heaviside Cover-Up (simple pole): A_r = [(x - r) * P(x)/Q(x)] at x = r = P(r)/Q'(r): cover the factor (x - r) in Q and evaluate the rest at r
Method - Derivative Formula (pole of order m): A_(r,m-k) = (1/k!) * d**k/dx**k [(x - r)**m * P(x)/Q(x)] at x = r, k = 0..m-1; A_(r,1) = Res(P/Q, r)
Method - Limit at Infinity: lim_(x->inf) x * P(x)/Q(x) = sum of simple-pole residues when deg Q = deg P + 1 (= leading coefficient ratio); use it to determine the last unknown
Method - Large-x Comparison: expand both sides in 1/x and match the first few coefficients (sum of residues of P/Q equals the coefficient of 1/x at infinity)
Method - Residue Calculus: coefficient of 1/(x - r) in P/Q is Res_(x=r) P/Q = (1/(m-1)!) * d**(m-1)/dx**(m-1) [(x - r)**m P/Q] at r; sum of all finite residues = coefficient of 1/x at x -> inf
Method - Laurent Expansion at the Pole: expand P/Q = sum_k c_k*(x - r)**k near r; the principal part sum_(k<0) c_k*(x - r)**k is exactly the partial-fraction contribution of r
Method - Taylor Shift (Horner Scheme): to expand P/(x - r)**m: write P(x) = sum_k c_k*(x - r)**k by repeated synthetic division by (x - r) (Ruffini-Horner), then P/(x - r)**m = sum_k c_k*(x - r)**(k - m)
Method - Lagrange Interpolation Form: deg P < n, nodes r_i distinct: P(x) = sum_i P(r_i)*prod_(j!=i)(x - r_j)/(r_i - r_j); dividing by prod(x - r_j) gives the simple-pole partial fractions
Method - Hermite (Confluent) Interpolation Form: P/Q with multiple poles <-> Hermite interpolation of P at the roots of Q with multiplicities; the PFE coefficients are the scaled derivatives of P/G at the poles
Method - Bezout / Extended Euclid: gcd(U, V) = 1: find S, T with S*U + T*V = 1 by the extended Euclidean algorithm; then 1/(U*V) = T/U + S/V; e.g. U = x - a, V = x - b: S = -1/(a - b), T = 1/(a - b) gives 1/((x-a)(x-b)) = (1/(a-b))*(1/(x-a) - 1/(x-b))
Method - Differentiation Trick: differentiate a simple PFE with respect to a parameter or x to obtain the repeated-pole PFE: d/da [1/(x - a)] = 1/(x - a)**2
Method - Coefficient from Series: if P/Q = sum c_n*x**n near 0 and Q has simple poles r_i, then c_n = -sum_i A_i/r_i**(n+1) when P/Q = sum A_i/(x - r_i) (proper)
Check - Sum of Residues: for proper P/Q, sum over simple poles of A_i = lim x*P/Q; for deg Q >= deg P + 2 the sum of residues is 0
Check - Value at a Point: substitute any non-pole x into both sides; a mismatch detects an arithmetic error
Uniqueness under Degree Constraint: two decompositions with deg(A_(ij)) < deg(Q_i) and the same S coincide (unique factorization of denominators); without the degree bound the representation is not unique
Partial Fractions in Terms of Q': if Q has only simple roots r_i then P/Q = S + sum_i P(r_i)/(Q'(r_i)*(x - r_i)) for deg P < deg Q (this is Lagrange interpolation / Heaviside)
Sum Over Roots Formula: sum_(Q(r)=0) P(r)/Q'(r) = 0 if deg P <= deg Q - 2; = leading coefficient ratio if deg P = deg Q - 1 (Euler-Jacobi / Lagrange identity)
Euler-Jacobi Identity: sum_(i) r_i**k / Q'(r_i) = 0 for 0 <= k <= n - 2, = 1/lc(Q) for k = n - 1 (n = deg Q, distinct roots)
Logarithmic Derivative Form: Q'(x)/Q(x) = sum_i m_i/(x - r_i) (all roots over C); more generally P'/P + Q'/Q gives the PFE of (PQ)'/(PQ)
Derivative of PFE: d/dx [A/(x - r)**j] = -j*A/(x - r)**(j+1): differentiating a PFE termwise stays a PFE
Degree of Polynomial Part after Operations: deg S = deg P - deg Q for improper P/Q; product of two proper fractions is proper; sum of proper fractions is proper
Parity Symmetry: if P/Q is even (resp. odd) then its poles come in pairs +-r with A(-r) = -A(r) (even, simple poles) or A(-r) = A(r) (odd, simple poles)
Real Coefficients Symmetry: for P, Q real: poles are real or in conjugate pairs and residues at conjugate poles are conjugate; the PFE over R has only real coefficients
Rational Function Basis: over C the functions 1, x**k (k >= 0) and 1/(x - r)**j (j >= 1, r in C) form a basis of C(x) as a vector space (Hamel basis of the rational function field)
Partial Fractions of 1/Q (Q simple roots): 1/Q(x) = sum_i 1/(Q'(r_i)*(x - r_i)); e.g. Q = x**n - 1: r_k = omega**k, Q'(r_k) = n*omega**(-k) = n*r_k**(n-1)

Distinct Real Linear Factors: Parametric Families:

| expression | partial fraction expansion |
|---|---|
| **Two distinct linear factors** | |
| 1 / (x*(x + a)) | (1/a)*(1/x - 1/(x + a)) |
| 1 / (x*(a - x)) | (1/a)*(1/x + 1/(a - x)) |
| 1 / ((x - a)*(x - b)) | (1/(a - b))*(1/(x - a) - 1/(x - b)) |
| 1 / ((x + a)*(x + b)) | (1/(b - a))*(1/(x + a) - 1/(x + b)) |
| 1 / ((x - a)*(b - x)) | (1/(b - a))*(1/(x - a) + 1/(b - x)) |
| x / ((x - a)*(x - b)) | (a/(a - b))/(x - a) + (b/(b - a))/(x - b) |
| (p*x + q) / ((x - a)*(x - b)) | ((p*a + q)/(a - b))/(x - a) + ((p*b + q)/(b - a))/(x - b) |
| (p*x + q) / (x**2 - a**2) | ((p*a + q)/(2*a))/(x - a) + ((p*a - q)/(2*a))/(x + a) |
| 1 / (x**2 - a**2) | (1/(2*a))*(1/(x - a) - 1/(x + a)) |
| x / (x**2 - a**2) | (1/2)*(1/(x - a) + 1/(x + a)) |
| 1 / (a**2 - x**2) | (1/(2*a))*(1/(a - x) + 1/(a + x)) |
| x / (a**2 - x**2) | (1/2)*(1/(a - x) - 1/(a + x)) |
| 1 / (x**2 + (a + b)*x + a*b) | (1/(b - a))*(1/(x + a) - 1/(x + b)) |
| 1 / ((p*x + q)*(r*x + s)) | (1/(p*s - q*r))*(p/(p*x + q) - r/(r*x + s)) |
| 1 / (x*(1 - x)) | 1/x + 1/(1 - x) |
| 1 / (x*(1 + x)) | 1/x - 1/(1 + x) |
| 1 / (x**2 - 1) | (1/2)*(1/(x - 1) - 1/(x + 1)) |
| 1 / (x**2 + x) | 1/x - 1/(x + 1) |
| **Three distinct linear factors** | |
| 1 / (x*(x - a)*(x - b)) | 1/(a*b*x) + 1/(a*(a - b)*(x - a)) + 1/(b*(b - a)*(x - b)) |
| 1 / ((x - a)*(x - b)*(x - c)) | 1/((a - b)*(a - c)*(x - a)) + 1/((b - a)*(b - c)*(x - b)) + 1/((c - a)*(c - b)*(x - c)) |
| x / ((x - a)*(x - b)*(x - c)) | a/((a - b)*(a - c)*(x - a)) + b/((b - a)*(b - c)*(x - b)) + c/((c - a)*(c - b)*(x - c)) |
| x**2 / ((x - a)*(x - b)*(x - c)) | a**2/((a - b)*(a - c)*(x - a)) + b**2/((b - a)*(b - c)*(x - b)) + c**2/((c - a)*(c - b)*(x - c)) |
| 1 / (x*(x**2 - a**2)) | -1/(a**2*x) + 1/(2*a**2*(x - a)) + 1/(2*a**2*(x + a)) |
| 1 / (x*(x - a)*(x + a)) | -1/(a**2*x) + 1/(2*a**2*(x - a)) + 1/(2*a**2*(x + a)) |
| **Four and more distinct linear factors (Lagrange form)** | |
| 1 / ((x - a)*(x - b)*(x - c)*(x - d)) | 1/((a-b)*(a-c)*(a-d)*(x-a)) + 1/((b-a)*(b-c)*(b-d)*(x-b)) + 1/((c-a)*(c-b)*(c-d)*(x-c)) + 1/((d-a)*(d-b)*(d-c)*(x-d)) |
| 1 / (x*(x - a)*(x - b)*(x - c)) | -1/(a*b*c*x) + 1/(a*(a-b)*(a-c)*(x-a)) + 1/(b*(b-a)*(b-c)*(x-b)) + 1/(c*(c-a)*(c-b)*(x-c)) |
| 1 / ((x**2 - a**2)*(x**2 - b**2)) | 1/((a**2 - b**2)*(2*a))*(1/(x - a) - 1/(x + a)) - 1/((a**2 - b**2)*(2*b))*(1/(x - b) - 1/(x + b)) |
| x**2 / ((x**2 - a**2)*(x**2 - b**2)) | (1/(a**2 - b**2))*(a**2/(x**2 - a**2) - b**2/(x**2 - b**2)) |
| 1 / (x*(x**2 - a**2)*(x**2 - b**2)) | 1/(a**2*b**2*x) + (1/(2*a**2*(a**2 - b**2)))*(1/(x - a) + 1/(x + a)) - (1/(2*b**2*(a**2 - b**2)))*(1/(x - b) + 1/(x + b)) |
| 1 / (x**4 - (a**2 + b**2)*x**2 + a**2*b**2) | (1/(a**2 - b**2))*(1/(x**2 - a**2) - 1/(x**2 - b**2)) |
| **Reciprocal-sum identities (telescoping in x)** | |
| 1 / (x*(x + 1)) | 1/x - 1/(x + 1) |
| 1 / (x*(x + 1)*(x + 2)) | (1/2)*(1/x - 2/(x + 1) + 1/(x + 2)) |
| 1 / (x*(x + 1)*(x + 2)*(x + 3)) | (1/6)*(1/x - 3/(x + 1) + 3/(x + 2) - 1/(x + 3)) |
| 1 / (x*(x + h)) | (1/h)*(1/x - 1/(x + h)) |
| 1 / (x*(x + h)*(x + 2*h)) | (1/(2*h**2))*(1/x - 2/(x + h) + 1/(x + 2*h)) |
| 1 / ((x + 1)*(x + 2)*(x + 3)) | (1/2)*(1/(x + 1) - 2/(x + 2) + 1/(x + 3)) |
| 1 / (x*(x - 1)*(x - 2)) | (1/2)*(1/x - 2/(x - 1) + 1/(x - 2)) |
| (2*x + 1) / (x**2*(x + 1)**2) | 1/x**2 - 1/(x + 1)**2 |
| (2*x + 1) / (x*(x + 1)) | 1/x + 1/(x + 1) |
| 1 / (x**2 - 4) | (1/4)*(1/(x - 2) - 1/(x + 2)) |
| 1 / (x**2 - 9) | (1/6)*(1/(x - 3) - 1/(x + 3)) |
| 1 / (x**2 - 3*x + 2) | 1/(x - 2) - 1/(x - 1) |
| 1 / (x**2 - 5*x + 6) | 1/(x - 3) - 1/(x - 2) |
| 1 / (x**2 + 3*x + 2) | 1/(x + 1) - 1/(x + 2) |
| x / (x**2 + 3*x + 2) | 2/(x + 2) - 1/(x + 1) |
| (3*x + 5) / (x**2 + 3*x + 2) | 2/(x + 1) + 1/(x + 2) |
| (x + 3) / (x**2 - x - 2) | (5/3)/(x - 2) - (2/3)/(x + 1) |
| (5*x - 3) / (x**2 - 2*x - 3) | 3/(x - 3) + 2/(x + 1) |
| 1 / (x**3 - x) | -1/x + (1/2)/(x - 1) + (1/2)/(x + 1) |
| 1 / (x**3 - 4*x) | -(1/4)/x + (1/8)/(x - 2) + (1/8)/(x + 2) |
| (x**2 + 1) / (x**3 - x) | -1/x + 1/(x - 1) + 1/(x + 1) |
| (2*x**2 - 3*x + 1) / (x*(x - 1)*(x + 2)) | (-1/2)/x + (5/2)/(x + 2) |
| 1 / (x**3 - 6*x**2 + 11*x - 6) | (1/2)/(x - 1) - 1/(x - 2) + (1/2)/(x - 3) |
| x / (x**3 - 6*x**2 + 11*x - 6) | (1/2)/(x - 1) - 2/(x - 2) + (3/2)/(x - 3) |
| (x**2 + 2) / ((x - 1)*(x - 2)*(x - 3)) | (3/2)/(x - 1) - 6/(x - 2) + (11/2)/(x - 3) |

Repeated Linear Factors: Parametric Families:

| expression | partial fraction expansion |
|---|---|
| **Single repeated pole with numerator** | |
| x / (x - a)**2 | 1/(x - a) + a/(x - a)**2 |
| x**2 / (x - a)**3 | 1/(x - a) + 2*a/(x - a)**2 + a**2/(x - a)**3 |
| x**3 / (x - a)**4 | 1/(x - a) + 3*a/(x - a)**2 + 3*a**2/(x - a)**3 + a**3/(x - a)**4 |
| (x + b) / (x - a)**2 | 1/(x - a) + (a + b)/(x - a)**2 |
| (x**2 + p*x + q) / (x - a)**3 | 1/(x - a) + (2*a + p)/(x - a)**2 + (a**2 + p*a + q)/(x - a)**3 |
| x**2 / (x + a)**3 | 1/(x + a) - 2*a/(x + a)**2 + a**2/(x + a)**3 |
| x / (x + a)**2 | 1/(x + a) - a/(x + a)**2 |
| (2*x + 3) / (x + 1)**2 | 2/(x + 1) + 1/(x + 1)**2 |
| (x + 1) / x**2 | 1/x + 1/x**2 |
| (x**2 + x + 1) / x**3 | 1/x + 1/x**2 + 1/x**3 |
| **Two poles, one repeated** | |
| 1 / (x*(x - a)**2) | 1/(a**2*x) - 1/(a**2*(x - a)) + 1/(a*(x - a)**2) |
| 1 / (x**2*(x - a)) | -1/(a**2*x) - 1/(a*x**2) + 1/(a**2*(x - a)) |
| 1 / ((x - a)**2*(x - b)) | 1/((a - b)*(x - a)**2) - 1/((a - b)**2*(x - a)) + 1/((a - b)**2*(x - b)) |
| 1 / ((x - a)*(x - b)**2) | 1/((b - a)*(x - b)**2) - 1/((a - b)**2*(x - b)) + 1/((a - b)**2*(x - a)) |
| (x + c) / ((x - a)*(x - b)**2) | (a + c)/((a - b)**2*(x - a)) - (a + c)/((a - b)**2*(x - b)) + (b + c)/((b - a)*(x - b)**2) |
| 1 / ((x - a)**3*(x - b)) | 1/((a - b)*(x - a)**3) - 1/((a - b)**2*(x - a)**2) + 1/((a - b)**3*(x - a)) - 1/((a - b)**3*(x - b)) |
| 1 / ((x - a)**4*(x - b)) | 1/((a - b)*(x - a)**4) - 1/((a - b)**2*(x - a)**3) + 1/((a - b)**3*(x - a)**2) - 1/((a - b)**4*(x - a)) + 1/((a - b)**4*(x - b)) |
| 1 / ((x - a)**2*(x - b)**2) | 1/((a - b)**2*(x - a)**2) + 1/((a - b)**2*(x - b)**2) - 2/((a - b)**3*(x - a)) + 2/((a - b)**3*(x - b)) |
| x / ((x - 1)**2*(x + 1)) | (1/4)/(x - 1) + (1/2)/(x - 1)**2 - (1/4)/(x + 1) |
| 1 / (x*(x + 1)**2) | 1/x - 1/(x + 1) - 1/(x + 1)**2 |
| 1 / (x**2*(x + 1)) | -1/x + 1/x**2 + 1/(x + 1) |
| 1 / (x**2*(x + 1)**2) | 1/x**2 + 1/(x + 1)**2 - 2/x + 2/(x + 1) |
| 1 / (x**3*(x + 1)) | 1/x**3 - 1/x**2 + 1/x - 1/(x + 1) |
| 1 / (x*(x - 1)**3) | -1/x + 1/(x - 1) - 1/(x - 1)**2 + 1/(x - 1)**3 |
| 1 / (x - 1)**2 / (x + 1)**2 | (1/4)/(x - 1)**2 + (1/4)/(x + 1)**2 - (1/4)/(x - 1) + (1/4)/(x + 1) |
| 1 / (x**2 - 1)**2 | (1/4)/(x - 1)**2 + (1/4)/(x + 1)**2 - (1/4)/(x - 1) + (1/4)/(x + 1) |
| x / (x**2 - 1)**2 | (1/4)/(x - 1)**2 - (1/4)/(x + 1)**2 |
| 1 / ((x - a)**2*(x - b)**3) | 1/((a - b)**3*(x - a)**2) - 3/((a - b)**4*(x - a)) + 1/((a - b)**2*(x - b)**3) + 2/((a - b)**3*(x - b)**2) + 3/((a - b)**4*(x - b)) |
| **General repeated-pole formulas** | |
| 1 / ((x - a)**m*(x - b)) (a != b, m >= 1) | sum_(k=1..m) (-1)**(m-k) / ((a - b)**(m-k+1) * (x - a)**k) + (-1)**m / ((a - b)**m * (x - b)) |
| 1 / (x**m*(x - a)) (a != 0) | -sum_(k=1..m) 1/(a**(m-k+1)*x**k) + 1/(a**m*(x - a)) |
| 1 / (x*(x - a)**m) (a != 0) | (-1)**m/(a**m*x) + sum_(k=1..m) (-1)**(m-k)/(a**(m-k+1)*(x - a)**k) |
| x**n / (x - a)**m (0 <= n < m) | sum_(k=0..n) C(n, k)*a**(n-k) / (x - a)**(m-k) |
| x**n / (x - a)**m (n >= m, improper) | sum_(k=m..n) C(n, k)*a**(n-k)*(x - a)**(k-m) + sum_(k=0..m-1) C(n, k)*a**(n-k)/(x - a)**(m-k) |
| P(x) / (x - r)**m (P polynomial) | sum_(k=0..deg P) (P^(k)(r)/k!) * (x - r)**(k-m) (terms with k >= m form the polynomial part) |
| 1 / (x - a)**m | already a single partial fraction term (m >= 1) |

Irreducible Quadratics over R and Complex Factors:

| expression | partial fraction expansion |
|---|---|
| **Simple quadratic denominators** | |
| 1 / (x**2 + a**2) | (1/(2*i*a))*(1/(x - i*a) - 1/(x + i*a)) |
| x / (x**2 + a**2) | (1/2)*(1/(x - i*a) + 1/(x + i*a)) |
| 1 / (x * (x**2 + a**2)) | 1/(a**2*x) - x/(a**2*(x**2 + a**2)) |
| 1 / ((x - r)*(x**2 + a**2)) | 1/((r**2 + a**2)*(x - r)) - (x + r)/((r**2 + a**2)*(x**2 + a**2)) |
| x / ((x - r)*(x**2 + a**2)) | r/((r**2 + a**2)*(x - r)) + (a**2 - r*x)/((r**2 + a**2)*(x**2 + a**2)) |
| 1 / ((x**2 + a**2)*(x**2 + b**2)) | (1/(b**2 - a**2))*(1/(x**2 + a**2) - 1/(x**2 + b**2)) |
| x**2 / ((x**2 + a**2)*(x**2 + b**2)) | (1/(a**2 - b**2))*(a**2/(x**2 + a**2) - b**2/(x**2 + b**2)) |
| 1 / ((x**2 + a**2)*(x**2 - b**2)) | (1/(a**2 + b**2))*(1/(x**2 - b**2) - 1/(x**2 + a**2)) |
| 1 / (x**2 * (x**2 + a**2)) | 1/(a**2*x**2) - 1/(a**2*(x**2 + a**2)) |
| 1 / (x**2 * (x**2 - a**2)) | -1/(a**2*x**2) + 1/(a**2*(x**2 - a**2)) |
| 1 / (x**4 + x**2) | 1/x**2 - 1/(x**2 + 1) |
| 1 / (x**4 - x**2) | 1/(x**2 - 1) - 1/x**2 |
| 1 / (x**4 + 3*x**2 + 2) | 1/(x**2 + 1) - 1/(x**2 + 2) |
| 1 / (x**4 + 5*x**2 + 4) | (1/3)*(1/(x**2 + 1) - 1/(x**2 + 4)) |
| 1 / (x**4 - 1) | (1/4)/(x - 1) - (1/4)/(x + 1) - (1/2)/(x**2 + 1) |
| 1 / (x**4 - a**4) | (1/(4*a**3))*(1/(x - a) - 1/(x + a)) - 1/(2*a**2*(x**2 + a**2)) |
| x / (x**4 - a**4) | (1/(4*a**2))*(1/(x - a) + 1/(x + a)) - x/(2*a**2*(x**2 + a**2)) |
| x**2 / (x**4 - a**4) | (1/(4*a))*(1/(x - a) - 1/(x + a)) + 1/(2*(x**2 + a**2)) |
| x**3 / (x**4 - a**4) | (1/4)*(1/(x - a) + 1/(x + a)) + x/(2*(x**2 + a**2)) |

Worked Decompositions with Integer Data:

| expression | partial fraction expansion |
|---|---|
| **Distinct linear factors (numeric)** | |
| 1 / (x*(x - 1)*(x - 2)) | (1/2)/x - 1/(x - 1) + (1/2)/(x - 2) |
| 1 / ((x - 1)*(x - 2)*(x - 3)) | (1/2)/(x - 1) - 1/(x - 2) + (1/2)/(x - 3) |
| (x + 1) / (x*(x - 2)*(x + 1)) | -(1/2)/x + (1/2)/(x - 2) |
| 5 / ((x + 1)*(x - 4)) | -1/(x + 1) + 1/(x - 4) |
| (3*x + 2) / ((x - 1)*(x + 2)) | (5/3)/(x - 1) + (4/3)/(x + 2) |
| x**2 / ((x - 1)*(x - 2)*(x - 3)) | (1/2)/(x - 1) - 4/(x - 2) + (9/2)/(x - 3) |
| (x**2 + 1) / (x*(x - 1)*(x + 1)) | -1/x + 1/(x - 1) + 1/(x + 1) |
| (-2*x + 7) / ((x - 2)*(x - 3)) | -3/(x - 2) + 1/(x - 3) |
| (x + 1) / ((x - 1)*(x + 1)) | 1/(x - 1) |
| x / ((x - 2)*(x - 3)) | -2/(x - 2) + 3/(x - 3) |
| (3*x**2 + x + 2) / ((x - 1)*(x - 2)*(x - 3)) | 3/(x - 1) - 16/(x - 2) + 16/(x - 3) |
| 1 / ((x + 2)*(x + 1)*x*(x - 1)*(x - 2)) | (1/24)/(x + 2) - (1/6)/(x + 1) + (1/4)/x - (1/6)/(x - 1) + (1/24)/(x - 2) |
| (4*x**3 + 3*x**2 + 2*x + 1) / (x*(x - 1)*(x + 1)*(x - 2)) | (1/2)/x - 5/(x - 1) + (1/3)/(x + 1) + (49/6)/(x - 2) |
| (x + 4) / ((x + 2)*(x - 2)*(x - 1)) | (1/6)/(x + 2) + (3/2)/(x - 2) - (5/3)/(x - 1) |
| 1 / ((x - 1)*(x - 2)*(x - 3)*(x - 4)) | -(1/6)/(x - 1) + (1/2)/(x - 2) - (1/2)/(x - 3) + (1/6)/(x - 4) |
| (-x + 6) / ((x - 1)*(x + 1)*(x - 3)) | -(5/4)/(x - 1) + (7/8)/(x + 1) + (3/8)/(x - 3) |
| (x + 1) / (x*(x - 1)*(x - 2)*(x - 3)) | -(1/6)/x + 1/(x - 1) - (3/2)/(x - 2) + (2/3)/(x - 3) |
| **Repeated linear factors (numeric)** | |
| 1 / (x*(x - 1)**2) | 1/x - 1/(x - 1) + 1/(x - 1)**2 |
| 1 / (x**2*(x - 1)) | -1/x - 1/x**2 + 1/(x - 1) |
| (x + 1) / ((x - 1)**2*(x - 2)) | -3/(x - 1) - 2/(x - 1)**2 + 3/(x - 2) |
| x / ((x - 1)**3) | 1/(x - 1)**2 + 1/(x - 1)**3 |
| 1 / (x**2*(x - 1)**2) | 2/x + 1/x**2 - 2/(x - 1) + 1/(x - 1)**2 |
| (2*x + 3) / ((x - 1)**2*(x + 1)) | -(1/4)/(x - 1) + (5/2)/(x - 1)**2 + (1/4)/(x + 1) |
| 1 / (x**3*(x - 1)) | -1/x - 1/x**2 - 1/x**3 + 1/(x - 1) |
| (x**2 + x + 1) / (x*(x - 1)**3) | -1/x + 1/(x - 1) + 3/(x - 1)**3 |
| (-x + 2) / ((x - 2)**2*(x + 1)**2) | -(1/9)/(x - 2) + (1/9)/(x + 1) + (1/3)/(x + 1)**2 |
| 1 / ((x - 1)**2*(x + 1)**2) | -(1/4)/(x - 1) + (1/4)/(x - 1)**2 + (1/4)/(x + 1) + (1/4)/(x + 1)**2 |
| x**2 / ((x - 1)**2*(x - 2)**2) | 4/(x - 1) + 1/(x - 1)**2 - 4/(x - 2) + 4/(x - 2)**2 |
| (x + 5) / (x**2*(x - 3)) | -(8/9)/x - (5/3)/x**2 + (8/9)/(x - 3) |
| (x**2 + 1) / ((x - 1)*(x + 1)**2) | (1/2)/(x - 1) + (1/2)/(x + 1) - 1/(x + 1)**2 |
| 1 / (x*(x - 1)*(x - 2)**2) | -(1/4)/x + 1/(x - 1) - (3/4)/(x - 2) + (1/2)/(x - 2)**2 |
| (x + 1) / ((x + 1)**2*(x - 1)**2) | (1/4)/(x + 1) - (1/4)/(x - 1) + (1/2)/(x - 1)**2 |
| 1 / ((x - 2)**3*(x - 3)) | -1/(x - 2) - 1/(x - 2)**2 - 1/(x - 2)**3 + 1/(x - 3) |
| (2*x + 1) / (x*(x + 2)**2*(x - 2)) | -(1/8)/x - (1/32)/(x + 2) - (3/8)/(x + 2)**2 + (5/32)/(x - 2) |
| 1 / (x**4*(x - 1)) | -1/x - 1/x**2 - 1/x**3 - 1/x**4 + 1/(x - 1) |
| (x + 1) / ((x - 1)**4) | 1/(x - 1)**3 + 2/(x - 1)**4 |
| 1 / (x**2*(x - 1)*(x + 1)) | -1/x**2 + (1/2)/(x - 1) - (1/2)/(x + 1) |
| **Irreducible quadratic factors (numeric)** | |
| 1 / ((x - 1)*(x**2 + 1)) | (1/2)/(x - 1) - (x + 1)/(2*(x**2 + 1)) |
| 1 / (x*(x**2 + 4)) | (1/4)/x - x/(4*(x**2 + 4)) |
| (x + 1) / ((x - 1)*(x**2 + 1)) | 1/(x - 1) - x/(x**2 + 1) |
| x**2 / ((x - 1)*(x**2 + 1)) | (1/2)/(x - 1) + (x + 1)/(2*(x**2 + 1)) |
| 1 / ((x + 1)*(x**2 + x + 1)) | 1/(x + 1) - x/(x**2 + x + 1) |
| 1 / ((x - 2)*(x**2 + 2*x + 2)) | (1/10)/(x - 2) - (x + 4)/(10*(x**2 + 2*x + 2)) |
| (3*x**2 + 2*x + 1) / (x*(x**2 + 1)) | 1/x + (2*x + 2)/(x**2 + 1) |
| 1 / ((x**2 + 1)*(x**2 + 4)) | (1/3)/(x**2 + 1) - (1/3)/(x**2 + 4) |
| 1 / ((x**2 + x + 1)*(x**2 - x + 1)) | (x + 1)/(2*(x**2 + x + 1)) - (x - 1)/(2*(x**2 - x + 1)) |
| 1 / ((x**2 + 1)*(x**2 + 2)) | 1/(x**2 + 1) - 1/(x**2 + 2) |
| x / ((x**2 + x + 1)*(x**2 - x + 1)) | -(1/2)/(x**2 + x + 1) + (1/2)/(x**2 - x + 1) |
| (x**2 + 1) / ((x**2 + x + 1)*(x**2 - x + 1)) | (1/2)/(x**2 + x + 1) + (1/2)/(x**2 - x + 1) |
| (x + 2) / ((x - 1)*(x - 2)*(x**2 + 1)) | -(3/2)/(x - 1) + (4/5)/(x - 2) + (7*x - 1)/(10*(x**2 + 1)) |
| 1 / (x*(x - 1)*(x**2 + 1)) | -1/x + (1/2)/(x - 1) + (x - 1)/(2*(x**2 + 1)) |
| 1 / ((x - 1)*(x**2 + x + 1)) | (1/3)/(x - 1) - (x + 2)/(3*(x**2 + x + 1)) |
| (x + 3) / ((x + 2)*(x**2 + 9)) | (1/13)/(x + 2) - (x - 15)/(13*(x**2 + 9)) |
| 1 / ((x**2 + 2*x + 5)*x) | -(x + 2)/(5*(x**2 + 2*x + 5)) + (1/5)/x |
| 4 / ((x - 1)*(x + 1)*(x**2 + 1)) | 1/(x - 1) - 1/(x + 1) - 2/(x**2 + 1) |
| 1 / ((x**2 + 1)*(x**2 + 9)) | (1/8)/(x**2 + 1) - (1/8)/(x**2 + 9) |
| (x**2 + x + 1) / ((x - 1)*(x**2 + 4)) | (3/5)/(x - 1) + (2*x + 7)/(5*(x**2 + 4)) |
| 1 / ((x**2 + 1)*(x - 1)*(x + 1)) | -(1/2)/(x**2 + 1) + (1/4)/(x - 1) - (1/4)/(x + 1) |
| (x**3 + 1) / ((x**2 + 1)*(x**2 + 4)) | -(x - 1)/(3*(x**2 + 1)) + (4*x - 1)/(3*(x**2 + 4)) |
| **Repeated irreducible quadratic factors (numeric)** | |
| 1 / ((x**2 + 1)**2) | 1/(x**2 + 1)**2 |
| 1 / (x*(x**2 + 1)**2) | 1/x - x/(x**2 + 1) - x/(x**2 + 1)**2 |
| (x + 1) / ((x**2 + 1)**2) | (x + 1)/(x**2 + 1)**2 |
| x**2 / ((x**2 + 1)**2) | 1/(x**2 + 1) - 1/(x**2 + 1)**2 |
| 1 / ((x - 1)*(x**2 + 1)**2) | (1/4)/(x - 1) - (x + 1)/(4*(x**2 + 1)) - (x + 1)/(2*(x**2 + 1)**2) |
| 1 / ((x**2 + 1)**3) | 1/(x**2 + 1)**3 |
| (4*x**3 + 3*x**2 + 2*x + 1) / ((x**2 + 1)**2) | (4*x + 3)/(x**2 + 1) - (2*x + 2)/(x**2 + 1)**2 |
| x / ((x**2 + 1)**3) | x/(x**2 + 1)**3 |
| 1 / ((x**2 + x + 1)**2) | 1/(x**2 + x + 1)**2 |
| 1 / (x*(x**2 + x + 1)**2) | 1/x - (x + 1)/(x**2 + x + 1) - (x + 1)/(x**2 + x + 1)**2 |
| (x**2 + x + 1) / ((x**2 + x + 1)**2) | 1/(x**2 + x + 1) |
| 1 / ((x**2 + 1)**2*(x**2 + 4)) | -(1/9)/(x**2 + 1) + (1/3)/(x**2 + 1)**2 + (1/9)/(x**2 + 4) |
| 1 / ((x**2 + 1)**2*(x - 2)) | -(x + 2)/(25*(x**2 + 1)) - (x + 2)/(5*(x**2 + 1)**2) + (1/25)/(x - 2) |
| 1 / ((x**2 + 1)**2*(x**2 + 2)**2) | -2/(x**2 + 1) + 1/(x**2 + 1)**2 + 2/(x**2 + 2) + 1/(x**2 + 2)**2 |
| (x**4 + 3*x**3 + x**2 + 2) / ((x**2 + x + 2)**2) | 1 + (x - 5)/(x**2 + x + 2) - (x - 8)/(x**2 + x + 2)**2 |
| 1 / (x**2*(x**2 + 1)**2) | 1/x**2 - 1/(x**2 + 1) - 1/(x**2 + 1)**2 |
| (x**4 + 1) / ((x**2 + 1)**3) | 1/(x**2 + 1) - 2/(x**2 + 1)**2 + 2/(x**2 + 1)**3 |
| 1 / ((x**2 + 2)**2) | 1/(x**2 + 2)**2 |
| **Improper fractions (division first)** | |
| (x**2 + 1) / (x - 1) | x + 1 + 2/(x - 1) |
| x**3 / ((x**2 + 1)) | x - x/(x**2 + 1) |
| (x**3 + x**2 + x + 1) / ((x - 1)*(x - 2)) | x + 4 - 4/(x - 1) + 15/(x - 2) |
| x**4 / ((x - 1)*(x + 1)) | x**2 + 1 + (1/2)/(x - 1) - (1/2)/(x + 1) |
| (x**3 + x**2 + 3*x + 2) / (x*(x - 1)) | x + 2 - 2/x + 7/(x - 1) |
| (x**4 + 1) / (x - 2) | x**3 + 2*x**2 + 4*x + 8 + 17/(x - 2) |
| x**3 / ((x - 1)**2) | x + 2 + 3/(x - 1) + 1/(x - 1)**2 |
| x**5 / ((x - 1)*(x + 1)) | x**3 + x + (1/2)/(x - 1) + (1/2)/(x + 1) |
| (5*x**4 + 4*x**3 + 3*x**2 + 2*x + 1) / (x*(x**2 + 1)) | 5*x + 4 + 1/x - (3*x + 2)/(x**2 + 1) |
| x**2 / (x - 1) | x + 1 + 1/(x - 1) |
| x**3 / ((x - 1)*(x - 2)) | x + 3 - 1/(x - 1) + 8/(x - 2) |
| (x**2 + x + 1) / (x*(x - 1)) | 1 - 1/x + 3/(x - 1) |
| x**4 / ((x**2 + 1)**2) | 1 - 2/(x**2 + 1) + 1/(x**2 + 1)**2 |
| (x**3 + 1) / ((x - 1)*(x + 1)) | x + 1/(x - 1) |
| x**2 / (x**2) | 1 |
| (x**4 + 2*x**3 + 3*x**2 + 4*x + 5) / ((x - 1)*(x**2 + 1)) | x + 3 + (15/2)/(x - 1) - (5*x + 1)/(2*(x**2 + 1)) |
| x**6 / ((x - 1)*(x - 2)*(x - 3)) | x**3 + 6*x**2 + 25*x + 90 + (1/2)/(x - 1) - 64/(x - 2) + (729/2)/(x - 3) |

Roots of Unity, Cyclotomic and Binomial Denominators:

| expression | partial fraction expansion |
|---|---|
| **Low-degree binomials (real form)** | |
| 1 / (x**3 - 1) | (1/3)/(x - 1) - (x + 2)/(3*(x**2 + x + 1)) |
| 1 / (x**3 + 1) | (1/3)/(x + 1) - (x - 2)/(3*(x**2 - x + 1)) |
| 1 / (x**3 - a**3) | 1/(3*a**2*(x - a)) - (x + 2*a)/(3*a**2*(x**2 + a*x + a**2)) |
| 1 / (x**3 + a**3) | 1/(3*a**2*(x + a)) - (x - 2*a)/(3*a**2*(x**2 - a*x + a**2)) |
| x / (x**3 - 1) | (1/3)/(x - 1) - (x - 1)/(3*(x**2 + x + 1)) |
| x**2 / (x**3 - 1) | (1/3)*(1/(x - 1) + (2*x + 1)/(x**2 + x + 1)) |
| x**2 / (x**3 + 1) | (1/3)*(1/(x + 1) + (2*x - 1)/(x**2 - x + 1)) |
| x / (x**3 + 1) | -(1/3)/(x + 1) + (x + 1)/(3*(x**2 - x + 1)) |
| 1 / (x**4 + 1) | (x + sqrt(2))/(2*sqrt(2)*(x**2 + sqrt(2)*x + 1)) - (x - sqrt(2))/(2*sqrt(2)*(x**2 - sqrt(2)*x + 1)) |
| x / (x**4 + 1) | (1/(2*sqrt(2)))*(1/(x**2 - sqrt(2)*x + 1) - 1/(x**2 + sqrt(2)*x + 1)) |
| x**2 / (x**4 + 1) | (1/(2*sqrt(2)))*(x/(x**2 - sqrt(2)*x + 1) - x/(x**2 + sqrt(2)*x + 1)) |
| x**3 / (x**4 + 1) | (1/4)*((2*x - sqrt(2))/(x**2 - sqrt(2)*x + 1) + (2*x + sqrt(2))/(x**2 + sqrt(2)*x + 1)) |
| 1 / (x**4 + a**4) | (1/(2*sqrt(2)*a**3))*((x + sqrt(2)*a)/(x**2 + sqrt(2)*a*x + a**2) - (x - sqrt(2)*a)/(x**2 - sqrt(2)*a*x + a**2)) |
| 1 / (x**4 + x**2 + 1) | (1/2)*((x + 1)/(x**2 + x + 1) - (x - 1)/(x**2 - x + 1)) |
| 1 / (x**4 + 4) | (x + 2)/(8*(x**2 + 2*x + 2)) - (x - 2)/(8*(x**2 - 2*x + 2)) |
| 1 / (x**4 + 4*a**4) | (x + 2*a)/(8*a**3*(x**2 + 2*a*x + 2*a**2)) - (x - 2*a)/(8*a**3*(x**2 - 2*a*x + 2*a**2)) |
| 1 / (x**6 - 1) | (1/6)*(1/(x - 1) - 1/(x + 1)) - (x + 2)/(6*(x**2 + x + 1)) + (x - 2)/(6*(x**2 - x + 1)) |
| 1 / (x**6 + 1) | 1/(3*(x**2 + 1)) + (2 - sqrt(3)*x)/(6*(x**2 - sqrt(3)*x + 1)) + (2 + sqrt(3)*x)/(6*(x**2 + sqrt(3)*x + 1)) |
| 1 / (x**8 - 1) | 1/(8*(x - 1)) - 1/(8*(x + 1)) - 1/(4*(x**2 + 1)) + (x - sqrt(2))/(4*sqrt(2)*(x**2 - sqrt(2)*x + 1)) - (x + sqrt(2))/(4*sqrt(2)*(x**2 + sqrt(2)*x + 1)) |
| **General n over C and real form** | |
| 1 / (x**n - 1) (over C, omega = e**(2*pi*i/n)) | (1/n)*sum_(k=0..n-1) omega**k/(x - omega**k) |
| x**m / (x**n - 1) (0 <= m < n, over C) | (1/n)*sum_(k=0..n-1) omega**(k*(m+1))/(x - omega**k) |
| 1 / (x**n + 1) (over C, zeta_k = e**(i*pi*(2k+1)/n)) | -(1/n)*sum_(k=0..n-1) zeta_k/(x - zeta_k) |
| x**m / (x**n + 1) (0 <= m < n, over C) | -(1/n)*sum_(k=0..n-1) zeta_k**(m+1)/(x - zeta_k) |
| 1 / (x**n - a**n) (over C, a != 0) | (1/(n*a**(n-1)))*sum_(k=0..n-1) omega**k/(x - a*omega**k) |
| 1 / (x**n - 1) (n odd, real form) | (1/n)/(x - 1) + (2/n)*sum_(k=1..(n-1)/2) (cos(2*pi*k/n)*x - 1)/(x**2 - 2*cos(2*pi*k/n)*x + 1) |
| 1 / (x**n - 1) (n even, real form) | (1/n)/(x - 1) - (1/n)/(x + 1) + (2/n)*sum_(k=1..n/2-1) (cos(2*pi*k/n)*x - 1)/(x**2 - 2*cos(2*pi*k/n)*x + 1) |
| 1 / (x**n + 1) (n odd, real form) | (1/n)/(x + 1) - (2/n)*sum_(k=0..(n-3)/2) (cos(pi*(2k+1)/n)*x - 1)/(x**2 - 2*cos(pi*(2k+1)/n)*x + 1) |
| 1 / (x**n + 1) (n even, real form) | -(2/n)*sum_(k=0..n/2-1) (cos(pi*(2k+1)/n)*x - 1)/(x**2 - 2*cos(pi*(2k+1)/n)*x + 1) |
| x**n - 1 (factorization) | prod_(d\|n) Phi_d(x) (cyclotomic polynomials, irreducible over Q); 1/(x**n - 1) over Q has one term per divisor d of n with denominator Phi_d |
| n*x**(n-1) / (x**n - 1) | sum_(k=0..n-1) 1/(x - omega**k) |
| 1 / (x**n - 1) (coefficient at x = 1) | residue 1/n at x = 1 (Q'(1) = n); residue at omega**k is omega**k/n |

Mittag-Leffler Expansions of Meromorphic Functions:

| expression | pole (partial fraction) expansion |
|---|---|
| **Circular functions (pi z form)** | |
| pi*cot(pi*z) | 1/z + sum_(n=1..inf) 2*z/(z**2 - n**2) = lim_(N->inf) sum_(n=-N..N) 1/(z - n), z not in Z |
| pi*csc(pi*z) | 1/z + sum_(n=1..inf) (-1)**n * 2*z/(z**2 - n**2) = sum_(n=-inf..inf) (-1)**n/(z - n), z not in Z |
| pi*tan(pi*z) | sum_(n=1..inf) 2*z/((n - 1/2)**2 - z**2), z not in Z + 1/2 |
| pi*sec(pi*z) | sum_(n=1..inf) (-1)**(n-1)*(2*n - 1)/((n - 1/2)**2 - z**2), z not in Z + 1/2 |
| pi**2/sin(pi*z)**2 | sum_(n=-inf..inf) 1/(z - n)**2 (absolutely convergent), z not in Z |
| pi**2/cos(pi*z)**2 | sum_(n=-inf..inf) 1/(z - n - 1/2)**2, z not in Z + 1/2 |
| pi*cot(pi*z) (Taylor form) | 1/z - 2*sum_(k=1..inf) zeta(2k)*z**(2k-1), 0 < \|z\| < 1 |
| pi*csc(pi*z) (Taylor form) | 1/z + 2*sum_(k=1..inf) (1 - 2**(1-2k))*zeta(2k)*z**(2k-1), 0 < \|z\| < 1 |
| pi*tan(pi*z) (Taylor form) | 2*sum_(k=1..inf) (2**(2k) - 1)*zeta(2k)*z**(2k-1), \|z\| < 1/2 |
| 1/(sin(z)*cos(z)) | tan(z) + cot(z) = 2/sin(2*z) |
| 1/sin(z)**2 + 1/cos(z)**2 | 1/(sin(z)**2*cos(z)**2) (sec**2 + csc**2 identity) |
| **Hyperbolic and exponential functions** | |
| coth(z) | 1/z + sum_(n=1..inf) 2*z/(z**2 + n**2*pi**2), z not in i*pi*Z |
| csch(z) | 1/z + sum_(n=1..inf) (-1)**n * 2*z/(z**2 + n**2*pi**2), z not in i*pi*Z |
| tanh(z) | sum_(n=1..inf) 2*z/(z**2 + (n - 1/2)**2*pi**2), z not in i*pi*(Z + 1/2) |
| sech(z) | pi*sum_(n=1..inf) (-1)**(n-1)*(2*n - 1)/(z**2 + (n - 1/2)**2*pi**2), z not in i*pi*(Z + 1/2) |
| 1/sinh(z)**2 | sum_(n=-inf..inf) 1/(z + i*n*pi)**2 |
| 1/(e**z - 1) | 1/z - 1/2 + sum_(n=1..inf) 2*z/(z**2 + 4*n**2*pi**2), z not in 2*pi*i*Z |
| 1/(e**z + 1) | 1/2 - sum_(n=1..inf) 2*z/(z**2 + (2*n - 1)**2*pi**2), z not in i*pi*(2Z + 1) |
| z/(e**z - 1) (Bernoulli generating function) | 1 - z/2 + sum_(n=1..inf) 2*z**2/(z**2 + 4*n**2*pi**2), \|z\| < 2*pi |
| **Gamma, digamma and Beta** | |
| Gamma(z) | sum_(n=0..inf) (-1)**n/(n!*(z + n)) + integral(1..inf) t**(z-1)*e**(-t) dt (entire part), poles at z = -n with residue (-1)**n/n! |
| psi(z) (digamma) | -gamma_E + sum_(n=0..inf) (1/(n + 1) - 1/(z + n)), z not in {0, -1, -2, ...} |
| psi'(z) (trigamma) | sum_(n=0..inf) 1/(z + n)**2, z not in {0, -1, -2, ...} |
| psi**(m)(z) (polygamma) | (-1)**(m+1)*m!*sum_(n=0..inf) 1/(z + n)**(m+1), m >= 1 |
| psi(1 - z) - psi(z) | pi*cot(pi*z) (reflection, z not in Z) |
| Beta(x, y) (poles in x) | sum_(n=0..inf) (-1)**n*C(y - 1, n)/(x + n), x not in {0, -1, ...}, residue at x = -n is (-1)**n*C(y-1, n) |
| x*(x + 1)*...*(x + n) reciprocal | n!/(x*(x + 1)*...*(x + n)) = sum_(k=0..n) (-1)**k*C(n, k)/(x + k) |
| 1/Gamma(z) | entire; no poles; Weierstrass product z*e**(gamma_E*z)*prod_(n>=1) (1 + z/n)*e**(-z/n) |
| Gamma(z)*Gamma(1 - z) | pi/sin(pi*z) = sum_(n=-inf..inf) (-1)**n/(z - n) |
| sum_(n=0..inf) 1/((n + a)*(n + b)) (a != b) | (psi(b) - psi(a))/(b - a) (a, b not in {0, -1, ...}) |
| sum_(n=0..inf) 1/(n + a)**2 | psi'(a) (a > 0) |

==================== INTEGRATION OF RATIONAL FUNCTIONS ====================


Integration Algorithms and Rules:

Rational Integration Theorem (Liouville form): integral P/Q dx = (rational function) + sum_i c_i*ln(v_i(x)) with v_i polynomials, c_i constants (algebraic over the coefficient field): the log part comes from simple residues, the rational part from higher-order poles
Step 1 (polynomial part): P/Q = S + R/Q by Euclidean division; integral S dx termwise: integral x**k dx = x**(k+1)/(k+1)
Step 2 (factor and decompose): partial fractions over R: A/(x - r)**j and (B*x + C)/(x**2 + p*x + q)**j
Linear Pole Integrals: integral A/(x - r) dx = A*ln(\|x - r\|); integral A/(x - r)**j dx = -A/((j - 1)*(x - r)**(j-1)) for j >= 2
Quadratic Term Split: (B*x + C)/(x**2 + p*x + q) = (B/2)*(2*x + p)/(x**2 + p*x + q) + (C - B*p/2)/(x**2 + p*x + q): log term plus arctan term
Completed Square: x**2 + p*x + q = (x + p/2)**2 + D**2 with D**2 = q - p**2/4 > 0; integral dx/((x + p/2)**2 + D**2) = (1/D)*atan((x + p/2)/D)
Quadratic Reduction Formula: I_n = integral dx/(x**2 + a**2)**n -> I_n = x/(2*a**2*(n-1)*(x**2 + a**2)**(n-1)) + (2*n - 3)/(2*a**2*(n-1)) * I_(n-1), I_1 = (1/a)*atan(x/a)
Odd Quadratic Power Integral: integral x dx/(x**2 + a**2)**n = -1/(2*(n-1)*(x**2 + a**2)**(n-1)) for n >= 2; = (1/2)*ln(x**2 + a**2) for n = 1
General Quadratic Reduction: J_n = integral dx/(a*x**2 + b*x + c)**n, D = 4*a*c - b**2: J_n = (2*a*x + b)/((n-1)*D*(a*x**2 + b*x + c)**(n-1)) + (2*(2*n - 3)*a)/((n-1)*D) * J_(n-1)
Hermite Reduction: with Q = Q_1*Q_2**... (squarefree factorization Q = prod_k q_k**k): integral P/Q dx = A/B + integral C/D dx with B = gcd(Q, Q'), D = Q/B squarefree, deg A < deg B, deg C < deg D; the rational part A/B is computed by linear algebra or by Hermite's iterative reduction without factoring Q
Horowitz-Ostrogradsky Formula: integral P/Q dx = A/B + integral C/D dx with B = gcd(Q, Q'), D = Q/B, deg A < deg B, deg C < deg D; differentiating gives the polynomial identity P = A'*D - A*(B'*D/B) + C*B (B'*D/B is a polynomial), a linear system for the coefficients of A and C
Rothstein-Trager Theorem: for squarefree D (monic), deg C < deg D: integral C/D dx = sum_(alpha) alpha*ln(v_alpha(x)) summed over distinct roots alpha of R(z) = Res_x(D(x), C(x) - z*D'(x)), v_alpha = gcd(D(x), C(x) - alpha*D'(x)); log part is elementary with algebraic coefficients
Rothstein-Trager Resultant Condition: the integral lies in K(x) + sum c_i ln v_i with all c_i in K iff all roots of the Rothstein-Trager resultant R(z) are in K; the minimal field extension needed is the splitting field of R
Lazard-Rioboo-Trager Algorithm: log part without algebraic extension arithmetic: write the Rothstein-Trager resultant R(z) = prod_i R_i(z)**i (squarefree factorization) and let S_i(z, x) be the subresultant of D and C - z*D' of degree i in x; then integral C/D dx = sum_i sum_(R_i(alpha)=0) alpha*ln(S_i(alpha, x)) + (rational part is zero for squarefree D)
Bronstein Algorithm (rational part, Hermite): Bronstein's treatment of Hermite reduction with Mack's linear version: reduce poles of order > 1 using Bezout relations s*D + t*D' = 1 to lower order, repeating until Q squarefree
Trager Log Part via Residues: log coefficients are the residues of C/D at its simple poles: C(r)/D'(r) for each root r of D; integral C/D = sum_r (C(r)/D'(r))*ln(x - r)
Real Form of Complex Logs: for a conjugate pair of simple poles r = a + i*b (b > 0) with residue c = u + i*v: c*ln(x - r) + conj(c)*ln(x - conj(r)) = u*ln((x - a)**2 + b**2) - 2*v*atan((x - a)/b) + const
Definite Integral via Residues: integral(-inf..inf) P/Q dx = 2*pi*i*sum_(Im r > 0) Res(P/Q, r) when deg Q >= deg P + 2 and Q has no real zeros
Principal Value with Real Poles: PV integral(-inf..inf) P/Q dx = 2*pi*i*sum_(Im r > 0) Res + pi*i*sum_(r real) Res(P/Q, r) for simple real poles, deg Q >= deg P + 2
Fourier Type Integral of Rational: integral(-inf..inf) P/Q * e**(i*k*x) dx = 2*pi*i*sum_(Im r > 0) Res(P/Q * e**(i*k*x), r) for k > 0 and deg Q >= deg P + 1 (Jordan's lemma)
Rational Function of e**x or t = tan(x/2): integral R(sin x, cos x) dx with t = tan(x/2): sin x = 2t/(1 + t**2), cos x = (1 - t**2)/(1 + t**2), dx = 2 dt/(1 + t**2) -> rational integral in t
Substitution u = e**x: integral R(e**x) dx = integral R(u)/u du -> rational integral
Euler Substitution and Rational Parametrization: integral R(x, sqrt(a*x**2 + b*x + c)) dx reduces to a rational integral by Euler substitutions sqrt(a*x**2 + b*x + c) = t - sqrt(a)*x (a > 0), = x*t + sqrt(c) (c > 0), = t*(x - x_0) (real roots)

Antiderivatives of Elementary Rational Functions:

| integrand | antiderivative |
|---|---|
| **Simple poles and linear denominators** | |
| integral 1 / (x - a) dx | ln(\|x - a\|) + C |
| integral 1 / (a - x) dx | -ln(\|a - x\|) + C |
| integral 1 / (p*x + q) dx | (1/p)*ln(\|p*x + q\|) + C |
| integral 1 / (x - a)**2 dx | -1/(x - a) + C |
| integral 1 / (x - a)**3 dx | -1/(2*(x - a)**2) + C |
| integral (p*x + q) / (x - a) dx | p*x + (p*a + q)*ln(\|x - a\|) + C |
| integral x / (x - a)**2 dx | ln(\|x - a\|) - a/(x - a) + C |
| integral x**2 / (x - a) dx | x**2/2 + a*x + a**2*ln(\|x - a\|) + C |
| integral 1 / (x*(x + a)) dx | (1/a)*ln(\|x/(x + a)\|) + C |
| integral 1 / ((x - a)*(x - b)) dx | (1/(a - b))*ln(\|(x - a)/(x - b)\|) + C |
| integral x / ((x - a)*(x - b)) dx | (a*ln(\|x - a\|) - b*ln(\|x - b\|))/(a - b) + C |
| integral 1 / (x**2 - a**2) dx | (1/(2*a))*ln(\|(x - a)/(x + a)\|) + C |
| integral 1 / (a**2 - x**2) dx | (1/(2*a))*ln(\|(a + x)/(a - x)\|) + C |
| integral x / (x**2 - a**2) dx | (1/2)*ln(\|x**2 - a**2\|) + C |
| integral 1 / (x*(x - a)**2) dx | (1/a**2)*ln(\|x/(x - a)\|) - 1/(a*(x - a)) + C |
| integral 1 / (x**2*(x - a)) dx | (1/a**2)*ln(\|(x - a)/x\|) + 1/(a*x) + C |
| integral 1 / (x*(x - a)*(x - b)) dx | ln(\|x\|)/(a*b) + ln(\|x - a\|)/(a*(a - b)) + ln(\|x - b\|)/(b*(b - a)) + C |
| integral 1 / (x**3 - x) dx | (1/2)*ln(\|(x**2 - 1)/x**2\|) + C |
| integral 1 / (x*(x**2 - a**2)) dx | (1/(2*a**2))*ln(\|(x**2 - a**2)/x**2\|) + C |
| integral 1 / ((x - a)**2*(x - b)**2) dx | -(1/(a - b)**2)*(1/(x - a) + 1/(x - b)) - (2/(a - b)**3)*ln(\|(x - a)/(x - b)\|) + C |
| **Quadratic denominators with no real roots** | |
| integral 1 / (x**2 + a**2) dx | (1/a)*atan(x/a) + C |
| integral x / (x**2 + a**2) dx | (1/2)*ln(x**2 + a**2) + C |
| integral 1 / (x**2 + b*x + c) dx (b**2 < 4*c) | (2/sqrt(4*c - b**2))*atan((2*x + b)/sqrt(4*c - b**2)) + C |
| integral (p*x + q) / (x**2 + b*x + c) dx (b**2 < 4*c) | (p/2)*ln(x**2 + b*x + c) + ((2*q - p*b)/sqrt(4*c - b**2))*atan((2*x + b)/sqrt(4*c - b**2)) + C |
| integral 1 / (x**2 + 1) dx | atan(x) + C |
| integral 1 / (x**2 + 2*x + 2) dx | atan(x + 1) + C |
| integral 1 / (x**2 + 4) dx | (1/2)*atan(x/2) + C |
| integral 1 / (a*x**2 + 1) dx (a > 0) | (1/sqrt(a))*atan(sqrt(a)*x) + C |
| integral 1 / (x**2 - 2*x + 5) dx | (1/2)*atan((x - 1)/2) + C |
| integral (2*x + 3) / (x**2 + 3*x + 5) dx | ln(x**2 + 3*x + 5) + C |
| integral x / (x**2 + x + 1) dx | (1/2)*ln(x**2 + x + 1) - (1/sqrt(3))*atan((2*x + 1)/sqrt(3)) + C |
| integral x**2 / (x**2 + a**2) dx | x - a*atan(x/a) + C |
| integral 1 / (x*(x**2 + a**2)) dx | (1/(2*a**2))*ln(x**2/(x**2 + a**2)) + C |
| integral 1 / (x**2*(x**2 + a**2)) dx | -1/(a**2*x) - (1/a**3)*atan(x/a) + C |
| integral 1 / ((x - r)*(x**2 + a**2)) dx | (1/(r**2 + a**2))*(ln(\|x - r\|) - (1/2)*ln(x**2 + a**2) - (r/a)*atan(x/a)) + C |
| integral 1 / ((x**2 + a**2)*(x**2 + b**2)) dx | (1/(b**2 - a**2))*((1/a)*atan(x/a) - (1/b)*atan(x/b)) + C |
| integral x**2 / ((x**2 + a**2)*(x**2 + b**2)) dx | (1/(a**2 - b**2))*(a*atan(x/a) - b*atan(x/b)) + C |
| integral 1 / (x**2 + p*x + q) dx (p**2 > 4*q) | (1/sqrt(p**2 - 4*q))*ln(\|(2*x + p - sqrt(p**2 - 4*q))/(2*x + p + sqrt(p**2 - 4*q))\|) + C |
| integral 1 / (x**2 + p*x + q) dx (p**2 = 4*q) | -2/(2*x + p) + C |
| **Repeated quadratic denominators** | |
| integral 1 / (x**2 + a**2)**2 dx | x/(2*a**2*(x**2 + a**2)) + (1/(2*a**3))*atan(x/a) + C |
| integral 1 / (x**2 + a**2)**3 dx | x/(4*a**2*(x**2 + a**2)**2) + 3*x/(8*a**4*(x**2 + a**2)) + (3/(8*a**5))*atan(x/a) + C |
| integral 1 / (x**2 + a**2)**4 dx | x/(6*a**2*(x**2 + a**2)**3) + 5*x/(24*a**4*(x**2 + a**2)**2) + 5*x/(16*a**6*(x**2 + a**2)) + (5/(16*a**7))*atan(x/a) + C |
| integral x / (x**2 + a**2)**2 dx | -1/(2*(x**2 + a**2)) + C |
| integral x / (x**2 + a**2)**3 dx | -1/(4*(x**2 + a**2)**2) + C |
| integral x**2 / (x**2 + a**2)**2 dx | -x/(2*(x**2 + a**2)) + (1/(2*a))*atan(x/a) + C |
| integral x**2 / (x**2 + a**2)**3 dx | -x/(4*(x**2 + a**2)**2) + x/(8*a**2*(x**2 + a**2)) + (1/(8*a**3))*atan(x/a) + C |
| integral 1 / (x**2 - a**2)**2 dx | -x/(2*a**2*(x**2 - a**2)) - (1/(4*a**3))*ln(\|(x - a)/(x + a)\|) + C |
| integral x**2 / (x**2 - a**2)**2 dx | -x/(2*(x**2 - a**2)) + (1/(4*a))*ln(\|(x - a)/(x + a)\|) + C |
| integral 1 / (x*(x**2 + a**2)**2) dx | (1/a**4)*ln(\|x\|) - (1/(2*a**4))*ln(x**2 + a**2) + 1/(2*a**2*(x**2 + a**2)) + C |
| integral 1 / (x**2 + 1)**2 dx | x/(2*(x**2 + 1)) + (1/2)*atan(x) + C |
| integral 1 / (x**2 + 1)**3 dx | x/(4*(x**2 + 1)**2) + 3*x/(8*(x**2 + 1)) + (3/8)*atan(x) + C |
| integral 1 / (x**2 + b*x + c)**2 dx (b**2 < 4*c) | (2*x + b)/((4*c - b**2)*(x**2 + b*x + c)) + (4/(4*c - b**2)**1.5)*atan((2*x + b)/sqrt(4*c - b**2)) + C |
| **Binomial denominators x**n +- a**n** | |
| integral 1 / (x**3 - 1) dx | (1/3)*ln(\|x - 1\|) - (1/6)*ln(x**2 + x + 1) - (1/sqrt(3))*atan((2*x + 1)/sqrt(3)) + C |
| integral 1 / (x**3 + 1) dx | (1/3)*ln(\|x + 1\|) - (1/6)*ln(x**2 - x + 1) + (1/sqrt(3))*atan((2*x - 1)/sqrt(3)) + C |
| integral x / (x**3 + 1) dx | -(1/3)*ln(\|x + 1\|) + (1/6)*ln(x**2 - x + 1) + (1/sqrt(3))*atan((2*x - 1)/sqrt(3)) + C |
| integral x**2 / (x**3 + a**3) dx | (1/3)*ln(\|x**3 + a**3\|) + C |
| integral x**4 / (x**5 + a**5) dx | (1/5)*ln(\|x**5 + a**5\|) + C |
| integral 1 / (x**3 + a**3) dx | (1/(6*a**2))*(2*ln(\|x + a\|) - ln(x**2 - a*x + a**2) + 2*sqrt(3)*atan((2*x - a)/(sqrt(3)*a))) + C |
| integral 1 / (x**3 - a**3) dx | (1/(6*a**2))*(2*ln(\|x - a\|) - ln(x**2 + a*x + a**2) - 2*sqrt(3)*atan((2*x + a)/(sqrt(3)*a))) + C |
| integral 1 / (x**4 - a**4) dx | (1/(4*a**3))*ln(\|(x - a)/(x + a)\|) - (1/(2*a**3))*atan(x/a) + C |
| integral 1 / (x**4 + a**4) dx | (1/(4*sqrt(2)*a**3))*ln((x**2 + sqrt(2)*a*x + a**2)/(x**2 - sqrt(2)*a*x + a**2)) + (1/(2*sqrt(2)*a**3))*(atan(sqrt(2)*x/a + 1) + atan(sqrt(2)*x/a - 1)) + C |
| integral x**2 / (x**4 + a**4) dx | (1/(4*sqrt(2)*a))*ln((x**2 - sqrt(2)*a*x + a**2)/(x**2 + sqrt(2)*a*x + a**2)) + (1/(2*sqrt(2)*a))*(atan(sqrt(2)*x/a + 1) + atan(sqrt(2)*x/a - 1)) + C |
| integral x / (x**4 + a**4) dx | (1/(2*a**2))*atan(x**2/a**2) + C |
| integral x**3 / (x**4 + a**4) dx | (1/4)*ln(x**4 + a**4) + C |
| integral x / (x**4 - a**4) dx | (1/(4*a**2))*ln(\|(x**2 - a**2)/(x**2 + a**2)\|) + C |
| integral x**3 / (x**4 - a**4) dx | (1/4)*ln(\|x**4 - a**4\|) + C |
| integral 1 / (x**4 + x**2 + 1) dx | (1/4)*ln((x**2 + x + 1)/(x**2 - x + 1)) + (1/(2*sqrt(3)))*(atan((2*x + 1)/sqrt(3)) + atan((2*x - 1)/sqrt(3))) + C |
| integral 1 / (x**4 + 1) dx | (1/(4*sqrt(2)))*ln((x**2 + sqrt(2)*x + 1)/(x**2 - sqrt(2)*x + 1)) + (1/(2*sqrt(2)))*(atan(sqrt(2)*x + 1) + atan(sqrt(2)*x - 1)) + C |
| integral 1 / (x**6 - 1) dx | (1/6)*ln(\|(x - 1)/(x + 1)\|) + (1/12)*ln((x**2 - x + 1)/(x**2 + x + 1)) - (sqrt(3)/6)*(atan((2*x + 1)/sqrt(3)) + atan((2*x - 1)/sqrt(3))) + C |

Definite Integrals of Rational Functions:

| integral | value |
|---|---|
| **Over the half-line and the line** | |
| integral(0..inf) dx/(x**2 + a**2) (a > 0) | pi/(2*a) |
| integral(-inf..inf) dx/(x**2 + a**2) (a > 0) | pi/a |
| integral(-inf..inf) dx/(x**2 + a**2)**n (a > 0, n >= 1) | pi*(2n - 2)!/(2**(2n-2)*((n - 1)!)**2*a**(2n-1)) |
| integral(0..inf) dx/(x**2 + 1)**3 | 3*pi/16 |
| integral(0..inf) dx/(1 + x**n) (n > 1) | (pi/n)/sin(pi/n) |
| integral(0..inf) x**(s-1)/(1 + x**n) dx (0 < s < n) | pi/(n*sin(pi*s/n)) |
| integral(0..inf) x**(s-1)/(1 + x) dx (0 < s < 1) | pi/sin(pi*s) |
| integral(0..inf) x**(s-1)/(1 - x) dx (PV, 0 < s < 1) | pi*cot(pi*s) |
| integral(0..inf) x**(s-1)/(x + c) dx (c > 0, 0 < s < 1) | pi*c**(s-1)/sin(pi*s) |
| integral(0..inf) dx/(1 + x**4) | pi/(2*sqrt(2)) |
| integral(0..inf) x**2 dx/(1 + x**4) | pi/(2*sqrt(2)) |
| integral(0..inf) dx/(1 + x**3) | 2*pi/(3*sqrt(3)) |
| integral(0..inf) x dx/(1 + x**3) | 2*pi/(3*sqrt(3)) |
| integral(0..inf) dx/(1 + x**6) | pi/3 |
| integral(0..inf) dx/(1 + x**5) | (pi/5)/sin(pi/5) |
| integral(0..inf) x**2 dx/(1 + x**5) | (pi/5)/sin(3*pi/5) |
| integral(0..inf) dx/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0) | pi/(2*a*b*(a + b)) |
| integral(0..inf) x**2 dx/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0) | pi/(2*(a + b)) |
| integral(-inf..inf) dx/(x**2 + b*x + c) (b**2 < 4*c) | 2*pi/sqrt(4*c - b**2) |
| integral(-inf..inf) dx/(x**4 + a**4) (a > 0) | pi/(sqrt(2)*a**3) |
| integral(-inf..inf) x**2 dx/(x**4 + a**4) (a > 0) | pi/(sqrt(2)*a) |
| integral(-inf..inf) dx/(x**2 + 1)**2 | pi/2 |
| integral(-inf..inf) dx/(x**6 + 1) | 2*pi/3 |
| integral(-inf..inf) dx/((x - a)**2 + b**2) (b > 0) | pi/b |
| integral(0..1) dx/(1 + x**2) | pi/4 |
| integral(0..1) dx/(1 + x) | ln(2) |
| integral(0..1) x dx/(1 + x**2) | ln(2)/2 |
| integral(0..1) dx/(x**2 + x + 1) | pi/(3*sqrt(3)) |
| integral(0..1) dx/(1 + x**3) | ln(2)/3 + pi/(3*sqrt(3)) |
| integral(0..1) dx/(1 + x**4) | (pi + 2*ln(1 + sqrt(2)))/(4*sqrt(2)) |
| integral(0..1) x**(a-1)/(1 + x) dx (a > 0) | (psi((a + 1)/2) - psi(a/2))/2 |
| integral(0..1) (1 - x)**(a-1)*x**(b-1) dx (a, b > 0) | Gamma(a)*Gamma(b)/Gamma(a + b) |
| **Fourier and Cauchy type integrals** | |
| integral(-inf..inf) cos(k*x)/(x**2 + a**2) dx (a > 0, k real) | (pi/a)*e**(-a*\|k\|) |
| integral(-inf..inf) x*sin(k*x)/(x**2 + a**2) dx (a > 0, k > 0) | pi*e**(-a*k) |
| integral(-inf..inf) e**(i*k*x)/(x**2 + a**2)**2 dx (a > 0, k >= 0) | (pi/(2*a**3))*(1 + a*k)*e**(-a*k) |
| integral(-inf..inf) cos(k*x)/((x**2 + a**2)*(x**2 + b**2)) dx (a != b, a, b > 0) | (pi/(b**2 - a**2))*(e**(-a*k)/a - e**(-b*k)/b), k >= 0 |
| integral(-inf..inf) dx/((x - z_1)*(x - z_2)) (Im z_1 > 0 > Im z_2) | 2*pi*i/(z_1 - z_2) |
| PV integral(-inf..inf) e**(i*k*x)/(x - a) dx (a real, k > 0) | i*pi*e**(i*k*a) |
| PV integral(-inf..inf) dx/(x - a) (symmetric) | 0 |
| integral(-inf..inf) P(x)/Q(x) dx (deg Q >= deg P + 2, Q no real zero) | 2*pi*i*sum_(Im r > 0) Res(P/Q, r) |

==================== PARTIAL FRACTIONS IN TRANSFORMS, GENERATING FUNCTIONS, AND RECURRENCES ====================


Inverse Laplace Transform by Partial Fractions:

Laplace Partial Fraction Program: F(s) = P(s)/Q(s) proper: factor Q over R, expand in partial fractions, invert term by term with the table below; each pole p of multiplicity m contributes t**(j-1)*e**(p*t)/(j-1)!, j = 1..m
Heaviside Expansion Theorem (simple poles): L**(-1){P/Q} = sum_k (P(p_k)/Q'(p_k)) * e**(p_k*t) * H(t) for deg P < deg Q and distinct roots p_k of Q
Heaviside Expansion Theorem (general): f(t) = sum_k Res_(s=p_k) [F(s)*e**(s*t)] = sum_k (1/(m_k-1)!) * d**(m_k-1)/ds**(m_k-1) [(s - p_k)**m_k * F(s) * e**(s*t)] at s = p_k
Improper F(s) in Laplace: F(s) = S(s) + P/Q with S polynomial in s: S contributes distributions c_k*delta**(k)(t) (derivatives of the Dirac delta)
Pole Location and Behavior: Re(p) < 0 -> decaying e**(p*t); Re(p) = 0 simple -> bounded oscillation; Re(p) > 0 or Re(p) = 0 repeated -> growth; stability iff all poles in the open left half-plane
Final Value via Residue at s = 0: if all other poles have Re(p) < 0: lim_(t->inf) f(t) = Res_(s=0) F(s) = lim_(s->0) s*F(s)
| F(s) | f(t), t >= 0 |
|---|---|
| **Real poles** | |
| L**(-1){A/(s - p)} | (A*e**(p*t)) * H(t) |
| L**(-1){1/(s + a)} | (e**(-a*t)) * H(t) |
| L**(-1){1/(s*(s + a))} | ((1 - e**(-a*t))/a) * H(t) |
| L**(-1){1/((s + a)*(s + b))} | ((e**(-a*t) - e**(-b*t))/(b - a)) * H(t) |
| L**(-1){s/((s + a)*(s + b))} | ((b*e**(-b*t) - a*e**(-a*t))/(b - a)) * H(t) |
| L**(-1){1/(s*(s + a)*(s + b))} | (1/(a*b) - e**(-a*t)/(a*(b - a)) - e**(-b*t)/(b*(a - b))) * H(t) |
| L**(-1){1/(s - p)**2} | (t*e**(p*t)) * H(t) |
| L**(-1){1/(s - p)**3} | (t**2*e**(p*t)/2) * H(t) |
| L**(-1){1/(s + a)**2} | (t*e**(-a*t)) * H(t) |
| L**(-1){s/(s + a)**2} | ((1 - a*t)*e**(-a*t)) * H(t) |
| L**(-1){1/(s**2*(s + a))} | ((a*t - 1 + e**(-a*t))/a**2) * H(t) |
| L**(-1){1/(s*(s + a)**2)} | ((1 - (1 + a*t)*e**(-a*t))/a**2) * H(t) |
| L**(-1){1/((s + a)**2*(s + b))} | ((e**(-b*t) - (1 - (b - a)*t)*e**(-a*t))/(b - a)**2) * H(t) |
| L**(-1){1/s**2} | (t) * H(t) |
| L**(-1){1/s**3} | (t**2/2) * H(t) |
| L**(-1){1/(s**2 - a**2)} | (sinh(a*t)/a) * H(t) |
| L**(-1){s/(s**2 - a**2)} | (cosh(a*t)) * H(t) |
| L**(-1){1/(s**2 + (a + b)*s + a*b)} | ((e**(-a*t) - e**(-b*t))/(b - a)) * H(t) |
| L**(-1){(s + c)/((s + a)*(s + b))} | (((c - a)*e**(-a*t) - (c - b)*e**(-b*t))/(b - a)) * H(t) |
| L**(-1){1/(s**3 + a*s**2)} | ((a*t - 1 + e**(-a*t))/a**2) * H(t) |
| **Complex poles (damped sinusoids)** | |
| L**(-1){1/(s**2 + w**2)} | (sin(w*t)/w) * H(t) |
| L**(-1){s/(s**2 + w**2)} | (cos(w*t)) * H(t) |
| L**(-1){1/((s + a)**2 + w**2)} | (e**(-a*t)*sin(w*t)/w) * H(t) |
| L**(-1){(s + a)/((s + a)**2 + w**2)} | (e**(-a*t)*cos(w*t)) * H(t) |
| L**(-1){(p*s + q)/((s + a)**2 + w**2)} | (e**(-a*t)*(p*cos(w*t) + ((q - p*a)/w)*sin(w*t))) * H(t) |
| L**(-1){1/(s*(s**2 + w**2))} | ((1 - cos(w*t))/w**2) * H(t) |
| L**(-1){1/(s**2*(s**2 + w**2))} | ((w*t - sin(w*t))/w**3) * H(t) |
| L**(-1){1/(s*((s + a)**2 + w**2))} | ((1/(a**2 + w**2))*(1 - e**(-a*t)*(cos(w*t) + (a/w)*sin(w*t)))) * H(t) |
| L**(-1){1/((s**2 + a**2)*(s**2 + b**2))} | ((b*sin(a*t) - a*sin(b*t))/(a*b*(b**2 - a**2))) * H(t) |
| L**(-1){s/((s**2 + a**2)*(s**2 + b**2))} | ((cos(a*t) - cos(b*t))/(b**2 - a**2)) * H(t) |
| L**(-1){s**2/((s**2 + a**2)*(s**2 + b**2))} | ((b*sin(b*t) - a*sin(a*t))/(b**2 - a**2)) * H(t) |
| L**(-1){1/(s**2 + w**2)**2} | ((sin(w*t) - w*t*cos(w*t))/(2*w**3)) * H(t) |
| L**(-1){s/(s**2 + w**2)**2} | (t*sin(w*t)/(2*w)) * H(t) |
| L**(-1){s**2/(s**2 + w**2)**2} | ((sin(w*t) + w*t*cos(w*t))/(2*w)) * H(t) |
| L**(-1){(s**2 - w**2)/(s**2 + w**2)**2} | (t*cos(w*t)) * H(t) |
| L**(-1){1/((s + a)**2 + w**2)**2} | (e**(-a*t)*(sin(w*t) - w*t*cos(w*t))/(2*w**3)) * H(t) |
| L**(-1){1/(s**2 + 2*p*s + p**2 + w**2)} | (e**(-p*t)*sin(w*t)/w) * H(t) |
| L**(-1){1/(s**4 + 4*a**4)} | ((sin(a*t)*cosh(a*t) - cos(a*t)*sinh(a*t))/(4*a**3)) * H(t) |
| L**(-1){s/(s**4 + 4*a**4)} | (sin(a*t)*sinh(a*t)/(2*a**2)) * H(t) |
| **Second-order system forms** | |
| L**(-1){w**2/(s**2 + 2*zeta*w*s + w**2)} (0 < zeta < 1) | (w/sqrt(1 - zeta**2))*e**(-zeta*w*t)*sin(w*sqrt(1 - zeta**2)*t) * H(t) |
| L**(-1){w**2/(s*(s**2 + 2*zeta*w*s + w**2))} (0 < zeta < 1) | (1 - (e**(-zeta*w*t)/sqrt(1 - zeta**2))*sin(w*sqrt(1 - zeta**2)*t + acos(zeta))) * H(t) |
| L**(-1){w**2/(s**2 + 2*w*s + w**2)} (zeta = 1, critical) | w**2*t*e**(-w*t) * H(t) |
| L**(-1){w**2/(s**2 + 2*zeta*w*s + w**2)} (zeta > 1, overdamped) | (w/(2*sqrt(zeta**2 - 1)))*(e**((-zeta + sqrt(zeta**2 - 1))*w*t) - e**((-zeta - sqrt(zeta**2 - 1))*w*t)) * H(t) |

Inverse Z-Transform by Partial Fractions:

Z-Transform PFE Program: X(z) = P(z)/Q(z): expand X(z)/z (to get z/(z - p) forms) or write in z**(-1); pole p of order k with ROC |z| > |p| (causal) gives C(n + k - 1, k - 1)*p**n terms, ROC |z| < |p| (anticausal) gives the left-sided sequence
Z-Transform Residue Formula: x[n] = sum over poles inside the contour of Res_(z=p) X(z)*z**(n-1) (causal sequences, n >= 0); for order m: (1/(m-1)!) d**(m-1)/dz**(m-1) [(z - p)**m X(z) z**(n-1)] at z = p
Region of Convergence Rule: for rational X(z): ROC is a ring between poles; right-sided -> outside the outermost pole; left-sided -> inside the innermost; two-sided -> annulus; poles on the ROC boundary only
Stability Criterion (discrete): causal LTI system with rational H(z) is BIBO-stable iff all poles satisfy |p| < 1 (unit circle contained in ROC)
Improper X(z) in Z: terms z**k (k >= 1) in the polynomial part correspond to advances delta[n + k]; terms z**(-k) are delays delta[n - k]
| X(z) | x[n], n >= 0 (causal, ROC outside the largest pole) |
|---|---|
| **Causal sequences** | |
| Z**(-1){z/(z - p)} (\|z\| > max\|p\|) | (p**n) * u[n] |
| Z**(-1){1/(1 - p/z)} (\|z\| > max\|p\|) | (p**n) * u[n] |
| Z**(-1){z/(z - 1)} (\|z\| > max\|p\|) | (1) * u[n] |
| Z**(-1){z/(z - p)**2} (\|z\| > max\|p\|) | (n*p**(n-1)) * u[n] |
| Z**(-1){z**2/(z - p)**2} (\|z\| > max\|p\|) | ((n + 1)*p**n) * u[n] |
| Z**(-1){z/(z - 1)**2} (\|z\| > max\|p\|) | (n) * u[n] |
| Z**(-1){z*(z + 1)/(z - 1)**3} (\|z\| > max\|p\|) | (n**2) * u[n] |
| Z**(-1){z/(z - p)**3} (\|z\| > max\|p\|) | (n*(n - 1)/2*p**(n-2)) * u[n] |
| Z**(-1){z/((z - p)*(z - q))} (\|z\| > max\|p\|) | ((p**n - q**n)/(p - q)) * u[n] |
| Z**(-1){z**2/((z - p)*(z - q))} (\|z\| > max\|p\|) | ((p**(n+1) - q**(n+1))/(p - q)) * u[n] |
| Z**(-1){z*(z - cos(w))/(z**2 - 2*z*cos(w) + 1)} (\|z\| > max\|p\|) | (cos(w*n)) * u[n] |
| Z**(-1){z*sin(w)/(z**2 - 2*z*cos(w) + 1)} (\|z\| > max\|p\|) | (sin(w*n)) * u[n] |
| Z**(-1){z*(z - p*cos(w))/(z**2 - 2*p*z*cos(w) + p**2)} (\|z\| > max\|p\|) | (p**n*cos(w*n)) * u[n] |
| Z**(-1){p*z*sin(w)/(z**2 - 2*p*z*cos(w) + p**2)} (\|z\| > max\|p\|) | (p**n*sin(w*n)) * u[n] |
| Z**(-1){z**2/(z**2 - 2*p*z*cos(w) + p**2)} (\|z\| > max\|p\|) | (p**n*sin((n + 1)*w)/sin(w)) * u[n] |
| Z**(-1){z/(z - p) - z/(z - q)} (\|z\| > max\|p\|) | (p**n - q**n) * u[n] |
| Z**(-1){z/(z**2 - a**2)} (\|z\| > max\|p\|) | ((a**n - (-a)**n)/(2*a)) * u[n] |
| Z**(-1){z**2/(z**2 - a**2)} (\|z\| > max\|p\|) | ((a**n + (-a)**n)/2) * u[n] |
| Z**(-1){z**2/((z - 1)*(z - p))} (\|z\| > max\|p\|) | ((1 - p**(n+1))/(1 - p)) * u[n] |
| Z**(-1){z/(z + 1)} (\|z\| > max\|p\|) | ((-1)**n) * u[n] |
| Z**(-1){z**2/(z - 1)**3} (\|z\| > max\|p\|) | (n*(n + 1)/2) * u[n] |
| **Anticausal and two-sided** | |
| Z**(-1){z/(z - p)} (\|z\| < \|p\|) | -p**n * u[-n - 1] |
| Z**(-1){1/(1 - p*z**(-1))} (\|z\| < \|p\|) | -p**n * u[-n - 1] |
| Z**(-1){z/(z - p)**2} (\|z\| < \|p\|) | -n*p**(n-1) * u[-n - 1] |
| Z**(-1){z/(z - p) + z/(z - q)} (\|q\| < \|z\| < \|p\|) | q**n*u[n] - p**n*u[-n - 1] |
| Z**(-1){z/(z - p) + z/(z - q)} (\|p\| < \|z\| < \|q\|) | p**n*u[n] - q**n*u[-n - 1] |
| Z{a**\|n\|} (\|a\| < \|z\| < 1/\|a\|) | z*(1 - a**2)/((z - a)*(1 - a*z)) |

Generating Functions and Linear Recurrences:

Rational Generating Function Theorem: a sequence satisfies a linear recurrence with constant coefficients iff its ordinary generating function is rational P(x)/Q(x) with Q(0) = 1
Recurrence to Generating Function: a_n = c_1*a_(n-1) + ... + c_d*a_(n-d) (n >= d): A(x) = P(x)/(1 - c_1*x - ... - c_d*x**d) with P(x) = sum_(k<d) (a_k - sum_(j=1..k) c_j*a_(k-j))*x**k
Characteristic Polynomial Link: 1 - c_1*x - ... - c_d*x**d = prod_i (1 - r_i*x)**m_i where r_i are the roots of z**d - c_1*z**(d-1) - ... - c_d; the poles of A are at x = 1/r_i
Closed Form from Partial Fractions: A(x) = sum_i sum_(j=1..m_i) alpha_(ij)/(1 - r_i*x)**j -> a_n = sum_i sum_(j=1..m_i) alpha_(ij)*C(n + j - 1, j - 1)*r_i**n (valid for all n >= 0 when deg P < deg Q)
Coefficient of a Single Term: [x**n] 1/(1 - r*x)**k = C(n + k - 1, k - 1)*r**n; [x**n] 1/(x - r)**k = (-1)**k*C(n + k - 1, k - 1)/r**(n+k)
Improper Generating Function: if deg P >= deg Q: A = S(x) + P_1/Q with S polynomial; a_n = [x**n]S + (PFE closed form), the recurrence holds only for n > deg S
Dominant Pole Asymptotics: if A has a unique pole of minimal modulus 1/r of order m with A ~ c/(1 - r*x)**m: a_n ~ c*n**(m-1)*r**n/(m-1)!
Complex Dominant Poles: a conjugate pair of dominant poles gives a_n ~ 2*|alpha|*rho**n*cos(n*theta + arg alpha) (oscillating growth/decay)
Kitamasa / Companion Matrix Method: a_n = first component of M**n * (a_0..a_(d-1))^T with the companion matrix M of the characteristic polynomial; diagonalizing M reproduces the PFE closed form
Berlekamp-Massey Algorithm: from 2d terms of a linear recurrent sequence over a field it recovers the minimal recurrence (hence Q(x)) in O(d**2) operations; then P = A*Q mod x**d gives the PFE
Hankel Determinant Criterion: a_n satisfies a minimal linear recurrence of order d iff det(a_(i+j))_(0<=i,j<d) != 0 and all Hankel determinants of larger size vanish
| generating function | sequence a_n (n >= 0), G(x) = sum a_n x**n |
|---|---|
| **Standard rational generating functions** | |
| 1/(1 - x) | sum_(n=0..inf) (1) * x**n |
| 1/(1 - a*x) | sum_(n=0..inf) (a**n) * x**n |
| 1/(1 + x) | sum_(n=0..inf) ((-1)**n) * x**n |
| x/(1 - x)**2 | sum_(n=0..inf) (n) * x**n |
| a*x/(1 - a*x)**2 | sum_(n=0..inf) (n*a**n) * x**n |
| 1/(1 - a*x)**2 | sum_(n=0..inf) ((n + 1)*a**n) * x**n |
| x*(1 + x)/(1 - x)**3 | sum_(n=0..inf) (n**2) * x**n |
| x*(1 + 4*x + x**2)/(1 - x)**4 | sum_(n=0..inf) (n**3) * x**n |
| 1/(1 - x)**3 | sum_(n=0..inf) ((n + 1)*(n + 2)/2) * x**n |
| (1 + x)/(1 - x)**3 | sum_(n=0..inf) ((n + 1)**2) * x**n |
| 1/(1 - x**2) | sum_(n=0..inf) ((1 + (-1)**n)/2) * x**n |
| x/(1 - x**2) | sum_(n=0..inf) ((1 - (-1)**n)/2) * x**n |
| 1/(1 - x)**4 | sum_(n=0..inf) ((n + 1)*(n + 2)*(n + 3)/6) * x**n |
| 1/((1 - x)*(1 - a*x)) | sum_(n=0..inf) ((a**(n+1) - 1)/(a - 1)) * x**n |
| 1/((1 - a*x)*(1 - b*x)) | sum_(n=0..inf) ((a**(n+1) - b**(n+1))/(a - b)) * x**n |
| 1/(1 - 3*x + 2*x**2) | sum_(n=0..inf) (2**(n+1) - 1) * x**n |
| (1 - x*cos(w))/(1 - 2*x*cos(w) + x**2) | sum_(n=0..inf) (cos(n*w)) * x**n |
| x*sin(w)/(1 - 2*x*cos(w) + x**2) | sum_(n=0..inf) (sin(n*w)) * x**n |
| 1/(1 - 2*x*cos(w) + x**2) | sum_(n=0..inf) (sin((n + 1)*w)/sin(w)) * x**n |
| 1/((1 - x)*(1 - x**2)*(1 - x**3)) | sum_(n=0..inf) (round((n + 3)**2/12)) * x**n |
| **Named linear recurrences** | |
| x/(1 - x - x**2) (Fibonacci F_n, Binet) | sum_(n=0..inf) ((((1 + sqrt(5))/2)**n - ((1 - sqrt(5))/2)**n)/sqrt(5)) * x**n |
| 1/(1 - x - x**2) (F_(n+1)) | sum_(n=0..inf) ((((1 + sqrt(5))/2)**(n+1) - ((1 - sqrt(5))/2)**(n+1))/sqrt(5)) * x**n |
| (2 - x)/(1 - x - x**2) (Lucas L_n) | sum_(n=0..inf) (((1 + sqrt(5))/2)**n + ((1 - sqrt(5))/2)**n) * x**n |
| x/(1 - 2*x - x**2) (Pell P_n) | sum_(n=0..inf) (((1 + sqrt(2))**n - (1 - sqrt(2))**n)/(2*sqrt(2))) * x**n |
| (2 - 2*x)/(1 - 2*x - x**2) (Pell-Lucas Q_n) | sum_(n=0..inf) ((1 + sqrt(2))**n + (1 - sqrt(2))**n) * x**n |
| x/(1 - x - 2*x**2) (Jacobsthal J_n) | sum_(n=0..inf) ((2**n - (-1)**n)/3) * x**n |
| (2 - x)/(1 - x - 2*x**2) (Jacobsthal-Lucas) | sum_(n=0..inf) (2**n + (-1)**n) * x**n |
| x/(1 - 4*x + x**2) (a_n = 4*a_(n-1) - a_(n-2)) | sum_(n=0..inf) (((2 + sqrt(3))**n - (2 - sqrt(3))**n)/(2*sqrt(3))) * x**n |
| x*(1 - x)/((1 + x)*(1 - 3*x + x**2)) (F_n**2) | sum_(n=0..inf) (((((1 + sqrt(5))/2)**n - ((1 - sqrt(5))/2)**n)/sqrt(5))**2) * x**n |
| x*(1 + x**2)/(1 - x - x**2)**2 (n*F_n) | sum_(n=0..inf) (n*(((1 + sqrt(5))/2)**n - ((1 - sqrt(5))/2)**n)/sqrt(5)) * x**n |
| x/(1 - x)**2 (a_n = 2*a_(n-1) - a_(n-2), a_0 = 0, a_1 = 1) | sum_(n=0..inf) (n) * x**n |
| x/(1 - x - x**2 - x**3) (Tribonacci) | T_n = sum_(k=1..3) r_k**(n+1)/(3*r_k**2 - 2*r_k - 1), r_k the roots of z**3 = z**2 + z + 1 (T_0 = 0, T_1 = T_2 = 1, dominant root 1.8392867552...) |
| **Taylor and Laurent coefficients via partial fractions** | |
| 1/((1 - x)*(1 - 2*x)) | sum_(n=0..inf) (2**(n+1) - 1) * x**n |
| x/((1 - x)*(1 - 2*x)) | sum_(n=0..inf) (2**n - 1) * x**n |
| 1/(1 - 5*x + 6*x**2) | sum_(n=0..inf) (3**(n+1) - 2**(n+1)) * x**n |
| 1/(1 + x + x**2) | sum_(n=0..inf) ((2/sqrt(3))*sin(2*pi*(n + 1)/3)) * x**n |
| 1/(1 - x + x**2) | sum_(n=0..inf) ((2/sqrt(3))*sin(pi*(n + 1)/3)) * x**n |
| 1/(1 + x**2) | sum_(n=0..inf) (cos(pi*n/2)) * x**n |
| 1/(1 - x**3) | sum_(n=0..inf) ((1 + 2*cos(2*pi*n/3))/3) * x**n |
| 1/(1 - x**4) | sum_(n=0..inf) ((1 + (-1)**n + 2*cos(pi*n/2))/4) * x**n |
| 1/((1 - x)**2*(1 - 2*x)) | sum_(n=0..inf) (2**(n+2) - n - 3) * x**n |
| 1/((1 - x)*(1 - x**2)) | sum_(n=0..inf) ((2*n + 3 + (-1)**n)/4) * x**n |
| (2 + x)/(1 - x - 6*x**2) | sum_(n=0..inf) ((7*3**n + 3*(-2)**n)/5) * x**n |
| (1 + x)/(1 - x)**2 | sum_(n=0..inf) (2*n + 1) * x**n |
| (3 - 5*x)/(1 - 5*x + 6*x**2) | sum_(n=0..inf) (4*3**n - 2**n) * x**n |
| 1/(x - r)**m near x = 0 (r != 0) | (-1)**m*r**(-m)*sum_(n>=0) C(n + m - 1, m - 1)*(x/r)**n, \|x\| < \|r\| |
| 1/(x - r) for \|x\| > \|r\| (Laurent) | sum_(n>=0) r**n/x**(n+1) |
| 1/(x - r)**m for \|x\| > \|r\| (Laurent) | sum_(n>=0) C(n + m - 1, m - 1)*r**n/x**(n+m) |
| 1/(x*(x - 1)) on 0 < \|x\| < 1 | -1/x - sum_(n>=0) x**n |
| 1/(x*(x - 1)) on \|x\| > 1 | sum_(n>=2) x**(-n) |
| 1/((x - 1)*(x - 2)) on \|x\| < 1 | sum_(n>=0) (1 - 2**(-(n+1)))*x**n |
| 1/((x - 1)*(x - 2)) on 1 < \|x\| < 2 | -sum_(n>=0) x**(-(n+1)) - sum_(n>=0) x**n/2**(n+1) |
| 1/((x - 1)*(x - 2)) on \|x\| > 2 | sum_(n>=1) (2**n - 1)*x**(-(n+1)) |

Pade Approximants and Continued Fractions:

Pade Approximant Definition: [L/M] approximant of f = sum c_k*x**k: rational R = P_L/Q_M with deg P <= L, deg Q <= M, Q(0) = 1 and f*Q - P = O(x**(L+M+1)); unique when it exists (Hankel system for Q)
Pade Table Block Structure: the Pade table consists of square blocks of equal entries; the [L/M] approximant exists (normal) iff the Hankel determinants H_M(c_(L-M+1..L)) != 0
Pade Poles and Residues: partial fractions of [M-1/M] or [L/M]: R(x) = S(x) + sum_k rho_k/(x - x_k): the x_k approximate singularities of f (poles, branch cut accumulation) and rho_k approximate residues
Stieltjes Series and Pade Convergence: for a Stieltjes series f(x) = integral dmu(t)/(1 + x*t) the diagonal Pade approximants [M-1/M] and [M/M] converge for x not on the negative real axis; poles are real negative and residues positive
Pade-Hermite and Simultaneous Pade: Hermite-Pade approximants: polynomials (P_0, ..., P_r) with sum_j P_j*f_j = O(x**N); used for transcendence (Hermite proof for e) and algebraic approximants
Gauss Continued Fraction (2F1 ratio): 2F1(a, b+1; c+1; z)/2F1(a, b; c; z) = 1/(1 + k_1*z/(1 + k_2*z/(1 + ...))) with k_(2m+1) = -((a + m)*(c - b + m))/((c + 2m)*(c + 2m + 1)), k_(2m) = -((b + m)*(c - a + m))/((c + 2m - 1)*(c + 2m))
Convergents are Pade Approximants: the nth convergent of the S-fraction (or J-fraction) of f equals a Pade approximant [n-1/n] (or [n/n]); recurrences A_n = b_n*A_(n-1) + a_n*A_(n-2) give P and Q
Rational Chebyshev / Pade-type Comparison: best L-infinity rational approximation (Remez-Caratheodory-Fejer) is better in the minimax sense than Pade, which is better near the expansion point; AAA gives near-best on arbitrary point sets
| function | Pade approximant and partial fractions |
|---|---|
| **Pade approximants of elementary functions** | |
| (2 + x)/(2 - x) | -1 + 4/(2 - x) |
| (x**2 + 6*x + 12)/(x**2 - 6*x + 12) | 1 + 12*x/(x**2 - 6*x + 12) |
| 2*x/(2 + x) | 2 - 4/(2 + x) |
| 3*x/(3 - x**2) | (3/2)*(1/(sqrt(3) - x) - 1/(sqrt(3) + x)) |
| (4 + 3*x)/(4 + x) | 3 - 8/(4 + x) |
| e**x [1/1] | (2 + x)/(2 - x), error ~ x**3/12 |
| e**x [2/2] | (x**2 + 6*x + 12)/(x**2 - 6*x + 12) = 1 + 12*x/(x**2 - 6*x + 12), error ~ x**5/720 |
| e**x [3/3] | (x**3 + 12*x**2 + 60*x + 120)/(-x**3 + 12*x**2 - 60*x + 120), error O(x**7) |
| e**x [L/M] (general) | P_(LM)(x)/P_(ML)(-x) with P_(LM)(x) = sum_(k=0..L) (L + M - k)!*L!/((L + M)!*k!*(L - k)!) * x**k |
| ln(1 + x) [1/1] | 2*x/(2 + x) = 2 - 4/(2 + x) |
| ln(1 + x) [2/2] | (6*x + 3*x**2)/(6 + 6*x + x**2) |
| tan(x) [1/2] | 3*x/(3 - x**2) = (3/2)*(1/(sqrt(3) - x) - 1/(sqrt(3) + x)) |
| tan(x) [3/2] | (15*x - x**3)/(15 - 6*x**2) |
| sin(x) [3/2] | (60*x - 7*x**3)/(60 + 3*x**2) |
| cos(x) [2/2] | (12 - 5*x**2)/(12 + x**2) |
| atan(x) [3/2] | (15*x + 4*x**3)/(15 + 9*x**2) |
| sqrt(1 + x) [1/1] | (4 + 3*x)/(4 + x) |
| 1/(1 - x) [L/M] | 1/(1 - x) exactly for M >= 1 (rational function is its own Pade approximant) |

More Standard Families Decomposed by the Algorithm:

| expression | partial fraction expansion |
|---|---|
| **Powers of (x**2 - 1) and mixed (x - a)**n (x - b)**m** | |
| 1 / ((x - 1)*(x + 1)) | (1/2)/(x - 1) - (1/2)/(x + 1) |
| x / ((x - 1)*(x + 1)) | (1/2)/(x - 1) + (1/2)/(x + 1) |
| 1 / ((x - 1)**2*(x + 1)**2) | -(1/4)/(x - 1) + (1/4)/(x - 1)**2 + (1/4)/(x + 1) + (1/4)/(x + 1)**2 |
| x / ((x - 1)**2*(x + 1)**2) | (1/4)/(x - 1)**2 - (1/4)/(x + 1)**2 |
| x**2 / ((x - 1)**2*(x + 1)**2) | (1/4)/(x - 1) + (1/4)/(x - 1)**2 - (1/4)/(x + 1) + (1/4)/(x + 1)**2 |
| 1 / ((x - 1)**3*(x + 1)**3) | (3/16)/(x - 1) - (3/16)/(x - 1)**2 + (1/8)/(x - 1)**3 - (3/16)/(x + 1) - (3/16)/(x + 1)**2 - (1/8)/(x + 1)**3 |
| x / ((x - 1)**3*(x + 1)**3) | -(1/16)/(x - 1)**2 + (1/8)/(x - 1)**3 + (1/16)/(x + 1)**2 + (1/8)/(x + 1)**3 |
| x**2 / ((x - 1)**3*(x + 1)**3) | -(1/16)/(x - 1) + (1/16)/(x - 1)**2 + (1/8)/(x - 1)**3 + (1/16)/(x + 1) + (1/16)/(x + 1)**2 - (1/8)/(x + 1)**3 |
| 1 / ((x - 1)**4*(x + 1)**4) | -(5/32)/(x - 1) + (5/32)/(x - 1)**2 - (1/8)/(x - 1)**3 + (1/16)/(x - 1)**4 + (5/32)/(x + 1) + (5/32)/(x + 1)**2 + (1/8)/(x + 1)**3 + (1/16)/(x + 1)**4 |
| x / ((x - 1)**4*(x + 1)**4) | (1/32)/(x - 1)**2 - (1/16)/(x - 1)**3 + (1/16)/(x - 1)**4 - (1/32)/(x + 1)**2 - (1/16)/(x + 1)**3 - (1/16)/(x + 1)**4 |
| x**2 / ((x - 1)**4*(x + 1)**4) | (1/32)/(x - 1) - (1/32)/(x - 1)**2 + (1/16)/(x - 1)**4 - (1/32)/(x + 1) - (1/32)/(x + 1)**2 + (1/16)/(x + 1)**4 |
| 1 / (x*(x - 1)) | -1/x + 1/(x - 1) |
| 1 / (x**2*(x - 1)) | -1/x - 1/x**2 + 1/(x - 1) |
| 1 / (x*(x - 1)**2) | 1/x - 1/(x - 1) + 1/(x - 1)**2 |
| 1 / (x**2*(x - 1)**2) | 2/x + 1/x**2 - 2/(x - 1) + 1/(x - 1)**2 |
| 1 / (x**3*(x - 1)) | -1/x - 1/x**2 - 1/x**3 + 1/(x - 1) |
| 1 / (x**3*(x - 1)**2) | 3/x + 2/x**2 + 1/x**3 - 3/(x - 1) + 1/(x - 1)**2 |
| 1 / (x**2*(x - 1)**3) | -3/x - 1/x**2 + 3/(x - 1) - 2/(x - 1)**2 + 1/(x - 1)**3 |
| 1 / (x**3*(x - 1)**3) | -6/x - 3/x**2 - 1/x**3 + 6/(x - 1) - 3/(x - 1)**2 + 1/(x - 1)**3 |
| 1 / ((x - 1)**2*(x - 3)) | -(1/4)/(x - 1) - (1/2)/(x - 1)**2 + (1/4)/(x - 3) |
| 1 / ((x - 1)*(x - 3)**3) | -(1/8)/(x - 1) + (1/8)/(x - 3) - (1/4)/(x - 3)**2 + (1/2)/(x - 3)**3 |
| 1 / ((x - 1)**2*(x - 3)**2) | (1/4)/(x - 1) + (1/4)/(x - 1)**2 - (1/4)/(x - 3) + (1/4)/(x - 3)**2 |
| 1 / ((x - 1)**3*(x - 3)**2) | (3/16)/(x - 1) + (1/4)/(x - 1)**2 + (1/4)/(x - 1)**3 - (3/16)/(x - 3) + (1/8)/(x - 3)**2 |
| **Powers of x**2 + 1** | |
| x / ((x**2 + 1)) | x/(x**2 + 1) |
| x**2 / ((x**2 + 1)) | 1 - 1/(x**2 + 1) |
| x**3 / ((x**2 + 1)) | x - x/(x**2 + 1) |
| x**4 / ((x**2 + 1)) | x**2 - 1 + 1/(x**2 + 1) |
| 1 / ((x**2 + 1)**2) | 1/(x**2 + 1)**2 |
| x / ((x**2 + 1)**2) | x/(x**2 + 1)**2 |
| x**2 / ((x**2 + 1)**2) | 1/(x**2 + 1) - 1/(x**2 + 1)**2 |
| x**3 / ((x**2 + 1)**2) | x/(x**2 + 1) - x/(x**2 + 1)**2 |
| x**4 / ((x**2 + 1)**2) | 1 - 2/(x**2 + 1) + 1/(x**2 + 1)**2 |
| 1 / ((x**2 + 1)**3) | 1/(x**2 + 1)**3 |
| x / ((x**2 + 1)**3) | x/(x**2 + 1)**3 |
| x**2 / ((x**2 + 1)**3) | 1/(x**2 + 1)**2 - 1/(x**2 + 1)**3 |
| x**3 / ((x**2 + 1)**3) | x/(x**2 + 1)**2 - x/(x**2 + 1)**3 |
| x**4 / ((x**2 + 1)**3) | 1/(x**2 + 1) - 2/(x**2 + 1)**2 + 1/(x**2 + 1)**3 |
| **Binomial and trinomial denominators with integer data** | |
| 1 / ((x - 1)*(x**2 + x + 1)) | (1/3)/(x - 1) - (x + 2)/(3*(x**2 + x + 1)) |
| 1 / ((x + 1)*(x**2 - x + 1)) | (1/3)/(x + 1) - (x - 2)/(3*(x**2 - x + 1)) |
| 1 / ((x - 1)*(x + 1)*(x**2 + 1)*(x**2 + 4)) | (1/20)/(x - 1) - (1/20)/(x + 1) - (1/6)/(x**2 + 1) + (1/15)/(x**2 + 4) |
| 1 / ((x - 1)*(x + 1)*(x**2 + 1)*(x**2 + x + 1)*(x**2 - x + 1)) | (1/12)/(x - 1) - (1/12)/(x + 1) - (1/2)/(x**2 + 1) - (2*x + 1)/(6*(x**2 + x + 1)) + (2*x - 1)/(6*(x**2 - x + 1)) |
| **Parametric limit and confluence** | |
| lim_(b->a) (1/(a - b))*(1/(x - a) - 1/(x - b)) | 1/(x - a)**2 (simple poles merge into a double pole) |
| lim_(b->a) (1/(x - a) - 1/(x - b))/(a - b) | d/db [1/(x - b)] at b = a = 1/(x - a)**2 |
| coefficients of the simple-pole PFE of 1/((x - a)*(x - b)) as b -> a | blow up like 1/(a - b)**k and cancel in the sum: the repeated-pole PFE is the confluent limit (Hermite interpolation as a limit of Lagrange interpolation) |

Residue and Contour Link:

Partial Fraction Coefficient = Residue: A_(r,1) (the 1/(x - r) coefficient) = Res_(x=r) P/Q; the higher coefficients A_(r,j), j >= 2 are Laurent coefficients c_(-j) of P/Q at r
Cauchy Coefficient Integral: A_(r,j) = (1/(2*pi*i)) oint_(|x-r|=eps) (x - r)**(j-1) P(x)/Q(x) dx
Residue Theorem for Rational Functions: oint_C P/Q dx = 2*pi*i * sum_(r inside C) A_(r,1); the higher-order terms integrate to zero around a closed contour
Sum of All Residues: sum over all finite poles of Res P/Q + Res_(inf) P/Q = 0, with Res_(inf) P/Q = -[coefficient of 1/x in the expansion at infinity]
Residue at Infinity: Res_(x=inf) f = -Res_(w=0) (1/w**2) f(1/w); for P/Q with deg Q >= deg P + 2 it is 0
Rational Function Determined by Poles and Principal Parts: f in C(x) is determined by its polynomial part at infinity and the principal parts at its finite poles (Mittag-Leffler for rational functions, finite version)
Argument Principle for Rational Functions: (1/(2*pi*i)) oint_C f'/f dx = (number of zeros) - (number of poles) inside C = sum_(zeros) m - sum_(poles) m; f'/f = sum_i m_i/(x - r_i) is its partial fraction expansion
Gauss-Lucas Theorem: the zeros of P' lie in the convex hull of the zeros of P; proof by P'/P = sum_i 1/(x - r_i)
Gauss-Lucas Weights: if P'(z) = 0 and P(z) != 0 then 0 = sum_i conj(z - r_i)/|z - r_i|**2, hence z = sum_i w_i*r_i with w_i = |z - r_i|**(-2)/sum_j |z - r_j|**(-2) > 0
Rational Interpolation / Cauchy Matrix: the matrix C_(ij) = 1/(x_i - y_j) (Cauchy matrix) has det = prod_(i<j)(x_j - x_i)(y_i - y_j)/prod_(i,j)(x_i - y_j); it is the interpolation matrix for simple-pole partial fractions
Cauchy Matrix as Residue Operator: applying C = (1/(x_i - y_j)) to a vector c evaluates the sum f(x_i) = sum_j c_j/(x_i - y_j) (a rational function with simple poles y_j and residues c_j) at all x_i: the partial-fraction evaluation map, computable in O((n + m) log**2) by fast multipole or FFT-based methods

Algorithms and Symbolic Computation:

Squarefree Factorization (Yun): Q = prod_k q_k**k with q_k squarefree, pairwise coprime: a_0 = gcd(Q, Q'), b_1 = Q/a_0, c_1 = Q'/a_0, d_1 = c_1 - b_1'; for i >= 1: q_i = gcd(b_i, d_i), b_(i+1) = b_i/q_i, c_(i+1) = d_i/q_i, d_(i+1) = c_(i+1) - b_(i+1)' (characteristic 0)
Polynomial GCD (Euclid): gcd(A, B): repeat A, B -> B, A mod B; subresultant PRS or modular (Brown) algorithm avoids coefficient swell over Z
Extended Euclid / Bezout: computes s, t with s*A + t*B = gcd(A, B), deg s < deg B - deg gcd, deg t < deg A - deg gcd: the coprime splitting coefficients for P/(A*B)
Chinese Remainder for Polynomials: if Q = prod Q_i coprime: the PFE numerators A_i = P*(Q/Q_i)**(-1) mod Q_i; partial fractions are the CRT decomposition of P mod Q
Fast Partial Fractions (Fast Multipole/Subproduct Tree): for n simple poles the residues P(r_i)/Q'(r_i) are computed in O(M(n) log n) by multipoint evaluation on a subproduct tree; inverse: summation sum A_i/(x - r_i) by divide-and-conquer
Hermite Reduction (algorithmic): for P/Q with squarefree factorization Q = q_1*q_2**2*...*q_m**m: reduce poles of order m by Bezout s*v + t*v' = 1 (v = q_m) to order m - 1 plus an integral of lower-order terms; yields rational part and squarefree denominator
Mack's Linear Hermite Reduction: O(n**2) variant of Hermite reduction solving a linear system for the rational part's numerator (A in the Horowitz-Ostrogradsky formula)
Rothstein-Trager Resultant Algorithm: R(z) = res_x(D, C - z*D') (n x n Sylvester-type determinant in z); factor R over the base field; for each irreducible factor R_i with root alpha compute v_alpha = gcd(D, C - alpha*D') over K(alpha)
Subresultant Remainder Sequence: the polynomials S_j(x, z) from the Euclidean sequence of D and C - z*D' (with coefficients as polynomials in z) are the building blocks for the Lazard-Rioboo-Trager log part, avoiding factoring over algebraic extensions
Bronstein's Rational Function Integration (Risch-Norman setting): symbolic integration of rational functions in K(x): (1) polynomial part, (2) Hermite reduction, (3) log part by Rothstein-Trager or LRT; no algebraic extension unless the resultant roots demand it; output is complete (an integral exists in elementary form always)
Complexity of Real/Complex Partial Fractions: numerical PFE over C needs all roots of Q (eigenvalue problem for the companion matrix, O(n**3)); symbolic PFE over Q without factoring uses squarefree factorization + Hermite + RT
Numerical Root Finding for Poles: companion-matrix eigenvalues (QR), Aberth-Ehrlich or Durand-Kerner simultaneous iteration, Jenkins-Traub; polish by Newton; clustered roots need deflation or multiprecision
Residue Computation from Roots: A_i = P(r_i)/Q'(r_i) = P(r_i)/(a_n*prod_(j!=i)(r_i - r_j)); evaluate the product form for accuracy when roots are known to high relative precision

Partial Fractions over Fields and Rings:

Over Q: irreducible factors over Q may have degree > 1 (e.g., x**2 - 2, x**4 + 1, cyclotomic Phi_n); numerators have degree < deg of the irreducible factor; decomposition is rational and unique
Over R vs C Comparison: over R each non-real conjugate pair is a quadratic x**2 + p*x + q; over C all denominators are linear; both decompositions are connected by combining conjugate pairs
Over a Number Field K: Q factors into irreducibles over K; decompose with K-rational numerators; the decomposition over the splitting field of Q has only linear denominators
Over F_p (finite field): unique decomposition with irreducible polynomials over F_p; if p divides the multiplicity m the derivative formula fails: use Hasse derivatives D**(k) (D**(k) x**n = C(n, k) x**(n-k)) instead of d**k/dx**k/k!
Hasse Derivative Formula: A_(r,m-k) = D**(k)[(x - r)**m P(x)/Q(x)] at x = r (valid in every characteristic)
Frobenius Example: over F_p: 1/(x**p - 1) = 1/(x - 1)**p; 1/(x**p - x) = -sum_(a in F_p) 1/(x - a) (since x**p - x = prod_(a in F_p)(x - a), and 1/Q = sum 1/(Q'(a)*(x - a)) with Q' = -1)
Over Z (integral PFE of rational numbers): a/(b*c) with gcd(b, c) = 1: u*c + v*b = a gives a/(b*c) = u/b + v/c; for n = prod p**k: any a/n is a sum of terms a_p/p**k with 0 <= a_p < p**k plus an integer (unique)
Egyptian / Farey Splitting: every proper fraction a/n has a unique expansion sum_(p**k || n) a_p/p**k mod 1; with a_p = a*(n/p**k)**(-1) mod p**k
p-adic Partial Fractions: in Q_p(x): decomposition by p-adic irreducible factors (Hensel lifting of the factorization over F_p)
Laurent Polynomial Ring: over K[x, 1/x]: partial fractions only at poles other than 0, infinity; 1/(x - a) decomposition unchanged, x**k terms are the Laurent polynomial part
Formal Power Series Ring: in K[[x]]: P/Q with Q(0) != 0 is a unit-quotient; the PFE has poles only at roots of Q (nonzero): expands to a_n by the coefficient rule
Rational Functions over Function Fields: K(t)(x): coefficients are rational in the parameter t; decomposition exists for generic t; special t (root collisions) give non-uniform behavior (resultant vanishing)

Multivariate and Parametric Partial Fractions:

Leinartas Decomposition Theorem: every f in K(x_1, ..., x_n) is a sum of terms P_i/(q_(i1)**e_(i1)*...*q_(ik)**e_(ik)) where for each term the irreducible denominator polynomials q_ij have a common zero in the algebraic closure of K and are algebraically independent over K (hence k <= n)
Leinartas Step 1 (Nullstellensatz): if denominator factors q_1..q_k have no common zero, 1 = sum h_i*q_i (Hilbert Nullstellensatz) and 1/(q_1...q_k) = sum h_i/(prod_(j!=i) q_j): fewer denominator factors per term
Leinartas Step 2 (Algebraic dependence): if the denominator factors q_1..q_k are algebraically dependent (detected by rank of the Jacobian), a minimal annihilating polynomial F(q_1..q_k) = 0 is used to rewrite the product, producing terms with fewer denominator factors
Gordan / Linear Relation Identity: if l_3 = l_1 + l_2 (linear forms): 1/(l_1*l_2) = (1/l_3)*(1/l_1 + 1/l_2); more generally a linear relation among denominator linear forms reduces the product to terms missing one form
Bivariate Reduced Form: P(x, y)/((x - a)*(y - b)) and P/(q(x)*r(y)) are already Leinartas-reduced (denominator factors independent); P(x, y)/(x*y*(x + y)) is not
Multivariate Partial Fraction Use: rational generating functions in several variables (MacMahon, lattice point enumeration, Barvinok): decomposition into terms with at most n denominator factors makes coefficient extraction and diagonals tractable (Raichev-Wilson)
Barvinok Short Rational Function: generating function of lattice points in a polyhedron sum_(m in P cap Z**n) x**m = sum_i eps_i * x**(v_i)/prod_(j=1..n)(1 - x**(g_ij)) (n factors per cone, polynomial time for fixed n)
Parametric Partial Fractions (generic vs special): a PFE with parameters (a, b, ...) is valid on the Zariski-open set where the denominator's root multiplicity pattern is constant; at the discriminant locus the coefficients blow up and merge into higher-order terms
Vector Partial Fractions / Matrix-valued Rational Functions: for A(x) = P(x)/Q(x) with matrix numerator: same decomposition with matrix coefficients A_(ij); equals resolvent form (xI - M)**(-1) = sum_k P_k/(x - lambda_k) + nilpotent parts (Jordan)
| expression | partial fraction expansion |
|---|---|
| **Multivariate identities (checked numerically)** | |
| 1/(x*y*(x + y)) | (1/(x + y)**2)*(1/x + 1/y) |
| 1/(x*y*(x - y)) | (1/(x - y)**2)*(1/y - 1/x) |
| 1/(x*y) | (1/(x + y))*(1/x + 1/y) |
| 1/(x*(x + y)*(x + 2*y)) | 1/(2*y**2*x) - 1/(y**2*(x + y)) + 1/(2*y**2*(x + 2*y)) |
| 1/((x - y)*(x - z)) | (1/(y - z))*(1/(x - y) - 1/(x - z)) |
| 1/((x + y)*(x - y)) | (1/(2*y))*(1/(x - y) - 1/(x + y)) |

==================== NUMERICAL CONDITIONING, SIGNAL PROCESSING, AND MACHINE LEARNING USES ====================


Numerical Conditioning and Stable Evaluation:

Multiple Root Sensitivity (Wilkinson): a perturbation of size eps in the coefficients moves a root of multiplicity m by O(eps**(1/m)); the PFE of a nearly repeated pole has huge, nearly cancelling coefficients
Residue Conditioning: A_i = P(r_i)/Q'(r_i) with |Q'(r_i)| = a_n*prod_(j!=i)|r_i - r_j|: clustered poles give huge residues of alternating sign (catastrophic cancellation when summed)
Cancellation in Evaluation: sum_i A_i/(x - r_i) loses relative accuracy about kappa ~ sum|A_i/(x - r_i)|/|f(x)|; for clustered poles evaluate P/Q directly (Horner/Clenshaw) or in barycentric form instead
Barycentric Form of Rational Functions: r(x) = (sum_j w_j*f_j/(x - x_j))/(sum_j w_j/(x - x_j)): numerically stable for evaluation and a PFE-like form with poles at the zeros of the denominator sum
Stable Conversion Strategy: for ill-conditioned decompositions: (1) group clustered poles and keep them as one higher-degree factor (block partial fractions), (2) use a Schur/Parlett block form for matrices, (3) use multiprecision for the roots
Roots of Unity Conditioning: for Q = x**n - 1: |residue| = 1/n at every pole, condition number of the PFE is 1 (unitary DFT structure)
Chebyshev Nodes Residues: for Q = T_n(x): |residue| = sin(theta_k)/n, bounded by 1/n: stable; equispaced real poles give exponentially large residues (Runge phenomenon analogue)
Inverse Laplace Numerics: partial fractions of F(s) are a bad numerical inverse Laplace method for high-order repeated poles; use Talbot contour, Stehfest, or rational (CF, Pade) approximation of e**(-s*t)
Matrix Function by Rational Expansion: f(A) = sum_j w_j*(z_j*I - A)**(-1) for a partial-fraction rational approximation f(x) ~ sum_j w_j/(z_j - x) (Caratheodory-Fejer, Talbot); solves shifted linear systems in parallel
Exponential Rational Approximation (partial fractions, CF): e**(-x) ~ r_(kk)(x) = c_0 + 2*Re sum_(j=1..k/2) c_j/(x - z_j) on [0, inf): type (k, k) Caratheodory-Fejer approximation with conjugate pole pairs z_j, the error decreases geometrically in k (Trefethen-Weideman-Schmelzer)
Chebyshev Basis vs Partial Fractions: polynomials are stable in the Chebyshev basis, rational functions in the barycentric / partial fraction basis if poles are well separated from the interval
Sensitivity of Poles of Rational Approximants: poles of Pade or AAA approximants may be spurious (Froissart doublets: pole near a zero with tiny residue); detect by |residue| < tol and remove
Froissart Doublets: pairs (pole, zero) with tiny separation and tiny residue in noisy-data rational approximation; they have no counterpart in the true function and are removed by cleanup

Signal Processing and Control:

Parallel (Modal) Form of a Transfer Function: H(s) = d + sum_k r_k/(s - p_k) (distinct poles); conjugate pairs combine into real second-order sections (b_1*s + b_0)/(s**2 + a_1*s + a_0)
Parallel Form of an IIR Filter: H(z) = c + sum_k r_k/(1 - p_k*z**(-1)) (MATLAB residuez); parallel real second-order sections for conjugate pairs; the cascade (SOS) form is preferred in fixed-point arithmetic
Impulse Response from Poles and Residues: h(t) = sum_k r_k*e**(p_k*t) (Re parts of conjugate pairs: 2|r|*e**(Re p * t)*cos(Im p * t + arg r)); h[n] = sum r_k*p_k**n for the discrete case
Transfer Function Moments (Markov parameters): H(s) = sum_(k>=0) h_k*s**(-k-1) with h_k = C*A**k*B = sum_i r_i*p_i**k: a partial fraction expansion of the sequence of Markov parameters
Gilbert Realization: for distinct poles H(s) = sum_k R_k/(s - lambda_k) with R_k = c_k*b_k^T (rank one for SISO/rank-limited MIMO): (A, B, C) = (diag(lambda_k), b_k, c_k) is a minimal modal realization
Residue Matrix Rank = Multiplicity: for MIMO systems rank R_k equals the number of independent modes at pole lambda_k (McMillan degree = sum_k rank R_k for simple poles)
Foster I Form (impedance): a positive-real LC/RC/RL driving-point function Z(s) = a_0/s + a_inf*s + sum_k 2*a_k*s/(s**2 + w_k**2) (LC) has positive residues; realized as a series of parallel LC tanks
Foster II Form (admittance): Y(s) = b_0/s + b_inf*s + sum_k 2*b_k*s/(s**2 + w_k**2): a parallel connection of series LC branches
RC Foster Form: an RC impedance Z(s) = z_inf + sum_k R_k/(1 + s*R_k*C_k) with all poles on the negative real axis and positive residues (series of parallel RC); RL admittance analogously
Cauer Forms (continued fraction): Z(s) = a_1*s + 1/(b_1*s + 1/(a_2*s + ...)) (Cauer I) from repeated division with polynomial part extraction: ladder networks
Positive-Real Function Characterization: Z(s) rational is positive real iff its poles in Re(s) <= 0 have simple imaginary-axis poles with positive residues and Re Z(i*w) >= 0
Spectral Factorization via PFE: S(w) = N(w**2)/D(w**2) >= 0: factor S(w) = H(i*w)*conj(H(i*w)) with H stable (poles in LHP) and minimum phase (zeros in LHP): partial fractions of S pair each pole p with -conj(p)
Wiener Filter (rational spectra): for S_(xy)/S_(xx) rational, the causal part [.]_+ is the PFE terms with poles in the left half-plane; anticausal part from right-half-plane poles
Prony / Matrix Pencil / ESPRIT: fit data y_n = sum_k r_k*p_k**n: poles are roots of the linear prediction polynomial (Prony) or eigenvalues of a Hankel pencil; residues solve a Vandermonde least squares problem: a numerical inverse of the PFE
Sum of Exponentials Interpolation (Pade-Laplace): a time series that is a sum of K exponentials has a rational Z-transform of degree K; rank of the Hankel matrix = K
Stability from PFE Poles: continuous: Re(p_k) < 0 for all k; discrete: |p_k| < 1 for all k; repeated poles on the stability boundary produce polynomially growing modes
Final and Initial Value Theorems: lim_(t->0+) f(t) = lim_(s->inf) s*F(s); lim_(t->inf) f(t) = lim_(s->0) s*F(s) if all poles of s*F(s) have Re < 0; analogs: x[0] = lim_(z->inf) X(z), x[inf] = lim_(z->1) (z - 1)*X(z)

Rational Approximation, Resolvents, and Learning:

AAA Algorithm (Adaptive Antoulas-Anderson): greedy barycentric rational approximation r(x) = n(x)/d(x) with support points chosen to maximize the error; weights from the smallest singular vector of a Loewner matrix; poles = eigenvalues of an arrowhead pencil, residues r_k = n(p_k)/d'(p_k)
Loewner Framework: from sampled transfer function data (lambda_i, v_i), (mu_j, w_j) builds the Loewner matrix L_(ij) = (v_i - w_j)/(lambda_i - mu_j) whose rank equals the McMillan degree; yields a descriptor realization = rational interpolant in pole-residue form
Vector Fitting (Gustavsen-Semlyen): iterates a relocation of poles: fit sigma(s)*f(s) = sum_k c_k/(s - q_k) + d with sigma(s) = 1 + sum_k c~_k/(s - q_k) and move q_k to the zeros of sigma (eigenvalues of A - b*c~^T); converges to a pole-residue model
RKFIT and Rational Krylov Fitting: fits f(A)b by a rational Krylov space with poles chosen to approximate transfer data; the resulting model f(A)b ~ V*r(H)*e_1 has pole-residue form via the Hessenberg eigenproblem
Resolvent Decomposition: (z*I - A)**(-1) = sum_k sum_(j=1..m_k) (A - lambda_k*I)**(j-1)*P_k/(z - lambda_k)**j with spectral projections P_k = (1/(2*pi*i)) oint_(|z-lambda_k|=eps) (z*I - A)**(-1) dz
Spectral Projector Formula: for distinct eigenvalues P_k = prod_(j!=k)(A - lambda_j*I)/(lambda_k - lambda_j) (Lagrange interpolation in A); P_k*P_l = delta_(kl)*P_k, sum P_k = I
Riesz Functional Calculus: f(A) = (1/(2*pi*i)) oint_Gamma f(z)*(z*I - A)**(-1) dz = sum_k sum_j f**(j-1)(lambda_k)/(j-1)! * (A - lambda_k*I)**(j-1)*P_k (Gamma encloses the spectrum)
Diagonal State Space Models (S4D, S5): SSM kernel K_t = C*exp(t*Lambda)*B = sum_k c_k*b_k*e**(lambda_k*t): the transfer function sum_k c_k*b_k/(s - lambda_k) is a partial-fraction sum with poles lambda_k; S4 computes the generating function by a Cauchy kernel sum_k c~_k/(z - lambda_k)
Cauchy Kernel Evaluation: evaluating sum_j c_j/(x_i - y_j) at many points (Cauchy matrix-vector product) costs O(n log**2 n) via fast multipole or O(n m) naive; used in S4 convolution kernel computation
Rational Activation Functions: f(x) = P(x)/Q(x) with learnable coefficients (Pade Activation Unit, rational neural networks, RAF): the partial-fraction form shows poles; require Q > 0 (safe PAU: Q = 1 + |b_1 x| + ...) to avoid singularities
Rational Neural Networks Approximation: rational layers can approximate |x| with error O(exp(-c*sqrt(n))) (Newman) versus O(1/n) for polynomials/ReLU: the PFE of the Zolotarev/Newman rational approximant has real negative poles clustered at 0
Newman Rational Approximation to |x|: r(x) = x*(p(x) - p(-x))/(p(x) + p(-x)) with p(x) = prod_(k=0..n-1)(x + xi**k), xi = e**(-1/sqrt(n)): max over -1 <= x <= 1 of abs(abs(x) - r(x)) <= 3*e**(-sqrt(n))
Zolotarev Rational Approximation: best rational approximation to sign(x) on [-b, -a] union [a, b] has error exponentially small in the degree: poles/zeros interlace on the imaginary axis (elliptic function construction)
Hypoexponential and Phase-Type Distributions: sum of independent exponentials with distinct rates lambda_i: density f(t) = sum_i (prod_(j!=i) lambda_j/(lambda_j - lambda_i))*lambda_i*e**(-lambda_i*t), Laplace transform prod_i lambda_i/(s + lambda_i) = partial fractions with weights prod_(j!=i) lambda_j/(lambda_j - lambda_i)
Erlang-k and Hyperexponential Laplace: Erlang: (lambda/(s + lambda))**k <-> lambda**k*t**(k-1)*e**(-lambda*t)/(k-1)!; hyperexponential: sum_i p_i*lambda_i/(s + lambda_i) <-> sum_i p_i*lambda_i*e**(-lambda_i*t)
Queueing Transforms: M/M/1 sojourn-time and similar queueing Laplace transforms are rational in s: the dominant (rightmost) pole sets the exponential tail decay rate of the distribution
Probability Generating Function Inversion: G(z) = S(z) + sum_k A_k/(z_k - z) (partial fractions, poles z_k outside the unit disc): P(N = n) = sum_k A_k*z_k**(-n-1) for n > deg S; the nearest pole gives the geometric tail rate 1/|z_1|
Cauchy-type Layers: layers computing y_i = sum_j c_j/(x_i - theta_j) (Cauchy layers) are partial fraction evaluation maps with learnable poles theta_j and residues c_j; used for efficient long-range convolution (S4) and rational interpolation
| expression | value |
|---|---|
| **Hypoexponential weights (verified)** | |
| L**(-1){a*b*c/((s + a)*(s + b)*(s + c))} (a, b, c distinct, > 0) | a*b*c*(e**(-a*t)/((b - a)*(c - a)) + e**(-b*t)/((a - b)*(c - b)) + e**(-c*t)/((a - c)*(b - c))) * H(t) |
| L**(-1){lambda**2/(s + lambda)**2} | lambda**2*t*e**(-lambda*t) * H(t) (Erlang-2 density) |
| L**(-1){lambda**3/(s + lambda)**3} | lambda**3*t**2*e**(-lambda*t)/2 * H(t) (Erlang-3 density) |
| Z-transform PGF of Geometric(p) on {1, 2, ...} | G(z) = p*z/(1 - (1 - p)*z): P(N = n) = p*(1 - p)**(n-1) |

==== FALLBACK AND APPROXIMATION METHODS: PARTIAL FRACTIONS ====
Diagnosis for partial fraction fallbacks:
PF route choice by denominator knowledge: denominator given in factored form with small integer roots -> exact cover-up and linear solve; denominator known only as a coefficient vector of degree n <= ~30 and well separated roots -> numerical roots plus residues; n large (10**3 to 10**6) -> never factor, use Hermite/Horowitz-Ostrogradsky reduction, structured solves or FFT-based residue formulas; numerator and denominator only available as samples -> rational approximation (AAA, Thiele, Floater-Hormann, Pade) and read poles from the fit.
PF failure signature of full expansion: coefficient growth 1/prod(z_i - z_j) exceeds 1/eps when roots cluster (clustering distance delta, multiplicity m gives conditioning ~ delta**-(m-1)); residue sum check sum_k r_k = lim z*f(z) violated by more than 1e3*eps*max abs r_k signals loss of digits; recompute in higher precision or merge the cluster into one higher-order pole.
PF exact versus numeric threshold: over Q with integer coefficients of b bits and degree n, exact squarefree decomposition costs O~(n*b) bit operations per modular image and is always preferred when only the squarefree or Hermite part is needed; numeric roots are needed only when linear factors over C are the deliverable.
PF diagnostic of what is wanted: only the integral of p/q (use Hermite then Rothstein-Trager, no roots needed for the rational part); only the inverse Laplace or Z transform at few t (use Talbot contour or sum over residues of dominant poles); only the dominant poles (use Pade or Krylov, not full decomposition); only the polynomial part (one Euclidean division).
PF condition number of residue map: relative condition of residue r_k = N(z_k)/D'(z_k) with respect to coefficient perturbation of D is about sum_j abs(a_j)*abs(z_k)**j / (abs(z_k)*abs(D'(z_k))) times growth; a Wilkinson-type root set (z_k = 1..20) gives residues of size 1e17 and relative errors 1e-2 in double precision.
Numerical denominator roots (simple roots):
Aberth-Ehrlich iteration: z_k <- z_k - w_k/(1 - w_k*sum_{j!=k} 1/(z_k - z_j)) with w_k = D(z_k)/D'(z_k); cubic local convergence for simple roots (spot check on x**5-1: errors 1.8e-1, 9e-3, 4e-7, 2e-16), cost O(n**2) per sweep, O(n) with fast multipole summation for the pole sum; failure on multiple roots (drops to linear, rate (m-1)/m) and with bad start (use circles from the Newton polygon).
Aberth starting points by Newton polygon: place n points on circles of radii u_i computed from the upper convex hull of (i, log abs a_i), angles 2*pi*k/n_i + offset sigma; reduces sweeps from O(n) to a small constant for badly scaled polynomials and avoids overflow by working with log-scaled evaluation.
Aberth stopping rule with inclusion discs: stop when each root has a disc of radius n*abs(D(z))/abs(D'(z)) (Gershgorin-type or Smith bound r_k = n*abs(D(z_k)/prod_{j!=k}(z_k - z_j)/a_n)) disjoint from the others; the disc is a rigorous enclosure when evaluation error bound is added.
MPSolve: Aberth with multiprecision, adaptive precision and cluster detection; at working precision p bits needs about p >= log2(1/target accuracy) + log2 of the condition; cost for dense degree n is O(n**2) per iteration with O(log(n)+log(precision)) iterations per root; certified output as discs, handles polynomials given as black-box oracle and sparse or structured coefficients.
Jenkins-Traub three-stage (RPOLY/CPOLY): no-shift, fixed-shift and variable-shift stages with H-polynomial sequence; order of convergence 2.618 (golden ratio squared) for the variable shift stage with real-arithmetic variant for real coefficients; cost about 10 n**2 flops for all roots by deflation; failure: deflation instability when roots are found in increasing modulus is avoided by the stage design but errors accumulate for n above ~50 with clusters.
Companion matrix eigenvalue root finder (Edelman-Murakami, Francis QR): eigenvalues of the n by n companion matrix by Hessenberg QR give all roots in O(n**3) time, O(n**2) memory; backward stable for the matrix but not for the coefficients unless balanced, with coefficient-wise backward error O(n*eps*norm of coeffs) after Edelman-Murakami scaling.
Fast structured QR for companion matrices (Aurentz-Mach-Vandebril-Watkins): exploit unitary-plus-rank-one structure, O(n**2) time and O(n) memory for all roots, backward stable in the coefficient norm; practical for n up to 10**4 where dense LAPACK QR is impossible.
Newton with deflation (Wilkinson): find one root by Newton, divide out by synthetic division, continue; use forward deflation for smallest modulus first and backward for largest first, otherwise error grows as the product of deflation errors; always polish each root against the original polynomial (one or two Newton steps).
Laguerre iteration for roots: z <- z - n*D/(D' +- sqrt((n-1)*((n-1)*D'**2 - n*D*D''))), cubic convergence for simple roots and practically globally convergent for real-rooted polynomials; linear convergence for multiple roots with factor (m-1)/m; one root costs O(n) per step.
Durand-Kerner (Weierstrass) simultaneous iteration: z_k <- z_k - D(z_k)/(a_n*prod_{j!=k}(z_k - z_j)), quadratic local convergence, O(n**2) per sweep; Aberth is preferred (cubic) with the same cost; both converge linearly on multiple roots.
Root finding for real-rooted denominators by Sturm-Hermite or eigenvalues of a Jacobi (tridiagonal) matrix: when the denominator is an orthogonal-type polynomial, roots are the eigenvalues of the symmetric tridiagonal recurrence matrix, backward stable O(n**2) by QL, nodes with weights as in Golub-Welsch.
Newton-Raphson on rational function directly with Halley correction: apply to F(z) = N/D for poles search of f via 1/f (zeros of D/N with Halley, cubic) when D is only available as a black-box; preferred over differentiating D numerically.
Deflation by Muller on the rational function: Muller's method (order 1.84) applied to f(z)*prod(z - found poles) removes known poles to find the next pole without coefficient arithmetic; used when only evaluations of f are available.
Wilkinson sensitivity of root to coefficient: dz_k/da_j = -z_k**j/D'(z_k) so relative root sensitivity abs(a_j)*abs(z_k)**(j-1)/abs(D'(z_k)); Wilkinson polynomial with a_19 perturbed by 2**-23 moves roots 16 and 17 into a complex pair, diagnosing the need for exact or multiprecision coefficients.
Clustered and multiple roots:
Numerical multiplicity structure from approximate GCD: gcd(D, D') of nearly common factors via SVD of the Sylvester or Bezout matrix (smallest singular value below tol marks degree of gcd), giving squarefree factor D/g with sensitivity set by the gap between sigma_k and sigma_{k+1}.
Zeng multiplicity structure algorithm (MultRoot): Gauss-Newton on the pejorative manifold of a multiplicity pattern (m_1,...,m_k): minimise norm of D - a_n*prod (z - z_j)**m_j over the z_j, with the multiplicities found from successive approximate gcds of D and its derivatives; recovers roots with accuracy about eps**(1) (full backward accuracy) instead of eps**(1/m) from Newton on D alone.
Kahan pejorative manifold and Gauss-Newton: the set of polynomials of fixed degree with root multiplicity pattern is a smooth manifold, its codimension is n - k; a polynomial on or near the manifold has root errors of order eps relative to the manifold, unlike unstructured perturbation (eps**(1/m)); Gauss-Newton converges quadratically for small residual, linearly with rate proportional to residual otherwise.
Cluster treatment by contour integrals: the sum s_p = sum over cluster roots z_j**p by (1/(2*pi*i)) integral of z**p*D'(z)/D(z) dz on a circle enclosing the cluster, trapezoid with N points is exact to relative error r**N-type geometric decay, stable even when individual roots are ill-conditioned; the cluster centroid and the cluster polynomial coefficients then follow by Newton identities.
Cluster merging rule in partial fractions: when roots within distance delta < tol^(1/m) of each other are detected, treat them as one pole of order m at the centroid c and expand f in powers of (z - c)**-j with j=1..m, with coefficients from Taylor coefficients of f*(z - c)**m on a contour (FFT), error O(delta/R) relative to the nearest other pole distance R.
Pade-Laurent for near-multiple poles: fit pole cluster by a rational function with matched local moments, giving the first m Laurent coefficients accurate while the individual poles remain unresolved; the partial fraction of the cluster is replaced by the stable block (c_1/(z - c) + ... + c_m/(z - c)**m).
Root-counting by argument principle before factoring: number of zeros in a disc is (1/(2*pi*i)) integral D'/D dz, computed by trapezoid with N >= 8 points (integer rounding gives exact answer when the disc boundary is distance >= 0.1*r from a root); use to choose cluster discs and to certify pole counts.
Smale alpha-theory certification: if alpha(D,z) = max_{k>=2} abs(D(z)/D'(z))*abs(D^(k)(z)/(k!*D'(z)))**(1/(k-1)) < (13 - 3*sqrt(17))/4 = 0.1577 then Newton from z converges quadratically to a unique root; certifies simple root approximants with exact arithmetic only on a few evaluations.
Residue evaluation without the factored form:
Residue at simple pole by derivative formula: r_k = N(z_k)/D'(z_k), cost O(n) per pole with Horner (O(n**2) total); in fast form use multipoint evaluation of N and D' at all poles in O(M(n) log n) using subproduct trees; stable when the z_k are accurate to relative eps_z because relative error of r_k is about n*eps_z*cond.
Heaviside cover-up numerics: r_k = N(z_k)/prod_{j!=k}(z_k - z_j)/a_n; absolute error of order eps*abs(r_k)*(sum over j of abs(z_k)/abs(z_k - z_j)); loses digits when poles cluster or when abs(N(z_k)) is a difference of large terms; use Horner with compensated (Ogita-Rump-Oishi) evaluation to restore working-precision twice.
Residue by Cauchy trapezoid on a circle: r_k = (1/N) sum_{m=0}^{N-1} f(z_k + rho*w**m)*rho*w**m with w=e**(2*pi*i/N); error decays like (rho/d)**N where d is the distance to the nearest other pole (spot check on f=1/((z-1)(z-2)(z-3)) at 2 with rho=0.5: N=8,16,32 give errors 3.9e-3, 1.5e-5, 2.3e-10); cost N evaluations of f, requires no knowledge of D'.
Higher-order pole coefficients by FFT of Laurent series: coefficients c_{-j} of the pole of order m at z0 are the DFT of f(z0 + rho*w**k) times rho**-j, the error is geometric (rho/d)**N plus aliasing from c_{-j-N}; choose N >= 2m + 16 and rho = d/2 for 1e-5 relative; ill-conditioned for large j since amplification is rho**-j.
Residues at all poles from one contour sample (Prony-free): evaluate f on the unit circle at M points and compute moments mu_p = (1/M) sum f(z_k)*z_k**p = sum_j r_j*z_j**p for the poles inside; then Hankel eigenproblem (Beyn contour integral method, SLICOT-free) gives poles and residues; M must exceed twice the number of poles inside, error geometric in (R_inner/R_outer)**M.
Beyn contour method for poles of meromorphic f: moments A_0 = (1/(2*pi*i)) integral f(z) V dz, A_1 = (1/(2*pi*i)) integral z f(z) V dz with random probing matrix V; SVD of A_0 gives rank = number of poles inside, eigenvalues of the reduced matrix give the poles; cost = number of quadrature nodes (typically 16-64) evaluations of f, accuracy exponential in the node count.
Residue by Lagrange interpolation form: when f is sampled on a grid, r_k = N(z_k)/D'(z_k) is replaced by the barycentric weight w_k = 1/prod_{j!=k}(x_k - x_j); for Chebyshev points of second kind w_k = (-1)**k (halved at ends) so the partial fraction of N/prod(z - x_k) is the barycentric formula with unit-size weights (stable, no cancellation).
Sum-check and moment diagnostics: verify sum_k r_k = coefficient of z**(n-1) of N / a_n (degree deficiency one) and sum_k r_k z_k**p = coefficients of the expansion at infinity for p up to deficiency-2; a relative violation above 100*eps*max abs r_k means bad conditioning, not a bug, so switch to compensated or multiprecision arithmetic.
Rational and barycentric approximation (when no closed partial fraction exists):
AAA algorithm (Nakatsukasa-Sete-Trefethen): greedy barycentric rational r(z) = sum w_j f_j/(z - z_j) / sum w_j/(z - z_j) with support points chosen by max residual, weights by the smallest right singular vector of the Loewner matrix; cost O(M m**3) for M samples and degree m; typically converges root-exponentially or exponentially; poles come from a generalised eigenvalue problem of size m+2 and residues from the formula r_j = N(p_j)/D'(p_j).
AAA failure modes and remedies: spurious Froissart doublets (pole-zero pairs with residue below 1e-13) are removed by cleanup (delete poles with abs(residue) < tol, refit by least squares); stalls when sample set does not resolve the singularity (add sample points near the branch point); pole accuracy about sqrt(eps) for ill-conditioned problems.
AAA-Lawson refinement and AAA-LS: after AAA, a few iterations of Lawson reweighting give near-minimax error; AAA-LS for noisy data uses a fixed pole set from AAA and solves a linear least squares problem for residues, which is stable and gives a true partial fraction form with Cauchy matrix columns 1/(z - p_j).
Vector fitting and RKFIT for pole relocation: iterate the model r(z) = sum c_k/(z - a_k) by solving the linear problem for sigma(z)=1 + sum d_k/(z - a_k), then take zeros of sigma as new poles, converges in a few iterations for response data with well-separated poles; relaxed vector fitting avoids trivial solution; passivity violations need enforcement for circuit use.
Barycentric rational interpolation with Floater-Hormann weights: blending d+1 local polynomials gives a rational interpolant with no real poles on the interval and weights w_k = (-1)**(k-d) sum_{i in J_k} prod_{j=i, j!=k}^{i+d} 1/abs(x_k - x_j) (closed form, no linear solve); error O(h**(d+1)) for equispaced nodes with bounded condition number (Lebesgue constant O(log n) at d fixed); use d = 3 to 8 for equispaced data.
Berrut interpolant: weights (-1)**k with no real poles, error O(h) only (d=0 case of Floater-Hormann); a baseline for equispaced nodes where polynomial interpolation fails by Runge phenomenon; cost O(n) per evaluation, O(n) setup.
Thiele continued fraction interpolation: f(x) = f0 + (x-x0)/(rho1 + (x-x1)/(rho2 + ...)) with inverse differences; cost O(n**2) setup, O(n) evaluation, unattainable points possible when an inverse difference is infinite (diagnose by pole proximity to data, then use a different ordering or the barycentric form).
Pade approximant via Toeplitz solve or Pade-Hermite recursion: [L/M] from L+M+1 Taylor coefficients by an M by M Toeplitz solve, cost O(M**2) by Levinson or Trench, O(M log**2 M) by fast Hankel; error f - [L/M] = O(z**(L+M+1)); robust variant uses SVD of the Toeplitz matrix (Gonnet-Guettel-Trefethen) to remove degenerate or spurious defect.
Robust Pade by SVD truncation (Gonnet-Guettel-Trefethen): choose rank by dropping singular values below tol relative to the largest, which removes Froissart doublets; accuracy is retained to about tol while the degree shrinks to the true degree of the underlying rational function.
Pade-Laplace and Pade-Z diagnostics: for f(s) known only by series, poles of the [M-1/M] approximant converge to dominant poles with error ~ rate (|z_dominant|/|z_next|)**(2M) in the Stieltjes case (de Montessus de Ballore theorem for meromorphic f with M poles inside the disc); use as the pole finder when only the first 2M coefficients exist.
Loewner framework for data-driven rational fit: build Loewner and shifted Loewner matrices from left and right samples, rank of Loewner matrix = McMillan degree, realisation (E, A, B, C) gives the transfer function and poles directly, exact interpolation of the data, cost O(M**3) with SVD; ideal for scattering and frequency response samples.
Structured linear solves for coefficients:
Cauchy-like displacement structure: unknown partial fraction coefficients solve C c = f where C_{ij} = 1/(z_i - p_j) (Cauchy matrix), displacement rank 1 (Z*C - C*P = 1*1**T), solved in O(n**2) by Gohberg-Kailath-Olshevsky (GKO) Gaussian elimination with partial pivoting or O(n log**2 n) by superfast methods; the Cauchy matrix is ill-conditioned for clustered nodes but the pivoted GKO solution is componentwise accurate for many totally positive cases.
Vandermonde-type solves by Bjorck-Pereyra: coefficients of the Newton-form or monomial-form partial fraction when numerator is expanded as sum c_k*prod_{j!=k}(z - z_j) cost O(n**2) with componentwise forward error bounded by (n*eps)*condition of the monotone-ordered system, exact accuracy for nodes ordered monotonically on the positive axis.
Fast inverse of a Cauchy matrix by Cauchy formula: (C**-1)_{ij} = a_i*b_j/(z_j - p_i)-form with a, b given by products prod(z_j - p_i)/prod(...) so the inverse is itself Cauchy-like and applying it costs O(n**2) or O(n log**2 n) with the fast multipole method; this is the algebraic form of the partial-fraction-to-numerator map.
Fast multipole evaluation of sum r_k/(z - p_k): the Rokhlin-Greengard method reduces the O(n*M) evaluation of the partial fraction at M points to O(n + M) with a tolerance-dependent constant ~ p**2 ops for p = log(1/tol) expansion terms; use for many poles (n above ~200) and for transient evaluation of inverse transforms.
Fast conversion between partial fraction and rational form: numerator of sum r_k/(z - p_k) over common denominator by the divide-and-conquer subproduct tree costs O(M(n) log n); conversion back (residues from numerator and denominator) is multipoint evaluation of N and D', also O(M(n) log n); constants about 5-10 times a single multiplication M(n) per level.
Interpolation at roots of unity for cyclotomic denominators: when D(z) = z**n - 1 the partial fraction coefficients of N/D are r_k = N(w**k)*w**k/n, which is the DFT of N coefficients, cost O(n log n) and unitarily stable; generalises to denominators z**n - c by scaling.
Displacement-rank approach to multivariate and matrix PF: matrix rational function (zI - A)**-1 = sum P_k/(z - lambda_k) has projectors P_k from the Schur form or from contour integrals; for non-normal A the residues P_k have norm equal to the eigenvalue condition number (up to 1e8 for Jordan-nearby), so decompose in the Schur basis block-wise.
Reduction without full factoring:
Hermite reduction: write N/D = d/dz(c/e) + a/b with b squarefree and e = gcd(D, D') using Euclid-type steps, no root finding; cost O(M(n) log n) with Mack's linear version or Horowitz-Ostrogradsky linear algebra, O(n**3) naive; deliverable is the rational part of the integral plus a squarefree remainder.
Horowitz-Ostrogradsky method: integral N/D = C/E + integral A/B where B = D/gcd(D,D'), E = gcd(D,D'), deg C < deg E, deg A < deg B; unknown coefficients solve a linear system of order deg D, O(n**3) in dense form, O(n**2) with structured solvers; coefficients stay rational so exact over Q; failure: coefficient swell about n*b bits.
Rothstein-Trager resultant: log part of integral A/B (B squarefree) is sum over roots c of R(t) = resultant_z(B, A - t*B') of c*log(gcd(B, A - c*B')), so the logarithm coefficients are the roots of the resultant of degree deg B; avoids factoring B over C and gives the smallest algebraic extension; cost O~(n**2) with subresultant PRS and modular methods.
Lazard-Rioboo-Trager improvement: obtain the gcds from the subresultant polynomial remainder sequence of B and A - t*B' directly, skipping the separate gcd computations; same output as Rothstein-Trager with 2 to 10 times less work for degree above 20.
Squarefree decomposition by Yun: g = gcd(D, D'), then iterate b_i = gcd of successive quotients, giving D = prod b_i**i with b_i squarefree and pairwise coprime in O(M(n) log n) operations over characteristic zero; in characteristic p additional p-th root steps are needed (diagnose by D' = 0).
Bronstein-Salvy and Trager splitting: factor the denominator only over its splitting field when necessary; compute integral with minimal algebraic extension, the number of algebraic constants equals the number of distinct roots of the Rothstein-Trager resultant, not n.
Partial fraction without splitting field (irreducible factor basis): decompose over Q into terms a(z)/q_i(z)**j with q_i irreducible over Q and deg a < deg q_i, computed by the Chinese remainder theorem and q-adic expansion with a cost O~(n) per factor; the output stays rational and is correct whenever the roots are not individually required.
Modular and p-adic lifting of partial fractions: compute the decomposition modulo a good prime p (squarefree denominator image), then Hensel lift coefficients quadratically to p**(2**k) until rational reconstruction recovers numerators; cost O(M(n) log n) per modular image, bit size of the result bounded by Hadamard-type bound; use when intermediate swell would otherwise dominate.
Rational reconstruction of coefficients: from c mod m with m > 2*N*D recover c = a/b by the half-gcd of (m, c), unique when abs(a) <= N and b <= D with 2*N*D < m; failure signalled by gcd(b, m) > 1 or size bound exceeded, then add a prime and use the CRT.
Chinese-remainder reconstruction of denominators with bad primes: primes dividing the resultant of D and D' or the leading coefficient give a wrong degree of squarefree factorisation and are discarded by checking degrees against the majority; probability a random 63-bit prime is bad is about n*b/2**63 so one check is enough.
Sparse and very high-degree rational functions:
Sparse rational function interpolation (Ben-Or-Tiwari, Zippel-style Newton-Hankel): recover sparse N and D from black-box evaluations along geometric progressions, 2T evaluations for T terms for the Hankel step plus a normalisation by fixing one coefficient; failure with cancellation of common factors needs a prior gcd step.
Thiele-Newton rational reconstruction for multivariate parametric PF: reconstruct dependence of coefficients on a parameter by Thiele in one variable and Newton in the rest (Cuyt-Lee), with total evaluations about (d_N + d_D + 1)*prod(degrees); used when parametric symbolic expansions are too large for expression swell.
Evaluation of huge partial fractions by the fast summation of residues: for n above 10**4, truncate the sum to the K poles nearest the evaluation region exactly and cover the far poles by a low-degree multipole expansion; error bound is (R_near/R_far)**p where p is the number of expansion terms.
Black-box rational function PF by modular images: evaluate the black-box at points mod p, reconstruct the PF denominators by the Euclidean algorithm in O(d**2) points, then lift; total cost O(d**2) black-box evaluations; limited by the degree bound d which must be known or doubled until the rational reconstruction stabilises.
Inverse Laplace and Z transforms:
Inverse Laplace via PF in floating point: f(t) = sum r_k e**(p_k t) is stable only if sum of abs(r_k) is comparable to abs(f); error is eps*sum abs(r_k*e**(p_k t)); for closely spaced poles r_k alternate in sign with size delta**-(m-1) and the sum cancels, so use cluster merging or a Talbot contour instead.
Talbot contour for inverse Laplace of rational F: f(t) = (1/(2*pi*i)) integral e**(s t)F(s) ds on s(theta) = (N/t)*(0.5017 theta*cot(0.6407 theta) - 0.6122 + 0.2645 i theta) with N-point trapezoid, error about 1e-(0.6*N) in exact arithmetic, needs working precision of about 0.6*N digits; cost N complex evaluations of F; no PF at all; fails when poles lie to the right of the contour (shift s0 first).
Weideman and Trefethen parameter choice for Talbot: with N points the optimal contour of cotangent form gives error O(e**(-1.358 N)) (parabolic variants e**(-1.05 N)), with practical N=16 to 32 giving 1e-10 to 1e-15 in double precision when F is analytic off the negative axis.
Zakian and Gaver-Stehfest inversion cautions: Gaver-Stehfest uses weights growing like 10**(0.75 N) so N digits of working precision are needed (N=14 gives 1e-5 accuracy in double precision and fails for oscillatory f); use only with multiprecision and for monotone, non-oscillating f.
Z-transform inverse by PF versus recursion: for a rational X(z) the sequence x_n = sum r_k p_k**n grows as the largest abs(p_k)**n; for n up to 10**6 the PF terms with abs(p_k) < 1 decay and can be dropped after n > log(eps)/log(rho), while an IIR recursion costs O(deg) per step and is stable only when poles are inside the unit disc.
Z-transform inverse by Cauchy FFT: x_n = (1/N) sum_k X(R*w**k)*(R*w**k)**n evaluated for n=0..N-1 as a DFT, error R**(-N) type aliasing; choose R slightly below the nearest pole modulus minus the radius of convergence margin so the aliasing is below 1e-12, no root finding at all.
Series and recurrence use of PF: coefficient of z**n in N/D by the linear recurrence of D, cost O(deg D) per term, or Bostan-Mori in O(M(d) log n) for a single far coefficient n (halving n by multiplying numerator and denominator by D(-z)); PF is useful only for asymptotics.
Asymptotic of coefficients by dominant poles: [z**n] f ~ sum over dominant poles p of Res * p**(-n-1) with relative error O((abs(p_dominant)/abs(p_next))**n); when two poles tie in modulus the sequence oscillates and the error estimate must use their combination.
Partial fraction in control and signal processing: sums of first and second order sections from conjugate pole pairs avoid complex arithmetic; parallel form of an IIR filter has noise gain lower than the direct form for narrowband poles but is badly scaled when residues are huge; prefer cascaded second-order sections for numerical stability.
Validated and certified computation:
Interval residue enclosure: compute r_k = N(z_k)/D'(z_k) with z_k replaced by a certified disc (from MPSolve or Krawczyk) and N, D' by Horner in interval arithmetic; the enclosure width is about 2*n*r_disc*max abs derivative of r over the disc, giving a rigorous but pessimistic bound (wrapping effect avoided by centred forms).
Krawczyk and interval Newton for denominator roots: K(X) = z0 - D(z0)/D'(z0) + (1 - D'(X)/D'(z0))*(X - z0); if K(X) is a subset of the interior of X a unique root exists; certified isolation of all simple roots with O(n) interval evaluations per disc, quadratic convergence of the enclosures.
Arb-style ball arithmetic for PF: represent each coefficient and pole by a midpoint-radius ball, propagate radii by first-order rules, increase precision until the final radius is below tolerance; the overhead is about 2 to 5 times floating point, and exactness issues (zero tests) are handled by the doubling of precision with an escape to exact arithmetic.
Descartes and Sturm isolation for real PF: Descartes rule (Vincent-Collins-Akritas, continued fractions) isolates real roots in O~(n**4 tau) bit operations (n degree, tau bit size) with tiny constants in practice, certified, and distinguishes poles that coincide numerically from those that merely cluster; choose over Sturm for sparse polynomials.
Residue bound a posteriori: f_hat(z) = sum r_hat_k/(z - p_hat_k) vs f(z) = N/D at 3 random points off the poles; relative residual above 1e3*eps*max abs terms flags failed decomposition; the residual on a circle of radius 2*max abs p is the stronger test because it controls the polynomial part.
Backward error of a numeric PF: a computed decomposition is backward stable if it is the exact PF of a rational function with numerator and denominator perturbed by less than c*n*eps relative; the residue map itself is not backward stable for clusters but its output reproduces f at sample points to eps*max abs terms, so test the function values, not the residues.
Rational Krylov and model reduction when the denominator is huge:
Rational Krylov pole selection (adaptive Druskin-Knizhnerman): build f(A)b by rational Krylov with poles chosen by the Zolotarev or greedy rule, convergence rate exp(-pi**2*m/(log(4*kappa))) for the Stieltjes class with m poles; the sum-over-poles form is the partial fraction of the approximation.
Zolotarev poles for the sign and inverse square root functions: poles and weights of the optimal rational approximant of sign(x) on [-b,-a] union [a,b] have closed form by Jacobi elliptic functions, error exp(-pi*K'(k')*m/(2*K(k')))-type decay with m the degree; the PF form 1/(x - p_k) is used to apply the matrix function by m shifted solves.
Pade approximation for large state-space (PVL, Arnoldi moment matching): the transfer function H(s) = c**T (sI - A)**-1 b is approximated by matching 2m moments with Lanczos in O(m*nnz(A)), poles are eigenvalues of a small tridiagonal matrix, residues from the first components of its eigenvectors; stability not guaranteed (spurious unstable poles), PRIMA restores passivity.
Balanced truncation as PF compressor: for a stable system with n poles balanced truncation keeps r poles with error <= 2*sum of discarded Hankel singular values, cost O(n**3) dense or O(n r**2) with low-rank ADI Gramians; the reduced model is then expanded into PF of order r.
Mittag-Leffler and meromorphic fallbacks:
Mittag-Leffler truncation error: for meromorphic f with poles p_k, the truncated sum over abs(p_k) < R leaves a remainder bounded by max over circle R of abs(f) times (a/R) type factors; convergence is algebraic in the number of poles for tan or cot (error O(1/K) of the tail), so apply Euler or Richardson summation to the tail or use the Wynn epsilon.
Cot and tan sums by Eisenstein-type acceleration: sum_{k} 1/(z - k) = pi*cot(pi z) removes the infinite pole sum exactly, then the remaining finite correction to a pole-rich meromorphic function is a rapidly convergent series; use whenever poles form arithmetic progressions.
Epsilon algorithm on partial sums of a pole expansion: the Wynn epsilon table applied to a slowly convergent Mittag-Leffler series with algebraic tail gives accuracy gain of 8 to 12 digits from 20 terms for sums like sum 1/k**2, cost O(K**2), diagnostic is agreement of two adjacent diagonals.
Sinc and rational interpolation for functions with branch cuts: when f has a cut instead of poles, a partial fraction with poles on a conformal pile-up along the cut (Newman-type, root-exponential rate exp(-c*sqrt(n))) approximates f; the AAA poles reveal the branch cut and give the model of the discontinuity.
Cauchy integral for the jump across the cut: replace the missing pole sum by f(z) = (1/(2*pi*i)) integral over the cut of jump(t)/(t - z) dt, discretised by Gauss-Legendre on the cut with a log-weighted rule near the endpoints; error exponential in the number of nodes while z stays distance above 0.1 times the cut length from the cut.
Polynomial-part, scaling and precision control:
Polynomial part by one division: for deg N >= deg D the quotient comes from synthetic division with relative error n*eps*cond; when D has huge leading-coefficient disparity, scale z -> s*z with s = geometric mean of root moduli (from the Newton polygon) before dividing so the quotient coefficients are of similar size.
Variable scaling and balancing: replace D(z) by D(s*z)/s**n with s chosen so max abs coefficient ratios are within 1e4; roots then stay within a ring of modulus 0.1 to 10 and Horner evaluation has no overflow; undo the scaling on the residues by r_k -> s**0 invariance (residues scale linearly in s).
Evaluation of D and D' by compensated Horner: error bound |D_hat - D| <= u*|D| + gamma_{2n}**2*cond(D,z) with u = eps/2 and gamma_k = k*u/(1 - k*u), i.e. results as accurate as double-double evaluation at about 3 times the cost of plain Horner (Graillat-Langlois-Louvet); essential for residues near clusters.
Precision doubling rule: if the final residue must have t correct digits and the cluster conditioning is kappa then work with t + log10(kappa) + 3 digits; kappa estimated from pole separation as prod over cluster neighbours of (R/delta) and verified by repeating the computation at 1.5 times the precision and comparing.
Estrin evaluation for parallel PF numerators: pairs of coefficients combined with z, z**2, z**4 reduce critical path from n to log2 n multiplications for vectorised evaluation of N at many poles with the same FMA count; error bound slightly larger by factor log2 n.
Partial fractions over finite fields and rings in modular fallback:
Distinct-degree factorisation in PF over GF(p): compute x**(p**i) mod D by repeated Frobenius (modular composition, cost M(n) per power with Kedlaya-Umans or Brent-Kung in O(n**1.69) matrix steps); gcd(x**(p**i) - x, D) splits off all irreducible factors of degree i, giving a denominator factorisation without finding roots.
Equal-degree splitting for PF over GF(q) (Cantor-Zassenhaus): pick random a, compute gcd(a**((q**d - 1)/2) - 1, D) for odd q, success probability at least 1/2 per trial (spot check on x**3 - x over GF(7): nontrivial splits of degree 1 and 2 found within 20 trials), expected cost O(M(n) log q) per split.
Lifting PF from GF(p) to Z by Hensel with quadratic lift: given D = f*g mod p with gcd(f,g) = 1 and s*f + t*g = 1, the lifted pair satisfies D = f_k*g_k mod p**(2**k) after k steps each costing O(M(n)) multiplications of size 2**k*log p bits; the numerator coefficients of the PF lift the same way.
Hasse-Weil or char-p squarefree anomalies: if D' = 0 mod p the polynomial is a p-th power; use the p-th root and recurse; ignoring this makes Yun's method loop; diagnose by degree of gcd(D, D') equal to deg D.
Multi-dimensional and parametric fallbacks:
Multivariate PF by successive univariate PF with a linear change of variables: for N(x,y)/D(x,y) expand in x with coefficients rational in y, then in y; cost grows with the product of degrees, expression swell controlled by evaluating at random y and interpolating the y-dependence (Newton or Thiele) from deg_y + 1 samples.
Leinartas decomposition for multivariate rational functions: write a rational function as a sum of terms whose denominators have algebraically independent factors (no common zeros, Nullstellensatz certificate by Groebner basis); gives a canonical multivariate partial fraction; Groebner cost can be doubly exponential in worst case but is mild for sparse denominators.
Parametric PF with symbolic poles: when the poles are algebraic functions of a parameter, compute the expansion at sample parameter values numerically and track poles by continuation (predictor-corrector with step control on abs(D'(z))), detect pole collisions as zeros of the discriminant in the parameter.
Homotopy continuation for denominators of multivariate systems: when the denominator zeros in two variables are required (poles of N/D(x,y)), solve D = 0 along a path with the Bezout-bound number of paths; used in analytic combinatorics (ACSV) to find critical points when exact resultants are too large.
Resultant-based elimination for 2D PF: eliminating y from D(x,y) and its derivative gives the discriminant locus of x where poles collide; its degree is about 2*deg_x*deg_y, computed by evaluation and interpolation in O~(d**3) or by subresultant methods.
Numerical stability of integration and special uses:
Integration of N/D without factoring D: compute integral by contour or by Gauss-Legendre when poles are far from the real interval (error ~ rho**-2n for Bernstein ellipse parameter rho set by the nearest pole); on intervals with a nearby pole use the double-exponential rule or split at the pole real part and map by a Moebius transformation.
Principal value integrals of rational functions: PV integral over R of N/D with simple poles on the real axis equals pi*i*sum of residues on the axis plus 2*pi*i*sum of residues in the upper half plane; numerically accurate when residues are found by Cauchy trapezoid on small circles that do not enclose the other poles.
Definite integrals of rational functions over R by residues: for deg D >= deg N + 2 and no real poles integral = 2*pi*i*sum of upper half plane residues; use argument principle counts to confirm the number of upper-plane poles before trusting numerically found poles near the real axis (imaginary part below 1e-8 requires multiprecision or exact squarefree test).
Stability of residues near the imaginary axis: for Laplace inversion a pole with real part within sqrt(eps) of zero is numerically unstable in sign classification; validate by interval enclosure, then treat as marginal (sustained oscillation) rather than as decaying or growing.
Numerical Heaviside for matrices: residues of (zI - A)**-1 are spectral projectors P_k = prod_{j!=k}(A - lambda_j I)/(lambda_k - lambda_j), which lose accuracy for non-normal A; use the Riesz projector by contour integral P_k = (1/(2*pi*i)) integral (zI - A)**-1 dz with N-point trapezoid (error exponential in N) or the Schur-Parlett algorithm with block reordering.
Fourier-Pade and rational Chebyshev tools:
Fourier-Pade (Clenshaw-Lord) approximation: rational trigonometric analogues of Pade for periodic functions, same Toeplitz structure, converge geometrically where the Fourier series has algebraic convergence, used to resolve Gibbs oscillation and to find poles of periodic meromorphic data.
Chebyshev-Pade via Clenshaw-Lord: [L/M] with Chebyshev basis solving a Toeplitz-plus-Hankel system, O(M**2) with Levinson-type recursion; more uniform error than Taylor Pade and no bad behaviour near interval endpoints for functions analytic in an ellipse.
CF (Caratheodory-Fejer) near-best rational approximation: singular values of a Hankel matrix of Chebyshev (or Laurent) coefficients give the error of the best rational approximant to within a factor that is often 1+1e-3, so the near-minimax PF poles are the poles of the CF approximant with cost O(n**3) for the SVD.
Remez algorithm for rational minimax: iterate over reference sets with linear solves for numerator and denominator coefficients, converges quadratically near the solution; fragile when the denominator vanishes near the interval (defect), AAA-Lawson is the more robust starter.
Best rational approximation of exp and sign (Newman, Zolotarev, Cauchy-contour): degree n rational approximations of abs(x) on [-1, 1] converge as exp(-pi*sqrt(n)) versus 1/n for polynomials; their pole structure (clustered geometrically toward the origin) is the model for PF representations of functions with a kink.
Exponential-sum and sum-of-poles fits:
Prony and matrix pencil for exponentials of f(t) = sum c_k*e**(s_k t): form Hankel matrix of samples, its rank gives the number of terms, eigenvalues of the pencil give e**(s_k dt), then linear least squares for c_k; noise limits recoverable terms to those with abs(c_k) above about noise*kappa (kappa = 1e3 to 1e8 depending on separation); cost O(M**3) for SVD of M by M Hankel matrix.
Sum-of-exponentials for kernels (Beylkin-Monzon): approximate a function by sum c_k*e**(-s_k t) with tolerance eps using a number of terms O(log(1/eps)*log(range)); the Laplace transform of the result is a partial fraction with simple real poles, an alternative to Mittag-Leffler series for completely monotone kernels.
ESPRIT and subspace pole estimation: shift invariance of the signal subspace of the Hankel matrix gives poles without searching; requires about 2K+1 samples for K poles, covariance noise sets resolution of order 1/(SNR**(1/2)*N**1.5) in normalised frequency (Cramer-Rao scale).
Cadzow denoising of pole data: alternating projections between rank-K Hankel matrices (SVD truncation) and Hankel structure (anti-diagonal averaging) converge linearly to a structured low rank approximation; run 5 to 20 iterations before extracting poles from noisy data.
Eigenvalue-based decomposition of linear recurrences:
Linear recurrence solution by matrix power: x_{n} from companion matrix power C**n computed by repeated squaring in O(d**3 log n) or Bostan-Mori in O(M(d) log n) with no eigenvalues; numerically stable when poles are inside the unit disc, unstable for poles outside beyond growth eps*rho**n.
Berlekamp-Massey for finding the recurrence from data: from 2d terms of a sequence over a field recover the minimal linear recurrence in O(d**2) (over Q with rational reconstruction or mod p), the characteristic polynomial then gives the PF denominator; floating point version is unstable and should be replaced by Hankel SVD.
Jordan-block sensitivity in repeated-pole systems: a pole of order m corresponds to a Jordan block with eigenvalue sensitivity eps**(1/m); the PF terms 1/(z - p)**j with j up to m are tested for presence by the rank of the Hankel matrix of Laurent coefficients, rank deficiency measured by the gap between singular values.
Diagnostics and comparison:
Two-method comparison for PF: compute residues by (a) cover-up with compensated Horner and (b) Cauchy trapezoid and require agreement to 1e-8 relative on all residues larger than 1e-6*max; disagreement identifies clusters; agreement of both with moments sum r_k z_k**p is the accepted certificate.
Failure case table for PF fallbacks: Aberth with multiple roots -> linear convergence; Jenkins-Traub with degree above 100 -> deflation error; companion QR with unbalanced coefficients -> loss of 1e-6 relative; AAA with noise -> spurious poles of small residue; Talbot with poles right of contour -> blow-up; Stehfest in double precision -> 1e-5 floor; Cauchy trapezoid with small N and near pole -> aliasing floor (rho/d)**N.
Cost-order summary for PF fallbacks at degree n: Aberth O(n**2) per sweep and O(n**2 log) total, fast structured QR O(n**2), dense companion QR O(n**3), FMM evaluation O(n), contour trapezoid O(N*n) for N nodes, GKO Cauchy solve O(n**2), superfast Cauchy O(n log**2 n), Hermite reduction O(M(n) log n), Rothstein-Trager resultant O~(n**2).
Selection table for clustered poles by multiplicity m and relative gap delta: m=1 and delta above 1e-2 -> Aberth plus cover-up; m=1 and delta between 1e-6 and 1e-2 -> multiprecision Aberth or contour residues; clusters of size 2 to 6 with delta below 1e-4 -> merge to a higher-order pole by Zeng; delta below 1e-10 -> exact squarefree reduction.
Truncation error of PF by dominant poles: if only the K poles with abs(p_k) < R are retained, the error at z with abs(z) > R is bounded by sum of abs(r_k)/(abs(z) - abs(p_k)) over the dropped poles, controlled by a Cauchy bound; check by comparing with the contour value of f at abs(z) = 1.5*R.
Test-problem checks for PF software: Wilkinson product with roots 1..20, the 20-th roots of unity (residues r_k = w**k/20 exactly), clustered roots 1 + k*1e-3 for k=0..4, a degree 1000 Chebyshev denominator, and 1/(z**n - 1) with n = 2**10; report relative residual at 10 random points and the sum-check.
Higher-level reformulations of PF:
Resolvent form: replace N/D by c**T (zI - C)**-1 b with companion or controllable canonical C so that PF becomes an eigen-decomposition; conditioning of the eigenvector matrix (cond V) is the amplification, so use Schur form for non-normal systems.
Hankel singular value test of pole count: number of poles of a stable rational function equals the rank of the Hankel operator of its impulse response, finite precision rank decided by singular value drop below 1e-10 times sigma_1; use to choose the degree before running AAA or Prony.
Structured low-rank (Loewner) test of degree: the rank of the Loewner matrix of M samples is the McMillan degree for M above 2*degree, with singular value drop of 8 to 14 orders of magnitude for exact data; replaces the guess of denominator degree needed by Pade and Thiele.
Series reversion for roots of near-unit-circle denominators: if D(z) = z**n - epsilon*h(z) with small epsilon, roots are z_k = w**k*(epsilon*h)**(1/n)-expansion by Lagrange inversion; first order correction accurate to epsilon**2 and exposes the pole splitting pattern without any iteration.
Perturbation expansion of PF residues: for D_eps = D + eps*E, r_k(eps) = r_k + eps*(r_k*E'(z_k) - N'(z_k)*E(z_k)/D'(z_k))/D'(z_k)+..., providing first-order sensitivity to coefficient errors, usable as a condition estimate for each residue at cost O(n) per pole.
Fast and structured summation of residues with the transposition principle: the map r -> numerator coefficients is the transpose of multipoint evaluation, so it inherits O(M(n) log n) cost and its algorithm is obtained by transposing the evaluation circuit (Bostan-Lecerf-Schost); numerically it is stable for the same node sets as evaluation.
Additional high-performance variants and thresholds:
Ehrlich-Aberth with Gauss-Seidel update: using the freshly updated z_j in the pole sum for j<k speeds convergence by a factor about 1.2 to 1.5 in sweeps with the same per-sweep cost, with cubic order retained (MPSolve default); parallel Jacobi form is preferred on GPUs.
Aberth on GPU or SIMD: the O(n**2) pole sum is a dense reduction, vectorisable with throughput near peak flops; for n = 10**4 one sweep is 1e8 complex operations, about 10 ms on a GPU; switch to FMM summation when n exceeds ~5e4.
Root-neighbourhood Newton polish in extended precision: after double-precision roots, one Newton step in double-double on the original D recovers root accuracy to 1e-30 for simple roots with condition below 1e14 (quadratic convergence from 1e-16 error gives 1e-32).
Eigenvalue refinement by inverse iteration for the companion form: when the QR roots have error above target, an inverse-iteration or Rayleigh quotient step on the companion matrix with extended precision residual corrects eigenvalues with cubic convergence for normal-ish cases.
Bini-Fiorentino Newton-Aberth with Gershgorin discs and cluster compression: roots with overlapping discs are flagged as clusters and solved at higher precision only for those, so total cost follows the sum over clusters of (cluster size)*precision cost, not n*max precision.
Sasaki-Terui and Sylvester-based tests for multiple roots: nonzero entries of the subresultant sequence of (D, D') of index below m-1 indicate gcd of degree m-1; numerical use requires scaled subresultants and singular value gaps, exact use over Q is trivial and cheap (subresultant PRS).
Gao and Zeng-type approximate factorisation of D: for a nearby polynomial with a repeated or clustered root structure find the nearest polynomial with that structure by Gauss-Newton on (u_j, m_j) pairs, residual sqrt(sum of squares) reported as the backward error and used to accept the clustering when below the data uncertainty.
Structured pseudozeros: pseudozero set of D with coefficient perturbation tolerance delta is the set {z : abs(D(z)) <= delta*sum abs(a_j z**j)}; clusters are merged when pseudozero sets overlap, diagnosing which poles are numerically indistinguishable and so should be merged in the PF.
Choosing between PF and direct evaluation: evaluation of N/D at a point costs 2n flops, PF evaluation costs 4n; PF pays off only for the repeated operations of inversion, integration and many time points (above about 10 evaluations per pole), so use direct rational evaluation for single-shot values.
Rational reconstruction from a power series in floating point (Pade with error-controlled degree): choose [L/M] by increasing M until the next-order error indicator abs(c_{L+M+1} - predicted) is below tol, using the Toeplitz condition and Froissart cleanup; cost O(M**3) with SVD.
Hermite-Pade and simultaneous PF: approximate several functions with the same denominator (type I/II Hermite-Pade) so that algebraic or log-containing integrals reduce to PF in the common denominator; construction by block Toeplitz linear system, cost O(M**3) with structure O(M**2).
Parallel reductions and tree-form evaluation of the PF sum: sum r_k/(z - p_k) added pairwise has error O(log n * eps * sum abs terms) versus O(n*eps) sequentially, and adding in order of increasing magnitude further reduces it; compensated summation (Neumaier) brings it to eps*abs(sum) plus a tiny term.
Large-degree numerators by product trees: expand N = sum r_k*prod_{j!=k}(z - p_j) by the subproduct tree and the fast sum of fractions in O(M(n) log n), 1e5 poles in seconds with FFT multiplication, error in coefficients grows like the polynomial coefficient growth (use complex FFT in double with scaling to avoid 1e16 dynamic range) .
Inverse Laplace of delay or non-rational factors: if F(s) = e**(-s T)*N/D the PF applies to the rational factor and the inverse is the delayed sum, step pieces handled for t above T only; for exponential-polynomial numerators mixing e**(-sT) in the denominator use the Talbot contour with the whole F.
Residue check by argument principle at pole discs: for each pole disc the integral of f over its boundary divided by 2*pi*i equals the residue and the integral of f*(z - p) the first-order moment; agreement with N/D' to 1e-10 certifies the pole location to the same relative accuracy in the disc radius.
Rational Gauss and Szego-type quadrature when the partial fraction is the integrand: for integrals of sum r_k/(z - p_k) against a weight use quadrature exact for rational functions with prescribed poles (rational Gauss), with nodes from eigenvalues of a rational Lanczos matrix; error zero for all functions in the span of 2n basis functions.
Diagnostic of ill-posed PF on numerically given data: if the nearest polynomial of degree n-1 to D has coefficient perturbation below the data accuracy then the true degree is lower; compute the singular values of the Sylvester matrix of (N, D) to decide whether N and D share a numerical common factor before decomposing.
Sparse Cauchy solves by iterative refinement: the Cauchy system with preconditioner from a Fourier-based circulant approximation (displacement structure preconditioning) converges in O(log(1/tol)) PCG steps when the poles form quasi-uniform sets, each step O(n log n) by FFT.
Continuation in the pole set for homotopy PF: deform denominators D_t = (1-t)*D_0 + t*D with D_0 = z**n - 1 (known PF), track residues by solving the ODE dr/dt from implicit differentiation, step size controlled by the pole separation; failure when poles cross (detected by a vanishing Jacobian determinant).
