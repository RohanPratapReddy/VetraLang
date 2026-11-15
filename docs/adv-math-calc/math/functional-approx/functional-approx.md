Scope: Exhaustive catalog of functional approximation methods other than polynomial power series and trigonometric series, in three groups. (1) Basis families: rational approximation (Pade, AAA, barycentric, minimax), wavelets and multiresolution, radial basis functions and RKHS, exponential sums, sinc and double-exponential methods, splines and piecewise forms. (2) Gradients and integration by functional approximation: RBF-FD, automatic differentiation and adjoints, complex step, SPH, fractional derivative approximations, stochastic gradient estimators, double-exponential quadrature, Bayesian and quasi-Monte Carlo integration, asymptotic contour methods, cubature. (3) Forward and inverse transforms by functional approximation: fast multipole and hierarchical matrices, FFTLog and Hankel quadratures, neural operators, Koopman and kernel methods, numerical inverse Laplace, regularised and ill-posed inverse problems, wavelet-vaguelette decomposition, normalising flows and invertible networks.


==================== RATIONAL APPROXIMATION ====================

Pade Approximation Rules:

Pade Approximant Definition: [L/M]_f(z) = P_L(z)/Q_M(z), deg P <= L, deg Q <= M, Q(0) = 1, f(z)*Q_M(z) - P_L(z) = O(z**(L+M+1)) for f(z) = sum_(k>=0) c_k*z**k
Pade Denominator Linear System: sum_(j=0..M) q_j*c_(L+k-j) = 0 for k = 1..M (c_n = 0 for n < 0), q_0 = 1 -> determines Q_M, then p_i = sum_(j=0..min(i,M)) q_j*c_(i-j) for i = 0..L
Pade Hankel Determinant Criterion: C(L/M) = det[c_(L-M+i+j)]_(i,j=1..M) != 0 -> Q_M of exact degree M is unique and the linearized (Frobenius) and true Pade approximants coincide
Pade Uniqueness: the rational function P/Q in lowest terms solving f*Q - P = O(z**(L+M+1)) is unique, even when the pair (P,Q) is not
Pade Table: the doubly infinite array of [L/M] approximants indexed by (L,M), row M = 0 is the Taylor polynomial of degree L, column L = 0 holds reciprocals of Taylor polynomials of 1/f
Pade Block Structure Theorem: identical approximants occupy square blocks of the Pade table (a [L/M] equal to f up to O(z**(L+M+r+1)) fills an (r+1) x (r+1) block) and blocks never overlap
Pade Normality: the table is normal (all blocks 1 x 1) iff all Hankel determinants C(L/M) are nonzero; the table of exp, log(1+z), (1+z)**a (a not integer) and Stieltjes series with infinitely many points of support are normal
Pade Reciprocal Symmetry: [L/M]_(1/f) = 1/[M/L]_f when f(0) != 0
Pade Argument Scaling: [L/M]_(f(a*z))(z) = [L/M]_f(a*z) (approximants commute with linear change of variable z -> a*z)
Pade Moebius Invariance: the diagonal [M/M] of (a + b*f)/(c + d*f) equals (a + b*[M/M]_f)/(c + d*[M/M]_f) when the right side is defined (a, b, c, d constants, c + d*f(0) != 0)
Pade Defect Identity: f*Q_M - P_L = e_(L+M+1)*z**(L+M+1) + ..., e_(L+M+1) = sum_(j=0..M) q_j*c_(L+M+1-j), and f - [L/M] = e_(L+M+1)*z**(L+M+1) + O(z**(L+M+2)) when Q(0) = 1
Pade Convergence (de Montessus de Ballore): if f is meromorphic in \|z\| < R with exactly M poles (with multiplicity) and Hankel determinants nonzero, [L/M] -> f uniformly on compacts of \|z\| < R minus poles as L -> inf, and poles of [L/M] converge to the poles of f
Pade Convergence (Nuttall, Pommerenke): for f meromorphic in a domain D, [n/n] -> f in logarithmic capacity on compacts of D (Nuttall 1970); the same for f analytic in D except a closed set of zero capacity (Pommerenke 1973); uniform convergence can fail
Pade Convergence (Stahl): for f analytic at 0 with algebraic branch points the diagonal [n/n] converge in capacity to f in the domain complement of the compact set of minimal logarithmic capacity outside which f has single-valued continuation; poles accumulate on that set
Pade Convergence (Stieltjes): for f(z) = integral(0..inf) dmu(t)/(1 + z*t) (Stieltjes function, mu a positive measure with finite moments) the [n-1/n] and [n/n] converge to f locally uniformly on C minus (-inf,0]; for z > 0 they approach f from opposite sides (lower and upper bounds)
Pade Poles and Zeros Interlace (Stieltjes): the poles of [n/n] and [n-1/n] of a Stieltjes function are simple, real, negative and interlace with its zeros
Baker-Gammel-Wills Conjecture: uniform convergence of a subsequence [L_k/M_k] with M_k -> inf in a disc where f is meromorphic is FALSE in general (Lubinsky 2003 counterexample) but holds for Stieltjes and for hyperelliptic-type f, true for the weaker conjecture in capacity
Froissart Doublets: spurious pole-zero pairs of a Pade approximant with near-zero residue, caused by noise or rounding in the c_k, their pole and zero are within O(eps**(1/(2n))) of each other and they do not converge to singularities of f
Pade Froissart Remedy: detect doublets by pole-zero distance and small residue, then truncate (reduce M) or use the SVD-based robust Pade of Gonnet-Guttel-Trefethen (discard singular values below tolerance)
Robust Pade via SVD (Gonnet-Guttel-Trefethen): form the Toeplitz matrix of the c_k, discard singular values below a tolerance, reduce L and M by the numerical rank defect, then take the null vector as Q; this removes Froissart doublets caused by rounding
Pade-Frobenius Linearized Form: Frobenius (linearized) Pade solves f*Q - P = O(z**(L+M+1)) and always exists; the nonlinear Pade requires P/Q to match f to order L+M, and exists only when the Hankel system is regular
Wynn Epsilon Algorithm: eps_(-1)^(n) = 0, eps_0^(n) = s_n, eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)) -> even columns eps_(2k)^(n) are the Shanks transforms e_k(s_n)
Wynn Epsilon Pade Link: for s_n = sum_(j=0..n) c_j*z**j, eps_(2k)^(n) = [n+k/k](z) (Pade table in the Wynn array; odd columns are auxiliary reciprocal differences)
Wynn Rho Algorithm: rho_(k+1)^(n) = rho_(k-1)^(n+1) + (x_(n+k+1) - x_n)/(rho_k^(n+1) - rho_k^(n)) with rho_(-1) = 0, rho_0 = s_n -> accelerates sequences s_n = S(x_n) (x_n -> inf), rational extrapolation (Wynn 1956)
qd Algorithm (Rutishauser): e_0^(n) = 0, q_1^(n) = c_(n+1)/c_n; e_k^(n) = q_k^(n+1) - q_k^(n) + e_(k-1)^(n+1), q_(k+1)^(n) = q_k^(n+1)*e_k^(n+1)/e_k^(n) -> S-fraction coefficients
qd to Continued Fraction: sum_(n>=0) c_n*z**n = c_0 / (1 - q_1^(0)*z / (1 - e_1^(0)*z / (1 - q_2^(0)*z / (1 - e_2^(0)*z / ...)))), convergent C_(2k) is [k/k] and C_(2k+1) is [k/k+1] of the series (c_0 != 0, nonzero qd entries)
qd Poles: successive columns q_k^(n) as n -> inf tend to reciprocals of the poles of f in order of decreasing modulus when poles have distinct moduli (Hadamard-Rutishauser)
Stieltjes Moment Problem: det[c_(i+j)] > 0 and det[c_(i+j+1)] > 0 for all orders iff c_k = integral t**k dmu(t) with mu a positive measure on [0,inf) having infinite support; the Pade approximants of sum (-1)**k*c_k*z**k are then Stieltjes-function approximants with real simple negative poles
Hamburger Moment Problem Pade: det[c_(i+j)] > 0 for all orders iff c_k are moments of a measure on R, [n-1/n] are Jacobi-matrix (J-fraction) convergents and nodes of Gauss quadrature
Pade and Gauss Quadrature: for f(z) = integral dmu(t)/(1 - z*t), [n-1/n] numerator/denominator: denominator is the reversed orthogonal polynomial p_n(1/z)*z**n, residues are Christoffel weights, [n-1/n] = n-point Gauss quadrature of f
Pade-Type Approximants: fix denominator V_M(z), take P_L to match f*V_M to O(z**(L+1)), error f - P/V = O(z**(L+1)) (Brezinski); convergence follows from poles placed at known singularities
Multipoint Pade: rational R_(L/M) matching f at points z_j with multiplicity m_j, sum m_j = L+M+1 -> Thiele and Hermite interpolation, reduces to Pade when all z_j = 0 and to rational interpolation when m_j = 1
Two-Point Pade: [L/M] matching a total of L+M+1 coefficients, some from the expansion at z = 0 and the rest from the expansion at z = inf; accurate at both ends of the range (Baker-Graves-Morris)
Shanks Transformation: e_k(s_n) = H_(k+1)(s_n)/H_k(Delta**2 s_n) (ratio of Hankel determinants of the s_(n+i+j)) equals eps_(2k)^(n) and the Pade value [n+k/k](z) for partial sums s_n of f(z)
Aitken Delta-Squared: A(s_n) = s_n - (Delta s_n)**2/(Delta**2 s_n) = eps_2^(n) = [n+1/1] Pade value at z (rank-1 Shanks)

Pade Approximants of Standard Functions:

| function | Pade approximant and error |
|---|---|
| **Exponential Pade Family** | |
| exp(z), general [L/M] | P_LM(z)/P_ML(-z), P_LM(z) = sum_(j=0..L) (L+M-j)!*L!/((L+M)!*j!*(L-j)!) * z**j |
| exp(z) error constant | exp(z) - [L/M](z) = (-1)**M * L!*M!/((L+M)!*(L+M+1)!) * z**(L+M+1) + O(z**(L+M+2)) |
| exp(z) integral remainder | exp(z)*Q_LM(z) - P_LM(z) = (-1)**M * z**(L+M+1)/(L+M)! * integral(0..1) e**(z*t)*t**M*(1-t)**L dt |
| exp(z), [0/1], [1/0] | 1/(1 - z); 1 + z |
| exp(z), [1/1] (Cayley, trapezoid) | (2 + z)/(2 - z), error -z**3/12 |
| exp(z), [2/1], [1/2] | (6 + 4*z + z**2)/(6 - 2*z); (6 + 2*z)/(6 - 4*z + z**2) |
| exp(z), [2/2] | (12 + 6*z + z**2)/(12 - 6*z + z**2), error z**5/720 |
| exp(z), [3/2] | (60 + 36*z + 9*z**2 + z**3)/(60 - 24*z + 3*z**2) |
| exp(z), [3/3] | (120 + 60*z + 12*z**2 + z**3)/(120 - 60*z + 12*z**2 - z**3), error -z**7/100800 |
| exp(z), [4/4] | (1680 + 840*z + 180*z**2 + 20*z**3 + z**4)/(1680 - 840*z + 180*z**2 - 20*z**3 + z**4) |
| exp(z) diagonal modulus | for z = i*y, \|[M/M](i*y)\| = 1 exactly (P_MM(-z) is the conjugate of P_MM(z) on the imaginary axis), so diagonal Pade of exp is a unimodular all-pass on i*R |
| exp(z) A-stability (Ehle) | [L/M] is A-acceptable iff L <= M <= L+2; L-acceptable (R(inf) = 0) iff M = L+1 or M = L+2 |
| exp(z) zeros and poles ([M/M]) | the numerator P_MM has all zeros in Re z < 0 and the denominator P_MM(-z) all zeros (the poles) in Re z > 0, mirror images under z -> -z |
| exp(z) convergence (Pade 1892, Saff 1972) | [L/M] -> e**z uniformly on compacts of C as L+M -> inf with no restriction on L/M, error of size \|z\|**(L+M+1)*L!*M!/((L+M)!*(L+M+1)!) times a bounded factor |
| exp(A) by scaling and squaring | expm(A) ~ ([q/q](A/2**s))**(2**s), q = 13 with threshold theta_13 = 5.37 in 1-norm for double precision (Higham 2005) |
| exp Pade backward error | [q/q](A) = exp(A + Delta A) where Delta A = sum_(k>=2q+1) d_k*A**k is a power series in A, so the relative backward error is bounded by a scalar function of \|\|A\|\| (Higham) |
| **Logarithm Pade Family** | |
| log(1 + z), [1/1] | 2*z/(2 + z) |
| log(1 + z), [2/1] | z*(6 + z)/(6 + 4*z) |
| log(1 + z), [2/2] | z*(6 + 3*z)/(6 + 6*z + z**2) |
| log(1 + z), [3/3] | z*(60 + 60*z + 11*z**2)/(60 + 90*z + 36*z**2 + 3*z**3) |
| log(1 + z) diagonal | [n/n] is the n-point Gauss-Legendre quadrature of integral(0..1) z/(1 + z*t) dt, converges for all z in C minus (-inf,-1] |
| log(1 + z) error constants | log(1+z) - [1/1] = z**3/12 + O(z**4); - [2/2] = z**5/180 + O(z**6); - [3/3] = z**7/2800 + O(z**8) |
| log inverse scaling and squaring | logm(A) = 2**s * logm(A**(1/2**s)) with [m/m] Pade after s square roots (Cheng-Higham-Kenney-Laub) |
| **Algebraic and Power Functions** | |
| sqrt(1 + z), [1/1] | (4 + 3*z)/(4 + z) |
| sqrt(1 + z), [2/2] | (16 + 20*z + 5*z**2)/(16 + 12*z + z**2) |
| sqrt(1 + z), [3/3] | (64 + 112*z + 56*z**2 + 7*z**3)/(64 + 80*z + 24*z**2 + z**3) |
| (1 + z)**a, [L/M] (a real, not a nonnegative integer) | explicit hypergeometric ratio (see Pade of (1 + z)**a above), poles on (-inf,-1), diagonal sequence converges on C minus (-inf,-1] |
| 1/(1 - z) | [L/M] = 1/(1 - z) for M >= 1 (rational function reproduced exactly), [L/0] = truncated geometric series |
| **Trigonometric and Hyperbolic Pade** | |
| tan(z), [3/2] | z*(15 - z**2)/(15 - 6*z**2), tan(z) - [3/2] = z**7/1575 + O(z**9) |
| tan(z), [5/4] | z*(945 - 105*z**2 + z**4)/(945 - 420*z**2 + 15*z**4) |
| tan(z), [7/6] | z*(135135 - 17325*z**2 + 378*z**4 - z**6)/(135135 - 62370*z**2 + 3150*z**4 - 28*z**6) |
| tanh(z), [3/2] | z*(15 + z**2)/(15 + 6*z**2) |
| tan(z) Lambert continued fraction | tan(z) = z/(1 - z**2/(3 - z**2/(5 - z**2/(7 - ...)))), convergents are the Pade approximants [1/0], [1/2], [3/2], [3/4], [5/4], ... (Lambert 1761, used for irrationality of pi) |
| arctan(z), [3/2] | z*(15 + 4*z**2)/(15 + 9*z**2) |
| arctan(z), [5/4] | z*(945 + 735*z**2 + 64*z**4)/(945 + 1050*z**2 + 225*z**4) |
| arctan(z) Gauss continued fraction | arctan(z) = z/(1 + z**2/(3 + 4*z**2/(5 + 9*z**2/(7 + 16*z**2/(9 + ...))))), converges on C minus {i*t, \|t\| >= 1} |
| sin(z), [3/2] | z*(60 - 7*z**2)/(60 + 3*z**2), sin(z) - [3/2] = 11*z**7/50400 + O(z**9) |
| cos(z), [2/2] | (12 - 5*z**2)/(12 + z**2), cos(z) - [2/2] = z**6/480 + O(z**8) |
| sin(z), [5/2] | z*(2520 - 360*z**2 + 11*z**4)/(2520 + 60*z**2) |
| **Special Functions** | |
| erf(z), Pade-type (large z, Re z > 0) | erfc(z) = e**(-z**2)/sqrt(pi) * 1/(z + (1/2)/(z + 1/(z + (3/2)/(z + 2/(z + ...))))), convergent for Re z > 0 |
| Euler divergent series sum (-1)**n*n!*z**n | [n/n] converge to integral(0..inf) e**(-t)/(1 + z*t) dt for z in C minus (-inf,0] (Stieltjes), at z = 1 gives Gompertz constant 0.5963473623231940743 |
| Gompertz continued fraction | integral(0..inf) e**(-t)/(1 + t) dt = 1/(1 + 1/(1 + 1/(1 + 2/(1 + 2/(1 + 3/(1 + 3/(1 + ...))))))) = e*E_1(1) |
| exponential integral E_1 | e**z*E_1(z) = 1/(z + 1/(1 + 1/(z + 2/(1 + 2/(z + ...))))) for z not in (-inf,0] (Laguerre continued fraction) |
| Bessel ratio J_(nu+1)(x)/J_nu(x) | = x/(2*(nu+1) - x**2/(2*(nu+2) - x**2/(2*(nu+3) - ...))) continued fraction (Gauss), convergents are Pade approximants |
| log(1 + z)/z as Stieltjes function | log(1+z)/z = integral(0..1) dt/(1 + z*t) is a Stieltjes function with mu = Lebesgue measure on [0,1], so its Pade approximants converge on C minus (-inf,-1] |
| Pade of Mittag-Leffler E_alpha(-x) | rational [m/n] approximants with poles on negative axis for 0 < alpha <= 1 (completely monotone) |

Continued Fractions and Convergence Tables for Rational Approximation:

| expression | result |
|---|---|
| **Continued Fraction Machinery** | |
| Continued fraction convergents recurrence | for b_0 + a_1/(b_1 + a_2/(b_2 + ...)): A_n = b_n*A_(n-1) + a_n*A_(n-2), B_n = b_n*B_(n-1) + a_n*B_(n-2), A_(-1) = 1, A_0 = b_0, B_(-1) = 0, B_0 = 1, convergent A_n/B_n |
| Determinant formula | A_n*B_(n-1) - A_(n-1)*B_n = (-1)**(n-1)*a_1*a_2*...*a_n |
| Equivalence transformation | b_0 + K(a_n/b_n) = b_0 + K(r_n*a_n/(r_n*b_n)) with r_0 = 1 and any nonzero r_n: every convergent is unchanged |
| Euler series-to-fraction | 1 + x_1 + x_1*x_2 + x_1*x_2*x_3 + ... = 1/(1 - x_1/(1 + x_1 - x_2/(1 + x_2 - x_3/(1 + x_3 - ...)))) in the sense that convergents equal partial sums |
| Stieltjes (S-fraction) | f(z) = c_0/(1 + a_1*z/(1 + a_2*z/(1 + ...))) with a_k > 0 iff f is a Stieltjes function: convergents give [n-1/n] and [n/n] |
| Jacobi (J-fraction) | f(z) = c_0/(1 - b_0*z - a_1*z**2/(1 - b_1*z - a_2*z**2/(1 - ...))) with a_k > 0, b_k real iff f is a Hamburger transform of a positive measure; convergents are the [n-1/n] Pade approximants and Gauss quadrature |
| Worpitzky theorem | K(a_n*z/1) converges for \|a_n*z\| <= 1/4 to a function analytic in the disc |
| Pringsheim theorem | K(a_n/b_n) converges if \|b_n\| >= \|a_n\| + 1 for all n |
| Van Vleck theorem | K(1/b_n) with \|arg(b_n) - theta\| <= pi/2 - eps for all n converges iff sum \|b_n\| diverges (the complex version of Seidel-Stern) |
| Seidel-Stern theorem | K(1/b_n) with b_n > 0 converges iff sum b_n diverges |
| Gauss continued fraction | 2F1(a,b+1;c+1;z)/2F1(a,b;c;z) = 1/(1 - k_1*z/(1 - k_2*z/(1 - ...))) with k_(2j+1) = (a+j)*(c-b+j)/((c+2j)*(c+2j+1)), k_(2j) = (b+j)*(c-a+j)/((c+2j-1)*(c+2j)), converges in C minus [1,inf) |
| Pade of (1 + z)**a (explicit) | [L/M] = 2F1(-L,-a-M;-L-M;-z)/2F1(-M,a-L;-L-M;-z) (ratio of hypergeometric polynomials), converges on C minus (-inf,-1] |
| Euler CF for e**z | e**z = 1 + 2*z/(2 - z + z**2/(6 + z**2/(10 + z**2/(14 + ...)))) with convergents the diagonal and sub-diagonal Pade of exp |
| tanh CF | tanh(z) = z/(1 + z**2/(3 + z**2/(5 + z**2/(7 + ...)))) for all z not at poles i*pi*(k+1/2) (Lambert) |
| log CF | log(1 + z) = z/(1 + z/(2 + z/(3 + 4*z/(4 + 4*z/(5 + 9*z/(6 + 9*z/(7 + ...))))))) for z in C minus (-inf,-1] |
| log ratio CF | log((1 + z)/(1 - z)) = 2*z/(1 - z**2/(3 - 4*z**2/(5 - 9*z**2/(7 - ...)))) for z in C minus {real \|t\| >= 1} |
| arctan CF | arctan(z) = z/(1 + z**2/(3 + 4*z**2/(5 + 9*z**2/(7 + ...)))) |
| sqrt(1 + z) CF | sqrt(1 + z) = 1 + z/(2 + z/(2 + z/(2 + ...))) for z in C minus (-inf,-1], convergents are [1/0], [1/1], [2/1], [2/2], ... of the Pade table of sqrt(1+z) |
| Quadratic irrationals CF | sqrt(2) = [1; 2, 2, 2, ...] and golden ratio phi = [1; 1, 1, ...], convergents of phi are ratios F_(n+1)/F_n of Fibonacci numbers |
| e simple continued fraction | e = [2; 1, 2, 1, 1, 4, 1, 1, 6, 1, 1, 8, ...] (Euler 1737) |
| pi generalized CF (Brouncker) | 4/pi = 1 + 1**2/(2 + 3**2/(2 + 5**2/(2 + 7**2/(2 + ...)))) |
| Lagrange theorem | quadratic irrationals have eventually periodic simple continued fractions (Euler/Lagrange); sqrt(d) has period of palindromic form |
| Convergents as best approximations | for the simple CF of x, \|x - p_n/q_n\| < 1/(q_n*q_(n+1)) and the convergents are exactly the best approximations of the second kind (minimize \|q*x - p\| over q <= q_n) |
| Erf CF (Laplace) | sqrt(pi)*e**(z**2)*erfc(z) = 1/(z + (1/2)/(z + 1/(z + (3/2)/(z + 2/(z + ...))))) for Re z > 0 |
| Incomplete gamma CF (Legendre) | Gamma(a,x) = e**(-x)*x**a/(x + 1 - a - 1*(1-a)/(x + 3 - a - 2*(2-a)/(x + 5 - a - ...))) for x > 0 |
| Bessel ratio CF | J_(nu+1)(x)/J_nu(x) = x/(2*(nu+1) - x**2/(2*(nu+2) - x**2/(2*(nu+3) - ...))) |
| Rogers-Ramanujan CF | R(q) = q**(1/5)/(1 + q/(1 + q**2/(1 + q**3/(1 + ...)))) for \|q\| < 1 |

Rational Minimax, Chebyshev-Pade, CF and Zolotarev Approximation:

| expression | result |
|---|---|
| **Best Rational Approximation Theory** | |
| Best rational approximation existence (Walsh 1931) | for every f in C[a,b] a best uniform approximant in R_(m,n) (real rational functions, deg num <= m, deg den <= n) exists; it need not be unique when complex or degenerate and may be non-normal |
| Chebyshev alternation for rational (Achieser) | r = p/q in R_(m,n) is the unique best approximant of f in C[a,b] iff the error f - r equioscillates at >= m + n + 2 - d points, d = defect = min(m - deg p, n - deg q) |
| Uniqueness of best rational approximant | real best uniform rational approximation of a continuous function on an interval is unique (Chebyshev, Achieser) |
| Walsh table | table of minimax errors E_(m,n)(f); E_(m,n)(f) is nonincreasing in both m and n and E_(m,n) = 0 iff f is itself in R_(m,n) |
| de la Vallee Poussin for rational | if r in R_(m,n) is non-degenerate and f - r alternates in sign on m + n + 2 reference points with minimal modulus delta, then delta <= E_(m,n)(f) <= \|\|f - r\|\|_inf |
| Remez (second) algorithm for rational | reference X = m + n + 2 points; solve p(x_i) - f(x_i)*q(x_i) = (-1)**i*h*q(x_i) for p, q, h; locate local extrema of the error; exchange reference; repeat until levelled error \|h\| ~ \|\|e\|\|_inf, locally quadratic convergence (Werner) |
| Remez barycentric form | Remez steps use barycentric representation with weights solving the generalized eigenvalue problem for h (Pachon-Trefethen 2009, Filip 2016) |
| Chebyshev-Pade (Clenshaw-Lord) | expand f = sum' a_k*T_k(x), seek P_m/Q_n with f*Q - P = sum_(k>m+n) gamma_k*T_k, i.e., matching a_0..a_(m+n) as Chebyshev coefficients; near-minimax for entire or analytic f |
| Chebyshev-Pade via Laurent series | with x = (z + 1/z)/2, f(x) = sum a_k*(z**k + z**(-k))/2, Chebyshev-Pade equals Pade of the Laurent expansion in z (Gragg-Johnson, Geddes) |
| Maehly approximation | Chebyshev-Pade type rational with truncated denominators; used for function libraries; error within small factor of minimax |
| Hermite-Pade type I | polynomials A_0, ..., A_k of degrees n_0, ..., n_k (not all zero) with sum_j A_j(z)*f_j(z) = O(z**(n_0 + ... + n_k + k)) |
| Hermite-Pade type II | polynomial Q of degree <= n_1 + ... + n_k and polynomials P_j with Q*f_j - P_j = O(z**(n_j + 1)) for j = 1..k: simultaneous rational approximation with common denominator |
| Hermite transcendence of e | Hermite (1873) used Hermite-Pade approximants to e**(a*z), a = 0, 1, ..., n, to prove e is transcendental |
| Hermite-Pade and irrationality | Hermite-Pade approximation of polylogarithms (Nikishin, Sorokin) gives irrationality measures for values of Li_s, and Apery-type results for zeta(3) and the Ball-Rivoal theorem (infinitely many odd zeta values are irrational) have Hermite-Pade interpretations |
| Angelesco and Nikishin systems | Angelesco: measures on disjoint intervals, orthogonality zeros interlace/distinct; Nikishin: nested measures; both guarantee normality of multi-index Hermite-Pade |
| **Polynomial vs Rational Rates** | |
| E_n(\|x\|) polynomial rate | E_n(\|x\|; [-1,1]) ~ beta/n with beta = 0.2801694990... (Bernstein constant, Varga-Carpenter) for degree-n polynomials |
| Newman bounds (1964) | e**(-9*sqrt(n))/2 <= E_(n,n)(\|x\|; [-1,1]) <= 3*e**(-sqrt(n)) for n >= 4, exponentially better than the polynomial rate 1/n |
| Newman rational for \|x\| | r(x) = x*(p(x) - p(-x))/(p(x) + p(-x)), p(x) = prod_(k=0..n-1) (x + e**(-k/sqrt(n))), \|\|\|x\| - r\|\|_inf <= 3*e**(-sqrt(n)) on [-1,1] |
| Stahl constant for \|x\| (1993) | E_(n,n)(\|x\|; [-1,1]) ~ 8*e**(-pi*sqrt(n)) as n -> inf (type (n,n)) |
| Stahl for powers x**alpha (2003) | E_(n,n)(x**alpha; [0,1]) ~ 4**(1+alpha)*\|sin(pi*alpha)\|*e**(-2*pi*sqrt(alpha*n)) for alpha > 0 not an integer |
| Halphen constant (Cody-Meinardus-Varga, Gonchar-Rakhmanov) | lim_(n->inf) E_(n,n)(e**(-x); [0,inf))**(1/n) = 1/9.28902549192... (the "1/9 conjecture" is false) |
| Rational vs polynomial near branch points | rational approximants beat polynomials near singularities because poles cluster geometrically toward the singularity (root-exponential vs algebraic rate) |
| Gonchar-Rakhmanov-Stahl principle | n-th root asymptotics of minimax error given by equilibrium capacity of a condenser formed by E and the singular set |
| **Zolotarev Problems** | |
| Zolotarev number | Z_k(E,F) = inf over r in R_(k,k) of sup_(z in E)\|r(z)\| / inf_(z in F)\|r(z)\| for disjoint compact sets E, F in C |
| Zolotarev third problem (intervals) | for E = [-b,-a], F = [a,b] (or two real intervals) the optimal r is explicit in terms of the Jacobi elliptic function sn (Zolotarev 1877) |
| Zolotarev bound (Beckermann-Townsend) | Z_k([-b,-a],[a,b]) <= 4*exp(-pi**2*k/log(4*b/a)) for 0 < a < b |
| Zolotarev singular value decay | if X satisfies A*X - X*B = rank-r displacement with spec(A) in E, spec(B) in F, then sigma_(1+r*k)(X) <= Z_k(E,F)*\|\|X\|\|_2 (Beckermann-Townsend, Penzl) |
| Zolotarev ADI shifts | ADI iteration for A*X - X*B = C with optimal shifts from Zolotarev gives error Z_k(E,F); also the optimal rational approximation to sign(x) on [-b,-a] union [a,b] |
| Zolotarev sign approximation | the best odd rational approximation of type (2k+1,2k) to sign(x) on [-1,-delta] union [delta,1] has error decaying geometrically in k like exp(-pi**2*k/log(4/delta)) up to a constant (Zolotarev, Akhiezer) |
| Zolotarev polar decomposition (Nakatsukasa-Freund) | the polar factor of A is computed by two iterations of Zolotarev rational functions of type (2r+1,2r) with r up to 8 giving double precision for kappa(A) <= 1e16 (ZOLO-PD) |
| Zolotarev square root | best rational approximation of sqrt(x) on [a,b] explicitly via sn, used in lattice QCD overlap fermions (Remez-based "rational hybrid Monte Carlo") |
| Cauer elliptic filter | elliptic (Cauer) filter frequency response is a Zolotarev rational function: equiripple in passband and in stopband |
| **CF and AAK Methods** | |
| Caratheodory-Fejer approximation | for f = sum a_k*T_k the best type (m,n) approximation error is estimated by sigma_(n+1) of a Hankel matrix of the coefficients a_k, k > m - n (near-best, Trefethen-Gutknecht 1983) |
| CF method accuracy | CF approximants are typically within a small factor of the true minimax error and agree to many digits when the Chebyshev coefficients decay geometrically (analytic f on [-1,1]) |
| Van Deun-Trefethen CF | robust numerical CF implementation using SVD of Chebyshev-coefficient Hankel matrix (chebfun cf) |
| AAK theorem (Adamyan-Arov-Krein) | singular values sigma_(n)(Gamma_phi) of the Hankel operator with symbol phi equal the distance in L**inf from phi to H**inf + (rational with <= n-1 poles in the disc) |
| Nehari theorem | dist_(L**inf)(phi, H**inf) = \|\|Gamma_phi\|\| = largest singular value of the Hankel operator |
| Hankel-norm model reduction | the optimal Hankel-norm approximation of order k has Hankel-norm error sigma_(k+1) (Glover 1984) and L-infinity error at most the sum of the Hankel singular values sigma_(k+1), ..., sigma_n (distinct ones counted once) |
| Balanced truncation bound | \|\|G - G_r\|\|_inf <= 2*sum_(j>r) sigma_j over distinct Hankel singular values of the stable system, and >= sigma_(r+1) (Enns, Glover) |

Barycentric Forms, Thiele Interpolation and Rational Interpolation:

| expression | result |
|---|---|
| **Barycentric Formulas** | |
| Lagrange first (true) barycentric form | p(x) = l(x)*sum_(j=0..n) (w_j/(x - x_j))*f_j, l(x) = prod_(k=0..n) (x - x_k), w_j = 1/prod_(k != j) (x_j - x_k) |
| Second barycentric form | p(x) = (sum_j w_j*f_j/(x - x_j))/(sum_j w_j/(x - x_j)), obtained since sum_j w_j/(x - x_j) = 1/l(x) (interpolating the constant 1) |
| Barycentric rational interpolant | r(x) = (sum_j w_j*f_j/(x - x_j))/(sum_j w_j/(x - x_j)) with arbitrary nonzero weights w_j interpolates f_j at every node x_j and is a rational function of type (n,n) |
| Barycentric degree-of-freedom | the weights determine r; r is invariant under w -> c*w; r has degree (n,n) generically and interpolates for ANY nonzero weights (all rational interpolants of that type arise this way, Berrut-Trefethen) |
| Barycentric weight zero | w_j = 0 removes the interpolation condition at x_j (x_j acts as a free node) |
| Barycentric poles | poles of r are the zeros of d(x) = sum_j w_j/(x - x_j); if real nodes carry weights alternating in sign, d has no zero in [x_0,x_n] (as for d = 1/l(x) with w_j = 1/l'(x_j)), so r has no poles there (Berrut) |
| Barycentric Chebyshev (second kind) points | nodes x_j = cos(j*pi/n), j = 0..n, weights w_j = (-1)**j*delta_j, delta_0 = delta_n = 1/2, otherwise 1 (Salzer 1972) |
| Barycentric Chebyshev (first kind) points | nodes x_j = cos((2j+1)*pi/(2n+2)), weights w_j = (-1)**j*sin((2j+1)*pi/(2n+2)) |
| Barycentric equispaced nodes | nodes x_j = a + j*h, weights w_j = (-1)**j*C(n,j) (up to a common factor), exact polynomial interpolation but exponentially ill-conditioned: Lebesgue constant ~ 2**(n+1)/(e*n*log(n)) |
| Barycentric Legendre nodes | weights w_j = (-1)**j*sqrt((1 - x_j**2)*omega_j) with Gauss-Legendre quadrature weights omega_j and nodes x_j (Hale-Townsend) |
| Barycentric stability (Higham 2004) | the second barycentric formula is forward stable for interpolation at nodes with small Lebesgue constant (Chebyshev), the first form is backward stable |
| Barycentric update | adding node x_(n+1): w_j <- w_j/(x_j - x_(n+1)) for j <= n, w_(n+1) = 1/prod_(k<=n) (x_(n+1) - x_k), O(n) cost per new node |
| Barycentric derivative (differentiation matrix) | D_(ij) = (w_j/w_i)/(x_i - x_j) for i != j and D_ii = -sum_(j != i) D_ij gives polynomial derivative values at nodes (Berrut-Trefethen) |
| Lebesgue constant (Chebyshev points) | Lambda_n <= (2/pi)*log(n+1) + 1 for second-kind Chebyshev nodes: interpolation error within a factor Lambda_n + 1 of best polynomial approximation |
| Runge phenomenon | polynomial interpolation of 1/(1 + 25*x**2) at equispaced nodes on [-1,1] diverges for \|x\| > 0.726...; Runge's critical value 0.7266868 |
| Chebyshev interpolation rate | for f analytic inside the Bernstein ellipse E_rho, \|\|f - p_n\|\|_inf = O(rho**(-n)) with Chebyshev interpolation (Trefethen ATAP Thm 8.2) |
| **Berrut and Floater-Hormann** | |
| Berrut first interpolant (1988) | r(x) = (sum_j (-1)**j*f_j/(x - x_j))/(sum_j (-1)**j/(x - x_j)), no real poles for any node distribution, rational type (n,n) |
| Berrut second interpolant | weights (-1)**j with first and last halved: w_0 = 1/2, w_n = (-1)**n/2: equispaced error O(h**2) (Floater-Hormann d = 1) |
| Berrut convergence | equispaced nodes: \|\|f - r\|\|_inf = O(h) for first, O(h**2) for second interpolant (f in C**2); bounded Lebesgue constant O(log n) |
| Floater-Hormann interpolant (2007) | r(x) = sum_(i=0..n-d) lambda_i(x)*p_i(x)/sum_(i=0..n-d) lambda_i(x), lambda_i(x) = (-1)**i/((x - x_i)(x - x_(i+1))...(x - x_(i+d))), p_i the degree-d polynomial interpolating f at x_i, ..., x_(i+d) |
| Floater-Hormann weights | w_k = (-1)**(k-d)*sum_(i in J_k) prod_(j=i, j != k)^(i+d) 1/\|x_k - x_j\|, J_k = {i : max(k-d,0) <= i <= min(k,n-d)} |
| Floater-Hormann equispaced weights | w_k = (-1)**(k-d)*sum_(i in J_k) C(d, k-i): d = 0 gives Berrut first (alternating signs), d = 1 gives Berrut second, d = n gives polynomial interpolation |
| Floater-Hormann error | \|\|f - r\|\|_inf <= C*h**(d+1) for f in C**(d+2)[a,b] and equispaced nodes (d fixed, n -> inf) |
| Floater-Hormann Lebesgue constant | Lambda_n = O(log n) for fixed d on equispaced nodes (Bos-De Marchi-Hormann-Klein): d independent of n: stable interpolation |
| Floater-Hormann poles | no real poles for any d and any node set (denominator lambda-sum has fixed sign) |
| Linear barycentric rational interpolation | any fixed-weight barycentric formula is a linear map f -> r, unlike AAA; condition number given by the barycentric Lebesgue function |
| **Thiele Continued Fraction Interpolation** | |
| Thiele interpolating continued fraction | r(x) = a_0 + (x - x_0)/(a_1 + (x - x_1)/(a_2 + (x - x_2)/(a_3 + ...))) interpolates f at x_0, x_1, ... with a_k = phi_k[x_0, ..., x_k] |
| Thiele inverse differences | phi_0[x_i] = f_i, phi_k[x_0, ..., x_(k-1), x_i] = (x_i - x_(k-1))/(phi_(k-1)[x_0, ..., x_(k-2), x_i] - phi_(k-1)[x_0, ..., x_(k-1)]) |
| Thiele reciprocal differences | rho_k[x_i, ..., x_(i+k)] = (x_i - x_(i+k))/(rho_(k-1)[x_i..x_(i+k-1)] - rho_(k-1)[x_(i+1)..x_(i+k)]) + rho_(k-2)[x_(i+1)..x_(i+k-1)], symmetric in its arguments (Milne-Thomson) |
| Thiele interpolation equivalence | when no breakdown occurs, the Thiele fraction truncated after a_n (n+1 nodes) is the rational interpolant of type (ceil(n/2), floor(n/2)) at x_0..x_n |
| Unattainable points | for prescribed type (L,M) the linearized conditions p(x_i) = f_i*q(x_i) always have a nontrivial solution, but P/Q may fail to interpolate at nodes where p and q share a zero (unattainable points) |
| Bulirsch-Stoer rational extrapolation | extrapolate T(h) to h = 0 with diagonal rational interpolants in h**2 over step sequences like 2, 4, 6, 8, 12, 16, ...; stronger than polynomial extrapolation for ODE and quadrature data with pole-like behaviour |

AAA, Rational Krylov, Vector Fitting and Loewner Framework:

| expression | result |
|---|---|
| **AAA Algorithm** | |
| AAA barycentric representation | r(z) = n(z)/d(z) = (sum_(j=0..m) w_j*f_j/(z - z_j))/(sum_(j=0..m) w_j/(z - z_j)) with support points z_j in the sample set Z, f_j = F(z_j), type (m,m) (Nakatsukasa-Sete-Trefethen 2018) |
| AAA greedy support selection | z_(m+1) = argmax over Z minus support of \|F(z) - r_m(z)\| (largest current residual) |
| AAA weight computation | w = right singular vector for the smallest singular value of the Loewner matrix A_m = [(F_i - f_j)/(Z_i - z_j)] over the remaining sample points Z_i, minimizing \|\|F*d - n\|\|_(2, remaining samples) subject to \|\|w\|\|_2 = 1 |
| AAA termination | stop when max_Z \|F(z) - r_m(z)\| <= tol*max_Z\|F(z)\|, default tol = 1e-13, or when the degree limit mmax is reached |
| AAA interpolation property | r_m(z_j) = f_j exactly at every support point (as long as w_j != 0) |
| AAA exact recovery | if F = R on Z for a rational function R of type (d,d) and the support set has d+1 points, the Loewner matrix has a one-dimensional null space and r = R exactly |
| AAA complexity | O(M*m**3) flops for M sample points and final degree m (updating SVD can reduce to O(M*m**2)) |
| AAA poles | poles are the finite eigenvalues of the (m+2)-by-(m+2) generalized eigenproblem [0, w^T; 1, diag(z_j)]*x = lambda*[0, 0; 0, I]*x (arrowhead formulation), m of them for a type (m,m) approximant |
| AAA zeros | same pencil with w_j replaced by w_j*f_j: zeros of r are the finite eigenvalues of [0, (w.*f)^T; 1, diag(z_j)] against [0, 0; 0, I] |
| AAA residues | residue at a pole p is n(p)/d'(p) = (sum w_j*f_j/(p - z_j))/(-sum w_j/(p - z_j)**2) |
| AAA Froissart cleanup | remove poles with tiny residues (relative < 1e-13) by deleting the nearest support point and recomputing weights by least squares |
| AAA convergence rates | no convergence theory; empirically geometric for functions analytic near [-1,1] or the unit circle and root-exponential exp(-C*sqrt(n)) near algebraic or log singularities, matching best rational rates |
| AAA-Lawson (Nakatsukasa-Trefethen 2020) | after AAA, iterate Lawson weights omega_i <- omega_i*\|e_i\| (e_i errors) and solve weighted least-squares for barycentric weights: converges to near-minimax rational approximation with equioscillating error |
| Lawson algorithm | iterative reweighted least squares converging to minimax: w_i^(k+1) = w_i^(k)*\|e_i^(k)\|/sum_j w_j^(k)*\|e_j^(k)\| for linear (and AAA-linearized) approximation |
| Set-valued AAA | for vector-valued F: Z -> C**p, use common support points and weights from the stacked Loewner matrix, giving one denominator for all components (Lietaert-Meerbergen-Perez-Vandereycken 2022) |
| Matrix-valued AAA | matrix function F(z) approximated by sum_j W_j/(z - z_j)/ sum_j w_j/(z - z_j) with matrix numerator, used in nonlinear eigenvalue problems and linearization |
| Continuum AAA (Driscoll-Nakatsukasa-Trefethen) | AAA on a continuum domain with adaptive selection of boundary samples and support points on a curve |
| AAA for conformal maps | numerical conformal mapping with rational functions whose poles cluster near corners (Trefethen 2020) |
| Lightning solver | Laplace and Helmholtz problems on domains with corners solved with sum of poles clustered exponentially toward each corner, error exp(-C*sqrt(N)) (Gopal-Trefethen 2019) |
| Lightning pole clustering | poles at distances exp(-sigma*(sqrt(N) - n)) from a corner with fixed sigma ~ 4, giving root-exponential convergence |
| Iterative rational Krylov algorithm (IRKA) | locally H2-optimal reduced model satisfies tangential interpolation at the mirror images of its own poles (Gugercin-Antoulas-Beattie 2008) |
| **Rational Krylov Methods** | |
| Rational Krylov space | Q_m(A,b) = q_(m-1)(A)**(-1)*span{b, A*b, ..., A**(m-1)*b} with q_(m-1)(z) = prod_(j=1..m-1) (1 - z/xi_j) (poles xi_j) |
| Rational Arnoldi relation | A*V_(m+1)*K_m = V_(m+1)*H_m with (m+1) x m upper Hessenberg pair, poles xi_j = h_(j+1,j)/k_(j+1,j) (Ruhe 1984, 1998; Beckermann-Reichel) |
| Rational Krylov approximation | f(A)*b ~ V_m*f(A_m)*V_m^**b with A_m = V_m^**A*V_m is exact for f in {p/q_(m-1) : deg p <= m-1} (Galerkin/Ritz interpolation at the Ritz values) |
| Rational Krylov near-optimality | \|\|f(A)b - V_m f(A_m) V_m^* b\|\| <= 2*(1+sqrt(2))*\|\|b\|\|*min over r in {p/q_(m-1)} of max_(W(A))\|f - r\| (Beckermann-Reichel, via Crouzeix-Palencia) |
| Crouzeix-Palencia theorem | \|\|f(A)\|\| <= (1 + sqrt(2))*max_(z in W(A))\|f(z)\| for f analytic on the numerical range W(A) (Crouzeix-Palencia 2017) |
| Rational Krylov pole selection | Leja-Bagby points or Zolotarev points for the spectral set; adaptive poles by minimizing the rational Ritz function |
| Extended Krylov subspace | rational Krylov with poles alternating 0 and infinity: span{A**(-k)b, ..., b, ..., A**k b} |
| Fractional-power rational approximation | A**alpha*b via a rational approximation of x**alpha on the spectral interval [a,b] (Zolotarev, AAA, BRASIL by Hofreither), used for fractional Laplacians |
| Rational Krylov low-rank Sylvester | A*X + X*B = C*D^T solved with ADI/rational Krylov with Zolotarev shifts: error governed by Z_k(spec A, spec(-B)) |
| **Vector Fitting** | |
| Vector fitting model | H(s) ~ sum_(k=1..N) r_k/(s - a_k) + d + s*h, with real or conjugate-pair poles a_k and residues r_k (Gustavsen-Semlyen 1999) |
| Vector fitting pole relocation | solve sigma(s)*H(s) ~ sum r~_k/(s - a_k) + d~ + h~*s with sigma(s) = 1 + sum c~_k/(s - a_k) (linear least-squares in r~, c~) and set new poles = zeros of sigma = eig(diag(a) - 1*c~^T) |
| Vector fitting convergence | iteration (Sanathanan-Koerner type) converges in a few steps for well-sampled rational data; "relaxed" VF replaces the constant 1 by a free constant for better convergence (Gustavsen 2006) |
| Vector fitting stability | flip unstable poles a_k -> -conj(a_k) after relocation to enforce stability |
| Vector fitting passivity enforcement | residue perturbation to move Hamiltonian-matrix imaginary eigenvalues (Gustavsen-Semlyen 2008, Grivet-Talocia) |
| Orthonormal vector fitting | replace partial fractions by orthonormal rational functions to improve conditioning (Deschrijver et al.) |
| **Loewner Framework** | |
| Loewner matrix | from right data (lambda_j, w_j) and left data (mu_i, v_i): L_(ij) = (v_i - w_j)/(mu_i - lambda_j) (Antoulas-Anderson 1986) |
| Shifted Loewner matrix | Ls_(ij) = (mu_i*v_i - lambda_j*w_j)/(mu_i - lambda_j) |
| Loewner realization (Mayo-Antoulas 2007) | E = -L, A = -Ls, B = V, C = W gives H(s) = W*(Ls - s*L)**(-1)*V interpolating all data when (Ls - s*L) is regular |
| Loewner rank = McMillan degree | for sufficiently many data points of a rational function of McMillan degree n, rank(L) = n |
| Loewner Sylvester equations | (mu_i - lambda_j)*L_ij = v_i - w_j and (mu_i - lambda_j)*Ls_ij = mu_i*v_i - lambda_j*w_j, i.e. M*L - L*Lambda = v*1^T - 1*w^T (column vectors v, w) with M = diag(mu_i), Lambda = diag(lambda_j) |
| Loewner and AAA | AAA uses the Loewner matrix of F over samples versus support points: AAA = greedy Loewner null-vector interpolation |
| **Rational Approximation in the Laplace Domain** | |
| Pade moment matching (AWE) | transfer function H(s) = sum m_k*s**k, [q-1/q] Pade matches the first 2q moments; asymptotic waveform evaluation (Pillage-Rohrer 1990) |
| Pade via Lanczos (PVL) | q Lanczos steps match 2q moments, robust variant of AWE (Feldmann-Freund 1995) |
| PRIMA | passivity-preserving reduced-order model by block Arnoldi congruence transform, matches q moments (Odabasioglu-Celik-Pileggi 1998) |
| Delay Pade approximation | e**(-s*T) ~ [n/n] Pade: n = 1: (1 - s*T/2)/(1 + s*T/2), n = 2: (1 - s*T/2 + s**2*T**2/12)/(1 + s*T/2 + s**2*T**2/12), all-pass with phase error O((omega*T)**(2n+1)) |
| Thiran all-pass delay | maximally flat group delay approximations of e**(-s*T) (Thiran 1971) |
| CF method for exp(-x) (Trefethen-Weideman-Schmelzer 2006) | best type (n,n) rational approximation of exp(-x) on [0,inf) has error ~ 1/9.289**n, n = 14 gives about 3e-14 (Halphen constant) |
| Contour integral rational approximation (Talbot) | f(A) = (1/(2*pi*i)) integral_C f(z)*(z - A)**(-1) dz with trapezoidal rule on hyperbolic/Talbot contour: sum of K resolvent terms, error exp(-c*K) |

Poles, Branch Cuts and Rational Approximation Theory:

| expression | result |
|---|---|
| **Poles and Cuts** | |
| Runge theorem | f analytic on a neighbourhood of compact K with connected complement approximated uniformly by polynomials; otherwise by rational functions with one pole in each bounded component of the complement |
| Mergelyan theorem | f continuous on compact K with connected complement and analytic in the interior of K is a uniform limit of polynomials |
| Hurwitz theorem for approximants | zeros of uniformly convergent analytic approximants converge to zeros of the limit (if not identically 0) |
| Stahl extremal cut | for f with branch points, poles of [n/n] accumulate on the compact set S of minimal logarithmic capacity such that the complement of S makes f single-valued; S has the symmetry property (S-property) with respect to the equilibrium measure |
| Branch cut capture by poles | a function with a branch cut across an interval is approximated by poles accumulating along the cut with density given by the jump of the cut (Cauchy integral of the jump) |
| Pade of sqrt((z-a)/(z-b)) | for two branch points a != b the Stahl cut is the segment [a,b]: poles of the diagonal Pade approximants lie on (a,b) and accumulate on it |
| Pade of log(1+z) poles | poles of all [n/n] lie on (-inf,-1) and interlace with zeros (Stieltjes function) |
| Meromorphic function Pade | for f meromorphic in the disc, the Pade poles approach the poles of f (Montessus), spurious poles are Froissart doublets that disappear in exact arithmetic |
| Newman exponential clustering | optimal poles for rational approximation of \|x\| or sqrt(x) near 0 are exponentially clustered: spacing ratio exp(-1/sqrt(n)) in Newman construction |
| Exponentially clustered poles (Gopal-Trefethen) | for corner singularities, poles at distance exp(-4*(sqrt(N) - n)) from corner, convergence exp(-C*sqrt(N)) |
| Gonchar-Walsh condenser rate | for f analytic and single-valued on the complement of a closed set F disjoint from the compact set E, limsup_n E_n(f; E)**(1/n) <= exp(-1/cap(E,F)) with cap the capacity of the condenser (E,F) |
| Walsh polynomial rate | for f analytic inside level curve Gamma_R of the Green function of E, E_n(f) = O(R**(-n)), the rate is sharp |
| Chebyshev series truncation bound | for f = sum a_k*T_k with absolutely summable coefficients, best polynomial error E_n(f) <= sum_(k>n)\|a_k\|, and E_n(f) = O(rho**(-n)) when f is analytic inside the Bernstein ellipse E_rho |
| Rational approximation of sqrt on [0,1] | E_(n,n)(sqrt(x); [0,1]) ~ 8*exp(-pi*sqrt(2*n)) (alpha = 1/2 case of Stahl: 4**(3/2)*e**(-2*pi*sqrt(n/2))) |
| Mittag-Leffler pole expansion | a meromorphic function with simple poles is the sum of principal parts plus entire function; rational truncations are Mittag-Leffler partial fractions |
| Partial fraction (pole) form | r(z) = sum_(k=1..m) c_k/(z - a_k) + polynomial, converts barycentric rational to residue form; condition number depends on pole separation |
| Cauchy matrix low rank | for point sets X in [a,b], Y in [-b,-a] the Cauchy matrix [1/(x_i + y_j)] has epsilon-rank <= k where Z_k([a,b],[-b,-a]) <= eps |
| Hilbert matrix singular values | sigma_(1+2k)(H_n) <= Z_k([-b,-a],[a,b]) sigma_1 with the Hilbert matrix as a displacement-structured Cauchy-type matrix: exponential decay |


==================== WAVELETS AND MULTIRESOLUTION ====================

Wavelet Boundary Note and MRA Rules:

Boundary With Transforms Catalogs: the Fourier/Laplace/time-frequency catalogs already hold the CWT definition, Morlet, Mexican hat, Haar and Shannon Fourier pairs and the inverse DWT line; this part adds MRA theory, filter conditions, wavelet families with exact filters, regularity, thresholding risk theory, lifting, frames, multiwavelets and geometric multiscale systems
Multiresolution Analysis Axioms: closed subspaces V_j of L2(R) with V_j in V_(j+1), intersection of all V_j = {0}, closure of the union = L2(R), f(x) in V_j iff f(2x) in V_(j+1), and {phi(x - k)} an orthonormal (or Riesz) basis of V_0 (Mallat 1989, Meyer 1986)
Refinement Equation: phi(x) = sqrt(2) * sum_k h_k * phi(2x - k), sum_k h_k = sqrt(2) (equivalently phi(x) = sum_k c_k*phi(2x-k) with sum c_k = 2)
Refinement in Frequency: Phi(w) = m_0(w/2)*Phi(w/2) -> Phi(w) = Phi(0)*prod_(j>=1) m_0(w/2**j), m_0(w) = (1/sqrt(2)) * sum_k h_k*e**(-i*k*w), m_0(0) = 1
Cohen Orthonormality Condition: {phi(x - k)} orthonormal iff sum_k \|Phi(w + 2*pi*k)\|**2 = 1/(2*pi) (unitary FT); for compactly supported phi this holds iff \|m_0(w)\|**2 + \|m_0(w + pi)\|**2 = 1 and m_0 satisfies Cohen's condition (the transition operator has simple eigenvalue 1; Cohen 1990, Lawton 1991)
Quadrature Mirror Condition: \|m_0(w)\|**2 + \|m_0(w + pi)\|**2 = 1 <-> sum_k h_k*h_(k+2n) = delta_(n,0) (double-shift orthogonality)
Wavelet Equation: psi(x) = sqrt(2) * sum_k g_k*phi(2x - k), g_k = (-1)**k * h_(N-1-k) (alternating flip for support [0,N-1]) or g_k = (-1)**k*h_(1-k) (centered convention)
Wavelet in Frequency: Psi(w) = e**(-i*w/2) * conj(m_0(w/2 + pi)) * Phi(w/2) (Meyer-Mallat construction)
Orthonormal Wavelet Basis: {psi_(j,k)(x) = 2**(j/2)*psi(2**j*x - k)} is an orthonormal basis of L2(R) and W_j = V_(j+1) minus V_j (orthogonal complement)
Mallat Decomposition: c_(j-1,k) = sum_n h_(n-2k)*c_(j,n), d_(j-1,k) = sum_n g_(n-2k)*c_(j,n) (filter then downsample by 2, O(N) cost per level, O(N) total)
Mallat Reconstruction: c_(j,n) = sum_k h_(n-2k)*c_(j-1,k) + sum_k g_(n-2k)*d_(j-1,k) (upsample then filter)
Parseval for Orthonormal DWT: \|\|f\|\|**2 = sum_k \|c_(J,k)\|**2 + sum_(j>=J) sum_k \|d_(j,k)\|**2 (energy preserved, orthogonal transform matrix)
Vanishing Moments Equivalence: integral x**n*psi(x) dx = 0 for n = 0..p-1 iff m_0(w) = ((1 + e**(-i*w))/2)**p * L(w) iff sum_k (-1)**k*k**n*h_k = 0 for n < p
Strang-Fix Conditions: p vanishing moments of psi iff Phi(w) has zeros of order p at w = 2*pi*k, k != 0, iff polynomials of degree < p are exactly reproduced: sum_k k**n*phi(x - k) is a polynomial of degree n for n < p
Wavelet Approximation Order: if psi has p vanishing moments and phi has sufficient decay, \|\|f - P_j f\|\|_2 <= C*2**(-j*s)*\|\|f\|\|_(H**s) for 0 <= s <= p (projection onto V_j)
Wavelet Coefficient Decay (smooth): if f in C**p and psi has p vanishing moments, \|<f,psi_(j,k)>\| <= C*2**(-j*(p + 1/2))*sup \|f**(p)\| (uniformly on the support of psi_(j,k))
Wavelet Coefficient Decay (Holder): f in C**alpha(x_0) pointwise with 0 < alpha < p implies \|<f,psi_(j,k)>\| <= C*2**(-j*(alpha + 1/2))*(1 + \|2**j*x_0 - k\|)**alpha (Jaffard 1989)
Scaling Function Moments: mu_n = integral x**n*phi(x) dx obeys (2**n - 1)*mu_n = sum_(k=0..n-1) C(n,k)*m_(n-k)*mu_k with m_j = sum_l l**j*h_l/sqrt(2), mu_0 = 1
Scaling Function Mean Value: mu_1 = m_1 = sum_l l*h_l/sqrt(2) (center of mass of phi)
Daubechies Orthonormal Filters: \|m_0(w)\|**2 = cos(w/2)**(2p) * P_p(sin(w/2)**2), P_p(y) = sum_(k=0..p-1) C(p-1+k, k)*y**k (maximal vanishing moments p for filter length 2p)
Daubechies Extremal Phase: db_p takes the spectral factor of P_p using only the roots inside the unit disc (minimum phase), support [0,2p-1]
Daubechies Support and Length: db_p has 2p filter taps, scaling and wavelet support [0,2p-1], p vanishing moments, and no smaller support is possible for p vanishing moments (Daubechies 1988)
Smoothness of Daubechies: Holder exponent of db_p grows like (1 - log2(3)/2)*p ~ 0.2075*p for large p (Daubechies-Lagarias); db2 Holder exponent 0.5500, db1 (Haar) is discontinuous
Wavelet Symmetry Obstruction: no real orthonormal compactly supported wavelet other than Haar is symmetric or antisymmetric (Daubechies 1992)
Spectral Factor Choices (Symlets): all choices of root subset (one from each reciprocal pair) give the same \|m_0\|**2; symlets pick the choice with nearly linear phase, sym_p has the same support and vanishing moments as db_p
Linear Phase Filter Pairs: biorthogonal systems can be exactly symmetric (m_0 and m~_0 have linear phase) at the cost of orthogonality
Daubechies Cascade Algorithm: phi^(n+1)(x) = sqrt(2) * sum_k h_k*phi^(n)(2x - k) converges in L2 (and uniformly for smooth cases) to phi iff the transition operator has the right spectral radius (Cohen-Daubechies)
Integer Values of Scaling Function: (phi(k))_k is the eigenvector of the matrix (sqrt(2)*h_(2k-j)) for eigenvalue 1 normalized by sum_k phi(k) = 1 (dyadic refinement then gives all dyadic values)
Transition Operator: T_(ij) = sum_k h_(2i-k)*h_(2j-k) (autocorrelation); phi in L2 is stable iff 1 is a simple eigenvalue of T and all others have modulus < 1 (Condition E)
Sobolev Regularity (Eirola, Villemoes): for m_0 = ((1 + e**(-i*w))/2)**p * L(w), phi lies in H**s for s < s_2 = p - (1/2)*log2(rho), rho the spectral radius of T f(2w) = \|L(w)\|**2*f(w) + \|L(w+pi)\|**2*f(w+pi) on trigonometric polynomials of degree <= deg L (Haar: rho = 2, s_2 = 1/2)
Haar Wavelet Properties: phi = 1 on [0,1), psi = 1 on [0,1/2) and -1 on [1/2,1), h = (1/sqrt(2), 1/sqrt(2)), g = (1/sqrt(2), -1/sqrt(2)), one vanishing moment, approximation error O(2**(-j)) for Lipschitz f, unconditional basis of L**p (1 < p < inf)
Lemarie-Battle Orthogonalization: Phi(w) = (sin(w/2)/(w/2))**(m+1) / sqrt(sum_k (sin((w + 2*pi*k)/2)/((w + 2*pi*k)/2))**(2*m+2)) gives orthonormal spline scaling functions (Battle-Lemarie) with exponential decay, m = 0 is Haar, m = 1 is Franklin
Wavelet Packets: w_(2n)(x) = sqrt(2) * sum h_k*w_n(2x - k), w_(2n+1)(x) = sqrt(2) * sum g_k*w_n(2x - k), w_0 = phi, w_1 = psi; the family {w_n(x - k)} forms orthonormal bases of L2 for every admissible dyadic tree (Coifman-Meyer-Wickerhauser)
Best-Basis Algorithm (Coifman-Wickerhauser): choose the packet tree minimizing an additive cost M(x) = sum_i lambda(\|x_i\|) (Shannon entropy -sum p_i*log p_i, l**p norm, threshold count, log-energy) by bottom-up pruning, O(N log N)
Number of Wavelet Packet Bases: the number of admissible bases of depth J satisfies B_(J+1) = B_J**2 + 1, so about 2**(2**(J-1)) bases

Orthogonal and Related Wavelet Families Table:

| family | filters, support, moments, regularity |
|---|---|
| **Daubechies Filters (exact)** | |
| db1 = Haar | h = (1, 1)/sqrt(2), 1 vanishing moment, support [0,1] |
| db2 | h = ((1+sqrt(3)), (3+sqrt(3)), (3-sqrt(3)), (1-sqrt(3)))/(4*sqrt(2)) = (0.4829629131, 0.8365163037, 0.2241438680, -0.1294095226), 2 vanishing moments, support [0,3] |
| db2 scaling values at integers | phi(1) = (1 + sqrt(3))/2, phi(2) = (1 - sqrt(3))/2, phi(0) = phi(3) = 0, phi(1) + phi(2) = 1 |
| db2 first moment | integral x*phi(x) dx = (3 - sqrt(3))/2 = 0.6339746 |
| db3 | h = (0.3326705530, 0.8068915093, 0.4598775021, -0.1350110200, -0.0854412739, 0.0352262919), 3 vanishing moments, support [0,5] |
| db4 | h = (0.2303778133, 0.7148465706, 0.6308807679, -0.0279837694, -0.1870348117, 0.0308413818, 0.0328830117, -0.0105974018), 4 vanishing moments, support [0,7] |
| db_p transfer polynomial | P_1 = 1, P_2(y) = 1 + 2*y, P_3(y) = 1 + 3*y + 6*y**2, P_4(y) = 1 + 4*y + 10*y**2 + 20*y**3 |
| db_p lowpass at w = pi | m_0(w) = O((w - pi)**p): zero of order p at Nyquist (maximally flat) |
| db_p wavelet moment | integral x**p*psi(x) dx != 0 (exactly p vanishing moments, not p+1) |
| **Symlets and Coiflets** | |
| Symlet sym_p | least asymmetric Daubechies: same \|m_0\|**2 as db_p, nearly linear phase, sym2 = db2, sym3 = db3 up to reversal, support [0,2p-1] |
| Coiflet coif_L | psi has 2L vanishing moments and the moments of phi about its center of mass vanish for 1 <= n <= 2L-1, filter length 6L, support [0,6L-1] (Daubechies 1992, Beylkin-Coifman-Rokhlin) |
| coif1 filter | h = (-0.0156557281, -0.0727326195, 0.3848648469, 0.8525720202, 0.3378976625, -0.0727326195), 2 vanishing moments of psi |
| Coiflet quadrature property | for coiflets the samples 2**(-j/2)*f(2**(-j)*k) (suitably shifted) approximate the scaling coefficients <f,phi_(j,k)> to order 2L in 2**(-j): sampling is nearly an orthogonal projection |
| **Meyer, Shannon, Spline Wavelets** | |
| Meyer wavelet (frequency domain) | Psi(w) = (2*pi)**(-1/2)*e**(i*w/2)*sin(pi/2*nu(3*\|w\|/(2*pi) - 1)) for 2*pi/3 <= \|w\| <= 4*pi/3 and cos(pi/2*nu(3*\|w\|/(4*pi) - 1)) for 4*pi/3 <= \|w\| <= 8*pi/3, 0 otherwise |
| Meyer auxiliary function | nu(x) = 0 for x <= 0, 1 for x >= 1, nu(x) + nu(1 - x) = 1, common choice nu(x) = x**4*(35 - 84*x + 70*x**2 - 20*x**3) |
| Meyer scaling function | Phi(w) = (2*pi)**(-1/2) for \|w\| <= 2*pi/3 and (2*pi)**(-1/2)*cos(pi/2*nu(3*\|w\|/(2*pi) - 1)) for 2*pi/3 <= \|w\| <= 4*pi/3, band-limited, C**inf (nu smooth) with faster-than-polynomial decay |
| Meyer properties | psi in the Schwartz class when nu in C**inf, infinitely many vanishing moments, not compactly supported in time, symmetric about 1/2 |
| Shannon wavelet (decay) | Phi = indicator of (-pi,pi), ideal band-limited MRA, psi decays only like 1/\|x\| (smoothed to O(\|x\|**(-k)) by Meyer's nu) |
| Franklin wavelet | Battle-Lemarie wavelet from piecewise linear splines (m = 1), orthonormal, exponentially decaying, C**0 |
| Battle-Lemarie spline wavelet order m | scaling space = splines of degree m with knots at integers, psi has m+1 vanishing moments, exponentially decaying, symmetric about 1/2 |
| Stromberg wavelet | first orthonormal wavelet basis with regularity (1981), spline based with exponential decay, preceding Meyer's 1985 construction |
| db2 Sobolev exponent | s_2(db2) = 1: with L(w) from \|L\|**2 = 2 - cos(w) the transfer operator has eigenvalues 4 and -1, rho = 4, s_2 = 2 - (1/2)*log2(4) = 1 |
| **Complex and Non-Separable Orthogonal Wavelets** | |
| Daubechies complex wavelets (Lina-Mayrand) | symmetric complex-valued orthogonal wavelets with linear phase, phase-shifted spectral factors |
| Complex Shannon wavelet (fb, fc) | psi(x) = sqrt(fb)*sinc(fb*x)*e**(2*pi*i*fc*x), sinc(t) = sin(pi*t)/(pi*t), bandwidth fb and center frequency fc |
| Quincunx wavelets | orthonormal 2D wavelets with dilation matrix D = [[1, 1], [1, -1]] (abs(det D) = 2) with one wavelet function instead of three (Kovacevic-Vetterli) |
| Separable 2D wavelet basis | psi^1(x,y) = phi(x)psi(y), psi^2 = psi(x)phi(y), psi^3 = psi(x)psi(y), one scaling function phi(x)phi(y) with dilation 2 (tensor product MRA) |
| Nonseparable MRA, matrix dilation | V_j with refinement by an expanding integer matrix A, abs(det A) = m, gives m - 1 wavelet functions per cell |
| Wavelets on the interval | Cohen-Daubechies-Vial boundary wavelets preserve orthonormality and vanishing moments with p boundary-adapted functions at each end |
| Periodized wavelets | psi_(j,k)^per(x) = sum_n psi_(j,k)(x + n) form an orthonormal basis of L2(T) for 2**j > support length |
| Wavelets on the sphere | Haar-type wavelets on spherical triangulations and second-generation (lifting) wavelets on S**2 (Schroder-Sweldens), also stereographic-projection wavelets |

Biorthogonal Wavelets, Lifting, Multiwavelets and Frames:

| expression | result |
|---|---|
| **Biorthogonal Systems** | |
| Biorthogonal MRA | two MRAs V_j, V~_j with dual scaling functions phi, phi~ satisfying <phi(x - k), phi~(x - l)> = delta_(kl), and wavelets psi in W_j, psi~ in W~_j with <psi_(jk), psi~_(j'k')> = delta_(jj')*delta_(kk') (Cohen-Daubechies-Feauveau 1992) |
| Biorthogonality condition | m_0(w)*conj(m~_0(w)) + m_0(w + pi)*conj(m~_0(w + pi)) = 1 |
| Biorthogonal wavelet filters | g_k = (-1)**k*h~_(1-k), g~_k = (-1)**k*h_(1-k) (alternating flip of the dual lowpass) |
| Biorthogonal expansion | f = sum_k <f,phi~_(J,k)> phi_(J,k) + sum_(j>=J) sum_k <f,psi~_(jk)> psi_(jk) (Riesz bases, not orthonormal) |
| Biorthogonal vanishing moments | the wavelet generated from m~_0 has N~ vanishing moments (zero of m~_0 at w = pi) and the dual wavelet has N (zero of m_0 at w = pi) |
| Spline biorthogonal (CDF) | phi = cardinal B-spline of order N with dual phi~ built so that m_0(w) = cos(w/2)**N e**(-i*eps*w/2), N + N~ even; family bior(N,N~) |
| Haar = bior1.1 | N = N~ = 1, Haar scaling function and dual |
| Biorthogonal 5/3 (LeGall) | analysis lowpass (-1, 2, 6, 2, -1)/8, analysis highpass (-1, 2, -1)/2, synthesis scaling function the hat function (B-spline order 2), used for reversible JPEG2000 |
| Biorthogonal 5/3 lifting | d_n = x_(2n+1) - floor((x_(2n) + x_(2n+2))/2), s_n = x_(2n) + floor((d_(n-1) + d_n + 2)/4): integer-to-integer perfectly invertible |
| CDF 9/7 (Antonini et al.) | bior4.4: analysis lowpass 9 taps, highpass 7 taps, 4 vanishing moments in each wavelet, symmetric, used in JPEG2000 irreversible path and FBI fingerprint standard |
| CDF 9/7 lifting steps | alpha = -1.586134342059924, beta = -0.052980118572961, gamma = 0.882911075530934, delta = 0.443506852043971, then scale lowpass by 1/K, highpass by K with K = 1.230174104914001 (Daubechies-Sweldens) |
| Biorthogonal filters symmetric | with linear phase the pair can be symmetric whereas orthogonal wavelets cannot (except Haar) |
| Riesz basis stability | {psi_(jk)} Riesz basis iff A*\|\|c\|\|**2 <= \|\|sum c_(jk)*psi_(jk)\|\|**2 <= B*\|\|c\|\|**2 for all finite sequences c, bounds A, B > 0 |
| **Lifting Scheme (Sweldens)** | |
| Lifting: split | x -> (even_n, odd_n) = (x_(2n), x_(2n+1)) (lazy wavelet transform) |
| Lifting: predict | d_n = odd_n - P(even)_n, with P a polynomial predictor, gives N~ vanishing moments |
| Lifting: update | s_n = even_n + U(d)_n to preserve mean (and higher moments), keeps lowpass moments |
| Haar by lifting | d = x_(2n+1) - x_(2n), s = x_(2n) + d/2 (then scale for orthonormality) |
| Lifting inverse | undo steps in reverse order with sign flips: even_n = s_n - U(d)_n, odd_n = d_n + P(even)_n (perfect reconstruction by construction) |
| Lifting factorization theorem (Daubechies-Sweldens 1998) | every FIR biorthogonal wavelet transform factors into lifting steps (finite polyphase matrix factorization via Euclid) plus a diagonal scaling |
| Lifting complexity | in-place, about half the arithmetic of the convolution form for long filters, O(N) |
| Integer wavelet transform | rounding inside each lifting step yields invertible integer-to-integer transform (Calderbank-Daubechies-Sweldens-Yeo) used for lossless coding |
| Second generation wavelets | lifting on irregular grids, intervals, surfaces and graphs where translation and dilation fail (Sweldens 1998) |
| Deslauriers-Dubuc interpolating scheme (4-point) | mask (-1/16, 0, 9/16, 1, 9/16, 0, -1/16): new midpoint value = (-f_(i-1) + 9*f_i + 9*f_(i+1) - f_(i+2))/16, reproduces cubics, limit function C**1 |
| Interpolating wavelet transform | lifting with P(even) = Lagrange interpolation of order 2N through 2N neighbours, update U = 0: hierarchical basis with wavelet = scaling difference |
| **Multiwavelets** | |
| Multiscaling function | vector Phi = (phi_1, ..., phi_r)^T with Phi(x) = sqrt(2) * sum_k H_k*Phi(2x - k), H_k in R**(r x r) |
| Multiwavelet orthogonality | sum_k H_k*H_(k+2n)^T = delta_(n,0)*I_r (orthonormal, with Phi(x - k) orthonormal) |
| Geronimo-Hardin-Massopust (GHM) | r = 2, support [0,2], symmetric/antisymmetric scaling functions, orthogonal, approximation order 2, H_0 = ((3/(5*sqrt(2)), 4/5), (-1/20, -3/(10*sqrt(2)))), H_1 = ((3/(5*sqrt(2)), 0), (9/20, 1/sqrt(2))), H_2 = ((0, 0), (9/20, -3/(10*sqrt(2)))), H_3 = ((0, 0), (-1/20, 0)) |
| Alpert multiwavelets | piecewise polynomials of degree < k on [0,1) with k vanishing moments, orthonormal and discontinuous, r = k |
| Chui-Lian multiwavelets | symmetric/antisymmetric compactly supported orthonormal multiwavelets with two scaling functions (Chui-Lian 1996) |
| Multiwavelet approximation order | approximation order p when the scaling space reproduces polynomials of degree < p (Strang-Fix for vector case) |
| Multiwavelet prefiltering | sampled scalar data must be mapped to the vector coefficients by a prefilter (balanced multiwavelets avoid it) |
| **Frames and Redundant Systems** | |
| Frame definition | {f_i} is a frame of H iff A*\|\|f\|\|**2 <= sum_i \|<f,f_i>\|**2 <= B*\|\|f\|\|**2 with 0 < A <= B < inf |
| Frame operator and dual frame | S f = sum_i <f,f_i>*f_i, A*I <= S <= B*I, dual frame f~_i = S**(-1)*f_i, f = sum_i <f,f~_i>*f_i = sum_i <f,f_i>*f~_i |
| Tight and Parseval frames | tight A = B gives f = (1/A) sum <f,f_i> f_i, Parseval A = B = 1; redundancy ratio = number of elements divided by dimension >= 1 |
| Frame bound optimal dual | canonical dual minimizes the coefficient l**2 norm among all expansions f = sum c_i f_i |
| Riesz basis versus frame | a Riesz basis is exactly a frame whose elements are l**2-independent (redundancy 1); a frame that is not a Riesz basis is overcomplete |
| Neumann frame algorithm | f = (2/(A + B)) sum_(k>=0) (I - 2S/(A + B))**k * S f with geometric convergence rate (B - A)/(B + A) |
| Wavelet frame (Daubechies) | for {2**(j/2)*psi(2**j*x - k*b)} to be a frame it is necessary that A <= (1/b) sum_j \|Psi(2**j*w)\|**2 <= B a.e. (up to the Fourier normalization constant); suitable (a,b) give tight bounds for the Mexican hat (Daubechies 1992) |
| Unitary extension principle (Ron-Shen 1997) | refinable phi with mask a_0 and masks a_1..a_n generate a Parseval wavelet frame if sum_nu \|a_nu(w)\|**2 = 1 and sum_nu a_nu(w)*conj(a_nu(w + pi)) = 0 (a_0(0) = 1, a_nu(0) = 0) |
| Oblique extension principle (Daubechies-Han-Ron-Shen 2003) | generalizes the UEP by a trigonometric polynomial Theta >= 0 with Theta(0) = 1 coupling the masks, which allows tight wavelet frames whose wavelets have as many vanishing moments as the approximation order of phi |
| Linear B-spline tight framelet | masks a_0 = (1/4, 1/2, 1/4), a_1 = (sqrt(2)/4, 0, -sqrt(2)/4), a_2 = (-1/4, 1/2, -1/4): Parseval frame with two wavelets and redundancy 3 (Ron-Shen) |
| Gabor frame | {e**(2*pi*i*m*b*t)*g(t - n*a)} a frame needs a*b <= 1 (density theorem); a*b = 1 critical (Riesz basis only if g is badly localized) |
| Balian-Low theorem | if {e**(2*pi*i*m*t)*g(t - n)} is an orthonormal basis (or Riesz basis) of L2(R), then integral t**2*\|g\|**2 = inf or integral w**2*\|ghat\|**2 = inf |
| Gaussian Gabor frame | g(t) = e**(-pi*t**2) generates a frame of L2(R) iff a*b < 1 (Lyubarskii, Seip-Wallsten 1992) |
| Dual-tree complex wavelet transform (Kingsbury) | two real DWT trees with filters offset by half a sample give an approximate Hilbert pair psi_g ~ H(psi_h), redundancy 2 in 1D and 4 in 2D, six directional subbands in 2D, nearly shift-invariant |
| Spectral graph wavelets | W_f(t,n) = sum_l g(t*lambda_l)*conj(chi_l(n))*<f,chi_l> for the graph Laplacian eigenpairs (lambda_l, chi_l), band-pass kernel g (Hammond-Vandergheynst-Gribonval 2011) |
| Wavelet scattering transform (Mallat 2012) | S_J x = {x * phi_J, \|x * psi_(lam1)\| * phi_J, \|\|x * psi_(lam1)\| * psi_(lam2)\| * phi_J}: translation-invariant, stable to small diffeomorphisms (Lipschitz) |
| Wavelet networks (wavelons) | f(x) ~ sum_i w_i*psi((x - b_i)/a_i), universal approximators on L2 (Zhang-Benveniste 1992) |
| M-band wavelets | dilation M >= 2, one scaling function and M - 1 wavelets, polyphase M x M paraunitary matrix |

Continuous Wavelets and the CWT:

| expression | result |
|---|---|
| **CWT Theory** | |
| CWT energy identity (real psi) | integral_0^inf integral_R \|W_psi f(a,b)\|**2 db da/a**2 = C_psi*\|\|f\|\|_2**2, C_psi = integral_0^inf \|Psi(w)\|**2/w dw (Psi(w) = integral psi(t)*e**(-i*w*t) dt, psi real) |
| CWT inversion (Grossmann-Morlet) | f(t) = (1/C_psi) integral_0^inf integral_R W_psi f(a,b)*psi_(a,b)(t) db da/a**2 with psi_(a,b)(t) = a**(-1/2)*psi((t - b)/a) |
| CWT reproducing kernel | W_psi f(a',b') = (1/C_psi) integral integral W_psi f(a,b)*K(a',b';a,b) db da/a**2, K = <psi_(a,b), psi_(a',b')> (the range of CWT is a closed subspace) |
| Admissibility | C_psi < inf requires Psi(0) = 0 (zero mean); with decay of psi, integral psi = 0 suffices |
| CWT by FFT | W_psi f(a,.) = F**(-1)[ F f(w)*sqrt(a)*conj(Psi(a*w)) ] sampled per scale |
| Calderon identity | integral_0^inf \|Psi(a*w)\|**2 da/a = C_psi for every w > 0 (partition of unity in log scale) |
| Affine group representation | the CWT is the coefficient map of the square-integrable representation of the affine ax+b group (Grossmann-Morlet-Paul) |
| Wavelet Heisenberg boxes | at scale a the box is centered at (b, w_0/a) with width a*Delta_t and height Delta_w/a, area >= 1/2 (constant-Q tiling) |
| Pseudo-frequency | f_a = F_c/(a*dt) with F_c the center frequency of psi and dt the sampling interval |
| Morlet period relation | Fourier period T = 4*pi*a/(w_0 + sqrt(2 + w_0**2)); for w_0 = 6, T = 1.033*a (Torrence-Compo 1998) |
| Morlet admissibility correction | psi(t) = pi**(-1/4)*(e**(i*w_0*t) - e**(-w_0**2/2))*e**(-t**2/2) is exactly admissible; the correction e**(-w_0**2/2) is 3.7e-6 for w_0 = 5 and 1.5e-8 for w_0 = 6 |
| Cone of influence (Morlet) | edge effects decay with e-folding time sqrt(2)*a at scale a |
| Lipschitz characterization (Jaffard, Mallat) | if psi has n > alpha vanishing moments and \|W_psi f(a,b)\| <= C*a**(alpha + 1/2) uniformly, f is uniformly Lipschitz alpha (0 < alpha < n) |
| Wavelet transform modulus maxima | local maxima lines of \|W f(a,b)\| across scales converge to singularities and \|W f\| ~ a**(alpha+1/2) along them gives the Holder exponent alpha (Mallat-Hwang 1992) |
| Wavelet leaders | L_(jk) = sup of \|d_(j'k')\| over dyadic cubes of scale j' >= j inside the 3-fold neighbourhood of the cube (j,k): the multifractal formalism built on leaders gives the singularity spectrum (Jaffard) |
| **Continuous Wavelet Families (new beyond Morlet, Mexican hat)** | |
| DOG wavelet of order m | psi_m(t) = ((-1)**(m+1)/sqrt(Gamma(m + 1/2))) d**m/dt**m e**(-t**2/2), Psi(w) proportional to (i*w)**m*e**(-w**2/2); m = 2 is the Mexican hat, m = 1 the (odd) first Gaussian derivative |
| Paul wavelet order m | psi(t) = (2**m*i**m*m!/sqrt(pi*(2*m)!))*(1 - i*t)**(-(m+1)), analytic (Psi(w) = 0 for w < 0), m = 4 common |
| Cauchy (Paul) analytic wavelet | Psi(w) proportional to w**m*e**(-w) for w > 0: analytic, Hardy-space wavelet |
| Gabor wavelet | psi(t) = e**(i*w_0*t)*e**(-t**2/(2*sigma**2)): Morlet with free time width, minimum Heisenberg uncertainty |
| Generalized Morse wavelet | Psi(w) = U(w)*a_(P,gamma)*w**(P**2/gamma)*e**(-w**gamma), analytic, P**2 = time-bandwidth product, gamma = 3 is the Airy-like wavelet (Olhede-Walden 2002) |
| Bump wavelet | Psi(w) = e**(1 - 1/(1 - ((w - mu)/sigma)**2)) on \|w - mu\| < sigma: compactly supported in frequency, C**inf |
| Derivative of Gaussian (n-th) | psi_n(t) = (-1)**n*d**n/dt**n e**(-t**2/2) has n vanishing moments, Hermite function times Gaussian |
| Mexican hat vanishing moments | exactly 2: integral psi = integral t*psi = 0, integral t**2*psi != 0 |
| Mexican hat constant | for psi(t) = (1 - t**2)*e**(-t**2/2): C_psi = integral_0^inf \|Psi(w)\|**2/w dw = pi (unnormalized) |

Discrete Transform Variants, Thresholding and Risk Theory:

| expression | result |
|---|---|
| **Transform Variants** | |
| Stationary (undecimated) wavelet transform, a trous | no downsampling, filters upsampled by 2**(j-1) at level j: (J+1)*N coefficients, translation invariant, redundancy J+1 |
| MODWT | maximal overlap DWT, any length N, filters rescaled h/sqrt(2), shift invariant, wavelet variance estimator with smaller variance than DWT |
| Wavelet packet transform complexity | full binary tree of depth J costs O(N*J), best-basis search O(N log N) |
| Cycle spinning (Coifman-Donoho) | translation-invariant denoising by averaging S_h**(-1) T(S_h x) over shifts h of thresholded DWTs, closely approximates thresholding the SWT |
| Boundary extension | zero padding, periodization, symmetric (whole or half sample) reflection, smooth padding; symmetric extension gives a critically sampled invertible transform only for symmetric (linear-phase) biorthogonal filters |
| Multilevel 2D DWT | LL, LH, HL, HH subbands per level, redundancy 1 (critically sampled), 3 detail subbands per level in the separable case |
| DWT energy compaction | for piecewise-smooth signals most energy sits in the coarse scaling coefficients; coefficients of smooth regions decay like 2**(-j*(p + 1/2)) |
| Wavelet entropy | Shannon entropy of relative wavelet energies p_j = E_j/E, W = -sum p_j*log(p_j), a scale-distribution measure |
| Wavelet variance | nu**2(tau_j) = var(W_(j,t))/(2*tau_j) with W the MODWT coefficients of level j and tau_j = 2**(j-1) (Percival); for a 1/f**alpha process nu**2(tau) ~ tau**(alpha - 1) |
| Hurst estimation by wavelets (Abry-Veitch) | for fractional Gaussian noise, log2 of mean d_(jk)**2 is linear in j with slope 2H - 1 |
| Wavelet decorrelation (Tewfik-Kim, Flandrin) | for fractional Brownian motion with Hurst index H, same-scale wavelet coefficients with p vanishing moments are correlated like \|k - k'\|**(2*(H - p)): nearly decorrelated for p > H |
| **Thresholding Rules** | |
| Hard threshold | eta_H(x,lambda) = x*1(\|x\| > lambda), discontinuous, keep or kill |
| Soft threshold (Donoho) | eta_S(x,lambda) = sign(x)*max(\|x\| - lambda, 0), shrinkage, proximal operator of lambda*\|x\| (l1) |
| Garrote (non-negative) | eta_G(x,lambda) = x*max(1 - lambda**2/x**2, 0), between hard and soft (Breiman 1995, Gao 1998) |
| Firm (semisoft) threshold | eta_F: 0 for \|x\| <= lambda_1, linear ramp sign(x)*lambda_2*(\|x\| - lambda_1)/(lambda_2 - lambda_1) for lambda_1 < \|x\| <= lambda_2, x for \|x\| > lambda_2 (Gao-Bruce) |
| SCAD threshold (Fan-Li) | soft up to 2*lambda, linear interpolation to a*lambda (a = 3.7), identity beyond: unbiased for large coefficients |
| Hard threshold as proximal operator | eta_H(x,lambda) = argmin_t (t - x)**2/2 + lambda**2*1(t != 0)/2 (l0 penalty) |
| Universal threshold (VisuShrink) | lambda_n = sigma*sqrt(2*ln n), P(max \|Z_i\| > sqrt(2 ln n)) <= 1/sqrt(pi*ln n) for n iid N(0,1) variables |
| Noise estimation (MAD) | sigma_hat = median(\|d_(J-1,k)\|)/0.6745 (finest-scale details; 0.6745 = Phi**(-1)(3/4)) |
| Minimax threshold | lambda*_n minimizes sup over theta of risk ratio to ideal; lambda*_n ~ sqrt(2 ln n) as n -> inf but smaller for moderate n (Donoho-Johnstone 1994) |
| SURE (Stein unbiased risk estimate) | for soft thresholding, SURE(lambda; x) = n - 2*#{i : \|x_i\| <= lambda} + sum_i min(\|x_i\|, lambda)**2 (sigma = 1) is unbiased for E \|\|eta_S(x,lambda) - theta\|\|**2 |
| SureShrink (Donoho-Johnstone 1995) | per level lambda_j = argmin SURE over [0, sqrt(2 ln n_j)], hybrid with universal threshold when the level is sparse |
| BayesShrink (Chang-Yu-Vetterli) | lambda_j = sigma**2/sigma_X(j), sigma_X(j) = sqrt(max(sigma_Y(j)**2 - sigma**2, 0)), adaptive soft threshold from generalized Gaussian prior |
| BlockJS (Cai 1999) | blocks of length L = floor(log n), shrink x_B*(1 - lambda*L*sigma**2/\|\|x_B\|\|**2)_+ with lambda = 4.50524 (nearly adaptive minimax) |
| NeighCoeff / NeighBlock | threshold using the energy of neighbouring coefficients (Cai-Silverman 2001) |
| Bayesian shrinkage (Abramovich-Sapatinas-Silverman) | prior (1 - pi_j)*delta_0 + pi_j*N(0,tau_j**2) gives posterior-median thresholding |
| Wavelet Wiener filter | shrink d_(jk) by s_j**2/(s_j**2 + sigma**2) where s_j**2 is the signal variance at level j |
| **Risk Bounds** | |
| Ideal risk (oracle projection) | R(theta) = sum_i min(theta_i**2, sigma**2): risk of keep-or-kill with oracle knowledge (Donoho-Johnstone) |
| Soft threshold risk bound (1D) | for X ~ N(mu,1): r_S(lambda,mu) = E(eta_S(X,lambda) - mu)**2 satisfies r_S(lambda,mu) <= r_S(lambda,0) + mu**2 and r_S(lambda,mu) <= 1 + lambda**2, with r_S(lambda,0) = 2*((1 + lambda**2)*(1 - Phi(lambda)) - lambda*phi(lambda)) decaying like e**(-lambda**2/2) |
| VisuShrink oracle inequality (Donoho-Johnstone 1994) | E \|\|theta_hat - theta\|\|**2 <= (2*ln n + 1)*(sigma**2 + sum_i min(theta_i**2, sigma**2)) with lambda = sigma*sqrt(2 ln n) |
| Optimality of the log factor | the minimax ratio of risk to ideal risk over diagonal thresholding estimators satisfies Lambda*_n ~ 2*ln n as n -> inf, so (2 ln n) cannot be improved asymptotically (Donoho-Johnstone 1994) |
| Minimax rate over Besov balls | inf over estimators sup over a B^s_(p,q) ball of E \|\|f_hat - f\|\|_2**2 ~ n**(-2*s/(2*s+1)) in the regular zone, and wavelet thresholding with universal lambda attains it up to a factor (ln n)**(2*s/(2*s+1)) (Donoho-Johnstone-Kerkyacharian-Picard 1995) |
| Linear estimators suboptimal | for p < 2 the best linear (kernel, Fourier) rate over B^s_(p,q) is n**(-2s'/(2s'+1)) with s' = s - 1/p + 1/2, slower than the wavelet-thresholding rate (Donoho-Johnstone 1998) |
| Minimax over l_p balls | for the ball {sum \|theta_i\|**p <= r**p}, 0 < p < 2, the minimax risk is ~ n*sigma**2*eta**p*(2*ln(eta**(-p)))**(1 - p/2) with eta = r/(sigma*n**(1/p)) -> 0, attained by thresholding at sigma*sqrt(2*ln(eta**(-p))) (Donoho-Johnstone 1994) |
| Wavelet characterization of Besov spaces | \|\|f\|\|_(B^s_(p,q)) ~ \|\|c_0\|\|_p + (sum_j (2**(j*(s + 1/2 - 1/p))*\|\|d_j\|\|_p)**q)**(1/q) for wavelets with more than s smoothness and vanishing moments |
| Wavelet characterization of Sobolev spaces | \|\|f\|\|_(H^s)**2 ~ \|\|c_0\|\|**2 + sum_j 2**(2*j*s)*\|\|d_j\|\|**2 (B^s_(2,2) = H^s) |
| Wavelet bounded variation embedding | B^1_(1,1) in BV in B^1_(1,infty): the BV unit ball is sandwiched by wavelet-coefficient norms (Cohen-DeVore-Petrushev-Xu) |
| Nonlinear n-term approximation (DeVore-Jawerth-Popov) | sigma_n(f)_2 = min over n-term wavelet expansions <= C*n**(-s/d)*\|f\|_(B^s_tau) with 1/tau = s/d + 1/2 (d dimensions): approximation space is Besov B^s_(tau,tau), tau < 2 |
| Weak l_p compressibility | if the sorted coefficients obey \|c\|_(n) <= C*n**(-1/p), then \|\|f - f_n\|\|_2 <= C'*n**(1/2 - 1/p) (p < 2) |
| Piecewise smooth 1D | for a function smooth except at finitely many jumps, wavelets with p vanishing moments have O(1) significant coefficients per level near each jump (size ~ 2**(-j/2)), so jumps cost only O(log(1/eps)) terms while the smooth part gives n-term error O(n**(-p)) |
| Edge images (cartoon class) | wavelet n-term error \|\|f - f_n\|\|_2**2 ~ n**(-1), Fourier n**(-1/2), curvelets/shearlets n**(-2)*(ln n)**3 (Candes-Donoho 2004) |
| Wavelet thresholding for density estimation | fhat = sum <hat c> over empirical wavelet coefficients d_(jk) = (1/n) sum_i psi_(jk)(X_i), threshold lambda_j = K*sqrt(j/n) (Donoho et al. 1996) |
| Haar shrinkage and TV | soft Haar-wavelet shrinkage with translation averaging is closely related to total-variation regularized denoising in 1D (Steidl-Weickert-Welk-Mrazek 2004) |

Connection Coefficients, Vaguelettes and Multiscale Operators:

| expression | result |
|---|---|
| **Connection Coefficients** | |
| Connection coefficient definition | Gamma^(d1,d2)_l = integral phi^(d1)(x)*phi^(d2)(x - l) dx (derivatives of the scaling function; Latto-Resnikoff-Tenenbaum 1991, Beylkin 1992) |
| Connection coefficient refinement system | Gamma^(d1,d2)_l = 2**(d1+d2)*sum_(i,j) h_i*h_j*Gamma^(d1,d2)_(2l+j-i): a finite homogeneous linear system, solved as an eigenvector problem (checked for db2 with d1 = 1, d2 = 0) |
| Connection coefficient normalization | sum_l l**d*Gamma^(d)_l = (-1)**d*d! fixes the scale of the null vector |
| Connection coefficient symmetry | Gamma^(d)_(-l) = (-1)**d*Gamma^(d)_l |
| D4 first-derivative coefficients | r_l = integral phi'(x)*phi(x - l) dx for db2: r_(+-1) = -+2/3, r_(+-2) = +-1/12, r_0 = 0 (antisymmetric) |
| Wavelet differentiation matrix | on V_j the entries of d/dx in the basis phi_(jk) are 2**j*Gamma^(1)_(l-k), a banded Toeplitz matrix of half-bandwidth 2p - 2 (support length 2p - 1), accurate to approximation order p |
| Wavelet-Galerkin stiffness | the stiffness matrix of -d**2/dx**2 on V_j has entries -2**(2*j)*Gamma^(2)_(l-k) (circulant for periodized wavelets) |
| Wavelet preconditioning (Dahmen-Kunoth 1992) | for an H**s-elliptic operator of order 2s the diagonally scaled stiffness matrix D**(-1)*A*D**(-1), D = diag(2**(j*s)), has condition number O(1) uniformly in the refinement level |
| **Operators in Wavelet Bases** | |
| Calderon-Zygmund kernel decay in wavelets | for \|K(x,y)\| <= 1/\|x-y\| with M vanishing moments, entries \|<T psi_(jk), psi_(j'k')>\| <= C*2**(-\|j-j'\|*(M+1/2))/(1 + \|2**(min(j,j'))*(k/2**j - k'/2**j')\|)**(M+1) (Meyer, Beylkin-Coifman-Rokhlin) |
| Standard form (Meyer, BCR) | T = sum_(j,j') of blocks (T_(jj')) of all scale pairs; compressible to O(N log N) nonzeros for CZ operators |
| Nonstandard form (Beylkin-Coifman-Rokhlin 1991) | T = sum_j (A_j + B_j + C_j) + T_J with A_j = Q_j T Q_j, B_j = Q_j T P_j, C_j = P_j T Q_j (P_j projection onto V_j, Q_j onto W_j) giving O(N) matrix-vector product |
| BCR matrix compression | the standard-form matrix of a Calderon-Zygmund operator is compressible to O(N log N) nonzero entries (nonstandard form O(N)) at fixed accuracy |
| Wavelet-vaguelette decomposition (Donoho 1995) | for a homogeneous operator K of degree nu with K*psi_(jk) = kappa_j*v_(jk) (kappa_j ~ 2**(-j*nu)), the vaguelettes v_(jk) are localized, oscillatory functions (Riesz-type bounds), giving f = sum_(jk) kappa_j**(-1)*<K f, u_(jk)>*psi_(jk) |
| Vaguelette definition | v_(jk)(x) = 2**(j/2)*v(2**j*x - k) with \|v(x)\| <= C*(1 + \|x\|)**(-M), integral v = 0 and Holder regularity: satisfies A*\|\|c\|\|**2 <= \|\|sum c_(jk)*v_(jk)\|\|**2 <= B*\|\|c\|\|**2 (Meyer's lemma for CZ operators) |
| Vaguelette-wavelet decomposition (VWD) | dual of WVD: K**(-1) mapping, K psi~ = sum kappa u: used when the operator adjoint is homogeneous (Abramovich-Silverman 1998) |
| Linear inverse problem rate (WVD) | estimation of f from Kf + noise with K of degree nu attains minimax rate n**(-2*s/(2*s + 2*nu + 1)) over B^s_(p,q) by shrinking WVD coefficients (Donoho 1995) |
| Radon transform wavelet-vaguelette | in d = 2 the Radon transform acts on wavelets with kappa_j ~ 2**(-j/2): degree nu = 1/2 |
| Wavelet on interval operator | boundary wavelets (Cohen-Daubechies-Vial) keep the BCR decay and condition numbers at the endpoints |
| Beylkin fast wavelet transform of operators | kernel K(x,y) -> coefficients alpha_(jj')_(kk') via a two-dimensional (tensor) DWT, thresholded to sparse matrix |
| Wavelet collocation (Interpolating wavelets) | differentiation via Deslauriers-Dubuc interpolating wavelets reduces cost to O(N) with local stencils |

Ridgelets, Curvelets, Shearlets, Contourlets and Geometric Multiscale Systems:

| expression | result |
|---|---|
| **Ridgelets** | |
| Ridgelet (Candes 1998) | psi_(a,u,b)(x) = a**(-1/2)*psi((u.x - b)/a) for x in R**d, scale a > 0, direction u in S**(d-1), offset b; constant along hyperplanes u.x = const |
| Ridgelet admissibility | K_psi = integral \|Psi(xi)\|**2/\|xi\|**d dxi < inf (ridge profile psi has enough vanishing moments) |
| Ridgelet transform via Radon | R f(a,u,b) = integral Rad f(u,t)*a**(-1/2)*conj(psi((t - b)/a)) dt: a 1D wavelet transform of the Radon projections (Rad f(u,t) = integral_(u.x = t) f) |
| Ridgelet reconstruction | f = c_psi integral R f(a,u,b)*psi_(a,u,b) da du db/a**(d+1) with a constant c_psi fixed by K_psi and the Fourier normalization (Candes 1998) |
| Ridgelet optimality | ridgelets give optimal (sparse) approximation of ridge functions g(u.x) and of smooth functions with line singularities; wavelets are suboptimal there |
| Finite ridgelet transform (Do-Vetterli) | orthonormal discrete ridgelets on Z_p x Z_p via finite Radon transform plus 1D wavelets, complexity O(p**2 log p) |
| Ridgelet and neural networks | the ridgelet transform inverts the integral representation f(x) = integral T(a,b)*sigma(a.x - b) da db of a shallow network with activation sigma (Sonoda-Murata 2017) |
| **Curvelets** | |
| Curvelet parabolic scaling | at scale 2**(-j) the elements have length ~ 2**(-j/2) and width ~ 2**(-j): width ~ length**2, 2**(floor(j/2)) orientations per scale (Candes-Donoho 1999/2004) |
| Curvelet frequency windows | polar wedges U_j(r,theta) = 2**(-3*j/4)*W(2**(-j)*r)*V(2**(floor(j/2))*theta/(2*pi)) with radial window W supported in [1/2,2] and angular window V on [-1,1] |
| Curvelet tight frame (second generation) | psi_(j,l,k)(x) = psi_j(R_(theta_l)*(x - x_k^(j,l))), theta_l = 2*pi*l*2**(-floor(j/2)), x_k = R_(theta_l)**(-1)*(k_1*2**(-j), k_2*2**(-j/2)): Parseval frame of L2(R**2) with coarse scale element |
| Curvelet sparse approximation | for f piecewise C**2 with C**2 edges (cartoon class), the best n-term curvelet approximation satisfies \|\|f - f_n\|\|_2**2 <= C*n**(-2)*(log n)**3, optimal up to the log (Candes-Donoho 2004) |
| Wavelet vs curvelet rate | wavelets n**(-1), Fourier n**(-1/2), curvelets n**(-2) (log n)**3 for cartoon images |
| Curvelets and wave equations | curvelets sparsify Fourier integral operators and the wave propagator: a matrix with O(N) significant entries up to log (Candes-Demanet 2005) |
| Fast discrete curvelet transform (FDCT) | USFFT or wrapping implementations cost O(N**2 log N) for an N x N image; the frame is redundant by a constant factor of several times the image size (Candes-Demanet-Donoho-Ying 2006) |
| Curvelet edge recovery | near-optimal MSE for Radon inversion from noisy data with piecewise smooth edges by thresholding curvelet-vaguelette coefficients (Candes-Donoho 2002) |
| **Shearlets** | |
| Shearlet system (Guo-Kutyniok-Labate-Lim) | psi_(a,s,t)(x) = a**(-3/4)*psi(A_a**(-1)*B_s**(-1)*(x - t)), A_a = diag(a, sqrt(a)), B_s = [[1, s],[0, 1]], a > 0, s in R, t in R**2: anisotropic dilation, shear, translation |
| Classical shearlet generator | Psi(xi_1, xi_2) = Psi_1(xi_1)*Psi_2(xi_2/xi_1) with Psi_1 a wavelet-type bump in frequency and Psi_2 a bump on [-1,1]: wedge supports in frequency |
| Shearlet admissibility | integral_0^inf \|Psi_1(a*xi)\|**2 da/a = 1 for all xi != 0 and integral_(-1)^1 \|Psi_2(omega + s)\|**2 ds = 1 for \|omega\| <= 1 give continuous shearlet inversion (Guo-Labate, Kutyniok-Labate) |
| Discrete shearlet | psi_(j,k,m)(x) = 2**(3*j/2)*psi(S_k*A_(4**j)*x - m), A_(4**j) = diag(4**j, 2**j), S_k = [[1, k],[0, 1]], \|k\| <= 2**j: parabolic scaling and shear in place of rotation |
| Cone-adapted shearlets | horizontal and vertical cones plus a low-frequency square give a Parseval frame of L2(R**2) with compactly supported shearlets possible (Kittipoom-Kutyniok-Lim) |
| Shearlet sparse approximation | for cartoon-like functions n-term shearlet approximation obeys \|\|f - f_n\|\|_2**2 <= C*n**(-2)*(log n)**3 (Guo-Labate, Kutyniok-Lim) |
| Shearlet wavefront set | the continuous shearlet transform characterizes the location and orientation of singularities: decays rapidly in a, away from the wavefront set (Kutyniok-Labate 2009) |
| Shearlet vs curvelet | shearlets use shear matrices (integer lattice friendly) instead of rotations, same parabolic scaling and same rate |
| **Other Geometric Multiscale Systems** | |
| Contourlets (Do-Vetterli 2005) | Laplacian pyramid (redundancy 4/3) followed by a directional filter bank with 2**l directions per scale (quincunx fan filters) gives a discrete curvelet-like frame, redundancy about 4/3 |
| Nonsubsampled contourlet (Cunha-Zhou-Do 2006) | shift-invariant version via a trous pyramid and nonsubsampled DFB, high redundancy, better for denoising |
| Bandelets (Le Pennec-Mallat 2005) | orthonormal bases adapted to a geometric flow along edges: bandeletization of 2D wavelets along edge direction, optimal for C**alpha edge geometry |
| Wedgelets (Donoho 1999) | piecewise constant functions on dyadic squares split by a straight line; best dictionary for edge-fragment geometry, quadtree pruning |
| Platelets (Willett-Nowak) | piecewise planar generalization of wedgelets for piecewise smooth images |
| Wave atoms (Demanet-Ying 2007) | frame with parabolic scaling in wavelength (wavelength ~ diameter**2) that sparsifies oscillatory patterns, wave equation Green functions |
| Brushlets (Meyer-Coifman 1997) | localized Fourier bases adapted to the oscillation direction by a smooth partition of the frequency axis |
| Steerable pyramid (Simoncelli-Freeman 1995) | overcomplete oriented multiscale decomposition with rotation-covariant subbands (steerable filters) |
| Gabor filters in 2D | g(x,y) = exp(-(x'**2 + gamma**2*y'**2)/(2*sigma**2))*cos(2*pi*x'/lambda + phi), x' = x*cos(theta) + y*sin(theta), y' = -x*sin(theta) + y*cos(theta) |
| Riesz-transform (monogenic) wavelets | complex monogenic extension via the Riesz transform gives isotropic phase/orientation analysis in 2D (Held-Storath-Massopust-Forster) |
| Directionlets (Velisavljevic et al. 2006) | anisotropic wavelets on integer lattices with directional filtering along chosen lattice directions |
| Spherical curvelets and needlets | needlets (Narcowich-Petrushev-Ward) are localized tight frames on the sphere built from spherical harmonics with smooth cutoffs, exponentially localized in space |
| Wavelet transform on manifolds (diffusion wavelets) | Coifman-Maggioni diffusion wavelets use dyadic powers T**(2**j) of a diffusion operator and QR-orthogonalization for multiscale analysis on graphs and manifolds |

==================== RADIAL BASIS FUNCTIONS AND REPRODUCING KERNEL HILBERT SPACES ====================

RBF Interpolation and Positive Definiteness Rules:

RBF Interpolant: s(x) = sum_(j=1..N) c_j*phi(\|\|x - x_j\|\|) + sum_(k=1..Q) d_k*p_k(x), p_k a basis of polynomials of degree < m, with interpolation s(x_i) = f_i and side conditions sum_j c_j*p_k(x_j) = 0
RBF Interpolation System: [A, P; P^T, 0]*[c; d] = [f; 0] with A_(ij) = phi(\|\|x_i - x_j\|\|), P_(jk) = p_k(x_j); nonsingular when phi is conditionally positive definite of order m and X is unisolvent for polynomials of degree < m
Positive Definite Function: Phi is (strictly) positive definite on R**d if sum_(i,j) c_i*conj(c_j)*Phi(x_i - x_j) > 0 for all distinct points and c != 0; the interpolation matrix is then symmetric positive definite
Bochner Theorem: a continuous Phi: R**d -> C is positive definite iff Phi(x) = integral e**(i*x.w) dmu(w) for a finite nonnegative Borel measure mu (Phi = inverse Fourier transform of a positive measure)
Strict Positive Definiteness (Fourier criterion): for Phi in L1 continuous, Phi is strictly positive definite on R**d iff its Fourier transform is nonnegative and not identically zero (Wendland Thm 6.11)
Schoenberg Theorem (all dimensions): phi(\|\|x\|\|) is positive definite on R**d for every d iff phi(r) = integral_0^inf e**(-r**2*t) dmu(t) with mu a finite nonnegative measure, i.e. phi(sqrt(t)) is completely monotone (mixture of Gaussians)
Schoenberg-Micchelli Theorem (conditional): if g(t) = phi(sqrt(t)) with (-1)**m*g**(m)(t) completely monotone and not constant on (0,inf), then phi(\|\|x\|\|) is strictly conditionally positive definite of order m on every R**d (Micchelli 1986)
Conditionally Positive Definite of Order m: sum_(i,j) c_i*c_j*Phi(x_i - x_j) > 0 for all c != 0 with sum_i c_i*q(x_i) = 0 for all polynomials q of degree < m (strict CPD when also unisolvent)
Micchelli Theorem: for the multiquadric-type phi(r) = (-1)**ceil(beta)*(c**2 + r**2)**beta, beta > 0 not an integer, phi is conditionally positive definite of order ceil(beta) on R**d for all d
Polyharmonic Spline CPD: phi(r) = (-1)**(ceil(beta/2))*r**beta (beta > 0, not an even integer) and (-1)**(k+1)*r**(2*k)*log(r) are conditionally positive definite of order ceil(beta/2) resp. k+1 on every R**d
Powered Exponential Kernel: exp(-(r/ell)**beta) is positive definite on R**d for all d iff 0 < beta <= 2 (Schoenberg; r**beta is conditionally negative definite exactly for beta <= 2)
Distance Matrix Negative Definiteness: sum_(i,j) c_i*c_j*\|\|x_i - x_j\|\| <= 0 whenever sum c_i = 0 (Euclidean distance is conditionally negative definite, Schoenberg 1938)
Euclidean Distance Matrix Criterion: D is a squared-distance matrix of points in R**r iff -J*D*J/2 is positive semidefinite with rank <= r, J = I - 1*1^T/n (classical MDS, Schoenberg-Young-Householder)
Positive Definite Function Closure: sums, nonnegative multiples, products (Schur), pointwise limits, and exponentials of positive definite kernels are positive definite; k(x,y) = f(x)*conj(f(y)) is positive semidefinite
Askey Criterion: phi(r) = (1 - r)_+**nu is positive definite on R**d iff nu >= (d+1)/2 (Askey 1973)
Gaussian Fourier Transform: phi(r) = e**(-eps**2*r**2) has Phi_hat(w) = (pi/eps**2)**(d/2)*e**(-\|\|w\|\|**2/(4*eps**2)) > 0 (strictly positive definite on R**d for all d)
Power Function Definition: P_(Phi,X)(x)**2 = Phi(0) - 2*sum_j u_j*Phi(x - x_j) + sum_(i,j) u_i*u_j*Phi(x_i - x_j) with minimizer u = A**(-1)*k(x), equal to Phi(0) - k(x)^T*A**(-1)*k(x)
Power Function Error Bound: \|f(x) - s_(f,X)(x)\| <= P_(Phi,X)(x)*\|\|f\|\|_(N_Phi) for f in the native space N_Phi (best uniform error constant at x)
Fill Distance: h_(X,Omega) = sup_(x in Omega) min_(x_j in X) \|\|x - x_j\|\|; separation distance q_X = (1/2)*min_(i != j) \|\|x_i - x_j\|\|; mesh ratio rho = h/q (quasi-uniform when rho bounded)
Native Space Minimal Norm: the interpolant s_(f,X) minimizes the native-space norm among all g in N_Phi with g(x_i) = f(x_i), and \|\|f\|\|**2 = \|\|s_f\|\|**2 + \|\|f - s_f\|\|**2, \|\|s_f\|\|**2 = c^T*A*c
Sampling Inequality (Narcowich-Ward-Wendland): for u in H**tau(Omega), tau > d/2: \|\|u\|\|_(W**k_p) <= C*(h**(tau - k - d*(1/2 - 1/p)_+)*\|\|u\|\|_(H**tau) + h**(-k)*\|\|u\|_X\|\|_(l**inf)): values on a dense set control the function
Uncertainty Principle (Schaback 1995): the attainable interpolation error (small power function) and the conditioning of the interpolation matrix cannot both be small: error ~ P and 1/lambda_min(A) trade off
Eigenvalue Bounds on Gram Matrices: lambda_min(A) >= C*q**(-d)*exp(-c*d**2/(q*eps)**2) for the Gaussian (Schaback; explicit c in Wendland Cor 12.4), lambda_min(A) >= C*q**(2*tau - d) for kernels with native space H**tau, and lambda_max(A) <= N*phi(0)
Gaussian Convergence: for f in N_Phi(Gaussian), \|\|f - s\|\|_(L**inf) <= exp(-c*\|log h\|/h)*\|\|f\|\|_N (superalgebraic, Wendland Thm 11.22)
Multiquadric Convergence (Madych-Nelson 1992): \|\|f - s\|\|_inf <= C*lambda**(1/h) with 0 < lambda < 1 for band-limited-type f in the native space (exponential rate)
Sobolev-Type Convergence: for kernels whose native space is H**tau(R**d) (Matern, Wendland), \|\|f - s\|\|_(L**inf) <= C*h**(tau - d/2)*\|\|f\|\|_(H**tau), \|\|f - s\|\|_(L**2) <= C*h**tau*\|\|f\|\|_(H**tau)
Duchon Minimal Energy: the polyharmonic (thin-plate) interpolant minimizes the semi-norm integral \|D**m f\|**2 among interpolants in the Beppo-Levi space BL**m(R**d) (2m > d); error \|\|f - s\|\|_(L**2) <= C*h**m*\|f\|_(BL**m)
Doubling Trick (Schaback 1999): if f = integral Phi(.,y)*g(y) dy with g in L2 (f in the range of the integral operator of the kernel), the sup-norm error improves to O(h**(2*tau - d)) for kernels with native space H**tau
Flat Limit (Driscoll-Fornberg 2002): as the shape parameter eps -> 0 the infinitely smooth RBF interpolant converges to the polynomial interpolant (Lagrange in 1D) while the condition number grows like eps**(-2*(N-1)) in 1D for the Gaussian
Flat Limit in Several Dimensions: converges to the de Boor-Ron least polynomial interpolant (Schaback 2005, Larsson-Fornberg 2005); the limit may fail to exist when the nodes are not unisolvent for the minimal degree
Stationary vs Non-Stationary: stationary (eps ~ 1/h) interpolation with Gaussians saturates (no better than a fixed rate in h), non-stationary (eps fixed) gives spectral rates but terribly conditioned systems
Variably Scaled Kernels (Bozzini-Lenarduzzi-Rossini-Schaback 2015): augment variables x -> (x, psi(x)) and use a standard kernel in R**(d+1) to adapt the interpolation to the data geometry
RBF-PUM: partition of unity method s(x) = sum_j w_j(x)*s_j(x) with Shepard weights w_j and local RBF interpolants s_j on overlapping patches (O(N) cost, local conditioning)

Radial Basis Function Table:

| function (part 1 view) | definition, order, properties |
|---|---|
| **Infinitely Smooth Positive Definite** | |
| Gaussian | phi(r) = e**(-(eps*r)**2), positive definite on all R**d, native space inside analytic functions, spectral convergence |
| Inverse multiquadric | phi(r) = (1 + (eps*r)**2)**(-1/2), positive definite on all R**d (Schoenberg: completely monotone in r**2); generalized (1 + (eps*r)**2)**(-beta), beta > 0 |
| Inverse quadric (Cauchy) | phi(r) = 1/(1 + (eps*r)**2), positive definite on all R**d (beta = 1) |
| Rational quadratic | phi(r) = (1 + r**2/(2*alpha*ell**2))**(-alpha), alpha > 0, a Gamma scale mixture of Gaussians, positive definite on all R**d; alpha -> inf gives Gaussian |
| Laplace / exponential | phi(r) = e**(-r/ell), positive definite on all R**d (Matern nu = 1/2), native space H**((d+1)/2) |
| **Conditionally Positive Definite** | |
| Multiquadric (Hardy 1971) | phi(r) = sqrt(1 + (eps*r)**2), -phi conditionally positive definite of order 1; exponential convergence for smooth f |
| Generalized multiquadric | phi(r) = (-1)**ceil(beta)*(1 + (eps*r)**2)**beta, beta > 0 not an integer, CPD of order ceil(beta) |
| Thin-plate spline | phi(r) = r**2*log(r) (d = 2 Green function of Laplacian squared), CPD of order 2, needs linear polynomials, reproduces linear functions |
| Polyharmonic spline (odd) | phi(r) = r**(2*k-1) (k = 1: r, k = 2: r**3, k = 3: r**5), CPD of order k with sign (-1)**k |
| Polyharmonic spline (log) | phi(r) = (-1)**(k+1)*r**(2*k)*log(r), CPD of order k+1 |
| Cubic spline (r**3) | phi(r) = r**3, CPD of order 2, natural cubic spline in 1D (with linear polynomials) |
| Linear RBF | phi(r) = r, CPD of order 1 (sign -), piecewise linear interpolation in 1D |
| Duchon splines | phi(r) = r**(2*m-d) (d odd) or r**(2*m-d)*log(r) (d even), the fundamental solution of the iterated Laplacian Delta**m in R**d, 2*m > d |
| **Matern Family** | |
| Matern kernel | phi(r) = (2**(1-nu)/Gamma(nu))*(sqrt(2*nu)*r/ell)**nu*K_nu(sqrt(2*nu)*r/ell), spectral density proportional to (2*nu/ell**2 + \|\|w\|\|**2)**(-(nu + d/2)), positive definite on all R**d |
| Matern nu = 1/2 | e**(-r/ell) (Ornstein-Uhlenbeck / exponential kernel) |
| Matern nu = 3/2 | (1 + sqrt(3)*r/ell)*e**(-sqrt(3)*r/ell) |
| Matern nu = 5/2 | (1 + sqrt(5)*r/ell + 5*r**2/(3*ell**2))*e**(-sqrt(5)*r/ell) |
| Matern nu -> inf | tends to the Gaussian e**(-r**2/(2*ell**2)) |
| Matern native space | the native space is the Sobolev space H**(nu + d/2)(R**d) with equivalent norms |
| Matern sample path smoothness | Gaussian process sample paths with Matern(nu) covariance are m times mean-square differentiable iff nu > m |
| Sobolev (Whittle) kernel | phi(r) = r**(tau - d/2)*K_(tau - d/2)(r), spectral density (1 + \|\|w\|\|**2)**(-tau), tau > d/2 |
| **Compactly Supported (Wendland)** | |
| Wendland function (definition) | phi_(d,k)(r) = I**k (1 - r)_+**(floor(d/2) + k + 1) with I f(r) = integral_r**inf t*f(t) dt: polynomial of minimal degree on [0,1], positive definite on R**d and in C**(2k) |
| Wendland phi_(d,0) | (1 - r)_+**(floor(d/2) + 1), continuous, positive definite on R**d (Askey) |
| Wendland phi_(1,1) | (1 - r)_+**3*(3*r + 1), C**2, positive definite on R**1 |
| Wendland phi_(3,1) | (1 - r)_+**4*(4*r + 1), C**2, positive definite on R**3 (and R**1, R**2) |
| Wendland phi_(3,2) | (1 - r)_+**6*(35*r**2 + 18*r + 3)/3, C**4, positive definite on R**3 |
| Wendland phi_(3,3) | (1 - r)_+**8*(32*r**3 + 25*r**2 + 8*r + 1), C**6, positive definite on R**3 |
| Wendland phi_(2,1) | same polynomial (1 - r)_+**4*(4*r + 1) as phi_(3,1) because floor(d/2) = 1 for d = 2 and d = 3, positive definite on R**2 and R**3 |
| Wendland native space | N_(phi_(d,k)) = H**(d/2 + k + 1/2)(R**d) with equivalent norms (Wendland 1998); error O(h**(k + 1/2)) in L**inf |
| Wendland scaling | phi(r/delta), support radius delta controls sparsity (matrix sparse when delta ~ c*h), trade accuracy and conditioning |
| Wu functions | psi_(l,k)(r) = I**k (1 - r**2)_+**l with I f(r) = integral_r**inf t*f(t) dt, compactly supported positive definite functions (Wu 1995) |
| Buhmann functions | compactly supported with logarithmic terms, higher smoothness for given dimension (Buhmann 1998) |
| Askey truncated power | phi(r) = (1 - r)_+**2 is positive definite for d <= 3 and phi(r) = (1 - r)_+ for d = 1, only C**0 at r = 0 and r = 1 (Askey 1973) |

RKHS, Kernel Methods, Gaussian Processes and Scalable Approximations:

| expression | result |
|---|---|
| **Reproducing Kernel Hilbert Spaces** | |
| RKHS definition | Hilbert space H of functions on X with bounded evaluation functionals: unique kernel k with k(.,x) in H and f(x) = <f,k(.,x)>_H for all f in H |
| Moore-Aronszajn theorem | every symmetric positive semidefinite kernel k on X x X has a unique RKHS H_k with reproducing kernel k, H_k = closure of span{k(.,x)} with <k(.,x),k(.,y)> = k(x,y) |
| Kernel as inner product of features | k(x,y) = <phi(x),phi(y)>_F for a feature map phi: X -> F, canonical phi(x) = k(.,x); positive semidefinite Gram matrices are equivalent to this |
| RKHS norm of kernel expansion | \|\|sum_i c_i*k(.,x_i)\|\|_H**2 = c^T*K*c; point evaluation norm \|f(x)\| <= \|\|f\|\|_H*sqrt(k(x,x)) |
| Sum of kernels | H_(k1+k2) = H_1 + H_2 with \|\|f\|\|**2 = min over f = f_1 + f_2 of (\|\|f_1\|\|_1**2 + \|\|f_2\|\|_2**2) |
| Product and tensor kernels | k1(x,x')*k2(y,y') is the kernel of the tensor product space H_1 (x) H_2 on X x Y; pointwise product k1*k2 on X is the restriction to the diagonal |
| Restriction | the RKHS of the restriction of k to a subset Y of X consists of restrictions of functions of H_k with the quotient norm |
| Brownian motion kernel | k(s,t) = min(s,t) on [0,1]: RKHS = {f in H**1[0,1], f(0) = 0} with \|\|f\|\|**2 = integral_0^1 f'(t)**2 dt (Cameron-Martin space) |
| Brownian bridge kernel | k(s,t) = min(s,t) - s*t: RKHS = H**1_0[0,1] with \|\|f\|\|**2 = integral f'**2 |
| Exponential kernel RKHS | k(x,y) = e**(-\|x-y\|) on R: RKHS = H**1(R) with \|\|f\|\|**2 = (1/2)*integral (f**2 + f'**2) dx |
| Sinc kernel RKHS | k(x,y) = sin(pi*(x - y))/(pi*(x - y)): Paley-Wiener space of L2 functions band-limited to [-pi,pi] with L2 norm (Shannon sampling = reproducing property) |
| Hardy space (Szego) kernel | k(z,w) = 1/(1 - z*conj(w)) on the unit disc, RKHS = H**2(D) |
| Bergman kernel of the disc | K(z,w) = 1/(pi*(1 - z*conj(w))**2), RKHS = A**2(D), weighted L2 holomorphic functions |
| Gaussian kernel RKHS | k(x,y) = e**(-\|\|x-y\|\|**2/(2*sigma**2)): H consists of functions extending to entire functions on C**d with \|\|f\|\|_H**2 = (2*pi)**(-d)*(2*pi*sigma**2)**(-d/2)*integral \|f_hat(w)\|**2*e**(sigma**2*\|\|w\|\|**2/2) dw (f_hat(w) = integral f(x)*e**(-i*w.x) dx), so f_hat decays faster than any Gaussian-weighted rate |
| Sobolev kernel (periodic) | k(x,y) = 1 + sum_(k>=1) 2*cos(2*pi*k*(x-y))/(2*pi*k)**(2*m), RKHS = periodic H**m(0,1) with \|\|f\|\|**2 = \|f_hat(0)\|**2 + sum_(k != 0) (2*pi*k)**(2*m)*\|f_hat(k)\|**2; closed form of the sum: (-1)**(m-1)*B_(2*m)({t})/(2*m)! with t = x - y and {t} the fractional part |
| Polynomial kernel | k(x,y) = (x.y + c)**p, c >= 0: RKHS of polynomials of degree <= p in R**d, dimension C(d+p, p) when c > 0 |
| Linear kernel | k(x,y) = x.y: RKHS of linear functionals f_w(x) = w.x, \|\|f_w\|\| = \|\|w\|\| |
| Arc-cosine kernel (Cho-Saul) | k_0(x,y) = 1 - theta/pi, k_1(x,y) = (1/pi)*\|\|x\|\|*\|\|y\|\|*(sin(theta) + (pi - theta)*cos(theta)), theta = angle between x and y: infinite-width ReLU layers |
| Neural network GP (Neal 1996) | infinite-width one-hidden-layer network with iid weights converges to a Gaussian process with kernel E[sigma(w.x + b)*sigma(w.x' + b)] |
| Neural tangent kernel (Jacot et al. 2018) | Theta(x,x') = sum_p (d f/d theta_p)(x)*(d f/d theta_p)(x') converges to a deterministic kernel at infinite width and is constant during training |
| Sigmoid kernel | tanh(a*x.y + b) is not positive semidefinite in general (valid only for restricted parameter ranges), so it is not a Mercer kernel |
| Kernel closure under composition | if k is positive definite then exp(k) and any power series with nonnegative coefficients in k are positive definite; g(x)*k(x,y)*g(y) is positive definite |
| Periodic kernel (MacKay) | k(x,y) = exp(-2*sin**2(pi*\|x-y\|/p)/ell**2): GP with period p, obtained from the Gaussian kernel via the map x -> (cos(2*pi*x/p), sin(2*pi*x/p)) |
| Spectral mixture kernel (Wilson-Adams 2013) | k(tau) = sum_q w_q*exp(-2*pi**2*tau**2*sigma_q**2)*cos(2*pi*tau*mu_q): universal approximation of stationary kernels (Bochner) |
| Kernel mean embedding and MMD | mu_P = E_P[k(.,X)] in H, MMD**2(P,Q) = \|\|mu_P - mu_Q\|\|_H**2 = E k(X,X') - 2*E k(X,Y) + E k(Y,Y') (characteristic kernels such as Gaussian, Matern, Laplace make P -> mu_P injective) |
| HSIC | Hilbert-Schmidt independence criterion HSIC = \|\|C_(XY)\|\|_HS**2 = 0 iff X and Y independent for characteristic product kernels (Gretton et al. 2005) |
| **Representer Theorem and Regularized Regression** | |
| Representer theorem (Kimeldorf-Wahba, Scholkopf-Herbrich-Smola) | any minimizer over H of L(f(x_1), ..., f(x_n)) + g(\|\|f\|\|_H) with g strictly increasing has the form f = sum_i alpha_i*k(.,x_i) |
| Kernel ridge regression | min over H of sum_i (y_i - f(x_i))**2 + lambda*\|\|f\|\|_H**2 gives f(x) = k(x)^T*(K + lambda*I)**(-1)*y |
| Kernel ridge regression (normalized) | with (1/n)*sum loss + lambda*\|\|f\|\|**2 the coefficients are alpha = (K + n*lambda*I)**(-1)*y |
| KRR hat matrix | y_hat = H*y with H = K*(K + lambda*I)**(-1), effective degrees of freedom df(lambda) = tr(H) = sum_i mu_i/(mu_i + lambda) in terms of eigenvalues mu_i of K |
| Interpolation as lambda -> 0 | KRR reduces to kernel interpolation s = k(x)^T*K**(-1)*y which is RBF interpolation for k = Phi(x - y) |
| Smoothing spline as KRR | min sum (y_i - f(x_i))**2 + lambda*integral (f'')**2 dx has natural cubic spline solution, RKHS H**2 with seminorm (Wahba, Kimeldorf-Wahba 1970) |
| Kernel logistic regression and SVM | SVM dual max sum alpha_i - (1/2)*sum alpha_i*alpha_j*y_i*y_j*k(x_i,x_j) with 0 <= alpha_i <= C, sum alpha_i*y_i = 0; decision f(x) = sum alpha_i*y_i*k(x_i,x) + b |
| Kernel PCA | eigenvectors of the centered Gram matrix K~ = J*K*J give nonlinear principal components, projection of x on the j-th component = sum_i a_i^(j)*k(x_i,x)/sqrt(mu_j) (Scholkopf-Smola-Muller 1998) |
| KRR convergence (Caponnetto-De Vito 2007) | with source condition exponent r and eigenvalue decay mu_i ~ i**(-b), regularized least squares attains the minimax excess-risk rate n**(-2*r*b/(2*r*b + 1)) |
| **Model Selection for Kernel Methods** | |
| Rippa LOOCV formula | for interpolation (and KRR), the leave-one-out error is e_i = c_i/(A**(-1))_(ii) with c = A**(-1)*f, no refitting needed (Rippa 1999) |
| LOOCV for KRR | e_i = [(K + lambda*I)**(-1)*y]_i/[(K + lambda*I)**(-1)]_(ii) = (y_i - y_hat_i)/(1 - H_(ii)) |
| Generalized cross-validation (Wahba) | GCV(lambda) = n*\|\|(I - H)*y\|\|**2/(tr(I - H))**2 |
| Marginal likelihood (GP evidence) | log p(y\|X,theta) = -(1/2)*y^T*(K + sigma**2*I)**(-1)*y - (1/2)*log\|K + sigma**2*I\| - (n/2)*log(2*pi), gradient d/dtheta = (1/2)*tr((alpha*alpha^T - (K + sigma**2 I)**(-1))*dK/dtheta), alpha = (K + sigma**2 I)**(-1)*y |
| Maximum likelihood shape parameter (kriging) | choose eps maximizing the Gaussian likelihood with profile variance sigma_hat**2 = y^T*K**(-1)*y/n |
| Contour-Pade (Fornberg-Wright 2004) | evaluates the RBF interpolant as a function of complex eps on a circle and recovers values for small eps by rational (Pade) extrapolation, bypassing ill-conditioning |
| RBF-QR (Fornberg-Piret 2007, Larsson-Lehto-Montes-Fornberg 2013) | rewrite Gaussian basis in a well-conditioned spherical harmonic or Chebyshev-like basis via QR so eps -> 0 is stable |
| Hilbert-Schmidt SVD (Fasshauer-McCourt 2012) | K = Psi*Lambda*Psi^T from the Mercer expansion truncated at M terms, solve in the stable basis Psi (Gaussian eigenfunctions) |
| Gaussian Mercer eigenvalues (Fasshauer-McCourt) | for k = e**(-eps**2*(x-z)**2) with weight alpha/sqrt(pi)*e**(-alpha**2*x**2): lambda_n = sqrt(alpha**2/(alpha**2 + delta**2 + eps**2))*(eps**2/(alpha**2 + delta**2 + eps**2))**(n-1), delta**2 = (alpha**2/2)*(beta**2 - 1), beta = (1 + (2*eps/alpha)**2)**(1/4), n >= 1 |
| Gaussian Mercer eigenfunctions | phi_n(x) = gamma_n*e**(-delta**2*x**2)*H_(n-1)(alpha*beta*x), gamma_n = sqrt(beta/(2**(n-1)*Gamma(n))), H Hermite polynomials (physicist) |
| **Mercer, Karhunen-Loeve, Gaussian Processes** | |
| Mercer theorem | continuous PSD kernel on compact X with finite measure: k(x,y) = sum_n lambda_n*phi_n(x)*phi_n(y) uniformly absolutely convergent, eigenpairs of (T_k f)(x) = integral k(x,y)*f(y) dmu(y); H = {f = sum a_n*phi_n : sum a_n**2/lambda_n < inf} |
| Mercer trace identity | sum_n lambda_n = integral k(x,x) dmu(x) and sum_n lambda_n**2 = integral integral k(x,y)**2 dmu dmu |
| Karhunen-Loeve expansion | GP f with covariance k: f(x) = sum_n sqrt(lambda_n)*Z_n*phi_n(x), Z_n iid N(0,1), mean-square (and uniform a.s.) convergence |
| KL expansion of Brownian motion | min(s,t) has lambda_n = 1/((n - 1/2)*pi)**2, phi_n(t) = sqrt(2)*sin((n - 1/2)*pi*t), n >= 1 on [0,1] |
| KL expansion of Brownian bridge | min(s,t) - s*t has lambda_n = 1/(n*pi)**2, phi_n(t) = sqrt(2)*sin(n*pi*t) |
| GP regression posterior | f_*\|y ~ N(k_*^T*(K + sigma**2*I)**(-1)*y, k(x_*,x_*) - k_*^T*(K + sigma**2*I)**(-1)*k_*): mean equals KRR with lambda = sigma**2 |
| GP and kriging | simple kriging is GP regression; universal kriging adds polynomial drift and is RBF interpolation with a generalized covariance (CPD kernel); kriging variance = power function squared at noise 0 |
| Variance equals power function | for noise-free GP regression, posterior variance = Phi(0) - k_*^T*K**(-1)*k_* = P_(Phi,X)(x_*)**2 |
| Scalable GP: inducing points (Titsias VFE) | variational lower bound with m inducing points, cost O(n*m**2), bound trace term -(1/(2*sigma**2))*tr(K_nn - Q_nn), Q_nn = K_nm*K_mm**(-1)*K_mn |
| Kernel matrix conditioning | cond(K + lambda*I) <= (lambda_max + lambda)/lambda: regularization lambda bounds the condition number |
| **Random Features and Nystrom** | |
| Random Fourier features (Rahimi-Recht 2007) | for shift-invariant k(x - y) = integral p(w)*e**(i*w.(x-y)) dw, z(x) = sqrt(2/D)*cos(w.x + b) with w ~ p, b ~ U[0,2*pi]: E[z(x)^T*z(y)] = k(x - y) |
| RFF spectral densities | Gaussian k = e**(-\|\|x-y\|\|**2/(2*sigma**2)): w ~ N(0, sigma**(-2)*I); Laplace e**(-\|\|x-y\|\|_1/sigma): w_i ~ Cauchy(0, 1/sigma); Matern: w ~ multivariate Student t with 2*nu degrees of freedom |
| RFF uniform error bound | P[sup_(x,y in M) \|z(x)^T*z(y) - k(x,y)\| >= eps] <= 2**8*(sigma_p*diam(M)/eps)**2*e**(-D*eps**2/(4*(d+2))) with sigma_p**2 = E\|\|w\|\|**2 (Rahimi-Recht) |
| RFF approximation rate | D = O(eps**(-2)*log(1/eps)) features give uniform error eps, Monte Carlo rate 1/sqrt(D) |
| Orthogonal random features (Yu et al. 2016) | replace Gaussian w by rows of a scaled random orthogonal matrix to reduce the kernel approximation variance |
| Fastfood (Le-Sarlos-Smola 2013) | W = S*H*G*Pi*H*B (Hadamard H, diagonal B, G, S, permutation Pi): O(D log d) time, O(D) memory for D Gaussian features |
| Quasi-Monte Carlo features | low-discrepancy points for w improve the RFF rate to roughly O(log**d(D)/D) (Avron et al. 2016) |
| Nystrom approximation | K ~ K_(nm)*K_(mm)**(-1)*K_(mn) using m landmark columns: exact when m >= rank(K) and landmarks span the range (Williams-Seeger 2001) |
| Nystrom error | \|\|K - K_nys\|\|_2 <= \|\|K - K_k\|\|_2 + O(n/sqrt(m))*max_i K_ii for uniform sampling of m columns (Kumar-Mohri-Talwalkar) |
| Ridge leverage score sampling | l_i(lambda) = [K*(K + lambda*I)**(-1)]_(ii); sampling m = O(d_eff*log n) landmarks proportional to l_i gives (1 + eps)-spectral approximation of K + lambda*I (Alaoui-Mahoney 2015, Musco-Musco 2017) |
| Nystrom KRR (Rudi-Camoriano-Rosasco 2015) | m = O(sqrt(n)) landmarks (or O(d_eff log n)) retain minimax-optimal KRR learning rates at O(n*m**2) cost |
| Kernel conjugate gradient and preconditioning | solving (K + lambda*I)*alpha = y by CG with Nystrom or randomized pivoted Cholesky preconditioner (Avron-Clarkson-Woodruff, Diaz et al.) |
| Randomly pivoted Cholesky | pivot probabilities proportional to the current residual diagonal; yields near-optimal low-rank approximations in expectation with a number of pivots slightly above k/eps for a (1 + eps)-optimal rank-k trace error (Chen-Epperly-Tropp-Webber 2023) |

RBF Differentiation, Collocation and Application Rules:

| expression | result |
|---|---|
| **RBF Differentiation and PDE Methods** | |
| RBF-FD weights | for an operator L and stencil x_1..x_n solve [A, P; P^T, 0]*[w; mu] = [L phi(\|\|x - x_j\|\|)\|_(x = x_c); L p_k(x_c)] to get weights with L u(x_c) ~ sum_j w_j*u(x_j), exact for polynomials of degree < m (Tolstykh 2000, Wright-Fornberg 2006) |
| RBF-FD with polyharmonic splines | phi = r**(2*k+1) (or r**(2*k) log r) plus polynomials of degree m: eps-free, convergence order m (Flyer-Fornberg-Wright 2016); weights independent of a shape parameter |
| RBF-FD convergence | for stencil size n >= C*m**d and polynomial degree m the approximation order of L of order s is O(h**(m - s + 1)) |
| Kansa collocation (1990) | u(x) = sum_j c_j*phi(\|\|x - x_j\|\|), impose L u = f at interior and B u = g at boundary points: unsymmetric matrix, may be singular for some node sets (Hon-Schaback 2001) |
| Hermite (symmetric) collocation (Fasshauer 1997) | u = sum_(interior) c_j*L_y phi(x, y)\|_(y=x_j) + sum_(boundary) d_j*B_y phi(x,y)\|_(y=x_j): symmetric positive definite, convergence theory (Franke-Schaback) |
| Method of fundamental solutions | u = sum_j c_j*G(x - y_j) with sources y_j outside the domain: G the fundamental solution of the PDE (Laplace: log\|\|x\|\| in 2D, 1/\|\|x\|\| in 3D); exponential convergence for analytic data |
| Radial basis function integration | integral over a region of the RBF interpolant gives quadrature weights w = A**(-1)*b with b_j = integral phi(\|\|x - x_j\|\|) dx; exact for the span of phi and polynomials |
| Kernel quadrature worst-case error | e_wce(w,X)**2 = integral integral k dmu dmu - 2*sum_j w_j*integral k(x_j,x) dmu + sum_(i,j) w_i*w_j*k(x_i,x_j) = \|\|mu - sum w_j delta_(x_j)\|\|_(H*)**2 |
| Optimal kernel quadrature weights | w = K**(-1)*z with z_j = integral k(x_j,x) dmu(x); equals Bayesian quadrature posterior mean (O'Hagan 1991) |
| Bayesian quadrature variance | var = integral integral k dmu dmu - z^T*K**(-1)*z (equal to the squared worst-case error of the optimal weights) |
| RBF interpolation on the sphere | zonal kernel phi(\|\|x - y\|\|) restricted to S**(d-1) is positive definite iff the Gegenbauer coefficients a_k of phi(arccos t) are nonnegative (Schoenberg 1942): phi(t) = sum_k a_k*C_k^((d-2)/2)(t) |
| Schoenberg characterization on the sphere | continuous psi(cos theta) is positive definite on S**d (d >= 1) iff psi(t) = sum_k a_k*P_k^(d)(t) with a_k >= 0 and sum a_k < inf (Gegenbauer expansion); strictly PD iff a_k > 0 for infinitely many even and odd k (Chen-Menegatto-Sun 2003) |
| Sobolev kernels on the sphere | spherical kernels with a_k ~ k**(-2*tau) have native space H**tau(S**d), error O(h**(tau - d/2)) in sup norm |
| Spherical harmonic kernel | sum_(l<=L) (2*l+1)/(4*pi)*P_l(x.y) is the reproducing kernel of the harmonics of degree <= L on S**2 |
| Rotation-invariant kernels (Gaussian on sphere) | e**(-2*eps**2*(1 - x.y)) = e**(-eps**2*\|\|x - y\|\|**2) (chordal distance) is positive definite on all spheres with a_k > 0 |
| Interpolation of vector fields with matrix-valued RBF | divergence-free kernel Phi(x) = (-Delta*I + grad grad^T)*phi(x) (Narcowich-Ward 1994), curl-free kernel -grad grad^T phi(x): interpolants are exactly divergence-free or curl-free |
| Anisotropic RBF | phi(\|\|M*(x - y)\|\|) with matrix M of scales (ARD kernel in ML): positive definite if M is nonsingular |
| Greedy kernel algorithms (P-greedy, f-greedy, f/P-greedy) | P-greedy selects x_(n+1) = argmax P_n(x) (power function maximizer), data independent, and attains the optimal n-width decay rate up to constants for Sobolev kernels (De Marchi-Schaback-Wendland 2005, Santin-Haasdonk 2017) |
| Newton basis of the native space | orthogonal-in-N Newton functions v_k(x) = (k(x,x_k) - sum_(j<k) v_j(x_k)*v_j(x))/sqrt(P_(k-1)(x_k)**2): stable Newton-type basis (Muller-Schaback 2009) |
| Kolmogorov n-width of RKHS balls | for Sobolev kernel of smoothness tau the n-width of the unit ball in L2 is d_n ~ n**(-tau/d), matched by greedy kernel interpolation |
| Mercer eigenvalue decay for Sobolev kernels | lambda_n ~ n**(-2*tau/d) for kernels with native space H**tau(Omega), Omega in R**d bounded Lipschitz |
| Mercer eigenvalue decay for Gaussian | lambda_n ~ C*exp(-c*n**(1/d)) (exponential) |
| Covering and entropy numbers | e_n(H_k -> C(X)) ~ n**(-tau/d) for Sobolev kernels, ~ exp(-c*n**(1/d)) (superpolynomial) for Gaussian |
| Gaussian process Matern-1/2 as Ornstein-Uhlenbeck | covariance sigma**2*e**(-\|t - s\|/ell) is the stationary solution of the SDE dX = -X/ell*dt + sigma*sqrt(2/ell)*dW: state-space (Kalman) inference in O(n) (Hartikainen-Sarkka) |
| Matern-3/2 and 5/2 state-space form | Matern nu = p + 1/2 is the output of a linear time-invariant SDE of order p + 1: GP regression via Kalman smoother in O(n*(p+1)**3) |
| SPDE link to Matern (Whittle, Lindgren-Rue-Lindstrom 2011) | (kappa**2 - Delta)**(alpha/2)*u = white noise on R**d has Matern covariance with nu = alpha - d/2: Gaussian Markov random field approximation by finite elements |


==================== EXPONENTIAL SUMS ====================

Prony, Matrix Pencil, ESPRIT and Hankel Rules:

Exponential Sum Model: f(t) = sum_(j=1..M) c_j*e**(s_j*t), c_j, s_j in C; sampled at t = k*h gives f_k = sum_(j=1..M) c_j*z_j**k with nodes z_j = e**(s_j*h) and k = 0, 1, ..., N-1
Prony Method (1795): with P(z) = prod_(j=1..M) (z - z_j) = sum_(m=0..M) p_m*z**m (p_M = 1): sum_(m=0..M) p_m*f_(m+k) = 0 for every k >= 0, so p solves the Hankel system [f_(i+j)]_(i,j=0..M-1)*p = -[f_(M+i)] from 2M samples
Prony Step 2 (nodes): z_j = roots of P(z); s_j = log(z_j)/h (branch fixed by sampling condition \|Im s_j\|*h < pi)
Prony Step 3 (coefficients): the Vandermonde system sum_j c_j*z_j**k = f_k, k = 0..M-1 (or least squares over all N samples)
Prony Exact Recovery: M distinct nodes z_j and nonzero c_j are recovered exactly from 2M consecutive uniformly spaced samples (the Hankel matrix is then nonsingular)
Vandermonde Decomposition of Hankel Matrix: H = [f_(i+j)] = V*diag(c)*V^T with V_(kj) = z_j**k, so rank H = M (M distinct nodes, nonzero c_j, enough rows and columns)
Kronecker Theorem (1881): the Hankel matrix [f_(i+j)] has finite rank r iff the sequence satisfies a linear recurrence of order r iff sum f_k*z**k is a rational function of degree r; f_k = sum_j p_j(k)*z_j**k with polynomials p_j gives r = sum (deg p_j + 1)
Hankel Rank of Sequences: constant sequence has rank 1, k**d has rank d + 1, z**k has rank 1, cos(w*k) and sin(w*k) have rank 2
Prony-Pade Duality: sum_(k>=0) f_k*z**k = sum_(j=1..M) c_j/(1 - z_j*z), exact [M-1/M] Pade approximant whose denominator is prod_j (1 - z_j*z): the Prony polynomial is the reversed Pade denominator
Prony and Laplace Domain: sum_j c_j*e**(s_j*t) has Laplace transform sum_j c_j/(s - s_j) (Re s > max Re s_j): exponential sums are partial fractions, poles s_j = rational approximation poles
Generalized Hankel Pencil: with Y_0 = [f_(i+j)], Y_1 = [f_(i+j+1)] one has Y_0 = V*C*V^T and Y_1 = V*C*Z*V^T (Z = diag(z_j)), so the nodes are the generalized eigenvalues of (Y_1, Y_0): det(Y_1 - z*Y_0) = 0 at z = z_j
Matrix Pencil Method (Hua-Sarkar 1990): form the (N-L) x (L+1) Hankel matrix Y with rows [f_i, ..., f_(i+L)], pencil parameter M <= L <= N - M (L ~ N/3 minimizes noise sensitivity), truncate Y to rank M by SVD, let Y_a = Y without its last column and Y_b = Y without its first column; the nodes z_j are the nonzero eigenvalues of pinv(Y_a)*Y_b
Total Least Squares Prony (Kumaresan-Tufts, Rahman-Yu): solve the over-determined Hankel recurrence by TLS (rank-M truncated SVD of the rectangular Hankel matrix) for noisy data
ESPRIT (Roy-Kailath 1989): with Hankel matrix H = U*Sigma*W^H, signal subspace U_s (first M columns), U_s up (rows 2..) = U_s down (rows ..-1) * Psi; the eigenvalues of Psi = pinv(U_s down)*U_s up are the nodes z_j
ESPRIT Shift Invariance: since V up = V down * Z (V_(k+1,j) = z_j*V_(k,j)), span(U_s) = span(V) implies U_s up = U_s down * T**(-1)*Z*T for an invertible T
MUSIC (Schmidt 1986): pseudospectrum P(z) = 1/\|\|Q_n^H*a(z)\|\|**2 with noise subspace Q_n and steering vector a(z) = (1, z, ..., z**(L))^T, peaks at the nodes on the unit circle
Root-MUSIC: nodes = roots of the polynomial a(1/z)^T*Q_n*Q_n^H*a(z) closest to the unit circle (avoids grid search)
Pisarenko Harmonic Decomposition (1973): for a PSD Toeplitz covariance of M undamped complex exponentials with an (M+1) x (M+1) matrix, the eigenvector of the smallest eigenvalue gives a polynomial with the M nodes as roots
Caratheodory-Toeplitz Theorem: a PSD Toeplitz matrix T = [c_(j-k)] of rank r < n has the representation c_k = sum_(j=1..r) rho_j*e**(i*k*theta_j), rho_j > 0, with r distinct frequencies on the unit circle (Caratheodory 1911)
Caratheodory-Fejer Theorem: there is f analytic in the unit disc with sup\|f\| <= 1 and Taylor coefficients c_0..c_n iff the lower triangular Toeplitz matrix [c_(j-k)] has spectral norm <= 1; if the norm is exactly 1 the solution is unique and is a Blaschke product of degree <= n
Cadzow Denoising: alternate projection onto rank-M matrices (truncated SVD) and onto Hankel structure (anti-diagonal averaging) until convergence (Cadzow 1988)
Variable Projection (Golub-Pereyra): for min over (c,s) \|\|y - Phi(s)*c\|\|, eliminate linear c = Phi(s)^+*y and minimize the reduced functional over the nonlinear exponents s only
Steiglitz-McBride: iterative prefiltering linearization of the output-error rational fit equivalent to fitting exponential sums
Approximate Prony Method (Potts-Tasche): Prony with oversampling and a noise-robust SVD-based Hankel factorization for exponential sums with arbitrary (also clustered) nodes
Generalized Prony in Other Bases (Peter-Plonka): reconstruction of sparse expansions in eigenfunctions of linear operators (Chebyshev, Hermite, spherical harmonics) via operator eigenvalue equations
Ben-Or-Tiwari Sparse Polynomial Interpolation: a t-term polynomial in d variables is recovered from 2*t evaluations at points (p_1**k, ..., p_d**k) (p_i distinct primes or generic), k = 0..2t-1, via Prony on monomial values
Vandermonde Conditioning (Moitra 2015): for nodes e**(2*pi*i*t_j) with minimal wrap-around separation Delta and K >= 1/Delta + 1 rows, sigma_max(V)**2 <= K - 1 + 1/Delta and sigma_min(V)**2 >= K - 1 - 1/Delta
Real Node Vandermonde Instability: for real nodes in [0,1] the Vandermonde and Hankel matrices have condition number growing exponentially in M, so Prony is practical only for small M or with high precision
Hankel Matrix of Moments: f_k = sum_j w_j*x_j**k = moments of a discrete measure with positive weights gives a positive definite Hankel matrix; nodes are Gauss quadrature nodes, found as eigenvalues of the Jacobi matrix (Golub-Welsch)
Singular Spectrum Analysis (SSA): trajectory (Hankel) matrix of a time series has rank 1 per real exponential and rank 2 per damped or undamped sinusoid, separating signal subspace from noise by SVD
Total Variation Spike Recovery (Candes-Fernandez-Granda 2014): minimizing the total variation norm of a measure subject to the data of its first f_c Fourier coefficients recovers a spike train exactly if the minimum separation is at least 2/f_c (improved to about 1.26/f_c by Fernandez-Granda 2016)
Finite Rate of Innovation (Vetterli-Marziliano-Blu 2002): a stream of K Diracs sum_k c_k*delta(t - t_k) is determined by 2K consecutive Fourier coefficients through an annihilating filter of order K (Prony)

Exponential Sum Approximations of Kernels and Functions:

| function and range | exponential sum, error, number of terms |
|---|---|
| **Laplace Transform Quadrature** | |
| r**(-alpha), Laplace representation | r**(-alpha) = (1/Gamma(alpha))*integral_0^inf t**(alpha-1)*e**(-r*t) dt = (1/Gamma(alpha))*integral_R e**(alpha*x)*e**(-r*e**x) dx (r > 0, alpha > 0) |
| r**(-alpha), trapezoid on x = log t | r**(-alpha) ~ (h/Gamma(alpha))*sum_k e**(alpha*x_k)*e**(-r*e**(x_k)), x_k = k*h: terms e**(-r*t_k) with t_k = e**(k*h): error ~ C*e**(-pi**2/h) (integrand analytic in the strip \|Im x\| < pi/2) |
| 1/r exponential sum | 1/r = integral_R e**(x)*e**(-r*e**x) dx ~ h*sum_k e**(x_k)*e**(-r*e**(x_k)) (alpha = 1, error ~ e**(-pi**2/h)), r in [1,R] needs ~ (log R + log(1/eps))/h terms |
| Number of terms for [1,R] | M = O(log(R)*log(1/eps)) terms suffice for relative accuracy eps (h ~ pi**2/log(1/eps), range of x of length log R + log(1/eps)) |
| Braess-Hackbusch best approximation | the best approximation of 1/x on [1,R] by n exponentials has error decaying like exp(-c*n/log R) (Braess-Hackbusch 2005), with a better constant than the trapezoid rule |
| Minimax Laplace quadrature (Takatsuka-Ten-no) | 1/x ~ sum_(m=1..n) w_m*e**(-a_m*x) on [1,R] with weights fitted by Remez algorithm; used for MP2 energy denominators 1/(e_a + e_b - e_i - e_j) |
| **Gaussian Sums** | |
| r**(-alpha) as Gaussian sum | r**(-alpha) = (2/Gamma(alpha/2))*integral_0^inf s**(alpha-1)*e**(-r**2*s**2) ds = (2/Gamma(alpha/2))*integral_R e**(alpha*x)*e**(-r**2*e**(2*x)) dx |
| Trapezoid on Gaussian representation | r**(-alpha) ~ (2*h/Gamma(alpha/2))*sum_k e**(alpha*x_k)*e**(-r**2*e**(2*x_k)): error ~ e**(-pi**2/(2*h)) (strip \|Im x\| < pi/4) |
| Coulomb kernel 1/r in R**3 | 1/r = (2/sqrt(pi))*integral_0^inf e**(-r**2*s**2) ds: sum of Gaussians with O(log(R/delta)*log(1/eps)) terms on delta <= r <= R (Beylkin-Mohlenkamp, Hackbusch) |
| Separated representation of 1/r | each Gaussian factorizes over coordinates e**(-(x**2+y**2+z**2)*s**2): the 3D operator becomes a sum of tensor products, enabling fast Poisson and Hartree solvers |
| Ewald-type splitting | 1/r = erf(a*r)/r + erfc(a*r)/r with erf(a*r)/r = (2/sqrt(pi))*integral_0^a e**(-r**2*s**2) ds smooth Gaussian part |
| Yukawa kernel | e**(-kappa*r)/r = (2/sqrt(pi))*integral_0^inf e**(-r**2*s**2 - kappa**2/(4*s**2)) ds: Gaussian-sum representation (screened Coulomb) |
| 1/(1+r**2) as Gaussian mixture | 1/(1 + r**2) = integral_0^inf e**(-t)*e**(-t*r**2) dt: a Gaussian-in-r mixture with exponential weights, trapezoid rule on x = log t |
| Plane wave expansion of 1/r (Cheng-Greengard-Rokhlin) | 1/sqrt(rho**2 + z**2) = integral_0^inf e**(-lambda*z)*J_0(lambda*rho) dlambda (z > 0): discretized by generalized Gaussian quadrature with O(log(1/eps)) nodes for diagonal FMM translations |
| Sum-of-exponentials for Caputo derivative (Jiang-Zhang-Zhang-Zhang 2017) | t**(-1-alpha) on [dt, T] ~ sum_(k=1..M) w_k*e**(-s_k*t) with M = O(log(1/eps)*log(T/dt)) up to lower-order terms: turns the O(N**2) history sum into an O(N*M) recursion |
| Kernel of Mittag-Leffler type | E_alpha(-t**alpha) (0 < alpha < 1) = integral_0^inf e**(-r*t)*K(r) dr with K(r) = (1/pi)*r**(alpha-1)*sin(alpha*pi)/(r**(2*alpha) + 2*r**alpha*cos(alpha*pi) + 1) (completely monotone): exponential sum by quadrature in r |
| Stretched exponential | e**(-t**beta) (0 < beta < 1) is completely monotone: positive-weight exponential sum by quadrature of its Bernstein-Laplace representation |
| Completely monotone functions | f is completely monotone on (0,inf) iff f(t) = integral_0^inf e**(-s*t) dmu(s) with mu >= 0 (Bernstein theorem): exponential sums with positive weights and negative exponents arise from quadrature of this integral |
| **Beylkin-Monzon Method** | |
| Hankel matrix for exponential sums | for f on [0,1] sampled at x_k = k/(2N) form H_(jl) = f(x_(j+l)), 0 <= j,l <= N; M = number of singular values larger than eps (the eps-rank) |
| Con-eigenvalue problem | H*u = sigma*conj(u) with sigma >= 0 singular value (Takagi factorization of the complex symmetric Hankel matrix); roots of the polynomial sum u_k*z**k give the nodes |
| Beylkin-Monzon theorem | the eps-rank M of the Hankel matrix gives an M-term exponential sum sum_m w_m*e**(t_m*x) with uniform error O(eps) and complex exponents t_m (Beylkin-Monzon 2005) |
| Singular value decay of Hankel matrices | for f(x) = integral e**(-s*x) dmu(s) with mu supported on [a,b], the Hankel singular values decay geometrically, the eps-rank is O(log(b/a)*log(1/eps)) |
| AAK for exponential sums | the best approximation of f on [0,inf) by n exponential terms (Hankel norm, complex exponents with Re < 0) has error sigma_(n+1) of the Hankel operator with kernel f(x + y) (Glover/AAK) |
| Hankel operator with kernel f(x+y) | Gamma_f g(x) = integral_0^inf f(x+y)*g(y) dy on L2(0,inf), rank n iff f is an exponential polynomial of total multiplicity n |
| Exponential fitting and rational fitting equivalence | exponential sums of the sampled function correspond to rational functions of z (z-transform) with poles z_j: sample-domain fit = Pade/Pade-type rational fit |
| Laplace inversion by exponential sums | f(t) = (1/(2*pi*i)) integral F(s)*e**(s*t) ds ~ sum_j w_j*F(s_j)*e**(s_j*t) with nodes on Talbot or hyperbola contours (Weideman-Trefethen 2007): exponential rate e**(-c*N) |
| Hilbert matrix | 1/(i + j + 1) = integral_0^1 x**(i+j) dx is the Hankel moment matrix of Lebesgue measure on [0,1]; its singular values decay exponentially (Beckermann-Townsend: sigma_(1+2k) <= Z_k*sigma_1) |


==================== SINC AND DOUBLE EXPONENTIAL APPROXIMATION ====================

Sampling Theorem and Cardinal Series Rules:

Sinc Function: sinc(x) = sin(pi*x)/(pi*x), sinc(0) = 1, zeros at nonzero integers, integral sinc(x) dx = 1, Fourier transform = indicator of [-1/2,1/2] (cycles per unit)
Sinc Orthonormality: integral sinc(x - j)*sinc(x - k) dx = delta_(jk): {sinc(x - k)} is an orthonormal basis of the Paley-Wiener space PW_pi = {f in L2 : Fourier support in [-pi,pi]}
Sinc Partition of Unity: sum_(k in Z) sinc(x - k) = 1 and sum_(k in Z) sinc(x - k)**2 = 1 for all real x (conditionally convergent first sum)
Euler Sine Product: sinc(x) = prod_(n=1..inf) (1 - x**2/n**2) (Euler 1735), the cardinal function as a limit of Lagrange basis polynomials on integer nodes
Whittaker-Shannon-Kotelnikov Theorem: f in PW_(pi/T) (Fourier transform supported in \|w\| <= pi/T) implies f(t) = sum_(n in Z) f(n*T)*sinc((t - n*T)/T) with convergence in L2 and uniformly
Nyquist Rate: a signal band-limited to \|w\| <= W (rad/s) is determined by uniform samples at spacing T = pi/W (rate W/pi samples/s, twice the highest frequency W/(2*pi) Hz)
Poisson Summation Sampling Relation: T*sum_n f(n*T)*e**(-i*w*n*T) = sum_k F(w + 2*pi*k/T): the spectrum of the sampled signal is the periodization of F (aliasing)
Aliasing Error Bound (Brown 1967): for f(t) = (1/(2*pi))*integral F(w)*e**(i*w*t) dw with F in L1, \|f(t) - sum_n f(n*T)*sinc((t - n*T)/T)\| <= (1/pi)*integral_(\|w\| > pi/T) \|F(w)\| dw
Sinc Interpolation Reproducing Property: PW_pi has reproducing kernel sinc(x - y), f(x) = integral f(y)*sinc(x - y) dy for f in PW_pi (sampling = inner products)
Oversampling Kernel: if f is band-limited to \|w\| <= pi*(1 - delta)/T the interpolation kernel sinc can be replaced by any g with g_hat = 1 on \|w\| <= pi*(1-delta)/T and supported in \|w\| <= pi*(1+delta)/T, giving decay like \|t\|**(-m) for smoother g_hat
Gaussian Regularized Shannon Formula (Qian et al.): f(t) ~ sum_(\|n\| <= m) f(n*T)*sinc((t - n*T)/T)*e**(-(t - n*T)**2/(2*r**2)) with the Gaussian width r chosen proportional to sqrt(m): truncation error O(sqrt(m)*e**(-(pi - w_max*T)*m/2)) for bandlimit w_max < pi/T (exponential in m)
Derivative Sampling (Fogel, Jagerman-Fogel): f in PW_(pi/T) satisfies f(t) = sum_n [f(2*n*T) + (t - 2*n*T)*f'(2*n*T)]*sinc((t - 2*n*T)/(2*T))**2, using half the sampling rate for f and f'
Papoulis Generalized Sampling: a signal band-limited to [-pi/T, pi/T] is recovered from samples at rate 1/(m*T) of m filtered versions (g_1*f, ..., g_m*f) if the matrix [G_j(w + 2*pi*k/(m*T))] is invertible
Bunched/Nonuniform Sampling (Kadec 1/4 theorem): if \|lambda_n - n\| <= L < 1/4 then {e**(i*lambda_n*t)} is a Riesz basis of L2(-pi,pi) and f in PW_pi is recoverable from f(lambda_n) stably
Landau-Beurling Density Theorem: a set Lambda is a stable sampling set for PW_pi only if its lower Beurling density D**-(Lambda) >= 1, and sufficient when D**-(Lambda) > 1 (Landau 1967, Beurling)
Valiron-Tschakaloff Interpolation: f(t) = sum_n f(t_n)*G(t)/(G'(t_n)*(t - t_n)) for f in PW with G the generating function (sine-type) of the sampling points t_n
Bernstein Inequality: if f is entire of exponential type sigma and bounded on R, then \|\|f'\|\|_inf <= sigma*\|\|f\|\|_inf
Plancherel-Polya Inequality: for f in PW_sigma and any delta-separated sequence x_n, sum_n \|f(x_n)\|**p <= C_(delta,sigma)*integral \|f\|**p dx, 1 <= p < inf
Hexagonal Sampling Efficiency (Petersen-Middleton 1962): isotropically band-limited 2D signals need only sqrt(3)/2 = 0.866 as many samples on the hexagonal lattice as on the rectangular lattice (13.4 percent fewer)
Cardinal Series Lebesgue Constant: the truncated cardinal operator with N terms per side has Lebesgue constant ~ (2/pi)*log N (like Fourier partial sums), so truncation is sensitive to noise
Cardinal Series Truncation: for band-limited f with \|f(t)\| <= A/\|t\|**delta, the truncation error of the cardinal series with \|n\| <= N is O(N**(-delta)) away from the truncation window, so slow decay needs oversampling kernels
Sinc Interpolation of Non-band-limited Functions: the error of the sinc series for f not band-limited has the aliasing part (from spectrum beyond pi/T) plus the truncation part, which decays only algebraically unless f decays quickly
Hilbert Transform of Sinc: H[sinc](x) = (1 - cos(pi*x))/(pi*x), so H[sum f_k sinc(. - k)](x) = sum f_k*(1 - cos(pi*(x - k)))/(pi*(x - k)) for the Hilbert transform on PW_pi (Stenger)
Cardinal Series on a Finite Interval: for f smooth on [a,b], mapping through phi(z) = log((z - a)/(b - z)) turns [a,b] into R so that the sinc basis S(k,h)(phi(x)) approximates f exponentially if f has algebraic endpoint behaviour

Sinc Approximation Table (Stenger):

| expression | result |
|---|---|
| **Sinc Basis and Approximation on the Line** | |
| Sinc basis functions | S(k,h)(x) = sinc((x - k*h)/h), k in Z, S(k,h)(j*h) = delta_(jk); cardinal expansion C(f,h)(x) = sum_k f(k*h)*S(k,h)(x) |
| Strip class | H**1(D_d), D_d = {z : \|Im z\| < d}: f analytic in D_d with N(f,d) = integral (\|f(x + i*d)\| + \|f(x - i*d)\|) dx < inf and boundary integrals uniformly bounded for \|y\| < d |
| Sinc approximation error (Stenger) | \|\|f - C(f,h)\|\|_inf <= N(f,d)/(2*pi*d*sinh(pi*d/h)) for f in H**1(D_d) (exponentially small like e**(-pi*d/h)) |
| Sinc approximation with truncation | for \|f(x)\| <= c*e**(-alpha*\|x\|) on R: truncate to \|k\| <= N with h = sqrt(pi*d/(alpha*N)): error O(e**(-sqrt(pi*d*alpha*N))) |
| Sinc approximation of Gaussian | f(x) = e**(-x**2) is entire; optimizing d in N(f,d)/(2*pi*d*sinh(pi*d/h)) with N(f,d) = 2*sqrt(pi)*e**(d**2) shows super-exponential decay in 1/h (checked: sup error 2.7e-2, 1.6e-3, 8.9e-6 for h = 1, 0.7, 0.5, all below the bound) |
| Sinc approximation of 1/(1+x**2) | strip width d = 1, error ~ e**(-pi/h) (sup norm), the poles +-i set the rate |
| Sinc approximation of sech(x) | poles at i*pi*(k + 1/2), d = pi/2: error ~ e**(-pi**2/(2*h)) |
| **Sinc Differentiation and Integration Matrices** | |
| Sinc differentiation matrix, first order | delta^(1)_(jk) = (1/h)*(-1)**(j-k)/(j - k) for j != k and 0 for j = k (skew-symmetric Toeplitz): d/dx S(k,h)(x) at x = j*h |
| Sinc second derivative matrix | delta^(2)_(jk) = -(2/h**2)*(-1)**(j-k)/(j - k)**2 for j != k and -pi**2/(3*h**2) for j = k (symmetric Toeplitz) |
| Sinc integration matrix | delta^(-1)_(jk) = integral_(-inf)^(j*h) S(k,h)(x) dx / h = 1/2 + Si(pi*(j - k))/pi, Si the sine integral (lower triangular-dominant Toeplitz) |
| Sinc differentiation through a map | d/dx f(x_j) ~ phi'(x_j)*sum_k f(x_k)*D_(jk) with D_(jk) = (-1)**(j-k)/(h*(j - k)) for j != k and D_jj = 0 (x_k = phi**(-1)(k*h)) |
| Sinc second-derivative spectrum | on the infinite grid delta^(2) is a Toeplitz operator with symbol -w**2 for \|w\| <= pi/h (the spectral derivative), so eigenvalues of the N-point matrix lie in (-pi**2/h**2, 0) |
| Sinc-Galerkin / sinc-collocation | for BVPs on an interval map x -> t = phi(x) and use S(k,h)(phi(x)) with inner products or point evaluations: exponential convergence O(e**(-c*sqrt(N))) for singular endpoints (Lund-Bowers, Stenger) |
| **Sinc on Intervals and Conformal Maps** | |
| Conformal map (finite interval) | phi(z) = log((z - a)/(b - z)), nodes z_k = (a + b*e**(k*h))/(1 + e**(k*h)), D = {z : \|arg((z-a)/(b-z))\| < d} lens-shaped region |
| Conformal map (half line) | phi(z) = log(z) (nodes z_k = e**(k*h)); with \|arg z\| < d; or phi(z) = log(sinh(z)) for better decay at infinity (nodes arcsinh(e**(k*h))) |
| Conformal map (whole line) | phi(z) = z (D = strip) or phi(z) = sinh**(-1)(z) = log(z + sqrt(1 + z**2)) (nodes sinh(k*h)) for algebraic decay |
| Conformal map (arc) | for an arc Gamma from a to b use phi(z) = log((z - a)/(b - z)) on the arc: nodes z_k = phi**(-1)(k*h) lie on Gamma and the sinc basis is S(k,h)(phi(z)) |
| Stenger approximation theorem | f in H**1(D), \|f(z)\| <= c*\|rho(z)\|**alpha near a and <= c*\|rho(z)\|**beta near b (rho = e**phi): \|\|f - sum_(k=-M..N) f(z_k)*S(k,h)(phi)\|\|_inf <= C*M**(1/2)*e**(-sqrt(pi*d*alpha*M)) with h = sqrt(pi*d/(alpha*M)), N = floor(alpha*M/beta) + 1 |
| Sinc approximation of x**(-1/2) type endpoint | f(x) = x**alpha on [0,1] (any alpha > -1 non-integer) is approximated at the exponential rate e**(-c*sqrt(N)) by SE-sinc (algebraic endpoint behaviour is allowed, unlike Chebyshev) |
| Sinc indefinite integration | integral_a^x f(t) dt ~ h*sum_k f(z_k)/phi'(z_k)*[1/2 + Si(pi*(j - k))/pi] at x = z_j, exponential convergence for f/phi' in H**1 |
| Sinc convolution (Stenger) | integral_0^x f(x - t)*g(t) dt computed via the Laplace transform F(s) of the kernel: sum of F(matrix) applied to g, error e**(-c*sqrt(N)), used for boundary integral equations |
| Sinc inverse Laplace transform | f(t) = (1/(2*pi*i)) integral F(s)*e**(s*t) ds approximated by sinc-based quadratures on a Bromwich-type contour (Stenger 1993) |
| Sinc quadrature on the line | integral_R f(x) dx ~ h*sum_k f(k*h), error \|E\| <= 2*N(f,d)/(e**(2*pi*d/h) - 1) (trapezoid, f in H**1(D_d) with \|\|f\|\|_(L1 on lines)): exponential, valid for functions decaying at infinity |
| Trapezoid rule bound (Trefethen-Weideman) | f analytic in \|Im z\| < a with integral \|f(x + i*s)\| dx <= M for all \|s\| < a: \|h*sum_k f(k*h) - integral f\| <= 2*M/(e**(2*pi*a/h) - 1) |
| Trapezoid exact error (Poisson) | h*sum_k f(k*h) - integral f = 2*sum_(m>=1) Re F(2*pi*m/h) with F(w) = integral f(x)*e**(-i*w*x) dx (aliasing of the spectrum) |
| Gaussian trapezoid | h*sum_k e**(-(k*h)**2) = sqrt(pi)*sum_(m in Z) e**(-pi**2*m**2/h**2): error ~ 2*sqrt(pi)*e**(-pi**2/h**2) |
| **Sinc for Fourier-Type Problems** | |
| Sinc approximation of the Hilbert transform | H f(x) = (1/pi) PV integral f(t)/(x - t) dt ~ sum_k f(kh)*(1 - cos(pi*(x - kh)/h))/(pi*(x - kh)/h) on PW |
| Sinc-Fourier method for PDE | spectral method with the cardinal basis: derivatives by the Toeplitz matrices delta^(1), delta^(2), exponential convergence for solutions analytic in a strip |
| Trigonometric analog of the cardinal series | for N odd and nodes x_k = 2*pi*k/N: f(x) ~ sum_k f(x_k)*sin(N*(x - x_k)/2)/(N*sin((x - x_k)/2)) (Dirichlet kernel), the periodic counterpart of the sinc series |
| Sinc-Nystrom for integral equations | u(x) - integral K(x,t)*u(t) dt = g(x): quadrature + collocation at sinc nodes, exponential convergence for analytic kernels with endpoint singularities |
| Sinc approximation of the Fourier transform | F(w) ~ h*sum_k f(k*h)*e**(-i*w*k*h): spectrum of the sampled function, valid with periodic aliasing |
| Whittaker cardinal function via Lagrange | C(f,h) is the limit of Lagrange interpolation on 2N+1 equispaced nodes as N -> inf when f has suitable growth (cardinal interpolation, Whittaker 1915) |

Double Exponential Transformations and Quadrature:

| rule | formula, convergence, domain |
|---|---|
| **DE Quadrature Rules (Takahasi-Mori 1974)** | |
| Tanh-sinh (DE) | integral_(-1)^1 f(x) dx ~ h*sum_k f(x_k)*w_k, x_k = tanh((pi/2)*sinh(k*h)), w_k = (pi/2)*cosh(k*h)/cosh**2((pi/2)*sinh(k*h)) |
| Tanh-sinh endpoint distance | 1 - x_k ~ 2*e**(-pi*sinh(k*h)), w_k ~ 2*pi*cosh(k*h)*e**(-pi*sinh(k*h)): double exponential decay in k, abscissas cluster doubly exponentially at the endpoints |
| Tanh-sinh convergence | error O(e**(-c*N/log N)) for f analytic in the interior and arbitrary integrable endpoint singularities (algebraic or logarithmic), N = number of points; digits roughly double when h is halved |
| Tanh-sinh general interval | integral_a^b f(x) dx = ((b - a)/2)*integral_(-1)^1 f(((b - a)*u + b + a)/2) du; use 1 - x_k = 2/(1 + e**(pi*sinh(k*h))) near endpoints to avoid cancellation |
| Exp-sinh (DE for half line) | integral_0^inf f(x) dx ~ h*sum_k f(x_k)*w_k, x_k = exp((pi/2)*sinh(k*h)), w_k = (pi/2)*cosh(k*h)*exp((pi/2)*sinh(k*h)): for f algebraically decaying at infinity |
| Exp-exp (DE for half line, exponential decay) | x = exp(t - e**(-t)), dx/dt = (1 + e**(-t))*exp(t - e**(-t)): for f(x) ~ e**(-x) at infinity |
| Sinh-sinh (DE for the real line) | integral_(-inf)^inf f(x) dx ~ h*sum_k f(x_k)*w_k, x_k = sinh((pi/2)*sinh(k*h)), w_k = (pi/2)*cosh(k*h)*cosh((pi/2)*sinh(k*h)) |
| Exp-sinh vs sinh-sinh convergence | error O(e**(-c*N/log N)) for f analytic in a sector (exp-sinh) or strip (sinh-sinh) with algebraic decay |
| Ooura-Mori DE for Fourier integrals | for integral_0^inf f(x)*sin(w*x) dx a DE-type variable transformation makes the nodes approach the zeros of sin(w*x) and the integrand decay double exponentially (Ooura-Mori 1991, 1999) |
| Optimality of DE (Sugihara 1997) | the double exponential rate exp(-c*N/log N) is optimal among variable-transformation (trapezoid/sinc) formulas for the standard classes of functions analytic in a strip with endpoint singularities (Sugihara, functional analysis approach) |
| SE vs DE | single exponential transformation x = 1/(1 + e**(-t)) gives error e**(-c*sqrt(N)) and the double exponential transformation gives e**(-c*N/log N): the DE exponent grows nearly linearly in the number of nodes |
| DE-Sinc approximation (Tanaka-Sugihara-Murota-Mori 2009) | sinc approximation after DE variable transformation x = psi(t): f(x) ~ sum_(k=-M..N) f(psi(k*h))*S(k,h)(psi**(-1)(x)), error O(e**(-c*N/log N)) |
| DE-Sinc differentiation | differentiating the DE-Sinc interpolant uses the sinc differentiation matrices scaled by 1/psi'(t_k), retaining the e**(-c*N/log N) accuracy |
| DE-Sinc collocation | sinc collocation with a double exponential map accelerates the rate from e**(-c*sqrt(N)) to e**(-c*N/log N) for BVPs with endpoint singularities |
| Tanh-sinh vs Gauss-Legendre | Gauss-Legendre is exponentially accurate only for functions analytic near [-1,1]; tanh-sinh keeps exponential accuracy for endpoint singularities such as 1/sqrt(1-x**2) (checked: absolute error 2e-3 at h = 1 and 2e-8 at h = 1/2 for integral dx/sqrt(1-x**2) = pi, the latter limited by cancellation in 1 - x_k) |
| DE rule truncation | weights w_k fall below eps once \|t\| >= t_max with t_max ~ asinh((1/pi)*ln(1/eps)) (up to log log corrections) for tanh-sinh, so about 2*t_max/h + 1 nodes are needed |
| Tanh-sinh nested levels | halving h reuses all previous nodes: level m has spacing h = 2**(-m), error evaluated by successive differences (Bailey) |
| Arbitrary precision DE (Bailey) | tanh-sinh quadrature achieves hundreds to thousands of digits with O(precision) nodes and is the standard for experimental mathematics |
| DE rule for singularities inside the interval | split at singularities or use sinh-sinh/exp-sinh pieces; singular points in the interior reduce to endpoint singularities of subintervals |
| DE transformation general form | x = phi(t) with phi'(t) decaying as exp(-c*e**(\|t\|)): tanh((pi/2) sinh t) on (-1,1), exp((pi/2) sinh t) on (0,inf), sinh((pi/2) sinh t) on R |
| Sinc methods for Sturm-Liouville eigenvalues | eigenvalue problem -u'' + q u = lambda u discretized by sinc matrices, exponential eigenvalue accuracy for analytic q (Eggert-Jarratt-Lund 1987) |


==================== SPLINES AND PIECEWISE FORMS ====================

B-Spline and Spline Space Rules:

Spline Space: S_(k,t) = piecewise polynomials of degree <= k on the knot intervals of t = (t_0 <= t_1 <= ...) that are C**(k-m_i) at a knot t_i of multiplicity m_i (C**(k-1) at simple knots); with knot multiplicities m_i <= k+1 the dimension is (number of knots) - k - 1
Cox-de Boor Recurrence: N_(i,0)(t) = 1 for t_i <= t < t_(i+1) and 0 otherwise; N_(i,k)(t) = (t - t_i)/(t_(i+k) - t_i)*N_(i,k-1)(t) + (t_(i+k+1) - t)/(t_(i+k+1) - t_(i+1))*N_(i+1,k-1)(t) (0/0 = 0), degree k, order k+1
B-Spline Properties: N_(i,k) >= 0, support [t_i, t_(i+k+1)], at most k+1 nonzero on any knot span, sum_i N_(i,k)(t) = 1 on [t_k, t_(n+1)] (partition of unity), C**(k - m) smooth at a knot of multiplicity m
Curry-Schoenberg Theorem: B-splines N_(i,k) form a basis of S_(k,t) (locally linearly independent) and are the unique splines of minimal support; B-splines normalized to unit integral M_(i,k) = (k+1)*N_(i,k)/(t_(i+k+1) - t_i)
Integral of a B-Spline: integral N_(i,k)(x) dx = (t_(i+k+1) - t_i)/(k+1)
B-Spline as Divided Difference: M_(i,k)(x) = (k+1)*[t_i, ..., t_(i+k+1)] (. - x)_+**k (Curry-Schoenberg definition), and the Peano representation [t_i, ..., t_(i+k+1)] f = (1/(k+1)!) * integral M_(i,k)(x)*f**(k+1)(x) dx
B-Spline Derivative: N'_(i,k)(t) = k*(N_(i,k-1)(t)/(t_(i+k) - t_i) - N_(i+1,k-1)(t)/(t_(i+k+1) - t_(i+1)))
B-Spline Curve Derivative: for C(t) = sum_i P_i*N_(i,k)(t), C'(t) = sum_i k*(P_(i+1) - P_i)/(t_(i+k+1) - t_(i+1))*N_(i+1,k-1)(t) (hodograph is a degree k-1 B-spline)
B-Spline Integral: with the knot vector extended by a repeated first knot t_0, integral_(t_0)^x sum_i c_i*N_(i,k)(t) dt = sum_j (sum_(i<=j) c_i*(t_(i+k+1) - t_i)/(k+1))*N_(j+1,k+1)(x): the antiderivative is a degree k+1 B-spline with cumulative coefficients
Marsden Identity: (x - t)**k = sum_i prod_(j=1..k) (t_(i+j) - t) * N_(i,k)(x) on the interior knot span (polynomial reproduction via dual functionals)
Greville Abscissae: xi_i = (t_(i+1) + ... + t_(i+k))/k and sum_i xi_i*N_(i,k)(x) = x: linear functions are reproduced with the control polygon vertices (xi_i, f(xi_i))
Schoenberg-Whitney Theorem: the collocation matrix [N_(j,k)(tau_i)] is nonsingular iff N_(i,k)(tau_i) != 0 for all i, i.e. t_i < tau_i < t_(i+k+1) (up to endpoint conventions)
Total Positivity (Karlin, de Boor): the B-spline collocation matrix is totally nonnegative; hence the variation-diminishing property: number of sign changes of sum c_i*N_i is at most that of the coefficient sequence, and the curve lies in the convex hull of the control polygon
de Boor Algorithm: for t in [t_l, t_(l+1)), d_i^0 = P_i and d_i^r = (1 - alpha_i^r)*d_(i-1)^(r-1) + alpha_i^r*d_i^(r-1), alpha_i^r = (t - t_i)/(t_(i+k+1-r) - t_i), r = 1..k, C(t) = d_l^k: O(k**2) per point, stable
Knot Insertion (Boehm): inserting a knot t~ in [t_l, t_(l+1)) gives new control points Q_i = alpha_i*P_i + (1 - alpha_i)*P_(i-1) with alpha_i = 1 for i <= l-k, (t~ - t_i)/(t_(i+k) - t_i) for l-k+1 <= i <= l and 0 for i >= l+1, same curve
Oslo Algorithm (Cohen-Lyche-Riesenfeld): inserts a set of knots at once via discrete B-splines alpha_(i,k)(j), same curve, used for refinement and conversion to Bezier form
Blossoming (Ramshaw, de Casteljau): the polar form f(u_1, ..., u_k) of a degree k polynomial piece is symmetric, multiaffine with f(t, ..., t) = F(t); B-spline control points are P_i = f(t_(i+1), ..., t_(i+k))
Spline Approximation Order (de Boor, Jackson): dist(f, S_(k,t))_inf <= C_k*h**j*\|\|D**j f\|\|_inf for j <= k+1, h = max knot spacing, no restriction on knot ratios
de Boor's Conjecture (Shadrin 2001): the L2-projector onto S_(k,t) has L-infinity norm bounded independently of the knot sequence (c_k depends only on the degree)
B-Spline Basis Condition (de Boor 1976, Scherer-Shadrin 1999): the L_p-normalized B-spline basis is stable with a condition number independent of the knot sequence and growing at most exponentially in the degree (about 2**k for p = inf)
Hermite Interpolation by Splines: C**1 piecewise cubics (double knots) interpolate f and f' at the knots with error O(h**4), local construction
Truncated Power Basis: S_(k,t) is spanned by 1, x, ..., x**k, (x - t_i)_+**k (simple interior knots); ill-conditioned compared with B-splines
Uniform B-Spline Closed Form: B_n(x) = (1/(n-1)!) sum_(k=0..n) (-1)**k*C(n,k)*(x - k)_+**(n-1) (order n, degree n-1, support [0,n], integer knots)
Cardinal B-Spline Convolution: B_n = B_(n-1) * B_1 with B_1 = indicator of [0,1); hence B_n = n-fold convolution of the box function, Fourier transform ((1 - e**(-i*w))/(i*w))**n
Cardinal B-Spline Derivative: B_n'(x) = B_(n-1)(x) - B_(n-1)(x - 1) and integral B_n = 1, sum_k B_n(x - k) = 1
Cardinal B-Spline Two-Scale Relation: B_n(x) = 2**(1-n)*sum_(k=0..n) C(n,k)*B_n(2x - k): B-splines are refinable with mask the binomial coefficients, generating wavelets and subdivision
Cardinal B-Spline Central Limit: B_n has mean n/2 and variance n/12; after centering and scaling by sqrt(12/n) it converges to the standard Gaussian as n -> inf
Euler-Frobenius Polynomial: Pi_n(z) = sum_(j=0..n-2) B_n(j+1)*z**j (integer samples of the order-n B-spline) has real, negative, simple roots occurring in reciprocal pairs (Schoenberg); for the cubic case Pi_4(z) = (1 + 4*z + z**2)/6
Cardinal Spline Interpolation (Schoenberg): for odd degree n and every bounded data sequence y there is a unique bounded cardinal spline s = sum_k c_k*B_(n+1)(x - k + (n+1)/2) interpolating y at the integers (c obtained by convolution with the inverse of the sample sequence), and the fundamental cardinal spline decays like \|lambda\|**\|x\| with lambda the root of Pi_(n+1) of smallest modulus
Cubic Cardinal Spline: interpolation matrix tridiagonal (1/6, 2/3, 1/6), fundamental spline decays like (sqrt(3) - 2)**\|x\| = (-0.2679...)**\|x\|, bounded Lebesgue constant
Cubic Spline Moment Equations: with M_i = s''(x_i) and h_i = x_(i+1) - x_i: h_(i-1)*M_(i-1) + 2*(h_(i-1) + h_i)*M_i + h_i*M_(i+1) = 6*((y_(i+1) - y_i)/h_i - (y_i - y_(i-1))/h_(i-1)); uniform grid: M_(i-1) + 4*M_i + M_(i+1) = 6*(y_(i+1) - 2*y_i + y_(i-1))/h**2
Cubic Spline Boundary Conditions: natural (M_0 = M_n = 0), complete/clamped (s'(a), s'(b) given), periodic (cyclic system), not-a-knot (third derivative continuous at x_1 and x_(n-1)), each giving a unique spline
Cubic Spline on a Piece: s(x) = M_i*(x_(i+1) - x)**3/(6*h_i) + M_(i+1)*(x - x_i)**3/(6*h_i) + (y_i/h_i - M_i*h_i/6)*(x_(i+1) - x) + (y_(i+1)/h_i - M_(i+1)*h_i/6)*(x - x_i)
Holladay Minimum Curvature Theorem: among all f in H**2[a,b] interpolating the data (and satisfying the boundary condition), the natural cubic spline minimizes integral (f'')**2 dx; in general the natural spline of degree 2m-1 minimizes integral (f**(m))**2
Complete Cubic Spline Error (Hall-Meyer): \|\|f - s\|\|_inf <= (5/384)*h**4*\|\|f**(4)\|\|_inf, \|\|f' - s'\|\|_inf <= (1/24)*h**3*\|\|f**(4)\|\|_inf, \|\|f'' - s''\|\|_inf <= (3/8)*h**2*\|\|f**(4)\|\|_inf (the first constant is optimal)
Spline Interpolation Error (general degree): \|\|f - s\|\|_inf <= C_k*h**(k+1)*\|\|f**(k+1)\|\|_inf for interpolation at suitable points on any quasi-uniform mesh: no Runge phenomenon
Spline Convergence Without Runge: cubic spline interpolation of 1/(1 + 25*x**2) on equispaced nodes converges as h -> 0 whereas polynomial interpolation diverges
Linear Interpolation Error: \|\|f - I_h f\|\|_inf <= h**2/8*\|\|f''\|\|_inf, \|\|f' - (I_h f)'\|\|_inf <= h/2*\|\|f''\|\|_inf for piecewise linear interpolation on a mesh of size h
Natural Spline End Effect: natural cubic spline error is only O(h**2) near the ends unless f''(a) = f''(b) = 0, the global rate O(h**4) needs complete or not-a-knot conditions
Perfect Splines and Monosplines: perfect spline s(x) = sum of a polynomial and (-1)**i-weighted truncated powers (s**(k) piecewise constant +-1) solve the Landau-Kolmogorov extremal problems (Cavaretta); monosplines give optimal quadrature (Micchelli-Rivlin)
Faber-Schauder Basis: the hierarchical hat functions form a Schauder basis of C[0,1]: f = f(0)*(1 - x) + f(1)*x + sum_(j,k) c_(jk)*phi_(jk) with c_(jk) = f(x_(mid)) - (f(x_left) + f(x_right))/2 (integral of the Haar system)

Spline, NURBS and Subdivision Table:

| expression | formula, property |
|---|---|
| **Bezier and Bernstein Forms** | |
| Bernstein basis | B_(i,n)(t) = C(n,i)*t**i*(1 - t)**(n-i), sum_i B_(i,n)(t) = 1, B_(i,n) >= 0 on [0,1] |
| Bezier curve | C(t) = sum_(i=0..n) P_i*B_(i,n)(t): convex hull property, endpoints P_0 and P_n, tangents P_1 - P_0 and P_n - P_(n-1) |
| Bezier derivative | C'(t) = n*sum_(i=0..n-1) (P_(i+1) - P_i)*B_(i,n-1)(t) |
| de Casteljau algorithm | P_i^(r)(t) = (1 - t)*P_i^(r-1) + t*P_(i+1)^(r-1), C(t) = P_0^(n): numerically stable, also splits the curve at t into two Bezier curves with the diagonals as control points |
| Bezier degree elevation | Q_i = (i/(n+1))*P_(i-1) + (1 - i/(n+1))*P_i, i = 0..n+1: same curve with n+2 control points, control polygon converges to the curve |
| Bezier subdivision at 1/2 | left polygon (P_0, (P_0+P_1)/2, (P_0+2*P_1+P_2)/4, ...) built by repeated midpoints |
| Bernstein operator | (B_n f)(x) = sum_k f(k/n)*B_(k,n)(x): uniform convergence for f in C[0,1] (Bernstein 1912), \|\|B_n f - f\|\| <= (5/4)*omega(f, n**(-1/2)), shape preserving, saturation order 1/n |
| Voronovskaya theorem | n*(B_n f(x) - f(x)) -> x*(1 - x)*f''(x)/2 for f in C**2 (saturation: no faster than 1/n unless f is linear) |
| Bernstein polynomial of x**2 | B_n(x**2) = x**2 + x*(1 - x)/n exactly |
| Bezier control points to power basis | monomial coefficients a_j = C(n,j)*sum_(i=0..j) (-1)**(j-i)*C(j,i)*P_i (a_0 = P_0, a_1 = n*(P_1 - P_0)) |
| **Hermite and Local C1 Interpolants** | |
| Cubic Hermite basis | h_00(t) = 2*t**3 - 3*t**2 + 1, h_10(t) = t**3 - 2*t**2 + t, h_01(t) = -2*t**3 + 3*t**2, h_11(t) = t**3 - t**2: p(t) = h_00*p_0 + h_10*h*m_0 + h_01*p_1 + h_11*h*m_1 on [0,1] |
| Cubic Hermite error | \|\|f - H f\|\|_inf <= (1/384)*h**4*\|\|f**(4)\|\|_inf for exact slopes at the nodes |
| Catmull-Rom spline | cubic Hermite with tangents m_i = (p_(i+1) - p_(i-1))/(x_(i+1) - x_(i-1)): C**1, local, tangent error O(h**2) and interpolation error O(h**3) |
| Cardinal spline with tension | Catmull-Rom with tangent factor (1 - c)/2*(p_(i+1) - p_(i-1)), tension c in [0,1] (c = 0 Catmull-Rom, c = 1 zero tangents) |
| Kochanek-Bartels (TCB) spline | Hermite tangents with tension, continuity and bias parameters, incoming and outgoing tangents differ |
| Quintic Hermite | C**2 interpolant of f, f', f'' at the knots with basis polynomials of degree 5, error O(h**6) |
| PCHIP slopes (Fritsch-Butland) | with delta_k = (y_(k+1) - y_k)/h_k: m_k = 0 if delta_(k-1)*delta_k <= 0, else (w_1 + w_2)/(w_1/delta_(k-1) + w_2/delta_k), w_1 = 2*h_k + h_(k-1), w_2 = h_k + 2*h_(k-1) (weighted harmonic mean) |
| Fritsch-Carlson disc condition | with delta_k the secant slope and alpha = m_k/delta_k, beta = m_(k+1)/delta_k on a monotone data interval, alpha**2 + beta**2 <= 9 is sufficient for the cubic Hermite piece to be monotone (the exact monotonicity region is larger) |
| Fritsch-Carlson box condition | alpha, beta in [0,3] (end slopes between 0 and three times the secant) is sufficient for monotonicity of each cubic Hermite piece (checked numerically) |
| Hyman filter | modifies derivative estimates by capping \|m_k\| <= 3*min(\|delta_(k-1)\|, \|delta_k\|) with sign preserved: monotone C**1 cubic Hermite from any C**1 scheme |
| Steffen monotone interpolation | slopes m_k = (sign(delta_(k-1)) + sign(delta_k))*min(\|delta_(k-1)\|, \|delta_k\|, 0.5*\|p_k\|) with p_k = (delta_(k-1)*h_k + delta_k*h_(k-1))/(h_(k-1) + h_k): monotone with local extrema only at data points |
| Akima slopes (1970) | with secants m_i, t_i = (\|m_(i+1) - m_i\|*m_(i-1) + \|m_(i-1) - m_(i-2)\|*m_i)/(\|m_(i+1) - m_i\| + \|m_(i-1) - m_(i-2)\|) (average of neighbouring slopes if the denominator vanishes): local C**1, avoids overshoot near outliers |
| Modified Akima (makima) | weights \|m_(i+1) - m_i\| + \|m_(i+1) + m_i\|/2 avoid the flat-spot artifacts of Akima |
| Shape-preserving quadratic splines (Schumaker) | C**1 quadratic spline with one extra knot per interval preserves monotonicity and convexity of the data |
| Rational and tension splines | Delbourgo-Gregory rational quadratic interpolants and exponential splines under tension (Schweikert 1966, Cline 1974): preserve monotone/convex data with a tension parameter |
| Monotone interpolation existence | a C**1 piecewise polynomial monotone interpolant exists for every monotone data set; C**2 cubic splines may overshoot (cannot guarantee monotonicity) |
| **NURBS** | |
| NURBS curve | C(u) = sum_i N_(i,p)(u)*w_i*P_i/sum_i N_(i,p)(u)*w_i with weights w_i > 0: rational B-spline curve, projection of a B-spline curve in homogeneous coordinates (w_i*P_i, w_i) |
| NURBS derivative | C'(u) = (A'(u) - w'(u)*C(u))/w(u) with A(u) = sum N_i w_i P_i, w(u) = sum N_i w_i |
| NURBS conics | conic sections are exactly representable: a circular arc of angle 2*theta by a quadratic rational Bezier with control points P_0, P_1, P_2 (P_1 at the tangent intersection) and weights (1, cos(theta), 1); a quarter circle has middle weight sqrt(2)/2 |
| NURBS full circle | quadratic NURBS with 9 control points (square) and weights (1, sqrt(2)/2, 1, sqrt(2)/2, 1, sqrt(2)/2, 1, sqrt(2)/2, 1) with knot vector (0,0,0,1/4,1/4,1/2,1/2,3/4,3/4,1,1,1) |
| NURBS weights | increasing w_i pulls the curve toward P_i, all weights equal gives the nonrational B-spline curve, w_i -> inf interpolates P_i |
| NURBS surface | S(u,v) = sum_(i,j) N_(i,p)(u)*N_(j,q)(v)*w_(ij)*P_(ij)/sum N_i N_j w_(ij), tensor product, exact quadrics (sphere, cylinder, torus) |
| NURBS perspective invariance | affine and perspective transformations of the control points give the transformed curve: rational maps of the curve commute with projective maps |
| Isogeometric analysis (Hughes-Cottrell-Bazilevs 2005) | use the NURBS/B-spline basis of the CAD geometry as the finite element basis; k-refinement raises degree and continuity together, giving higher accuracy per degree of freedom than C**0 elements |
| Knot refinement strategies in IGA | h-refinement (knot insertion), p-refinement (degree elevation), k-refinement (elevation then insertion giving C**(p-1) continuity) |
| **Smoothing and Penalized Splines** | |
| Cubic smoothing spline (Reinsch 1967) | minimize sum_i ((y_i - f(x_i))/delta_i)**2 + lambda*integral (f'')**2 dx: the solution is a natural cubic spline obtained from a pentadiagonal (banded) system for the second derivatives, O(n) |
| Smoothing spline hat matrix | y_hat = A(lambda)*y with A = (I + lambda*K)**(-1), K = Q*R**(-1)*Q^T, symmetric, eigenvalues 1/(1 + lambda*d_k) where d_k are the penalty eigenvalues (Demmler-Reinsch basis) |
| Smoothing spline effective degrees of freedom | df(lambda) = tr A(lambda) = sum_k 1/(1 + lambda*d_k): decreases from n (lambda = 0) to 2 (lambda -> inf, linear fit) |
| Smoothing spline limits | lambda -> 0: natural cubic interpolating spline; lambda -> inf: least squares line |
| Generalized cross-validation (Craven-Wahba 1979) | GCV(lambda) = (1/n)*\|\|(I - A)y\|\|**2/((1/n)*tr(I - A))**2 chooses lambda without knowing the noise variance |
| Equivalent kernel (Silverman 1984) | for large n the smoothing spline is asymptotically a kernel smoother with kernel (1/2)*e**(-\|u\|/sqrt(2))*sin(\|u\|/sqrt(2) + pi/4) and local bandwidth h(x) = (lambda/(n*f(x)))**(1/4) (f = design density) |
| Smoothing spline rate (Stone, Speckman) | for f in W**m, the penalized spline estimator with lambda ~ n**(-2m/(2m+1)) attains the minimax MSE rate n**(-2m/(2m+1)) |
| Smoothing spline as GP | the cubic smoothing spline is the posterior mean of an integrated Wiener process prior with a diffuse linear drift (Wahba 1978), Kalman filter inference O(n) |
| P-splines (Eilers-Marx 1996) | B-spline basis with equidistant knots and penalty lambda*sum_j (Delta**d c_j)**2 on coefficient differences (d = 2 common): flexible, sparse, mixed-model representation |
| Thin-plate smoothing spline | minimize sum (y_i - f(x_i))**2 + lambda*J_m(f), J_m(f) = sum_(\|alpha\|=m) (m!/alpha!)*integral (D**alpha f)**2 dx, d < 2*m: solution f = sum c_j*E(\|\|x - x_j\|\|) + polynomial of degree < m (Duchon, Wahba) |
| Thin-plate kernel d = 2, m = 2 | E(r) = r**2*log(r)/(8*pi) (fundamental solution of the biharmonic operator), polynomial null space of dimension 3 (1, x, y) |
| Thin-plate null space dimension | dim = C(m + d - 1, d) polynomials of total degree < m |
| Bending energy of a thin-plate spline | J_2(f) = c^T*K*c with K_ij = E(\|\|x_i - x_j\|\|) and constraint P^T*c = 0 (Bookstein 1989 landmark warping) |
| Spherical smoothing spline (Wahba 1981) | penalty integral over S**2 of (Delta_S**m f)**2 gives reproducing kernel sum_(l>=1) (2*l+1)/(4*pi*(l*(l+1))**m)*P_l(cos gamma) |
| Spherical Bernstein-Bezier (Alfeld-Neamtu-Schumaker) | spherical barycentric coordinates on triangles of S**2 give polynomials of degree d on the sphere, C**r splines on spherical triangulations |
| **Box Splines and Triangulation Splines** | |
| Box spline (de Boor-Hollig) | M_Xi(x) for directions xi_1..xi_n spanning R**s: defined by integral M_Xi(x)*f(x) dx = integral_([0,1]**n) f(sum t_j*xi_j) dt, Fourier transform prod_j (1 - e**(-i*w.xi_j))/(i*w.xi_j), compact support = zonotope |
| Box spline recursion | M_(Xi + xi)(x) = integral_0^1 M_Xi(x - t*xi) dt and D_xi M_Xi(x) = M_(Xi - xi)(x) - M_(Xi - xi)(x - xi) |
| Box spline smoothness | M_Xi is C**(nu - 2) where nu = min number of directions whose removal leaves a set not spanning R**s; piecewise polynomial of degree n - s |
| Courant hat (3-direction box spline) | directions e_1, e_2, e_1 + e_2: piecewise linear C**0 hat function on the three-direction (type-1) mesh |
| Zwart-Powell (ZP) element | directions e_1, e_2, e_1 + e_2, e_1 - e_2: piecewise quadratic C**1 box spline on the four-direction mesh |
| Three-direction quartic box spline | directions e_1, e_2, e_1 + e_2 each doubled: C**2 piecewise quartic, basis of Loop subdivision |
| Box spline lattice shifts | if the direction matrix is unimodular (all bases of directions have determinant +-1) the integer shifts of M_Xi form a partition of unity: sum_(k in Z**s) M_Xi(x - k) = 1 |
| Powell-Sabin spline | C**1 piecewise quadratic on a triangulation with each triangle split into 6 (or 12) subtriangles; basis of 3 locally supported functions per vertex forming a partition of unity |
| Clough-Tocher macro element | C**1 piecewise cubic on a triangle split into 3 subtriangles at the centroid, 12 degrees of freedom (value and gradient at vertices and normal derivative at edge midpoints) |
| Argyris element | quintic polynomial with 21 degrees of freedom (value, gradient, Hessian at vertices, normal derivatives at edge midpoints): C**1 conforming for fourth-order problems |
| Bell element | quintic with reduced 18 degrees of freedom (value, gradient, Hessian at vertices) with normal derivative restricted to be cubic |
| Morley element | piecewise quadratic nonconforming plate element with 6 degrees of freedom (vertex values, edge-midpoint normal derivatives) |
| Spline spaces on triangulations | S_d**r(Delta) = C**r piecewise polynomials of degree d on triangulation Delta; dimension depends on the geometry for r >= 1 (Alfeld-Piper-Schumaker, Morgan-Scott example) |
| **Hierarchical and Locally Refined Splines** | |
| Hierarchical B-splines (Forsey-Bartels 1988) | nested spline spaces on locally refined regions, basis by selecting B-splines from different levels: V = sum over levels of splines supported in the refined domain |
| Truncated hierarchical B-splines (Giannelli-Juttler-Speleers 2012) | truncation of coarse basis functions by finer-level B-splines restores partition of unity and improves stability |
| T-splines (Sederberg et al. 2003) | spline surfaces on T-meshes (allowing T-junctions) with blending functions from local knot vectors, local refinement of NURBS, in general linear dependence possible |
| Analysis-suitable T-splines (Li-Scott 2014) | T-meshes without intersecting T-junction extensions give linearly independent blending functions and a partition of unity useful for IGA |
| LR B-splines (Dokken-Lyche-Pettersen 2013) | locally refined tensor product B-splines by splitting B-splines along mesh lines; linearly independent under conditions |
| PHT-splines (Deng-Chen-Feng 2008) | polynomial splines over hierarchical T-meshes: C**1 bicubic on a hierarchical mesh, 4 degrees of freedom (value, two first derivatives, mixed derivative) per vertex, space S(3,3,1,1) |
| Hierarchical cubic spline dimension | PHT space of a hierarchical T-mesh has dimension 4*(number of vertices) when the space is defined with unique cross-vertex data (Deng et al.) |
| **Subdivision Schemes** | |
| Subdivision scheme | f^(j+1)_i = sum_k a_(i - 2k)*f^(j)_k with mask a (symbol a(z) = sum a_k*z**k): convergence needs a(1) = 2 and a(-1) = 0 (sum rules), limit is a refinable function with phi = sum a_k*phi(2x - k) |
| Subdivision smoothness criterion (Dyn-Levin) | if the m-th derived scheme with symbol 2**m*a(z)/(1 + z)**m converges uniformly then the limit of the scheme with symbol a is C**m |
| Chaikin corner cutting | quadratic B-spline subdivision with new points 3/4*P_i + 1/4*P_(i+1) and 1/4*P_i + 3/4*P_(i+1), mask (1/4, 3/4, 3/4, 1/4), limit C**1 |
| Cubic B-spline subdivision | mask a = (1/8, 1/2, 3/4, 1/2, 1/8): even points (P_(i-1) + 6*P_i + P_(i+1))/8, odd points (P_i + P_(i+1))/2, limit C**2 cubic B-spline, symbol ((1 + z)**4)/(8*z**2) |
| Four-point interpolatory scheme (Dubuc, Deslauriers-Dubuc) | new midpoint (-P_(i-1) + 9*P_i + 9*P_(i+1) - P_(i+2))/16, mask (-1/16, 0, 9/16, 1, 9/16, 0, -1/16), reproduces cubics, limit C**1 |
| Four-point scheme with tension (Dyn-Levin-Gregory 1987) | midpoint (1/2 + w)*(P_i + P_(i+1)) - w*(P_(i-1) + P_(i+2)): C**1 limit for 0 < w < (sqrt(5) - 1)/8 = 0.1545, w = 1/16 is the cubic-reproducing case |
| Six-point interpolatory scheme | mask (3, 0, -25, 0, 150, 256, 150, 0, -25, 0, 3)/256 for the new points: reproduces quintics, limit C**2 |
| Loop subdivision (1987) | triangle meshes: new edge vertex 3/8*(endpoints) + 1/8*(opposite vertices), old vertex weight 1 - n*beta with neighbours weight beta = (1/n)*(5/8 - (3/8 + (1/4)*cos(2*pi/n))**2) (n = 3: beta = 3/16); limit C**2 at regular vertices (quartic box spline), C**1 at extraordinary |
| Butterfly scheme (Dyn-Gregory-Levin 1990) | interpolatory triangle scheme: new edge point 1/2*(a + b) + 1/8*(c + d) - 1/16*(four far vertices), C**1 on regular meshes (modified butterfly of Zorin-Schroder-Sweldens for extraordinary vertices) |
| Catmull-Clark subdivision (1978) | quadrilateral meshes: face point = average of vertices, edge point = average of endpoints and two adjacent face points, vertex point = (F + 2*R + (n - 3)*P)/n; limit surface C**2 for regular vertices (bicubic B-spline) and C**1 at extraordinary vertices |
| Doo-Sabin subdivision (1978) | dual scheme with limit biquadratic B-spline patches on regular meshes, C**1 |
| Kobbelt sqrt(3) subdivision | triangle scheme with sqrt(3) refinement (trisection of faces, edge flipping), slower growth of the mesh than Loop |
| Reif's C1 criterion (Reif 1995, Peters-Reif) | at an extraordinary vertex the limit surface is C**1 if the subdominant eigenvalue lambda of the subdivision matrix is real, positive, simple, with 1 > lambda > \|mu\| for other nonconstant eigenvalues and the characteristic map is regular and injective |
| Stam's exact evaluation | surface points of Catmull-Clark patches at any parameter via eigendecomposition of the local subdivision matrix (Stam 1998) |
| Interpolatory subdivision and cardinal functions | the limit function of an interpolatory scheme satisfies phi(k) = delta_(k0); non-interpolatory approximating schemes give smoother but not interpolating limits |
| **Finite Elements as Piecewise Bases** | |
| P1 hat function | phi_i(x) = (x - x_(i-1))/h on [x_(i-1), x_i], (x_(i+1) - x)/h on [x_i, x_(i+1)]: nodal basis phi_i(x_j) = delta_(ij), partition of unity, C**0, support two cells |
| P1 1D mass and stiffness (uniform) | mass (h/6)*tridiag(1, 4, 1), stiffness (1/h)*tridiag(-1, 2, -1) (interior rows) |
| P2 1D element matrices (uniform, nodes at left, midpoint, right) | mass (h/30)*[[4, 2, -1], [2, 16, 2], [-1, 2, 4]], stiffness (1/(3*h))*[[7, -8, 1], [-8, 16, -8], [1, -8, 7]] |
| Galerkin P1 nodal exactness in 1D | for -u'' = f with Dirichlet data the P1 Galerkin solution equals the exact solution at every node (u_h(x_i) = u(x_i)) |
| P1 triangle basis and mass matrix | barycentric coordinates lambda_i: phi_i = lambda_i, local mass matrix (\|T\|/12)*(1 + delta_(ij)) |
| P1 triangle stiffness (cotangent formula) | K_ij = -(1/2)*(cot(alpha_ij) + cot(beta_ij)) for the Laplacian on an edge (i,j) with opposite angles alpha_ij and beta_ij (Courant, Pinkall-Polthier) |
| Bilinear Q1 element | shape functions (1 +- xi)*(1 +- eta)/4 on the reference square, isoparametric map, C**0, H**1 error O(h) and L**2 error O(h**2) |
| Cea lemma | for a coercive bounded bilinear form, \|\|u - u_h\|\|_V <= (M/alpha)*inf_(v_h in V_h) \|\|u - v_h\|\|_V (quasi-optimality of the Galerkin solution) |
| Aubin-Nitsche duality | \|\|u - u_h\|\|_(L2) <= C*h*\|\|u - u_h\|\|_(H1) for H**2-regular problems: L2 rate one order higher than H1 |
| FEM error for P_k elements | \|\|u - u_h\|\|_(H1) <= C*h**k*\|u\|_(H**(k+1)) and \|\|u - u_h\|\|_(L2) <= C*h**(k+1)*\|u\|_(H**(k+1)) on quasi-uniform meshes with regular solutions |
| Bramble-Hilbert lemma | polynomial reproduction of degree k implies \|u - Pi_k u\|_(W**(m,p)(K)) <= C*h**(k+1-m)*\|u\|_(W**(k+1,p)(K)) on shape-regular elements |
| Inverse inequality | \|v_h\|_(H1) <= C*h**(-1)*\|v_h\|_(L2) for v_h in a quasi-uniform finite element space |
| Raviart-Thomas element | lowest order: piecewise vector fields a + b*x with continuous normal components, H(div) conforming, degrees of freedom the edge fluxes |
| Nedelec element | lowest order edge element with constant tangential components across edges, H(curl) conforming, degrees of freedom the edge circulations |
| Crouzeix-Raviart element | piecewise linear functions continuous at edge midpoints (nonconforming), degrees of freedom the edge midpoint values |
| Discontinuous Galerkin basis | piecewise polynomials without continuity constraints, communication through numerical fluxes; elementwise orthogonal bases (Legendre) diagonalize the mass matrix |
| hp-FEM | exponential convergence O(e**(-b*N**(1/3))) in 2D for solutions analytic with corner singularities when h and p are refined together (Babuska-Guo) |
| **Partition of Unity and Meshfree Approximation** | |
| Partition of unity | functions phi_i >= 0 with sum_i phi_i = 1 and supports of bounded overlap: B-splines, hat functions, Shepard and MLS weights |
| Shepard interpolation (1968) | s(x) = sum_i w_i(x)*f_i/sum_i w_i(x), w_i = \|\|x - x_i\|\|**(-p), p > 0: exact interpolation, reproduces constants, only O(h) accuracy with flat spots at nodes for p > 1 |
| Local Shepard / Franke-Little | compactly supported weights w_i = ((R - r)_+/(R*r))**p restore locality |
| Moving least squares (Lancaster-Salkauskas) | s(x) = argmin over polynomials p of degree m of sum_i w(x - x_i)*(p(x_i) - f_i)**2 evaluated at x: reproduces polynomials of degree m, smooth as the weight, approximation O(h**(m+1)) |
| MLS as a partition of unity | s(x) = sum_i f_i*Psi_i(x) with Psi_i(x) = w_i(x)*p(x)^T*A(x)**(-1)*p(x_i), A = sum w_i p p^T: polynomial reproduction sum Psi_i(x)*q(x_i) = q(x) for deg q <= m |
| Reproducing kernel particle method (Liu-Jun-Zhang 1995) | meshfree PU basis with correction function enforcing reproduction of polynomials up to a given degree and a smooth kernel window |
| Partition of unity method (Melenk-Babuska 1996) | V = sum_i phi_i*V_i with local approximation spaces V_i (polynomial, enriched, singular functions): global error bounded by local errors times Lipschitz-type constants |
| Generalized FEM / XFEM | enrich a partition of unity space with discontinuous or singular functions (crack tip sqrt(r)*sin(theta/2)) to resolve discontinuities without remeshing (Belytschko-Black, Moes-Dolbow-Belytschko 1999) |
| Element-free Galerkin (Belytschko et al. 1994) | Galerkin method with MLS shape functions, no mesh connectivity |



==================== GRADIENTS AND DIFFERENTIATION BY FUNCTIONAL APPROXIMATION ====================

RBF-FD and RBF Collocation Rules:

RBF Interpolant (part 2 view): s(x) = sum_(j=1..n) c_j * phi(norm(x - x_j)) (+ sum_(k=1..M) d_k * p_k(x)), with phi radial, centres x_j, p_k a basis of polynomials of total degree <= m (M = binomial(m+d, d))
RBF-FD Stencil Weight System (no augmentation): A w = b with A_ij = phi(norm(x_i - x_j)) and b_i = (L phi(norm(x - x_i)))(x = x_c), then L u(x_c) ~ sum_j w_j u(x_j); L any linear differential operator, A symmetric
RBF-FD Augmented Weight System: [[A, P], [P**T, 0]] [w; gamma] = [L phi; L p] with P_jk = p_k(x_j), (L p)_k = (L p_k)(x_c); gamma are Lagrange multipliers and are discarded
RBF-FD Polynomial Reproduction: sum_j w_j * p(x_j) = L p(x_c) for every polynomial p of degree <= m (second block row of the augmented system), hence a derivative stencil annihilates constants: sum_j w_j = 0 for L = d/dx
RBF-FD Interpolation Identity: for L = identity and x_c a stencil node, the weights are the unit vector e_c (the interpolant reproduces its data)
RBF-FD Differentiation Matrix (global): D_L = A_L A**(-1) with (A_L)_ij = (L phi(norm(x - x_j)))(x = x_i); exact for u in span of phi(norm(x - x_j)); dense N x N, condition number grows as the shape parameter eps -> 0
RBF-FD Sparse Differentiation Matrix: row i holds the n << N stencil weights of node i (its n nearest neighbours), so D_L is sparse with n nonzeros per row; cost O(n**3) per row to set up and O(n) per application
RBF-FD Stencil Size Rule of Thumb: n ~ 2 * binomial(m + d, d) nodes for polynomial degree m in d dimensions (Flyer, Fornberg, Bayona and co-authors); heuristic, not a theorem
Native Space Error Bound for Weights: abs(L u(x_c) - sum_j w_j u(x_j)) <= P_(L,X)(x_c) * norm(u, native space), P the power function of the functional L at the stencil X; the optimal weights minimise P and are exactly the weights of the system above
Derivative Convergence for Sobolev-type Kernels: if the native space of phi is H**tau(R**d) with tau > d/2 + abs(alpha) and u lies in it, then sup abs(D**alpha (u - s)) <= C * h**(tau - abs(alpha) - d/2) * norm(u, H**tau) with h the fill distance (Narcowich-Ward-Wendland), i.e. each derivative costs one power of h
Gaussian and Multiquadric Spectral Convergence: for u in the native space of the Gaussian or (inverse) multiquadric kernel, interpolation error is O(lambda**(1/h)) with 0 < lambda < 1 (Madych-Nelson), faster than any power of h; derivative errors lose algebraic factors only
Polyharmonic Spline Convergence in RBF-FD (PHS plus polynomials): order of a stencil of an ell-th derivative with polynomial degree m is O(h**(m + 1 - ell)) once the stencil is large enough and the nodes are quasi-uniform; the PHS exponent affects the constant and smoothness only
Uncertainty (Trade-off) Principle of Schaback: for fixed centres the attainable error and the conditioning of the interpolation matrix cannot both be small; Gaussian interpolation matrices have condition number growing like exp(c / (eps*h)**2) at best
Flat-Limit Theorem (Driscoll-Fornberg, Schaback, Larsson-Fornberg): as eps -> 0 the interpolant of an analytic radial kernel with distinct nodes converges, in 1D, to the Lagrange polynomial interpolant; RBF-FD weights converge to the finite difference weights (1D) or to polynomial-interpolation weights when the node set is unisolvent
Flat-Limit Check (3-point Gaussian, d2/dx2): for nodes -h, 0, h and small eps the weights tend to (1, -2, 1)/h**2; for d/dx they tend to (-1/2, 0, 1/2)/h (machine-checked, eps = 0.05, h = 0.1)
Stable Evaluation Algorithms in the Flat Limit: Contour-Pade (Wright-Fornberg, evaluate the interpolant on a complex eps circle then rational-approximate), RBF-QR (Fornberg-Piret, Larsson-Lehto-Heryudono-Fornberg, Gaussian expansion in spherical harmonics or Chebyshev), RBF-GA (Gaussian-eigenfunction expansion), Hilbert-Schmidt SVD (Fasshauer-McCourt)
Rippa Leave-One-Out Error: for the interpolant s of data y with coefficients c = A**(-1) y, the error when point k is omitted equals c_k / (A**(-1))_kk (machine-checked for the Gaussian kernel); used for shape-parameter selection (minimise the norm of the vector)
Hyperviscosity Stabilisation: replace u_t = L u by u_t = L u + (-1)**(k+1) * gamma * Delta**k u (Delta**k applied by RBF-FD), gamma ~ c * N**(-k) scaled with stencil, k = 2..4 in 2D/3D; moves spurious eigenvalues of the differentiation matrix from the right half plane to the left
Kansa Asymmetric Collocation: u(x) = sum_j c_j phi(norm(x - x_j)); impose L u = f at interior points and B u = g at boundary points, giving the matrix [L Phi; B Phi] c = [f; g]; not symmetric, can be singular for certain node sets (Hon-Schaback), no general convergence proof
Hermite (Symmetric, Wu-Fasshauer) Collocation: u(x) = sum_(i interior) c_i (L**y phi)(norm(x - y))(y = x_i) + sum_(j boundary) d_j (B**y phi)(y = x_j); collocation matrix is symmetric and non-singular for positive-definite phi; error bound through the generalised power function
Hermite RBF-FD (RBF-HFD): stencil data may contain values and derivative values (Hermite data) at nodes, giving derivative stencils at boundaries without one-sided formulas
RBF Partition of Unity Method (RBF-PUM): u(x) = sum_k w_k(x) s_k(x) with s_k local RBF interpolants on overlapping patches and w_k a Shepard partition of unity (sum_k w_k = 1); derivatives by the product rule
Laplace-Beltrami by RBF-FD: surface operator Delta_S = Delta - n.(n.grad grad) - H n.grad; computed through the projected gradient P grad with P = I - n n**T (Fuselier-Wright, Shankar-Wright-Kirby-Fogelson), stencil weights from local RBFs in the embedding space or in a local tangent chart
RBF-FD Boundary Treatment: ghost nodes and one-sided stencils unnecessary; boundary rows use the same weight system with B in place of L (Neumann, Robin) and stencils may include off-boundary nodes
Overlapped RBF-FD (Shu-Ding-Yeo style local RBF collocation): global matrix assembled from local systems; distinct from compactly supported (Wendland) global collocation where the matrix is sparse because phi has compact support

Radial Kernel Derivative Table (r = norm(x - x_j), eps = shape parameter, d = dimension):

| Kernel / quantity | Formula |
|---|---|
| **Gaussian phi = exp(-(eps*r)**2)** | |
| first radial derivative | phi'(r) = -2*eps**2*r*phi |
| gradient in x | grad phi = -2*eps**2*(x - x_j)*phi |
| Laplacian | Delta phi = (4*eps**4*r**2 - 2*d*eps**2)*phi (machine-checked d = 2, 3) |
| second partial d**2/dx_a**2 | (4*eps**4*(x_a - x_ja)**2 - 2*eps**2)*phi |
| Fourier transform in R**d | (sqrt(pi)/eps)**d * exp(-norm(k)**2/(4*eps**2)) (strictly positive definite for every d) |
| **Multiquadric phi = sqrt(1 + (eps*r)**2)** | |
| first radial derivative (part 2 view) | phi'(r) = eps**2*r/phi |
| Laplacian (part 2 view) | Delta phi = (d*eps**2*phi**2 - eps**4*r**2)/phi**3 (machine-checked d = 2, 3) |
| gradient in x (part 2 view) | grad phi = eps**2*(x - x_j)/phi |
| order of conditional positive definiteness | 1 (needs constants to be well posed; Micchelli: nonsingular for distinct nodes anyway) |
| **Inverse multiquadric phi = (1 + (eps*r)**2)**(-1/2)** | |
| first radial derivative (part 2 view) | phi'(r) = -eps**2*r*phi**3 |
| Laplacian (part 2 view) | Delta phi = eps**2*phi**5*(3*eps**2*r**2 - d*(1 + eps**2*r**2)) (machine-checked d = 2, 3) |
| positive definiteness | strictly positive definite on every R**d |
| **Polyharmonic spline r**k (k odd)** | |
| gradient | grad r**k = k*r**(k-2)*(x - x_j) |
| Laplacian (part 2 view) | Delta r**k = k*(k + d - 2)*r**(k-2) (machine-checked k = 5, d = 2, 3; for r**3: 3*(d+1)*r) |
| conditional positive definiteness order | (k+1)/2, so polynomials of degree (k-1)/2 must be appended |
| **Polyharmonic spline r**(2k) ln r, thin plate spline r**2 ln r (k=1)** | |
| Laplacian of r**2 ln r in 2D | 4*ln r + 4 (machine-checked); gradient: (2*ln r + 1)*(x - x_j) |
| conditional positive definiteness order (part 2 view) | k + 1; thin plate spline needs linear polynomials |
| **Wendland C2 (Wendland phi_(3,1)) phi = (1 - r)_+**4 * (4 r + 1)** | |
| first radial derivative (part 2 view) | phi'(r) = -20*r*(1 - r)_+**3 |
| smoothness and dimension | positive definite on R**d for d <= 3, native space equivalent to H**(d/2 + 3/2) = H**3 for d = 3; compact support radius 1 (scaled by 1/eps) |
| **Matern (Sobolev) kernel phi_nu** | |
| definition (nu > 0 smoothness) | phi_nu(r) = 2**(1-nu)/Gamma(nu) * (sqrt(2*nu)*r/ell)**nu * K_nu(sqrt(2*nu)*r/ell) with K_nu the modified Bessel function; native space H**(nu + d/2) |
| half-integer closed form nu = 3/2 | (1 + sqrt(3)*r/ell)*exp(-sqrt(3)*r/ell) |
| half-integer closed form nu = 5/2 | (1 + sqrt(5)*r/ell + 5*r**2/(3*ell**2))*exp(-sqrt(5)*r/ell) |

Automatic Differentiation Rules:

Forward Mode (Tangent) Definition: propagate (v, v_dot) through each elementary operation with v_dot = sum_i (dv/dv_i) v_i_dot; one sweep yields the Jacobian-vector product J(x) * x_dot at cost <= about 2-3 times one function evaluation (Baur-Strassen/Griewank bound)
Reverse Mode (Adjoint) Definition: after a forward sweep storing intermediates, propagate v_bar_i = sum_(k: i -> k) v_bar_k * (dv_k/dv_i) backwards; one sweep yields the vector-Jacobian product y_bar**T J(x) at cost bounded by a small constant times one function evaluation for a scalar output (Baur-Strassen cheap gradient principle)
Cheap Gradient Principle (Baur-Strassen, Griewank): for f: R**n -> R the whole gradient costs at most a constant multiple (4-5 with memory-access counting) of the cost of f, independent of n; the reverse mode memory cost is proportional to the length of the evaluation trace unless checkpointed
Jacobian Cost Counting: forward mode needs n sweeps (one per input direction), reverse mode m sweeps (one per output); choose forward when n < m, reverse when n > m; mixed (cross-country, vertex elimination) can be strictly cheaper, the optimal elimination order being NP-hard (Naumann)
Dual Numbers: a + b*eps with eps**2 = 0; f(a + b*eps) = f(a) + f'(a)*b*eps for analytic f; implements forward mode exactly (no truncation error), with the algebra of the commutative ring R[eps]/(eps**2)
Dual Number Product and Quotient: (a + b eps)(c + d eps) = a c + (a d + b c) eps; (a + b eps)/(c + d eps) = a/c + ((b c - a d)/c**2) eps for c != 0 (machine-checked against analytic derivatives)
Hyper-Dual Numbers (Fike-Alonso): a_0 + a_1 eps_1 + a_2 eps_2 + a_12 eps_1 eps_2 with eps_1**2 = eps_2**2 = 0, eps_1 eps_2 != 0; f(x + h_1 eps_1 + h_2 eps_2) has eps_1 eps_2 coefficient h_1 h_2 f''(x), exact second derivative without subtractive cancellation (machine-checked for sin(x**2))
Hyper-Dual Hessian Entry: d**2 f/(dx_i dx_j) = coefficient of eps_1 eps_2 in f(x + e_i eps_1 + e_j eps_2); n(n+1)/2 evaluations for the full Hessian
Truncated Taylor Polynomial Algebra (Taylor-mode, Griewank-Walther): propagate (u_0, ..., u_d) with u_k = u**(k)(t_0)/k!; product (u v)_k = sum_(j=0..k) u_j v_(k-j); gives all derivatives up to order d for cost O(d**2) per operation (O(d log d) with FFT)
Taylor-mode Exponential Recurrence: y = exp(u): k*y_k = sum_(j=1..k) j*u_j*y_(k-j), y_0 = exp(u_0) (machine-checked to order 5)
Taylor-mode Logarithm Recurrence: y = ln(u): k*u_0*y_k = k*u_k - sum_(j=1..k-1) j*y_j*u_(k-j), y_0 = ln(u_0), u_0 > 0
Taylor-mode Sine and Cosine Recurrences: s = sin u, c = cos u: k*s_k = sum_(j=1..k) j*u_j*c_(k-j), k*c_k = -sum_(j=1..k) j*u_j*s_(k-j)
Taylor-mode Power Recurrence: y = u**a (a constant): k*u_0*y_k = sum_(j=1..k) (a*j - (k - j))*u_j*y_(k-j), u_0 != 0 (Griewank-Walther, section 13)
Taylor-mode Quotient Recurrence: y = u/v: y_k = (u_k - sum_(j=1..k) v_j*y_(k-j))/v_0, v_0 != 0
Higher-Order Mixed Derivatives by Interpolation (Griewank-Utke-Walther): obtain all mixed partials of order d from univariate Taylor coefficients along directions given by a polynomial interpolation on the sphere; avoids multivariate Taylor towers
Jet (Jax jet) Semantics: a jet of order K is the K-th order Taylor expansion of f along a curve; jax.experimental.jet implements Taylor-mode rules per primitive with the recurrences above
Forward-over-Reverse Hessian-Vector Product: H(x) v = d/dt grad f(x + t v)(t=0) computed by forward-mode applied to the reverse sweep; cost about 2-4 gradient evaluations (Pearlmutter trick)
Reverse-over-Forward Hessian-Vector Product: compute the scalar g(x) = grad f(x)**T v by forward mode, then take its reverse gradient; same cost class as forward-over-reverse
Full Hessian via Reverse-over-Reverse: n sweeps of Hessian-vector products, each about 4-6 gradient costs; sparse Hessians use colouring (Curtis-Powell-Reid, Coleman-More) with chromatic-number many products
Jacobian Colouring (Curtis-Powell-Reid): columns with structurally orthogonal sparsity patterns share one directional derivative; the number of forward sweeps equals the chromatic number of the column intersection graph
Tape (Wengert List): linear record of elementary operations with operands and results; reverse mode replays it backwards; memory O(number of operations) unless checkpointed
Operator Overloading AD: overload arithmetic on active types so that running the program builds a tape or propagates tangents dynamically (ADOL-C, CppAD, autograd, PyTorch tape); handles control flow of the run, overhead per op
Source Transformation AD: generate new source code computing derivatives (Tapenade, ADIFOR, ADIC, Enzyme at LLVM level, Zygote at IR level); static optimisation possible, harder with dynamic language features
Checkpointing (Griewank-Walther Revolve): reverse sweep of l time steps with s checkpoint slots and at most r recomputations per step is possible for l <= binomial(s + r, s); minimal-recomputation schedule is binomial and computed by dynamic programming
Revolve Time Complexity: with s snapshots the number of extra forward steps is minimal for the binomial schedule, growing as O(l**(1 + 1/s)) for fixed s and O(l log l) for s ~ log l; memory O(s)
Reverse-Accumulation Memory Model: tape memory M(l) = O(l) states for l steps; sqrt checkpointing uses O(sqrt(l)) memory with one extra forward pass (Chen et al. 2016)
Adjoint State Method (ODE): for dy/dt = f(y, theta, t) with loss L(y(T)), the adjoint a(t) = dL/dy(t) obeys da/dt = -a**T df/dy with a(T) = dL/dy(T), and dL/dtheta = integral(0..T) a**T df/dtheta dt (Pontryagin, neural ODE)
Discrete versus Continuous Adjoint: discrete adjoint differentiates the numerical scheme (exact gradient of the computed objective, consistent but scheme-specific); continuous adjoint discretises the adjoint PDE (may differ from the exact discrete gradient by O(h**p), needs consistent boundary terms); 'optimise-then-discretise' versus 'discretise-then-optimise'
Adjoint of a Linear System: for A(p) u = b and J = g**T u, solve A**T lambda = g, then dJ/dp = -lambda**T (dA/dp) u (machine-checked on a 2x2 example); one extra solve for any number of parameters
Adjoint for Nonlinear Constraint F(u, p) = 0: solve (dF/du)**T lambda = (dJ/du)**T, then dJ/dp = dJ/dp_explicit - lambda**T dF/dp
Implicit Function Differentiation: if F(x*, theta) = 0 and dF/dx is invertible then dx*/dtheta = -(dF/dx)**(-1) dF/dtheta (implicit function theorem); VJP: v**T dx*/dtheta = -(w**T) dF/dtheta with (dF/dx)**T w = v
Fixed-Point Differentiation: if x* = T(x*, theta) and I - dT/dx is invertible then dx*/dtheta = (I - dT/dx)**(-1) dT/dtheta (machine-checked for T = theta*cos x)
Neumann Series for Implicit Gradients: (I - dT/dx)**(-1) = sum_(k>=0) (dT/dx)**k when the spectral radius of dT/dx is < 1; truncation after K terms gives unrolled differentiation, error O(rho**K) (machine-checked, 60 terms)
Jacobian-Free Backpropagation and One-Step Differentiation: approximate (I - dT/dx)**(-1) by I (differentiate only the last iterate); Lipschitz-contractive T gives a descent direction (Fung et al. 2022)
Unrolled versus Implicit Differentiation Error: for a linearly convergent iteration with contraction factor rho, differentiating K unrolled steps gives a derivative error O(K*rho**(K-1)) while implicit differentiation at an epsilon-accurate point gives O(eps)
Differentiating Through Optimisation (KKT): for min f(x, theta) s.t. g(x, theta) <= 0, differentiate the KKT conditions via the implicit function theorem (OptNet, cvxpylayers, Amos-Kolter); active-set changes make the map piecewise differentiable
Differentiating Through Linear Solves, Eigenproblems and Matrix Functions: VJPs: for B = A**(-1), A_bar = -B**T B_bar B**T; solve x = A**(-1) b: b_bar = A**(-T) x_bar, A_bar = -b_bar x**T; symmetric eig: A_bar = V (diag(lambda_bar) + F o (V**T V_bar)) V**T with F_ij = 1/(lambda_j - lambda_i), i != j
Differentiating Through Cholesky and QR: Cholesky A = L L**T: A_bar = L**(-T) Phi(L**T L_bar) L**(-1) with Phi taking the lower triangle and halving the diagonal, then symmetrising (Murray 2016)
Differentiating Expectations: gradient of E_(x ~ p_theta)[f(x)] is obtained by pathwise, score-function or measure-valued rules (see chapter on stochastic gradient estimators); AD alone sees only the sampled path
Wirtinger Calculus for Real Losses of Complex Parameters: for real L(z), z = x + i*y, the steepest-ascent direction is 2*dL/d(conj z) = dL/dx + i*dL/dy; reverse mode on holomorphic f propagates the conjugate of f'(z)
Checkpointing in Neural Networks (Chen-Xu-Zhang-Guestrin): store activations only at segment boundaries and recompute in backward; memory O(sqrt(n)) for n layers at about one extra forward pass; activation recomputation also called rematerialisation
Reversible Networks and Reversible AD: if each layer is invertible with cheap inverse (RevNet, reversible ODE solvers like asynchronous leapfrog) activations are recomputed exactly in the backward pass at O(1) memory
Differentiable Programming Semantics: AD returns the derivative of the branch actually taken, correct almost everywhere; at kinks of abs, relu and max the returned value is a framework convention (a subgradient or one-sided derivative), not the derivative
Bilevel Hypergradient: d/dlambda L_val(w*(lambda)) = -grad_w L_val**T (H_w)**(-1) d(grad_w L_train)/dlambda with H_w the training Hessian at w*; solved by conjugate gradient or Neumann series (Lorraine et al.)
Forward-Mode Gradients (no backprop, Baydin et al. 2022): sample v ~ N(0, I) and use (grad f . v) v as unbiased gradient estimator, unbiased because E[v v**T] = I; variance grows linearly with dimension

Reverse-Mode Adjoint Rules for Primitives:

| Primitive (forward) | Adjoint (reverse) update |
|---|---|
| **Scalar primitives** | |
| z = x + y | x_bar += z_bar; y_bar += z_bar |
| z = x * y | x_bar += z_bar*y; y_bar += z_bar*x |
| z = x / y | x_bar += z_bar/y; y_bar -= z_bar*x/y**2 |
| z = x**a (a constant) | x_bar += z_bar*a*x**(a-1) |
| z = exp(x) | x_bar += z_bar*z |
| z = log(x) | x_bar += z_bar/x |
| z = sin(x) | x_bar += z_bar*cos(x) |
| z = tanh(x) | x_bar += z_bar*(1 - z**2) |
| z = sigma(x) logistic | x_bar += z_bar*z*(1 - z) |
| z = max(x, y) | gradient flows to the larger argument (ties: convention, often split or first argument) |
| z = sqrt(x) | x_bar += z_bar/(2*z), singular at x = 0 |
| **Matrix primitives** | |
| C = A B | A_bar += C_bar B**T; B_bar += A**T C_bar |
| C = A**T | A_bar += C_bar**T |
| y = A x | A_bar += y_bar x**T; x_bar += A**T y_bar |
| s = trace(A) | A_bar += s_bar * I |
| s = log det A | A_bar += s_bar * A**(-T) |
| s = det A | A_bar += s_bar * det(A) * A**(-T) |
| s = norm(A, Frobenius) | A_bar += s_bar * A / s |
| B = A**(-1) | A_bar += -B**T B_bar B**T |
| softmax y = softmax(x) | x_bar = y o (y_bar - dot(y, y_bar)) |
| log-sum-exp s = log sum_i exp(x_i) | x_bar_i = s_bar * softmax(x)_i |
| y = x / norm(x) | x_bar = (y_bar - dot(y, y_bar) y)/norm(x) |
| **Control and structure** | |
| gather y_i = x_(idx_i) | x_bar scatter-adds y_bar at idx (duplicate indices accumulate) |
| sort | adjoint is the inverse permutation applied to y_bar |
| convolution y = w * x | w_bar = correlation of x with y_bar; x_bar = full correlation of y_bar with w |
| ODE solve (neural ODE) | adjoint ODE integrated backwards with the state (Chen et al. 2018) |
| fixed-point layer | solve w = y_bar + (dT/dx)**T w, x_bar = (dT/dtheta)**T w |

Complex-Step, Multicomplex and Related Derivative Rules:

Complex-Step Derivative: f'(x) ~ Im(f(x + i*h))/h, error (h**2/6)*f'''(x) + O(h**4) for real-analytic f; no subtractive cancellation, so h can be 1e-20 and the result is accurate to machine precision (Lyness-Moler 1967, Squire-Trapp 1998; machine-checked)
Complex-Step Error Constant: f(x + i h) = f(x) + i h f'(x) - h**2 f''(x)/2 - i h**3 f'''(x)/6 + ..., hence Im f(x+ih)/h = f'(x) - h**2 f'''(x)/6 + O(h**4) (checked with exp: error 0.004528 vs predicted 0.004530 at h = 0.1)
Complex-Step Real Part: Re f(x + i h) = f(x) - h**2 f''(x)/2 + O(h**4), so f(x) and f'(x) come from one complex evaluation
Complex-Step Validity: f must be analytic in a neighbourhood and implemented with complex-safe operations; abs, conj, real, imag and comparison must be replaced (use sign-aware abs: abs(x) = x*sign(Re x)); atan2 and max need care
Complex-Step Gradient: grad_i f = Im f(x + i h e_i)/h, one complex evaluation per coordinate, no truncation at the 1e-20 level
Complex-Step Second Derivative is Not Subtraction-Free: f''(x) ~ 2*(f(x) - Re f(x + i h))/h**2 suffers cancellation, so use hyper-dual numbers or multicomplex numbers for second order
Complex-Step Jacobian-Vector Product: J(x) v ~ Im f(x + i h v)/h for real vector direction v
Multicomplex Numbers (Lantoine-Russell-Dargent): C_n defined by C_n = C_(n-1) + i_n C_(n-1) with i_n**2 = -1 commuting imaginary units; the coefficient of i_1 i_2 ... i_n in f(x + h*i_1 + ... + h*i_n) divided by h**n equals the n-th derivative to machine precision (no cancellation)
Multicomplex Second Derivative: f''(x) = Im_(12) f(x + h*i_1 + h*i_2)/h**2 where Im_(12) extracts the i_1 i_2 component (bicomplex number), h can again be tiny
Bicomplex Algebra Facts: bicomplex numbers z_1 + i_2 z_2 with i_1, i_2 commuting and i_1 i_2 = j, j**2 = +1, zero divisors (1 +- j)/2 are idempotent; the idempotent representation turns f into two complex evaluations
Complex-Step Sensitivity Applications: CFD derivatives (Anderson-Nielsen), finite-element shape sensitivity, FMU parameter sensitivity; results match AD to roundoff when code is complex-safe
Complex-Step versus Dual Numbers: complex-step is forward mode with eps replaced by a small imaginary h and the nilpotent property approximated (h**2 negligible), whereas dual numbers are exact; complex-step needs only existing complex arithmetic
Taylor Series Method for Derivatives (Cauchy Integral Formula): f**(k)(x)/k! = (1/(2*pi*i)) integral over a circle(f(z)/(z - x)**(k+1) dz) ~ (1/(N*r**k)) sum_(m=0..N-1) f(x + r*e**(2*pi*i*m/N)) * e**(-2*pi*i*k*m/N) (Lyness-Moler); error O(r**N) for functions analytic in a disc
Lyness-Moler Numerical Differentiation: derivatives of analytic functions via the discrete Cauchy integral on a circle; accuracy decays like (r/R)**N with R the distance to the nearest singularity
Fornberg Complex-Plane Derivative Formulas: complex nodes on a circle allow derivatives of any order with error decaying geometrically in the number of nodes (Fornberg 1981, 'Numerical differentiation of analytic functions')

Finite Differences Beyond Polynomial Exactness:

Richardson Extrapolation of Central Difference: D(h) = (f(x+h) - f(x-h))/(2h) = f' + c_2 h**2 + c_4 h**4 + ...; R_1 = (4 D(h/2) - D(h))/3 has error O(h**4); R_j = (4**j R_(j-1)(h/2) - R_(j-1)(h))/(4**j - 1) has error O(h**(2j+2)) (machine-checked for sin, error 3.6e-3 -> 1.8e-6 -> 1.1e-10)
Neville-Aitken Tableau for Derivatives (Ridders 1982): extrapolate D(h/c**k) with c > 1 (typically 1.4 or 2), the table is built by A(k,j) = (c**(2j) A(k,j-1) - A(k-1,j-1))/(c**(2j) - 1), error estimate is the larger of successive differences; Ridders' method returns a derivative estimate with an error bound
Fornberg Algorithm (1988): weights c_(j,m)(z) for the m-th derivative at z on arbitrary nodes x_0..x_n by recursion on node count; closed under adding nodes; reproduces classical formulas, e.g. nodes -2..2 give d/dx weights (1/12, -2/3, 0, 2/3, -1/12) and d2/dx2 weights (-1/12, 4/3, -5/2, 4/3, -1/12) (machine-checked)
Forward Difference Weights (4 nodes, d/dx, h = 1): (-11/6, 3, -3/2, 1/3) with error -(h**3/4) f''''(x); machine-checked via Fornberg
Order of a Stencil with n Nodes for the m-th Derivative: polynomial exactness up to degree n - 1 gives order at least n - m; a symmetric stencil gains one extra order when m is even (three-point second derivative has order 2 = n - m + 1)
Exponential Fitting Difference (Gautschi, Ixaru): the central difference exact for e**(w*x) and e**(-w*x) is f'(x) ~ (w*h/sinh(w*h)) * (f(x+h) - f(x-h))/(2h) (machine-checked: error 4e-16 vs 0.045 for the plain difference at w = 3, h = 0.1)
Trigonometrically Fitted Difference: replace w by i*omega: f'(x) ~ (omega*h/sin(omega*h)) * (f(x+h) - f(x-h))/(2h), exact for sin(omega*x), cos(omega*x), omega*h not a multiple of pi
Exponential Fitting Second Difference: f''(x) ~ (w**2) * (f(x+h) - 2 f(x) + f(x-h))/(2*(cosh(w*h) - 1)), exact for e**(+-w*x) and constants
Mixed Fitting (Coleman-Ixaru, Vanden Berghe): stencil weights depend on the frequency parameter z = w*h, fitted to the basis {1, x, ..., x**K, e**(+-w*x), x e**(+-w*x)}; reduces to the classical weights as z -> 0
Differentiation by Polynomial and Rational Interpolation (Berrut): f'(x_j) ~ D_j(r) with D the differentiation matrix of the barycentric rational interpolant (see rational differentiation matrices)
Savitzky-Golay Style Local Least-Squares Derivative: fit a local model by least squares on 2m+1 equispaced points and differentiate; non-polynomial bases (exponential, Gaussian) give a different filter
Richardson Order Doubling for Fractional Differences: Grunwald-Letnikov differences have the expansion D_h**alpha f = D**alpha f + c_1 h + c_2 h**2 + ... (Lubich, Zhao-Deng), so extrapolation of the form 2 D_(h/2) - D_h gives O(h**2)
Step Size Selection (Gill-Murray-Saunders-Wright, Stepleman-Winarsky): optimal forward-difference step h ~ sqrt(eps_mach)*(1 + abs(x)), central difference h ~ eps_mach**(1/3)*(1 + abs(x)); error ~ eps_mach**(1/2) and eps_mach**(2/3) of the scale of f and its derivatives
Total Error of a Difference Quotient: truncation c*h**p*M plus rounding ~ eps_mach*abs(f)/h; minimised at h* ~ (eps_mach*abs(f)/(p*c*M))**(1/(p+1))

SPH Kernel Gradient Rules:

SPH Interpolant: A(r) ~ sum_j V_j A_j W(r - r_j, h) with V_j = m_j/rho_j; kernel W(r, h) = h**(-d) w(norm(r)/h), integral W dV = 1, W -> delta(r) as h -> 0, W even and non-negative (usually)
SPH Gradient (Difference Form): grad A_i ~ sum_j V_j (A_j - A_i) grad_i W_ij, exact for constants (machine-checked: 1.0216 vs exact 1 for sin at x = 0 with h = 1.3 dx, 1D cubic spline)
SPH Gradient (Summation Form): grad A_i ~ sum_j V_j A_j grad_i W_ij, not exact for constants since sum_j V_j grad W_ij != 0 near boundaries or on disordered particles
SPH Gradient (Symmetric, Momentum-Conserving Form): grad A_i ~ rho_i sum_j m_j (A_i/rho_i**2 + A_j/rho_j**2) grad_i W_ij; antisymmetry grad_i W_ij = - grad_j W_ji guarantees pairwise momentum conservation
SPH Gradient Identities: grad_i W_ij = -grad_j W_ji = (r_ij/norm(r_ij)) * dW/dr; (W'(r) for the kernel profile) and grad_i W_ij points along r_ij
SPH Laplacian (Brookshaw): Delta A_i ~ 2 * sum_j V_j (A_i - A_j) * (r_ij . grad_i W_ij)/(norm(r_ij)**2) (second derivatives from first-derivative kernel, avoiding W'' noise)
SPH Divergence and Curl: div v_i ~ -sum_j V_j (v_i - v_j) . grad_i W_ij, curl v_i ~ -sum_j V_j (v_i - v_j) x grad_i W_ij (difference forms)
SPH Pressure Acceleration (Standard): dv_i/dt = - sum_j m_j (p_i/rho_i**2 + p_j/rho_j**2) grad_i W_ij, conserves linear and angular momentum exactly for symmetric pair forces
SPH Density by Summation: rho_i = sum_j m_j W_ij; continuity form d rho_i/dt = sum_j m_j (v_i - v_j) . grad_i W_ij (conserves mass, drifts near free surfaces)
Kernel Consistency Moments: zeroth moment sum_j V_j W_ij = 1, first moment sum_j V_j (r_j - r_i) W_ij = 0, second moment = h**2 * sigma_2 * I with sigma_2 = integral(u**2 w) ; continuous kernel with even w gives O(h**2) interpolation error
Kernel Gradient Consistency: continuous identity integral (r' - r) (x) grad_r W(r - r') dV' = +I (integration by parts of the unit-integral condition), which makes the difference-form gradient exact for linear fields; particle sums reproduce it only for regular particle distributions
Kernel Normalisation Constants, Cubic Spline (support 2h, M4): w(q) = sigma*(1 - 3q**2/2 + 3q**3/4) for 0 <= q < 1, sigma*(2 - q)**3/4 for 1 <= q < 2; sigma = 2/3 (1D), 10/(7*pi) (2D), 1/pi (3D) (machine-checked by quadrature)
Kernel Normalisation, Quintic Spline (support 3h, M6): w(q) = sigma*((3 - q)**5 - 6*(2 - q)**5 + 15*(1 - q)**5) with the second and third terms active for q < 2 and q < 1; sigma = 1/120 (1D), 7/(478*pi) (2D), 1/(120*pi) (3D) (3D machine-checked)
Kernel Normalisation, Gaussian: w(q) = sigma*exp(-q**2), sigma = pi**(-d/2) (machine-checked d = 1, 2, 3); support infinite, truncated at q ~ 3-4
Kernel Normalisation, Wendland C2 (support 2h): w(q) = sigma*(1 - q/2)**4*(2*q + 1) for q < 2; sigma = 3/4 (1D), 7/(4*pi) (2D), 21/(16*pi) (3D) (machine-checked)
Kernel Normalisation, Wendland C4 3D (support 2h): w(q) = (495/(256*pi))*(1 - q/2)**6*(35*q**2/12 + 3*q + 1), q < 2 (machine-checked)
Wendland Kernels and Pairing Instability: B-spline kernels have a Fourier transform with negative parts and develop pairing instability once the neighbour number exceeds a kernel-dependent threshold (about 58 in 3D for the cubic spline, Dehnen-Aly 2012); Wendland kernels have non-negative Fourier transforms and avoid it
Kernel Derivative Radial Profile, Cubic Spline: dw/dq = sigma*(-3q + 9q**2/4) for q < 1 and -(3/4) sigma*(2 - q)**2 for 1 <= q < 2; note dw/dq(0) = 0, kernel gradient vanishes at the centre (causes clumping under tension)
Kernel Gradient Bias on Disordered Particles: error of the difference form is O(h**2) + O(delta/h) with delta mean spacing (the second term comes from particle disorder), so h must scale slower than delta (h/delta -> infinity) for convergence (Quinlan-Basa-Lastiwka)
Zeroth-Order Corrected Interpolant (Shepard-normalised SPH): A_i ~ sum_j V_j A_j W_ij / sum_j V_j W_ij, reproduces constants near boundaries
First-Order Corrected Gradient (Randles-Libersky, Bonet-Lok): grad A_i ~ L_i sum_j V_j (A_j - A_i) grad_i W_ij with the correction matrix L_i = (sum_j V_j (r_j - r_i) (x) grad_i W_ij)**(-1); exact for linear fields (machine-checked in 1D: error reduced from 1.9e-2 to -3.4e-3 on random particles)
Corrected Kernel Gradient (Bonet-Lok): grad~ W_ij = L_i grad_i W_ij loses the antisymmetry grad~_i W_ij = - grad~_j W_ji, so momentum conservation is lost unless the symmetric correction (L_i + L_j)/2 or a conservative formulation is used
Shepard plus MLS Corrected SPH (Dilts (MLSPH)): corrected kernel W~_ij = (b_0 + b_1 . (r_i - r_j)) W_ij with b from moment conditions; exact reproduction of linear polynomials, gradient exact for linear fields
Finite Particle Method (Liu-Liu): Taylor expand A to order 2 and solve for A, grad A, grad grad A simultaneously from kernel moment equations; consistency up to second order, but the matrix may become singular
Boundary Deficiency of Kernel Gradient Sums: sum_j V_j grad_i W_ij vanishes in the interior of a regular lattice but not near a free surface or in a disordered distribution; this residual is what difference-form gradients and renormalisation remove
SPH Consistency Order Table: zeroth-order corrected (Shepard) is C0-consistent; first-order corrected (MLS or renormalised gradient) is C1-consistent; uncorrected symmetric formulation is not even C0-consistent at the boundary; convergence additionally needs h/delta -> infinity
Smoothing Length Adaptation: h_i = eta*(m_i/rho_i)**(1/d) with eta ~ 1.2-1.3 and rho_i solved self-consistently (Springel-Hernquist, Price grad-h); the grad-h correction factor Omega_i = 1 - (dh_i/drho_i) sum_j m_j dW_ij/dh_i keeps energy conservation exact
Grad-h Equations of Motion (Springel-Hernquist, Monaghan): dv_i/dt = -sum_j m_j (P_i/(Omega_i*rho_i**2) grad_i W_ij(h_i) + P_j/(Omega_j*rho_j**2) grad_i W_ij(h_j)) from a variational derivation with Lagrangian L = sum_i m_i (v_i**2/2 - u_i)
Artificial Viscosity (Monaghan-Gingold): Pi_ij = (-alpha*c_ij*mu_ij + beta*mu_ij**2)/rho_ij with mu_ij = h*(v_ij . r_ij)/(norm(r_ij)**2 + 0.01*h**2) for v_ij . r_ij < 0, zero otherwise; beta = 2*alpha is the common choice
Tensile Instability (Swegle-Hicks-Attaway): negative-pressure stress states give unstable particle clumping when W'' is large; remedies: artificial stress (Monaghan 2000), Lagrangian kernel, stress-point
Kernel-Weighted Diffusion Operators: viscous term (Morris): 2*nu*sum_j (m_j/rho_j) (v_i - v_j) (r_ij . grad W_ij)/(r_ij**2 + 0.01 h**2), Cleary-Monaghan conduction, both from Brookshaw form
SPH Time-Step Conditions: dt <= C_cfl*h/v_sig with signal velocity v_sig = c_i + c_j - beta*mu_ij (C_cfl ~ 0.1-0.3), force condition dt <= C*sqrt(h/norm(a)), viscous condition dt <= C*h**2/nu (Monaghan, Price)

Moving Least Squares and Reproducing Kernel Particle Gradients:

Moving Least Squares Approximation (Lancaster-Salkauskas): u(x) ~ p(x)**T a(x) with a(x) minimising sum_j w((x - x_j)/h) (p(x_j)**T a - u_j)**2; a(x) = M(x)**(-1) P**T W(x) u with M = P**T W P; shape functions N_j(x) = p(x)**T M(x)**(-1) p(x_j) w_j(x)
MLS Polynomial Reproduction: sum_j N_j(x) p(x_j) = p(x) for all p in the basis (degree m), hence sum_j N_j = 1 and sum_j N_j x_j = x for m >= 1 (Kronecker delta property is lost)
MLS Derivative (Diffuse Derivative, Nayroles): (D u)(x) ~ p_x(x)**T a(x) taking derivatives of the basis only; cheap, O(h**m) accurate, consistent
MLS Full Derivative (Belytschko-Lu-Gu): D N_j = p_x**T M**(-1) p_j w_j + p**T (M**(-1))_x p_j w_j + p**T M**(-1) p_j w_(j,x) with (M**(-1))_x = -M**(-1) M_x M**(-1); exact derivatives of the MLS approximant
MLS Error: with weight support radius rho = c*h and polynomial degree m, norm(u - u^h, W**k) <= C h**(m+1-k) norm(u, W**(m+1)) for quasi-uniform nodes (Armentano-Duran, Levin 1998); minimum number of nodes in support >= dim P_m
MLS Weight Functions: Gaussian exp(-q**2/alpha**2), cubic spline, quartic (1-q**2)**2, Wendland; singular weights (w(0) = infinity) give interpolating MLS with Kronecker delta property
Element-Free Galerkin (Belytschko-Lu-Gu): Galerkin method with MLS shape functions; essential boundary conditions via Lagrange multipliers, penalty or Nitsche, background cells for integration
Reproducing Kernel Particle Method (Liu-Jun-Zhang): u(x) ~ sum_j N_j(x) u_j with N_j(x) = p(0)**T M(x)**(-1) p(x_j - x) w_h(x_j - x) V_j and M(x) = sum_j p(x_j - x) p(x_j - x)**T w_h(x_j - x) V_j; exactly reproduces polynomials up to the degree of p (sum_j N_j (x_j - x)**alpha = delta_(alpha,0))
RKPM Correction Function: C(x; x_j - x) = p(0)**T M(x)**(-1) p(x_j - x), N_j = C w_h V_j; same algebra as MLS with the basis centred at the evaluation point
Reproducing Condition (Continuous RKPM): integral K_h(x; x - y) p(y) dy = p(x) for p in P_m; the reproducing kernel is K_h = C(x; x - y) w_h(x - y)
Gradient of the RKPM Shape Function: D N_j = p(0)**T [ -M**(-1) (D M) M**(-1) p(x_j - x) + M**(-1) D(p(x_j - x)) ] w_h V_j + p(0)**T M**(-1) p(x_j - x) (D w_h) V_j, using D(M**(-1)) = -M**(-1) (D M) M**(-1)
Meshless Local Petrov-Galerkin (Atluri-Zhu): local weak forms over subdomains, MLS trial functions, test function from a different space (Heaviside, Gaussian), no background mesh
Generalised Moving Least Squares (Mirzaei-Schaback-Sarler): derivatives of u at x as sum_j a_j(x) u_j with a minimising the weighted energy subject to polynomial reproduction; closely related to RBF-FD stencils and to Davydov-Schaback optimal stencils
Optimal Stencils (Davydov-Schaback): min over stencil points and weights of the power-function error, nonlinear selection by greedy node choice; yields minimal local error for a given stencil budget
Smoothed Finite Difference on Scattered Data (Liszka-Orkisz GFDM): minimise sum_j w_j (u_j - u_0 - dx_j*u_x - dy_j*u_y - ...)**2 over Taylor coefficients, gives derivative stencils from a local weighted least-squares fit; weights w = 1/dist**p
Local Polynomial Regression Derivative Estimator: nu-th derivative from a local degree-p fit with bandwidth h has bias O(h**(p+1-nu)) (p - nu odd) and variance O(1/(n*h**(2*nu+1))); optimal h ~ n**(-1/(2p+3)) (Fan-Gijbels)

Wavelet Connection Coefficients and Wavelet Differentiation:

Connection Coefficient Definition (Beylkin, Latto-Resnikoff-Tenenbaum): Omega^d_k = integral(-inf..inf) phi**(d)(x) * phi(x - k) dx; general two-function form Gamma^(d1,d2)_k = integral phi**(d1)(x) phi**(d2)(x - k) dx
Connection Coefficients Refinement Equation: with phi(x) = sqrt(2) sum_i h_i phi(2x - i), Omega^d_k = 2**d * sum_(i,j) h_i h_j Omega^d_(2k + j - i) (machine-checked for D4 (d = 1) and D6 (d = 1, 2)); an eigenvalue problem with eigenvalue 2**(-d) of the matrix sum_(i,j) h_i h_j delta
Connection Coefficients Moment Normalisation: sum_k k**m * Omega^d_k = 0 for m < d and sum_k k**d * Omega^d_k = (-1)**d * d! (machine-checked for D6, d = 2: moments 0, 0, 2); fixes the scale of the eigenvector
Connection Coefficient Symmetry: Omega^d_(-k) = (-1)**d * Omega^d_k (odd d antisymmetric, even d symmetric)
Existence Condition: Omega^d exists when phi has enough Sobolev regularity (phi in H**s with roughly d < 2*s); D4 admits d = 1 only, D6 (Sobolev regularity about 1.09) admits d <= 2 (machine evidence: the d = 2 system for D4 has no solution, residual 0.26)
Support of Connection Coefficients: Omega^d_k = 0 for abs(k) >= 2N - 1 where the scaling filter has 2N taps; D4 uses k in -2..2, D6 uses k in -4..4
Differentiation in a Scaling Basis: if f = sum_k s_k phi(x - k) then the L2 projection of f' onto V_0 has coefficients d_l = sum_k Omega^1_(l-k) * s_k, i.e. the differentiation matrix is a banded Toeplitz matrix of connection coefficients (scaled by 2**(j*d) at resolution j)
Dilation of Connection Coefficients: for phi_(j,k)(x) = 2**(j/2) phi(2**j x - k), integral phi_(j,k)**(d) phi_(j,l) = 2**(j*d) * Omega^d_(l - k)
D4 First-Derivative Connection Coefficients: Omega^1_1 = -2/3, Omega^1_2 = 1/12, Omega^1_(-k) = -Omega^1_k, Omega^1_0 = 0, others 0 (machine-checked); coincide with the fourth-order central difference weights (1/12, -2/3, 0, 2/3, -1/12)
D6 First-Derivative Connection Coefficients: Omega^1_1 = -272/365, Omega^1_2 = 53/365, Omega^1_3 = -16/1095, Omega^1_4 = -1/2920, antisymmetric (machine-checked numerically to 1e-13 and identified as rationals)
D6 Second-Derivative Connection Coefficients: Omega^2_0 = -295/56, Omega^2_1 = 356/105, Omega^2_2 = -92/105, Omega^2_3 = 4/35, Omega^2_4 = 3/560, symmetric (machine-checked)
Triple Connection Coefficients (Latto-Tenenbaum): Lambda^(d1,d2,d3)_(k,l) = integral phi**(d1)(x) phi**(d2)(x - k) phi**(d3)(x - l) dx, needed to expand nonlinear terms like u*u_x in a scaling basis; solved from a similar linear system with refinement and moment constraints
Beylkin Standard and Non-Standard Forms of Operators: for a Calderon-Zygmund operator with kernel K(x, y), the wavelet matrix entries decay like (1 + abs(i - j))**(-(M+1)) for M vanishing moments, so the matrix is compressed to O(N) significant entries for fixed accuracy (Beylkin-Coifman-Rokhlin 1991); the non-standard form decouples scales
Wavelet-Galerkin Differentiation (Daubechies scaling functions): stiffness matrix of -u'' is the Toeplitz matrix of -Omega^2 (machine-checked values above); mass matrix is the identity for orthonormal phi; boundary conditions need fictitious domain, periodised or boundary-adapted wavelets
Deslauriers-Dubuc Interpolating Wavelet Differentiation: for interpolating scaling function of order 4 (cubic Lagrange refinement) the derivative at integer nodes equals the fourth-order central difference (1/12, -2/3, 0, 2/3, -1/12); order 2N interpolets give the order 2N central stencil
Deslauriers-Dubuc 4-Point Refinement: midpoint value (-f_(k-1) + 9 f_k + 9 f_(k+1) - f_(k+2))/16, reproduces cubic polynomials; refinement mask (-1/16, 0, 9/16, 1, 9/16, 0, -1/16)
Wavelet Optimised Finite Difference (Vasilyev-Paolucci, Holmstrom): adaptive grid from thresholded wavelet coefficients, derivatives from local polynomial interpolation on the adaptive grid; thresholding controls the number of active nodes with error proportional to the threshold
Wavelet Derivative in the Coefficient Domain (Haar): d/dx of the Haar wavelet is a pair of Dirac deltas, so Haar-wavelet differentiation is only meaningful weakly (distributionally); the derivative of a piecewise constant is a sum of deltas at jumps
Wavelet Thresholded Derivative Estimator (Donoho et al.): estimate f' by differentiating a thresholded wavelet reconstruction; minimax rms rate n**(-(s-1)/(2s+1)) for f in a Besov ball of smoothness s (the nu-th derivative loses nu smoothness units: n**(-(s-nu)/(2s+1)))
Wavelet-Vaguelette Decomposition (Donoho 1995): for K = d/dx one has K psi_(jk) = 2**j * v_(jk) with v_(jk) vaguelettes of the same localisation as wavelets, so differentiation amplifies scale j by 2**j (ill-posed of order one) and can be inverted or regularised scale by scale

Sinc and Barycentric Rational Differentiation Matrices:

Sinc Differentiation Matrix, First Order: delta^(1)_(jk) = d/dx sinc((x - k h)/h) at x = j h equals 0 for j = k and (-1)**(j-k)/(h*(j - k)) for j != k; skew-symmetric Toeplitz (machine-checked on exp(-x**2): -0.31624 vs -0.31620)
Sinc Differentiation Matrix, Second Order: delta^(2)_(jj) = -pi**2/(3*h**2), delta^(2)_(jk) = -2*(-1)**(j-k)/(h**2*(j - k)**2) for j != k; symmetric Toeplitz (machine-checked: 0.73776 vs 0.73779)
Sinc Differentiation Matrix, Order m: delta^(m)_(jk) = h**(-m) * d**m/dt**m sinc(t) at t = j - k (Stenger); explicit: delta^(0) = I, delta^(1), delta^(2) above, delta^(3) and higher by differentiating sinc
Sinc Derivative Error (Stenger): for f analytic in the strip abs(Im z) < d with f in the Hardy space H**1 of the strip, the m-th derivative of the truncated sinc interpolant has error O(h**(-m) * exp(-pi*d/h)) for fixed h; with N nodes and h = sqrt(pi*d/(alpha*N)) the rate is exp(-sqrt(pi*d*alpha*N))
Sinc Derivative under Conformal Map: for f on an interval (a, b) with phi(x) = ln((x - a)/(b - x)) and nodes x_k = (a + b*e**(k*h))/(1 + e**(k*h)), f'(x_j) ~ phi'(x_j) * sum_k delta^(1)_(jk) f(x_k) (machine-checked on x(1-x)e**x: 0.41218015 vs 0.41218032)
Sinc Second Derivative under Conformal Map: f''(x_j) ~ phi'(x_j)**2 * sum_k delta^(2)_(jk) f(x_k) + phi''(x_j) * sum_k delta^(1)_(jk) f(x_k) (product rule through f = F o phi)
Sinc Maps for Other Domains: infinite interval phi = x; half-line phi = ln(x) (or ln(sinh x)); (0, 1) phi = ln(x/(1-x)); double-exponential variants phi = ln(x + sqrt(1 + x**2)) etc. (see double-exponential chapter); each yields differentiation matrices through the chain rule
Sinc-Galerkin Method (Stenger, Lund-Bowers): Galerkin or collocation with sinc basis; discrete systems contain delta^(0), delta^(1), delta^(2) with diagonal weights; exponential convergence O(exp(-c*sqrt(N))) for analytic solutions with endpoint singularities
Barycentric Rational Interpolant: r(x) = sum_j w_j f_j/(x - x_j) divided by sum_j w_j/(x - x_j), interpolates f_j at each x_j for any nonzero weights w_j (Berrut, Trefethen)
Barycentric Differentiation Matrix, First Order: D_ij = (w_j/w_i)/(x_i - x_j) for i != j and D_ii = -sum_(j != i) D_ij, so r'(x_i) = (D f)_i (Schneider-Werner; machine-checked for Berrut and Floater-Hormann weights, error 1e-8; D annihilates constants)
Barycentric Differentiation Matrix, Second Order: D2_ij = 2*D_ij*(D_ii - 1/(x_i - x_j)) for i != j and D2_ii = -sum_(j != i) D2_ij (Baltensperger-Berrut, Welfert; machine-checked)
Barycentric Differentiation Matrix, General Order m: D_m = recursion D^(m)_ij = (m/(x_i - x_j)) * ((w_j/w_i) D^(m-1)_ii - D^(m-1)_ij) for i != j, D^(m)_ii = -sum_(j != i) D^(m)_ij (Tee, Schneider-Werner generalisation)
Berrut First Interpolant: weights w_j = (-1)**j (the Floater-Hormann member d = 0), rational interpolant with no real poles on any node set, convergence O(h) in the sup norm for bounded mesh ratio (Berrut 1988); convergence of the first derivative is not guaranteed by the d = 0 rate O(h**(d+1-k))
Floater-Hormann Interpolants: weights w_k = (-1)**(k-d) * sum_(i = max(k-d, 0) .. min(k, n-d)) binomial(d, k-i) on equispaced nodes (nodes 0..n); no real poles; interpolation error O(h**(d+1)) and k-th derivative error O(h**(d+1-k)) (Floater-Hormann 2007, Berrut-Floater-Klein 2011)
Barycentric Weights for Chebyshev Points: w_j = (-1)**j (times 1/2 at the two ends) for first and second kind Chebyshev nodes gives the polynomial interpolant; the same differentiation matrix formula yields the Chebyshev differentiation matrix
Barycentric Weights for Polynomial Interpolation: w_j = 1/prod_(k != j) (x_j - x_k) gives the Lagrange interpolant of degree n; differentiation matrix by the above formulas; condition number of D_m grows like n**(2m) on Chebyshev nodes
AAA-Based Differentiation (Nakatsukasa-Sete-Trefethen): AAA produces barycentric (support points z_j, values f_j, weights w_j) to 1e-13 relative tolerance; derivatives by the barycentric differentiation formulas; poles from a generalised eigenvalue problem
Rational Function Derivative Structure: if r = p/q with deg p = L, deg q = M then r' = (p' q - p q')/q**2 is rational of type [L + M - 1 / 2M]; r'' has poles of order 3 at simple poles; partial fractions: r = poly + sum_k a_k/(x - z_k) gives r' = poly' - sum_k a_k/(x - z_k)**2
Pade Approximation and Differentiation: the derivative of a Pade approximant [L/M]_f is in general not a Pade approximant of f' (derivatives of Pade tables do not commute); Pade approximants of f' are formed from the series of f'
Rational Spectral Collocation (Tee-Trefethen, Berrut-Baltensperger-Mittelmann): choose a rational (adaptive) map of Chebyshev nodes with poles near a boundary layer or singularity so that the differentiation matrix resolves features that polynomial interpolation does not
Chebyshev Differentiation Matrix Norm: the first-order Chebyshev matrix has norm O(N**2) and the m-th order matrix O(N**(2m)); rational interpolants with Chebyshev or equispaced nodes use the same barycentric formulas with different weights
Equispaced Polynomial Differentiation Instability (Runge): differentiation by the polynomial interpolant on equispaced nodes is exponentially ill-conditioned in N, while Floater-Hormann interpolants with fixed d have Lebesgue constants growing only like log N (times a 2**d-type constant) on equispaced nodes (Bos-De Marchi-Hormann-Klein)
Vector Fitting Derivatives (Gustavsen-Semlyen): r(s) = sum_k c_k/(s - a_k) + d + s*e; derivative of the rational model analytic from the pole-residue form: r'(s) = -sum_k c_k/(s - a_k)**2 + e
Loewner-Framework Derivative Data: tangential interpolation can include derivative data (Hermite Loewner), giving a descriptor system whose transfer function matches r(lambda_j) and r'(lambda_j)

Fractional Derivative Definitions and Identities:

Riemann-Liouville Fractional Integral: (I_a**alpha f)(t) = (1/Gamma(alpha)) * integral(a..t) (t - s)**(alpha - 1) f(s) ds for alpha > 0; semigroup I**alpha I**beta = I**(alpha + beta)
Riemann-Liouville Fractional Derivative: (D_a**alpha f)(t) = d**n/dt**n (I_a**(n - alpha) f)(t) with n = ceil(alpha); D**alpha I**alpha f = f; I**alpha D**alpha f = f - sum_(k=1..n) (D**(alpha-k) f)(a) (t - a)**(alpha - k)/Gamma(alpha - k + 1)
Caputo Fractional Derivative: (C D_a**alpha f)(t) = I_a**(n - alpha) f**(n)(t) with n = ceil(alpha); initial data are integer-order derivatives f**(k)(a), constants have derivative 0
Caputo versus Riemann-Liouville: D_RL**alpha f = D_C**alpha f + sum_(k=0..n-1) f**(k)(a) (t - a)**(k - alpha)/Gamma(k - alpha + 1); they coincide when f**(k)(a) = 0 for k < n
Grunwald-Letnikov Derivative: D**alpha f(t) = lim_(h->0) h**(-alpha) * sum_(k=0..floor((t-a)/h)) (-1)**k * binomial(alpha, k) * f(t - k h); equals Riemann-Liouville for f in C**n with suitable smoothness at a
Grunwald Weights Recurrence: g_0 = 1, g_k = g_(k-1) * (k - 1 - alpha)/k for g_k = (-1)**k binomial(alpha, k); for 0 < alpha < 1 all g_k < 0 for k >= 1 and sum_(k>=0) g_k = 0 (machine-checked, sum 6.5e-5 at 2e5 terms)
Power Function Rule: D_a**alpha (t - a)**p = Gamma(p + 1)/Gamma(p + 1 - alpha) * (t - a)**(p - alpha) for p > -1 (RL and, for p >= n, Caputo; machine-checked with Grunwald-Letnikov at alpha = 1/2, p = 2: 1.50422 vs 1.50451)
Derivative of a Constant: RL: D_a**alpha 1 = (t - a)**(-alpha)/Gamma(1 - alpha); Caputo: 0 (machine-checked: RL value 0.6715 at alpha = 0.4)
Exponential Rule (Liouville, a = -inf): D**alpha e**(lambda t) = lambda**alpha * e**(lambda t) for Re(lambda) > 0 (machine-checked with Grunwald-Letnikov: 1.2011 vs 1.2016)
Exponential from a Finite Lower Limit: RL, a = 0: D**alpha e**(lambda t) = t**(-alpha) * E_(1, 1-alpha)(lambda t); Caputo (0 < alpha < 1): lambda * t**(1-alpha) * E_(1, 2-alpha)(lambda t)
Mittag-Leffler Function: E_(alpha,beta)(z) = sum_(k>=0) z**k/Gamma(alpha*k + beta), alpha > 0; E_(1,1) = e**z, E_(2,1)(z**2) = cosh z, E_(1,2)(z) = (e**z - 1)/z, E_(2,2)(z**2) = sinh(z)/z, E_(1/2,1)(z) = e**(z**2) erfc(-z) (machine-checked)
Mittag-Leffler Relaxation: Caputo D**alpha y = -y, y(0) = 1, 0 < alpha <= 1 has the solution y = E_alpha(-t**alpha) (completely monotone) (machine-checked with Grunwald-Letnikov at alpha = 0.6); large-t tail E_alpha(-t**alpha) ~ t**(-alpha)/Gamma(1 - alpha)
Mittag-Leffler Asymptotics: for 0 < alpha < 1, E_alpha(-x) ~ sum_(k>=1) (-1)**(k+1) x**(-k)/Gamma(1 - alpha*k) as x -> +inf (alpha = 1/2: 1/(sqrt(pi) x) (1 - 1/(2 x**2)), machine-checked)
Fractional Laplace Transforms: L[I**alpha f] = s**(-alpha) F(s); L[D_RL**alpha f] = s**alpha F(s) - sum_(k=0..n-1) s**k (D**(alpha-k-1) f)(0); L[D_C**alpha f] = s**alpha F(s) - sum_(k=0..n-1) s**(alpha-k-1) f**(k)(0)
Fractional Fourier Symbol (Liouville-Weyl): F[D**alpha f](omega) = (i*omega)**alpha F[f](omega), with (i omega)**alpha = abs(omega)**alpha * exp(i*pi*alpha*sign(omega)/2)
Riesz Derivative: R**alpha f = -(1/(2 cos(pi*alpha/2))) * (D_+**alpha f + D_-**alpha f) for alpha != 1, symbol -abs(omega)**alpha; the negative of the fractional Laplacian (-Delta)**(alpha/2) in 1D
Marchaud Derivative: D**alpha f(x) = f(x)/(Gamma(1 - alpha) x**alpha) + (alpha/Gamma(1 - alpha)) integral(0..x) (f(x) - f(x - t))/t**(1+alpha) dt for 0 < alpha < 1 (a = 0); machine-checked for f = t**2, alpha = 1/2
Hadamard Finite-Part Form: for 0 < alpha < 1, D_RL**alpha f(t) = (1/Gamma(-alpha)) * f.p. integral(a..t) (t - s)**(-alpha - 1) f(s) ds
Abel Integral Equation: integral(0..x) f(t) (x - t)**(-alpha) dt = g(x), 0 < alpha < 1, has the solution f = (sin(pi*alpha)/pi) * d/dx integral(0..x) g(t) (x - t)**(alpha - 1) dt (machine-checked with f = 1)
Fractional Integration by Parts: integral(a..b) f(x) (I_(a+)**alpha g)(x) dx = integral(a..b) g(x) (I_(b-)**alpha f)(x) dx, alpha > 0
Fractional Leibniz Rule: D**alpha (f g) = sum_(k>=0) binomial(alpha, k) (D**(alpha-k) f) (D**k g) for f, g analytic on the interval
Non-Commutativity of Fractional Derivatives: D**alpha D**beta f = D**(alpha+beta) f - sum_(k=1..n) (D**(beta-k) f)(a) (t - a)**(-alpha-k)/Gamma(1 - alpha - k) with n = ceil(beta); the index law holds only under vanishing initial data conditions
Non-Locality and Memory Cost: evaluating D**alpha at N time levels with a full history costs O(N**2) operations and O(N) memory; FFT-convolution (Hairer-Lubich-Schlichtkrull) gives O(N log**2 N), sum-of-exponentials fast L1 (Jiang-Zhang-Zhang-Zhang) O(N log N)-type cost
Riemann-Liouville Derivative of Power Series Terms: D**alpha sum_k a_k (t - a)**(k + mu) = sum_k a_k Gamma(k + mu + 1)/Gamma(k + mu + 1 - alpha) (t - a)**(k + mu - alpha), termwise for convergent series with mu > -1
Weyl Derivative Scaling: for g(t) = f(c*t) with c > 0, D**alpha g(t) = c**alpha * (D**alpha f)(c*t) (Liouville-Weyl derivative with lower limit -inf); it commutes with translations
Fractional Laplacian (Integral Definition): (-Delta)**s u(x) = C_(d,s) PV integral(R**d) (u(x) - u(y))/norm(x - y)**(d + 2s) dy with C_(d,s) = 4**s Gamma(d/2 + s)/(pi**(d/2) abs(Gamma(-s))), 0 < s < 1; Fourier symbol norm(k)**(2s); machine-checked d = 1, s = 1/2, u = e**(-x**2): value 2/sqrt(pi) at 0
Caffarelli-Silvestre Extension: (-Delta)**s u(x) = -c_s lim_(y->0+) y**(1-2s) d/dy U(x, y) where U solves div(y**(1-2s) grad U) = 0 on R**d x (0, inf) with U(x, 0) = u(x); turns the non-local operator into a local degenerate elliptic problem
Fractional Laplacian by Matrix Transfer (Ilic-Liu-Turner-Anh): (-Delta)**s ~ A**s with A the standard discrete Laplacian; A**s computed by Lanczos, rational approximation or eigen-decomposition
Fractional Laplacian by Finite Differences (Huang-Oberman): (-Delta)**s u(x_i) as a weighted sum of second differences over all grid distances plus an analytic tail integral; consistent with first-order or higher accuracy depending on smoothness of u
Riesz Potential: (I**alpha f)(x) = (1/gamma_(d,alpha)) integral f(y) norm(x - y)**(alpha - d) dy, gamma_(d,alpha) = pi**(d/2) 2**alpha Gamma(alpha/2)/Gamma((d - alpha)/2), 0 < alpha < d; Fourier symbol norm(k)**(-alpha)

Numerical Fractional Differentiation Schemes:

Grunwald-Letnikov Finite Difference: D**alpha f(t_n) ~ h**(-alpha) * sum_(k=0..n) g_k f(t_(n-k)), first-order accurate O(h) for smooth f with f(a) = 0 (machine-checked, errors 2.8e-4 for N = 2000, alpha = 1/2)
Shifted Grunwald Formula (Meerschaert-Tadjeran): D**alpha f(x) ~ h**(-alpha) sum_(k=0..N+p) g_k f(x - (k - p) h) with shift p = 1 for 1 < alpha <= 2; gives unconditionally stable implicit schemes for fractional diffusion
Lubich Fractional Linear Multistep Methods: weights w_k from the power series of (delta(z))**alpha with delta(z) = sum_(j=1..p) (1/j) (1 - z)**j (BDF generating function); order p <= 6; the p = 1 case is Grunwald-Letnikov; order p needs correction terms unless f(0) = ... = f**(p-1)(0) = 0
L1 Scheme (Oldham-Spanier, Lin-Xu): for 0 < alpha < 1: C D**alpha f(t_n) ~ (h**(-alpha)/Gamma(2 - alpha)) * sum_(k=0..n-1) b_k (f(t_(n-k)) - f(t_(n-k-1))), b_k = (k+1)**(1-alpha) - k**(1-alpha); error O(h**(2-alpha)) for f in C**2 (machine-checked: 1.504448 vs 1.504506 for t**2 at n = 400)
L2 and L1-2 Schemes (Gao-Sun-Zhang, Lv-Xu): quadratic interpolation of f; L1-2 for Caputo 0 < alpha < 1 has error O(h**(3-alpha)); L2 for 1 < alpha < 2 error O(h**(3-alpha))
L2-1 Sigma Scheme (Alikhanov): second-order scheme for Caputo 0 < alpha < 1 at the shifted point t_(n-1+sigma) with sigma = 1 - alpha/2; error O(h**2) and unconditionally stable for fractional diffusion
Fractional Adams-Bashforth-Moulton (Diethelm-Ford-Freed): Caputo IVP D**alpha y = f(t, y), 0 < alpha: predictor y_(n+1)^P = sum_k y_0**(k) t**k/k! + (1/Gamma(alpha)) sum_j b_(j,n+1) f(t_j, y_j), corrector with trapezoid weights; error O(h**min(2, 1 + alpha))
Convolution Quadrature (Lubich): integral(0..t_n) k(t_n - s) f(s) ds ~ sum_(j=0..n) w_(n-j) f(t_j) with generating function sum_n w_n z**n = K(delta(z)/h), K the Laplace transform of the kernel k; for K(s) = s**(-alpha) gives fractional integration of order p when delta is a BDF-p symbol
Diffusive Representation (Montseny, Matignon, Haddar): for 0 < alpha < 1, (I**alpha f)(t) = (sin(pi alpha)/pi) integral(0..inf) theta**(-alpha) phi(t, theta) dtheta with d phi/dt = -theta phi + f, phi(0, theta) = 0; the kernel check: (sin(pi alpha)/pi) Gamma(1 - alpha) = 1/Gamma(alpha)
Laplace-Domain Diffusive Identity: s**alpha = (sin(pi alpha)/pi) integral(0..inf) u**(alpha - 1) s/(s + u) du for 0 < alpha < 1 and s not on the negative real axis (machine-checked: 1.41421356 vs sqrt(2) at s = 2, alpha = 1/2)
Diffusive Realisation by Quadrature: replace the theta-integral by a Gauss-Jacobi or logarithmic (exp-sinh) rule with M nodes theta_m, weights c_m, giving a finite ODE system phi_m' = -theta_m phi_m + f with memory O(M) and error decaying exponentially in M for exp-sinh rules (Birk-Song, Diethelm, Yuan-Agrawal)
Yuan-Agrawal Caputo Representation: for 0 < alpha < 1, D_C**alpha f(t) = integral(0..inf) mu(omega) z(omega, t) d omega with z' = -omega**2 z + f'(t), z(omega, 0) = 0, mu(omega) = (2 sin(pi*alpha)/pi) * omega**(2*alpha - 1) (diffusive representation with theta = omega**2 applied to I**(1-alpha) f')
Oustaloup Recursive Approximation: for omega in [omega_b, omega_h], s**alpha ~ omega_h**alpha * prod_(k=-N..N) (s + omega_k')/(s + omega_k) with omega_k' = omega_b (omega_h/omega_b)**((k + N + (1 - alpha)/2)/(2N + 1)), omega_k = omega_b (omega_h/omega_b)**((k + N + (1 + alpha)/2)/(2N + 1)); interlaced zeros and poles with constant phase slope alpha*pi/2 (machine-checked, alpha = 1/2, N = 4, band [1e-2, 1e2]: gain error <= 1% in 0.3 <= omega <= 5, phase error <= 0.03 rad there)
Oustaloup Pole-Zero Ratio: zero-to-pole ratio of consecutive pairs is (omega_h/omega_b)**(1/(2N+1)); the number of poles and zeros is 2N + 1 each, order of the rational model 2N + 1
Oustaloup Approximation Properties: gain alternates around alpha*20 dB/decade straight line with ripple decreasing in N; outside the band the model reverts to integer slopes 0 and 1; used in CRONE control and fractional PID implementation
CRONE Control (Commande Robuste d'Ordre Non Entier, Oustaloup): robustness through a fractional-order open-loop transfer function (s/omega_u)**(-n) with non-integer n, giving iso-damping (constant phase margin) around the gain crossover; three generations with increasing generality
Matsuda-Fujii Continued Fraction Approximation: s**alpha approximated by a continued fraction from interpolation at logarithmically spaced frequencies; matches the value exactly at the sampling frequencies, rational of type [N/N]
Carlson Iteration for s**(1/q): H_i = H_(i-1) * ((q - 1) H_(i-1)**q + (q + 1) G)/((q + 1) H_(i-1)**q + (q - 1) G), converging to G**(1/q); q = 2 is Halley's iteration for square roots (cubic convergence); Carlson-Halijak rational approximations for fractional order operators
Pade Approximation of (1 + x)**alpha: [1/1] = (1 + (1 + alpha) x/2)/(1 + (1 - alpha) x/2) with error O(x**3) (machine-checked at alpha = 1/2); diagonal Pade of 2F1(-alpha, 1; 1; -x)-type families are the Pade approximants of binomial series; used for s**alpha with s = 1 + x around s = 1
Tustin and Al-Alaoui Discretisation of s**alpha: (2/T)**alpha ((1 - z**(-1))/(1 + z**(-1)))**alpha expanded by power series or continued fraction expansion (CFE) in z**(-1); Al-Alaoui takes the weighted mix of Euler and Tustin generating functions for better phase behaviour
Best Rational Approximation of x**alpha on [0, 1] (Stahl): the minimal sup error of type (n, n) satisfies E_n ~ 4**(1+alpha) * abs(sin(pi*alpha)) * exp(-2*pi*sqrt(alpha*n)) as n -> infinity (Stahl 2003, Gonchar-Rakhmanov type); square root case alpha = 1/2 has Zolotarev representation
Sinc Approximation of Fractional Operators (Baumann-Stenger 2010): sinc-based approximations of Riemann-Liouville and Caputo integrals and derivatives, with exponential convergence for data analytic in a strip
Fractional Differentiation Matrices (Haar, Chebyshev, Legendre, Walsh operational matrices): I**alpha phi(t) ~ P**alpha phi(t) for a block-pulse or Haar vector phi; for block-pulse functions with step h: P**alpha = (h**alpha/Gamma(alpha + 2)) * Toeplitz(1, xi_1, xi_2, ...) with xi_k = (k+1)**(alpha+1) - 2 k**(alpha+1) + (k-1)**(alpha+1), first entry 1
Fractional Pseudospectral Integration (Hale-Townsend): the Riemann-Liouville integral maps suitably weighted Jacobi polynomials to Jacobi polynomials of shifted parameters with explicit coefficients, giving sparse or banded fractional integration operators in a suitable Jacobi basis
Fractional Derivative of a Sampled Signal by FFT: for periodic signals, D**alpha f = F**(-1)[(i omega_k)**alpha F f], exact for band-limited periodic f; for non-periodic f the Gibbs and wraparound error is O(1/N)
Variable-Order Fractional Derivative (Samko-Ross, Coimbra): D**(alpha(t)) f with order a function of time; several non-equivalent definitions (Samko-Ross type: integral over (t - s)**(-alpha(t))); numerical via variable-order Grunwald weights g_k(t_n) = (-1)**k binomial(alpha(t_n), k)
Distributed-Order Derivative: integral(0..1) c(alpha) D**alpha f d alpha, discretised by Gauss-Legendre in alpha; Laplace symbol integral c(alpha) s**alpha d alpha used for ultraslow diffusion with c(alpha) = delta-sum or 1
Tempered Fractional Derivative: D**(alpha,lambda) f = e**(-lambda t) D**alpha (e**(lambda t) f) (RL form); Laplace symbol (s + lambda)**alpha - lambda**alpha for the Caputo-type version
Prabhakar Derivative: kernel e_(alpha,beta)**gamma(t) = t**(beta-1) E_(alpha,beta)**gamma(omega t**alpha) with the three-parameter Mittag-Leffler function E**gamma_(alpha,beta)(z) = sum_k (gamma)_k z**k/(Gamma(alpha k + beta) k!); Laplace transform s**(alpha*gamma - beta)/(s**alpha - omega)**gamma
Atangana-Baleanu and Caputo-Fabrizio Derivatives: non-singular kernel derivatives; Caputo-Fabrizio: (M(alpha)/(1 - alpha)) integral f'(s) exp(-alpha (t - s)/(1 - alpha)) ds; Atangana-Baleanu: (B(alpha)/(1 - alpha)) integral f'(s) E_alpha(-alpha (t - s)**alpha/(1 - alpha)) ds, 0 < alpha < 1 (controversial as true fractional operators)
Hilfer Derivative: D_(a)**(alpha,beta) = I**(beta(1-alpha)) d/dt I**((1-beta)(1-alpha)), 0 < alpha < 1, 0 <= beta <= 1; interpolates RL (beta = 0) and Caputo (beta = 1) derivatives
Hadamard and Erdelyi-Kober Fractional Operators: Hadamard fractional integral (1/Gamma(alpha)) integral(a..t) (ln(t/s))**(alpha-1) f(s) ds/s; Erdelyi-Kober: (I**(alpha,eta) f)(x) = (x**(-alpha-eta)/Gamma(alpha)) integral(0..x) t**eta (x - t)**(alpha-1) f(t) dt; both are conjugate to RL by dilation or power substitution

Stochastic Gradient Estimator Rules:

Score Function (REINFORCE, Likelihood Ratio) Estimator: grad_theta E_(x ~ p_theta)[f(x)] = E[f(x) * grad_theta log p_theta(x)] under regularity (p_theta differentiable in theta, interchange of derivative and integral, support independent of theta); unbiased, needs only samples and the score (machine-checked: 1.4024 vs 1.4 for f = x**2, N(theta, 1), theta = 0.7)
Score of the Gaussian Family: for N(mu, sigma**2): d log p/d mu = (x - mu)/sigma**2, d log p/d sigma = ((x - mu)**2 - sigma**2)/sigma**3; for N(mu, Sigma): d log p/d mu = Sigma**(-1) (x - mu)
Zero-Mean Score Identity: E_(p_theta)[grad_theta log p_theta(x)] = 0, so any baseline b independent of x can be subtracted: E[(f(x) - b) * score] is still unbiased (machine-checked with b = E f)
Optimal Constant Baseline: b* = E[f(x) * norm(score)**2]/E[norm(score)**2] minimises the total variance of the score-function estimator (Greensmith-Bartlett-Baxter, per-component version has b_i)
Leave-One-Out (RLOO) Baseline: for K samples, b_k = (1/(K-1)) * sum_(j != k) f(x_j); the resulting estimator (1/K) sum_k (f(x_k) - b_k) score_k is unbiased (Kool et al., Mnih-Rezende VIMCO)
Importance-Weighted Score Function: grad_theta E_p[f] = E_q[f(x) * (p_theta(x)/q(x)) * grad log p_theta(x)] for a fixed proposal q with q > 0 wherever p_theta f != 0; allows reusing samples across theta
Policy Gradient Theorem (Sutton et al.): grad_theta J(theta) = E[sum_(t>=0) gamma**t * grad log pi_theta(a_t given s_t) * Q**pi(s_t, a_t)] for discounted return; any state-value baseline V(s_t) can be subtracted (advantage form)
Generalised Advantage Estimator (Schulman et al.): A_t = sum_(l>=0) (gamma*lambda)**l * delta_(t+l) with delta_t = r_t + gamma V(s_(t+1)) - V(s_t); lambda = 1 gives unbiased Monte Carlo return minus baseline, lambda = 0 gives one-step TD (low variance, biased)
Pathwise (Reparameterisation) Estimator: if x = g(eps, theta) with eps ~ q independent of theta then grad_theta E[f(x)] = E[grad_x f(g(eps, theta)) * d g/d theta]; needs f differentiable (a.e. and Lipschitz) (machine-checked: 1.4010 vs 1.4)
Location-Scale Reparameterisation: x = mu + sigma*eps, eps ~ q fixed; d x/d mu = 1, d x/d sigma = eps; for a multivariate normal x = mu + L eps with Sigma = L L**T, d x/d L = eps (x) I, a Cholesky-factor gradient
Inverse-CDF Reparameterisation: x = F_theta**(-1)(u), u ~ U(0, 1), then d x/d theta = -(dF_theta(x)/d theta)/p_theta(x) (implicit differentiation of F_theta(x) = u)
Implicit Reparameterisation Gradients (Figurnov-Mohamed-Mnih): for any distribution with differentiable CDF F(x; theta), dx/dtheta = -(dF/dtheta)/(dF/dx) at fixed noise; applies to Gamma, Beta, Dirichlet, von Mises, Student-t where explicit inverse CDF is unavailable
Rejection-Sampling Reparameterisation (Naesseth-Ruiz-Linderman-Blei): sample eps by rejection from a reparameterisable proposal; the gradient is the pathwise term plus a correction term from the dependence of the accepted-sample density on theta (score of the proposal-to-target ratio), and both terms are unbiased
Pathwise Failure for Discontinuous Integrands: if f has jumps (indicator, argmax, step) then the pathwise gradient misses the jump contribution and is biased; score-function or smoothed-perturbation corrections are required
Variance Comparison: pathwise estimators usually have much lower variance than score-function estimators for smooth f; score-function variance scales with the variance of f and the squared score norm, pathwise with variance of grad f
Measure-Valued (Weak) Derivative Estimator (Pflug, Heidergott-Vazquez-Abad): grad_theta integral f dP_theta = c_theta * (integral f dP_theta**+ - integral f dP_theta**-), with c_theta >= 0 and P**+/- probability measures from the Hahn-Jordan decomposition of the derivative of the density; unbiased for any f in L1
Gaussian Mean Weak Derivative: d/d mu E f(mu + sigma*Z) = (1/(sigma*sqrt(2*pi))) * (E f(mu + sigma*R) - E f(mu - sigma*R)) with R ~ Rayleigh (density r*exp(-r**2/2), r > 0) (machine-checked: 1.1964 vs 1.1956)
Poisson Weak Derivative: d/d lambda E f(N) = E f(N + 1) - E f(N) for N ~ Poisson(lambda) (machine-checked for f = n**2: 5.6 = 1 + 2 lambda at lambda = 2.3)
Bernoulli Weak Derivative: d/dp E f(B) = f(1) - f(0) for B ~ Bernoulli(p) (exact)
Stein's Lemma: for X ~ N(mu, sigma**2) and differentiable g with E abs(g'(X)) < inf, E[(X - mu) g(X)] = sigma**2 E[g'(X)]; characterises the Gaussian; for N(0, 1): E[g'(X)] = E[X g(X)] (machine-checked with g = sin: 0.6064 vs 0.6063 vs exp(-1/2) = 0.6065)
Second-Order Stein Identity: for X ~ N(0, I), E[grad**2 f(X)] = E[f(X) * (X X**T - I)]; machine-checked in 1D with f = cos: -0.6049 vs -0.6065
Stein-Operator Gradient Estimator (Stein's method for gradients): for any density p and test function phi, E_p[phi(x) grad log p(x) + grad phi(x)] = 0 under boundary decay, so grad log p can be estimated by minimising the Stein discrepancy over a function class (Li-Turner, spectral Stein gradient estimator of Shi-Sun-Zhu)
Stein Variational Gradient Descent (Liu-Wang): x_i <- x_i + eps * phi*(x_i) with phi*(x) = (1/n) sum_j [k(x_j, x) grad_(x_j) log p(x_j) + grad_(x_j) k(x_j, x)]; steepest descent direction of KL(q, p) in the RKHS unit ball
Kernelised Stein Discrepancy: KSD(q, p)**2 = E_(x,x' ~ q)[u_p(x, x')] with u_p(x, x') = s_p(x)**T k s_p(x') + s_p(x)**T grad_x' k + s_p(x')**T grad_x k + trace(grad_x grad_x' k), s_p = grad log p; computable without the normalising constant of p
Evolution Strategies Gradient (Gaussian Smoothing): for f_sigma(x) = E f(x + sigma*eps), eps ~ N(0, I), grad f_sigma(x) = (1/sigma) E[f(x + sigma*eps) * eps] (machine-checked: 3.7554 vs 3.75 for f = x**3 at x = 1, sigma = 0.5)
Gaussian Smoothing Bias: grad f_sigma = grad f + (sigma**2/2) grad(Delta f) + O(sigma**4) for smooth f; exact when f is quadratic (the cubic check above shows bias 3*sigma**2)
Antithetic ES Estimator: (1/(2*sigma)) E[(f(x + sigma*eps) - f(x - sigma*eps)) * eps], same expectation with lower variance; baseline f(x) subtraction also valid since E[eps] = 0
Natural Evolution Strategies (Wierstra et al.): natural gradient of E_(x ~ N(mu, Sigma))[f] is Fisher**(-1) * (vanilla gradient); for the mean with fixed covariance, Fisher = Sigma**(-1) so the natural gradient is Sigma * grad_mu E f = E[f * (x - mu)]
OpenAI-ES Update: theta <- theta + (alpha/(n*sigma)) sum_(i=1..n) F_i * eps_i with fitness shaping F_i (centred ranks) and mirrored sampling; scalable because only seeds and scalars are communicated
Simultaneous Perturbation Stochastic Approximation (Spall 1992): g_k,i = (f(x + c_k*Delta) - f(x - c_k*Delta))/(2*c_k*Delta_i) with Delta_i i.i.d. symmetric +-1 (or any symmetric distribution with bounded inverse moments); two function evaluations per gradient regardless of dimension
SPSA Bias and Unbiasedness: E[g_i] = df/dx_i + O(c**2) for f with bounded third derivatives; exact (zero bias) for quadratic f (machine-checked: estimated (1.9937, -4.0010, 1.0138) vs exact (2, -4, 1) with 1e5 samples)
SPSA Gain Sequences: a_k = a/(A + k + 1)**alpha, c_k = c/(k + 1)**gamma, practical choices alpha = 0.602, gamma = 0.101; asymptotically optimal exponents alpha = 1, gamma = 1/6 give E norm(x_k - x*)**2 = O(k**(-2/3)) under standard smoothness (Spall)
SPSA versus Kiefer-Wolfowitz: finite-difference stochastic approximation needs 2d function evaluations per gradient, SPSA needs 2; for the same number of iterations the asymptotic rate is the same, so SPSA is about d times cheaper per accuracy (Spall)
Random Gradient-Free Oracle (Nesterov-Spokoiny): g_mu(x) = ((f(x + mu*u) - f(x))/mu) * u with u ~ N(0, I); E g_mu = grad f_mu(x) (Gaussian-smoothed gradient); iteration complexity O(d/eps) for smooth convex f, O(d**2/eps**2) for nonsmooth convex f
Spherical Two-Point Estimator (Flaxman-Kalai-McMahan): g = (d/delta) * f(x + delta*u) * u with u uniform on the unit sphere; E g = grad of the ball-smoothed function f_delta(x) = E_(v in unit ball) f(x + delta*v); one evaluation per step for bandit feedback
Zeroth-Order Variance Dimension Dependence: second moment of two-point estimators is O(d) * norm(grad f)**2 + smoothing terms, hence ZO-SGD needs O(d) more iterations than first-order SGD in the worst case
Common Random Numbers Finite Difference: (f(x + h; omega) - f(x - h; omega))/(2h) with the same omega in both terms; variance O(1) instead of O(1/h**2) when f is Lipschitz in x for each omega
Infinitesimal Perturbation Analysis (Ho-Cao, Glasserman): pathwise derivative of a simulation output with respect to a parameter; unbiased when the sample path is a.s. continuous and piecewise differentiable at theta
Stochastic Automatic Differentiation (Arya-Schauer-Schafer-Rackauckas): stochastic derivatives for programs with discrete random choices: derivative of the expectation as a sum of pathwise (continuous) part and coupled-path jump contributions
Hutchinson Trace Estimator: E[z**T A z] = trace(A) for E[z z**T] = I; Rademacher z has variance 2 sum_(i != j) A_ij**2, Gaussian z has variance 2 norm(A, Frobenius)**2 (machine-checked: 9.013 vs 9 on a 3x3 example); used for log-determinant gradients: d/dtheta log det A = trace(A**(-1) dA/dtheta)
Gumbel-Max Trick: argmax_i (log pi_i + G_i) with G_i = -log(-log U_i) i.i.d. is a sample of Categorical(pi_1 .. pi_K), P(i) = pi_i/sum_j pi_j (machine-checked: (0.2687, 0.5982, 0.1332) vs (0.2687, 0.5979, 0.1334))
Gumbel-Top-k: the indices of the k largest of (log pi_i + G_i) give k samples without replacement from the Plackett-Luce model (Kool et al.)
Gumbel-Softmax (Concrete) Relaxation (Jang-Gu-Poole, Maddison-Mnih-Teh): y_i = exp((log pi_i + g_i)/tau)/sum_j exp((log pi_j + g_j)/tau), tau > 0; reparameterised in pi, differentiable, y -> one-hot Categorical sample as tau -> 0 and y -> uniform as tau -> infinity
Concrete Density (Maddison et al.): p(y) = (K - 1)! * tau**(K-1) * prod_(i=1..K) (pi_i * y_i**(-tau - 1)) / (sum_(i=1..K) pi_i * y_i**(-tau))**K on the simplex (alpha parameterisation); log-density differentiable for tau > 0
Binary Concrete: y = sigmoid((log alpha + log u - log(1 - u))/tau), u ~ U(0, 1), with logistic noise; the K = 2 case of the Concrete family, used in L0 regularisation (hard concrete stretches and clips y)
Straight-Through Estimator (Bengio-Leonard-Courville): forward uses the hard value z = round(p) or one_hot(argmax), backward replaces d z/d p by the identity (or the softmax Jacobian in ST-Gumbel); biased but low variance; correlates with the true gradient to first order in the step size
Straight-Through Gumbel-Softmax: z_hard = one_hot(argmax y) in the forward pass, gradient through y (soft) in the backward pass: z = (z_hard - y).detach() + y in PyTorch code
REBAR and RELAX (Tucker et al., Grathwohl et al.): control variates built from the concrete relaxation (REBAR) or a learned control variate (RELAX) that keep the score-function estimator unbiased while greatly reducing its variance
Perturbed Optimisers (Berthet et al.): y_eps(theta) = E_Z[argmax_(y in C) <y, theta + eps*Z>] is differentiable with Jacobian d y_eps/d theta = (1/eps) E[argmax(...) * grad_z(-log mu)(Z)**T], for Gaussian Z: (1/eps) E[y * Z**T] (machine-checked on the K = 3 argmax case)
Fenchel-Young Losses (Blondel-Martins-Niculae): L_Omega(theta; y) = Omega**star(theta) + Omega(y) - <theta, y>, gradient = grad Omega**star(theta) - y; softmax (Omega = negative entropy) gives cross-entropy, sparsemax (Omega = squared norm) gives sparsemax loss
Black-Box Differentiation of Combinatorial Solvers (Vlastelica et al.): replace d solver/d w by the interpolated gradient (solver(w + lambda*grad_y) - solver(w))/lambda, a piecewise-linear interpolation of the piecewise-constant loss
Stochastic Gradient Variance Reduction via Quasi-Monte Carlo: replace i.i.d. eps by randomised QMC points; for smooth integrands the pathwise gradient variance decays like O(n**(-2+delta)) instead of O(1/n) (see randomised QMC chapter)
Gradient of Expected Log-Likelihood (EM, VAE): grad_theta E_(z ~ q_phi)[log p_theta(x, z)] is computed by pathwise differentiation through z = g(eps, phi) (ELBO gradient, Kingma-Welling) with the score-function term removed for continuous reparameterisable q; the entropy term of Gaussian q is closed-form

Koopman-Based Derivative Surrogates:

Koopman Operator: (K**t g)(x) = g(Phi**t(x)) for observables g in a function space and flow map Phi**t; linear on an infinite-dimensional space even for nonlinear dynamics; adjoint of the Perron-Frobenius (transfer) operator
Koopman Generator: (L g)(x) = f(x) . grad g(x) for the ODE x' = f(x), K**t = e**(t L); eigenfunctions satisfy f . grad phi = lambda * phi, the derivative of phi along the flow is its eigenvalue times itself
Koopman Eigenfunctions of a Linear System: for x' = A x and left eigenvector w (w**T A = lambda w**T), phi(x) = w**T x has eigenvalue lambda; products phi_1**a phi_2**b have eigenvalue a*lambda_1 + b*lambda_2
Stochastic Koopman Generator: for dx = f dt + Sigma dW, (L g) = f . grad g + (1/2) trace(Sigma Sigma**T grad**2 g) (backward Kolmogorov operator)
Dynamic Mode Decomposition (Schmid): fit x_(k+1) ~ A x_k by A = Y X**+ (least squares, X = [x_0 ... x_(m-1)], Y = [x_1 ... x_m]), eigenpairs of A are DMD modes and eigenvalues, a finite-dimensional approximation of Koopman on the span of coordinates
Extended DMD (Williams-Kevrekidis-Rowley): with dictionary psi = (psi_1, ..., psi_N): K_N = G**+ A with G = (1/M) sum_m psi(x_m) psi(x_m)**T and A = (1/M) sum_m psi(x_m) psi(y_m)**T (orientation conventions vary); converges to the Galerkin projection of K as M -> infinity and strongly to K as N -> infinity (Korda-Mezic)
Generator EDMD (Klus et al.): approximate L on the dictionary by L_N = G**+ B with B_ij = E[psi_i (L psi_j)] using f . grad psi_j (needs the dictionary gradient and the drift) or, for SDEs, the Ito formula with second derivatives; yields a derivative surrogate d/dt g = psi**T L_N c
Koopman Gradient Identity: grad_x (K**t g)(x) = (D Phi**t(x))**T grad g(Phi**t(x)); sensitivity of long-time observables to initial conditions is the transpose flow Jacobian applied to grad g
SINDy (Brunton-Proctor-Kutz): x' = Theta(x) Xi with library Theta of candidate functions and sparse Xi from sequential thresholded least squares or LASSO; gives an analytic derivative surrogate x' = f_hat(x) that can be differentiated by AD
Hankel DMD and HAVOK (Brunton et al.): delay embedding H = [x_i, x_(i+1), ..., x_(i+q-1)], SVD H = U S V**T, regress the leading singular vector dynamics v' = A v + B v_r with intermittent forcing v_r; Koopman-invariant subspace approximated by delay coordinates (Takens, Arbabi-Mezic)
Deep Koopman Networks (Lusch-Kutz-Brunton, Takeishi et al.): neural encoder phi: x -> z with linear latent dynamics z_(k+1) = K z_k and decoder; derivatives of the surrogate by chain rule through the encoder and decoder
Koopman Spectrum for Gradient Flows and Convergence: for gradient flow x' = -grad V(x), eigenfunctions near a stable fixed point with Hessian eigenvalues lambda_i have eigenvalues -sum n_i lambda_i (n_i non-negative integers); principal eigenfunction gives the basin of attraction
Koopman Mode Decomposition: g(x_t) = sum_j c_j * e**(lambda_j t) * phi_j(x_0) for observables in the span of eigenfunctions; time derivative d g/dt = sum_j c_j lambda_j e**(lambda_j t) phi_j(x_0)
Koopman Operator Learning Caveat: Koopman operators of deterministic systems are generally not self-adjoint and spectral estimation can be spurious (spectral pollution) unless estimators are validated on a residual or on pseudospectral criteria (Colbrook-Townsend ResDMD)

Neural-Network and Gaussian Process Surrogates for Gradients:

Sobolev Training (Czarnecki et al.): loss sum_k lambda_k * norm(D**k f - D**k m_theta)**2 over derivative orders k = 0..K at training inputs; a network trained on values and gradients generalises better than values alone and can use fewer samples; ReLU models fit only first-order information meaningfully
Universal Approximation in Sobolev Norm (Hornik 1991): single-hidden-layer networks with C**m non-polynomial activation are dense in C**m(K) with respect to the norm of f and all derivatives up to order m on compact K
Gradient-Enhanced Neural Network or Kriging: augment training data with gradient observations; the joint Gaussian model has covariance cov(f(x), f'(x')) = dk/dx', cov(f'(x), f'(x')) = d**2 k/(dx dx')
Derivative Gaussian Process: if f ~ GP(0, k) then f' is a GP with covariance d**2 k/(dx dx') and cross-covariance dk/dx'; for the squared exponential kernel k = exp(-(x - x')**2/(2 l**2)): dk/dx' = ((x - x')/l**2)*k, d**2 k/(dx dx') = (1/l**2 - (x - x')**2/l**4)*k (machine-checked)
Posterior Mean Derivative of a GP: m'(x) = (d k(x, X)/dx) K**(-1) y; posterior covariance of the derivative follows from d**2 k/(dx dx') - (dk(x, X)/dx) K**(-1) (dk(X, x')/dx')
Derivative-Informed Neural Operators (O'Leary-Roseberry et al.): train parametric-to-solution maps on reduced bases with a Jacobian (derivative) loss term; improves accuracy of the derivative of the surrogate for inverse problems and optimisation
Physics-Informed Neural Network Residual (Raissi-Perdikaris-Karniadakis): minimise L = L_data + lambda_f * mean(abs(N[u_theta](x_f))**2) + boundary terms, with spatial and temporal derivatives of u_theta from AD; no mesh, derivative orders limited by network smoothness (ReLU gives zero second derivatives a.e.)
PINN Activation Requirement: for PDEs of order p the activation must be at least C**p (tanh, sin, softplus, swish; ReLU is inadequate for p >= 2)
SIREN (Sitzmann et al.): phi(x) = W_n(sin(omega_0 W_(n-1)(... sin(omega_0 W_0 x + b_0))...)) + b_n, with omega_0 ~ 30 and the initialisation W ~ U(-sqrt(6/n_in)/omega_0, sqrt(6/n_in)/omega_0); derivatives of a SIREN are again SIRENs (phase-shifted), suited to supervising gradients and Laplacians
Fourier Feature Mapping (Tancik et al.): gamma(x) = [cos(2 pi B x), sin(2 pi B x)] with B ~ N(0, sigma**2), overcoming spectral bias; NTK of the lifted network is a stationary kernel with bandwidth from sigma
Spectral Bias (Rahaman et al., Basri et al.): gradient descent on ReLU networks fits low-frequency components first; NTK eigenvalues decay polynomially in the spherical-harmonic degree, so high-frequency content and high-order derivatives are learned slowly
Gradient Pathologies in PINNs (Wang-Teng-Perdikaris): gradients of the PDE-residual and boundary terms can differ by orders of magnitude; learning-rate annealing with gradient-statistics weights lambda_i adaptively balances the loss terms
Causal PINN Training (Wang-Sankaran-Perdikaris): weight temporal residuals by exp(-eps * sum_(k < i) L_k) to enforce time-ordered convergence
Derivatives of an MLP: for y = sigma(W x + b), the Jacobian is diag(sigma'(W x + b)) W; for depth L the Jacobian is a product of such factors; second derivatives need sigma''; Hessian-vector products by forward-over-reverse
Deep Ritz Method (E-Yu): minimise the variational energy integral(0..1) (1/2 abs(grad u)**2 - f u) dx by Monte Carlo integration of network values, derivative via AD; boundary conditions by penalty
Jacobian Regularisation: add lambda * norm(J_f(x), Frobenius)**2 (or a spectral-norm penalty) to the loss to control input sensitivity; contractive autoencoders use the Frobenius Jacobian penalty
Neural Tangent Kernel (Jacot-Gabriel-Hongler): in the infinite-width limit the network output evolves under the kernel Theta(x, x') = <grad_theta f(x), grad_theta f(x')>, constant in time; function gradients follow kernel regression with derivative-kernels d Theta/dx

Finite Difference Weight Table (Fornberg algorithm, machine-checked by solving the Vandermonde system):

| Stencil and derivative order | Weights (grid spacing h, divide by h**m) |
|---|---|
| **Central stencils, first derivative** | |
| nodes -1, 0, 1 | (-1/2, 0, 1/2), order 2, error -(h**2/6) f''' |
| nodes -2..2 | (1/12, -2/3, 0, 2/3, -1/12), order 4 |
| nodes -3..3 | (-1/60, 3/20, -3/4, 0, 3/4, -3/20, 1/60), order 6 |
| **Central stencils, second derivative** | |
| nodes -1, 0, 1 (part 2 view) | (1, -2, 1), order 2, error -(h**2/12) f'''' |
| nodes -2..2 (part 2 view) | (-1/12, 4/3, -5/2, 4/3, -1/12), order 4 |
| nodes -3..3 (part 2 view) | (1/90, -3/20, 3/2, -49/18, 3/2, -3/20, 1/90), order 6 |
| **Central stencils, third and fourth derivative** | |
| third derivative, nodes -2..2 | (-1/2, 1, 0, -1, 1/2), order 2 |
| fourth derivative, nodes -2..2 | (1, -4, 6, -4, 1), order 2 |
| **One-sided stencils** | |
| forward first derivative, nodes 0, 1 | (-1, 1), order 1, error -(h/2) f'' |
| forward first derivative, nodes 0, 1, 2 | (-3/2, 2, -1/2), order 2 |
| forward first derivative, nodes 0..3 | (-11/6, 3, -3/2, 1/3), order 3 |
| forward second derivative, nodes 0, 1, 2 | (1, -2, 1), order 1, error -h f''' |

Score Function and Reparameterisation Table:

| Distribution and parameter | Score d log p/d theta, pathwise map (machine-checked cases marked) |
|---|---|
| **Score functions of standard families** | |
| Bernoulli(p), x in {0, 1} | x/p - (1 - x)/(1 - p) |
| Poisson(lambda) | x/lambda - 1 |
| Exponential(rate lambda), x > 0 | 1/lambda - x |
| Gaussian N(mu, sigma**2), d/d mu | (x - mu)/sigma**2 (machine-checked in the REINFORCE test) |
| Gaussian N(mu, sigma**2), d/d sigma | ((x - mu)**2 - sigma**2)/sigma**3 |
| Categorical softmax(theta), class k | e_k - softmax(theta) (gradient of log softmax w.r.t. logits) |
| Gamma(shape a, rate b), d/d b | a/b - x |
| Gamma(shape a, rate b), d/d a | log b - psi(a) + log x with psi the digamma function |
| Laplace(mu, b), d/d mu | sign(x - mu)/b |
| **Pathwise (reparameterisation) maps** | |
| Gaussian, location-scale | x = mu + sigma*eps, dx/dmu = 1, dx/dsigma = eps |
| Exponential(rate lambda) | x = -ln(u)/lambda, dx/dlambda = -x/lambda |
| Log-normal | x = exp(mu + sigma*eps), dx/dmu = x, dx/dsigma = x*eps |
| Weibull(scale s, shape k) | x = s*(-ln u)**(1/k), dx/ds = x/s, dx/dk = -x ln(-ln u)/k**2 |
| Logistic(mu, s) | x = mu + s*(ln u - ln(1 - u)), dx/dmu = 1, dx/ds = ln u - ln(1 - u) |
| Uniform(a, b) | x = a + (b - a) u, dx/da = 1 - u, dx/db = u |
| Gumbel(mu, beta) | x = mu - beta ln(-ln u), dx/dmu = 1, dx/dbeta = -ln(-ln u) |
| Cauchy(x_0, gamma) | x = x_0 + gamma tan(pi (u - 1/2)), dx/dx_0 = 1, dx/dgamma = tan(pi (u - 1/2)) |

Compactly Supported and Classical Radial Basis Function Families:

| Function (r >= 0, support radius 1 where stated) | Properties |
|---|---|
| **Wendland functions (positive definite on R**d for d up to the stated value)** | |
| phi_(1,1) = (1 - r)_+**3 (3 r + 1) | C**2, positive definite for d <= 1; phi' = -12 r (1 - r)**2 (machine-checked) |
| phi_(1,2) = (1 - r)_+**5 (8 r**2 + 5 r + 1) | C**4, positive definite for d <= 1 |
| phi_(1,3) = (1 - r)_+**7 (21 r**3 + 19 r**2 + 7 r + 1) | C**6, positive definite for d <= 1 |
| phi_(3,1) = (1 - r)_+**4 (4 r + 1) | C**2, positive definite for d <= 3, native space H**3 for d = 3 |
| phi_(3,2) = (1 - r)_+**6 (35 r**2 + 18 r + 3) | C**4, positive definite for d <= 3; phi' = -56 r (5 r + 1)(1 - r)**5 (machine-checked) |
| phi_(3,3) = (1 - r)_+**8 (32 r**3 + 25 r**2 + 8 r + 1) | C**6, positive definite for d <= 3; phi' = -22 r (16 r**2 + 7 r + 1)(1 - r)**7 (machine-checked) |
| **Orders of conditional positive definiteness (polynomial degree to append is order - 1)** | |
| Gaussian, inverse multiquadric | order 0 (strictly positive definite, no polynomial needed) |
| multiquadric sqrt(1 + (eps r)**2) | order 1 (append constants) |
| r**3 (cubic PHS) | order 2 (append linear polynomials) |
| r**5 (quintic PHS) | order 3 (append quadratic polynomials) |
| r**7 (heptic PHS) | order 4 (append cubic polynomials) |
| r**(2k + 1) | order k + 1 |
| r**2 ln r (thin plate), r**4 ln r | order 2, order 3 (r**(2k) ln r has order k + 1) |
| **Matern family closed forms (length scale ell)** | |
| nu = 1/2 | exp(-r/ell), native space H**((1 + d)/2) |
| nu = 3/2 | (1 + sqrt(3) r/ell) exp(-sqrt(3) r/ell), native space H**((3 + d)/2) |
| nu = 5/2 | (1 + sqrt(5) r/ell + 5 r**2/(3 ell**2)) exp(-sqrt(5) r/ell), native space H**((5 + d)/2) |
| nu -> infinity | Gaussian exp(-r**2/(2 ell**2)) |

Mittag-Leffler and Fractional Laplace Transform Pairs:

| Time function | Laplace transform |
|---|---|
| **Mittag-Leffler pairs (Re(s) large enough)** | |
| t**(beta - 1) E_(alpha,beta)(-lambda t**alpha) | s**(alpha - beta)/(s**alpha + lambda) (machine-checked for alpha = 0.8, beta = 1.2, lambda = 0.7, s = 2: 0.310460 versus 0.310458) |
| E_alpha(-lambda t**alpha) | s**(alpha - 1)/(s**alpha + lambda) |
| t**(alpha - 1) E_(alpha,alpha)(-lambda t**alpha) | 1/(s**alpha + lambda) |
| 1 - E_alpha(-lambda t**alpha) | lambda/(s (s**alpha + lambda)) |
| E_(1/2)(-sqrt(t)) = e**t erfc(sqrt(t)) | 1/(sqrt(s) (sqrt(s) + 1)) (equals 1 - 1/sqrt(2) at s = 2) |
| **Fractional operators in Laplace domain** | |
| I**alpha f | s**(-alpha) F(s) |
| Caputo D**alpha f, 0 < alpha < 1 | s**alpha F(s) - s**(alpha - 1) f(0) |
| RL D**alpha f, 0 < alpha < 1 | s**alpha F(s) - (I**(1 - alpha) f)(0) |
| t**(p) with p > -1 | Gamma(p + 1)/s**(p + 1) |
| Prabhakar kernel t**(beta - 1) E**gamma_(alpha,beta)(omega t**alpha) | s**(alpha gamma - beta)/(s**alpha - omega)**gamma |

Smoothed Particle Hydrodynamics Kernel Value Table (h = smoothing length, q = r/h):

| Kernel (support) | Central value W(0) and gradient behaviour |
|---|---|
| cubic spline M4 (2h) | W(0) = (2/3)/h in 1D, 10/(7 pi h**2) in 2D, 1/(pi h**3) in 3D; dW/dr = 0 at r = 0, minimum of dW/dq near q = 2/3 |
| quintic spline M6 (3h) | W(0) = 66/(120 h) = 11/(20 h) in 1D, 7*66/(478 pi h**2) in 2D, 66/(120 pi h**3) in 3D (value of the bracket 3**5 - 6 2**5 + 15 = 66 times sigma) |
| Wendland C2 (2h) | W(0) = (3/4)/h in 1D, 7/(4 pi h**2) in 2D, 21/(16 pi h**3) in 3D; dw/dq = -5 q (1 - q/2)**3 in profile units (times sigma) |
| Wendland C4 3D (2h) | W(0) = 495/(256 pi h**3) |
| Gaussian (part 2 view) | W(0) = pi**(-d/2) h**(-d); dW/dq = -2 q w, nonzero gradient everywhere except q = 0 |
| Kernel profile derivative of Wendland C2 | d/dq [(1 - q/2)**4 (2 q + 1)] = -5 q (1 - q/2)**3 (machine-checked by differentiation) |

Automatic Differentiation Framework Semantics (documented API behaviour, not machine-checked here):

| API | Semantics |
|---|---|
| **JAX** | |
| jax.jvp(f, primals, tangents) | returns (f(x), J(x) v) by forward mode in one pass |
| jax.vjp(f, x) | returns (f(x), vjp_fn) with vjp_fn(u) = u**T J(x), reverse mode with stored residuals |
| jax.grad(f, argnums) | gradient of a scalar-valued function by reverse mode; error for non-scalar output |
| jax.jacfwd, jax.jacrev | full Jacobian by forward mode (cost n sweeps, favoured for tall Jacobians with few inputs) or reverse mode (m sweeps, few outputs) |
| jax.hessian(f) | jacfwd(jacrev(f)), forward-over-reverse |
| jax.lax.stop_gradient(x) | identity in the forward pass, zero tangent and cotangent |
| jax.custom_jvp, jax.custom_vjp | user-specified forward-mode rule (numerical stability, implicit differentiation) or reverse rule with explicit residuals |
| jax.checkpoint (remat) | recompute intermediates in the backward pass instead of storing them |
| jax.experimental.jet | Taylor-mode (higher-order jets) propagation of truncated Taylor series through primitives |
| **PyTorch and TensorFlow** | |
| torch.autograd.grad(outputs, inputs) | reverse-mode gradients without accumulating into .grad; create_graph=True records the backward pass for higher derivatives |
| Tensor.detach() | shares storage but cuts the tape; straight-through estimators use x + (y - x).detach() |
| torch.func.jvp, vjp, jacfwd, jacrev, hessian, vmap | functional transforms composable like JAX |
| torch.utils.checkpoint | activation checkpointing trading recompute for memory |
| torch.autograd.gradcheck | compares analytical Jacobian with finite differences, defaults eps = 1e-6, atol = 1e-5, rtol = 1e-3, double precision recommended |
| tf.GradientTape (persistent=True) | records operations; gradient and jacobian methods; persistent tapes allow several gradient calls |
| tf.custom_gradient | decorator specifying the backward function of an op |

Weakly Compressible SPH and Fractional Centred Differences:

Tait Equation of State (Weakly Compressible SPH): p = B ((rho/rho_0)**gamma - 1) with gamma = 7 for water and B = rho_0 c_0**2/gamma; the numerical sound speed c_0 is chosen at least 10 times the maximum flow speed so that density variation stays below about 1 percent (Monaghan 1994)
Delta-SPH Density Diffusion (Molteni-Colagrossi): d rho_i/dt gains the term delta h c_0 sum_j psi_ij . grad_i W_ij V_j with psi_ij = 2 (rho_j - rho_i) r_ij/norm(r_ij)**2 and r_ij = r_j - r_i (basic form without the renormalised-gradient correction), delta ~ 0.1, damping high-frequency density and pressure noise
XSPH Velocity Correction (Monaghan 1989): dx_i/dt = v_i + epsilon sum_j (m_j/rho_ij) (v_j - v_i) W_ij with epsilon ~ 0.5, smoothing the particle velocity field to reduce interpenetration while the momentum equation uses the original velocity
Shepard Density Filter: rho_i^new = sum_j m_j W_ij/sum_j V_j W_ij, applied periodically to remove density noise, restores zeroth-order consistency at boundaries
Particle Shifting (Xu-Stansby-Laurence, Lind et al.): displace particles by delta r_i = -C_s h norm(u_i) dt (grad C)_i (or the Fickian form) toward uniform concentration, with corrections to field values by first-order Taylor expansion, curbing tensile-instability clumping
Transport Velocity Formulation (Adami-Hu-Adams 2013): advect particles with a velocity modified by a background pressure gradient term so that the particle distribution stays regular at negative pressure without artificial stress
Dummy-Particle and Ghost-Particle Boundaries: fluid quantities extrapolated to wall particles (Adami-Hu-Adams) or mirrored particles (Randles-Libersky) to restore kernel completeness near walls; the kernel truncation error otherwise produces O(1) gradient error at free surfaces
Riemann SPH (Vila, Parshikov, Zhang-Hu-Adams): replace the pairwise pressure by the solution P*_ij of a one-dimensional Riemann problem along the line of centres of particles i and j, giving dissipation proportional to the jump and removing explicit viscosity parameters
Smoothing Length and Neighbour Count: h = eta (m/rho)**(1/d) with eta between 1.2 and 1.5; on a lattice of spacing Delta = h/eta the number of neighbours inside the support radius 2h is (4 pi/3) (2 eta)**3 = 58 for eta = 1.2 in 3D (and pi (2 eta)**2 = 18 in 2D); neighbour lists built by cell lists in O(N)
Smoothed Particle Magnetohydrodynamics and Divergence Cleaning: induction equation with hyperbolic-parabolic divergence cleaning (Dedner et al.); momentum conservation requires the symmetric form with a source term cancelling the effect of non-zero div B (Price-Monaghan)
Ortigueira Fractional Centred Difference: (-Delta)**(alpha/2) f(x) ~ h**(-alpha) sum_(k in Z) g_k f(x - k h) with g_k = (-1)**k Gamma(alpha + 1)/(Gamma(alpha/2 - k + 1) Gamma(alpha/2 + k + 1)), g_0 = Gamma(alpha + 1)/Gamma(alpha/2 + 1)**2, g_(k+1)/g_k = -(alpha/2 - k)/(alpha/2 + k + 1); second-order accurate (machine-checked at alpha = 1: 1.12791 versus 2/sqrt(pi) = 1.12838 for e**(-x**2) at 0 with h = 0.05; alpha = 1.5: 1.4453 versus 1.4464)
Fractional Centred Difference Limit alpha = 2: g_0 = 2, g_(+-1) = -1, g_k = 0 otherwise, giving the standard second difference of -Delta; for 0 < alpha < 2 the weights decay like abs(k)**(-1-alpha) (long-range interaction)
Fractional Centred Difference Symbol: the Fourier symbol of the centred difference is (2 sin(omega h/2)/h)**alpha, converging to abs(omega)**alpha as h -> 0; hence spectral accuracy is not achieved but second order is
RBF-FD for Hyperbolic Problems: polynomial-augmented polyharmonic stencils with high polynomial degree, stencils of a few tens of nodes in 2D, node sets of regular spacing and hyperviscosity form the usual stable configuration (Flyer-Fornberg-Bayona-Barnett); a Gaussian shape parameter scaled with the stencil radius keeps the weights uniformly bounded
RBF-FD Weight Perturbation Stability: eigenvalues of the differentiation matrix D can drift into the right half plane by spurious modes; remedies are hyperviscosity, node-set regularity (Poisson-disc, MD nodes) and increasing polynomial degree

==================== INTEGRATION BY FUNCTIONAL APPROXIMATION ====================

Double-Exponential (Tanh-Sinh, Exp-Sinh, Sinh-Sinh) Quadrature:

Tanh-Sinh Transformation (Takahashi-Mori 1974): x = tanh((pi/2) sinh t) maps t in (-inf, inf) onto x in (-1, 1); dx/dt = (pi/2) cosh t / cosh**2((pi/2) sinh t); the transformed integrand decays double-exponentially like exp(-(pi/2) e**abs(t))
Tanh-Sinh Rule: integral(-1..1) f(x) dx ~ h * sum_(k=-N..N) w_k f(x_k) with x_k = tanh((pi/2) sinh(k h)), w_k = (pi/2) cosh(k h) / cosh**2((pi/2) sinh(k h)); the trapezoid rule applied after the substitution (machine-checked)
Tanh-Sinh Complementary Abscissa: 1 - x_k = 2/(1 + exp(pi sinh(k h))) and 1 + x_k = 2/(1 + exp(-pi sinh(k h))); computing the distance to the endpoint this way avoids cancellation near x = +-1 and is needed for integrands singular at an endpoint
Tanh-Sinh Interval Mapping: integral(a..b) f dx = ((b - a)/2) integral(-1..1) f((a + b)/2 + ((b - a)/2) u) du; the endpoint distance is b - x = (b - a)(1 - u)/2
Tanh-Sinh Endpoint Insensitivity: algebraic or logarithmic endpoint singularities (x**(-1/2), ln x, (1 - x)**alpha with alpha > -1) become decaying exponentially fast in t, so convergence is not slowed by them (machine-checked: integral(0..1) ln x dx error 2.4e-2, 1.0e-5, 1.5e-13 for h = 1, 1/2, 1/4)
Tanh-Sinh Digit Doubling: halving h roughly doubles the number of correct digits for analytic integrands (machine-checked on integral(-1..1) sqrt(1 - x**2): errors 1.4e-1, 1.1e-4, 4.9e-12 for h = 1, 1/2, 1/4)
Tanh-Sinh Error Theory (Takahashi-Mori, Sugihara): for f analytic in a domain containing the DE image of the strip abs(Im t) < d (d <= pi/2), the error with N points per side is O(exp(-c*N/log N)), c proportional to d (Sugihara 1997 proved the DE rate is optimal in a corresponding class); faster than any exp(-c sqrt N) single-exponential rate
Tanh-Sinh versus Gauss-Legendre: Gauss-Legendre error for f analytic in the Bernstein ellipse E_rho is O(rho**(-2n)) with n points, faster than tanh-sinh for entire or nearly entire integrands, but fails to converge geometrically for endpoint singularities, where tanh-sinh keeps its rate
Tanh-Sinh Truncation: terms are negligible once (pi/2) sinh t > about 3.5 (double precision), i.e. abs(t) > about 3.2 for integrands of size O(1); the sum over k = -N..N with N ~ 3.2/h is enough, the weights falling below 1e-300 beyond abs(t) ~ 6.5
Tanh-Sinh Level Structure (Bailey): step sizes h_m = 2**(-m) nest, level m adds only the odd-numbered nodes; error estimate from successive levels: err_m ~ abs(I_m - I_(m-1))**2 (digits roughly double) (Bailey-Jeyabalan-Li)
Exp-Sinh Transformation: x = exp((pi/2) sinh t) maps t in R to x in (0, inf); rule integral(0..inf) f dx ~ h sum_k f(e**((pi/2) sinh(k h))) * e**((pi/2) sinh(k h)) * (pi/2) cosh(k h); for f decaying algebraically or slower than exponentially (machine-checked: integral(0..inf) e**(-x)/sqrt(x) dx = sqrt(pi) with errors 1.4e-2, 1.3e-4, 3.4e-6, 2.5e-11 for h = 1, 1/2, 1/4, 1/8)
Exp-Sinh Variant for Exponentially Decaying Integrands: x = exp(t - exp(-t)) (Takahashi-Mori) maps R to (0, inf) with dx/dt = (1 + exp(-t)) x; double-exponential at t -> -infinity (the endpoint 0) and single-exponential at +infinity where f already decays exponentially
Sinh-Sinh Transformation: x = sinh((pi/2) sinh t) maps R to R with dx/dt = (pi/2) cosh t * cosh((pi/2) sinh t); for integrands with algebraic decay at both ends (machine-checked: integral(-inf..inf) (1 + x**2)**(-3/2) dx = 2 with errors 3.1e-2, 6.7e-6, 7.3e-14 for h = 1, 1/2, 1/4); for Gaussian decay the plain trapezoid rule is better (machine-checked error 1.8e-4 at h = 1, 2e-16 at h = 1/2)
Mori Map psi(t) = t/(1 - exp(-6 sinh t)): maps R onto (0, inf), psi(t) ~ t as t -> +inf and psi(t) -> 0 double-exponentially as t -> -inf (machine-checked values psi(-1) = 8.7e-4, psi(1) = 1.000867); used as the half-line map for exponentially decaying integrands and for oscillatory-integral DE formulas
Takahashi-Mori Transformation Table: (a, b) finite: x = ((a+b)/2) + ((b-a)/2) tanh((pi/2) sinh t); [0, inf) algebraic decay: x = exp((pi/2) sinh t) (machine-checked on 1/(1 + x)**2, error 2.8e-7 at h = 1/2, 1.8e-15 at h = 1/4); [0, inf) exponential decay: x = exp(t - exp(-t)) or the Mori map; R algebraic decay: x = sinh((pi/2) sinh t); R Gaussian-type decay: no map (trapezoid rule directly)
Double-Exponential Class (Mori): a map x = phi(t) with phi'(t) decaying like exp(-c exp(abs t)) as abs(t) -> infinity; the trapezoid rule on f(phi(t)) phi'(t) over R converges like exp(-c' N/log N)
IMT Rule (Iri-Moriguti-Takasawa 1970): x = phi(t) with phi'(t) = c exp(-1/(t (1 - t))) on (0, 1), all derivatives vanishing at endpoints; trapezoid rule on f(phi(t)) phi'(t) has error O(exp(-c sqrt N)), slower than DE but with smooth compact-support weights
Single-Exponential (SE) Sinc Rule (Stenger): x = phi**(-1)(t) with phi(x) = ln((x - a)/(b - x)) on (a, b); rule h sum_k f(x_k)/phi'(x_k), x_k = (a + b e**(k h))/(1 + e**(k h)); error O(exp(-c sqrt N)) for f analytic in the disc/lens-shaped region
Trapezoid Rule on R for Analytic Integrands (Poisson summation): for f analytic in the strip abs(Im z) < d with integral over horizontal lines of abs(f) bounded by M(d), abs(h sum_(k in Z) f(k h) - integral f) <= 2*M(d)/(exp(2*pi*d/h) - 1) (exact error for f = 1/(1 + x**2), d = 1: 2*pi/(exp(2*pi/h) - 1), machine-checked: 0.01126 at h = 1)
Trapezoid Error Asymptotics: the error equals 2 Re(sum_(n>=1) F(2 pi n/h)) with F the Fourier transform of f, so smoothness of f at all orders gives faster than any power decay in h (Poisson summation formula)
Truncation Error of Sinc Quadrature: truncating the trapezoid sum at abs(k) <= N adds a tail error governed by the decay of f; with f(x) ~ exp(-alpha abs(x)) the two errors exp(-2*pi*d/h) and exp(-alpha*N*h) balance at h = sqrt(2*pi*d/(alpha*N)), giving the rate exp(-sqrt(2*pi*d*alpha*N))
Double-Exponential Quadrature for Oscillatory and Infinite Ranges: exp-sinh and sinh-sinh handle f(x) with endpoint algebraic decay x**(-1-eps) at infinity (convergence is not spoiled), but cannot capture high oscillation; Ooura-Mori transformations are designed for oscillatory kernels and are outside this chapter
Double-Exponential Nodes Clustering: tanh-sinh nodes cluster double-exponentially towards the endpoints, the distance of the j-th node from the endpoint decaying as exp(-(pi/2) e**(j h)); with h = 1/8 and t_max = 3.2 there are about 51 nodes per side
Double-Exponential Quadrature with Interior Singularities: singularities inside the interval must be placed at an endpoint by subdivision; DE rules lose their rate for interior singularities (the strip of analyticity is cut) 
DE Rules for Cauchy Principal Value (Ooura-Mori / Hasegawa-Torii): apply the symmetric subtraction (f(x) - f(s))/(x - s) plus the analytic term f(s) ln((b - s)/(s - a)) before the DE rule, or use a sinh-sinh-type transformation; the subtracted integrand is analytic at s
Gauss-Jacobi vs DE for Endpoint Singularities: for known exponents Gauss-Jacobi rules with weight (1 - x)**alpha (1 + x)**beta are exact for polynomials times the weight, while DE rules need no knowledge of alpha, beta and handle f(x) = g(x) x**alpha ln(x)**m automatically
Fejer and Clenshaw-Curtis Contrasted with DE: Clenshaw-Curtis has algebraic convergence O(n**(-r)) for r-times differentiable f in general (and faster for analytic functions), while DE gives a quasi-exponential rate for any endpoint behaviour of power-log type

Gauss-Christoffel Rules for Weight Functions:

Gauss Quadrature Definition: for a positive measure w(x)dx on an interval with finite moments, the n-point rule sum_(k=1..n) lambda_k f(x_k) with x_k the zeros of the degree-n orthogonal polynomial p_n and lambda_k = integral w(x) l_k(x)**2 dx (Christoffel numbers) is exact for all polynomials of degree <= 2n - 1; no n-point rule is exact for degree 2n
Gauss Nodes and Weights Properties: the nodes are real, simple, in the interior of the support and interlace those of p_(n+1); the Christoffel numbers are positive, lambda_k = 1/sum_(j=0..n-1) p_j(x_k)**2 for orthonormal p_j; the rule converges for every continuous f on a compact interval (Stieltjes-Markov)
Gauss Quadrature Error Formula: integral w f - sum lambda_k f(x_k) = f**(2n)(xi)/((2n)! * k_n**2) with k_n the leading coefficient of the orthonormal p_n and some xi in the interval (f in C**(2n))
Gauss-Legendre Rule: weight 1 on (-1, 1); nodes zeros of P_n; weights 2/((1 - x_k**2) P_n'(x_k)**2); error ((b-a)**(2n+1) (n!)**4/((2n+1) ((2n)!)**3)) f**(2n)(xi) on (a, b) (machine-checked exactness for degree 2n - 1, failure at degree 2n)
Gauss-Legendre Geometric Convergence: if f is analytic inside the Bernstein ellipse E_rho with foci +-1 and bounded there, the error is O(rho**(-2n)) (Trefethen 2008); for f in C**r with variation of f**(r) bounded the error is O(n**(-r)) at best
Gauss-Chebyshev (first kind): weight 1/sqrt(1 - x**2); nodes cos((2k - 1) pi/(2n)); weights pi/n; error (2*pi/(2**(2n) (2n)!)) f**(2n)(xi) (machine-checked: x**10 exact with n = 6)
Gauss-Chebyshev (second kind): weight sqrt(1 - x**2); nodes cos(k pi/(n + 1)); weights (pi/(n + 1)) sin**2(k pi/(n + 1)) (machine-checked on x**8)
Gauss-Chebyshev (third and fourth kind): weight sqrt((1 + x)/(1 - x)): nodes cos((k - 1/2) pi/(n + 1/2)), weights (2 pi/(2n + 1)) (1 + x_k) (machine-checked on x**9); the fourth kind weight sqrt((1 - x)/(1 + x)) uses the reflected nodes x -> -x
Gauss-Jacobi Rule: weight (1 - x)**alpha (1 + x)**beta with alpha, beta > -1 on (-1, 1); nodes zeros of P_n^(alpha,beta); includes Legendre (0, 0), Chebyshev (-1/2, -1/2) and (1/2, 1/2) and Gegenbauer (lambda - 1/2, lambda - 1/2); handles endpoint singularities x**alpha exactly
Gauss-Laguerre Rule: weight x**alpha e**(-x) on (0, inf), alpha > -1; weights Gamma(n + alpha + 1) x_k/(n! (n + 1)**2 (L_(n+1)^(alpha)(x_k))**2); error (n! Gamma(n + alpha + 1)/(2n)!) f**(2n)(xi)
Gauss-Hermite Rule: weight e**(-x**2) on R; weights 2**(n-1) n! sqrt(pi)/(n**2 (H_(n-1)(x_k))**2); error (n! sqrt(pi)/(2**n (2n)!)) f**(2n)(xi) (machine-checked: x**8 moment exact with n = 5, residual 1e-14)
Gauss-Hermite for Normal Expectations: E f(Z) for Z ~ N(0, 1) is (1/sqrt(pi)) sum_k lambda_k f(sqrt(2) x_k) with Hermite nodes x_k and weights lambda_k; for N(mu, sigma**2) use mu + sqrt(2) sigma x_k
Gauss-Hermite Convergence Condition: the n-point rule converges to integral e**(-x**2) f for every continuous f with abs(f(x)) <= C*exp((1 - eps)*x**2) (Uspensky); for f growing like exp(c x**2) with c >= 1 the rule may diverge
Gauss-Lobatto Rule: n points including both endpoints, degree 2n - 3; interior nodes are zeros of P_(n-1)'; weights 2/(n (n - 1) P_(n-1)(x_k)**2); error -(n (n-1)**3 2**(2n-1) ((n - 2)!)**4/((2n - 1) ((2n - 2)!)**3)) f**(2n-2)(xi); n = 4: nodes +-1, +-1/sqrt(5), weights 1/6, 5/6 (machine-checked)
Gauss-Radau Rule: n points including one endpoint (-1 or +1), degree 2n - 2; interior nodes are zeros of (P_(n-1) + P_n)/(1 + x) for the fixed point -1; the weight at the fixed endpoint is 2/n**2
Gauss-Lobatto-Legendre Nodes in Spectral Elements: the GLL points are the collocation points of Legendre spectral element methods; the lumped mass matrix from GLL quadrature has entries w_k, exact for polynomials up to degree 2n - 3 so mass lumping loses 2 degrees
Golub-Welsch Algorithm: nodes are the eigenvalues of the symmetric tridiagonal Jacobi matrix J_n with diagonal a_0..a_(n-1) and off-diagonal sqrt(b_1)..sqrt(b_(n-1)) of the three-term recurrence p_(k+1) = (x - a_k) p_k - b_k p_(k-1); weights lambda_k = mu_0 * (first component of the k-th normalised eigenvector)**2, mu_0 = integral w
Three-Term Recurrence from Moments: the map from ordinary moments to recurrence coefficients (Chebyshev algorithm) is exponentially ill-conditioned in n for measures on bounded intervals; modified moments with respect to a well-conditioned polynomial basis (Gautschi) and discretised Stieltjes or Lanczos procedures avoid this
Discretised Stieltjes Procedure (Gautschi): compute a_k and b_k as ratios of discrete inner products of p_k, given a fine discrete measure approximating w(x)dx; accuracy limited by the discretisation, stable for moderate n
Gauss Rule for Weight with Logarithmic Singularity: weight ln(1/x) on (0, 1): 2-point nodes 0.1120088062, 0.6022769081, weights 0.7185393190, 0.2814606810 (machine-checked from moments mu_k = 1/(k + 1)**2, exact for degree 3)
Gauss Rule for Algebraic-Logarithmic Weights: weights x**alpha ln(1/x)**m on (0, 1) are non-classical; nodes from the moments mu_k = m!/(k + alpha + 1)**(m+1) via the modified Chebyshev algorithm (Piessens-Branders, Gautschi)
Gauss-Turan Rule (Turan 1950): uses f, f', ..., f**(2s) at n nodes and is exact for polynomials of degree 2(s + 1) n - 1; nodes are zeros of the s-orthogonal polynomial; s = 0 is Gauss quadrature
Anti-Gauss Rule (Laurie 1996): (n + 1)-point rule exact for degree 2n - 1 whose error on polynomials of degree 2n + 1 is the negative of the n-point Gauss error; (G_n + A_(n+1))/2 (averaged Gauss) is exact for degree 2n + 1 with 2n + 1 distinct nodes and gives an error estimate for Gauss rules
Gauss-Kronrod Extension (Kronrod 1964): given the n-point Gauss rule, add n + 1 nodes to get a (2n + 1)-point rule exact for degree 3n + 1 (n even) or 3n + 2 (n odd); the extra nodes are zeros of the Stieltjes polynomial E_(n+1) orthogonal to all polynomials of degree <= n with respect to p_n(x) w(x) dx
Gauss-Kronrod G7-K15: Kronrod nodes 0.991455371120813, 0.949107912342759, 0.864864423359769, 0.741531185599394, 0.586087235467691, 0.405845151377397, 0.207784955007898, 0 with weights 0.022935322010529, 0.063092092629979, 0.104790010322250, 0.140653259715526, 0.169004726639268, 0.190350578064785, 0.204432940075299, 0.209482141084728; the Gauss 7-point rule uses the nodes 0.949107912342759, 0.741531185599394, 0.405845151377397, 0 (weights 0.129484966168870, 0.279705391489277, 0.381830050505119, 0.417959183673469)
Gauss-Kronrod G7-K15 Exactness: K15 integrates polynomials exactly up to degree 23 (22 by even computation plus 23 by symmetry) and G7 up to degree 13; machine-checked: residual on x**22 is 4e-17 and on x**24 is 5.7e-9; weights sum to 2
QUADPACK Error Estimate: err = resasc * min(1, (200 * abs(K - G)/resasc)**(3/2)) with resasc the integral of abs(f - mean) from the Kronrod nodes, floor 50 * eps * resabs; the 3/2 power reflects that the Gauss error is much smaller than abs(K - G) after the Kronrod rule is accepted
QUADPACK Rule Family: QK15 (G7-K15), QK21 (G10-K21), QK31 (G15-K31), QK41 (G20-K41), QK51 (G25-K51), QK61 (G30-K61); QAG uses globally adaptive bisection of the interval with the largest error; QAGS adds Wynn's epsilon-algorithm for endpoint singularities with QK21; QAGI maps infinite ranges by x = (1 - t)/t and uses QK15; QNG is non-adaptive Patterson sequence 10, 21, 43, 87 points
Wynn Epsilon Algorithm (part 2 view): eps_(-1)**(n) = 0, eps_0**(n) = S_n, eps_(k+1)**(n) = eps_(k-1)**(n+1) + 1/(eps_k**(n+1) - eps_k**(n)); even columns eps_(2k)**(n) are the Shanks transform e_k(S_n), exact for sequences S_n = S + sum_(j=1..k) c_j q_j**n
Gauss-Kronrod Existence: Kronrod extensions with real, interlacing nodes and positive weights exist for the Legendre weight and Chebyshev first kind (Szego) and for Gegenbauer weights (1 - x**2)**(lambda - 1/2) with 0 < lambda <= 1 (Monegato); for the Laguerre and Hermite weights no Kronrod extension with real nodes and positive weights exists for n > 2 (Kahaner-Monegato)
Patterson Nested Sequence: starting from the 3-point Gauss rule add 4, 8, 16, ... nodes to get 3, 7, 15, 31, 63, 127, 255, 511 points with degrees of exactness 5, 11, 23, 47, 95, 191, 383, 767 (degree 3*2**k - 1 for the (2**(k+1) - 1)-point rule); each rule reuses all previous nodes (Patterson 1968)
Gander-Gautschi Adaptive Rules: adaptsim (Simpson) and adaptlob (4-point Gauss-Lobatto with its 7-point Kronrod extension) estimate error by abs(K - L) and refine until a relative tolerance is met; MATLAB integral/quadgk use G7-K15 with transformations for infinite intervals

Product Integration, Principal Value and Generalised Gaussian Quadrature:

Product Integration Rule: integral w(x) f(x) dx ~ sum_j W_j f(x_j) with W_j = integral w(x) l_j(x) dx for the Lagrange basis l_j; exact for polynomials of degree <= n - 1; the singular or oscillating factor w is integrated exactly against the interpolation basis, so convergence needs only the smoothness of f
Product Trapezoid Rule for Algebraic Singularities: for integral(0..1) x**alpha f(x) dx the product weights on a uniform grid are W_j = (1/h) integral(x_(j-1)..x_(j+1)) x**alpha (hat function) dx = h**(alpha+1)((j+1)**(alpha+2) - 2 j**(alpha+2) + (j-1)**(alpha+2))/((alpha+1)(alpha+2)) for j >= 1, with order h**2 for f in C**2
Navot Expansion (Generalised Euler-Maclaurin): for integral(0..1) x**alpha g(x) dx with alpha > -1, the offset trapezoid rule h sum_(k=1..N-1) f(k h) + (h/2) f(1) = I + sum_(j>=0) zeta(-alpha - j) g**(j)(0) h**(alpha + j + 1)/j! + (regular terms at x = 1); machine-checked for alpha = 1/2, g = 1: leading term zeta(-1/2) h**(3/2) with zeta(-1/2) = -0.2078862
Romberg Extrapolation with Singular Exponents (Navot, Bulirsch): when the error expansion has fractional powers h**(alpha + j + 1) the extrapolation sequence must use the exponents of the expansion (Bulirsch's sequence) instead of 2, 4, 6; with the correct exponents convergence is restored (Lyness-Ninham)
Cauchy Principal Value by Gauss-Legendre Subtraction: PV integral(-1..1) f(x)/(x - s) dx ~ sum_k w_k (f(x_k) - f(s))/(x_k - s) + f(s) ln((1 - s)/(1 + s)); exact for polynomials of degree <= 2n - 2 (machine-checked with f = e**x, s = 0.3, n = 8: 1.620314024)
Cauchy Principal Value Gauss Rule (Hunter, Piessens): rules with the Cauchy kernel built from the modified moments of 1/(x - s); QAWC uses a 25-point Clenshaw-Curtis combination with local bisection near s
Hadamard Finite-Part Integral: f.p. integral(a..b) f(x)/(x - s)**2 dx = lim_(eps->0) (integral outside (s - eps, s + eps) - 2 f(s)/eps); Gauss-type rules apply after subtracting f(s) + f'(s)(x - s) (Kutt, Monegato)
Stable Evaluation of Logarithmic-Weight Integrals: integral(0..1) ln(x) f(x) dx by Gauss-Jacobi-type rule with weight ln(1/x) or by tanh-sinh; the transformation x = t**p (p > 1) smooths the endpoint singularity at the cost of a more oscillatory integrand
Chebyshev System (Haar System): functions u_0, ..., u_(m-1) on [a, b] such that every nonzero linear combination has at most m - 1 zeros; extended complete Chebyshev (ECT) systems are those with this property for all leading subsets and generalise polynomials
Krein-Karlin-Studden Theorem: for an ECT system u_0, ..., u_(2n-1) on [a, b] there is a unique n-point Gaussian rule with positive weights exact on the span (the canonical representation of the moment space); n nodes integrate 2n functions
Generalised Gaussian Quadrature (Ma-Rokhlin-Wandzura 1996, Yarvin-Rokhlin, Bremer-Gimbutas-Rokhlin 2010): rules with n' ~ m/2 nodes exact for a non-polynomial function space of dimension m (functions with logarithmic or algebraic singularities, Bessel-like kernels, bandlimited functions), found by Gauss-Newton on the moment equations starting from a fine rule and eliminating nodes
Generalised Gaussian Rules for Singular Functions: spaces spanned by x**i ln(x)**j on (0, 1) have rules with about half as many nodes as functions, enabling high-order integral-equation discretisations near corners (Bremer-Gimbutas, Kapur-Rokhlin corrections are the alternative for log-singular kernels)
Kapur-Rokhlin Quadrature Corrections: trapezoid rule on a uniform grid plus end corrections gamma_j f(x_0 +- j h) with weights chosen for logarithmic, algebraic or Hilbert-type singularities at an endpoint; order 2, 6 or 10 variants for the log singularity
Alpert Hybrid Gauss-Trapezoid Rules (Alpert 1999): trapezoid on a uniform grid with end correction nodes and weights chosen to be exact for x**alpha ln(x)**j f(x) up to order a; used for singular kernels in boundary integral equations
Generalised Gaussian Rules for Exponentials (Yarvin-Rokhlin, Ma-Rokhlin-Wandzura): for the span of e**(-lambda x) with lambda in a bounded range, numerically computed rules use about half as many nodes as the number of exponentials needed to resolve the range to the target accuracy
Sampling Theorem for Exponential Sums (Prony): a sum f(t) = sum_(j=1..n) c_j z_j**t with distinct z_j is determined by 2n equispaced samples f(0), ..., f(2n - 1), so its integral over any interval can be reconstructed exactly from 2n samples (Prony, matrix pencil)
Sum-of-Exponentials Approximation of Power Kernels (Braess-Hackbusch, Beylkin-Monzon): 1/x**beta ~ sum_(j=1..n) omega_j e**(-lambda_j x) on [1, R] with error decaying geometrically in n at a rate proportional to 1/log R; obtained by the trapezoid rule on 1/x**beta = (1/Gamma(beta)) integral(0..inf) t**(beta-1) e**(-x t) dt after t = e**u
Sum of Gaussians for 1/r (Beylkin-Mohlenkamp): 1/r = (2/sqrt(pi)) integral(0..inf) exp(-r**2 s**2) ds ~ (2 h/sqrt(pi)) sum_k e**(k h) exp(-r**2 e**(2 k h)) with relative error about exp(-pi**2/(2h)) uniform in r over many decades (machine-checked: relative error 1.8e-2, 1.0e-4, 7e-9 for h = 1, 1/2, 1/4, at r = 0.01, 1, 100)
Separated Representation for Integral Kernels: replacing 1/norm(x - y) by a sum of Gaussians turns a d-dimensional integral into sums of products of one-dimensional integrals (cost O(d n m) instead of O(m**d)); basis of tensor-structured (Hackbusch-Khoromskij) quadrature
Laplace-Transform Quadrature in Electronic Structure (Almlof, Haser): 1/(epsilon_a + epsilon_b - epsilon_i - epsilon_j) = integral(0..inf) e**(-t (epsilon_a + epsilon_b - epsilon_i - epsilon_j)) dt discretised by a handful of Gauss-type nodes (minimax by Remez), lowering the scaling of MP2 from N**5 to N**4
Duffy and Related Transformations for Singular Simplex Integrals: integral over the triangle f(x, y) dx dy = integral(0..1) integral(0..1) f(u, u v) u du dv; a vertex singularity of order r**(-1) becomes regular after the Jacobian u factor; extends to cubes and tetrahedra (Sauter-Schwab for BEM)

Bayesian and Kernel Quadrature:

Bayesian Quadrature Model (O'Hagan 1991 Bayes-Hermite, Rasmussen-Ghahramani Bayesian Monte Carlo): place a Gaussian process prior f ~ GP(m, k) on the integrand; the integral I = integral f dmu is then Gaussian, and conditioning on data y_i = f(x_i) gives a closed-form posterior for I
Kernel Mean Embedding of a Measure: z(x) = integral k(x, x') dmu(x') (the initial error function, kernel mean); z_i = z(x_i) are the integrals of the kernel against the measure
BQ Posterior Mean: E[I given data] = integral m dmu + z**T K**(-1) (y - m(X)) with K_ij = k(x_i, x_j); for zero prior mean it is sum_i w_i f(x_i) with BQ weights w = K**(-1) z
BQ Posterior Variance: Var[I given data] = integral integral k(x, x') dmu(x) dmu(x') - z**T K**(-1) z (machine-checked: decreases from 4.5e-4 to 1.3e-5 to 1.1e-7 for n = 3, 5, 8 Gaussian-kernel midpoint nodes)
BQ Weights Exactness: the BQ rule integrates exactly every function in span{k(., x_i)} (machine-checked with random coefficients, error 0); the posterior mean is the integral of the kernel interpolant s_X of f, i.e. sum_i w_i f(x_i) = integral s_X dmu
Optimal Kernel Quadrature Weights: among all weights w, the worst-case error e(w, X) = sup over the unit ball of the RKHS of abs(integral f dmu - sum_i w_i f(x_i)) satisfies e**2 = integral integral k dmu dmu - 2 w**T z + w**T K w, minimised by w = K**(-1) z with minimum equal to the BQ posterior variance
Worst-Case Error Representation: e(w, X) = norm(mu_k - sum_i w_i k(x_i, .), H) where mu_k is the kernel mean embedding of mu in the RKHS H (Riesz representer of the integral functional)
Equivalence BQ and Optimal Kernel Quadrature: BQ posterior mean equals the minimum-norm-error kernel quadrature rule; the BQ posterior standard deviation equals the worst-case error of that rule (Karvonen-Sarkka, Oettershagen)
Gaussian Kernel and Gaussian Measure: k(x, x') = exp(-(x - x')**2/(2 l**2)), mu = N(m, s**2): z(x) = (l/sqrt(l**2 + s**2)) exp(-(x - m)**2/(2 (l**2 + s**2))) and integral integral k = l/sqrt(l**2 + 2 s**2) (machine-checked by quadrature to 1e-15)
Gaussian Kernel and Uniform Measure on [a, b]: z(x) = l sqrt(pi/2) (erf((b - x)/(l sqrt(2))) + erf((x - a)/(l sqrt(2)))) (machine-checked)
Brownian Motion Kernel and the Trapezoid Rule (Diaconis 1988): for k(x, y) = min(x, y) on [0, 1] (f(0) = 0 prior) the BQ weights are exactly the trapezoid weights with a rectangle from the last node to 1 (machine-checked: weights (0.25, 0.35, 0.30) at nodes 0.2, 0.5, 0.9); smoother priors give splines
Integrated Brownian Motion and Splines (Sacks-Ylvisaker, Diaconis): the kernel of m-fold integrated Brownian motion gives BQ weights equal to the integrals of the natural spline interpolant of degree 2m + 1 (piecewise linear for m = 0, which is the trapezoid rule)
BQ Convergence in Sobolev RKHS: for the Matern (Sobolev) kernel with smoothness s > d/2 on a bounded domain the worst-case error of BQ with quasi-uniform nodes is O(h**s) with h the fill distance, i.e. O(n**(-s/d)), the minimax optimal rate (Novak-Wozniakowski)
BQ Convergence for the Gaussian Kernel: worst-case error decays faster than any polynomial in n; for fixed bandwidth l and nodes in a compact set the rate is O(exp(-c n**(1/d) log n**(1/d))), but the weights become ill-conditioned (negative large weights)
BQ Ill-Conditioning and Negative Weights: the weights w = K**(-1) z can have both signs and large magnitude, sum abs(w_i) >> integral dmu; regularisation (nugget) K + lambda I trades exactness for stability; positivity of weights can be enforced by Frank-Wolfe or herding
Kernel Herding (Chen-Welling-Smola 2010): x_(n+1) = argmax_x [ z(x) - (1/(n + 1)) sum_(i=1..n) k(x, x_i) ] with equal weights 1/n; a Frank-Wolfe algorithm on the marginal polytope; worst-case error O(1/n) in finite-dimensional RKHS with the mean in the relative interior, O(n**(-1/2)) in general (machine-checked on [0, 1]: error 0.011 at n = 20 versus Monte Carlo scale 0.07)
Frank-Wolfe Bayesian Quadrature (Briol-Oates-Girolami-Osborne 2015): greedy FW with line search gives positive weights summing to 1 and error rate O(1/n) for finite-dimensional RKHS and O(n**(-1/2)) in general; sequential BQ (SBQ) selects points by greedy minimisation of the posterior variance
Greedy Variance Selection (Uncertainty Sampling) for BQ: x_(n+1) = argmax_x Var[f(x) given data] (pure exploration), equivalent to the maximum power function point selection (P-greedy) of kernel interpolation; converges with the power-function rate
WSABI and Warped GP Quadrature (Gunter et al.): model the square root of a non-negative integrand, f = alpha + (1/2) g**2 with g ~ GP; the integral of a GP square is available in closed form for Gaussian kernels; BBQ (Osborne et al.) uses a log transform with linearisation
Stein Kernel and Control Functionals (Oates-Girolami-Chopin 2017): for density p and kernel k define k_p(x, y) = grad_x . grad_y k + s_p(x) . grad_y k + s_p(y) . grad_x k + s_p(x) . s_p(y) k with s_p = grad log p; then integral k_p(x, .) dp = 0 so integrals under p can be computed from sample values alone, giving a zero-mean control variate and a semi-parametric estimator
Stein Points (Chen-Mackey-Gorham et al. 2018): x_n = argmin_x [ k_p(x, x)/2 + sum_(i<n) k_p(x, x_i) ] greedily minimises the kernelised Stein discrepancy; convergence of KSD to zero is proved under conditions on the Stein kernel and the target (Chen et al. 2018)
Stein Thinning (Riabiz et al. 2022): select m of n MCMC samples to greedily minimise KSD to p, correcting burn-in bias and giving a compressed representative sample; weights in the optimal case are w = argmin w**T K_p w with simplex constraints
Kernel Quadrature by Determinantal Point Processes (Belhadji-Bardenet-Chainais 2019): sample nodes from a projection DPP built from the first N Mercer eigenfunctions of k with respect to mu; the expected squared worst-case error is bounded in terms of the tail sum of Mercer eigenvalues beyond N with a prefactor polynomial in N
Kernel Quadrature by Recombination (Hayakawa-Lyons-Oberhauser, Litterer-Lyons): reduce a measure on n atoms to at most M + 1 atoms, preserving the integrals of M test functions (Caratheodory), with complexity O(n M + M**3 log(n/M)); combined with Nystrom or random Fourier features it gives kernel quadrature at O(M**3) cost
Tchakaloff-Caratheodory Theorem: for a measure on a compact set and M continuous functions there exist at most M + 1 positive-weight atoms reproducing all M integrals; the basis of compressed quadrature and recombination
Mercer Expansion and Worst-Case Error: with k(x, y) = sum_m sigma_m phi_m(x) phi_m(y) orthonormal in L2(mu), the squared worst-case error of weights w and nodes X is sum_m sigma_m (integral phi_m dmu - sum_i w_i phi_m(x_i))**2, so rules exact on the leading eigenfunctions are near optimal (Mercer-weighted view)
Monte Carlo as Kernel Quadrature: for i.i.d. samples with weights 1/n the expected squared worst-case error is (1/n)(integral k(x, x) dmu(x) - integral integral k dmu dmu); the rate n**(-1/2) is dimension-free but cannot exploit smoothness
Quasi-Monte Carlo as Kernel Quadrature: with equal weights 1/n the squared worst-case error is integral integral k dmu dmu - (2/n) sum_i z(x_i) + (1/n**2) sum_(i,j) k(x_i, x_j); minimising it is the 'discrepancy' selection of points (support points, kernel herding)
Maximum Mean Discrepancy: MMD(P, Q)**2 = E k(X, X') - 2 E k(X, Y) + E k(Y, Y') with X, X' ~ P and Y, Y' ~ Q; MMD(P, Q) = sup over the RKHS unit ball of abs(E_P f - E_Q f) = the worst-case integration error between P and Q
Characteristic Kernels: k is characteristic if P -> mu_P is injective (Gaussian, Laplace, Matern, inverse multiquadric on R**d; polynomial kernels are not), so MMD = 0 only for P = Q (Sriperumbudur-Gretton-Fukumizu-Lanckriet); related to universality of k
Kernel Embedding Equation: for f in the RKHS H, integral f dmu = <f, mu_k>_H (the integral is a bounded linear functional with representer mu_k, bounded when integral sqrt(k(x, x)) dmu < infinity)
Sobolev Space RKHS Kernels for QMC: anchored Sobolev space on [0, 1]**d with kernel prod_j (1 + gamma_j min(1 - x_j, 1 - y_j)) (anchor at 1) has worst-case error equal to the weighted L2 star discrepancy; unanchored kernel prod_j (1 + gamma_j (1/2 B_2(abs(x_j - y_j)) + B_1(x_j) B_1(y_j)))
Warnock's Formula (L2 Star Discrepancy): D_2*(P)**2 = 3**(-d) - (2**(1-d)/n) sum_i prod_j (1 - x_ij**2) + (1/n**2) sum_(i,i') prod_j (1 - max(x_ij, x_i'j)); machine-checked in 1D for 16 van der Corput points: 1.2410481771e-3 versus numerical integral of (F_n(x) - x)**2
Korobov Space RKHS: periodic Sobolev space with kernel K_alpha(x, y) = sum_(h in Z) r_alpha(h) e**(2 pi i h (x - y)), r_alpha(h) = max(1, abs(h))**(-alpha), alpha > 1; lattice rule worst-case error e**2 = P_alpha(z, n) = -1 + (1/n) sum_(k=0..n-1) prod_j (1 + 2 pi**2 B_2({k z_j/n})) for alpha = 2, since sum_(h != 0) h**(-2) e**(2 pi i h x) = 2 pi**2 B_2({x}) (machine-checked formula)
Walsh Space RKHS (Dick-Pillichshammer): kernel sum_(h >= 0) r(h) wal_h(x) wal_h(y) with Walsh functions wal_h; digital nets have worst-case error given by the dual net sum of r(h) over h in the dual space excluding 0, analogue of lattice rule analysis
Weighted RKHS and Tractability (Sloan-Wozniakowski 1998): product weights gamma_j describing the importance of coordinate j; strong tractability of integration (error eps with n independent of d) holds iff sum_j gamma_j < infinity; tractability iff limsup_(d->infinity) (sum_(j<=d) gamma_j)/log d < infinity
Product and Order-Dependent Weights: product weights gamma_u = prod_(j in u) gamma_j; POD weights (product and order-dependent) gamma_u = Gamma_(abs(u)) prod_(j in u) gamma_j arise in PDE with random coefficients (Kuo-Schwab-Sloan); finite-order weights for ANOVA functions of low order
Random Fourier Features Quadrature (Rahimi-Recht): shift-invariant k(x, y) = integral e**(i w.(x - y)) dpi(w) ~ (1/D) sum_j cos(w_j.(x - y) + ...); Monte Carlo approximation of the kernel, error O(D**(-1/2)) uniformly on compact sets with high probability; integrates k against measures with closed forms
Nystrom Approximation for BQ: replace K by K_(XM) K_(MM)**(-1) K_(MX) with m << n inducing points; BQ weights and variance computed in O(n m**2); error controlled by the Mercer eigenvalue tail
Bayesian Quadrature for Models (Evidence): integral L(theta) pi(theta) dtheta with expensive L is integrated by BQ with a GP on L (or sqrt/log L), with active selection; gives posterior uncertainty on Z and is competitive when L evaluations cost seconds
Probabilistic Numerics View (Hennig-Osborne-Girolami, Briol et al.): numerical integration as Bayesian inference with prior assumptions made explicit; the rule is a posterior mean and error is a posterior variance; classical rules arise from specific priors (trapezoid from Brownian motion, Gauss from certain kernel choices)
Calibration of BQ Variance: posterior standard deviations are meaningful only if the kernel hyperparameters are suitably estimated; plug-in maximum likelihood scaling of the amplitude gives a data-adaptive but over- or under-confident error bar depending on the smoothness mismatch (Karvonen et al., Briol et al.)
Kernel Quadrature on the Sphere and Manifolds: for zonal kernels on S**(d-1) the worst-case error of designs or equal-weight QMC is expressed by Gegenbauer coefficients of the kernel; spherical t-designs give zero error on all spherical harmonics up to degree t

Discrepancy and Quasi-Monte Carlo Error Theory:

Star Discrepancy: D*_N(P) = sup over boxes [0, u) in [0, 1]**d of abs(#{x_i in [0, u)}/N - volume([0, u))); extreme discrepancy D_N uses all boxes [u, v); D*_N <= D_N <= 2**d D*_N
L2 Star Discrepancy: T_N(P) = (integral over [0,1]**d of (#{x_i in [0, u)}/N - u_1 ... u_d)**2 du)**(1/2), computed in closed form by Warnock's formula (machine-checked in 1D)
One-Dimensional Optimal Point Set: for N points in [0, 1] D*_N >= 1/(2N) with equality iff x_i = (2i - 1)/(2N) (midpoints) (machine-checked in the discrepancy code)
Koksma Inequality (d = 1): abs(integral_0^1 f - (1/N) sum f(x_i)) <= V(f) D*_N(P) for f of bounded variation V(f) (machine-checked: 0.00777 <= 1 * 0.015625 for f = x**2 on 64 van der Corput points)
Koksma-Hlawka Inequality: abs(integral over [0,1]**d f - (1/N) sum f(x_i)) <= V_HK(f) D*_N(P) where V_HK is the Hardy-Krause variation; sharp in the sense that for each point set and eps there is f with V_HK(f) = 1 and error >= D*_N - eps (Hlawka, Zaremba)
Generalised Koksma-Hlawka (Hickernell): error <= norm(f, H_K) * D_K(P) where D_K is the discrepancy induced by a reproducing kernel K; reduces to the worst-case error in the RKHS for any kernel
Hardy-Krause Variation: V_HK(f) = sum over nonempty subsets u of {1..d} of the Vitali variation of f restricted to the face x_(not u) = 1; finite for f with continuous mixed derivative d**d f/dx_1...dx_d, V_HK(f) <= sum_u integral abs(d**abs(u) f/dx_u) at x_(not u) = 1
Roth Lower Bound (1954): for any N points in [0, 1]**d the L2 discrepancy satisfies T_N >= c_d (log N)**((d-1)/2)/N; the matching order is attained by higher-order digital nets (Chen-Skriganov 2002)
Schmidt Lower Bound (1972): for any sequence in [0, 1) the star discrepancy satisfies N D*_N >= c log N for infinitely many N; for N-point sets in [0, 1]**2 D*_N >= c log N/N (conjecture D*_N >= c_d (log N)**(d-1)/N for general d is open)
Conjectured Optimal Order: D*_N(point set) = O((log N)**(d-1)/N), D*_N(sequence, first N terms) = O((log N)**d/N); achieved by (t, m, d)-nets and (t, d)-sequences (Niederreiter), Halton, Hammersley sequences
Equivalence of Point Sets and Sequences: a sequence with D*_N <= C (log N)**d/N yields point sets (x_i, i/N) in dimension d + 1 with D*_N <= C' (log N)**d/N and conversely (Roth-Proinov); Hammersley set is the corresponding finite set from Halton
Van der Corput Sequence: x_n = phi_b(n) = sum_j a_j b**(-j-1) for n = sum_j a_j b**j; N D*_N <= (log N)/(3 log 2) + 1 for b = 2 (Faure, machine-checked for N <= 4096 with log2 N/3 + 1); the first 2**m points have D*_N = 1/N exactly (machine-checked)
Van der Corput Discrepancy in Base b: N D*_N <= ((b - 1)/(2 log b)) log N + (b + 1)/2 for the first N points (Niederreiter 1992, Theorem 3.6 with d = 1)
Halton Sequence: x_n = (phi_(b_1)(n), ..., phi_(b_d)(n)) with pairwise coprime bases (the first d primes); N D*_N < d + prod_(i=1..d) ((b_i - 1) log N/(2 log b_i) + (b_i + 1)/2) (Niederreiter), so D*_N = O((log N)**d/N) with constant growing super-exponentially in d
Halton Correlation Problem: for large d the pairs (phi_(b_i), phi_(b_j)) with large primes show strong linear correlation for N < b_i b_j; remedied by leaped Halton (use n*L), scrambled Halton (Faure-Lemieux, Braaten-Weller permutations), generalised Halton (Faure-Lemieux)
Halton Integration Check: for integral over [0, 1]**2 of xy (exact 1/4) the Halton (2, 3) errors are 1.3e-2, 1.7e-3, 2.4e-4 for N = 100, 1000, 10000 versus Monte Carlo errors 1.1e-2, 6.2e-3, 3.2e-3 in the same run (machine-checked)
Hammersley Set: (i/N, phi_(b_1)(i), ..., phi_(b_(d-1))(i)) for i = 0..N - 1; D*_N = O((log N)**(d-1)/N), best order for N-point sets; not extensible in N
Faure Sequence: base b >= d prime, generator matrices C_j = P**(j-1) (Pascal matrix mod b raised to the (j-1)-th power); a (0, d)-sequence in base b (t = 0); D*_N = O((log N)**d/N) with a small constant (Faure 1982)
Niederreiter Sequence: (t, d)-sequence in a prime power base q >= d built from irreducible polynomials over F_q with t = sum_(i=1..d) (deg p_i - 1) (Niederreiter 1988); Niederreiter-Xing sequences achieve the smallest known t via algebraic function fields
(t, m, s)-Net in Base b: a point set of b**m points in [0, 1)**s such that every elementary interval prod_j [a_j b**(-d_j), (a_j + 1) b**(-d_j)) with sum d_j = m - t contains exactly b**t points; t = 0 is the best possible (machine-checked: first 16 points of two Sobol dimensions form a (0, 4, 2)-net)
(t, s)-Sequence in Base b: a sequence such that every block x_(k b**m), ..., x_((k+1) b**m - 1) forms a (t, m, s)-net for all k >= 0 and m >= t; a (t, s)-sequence gives (t, m, s + 1)-nets (Niederreiter)
Existence Conditions for (0, s)-Sequences: a (0, s)-sequence in base b exists iff s <= b; a (0, m, s)-net in base b (m >= 2) exists only if s <= b + 1; hence prime-power bases b >= s allow t = 0 (Niederreiter, Faure)
Discrepancy of (t, s)-Sequences: N D*_N <= C(s, b) b**t (log N)**s + O(b**t (log N)**(s-1)) (Niederreiter 1987); for (t, m, s)-nets D*_N = O(b**t (log N)**(s-1)/N) with N = b**m
Digital Net Construction (Niederreiter): choose generator matrices C_1, ..., C_s over F_b of size m x m; for n = sum_(i<m) n_i b**i the j-th coordinate is sum_(k=1..m) (sum_i c^(j)_(k,i) n_i mod b) b**(-k); quality parameter t is a minimum over linear independence of top rows of C_j (Niederreiter 1987)
Digital Shift and Scrambling: x -> x + sigma (digit-wise mod b) with random sigma preserves the net property and gives an unbiased estimator; Owen scrambling applies a random permutation to digit k that depends on previous digits (nested scrambling), preserving the (t, m, s)-net property almost surely (Owen 1995)
Owen Scrambled Net Variance (Owen 1997): for a scrambled (t, m, s)-net the estimator is unbiased and its variance is at most b**t ((b + 1)/(b - 1))**s times the variance of Monte Carlo with the same n = b**m (gain bound); for smooth f the variance is O(N**(-3) (log N)**(s-1)) (Owen 1997, 1998)
Unbiasedness of Scrambled Nets: each scrambled point is uniform on [0, 1)**s, so E[Q_N] = integral f exactly (machine-checked: mean of 300 scrambled 64-point van der Corput estimates of integral x**2 differs from 1/3 by 4e-5, variance 4e-7 versus Monte Carlo 8e-4)
Matousek Linear Matrix Scrambling: replace the generator matrices C_j by L_j C_j with L_j random lower-triangular invertible matrices plus a random digital shift; same equidistribution and variance rates in practice at much lower cost than full Owen scrambling
Randomised QMC Error Estimation: m independent randomisations give estimates Q_1..Q_m; the sample mean is unbiased, sample variance/m estimates the variance, typically m = 10-30 replications give a confidence interval (L'Ecuyer-Lemieux)
Dropping Sobol Points: skipping or burning the initial segment of a Sobol sequence destroys the net structure; Owen advises using n = 2**m points and not skipping (Owen 2020, 'On dropping the first Sobol point')
Sobol Sequence Definition (Sobol 1967): base 2, dimension j uses a primitive polynomial p_j(x) = x**s + a_1 x**(s-1) + ... + a_(s-1) x + 1 over F_2 and direction numbers v_k = m_k/2**k with the recurrence m_k = 2 a_1 m_(k-1) xor 4 a_2 m_(k-2) xor ... xor 2**(s-1) a_(s-1) m_(k-s+1) xor 2**s m_(k-s) xor m_(k-s), initial m_1..m_s odd with m_i < 2**i
Sobol Gray-Code Construction (Antonov-Saleev): x_(n+1) = x_n xor v_c where c is the index of the rightmost zero bit of n in binary; first points in dimension 1: 0, 0.5, 0.75, 0.25, 0.375, 0.875, 0.625, 0.125 (machine-checked)
Sobol Quality Parameter: t <= sum_(j=1..d) (deg(p_j) - 1) for the d-dimensional Sobol sequence (Sobol); Joe-Kuo direction numbers optimise two-dimensional projections and give much better practical behaviour than Sobol's original initial numbers
Sobol Properties A and A' (Sobol 1976): Property A: any 2**d consecutive points have exactly one point in each of the 2**d subcubes obtained by halving every coordinate; Property A': same for 4**d consecutive points and the 4**d subcubes of quartering (for first d dimensions)
Sobol Sequence in Two Dimensions (poly x + 1, m_1 = 1): points 0, 0.5, 0.25, 0.75, 0.375, 0.875, 0.125, 0.625 in the second coordinate, pairing with van der Corput in the first to form a (0, m, 2)-net for every m (machine-checked for m = 4)
Rank-1 Lattice Rule: Q_n f = (1/n) sum_(k=0..n-1) f({k z/n}) with generating vector z in {1..n-1}**d, fractional part componentwise; dual lattice L^perp = {h in Z**d: h.z = 0 mod n}; for f with absolutely convergent Fourier series Q_n f - integral f = sum_(h in L^perp, h != 0) f_hat(h)
Lattice Rule Aliasing Error: for periodic f with Fourier coefficients f_hat(h) the lattice rule error is the sum of f_hat over nonzero dual lattice points; hence small error needs the dual lattice to avoid low-frequency h (Zaremba index, figure of merit)
Korobov Lattice: z = (1, a, a**2, ..., a**(d-1)) mod n, only one parameter a to search; Korobov lattices attain the same rates as general rank-1 lattices for P_alpha (Korobov 1959, Niederreiter)
Fibonacci Lattice (d = 2): n = F_m, z = (1, F_(m-1)); D*_N = O(log N/N) (Zaremba), the best known 2D lattice; machine-checked P_2 values: 1.60e-2 (n = 89), 2.77e-3 (n = 233), 4.66e-4 (n = 610), 7.71e-5 (n = 1597), decaying like n**(-2) log n
Zaremba Index and Figure of Merit: rho(z, n) = min over nonzero h in the dual lattice of prod_j max(1, abs(h_j)); large rho gives small star discrepancy via the Zaremba-Niederreiter bound D*_n <= 1 - (1 - 1/n)**d + R(z, n)/2 with R(z, n) = sum over nonzero dual lattice points h with abs(h_j) < n/2 of prod_j 1/max(1, abs(h_j))
Rank-1 Lattice P_alpha Criterion: P_alpha(z, n) = sum_(h in L^perp, h != 0) prod_j max(1, abs(h_j))**(-alpha) = -1 + (1/n) sum_(k=0..n-1) prod_j (1 + sum_(h != 0) abs(h)**(-alpha) e**(2 pi i h k z_j/n)) for alpha > 1
Korobov Space Worst-Case Error: sup over the unit ball of the Korobov space E_alpha of abs(Q_n f - I f) = P_alpha(z, n)**(1/2) (Sloan-Joe)
Component-by-Component Construction (Sloan-Reztsov, Kuo, Nuyens-Cools): z_1 = 1; given z_1..z_(j-1), choose z_j in {1..n - 1} (n prime) minimising the worst-case error of the j-dimensional rule; machine-checked: n = 101, d = 3 yields z = (1, 39, 14)
Fast CBC (Nuyens-Cools 2006): for n prime the search over z_j can be done by circulant matrix-vector products with FFT, total cost O(d n log n) and memory O(n)
CBC Error Bound (Kuo 2003, Dick-Kuo-Sloan survey): for prime n, product weights gamma_j and lambda in (1/alpha, 1], the CBC lattice rule satisfies e**2 <= ((1/(n - 1)) (prod_(j=1..d) (1 + 2 gamma_j**lambda zeta(alpha*lambda)) - 1))**(1/lambda); hence e = O(n**(-alpha/2 + delta)) with a constant independent of d when sum_j gamma_j**(1/alpha) < infinity
Lattice Rules for Non-Periodic Functions: the baker's (tent) transformation phi(x) = 1 - abs(2x - 1) applied to each coordinate of a randomly shifted lattice gives O(n**(-1 + delta)) for Lipschitz mixed derivatives, and O(n**(-2 + delta)) for f with mixed second derivatives (Hickernell 2002, Cools-Kuo-Nuyens); Korobov periodising transformations (polynomial or Sidi) give analogous rates
Periodising Transformations: x = psi(t) with psi' vanishing to order r at 0 and 1, e.g. psi(t) = 3 t**2 - 2 t**3 (r = 1), psi(t) = t**3 (10 - 15 t + 6 t**2) (r = 2); Sidi sin**m maps; makes a smooth non-periodic integrand periodic enough for lattice rules to reach higher order
Randomly Shifted Lattice Rule (Cranley-Patterson): Q(f; Delta) = (1/n) sum_k f({k z/n + Delta}), Delta ~ U[0, 1)**d; unbiased; variance equals the sum of squared Fourier coefficients over the dual lattice (machine-checked: shifted Fibonacci lattice n = 233 error std 6.2e-3 versus Monte Carlo 8.0e-2 for exp(x + y))
Embedded and Extensible Lattice Rules (Hickernell-Hong-L'Ecuyer-Lemieux 2000): n_1 divides n_2 divides ... with z shared across all n_i so that sequentially doubling n reuses all points; constructed by CBC for each level (Cools-Kuo-Nuyens)
Polynomial Lattice Rules (Niederreiter 1992): q in F_b[x] of degree m and g_j in F_b[x]; point set P = {(v_m(h(x) g_1(x)/q(x)), ..., v_m(h g_s/q)) : deg h < m}; a digital net with generator matrices Hankel matrices; CBC construction (Korobov, Dick-Kuo-Pillichshammer-Sloan) gives (t, m, s)-nets of quality comparable to Sobol
Higher-Order Digital Nets (Dick 2008): interlacing digits of d*s coordinates gives nets achieving error O(N**(-alpha) (log N)**(alpha s)) for integrands with alpha mixed derivatives (any alpha >= 1), beyond the O(N**(-1)) of classical nets
Interlaced Polynomial Lattice Rules (Goda-Dick 2015): interlacing factor alpha applied to polynomial lattice point sets reaches the higher-order QMC rate N**(-alpha + delta) with CBC-constructible generating vectors
Effective Dimension (Caflisch-Morokoff-Owen): ANOVA decomposition f = sum_u f_u with variances sigma_u**2; superposition dimension is the smallest s with sum_(abs(u) <= s) sigma_u**2 >= p sigma**2 (p = 0.99), truncation dimension the smallest s with sum_(u subset {1..s}) sigma_u**2 >= p sigma**2; QMC works well when these are small even if the nominal d is large
Brownian Bridge and PCA Constructions (Caflisch-Morokoff-Owen, Acworth-Broadie-Glasserman, Imai-Tan): reorder the Gaussian variables generating Brownian paths so that the first QMC coordinates carry most variance, lowering the effective dimension of path-dependent finance integrals
Inverse CDF Transformation for QMC: map uniform QMC points to Gaussians by x_i = Phi**(-1)(u_i) (Acklam, Moro, Wichura); Box-Muller is not recommended since it breaks the low-discrepancy structure of the points
Curse of Dimensionality for Deterministic Rules (Bakhvalov): for f in C**r([0, 1]**d) with bounded derivatives any deterministic rule needs n >= c eps**(-d/r) points; QMC bypasses this only for functions with additional mixed-smoothness or weighted structure
Tractability Classification (Novak-Wozniakowski): integration in weighted Korobov or Sobolev spaces is polynomially tractable if sum_j gamma_j**p < infinity for some p; product weights gamma_j = j**(-q) with q > 1 give strong polynomial tractability
Sequential Monte Carlo and Array-RQMC (L'Ecuyer-Lecot-Tuffin): for Markov chain simulations use an n-point RQMC set at each step with a sorting map that matches chain states to points; improves variance for smooth problems
Completely Uniformly Distributed Sequences for MCMC (Chentsov, Owen-Tribble): replacing i.i.d. uniform inputs of an MCMC sampler by CUD points (e.g. from a small LCG over its full period) can improve convergence rates to O(n**(-1 + delta)) in some Metropolis-within-Gibbs examples
Multilevel QMC (Giles-Waterhouse 2009, Kuo-Schwab-Sloan 2015): use randomised QMC points at each MLMC level; cost O(eps**(-2 + delta)) or better for smooth integrands against O(eps**(-2)) for MLMC
QMC for Elliptic PDE with Random Coefficients (Kuo-Schwab-Sloan 2012): CBC-constructed lattice rules with POD weights give dimension-independent error O(n**(-1 + delta)) for expected linear functionals of the solution under summability conditions on the coefficient expansion

Monte Carlo Variants in Function Space:

Control Variate Estimator: I_hat = (1/n) sum_i (f(X_i) - beta (g(X_i) - E g)) with E g known; optimal beta* = Cov(f, g)/Var(g); variance reduced by the factor 1 - rho**2 with rho = Corr(f, g) (unbiased for any beta)
Multiple and Function-Space Control Variates: use g_1..g_m with known means, beta* = Sigma_gg**(-1) Cov(g, f); the residual variance is the squared L2(mu) distance of f from span{g_j} plus constants; choosing g_j as orthogonal polynomials, Fourier or kernel-interpolant features turns the estimator into a regression-based quadrature
Zero-Variance Control Variates (Assaraf-Caffarel, Mira-Solgi-Imparato): for target pi on R**d and trial function psi, g = Delta psi + grad psi . grad log pi has zero mean under pi (boundary decay); polynomial psi gives a parametric family; with psi chosen by regression the variance of the estimator vanishes if f is in the span
Importance Sampling Estimator: I = E_q[f(X) p(X)/q(X)], estimator (1/n) sum f(X_i) w(X_i), w = p/q, unbiased if q > 0 whenever f p != 0; variance (1/n)(E_q[f**2 w**2] - I**2) finite only if E_p[f**2 w] < infinity
Optimal Importance Density: q*(x) proportional to abs(f(x)) p(x) minimises the variance, which equals (E_p abs(f))**2 - I**2 (zero for f >= 0); unusable in practice since the normalising constant is I itself; motivates adaptive IS and cross-entropy
Self-Normalised Importance Sampling: I_hat = sum_i w_i f(X_i)/sum_i w_i with unnormalised weights; consistent with O(1/n) bias, requires p and q only up to constants; ESS = (sum w_i)**2/sum w_i**2 measures degeneracy
Multiple Importance Sampling (Veach-Guibas): combine proposals q_1..q_K with weights w_k(x); the balance heuristic w_k = n_k q_k/sum_j n_j q_j is near-optimal (variance at most the optimum plus a bounded term, Veach 1997); deterministic mixture weights give lower variance than per-sample weights (Owen-Zhou)
Defensive Mixture Importance Sampling (Hesterberg 1995): q = alpha p + (1 - alpha) q_0, alpha in (0, 1), bounds the weight p/q <= 1/alpha and the estimator variance by roughly (1/alpha) times the plain Monte Carlo variance
Cross-Entropy Method (Rubinstein): update the parameter theta of q_theta to maximise E_p[f(X) ln q_theta(X)] (minimising KL(p f/I, q_theta) for f >= 0) with closed-form updates in exponential families; applied to rare-event simulation and optimisation
Adaptive and Population Importance Sampling (PMC, AMIS): proposals updated from weighted samples of previous stages, deterministic mixture reweighting (AMIS) yields unbiased consistent estimators; adaptation by moment matching or stochastic approximation
Stratified Sampling: partition the domain into strata D_k with probabilities p_k and sample n_k points in each; variance sum_k p_k**2 sigma_k**2/n_k which is no larger than plain Monte Carlo with proportional allocation and is minimised by n_k proportional to p_k sigma_k (Neyman allocation)
Latin Hypercube Sampling (McKay-Beckman-Conover 1979): n points with one in each of n equal-probability slices of every coordinate; Var(LHS) <= (n/(n - 1)) Var(MC) for every square-integrable f (Stein 1987), and the additive part of f is integrated with variance o(1/n) (Owen)
Antithetic Variates: pair X with its reflection X' = 1 - X (or -X); for f monotone in each coordinate Cov(f(X), f(X')) <= 0 and the variance is reduced by the factor (1 + rho)/2 relative to 2n independent samples, with rho = Corr(f(X), f(X')) <= 0
Conditional Monte Carlo (Rao-Blackwellisation): replace f(X, Y) by E[f(X, Y) given Y]; variance never increases (Var f >= Var E[f given Y]) by the law of total variance
Multilevel Monte Carlo (Heinrich 2001, Giles 2008): telescoping identity E[P_L] = E[P_0] + sum_(l=1..L) E[P_l - P_(l-1)] estimated by independent Monte Carlo with coupled pairs (P_l, P_(l-1)) at each level (machine-checked exact for the Euler scheme of geometric growth)
MLMC Complexity Theorem (Giles 2008): if abs(E[P_l - P]) <= c_1 2**(-alpha l), V_l <= c_2 2**(-beta l), cost per sample c_3 2**(gamma l) and alpha >= (1/2) min(beta, gamma), then the cost for mean-square error eps**2 is O(eps**(-2)) for beta > gamma, O(eps**(-2) (log eps)**2) for beta = gamma and O(eps**(-2 - (gamma - beta)/alpha)) for beta < gamma
MLMC for SDE Discretisations: Euler-Maruyama has weak order 1, strong order 1/2 so beta = 1, gamma = 1 and cost O(eps**(-2) (log eps)**2); the Milstein scheme has beta = 2 (strong order 1) and cost O(eps**(-2)) for Lipschitz payoffs (Giles 2008)
MLMC Optimal Sample Allocation: N_l = ceil(2 eps**(-2) sqrt(V_l/C_l) sum_(k=0..L) sqrt(V_k C_k)) minimises total cost for variance eps**2/2; the discretisation bias is controlled by the finest level L
Randomised (Unbiased) MLMC (Rhee-Glynn 2015): Z = sum_(l=0..N) Delta_l/P(N >= l) with random truncation level N has E Z = E[P_inf] exactly with no discretisation bias, finite variance and finite expected cost if V_l decays faster than 2**(-gamma l) in the sense of Rhee-Glynn conditions
Multi-Index Monte Carlo (Haji-Ali-Nobile-Tempone): mixed differences over several discretisation parameters, with sparse index sets reducing cost when mixed smoothness holds, giving dimension-insensitive rates
Richardson-Romberg Monte Carlo (Talay-Tubaro, Lemaire-Pages): combine estimators at step sizes h and h/2, 2 E P_(h/2) - E P_h, to cancel the leading weak error term of order h
Quasi-Monte Carlo Control Variates and Sequential Designs: control variates may be combined with randomised QMC; best results when the control variate captures the smooth part of f and QMC integrates the residual
Zero-Variance Importance Sampling in Function Space (Girsanov-type change of measure): for an SDE functional E[F(X)] the optimal drift change makes the importance-weighted payoff almost constant; approximated by Hamilton-Jacobi-Bellman or neural parametrisation of the control (Hartmann-Schutte)

Asymptotic Contour and Laplace-Type Approximations:

Laplace Method (Interior Maximum): integral(a..b) g(x) e**(M phi(x)) dx ~ g(x_0) sqrt(2 pi/(M abs(phi''(x_0)))) e**(M phi(x_0)) as M -> infinity, with phi having a unique interior maximum at x_0, phi''(x_0) < 0, g(x_0) != 0, g and phi smooth
Laplace Method Second-Order Term: for I(M) = integral g(x) e**(-M f(x)) dx with f''(x_0) = a > 0 at the minimum, I ~ sqrt(2 pi/(M a)) e**(-M f_0) (g_0 + (1/M)(g''/(2a) - g' f'''/(2 a**2) - g_0 f''''/(8 a**2) + 5 g_0 f'''**2/(24 a**3)) + O(M**(-2))); machine-checked for f = x**2/2 + x**4/4, g = 1: correction -3/(4M) (ratios 0.9685, 0.9861, 0.9928 versus 1 - 3/(4M) = 0.9625, 0.985, 0.9925 for M = 20, 50, 100)
Laplace Method at an Endpoint with Nonzero Slope: integral(a..b) g(x) e**(-M f(x)) dx ~ g(a) e**(-M f(a))/(M f'(a)) when f'(a) > 0 is the minimum at the left endpoint
Laplace Method at an Endpoint with Vanishing Slope: if f'(a) = 0, f''(a) > 0 the endpoint contributes half the interior value: (1/2) g(a) sqrt(2 pi/(M f''(a))) e**(-M f(a))
Laplace Method for Degenerate Minimum: if f(x) - f_0 ~ a (x - x_0)**p (p even) then integral g e**(-M f) ~ g(x_0) (2 Gamma(1/p)/p) (M a)**(-1/p) e**(-M f_0); machine-checked for p = 4, a = 0.7, M = 30: 0.84683 = Gamma(1/4)/(2 (M a)**(1/4))
Laplace Method in R**n: integral g(x) e**(-M f(x)) dx ~ (2 pi/M)**(n/2) g(x_0) e**(-M f(x_0))/sqrt(det Hess f(x_0)) at a nondegenerate minimum; relative error O(1/M)
Laplace Approximation of Evidence and BIC: Z = integral e**(l(theta)) pi(theta) dtheta ~ e**(l(theta_hat)) pi(theta_hat) (2 pi)**(d/2) det(-Hess l(theta_hat))**(-1/2); -2 log Z ~ BIC = -2 l(theta_hat) + d log n for n i.i.d. observations up to O(1) terms
Tierney-Kadane Approximation: posterior expectation E[g given data] = integral g e**(l + log pi)/integral e**(l + log pi) is approximated by the ratio of two Laplace approximations (fully exponential form) with relative error O(n**(-2)) for positive g instead of O(n**(-1))
Stirling Series: Gamma(z + 1) ~ sqrt(2 pi z) (z/e)**z (1 + 1/(12 z) + 1/(288 z**2) - 139/(51840 z**3) - 571/(2488320 z**4) + ...) as z -> infinity in abs(arg z) < pi (machine-checked at z = 20: relative error 2e-10 after four terms)
Stirling for Factorials by Laplace: n! = integral(0..inf) t**n e**(-t) dt, substituting t = n s and applying Laplace at s = 1 gives sqrt(2 pi n) (n/e)**n (1 + 1/(12 n) + ...) (machine-checked first two terms for n = 5, 10, 20)
Gamma Function Ratio: Gamma(z + a)/Gamma(z + b) ~ z**(a - b) (1 + (a - b)(a + b - 1)/(2 z) + O(z**(-2))) as z -> infinity (Tricomi-Erdelyi; machine-checked at z = 50, a = 0.3, b = 1.1 with error 7e-6)
Central Binomial Coefficient: binomial(2n, n) ~ 4**n/sqrt(pi n) (1 - 1/(8 n) + 1/(128 n**2) + ...) (machine-checked first correction at n = 50)
Watson's Lemma: if f(t) ~ sum_(k>=0) a_k t**(k alpha + beta - 1) as t -> 0+ (alpha > 0, beta > 0) and f is integrable with at most exponential growth, then integral(0..inf) e**(-x t) f(t) dt ~ sum_k a_k Gamma(k alpha + beta)/x**(k alpha + beta) as x -> infinity
Watson Lemma Example: integral(0..inf) e**(-x t)/(1 + t) dt = e**x E_1(x) ~ sum_(k>=0) (-1)**k k!/x**(k+1), a divergent asymptotic series; machine-checked at x = 15: 0.062720 versus the 8-term partial sum 0.062720
Optimal Truncation of Asymptotic Series: for the divergent series above the terms decrease until k ~ x and then increase; truncating at the smallest term gives error of order e**(-x) (exponentially small beyond all orders); Stokes phenomena and Borel resummation (Borel sum integral e**(-s) /(1 + s/x) ds / x) recover the function
Borel Summation: for a series sum a_k x**(-k-1) with a_k ~ k!, B(s) = sum a_k s**k/k! has a finite radius of convergence; the Borel sum is integral(0..inf) e**(-x s) B(s) ds when B continues analytically along the positive axis; non-uniqueness arises when singularities lie on the axis (lateral Borel sums)
Method of Steepest Descent (Saddle Point): I = integral over C of g(z) e**(M f(z)) dz ~ g(z_0) sqrt(2 pi/(-M f''(z_0))) e**(M f(z_0)) with the square root branch fixed by the direction of steepest descent through the saddle z_0 (f'(z_0) = 0), after deforming C into the steepest descent path where Im f is constant
Steepest Descent Contours: through a saddle with f''(z_0) = a e**(i theta) the steepest descent directions are arg(z - z_0) = (pi - theta)/2 and (3 pi - theta)/2 (the two directions where e**(M f) decays fastest); constant-phase property is the reason the leading term is non-oscillatory
Airy Function Asymptotics (Saddle Points): Ai(x) ~ e**(-zeta)/(2 sqrt(pi) x**(1/4)) (1 - 5/(72 zeta) + 385/(10368 zeta**2) - ...), zeta = (2/3) x**(3/2), x -> +infinity; machine-checked at x = 4 (0.000951 versus 0.000950 with first correction)
Airy Function Growing Solution: Bi(x) ~ e**zeta/(sqrt(pi) x**(1/4)) (1 + 5/(72 zeta) + ...), x -> +infinity; machine-checked at x = 4: 83.85 versus 83.71 with first correction
Airy Function Oscillatory Region: Ai(-x) ~ (1/(sqrt(pi) x**(1/4))) (sin(zeta + pi/4) - (5/(72 zeta)) cos(zeta + pi/4) + ...), zeta = (2/3) x**(3/2), x -> +infinity (machine-checked at x = 4: -0.07044 versus Ai(-4) = -0.07027; at x = 8: -0.052710 versus -0.052705)
Airy Integral Representation: Ai(x) = (1/(2 pi i)) integral from infinity e**(-i pi/3) to infinity e**(i pi/3) of exp(t**3/3 - x t) dt; saddle points t = +-sqrt(x); the contour passes through t = +sqrt(x) for x > 0 and through both saddles for x < 0, producing the exponentially small and oscillatory regimes
Stokes Phenomenon (Ai): the subdominant exponential e**(+zeta) is switched on in the asymptotic expansion of Ai(z) across the Stokes line arg z = +-2 pi/3 (where e**(-zeta) is maximally dominant), smoothly through an error function of width ~ sqrt(abs(zeta)) (Berry smoothing); the anti-Stokes lines are arg z = +-pi/3, pi
Stationary Phase (Kelvin): integral g(x) e**(i M phi(x)) dx ~ g(x_0) sqrt(2 pi/(M abs(phi''(x_0)))) e**(i M phi(x_0) + i (pi/4) sign(phi''(x_0))) for a nondegenerate stationary point phi'(x_0) = 0 as M -> infinity (machine-checked: integral exp(i x t**2 - t**2) dt = sqrt(pi/(1 - i x)) versus the leading term at x = 60)
Stationary Phase Degenerate Points: if phi'(x_0) = phi''(x_0) = 0 and phi'''(x_0) != 0 the contribution is of order M**(-1/3) (Airy-type); if phi - phi_0 ~ c (x - x_0)**p with p even, integral e**(i M phi) ~ (2 Gamma(1/p)/p) (M abs(c))**(-1/p) e**(i sign(c) pi/(2p)) times e**(i M phi_0) g(x_0)
Stationary Phase for Bessel Functions: J_nu(x) ~ sqrt(2/(pi x)) cos(x - nu pi/2 - pi/4) from J_n(x) = (1/pi) integral(0..pi) cos(n t - x sin t) dt (integer n) with stationary points t = +-pi/2 (machine-checked for nu = 0, x = 50: leading term 0.05606 versus exact 0.05581, the 0.4% gap being the O(1/x) correction)
Hankel Asymptotic Expansion of J_nu: J_nu(x) ~ sqrt(2/(pi x)) (P cos chi - Q sin chi), chi = x - nu pi/2 - pi/4, P ~ 1 - (mu - 1)(mu - 9)/(2! (8x)**2) + ..., Q ~ (mu - 1)/(8 x) - (mu - 1)(mu - 9)(mu - 25)/(3! (8x)**3) + ..., mu = 4 nu**2 (machine-checked for nu = 0, x = 50 to 1.7e-9)
Modified Bessel K Asymptotics: K_nu(x) ~ sqrt(pi/(2x)) e**(-x) (1 + (mu - 1)/(8x) + (mu - 1)(mu - 9)/(2! (8x)**2) + ...), mu = 4 nu**2, x -> +infinity (machine-checked for nu = 1, x = 8 with relative error 3e-5 after four terms)
Modified Bessel I Asymptotics: I_nu(x) ~ e**x/sqrt(2 pi x) (1 - (mu - 1)/(8x) + (mu - 1)(mu - 9)/(2! (8x)**2) - ...), x -> +infinity (exponentially small K-type correction omitted)
Debye Uniform Expansion: J_nu(nu sech alpha) ~ e**(nu (tanh alpha - alpha))/sqrt(2 pi nu tanh alpha) * (1 + U_1(coth alpha)/nu + ...), alpha > 0 fixed, nu -> infinity, U_1(p) = (3 p - 5 p**3)/24 (leading term at nu = 20, alpha = 0.5: 0.0615 versus exact 0.0578, the 6% gap being the O(1/nu) term)
Olver Uniform Expansion at the Transition Region: J_nu(nu z) ~ (4 zeta/(1 - z**2))**(1/4) (Ai(nu**(2/3) zeta)/nu**(1/3)) sum_k A_k(zeta)/nu**(2k) + (Ai'(nu**(2/3) zeta)/nu**(5/3)) sum_k B_k(zeta)/nu**(2k), uniformly for z in (0, infinity) with (2/3) zeta**(3/2) = ln((1 + sqrt(1 - z**2))/z) - sqrt(1 - z**2) for 0 < z <= 1
Coalescing Saddle Points (Chester-Friedman-Ursell): for I = integral g(z) e**(M f(z)) dz with two saddles merging at a parameter value, map f(z) = (1/3) w**3 - zeta w + A and write I ~ e**(M A) [p_0 M**(-1/3) Ai(M**(2/3) zeta) + q_0 M**(-2/3) Ai'(M**(2/3) zeta)] (on an Airy-type contour) where p_0, q_0 are determined by g at the two saddles; uniform in zeta through the coalescence
Saddle Near a Pole (van der Waerden, Bleistein): for I = integral g(z) e**(M f(z))/(z - a) dz with the pole a close to the saddle, the leading term involves the complementary error function of sqrt(M) times (f(z_0) - f(a))**(1/2), plus the algebraic saddle contribution; uniform as a -> z_0 (the pole contribution is a residue when the contour crosses a)
Saddle Near an Endpoint (Bleistein 1966): endpoint within O(M**(-1/2)) of the saddle gives integral ~ erfc-type function of sqrt(M)(difference); standard Laplace results hold when the endpoint is at distance >> M**(-1/2)
Pearcey Integral and Cusp Catastrophe: P(x, y) = integral exp(i (t**4 + x t**2 + y t)) dt describes three coalescing saddles; the uniform expansion for integrals with a quartic phase near the cusp is expressed through P(x M**(1/2), y M**(3/4)) (Pearcey 1946, Berry-Howls)
Hayman Admissible Saddle Point: for f(z) = sum a_n z**n entire with positive coefficients admissible, a_n ~ f(r_n)/(r_n**n sqrt(2 pi b(r_n))) where r_n solves r f'(r)/f(r) = n and b(r) = r d/dr (r f'(r)/f(r)); machine-checked for f = e**z where it reproduces Stirling (ratio 1.0028 at n = 30)
Darboux and Flajolet-Odlyzko Transfer: if f(z) ~ C (1 - z/rho)**(-alpha) near the dominant singularity rho and analytic in a Delta-domain, then [z**n] f(z) ~ C n**(alpha - 1) rho**(-n)/Gamma(alpha) (alpha not a nonpositive integer); logarithmic factors give (log n)**k terms
Daniels Saddlepoint Approximation: the density of the mean of n i.i.d. variables with cumulant generating function K is approximated by f_n(x) ~ sqrt(n/(2 pi K''(s))) e**(n (K(s) - s x)) with K'(s) = x; relative error O(1/n), and exact after renormalisation for the gamma family (machine-checked for the mean of n = 10 Exp(1): ratio exact/approximation 0.9917 = 1 - 1/(12 n))
Lugannani-Rice Tail Approximation: P(X_bar > x) ~ 1 - Phi(r) + phi(r) (1/u - 1/r) with r = sign(s) sqrt(2 n (s x - K(s))), u = s sqrt(n K''(s)); uniformly accurate to relative O(1/n) and remains finite at x = E X (machine-checked on the mean of 10 Exp(1): 0.10940 versus exact 0.10942)
Large-Deviation Limit (Cramer): P(X_bar > x) = exp(-n I(x) + o(n)) with rate function I(x) = sup_s (s x - K(s)) (Legendre-Fenchel transform), the exponential tilt s = s(x) solves K'(s) = x
Exponential Tilting and Importance Sampling at the Saddle Point: sampling from the tilted distribution dP_s/dP = e**(s X - K(s)) makes the rare event typical, giving asymptotically efficient (log-efficient) importance sampling for P(X_bar > x) (Siegmund, Sadowsky-Bucklew)
WKB (Liouville-Green) Approximation: for y'' = M**2 Q(x) y with Q != 0, y ~ Q**(-1/4) exp(+- M integral sqrt(Q) dx) (1 + O(1/M)); Olver's error bound is controlled by the total variation of the error-control function integral Q**(-1/4) d**2/dx**2 (Q**(-1/4)) dx
WKB Connection at a Simple Turning Point (Langer, Olver): near Q(x_0) = 0 with Q > 0 for x > x_0 the uniform approximation is y ~ (zeta/Q)**(1/4) Ai(M**(2/3) zeta), zeta defined by (2/3) zeta**(3/2) = integral(x_0..x) sqrt(Q) dx, and by analytic continuation with zeta < 0 for x < x_0
Bohr-Sommerfeld Quantisation from WKB: integral between turning points of p(x) dx = (n + 1/2) pi hbar for the Schrodinger equation -(hbar**2/2m) psi'' + V psi = E psi, p = sqrt(2m(E - V)), n = 0, 1, 2, ...; exact for the harmonic oscillator (E_n = hbar omega (n + 1/2))
Method of Moments for Laplace-Type Integrals in Probability: for X ~ density e**(-n h(x)) the Laplace method gives E g(X) ~ g(x_0) + (1/n)(g''/(2 h'') - g' h'''/(2 h''**2)) + O(n**(-2)) with x_0 the mode (delta method form)

Tanh-Sinh Test Integrals and Gauss Rule Tables:

| Integral (tanh-sinh test, h-doubling) | Exact value and machine-checked observation |
|---|---|
| **Smooth and endpoint-regular integrands (tanh-sinh with complementary abscissas)** | |
| integral(0..1) t ln(1 + t) dt | 1/4; error 3.9e-5, 3.7e-12, 2.8e-17 for h = 1/2, 1/4, 1/8 |
| integral(0..1) t**2 arctan t dt | (pi - 2 + 2 ln 2)/12; error 1.8e-4, 1.2e-11, 8e-17 for h = 1/2, 1/4, 1/8 |
| integral(0..1) ln(t) ln(1 - t) dt | 2 - pi**2/6; error 2.9e-5, 6.5e-13, 5.6e-17 for h = 1/2, 1/4, 1/8 |
| **Endpoint singularities (algebraic and logarithmic)** | |
| integral(0..1) sqrt(t) ln t dt | -4/9; error 5.2e-6, 3.3e-13, 5.6e-17 for h = 1/2, 1/4, 1/8 |
| integral(0..1) ln(t)**2 dt | 2; error 1.1e-5, 4.1e-13, 0 for h = 1/2, 1/4, 1/8 |
| integral(0..1) t**(-1/2) dt | 2; error 4.6e-7, 2.7e-15, 0 for h = 1/2, 1/4, 1/8 |
| integral(0..1) ln(t)/sqrt(t) dt | -4; error 4.8e-7, 1.5e-14, 8.9e-16 for h = 1/2, 1/4, 1/8 |
| integral(0..1) sqrt(-ln t) dt | sqrt(pi)/2; error 1.2e-6, 1.4e-14, 1.1e-16 for h = 1/2, 1/4, 1/8 |
| integral(0..1) sqrt(1 - t**2) dt | pi/4; error 2.9e-5, 1.5e-12, 2.2e-16 for h = 1/2, 1/4, 1/8 |
| integral(0..1) sqrt(t)/sqrt(1 - t**2) dt | 2 sqrt(pi) Gamma(3/4)/Gamma(1/4); error 1.4e-6, 8.2e-13, 2.2e-16 for h = 1/2, 1/4, 1/8 |
| integral(0..1) dt/sqrt(t (1 - t)) | pi; error 2.0e-8, 8.9e-16 for h = 1/2, 1/4 (Chebyshev-weight integrals are almost exact) |
| **Truncation limits** | |
| integral(0..1) t**(-0.9) dt | 10; with t_max = 4.2 the truncation tail 10 x_min**0.1 dominates (errors 4.8e-4, 3.0e-4, 2.3e-4 for h = 1/4, 1/8, 1/16): the cutoff t_max must grow as the singularity strength alpha -> -1 |
| **Gauss-Legendre (weight 1 on (-1, 1)), nodes and weights (machine-checked)** | |
| n = 2 | nodes +-1/sqrt(3) = +-0.5773502692, weights 1, 1 |
| n = 3 | nodes 0, +-sqrt(3/5) = +-0.7745966692, weights 8/9, 5/9 |
| n = 4 | nodes +-0.3399810436, +-0.8611363116, weights 0.6521451549, 0.3478548451 |
| n = 5 | nodes 0, +-0.5384693101, +-0.9061798459, weights 0.5688888889, 0.4786286705, 0.2369268851 |
| **Gauss-Hermite (weight exp(-x**2) on R), nodes and weights (machine-checked)** | |
| n = 2 (part 2 view) | nodes +-1/sqrt(2) = +-0.7071067812, weights sqrt(pi)/2 = 0.8862269255 |
| n = 3 (part 2 view) | nodes 0, +-sqrt(3/2) = +-1.2247448714, weights 2 sqrt(pi)/3 = 1.1816359006 and sqrt(pi)/6 = 0.2954089752 |
| n = 4 (part 2 view) | nodes +-0.5246476233, +-1.6506801239, weights 0.8049140900, 0.0813128354 |
| **Gauss-Laguerre (weight exp(-x) on (0, inf)), nodes and weights (machine-checked)** | |
| n = 2 (part 2 view) | nodes 2 - sqrt(2) = 0.5857864376 and 2 + sqrt(2) = 3.4142135624, weights (2 + sqrt(2))/4 = 0.8535533906 and (2 - sqrt(2))/4 = 0.1464466094 |
| n = 3 (part 2 view) | nodes 0.4157745568, 2.2942803603, 6.2899450829, weights 0.7110930099, 0.2785177336, 0.0103892565 |
| **Gauss-Radau and Gauss-Lobatto on (-1, 1) (machine-checked exactness)** | |
| Radau n = 2 (fixed endpoint -1) | nodes -1, 1/3, weights 1/2, 3/2, exact for degree 2 |
| Radau n = 3 (fixed endpoint -1) | nodes -1, (1 - sqrt(6))/5, (1 + sqrt(6))/5, weights 2/9, (16 + sqrt(6))/18, (16 - sqrt(6))/18, exact for degree 4 (machine-checked, fails at degree 5) |
| Lobatto n = 3 (Simpson rule) | nodes -1, 0, 1, weights 1/3, 4/3, 1/3, exact for degree 3, fails at degree 4 |
| Lobatto n = 4 | nodes +-1, +-1/sqrt(5), weights 1/6, 5/6, exact for degree 5 |
| Lobatto n = 5 | nodes 0, +-sqrt(3/7), +-1, weights 32/45, 49/90, 1/10, exact for degree 7 (fails at degree 8 with residual 0.0145) |

Wavelet and Coiflet Quadrature:

Coiflet Definition (Daubechies): a wavelet family whose scaling function satisfies integral phi = 1 and integral x**l phi(x) dx = 0 for l = 1, ..., L - 1 in addition to the vanishing moments of psi; the smallest coiflet ('coif1', 6 taps h_0..h_5 supported on k = -2..3) has h = ((1 - sqrt 7), (5 + sqrt 7), (14 + 2 sqrt 7), (14 - 2 sqrt 7), (1 - sqrt 7), (-3 + sqrt 7))/(16 sqrt 2) (machine-checked: sum h = sqrt 2, sum h**2 = 1, first moment of phi equals 0)
Scaling Function Moments from the Filter: with phi(x) = sqrt(2) sum_k h_k phi(2x - k), integral phi = m_0 = 1, the moments m_l = integral x**l phi satisfy m_l = (sqrt(2)/(2**(l+1) - 2)) sum_(j<l) binomial(l, j) m_j sum_k k**(l-j) h_k (l >= 1); l = 1 gives m_1 = (sqrt(2)/2) sum_k k h_k; for coif1 m_1 = 0 (machine-checked)
Coiflet Sampling Quadrature (Sweldens-Piessens 1994): integral f dx ~ h sum_k f(h k) with h = 2**(-j) has error O(h**L) for f smooth when phi has L - 1 vanishing moments beyond the zeroth (coiflet of order L); so a coiflet rule is a trapezoid-like rule with superalgebraic accuracy for smooth compactly supported or decaying f
Coiflet Sampling Approximation: f(x) ~ sum_k f(2**(-j) k) phi(2**j x - k) with error O(2**(-j L)) uniformly for f in C**L, because the coiflet moment conditions make the sample f(2**(-j) k) equal 2**(j/2) <f, phi_(j,k)> up to O(2**(-j L)) (Daubechies 1993, Beylkin-Coifman-Rokhlin)
General Daubechies Scaling Function Quadrature: for any orthonormal scaling function with integral phi = 1 and first moment mu_1, integral f ~ h sum_k f(h (k + mu_1)) is exact for linear f (shifted sampling at the centre of mass), since sum_k phi(x - k) = 1 and the shifted sample reproduces first moments; error O(h**2) generally
Partition of Unity of the Scaling Function: sum_k phi(x - k) = 1 for all x when integral phi = 1 and phi generates an MRA with the Strang-Fix property of order >= 1; consequently the integral of f against the scaling system reproduces integral f exactly for constants
Vanishing Wavelet Moments Imply Zero Integrals: integral psi_(j,k)(x) dx = 0, so integral f dx = sum_k c_(J,k) 2**(-J/2) for the coarse-scale coefficients c_(J,k) = <f, phi_(J,k)> when f is represented in V_J plus detail spaces; the details do not contribute to the integral
Wavelet-Based Integration of Singular Functions: after a wavelet transform the integrand's singularity is captured by O(log N) large coefficients, so integrals of functions with isolated singularities are computed from the sparse coefficient list with accuracy of the thresholded representation
Haar Quadrature: with the Haar scaling function phi = 1_[0,1) the sampling rule h sum f(h k) is the rectangle (left endpoint) rule of order O(h), the midpoint shifted version h sum f(h (k + 1/2)) (shift mu_1 = 1/2) has order O(h**2)
Interpolating Scaling Function Quadrature (Deslauriers-Dubuc): integral phi = 1 for the order-4 interpolating function, so the rule h sum_k f(h k) integrates exactly the sampled interpolant; with endpoint corrections it is a Gregory-type rule of order 4
Wavelet-Galerkin Quadrature of Nonlinear Terms: integral of products phi(x - a) phi(x - b) phi(x - c) (triple connection coefficients) computed once and reused; alternatively collocation with coiflet quadrature of order L
Daubechies D4 Centre of Mass: for the D4 scaling function supported on [0, 3] with h = ((1 + sqrt 3), (3 + sqrt 3), (3 - sqrt 3), (1 - sqrt 3))/(4 sqrt 2), mu_1 = (sqrt(2)/2) sum k h_k = (3 - sqrt(3))/2 = 0.6339746 (machine-checked), so shifted sampling h sum_k f(h (k + 0.634)) is exact for linear f
Symlet and Biorthogonal Quadrature Properties: the order of the sampling quadrature h sum f(h(k + mu_1)) is set by how many moments of the scaling function used for sampling are consistent (vanish after centring); symlets have the same moment structure as Daubechies wavelets of the same N but near-linear phase, so the shift mu_1 is close to the centre of the support
Sweldens Lifting and Quadrature: lifting steps preserve the polynomial reproduction order, so quadrature formulae built from lifted interpolating scaling functions retain the same order as the underlying interpolating subdivision

Oscillatory Integrals with Non-Trigonometric Kernels (Levin, Bessel-Filon, Hankel):

Levin Collocation Method (Levin 1982, 1996): for I = integral(a..b) f(x)**T w(x) dx where the vector w satisfies w' = A(x) w, seek a vector p with p' + A**T p = f; then I = p(b)**T w(b) - p(a)**T w(a) because (p**T w)' = (p' + A**T p)**T w = f**T w; p is found by collocation with polynomial bases, cost independent of the frequency
Levin Method for Scalar Oscillators: for w = e**(i omega g(x)) the system reduces to the scalar equation p' + i omega g' p = f, I = p(b) e**(i omega g(b)) - p(a) e**(i omega g(a)); p is non-oscillatory and the error decreases as a power of omega whose order grows with the number of collocation nodes (Olver 2006)
Levin Method for Bessel Kernels: with w = (J_nu(omega x), J_(nu+1)(omega x))**T the system is w' = A w with A = [[nu/x, -omega], [omega, -(nu + 1)/x]]; machine-checked for nu = 0, omega = 40, f = 1/(1 + x) on [1, 2] with n = 8 collocation polynomials per component: Levin value -0.00202494 versus reference -0.00202497
Bessel Recurrences for Levin: d/dx J_nu(omega x) = (nu/x) J_nu - omega J_(nu+1) = omega J_(nu-1) - (nu/x) J_nu, and d/dx J_(nu+1)(omega x) = omega J_nu - ((nu + 1)/x) J_(nu+1)
Levin Method for Airy Kernels: w = (Ai(omega x), Ai'(omega x)) satisfies w' = [[0, omega], [omega**2 x, 0]] w (from Ai'' = x Ai); the same vector collocation applies (Levin-type methods for special functions with second-order ODEs, Olver 2006)
Levin-Type Methods for General ODE Oscillators (Olver, Deano-Huybrechs-Iserles): oscillators solving linear ODEs y'' + q(x) y = 0, including Bessel and Airy functions, are handled with vector Levin collocation; the condition number stays bounded when q'/q**(3/2) is small
Bessel Moments (Weber-Schafheitlin type): integral(0..inf) x**mu J_nu(x) dx = 2**mu Gamma((1 + nu + mu)/2)/Gamma((1 + nu - mu)/2) for Re(nu + mu) > -1 and Re(mu) < 1/2 (machine-checked for nu = 1/2, mu = -0.2: 1.0836420489); the basis of Filon-type (modified moment) Bessel rules
Lommel Integral: integral x J_nu(a x) J_nu(b x) dx = x (b J_nu(a x) J_(nu-1)(b x) - a J_(nu-1)(a x) J_nu(b x))/(a**2 - b**2) for a != b (machine-checked for nu = 0, a = 1.3, b = 0.8 on [0, 2]: 0.6149907750); exact antiderivative used in orthogonality-based product integration
Bessel Filon-Type Quadrature (Piessens-Branders, Xiang): approximate f by a piecewise polynomial or interpolant p and integrate p(x) J_nu(omega x) exactly using recurrence-computed modified moments integral x**k J_nu(omega x) dx; error O(omega**(-1/2)) times the interpolation error for fixed grid, improving relative accuracy as omega grows
Hankel Transform Definition: H_nu f(k) = integral(0..inf) f(r) J_nu(k r) r dr; Hankel inversion is itself (self-reciprocal), for nu >= -1/2 and f in L2(r dr)
Ogata Quadrature for Hankel Integrals (Ogata 2005): integral(0..inf) f(x) J_nu(x) dx ~ pi sum_(k=1..N) w_(nu k) f(pi psi(h xi_(nu k))/h) J_nu(pi psi(h xi_(nu k))/h) psi'(h xi_(nu k)) with xi_(nu k) = j_(nu,k)/pi (zeros of J_nu), w_(nu k) = Y_nu(pi xi_(nu k))/J_(nu+1)(pi xi_(nu k)) and psi(t) = t tanh((pi/2) sinh t); double-exponential convergence in 1/h; machine-checked for nu = 1/2, f = e**(-x): errors 7.6e-3, 4.5e-5, 9.0e-10 for h = 0.2, 0.1, 0.05
Ogata Node Behaviour: psi(t) - t decays double-exponentially as t -> infinity, so the nodes tend to pi xi_k = j_(nu,k), the zeros of J_nu, where the integrand has its sign changes, and psi(t) ~ (pi/2) t**2 near 0; this clusters nodes at small x and keeps the sum fast convergent
Longman and Sidi Extrapolation for Bessel Integrals: integral(0..inf) f(x) J_nu(x) dx = sum over half-periods of alternating-sign terms accelerated by the Euler transform (Longman), the mW-transformation (Sidi), or the Levin u-transform; effective for f with algebraic decay where DE rules would need huge N
Sidi mW Transformation: for integrals with oscillatory kernels whose zeros are asymptotically equispaced, successive zero-to-zero integrals form an alternating sequence with algebraic behaviour; the mW-transformation (Sidi 1988) accelerates it with a Richardson-like recursion without requiring exact zeros
Quadrature for Integrals of Products of Bessel Functions: integral(0..inf) J_mu(a x) J_nu(b x) x**(-lambda) dx has the Weber-Schafheitlin closed forms in terms of 2F1 (DLMF 10.22.56); numerical evaluation uses piecewise Levin or Ogata after splitting at the phase turning point
Numerical Steepest Descent for Oscillatory Integrals (Huybrechs-Vandewalle 2006): for I = integral(a..b) f(x) e**(i omega g(x)) dx deform the path to the steepest descent paths from a, b and stationary points, parameterise by p with i (g(h(p)) - g(a)) = -p, and evaluate each path integral by Gauss-Laguerre with n nodes; the error decreases as omega grows (O(omega**(-2n-1)) type for fixed n)
Steepest Descent Path Parameterisation: from an endpoint a with g'(a) != 0, the path h_a(p) solves g(h_a(p)) = g(a) + i p, p >= 0; contributions are integral(0..inf) f(h_a(p)) h_a'(p) e**(-omega p) dp, an exponentially decaying integral; stationary points use p**(1/m) type substitution
Method of Stationary Phase Failure Modes for Numerical Quadrature: nearly degenerate stationary points, endpoints close to a stationary point and resonant points where g' vanishes at an endpoint require uniform (Airy or error-function) treatments (Iserles-Norsett, Huybrechs-Olver)
Fourier-Bessel Series and Zero Quadrature: integral(0..1) f(r) J_nu(j_(nu,m) r) r dr = coefficients of the Fourier-Bessel expansion; orthogonality integral(0..1) J_nu(j_(nu,m) r) J_nu(j_(nu,n) r) r dr = (1/2) J_(nu+1)(j_(nu,m))**2 delta_(mn); quadrature by Gauss-Legendre in r on subintervals between zeros
Asymptotic Expansion of Bessel-Weighted Integrals: for smooth f, integral(a..b) f(x) J_nu(omega x) dx for a > 0 has endpoint expansion with leading order O(omega**(-3/2)) (from the omega**(-1/2) Bessel decay times 1/omega from integration by parts) unless f vanishes at an endpoint, for stationary-free oscillators
Oscillatory Quadrature by Contour Deformation for Hankel Integrals: rewrite J_nu = (H_nu^(1) + H_nu^(2))/2 and rotate the contour so that the Hankel function decays exponentially (Evans-Webster, Hasegawa-Sugiura DE for oscillatory); valid when f is analytic in a sector
Hasegawa-Torii DE Quadrature for Cauchy and Hilbert Transforms: DE-type transforms combined with sinc-collocation give exponentially convergent rules for finite-part and principal value integrals with analytic densities
Exponentially Fitted and Filon-Type Rules (Gautschi, Ixaru-Paternoster): rule nodes and weights depend on the product omega*h and are exact for the span of the oscillatory functions in the integrand multiplied by low-degree polynomials; reduce to the classical Gauss or Newton-Cotes rule as omega*h -> 0

Sparse Grids and Cubature:

Tensor-Product Quadrature: Q_n**(1) x ... x Q_n**(d) uses n**d nodes and is exact for polynomials of degree <= m in each variable; for f in C**r the error is O(n**(-r/d)) in N = n**d nodes, the curse of dimensionality
Smolyak Construction (1963): A(q, d) = sum_(q-d+1 <= abs(i) <= q) (-1)**(q - abs(i)) binomial(d - 1, q - abs(i)) (U**(i_1) x ... x U**(i_d)) with univariate rules U**i of increasing accuracy; equivalently A(q, d) = sum_(abs(i) <= q) Delta**(i_1) x ... x Delta**(i_d) with Delta**i = U**i - U**(i-1)
Sparse Grid Error Bound (Wasilkowski-Wozniakowski, Novak-Ritter): for functions with bounded mixed derivatives of order r, abs(error) = O(N**(-r) (log N)**((d-1)(r+1))) with N nodes of the Smolyak rule; for isotropic smoothness r the tensor rule gives N**(-r/d), so sparse grids gain when d is moderate
Nested One-Dimensional Rules for Sparse Grids: Clenshaw-Curtis (m_1 = 1, m_l = 2**(l-1) + 1 nodes), Gauss-Patterson (1, 3, 7, 15, 31 nodes), Gauss-Kronrod-Patterson, Leja sequences, Genz-Keister nested Gauss-Hermite rules (1, 3, 9, 19, 35 nodes for the Gaussian weight), nestedness keeps the number of distinct sparse grid nodes small
Smolyak Node Counts for Clenshaw-Curtis (machine-checked by enumeration): d = 2: 1, 5, 13, 29, 65 nodes for levels 1..5; d = 3: 1, 7, 25, 69 for levels 1..4; d = 4: 1, 9, 41 for levels 1..3; leading growth 2**L L**(d-1)/(d-1)! for fixed d
Smolyak Quadrature Negative Weights: the alternating combination coefficients make sparse grid weights take both signs even when the univariate rules have positive weights, so the sum of abs(weights) can exceed the integral of the weight function and amplify rounding error at high levels
Dimension-Adaptive Sparse Grids (Gerstner-Griebel 2003): greedy selection of the multi-indices i with largest hierarchical surplus/cost ratio, admissibility (downward closed index set) preserved; adapts to anisotropy and low effective dimension
Combination Technique (Griebel-Schneider-Zenger): A(q, d) = sum_(q-d+1 <= abs(i) <= q) (-1)**(q - abs(i)) binomial(d - 1, q - abs(i)) Q_i with Q_i anisotropic full-grid rules; allows reuse of full-grid solvers and parallelism
Anisotropic Smolyak Rule (Nobile-Tempone-Webster): weight the levels by alpha_j in the constraint sum_j alpha_j i_j <= q so that important coordinates get higher resolution; convergence algebraic in the number of nodes with rates independent of d under summability conditions on the coefficients
Sparse Grid Quadrature for Gaussian Weight (Genz-Keister, Gerstner-Griebel): use Hermite rules nested via Genz-Keister extension; for uncertainty quantification with normal inputs; truncation error for functions with polynomial-like growth controlled by degree of exactness 2l - 1 growth
Stroud C_n 3-1 Cube Rule: 2n points +-sqrt(n/3) e_i on the cube [-1, 1]**n with equal weights 2**n/(2n) is exact for polynomials of degree 3 (machine-checked: second moments 1/3 exact, fourth moment gives 1/3 instead of 1/5); for n > 3 the nodes lie outside the cube
Genz-Malik Degree-7 Rule: 2**n + 2 n**2 + 2 n + 1 nodes on [-1, 1]**n (17 for n = 2, 33 for n = 3, 57 for n = 4): centre, axis points at lambda_2 = sqrt(9/70) and lambda_3 = sqrt(9/10), edge points (+-lambda_4, +-lambda_4, 0, ...) with lambda_4 = sqrt(9/10), and corners (+-lambda_5, ..., +-lambda_5) with lambda_5 = sqrt(9/19); weights w_1 = (12824 - 9120 n + 400 n**2)/19683, w_2 = 980/6561, w_3 = (1820 - 400 n)/19683, w_4 = 200/19683, w_5 = 6859/(19683 * 2**n) times the volume (machine-checked: exact through degree 7, fails at degree 8, weights sum to 1; n = 2, 3 checked)
Genz-Malik Embedded Degree-5 Rule: same node set with weights w_1' = (729 - 950 n + 50 n**2)/729, w_2' = 245/486, w_3' = (265 - 100 n)/1458, w_4' = 25/729 (on lambda_2, lambda_3, lambda_4 nodes only); machine-checked exact through degree 5 and failing at degree 6 for n = 2, 3, 4; the difference of the degree-7 and degree-5 estimates is the error estimate in adaptive cubature (Berntsen-Espelid-Genz DCUHRE, cubature package hcubature)
Adaptive Cubature Subdivision: split the hyper-rectangle with the largest error estimate along the axis with the largest fourth difference of the integrand (Genz-Malik), repeating until the global estimate is below tolerance; dimension limit practical d <= 8-10
Minimal Cubature Lower Bound (Mysovskikh, Moller): any cubature exact for polynomials of degree 2k on R**n with positive weights has at least dim P_k(R**n) = binomial(n + k, n) nodes; Moller's bound is larger for centrally symmetric regions
Tchakaloff Theorem for Cubature: for any Borel measure with finite moments and any degree m there is a positive cubature with at most dim P_m nodes, all in the support; practical compressed rules obtained by Caratheodory reduction or NNLS from a larger rule (Sommariva-Vianello)
Radon 7-Point Rule on the Triangle (degree 5): centroid weight 9/40, plus three points of barycentric type (a, a, 1 - 2a) with a = (6 - sqrt(15))/21 and weight (155 - sqrt(15))/1200 and three more with a = (6 + sqrt(15))/21 and weight (155 + sqrt(15))/1200 (weights are fractions of the triangle area, sum 1); machine-checked exact through degree 5, residual 1.6e-4 at degree 6
Strang-Fix 3-Point and 4-Point Triangle Rules: the edge-midpoint 3-point rule with weights 1/3 each (area fractions) is exact for degree 2; the 4-point rule with centroid weight -27/48 and three points (0.6, 0.2, 0.2) permuted with weight 25/48 is exact for degree 3 but has a negative weight (machine-checked on x**3 and x**2 y)
Simplex Rules (Grundmann-Moller, Dunavant, Xiao-Gimbutas): Grundmann-Moller rules of degree 2s + 1 exist in any dimension; Dunavant and Xiao-Gimbutas triangle rules are fully symmetric with positive interior nodes up to high degrees; Keast rules for the tetrahedron
Duffy Transformation for Simplex Integrals: integral over the standard triangle f(x, y) dx dy = integral(0..1) integral(0..1) f(u, u v) u du dv; removes vertex singularities of strength r**(-alpha), alpha < 2, since the Jacobian u cancels
Lebedev Quadrature on the Sphere: octahedrally symmetric rules with positive weights exact for spherical harmonics up to degree L; sizes 6 (L = 3), 14 (5), 26 (7), 38 (9), 50 (11), 74 (13), 86 (15), 110 (17), up to 5810 points for L = 131; used in density functional theory
Spherical t-Designs (Delsarte-Goethals-Seidel): N points on S**(d-1) with equal weights such that (1/N) sum p(x_i) = average of p over the sphere for all polynomials of degree <= t; the icosahedron vertices (12 points) form a 5-design on S**2 (machine-checked: fourth moments 0.2 and 0.0667 exact, sixth moment 0.1333 versus 1/7 not exact), the octahedron a 3-design, the cube a 3-design
Gauss-Legendre by Trapezoid Product on the Sphere: Gauss-Legendre in cos(theta) with n nodes times equispaced trapezoid in phi with 2n nodes integrates spherical harmonics up to degree 2n - 1 exactly (n**2 * 2 nodes)
Quadrature on the Ball and Simplex by Collapsed Coordinates: map to the cube with polar or Duffy coordinates and apply Gauss-Jacobi rules in the radial variable with weight r**(d-1); gives tensor-product rules with n**d nodes exact for polynomials of total degree 2n - 1
Stochastic Collocation and Wiener-Askey Scheme: orthogonal polynomial family matched to the input law (Hermite for normal, Legendre for uniform, Laguerre for gamma, Jacobi for beta) so that Gauss rules in the corresponding weight give optimal quadrature of the surrogate (Xiu-Karniadakis)
Radial Basis Function Cubature (Sommariva-Womersley, Fornberg-Flyer): weights solve A w = integral(phi_j) for the RBF interpolation matrix of the nodes (equivalent to kernel quadrature); exact for polynomials when augmented; yields stable rules on scattered nodes in a ball or on the sphere
Cubature Formulae from Moment Matching and Tensor Trains: tensor-train cross approximation (Oseledets-Tyrtyshnikov) represents f(x_1, ..., x_d) as a product of matrices of 1D functions, so the integral is a contraction of 1D quadratures, cost O(d n r**2) for TT-rank r (low-rank integrands only)
Quadrature for Integrands with Low-Rank Separable Structure: if f(x) = sum_(k=1..r) prod_j f_kj(x_j) then integral f = sum_k prod_j integral f_kj, cost O(d r n) instead of n**d (Beylkin-Mohlenkamp separated representations)

Neural, Flow-Based and Learned Integration:

Importance Sampling Estimator with Learned Proposal: I_hat = (1/N) sum f(x_i)/q_theta(x_i), x_i ~ q_theta, unbiased for any q_theta > 0 wherever f != 0; variance Var = (1/N)(integral f**2/q_theta - I**2); minimised by q* proportional to abs(f)
Normalising Flow Proposal: q_theta(x) = p_0(z) abs(det dz/dx), z = T_theta**(-1)(x), x = T_theta(z); log q_theta(x) = log p_0(z) - log abs(det dT_theta/dz); samples and densities both exact, so the importance weights are exact
RealNVP Coupling Layer: y_(1:k) = x_(1:k), y_(k+1:d) = x_(k+1:d) o exp(s(x_(1:k))) + t(x_(1:k)); log abs(det J) = sum_j s_j(x_(1:k)) (triangular Jacobian), exactly invertible
Neural Spline Flow (Durkan et al.): coupling transforms with monotone rational-quadratic splines on K bins, closed-form inverse and derivative; more expressive than affine coupling for multimodal integrands
Autoregressive Flows (MAF, IAF): x_i = z_i exp(s_i(x_(<i))) + t_i(x_(<i)) with triangular Jacobian; MAF has fast density evaluation and slow sampling, IAF the reverse
Neural Importance Sampling (Muller et al. 2019): train q_theta to minimise a divergence to f/I (KL, chi-squared, or the variance of the estimator) using samples drawn from the current q_theta (on-policy) with the gradient of the variance by the score-function estimator; applied to light transport
Variance-Minimising Training Loss: L(theta) = E_(x ~ q_theta)[(f(x)/q_theta(x))**2] - I**2; its gradient requires the score-function or reparameterised estimator; chi-squared divergence is the same up to the constant
Neural Control Variates (Muller et al. 2020): I = integral (f - f_hat) dx + integral f_hat dx with f_hat a network whose integral is known (for example a normalised flow density scaled by a learned constant, or a sum of Gaussians); unbiased with variance reduced when f_hat approximates f
VEGAS (Lepage 1978): importance density factorised q(x) = prod_j q_j(x_j) with q_j piecewise-constant on K bins whose edges are refined iteratively so each bin carries equal contribution of the weighted integrand; stratified variant VEGAS+ (Lepage 2021); the classic adaptive Monte Carlo for particle-physics cross sections
i-flow (Bothmann et al. 2020): normalising-flow importance sampler based on piecewise-rational-quadratic coupling layers replacing the separable VEGAS map, for high-energy-physics integrals with non-factorising structure
Antiderivative Networks (AutoInt, Lindell et al. 2021): parametrise an antiderivative F_theta whose mixed derivative d**d F_theta/(dx_1 ... dx_d) is a network sharing weights with F_theta (computed by automatic differentiation graph), fit to the integrand, and then evaluate integral over a box as the alternating sum of F_theta at the 2**d corners
Integral Neural Networks (Solodskikh et al. 2023): represent weights as continuous functions integrated by quadrature, enabling structured pruning by resampling; a different use of integration inside networks
Neural Quadrature Rules Learned from Data: learn node positions and weights x_i, w_i by minimising the integration error over a function class (empirical risk over sampled integrands); equivalent to optimal quadrature when the class is an RKHS ball
Rare-Event Importance Sampling with Flows: train q_theta(x) = flow to match p(x) 1{x in rare set}/P(rare), estimator P_hat = (1/N) sum w(x_i) 1{x_i in set}; variance zero if q = conditional distribution; cross-entropy training on exploratory samples
Annealed Importance Sampling (Neal 2001): sequence of densities p_0, ..., p_K (for example geometric p_k proportional to p_0**(1 - beta_k) p**beta_k) and MCMC kernels T_k leaving p_k invariant; the weight w = prod_(k=1..K) f_k(x_(k-1))/f_(k-1)(x_(k-1)) is unbiased for Z_K/Z_0 (machine-checked on a Gaussian shift: 0.515 versus 0.5 with 4000 chains)
Thermodynamic Integration: log(Z_1/Z_0) = integral(0..1) E_(p_beta)[log f_1(x) - log f_0(x)] d beta for the path f_beta = f_0**(1 - beta) f_1**beta; discretised by trapezoid or Gauss in beta with MCMC estimates of each expectation (Kirkwood, Gelman-Meng path sampling)
Bridge Sampling (Meng-Wong 1996): Z_1/Z_0 = E_(p_0)[alpha f_1]/E_(p_1)[alpha f_0] with optimal bridge function alpha proportional to 1/(n_0 f_0/Z_0 + n_1 f_1/Z_1); iterated fixed-point solves for the ratio; lower variance than naive importance sampling when overlap is poor
Nested Sampling (Skilling 2006): Z = integral L dX with X(L) the prior mass above likelihood L; live points shrink X by factor e**(-1/N) per iteration in the mean (E ln t = -1/N, machine-checked: -0.0202 versus -0.02 for N = 50), giving Z ~ sum_i L_i (X_(i-1) - X_i) with log X uncertainty O(sqrt(H/N)), H the information
Harmonic Mean Estimator Pathology: Z_hat = (1/N sum 1/L(theta_i))**(-1) with theta_i from the posterior can have infinite variance and converges extremely slowly (Neal's 'worst Monte Carlo method ever'); use bridge, AIS or nested sampling instead
Chib's Marginal Likelihood and Candidate Formula: log Z = log L(theta*) + log pi(theta*) - log p(theta* given data) with the posterior ordinate estimated from Gibbs or Metropolis output at a high-density point theta*
Variational Lower Bound on the Evidence: log Z >= E_q[log (f(x)/q(x))] = ELBO with equality iff q = f/Z; the gap is KL(q, f/Z); flow-based q gives flexible bounds
Importance Weighted Bound (Burda-Grosse-Salakhutdinov): log Z >= E[log (1/K) sum_(k=1..K) f(x_k)/q(x_k)] for x_k ~ q i.i.d., non-decreasing in K and converging to log Z as K -> infinity under moment conditions
Bennett Acceptance Ratio and Free Energy Perturbation: Delta F = -kT ln(Z_1/Z_0); FEP: Z_1/Z_0 = E_0[exp(-(U_1 - U_0)/kT)] (one-sided, high variance when the overlap is poor); the Bennett acceptance ratio combines forward and reverse samples through Fermi-function weights and is the minimum-variance estimator of Delta F in the asymptotic sense (Bennett 1976)
Jarzynski Equality: E[exp(-W/kT)] = exp(-Delta F/kT) for work W of a nonequilibrium switching process from equilibrium; the AIS weights are exp(-W/kT) of a discrete switching path (Neal, Crooks)
Learned Quadrature Weights by Regression: choose basis functions phi_j and solve sum_i w_i phi_j(x_i) = integral phi_j for all j in a least-squares sense, with node set from sampling; moment fitting generalises Gaussian and Tchakaloff constructions
Gaussian Process Quadrature with Neural Kernels: replace a stationary kernel with a deep kernel k(x, x') = k_0(g_theta(x), g_theta(x')) for BQ; the mean embedding is then not closed form and requires numerical integration or random features
Neural Network Quadrature of Integral Operators (DeepONet, FNO as Kernel Integration): the Fourier neural operator layer implements (K v)(x) = integral kappa(x - y) v(y) dy by FFT with learned multiplier in Fourier space, a function-space quadrature with O(N log N) cost
Physics-Informed Variational Integrals (Deep Ritz, VPINN): approximate integrals of the weak form by Gauss quadrature in each element (VPINN, Kharazmi et al.) or Monte Carlo (Deep Ritz); quadrature error enters as an additional bias in the loss
Tensor-Train Integration of Neural Densities: normalising constant of a density represented as a functional tensor train (Bigoni-Engsig-Karup-Marzouk) is obtained from one-dimensional integrals contracted along the train, cost O(d n r**2)
Consistency of Learned Importance Sampling: if q_theta has heavier tails than f/I the weights are bounded and the estimator has finite variance; flows with Gaussian base have light tails, so defensive mixing with a heavier component is recommended (Hesterberg defensive mixture)

Asymptotic Expansion Table (Laplace and Watson-type, machine-checked where marked):

| Function (x -> +infinity unless stated) | Asymptotic series and check |
|---|---|
| **Incomplete and error-type functions** | |
| erfc(x) | e**(-x**2)/(x sqrt(pi)) (1 - 1/(2 x**2) + 3/(4 x**4) - 15/(8 x**6) + ...); machine-checked at x = 6 to relative 3.5e-6 |
| Mills ratio integral(x..inf) e**(-t**2/2) dt | e**(-x**2/2)/x (1 - 1/x**2 + 3/x**4 - 15/x**6 + ...); machine-checked at x = 5 to 2.1e-4 |
| E_1(x) = integral(x..inf) e**(-t)/t dt | e**(-x)/x (1 - 1/x + 2!/x**2 - 3!/x**3 + 4!/x**4 - ...); machine-checked at x = 8 to 2.4e-3 with four terms (the next term 5!/x**5 is of the same size) |
| Ei(x) = PV integral(-inf..x) e**t/t dt | e**x/x (1 + 1/x + 2!/x**2 + 3!/x**3 + ...); machine-checked at x = 15 to 1.3e-4 |
| upper incomplete gamma Gamma(a, x) | x**(a-1) e**(-x) (1 + (a - 1)/x + (a - 1)(a - 2)/x**2 + ...); machine-checked at a = 2.5, x = 10 to 3.9e-5 |
| Dawson F(x) = e**(-x**2) integral(0..x) e**(t**2) dt | (1/(2x)) (1 + 1/(2 x**2) + 3/(4 x**4) + 15/(8 x**6) + ...); machine-checked at x = 6 to 4.4e-6 |
| **Gamma-function family** | |
| ln Gamma(z) | (z - 1/2) ln z - z + (1/2) ln(2 pi) + 1/(12 z) - 1/(360 z**3) + 1/(1260 z**5) - ...; machine-checked at z = 15 to 3.5e-12 |
| digamma psi(z) | ln z - 1/(2 z) - 1/(12 z**2) + 1/(120 z**4) - 1/(252 z**6) + ...; machine-checked at z = 15 to 2e-10 |
| Beta function B(a, b), b -> infinity | Gamma(a) b**(-a) (1 - a(a - 1)/(2 b) + O(b**(-2))); machine-checked at a = 2.5, b = 60 to 8.4e-4 |
| harmonic number H_n | ln n + gamma + 1/(2 n) - 1/(12 n**2) + 1/(120 n**4) - ...; machine-checked at n = 1000 to 9e-15 with three terms |
| **Bessel and combinatorial** | |
| I_0(x) | e**x/sqrt(2 pi x) (1 + 1/(8x) + 9/(128 x**2) + 225/(3072 x**3) + ...); machine-checked at x = 20 to 7.8e-7 |
| Catalan number C_n | 4**n/(n**(3/2) sqrt(pi)) (1 - 9/(8n) + ...), by the singularity transfer theorem; machine-checked at n = 100: relative deviation -0.0111 versus -9/(8n) = -0.01125 |
| integer partitions p(n) (Hardy-Ramanujan) | exp(pi sqrt(2n/3))/(4 n sqrt(3)) (1 + O(n**(-1/2))), by the circle method (saddle point); machine-checked: relative error -6.1%, -4.4%, -3.1% at n = 50, 100, 200 |

Kronrod, Low-Discrepancy Point and Kernel Mean Tables:

| Item | Values (machine-checked where marked) |
|---|---|
| **Small Gauss-Kronrod pair G3-K7 (K7 exact to degree 11)** | |
| Kronrod K7 nodes | 0, +-0.4342437493468026, +-0.7745966692414834, +-0.9604912687080203 |
| Kronrod K7 weights | 0.4509165386584741 (0), 0.4013974147759622, 0.2684880898683334, 0.1046562260264673 (machine-checked: exact for x**k up to k = 10 and 11 by symmetry, residual 2.8e-4 at k = 12) |
| embedded Gauss G3 | nodes 0, +-sqrt(3/5) with weights 8/9, 5/9 (the nodes 0 and +-0.7745966692 are shared with K7) |
| **First points of low-discrepancy sequences (exact fractions, machine-checked)** | |
| van der Corput base 2, n = 0..7 | 0, 1/2, 1/4, 3/4, 1/8, 5/8, 3/8, 7/8 |
| van der Corput base 3, n = 0..8 | 0, 1/3, 2/3, 1/9, 4/9, 7/9, 2/9, 5/9, 8/9 |
| Halton (2, 3), n = 1, 2, 3 | (1/2, 1/3), (1/4, 2/3), (3/4, 1/9) |
| Fibonacci lattice n = 13, z = (1, 8) | points (k/13, {8k/13}), second coordinates times 13 equal 0, 8, 3, 11, 6, 1, 9, 4, 12, 7, 2, 10, 5 for k = 0..12 |
| Sobol dimension 2 (poly x + 1, m_1 = 1), n = 0..7 | 0, 1/2, 1/4, 3/4, 3/8, 7/8, 1/8, 5/8 |
| **Kernel means (initial error functions) in closed form, uniform measure on [0, 1] (machine-checked by quadrature)** | |
| Brownian motion kernel min(x, y) | z(x) = x - x**2/2, integral integral k = 1/3 |
| Brownian bridge kernel min(x, y) - x y | z(x) = x (1 - x)/2, integral integral k = 1/12 |
| Exponential (Matern 1/2) kernel exp(-abs(x - y)/l) | z(x) = l (2 - e**(-x/l) - e**(-(1-x)/l)), integral integral k = 2 l (1 - l (1 - e**(-1/l))) |
| Gaussian kernel exp(-(x - y)**2/(2 l**2)) | integral integral k = l sqrt(2 pi) erf(1/(l sqrt 2)) - 2 l**2 (1 - e**(-1/(2 l**2))) (checked at l = 0.7: 0.859195) |

Convergence-Rate Summary of Functional Quadrature Families (conditions as stated):

| Method and integrand class | Rate in the number of evaluations n |
|---|---|
| plain Monte Carlo, f in L2 | RMS error sigma(f) n**(-1/2), independent of dimension |
| quasi-Monte Carlo (Halton, Sobol, nets), f of bounded Hardy-Krause variation | error <= V_HK(f) D*_n = O((log n)**d/n) |
| randomised (scrambled) net, f smooth | RMS error O(n**(-3/2) (log n)**((d-1)/2)) from the variance O(n**(-3) (log n)**(d-1)) |
| lattice rule with CBC generating vector, f in the weighted Korobov space of smoothness alpha | worst-case error O(n**(-alpha/2 + delta)), d-independent under weight summability |
| higher-order digital nets (interlaced polynomial lattice), f with alpha mixed derivatives | O(n**(-alpha + delta)) |
| tanh-sinh, f analytic near [a, b] with endpoint singularities of power-log type | O(exp(-c n/log n)) |
| Gauss-Legendre, f analytic in the Bernstein ellipse E_rho | O(rho**(-2n)) |
| Gauss rule for the matching weight, f in C**r | O(n**(-r)) |
| sparse grid (Smolyak), f with mixed derivatives of order r | O(n**(-r) (log n)**((d-1)(r+1))) |
| Bayesian quadrature, Matern kernel with smoothness s on [0, 1]**d | O(n**(-s/d)) (minimax rate for H**s) |
| kernel herding, finite-dimensional RKHS | O(1/n); O(n**(-1/2)) in general |
| multilevel Monte Carlo, beta > gamma | cost O(eps**(-2)) for mean-square error eps**2 |
| Laplace method, M -> infinity | relative error O(1/M) for the leading term, O(M**(-k)) after k correction terms |

Further Gauss, Stirling and Asymptotic Identities:

Gauss-Laguerre Weight x**(-1/2) from Gauss-Hermite: the n-point Gauss-Laguerre rule for weight x**(-1/2) e**(-x) has nodes equal to the squares of the positive nodes of the 2n-point Gauss-Hermite rule and weights equal to twice the corresponding Hermite weights, since integral(0..inf) x**(-1/2) e**(-x) g(x) dx = integral(-inf..inf) e**(-t**2) g(t**2) dt (machine-checked for n = 2: nodes 0.2752551286, 2.7247448714, weights 1.6098281800, 0.1626256708, and exactness for x**3 giving Gamma(7/2) = 3.3233510)
Gauss-Laguerre Weight x**(1/2) from Gauss-Hermite: the n-point Gauss-Laguerre rule with weight x**(1/2) e**(-x) has nodes t_k**2 for the positive nodes t_k of the (2n + 1)-point Gauss-Hermite rule and weights 2 t_k**2 w_k with w_k the Hermite weights (since H_(2n+1)(t) = t L_n^(1/2)(t**2) up to a constant and integral(0..inf) x**(1/2) e**(-x) g(x) dx = integral(-inf..inf) t**2 e**(-t**2) g(t**2) dt)
Gauss-Legendre on a General Interval: for integral(a..b) f dx use nodes x_k = (a + b)/2 + ((b - a)/2) t_k and weights ((b - a)/2) w_k with (t_k, w_k) the rule on (-1, 1); composite m-panel Gauss-Legendre with n nodes per panel has error O(h**(2n)) for f in C**(2n)
Composite Gauss Rule Cost: m panels with n points use m n evaluations and the error is O(h**(2n)) with h = (b - a)/m for f in C**(2n); for analytic f increasing n is better than increasing m, for non-smooth f subdivide (h-adaptivity) near the singularity
Robbins Bounds on Stirling's Formula: n! = sqrt(2 pi n) (n/e)**n e**(r_n) with 1/(12 n + 1) < r_n < 1/(12 n) for all n >= 1 (machine-checked for n < 200)
Binet's Formula and Stirling Series: ln Gamma(z) = (z - 1/2) ln z - z + (1/2) ln(2 pi) + integral(0..inf) (1/2 - 1/t + 1/(e**t - 1)) e**(-z t)/t dt; Watson's lemma on the integral yields the series sum_(k>=1) B_(2k)/(2k (2k - 1) z**(2k - 1)) = 1/(12 z) - 1/(360 z**3) + 1/(1260 z**5) - ..., with Bernoulli numbers B_2 = 1/6, B_4 = -1/30, B_6 = 1/42
Abelian Theorem for Laplace Transforms: if f(t) ~ c t**(beta - 1) as t -> 0+ then F(s) ~ c Gamma(beta)/s**beta as s -> infinity; as t -> infinity, f(t) ~ c t**(beta - 1) implies F(s) ~ c Gamma(beta)/s**beta as s -> 0+ (beta > 0); the converse is a Tauberian theorem requiring monotonicity (Karamata)
Watson's Lemma for Power Series Behaviour: if f(t) ~ sum_(n>=0) a_n t**n as t -> 0+ then F(s) ~ sum_n a_n n!/s**(n+1) as s -> infinity (the special case alpha = 1, beta = 1 of Watson's lemma)
Mellin Transform Method for Asymptotics (Bleistein-Handelsman): for I(x) = integral(0..inf) f(t) h(x t) dt the asymptotic expansion as x -> infinity is the sum of residues of M[f; 1 - s] M[h; s] x**(-s) at the poles to the right of the fundamental strip; handles integrals with both algebraic and logarithmic terms
Hankel Contour for the Reciprocal Gamma Function: 1/Gamma(z) = (1/(2 pi i)) integral over the Hankel contour (from -infinity below the negative axis, around 0, back above) of e**t t**(-z) dt; saddle point at t = -z/... gives Stirling's formula for large z and is the model for uniform expansions of Gamma-function ratios
Hardy-Littlewood Circle Method as Saddle Point: coefficients a_n = (1/(2 pi i)) integral f(z) z**(-n-1) dz on the circle abs(z) = r with the saddle at r determined by r f'(r)/f(r) = n; for partitions, f = prod (1 - z**k)**(-1) and the dominant arc near z = 1 gives exp(pi sqrt(2n/3))/(4 n sqrt 3)
Bayesian Quadrature Weight Sum: for a stationary kernel and a probability measure the BQ weights sum to a value close to 1 (since constants are well approximated); machine-checked sums 0.98346, 0.99760, 0.99980 for n = 3, 5, 8 Gaussian-kernel midpoint nodes (uniform measure on [0, 1], l = 0.3)
Good Lattice Points (Korobov 1959, Hua-Wang): for prime n and alpha > 1 there exists z with P_alpha(z, n) <= c_(alpha,d) (log n)**(alpha d)/n**alpha (existence by averaging over z); the number-theoretic method yields O(n**(-alpha) (log n)**(alpha d)) for periodic f of smoothness alpha
Joe-Kuo Direction Numbers: tables 'new-joe-kuo-6.21201' provide primitive polynomials and initial direction numbers m_1..m_s for Sobol dimensions up to 21201, optimised by the t-value of two-dimensional projections (Joe-Kuo 2008)
Latin Hypercube versus Orthogonal Array Sampling: a strength-2 orthogonal array of index lambda with q levels gives q**2 lambda points with all two-dimensional projections equidistributed (Owen); Latin hypercubes only guarantee one-dimensional equidistribution
Laplace Method for Integrals with Complex Phase and Amplitude: if g and f are analytic and the steepest descent path through the saddle is deformable, the Laplace-type leading term holds with complex g(z_0) and the branch of sqrt(-f''(z_0)) chosen by the direction of the path
Ratio of Gamma Functions by Laplace: Gamma(z + a)/Gamma(z + b) via the Beta integral and Watson's lemma gives the series z**(a - b) sum_k binomial(a - b, k) B_k^(a-b+1)(a) z**(-k) in generalised Bernoulli polynomials (Tricomi-Erdelyi), the first correction (a - b)(a + b - 1)/2 matching the displayed entry



==================== FAST SUMMATION AND FAST KERNEL TRANSFORMS ====================

Fast Multipole Method Rules:

Kernel Summation Problem: phi(x_i) = sum_(j=1..M) K(x_i, y_j)*q_j for i = 1..N costs O(N*M) directly; FMM reduces it to O(N + M) at fixed precision for Laplace-type kernels and treecodes to O((N + M)*log(N + M))
Three Dimensional Laplace Multipole Expansion: 1/abs(x - y) = sum_(n>=0) r_y**n / r_x**(n+1) * P_n(cos(gamma)) for abs(y) = r_y < r_x = abs(x), gamma the angle between x and y (generating function of Legendre polynomials)
Spherical Harmonic Multipole Form: 1/abs(x - y) = sum_(n>=0) sum_(m=-n..n) (4*pi/(2*n+1)) * r_y**n / r_x**(n+1) * conj(Y_n^m(y_hat)) * Y_n^m(x_hat), r_y < r_x, with (p+1)**2 coefficients when truncated at degree p
Three Dimensional Truncation Error: with sources of total absolute charge A inside a sphere of radius a about the centre and target at distance r > a, truncating at degree p gives error at most A*(a/r)**(p+1)/(r - a) (measured: a = 1, r = 3, p = 2, 4, 8, 16 gives errors 2.4e-3, 7.2e-4, 6.8e-6, 5.2e-10 against bounds 1.9e-2, 2.1e-3, 2.5e-5, 3.9e-9)
Two Dimensional Multipole Expansion: sum_j q_j*log(z - z_j) = Q*log(z - z_0) + sum_(k>=1) a_k/(z - z_0)**k with Q = sum_j q_j and a_k = -sum_j q_j*(z_j - z_0)**k/k, valid for abs(z - z_0) > max_j abs(z_j - z_0) (Greengard-Rokhlin; measured to 2e-16)
Two Dimensional Truncation Error: truncating after p terms with abs(z_j - z_0) <= a and abs(z - z_0) = c*a, c > 1, the error is at most A/((p + 1)*(1 - 1/c)) * c**(-(p+1)) with A = sum_j abs(q_j) (measured within a factor 2.5 of the bound)
Expansion Order For Tolerance: error ~ theta**(p+1) with theta = source radius / target distance, so p ~ log(1/eps)/log(1/theta); each additional digit costs about 1/log10(1/theta) more terms
Particle To Multipole (P2M): the coefficients a_k of a leaf box are formed directly from its source positions and strengths in O(p) work per source
Multipole To Multipole (M2M): shifting a 2D multipole expansion centre from z_0 to z_1 with z_0' = z_0 - z_1 gives b_l = -Q*z_0'**l/l + sum_(k=1..l) a_k*z_0'**(l-k)*binomial(l-1, k-1) (exact, no truncation error added; measured 4e-16)
Multipole To Local (M2L): for a multipole expansion about z_0 and a local expansion about z_c with d = z_0 - z_c, c_0 = Q*log(-d) + sum_(k>=1) a_k*(-1)**k/d**k and c_l = -Q/(l*d**l) + (1/d**l)*sum_(k>=1) a_k*(-1)**k*binomial(l + k - 1, k - 1)/d**k for l >= 1 (the only step that adds truncation error; measured to 5e-16)
Local To Local (L2L): shifting a local expansion centre by w gives c_l' = sum_(k>=l) c_k*binomial(k, l)*w**(k-l) (exact for polynomials; measured 6e-16)
Local To Particle (L2P) And Multipole To Particle (M2P): evaluate the local series (Horner) at the targets of a leaf, or evaluate a multipole series directly at a target that is well separated from a source box
Particle To Particle (P2P): direct near-field summation over the box and its neighbours; the only step that touches the kernel exactly
FMM Algorithm Passes: build tree; upward pass P2M at leaves then M2M to the root; M2L for every box with its interaction list; downward pass L2L to children; evaluate L2P plus P2P near field; total cost O(N) for fixed p and bounded leaf occupancy
Neighbour And Interaction Counts: in 2D each box has 8 neighbours and an interaction list of at most 27 boxes (6**2 - 3**2); in 3D 26 neighbours and at most 189 interaction boxes (6**3 - 3**3)
Tree Depth Choice: depth about log_(2**d)(N/s) with s sources per leaf; s is tuned (tens to hundreds) so that P2P cost balances the translation cost
Translation Cost Per M2L: 3D Laplace naive cost O(p**4), rotation-accelerated O(p**3) (White-Head-Gordon 1996), plane-wave (exponential) diagonal translation with O(p**2) per M2L after O(p**3) conversions (Greengard-Rokhlin 1997; Cheng-Greengard-Rokhlin 1999)
Adaptive FMM: nonuniform trees split a box when it holds more than s points; lists U, V, W, X (near, far, and the two asymmetric lists) handle boxes of different level; cost remains O(N) with a constant that grows only with the adaptivity
Barnes-Hut Treecode: accept a cell and evaluate its low order multipole expansion at the target (M2P) when cell size / distance < theta (Barnes-Hut 1986); cost O(N*log N); error not controlled by a rigorous bound at low order
Fast Multipole Is A Hierarchical Low Rank Statement: the far field block K(X_box, Y_box') of an asymptotically smooth kernel has numerical rank O(log(1/eps)**d) independent of N
Error Of Chebyshev Interpolation Far Field: interpolating K(x, y) in y at p Chebyshev nodes of the source box gives error ~ rho**(-p) where rho = z + sqrt(z**2 - 1) and z is the distance of the nearest kernel singularity in the variable mapped to [-1, 1] (measured: K = 1/(x - y), x in [3, 4], y in [0, 1], p = 2, 4, 6, 8 gives 1.0e-2, 1.0e-4, 1.1e-6, 1.1e-8, per-node factor 9.9 = 5 + sqrt(24))
Kernel Independent FMM (Ying-Biros-Zorin): replace analytic expansions by equivalent densities on a surface enclosing the sources, determined by matching the potential on a check surface (regularised pseudo-inverse of the check-to-equivalent operator); only kernel evaluations are needed
Kernel Independent Surface Points: a cube surface with p points per edge carries 6*(p - 1)**2 + 2 points (p = 4 gives 56)
Kernel Independent M2L Via FFT: equivalent-to-check interaction for equal-size boxes is a three-level Toeplitz structure, applied by FFT in O(p**3*log p) per box pair
Black Box FMM (Fong-Darve): Chebyshev interpolation K(x, y) ~ sum_l sum_m S(x, x_l)*K(x_l, y_m)*S(y, y_m) with Chebyshev nodes and interpolation operator S; M2L is a table of kernel values, compressed by an SVD of the M2L operators
Barycentric Lagrange Treecode: cluster-particle and cluster-cluster interactions evaluated with barycentric Lagrange interpolation at tensor Chebyshev points of the cluster, kernel independent and with rigorous (1/rho**p)-type error
Fast Gauss Transform (Greengard-Strain): sum_j q_j*exp(-(x - y_j)**2/delta) evaluated by Hermite expansions about box centres exp(-(t - s)**2) = sum_(n>=0) s**n/n! * h_n(t), h_n(t) = (-1)**n * d**n/dt**n exp(-t**2) = H_n(t)*exp(-t**2) (verified)
Improved Fast Gauss Transform: Taylor-Hermite hybrid with clustering, cost O(N) at fixed order but with a constant growing like p**d in the dimension d, so it degrades rapidly in high dimension
Helmholtz FMM Plane Wave Diagonalisation (Rokhlin): e**(i*k*r)/r is translated with a diagonal operator T_L(X, s) = sum_(l=0..L) i**l*(2*l+1)*h_l^(1)(k*abs(X))*P_l(cos(s, X)) acting on far-field signatures sampled at quadrature directions s
Helmholtz Number Of Terms (excess bandwidth): L ~ k*a + 1.8*d_0**(2/3)*(k*a)**(1/3) for box radius a and d_0 requested digits
Helmholtz FMM Regimes: low frequency (k*a < 1) behaves like the Laplace FMM, O(N); high frequency (box width of many wavelengths) costs O(N*log N) with directional or diagonal translations; the Laplace expansion becomes unstable for k*a large
Directional FMM Low Rank (Engquist-Ying): blocks of Helmholtz interactions have constant rank inside a wedge of angular width ~ 1/(k*a) when box widths a satisfy a**2*k ~ distance, giving O(N*log N) with a rank that does not grow with k
Yukawa Screened Expansion: e**(-kappa*R)/R = kappa*sum_(n>=0) (2*n+1)*i_n(kappa*r_<)*k_n(kappa*r_>)*P_n(cos(gamma)) with i_n(x) = sqrt(pi/(2*x))*I_(n+1/2)(x), k_n(x) = sqrt(2/(pi*x))*K_(n+1/2)(x); it reduces to the Laplace series as kappa -> 0 (checked via asymptotics)
Ewald Splitting: 1/r = erfc(alpha*r)/r + erf(alpha*r)/r, the first term is short ranged (real space sum with cutoff), the second smooth (reciprocal space sum with weights (4*pi/V)*exp(-k**2/(4*alpha**2))/k**2)
Particle Mesh Ewald: charges are spread to a grid with cardinal B-splines of order p, the reciprocal sum is done with an FFT, and forces are interpolated back; cost O(N*log N); error decays rapidly in p and in grid density
Fast Multipole Periodic Boundary: lattice sums use the same expansions plus a precomputed local lattice expansion at the root; convergence of the conditionally convergent Coulomb sum depends on the summation order (spherical versus slab)
Interpolative Decomposition: A ~ A(:, J)*T with T containing an identity block and entries of modulus at most 2 via strong rank revealing QR; used to build kernel independent skeletons (Cheng-Gimbutas-Martinsson-Rokhlin)
Proxy Surface Method: far field interaction of a box is compressed by testing against a proxy circle or sphere enclosing it instead of against all distant sources, giving skeleton sets in O(N) for 2D kernels
FMM Matrix Interpretation: the FMM computes a product with a hierarchically semiseparable matrix and so is a special case of H2 matrix times vector with kernel based nested bases
FMM Parallel Scaling: the upward and downward passes are tree reductions; M2L and P2P dominate the flops and are the targets of GPU kernels; communication is a local essential tree exchange

Fast Summation Pair Table:

| method | cost, error behaviour and conditions |
|---|---|
| **Cost summary** | |
| Direct summation | O(N*M) flops, exact |
| Treecode (Barnes-Hut) | O(N*log N), error ~ theta**(p+1) |
| FMM with fixed p (Laplace, Stokes, Helmholtz low frequency) | O(N), error geometric in p, about theta**(p+1) with theta the separation ratio |
| FMM high frequency Helmholtz | O(N*log N) |
| Kernel independent FMM | O(N) with FFT M2L, error geometric in p |
| H-matrix matvec | O(k*N*log N) |
| H2-matrix matvec | O(k*N) |
| HSS matvec | O(k*N) |
| Fast Gauss transform | O(N) at fixed p, constant ~ p**d |
| Ewald with FFT (PME) | O(N*log N) |
| **Expansion types** | |
| 2D Laplace log kernel | complex Laurent series sum a_k/z**k, p terms |
| 3D Laplace 1/r | spherical harmonics, (p+1)**2 terms |
| 3D Helmholtz e**(i*k*r)/r | spherical Hankel plus Legendre sums, L ~ k*a terms |
| 3D Yukawa | modified spherical Bessel i_n, k_n |
| Stokes and elasticity | Papkovich-Neuber differentiation of harmonic expansions |
| Gaussian exp(-r**2/delta) | Hermite expansion and Taylor expansion |
| **Translation operators** | |
| P2M, M2M | exact (no added error) |
| M2L | truncation error added once |
| L2L, L2P | exact for polynomial local expansions |
| M2P, P2L | used by adaptive trees and treecodes |

Hierarchical Matrix Rules:

H-Matrix Definition: A in R**(I x J) is an H-matrix of local rank k with respect to a block cluster tree T(I x J) when every admissible leaf block A\|_(t x s) has rank at most k (stored as U*V^T) and every inadmissible leaf is small and stored densely
Cluster Tree And Block Cluster Tree: index set I is split recursively into clusters t (binary or geometric bisection) down to leaf size n_min; the block tree is the product tree T(I) x T(J) cut where the admissibility condition holds
Standard Admissibility: min(diam(t), diam(s)) <= eta*dist(t, s) with eta ~ 1 (diam and dist of the supports of the clusters)
Strong And Weak Admissibility: strong admissibility keeps neighbours dense (O(k*N*log N) storage, covers 2D and 3D BEM kernels); weak admissibility only requires t != s and gives HODLR/HSS, efficient for 1D structures but ranks grow in 2D and 3D
H-Matrix Storage: O(k*N*log N) for a balanced tree with bounded sparsity constant c_sp (storage ~ c_sp*k*N*log N)
Asymptotically Smooth Kernel: abs(D**alpha_x D**beta_y K(x, y)) <= C*(abs(alpha) + abs(beta))!*c**(abs(alpha) + abs(beta))*abs(x - y)**(-g - abs(alpha) - abs(beta)); such kernels (log, 1/r, Helmholtz at fixed k) admit rank k ~ (log(1/eps))**(d+1) on admissible blocks by tensor interpolation (Hackbusch-Khoromskij)
Block Rank By Tensor Interpolation: interpolating a kernel of d dimensions with m points per coordinate gives rank m**d and error ~ rho**(-m); rank is reduced to O(log(1/eps)**d) by recompression (SVD) afterwards
Eckart-Young Truncation: the best rank-k approximation in the spectral and Frobenius norm is the truncated SVD, with errors sigma_(k+1) and sqrt(sum_(j>k) sigma_j**2) respectively
H-Matrix Matrix-Vector Product: O(k*N*log N) flops; H-matrix addition O(k**2*N*log N) with truncation; product and LU or inversion O(k**2*N*log**2 N)
Inverse Of FEM Matrix: the inverse of the stiffness matrix of an elliptic second order operator with L-infinity coefficients is approximable in the H-matrix format with error decaying exponentially in k (Bebendorf-Hackbusch 2003, via Green's function low rank)
H-Matrix Preconditioning: an H-LU or H-inverse with low accuracy (eps ~ 1e-2 to 1e-4) is used as preconditioner of GMRES or CG; accuracy of the compressed inverse is measured in the energy norm
Adaptive Cross Approximation (ACA, Bebendorf): build a rank-k approximation R_k = sum_(m=1..k) u_m*v_m^T of a block from k rows and columns: pick pivot (i_m, j_m) with R_(m-1)(i_m, j_m) != 0, set v_m = R_(m-1)(i_m, :)/R_(m-1)(i_m, j_m) and u_m = R_(m-1)(:, j_m)
ACA Partial Pivoting Stopping: stop when norm(u_(k+1))*norm(v_(k+1)) <= eps*norm(R_k)_F, with norm(R_k)_F updated recursively from the cross terms; costs O(k**2*(m + n)) for an m x n block and needs only O(k*(m + n)) entries
ACA Failure Modes: partially pivoted ACA can stop early on blocks whose first sampled row or column is not representative (sparse or highly structured blocks); remedies are ACA+ (Grasedyck) with reference row and column and hybrid cross approximation
Hybrid Cross Approximation (HCA): combine interpolation of the kernel with ACA on the small interpolation matrix, giving a kernel evaluation based, robust compression
Pseudo-Skeleton (CUR) Approximation: A ~ C*G**(-1)*R with C, R columns and rows of A and G the intersection block; for a maximal volume k x k block the spectral error is bounded by a factor polynomial in k, m, n times sigma_(k+1) (Goreinov-Tyrtyshnikov-Zamarashkin 1997)
Maximum Volume Principle: the k x k submatrix of maximum determinant modulus gives skeleton approximation error at most (k + 1)*sigma_(k+1) in the Chebyshev (max entry) norm
Randomized SVD (Halko-Martinsson-Tropp): draw Omega (n x (k + p)) Gaussian, Y = A*Omega, Q = orth(Y), approximate A ~ Q*Q^T*A; with oversampling p >= 2, E*norm(A - Q*Q^T*A)_F <= (1 + k/(p - 1))**(1/2)*(sum_(j>k) sigma_j**2)**(1/2)
Randomized SVD Spectral Bound: E*norm(A - Q*Q^T*A) <= (1 + sqrt(k/(p - 1)))*sigma_(k+1) + (e*sqrt(k + p)/p)*(sum_(j>k) sigma_j**2)**(1/2)
Power Iteration For Slow Decay: use Y = (A*A^T)**q*A*Omega with q = 1 or 2 to sharpen the singular value gap, at the price of 2*q + 1 passes over A
Hierarchically Off-Diagonal Low Rank (HODLR): A = [A_11, U_1*V_2^T; U_2*V_1^T, A_22] recursively with A_11, A_22 again HODLR; solve and determinant in O(k**2*N*log**2 N) by Woodbury (D + U*V^T)**(-1) = D**(-1) - D**(-1)*U*(I + V^T*D**(-1)*U)**(-1)*V^T*D**(-1)
HODLR Determinant: det(D + U*V^T) = det(D)*det(I_k + V^T*D**(-1)*U), so log-determinants of kernel matrices cost O(N*log**2 N); used for Gaussian process marginal likelihood
Hierarchically Semiseparable (HSS): off-diagonal blocks A(I_t, I_s) = U_t*B_(t,s)*V_s^T with nested bases U_t = [U_(t1)*R_(t1); U_(t2)*R_(t2)]; matvec and ULV solve in O(k*N) and O(k**2*N)
HSS Construction By Randomized Sampling: sample the matrix with O(k) random vectors, extract nested bases by interpolative decomposition per level (Martinsson 2011); generalised for fast matvec operators
Hierarchical Interpolative Factorization (HIF): factorization of sparse or integral operator matrices by recursive skeletonization with quasi-linear complexity at fixed tolerance eps (Ho-Ying 2016)
H2-Matrix (Nested Bases): A(t x s) = V_t*S_(ts)*W_s^T with V_t = [V_(t1)*E_(t1); V_(t2)*E_(t2)] transfer matrices E, so storage and matvec are O(k*N); the FMM is the H2 matrix of the kernel with analytic bases
H2 Compression From H: orthogonal projection of an H-matrix onto nested bases built bottom-up by SVD of the concatenated block rows (forward and backward transformations) in O(k**2*N)
Uniform H-Matrix: all blocks in a block row share one cluster basis V_t but not nested; intermediate between H and H2
Block Low Rank (BLR): single level partition into blocks, off-diagonal ones compressed; used in sparse direct solvers (MUMPS, STRUMPACK) where it reduces the flop count and memory of 3D PDE factorizations at a controlled accuracy
Quasiseparable Matrices: rank of the strictly lower and upper triangular parts of every leading block bounded by r; linear solve and matvec in O(r**2*N)
Semiseparable Generators: A_ij = p_i*q_j for i > j (and r_i*s_j for i < j) with rank-1 generators gives O(N) LU and inverse of tridiagonal type (inverse of a tridiagonal matrix is semiseparable)
Cauchy Matrix Numerical Rank: C_ij = 1/(x_i - y_j) with x in E, y in F disjoint sets has singular values bounded by Zolotarev numbers Z_k(E, F) = inf over rational r of degree k of sup_E abs(r)/inf_F abs(r), so numerical rank is O(log(1/eps)*log(1/delta)) with delta the separation parameter
Hilbert Matrix Numerical Rank: the n x n Hilbert matrix is numerically low rank only in the sense rank_eps = O(log n*log(1/eps)) (Beckermann-Townsend via ADI and Zolotarev), although it is severely ill-conditioned (condition number ~ e**(3.5*n))
Displacement Rank: a Toeplitz matrix has displacement rank 2 (T - Z*T*Z^T), Cauchy 1, Vandermonde 1; structured solvers (Gohberg-Semencul, superfast Toeplitz) exploit it and give O(N*log**2 N) algorithms
Peeling Algorithm For Hierarchical Matrices: recover an H matrix from O(k*log N) matrix vector products with random vectors (Lin-Lu-Ying), used when the operator is known only through a black box
Operator Compression Error Propagation: if every admissible block is perturbed by at most eps*norm(A)_2 in spectral norm then the total error is at most C_sp*(number of levels)*eps*norm(A)_2 with C_sp the sparsity constant of the block tree (Hackbusch)
Choosing Parameters: eta between 0.5 and 2, dense leaf size n_min of a few tens, ACA tolerance set about one digit below the target accuracy; block ranks are typically a few to a few tens for 3D Laplace boundary element kernels at moderate accuracy

H-Matrix Format Table:

| format | storage, matvec and key property |
|---|---|
| **Formats** | |
| H (strong admissibility) | O(k*N*log N), blocks U*V^T, robust for 2D and 3D elliptic Green kernels |
| H2 | O(k*N), nested bases, requires bounded transfer ranks |
| HODLR | O(k*N*log N), weak admissibility, only off-diagonal blocks low rank |
| HSS | O(k*N), HODLR with nested bases |
| HBS (hierarchical block separable) | O(k*N), HSS with block-structured skeletons, direct solver O(N) |
| Block low rank (BLR) | below O(N**2) factorization cost for 3D problems, one level of blocks, direct solvers |
| Quasiseparable | O(r*N), rank bounds on triangular parts |
| Butterfly matrices | O(r*N*log N), complementary low rank blocks, oscillatory kernels |
| **Arithmetic cost at fixed rank k** | |
| Matvec (H) | O(k*N*log N) |
| Matvec (H2, HSS) | O(k*N) |
| Addition with truncation (H) | O(k**2*N*log N) |
| Multiplication (H) | O(k**2*N*log**2 N) |
| Inversion or LU (H) | O(k**2*N*log**2 N) |
| Inversion (HSS, H2) | O(k**2*N) |
| Construction by ACA (H) | O(k**2*N*log N) |
| Construction by peeling | O(k*log N) matvecs |

Butterfly And Fourier Integral Operator Rules:

Fourier Integral Operator (FIO): (A f)(x) = integral(R**d) a(x, xi)*e**(i*Phi(x, xi))*f_hat(xi) dxi with phase Phi homogeneous of degree 1 in xi and amplitude a a symbol; includes Fourier transform, wave propagators, Radon-type and Fresnel operators
Discrete FIO Matrix: A_(k,j) = e**(2*pi*i*Phi(x_k, xi_j)) for N points in each variable, N x N and dense; a direct product costs O(N**2)
Complementary Low Rank Property: for x in [0, 1]**d, xi in [0, N]**d and boxes A in x and B in xi whose side lengths satisfy width(A)*width(B) <= 1 the block A(A, B) = e**(2*pi*i*Phi) has numerical rank bounded independently of N for smooth Phi (Candes-Demanet-Ying, O'Neil-Woolfe-Rokhlin)
Butterfly Algorithm Cost: O(N*log N) for pre-computation and application of the N x N FIO matrix with rank r blocks, with a constant that grows polynomially in the block rank r (Michielssen-Boag, Candes-Demanet-Ying 2009)
Butterfly Structure: log2(N) levels; at level l the matrix is partitioned into 2**l x 2**(L-l) blocks, each stored as U*S*V^T-type factors, and adjacent factorizations are linked by sparse matrices like the FFT butterfly graph
Interpolative Butterfly (Li-Yang-Martinsson-Ying): replaces the SVD-based low rank factors by Chebyshev or ID skeleton interpolation so that no matrix entries are needed beyond kernel evaluations
Butterfly Factorization (Li-Yang): given a matrix with the complementary low rank property, compute a product of O(log N) sparse factors with O(N*log N) nonzeros by recursive ID, then apply in O(N*log N)
Butterfly Applications: nonuniform Fourier transforms, Fourier-Bessel and spherical harmonic transform, Radon transform, wave propagation by Fourier integral operator Green kernels, seismic migration; special-function transforms with oscillatory kernels
Curvelet Sparsity Of FIO (Candes-Demanet): in the curvelet frame the matrix of an FIO is essentially sparse: after reordering, each row and column has only a few significant entries and the rest decay faster than any inverse polynomial, a property used for fast wave propagation (Candes-Demanet 2005)
Directional H2 Matrices: for Helmholtz kernels, blocks of width w with w**2*k ~ distance admit low rank in each direction cone of aperture ~ 1/(k*w); storage and matvec O(N*log N) independent of k per wavelength
Butterfly Failure Modes: kernels with caustics or non-smooth phase (nonsmooth Phi), large rank r (high accuracy), and N not matching the oversampling needed; numerical rank of blocks increases linearly in the number of digits requested
Special Function Transform By Butterfly: the Hankel transform of order nu on N points and the discrete spherical harmonic transform can be applied in O(N*log**2 N) or better with butterfly after the stable recurrences for Bessel or Legendre functions are used

Non-Uniform FFT Spreading Kernel Rules:

NUFFT Type 1: f_k = sum_(j=1..M) c_j*e**(i*k*x_j) for k in [-N/2, N/2) with arbitrary x_j in [0, 2*pi); the nonuniform samples are spread to an oversampled grid, an FFT is applied, and the result is deconvolved by the Fourier transform of the spreading kernel
NUFFT Type 2: c_j = sum_k f_k*e**(i*k*x_j); the same operations in reverse order (deconvolve, FFT on the oversampled grid, interpolate with the kernel)
NUFFT Type 3: nonuniform to nonuniform, c_j = sum_k f_k*e**(i*s_j*x_k), evaluated by combining a type 1 and a type 2 step with a rescaling to a periodic box
Gaussian Gridding (Dutt-Rokhlin, Greengard-Lee): spreading kernel exp(-x**2/(4*tau)) with Fourier transform sqrt(4*pi*tau)*exp(-tau*omega**2); oversampling sigma = 2 and width w ~ 12 grid points gives about 12 digits (kernel truncated at distance w*h/2)
Gaussian Gridding Error Mechanism: truncation of the Gaussian tail in x (kernel support w grid points) and the aliasing of its transform back into the band abs(omega) <= N/2 are balanced by the choice of tau, which scales like w/N**2 in the Greengard-Lee analysis
Kaiser-Bessel Window: phi(x) = I_0(beta*sqrt(1 - (2*x/w)**2)) on abs(x) < w/2 with Fourier transform proportional to sinh(sqrt(beta**2 - (pi*w*xi)**2))/sqrt(beta**2 - (pi*w*xi)**2) (for abs(xi) < beta/(pi*w); measured integral(-1..1) I_0(beta*sqrt(1 - x**2))*cos(k*x) dx = 2*sinh(sqrt(beta**2 - k**2))/sqrt(beta**2 - k**2) for beta = 6, k = 2)
Kaiser-Bessel Parameters: for oversampling sigma in [1.5, 2] and width w (in grid units) the Beatty-Nishimura-Pauly choice is beta = pi*sqrt((w/sigma)**2*(sigma - 1/2)**2 - 0.8), and the aliasing error decreases exponentially in w
Exponential Of Semicircle (ES) Kernel: phi(z) = exp(beta*(sqrt(1 - z**2) - 1)) on abs(z) <= 1, beta ~ 2.3*w for sigma = 2 (Barnett-Magland-af Klinteberg 2019); simpler than Kaiser-Bessel and slightly faster at the same accuracy
ES Kernel Width And Tolerance: w = ceil(log10(1/eps)) + 1 grid points for sigma = 2 gives relative l2 error about eps (FINUFFT), so 6 digits needs w = 7 and 12 digits needs w = 13
Min-Max Interpolation (Fessler-Sutton): choose the interpolation weights by minimising the worst case error over the data; gives smaller error than Kaiser-Bessel for the same oversampling when small sigma such as 1.25 is used
NUFFT Cost: O(M*w**d + (sigma*N)**d*log(sigma*N)); spreading dominates for large w and d = 3 and is memory-bound, so GPU implementations bin points to tiles
NUFFT Adjoint And Normal Operator: the type 2 operator is the adjoint of the type 1; Toeplitz embedding of A**H*A makes the normal equations of iterative non-Cartesian MRI reconstruction an FFT convolution (Fessler)
NUFFT Roundoff Floor: the achievable accuracy is limited near 1e-15 by double precision rounding of the FFT and of exp(beta*(sqrt(1 - z**2) - 1)) evaluation, so widths above 16 give no gain
NUFFT Distinct From Equispaced FFT Only By The Kernel: all error control sits in the spreading kernel (compact support in x, rapid decay in frequency) and so the choice of kernel is the non-trigonometric approximation content

FFTLog And Hankel Transform Via Log Mapping:

Hankel Transform Definition (order mu): H_mu[a](k) = integral(0..inf) a(r)*J_mu(k*r)*r dr, self reciprocal: a(r) = integral(0..inf) H_mu[a](k)*J_mu(k*r)*k dk for sufficiently smooth a (Hankel inversion, mu > -1/2)
Mellin Transform Of A Bessel Function: integral(0..inf) J_mu(x)*x**(s-1) dx = 2**(s-1)*Gamma((mu + s)/2)/Gamma((mu - s)/2 + 1), -mu < Re(s) < 3/2
Hankel Mellin Inversion Form: H_mu[a](k) = (1/(2*pi*i))*integral(c-i*inf..c+i*inf) U(s)*A(2 - s)*k**(-s) ds with A(s) = integral(0..inf) a(r)*r**(s-1) dr and U the Mellin transform of J_mu above (derived by Mellin-Parseval)
Hankel As Mellin Convolution: with r = r_0*e**u and k = k_0*e**v the Hankel transform integral(a(r)*J_mu(k*r)*r dr) becomes a convolution in u + v of a(r_0*e**u)*r_0**2*e**(2*u) with J_mu(k_0*r_0*e**(u+v)), so it can be applied by FFT on a logarithmic grid
FFTLog (Hamilton 2000): sample a(r) at N points r_n = r_0*e**(n*dlnr), bias by r**(-q), take the FFT, multiply the Fourier coefficients by the Mellin transform U(s) = 2**(s - 1)*Gamma((mu + s)/2)/Gamma((mu - s)/2 + 1) of J_mu evaluated on a vertical line s = c + i*y_m with y_m = 2*pi*m/(N*dlnr) and -mu < c < 3/2 (the biasing exponent q fixes c), then inverse FFT
FFTLog Power Law Bias: the exponent q (typically 0, or -1/2 < q < 1/2 for generic functions) is chosen to keep the Gamma arguments positive and to pull the integrand toward a periodic function; a(r) is assumed periodic on the log grid, so it must decay at both ends
FFTLog Low Ringing Condition: choosing the central product k_0*r_0 so that the multiplier is real at the Nyquist frequency removes the dominant ringing, which otherwise appears as an oscillation at the grid edge
FFTLog Failure Modes: wrap-around when a(r) does not vanish at both ends of the grid; truncation and ringing; a pure power law a = r**(-p) is handled exactly (transform is a power law times Gamma ratio) only if the multiplier poles are avoided
Log Mapped Trapezoid Test: integral(0..inf) exp(-r**2/2)*J_0(k*r)*r dr = exp(-k**2/2); trapezoid in u = ln(r) with step 0.02 on [-12, 4] gives errors about 2e-11 for k = 0.5, 1, 2 (measured; trapezoid in log variable converges exponentially for analytic integrands)
Spherical Bessel Transform Via FFTLog: j_l(x) = sqrt(pi/(2*x))*J_(l+1/2)(x), so the spherical Bessel transform of order l is a Hankel transform of order l + 1/2 with an extra factor of sqrt(r) (used in power spectrum to correlation function conversions)
Ogata Quadrature (2005): integral(0..inf) f(x)*J_nu(x) dx ~ pi*sum_(k=1..N) w_(nu k)*f(pi*psi(h*xi_(nu k))/h)*J_nu(pi*psi(h*xi_(nu k))/h)*psi'(h*xi_(nu k)), w_(nu k) = Y_nu(pi*xi_(nu k))/J_(nu+1)(pi*xi_(nu k)), xi_(nu k) = j_(nu,k)/pi the scaled zeros of J_nu
Ogata Variable Transformation: psi(t) = t*tanh((pi/2)*sinh(t)) maps the grid onto the zeros of J_nu so that for large t psi(t) ~ t and the nodes pi*psi(h*xi_k)/h tend to the zeros j_(nu,k) of J_nu, while near t = 0 they cluster doubly exponentially at 0; psi'(t) = tanh((pi/2)*sinh t) + t*(pi/2)*cosh(t)/cosh((pi/2)*sinh t)**2
Ogata Convergence: for smooth f analytic in a strip the error decreases like exp(-c/h) (double exponential type) and the number of terms needed grows like a constant over h; f must not grow and should be non-oscillatory beyond the Bessel factor
Ogata Weights: by the Wronskian J_(nu+1)*Y_nu - J_nu*Y_(nu+1) = 2/(pi*x), at a zero x of J_nu the weight is w = 2/(pi*x*J_(nu+1)(x)**2), positive and tending to 1 for large k (measured for nu = 0: 0.982, 0.998, 0.9996 at k = 1, 3, 6), so no cancellation occurs
Talman Spherical Bessel Transform: NumSBT of Talman (2009) applies the logarithmic grid and the exact transform of the analytic pieces as in FFTLog but with an explicit inversion matrix, accurate to near machine precision for rapidly decaying functions
Quasi-Discrete Hankel Transform (Guizar-Sicairos, Gutierrez-Vega): with zeros j_(nu,m) of J_nu and S = j_(nu,N+1), the matrix Y_(mk) = (2/S)*J_nu(j_(nu,m)*j_(nu,k)/S)/(abs(J_(nu+1)(j_(nu,m)))*abs(J_(nu+1)(j_(nu,k)))) satisfies Y**2 = I up to truncation (measured max entry of Y**2 - I: 1.5e-6 for nu = 0, N = 6), so the transform is its own inverse and orthogonal
QDHT Sampling: radial samples at r_k = j_(nu,k)*R/S and frequency samples at nu_k = j_(nu,k)/(2*pi*R), a Fourier-Bessel series truncation for functions band limited to V = S/(2*pi*R) and supported on [0, R]
Digital Filter Method (Anderson, Guptasarma-Singh): integral(0..inf) f(x)*J_nu(x*r) dx ~ (1/r)*sum_(j=1..n) f(b_j/r)*w_j on a log-spaced grid with precomputed 61 to 241 weights; accuracy 1e-6 to 1e-9 for smooth f, standard in geophysical resistivity and electromagnetic forward modeling
Fast Hankel By Laguerre Functions: the functions e**(-r**2/2)*r**mu*L_n^mu(r**2) are eigenfunctions of the Hankel transform of order mu up to the phase (-1)**n, so expansions of a(r) in them have an analytic Hankel transform (a spectral Hankel transform)
Mellin Transform By Log Trapezoid: M[f](s) = integral(-inf..inf) f(e**u)*e**(s*u) du; trapezoid rule with step h converges exponentially for f analytic, with error dominated by aliasing f(e**(u + 2*pi*j/h))
Mellin Convolution: (f * g)(x) = integral(0..inf) f(x/t)*g(t) dt/t has Mellin transform M[f](s)*M[g](s); with f = g = exp(-x) the value at s = 1 is Gamma(1)**2 = 1 (measured 0.99999545 by double log quadrature, step 0.01 and 0.02)
Mellin Convolution Result: exp(-x) * exp(-x) (Mellin sense) = 2*K_0(2*sqrt(x)), because M[2*K_0(2*sqrt(x))](s) = Gamma(s)**2
Fast Laplace Transform Via Rokhlin: the discrete Laplace transform F(s_j) = sum_k f_k*e**(-s_j*t_k) on N points is evaluated in O(N) work by using the exponential kernel's low rank on separated boxes and nested interpolation (Rokhlin 1988)
Fast Legendre Transform (Alpert-Rokhlin): converts N Legendre coefficients to N values on Chebyshev-type nodes in O(N*log N) via FMM-like low rank of the connection matrix between Legendre and Chebyshev or via asymptotic expansions of Legendre functions
Fast Spherical Harmonic Transform: Driscoll-Healy gives O(B**2*log**2 B) for bandwidth B by fast polynomial transforms; recurrences with asymptotic Legendre evaluation (Bremer-Hale-Townsend) give similar cost with better stability

Wavelet Operator Compression Rules:

Fast Wavelet Transform (Mallat): a_(j-1)[n] = sum_k h[k - 2*n]*a_j[k] and d_(j-1)[n] = sum_k g[k - 2*n]*a_j[k]; with filter length L the total cost is at most 2*L*N flops, O(N), independent of the number of levels
Beylkin-Coifman-Rokhlin Standard Form: the matrix of a Calderon-Zygmund operator T (kernel K with abs(K(x, y)) <= C/abs(x - y) and abs(partial_x**M K) <= C/abs(x - y)**(1 + M)) in a wavelet basis with M vanishing moments has same-scale entries bounded by C_M/(1 + abs(k - k'))**(M+1) with k, k' the translation indices, and entries across scales decaying geometrically in abs(j - j'); keeping O(N*log N) entries gives accuracy eps (Beylkin-Coifman-Rokhlin 1991)
BCR Nonstandard Form: operator written in the telescoping form T = sum_j (A_j + B_j + C_j) + T_0 with blocks at each scale only, with O(N) nonzero entries and matrix-vector product in O(N)
BCR Vanishing Moment Mechanism: if psi has M vanishing moments, then for well separated supports <T psi_(j,k), psi_(j',k')> is controlled by the Taylor remainder of order M of the smooth kernel, giving decay like d**(-(M+1)) in the separation d of the supports
Wavelet Galerkin For Integral Equations: compress the stiffness matrix of a boundary integral operator of order 0 or -1 to O(N) nonzero entries with a consistency-preserving error (Dahmen-Prossdorf-Schneider), matrix preconditioning by diagonal scaling in the wavelet basis (condition number bounded)
Wavelet Preconditioning Of Elliptic Operators: for an operator of order 2*t, the stiffness matrix in a Riesz wavelet basis scaled by 2**(-t*j) has uniformly bounded condition number (Dahmen-Kunoth; Jaffard)
Operator Wavelet Pairing: the entries <A psi_(j,k), phi_(j',k')> with A pseudo-differential of order 2*t decay as 2**(-abs(j - j')*sigma) with sigma depending on regularity and vanishing moments, which is the sparse structure behind adaptive wavelet methods (Cohen-Dahmen-DeVore)
Scale Separation Property: for L2 normalised psi_(j,k) with M vanishing moments abs(<f, psi_(j,k)>) <= C*2**(-j*(M + 1/2))*sup abs(f**(M)) over the support, which gives the energy compaction exploited in the above matrices

==================== RATIONAL AND EXPONENTIAL-SUM APPROXIMATION OF TRANSFORMS ====================

Pade Approximants Of The Exponential And Time Delay:

Pade Of Exponential Coefficients: [L/M]_exp(z) = P(z)/Q(z) with p_j = (L + M - j)!*L!/((L + M)!*j!*(L - j)!) (j = 0..L) and q_j = (-1)**j*(L + M - j)!*M!/((L + M)!*j!*(M - j)!) (j = 0..M); [2/2] = (1 + z/2 + z**2/12)/(1 - z/2 + z**2/12) (verified exactly)
Pade Of Exponential Error Constant: e**z - [L/M]_exp(z) = (-1)**M*L!*M!/((L + M)!*(L + M + 1)!)*z**(L+M+1) + O(z**(L+M+2)) ([1/1]: -z**3/12; measured z = 0.3 errors 3.1e-3, 4.6e-6, 2.9e-9, 1.0e-12 for [1/1] to [4/4] against leading terms 2.3e-3, 3.4e-6, 2.2e-9, 7.7e-13)
Diagonal Pade Is Unimodular On The Imaginary Axis: abs([n/n]_exp(i*y)) = 1 for real y because Q(z) = P(-z) (measured to 1e-16 for n = 3), hence diagonal Pade is A-stable and conserves energy in time stepping
Pade Stability Classes: [L/M]_exp is A-stable iff L <= M <= L + 2 (Ehle conjecture, proved by Wanner-Hairer-Norsett), and L-stable (R(inf) = 0) for M = L + 1 and M = L + 2; the diagonal case is A- but not L-stable
Pade Time Delay: e**(-s*tau) ~ [n/n] gives all-pass rational transfer functions with unit gain; [1/1]: (1 - s*tau/2)/(1 + s*tau/2); [2/2]: (1 - s*tau/2 + s**2*tau**2/12)/(1 + s*tau/2 + s**2*tau**2/12) (measured error 4.3e-5 at s*tau = 0.5*i and gain exactly 1)
Pade Delay Right Half Plane Zeros: the Pade delay of order n has n zeros in the right half plane (mirror of its poles), which produces the non-minimum phase initial undershoot and limits achievable feedback bandwidth
Pade Delay Accuracy Range: the usable bandwidth of the [n/n] delay approximation grows roughly linearly with n, and beyond it the rational group delay departs from tau and oscillates
Thiran All-Pass Fractional Delay: D(z) = z**(-N)*A(z**(-1))/A(z) with A(z) = sum_(k=0..N) a_k*z**(-k), a_k = (-1)**k*binomial(N, k)*prod_(n=0..N) (D - N + n)/(D - N + k + n); maximally flat group delay equal to D at omega = 0 and unit magnitude (verified N = 2, D = 2.3: a_1 = -0.1818, a_2 = 0.02748, group delay 2.3000)
Thiran Stability: the all-pass is stable if and only if D > N - 1 (for N = 1, a_1 = (1 - D)/(1 + D) requires D > 0), so the delay length should be chosen in [N - 1/2, N + 1/2] for best accuracy
Lagrange Fractional Delay: the order N Lagrange interpolator h[n] = prod_(k != n) (D - k)/(n - k) is a FIR filter with maximally flat magnitude at DC; Farrow structure evaluates the polynomial in D so that D can vary in time
Bilinear Transform: s = (2/T)*(1 - z**(-1))/(1 + z**(-1)) is the [1/1] Pade approximant e**(s*T) ~ (1 + s*T/2)/(1 - s*T/2) = z; maps the left half s-plane to the unit disc and the imaginary axis to the circle, preserving stability
Bilinear Frequency Warping: Omega = (2/T)*tan(omega*T/2); a design at analogue frequency Omega_0 is matched at omega_0 by pre-warping Omega_0 = (2/T)*tan(omega_0*T/2) (prewarped Tustin)
Backward And Forward Euler Maps: backward Euler s = (1 - z**(-1))/T maps the left half plane into a disc of radius 1/2 centred at 1/2 (stable and dissipative); forward Euler s = (z - 1)/T maps to z = 1 + s*T and can destabilise stable poles when abs(1 + p*T) > 1
Matched Pole-Zero Map: z = e**(s*T) applied to poles and zeros of H(s) exactly preserves pole locations but not gain or the frequency response between samples; the gain is rescaled to match H(0)
Impulse Invariance: for H(s) = sum_k r_k/(s - p_k) set H(z) = sum_k T*r_k/(1 - e**(p_k*T)*z**(-1)); h[n] = T*h_c(n*T); aliasing error equals the periodised response sum_m H(s + i*2*pi*m/T)
Step Invariance (ZOH): H(z) = (1 - z**(-1))*Z{H(s)/s} matches the continuous step response exactly at the sampling instants; for a first order lag 1/(s + a): (1 - e**(-a*T))*z**(-1)/(1 - e**(-a*T)*z**(-1))/ a
Z-Transform From Laplace Poles: a pole p of H(s) becomes the pole e**(p*T) of H(z); real poles map to the positive real axis and complex poles to a conjugate pair of modulus e**(Re(p)*T)
Kronecker Rank Theorem: the Hankel matrix [h_(i+j)] of the samples h_n = sum_(k=1..m) c_k*z_k**n (distinct z_k, nonzero c_k) has rank exactly m, equivalently the Z-transform sum_n h_n*z**(-n) is a proper rational function of degree m
Ho-Kalman Realization: from a Hankel matrix of Markov parameters H = O*C factor H = U*S*V^T by SVD, then A = S**(-1/2)*U^T*H_shift*V*S**(-1/2), B and C from the first block row and column; ERA is the same algorithm with truncation of small singular values
Pade Laplace Inversion (moment matching at t = 0): F(s) = sum_(k>=0) c_k*s**(-k-1) corresponds to f(t) = sum_(k>=0) c_k*t**k/k!; a [M-1/M] Pade approximant in 1/s gives F ~ sum_(j=1..M) r_j/(s - p_j) and f ~ sum_j r_j*e**(p_j*t), which matches the first 2*M Taylor coefficients of f at t = 0 and is accurate for small t only
Pade Poles For Laplace Inversion (Zakian type): if r(z) = sum_(j=1..n) k_j/(z - z_j) is the [n-1/n] Pade approximant of e**z then f(t) ~ -(1/t)*sum_(j=1..n) k_j*F(z_j/t) (real f: twice the real part over the upper half of the pole pairs); measured for F = 1/(s + 1) at t = 0.5, 1 with n = 6, 8, 10: errors 6e-12, 2e-9, 3e-8 (double precision root and residue computation loses digits as n grows)
Pade Poles Of The Exponential: the [n-1/n] Pade denominator of e**z has all roots in the right half plane; smallest real part 4.04 for n = 6, 4.69 for n = 8, 5.23 for n = 10 (measured; for n = 10 the upper half plane poles are 12.837677 + 1.666063i, 12.226131 + 5.012719i, 10.934303 + 8.409673i, 8.776435 + 11.921854i, 5.225453 + 15.729529i, which are the abscissae of Zakian's five term formula, so Zakian's method is exactly this Pade pole formula with n = 10)
Cody-Meinardus-Varga Rational Approximation: the best uniform approximation of e**(-x) on [0, inf) by rational functions of type (n, n) has error E_n with E_n**(1/n) -> 1/H, H = 9.2890254919... (Halphen constant, Gonchar-Rakhmanov 1989); the earlier conjecture H = 9 was false
CF Rational Approximants Of Exponential: the Caratheodory-Fejer method gives near best (n, n) approximations to e**(-x) on [0, inf) with error ~ H**(-n) up to a slowly varying factor (about 1e-13 for n = 14) and poles in conjugate pairs usable for partial fraction Laplace inversion (Trefethen-Weideman-Schmelzer 2006)
Talbot Quadrature As Rational Approximation: the N point trapezoid rule on Talbot's contour applied to the Cauchy integral e**z = (1/(2*pi*i))*integral e**s/(s - z) ds is exactly a rational approximant of type (N-1, N) whose error is e**(-c*N) on the negative real axis (Trefethen-Weideman-Schmelzer)
Optimised Talbot Contour Rate: for z(theta) = (N/t)*(0.5017*theta*cot(0.6407*theta) - 0.6122 + 0.2645*i*theta) the midpoint rule with N nodes gives error about e**(-1.358*N) = 3.89**(-N) (measured ratio 3.75 to 3.94 per node for F = 1/(s + 1), error 2.7e-15 at N = 24); the parabola z = (N/t)*(0.1309 - 0.1194*theta**2 + 0.25*i*theta) gives about 2.85**(-N) (measured 2.85 per node at N = 16)
Zolotarev Rational Square Root: the best type (n, n) rational approximation of sqrt(z) on [1, kappa] has relative error decaying geometrically in n at a rate governed by 1/log(kappa) (Zolotarev 1877), with closed form via Jacobi elliptic functions and poles on the negative real axis; used for matrix square roots and fractional powers of operators
Oustaloup Fractional Derivative Approximation: s**alpha for 0 < alpha < 1 is approximated on a band [omega_b, omega_h] by a product of N interlaced real zeros and poles geometrically spaced, with a magnitude ripple that shrinks as the number of zero-pole pairs N grows
Rational Approximation Of Mittag-Leffler Laplace Transform: the transform s**(alpha - beta)/(s**alpha + a) with branch cut on the negative axis is approximated by pole-residue sums obtained from a contour integral around the cut (Gauss-Jacobi quadrature), (the branch cut forces many poles for high accuracy)

Pade Of Exponential Table:

| approximant R(z) ~ e**z | stability, error constant and conditions |
|---|---|
| **Classical approximants** | |
| [0/1] = 1/(1 - z) | backward Euler, L-stable, e**z - R = -z**2/2 + ... (constant (-1)**1*0!*1!/(1!*2!) = -1/2) |
| [1/0] = 1 + z | forward Euler, not A-stable, e**z - R = z**2/2 + ... |
| [1/1] = (1 + z/2)/(1 - z/2) | trapezoid and Crank-Nicolson, A-stable, error -z**3/12 |
| [0/2] = 1/(1 - z + z**2/2) | L-stable (poles 1 +- i in the right half plane), error z**3/6 |
| [1/2] = (1 + z/3)/(1 - 2*z/3 + z**2/6) | L-stable, error constant (-1)**2*1!*2!/(3!*4!) = 1/72 |
| [2/2] = (1 + z/2 + z**2/12)/(1 - z/2 + z**2/12) | A-stable, error z**5/720 |
| [3/3] | A-stable, error constant 3!*3!/(6!*7!) = 1/100800 with sign (-1)**3 |
| **Stability facts** | |
| diagonal [n/n] | A-stable, abs(R(i*y)) = 1, R(-inf) = (-1)**n |
| sub-diagonal [n-1/n] and [n-2/n] | L-stable, R(inf) = 0, A-stable |
| super-diagonal [L/M] with L > M | not A-stable (unbounded as z -> inf) |
| Pade table poles | poles of the diagonal [n/n] lie in the open right half plane (zeros in the left) |

Krylov Moment Matching And Model Order Reduction Rules:

Transfer Function Of A Descriptor System: H(s) = C*(s*E - A)**(-1)*B with state dimension n; moments about s_0: H(s) = sum_(j>=0) m_j*(s - s_0)**j, m_j = -C*((A - s_0*E)**(-1)*E)**j*(A - s_0*E)**(-1)*B
Arnoldi Moment Matching: a Galerkin projection onto V spanning K_q((A - s_0*E)**(-1)*E, (A - s_0*E)**(-1)*B) gives a reduced model of order q whose transfer function matches the first q moments about s_0 (rational Krylov, Grimme; Gallivan-Grimme-Van Dooren)
Lanczos Moment Matching: two-sided projection with V from the input Krylov space and W from the output space (Petrov-Galerkin) matches the first 2*q moments with order q (Pade via Lanczos, PVL, Feldmann-Freund 1995); breakdown and loss of passivity are the failure modes
Asymptotic Waveform Evaluation (AWE): form the first 2*q moments explicitly and compute the [q-1/q] Pade approximant (Pillage-Rohrer 1990); numerically unstable for q above about 8 because moment vectors align with the dominant pole direction (Hankel moment matrix ill conditioned)
PRIMA (Odabasioglu-Celik-Pileggi): block Arnoldi with congruence projection W = V on the modified nodal analysis form preserves passivity of RLC networks and matches q block moments about s_0
Multi-Point Rational Interpolation: interpolation at several shifts s_1..s_k with multiplicities matches moments at each; the reduced transfer function matches H and its derivatives at the shifts up to the sum of Krylov dimensions
Balanced Truncation Gramians: for stable (A, B, C) the controllability and observability Gramians solve A*P + P*A^T + B*B^T = 0 and A^T*Q + Q*A + C^T*C = 0; Hankel singular values sigma_i = sqrt(lambda_i(P*Q))
Balanced Truncation Error Bound: for a stable minimal system the truncation to order r satisfies sigma_(r+1) <= norm(G - G_r)_(H-inf) <= 2*sum_(k=r+1..n) sigma_k (sum over distinct Hankel singular values) (Enns, Glover); for G = 1/(s + 1): sigma = 1/2 and norm(G - 0)_inf = 1 = 2*sigma, so the bound is attained
Hankel Norm Approximation (Glover): the optimal Hankel norm error of order r reduction equals sigma_(r+1); the corresponding H-infinity error bound is at most sum_(k=r+1..n) sigma_k
Balanced Truncation Cost: dense Lyapunov solves cost O(n**3) (Bartels-Stewart), square root method avoids forming P*Q; low rank ADI or Krylov Lyapunov solvers give O(n*r**2) for sparse systems when singular values decay quickly
Balanced Truncation Variants: positive real and bounded real BT (preserve passivity and contractivity), frequency weighted BT, stochastic BT, and modal truncation (keep dominant poles; error not bounded by Hankel singular values)
Iterative Rational Krylov Algorithm (IRKA, Gugercin-Antoulas-Beattie): repeat reduced model by two-sided rational Krylov with shifts sigma_i = -lambda_i(A_r) until the shifts converge; the fixed point satisfies the Meier-Luenberger conditions for H2-optimality
Meier-Luenberger H2 Optimality Conditions: for a reduced model with simple poles lambda_i, H2-optimality requires H(-lambda_i) = H_r(-lambda_i) and H'(-lambda_i) = H_r'(-lambda_i) for every i (Hermite interpolation at the mirrored reduced poles)
H2 Norm Via Residues: for H(s) = sum_k phi_k/(s - lambda_k) with Re(lambda_k) < 0 the squared H2 norm is -sum_k phi_k*H(-lambda_k) = integral(0..inf) h(t)**2 dt
Loewner Matrix: for left data (mu_i, v_i) and right data (lambda_j, w_j) of H, L_(ij) = (v_i - w_j)/(mu_i - lambda_j) and shifted L_s,(ij) = (mu_i*v_i - lambda_j*w_j)/(mu_i - lambda_j); H(s) = W*(L_s - s*L)**(-1)*V interpolates the data (Mayo-Antoulas 2007; verified with H = 1/(s + 1) + 2/(s + 3), mu = (1, 2), lambda = (3, 4), errors 1e-14 at s = 0.7 and 2.5 + 1i)
Loewner Rank Property: the Loewner matrix of samples of a rational function of McMillan degree r has rank r once at least r left and r right points are used (measured: determinant of the 3 x 3 Loewner matrix of the degree 2 example 6.6e-19), so the singular value drop reveals the model order
Loewner Realization And Noise: truncated SVD of [L, L_s] and [L; L_s] gives a reduced realization of E = -U^T*L*V, A = -U^T*L_s*V; noisy data are handled by the numerical rank gap exactly like for the Hankel matrix
Vector Fitting (Gustavsen-Semlyen): with starting poles a_n solve the linear least squares sigma(s)*H(s) ~ sum_n r_n/(s - a_n) + d + h*s with sigma(s) = 1 + sum_n c_n/(s - a_n); new poles are the zeros of sigma, equal to eig(diag(a) - b*c^T); iterate and then fit residues
Vector Fitting Convergence And Enforcement: pole relocation is a Sanathanan-Koerner iteration; stable pole flipping after each iteration and passivity enforcement by residue perturbation (Gustavsen-Semlyen 2008) are standard; failures from poorly placed starting poles (use log spaced complex pairs)
Rational Krylov For Matrix Functions: f(A)*b ~ V_m*f(H_m)*V_m^T*b with V_m spanning the rational Krylov space with poles xi_j; the error is bounded by a universal constant times norm(b)*min over rational r with the same poles of sup of abs(f - r) over the field of values of A (Beckermann-Reichel, using Crouzeix)
Proper Orthogonal Decomposition: the POD basis of snapshots X = U*S*V^T is the leading r left singular vectors, optimal in the sense that sum_k norm(x_k - U_r*U_r^T*x_k)**2 = sum_(i>r) sigma_i**2
Discrete Empirical Interpolation (DEIM): f(t) ~ U*(P^T*U)**(-1)*P^T*f(t) with U POD basis of the nonlinear snapshots and P selected rows; error at most norm((P^T*U)**(-1))_2 times the best U-approximation error (Chaturantabut-Sorensen 2010)
Mode Truncation Error In Frequency Domain: truncating residues of H(s) = sum_k phi_k/(s - lambda_k) leaves a remainder bounded by sum_(k>r) norm(phi_k)/abs(Re(lambda_k)) in H-infinity (triangle inequality, stable modes)
Passivity Preservation: congruence projection V^T*A*V of a negative semidefinite A keeps it negative semidefinite, so reduced RLC models remain passive; oblique projections do not guarantee this

Reduction Method Comparison Table:

| method | moments or error property, cost and requirements |
|---|---|
| **Moment matching** | |
| Arnoldi (one-sided) | q moments at s_0, order q, needs sparse solves with A - s_0*E |
| Lanczos (two-sided) | 2*q moments, may break down |
| PRIMA (part 3 view) | q block moments, passive for RLC |
| AWE | 2*q moments via Pade, unstable for q above about 8 |
| Multi-point rational Krylov | interpolation at several shifts |
| **Optimization based** | |
| IRKA | locally H2-optimal, iterative, order r fixed |
| Loewner | interpolates data exactly, order from singular value gap |
| Vector fitting | least squares in frequency domain, poles by relocation |
| **Error-bounded** | |
| Balanced truncation | 2*sum sigma_k bound, cost O(n**3) dense |
| Hankel norm | optimal Hankel error sigma_(r+1) |
| POD plus DEIM | data driven, projection error sum of discarded sigma squared |

==================== RADON TRANSFORM APPROXIMATIONS ====================

Radon And X-Ray Transform Rules:

Radon Transform: (R f)(theta, s) = integral(R) f(s*theta + t*theta_perp) dt for theta on the unit circle, s in R; in R**n the integral is over the hyperplane x.theta = s (Radon 1917)
Evenness Symmetry: R f(-theta, -s) = R f(theta, s), so the data need only be measured on theta in [0, pi) in 2D
Fourier Slice Theorem: the 1D Fourier transform in s of R f(theta, .) at frequency sigma equals the 2D Fourier transform of f at the point sigma*theta, f_hat(sigma*theta) = integral(R f(theta, s)*e**(-i*sigma*s) ds)
Back-Projection (Adjoint): (R* g)(x) = integral(S**(n-1)) g(theta, x.theta) dtheta is the adjoint of R with respect to L2 inner products, not an inverse
Normal Operator In 2D: R* R f = 2*(f * 1/abs(x)), i.e. (R* R f)(x) = 2*integral(R**2) f(y)/abs(x - y) dy; in Fourier space multiplication by 4*pi/abs(xi) (so the ramp abs(xi) is the inverse)
Filtered Backprojection Formula (2D): f(x) = (1/(4*pi**2))*integral(0..pi) integral(R) abs(sigma)*g_hat(theta, sigma)*e**(i*sigma*x.theta) dsigma dtheta where g = R f and g_hat the Fourier transform in s
Inversion Via Hilbert Transform: f = (1/(4*pi))*R*(H d/ds R f) with theta over the full circle, H the Hilbert transform in s; the ramp filter abs(sigma) = -i*sgn(sigma)*(i*sigma) is the composition of differentiation and Hilbert transform
Ram-Lak Filter: ideal ramp H(sigma) = abs(sigma) on abs(sigma) <= sigma_max = 1/(2*tau) with spatial kernel h(0) = 1/(4*tau**2), h(n*tau) = 0 for even n != 0 and h(n*tau) = -1/(pi**2*n**2*tau**2) for odd n (the kernel sums to zero: 1/4 - 2*sum_(odd n>0) 1/(pi**2*n**2) = 0, measured 5e-7 with 1e5 terms)
Shepp-Logan Filter: abs(sigma)*sinc(sigma/(2*sigma_max)) = abs(sigma)*sin(pi*sigma/(2*sigma_max))/(pi*sigma/(2*sigma_max)) on abs(sigma) <= sigma_max, smoother than Ram-Lak with less noise amplification and slightly reduced resolution
Cosine And Hamming And Hann Filters: abs(sigma)*cos(pi*sigma/(2*sigma_max)); abs(sigma)*(0.54 + 0.46*cos(pi*sigma/sigma_max)); abs(sigma)*0.5*(1 + cos(pi*sigma/sigma_max)); increasing smoothness trades resolution against noise
Sampling Requirement (Nyquist In Angle): for an image with N pixels across, about pi*N/2 projection angles over [0, pi) and N detector samples per projection avoid aliasing artefacts (streaks) at the image edge
Parallel Beam To Fan Beam: fan-beam filtered backprojection resorts to parallel geometry with a weight cos(gamma) in the data and a 1/L**2 weight in backprojection, with L the distance from the source to the pixel
Cone Beam Data Sufficiency (Tuy-Smith): exact reconstruction at a point needs every plane through it to intersect the source trajectory; a circle satisfies this only in the central plane, so the FDK algorithm (Feldkamp-Davis-Kress 1984) is an approximation that degrades with cone angle
Helical Cone Beam Exact Methods: Katsevich's inversion formula for helical trajectories is exact and filtered-backprojection type; FDK-type helical algorithms are approximate with errors growing with pitch
Sobolev Smoothing Property: R maps H**s(compact set in R**n) boundedly into H**(s + (n-1)/2)(S**(n-1) x R) with a two-sided estimate (Natterer), so inversion is mildly ill-posed of degree (n-1)/2 (1/2 in 2D)
Radon Singular Values On The Disc (Louis): for f on the unit disc the singular values of R associated with polynomial degree m are sqrt(4*pi/(m + 1)) with singular functions Zernike-type polynomials and Chebyshev U_m(s)*sqrt(1 - s**2), so sigma_m ~ m**(-1/2) (mild ill-posedness)
Helgason-Ludwig Range Conditions: g is in the range of R on functions supported in the unit ball if and only if g is even, smooth, rapidly decaying support condition g(theta, s) = 0 for abs(s) > 1, and the moments integral(g(theta, s)*s**k ds) are homogeneous polynomials of degree k in theta
Support Theorem (Helgason): if f decays rapidly and R f(theta, s) = 0 for abs(s) > rho then f = 0 for abs(x) > rho (interior or exterior measurement determines support)
Limited Angle Problem: with angles restricted to an interval smaller than pi the problem becomes severely ill-posed (exponentially decaying singular values) and edges perpendicular to the missing directions are invisible (microlocal analysis: only singularities whose normals lie in the sampled directions are recoverable)
Interior Tomography Non-Uniqueness: from line integrals over lines meeting only a region of interest the image is not unique in general (Natterer; Kudo et al.) but is unique when the image is known on a small subregion or is piecewise constant in suitable classes
Wavelet-Vaguelette For Radon: wavelets psi_(j,k) are mapped by R to vaguelettes of the same localisation and vanishing moments with norm ~ 2**(-j/2), so the quasi singular values are kappa_j ~ 2**(-j/2) (homogeneity degree beta = 1/2) and the optimal threshold at scale j scales as 2**(j/2)*sigma*sqrt(2*log n) (Donoho 1995)
Wavelet-Vaguelette Radon Rate: for f in a Besov ball B**s_(p,q) with data in white noise of level epsilon the minimax mean square error of WVD thresholding for the 2D Radon transform scales as epsilon**(4*s/(2*s + 2*beta + 2)) with beta = 1/2 (Donoho 1995; Candes-Donoho for ridgelets give the same index for suitably smooth edges)
Curvelet Radon Estimation: for cartoon images (smooth away from smooth edges) curvelet thresholding in Radon inversion attains a minimax rate over the cartoon class that is faster than any wavelet estimator can reach, because the edge singularity is captured by few curvelet coefficients per scale (Candes-Donoho 2002)
Algebraic Reconstruction Technique (ART, Kaczmarz): x_(k+1) = x_k + (b_i - a_i.x_k)/norm(a_i)**2*a_i cycling over rows i; converges for consistent systems to the solution closest to x_0 (Kaczmarz 1937; Tanabe 1971 for the row-action formulation)
Randomized Kaczmarz (Strohmer-Vershynin): choosing row i with probability norm(a_i)**2/norm(A)_F**2 gives E*norm(x_k - x)**2 <= (1 - 1/kappa**2)**k*norm(x_0 - x)**2 with kappa = norm(A)_F*norm(A**(-1))_2 for consistent full column rank systems (measured convergence to the exact solution on a 3 x 2 system within 200 steps)
SIRT And Cimmino: x_(k+1) = x_k + omega*C*A^T*R*(b - A*x_k) with diagonal weights R, C (row and column sums); a simultaneous version of ART equal to a preconditioned Landweber iteration; converges for 0 < omega < 2/norm(R**(1/2)*A*C**(1/2))**2
SART (Andersen-Kak): update per projection angle with ray weights normalised by row sums and pixel weights by column sums; faster initial convergence than SIRT and less noise in the iterates
ML-EM For Poisson Data (Shepp-Vardi): x_j <- (x_j/sum_i a_ij)*sum_i a_ij*y_i/(sum_l a_il*x_l); preserves positivity, monotonically increases the Poisson likelihood, and is identical in form to the Richardson-Lucy deconvolution; the iterates are noisy for many iterations (early stopping)
Ordered Subsets EM (OS-EM, Hudson-Larkin): cycles ML-EM updates over subsets of projections giving an acceleration of about the number of subsets; not convergent to the ML solution without relaxation (limit cycle)
Total Variation Regularised Tomography: minimise 1/2*norm(R f - g)**2 + lambda*TV(f) by Chambolle-Pock with the operator norm estimated by power iteration; reduces streaks for sparse view data with piecewise constant objects
Radon Transform Discretisation: 2D discrete Radon via the Fourier slice theorem requires interpolation from a polar to a Cartesian grid; the pseudo-polar FFT (Averbuch et al.) gives an exact and invertible discrete Radon transform with O(N**2*log N) cost for N x N images
Linogram And Gridding Methods: reconstruction via a nonuniform FFT of the Fourier slices with Kaiser-Bessel gridding followed by a 2D inverse FFT and deapodisation; O(N**2*log N), accurate to a few percent in practice, comparable to filtered backprojection

Abel And Hilbert Type Transforms:

Abel Transform: F(y) = 2*integral(y..inf) f(r)*r/sqrt(r**2 - y**2) dr; for f = exp(-r**2) this gives F(y) = sqrt(pi)*exp(-y**2)
Abel Inversion Formula: f(r) = -(1/pi)*integral(r..inf) F'(y)/sqrt(y**2 - r**2) dy, valid when F is differentiable with sufficiently fast decay (measured with F = sqrt(pi)*exp(-y**2) at r = 0.7: 0.6126263941844 against exp(-0.49) = 0.6126263941844)
Abel Integral Equation Of Order alpha: integral(0..x) phi(t)/(x - t)**alpha dt = g(x), 0 < alpha < 1, has the solution phi(t) = (sin(pi*alpha)/pi)*d/dt integral(0..t) g(x)/(t - x)**(1 - alpha) dx, a Riemann-Liouville fractional integral inverted by a fractional derivative
Abel Transform Of A Gaussian Basis: if f(r) = sum_j c_j*exp(-r**2/sigma_j**2) then F(y) = sqrt(pi)*sum_j c_j*sigma_j*exp(-y**2/sigma_j**2) (basis expansion methods such as BASEX use this and its Abel inverse in closed form)
Fourier Hankel Abel Cycle: for a radially symmetric function the 1D Fourier transform of its Abel transform equals the 2D Fourier (zero order Hankel) transform of the function; inversion thus follows by Hankel transform of the Fourier transform of the projection
Abel Inversion Ill-Posedness: the Abel transform is a half-order smoothing operator (gain of 1/2 derivative); inversion amplifies noise in F' singularly near r = 0 and requires regularisation (derivative smoothing, onion peeling, basis expansion)
Onion Peeling: discretise the object in shells of constant f, the Abel matrix is upper triangular with entries 2*(sqrt(r_(j+1)**2 - y_i**2) - sqrt(r_j**2 - y_i**2)) and the inversion is back substitution, which amplifies noise strongly toward the centre
Abel Projection Slice: for radial f on R**2 the Abel transform F(y) = integral f(sqrt(y**2 + z**2)) dz is a line integral projection, and its 1D Fourier transform satisfies F_hat(sigma) = 2*pi*integral(0..inf) f(r)*J_0(sigma*r)*r dr (the 2D Fourier transform of f)
Periodic Hilbert Transform: (H f)(x) = (1/(2*pi))*P.V.integral(0..2*pi) f(t)*cot((x - t)/2) dt maps e**(i*k*x) to -i*sgn(k)*e**(i*k*x); spectrally accurate on trigonometric interpolants and the periodic counterpart of the Hilbert transform used in the Radon inversion formula
Radon Inversion In 3D: f(x) = -(1/(8*pi**2))*Delta_x integral(S**2) R f(theta, x.theta) dtheta (local formula: no Hilbert transform; only derivatives and a back projection), so 3D reconstruction at a point needs only data on planes through its neighbourhood

Radon Method Comparison Table:

| method | cost, error property and conditions |
|---|---|
| **Analytic inversion** | |
| Filtered backprojection (Ram-Lak) | O(N**3) for N x N image and N angles, exact in the continuum, noise amplified by abs(sigma) |
| FBP with apodised filters | noise and resolution trade-off, window controls roll-off |
| Fourier gridding (NUFFT) | O(N**2*log N), interpolation error set by kernel width |
| Pseudo-polar FFT | exact discrete inverse, iterative |
| **Iterative** | |
| ART (Kaczmarz) | row action, semiconvergence under noise |
| Randomized Kaczmarz | expected linear rate (1 - 1/kappa**2)**k |
| SIRT, SART | simultaneous updates, preconditioned Landweber |
| ML-EM, OS-EM | positivity preserving, Poisson noise model |
| TV and sparsity regularised | requires convex solver, edge preserving |
| **Compressive and multiscale** | |
| Wavelet-vaguelette | quasi singular values 2**(-j/2) |
| Curvelets, shearlets | sparse for edges, near optimal rates |

==================== NEURAL OPERATORS KOOPMAN AND KERNEL TRANSFORMS ====================

Neural Operator Rules:

Operator Learning Problem: approximate a map G: U -> V between function spaces (for example a coefficient a to the PDE solution u) from pairs (a_i, u_i) by a parametric model G_theta, with discretisation-invariant evaluation on any mesh
Chen-Chen Universal Approximation Of Operators (1995): for V compact in C(K_1), G: V -> C(K_2) continuous and eps > 0 there are N, M, p, c_i^k, xi_ij^k, theta_i^k, zeta_k, w_k and sensor points x_j such that abs(G(u)(y) - sum_(k=1..p) (sum_(i=1..N) c_i^k*sigma(sum_(j=1..m) xi_ij^k*u(x_j) + theta_i^k))*sigma(w_k.y + zeta_k)) < eps uniformly in u in V and y in K_2, for sigma a Tauber-Wiener function
DeepONet Architecture (Lu-Jin-Pang-Zhang-Karniadakis 2021): G_theta(u)(y) = sum_(k=1..p) b_k(u(x_1), .., u(x_m))*t_k(y) + b_0 with a branch network b acting on sensor values and a trunk network t acting on the query location y; stacked and unstacked branch variants differ in parameter sharing
DeepONet Error Decomposition: total error <= encoding error (sensor discretisation) + approximation error (finite p and network width) + estimation error (finite number of training pairs) + optimisation error; the first three are bounded separately in the theory of Lanthaler-Mishra-Karniadakis 2022
POD-DeepONet: replace the trunk network by the first p POD modes of the training outputs and learn only the branch coefficients; reduces parameters and removes the trunk training cost (Lu et al. 2022)
Physics-Informed DeepONet: loss includes the PDE residual evaluated by automatic differentiation of G_theta(u)(y) in y plus data and boundary terms, allowing training with few or no paired solutions (Wang-Wang-Perdikaris 2021)
Neural Operator Layer (Li et al.): v_(t+1)(x) = sigma(W*v_t(x) + integral kappa_phi(x, y, a(x), a(y))*v_t(y) dy) with a learned kernel kappa; the integral is approximated by quadrature (Nystrom), message passing, or convolution
Graph Neural Operator (GNO): the kernel integral is evaluated as (1/abs(N(x)))*sum_(y in N(x)) kappa(x, y, a(x), a(y))*v(y) over a radius neighbourhood N(x) on an irregular mesh; cost O(N*k_nbr) with k_nbr the average neighbour count
Multipole Graph Neural Operator (MGNO, Li et al. 2020): hierarchical graphs with inducing points and interpolation between levels replicate the FMM structure so that the kernel integral costs O(N) instead of O(N**2) while retaining long range interactions
Laplace Neural Operator (Cao-Goswami-Karniadakis 2023): the kernel is parameterised in the Laplace domain by a pole-residue form sum_n beta_n/(s - mu_n) with learned poles and residues, which represents the transient (decaying exponentials from the poles) and steady-state response of a system with a non-periodic input better than a truncated Fourier mode truncation
Pole-Residue Representation: a causal linear time invariant operator has impulse response h(t) = sum_n beta_n*e**(mu_n*t) with transfer function H(s) = sum_n beta_n/(s - mu_n); the LNO learns these (beta_n, mu_n) pairs with analytic inversion, so it extrapolates beyond the training horizon only for stable decaying poles
Wavelet Neural Operator: the integral kernel is applied by multiscale wavelet decomposition of v (discrete wavelet transform, pointwise multiplication per scale, inverse transform), localised in space and in scale
PCA-Net (Bhattacharya-Hosseini-Kovachki-Stuart 2021): encode input and output functions with PCA, learn a finite dimensional map between PCA coefficients with a neural network, decode with the output PCA basis; error = PCA truncation in input + network error + PCA truncation in output
Neural Operator Discretisation Invariance: a neural operator is discretisation convergent if its outputs on finer meshes converge to the continuum operator output; this is the distinguishing property from fixed grid convolution networks (Kovachki et al. 2023)
Neural Operator Universal Approximation (Kovachki-Lanthaler-Mishra 2021): neural operators with a nonlocal integral layer approximate any continuous operator between Banach spaces of functions on a compact set in the uniform norm on compact subsets; quantitative bounds depend on the regularity of G
Curse Of Parametric Complexity (Lanthaler-Stuart 2023): for general Lipschitz (or r-times Frechet differentiable) operators the number of parameters needed for accuracy eps grows exponentially in a negative power of eps in the worst case, so efficient approximation requires additional structure (holomorphy, low dimensional input manifold, Green's function structure)
Holomorphic Operators Have Algebraic Rates: if G is holomorphic in the input (for example parametric elliptic PDEs with affine coefficient dependence) neural operators and reduced basis networks obtain rates that avoid the curse (Schwab-Zech; Herrmann-Schwab-Zech)
Random Feature Model For Operators (Nelsen-Stuart 2021): G(a) ~ sum_(k=1..m) c_k*phi_k(a) with random function-valued features phi_k(a) = sigma(W_k*a + b_k) and only the linear coefficients trained by regularised least squares; convex training problem and the infinite width limit is an RKHS (vector valued kernel) regression
Green's Function Learning (Boulle-Townsend): the solution operator of a linear elliptic PDE has a Green's function with hierarchical low rank off diagonal blocks; the operator can be learned from O(log) queries by randomized SVD with rank bounded in terms of the PDE coefficient regularity; rational neural networks represent the rank structure with fewer parameters than ReLU
Neural Operator Training Cost Model: the evaluation cost of FNO-like or GNO layers is O(N*log N) or O(N*k_nbr) per layer and is independent of mesh refinement once trained, while a classical solver costs O(N**alpha) per query, alpha at least 1
Neural Operator Resolution Extrapolation: evaluation at a resolution much finer than the training grids yields aliasing and error growth if the input has unresolved high frequency content; mitigation by multi-resolution training and anti-aliased nonlinearities
Gradient Of The Operator: since G_theta is differentiable, the derivative of the output with respect to the input function a (a Frechet derivative) is obtained by automatic differentiation and approximates the adjoint-based sensitivities used in optimisation and Bayesian inversion, but its accuracy is not controlled by the L2 training loss (Sobolev training adds it)
Sobolev Training Of Operators: adding the derivative mismatch to the loss (derivative informed training) improves derivative accuracy; a small L2 error of G_theta does not by itself bound the derivative error unless the data are smooth
Lipschitz Stability Of Operator Surrogates: if G is Lipschitz and the surrogate error is eps uniformly, solutions of inverse problems using G_theta are perturbed by at most eps times the inverse problem's stability constant

Neural Operator Comparison Table:

| model | structure, cost and typical limitation |
|---|---|
| **Operator learning models** | |
| DeepONet | branch (input sensors) times trunk (query location), mesh free in y, fixed sensors |
| POD-DeepONet | PCA trunk, fixed domain and mesh type |
| GNO | kernel integral over graph neighbourhood, irregular meshes, O(N*k) |
| MGNO | multilevel graph, O(N) long range |
| Laplace neural operator | pole-residue kernel in s, transient and steady state, linear time invariant structure |
| PCA-Net | PCA encoder-decoder with MLP, fixed discretisation of basis |
| Wavelet neural operator | multiscale kernel in wavelet domain, localised features |
| Random feature operator | linear training, convex, kernel regression limit |

Koopman Operator Approximation Rules:

Koopman Operator (part 3 view): for a dynamical system x_(n+1) = F(x_n) (or flow phi**t) the Koopman operator acts on observables g by (K g)(x) = g(F(x)); it is linear on a space of observables even when F is nonlinear (Koopman 1931)
Koopman Generator (part 3 view): for a flow with vector field f the generator is (L g)(x) = f(x).grad g(x) with K**t = e**(t*L); eigenfunctions satisfy L*phi = lambda*phi and phi(x(t)) = e**(lambda*t)*phi(x(0))
Koopman Eigenfunction Algebra: if K*phi_1 = lambda_1*phi_1 and K*phi_2 = lambda_2*phi_2 then K*(phi_1**a*phi_2**b) = (lambda_1**a*lambda_2**b)*phi_1**a*phi_2**b, so the spectrum is closed under multiplication
Koopman Mode Decomposition (part 3 view): for an observable g = sum_k c_k*phi_k the evolution is g(x_n) = sum_k c_k*lambda_k**n*phi_k(x_0) with Koopman modes v_k (vector valued) for a vector observable
Linear System Koopman Eigenfunctions: for x_(n+1) = A*x_n with left eigenvector w_k (w_k^T*A = lambda_k*w_k^T) the function phi_k(x) = w_k^T*x is a Koopman eigenfunction with eigenvalue lambda_k; products of these generate polynomial eigenfunctions
Koopman Invariant Subspace Example: for x_(n+1) = lambda*x_n, y_(n+1) = mu*y_n + c*x_n**2 the span of {x, y, x**2} is invariant with matrix [[lambda, 0, 0], [0, mu, c], [0, 0, lambda**2]] (EDMD with this dictionary recovers it exactly; measured coefficients 0.9, 0.5, -0.3, 0.81 to 6 decimals for lambda = 0.9, mu = 0.5, c = -0.3 from 40 random points)
Extended DMD (Williams-Kevrekidis-Rowley 2015): with snapshot pairs (x_m, y_m = F(x_m)) and dictionary Psi = (psi_1, .., psi_N), compute G = (1/M)*sum_m Psi(x_m)*Psi(x_m)^* and A = (1/M)*sum_m Psi(x_m)*Psi(y_m)^*, and K = G^+*A; eigenvalues of K approximate Koopman eigenvalues and psi-linear combinations with eigenvector entries approximate eigenfunctions
EDMD As Least Squares: K minimises sum_m norm(Psi(y_m) - K^T*Psi(x_m))**2 over N x N matrices, i.e. it is the L2(mu_data) Galerkin projection of the Koopman operator onto span(Psi)
EDMD Linear Dictionary Reduces To DMD: with Psi(x) = x the EDMD matrix is K^T = Y*X^+ = A_DMD (measured: data generated by A = [[0.9, 0.2], [-0.1, 0.8]] from 50 random points returns A to 1e-16)
EDMD Convergence (Korda-Mezic 2018): as the number of snapshots M -> inf, the EDMD matrix converges to the matrix of P_N*K*P_N (P_N the L2(mu) projection onto span of the first N dictionary functions) almost surely; as N -> inf with the dictionary complete in L2(mu), P_N*K*P_N*f -> K*f for every f (strong operator convergence)
EDMD Spectral Pollution: strong convergence does not imply convergence of the spectrum; spurious eigenvalues appear that do not correspond to Koopman spectrum, and eigenvalues of the finite section can lie off the true spectrum (Colbrook-Townsend 2021)
Residual DMD (ResDMD, Colbrook-Townsend): for candidate pair (lambda, g = Psi^T*v) compute res(lambda, g)**2 = (v^*(L - lambda*A^* - conj(lambda)*A + abs(lambda)**2*G)*v)/(v^*G*v) with L = (1/M)*sum Psi(y)*Psi(y)^*, and keep only pairs with small residual; eliminates spectral pollution and certifies approximate eigenpairs
Dictionary Choices: monomials and Hermite polynomials (smooth systems), radial basis functions and thin plate splines (scattered data, original EDMD), indicator functions of a partition (Ulam), Fourier modes (for periodic or quasi-periodic dynamics on a torus), neural network dictionaries (learned lifting), time delayed coordinates (Hankel)
Ulam Method As EDMD: with Psi the indicator functions of boxes B_1..B_N the EDMD matrix is the Ulam transition matrix P_ij = mu(B_i intersect F**(-1)(B_j))/mu(B_i), a finite volume discretisation of the Perron-Frobenius operator; convergence to the invariant measure of expanding maps as the partition is refined (Li 1976 for piecewise expanding interval maps)
Kernel EDMD (Williams-Rowley-Kevrekidis 2015): for a kernel k(x, y) = <phi(x), phi(y)> avoid forming phi by working with the Gram matrices G_(ij) = k(x_i, x_j) and A_(ij) = k(y_i, x_j); the nonzero eigenvalues of (G + eps*I)**(-1)*A agree with those of the EDMD matrix for the feature map phi
Dynamic Mode Decomposition (Schmid 2010): with X = [x_0, .., x_(m-1)] and Y = [x_1, .., x_m] the DMD operator is A = Y*X^+; using the reduced SVD X = U*S*V^* the low rank form is A_r = U^*Y*V*S**(-1) with eigendecomposition A_r*W = W*Lambda
Exact DMD (Tu et al. 2014): the DMD modes are Phi = Y*V*S**(-1)*W (eigenvectors of A for nonzero eigenvalues) rather than the projected modes U*W, valid when the columns of X and Y are not sequential snapshots
DMD Amplitudes And Reconstruction: x_k ~ sum_j b_j*lambda_j**k*phi_j with amplitudes b = Phi^+*x_0 (or optimised over all snapshots); frequencies omega_j = log(lambda_j)/Delta t
Optimized DMD: nonlinear least squares over eigenvalues and modes of the exponential model reduces the bias of DMD under noise (Askham-Kutz 2018); total least squares DMD removes the bias from sensor noise (Dawson et al. 2016); forward-backward DMD averages bias
Noise Bias Of DMD: with additive i.i.d. measurement noise in X the least squares estimate of A is biased and shrinks eigenvalues toward the interior of the unit disc, the bias growing with the noise variance relative to the square of the smallest retained singular value of X
Hankel DMD And Delay Embedding: stack s delayed snapshots H = [x_k; x_(k+1); ..; x_(k+s-1)]; the delay matrix has the rank of the underlying linear dynamics once s*dim(x) is at least that rank, and for an attractor on an m dimensional manifold 2*m + 1 generic delays embed it (Takens)
HAVOK (Brunton et al. 2017): Hankel matrix SVD of a scalar series, linear model with intermittent forcing on the last delay coordinate v_r; the forced linear system captures chaotic dynamics as linear plus nonlinear forcing
DMD With Control (Proctor-Brunton-Kutz): fit x_(k+1) = A*x_k + B*u_k from snapshots by [A, B] = Y*[X; U]^+; for a measured B the autonomous part is A = (Y - B*U)*X^+
Generator EDMD (Klus et al. 2020): approximate L on a dictionary by least squares using derivatives, G = <Psi, Psi>, A = <Psi, L Psi> with L Psi = f.grad Psi (and the diffusion term for SDEs), so no time step is needed and the approximate generator matrix exponentiates to Koopman semigroup matrices
Koopman For Stochastic Systems: for SDEs the Koopman (backward Kolmogorov) generator is L g = f.grad g + (1/2)*tr(sigma*sigma^T*Hess g), and its eigenvalues give slowest relaxation timescales (metastable sets); the Perron-Frobenius (forward) operator is its adjoint
Koopman Operator On Unitary Systems: for a measure preserving map on L2(mu) the Koopman operator is unitary with spectrum on the unit circle; the spectral decomposition has a discrete part (eigenfunctions of quasi-periodic components) and a continuous part (mixing); pure point spectrum with Fourier-type eigenfunctions characterises quasi-periodic dynamics on a torus
Koopman Eigenfunction Of A Fixed Point: near a hyperbolic fixed point with linearisation eigenvalues lambda_j the principal eigenfunctions are phi_j(x) = w_j^T*(x - x_*) + O(abs(x - x_*)**2) (Poincare conjugacy, Lan-Mezic 2013), existing as long as no resonances sum_j m_j*lambda_j = lambda_k occur
Koopman Linearisation Theorem: if the flow is conjugate to its linearisation on a basin of attraction by a diffeomorphism h the Koopman eigenfunctions are phi_j = w_j^T*h(x) (Lan-Mezic), which is why Koopman based lifting can globally linearise some nonlinear systems
Koopman Linear Predictors For Control (Korda-Mezic): lift x -> z = Psi(x), predict z_(k+1) = A*z_k + B*u_k with x = C*z, and optimise controls by a convex quadratic program in the lifted linear model; approximation error accumulates as eps*(1 + norm(A) + norm(A)**2 + ..) over the horizon
Learning Koopman Embeddings By Autoencoders (Lusch-Kutz-Brunton 2018, Takeishi et al. 2017): encode x to z with linear dynamics K in latent space and decode; the loss includes reconstruction, linear prediction and a linearity term; auxiliary networks parameterise the continuous spectrum (frequency depends on amplitude)
Koopman Spectrum Estimation Of Continuous Spectrum: the spectral measure is approximated by Christoffel-Darboux kernels or by smoothing the resolvent; ResDMD gives convergent spectral measure estimates with explicit error control (Colbrook-Townsend-Horning)
Koopman And Invariant Measures: for the Perron-Frobenius operator the eigenfunction at eigenvalue 1 is the invariant density, and the Koopman operator has constants as the eigenfunction at 1; ergodicity iff 1 is a simple eigenvalue

Koopman Method Table:

| method | what is approximated, assumptions and failure mode |
|---|---|
| **Data driven finite sections** | |
| DMD | linear least squares on state coordinates, fails for nonlinear systems without invariant linear subspace |
| EDMD | Galerkin projection onto a dictionary, spectral pollution possible |
| Kernel EDMD | feature map implicit, O(M**3) for M snapshots, regularisation needed |
| Ulam (indicator dictionary) | Perron-Frobenius operator on partitions, curse of dimensionality |
| Generator EDMD | continuous time, needs derivatives of dictionary |
| Hankel DMD, HAVOK | delay coordinates for partial observation |
| **Certified and learned** | |
| ResDMD | residual certification of eigenpairs, removes pollution |
| Autoencoder Koopman | learned lifting, no convergence guarantee |
| DMD with control | linear in state and input, bilinear extensions for nonlinear input coupling |

Kernel Mean Embedding And Random Feature Rules:

Kernel Mean Embedding: for a positive definite kernel k with RKHS H and a distribution P the embedding is mu_P = E_(x~P)[k(x, .)] in H, with E_P[f] = <f, mu_P>_H for all f in H (needs E_P sqrt(k(x, x)) < inf)
Maximum Mean Discrepancy (part 3 view): MMD(P, Q)**2 = norm(mu_P - mu_Q)_H**2 = E k(x, x') + E k(y, y') - 2*E k(x, y) for x, x' ~ P, y, y' ~ Q independent; it equals sup over norm(f)_H <= 1 of (E_P f - E_Q f)
Empirical Mean Embedding Error: for iid sample of size n, E*norm(mu_hat - mu_P)_H**2 = (E k(x, x) - norm(mu_P)_H**2)/n exactly, so the embedding converges at rate n**(-1/2) independent of the dimension of the data (exact identity)
Characteristic Kernels (part 3 view): the embedding P -> mu_P is injective if k is characteristic; a translation invariant continuous bounded kernel is characteristic iff the support of its spectral measure is all of R**d (Sriperumbudur et al. 2010), true for Gaussian, Laplace and Matern kernels
Universal Kernels: k is universal if its RKHS is dense in the continuous functions on compact sets (Steinwart); Gaussian and Matern kernels are universal while polynomial kernels of finite degree are not
Conditional Mean Embedding: mu_(Y\|x) = C_(YX)*C_(XX)**(-1)*k(x, .) with covariance operators C_(YX) = E[psi(y)*phi(x)^*], regularised as C_(YX)*(C_(XX) + lambda*I)**(-1)*phi(x); the empirical form is Psi_Y*(K + n*lambda*I)**(-1)*k_x
Kernel Ridge Regression: f_lambda = argmin (1/n)*sum (y_i - f(x_i))**2 + lambda*norm(f)_H**2 has coefficients alpha = (K + n*lambda*I)**(-1)*y and f(x) = sum_i alpha_i*k(x_i, x); for source condition f = L_K**r g with r in [1/2, 1] the excess risk is O(n**(-2*r/(2*r + 1))) in the capacity free case (Caponnetto-De Vito)
Kernel PCA: eigenproblem K*alpha = n*lambda*alpha for the centred Gram matrix K, projections onto the k-th feature space direction given by sum_i alpha_i^k*k(x_i, x)/sqrt(n*lambda_k)
Hilbert-Schmidt Independence Criterion: HSIC(X, Y) = norm(C_(XY))_HS**2 = E k(x, x')*l(y, y') + E k(x, x')*E l(y, y') - 2*E_(x,y) E_(x')k(x, x')*E_(y')l(y, y'); zero iff independent for characteristic kernels; the biased estimator is tr(K*H*L*H)/n**2 with centring matrix H
Kernel Stein Discrepancy: KSD(Q, P)**2 = E_(x, x'~Q)[u_P(x, x')] with u_P the Stein kernel built from the score grad log p of P, so it measures the distance to P using only the score (unnormalised densities)
Perron-Frobenius Embedding (Klus-Schuster-Muandet): kernel transfer operators are represented as products of covariance operators in the RKHS and give a kernel EDMD interpretation of Koopman and Perron-Frobenius operators on embedded distributions
Random Fourier Features (Rahimi-Recht 2007): for a shift invariant kernel k(x - y) = integral p(w)*e**(i*w.(x - y)) dw (Bochner) set z(x) = sqrt(2/D)*(cos(w_j.x + b_j))_(j=1..D) with w_j ~ p, b_j ~ U[0, 2*pi]; then E z(x).z(y) = k(x - y)
Random Fourier Features Uniform Error: sup over x, y in a compact set M of diameter diam of abs(z(x).z(y) - k(x - y)) <= eps holds with probability at least 1 - 2**8*(sigma_p*diam/eps)**2*exp(-D*eps**2/(4*(d + 2))), sigma_p**2 = E norm(w)**2 (Rahimi-Recht claim 1); D = O(d*eps**(-2)*log(1/eps)) features suffice
Gaussian Kernel Spectral Density: k(x - y) = exp(-norm(x - y)**2/(2*ell**2)) corresponds to w ~ N(0, ell**(-2)*I), and the empirical feature inner product has standard deviation of order D**(-1/2) (measured at one pair of points with distance 0.8: absolute errors 1.3e-2 for D = 100 and 2.2e-3 for D = 10000)
Orthogonal Random Features: replace the Gaussian matrix W by blocks of random orthogonal matrices with rows rescaled by chi distributed norms; the Gaussian kernel estimator stays unbiased and its variance is smaller than for iid features (Yu et al. 2016)
Fastfood (Le-Sarlos-Smola): W = S*H*G*Pi*H*B with Walsh-Hadamard H, diagonal Gaussian G, permutation Pi, binary diagonal B and scaling S; applying W costs O(D*log d) time and O(D) memory
Positive Random Features For Softmax Kernel (Performer): exp(x.y) = E_(w~N(0, I))[exp(w.x - norm(x)**2/2)*exp(w.y - norm(y)**2/2)] with positive features, giving unbiased and strictly positive attention weight estimates (identity from E*exp(w.(x + y)) = exp(norm(x + y)**2/2))
Random Maclaurin Features: for dot product kernels k(x.y) = sum_n a_n*(x.y)**n with a_n >= 0 sample the degree N from a geometric distribution and use the product of N Rademacher projections; unbiased with variance growing in the degree
Tensor Sketch: polynomial kernel (x.y)**q is approximated by Count Sketches combined through FFT in O(q*(nnz + D*log D)) time per input
Nystrom Approximation: K ~ K_(nm)*K_(mm)**(-1)*K_(mn) with m landmarks; uniform sampling of O(sqrt(n)*log n) landmarks (or leverage score sampling of O(d_eff*log n)) keeps the optimal O(n**(-1/2)) rate of kernel ridge regression (Rudi-Camoriano-Rosasco)
Random Feature Generalisation (Rudi-Rosasco 2017): kernel ridge regression with O(sqrt(n)*log n) random features achieves the optimal learning rate O(n**(-1/2)) under standard source and capacity conditions, i.e. the approximation costs no statistical accuracy
Kernel Herding And Quadrature: kernel herding picks points greedily minimising MMD to P, giving MMD O(1/n) for finite dimensional RKHS versus O(n**(-1/2)) for iid sampling; Bayesian quadrature with a Gaussian process prior yields weights w = K**(-1)*z with z_i = integral k(x, x_i) dP(x)

==================== NUMERICAL INVERSE LAPLACE TRANSFORM METHODS ====================

Conditioning And Framework Rules:

Inverse Laplace Is Severely Ill-Posed On The Real Axis: knowing F(s) for real s > c does not stably determine f; the perturbation delta*sin(omega*t) changes F by only delta*omega/(s**2 + omega**2) = O(delta/omega) on the real axis, so a data error of size eps in F can correspond to an unbounded error in f unless f is assumed smooth and analytic
Inversion From Exact Complex Data Is Mildly Better: along the Bromwich line the Fourier inversion is a well-conditioned unitary operation only up to the weight e**(c*t); the amplification e**(c*t) of data errors is the price of the contour position, so large t needs c small and a function-values-in-the-strip analyticity assumption
Exponential Amplification Of Data Error: an error of relative size eps in F(c + i*y) is amplified in f(t) by at most e**(c*t)*(1/(2*pi))*integral eps*abs(F) dy, so c should be as small as the singularity allows and relative accuracy of F must exceed the target accuracy of f by the factor e**(c*t)
Unified Framework (Abate-Whitt 2006): most methods have the form f(t) ~ (1/t)*sum_(k=1..M) eta_k*F(beta_k/t) with complex nodes beta_k and weights eta_k independent of t and F, so each is a quadrature on a scaled Bromwich-type contour
Gaver-Stehfest In The Unified Framework: beta_k = k*ln(2) and eta_k = ln(2)*V_k with V_k the Stehfest weights (real nodes and real weights), Talbot has complex nodes on a contour, Euler has nodes c + i*k*pi with binomial averaging weights
Concentrated Matrix Exponential (CME) Method (Horvath et al. 2020): nodes and weights of the unified form are derived from the matrix exponential distribution of order M with the minimal squared coefficient of variation, which minimises the oscillation of the associated kernel; the resulting formula is a robust fixed-coefficient method with small overshoot for discontinuous f and error control up to M of a few hundred
Abate-Whitt Evaluation Count: Euler method with n = 15 and m = 11 averaged partial sums uses n + m + 1 = 27 evaluations of F, Talbot uses M, Stehfest uses N, Gaver-Wynn-Rho uses 2*M
Method Selection By Singularity Structure: use Talbot-type or CME when F is analytic outside a neighbourhood of the negative real axis, Euler or de Hoog when F has poles near the imaginary axis (oscillatory f), Stehfest or Gaver-Wynn-Rho only when f is smooth, non-oscillatory and only real evaluations of F are available

Bromwich Trapezoid And Euler Method:

Trapezoid On Bromwich Line: with step h = pi/T and abscissa c, f(t) ~ (h*e**(c*t)/pi)*(F(c)/2 + sum_(k>=1) Re(F(c + i*k*h)*e**(i*k*h*t))) for real f with f(t) = 0 for t < 0; for 0 < t < 2*T the discretisation error is the aliasing sum sum_(j>=1) e**(-2*j*c*T)*f(t + 2*j*T) (measured for f = t*e**(-t), t = 1, T = 2, c = 0.3: error 0.010249 against the sum 0.010248)
Aliasing Error In Terms Of The Parameter A: with h = pi/t and c = A/(2*t) the discretisation error is at most e**(-A)/(1 - e**(-A)) for abs(f) <= 1 (so A = 18.4 gives 1e-8); the price is roundoff error amplified by e**(A/2) = e**(c*t)
Euler Summation Algorithm (Abate-Whitt): with a = A/(2*t) and S_n = F(a)/2 + sum_(k=1..n) (-1)**k*Re(F(a + i*k*pi/t)), f(t) ~ (e**(A/2)/t)*sum_(j=0..m) binomial(m, j)*2**(-m)*S_(n+j) with A = 18.4, n = 15, m = 11; the binomial averaging accelerates the alternating series
Euler Method Measured Accuracy: for F = 1/(s + 1), 1/(s**2 + 1), 1/sqrt(s) and 1/(s**2 + 1)**2 at t = 0.5, 1, 5 the error is between 2e-10 and 6e-8 (largest, 6e-8, for the growing function (sin(t) - t*cos(t))/2 at t = 5), using 27 evaluations of F
Euler Method Failure Modes: for discontinuous f the accuracy drops to the Gibbs level (measured for the delayed unit step F = e**(-s)/s: error 0.0092 at t = 0.9 and 0.067 at t = 1.5; for the square wave F = tanh(s/2)/s: errors 0.13 to 0.15 at t = 1.5 and 2.5), and the factor e**(A/2) costs about 0.22*A decimal digits of working precision
Euler Parameter Choice: A = 18.4 gives discretisation error about 1e-8 for abs(f) <= 1, in general A about 2.3*d for d decimal digits (e**(-A) = 10**(-d)); larger A needs more working precision because of the factor e**(A/2)
Crump Epsilon Algorithm: accelerate the partial sums of the Bromwich trapezoid series with Wynn's epsilon algorithm (Crump 1976); measured on the alternating series for ln(2) with 12 terms: plain partial sum error 4.0e-2, epsilon extrapolation 1.0e-9
Wynn Epsilon Recursion: epsilon_(-1)**(n) = 0, epsilon_0**(n) = S_n, epsilon_(k+1)**(n) = epsilon_(k-1)**(n+1) + 1/(epsilon_k**(n+1) - epsilon_k**(n)); the even columns epsilon_(2*k)**(n) are the Shanks transformation (Pade [n+k/k] of the series), the odd columns are auxiliary
Durbin Variant: Durbin's formula f(t) ~ (2*e**(c*t)/T)*(-F(c)/2 + sum_(k=0..N) (Re F(c + i*k*pi/T)*cos(k*pi*t/T) - Im F(c + i*k*pi/T)*sin(k*pi*t/T))) combines the cosine and sine series to reduce the aliasing error at the end of the interval (Durbin 1974)
Honig-Hirdes Fourier Method: estimate the Fourier series with quotient-difference acceleration and choose c by a priori error bounds on the aliasing term, adaptive in the number of terms
De Hoog Method: accelerates the Fourier series by the quotient-difference algorithm into a continued fraction in z = e**(i*pi*t/T) evaluated by the Euler-Wallis recursions, with an explicit remainder term; accuracy is typically 8 to 10 digits for oscillatory and discontinuous f with 2*M + 1 evaluations of F (M about 10 to 20)
Laplace Inversion Window: all times in 0 < t < 2*T share the same evaluations of F along the Bromwich line, so F is evaluated once and many t values follow at negligible extra cost
Gibbs Phenomenon And Lanczos Sigma Factors: Fourier series methods overshoot near discontinuities by about 9 percent of the jump; multiplying the k-th term by sinc(k*pi/N) (Lanczos sigma factor) or using Cesaro averages reduces the overshoot at the price of smoothing

Talbot Contour Methods:

Talbot Contour Family: s = (N/t)*(sigma + mu*theta*cot(alpha*theta) + i*nu*theta), -pi < theta < pi; the classical fixed Talbot choice is sigma = 0, mu = 0.4, alpha = 1, nu = 0.4, i.e. s = (2*N/(5*t))*theta*(cot(theta) + i)
Weideman Optimised Talbot Parameters: sigma = -0.6122, mu = 0.5017, alpha = 0.6407, nu = 0.2645 with theta in (-pi, pi) and midpoint nodes theta_k = -pi + (k + 1/2)*2*pi/N, giving f(t) ~ (1/(i*N))*sum_k e**(z_k*t)*F(z_k)*z'(theta_k) real part, error about 3.89**(-N) (measured 2.8e-5, 1.2e-7, 1.4e-10, 2.7e-15 at N = 8, 12, 16, 24 for F = 1/(s + 1), t = 1)
Weideman-Trefethen Parabolic Contour: z(theta) = (N/t)*(0.1309 - 0.1194*theta**2 + 0.2500*i*theta), error ~ 2.85**(-N) (measured 2.4e-5 at N = 8, 6.2e-10 at N = 20) for F analytic outside the negative real axis wedge
Fixed Talbot Measured Accuracy: in double precision with M = 8, 16, 24 points the absolute error for F = 1/(s + 1) at t = 1 is 1.6e-6, 3.3e-12, 1.4e-14; for 1/sqrt(s) at t = 1 it is 1.2e-5, 1.5e-10, 1.0e-13 (the branch cut on the negative axis is handled)
Fixed Talbot Failure For Oscillatory f: for F = 1/(s**2 + 1) with poles at +-i the contour must enclose them; M = 8 at t = 5 gives error 13 and M = 16 gives 3.4e-8 (measured), so M must grow roughly in proportion to t*abs(Im(pole)) for oscillatory problems
Talbot Failure For Delays: with F = e**(-a*s)*G(s) the factor e**(-a*s) grows to e**(a*abs(Re s)) on the left of the contour so t > a is required (measured F = e**(-s)/s: error 9e39 at t = 0.5, 1.2e4 at t = 0.9, 4e-11 at t = 1.5 and 3, M = 16); remedy: invert G at the shifted time t - a
Talbot Scaling With t: the nodes scale like N/t, so z_k*t is independent of t and e**(z_k*t) has the same size for every t; one set of unit nodes serves all times
Talbot Precision Requirement: the real node term carries e**(0.4*M) (fixed Talbot, node 2*M/5) so the working precision should exceed the target accuracy by about 0.17*M digits; measured in double precision the error stalls near 1e-14 for M >= 24
Talbot With Singularities Near The Contour: poles of F closer to the positive real axis than the contour passes (such as poles with positive real part) or on the contour make the formula diverge; shift the contour via the abscissa of convergence
Talbot For Multivalued Transforms: for F with a branch cut along the negative axis (sqrt(s), ln(s), s**alpha) the Talbot contour wraps the cut and gives geometric convergence; for cuts elsewhere the contour has to be adapted (Hankel contour through the cut gaps)
Hyperbolic Contour: s(theta) = mu*(1 + sin(i*theta - alpha)) with mu proportional to N/t, a one-sided conformal map of a strip giving geometric convergence like e**(-c*N) for F analytic in a sector around the negative axis (Weideman-Trefethen 2007; Lopez-Fernandez-Palencia 2004)
Sectorial Operators And Quadrature: for F(s) = (s*I - A)**(-1) with A sectorial, trapezoid on a Hankel-type contour gives f(t) = e**(t*A) up to error O(e**(-c*N)) in operator norm with c depending on the sector angle (Lopez-Fernandez-Palencia); basis of exponential integrators for parabolic PDEs
Contour Integral Method For Matrix Exponential: e**(t*A)*b ~ (1/(i*N))*sum_k z_k'*e**(z_k*t)*(z_k*I - A)**(-1)*b on the optimised contour, N shifted linear solves with complex shifts that are independent and parallel; the error is geometric in N when the spectrum of A lies in the region enclosed by the contour
Rational Approximation Equivalence: the N-point contour trapezoid is the same as using the partial fraction form of a (N-1, N) rational approximant of e**z, so Talbot, Cauchy contour and CF methods are variants of rational approximation (Trefethen-Weideman-Schmelzer 2006)

Real-Axis Methods:

Post-Widder Formula: f(t) = lim_(k->inf) ((-1)**k/k!)*(k/t)**(k+1)*F**(k)(k/t); convergence is only O(1/k) so accuracy 1e-3 needs k about 1000 and the derivatives are unstable numerically
Post-Widder First Order Error: f_k(t) = f(t) + (1/k)*(t**2*f''(t)/2 + t*f'(t)) + O(1/k**2) (check: for F = 1/(s + 1), f_k(1) = (1 + 1/k)**(-(k+1)) gives 0.3505, 0.3661, 0.36770 at k = 10, 100, 1000 against e**(-1) = 0.367879, first order prediction -0.5*f/k)
Post-Widder Applied To e**(-a*t): f_k(t) = (1 + a*t/k)**(-(k+1)) exactly, so the relative error at fixed t is about (a**2*t**2/2 - a*t)/k, a sign that depends on a*t compared to 2
Gaver Functional: f_n(t) = n*ln(2)/t*binomial(2*n, n)*sum_(k=0..n) (-1)**k*binomial(n, k)*F((n + k)*ln(2)/t) with error expansion in powers of 1/n (measured n = 10 gives 0.34840 for e**(-1) = 0.36788)
Stehfest Weights Small Cases: N = 6: V = (1, -49, 366, -858, 810, -270); N = 10: V = (1/12, -385/12, 1279, -46871/3, 505465/6, -473915/2, 1127735/3, -1020215/3, 328125/2, -65625/2); sum V_k = 0 in both cases (verified exactly)
Stehfest Weight Growth (verified exactly): max abs(V_k) = 858 (N = 6), 18730 (N = 8), 3.76e5 (N = 10), 8.0e6 (N = 12), 1.7e8 (N = 14), 3.6e9 (N = 16), roughly 10**(0.6*N)
Stehfest Double Precision Measured: for F = 1/(s + 1) at t = 1 the error is 5.0e-3, 9.1e-5, 1.0e-5, 9.5e-7, 1.4e-6 for N = 6, 10, 12, 14, 18, so the best N in double precision is about 14 and the error then rises through round-off
Stehfest Multiple Precision Measured: for F = 1/(s**2 + 1) at t = 3 with 60 digit arithmetic the value of sin(3) = 0.14112000806 is approximated by 0.0320 (N = 12), 0.14241 (N = 20), 0.1411250 (N = 30), 0.14112000865 (N = 40), showing that oscillatory f needs large N and high precision (about 0.6*N plus target digits)
Stehfest For Oscillatory Functions: the real sampling points k*ln(2)/t probe F far from poles at +-i*omega, so the order N needed grows with omega*t, and with working precision about 0.6*N plus target digits
Gaver-Wynn-Rho (Abate-Valko 2004): form Gaver functionals G_n(t) for n = 1..M with multiple precision arithmetic (about 2*M digits), then apply Wynn's rho algorithm rho_(k+1)**(n) = rho_(k-1)**(n+1) + k/(rho_k**(n+1) - rho_k**(n)) and take the even column; uses only real evaluations of F
Gaver-Wynn-Rho Measured Accuracy: with M = 16 and 80 digit arithmetic the error for e**(-t) at t = 1 is 2e-17 (double precision limit of the reference) and for sin(t) at t = 3 it is 8e-9, much better than Stehfest of comparable cost
Gaver-Wynn-Rho Precision Rule: roughly 2 digits of working precision per term M are needed; with fewer digits the rho recursion divides by cancelled differences and diverges
Real Axis Methods And Analyticity: all real-axis methods assume f is smooth (analytic near t) and have exponentially growing weights, so they fail for f with discontinuities or oscillations unless extended precision and very large order are used
Zakian Method: f(t) ~ -(2/t)*Re(sum_(j=1..n/2) k_j*F(z_j/t)) with z_j and k_j the upper half plane poles and residues of the [n-1/n] Pade approximant of e**z (n even and f real), the same as the Pade pole formula above (Zakian 1969); measured 1e-8 to 1e-12 in double precision for e**(-t) with n = 6 to 10, and unreliable for oscillatory or non-smooth f

Laguerre And Weeks Expansions:

Laguerre Transform Pair: L{e**(-b*t)*L_n(2*b*t)}(s) = (s - b)**n/(s + b)**(n+1) for Re(s) > -b (verified numerically for b = 1.3, s = 2.1, n = 4: 9.009e-4 from midpoint quadrature (h = 1e-3) against 9.015e-4 exact)
Weeks Method (Weeks 1966): f(t) = e**(sigma*t)*sum_(n>=0) a_n*e**(-b*t)*L_n(2*b*t), with Laguerre polynomials L_n; the series converges when F is analytic in Re(s) > sigma - epsilon and the coefficients decay geometrically
Weeks Coefficients: F(s) = sum_n a_n*(s - sigma - b)**n/(s - sigma + b)**(n+1) and with w = (s - sigma - b)/(s - sigma + b) one has 1/(s - sigma + b) = (1 - w)/(2*b), so sum_n a_n*w**n = (2*b/(1 - w))*F(sigma + b*(1 + w)/(1 - w)), i.e. a_n are the Taylor coefficients of this Moebius transformed function at w = 0 (exact check: F = 1/(s + 1), sigma = 0, b = 1 gives a_0 = 1 and a_n = 0 for n >= 1)
Weeks Parameters: sigma is placed at or slightly above the abscissa of convergence and b is a scale chosen to bound the growth of the coefficients (Weideman 1999 selects sigma and b by minimising a bound on the truncation and aliasing error); the a_n are computed by an FFT over a circle of radius r < 1 in the w plane
Weeks Error: the truncation error after N terms is dominated by e**(sigma*t)*sum_(n>N) abs(a_n) and aliasing of the FFT; geometric convergence for f analytic and with exponential decay, divergence or slow convergence for f with singularities in t, discontinuities or non-analytic points
Laguerre Basis Orthogonality: integral(0..inf) e**(-x)*L_m(x)*L_n(x) dx = delta_mn, so a_n = 2*b*integral(0..inf) f(t)*e**(-(sigma + b)*t)*L_n(2*b*t) dt for f*e**(-sigma*t) expanded in e**(-b*t)*L_n(2*b*t) (derived by multiplying by e**(b*t) and using the orthogonality weight e**(-2*b*t))
Keilson-Nunn Laguerre Inversion: with b = 1/2 and sigma = 0 the pair is L{e**(-t/2)*L_n(t)} = (s - 1/2)**n/(s + 1/2)**(n+1), the basis for fast approximation of probability densities of waiting time distributions
Weeks Failure: the series converges geometrically only if F(sigma + b*(1 + w)/(1 - w))*2*b/(1 - w) is analytic in the unit disc of w; singularities of F to the right of sigma or non-analytic f (kinks, jumps) slow the convergence to algebraic

Numerical Laplace Inversion Comparison Table:

| method | nodes, cost and accuracy (measured where stated) |
|---|---|
| **Contour methods** | |
| Fixed Talbot | complex nodes, M evaluations, 3e-12 (M = 16) for e**(-t), fails near jumps and for t < delay |
| Optimised Talbot (Weideman) | N nodes, error 3.89**(-N), 2.7e-15 at N = 24 |
| Parabolic (Weideman-Trefethen) | N nodes, error 2.85**(-N) |
| Hyperbolic | N nodes, error e**(-c*N) |
| **Fourier series methods** | |
| Euler (Abate-Whitt) | 27 evaluations, 1e-8, jump error up to 1e-1 |
| Crump with epsilon | variable number of terms, accelerates alternating series |
| de Hoog | 2*M + 1 evaluations, robust for oscillation |
| **Real axis methods** | |
| Stehfest | N real evaluations, best double precision N about 14 (1e-6) |
| Gaver-Wynn-Rho | 2*M real evaluations, 2*M digit precision, 1e-9 and better |
| Post-Widder | derivatives, O(1/k) |
| **Series methods** | |
| Weeks | Laguerre series, analytic F in half plane needed |
| Zakian (Pade poles) | n complex nodes, 1e-6 to 1e-12 for smooth f |
| CME | fixed coefficients, orders up to hundreds, tolerant of jumps |

==================== NUMERICAL INVERSE MELLIN HANKEL AND Z TRANSFORMS ====================

Inverse Mellin Z And Hankel Numerics:

Inverse Mellin Trapezoid: f(x) = (1/(2*pi))*integral(R) M(c + i*y)*x**(-c - i*y) dy ~ (h/(2*pi))*sum_n M(c + i*n*h)*x**(-c - i*n*h) on a line c inside the strip of analyticity; for M = Gamma(s), c = 1, x = 0.8, h = 0.05 and abs(y) <= 30 the result 0.449328964117 matches e**(-0.8) to 3e-16 (measured)
Inverse Mellin Aliasing Error: the trapezoid sum with step h equals sum_(k in Z) f(x*e**(2*pi*k/h))*e**(2*pi*k*c/h) (Poisson summation in ln x), so the error is controlled by f at the points x*e**(+-2*pi/h) and h about 0.5 already suffices for fast decaying f
Inverse Mellin Truncation Error: the truncation of the vertical line at abs(y) <= Y has error governed by the decay of M(c + i*y), exponential for analytic f (Gamma(c + i*y) ~ e**(-pi*abs(y)/2)) and algebraic when f has a jump or singularity at a finite x
Mellin Inversion By Residues: for meromorphic M closing the contour left gives f(x) = sum of residues of M(s)*x**(-s) at the poles s_k (power-log series at x -> 0), closing right (x > 1 for transforms decaying right) gives the series for x -> inf with signs reversed
Mellin As Laplace In Log Time: M[f](s) = L{f(e**(-t))}(s) so any numerical inverse Laplace method (Talbot, Euler, Weeks) inverts a Mellin transform after the substitution x = e**(-t), with the Bromwich line replaced by Re(s) = c in the fundamental strip
Mellin Convolution Inversion (Deconvolution In Log Scale): the multiplicative deconvolution f * g = h is solved by M[f] = M[h]/M[g], the logarithmic grid FFT version of ordinary deconvolution; ill-posed where M[g](c + i*y) decays (for g = exp(-x) the decay is like e**(-pi*abs(y)/2))
Inverse Hankel Transform: f(r) = integral(0..inf) F(k)*J_mu(k*r)*k dk with the same kernel as the forward transform (self reciprocal), valid for mu > -1/2 and f piecewise smooth with integral abs(f)*sqrt(r) dr < inf
Inverse Hankel By FFTLog: the same algorithm as forward FFTLog with the roles of r and k exchanged; the round trip is exact up to the periodic wrap-around and ringing errors of the log grid, so the grid must extend until the function has decayed at both ends
Inverse Hankel By Ogata: the Ogata quadrature of the previous part applies to the inverse integral directly (self reciprocal kernel), with exponentially small error in 1/h for analytic F
Inverse Quasi-Discrete Hankel: since Y**2 = I (up to 1.5e-6 in the N = 6 measured case) the inverse transform of the QDHT is the QDHT itself with samples exchanged and the scalings R and V
Inverse Spherical Bessel Transform: f(r) = (2/pi)*integral(0..inf) F(k)*j_l(k*r)*k**2 dk when F(k) = integral f(r)*j_l(k*r)*r**2 dr, computed by FFTLog with mu = l + 1/2 and an extra power of r**(-1/2)
Inverse Z-Transform By Circle Trapezoid: for X(z) analytic in abs(z) > R_0 and r > R_0 the coefficients are x_n ~ (r**n/N)*sum_(k=0..N-1) X(r*e**(2*pi*i*k/N))*e**(2*pi*i*k*n/N) for 0 <= n < N; the aliasing error is sum_(m>=1) x_(n+m*N)*r**(-m*N) so decaying sequences need r = 1 or slightly above the largest pole modulus
Z Inversion Test: for X(z) = 1/(1 - a/z), a = 0.5, N = 64, r = 1: the computed x_0, x_3, x_10 are 1, 0.125 and 0.0009765625 to 1e-15 (exact a**n; aliasing a**(n + 64) is below 1e-19)
Z Inversion For Generating Functions Of Probabilities (Abate-Whitt 1992): for sequences with abs(x_n) <= 1 use radius r < 1 with r**N = eps so that the aliasing error is at most eps/(1 - eps), at the price of amplifying round-off by r**(-n) <= 1/eps for n < N
Z Inversion By Rational Fitting: the Hankel matrix of samples has rank equal to the McMillan degree for a rational X(z) (Kronecker theorem), so inverse Z can be done exactly from 2*m samples by Prony or Ho-Kalman realization; noise reveals itself in the singular value gap
Inverse Z By Partial Fractions Numerically: roots of the denominator by a companion matrix eigenvalue solve, residues from X(z)*(z - z_k)/z at the roots; repeated or clustered poles make the partial fraction expansion ill-conditioned
Inverse Z By Power Series Division: x_n by long division of the numerator by the denominator is an O(n*M) recursion x_n = (b_n - sum_(j=1..M) a_j*x_(n-j))/a_0, numerically unstable for poles outside the unit circle, stable for stable causal systems
Inverse Fractional Powers: the transform (1 - z**(-1))**alpha has coefficients (-1)**n*binomial(alpha, n) = Gamma(n - alpha)/(Gamma(-alpha)*Gamma(n + 1)) obtained by the recurrence w_n = w_(n-1)*(n - 1 - alpha)/n, used for Grunwald-Letnikov fractional derivatives
Inverse Discrete Hankel (Bessel) Series: the Fourier-Bessel coefficients c_k = 2/(a**2*J_(nu+1)(j_k)**2)*integral(0..a) f(r)*J_nu(j_k*r/a)*r dr invert the series f(r) = sum_k c_k*J_nu(j_k*r/a) on (0, a), whose zeros j_k are spaced asymptotically by pi
Mellin-Barnes Numerical Inversion: integrals (1/(2*pi*i))*integral Gamma(a + s)*Gamma(b - s)*x**(-s) ds (confluent hypergeometric type) converge fast on a straight line since the integrand decays like e**(-pi*abs(y)), and are evaluated by the trapezoid rule

Abel Power Law Pair: for f(r) = r**(-p), p > 1, the Abel transform is F(y) = sqrt(pi)*Gamma((p - 1)/2)/Gamma(p/2)*y**(1 - p) (verified for p = 2 by F(y) = pi/y with f = r**(-2): integral 2*r**(-1)/sqrt(r**2 - y**2) dr = pi/y)
Abel Transform Of A Compact Profile: for f(r) = (1 - r**2)**(m) on r <= 1 the Abel transform is F(y) = sqrt(pi)*Gamma(m + 1)/Gamma(m + 3/2)*(1 - y**2)**(m + 1/2)

Abel Inversion Numerics Table:

| method | formulation, cost and error behaviour |
|---|---|
| **Direct inversion** | |
| Integral formula after smoothing F | f(r) = -(1/pi)*integral(r..inf) F'(y)/sqrt(y**2 - r**2) dy, exact; the substitution y = sqrt(r**2 + u**2) removes the endpoint singularity (measured 15 digits for the Gaussian) |
| Onion peeling | back substitution on shells, noise amplified toward r = 0 |
| **Basis expansion** | |
| Gaussian basis f = sum c_j*exp(-r**2/sigma_j**2) | Abel transform closed form, ill-posedness handled by choice of sigma_j |
| Fourier-Bessel (BASEX) | Abel transform of basis functions analytic, regularised least squares |
| **Spectral** | |
| Hankel-Fourier cycle | 1D FFT of the projection then Hankel transform, stable but needs FFTLog or QDHT |
| Abel-Hankel by Mellin | exact power law pairs, f = r**(-p) <-> F = sqrt(pi)*Gamma((p - 1)/2)/Gamma(p/2)*y**(1-p) for p > 1 |


==================== DECONVOLUTION AND ILL-POSED INVERSE PROBLEMS ====================

Ill-Posed Problem Theory Rules:

Hadamard Well-Posedness: a problem A*x = y is well-posed if a solution exists, is unique and depends continuously on y; for compact A between infinite dimensional Hilbert spaces the inverse of A is unbounded so the problem is ill-posed
Singular Value Expansion: a compact operator has A*x = sum_j sigma_j*<x, v_j>*u_j with sigma_j -> 0, and the generalised (Moore-Penrose) inverse A^+ y = sum_j (1/sigma_j)*<y, u_j>*v_j for y in the range of A plus its orthogonal complement
Picard Condition: y in range(A) if and only if sum_j abs(<y, u_j>)**2/sigma_j**2 < inf; coefficients abs(<y, u_j>) must decay faster than sigma_j for a solution to exist
Discrete Picard Plot: for discrete problems the singular values sigma_j, coefficients abs(u_j^T*b) and ratios abs(u_j^T*b)/sigma_j are plotted; the index where the ratios start to increase indicates the noise level and the truncation index of regularisation
Ill-Posedness Degree: singular values sigma_j ~ j**(-a) give mildly (polynomially) ill-posed problems (Radon, Abel, differentiation); sigma_j ~ e**(-c*j) severely ill-posed (backward heat equation, inverse Laplace, analytic continuation)
Regularisation Method Definition: a family R_lambda with R_lambda*y -> A^+ y as lambda -> 0 for y in the domain of A^+ and, with a parameter rule lambda(delta, y_delta), R_(lambda)*y_delta -> A^+ y as noise level delta -> 0
Bakushinskii Veto: no parameter choice rule that does not use the noise level delta can give a convergent regularisation for all ill-posed problems; heuristic rules (L-curve, GCV, quasi-optimality) cannot be convergent in the worst case
Filter Function Form: x_lambda = sum_j f_lambda(sigma_j)*(1/sigma_j)*<y, u_j>*v_j with filter f_lambda(sigma) in [0, 1]; the regularisation methods differ only in the filter
Tikhonov Filter: f_lambda(sigma) = sigma**2/(sigma**2 + lambda), x_lambda = (A^T*A + lambda*I)**(-1)*A^T*y = argmin norm(A*x - y)**2 + lambda*norm(x)**2 (verified for sigma = (1, 0.1, 0.01), data (1, 0.5, 0.3), lambda = 0.01: x = (0.9901, 2.5, 0.2970), filters (0.9901, 0.5, 0.0099))
Truncated SVD Filter: f_k(sigma_j) = 1 for j <= k and 0 otherwise, x_k = sum_(j<=k) (<y, u_j>/sigma_j)*v_j; discrete truncation, noise amplification at most 1/sigma_k
Landweber Filter: the iteration x_(k+1) = x_k + omega*A^T*(y - A*x_k), 0 < omega < 2/norm(A)**2, has x_k = sum (1 - (1 - omega*sigma_j**2)**k)/sigma_j*<y, u_j>*v_j (verified to 1e-15 on a diagonal example with sigma = (1, 0.1, 0.01), omega = 1, data (1, 0.5, 0.3): iterates (1, 0.05, 0.003) at k = 1 and (1, 0.4781, 0.02999) at k = 10 equal the filtered formula)
Showalter Asymptotic Regularisation: x'(t) = A^T*(y - A*x(t)), x(0) = 0 gives filter 1 - exp(-t*sigma**2), the continuous limit of Landweber with t = k*omega
Iterated Tikhonov: m steps x_(k+1) = argmin norm(A*x - y)**2 + lambda*norm(x - x_k)**2 give filter 1 - (lambda/(sigma**2 + lambda))**m, raising the saturation order of Tikhonov to m
Lavrentiev Regularisation: for self-adjoint positive semidefinite A use x_lambda = (A + lambda*I)**(-1)*y with filter sigma/(sigma + lambda); noise amplification 1/lambda instead of 1/sqrt(lambda) for Tikhonov
Spectral Cutoff Versus Smooth Filters: sharp truncation gives the lowest bias for a given amplification but produces Gibbs-type oscillation; Tikhonov and Landweber are smoother
Source Conditions: x^+ = (A^T*A)**mu*w with norm(w) bounded, mu > 0, expresses the smoothness of the solution relative to A; the larger mu the faster the rates of regularisation
Tikhonov Convergence Rate: under the source condition with 0 < mu <= 1 and lambda ~ delta**(2/(2*mu + 1)) the error satisfies norm(x_lambda - x^+) = O(delta**(2*mu/(2*mu + 1))); the rate saturates at mu = 1 with O(delta**(2/3)) even for smoother solutions
Landweber And TSVD Rates Without Saturation: with the discrepancy principle Landweber and TSVD attain O(delta**(2*mu/(2*mu + 1))) for every mu > 0
Morozov Discrepancy Principle: choose lambda such that norm(A*x_lambda - y_delta) = tau*delta with tau > 1 fixed; it gives optimal order O(delta**(2*mu/(2*mu + 1))) for Tikhonov only for 0 < mu <= 1/2 (saturating at O(delta**(1/2))), and the modified rules of Engl-Gfrerer extend this to mu <= 1
Discrepancy Principle For Iterative Methods: stop at the first k with norm(A*x_k - y_delta) <= tau*delta; the stopping index k(delta) grows like delta**(-2/(2*mu + 1)) for Landweber under the source condition
Morozov Worked Example: A diagonal with sigma_i = i**(-2) (i = 1..30), x_i = i**(-1.5), Gaussian noise of 1e-3 per component (norm delta = 5.5e-3): Morozov gives lambda = 1.2e-3 with error 0.133, the optimal lambda = 3.2e-4 gives 0.122, unregularised inversion gives error 1.96 (measured)
GCV Worked Example: the same example gives lambda = 1.8e-4 and error 0.133 for generalised cross validation, TSVD with k = 5 and k = 8 has error 0.131 and 0.132 (k = 20: 0.98, k = 30: 1.96), showing the instability of truncation indices above the noise level (measured)
L-Curve Criterion (Hansen): plot log norm(A*x_lambda - y) against log norm(x_lambda) and take the point of maximum curvature as lambda; on the same example the corner gives lambda = 5.6e-5 and error 0.203, worse than Morozov and GCV (measured), and Hanke showed that the L-curve method does not converge in general
L-Curve Shape: the curve is L shaped when the Picard condition holds, with the vertical branch for small lambda (noise dominated, norm of x grows) and the horizontal branch for large lambda (over-smoothing), corner at the balance
Generalised Cross Validation (Wahba): choose lambda minimising GCV(lambda) = norm(A*x_lambda - y)**2/(trace(I - A*A_lambda^#))**2, which does not require delta; can fail with correlated noise or when the minimum is flat
Quasi-Optimality Criterion: choose the lambda_k from a geometric sequence minimising norm(x_(lambda_(k+1)) - x_(lambda_k)); heuristic, convergence for suitably structured noise
Tikhonov With Differential Penalty: min norm(A*x - y)**2 + lambda*norm(L*x)**2 with L a derivative operator (smoothness prior), solved via generalised SVD or standard form transformation; the null space of L is not penalised
Generalised SVD: for the pair (A, L) there are U, V, X with U^T*A*X = diag(c_i), V^T*L*X = diag(s_i), c_i**2 + s_i**2 = 1, and the Tikhonov filter factors are c_i**2/(c_i**2 + lambda*s_i**2) with generalised singular values gamma_i = c_i/s_i
Brakhage nu-Methods: semi-iterative methods built from Jacobi polynomials reach the qualification of Landweber with the square root of the number of iterations (k**2 acceleration of the filter), converging in O(delta**(-1/(2*mu + 1))) iterations
Conjugate Gradient On Normal Equations (CGNE, CGLS): the iterates x_k minimise the residual norm over the Krylov space K_k(A^T*A, A^T*y); the filter is a polynomial of degree k, regularisation by early stopping with the discrepancy principle, typically far fewer iterations than Landweber (Hanke)
Lanczos Bidiagonalisation (LSQR): the same Krylov iterates computed through A*P_k = Q_(k+1)*B_k with B_k lower bidiagonal; semiconvergence appears as the error decreases then increases
Semiconvergence: for noisy data the error of iterative regularisation decreases until the noise component is amplified, so the iteration index is the regularisation parameter and must be chosen by a stopping rule
Hybrid Regularisation: combine Lanczos bidiagonalisation with Tikhonov on the projected problem, selecting lambda by GCV or the discrepancy principle on the small problem (Hansen, O'Leary)
Noise Amplification Bound: for Tikhonov the worst case amplification is 1/(2*sqrt(lambda)) and for TSVD 1/sigma_k; error bound norm(x_lambda(y_delta) - x_lambda(y)) <= delta/(2*sqrt(lambda))
Total Error Splitting: norm(x_lambda^delta - x^+) <= norm(x_lambda - x^+) (approximation error, increasing in lambda) + delta/(2*sqrt(lambda)) (data error, decreasing in lambda); balancing the two gives the optimal lambda
Mollification And Backus-Gilbert: Backus-Gilbert chooses averaging kernels K(r, r') = sum_i a_i(r)*g_i(r') minimising the width of the resolution kernel under a variance constraint for the estimate at r; trade-off between resolution and noise at each point
Convergence Of Regularised Solutions In Bayesian Setting: with Gaussian prior N(0, tau**2*I) and noise N(0, sigma**2*I) the posterior mean equals the Tikhonov solution with lambda = sigma**2/tau**2 and the posterior covariance is (A^T*A/sigma**2 + I/tau**2)**(-1)

Deconvolution Rules:

Convolution Model: y = h * x + noise, with Fourier transform y_hat = h_hat*x_hat + noise_hat; direct division x_hat = y_hat/h_hat amplifies noise wherever abs(h_hat) is small
Gaussian Blur Amplification: for h a Gaussian of standard deviation s the transfer function is e**(-s**2*omega**2/2), so the inverse amplifies frequency omega by e**(s**2*omega**2/2): severely ill-posed
Wiener Deconvolution Filter: W(omega) = conj(h_hat)*S_x/(abs(h_hat)**2*S_x + S_n) minimises the mean square error for stationary signal and noise with power spectra S_x and S_n; it is Tikhonov regularisation with lambda = S_n/S_x in the frequency domain
Wiener Filter Special Cases: S_n/S_x constant gives W = conj(h_hat)/(abs(h_hat)**2 + K) (constant K regularisation); K -> 0 recovers inverse filtering
Van Cittert Iteration: x_(k+1) = x_k + (y - h*x_k), the Landweber iteration for convolution with omega = 1, converging for h_hat in (0, 2) (positive definite blurs); with a positivity projection it is the Jansson method
Richardson-Lucy Deconvolution: x_(k+1) = x_k*((y/(h*x_k)) * h_flipped) for y, h >= 0, equal to ML-EM for Poisson noise; conserves total flux, positivity, and converges to the ML solution which is noisy (stop early)
Richardson-Lucy Variants: damped RL with a threshold on the correction, Bayesian RL with a total variation penalty (Dey et al.), and acceleration by vector extrapolation (Biggs-Andrews)
Blind Deconvolution Ambiguities: y = h * x determines (h, x) only up to a scale factor, a shift and for general kernels, other ambiguities; priors (sparsity of gradients, positivity, support) are needed
CLEAN Algorithm (Hogbom 1974): iteratively locate the peak of the residual image, subtract a fraction gamma (loop gain, 0.1) of the point spread function there and record a delta component; a greedy matching pursuit for sparse sources convolved with a known point spread function
Deconvolution With Boundary Conditions: using periodic, zero or reflective boundary conditions turns the blur matrix into circulant, Toeplitz or Toeplitz-plus-Hankel structure diagonalised by FFT, DST or DCT (Ng-Chan-Tang); wrong boundary conditions cause ringing at the borders
Sparse Deconvolution By L1: min 1/2*norm(h*x - y)**2 + lambda*norm(x)_1 produces spike trains from reflectivity series, solved by ISTA or FISTA; for ultrasound and seismic data
Deconvolution Of Exponential Mixtures: inverting sums of exponentials (the Laplace transform of a spectral density) is severely ill-posed since sigma_j decays geometrically; typical NMR relaxometry uses NNLS with regularisation (CONTIN of Provencher with a second-derivative penalty)

Variational Regularisation Rules:

Total Variation (ROF) Model: min_u (1/2)*norm(u - f)_2**2 + lambda*TV(u) with TV(u) = integral abs(grad u) (Rudin-Osher-Fatemi 1992); unique minimiser for any f in L2 and the data fidelity strongly convex
ROF Optimality And Dual: the dual problem is min over p with abs(p) <= 1 of (1/2)*norm(f - lambda*div(p))**2 and the primal solution is u = f - lambda*div(p) (Chambolle 2004)
ROF Plateau Shift In 1D: for a piecewise constant signal f = (0, 0, 1, 1) with lambda = 0.2 the minimiser is (0.1, 0.1, 0.9, 0.9) (each plateau of length m moves lambda/m toward the other, checked by Chambolle-Pock to 1e-15); a bump of height h and width m shrinks by 2*lambda/m since it has two jumps
ROF Disc Contrast Loss: for the indicator of a disc of radius R times height h the minimiser is (h - 2*lambda/R)_+ on the disc (shift lambda*Per/Area) and a thin feature vanishes entirely if h*R <= 2*lambda (Strong-Chan, Meyer), the loss of contrast of TV denoising
TV Coarea Formula: TV(u) = integral(R) Per({u > t}) dt, so ROF decouples into a family of problems on level sets (Chambolle, Darbon-Sigelle); piecewise constant output and staircasing
Staircasing Effect: TV denoising of a smooth ramp produces piecewise constant plateaus (staircase) because the TV penalty is the same for any monotone profile of the same total variation
Huber-ROF And Isotropic Versus Anisotropic TV: replacing abs by a Huber function (quadratic below threshold) smooths plateaus; isotropic TV integral norm(grad u)_2 is rotation invariant while anisotropic integral norm(grad u)_1 favours axis aligned edges
Total Generalised Variation (Bredies-Kunisch-Pock 2010): TGV_alpha**2(u) = sup over v of integral u*div**2 v with abs(v) <= alpha_0, abs(div v) <= alpha_1 interpolates between first and second derivative penalties and removes staircasing for piecewise affine solutions
Meyer G-Norm Model: min norm(u)_TV + lambda*norm(f - u)_G with G dual to BV is better at capturing oscillatory textures in v = f - u than the L2 fidelity
Chambolle Projection Algorithm: p_(n+1) = (p_n + tau*grad(div(p_n) - f/lambda))/(1 + tau*abs(grad(div(p_n) - f/lambda))) converges for tau <= 1/8 (Chambolle 2004) and returns u = f - lambda*div(p)
Nonlinear Tikhonov In Banach Spaces: min norm(A*x - y)**2 + lambda*R(x) with R convex (TV, L1, entropy); convergence rate in the Bregman distance D_R(x_lambda, x^+) = O(delta) under the variational source condition (Burger-Osher 2004)
Proximal Operator: prox_(lambda*f)(x) = argmin_y f(y) + norm(y - x)**2/(2*lambda), well defined for proper closed convex f and firmly nonexpansive; prox of abs(x) is the soft threshold sign(x)*max(abs(x) - lambda, 0)
Moreau Decomposition: x = prox_(lambda*f)(x) + lambda*prox_(f*/lambda)(x/lambda) with f* the convex conjugate; projections onto the unit ball dual to norms follow
Proximal Operators Table Entries: prox of lambda*norm(x)_2 is (1 - lambda/norm(x))_+*x (block soft threshold); prox of the indicator of a convex set C is the projection P_C; prox of the nuclear norm is singular value thresholding (Cai-Candes-Shen)
Forward-Backward Splitting: x_(k+1) = prox_(t*g)(x_k - t*grad f(x_k)) for min f + g with f L-smooth, step t <= 1/L; iterates converge weakly to a minimiser and the objective gap is O(1/k)
ISTA And FISTA: for min 1/2*norm(A*x - b)**2 + lambda*norm(x)_1 with L = norm(A)**2, ISTA x_(k+1) = soft(x_k - A^T*(A*x_k - b)/L, lambda/L) gives F(x_k) - F* <= L*norm(x_0 - x*)**2/(2*k); FISTA with momentum t_(k+1) = (1 + sqrt(1 + 4*t_k**2))/2 gives F(x_k) - F* <= 2*L*norm(x_0 - x*)**2/(k + 1)**2 (Beck-Teboulle 2009)
Douglas-Rachford Splitting: for min f + g the iteration z_(k+1) = z_k + prox_(t*f)(2*prox_(t*g)(z_k) - z_k) - prox_(t*g)(z_k) converges for any t > 0 to a point whose prox_(t*g) is a minimiser
Chambolle-Pock Primal-Dual: for min_x F(K*x) + G(x): y_(n+1) = prox_(sigma*F*)(y_n + sigma*K*x_bar_n), x_(n+1) = prox_(tau*G)(x_n - tau*K^T*y_(n+1)), x_bar_(n+1) = 2*x_(n+1) - x_n, converges when sigma*tau*norm(K)**2 < 1 with an ergodic O(1/N) rate (O(1/N**2) when G is uniformly convex)
Chambolle-Pock For ROF: with K = gradient (norm(K)**2 <= 8 in 2D, 4 in 1D) F* the indicator of the ball abs(p) <= lambda and G(u) = norm(u - f)**2/2 the updates are the projection p <- clip(p + sigma*K*u_bar, -lambda, lambda) and u <- (u - tau*K^T*p + tau*f)/(1 + tau) (measured on the 4 point example: converges to (0.1, 0.1, 0.9, 0.9) with sigma = tau = 0.49)
ADMM: for min f(x) + g(z) subject to A*x + B*z = c iterate x-minimisation of the augmented Lagrangian, z-minimisation, y <- y + rho*(A*x + B*z - c); converges for closed proper convex f, g with ergodic O(1/k) rate (Boyd et al. 2011; equivalent to Douglas-Rachford on the dual, Gabay 1983)
ADMM For The Lasso: x-update (A^T*A + rho*I)**(-1)*(A^T*b + rho*(z - u)), z-update soft(x + u, lambda/rho), u-update u + x - z; with the Cholesky factor cached each iteration costs O(n**2)
ADMM Parameter And Stopping: rho balances primal and dual residuals; adapt rho by residual balancing (multiply or divide by 2 when one residual is 10 times larger than the other); stop when both residual norms are below eps_abs*sqrt(n) + eps_rel*max norm
Primal-Dual Hybrid Gradient Versus ADMM: PDHG (Chambolle-Pock) needs only the operator K and its adjoint while ADMM needs linear solves with K^T*K; PDHG is the preference for large imaging problems with operators defined implicitly
Condat-Vu Splitting: min f(x) + g(x) + h(K*x) with f smooth: x_(n+1) = prox_(tau*g)(x_n - tau*(grad f(x_n) + K^T*y_n)), y_(n+1) = prox_(sigma*h*)(y_n + sigma*K*(2*x_(n+1) - x_n)) converging if 1/tau - sigma*norm(K)**2 >= L/2
Iteratively Reweighted Least Squares: for L1 type penalties solve weighted L2 problems with weights 1/max(abs(x_k), eps), converging linearly under restricted isometry conditions (Daubechies et al. 2010)
Sparsity Regularisation Theory: for A with coherent columns minimise norm(x)_1 subject to norm(A*x - y)_2 <= delta; recovery of s-sparse x is stable under the restricted isometry property
Mutual Coherence Condition: if x has s nonzeros with s < (1 + 1/mu)/2 where mu = max_(i != j) abs(a_i^T*a_j) for unit columns then x is the unique sparsest solution and basis pursuit recovers it (Donoho-Elad 2003)
Restricted Isometry Property And Basis Pursuit Denoising: if delta_2s < sqrt(2) - 1 then the solution x# of min norm(x)_1 s.t. norm(A*x - y)_2 <= eps satisfies norm(x# - x)_2 <= C_0*norm(x - x_s)_1/sqrt(s) + C_1*eps (Candes 2008)
RIP Random Matrices: Gaussian or Bernoulli m x N matrices satisfy the RIP with high probability for m >= C*s*log(N/s)
Null Space Property: every s-sparse x is the unique minimiser of norm(z)_1 subject to A*z = A*x iff norm(v_S)_1 < norm(v_(S^c))_1 for all v in ker(A) and index sets S of size at most s
LARS Homotopy Path: the lasso solution path x(lambda) is piecewise linear in lambda with finitely many breakpoints, and the least angle regression algorithm computes the entire path at the cost of one ordinary least squares fit (Efron et al. 2004)
Iterative Hard Thresholding: x_(k+1) = H_s(x_k + A^T*(y - A*x_k)) with H_s keeping the s largest entries; converges to a stable solution if norm(A)_2 < 1 and delta_3s < 1/sqrt(32) (Blumensath-Davies)
Orthogonal Matching Pursuit And CoSaMP: greedy support selection with least squares refit at each step; recovery guarantees under RIP (delta_(s+1) < 1/(sqrt(s) + 1) for OMP) 
Bayesian Inverse Problem (Stuart 2010): posterior measure mu_y has density with respect to the prior mu_0 given by exp(-Phi(x; y))/Z with Phi the data misfit (negative log likelihood); under Lipschitz continuity of Phi the posterior is Lipschitz continuous in the data in the Hellinger distance
Linear Gaussian Posterior: prior N(m_0, C_0), noise N(0, Gamma), the posterior is N(m_post, C_post) with C_post = (A^T*Gamma**(-1)*A + C_0**(-1))**(-1) and m_post = m_0 + C_0*A^T*(A*C_0*A^T + Gamma)**(-1)*(y - A*m_0)
MAP Estimator And Regularisation: the MAP estimate minimises norm(A*x - y)**2/(2*sigma**2) + (-log prior); Gaussian prior gives Tikhonov, Laplace prior gives L1, TV prior gives ROF, with the caveat that TV and L1 priors are not discretisation invariant (Lassas-Siltanen 2004) and their MAP estimate is not the posterior mean
Preconditioned Crank-Nicolson (pCN) MCMC: proposal v = sqrt(1 - beta**2)*u + beta*xi with xi ~ N(0, C_0), accept with probability min(1, exp(Phi(u) - Phi(v))); acceptance rate independent of the discretisation dimension (Cotter-Roberts-Stuart-White 2013)
Maximum Entropy Regularisation: min sum_i (x_i*ln(x_i/m_i) - x_i + m_i) subject to norm(A*x - y)**2 <= chi**2 yields positive x with x_i = m_i*exp(-(A^T*lambda)_i) from the Lagrangian condition (Skilling-Bryan; Jaynes)
Maximum Entropy For Spectral Data: the MaxEnt solution chooses the flattest positive spectrum compatible with the data and the prior default model m; the prior default model m introduces a bias in poorly determined directions
Kullback-Leibler Fidelity: for Poisson data the negative log-likelihood is sum_i (y_i*ln(y_i/(A*x)_i) - y_i + (A*x)_i) (Csiszar divergence) leading to the EM iteration
Sparse Bayesian Learning: hierarchical prior x_i ~ N(0, gamma_i) with hyperparameters estimated by evidence maximisation gives sparse posterior means and automatic relevance determination (Tipping 2001)
Ensemble Kalman Inversion: particles u_j updated by u_j <- u_j + C_up*(C_pp + Gamma)**(-1)*(y_j - G(u_j)) with sample covariances; derivative free iterative regularisation equal to Landweber-type in the linear case (Iglesias et al. 2013)
Learned Iterative Soft Thresholding (LISTA, Gregor-LeCun 2010): unroll x_(k+1) = soft(W_e*y + S*x_k; theta) with learned W_e, S and theta over K layers, reaching ISTA accuracy with far fewer iterations
Plug-And-Play Priors: replace the prox of the regulariser in ADMM or forward-backward splitting by an off-the-shelf denoiser D_sigma; convergence is guaranteed when D_sigma is nonexpansive or a proximal map (Ryu et al. 2019; Venkatakrishnan et al. 2013)
Regularisation By Denoising (RED): the prior gradient is x - D(x); this is a true gradient only if D has a symmetric Jacobian and is locally homogeneous, a condition that many trained denoisers violate (Romano-Elad-Milanfar 2017; Reehorst-Schniter 2019)
Learned Primal-Dual (Adler-Oktem): unrolled primal-dual hybrid gradient with learned proximal steps over K iterations; trained end to end on tomography data and shown to beat filtered backprojection and TV
Deep Image Prior: the solution is x = f_theta(z) with a fixed random z and a convolutional network f_theta fitted to the single measurement; early stopping acts as regulariser since noise is fitted last (Ulyanov et al.)
Robustness Failure Of Learned Inverse Operators: a trained network that approximates A**(-1) on a training manifold can have unbounded Lipschitz constant off the manifold; adversarial perturbations of y produce large errors, in agreement with the unbounded inverse (Antun et al. 2020)

Wavelet-Vaguelette Decomposition Rules:

Wavelet-Vaguelette Decomposition (Donoho 1995) (part 3 view): for a homogeneous operator K of degree beta (K psi_(j,k) of size 2**(-j*beta)) there are vaguelettes u_(j,k) and quasi singular values kappa_j ~ 2**(-j*beta) with K*psi_(j,k) = kappa_j*u_(j,k) and K^T*v_(j,k) = kappa_j*psi_(j,k), so f = sum_(j,k) kappa_j**(-1)*<K*f, v_(j,k)>*psi_(j,k)
WVD Estimator: from noisy data y = K*f + eps*noise compute beta_(j,k) = <y, v_(j,k)>/kappa_j and apply soft or hard thresholding at the level lambda_j = c*eps*sqrt(2*log n)/kappa_j (scale dependent thresholds increase with j)
WVD Rate For Besov Classes: for f in the Besov ball B**s_(p,q) and white noise level epsilon the minimax risk is of order epsilon**(4*s/(2*s + 2*beta + d)) in dimension d, attained by WVD thresholding up to logarithms; linear methods (Tikhonov, Wiener) are suboptimal when p < 2
Haar Integration Operator: for Kf(x) = integral(0..x) f(t) dt and Haar wavelets psi_(j,k)(x) = 2**(j/2)*psi(2**j*x - k) the image K*psi_(j,k) is a tent function of height 2**(-j/2)/2 and support 2**(-j), so beta = 1 and the quasi singular values are kappa_j ~ 2**(-j) (verified: K*psi_(0,0) has maximum 0.5 on [0, 1])
Haar Vaguelettes For Integration: the tent K*psi_(j,k) has L2 norm 2**(-j)/(2*sqrt(3)) (height 2**(-j/2)/2, base 2**(-j)) and its normalisation is the vaguelette u_(j,k), a localised function at scale 2**(-j)
Vaguelette-Wavelet Condition: u_(j,k) must be an almost orthogonal family (Riesz sequence up to a constant) with frame constants independent of j, a condition that holds for convolutions with kernels having controlled Fourier decay, Radon and Abel transforms
Abel Operator In WVD: the Abel transform has homogeneity beta = 1/2 so thresholds increase like 2**(j/2), consistent with the half order smoothing
Wavelet-Galerkin Regularisation By Scale Truncation: truncating the wavelet expansion at the finest scale J with 2**(J*beta)*delta of order one is the multiresolution analogue of truncated SVD and is optimal for smooth f
Shrinkage Optimality: soft thresholding at lambda_j = sigma_j*sqrt(2*log n) achieves risk within a factor 2*log n + 1 of the oracle projection risk (Donoho-Johnstone 1994)
Non-Linearity Advantage: for functions with discontinuities (Besov spaces with p < 2) wavelet shrinkage in the WVD is an order of magnitude better than any linear estimator in rate; for Sobolev classes (p = 2) the rates coincide
Curvelet Vaguelette And Shearlet Variants: curvelet-vaguelette decompositions (Candes-Donoho) treat operators acting on curved singularities, giving near optimal edge recovery for Radon inversion
Wavelet Deconvolution Of Boxcar (Johnstone-Kerkyacharian-Picard-Raimondo): for convolution with a boxcar of width sensitive to Diophantine properties, the wavelet-vaguelette ("WaveD") estimator achieves nearly minimax rates with scale dependent thresholds

Inverse Problem Method Comparison Table:

| method | key formula or property and measured behaviour |
|---|---|
| **Linear regularisation** | |
| Tikhonov | filter sigma**2/(sigma**2 + lambda), rate delta**(2*mu/(2*mu + 1)) up to mu = 1 |
| TSVD | hard cutoff, no saturation |
| Landweber | filter 1 - (1 - omega*sigma**2)**k, semiconvergence |
| CGLS, LSQR | Krylov, far fewer iterations than Landweber |
| Wiener deconvolution | Tikhonov with lambda = S_n/S_x |
| **Nonlinear regularisation** | |
| ROF total variation | edge preserving, plateau shift lambda*Per/Area |
| L1 and basis pursuit | sparsity, RIP guarantees |
| Maximum entropy | positivity, exponential form of solution |
| **Parameter choice** | |
| Morozov discrepancy | needs delta, error 0.133 in the worked example |
| GCV | no delta needed, 0.133 in the worked example |
| L-curve | heuristic, 0.203 in the worked example, not convergent in general |
| **Algorithms** | |
| ISTA and FISTA | O(1/k) and O(1/k**2) |
| Chambolle-Pock | ergodic O(1/N), O(1/N**2) with strong convexity |
| ADMM | ergodic O(1/k), linear solves |
| pCN MCMC | dimension independent acceptance |

==================== INVERTIBLE NETWORKS AND NORMALISING FLOWS ====================

Change Of Variables And Coupling Flow Rules:

Change Of Variables Formula: if z = f(x) with f a diffeomorphism and z ~ p_Z then x has density p_X(x) = p_Z(f(x))*abs(det(J_f(x))) with J_f the Jacobian matrix df/dx; equivalently log p_X(x) = log p_Z(f(x)) + log abs(det J_f(x))
Composition Of Flows: for f = f_K o .. o f_1 the log-determinant is the sum sum_k log abs(det J_(f_k)(x_(k-1))) and the Jacobians multiply; training maximises the exact log likelihood sum_i log p_X(x_i)
Sampling And Inversion: x = f**(-1)(z) with z ~ p_Z; the inverse Jacobian determinant is the reciprocal, abs(det J_(f**(-1))(z)) = 1/abs(det J_f(x))
Jacobian Determinant Cost: a dense Jacobian costs O(d**3) for the determinant, a triangular Jacobian O(d) (product of diagonal entries), which is the design principle of all practical flows
Diffeomorphism Requirement: a flow needs a bijective, differentiable map with differentiable inverse and nonvanishing Jacobian determinant; non-bijective layers (ReLU with zero slope, rank deficient linear layers) are not allowed
NICE Additive Coupling (Dinh-Krueger-Bengio 2014): split x = (x_1, x_2), y_1 = x_1, y_2 = x_2 + m(x_1) with arbitrary network m; inverse x_2 = y_2 - m(y_1) and the Jacobian is block triangular with determinant 1 (volume preserving)
NICE Final Scaling: a diagonal scaling layer exp(s)*x with learned s gives the model nontrivial volume changes with log-determinant sum_i s_i
RealNVP Affine Coupling (Dinh-Sohl-Dickstein-Bengio 2016): y_1 = x_1, y_2 = x_2*exp(s(x_1)) + t(x_1) with elementwise product; inverse x_2 = (y_2 - t(y_1))*exp(-s(y_1)); the Jacobian is triangular with log abs det = sum_j s(x_1)_j (verified: a two dimensional example with s(a) = 0.7*tanh(a), t(a) = a**2 - 0.2 at (0.4, -1.3): inverse error 2e-16 and finite difference determinant 1.304688 equals exp(s) = 1.304688)
Coupling Layers Need No Invertibility Of s And t: s and t may be arbitrarily complex networks (deep ResNets) because they only act on the conditioning half; the inverse never inverts them, so the cost of inversion equals the cost of the forward pass
Coupling Layer Jacobian Structure: J = [[I, 0], [dy_2/dx_1, diag(exp(s))]] so the dependence of y_2 on x_1 never enters the determinant, only the scale exp(s) of the transformed half
Stability Of Affine Coupling: unbounded s lets exp(s) overflow and makes the inverse ill conditioned; stabilise with s = scale*tanh(raw) or sigmoid parameterisation (Glow uses the sigmoid of raw + 2 to start near identity)
RealNVP Masks: checkerboard masks in space and channel-wise masks alternate between layers so that every dimension is transformed at least once per two layers; permutation or a learned 1x1 convolution mixes the dimensions between couplings
Squeeze And Multiscale: the squeeze operation reshapes an s x s x c tensor to s/2 x s/2 x 4c (exactly invertible and volume preserving) and at each scale half of the dimensions are factored out as latent variables with a conditional Gaussian prior (RealNVP, Glow)
Logit Preprocessing: for pixel data x in [0, 1] use y = logit(lambda + (1 - 2*lambda)*x), lambda = 0.05, with log-determinant log(1 - 2*lambda) - log(y_0*(1 - y_0)) so that the flow acts on an unbounded domain
Dequantisation: discrete data are made continuous by adding uniform noise u in [0, 1) to the integer pixel value; by Jensen the expected continuous log density E_u[log p(x + u)] is a lower bound on the discrete log likelihood log P(x); bits per dimension (data scaled to [0, 1]) = -log2(p)/D + 8, and variational dequantisation (Ho et al. 2019) learns the noise distribution to tighten the bound
Glow Actnorm (Kingma-Dhariwal 2018): per channel affine y = s*(x + b) with data dependent initialisation giving zero mean and unit variance per channel for a first minibatch; log-determinant h*w*sum_c log abs(s_c) for h x w feature maps
Glow Invertible 1x1 Convolution: y_(i,j) = W*x_(i,j) for each pixel with a c x c matrix W; log abs det = h*w*log abs(det W), costing O(c**3) per layer for a general W
Glow LU Parameterisation: W = P*L*(U + diag(s)) with fixed permutation P, lower unit triangular L, upper triangular U and sign fixed: log abs det W = sum_i log abs(s_i), in O(c) instead of O(c**3)
Householder And Orthogonal Flows: W = prod_k (I - 2*v_k*v_k^T/norm(v_k)**2) is orthogonal with abs(det) = 1; the Cayley transform W = (I - A)*(I + A)**(-1) for skew symmetric A parameterises rotations without constraint
Matrix Exponential Layers: y = exp(A)*x has log abs det = trace(A) (since det exp(A) = exp(trace A)); the convolution exponential (Hoogeboom et al. 2020) uses the series sum_(k=0..K) A**k/k! with inverse by the exponential of -A
Planar Flow (Rezende-Mohamed 2015): f(z) = z + u*h(w^T*z + b) with Jacobian determinant 1 + u^T*w*h'(w^T*z + b) (matrix determinant lemma); invertible when h = tanh and u^T*w >= -1 (enforced by reparameterisation of u)
Radial Flow: f(z) = z + beta*h(alpha, r)*(z - z_0) with r = norm(z - z_0), h = 1/(alpha + r), alpha > 0 and the determinant [1 + beta*h]**(d-1)*(1 + beta*h + beta*h'*r); invertible for beta >= -alpha; contracts or expands radially around z_0
Sylvester Flows (van den Berg et al. 2018): f(z) = z + Q*R*h(R~*Q^T*z + b) with triangular R, R~ and orthogonal Q; the determinant reduces to a product over diagonal entries by Sylvester's identity det(I + A*B) = det(I + B*A)
Autoregressive Flow (Masked Autoregressive Flow, Papamakarios et al. 2017): x_i = mu_i(x_(1:i-1)) + exp(alpha_i(x_(1:i-1)))*u_i with u ~ N(0, I); density evaluation computes all u_i in one pass of a masked network (MADE) with log abs det = -sum_i alpha_i, while sampling needs d sequential evaluations
Inverse Autoregressive Flow (Kingma et al. 2016): z_i = u_i*exp(sigma_i(u_(1:i-1))) + mu_i(u_(1:i-1)); sampling takes one pass and so does the density of its own samples, but the density of external data needs d sequential passes, the reverse tradeoff of MAF; used for variational posteriors
MADE Masks (Germain et al. 2015): binary masks on the weights of a feedforward network enforce that output i depends only on inputs 1..i-1 so a single network pass gives all conditionals; the Jacobian of the autoregressive transformation is triangular
Parallel WaveNet Distillation: a slow autoregressive teacher (density evaluation fast, sampling slow) is distilled into an inverse autoregressive student (sampling fast) with a KL objective computable in one pass
Neural Autoregressive Flow (Huang et al. 2018): the conditioner outputs the weights of a monotone network (strictly positive weights and monotone activations) mapping x_i to u_i; universal approximation of strictly monotone triangular maps in 1D conditional form
Unconstrained Monotonic Neural Network (Wehenkel-Louppe 2019): u_i = integral(0..x_i) g(t; h_i) dt + beta(h_i) with g a positive network (ELU + 1), integral by Clenshaw-Curtis quadrature, derivative g(x_i) in closed form so the Jacobian is exact and inverse by bisection
Monotone Rational-Quadratic Spline (Durkan et al. 2019): on a bin [x_k, x_(k+1)] with ordinates y_k, y_(k+1), positive derivatives d_k, d_(k+1), s_k = (y_(k+1) - y_k)/(x_(k+1) - x_k), xi = (x - x_k)/(x_(k+1) - x_k): g(x) = y_k + (y_(k+1) - y_k)*(s_k*xi**2 + d_k*xi*(1 - xi))/(s_k + (d_(k+1) + d_k - 2*s_k)*xi*(1 - xi))
RQ Spline Derivative: g'(x) = s_k**2*(d_(k+1)*xi**2 + 2*s_k*xi*(1 - xi) + d_k*(1 - xi)**2)/(s_k + (d_(k+1) + d_k - 2*s_k)*xi*(1 - xi))**2, continuous across knots with g'(x_k) = d_k (verified on a 3 bin example: finite difference derivatives 1.52812, 0.089286, 1.78644 equal the formula to 1e-9, left and right derivative at a knot are 2.0000000 and 1.9999999 for d_k = 2, spline strictly increasing)
RQ Spline Inverse: solving g(x) = y within a bin is a quadratic in xi with a closed form root (a*xi**2 + b*xi + c = 0), so inversion needs no iteration and the Jacobian is analytic; outside [-B, B] the map is the identity so the flow is defined on all of R
Neural Spline Flow Parameters: K = 8 bins, tail bound B = 3 to 5, minimum bin width and height 1e-3 and minimum derivative 1e-3 for stability; the knot positions and derivatives come from the conditioner network through softmax and softplus
Cubic Spline And Linear Spline Flows: cubic splines (Durkan et al. 2019) solve a tridiagonal system for the derivatives and require a cubic root solve for inversion; piecewise linear and quadratic flows (Muller et al. 2019, neural importance sampling) have closed form inverse and sparse Jacobians
Bernstein Polynomial And SOS Polynomial Flows: Bernstein polynomial maps are monotone if the coefficients are increasing; sum-of-squares polynomial flows (Jaini et al. 2019) integrate a square of a polynomial, strictly monotone and universal for triangular maps but needing a root finder for the inverse
Knothe-Rosenblatt Rearrangement: for absolutely continuous measures there is a unique increasing triangular map T with T_i depending only on x_1..x_i that pushes one measure to another (conditional cumulative distribution transforms), the existence theorem behind universality of autoregressive flows (Rosenblatt 1952; Knothe 1957; Bogachev et al. 2005)
Universal Approximation Of Autoregressive Flows: autoregressive flows with strictly monotone one dimensional transformers (NAF, SOS, RQ spline in the limit of bins) approximate any positive density arbitrarily well in KL divergence on compact support (Huang et al. 2018; Jaini et al. 2019; Durkan et al. 2019)
Universal Approximation Of Coupling Flows (Teshima et al. 2020): affine coupling flows with sufficiently expressive s and t are universal approximators of diffeomorphisms in the sup norm on compact sets (the affine coupling flow family approximates any C**2 diffeomorphism after enough layers), and they are distributionally universal for any distribution with a density (Kong-Chaudhuri 2020; Koehler et al. 2021 give width and depth bounds)
Expressivity Limits Of Diffeomorphisms: a diffeomorphism preserves topology, so a flow with a unimodal base cannot represent disconnected supports exactly, approximating them by thin regions of near zero density with very large Jacobian derivatives; remedies are mixture bases, continuously indexed flows (Cornish et al. 2020) and dequantised discrete mixtures
Tail Behaviour Of Flows: affine flows with Lipschitz s, t map Gaussian bases to light tailed (sub-Gaussian-like) distributions, so heavy-tailed targets need a heavy-tailed base or tail adapting transformations (Jaini et al. 2020, tail-adaptive flows)
Flow Training Objective: maximum likelihood = minimising the forward KL KL(p_data, p_theta) = E_data[-log p_theta(x)] + const; variational inference with flows minimises the reverse KL E_q[log q - log p] and needs the density of samples generated by the flow, the cheap direction for IAF-type flows
Out-Of-Distribution Likelihood Failure: flows trained on one image dataset can assign higher likelihood to a different dataset of simpler images (Nalisnick et al. 2019), because the log likelihood is dominated by local pixel correlations and the volume term
Numerical Invertibility Of Trained Flows: exact invertibility in exact arithmetic does not give stable round trips; the condition number of the map grows with the Lipschitz constants of exp(s) layer by layer, so the round trip error norm(F**(-1)(F(x)) - x) should be monitored

Residual And Continuous Flow Rules:

Invertible Residual Network (i-ResNet, Behrmann et al. 2019): F(x) = x + g(x) with Lip(g) = L < 1 is invertible with x recovered by the fixed point iteration x_(k+1) = y - g(x_k)
Fixed Point Inverse Convergence: x_k -> F**(-1)(y) with norm(x_k - x*) <= L**k/(1 - L)*norm(x_1 - x_0) (Banach fixed point theorem); measured on a 2D example with g(x) = 0.8*tanh(W*x), L <= 0.688: errors 9.9e-2, 9.8e-5, 5.8e-15 after 1, 10, 40 iterations
Bi-Lipschitz Property: (1 - L)*norm(x - x') <= norm(F(x) - F(x')) <= (1 + L)*norm(x - x') so the inverse is Lipschitz with constant 1/(1 - L) which controls the numerical condition of the layer
Lipschitz Bound Of A Network: Lip(g) <= prod_l norm(W_l)_2*Lip(sigma_l) for a composition of linear maps W_l and activations sigma_l, enforced by spectral normalisation (Miyato et al. 2018) with a power iteration estimate per step, scaled to a coefficient c < 1
Log Determinant Of A Residual Layer: log det(I + J_g) = sum_(k>=1) (-1)**(k+1)*trace(J_g**k)/k, convergent for spectral radius of J_g below 1 (guaranteed by L < 1); a truncated series with N terms has error at most d*L**(N+1)/((N + 1)*(1 - L)) in absolute value
Hutchinson Trace Estimator (part 3 view): trace(M) = E_v[v^T*M*v] for random v with E[v*v^T] = I (Rademacher or Gaussian), each term J_g**k v evaluated by k vector Jacobian products; for symmetric M the variance of the Rademacher estimator is 2*(norm(M)_F**2 - sum_i M_ii**2)
Russian Roulette Estimator (Residual Flows, Chen et al. 2019): an unbiased estimator of the infinite log determinant series by truncating at a random index N with P(N >= k) = q**k and reweighting terms, giving an unbiased stochastic log likelihood; the gradient uses the same estimator or a Neumann series
LipSwish Activation: Swish(x)/1.1 = x*sigmoid(beta*x)/1.1 has Lipschitz constant at most 1 for all beta, used in residual flows to keep the layer bounded while allowing smoother gradients than ReLU
Contractive Residual Flows Cannot Be Volume Collapsing: the determinant of I + J_g lies in [(1 - L)**d, (1 + L)**d], so the volume change of one layer is bounded and many layers are needed for large expansion or contraction
Reversible Residual Network (RevNet, Gomez et al. 2017): y_1 = x_1 + F(x_2), y_2 = x_2 + G(y_1); inverse x_2 = y_2 - G(y_1), x_1 = y_1 - F(x_2); the activations need not be stored for backpropagation, so memory is independent of depth at the cost of one extra forward pass per block
i-RevNet (Jacobsen et al. 2018): a fully invertible variant with no loss of information, supporting classification accuracy comparable to ResNet and showing that discarding information is not required
Neural ODE And Continuous Normalising Flow (Chen et al. 2018): dz/dt = f(z(t), t; theta), z(T) = z(0) + integral(0..T) f dt, and the instantaneous change of variables d log p(z(t))/dt = -trace(df/dz); the exact log likelihood is log p(z(0)) = log p(z(T)) + integral(0..T) trace(df/dz) dt
CNF Invertibility: if f is Lipschitz in z (uniformly in t) the solution map z(0) -> z(T) is a diffeomorphism by Picard-Lindelof and the inverse is the same ODE integrated backwards; trajectories cannot cross, so the flow cannot realise maps that require crossing (augmentation by extra dimensions overcomes this, Dupont et al. 2019)
FFJORD (Grathwohl et al. 2019): replaces the exact trace by the Hutchinson estimator trace(df/dz) ~ epsilon^T*(df/dz)*epsilon with a single vector-Jacobian product, fixing the noise vector epsilon along each solve; unbiased and O(d) per function evaluation
Adjoint Method For Neural ODE: the gradient with respect to theta is integral a(t)^T*df/dtheta dt with adjoint a(t) solving da/dt = -a^T*df/dz backward in time; memory O(1) in the number of steps, but the reverse solve may not exactly reproduce the forward trajectory
Dynamical Optimal Transport Regularisation: adding kinetic energy and Jacobian norm penalties to CNF (OT-Flow, RNODE: Onken et al. 2021, Finlay et al. 2020) produces straighter trajectories with fewer solver steps and a Benamou-Brenier connection
Flow Matching (Lipman et al. 2023): regress a vector field v_theta(t, x) to the conditional field u_t(x\|x_1) of a Gaussian probability path p_t(x\|x_1) = N(t*x_1, (1 - (1 - sigma_min)*t)**2*I) with u_t = (x_1 - (1 - sigma_min)*x)/(1 - (1 - sigma_min)*t), simulation free, and sample by integrating dx/dt = v_theta
Rectified Flow (Liu et al. 2022): interpolate x_t = t*x_1 + (1 - t)*x_0 between independent samples of the two distributions and regress the velocity x_1 - x_0, giving ODE trajectories that can be iterated (reflow) to straighten them
Probability Flow ODE (Song et al. 2021): the deterministic ODE dx = (f(x, t) - (1/2)*g(t)**2*grad log p_t(x)) dt shares the marginals p_t of the reverse diffusion SDE and gives an exact likelihood by the instantaneous change of variables
Brenier Theorem: for absolutely continuous measures with finite second moments the optimal transport map for the quadratic cost is the gradient of a convex function T = grad(phi); the corresponding change of variables is the Monge-Ampere equation det(Hess phi(x)) = p_X(x)/p_Z(grad phi(x))
Input Convex Neural Networks: z_(l+1) = sigma(W_l*z_l + U_l*x + b_l) with W_l >= 0 elementwise and convex nondecreasing sigma is convex in x (Amos et al. 2017); its gradient parameterises Brenier maps for neural optimal transport
Triangular Jacobian Cost Summary: coupling and autoregressive layers have exact O(d) log determinants; residual layers have stochastic or truncated series estimates; continuous flows need the divergence of f (exact O(d**2) or Hutchinson O(d)); dense invertible linear layers need O(d**3) or structured factorisations

Inversion Of Learned Maps And Implicit Differentiation:

Newton Iteration For Inverting A Map: to solve F(x) = y use x_(k+1) = x_k - J_F(x_k)**(-1)*(F(x_k) - y); quadratic convergence near a root if J_F is Lipschitz and invertible at the root, and each step costs one linear solve with the Jacobian
Damped Newton With Armijo Backtracking: x_(k+1) = x_k - t_k*J_F(x_k)**(-1)*(F(x_k) - y) with t_k halved until norm(F - y) decreases by a factor (1 - c*t_k); globally convergent for maps with J_F**(-1) bounded on the sublevel set of the residual
Broyden And Anderson Acceleration: Broyden's quasi-Newton update of the inverse Jacobian approximation avoids forming J_F; Anderson mixing of the last m residuals accelerates the fixed point iteration x_(k+1) = x_k - alpha*(F(x_k) - y); these are the solvers used in deep equilibrium models
Fixed Point Gradient Descent Inversion: x_(k+1) = x_k - alpha*(F(x_k) - y) converges linearly with factor sqrt(1 - 2*alpha*m + alpha**2*L**2) if F is m-strongly monotone and L-Lipschitz; optimal alpha = m/L**2 gives factor sqrt(1 - m**2/L**2)
Least Squares Inversion Of Non-Square Or Non-Surjective Maps: minimise norm(F(x) - y)**2 by Gauss-Newton (J^T*J + mu*I)*dx = -J^T*(F - y) (Levenberg-Marquardt); converges to a local minimum, and non-uniqueness of the preimage makes the answer initialisation dependent
Inverse Function Theorem: if F is C**1 and J_F(x_0) is invertible there are neighbourhoods on which F has a C**1 inverse with J_(F**(-1))(y) = J_F(x)**(-1) at y = F(x)
Hadamard Global Inverse Theorem: a C**1 map F: R**n -> R**n is a diffeomorphism of R**n if and only if J_F(x) is invertible for all x and F is proper (norm(F(x)) -> inf as norm(x) -> inf); local invertibility alone is not enough (counterexample: complex exponential as a map of R**2)
Monotone Maps Invertibility: if F is the gradient of a strongly convex smooth function (J_F symmetric with eigenvalues in [m, L], 0 < m) then F is a bijection of R**n with Lipschitz inverse of constant 1/m
Implicit Differentiation Of The Inverse: if x*(y) solves F(x*, y) = 0 then dx*/dy = -(dF/dx)**(-1)*dF/dy, and for the inverse map x = F**(-1)(y) the vector-Jacobian product is v^T*J_(F**(-1))(y) = (J_F(x)**(-T)*v)^T computed by one linear solve (conjugate gradient with Jacobian-vector products)
Deep Equilibrium Model Gradient (Bai-Kolter-Koltun 2019): for z* = f_theta(z*, x) the loss gradient is dL/dtheta = (dL/dz*)*(I - df/dz*)**(-1)*df/dtheta, with the inverse applied by a Broyden or fixed point iteration; existence needs the spectral radius of df/dz* below 1
Jacobian Free Backpropagation: approximate (I - df/dz)**(-1) by I (the first Neumann term) in the equilibrium model gradient, which is a descent direction when df/dz is a contraction (Fung et al. 2022)
Inverse Of Cumulative Distribution Map: a one dimensional monotone map F(x) = y is inverted by bisection in log2(1/eps) steps or by Brent's method; for flows with a monotone transformer (UMNN, NAF) the monotonicity guarantees a unique root
Invertible Neural Networks For Inverse Problems (Ardizzone et al. 2019): train a bijection between (x) and (y, z) with latent z capturing information lost by the forward process; the posterior p(x\|y) is sampled by inverting the network with z ~ N(0, I), calibrated by the forward and backward losses
Condition Number Of Invertible Layer: kappa(J_F(x)) = sigma_max/sigma_min of the Jacobian; for i-ResNet kappa <= (1 + L)/(1 - L), for affine coupling kappa depends on the dynamic range of exp(s) and the cross Jacobian dt/dx
Loss Of Invertibility In Practice: finite training can drive Lipschitz constants beyond the theoretical bound unless the constraint is enforced at each step (spectral normalisation by power iteration with one step gives estimates that can underestimate); tracking the round trip error norm(F**(-1)(F(x)) - x) is the diagnostic
Gradient Through An Invertible Layer Without Storing Activations: since x = F**(-1)(y) the activations can be recomputed in the backward pass (RevNet, coupling layers), trading about 33 percent more compute for O(1) activation memory in depth

Flow Architecture Comparison Table:

| model (part 3 view) | forward, inverse and log determinant properties |
|---|---|
| **Coupling and affine** | |
| NICE additive coupling | inverse closed form, det = 1 |
| RealNVP affine coupling | inverse closed form, log det = sum s |
| Glow (actnorm, 1x1 conv, coupling) | log det from channel scales and log abs det W |
| **Autoregressive** | |
| MAF | density one pass, sampling d passes |
| IAF | sampling one pass, density of data d passes |
| NAF, UMNN | monotone network per dimension, inverse by bisection |
| Neural spline flow (RQ spline) | closed form inverse (quadratic), analytic Jacobian |
| **Residual and continuous** | |
| Planar, radial, Sylvester | cheap determinant, limited invertibility ranges |
| i-ResNet, residual flow | fixed point inverse, stochastic log det |
| Neural ODE, FFJORD | inverse by reverse integration, Hutchinson trace |
| Flow matching, rectified flow | simulation free training, ODE sampling |

==================== GREEN FUNCTION KERNELS AND SCALABLE KERNEL METHODS ====================

Kernel And Expansion Pair Table:

| kernel K(x, y) | basis used for multipole or low rank expansion and remarks |
|---|---|
| **Potential theory kernels** | |
| 2D Laplace -(1/(2*pi))*log(abs(x - y)) | complex Laurent series sum a_k/z**k, derivatives give the field by differentiating the series (one order lost) |
| 3D Laplace 1/(4*pi*abs(x - y)) | solid harmonics r**n*Y_n^m and r**(-n-1)*Y_n^m |
| Gradient of 3D Laplace -(x - y)/(4*pi*abs(x - y)**3) | differentiate the multipole expansion termwise; degree p expansion gives the field with error of order (a/r)**p |
| Double layer dG/dn_y = (x - y).n_y/(4*pi*abs(x - y)**3) | normal derivative of the single layer expansion, used in boundary integral equations for Laplace |
| 3D Helmholtz e**(i*k*abs(x - y))/(4*pi*abs(x - y)) | spherical Hankel h_n^(1)(k*r)*Y_n^m outgoing, spherical Bessel j_n(k*r)*Y_n^m regular |
| 2D Helmholtz (i/4)*H_0^(1)(k*abs(x - y)) | cylindrical Hankel H_n^(1)(k*r)*e**(i*n*theta), Graf addition theorem for translations |
| 3D Yukawa e**(-kappa*abs(x - y))/(4*pi*abs(x - y)) | modified spherical Bessel i_n, k_n expansions (decay length 1/kappa) |
| **Fluid and elasticity kernels** | |
| Stokeslet (delta_ij/r + x_i*x_j/r**3)/(8*pi*mu) with x = x - y | expressible through derivatives of 1/r and the biharmonic kernel r (Papkovich-Neuber form); FMM for Stokes uses harmonic expansions |
| Kelvin elastostatic Green tensor | combination of 1/r and x_i*x_j/r**3 with Poisson ratio dependent coefficients; same expansion structure as Stokes with a different constant |
| Oseen and Rotne-Prager tensors | smoothed Stokeslet corrections used in Brownian and hydrodynamic simulations, evaluated by the same FMM or Ewald splitting |
| **Statistical and radial kernels** | |
| Gaussian exp(-abs(x - y)**2/delta) | Hermite expansions, fast Gauss transform, Chebyshev low rank on separated clusters |
| Matern(nu) | analytic for nu half-integer; low rank on separated clusters with rank growing like log(1/eps)**d |
| Thin plate spline r**2*log(r) (2D) | biharmonic kernel, polyharmonic spline; conditionally positive definite of order 2, FMM via harmonic expansions |
| Cauchy 1/(x - y) and Hilbert-type 1/(x - y)**2 | 1D FMM from the Laurent series, ranks log(1/eps) |
| Cotangent kernel cot((x - y)/2) | periodic Hilbert transform kernel, FMM in the variable z = e**(i*x) |

Scalable Kernel Method Rules:

Structured Kernel Interpolation (SKI, KISS-GP, Wilson-Nickisch 2015): K_XX ~ W*K_UU*W^T with W sparse local interpolation weights (cubic convolution) onto a regular grid U and K_UU Toeplitz (1D) or Kronecker of Toeplitz (multi-dimensional), so matrix-vector products cost O(n + m*log m)
Inducing Point Approximation: K ~ K_(nm)*K_(mm)**(-1)*K_(mn) (subset of regressors, FITC, VFE, Nystrom); the sparse variational Gaussian process maximises the evidence lower bound over inducing inputs and q(u) at cost O(n*m**2)
Variational Free Energy Bound (Titsias 2009): log p(y) >= log N(y; 0, Q_nn + sigma**2*I) - tr(K_nn - Q_nn)/(2*sigma**2) with Q_nn = K_nm*K_mm**(-1)*K_mn; the trace term penalises poor inducing points and removes the overfitting of FITC
Fast Direct Gaussian Process Solvers (Ambikasaran et al. 2016): a HODLR factorization of K + sigma**2*I gives the solve, the log determinant and the gradient of the marginal likelihood in O(n*log**2 n) for kernels with low rank off-diagonal blocks
Conjugate Gradient With Kernel Matrices: a matrix-vector product with the kernel matrix by FMM, H2 or SKI costs O(n) to O(n*log n), and CG converges in O(sqrt(kappa)*log(1/eps)) iterations, preconditioned by pivoted Cholesky of low rank plus noise
Stochastic Trace And Logdet Estimation: log det(K) = trace(log K) ~ E_v[v^T*log(K)*v] with Lanczos quadrature (stochastic Lanczos quadrature); error decreases like 1/sqrt(number of probe vectors) times a Lanczos error that decays geometrically
Linear Attention As Kernel Approximation (Katharopoulos et al. 2020): replace softmax(Q*K^T)*V by phi(Q)*(phi(K)^T*V) with a feature map phi (for example elu(x) + 1), reducing the cost from O(N**2*d) to O(N*d*r) at the price of a different (non-softmax) similarity
Fast Multipole Attention: hierarchical grouping of keys and queries (FMM-like multilevel summaries) gives O(N*log N) attention with exact local interactions and coarse far interactions (Kang et al. 2023)
Kernel Matrix Eigenvalue Decay: for smooth kernels the eigenvalues decay super-algebraically (Gaussian: geometrically like exp(-c*j**(1/d))), for Matern(nu) like j**(-(2*nu + d)/d), which is why low rank approximations and random features work with a small number of features
Spectral Decay And Required Rank: a rank-r approximation of a kernel matrix has spectral error lambda_(r+1) (Eckart-Young), so r grows only logarithmically in 1/eps for Gaussian kernels in fixed dimension but exponentially in the dimension d
Dimension Dependence Of Fast Summation: FMM and H-matrices have constants growing like p**d or c**d with the intrinsic dimension d of the point cloud, so in higher dimension (typically above 3 to 5) random features, Nystrom or nearest neighbour sparsification are preferred
Kernel Interpolation Error Bounds: for a Matern kernel of smoothness nu (native space H**(nu + d/2)) and fill distance h the interpolation error satisfies norm(f - s_f)_(L_inf) <= C*h**nu*norm(f)_(native space), and the condition number of the kernel matrix grows like q**(-(2*nu + d)) in the separation distance q (power function and Schaback estimates)
Parametric Cost Table Of Kernel Summation: for N points the cost is O(N**2) direct, O(N*log N) NUFFT based (Fourier-type kernels on grids), O(N) FMM or H2, O(N*m) Nystrom or random feature with m features, O(N*k) for k-nearest neighbour truncation

==================== RADON AND KOOPMAN CLOSED FORM EXAMPLES ====================

Radon Transform Properties Table:

| property or pair | statement and conditions |
|---|---|
| **Basic properties** | |
| Linearity and shift | R[f(. - a)](theta, s) = R f(theta, s - a.theta) |
| Scaling | R[f(x/c)](theta, s) = c*R f(theta, s/c) for c > 0 in R**2 |
| Rotation covariance | R[f(Q x)](theta, s) = R f(Q*theta, s) for orthogonal Q |
| Derivative rule | R[d f/dx_j](theta, s) = theta_j*d/ds R f(theta, s) |
| Convolution | R[f * g](theta, s) = (R f(theta, .) * R g(theta, .))(s), convolution in s |
| Total mass | integral R f(theta, s) ds = integral f(x) dx for every theta |
| Center of mass | integral s*R f(theta, s) ds = theta.(integral x*f(x) dx) |
| Point source | R[delta(x - x_0)](theta, s) = delta(s - x_0.theta), a sinusoid in the sinogram |
| **Closed form pairs in 2D** | |
| Gaussian exp(-abs(x)**2) | R f(theta, s) = sqrt(pi)*exp(-s**2) (verified numerically at s = 0.7: 1.08585) |
| Indicator of the unit disc | R f(theta, s) = 2*sqrt(1 - s**2) for abs(s) <= 1 and 0 otherwise |
| (1 - abs(x)**2)_+**m | R f(theta, s) = sqrt(pi)*Gamma(m + 1)/Gamma(m + 3/2)*(1 - s**2)_+**(m + 1/2) |
| 1/(1 + abs(x)**2)**2 | R f = (pi/2)/(1 + s**2)**(3/2) (tail decay needs rapidly decreasing f for the standard theory) |
| Indicator of a disc of radius a centred at c | 2*sqrt(a**2 - (s - c.theta)**2) for abs(s - c.theta) <= a |
| Ellipse x**2/a**2 + y**2/b**2 <= 1 (Shepp-Logan building block) | 2*a*b/(a(theta)**2)*sqrt(a(theta)**2 - s**2) with a(theta)**2 = a**2*cos(phi)**2 + b**2*sin(phi)**2 |
| **Spherical Radon and Funk transform** | |
| Funk transform F f(u) = integral over great circle perpendicular to u | acts on even functions; on spherical harmonics Y_n F Y_n = 2*pi*P_n(0)*Y_n for even n and 0 for odd n (Funk-Hecke), so F is invertible on even functions with eigenvalues alternating in sign |
| Funk transform eigenvalue example | P_2(0) = -1/2 gives F Y_2 = -pi*Y_2 |
| Hough transform | each image point (x, y) votes along the curve rho = x*cos(theta) + y*sin(theta), the Radon transform of the point set, used for line detection |

Koopman Closed Form Examples Table:

| system | Koopman eigenfunctions or invariant subspaces |
|---|---|
| **Exact finite dimensional** | |
| x_(n+1) = a*x_n | eigenfunctions x**k with eigenvalues a**k, k >= 0 |
| x_(n+1) = A*x_n | phi(x) = w^T*x with eigenvalue lambda for left eigenvector w, and products of these |
| x_(n+1) = lambda*x_n, y_(n+1) = mu*y_n + c*x_n**2 | span{x, y, x**2} invariant with eigenvalues lambda, mu, lambda**2 and the eigenfunction y + c*x**2/(mu - lambda**2) with eigenvalue mu for mu != lambda**2 (verified algebraically: K(y + c1*x**2) = mu*y + (c + c1*lambda**2)*x**2 = mu*(y + c1*x**2) iff c1*(mu - lambda**2) = c) |
| x_(n+1) = 2*x_n**2 - 1 on [-1, 1] | K T_k = T_(2*k) (T_k Chebyshev) because T_k(T_2(x)) = T_(2*k)(x) (verified at x = 0.37: T_3(2*x**2 - 1) = T_6(x) = 0.646706) |
| Logistic map x -> 4*x*(1 - x) | with y = 1 - 2*x the map becomes y -> 2*y**2 - 1 (verified algebraically) so the Koopman operator acts by K T_k(y) = T_(2*k)(y) on Chebyshev polynomials in y |
| dx/dt = -a*x (linear flow) | L = -a*x*d/dx has eigenfunctions x**k with eigenvalues -k*a |
| Rotation on circle theta -> theta + omega | eigenfunctions e**(i*k*theta) with eigenvalue e**(i*k*omega) (pure point spectrum, quasi-periodic) |
| **Nonlinear continuous time** | |
| dx/dt = lambda*x, dy/dt = mu*(y - x**2) | y - x**2*mu/(mu - 2*lambda) is an eigenfunction with eigenvalue mu for mu != 2*lambda (verified: d/dt of the combination equals mu times it) |
| Burgers equation via Cole-Hopf | linear heat equation observable u = -2*nu*d/dx log(phi) with phi solving the heat equation: an exact finite Koopman-type linearisation |

Koopman Regression Examples:

EDMD Eigenvalue Check: for the nonlinear example with lambda = 0.9, mu = 0.5, c = -0.3 the regression with dictionary (x, y, x**2) returns the matrix rows (0.9, 0, 0), (0, 0.5, -0.3), (0, 0, 0.81) to 6 decimals (measured), whose eigenvalues 0.9, 0.5, 0.81 are the exact Koopman eigenvalues
EDMD On An Incomplete Dictionary: if the dictionary does not span an invariant subspace (for the nonlinear example the pair (x, y) without x**2) the regression returns the L2 projection of the Koopman image onto the span, which is not an exact model, and the nonzero ResDMD residual detects it
Koopman Operator Of A Linear Map On Polynomials: the Koopman operator of x -> A*x maps homogeneous polynomials of degree k to themselves and acts as the k-th symmetric power of A, so eigenvalues are products lambda_1**a_1*...*lambda_n**a_n with sum a_i = k
Koopman Spectrum Of A Contraction Map: eigenvalues of the Koopman operator of a smooth contraction x -> F(x) with fixed point x_* on analytic functions are the products of the Jacobian eigenvalues, lambda_1**a_1*...*lambda_n**a_n (Gaspard et al. 1995; Mezic)

==================== INVERSION BENCHMARKS AND CLASSICAL INVERSE PROBLEMS ====================

Inverse Laplace Benchmark Table (measured absolute errors in double precision, Gaver-Wynn-Rho with 100 digit arithmetic):

| transform F(s) -> f(t), time t | errors of fixed Talbot (M = 16), optimised Talbot (N = 16), Euler (27 evaluations), Stehfest (N = 12), Gaver-Wynn-Rho (M = 16) |
|---|---|
| **Smooth decaying F = 1/(s + 1), f = exp(-t)** | |
| t = 1 | 3.3e-12, 1.4e-10, 3.4e-9, 1.0e-5, below 1e-16 |
| t = 10 | 5.9e-12, 1.6e-11, 8.8e-10, 5.5e-5, 1.8e-16 |
| **Algebraic branch F = 1/sqrt(s), f = 1/sqrt(pi*t)** | |
| t = 1 (part 3 view) | 1.5e-10, 8.8e-11, 4.6e-10, 6.4e-7, below 1e-16 |
| t = 10 (part 3 view) | 4.7e-11, 2.8e-11, 1.5e-10, 2.0e-7, below 1e-16 |
| **Logarithm F = -(gamma + ln(s))/s, f = ln(t)** | |
| t = 1 (part 3 view) | 4.3e-11, 4.4e-9, 1.8e-8, 3.9e-7, 1.3e-16 |
| t = 10 (part 3 view) | 5.3e-11, 6.3e-9, 3.2e-8, 3.9e-7, below 1e-16 |
| **Error function F = exp(-sqrt(s))/s, f = erfc(1/(2*sqrt(t)))** | |
| t = 1 (part 3 view) | 4.6e-13, 7.9e-10, 7.2e-9, 1.2e-5, 2.9e-12 |
| t = 10 (part 3 view) | 9.9e-12, 8.0e-10, 6.3e-9, 1.9e-7, 2.9e-15 |
| **Oscillatory F = 1/(s^2 + 1), f = sin(t)** | |
| t = 1 (part 3 view) | 1.1e-12, 5.4e-6, 1.2e-9, 1.9e-3, 1.3e-13 |
| t = 10 (part 3 view) | 2.0e-1, 5.4e-1, 1.6e-8, 6.0e-1, 2.5e-3 |
| **Bessel F = 1/sqrt(s^2 + 1), f = J_0(t)** | |
| t = 1 (part 3 view) | 4.9e-3, 5.5e-2, 6.8e-9, 3.9e-4, 3.1e-14 |
| t = 10 (part 3 view) | 4.7e-1, 2.5e-1, 9.5e-9, 2.5e-1, 3.3e-2 |

Benchmark Conclusions Rules:

Contour Methods Need Fixed Nodes To Enclose Singularities: Talbot with 16 nodes fails for t = 10 when F has singularities at +-i (sin(t), J_0(t)) because the contour scaled by N/t no longer encloses them; the error is then O(0.1 to 1); increasing N or choosing the Euler or de Hoog method cures it
Euler Is Robust For Oscillation: the Euler method gave 1e-9 to 1e-8 errors for sin(t) and J_0(t) at t = 1 and t = 10, consistent with the imaginary axis sampling of F at c + i*k*pi/t that resolves the poles at +-i
Stehfest Is The Least Accurate In Double Precision: for every function in the table Stehfest N = 12 loses to the other four methods and fails (error above 0.2) for oscillatory f at t = 10
Gaver-Wynn-Rho Needs Multiple Precision And Smoothness: with 100 digits it reaches 1e-17 for the monotone examples but only 2.5e-3 (sin) and 3.3e-2 (J_0) at t = 10 with M = 16, showing the cost of oscillation for real axis sampling
Branch Cut Transforms Favour Talbot: for 1/sqrt(s), ln(s) and e**(-sqrt(s))/s the Talbot contours reach 1e-10 to 1e-13 with 16 nodes, since all singularities lie on the negative real axis
Choice Rule From The Benchmark: Talbot-type for singularities on the negative axis, Euler (or de Hoog) for oscillation or poles near the imaginary axis, Gaver-Wynn-Rho when only real evaluations of F exist and f is smooth, Stehfest only for a quick low accuracy estimate

Classical Ill-Posed Problem Rules:

Volterra Integration Operator Singular Values: for (A*f)(x) = integral(0..x) f on L2(0, 1) the singular values are sigma_k = 1/((k - 1/2)*pi) with singular functions cos((k - 1/2)*pi*x) and sin((k - 1/2)*pi*x) (verified by discretisation n = 300: 0.63662, 0.21220, 0.12732, 0.09094 against 2/pi, 2/(3*pi), 2/(5*pi), 2/(7*pi))
Numerical Differentiation As Inverse Of Integration: differentiating noisy data y = f + delta*noise amplifies by 1/h for a step h; for central differences with f''' bounded the optimum h* ~ (3*delta/M_3)**(1/3) gives error O(delta**(2/3)) (measured for f = sin at 1, noise 1e-6 worst case: best error 1.4e-5 at h = 0.02, predicted h* = 0.014)
Second Kind Versus First Kind Fredholm Equations: f(x) - integral K(x, y) f(y) dy = g is well-posed when 1 is not an eigenvalue (Fredholm alternative) while integral K(x, y) f(y) dy = g with smooth K is ill-posed because the Riemann-Lebesgue lemma sends the singular values to zero
Backward Heat Equation: u_t = u_xx on (0, pi) with Dirichlet conditions has solution map f -> u(T) with singular values e**(-k**2*T) so recovery of u(0) from u(T) is severely ill-posed; logarithmic convexity gives the stability norm(u(t)) <= norm(u(0))**(1 - t/T)*norm(u(T))**(t/T)
Gaussian Deblurring Spectrum: convolution with a Gaussian of variance s**2 has Fourier singular values e**(-s**2*omega**2/2), severely ill-posed, and the best achievable resolution at noise level delta is omega_max ~ sqrt(2*log(1/delta))/s
Finite Laplace Transform Singular Values: the Laplace transform on L2(0, 1) onto L2(a, b) has singular values decaying exponentially (Bertero-Boccacci-Pike 1982), so only about log(1/delta) independent exponential components can be resolved at noise level delta
Laplace Inversion By Tikhonov: stabilising the Laplace transform data F(s_i) = integral e**(-s_i*t) f(t) dt on a log grid of s_i with a smoothness penalty norm(f'')**2 gives stable solutions, but only widely separated time constants are resolved at realistic noise levels
Hilbert Matrix Conditioning: the n x n Hilbert matrix H_ij = 1/(i + j - 1) has condition number about (1 + sqrt(2))**(4*n)/sqrt(n) (about e**(3.53*n)), so n = 12 already exceeds double precision accuracy
Cauchy Problem For Laplace Equation: the Cauchy data on part of the boundary determine the solution (Holmgren) but with only logarithmic (Hoelder-log) stability, the paradigmatic severely ill-posed problem (Hadamard 1923)
Analytic Continuation Instability: continuation of an analytic function known on an interval to a point outside it has logarithmic stability; the error amplification grows like e**(c*n) for a polynomial approximation of degree n
Shaw Problem: g(s) = integral(-pi/2..pi/2) (cos(s) + cos(t))**2*(sin(pi*(sin(s) + sin(t)))/(pi*(sin(s) + sin(t))))**2 f(t) dt, a first kind Fredholm equation from slit diffraction whose singular values decay exponentially (standard test problem of the Regularization Tools)
Phillips Problem: A f(s) = integral(-6..6) phi(s - t)*f(t) dt with phi(x) = 1 + cos(pi*x/3) for abs(x) < 3 and 0 otherwise, a first kind equation with algebraically decaying singular values (Phillips 1962, Hansen test problem)
Gravity Surveying Problem: g(s) = integral d/(d**2 + (s - t)**2)**(3/2) f(t) dt, the vertical component of the gravity field of a mass density f at depth d; the singular values decay exponentially and the depth d controls the rate, so deeper sources are harder to resolve
Singular Values Of Convolution On The Circle: for the convolution f -> k * f on the circle the singular values are the moduli of the Fourier coefficients of k; smoothness of k determines the decay rate of sigma_j
Radon Singular Value Decay Compared: Radon singular values decay algebraically like m**(-1/2) (mild), as do Abel (half order smoothing), while Laplace and backward heat decay exponentially (severe), reflecting the number of derivatives or the analyticity lost

Nonlinear Inverse Problem Rules:

Nonlinear Tikhonov: min norm(F(x) - y)**2 + lambda*norm(x - x_0)**2; the necessary condition F'(x)^*(F(x) - y) + lambda*(x - x_0) = 0 can have several local solutions
Tangential Cone Condition: norm(F(x) - F(x~) - F'(x)*(x - x~)) <= eta*norm(F(x) - F(x~)) with eta < 1/2 for x, x~ near the solution; the standard assumption for convergence of Landweber and Gauss-Newton type iterations (Hanke-Neubauer-Scherzer 1995)
Nonlinear Landweber With Discrepancy Principle: x_(k+1) = x_k + omega*F'(x_k)^*(y - F(x_k)) stopped at the first k with norm(y_delta - F(x_k)) <= tau*delta, tau > 2*(1 + eta)/(1 - 2*eta); the iterates converge to a solution as delta -> 0 (Hanke et al. 1995)
Levenberg-Marquardt Regularisation: x_(k+1) = x_k + (F'(x_k)^T*F'(x_k) + alpha_k*I)**(-1)*F'(x_k)^T*(y - F(x_k)) with alpha_k chosen so that the linearised residual is a fixed fraction of the current residual (Hanke 1997)
Iteratively Regularised Gauss-Newton (IRGNM): x_(k+1) = x_k + (F'^T*F' + alpha_k*I)**(-1)*(F'^T*(y - F(x_k)) + alpha_k*(x_0 - x_k)) with alpha_k = alpha_0*q**k, 0 < q < 1; convergence rates under source conditions (Bakushinskii, Blaschke-Neubauer-Scherzer)
Adjoint State Method: for a PDE constrained map with state equation R(u, m) = 0 and misfit J(u), the adjoint solves (dR/du)^T*lambda = -(dJ/du)^T and the gradient is dJ/dm = lambda^T*dR/dm; one extra linear solve per gradient, independent of the number of parameters
Full Waveform Inversion Cycle Skipping: the misfit between observed and simulated seismograms is nonconvex in the velocity model; if the initial model predicts arrival times off by more than half a period the gradient descent converges to a local minimum (cycle skipping); multiscale frequency continuation mitigates it
Parameter Identification Regularisation: for coefficient identification (the diffusion coefficient a(x) in -(a*u')' = f from u) the forward map is nonlinear and compact, so the inverse is ill-posed and output least squares is nonconvex; the equation error functional norm(-(a*u_delta')' - f)**2 is quadratic (convex) in a but needs derivatives of the noisy data

==================== ELEMENTARY INVERTIBLE MAPS AND JACOBIANS ====================

Elementary Invertible Component Table:

| map y = f(x) (elementwise unless stated) | inverse and log absolute Jacobian determinant |
|---|---|
| **Affine and diagonal** | |
| y = a*x + b, a != 0 | x = (y - b)/a, log abs det = log abs(a) per coordinate |
| y = L*x + b with L lower triangular, nonzero diagonal | x by forward substitution, log abs det = sum_i log abs(L_ii) |
| y = exp(x) | x = log(y) for y > 0, log abs det = sum_i x_i |
| y = log(x), x > 0 | x = exp(y), log abs det = -sum_i log(x_i) |
| **Squashing and activation maps** | |
| y = sigmoid(x) = 1/(1 + e**(-x)) | x = log(y/(1 - y)), log abs det = sum_i (log(sigmoid(x_i)) + log(1 - sigmoid(x_i))) |
| y = tanh(x) | x = atanh(y) for abs(y) < 1, log abs det = sum_i log(1 - tanh(x_i)**2) |
| y = softplus(x) = log(1 + e**x) | x = log(e**y - 1) for y > 0, log abs det = sum_i log(sigmoid(x_i)) |
| y = leaky ReLU with slope alpha in (0, 1) for x < 0 | inverse slope 1/alpha for y < 0, log abs det = (number of negative inputs)*log(alpha) |
| y = x + h(x) with h' > -1 | strictly increasing so invertible onto its range by bisection, log abs det = sum_i log(1 + h'(x_i)) |
| **Statistical transformations** | |
| Box-Cox y = (x**lambda - 1)/lambda for x > 0, lambda != 0 | x = (lambda*y + 1)**(1/lambda), derivative x**(lambda - 1) so log abs det = (lambda - 1)*sum_i log(x_i) |
| Yeo-Johnson, x >= 0 | y = ((x + 1)**lambda - 1)/lambda, derivative (1 + x)**(lambda - 1) (verified numerically for lambda = 0.5 at x = 0.6: 0.790569 both) |
| Yeo-Johnson, x < 0 and lambda != 2 | y = -((1 - x)**(2 - lambda) - 1)/(2 - lambda), derivative (1 - x)**(1 - lambda) (verified at x = -0.6, lambda = 0.5: 1.264911 both) |
| Sinh-arcsinh y = sinh(delta*asinh(x) - epsilon), delta > 0 | x = sinh((asinh(y) + epsilon)/delta), derivative delta*cosh(delta*asinh(x) - epsilon)/sqrt(1 + x**2) (verified at x = 0.8, delta = 1.3, epsilon = 0.4) |
| Probability integral transform y = F(x) with continuous strictly increasing CDF | y is uniform on (0, 1), derivative is the density p(x); with z = Phi**(-1)(F(x)) the map is a Gaussianisation with derivative p(x)/phi(z) |
| **Coordinate changes** | |
| Polar x = r*cos(theta), y = r*sin(theta), r > 0 | Jacobian determinant r, log abs det = log r |
| Spherical x = r*u with u on the unit sphere in R**d | volume element r**(d - 1) dr dS(u) |
| Box-Muller (u_1, u_2) -> (sqrt(-2*log(u_1))*cos(2*pi*u_2), sqrt(-2*log(u_1))*sin(2*pi*u_2)) | bijection from (0, 1)**2 minus a null set onto R**2 minus the origin with abs det = 2*pi/u_1 = 2*pi*e**(r**2/2) (verified by finite differences at (0.3, 0.7)), pushing the uniform density to the standard normal density |
| Rosenblatt transform | u_1 = F_1(x_1), u_2 = F_(2\|1)(x_2 \| x_1), ..: triangular map from any absolutely continuous distribution to the uniform distribution on the cube |
| **Structured matrices** | |
| y = exp(A)*x | x = exp(-A)*y, log abs det = trace(A) |
| y = Q*x, Q orthogonal | x = Q^T*y, abs det = 1 |
| y = W*x with W = P*L*(U + diag(s)) | solve triangular systems, log abs det = sum_i log abs(s_i) |
| y = (I + u*v^T)*x | x = y - (u*v^T*y)/(1 + v^T*u) when 1 + v^T*u != 0 (Sherman-Morrison), log abs det = log abs(1 + v^T*u) |

Elementary Map Rules:

Gaussianisation By The CDF: if x has continuous CDF F then Phi**(-1)(F(x)) is standard normal, so a one dimensional flow can be built from any monotone CDF estimate; inversion needs the quantile function
Inverse Transform Sampling: x = F**(-1)(u) with u uniform has distribution F; this is the one dimensional flow with log density correction log p(x) = log p_u(F(x)) + log F'(x)
Linear Flow Of A Gaussian: y = L*x + mu with L = Cholesky factor of Sigma maps N(0, I) to N(mu, Sigma) with log density log N(0, I)(L**(-1)*(y - mu)) - sum_i log L_ii
Mixture Of Flows Base: a base distribution that is a Gaussian mixture combined with the flow produces multimodal models with fewer layers than a unimodal base, at the cost of a normalisation constant that is exactly known
Lipschitz Of Elementary Components: sigmoid has Lipschitz constant 1/4, tanh 1, softplus 1, leaky ReLU 1 (slope max(1, alpha)), exp is not globally Lipschitz; these decide which components can sit inside a contractive residual block
Log Determinant Of Compositions Of Elementary Maps: since the Jacobian of an elementwise map is diagonal its log determinant is a sum of scalar terms; the Jacobian of a chain is the product so log determinants add, which allows exact likelihoods for deep chains of the table's maps

==================== FORWARD TRANSFORM QUADRATURES AND TREE STRUCTURES ====================

Forward Transform Quadrature Rules:

Gauss-Laguerre Laplace Transform: F(s) = integral(0..inf) e**(-s*t)*f(t) dt = (1/s)*integral(0..inf) e**(-x)*f(x/s) dx ~ (1/s)*sum_(i=1..n) w_i*f(x_i/s) with Laguerre nodes x_i and weights w_i; exact when f is a polynomial of degree at most 2*n - 1
Gauss-Laguerre Error: integral(0..inf) e**(-x)*g(x) dx - sum_i w_i*g(x_i) = ((n!)**2/(2*n)!)*g**(2*n)(xi) for some xi > 0, so the rule is spectrally accurate for entire g of moderate growth and poor for oscillatory or algebraically decaying f
Gauss-Laguerre Two Point Rule: nodes 2 - sqrt(2) and 2 + sqrt(2) with weights (2 + sqrt(2))/4 and (2 - sqrt(2))/4 (verified: reproduces integral e**(-x)*x**2 dx = 2 exactly, 0.29289 + 1.70711)
Forward Laplace Transform Failure Modes: the Gauss-Laguerre sum for F(s) needs f(x/s) smooth on the whole half line; for f with a jump or an algebraic singularity at finite t the convergence is only algebraic, and composite or double exponential quadrature should be used instead
Double Exponential Quadrature For Laplace Transforms: the substitution t = exp(u - exp(-u)) (exp-sinh) followed by trapezoid in u gives error exp(-c*N/log N) for integrands analytic in a sector, handling endpoint singularities like t**(-1/2) at t = 0 without special treatment
Ooura-Mori Oscillatory Integral Formula: for integral(0..inf) f(x)*sin(omega*x) dx use x = M*psi(t)/omega with psi(t) = t/(1 - exp(-6*sinh(t))) and M = pi/h so that the nodes approach the zeros of sin(omega*x) double exponentially and the weights approach those of an alternating sum; error exp(-c/h) for f analytic and slowly varying (Ooura-Mori 1991, Ooura 1999)
Levin Collocation For Oscillatory Integrals: integral f(x)*exp(i*omega*g(x)) dx is evaluated by finding p with p' + i*omega*g'*p = f by collocation, so the integral equals p(b)*e**(i*omega*g(b)) - p(a)*e**(i*omega*g(a)); cost independent of omega and error improving with omega, valid without stationary points
Filon-Type Quadrature: integral f(x)*e**(i*omega*x) dx with f replaced by a piecewise polynomial (Hermite) interpolant and the moments of e**(i*omega*x) computed exactly; the error decreases with omega at a rate set by the number of endpoint derivatives used (Iserles-Norsett)
Chirp Z-Transform (Bluestein): X_k = sum_(n=0..N-1) x_n*A**(-n)*W**(n*k) for k = 0..M - 1 along a spiral contour is computed as a convolution using n*k = (n**2 + k**2 - (k - n)**2)/2 in O((N + M)*log(N + M)) with FFTs, so the Z-transform can be sampled on any arc, circle or spiral and zoomed near a pole
Z-Transform Sampling For Pole Search: evaluating X(z) on a circle of radius slightly larger than the largest pole modulus and applying chirp-z zooming locates poles near the unit circle with resolution limited by the sequence length, not by the FFT size
Density Compensation (Pipe-Menon 1999): for non-Cartesian samples at locations k_j the weights w are found by the fixed point iteration w <- w/(C*w) with C the convolution matrix of the gridding kernel, so that the weighted sampling pattern has a flat response; used before gridding reconstruction (Jackson et al. 1991)
Voronoi Density Compensation: w_j equal to the area of the Voronoi cell of sample k_j gives a first order accurate quadrature for the continuous Fourier transform from irregular samples; cells at the boundary are truncated

Adaptive Tree Structure Rules:

Morton Order (Z-order): the key of an octree box at level l interleaves the bits of its integer coordinates (x_l .. x_1, y_l .. y_1, z_l .. z_1) into one integer; sorting points by Morton key gives the tree, makes children contiguous, and gives locality for cache and parallel partitioning
Linear Octree: only leaves are stored as sorted Morton keys; neighbour finding by key arithmetic and balancing (2:1 rule: adjacent leaves differ by at most one level) bound the list sizes of the adaptive FMM
Interaction List Definition (V list): for a box B the V list consists of the children of the neighbours of B's parent that are not neighbours of B; at most 27 boxes in 2D and 189 in 3D; M2L between B and its V list members is the far field handled at the level of B
Adaptive FMM Lists U W X: for a leaf B the U list is the set of adjacent leaves (direct P2P), the W list the descendants of neighbours of B whose parents are adjacent to B but which are not adjacent to B themselves (M2P), and the X list the dual (boxes C with B in W(C), handled by P2L)
Tree Construction Cost: sorting n points by Morton key O(n*log n), or O(n) by radix sort, and building the interaction lists is O(n) with the 2:1 balance
Load Balancing Of The FMM: partition the Morton ordered leaves by weighted cost (P2P and M2L counts) into contiguous chunks; the essential tree communication volume per process scales like the surface of its subdomain
Fixed Particle Number Per Leaf Tradeoff: with s points per leaf the near field costs about 3**d*s*N operations and the far field about 189*c(p)*N/s in 3D with c(p) the cost of one M2L translation, so the optimum s balances the two and grows with the expansion order p
FMM Error Measurement: the relative error of an FMM run is estimated by direct summation at a random subset of 100 to 1000 targets, with L2 relative error as the figure of merit (digits = -log10 error)
Two Dimensional FMM Measured Error: for one unit source at w = 0.5 + 0.4i and evaluation point z = 3 + i (ratio abs(w/z) = 0.20) the error of the complex log potential with p = 2, 5, 10 terms is 1.4e-3, 7.9e-6 and 1.8e-9 against the bounds 3.5e-3, 1.4e-5 and 2.7e-9 (measured), about 0.7 digits per term
Tree Code Versus FMM Crossover: treecodes have small constants and win for small N and low accuracy, while the FMM wins for large N and high accuracy because its cost is linear with controlled error

==================== NEWTON AND FIXED-POINT INVERSION OF MATRICES AND OPERATORS ====================

Iterative Inversion Rules:

Neumann Series Inverse: (I - B)**(-1) = sum_(k>=0) B**k for norm(B) < 1 with truncation error at most norm(B)**(N+1)/(1 - norm(B)) after N terms
Newton-Schulz Iteration: X_(k+1) = X_k*(2*I - A*X_k) converges quadratically to A**(-1) if norm(I - A*X_0) < 1 (for example X_0 = A^T/(norm(A)_1*norm(A)_inf)); the residual satisfies I - A*X_(k+1) = (I - A*X_k)**2 exactly
Newton-Schulz Cost: two matrix multiplications per step, no linear solves, fully parallel and fits GPU matrix multiplication; accuracy 1e-16 needs about log2(log(1/eps)/log(1/rho_0)) + a few steps
Newton Iteration For The Matrix Sign Function: X_(k+1) = (X_k + X_k**(-1))/2 with X_0 = A converges quadratically to sign(A) when A has no imaginary eigenvalues (Higham); scaling by norm ratios speeds the transient
Third Order Hyperpower Iteration: X_(k+1) = X_k*(3*I - 3*A*X_k + (A*X_k)**2) = X_k*(I + R_k + R_k**2) with R_k = I - A*X_k gives R_(k+1) = R_k**3 (cubic convergence), and the order q hyperpower X_(k+1) = X_k*(I + R_k + .. + R_k**(q-1)) gives R_(k+1) = R_k**q at a cost of about q matrix products
Newton For Scalar Reciprocal: x_(k+1) = x_k*(2 - a*x_k) converges quadratically to 1/a for x_0 in (0, 2/a) because the relative error r_k = 1 - a*x_k satisfies r_(k+1) = r_k**2
Newton For Square Root: x_(k+1) = (x_k + a/x_k)/2 converges quadratically for a > 0 and any x_0 > 0, with relative error e_(k+1) = e_k**2/(2*(1 + e_k))
Fixed Point Theorem And Inversion: if g is a contraction with Lipschitz constant L < 1 the solution of x = g(x) exists uniquely and the error after k iterations is at most L**k*norm(x_1 - x_0)/(1 - L); applied to x = y - h(x) it inverts F = I + h
Fixed Point Linear Convergence Rate: for the damped iteration x_(k+1) = x_k - alpha*(F(x_k) - y) with F strongly monotone m and Lipschitz L the contraction factor is sqrt(1 - 2*alpha*m + alpha**2*L**2), minimal sqrt(1 - m**2/L**2) at alpha = m/L**2
Jacobi And Gauss-Seidel Inversion: for A = D - R with spectral radius rho(D**(-1)*R) < 1 the Jacobi iteration x_(k+1) = D**(-1)*(R*x_k + b) converges linearly with rate rho; strict diagonal dominance is sufficient
Inverse Via Deflation And Rank One Updates: Sherman-Morrison (A + u*v^T)**(-1) = A**(-1) - A**(-1)*u*v^T*A**(-1)/(1 + v^T*A**(-1)*u) allows learned maps with low rank corrections to be inverted in O(d**2)
Woodbury Identity: (A + U*C*V)**(-1) = A**(-1) - A**(-1)*U*(C**(-1) + V*A**(-1)*U)**(-1)*V*A**(-1), the structure behind HODLR and low rank plus diagonal covariance inversion
Anderson Acceleration: x_(k+1) = sum_i alpha_i*g(x_(k - m + i)) with alpha minimising norm(sum_i alpha_i*(g(x_i) - x_i)) subject to sum alpha_i = 1 is equivalent to a multisecant quasi-Newton method and for linear g equivalent to GMRES (Walker-Ni, Fang-Saad)
Inversion Of Neural Network Layers Rules: a linear layer is inverted by a linear solve, a monotone activation by its inverse function, a residual layer x + g(x) by the fixed point iteration (if Lip(g) < 1), an affine coupling layer exactly in closed form, and a convolution by FFT division when the kernel has no zero Fourier coefficient
Convolution Inversion By FFT Division: a periodic convolution y = k * x is inverted by x_hat = y_hat/k_hat when k_hat has no zeros; its log determinant is sum_omega log abs(k_hat(omega)), and small k_hat produce noise amplification of 1/min abs(k_hat)
Circular Convolution Flow Layer: y = k * x on a periodic domain with learned kernel k (Hoogeboom et al. 2019) has exact inverse by FFT and log abs det = sum_omega log abs(k_hat(omega)), as a flow component alternative to the 1x1 convolution

==================== LAPLACE ASYMPTOTICS AND TAUBERIAN INVERSION ====================

Asymptotic Inversion Rules:

Watson Lemma: if f(t) ~ sum_(n>=0) a_n*t**(n + lambda) as t -> 0+ with lambda > -1 and f of exponential order then F(s) ~ sum_(n>=0) a_n*Gamma(n + lambda + 1)/s**(n + lambda + 1) as s -> inf (so the large s behaviour of F gives the small t behaviour of f termwise)
Initial And Final Behaviour From Poles: the singularity of F with the largest real part at s_0 (a pole of order m with coefficient c) gives f(t) ~ c*t**(m-1)*e**(s_0*t)/(m - 1)! as t -> inf; a branch point s_0 with F ~ c*(s - s_0)**(-alpha) gives f(t) ~ c*t**(alpha - 1)*e**(s_0*t)/Gamma(alpha)
Karamata Tauberian Theorem: if f >= 0 and F(s) ~ C*s**(-rho) as s -> 0+ (rho >= 0) then the integral(0..t) f(u) du ~ C*t**rho/Gamma(rho + 1) as t -> inf; with monotone f the pointwise asymptotics f(t) ~ C*t**(rho - 1)/Gamma(rho) follow (monotone density theorem)
Abelian Direction: if f(t) -> L as t -> inf then s*F(s) -> L as s -> 0+ (final value, and the converse needs a Tauberian condition such as f monotone or bounded variation)
Laplace Method Saddle Point Inversion: f(t) = (1/(2*pi*i))*integral F(s)*e**(s*t) ds is approximated for large t by the saddle point s_* of phi(s) = log F(s) + s*t, phi'(s_*) = 0 on the real axis to the right of the singularities, giving f(t) ~ e**(phi(s_*))/sqrt(2*pi*phi''(s_*)) (for F positive on the real axis and phi''(s_*) > 0)
Saddle Point Inversion Of Moment Generating Functions: for a density f with cumulant generating function K = log E[e**(s*X)] the saddle point approximation is f(x) ~ exp(K(s_hat) - s_hat*x)/sqrt(2*pi*K''(s_hat)) with K'(s_hat) = x; the relative error is O(1/n) for sums of n iid variables and the renormalised approximation is exact for the gamma density (Daniels 1954)
Heaviside Expansion For Meromorphic F: f(t) = sum_k Res(F(s)*e**(s*t), s_k) with simple poles giving the sum of F(s)*(s - s_k) evaluated at s_k times e**(s_k*t); the series converges for t > 0 only if F decays on large circles (Jordan's lemma conditions)
Inversion Of Fractional Order Transforms: F(s) = s**(alpha - beta)/(s**alpha + a) has f(t) = t**(beta - 1)*E_(alpha,beta)(-a*t**alpha) with Mittag-Leffler function E_(alpha,beta)(z) = sum_(k>=0) z**k/Gamma(alpha*k + beta); the series is evaluated stably only for small abs(a*t**alpha) and by contour integrals otherwise
Mittag-Leffler Large Argument: E_(alpha,1)(-x) ~ 1/(x*Gamma(1 - alpha)) as x -> inf for 0 < alpha < 1, algebraic (not exponential) decay, in contrast to the e**(-x) of alpha = 1

==================== STABILITY MEASURES AND STRUCTURED OPERATOR IDENTITIES ====================

Inversion Stability And Structured Operator Rules:

Linearity Of Inversion Formulas: every fixed-node method has f(t) ~ sum_k w_k(t)*F(z_k) with weights independent of F, so a perturbation of the data by delta_k changes the output by at most sum_k abs(w_k)*abs(delta_k), the L1 norm of the weights is the stability (Lebesgue-type) constant
Stehfest Stability Constant: sum_k abs(V_k) = 2354 (N = 6), 5.45e4 (N = 8), 1.25e6 (N = 10), 2.86e7 (N = 12), 6.54e8 (N = 14), 1.49e10 (N = 16) (exact), so with relative data error eps the absolute error in f is about (ln(2)/t)*sum abs(V_k)*eps*max abs(F); the method needs data accurate to more digits than the result
Conjugate Symmetry Of Inversion Data: for real f the transform satisfies F(conj(s)) = conj(F(s)), so Fourier-series and contour methods need only half of the nodes (upper half plane) and take real parts
Dubner-Abate Cosine Form: for real causal f, f(t) = (2*e**(c*t)/pi)*integral(0..inf) Re F(c + i*omega)*cos(omega*t) d omega and equivalently -(2*e**(c*t)/pi)*integral(0..inf) Im F(c + i*omega)*sin(omega*t) d omega, valid at continuity points t > 0
Fourier Relation Of Laplace Inversion: e**(-c*t)*f(t) is the inverse Fourier transform of omega -> F(c + i*omega), so every Fourier inversion algorithm (including non-uniform and rational approximations) gives a Laplace inversion algorithm
Matrix Free Application: methods needing only evaluations of F(z) at complex z (Talbot, Euler, de Hoog) apply to F(s) = u^T*(s*I - A)**(-1)*b by one sparse complex linear solve per node, parallel across nodes
Toeplitz Matrix Vector Product: an n x n Toeplitz matrix times a vector is computed in O(n*log n) by embedding in a circulant matrix of size 2*n - 1 and using FFTs (verified for n = 5: embedded product equals the direct product exactly)
Circulant Eigenvalues: a circulant matrix with first column c has eigenvectors the Fourier vectors and eigenvalues the discrete Fourier transform of c; its inverse, determinant and powers cost O(n*log n)
Kronecker Product Identity: (A kron B)*vec(X) = vec(B*X*A^T) (column stacking vec), so a product with a Kronecker structured matrix of size n**2 costs O(n**3) instead of O(n**4) (verified for 3 x 3 matrices to 4e-16)
Exponential Kernel Is Semiseparable: for the Ornstein-Uhlenbeck covariance k(x, y) = exp(-abs(x - y)/ell) on ordered points the matrix has semiseparable rank 1 (k(x, y) = e**(-x/ell)*e**(y/ell) for y < x) with an exactly tridiagonal inverse, so Gaussian process solves cost O(n)
Matern State Space Form: the Matern kernel with nu = p + 1/2 is the covariance of a linear stochastic differential equation of order p + 1, so one dimensional Gaussian process regression is a Kalman smoother with cost O(n*(p + 1)**3) (Hartikainen-Sarkka)
Rank Of Helmholtz Far Field Blocks: for two clusters of diameter a separated by distance at least a the numerical rank of the e**(i*k*r)/r block grows like (k*a)**(d - 1) (not independent of k), the reason that low frequency FMM and high frequency (directional) FMM require different structures
Nested Dissection Direct Solver Cost: sparse factorization of a 2D grid problem with n unknowns costs O(n**(3/2)) flops and O(n*log n) memory, a 3D problem O(n**2) flops and O(n**(4/3)) memory (George 1973); hierarchical compression of the dense Schur complements lowers these exponents
Direct Summation Round-Off: the floating point error of a direct sum of N terms grows like sqrt(N)*eps_machine typically (N*eps_machine worst case), so FMM accuracy requests beyond about 1e-14 gain nothing for large N
Variance Of Filtered Backprojection: white noise of variance sigma**2 in the projections gives pixel variance proportional to sigma**2*integral abs(H(omega))**2 d omega, with H the filter; the ramp filter gives 2*omega_max**3/3 so variance grows like omega_max**3 (resolution costs noise cubically) and windows reduce it
Radon Backprojection Of A Point: R*(R delta)(x) = 2/abs(x) in 2D, a 1/r blur whose inverse is the ramp filter, the reason unfiltered backprojection is blurred
General Dimension Radon Inversion: in R**n, f = (1/2)*(2*pi)**(1 - n)*R*(Lambda**(n-1) R f) with Lambda**(n-1) the multiplier abs(sigma)**(n-1) in the s variable (Riesz potential); n = 2 gives the ramp filter and n = 3 the local second derivative form

Neural Operator Approximation Theory Rules:

Kolmogorov n-Width: d_p(S) = inf over p dimensional subspaces V of sup_(u in S) dist(u, V); any method whose output lies in a fixed p dimensional subspace (a DeepONet with fixed trunk of width p, a PCA output basis) has uniform error at least d_p(G(K)) on K
Width Decay For Parametric PDE: for elliptic problems with affine parametric coefficients whose basis functions have norms in l**q with q < 1 the n-width of the solution set decays like n**(-(1/q - 1/2)) (Cohen-DeVore 2015), which is why reduced bases and neural operators can be efficient for them
Slow Width Decay For Transport: for advection dominated problems with moving discontinuities the n-width decays slowly (at best algebraically with a small exponent), so linear subspace methods (POD, fixed trunk) need many modes, and nonlinear approximation (adaptive or moving basis) is needed
Encoding Error From Sensor Sampling: representing an input u in H**s(D) by m point values on a quasi-uniform grid loses about m**(-s/d) in the reconstruction of u (sampling theorem for Sobolev functions), contributing to the DeepONet encoding error
PCA Projection Error: for inputs with covariance eigenvalues lambda_j in decreasing order the mean square error of the rank d PCA projection is exactly sum_(j>d) lambda_j (Karhunen-Loeve), so fast eigenvalue decay of the input measure (smooth Gaussian random fields) justifies a small encoder
Amortisation Break-Even: if a classical solver costs c_s per query and a trained neural operator c_n per query with total training data and training cost C, the neural operator is cheaper after C/(c_s - c_n) queries
Distribution Shift Of Operator Surrogates: error guarantees are with respect to the input measure used in training (in L2(mu)), not worst case; out-of-distribution inputs (different correlation length, sharper coefficients) can have errors an order of magnitude larger
Green Function Structure Exploited By Operators: for linear elliptic PDE the solution operator is u(x) = integral G(x, y) f(y) dy, so a neural operator with a learned kernel layer reproduces it exactly in one layer when the kernel network represents G, and hierarchical (multipole) layers represent the off-diagonal low rank structure of G

Koopman And DMD Supplementary Rules:

Perron-Frobenius Operator: for a nonsingular map F the operator P acts on densities by integral(A) (P f) d mu = integral(F**(-1)(A)) f d mu; in one dimension (P f)(y) = sum over x in F**(-1)(y) of f(x)/abs(F'(x)); P and the Koopman operator are adjoint, <P f, g> = <f, K g>
Invariant Density Of The Logistic Map: for F(x) = 4*x*(1 - x) the invariant density is rho(x) = 1/(pi*sqrt(x*(1 - x))) (verified algebraically: the two preimages x = (1 +- sqrt(1 - y))/2 give (P rho)(y) = 2*(2/(pi*sqrt(y)))/(4*sqrt(1 - y)) = 1/(pi*sqrt(y*(1 - y))))
Invariant Densities Of Classical Maps: the doubling map x -> 2*x mod 1 and the tent map have the uniform density, the Gauss map x -> 1/x mod 1 has rho(x) = 1/(ln(2)*(1 + x)); these are the eigenfunctions at eigenvalue 1 of the Perron-Frobenius operator that Ulam and EDMD approximate
DMD Eigenvalue Interpretation: a DMD eigenvalue lambda for snapshot spacing Delta t corresponds to the continuous time eigenvalue log(lambda)/Delta t, with growth rate Re(log lambda)/Delta t and angular frequency Im(log lambda)/Delta t; abs(lambda) < 1 decays, abs(lambda) = 1 is neutral
DMD As Arnoldi (Rowley et al. 2009): for a Krylov sequence x_0, A*x_0, .., A**m*x_0 the DMD eigenvalues are the Ritz values of A on the Krylov space, and the DMD modes are the corresponding Ritz vectors
Optimal Hard Threshold For DMD Rank (Gavish-Donoho 2014): for an n x n data matrix with unknown i.i.d. noise the optimal singular value cutoff is 2.858 times the median singular value, and 4/sqrt(3)*sqrt(n)*sigma (about 2.309*sqrt(n)*sigma) for known noise level sigma, minimising the asymptotic mean squared error of the low rank estimate
Sparsity Promoting DMD (Jovanovic et al. 2014): choose the amplitudes alpha minimising the reconstruction error plus gamma*norm(alpha)_1 to select a small number of dominant modes, followed by a polish step with the fixed sparsity pattern
Multi-Resolution DMD: apply DMD recursively on time windows (slow modes removed, then fast modes on sub-windows) to capture multi-scale or intermittent dynamics (Kutz et al. 2016)
Hankel DMD Convergence (Arbabi-Mezic 2017): for ergodic systems with quasi-periodic components the eigenvalues of the delay embedded DMD operator converge to the Koopman eigenvalues on the unit circle as the number of snapshots and delays grow
Self Adjoint Koopman Operator: for a reversible Markov chain with stationary distribution pi the Koopman operator is self adjoint on L2(pi) with real eigenvalues in [-1, 1], and the implied timescales t_i = -tau/log(lambda_i) measure the relaxation times used in Markov state models
VAMP Score (Wu-Noe): the variational approach for Markov processes maximises sum_i sigma_i**2 (VAMP-2) of the whitened Koopman operator over the feature space, a variational bound on the sum of the squared singular values of the true operator (VAMPnets use neural features, Mardt et al. 2018)
EDMD Sampling Rate For IID Data: for snapshots drawn i.i.d. from mu the statistical error of the EDMD Gram and cross matrices decays like M**(-1/2) entry-wise; for a single ergodic trajectory the same rate holds with an effective sample size reduced by the autocorrelation time

Regularisation Supplementary Rules:

Tikhonov Bias And Variance Per Component: with x_j^+ the true coefficient and noise level delta in the data coefficient the Tikhonov estimate has bias (lambda/(sigma_j**2 + lambda))*x_j^+ and variance delta**2*sigma_j**2/(sigma_j**2 + lambda)**2, which is largest for sigma_j**2 = lambda
Effective Degrees Of Freedom: trace of the Tikhonov influence matrix is sum_j sigma_j**2/(sigma_j**2 + lambda), decreasing from the rank to 0 as lambda grows; the number of components effectively retained
Augmented Least Squares Form: the Tikhonov problem min norm(A*x - b)**2 + lambda*norm(L*x)**2 equals the ordinary least squares problem for the stacked matrix [A; sqrt(lambda)*L] and stacked data [b; 0], solved by QR without forming the normal equations (which would square the condition number)
Early Stopping Versus Tikhonov: Landweber after k steps with step omega has filter 1 - (1 - omega*sigma**2)**k, close to 1 - exp(-k*omega*sigma**2), which transitions at the same scale sigma**2 ~ 1/(k*omega) as the Tikhonov filter with lambda ~ 1/(k*omega)
Lasso Zero Solution Threshold: x = 0 solves min 1/2*norm(A*x - b)**2 + lambda*norm(x)_1 if and only if lambda >= norm(A^T*b)_inf, so the regularisation path is computed from lambda_max = norm(A^T*b)_inf downward
Lasso Optimality Conditions: x solves the lasso iff A^T*(b - A*x) is in lambda*subdifferential of norm(x)_1, i.e. (A^T*(b - A*x))_i = lambda*sign(x_i) for x_i != 0 and abs((A^T*(b - A*x))_i) <= lambda for x_i = 0
Elastic Net And Group Lasso: elastic net adds (mu/2)*norm(x)_2**2 to the L1 penalty, giving a strongly convex problem with grouped selection; the group lasso penalty sum_g norm(x_g)_2 has block soft threshold prox (1 - lambda/norm(x_g))_+*x_g
Bregman Iteration (Osher et al.; Yin et al. 2008): u_(k+1) = argmin J(u) + (1/2)*norm(A*u - f_k)**2 with f_(k+1) = f_k + (f - A*u_(k+1)) adds the residual back and restores the contrast lost by the penalty (for J = TV or L1); stopping by the discrepancy principle regularises
Split Bregman And ADMM (Goldstein-Osher): the split Bregman algorithm for TV and L1 problems is equivalent to ADMM on the split d = grad(u) (Esser 2009), with shrink steps for d and a linear solve for u
Donoho-Tanner Phase Transition: for Gaussian measurement matrices with ratio delta = m/N the L1 minimisation recovers s-sparse vectors with rho = s/m below a sharp curve rho_W(delta) and fails above it; asymptotically rho_W(delta) ~ 1/(2*log(1/delta)) as delta -> 0, matching m ~ 2*s*log(N/s)
Statistical Dimension Threshold (Amelunxen et al.): convex demixing and regularised inverse problems with a Gaussian measurement of m samples succeed with high probability when m exceeds the statistical dimension of the descent cone of the regulariser at the solution, and fail below it, with a transition of width O(sqrt(N))
Matrix Completion Sample Complexity: an n x n matrix of rank r with incoherent factors is recovered by nuclear norm minimisation from m >~ n**(6/5)*r*log(n) random entries (Candes-Recht 2009), improved to n*r*log(n)**6 (Candes-Tao) and n*r*log(n)**2 (Recht 2011)
Maximum A Posteriori Versus Posterior Mean For Sparse Priors: for a Laplace prior the MAP estimate (lasso) is exactly sparse while the posterior mean is not sparse at all and has smaller mean squared error; the Bayesian cost function that MAP optimises is not the mean squared error (Gribonval 2011)
Empirical Bayes For The Regularisation Parameter: with prior N(0, tau**2*I) and noise variance sigma**2 the log evidence is -(1/2)*y^T*(sigma**2*I + tau**2*A*A^T)**(-1)*y - (1/2)*log det(sigma**2*I + tau**2*A*A^T) + const, and maximising it over tau gives lambda = sigma**2/tau**2 without the noise-level based discrepancy rule
Laplace Approximation Of The Posterior: around the MAP point the posterior covariance is approximately (J^T*Gamma**(-1)*J + C_0**(-1))**(-1) with J the Jacobian of the forward map, exact for linear Gaussian problems and a first order approximation otherwise
Whitened Data Misfit: noise with covariance Gamma is incorporated by weighting, norm(Gamma**(-1/2)*(A*x - y))**2, so that regularisation parameters become dimensionless and the discrepancy value is the number of data points

Flow And Manifold Supplementary Rules:

Conditional Normalising Flow: z = f(x; c) with a base N(mu(c), diag(sigma(c)**2)) or conditioning of the parameters of each layer on c gives the density p(x\|c) = p_Z(f(x; c); c)*abs(det J_f(x; c)) with the same triangular structure
Gaussian Base Log Density: log N(z; 0, I) = -(1/2)*norm(z)**2 - (d/2)*log(2*pi), so the negative log likelihood of a flow is (1/2)*norm(f(x))**2 + (d/2)*log(2*pi) - log abs det J_f(x); one nat equals 1/ln(2) = 1.4427 bits
Stereographic Projection Flow: the map from R**n to the sphere S**n minus the north pole x -> (2*x, abs(x)**2 - 1)/(1 + abs(x)**2) is a diffeomorphism with volume element (2/(1 + abs(x)**2))**n dx, used to move densities between a Euclidean base and the sphere
Mobius Transformation On The Circle: for the disc automorphism phi_a(z) = (z - a)/(1 - conj(a)*z), abs(a) < 1, the derivative on the unit circle is abs(phi_a'(e**(i*theta))) = (1 - abs(a)**2)/abs(1 - conj(a)*e**(i*theta))**2 (the Poisson kernel), a one parameter flow layer for circular data
Circular Spline Flows (Rezende et al. 2020): monotone rational quadratic spline maps of the circle (periodic derivatives, identical end values) are diffeomorphisms of the circle and compose with Mobius layers for directional data
Additive Logistic Transform: x_i = e**(y_i)/(1 + sum_(j<K) e**(y_j)) for i < K and x_K = 1/(1 + sum_j e**(y_j)) maps R**(K-1) to the open simplex with Jacobian determinant prod_(i=1..K) x_i (Aitchison)

==================== FUNCTION-VALUE KERNELS: POLYNOMIAL, RATIONAL AND TABLE METHODS, RANGE REDUCTION, RECIPROCAL ESTIMATES, ACCURACY CLASSES AND VECTORISED SPECIAL FUNCTIONS ====================

Polynomial kernels for function values: Taylor, Chebyshev, minimax and the error laws:
| method / quantity | statement (measured values: float64 or Decimal evaluation of the stated formula, or float32 emulation with FMA, ULP against float64 math.*) |
|---|---|
| **Error laws** | |
| Taylor remainder law for a kernel | degree-d Taylor of exp on [-a, a], a = ln(2)/2: remainder bound a**(d+1)/(d+1)! = 5.16e-09 at d = 7, the relative error at r = -a is 7.03e-09 (the factor 1.36 = exp(a)-class growth between the bound and the relative error at the left end): Taylor error scales like a**(d+1) |
| Chebyshev minimax error law | for an entire function with f**(d+1) close to f on [-a, a] the minimax relative error of degree d is E_d = a**(d+1)/((d+1)! * 2**d): for exp, a = ln(2)/2, d = 3, 5, 7, 9, 11 law/Remez = 1.005 / 1.004 / 1.003 / 1.002 / 1.002: agreement to 0.3 percent (Remez d = 7: 4.02e-11, law 4.03e-11) |
| Minimax error law for odd functions | sin on [-pi/4, pi/4], odd degree 7 (best degree-8 polynomial): law a**9/(9!*2**8) = 1.22e-09 absolute, 1.73e-09 relative to sin(a); measured relative minimax 3.24e-09 (law within a factor 1.9: for odd target the weight 1/sin makes the relative error larger than the absolute law) |
| Equioscillation (Chebyshev alternation theorem) | the best degree-d approximation has an error curve touching +E and -E alternately at d + 2 points; verified for exp d = 5: 7 alternation points of 7; Remez exchange converges quadratically (the reference points move to the extrema of the error each round) |
| Interval-halving factor | halving the reduced interval multiplies the minimax error by 2**-(d+1): exp d = 5, a = ln(2)/2 versus a = ln(2)/4: 7.49e-08 versus 1.17e-09, ratio 63.8 (2**6 = 64) |
| **Taylor versus Chebyshev versus minimax** | |
| Chebyshev-node interpolation versus minimax | relative error ratio Chebyshev interpolant / minimax for exp on [-ln2/2, ln2/2]: d=3: 1.33, d=4: 1.35, d=5: 1.36, d=6: 1.36, d=7: 1.37, d=8: 1.37, d=9: 1.39; sin odd degrees 5, 7, 9: 1.050, 1.051, 1.052: interpolation at Chebyshev points is within 1.4 times of the optimum and needs no iteration |
| Taylor versus minimax penalty | exp on [-ln2/2, ln2/2]: Taylor/minimax error ratio d=3: 11, d=5: 43, d=7: 175, d=9: 704; sin odd degrees 5, 7, 9: 34, 136, 544: Taylor needs about 2 more degrees than minimax for the same accuracy |
| Chebyshev economisation of a Taylor polynomial | Taylor degree 12 of exp on [-a, a] economised (higher Chebyshev terms dropped) to degree 5, 6, 7, 8: relative error 1.04e-07, 2.59e-09, 5.61e-11, 1.08e-12 versus minimax 7.49e-08, 1.86e-09, 4.02e-11, 7.74e-13: economisation is within 1.4 of minimax and avoids Remez |
| **Degree selection by target accuracy (minimax degree of the reduced-range kernel)** | |
| Target 2**-8 (bfloat16 significand) and 2**-11 (float16) | minimax degree of the kernel: exp 2 / 3, sin (odd) 3 / 3, cos (even) 2 / 4, ln(1 + r) 3 / 4, atan on [0, tan(pi/8)] (odd) 3 / 5; each pair is (2**-8, 2**-11) |
| Target 2**-24 (float32) and 2**-53 (float64) | minimax degree: exp 6 / 11, sin (odd) 7 / 13, cos (even) 6 / 12, ln(1 + r) 9 / 20, atan on [0, tan(pi/8)] (odd) 9 / 21, atan on [0, 1] 17 / 39, erf (odd, [0, 1]) 11 / 23, sinh (odd, [0, 1]) 7 / 13; each pair is (2**-24, 2**-53) |
| Taylor degree for the same targets (2**-24 / 2**-53) | exp 7 / 13, sin 9 / 15, cos 8 / 16, ln(1 + r) 16 / 38, atan on [0, tan(pi/8)] 15 / 37, erf 19 / 33; atan on [0, 1] has no Taylor kernel (ratio 1 at the endpoint) |
| Degree selection rule | smallest d with E_d <= 2**-p * safety, p = target bits (8, 11, 24, 53); for the exp-type law d is the least integer with a**(d+1)/((d+1)! 2**d) <= 2**-p; the target must leave room for evaluation rounding (kernel ULP at degree 7: 0.77 against polynomial error 4.02e-11) |
| **Structure, weights and coefficient rounding** | |
| Fixed leading coefficients (1 + r + r**2*P) | forcing exp(0) = 1 and slope 1 costs accuracy: degree 7: constrained minimax 1.08e-09 versus free minimax 4.02e-11 (27 times); degree 6: 5.13e-09, degree 8: 3.52e-12; sin = r + r**3*P (degree 7): constrained 3.79e-09 versus free 3.24e-09 (1.17 times); cos = 1 - r**2/2 + r**4*P (degree 8): constrained 1.16e-10 |
| Relative versus absolute weight | exp degree 7 on [-ln2/2, ln2/2]: absolute-error minimax has relative error 5.72e-11, relative-error minimax 4.02e-11 (factor 1.42); floating-point kernels need the relative weight 1/f |
| Rounding the coefficients to float32 | free degree-7 exp minimax 4.02e-11 becomes 1.98e-09 after rounding every coefficient to float32 (49 times worse: rounding at 2**-24 relative on coefficients near 1, 1, 0.5 dominates); coefficients should be fitted with the rounding in the loop or the leading terms kept exact (constrained structure: Cephes set 1.10e-09 in float64) |
| Even and odd structure | sin(r) = r*q(r**2), cos(r) = c(r**2): degree-7 sine uses 4 coefficients in t = r**2 and one multiply by r, half the multiplies of a general degree-7 polynomial; error is measured on the weight 1/(q) so that the relative error of the function equals that of q |
| Scheme choice, depth model | Horner d FMAs in one chain (4*d cycles at latency 4), Estrin ceil(log2(d+1)) FMA levels: degree 7: 28 versus 12 cycles (15 on two pipes, list-scheduled), degree 15: 60 versus 16 (23 on two pipes); Estrin changes the rounding (differs from Horner on 34.3 percent of inputs by up to 2 ULP) |

Rational (Pade) value kernels:
| method / quantity | statement (measured values: float64 or Decimal evaluation of the stated formula, or float32 emulation with FMA, ULP against float64 math.*) |
|---|---|
| Pade [m/m] of exp: coefficients and error constant | p_k = (2m - k)! m!/((2m)! k! (m - k)!), q_k = (-1)**k p_k; error constant (m!)**2/((2m)!*(2m+1)!) * x**(2m+1): max relative error on [-ln2/2, ln2/2] measured / constant formula: m=2: 6.99e-06 / 6.94e-06; m=3: 5.99e-09 / 5.96e-09; m=4: 2.85e-12 / 2.84e-12; m=5: 1.11e-15 / 8.61e-16 (m = 5 limited by double rounding) |
| Pade versus minimax polynomial at equal FMA count | [3/3] (6 FMAs + 1 division) gives 5.99e-09, Taylor degree 6 gives 1.61e-07, minimax degree 6 1.86e-09: for the entire function exp the rational form beats Taylor but not minimax of the same operation count; rational kernels pay off for functions with poles, saturation or branch points (tanh, erf tails, atan, gamma ratios) |
| Lambert continued fraction for tanh | tanh(x) = x/(1 + x**2/(3 + x**2/(5 + x**2/(7 + ...)))): truncated at depth n the max relative error is (n = 3, 4, 5, 6, 8) on [0, 1]: 6.24e-06, 6.16e-08, 4.25e-10, 2.15e-12, 4.44e-16; on [0, 3]: 5.23e-03, 4.02e-04, 2.24e-05, 9.44e-07, 8.19e-10 |
| Estrin on numerator and denominator | numerator and denominator trees are independent: depth ceil(log2(m+1)) each, then one division; critical path = Estrin depth + division latency, versus d_num or d_den FMAs for Horner; total issue slots 2m + (powers) + 1 division |
| Division inside a rational kernel | replace the final division by a reciprocal estimate plus Newton step when the kernel target is 3 ULP or looser (rcp14 plus one step: 1.03 ULP, rcpps plus one step: 3.25 ULP), keep the true division for the 1 ULP class |

Range reduction methods and when each is needed:
| method / quantity | statement (measured values: float64 or Decimal evaluation of the stated formula, or float32 emulation with FMA, ULP against float64 math.*) |
|---|---|
| **Additive reduction with exact multiples (Cody-Waite)** | |
| Cody-Waite exactness condition | x - k*C with C = C1 + C2 + C3: each C_i must have at most p - ceil(log2(kmax)) significant bits so that k*C_i is exact without FMA (p = 24 or 53); with FMA the products are exact for any C_i and only the partial differences need care; ln(2) float32: C1 = 355/512 (9 bits, kmax 2**15); float64: C1 has 32 bits (kmax 2**20) |
| Residual of the splits | ln(2) float32 (2 parts): 1.65e-12; ln(2) float64 (2 parts): 1.16e-26; pi/2 float32 (1, 2, 3 parts): 7.55e-08, 5.39e-15, 3.28e-22; pi/2 float64 (fdlibm pio2_1 + tail, two stages, three stages with tails): 3.52e-27, 1.01e-37, 7.40e-49 |
| Parts needed versus argument size, float32 (measured) | sin kernel max ULP: one part: 1297 (x in [0.01, pi]); two parts: 1.28-1.49 for random x up to 1e4, 27 and 74 ULP on [1e4, 1e5], [1e5, 1e6], and 1954 ULP on adversarial k <= 1e3; three parts: 1.28-1.49 ULP for random x up to 1e6, 0.99 ULP adversarial for k <= 1e3 and 1.39 for k <= 1e5, but 93 ULP for k in [1e5, 4e6]: three parts are a valid kernel to abs(x) about 1.6e5 |
| Parts needed versus argument size, float64 (plain products, my own scheme: r = ((x - k*P1) - k*P2) - k*P3, x = nearest double to k*pi/2) | relative error of r: one part 1.0e+08 (k <= 1e3), two parts 9.5e-02, three parts 4.0e-12; k about 1e6: 1.2e+08, 3.6e-02, 2.8e-12; k about 1e9: three parts 398: plain three parts without tails are no longer accurate near multiples of pi/2 beyond k about 1e6 and fail at 1e9, where Payne-Hanek is required |
| Reduction error budget | exp: absolute error of r is the relative error of the result (float32 CW: 1.50e-08 versus single constant 2.42e-07); sin and cos near their zeros need the relative accuracy of r, so the tail words (pio2_1t, pio2_2t, ...) are required there, not only the extra parts |
| **Payne-Hanek and exponent/mantissa split** | |
| Payne-Hanek window | x = mant*2**ex, t = x*(2/pi) with 2/pi stored to ex + W fractional bits: absolute error of the fraction below mant*2**-W < 2**(p-W); relative error of r = distance-to-multiple^-1 times that: float32 inputs nearest a multiple of pi/2 (distance 2**-25 .. 2**-26): W = 48: 3.04e+00, 64: 4.26e-05, 80: 5.13e-10, 96: 1.02e-14, 128: 2.56e-24; W = p_in + guard(25) + p_out = about 73 bits for float32 |
| Exponent and mantissa split for logarithms | bits(x) - bits(sqrt(2)/2) shifted gives e, masking gives m in [sqrt(2)/2, sqrt(2)): float32 constant 0x3f3504f3, float64 constant 0x3fe6a09e667f3bcd (the bit patterns of the float values of sqrt(2)/2); verified on 3e5 float32 normals |
| Reciprocal reduction for atan, asin and friends | atan(x) = pi/2 - atan(1/x) (x > 0) and atan(z) = pi/4 + atan((z - 1)/(z + 1)) shrink [0, inf) to [0, tan(pi/8)]: degree 17 on [0, 1] versus degree 9 on [0, 0.41421356] for 2**-24, degree 39 versus 21 for 2**-53 |

Table-driven methods: Tang, Gal accurate tables, in-register tables, piecewise interpolation:
| method / quantity | statement (measured values: float64 or Decimal evaluation of the stated formula, or float32 emulation with FMA, ULP against float64 math.*) |
|---|---|
| Tang table-driven exp, degree and table size law | exp(x) = 2**m * T[j] * exp(r), abs(r) <= ln(2)/(2N), T[j] = 2**(j/N); minimax relative error E_d(N) = (ln(2)/(2N))**(d+1)/((d+1)! * 2**d): N=64, d=5: law 1.09e-18 versus Remez 1.09e-18; N=128, d=4: 7.58e-17 versus 7.58e-17; N=32, d=2: 5.29e-08 versus 5.29e-08; N=8, d=3: 1.83e-08 versus 1.83e-08 |
| Smallest N for a given degree (minimax, relative error below the target) | float64 (2**-53): d = 2: N = 32768; d = 3: N = 1024; d = 4: N = 128; d = 5: N = 64; float32 (2**-24): d = 1: N = 1024; d = 2: N = 32; d = 3: N = 8; d = 4: N = 4 |
| Table budget | bytes = N * sizeof(T): float64 N = 128 -> 1 KiB (degree 4), N = 64 -> 512 bytes (degree 5), N = 1024 -> 8 KiB (degree 3); one dependent load after the index extraction; for float32 N = 8, 16, 32 (32, 64, 128 bytes) fit one or two vector registers and need no memory access |
| Gal accurate tables | choose each table abscissa x_j + delta_j so that f(x_j + delta_j) lies extremely close to a floating-point number: searching K = 1024 offsets of size 2**-30 for 2**x at x = j/64 (float32 target): mean distance to the float32 grid 0.261 ULP at the plain abscissa, 0.000528 ULP after the search (gain 493 times, 8.9 bits, expected 1/(4K) = 0.000244), max over the 64 entries 0.00439 ULP; the extra bits absorb the table rounding in the final result |
| Piecewise-polynomial law (any function with f**(d+1) proportional to f) | N equal segments of 2**x on [0, 1) with degree-d minimax per segment: relative error (ln(2)/(2N))**(d+1)/((d+1)! 2**d), N = (ln(2)/2)/((d+1)! 2**d eps)**(1/(d+1)); for eps = 2**-24: d = 1: N = 710, d = 2: N = 30.8, d = 3: N = 6.0; for eps = 2**-11: d = 1: N = 7.8; for 2**-8: d = 1: N = 2.8 (measured linear: N = 16 gives 1.2e-4 = 13.0 bits, N = 8: 11.0 bits, N = 4: 8.9 bits) |
| Measured interpolation errors, 2**x on [0, 1) | chord / shifted-linear / quadratic-at-Chebyshev-nodes relative error: N=8: 9.39e-04 / 4.90e-04 / 3.50e-06; N=16: 2.35e-04 / 1.20e-04 / 4.30e-07; N=32: 5.86e-05 / 2.96e-05 / 5.34e-08; N=64: 1.47e-05 / 7.37e-06 / 6.64e-09; N=1024 linear: 5.73e-08 / 2.86e-08 |
| In-register lookup table sizes | AVX2 vpermps: 8 float entries; AVX-512 vpermps: 16, vpermi2ps/vpermt2ps (two registers): 32; NEON vqtbl4q: 64-byte table; a degree-d interpolation table with N entries holds (d + 1)*N coefficients: linear N = 16 uses 2 zmm registers, quadratic N = 32 uses 6 zmm registers (three two-register lookups); the quadratic 32-entry table reaches 5.34e-08 (24.2 bits), enough for float32 without arithmetic beyond one Horner step |

Piecewise approximation and tables for 8-bit and 16-bit types:
| method / quantity | statement (measured values: float64 or Decimal evaluation of the stated formula, or float32 emulation with FMA, ULP against float64 math.*) |
|---|---|
| Full tables | 8-bit input (int8, fp8): 256 entries; float16 and bfloat16: 65536 patterns, finite 63488 and 65280, 128 KiB of 16-bit results; a full table is exact (correctly rounded) and costs one gather per element |
| Saturation shrinks the active table | float16: exp active on 38370 finite inputs (x in [-17.33, 11.09]), tanh on 35076 (abs(x) < 4.507812), sigmoid on 36946 (abs(x) < 8.320312); bfloat16: exp active on 34178, tanh on 32956 (abs(x) < 3.46875); outside the active range a compare mask returns 0, infinity or +-1 |
| Piecewise linear for 16-bit floats | float16 (11 bits) needs N = 8 minimax-linear segments of 2**x (10.99 bits measured) or N = 16 (13.0 bits); bfloat16 (8 bits) needs N = 4 (8.9 bits); the same tables serve exp, exp2 and, through log2, powers; result rounding adds half a unit of the output format |
| Polynomial alternative for 16-bit floats | minimax degree for relative error below 2**-11: exp 3, sin 3, cos 4, ln(1 + r) 4, atan on [0, tan(pi/8)] 5; below 2**-8: 2, 3, 2, 3, 3: the kernel for 16-bit floats is a 3 to 5 term polynomial evaluated in float32 |

Reciprocal estimate plus Newton refinement:
| method / quantity | statement (measured values: float64 or Decimal evaluation of the stated formula, or float32 emulation with FMA, ULP against float64 math.*) |
|---|---|
| Newton step for 1/x | y1 = y0*(2 - x*y0), e = 1 - x*y: e1 = e0**2 exactly (exact rational check on 2000 triples: True); bits 11.42 -> 22.83 -> 45.66 from 1.5*2**-12, 14 -> 28 -> 56 from 2**-14, 8 -> 16 -> 32 from 2**-8 |
| Goldschmidt division | N1 = N0*R0, D1 = D0*R0, R0 = 2 - D0 with D = 1 - e: e1 = e0**2 exactly (checked exactly on 500 random fractions: True); N and D multiply independently (two parallel multiplies per step) at the cost of error propagation that is not self-correcting: the last step is usually a Newton residual correction |
| Newton step for x**-1/2 | y1 = y0*(1.5 - 0.5*x*y0**2): e1 = (3/4)*e0**2 + (1/4)*e0**3 exactly (True); relative error d1 = -(3/2)*d0**2 - (1/2)*d0**3; bits 11.42 -> 22.24 -> 43.9 from 1.5*2**-12 |
| Cubic (Halley-type) step for x**-1/2 | y1 = y0*(1 + e0/2 + (3/8)*e0**2): e1 = (5/8)*e0**3 + (15/64)*e0**4 + (9/64)*e0**5 exactly (True): cubic convergence from 2 extra FMAs, 12 bits -> about 36 bits, one step reaches float32 from 8-bit estimates (8 -> 24) |
| Float32 accuracy of estimate plus one step (worst constant-sign estimate error) | reciprocal: 1.5*2**-12 estimate: 3.25 ULP (plain form), 2.74 ULP (residual form fma(y0, fma(-x, y0, 1), y0)); 2**-14 estimate: 1.03 / 0.56 ULP; 2**-8 estimate: 256 ULP; two steps from 2**-8: 1.39 ULP; x**-1/2: 4.88 ULP (1.5*2**-12) and 1.46 ULP (2**-14) with one step |
| Steps per target | float32: 8-bit estimate 2 steps, 11.4-bit 1 step (about 3 ULP) or 2 (1.4 ULP), 14-bit 1 step, 28-bit 0; float64: 8-bit 3 steps, 11.4-bit 3 steps (2 give 45.7 bits), 14-bit 2 steps, 28-bit 1 step; ARM frecpe/frsqrte are 8-bit (emulated pseudocode: 2**-8.45 and 2**-8.25) |
| Cost trade against division and square root | a refined estimate costs one estimate plus 2 (reciprocal) or 3 (rsqrt) FMA-class operations per step; it beats vdivps/vsqrtps in throughput on cores where the divider is not pipelined (not measured here); accuracy: division gives 0.5 ULP, estimate plus residual step 0.56 ULP at best in this emulation |

Branchless domain splitting by masks:
| method / quantity | statement (measured values: float64 or Decimal evaluation of the stated formula, or float32 emulation with FMA, ULP against float64 math.*) |
|---|---|
| Mask blend cost model | cost = path 1 + path 2 + 1 compare + 1 blend (both paths run for all lanes); an early-out test (movemask or kortest) pays when the probability that all lanes agree exceeds the cost ratio of the skipped path; per-lane predication (AVX-512 opmask, NEON bsl) removes the separate blend |
| Regime switch points measured in float32 | naive within 2 ULP from: sinh 0.247, tanh 0.239, asinh 0.516, atanh 0.454; erf saturates at 3.9193, tanh at 9.0110, sigmoid at 17.33; lgamma Stirling (3 terms) from z = 3.73; J0 Hankel from x = 7.53 (float32) and 17.37 (float64) |
| Mask semantics for special values | ordered compares are false for NaN, so NaN lanes fall into the default branch; x86 MINPS/MAXPS return the second operand for NaN (so clamp as min(hi, x)); inf, denormals and zero need explicit masks (the bit-trick logarithm returns -88.03 at 0 and -88.02 at 1e-40 where -inf and -92.10 are correct); exp(+inf) through a clamp gives 2.40614e+38 |
| Reduction branches by integer quadrant | quadrant selection by k and 1 (swap) and k and 2 (sign) needs no compare: sin = blend(sin r, cos r, k&1) xor sign(k&2) verified over k in [-20, 20]; the AVX-512 test constant must be 1 |

ULP accuracy classes and cost:
| method / quantity | statement (measured values: float64 or Decimal evaluation of the stated formula, or float32 emulation with FMA, ULP against float64 math.*) |
|---|---|
| Class limits in float32 arithmetic (exp kernel, measured) | minimax degree d, kernel max ULP: d=2: 23925.68; d=3: 1230.10; d=4: 39.40; d=5: 2.54; d=6: 0.88; d=7: 0.77; the smallest error seen with float32 reduction and polynomial is 0.77 ULP (0.5 from the final multiply plus reduction and polynomial rounding) |
| Operation count of the exp kernel by class | operations of the structure-free form: round 1 + reduction 2 FMA + Horner d FMA + scale 3 (convert, add bias, shift) + multiply 1 = d + 7: d = 5 (2.54 ULP, the 3.5 ULP class), d = 6 (0.88 ULP), d = 7 (0.77 ULP): the step from the 2.5 ULP to the sub-1 ULP class costs one FMA |
| Correctly rounded float32 through float64 | f32(exp(x)) from a float64 evaluation differs from the correctly rounded float32 only through double rounding (probability about 2**-29 per input): 0 mismatches against 50-digit Decimal rounding on 6000 random float32 in [-20, 20]; this gives the 0.5 ULP class when float64 kernels are available (scalar) but doubles lane width cost in SIMD |
| Accuracy class of the naive versus stable forms | naive sinh/tanh/asinh/acosh/atanh near their small-argument or near-1 regimes are in the thousands of ULP class: sinh 2281, tanh 906, asinh 1754, acosh 984, atanh 3656, acos 2829 ULP; the stable forms are in the 1-3 ULP class: 1.83, 2.21, 1.38, 1.83, 1.57, 1.31 |

FMA contraction and reproducibility:
| method / quantity | statement (measured values: float64 or Decimal evaluation of the stated formula, or float32 emulation with FMA, ULP against float64 math.*) |
|---|---|
| Contraction changes bits | exp kernel with FMA versus separate multiply and add: results differ on 28.2 percent of 50000 random inputs by at most 1 ULP; sine polynomial 1.8 percent; Estrin versus Horner on the same coefficients 34.3 percent: reproducibility needs one fixed association and one fixed contraction choice per profile |
| Cross-ISA reproducibility | fused multiply-add is a single-rounding operation specified by IEEE 754-2008: explicit fma kernels give bit-identical results on x86 (FMA3), ARM (fmla) and in software emulation (the emulation used here: exact double product plus one rounding, double-rounding probability about 2**-29 per operation), while compiler contraction of a*b + c is target-dependent and must be disabled or fixed in a reproducible profile |
| Error not improved by contraction here | measured sample maxima: exp kernel 1.21 ULP with FMA and 0.91 ULP without; sine polynomial 0.65 (FMA) and 0.71 (no FMA): contraction reduces the operation count, not necessarily the maximum error |

Vectorised special-function strategies:
| method / quantity | statement (measured values: float64 or Decimal evaluation of the stated formula, or float32 emulation with FMA, ULP against float64 math.*) |
|---|---|
| Regime split for erf | A&S 7.1.26 rational-exponential form gives abs error 1.39e-07 (stated 1.5e-7) but unbounded relative error at 0 and 2.70e-02 at x = 8 for erfc: use an odd polynomial regime (degree 11 for 2**-24 on [0, 1]) plus an exp-based tail regime, blend by mask, skip both when abs(x) >= 3.9193 (float32 saturation) |
| Argument splitting for Gaussians | exp(-x**2) with x = hi + lo (hi 12 bits): error independent of x (2.44 ULP on [6, 9.3]) versus 62.9 ULP for the rounded square; applies to every kernel of the form exp(-(a*x)**2) (normal pdf, erf tails) |
| Shift plus asymptotic series (lgamma, digamma) | recurrence shift to z >= z0(K) then K asymptotic terms: lgamma z0 = 3.73 (K = 3) and 2.57 (K = 5) for 2**-24, 65.8 and 16.0 for 2**-53; digamma z0 = 4.03 (K = 3) and 2.90 (K = 5), 49.8 and 15.5 for 2**-53; the shift costs a product of up to ceil(z0) factors, one log for the whole product |
| Work in the log domain | beta, binomial and gamma ratios as exp of sums of lgamma values: betaln absolute error 2.30e-05 on [1, 30]**2 (relative error of the result equals it); Gamma = exp(lgamma) loses log2(abs(lgamma)) bits: 243 ULP on [1, 34]; the direct ratio overflows (Gamma(40) = 2.04e+46) |
| Bessel regime split | I0: two polynomial regimes at abs(x) = 3.75 (error 3.29e-08, 1.84e-07); J0: series/rational for x < x0 and Hankel asymptotic with the sincos kernel above x0 = 7.53 (float32) or 17.37 (float64); the power series loses log10(max term) digits (678 at x = 10, 1.9e+15 at x = 40) |
| Activation functions as kernels | GELU via erfc keeps relative accuracy where 1 + erf cancels (41 ULP versus relative error 1 on [-6, -3]); tanh form differs from the erf form by 4.73e-04 absolute; softplus = max(x, 0) + log1p(exp(-abs(x))), logit by log1p, sigmoid derivative as e/(1 + e)**2: stable forms measured at 1-3 ULP against 1e3-1e7 ULP for the naive forms |

Kernel recipes by target type (selection rules):
Kernel Recipe bfloat16 and float16: relative target 2**-8 / 2**-11: table-free minimax polynomial of degree 2-3 (exp 2 / 3, sin 3 / 3, cos 2 / 4, ln(1 + r) 3 / 4) evaluated in float32 after reduction, or a 4 / 8 / 16 entry in-register table with one linear FMA (N = 4 gives 8.9 bits, N = 8 11.0 bits, N = 16 13.0 bits for 2**x); full 128 KiB table when the active range is the whole type (float16 exp active on 38370 inputs)
Kernel Recipe float32 SIMD: reduction by Cody-Waite (2 parts for ln 2, 3 parts for pi/2 up to abs(x) about 1.6e5, Payne-Hanek above), minimax or constrained-minimax polynomial of degree 6-7 (0.77-0.88 ULP) or degree 5 for the 2.5 ULP class, Horner for 1 ULP-class sine/cosine in r**2, Estrin when latency matters (degree 7: 28 versus 12 cycles in the model), reciprocal by rcp14 plus one residual step (0.56 ULP) or division
Kernel Recipe float64: Tang table N = 128 with degree 4 (1 KiB) or N = 64 with degree 5 (512 bytes) for exp; pure polynomial degree 11 (minimax) with Estrin for exp, odd degree 13 for sin, degree 20 for ln(1 + r) on the sqrt(2) range, degree 21 for atan on [0, tan(pi/8)]; three-stage Cody-Waite with tail words up to k about 1e6, Payne-Hanek beyond; rcp14 plus two steps for reciprocals (14 -> 28 -> 56 bits)
Kernel Recipe cancellation-prone families: sinh, tanh, asinh, atanh, acosh, log1p, expm1, softplus, logit, acos, acot, asec: use expm1/log1p/atan forms in the argument itself (measured 1-3 ULP against 1e3-1e7 ULP for the naive composition); overflow windows (sinh/cosh above 88.72, asinh above 1.8e19, tanh above 44.36 for exp(2x)) are blended with the asymptotic forms
Kernel Recipe special-function regimes: erf: odd polynomial then exp tail, saturate at 3.9193 (float32); Gaussian: split argument; lgamma and digamma: shift to z0(K) then K asymptotic terms, log of the shift product once; Bessel: series or rational below x0, Hankel asymptotic above (7.53 float32, 17.37 float64); beta, binomial: log domain; GELU: erfc form
Kernel Recipe reproducibility: one explicit fma pattern and one association (Horner or Estrin) per kernel and profile, contraction by the compiler disabled; constants as hex bit patterns; the exp kernel changes on 28 percent of inputs between fused and unfused evaluation, so a profile must name the choice
