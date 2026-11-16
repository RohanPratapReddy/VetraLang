Scope: Exhaustive catalog of equation solving and root-finding: linear systems (Gauss, LU, Cramer, Rouche-Capelli, least squares, pseudoinverse, iterative methods), algebraic polynomials (quadratic, cubic, quartic radicals, Abel-Ruffini unsolvability, Galois criteria, Tschirnhaus/Bring-Jerrard, elliptic and hypergeometric quintic solutions), real root isolation and counting (IVT, Rational Root, Descartes, Budan-Fourier, Sturm), root bounds (Cauchy, Fujiwara, Lagrange, Kojima, Gershgorin, Mahler measure), stability criteria (Routh-Hurwitz, Schur-Cohn, Jury), rational/radical/absolute-value equations and inequalities, exponential/logarithmic/Lambert W equations, trigonometric, inverse-trigonometric and hyperbolic equations, iterative scalar solvers with convergence orders (bisection, secant, Brent, Newton, Halley, Householder, Muller, Steffensen, fixed-point, Aitken), transcendental equations, nonlinear and polynomial systems (Newton, Broyden, Groebner/resultants, homotopy, BKK, Krawczyk), complex simultaneous solvers (Durand-Kerner, Aberth-Ehrlich, Jenkins-Traub, companion QR), Diophantine and number-theoretic equations (linear Diophantine, Pell, Pythagorean, sums of squares, Frobenius, CRT, quadratic residues, discrete logarithms, Egyptian fractions), functional equations (Cauchy, Jensen, d'Alembert, Gamma, Schroder/Abel/Boettcher), recurrences, inequality-solving techniques (AM-GM, Cauchy-Schwarz, Jensen, Schur, Muirhead, SOS), optimization-as-solving (KKT, Lagrange, LCP, proximal operators, ADMM), integral/matrix/differential equation solving (Volterra, Fredholm, Abel, Wiener-Hopf, Sylvester, Lyapunov, Riccati), Boolean/XOR/SAT algebraic solving, symbolic solving algorithms (CAD, quantifier elimination, Risch, solvability by radicals) and ML/engineering solvers (implicit layers, deep equilibrium models, Newton-Krylov, calibration, ridge/ADMM subproblems).

Fundamental Theorem of Algebra: every non-constant degree-n polynomial in C[x] has exactly n roots in C counted with multiplicity
Intermediate Value Theorem (IVT): f continuous on [a,b] with f(a)*f(b) < 0 => exists root c in (a, b)
Rational Root Theorem: integer polynomial sum a_k*x**k = 0 => any rational root p/q (gcd=1) satisfies p | a_0 and q | a_n
Descartes' Rule of Signs: number of positive real roots <= sign changes of coefficients (difference is even)
Vieta's Formulas: for monic prod(x - r_i) = sum (-1)**k * e_k * x**(n-k), elementary symmetric e_k = (-1)**k * a_(n-k)/a_n
Sturm's Theorem: sign-variation difference V(a) - V(b) of Sturm chain gives exact count of distinct real roots in (a, b]
Banach Fixed-Point Theorem: x_(k+1) = g(x_k) converges linearly to unique root if abs(g'(x)) <= L < 1 on closed interval
Bisection Method: halves bracket [a,b] with f(a)*f(b)<0; guaranteed linear convergence, error <= (b-a)/2**(k+1)
Newton-Raphson Method: x_(k+1) = x_k - f(x_k)/f'(x_k); quadratic convergence for simple roots, linear for multiplicity m (modify: - m*f/f')
Secant & Brent's Method: secant order phi = (1+sqrt(5))/2; Brent combines bisection, secant & inverse quadratic interpolation (guaranteed + superlinear)
Halley's & Householder's Methods: Halley (cubic): x_(k+1) = x_k - 2*f*f'/(2*(f')**2 - f*f''); Householder order d+1 via (1/f)**(d)
Argument Principle & Rouche's Theorem: (1/(2*pi*i)) * oint (f'/f) dz = N - P; abs(g) < abs(f) on dD => f and f+g have same root count in D


Solve & Roots Table:

| equation / function f(x) = 0 | roots / solver method |
|---|---|
| **Polynomial Equations (Exact Radicals & Beyond)** | |
| Linear a*x + b = 0 (a != 0) | x = -b / a |
| Quadratic a*x**2 + b*x + c = 0 | x = (-b +- sqrt(b**2 - 4*a*c)) / (2*a); stable Citardauq: 2*c / (-b -+ sgn(b)*sqrt(D)) |
| Depressed cubic t**3 + p*t + q = 0 (Cardano) | t = cbrt(-q/2 + sqrt((q/2)**2 + (p/3)**3)) + cbrt(-q/2 - sqrt((q/2)**2 + (p/3)**3)) |
| Cubic casus irreducibilis (4*p**3 + 27*q**2 < 0) | 3 real roots: t_k = 2*sqrt(-p/3)*cos((1/3)*acos((3*q/(2*p))*sqrt(-3/p)) - 2*pi*k/3), k=0,1,2 |
| Quartic a*x**4 + b*x**3 + c*x**2 + d*x + e = 0 (Ferrari) | depress via x = t - b/(4*a), solve resolvent cubic for y, factor into two quadratics |
| Quintic & higher degree n >= 5 (Abel-Ruffini) | no general radical formula (S_n unsolvable); Bring-Jerrard x**5 + x + a = 0 via Bring radicals / hypergeometric |
| Cyclotomic x**n - 1 = 0 | x_k = e**(2*pi*i*k/n) for k = 0..n-1 |
| Palindromic / reciprocal polynomial a_k = a_(n-k) | substitute u = x + 1/x to halve degree |
| **Transcendental & Special Equations** | |
| Lambert W equation x * e**x = y | x = W_k(y) (principal branch W_0 for y >= -1/e; W_(-1) for -1/e <= y < 0) |
| Exponential-linear a**x = b*x + c | reduce via substitution to Lambert W_k |
| Trigonometric sin(x) = a (abs(a) <= 1) | x = (-1)**k * asin(a) + pi*k (k in Z) |
| Trigonometric cos(x) = a (abs(a) <= 1) | x = +- acos(a) + 2*pi*k (k in Z) |
| Fixed-point cos(x) = x | unique real root Dottie number ~ 0.7390851332... |
| Bessel / waveguide tan(x) = x | transcendental roots via Newton with asymptotic seed (n + 1/2)*pi - 1/((n+1/2)*pi) |
| **Systems of Equations** | |
| Linear system A*x = b (square invertible) | x = A**(-1)*b via LU with partial pivoting (or QR / SVD if ill-conditioned) |
| Nonlinear system F(x) = 0 (F: R**n -> R**n) | Newton: J_F(x_k)*dx = -F(x_k), x_(k+1) = x_k + alpha*dx (line search / trust region) |
| Quasi-Newton Broyden method | rank-1 secant update B_(k+1) = B_k + ((dF - B_k*dx)*dx^T)/(dx^T*dx) |
| Polynomial system f_1(x)=0, ..., f_m(x)=0 | Groebner basis (Buchberger) triangularizes system; Bezout bound <= prod deg(f_i) |

==================== CERTIFIED INTERVAL, COMPLEX SIMULTANEOUS, SYMBOLIC & ASYMPTOTIC ROOT-FINDING ====================

Advanced Root-Finding Theorems:

Companion Matrix Eigenvalue Equivalence: roots of monic p(x) equal eigenvalues of its n x n Frobenius companion matrix C(p)
Resultant Elimination Criterion: f(x)=0 and g(x)=0 share a common root <=> Res(f, g) = det(Sylvester(f, g)) = 0
Krawczyk / Interval Newton Operator: N(X) = m(X) - f(m(X))/F'(X); N(X) subset int(X) certifies unique root in interval X
Homotopy Continuation Principle: track roots of H(x,t) = (1-t)*G(x) + t*F(x) = 0 from known start system G(x)=0 as t: 0->1
Newton-Puiseux Theorem: roots y(x) of F(x, y) = 0 near singular point admit fractional power series sum c_k * x**(k/m)

Advanced Solve Table:

| advanced equation / root class | method / guarantee |
|---|---|
| All complex roots of p(z) simultaneously | Aberth-Ehrlich (cubic) or Weierstrass-Durand-Kerner iteration |
| Real quadratic factors without complex arithmetic | Bairstow's method extracts (x**2 + u*x + v) iteratively |
| Certified root enclosure in R**n | Interval Newton / Krawczyk fixed-point verification |
| Wilkinson ill-conditioned polynomial prod_(k=1..20) (x - k) | condition number blows up in monomial basis; use Chebyshev/orthogonal basis or extended precision |
| Large-scale sparse nonlinear F(x) = 0 | Newton-Krylov (GMRES with Jacobian-vector products J*v) |
| Derivative-free noisy scalar root | Nelder-Mead / Golden-section on abs(f) or Steffensen's Aitken-accelerated fixed point |
| Singularly perturbed eps*x**3 + x - 1 = 0 | regular root x ~ 1 + O(eps); singular roots x ~ +- i*eps**(-1/2) (Newton polygon) |

==================== LINEAR SYSTEMS, LEAST SQUARES, QUADRATIC TO QUINTIC EQUATIONS, ROOT BOUNDS, ROOT-FINDING TOOLS & STABILITY CRITERIA ====================

Gaussian Elimination: reduce [A | b] to row echelon form by row operations in about (2/3)*n**3 flops for an n x n system, then back-substitute in n**2 flops; partial pivoting makes it backward stable in practice (growth factor at most 2**(n-1))
Gauss-Jordan Elimination: reduce [A | b] to reduced row echelon form; inverts A by reducing [A | I] to [I | A**(-1)] in about n**3 flops
Cramer's Rule: if det(A) != 0 then x_i = det(A_i)/det(A), where A_i is A with column i replaced by b; useful symbolically for n <= 3, O(n * n!) naively and never used numerically for large n
LU Factorization: P*A = L*U with L unit lower triangular, U upper triangular, P a permutation (partial pivoting); then solve L*y = P*b and U*x = y in 2*n**2 flops per right-hand side
Rouche-Capelli (Kronecker-Capelli) Theorem: A*x = b is consistent iff rank(A) = rank([A | b]); the solution is unique iff this common rank equals the number of unknowns n, otherwise the solution set is an affine space of dimension n - rank(A)
Homogeneous Systems: A*x = 0 always has x = 0; it has nontrivial solutions iff rank(A) < n (for square A iff det(A) = 0), and the solutions form a subspace of dimension n - rank(A) (rank-nullity)
Normal Equations: a least-squares minimizer of norm(A*x - b)_2 satisfies A^T*A*x = A^T*b (always consistent); unique iff A has full column rank, with x = (A^T*A)**(-1)*A^T*b; conditioning is kappa(A)**2, so QR or SVD is preferred numerically
Pseudoinverse Solution: for any A, x = A^+ * b (Moore-Penrose) is the minimum-norm least-squares solution; with SVD A = U*S*V^T, A^+ = V*S^+*U^T; for full row rank (underdetermined) A^+ = A^T*(A*A^T)**(-1)
Parametric Linear Families: for A(t)*x = b(t), solvability and uniqueness change exactly at parameter values where rank A(t) or rank [A(t) | b(t)] drops, i.e. at roots of the relevant minors; always discuss those parameter values separately
Quadratic Formula: a*x**2 + b*x + c = 0 (a != 0) has roots (-b +- sqrt(b**2 - 4*a*c))/(2*a); Vieta: x_1 + x_2 = -b/a, x_1*x_2 = c/a; two distinct real roots iff b**2 - 4*a*c > 0 (real coefficients)
Numerically Stable Quadratic Roots: q = -(b + sgn(b)*sqrt(b**2 - 4*a*c))/2; x_1 = q/a, x_2 = c/q (avoids cancellation when b**2 >> 4*a*c; sgn(0) = 1)
Cardano's Formula: the depressed cubic t**3 + p*t + q = 0 has roots t = u + v with u = cbrt(-q/2 + sqrt(D)), v = cbrt(-q/2 - sqrt(D)) chosen with u*v = -p/3, D = (q/2)**2 + (p/3)**3; the other roots are w*u + w**2*v and w**2*u + w*v, w = e**(2*pi*i/3)
Cubic Discriminant Cases: for real p, q: -4*p**3 - 27*q**2 > 0 gives three distinct real roots (casus irreducibilis), = 0 gives a repeated root, < 0 gives one real root and a complex-conjugate pair; the general cubic reduces by x = t - b/(3*a)
Ferrari's Method: the quartic t**4 + p*t**2 + q*t + r = 0 is solved via a root m of the resolvent cubic 8*m**3 + 8*p*m**2 + (2*p**2 - 8*r)*m - q**2 = 0 followed by two quadratics; the general quartic reduces by x = t - b/(4*a)
Abel-Ruffini Theorem: the general polynomial equation of degree n >= 5 is not solvable by radicals (there is no formula with +, -, *, /, n-th roots in the coefficients); specific equations can be, e.g. x**5 - 2 = 0
Galois Criterion: an irreducible f over Q is solvable by radicals iff its Galois group is solvable; for irreducible f of prime degree p, solvable iff the splitting field is generated by any two roots; S_n is not solvable for n >= 5
Prime-Degree Quintic Test: an irreducible quintic over Q with exactly 3 real roots has Galois group S_5 (a transposition from complex conjugation plus a 5-cycle), hence is not solvable by radicals (e.g. x**5 - 4*x + 2, x**5 - 6*x + 3)
Bring-Jerrard Normal Form: every quintic reduces by a Tschirnhaus transformation (using only radicals) to y**5 + p*y + q = 0, and by scaling to y**5 + y = a (or y**5 - y = a); the real root of y**5 + y = a defines the Bring radical BR(a)
Hermite-Kronecker-Brioschi Solution: every quintic reduces by a Tschirnhaus transformation to the Brioschi form y**5 - 10*C*y**3 + 45*C**2*y - C**2 = 0, which is solved by elliptic modular functions (theta constants and Jacobi's modular equation of degree 5); Klein derived the solution from the icosahedral invariants
Trinomial Series Solution (Lagrange Inversion): the root of y + y**n = s that tends to 0 with s is y = sum_(k>=0) (-1)**k * C(n*k, k)/((n - 1)*k + 1) * s**((n-1)*k + 1) for abs(s) < (n - 1)*n**(-n/(n-1)); for n = 5 this is the Bring radical series, a generalized hypergeometric series of type 4F3 in the variable -5**5*s**4/4**4
Descartes' Rule of Signs (Multiplicity Form): the number of positive roots of P (with multiplicity) equals the number of sign changes in its coefficient sequence minus an even nonnegative integer; apply to P(-x) for negative roots
Budan-Fourier Theorem: the number of roots of P in (a, b] is at most V(a) - V(b) (V = sign variations of P, P', P'', ...), and the difference is even; generalizes Descartes (a = 0, b = inf)
Sturm's Theorem (Chain Form): for squarefree P with Sturm chain P_0 = P, P_1 = P', P_(i+1) = -rem(P_(i-1), P_i), the number of distinct real roots in (a, b] equals V(a) - V(b), where V counts sign changes of the chain evaluated at the endpoint
Cauchy Root Bound: every complex root z of a_n*z**n + ... + a_0 satisfies abs(z) <= 1 + max_(k<n) abs(a_k/a_n); also abs(z) >= abs(a_0)/(abs(a_0) + max_(k>0) abs(a_k))
Fujiwara Root Bound: abs(z) <= 2*max(abs(a_(n-1)/a_n), abs(a_(n-2)/a_n)**(1/2), ..., abs(a_1/a_n)**(1/(n-1)), abs(a_0/(2*a_n))**(1/n)), sharper than Cauchy when the coefficients vary widely
Lagrange Root Bound: abs(z) <= max(1, sum_(k<n) abs(a_k/a_n)); and Kojima: abs(z) <= q_1 + q_2 where q_k = abs(a_(n-k)/a_n)**(1/k) and q_1 >= q_2 are the two largest of them (k = 1..n)
Gershgorin on the Companion Matrix: all eigenvalues of C(p) lie in the union of Gershgorin discs; row and column sums of the Frobenius companion matrix reproduce the bounds max(1, sum abs(a_k/a_n)) and 1 + max abs(a_k/a_n)
Rouche's Theorem: if abs(g) < abs(f) on a simple closed contour then f and f + g have the same number of zeros inside; used to prove a polynomial has exactly k roots in a disc (e.g. z**5 + 3*z**2 + 1 has 2 roots in abs(z) < 1)
Newton Sums for Roots: with power sums p_k = sum r_i**k of the roots of a monic polynomial with coefficients c_(n-j) (x**n + c_(n-1)*x**(n-1) + ...), p_1 + c_(n-1) = 0 and p_k + c_(n-1)*p_(k-1) + ... + c_(n-k+1)*p_1 + k*c_(n-k) = 0 for k <= n
Companion-Matrix Eigenvalue Method: the roots of a monic polynomial are the eigenvalues of its companion matrix, computed by the QR algorithm in O(n**3) (MATLAB roots, numpy.roots); balancing is advisable for badly scaled coefficients
Mahler Measure: M(p) = abs(a_n)*prod_i max(1, abs(r_i)) = exp(integral(0..1) ln abs(p(e**(2*pi*i*t))) dt) (Jensen); M(p) <= norm_2(p); Kronecker: a monic integer polynomial has M(p) = 1 iff all its roots are roots of unity or 0; Lehmer's conjecture: the smallest M(p) > 1 is 1.17628081826... (Lehmer's polynomial of degree 10)
Durand-Kerner (Weierstrass) Iteration: z_i <- z_i - p(z_i)/(a_n*prod_(j != i) (z_i - z_j)) simultaneously for all i from distinct starting points (e.g. (0.4 + 0.9*i)**k); quadratic convergence at simple roots
Aberth-Ehrlich Iteration: z_i <- z_i - w_i with w_i = (p(z_i)/p'(z_i)) / (1 - (p(z_i)/p'(z_i))*sum_(j != i) 1/(z_i - z_j)); cubic convergence, the basis of MPSolve
Laguerre's Method: x_(k+1) = x_k - n*p/(p' +- sgn(p')*sqrt((n-1)*((n-1)*p'**2 - n*p*p''))); cubic convergence for simple roots and, for a polynomial with only real roots, convergence from any real starting point
Jenkins-Traub Algorithm: three-stage (no-shift, fixed-shift, variable-shift) iteration on the H-polynomials that finds roots one at a time in increasing modulus order with deflation; the standard robust polynomial solver (RPOLY/CPOLY)
Bairstow's Method: Newton's method on the pair (u, v) of coefficients of a quadratic factor x**2 + u*x + v with remainder coefficients (b_1, b_0) set to zero; finds complex-conjugate pairs using real arithmetic only; quadratic convergence
Muller's Method: fits a parabola through the last three iterates (x_(k-2), x_(k-1), x_k) and moves to its nearest root; convergence order about 1.839 (the tribonacci constant), can leave the real axis
Graeffe's Root-Squaring: p(x)*p(-x) = (-1)**n * q(x**2) where q has roots r_i**2; repeated m times the roots separate in modulus, giving root magnitudes from successive coefficient ratios
Resultant Elimination: the common roots of f(x, y) and g(x, y) in x are the roots of Res_x(f, g)(y) = 0 (up to leading-coefficient degeneracies); root counts: Bezout bound deg f * deg g
Hermite (Bezoutian) Matrix: the number of distinct real roots of p equals the signature of the Hermite quadratic form H = (p_(i+j))_(i,j=0..n-1) where p_k are the Newton sums; positive-definite iff all roots are real and distinct
Routh-Hurwitz Criterion: a real polynomial a_0*s**n + a_1*s**(n-1) + ... + a_n (a_0 > 0) has all roots in the open left half plane iff all leading principal minors of the Hurwitz matrix are positive (equivalently the first column of the Routh array has no sign change)
Schur-Cohn and Jury Criteria: all roots of a polynomial lie inside the open unit disc iff the Schur-Cohn determinants have the prescribed signs, equivalently iff the Jury table conditions hold (discrete-time stability)
Root Conditioning: a root r of p moves by delta_r ~ -delta_p(r)/p'(r) when p is perturbed; for a coefficient perturbation delta_a_k, delta_r ~ -delta_a_k*r**k/p'(r); a multiple root of multiplicity m is perturbed by O(eps**(1/m))
Newton-Puiseux for Roots: near a root of multiplicity m the perturbed roots of p(x) = eps expand as r + c*eps**(1/m) + ...; near infinity the roots of eps*x**n + lower terms scale as eps**(-1/k) with k given by the Newton polygon

Linear Systems & Least Squares Table:

