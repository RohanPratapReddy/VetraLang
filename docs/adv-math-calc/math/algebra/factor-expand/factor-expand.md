Scope: Exhaustive catalog of polynomial and algebraic manipulation (factoring and expanding): binomial/multinomial theorems and coefficient tables, Pascal/Vandermonde/hockey-stick identities, classical identities (difference of squares, sums and differences of n-th powers, Sophie Germain, Lagrange/Brahmagupta/Euler four-square products, a**3 + b**3 + c**3 - 3abc), Newton-Girard identities, Vieta, symmetric-function bases and Schur functions, discriminants and resultants, Schur/Muirhead/AM-GM, Horner/Euclidean division, polynomial GCD & square-free decomposition (Yun), factorization techniques and irreducibility criteria (Gauss, Eisenstein, Perron, Cohn, Capelli, Dumas, reduction mod p, Kronecker, Hensel lifting), factorization over C, R, Q (Eisenstein), Z (Zassenhaus/LLL/van Hoeij), Z[i], Z[omega] and F_q (Berlekamp, distinct-degree, Cantor-Zassenhaus), cyclotomic polynomials Phi_n (n <= 30) and x**n - 1 = prod Phi_d, special families (Chebyshev, Dickson, Fibonacci, Lucas, cubic/quartic resolvents), trigonometric, hyperbolic and exponential expansions (multiple-angle, product-to-sum, power reduction, half-angle, De Moivre/Euler), infinite products (sine/cosine/Gamma/zeta/q-series, Jacobi triple product), logarithm and exponent laws, radical denesting and rationalization, complex-number expansions, commutator/BCH/Zassenhaus/q-binomial and operator expansions, free-algebra/shuffle/Lie expansions, Karatsuba/Toom/FFT/NTT/Schonhage-Strassen multiplication and evaluation/interpolation, multivariate Groebner bases, ideals and primary decomposition, generating-function and Lagrange-inversion expansions, integer factoring (trial division, Fermat, Pollard rho and p-1, ECM, quadratic sieve, NFS, smooth numbers), canonical forms, identity testing, Pade approximants and numerical stability of expanded forms.

Distributive & FOIL Expansion: (sum a_i)*(sum b_j) = sum_(i,j) a_i*b_j
Binomial Theorem: (x + y)**n = sum_(k=0..n) C(n, k) * x**(n-k) * y**k (generalizes to negative/fractional n via C(alpha, k))
Multinomial Theorem: (x_1 + ... + x_m)**n = sum_(k_1+...+k_m=n) (n! / (k_1!*...*k_m!)) * prod x_i**(k_i)
Polynomial Remainder & Factor Theorem: P(x) mod (x - a) = P(a); (x - a) | P(x) <=> P(a) = 0
Euclidean Polynomial Division: A(x) = Q(x)*B(x) + R(x) with deg(R) < deg(B) over field K
Unique Factorization Domain (UFD): K[x] and Z[x] factor uniquely into irreducibles up to units
Eisenstein's Irreducibility Criterion: prime p divides a_0..a_(n-1), p nmid a_n, p**2 nmid a_0 => P(x) irreducible in Q[x]
Factorization over C vs R: C[x] splits into linear factors (x - r_i); R[x] splits into linear + irreducible quadratics (x**2 + p*x + q, p**2 < 4*q)
Yun's Square-Free Factorization: P = prod_(k>=1) P_k**k via repeated gcd(P, P') in characteristic 0
Newton's Identities (Symmetric Polynomials): k*e_k = sum_(i=1..k) (-1)**(i-1) * e_(k-i) * p_i linking elementary e_k and power sums p_i


Factor & Expand Table:

| expression / polynomial form | expanded or factored identity |
|---|---|
| **Classical Identities & Factorizations** | |
| Difference of squares a**2 - b**2 | (a - b) * (a + b) |
| Sum & difference of cubes a**3 +- b**3 | (a +- b) * (a**2 -+ a*b + b**2) |
| Difference of n-th powers x**n - a**n | (x - a) * sum_(k=0..n-1) x**(n-1-k) * a**k |
| Odd sum of n-th powers x**n + a**n (n odd) | (x + a) * sum_(k=0..n-1) (-1)**k * x**(n-1-k) * a**k |
| Sophie Germain identity a**4 + 4*b**4 | (a**2 + 2*a*b + 2*b**2) * (a**2 - 2*a*b + 2*b**2) |
| Perfect square & cube trinomial/quadrinomial | (a +- b)**2 = a**2 +- 2*a*b + b**2; (a +- b)**3 = a**3 +- 3*a**2*b + 3*a*b**2 +- b**3 |
| Completing the square a*x**2 + b*x + c | a * (x + b/(2*a))**2 + (c - b**2/(4*a)) |
| Sum of three cubes identity | a**3 + b**3 + c**3 - 3*a*b*c = (a+b+c)*(a**2 + b**2 + c**2 - a*b - b*c - c*a) |
| Brahmagupta-Fibonacci two-square identity | (a**2 + b**2)*(c**2 + d**2) = (a*c - b*d)**2 + (a*d + b*c)**2 |
| **Cyclotomic, Symmetric & Radical Forms** | |
| Cyclotomic factorization x**n - 1 | prod_(d \| n) Phi_d(x) (Phi_p(x) = 1 + x + ... + x**(p-1) for prime p) |
| Quartic x**4 + 1 (irreducible over Q) over R | (x**2 - sqrt(2)*x + 1) * (x**2 + sqrt(2)*x + 1) |
| Vandermonde determinant det(x_i**(j-1)) | prod_(1 <= i < j <= n) (x_j - x_i) |
| Radical denesting sqrt(a +- sqrt(b)) | sqrt((a + sqrt(a**2 - b))/2) +- sqrt((a - sqrt(a**2 - b))/2) (when a**2 - b is square) |
| Rationalizing cube-root denominator 1/(a**(1/3) - b**(1/3)) | (a**(2/3) + a**(1/3)*b**(1/3) + b**(2/3)) / (a - b) |
| **Evaluation & Basis Conversion** | |
| Horner's evaluation scheme | a_0 + x*(a_1 + x*(a_2 + ... + x*a_n)) (n mults, n adds) |
| Taylor shift P(x + c) | sum_(k=0..n) (P**(k)(c) / k!) * x**k (fast O(n log n) via convolution) |

==================== MULTIVARIATE GROEBNER BASES, LLL FACTORING, FAST FFT POLYNOMIAL ARITHMETIC & PADE ====================

Advanced Symbolic & Algebraic Theorems:

Hilbert's Basis Theorem: every ideal in K[x_1, ..., x_n] is finitely generated (Groebner basis exists for any monomial order)
Buchberger's Criterion: G is a Groebner basis <=> all S-polynomials S(g_i, g_j) reduce to 0 modulo G
Hilbert's Nullstellensatz: f vanishes on V(I) in C**n <=> f**r in I; V(I) = empty <=> 1 in I (Groebner basis = {1})
Cantor-Zassenhaus & Berlekamp (F_p[x]): factor degree-n polynomial over finite field F_p in probabilistic polynomial time
Zassenhaus / LLL Factoring in Z[x]: factor mod p, Hensel-lift to p**k, recombine factors via LLL lattice reduction (polynomial time)

Advanced Factor & Expand Table:

| advanced algebraic structure / algorithm | complexity / canonical form |
|---|---|
| Karatsuba polynomial multiplication | O(n**1.585) divide-and-conquer splitting A = A_0 + A_1*x**m |
| FFT / NTT polynomial multiplication | O(n log n) via evaluation at roots of unity + pointwise product + IFFT |
| Sparse multivariate interpolation (Ben-Or/Tiwari) | reconstruct t-term sparse polynomial from 2*t evaluations |
| Pade [L/M] rational approximant P_L(x)/Q_M(x) | matches the Taylor series of f(x) through x**(L+M) (error O(x**(L+M+1))) |
| Partial fraction expansion P(x)/Q(x) | canonical sum over irreducible factors of Q(x) (links to partial-fractions.md) |
| Subresultant PRS (Euclidean GCD without coefficient swell) | avoids rational explosion in Z[x] GCD via pseudo-division |

==================== BINOMIAL, MULTINOMIAL, CLASSICAL IDENTITIES, SYMMETRIC FUNCTIONS, VIETA & DISCRIMINANTS ====================

Pascal's Rule: C(n, k) = C(n-1, k-1) + C(n-1, k) (n >= 1, integer k); C(n, 0) = C(n, n) = 1
Binomial Symmetry & Absorption: C(n, k) = C(n, n-k); k*C(n, k) = n*C(n-1, k-1); C(n, k)*C(k, j) = C(n, j)*C(n-j, k-j)
Binomial Sum Identities: sum_(k=0..n) C(n, k) = 2**n; sum_(k=0..n) (-1)**k * C(n, k) = 0 (n >= 1); sum_(k=0..n) k*C(n, k) = n*2**(n-1)
Vandermonde's Identity: sum_(k=0..r) C(m, k)*C(n, r-k) = C(m+n, r) (m, n, r nonnegative integers; also valid for real m, n with integer r >= 0)
Hockey-Stick (Upper Summation) Identity: sum_(j=r..n) C(j, r) = C(n+1, r+1); parallel summation sum_(k=0..n) C(m+k, k) = C(m+n+1, n)
Generalized Binomial Coefficient: C(alpha, k) = alpha*(alpha-1)*...*(alpha-k+1)/k! for any complex alpha and integer k >= 0; C(-n, k) = (-1)**k * C(n+k-1, k)
Newton's Binomial Series: (1 + x)**alpha = sum_(k=0..inf) C(alpha, k) * x**k for abs(x) < 1 (any complex alpha); terminates iff alpha is a nonnegative integer
Lucas' Theorem: C(n, k) = prod_i C(n_i, k_i) (mod p), where n_i, k_i are the base-p digits of n and k (p prime)
Kummer's Theorem: the exponent of the prime p in C(m+n, m) equals the number of carries when adding m and n in base p
Frobenius (Freshman's Dream): (a + b)**p = a**p + b**p in any commutative ring of prime characteristic p; hence (a + b)**(p**k) = a**(p**k) + b**(p**k)
Binomial Theorem for Commuting Elements: (A + B)**n = sum_(k=0..n) C(n, k) * A**(n-k) * B**k whenever A*B = B*A (ring elements, matrices, operators); false in general if A*B != B*A
Multinomial Coefficient & Term Count: C(n; k_1, ..., k_m) = n!/(k_1! * ... * k_m!); (x_1 + ... + x_m)**n has C(n+m-1, m-1) distinct monomials; the multinomial coefficients of order n sum to m**n
Leibniz General Product Rule: (f*g)**(n) = sum_(k=0..n) C(n, k) * f**(k) * g**(n-k) (derivatives of order k; same shape as the binomial theorem)
Fundamental Theorem of Symmetric Polynomials: every symmetric polynomial in K[x_1..x_n] is uniquely a polynomial in the elementary symmetric polynomials e_1..e_n
Vieta's Formulas (General): for a_n*x**n + ... + a_0 with roots r_1..r_n, e_k(r) = (-1)**k * a_(n-k)/a_n for k = 1..n
Discriminant via Roots: Disc(f) = a_n**(2n-2) * prod_(i<j) (r_i - r_j)**2 = (-1)**(n*(n-1)/2) * Res(f, f')/a_n; Disc(f) = 0 iff f has a repeated root
Resultant via Roots: Res(f, g) = a_n**m * b_m**n * prod_(i,j) (alpha_i - beta_j) = a_n**m * prod_i g(alpha_i), f of degree n with roots alpha_i, g of degree m with roots beta_j; Res(f, g) = 0 iff f and g share a root (or both leading coefficients vanish)
Sylvester Matrix: Res(f, g) = det of the (n+m) x (n+m) matrix whose first m rows are shifted copies of the coefficients of f and last n rows shifted copies of those of g
Lagrange Identity: (sum a_i**2)*(sum b_i**2) - (sum a_i*b_i)**2 = sum_(i<j) (a_i*b_j - a_j*b_i)**2 >= 0 (real a_i, b_i); gives Cauchy-Schwarz
Euler Zero-Sum Rule: if a + b + c = 0 then a**3 + b**3 + c**3 = 3*a*b*c and a**5 + b**5 + c**5 = -5*a*b*c*(a*b + b*c + c*a)
Gauss Lemma (Content): the product of two primitive polynomials in Z[x] is primitive; content(f*g) = content(f)*content(g); a primitive f in Z[x] is irreducible in Z[x] iff it is irreducible in Q[x]

Binomial & Multinomial Expansion Table:

| expression | expanded identity |
|---|---|
| **Binomial expansions (a + b)**n for n = 2..10** | |
| (a + b)**2 | a**2 + 2*a*b + b**2 |
| (a + b)**3 | a**3 + 3*a**2*b + 3*a*b**2 + b**3 |
| (a + b)**4 | a**4 + 4*a**3*b + 6*a**2*b**2 + 4*a*b**3 + b**4 |
| (a + b)**5 | a**5 + 5*a**4*b + 10*a**3*b**2 + 10*a**2*b**3 + 5*a*b**4 + b**5 |
| (a + b)**6 | a**6 + 6*a**5*b + 15*a**4*b**2 + 20*a**3*b**3 + 15*a**2*b**4 + 6*a*b**5 + b**6 |
| (a + b)**7 | a**7 + 7*a**6*b + 21*a**5*b**2 + 35*a**4*b**3 + 35*a**3*b**4 + 21*a**2*b**5 + 7*a*b**6 + b**7 |
| (a + b)**8 | a**8 + 8*a**7*b + 28*a**6*b**2 + 56*a**5*b**3 + 70*a**4*b**4 + 56*a**3*b**5 + 28*a**2*b**6 + 8*a*b**7 + b**8 |
| (a + b)**9 | a**9 + 9*a**8*b + 36*a**7*b**2 + 84*a**6*b**3 + 126*a**5*b**4 + 126*a**4*b**5 + 84*a**3*b**6 + 36*a**2*b**7 + 9*a*b**8 + b**9 |
| (a + b)**10 | a**10 + 10*a**9*b + 45*a**8*b**2 + 120*a**7*b**3 + 210*a**6*b**4 + 252*a**5*b**5 + 210*a**4*b**6 + 120*a**3*b**7 + 45*a**2*b**8 + 10*a*b**9 + b**10 |
| **Pascal rows, central binomials and Catalan numbers** | |
| Pascal row n = 0, C(0, k) k=0..0 | 1 |
| Pascal row n = 1, C(1, k) k=0..1 | 1, 1 |
| Pascal row n = 2, C(2, k) k=0..2 | 1, 2, 1 |
| Pascal row n = 3, C(3, k) k=0..3 | 1, 3, 3, 1 |
| Pascal row n = 4, C(4, k) k=0..4 | 1, 4, 6, 4, 1 |
| Pascal row n = 5, C(5, k) k=0..5 | 1, 5, 10, 10, 5, 1 |
| Pascal row n = 6, C(6, k) k=0..6 | 1, 6, 15, 20, 15, 6, 1 |
| Pascal row n = 7, C(7, k) k=0..7 | 1, 7, 21, 35, 35, 21, 7, 1 |
| Pascal row n = 8, C(8, k) k=0..8 | 1, 8, 28, 56, 70, 56, 28, 8, 1 |
| Pascal row n = 9, C(9, k) k=0..9 | 1, 9, 36, 84, 126, 126, 84, 36, 9, 1 |
| Pascal row n = 10, C(10, k) k=0..10 | 1, 10, 45, 120, 210, 252, 210, 120, 45, 10, 1 |
| Pascal row n = 11, C(11, k) k=0..11 | 1, 11, 55, 165, 330, 462, 462, 330, 165, 55, 11, 1 |
| Pascal row n = 12, C(12, k) k=0..12 | 1, 12, 66, 220, 495, 792, 924, 792, 495, 220, 66, 12, 1 |
| Pascal row n = 13, C(13, k) k=0..13 | 1, 13, 78, 286, 715, 1287, 1716, 1716, 1287, 715, 286, 78, 13, 1 |
| Pascal row n = 14, C(14, k) k=0..14 | 1, 14, 91, 364, 1001, 2002, 3003, 3432, 3003, 2002, 1001, 364, 91, 14, 1 |
| Pascal row n = 15, C(15, k) k=0..15 | 1, 15, 105, 455, 1365, 3003, 5005, 6435, 6435, 5005, 3003, 1365, 455, 105, 15, 1 |
| Pascal row n = 16, C(16, k) k=0..16 | 1, 16, 120, 560, 1820, 4368, 8008, 11440, 12870, 11440, 8008, 4368, 1820, 560, 120, 16, 1 |
| Pascal row n = 17, C(17, k) k=0..17 | 1, 17, 136, 680, 2380, 6188, 12376, 19448, 24310, 24310, 19448, 12376, 6188, 2380, 680, 136, 17, 1 |
| Pascal row n = 18, C(18, k) k=0..18 | 1, 18, 153, 816, 3060, 8568, 18564, 31824, 43758, 48620, 43758, 31824, 18564, 8568, 3060, 816, 153, 18, 1 |
| Pascal row n = 19, C(19, k) k=0..19 | 1, 19, 171, 969, 3876, 11628, 27132, 50388, 75582, 92378, 92378, 75582, 50388, 27132, 11628, 3876, 969, 171, 19, 1 |
| Pascal row n = 20, C(20, k) k=0..20 | 1, 20, 190, 1140, 4845, 15504, 38760, 77520, 125970, 167960, 184756, 167960, 125970, 77520, 38760, 15504, 4845, 1140, 190, 20, 1 |
| Central binomial coefficients C(2n, n), n = 0..12 | 1, 2, 6, 20, 70, 252, 924, 3432, 12870, 48620, 184756, 705432, 2704156 |
| Catalan numbers C_n = C(2n, n)/(n+1), n = 0..16 | 1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862, 16796, 58786, 208012, 742900, 2674440, 9694845, 35357670 |
| **Binomial coefficient identities** | |
| Hockey-stick, small case sum_(j=2..n) C(j, 2) | C(n+1, 3) |
| Sum of squares of binomials sum_(k=0..n) C(n, k)**2 | C(2*n, n) (Vandermonde with m = n, r = n) |
| Alternating sum of squares sum_(k=0..n) (-1)**k * C(n, k)**2 | 0 for n odd; (-1)**(n/2) * C(n, n/2) for n even |
| Sum k**2 * C(n, k) | n*(n+1)*2**(n-2) (n >= 2) |
| Sum of weighted binomials sum_(k=0..n) C(n, k)/(k+1) | (2**(n+1) - 1)/(n+1) |
| Even-index sum sum_(k even) C(n, k) | 2**(n-1) (n >= 1), equal to the odd-index sum |
| Chu-Vandermonde, upper-lower form sum_(k=0..n) C(k, a)*C(n-k, b) | C(n+1, a+b+1) |
| Dixon's identity sum_(k=-n..n) (-1)**k * C(2n, n+k)**3 | (-1)**n * (3n)! / (n!)**3 |
| Binomial inversion g(n) = sum_(k=0..n) C(n, k)*f(k) | f(n) = sum_(k=0..n) (-1)**(n-k) * C(n, k) * g(k) |
| Abel's binomial identity (x + y + n)**n | sum_(k=0..n) C(n, k) * x * (x + k)**(k-1) * (y + n - k)**(n-k) (x != 0 for k = 0 term interpreted as x*(x)**(-1) = 1) |
| Negative-index binomial series 1/(1 - x)**m | sum_(k=0..inf) C(m+k-1, k) * x**k for abs(x) < 1 (m positive integer, equals C(m+k-1, m-1)) |
| Square-root series sqrt(1 + x) | sum_(k=0..inf) C(1/2, k) * x**k = 1 + x/2 - x**2/8 + x**3/16 - 5*x**4/128 + 7*x**5/256 - ... (abs(x) <= 1) |
| Inverse square-root series 1/sqrt(1 - 4*x) | sum_(k=0..inf) C(2k, k) * x**k for abs(x) < 1/4 |
| Generalized binomial at half-integers C(-1/2, k) | (-1/4)**k * C(2k, k); C(1/2, k) = (-1)**(k-1) * C(2k, k) / (4**k * (2k - 1)) |
| Catalan generating function (1 - sqrt(1 - 4*x))/(2*x) | sum_(n=0..inf) C(2n, n)/(n+1) * x**n for abs(x) <= 1/4 |
| Binomial theorem, fractional power (a + b)**p | a**p * sum_(k=0..inf) C(p, k) * (b/a)**k for abs(b) < abs(a) (p real or complex, principal branch for a > 0) |
| Binomial mod p, small case (a + b)**3 mod 3 | a**3 + b**3 (Frobenius; the middle coefficients 3*a**2*b + 3*a*b**2 vanish) |
| Binomial coefficient mod prime C(p, k) mod p | 0 for 0 < k < p (so x**p - y**p = (x - y)**p in F_p[x, y]) |
| **Multinomial expansions** | |
| (a + b + c)**2 | a**2 + 2*a*b + 2*a*c + b**2 + 2*b*c + c**2 (6 terms, coefficients n!/(i! j! k!)) |
| (a + b + c)**3 | a**3 + 3*a**2*b + 3*a**2*c + 3*a*b**2 + 6*a*b*c + 3*a*c**2 + b**3 + 3*b**2*c + 3*b*c**2 + c**3 (10 terms, coefficients n!/(i! j! k!)) |
| (a + b + c)**4 | a**4 + 4*a**3*b + 4*a**3*c + 6*a**2*b**2 + 12*a**2*b*c + 6*a**2*c**2 + 4*a*b**3 + 12*a*b**2*c + 12*a*b*c**2 + 4*a*c**3 + b**4 + 4*b**3*c + 6*b**2*c**2 + 4*b*c**3 + c**4 (15 terms, coefficients n!/(i! j! k!)) |
| (a + b + c)**5 | a**5 + 5*a**4*b + 5*a**4*c + 10*a**3*b**2 + 20*a**3*b*c + 10*a**3*c**2 + 10*a**2*b**3 + 30*a**2*b**2*c + 30*a**2*b*c**2 + 10*a**2*c**3 + 5*a*b**4 + 20*a*b**3*c + 30*a*b**2*c**2 + 20*a*b*c**3 + 5*a*c**4 + b**5 + 5*b**4*c + 10*b**3*c**2 + 10*b**2*c**3 + 5*b*c**4 + c**5 (21 terms, coefficients n!/(i! j! k!)) |
| Trinomial coefficients, (1 + x + x**2)**n central coefficient | central trinomial numbers 1, 1, 3, 7, 19, 51, 141, 393, 1107, 3139 for n = 0..9 |
| Multinomial coefficient example C(6; 2, 2, 2) | 90 |
| Sum over compositions sum_(k_1+...+k_m = n) C(n; k_1, ..., k_m) | m**n (set all x_i = 1) |
| Power of a sum, squares only (a_1 + ... + a_m)**2 | sum a_i**2 + 2*sum_(i<j) a_i*a_j |
| Expansion of (1 + x + x**2 + x**3)**2 | 1 + 2*x + 3*x**2 + 4*x**3 + 3*x**4 + 2*x**5 + x**6 |
| Expansion of ((1 - x**n)/(1 - x))**2 | sum_(k=0..n-1) (k+1) x**k + sum_(k=n..2n-2) (2n-1-k) x**k (triangular coefficient profile) |
| Faa di Bruno pointer, d**n/dx**n f(g(x)) | sum over set partitions: sum_(k) f**(k)(g(x)) * B_(n,k)(g', g'', ...) with Bell polynomials B_(n,k) |

Classical Algebraic Identities Table:

| expression | expanded or factored identity |
|---|---|
| **Squares and cubes of sums** | |
| (a + b + c)**2 in elementary form | a**2 + b**2 + c**2 + 2*(a*b + b*c + c*a) |
| (a + b + c + d)**2 | a**2 + b**2 + c**2 + d**2 + 2*(a*b + a*c + a*d + b*c + b*d + c*d) |
| (a + b - c)**2 | a**2 + b**2 + c**2 + 2*a*b - 2*a*c - 2*b*c |
| (a + b + c)**3 via pairwise sums | a**3 + b**3 + c**3 + 3*(a + b)*(b + c)*(c + a) |
| (a + b + c)**3 symmetric expansion | a**3 + b**3 + c**3 + 3*(a**2*b + a**2*c + b**2*a + b**2*c + c**2*a + c**2*b) + 6*a*b*c |
| (a + b)**2 + (a - b)**2 | 2*(a**2 + b**2) |
| (a + b)**2 - (a - b)**2 | 4*a*b |
| (a + b)**3 + (a - b)**3 | 2*a**3 + 6*a*b**2 |
| (a + b)**3 - (a - b)**3 | 6*a**2*b + 2*b**3 |
| (a + b)**4 + (a - b)**4 | 2*a**4 + 12*a**2*b**2 + 2*b**4 |
| (a + b)**4 - (a - b)**4 | 8*a**3*b + 8*a*b**3 |
| (a + b)**2 + (a + c)**2 + (b + c)**2 | 2*(a**2 + b**2 + c**2) + 2*(a*b + b*c + c*a) |
| Parallelogram law, real or complex (a + b)**2 + (a - b)**2 | 2*a**2 + 2*b**2 (vector form \|u + v\|**2 + \|u - v\|**2 = 2*\|u\|**2 + 2*\|v\|**2) |
| Polarization identity, real inner product <u, v> | (\|u + v\|**2 - \|u - v\|**2)/4 |
| **Three-variable factorizations** | |
| a**3 + b**3 + c**3 - 3*a*b*c | (a + b + c) * (a**2 + b**2 + c**2 - a*b - b*c - c*a) = (a + b + c) * ((a - b)**2 + (b - c)**2 + (c - a)**2)/2 |
| a**3 + b**3 + c**3 - 3*a*b*c over C | (a + b + c)*(a + w*b + w**2*c)*(a + w**2*b + w*c), w = e**(2*pi*i/3) (circulant determinant) |
| (a - b)**3 + (b - c)**3 + (c - a)**3 | 3*(a - b)*(b - c)*(c - a) |
| a**2*(b - c) + b**2*(c - a) + c**2*(a - b) | -(a - b)*(b - c)*(c - a) |
| a*(b**2 - c**2) + b*(c**2 - a**2) + c*(a**2 - b**2) | (a - b)*(b - c)*(c - a) |
| a*b*(a - b) + b*c*(b - c) + c*a*(c - a) | -(a - b)*(b - c)*(c - a) |
| a**3*(b - c) + b**3*(c - a) + c**3*(a - b) | -(a - b)*(b - c)*(c - a)*(a + b + c) |
| a**4*(b - c) + b**4*(c - a) + c**4*(a - b) | -(a - b)*(b - c)*(c - a)*(a**2 + b**2 + c**2 + a*b + b*c + c*a) |
| (a + b)*(b + c)*(c + a) | (a + b + c)*(a*b + b*c + c*a) - a*b*c |
| a**2 + b**2 + c**2 - a*b - b*c - c*a | ((a - b)**2 + (b - c)**2 + (c - a)**2)/2 |
| a**2*b**2 + b**2*c**2 + c**2*a**2 | (a*b + b*c + c*a)**2 - 2*a*b*c*(a + b + c) |
| a**4 + b**4 + c**4 - 2*a**2*b**2 - 2*b**2*c**2 - 2*c**2*a**2 | -(a + b + c)*(-a + b + c)*(a - b + c)*(a + b - c) (Heron: 16*Area**2 = -this) |
| (a**2 + b**2 + c**2)*(x**2 + y**2 + z**2) - (a*x + b*y + c*z)**2 | (a*y - b*x)**2 + (b*z - c*y)**2 + (c*x - a*z)**2 (Lagrange, n = 3) |
| (a**2 + b**2)*(x**2 + y**2) - (a*x + b*y)**2 | (a*y - b*x)**2 (Lagrange, n = 2) |
| (a + b + c)*(1/a + 1/b + 1/c) | 3 + (a/b + b/a) + (b/c + c/b) + (c/a + a/c) |
| **Two-square, four-square and product identities** | |
| Brahmagupta-Fibonacci / Diophantus (sum form) (a**2 + b**2)*(c**2 + d**2) | (a*c - b*d)**2 + (a*d + b*c)**2 = (a*c + b*d)**2 + (a*d - b*c)**2 |
| Brahmagupta (Pell) identity (a**2 - n*b**2)*(c**2 - n*d**2) | (a*c + n*b*d)**2 - n*(a*d + b*c)**2 = (a*c - n*b*d)**2 - n*(a*d - b*c)**2 |
| Norm multiplicativity in Z[sqrt(n)] N(p + q*sqrt(n)) = p**2 - n*q**2 | N(z_1 * z_2) = N(z_1) * N(z_2) (source of the Brahmagupta identity) |
| Euler four-square identity (a**2 + b**2 + c**2 + d**2)*(f**2 + g**2 + h**2 + t**2) | (a*f - b*g - c*h - d*t)**2 + (a*g + b*f + c*t - d*h)**2 + (a*h - b*t + c*f + d*g)**2 + (a*t + b*h - c*g + d*f)**2 (quaternion norm multiplicativity) |
| Degen eight-square identity | product of two sums of 8 squares is a sum of 8 squares (octonion norm); no such bilinear identity for n other than 1, 2, 4, 8 (Hurwitz) |
| Lagrange four-square theorem (consequence) n in N | n = a**2 + b**2 + c**2 + d**2 with integers a, b, c, d >= 0 (by Euler identity it suffices to treat primes) |
| Fermat two-square theorem prime p | p = a**2 + b**2 iff p = 2 or p = 1 (mod 4); representation unique up to order and signs |
| Number of representations r_2(n) | 4*(d_1(n) - d_3(n)) (divisors of n congruent to 1 and 3 mod 4) |
| Jacobi four-square count r_4(n) | 8*sum of divisors d of n with 4 nmid d |
| Legendre three-square theorem n | n = a**2 + b**2 + c**2 iff n != 4**k * (8*m + 7) |
| Gaussian-integer product (a + b*i)*(c + d*i) | (a*c - b*d) + (a*d + b*c)*i |
| x**4 + 4*y**4 (Gaussian form) | (x + y + i*y)*(x + y - i*y)*(x - y + i*y)*(x - y - i*y) over Z[i]; = ((x + y)**2 + y**2)*((x - y)**2 + y**2) |
| x**4 + x**2*y**2 + y**4 | (x**2 + x*y + y**2)*(x**2 - x*y + y**2) |
| Cube-root-of-unity factorization a**3 + b**3 | (a + b)*(a + w*b)*(a + w**2*b) over Z[w], w = e**(2*pi*i/3) |
| a**2 + a*b + b**2 | (a - w*b)*(a - w**2*b) over Z[w] (Eisenstein norm form) |
| Heron/Sophie-type trinomial a**2 + b**2 + c**2 - 2*a*b - 2*b*c - 2*c*a | (a - b - c)**2 - 4*b*c |
| Lagrange interpolation identity (nodes x_1..x_n distinct, deg f < n) | f(x) = sum_(i=1..n) f(x_i) * prod_(j != i) (x - x_j)/(x_i - x_j) |
| Sum of Lagrange basis polynomials sum_i prod_(j != i) (x - x_j)/(x_i - x_j) | 1 (interpolating the constant 1) |

Symmetric Polynomials, Vieta & Newton Identities Table:

| expression | identity |
|---|---|
| **Elementary, complete and power-sum polynomials** | |
| Elementary symmetric e_k(x_1..x_n) | sum_(i_1<...<i_k) x_(i_1)*...*x_(i_k); generating function prod_(i) (1 + x_i*t) = sum_(k=0..n) e_k * t**k |
| Complete homogeneous h_k(x_1..x_n) | sum_(i_1<=...<=i_k) x_(i_1)*...*x_(i_k); generating function prod_(i) 1/(1 - x_i*t) = sum_(k>=0) h_k * t**k |
| Power sums p_k(x_1..x_n) | x_1**k + ... + x_n**k; sum_(k>=1) (-1)**(k-1) * p_k * t**k = t*E'(t)/E(t) with E(t) = sum e_k t**k |
| Dual relation between e and h | sum_(k=0..m) (-1)**k * e_k * h_(m-k) = 0 for m >= 1 |
| Newton-Girard recurrence (k <= n) | k*e_k = sum_(i=1..k) (-1)**(i-1) * e_(k-i) * p_i |
| Newton-Girard recurrence (k > n) | p_k = e_1*p_(k-1) - e_2*p_(k-2) + ... + (-1)**(n-1) * e_n * p_(k-n) |
| Newton identity for power sums p_k = (-1)**(k-1)*k*e_k + sum_(i=1..k-1) (-1)**(i-1) e_i p_(k-i) | p_1 = e_1; p_2 = e_1*p_1 - 2*e_2; p_3 = e_1*p_2 - e_2*p_1 + 3*e_3 |
| Girard formula p_k in e | p_k = sum over (r_1 + 2 r_2 + ... + k r_k = k) of (-1)**(k + r_1 + ... + r_k) * k * (r_1 + ... + r_k - 1)!/(r_1! ... r_k!) * prod e_i**(r_i) |
| **Conversions between bases (valid for any number of variables >= the order shown)** | |
| p_2 in e | e_1**2 - 2*e_2 |
| p_3 in e | e_1**3 - 3*e_1*e_2 + 3*e_3 |
| p_4 in e | e_1**4 - 4*e_1**2*e_2 + 2*e_2**2 + 4*e_1*e_3 - 4*e_4 |
| p_5 in e | e_1**5 - 5*e_1**3*e_2 + 5*e_1*e_2**2 + 5*e_1**2*e_3 - 5*e_2*e_3 - 5*e_1*e_4 + 5*e_5 |
| p_6 in e | e_1**6 - 6*e_1**4*e_2 + 9*e_1**2*e_2**2 - 2*e_2**3 + 6*e_1**3*e_3 - 12*e_1*e_2*e_3 + 3*e_3**2 - 6*e_1**2*e_4 + 6*e_2*e_4 + 6*e_1*e_5 - 6*e_6 |
| e_2 in p | (p_1**2 - p_2)/2 |
| e_3 in p | (p_1**3 - 3*p_1*p_2 + 2*p_3)/6 |
| e_4 in p | (p_1**4 - 6*p_1**2*p_2 + 3*p_2**2 + 8*p_1*p_3 - 6*p_4)/24 |
| e_5 in p | (p_1**5 - 10*p_1**3*p_2 + 15*p_1*p_2**2 + 20*p_1**2*p_3 - 20*p_2*p_3 - 30*p_1*p_4 + 24*p_5)/120 |
| h_2 in e | e_1**2 - e_2 |
| h_3 in e | e_1**3 - 2*e_1*e_2 + e_3 |
| h_4 in e | e_1**4 - 3*e_1**2*e_2 + e_2**2 + 2*e_1*e_3 - e_4 |
| h_2 in p | (p_1**2 + p_2)/2 |
| h_3 in p | (p_1**3 + 3*p_1*p_2 + 2*p_3)/6 |
| h_4 in p | (p_1**4 + 6*p_1**2*p_2 + 3*p_2**2 + 8*p_1*p_3 + 6*p_4)/24 |
| Monomial m_(2,1) in e (3 variables) | e_1*e_2 - 3*e_3 (m_(2,1) = sum over i != j of x_i**2 * x_j) |
| Sum of squares times sum sum_(i != j) x_i**2 * x_j | p_1*p_2 - p_3 |
| sum_(i<j) x_i**2 * x_j**2 | e_2**2 - 2*e_1*e_3 + 2*e_4 |
| Sum of 1/x_i | e_(n-1)/e_n; sum of 1/x_i**2 = (e_(n-1)**2 - 2*e_n*e_(n-2))/e_n**2 (n variables, e_n != 0) |
| **Schur functions** | |
| Jacobi-Trudi (complete form) s_lambda | det(h_(lambda_i - i + j))_(1<=i,j<=l(lambda)); s_(k) = h_k |
| Jacobi-Trudi (elementary form) s_lambda | det(e_(lambda'_i - i + j)) with lambda' the conjugate partition; s_(1**k) = e_k |
| Bialternant formula s_lambda(x_1..x_n) | det(x_i**(lambda_j + n - j)) / det(x_i**(n - j)) (ratio of alternants, Vandermonde in the denominator) |
| s_(2,1) in e and h | e_1*e_2 - e_3 = h_1*h_2 - h_3 |
| s_(2,2) in h and e | h_2**2 - h_1*h_3 = e_2**2 - e_1*e_3 |
| Cauchy identity prod_(i,j) 1/(1 - x_i*y_j) | sum over partitions lambda of s_lambda(x)*s_lambda(y) |
| Pieri rule h_k * s_lambda | sum of s_mu over mu obtained from lambda by adding a horizontal strip of size k |
| Hook content formula s_lambda(1, ..., 1) (n ones) | prod over boxes (n + content)/hook length = dimension of the GL_n irrep |
| Hook length formula f^lambda (number of standard Young tableaux) | n!/prod of hook lengths; sum over lambda of (f^lambda)**2 = n! |
| Frobenius character formula p_mu | sum_lambda chi^lambda(mu) * s_lambda over partitions lambda of n |
| **Vieta formulas for low degree** | |
| Quadratic a*x**2 + b*x + c roots r_1, r_2 | r_1 + r_2 = -b/a; r_1*r_2 = c/a; a*x**2 + b*x + c = a*(x - r_1)*(x - r_2) |
| Quadratic root power sums | r_1**2 + r_2**2 = (b**2 - 2*a*c)/a**2; r_1**3 + r_2**3 = (3*a*b*c - b**3)/a**3; 1/r_1 + 1/r_2 = -b/c |
| Quadratic root difference | abs(r_1 - r_2) = sqrt(b**2 - 4*a*c)/abs(a) (real a, b, c with b**2 >= 4*a*c) |
| Quadratic from roots | x**2 - (r_1 + r_2)*x + r_1*r_2 |
| Cubic a*x**3 + b*x**2 + c*x + d roots r_1, r_2, r_3 | e_1 = -b/a; e_2 = c/a; e_3 = -d/a |
| Cubic power sums | sum r_i**2 = (b**2 - 2*a*c)/a**2; sum r_i**3 = (-b**3 + 3*a*b*c - 3*a**2*d)/a**3 |
| Cubic reciprocal-root sum | 1/r_1 + 1/r_2 + 1/r_3 = -c/d (d != 0) |
| Quartic a*x**4 + b*x**3 + c*x**2 + d*x + e | e_1 = -b/a; e_2 = c/a; e_3 = -d/a; e_4 = e/a |
| Monic polynomial from roots prod_(i=1..n) (x - r_i) | sum_(k=0..n) (-1)**k * e_k(r) * x**(n-k) |
| Polynomial with scaled roots k*r_i | k**n * P(x/k) |
| Polynomial with shifted roots r_i + s | P(x - s) |
| Reciprocal polynomial x**n * P(1/x) | coefficients reversed; roots 1/r_i (a_0 != 0) |
| Squared-root polynomial (Graeffe step) Q(x**2) | (-1)**n * P(x)*P(-x) where Q has roots r_i**2 |

Discriminants, Resultants & Inequality Identities Table:

| expression | identity |
|---|---|
| **Discriminants of low-degree polynomials** | |
| Quadratic a*x**2 + b*x + c | Disc = b**2 - 4*a*c; two distinct real roots iff Disc > 0, double root iff 0, complex-conjugate pair iff < 0 (real coefficients) |
| Cubic a*x**3 + b*x**2 + c*x + d | Disc = b**2*c**2 - 4*a*c**3 - 4*b**3*d - 27*a**2*d**2 + 18*a*b*c*d |
| Depressed cubic t**3 + p*t + q | Disc = -4*p**3 - 27*q**2; three distinct real roots iff Disc > 0, one real root and two complex iff Disc < 0 |
| Quartic discriminant of a*x**4 + b*x**3 + c*x**2 + d*x + e | Disc = 256*a**3*e**3 - 192*a**2*b*d*e**2 - 128*a**2*c**2*e**2 + 144*a**2*c*d**2*e - 27*a**2*d**4 + 144*a*b**2*c*e**2 - 6*a*b**2*d**2*e - 80*a*b*c**2*d*e + 18*a*b*c*d**3 + 16*a*c**4*e - 4*a*c**3*d**2 - 27*b**4*e**2 + 18*b**3*c*d*e - 4*b**3*d**3 - 4*b**2*c**3*e + b**2*c**2*d**2 |
| Depressed quartic t**4 + p*t**2 + q*t + r | Disc = 16*p**4*r - 4*p**3*q**2 - 128*p**2*r**2 + 144*p*q**2*r - 27*q**4 + 256*r**3 |
| Binomial x**n + a | Disc = (-1)**(n*(n-1)/2) * n**n * a**(n-1) |
| Trinomial x**n + p*x + q | Disc = (-1)**(n*(n-1)/2) * (n**n * q**(n-1) + (-1)**(n-1) * (n-1)**(n-1) * p**n) |
| Disc of a product | Disc(f*g) = Disc(f) * Disc(g) * Res(f, g)**2 |
| Disc of Phi_p, p prime | (-1)**((p-1)/2) * p**(p-2) (p odd); Disc(Phi_3) = -3, Disc(Phi_5) = 125, Disc(Phi_7) = -16807 |
| Disc of Phi_n | (-1)**(phi(n)/2) * n**phi(n) / prod_(p \| n) p**(phi(n)/(p-1)) (n >= 3); Disc(Phi_4) = -4, Disc(Phi_6) = -3, Disc(Phi_12) = 144 |
| Disc of Chebyshev T_n | 2**((n-1)**2) * n**n (n >= 1, T_n with leading coefficient 2**(n-1)): zeros cos((2k-1)*pi/(2n)) are real and distinct |
| Disc of Legendre-type orthogonal polynomials | nonzero real because all n zeros are real and simple (Sturm separation) |
| **Resultants** | |
| Resultant of a linear factor Res(x - r, g) | g(r) |
| Resultant antisymmetry | Res(f, g) = (-1)**(deg f * deg g) * Res(g, f) |
| Resultant multiplicativity | Res(f, g*h) = Res(f, g) * Res(f, h) |
| Resultant with the derivative | Res(f, f') = (-1)**(n*(n-1)/2) * a_n * Disc(f) |
| Resultant of two monic quadratics x**2 + p*x + q and x**2 + r*x + s | (q - s)**2 + (p - r)*(p*s - q*r) |
| Resultant of x**n - 1 with x - r | r**n - 1 |
| Resultant of cyclotomic polynomials Res(Phi_m, Phi_n), m > n >= 1 | p**phi(n) if m/n is a power of the prime p; 1 otherwise (Apostol) |
| Cyclotomic value Phi_n(1) | p if n = p**k (k >= 1); 1 if n has at least two distinct prime factors; 0 for n = 1 |
| Elimination via resultant, f(x, y) = g(x, y) = 0 | Res_x(f, g) (a polynomial in y) vanishes at the y-coordinates of every common solution (extension theorem applies when the leading coefficients do not vanish) |
| Bezout resultant (Bezoutian) of degree n polynomials | determinant of the n x n symmetric Bezout matrix; equals Res(f, g) up to the sign (-1)**(n*(n-1)/2) and a power of the leading coefficient |
| Subresultant gcd criterion | deg gcd(f, g) = k iff the first k-1 principal subresultant coefficients vanish and the k-th does not |
| **Determinants with product formulas** | |
| Vandermonde 3 x 3 det([[1, x, x**2], [1, y, y**2], [1, z, z**2]]) | (y - x)*(z - x)*(z - y) |
| Vandermonde n x n | prod_(i<j) (x_j - x_i); squared equals the discriminant of prod (t - x_i) |
| Cauchy determinant det(1/(x_i + y_j)) | prod_(i<j) (x_j - x_i)*(y_j - y_i) / prod_(i,j) (x_i + y_j) |
| Circulant 3 x 3 det([[a, b, c], [c, a, b], [b, c, a]]) | a**3 + b**3 + c**3 - 3*a*b*c = prod_(k=0..2) (a + b*w**k + c*w**(2*k)) |
| Circulant n x n | prod_(k=0..n-1) (c_0 + c_1*w**k + ... + c_(n-1)*w**(k*(n-1))), w = e**(2*pi*i/n) |
| Heron's formula in product form | 16*Area**2 = (a + b + c)*(-a + b + c)*(a - b + c)*(a + b - c) for a triangle with sides a, b, c |
| **Schur, Muirhead, AM-GM and Newton inequalities as identities** | |
| Schur t = 1 (a, b, c >= 0) a*(a-b)*(a-c) + b*(b-a)*(b-c) + c*(c-a)*(c-b) | a**3 + b**3 + c**3 + 3*a*b*c - sum_sym a**2*b = e_1**3 - 4*e_1*e_2 + 9*e_3 >= 0 |
| Schur t = 2 a**2*(a-b)*(a-c) + b**2*(b-a)*(b-c) + c**2*(c-a)*(c-b) | a**4 + b**4 + c**4 + a*b*c*(a + b + c) - sum_sym a**3*b >= 0 for all real a, b, c |
| Schur general statement | for x, y, z >= 0 and real t > 0: x**t*(x-y)*(x-z) + y**t*(y-x)*(y-z) + z**t*(z-x)*(z-y) >= 0, equality iff x = y = z (for t = 1 also when two variables are equal and the third is 0) |
| Muirhead's inequality | if (alpha) majorizes (beta) then sum_sym x_1**alpha_1 ... x_n**alpha_n >= sum_sym x_1**beta_1 ... x_n**beta_n for x_i > 0, with equality iff all x_i equal or alpha = beta |
| AM-GM defect, n = 2 (a + b)/2 - sqrt(a*b) | (sqrt(a) - sqrt(b))**2/2 (a, b >= 0) |
| AM-GM for three cubes a**3 + b**3 + c**3 - 3*a*b*c | (a + b + c)*((a - b)**2 + (b - c)**2 + (c - a)**2)/2 >= 0 for a, b, c >= 0 (gives AM-GM for n = 3) |
| Sum of squares vs products (real a, b, c) a**2 + b**2 + c**2 - a*b - b*c - c*a | ((a - b)**2 + (b - c)**2 + (c - a)**2)/2 >= 0 |
| Newton's inequalities (real x_i, E_k = e_k/C(n, k)) | E_k**2 >= E_(k-1)*E_(k+1) for 1 <= k <= n-1 |
| Maclaurin's inequalities (x_i > 0) | E_1 >= E_2**(1/2) >= E_3**(1/3) >= ... >= E_n**(1/n), E_k = e_k/C(n, k); the extreme ends are AM-GM |
| Cauchy-Schwarz in Engel form (Titu / Sedrakyan) | sum a_i**2/b_i >= (sum a_i)**2/(sum b_i) for b_i > 0 |
| Nesbitt's inequality (a, b, c > 0) a/(b + c) + b/(a + c) + c/(a + b) | >= 3/2, with equality iff a = b = c |
| Lagrange multiplier-free sum of squares a**2 + b**2 + c**2 | >= (a + b + c)**2/3 (QM-AM / Cauchy-Schwarz) |

==================== FACTORING TECHNIQUES, IRREDUCIBILITY CRITERIA, CYCLOTOMIC STRUCTURE & FACTORIZATION OVER Q, R, C, GAUSSIAN AND EISENSTEIN INTEGERS AND FINITE FIELDS ====================

Greatest Common Factor and Content: extract content(f) = gcd of coefficients, then f = content(f)*primitive_part(f); in Z[x] and in K[x1..xn] always factor out the GCF first
Factoring by Grouping: a*x + a*y + b*x + b*y = (a + b)*(x + y); for 4 terms pair so that each pair shares a common factor
Quadratic ac-Method: a*x**2 + b*x + c with integers: find integers m, n with m*n = a*c and m + n = b, then split b*x = m*x + n*x and group; exists iff b**2 - 4*a*c is a perfect square
Rational Root Theorem: integer polynomial sum a_k*x**k with a rational root p/q (gcd(p, q) = 1) has p dividing a_0 and q dividing a_n; each rational root r gives a linear factor (q*x - p)
Factor Theorem & Multiplicity: (x - r) divides P iff P(r) = 0; r has multiplicity m iff P(r) = P'(r) = ... = P**(m-1)(r) = 0 and P**(m)(r) != 0 (characteristic 0)
Gauss's Lemma (Factorization): if a primitive f in Z[x] factors as g*h in Q[x], then f = g1*h1 in Z[x] with g1, h1 rational multiples of g, h; so Z[x] and Q[x] irreducibility of primitive polynomials agree
Z[x] is a UFD: Z[x], K[x1..xn] (K field), and Z[x1..xn] are unique factorization domains although not principal ideal domains beyond K[x]
Eisenstein with Shift: if f(x + c) satisfies Eisenstein for some prime p and integer c, then f is irreducible over Q; example Phi_p(x + 1) = sum_(k=0..p-1) C(p, k+1)*x**k has Eisenstein prime p
Reduction Modulo p Criterion: if f in Z[x] is primitive, p does not divide the leading coefficient and f mod p is irreducible over F_p, then f is irreducible over Q; the converse fails (x**4 + 1)
Factor Degrees via Several Primes: degrees of the irreducible factors of f over Q are sums of the degree multisets of f mod p for each prime p not dividing a_n*Disc(f)
Dedekind's Theorem on Frobenius Cycle Type: for a prime p not dividing Disc(f), the degrees of the irreducible factors of f mod p equal the cycle lengths of a Frobenius element in Gal(f); Chebotarev gives each cycle type's density
Perron's Criterion: x**n + a_(n-1)*x**(n-1) + ... + a_0 in Z[x] with a_0 != 0 and abs(a_(n-1)) > 1 + abs(a_(n-2)) + ... + abs(a_0) is irreducible over Q
Cohn's Criterion: if p = sum a_i*10**i is prime with digits 0 <= a_i <= 9, then sum a_i*x**i is irreducible over Q; Brillhart-Filaseta-Odlyzko extend this to any base b >= 2
Capelli's Theorem: x**n - a is irreducible over a field K iff a is not a p-th power in K for any prime p dividing n, and a is not of the form -4*b**4 for b in K when 4 divides n
Dumas's Criterion (Newton Polygon): for prime p, if the p-adic Newton polygon of f has a single segment whose slope has denominator equal to deg f, then f is irreducible over Q; Eisenstein is the case of slope 1/n
Hilbert Irreducibility Theorem: if f(t, x) is irreducible over Q(t), then f(t0, x) is irreducible over Q for a Hilbert set of integer t0 (including all but a thin set), so random specializations preserve irreducibility
Kronecker's Method: a polynomial f in Z[x] of degree n has a factor of degree d <= n/2 iff some interpolation through values g(a_i) | f(a_i) at d+1 integers a_i (each a divisor of f(a_i)) produces an integer polynomial dividing f; finite but exponential search
Hensel's Lemma (Linear Lifting): if f = g*h mod p with g, h coprime mod p, then for every k there are g_k, h_k with f = g_k*h_k mod p**k, unique when g_k, h_k are monic and congruent to g, h mod p
Hensel's Lemma (Quadratic Lifting): lifting f = g*h mod m to mod m**2 using s*g + t*h = 1 mod m: g' = g + t*e, h' = h + s*e with e = f - g*h; precision doubles each step
Berlekamp's Algorithm: for squarefree f of degree n over F_q, the Berlekamp subalgebra {g : g**q = g mod f} has dimension equal to the number of irreducible factors; nullspace of Q - I where Q is the matrix of Frobenius g -> g**q mod f, then gcd(f, g - s) for s in F_q splits f
Distinct-Degree Factorization: for squarefree f over F_q, gcd(f, x**(q**d) - x) is the product of all irreducible factors of f whose degree divides d; iterating d = 1, 2, ... separates factors by degree
Equal-Degree Factorization (Cantor-Zassenhaus): for odd q and f a product of irreducibles of degree d, for random g with deg g < deg f the polynomial gcd(f, g**((q**d - 1)/2) - 1) is a nontrivial factor with probability at least 1/2 (char 2 uses the trace polynomial)
Yun's Squarefree Factorization (Characteristic 0): with a_0 = gcd(f, f'), b_1 = f/a_0, c_1 = f'/a_0, d_1 = c_1 - b_1', iterate a_i = gcd(b_i, d_i) to obtain f = prod a_i**i with each a_i squarefree and pairwise coprime in O(M(n) log n) time
Squarefree Factorization in Characteristic p: if f' = 0 then f = g(x**p) = g(x)**p over a perfect field of characteristic p; otherwise gcd(f, f') removes repeated factors and the p-th-power part is handled by taking p-th roots
Zassenhaus Algorithm: factor f mod a suitable prime p, Hensel-lift to modulus p**k exceeding twice the Landau-Mignotte bound, then try all subsets of lifted factors as candidate integer factors (exponential in the number of modular factors in the worst case)
van Hoeij's Knapsack / LLL Recombination: replace Zassenhaus's subset search by lattice reduction of a lattice built from the p-adic logarithmic derivatives of lifted factors, giving polynomial time in practice for Swinnerton-Dyer-type inputs
Lenstra-Lenstra-Lovasz Factoring Theorem: a polynomial of degree n in Z[x] with coefficients of Euclidean norm at most B can be factored over Q deterministically in time polynomial in n and log B (the original bound is O(n**12 + n**9*(log B)**3))
LLL Reduced Basis: a delta-LLL-reduced basis b_1..b_n of a lattice satisfies norm(b_1) <= (4/(4*delta - 3))**((n-1)/4) * det**(1/n); for delta = 3/4 this is 2**((n-1)/4) * det**(1/n)
Landau-Mignotte Bound: for g dividing f in Z[x] with deg g = m, M(g) <= M(f) <= norm_2(f) and norm_1(g) <= 2**m * M(g); hence coefficients of any factor g are at most 2**m * norm_2(f) in absolute value
Number of Irreducibles over F_q: N_q(n) = (1/n) * sum_(d | n) mu(d) * q**(n/d); x**(q**n) - x is the product of all monic irreducibles over F_q of degree dividing n
Existence of Irreducibles & Primitive Polynomials: F_q[x] has an irreducible polynomial of every degree n >= 1; the number of primitive polynomials of degree n over F_q is phi(q**n - 1)/n
Cyclotomic Factorization of x**n - 1: x**n - 1 = prod_(d | n) Phi_d(x); Phi_n(x) = prod_(d | n) (x**d - 1)**mu(n/d) has integer coefficients, degree phi(n), is monic, irreducible over Q, and palindromic for n >= 2
Cyclotomic Recurrences: Phi_(2n)(x) = Phi_n(-x) for odd n >= 3; Phi_(p*n)(x) = Phi_n(x**p) if p divides n and Phi_(p*n)(x) = Phi_n(x**p)/Phi_n(x) if p does not divide n; Phi_n(x) = Phi_(rad n)(x**(n/rad n))
Cyclotomic Polynomials Modulo p: if p does not divide n, Phi_n mod p factors into phi(n)/d distinct irreducibles of degree d = ord_n(p); if n = p**k*m with p nmid m then Phi_n = Phi_m**(phi(p**k)) mod p
Cyclotomic Coefficients: all coefficients of Phi_n are in {-1, 0, 1} for n < 105 (Phi_105 has coefficient -2); for n = p*q (two odd primes) coefficients lie in {-1, 0, 1} (Migotti); coefficient heights are unbounded over all n (Erdos, Bateman)
Gauss's Decomposition of Phi_p: 4*Phi_p(x) = Y(x)**2 - (-1)**((p-1)/2) * p * Z(x)**2 with Y, Z integer polynomials (Gauss for odd prime p)
Aurifeuillian Factorization (Sophie Germain Case): 4*y**4 + 1 = (2*y**2 + 2*y + 1)*(2*y**2 - 2*y + 1); consequently 2**(4k+2) + 1 = (2**(2k+1) + 2**(k+1) + 1)*(2**(2k+1) - 2**(k+1) + 1), a factorization of Phi-type numbers beyond the algebraic one
Chebotarev-Factorization Dictionary: irreducible factorization of f modulo p reflects the splitting of p in Q(root of f); p splits completely iff f has deg f roots mod p (p nmid Disc)
Hadamard Bound for Mignotte-Type Estimates: abs(det A) <= prod_i norm_2(row_i(A)); used to bound resultant and lifting precision in modular algorithms

Factoring Techniques & Irreducibility Table:

| polynomial or technique | factorization or criterion |
|---|---|
| **Elementary techniques with worked identities** | |
| GCF example 6*x**2*y + 9*x*y**2 | 3*x*y*(2*x + 3*y) |
| Grouping example x**3 - 3*x**2 + 2*x - 6 | (x - 3)*(x**2 + 2) |
| Grouping example a*c + a*d + b*c + b*d | (a + b)*(c + d) |
| ac-method example 6*x**2 + 11*x - 10 | 6*x**2 + 15*x - 4*x - 10 = (3*x - 2)*(2*x + 5) |
| Monic quadratic x**2 + (p + q)*x + p*q | (x + p)*(x + q) |
| Perfect-square trinomial a**2 +- 2*a*b + b**2 | (a +- b)**2 |
| Quadratic over Q a*x**2 + b*x + c | factors over Q iff b**2 - 4*a*c is the square of a rational; then a*(x - r_1)*(x - r_2) with r = (-b +- sqrt(b**2 - 4*a*c))/(2*a) |
| Difference of squares of expressions A**2 - B**2 | (A - B)*(A + B) (A, B any commuting expressions) |
| Add-and-subtract a square x**4 + x**2 + 1 | (x**2 + 1)**2 - x**2 = (x**2 + x + 1)*(x**2 - x + 1) |
| Add-and-subtract a square x**4 + 64 | (x**2 + 8)**2 - 16*x**2 = (x**2 + 4*x + 8)*(x**2 - 4*x + 8) |
| Biquadratic x**4 + p*x**2 + q (q > 0, 2*sqrt(q) >= p) | (x**2 + sqrt(q))**2 - (2*sqrt(q) - p)*x**2 = (x**2 + sqrt(2*sqrt(q) - p)*x + sqrt(q))*(x**2 - sqrt(2*sqrt(q) - p)*x + sqrt(q)) |
| Biquadratic via substitution x**4 - 5*x**2 + 4 | (x**2 - 1)*(x**2 - 4) = (x - 1)*(x + 1)*(x - 2)*(x + 2) |
| Substitution u = x**3, x**6 - 7*x**3 - 8 | (x**3 - 8)*(x**3 + 1) = (x - 2)*(x**2 + 2*x + 4)*(x + 1)*(x**2 - x + 1) |
| Palindromic quartic x**4 + 3*x**3 + 4*x**2 + 3*x + 1 | (x**2 + x + 1)*(x**2 + 2*x + 1) = (x**2 + x + 1)*(x + 1)**2 (u = x + 1/x) |
| Rational-root cubic 2*x**3 - 3*x**2 - 3*x + 2 | (x + 1)*(x - 2)*(2*x - 1) |
| Factor-theorem cubic x**3 - 6*x**2 + 11*x - 6 | (x - 1)*(x - 2)*(x - 3) |
| x**5 + x + 1 over Z | (x**2 + x + 1)*(x**3 - x**2 + 1) |
| x**5 + x**4 + 1 over Z | (x**2 + x + 1)*(x**3 - x + 1) |
| x**8 + x**4 + 1 over Z | (x**4 + x**2 + 1)*(x**4 - x**2 + 1) = (x**2 + x + 1)*(x**2 - x + 1)*(x**4 - x**2 + 1) |
| x**4 - 1 over Z, R, C | (x - 1)*(x + 1)*(x**2 + 1) over Z and R; (x - 1)*(x + 1)*(x - i)*(x + i) over C |
| x**4 - 16 over Z | (x - 2)*(x + 2)*(x**2 + 4) |
| x**3 - 1 over R, C | (x - 1)*(x**2 + x + 1) over R; (x - 1)*(x - w)*(x - w**2) over C with w = e**(2*pi*i/3) |
| Fourth-power difference a**4 - b**4 | (a - b)*(a + b)*(a**2 + b**2) |
| a**4 + a**2*b**2 + b**4 over R | (a**2 + a*b + b**2)*(a**2 - a*b + b**2) |
| x**2 + y**2 over Z[i] and over R | (x + i*y)*(x - i*y) over Z[i]; irreducible over R |
| x**2 + x*y + y**2 over Z[w] | (x - w*y)*(x - w**2*y), w = e**(2*pi*i/3) |
| x**2 - x*y + y**2 over Z[w] | (x + w*y)*(x + w**2*y), w = e**(2*pi*i/3) |
| Elementary quartic x**4 + 6*x**3 + 11*x**2 + 6*x | x*(x + 1)*(x + 2)*(x + 3) |
| Product of four consecutive integers plus one n*(n+1)*(n+2)*(n+3) + 1 | (n**2 + 3*n + 1)**2 |
| **Irreducibility tests applied to specific polynomials** | |
| Eisenstein, p = 2: x**5 - 2 | irreducible over Q; Capelli: also irreducible because 2 is not a p-th power for any prime p dividing 5 |
| Eisenstein, p = 3: x**4 + 3*x**3 + 6*x + 3 | coefficients 3, 0, 6, 3 divisible by 3, 9 does not divide 3: irreducible over Q |
| Eisenstein after shift: x**2 + x + 1 -> (x + 1)**2 + (x + 1) + 1 | x**2 + 3*x + 3, Eisenstein at p = 3: irreducible over Q |
| Phi_p(x + 1) | sum_(k=0..p-1) C(p, k+1)*x**k, Eisenstein at p: so Phi_p is irreducible over Q for every prime p |
| Reduction mod 3: x**3 - x + 1 | no root in F_3 (values 1, 1, 1), degree 3: irreducible over F_3, hence over Q |
| Reduction mod p, x**p - x - 1 | irreducible over F_p (Artin-Schreier) hence irreducible over Q for every prime p; x**5 - x - 1 is irreducible over Q |
| Reduction mod p fails x**4 + 1 | irreducible over Q (Phi_8) yet reducible modulo every prime |
| Reduction mod p fails x**4 - 10*x**2 + 1 | irreducible over Q (minimal polynomial of sqrt(2) + sqrt(3)) yet reducible modulo every prime; Galois group V_4 |
| Perron example x**3 + 11*x**2 + 3*x + 2 | abs(11) > 1 + 3 + 2: irreducible over Q |
| Cohn example 113 = prime | x**2 + x + 3 is irreducible over Q (digits 1, 1, 3) |
| Cohn example 1031 | x**3 + 3*x + 1 is irreducible over Q (digits 1, 0, 3, 1 of the prime 1031) |
| Capelli example x**4 + 4 | reducible because 4 \| 4 and -4 = -4*1**4: x**4 + 4 = (x**2 + 2*x + 2)*(x**2 - 2*x + 2) |
| Capelli example x**4 + 1 over Q | irreducible: 1 is not a square and not of the form -4*b**4 with b in Q; yet reducible over Q(sqrt(2)), Q(i), Q(sqrt(-2)) |
| Capelli example x**6 - 4 over Q | reducible (4 is a square): (x**3 - 2)*(x**3 + 2) |
| Capelli example x**3 - 2 over Q | irreducible; reducible over any field containing cbrt(2) |
| Dumas example x**3 + 4*x + 4 | 2-adic Newton polygon has the single segment from (0, 2) to (3, 0) with slope -2/3 (denominator 3 = degree): irreducible over Q_2 and over Q |
| Kronecker example x**4 + 4 | evaluating at 0, +-1 and trial divisors of 4, 5 finds the quadratic factors x**2 +- 2*x + 2 |
| Hilbert irreducibility example x**2 - t over Q(t) | irreducible, and x**2 - t0 stays irreducible over Q for every integer t0 that is not a perfect square |
| Landau-Mignotte example f = x**4 + 4 (norm_2(f) = sqrt(17)) | any integer factor of degree 2 has coefficients at most 4*sqrt(17) in absolute value |
| **Hensel lifting, Berlekamp, Cantor-Zassenhaus and distinct-degree steps** | |
| Hensel step example x**2 - 2 mod 7 | roots +-3 mod 7 lift to x = 3 + 7*t: 3**2 - 2 = 7, derivative 6 != 0 mod 7, so t = -1/6 = 1 mod 7: root 10 mod 49 (10**2 - 2 = 98 = 2*49) |
| Hensel for simple roots (Newton lifting) x_(k+1) = x_k - f(x_k)/f'(x_k) | if f(x_0) = 0 mod p and f'(x_0) != 0 mod p then f(x_k) = 0 mod p**(2**k) (quadratic p-adic convergence) |
| Frobenius matrix for Berlekamp | Q = matrix whose row i is the coefficient vector of x**(q*i) mod f; Berlekamp subalgebra = left kernel of (Q - I) |
| Berlekamp count example x**4 + 1 over F_5 | dim ker(Q - I) = 2 matching the two factors (x**2 - 2)*(x**2 + 2) |
| Distinct-degree factorization example over F_2 x**7 - 1 | gcd(x**7 - 1, x**2 - x) = x - 1 (degree 1); gcd(x**7 - 1, x**8 - x) = x**7 - 1, so after removing x - 1 the cubic factors (x**3 + x + 1)*(x**3 + x**2 + 1) remain, found at d = 3 |
| Equal-degree splitting over F_p (p odd, degree-d blocks) | split f_d by gcd(f_d, g**((p**d - 1)/2) - 1) for random g; expected O(log r) trials to separate r factors |
| Zassenhaus recombination cost | at most 2**r subset tests for r modular factors; van Hoeij needs lattice dimension about r |
| Factorization over Q complexity | deterministic polynomial time (Lenstra-Lenstra-Lovasz 1982); in practice Zassenhaus with van Hoeij recombination |
| Berlekamp-Zassenhaus Swinnerton-Dyer worst case | f_n = prod over sign choices (x +- sqrt(2) +- sqrt(3) +- ... +- sqrt(p_n)) is irreducible over Q but has at least 2**(n-1) modular factors modulo every prime |
| **Z-factorization of special degree-4 and degree-6 forms** | |
| x**4 - 4*x**2 + 16 | (x**2 + 2*sqrt(3)*x + 4)*(x**2 - 2*sqrt(3)*x + 4) over R (irreducible over Q since it equals 16*Phi_12(x/2)-type scaled cyclotomic) |
| Hensel failure at a multiple root x**2 - p | the root 0 mod p has f'(0) = 0 mod p and does not lift: x**2 = p has no solution mod p**2 |
| Cantor-Zassenhaus and Berlekamp complexity | both are randomized (or, for small characteristic, deterministic) algorithms polynomial in deg f and log q; Berlekamp is dominated by O(n**3) linear algebra plus about q gcds per factor, so it is practical only for small q |
| Shoup baby-step giant-step distinct-degree step | replaces d successive Frobenius gcds by O(sqrt(n)) modular compositions |
| Deterministic factorization over F_q | polynomial in n and the characteristic p (Berlekamp/Shoup); Evdokimov: quasi-polynomial n**(O(log n)) time under the generalized Riemann hypothesis |
| Multivariate factorization | reduce to a univariate problem by evaluating all but one variable at integers, factor, and Hensel-lift back in the evaluated variables (Wang, Kaltofen) |

Finite Field Factorization Table:

| polynomial over F_p | factorization or count |
|---|---|
| **Counts of irreducible polynomials over small fields** | |
| Number of monic irreducible polynomials of degree n over F_2, n = 1..10 | 2, 1, 2, 3, 6, 9, 18, 30, 56, 99 |
| Number of monic irreducible polynomials of degree n over F_3, n = 1..10 | 3, 3, 8, 18, 48, 116, 312, 810, 2184, 5880 |
| Number of monic irreducible polynomials of degree n over F_5, n = 1..10 | 5, 10, 40, 150, 624, 2580, 11160, 48750, 217000, 976248 |
| **Standard factorizations of low-degree polynomials over F_p** | |
| x**2 + 1 over F_2 | (x+1)**2 |
| x**2 + 1 over F_3 | x**2+1 (irreducible: -1 is a non-residue mod 3) |
| x**2 + 1 over F_5 | (x-2)*(x+2) (-1 is a residue mod p iff p = 1 mod 4) |
| x**2 + 1 over F_13 | (x-5)*(x+5) (5**2 = 25 = -1 mod 13) |
| x**2 + x + 1 over F_3 | (x-1)**2 |
| x**2 + x + 1 over F_7 | (x-2)*(x-4) (reducible iff p = 3 or p = 1 mod 3) |
| x**2 + x + 1 over F_5 | x**2+x+1 (irreducible since p = 2 mod 3) |
| x**2 - 2 over F_7 | (x-3)*(x+3) (2 is a residue mod p iff p = 1, 7 mod 8) |
| x**2 - 2 over F_5 | x**2-2 (irreducible: 2 is a non-residue mod 5) |
| x**4 + 1 over F_2 | (x+1)**4 |
| x**4 + 1 over F_3 | (x**2+x+2)*(x**2+2*x+2) |
| x**4 + 1 over F_5 | (x**2-2)*(x**2+2) |
| x**4 + 1 over F_7 | (x**2+3*x+1)*(x**2-3*x+1) |
| x**4 + 1 over F_11 | (x**2+3*x-1)*(x**2-3*x-1) (p = 3 mod 8: -2 is a residue, (x**2 + b*x - 1)*(x**2 - b*x - 1) with b**2 = -2) |
| x**4 + 1 over F_17 | (x-2)*(x+2)*(x-8)*(x+8) (p = 1 mod 8: splits completely) |
| x**8 + 1 over F_2 | (x+1)**8 |
| x**3 - 2 over F_5 | (x-3)*(x**2+3*x+4) (one root, one irreducible quadratic) |
| x**3 - 2 over F_7 | x**3-2 (irreducible: 2 is not a cube mod 7) |
| x**3 - 2 over F_31 | (x-4)*(x-20)*(x-7) (2 is a cube mod 31 and 31 = 1 mod 3, so it splits completely) |
| x**3 + x + 1 over F_2 | x**3+x+1 (irreducible: no root in F_2) |
| x**4 + x + 1 over F_2 | x**4+x+1 (irreducible and primitive: x has order 15) |
| x**5 + x**2 + 1 over F_2 | x**5+x**2+1 (irreducible and primitive) |
| x**5 + x + 1 over F_2 | (x**2+x+1)*(x**3+x**2+1) (also Z-factorization (x**2 + x + 1)*(x**3 - x**2 + 1)) |
| x**4 + x**2 + 1 over F_2 | (x**2+x+1)**2 |
| x**4 - 10*x**2 + 1 over F_3 | (x**2+1)**2 (minimal polynomial of sqrt(2) + sqrt(3): irreducible over Q yet reducible mod every prime) |
| x**4 - 10*x**2 + 1 over F_5 | (x**2-2)*(x**2+2) (reducible mod every prime) |
| x**3 - x + 1 over F_3 | x**3-x+1 (Artin-Schreier x**p - x - a, irreducible for a != 0; hence irreducible over Q) |
| x**5 - x - 1 over F_5 | x**5-x-1 (Artin-Schreier; hence x**5 - x - 1 is irreducible over Q) |
| x**3 - 3*x + 1 over F_3 | (x+1)**3 (cyclic cubic, discriminant 81; ramified at 3) |
| x**3 - 3*x + 1 over F_2 | x**3+x+1 (irreducible; x**3 - 3*x + 1 = 2*cos-type cubic) |
| x**8 - x over F_2 | x*(x+1)*(x**3+x+1)*(x**3+x**2+1) (all irreducibles of degree dividing 3) |
| x**16 - x over F_2 | x*(x+1)*(x**2+x+1)*(x**4+x+1)*(x**4+x**3+1)*(x**4+x**3+x**2+x+1) (all irreducibles of degree dividing 4) |
| x**9 - x over F_3 | x*(x-1)*(x+1)*(x**2+1)*(x**2+x+2)*(x**2+2*x+2) (three linear and three quadratic irreducibles) |
| x**4 - x over F_2 | x*(x+1)*(x**2+x+1) (x**4 - x has the degree-2 irreducible x**2 + x + 1 and no quartic factor) |
| **Cyclotomic polynomials over F_p (p does not divide n): explicit factorizations** | |
| Phi_3(x) over F_2 | (x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 2, = ord_3(2)) |
| Phi_5(x) over F_2 | (x**4 + x**3 + x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 4, = ord_5(2)) |
| Phi_7(x) over F_2 | (x**3 + x**2 + 1) * (x**3 + x + 1) (coefficients mod 2; 2 irreducible factor(s) of degree 3, = ord_7(2)) |
| Phi_9(x) over F_2 | (x**6 + x**3 + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 6, = ord_9(2)) |
| Phi_11(x) over F_2 | (x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 10, = ord_11(2)) |
| Phi_13(x) over F_2 | (x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 12, = ord_13(2)) |
| Phi_15(x) over F_2 | (x**4 + x**3 + 1) * (x**4 + x + 1) (coefficients mod 2; 2 irreducible factor(s) of degree 4, = ord_15(2)) |
| Phi_17(x) over F_2 | (x**8 + x**5 + x**4 + x**3 + 1) * (x**8 + x**7 + x**6 + x**4 + x**2 + x + 1) (coefficients mod 2; 2 irreducible factor(s) of degree 8, = ord_17(2)) |
| Phi_19(x) over F_2 | (x**18 + x**17 + x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 18, = ord_19(2)) |
| Phi_21(x) over F_2 | (x**6 + x**5 + x**4 + x**2 + 1) * (x**6 + x**4 + x**2 + x + 1) (coefficients mod 2; 2 irreducible factor(s) of degree 6, = ord_21(2)) |
| Phi_23(x) over F_2 | (x**11 + x**10 + x**6 + x**5 + x**4 + x**2 + 1) * (x**11 + x**9 + x**7 + x**6 + x**5 + x + 1) (coefficients mod 2; 2 irreducible factor(s) of degree 11, = ord_23(2)) |
| Phi_25(x) over F_2 | (x**20 + x**15 + x**10 + x**5 + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 20, = ord_25(2)) |
| Phi_27(x) over F_2 | (x**18 + x**9 + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 18, = ord_27(2)) |
| Phi_29(x) over F_2 | (x**28 + x**27 + x**26 + x**25 + x**24 + x**23 + x**22 + x**21 + x**20 + x**19 + x**18 + x**17 + x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 28, = ord_29(2)) |
| Phi_31(x) over F_2 | (x**5 + x**3 + 1) * (x**5 + x**2 + 1) * (x**5 + x**4 + x**3 + x**2 + 1) * (x**5 + x**4 + x**3 + x + 1) * (x**5 + x**4 + x**2 + x + 1) * (x**5 + x**3 + x**2 + x + 1) (coefficients mod 2; 6 irreducible factor(s) of degree 5, = ord_31(2)) |
| Phi_2(x) over F_3 | (x + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 1, = ord_2(3)) |
| Phi_4(x) over F_3 | (x**2 + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 2, = ord_4(3)) |
| Phi_5(x) over F_3 | (x**4 + x**3 + x**2 + x + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 4, = ord_5(3)) |
| Phi_7(x) over F_3 | (x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 6, = ord_7(3)) |
| Phi_8(x) over F_3 | (x**2 + x + 2) * (x**2 + 2*x + 2) (coefficients mod 3; 2 irreducible factor(s) of degree 2, = ord_8(3)) |
| Phi_10(x) over F_3 | (x**4 + 2*x**3 + x**2 + 2*x + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 4, = ord_10(3)) |
| Phi_11(x) over F_3 | (x**5 + x**4 + 2*x**3 + x**2 + 2) * (x**5 + 2*x**3 + x**2 + 2*x + 2) (coefficients mod 3; 2 irreducible factor(s) of degree 5, = ord_11(3)) |
| Phi_13(x) over F_3 | (x**3 + x**2 + 2) * (x**3 + x**2 + x + 2) * (x**3 + 2*x + 2) * (x**3 + 2*x**2 + 2*x + 2) (coefficients mod 3; 4 irreducible factor(s) of degree 3, = ord_13(3)) |
| Phi_14(x) over F_3 | (x**6 + 2*x**5 + x**4 + 2*x**3 + x**2 + 2*x + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 6, = ord_14(3)) |
| Phi_3(x) over F_5 | (x**2 + x + 1) (coefficients mod 5; 1 irreducible factor(s) of degree 2, = ord_3(5)) |
| Phi_4(x) over F_5 | (x + 2) * (x + 3) (coefficients mod 5; 2 irreducible factor(s) of degree 1, = ord_4(5)) |
| Phi_6(x) over F_5 | (x**2 + 4*x + 1) (coefficients mod 5; 1 irreducible factor(s) of degree 2, = ord_6(5)) |
| Phi_7(x) over F_5 | (x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 5; 1 irreducible factor(s) of degree 6, = ord_7(5)) |
| Phi_8(x) over F_5 | (x**2 + 2) * (x**2 + 3) (coefficients mod 5; 2 irreducible factor(s) of degree 2, = ord_8(5)) |
| Phi_9(x) over F_5 | (x**6 + x**3 + 1) (coefficients mod 5; 1 irreducible factor(s) of degree 6, = ord_9(5)) |
| Phi_12(x) over F_5 | (x**2 + 2*x + 4) * (x**2 + 3*x + 4) (coefficients mod 5; 2 irreducible factor(s) of degree 2, = ord_12(5)) |
| Phi_3(x) over F_7 | (x + 3) * (x + 5) (coefficients mod 7; 2 irreducible factor(s) of degree 1, = ord_3(7)) |
| Phi_4(x) over F_7 | (x**2 + 1) (coefficients mod 7; 1 irreducible factor(s) of degree 2, = ord_4(7)) |
| Phi_5(x) over F_7 | (x**4 + x**3 + x**2 + x + 1) (coefficients mod 7; 1 irreducible factor(s) of degree 4, = ord_5(7)) |
| Phi_8(x) over F_7 | (x**2 + 3*x + 1) * (x**2 + 4*x + 1) (coefficients mod 7; 2 irreducible factor(s) of degree 2, = ord_8(7)) |
| Phi_9(x) over F_7 | (x**3 + 3) * (x**3 + 5) (coefficients mod 7; 2 irreducible factor(s) of degree 3, = ord_9(7)) |
| Phi_12(x) over F_7 | (x**2 + 2) * (x**2 + 4) (coefficients mod 7; 2 irreducible factor(s) of degree 2, = ord_12(7)) |
| **Cyclotomic polynomials over F_p when p divides n** | |
| Phi_4(x) over F_2 (p divides n) | (Phi_1(x))**2 (repeated factor; reduce Phi_1 by its own factorization mod 2) |
| Phi_6(x) over F_2 (p divides n) | (Phi_3(x))**1 (repeated factor; reduce Phi_3 by its own factorization mod 2) |
| Phi_8(x) over F_2 (p divides n) | (Phi_1(x))**4 (repeated factor; reduce Phi_1 by its own factorization mod 2) |
| Phi_9(x) over F_3 (p divides n) | (Phi_1(x))**6 (repeated factor; reduce Phi_1 by its own factorization mod 3) |
| Phi_10(x) over F_2 (p divides n) | (Phi_5(x))**1 (repeated factor; reduce Phi_5 by its own factorization mod 2) |
| Phi_12(x) over F_2 (p divides n) | (Phi_3(x))**2 (repeated factor; reduce Phi_3 by its own factorization mod 2) |
| Phi_12(x) over F_3 (p divides n) | (Phi_4(x))**2 (repeated factor; reduce Phi_4 by its own factorization mod 3) |
| Phi_15(x) over F_3 (p divides n) | (Phi_5(x))**2 (repeated factor; reduce Phi_5 by its own factorization mod 3) |
| Phi_15(x) over F_5 (p divides n) | (Phi_3(x))**4 (repeated factor; reduce Phi_3 by its own factorization mod 5) |
| Phi_18(x) over F_3 (p divides n) | (Phi_2(x))**6 (repeated factor; reduce Phi_2 by its own factorization mod 3) |
| Phi_20(x) over F_2 (p divides n) | (Phi_5(x))**2 (repeated factor; reduce Phi_5 by its own factorization mod 2) |
| Phi_20(x) over F_5 (p divides n) | (Phi_4(x))**4 (repeated factor; reduce Phi_4 by its own factorization mod 5) |
| Phi_25(x) over F_5 (p divides n) | (Phi_1(x))**20 (repeated factor; reduce Phi_1 by its own factorization mod 5) |
| Phi_27(x) over F_3 (p divides n) | (Phi_1(x))**18 (repeated factor; reduce Phi_1 by its own factorization mod 3) |
| Phi_14(x) over F_7 (p divides n) | (Phi_2(x))**6 (repeated factor; reduce Phi_2 by its own factorization mod 7) |
| Phi_21(x) over F_7 (p divides n) | (Phi_3(x))**6 (repeated factor; reduce Phi_3 by its own factorization mod 7) |
| Phi_30(x) over F_5 (p divides n) | (Phi_6(x))**4 (repeated factor; reduce Phi_6 by its own factorization mod 5) |
| **x**n - 1 over F_2 and F_3** | |
| x**3 - 1 over F_2 | (x + 1) * (x**2 + x + 1) (coefficients mod 2) |
| x**5 - 1 over F_2 | (x + 1) * (x**4 + x**3 + x**2 + x + 1) (coefficients mod 2) |
| x**7 - 1 over F_2 | (x + 1) * (x**3 + x**2 + 1) * (x**3 + x + 1) (coefficients mod 2) |
| x**9 - 1 over F_2 | (x + 1) * (x**2 + x + 1) * (x**6 + x**3 + 1) (coefficients mod 2) |
| x**15 - 1 over F_2 | (x + 1) * (x**2 + x + 1) * (x**4 + x**3 + 1) * (x**4 + x + 1) * (x**4 + x**3 + x**2 + x + 1) (coefficients mod 2) |
| x**17 - 1 over F_2 | (x + 1) * (x**8 + x**5 + x**4 + x**3 + 1) * (x**8 + x**7 + x**6 + x**4 + x**2 + x + 1) (coefficients mod 2) |
| x**21 - 1 over F_2 | (x + 1) * (x**2 + x + 1) * (x**3 + x**2 + 1) * (x**3 + x + 1) * (x**6 + x**5 + x**4 + x**2 + 1) * (x**6 + x**4 + x**2 + x + 1) (coefficients mod 2) |
| x**31 - 1 over F_2 | (x + 1) * (x**5 + x**3 + 1) * (x**5 + x**2 + 1) * (x**5 + x**4 + x**3 + x**2 + 1) * (x**5 + x**4 + x**3 + x + 1) * (x**5 + x**4 + x**2 + x + 1) * (x**5 + x**3 + x**2 + x + 1) (coefficients mod 2) |
| x**2 - 1 over F_3 | (x + 1) * (x + 2) (coefficients mod 3) |
| x**4 - 1 over F_3 | (x + 1) * (x + 2) * (x**2 + 1) (coefficients mod 3) |
| x**5 - 1 over F_3 | (x + 2) * (x**4 + x**3 + x**2 + x + 1) (coefficients mod 3) |
| x**8 - 1 over F_3 | (x + 1) * (x + 2) * (x**2 + 1) * (x**2 + x + 2) * (x**2 + 2*x + 2) (coefficients mod 3) |
| x**10 - 1 over F_3 | (x + 1) * (x + 2) * (x**4 + x**3 + x**2 + x + 1) * (x**4 + 2*x**3 + x**2 + 2*x + 1) (coefficients mod 3) |
| x**13 - 1 over F_3 | (x + 2) * (x**3 + x**2 + 2) * (x**3 + x**2 + x + 2) * (x**3 + 2*x + 2) * (x**3 + 2*x**2 + 2*x + 2) (coefficients mod 3) |
| **Structure theorems for finite fields** | |
| x**(q**n) - x over F_q | product of all monic irreducible polynomials over F_q whose degree divides n |
| Irreducible polynomial of degree 2 over F_2 | x**2 + x + 1 (unique); x**4 - x = x*(x + 1)*(x**2 + x + 1) over F_2 |
| Frobenius endomorphism a -> a**p | additive and multiplicative on any commutative ring of characteristic p; fixed field of x -> x**q on F_(q**n) is F_q |
| Roots of an irreducible polynomial over F_q | if alpha is a root of an irreducible f of degree d then the roots are alpha, alpha**q, ..., alpha**(q**(d-1)) (conjugates under Frobenius) |
| Primitive polynomial over F_2 degree 4 | x**4 + x + 1 and x**4 + x**3 + 1 (both primitive: root has order 15); x**4 + x**3 + x**2 + x + 1 is irreducible but not primitive (order 5) |
| Primitive polynomials over F_2, degrees 2 to 8 (one per degree) | x**2 + x + 1; x**3 + x + 1; x**4 + x + 1; x**5 + x**2 + 1; x**6 + x + 1; x**7 + x + 1; x**8 + x**4 + x**3 + x**2 + 1 |
| AES field polynomial x**8 + x**4 + x**3 + x + 1 | irreducible over F_2 (defines GF(2**8)), but x has order 51, not 255; x + 1 is a generator |
| Number of primitive polynomials, F_2, degrees 1..8 | phi(2**n - 1)/n = 1, 1, 2, 2, 6, 6, 18, 16 |
| Gauss formula for sum of degrees | sum_(d \| n) d*N_q(d) = q**n |
| Discriminant criterion mod p (Stickelberger) | for squarefree f of degree n over F_p with r irreducible factors, p odd: Disc(f) is a square in F_p iff n - r is even |
| Number of roots of x**n - 1 in F_q | gcd(n, q - 1) |
| Number of solutions of x**2 = a in F_p (p odd, a != 0) | 1 + (a/p) (Legendre symbol), i.e. 2 if a is a quadratic residue, 0 otherwise |
| Artin-Schreier polynomial x**p - x - a over F_p | irreducible for a != 0 (degree p extension F_(p**p)); over F_(p**n) irreducible iff the trace of a to F_p is nonzero |

Factorization over Q, R, C, Z[i] and Z[omega] Table:

| polynomial or ring | factorization |
|---|---|
| **Real and complex factorizations of x**n +- 1** | |
| x**n - 1 over C | prod_(k=0..n-1) (x - e**(2*pi*i*k/n)) |
| x**n + 1 over C | prod_(k=0..n-1) (x - e**(i*pi*(2*k+1)/n)) |
| x**5 - 1 over R | (x - 1)*(x**2 - 2*cos(2*pi/5)*x + 1)*(x**2 - 2*cos(4*pi/5)*x + 1) |
| x**6 - 1 over R | (x - 1)*(x + 1)*(x**2 + x + 1)*(x**2 - x + 1) |
| x**n - 1 over R, n odd | (x - 1) * prod_(k=1..(n-1)/2) (x**2 - 2*cos(2*pi*k/n)*x + 1) |
| x**n - 1 over R, n even | (x - 1)*(x + 1) * prod_(k=1..n/2-1) (x**2 - 2*cos(2*pi*k/n)*x + 1) |
| x**n + 1 over R, n even | prod_(k=0..n/2-1) (x**2 - 2*cos((2*k+1)*pi/n)*x + 1) |
| x**n + 1 over R, n odd | (x + 1) * prod_(k=0..(n-3)/2) (x**2 - 2*cos((2*k+1)*pi/n)*x + 1) |
| x**6 + 1 over R | (x**2 + 1)*(x**2 - sqrt(3)*x + 1)*(x**2 + sqrt(3)*x + 1) |
| x**8 + 1 over R | prod_(k=0..3) (x**2 - 2*cos((2*k+1)*pi/8)*x + 1) |
| x**8 + 1 over Q(sqrt(2)) | (x**4 + sqrt(2)*x**2 + 1)*(x**4 - sqrt(2)*x**2 + 1) |
| x**8 + 1 over Q | irreducible (equals Phi_16(x)) |
| x**4 + 1 over R and Q(sqrt(2)) | (x**2 + sqrt(2)*x + 1)*(x**2 - sqrt(2)*x + 1) |
| x**4 + 1 over Q(i) | (x**2 - i)*(x**2 + i) |
| x**4 + 1 over Q(sqrt(-2)) | (x**2 + sqrt(-2)*x - 1)*(x**2 - sqrt(-2)*x - 1) |
| x**4 + 1 over Q(zeta_8) and C | prod over the four primitive 8th roots zeta of (x - zeta); zeta_8 = e**(i*pi/4) = (1 + i)/sqrt(2) |
| x**4 + 1 over Q(omega) = Q(sqrt(-3)) | irreducible (Q(zeta_8) and Q(sqrt(-3)) intersect in Q) |
| x**5 - 1 over Q(sqrt(5)) | (x - 1)*(x**2 + ((1 + sqrt(5))/2)*x + 1)*(x**2 + ((1 - sqrt(5))/2)*x + 1) |
| Phi_5(x) over Q(sqrt(5)) | (x**2 + ((1 + sqrt(5))/2)*x + 1)*(x**2 + ((1 - sqrt(5))/2)*x + 1) |
| Phi_12(x) over R and Q(sqrt(3)) | x**4 - x**2 + 1 = (x**2 - sqrt(3)*x + 1)*(x**2 + sqrt(3)*x + 1) |
| Phi_n over R (n >= 3) | prod over 1 <= k < n/2, gcd(k, n) = 1 of (x**2 - 2*cos(2*pi*k/n)*x + 1) |
| Real Fundamental Theorem of Algebra | every real polynomial factors over R into linear and irreducible quadratic factors; non-real roots occur in conjugate pairs |
| Conjugate Root Theorem | for real coefficients a + b*i is a root iff a - b*i is a root with equal multiplicity; for rational coefficients and square-free d, a + b*sqrt(d) is a root iff a - b*sqrt(d) is a root |
| **Gaussian integers Z[i] and Eisenstein integers Z[omega]** | |
| Gaussian prime p = 2 | 2 = -i*(1 + i)**2 (ramified) |
| Gaussian prime p = 1 mod 4 | splits: p = (a + b*i)*(a - b*i) with a**2 + b**2 = p; 5 = (2 + i)*(2 - i); 13 = (3 + 2*i)*(3 - 2*i); 17 = (4 + i)*(4 - i) |
| Gaussian prime p = 3 mod 4 | inert: p stays prime in Z[i] (3, 7, 11, 19, ...) |
| Gaussian norm | N(a + b*i) = a**2 + b**2; a Gaussian integer is prime iff its norm is a rational prime or it is an associate of a rational prime q = 3 mod 4 |
| Eisenstein prime p = 3 | 3 = -w**2*(1 - w)**2 (ramified), w = e**(2*pi*i/3) |
| Eisenstein prime p = 1 mod 3 | splits: 7 = (3 + w)*(3 + w**2); 13 = (4 + w)*(4 + w**2) |
| Eisenstein prime p = 2 mod 3 | inert (2, 5, 11, 17, ...) |
| Eisenstein norm | N(a + b*w) = a**2 - a*b + b**2 |
| Failure of unique factorization in Z[sqrt(-5)] | 6 = 2*3 = (1 + sqrt(-5))*(1 - sqrt(-5)) with all four factors irreducible and non-associate |
| Euclidean quadratic rings | Z[i], Z[w], Z[sqrt(-2)], Z[sqrt(2)], Z[(1 + sqrt(-7))/2] are norm-Euclidean (hence UFDs); the class-number-one imaginary quadratic fields have d = -1, -2, -3, -7, -11, -19, -43, -67, -163 |
| Factorization of x**2 + 1 | (x - i)*(x + i) in Z[i]; irreducible in Z[omega] and in Z[sqrt(2)] |
| Factorization of x**2 + x + 1 | (x - w)*(x - w**2) in Z[omega]; irreducible over Z[i] |

==================== CYCLOTOMIC TABLES, POWER-SUM AND POWER-DIFFERENCE FACTORIZATIONS, SPECIAL POLYNOMIAL FAMILIES (CHEBYSHEV, DICKSON, FIBONACCI, LUCAS) & CUBIC/QUARTIC RESOLVENT FACTORIZATIONS ====================

Zsigmondy's Theorem: for coprime integers a > b >= 1 and n >= 2, a**n - b**n has a prime divisor not dividing a**k - b**k for any k < n, except (a, b, n) = (2, 1, 6) and n = 2 with a + b a power of 2
Prime Divisors of Cyclotomic Values: if a prime p divides Phi_n(a) and p does not divide n, then ord_p(a) = n, so p = 1 (mod n); hence there are infinitely many primes congruent to 1 modulo n
Cyclotomic Values at Roots of Unity: Phi_n(1) = p if n = p**k, 1 if n has two distinct prime factors, 0 if n = 1; Phi_n(-1) = 1 for odd n >= 3, Phi_2(-1) = 0, Phi_(2**k)(-1) = 2 for k >= 2
Primitive Root Sums: the sum of the primitive n-th roots of unity is mu(n) (the x**(phi(n)-1) coefficient of Phi_n is -mu(n)); their product is 1 for n >= 3 and -1 for n = 2
Chebyshev Composition & Factor Structure: T_m(T_n(x)) = T_(m*n)(x); U_(m*n-1)(x) = U_(m-1)(T_n(x))*U_(n-1)(x); T_n has n simple real zeros in (-1, 1) at cos((2k-1)*pi/(2n))
Dickson Polynomials: D_n(x, a) is defined by D_n(y + a/y, a) = y**n + (a/y)**n, with D_0 = 2, D_1 = x, D_n = x*D_(n-1) - a*D_(n-2); for a = 1, D_n(x, 1) = 2*T_n(x/2); D_n(x, a) permutes F_q iff gcd(n, q**2 - 1) = 1 (a != 0)
Fibonacci and Lucas Polynomials: F_n(x) = (alpha**n - beta**n)/(alpha - beta) and L_n(x) = alpha**n + beta**n with alpha, beta = (x +- sqrt(x**2 + 4))/2; F_m divides F_n iff m divides n; gcd(F_m, F_n) = F_gcd(m, n); F_(2n) = F_n*L_n
Cardano-Vieta Factorization Principle: the depressed cubic t**3 + p*t + q factors over C as (t - u - v)*(t - w*u - w**2*v)*(t - w**2*u - w*v) where 3*u*v = -p and u**3 + v**3 = -q (w = e**(2*pi*i/3)); u**3, v**3 are the roots of z**2 + q*z - p**3/27
Quartic Galois Group via Resolvent Cubic: for an irreducible quartic over Q with resolvent cubic R: Gal = S4 if R is irreducible and Disc is not a square; A4 if R is irreducible and Disc is a square; V4 if R splits completely over Q; D4 or C4 if R has exactly one rational root (C4 iff the quartic splits over Q(sqrt(Disc)))

Cyclotomic Polynomial Table:

| polynomial | explicit form or property |
|---|---|
| **Phi_n(x) for n = 1..30 (integer coefficients)** | |
| Phi_1(x) | x - 1 (degree phi(1) = 1) |
| Phi_2(x) | x + 1 (degree phi(2) = 1) |
| Phi_3(x) | x**2 + x + 1 (degree phi(3) = 2) |
| Phi_4(x) | x**2 + 1 (degree phi(4) = 2) |
| Phi_5(x) | x**4 + x**3 + x**2 + x + 1 (degree phi(5) = 4) |
| Phi_6(x) | x**2 - x + 1 (degree phi(6) = 2) |
| Phi_7(x) | x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(7) = 6) |
| Phi_8(x) | x**4 + 1 (degree phi(8) = 4) |
| Phi_9(x) | x**6 + x**3 + 1 (degree phi(9) = 6) |
| Phi_10(x) | x**4 - x**3 + x**2 - x + 1 (degree phi(10) = 4) |
| Phi_11(x) | x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(11) = 10) |
| Phi_12(x) | x**4 - x**2 + 1 (degree phi(12) = 4) |
| Phi_13(x) | x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(13) = 12) |
| Phi_14(x) | x**6 - x**5 + x**4 - x**3 + x**2 - x + 1 (degree phi(14) = 6) |
| Phi_15(x) | x**8 - x**7 + x**5 - x**4 + x**3 - x + 1 (degree phi(15) = 8) |
| Phi_16(x) | x**8 + 1 (degree phi(16) = 8) |
| Phi_17(x) | x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(17) = 16) |
| Phi_18(x) | x**6 - x**3 + 1 (degree phi(18) = 6) |
| Phi_19(x) | x**18 + x**17 + x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(19) = 18) |
| Phi_20(x) | x**8 - x**6 + x**4 - x**2 + 1 (degree phi(20) = 8) |
| Phi_21(x) | x**12 - x**11 + x**9 - x**8 + x**6 - x**4 + x**3 - x + 1 (degree phi(21) = 12) |
| Phi_22(x) | x**10 - x**9 + x**8 - x**7 + x**6 - x**5 + x**4 - x**3 + x**2 - x + 1 (degree phi(22) = 10) |
| Phi_23(x) | x**22 + x**21 + x**20 + x**19 + x**18 + x**17 + x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(23) = 22) |
| Phi_24(x) | x**8 - x**4 + 1 (degree phi(24) = 8) |
| Phi_25(x) | x**20 + x**15 + x**10 + x**5 + 1 (degree phi(25) = 20) |
| Phi_26(x) | x**12 - x**11 + x**10 - x**9 + x**8 - x**7 + x**6 - x**5 + x**4 - x**3 + x**2 - x + 1 (degree phi(26) = 12) |
| Phi_27(x) | x**18 + x**9 + 1 (degree phi(27) = 18) |
| Phi_28(x) | x**12 - x**10 + x**8 - x**6 + x**4 - x**2 + 1 (degree phi(28) = 12) |
| Phi_29(x) | x**28 + x**27 + x**26 + x**25 + x**24 + x**23 + x**22 + x**21 + x**20 + x**19 + x**18 + x**17 + x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(29) = 28) |
| Phi_30(x) | x**8 + x**7 - x**5 - x**4 - x**3 + x + 1 (degree phi(30) = 8) |
| **x**n - 1 = product of Phi_d over d dividing n, n = 2..30** | |
| x**2 - 1 | Phi_1(x) * Phi_2(x) |
| x**3 - 1 | Phi_1(x) * Phi_3(x) |
| x**4 - 1 | Phi_1(x) * Phi_2(x) * Phi_4(x) |
| x**5 - 1 | Phi_1(x) * Phi_5(x) |
| x**6 - 1 | Phi_1(x) * Phi_2(x) * Phi_3(x) * Phi_6(x) |
| x**7 - 1 | Phi_1(x) * Phi_7(x) |
| x**8 - 1 | Phi_1(x) * Phi_2(x) * Phi_4(x) * Phi_8(x) |
| x**9 - 1 | Phi_1(x) * Phi_3(x) * Phi_9(x) |
| x**10 - 1 | Phi_1(x) * Phi_2(x) * Phi_5(x) * Phi_10(x) |
| x**11 - 1 | Phi_1(x) * Phi_11(x) |
| x**12 - 1 | Phi_1(x) * Phi_2(x) * Phi_3(x) * Phi_4(x) * Phi_6(x) * Phi_12(x) |
| x**13 - 1 | Phi_1(x) * Phi_13(x) |
| x**14 - 1 | Phi_1(x) * Phi_2(x) * Phi_7(x) * Phi_14(x) |
| x**15 - 1 | Phi_1(x) * Phi_3(x) * Phi_5(x) * Phi_15(x) |
| x**16 - 1 | Phi_1(x) * Phi_2(x) * Phi_4(x) * Phi_8(x) * Phi_16(x) |
| x**17 - 1 | Phi_1(x) * Phi_17(x) |
| x**18 - 1 | Phi_1(x) * Phi_2(x) * Phi_3(x) * Phi_6(x) * Phi_9(x) * Phi_18(x) |
| x**19 - 1 | Phi_1(x) * Phi_19(x) |
| x**20 - 1 | Phi_1(x) * Phi_2(x) * Phi_4(x) * Phi_5(x) * Phi_10(x) * Phi_20(x) |
| x**21 - 1 | Phi_1(x) * Phi_3(x) * Phi_7(x) * Phi_21(x) |
| x**22 - 1 | Phi_1(x) * Phi_2(x) * Phi_11(x) * Phi_22(x) |
| x**23 - 1 | Phi_1(x) * Phi_23(x) |
| x**24 - 1 | Phi_1(x) * Phi_2(x) * Phi_3(x) * Phi_4(x) * Phi_6(x) * Phi_8(x) * Phi_12(x) * Phi_24(x) |
| x**25 - 1 | Phi_1(x) * Phi_5(x) * Phi_25(x) |
| x**26 - 1 | Phi_1(x) * Phi_2(x) * Phi_13(x) * Phi_26(x) |
| x**27 - 1 | Phi_1(x) * Phi_3(x) * Phi_9(x) * Phi_27(x) |
| x**28 - 1 | Phi_1(x) * Phi_2(x) * Phi_4(x) * Phi_7(x) * Phi_14(x) * Phi_28(x) |
| x**29 - 1 | Phi_1(x) * Phi_29(x) |
| x**30 - 1 | Phi_1(x) * Phi_2(x) * Phi_3(x) * Phi_5(x) * Phi_6(x) * Phi_10(x) * Phi_15(x) * Phi_30(x) |
| **Structural identities for cyclotomic polynomials** | |
| Definition Phi_n(x) | prod over 1 <= k <= n with gcd(k, n) = 1 of (x - e**(2*pi*i*k/n)) |
| Moebius form Phi_n(x) | prod_(d \| n) (x**d - 1)**mu(n/d) |
| Prime n = p Phi_p(x) | 1 + x + ... + x**(p-1) = (x**p - 1)/(x - 1) |
| Prime power n = p**k Phi_(p**k)(x) | Phi_p(x**(p**(k-1))) = (x**(p**k) - 1)/(x**(p**(k-1)) - 1); e.g. Phi_8 = x**4 + 1, Phi_9 = x**6 + x**3 + 1, Phi_16 = x**8 + 1, Phi_27 = x**18 + x**9 + 1 |
| n = 2**k, k >= 1 Phi_(2**k)(x) | x**(2**(k-1)) + 1 |
| n = 2*m, m odd >= 3 Phi_(2*m)(x) | Phi_m(-x) |
| Phi_n(x) with p \| n, n = p*m Phi_(p*m)(x) | Phi_m(x**p) |
| Phi_n(x) with p nmid n Phi_(p*n)(x) | Phi_n(x**p)/Phi_n(x) |
| Radical form Phi_n(x) | Phi_(rad(n))(x**(n/rad(n))) |
| Reciprocity x**phi(n) * Phi_n(1/x) | Phi_n(x) for n >= 2 (palindromic coefficients) |
| Degree & constant term | deg Phi_n = phi(n); Phi_n(0) = 1 for n >= 2; Phi_1(0) = -1 |
| Euler totient identity sum_(d \| n) phi(d) | n (take degrees in x**n - 1 = prod Phi_d) |
| Phi_n(x) at x = 1 and at x = -1 | see the cyclotomic-value rules: Phi_n(1) is p for prime powers, 1 otherwise (n >= 2) |
| Phi_n(x**2) for odd n >= 3 | Phi_n(x)*Phi_(2*n)(x) = Phi_n(x)*Phi_n(-x) (n >= 3 odd) |
| Cyclotomic coefficient pattern Phi_105(x) | first cyclotomic polynomial with a coefficient not in {-1, 0, 1}: x**7 coefficient is -2, deg 48 |
| Cyclotomic polynomial and Chebyshev polynomial Phi_n(x) for n >= 3 | x**(phi(n)/2) * psi_n(x + 1/x) with psi_n the minimal polynomial of 2*cos(2*pi/n) (degree phi(n)/2) |
| Minimal polynomial of 2*cos(2*pi/n) | degree phi(n)/2; 2*cos(2*pi/5) = (sqrt(5) - 1)/2 satisfies y**2 + y - 1 = 0; 2*cos(2*pi/7) satisfies y**3 + y**2 - 2*y - 1 = 0 |
| Gauss periods for p = 5 | zeta + zeta**4 = (sqrt(5) - 1)/2 and zeta**2 + zeta**3 = -(1 + sqrt(5))/2 for zeta = e**(2*pi*i/5), the roots of y**2 + y - 1 |
| **a**n - b**n and a**n + b**n as products of homogenized cyclotomic polynomials** | |
| a**2 - b**2 | (a - b) * (a + b) |
| a**3 - b**3 | (a - b) * (a**2 + a*b + b**2) |
| a**4 - b**4 | (a - b) * (a + b) * (a**2 + b**2) |
| a**5 - b**5 | (a - b) * (a**4 + a**3*b + a**2*b**2 + a*b**3 + b**4) |
| a**6 - b**6 | (a - b) * (a + b) * (a**2 + a*b + b**2) * (a**2 - a*b + b**2) |
| a**7 - b**7 | (a - b) * (a**6 + a**5*b + a**4*b**2 + a**3*b**3 + a**2*b**4 + a*b**5 + b**6) |
| a**8 - b**8 | (a - b) * (a + b) * (a**2 + b**2) * (a**4 + b**4) |
| a**9 - b**9 | (a - b) * (a**2 + a*b + b**2) * (a**6 + a**3*b**3 + b**6) |
| a**10 - b**10 | (a - b) * (a + b) * (a**4 + a**3*b + a**2*b**2 + a*b**3 + b**4) * (a**4 - a**3*b + a**2*b**2 - a*b**3 + b**4) |
| a**11 - b**11 | (a - b) * (a**10 + a**9*b + a**8*b**2 + a**7*b**3 + a**6*b**4 + a**5*b**5 + a**4*b**6 + a**3*b**7 + a**2*b**8 + a*b**9 + b**10) |
| a**12 - b**12 | (a - b) * (a + b) * (a**2 + a*b + b**2) * (a**2 + b**2) * (a**2 - a*b + b**2) * (a**4 - a**2*b**2 + b**4) |
| a**2 + b**2 | (a**2 + b**2) |
| a**3 + b**3 | (a + b) * (a**2 - a*b + b**2) |
| a**4 + b**4 | (a**4 + b**4) |
| a**5 + b**5 | (a + b) * (a**4 - a**3*b + a**2*b**2 - a*b**3 + b**4) |
| a**6 + b**6 | (a**2 + b**2) * (a**4 - a**2*b**2 + b**4) |
| a**7 + b**7 | (a + b) * (a**6 - a**5*b + a**4*b**2 - a**3*b**3 + a**2*b**4 - a*b**5 + b**6) |
| a**8 + b**8 | (a**8 + b**8) |
| a**9 + b**9 | (a + b) * (a**2 - a*b + b**2) * (a**6 - a**3*b**3 + b**6) |
| a**10 + b**10 | (a**2 + b**2) * (a**8 - a**6*b**2 + a**4*b**4 - a**2*b**6 + b**8) |
| a**11 + b**11 | (a + b) * (a**10 - a**9*b + a**8*b**2 - a**7*b**3 + a**6*b**4 - a**5*b**5 + a**4*b**6 - a**3*b**7 + a**2*b**8 - a*b**9 + b**10) |
| a**12 + b**12 | (a**4 + b**4) * (a**8 - a**4*b**4 + b**8) |
| a**n - b**n for n odd | (a - b)*(a**(n-1) + a**(n-2)*b + ... + b**(n-1)) and a**n + b**n = (a + b)*(a**(n-1) - a**(n-2)*b + ... + b**(n-1)) |
| a**n + b**n for n = 2**k * m (m odd) | a**(2**k*m) + b**(2**k*m) = prod_(d \| m) Phi_(2**(k+1)*d)(a, b) |
| a**(2*n) - b**(2*n) | (a**n - b**n)*(a**n + b**n) |
| a**3 + b**3 over Z | (a + b)*(a**2 - a*b + b**2) (second factor irreducible over R) |
| a**6 - b**6 over Z | (a - b)*(a + b)*(a**2 + a*b + b**2)*(a**2 - a*b + b**2) |
| a**12 - b**12 over Z | (a - b)*(a + b)*(a**2 + b**2)*(a**2 + a*b + b**2)*(a**2 - a*b + b**2)*(a**4 - a**2*b**2 + b**4) |
| Aurifeuillian 2**10 + 1 = 1025 | (2**5 + 2**3 + 1)*(2**5 - 2**3 + 1) = 41*25 |