| system or procedure | solution formula or criterion |
|---|---|
| **Square and rectangular systems** | |
| Square invertible system A*x = b | x = A**(-1)*b via PA = LU: forward-solve L*y = P*b then back-solve U*x = y; 2*n**3/3 flops for the factorization |
| Cramer's rule for a 3 x 3 system, first unknown | x_1 = det([b, A_2, A_3])/det(A) |
| 2 x 2 system a*x + b*y = e, c*x + d*y = f | x = (e*d - b*f)/(a*d - b*c), y = (a*f - e*c)/(a*d - b*c) when a*d - b*c != 0 |
| 2 x 2 system classification | unique solution iff a*d - b*c != 0; if a*d - b*c = 0 the system is consistent iff e*d - b*f = 0 and a*f - e*c = 0 (then a line of solutions, or a plane if all coefficients vanish), otherwise inconsistent |
| Inverse of a 2 x 2 matrix [[a, b], [c, d]] | (1/(a*d - b*c))*[[d, -b], [-c, a]] |
| Adjugate formula | A**(-1) = adj(A)/det(A), adj(A)_(ij) = (-1)**(i+j)*M_(ji) (cofactor transpose) |
| Gauss-Jordan inverse | [A \| I] -> [I \| A**(-1)] by row operations; singular iff a zero pivot row appears |
| Block elimination (Schur complement) | [[A, B], [C, D]]*[x; y] = [f; g] has y = (D - C*A**(-1)*B)**(-1)*(g - C*A**(-1)*f), x = A**(-1)*(f - B*y) |
| Tridiagonal system (Thomas algorithm) | forward sweep c'_i = c_i/(b_i - a_i*c'_(i-1)), d'_i = (d_i - a_i*d'_(i-1))/(b_i - a_i*c'_(i-1)), back substitution x_i = d'_i - c'_i*x_(i+1); O(n) operations, stable for diagonally dominant systems |
| Vandermonde system V*c = y (polynomial interpolation) | unique solution iff the nodes are distinct, det V = prod_(i<j) (x_j - x_i); solved in O(n**2) by Newton divided differences (Bjorck-Pereyra) |
| Cauchy-like / Hilbert system | the Hilbert matrix H_(ij) = 1/(i + j - 1) is invertible with integer inverse entries, but kappa_2(H_n) grows like (1 + sqrt(2))**(4n)/sqrt(n); do not solve in floating point beyond n ~ 12 without extended precision |
| Diagonally dominant systems | strict row diagonal dominance implies A is invertible (Levy-Desplanques) and Jacobi and Gauss-Seidel iterations converge |
| Positive definite systems | A symmetric positive definite: A = L*L^T (Cholesky), n**3/3 flops, no pivoting needed; solve L*y = b, L^T*x = y |
| Rank test by echelon form | rank(A) = number of pivots; free variables = n - rank(A); each free variable is a parameter in the general solution |
| Consistency check by Rouche-Capelli | x + y = 1, x + y = 2 has rank(A) = 1 < rank([A \| b]) = 2: inconsistent; x + y = 1, 2*x + 2*y = 2 has equal ranks 1 < 2 unknowns: a one-parameter family x = 1 - t, y = t |
| Parametric family example (a - 1)*x + y = 1, x + (a - 1)*y = 1 | determinant a*(a - 2); for a != 0, 2 the unique solution is x = y = 1/a; for a = 2 both equations read x + y = 1 (a line of solutions); for a = 0 the equations -x + y = 1 and x - y = 1 are inconsistent |
| Homogeneous 3 x 3 nontrivial solution | det(A) = 0 iff the rows are dependent; the solution is then along a cross product of two independent rows |
| Linear dependence test | vectors v_1..v_k in K**n are independent iff the matrix [v_1 ... v_k] has rank k, i.e. A*c = 0 only for c = 0 |
| Solving by block diagonalization | A = X*Lambda*X**(-1) gives x = X*Lambda**(-1)*X**(-1)*b when all eigenvalues are nonzero |
| Cayley-Hamilton inverse | for n x n A with characteristic polynomial x**n + c_(n-1)*x**(n-1) + ... + c_0 and c_0 != 0, A**(-1) = -(A**(n-1) + c_(n-1)*A**(n-2) + ... + c_1*I)/c_0 |
| Faddeev-LeVerrier inverse | A**(-1) = -M_n/c_0 using the matrices M_k from the recurrence M_k = A*M_(k-1) + c_(n-k+1)*I |
| Iterative refinement | r = b - A*x_k, solve A*d = r, x_(k+1) = x_k + d; improves a solution computed with LU when the residual is evaluated in higher precision |
| Condition number of a linear system | relative error in x <= kappa(A)*(relative perturbation in A and b) with kappa(A) = norm(A)*norm(A**(-1)); kappa_2(A) = sigma_max/sigma_min |
| **Over- and under-determined systems, least squares** | |
| Overdetermined least squares minimizer | x = (A^T*A)**(-1)*A^T*b for full column rank; residual r = b - A*x is orthogonal to the range of A |
| QR least squares | A = Q*R (thin QR): x = R**(-1)*Q^T*b, stable for kappa(A) up to about 1/eps; Householder QR costs 2*m*n**2 - 2*n**3/3 flops |
| SVD least squares | x = sum_(i: sigma_i > tol) (u_i^T*b/sigma_i)*v_i (truncated SVD); minimum-norm among all minimizers |
| Minimum-norm solution of an underdetermined system A*x = b (full row rank) | x = A^T*(A*A^T)**(-1)*b |
| General solution of a consistent underdetermined system | x = x_p + N*t, where x_p is any particular solution (e.g. A^+ b) and the columns of N span the nullspace of A |
| Weighted least squares | minimize (A*x - b)^T*W*(A*x - b): normal equations A^T*W*A*x = A^T*W*b; with W = Sigma**(-1) this is the Gauss-Markov / BLUE estimator |
| Total least squares | minimize the Frobenius norm of [E \| f] subject to (A + E)*x = b + f; x = -v_(1:n)/v_(n+1) from the smallest right singular vector v of [A \| b] |
| Constrained least squares (equality constraints) | minimize norm(A*x - b) s.t. C*x = d: KKT system [[A^T*A, C^T], [C, 0]]*[x; lambda] = [A^T*b; d] |
| Tikhonov (ridge) least squares | minimize norm(A*x - b)**2 + lambda*norm(x)**2: x = (A^T*A + lambda*I)**(-1)*A^T*b; gradient condition A^T*(A*x - b) + lambda*x = 0 |
| Ridge in the SVD basis | x_lambda = sum_i (sigma_i/(sigma_i**2 + lambda))*(u_i^T*b)*v_i (filter factors sigma_i**2/(sigma_i**2 + lambda)) |
| Pseudoinverse identities | A^+ = (A^T*A)**(-1)*A^T for full column rank; A^+ = A^T*(A*A^T)**(-1) for full row rank; A*A^+*A = A, A^+*A*A^+ = A^+ |
| Recursive least squares | update x_k = x_(k-1) + K_k*(b_k - a_k^T*x_(k-1)), K_k = P_(k-1)*a_k/(1 + a_k^T*P_(k-1)*a_k), P_k = P_(k-1) - K_k*a_k^T*P_(k-1) (Sherman-Morrison) |
| Linear regression normal equations | for y = b_0 + b_1*x: b_1 = sum (x_i - xbar)*(y_i - ybar)/sum (x_i - xbar)**2, b_0 = ybar - b_1*xbar |
| Solving by iteration (Jacobi) | x_(k+1) = D**(-1)*(b - (L + U)*x_k); converges iff spectral radius of -D**(-1)*(L + U) < 1 |
| Solving by iteration (Gauss-Seidel) | x_(k+1) = (D + L)**(-1)*(b - U*x_k); converges for symmetric positive definite A and for strictly diagonally dominant A |
| Successive over-relaxation (SOR) | x_(k+1) = (D + omega*L)**(-1)*(omega*b - (omega*U + (omega - 1)*D)*x_k); converges only for 0 < omega < 2; optimal omega = 2/(1 + sqrt(1 - rho_J**2)) for consistently ordered matrices |
| Conjugate gradient (A symmetric positive definite) | alpha_k = r_k^T*r_k/(p_k^T*A*p_k), x_(k+1) = x_k + alpha_k*p_k, r_(k+1) = r_k - alpha_k*A*p_k, beta_k = r_(k+1)^T*r_(k+1)/r_k^T*r_k, p_(k+1) = r_(k+1) + beta_k*p_k; exact in at most n steps in exact arithmetic; error bound 2*((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k |
| GMRES and MINRES | GMRES minimizes norm(b - A*x) over x_0 + K_k(A, r_0) for general A; MINRES does the same for symmetric indefinite A with short recurrences |
| Steepest descent for A*x = b | x_(k+1) = x_k + (r_k^T*r_k/(r_k^T*A*r_k))*r_k; error contracts by ((kappa - 1)/(kappa + 1)) per step in the A-norm |

Polynomial Equations Table:

| equation | roots, count or solution method |
|---|---|
| **Quadratic equations** | |
| Quadratic root check a*x**2 + b*x + c = 0 | x = (-b +- sqrt(b**2 - 4*a*c))/(2*a) |
| Quadratic with even middle coefficient a*x**2 + 2*k*x + c = 0 | x = (-k +- sqrt(k**2 - a*c))/a |
| Quadratic via completing the square x**2 + p*x + q = 0 | (x + p/2)**2 = p**2/4 - q, so x = -p/2 +- sqrt(p**2/4 - q) |
| Citardauq (reciprocal) form | x = 2*c/(-b -+ sqrt(b**2 - 4*a*c)), equivalent to the quadratic formula by rationalizing the numerator |
| Vieta consistency for quadratics | x_1 + x_2 = -b/a and x_1*x_2 = c/a |
| Discriminant sign (real coefficients) | b**2 - 4*a*c > 0: two real roots; = 0: one real double root x = -b/(2*a); < 0: two complex-conjugate roots (-b +- i*sqrt(4*a*c - b**2))/(2*a) |
| Quadratic with parameter x**2 - 2*m*x + m**2 - 1 = 0 | x = m +- 1 for all m |
| Quadratic in a function a*f(x)**2 + b*f(x) + c = 0 | solve u = f(x) from the quadratic, then solve f(x) = u_1 and f(x) = u_2 (check domains: u in the range of f) |
| Biquadratic a*x**4 + b*x**2 + c = 0 | x**2 = (-b +- sqrt(b**2 - 4*a*c))/(2*a); up to four roots x = +-sqrt(u_1), +-sqrt(u_2) |
| Reciprocal quartic a*x**4 + b*x**3 + c*x**2 + b*x + a = 0 | u = x + 1/x gives a*u**2 + b*u + (c - 2*a) = 0, then x**2 - u*x + 1 = 0 for each u |
| Antireciprocal quartic a*x**4 + b*x**3 - b*x - a = 0 | factor (x**2 - 1)*(a*x**2 + b*x + a); roots +-1 and the roots of a*x**2 + b*x + a = 0 |
| Homogeneous quadratic a*x**2 + b*x*y + c*y**2 = 0 | (x/y) = (-b +- sqrt(b**2 - 4*a*c))/(2*a) (set t = x/y) or y = 0 when a = 0 |
| Quadratic in two variables as conic | a*x**2 + b*x*y + c*y**2 + d*x + e*y + f = 0 is an ellipse if b**2 - 4*a*c < 0, parabola if = 0, hyperbola if > 0 (nondegenerate) |
| Roots of a quadratic with real coefficients as conjugates | if the discriminant is negative the roots are conj(z), z with \|z\|**2 = c/a and Re(z) = -b/(2*a) |
| Radical equation sqrt(f(x)) = g(x) | equivalent to f(x) = g(x)**2 together with g(x) >= 0 (and f(x) >= 0 automatically); reject roots with g(x) < 0 (extraneous) |
| **Cubic equations** | |
| Cardano depressed cubic, D = (q/2)**2 + (p/3)**3 >= 0 | t = cbrt(-q/2 + sqrt(D)) + cbrt(-q/2 - sqrt(D)) (real cube roots) |
| Reduction to depressed cubic a*x**3 + b*x**2 + c*x + d = 0 | x = t - b/(3*a): t**3 + p*t + q = 0 with p = (3*a*c - b**2)/(3*a**2), q = (2*b**3 - 9*a*b*c + 27*a**2*d)/(27*a**3) |
| Trigonometric form (three real roots, 4*p**3 + 27*q**2 < 0) | t_k = 2*sqrt(-p/3)*cos((1/3)*acos((3*q/(2*p))*sqrt(-3/p)) - 2*pi*k/3), k = 0, 1, 2 |
| Hyperbolic form one real root, p < 0, 4*p**3 + 27*q**2 > 0 | t = -2*sgn(q)*sqrt(-p/3)*cosh((1/3)*acosh((-3*abs(q)/(2*p))*sqrt(-3/p))) |
| Hyperbolic form one real root, p > 0 | t = -2*sqrt(p/3)*sinh((1/3)*asinh((3*q/(2*p))*sqrt(3/p))) |
| Viete's substitution t = s - p/(3*s) | t**3 + p*t + q = 0 becomes s**6 + q*s**3 - p**3/27 = 0, a quadratic in s**3 |
| Cubic with a rational root | test candidates p/q of the Rational Root Theorem, divide out (x - r) by synthetic division and solve the remaining quadratic |
| Cubic discriminant tests | Disc = 18*a*b*c*d - 4*b**3*d + b**2*c**2 - 4*a*c**3 - 27*a**2*d**2; Disc > 0: three distinct real roots; Disc = 0: multiple root; Disc < 0: one real, two complex |
| Three real roots always exist when | Disc > 0, e.g. x**3 - 3*x + 1 = 0 (Disc = 81) has roots 2*cos(2*pi/9), 2*cos(4*pi/9), 2*cos(8*pi/9) (conjugate under the cyclic Galois group Z/3) |
| Cubic with a double root | x**3 - 3*x + 2 = (x - 1)**2*(x + 2); roots 1 (double), -2 (Disc = 0) |
| Cubic with a complex pair | x**3 + x + 1 = 0 has one real root -0.6823278038 and complex roots 0.3411639019 +- 1.1615413910*i (Disc = -31) |
| Cubic in exponentials u**3 - 3*u + 1 = 0 with u = e**x | solutions require u > 0; only the positive roots u of the cubic give real x = ln(u) |
| Cubic Galois group | irreducible cubic over Q: Galois group A_3 = Z/3 iff the discriminant is a rational square, otherwise S_3 |
| Trigonometric cubic 4*cos(x)**3 - 3*cos(x) = c | cos(3*x) = c, so x = (+-acos(c) + 2*pi*k)/3 for abs(c) <= 1 |
| Newton's cubic x**3 - 2*x - 5 = 0 | real root 2.0945514815 (Wallis's example); Newton iteration x_(k+1) = x_k - (x_k**3 - 2*x_k - 5)/(3*x_k**2 - 2) from x_0 = 2 gives 2.1, 2.0946, 2.0945515 |
| **Quartic equations** | |
| Ferrari resolvent cubic (depressed quartic t**4 + p*t**2 + q*t + r) | 8*m**3 + 8*p*m**2 + (2*p**2 - 8*r)*m - q**2 = 0 (any root m != 0 gives the factorization; equivalently m**2 + m*p + p**2/4 - r = q**2/(8*m)) |
| Ferrari factorization | t**4 + p*t**2 + q*t + r = (t**2 + sqrt(2*m)*t + p/2 + m - q/(2*sqrt(2*m)))*(t**2 - sqrt(2*m)*t + p/2 + m + q/(2*sqrt(2*m))); solve the two quadratics |
| Descartes' quartic method | t**4 + p*t**2 + q*t + r = (t**2 + u*t + v)*(t**2 - u*t + w) with z = u**2 a root of z**3 + 2*p*z**2 + (p**2 - 4*r)*z - q**2 = 0, v, w = (p + z -+ q/u)/2 |
| Quartic depression a*x**4 + b*x**3 + c*x**2 + d*x + e = 0 | x = t - b/(4*a): t**4 + p*t**2 + q*t + r with p = (8*a*c - 3*b**2)/(8*a**2), q = (b**3 - 4*a*b*c + 8*a**2*d)/(8*a**3), r = (-3*b**4 + 256*a**3*e - 64*a**2*b*d + 16*a*b**2*c)/(256*a**4) |
| Euler's quartic method | for t**4 + p*t**2 + q*t + r, z_1, z_2, z_3 the roots of z**3 + 2*p*z**2 + (p**2 - 4*r)*z - q**2 and square roots chosen with sqrt(z_1)*sqrt(z_2)*sqrt(z_3) = -q: t_1 = (sqrt(z_1) + sqrt(z_2) + sqrt(z_3))/2 and the other roots by flipping the signs of two of the radicals |
| Quartic with symmetric roots (biquadratic) | x**4 - 5*x**2 + 4 = 0 has roots +-1, +-2 |
| Quartic discriminant nature (distinct roots) | Disc > 0 with P < 0 and D < 0 (P = 8*a*c - 3*b**2, D = 64*a**3*e - 16*a**2*c**2 + 16*a*b**2*c - 16*a**2*b*d - 3*b**4): four real roots; Disc > 0 otherwise: two complex pairs; Disc < 0: two real, one complex pair |
| Quartic Galois groups | S_4, A_4, D_4, V_4 or C_4 as read from the resolvent cubic and the discriminant (see the Kappe-Warren criterion in the factor-expand catalog) |
| Quartic from two quadratics | if the roots are paired as (x_1, x_2), (x_3, x_4) then the quartic is (x**2 - s_1*x + p_1)*(x**2 - s_2*x + p_2); the pairings correspond to the three roots of the resolvent cubic |
| Quartic with a real root test | x**4 + a*x**3 + b*x**2 + c*x + d with d < 0 has at least one positive and one negative real root (P(0) < 0 and P(+-inf) = +inf) |
| **Quintic and higher degree** | |
| Abel-Ruffini consequence | no formula in radicals exists for the general quintic; but x**5 - 2 = 0 has roots 2**(1/5)*e**(2*pi*i*k/5), k = 0..4 (cyclic Galois-type, solvable group F_20) |
| Quintic with 3 real roots (Galois group S_5) x**5 - 4*x + 2 = 0 | Eisenstein at p = 2, three real roots (sign changes on [-2, -1], [0, 1], [1, 2]), hence Galois group S_5, not solvable in radicals |
| Quintic x**5 - 6*x + 3 = 0 | Eisenstein at p = 3, three real roots, Galois group S_5, not solvable in radicals |
| Quintic x**5 - x - 1 = 0 | irreducible, discriminant 2869 = 19*151, Galois group S_5, not solvable in radicals; real root 1.1673039783 |
| Radical equation sqrt(x + a) + sqrt(x + b) = c | x = ((c**2 + b - a)/(2*c))**2 - b, valid iff c > 0, c**2 + b - a >= 0 and c**2 + a - b >= 0 (otherwise no real solution) |
| Quintic solvability test (Dummit/Kobayashi-Nakagawa) | an irreducible quintic over Q is solvable by radicals iff Cayley's resolvent sextic has a rational root |
| Reduction of the quintic to Bring-Jerrard form | x**5 + a*x**4 + ... -> y**5 + p*y + q by a Tschirnhaus transformation y = x**4 + c_3*x**3 + ... (needs square roots only; Jerrard showed the quartic substitution can be avoided with cubic roots as well); scaled to y**5 + y = s |
| Bring radical series (abs(s) < 0.53) y + y**5 = s | y = sum_(k>=0) (-1)**k * C(5k, k)/(4k + 1) * s**(4k+1) = s - s**5 + 5*s**9 - 35*s**13 + 285*s**17 - ... |
| Quintic with a solvable group x**5 - 2 = 0 | roots 2**(1/5)*e**(2*pi*i*k/5), k = 0..4; Galois group F_20 (Frobenius group of order 20), solvable |
| Cyclotomic quintic x**4 + x**3 + x**2 + x + 1 = 0 | roots e**(2*pi*i*k/5), k = 1..4, with cos(2*pi/5) = (sqrt(5) - 1)/4; Galois group Z/4 |
| Higher degree: radical solutions only for special structure | binomial x**n = a, reciprocal/palindromic (degree halving), compositions f(g(x)) with solvable pieces, and cyclotomic/Gauss-period polynomials |
| Binomial equation x**n = a | x = abs(a)**(1/n)*e**(i*(arg(a) + 2*pi*k)/n), k = 0..n-1 (n distinct roots for a != 0) |
| x**n = 1 | n-th roots of unity e**(2*pi*i*k/n), k = 0..n-1; the primitive ones are those with gcd(k, n) = 1 (phi(n) of them) |
| Even-degree palindromic equation of degree 2m | divide by x**m and substitute u = x + 1/x to obtain a polynomial of degree m in u; each root u gives x**2 - u*x + 1 = 0 |
| Composite polynomial f(g(x)) = 0 | solve f(u) = 0, then g(x) = u_j for each root u_j (e.g. (x**2 - 3*x)**2 - 2*(x**2 - 3*x) - 8 = 0 gives x**2 - 3*x = 4 or -2) |
| Polynomial in x**k a*x**(2k) + b*x**k + c = 0 | x**k = (-b +- sqrt(b**2 - 4*a*c))/(2*a), then k-th roots (x**6 - 7*x**3 - 8 = 0: x**3 = 8 or -1) |
| Polynomial with a repeated root | gcd(P, P') != 1 reveals multiple roots; solve gcd and the quotient P/gcd separately (squarefree decomposition) |
| Fundamental theorem of algebra for solving | every degree-n polynomial has exactly n complex roots with multiplicity; deflate each found root and continue (deflation is stable in order of increasing modulus) |
| Conjugate pairs for real polynomials | nonreal roots come in pairs z, conj(z); the real quadratic factor is x**2 - 2*Re(z)*x + abs(z)**2 |
| Vieta jumping (integer solutions) | if positive integers a, b satisfy (a**2 + b**2)/(a*b + 1) = k, then k is a perfect square (IMO 1988); the jump (a, b) -> (k*b - a, b) produces smaller solutions down to a = 0 |
| Rational root theorem example 6*x**3 - 11*x**2 - 3*x + 2 = 0 | candidates +-{1, 2}/{1, 2, 3, 6}; roots x = 2, 1/3, -1/2 (6*x**3 - 11*x**2 - 3*x + 2 = (x - 2)*(3*x - 1)*(2*x + 1)) |
| Integer root test | an integer root of a monic integer polynomial divides the constant term; check with P(+-d) = 0 for divisors d of a_0 |

Root Counting, Root Bounds & Root-Finding Algorithm Table:

| tool or example | statement, bound or iteration |
|---|---|
| **Counting and isolating real roots** | |
| Descartes example x**3 - 3*x + 1 | coefficient signs + - + give 2 sign changes, so 2 or 0 positive roots (actually 2: 0.3473, 1.5321); P(-x) = -x**3 + 3*x + 1 has 1 sign change, so exactly 1 negative root (-1.8794) |
| Descartes example x**4 + x**2 + 1 | no sign change, so no positive roots; P(-x) = P(x) has none either: no real roots |
| Descartes example x**5 - x - 1 | one sign change: exactly 1 positive root; P(-x) = -x**5 + x - 1 has 2 sign changes: 0 or 2 negative roots (actually 0) |
| Sturm chain for x**3 - 3*x + 1 | P_0 = x**3 - 3*x + 1, P_1 = 3*x**2 - 3, P_2 = 2*x - 1, P_3 = 9/4; variations: 3 at -inf, 0 at +inf, so 3 distinct real roots |
| Sturm count in an interval | roots in (a, b] = V(a) - V(b); for the chain above V(0) = 2 (signs +, -, -, +), V(1) = 1 (signs -, 0, +, + with the zero dropped) and V(2) = 0: one root in (0, 1], namely 0.3473, and one in (1, 2], namely 1.5321 |
| Budan-Fourier example | for x**3 - 3*x + 1 on (0, 1]: derivative sequence at 0: (1, -3, 0, 6) has 2 variations, at 1: (-1, 0, 6, 6) has 1 variation, so at most 1 root, and by parity exactly 1 |
| Rational root candidates | for a_n*x**n + ... + a_0 with a_0, a_n != 0: candidates p/q with p \| a_0 and q \| a_n; reduce by P(1) and P(-1) divisibility: (p - q) divides P(1), (p + q) divides P(-1) |
| Intermediate value theorem bracketing | f continuous with f(a)*f(b) < 0 has a root in (a, b); bracket from sign tables or from the Cauchy bound [-R, R] |
| Number of real roots from the discriminant | real cubic: Disc > 0 gives 3 real roots; real quartic: see the quartic discriminant criteria; for general degree use Sturm or the signature of the Hermite matrix |
| Rolle's theorem for root separation | between two consecutive real roots of P lies a root of P'; so a polynomial of degree n has at most (number of real roots of P') + 1 real roots |
| Newton polygon root sizes | the p-adic (or the archimedean, for large/small roots) absolute values of the roots of sum a_k*x**k are given by the slopes of the lower (upper) convex hull of the points (k, v(a_k)) (resp. (k, -log abs(a_k))) |
| **Root bounds with a worked example (x**3 - 6*x**2 + 11*x - 6, roots 1, 2, 3)** | |
| Cauchy bound | abs(z) <= 1 + max(6, 11, 6) = 12 (valid, loose); lower bound abs(z) >= 6/(6 + 11) = 0.353 |
| Fujiwara bound | 2*max(6, sqrt(11), (6/2)**(1/3)) = 12 |
| Lagrange bound | max(1, 6 + 11 + 6) = 23 |
| Kojima bound | q_1 + q_2 = 6 + sqrt(11) = 9.317 (q_k = abs(a_(n-k))**(1/k) = 6, 3.317, 1.817) |
| Gershgorin on the companion matrix | C = [[0, 0, 6], [1, 0, -11], [0, 1, 6]]: row discs have radius max(6, 12, 7) = 12 (so abs(z) <= 12), column discs give max(1, 1, 23) = 23 |
| Mahler measure example M(x**2 - x - 1) | (1 + sqrt(5))/2 = 1.618... (golden ratio, a Pisot number) |
| Lehmer's polynomial | x**10 + x**9 - x**7 - x**6 - x**5 - x**4 - x**3 + x + 1 has Mahler measure 1.17628081826..., conjecturally the smallest value above 1 (verified for degrees up to 44 and for many families) |
| Jensen's formula for the Mahler measure | integral(0..1) ln abs(p(e**(2*pi*i*t))) dt = ln abs(a_n) + sum_i ln max(1, abs(r_i)) |
| Landau/Mignotte bound | M(p) <= norm_2(p) <= sqrt(n + 1)*max abs(a_k); for a factor g \| p in Z[x]: norm_1(g) <= 2**deg(g) * norm_2(p) |
| Newton's sums example | x**3 - 6*x**2 + 11*x - 6: p_1 = 6, p_2 = 6*6 - 2*11 = 14, p_3 = 6*14 - 11*6 + 3*6 = 36 (equals 1 + 8 + 27) |
| Wilkinson polynomial prod_(k=1..20) (x - k) | coefficient of x**19 is -210; root k responds to a relative perturbation of the x**19 coefficient with sensitivity k**19/((k-1)!*(20-k)!), about 2.1*10**9 for k = 15, so a change of 2**(-23) in that coefficient moves roots by O(1) |
| Root sensitivity formula | d r_k/d a_j = -r_k**j/P'(r_k) for P(x) = sum a_j*x**j; condition number of the root (relative) = sum_j abs(a_j)*abs(r_k)**j/(abs(r_k)*abs(P'(r_k))) |
| Backward error of a computed root | for a computed approximation z, the smallest relative coefficient perturbation making z an exact root is abs(P(z))/sum_j abs(a_j)*abs(z)**j |
| **Iterative root-finding for polynomials** | |
| Newton's method for a polynomial root | x_(k+1) = x_k - P(x_k)/P'(x_k) with P, P' evaluated by Horner in 2*n multiplications; quadratic convergence at simple roots, linear (ratio (m - 1)/m) at roots of multiplicity m |
| Newton with multiplicity correction | x_(k+1) = x_k - m*P(x_k)/P'(x_k) restores quadratic convergence at a root of known multiplicity m; or apply Newton to P/P' (all roots simple) |
| Newton basin and starting points | Newton for z**3 - 1 = 0 has fractal basin boundaries; starting at x_0 on the Cauchy circle or using x_0 = -a_(n-1)/(n*a_n) +- R is safer |
| Halley for polynomials | x_(k+1) = x_k - 2*P*P'/(2*P'**2 - P*P''); cubic convergence at simple roots |
| Deflation | after finding a root r divide P by (x - r) with synthetic division; to limit error growth find roots in increasing modulus (forward deflation) and polish with Newton on the original P |
| Durand-Kerner step for x**2 - 3*x + 2 | from z_1 = 0.4 + 0.9*i, z_2 = (0.4 + 0.9*i)**2: iterate z_i <- z_i - P(z_i)/(z_i - z_j) simultaneously; the iterates converge to the roots 1 and 2 |
| Companion eigenvalue example | x**2 - 3*x + 2: C = [[0, -2], [1, 3]] has eigenvalues 1 and 2 (characteristic polynomial lambda**2 - 3*lambda + 2) |
| Eigenvalues of the companion matrix for the x**3 - 6*x**2 + 11*x - 6 | lambda**3 - 6*lambda**2 + 11*lambda - 6 = (lambda - 1)*(lambda - 2)*(lambda - 3), spectrum {1, 2, 3} |
| Resultant elimination example | common solutions of x**2 + y**2 = 1 and x*y = 1/4: substituting y = 1/(4*x) (equivalently Res_y(y**2 + x**2 - 1, 4*x*y - 1) up to a factor) gives 16*x**4 - 16*x**2 + 1 = 0, so x**2 = (2 +- sqrt(3))/4 |
| Hermite signature example | x**2 + 1: Newton sums p_0 = 2, p_1 = 0, p_2 = -2; H = [[2, 0], [0, -2]] has signature 0: no real roots; x**2 - 1: p_2 = 2, H = [[2, 0], [0, 2]] positive definite: two real roots |
| Routh-Hurwitz for cubics | a_0*s**3 + a_1*s**2 + a_2*s + a_3 (a_0 > 0) is Hurwitz stable iff a_1 > 0, a_3 > 0 and a_1*a_2 > a_0*a_3 |
| Routh-Hurwitz for quartics | a_0*s**4 + a_1*s**3 + a_2*s**2 + a_3*s + a_4 (a_0 > 0) is stable iff a_1, a_3, a_4 > 0 and a_1*a_2*a_3 > a_0*a_3**2 + a_1**2*a_4 |
| Routh-Hurwitz for quadratics | a_0*s**2 + a_1*s + a_2 (a_0 > 0) is stable iff a_1 > 0 and a_2 > 0 |
| Jury criterion for quadratics (discrete time) | z**2 + a_1*z + a_2 has both roots in the open unit disc iff abs(a_2) < 1 and abs(a_1) < 1 + a_2 |
| Schur-Cohn for quadratics | the same condition abs(a_2) < 1, abs(a_1) < 1 + a_2 is the triangle of stability in the (a_1, a_2) plane |
| Lienard-Chipart criterion | stability needs only half of the Hurwitz minors together with positivity of every second coefficient, reducing the test cost |
| Kharitonov's theorem | an interval polynomial family is Hurwitz stable iff its four Kharitonov polynomials are stable |
| Gauss-Lucas theorem | the roots of P' lie in the convex hull of the roots of P |
| Eneström-Kakeya theorem | if 0 < a_0 <= a_1 <= ... <= a_n then all roots of sum a_k*x**k lie in abs(z) <= 1; in general roots lie in the annulus min(a_k/a_(k+1)) <= abs(z) <= max(a_k/a_(k+1)) |
| Cohn's and Schur-Cohn root-in-disc criteria | the number of roots inside the unit disc is determined from the Schur-Cohn sequence of the reversed-and-conjugated polynomial |
| Jenkins-Traub stage example | stage one: H^(0) = P', H^(lambda+1)(z) = (H^(lambda)(z) - (H^(lambda)(0)/P(0))*P(z))/z (no-shift); stage 2/3 replace 0 by shifts s and iterate z <- s - P(s)/H-bar(s) |

==================== RATIONAL, RADICAL & ABSOLUTE-VALUE EQUATIONS, INEQUALITIES, EXPONENTIAL/LOGARITHMIC/LAMBERT W, TRIGONOMETRIC AND HYPERBOLIC EQUATIONS ====================

Rational Equation Procedure: write P(x)/Q(x) = 0 as P(x) = 0 with Q(x) != 0; for sums of fractions multiply by the LCD, solve the resulting polynomial equation, and discard every root at which any original denominator vanishes
Radical Equation Procedure: isolate one radical, raise both sides to the power n, repeat; each squaring can introduce extraneous roots, so substitute every candidate into the original equation (for even n require the isolated side to be nonnegative)
Absolute-Value Equation Rules: abs(f) = a (a >= 0) iff f = a or f = -a; abs(f) = abs(g) iff f = g or f = -g; abs(f) = g iff g >= 0 and f = +-g; no solution when a < 0
Absolute-Value Inequality Rules: abs(f) < a iff -a < f < a (a > 0); abs(f) > a iff f < -a or f > a; abs(f) <= a iff -a <= f <= a; abs(f) < g iff -g < f < g (g > 0); abs(f) < abs(g) iff f**2 < g**2
Sign-Chart Method: solve P(x)/Q(x) > 0 or < 0 by listing the real zeros of P (closed endpoints for >= or <=) and of Q (always open), testing the sign on each interval; the sign changes at a zero of odd multiplicity and does not change at even multiplicity
Quadratic Inequality Solution Sets: for a > 0 and real roots r_1 < r_2, a*x**2 + b*x + c < 0 iff r_1 < x < r_2 and > 0 iff x < r_1 or x > r_2; when b**2 < 4*a*c, a*x**2 + b*x + c > 0 for all real x; reverse the signs for a < 0
Monotone Function Inequalities: a**x < a**y iff x < y for a > 1 and iff x > y for 0 < a < 1; log_a x < b iff 0 < x < a**b for a > 1 and iff x > a**b for 0 < a < 1; always intersect with the domain x > 0 for logarithms
Extraneous-Root Rules: squaring, multiplying by an expression containing x, taking logarithms of a sum, and clearing denominators can add solutions; only equivalences (iff steps) preserve the solution set, so always check candidates in the original equation and domain
Exponential Equation Strategies: write both sides with the same base and equate exponents; take logarithms; use substitution u = a**x for equations that are polynomial in a**x (u > 0); mixed equations such as a**x = b*x + c are solved by the Lambert W function
Logarithmic Equation Strategies: combine logarithms with product/quotient/power laws (valid only for positive arguments), convert log_a f = b to f = a**b, and reject solutions that make any logarithm argument nonpositive
Lambert W Function: W is the inverse of w -> w*e**w; real branches W_0 on [-1/e, inf) (W_0 >= -1) and W_(-1) on [-1/e, 0) (W_(-1) <= -1), with W_0(-1/e) = W_(-1)(-1/e) = -1; complex branches W_k for integers k; W'(x) = W(x)/(x*(1 + W(x))) for x != 0, -1/e
Trigonometric Equation Strategy: reduce to one function of one argument using identities (Pythagorean, double angle, sum-to-product), substitute t = sin x, cos x, tan x or t = tan(x/2) (Weierstrass), solve the algebraic equation, then write all x with the periodic general solution and check restrictions (denominators, domains, squaring)
Periodicity of General Solutions: sin and cos have period 2*pi; tan and cot have period pi; equations f(k*x) = c have period 2*pi/k (or pi/k); intersect solution families carefully, because the union of arithmetic progressions may simplify (x = k*pi and x = pi/2 + k*pi give x = k*pi/2)
Principal-Value Conventions: arcsin takes values in [-pi/2, pi/2], arccos in [0, pi], arctan in (-pi/2, pi/2), arccot in (0, pi) (one convention); arcsin(sin x) = x only for x in [-pi/2, pi/2], arccos(cos x) = abs(x) for x in [-pi, pi], arctan(tan x) = x for x in (-pi/2, pi/2)

Rational, Radical & Absolute-Value Equation Table:

| equation or inequality | solution set |
|---|---|
| **Rational equations** | |
| 1/x + 1/(x + 1) = 5/6 | 5*x**2 - 7*x - 6 = 0, x = 2 or x = -3/5 (both valid) |
| x/(x - 1) = 1/(x - 1) + 2 | clearing denominators gives x = 1 + 2*(x - 1), x = 1, which makes a denominator vanish: no solution (extraneous root) |
| 1/a + 1/b = 1/t (work problems, parallel resistors) | t = a*b/(a + b); combined rate adds: 1/t = 1/a + 1/b |
| a/b = c/d (proportion) | a*d = b*c for b, d != 0 (cross multiplication) |
| (x**2 - 1)/(x - 1) = 2 | x + 1 = 2 for x != 1, so x = 1 is excluded: no solution |
| x + 1/x = c | x**2 - c*x + 1 = 0, x = (c +- sqrt(c**2 - 4))/2; real iff abs(c) >= 2; roots are reciprocals |
| 1/(x - a) + 1/(x - b) = 1/c | c*(2*x - a - b) = (x - a)*(x - b), a quadratic; roots x = ((a + b + 2*c) +- sqrt((a - b)**2 + 4*c**2))/2 |
| Rational inequality (x - 1)/(x + 2) >= 0 | x < -2 or x >= 1 (zero at 1 included, pole at -2 excluded) |
| Rational inequality 1/x < 1 | x < 0 or x > 1 |
| Rational inequality (x + 1)/(x - 3) <= 2 | (x + 1 - 2*(x - 3))/(x - 3) = (7 - x)/(x - 3) <= 0: x < 3 or x >= 7 |
| Polynomial inequality (x - 1)*(x + 2)**2*(x - 3) < 0 | 1 < x < 3 with x != -2 (the factor (x + 2)**2 does not change sign; -2 is a zero so it is excluded for strict <) |
| Polynomial inequality x**3 - 3*x + 1 > 0 | x in (-1.8794, 0.3473) or x > 1.5321 (roots 2*cos(8*pi/9), 2*cos(4*pi/9), 2*cos(2*pi/9)) |
| Quadratic inequality x**2 - 5*x + 6 < 0 | 2 < x < 3 |
| Quadratic inequality x**2 + x + 1 > 0 | all real x (discriminant -3 < 0) |
| Quartic inequality x**4 - 5*x**2 + 4 <= 0 | -2 <= x <= -1 or 1 <= x <= 2 |
| **Radical equations** | |
| sqrt(x + 2) = x | squaring: x**2 - x - 2 = 0, x = 2 or -1; x = -1 gives sqrt(1) = 1 != -1 (extraneous): x = 2 |
| sqrt(2*x + 3) = x | x**2 - 2*x - 3 = 0, x = 3 or -1; only x = 3 is valid |
| sqrt(x + a) + sqrt(x + b) = c | x = ((c**2 + b - a)/(2*c))**2 - b, valid iff c > 0, c**2 + b - a >= 0 and c**2 + a - b >= 0 |
| sqrt(x) + sqrt(x + 7) = 7 | x = 9 (3 + 4 = 7) |
| sqrt(x + 5) - sqrt(x - 3) = 2 | x = 4 (3 - 1 = 2); the squared forms give a single valid root |
| Cube-root equation x**(2/3) - 3*x**(1/3) + 2 = 0 | u = x**(1/3) = 1 or 2, so x = 1 or x = 8 (valid for real cube roots of any sign) |
| x**(1/2) = x**(1/3) | x = 0 or x = 1 (x >= 0 required) |
| Equation with two radicals sqrt(3*x + 1) = sqrt(x + 5) | 3*x + 1 = x + 5, x = 2 (check: both sides sqrt 7) |
| Equation sqrt(x**2 - 4) = x - 1 | x**2 - 4 = x**2 - 2*x + 1, so x = 5/2; check: sqrt(9/4) = 3/2 = x - 1 valid |
| Radical inequality sqrt(x) < x | x > 1 (and x = 0 gives equality); sqrt(x) < 2 gives 0 <= x < 4 |
| Radical inequality sqrt(x + 2) > x | -2 <= x < 2 (for x >= 0 square: x + 2 > x**2 gives x < 2; every x in [-2, 0) holds since the root is nonnegative) |
| Equation with nested radical sqrt(x + sqrt(x)) = 2 | square: x + sqrt(x) = 4, u = sqrt(x): u**2 + u - 4 = 0, u = (-1 + sqrt(17))/2, x = (9 - sqrt(17))/2 = 2.4384 |
| Equation with fractional powers x**(5/2) = 32 | x = 32**(2/5) = 4 (x >= 0) |
| Reciprocal radical equation 1/sqrt(x) + sqrt(x) = 5/2 | u = sqrt(x): u**2 - 5*u/2 + 1 = 0, u = 2 or 1/2, x = 4 or 1/4 |
| Equation (x - 1)**(1/3) = 2 | x = 9 (cube both sides, no extraneous roots for odd powers) |
| Equation of the form sqrt(f) + sqrt(g) = h | isolate, square to get 2*sqrt(f*g) = h**2 - f - g, require the right side >= 0, square again and check |
| **Absolute-value equations and inequalities** | |
| abs(x) = a, a >= 0 | x = a or x = -a (x = 0 when a = 0; no solution when a < 0) |
| abs(x - a) = b, b >= 0 | x = a + b or x = a - b |
| abs(2*x - 3) = 5 | x = 4 or x = -1 |
| abs(x - 1) = abs(x + 3) | x - 1 = -(x + 3), x = -1 (the other branch gives 1 = -3: impossible) |
| abs(f(x)) = abs(g(x)) | f = g or f = -g |
| abs(x**2 - 1) = x + 1 | cases: x**2 - 1 = x + 1 gives x = 2 or -1; x**2 - 1 = -(x + 1) gives x = 0 or -1; with x + 1 >= 0 all of x = -1, 0, 2 are valid |
| abs(x - a) + abs(x - b) = c (a < b) | no solution if c < b - a; the whole segment [a, b] if c = b - a; otherwise two solutions x = (a + b - c)/2 and x = (a + b + c)/2 |
| abs(x - a) < abs(x - b), a < b | x < (a + b)/2 (points nearer to a than to b) |
| abs(x) < a | -a < x < a (a > 0); empty if a <= 0 |
| abs(x) > a | x < -a or x > a (a >= 0); all real x if a < 0 |
| abs(x - 2) <= 3 | -1 <= x <= 5 |
| abs(2*x + 1) > 5 | x < -3 or x > 2 |
| abs(x - 1) + abs(x + 1) < 4 | -2 < x < 2 |
| abs(x + 1) - abs(x - 2) >= 1 | x >= 1 (piecewise: x <= -1 gives -3 >= 1 false; -1 < x < 2 gives 2*x - 1 >= 1 so x >= 1; x >= 2 gives 3 >= 1 true) |
| Triangle inequality | abs(a + b) <= abs(a) + abs(b); abs(abs(a) - abs(b)) <= abs(a - b); equality iff a*b >= 0 (resp. a*b <= 0 for the difference form) |
| Piecewise-linear equation f(x) = abs(x) + abs(x - 1) = c | no solution for c < 1; the segment [0, 1] for c = 1; x = (1 - c)/2 and x = (1 + c)/2 for c > 1 |
| abs(abs(x) - 1) = 1/2 | abs(x) = 3/2 or 1/2, so x = +-3/2, +-1/2 |
| abs(x) = x**2 | x = 0, 1, -1 (abs(x)*(abs(x) - 1) = 0) |
| Floor equation floor(x) = n | n <= x < n + 1 (n an integer); ceil(x) = n iff n - 1 < x <= n |
| Fractional part equation {x} = 1/2 | x = n + 1/2, n in Z; x = floor(x) + {x} with 0 <= {x} < 1 |
| Sign function equation sgn(x) = x | x in {-1, 0, 1} |
| Max/min equation max(x, 2*x - 3) = 4 | x = 7/2 (for x <= 3 the maximum is x and cannot equal 4; for x >= 3 it is 2*x - 3 = 4) |
| Floor equation floor(2*x) = x | x = 0 only (the equation forces x to be an integer, and then floor(2*x) = 2*x = x gives x = 0) |

Exponential, Logarithmic & Lambert W Equation Table:

| equation | solution |
|---|---|
| **Exponential equations** | |
| a**x = b (a > 0, a != 1, b > 0) | x = ln(b)/ln(a) = log_a(b); no real solution for b <= 0 |
| a**f(x) = a**g(x) (a > 0, a != 1) | f(x) = g(x) |
| a**f(x) = b**g(x) | f(x)*ln(a) = g(x)*ln(b) (take logarithms) |
| a*b**x = c*d**x | x = ln(c/a)/ln(b/d) for b != d and c/a > 0 |
| e**(2*x) - 3*e**x + 2 = 0 | u = e**x: u = 1 or 2, so x = 0 or x = ln(2) |
| 2**(2*x) - 5*2**x + 4 = 0 | u = 2**x: u = 1 or 4, so x = 0 or x = 2 |
| 4**x - 3*2**x - 4 = 0 | u = 2**x: u = 4 or -1; only u = 4 is positive, x = 2 |
| a**x + a**(-x) = c | real solutions iff c >= 2: x = +-ln((c + sqrt(c**2 - 4))/2)/ln(a), i.e. x = +-acosh(c/2)/ln(a) |
| a**x - a**(-x) = c | x = asinh(c/2)/ln(a) = ln((c + sqrt(c**2 + 4))/2)/ln(a) |
| Sum of exponentials with different bases 2**x + 3**x = 5 | x = 1 (the left side is strictly increasing, hence the root is unique) |
| Exponential-polynomial e**x = 1 + x | only x = 0 (convexity: e**x >= 1 + x with equality at 0) |
| Exponential vs linear e**x = c*x | no real root for c < e, one double root x = 1 for c = e, two roots -W_0(-1/c) and -W_(-1)(-1/c) for c > e |
| Exponent with base x x**x = a | x = ln(a)/W(ln a) for a >= 1 (principal branch; for 1/e**(1/e) <= a < 1 there is also a second root with W_(-1)) |
| x**x = 1 | x = 1 (for x > 0); with negative integers x = -1 also satisfies (-1)**(-1) = -1 != 1: only x = 1 |
| x**y = y**x with y = (1 + 1/t)*x | x = (1 + 1/t)**t, y = (1 + 1/t)**(t + 1) for t > 0 parametrize the positive solutions besides x = y; the integer pair is (2, 4) |
| Equation with variable base and exponent x**(x**2) = x**4 | x = 1 or x**2 = 4: x = 2 (x = -1 gives (-1)**1 = -1 vs 1: no); x > 0 only |
| Compound interest solve for time A = P*(1 + r)**t | t = ln(A/P)/ln(1 + r); continuous: t = ln(A/P)/r; doubling time ln(2)/ln(1 + r) ~ 0.693/r |
| Half-life equation N = N_0*(1/2)**(t/T) | t = T*ln(N_0/N)/ln(2) |
| Exponential growth/decay y = y_0*e**(k*t) | k = ln(y_1/y_0)/t_1; time to reach y: t = ln(y/y_0)/k |
| Logistic equation solve y = L/(1 + e**(-k*(t - t_0))) | t = t_0 - (1/k)*ln(L/y - 1) for 0 < y < L |
| Exponential inequality a**x < b (b > 0) | x < log_a(b) for a > 1 and x > log_a(b) for 0 < a < 1; for b <= 0 there is no solution since a**x > 0 |
| Exponential inequalities 2**x > 8 and (1/2)**x > 8 | x > 3 for the first, x < -3 for the second |
| Exponential inequality e**(2*x) - 3*e**x + 2 < 0 | (e**x - 1)*(e**x - 2) < 0: 0 < x < ln(2) |
| **Logarithmic equations** | |
| log_a(x) = b (a > 0, a != 1) | x = a**b (x > 0 automatically) |
| log_a(f) = log_a(g) | f = g with f > 0, g > 0 |
| ln(x) + ln(x - 1) = ln(2) | x*(x - 1) = 2, x = 2 or -1; domain x > 1: x = 2 only |
| log_2(x) + log_2(x - 2) = 3 | x*(x - 2) = 8, x = 4 or -2; x > 2: x = 4 |
| log(x**2) = 2*log(x) | true only for x > 0; in general log(x**2) = 2*log(abs(x)) for x != 0 |
| log_x(8) = 3 | x**3 = 8, x = 2 (base x > 0, x != 1) |
| log_x(2) + log_2(x) = 5/2 | t = log_2(x): t + 1/t = 5/2, t = 2 or 1/2, x = 4 or sqrt(2) |
| x**(log(x)) = 100*x (log base 10) | (log x)**2 = 2 + log x, log x = 2 or -1, x = 100 or 1/10 |
| log(x - 1) + log(x + 1) = log(3) | x**2 - 1 = 3, x = 2 (x = -2 violates x > 1) |
| log_a(x) = log_b(x) | x = 1 when a != b (both vanish) |
| ln(ln(x)) = 1 | x = e**e = 15.154 |
| e**(ln x) = x vs ln(e**x) = x | identities for x > 0 and all real x respectively |
| Logarithmic inequality log_2(x) < 3 | 0 < x < 8 |
| Logarithmic inequality log_(1/2)(x) < 3 | x > 1/8 |
| Logarithmic inequality log(x - 1) + log(x + 1) < log(3) | 1 < x < 2 |
| Logarithm of absolute value ln abs(x - 1) = 0 | x = 0 or x = 2 |
| Logarithmic equation with quadratic ln(x)**2 - 3*ln(x) + 2 = 0 | ln x = 1 or 2, x = e or e**2 |
| Equation a**x = x (a > 1) | no real root for a > e**(1/e), one root at a = e**(1/e) (x = e), two roots otherwise: x = -W_0(-ln a)/ln a and x = -W_(-1)(-ln a)/ln a |
| Equation x = a**x with 0 < a < 1 | exactly one real root x = -W_0(-ln a)/ln a (the fixed point of the decreasing map x -> a**x) |
| **Lambert W equations** | |
| x*e**x = a | x = W(a): a >= -1/e real solution(s) W_0(a), and W_(-1)(a) also when -1/e <= a < 0 |
| x*e**(-x) = a | x = -W(-a) (principal real solutions for -a >= -1/e, i.e. a <= 1/e) |
| (x + c)*e**x = d | x = W(d*e**c) - c |
| x**2*e**x = a (a > 0) | x*e**(x/2) = +-sqrt(a), x = 2*W(+-sqrt(a)/2) |
| e**x = c*x | x = -W(-1/c) (see above), c >= e for real roots |
| x**a = b*e**x type, general trinomial of exp and linear: a**x = b*x + c | x = -c/b - W(-(ln(a)/b)*a**(-c/b))/ln(a), real iff the argument of W is >= -1/e |
| e**x = x + 2 | x = -2 - W_0(-e**(-2)) = -1.8414 and x = -2 - W_(-1)(-e**(-2)) = 1.1462 |
| x*ln(x) = a | x = e**(W(a)) = a/W(a) for a >= -1/e (x > 0) |
| x**x = a via W | x = e**(W(ln a)) = ln(a)/W(ln a) for ln a >= -1/e |
| x + e**x = 0 | x = -W(1) = -0.5671432904 |
| ln(x) = x - 2 | x = -W_0(-e**(-2)) = 0.1586 and x = -W_(-1)(-e**(-2)) = 3.1462 |
| 2**x = x**2 via W | x = 2, 4 (W_0 and W_(-1) at -ln(2)/2) and x = -(2/ln 2)*W_0(ln(2)/2) = -0.7667 |
| Lambert W identities | W(x)*e**W(x) = x; e**W(x) = x/W(x); W(x*e**x) = x for x >= -1 (W_0); W(x*ln(x)) = ln(x) for x >= 1/e (W_0) |
| Lambert W derivative | W'(x) = W(x)/(x*(1 + W(x))) = 1/(x + e**W(x)) |
| Lambert W integral | integral W(x) dx = x*(W(x) - 1 + 1/W(x)) + C |
| Lambert W asymptotics | W_0(x) ~ ln(x) - ln(ln(x)) + ln(ln(x))/ln(x) as x -> inf; W_0(x) = x - x**2 + 3*x**3/2 - 8*x**4/3 + ... near 0 |
| Lambert W power series | W_0(x) = sum_(n>=1) (-n)**(n-1)*x**n/n! for abs(x) < 1/e |
| Lambert W special values | W_0(0) = 0; W_0(e) = 1; W_0(-1/e) = -1; W_0(1) = 0.5671432904 (omega constant); W_0(-ln(2)/2) = -ln(2); W_(-1)(-ln(2)/2) = -2*ln(2) |
| Complex branches of W | W_k(x) for integers k are the solutions w = log(x) + 2*pi*i*k - log(w); the branch points are x = 0 (all branches except W_0) and x = -1/e (W_0, W_1, W_(-1)) |
| Wright omega function | omega(z) = W_(K(z))(e**z) solves w + ln(w) = z with a single-valued continuation; omega(x) for real x is the unique positive solution of w + ln(w) = x |
| Delay differential/steady-state use | the characteristic equation s + a = b*e**(-s*tau) has roots s = -a + W_k(b*tau*e**(a*tau))/tau for each branch k |
| Planck/Wien displacement equation (5 - x)*e**x = 5 | x = 5 + W_0(-5*e**(-5)) = 4.965114231744276 (Wien's constant b = h*c/(k*x*T)) |

Numerical Solutions of Standard Transcendental Equations:

| equation | numerical solution (Newton, verified by residual) |
|---|---|
| **Standard transcendental equations** | |
| cos(x) = x | x = 0.739085133215 (Dottie number, unique real root (fixed point of cos, contraction on [0, 1])) |
| e**(-x) = x | x = 0.567143290410 (x = W_0(1) = Omega) |
| x = 2*sin(x), x > 0 | x = 1.895494267034 (unique positive root) |
| tan(x) = x, root near 4.4 | x = 4.493409457909 (n-th positive root near (n + 1/2)*pi - 1/((n + 1/2)*pi)) |
| tan(x) = x, root near 7.7 | x = 7.725251836938 (n-th positive root near (n + 1/2)*pi - 1/((n + 1/2)*pi)) |
| tan(x) = x, root near 10.9 | x = 10.904121659429 (n-th positive root near (n + 1/2)*pi - 1/((n + 1/2)*pi)) |
| tan(x) = x, root near 14.0 | x = 14.066193912831 (n-th positive root near (n + 1/2)*pi - 1/((n + 1/2)*pi)) |
| x*ln(x) = 1 | x = 1.763222834352 (x = e**(W_0(1)) = 1/W_0(1)) |
| x**x = 2 | x = 1.559610469462 (x = ln(2)/W_0(ln 2)) |
| x**3 - 2*x - 5 = 0 | x = 2.094551481542 (Wallis's classic cubic (Newton's example); only real root) |
| x**3 - x - 1 = 0 | x = 1.324717957245 (plastic number, only real root, a Pisot number) |
| x**5 - x - 1 = 0 | x = 1.167303978261 (only real root; Galois group S_5 (not solvable by radicals)) |
| x**3 - x**2 + 1 = 0 | x = -0.754877666247 (only real root; x**5 + x + 1 = (x**2 + x + 1)*(x**3 - x**2 + 1)) |
| x**5 + x - 1 = 0 | x = 0.754877666247 (unique real root since f' = 5*x**4 + 1 > 0; here x**5 + x - 1 = (x**2 - x + 1)*(x**3 + x**2 - 1), so the root is also the root of x**3 + x**2 - 1) |
| e**x = 3*x, smaller root | x = 0.619061286736 (x = -W_0(-1/3)) |
| e**x = 3*x, larger root | x = 1.512134551658 (x = -W_(-1)(-1/3)) |
| e**x = x + 2, positive root | x = 1.146193220621 (x = -2 - W_(-1)(-e**(-2))) |
| e**x = x + 2, negative root | x = -1.841405660437 (x = -2 - W_0(-e**(-2))) |
| sin(x) = x/2, x > 0 | x = 1.895494267034 (same as x = 2*sin(x)) |
| cosh(x)*cos(x) = -1 (clamped-free beam), first positive root | x = 1.875104068712 (beam frequency equation, roots near (n + 1/2)*pi) |
| cosh(x)*cos(x) = 1, first positive root | x = 4.730040744863 (free-free / clamped-clamped beam equation, roots near (n + 1/2)*pi) |
| e**x = x**2 | one real root x = -0.703467422498 (x = -2*W_0(1/2) = -0.7034674225, since x**2 = e**x gives x = -e**(x/2)) |
| 2**x = x**2 | real roots x = -0.766664695962, 2 and 4 (x = -(2/ln 2)*W_0(ln(2)/2) = -0.7666646960; x = 2, 4 from W_0 and W_(-1) of -ln(2)/2) |
| tanh(x) = x/2 | x = 0 and x = +-1.915008048155 (nonzero roots exist because the slope of tanh at 0 exceeds 1/2) |
| x*e**x = 2 | x = W_0(2) = 0.852605502014 |
| ln(x) = 1/x | x = 1.763222834352 (x = e**(W_0(1)) = 1.7632... since x*ln(x) = 1) |
| tan(x) = 1/x, smallest positive root | x = 0.860333589019 |
| cos(x) = x**2 | x = +-0.824132312303 |
| e**(-x) = sin(x), smallest positive root | x = 0.588532743982 |
| x**x = 3 | x = 1.825455022925 (x = ln(3)/W_0(ln 3)) |
| J_0(x) = 0, zeros j_(0,1..4) | 2.404825558, 5.520078110, 8.653727913, 11.791534439 (Newton with the power series; zeros ~ (k - 1/4)*pi + 1/(8*(k - 1/4)*pi)) |
| W_0(1) | 0.567143290410 (satisfies w*e**w = 1) |
| W_0(e) | 1.000000000000 (satisfies w*e**w = e) |
| W_0(10) | 1.745528002741 (satisfies w*e**w = 10) |
| W_0(100) | 3.385630140290 (satisfies w*e**w = 100) |
| W_0(-0.1) | -0.111832559159 (satisfies w*e**w = -0.1) |
| W_0(-0.2) | -0.259171101819 (satisfies w*e**w = -0.2) |
| W_0(-0.3) | -0.489402227180 (satisfies w*e**w = -0.3) |
| W_(-1)(-0.1) | -3.577152063957 (satisfies w*e**w = -0.1) |
| W_(-1)(-0.2) | -2.542641357774 (satisfies w*e**w = -0.2) |
| W_(-1)(-0.3) | -1.781337023422 (satisfies w*e**w = -0.3) |
| W_0(0.5) | 0.351733711249 (satisfies w*e**w = 0.5) |
| W_0(2) | 0.852605502014 (satisfies w*e**w = 2) |
| W_0(1000) | 5.249602852402 (satisfies w*e**w = 1000) |
| W_0(-1/e) = W_(-1)(-1/e) | -1 (branch point, derivative infinite) |
| W_0(0) | 0; W_0(e) = 1; W_0(1) = Omega = 0.567143290409 (the omega constant, Omega*e**Omega = 1) |

Trigonometric Equation Solution Table:

| equation | general solution (k integer) |
|---|---|
| **Basic equations** | |
| sin(x) = c (abs(c) <= 1) | x = (-1)**k*asin(c) + k*pi, equivalently x = asin(c) + 2*k*pi or x = pi - asin(c) + 2*k*pi |
| cos(x) = c (abs(c) <= 1) | x = +-acos(c) + 2*k*pi |
| tan(x) = c (any real c) | x = atan(c) + k*pi |
| cot(x) = c (any real c) | x = acot(c) + k*pi = atan(1/c) + k*pi for c != 0, x = pi/2 + k*pi for c = 0 |
| sec(x) = c (abs(c) >= 1) | x = +-acos(1/c) + 2*k*pi |
| csc(x) = c (abs(c) >= 1) | x = (-1)**k*asin(1/c) + k*pi |
| sin(x) = 0 | x = k*pi |
| sin(x) = 1 | x = pi/2 + 2*k*pi |
| sin(x) = -1 | x = -pi/2 + 2*k*pi = 3*pi/2 + 2*k*pi |
| sin(x) = 1/2 | x = pi/6 + 2*k*pi or 5*pi/6 + 2*k*pi |
| sin(x) = -1/2 | x = -pi/6 + 2*k*pi or 7*pi/6 + 2*k*pi |
| sin(x) = sqrt(2)/2 | x = pi/4 + 2*k*pi or 3*pi/4 + 2*k*pi |
| sin(x) = sqrt(3)/2 | x = pi/3 + 2*k*pi or 2*pi/3 + 2*k*pi |
| cos(x) = 0 | x = pi/2 + k*pi |
| cos(x) = 1 | x = 2*k*pi |
| cos(x) = -1 | x = pi + 2*k*pi |
| cos(x) = 1/2 | x = +-pi/3 + 2*k*pi |
| cos(x) = -1/2 | x = +-2*pi/3 + 2*k*pi |
| cos(x) = sqrt(2)/2 | x = +-pi/4 + 2*k*pi |
| cos(x) = sqrt(3)/2 | x = +-pi/6 + 2*k*pi |
| tan(x) = 0 | x = k*pi |
| tan(x) = 1 | x = pi/4 + k*pi |
| tan(x) = -1 | x = -pi/4 + k*pi = 3*pi/4 + k*pi |
| tan(x) = sqrt(3) | x = pi/3 + k*pi |
| tan(x) = 1/sqrt(3) | x = pi/6 + k*pi |
| cot(x) = 0 | x = pi/2 + k*pi |
| sin(x) = c with abs(c) > 1 | no real solution; complex solutions x = pi/2 + 2*k*pi +- i*acosh(c) for c > 1 (e.g. sin(z) = 2 has z = pi/2 + 2*k*pi +- i*ln(2 + sqrt(3))) |
| cos(x) = c with abs(c) > 1 | no real solution; complex solutions x = 2*k*pi +- i*acosh(c) for c > 1 (cos(z) = 2 has z = 2*k*pi +- i*ln(2 + sqrt(3))) |
| **Equal-function equations** | |
| sin(x) = sin(a) | x = a + 2*k*pi or x = pi - a + 2*k*pi |
| cos(x) = cos(a) | x = +-a + 2*k*pi |
| tan(x) = tan(a) | x = a + k*pi (cos x != 0, cos a != 0) |
| sin(x) = cos(a) | x = pi/2 - a + 2*k*pi or x = pi/2 + a + 2*k*pi |
| sin(x)**2 = sin(a)**2 | x = +-a + k*pi |
| cos(x)**2 = cos(a)**2 | x = +-a + k*pi |
| tan(x)**2 = tan(a)**2 | x = +-a + k*pi |
| sin(m*x) = sin(n*x) | x = 2*k*pi/(m - n) or x = (pi + 2*k*pi)/(m + n) (m != +-n) |
| cos(m*x) = cos(n*x) | x = 2*k*pi/(m + n) or x = 2*k*pi/(m - n) (m != +-n) |
| tan(m*x) = tan(n*x) | (m - n)*x = k*pi, x = k*pi/(m - n) with cos(m*x), cos(n*x) != 0 |
| sin(3*x) = sin(x) | x = k*pi or x = pi/4 + k*pi/2 |
| cos(3*x) = cos(x) | x = k*pi/2 |
| tan(2*x) = tan(x) | x = k*pi (from 2*x = x + k*pi; the values x = pi/2 + k*pi are excluded because tan is undefined there) |
| sin(x) = -sin(a) | x = -a + 2*k*pi or x = pi + a + 2*k*pi |
| sin(x) + sin(y) = 0 | x = -y + 2*k*pi or x = pi + y + 2*k*pi |
| sin(x) = cos(x) | x = pi/4 + k*pi (tan x = 1) |
| sin(x) = -cos(x) | x = -pi/4 + k*pi (tan x = -1) |
| **Linear combinations and quadratic forms** | |
| a*sin(x) + b*cos(x) = c | solvable iff abs(c) <= R = sqrt(a**2 + b**2); x = (-1)**k*asin(c/R) - phi + k*pi with phi = atan2(b, a) |
| a*sin(x) + b*cos(x) = c via Weierstrass | with t = tan(x/2): (c + b)*t**2 - 2*a*t + (c - b) = 0 (check separately the excluded case x = pi + 2*k*pi, i.e. cos x = -1: then -b = c) |
| sin(x) + cos(x) = 1 | x = 2*k*pi or x = pi/2 + 2*k*pi |
| sin(x) + cos(x) = sqrt(2) | x = pi/4 + 2*k*pi (the maximum value R = sqrt(2)) |
| sqrt(3)*sin(x) + cos(x) = 1 | R = 2, phi = pi/6: sin(x + pi/6) = 1/2, x = 2*k*pi or x = 2*pi/3 + 2*k*pi |
| sin(x) - cos(x) = 0 | x = pi/4 + k*pi |
| 2*sin(x)**2 + sin(x) - 1 = 0 | sin x = 1/2 or sin x = -1: x = pi/6 + 2*k*pi, 5*pi/6 + 2*k*pi, -pi/2 + 2*k*pi |
| 2*cos(x)**2 - 3*cos(x) + 1 = 0 | cos x = 1 or cos x = 1/2: x = 2*k*pi or x = +-pi/3 + 2*k*pi |
| 2*sin(x)**2 + 3*cos(x) = 0 | 2 - 2*cos(x)**2 + 3*cos(x) = 0: cos x = 2 (impossible) or cos x = -1/2: x = +-2*pi/3 + 2*k*pi |
| tan(x)**2 - tan(x) - 2 = 0 | tan x = 2 or -1: x = atan(2) + k*pi or x = -pi/4 + k*pi |
| sin(x)*cos(x) = c | sin(2*x) = 2*c (abs(c) <= 1/2): x = (-1)**k*asin(2*c)/2 + k*pi/2 |
| sin(x)**2 - cos(x)**2 = c | -cos(2*x) = c: x = +-acos(-c)/2 + k*pi |
| sin(x)**4 + cos(x)**4 = 5/8 | 1 - sin(2*x)**2/2 = 5/8, sin(2*x) = +-sqrt(3)/2, x = +-pi/6 + k*pi/2 (equivalently cos(4*x) = -1/2) |
| sin(x) + sin(2*x) + sin(3*x) = 0 | sin(2*x)*(1 + 2*cos(x)) = 0: x = k*pi/2 or x = +-2*pi/3 + 2*k*pi |
| cos(x) + cos(3*x) = 0 | 2*cos(2*x)*cos(x) = 0: x = pi/4 + k*pi/2 or x = pi/2 + k*pi |
| sin(x) + sin(3*x) = 0 | 2*sin(2*x)*cos(x) = 0: x = k*pi/2 |
| cos(x) - cos(2*x) = 0 | cos 2x = cos x: x = 2*k*pi/3 |
| **Inverse-trigonometric equations (state the domain first)** | |
| arcsin(x) = c, -pi/2 <= c <= pi/2 | x = sin(c); no solution if c is outside [-pi/2, pi/2] |
| arccos(x) = c, 0 <= c <= pi | x = cos(c); no solution if c is outside [0, pi] |
| arctan(x) = c, abs(c) < pi/2 | x = tan(c) |
| arcsin(x) = arccos(x) | x = sqrt(2)/2 (take sin: x = sqrt(1 - x**2) with x >= 0) |
| arcsin(2*x) = arccos(x) | 2*x = sqrt(1 - x**2) with x >= 0, so x = 1/sqrt(5) (x = -1/sqrt(5) is extraneous) |
| arctan(x) + arctan(2*x) = pi/4 | (3*x)/(1 - 2*x**2) = 1 with 2*x**2 < 1: x = (-3 + sqrt(17))/4 = 0.2808 (the root (-3 - sqrt(17))/4 has 2*x**2 > 1 and gives the sum -3*pi/4) |
| arctan(x) + arctan(1/x) = pi/2 | true for all x > 0 (equals -pi/2 for x < 0) |
| arcsin(x) + arcsin(sqrt(1 - x**2)) = pi/2 | true for 0 <= x <= 1 |
| arcsin(sin x) = x | only for -pi/2 <= x <= pi/2; for other x use arcsin(sin x) = (-1)**k*(x - k*pi) with k the nearest integer to x/pi |
| arccos(cos x) = abs(x) | for -pi <= x <= pi; periodic extension with period 2*pi |
| arctan(tan x) = x | for -pi/2 < x < pi/2; in general x - pi*round(x/pi) |
| 2*arcsin(x) = arccos(1 - 2*x**2) | true for 0 <= x <= 1 (and equals -arccos(...) for -1 <= x < 0) |
| arctan(x) = arcsin(x/sqrt(1 + x**2)) | for all real x |
| arccos(x) = arctan(sqrt(1 - x**2)/x) | for 0 < x <= 1 (add pi for -1 <= x < 0) |
| Solving sin(arctan x) = 1/2 | x/sqrt(1 + x**2) = 1/2, x = 1/sqrt(3) |
| Solving cos(2*arcsin x) = 1/2 | 1 - 2*x**2 = 1/2, x = +-1/2 |
| Solving arccos(x) = 2*arcsin(x) | arccos x = pi/2 - arcsin x, so 3*arcsin x = pi/2: x = 1/2 |
| Solving arcsin(x) + arcsin(x*sqrt(3)) = pi/2 | with A + B = pi/2 we get sin(B) = cos(A): sqrt(3)*x = sqrt(1 - x**2), so x = 1/2 |

Hyperbolic & Mixed Trigonometric-Exponential Equation Table:

| equation | solution |
|---|---|
| **Hyperbolic equations** | |
| sinh(x) = c (any real c) | x = asinh(c) = ln(c + sqrt(c**2 + 1)) |
| cosh(x) = c (c >= 1) | x = +-acosh(c) = +-ln(c + sqrt(c**2 - 1)); no real solution for c < 1 |
| tanh(x) = c (abs(c) < 1) | x = atanh(c) = (1/2)*ln((1 + c)/(1 - c)) |
| coth(x) = c (abs(c) > 1) | x = (1/2)*ln((c + 1)/(c - 1)) |
| sech(x) = c (0 < c <= 1) | x = +-ln((1 + sqrt(1 - c**2))/c) |
| csch(x) = c (c != 0) | x = ln(1/c + sqrt(1/c**2 + 1)) for c > 0; x = asinh(1/c) in general |
| a*cosh(x) + b*sinh(x) = c | with u = e**x > 0: ((a + b)/2)*u**2 - c*u + (a - b)/2 = 0; solutions x = ln(u) for positive roots |
| cosh(x) = 2*sinh(x) | e**x + e**(-x) = 2*e**x - 2*e**(-x), so e**(2*x) = 3 and x = ln(3)/2 |
| sinh(x) = x | only x = 0 (sinh x > x for x > 0 and < x for x < 0) |
| tanh(x) = x | only x = 0 (abs(tanh x) < abs(x) for x != 0) |
| cosh(x) = c*x | two positive real roots iff c > 1.5088795 (the minimum of cosh(x)/x is attained at the solution x = 1.1996786 of x*tanh(x) = 1); one double root at equality; none below (c > 0) |
| Catenary parameter equation sinh(u)/u = k (k > 1) | unique positive u solving sinh(u) = k*u (convex growth: sinh u/u increases from 1 to infinity); for a hanging chain of length S between supports of span L, u = L/(2*a) and sinh(u)/u = S/L |
| Hyperbolic quadratic 2*cosh(x)**2 - 3*cosh(x) + 1 = 0 | cosh x = 1 or cosh x = 1/2 (rejected since cosh x >= 1): x = 0 |
| Hyperbolic equation sinh(x) + cosh(x) = c (c > 0) | e**x = c, so x = ln(c) |
| Complex exponential equation e**(i*z) = c (c != 0) | z = -i*ln(c) + 2*k*pi = arg(c) - i*ln(abs(c)) + 2*k*pi |
| Complex equation z**n = w | z = abs(w)**(1/n)*e**(i*(arg(w) + 2*k*pi)/n), k = 0..n-1 |
| Complex equation e**z = w (w != 0) | z = ln(abs(w)) + i*(arg(w) + 2*k*pi) |
| Complex equation sinh(z) = c | z = asinh(c) + 2*k*pi*i or z = i*pi - asinh(c) + 2*k*pi*i |
| Complex equation cosh(z) = c | z = +-acosh(c) + 2*k*pi*i |
| Complex equation tan(z) = c (c != +-i) | z = atan(c) + k*pi = (1/(2*i))*ln((1 + i*c)/(1 - i*c)) + k*pi; tan(z) = +-i has no solution |
| Equation x = cos(x) via fixed point | unique real root 0.7390851332 (see the numerical table); equation x = tan(x) has infinitely many roots, one in each interval (k*pi, k*pi + pi/2) for k >= 1 |

==================== NONLINEAR SYSTEMS, POLYNOMIAL SYSTEMS, SCALAR ROOT-FINDING METHODS WITH CONVERGENCE ORDERS, FIXED POINTS AND CONDITIONING ====================

Multivariate Newton Method: x_(k+1) = x_k - J_F(x_k)**(-1)*F(x_k), solved as J_F(x_k)*d_k = -F(x_k); local quadratic convergence if J_F(x*) is nonsingular and J_F is Lipschitz near x*; cost one Jacobian and one linear solve per step
Newton-Kantorovich Theorem: if J(x_0) is invertible with norm(J(x_0)**(-1)) <= beta, norm(J(x_0)**(-1)*F(x_0)) <= eta and J is Lipschitz with constant L on a ball around x_0, and h = beta*eta*L <= 1/2, then Newton's iteration converges to a root in that ball and the root is unique there
Damped Newton and Line Search: x_(k+1) = x_k + alpha_k*d_k with alpha_k chosen so that norm(F)**2 decreases (Armijo condition norm(F(x + alpha*d)) <= (1 - c*alpha)*norm(F(x))); globalizes Newton's method; Levenberg-Marquardt replaces J by J + mu*I (trust region)
Broyden's Method (good): B_(k+1) = B_k + ((y_k - B_k*s_k)*s_k^T)/(s_k^T*s_k) with s_k = x_(k+1) - x_k, y_k = F(x_(k+1)) - F(x_k); the secant condition B_(k+1)*s_k = y_k; q-superlinear convergence using only function values; the inverse form H_(k+1) = H_k + ((s_k - H_k*y_k)*s_k^T*H_k)/(s_k^T*H_k*y_k)
Smale's alpha Theory: with beta(f, x) = norm(Df(x)**(-1)*f(x)) and gamma(f, x) = sup_(k>=2) norm(Df(x)**(-1)*D**k f(x)/k!)**(1/(k-1)), if alpha = beta*gamma < (13 - 3*sqrt(17))/4 = 0.1577 then Newton's method started at x converges quadratically to a root; this certifies approximate zeros
Homotopy Continuation Principle (Gamma Trick): track roots of H(x, t) = (1 - t)*gamma*G(x) + t*F(x) from the known solutions of a start system G(x) = 0 (e.g. G_i = x_i**(d_i) - 1, total-degree homotopy with prod d_i paths) as t goes from 0 to 1; a random complex gamma makes all paths regular with probability one (gamma trick)
Bezout Bound: n polynomials in n variables of total degrees d_1..d_n have at most d_1*...*d_n isolated solutions in C**n (exactly that many counted in projective space with multiplicity if finite); two conics meet in at most 4 points, a line and a conic in at most 2
Bernstein-Kushnirenko-Khovanskii Theorem (BKK): a generic system of n polynomials in n variables with Newton polytopes P_1..P_n has exactly the mixed volume MV(P_1, ..., P_n) isolated solutions in (C minus 0)**n; polyhedral homotopy tracks exactly that many paths, often far fewer than the Bezout number
Resultant Elimination of a Variable: the resultant Res_x(f, g) in y vanishes at the y-coordinates of common solutions of f(x, y) = g(x, y) = 0 (leading coefficient caveats); iterate for more variables; Macaulay and sparse resultants generalize to several variables
Groebner Basis Solving: for a zero-dimensional ideal, a lexicographic Groebner basis contains a univariate polynomial in the last variable and is triangular (shape lemma), reducing the system to successive univariate solves; FGLM converts from degree orders
Krawczyk Operator: K(X) = m - C*F(m) + (I - C*F'(X))*(X - m) with m the midpoint of the box X and C approximately J(m)**(-1); if K(X) lies in the interior of X then X contains exactly one root; if K(X) and X are disjoint there is none
Interval Newton Operator: N(X) = m - F'(X)**(-1)*F(m) (via interval Gauss elimination); roots in X lie in N(X) intersect X; if N(X) is contained in the interior of X there is a unique root
Banach Fixed-Point Theorem (Error Bounds): if g maps a closed set into itself and abs(g(x) - g(y)) <= L*abs(x - y) with L < 1, then g has a unique fixed point x*, the iteration x_(k+1) = g(x_k) converges for every start, with a priori error abs(x_k - x*) <= L**k*abs(x_1 - x_0)/(1 - L) and a posteriori error abs(x_k - x*) <= L*abs(x_k - x_(k-1))/(1 - L)
Ostrowski Order Theorem: if g(x*) = x* and g'(x*) = ... = g^(p-1)(x*) = 0 with g^(p)(x*) != 0 then x_(k+1) = g(x_k) converges with order exactly p and asymptotic constant abs(g^(p)(x*))/p!; if 0 < abs(g'(x*)) < 1 the convergence is linear with rate abs(g'(x*))
Aitken Delta-Squared Acceleration: x^_k = x_k - (x_(k+1) - x_k)**2/(x_(k+2) - 2*x_(k+1) + x_k); applied inside the iteration (every third step) it gives Steffensen's method, which is quadratic and needs no derivative
Steffensen's Method: x_(k+1) = x_k - f(x_k)**2/(f(x_k + f(x_k)) - f(x_k)); quadratic convergence for simple roots at the cost of two evaluations of f per step, no derivative
Newton's Method for Scalar Equations: x_(k+1) = x_k - f(x_k)/f'(x_k); e_(k+1) ~ (f''(x*)/(2*f'(x*)))*e_k**2 for simple roots; for a root of multiplicity m the convergence is linear with ratio (m - 1)/m, restored to quadratic by x_(k+1) = x_k - m*f/f' (known m) or x_(k+1) = x_k - f*f'/(f'**2 - f*f'') (unknown m)
Secant Method: x_(k+1) = x_k - f(x_k)*(x_k - x_(k-1))/(f(x_k) - f(x_(k-1))); order (1 + sqrt(5))/2 = 1.618, e_(k+1) ~ abs(f''/(2*f'))**0.618*abs(e_k)**1.618; one function evaluation per step gives efficiency index 1.618 > Newton's sqrt(2)
Halley's and Householder's Methods: Halley x_(k+1) = x_k - 2*f*f'/(2*f'**2 - f*f'') has order 3; Householder of order d + 1 uses x_(k+1) = x_k + d*(1/f)**(d-1)/(1/f)**(d) (derivatives of 1/f); Chebyshev's method x - f/f' - f**2*f''/(2*f'**3) is also cubic
Muller's Method and Inverse Quadratic Interpolation: parabola through three points (in x, or in y for IQI); order 1.839 (root of t**3 = t**2 + t + 1); Muller can produce complex iterates from real data
Brent's Method: combines bisection, secant and inverse quadratic interpolation with a bracket maintained at every step; never slower than bisection (at most about (log2((b - a)/tol))**2 evaluations) and superlinear in practice; standard in scipy.optimize.brentq and MATLAB fzero
Dekker's, Ridders' and Illinois Methods: Dekker alternates secant and bisection; Ridders uses an exponential factor to get order sqrt(2) per evaluation (order 2 per two-evaluation step); the Illinois modification of regula falsi halves the stale endpoint's function value giving order 3**(1/3) = 1.442
Safeguarded Newton (rtsafe): keep a bracket [a, b] with f(a)*f(b) < 0; take the Newton step if it stays inside the bracket and decreases abs(f) fast enough, otherwise bisect; globally convergent with Newton's local speed
Stopping Criteria: stop when the bracket is shorter than tol (abs(b - a) <= 2*tol*(abs(x) + eps)), or abs(x_(k+1) - x_k) <= tol_x*(1 + abs(x_k)), or abs(f(x_k)) <= tol_f; for a simple root abs(x_k - x*) ~ abs(f(x_k))/abs(f'(x*)), so a small residual does not imply a small error when f' is small
Efficiency Index: the efficiency index of a method of order p using theta function evaluations (including derivatives) per step is p**(1/theta): Newton sqrt(2) = 1.414, Halley 3**(1/3) = 1.442, secant 1.618, Steffensen sqrt(2), Ostrowski (order 4, three evaluations) 4**(1/3) = 1.587
Kung-Traub Conjecture: an iteration without memory using theta evaluations per step has order at most 2**(theta - 1) (attained by optimal methods such as Newton for theta = 2, Ostrowski/Jarratt for theta = 3)
Conditioning of a Simple Root: a perturbation delta_f of the function values moves the root by delta_x ~ -delta_f(x*)/f'(x*); the absolute condition number is 1/abs(f'(x*)); for a root of multiplicity m the attainable accuracy is only about eps**(1/m)
Newton-Krylov (Jacobian-Free Newton-Krylov): solve J(x_k)*d = -F(x_k) approximately with GMRES, using Jacobian-vector products J*v ~ (F(x_k + h*v) - F(x_k))/h with h ~ sqrt(eps)*(1 + norm(x))/norm(v); inexact Newton converges superlinearly when the forcing term eta_k -> 0

Systems of Nonlinear Equations Table:

| system or technique | solution method or count |
|---|---|
| **Algebraic elimination and symmetric systems** | |
| x + y = s, x*y = p | x, y are the two roots of t**2 - s*t + p = 0, real iff s**2 >= 4*p; e.g. x + y = 5, x*y = 6 gives (2, 3) and (3, 2) |
| x**2 + y**2 = a, x + y = b | x*y = (b**2 - a)/2, so x, y are the roots of t**2 - b*t + (b**2 - a)/2 = 0, real iff 2*a >= b**2 |
| x**2 + y**2 = a, x*y = p | (x + y)**2 = a + 2*p and (x - y)**2 = a - 2*p: x, y = (+-sqrt(a + 2*p) +- sqrt(a - 2*p))/2 (a >= 2*abs(p)) |
| x + y = s, x**2 + y**2 = q | x*y = (s**2 - q)/2, then the quadratic t**2 - s*t + x*y |
| x**3 + y**3 = a, x + y = b | x*y = (b**3 - a)/(3*b) (b != 0), then the quadratic t**2 - b*t + x*y |
| x - y = d, x*y = p | (x + y)**2 = d**2 + 4*p: x = (d +- sqrt(d**2 + 4*p))/2, y = x - d |
| Circle and hyperbola x**2 + y**2 = 4, x*y = 1 | eliminate y = 1/x: x**4 - 4*x**2 + 1 = 0, x**2 = 2 +- sqrt(3), x = +-(sqrt(6) +- sqrt(2))/2: four real points |
| Two circles | subtracting the equations gives the radical axis, a line; substitute it into one circle: at most 2 intersection points |
| Line and conic | substitute the linear equation into the conic: a quadratic with at most 2 solutions |
| Two conics (pencil method) | det(A + lambda*B) = 0 is a cubic in lambda; a degenerate conic in the pencil splits into two lines, each meeting the other conic in at most 2 points: at most 4 intersections in total |
| Ellipse and parabola, general position | eliminate one variable via the resultant: a quartic in the other variable, at most 4 real intersection points |
| Homogeneous system a_1*x**2 + b_1*x*y + c_1*y**2 = d_1, a_2*x**2 + b_2*x*y + c_2*y**2 = d_2 | divide to get d_2*(a_1*t**2 + b_1*t + c_1) = d_1*(a_2*t**2 + b_2*t + c_2) for t = x/y, then back-substitute |
| Substitution y = m*x for symmetric/homogeneous forms | reduces two equations in x, y to one equation in m and one scaling equation |
| Linear in one variable (solve and substitute) | if one equation is linear in y, y = g(x), substitute into the other to obtain a single equation in x |
| Exponential-polynomial system x + y = 3, 2**x*2**y = 8 | 2**(x + y) = 8 is the same equation as x + y = 3: a one-parameter family (x, 3 - x); check dependence before counting solutions |
| Exponential system 2**x + 2**y = 6, x + y = 3 | with u = 2**x: u + 8/u = 6, u**2 - 6*u + 8 = 0, u = 2 or 4, so (x, y) = (1, 2) or (2, 1) |
| Logarithmic system log(x) + log(y) = 2, x - y = 15 (base 10) | x*y = 100, x - y = 15: y = (-15 + sqrt(225 + 400))/2 = 5, x = 20 |
| Trigonometric system sin(x) + sin(y) = 1, x + y = pi/2 | sin(x) + cos(x) = 1, so x = 0 or pi/2 (mod 2*pi), (x, y) = (0, pi/2) or (pi/2, 0) |
| Newton for a 2 x 2 system F(x, y) = (x**2 + y**2 - 4, x*y - 1) | J = [[2*x, 2*y], [y, x]], det J = 2*(x**2 - y**2); from (2, 0.5): (x, y) -> (x, y) - J**(-1)*F converges quadratically to (1.93185, 0.51764) = ((sqrt(6) + sqrt(2))/2, (sqrt(6) - sqrt(2))/2) |
| Newton iteration for a system, Jacobian singularity | det J = 0 (here x = +-y) makes the Newton step undefined; convergence at such a root degrades to linear |
| Nonlinear Gauss-Seidel / Jacobi | solve the i-th equation for x_i holding the others fixed; converges if the iteration map is a contraction (spectral radius of the Jacobian of the map < 1) |
| Fixed-point formulation F(x) = 0 -> x = x - M*F(x) | Picard iteration with a constant preconditioner M ~ J**(-1); contraction when spectral radius of I - M*J < 1 |
| Anderson acceleration | x_(k+1) = sum_(i=0..m) alpha_i*g(x_(k-i)) with alpha minimizing the norm of the combined residual; accelerates fixed-point iterations at the cost of a small least-squares problem (equivalent to a multisecant Broyden method) |
| Polynomial system count (Bezout) | two bivariate polynomials of degrees d and e meet in at most d*e points; a system of n quadrics has at most 2**n solutions |
| Mixed-volume count (BKK) example | the system a_1 + a_2*x*y + a_3*x**2*y = 0, b_1 + b_2*x*y**2 + b_3*x**2 = 0 has exactly 5 solutions in (C minus 0)**2 for generic coefficients (the mixed volume of the two Newton polygons conv{(0,0),(1,1),(2,1)} and conv{(0,0),(1,2),(2,0)}), fewer than the Bezout bound 3*3 = 9 |
| Eigenvalue formulation of polynomial systems | in the quotient ring K[x]/I of a zero-dimensional ideal, multiplication by x_i is a matrix M_i; the simultaneous eigenvalues of (M_1..M_n) are the coordinates of the solutions (Stickelberger) |
| Numerical solution of polynomial systems | homotopy continuation (Bertini, PHCpack, HomotopyContinuation.jl), Groebner bases with eigen-solves (Msolve, Singular, Maple), subdivision with interval arithmetic (Krawczyk) |
| Newton's method for the roots of unity z**n = 1 | z_(k+1) = z_k - (z_k**n - 1)/(n*z_k**(n-1)) = ((n - 1)*z_k + z_k**(1-n))/n; basins of attraction are n sectors with a fractal boundary |
| Newton fractal and cycling | Newton's method for f(x) = x**3 - 2*x + 2 started at 0 has the 2-cycle 0 -> 1 -> 0 (no root is found), showing that local convergence needs a good start |
| Solving f(x, y) = 0, g(x, y) = 0 by continuation in a parameter | differentiate along the path: d(x, y)/dt = -J**(-1)*dF/dt, predictor-corrector with Newton correction |
| Systems from equilibrium conditions | stationary points grad f(x) = 0 are the roots of F = grad f; Newton's method for F is Newton's method for optimization (Hessian = Jacobian) |
| Underdetermined and overdetermined nonlinear systems | solve F(x) = 0 with m < n unknown count by the minimum-norm Gauss-Newton step d = -J^+*F; for m > n minimize norm(F)**2 with Gauss-Newton or Levenberg-Marquardt |

Scalar Root-Finding Methods and Convergence Orders Table:

| method | order, cost and behavior |
|---|---|
| **Methods and orders** | |
| Bisection | linear, error halves per step: e_k <= (b - a)/2**k; always converges for a continuous sign-changing f on a bracket; one evaluation per step; steps n = ceil(log2((b - a)/tol)) |
| Regula falsi (false position) | linear in general because one endpoint stays fixed; guaranteed bracketing |
| Illinois algorithm | superlinear, order 3**(1/3) = 1.442 per evaluation; keeps a bracket |
| Pegasus and Anderson-Bjorck methods | modified false position with orders roughly between 1.6 and 1.7 per evaluation, bracket maintained |
| Ridders' method | order 2 per iteration (two evaluations) so sqrt(2) = 1.414 per evaluation; bracket maintained; uses the exponential-factor correction |
| Secant method | order (1 + sqrt(5))/2 = 1.618 (golden ratio); no bracket guarantee; one evaluation per step |
| Muller's method | order 1.839 (largest real root of t**3 = t**2 + t + 1); three-point parabola; complex arithmetic possible |
| Inverse quadratic interpolation | order 1.839; fits x as a quadratic in y through three points; used inside Brent's method |
| Brent's method | bracketing; superlinear (IQI/secant) typically about 1.6-1.8; worst case no more than about the square of bisection's step count |
| Newton's method | quadratic (order 2) for simple roots; two evaluations (f, f') per step: efficiency index sqrt(2) = 1.414; linear with ratio (m - 1)/m at multiplicity m |
| Steffensen's method | order 2 without derivative, two evaluations per step; efficiency index sqrt(2) |
| Halley's method | order 3 with f, f', f'' per step: efficiency index 3**(1/3) = 1.442 |
| Householder's methods | order d + 1, uses derivatives up to order d |
| Ostrowski's method | order 4 with three evaluations (two f, one f'): efficiency index 4**(1/3) = 1.587; Jarratt's method also order 4 |
| Chebyshev's method | order 3 using f, f', f''; x_(k+1) = x_k - (f/f')*(1 + f*f''/(2*f'**2)) |
| Fixed-point iteration x = g(x) | linear with rate abs(g'(x*)) < 1; order p if the first p - 1 derivatives of g vanish at x* |
| Newton for the reciprocal 1/a | x_(k+1) = x_k*(2 - a*x_k), division-free, quadratic; converges iff 0 < x_0 < 2/a |
| Newton for the square root (Heron/Babylonian) | x_(k+1) = (x_k + a/x_k)/2, quadratic; for x_0 > 0 converges monotonically from above after the first step |
| Newton for the k-th root | x_(k+1) = ((k - 1)*x_k + a/x_k**(k-1))/k, order 2 |
| Newton for the inverse square root | x_(k+1) = x_k*(3 - a*x_k**2)/2, division-free, converges for 0 < x_0 < sqrt(3/a) |
| Halley for the square root | x_(k+1) = x_k*(x_k**2 + 3*a)/(3*x_k**2 + a), cubic convergence |
| Newton for logarithm/exponential inversion | solve e**y = x: y_(k+1) = y_k + 2*(x - e**(y_k))/(x + e**(y_k)) (Halley), cubic |
| Newton for Lambert W | w_(k+1) = w_k - (w_k*e**(w_k) - x)/(e**(w_k)*(w_k + 1)) (with Halley: divide by w + 1 - (w + 2)*(w*e**w - x)/(2*w + 2)); cubic with Halley, start from ln(1 + x) for x > 0 |
| Newton for x**x = a | iterate on ln: g(x) = x*ln(x) - ln(a), x_(k+1) = x_k - (x_k*ln(x_k) - ln a)/(ln(x_k) + 1) |
| Newton on the Kepler equation M = E - e*sin(E) | E_(k+1) = E_k - (E_k - e*sin(E_k) - M)/(1 - e*cos(E_k)); converges quadratically from E_0 = M + e*sin(M) for 0 <= e < 1 |
| Continued fraction/Padé start for Newton | rational approximants of f^(-1) provide starting guesses within the Newton convergence basin |
| **Error analysis, stopping and conditioning** | |
| Error constant of Newton | lim e_(k+1)/e_k**2 = f''(x*)/(2*f'(x*)); for f(x) = x**2 - 2 at x* = sqrt(2) this is 1/(2*sqrt(2)) = 0.3536 |
| Error constant of Halley | lim e_(k+1)/e_k**3 = -((f''/(2*f'))**2 - f'''/(6*f')) (e_k = x_k - x*), cubic convergence |
| Newton iteration count for a to d digits | about log2(d) iterations once within the quadratic basin (digits double each step) |
| Digits of precision from the order p | the number of correct digits multiplies by p each step asymptotically (p = 2: doubling, p = 3: tripling, p = 1.618: factor 1.618) |
| Bisection versus Newton cost | 53 bisection steps for double precision from a unit bracket versus 5-6 Newton steps from a good start |
| Stopping tolerance in floating point | do not demand abs(x_(k+1) - x_k) below about eps*abs(x_k); for a root of multiplicity m the limiting accuracy is eps**(1/m) |
| Residual versus error | abs(x_k - x*) <= abs(f(x_k))/min over the bracket of abs(f') (mean value theorem); small residual with small slope does not guarantee a small error |
| Wilkinson-type ill-conditioning of roots | the root of a polynomial near a cluster of roots has a huge condition number (see the Wilkinson polynomial rows); use the Chebyshev basis, the barycentric form, or higher precision |
| Finding all real roots of a function on an interval | subdivide, bracket sign changes, apply Brent; certify with interval Newton or Chebyshev proxy (colleague matrix) methods (chebfun roots) |
| Colleague-matrix method | expand f in Chebyshev polynomials of the first kind and compute the roots as eigenvalues of the colleague matrix (the Chebyshev analogue of the companion matrix); O(n**3) and stable on [-1, 1] |
| Derivative-free minimization as root finding for noisy functions | golden-section search on abs(f) or stochastic approximation (Robbins-Monro): x_(k+1) = x_k - a_k*f_noisy(x_k) with sum a_k = inf, sum a_k**2 < inf |
| Number of Newton steps to isolate roots (Smale's 17th problem context) | approximate zeros exist after O(n**c) steps on average for random polynomials (Shub-Smale, Smale) |
| Newton's method for multiple roots, example f(x) = (x - 1)**2 | the iteration x_(k+1) = x_k - (x_k - 1)/2 halves the error each step (linear, ratio 1/2); with m = 2 the modified step x_k - 2*f/f' lands on the root exactly |
| Cycling and divergence | Newton for f(x) = x**(1/3) diverges for every x_0 != 0 since x_(k+1) = -2*x_k; Newton for arctan(x) diverges if abs(x_0) exceeds about 1.3917 |

==================== DIOPHANTINE & NUMBER-THEORETIC EQUATIONS, CONGRUENCES, PELL EQUATIONS, QUADRATIC RESIDUES, DISCRETE LOGARITHMS & FUNCTIONAL EQUATIONS ====================

Linear Diophantine Equation: a*x + b*y = c has integer solutions iff gcd(a, b) divides c; if (x_0, y_0) is one solution then all solutions are x = x_0 + (b/g)*t, y = y_0 - (a/g)*t with g = gcd(a, b), t in Z; (x_0, y_0) comes from the extended Euclidean algorithm
Bezout's Identity: for integers a, b not both zero there are integers x, y with a*x + b*y = gcd(a, b); extended Euclid computes them in O(log(min(a, b))) steps
Frobenius (Coin) Problem: for coprime a, b the largest integer not of the form a*x + b*y with x, y >= 0 is a*b - a - b (Sylvester), and exactly (a - 1)*(b - 1)/2 positive integers are not representable; for three or more coins no closed formula exists in general
Linear Congruence: a*x = b (mod m) is solvable iff g = gcd(a, m) divides b, and then has exactly g solutions modulo m, namely x = x_0 + (m/g)*t (t = 0..g-1) with x_0 = (b/g)*(a/g)**(-1) mod (m/g)
Chinese Remainder Theorem: for pairwise coprime moduli m_i the system x = a_i (mod m_i) has a unique solution mod M = m_1*...*m_k, namely x = sum a_i*M_i*(M_i**(-1) mod m_i), M_i = M/m_i; for non-coprime moduli it is solvable iff a_i = a_j (mod gcd(m_i, m_j))
Hensel's Lemma: if f(a) = 0 (mod p) and f'(a) != 0 (mod p) then there is a unique lift to a root mod p**k for every k, computed by a_(j+1) = a_j - f(a_j)/f'(a_j) mod p**(j+1) (Newton's iteration in Z_p)
Euler's Criterion & Legendre Symbol: for an odd prime p and p not dividing a, (a/p) = a**((p-1)/2) mod p equals +1 if a is a quadratic residue mod p and -1 otherwise; x**2 = a (mod p) has 1 + (a/p) solutions
Quadratic Reciprocity: for distinct odd primes p, q: (p/q)*(q/p) = (-1)**((p-1)/2*(q-1)/2); supplements (-1/p) = (-1)**((p-1)/2) and (2/p) = (-1)**((p**2-1)/8); the Jacobi and Kronecker symbols extend these to composite and even moduli
Tonelli-Shanks Algorithm: computes x with x**2 = a (mod p) for a quadratic residue a and an odd prime p, in O(log**2 p) time (deterministic given a non-residue); if p = 3 (mod 4) simply x = a**((p+1)/4); Cipolla's algorithm is an alternative
Primitive Roots: the multiplicative group (Z/nZ)* is cyclic iff n = 1, 2, 4, p**k or 2*p**k (p odd prime), with phi(phi(n)) generators; g is a primitive root mod a prime p iff g**((p-1)/q) != 1 (mod p) for every prime q dividing p - 1
Discrete Logarithm Algorithms: baby-step giant-step finds x with g**x = h in a group of order n in O(sqrt(n)) time and space; Pohlig-Hellman reduces to prime-power order subgroups in O(sum e_i*(log n + sqrt(p_i))); Pollard rho uses O(sqrt(n)) time and O(1) space; index calculus is subexponential in Z/pZ*
Pell's Equation: x**2 - D*y**2 = 1 (D positive non-square) has infinitely many integer solutions, all of the form (x_k, y_k) with x_k + y_k*sqrt(D) = (x_1 + y_1*sqrt(D))**k; (x_1, y_1) is the fundamental solution, found from the continued fraction of sqrt(D): the convergent p_(l-1)/q_(l-1) at the end of the first period l (if l is even), or at the end of the second period (if l is odd)
Generalized Pell Equation: x**2 - D*y**2 = N has finitely many solution classes, found by the Lagrange-Matthews-Mollin (LMM) algorithm or by continued fractions; every primitive solution with abs(N) < sqrt(D) has x/y equal to a convergent of sqrt(D); x**2 - D*y**2 = -1 is solvable only when the period of sqrt(D) is odd
Pythagorean Triples: all primitive solutions of a**2 + b**2 = c**2 with b even are a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 with m > n > 0, gcd(m, n) = 1 and m - n odd; the full set is d times a primitive triple
Sums of Two Squares: n is a sum of two integer squares iff every prime p = 3 (mod 4) occurs to an even power in n; the number of representations is r_2(n) = 4*(d_1(n) - d_3(n)); a prime p = a**2 + b**2 iff p = 2 or p = 1 (mod 4), uniquely
Lagrange's Four-Square Theorem: every nonnegative integer is a sum of four integer squares; Jacobi: r_4(n) = 8*(sum of divisors d of n with 4 not dividing d); Legendre: n is a sum of three squares iff n is not of the form 4**a*(8*b + 7)
Fermat's Last Theorem Cases: x**n + y**n = z**n has no solution in positive integers for n >= 3 (Wiles, 1995); the cases n = 4 (Fermat, infinite descent) and n = 3 (Euler) are elementary; x**4 + y**4 = z**2 has no solution in positive integers
Catalan-Mihailescu Theorem: the only solution of x**a - y**b = 1 in integers x, y > 0 and a, b > 1 is 3**2 - 2**3 = 1
Thue, Siegel and Mordell: a Thue equation F(x, y) = m with F irreducible of degree at least 3 has finitely many integer solutions; y**2 = x**3 + k has finitely many integer solutions for each k != 0 (Mordell; Baker gives effective bounds); an elliptic curve has finitely many integral points (Siegel)
Egyptian Fractions: every positive rational is a finite sum of distinct unit fractions; the greedy (Fibonacci-Sylvester) algorithm takes the largest unit fraction below the remainder and terminates; the Erdos-Straus conjecture asks whether 4/n = 1/x + 1/y + 1/z is always solvable in positive integers
Hilbert's Tenth Problem: there is no algorithm deciding whether a Diophantine equation has an integer solution (Matiyasevich-Davis-Putnam-Robinson, 1970); the problem over Q is open, over C and R it is decidable
Hasse Principle and Local Solvability: a quadratic form equation has a rational solution iff it has real and p-adic solutions for all p (Hasse-Minkowski); the principle fails for cubic curves (Selmer's 3*x**3 + 4*y**3 + 5*z**3 = 0)
Wilson's Theorem & Fermat-Euler: (p - 1)! = -1 (mod p) iff p is prime; a**(p-1) = 1 (mod p) for p not dividing a; a**phi(n) = 1 (mod n) for gcd(a, n) = 1
Lagrange's Theorem on Polynomial Congruences: a nonzero polynomial of degree d over F_p has at most d roots modulo a prime p; modulo composite m the number of roots is multiplicative over prime-power factors (CRT)
Hull-Dobell Theorem (Linear Congruential Generator): x_(n+1) = a*x_n + c (mod m) has full period m iff gcd(c, m) = 1, a - 1 is divisible by every prime factor of m, and a - 1 is divisible by 4 whenever m is divisible by 4
Cauchy Functional Equation: f(x + y) = f(x) + f(y) on the reals has the solutions f(x) = c*x if f is continuous at a point, monotone, or measurable or bounded on an interval; without regularity there are wild solutions from a Hamel basis (graph dense in the plane)
Related Cauchy Equations: f(x + y) = f(x)*f(y) gives f = e**(c*x) (or f = 0) under regularity; f(x*y) = f(x) + f(y) gives f = c*ln(x); f(x*y) = f(x)*f(y) gives f = x**c (or sgn/abs variants, or 0, 1) for x > 0
Jensen's Functional Equation: f((x + y)/2) = (f(x) + f(y))/2 has the solutions f(x) = a*x + b under regularity (affine); convex-and-midpoint-affine implies affine
d'Alembert's Functional Equation: f(x + y) + f(x - y) = 2*f(x)*f(y) has the continuous solutions f = 0, f = 1, f = cos(c*x) and f = cosh(c*x); the sine addition law g(x + y) = g(x)*f(y) + g(y)*f(x) gives g = sin(c*x), sinh(c*x), x or 0 paired with the corresponding f
Gamma Functional Equation: f(x + 1) = x*f(x) with f(1) = 1 and log-convexity on (0, inf) has the unique solution Gamma(x) (Bohr-Mollerup); without convexity other solutions exist (multiply by any period-1 function)
Schroder, Abel and Boettcher Equations: for an analytic map f with f(0) = 0, f'(0) = s, 0 < abs(s) < 1, Schroder's equation psi(f(x)) = s*psi(x) has an analytic solution (Koenigs); Abel's equation alpha(f(x)) = alpha(x) + 1 linearizes iteration; Boettcher's phi(f(x)) = phi(x)**d handles superattracting points f(x) = x**d + ...; they give fractional iterates f^t(x) = psi**(-1)(s**t*psi(x))
Iterative Roots: f(f(x)) = g(x) asks for a functional square root; e.g. f(f(x)) = x + 1 has the solution f(x) = x + 1/2 (and many others), while f(f(x)) = -x has f(x) = i*x over C but no continuous real solution (a continuous f would be injective, hence monotone, so f(f(x)) would be increasing)

Linear Diophantine Equations & Congruences Table:

| equation | solution |
|---|---|
| **Linear Diophantine equations** | |
| a*x + b*y = c, gcd(a, b) = 1 | x = x_0 + b*t, y = y_0 - a*t for all t in Z, with a*x_0 + b*y_0 = c from the extended Euclidean algorithm |
| 3*x + 5*y = 1 | (x, y) = (2, -1) + t*(5, -3), t in Z |
| 12*x + 18*y = 7 | no integer solution (gcd 6 does not divide 7) |
| 12*x + 18*y = 30 | divide by 6: 2*x + 3*y = 5, (x, y) = (1, 1) + t*(3, -2) |
| 17*x + 31*y = 1 | (x, y) = (11, -6) + t*(31, -17) (extended Euclid: 31 = 1*17 + 14, 17 = 1*14 + 3, 14 = 4*3 + 2, 3 = 1*2 + 1, back-substitute) |
| a*x + b*y = c with general (x_0, y_0) | if g = gcd(a, b) divides c: x = x_0 + (b/g)*t, y = y_0 - (a/g)*t; the number of solutions with x, y >= 0 is floor or floor + 1 of c/lcm(a, b) |
| Positive solutions of a*x + b*y = c | x >= 1, y >= 1 requires c >= a + b; the count is about c/(a*b) for coprime a, b |
| a*x + b*y + c*z = d | solvable iff gcd(a, b, c) divides d; reduce to two variables: set g = gcd(a, b), solve (a/g)*x + (b/g)*y = t, then g*t + c*z = d |
| Number of nonnegative solutions of x + 2*y + 5*z = n | coefficient of q**n in 1/((1 - q)*(1 - q**2)*(1 - q**5)) (a restricted partition count) |
| Systems of linear Diophantine equations A*x = b over Z | solvable iff the Smith normal form invariants d_i divide the transformed right-hand side; the general solution is x_p + (integer kernel basis)*t (Hermite/Smith normal form) |
| Linear equation in many variables a_1*x_1 + ... + a_n*x_n = c | solvable iff gcd(a_1..a_n) divides c, solved by repeated extended Euclid or LLL-based integer relation algorithms |
| Coin problem for two coins | g(a, b) = a*b - a - b for coprime a, b, e.g. g(3, 5) = 7, g(6, 35) = 199 |
| Frobenius number for three coins (6, 9, 20) | 43 (the largest number of McNuggets that cannot be bought) |
| **Frobenius numbers and unit-fraction decompositions** | |
| Frobenius number g(3, 5) | 3*5 - 3 - 5 = 7 (largest integer not of the form 3*x + 5*y with x, y >= 0) |
| Frobenius number g(4, 7) | 4*7 - 4 - 7 = 17 (largest integer not of the form 4*x + 7*y with x, y >= 0) |
| Frobenius number g(5, 8) | 5*8 - 5 - 8 = 27 (largest integer not of the form 5*x + 8*y with x, y >= 0) |
| Frobenius number g(7, 11) | 7*11 - 7 - 11 = 59 (largest integer not of the form 7*x + 11*y with x, y >= 0) |
| Frobenius number g(6, 35) | 6*35 - 6 - 35 = 169 (largest integer not of the form 6*x + 35*y with x, y >= 0) |
| Frobenius number g(6, 9, 20) | 43 (largest non-representable total, brute-force verified) |
| Frobenius number g(3, 5, 7) | 4 (largest non-representable total, brute-force verified) |
| Frobenius number g(4, 6, 9) | 11 (largest non-representable total, brute-force verified) |
| Frobenius number g(5, 7, 9) | 13 (largest non-representable total, brute-force verified) |
| 2/5 (greedy Egyptian fraction) | 1/3 + 1/15 |
| 2/7 (greedy Egyptian fraction) | 1/4 + 1/28 |
| 2/9 (greedy Egyptian fraction) | 1/5 + 1/45 |
| 2/11 (greedy Egyptian fraction) | 1/6 + 1/66 |
| 2/13 (greedy Egyptian fraction) | 1/7 + 1/91 |
| 2/15 (greedy Egyptian fraction) | 1/8 + 1/120 |
| 2/17 (greedy Egyptian fraction) | 1/9 + 1/153 |
| 2/19 (greedy Egyptian fraction) | 1/10 + 1/190 |
| 2/23 (greedy Egyptian fraction) | 1/12 + 1/276 |
| 4/13 (greedy Egyptian fraction) | 1/4 + 1/18 + 1/468 |
| 5/121 (greedy Egyptian fraction) | 1/25 + 1/757 + 1/763309 + 1/873960180913 + 1/1527612795642093418846225 |
| 3/7 (greedy Egyptian fraction) | 1/3 + 1/11 + 1/231 |
| 5/6 (greedy Egyptian fraction) | 1/2 + 1/3 |
| 6/7 (greedy Egyptian fraction) | 1/2 + 1/3 + 1/42 |
| **Linear congruences a*x = b (mod m)** | |
| 3*x = 2 (mod 7) | 1 solution(s): x = 3 (mod 7) |
| 6*x = 4 (mod 10) | 2 solution(s): x = 4, 9 (mod 10) |
| 6*x = 3 (mod 9) | 3 solution(s): x = 2, 5, 8 (mod 9) |
| 14*x = 30 (mod 100) | 2 solution(s): x = 45, 95 (mod 100) |
| 17*x = 1 (mod 3120) | 1 solution(s): x = 2753 (mod 3120) |
| 5*x = 7 (mod 12) | 1 solution(s): x = 11 (mod 12) |
| 4*x = 6 (mod 10) | 2 solution(s): x = 4, 9 (mod 10) |
| 12*x = 8 (mod 20) | 4 solution(s): x = 4, 9, 14, 19 (mod 20) |
| **Chinese remainder theorem examples** | |
| x = 2 mod 3, 3 mod 5, 2 mod 7 (simultaneous) | x = 23 (mod 105) (Chinese remainder theorem) |
| x = 1 mod 5, 2 mod 7, 3 mod 11 (simultaneous) | x = 366 (mod 385) (Chinese remainder theorem) |
| x = 3 mod 7, 4 mod 9 (simultaneous) | x = 31 (mod 63) (Chinese remainder theorem) |
| x = 0 mod 4, 3 mod 9, 4 mod 5 (simultaneous) | x = 84 (mod 180) (Chinese remainder theorem) |
| x = 10 mod 11, 4 mod 13 (simultaneous) | x = 43 (mod 143) (Chinese remainder theorem) |
| x = 1 mod 8, 5 mod 15 (simultaneous) | x = 65 (mod 120) (Chinese remainder theorem) |
| Garner's algorithm (mixed radix CRT) | x = v_1 + v_2*m_1 + v_3*m_1*m_2 + ... with v_i computed by modular inverses; avoids big-number intermediates |
| Non-coprime CRT x = 2 (mod 6), x = 5 (mod 9) | no solution since 2 != 5 (mod gcd(6, 9) = 3); x = 2 (mod 6), x = 8 (mod 9) has the solution x = 8 (mod 18) |
| Hensel lifting example x**2 = 2 (mod 7) | roots 3, 4 mod 7 lift to 10, 39 mod 49 and then to 108, 235 mod 343 (x**2 = 2 mod 7**k has exactly two solutions for every k) |
| Modular inverse a**(-1) mod m | exists iff gcd(a, m) = 1; computed by extended Euclid, or a**(phi(m) - 1) mod m (Euler), or a**(p - 2) mod p (Fermat) for prime p; e.g. 3**(-1) = 5 mod 7, 7**(-1) = 13 mod 30 |
| Powers modulo m | binary exponentiation computes a**e mod m in O(log e) multiplications; period of a**k mod m divides lambda(m) (Carmichael function) |
| Wilson's theorem examples | 4! = 24 = -1 (mod 5), 6! = 720 = -1 (mod 7); 5! = 120 = 0 (mod 6) so 6 is not prime |
| Fermat's little theorem examples | 2**6 = 64 = 1 (mod 7); 3**10 = 59049 = 1 (mod 11); 2**340 = 1 (mod 341) although 341 = 11*31 is composite (a Fermat pseudoprime) |
| Euler's theorem examples | phi(10) = 4: 3**4 = 81 = 1 (mod 10); phi(12) = 4: 5**4 = 625 = 1 (mod 12) |
| Carmichael function | lambda(n) = lcm of lambda(p**k): lambda(2**k) = 2**(k-2) for k >= 3, lambda(p**k) = p**(k-1)*(p - 1) for odd p; a**lambda(n) = 1 (mod n) for gcd(a, n) = 1; lambda(561) = 80 |
| Quadratic congruence a*x**2 + b*x + c = 0 (mod p), p odd, p not dividing a | x = (-b +- s)*(2*a)**(-1) (mod p) where s**2 = b**2 - 4*a*c (mod p); solvable iff the discriminant is a residue or zero; e.g. 2*x**2 + 3*x + 1 = 0 (mod 7): discriminant 1, x = 3 or 6 |

Quadratic Residues, Primitive Roots & Discrete Logarithm Table:

| equation or symbol | solution |
|---|---|
| **Quadratic congruences and Legendre/Jacobi symbols** | |
| Quadratic residues modulo 7 | 1, 2, 4 (3 residues; the other 3 nonzero classes are non-residues; Legendre symbol +1 exactly on this list) |
| Quadratic residues modulo 11 | 1, 3, 4, 5, 9 (5 residues; the other 5 nonzero classes are non-residues; Legendre symbol +1 exactly on this list) |
| Quadratic residues modulo 13 | 1, 3, 4, 9, 10, 12 (6 residues; the other 6 nonzero classes are non-residues; Legendre symbol +1 exactly on this list) |
| Quadratic residues modulo 17 | 1, 2, 4, 8, 9, 13, 15, 16 (8 residues; the other 8 nonzero classes are non-residues; Legendre symbol +1 exactly on this list) |
| Quadratic residues modulo 19 | 1, 4, 5, 6, 7, 9, 11, 16, 17 (9 residues; the other 9 nonzero classes are non-residues; Legendre symbol +1 exactly on this list) |
| Quadratic residues modulo 23 | 1, 2, 3, 4, 6, 8, 9, 12, 13, 16, 18 (11 residues; the other 11 nonzero classes are non-residues; Legendre symbol +1 exactly on this list) |
| Quadratic residues modulo 29 | 1, 4, 5, 6, 7, 9, 13, 16, 20, 22, 23, 24, 25, 28 (14 residues; the other 14 nonzero classes are non-residues; Legendre symbol +1 exactly on this list) |
| Quadratic residues modulo 31 | 1, 2, 4, 5, 7, 8, 9, 10, 14, 16, 18, 19, 20, 25, 28 (15 residues; the other 15 nonzero classes are non-residues; Legendre symbol +1 exactly on this list) |
| x**2 = 2 (mod 7) | x = 3, 4 (mod 7) (Tonelli-Shanks; 2 is a quadratic residue) |
| x**2 = 2 (mod 17) | x = 6, 11 (mod 17) (Tonelli-Shanks; 2 is a quadratic residue) |
| x**2 = 10 (mod 13) | x = 6, 7 (mod 13) (Tonelli-Shanks; 10 is a quadratic residue) |
| x**2 = 5 (mod 11) | x = 4, 7 (mod 11) (Tonelli-Shanks; 5 is a quadratic residue) |
| x**2 = 3 (mod 13) | x = 4, 9 (mod 13) (Tonelli-Shanks; 3 is a quadratic residue) |
| x**2 = 13 (mod 17) | x = 8, 9 (mod 17) (Tonelli-Shanks; 13 is a quadratic residue) |
| x**2 = 8 (mod 41) | x = 7, 34 (mod 41) (Tonelli-Shanks; 8 is a quadratic residue) |
| x**2 = 6 (mod 19) | x = 5, 14 (mod 19) (Tonelli-Shanks; 6 is a quadratic residue) |
| x**2 = 15 (mod 23) | no solution (15 is a quadratic non-residue, Legendre symbol -1) |
| x**2 = 7 (mod 29) | x = 6, 23 (mod 29) (Tonelli-Shanks; 7 is a quadratic residue) |
| x**2 = 5 (mod 31) | x = 6, 25 (mod 31) (Tonelli-Shanks; 5 is a quadratic residue) |
| Jacobi symbol (2/15) | 1 = prod of Legendre symbols over the prime factors 3*5; but 2 is not a square mod 15 (Jacobi symbol +1 does not imply a quadratic residue) |
| Jacobi symbol (7/15) | -1 = prod of Legendre symbols over the prime factors 3*5; hence 7 is a non-residue mod 15 |
| Jacobi symbol (5/21) | 1 = prod of Legendre symbols over the prime factors 3*7; but 5 is not a square mod 21 (Jacobi symbol +1 does not imply a quadratic residue) |
| Jacobi symbol (8/15) | 1 = prod of Legendre symbols over the prime factors 3*5; but 8 is not a square mod 15 (Jacobi symbol +1 does not imply a quadratic residue) |
| Jacobi symbol (3/35) | 1 = prod of Legendre symbols over the prime factors 5*7; but 3 is not a square mod 35 (Jacobi symbol +1 does not imply a quadratic residue) |
| Jacobi symbol (10/21) | -1 = prod of Legendre symbols over the prime factors 3*7; hence 10 is a non-residue mod 21 |
| Jacobi symbol (11/35) | 1 = prod of Legendre symbols over the prime factors 5*7; 11 is a square mod 35 |
| Jacobi symbol (2/45) | -1 = prod of Legendre symbols over the prime factors 3*3*5; hence 2 is a non-residue mod 45 |
| Jacobi symbol (14/39) | -1 = prod of Legendre symbols over the prime factors 3*13; hence 14 is a non-residue mod 39 |
| x**2 = -1 (mod p), p odd prime | solvable iff p = 1 (mod 4); solutions x = +-((p-1)/2)! (Wilson) |
| x**2 = 2 (mod p), p odd prime | solvable iff p = +-1 (mod 8) |
| x**2 = -2 (mod p), p odd prime | solvable iff p = 1 or 3 (mod 8) |
| x**2 = 3 (mod p), p > 3 prime | solvable iff p = +-1 (mod 12) |
| x**2 = -3 (mod p), p > 3 prime | solvable iff p = 1 (mod 3) |
| x**2 = 5 (mod p), p != 5 prime | solvable iff p = +-1 (mod 5) |
| x**2 = a (mod p**k), p odd, p not dividing a | solvable iff a is a residue mod p, then exactly 2 solutions (Hensel) |
| x**2 = a (mod 2**k) | for k = 1: 1 solution; k = 2: solvable iff a = 1 (mod 4); k >= 3: solvable (a odd) iff a = 1 (mod 8), and then exactly 4 solutions |
| x**2 = 1 (mod 2**k) | k = 1: x = 1; k = 2: x = 1, 3; k >= 3: x = +-1, 2**(k-1) +- 1 (four solutions) |
| Number of solutions of x**2 = a (mod n), gcd(a, n) = 1 | multiplicative over prime-power factors of n (Chinese remainder theorem) |
| Legendre symbol multiplicativity | (a*b/p) = (a/p)*(b/p); (a**2/p) = 1 for p not dividing a; (a/p) depends only on a mod p |
| Quadratic reciprocity example (3/7) | (3/7) = -(7/3) = -(1/3) = -1 since both primes are 3 mod 4; so 3 is a non-residue mod 7 (the residues mod 7 are 1, 2, 4) |
| Quadratic reciprocity example (5/13) | (5/13) = (13/5) = (3/5) = -1 (13 = 1 mod 4); 5 is not a residue mod 13 |
| Jacobi symbol algorithm | (a/n) via reduction a mod n, pull out factors of 2 with (2/n) = (-1)**((n**2 - 1)/8), then reciprocity (a/n)*(n/a) = (-1)**((a-1)/2*(n-1)/2) for odd coprime a, n; O(log**2 n) like the Euclidean algorithm |
| Kronecker symbol | extends the Jacobi symbol to all integers n with (a/2) = 0 for even a, +1 for a = +-1 (mod 8), -1 for a = +-3 (mod 8); (a/-1) = sgn(a) |
| Euler pseudoprime test (Solovay-Strassen) | n passes base a if (a/n) = a**((n-1)/2) (mod n) (Jacobi symbol); a composite n fails for at least half of the bases |
| Cipolla's algorithm for sqrt(a) mod p | find t with t**2 - a a non-residue, then x = (t + sqrt(t**2 - a))**((p+1)/2) in F_(p**2) is in F_p and x**2 = a |
| Square root mod p = 3 (mod 4) | x = a**((p+1)/4) mod p; e.g. sqrt(2) mod 7 = 2**2 = 4 (4**2 = 16 = 2 mod 7) |
| Square root mod p = 5 (mod 8) (Atkin) | for a quadratic residue a: v = (2*a)**((p-5)/8), i = 2*a*v**2 (a square root of -1), x = a*v*(i - 1) mod p; e.g. p = 13, a = 10 gives x = 7 (7**2 = 49 = 10 mod 13; the other root is 6) |
| Sum of two squares via Cornacchia's algorithm | solve x**2 + d*y**2 = m by reducing sqrt(-d) mod m with Euclid; for d = 1 and prime p = 1 (mod 4) it yields p = a**2 + b**2 |
| **Primitive roots and discrete logarithms** | |
| Smallest primitive root modulo 3 | 2 (phi(3) = 2 = number of generators of the cyclic group (Z/3Z)* is phi(2) = 1) |
| Smallest primitive root modulo 5 | 2 (phi(5) = 4 = number of generators of the cyclic group (Z/5Z)* is phi(4) = 2) |
| Smallest primitive root modulo 7 | 3 (phi(7) = 6 = number of generators of the cyclic group (Z/7Z)* is phi(6) = 2) |
| Smallest primitive root modulo 11 | 2 (phi(11) = 10 = number of generators of the cyclic group (Z/11Z)* is phi(10) = 4) |
| Smallest primitive root modulo 13 | 2 (phi(13) = 12 = number of generators of the cyclic group (Z/13Z)* is phi(12) = 4) |
| Smallest primitive root modulo 17 | 3 (phi(17) = 16 = number of generators of the cyclic group (Z/17Z)* is phi(16) = 8) |
| Smallest primitive root modulo 19 | 2 (phi(19) = 18 = number of generators of the cyclic group (Z/19Z)* is phi(18) = 6) |
| Smallest primitive root modulo 23 | 5 (phi(23) = 22 = number of generators of the cyclic group (Z/23Z)* is phi(22) = 10) |
| Smallest primitive root modulo 29 | 2 (phi(29) = 28 = number of generators of the cyclic group (Z/29Z)* is phi(28) = 12) |
| Smallest primitive root modulo 31 | 3 (phi(31) = 30 = number of generators of the cyclic group (Z/31Z)* is phi(30) = 8) |
| Smallest primitive root modulo 37 | 2 (phi(37) = 36 = number of generators of the cyclic group (Z/37Z)* is phi(36) = 12) |
| Smallest primitive root modulo 41 | 6 (phi(41) = 40 = number of generators of the cyclic group (Z/41Z)* is phi(40) = 16) |
| Smallest primitive root modulo 43 | 3 (phi(43) = 42 = number of generators of the cyclic group (Z/43Z)* is phi(42) = 12) |
| Smallest primitive root modulo 47 | 5 (phi(47) = 46 = number of generators of the cyclic group (Z/47Z)* is phi(46) = 22) |
| Smallest primitive root modulo 53 | 2 (phi(53) = 52 = number of generators of the cyclic group (Z/53Z)* is phi(52) = 24) |
| Smallest primitive root modulo 59 | 2 (phi(59) = 58 = number of generators of the cyclic group (Z/59Z)* is phi(58) = 28) |
| 3**x = 13 (mod 17) | x = 4 (mod 16) (order of 3 is 16) |
| 2**x = 9 (mod 11) | x = 6 (mod 10) (order of 2 is 10) |
| 2**x = 5 (mod 13) | x = 9 (mod 12) (order of 2 is 12) |
| 5**x = 8 (mod 23) | x = 6 (mod 22) (order of 5 is 22) |
| 3**x = 2 (mod 7) | x = 2 (mod 6) (order of 3 is 6) |
| 7**x = 3 (mod 17) | x = 3 (mod 16) (order of 7 is 16) |
| 2**x = 3 (mod 19) | x = 13 (mod 18) (order of 2 is 18) |
| 3**x = 5 (mod 29) | x = 10 (mod 28) (order of 3 is 28) |
| Primitive roots exist modulo | n = 1, 2, 4, p**k, 2*p**k (p odd prime); not for 8, 12, 15, 21 (the group is not cyclic) |
| Number of primitive roots modulo a prime | phi(p - 1); mod 7: 2 (3 and 5), mod 11: 4 (2, 6, 7, 8), mod 13: 4 (2, 6, 7, 11) |
| Order of an element | ord_m(a) divides phi(m) (and lambda(m)); ord_p(a**k) = ord_p(a)/gcd(ord_p(a), k); ord_7(2) = 3, ord_7(3) = 6, ord_13(5) = 4 |
| Artin's conjecture | every integer a not equal to -1 and not a perfect square is a primitive root for infinitely many primes (proved under GRH; density about 0.3739558 for a = 2) |
| Index (discrete log) arithmetic | with primitive root g, ind_g(a*b) = ind_g(a) + ind_g(b) (mod p - 1), so a*x = b becomes ind(x) = ind(b) - ind(a); x**k = a iff gcd(k, p-1) divides ind(a) |
| Discrete logarithm hardness | no polynomial-time classical algorithm is known in Z/pZ* (index calculus is L_p[1/3, c] with the number field sieve); elliptic-curve discrete logs have only generic O(sqrt(n)) attacks |
| Baby-step giant-step | write x = i*m + j with m = ceil(sqrt(n)): store g**j (baby steps), then test h*(g**(-m))**i (giant steps) for a match; O(sqrt(n)) time and memory |
| Pohlig-Hellman | if n = prod p_i**(e_i) is the group order, solve x mod p_i**(e_i) in the order-p_i**(e_i) subgroups and combine by CRT; efficient when all p_i are small |
| Pollard rho for discrete logs | random walk with collisions a_i*g + b_i*h gives x = (a_i - a_j)*(b_j - b_i)**(-1) (mod n); O(sqrt(n)) time, O(1) memory |
| Diffie-Hellman and ElGamal as equations | shared secret g**(a*b) (mod p) from g**a and g**b; breaking it is the computational Diffie-Hellman problem, no easier than discrete log in practice |

Special Diophantine Equations Table:

| equation | solutions and theorems |
|---|---|
| **Pell and generalized Pell equations** | |
| x**2 - 2*y**2 = 1 | fundamental solution (x, y) = (3, 2); sqrt(2) has continued-fraction period 1 |
| x**2 - 3*y**2 = 1 | fundamental solution (x, y) = (2, 1); sqrt(3) has continued-fraction period 2 |
| x**2 - 5*y**2 = 1 | fundamental solution (x, y) = (9, 4); sqrt(5) has continued-fraction period 1 |
| x**2 - 6*y**2 = 1 | fundamental solution (x, y) = (5, 2); sqrt(6) has continued-fraction period 2 |
| x**2 - 7*y**2 = 1 | fundamental solution (x, y) = (8, 3); sqrt(7) has continued-fraction period 4 |
| x**2 - 8*y**2 = 1 | fundamental solution (x, y) = (3, 1); sqrt(8) has continued-fraction period 2 |
| x**2 - 10*y**2 = 1 | fundamental solution (x, y) = (19, 6); sqrt(10) has continued-fraction period 1 |
| x**2 - 11*y**2 = 1 | fundamental solution (x, y) = (10, 3); sqrt(11) has continued-fraction period 2 |
| x**2 - 12*y**2 = 1 | fundamental solution (x, y) = (7, 2); sqrt(12) has continued-fraction period 2 |
| x**2 - 13*y**2 = 1 | fundamental solution (x, y) = (649, 180); sqrt(13) has continued-fraction period 5 |
| x**2 - 14*y**2 = 1 | fundamental solution (x, y) = (15, 4); sqrt(14) has continued-fraction period 4 |
| x**2 - 15*y**2 = 1 | fundamental solution (x, y) = (4, 1); sqrt(15) has continued-fraction period 2 |
| x**2 - 17*y**2 = 1 | fundamental solution (x, y) = (33, 8); sqrt(17) has continued-fraction period 1 |
| x**2 - 18*y**2 = 1 | fundamental solution (x, y) = (17, 4); sqrt(18) has continued-fraction period 2 |
| x**2 - 19*y**2 = 1 | fundamental solution (x, y) = (170, 39); sqrt(19) has continued-fraction period 6 |
| x**2 - 20*y**2 = 1 | fundamental solution (x, y) = (9, 2); sqrt(20) has continued-fraction period 2 |
| x**2 - 21*y**2 = 1 | fundamental solution (x, y) = (55, 12); sqrt(21) has continued-fraction period 6 |
| x**2 - 22*y**2 = 1 | fundamental solution (x, y) = (197, 42); sqrt(22) has continued-fraction period 6 |
| x**2 - 23*y**2 = 1 | fundamental solution (x, y) = (24, 5); sqrt(23) has continued-fraction period 4 |
| x**2 - 24*y**2 = 1 | fundamental solution (x, y) = (5, 1); sqrt(24) has continued-fraction period 2 |
| x**2 - 26*y**2 = 1 | fundamental solution (x, y) = (51, 10); sqrt(26) has continued-fraction period 1 |
| x**2 - 27*y**2 = 1 | fundamental solution (x, y) = (26, 5); sqrt(27) has continued-fraction period 2 |
| x**2 - 28*y**2 = 1 | fundamental solution (x, y) = (127, 24); sqrt(28) has continued-fraction period 4 |
| x**2 - 29*y**2 = 1 | fundamental solution (x, y) = (9801, 1820); sqrt(29) has continued-fraction period 5 |
| x**2 - 30*y**2 = 1 | fundamental solution (x, y) = (11, 2); sqrt(30) has continued-fraction period 2 |
| x**2 - 31*y**2 = 1 | fundamental solution (x, y) = (1520, 273); sqrt(31) has continued-fraction period 8 |
| x**2 - 32*y**2 = 1 | fundamental solution (x, y) = (17, 3); sqrt(32) has continued-fraction period 4 |
| x**2 - 33*y**2 = 1 | fundamental solution (x, y) = (23, 4); sqrt(33) has continued-fraction period 4 |
| x**2 - 34*y**2 = 1 | fundamental solution (x, y) = (35, 6); sqrt(34) has continued-fraction period 4 |
| x**2 - 35*y**2 = 1 | fundamental solution (x, y) = (6, 1); sqrt(35) has continued-fraction period 2 |
| x**2 - 37*y**2 = 1 | fundamental solution (x, y) = (73, 12); sqrt(37) has continued-fraction period 1 |
| x**2 - 38*y**2 = 1 | fundamental solution (x, y) = (37, 6); sqrt(38) has continued-fraction period 2 |
| x**2 - 39*y**2 = 1 | fundamental solution (x, y) = (25, 4); sqrt(39) has continued-fraction period 2 |
| x**2 - 40*y**2 = 1 | fundamental solution (x, y) = (19, 3); sqrt(40) has continued-fraction period 2 |
| x**2 - 41*y**2 = 1 | fundamental solution (x, y) = (2049, 320); sqrt(41) has continued-fraction period 3 |
| x**2 - 42*y**2 = 1 | fundamental solution (x, y) = (13, 2); sqrt(42) has continued-fraction period 2 |
| x**2 - 43*y**2 = 1 | fundamental solution (x, y) = (3482, 531); sqrt(43) has continued-fraction period 10 |
| x**2 - 44*y**2 = 1 | fundamental solution (x, y) = (199, 30); sqrt(44) has continued-fraction period 8 |
| x**2 - 45*y**2 = 1 | fundamental solution (x, y) = (161, 24); sqrt(45) has continued-fraction period 6 |
| x**2 - 46*y**2 = 1 | fundamental solution (x, y) = (24335, 3588); sqrt(46) has continued-fraction period 12 |
| x**2 - 47*y**2 = 1 | fundamental solution (x, y) = (48, 7); sqrt(47) has continued-fraction period 4 |
| x**2 - 48*y**2 = 1 | fundamental solution (x, y) = (7, 1); sqrt(48) has continued-fraction period 2 |
| x**2 - 50*y**2 = 1 | fundamental solution (x, y) = (99, 14); sqrt(50) has continued-fraction period 1 |
| x**2 - 51*y**2 = 1 | fundamental solution (x, y) = (50, 7); sqrt(51) has continued-fraction period 2 |
| x**2 - 52*y**2 = 1 | fundamental solution (x, y) = (649, 90); sqrt(52) has continued-fraction period 6 |
| x**2 - 53*y**2 = 1 | fundamental solution (x, y) = (66249, 9100); sqrt(53) has continued-fraction period 5 |
| x**2 - 54*y**2 = 1 | fundamental solution (x, y) = (485, 66); sqrt(54) has continued-fraction period 6 |
| x**2 - 55*y**2 = 1 | fundamental solution (x, y) = (89, 12); sqrt(55) has continued-fraction period 4 |
| x**2 - 56*y**2 = 1 | fundamental solution (x, y) = (15, 2); sqrt(56) has continued-fraction period 2 |
| x**2 - 57*y**2 = 1 | fundamental solution (x, y) = (151, 20); sqrt(57) has continued-fraction period 6 |
| x**2 - 58*y**2 = 1 | fundamental solution (x, y) = (19603, 2574); sqrt(58) has continued-fraction period 7 |
| x**2 - 59*y**2 = 1 | fundamental solution (x, y) = (530, 69); sqrt(59) has continued-fraction period 6 |
| x**2 - 60*y**2 = 1 | fundamental solution (x, y) = (31, 4); sqrt(60) has continued-fraction period 4 |
| x**2 - 2*y**2 = -1 | solvable, smallest solution (x, y) = (1, 1) |
| x**2 - 5*y**2 = -1 | solvable, smallest solution (x, y) = (2, 1) |
| x**2 - 10*y**2 = -1 | solvable, smallest solution (x, y) = (3, 1) |
| x**2 - 13*y**2 = -1 | solvable, smallest solution (x, y) = (18, 5) |
| x**2 - 17*y**2 = -1 | solvable, smallest solution (x, y) = (4, 1) |
| x**2 - 26*y**2 = -1 | solvable, smallest solution (x, y) = (5, 1) |
| x**2 - 29*y**2 = -1 | solvable, smallest solution (x, y) = (70, 13) |
| x**2 - 37*y**2 = -1 | solvable, smallest solution (x, y) = (6, 1) |
| x**2 - 41*y**2 = -1 | solvable, smallest solution (x, y) = (32, 5) |
| x**2 - 50*y**2 = -1 | solvable, smallest solution (x, y) = (7, 1) |
| x**2 - 53*y**2 = -1 | solvable, smallest solution (x, y) = (182, 25) |
| x**2 - 58*y**2 = -1 | solvable, smallest solution (x, y) = (99, 13) |
| x**2 - 61*y**2 = -1 | solvable, smallest solution (x, y) = (29718, 3805) |
| x**2 - 65*y**2 = -1 | solvable, smallest solution (x, y) = (8, 1) |
| x**2 - 73*y**2 = -1 | solvable, smallest solution (x, y) = (1068, 125) |
| x**2 - 74*y**2 = -1 | solvable, smallest solution (x, y) = (43, 5) |
| x**2 - 82*y**2 = -1 | solvable, smallest solution (x, y) = (9, 1) |
| x**2 - 85*y**2 = -1 | solvable, smallest solution (x, y) = (378, 41) |
| x**2 - D*y**2 = -1, D < 40 non-square | no integer solution for D = 3, 6, 7, 8, 11, 12, 14, 15, 18, 19, 20, 21, 22, 23, 24, 27, 28, 30, 31, 32, 33, 34, 35, 38, 39 (the period of sqrt(D) is even; this always happens when D has a prime factor 3 mod 4) |
| Pell recurrence for the solutions | x_(k+1) = x_1*x_k + D*y_1*y_k, y_(k+1) = x_1*y_k + y_1*x_k; for D = 2: (3, 2), (17, 12), (99, 70), (577, 408) |
| Pell with D = 2 and N = -1 | x**2 - 2*y**2 = -1: (1, 1), (7, 5), (41, 29), (239, 169); every solution of N = 1 is the square of a solution of N = -1 |
| Brahmagupta composition (generalized Pell) | (x_1**2 - D*y_1**2)*(x_2**2 - D*y_2**2) = (x_1*x_2 + D*y_1*y_2)**2 - D*(x_1*y_2 + x_2*y_1)**2, composing solution classes |
| Pell equation x**2 - D*y**2 = 1 growth | solution sizes grow like (x_1 + y_1*sqrt(D))**k; the fundamental solution can have about sqrt(D) digits (D = 61: (1766319049, 226153980); D = 109: (158070671986249, 15140424455100)) |
| Solution of x**2 - 61*y**2 = 1 | fundamental (x, y) = (1766319049, 226153980), the famous hard case solved by Brahmagupta/Bhaskara and Fermat's challenge (verified by exact arithmetic) |
| Pell equation and rational approximations | x/y - sqrt(D) = 1/(y**2*(x/y + sqrt(D))) < 1/(2*sqrt(D)*y**2): the solutions are convergents of sqrt(D) |
| Pell-type x**2 - D*y**2 = N, abs(N) < sqrt(D) | every primitive solution is a convergent p_k/q_k of sqrt(D), with N = (-1)**(k+1)*Q_(k+1) in the continued-fraction recurrence |
| Square triangular numbers | m*(m + 1)/2 = n**2 iff (2*m + 1)**2 - 8*n**2 = 1 (Pell with D = 8): (2*m + 1, n) = (3, 1), (17, 6), (99, 35), (577, 204) giving the square triangular numbers 1, 36, 1225, 41616 |
| **Pythagorean triples and sums of squares** | |
| a**2 + b**2 = c**2 with c = 5, a = 3 | primitive triple (3, 4, 5) from (m, n) = (2, 1): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 13, a = 5 | primitive triple (5, 12, 13) from (m, n) = (3, 2): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 17, a = 8 | primitive triple (8, 15, 17) from (m, n) = (4, 1): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 25, a = 7 | primitive triple (7, 24, 25) from (m, n) = (4, 3): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 29, a = 20 | primitive triple (20, 21, 29) from (m, n) = (5, 2): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 37, a = 12 | primitive triple (12, 35, 37) from (m, n) = (6, 1): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 41, a = 9 | primitive triple (9, 40, 41) from (m, n) = (5, 4): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 53, a = 28 | primitive triple (28, 45, 53) from (m, n) = (7, 2): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 61, a = 11 | primitive triple (11, 60, 61) from (m, n) = (6, 5): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 65, a = 16 | primitive triple (16, 63, 65) from (m, n) = (8, 1): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 65, a = 33 | primitive triple (33, 56, 65) from (m, n) = (7, 4): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 73, a = 48 | primitive triple (48, 55, 73) from (m, n) = (8, 3): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 85, a = 13 | primitive triple (13, 84, 85) from (m, n) = (7, 6): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 85, a = 36 | primitive triple (36, 77, 85) from (m, n) = (9, 2): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 89, a = 39 | primitive triple (39, 80, 89) from (m, n) = (8, 5): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| a**2 + b**2 = c**2 with c = 97, a = 65 | primitive triple (65, 72, 97) from (m, n) = (9, 4): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 |
| Pythagorean parametrization identity | (m**2 - n**2)**2 + (2*m*n)**2 = (m**2 + n**2)**2 for all m, n |
| Pythagorean triples with a given leg a = 2*k + 1 odd | (a, (a**2 - 1)/2, (a**2 + 1)/2); for even a = 2*k: (a, k**2 - 1, k**2 + 1) |
| Rational points on the unit circle | x = (1 - t**2)/(1 + t**2), y = 2*t/(1 + t**2) for rational t gives all rational solutions of x**2 + y**2 = 1 (except (-1, 0)) |
| Pythagorean quadruples a**2 + b**2 + c**2 = d**2 | (m**2 + n**2 - p**2 - q**2, 2*(m*q + n*p), 2*(n*q - m*p), m**2 + n**2 + p**2 + q**2) |
| Number of Pythagorean triples with hypotenuse at most N | about N*ln(N)/(2*pi) triples and N/(2*pi) primitive ones (Lehmer) |
| Primitive triples among the first 16 | (3, 4, 5), (5, 12, 13), (8, 15, 17), (7, 24, 25), (20, 21, 29), (12, 35, 37), (9, 40, 41), (28, 45, 53), (11, 60, 61), (16, 63, 65), (33, 56, 65), (48, 55, 73), (13, 84, 85), (36, 77, 85), (39, 80, 89), (65, 72, 97) |
| p = 5 | 5 = 1**2 + 2**2 (unique up to order and signs; p = 1 mod 4) |
| p = 13 | 13 = 2**2 + 3**2 (unique up to order and signs; p = 1 mod 4) |
| p = 17 | 17 = 1**2 + 4**2 (unique up to order and signs; p = 1 mod 4) |
| p = 29 | 29 = 2**2 + 5**2 (unique up to order and signs; p = 1 mod 4) |
| p = 37 | 37 = 1**2 + 6**2 (unique up to order and signs; p = 1 mod 4) |
| p = 41 | 41 = 4**2 + 5**2 (unique up to order and signs; p = 1 mod 4) |
| p = 53 | 53 = 2**2 + 7**2 (unique up to order and signs; p = 1 mod 4) |
| p = 61 | 61 = 5**2 + 6**2 (unique up to order and signs; p = 1 mod 4) |
| p = 73 | 73 = 3**2 + 8**2 (unique up to order and signs; p = 1 mod 4) |
| p = 89 | 89 = 5**2 + 8**2 (unique up to order and signs; p = 1 mod 4) |
| p = 97 | 97 = 4**2 + 9**2 (unique up to order and signs; p = 1 mod 4) |
| p = 101 | 101 = 1**2 + 10**2 (unique up to order and signs; p = 1 mod 4) |
| p = 109 | 109 = 3**2 + 10**2 (unique up to order and signs; p = 1 mod 4) |
| p = 113 | 113 = 7**2 + 8**2 (unique up to order and signs; p = 1 mod 4) |
| Sums of two squares n = a**2 + b**2 | n has such a representation iff each prime p = 3 (mod 4) divides n to an even power; e.g. 25 = 3**2 + 4**2 = 0**2 + 5**2, 50 = 1 + 49 = 25 + 25, 65 = 1 + 64 = 16 + 49 |
| Number of representations as two squares | r_2(n) = 4*(d_1(n) - d_3(n)); r_2(5) = 8, r_2(25) = 12, r_2(65) = 16 |
| Number of representations as four squares | r_4(n) = 8*sum of divisors d of n with 4 not dividing d; r_4(1) = 8, r_4(2) = 24, r_4(3) = 32, r_4(4) = 24 |
| Numbers that are not sums of three squares | exactly n = 4**a*(8*b + 7): 7, 15, 23, 28, 31, 39, 47, 55, 60, 63 |
| Brahmagupta-Fibonacci product | (a**2 + b**2)*(c**2 + d**2) = (a*c - b*d)**2 + (a*d + b*c)**2, so sums of two squares are closed under multiplication |
| Waring's problem g(k) | g(2) = 4, g(3) = 9, g(4) = 19, g(5) = 37, g(6) = 73 (the minimal number of k-th powers sufficing for all positive integers); G(k) (all sufficiently large integers) is G(2) = 4, G(4) = 16 |
| Fermat's theorem on x**4 + y**4 = z**2 | no solutions in positive integers (infinite descent), hence none for x**4 + y**4 = z**4; x**4 - y**4 = z**2 also has none |
| Euler's n = 3 case | x**3 + y**3 = z**3 has no solutions in positive integers (descent in Z[omega]) |
| Sum of two cubes | n = x**3 + y**3 with integers: 1729 = 1**3 + 12**3 = 9**3 + 10**3; the equation x**3 + y**3 = n relates to the elliptic curve u**2 = v**3 - 432*n**2 |
| x**2 + y**2 = 3*z**2 | only the trivial solution (0, 0, 0): reduce mod 3, then descent |
| x**2 - 2*y**2 = 0 | only (0, 0): the irrationality of sqrt(2) |
| x**2 + y**2 + z**2 = 7 (mod 8) impossible | squares mod 8 are 0, 1, 4, so a sum of three squares never equals 7 mod 8 |
| x**2 + y**2 = 4*z + 3 impossible | squares are 0, 1 mod 4, so x**2 + y**2 is never 3 mod 4 |
| x**3 + y**3 + z**3 = 3 | (1, 1, 1), (4, 4, -5), and (569936821221962380720, -569936821113563493509, -472715493453327032) (Booker-Sutherland 2019); verified by exact integer arithmetic |
| x**3 + y**3 + z**3 = 33 | (8866128975287528, -8778405442862239, -2736111468807040) (Booker 2019); verified exactly |
| x**3 + y**3 + z**3 = 42 | (-80538738812075974, 80435758145817515, 12602123297335631) (Booker-Sutherland 2019); verified exactly |
| x**3 + y**3 + z**3 = k | no solution when k = 4 or 5 (mod 9) because cubes are 0, +-1 mod 9; for all other k < 1000 solutions are known (as of 2019) |
| Taxicab number 1729 = 1**3 + 12**3 | = 9**3 + 10**3, the smallest integer that is a sum of two positive cubes in two ways (verified exactly) |
| Mordell equation y**2 = x**3 + 1 | integer points (-1, 0), (0, +-1), (2, +-3) only (five points) |
| Mordell equation y**2 = x**3 - 2 | the only integer solutions are (3, +-5) (Fermat/Euler) |
| Mordell equation y**2 = x**3 + 7 | no integer solutions (mod 8 argument) |
| Mordell equation y**2 = x**3 - 1 | the only integer solution is (1, 0) |
| Catalan-Mihailescu | x**a - y**b = 1 with x, y, a, b > 1 has only 3**2 - 2**3 = 1 (Mihailescu 2002) |
| Pillai's conjecture | for every fixed k > 0 the equation x**a - y**b = k has finitely many solutions in integers x, y > 0, a, b > 1 (open in general; k = 1 is Mihailescu's theorem) |
| Thue equation example x**3 - 2*y**3 = 1 | integer solutions (1, 0) and (-1, -1) only (Delone-Nagell; Baker's method gives effective bounds) |
| Bachet-type equation y**2 = x**3 + k and abc | Hall's conjecture bounds abs(x**3 - y**2) from below by about x**(1/2); the abc conjecture would imply it up to epsilon |
| Erdos-Straus 4/n = 1/x + 1/y + 1/z | verified for all n up to 10**17; each prime n has the identity families for n = 2 (mod 3), n = 3 (mod 4) etc.; open in general |
| Hilbert's tenth problem | undecidable over Z (Matiyasevich); an explicit universal Diophantine equation with 9 unknowns exists (Matiyasevich-Julia Robinson) |
| Fermat's Last Theorem for polynomials | x**n + y**n = z**n has no nonconstant coprime polynomial solutions for n >= 3 (Mason-Stothers abc for polynomials) |
| Euler's conjecture counterexamples (sums of equal powers) | 27**5 + 84**5 + 110**5 + 133**5 = 144**5 (Lander-Parkin 1966) and 95800**4 + 217519**4 + 414560**4 = 422481**4 (Elkies 1988) |
| Markov equation x**2 + y**2 + z**2 = 3*x*y*z | all positive solutions arise from (1, 1, 1) by Vieta jumping (x, y, z) -> (x, y, 3*x*y - z): (1, 1, 2), (1, 2, 5), (1, 5, 13), (2, 5, 29) |
| Vieta jumping on a**2 + b**2 = k*(a*b + 1) | minimal solutions have a = 0 and then b**2 = k, so k is a square (IMO 1988) |
| Egyptian fraction identity 1/n = 1/(n + 1) + 1/(n*(n + 1)) | splits any unit fraction into two; 2/(2*k + 1) = 1/(k + 1) + 1/((k + 1)*(2*k + 1)) |
| Sylvester's sequence and unit fractions | s_(n+1) = s_n**2 - s_n + 1 (2, 3, 7, 43, 1807, ...) with sum 1/s_n = 1 - 1/(s_(n+1) - 1) |
| Perfect numbers | even perfect numbers are exactly 2**(p-1)*(2**p - 1) with 2**p - 1 prime (Euclid-Euler); 6, 28, 496, 8128, 33550336; no odd perfect number is known |
| Amicable and sociable numbers | (220, 284) and (1184, 1210): sigma(n) - n of one is the other; Thabit ibn Qurra's rule produces some pairs |
| Fermat numbers | F_n = 2**(2**n) + 1 prime for n = 0..4 (3, 5, 17, 257, 65537), composite for n = 5..32; F_5 = 641*6700417 |

Functional Equation Solutions Table:

| functional equation | solutions (regularity assumptions stated) |
|---|---|
| **Cauchy-type equations** | |
| f(x + y) = f(x) + f(y) | f(x) = c*x if f is continuous at one point, monotone, or bounded on an interval; f(q) = q*f(1) for every rational q in general; wild (Hamel basis) solutions otherwise |
| f(x + y) = f(x)*f(y) | f(x) = e**(c*x), or f = 0 (continuous or measurable); f = 0 or f never zero with f = e**(g), g additive |
| f(x*y) = f(x) + f(y), x, y > 0 | f(x) = c*ln(x) (continuity or monotonicity) |
| f(x*y) = f(x)*f(y), x, y > 0 | f(x) = x**c (continuous, f not identically 0), or f = 0 |
| f(x*y) = f(x)*f(y) on R, continuous | f = 0, f = 1, f(x) = abs(x)**c, f(x) = sgn(x)*abs(x)**c (c > 0 or c = 0 variants) |
| f(x + y) = f(x) + f(y) and f(x*y) = f(x)*f(y) on R | f = 0, f = identity (the only ring endomorphisms of R) |
| f(x + y) = f(x) + f(y) + 2*x*y | f(x) = x**2 + c*x (f - x**2 is additive) |
| Pexider equation f(x + y) = g(x) + h(y) | f(x) = A*x + B + C, g(x) = A*x + B, h(x) = A*x + C |
| Jensen's equation f((x + y)/2) = (f(x) + f(y))/2 | f(x) = a*x + b (continuity), or an additive function plus constant in general |
| Quadratic equation f(x + y) + f(x - y) = 2*f(x) + 2*f(y) | f(x) = c*x**2 (continuity); in general f(x) = B(x, x) for a symmetric biadditive B |
| d'Alembert's equation f(x + y) + f(x - y) = 2*f(x)*f(y) | continuous solutions f = 0, f = 1, f(x) = cos(c*x), f(x) = cosh(c*x) |
| Sine addition equation g(x + y) = g(x)*f(y) + g(y)*f(x) | solutions (g, f) = (sin(c*x), cos(c*x)), (sinh(c*x), cosh(c*x)), (c*x, 1), (0, anything compatible) |
| Cosine subtraction/addition f(x + y) = f(x)*f(y) - g(x)*g(y), g(x + y) = f(x)*g(y) + f(y)*g(x) | (f, g) = (e**(a*x)*cos(b*x), e**(a*x)*sin(b*x)), i.e. f + i*g is exponential |
| Wilson's equation f(x + y) + f(x - y) = 2*f(x)*g(y) | solutions f = g = cos or cosh, or f(x) = x, g = 1, or f = 0 |
| Mean-value functional equation f(x) - f(y) = (x - y)*f'((x + y)/2) | f is a polynomial of degree at most 2 |
| Triangle-type equation f(x + y)*f(x - y) = f(x)**2 - f(y)**2 | f(x) = c*x, c*sin(a*x), c*sinh(a*x) (sine functional equation) |
| Logarithm-type equation f(x*y) = x*f(y) + y*f(x) | f(x) = c*x*ln(x) (x > 0) |
| Homogeneity f(t*x) = t**k*f(x) for all t > 0 | f(x) = x**k*f(1) on the positive axis; on R f(x) = abs(x)**k*(a + b*sgn(x)) |
| **Compositional and iterative equations** | |
| f(f(x)) = x (involution) | f(x) = c - x; f(x) = c/x; f(x) = (a*x + b)/(c*x - a) (Mobius involutions); any f that pairs up points |
| f(g(x)) = g(f(x)) (commuting functions) | Chebyshev polynomials T_m, T_n commute: T_m(T_n(x)) = T_(m*n)(x) = T_n(T_m(x)); power maps x**m, x**n commute |
| Fractional iteration f**t(x) | if psi is a Schroder function (psi(f(x)) = s*psi(x)) then f**t(x) = psi**(-1)(s**t*psi(x)); e.g. f(x) = 2*x gives f**t(x) = 2**t*x; f(x) = x/(1 + x) gives f**t(x) = x/(1 + t*x) |
| Schroder's equation psi(f(x)) = s*psi(x) | solved by psi(x) = lim_(n->inf) f**n(x)/s**n for 0 < abs(s) < 1 at an attracting fixed point 0 (Koenigs linearization) |
| Abel's equation alpha(f(x)) = alpha(x) + 1 | alpha(x) = log_s(psi(x)) up to a constant (with s = f'(0)); linearizes the iteration: f**t(x) = alpha**(-1)(alpha(x) + t); for f(x) = 2*x, alpha(x) = log_2(x) |
| Boettcher's equation phi(f(x)) = phi(x)**d | for f(x) = x**d + O(x**(d+1)) near the superattracting fixed point 0, phi(x) = lim f**n(x)**(1/d**n) (Boettcher coordinates; used for Julia sets) |
| Functional square root of the exponential | exp has a real analytic half-iterate h(h(x)) = e**x (Kneser 1949), unique under natural conditions; no closed form is known |
| Square root of f(x) = x + 1 | h(x) = x + 1/2; of f(x) = 2*x: h(x) = sqrt(2)*x; of f(x) = x**2: h(x) = x**sqrt(2) for x > 1 (using conjugation by ln ln) |
| f(f(x)) = -x | no continuous real solution (a continuous solution would be injective, hence monotone, and f(f(x)) would be increasing); over C f(z) = i*z works |
| Conjugacy equation g = phi**(-1)*f*phi | classifies dynamics: an analytic map with an attracting fixed point of multiplier s (0 < abs(s) < 1) is locally analytically conjugate to x -> s*x (Koenigs) |
| Equation f(x)**2 = f(x**2) | polynomial solutions f(x) = x**n and f = 0, 1 (for real polynomials) |
| Equation f(x)*f(1/x) = 1 | f(x) = e**(g(ln x)) with g odd for x > 0, e.g. f(x) = x**c; the polynomial solutions are f = x**n and f = -x**n |
| **Special-function functional equations** | |
| Gamma: f(x + 1) = x*f(x), f(1) = 1, f log-convex | f = Gamma (Bohr-Mollerup); Gamma(x + 1) = x*Gamma(x) |
| Gamma reflection | Gamma(x)*Gamma(1 - x) = pi/sin(pi*x) |
| Gamma duplication | Gamma(x)*Gamma(x + 1/2) = 2**(1 - 2*x)*sqrt(pi)*Gamma(2*x) |
| Riemann zeta functional equation | zeta(s) = 2**s*pi**(s-1)*sin(pi*s/2)*Gamma(1 - s)*zeta(1 - s); xi(s) = xi(1 - s) with xi(s) = (1/2)*s*(s - 1)*pi**(-s/2)*Gamma(s/2)*zeta(s) |
| Jacobi theta transformation | theta(-1/tau) = sqrt(-i*tau)*theta(tau) for theta(tau) = sum_(n in Z) e**(i*pi*n**2*tau), Im tau > 0 (Poisson summation) |
| Dirichlet L-function functional equation | Lambda(s, chi) = (q/pi)**((s+a)/2)*Gamma((s + a)/2)*L(s, chi) = epsilon(chi)*Lambda(1 - s, conj(chi)) for primitive chi mod q (a = 0 or 1) |
| Weierstrass elliptic function addition | P(u + v) = (1/4)*((P'(u) - P'(v))/(P(u) - P(v)))**2 - P(u) - P(v) |
| Exponential generating identity E(s + t) = E(s)*E(t), E(0) = 1 | E(t) = e**(c*t) (one-parameter semigroups; matrix: E(t) = e**(t*A)) |
| Semigroup property T(s + t) = T(s)*T(t) | strongly continuous solutions T(t) = e**(t*A) with generator A (Hille-Yosida for unbounded A) |
| Tschebyshev functional equation f(x + y) + f(x - y) = 2*f(x)*f(y) with f(0) = 1 | same as d'Alembert: cosine, cosh, constant 1 |
| Logistic map conjugacy | x -> 4*x*(1 - x) is conjugate to the tent map by phi(x) = (2/pi)*asin(sqrt(x)) |
| Euler's reflection for the Beta function | B(x, 1 - x) = pi/sin(pi*x) for 0 < x < 1 |
| Hurwitz and Dirichlet eta relations | eta(s) = (1 - 2**(1-s))*zeta(s) (alternating zeta) and zeta(s) = sum 1/n**s with the functional equation relating s and 1 - s |
| Bernoulli polynomial functional equations | B_n(x + 1) - B_n(x) = n*x**(n-1), B_n(1 - x) = (-1)**n*B_n(x), B_n'(x) = n*B_(n-1)(x) |
| Multiplication theorem | B_n(m*x) = m**(n-1)*sum_(k=0..m-1) B_n(x + k/m) |

Recurrence Relations Solving Table:

| recurrence | closed form or method (see the sequences catalog for terms and generating functions) |
|---|---|
| First-order linear a_n = r*a_(n-1) + s | a_n = r**n*a_0 + s*(r**n - 1)/(r - 1) for r != 1; a_n = a_0 + n*s for r = 1 |
| Second-order linear homogeneous a_n = p*a_(n-1) + q*a_(n-2) | roots r_1, r_2 of t**2 - p*t - q = 0: a_n = A*r_1**n + B*r_2**n (distinct); a_n = (A + B*n)*r**n (double root); complex roots r*e**(+-i*theta): a_n = r**n*(A*cos(n*theta) + B*sin(n*theta)) |
| Fibonacci F_n = F_(n-1) + F_(n-2) | F_n = (phi**n - psi**n)/sqrt(5) (Binet), phi, psi = (1 +- sqrt(5))/2; F_n = round(phi**n/sqrt(5)); fast doubling F_(2n) = F_n*(2*F_(n+1) - F_n), F_(2n+1) = F_n**2 + F_(n+1)**2 |
| Matrix power method | the vector (a_n, a_(n-1), ..., a_(n-k+1)) = C**n*(initial vector) for the companion matrix C; a_n in O(k**3*log n) time, or O(k*log k*log n) with polynomial arithmetic (Kitamasa) |
| Constant-coefficient linear recurrence of order k | a_n = sum_i c_i*a_(n-i): characteristic polynomial x**k - c_1*x**(k-1) - ... - c_k; a_n = sum over roots r_j of P_j(n)*r_j**n with deg P_j = multiplicity - 1 |
| Non-homogeneous linear recurrence | a_n = homogeneous solution + particular solution; for forcing term of the form c*s**n try A*s**n (times n**m if s is a characteristic root of multiplicity m); polynomial forcing: polynomial of the same degree |
| Generating-function method | A(x) = sum a_n*x**n satisfies Q(x)*A(x) = P(x) with Q the reversed characteristic polynomial; partial fractions of P/Q give the closed form |
| Z-transform method | Y(z) = (initial-condition polynomial)/(z**k - c_1*z**(k-1) - ... - c_k); inverse transform by residues |
| First-order nonlinear x_(n+1) = f(x_n) | fixed points x* = f(x*), stable iff abs(f'(x*)) < 1; logistic r*x*(1 - x) has stable fixed point 1 - 1/r for 1 < r < 3 and a period-doubling cascade beyond |
| Riccati-type recurrence x_(n+1) = (a*x_n + b)/(c*x_n + d) | linearize by x_n = u_n/v_n with (u, v) updated by the matrix [[a, b], [c, d]]; closed form via eigenvalues of that matrix |
| Divide-and-conquer recurrences T(n) = a*T(n/b) + f(n) | Master theorem: T = Theta(n**(log_b a)) if f = O(n**(log_b a - eps)); Theta(n**(log_b a)*log n) if f = Theta(n**(log_b a)); Theta(f) if f = Omega(n**(log_b a + eps)) with regularity |
| Akra-Bazzi recurrence T(x) = sum a_i*T(b_i*x) + g(x) | T(x) = Theta(x**p*(1 + integral(1..x) g(u)/u**(p+1) du)) where sum a_i*b_i**p = 1 |
| Catalan recurrence C_(n+1) = sum_(k=0..n) C_k*C_(n-k) | C_n = C(2n, n)/(n + 1) (generating function C(x) = 1 + x*C(x)**2) |
| Linear recurrence with polynomial coefficients (P-recursive) | holonomic sequences satisfy sum_i p_i(n)*a_(n+i) = 0; solved by hypergeometric ansatz (Petkovsek's Hyper), Zeilberger's creative telescoping for sums |
| Linear recurrence in Z/mZ | sequences are eventually periodic; the Pisano period pi(m) of the Fibonacci recurrence mod m satisfies pi(m) <= 6*m, e.g. pi(2) = 3, pi(5) = 20, pi(10) = 60 |
| Lucas sequences U_n(P, Q), V_n(P, Q) | U_n = (alpha**n - beta**n)/(alpha - beta), V_n = alpha**n + beta**n for roots of x**2 - P*x + Q; used in primality (Lucas-Lehmer, Baillie-PSW) and factoring (Williams p + 1) |
| Difference equations vs differential equations | linear constant-coefficient difference equations correspond to characteristic polynomial roots r_j giving r_j**n; ODEs give e**(lambda*t) with lambda from the characteristic polynomial |

==================== INEQUALITY SOLVING TECHNIQUES & OPTIMIZATION AS EQUATION SOLVING ====================

AM-GM Inequality: for nonnegative a_i, (a_1 + ... + a_n)/n >= (a_1*...*a_n)**(1/n), equality iff all a_i are equal; weighted form sum w_i*a_i >= prod a_i**w_i for weights w_i >= 0 with sum 1; chain QM >= AM >= GM >= HM
Power Mean Inequality: M_p(a) = (sum a_i**p/n)**(1/p) is nondecreasing in p (M_0 = geometric mean, M_(-1) = harmonic, M_1 = arithmetic, M_2 = quadratic, M_inf = max, M_(-inf) = min)
Cauchy-Schwarz Inequality: (sum a_i*b_i)**2 <= (sum a_i**2)*(sum b_i**2), equality iff the vectors are proportional; Engel/Titu form sum a_i**2/b_i >= (sum a_i)**2/(sum b_i) for b_i > 0
Holder's Inequality: sum abs(a_i*b_i) <= (sum abs(a_i)**p)**(1/p)*(sum abs(b_i)**q)**(1/q) for p, q > 1 with 1/p + 1/q = 1; Cauchy-Schwarz is p = q = 2; the integral form holds for functions in L**p, L**q
Minkowski's Inequality: (sum abs(a_i + b_i)**p)**(1/p) <= (sum abs(a_i)**p)**(1/p) + (sum abs(b_i)**p)**(1/p) for p >= 1 (the triangle inequality in l**p); reversed for 0 < p < 1
Rearrangement Inequality: for sequences a_1 <= ... <= a_n and b_1 <= ... <= b_n, sum a_i*b_i >= sum a_i*b_(sigma(i)) >= sum a_i*b_(n+1-i) for every permutation sigma (similarly ordered sums are largest)
Chebyshev's Sum Inequality: if a_1 <= ... <= a_n and b_1 <= ... <= b_n then (1/n)*sum a_i*b_i >= ((1/n)*sum a_i)*((1/n)*sum b_i); reversed if one sequence is decreasing
Jensen's Inequality: for convex f, f(sum w_i*x_i) <= sum w_i*f(x_i) (weights w_i >= 0, sum 1), equality iff f is affine on the hull or all x_i coincide; reversed for concave f; the integral form f(E[X]) <= E[f(X)]
Karamata's (Majorization) Inequality: if x majorizes y (same sum, partial sums of the decreasingly sorted x dominate) then sum f(x_i) >= sum f(y_i) for every convex f
Schur's Inequality: for x, y, z >= 0 and t > 0, sum x**t*(x - y)*(x - z) >= 0; for t = 1 it reads x**3 + y**3 + z**3 + 3*x*y*z >= sum_sym x**2*y
Muirhead's Inequality: if the exponent vector alpha majorizes beta then sum_sym x_1**(alpha_1)*...*x_n**(alpha_n) >= sum_sym x_1**(beta_1)*...*x_n**(beta_n) for positive x_i
Young's Inequality: a*b <= a**p/p + b**q/q for a, b >= 0, p, q > 1 with 1/p + 1/q = 1 (equality iff a**p = b**q); the source of Holder's inequality
Bernoulli's Inequality: (1 + x)**n >= 1 + n*x for integers n >= 0 and x >= -1 (and for real n >= 1 or n <= 0, x > -1); the reverse holds for 0 <= n <= 1
Tangent-Line Trick: to prove sum f(x_i) >= n*f(m) given sum x_i = n*m, find the tangent line f(x) >= f(m) + f'(m)*(x - m) valid on the whole domain and sum these inequalities (the sum of the linear terms vanishes)
Sum-of-Squares (SOS) Method: to show P >= 0 write P as sum of squares or as sum_(i<j) S_(ij)*(x_i - x_j)**2 with S_(ij) >= 0; polynomial SOS certificates are found by semidefinite programming (Parrilo, Lasserre hierarchy)
Fourier-Motzkin Elimination: eliminate a variable x from a system of linear inequalities by pairing every inequality with a lower bound and one with an upper bound on x; terminates with a feasibility test (doubly exponential in the worst case)
Farkas' Lemma: exactly one of the following holds: A*x = b with x >= 0 is solvable, or there is y with A^T*y >= 0 and b^T*y < 0; the basis of LP duality and infeasibility certificates
KKT Conditions: for min f(x) s.t. g_i(x) <= 0, h_j(x) = 0, a local minimizer x* (under a constraint qualification such as LICQ or Slater) has multipliers mu_i >= 0, lambda_j with grad f + sum mu_i*grad g_i + sum lambda_j*grad h_j = 0, mu_i*g_i = 0 (complementary slackness) and primal feasibility; sufficient for global optimality in the convex case
Lagrange Multipliers: at a constrained extremum of f subject to h(x) = 0 (with independent gradients), grad f = sum lambda_j*grad h_j; solve the (n + m) equations in (x, lambda); second-order test on the tangent space of the Hessian of the Lagrangian
LP and QP as Linear Systems: equality-constrained QP min (1/2)*x^T*Q*x + c^T*x s.t. A*x = b has the KKT linear system [[Q, A^T], [A, 0]]*[x; lambda] = [-c; b], uniquely solvable iff Q is positive definite on the null space of A and A has full row rank
Linear Complementarity Problem (LCP): find z >= 0 with w = M*z + q >= 0 and z^T*w = 0; KKT conditions of QPs and Nash equilibria of bimatrix games are LCPs; solved by Lemke's pivoting or interior-point methods; unique solution for every q iff M is a P-matrix

Inequality Solving Techniques Table:

| inequality or technique | result and equality case |
|---|---|
| **Classical inequalities with checkable instances** | |
| Two-variable AM-GM a + b >= 2*sqrt(a*b) | equality iff a = b (a, b >= 0); equivalent to (sqrt(a) - sqrt(b))**2 >= 0 |
| a + 1/a >= 2 (a > 0) | equality iff a = 1; for a < 0 the sum is <= -2 |
| (a + b)*(1/a + 1/b) >= 4 (a, b > 0) | equality iff a = b |
| a**2 + b**2 >= 2*a*b | equality iff a = b (real a, b) |
| a*b <= ((a + b)/2)**2 | the largest product at a fixed sum occurs at a = b |
| (a + b + c)**2 >= 3*(a*b + b*c + c*a) | equality iff a = b = c (real) |
| a**2 + b**2 + c**2 >= a*b + b*c + c*a | equality iff a = b = c |
| a**3 + b**3 + c**3 >= 3*a*b*c (a, b, c >= 0) | equality iff a = b = c (AM-GM for three variables) |
| (a + b + c)*(1/a + 1/b + 1/c) >= 9 (positive) | equality iff a = b = c |
| Nesbitt a/(b + c) + b/(c + a) + c/(a + b) >= 3/2 (positive) | equality iff a = b = c |
| Harmonic-geometric-arithmetic chain for two numbers | 2*a*b/(a + b) <= sqrt(a*b) <= (a + b)/2 <= sqrt((a**2 + b**2)/2) (positive a, b) |
| Cauchy-Schwarz for two vectors (a_1*b_1 + a_2*b_2)**2 <= (a_1**2 + a_2**2)*(b_1**2 + b_2**2) | equality iff a_1*b_2 = a_2*b_1 (Lagrange identity gives the defect (a_1*b_2 - a_2*b_1)**2) |
| Titu/Engel form a**2/x + b**2/y >= (a + b)**2/(x + y) (x, y > 0) | equality iff a/x = b/y |
| Weighted AM-GM with weights 1/3, 2/3 | a/3 + 2*b/3 >= a**(1/3)*b**(2/3) (a, b >= 0) |
| Young's inequality with p = 3, q = 3/2 | a*b <= a**3/3 + (2/3)*b**(3/2) (a, b >= 0) |
| Bernoulli (1 + x)**n >= 1 + n*x (x >= -1, integer n >= 0) | equality iff x = 0 or n in {0, 1} |
| e**x >= 1 + x (all real x) | equality iff x = 0; follows from convexity (tangent at 0) |
| ln(x) <= x - 1 (x > 0) | equality iff x = 1; and ln(x) >= 1 - 1/x |
| sin(x) <= x for x >= 0 and sin(x) >= (2/pi)*x for 0 <= x <= pi/2 (Jordan) | equality only at x = 0 (and x = pi/2 for Jordan's lower bound) |
| Bounds for the arctangent x/(1 + x**2) <= arctan(x) <= x for x >= 0 | equality only at x = 0 |
| Cosine lower bound cos(x) >= 1 - x**2/2 | for all real x, equality only at x = 0 |
| (1 + 1/n)**n < e < (1 + 1/n)**(n + 1) | n positive integer; both sequences converge to e (increasing from below, decreasing from above) |
| Factorial bounds e*(n/e)**n <= n! <= e*n*(n/e)**n | for integers n >= 1; Stirling n! ~ sqrt(2*pi*n)*(n/e)**n, and AM-GM gives n! <= ((n + 1)/2)**n |
| Harmonic sum bounds ln(n + 1) <= 1 + 1/2 + ... + 1/n <= 1 + ln(n) | (1 if log(n+1)<=sum(1/k for k in range(1,n+1))<=1+log(n) else 0) ## 1 |
| Chebyshev sum example | for a = (1, 2, 3), b = (4, 5, 6): (1*4 + 2*5 + 3*6)/3 = 32/3 >= 2*5 = 10 (the mean of the products exceeds the product of the means) |
| Rearrangement example | for a = (1, 2, 3), b = (4, 5, 6): sorted pairing 4 + 10 + 18 = 32 is the maximum, reversed pairing 6 + 10 + 12 = 28 the minimum |
| Jensen with the exponential | e**((x + y)/2) <= (e**x + e**y)/2, equivalently (e**x + e**y)/2 >= e**((x + y)/2) (convexity) |
| Jensen with the logarithm | (ln(x) + ln(y))/2 <= ln((x + y)/2) (concavity; this is AM-GM) |
| Jensen with the square root, constrained sum | for positive x_i with sum 3: sqrt(x_1) + sqrt(x_2) + sqrt(x_3) <= 3 |
| Hoelder example (p = q = 2 is Cauchy-Schwarz; p = 3, q = 3/2) | (a*c + b*d) <= (a**3 + b**3)**(1/3)*(c**1.5 + d**1.5)**(2/3) (positive) |
| Minkowski example (p = 2) | sqrt((a + c)**2 + (b + d)**2) <= sqrt(a**2 + b**2) + sqrt(c**2 + d**2) (the planar triangle inequality) |
| Muirhead example (3, 0) majorizes (2, 1) | a**3 + b**3 >= a**2*b + a*b**2 (a, b >= 0) |
| Muirhead example (4, 0, 0) majorizes (2, 1, 1) | a**4 + b**4 + c**4 >= a*b*c*(a + b + c) |
| Schur t = 1 instance | a**3 + b**3 + c**3 + 3*a*b*c >= a**2*b + a**2*c + b**2*a + b**2*c + c**2*a + c**2*b |
| SOS example | a**2 + b**2 + c**2 - a*b - b*c - c*a = ((a - b)**2 + (b - c)**2 + (c - a)**2)/2 >= 0 |
| SOS certificate for a**4 + b**4 + c**4 >= a*b*c*(a + b + c) | a**4 + b**4 + c**4 - a*b*c*(a + b + c) = (1/2)*((a**2 - b**2)**2 + (b**2 - c**2)**2 + (c**2 - a**2)**2) + (1/2)*((a*b - b*c)**2 + (b*c - c*a)**2 + (c*a - a*b)**2) |
| Tangent-line trick example (sum x_i = 3) | x_i**2 >= 2*x_i - 1 gives x_1**2 + x_2**2 + x_3**2 >= 2*3 - 3 = 3 |
| Tangent-line trick example 2 | ln(x) <= x - 1 for the positive x_i gives ln(x_1*x_2*x_3) <= x_1 + x_2 + x_3 - 3 |
| x*ln(x) >= x - 1 (x > 0) | equality iff x = 1; from ln x >= 1 - 1/x |
| Entropy bound | for a probability vector p with n entries, -sum p_i*ln(p_i) <= ln(n) (Jensen), equality iff p is uniform |
| Hardy-Littlewood-Polya example | if (x_i) majorizes (y_i) then sum x_i**2 >= sum y_i**2; (3, 0, 0) majorizes (1, 1, 1): 9 >= 3 |
| Triangle inequalities for sides | a < b + c, b < c + a, c < a + b; Ravi substitution a = y + z, b = z + x, c = x + y with x, y, z > 0 turns them into positivity |
| Isoperimetric-type inequality for rectangles | perimeter 2*(a + b) = P fixed: area a*b <= P**2/16 with equality iff a = b (square) |
| Bernoulli-type for exponents | for 0 <= n <= 1, (1 + x)**n <= 1 + n*x (x >= -1) |
| Fourier-Motzkin example | {y >= x, y <= 2*x + 1}: pair the lower bound x with the upper bound 2*x + 1 and eliminate y to get x <= 2*x + 1, i.e. x >= -1 |
| Farkas certificate example | A = [[1, 1]], b = -1: A*x = b with x >= 0 has no solution; certificate y = 1 satisfies A^T*y = (1, 1) >= 0 and b^T*y = -1 < 0 |
| Diamond region abs(x) + abs(y) <= 1 | the square with vertices (+-1, 0), (0, +-1), area 2; the system x + y <= 1, x - y <= 1, -x + y <= 1, -x - y <= 1 |
| Linear program feasibility | A*x <= b, x >= 0 is feasible iff there is no y >= 0 with A^T*y >= 0 and b^T*y < 0 (Farkas variant); detected by phase one of the simplex method |
| Polynomial inequality by interval root isolation | P(x) >= 0 on [a, b] holds iff P has no sign change in the interior or the isolating intervals show nonnegative values (Sturm sequences) |
| Positivstellensatz (Krivine-Stengle) | the semialgebraic system f_i >= 0, h_j = 0 has no real solution iff -1 = sigma + sum q_j*h_j with sigma in the preordering generated by the f_i (sums of squares times products of the f_i) and q_j polynomials (a certificate of infeasibility, degree bound unknown) |
| Polya's theorem on positive forms | if F is a form positive on the simplex then (x_1 + ... + x_n)**N * F has all positive coefficients for N large enough |

Optimization as Equation Solving Table:

| problem | stationarity/KKT system and solution |
|---|---|
| **Unconstrained and equality-constrained problems** | |
| Unconstrained minimization | stationarity grad f(x) = 0 (n equations), second-order sufficient condition Hessian positive definite; Newton for grad f = 0 gives x_(k+1) = x_k - H(x_k)**(-1)*grad f(x_k) |
| Quadratic minimization min (1/2)*x^T*Q*x - b^T*x | x = Q**(-1)*b for positive definite Q (Q*x = b); minimum value -(1/2)*b^T*Q**(-1)*b |
| Exact line search for a quadratic along direction d | alpha = -g^T*d/(d^T*Q*d) with g = Q*x - b; for steepest descent alpha = g^T*g/(g^T*Q*g) |
| min x**2 + y**2 subject to x + y = 1 | grad f = lambda*grad h: 2*x = 2*y = lambda, so x = y = 1/2, lambda = 1, minimum 1/2 |
| max x*y subject to x + y = s | y = lambda = x: x = y = s/2, maximum s**2/4 (AM-GM) |
| Distance from the origin to the hyperplane a^T*x = b | x* = b*a/norm(a)**2 and distance abs(b)/norm(a) |
| Projection onto an affine subspace {A*x = b} | P(x_0) = x_0 - A^T*(A*A^T)**(-1)*(A*x_0 - b) |
| Minimum-variance portfolio min (1/2)*w^T*S*w subject to 1^T*w = 1 | S*w = lambda*1, w = S**(-1)*1/(1^T*S**(-1)*1), minimum variance 1/(1^T*S**(-1)*1) |
| Maximum of a quadratic form on the sphere | max x^T*A*x subject to norm(x) = 1 is the largest eigenvalue lambda_max (Rayleigh quotient), attained at the corresponding eigenvector: A*x = lambda*x |
| Lagrange multiplier for the ellipse max x + y s.t. x**2/4 + y**2 = 1 | (1, 1) = lambda*(x/2, 2*y): x = 4*y, y = +-1/sqrt(5), maximum 5/sqrt(5) = sqrt(5) at (4/sqrt(5), 1/sqrt(5)) |
| Lagrange duality | the dual function g(lambda, mu) = inf_x L(x, lambda, mu) is concave and lower-bounds the primal optimum (weak duality); strong duality holds for convex problems under Slater's condition |
| KKT for min (x - 2)**2 subject to x <= 1 | grad: 2*(x - 2) + mu = 0, mu*(x - 1) = 0, mu >= 0: x = 1, mu = 2 (the constraint is active) |
| KKT for LP min c^T*x s.t. A*x = b, x >= 0 | A^T*y + s = c, x >= 0, s >= 0, x_i*s_i = 0 (primal feasibility, dual feasibility, complementary slackness); strong duality c^T*x = b^T*y |
| KKT for QP min (1/2)*x^T*Q*x + c^T*x s.t. A*x = b, x >= 0 | Q*x + c - A^T*y - s = 0, A*x = b, x >= 0, s >= 0, x_i*s_i = 0: an LCP |
| LCP from a convex QP with only nonnegativity | min (1/2)*x^T*Q*x + c^T*x s.t. x >= 0 gives w = Q*x + c >= 0, x >= 0, x^T*w = 0 |
| Normal equations as stationarity | min norm(A*x - b)**2 has gradient 2*A^T*(A*x - b) = 0, i.e. A^T*A*x = A^T*b |
| Gauss-Newton step | minimizing (1/2)*norm(r(x))**2: solve (J^T*J)*d = -J^T*r; Levenberg-Marquardt solves (J^T*J + mu*D)*d = -J^T*r, interpolating between Gauss-Newton and gradient descent |
| Trust-region subproblem | min g^T*d + (1/2)*d^T*H*d s.t. norm(d) <= Delta is solved by d = -(H + lambda*I)**(-1)*g with lambda >= max(0, -lambda_min(H)) and lambda*(norm(d) - Delta) = 0; solve norm(d(lambda)) = Delta by Newton on 1/norm(d) (More-Sorensen) |
| Armijo backtracking condition | f(x + alpha*d) <= f(x) + c_1*alpha*grad f(x)^T*d (c_1 about 1e-4), with curvature (Wolfe) condition grad f(x + alpha*d)^T*d >= c_2*grad f(x)^T*d (c_1 < c_2 < 1) |
| Secant (BFGS) update | B_(k+1) = B_k - (B_k*s*s^T*B_k)/(s^T*B_k*s) + (y*y^T)/(y^T*s), satisfying B_(k+1)*s = y; maintains positive definiteness when y^T*s > 0 |
| Karush-Kuhn-Tucker system for interior points | perturbed complementarity x_i*s_i = tau, Newton step on the KKT residual; central path as tau -> 0 |
| Variational inequalities and complementarity | find x in K with F(x)^T*(y - x) >= 0 for all y in K; for K = R_+**n it is the NCP: x >= 0, F(x) >= 0, x^T*F(x) = 0 |
| Nash equilibrium of a bimatrix game | supports solved by linear equalities (indifference conditions) and checked by inequalities; an LCP (Lemke-Howson) |
| Optimal transport as equations (Sinkhorn) | the entropic plan P = diag(u)*K*diag(v) with K = e**(-C/eps) satisfies P*1 = a, P^T*1 = b; alternate u = a/(K*v), v = b/(K^T*u) (a fixed-point iteration) |
| Fixed points for equilibria | an equilibrium x* = T(x*); for a contraction T the Banach iteration converges; Bellman equation V = max_a (r + gamma*P_a*V) is a gamma-contraction in the sup norm |
| **Proximal operators and closed-form subproblems (used in ADMM, proximal gradient)** | |
| prox of the l1 norm | prox_(lambda*norm_1)(v)_i = sgn(v_i)*max(abs(v_i) - lambda, 0) (soft thresholding), the solution of min_x lambda*abs(x) + (x - v)**2/2 |
| prox of the squared l2 norm | prox_(lambda*norm(.)**2/2)(v) = v/(1 + lambda) |
| prox of the l2 norm (group lasso) | prox_(lambda*norm(.))(v) = max(1 - lambda/norm(v), 0)*v (block soft thresholding) |
| prox of an indicator | prox_(I_C)(v) = projection of v onto the closed convex set C |
| Projection onto the Euclidean unit ball | v/max(1, norm(v)); onto a box [l, u]: clip(v, l, u); onto a hyperplane a^T*x = b: v - ((a^T*v - b)/norm(a)**2)*a |
| Projection onto the probability simplex | x_i = max(v_i - tau, 0) with tau chosen so that sum x_i = 1, computed by sorting in O(n log n) (Held-Wolfe-Crowder, Duchi et al.) |
| Projection onto the l1 ball | soft threshold with the tau that makes the l1 norm equal the radius (simplex projection of abs(v)) |
| prox of the logarithmic barrier | prox_(-lambda*ln)(v) = (v + sqrt(v**2 + 4*lambda))/2 (solves x**2 - v*x - lambda = 0 with x > 0) |
| prox of the Huber function | prox_(lambda*rho_delta)(v) = v/(1 + lambda) if abs(v) <= delta*(1 + lambda), and v - lambda*delta*sgn(v) otherwise |
| prox of the nuclear norm (singular value thresholding) | U*max(S - lambda, 0)*V^T for the SVD A = U*S*V^T |
| prox of the hinge loss max(0, 1 - y*x) | piecewise: x = v if y*v >= 1, x = v + lambda*y if y*v <= 1 - lambda, otherwise x = y (for the scalar problem with label y = +-1) |
| Moreau decomposition | v = prox_f(v) + prox_(f*)(v) for a closed convex f; for f = lambda*norm_1, f* is the indicator of the l_inf ball of radius lambda |
| Lasso optimality (KKT) | A^T*(A*x - b) + lambda*s = 0 with s_i = sgn(x_i) if x_i != 0 and abs(s_i) <= 1 if x_i = 0; lambda_max = norm(A^T*b)_inf is the smallest lambda giving x = 0 |
| Elastic net proximal step | prox of lambda_1*norm_1 + (lambda_2/2)*norm_2**2 is soft_threshold(v, lambda_1)/(1 + lambda_2) |
| Ridge regression closed form | x = (A^T*A + lambda*I)**(-1)*A^T*b (stationarity); via the SVD x = sum sigma_i*(u_i^T*b)/(sigma_i**2 + lambda)*v_i |
| ADMM for lasso min (1/2)*norm(A*x - b)**2 + lambda*norm_1(z) s.t. x = z | x-update (A^T*A + rho*I)*x = A^T*b + rho*(z - u); z-update z = soft_threshold(x + u, lambda/rho); dual update u <- u + x - z |
| ADMM general form | min f(x) + g(z) s.t. A*x + B*z = c: x <- argmin f + (rho/2)*norm(A*x + B*z - c + u)**2, z <- argmin g + (rho/2)*norm(A*x + B*z - c + u)**2, u <- u + A*x + B*z - c; converges for closed proper convex f, g |
| Proximal gradient (ISTA) | x_(k+1) = prox_(t*g)(x_k - t*grad f(x_k)) for min f + g with L-Lipschitz grad f and t <= 1/L; accelerated version (FISTA) has rate O(1/k**2) |
| Douglas-Rachford splitting | finds a zero of A + B (maximally monotone) via z <- z + prox_(t*g)(2*prox_(t*f)(z) - z) - prox_(t*f)(z); ADMM is DR applied to the dual |
| Newton-Schulz for the matrix inverse and sign | X_(k+1) = X_k*(2*I - A*X_k) converges quadratically to A**(-1) when norm(I - A*X_0) < 1; sign(A): X_(k+1) = X_k*(3*I - X_k**2)/2 |

==================== INTEGRAL, MATRIX AND DIFFERENTIAL EQUATIONS, BOOLEAN/SAT SOLVING, SYMBOLIC SOLVING ALGORITHMS & ML/ENGINEERING SOLVERS ====================

Volterra Integral Equation (Second Kind): y(x) = f(x) + lambda*integral(a..x) K(x, t)*y(t) dt with continuous f, K has a unique continuous solution for every lambda, given by the Neumann series y = sum_(n>=0) lambda**n*(K**n f) (converges for all lambda); resolvent kernel R(x, t; lambda) = sum lambda**(n-1)*K_n(x, t)
Volterra Equation of the First Kind: integral(a..x) K(x, t)*y(t) dt = f(x) with K(x, x) != 0 and f(a) = 0 differentiates to the second-kind equation K(x, x)*y(x) + integral(a..x) (dK/dx)(x, t)*y(t) dt = f'(x)
Convolution Volterra Equations: y(x) = f(x) + lambda*integral(0..x) k(x - t)*y(t) dt has the Laplace-transform solution Y(s) = F(s)/(1 - lambda*K(s)); the renewal equation m = F + m*dF solves the same way
Abel Integral Equation: integral(0..x) y(t)/(x - t)**alpha dt = f(x), 0 < alpha < 1, f(0) = 0, has the unique solution y(x) = (sin(pi*alpha)/pi)*d/dx integral(0..x) f(t)/(x - t)**(1 - alpha) dt; alpha = 1/2: y(x) = (1/pi)*d/dx integral(0..x) f(t)/sqrt(x - t) dt
Fredholm Integral Equation (Second Kind): y(x) = f(x) + lambda*integral(a..b) K(x, t)*y(t) dt has a unique solution iff 1/lambda is not an eigenvalue of the integral operator (Fredholm alternative); the Neumann series converges for abs(lambda)*norm(K) < 1; for each characteristic value lambda_n the homogeneous equation has a finite-dimensional solution space
Degenerate (Separable) Kernel Method: for K(x, t) = sum_(i=1..m) a_i(x)*b_i(t) the equation reduces to the m x m linear system (I - lambda*G)*c = F with G_(ij) = integral(a..b) b_i(t)*a_j(t) dt, F_i = integral(a..b) b_i(t)*f(t) dt, and y(x) = f(x) + lambda*sum c_i*a_i(x)
Fredholm Equation of the First Kind is Ill-Posed: integral(a..b) K(x, t)*y(t) dt = f(x) with smooth K has a solution iff the Picard condition sum (u_n^T f/sigma_n)**2 < inf holds; solutions are unstable under perturbations of f; regularize by truncated SVD or Tikhonov (minimize norm(K*y - f)**2 + alpha*norm(y)**2)
Wiener-Hopf Method: integral(0..inf) k(x - t)*y(t) dt = f(x) for x > 0 is solved by Fourier transforming, factoring the symbol 1 - K^(w) = G_+(w)*G_-(w) into functions analytic in the upper and lower half-planes (a Riemann-Hilbert problem), and separating terms by Liouville's theorem
Singular Integral Equations: the Cauchy-type equation a*y(x) + (b/(pi*i))*PV integral y(t)/(t - x) dt = f(x) is solved by the Carleman-Muskhelishvili method (Riemann-Hilbert problem); the finite Hilbert transform has an explicit inversion on an interval
Sylvester Equation: A*X + X*B = C has a unique solution X iff A and -B have no common eigenvalue, equivalently (I (x) A + B^T (x) I)*vec(X) = vec(C) is nonsingular; the Bartels-Stewart algorithm solves it in O(n**3) via Schur forms
Lyapunov and Stein Equations: A*X + X*A^T = -Q has the unique solution X = integral(0..inf) e**(A*t)*Q*e**(A^T*t) dt when A is Hurwitz stable (and X is positive definite for Q positive definite); the discrete Stein equation X - A*X*A^T = Q has X = sum_(k>=0) A**k*Q*(A^T)**k when the spectral radius of A is below 1
Algebraic Riccati Equations: the continuous equation A^T*X + X*A - X*B*R**(-1)*B^T*X + Q = 0 has a unique stabilizing solution X = U_2*U_1**(-1) from the stable invariant subspace of the Hamiltonian matrix [[A, -B*R**(-1)*B^T], [-Q, -A^T]] (under stabilizability/detectability); the discrete equation is solved via the symplectic pencil
Quadratic Eigenvalue Problem: (lambda**2*M + lambda*C + K)*x = 0 is linearized as the 2n x 2n generalized eigenproblem [[0, I], [-K, -C]]*[x; lambda*x] = lambda*[[I, 0], [0, M]]*[x; lambda*x], solved by the QZ algorithm; matrix polynomial roots (solvents) satisfy X**2 + A_1*X + A_0 = 0 style equations
Boolean Algebra and Zhegalkin Polynomials: every Boolean function is uniquely a polynomial over F_2 in the variables modulo x**2 = x (algebraic normal form); not x = x + 1, x and y = x*y, x or y = x + y + x*y, x implies y = 1 + x + x*y
Linear Systems over F_2 (XOR-SAT): A*x = b over F_2 is solved by Gaussian elimination in O(n**3/64) with bit packing; it has 0 or 2**(n - rank(A)) solutions; XOR constraints are polynomial-time solvable (Schaefer's dichotomy: affine, bijunctive, Horn, dual-Horn, 0-valid and 1-valid SAT are in P, all other Boolean constraint languages are NP-complete)
SAT Complexity Landmarks: SAT and 3-SAT are NP-complete (Cook-Levin); 2-SAT is solved in linear time by strongly connected components of the implication graph; Horn-SAT is linear by unit propagation; DPLL and CDCL (conflict-driven clause learning) solve industrial instances with millions of variables; random 3-SAT has a satisfiability threshold near clause density 4.267
Cylindrical Algebraic Decomposition: Collins' CAD partitions R**n into cells on which a given family of polynomials has constant signs, giving quantifier elimination over the reals; complexity is doubly exponential in the number of variables (Davenport-Heintz), with lower bounds showing this is inherent for QE
Tarski-Seidenberg Theorem: the projection of a semialgebraic set is semialgebraic, hence every first-order formula over the ordered field of reals is equivalent to a quantifier-free formula (real closed field theory is decidable); the existential theory of the reals is in PSPACE (Canny) and solvable in (s*d)**O(n) time (Basu-Pollack-Roy)
Risch Algorithm: decides whether an elementary function has an elementary antiderivative and computes it (structure theorem: Liouville's theorem and Risch's differential equation); implemented as a decision procedure for indefinite integration; Hermite reduction and the Rothstein-Trager/Lazard-Rioboo-Trager step handle rational functions
Solvability by Radicals as a Decision Problem: given f in Q[x], deciding whether the equation f = 0 is solvable by radicals is possible in polynomial time (Landau-Miller 1985) by testing whether the Galois group is solvable; actual radical expressions can be constructed by Galois-theoretic resolvents
Kovacic's Algorithm: decides whether a second-order homogeneous linear ODE y'' + p*y' + q*y = 0 with rational coefficients has Liouvillian solutions and finds them; Petkovsek's Hyper finds hypergeometric-term solutions of linear recurrences
Implicit Layers and Deep Equilibrium Models: an implicit layer defines its output z* as the solution of z = f_theta(z, x); the forward pass uses a root finder (fixed-point iteration, Anderson acceleration, Broyden's method on g(z) = z - f(z)); the backward pass solves a linear system with the Jacobian: dz*/dtheta = (I - df/dz)**(-1)*(df/dtheta), so dL/dtheta = (dL/dz*)*(I - df/dz)**(-1)*df/dtheta without storing the forward iterations
Well-Posedness of Implicit Layers: the equation z = f(z, x) has a unique solution and the fixed-point iteration converges if f is a contraction in z (Lipschitz constant < 1); monotone operator DEQs (Winston-Kolter) guarantee uniqueness when I - df/dz is positive definite in the symmetric part
Implicit Time Stepping: backward Euler y_(n+1) = y_n + h*f(t_(n+1), y_(n+1)) requires solving G(y) = y - y_n - h*f(t_(n+1), y) = 0 by Newton: (I - h*J_f)*d = -G, then y <- y + d; BDF, Radau and SDIRK methods have the same structure; Newton-Krylov is used when J_f is large and sparse
Shooting Method for Boundary Value Problems: solve y'' = f(x, y, y'), y(a) = alpha, y(b) = beta by finding the initial slope s with F(s) = y(b; s) - beta = 0 (a scalar root-finding problem solved by secant or Newton with variational equations); multiple shooting improves stability
Self-Consistent Field Iteration: Hartree-Fock and Kohn-Sham equations F(P)*C = S*C*eps with P built from C are fixed-point problems P = G(P), accelerated by DIIS/Pulay mixing (Anderson acceleration) and solved with Newton or trust-region methods for robustness
Monotone Calibration by Bisection: when a model output m(theta) is strictly monotone in a scalar parameter (implied volatility from an option price, internal rate of return from cash flows, yield to maturity), solve m(theta) = target by bisection or Brent on a bracket, using Newton only inside the bracket (safeguarded); the implied volatility function has vega > 0 so the root is unique

Integral Equations Table:

| equation | solution |
|---|---|
| **Volterra and Abel equations** | |
| y(x) = 1 + integral(0..x) y(t) dt | y(x) = e**x (differentiate: y' = y, y(0) = 1); Neumann series 1 + x + x**2/2 + ... |
| y(x) = x + integral(0..x) (x - t)*y(t) dt | y'' = y, y(0) = 0, y'(0) = 1, so y(x) = sinh(x) |
| y(x) = f(x) + lambda*integral(0..x) y(t) dt | y(x) = f(x) + lambda*integral(0..x) e**(lambda*(x - t))*f(t) dt (resolvent kernel e**(lambda*(x - t))) |
| y(x) = f(x) + integral(0..x) k(x - t)*y(t) dt | Y(s) = F(s)/(1 - K(s)); y = f + r*f with the resolvent r = L**(-1)(K/(1 - K)) |
| y(x) = cos(x) - integral(0..x) sin(x - t)*y(t) dt | Laplace: Y = s/(s**2 + 1) - Y/(s**2 + 1), so Y = s/(s**2 + 2), y(x) = cos(sqrt(2)*x) |
| Volterra of the first kind integral(0..x) e**(x - t)*y(t) dt = x | differentiate: y(x) + integral(0..x) e**(x - t)*y(t) dt = 1, so y(x) + x = 1, y(x) = 1 - x |
| Abel equation with alpha = 1/2 integral(0..x) y(t)/sqrt(x - t) dt = x | y(x) = (2/pi)*sqrt(x) (since integral(0..x) sqrt(t)/sqrt(x - t) dt = x*B(3/2, 1/2) = pi*x/2) |
| Abel equation general power integral(0..x) y(t)/(x - t)**alpha dt = x**beta | y(x) = Gamma(beta + 1)/(Gamma(beta + alpha)*Gamma(1 - alpha))*x**(beta + alpha - 1) (trial y = C*t**gamma and the Beta integral); alpha = 1/2, beta = 1 gives (2/pi)*sqrt(x) |
| Riemann-Liouville fractional integral | I**alpha f(x) = (1/Gamma(alpha))*integral(0..x) (x - t)**(alpha - 1)*f(t) dt, with the semigroup law I**alpha*I**beta = I**(alpha + beta) and I**alpha x**beta = Gamma(beta + 1)/Gamma(beta + alpha + 1)*x**(beta + alpha); the Abel equation reads Gamma(1 - alpha)*I**(1 - alpha) y = f |
| Renewal equation m(t) = F(t) + integral(0..t) m(t - s) dF(s) | Laplace-Stieltjes: M(s) = F(s)/(1 - f(s)); for exponential interarrival times with rate r, m(t) = r*t |
| **Fredholm equations and kernels** | |
| y(x) = x + lambda*integral(0..1) x*t*y(t) dt | separable kernel x*t: y(x) = 3*x/(3 - lambda) for lambda != 3 (lambda = 3 is the characteristic value; then the equation is solvable only when the right side is orthogonal to t, which fails for f = x) |
| Kernel min(x, t) on [0, 1] | y(x) = lambda*integral(0..1) min(x, t)*y(t) dt is equivalent to -y'' = lambda*y with y(0) = 0, y'(1) = 0; characteristic values lambda_n = ((n - 1/2)*pi)**2, eigenfunctions sin((n - 1/2)*pi*x) |
| Green's function reformulation | the boundary value problem -(p*y')' + q*y = f with homogeneous boundary conditions is y(x) = integral G(x, t)*f(t) dt with a symmetric Green's kernel G; eigenproblems become Fredholm eigenproblems with real characteristic values |
| Resolvent kernel for a separable kernel | R(x, t; lambda) = sum a_i(x)*(I - lambda*G)**(-1)_(ij)*b_j(t) (exists for lambda not a characteristic value) |
| Fredholm alternative | either (I - lambda*K)*y = f has a unique solution for every f, or (I - lambda*K)*y = 0 has nontrivial solutions and (I - lambda*K)*y = f is solvable iff f is orthogonal to the nullspace of the adjoint |
| Hilbert-Schmidt theorem | for symmetric square-integrable K, every function of the form integral K(x, t)*g(t) dt expands in the eigenfunctions of K, and the characteristic values are real with finite multiplicity |
| Fredholm determinant | D(lambda) = exp(-sum_(n>=1) lambda**n*tr(K**n)/n) is entire in lambda for trace-class K and its zeros are the characteristic values; resolvent = Fredholm minor/determinant |
| Nystrom method | discretize the integral by a quadrature rule with nodes t_j and weights w_j: y_i = f(x_i) + lambda*sum_j w_j*K(x_i, t_j)*y_j, an n x n linear system; convergence is as fast as the quadrature (spectral for smooth K on Gauss-Legendre) |
| Galerkin and collocation methods | expand y in a basis and impose orthogonality (Galerkin) or equality at points (collocation) to turn integral equations into linear systems |
| Picard iteration for nonlinear Volterra equations | y_(n+1)(x) = f(x) + integral(a..x) K(x, t, y_n(t)) dt converges for Lipschitz K on short enough intervals (globally for Volterra, with factorial convergence) |
| Hammerstein equation y(x) = f(x) + integral K(x, t)*g(t, y(t)) dt | solved by fixed-point (Banach) iteration when the Lipschitz constant of g times norm(K) is below 1, or by Newton and Nystrom discretization |
| Lippmann-Schwinger equation psi = phi + G_0*V*psi | a Fredholm equation of the second kind for scattering; solved by Born series psi = sum (G_0*V)**n*phi when norm(G_0*V) < 1 |
| Integral equation for the heat kernel | u(x, t) = integral G(x - y, t)*u_0(y) dy with G(x, t) = e**(-x**2/(4*k*t))/sqrt(4*pi*k*t) (convolution solution of u_t = k*u_xx) |

Matrix, Boolean & Differential Equation Table:

| equation or problem | solution and condition |
|---|---|
| **Matrix equations** | |
| A*X = B | X = A**(-1)*B for invertible A; in general X = A^+*B + (I - A^+*A)*W when consistent (A*A^+*B = B) |
| A*X*B = C | X = A**(-1)*C*B**(-1) for invertible A, B; general solution A^+*C*B^+ + W - A^+*A*W*B*B^+ when consistent |
| A*X + X*B = C (Sylvester) | unique iff spec(A) and spec(-B) are disjoint; vec(X) = (I (x) A + B^T (x) I)**(-1)*vec(C); Bartels-Stewart O(n**3) |
| A*X - X*A = B (commutator equation) | solvable only if tr(B) = 0 (take the trace); for diagonalizable A solvable iff B has zero diagonal in an eigenbasis of A |
| A*X + X*A^T = -Q (Lyapunov) | X = integral(0..inf) e**(A*t)*Q*e**(A^T*t) dt for stable A; X symmetric positive definite iff Q is (Lyapunov stability theorem) |
| Stein equation X - A*X*A^T = Q | X = sum_(k>=0) A**k*Q*(A^T)**k for spectral radius of A below 1 |
| Continuous algebraic Riccati equation A^T*X + X*A - X*B*R**(-1)*B^T*X + Q = 0 | stabilizing solution X = U_2*U_1**(-1) from the stable invariant subspace [U_1; U_2] of the Hamiltonian [[A, -B*R**(-1)*B^T], [-Q, -A^T]]; gives the LQR gain K = R**(-1)*B^T*X |
| Scalar Riccati a*x**2 + 2*b*x + c = 0 | the 1 x 1 case of the algebraic Riccati equation is a quadratic with roots (-b +- sqrt(b**2 - a*c))/a |
| Discrete algebraic Riccati equation | X = A^T*X*A - A^T*X*B*(R + B^T*X*B)**(-1)*B^T*X*A + Q, solved by the symplectic eigenproblem or the doubling algorithm (SDA); gives the discrete LQR gain |
| Matrix square root X**2 = A | principal root exists iff A has no eigenvalues on the closed negative real axis (except semisimple zero); Newton/Denman-Beavers iteration X_(k+1) = (X_k + A*X_k**(-1))/2 converges quadratically to it |
| Matrix sign function | sign(A) = A*(A**2)**(-1/2); Newton iteration X_(k+1) = (X_k + X_k**(-1))/2 converges quadratically; used to solve Sylvester, Lyapunov and Riccati equations and for spectral projectors (I + sign(A))/2 |
| Matrix exponential equation e**X = A | X = log(A) (principal) for A with no eigenvalues on the closed negative axis; inverse scaling and squaring computes it; for X skew-symmetric, e**X is orthogonal |
| Cayley transform | Q = (I - S)*(I + S)**(-1) is orthogonal for every skew-symmetric S (I + S is always invertible) |
| Orthogonal Procrustes problem | min over orthogonal Omega of norm(A*Omega - B)_F is attained at Omega = U*V^T where B^T*A = U*S*V^T is the SVD |
| Polar decomposition equation A = Q*P | P = (A^T*A)**(1/2), Q = A*P**(-1) orthogonal; Q = U*V^T from the SVD A = U*S*V^T |
| Generalized eigenproblem A*x = lambda*B*x | roots of det(A - lambda*B) = 0; QZ algorithm; reduces to a standard problem B**(-1)*A when B is invertible; symmetric-definite case via Cholesky of B |
| Quadratic eigenvalue problem (lambda**2*M + lambda*C + K)*x = 0 | 2n eigenvalues via the companion linearization; with M, C, K symmetric and M positive definite the eigenvalues come in complex-conjugate pairs |
| Nonlinear matrix equation X + A^T*X**(-1)*A = Q | has a unique positive definite solution for Q > 0 under mild conditions on A; solved by the fixed-point iteration X_(k+1) = Q - A^T*X_k**(-1)*A |
| Matrix polynomial equation X**2 + A_1*X + A_0 = 0 (quadratic matrix equation) | solvents correspond to invariant subspaces of the block companion pencil; the dominant solvent is found by Newton or Bernoulli iteration; QBD Markov chains use the minimal nonnegative solution |
| Linear matrix inequalities | find X >= 0 with A*X + X*A^T < 0 (Lyapunov LMI) or S = [[A, B], [B^T, C]] >= 0; solved by semidefinite programming (interior point), Schur complement turns C - B^T*A**(-1)*B >= 0 into a linear condition |
| Idempotent and involutory matrices | P**2 = P: eigenvalues 0, 1, rank(P) = tr(P); Q**2 = I: eigenvalues +-1; the reflection I - 2*u*u^T (norm(u) = 1) is orthogonal and involutory |
| Nilpotent and unipotent equations | N**k = 0 implies (I - N)**(-1) = I + N + ... + N**(k-1); log(I + N) = N - N**2/2 + ... terminates |
| Normal equations in matrix form for multivariate regression | minimize norm(X*B - Y)_F**2: B = (X^T*X)**(-1)*X^T*Y; ridge B = (X^T*X + lambda*I)**(-1)*X^T*Y; kernel ridge A = (K + lambda*I)**(-1)*Y |
| **Boolean algebra, XOR systems and SAT-style solving** | |
| De Morgan's laws | not(a and b) = (not a) or (not b); not(a or b) = (not a) and (not b); distributivity a and (b or c) = (a and b) or (a and c), a or (b and c) = (a or b) and (a or c) |
| Absorption and consensus | a or (a and b) = a; a and (a or b) = a; (a and b) or (not a and c) or (b and c) = (a and b) or (not a and c) |
| Zhegalkin form of or | x or y = x + y + x*y over F_2 |
| Zhegalkin form of implication | x implies y = 1 + x + x*y over F_2 |
| Zhegalkin form of the majority function | maj(x, y, z) = x*y + y*z + z*x over F_2 |
| Clauses as polynomial equations over F_2 | (a or b) = 0 means (1 + a)*(1 + b) = 0 for the negation; the clause (a or not b or c) is satisfied iff (1 + a)*b*(1 + c) = 0 is false, i.e. 1 + (1 + a)*b*(1 + c) = 1; a Boolean SAT instance is a system of polynomial equations over F_2 with x_i**2 + x_i = 0 |
| Field equations | over F_2 the ideal <x**2 + x> forces x in {0, 1}; adding the field equations to a polynomial system turns Groebner/Nullstellensatz solving into Boolean satisfiability |
| XOR system example x + y = 1, y + z = 0, x + z = 1 over F_2 | rank 2 (the third equation is the sum of the first two plus 0 = 0), so 2**(3 - 2) = 2 solutions: (1, 0, 0) and (0, 1, 1) |
| Inconsistent XOR system x + y = 1, y + z = 1, x + z = 1 over F_2 | summing all three gives 0 = 1: no solution (rank of A is 2 but rank of [A \| b] is 3) |
| XOR-SAT with Gaussian elimination | eliminate over F_2 with bit rows; parity constraints with n variables in O(n**3/64); counting solutions 2**(n - rank) if consistent |
| Cryptanalysis by linearization (XL algorithm) | multiply quadratic equations by monomials to obtain more linear equations than monomials, then solve linearly over F_2; Groebner bases (F4/F5) solve the multivariate quadratic problem when the system is overdetermined |
| Boolean Groebner basis example over F_2 | the system x*y = 1, x + y = 0 gives (with x = y) x**2 = 1 so x = 1: solution x = y = 1 |
| SAT as an integer or pseudo-Boolean program | clause (l_1 or ... or l_k) becomes sum of literals >= 1 with literal x or 1 - x; LP relaxations and cutting planes give bounds |
| Resolution and DPLL | resolving (A or x) and (B or not x) gives (A or B); DPLL branches on a variable with unit propagation and pure-literal elimination; CDCL adds clause learning from conflicts |
| 2-SAT by implication graph | clause (a or b) gives edges not a -> b and not b -> a; satisfiable iff no variable lies in the same strongly connected component as its negation; linear time (Aspvall-Plass-Tarjan) |
| Horn-SAT by unit propagation | start with all variables false, repeatedly set forced variables true; unsatisfiable iff a clause with only negative literals is violated; linear time |
| Counting solutions (#SAT) and Boolean quantifiers | #SAT is #P-complete; QBF (quantified Boolean formulas) is PSPACE-complete |
| **ODE and PDE solving pointers** | |
| First-order linear ODE y' + p(x)*y = q(x) | y = e**(-P(x))*(integral q(x)*e**(P(x)) dx + C) with P = integral p dx |
| Separable ODE y' = f(x)*g(y) | integral dy/g(y) = integral f(x) dx + C (plus constant solutions g(y) = 0) |
| Bernoulli ODE y' + p*y = q*y**n | u = y**(1 - n) gives the linear equation u' + (1 - n)*p*u = (1 - n)*q |
| Riccati ODE y' = q_0 + q_1*y + q_2*y**2 | substitution y = -u'/(q_2*u) gives the linear second-order equation q_2*u'' - (q_2' + q_1*q_2)*u' + q_2**2*q_0*u = 0; with one known solution y_1 the substitution y = y_1 + 1/v gives a linear first-order equation |
| Exact equation M*dx + N*dy = 0 | solvable by a potential F with F_x = M, F_y = N iff M_y = N_x; integrating factor mu(x) = exp(integral (M_y - N_x)/N dx) when that expression depends only on x |
| Constant-coefficient linear ODE a_n*y**(n) + ... + a_0*y = 0 | solutions e**(r*x) for characteristic roots r (with x**k*e**(r*x), k < multiplicity, for repeated roots); complex roots a +- i*b give e**(a*x)*cos(b*x), e**(a*x)*sin(b*x) |
| Euler-Cauchy equation x**2*y'' + a*x*y' + b*y = 0 | y = x**r with the indicial equation r*(r - 1) + a*r + b = 0; repeated root gives x**r*ln(x); complex roots a +- i*b give x**a*cos(b*ln x), x**a*sin(b*ln x) |
| Variation of parameters y'' + p*y' + q*y = g | y_p = -y_1*integral(y_2*g/W) dx + y_2*integral(y_1*g/W) dx with Wronskian W = y_1*y_2' - y_1'*y_2 |
| Undetermined coefficients | for forcing g = P(x)*e**(a*x)*cos(b*x) (or sin) try x**s*Q(x)*e**(a*x)*(cos, sin) with s the multiplicity of a + i*b as a characteristic root |
| Laplace-transform method for ODEs | transform, solve the algebraic equation Y(s) = (initial-condition polynomial + G(s))/P(s), invert with partial fractions (see the Laplace and partial-fraction catalogs) |
| Series solution at an ordinary point | y = sum a_n*(x - x_0)**n gives a recurrence for a_n from the ODE; at a regular singular point use Frobenius y = x**r*sum a_n*x**n with indicial equation |
| Systems of linear ODEs y' = A*y | y(t) = e**(A*t)*y(0) = sum c_i*e**(lambda_i*t)*v_i for diagonalizable A; Jordan blocks add polynomial factors |
| Wave equation (d'Alembert) u_tt = c**2*u_xx | u(x, t) = f(x - c*t) + g(x + c*t); with initial data u(x, 0) = phi, u_t(x, 0) = psi: u = (phi(x - c*t) + phi(x + c*t))/2 + (1/(2*c))*integral(x - c*t..x + c*t) psi |
| Heat equation u_t = k*u_xx on the line | u(x, t) = integral e**(-(x - y)**2/(4*k*t))/sqrt(4*pi*k*t)*u_0(y) dy; on [0, L] with Dirichlet data u = sum b_n*e**(-k*(n*pi/L)**2*t)*sin(n*pi*x/L) |
| Laplace/Poisson equation | Delta u = f solved by Green's function G (u = G * f), separation of variables in rectangles/discs, or FFT/multigrid/CG numerically |
| Method of characteristics for first-order PDEs F(x, y, u, p, q) = 0 | solve the characteristic ODEs dx/ds = F_p, dy/ds = F_q, du/ds = p*F_p + q*F_q, dp/ds = -F_x - p*F_u, dq/ds = -F_y - q*F_u |
| Method of lines | discretize space, giving an ODE system y' = F(y); stiff problems use implicit solvers where each step solves a nonlinear equation by Newton-Krylov |

Symbolic Solving Algorithms and ML/Engineering Solvers Table:

| problem or algorithm | method, guarantee or complexity |
|---|---|
| **Symbolic and decision procedures** | |
| Real root isolation for integer polynomials | Descartes/Vincent-Collins-Akritas bisection or continued-fraction methods and Sturm sequences isolate all real roots; near-optimal bit complexity O~(n**3 + n**2*tau) for degree n and coefficient bitsize tau (Sagraloff-Mehlhorn) |
| Quantifier elimination example | exists x: a*x**2 + b*x + c = 0 is equivalent to the quantifier-free formula b**2 - 4*a*c >= 0 (for a != 0) or (a = 0 and (b != 0 or c = 0)) over R |
| CAD for projection | project polynomials by discriminants, resultants and leading coefficients (Collins-McCallum-Brown projection), lift cell by cell; the number of cells grows doubly exponentially in the number of variables |
| Grigoriev's bound for the existential theory | deciding exists x in R**n with s polynomials of degree at most d satisfying sign conditions takes (s*d)**O(n) time (Basu-Pollack-Roy), compared with doubly exponential for CAD |
| Real closed field facts | Tarski: the first-order theory of (R, +, *, <, 0, 1) is decidable and admits quantifier elimination; the theory of (Z, +, *) is undecidable (Goedel), of (Z, +, <) decidable (Presburger) |
| Risch decision example | integral e**(x**2) dx and integral sin(x)/x dx are not elementary (Liouville/Risch), while integral x*e**(x**2) dx = e**(x**2)/2 is |
| Solvable-by-radicals decision example | x**5 - 4*x + 2 has Galois group S_5: not solvable; x**5 - 2 has Galois group F_20: solvable; x**4 - 4*x**3 + ... classification via the resolvent cubic |
| Computing Galois groups | Stauduhar's method with resolvents, Dedekind's theorem on factorization patterns mod primes (cycle types), and p-adic/numerical root methods; degrees in the dozens are handled in practice |
| Integer linear programming | integer programming is NP-complete; Lenstra's algorithm is polynomial for fixed dimension; lattice methods (LLL, Hermite/Smith normal forms) solve integer linear systems |
| Wu's characteristic set method | transforms a polynomial system into triangular form (Ritt-Wu), used for automatic geometry theorem proving; complements Groebner bases |
| Hilbert's tenth problem over other rings | undecidable over Z (and over the rings of integers of many number fields), decidable over C and R, open over Q |
| Decision for linear ODEs/recurrences | Kovacic (Liouvillian solutions of second-order ODEs), Petkovsek (hypergeometric solutions of recurrences), Abramov (rational solutions), Zeilberger (creative telescoping for definite sums) |
| Polynomial identity proving by Groebner bases | f vanishes on V(I) iff 1 is in the ideal <I, 1 - t*f> (Rabinowitsch), decided by a Groebner basis computation |
| **Machine-learning and engineering solvers** | |
| Deep equilibrium model forward pass | find z* with z* = f_theta(z*, x) by Anderson-accelerated fixed-point iteration or Broyden's method on g(z) = z - f_theta(z, x); stop when the relative residual norm(g)/norm(z) is below tolerance |
| Deep equilibrium backward pass | u^T = (dL/dz*)*(I - df/dz)**(-1) solved by a second fixed-point/Krylov iteration u = u*(df/dz) + dL/dz* using vector-Jacobian products; then dL/dtheta = u*(df/dtheta) |
| Implicit function theorem for implicit layers | if G(z, theta) = 0 defines z*(theta) and dG/dz is invertible then dz*/dtheta = -(dG/dz)**(-1)*(dG/dtheta); applies to optimization layers (differentiating KKT conditions) and ODE-solver layers |
| Optimization layers (OptNet) | differentiate the solution of a QP by solving the linear KKT system with the right-hand side perturbations; cost one factorization shared between forward and backward |
| Neural ODE adjoint | the adjoint state a(t) = dL/dz(t) solves a' = -a^T*df/dz backward in time, so gradients need constant memory in depth at the cost of a second ODE solve |
| Newton's method for implicit time stepping | per step solve (I - h*J_f)*d = -(y - y_n - h*f(y)); reuse the Jacobian (simplified Newton) or use matrix-free Newton-Krylov with preconditioning |
| Newton-Krylov in physics solvers | inexact Newton with GMRES and Jacobian-free products; typical tolerances eta_k = 0.1 (Eisenstat-Walker forcing) giving superlinear convergence |
| Implied volatility by Newton with safeguard | Newton with vega: sigma_(k+1) = sigma_k - (C(sigma_k) - C_mkt)/vega(sigma_k), clamped to a bracket; fallback to bisection/Brent when vega is tiny; initial guess sigma ~ sqrt(2*pi/T)*C/S (Brenner-Subrahmanyam for at-the-money options) |
| Internal rate of return | NPV(r) = sum CF_t/(1 + r)**t = 0 is a polynomial in 1/(1 + r); by Descartes' rule it has a unique positive root when the cash flows change sign once; solved by bracketing and Brent/Newton |
| Yield to maturity of a bond | price = sum c/(1 + y)**t + F/(1 + y)**T is strictly decreasing in y, so the root is unique; Newton from the coupon-rate guess converges in a few steps |
| Kepler's equation | M = E - e*sin(E) is strictly monotone in E for 0 <= e < 1; solve by Newton from E_0 = M + e*sin(M) (or by a series in e, or Halley) |
| Diode circuit and Lambert W | the series diode-resistor circuit I = I_s*(e**(V_d/V_T) - 1) with V_s = V_d + I*R has the closed form via the Lambert W function: V_d = V_s + I_s*R - V_T*W((I_s*R/V_T)*e**((V_s + I_s*R)/V_T)) |
| Power-flow equations | nonlinear balance equations P_i = sum V_i*V_j*(G_ij*cos(theta_ij) + B_ij*sin(theta_ij)) solved by Newton-Raphson (or fast decoupled) with sparse LU |
| Self-consistent field (Hartree-Fock/DFT) | fixed-point iteration on the density matrix with DIIS (Pulay) acceleration, equivalent to Anderson acceleration; Newton and trust-region (second-order SCF) for hard cases |
| Kernel ridge regression | alpha = (K + lambda*I)**(-1)*y by Cholesky or conjugate gradient; prediction f(x) = k(x)^T*alpha |
| Logistic regression by Newton/IRLS | w <- w - (X^T*W*X + lambda*I)**(-1)*(X^T*(p - y) + lambda*w) with W = diag(p*(1 - p)), the iteratively reweighted least squares step; converges quadratically for regularized problems |
| Gaussian process posterior | mean m = K_*^T*(K + sigma**2*I)**(-1)*y and covariance K_** - K_*^T*(K + sigma**2*I)**(-1)*K_* via a Cholesky factorization of K + sigma**2*I |
| PageRank as a linear system | x = alpha*P*x + (1 - alpha)*v, i.e. (I - alpha*P)*x = (1 - alpha)*v, solved by power iteration with contraction rate alpha, or by Gauss-Seidel/Krylov |
| Stationary distribution of a Markov chain | pi*P = pi with sum pi_i = 1: solve (P^T - I)*pi = 0 augmented with the normalization row, or use the fundamental matrix Z = (I - P + 1*pi)**(-1); convergence rate of power iteration is the second eigenvalue modulus |
| Bellman fixed point | V = T(V) with (T V)(s) = max_a (r(s, a) + gamma*sum_s' P(s'\|s, a)*V(s')) is a gamma-contraction in the sup norm: value iteration converges geometrically, policy iteration is Newton's method on the Bellman equation |
| Temperature calibration of a softmax | find T with entropy(softmax(z/T)) = H* (monotone in T): bisection or Newton on log T; the same pattern calibrates a temperature to match a target probability |
| Sinkhorn fixed point | u = a/(K*v), v = b/(K^T*u) converge linearly (Hilbert-metric contraction) to the scaling vectors of entropic optimal transport |
| Expectation-maximization as a fixed-point iteration | theta_(k+1) = M(theta_k) with M the EM map; converges linearly with rate given by the fraction of missing information; accelerated by Aitken or SQUAREM |
| Kalman filter steady state | the stationary covariance P solves the discrete algebraic Riccati equation P = A*P*A^T - A*P*C^T*(C*P*C^T + R)**(-1)*C*P*A^T + Q |
| Bisection for monotone calibration | if m(theta) is monotone and continuous the root of m(theta) = target is found to tolerance eps in ceil(log2((theta_hi - theta_lo)/eps)) evaluations, independent of smoothness; combine with Newton for speed |
| Poisson equation by FFT | for periodic boundary conditions, Delta u = f becomes -k**2*u^(k) = f^(k), solved by one FFT, a division, and an inverse FFT in O(n log n) |
| Multigrid for A*x = b | smoothing (Gauss-Seidel/Jacobi) plus coarse-grid correction: V-cycle reduces the error by a constant factor per cycle independent of the mesh size, total cost O(n) |
| Solving normal equations by Cholesky versus QR | Cholesky of A^T*A costs n**3/3 + m*n**2 flops but squares the condition number; Householder QR costs 2*m*n**2 - 2*n**3/3 and is backward stable; SVD is the most robust |
| Regularized least squares via augmentation | min norm(A*x - b)**2 + lambda*norm(x)**2 equals the least-squares problem with the stacked matrix [A; sqrt(lambda)*I] and right-hand side [b; 0] |
| Proximal and ADMM subproblem solutions | each ADMM step is a linear solve (quadratic term), a proximal map (soft-threshold, projection, SVT), and a dual update; factor A^T*A + rho*I once and reuse the Cholesky factor |

==== FALLBACK AND APPROXIMATION METHODS: SOLVE ====

Fallback Diagnosis - Which Solver Fills Which Gap (spot-checked in pure Python):

| situation | fallback |
|---|---|
| **Classify the equation first** | |
| Scalar f(x)=0, f continuous, sign change known | bracketing hybrid (Brent, Chandrupatla, TOMS 748, ITP): never fails to converge, superlinear on smooth f; use when derivatives are unavailable or f is noisy |
| Scalar f smooth, f' cheap, good start | Newton, Halley or Householder with a safeguard bracket (rtsafe pattern): quadratic or cubic order, falls back to bisection when a step leaves the bracket |
| Scalar, need ALL roots in an interval with a proof | interval Newton with Moore-Skelboe bisection or Chebyshev proxy rootfinding: returns disjoint boxes each containing exactly one root or none |
| Polynomial of degree n, floating-point roots wanted | n <= 3: closed form with Citardauq form; 4 <= n <= 50: companion eigenvalues plus Newton polishing; n large or clustered: Aberth-Ehrlich or MPSolve with a priori inclusion discs |
| Polynomial with integer coefficients, real roots only | Descartes/VCA or Sturm isolation with exact rationals, then refine each isolating interval by Newton-bisection hybrid |
| Square nonlinear system F(x)=0, n unknowns | Newton with line search or trust region; Jacobian expensive: Broyden or JFNK; start far from root: homotopy continuation |
| Overdetermined or noisy F(x)=0 | Gauss-Newton or Levenberg-Marquardt on 0.5*norm(F)**2, report the residual: a nonzero minimum means no solution exists |
| Polynomial system | n small and total degree <= 10: homotopy continuation (total-degree or polyhedral); exact answer needed: Groebner (F4 or F5 with modular lifting) or resultants; real solutions in a box: subdivision with Krawczyk |
| Linear A*x=b, dense, n <= 2000 | LU with partial pivoting, condition estimate; SPD: Cholesky; rank-deficient: column-pivoted QR or SVD |
| Linear, sparse and large | SPD: CG with IC or AMG; general: GMRES(m) or BiCGSTAB with ILU or AMG; symmetric indefinite: MINRES or SYMMLQ |
| Linear, ill-conditioned or noisy right side | regularize (Tikhonov, TSVD, LSQR early stopping); never trust a solve whose cond*u > 1 |
| Transcendental scalar with a closed form via a special function | Lambert W, Kepler series, Bring radical, elliptic or hypergeometric representation, then refine by Newton on the original equation |
| Equation holds only over integers or residues | LLL lattice reduction, Hensel lifting, CRT recombination, p-adic Newton |
| Quantities the exact solver must still return | residual, backward error, forward error bound cond*backward, certificate (interval, Sturm count, Smale alpha) |
| **Measured order checks (200-digit decimal, f = x**3 - 2*x - 5, root 2.0945514815...)** | |
| Newton order check | error exponents log(e_(k+1))/log(e_k) = 2.21, 2.11, 2.05, 2.03 -> 2 |
| Halley order check | 3.59, 3.18, 3.06 -> 3 |
| Secant order check | 1.56, 1.71, 1.62, 1.64, 1.62 -> phi = 1.618 |
| Newton at double root (x-1)**2*(x+2) | error ratio 0.52, 0.511, 0.506, 0.503 -> 1/2 (linear); with multiplicity factor 2*f/f' the exponents 2.53, 2.21, 2.09 -> 2 |
| Steffensen check | exponents 0.95, 1.34, 1.43 on the first steps from 2.0 and rising toward 2: the derivative-free quadratic order is only asymptotic and needs a start with abs(f') * abs(e0) small |
| Aberth check on x**10 - 1, start on a circle radius 0.9 | max residual 7.8e-1, 8.1e-3, 8.3e-9, 7.2e-16, 4.5e-16: cubic order (each step squares then cubes the residual) until the rounding floor |
| Broyden check on x**2+y**2=4, x*y=1 from (2,0.4) | residual norm 2e-2, 1e-3, 6e-6, 7e-8, 1e-9, 5e-14, 2e-16: superlinear (ratio of consecutive log residuals rising) with ONE Jacobian evaluation in total |
| Wilkinson polynomial prod(x-k), k=1..20 | condition number of the root 15 is 5.0e13 (sum abs(a_i)*15**i / (15*abs(p'(15)))); a perturbation 2**-23 of the x**19 coefficient moves root 15 off the real axis; coefficients are the ill-conditioned representation, not the roots |
| Mixed-precision refinement check, Hilbert 4 with 24-bit LU | error 4.4e-4, 3.9e-8, 3.7e-12, then stalls near 3e-13 (the double-precision residual floor): gain per step about 1/(cond*u_low) as theory states |
| Mixed-precision refinement failure, Hilbert 8 with 24-bit LU | error 5.2, 4.9, 5.2, 5.4, 5.7, 6.0: cond*u_low > 1 so the iteration diverges; switch to a higher-precision factorization or GMRES-IR |

Scalar Root Finding - Bracketing Methods That Beat Bisection:

| method | algorithm, order, cost, failure |
|---|---|
| **Dekker-Brent family** | |
| Dekker method | keep bracket [a,b] with b the best iterate; try secant from (b, previous b), accept it only if between b and the midpoint, else bisect; order 1.618 when it works but can need O(n**2) steps when the secant step is tiny and repeated (n = bisection step count); Brent repairs this |
| Brent method (zeroin/fzero) | Dekker plus inverse quadratic interpolation through three points and a rule: accept the interpolation only if the step shrinks below half of the step before last, otherwise bisect; worst case (n+1)**2 evaluations with n = bisection count, typical order about 1.84 (IQI) and 1.62 (secant); one evaluation per step; tolerance 2*eps*abs(b) + 0.5*tol |
| Brent minimization companion | same safeguarding with parabolic steps for argmin; use only when the equation is a stationarity condition of an available objective |
| Bus-Dekker no-stall guard | after k=5 consecutive steps that fail to halve the bracket, force one bisection; guarantees at most about 2*log2((b-a)/tol) steps overall |
| **Modern bracketing hybrids** | |
| Chandrupatla method | at each step compute xi=(b-a)/(c-b), phi=(fa-fb)/(fc-fb) and use IQI only if phi**2 < xi and (1-phi)**2 < 1-xi, else bisection; fewer evaluations than Brent on flat or multiple roots; same one evaluation per step; used in modern vectorized libraries |
| TOMS 748 (Alefeld-Potra-Shi) | cubic and quadratic inverse interpolation plus double-length secant steps, asymptotic efficiency index 1.6686 per evaluation (Brent about 1.62); bracket always shrinks by factor at least 1/2 every 2 evaluations at worst; best default when f is smooth and expensive |
| ITP (interpolate, truncate, project) | regula falsi step x_f, truncate toward the midpoint by delta = k1*(b-a)**k2, project into the minmax interval of radius r_k = eps*2**(n_half + n0 - k) - (b-a)/2; worst case n_half + n0 evaluations (bisection optimum plus n0 = 0 or 1), average case superlinear order up to 1.618 on smooth f; defaults k1 = 0.2/(b-a), k2 = 2, n0 = 1 |
| Illinois algorithm (fallback) | regula falsi that halves the retained endpoint value when the same side is kept twice; order 3**(1/3) = 1.442 per evaluation (textbook; the measured per-step exponents are noisy at 1.0 to 1.9 over 14 steps in 200-digit arithmetic); never gets one-sided stuck |
| Pegasus method | like Illinois but scales the retained value by f_b/(f_b + f_c); order about 1.642 per evaluation; Anderson-Bjorck scales by 1 - f_c/f_b (or 1/2 if not positive) with order about 1.7 |
| Ridders method | evaluate midpoint, fit exponential factor e**(Q*x) to make the points linear, x_new = x_m + (x_m - x_a)*sign(f_a - f_b)*f_m / sqrt(f_m**2 - f_a*f_b); order sqrt(2) = 1.414 per evaluation, 2 evaluations per step, bracket maintained |
| Regula falsi stall diagnosis | one endpoint never moves and the error decays like a geometric sequence with ratio f'(r)*(b-r)/(...); the fix is Illinois, Pegasus or ITP; detect by two consecutive same-side updates |
| Inverse quadratic interpolation (IQI) | x = a*fb*fc/((fa-fb)*(fa-fc)) + b*fa*fc/((fb-fa)*(fb-fc)) + c*fa*fb/((fc-fa)*(fc-fb)); order 1.839 (root of t**3 = t**2 + t + 1); fails when two f values coincide (division by zero) so Brent guards it |
| Muller method | quadratic through three points, pick the root nearer the newest iterate, order 1.839 (same polynomial), complex arithmetic gives complex roots from real starts; good for polynomial roots near the real axis with no derivatives |
| Sidi generalized secant | uses k+1 previous points and the derivative of the interpolating polynomial; order the positive root of t**(k+1) = t**k + ... + 1, tends to 2 as k grows; k = 2 gives order 1.839 |
| Bracket expansion by geometric growth | if no sign change is known, step out by factor 1.6 from a start until sign flips (Numerical Recipes zbrac); fails on even-multiplicity roots (no sign change), then minimize f**2 or use derivatives |
| Stopping rules for bracketing | stop when b - a <= 2*eps*abs(x) + tol and report the bracket not the point; never use abs(f) < tol alone on badly scaled f; for multiple roots of multiplicity m the achievable accuracy is about eps**(1/m) |
| Safeguarded Newton (rtsafe) | take the Newton step if it stays inside the bracket and shrinks at least half the previous step, else bisect; keeps quadratic order near simple roots and the bisection guarantee |

Scalar Root Finding - Open and High-Order Methods:

| method | algorithm, order, cost, failure |
|---|---|
| **Derivative-based** | |
| Halley rational iteration | x - 2*f*f'/(2*f'**2 - f*f''); cubic, efficiency index 3**(1/3) = 1.442 per evaluation of (f,f',f''), better than Newton 2**(1/2) = 1.414 only when f'' is cheap; breaks when 2*f'**2 = f*f'' |
| Householder family | x_(k+1) = x_k + d*(1/f)**(d-1) / (1/f)**(d) (derivatives of the reciprocal) has order d+1; d=1 Newton, d=2 Halley, d=3 quartic; cost grows with d derivatives so d = 2 or 3 is the practical limit in double precision because the Taylor derivatives lose digits |
| Chebyshev method | x - (f/f')*(1 + 0.5*f*f''/f'**2); cubic, needs f'' but no division by the Halley denominator; useful when 2*f'**2 - f*f'' may vanish |
| Super-Halley and Ostrowski-King | Ostrowski: y = x - f/f', x_new = y - f(y)/f'(x) * f(x)/(f(x) - 2*f(y)); fourth order with 3 evaluations (f(x), f'(x), f(y)): efficiency 4**(1/3) = 1.587 per evaluation, the Kung-Traub optimal bound for 3 evaluations |
| Kung-Traub optimality conjecture | any multipoint method using n evaluations per step without memory has order at most 2**(n-1); Ostrowski (n=3) and Jarratt (n=3) reach 4, King's family reaches 8 with 4 evaluations |
| Newton with multiplicity | x - m*f/f' restores order 2 when m known; unknown m: apply Newton to u = f/f' (simple root) or estimate m from m ~ 1/(1 - e_(k+1)/e_k); measured ratio 0.5 at a double root, order 2.1 after the factor |
| Schroder iteration | x - f*f'/(f'**2 - f*f''): Newton on f/f', quadratic order at roots of unknown multiplicity |
| Newton basin diagnosis | the basin is fractal for polynomials of degree >= 3 (cubic z**3 - 1 has three interlaced basins); starts near a critical point of f give huge steps; use damped Newton x - t*f/f' with t halving until abs(f) decreases |
| Newton in extended precision | when the root is a cluster or abs(f') ~ eps, perform evaluation and division in double-double: error then limited by the extended precision not cond*eps |
| **Derivative-free** | |
| Steffensen method | x - f**2/(f(x+f) - f) (Aitken delta-squared on the Picard map x - f); quadratic order with 2 evaluations (efficiency 1.414); needs abs(f(x))*abs(f'(x)) small relative to 1, otherwise diverges: measured exponent only 0.95 on the first steps from 2.0 |
| Traub-Steffensen with parameter | x - f/f[x, x + beta*f]; keeps order 2 and widens the convergence set; the parameter beta ~ -1/f' removes the divergence of the classic form |
| Secant with memory | x_(k+1) = x_k - f_k*(x_k - x_(k-1))/(f_k - f_(k-1)); order 1.618, efficiency 1.618 > Newton 1.414 per evaluation when f' costs as much as f; breakdown when f_k = f_(k-1) (flat) or catastrophic cancellation near convergence: stop when abs(x_k - x_(k-1)) < sqrt(eps)*abs(x_k) and polish |
| Newton with finite-difference slope | h = sqrt(eps)*max(1, abs(x)) gives about 8 digits of f' and order about 1.5 to 2; h too small gives cancellation, too large gives linear convergence |
| Complex-step Newton | f'(x) = Im f(x + i*h)/h with h = 1e-30 has no cancellation; works when f is analytic and implemented without abs, comparisons or conjugates; gives true quadratic order without hand derivatives |
| Fixed-point acceleration (Aitken, Wynn epsilon, Anderson depth 1) | for x = g(x) with abs(g') < 1 the delta-squared step x - (dx)**2/(d2x) turns linear order into quadratic; fails when g' near 1 (log-type convergence) |
| Convergence-order estimator | p ~ log(abs(e_(k+1)/e_k))/log(abs(e_k/e_(k-1))) from iterates, using the last iterate as the proxy for the root; reliable only above the noise floor sqrt(eps) in e |
| Efficiency index law | EI = p**(1/c) with c evaluations per step: Newton 1.414 (f,f'), secant 1.618, Halley 1.442, Ostrowski 1.587, Brent about 1.62, TOMS 748 1.6686; choose by EI when evaluation cost dominates |
| **Global and certified scalar solving** | |
| Interval Newton operator | N(X) = m - f(m)/F'(X) with extended interval division; if N(X) subset interior(X) there is a unique root, if N(X) intersect X is empty there is none, otherwise bisect; quadratic convergence of the enclosure once contraction starts |
| Krawczyk operator | K(X) = m - Y*f(m) + (I - Y*F'(X))*(X - m) with Y ~ f'(m)**(-1); avoids interval division and works for n >= 1; K(X) in interior(X) proves existence and uniqueness; slower than interval Newton by a constant but never divides by an interval containing zero |
| Hansen-Sengupta Gauss-Seidel interval Newton | solves the interval linear system componentwise by Gauss-Seidel with extended division; tighter than Krawczyk on diagonally dominant Jacobians; produces up to two sub-boxes per component |
| Moore-Skelboe branch and bound | keep a list of boxes, discard boxes where the interval extension excludes zero (0 not in F(X)), split the widest box; terminates with all roots enclosed in boxes of width <= tol; cost exponential in n and mitigated by interval Newton contraction |
| Chebyshev proxy rootfinding | approximate f on [a,b] by a degree-N Chebyshev interpolant (N chosen by coefficient decay below eps), roots from the eigenvalues of the colleague matrix; cost O(N**3) or O(N**2) with recursive subdivision, gives all roots at once to near machine precision; fails for non-analytic f |
| Smale alpha-theory certificate | with alpha = beta*gamma, beta = abs(f/f'), gamma = sup over k of abs(f**(k)/(k!*f'))**(1/(k-1)); alpha < 0.157671 (approximately (13 - 3*sqrt(17))/4) guarantees Newton converges quadratically and the approximate zero is certified |
| Kantorovich theorem | if abs(f'(x0)**(-1)) <= B, abs(f'(x0)**(-1)*f(x0)) <= eta and Lipschitz constant L of f' satisfy h = B*eta*L <= 1/2 then a root exists in the ball of radius (1 - sqrt(1-2h))/h*eta and Newton converges quadratically (for systems too) |
| Homotopy for a scalar | H(x,t) = (1-t)*(x**n - c) + t*f(x), track the real branch by predictor-corrector with arclength; turns around fold points that Newton cannot cross |

Polynomial Roots - Simultaneous Iterations, Eigenvalue and Certified Isolation:

| method | algorithm, order, cost, failure |
|---|---|
| **Simultaneous iteration and global solvers** | |
| Durand-Kerner (Weierstrass) | z_i <- z_i - p(z_i)/(a_n*prod over j!=i of (z_i - z_j)); quadratic order for simple roots, linear for multiple roots; O(n**2) per sweep; start on a circle of radius from a Cauchy or Fujiwara bound with irrational angular offset |
| Aberth-Ehrlich iteration | z_i <- z_i - w_i/(1 - w_i*sum over j!=i of 1/(z_i - z_j)) with w_i = p/p'; cubic order for simple roots; measured residual 7.8e-1, 8.1e-3, 8.3e-9, 7.2e-16 on x**10 - 1; cost O(n**2) per sweep, O(n log n) with fast multipole summation of the 1/(z_i - z_j) terms |
| Aberth starting points (Bini) | place n points on circles from the vertices of the upper convex hull of (k, log abs(a_k)) (Newton polygon): radius r = abs(a_i/a_j)**(1/(j-i)) per hull edge; removes the slow initial phase on polynomials with widely varying root moduli |
| MPSolve | Aberth with multiprecision, a priori Newton-polygon starts, a posteriori inclusion discs from Gershgorin on the iteration or Rouche/Newton radius n*abs(p/p'), and precision doubling when discs overlap; certified isolating discs of any prescribed width, handles degree 10**4 and Mandelbrot-like clustered cases |
| Jenkins-Traub RPOLY (three stage) | stage 1 no-shift H polynomial iterations, stage 2 fixed shift, stage 3 variable shift s_(k+1) = s_k - p(s_k)/Hbar(s_k); global convergence in practice, order 2.618 for stage 3, deflation forward by smallest modulus first; cost about 10*n**2 flops; backward stable for deflation in the order of increasing modulus |
| Deflation instability law | deflating a root known to relative error d from a polynomial amplifies coefficient error by up to cond; deflate smallest roots first with forward deflation, largest first with backward deflation, then polish each root against the ORIGINAL polynomial |
| Newton polishing against the original | one or two Newton steps on the undeflated p fix deflation damage; for clustered roots instead polish on the p/gcd(p,p') square-free part |
| Laguerre method | z - n*p/(p' +- sqrt((n-1)*((n-1)*p'**2 - n*p*p''))); cubic for simple roots, linear for multiple, converges from any start for polynomials with only real roots; complex square root makes it reach complex roots |
| Bairstow method | quadratic factor x**2 + u*x + v by 2D Newton on the remainders of division; real arithmetic for complex pairs; order 2 but fragile near clusters; replace by Aberth in modern code |
| Graeffe root squaring (Dandelin-Lobachevsky) | p(x)*p(-x) = q(x**2) iterated k times gives roots r_i**(2**k) and moduli from successive coefficient ratios; numerically unstable beyond a few steps (coefficient range explodes) unless done with scaling; useful for the Newton polygon |
| **Eigenvalue formulation** | |
| Companion matrix eigenvalues | roots = eig(C) with Hessenberg QR, cost O(n**3) naive, O(n**2) with structured (unitary plus rank-one) QR of Aurentz-Mach-Vandebril-Watkins; backward stable with balancing only when coefficients are scaled; unscaled can lose 10 or more digits |
| Fiedler and other linearizations | pentadiagonal Fiedler companion matrices have the same eigenvalues with different conditioning; Chebyshev colleague matrix for p in Chebyshev basis avoids monomial conditioning |
| Companion balancing law | scale x -> s*x so that the monic coefficients a_k*s**(n-k) are balanced (geometric mean of the Newton polygon slopes); reduces the QR backward error from norm(a) to about the Newton-polygon-weighted coefficients |
| Bernstein and Chebyshev basis roots | poly in Bernstein form on [0,1]: roots by subdivision (de Casteljau) with variation-diminishing bound or by generalized companion (Winkler); condition number is lower than monomial form for real roots in the interval |
| Arnoldi/Lanczos for dominant roots | apply shift-invert or the Hessenberg companion with the Arnoldi method to find roots in a region; cost O(k*n) per matvec on the companion; supports huge sparse recurrences, e.g. roots of orthogonal-polynomial-like recurrences |
| Polynomial eigenvalue problem | (A0 + A1*z + ... + Ad*z**d)*v = 0 by linearization to a pencil of size n*d, solve with QZ; scale and balance and choose the linearization with eigenvalue condition near the original (Higham-Mackey-Tisseur) |
| **Isolation and counting** | |
| Sturm sequence with subresultants | count real roots in (a,b] by sign variations of p, p', -rem(p,p'), ...; use the subresultant PRS to keep integer coefficient growth polynomial (naive Euclid on rationals blows up like 2**n digits); cost O(n**4) bit ops classical |
| Descartes bound and Budan-Fourier | variations V(p) bound the positive roots; Budan-Fourier gives V(a) - V(b) for (a,b] with derivative sequence; the bounds are exact when the interval is small enough (Vincent-Collins-Akritas) |
| Vincent-Collins-Akritas (VCA) and Uspensky | transform p(x) -> (1+x)**n*p(1/(1+x)) to map (0,inf) to (0,1)-type tests; if variation count is 0 or 1 then 0 or 1 root, else split x -> x+1 or x -> x/2; terminates by Vincent theorem, cost O(n**4 L**2) with continued-fraction (VCF) or O~(n**3 L) with Bernstein/de Casteljau; fastest in practice for sparse high-degree integers |
| Bernstein-subdivision isolation (Lane-Riesenfeld, Mourrain) | convert to Bernstein basis on [0,1]; if control polygon has no sign change then no roots, one change then one root, else de Casteljau split at 1/2; the count is exact once intervals are narrow enough |
| Real root isolation with Newton-like acceleration (ANewDsc, Sagraloff-Mehlhorn) | Descartes with interval Newton and quadratic interval refinement reaching O~(n**3 + n**2 L) bit complexity near optimal; used in CGAL and MPFI-based tools |
| Root bounds (Cauchy, Fujiwara, Lagrange-Kojima) | Cauchy: abs(z) <= 1 + max abs(a_k/a_n); Fujiwara: 2*max abs(a_(n-k)/a_n)**(1/k) (with a_0/2 term); Lagrange-Kojima: tightest of the three with Newton polygon tightness within factor n; use as starting radius and as isolation bound |
| Separation bound (Mahler-Mignotte) | for integer p of degree n, norm 2 length M and no multiple roots, distinct roots satisfy abs(z_i - z_j) > sqrt(3)*n**(-(n+2)/2)*M**(1-n); sets the precision needed for isolation: about n*log2(n*M) bits |
| Square-free reduction | p/gcd(p,p') (Yun algorithm gives the full square-free factorization in O(M(n) log n)); multiple roots destroy convergence order, so isolate on the square-free part and recover multiplicities by gcd chain |
| Cluster and multiplicity handling | a cluster of k roots of radius rho looks like a root of multiplicity k at distance rho; Newton converges linearly with ratio (k-1)/k; test with the numerical gcd of p and p' (Zeng) or with the Schroder or Rouche cluster test: number of roots in disc D(c,r) is k if abs(p(z)) on the circle exceeds the Taylor tail bound |
| Rouche cluster certificate | count of roots in D(c,r) equals k if sum over j != k of abs(p**(j)(c)/j!)*r**j < abs(p**(k)(c)/k!)*r**k for the lowest chosen k |
| Pellet theorem (Graeffe iteration variant) | on the circle abs(z) = r where the k-th Taylor coefficient dominates the sum of the others there are exactly k roots inside; basis for Schonhage's splitting circle and the Pan near-optimal algorithms |
| Pan-Schonhage splitting circle | split p into two factors by a circle with a gap annulus, near-optimal bit complexity O~(n**2*(n + L)) for isolating all roots; of theoretical interest, not in everyday libraries |
| Conditioning of roots (Wilkinson) | relative condition of a simple root r under perturbation of coefficient a_k is abs(a_k*r**(k-1)/p'(r)); Wilkinson prod(x-k), k=1..20: root 15 has condition 5.0e13, perturbation 2**-23 of x**19 coefficient turns pairs complex; multiple root of multiplicity m has condition about eps**(1/m)/eps |
| Multiple-root accuracy law | accuracy of a computed root of a polynomial with data error d is about d**(1/m)/m! for multiplicity m; if the problem is given by coefficients that are exact floating-point numbers still evaluate p with compensated Horner (Graillat-Langlois-Louvet), error about u + cond*u**2 |
| Compensated Horner scheme | error-free transformations (TwoSum, TwoProduct) track the rounding error polynomial and add it back; result accurate as if computed in twice the working precision for cond(p,x)*u**2 << 1 with cost 11 flops per coefficient vs 2 |
| Polynomial evaluation near a root | use Horner on the original coefficients (backward stable) not on the factored form; for abs(x) > 1 evaluate the reversed polynomial; residual abs(p(x)) < eps*sum abs(a_k)*abs(x)**k is the termination floor |

Nonlinear Systems - Newton Family, Quasi-Newton and Globalization:

| method | algorithm, order, cost, failure |
|---|---|
| **Newton variants** | |
| Newton with backtracking line search | solve J*s = -F, then x + t*s with t halving until norm(F)**2 decreases by the Armijo factor c*t*grad; global convergence to a stationary point of 0.5*norm(F)**2 which can be a non-root where J is singular; check norm(J**T F) small but norm(F) not |
| Damped Newton with affine invariance (NLEQ-ERR) | step control from the contraction factor Theta = norm(Delta_x_bar)/norm(Delta_x) with the simplified Newton correction; lambda_new = min(1, mu) where mu = 0.5*norm(Delta_x)*lambda/(norm(Delta_x_bar - (1-lambda)*Delta_x)); affine-invariant, strong for nonlinear PDE discretizations |
| Inexact Newton (Eisenstat-Walker) | solve J*s = -F only to norm(J*s + F) <= eta_k*norm(F); eta_k = gamma*(norm(F_k)/norm(F_(k-1)))**alpha with alpha=(1+sqrt(5))/2, gamma = 0.9 gives order alpha without oversolving; cap eta_k by the previous eta**((1+sqrt5)/2) when it is above 0.1 |
| Simplified (chord) Newton | factor J(x0) once, reuse; linear order with rate norm(I - J0**(-1)*J(x)); cost per step one back-substitution O(n**2) after one O(n**3) factorization; refactor when the contraction exceeds 0.5 |
| Shamanskii method | refactor Jacobian every m steps; order m+1 per Jacobian evaluation cycle and about equal cost to Newton when factorization dominates |
| Gauss-Newton | s = -(J**T J)**(-1)*J**T F by QR of J (never normal equations: squares the condition number); converges quadratically for zero-residual problems and linearly with rate about norm(residual)*curvature otherwise |
| Levenberg-Marquardt with Nielsen update | (J**T J + mu*diag or I)*s = -J**T F; update mu by gain ratio rho: if rho > 0 accept and mu *= max(1/3, 1 - (2*rho - 1)**3), nu = 2, else mu *= nu, nu *= 2; Fletcher scaling mu*diag(J**T J) is scale invariant; global convergence to stationary points |
| Trust-region dogleg (Powell) | step p = pU + tau*(pB - pU) with Cauchy point pU = -(g.g)/(g.B.g)*g and Newton point pB; radius update by actual/predicted ratio; ratio < 0.25 shrink to 0.25*norm(p), > 0.75 and on boundary double; cost one Jacobian factorization per outer step |
| Powell hybrid (MINPACK hybrd/hybrj) | dogleg trust region with Broyden rank-one Jacobian updates and finite-difference Jacobian restarts; scaling of unknowns by column norms; 4 or fewer function evaluations per step after the initial n for the Jacobian |
| Steihaug-Toint truncated CG | solve the trust-region subproblem by CG on B*p = -g, stop at negative curvature or boundary crossing; no factorization needed, suited for large sparse problems |
| More-Sorensen subproblem solver | solve (B + lambda*I)*p = -g with lambda >= max(0, -lambda_min(B)) and norm(p) = Delta by safeguarded Newton on 1/Delta - 1/norm(p(lambda)); converges in 2 to 3 Cholesky factorizations |
| Cubic regularization (ARC) | minimize m(s) = f + g.s + 0.5*s.B.s + sigma/3*norm(s)**3, sigma adapted by ratio; worst-case iteration bound O(eps**(-3/2)) for first-order stationarity, better than gradient descent O(eps**(-2)) |
| Newton on the residual of a fixed-point map | root of x - G(x) with G a nonlinear solver of a subproblem (implicit differentiation for the Jacobian I - G'(x)): use when F comes from a PDE or ODE solve (shooting, equilibrium) |
| **Quasi-Newton and low-cost Jacobian** | |
| Broyden good method | B_(k+1) = B_k + (y - B*s)*s**T/(s.s); superlinear local order (ratio of residual logs rising), n-step quadratic; measured residuals 2e-2, 1e-3, 6e-6, 7e-8, 1e-9, 5e-14, 2e-16 on x**2+y**2=4, x*y=1 with one Jacobian evaluation; store H = B**(-1) via Sherman-Morrison: O(n**2) per step |
| Broyden bad method | H_(k+1) = H + (s - H*y)*y**T/(y.y); same superlinear order but less robust; better when the Jacobian is nearly singular in the Newton direction |
| Limited-memory Broyden (inverse form) | store m pairs (s_i, y_i), Jacobian-vector product through the Sherman-Morrison chain; memory O(m*n), cost O(m*n) per step; m = 10 to 30 for implicit layers; compact form uses a small m x m solve |
| Anderson acceleration (fallback) | x_(k+1) = sum alpha_i*(x_(k-m+i) + beta*F_(k-m+i)) with alpha minimizing norm(sum alpha_i*F_i) under sum alpha_i = 1 (least squares of size m); equivalent to a multisecant Broyden (Fang-Saad) with m = 5 to 10; typical cut of iterations by 3 to 10 over plain Picard; fails if the residual matrix becomes rank deficient: regularize by Tikhonov 1e-10*norm or restart |
| DIIS (Pulay) and GCROT | DIIS = Anderson for SCF chemistry with error vectors; Krylov (GMRES-based) accelerators for fixed points equivalent to Newton-GMRES with matrix-free Jacobian from differences |
| Newton-Krylov (JFNK) | J*v ~ (F(x + eps*v) - F(x))/eps with eps = sqrt(1 + norm(x))*sqrt(machine eps)/norm(v); GMRES with restarts and right preconditioning; superlinear with Eisenstat-Walker forcing; cost per outer iteration = GMRES iterations times one F evaluation; failure when F is not smooth at the differencing scale (noisy F) or the preconditioner is missing |
| Preconditioned JFNK with physics-based preconditioner | use a cheap approximate Jacobian (lagged, split operators, multigrid) as right preconditioner; iteration counts become independent of mesh size when preconditioner spectrally equivalent |
| Secant-free least-change update (Schubert) | sparse Broyden: update only the structural nonzeros per row; keeps sparsity; local superlinear |
| Finite-difference Jacobian by colouring (Curtis-Powell-Reid) | group columns with disjoint row structure; cost = number of colours (about 3 to 20 for PDEs) function evaluations rather than n; add compressed forward and reverse AD for exact derivatives |
| Automatic differentiation Jacobian (forward or reverse, jets) | forward mode costs n function-evaluation equivalents for dense, reverse costs m for m outputs; use implicit-function adjoint when F is an inner solve; complex-step as a low-effort alternative |
| **Continuation and homotopy** | |
| Natural parameter continuation | solve F(x,lambda)=0 stepping lambda with Newton corrector from the previous solution; fails at fold (turning) points where J_x is singular |
| Pseudo-arclength continuation (Keller) | augment with the tangent condition t.(x - x_p) + t_lambda*(lambda - lambda_p) = ds, solve the bordered system; passes folds; step adaptation by corrector iteration count (aim 3 to 5); detect bifurcations by sign change of det(J_x) |
| Predictor-corrector homotopy (Davidenko) | H(x,t) = (1-t)*G(x) + t*F(x) with gamma trick H = (1-t)*gamma*G + t*F, random complex gamma gives a regular path with probability 1; track t from 0 to 1 by tangent (Euler) prediction plus Newton correction, adaptive step controlled by corrector contraction |
| Total-degree homotopy | start system x_i**d_i - 1, number of paths = prod d_i (Bezout bound); finds all isolated complex solutions; paths diverging to infinity are discarded after the endgame |
| Polyhedral (BKK) homotopy | number of paths = mixed volume of the Newton polytopes, much smaller than Bezout for sparse systems (cyclic-n and Katsura benchmark systems); cost of computing mixed cells via lifting; use in PHCpack, HOM4PS |
| Cauchy endgame and winding number | near t = 1 for singular solutions use Cauchy integral on a circle around t = 1 with winding number w, path closes after w loops: x(1) = (1/(2*pi*i))*oint x(t)/(t - 1) dt, restoring quadratic accuracy at singular endpoints |
| Monodromy solving | start with one solution of a parametrized system, move parameters around loops and collect new solutions until a stopping trace test (trace test of Leykin-Rodriguez-Sottile) confirms completeness; cost dominated by path tracking, good when generic solution count is large and a witness is known |
| Deflation for singular roots (Ojika, Leykin-Verschelde-Zhao) | add equations from the null space of J (determinant minors) to turn a multiplicity-m root into a regular isolated root of an augmented system; applied recursively |
| Smale alpha for systems | alpha(F,x) = beta*gamma with beta = norm(J**(-1)*F), gamma = sup over k of norm(J**(-1)*F**(k)/k!)**(1/(k-1)); alpha < 0.157 certifies Newton quadratic convergence (alpha-certified solutions in alphaCertified, NumericalCertification) |

Linear Systems - Direct, Iterative, Preconditioned and Mixed-Precision Fallbacks:

| method | algorithm, order, cost, failure |
|---|---|
| **Direct solves and diagnostics** | |
| LU with partial pivoting | PA = LU, 2n**3/3 flops, backward error norm(dA) <= c*n*rho*u*norm(A) with growth factor rho <= 2**(n-1) (practically below 10); complete or rook pivoting when rho is suspect; check by the residual and condition estimate |
| Cholesky and LDL**T with Bunch-Kaufman | SPD: n**3/3 flops, unconditionally backward stable; indefinite symmetric: 1x1 and 2x2 pivots with threshold alpha = (1+sqrt(17))/8 = 0.640 bounds growth |
| Column-pivoted and rank-revealing QR | Householder QR with column norm pivoting (Businger-Golub), 4*m*n**2/3 flops minus; numerical rank by abs(R_kk) < tol; strong RRQR (Gu-Eisenstat) bounds sigma ratios by sqrt(1 + f**2*k*(n-k)) |
| SVD and truncated pseudoinverse | x = sum over sigma_i > tol of (u_i.b/sigma_i)*v_i; tol = max(m,n)*eps*sigma_1 default; use when A is rank deficient or minimum-norm solution is required; cost O(m*n**2) with a bidiagonal QR or divide-and-conquer |
| Condition estimator (Hager-Higham, LAPACK xGECON) | estimate norm(A**(-1))_1 in about 4 solves with the factorization (no inverse formation), estimate within factor 3 in practice; diagnostic: forward error <= cond*backward error |
| Backward error and Oettli-Prager | componentwise backward error omega = max_i abs(r_i)/(E*abs(x) + f)_i is the smallest relative perturbation making x exact; below 1e-15 means the solve is as good as the data; use before trusting x |
| Skeel condition number and equilibration | cond_Skeel = norm(abs(A**(-1))*abs(A)) is invariant under row scaling; row-column equilibration (Ruiz iteration, Bunch) reduces cond before factoring and often rescues badly scaled but well-posed systems |
| Wilkinson growth counterexample | the matrix with 1 on the diagonal, -1 below and 1 in the last column has growth 2**(n-1) under partial pivoting: n = 60 produces rho = 5.8e17 so LU fails; extremely rare on random data |
| Sparse direct with fill-reducing ordering | approximate minimum degree, nested dissection (2D grid: O(n**1.5) flops, O(n log n) fill; 3D: O(n**2) flops), supernodal and multifrontal assembly; use as an exact reference and as preconditioner factor |
| Structured solvers | Toeplitz (Levinson O(n**2), superfast O(n log**2 n)), banded O(n*b**2), Cauchy-like by displacement rank, hierarchical (HODLR, HSS) O(n log**2 n) for kernel matrices |
| **Krylov methods** | |
| Conjugate gradient | SPD A, error in A-norm obeys e_k <= 2*((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k*e_0 so iteration count about 0.5*sqrt(kappa)*ln(2/tol); superlinear when eigenvalues cluster; loss of orthogonality in finite precision delays but rarely prevents convergence |
| CG with residual replacement and pipelined variants | recompute r = b - A*x every sqrt(n)-ish or when the true and recursed residuals drift (Van der Vorst-Ye criterion); pipelined CG overlaps reductions with matvec for exascale: one allreduce hidden, stability loss controlled by replacement |
| MINRES and SYMMLQ | symmetric indefinite A, three-term Lanczos recurrence, residual minimizing in MINRES; convergence governed by intervals on both sides of zero: rate sqrt(abs(ab)/abs(cd)) for eigenvalues in [-a,-b] and [c,d] |
| GMRES(m) | minimize norm of the residual over the Krylov space by Arnoldi plus Givens QR; cost O(k**2 n) and memory k*n, restart m = 20 to 50 trades memory for stagnation; restarted GMRES can stagnate for non-normal A (cyclic examples), check with GMRES(m) vs full |
| GMRES with deflated restarting (GMRES-DR, GCRO-DR) | keep approximate invariant subspace of smallest eigenvalues across restarts (harmonic Ritz vectors); removes stagnation due to a few small eigenvalues; recycled across multiple right-hand sides |
| Flexible GMRES (FGMRES) | right-preconditioned with a different operator per iteration (e.g. inner GMRES, nonlinear smoother) by storing Z_k = M_k**(-1)*V_k; needs 2x memory; required whenever the preconditioner is itself iterative |
| BiCGSTAB | smoothed CGS with local minimization of the residual, two matvecs and no transpose per step, short recurrences O(n) memory; breakdowns when rho or omega nearly zero; BiCGSTAB(l) with l = 2 stabilizes complex eigenvalues |
| IDR(s) | induced dimension reduction with s shadow vectors, short recurrences, finite termination in n + n/s steps in exact arithmetic; competitive with BiCGSTAB with fewer matvecs at s = 4 |
| QMR, TFQMR | quasi-minimal residual from non-symmetric Lanczos with look-ahead to avoid breakdown; smooth residual but no minimization guarantee |
| LSQR and LSMR | Golub-Kahan bidiagonalization for least squares; LSMR minimizes norm(A**T r) giving monotone normal-equation residual and a safer early stop; cost 1 matvec with A and 1 with A**T per iteration |
| CGNE / CGNR | CG on A**T A or A A**T squares cond so only when A well-conditioned or preconditioned by R from a QR of a sketch |
| **Preconditioners** | |
| Incomplete LU ILU(k) and ILUT | keep fill up to level k or entries above threshold tau with at most p per row (ILUT(p,tau), typically p = 20 to 50, tau = 1e-3 to 1e-4); fails by zero pivots or unstable triangular solves: compensate by shifts, MILU, or reordering (RCM, nested dissection) |
| Incomplete Cholesky with shift | factor A + alpha*diag(A) with alpha chosen as the smallest value making all pivots positive (Manteuffel); preconditioned CG iteration count drops from sqrt(kappa) to about kappa**(1/4) with modified IC on Poisson problems |
| Algebraic multigrid (classical Ruge-Stuben, smoothed aggregation) | strength-of-connection coarsening, interpolation by direct or smoothed prolongation, Galerkin coarse operator P**T A P, V-cycle with Gauss-Seidel smoothing; O(n) work and mesh-independent CG iteration counts for elliptic problems; fails for strongly anisotropic, indefinite Helmholtz and highly non-symmetric advection without special variants |
| Sparse approximate inverse (SPAI, AINV) | minimize norm(I - A*M)_F column-wise within a sparsity pattern (parallel, no triangular solves); fits GPU; weaker than ILU per nonzero but no recurrence |
| Domain decomposition (additive Schwarz, FETI, BDDC) | overlapping subdomains with coarse space correction give condition number O(1 + H/delta) independent of mesh; GenEO coarse spaces handle heterogeneous coefficients; use as preconditioner for GMRES or CG |
| Block, Schur complement and constraint preconditioners | for saddle point K = [A B**T; B 0] use block diagonal diag(A, B*A**(-1)*B**T) with MINRES (three eigenvalue clusters, 3 iterations in exact arithmetic) or block triangular with GMRES (two clusters) |
| Polynomial and Chebyshev preconditioning, Neumann series | M**(-1) = p_k(A), p_k a Chebyshev polynomial on the eigenvalue interval [lmin,lmax] (needs bounds from a few Lanczos steps); no inner products, ideal for GPUs, convergence rate ((sqrt(kappa)-1)/(sqrt(kappa)+1))**k as in CG |
| Deflation and coarse-space deflated CG | project out the span of approximate small eigenvectors W: x = W*(W**T A W)**(-1)*W**T b + CG on the projected system; effective condition number becomes lambda_(k+1)/lambda_max |
| **Mixed precision and iterative refinement** | |
| Classical iterative refinement | x <- x + solve(LU_low, b - A*x computed in high precision); converges when cond(A)*u_low < 1 with contraction about cond*u_low per step, limiting backward error about u_high and forward error about cond*u_residual + u_high; measured Hilbert 4 24-bit LU: 4.4e-4, 3.9e-8, 3.7e-12 |
| Iterative refinement failure criterion | cond*u_low >= 1 gives non-convergence: Hilbert 8 with 24-bit LU diverged (error 5.2 then 6.0); remedy is GMRES-IR |
| GMRES-IR (Carson-Higham) | three precisions (factorization u_f, working u, residual u_r): solve the correction by GMRES preconditioned with the low-precision LU; the preconditioned operator has condition about 1 + (cond*u_f)**2, so GMRES converges in a few iterations even where classical refinement (needing cond*u_f < 1) is on the edge; the LU can be computed in half or single precision with a double-precision target |
| Three-precision refinement accuracy law | limiting forward error about u_r*cond(A,x) + u; residual precision more than the working precision is what buys accuracy (extra precision residual, Wilkinson) |
| Fixed-point residual in extended arithmetic | compute r = b - A*x with FMA-compensated dot products or double-double so the residual is exact enough; essential to reduce error below cond*u |
| **Randomized least squares and sketching** | |
| Blendenpik | sketch S*A with a fast transform (randomized Hadamard or DCT with sampling) of size about 4n x n, QR of the sketch gives R with cond(A*R**(-1)) = O(1), then LSQR in about 20 to 30 iterations; cost O(m*n*log m + n**3), beats LAPACK QR by factor 3 to 4 for m >> n; fails if A highly coherent without the randomized mixing |
| LSRN | Gaussian sketch of 1.5*n to 2*n rows, SVD of the sketch gives preconditioner N = V*Sigma**(-1), iteration count independent of cond (about 100 iterations for 1e-14 with Chebyshev semi-iteration needing no inner products); suits distributed memory and sparse or rank-deficient A |
| Sketch-and-solve with subspace embedding | solve min norm(S*(A*x - b)) with S an epsilon-subspace embedding (CountSketch O(nnz(A)) with s = O(n**2/eps**2) rows, SRHT O(m*n*log s) with s = O(n*log n/eps**2)); returns (1+eps)-approximate residual norm; use as a start for iterative refinement |
| Iterative Hessian sketch | for min over constrained x, update x with Hessian sketch (S*A)**T(S*A) and exact gradient; linear convergence with ratio about eps and logarithmic number of iterations |
| Sketched preconditioning for CG on kernels (Nystrom PCG) | randomized Nystrom approximation of the kernel matrix as preconditioner for (K + mu*I) (Frangella-Tropp-Udell); iteration count depends on effective dimension not size |
| Randomized Kaczmarz and coordinate descent | x <- x + (b_i - a_i.x)/norm(a_i)**2*a_i with row i sampled proportional to norm(a_i)**2 (Strohmer-Vershynin): expected error contraction 1 - 1/(cond_F**2) per step with cond_F = norm(A)_F*norm(A**(-1)); acceleration with momentum and block versions; suited for huge consistent systems |
| **Regularization of ill-posed solves** | |
| Tikhonov | min norm(A*x - b)**2 + lambda**2*norm(x)**2 solved by SVD filter f_i = sigma_i**2/(sigma_i**2 + lambda**2); lambda by L-curve corner, GCV minimum, or discrepancy principle norm(A*x_lambda - b) = tau*delta with tau about 1.1 |
| Truncated SVD | keep k = number of sigma_i above the noise-induced threshold; bias-variance law: error <= sigma_(k+1) component plus delta/sigma_k; k from discrete Picard plot (abs(u_i.b) vs sigma_i crossing noise plateau) |
| Landweber iteration | x_(k+1) = x_k + omega*A**T*(b - A*x_k), omega < 2/sigma_1**2; semiconvergence: stop by discrepancy; slow (needs about 1/sigma_k**2 steps) so use for huge operators and with Nesterov or Chebyshev acceleration (nu-methods order sqrt) |
| Early-stopped LSQR / CGLS | regularization by iteration number acts like TSVD with smoother filter; stop at discrepancy principle or when GCV/ L-curve of the Krylov iterates turns; Hybrid methods (Bjorck) apply Tikhonov to the projected bidiagonal problem |
| Total variation and sparsity regularization | min norm(A*x - b)**2/2 + lambda*TV(x) or lambda*norm(x)_1 by ADMM, Chambolle-Pock or FISTA (O(1/k**2)); fallback when the solution is piecewise smooth or sparse and Tikhonov blurs |
| Discrepancy and GCV parameter selection | GCV: minimize n*norm((I - A_lambda)*b)**2/trace(I - A_lambda)**2; can fail with correlated noise and has a flat minimum; L-curve can fail for smooth exact solutions |

Polynomial Systems - Algebraic and Certified Methods:

| method | algorithm, order, cost, failure |
|---|---|
| **Elimination** | |
| Groebner basis F4 and F5 | Buchberger replaced by linear algebra on Macaulay-type matrices (F4: symbolic preprocessing then sparse row reduction; F5: signatures avoid all zero reductions for regular sequences); degree of regularity d_reg governs cost: complexity about C(n + d_reg, n)**omega; generic zero-dimensional systems reach degree at most sum(d_i - 1) + 1 |
| Groebner by FGLM change of order | compute degrevlex basis (cheap) then convert to lex or shape position by linear algebra on the quotient of dimension D: O(n*D**3) (Faugere-Gianni-Lazard-Mora), Sparse-FGLM improves to O(D*(nnz)) |
| Modular and probabilistic Groebner | compute modulo several primes with the same leading-term set, CRT and rational reconstruction; verify by certificate or one prime check; avoids coefficient swell (intermediate coefficient size can reach thousands of digits) |
| Rational univariate representation (RUR) | x_1..x_n as rational functions of one variable t through a single separating element: roots of f(t) = 0 gives all solutions; Rouillier algorithm, certified; the standard bridge from Groebner to numerical or isolating solutions |
| Resultants (Sylvester, Bezout, Macaulay) | Res(f,g) in x vanishes iff common root (or leading coefficients both vanish); degree of the univariate eliminant up to the product of degrees; extraneous roots from leading-coefficient vanishing; Sylvester matrix size deg f + deg g; use subresultant PRS for exactness |
| Sparse (u-) resultant and hidden variable | treat n-1 variables as parameters, matrix of size equal to the mixed volume; eigenvalue problem gives all roots at once; hidden-variable form turns a bivariate system into a polynomial eigenvalue problem solved by QZ |
| Macaulay matrix eigenvalue method (Stetter, Mourrain, Dreesen) | build the Macaulay matrix up to degree d, null space gives the quotient ring basis, multiplication matrices M_x_i commute and their joint eigenvectors give the solutions; cost O(D**3) with D the number of solutions; numerical rank decision at degree d is the fragile step |
| Border basis and normal-form methods | stable replacement for Groebner bases under perturbation: choose an order ideal of monomials by pivoting QR, multiplication tables from border prefixes; avoids leading-term instability |
| Triangular decomposition (Wu, Lazard, regular chains) | decompose V(F) into triangular sets with saturation (Kalkbrener, Moreno Maza); gives geometric dimension information and equidimensional components of positive dimension |
| Numerical algebraic geometry (witness sets) | represent each irreducible component by a generic linear slice and its points; compute by homotopy, decompose by monodromy and trace test; the only practical method for positive-dimensional components of large systems |
| **Certified and real solving** | |
| Interval Krawczyk subdivision for systems | evaluate K(X) on boxes, discard if K(X) disjoint from X, report if K(X) in interior(X) (unique solution), else bisect widest component; exponential cost in dimension but with preconditioner Y = J(m)**(-1) quadratic convergence of enclosures; certified |
| Rump verifylss / Newton-Kantorovich verification | given approximate solution x_a and approximate inverse R, compute rigorous bounds: if norm(I - R*A) < 1 in a verified sense then solution exists within norm(R*r)/(1 - norm(I - R*A)); verified solve costs about 3 to 5 times a plain solve |
| Certified path tracking (Beltran-Leykin, Duff-Hill-Jensen-Lee-Leykin-Sommars) | track solution paths with step size from Smale alpha-theory or Krawczyk so that the path is provably not crossed or lost; costs a factor 2 to 10 over uncertified tracking |
| Real root counting via signature | number of real solutions of a zero-dimensional ideal equals signature of the trace form (Hermite quadratic form); the rank gives distinct complex solutions; computed from the quotient algebra multiplication matrices |
| Cylindrical algebraic decomposition (Collins; Brown projection) | project with discriminants, resultants and leading coefficients, lift cell by cell; doubly exponential 2**(2**n) worst case; use for n <= 4 with small degrees; alternatives: virtual term substitution, quantifier elimination by real roots (Weispfenning), cylindrical algebraic coverings |
| Positivstellensatz and SOS relaxations | certify no real solution or find one by solving a semidefinite program on the moment matrix (Lasserre hierarchy), extract points by flat-extension and Henrion-Lasserre; practical to about 10 variables of low degree |
| Real solving by critical points | solve min norm(F)**2 via critical points of generic projections or distance functions (Safey El Din-Schost), probabilistic algorithms of complexity polynomial in D**n; used when the complex solution count explodes but real are few |
| Bezout and BKK bounds | total number of isolated complex solutions <= prod d_i (Bezout), <= mixed volume of Newton polytopes (Bernstein-Kushnirenko-Khovanskii), for generic coefficients exact; nonzero solutions count in (C*)**n |
| Trace test for completeness | sum of the solutions of a pencil of generic parallel slices is linear in the offset; deviation from linearity measures a missing solution; certifies that a monodromy-found set of witness points is complete |

Transcendental Equations - Special Function and Series Fallbacks:

| method | algorithm, order, cost, failure |
|---|---|
| **Closed-form via special functions** | |
| Lambert W by Halley with asymptotic start | solve w*e**w = x: w ~ ln x - ln ln x + ln ln x/ln x (large x), branch point series w = -1 + p - p**2/3 + 11*p**3/72 - 43*p**4/540 with p = sqrt(2*(e*x + 1)) near x = -1/e; Halley iteration w - (w*e**w - x)/(e**w*(w+1) - (w+2)*(w*e**w - x)/(2*w + 2)) cubic, 2 to 3 steps to double precision (Corless et al.; Fritsch iteration is the same) |
| Lambert W k = -1 branch | x in [-1/e, 0): start from branch point series with p = -sqrt(2*(e*x+1)) or from ln(-x) - ln(-ln(-x)); conditioning blows up at x = -1/e (condition number about 1/sqrt(1 + e*x)), so two nearby real roots exist and accuracy is limited to sqrt(eps) in x near the branch point |
| Equations a*x + b = c*e**(d*x) | solution x = -b/a - (1/d)*W(-(d*c/a)*e**(-d*b/a)); complex-valued W branches give all roots; the real condition is the argument above -1/e |
| Generalized Lambert W (r-Lambert, Mezo-Baricz) | solve e**(-c*x) = a_0*(x - r_1)*(x - r_2) type via the 2-parameter generalization; no elementary closed form, use Newton from the asymptotic start |
| Kepler equation E - e*sin E = M | start E_0 = M + e*sin M (or the Danby cubic start M + 0.85*e), then Danby-Burkardt order-4 or order-5 Halley-type iteration; near parabolic limit (e -> 1, M -> 0) use the Mikkola cubic substitution or a series in M**(1/3); 2 to 3 iterations to 1e-15 for all e < 1; fixed-point E = M + e*sin E converges only linearly with factor e |
| Hyperbolic Kepler e*sinh H - H = M | start H_0 = asinh(M/e) for large M, ln(2*M/e + 1.8) for very large; Halley cubic; same near-parabolic care |
| Kepler series reversion (Lagrange) | E = M + sum_(n>=1) (2/n)*J_n(n*e)*sin(n*M) (Bessel series of Kepler); converges for e < 0.6627434 (Laplace limit) |
| Series reversion (Lagrange inversion) | for y = f(x) = a_1*x + a_2*x**2 + ... with a_1 != 0 the inverse has coefficient [y**n] x = (1/n)*[x**(n-1)]*(x/f(x))**n; computed in O(n**2) with the Brent-Kung O(n log n) variants; radius of convergence is limited by the nearest critical value of f |
| Newton on a Pade approximant | replace f by its [m/m] Pade p/q around x0 and solve p(x) = 0 (rational function roots), cubic or higher order; Halley is the [1/1] case; Pade root iteration of order 2m+1 when each step re-expands |
| Inverse function by Newton or series in complex arithmetic | for the inverse of an analytic f, run the Taylor-based iteration x_(k+1) = x_k + sum of the Taylor coefficients of f**(-1) at f(x_k) of order d; Taylor-mode AD gives order d+1 with cost O(d**2) |
| Fixed-point form conversions | rewrite f(x) = 0 as x = g(x) with abs(g') < 1 by solving the dominating term (e.g. x = ln(c/x) vs x = c*e**(-x)): choose the form whose derivative modulus is smaller at the root; the speed is determined by abs(g'(r)) |
| Contour-integral root finding (Delves-Lyness, Kravanja-Van Barel) | count zeros in a region by (1/(2*pi*i))*oint f'/f dz (argument principle by trapezoid rule, exponential convergence on analytic contours) and recover zeros from formal orthogonal polynomials built on the moments s_k = (1/(2*pi*i))*oint z**k*f'/f dz; cost N evaluations of f and f' per contour, handles analytic functions like zeta zeros |
| Argument principle winding check | integrate arg f along the boundary with step control so each step changes arg by under pi/2; total change divided by 2*pi equals number of zeros minus poles inside; fails if f has a zero on the contour or the step misses a fast winding |
| Chebyshev approximation and eigenvalue roots | for analytic f on an interval, degree N Chebyshev expansion with N from coefficient decay, roots by colleague matrix eigenvalues (stable O(N**3)); accuracy about eps*norm(f) in the absolute sense, relative loses digits when f has huge dynamic range |
| Roots of zeta and L-functions (Riemann-Siegel with Newton) | Z(t) real on the critical line, sign changes of Z give the zeros; refine by Brent then Newton with Riemann-Siegel evaluation, cost O(sqrt(t)) per value; Odlyzko-Schonhage evaluates many values at once by FFT-based multipoint summation |
| Eigenvalue-based transcendental solving (Newton in nonlinear eigenproblem) | T(lambda)*v = 0 by Newton on the augmented system [T(lambda)*v; u.v - 1] or by contour integral methods (Beyn) with probing matrix; rational interpolation AAA/NLEIGS for entire problems |
| **Asymptotic starts** | |
| Large-argument starts for transcendental roots | roots of tan x = x: x_n ~ (n + 1/2)*pi - 1/((n + 1/2)*pi) - ...; roots of J_0: McMahon expansion j_(0,n) ~ beta + 1/(8*beta) - 31/(384*beta**3), beta = (n - 1/4)*pi; Newton from these starts reaches double precision in 1 to 2 steps |
| Interlacing and spacing starts | zeros of Sturm-Liouville eigenfunctions interlace and are asymptotically equispaced; use the Prufer angle theta' = ... integration to count zeros to a given x (Prufer transformation) and bracket the n-th by theta = n*pi |
| Equations x*ln x = c and x**x = c | x*ln x = c gives x = c/W(c); x**x = c gives x = ln c / W(ln c); for c < e**(-1/e) there is no real root, between exp(-1/e) and 1 two real roots (branches W_0 and W_-1) |
| Trigonometric polynomial equations | write z = e**(i*x) to get a polynomial of degree 2n in z, roots on the unit circle are real solutions; use companion eigenvalues, accuracy loss near coincident roots (double roots at tangent points) |
| Equations with dominant-balance asymptotics | for a*x**n = c*e**x style balances apply iterative substitution x_(k+1) = ln(a*x_k**n/c), which converges like log iterates and gives a few digits; follow with Newton |

Diophantine, Modular and Lattice Methods:

| method | algorithm, order, cost, failure |
|---|---|
| **Lattice reduction** | |
| LLL algorithm | basis b_i with Gram-Schmidt mu_ij and delta = 0.99: size-reduce abs(mu) <= 1/2, swap when delta*norm(b_k*)**2 > norm(b_(k+1)* + mu*b_k*)**2; terminates in O(n**2 log B) swaps, first vector within 2**((n-1)/2) of the shortest; practice gives about 1.02**n |
| BKZ and progressive BKZ | block size beta enumerations or sieves inside blocks, approximation factor about gamma_beta**(n/(2*(beta-1))), root Hermite factor about 1.011 at beta = 60 and 1.009 at beta = 100; cost 2**(0.292*beta) with sieving |
| Fincke-Pohst and Schnorr-Euchner enumeration | closest vector or shortest vector exact by depth-first enumeration with pruning (extreme pruning by Gama-Nguyen-Regev), cost 2**(O(n log n)) worst case but fast for n <= 60 |
| Integer relation PSLQ and LLL-based | find integer vector m with m.x = 0 for real vector x (PSLQ of Ferguson-Bailey); needs precision about n*log10(max abs m) digits, otherwise reports a false relation; use to guess algebraic numbers and closed forms |
| Knapsack and subset-sum by lattice (Lagarias-Odlyzko) | encode a_1..a_n, S in a lattice, LLL finds the 0/1 solution when density d = n/log2(max a) < 0.9408 (CJLOSS); fails at higher density |
| Linear Diophantine systems by Hermite or Smith normal form | A*x = b over Z solvable iff the Smith invariants divide the transformed b; HNF by modular determinant methods (Domich-Kannan-Trotter) in polynomial time; solution lattice basis by LLL to keep entries small |
| Coppersmith small roots | find all x_0 < N**(1/d) with f(x_0) = 0 mod N for monic degree d by an LLL on shifts x**i*f**j*N**(m-j); bound improved to N**(beta**2/d) for roots modulo a divisor of size N**beta; used for partial knowledge attacks |
| Pell equation x**2 - D*y**2 = 1 | continued fraction of sqrt(D) gives the fundamental solution as the convergent at the period end (or twice that when period odd); solution size can be exp(sqrt(D)), so output as the regulator or in compact (product) form; Buchmann subexponential algorithm with the answer in compact representation |
| Index calculus and sieving for discrete logs | subexponential L_p[1/3, c] with the number field sieve for prime fields; Pohlig-Hellman splits by prime factors of group order cost O(sum e_i*(log n + sqrt(p_i))); Pollard rho O(sqrt(q)) with negligible memory |
| **Hensel and p-adic** | |
| Hensel lifting (linear and quadratic) | lift a simple root of f mod p to mod p**(2**k) by x <- x - f(x)*(f'(x))**(-1) mod p**(2**(k+1)); order 2 in the p-adic sense; for factor lifting of polynomials use quadratic Hensel with Bezout cofactors; needs f'(x_0) invertible mod p (else use Newton polygon branching and Hensel-Gauss) |
| Zassenhaus factorization and van Hoeij | factor mod p, lift to p**k beyond the Mignotte bound, recombine factor subsets; Zassenhaus exponential in the number of modular factors, van Hoeij LLL-based recombination polynomial |
| p-adic linear solving (Dixon lifting) | solve A*x = b over Q by x = x_0 + p*x_1 + ... with A**(-1) mod p computed once and rational reconstruction at the end; cost O(n**3) for the single inverse mod p plus O(n**2) per lifted digit, with intermediate sizes bounded by the answer rather than by fraction-free elimination growth |
| Chinese remaindering (CRT) with early termination | combine modular images by Garner mixed radix; stop when the reconstructed value stabilises under additional primes (probabilistic, error chance about 1/p per extra prime) |
| Rational reconstruction (Wang, extended Euclid) | from r mod m find a/b with abs(a) <= N, 0 < b <= D, 2*N*D < m: stop the Euclid remainder sequence when remainder < N; unique, and used at the end of every modular algorithm |
| Newton polygon of a p-adic polynomial | the valuations of the roots are the negatives of the slopes of the lower convex hull of (k, v_p(a_k)); gives the number of roots in Q_p of each valuation and the starting data for Hensel |
| Quadratic and cubic congruences (Tonelli-Shanks, Cipolla, Hensel) | sqrt mod prime p: p mod 4 = 3 gives a**((p+1)/4); general Tonelli-Shanks O(log**2 p) with a non-residue; modulo prime powers lift by Hensel; composite moduli via CRT with factoring cost |
| Frobenius coin problem | for coprime a_1..a_k the largest non-representable number found by the Dijkstra on residues mod a_1 (round-robin algorithm of Bocker-Liptak) in O(k*a_1); k = 2 gives a*b - a - b |

Inequalities, Optimization-Based Solving and Embedded Solving:

| method | algorithm, order, cost, failure |
|---|---|
| **Inequalities and feasibility** | |
| Polynomial inequality by sign-chart on isolated roots | isolate real roots of p (VCA or Sturm), evaluate sign of p at rational points between consecutive roots, report intervals; exact output uses algebraic-number endpoints with isolating intervals |
| Linear inequality systems by Fourier-Motzkin and simplex | Fourier-Motzkin eliminates a variable at doubly exponential worst-case growth of constraints; use dual simplex or interior point (O(sqrt(n)*log(1/eps)) Newton steps) to decide feasibility and return a Farkas certificate on infeasibility |
| Nonlinear inequalities by interval constraint propagation | contract the box by HC4-revise forward-backward evaluation, bisect, classify boxes as inside (all constraints certainly satisfied), outside (one certainly violated) or boundary; yields inner and outer paving with volume bounds |
| Sum-of-squares certificates for polynomial inequalities | p >= 0 on R**n if p = sum q_i**2, found by an SDP with Gram matrix in the monomial basis of half degree; not all nonnegative p are SOS (Motzkin polynomial x**4*y**2 + x**2*y**4 - 3*x**2*y**2 + 1 is the standard counterexample); on semialgebraic sets use Putinar certificates with multiplier SOS |
| Equation solving as least squares or merit function | minimize norm(F)**2 with trust region or L-BFGS; a nonzero minimum certifies local infeasibility; combine with multistart (Latin hypercube, 20 to 200 starts) for global search |
| Complementarity (LCP) by Lemke and semismooth Newton | w = M*z + q, w,z >= 0, w.z = 0: Lemke pivoting terminates for copositive-plus M; Fischer-Burmeister smoothing phi(a,b) = sqrt(a**2+b**2) - a - b with Newton gives locally quadratic convergence |
| KKT systems by active-set, interior point or SQP | active set guesses with working-set updates (finite for convex QP), primal-dual interior point with Mehrotra predictor-corrector (typical 10 to 40 iterations independent of size), SQP with BFGS and filter line search; failure: degenerate constraints, linear dependence of gradients (LICQ fails), nonconvexity |
| Proximal methods for nonsmooth equations | root of 0 in A(x) + B(x) (monotone operators) by Douglas-Rachford, forward-backward, ADMM; O(1/k) in general, linear with strong monotonicity and Lipschitz, accelerated O(1/k**2) for smooth parts (FISTA, Nesterov) |
| Global optimization to certify no root | branch and bound with McCormick or alpha-BB convex underestimators of norm(F)**2; if the global lower bound exceeds tol then no root in the box; complete solvers: BARON, Couenne, interval GlobSol |
| **ODE and DAE embedded solving** | |
| Boundary value problems by shooting | solve the algebraic equation of the end residual R(s) = g(y(b; s)) = 0 with Newton using the variational sensitivities (state augmentation); unstable for growing modes: use multiple shooting with continuity conditions; condition grows like exp(lambda*(b-a)) for single shooting |
| Collocation and finite-difference BVP with continuation | Gauss-Legendre or Lobatto collocation on an adaptive mesh, damped Newton with banded Jacobian; stiff singular perturbations require continuation in epsilon and mesh adaptation |
| Steady states by pseudo-transient continuation (Kelley-Keyes) | solve F(u) = 0 by implicit Euler on du/dt = -F(u) with timestep dt_k = dt_0*norm(F_0)/norm(F_k) (switched evolution relaxation), which converges to Newton at the end; globalization for stiff PDE steady states |
| DAE index reduction and consistent initialization | differentiate constraints until an ODE results (Pantelides algorithm for structural index reduction, dummy derivatives); initial values solved from the algebraic equations by Newton to consistent states before integrating |
| Implicit solve inside integrators (Radau, BDF) | stage equations by simplified Newton with the same Jacobian for all stages (decoupled by the eigendecomposition of A for Radau IIA 3 stages), iteration count monitored by the contraction rate theta < 0.5 test; failure to converge triggers step reduction |
| Newton on implicit layers and deep equilibrium models | z* = f(z*, x) found by Anderson or Broyden with m = 5 to 30, backward by the implicit function theorem solve (I - df/dz).T*v = grad (no unrolling), memory O(1) in depth; failure when the Jacobian spectral radius is near or above 1 (non-contractive) |
| Eigenvalue-embedded solving | polynomial or rational equations as eigenvalue problems (companion, Macaulay, colleague, Bezout-matrix pencils) so that a dense or Krylov eigen-solver is the only primitive; mix with deflation and balancing |
| Method of lines for functional equations | Volterra and Fredholm integral equations discretized by Nystrom (Gauss-Legendre of order p gives error O(h**(2p)) for smooth kernels) and then solved with the linear system tools above; Abel and weakly singular kernels use product integration or Galerkin with graded meshes |
| Matrix equations by Krylov and low-rank methods | Sylvester and Lyapunov A*X + X*B = C: Bartels-Stewart O(n**3) (Schur form), large sparse with low-rank C: ADI iteration with optimal Wachspress shifts (linear rate with log(kappa)**2 iterations) or rational Krylov; Riccati by Newton (Kleinman) with a Lyapunov solve per step, order 2 |
| Stochastic and sample-based solving | randomized restarts, simulated annealing or CMA-ES for non-smooth residuals; standard error 1/sqrt(N) is not a root certificate; always finish with a deterministic local solver and a check of the residual |
| Differentiable root solving (implicit differentiation) | for x*(p) with F(x*, p) = 0: dx*/dp = -F_x**(-1)*F_p, one extra linear solve at the converged point; reuse the factorization from the last Newton step; failure when F_x is singular (bifurcation) |

Stopping Criteria, Orders, Costs and Failure Diagnostics:

| rule | statement |
|---|---|
| **Stopping and error control** | |
| Mixed absolute-relative stopping | stop when abs(x_(k+1) - x_k) <= atol + rtol*abs(x_(k+1)) and the residual satisfies abs(f) <= ftol*(scale of f); with atol = 0 never stop at the root 0; combine with a maximum evaluation count |
| Error estimate from the last step | for order p convergence the error after step k is about abs(x_(k+1) - x_k) when p >= 2 (quadratically convergent, next error is the square), and abs(x_(k+1) - x_k)*q/(1 - q) for linear rate q; estimate q from three iterates |
| Achievable accuracy floor | the computed root of f with evaluation error delta_f and slope f' has error about delta_f/abs(f'(r)) (relative cond), for a root of multiplicity m about (delta_f/abs(f**(m)/m!))**(1/m): double root with 1e-16 residual noise only gives about 1e-8 |
| Residual versus error (fallback) | small residual does not imply small error when abs(f') is small or the system is ill-conditioned: forward error <= cond*backward error; always report cond estimate with the solution |
| Newton step-size test | declare convergence only if norm(dx_k) <= tol and the previous step satisfied norm(dx_(k-1)) <= sqrt(tol)*scale, so that the quadratic regime is confirmed and the next error is below tol |
| Divergence and stagnation detectors | abort when norm(F) rises for 3 consecutive accepted steps, when the step norm exceeds 1e3 times the initial bracket, when two iterates repeat (cycle) or when the line-search factor falls below 2**-30 |
| Singular Jacobian detector | rcond(J) < 10*n*eps from the factorization or smallest pivot ratio; respond by Levenberg-Marquardt regularization, deflation (root of multiplicity) or pseudo-arclength continuation (fold) |
| Order laws summary | bisection 1 (factor 1/2), regula falsi 1 (one-sided), Illinois 1.442, secant 1.618, Brent and IQI up to 1.839, TOMS 748 efficiency 1.6686, Newton 2, Halley 3, Householder d+1, Aberth 3, Jenkins-Traub 2.618, Ostrowski 4, Broyden superlinear, Anderson multisecant superlinear, Picard linear with ratio abs(g') |
| Cost per iteration summary | Newton dense system O(n**3) factor plus O(n**2) solve, Broyden O(n**2), limited-memory Broyden O(m*n), JFNK O(k_GMRES*cost(F)), Aberth O(n**2) (O(n log n) with fast summation), companion QR O(n**2) to O(n**3), Groebner F5 exponential in d_reg |
| Failure atlas of scalar solvers | Newton: flat start, oscillating cycle (x**3 - 2*x + 2 from 0 cycles between 0 and 1), cusp; secant: f_k = f_(k-1); regula falsi: one-sided stall; Brent: slow only through bisection steps but terminates; interval Newton: extended division by an interval holding zero; Halley: 2*f'**2 = f*f''; Steffensen: large abs(f) |
| Newton cycle example | f(x) = x**3 - 2*x + 2 with x_0 = 0 gives x_1 = 1, x_2 = 0, ... a period-2 cycle (exact in rational arithmetic); the damped or bracketed version converges to the root -1.7693 |
| Failure atlas of systems solvers | Newton: singular J at the solution (linear convergence) or at an intermediate iterate (huge step); Broyden: loss of rank in the update (restart); Anderson: rank-deficient residual history; LM: mu stuck high at saddle; homotopy: path to infinity or singular endpoint (use endgame), JFNK: nonsmooth F, missing preconditioner |
| Failure atlas of linear solvers | LU: large growth factor, zero pivot at singularity (rcond check); CG: indefinite or non-symmetric A; GMRES(m): stagnation for non-normal matrices, restart length too small; BiCGSTAB: breakdown when omega near 0; ILU: unstable triangular solves, negative pivots; AMG: anisotropy, indefiniteness; refinement: cond*u_low >= 1 |
| Test-set protocol for a solver choice | run the candidate solvers on (a) the problem with the data perturbed by 1e-10 relative, (b) a different start or shifted bracket, (c) in higher precision; if the answers agree to the claimed digits adopt the result, else report the conditioning |
| Two-method verification | compare a root from Newton with an independent bracketing or interval enclosure; for polynomials compare Aberth roots with companion eigenvalues, and check sum and product of roots (Vieta) against the coefficients to within n*eps |
| Interval-certified results | return [lo,hi] with a proof (interval Newton contraction, Krawczyk, Rump verification, Sturm count equal to the number of isolating intervals); width reaches about 2*eps*abs(root) for well-conditioned simple roots and eps**(1/m) for multiplicity m |
| Floating-point guard digits for solvers | evaluate the residual in double-double or compensated arithmetic (u**2) while iterating in double; the converged root then has error about cond*u**2 + u not cond*u; costs about 11 to 20 times a plain evaluation only for the residual |
| Termination on the backward error for linear systems | stop an iterative solver when norm(r) <= tol*(norm(A)*norm(x) + norm(b)) (normwise backward error) rather than relative residual norm(r)/norm(b), which can be too strict or too weak when norm(A)*norm(x) >> norm(b) |
| Preconditioner selection diagnostic | SPD: try IC(0) or AMG, observe CG iterations about sqrt(kappa); non-symmetric: ILUT(p=30, tau=1e-4) plus GMRES(30); if iterations exceed 3*sqrt(n) escalate to multigrid or a direct factor; if the setup memory exceeds 20 times nnz(A) use a sparse approximate inverse or polynomial preconditioner |
| Precision-escalation ladder | single, double, double-double (u about 1e-32), quad-double (1e-64), arbitrary precision with interval tracking; escalate when the condition estimate says cond*u > 0.1 or when two precisions disagree in the leading digits |