Orthogonal & Recurrent Polynomial Factorization Table:

| polynomial family | explicit form, zeros or factorization |
|---|---|
| **Chebyshev polynomials of the first and second kind** | |
| T_0(x) | 1 (cos(0*t) = T_0(cos t)) |
| T_1(x) | x (cos(1*t) = T_1(cos t)) |
| T_2(x) | 2*x**2 - 1 (cos(2*t) = T_2(cos t)) |
| T_3(x) | 4*x**3 - 3*x (cos(3*t) = T_3(cos t)) |
| T_4(x) | 8*x**4 - 8*x**2 + 1 (cos(4*t) = T_4(cos t)) |
| T_5(x) | 16*x**5 - 20*x**3 + 5*x (cos(5*t) = T_5(cos t)) |
| T_6(x) | 32*x**6 - 48*x**4 + 18*x**2 - 1 (cos(6*t) = T_6(cos t)) |
| T_7(x) | 64*x**7 - 112*x**5 + 56*x**3 - 7*x (cos(7*t) = T_7(cos t)) |
| T_8(x) | 128*x**8 - 256*x**6 + 160*x**4 - 32*x**2 + 1 (cos(8*t) = T_8(cos t)) |
| U_0(x) | 1 (sin(1*t) = sin(t)*U_0(cos t)) |
| U_1(x) | 2*x (sin(2*t) = sin(t)*U_1(cos t)) |
| U_2(x) | 4*x**2 - 1 (sin(3*t) = sin(t)*U_2(cos t)) |
| U_3(x) | 8*x**3 - 4*x (sin(4*t) = sin(t)*U_3(cos t)) |
| U_4(x) | 16*x**4 - 12*x**2 + 1 (sin(5*t) = sin(t)*U_4(cos t)) |
| U_5(x) | 32*x**5 - 32*x**3 + 6*x (sin(6*t) = sin(t)*U_5(cos t)) |
| U_6(x) | 64*x**6 - 80*x**4 + 24*x**2 - 1 (sin(7*t) = sin(t)*U_6(cos t)) |
| U_7(x) | 128*x**7 - 192*x**5 + 80*x**3 - 8*x (sin(8*t) = sin(t)*U_7(cos t)) |
| U_8(x) | 256*x**8 - 448*x**6 + 240*x**4 - 40*x**2 + 1 (sin(9*t) = sin(t)*U_8(cos t)) |
| T_n(x) as a product over its zeros | 2**(n-1) * prod_(k=1..n) (x - cos((2*k-1)*pi/(2*n))) |
| U_n(x) as a product over its zeros | 2**n * prod_(k=1..n) (x - cos(k*pi/(n+1))) |
| Chebyshev recurrence | T_(n+1)(x) = 2*x*T_n(x) - T_(n-1)(x); U_(n+1)(x) = 2*x*U_n(x) - U_(n-1)(x) (T_0 = 1, T_1 = x, U_0 = 1, U_1 = 2*x) |
| Pell identity for Chebyshev T_n(x)**2 - (x**2 - 1)*U_(n-1)(x)**2 | 1 |
| Product-to-sum for Chebyshev T_m*T_n | (T_(m+n) + T_(abs(m-n)))/2 |
| Composition T_m(T_n(x)) | T_(m*n)(x) |
| Derivative relation d/dx T_n(x) | n*U_(n-1)(x) |
| Chebyshev in factored form with hyperbolic argument T_n(cosh t) | cosh(n*t); for x > 1: T_n(x) = cosh(n*acosh(x)) |
| Chebyshev generating functions | sum_(n>=0) T_n(x)*s**n = (1 - x*s)/(1 - 2*x*s + s**2); sum_(n>=0) U_n(x)*s**n = 1/(1 - 2*x*s + s**2) (abs(s) < 1, abs(x) <= 1) |
| Chebyshev explicit sum T_n(x) | (n/2) * sum_(k=0..floor(n/2)) (-1)**k * (n-k-1)!/(k! * (n-2*k)!) * (2*x)**(n-2*k) (n >= 1) |
| Chebyshev as determinants | U_n(x) = det of the n x n tridiagonal matrix with 2*x on the diagonal and 1 on both off-diagonals |
| Chebyshev in Cardano form (cubic) | 4*x**3 - 3*x = cos(3*t) with x = cos(t); T_3(x) = 4*x**3 - 3*x |
| **Dickson polynomials** | |
| Dickson D_2(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n) | x**2 - 2*a |
| Dickson D_3(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n) | x**3 - 3*x*a |
| Dickson D_4(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n) | x**4 - 4*x**2*a + 2*a**2 |
| Dickson D_5(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n) | x**5 - 5*x**3*a + 5*x*a**2 |
| Dickson D_6(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n) | x**6 - 6*x**4*a + 9*x**2*a**2 - 2*a**3 |
| Dickson D_7(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n) | x**7 - 7*x**5*a + 14*x**3*a**2 - 7*x*a**3 |
| Dickson D_8(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n) | x**8 - 8*x**6*a + 20*x**4*a**2 - 16*x**2*a**3 + 2*a**4 |
| Dickson polynomial with a = 1 D_n(x, 1) | 2*T_n(x/2) |
| Dickson product formula D_n(x, a) | prod_(k=1..n) (x - 2*sqrt(a)*cos((2*k-1)*pi/(2*n))) |
| Dickson multiplicativity D_m(D_n(x, a), a**n) | D_(m*n)(x, a) |
| Dickson factorization of x**n + y**n (a = x*y, s = x + y) | D_n(s, x*y) |
| **Fibonacci and Lucas polynomials** | |
| Fibonacci polynomial F_1(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2)) | 1 |
| Fibonacci polynomial F_2(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2)) | x |
| Fibonacci polynomial F_3(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2)) | x**2 + 1 |
| Fibonacci polynomial F_4(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2)) | x**3 + 2*x |
| Fibonacci polynomial F_5(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2)) | x**4 + 3*x**2 + 1 |
| Fibonacci polynomial F_6(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2)) | x**5 + 4*x**3 + 3*x |
| Fibonacci polynomial F_7(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2)) | x**6 + 5*x**4 + 6*x**2 + 1 |
| Fibonacci polynomial F_8(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2)) | x**7 + 6*x**5 + 10*x**3 + 4*x |
| Lucas polynomial L_2(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2)) | x**2 + 2 |
| Lucas polynomial L_3(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2)) | x**3 + 3*x |
| Lucas polynomial L_4(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2)) | x**4 + 4*x**2 + 2 |
| Lucas polynomial L_5(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2)) | x**5 + 5*x**3 + 5*x |
| Lucas polynomial L_6(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2)) | x**6 + 6*x**4 + 9*x**2 + 2 |
| Lucas polynomial L_7(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2)) | x**7 + 7*x**5 + 14*x**3 + 7*x |
| Lucas polynomial L_8(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2)) | x**8 + 8*x**6 + 20*x**4 + 16*x**2 + 2 |
| Fibonacci polynomial in factored form F_n(x) | prod_(k=1..n-1) (x - 2*i*cos(k*pi/n)) |
| Lucas polynomial in factored form L_n(x) | prod_(k=1..n) (x - 2*i*cos((2*k-1)*pi/(2*n))) |
| Binet form for F_n(x) | (alpha**n - beta**n)/(alpha - beta), alpha, beta = (x +- sqrt(x**2 + 4))/2 |
| Binet form for L_n(x) | alpha**n + beta**n |
| Doubling identity F_(2*n)(x) | F_n(x)*L_n(x) |
| Cassini identity F_(n+1)(x)*F_(n-1)(x) - F_n(x)**2 | (-1)**n |
| Lucas-Fibonacci square identity L_n(x)**2 - (x**2 + 4)*F_n(x)**2 | 4*(-1)**n |
| Fibonacci numbers F_n(1) and Lucas numbers L_n(1) | 1, 1, 2, 3, 5, 8, 13, 21, 34, 55 and 1, 3, 4, 7, 11, 18, 29, 47, 76, 123 |
| Pell numbers F_n(2) and Pell-Lucas numbers | 0, 1, 2, 5, 12, 29, 70, 169 for F_n(2), n = 0..7; L_n(2) = 2, 2, 6, 14, 34, 82 for n = 0..5 |
| gcd of Fibonacci polynomials | gcd(F_m(x), F_n(x)) = F_gcd(m, n)(x); F_m divides F_n iff m divides n |
| Fibonacci polynomial in terms of Chebyshev | F_(n+1)(x) = i**(-n) * U_n(i*x/2) |
| Lucas polynomial in terms of Chebyshev | L_n(x) = 2*i**(-n)*T_n(i*x/2) |
| Fibonacci closed form with trig argument (x = 2*i*cos t) | F_n(2*i*cos(t)) = i**(n-1) * sin(n*t)/sin(t) |
| **Cardano, Descartes and Ferrari factorization identities** | |
| Cardano-Vieta factorization of t**3 + p*t + q | (t - u - v)*(t - w*u - w**2*v)*(t - w**2*u - w*v) with p = -3*u*v, q = -(u**3 + v**3), w = e**(2*pi*i/3) |
| Cube-sum identity behind Cardano a**3 + b**3 + c**3 - 3*a*b*c | (a + b + c)*(a + w*b + w**2*c)*(a + w**2*b + w*c); setting a = u, b = v, c = -t recovers the factorization above |
| Descartes' quartic factorization t**4 + p*t**2 + q*t + r | (t**2 + u*t + v)*(t**2 - u*t + w) with v + w = p + u**2, w - v = q/u, v*w = r |
| Descartes resolvent cubic for z = u**2 | z**3 + 2*p*z**2 + (p**2 - 4*r)*z - q**2 = 0 |
| Ferrari completion t**4 + p*t**2 + q*t + r | (t**2 + p/2 + m)**2 - (2*m*t**2 - q*t + m**2 + m*p + p**2/4 - r) for every m |
| Ferrari resolvent cubic (the right side is a perfect square in t) | 8*m**3 + 8*p*m**2 + (2*p**2 - 8*r)*m - q**2 = 0 (discriminant q**2 - 8*m*(m**2 + m*p + p**2/4 - r) = 0) |
| Euler's quartic resolvent roots | for t**4 + p*t**2 + q*t + r with roots t_1..t_4 (sum 0): (t_1 + t_2)*(t_3 + t_4) etc. are minus the roots of the resolvent cubic in the variable z = (t_1 + t_2)**2: z**3 + 2*p*z**2 + (p**2 - 4*r)*z - q**2 = 0 (same cubic as Descartes with u = t_1 + t_2) |
| Quartic Galois group via the resolvent | S4 / A4 / D4 / C4 / V4 by the Kappe-Warren criterion (see the structural rule above) |
| Ferrari quadratic factors (m a root of the resolvent, m != 0) | t**4 + p*t**2 + q*t + r = (t**2 + sqrt(2*m)*t + p/2 + m - q/(2*sqrt(2*m)))*(t**2 - sqrt(2*m)*t + p/2 + m + q/(2*sqrt(2*m))) |
| Lagrange resolvents of a cubic with roots x_1, x_2, x_3 (w = e**(2*pi*i/3)) | L_1 = x_1 + w*x_2 + w**2*x_3, L_2 = x_1 + w**2*x_2 + w*x_3 with L_1*L_2 = e_1**2 - 3*e_2 and L_1**3 + L_2**3 = 2*e_1**3 - 9*e_1*e_2 + 27*e_3; then x_1 = (e_1 + L_1 + L_2)/3 |

==================== TRIGONOMETRIC, HYPERBOLIC & EXPONENTIAL EXPANSIONS, MULTIPLE-ANGLE FORMULAS, SUMS/PRODUCTS, INFINITE PRODUCTS & COMPLEX EXPANSIONS ====================

Euler's Formula: e**(i*x) = cos(x) + i*sin(x) for all complex x; cos(x) = (e**(i*x) + e**(-i*x))/2, sin(x) = (e**(i*x) - e**(-i*x))/(2*i)
De Moivre's Theorem: (cos(x) + i*sin(x))**n = cos(n*x) + i*sin(n*x) for integer n (real x); the n-th roots of z = r*e**(i*theta) are r**(1/n)*e**(i*(theta + 2*pi*k)/n), k = 0..n-1
Binomial Multiple-Angle Formulas: cos(n*x) = sum_(k=0..floor(n/2)) (-1)**k * C(n, 2k) * cos(x)**(n-2k) * sin(x)**(2k); sin(n*x) = sum_(k=0..floor((n-1)/2)) (-1)**k * C(n, 2k+1) * cos(x)**(n-2k-1) * sin(x)**(2k+1)
Chebyshev Link: cos(n*x) = T_n(cos x); sin(n*x) = sin(x)*U_(n-1)(cos x); cosh(n*x) = T_n(cosh x); sinh(n*x) = sinh(x)*U_(n-1)(cosh x)
Osborn's Rule: a trigonometric identity becomes the hyperbolic identity after replacing cos by cosh, sin by sinh and every product of two sines (or implicit sine squares, e.g. in tan**2) by minus the product of the corresponding sinh factors
Power-Reduction Formula (Cosine): cos(x)**n = 2**(1-n) * sum_(k=0..ceil(n/2)-1) C(n, k) * cos((n-2k)*x) + (C(n, n/2)/2**n if n even); sin(x)**(2m) = 4**(-m) * (C(2m, m) + 2*sum_(k=1..m) (-1)**k * C(2m, m-k) * cos(2*k*x))
Dirichlet Kernel: 1/2 + sum_(k=1..n) cos(k*x) = sin((n + 1/2)*x) / (2*sin(x/2)) for x not a multiple of 2*pi
Weierstrass (Half-Angle Tangent) Substitution: with t = tan(x/2): sin(x) = 2*t/(1 + t**2), cos(x) = (1 - t**2)/(1 + t**2), tan(x) = 2*t/(1 - t**2), dx = 2*dt/(1 + t**2)
Mittag-Leffler / Euler Partial Fractions: pi*cot(pi*z) = 1/z + sum_(n=1..inf) 2*z/(z**2 - n**2); pi/sin(pi*z) = 1/z + sum_(n=1..inf) (-1)**n * 2*z/(z**2 - n**2); pi**2/sin(pi*z)**2 = sum_(n in Z) 1/(z - n)**2 (z not an integer)
Weierstrass Factorization Theorem: an entire function f with zeros a_n (multiplicity counted) and f(0) != 0 is f(z) = e**(g(z)) * prod_n E_(p_n)(z/a_n), where E_p(u) = (1 - u)*exp(u + u**2/2 + ... + u**p/p) and g is entire, with sum (r/abs(a_n))**(p_n+1) < inf for every r
Hadamard Factorization: an entire function of finite order rho has genus at most rho and f(z) = z**m * e**(P(z)) * prod_n E_p(z/a_n) with deg P <= rho and p = floor(rho)
Jacobi Triple Product: prod_(m=1..inf) (1 - q**(2m))*(1 + z*q**(2m-1))*(1 + q**(2m-1)/z) = sum_(n in Z) z**n * q**(n**2) for abs(q) < 1, z != 0
Euler's Pentagonal Number Theorem: prod_(n=1..inf) (1 - q**n) = sum_(k in Z) (-1)**k * q**(k*(3*k - 1)/2) for abs(q) < 1
Euler Product for Zeta: zeta(s) = prod_p (1 - p**(-s))**(-1) for Re(s) > 1 (p over primes); 1/zeta(s) = prod_p (1 - p**(-s)) = sum_(n>=1) mu(n)/n**s

Trigonometric Addition, Multiple-Angle & Half-Angle Table:

| expression | expanded identity |
|---|---|
| **Addition and subtraction formulas** | |
| sin(x +- y) | sin(x)*cos(y) +- cos(x)*sin(y) |
| cos(x +- y) | cos(x)*cos(y) -+ sin(x)*sin(y) |
| tan(x +- y) | (tan(x) +- tan(y))/(1 -+ tan(x)*tan(y)) (cos x, cos y, cos(x +- y) != 0) |
| cot(x +- y) | (cot(x)*cot(y) -+ 1)/(cot(y) +- cot(x)) |
| sin(x + y + z) | sin(x)*cos(y)*cos(z) + cos(x)*sin(y)*cos(z) + cos(x)*cos(y)*sin(z) - sin(x)*sin(y)*sin(z) |
| cos(x + y + z) | cos(x)*cos(y)*cos(z) - cos(x)*sin(y)*sin(z) - sin(x)*cos(y)*sin(z) - sin(x)*sin(y)*cos(z) |
| tan(x + y + z) | (t_1 + t_2 + t_3 - t_1*t_2*t_3)/(1 - t_1*t_2 - t_2*t_3 - t_3*t_1) with t_k = tan of the k-th angle |
| sin(x)**2 - sin(y)**2 | sin(x + y)*sin(x - y) |
| cos(x)**2 - sin(y)**2 | cos(x + y)*cos(x - y) |
| cos(x)**2 - cos(y)**2 | -sin(x + y)*sin(x - y) |
| Linear combination a*sin(x) + b*cos(x) | R*sin(x + phi) with R = sqrt(a**2 + b**2), cos(phi) = a/R, sin(phi) = b/R (equivalently R*cos(x - psi), psi = atan2(a, b)) |
| Shift identities | sin(x + pi/2) = cos(x); cos(x + pi/2) = -sin(x); sin(x + pi) = -sin(x); cos(x + pi) = -cos(x); tan(x + pi) = tan(x); sin(pi - x) = sin(x); cos(pi - x) = -cos(x) |
| Reflection identities | sin(-x) = -sin(x); cos(-x) = cos(x); tan(-x) = -tan(x); sin(pi/2 - x) = cos(x); cos(pi/2 - x) = sin(x); tan(pi/2 - x) = cot(x) |
| Pythagorean family | sin(x)**2 + cos(x)**2 = 1; 1 + tan(x)**2 = sec(x)**2; 1 + cot(x)**2 = csc(x)**2 |
| Product form of sin(x) + cos(x) | sqrt(2)*sin(x + pi/4) = sqrt(2)*cos(x - pi/4) |
| Complement of tan | 1 - tan(x) = sqrt(2)*sin(pi/4 - x)/cos(x); 1 + tan(x) = sqrt(2)*sin(pi/4 + x)/cos(x) |
| **Double, triple and multiple angles** | |
| sin(2x) | 2*sin(x)*cos(x) = 2*tan(x)/(1 + tan(x)**2) |
| cos(2x) | cos(x)**2 - sin(x)**2 = 2*cos(x)**2 - 1 = 1 - 2*sin(x)**2 = (1 - tan(x)**2)/(1 + tan(x)**2) |
| tan(2x) | 2*tan(x)/(1 - tan(x)**2) |
| cot(2x) | (cot(x)**2 - 1)/(2*cot(x)) = (cot(x) - tan(x))/2 |
| sin(3x) | 3*sin(x) - 4*sin(x)**3 = sin(x)*(3 - 4*sin(x)**2) = sin(x)*(4*cos(x)**2 - 1) |
| cos(3x) | 4*cos(x)**3 - 3*cos(x) = cos(x)*(4*cos(x)**2 - 3) = cos(x)*(1 - 4*sin(x)**2) |
| tan(3x) | (3*tan(x) - tan(x)**3)/(1 - 3*tan(x)**2) |
| sin(4x) | 4*sin(x)*cos(x)*(2*cos(x)**2 - 1) = 4*sin(x)*cos(x) - 8*sin(x)**3*cos(x) |
| cos(4x) | 8*cos(x)**4 - 8*cos(x)**2 + 1 = 1 - 8*sin(x)**2 + 8*sin(x)**4 |
| sin(5x) | 16*sin(x)**5 - 20*sin(x)**3 + 5*sin(x) = sin(x)*(16*cos(x)**4 - 12*cos(x)**2 + 1) |
| cos(5x) | 16*cos(x)**5 - 20*cos(x)**3 + 5*cos(x) |
| sin(6x) | 2*sin(3x)*cos(3x) = cos(x)*sin(x)*(32*cos(x)**4 - 32*cos(x)**2 + 6) = 6*sin(x)*cos(x) - 32*sin(x)**3*cos(x) + 32*sin(x)**5*cos(x) |
| cos(6x) | 32*cos(x)**6 - 48*cos(x)**4 + 18*cos(x)**2 - 1 = 1 - 18*sin(x)**2 + 48*sin(x)**4 - 32*sin(x)**6 |
| cos(5x) by the binomial formula | sum_(k=0..2) (-1)**k*C(5, 2k)*cos(x)**(5-2k)*sin(x)**(2k) |
| sin(5x) by the binomial formula | sum_(k=0..2) (-1)**k*C(5, 2k+1)*cos(x)**(4-2k)*sin(x)**(2k+1) |
| sin(nx) in powers of sin(x), n odd | polynomial in sin(x) of degree n: sin(3x) = 3 s - 4 s**3, sin(5x) = 5 s - 20 s**3 + 16 s**5, sin(7x) = 7 s - 56 s**3 + 112 s**5 - 64 s**7 (s = sin x) |
| cos(nx) in powers of cos(x), n = 7, 8 | cos(7x) = 64 c**7 - 112 c**5 + 56 c**3 - 7 c; cos(8x) = 128 c**8 - 256 c**6 + 160 c**4 - 32 c**2 + 1 (c = cos x) |
| Closed forms for tan(nx) | tan(n*x) = sum_k (-1)**k*C(n, 2k+1)*tan(x)**(2k+1) / sum_k (-1)**k*C(n, 2k)*tan(x)**(2k) |
| **tan(nx) as a rational function of t = tan(x), n = 2..8** | |
| tan(2*x) | (2*t)/(-t**2 + 1), t = tan(x) |
| tan(3*x) | (-t**3 + 3*t)/(-3*t**2 + 1), t = tan(x) |
| tan(4*x) | (-4*t**3 + 4*t)/(t**4 - 6*t**2 + 1), t = tan(x) |
| tan(5*x) | (t**5 - 10*t**3 + 5*t)/(5*t**4 - 10*t**2 + 1), t = tan(x) |
| tan(6*x) | (6*t**5 - 20*t**3 + 6*t)/(-t**6 + 15*t**4 - 15*t**2 + 1), t = tan(x) |
| tan(7*x) | (-t**7 + 21*t**5 - 35*t**3 + 7*t)/(-7*t**6 + 35*t**4 - 21*t**2 + 1), t = tan(x) |
| tan(8*x) | (-8*t**7 + 56*t**5 - 56*t**3 + 8*t)/(t**8 - 28*t**6 + 70*t**4 - 28*t**2 + 1), t = tan(x) |
| **Half-angle and Weierstrass formulas** | |
| sin(x/2) | +-sqrt((1 - cos(x))/2) (sign by the quadrant of x/2) |
| cos(x/2) | +-sqrt((1 + cos(x))/2) (sign by the quadrant of x/2) |
| tan(x/2) | sin(x)/(1 + cos(x)) = (1 - cos(x))/sin(x) = +-sqrt((1 - cos(x))/(1 + cos(x))) |
| cot(x/2) | (1 + cos(x))/sin(x) = sin(x)/(1 - cos(x)) = csc(x) + cot(x) |
| Weierstrass sin(x), t = tan(x/2) | 2*t/(1 + t**2) |
| Weierstrass cos(x), t = tan(x/2) | (1 - t**2)/(1 + t**2) |
| Weierstrass tan(x), t = tan(x/2) | 2*t/(1 - t**2) |
| Half-angle with exact values | sin(pi/12) = (sqrt(6) - sqrt(2))/4; cos(pi/12) = (sqrt(6) + sqrt(2))/4; tan(pi/12) = 2 - sqrt(3); sin(pi/8) = sqrt(2 - sqrt(2))/2; cos(pi/8) = sqrt(2 + sqrt(2))/2; tan(pi/8) = sqrt(2) - 1 |
| Exact values at multiples of pi/5 | cos(pi/5) = (1 + sqrt(5))/4; cos(2*pi/5) = (sqrt(5) - 1)/4; sin(pi/10) = (sqrt(5) - 1)/4; sin(pi/5) = sqrt(10 - 2*sqrt(5))/4 |
| Exact values at pi/7 and pi/9 (cubic irrationals) | cos(pi/7), cos(3*pi/7), cos(5*pi/7) are the roots of 8*y**3 - 4*y**2 - 4*y + 1 = 0; cos(2*pi/9), cos(4*pi/9), cos(8*pi/9) are the roots of 8*y**3 - 6*y + 1 = 0 |
| Constructible pi/17 cosine | cos(2*pi/17) = (-1 + sqrt(17) + sqrt(34 - 2*sqrt(17)) + 2*sqrt(17 + 3*sqrt(17) - sqrt(34 - 2*sqrt(17)) - 2*sqrt(34 + 2*sqrt(17))))/16 (Gauss) |
| Constructibility criterion | the regular n-gon is constructible by ruler and compass iff n = 2**k * p_1*...*p_r with distinct Fermat primes p_i (3, 5, 17, 257, 65537) |
| **Product-to-sum (Werner) and sum-to-product (prosthaphaeresis)** | |
| sin(x)*cos(y) | (sin(x + y) + sin(x - y))/2 |
| cos(x)*sin(y) | (sin(x + y) - sin(x - y))/2 |
| cos(x)*cos(y) | (cos(x - y) + cos(x + y))/2 |
| sin(x)*sin(y) | (cos(x - y) - cos(x + y))/2 |
| tan(x)*tan(y) | (cos(x - y) - cos(x + y))/(cos(x - y) + cos(x + y)) |
| sin(x) + sin(y) | 2*sin((x + y)/2)*cos((x - y)/2) |
| sin(x) - sin(y) | 2*cos((x + y)/2)*sin((x - y)/2) |
| cos(x) + cos(y) | 2*cos((x + y)/2)*cos((x - y)/2) |
| cos(x) - cos(y) | -2*sin((x + y)/2)*sin((x - y)/2) |
| tan(x) +- tan(y) | sin(x +- y)/(cos(x)*cos(y)) |
| cot(x) +- cot(y) | sin(y +- x)/(sin(x)*sin(y)) (sin x, sin y != 0) |
| sin(x)*sin(y)*sin(z) | (sin(x + y - z) + sin(y + z - x) + sin(z + x - y) - sin(x + y + z))/4 |
| cos(x)*cos(y)*cos(z) | (cos(x + y + z) + cos(x + y - z) + cos(y + z - x) + cos(z + x - y))/4 |
| 1 + cos(x) | 2*cos(x/2)**2 |
| 1 - cos(x) | 2*sin(x/2)**2 |
| 1 +- sin(x) | 2*sin(pi/4 +- x/2)**2 = (sin(x/2) +- cos(x/2))**2 |
| 1 + tan(x)*tan(y) | cos(x - y)/(cos(x)*cos(y)) |
| **Power reduction** | |
| sin(x)**2 | (1 - cos(2x))/2 |
| cos(x)**2 | (1 + cos(2x))/2 |
| sin(x)*cos(x) | sin(2x)/2 |
| sin(x)**3 | (3*sin(x) - sin(3x))/4 |
| cos(x)**3 | (3*cos(x) + cos(3x))/4 |
| sin(x)**4 | (3 - 4*cos(2x) + cos(4x))/8 |
| cos(x)**4 | (3 + 4*cos(2x) + cos(4x))/8 |
| sin(x)**5 | (10*sin(x) - 5*sin(3x) + sin(5x))/16 |
| cos(x)**5 | (10*cos(x) + 5*cos(3x) + cos(5x))/16 |
| sin(x)**6 | (10 - 15*cos(2x) + 6*cos(4x) - cos(6x))/32 |
| cos(x)**6 | (10 + 15*cos(2x) + 6*cos(4x) + cos(6x))/32 |
| sin(x)**2*cos(x)**2 | (1 - cos(4x))/8 |
| sin(x)**3*cos(x)**3 | (3*sin(2x) - sin(6x))/32 |
| sin(x)**2*cos(x)**4 | (2 + cos(2x) - 2*cos(4x) - cos(6x))/32 |
| sin(x)**4*cos(x)**2 | (2 - cos(2x) - 2*cos(4x) + cos(6x))/32 |
| sin(x)**3*cos(x) | (2*sin(2x) - sin(4x))/8 |
| sin(x)*cos(x)**3 | (2*sin(2x) + sin(4x))/8 |
| General cos(x)**n | see the power-reduction rule: cos(x)**n = 2**(1-n)*sum_(k<n/2) C(n, k)*cos((n-2k)*x) (+ middle term for even n) |
| General sin(x)**(2m) | 4**(-m)*(C(2m, m) + 2*sum_(k=1..m) (-1)**k*C(2m, m-k)*cos(2*k*x)) |
| General sin(x)**(2m+1) | 4**(-m)*sum_(k=0..m) (-1)**k * C(2m+1, m-k) * sin((2*k+1)*x) |
| Integral-ready form of cos(x)**n | (1/2**n) * sum_(k=0..n) C(n, k) * cos((n - 2k)*x) |
| **Special-angle and triangle identities** | |
| sin(x)*sin(pi/3 - x)*sin(pi/3 + x) | sin(3x)/4 |
| cos(x)*cos(pi/3 - x)*cos(pi/3 + x) | cos(3x)/4 |
| tan(x)*tan(pi/3 - x)*tan(pi/3 + x) | tan(3x) |
| Morrie's law prod_(k=0..n-1) cos(2**k*x) | sin(2**n*x)/(2**n*sin(x)) |
| Morrie's law at pi/9 | cos(pi/9)*cos(2*pi/9)*cos(4*pi/9) = 1/8 |
| Multiple-angle sine product sin(n*x) | 2**(n-1) * prod_(k=0..n-1) sin(x + k*pi/n) |
| Sine product at rational angles prod_(k=1..n-1) sin(k*pi/n) | n/2**(n-1) |
| Cosine product at rational angles prod_(k=1..n) cos(k*pi/(2*n+1)) | 2**(-n) |
| Sum of cosines of equally spaced angles sum_(k=0..n-1) cos(x + 2*pi*k/n) | 0 for n >= 2 |
| Arithmetic-progression sine sum sum_(k=0..n-1) sin(a + k*d) | sin(n*d/2)*sin(a + (n-1)*d/2)/sin(d/2) |
| Arithmetic-progression cosine sum sum_(k=0..n-1) cos(a + k*d) | sin(n*d/2)*cos(a + (n-1)*d/2)/sin(d/2) |
| Dirichlet kernel 1/2 + sum_(k=1..n) cos(k*x) | sin((n + 1/2)*x)/(2*sin(x/2)) |
| Fejer kernel sum_(k=-n..n) (1 - abs(k)/(n+1))*e**(i*k*x) | (1/(n+1)) * (sin((n+1)*x/2)/sin(x/2))**2 |
| Triangle A + B + C = pi: sin(A) + sin(B) + sin(C) | 4*cos(A/2)*cos(B/2)*cos(C/2) |
| Triangle A + B + C = pi: sin(2A) + sin(2B) + sin(2C) | 4*sin(A)*sin(B)*sin(C) |
| Triangle A + B + C = pi: cos(A) + cos(B) + cos(C) | 1 + 4*sin(A/2)*sin(B/2)*sin(C/2) |
| Triangle A + B + C = pi: cos(A)**2 + cos(B)**2 + cos(C)**2 | 1 - 2*cos(A)*cos(B)*cos(C) |
| Triangle A + B + C = pi: sin(A)**2 + sin(B)**2 + sin(C)**2 | 2 + 2*cos(A)*cos(B)*cos(C) |
| Triangle A + B + C = pi: tan(A) + tan(B) + tan(C) | tan(A)*tan(B)*tan(C) (no angle equal to pi/2) |
| Triangle A + B + C = pi: cot(A)*cot(B) + cot(B)*cot(C) + cot(C)*cot(A) | 1 |
| Triangle A + B + C = pi: tan(A/2)*tan(B/2) + tan(B/2)*tan(C/2) + tan(C/2)*tan(A/2) | 1 |
| **Inverse trigonometric identities** | |
| arcsin(x) + arccos(x) | pi/2 for abs(x) <= 1 |
| arctan(x) + arctan(1/x) | pi/2 for x > 0; -pi/2 for x < 0 |
| arctan(x) + arctan(y) | arctan((x + y)/(1 - x*y)) for x*y < 1; + pi for x*y > 1, x > 0; - pi for x*y > 1, x < 0 |
| arctan(x) - arctan(y) | arctan((x - y)/(1 + x*y)) for x*y > -1 |
| 2*arctan(x) | arctan(2*x/(1 - x**2)) for abs(x) < 1; = arcsin(2*x/(1 + x**2)) = arccos((1 - x**2)/(1 + x**2)) for x >= 0 |
| Euler's arctangent split | pi/4 = arctan(1/2) + arctan(1/3) |
| Machin's formula | pi/4 = 4*arctan(1/5) - arctan(1/239) |
| Hutton's formula | pi/4 = 2*arctan(1/3) + arctan(1/7) |
| Takano's formula | pi/4 = 12*arctan(1/49) + 32*arctan(1/57) - 5*arctan(1/239) + 12*arctan(1/110443) |
| Gauss's arctangent formula | pi/4 = 12*arctan(1/18) + 8*arctan(1/57) - 5*arctan(1/239) |
| sin(arccos x) = cos(arcsin x) | sqrt(1 - x**2) for abs(x) <= 1 |
| tan(arcsin x) | x/sqrt(1 - x**2) for abs(x) < 1 |
| sin(arctan x) | x/sqrt(1 + x**2) |
| cos(arctan x) | 1/sqrt(1 + x**2) |
| arcsin(x) as a logarithm | -i*ln(i*x + sqrt(1 - x**2)) (principal values) |
| arccos(x) as a logarithm | -i*ln(x + i*sqrt(1 - x**2)) (principal values) |
| arctan(x) as a logarithm | (1/(2*i))*ln((1 + i*x)/(1 - i*x)) (principal values) |
| arccos(x) in terms of arctan | 2*arctan(sqrt(1 - x**2)/(1 + x)) for -1 < x <= 1 |
| Series of the arctangent | arctan(x) = sum_(k=0..inf) (-1)**k * x**(2k+1)/(2k+1) for abs(x) <= 1 |
| Series of the arcsine | arcsin(x) = sum_(k=0..inf) C(2k, k)*x**(2k+1)/(4**k*(2k+1)) for abs(x) <= 1 |
| **Series and partial-fraction expansions of trigonometric functions** | |
| sin(x) | sum_(k=0..inf) (-1)**k*x**(2k+1)/(2k+1)! = x - x**3/6 + x**5/120 - x**7/5040 + ... for all x |
| cos(x) | sum_(k=0..inf) (-1)**k*x**(2k)/(2k)! = 1 - x**2/2 + x**4/24 - x**6/720 + ... for all x |
| tan(x) | x + x**3/3 + 2*x**5/15 + 17*x**7/315 + 62*x**9/2835 + ... for abs(x) < pi/2 |
| sec(x) | 1 + x**2/2 + 5*x**4/24 + 61*x**6/720 + 277*x**8/8064 + ... for abs(x) < pi/2 |
| csc(x) | 1/x + x/6 + 7*x**3/360 + 31*x**5/15120 + ... for 0 < abs(x) < pi |
| cot(x) | 1/x - x/3 - x**3/45 - 2*x**5/945 - ... for 0 < abs(x) < pi |
| Bernoulli form of tan(x) | sum_(n>=1) (-1)**(n-1)*2**(2n)*(2**(2n) - 1)*B_(2n)*x**(2n-1)/(2n)! |
| Bernoulli form of cot(x) | 1/x + sum_(n>=1) (-1)**n*2**(2n)*B_(2n)*x**(2n-1)/(2n)! |
| Mittag-Leffler pi*cot(pi*z) | 1/z + sum_(n=1..inf) 2*z/(z**2 - n**2) (z not an integer, symmetric partial sums) |
| Partial fractions of 1/sin(x)**2 | sum_(n in Z) 1/(x - n*pi)**2 |
| Partial fractions of tan(x) | -sum_(n=0..inf) 2*x/(x**2 - ((2n+1)*pi/2)**2) = sum_(n=0..inf) 8*x/((2n+1)**2*pi**2 - 4*x**2) |
| Euler sum sin(x)/x as a product of cosines | prod_(k=1..inf) cos(x/2**k) for x != 0 (Viete/Euler) |

Hyperbolic & Exponential Expansion Table:

| expression | expanded identity |
|---|---|
| **Hyperbolic basics and addition formulas** | |
| Exponential definitions | sinh(x) = (e**x - e**(-x))/2; cosh(x) = (e**x + e**(-x))/2; tanh(x) = (e**x - e**(-x))/(e**x + e**(-x)) = (e**(2x) - 1)/(e**(2x) + 1) |
| Exponential from hyperbolics | e**x = cosh(x) + sinh(x); e**(-x) = cosh(x) - sinh(x) |
| Hyperbolic Pythagorean identities | cosh(x)**2 - sinh(x)**2 = 1; 1 - tanh(x)**2 = sech(x)**2; coth(x)**2 - 1 = csch(x)**2 |
| sinh(x +- y) | sinh(x)*cosh(y) +- cosh(x)*sinh(y) |
| cosh(x +- y) | cosh(x)*cosh(y) +- sinh(x)*sinh(y) |
| tanh(x +- y) | (tanh(x) +- tanh(y))/(1 +- tanh(x)*tanh(y)) |
| coth(x +- y) | (1 +- coth(x)*coth(y))/(coth(x) +- coth(y)) |
| sinh(2x) | 2*sinh(x)*cosh(x) = 2*tanh(x)/(1 - tanh(x)**2) |
| cosh(2x) | cosh(x)**2 + sinh(x)**2 = 2*cosh(x)**2 - 1 = 1 + 2*sinh(x)**2 = (1 + tanh(x)**2)/(1 - tanh(x)**2) |
| tanh(2x) | 2*tanh(x)/(1 + tanh(x)**2) |
| sinh(3x) | 3*sinh(x) + 4*sinh(x)**3 = sinh(x)*(4*cosh(x)**2 - 1) |
| cosh(3x) | 4*cosh(x)**3 - 3*cosh(x) |
| tanh(3x) | (3*tanh(x) + tanh(x)**3)/(1 + 3*tanh(x)**2) |
| cosh(4x) | 8*cosh(x)**4 - 8*cosh(x)**2 + 1 |
| sinh(5x) | 16*sinh(x)**5 + 20*sinh(x)**3 + 5*sinh(x) |
| cosh(5x) | 16*cosh(x)**5 - 20*cosh(x)**3 + 5*cosh(x) |
| cosh(6x) | 32*cosh(x)**6 - 48*cosh(x)**4 + 18*cosh(x)**2 - 1 |
| sinh(nx) and cosh(nx) via binomial | cosh(n*x) = sum_(k=0..floor(n/2)) C(n, 2k)*cosh(x)**(n-2k)*sinh(x)**(2k); sinh(n*x) = sum_(k=0..floor((n-1)/2)) C(n, 2k+1)*cosh(x)**(n-2k-1)*sinh(x)**(2k+1) |
| De Moivre hyperbolic form | (cosh(x) + sinh(x))**n = cosh(n*x) + sinh(n*x) = e**(n*x) |
| **Half-angle, Weierstrass, product-to-sum and power reduction (hyperbolic)** | |
| sinh(x/2)**2 | (cosh(x) - 1)/2 |
| cosh(x/2)**2 | (cosh(x) + 1)/2 |
| tanh(x/2) | sinh(x)/(1 + cosh(x)) = (cosh(x) - 1)/sinh(x) |
| Weierstrass sinh(x), t = tanh(x/2) | 2*t/(1 - t**2) |
| Weierstrass cosh(x), t = tanh(x/2) | (1 + t**2)/(1 - t**2) |
| Weierstrass tanh(x), t = tanh(x/2) | 2*t/(1 + t**2) |
| sinh(x)*cosh(y) | (sinh(x + y) + sinh(x - y))/2 |
| cosh(x)*cosh(y) | (cosh(x + y) + cosh(x - y))/2 |
| sinh(x)*sinh(y) | (cosh(x + y) - cosh(x - y))/2 |
| sinh(x) + sinh(y) | 2*sinh((x + y)/2)*cosh((x - y)/2) |
| sinh(x) - sinh(y) | 2*cosh((x + y)/2)*sinh((x - y)/2) |
| cosh(x) + cosh(y) | 2*cosh((x + y)/2)*cosh((x - y)/2) |
| cosh(x) - cosh(y) | 2*sinh((x + y)/2)*sinh((x - y)/2) |
| sinh(x)**2 | (cosh(2x) - 1)/2 |
| cosh(x)**2 | (cosh(2x) + 1)/2 |
| sinh(x)**3 | (sinh(3x) - 3*sinh(x))/4 |
| cosh(x)**3 | (cosh(3x) + 3*cosh(x))/4 |
| sinh(x)**4 | (cosh(4x) - 4*cosh(2x) + 3)/8 |
| cosh(x)**4 | (cosh(4x) + 4*cosh(2x) + 3)/8 |
| **Hyperbolic-trigonometric bridges and inverse hyperbolic functions** | |
| Imaginary arguments | cosh(i*x) = cos(x); sinh(i*x) = i*sin(x); tanh(i*x) = i*tan(x); cos(i*x) = cosh(x); sin(i*x) = i*sinh(x); tan(i*x) = i*tanh(x) |
| cosh(x + i*y) | cosh(x)*cos(y) + i*sinh(x)*sin(y) |
| sinh(x + i*y) | sinh(x)*cos(y) + i*cosh(x)*sin(y) |
| cos(x + i*y) | cos(x)*cosh(y) - i*sin(x)*sinh(y) |
| sin(x + i*y) | sin(x)*cosh(y) + i*cos(x)*sinh(y) |
| tan(x + i*y) | (sin(2x) + i*sinh(2y))/(cos(2x) + cosh(2y)) |
| Modulus of sine and cosine | abs(sin(x + i*y))**2 = sin(x)**2 + sinh(y)**2 = cosh(y)**2 - cos(x)**2; abs(cos(x + i*y))**2 = cos(x)**2 + sinh(y)**2 |
| arcsinh(x) | ln(x + sqrt(x**2 + 1)) for all real x |
| arccosh(x) | ln(x + sqrt(x**2 - 1)) for x >= 1 |
| arctanh(x) | (1/2)*ln((1 + x)/(1 - x)) for abs(x) < 1 |
| arccoth(x) | (1/2)*ln((x + 1)/(x - 1)) for abs(x) > 1 |
| arcsech(x) | ln((1 + sqrt(1 - x**2))/x) for 0 < x <= 1 |
| arccsch(x) | ln(1/x + sqrt(1/x**2 + 1)) for x > 0 |
| Gudermannian gd(x) | arctan(sinh(x)) = 2*arctan(tanh(x/2)) = 2*arctan(e**x) - pi/2; sinh(x) = tan(gd(x)), cosh(x) = sec(gd(x)), tanh(x) = sin(gd(x)) |
| Hyperbolic series | sinh(x) = sum x**(2k+1)/(2k+1)!; cosh(x) = sum x**(2k)/(2k)! (all x); tanh(x) = x - x**3/3 + 2*x**5/15 - 17*x**7/315 + 62*x**9/2835 - ... for abs(x) < pi/2 |
| Hyperbolic secant series | sech(x) = 1 - x**2/2 + 5*x**4/24 - 61*x**6/720 + ... (Euler numbers) for abs(x) < pi/2 |
| Hyperbolic cotangent partial fractions | pi*coth(pi*z) = 1/z + sum_(n=1..inf) 2*z/(z**2 + n**2) for z not a nonzero imaginary multiple of integers |
| Hyperbolic sums of angles | sum_(k=0..n-1) cosh(a + k*d) = sinh(n*d/2)*cosh(a + (n-1)*d/2)/sinh(d/2) |
| Hyperbolic sine sum | sum_(k=0..n-1) sinh(a + k*d) = sinh(n*d/2)*sinh(a + (n-1)*d/2)/sinh(d/2) |
| **Exponent and logarithm laws (expansion rules)** | |
| Product of powers | a**(x + y) = a**x * a**y (a > 0; for complex x, y with principal a**z = e**(z*ln a)) |
| Power of a power | (a**x)**y = a**(x*y) for a > 0 real x, y; for negative or complex a only up to a factor e**(2*pi*i*k*y) |
| Power of a product | (a*b)**x = a**x * b**x for a, b > 0 |
| Quotient and reciprocal powers | a**x / a**y = a**(x - y); a**(-x) = 1/a**x; a**(1/n) = n-th root (principal, a >= 0) |
| Logarithm of a product | ln(x*y) = ln(x) + ln(y) for x, y > 0 (for negative x, y: ln(abs(x*y)) = ln(abs x) + ln(abs y)) |
| Logarithm of a quotient | ln(x/y) = ln(x) - ln(y) for x, y > 0 |
| Logarithm of a power | ln(x**p) = p*ln(x) for x > 0, real p; ln(x**(2m)) = 2m*ln(abs x) for x != 0 |
| Change of base | log_b(x) = ln(x)/ln(b) = log_c(x)/log_c(b) (b, c > 0, b, c != 1) |
| Reciprocal base identity | log_b(a)*log_a(b) = 1; log_(b**k)(x**m) = (m/k)*log_b(x) |
| Exponent-logarithm cancellation | b**(log_b(x)) = x for x > 0; log_b(b**x) = x for all real x |
| Swap identity | a**(log_b(c)) = c**(log_b(a)) for a, b, c > 0, b != 1 |
| Exponential growth rewrite | a**x = e**(x*ln(a)); 2**x = e**(x*ln 2) = e**(0.693147 x) |
| Log of a sum (factor out the largest term) | ln(a + b) = ln(a) + ln(1 + b/a) for a, b > 0; ln(1 + u) = u - u**2/2 + u**3/3 - ... for abs(u) < 1 (also u = 1) |
| Stable log-sum-exp | ln(sum_i e**(x_i)) = m + ln(sum_i e**(x_i - m)) with m = max_i x_i |
| Softplus identity | ln(1 + e**x) = max(x, 0) + ln(1 + e**(-abs(x))) |
| Logistic function identities | sigma(x) = 1/(1 + e**(-x)) = (1 + tanh(x/2))/2; sigma(-x) = 1 - sigma(x); sigma'(x) = sigma(x)*(1 - sigma(x)) |
| Softmax shift invariance | softmax(x)_j = e**(x_j)/sum_i e**(x_i) = e**(x_j - c)/sum_i e**(x_i - c) for any constant c |
| Exponential of a sum of logs | prod_i x_i = exp(sum_i ln(x_i)) for x_i > 0; geometric mean = exp(mean(ln x_i)) |
| Compound growth identity | lim_(n->inf) (1 + x/n)**n = e**x; (1 + x/n)**n <= e**x for x > -n |
| Expansion of e**x | sum_(k=0..inf) x**k/k! for all complex x; e**(x + y) = sum_(n) (x + y)**n/n! = (sum x**j/j!)*(sum y**k/k!) |
| Expansion of e**(x*t) in t (generating function) | sum_(k=0..inf) x**k*t**k/k!; Taylor shift f(x + h) = e**(h*D) f(x) = sum_k h**k*f**(k)(x)/k! |
| Exponential of a quadratic | e**(a*x**2 + b*x + c) = e**(a*(x + b/(2a))**2 + c - b**2/(4a)) (completing the square) |
| Imaginary exponent and unit circle | e**(i*theta) = cos(theta) + i*sin(theta); abs(e**(i*theta)) = 1; e**(i*pi) = -1; e**(i*pi/2) = i |
| Imaginary power i**i | e**(-pi/2) = 0.2078795763... (principal value) |
| Complex logarithm | Log(z) = ln(abs(z)) + i*Arg(z) with Arg in (-pi, pi]; Log(z_1*z_2) = Log(z_1) + Log(z_2) + 2*pi*i*k with k in {-1, 0, 1} |
| Complex power | z**w = e**(w*Log(z)) (principal branch); (z**a)**b = z**(a*b) * e**(2*pi*i*b*k) for an integer k |

Complex Number Expansion Table:

| expression | expanded identity |
|---|---|
| **Arithmetic of a + b*i** | |
| Product (a + b*i)*(c + d*i) | (a*c - b*d) + (a*d + b*c)*i |
| Quotient (a + b*i)/(c + d*i) | ((a*c + b*d) + (b*c - a*d)*i)/(c**2 + d**2) |
| Reciprocal 1/(a + b*i) | (a - b*i)/(a**2 + b**2) |
| Modulus and conjugate z*conj(z) | abs(z)**2 = a**2 + b**2; conj(z + w) = conj(z) + conj(w); conj(z*w) = conj(z)*conj(w); conj(conj(z)) = z |
| Re and Im via conjugation | Re(z) = (z + conj(z))/2; Im(z) = (z - conj(z))/(2*i); abs(z)**2 = Re(z)**2 + Im(z)**2 |
| Square (a + b*i)**2 | (a**2 - b**2) + 2*a*b*i |
| Cube (a + b*i)**3 | (a**3 - 3*a*b**2) + (3*a**2*b - b**3)*i |
| Fourth power (a + b*i)**4 | (a**4 - 6*a**2*b**2 + b**4) + (4*a**3*b - 4*a*b**3)*i |
| Real part of z**n | sum_(k=0..floor(n/2)) (-1)**k*C(n, 2k)*a**(n-2k)*b**(2k); Im(z**n) = sum_(k) (-1)**k*C(n, 2k+1)*a**(n-2k-1)*b**(2k+1) |
| Square root of a + b*i | sqrt((abs(z) + a)/2) + i*sgn(b)*sqrt((abs(z) - a)/2) with abs(z) = sqrt(a**2 + b**2), sgn(0) = 1 |
| Modulus of sum | abs(z + w)**2 = abs(z)**2 + abs(w)**2 + 2*Re(z*conj(w)) |
| Parallelogram law | abs(z + w)**2 + abs(z - w)**2 = 2*abs(z)**2 + 2*abs(w)**2 |
| Product of moduli | abs(z*w) = abs(z)*abs(w); Arg(z*w) = Arg(z) + Arg(w) (mod 2*pi); abs(z/w) = abs(z)/abs(w) |
| Two-square identity as modulus abs((a + b*i)*(c + d*i))**2 | (a**2 + b**2)*(c**2 + d**2) = (a*c - b*d)**2 + (a*d + b*c)**2 |
| Triangle inequality | abs(abs(z) - abs(w)) <= abs(z + w) <= abs(z) + abs(w); equality on the right iff z, w are non-negative multiples of a common direction |
| Cauchy-Schwarz over C | abs(sum a_k*conj(b_k))**2 <= (sum abs(a_k)**2)*(sum abs(b_k)**2), equality iff the vectors are linearly dependent |
| **Polar form and roots of unity** | |
| Polar form z = r*e**(i*theta) | r = abs(z), theta = Arg(z); z**n = r**n*e**(i*n*theta); z*w = r_1*r_2*e**(i*(theta_1 + theta_2)) |
| Sum of two unit phasors e**(i*u) + e**(i*v) | 2*cos((u - v)/2)*e**(i*(u + v)/2) |
| Difference of unit phasors e**(i*u) - e**(i*v) | 2*i*sin((u - v)/2)*e**(i*(u + v)/2) |
| 1 + e**(i*theta) | 2*cos(theta/2)*e**(i*theta/2) |
| 1 - e**(i*theta) | -2*i*sin(theta/2)*e**(i*theta/2) |
| Geometric sum of phasors sum_(k=0..n-1) e**(i*k*theta) | e**(i*(n-1)*theta/2) * sin(n*theta/2)/sin(theta/2) |
| Geometric sum sum_(k=0..n-1) z**k | (1 - z**n)/(1 - z) for z != 1, n for z = 1 |
| Roots of unity sum sum_(k=0..n-1) zeta**(j*k) | n if n divides j, 0 otherwise (zeta = e**(2*pi*i/n)); orthogonality of characters |
| Cube roots of unity w = e**(2*pi*i/3) | w**3 = 1; 1 + w + w**2 = 0; w**2 = conj(w); 1 + w = -w**2; (1 - w)*(1 - w**2) = 3 |
| Eisenstein product (a + b*w)*(a + b*w**2) | a**2 - a*b + b**2 |
| Fourth roots and eighth roots | i**2 = -1; i**3 = -i; i**4 = 1; (1 + i)**2 = 2*i; (1 + i)**n = 2**(n/2)*e**(i*n*pi/4); sqrt(i) = (1 + i)/sqrt(2) |
| Product of nontrivial roots of unity prod_(k=1..n-1) (x - zeta**k) | 1 + x + ... + x**(n-1); at x = 1 gives prod (1 - zeta**k) = n |
| Powers of i i**n | 1, i, -1, -i for n = 0, 1, 2, 3 (mod 4); Re(i**n) and Im(i**n) are cos(n*pi/2), sin(n*pi/2) |
| Ptolemy identity for complex numbers | (z_1 - z_3)*(z_2 - z_4) = (z_1 - z_2)*(z_3 - z_4) + (z_1 - z_4)*(z_2 - z_3) for all complex z_k (taking moduli gives Ptolemy's inequality) |

Infinite Product, Gamma Function & q-Series Factorization Table:

| function or series | product, factorization or identity |
|---|---|
| **Product expansions of trigonometric and hyperbolic functions** | |
| sin(pi*z) | pi*z*prod_(n=1..inf) (1 - z**2/n**2) for all complex z |
| cos(pi*z) | prod_(n=1..inf) (1 - 4*z**2/(2n - 1)**2) for all complex z |
| sin(z) | z*prod_(n=1..inf) (1 - z**2/(n**2*pi**2)) for all complex z |
| cos(z) | prod_(n=1..inf) (1 - 4*z**2/((2n - 1)**2*pi**2)) for all complex z |
| sinh(pi*z) | pi*z*prod_(n=1..inf) (1 + z**2/n**2) for all complex z |
| cosh(pi*z) | prod_(n=1..inf) (1 + 4*z**2/(2n - 1)**2) for all complex z |
| sinh(z) and cosh(z) | z*prod_(n=1..inf) (1 + z**2/(n**2*pi**2)); prod_(n=1..inf) (1 + 4*z**2/((2n - 1)**2*pi**2)) |
| sin(x)/x via nested cosines | prod_(k=1..inf) cos(x/2**k) for x != 0 |
| Wallis product | pi/2 = prod_(n=1..inf) (4*n**2)/(4*n**2 - 1) = (2/1)*(2/3)*(4/3)*(4/5)*(6/5)*(6/7)*... |
| Euler sine-product consequence | sum_(n=1..inf) 1/n**2 = pi**2/6 (compare the z**3 coefficients of the sine product); sum 1/n**4 = pi**4/90 |
| Cosine-product consequence | sum_(n=1..inf) 1/(2n - 1)**2 = pi**2/8 |
| Euler product of 1/Gamma (Weierstrass) | 1/Gamma(z) = z*e**(gamma*z)*prod_(n=1..inf) (1 + z/n)*e**(-z/n) for all complex z (gamma = Euler-Mascheroni constant 0.5772156649...) |
| Gauss/Euler product for Gamma | Gamma(z) = lim_(n->inf) n!*n**z/(z*(z + 1)*...*(z + n)) for z not a nonpositive integer |
| Gamma functional equation Gamma(z + 1) | z*Gamma(z); Gamma(n + 1) = n! (n a nonnegative integer) |
| Euler reflection Gamma(z)*Gamma(1 - z) | pi/sin(pi*z) for z not an integer |
| Legendre duplication Gamma(z)*Gamma(z + 1/2) | 2**(1 - 2z)*sqrt(pi)*Gamma(2z) |
| Gauss multiplication (n = 3) Gamma(z)*Gamma(z + 1/3)*Gamma(z + 2/3) | (2*pi)*3**(1/2 - 3z)*Gamma(3z) |
| Gauss multiplication (general) prod_(k=0..n-1) Gamma(z + k/n) | (2*pi)**((n-1)/2)*n**(1/2 - n*z)*Gamma(n*z) |
| Beta function B(x, y) | Gamma(x)*Gamma(y)/Gamma(x + y) = integral(0..1) t**(x-1)*(1 - t)**(y-1) dt (Re x, Re y > 0) |
| Half-integer Gamma values | Gamma(1/2) = sqrt(pi); Gamma(n + 1/2) = (2n)!*sqrt(pi)/(4**n*n!) |
| Pochhammer symbol | (x)_n = x*(x + 1)*...*(x + n - 1) = Gamma(x + n)/Gamma(x); (x)_n = (-1)**n * (-x - n + 1)_n |
| Binomial via Gamma | C(a, b) = Gamma(a + 1)/(Gamma(b + 1)*Gamma(a - b + 1)) |
| Viete's product for pi | 2/pi = (sqrt(2)/2)*(sqrt(2 + sqrt(2))/2)*(sqrt(2 + sqrt(2 + sqrt(2)))/2)*... (nested radicals, each factor cos(pi/2**(k+1))) |
| **Euler products and Dirichlet series identities** | |
| Euler product of zeta | zeta(s) = prod_p 1/(1 - p**(-s)) for Re(s) > 1 |
| Reciprocal zeta | 1/zeta(s) = prod_p (1 - p**(-s)) = sum_(n>=1) mu(n)*n**(-s) for Re(s) > 1 |
| Squarefree numbers | prod_p (1 + p**(-s)) = zeta(s)/zeta(2s) = sum_(n>=1) mu(n)**2*n**(-s) for Re(s) > 1 |
| Euler totient Dirichlet series | sum_(n>=1) phi(n)*n**(-s) = zeta(s - 1)/zeta(s) for Re(s) > 2 |
| Divisor sum Dirichlet series | sum d(n)*n**(-s) = zeta(s)**2; sum sigma(n)*n**(-s) = zeta(s)*zeta(s - 1) for Re(s) > 2 |
| Liouville Dirichlet series | sum_(n>=1) lambda(n)*n**(-s) = zeta(2s)/zeta(s) for Re(s) > 1 |
| Dirichlet L-function Euler product | L(s, chi) = prod_p (1 - chi(p)*p**(-s))**(-1) for Re(s) > 1, chi a Dirichlet character |
| Mertens' third theorem | prod_(p <= x) (1 - 1/p) ~ e**(-gamma)/ln(x) as x -> inf |
| Prime product constant | prod_p (1 - p**(-2)) = 6/pi**2; prod_p (1 + p**(-2)) = 15/pi**2 |
| Euler product for the Riemann xi factorization | xi(s) = (1/2)*s*(s - 1)*pi**(-s/2)*Gamma(s/2)*zeta(s) = xi(0)*prod_rho (1 - s/rho) over nontrivial zeros rho (Hadamard) |
| **q-Pochhammer symbols, Gaussian binomial coefficients and q-series products** | |
| q-Pochhammer symbol | (a; q)_n = prod_(k=0..n-1) (1 - a*q**k); (a; q)_inf = prod_(k=0..inf) (1 - a*q**k) for abs(q) < 1 |
| q-number and q-factorial | [n]_q = (1 - q**n)/(1 - q) = 1 + q + ... + q**(n-1); [n]_q! = [1]_q*[2]_q*...*[n]_q |
| Gaussian binomial coefficient | [n, k]_q = (q; q)_n/((q; q)_k*(q; q)_(n-k)) = prod_(i=1..k) (1 - q**(n-k+i))/(1 - q**i); polynomial in q of degree k*(n - k) with nonnegative integer coefficients |
| Gaussian binomial symmetry and limit | [n, k]_q = [n, n-k]_q; lim_(q->1) [n, k]_q = C(n, k) |
| q-Pascal recurrence (first) | [n, k]_q = [n-1, k-1]_q + q**k*[n-1, k]_q |
| q-Pascal recurrence (second) | [n, k]_q = q**(n-k)*[n-1, k-1]_q + [n-1, k]_q |
| q-binomial theorem (Rothe / Gauss) | (z; q)_n = sum_(k=0..n) (-1)**k*q**(k*(k-1)/2)*[n, k]_q*z**k |
| Noncommutative q-binomial theorem | if y*x = q*x*y then (x + y)**n = sum_(k=0..n) [n, k]_q * x**k * y**(n-k) |
| q-Vandermonde identity | [m + n, k]_q = sum_(j=0..k) [m, k-j]_q*[n, j]_q*q**(j*(m - k + j)) |
| Counting subspaces over F_q | the number of k-dimensional subspaces of F_q**n is [n, k]_q; the number of invertible n x n matrices over F_q is q**(n*(n-1)/2)*prod_(i=1..n) (q**i - 1) |
| Euler's first q-exponential | sum_(n>=0) z**n/(q; q)_n = 1/(z; q)_inf for abs(z) < 1, abs(q) < 1 |
| Euler's second q-exponential | sum_(n>=0) q**(n*(n-1)/2)*z**n/(q; q)_n = (-z; q)_inf for abs(q) < 1 |
| Euler's pentagonal number theorem | (q; q)_inf = sum_(k in Z) (-1)**k*q**(k*(3k - 1)/2) = 1 - q - q**2 + q**5 + q**7 - q**12 - q**15 + ... |
| Partition generating function | sum_(n>=0) p(n)*q**n = 1/(q; q)_inf = prod_(n>=1) 1/(1 - q**n); p(0..10) = 1, 1, 2, 3, 5, 7, 11, 15, 22, 30, 42 |
| Euler's partition identity (distinct = odd parts) | prod_(n>=1) (1 + q**n) = prod_(n>=1) 1/(1 - q**(2n - 1)) for abs(q) < 1 |
| Jacobi triple product | prod_(m>=1) (1 - q**(2m))*(1 + z*q**(2m - 1))*(1 + z**(-1)*q**(2m - 1)) = sum_(n in Z) z**n*q**(n**2) |
| Jacobi theta function theta_3 | sum_(n in Z) q**(n**2) = prod_(m>=1) (1 - q**(2m))*(1 + q**(2m - 1))**2 (abs(q) < 1) |
| Gauss triangular-number identity | sum_(n>=0) q**(n*(n+1)/2) = prod_(m>=1) (1 - q**(2m))/(1 - q**(2m - 1)) for abs(q) < 1 |
| Rogers-Ramanujan (first) | sum_(n>=0) q**(n**2)/(q; q)_n = prod_(n>=0) 1/((1 - q**(5n + 1))*(1 - q**(5n + 4))) for abs(q) < 1 |
| Rogers-Ramanujan (second) | sum_(n>=0) q**(n**2 + n)/(q; q)_n = prod_(n>=0) 1/((1 - q**(5n + 2))*(1 - q**(5n + 3))) for abs(q) < 1 |
| Dedekind eta function | eta(tau) = q**(1/24)*prod_(n>=1) (1 - q**n), q = e**(2*pi*i*tau), Im(tau) > 0; eta(-1/tau) = sqrt(-i*tau)*eta(tau) |
| Ramanujan discriminant function | Delta(tau) = eta(tau)**24 = q*prod_(n>=1) (1 - q**n)**24 = sum_(n>=1) tau(n)*q**n, tau(1) = 1, tau(2) = -24, tau(3) = 252 |
| Weierstrass elliptic sigma product | sigma(z) = z*prod over nonzero lattice points w of (1 - z/w)*exp(z/w + z**2/(2*w**2)) (genus 2) |
| Weierstrass canonical product E_p | E_0(u) = 1 - u; E_1(u) = (1 - u)*e**u; E_p(u) = (1 - u)*exp(u + u**2/2 + ... + u**p/p) |
| Hadamard products of order 1 | 1/Gamma has order 1 and genus 1; sin(pi*z) has order 1 genus 1 (pairs of zeros +-n make the exponential factors cancel) |

==================== RADICALS, OPERATOR & MATRIX EXPANSIONS, NONCOMMUTATIVE ALGEBRA, EXPANSION ALGORITHMS, IDEALS & GROEBNER BASES, GENERATING FUNCTIONS, INTEGER FACTORING & CANONICAL FORMS ====================

Landau Denesting Criterion: for rational a, b with b > 0 not a perfect square, sqrt(a + sqrt(b)) denests into sqrt(x) + sqrt(y) with rational x, y iff a**2 - b is a rational square; then x, y = (a +- sqrt(a**2 - b))/2
Borodin-Fagin-Hopcroft-Tompa Denesting: whether a nested radical sqrt(a + b*sqrt(c)) over Q (and more generally of depth 2) denests is decidable in polynomial time; Zippel and Landau give algorithms for arbitrary radical expressions
Rationalization Principle: a nonzero element alpha of a number field K = Q(theta) has 1/alpha = (product of the other conjugates of alpha)/N(alpha), where N(alpha) in Q; multiply numerator and denominator by the conjugates
Norm of a Cubic-Radical Element: for theta**3 = m, N(a + b*theta + c*theta**2) = a**3 + m*b**3 + m**2*c**3 - 3*m*a*b*c = prod over cube roots of unity of the Galois conjugates
Commutator Calculus: [A, B] = A*B - B*A is bilinear and antisymmetric with the Jacobi identity [A, [B, C]] + [B, [C, A]] + [C, [A, B]] = 0 and the Leibniz rules [A, B*C] = [A, B]*C + B*[A, C]
Baker-Campbell-Hausdorff Formula: e**X * e**Y = e**Z with Z = X + Y + [X, Y]/2 + ([X, [X, Y]] + [Y, [Y, X]])/12 - [Y, [X, [X, Y]]]/24 + ... (convergent for small enough X, Y; exact for nilpotent Lie algebras)
Zassenhaus Formula: e**(t*(X + Y)) = e**(t*X) * e**(t*Y) * e**(-t**2*[X, Y]/2) * e**(t**3*(2*[Y, [X, Y]] + [X, [X, Y]])/6) * ... (an infinite product of exponentials of Lie polynomials, dual to BCH)
Trotter-Kato Product Formula: e**(A + B) = lim_(n->inf) (e**(A/n) * e**(B/n))**n for matrices (and for suitable unbounded operators); Strang splitting e**(h*A/2) * e**(h*B) * e**(h*A/2) has local error O(h**3)
Hadamard's Lemma (Adjoint Expansion): e**X * Y * e**(-X) = e**(ad_X)(Y) = Y + [X, Y] + [X, [X, Y]]/2! + [X, [X, [X, Y]]]/3! + ...
Binomial Theorem for q-Commuting Elements: if y*x = q*x*y then (x + y)**n = sum_(k=0..n) [n, k]_q * x**k * y**(n-k)
Poincare-Birkhoff-Witt Theorem: the universal enveloping algebra U(g) of a Lie algebra with ordered basis has the ordered monomials as a basis; the free associative algebra on k letters contains the free Lie algebra with Witt dimension (1/n)*sum_(d | n) mu(d)*k**(n/d) in degree n
Hilbert's Basis Theorem & Buchberger Algorithm: every ideal of K[x_1..x_n] has a finite Groebner basis; Buchberger's algorithm computes it from S-polynomials S(f, g) = (lcm(LM f, LM g)/LT f)*f - (lcm(LM f, LM g)/LT g)*g
Reduced Groebner Basis: for a fixed monomial order every ideal has a unique reduced Groebner basis (monic, each element's non-leading terms not divisible by any other leading monomial); two ideals are equal iff their reduced bases agree
Elimination Theorem: if G is a Groebner basis of I for a lexicographic order with x_1 > ... > x_n, then G intersect K[x_(k+1)..x_n] is a Groebner basis of the elimination ideal I intersect K[x_(k+1)..x_n]
Strong Nullstellensatz: over an algebraically closed field, I(V(J)) = sqrt(J) (the radical of J); so radical ideals correspond to varieties
Lasker-Noether Primary Decomposition: every ideal in a Noetherian ring is a finite intersection of primary ideals; the associated primes are uniquely determined (minimal ones are the components of the variety)
Lagrange Inversion Theorem: if w = z*phi(w) with phi(0) != 0 then [z**n] H(w(z)) = (1/n)*[u**(n-1)] H'(u)*phi(u)**n for n >= 1, and [z**n] w(z)**k = (k/n)*[u**(n-k)] phi(u)**n
Schwartz-Zippel Lemma: a nonzero polynomial of total degree d over a field, evaluated at a point drawn uniformly from S**n, vanishes with probability at most d/abs(S); the basis of randomized polynomial identity testing
Polynomial Multiplication Complexity Ladder: schoolbook O(n**2); Karatsuba O(n**(log_2 3)) = O(n**1.585); Toom-k O(n**(log_k (2k-1))); FFT over roots of unity O(n log n) operations; Schonhage-Strassen O(n log n log log n) bit operations for integers; Harvey-van der Hoeven O(n log n)
Fundamental Theorem of Arithmetic: every integer n >= 2 factors uniquely into primes; trial division up to floor(sqrt(n)) suffices to find a prime factor of a composite n
Dickman-de Bruijn Smooth Number Estimate: the number Psi(x, y) of y-smooth integers up to x satisfies Psi(x, x**(1/u)) ~ x*rho(u) as x -> inf for fixed u, where rho(u) = 1 for 0 <= u <= 1 and rho(u) = 1 - ln(u) for 1 <= u <= 2 (rho' = -rho(u-1)/u)
L-Notation: L_n[a, c] = exp((c + o(1))*(ln n)**a*(ln ln n)**(1-a)); quadratic sieve L_n[1/2, 1], elliptic curve method L_p[1/2, sqrt(2)] (p the smallest prime factor), number field sieve L_n[1/3, (64/9)**(1/3)] = L_n[1/3, 1.923]
Miller-Rabin Deterministic Bases: testing with bases {2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37} is deterministic for n < 3.18 * 10**23 (indeed for all n < 2**64); using the first 13 primes extends this to n < 3317044064679887385961981

Radical Denesting & Rationalization Table:

| radical expression | equivalent or denested form |
|---|---|
| **Denesting of sqrt(a + b*sqrt(c)) and sqrt(a +- 2*sqrt(b))** | |
| sqrt(a +- sqrt(b)) with a**2 - b a square | sqrt((a + sqrt(a**2 - b))/2) +- sqrt((a - sqrt(a**2 - b))/2) (a > 0, b >= 0, a**2 >= b) |
| sqrt(a +- 2*sqrt(b)) | sqrt(x) +- sqrt(y) where x + y = a and x*y = b, i.e. x, y = (a +- sqrt(a**2 - 4*b))/2 (a**2 >= 4*b) |
| sqrt(3 + 2*sqrt(2)) | 1 + sqrt(2) |
| sqrt(3 - 2*sqrt(2)) | sqrt(2) - 1 |
| sqrt(5 + 2*sqrt(6)) | sqrt(2) + sqrt(3) |
| sqrt(7 + 4*sqrt(3)) | 2 + sqrt(3) |
| sqrt(8 + 2*sqrt(15)) | sqrt(3) + sqrt(5) |
| sqrt(2 + sqrt(3)) | (sqrt(6) + sqrt(2))/2 = (1 + sqrt(3))/sqrt(2) |
| sqrt(2 - sqrt(3)) | (sqrt(6) - sqrt(2))/2 |
| sqrt(6 + 4*sqrt(2)) | 2 + sqrt(2) |
| sqrt(9 + 4*sqrt(5)) | 2 + sqrt(5) |
| sqrt(a + b*sqrt(c)) in the field Q(sqrt(c)) | denests iff a**2 - b**2*c is a rational square d**2; then = sqrt((a + d)/2) + sign(b)*sqrt((a - d)/2) (a > 0) |
| Non-denestable example sqrt(2 + sqrt(2)) | a**2 - b = 2 is not a rational square, so sqrt(2 + sqrt 2) = 2*cos(pi/8) does not denest over Q(sqrt 2) |
| Ramanujan denesting (cube root of a cube-root difference) cbrt(cbrt(2) - 1) | (1 - cbrt(2) + cbrt(4))/cbrt(9) |
| Ramanujan denesting sqrt(cbrt(5) - cbrt(4)) | (cbrt(2) + cbrt(20) - cbrt(25))/3 |
| Cube root of 2 + sqrt(5) | cbrt(2 + sqrt(5)) = (1 + sqrt(5))/2 (the golden ratio), and cbrt(2 + sqrt(5)) + cbrt(2 - sqrt(5)) = 1 (real cube roots) |
| Cardano-type denesting cbrt(7 + 5*sqrt(2)) | 1 + sqrt(2) (since (1 + sqrt 2)**3 = 7 + 5*sqrt 2) |
| Nested radical limits | sqrt(n + sqrt(n + sqrt(n + ...))) = (1 + sqrt(1 + 4*n))/2 for n > 0; sqrt(2 + sqrt(2 + ...)) = 2; sqrt(1 + sqrt(1 + ...)) = (1 + sqrt(5))/2 |
| Ramanujan's infinite nested radical | sqrt(1 + 2*sqrt(1 + 3*sqrt(1 + 4*sqrt(1 + ...))) = 3, from n = sqrt(1 + (n - 1)*(n + 1)) = sqrt(1 + (n-1)*sqrt(...)) |
| Viete radical for 2 cos(pi/2**k) | 2*cos(pi/2**(k+1)) = sqrt(2 + 2*cos(pi/2**k)); 2*cos(pi/4) = sqrt(2), 2*cos(pi/8) = sqrt(2 + sqrt(2)), 2*cos(pi/16) = sqrt(2 + sqrt(2 + sqrt(2))) |
| Minimal polynomial of sqrt(a) + sqrt(b) | x**4 - 2*(a + b)*x**2 + (a - b)**2 |
| Minimal polynomial of sqrt(2) + sqrt(3) | x**4 - 10*x**2 + 1 |
| Minimal polynomial of cbrt(2) + cbrt(3)... see resultant: Res_y(y**3 - 2, (x - y)**3 - 3) | x**9 - 15*x**6 - 87*x**3 - 125 (degree 9 over Q) |
| Sum of radicals minimal polynomial recipe | minimal polynomial of alpha + beta divides Res_y(f(y), g(x - y)); of alpha*beta divides Res_y(f(y), y**(deg g)*g(x/y)); of 1/alpha is the reversed polynomial |
| **Rationalizing denominators** | |
| 1/(a + b*sqrt(c)) | (a - b*sqrt(c))/(a**2 - b**2*c) |
| 1/(sqrt(a) + sqrt(b)) | (sqrt(a) - sqrt(b))/(a - b) (a != b) |
| 1/(sqrt(a) - sqrt(b)) | (sqrt(a) + sqrt(b))/(a - b) (a != b) |
| 1/(1 + sqrt(2) + sqrt(3)) | (2 + sqrt(2) - sqrt(6))/4 |
| 1/(sqrt(a) + sqrt(b) + sqrt(c)) | ((sqrt(a) + sqrt(b) - sqrt(c))*(a + b - c - 2*sqrt(a*b)))/((a + b - c)**2 - 4*a*b) |
| 1/(x**(1/3) + y**(1/3)) | (x**(2/3) - x**(1/3)*y**(1/3) + y**(2/3))/(x + y) |
| 1/(1 + cbrt(2) + cbrt(4)) | cbrt(2) - 1 |
| 1/(a + b*theta + c*theta**2), theta**3 = m | ((a**2 - m*b*c) + (m*c**2 - a*b)*theta + (b**2 - a*c)*theta**2)/(a**3 + m*b**3 + m**2*c**3 - 3*m*a*b*c) |
| Norm of a + b*theta + c*theta**2, theta**3 = m | a**3 + m*b**3 + m**2*c**3 - 3*m*a*b*c = prod over the three conjugates |
| Rationalizing a difference of roots 1/(a**(1/n) - b**(1/n)) | sum_(k=0..n-1) a**((n-1-k)/n)*b**(k/n) / (a - b) (a != b) |
| Rationalizing numerators (difference quotient of the square root) | (sqrt(x + h) - sqrt(x))/h = 1/(sqrt(x + h) + sqrt(x)) (h != 0) |
| Telescoping radical 1/(sqrt(k+1) + sqrt(k)) | sqrt(k+1) - sqrt(k); sum_(k=1..n) 1/(sqrt(k+1) + sqrt(k)) = sqrt(n+1) - 1 |
| Square of a sum of radicals | (sqrt(a) + sqrt(b))**2 = a + b + 2*sqrt(a*b); (sqrt(a) + sqrt(b))*(sqrt(a) - sqrt(b)) = a - b |
| Radical identities with sign care | sqrt(x**2) = abs(x); sqrt(a*b) = sqrt(a)*sqrt(b) for a, b >= 0; sqrt(a/b) = sqrt(a)/sqrt(b) for a >= 0, b > 0; (a**(1/n))**n = a for a >= 0; for odd n the real n-th root of a negative number is -(abs(a))**(1/n) |
| Conjugate radical for limits | sqrt(x**2 + x) - x = x/(sqrt(x**2 + x) + x) -> 1/2 as x -> +inf |

Operator, Matrix & Noncommutative Expansion Table:

| expression | identity |
|---|---|
| **Noncommutative expansions and commutators** | |
| (A + B)**2 for noncommuting A, B | A**2 + A*B + B*A + B**2 |
| (A + B)**3 for noncommuting A, B | A**3 + A**2*B + A*B*A + B*A**2 + A*B**2 + B*A*B + B**2*A + B**3 (all 8 words) |
| (A + B)**2 with commutator | A**2 + 2*A*B + B**2 - [A, B] where [A, B] = A*B - B*A |
| (A - B)*(A + B) | A**2 - B**2 + [A, B] |
| (A + B)*(A - B) | A**2 - B**2 - [A, B] |
| Words in the free algebra | (a + b)**n expands to the sum of all 2**n words of length n in the letters a, b; the free algebra on k letters has k**n words of length n |
| Commutator Leibniz (right) [A, B*C] | [A, B]*C + B*[A, C] |
| Commutator Leibniz (left) [A*B, C] | A*[B, C] + [A, C]*B |
| Jacobi identity [A, [B, C]] + [B, [C, A]] + [C, [A, B]] | 0 |
| Commutator of A with a power of B | [A, B**n] = sum_(k=0..n-1) B**k*[A, B]*B**(n-1-k) |
| Difference of powers of noncommuting elements A**n - B**n | sum_(k=0..n-1) A**(n-1-k)*(A - B)*B**k |
| Commutator when [A, B] commutes with both | [A, f(B)] = [A, B]*f'(B) (central commutator) and e**A*e**B = e**(A + B + [A, B]/2) |
| Heisenberg-nilpotent BCH (exact) e**X*e**Y with X = a*E_12, Y = b*E_23 | e**(X + Y + [X, Y]/2) (since [X, Y] = a*b*E_13 is central) |
| BCH to third order (small X, Y) e**X*e**Y | exp(X + Y + [X, Y]/2 + ([X, [X, Y]] + [Y, [Y, X]])/12) up to O(4)-order terms |
| Zassenhaus to third order (small X, Y) e**(X + Y) | e**X*e**Y*e**(-[X, Y]/2)*e**((2*[Y, [X, Y]] + [X, [X, Y]])/6) up to O(4)-order terms |
| Hadamard adjoint series e**X*Y*e**(-X) | Y + [X, Y] + [X, [X, Y]]/2 + [X, [X, [X, Y]]]/6 + ... |
| e**X for commuting X, Y | e**(X + Y) = e**X*e**Y iff [X, Y] = 0 is sufficient (not necessary); e**(X + Y) = e**X*e**Y*e**(-[X, Y]/2) when [X, Y] is central |
| Trotter product formula | e**(A + B) = lim (e**(A/n)*e**(B/n))**n, error O(1/n) |
| Strang splitting | e**(h*(A + B)) = e**(h*A/2)*e**(h*B)*e**(h*A/2) + O(h**3) (symmetric, second order) |
| Matrix exponential of a nilpotent | N**k = 0 implies e**N = I + N + N**2/2! + ... + N**(k-1)/(k-1)! |
| Matrix geometric series (I - A)**(-1) | I + A + A**2 + ... for spectral radius of A less than 1; (I - A)*(I + A + ... + A**(n-1)) = I - A**n |
| Binomial theorem for commuting matrices (A + B)**n | sum_(k=0..n) C(n, k)*A**(n-k)*B**k (A*B = B*A); e.g. (A + c*I)**n = sum C(n, k)*c**k*A**(n-k) |
| Polynomial factoring lifts to matrices | if p(x) = prod (x - r_i) then p(A) = prod (A - r_i*I) (factors commute); a**2 - b**2 = (a - b)*(a + b) holds for matrices iff the elements commute |
| **Matrix identities of expansion type** | |
| Cayley-Hamilton (3 x 3) | A**3 - tr(A)*A**2 + e_2(A)*A - det(A)*I = 0 with e_2(A) = (tr(A)**2 - tr(A**2))/2 |
| Cayley-Hamilton (2 x 2) | A**2 - tr(A)*A + det(A)*I = 0 |
| Faddeev-LeVerrier recurrence | M_0 = 0, c_n = 1; M_k = A*M_(k-1) + c_(n-k+1)*I, c_(n-k) = -tr(A*M_k)/k; char poly = sum c_j*x**j; also c_(n-k) = (-1)**k*e_k(eigenvalues) with e_k from tr(A**j) by Newton identities |
| Newton identities for matrices | k*e_k(A) = sum_(i=1..k) (-1)**(i-1)*e_(k-i)(A)*tr(A**i), connecting char-poly coefficients and traces |
| Sherman-Morrison formula (A + u*v^T)**(-1) | A**(-1) - (A**(-1)*u*v^T*A**(-1))/(1 + v^T*A**(-1)*u) |
| Woodbury identity (A + U*C*V)**(-1) | A**(-1) - A**(-1)*U*(C**(-1) + V*A**(-1)*U)**(-1)*V*A**(-1) |
| Matrix determinant lemma det(A + u*v^T) | det(A)*(1 + v^T*A**(-1)*u) |
| Sylvester determinant identity det(I + A*B) | det(I + B*A) (also for rectangular A, B of compatible shapes) |
| Push-through identity A*(I + B*A)**(-1) | (I + A*B)**(-1)*A |
| Resolvent identity (A - z*I)**(-1) - (A - w*I)**(-1) | (z - w)*(A - z*I)**(-1)*(A - w*I)**(-1) |
| Hua-type identity A - A*(A + B)**(-1)*A | B - B*(A + B)**(-1)*B = A*(A + B)**(-1)*B = B*(A + B)**(-1)*A (parallel sum) |
| Matrix factorizations (pointers) | A = L*U (Gaussian elimination), A = Q*R, A = L*L^T (Cholesky), A = U*Sigma*V^T (SVD), A = Q*T*Q^H (Schur), A = P*J*P**(-1) (Jordan), A = Q*H*Q^T (Hessenberg), A = X*Lambda*X**(-1) (eigendecomposition); see the matrix and eigen catalogs |
| Block LU / Schur complement factorization | [[A, B], [C, D]] = [[I, 0], [C*A**(-1), I]] * [[A, 0], [0, D - C*A**(-1)*B]] * [[I, A**(-1)*B], [0, I]]; det = det(A)*det(D - C*A**(-1)*B) |
| Kronecker product mixed-product property | (A (x) B)*(C (x) D) = (A*C) (x) (B*D); vec(A*X*B) = (B^T (x) A)*vec(X); det(A (x) B) = det(A)**m*det(B)**n for A n x n, B m x m |
| Weyl algebra [D, x] = 1 | D*x = x*D + 1; D*x**n = x**n*D + n*x**(n-1); [D, f(x)] = f'(x); e**(a*D)*f(x) = f(x + a) |
| Euler operator (x*D)**n | sum_(k=1..n) S(n, k)*x**k*D**k with S the Stirling numbers of the second kind; (x*D)**2 = x**2*D**2 + x*D; x**k*D**k = x*D*(x*D - 1)*...*(x*D - k + 1) |
| Operator binomial for derivative of product | D**n*(f*g) = sum_(k=0..n) C(n, k)*(D**k f)*(D**(n-k) g) (Leibniz); (D - a)**n applied to e**(a*x)*p(x) = e**(a*x)*D**n p(x) |
| Shift operator and differences | E = e**D, Delta = E - 1; Delta**n f(x) = sum_(k=0..n) (-1)**(n-k)*C(n, k)*f(x + k); f(x + n) = sum_(k=0..n) C(n, k)*Delta**k f(x) (Newton forward formula) |
| Newton forward-difference expansion | f(x + t) = sum_(k>=0) C(t, k)*Delta**k f(x) (exact for polynomials f of degree < k_max); Gregory-Newton series |

Polynomial Multiplication, Evaluation & Interpolation Algorithm Table:

| algorithm or identity | formula or complexity |
|---|---|
| **Fast multiplication identities** | |
| Karatsuba split (a_0 + a_1*x)*(b_0 + b_1*x) | a_0*b_0 + ((a_0 + a_1)*(b_0 + b_1) - a_0*b_0 - a_1*b_1)*x + a_1*b_1*x**2 (3 multiplications instead of 4) |
| Karatsuba recurrence | T(n) = 3*T(n/2) + O(n) gives O(n**(log_2 3)) = O(n**1.585) (Karatsuba 1960) |
| Toom-3 evaluation points | evaluate both factors at 0, 1, -1, -2, infinity (5 products of size n/3), interpolate: T(n) = 5*T(n/3) + O(n) = O(n**(log_3 5)) = O(n**1.465) |
| Toom-k general | 2k - 1 evaluation points, O(n**(log_k (2k - 1))) with growing constants; Toom-2 is Karatsuba |
| Schoolbook (convolution) | c_k = sum_(i+j=k) a_i*b_j, O(n*m) operations for degrees n, m |
| Discrete Fourier transform | A_k = sum_(j=0..N-1) a_j*w**(j*k) with w = e**(-2*pi*i/N); inverse a_j = (1/N)*sum_k A_k*w**(-j*k) |
| Convolution theorem | DFT(a * b) = DFT(a) . DFT(b) (pointwise) for cyclic convolution of length N; zero-pad to N >= deg a + deg b + 1 for linear convolution |
| Cooley-Tukey radix-2 FFT | A_k = E_k + w**k*O_k and A_(k + N/2) = E_k - w**k*O_k (E, O the transforms of the even- and odd-indexed halves), T(N) = 2*T(N/2) + O(N) = O(N log N) |
| Bluestein chirp identity | j*k = (j**2 + k**2 - (k - j)**2)/2, turning a DFT of arbitrary length into a convolution (O(N log N) for any N) |
| Number-theoretic transform (NTT) | the DFT over Z/pZ with an N-th root of unity w (N divides p - 1); exact integer convolution mod p, with CRT over several primes for large coefficients |
| Schonhage-Strassen | multiplies n-bit integers in O(n log n log log n) via NTT over Z/(2**m + 1) with 2 as a root of unity of order 2m |
| Harvey-van der Hoeven | multiplies n-bit integers in O(n log n) bit operations (2019) |
| Kronecker substitution | pack f(x, y) into one variable via y = x**D (D > 2*deg_x), multiply as univariate polynomials, unpack; integers: evaluate at x = 2**k with k larger than the coefficient size, multiply integers, read coefficients back |
| NTT-friendly prime 998244353 | 119*2**23 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**23 |
| NTT-friendly prime 469762049 | 7*2**26 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**26 |
| NTT-friendly prime 167772161 | 5*2**25 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**25 |
| NTT-friendly prime 754974721 | 45*2**24 + 1, primitive root 11; supports transforms of every power-of-two length up to 2**24 |
| NTT-friendly prime 1004535809 | 479*2**21 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**21 |
| NTT-friendly prime 7340033 | 7*2**20 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**20 |
| NTT-friendly prime 65537 | 1*2**16 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**16 |
| NTT-friendly prime 12289 | 3*2**12 + 1, primitive root 11; supports transforms of every power-of-two length up to 2**12 |
| **Evaluation, division and gcd** | |
| Horner's rule p(x) | a_0 + x*(a_1 + x*(a_2 + ... + x*a_n)) via b_n = a_n, b_k = a_k + x*b_(k+1); p(x) = b_0 (n multiplications, n additions) |
| Synthetic division by x - r (Ruffini) | b_(n-1) = a_n, b_(k-1) = a_k + r*b_k, remainder b_(-1) = P(r); example x**3 - 6*x**2 + 11*x - 6 divided by x - 1 gives x**2 - 5*x + 6 with remainder 0 |
| Horner for the derivative | P'(r) = c_(n-1) where c is the Horner sequence of the quotient; repeated synthetic division gives all Taylor coefficients P**(k)(r)/k! (Taylor shift in O(n**2)) |
| Estrin's scheme | evaluate p(x) = (a_0 + a_1*x) + x**2*((a_2 + a_3*x) + x**2*(...)) to expose parallelism: depth O(log n) at the price of extra multiplications |
| Clenshaw recurrence (Chebyshev series) | sum_(k=0..n) c_k*T_k(x): b_k = c_k + 2*x*b_(k+1) - b_(k+2), b_(n+1) = b_(n+2) = 0, result = c_0 + x*b_1 - b_2 |
| de Casteljau algorithm (Bernstein basis) | b_i^(r)(t) = (1 - t)*b_i^(r-1)(t) + t*b_(i+1)^(r-1)(t); b_0^(n)(t) = sum_(i=0..n) C(n, i)*t**i*(1 - t)**(n-i)*b_i |
| Bernstein basis partition of unity | sum_(i=0..n) C(n, i)*t**i*(1 - t)**(n-i) = 1; t**k = sum_(i>=k) (C(i, k)/C(n, k))*B_(i,n)(t) (monomial to Bernstein conversion) |
| Division with remainder | A = Q*B + R, deg R < deg B; via Newton inversion of the reversed divisor, time O(M(n)) where M(n) is the cost of multiplication |
| Newton iteration for reciprocal power series | g_(k+1) = g_k*(2 - f*g_k) mod x**(2**(k+1)), g_0 = 1/f(0); quadratic convergence in the x-adic sense |
| Euclid's algorithm in K[x] | gcd(A, B) = gcd(B, A mod B), O(n**2) field operations; half-gcd gives O(M(n) log n) |
| Subresultant PRS | avoids coefficient growth in Z[x] gcd/Euclid by dividing pseudo-remainders by known subresultant factors |
| Multipoint evaluation | evaluate a degree-n polynomial at n points in O(M(n) log n) via the subproduct tree and remainder tree |
| Fast interpolation | recover a degree-n polynomial from n + 1 values in O(M(n) log n); Lagrange: p(x) = sum_j y_j*prod_(k != j) (x - x_k)/(x_j - x_k) |
| Newton divided differences | p(x) = f[x_0] + f[x_0, x_1]*(x - x_0) + f[x_0, x_1, x_2]*(x - x_0)*(x - x_1) + ...; f[x_i, ..., x_j] = (f[x_(i+1), ..., x_j] - f[x_i, ..., x_(j-1)])/(x_j - x_i) |
| Barycentric Lagrange formula | p(x) = (sum_j w_j*y_j/(x - x_j))/(sum_j w_j/(x - x_j)), w_j = 1/prod_(k != j) (x_j - x_k); numerically stable and O(n) per evaluation |
| Interpolation error formula | f(x) - p_n(x) = f**(n+1)(xi)*prod_(i=0..n) (x - x_i)/(n+1)! for some xi in the hull of the nodes and x |
| Chebyshev nodes | x_k = cos((2*k + 1)*pi/(2*n + 2)), k = 0..n minimize max abs prod (x - x_i) on [-1, 1] (equals 2**(-n) = 1/2**n) |
| Taylor shift via convolution | P(x + c) coefficients: b_j = (1/j!)*sum_(i>=j) (i!*a_i)*c**(i-j)/(i-j)! (one convolution, O(M(n))) |
| Polynomial composition | f(g(x)) in O(n**((w+1)/2)) (Brent-Kung) and O(M(n) log n) (Kinoshita-Li 2024) for power series; Horner composition O(n**2 M(n)) |
| Chinese remainder theorem for polynomials | x = a_i mod m_i (m_i pairwise coprime in K[x]) has the unique solution of degree < deg prod m_i given by x = sum a_i*M_i*(M_i**(-1) mod m_i), M_i = prod_(j != i) m_j |
| Resultant computation | Res(f, g) via Sylvester determinant O(n**3), via subresultants O(n**2), via half-gcd O(M(n) log n) |
| Sparse polynomial multiplication | output-sensitive algorithms (Johnson's heap method) take about t_f*t_g*log(min(t_f, t_g)) operations for t_f, t_g terms; Ben-Or/Tiwari interpolates t terms from 2t evaluations |

Ideals, Groebner Bases & Primary Decomposition Table:

| ideal or algorithm | result or invariant |
|---|---|
| **Orders, division and S-polynomials** | |
| Lexicographic order | x**a > x**b iff the first nonzero entry of a - b is positive; elimination order for solving systems |
| Graded lexicographic order | total degree first, ties broken lexicographically |
| Graded reverse lexicographic (grevlex) order | total degree first, ties broken by the last nonzero entry of a - b being negative; typically the fastest order for Buchberger computations |
| Multivariate division algorithm | f = q_1*f_1 + ... + q_s*f_s + r where no term of r is divisible by any LT(f_i); r is unique when {f_i} is a Groebner basis |
| S-polynomial definition S(f, g) | (lcm(LM f, LM g)/LT(f))*f - (lcm(LM f, LM g)/LT(g))*g (cancels the leading terms) |
| S-polynomial example (grlex) S(x**3 - 2*x*y, x**2*y - 2*y**2 + x) | y*(x**3 - 2*x*y) - x*(x**2*y - 2*y**2 + x) = -x**2 |
| Buchberger's first criterion | if the leading monomials of f and g are coprime then S(f, g) reduces to 0 and the pair can be skipped |
| Buchberger's second (chain) criterion | pair (f, g) can be discarded if some h has LM(h) dividing lcm(LM f, LM g) and the pairs (f, h), (h, g) are already processed |
| Faugere's F4 and F5 | F4 batches reductions as sparse linear algebra (Macaulay matrices); F5 avoids all useless zero reductions for regular sequences using signatures |
| Groebner basis size bound | degrees of reduced Groebner bases can be doubly exponential in the number of variables in the worst case: 2*(d**2/2 + d)**(2**(n-1)) for generators of degree d (Dube); ideal membership is EXPSPACE-complete (Mayr-Meyer) |
| FGLM change of order | converts a Groebner basis of a zero-dimensional ideal from one monomial order to another in O(n*D**3) field operations, D = dim K[x]/I |
| **Worked ideals and eliminations** | |
| Circle meets a line, lex x > y: ideal <x**2 + y**2 - 1, x - y> | reduced Groebner basis {x - y, y**2 - 1/2}, giving points (+-sqrt(2)/2, +-sqrt(2)/2) with equal signs |
| Twisted cubic ideal | <x**2 - y, x**3 - z> = <x**2 - y, x*y - z, y**2 - x*z> (grevlex Groebner basis, ideal of the curve (t, t**2, t**3)) |
| Implicitization of (t**2, t**3) | the elimination ideal <x - t**2, y - t**3> intersect K[x, y] = <y**2 - x**3> (cuspidal cubic) |
| Implicitization of the unit circle (rational parametrization) | x = (1 - t**2)/(1 + t**2), y = 2*t/(1 + t**2) eliminates to x**2 + y**2 = 1 |
| Ideal membership | f in <f_1..f_s> iff the remainder of f modulo a Groebner basis of the ideal is 0; example x**3 - x*y**2 in <x**2 - y, ...>: use the division algorithm |
| Intersection of ideals | I intersect J = (t*I + (1 - t)*J) intersect K[x_1..x_n] (eliminate t); for principal ideals <f> intersect <g> = <lcm(f, g)>, with gcd(f, g)*lcm(f, g) = f*g up to units |
| Sum, product and quotient of ideals | I + J = <f_i, g_j>; I*J = <f_i*g_j>; I : J = {h : h*J subset I} = intersection of (I : g_j); I : f**inf (saturation) = elimination of t from I + <1 - t*f> |
| Rabinowitsch trick | f is in the radical of I iff 1 is in the ideal <I, 1 - t*f> of K[x, t] |
| Radical examples | sqrt(<x**2>) = <x>; sqrt(<x**2*y**3>) = <x*y>; sqrt(<x**2 + y**2>) = <x**2 + y**2> over R and = <x + i*y> intersect <x - i*y> over C |
| Primary decomposition example 1 | <x**2, x*y> = <x> intersect <x**2, y> (embedded component at the origin) |
| Primary decomposition example 2 | <x*y> = <x> intersect <y>; <x*y, x*z, y*z> = <x, y> intersect <x, z> intersect <y, z> (three coordinate axes pairwise) |
| Primary decomposition example 3 | <x**2, x*y, y**2> is <x, y>-primary (the square of the maximal ideal) |
| Chinese remainder for ideals | I + J = (1) implies I intersect J = I*J and R/(I*J) = R/I x R/J |
| Hilbert's Nullstellensatz (weak) | V(I) is empty over C iff 1 is in I iff the reduced Groebner basis is {1} |
| Zero-dimensional ideal solving | if I is zero-dimensional and G is a lex Groebner basis, the last polynomial in x_n alone has the x_n-coordinates as roots; the number of solutions (with multiplicity) is dim K[x]/I |
| Shape lemma | for a zero-dimensional radical ideal in generic coordinates the lex Groebner basis has the shape {x_1 - g_1(x_n), ..., x_(n-1) - g_(n-1)(x_n), f(x_n)} |
| Hilbert function and dimension | dim V(I) = degree of the Hilbert polynomial of K[x]/I; Krull's height theorem: a minimal prime over an ideal generated by r elements has height at most r |
| Bezout's theorem (projective) | n hypersurfaces of degrees d_1..d_n in P**n with finitely many common points meet in exactly d_1*...*d_n points over an algebraically closed field counted with multiplicity |
| Boolean ideals | adding the field equations x_i**2 - x_i to an ideal over F_2 makes the quotient the ring of Boolean functions; Groebner bases over F_2 solve XOR/AND (SAT-style) systems |

Noncommutative & Free Algebra Expansion Table:

| expression | identity or count |
|---|---|
| Free algebra words | K<x_1..x_k> has the words as a basis; k**n words of length n; no relations among them |
| Shuffle product of words | (u a) shuffle (v b) = (u shuffle v b) a + (u a shuffle v) b recursively; a shuffle b = a*b + b*a; (a*b) shuffle c = a*b*c + a*c*b + c*a*b; the product of words of lengths m, n has C(m + n, m) terms counted with multiplicity |
| Free Lie algebra dimensions (Witt formula) | dim L_n(k) = (1/n)*sum_(d \| n) mu(d)*k**(n/d); for k = 2: 2, 1, 2, 3, 6, 9, 18, 30 for n = 1..8 (equals the number of Lyndon words of length n) |
| Free Lie algebra low-degree basis | degree 1: x, y; degree 2: [x, y]; degree 3: [x, [x, y]], [y, [x, y]]; degree 4: [x, [x, [x, y]]], [y, [x, [x, y]]], [y, [y, [x, y]]] |
| Poincare-Birkhoff-Witt | U(g) has basis of ordered monomials x_1**(a_1)*...*x_n**(a_n); gr U(g) = Sym(g); the free associative algebra is U of the free Lie algebra |
| Magnus expansion | solution of Y' = A(t)*Y is Y = exp(Omega(t)) with Omega = int A + (1/2) int int [A(t_1), A(t_2)] (t_2 < t_1) + ... |
| Dyson series (time-ordered exponential) | T exp(int_0^t A(s) ds) = I + sum_(n>=1) int_(t >= t_1 >= ... >= t_n >= 0) A(t_1)*...*A(t_n) dt_n...dt_1 |
| Chen's iterated integrals | the signature of a path is the sequence of iterated integrals int dx_(i_1)...dx_(i_n); it satisfies the shuffle relations and Chen's identity (multiplicativity under concatenation) |
| Quaternion algebra | i**2 = j**2 = k**2 = i*j*k = -1, i*j = k, j*i = -k; (a + b*i + c*j + d*k)*(a - b*i - c*j - d*k) = a**2 + b**2 + c**2 + d**2 |
| Pauli matrix algebra | sigma_x*sigma_y = i*sigma_z (cyclic), sigma_j**2 = I, sigma_x*sigma_y + sigma_y*sigma_x = 0; (a . sigma)*(b . sigma) = (a . b)*I + i*(a x b) . sigma |
| Clifford algebra relations | e_i*e_j + e_j*e_i = 2*g_(ij); v**2 = g(v, v); the exterior algebra is the case g = 0, with x wedge y = -y wedge x and dimension 2**n |
| Exterior algebra expansions | (a_1*e_1 + ... + a_n*e_n) wedge (b_1*e_1 + ... + b_n*e_n) = sum_(i<j) (a_i*b_j - a_j*b_i)*e_i wedge e_j; dim Lambda**k(K**n) = C(n, k) |
| Amitsur-Levitzki theorem | the standard polynomial s_(2n)(A_1..A_(2n)) = sum over permutations sigma of sgn(sigma)*A_(sigma(1))*...*A_(sigma(2n)) vanishes for all n x n matrices (smallest polynomial identity of M_n) |
| Cayley-Dickson doubling | R, C, H, O arise by (a, b)*(c, d) = (a*c - conj(d)*b, d*a + b*conj(c)); multiplicative norm identity holds up to octonions (Hurwitz) |
| Hall-Witt identity (group commutator) | [[x, y**(-1)], z]**y * [[y, z**(-1)], x]**z * [[z, x**(-1)], y]**x = 1 (with [a, b] = a**(-1)*b**(-1)*a*b and a**b = b**(-1)*a*b) |
| Group commutator expansion | [a*b, c] = [a, c]**b * [b, c] and [a, b*c] = [a, c]*[a, b]**c |

Generating Function & Series Expansion Table:

| generating function or rational function | coefficient formula |
|---|---|
| **Rational functions and linear recurrences** | |
| Geometric series 1/(1 - a*x) | sum_(n>=0) a**n*x**n for abs(a*x) < 1 |
| Repeated pole 1/(1 - x)**m | sum_(n>=0) C(n + m - 1, m - 1)*x**n; x/(1 - x)**2 = sum n*x**n; x*(1 + x)/(1 - x)**3 = sum n**2*x**n |
| Two simple poles 1/((1 - a*x)*(1 - b*x)) | sum_(n>=0) (a**(n+1) - b**(n+1))/(a - b)*x**n for a != b |
| Fibonacci generating function | x/(1 - x - x**2) = sum_(n>=0) F_n*x**n; F_n = (phi**n - psi**n)/sqrt(5), phi, psi = (1 +- sqrt(5))/2 |
| Rational function coefficient via residues | for deg P < deg Q with simple poles r_i of Q: [x**n] P(x)/Q(x) = -sum_i P(r_i)/(Q'(r_i)*r_i**(n+1)) (n >= 0) |
| Rational function coefficient via partial fractions | P/Q = sum A_(ij)/(x - r_i)**j expands termwise with 1/(x - r)**j = (-1)**j/r**j * sum_n C(n + j - 1, j - 1)*(x/r)**n (see the partial-fractions catalog) |
| Linear recurrence characteristic polynomial | a_n = c_1*a_(n-1) + ... + c_d*a_(n-d) has gf P(x)/(1 - c_1*x - ... - c_d*x**d) with deg P < d; closed form sum of (polynomial in n)*r**n over the roots r of x**d - c_1*x**(d-1) - ... - c_d |
| Partitions into parts 1 and 2 | 1/((1 - x)*(1 - x**2)) = sum_(n>=0) (floor(n/2) + 1)*x**n |
| Coin-change generating function | prod_(c in coins) 1/(1 - x**c); number of ways to make change for n with coins 1, 5, 10, 25, 50 is the coefficient of x**n |
| Rational function Pade connection | the [L/M] Pade approximant P_L/Q_M has the same Taylor series through order L + M (Frobenius/Hankel determinant condition) |
| **Algebraic and exponential generating functions** | |
| Catalan generating function C(x) | (1 - sqrt(1 - 4*x))/(2*x), satisfying C = 1 + x*C**2; coefficients C(2n, n)/(n + 1) = 1, 1, 2, 5, 14, 42, 132 |
| Lagrange inversion for Catalan | with w = C - 1 = x*(1 + w)**2: [x**n] C(x) = (1/n)*C(2n, n - 1) = C(2n, n)/(n + 1) for n >= 1 |
| Cayley tree function T(x) | x*e**T = T, T(x) = sum_(n>=1) n**(n-1)*x**n/n! for abs(x) < 1/e |
| Lambert W series | W(x) = sum_(n>=1) (-n)**(n-1)*x**n/n! for abs(x) < 1/e, solving W*e**W = x |
| Exponential generating function of Bell numbers | sum_(n>=0) B_n*x**n/n! = e**(e**x - 1); B_n = 1, 1, 2, 5, 15, 52, 203, 877, 4140 |
| Stirling numbers of the second kind | (e**x - 1)**k/k! = sum_(n>=k) S(n, k)*x**n/n! |
| Stirling numbers of the first kind | ln(1 + x)**k/k! = sum_(n>=k) s(n, k)*x**n/n! with signed s; (1 + x)**t = sum_n t_(n)*x**n/n! with falling factorial t_(n); x_(n) = sum_k s(n, k)*x**k with signed s |
| Bernoulli numbers x/(e**x - 1) | sum_(n>=0) B_n*x**n/n! = 1 - x/2 + x**2/12 - x**4/720 + x**6/30240 - ... for abs(x) < 2*pi |
| Euler numbers 1/cosh(x) | sum_(n>=0) E_(2n)*x**(2n)/(2n)! with E_0, E_2, E_4, E_6 = 1, -1, 5, -61 for abs(x) < pi/2 |
| Hermite polynomials generating function | e**(2*x*t - t**2) = sum_(n>=0) H_n(x)*t**n/n! |
| Legendre polynomials generating function | 1/sqrt(1 - 2*x*t + t**2) = sum_(n>=0) P_n(x)*t**n for abs(t) < 1 (abs(x) <= 1) |
| Chebyshev T generating function | (1 - x*t)/(1 - 2*x*t + t**2) = sum_(n>=0) T_n(x)*t**n |
| Binomial generating function (1 + x)**alpha | sum_k C(alpha, k)*x**k; central binomial 1/sqrt(1 - 4*x) = sum C(2n, n)*x**n |
| Motzkin numbers generating function | M(x) = (1 - x - sqrt(1 - 2*x - 3*x**2))/(2*x**2), M = 1 + x*M + x**2*M**2; coefficients 1, 1, 2, 4, 9, 21, 51, 127 |
| Lagrange inversion statement | if w = x*phi(w), then [x**n] w**k = (k/n)*[u**(n-k)] phi(u)**n and [x**n] H(w) = (1/n)*[u**(n-1)] H'(u)*phi(u)**n |
| Cauchy product | (sum a_n*x**n)*(sum b_n*x**n) = sum_n (sum_(k=0..n) a_k*b_(n-k))*x**n; exponential gf product has binomial convolution c_n = sum_k C(n, k)*a_k*b_(n-k) |
| Euler transform | prod_(n>=1) (1 - x**n)**(-b_n) = sum a_n x**n with n*a_n = sum_(k=1..n) c_k*a_(n-k), c_k = sum_(d \| k) d*b_d |
| Series reversion (first terms) | if y = x + a*x**2 + b*x**3 + ... then x = y - a*y**2 + (2*a**2 - b)*y**3 + ...  |
| Series of 1/(1 + x**2) and 1/(1 + x) | sum_(n>=0) (-1)**n*x**(2n) for abs(x) < 1; ln(1 + x) = sum_(n>=1) (-1)**(n-1)*x**n/n for -1 < x <= 1 |
| Hypergeometric series 2F1 | 2F1(a, b; c; x) = sum_(n>=0) (a)_n*(b)_n/((c)_n*n!)*x**n, abs(x) < 1; (1 - x)**(-a) = 1F0(a; ; x), ln(1 + x) = x*2F1(1, 1; 2; -x), arcsin(x) = x*2F1(1/2, 1/2; 3/2; x**2) |

Integer Factoring & Number-Theoretic Algorithm Table:

| algorithm or integer | result or complexity |
|---|---|
| **Algorithms and complexity** | |
| Trial division | test primes up to floor(sqrt(n)); a composite n has a prime factor at most sqrt(n); cost O(sqrt(n)) divisions (O(sqrt(n)/ln n) with a prime list) |
| Sieve of Eratosthenes | lists all primes up to N in O(N log log N) time and O(N) space (segmented version O(sqrt N) space) |
| Fermat's difference of squares method | n = a**2 - b**2 = (a - b)*(a + b): try a = ceil(sqrt(n)), ceil(sqrt(n)) + 1, ... until a**2 - n is a square; fast when n has two factors near sqrt(n) |
| Lehman's method | factors n in O(n**(1/3)) time by searching for 4*k*n = a**2 - b**2 with k up to n**(1/3) |
| Shanks's SQUFOF | finds a factor of n in about n**(1/4) steps using the continued fraction expansion of sqrt(n) and infrastructure of binary quadratic forms |
| Pollard's rho | iterate x -> x**2 + c mod n; with Floyd or Brent cycle detection a factor p is found after about sqrt(pi*p/2) steps (heuristic), so O(n**(1/4)) for the smallest factor p <= sqrt(n) |
| Pollard's p - 1 | compute a**M mod n for M a product of prime powers up to bound B; gcd(a**M - 1, n) is a factor if p - 1 is B-smooth for some prime p dividing n (stage 2 allows one larger prime) |
| Williams' p + 1 | works with Lucas sequences V_M(P) mod n; succeeds when p + 1 (for suitable P) is B-smooth |
| Lenstra's elliptic curve method (ECM) | random curve over Z/nZ, compute [M]P; failure of an inversion reveals a factor; expected L_p[1/2, sqrt(2)] time where p is the smallest prime factor, memory-light |
| Dixon's random squares / CFRAC | collect relations x**2 = product of small primes (mod n), solve a linear system over F_2 for a square product, then gcd(x - y, n); L_n[1/2, sqrt(2)] (Dixon), L_n[1/2, sqrt(3/2)] heuristically for CFRAC |
| Quadratic sieve | sieve values of Q(x) = (x + floor(sqrt(n)))**2 - n for B-smooth values, combine by linear algebra over F_2; heuristic L_n[1/2, 1] |
| General number field sieve | sieve in two number fields Z[alpha] and Z[m]; heuristic L_n[1/3, (64/9)**(1/3)] = L_n[1/3, 1.923]; fastest known for large n (record: RSA-250, 829 bits, 2020) |
| Special number field sieve | L_n[1/3, (32/9)**(1/3)] = L_n[1/3, 1.526] for numbers of special form r**e +- s with small r, s |
| Shor's algorithm | factors n in O((log n)**2 (log log n)(log log log n)) quantum gate operations using order finding; polynomial time on a quantum computer |
| Smooth numbers estimate | Psi(x, y) ~ x*rho(u), u = ln x/ln y; the probability a random integer near x is x**(1/u)-smooth is about u**(-u) |
| Miller-Rabin probabilistic test | n - 1 = 2**s*d; n passes base a if a**d = 1 or a**(2**r*d) = -1 mod n for some 0 <= r < s; a composite passes at most 1/4 of the bases (Rabin), so k random bases give error at most 4**(-k) |
| Deterministic Miller-Rabin bases | n < 3,215,031,751: bases 2, 3, 5, 7; n < 3.4*10**14: bases 2, 3, 5, 7, 11, 13, 17; n < 2**64: bases 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37 |
| AKS primality test | deterministic polynomial time, O~((log n)**6) (improved versions) based on (x + a)**n = x**n + a mod (n, x**r - 1) |
| Lucas-Lehmer test | M_p = 2**p - 1 (p odd prime) is prime iff s_(p-2) = 0 mod M_p where s_0 = 4, s_(k+1) = s_k**2 - 2 |
| Pocklington criterion | if n - 1 = F*R with F > sqrt(n) fully factored and for each prime q dividing F some a satisfies a**(n-1) = 1 and gcd(a**((n-1)/q) - 1, n) = 1 then n is prime |
| Fermat pseudoprimes and Carmichael numbers | composite n with a**(n-1) = 1 mod n for all a coprime to n are Carmichael numbers (Korselt: squarefree and p - 1 divides n - 1 for all primes p dividing n); 561 is the smallest; infinitely many exist (Alford-Granville-Pomerance) |
| Euler's totient from the factorization | phi(n) = n*prod_(p \| n) (1 - 1/p); sigma(n) = prod (p**(e+1) - 1)/(p - 1); d(n) = prod (e + 1) |
| RSA connection | n = p*q, phi(n) = (p - 1)*(q - 1); knowing phi(n) or the private exponent d lets one factor n in polynomial time (with probability at least 1/2 for a random base) |
| Number of primes up to x | pi(x) ~ x/ln(x) (prime number theorem); pi(10**k) = 4, 25, 168, 1229, 9592, 78498, 664579 for k = 1..7 |
| **Worked factorizations (checked by exact integer arithmetic)** | |
| Factorization of 91 | 7 * 13 |
| Factorization of 221 | 13 * 17 |
| Factorization of 561 | 3 * 11 * 17 |
| Factorization of 1105 | 5 * 13 * 17 |
| Factorization of 1729 | 7 * 13 * 19 |
| Factorization of 2465 | 5 * 17 * 29 |
| Factorization of 8051 | 83 * 97 |
| Factorization of 10001 | 73 * 137 |
| Factorization of 1000001 | 101 * 9901 |
| Factorization of 2**11 - 1 = 2047 | 23 * 89 |
| Factorization of 2**23 - 1 = 8388607 | 47 * 178481 |
| Factorization of 2**29 - 1 = 536870911 | 233 * 1103 * 2089 |
| Factorization of F_5 = 2**32 + 1 = 4294967297 | 641 * 6700417 |
| Factorization of F_6 = 2**64 + 1 = 18446744073709551617 | 274177 * 67280421310721 |
| Factorization of 3**20 - 1 = 3486784400 | 2**4 * 5**2 * 11**2 * 61 * 1181 |
| Prime check 1000003 | prime |
| Factorization of 2**67 - 1 = 147573952589676412927 (Cole, 1903) | 193707721 * 761838257287 |
| Fermat's method on 8051 | a = ceil(sqrt(8051)) = 90, 90**2 - 8051 = 49 = 7**2, so 8051 = (90 - 7)*(90 + 7) = 83*97 |
| Fermat's method on 5959 | 5959 = 80**2 - 441 = (80 - 21)*(80 + 21) = 59*101 |
| Pollard rho on 8051, f(x) = x**2 + 1, x_0 = 2 | finds the factor 97 after 3 Floyd steps (gcd(abs(x - y), n) = 97) |
| Pollard p-1 on 299 = 13*23 with a = 2, bound B = 4 | gcd(2**(4!) - 1, 299) = 13 (13 - 1 = 12 divides 4! = 24, while 23 - 1 = 22 does not) |

Canonical Forms, Identity Testing & Numerical Verification Table:

| task | method or guarantee |
|---|---|
| **Canonical forms** | |
| Expanded (distributed) normal form | sum of monomials c_alpha*x**alpha sorted by a monomial order; unique for each polynomial; can swell exponentially: (x_1 + ... + x_m)**n has C(n + m - 1, m - 1) terms |
| Recursive (Horner) normal form | nested univariate form a_0 + x*(a_1 + x*(...)) with coefficients in the remaining variables; minimizes multiplications for evaluation, not unique across variable orders |
| Factored squarefree normal form | f = c*prod g_i**i over Z[x] with g_i squarefree, pairwise coprime, primitive, positive leading coefficient; unique up to ordering |
| Normal form modulo an ideal | reduction modulo the reduced Groebner basis gives a unique representative of each residue class, so equality in K[x]/I is decidable |
| Rational function canonical form | P/Q with gcd(P, Q) = 1, Q monic (or integer content normalized); gcd by Euclid or modular methods; zero test is P = 0 |
| Chebyshev/orthogonal basis conversion | monomial and Chebyshev bases are related by the triangular matrices of T_n coefficients (see the Chebyshev rows); conversion is ill-conditioned for large degrees on [-1, 1] |
| Canonical form of a radical expression | express in a basis of a number field Q(alpha) as sum c_i*alpha**i (reduced modulo the minimal polynomial); equality then reduces to coefficient comparison |
| Trigonometric polynomial normal form | rewrite in e**(i*x) (Laurent polynomial in z = e**(i*x)) or in the Chebyshev basis T_n(cos x); equal functions have equal Laurent coefficients |
| **Identity testing** | |
| Polynomial identity by points | a polynomial of degree at most d that vanishes at d + 1 distinct points is identically zero; two univariate polynomials of degree at most d agreeing at d + 1 points are equal |
| Schwartz-Zippel testing | choose each variable uniformly from a set S; a nonzero polynomial of total degree d vanishes with probability at most d/abs(S); repeat k times for error (d/abs(S))**k |
| Modular identity testing | evaluate both sides modulo a random large prime p; a nonzero integer value of size N has at most log N/log p chances to vanish |
| Sparse zero test (Ben-Or/Tiwari) | a polynomial with at most t terms is identically zero iff it vanishes at the 2*t points (p_1**j, ..., p_n**j), j = 0..2*t - 1, for distinct primes p_i |
| Zero-equivalence is undecidable in general | Richardson's theorem: for expressions built from Q, pi, ln 2, the variable x, +, *, sin, exp and abs, deciding E(x) = 0 is undecidable; for exp-log constants it follows from Schanuel's conjecture |
| Lindemann-Weierstrass consequence | e**alpha is transcendental for every nonzero algebraic alpha; hence e and pi are transcendental (their joint algebraic independence is open) |
| Gelfond-Schneider | a**b is transcendental for algebraic a != 0, 1 and algebraic irrational b (e.g. 2**sqrt(2), e**pi = (-1)**(-i)) |
| Identity family verification | to verify an identity family F(n; x) = G(n; x) numerically, test several n and several random x (include edge cases: 0, 1, negatives, large, complex) and compare relative errors against 1e-12 in double precision |
| Interval/exact verification | rational arithmetic (fractions) or integer arithmetic checks polynomial identities exactly; interval arithmetic certifies inequalities and function identities up to rounding |
| **Numerical stability of expanded forms** | |
| Difference of squares in floating point | a**2 - b**2 loses digits when a is close to b; (a - b)*(a + b) is accurate |
| Half-angle cancellation | 1 - cos(x) for small x loses precision; use 2*sin(x/2)**2 |
| Square-root difference | sqrt(x + 1) - sqrt(x) for large x loses digits; use 1/(sqrt(x + 1) + sqrt(x)) |
| Quadratic formula cancellation | for b**2 >> 4*a*c compute q = -(b + sgn(b)*sqrt(b**2 - 4*a*c))/2, roots q/a and c/q (no cancellation) |
| Expanded versus Horner form accuracy | Horner evaluation has backward error O(n*u) and, with compensation (Graillat-Langlois-Louvet), twice-working-precision accuracy; the monomial expansion of prod (x - k), k = 1..20 (Wilkinson) is extremely ill-conditioned: perturbing the x**19 coefficient by 2**(-23) turns several roots into complex pairs |
| log1p and expm1 | log1p(x) = ln(1 + x), expm1(x) = e**x - 1 computed without cancellation for small x; softplus, logsumexp and sigmoid use these stable forms |
| Kahan summation | compensated summation reduces the rounding error bound from O(n*u) to O(u) (plus O(n*u**2)) for sum of n terms |
| hypot and scaling | hypot(a, b) = sqrt(a**2 + b**2) computed as max*sqrt(1 + (min/max)**2) avoids overflow and underflow |
| Binomial coefficients without overflow | C(n, k) = prod_(i=1..k) (n - k + i)/i computed in this order stays integral at every step (each partial product is C(n - k + i, i)) |
| Large power expansion by repeated squaring | x**n in O(log n) multiplications; binary exponentiation also works modulo m and in any monoid (matrices, polynomials) |

==== FALLBACK AND APPROXIMATION METHODS: FACTOR AND EXPAND ====
Diagnosis for factor and expand fallbacks:
Route choice by coefficient domain: univariate over GF(q) -> distinct-degree plus equal-degree splitting; univariate over Z or Q -> modular factoring with Hensel lifting and recombination (Zassenhaus for few factors, van Hoeij LLL for many); multivariate dense -> evaluate to univariate, factor, lift (Wang EEZ); multivariate sparse -> sparse Hensel or Zippel-type interpolation; floating coefficients -> numerical roots or approximate factorisation; only identity testing needed -> Schwartz-Zippel.
Route choice for expansion by output size: if the expanded product has T terms and T is below memory, use sparse heaps (Johnson, Monagan-Pearce) with O(T log m) cost for m terms per factor; if the output is dense of degree d use FFT or NTT multiplication in O(d log d); if only a few coefficients are needed use binary splitting or Kronecker evaluation and never expand fully.
Swell warning thresholds: product of k polynomials of degree d each with t terms has up to t**k terms but at most (kd+1)**v for v variables; a symbolic expansion exceeding about 1e7 terms should be replaced by a black-box evaluation scheme or a modular computation with CRT.
Factoring infeasible signature: Swinnerton-Dyer polynomials (degree 2**k, irreducible over Q but reducible mod every prime) force the Zassenhaus recombination to try 2**(deg/2) subsets, which the van Hoeij LLL knapsack avoids; if a factorisation seems to run forever check for modular splitting more than 30 factors.
Numerical versus exact decision: coefficients known to precision delta only -> factorisation is an ill-posed problem unless a structure (multiplicity, factor degrees) is imposed; use approximate factorisation with the distance to the nearest reducible polynomial reported and accept the factors only when it is below delta.
Univariate factoring over finite fields and Z:
Squarefree factorisation prelude (Yun) over Q or GF(p): D = prod b_i**i by repeated gcd, O(M(n) log n), mandatory before distinct-degree factorisation; in characteristic p handle f' = 0 by p-th root; skipping it makes all later algorithms return repeated factors.
Distinct-degree factorisation (DDF) over GF(q): g_i = gcd(f, x**(q**i) - x) for i = 1..n/2, x**(q**i) mod f computed by modular composition, O(n**2 log q) classical, O(n**1.815 log q) with Kaltofen-Shoup baby-step giant-step composition; the product of all irreducible factors of degree i is isolated.
Cantor-Zassenhaus equal-degree splitting: for odd q and factors of degree d, gcd(a**((q**d - 1)/2) - 1, f) for random a splits with probability at least 1/2 (a spot check over GF(7) on x**3 - x found nontrivial splits within 20 trials); for q = 2**k use the trace map; expected cost O(M(n) log n log q) total.
Berlekamp algorithm: nullspace of (Q - I) where Q is the Frobenius matrix x**(q*i) mod f of size n by n gives the number of irreducible factors r = dim nullspace, factors from gcd(f, g - s) for s in GF(q); cost O(n**3 + r*q*n**2), good for small q (q below 100) and n below ~1000, bad for large q (use Cantor-Zassenhaus).
Kaltofen-Shoup fast factoring: polynomial composition by the Brent-Kung algorithm with fast rectangular matrix multiplication gives O(n**1.815 log q) field operations for DDF and the first subquadratic-in-n factoring; the practical break-even over classical O(n**2) is at n around 3000; Kedlaya-Umans gives n**1.5 log**(1+o(1)) q theoretical bound.
Frobenius map by Kedlaya-Umans modular composition: n**(1+o(1)) bit complexity for composing mod f over GF(q) but with huge constants, no implementation beats Brent-Kung below degree 10**5; recorded as a theoretical baseline.
NTL, FLINT and Shoup factoring pipeline: squarefree, DDF with baby-step giant-step with gcd batching, EDF with Cantor-Zassenhaus; for n = 2**20 over GF(2**64) known records take hours, over GF(2) n = 10**6 takes minutes using bit-packed carry-less multiplication (PCLMUL).
Irreducibility test by Rabin and Ben-Or: f irreducible of degree n over GF(q) iff x**(q**n) = x mod f and gcd(x**(q**(n/p)) - x, f) = 1 for each prime p dividing n; cost O(M(n) n log q) naive; Ben-Or stops early with mean cost O(M(n) log n log q) for random f since most f have a small factor.
Factoring over Z and Q:
Zassenhaus algorithm: factor f mod a good prime p (squarefree image), Hensel lift to p**k with p**k above 2*B*lc where B is the Mignotte bound, then try all subsets of modular factors for true divisors; worst case 2**r subsets for r modular factors; practical for r below ~15; the Mignotte bound is B = 2**n*norm2(f) for factor norms.
Hensel lifting quadratic versus linear: quadratic lifting doubles the precision per step with cost M(n) at precision 2**k times log p, total O(M(n) log n) bit ops times log of the bound; linear lifting (Zassenhaus original) costs O(n) more steps but each step is cheaper, quadratic is preferred above degree 30.
Mignotte factor bound and bit size: any factor g of f in Z[x] satisfies norm_inf(g) <= binomial(n, n/2)*norm_2(f)-type bound; the lifting modulus must exceed 2*lc*B so the symmetric residues represent true coefficients; wrong bound gives missed factors silently.
van Hoeij LLL recombination: build a lattice from traces of the modular factors' products and reduce with LLL so true factors appear as short vectors, polynomial time and in practice solves r above 100 modular factors in seconds where Zassenhaus is exponential; cost dominated by lifting to higher precision and an LLL on a matrix of dimension about r + 20.
Belabas-van Hoeij-Kluners-Steel LLL improvements: use partial lifting with gradual addition of traces and early abort via the Schoenhage condition; speeds recombination by 10 to 100 times on polynomials with several hundred modular factors compared to the first van Hoeij implementation.
Swinnerton-Dyer polynomials as the worst case: prod (x +- sqrt(p_1) +- ... +- sqrt(p_k)) of degree 2**k is irreducible over Q but splits into factors of degree 1 or 2 mod every prime; Zassenhaus tries about 2**(2**(k-1)) subsets, van Hoeij solves with one LLL call.
Kaltofen-Musser-Saunders and Lenstra-Lenstra-Lovasz original: polynomial time factoring over Q in O(n**12 + n**9 (log norm)**3) bit operations proven; practical modern implementations (NTL, FLINT) use van Hoeij and are orders faster than the proven bound; degree 2401 with large coefficients factors in seconds.
Choice of the prime for modular factoring: choose p with f squarefree mod p and few factors by trying 3 to 5 small primes and selecting the one with fewest modular factors; the product of factor-degree sets gives a degree-set intersection that rules out many subsets before recombination.
Degree set pruning: combine the degree sets of factors modulo several primes (subset-sum with the Boolean intersection) to discard impossible factor degrees; often proves irreducibility with no lifting, accuracy exact, cost negligible, success probability high for random polynomials.
Factorisation over number fields (Trager, Lenstra, Belabas): reduce f over K = Q(alpha) to a norm N(f(x - s*alpha)) = Resultant_y(m(y), f(x - s*y)) in Q[x] for a shift s with N squarefree, factor over Q, then lift gcds back; cost dominated by the resultant of degree n*[K:Q]; Belabas's lifting algorithm avoids the norm blow-up for large extension degrees.
Absolute factorisation (Gao, Cheze-Lecerf, Kaltofen): factor over the algebraic closure of Q by finding a minimal number field containing coefficients of absolutely irreducible factors, using the trace of a factor or a suitable specialisation; deterministic polynomial time for bivariate case, practical to degree about 60.
Sparse and multivariate factoring:
Kronecker substitution reduction: substitute x_i = x**(D**i) with D above max degree to map multivariate to univariate, factor, then invert; correct only if factors map back to monomial-valid exponents (the substitution can create spurious factors), practical for very low degree only.
Hensel lifting multivariate (Wang EEZ): choose evaluation point alpha making f(x, alpha) squarefree and the leading coefficient factors distinct, factor the univariate image, then lift variable by variable with the multivariate Diophantine solver; cost O(d**v) dense; failure when the leading coefficient is non-trivial (leading coefficient problem solved by Wang's distribution or Kaltofen's method).
Wang leading coefficient correction: factor the leading coefficient lc(f), distribute prime factors to univariate factors by their degree-compatible values at alpha, then use the scaling lc_j/lc_j(alpha) so lifting is monic-like; fails if the evaluation point yields non-distinct factor values (diagnose by repeated gcd failure and retry another alpha).
Kaltofen multivariate factoring without leading coefficient problem: use random shifts to make the polynomial monic in the main variable (shift x_1 -> x_1 + a), lifting from the origin over the power series ring with quadratic convergence; polynomial time for dense input, expected degree-cubed behaviour.
Sparse Hensel lifting (Monagan-Tuncer): lift with sparse interpolation of the factor coefficients (Zippel) in the Diophantine step, cost scaling with the number of terms of the factors rather than the dense box (d**v), good for polynomials with 100 to 10000 terms in 10 to 50 variables.
Zippel sparse interpolation: determine one variable at a time, with the support from the previous variable as skeleton; probabilistic, cost O(n*t*d) evaluations for n variables, t terms, degree d, error probability bounded by Schwartz-Zippel (deg/|S|) per test; spot check of the test (x+y)**2 vs x**2+y**2+xy on |S|=50 gave a false-positive rate 0.040 versus bound 0.040.
Ben-Or and Tiwari sparse interpolation: evaluate at geometric progressions (p_1**k, ..., p_n**k) for k = 0..2t-1 and recover the monomials from the Hankel-Berlekamp-Massey step; 2t evaluations only, but needs exact arithmetic and discrete logs in the final decoding (small primes p_i give monomial values as integers).
Javadi-Monagan parallel sparse interpolation: black-box evaluation in many independent points modulo a smooth prime, parallel speedup near linear in the number of cores; handles 10**6 term polynomials; failure when the black-box support exceeds the term bound (detect by an extra verification point).
Giesbrecht-Roche diversification: replace variables by x_i -> c_i*x_i with random c_i so all coefficients are distinct, enabling sparse interpolation with 2t evaluations (the Prony-like algorithm) and a verification point; small t but large degree handled with cost polynomial in log of degree.
Sparse polynomial multivariate factoring by Hensel with Newton polytope: factor the Newton polytope (Minkowski sum decomposition) before any algebra; a polynomial whose Newton polygon is indecomposable (Ostrowski) is irreducible, a necessary-condition test that costs O(t log t) and settles many sparse cases.
Bivariate factoring by Lecerf or Bostan-Lecerf-Salvy-Schost-Wiebelt: lift factors with a quasi-linear complexity O(d**(w/2+1)) bit operations in total degree d for matrix exponent w, in practice O(d**3), by the Newton-Hensel method with a reduction to a linear system of size d; used for plane curves.
Resultant-based irreducibility of bivariate f: f(x, y) absolutely irreducible iff the Gao-Rodrigues system of partial differential equations has a one-dimensional nullspace, linear algebra of size 2*d_x*d_y, O(d**3) with the structured version O(d**2.37); gives the exact decision without factoring.
Numerical factoring:
Root finding then grouping: find all roots numerically with Aberth, then group roots into factor sets by multiset coefficient reconstruction; accuracy limited by root conditioning, unsuitable for clusters; the grouping into integer-coefficient factors uses LLL on approximate coefficient vectors (Lenstra-style) to recognise exactness.
Approximate univariate factorisation by Gauss-Newton: given approximate degree split f approx u*v, solve for corrections (du, dv) with du*v + u*dv = f - u*v and degree constraints, a Sylvester linear system, quadratic convergence of the iteration for coprime u, v; cost O(n**3) dense, O(n**2) structured.
Kaltofen-May-Yang-Zhi approximate factorisation: given a polynomial near a product of factors of known degrees, find the nearest factorisation by Gauss-Newton on the factor coefficients, with the starting values from numerical roots and the certificate from a bound on the Sylvester matrix smallest singular value; extends to multivariate input by interpolation of the univariate pieces.
Gao-Kaltofen-May-Yang-Zhi bivariate approximate factorisation: absolute factorisation of bivariate f over the complex numbers using Ruppert matrix nullspace (Gao 2003) with SVD; the rank deficiency tolerance gives the number of absolute factors and the nullspace gives the logarithmic derivative; cost O(d**6) for d degree in each variable.
Approximate GCD (Corless-Gianni-Trager-Watt, Zeng, Kaltofen-Yang-Zhi, Sanuki): SVD of the Sylvester matrix S(f, g) with singular values below tol gives the degree of gcd, the nullspace gives cofactors; structured total least squares gives the nearest pair with exact gcd of that degree; used both for factoring and for squarefree decompositions of inexact data.
Pejorative manifold method for repeated factors: Gauss-Newton on the multiplicity pattern (as in Zeng MultRoot for roots) gives the nearest polynomial with prescribed factor multiplicities with error eps instead of eps**(1/m); the pattern selection by gcd chain with the smallest singular value gap.
Hankel-Euclid approximate factorisation: Hankel matrix of the coefficient series factored by the Euclidean algorithm provides the approximate factors for smooth data; used when the structure is rational (f/g) with unknown degrees.
Numerical irreducibility by Newton polygon and Eisenstein-like estimates: Newton polygon of f(x) with respect to a prime or to the real size (log abs a_i) gives the factor root moduli; segments with integer slope and length dividing must be absent for an irreducible polynomial; cost O(n log n), used as a necessary condition screen.
Floating-point factoring errors: eigenvalue or root condition kappa_k = sum_j abs(a_j)*abs(z_k)**j/(abs(z_k)*abs(f'(z_k))) amplifies coefficient errors in the reconstructed factors; the product of computed factors reproduces f with relative backward error about n*eps*max kappa, not eps, so always report the residual norm of f - prod u_i.
Fast multiplication of polynomials and integers:
Karatsuba multiplication: three half-size products give O(n**1.585), break-even with schoolbook at about 16 to 32 coefficients in double and 20 to 40 limbs for integers; error-free for exact arithmetic, with floating point forward error bound O(n**0.585) times the schoolbook bound constant.
Toom-Cook k-way: Toom-3 uses 5 evaluations at 0, 1, -1, -2, infinity giving O(n**1.465), break-even about 100 to 300 limbs; Toom-4 O(n**1.404), Toom-6.5 and Toom-8.5 in GMP cover the range between Karatsuba and FFT; division by 2, 3 exact in the interpolation step.
Cook-Toom evaluation point choice: points 0, +-1, +-2, +-1/2, infinity minimise growth of the interpolation matrix coefficients; for floating-point polynomial use Chebyshev-like points (Winograd) to keep the conditioning of the evaluation-interpolation matrix below 1e3 for k up to 6.
FFT multiplication over C in double: split coefficients into b-bit pieces so that the result coefficients below 2**53 / (n * 2**(2b)); error of the FFT product about eps*log2(n)*norm(a)*norm(b), so b around 15 to 16 bits for n up to 2**20; cost O(n log n) with constant about 5 n log2 n real flops per transform.
Number theoretic transform (NTT) multiplication: use primes p = c*2**k + 1 with fast Montgomery reduction, three primes (e.g. 998244353, 167772161, 469762049) cover products up to 2**90 with CRT; exact, cost 3 forward + 3 inverse transforms per product, about 3 times floating FFT per bit but with no error analysis.
Truncated Fourier transform and middle product: multiply polynomials of non-power-of-two size by the truncated FFT (van der Hoeven) saving up to a factor 2 near powers of two; the middle product for Newton iteration halves the cost of series inversion; both are exact reorganisations.
Schonhage-Strassen integer multiplication: ring Z/(2**N + 1) with N = 2**k and FFT with powers of two as roots of unity gives O(n log n log log n), break-even above about 10**4 to 10**5 bits (GMP threshold ~ 3000 limbs); modular reduction and wrap-around negacyclic convolution are integral to the method.
Harvey-van der Hoeven integer multiplication in O(n log n): proven theoretical optimum with galactic constants (n above 2**(1729**12)); recorded as unusable in practice; the practical ceiling is Schonhage-Strassen or three-prime NTT for n up to 10**9.
Furer and De-Kurur-Saha-Saptharishi: O(n log n 2**(O(log* n))) algorithms of theoretical interest; no implementation is faster than Schonhage-Strassen at feasible sizes.
Kronecker substitution for polynomial products: evaluate x = 2**s with s above the bit size of the coefficient products plus log2 of the length, multiply as an integer, and read the digits back; reduces polynomial multiplication to one big integer multiplication, used in FLINT and Magma, with s = 2*b + log2(n) + 1 bits per coefficient; also a way to multiply bivariate polynomials by x_2 = x**(2*deg_1+1).
Kronecker packing for multivariate: map monomials x**a y**b to a single exponent with strides 2*d_x + 1, giving univariate length (2d_x+1)(2d_y+1); wasteful for sparse inputs (use heaps) but ideal for dense ones; cost bounded by O(M(d**v)) with M the integer multiplication cost.
Bluestein and chirp for convolution lengths without power of two: product of polynomials of lengths m and n with m + n - 1 not a power of two is padded to the next power of two or evaluated with a split-radix of nearby size; zero padding costs at most a factor 2.
Nussbaumer convolution: Nussbaumer's polynomial transform multiplies polynomials with coefficients in any ring with an element 2 invertible in O(n log n log log n) ring operations, with no roots of unity needed; useful for rings where FFT is unavailable.
Cantor-Kaltofen multiplication over arbitrary rings: O(n log n log log n) ring operations for algebras without roots of unity and with no division; used for generic multiplication of polynomials over Z/mZ or matrix algebra elements.
Cache-oblivious and SIMD multiplication kernels: block the schoolbook product in 32 by 32 tiles with AVX2/AVX-512 integer FMA (IFMA 52-bit) to reach 2 to 4 GFLOPs-equivalent per core; for sizes below 32 coefficients a hand-written kernel beats Karatsuba by 2 times.
Short product and truncated multiplication: the low n coefficients of a product of two degree n polynomials cost about 0.7 of the full product by Mulders' algorithm for Karatsuba-range, essential in power series and Newton iteration; high half variants for division.
Squaring specialisation: squaring costs about 0.66 of a product in FFT (two transforms instead of three) and 0.5 in schoolbook; use in binary powering and in expanding (a+b)**n by repeated squaring.
Expansion of large products and powers:
Binary splitting for product of linear factors: prod_{i=1}^{n}(x - a_i) by a balanced tree of products costs O(M(n) log n) instead of O(n**2); the same tree gives multipoint evaluation by remainder tree in O(M(n) log n) and interpolation in O(M(n) log n) with constant about 3 times the product tree.
Binary splitting for hypergeometric sums: sum a_k with a_k/a_{k-1} = p(k)/q(k) as sum of P(0,n)/Q(0,n) with matrices of integer polynomials, cost O(M(n log n) log n) bit operations for n terms (Brent, Karatsuba, Haible-Papanikolaou); used to expand e or pi to a million digits; swell in numerators controlled by gcd cancellation at tree nodes.
Brent-Kung and Paterson-Stockmeyer for polynomial composition and matrix polynomial evaluation: evaluate p(A) with about 2*sqrt(d) matrix multiplications by baby-step giant-step (Paterson-Stockmeyer), polynomial composition g(h(x)) in O(sqrt(d) M(d) + d**2) with Brent-Kung O(d**(w+1)/2 )-type bound; use for p(x) = sum a_k x**k expansions with large degree.
Powering f**n by binary exponentiation: log2 n squarings and at most log2 n products, cost O(M(n d) log n) for dense; for sparse f of m terms use the multinomial theorem in O(m*n d) or the recurrence for g = f**a by differentiation g' f = a f' g in O(m * D) for D the result's length (J.C.P. Miller recurrence), exact and without any big product.
Miller recurrence for power series powers: for g = f**a with f(0) = 1, c_k = (1/k) sum_{j=1}^{k} (a*j - (k - j)) f_j c_{k-j}; cost O(N*min(N, m)) for N terms and m nonzero terms of f; exact over Q, cancellation-free over reals when all f_j have equal sign.
Multinomial coefficient expansion: (x_1 + ... + x_k)**n has binomial(n + k - 1, k - 1) terms with coefficients n!/(a_1!...a_k!); cost O(number of terms) with the ratio update c_{a + e_i - e_j} = c_a * a_j/(a_i + 1), no big factorials after the first.
Sparse polynomial multiplication with heaps (Johnson 1974): merge m products via a heap of size m indexed by the product's monomial order, O(m n log m) for polynomials with n and m terms, memory O(m); the standard in Maple and Singular; best when the output is not much larger than the work.
Monagan-Pearce sparse multiplication and division: heap algorithms with chaining (merge equal monomials in the heap) and ordering by packed exponent words, 10 to 20 times faster than naive hash accumulation for sparse multivariate polynomials with 10**4 to 10**6 terms; parallel version (Gastineau-Laskar) near-linear speedup.
Monagan-Pearce parallel multiplication via local heaps and merge: partition the product by the monomial interval, each thread computes a separate range with its own heap, total memory O(T + p*m) for p threads; speedup of 10 to 14 times on 16 cores recorded for 100000-term inputs.
Hash-based and radix-sort sparse multiplication (Gastineau-Laskar, Tessil): accumulate products in a hash table keyed by packed monomials, then sort; beats heaps when output exceeds input product count by less than 4 times and memory fits cache; chooses the method by the estimate nm versus output size from a random sample.
Dense recursive representation versus distributed: for dense multivariate inputs use the recursive dense format with FFT or Karatsuba at the innermost level (Kronecker); the distributed sparse format with heaps is better below about 10% density (nonzero fraction of the box).
Division with remainder for sparse polynomials (Johnson heap division): quotient terms are generated from a heap in O(m n log m) without intermediate dividend rewriting, avoiding exponential expression swell of the naive repeated subtraction; the exact division test costs a single pass.
Pseudo-division and swell control: pseudo-division of degree n by degree m multiplies the coefficient bit size by (n - m + 1)*lc size; use subresultant (Collins, Brown) pseudo-remainder sequences to cut growth from exponential to linear, or modular gcd (Brown) to avoid the sequence.
Expression swell control by modular methods and CRT: compute the product or gcd modulo several word-size primes, combine by CRT, and reconstruct rational coefficients by the Wang rational reconstruction; the cost scales with output bit size rather than intermediate size, with unlucky primes detected by degree comparison.
Evaluation and interpolation, floating-point choices:
Horner scheme error analysis: relative error of computed p(x) is bounded by gamma_{2n} * sum abs(a_k x**k) / abs(p(x)) with gamma_k = k eps/(1 - k eps); the condition number cond(p,x) = sum abs(a_k x**k)/abs(p(x)) can reach 1e30 near multiple roots, so near a root of multiplicity m the computed value is noise of size eps*n*cond.
Compensated Horner (Graillat-Louvet-Langlois): error-free transformations (TwoSum and TwoProduct via FMA) accumulate the rounding error in a second Horner pass; result as accurate as twice the working precision at about 3 times the cost of Horner (11n flops versus 2n with FMA), error bound eps + gamma_{2n}**2 cond(p,x).
Estrin scheme: group coefficients as (a_0 + a_1 x) + x**2 (a_2 + a_3 x) + ..., reducing the dependency chain to log2 n at the cost of one extra multiplication per level (n/2 + n/4 + ...) and a slightly larger error bound constant about log2 n; the basis of vectorised libm kernels.
Clenshaw and de Casteljau for basis-dependent polynomials: evaluate in Chebyshev basis by Clenshaw (n operations, error O(n*eps) for x in [-1,1]) and Bernstein form by de Casteljau (error independent of conditioning, componentwise stable); converting the monomial form to these bases first often removes the cancellation, but cost O(n**2) for the conversion.
Second-order and Knuth schemes for degree 4 to 8: adapted coefficient forms evaluating p of degree 6 with 4 multiplications instead of 6 (Knuth, Eve); used in fast libm kernels when coefficients can be pre-factored, with their own error analysis (the adapted coefficients must be generated in extended precision).
Multipoint evaluation by remainder tree: evaluate p of degree n at n points in O(M(n) log n) by reducing p modulo the subproduct tree, constant about 10 times M(n) log n, break-even above n of about 200 to 1000 compared with plain Horner at O(n**2); numerically unstable over C for general nodes (dynamic range of the tree) so use exact or modular arithmetic.
Fast Fourier evaluation at roots of unity: p of degree n evaluated at all n-th roots of unity by FFT in O(n log n), exactly the DFT of the coefficients; evaluation on a circle of radius r uses scaling a_k -> a_k r**k, safe when r is within a factor 2 of the root moduli.
Chirp-z for evaluation on geometric sequences: evaluating p at q**k for k = 0..n-1 by Bluestein as a single convolution of length 2n, O(n log n) for any q, accuracy limited by the dynamic range of q**(k**2/2) so use only for abs(q) very near 1 in floating point, and exactly over modular fields.
Interpolation at Chebyshev points: p from values at n Chebyshev points via the DCT in O(n log n), backward stable, and the monomial conversion later unstable (cond grows like 2.4**n); keep the Chebyshev form for evaluation and root finding by colleague matrix eigenvalues.
Newton interpolation with Leja ordering: ordering interpolation points by the Leja rule (maximise product of distances) keeps the divided differences stable for n up to a few hundred; the Vandermonde system with bad ordering has condition about 2**n.
Bjorck-Pereyra for Vandermonde systems: solve V c = f in O(n**2) with componentwise accuracy when the nodes are monotone and f has alternating signs (totally positive case), error like n*eps*cond instead of cond*eps unconditionally; useful when interpolating at positive nodes in floating point.
Colleague and comrade matrices: roots of a Chebyshev- (or orthogonal-) basis polynomial are eigenvalues of the colleague matrix, O(n**3) by QR or O(n**2) with structured QR (Aurentz-Mach-Vandebril-Watkins), backward stable in the sense of the coefficient vector in that basis; avoids conversion to monomials.
Interval, ball arithmetic and validated expansion:
Interval arithmetic for polynomial evaluation: naive Horner gives width O(n*w*abs(p')) with strong overestimation (dependency problem, width growth factor up to 2**n); centred forms (mean value form) give quadratic overestimation O(w**2), Taylor models of order k give O(w**(k+1)); prefer Bernstein expansion for tight range bounds on boxes.
Bernstein expansion range enclosure: the minimum and maximum of the Bernstein coefficients of p on [0,1] bound the range, tightening quadratically when the box is subdivided; subdivision depth log2(1/tol) with cost O(n**2) per Bernstein conversion; the method for certified positivity of polynomials.
Midpoint-radius ball arithmetic (Arb): store a polynomial coefficient as c +- r, products and sums propagate radii by the triangle inequality; speeds are 1.5 to 3 times floating point; automatic precision loops: double the precision until the output radius is below the demanded tolerance; zero tests fail (use exact arithmetic for equality).
Validated factorisation by interval Newton: certify that approximate factors u, v contain exact factors by showing the Krawczyk operator maps the box around (u, v) into itself, using the Sylvester matrix inverse; yields guaranteed enclosures of the factor coefficients with quadratic convergence.
Wilkinson amplification for expanded products: prod_{k=1}^{20} (x - k) has coefficients up to 1.4e18 and condition of root 15 about 1.5e13; expanding in double precision then solving for roots gives lost digits that exceed the working precision, so never expand then re-root without 80-bit or multiprecision.
Floating-point expansion error of binomial form: (x - y)**n expanded in monomials loses all relative accuracy when x/y is near 1 (condition number (abs(x)+abs(y))**n/abs(x - y)**n); evaluate in the factored form, which has error n*eps; this is the standard reason factored forms are numerically preferred.
Error-free transformations for exact expansion: sums and products of doubles carried exactly by non-overlapping floating point expansions (Shewchuk adaptive-precision arithmetic), used in robust geometric predicates; cost grows with the number of components, 2 to 20 times double.
Probabilistic identity testing and verification:
Schwartz-Zippel lemma: a nonzero polynomial of total degree d over a field vanishes at a random point of S**v with probability at most d/abs(S); to verify an expansion A = B to error probability 2**-k use k*log(d)/log(abs(S)) random points; spot check above: (x+y)**2 versus x**2+y**2+xy over |S| = 50 had observed 0.040 versus bound 2/50 = 0.040.
Modular identity testing with random primes: evaluate an integer-valued polynomial identity modulo several random 63-bit primes and random arguments; false-positive probability at most (d/p)**t plus the chance the nonzero integer is divisible by all primes, below 2**-60 per test; cost O(size of the circuit) per modular trial.
DeMillo-Lipton-Schwartz-Zippel for black boxes: for a black-box polynomial of unknown size use random evaluation at points in a set of size at least 100*d, repeat 3 times; failure only on a point set of density 1/100, with correctness one-sided (a nonzero value proves non-identity, zeros give only probability).
Identity testing by univariate substitution (Kronecker): replace x_i by x**(D**i) and check a single univariate identity by evaluation at a random point; false positive probability <= D**v*d/abs(S) larger than the multivariate version, so used only when v is small.
Freivalds-type verification of products: check A*B = C for polynomials or matrices by comparing A(r)B(r) with C(r) at a random r in O(n) after the evaluations, error probability d/abs(S); for integer products compare residues modulo a random prime for a 1/prime-length false-positive rate.
Derandomisation and hitting sets: explicit hitting sets of size (nd)**O(log log n) are known for depth-3 circuits, with polynomial size for sparse polynomials (Klivans-Spielman), but deterministic identity testing for general circuits remains open; in practice use random evaluation.
Verification by numerical evaluation of expansion identities: test expand(A) = B at 10 random complex points of modulus near 1 and compare to tolerance 1e3*eps*(sum of absolute term values); this is the same test as Schwartz-Zippel with an explicit rounding model.
Black-box polynomial arithmetic:
Black-box factorisation (Kaltofen-Trager): factor a multivariate polynomial given by an evaluation program by evaluating on a random line, factoring the resulting univariate, and lifting by Hensel on the black box; cost polynomial in degree and evaluation time, output factors also as black boxes, useful when expansion is infeasible.
Straight-line program (SLP) arithmetic: represent a product of k polynomials as a circuit of size O(k) and evaluate or differentiate it with automatic differentiation in O(size); degree and zero tests probabilistic; lowers memory from exponential to linear for factored forms.
Gradient and determinant circuits: the determinant of a symbolic n by n matrix as an SLP of size O(n**3) (Gaussian elimination without division via Berkowitz O(n**4)) avoids expanding the n! terms; evaluation modulo primes gives the polynomial by interpolation if needed.
Black-box sparse interpolation with early termination: stop when the recovered polynomial is stable under an extra random evaluation (Kaltofen-Lee), with the cost O(t) evaluations for t terms and error probability bounded by Schwartz-Zippel; unknown term bound handled by doubling.
Univariate polynomial arithmetic constants:
Newton division and series inversion: 1/f mod x**n by g <- g*(2 - f*g) with precision doubling costs about 3 M(n) (2 M(n) with the middle-product trick); division with remainder costs about 5 M(n) in the naive Newton form and 3 M(n) with the fast reciprocal and TFT.
Half-gcd (Knuth-Schonhage-Moenck) for polynomial gcd: O(M(n) log n) with a large constant (about 8 to 12 M(n) log n); the break-even with Euclid O(n**2) is at degree 300 to 1000 over GF(p), the Euclidean algorithm is faster below that.
Subproduct tree interpolation and evaluation cost: product tree 0.5*M(n) log n, evaluation 1.5 M(n) log n plus tree inversion, interpolation 2.5 M(n) log n; for n = 10**5 over a 64-bit field the total is a few seconds in FLINT.
Taylor shift p(x + a): the shift by a constant costs O(M(n)) via one convolution (Aho-Steiglitz-Ullman) for characteristic above n or O(n**2) by Horner-like synthetic division; in floating point the convolution form is unstable if abs(a) is large relative to the root scale (factor growth abs(a)**n).
Composition p(g(x)) mod x**n: Brent-Kung in O(n**(w+1)/2 ) ops, Kinoshita-Li in O(M(n) log n) (2024) for power series composition over any field of large characteristic, practical for n above about 100; the fast composition is the engine of modular factoring.
Ostrowski, Newton polygon and irreducibility screening:
Eisenstein, Perron and Cohn criteria: Eisenstein at prime p (p divides a_0..a_{n-1}, not a_n, p**2 does not divide a_0) proves irreducibility in O(n) operations; Perron for dominant coefficient abs(a_{n-1}) > 1 + sum of other abs values; Cohn for a prime digit expansion of f(10); any fail leaves the question open, not a proof of reducibility.
Descartes, Sturm and Budan for real factor counting: Sturm sequence gives the exact number of real roots in an interval in O(n**2) bit-size-linear operations; certifies the number of real linear factors before numeric root finding; the real-root isolation (continued fractions) costs O~(n**4 tau).
Cyclotomic factor detection: test whether f has cyclotomic factors by checking f(w) at roots of unity of order dividing phi-bounded sets (Beukers-Smyth) in O(n**2) before general factoring; for symmetric (reciprocal) polynomials the Kronecker criterion (all roots on the unit circle with integer coefficients) implies a product of cyclotomic polynomials.
Cantor-Zassenhaus failure cases: for q = 2**k the quadratic-character trick needs the trace polynomial T(a) = a + a**2 + ... + a**(2**(k*d-1)); for characteristic 2 using the odd q formula gives gcd 1 always (no splits), a defect that is diagnosed by observing all gcds trivial after 30 trials.
Berlekamp failure: the nullspace of Q - I counts distinct irreducible factors only if f is squarefree; otherwise the count is of the radical, and the multiplicity is lost; diagnostic is gcd(f, f') of positive degree.
Hensel lift failure at bad primes: the lift requires gcd(f_mod_p) = 1 for the modular factors (squarefree image) and lc not divisible by p; if p divides the discriminant the lift does not exist, diagnosed by a failing Bezout coefficient computation (extended Euclid returns non-unit gcd).
LLL cost and parameters in recombination: reduce a lattice of dimension r + c with entries about 2**(precision bits) using LLL parameter delta = 0.99 and floating point Gram-Schmidt (L2 or fplll with double precision for dimension below ~160), cost O(d**4 log B) in the worst case, small in practice since the matrix is nearly reduced; precision grows until the short vectors are consistent.
Coppersmith and LLL-based approximate root recovery: use LLL to find the integer relation among powers of an approximate algebraic number (PSLQ, Ferguson-Bailey) when the minimal polynomial is wanted from floating values, requiring digits about n*log10 of the height; alternative is the algdep method with the same precision law.
PSLQ and LLL for hidden integer factors: recognise the exact factor coefficients from approximate numerical factors by integer relation detection; the number of digits needed is about (degree + 1) times the digits of the maximum integer coefficient; failure appears as a relation with huge coefficients (above 10**(digits/(n+1))).
Resultants and discriminants as factor tests: discriminant zero iff repeated factor, resultant zero iff common factor; computed by modular methods and CRT in O~(n**2) bit operations; for numerical coefficients the singular values of the Sylvester matrix replace zero tests.
Expansions in alternative representations:
Newton polytope and Minkowski sum: the Newton polytope of a product is the Minkowski sum of the factors' polytopes, so the maximal term count and support of a product or the necessary shape of factors can be known before expansion; for v=2 the Minkowski sum costs O(m + n) via edge merging.
Support prediction for expansion: the product of polynomials with m and n terms has between max(m, n) and mn terms; the actual count is estimated by sampling (hash a random subset of pair sums) with relative error O(1/sqrt(samples)) to choose the sparse or dense multiplication method.
Modular expansion with CRT for integer coefficients: compute the product mod several word-size primes using FFT, reconstruct each coefficient by CRT in O(M(b) log b) per coefficient; cost nearly linear in the output bit size, memory bounded by one prime image at a time.
Rational function expansion by series: expand f = p/q as a Laurent or Taylor series by Newton iteration for 1/q in O(M(n)) and truncate at precision; asymptotic coefficient information from the dominant singularities via the root of q of smallest modulus.
Exact versus floating powers (x + y)**n: for large n the coefficient binomial(n, k) has size up to 2**n; floating computation overflows near n = 1030 in double so use log-gamma form or the ratio recurrence c_{k+1} = c_k*(n - k)/(k + 1) in scaled mantissas.
Expansion of products of cyclotomic and q-Pochhammer factors: prod (1 - q**k) expansions use Euler pentagonal recurrence in O(N**1.5) for N terms, versus O(N**2) naive; Jacobi triple product identities give sparse expansions for theta-type products.
Sparse Prony-type recovery of the expansion from limited coefficient data: if a polynomial has only t terms, 2t samples on a geometric progression determine it exactly (Ben-Or-Tiwari), numerically conditioned like the Vandermonde matrix of the monomial values, so use nodes of modulus 1 and t up to about 30 in double precision.
Number-theoretic and symbolic fallbacks:
Zippel's gcd (modular sparse gcd): compute gcd of multivariate polynomials by interpolating the images at random points with the sparse structure learned from the first image; expected cost linear in the number of terms of the gcd times degree; failure when evaluation points give a larger gcd (detect by degree check).
Brown's modular gcd and Encarnacion: gcd of integer polynomials via modular images, rational reconstruction for the Euclidean coefficient ratios in Q[x]; cost O(n**2 (n + b)) classical, which is much cheaper than the PRS with intermediate swell for degree above 15.
Heuristic gcd (GCDHEU): evaluate the polynomials at a large integer point, take the integer gcd, and read the polynomial from the base-xi representation; fast when the answer has small coefficients, fails when xi is too small to avoid carries (detected by the division test) and retries with larger xi.
Factoring integers as a subroutine of polynomial factoring: factoring the content or the leading coefficient requires integer factorisation (ECM, quadratic sieve, number field sieve), for numbers up to 60 digits ECM is enough and beyond 100 digits GNFS dominates with cost L_n[1/3, (64/9)**(1/3)]; polynomial factoring avoids this except in the leading coefficient problem.
Radical and cyclotomic towers: factoring over a cyclotomic field Q(w_n) reduces to norms of degree n*phi(n); use fixed-field subfield towers and Trager's method per level; cost doubling degree each level, so for n above 50 prefer the finite field and lifting approach.
Diagnostics and comparison:
Two-method check for a factorisation: multiply the factors out in a different order and compare to the input at 5 random evaluation points modulo a large prime (Schwartz-Zippel) and by exact expansion if the size is moderate; an accepted factorisation also needs irreducibility proofs of each factor (Rabin or Ben-Or), which are separate certificates.
Failure table for factor-expand fallbacks: Zassenhaus with r above 20 modular factors -> exponential, use van Hoeij; Berlekamp with q above 1e4 -> O(q) loop, use Cantor-Zassenhaus; FFT multiplication with 53-bit mantissas and n above 2**20 and b=20 bits -> wrong coefficients, reduce b to 15; heaps for dense input -> O(mn log m) slower than FFT; Kronecker substitution with s too small -> carries corrupt neighbours.
Cost summary for the main operations at degree n: schoolbook n**2, Karatsuba n**1.585, Toom-3 n**1.465, FFT or NTT n log n, remainder tree evaluation M(n) log n, DDF n**1.815 log q, Berlekamp n**3, Cantor-Zassenhaus M(n) log n log q, van Hoeij factoring dominated by lifting M(n) log n times the bound and LLL of dimension r + 20.
Selection by size table: below 20 terms use schoolbook and generic heaps; 20 to 500 coefficients use Karatsuba or Toom; above 500 coefficients FFT or NTT; above 10**5 coefficients use three-prime NTT with cache-blocking and multi-threading; above 10**8 bits integers Schonhage-Strassen or NTT with out-of-core support.
Test problems for factor and expand software: Swinnerton-Dyer polynomial of degree 32, Wilkinson polynomial prod (x - k) for k up to 20, x**n - 1 for n = 1000, Chebyshev T_100, a product of 30 random sparse trivariate polynomials, and (1 + x + y + z)**200 for expansion; report time, memory, residual and irreducibility certificates.
Heuristics for stopping: factoring over Z stops lifting when the product of the candidate lifted factors divides f exactly (trial division, early termination) even before reaching the Mignotte bound, typically halving lifting cost for random input; failure appears as a non-exact division and triggers further lifting.
Comparison of factor and root approaches: factoring over Z gives exact irreducible factors in polynomial time and must be preferred for rational output; numerical roots give linear factors over C in O(n**2) but with condition limited accuracy; use root finding only for numerical output or when exact factoring is too costly (degree above 3000 with large coefficients).
More specialised kernels and bounds:
Lattice bound on LLL recombination success: the traces of true factors give a 0-1 relation lattice of rank equal to the number of true factors; stop when the short vector count stabilises and the reduced basis vectors have norm at most sqrt(r) ; sufficient lifting precision is about r*log(p) bits above the trace bound n*B.
Zassenhaus modular factor combination with early abort: test subsets by size, checking first the constant term (lc * a_0 mod p**k divides lc*a_0 over Z) before the full division; reduces average trial cost by 50 to 100 times for r between 8 and 15.
Multiplicative complexity of small products: 3x3 polynomial product needs 5 multiplications (Toom-3) and 2x2 needs 3 (Karatsuba); the Winograd bound 2n-1 multiplications for degree n-1 products over fields with at least 2n-2 elements, with the cost shifted to additions; relevant for hardware kernels.
Karatsuba floating-point stability: the Karatsuba product is stable only in a normwise sense; relative error componentwise can be O(n**0.585) times larger than schoolbook when coefficients vary widely in magnitude (Higham), so scale or use schoolbook for unbalanced coefficients.
FFT-based product accuracy with unbalanced coefficients: the error bound is norm-wise, so coefficients with magnitudes 1e-10 relative to the maximum come out with absolute error eps*norm, not relative; to fix, split into scales (blockwise or exponent-bucketed FFT, Ozaki-like) with cost proportional to the number of scales.
Ozaki-style error-free splitting for polynomial products: split each polynomial into slices with few mantissa bits such that all partial products are exact in double, compute slice products by FFT without rounding error and add the results exactly; cost O(s**2) FFTs for s slices, exact result given sufficient slices.
Polynomial interpolation of the expansion from evaluations (dense): to recover a degree-d product from d + 1 evaluations at roots of unity costs O(d log d) with the FFT, the same as direct multiplication, so use the evaluation route when the factors are only available as black boxes or in factored product form.
Division-free determinant expansion (Berkowitz, Bareiss): fraction-free elimination with exact division at each step (Bareiss) keeps entries as minors of size at most Hadamard bound, O(n**3) operations on numbers of size O(n log n) bits; the characteristic polynomial by Berkowitz in O(n**4) with no division, parallel O(log**2 n) depth.
Recurrence-based expansion of orthogonal polynomial products: use the three-term recurrence and linearisation coefficients (Clebsch-Gordan-type) to expand products T_m T_n = (T_{m+n} + T_{abs(m-n)})/2 without a monomial conversion; cost O(mn) and exact, avoiding monomial growth 2**n.
Groebner-based expansion fallback for ideal membership: when factor and expand arise inside ideals, reduce by an F4 or F5 Groebner basis with modular computation (FGLM for change of ordering); complexity exponential in the number of variables in the worst case, with sparse modular implementations solving cases with 10 to 20 variables.
Squarefree and radical computation via Wu-Ritt triangular decomposition: when factoring multivariate systems into components use regular chains or characteristic sets with gcd and factoring on univariate steps; cost depends heavily on the order of variables, choose elimination order by degree and sparsity.
Brent-Kung and fast Frobenius on large p: for GF(p) with p near 2**64 compute x**p by square-and-multiply modular exponentiation in 64 steps, then iterate the Frobenius as a linear map via modular composition of x**p with itself; reduces DDF to O(sqrt(n)) compositions of cost M(n) sqrt(n) per step (Kaltofen-Shoup baby-step giant-step).
Modular composition by Paterson-Stockmeyer for Frobenius: g(h) mod f for deg n costs O(sqrt(n)) full products plus n**(w+1)/2 scalar ops with w the matrix exponent (w about 2.37 theoretical, 3 practical), giving about 5 to 10 times speedups over naive Horner composition at n = 5000.
Gao-Mateer additive FFT: polynomial multiplication over GF(2**m) in O(n log**1.585 n) (original) or n log n (Lin-Chung-Han, 2014) with no roots of unity, bit-packed carry-less products as base cases; the engine of fast factoring in characteristic 2.
Cantor and von zur Gathen-Gerhard FFT over GF(2): multiplication of GF(2)[x] polynomials of degree 10**7 in under a second with carry-less multiplication and Karatsuba-in-hardware (PCLMUL, 128-bit), reducing the DDF step to near memory-bandwidth speed.
Wiedemann and block Lanczos in sparse linear algebra for factor and expand: when the Berlekamp matrix (or an NFS matrix) is sparse, use Wiedemann in O(n * nnz) with Berlekamp-Massey for the minimal polynomial; block versions over GF(2) use machine words and parallelise.
