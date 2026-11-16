Scope: Exhaustive catalog of mathematical sequences and series: definitions and types (explicit, recursive, implicit, subsequences), convergence concepts (monotone convergence, Cauchy, Bolzano-Weierstrass, limsup/liminf, Stolz-Cesaro, Cesaro/Toeplitz means, subsequence criteria, ratio/root tests, Banach contraction), standard limits and recursively defined limits, finite sums and products, infinite series sums and Fourier/Dirichlet/q-series, classical and combinatorial sequences (Fibonacci-type, polygonal/figurate, Catalan, Motzkin, Schroeder, Delannoy, Bell, Stirling, Lah, Eulerian, zigzag, Bernoulli/Euler/Genocchi, partitions, derangements), number-theoretic and self-referential sequences (primes, arithmetic functions, Collatz, look-and-say, Thue-Morse, Kolakoski, Golomb, Ulam, Hofstadter, Recaman, Stern, Sylvester), linear recurrences (characteristic roots, matrix form, generating functions, Z-transform, D-finite), divide-and-conquer recurrences (Master theorem, Akra-Bazzi), nonlinear iterations and dynamics (fixed points, Newton, AGM, continued fractions, logistic/Feigenbaum), sequence transformations (Aitken, Richardson, Shanks, epsilon/rho, Euler, Levin, summability methods), difference calculus, asymptotics (Stirling, Hardy-Ramanujan, Euler-Maclaurin, singularity analysis), sequences of functions (pointwise/uniform/L**p convergence, Dini, Arzela-Ascoli, M-test), stochastic sequences (random walks, martingales, Markov chains, ergodic averages, equidistribution), q-sequences and q-series, and sequences in machine learning (learning-rate schedules, EMA/momentum, Adam bias correction, Robbins-Monro, discounting, diffusion schedules).

Monotone Convergence Theorem: bounded & monotone sequence (a_n) -> converges to sup(a_n) (increasing) or inf(a_n) (decreasing)
Squeeze (Sandwich) Theorem: b_n <= a_n <= c_n and lim b_n = lim c_n = L -> lim a_n = L
Bolzano-Weierstrass Theorem: every bounded sequence in R**k has a convergent subsequence
Cauchy Completeness Criterion: (a_n) converges in R/C <=> forall eps>0 exists N: |a_n - a_m| < eps for n, m >= N
Stolz-Cesaro Theorem: b_n strictly increasing to +inf -> lim (a_(n+1) - a_n)/(b_(n+1) - b_n) = L => lim a_n/b_n = L
Cesaro Mean Theorem: lim a_n = L -> lim (1/n)*sum_(k=1..n) a_k = L
nth-Term Divergence Test: lim a_n != 0 -> sum a_n diverges
Ratio Test (d'Alembert): L = lim |a_(n+1) / a_n| -> converges abs. if L < 1, diverges if L > 1
Root Test (Cauchy): L = limsup |a_n|**(1/n) -> converges abs. if L < 1, diverges if L > 1
Integral Test (Maclaurin-Cauchy): f >= 0 decreasing -> sum_(n>=N) f(n) converges <=> integral(N..inf) f(x) dx < inf
Alternating Series Test (Leibniz): b_n >= 0 decreasing to 0 -> sum (-1)**n * b_n converges; |R_N| <= b_(N+1)
Dirichlet Test: partial sums of a_n bounded and b_n monotone -> 0 => sum a_n * b_n converges
Abel Test: sum a_n converges and b_n monotone bounded => sum a_n * b_n converges
Raabe's Test: L = lim n*(|a_n / a_(n+1)| - 1) -> converges abs. if L > 1, diverges if L < 1
Cauchy Condensation Test: a_n >= 0 non-increasing -> sum a_n converges <=> sum 2**n * a_(2**n) converges
Mertens Cauchy Product Theorem: sum a_n abs. conv. to A, sum b_n conv. to B -> sum_(n>=0) (sum_(k=0..n) a_k*b_(n-k)) = A*B
Riemann Rearrangement Theorem: conditionally convergent real series can be rearranged to converge to any L in [-inf, +inf]
Weierstrass M-Test (Function Sequences): |f_n(x)| <= M_n and sum M_n < inf -> sum f_n(x) converges uniformly & absolutely
Banach Contraction Principle: d(g(x), g(y)) <= q*d(x, y) (0 <= q < 1) -> x_(n+1) = g(x_n) converges linearly to unique fixed point


Sequences & Series Table:

| sequence / series | closed form / limit / generating function / asymptotic |
|-------------------|--------------------------------------------------------|
| **Classical sequences, sums, and fundamental limits** | |
| Arithmetic progression a_n = a_0 + n*d | sum_(k=0..n-1) a_k = (n/2)*(2*a_0 + (n-1)*d) |
| Geometric progression a_n = a_0 * r**n | sum_(k=0..n-1) a_0*r**k = a_0*(1 - r**n)/(1 - r); inf sum a_0/(1 - r) for \|r\| < 1 |
| Arithmetico-geometric sum sum_(k=0..n) (a + k*d)*r**k | closed form via (1 - r)**2 denominator; inf sum a/(1-r) + d*r/(1-r)**2 (\|r\| < 1) |
| Power sum sum_(k=1..n) k | n*(n + 1) / 2 |
| Square sum sum_(k=1..n) k**2 | n*(n + 1)*(2*n + 1) / 6 |
| Cube sum sum_(k=1..n) k**3 | (n*(n + 1) / 2)**2 |
| Faulhaber formula sum_(k=1..n) k**p | (1/(p+1)) * sum_(j=0..p) (-1)**j * C(p+1, j) * B_j * n**(p+1-j) |
| Harmonic sequence H_n = sum_(k=1..n) 1/k | H_n = ln(n) + gamma_E + 1/(2*n) - 1/(12*n**2) + ... (diverges) |
| Alternating harmonic sum_(n=1..inf) (-1)**(n-1) / n | ln(2) |
| p-Series sum_(n=1..inf) 1 / n**p | zeta(p) (converges iff p > 1); zeta(2) = pi**2/6, zeta(4) = pi**4/90 |
| Telescoping sum sum_(n=1..N) (f(n) - f(n+1)) | f(1) - f(N + 1) |
| (1 + 1/n)**n | lim_(n->inf) = e |
| (1 + x/n)**n | lim_(n->inf) = e**x |
| n**(1/n) | lim_(n->inf) = 1 |
| a**(1/n) (a > 0) | lim_(n->inf) = 1 |
| n! (Factorial) & Stirling's approximation | n! ~ sqrt(2*pi*n) * (n/e)**n * (1 + 1/(12*n) + ...) |
| Double factorial n!! | n*(n-2)*(n-4)...; (2k)!! = 2**k*k!, (2k-1)!! = (2k)!/(2**k*k!) |
| Subfactorial / Derangements !n | n! * sum_(k=0..n) (-1)**k / k! = round(n! / e) (n >= 1) |

==================== COMBINATORIAL, RECURSIVE, AND NUMBER-THEORETIC SEQUENCES ====================

Recurrence & Number-Theoretic Rules:

Linear Homogeneous Recurrence (constant coeff.): a_n + c_1*a_(n-1) + ... + c_k*a_(n-k) = 0 -> characteristic roots r_i with mult. m_i => a_n = sum P_i(n) * r_i**n
Matrix Power Recurrence: v_(n+1) = A * v_n -> v_n = A**n * v_0 (O(k**3 log n) via binary exponentiation)
Ordinary Generating Function (OGF): A(x) = sum_(n>=0) a_n * x**n
Exponential Generating Function (EGF): E(x) = sum_(n>=0) a_n * x**n / n!
Dirichlet Generating Function (DGF): D(s) = sum_(n>=1) a_n / n**s
Prime Number Theorem (PNT): p_n ~ n * ln(n), pi(x) ~ x / ln(x) ~ li(x)
Weyl Equidistribution Theorem: x_n = {n * alpha} (alpha irrational) -> equidistributed in [0, 1)

Combinatorial & Number-Theoretic Sequences Table:

| sequence | recurrence / closed form / generating function / asymptotic |
|----------|-----------------------------------------------------------|
| Fibonacci F_n (F_0=0, F_1=1, F_n=F_(n-1)+F_(n-2)) | Binet: (phi**n - psi**n)/sqrt(5); OGF: x/(1 - x - x**2) |
| Lucas L_n (L_0=2, L_1=1, L_n=L_(n-1)+L_(n-2)) | phi**n + psi**n; OGF: (2 - x)/(1 - x - x**2) |
| Pell P_n (P_n = 2*P_(n-1) + P_(n-2)) | ((1+sqrt(2))**n - (1-sqrt(2))**n)/(2*sqrt(2)); OGF: x/(1 - 2*x - x**2) |
| Tribonacci T_n (T_n = T_(n-1)+T_(n-2)+T_(n-3)) | OGF: x**2 / (1 - x - x**2 - x**3) |
| Catalan C_n | C(2n, n)/(n + 1); OGF: (1 - sqrt(1 - 4*x))/(2*x); C_n ~ 4**n / (sqrt(pi)*n**(3/2)) |
| Bell B_n (set partitions) | B_(n+1) = sum_(k=0..n) C(n,k)*B_k; EGF: e**(e**x - 1) |
| Stirling 2nd kind S(n, k) | S(n, k) = k*S(n-1, k) + S(n-1, k-1); (1/k!)*sum_(j=0..k) (-1)**(k-j)*C(k,j)*j**n |
| Stirling 1st kind (unsigned) \|s(n, k)\| | \|s(n,k)\| = (n-1)*\|s(n-1,k)\| + \|s(n-1,k-1)\| |
| Integer Partitions p(n) | OGF: prod_(k=1..inf) 1/(1 - x**k); Hardy-Ramanujan: p(n) ~ (1/(4*n*sqrt(3)))*e**(pi*sqrt(2*n/3)) |
| Bernoulli numbers B_n | EGF: x / (e**x - 1) = sum_(n>=0) B_n * x**n / n! |
| Euler numbers E_n | EGF: sech(x) = sum_(n>=0) E_(2n) * x**(2n) / (2n)! |
| Motzkin M_n | OGF: (1 - x - sqrt(1 - 2*x - 3*x**2)) / (2*x**2) |
| Prime sequence p_n (2, 3, 5, 7, ...) | p_n ~ n*(ln(n) + ln(ln(n)) - 1) |
| Euler Totient phi(n) | n * prod_(p\|n) (1 - 1/p); DGF: zeta(s - 1) / zeta(s) |
| Mobius mu(n) | (-1)**k if n product of k distinct primes, 0 if p**2 \| n; DGF: 1 / zeta(s) |
| Divisor sum sigma_k(n) = sum_(d\|n) d**k | DGF: zeta(s) * zeta(s - k) |
| Von Mangoldt Lambda(n) | ln(p) if n = p**k, 0 else; DGF: -zeta'(s) / zeta(s) |
| Thue-Morse t_n (parity of popcount(n)) | t_(2n) = t_n, t_(2n+1) = 1 - t_n; OGF of (-1)**t_n: prod_(k>=0) (1 - x**(2**k)) |
| Farey sequence F_n | ordered rationals a/b in [0,1] with b <= n; \|F_n\| = 1 + sum_(k=1..n) phi(k) ~ 3*n**2/pi**2  |
| Collatz sequence (3n+1) | a_(k+1) = a_k/2 (even), 3*a_k + 1 (odd); conjectured to reach 1 |
| Look-and-Say sequence | Conway constant lambda ≈ 1.303577269 (degree-71 algebraic growth rate) |
| Recaman sequence | a_0=0; a_n = a_(n-1)-n if >0 and unvisited else a_(n-1)+n |

==================== ORTHOGONAL, CONTINUED FRACTIONS, DYNAMICAL, AND STOCHASTIC SEQUENCES ====================

Orthogonal, Numerical, Dynamical & Stochastic Sequences Table:

| sequence / family | recurrence / convergence / law |
|-------------------|--------------------------------|
| Legendre P_n(x) | (n+1)*P_(n+1) = (2n+1)*x*P_n - n*P_(n-1) |
| Chebyshev 1st kind T_n(x) | T_(n+1) = 2*x*T_n - T_(n-1); T_n(cos(t)) = cos(n*t) |
| Chebyshev 2nd kind U_n(x) | U_(n+1) = 2*x*U_n - U_(n-1); U_n(cos(t)) = sin((n+1)*t)/sin(t) |
| Hermite H_n(x) (physicist) | H_(n+1) = 2*x*H_n - 2*n*H_(n-1) |
| Laguerre L_n(x) | (n+1)*L_(n+1) = (2n + 1 - x)*L_n - n*L_(n-1) |
| Continued fraction convergents p_n/q_n = [a_0; a_1..a_n] | p_n = a_n*p_(n-1) + p_(n-2), q_n = a_n*q_(n-1) + q_(n-2); \|x - p_n/q_n\| < 1/(q_n*q_(n+1))  |
| Van der Corput / Halton / Sobol sequence | low-discrepancy quasi-Monte Carlo: star discrepancy D_N* = O((log N)**d / N) |
| Newton-Raphson x_(n+1) = x_n - f(x_n)/f'(x_n) | quadratic convergence \|e_(n+1)\| <= C*\|e_n\|**2 near simple root  |
| Secant method | superlinear convergence order phi = (1 + sqrt(5))/2 ≈ 1.618 |
| Halley's method | cubic convergence order 3 |
| Aitken's Delta**2 acceleration | x'_n = x_n - (x_(n+1) - x_n)**2 / (x_(n+2) - 2*x_(n+1) + x_n) |
| Logistic map x_(n+1) = r * x_n * (1 - x_n) | period-doubling cascade to chaos; Feigenbaum delta ≈ 4.6692016 |
| Mandelbrot orbit z_(n+1) = z_n**2 + c | bounded iff \|z_n\| <= 2 for all n >= 0  |
| Markov Chain X_(n+1) ~ P(X_n, .) | pi_n = pi_0 * P**n -> stationary pi = pi*P (ergodic / Perron-Frobenius) |
| Martingale (M_n, F_n) | E[\|M_n\|] < inf, E[M_(n+1) \| F_n] = M_n; Doob convergence if sup E[\|M_n\|] < inf |
| Strong Law of Large Numbers (SLLN) | X_bar_n = (1/n)*sum_(k=1..n) X_k -> E[X] almost surely |
| Central Limit Theorem (CLT) | sqrt(n)*(X_bar_n - mu)/sigma -> N(0, 1) in distribution |

==================== SEQUENCE FOUNDATIONS: DEFINITIONS, TYPES, AND CONVERGENCE CONCEPTS ====================

Definitions and Types of Sequences:

Sequence Definition: a sequence is a function a: N -> X (or Z_(>=k) -> X), written (a_n); the values a_n are terms and n is the index; X = R, C, R**d, a metric space, a function space, or any set
Explicit (Closed-Form) Sequence: a_n = f(n) for an explicit expression f (a_n = n**2, a_n = (-1)**n/n)
Recursive Sequence (Recurrence Relation): a_(n+k) = F(n, a_n, ..., a_(n+k-1)) with k initial values a_0, ..., a_(k-1); order k is the number of initial values needed
Implicit Sequence: a_n defined as the unique solution of an equation G(n, x) = 0 (the n-th root, the n-th prime, the root x_n in (0, 1) of x**n + x = 1)
Sequence Defined by a Property: a_n is the n-th element of a set listed increasingly (primes, squares, triangular numbers) or the n-th value of an arithmetic function
Subsequence Definition: (a_(n_k)) with n_1 < n_2 < ... strictly increasing indices; a subsequence of a subsequence is a subsequence; tails are subsequences
Tail of a Sequence: (a_n)_(n>=N); convergence, boundedness and monotonicity eventually are properties of tails; changing finitely many terms does not change the limit
Bounded Sequence: exists M with \|a_n\| <= M for all n; every convergent sequence is bounded (converse false: (-1)**n)
Monotone Sequence Types: increasing (a_n <= a_(n+1)), strictly increasing, decreasing, strictly decreasing; eventually monotone sequences have the same convergence behaviour as monotone ones
Sequence Limit Definition: a_n -> L <=> forall eps>0 exists N: n >= N => \|a_n - L\| < eps (in a metric space d(a_n, L) < eps)
Divergence to Infinity: a_n -> +inf <=> forall K exists N: n >= N => a_n > K; \|a_n\| -> inf means divergence in modulus without sign
Oscillating Divergence: a bounded sequence with two distinct subsequential limits diverges; an unbounded sequence with terms of both signs and \|a_n\| -> inf diverges without a limit in the extended reals
Uniqueness of Sequence Limit: a convergent sequence in a Hausdorff space has exactly one limit; every subsequence converges to the same limit
Limit Laws for Sequences: a_n -> A, b_n -> B => a_n +- b_n -> A +- B, a_n b_n -> AB, a_n/b_n -> A/B (B != 0), c a_n -> cA, \|a_n\| -> \|A\|, a_n**p -> A**p (A > 0)
Preservation of Order: a_n <= b_n for n >= N and a_n -> A, b_n -> B => A <= B (strict inequalities become non-strict)
Sandwich for Sequences: b_n <= a_n <= c_n, b_n -> L, c_n -> L => a_n -> L
Null Sequence Multiplication: a_n -> 0 and (b_n) bounded => a_n b_n -> 0
Limit Point (Cluster Value) of a Sequence: x is a cluster value if every neighbourhood of x contains a_n for infinitely many n <=> x is the limit of some subsequence (metric spaces)
Set of Subsequential Limits: for a bounded real sequence it is a nonempty compact set with maximum limsup a_n and minimum liminf a_n
Supremum and Infimum of a Sequence: sup a_n = least upper bound, inf a_n = greatest lower bound (completeness axiom guarantees existence for bounded sequences)
Epsilon-N Computation (Example): a_n = n/(n + 1) -> 1 because \|a_n - 1\| = 1/(n + 1) < eps for n > 1/eps - 1
Rate of Convergence Notation: a_n = O(b_n), o(b_n), Theta(b_n) for n -> inf with the same meaning as for functions as x -> inf
Order of Convergence of Iterates: lim \|e_(n+1)\|/\|e_n\|**q = C in (0, inf) with q = 1 (C < 1: linear), q > 1 (superlinear/quadratic: q = 2/cubic: q = 3)
Convergence Acceleration Concept: a sequence transformation T maps (s_n) to (t_n) with t_n converging faster: (t_n - L)/(s_n - L) -> 0 for the sequences in its domain of acceleration
Sequence Space Notation: R**N all real sequences; l**p (sum \|a_n\|**p < inf), l**inf (bounded), c (convergent), c_0 (null), with norms \|a\|_p = (sum \|a_n\|**p)**(1/p), \|a\|_inf = sup \|a_n\|
Sequence Space Inclusions: l**1 subset l**p subset l**q subset c_0 subset l**inf for 1 <= p <= q < inf, all strict
Diagonal Argument (Cantor): a sequence of sequences (a**(k)) has a diagonal subsequence converging coordinatewise if each coordinate is bounded
Series as Sequence of Partial Sums: sum a_k converges <=> the partial sums s_n = a_1 + ... + a_n converge; sum a_k = lim s_n
Sequence versus Set: a sequence repeats terms and keeps order; the range {a_n} may be finite while the sequence is infinite
Index Shift Invariance: a_(n + k) -> L <=> a_n -> L for any fixed integer k

Convergence Criteria and Theorems for Sequences:

Monotone Convergence Theorem (Sequences): bounded and monotone => convergent: increasing => lim = sup a_n, decreasing => lim = inf a_n; unbounded monotone => +-inf
Cauchy Sequence Definition: forall eps>0 exists N: m, n >= N => \|a_m - a_n\| < eps
Cauchy Criterion: a sequence in R or C converges <=> it is Cauchy; a metric space is complete iff all Cauchy sequences converge (R, C, R**d, l**p, L**p, C[a,b] with sup norm are complete; Q is not)
Cauchy Sequences Are Bounded: every Cauchy sequence is bounded; a Cauchy sequence with a convergent subsequence converges
Contractive Sequence Criterion: \|a_(n+2) - a_(n+1)\| <= c \|a_(n+1) - a_n\| with 0 <= c < 1 => (a_n) is Cauchy hence convergent; error bound \|a_n - L\| <= c**n \|a_1 - a_0\|/(1 - c)
Bolzano-Weierstrass Theorem (Compactness Form): every bounded sequence in R**d has a convergent subsequence (equivalent to the completeness of R)
Heine-Borel Property: a subset of R**d is compact <=> closed and bounded <=> every sequence in it has a subsequence converging in it
Nested Interval Theorem: nested closed bounded intervals [a_n, b_n] have nonempty intersection; if b_n - a_n -> 0 the intersection is a single point
Limsup/Liminf Definitions: limsup a_n = inf_n sup_(k>=n) a_k; liminf a_n = sup_n inf_(k>=n) a_k; both exist in [-inf, +inf]
Limsup Characterisations: limsup a_n = L <=> for every eps>0 only finitely many a_n exceed L + eps and infinitely many exceed L - eps
Convergence via Limsup and Liminf: a_n -> L (in extended reals) <=> limsup a_n = liminf a_n = L
Limsup Inequalities: limsup (a_n + b_n) <= limsup a_n + limsup b_n; liminf (a_n + b_n) >= liminf a_n + liminf b_n; limsup(-a_n) = -liminf a_n
Subsequence Criterion for Convergence: a_n -> L <=> every subsequence has a further subsequence converging to L
Even-Odd Subsequence Criterion: a_(2n) -> L and a_(2n+1) -> L => a_n -> L; if a_(2n) -> L_1 != L_2 <- a_(2n+1) then a_n diverges
Subsequence Divergence Criterion: two subsequences with different limits, or an unbounded subsequence combined with a bounded one, prove that (a_n) diverges
Stolz-Cesaro (inf/inf Form): b_n strictly increasing to +inf, lim (a_(n+1) - a_n)/(b_(n+1) - b_n) = L (finite or +-inf) => lim a_n/b_n = L
Stolz-Cesaro (0/0 Form): a_n -> 0, b_n -> 0 strictly decreasing, lim (a_(n+1) - a_n)/(b_(n+1) - b_n) = L => lim a_n/b_n = L
Stolz-Cesaro Converse Failure: a_n = n + (-1)**n, b_n = n has a_n/b_n -> 1 but (a_(n+1) - a_n)/(b_(n+1) - b_n) = 1 + 2*(-1)**(n+1) oscillates between 3 and -1
Cesaro Mean Theorem (Arithmetic): a_n -> L => (a_1 + ... + a_n)/n -> L (also for L = +-inf); converse false ((-1)**n has mean -> 0)
Cesaro Mean Failure Example: a_n = (-1)**n has (a_1 + ... + a_n)/n equal to -1/n (n odd) or 0 (n even), so the Cesaro mean -> 0 although (a_n) diverges
Geometric Cesaro Mean: a_n -> L > 0 => (a_1 a_2 ... a_n)**(1/n) -> L (also L = +inf; L = 0 gives 0)
Harmonic Cesaro Mean: a_n -> L > 0 => n/(1/a_1 + ... + 1/a_n) -> L
Power Mean Chain: harmonic mean <= geometric mean <= arithmetic mean <= quadratic mean for positive terms, with equality iff all terms are equal; all converge to L if a_n -> L > 0
Cesaro Mean of Differences: a_(n+1) - a_n -> d => a_n/n -> d (consequence of Stolz-Cesaro)
Ratio Criterion for Limits: a_n > 0, a_(n+1)/a_n -> L => a_n**(1/n) -> L; the root limit may exist when the ratio limit does not (a_n = 2**(-n + (-1)**n))
Ratio Test for Sequence Behaviour: a_(n+1)/a_n -> L < 1 => a_n -> 0 geometrically; L > 1 => a_n -> inf; L = 1 inconclusive
Root Test for Sequences: \|a_n\|**(1/n) -> L < 1 => a_n -> 0; L > 1 => \|a_n\| -> inf
Toeplitz (Silverman-Toeplitz) Theorem: for a lower-triangular array (t_(nk)) the transform s_n = sum_(k<=n) t_(nk) a_k maps every convergent sequence to a convergent sequence with the same limit <=> (i) sum_k \|t_(nk)\| <= M, (ii) t_(nk) -> 0 for each k, (iii) sum_k t_(nk) -> 1
Toeplitz Lemma (Weighted Cesaro): w_k >= 0, W_n = w_1 + ... + w_n -> inf, a_n -> L => (w_1 a_1 + ... + w_n a_n)/W_n -> L
Kronecker's Lemma: b_n >= 0 increasing to inf and sum a_n/b_n converges => (a_1 + ... + a_n)/b_n -> 0
Abel Summation by Parts: sum_(k=m..n) a_k b_k = A_n b_n - A_(m-1) b_m - sum_(k=m..n-1) A_k (b_(k+1) - b_k), A_n = a_1 + ... + a_n
Dirichlet Test for Series: partial sums of a_n bounded, b_n decreasing to 0 => sum a_n b_n converges
Abel Test for Series: sum a_n converges, b_n monotone and bounded => sum a_n b_n converges
Convergence via Differences: if sum \|a_(n+1) - a_n\| < inf then (a_n) converges (bounded variation implies convergence)
Banach Fixed-Point Theorem: (X, d) complete, g: X -> X with d(g(x), g(y)) <= q d(x, y), q < 1 => unique fixed point x*, iteration x_(n+1) = g(x_n) converges for every x_0 with d(x_n, x*) <= q**n d(x_0, x_1)/(1 - q) (a priori) and <= q d(x_n, x_(n-1))/(1 - q) (a posteriori)
Fixed-Point Iteration in R: g differentiable, \|g'\| <= q < 1 on an interval invariant under g => convergence to the unique fixed point with linear rate \|g'(x*)\|
Local Convergence of Fixed-Point Iteration: \|g'(x*)\| < 1 => x_n -> x* for x_0 close; \|g'(x*)\| > 1 => repelling; g'(x*) = 0 and g''(x*) != 0 => quadratic convergence
Monotone Iteration (Tarski/Knaster Form): g continuous and increasing on [a, b], g(a) >= a, g(b) <= b => x_(n+1) = g(x_n) starting at a (or b) converges monotonically to the least (greatest) fixed point
Brouwer-Type Bound for Recursive Sequences: if x_(n+1) = g(x_n) is monotone and bounded, then lim x_n = L solves L = g(L); choose the root in the invariant interval consistent with monotonicity
Limit Superior of Ratios (Cauchy-Hadamard): radius of convergence of sum a_n z**n is R = 1/limsup \|a_n\|**(1/n) = lim \|a_n/a_(n+1)\| when the latter limit exists
Raabe-Duhamel Type Criterion: a_n > 0, n(a_n/a_(n+1) - 1) -> R: R > 1 => sum a_n converges; R < 1 => diverges; a_n ~ C n**(-R) when more precise expansions hold
Gauss Test: a_n/a_(n+1) = 1 + h/n + O(1/n**(1 + delta)) => sum a_n converges iff h > 1
Kummer's Test: a_n, c_n > 0, K = lim (c_n a_n/a_(n+1) - c_(n+1)): K > 0 and sum 1/c_n = inf => sum a_n converges; K < 0 and sum 1/c_n = inf => diverges
Bertrand's Test: sum 1/(n (ln n)**p) converges iff p > 1; a_n/a_(n+1) = 1 + 1/n + B/(n ln n) + o(1/(n ln n)) => converges iff B > 1
Comparison Test: 0 <= a_n <= b_n eventually, sum b_n < inf => sum a_n < inf; sum a_n = inf => sum b_n = inf
Limit Comparison Test: a_n, b_n > 0, a_n/b_n -> c in (0, inf) => sum a_n and sum b_n converge or diverge together
Cauchy Condensation Test (Series Comparison): a_n >= 0 non-increasing => sum a_n and sum 2**n a_(2**n) converge or diverge together
Integral Test: f positive decreasing => sum f(n) converges <=> integral(1..inf) f < inf; remainder bounds integral(N+1..inf) f <= sum_(n>N) f(n) <= integral(N..inf) f
Absolute versus Conditional Convergence: sum \|a_n\| < inf => sum a_n converges; the converse fails (alternating harmonic series)
Riemann Rearrangement: a conditionally convergent real series can be rearranged to converge to any real number, or to +-inf, or to diverge by oscillation; absolutely convergent series are invariant under rearrangement
Cauchy Product and Mertens Theorem: sum a_n abs. convergent, sum b_n convergent => Cauchy product converges to AB; both only conditionally convergent => may diverge
Abel's Continuity Theorem: sum a_n converges => lim_(x->1-) sum a_n x**n = sum a_n; converse needs Tauber's condition
Tauber's Theorem: lim_(x->1-) sum a_n x**n = S and n a_n -> 0 => sum a_n = S
Cesaro Summation (C,1): s_n = a_0 + ... + a_n, sigma_n = (s_0 + ... + s_n)/(n + 1); (C,1) sum = lim sigma_n; regular (convergent series keep their sum)
Hardy's Tauberian Theorem for (C,1): (C,1)-summable and a_n = O(1/n) => convergent to the same sum
Euler Transform of a Series: sum_(n>=0) (-1)**n a_n = sum_(n>=0) (-1)**n Delta**n a_0/2**(n+1) (Delta forward difference), accelerating alternating series
Leibniz Alternating Series Test (Remainder Bound): b_n decreasing to 0 => sum (-1)**n b_n converges and the remainder satisfies \|R_N\| <= b_(N+1) with the sign of the first omitted term
Uniform Convergence of Sequences of Functions: f_n -> f uniformly on E <=> sup_E \|f_n - f\| -> 0; implies pointwise convergence, preserves continuity, allows integration under the limit on compact intervals
Egorov and Pointwise Convergence: pointwise convergence on a finite measure space is uniform off sets of arbitrarily small measure
Sequential Compactness in Metric Spaces: compact <=> sequentially compact <=> complete and totally bounded
Equivalent Forms of Completeness of R: monotone convergence theorem, nested interval property, Bolzano-Weierstrass, Cauchy criterion with the Archimedean property, supremum axiom
Continued Fraction Convergence (Seidel-Stern): [b_0; b_1, b_2, ...] with b_n > 0 converges <=> sum b_n = inf
Worpitzky and Pringsheim Criteria (Continued Fractions): K(a_n/1) converges if \|a_n\| <= 1/4 (Worpitzky: all tails stay in the disc \|z\| <= 1/2); K(a_n/b_n) converges if \|b_n\| >= \|a_n\| + 1 (Pringsheim)

Limits of Sequences Table (Explicit, Recursive, and Classical):

| sequence | limit (and conditions) |
|----------|------------------------|
| **Elementary explicit sequences** | |
| 1/n**p (p > 0) | 0 |
| n/(n + 1) | 1 |
| (n**2 + 3n)/(2n**2 + 1) | 1 / 2 |
| (-1)**n / n | 0 |
| (-1)**n | DNE (limsup 1, liminf -1) |
| sin(n) | DNE (limsup 1, liminf -1: n mod 2*pi is dense) |
| sin(n*pi/2) | DNE (period 4: 0, 1, 0, -1) |
| cos(n*pi) / n | 0 |
| sqrt(n + 1) - sqrt(n) | 0 |
| sqrt(n**2 + n) - n | 1 / 2 |
| n * (sqrt(n**2 + 1) - n) | 1 / 2 |
| n**(1/n) | 1 |
| a**(1/n) (a > 0) | 1 |
| n**(1/n) - 1 ~ ln(n)/n | 0 |
| q**n | 0 (\|q\| < 1); 1 (q = 1); +inf (q > 1); DNE (q <= -1) |
| n**k * q**n | 0 (\|q\| < 1, k fixed) |
| n! / n**n | 0 |
| a**n / n! | 0 (a real) |
| n**k / a**n | 0 (a > 1) |
| ln(n) / n**p | 0 (p > 0) |
| n / ln(n) | +inf |
| (1 + 1/n)**n | e (increasing, bounded above by 3) |
| (1 + 1/n)**(n + 1) | e (decreasing) |
| (1 - 1/n)**n | 1 / e |
| (1 + x/n)**n | e**x |
| (1 + 1/n**2)**n | 1 |
| (n/(n + 1))**n | 1 / e |
| n * (e**(1/n) - 1) | 1 |
| n * ln(1 + 1/n) | 1 |
| n * sin(1/n) | 1 |
| n * (1 - cos(1/n)) | 0 |
| n**2 * (1 - cos(1/n)) | 1 / 2 |
| n * (a**(1/n) - 1) | ln(a) (a > 0) |
| sqrt(n) * (n**(1/n) - 1) | 0 (n**(1/n) - 1 ~ ln(n)/n) |
| H_n - ln(n) | gamma_E = 0.5772156649... |
| (1 + 1/2 + ... + 1/n)/ln(n) | 1 |
| sum_(k=1..n) 1/(n + k) | ln(2) |
| (1/n) * sum_(k=1..n) k/n | 1 / 2 |
| (1**p + 2**p + ... + n**p)/n**(p + 1) | 1/(p + 1) (p > -1) |
| (1 + 2 + ... + n)/n**2 | 1 / 2 |
| n!/(sqrt(2*pi*n)*(n/e)**n) | 1 |
| (n!)**(1/n)/n | 1 / e |
| ((2n)!/(n!)**2)**(1/n) | 4 |
| binomial(2n, n)/4**n * sqrt(pi*n) | 1 |
| (a**n + b**n)**(1/n) (a, b >= 0) | max(a, b) |
| (n**2 + n)**(1/2) - (n**2 - n)**(1/2) | 1 |
| n**3 / (n**3 + 2**n) | 0 |
| (1 + 1/2 + 1/4 + ... + 1/2**n) | 2 |
| sum_(k=0..n) x**k | 1/(1 - x) (\|x\| < 1) |
| sum_(k=0..n) 1/k! | e |
| sum_(k=1..n) 1/k**2 | pi**2/6 |
| sum_(k=0..n) (-1)**k/(2k + 1) | pi/4 |
| prod_(k=2..n) (1 - 1/k**2) | 1/2 |
| prod_(k=1..n) (1 + 1/k**2) | sinh(pi)/pi |
| **Recursively defined sequences** | |
| a_(n+1) = (a_n + 2/a_n)/2, a_0 > 0 | sqrt(2) (Babylonian) |
| a_(n+1) = (a_n + c/a_n)/2, a_0 > 0, c > 0 | sqrt(c) (monotone from n = 1) |
| a_(n+1) = sqrt(2 + a_n), a_0 = 0 | 2 |
| a_(n+1) = sqrt(c + a_n), a_0 >= 0, c > 0 | (1 + sqrt(1 + 4c))/2 |
| a_(n+1) = 1 + 1/a_n, a_0 = 1 | (1 + sqrt(5))/2 (ratios F_(n+1)/F_n) |
| a_(n+1) = 1/(1 + a_n), a_0 = 1 | (sqrt(5) - 1)/2 = 0.6180339... |
| a_(n+1) = a_n/2 + 1, a_0 arbitrary | 2 |
| a_(n+1) = (a_n + a_(n-1))/2 | (a_0 + 2*a_1)/3 |
| a_(n+1) = a_n**2, \|a_0\| < 1 | 0 |
| a_(n+1) = a_n**2, \|a_0\| > 1 | +inf |
| a_(n+1) = a_n**2 + 1/4, a_0 = 0 | 1/2 |
| a_(n+1) = cos(a_n), a_0 arbitrary real | 0.7390851332... (Dottie number) |
| a_(n+1) = sin(a_n), a_0 in (0, pi) | 0 (a_n ~ sqrt(3/n)) |
| a_(n+1) = ln(1 + a_n), a_0 > 0 | 0 (a_n ~ 2/n) |
| a_(n+1) = a_n - a_n**2, a_0 in (0, 1) | 0 (a_n ~ 1/n) |
| a_(n+1) = e**(-a_n) | 0.5671432904... (omega constant, W(1)) |
| a_(n+1) = a_n + 1/a_n, a_0 = 1 | +inf (a_n ~ sqrt(2n)) |
| a_(n+1) = a_n + 1/a_n**2, a_0 = 1 | +inf (a_n ~ (3n)**(1/3)) |
| a_(n+1) = a_n**2 - 2, a_0 = 3 | +inf (a_n = x**(2**n) + x**(-2**n) with x + 1/x = 3) |
| a_(n+1) = 2*a_n mod 1 | no limit for a.e. start (chaotic doubling map) |
| a_(n+1) = r*a_n*(1 - a_n) (logistic) | 0 (r <= 1); 1 - 1/r (1 < r < 3); period-2 cycle (3 < r < 1 + sqrt(6)); chaos near r = 4 |
| a_(n+1) = (1 + a_n)/(2 + a_n), a_0 = 0 | (sqrt(5) - 1)/2 |
| a_(n+1) = 1/(2 - a_n), a_0 in [0, 1) | 1 (error ~ 1/n) |
| x_(n+1) = x_n - f(x_n)/f'(x_n) (Newton) | root of f; quadratic convergence at simple roots |
| x_(n+1) = (2*x_n + a/x_n**2)/3 | cbrt(a) (Newton for x**3 = a) |
| x_(n+1) = x_n*(2 - a*x_n), x_0 in (0, 2/a) | 1/a (Newton reciprocal iteration, division-free) |
| x_(n+1) = x_n*(3 - a*x_n**2)/2, x_0 in (0, sqrt(3/a)) | 1/sqrt(a) (Newton for inverse square root) |
| a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n) | M(a_0, b_0), the arithmetic-geometric mean (common limit, quadratic) |
| a_(n+1) = (a_n + b_n)/2, b_(n+1) = 2*a_n*b_n/(a_n + b_n) | sqrt(a_0*b_0) (arithmetic-harmonic) |
| p_n/q_n of [a_0; a_1, a_2, ...] | the continued fraction value (converges at rate ~ 1/(q_n q_(n+1))) |
| a_n = (1 + 1/n)**n, b_n = (1 + 1/n)**(n + 1) | a_n increases, b_n decreases to e, a_n < e < b_n |
| a_n = sum_(k=0..n) 1/k!, b_n = a_n + 1/(n*n!) | a_n increases, b_n decreases to e (nested interval proof of irrationality) |
| a_n = (1 + 1/n)**n, c_n = sum 1/k! | c_n - a_n -> 0 (both -> e) |
| x_n = x_(n-1) + (-1)**n/n (partial sums of ln 2) | ln 2 |

==================== FINITE SUMS, PRODUCTS, AND CLOSED FORMS ====================

Finite Sums Table:

| finite sum or product | closed form (and conditions) |
|-----------------------|------------------------------|
| **Power sums and Faulhaber polynomials** | |
| sum_(k=1..n) (2k - 1) (odd numbers) | n**2 |
| sum_(k=1..n) 2k (even numbers) | n*(n + 1) |
| sum_(k=1..n) k**4 | n*(n + 1)*(2n + 1)*(3n**2 + 3n - 1)/30 |
| sum_(k=1..n) k**5 | n**2*(n + 1)**2*(2n**2 + 2n - 1)/12 |
| sum_(k=1..n) k**6 | n*(n + 1)*(2n + 1)*(3n**4 + 6n**3 - 3n + 1)/42 |
| sum_(k=1..n) k**7 | n**2*(n + 1)**2*(3n**4 + 6n**3 - n**2 - 4n + 2)/24 |
| sum_(k=1..n) (2k - 1)**2 | n*(2n - 1)*(2n + 1)/3 |
| sum_(k=1..n) (2k - 1)**3 | n**2*(2n**2 - 1) |
| sum_(k=1..n) (2k)**2 | 2n*(n + 1)*(2n + 1)/3 |
| sum_(k=1..n) k*(k + 1) | n*(n + 1)*(n + 2)/3 |
| sum_(k=1..n) k*(k + 1)*(k + 2) | n*(n + 1)*(n + 2)*(n + 3)/4 |
| sum_(k=1..n) k*(k + 1)*(k + 2)*(k + 3) | n*(n + 1)*(n + 2)*(n + 3)*(n + 4)/5 |
| sum_(k=1..n) k*(k + 1)/2 (tetrahedral numbers) | n*(n + 1)*(n + 2)/6 |
| sum_(k=1..n) k**2*(k + 1) | n*(n + 1)*(n + 2)*(3n + 1)/12 |
| sum_(k=1..n) k * k!  | (n + 1)! - 1 |
| sum_(k=1..n) (k**3 - (k - 1)**3) | n**3 (telescoping) |
| sum_(k=1..n) floor(k/2) | floor(n**2/4) |
| sum_(k=1..n) floor(n/k) | sum_(m=1..n) d(m) (number of divisors summed; = number of lattice points under the hyperbola; ~ n*ln(n) + (2*gamma_E - 1)*n) |
| sum_(k=1..n) k*floor(n/k) | sum_(m=1..n) sigma(m) (sigma = sum of divisors) |
| sum_(k=1..n) gcd(k, n) | sum_(d\\|n) d*phi(n/d) (Pillai arithmetical function) |
| sum_(k=1..n) phi(k) (Euler totient summatory) | ~ 3*n**2/pi**2 |
| **Geometric, arithmetico-geometric, and related finite sums** | |
| sum_(k=0..n) x**k | (1 - x**(n + 1))/(1 - x) (x != 1) |
| sum_(k=m..n) x**k | (x**m - x**(n + 1))/(1 - x) (x != 1) |
| sum_(k=0..n) k*x**k | x*(1 - (n + 1)*x**n + n*x**(n + 1))/(1 - x)**2 (x != 1) |
| sum_(k=0..n) k**2*x**k | x*(1 + x - (n + 1)**2*x**n + (2n**2 + 2n - 1)*x**(n + 1) - n**2*x**(n + 2))/(1 - x)**3 (x != 1) |
| sum_(k=1..n) k/2**k | 2 - (n + 2)/2**n |
| sum_(k=1..n) k*2**k | (n - 1)*2**(n + 1) + 2 |
| sum_(k=1..n) k**2*2**k | (n**2 - 2n + 3)*2**(n + 1) - 6 |
| sum_(k=0..n) (2k + 1)*x**k | (1 + x - (2n + 3)*x**(n + 1) + (2n + 1)*x**(n + 2))/(1 - x)**2 (x != 1) |
| sum_(k=0..n) 2**k | 2**(n + 1) - 1 |
| sum_(k=0..n) 3**k | (3**(n + 1) - 1)/2 |
| sum_(k=0..n) (-1)**k | (1 + (-1)**n)/2 |
| sum_(k=1..n) (-1)**k * k | (-1)**n*floor((n + 1)/2) |
| sum_(k=1..n) (-1)**(k+1) * k**2 | (-1)**(n+1)*n*(n + 1)/2 |
| sum_(k=1..n) (-1)**(k+1) * (2k - 1) | (-1)**(n+1)*n |
| **Telescoping and partial-fraction sums** | |
| sum_(k=1..n) 1/(k*(k + 1)) | n/(n + 1) |
| sum_(k=1..n) 1/(k*(k + 2)) | 3/4 - (2n + 3)/(2*(n + 1)*(n + 2)) |
| sum_(k=1..n) 1/(k*(k + 1)*(k + 2)) | 1/4 - 1/(2*(n + 1)*(n + 2)) |
| sum_(k=1..n) 1/((2k - 1)*(2k + 1)) | n/(2n + 1) |
| sum_(k=1..n) 1/((3k - 2)*(3k + 1)) | n/(3n + 1) |
| sum_(k=1..n) k/(k + 1)! | 1 - 1/(n + 1)! |
| sum_(k=1..n) (k**2 + k - 1)/(k + 2)! | 1/2 - (n + 1)/(n + 2)! |
| sum_(k=1..n) 1/(sqrt(k) + sqrt(k + 1)) | sqrt(n + 1) - 1 |
| sum_(k=1..n) ln(1 + 1/k) | ln(n + 1) |
| sum_(k=1..n) ln(1 - 1/(k + 1)**2) | ln((n + 2)/(2*(n + 1))) |
| sum_(k=1..n) atan(1/(2k**2)) | atan(n/(n + 1)) |
| sum_(k=1..n) (1/k - 1/(k + 2)) | 3/2 - 1/(n + 1) - 1/(n + 2) |
| sum_(k=2..n) 1/(k**2 - 1) | 3/4 - (2n + 1)/(2n*(n + 1)) |
| sum_(k=1..n) 1/(4k**2 - 1) | n/(2n + 1) |
| sum_(k=1..n) k/(k**4 + k**2 + 1) | n*(n + 1)/(2*(n**2 + n + 1)) |
| sum_(k=1..n) 1/(k*(k + 1)*(k + 2)*(k + 3)) | 1/18 - 1/(3*(n + 1)*(n + 2)*(n + 3)) |
| **Binomial-coefficient sums** | |
| sum_(k=0..n) C(n, k) | 2**n |
| sum_(k=0..n) k*C(n, k) | n*2**(n - 1) |
| sum_(k=0..n) k**2*C(n, k) | n*(n + 1)*2**(n - 2) |
| sum_(k=0..n) (-1)**k*C(n, k) | 0 (n >= 1) |
| sum_(k=0..n) C(n, k)**2 | C(2n, n) (Vandermonde) |
| sum_(k=0..r) C(m, k)*C(n, r - k) | C(m + n, r) (Vandermonde convolution) |
| sum_(k=r..n) C(k, r) | C(n + 1, r + 1) (hockey stick) |
| sum_(k=0..n) C(r + k, k) | C(r + n + 1, n) |
| sum_(k=0..floor(n/2)) C(n, 2k) | 2**(n - 1) (n >= 1) |
| sum_(k=0..n) (-1)**k*C(n, k)/(k + 1) | 1/(n + 1) |
| sum_(k=0..n) C(n, k)/(k + 1) | (2**(n + 1) - 1)/(n + 1) |
| sum_(k=0..n) (-1)**k*C(n, k)*k**j (0 <= j < n) | 0 (n-th difference of a polynomial of degree < n) |
| sum_(k=0..n) (-1)**k*C(n, k)*k**n | (-1)**n*n! |
| sum_(k=0..n) C(n, k)*x**k | (1 + x)**n (binomial theorem) |
| sum_(k=0..n) C(2k, k)*C(2(n - k), n - k) | 4**n |
| sum_(k=0..n) C(n, k)*F_k (Fibonacci) | F_(2n) |
| sum_(k=0..n) C(n, k)*L_k (Lucas) | L_(2n) |
| sum_(k=0..n) C(n, k)*C(n + k, k) | sum_(k) C(n,k) C(n+k,k) = central Delannoy number D(n,n) |
| sum_(k=0..n) C(k, m)*C(n - k, r) | C(n + 1, m + r + 1) (Chu-Vandermonde, upper index) |
| sum_(k=0..n) k*C(n, k)*x**k | n*x*(1 + x)**(n - 1) |
| sum_(k=0..n) C(n, k)*(-1)**k*(x - k)**n | n! (n-th finite difference of x**n) |
| **Fibonacci, Lucas, and recurrence-sequence sums (F_0 = 0, F_1 = 1; L_0 = 2, L_1 = 1)** | |
| sum_(k=1..n) F_k | F_(n + 2) - 1 |
| sum_(k=1..n) F_(2k - 1) | F_(2n) |
| sum_(k=1..n) F_(2k) | F_(2n + 1) - 1 |
| sum_(k=1..n) F_k**2 | F_n*F_(n + 1) |
| sum_(k=1..n) L_k | L_(n + 2) - 3 |
| sum_(k=1..n) L_k**2 | L_n*L_(n + 1) - 2 |
| sum_(k=0..n) F_k*F_(n - k) | (n*L_n - F_n)/5 |
| sum_(k=1..n) k*F_k | n*F_(n + 2) - F_(n + 3) + 2 |
| sum_(k=1..n) (-1)**(k+1)*F_k | 1 + (-1)**(n+1)*F_(n - 1) |
| sum_(k=0..n) F_(k + m) | F_(n + m + 2) - F_(m + 1) |
| **Harmonic-number sums** | |
| sum_(k=1..n) H_k | (n + 1)*H_n - n |
| sum_(k=1..n) 1/k**2 (H_n^(2)) | pi**2/6 - 1/n + O(1/n**2) |
| sum_(k=1..n) (-1)**(k-1)/k | H_n - H_(floor(n/2)) |
| sum_(k=1..n) H_k/k | (H_n**2 + H_n^(2))/2 where H_n^(2) = sum 1/k**2 |
| sum_(k=1..n) C(n, k)*(-1)**(k+1)/k | H_n |
| sum_(k=1..n) H_k*(-1)**(k+1)*C(n,k) | 1/n |
| sum_(k=1..n) 1/(k*C(n, k)) | (1/2**n)*sum_(j=1..n) 2**j/j |
| sum_(k=0..n) 1/C(n, k) | (n + 1)/2**(n + 1) * sum_(j=1..n+1) 2**j/j |
| **Trigonometric and root-of-unity finite sums** | |
| sum_(k=0..n-1) e**(2*pi*i*j*k/n) | n if n divides j, else 0 (orthogonality of roots of unity) |
| sum_(k=1..n) cos(k*t) | sin(n*t/2)*cos((n + 1)*t/2)/sin(t/2) (t not a multiple of 2*pi) |
| sum_(k=1..n) sin(k*t) | sin(n*t/2)*sin((n + 1)*t/2)/sin(t/2) (t not a multiple of 2*pi) |
| 1 + 2*sum_(k=1..n) cos(k*t) (Dirichlet kernel D_n) | sin((n + 1/2)*t)/sin(t/2) |
| sum_(k=0..n-1) cos(2*pi*k/n) | 0 (n >= 2) |
| sum_(k=1..n-1) sin(k*pi/n)**2 | n/2 |
| sum_(k=1..n-1) cot(k*pi/n)**2 | (n - 1)*(n - 2)/3 |
| sum_(k=1..n-1) csc(k*pi/n)**2 | (n**2 - 1)/3 |
| prod_(k=1..n-1) 2*sin(k*pi/n) | n |
| prod_(k=1..n) cos(t/2**k) | sin(t)/(2**n*sin(t/2**n)) |
| sum_(k=1..n) sin((2k - 1)*t) | sin(n*t)**2/sin(t) |
| sum_(k=1..n) cos(k*t)**2 | n/2 + sin(n*t)*cos((n + 1)*t)/(2*sin(t)) |
| sum_(k=0..n-1) (x + e**(2*pi*i*k/n)*y)**n | n*(x**n + y**n) |

==================== INFINITE SERIES SUMS AND CLASSICAL SERIES REPRESENTATIONS ====================

Infinite Series Table:

| series | sum (and conditions) |
|--------|----------------------|
| **Zeta and Dirichlet-eta values** | |
| sum_(n=1..inf) 1/n**2 | pi**2/6 (Basel) |
| sum_(n=1..inf) 1/n**4 | pi**4/90 |
| sum_(n=1..inf) 1/n**6 | pi**6/945 |
| sum_(n=1..inf) 1/n**8 | pi**8/9450 |
| sum_(n=1..inf) 1/n**10 | pi**10/93555 |
| sum_(n=1..inf) 1/n**3 | zeta(3) = 1.2020569031... (Apery constant, irrational) |
| sum_(n=1..inf) 1/n**5 | zeta(5) = 1.0369277551... |
| sum_(n=1..inf) 1/n**s | zeta(s) (Re s > 1; zeta(2k) = (-1)**(k+1)*B_(2k)*(2*pi)**(2k)/(2*(2k)!)) |
| sum_(n=1..inf) (-1)**(n-1)/n | ln(2) |
| sum_(n=1..inf) (-1)**(n-1)/n**2 | pi**2/12 |
| sum_(n=1..inf) (-1)**(n-1)/n**3 | 3*zeta(3)/4 |
| sum_(n=1..inf) (-1)**(n-1)/n**4 | 7*pi**4/720 |
| sum_(n=1..inf) (-1)**(n-1)/n**s | eta(s) = (1 - 2**(1 - s))*zeta(s) (Re s > 0) |
| sum_(n=1..inf) 1/(2n - 1)**2 | pi**2/8 |
| sum_(n=1..inf) 1/(2n - 1)**4 | pi**4/96 |
| sum_(n=1..inf) 1/(2n - 1)**s | (1 - 2**(-s))*zeta(s) (Re s > 1) |
| sum_(n=0..inf) (-1)**n/(2n + 1) | pi/4 (Gregory-Leibniz) |
| sum_(n=0..inf) (-1)**n/(2n + 1)**2 | Catalan constant G = 0.9159655941... |
| sum_(n=0..inf) (-1)**n/(2n + 1)**3 | pi**3/32 |
| sum_(n=1..inf) 1/(4n**2 - 1) | 1/2 |
| sum_(n=1..inf) 1/(n*(n + 1)) | 1 |
| sum_(n=1..inf) 1/(n*(n + 1)*(n + 2)) | 1/4 |
| sum_(n=1..inf) 1/(n**2*(n + 1)**2) | pi**2/3 - 3 |
| sum_(n=1..inf) 1/(n**2 + 1) | (pi*coth(pi) - 1)/2 |
| sum_(n=1..inf) 1/(n**2 + a**2) | (pi*a*coth(pi*a) - 1)/(2*a**2) (a != 0) |
| sum_(n=-inf..inf) 1/(n**2 + a**2) | pi*coth(pi*a)/a (a > 0) |
| sum_(n=1..inf) (-1)**n/(n**2 + a**2) | (pi*a/sinh(pi*a) - 1)/(2*a**2) (a != 0) |
| sum_(n=1..inf) 1/(n**2 - a**2) | (1 - pi*a*cot(pi*a))/(2*a**2) (a not an integer) |
| sum_(n=1..inf) mu(n)/n**s | 1/zeta(s) (Re s > 1) |
| sum_(n=1..inf) phi(n)/n**s | zeta(s - 1)/zeta(s) (Re s > 2) |
| sum_(n=1..inf) sigma(n)/n**s | zeta(s)*zeta(s - 1) (Re s > 2) |
| sum_(n=1..inf) d(n)/n**s | zeta(s)**2 (Re s > 1) |
| sum_(n=1..inf) lambda(n)/n**s (Liouville) | zeta(2s)/zeta(s) (Re s > 1) |
| sum_(n=1..inf) \|mu(n)\|/n**s | zeta(s)/zeta(2s) (Re s > 1) |
| sum_(n=1..inf) Lambda(n)/n**s | -zeta'(s)/zeta(s) (Re s > 1) |
| prod_(p prime) 1/(1 - p**(-s)) | zeta(s) (Euler product, Re s > 1) |
| sum_(p prime) 1/p**2 | 0.4522474200... (prime zeta P(2)) |
| sum_(p prime) 1/p | +inf (diverges like ln ln x over p <= x) |
| sum_(twin primes p, p + 2) (1/p + 1/(p + 2)) | B_2 = 1.9021605831... (Brun constant, converges) |
| **Geometric, power, and exponential series** | |
| sum_(n=0..inf) x**n | 1/(1 - x) (\|x\| < 1) |
| sum_(n=1..inf) n*x**n | x/(1 - x)**2 (\|x\| < 1) |
| sum_(n=1..inf) n**2*x**n | x*(1 + x)/(1 - x)**3 (\|x\| < 1) |
| sum_(n=1..inf) n**3*x**n | x*(1 + 4x + x**2)/(1 - x)**4 (\|x\| < 1) |
| sum_(n=0..inf) C(n + k, k)*x**n | 1/(1 - x)**(k + 1) (\|x\| < 1) |
| sum_(n=1..inf) n/2**n | 2 |
| sum_(n=1..inf) n**2/2**n | 6 |
| sum_(n=1..inf) n**3/2**n | 26 |
| sum_(n=0..inf) x**n/n! | e**x |
| sum_(n=0..inf) 1/n! | e |
| sum_(n=0..inf) (-1)**n/n! | 1/e |
| sum_(n=0..inf) n/n! | e |
| sum_(n=0..inf) n**2/n! | 2*e |
| sum_(n=0..inf) n**3/n! | 5*e |
| sum_(n=0..inf) n**4/n! | 15*e |
| sum_(n=0..inf) n**k/n! | B_k*e (Bell number B_k; Dobinski formula) |
| sum_(n=0..inf) 1/(2n)! | cosh(1) = 1.5430806348... |
| sum_(n=0..inf) 1/(2n + 1)! | sinh(1) = 1.1752011936... |
| sum_(n=1..inf) 1/(n*n!) | Ei(1) - gamma_E = 1.3179021514... |
| sum_(n=0..inf) 1/(n + 1)! | e - 1 |
| sum_(n=1..inf) n/(n + 1)! | 1 |
| sum_(n=1..inf) x**n/n | -ln(1 - x) (-1 <= x < 1) |
| sum_(n=1..inf) 1/(n*2**n) | ln(2) |
| sum_(n=1..inf) 1/(n*3**n) | ln(3/2) |
| sum_(n=1..inf) (-1)**(n+1)*x**n/n | ln(1 + x) (-1 < x <= 1) |
| sum_(n=0..inf) x**(2n+1)/(2n + 1) | atanh(x) (\|x\| < 1) |
| sum_(n=0..inf) (-1)**n*x**(2n+1)/(2n + 1) | atan(x) (\|x\| <= 1) |
| sum_(n=0..inf) C(2n, n)*x**(2n + 1)/(4**n*(2n + 1)) | asin(x) (\|x\| <= 1) |
| sum_(n=0..inf) C(2n, n)*x**n | 1/sqrt(1 - 4x) (\|x\| < 1/4) |
| sum_(n=0..inf) Catalan_n*x**n | (1 - sqrt(1 - 4x))/(2x) (\|x\| <= 1/4) |
| sum_(n=0..inf) (-1)**n*x**(2n)/(2n)! | cos(x) |
| sum_(n=0..inf) (-1)**n*x**(2n+1)/(2n+1)! | sin(x) |
| sum_(n=0..inf) C(a, n)*x**n | (1 + x)**a (\|x\| < 1, generalized binomial series) |
| **Binomial-reciprocal, harmonic-number, and Fibonacci series** | |
| sum_(n=0..inf) 1/C(2n, n) | 4/3 + 2*pi*sqrt(3)/27 |
| sum_(n=1..inf) 1/(n*C(2n, n)) | pi*sqrt(3)/9 |
| sum_(n=1..inf) 1/(n**2*C(2n, n)) | pi**2/18 |
| sum_(n=1..inf) (-1)**(n+1)/(n**3*C(2n, n)) | 2*zeta(3)/5 (Apery series: zeta(3) = (5/2)*sum) |
| sum_(n=1..inf) H_n/n**2 | 2*zeta(3) |
| sum_(n=1..inf) H_n/n**3 | pi**4/72 |
| sum_(n=1..inf) (-1)**(n+1)*H_n/n | pi**2/12 - ln(2)**2/2 |
| sum_(n=1..inf) H_n/(n*2**n) | pi**2/12 |
| sum_(n=1..inf) H_n*x**n | -ln(1 - x)/(1 - x) (\|x\| < 1) |
| sum_(n=1..inf) H_n/(n*(n + 1)) | pi**2/6 = zeta(2) |
| sum_(n=1..inf) H_n**2/n**2 | 17*pi**4/360 |
| sum_(n=1..inf) F_n/2**n | 2 |
| sum_(n=0..inf) F_n*x**n | x/(1 - x - x**2) (\|x\| < 1/phi) |
| sum_(n=1..inf) F_n/10**(n+1) | 1/89 |
| sum_(n=1..inf) 1/(F_n*F_(n + 2)) | 1 |
| sum_(n=2..inf) 1/(F_(n - 1)*F_(n + 1)) | 1 |
| sum_(n=1..inf) 1/F_n | 3.3598856662... (reciprocal Fibonacci constant, irrational) |
| sum_(n=0..inf) 1/F_(2**n) | (7 - sqrt(5))/2 (Millin series) |
| sum_(n=1..inf) 1/(2**n - 1) | 1.6066951524... (Erdos-Borwein constant, irrational) |
| **Euler constant and zeta-value series** | |
| gamma_E (Euler-Mascheroni) | 1 - sum_(k=2..inf) (zeta(k) - 1)/k |
| gamma_E (Euler-Mascheroni) | sum_(k=2..inf) (-1)**k*zeta(k)/k (conditionally convergent partial sums via Abel summation) |
| sum_(k=2..inf) (zeta(k) - 1) | 1 |
| sum_(k=1..inf) (zeta(2k) - 1) | 3/4 |
| sum_(k=1..inf) (zeta(2k + 1) - 1) | 1/4 |
| sum_(k=2..inf) (-1)**k*(zeta(k) - 1) | 1/2 |
| sum_(k=1..inf) zeta(2k)*x**(2k) | (1 - pi*x*cot(pi*x))/2 (\|x\| < 1) |
| sum_(k=2..inf) zeta(k)*x**(k - 1) | -gamma_E - psi(1 - x) (\|x\| < 1, psi digamma) |
| **Trigonometric (Fourier) series** | |
| sum_(n=1..inf) sin(n*x)/n | (pi - x)/2 (0 < x < 2*pi; Abel-convergent sawtooth) |
| sum_(n=1..inf) cos(n*x)/n | -ln(2*sin(x/2)) (0 < x < 2*pi) |
| sum_(n=1..inf) cos(n*x)/n**2 | pi**2/6 - pi*x/2 + x**2/4 (0 <= x <= 2*pi) |
| sum_(n=1..inf) sin(n*x)/n**3 | pi**2*x/6 - pi*x**2/4 + x**3/12 (0 <= x <= 2*pi) |
| sum_(n=1..inf) (-1)**(n+1)*sin(n*x)/n | x/2 (-pi < x < pi) |
| sum_(n=1..inf) (-1)**n*cos(n*x)/n**2 | (3*x**2 - pi**2)/12 (-pi <= x <= pi) |
| sum_(n=1..inf) sin((2n - 1)*x)/(2n - 1) | pi/4 (0 < x < pi) |
| sum_(n=1..inf) cos((2n - 1)*x)/(2n - 1)**2 | pi*(pi - 2*x)/8 (0 <= x <= pi) |
| sum_(n=0..inf) r**n*cos(n*x) | (1 - r*cos(x))/(1 - 2*r*cos(x) + r**2) (\|r\| < 1) |
| sum_(n=1..inf) r**n*sin(n*x) | r*sin(x)/(1 - 2*r*cos(x) + r**2) (\|r\| < 1) |
| 1 + 2*sum_(n=1..inf) r**n*cos(n*x) | (1 - r**2)/(1 - 2*r*cos(x) + r**2) (Poisson kernel, \|r\| < 1) |
| sum_(n=-inf..inf) delta(x - n) | sum_(k=-inf..inf) e**(2*pi*i*k*x) (Poisson summation identity in the sense of distributions) |
| **Famous pi, e, and logarithm series** | |
| pi | 4*sum_(n=0..inf) (-1)**n/(2n + 1) (Madhava-Leibniz; slow, error ~ 1/N) |
| pi | 4*(4*atan(1/5) - atan(1/239)) (Machin formula) |
| pi | 3 + 4*sum_(n=1..inf) (-1)**(n+1)/((2n)*(2n + 1)*(2n + 2)) (Nilakantha) |
| pi | sum_(k=0..inf) 16**(-k)*(4/(8k + 1) - 2/(8k + 4) - 1/(8k + 5) - 1/(8k + 6)) (Bailey-Borwein-Plouffe) |
| 1/pi | (2*sqrt(2)/9801)*sum_(n=0..inf) (4n)!*(1103 + 26390n)/((n!)**4*396**(4n)) (Ramanujan) |
| 1/pi | 12*sum_(n=0..inf) (-1)**n*(6n)!*(13591409 + 545140134n)/((3n)!*(n!)**3*640320**(3n + 3/2)) (Chudnovsky) |
| pi/2 | prod_(n=1..inf) 4n**2/(4n**2 - 1) (Wallis product) |
| 2/pi | prod_(k=1..inf) cos(pi/2**(k + 1)) (Vieta) |
| pi**2/6 | prod_(p prime) 1/(1 - p**(-2)) = zeta(2) (Euler product) |
| e | sum_(n=0..inf) 1/n! = lim (1 + 1/n)**n = 2 + 1/(2 + 2/(3 + 3/(4 + ...))) (continued fraction) |
| e | [2; 1, 2, 1, 1, 4, 1, 1, 6, 1, 1, 8, ...] (simple continued fraction) |
| ln(2) | sum_(n=1..inf) 1/(n*2**n) = sum_(n=1..inf) (-1)**(n+1)/n = (2/3)*sum_(k=0..inf) 1/((2k + 1)*9**k) |
| ln(x) | 2*sum_(k=0..inf) ((x - 1)/(x + 1))**(2k + 1)/(2k + 1) (x > 0; fast for x near 1) |
| sqrt(2) | 1 + 1/(2 + 1/(2 + 1/(2 + ...))) = [1; 2, 2, 2, ...] |
| phi = (1 + sqrt(5))/2 | [1; 1, 1, 1, ...] = 1 + 1/(1 + 1/(1 + ...)) (slowest-converging continued fraction) |
| zeta(3) | (5/2)*sum_(n=1..inf) (-1)**(n+1)/(n**3*C(2n, n)) |
| zeta(2) | 3*sum_(n=1..inf) 1/(n**2*C(2n, n)) |
| G (Catalan constant) | sum_(n=0..inf) (-1)**n/(2n + 1)**2 = (pi/8)*ln(2 + sqrt(3)) + (3/8)*sum_(n=0..inf) 1/((2n + 1)**2*C(2n, n)) |

==================== CLASSICAL SEQUENCES: CLOSED FORMS, GENERATING FUNCTIONS, ASYMPTOTICS, AND INITIAL TERMS ====================

Classical Sequences Table:

| sequence | recurrence / closed form / generating function / asymptotic / initial terms |
|----------|-------------------------------------------------------------------------------|
| **Linear recurrence sequences with closed forms** | |
| Fibonacci F_n (F_0 = 0, F_1 = 1, F_n = F_(n-1) + F_(n-2)) | Binet F_n = (phi**n - psi**n)/sqrt(5), phi = (1 + sqrt(5))/2, psi = (1 - sqrt(5))/2; OGF x/(1 - x - x**2); F_n ~ phi**n/sqrt(5); Cassini F_(n-1)*F_(n+1) - F_n**2 = (-1)**n; gcd(F_m, F_n) = F_gcd(m,n); terms (n = 0, 1, ...): 0, 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, ... |
| Lucas L_n (L_0 = 2, L_1 = 1, L_n = L_(n-1) + L_(n-2)) | L_n = phi**n + psi**n = F_(n-1) + F_(n+1); OGF (2 - x)/(1 - x - x**2); L_n**2 - 5*F_n**2 = 4*(-1)**n; F_(2n) = F_n*L_n; L_n ~ phi**n; terms (n = 0, 1, ...): 2, 1, 3, 4, 7, 11, 18, 29, 47, 76, 123, 199, ... |
| Pell P_n (P_0 = 0, P_1 = 1, P_n = 2*P_(n-1) + P_(n-2)) | P_n = ((1 + sqrt(2))**n - (1 - sqrt(2))**n)/(2*sqrt(2)); OGF x/(1 - 2x - x**2); P_n ~ (1 + sqrt(2))**n/(2*sqrt(2)); P_(n+1)/P_n -> 1 + sqrt(2); convergents of sqrt(2) are (P_n + P_(n-1))/P_n; terms (n = 0, 1, ...): 0, 1, 2, 5, 12, 29, 70, 169, 408, 985, 2378, 5741, ... |
| Pell-Lucas (companion Pell) Q_n (Q_0 = 2, Q_1 = 2, Q_n = 2*Q_(n-1) + Q_(n-2)) | Q_n = (1 + sqrt(2))**n + (1 - sqrt(2))**n; OGF (2 - 2x)/(1 - 2x - x**2); Q_n**2 - 8*P_n**2 = 4*(-1)**n; numerators of sqrt(2) convergents are Q_n/2; terms (n = 0, 1, ...): 2, 2, 6, 14, 34, 82, 198, 478, 1154, 2786, 6726, 16238, ... |
| Jacobsthal J_n (J_0 = 0, J_1 = 1, J_n = J_(n-1) + 2*J_(n-2)) | J_n = (2**n - (-1)**n)/3; OGF x/((1 + x)*(1 - 2x)); J_n = round(2**n/3); J_(n+1) = 2*J_n + (-1)**n; terms (n = 0, 1, ...): 0, 1, 1, 3, 5, 11, 21, 43, 85, 171, 341, 683, ... |
| Jacobsthal-Lucas j_n (j_0 = 2, j_1 = 1, j_n = j_(n-1) + 2*j_(n-2)) | j_n = 2**n + (-1)**n; OGF (2 - x)/((1 + x)*(1 - 2x)); terms (n = 0, 1, ...): 2, 1, 5, 7, 17, 31, 65, 127, 257, 511, 1025, 2047, ... |
| Padovan P_n (P_0 = 1, P_1 = P_2 = 0, P_n = P_(n-2) + P_(n-3)) | characteristic x**3 = x + 1 with real root rho = 1.3247179572... (plastic number); OGF (1 - x**2)/(1 - x**2 - x**3); P_n ~ c*rho**n (the shifted variant starting 1, 1, 1 has OGF (1 + x)/(1 - x**2 - x**3)); terms (n = 0, 1, ...): 1, 0, 0, 1, 0, 1, 1, 1, 2, 2, 3, 4, 5, 7, ... |
| Perrin R_n (R_0 = 3, R_1 = 0, R_2 = 2, R_n = R_(n-2) + R_(n-3)) | R_n = alpha**n + beta**n + gamma**n over the roots of x**3 = x + 1; OGF (3 - x**2)/(1 - x**2 - x**3); every prime p divides R_p (Perrin pseudoprime test); R_n ~ rho**n; terms (n = 0, 1, ...): 3, 0, 2, 3, 2, 5, 5, 7, 10, 12, 17, 22, 29, 39, ... |
| Tribonacci T_n (T_0 = T_1 = 0, T_2 = 1, T_n = T_(n-1) + T_(n-2) + T_(n-3)) | OGF x**2/(1 - x - x**2 - x**3); T_(n+1)/T_n -> 1.8392867552... (real root of x**3 = x**2 + x + 1); terms (n = 0, 1, ...): 0, 0, 1, 1, 2, 4, 7, 13, 24, 44, 81, 149, 274, 504, ... |
| Tetranacci (0, 0, 0, 1, a_n = a_(n-1) + a_(n-2) + a_(n-3) + a_(n-4)) | OGF x**3/(1 - x - x**2 - x**3 - x**4); ratio -> 1.9275619754... (real root of x**4 = x**3 + x**2 + x + 1); terms (n = 0, 1, ...): 0, 0, 0, 1, 1, 2, 4, 8, 15, 29, 56, 108, 208, 401, ... |
| Narayana's cows (a_0 = a_1 = a_2 = 1, a_n = a_(n-1) + a_(n-3)) | OGF 1/(1 - x - x**3); ratio -> 1.4655712319... (real root of x**3 = x**2 + 1); terms (n = 0, 1, ...): 1, 1, 1, 2, 3, 4, 6, 9, 13, 19, 28, 41, 60, 88, ... |
| Leonardo numbers (L_0 = L_1 = 1, L_n = L_(n-1) + L_(n-2) + 1) | L_n = 2*F_(n+1) - 1; OGF (1 - x + x**2)/((1 - x)*(1 - x - x**2)); terms (n = 0, 1, ...): 1, 1, 3, 5, 9, 15, 25, 41, 67, 109, 177, 287, ... |
| Powers of two 2**n | OGF 1/(1 - 2x); 2**n = sum_(k) C(n,k); sum_(k=0..n-1) 2**k = 2**n - 1; terms (n = 0, 1, ...): 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, ... |
| Mersenne numbers M_n = 2**n - 1 | OGF x/((1 - x)*(1 - 2x)); M_p prime for p = 2, 3, 5, 7, 13, 17, 19, 31, 61, 89, 107, 127, ... (Mersenne primes; M_n prime requires n prime); even perfect numbers are 2**(p-1)*M_p; terms (n = 0, 1, ...): 0, 1, 3, 7, 15, 31, 63, 127, 255, 511, 1023, 2047, ... |
| Fermat numbers F(n) = 2**(2**n) + 1 | F(n) = F(0)*F(1)*...*F(n-1) + 2; pairwise coprime; prime for n = 0, 1, 2, 3, 4 (3, 5, 17, 257, 65537), composite for 5 <= n <= 32; no closed OGF; terms (n = 0, 1, ...): 3, 5, 17, 257, 65537, 4294967297, ... |
| Cullen numbers C_n = n*2**n + 1 | OGF 1/(1 - x) + 2x/(1 - 2x)**2; C_n is composite for almost all n (Hooley); prime for n = 1, 141, 4713, 5795, 6611, 18496, ... (Cullen primes); terms (n = 0, 1, ...): 1, 3, 9, 25, 65, 161, 385, 897, 2049, 4609, 10241, 22529, ... |
| Woodall numbers W_n = n*2**n - 1 | W_n prime for n = 2, 3, 6, 30, 75, 81, 115, 123, 249, ...; OGF 2x/(1 - 2x)**2 - 1/(1 - x); terms (n = 0, 1, ...): -1, 1, 7, 23, 63, 159, 383, 895, 2047, 4607, 10239, 22527, ... |
| Powers of three 3**n | OGF 1/(1 - 3x); (3**n - 1)/2 = sum_(k<n) 3**k; terms (n = 0, 1, ...): 1, 3, 9, 27, 81, 243, 729, 2187, 6561, 19683, 59049, 177147, ... |
| Repunits R_n = (10**n - 1)/9 | OGF x/((1 - x)*(1 - 10x)); R_n prime only for n = 2, 19, 23, 317, 1031 (R_n prime requires n prime); terms (n = 0, 1, ...): 0, 1, 11, 111, 1111, 11111, 111111, 1111111, 11111111, 111111111, 1111111111, 11111111111, ... |
| Lucas sequence U_n(P, Q) (U_0 = 0, U_1 = 1, U_n = P*U_(n-1) - Q*U_(n-2)) | U_n = (alpha**n - beta**n)/(alpha - beta), alpha, beta roots of t**2 - P*t + Q, D = P**2 - 4Q; OGF x/(1 - P*x + Q*x**2); U_(2n) = U_n*V_n; Fibonacci = U_n(1, -1), Pell = U_n(2, -1), Jacobsthal = U_n(1, -2), n = U_n(2, 1); terms (n = 0, 1, ...): 0, 1, 3, 7, 15, 31, 63, 127, 255, 511, 1023, 2047, ... |
| Lucas sequence V_n(P, Q) (V_0 = 2, V_1 = P, V_n = P*V_(n-1) - Q*V_(n-2)) | V_n = alpha**n + beta**n; V_n**2 - D*U_n**2 = 4*Q**n; OGF (2 - P*x)/(1 - P*x + Q*x**2); V_(2n) = V_n**2 - 2*Q**n; Lucas = V_n(1, -1), Pell-Lucas = V_n(2, -1); terms (n = 0, 1, ...): 2, 3, 5, 9, 17, 33, 65, 129, 257, 513, 1025, 2049, ... |
| Triangular numbers T_n = n(n + 1)/2 | OGF x/(1 - x)**3; T_n = C(n+1, 2); T_n + T_(n-1) = n**2; 8*T_n + 1 is a perfect square; sum 1/T_n = 2; terms (n = 0, 1, ...): 0, 1, 3, 6, 10, 15, 21, 28, 36, 45, 55, 66, ... |
| Square numbers n**2 | OGF x*(1 + x)/(1 - x)**3; n**2 = T_n + T_(n-1); sum_(k=1..n) (2k - 1) = n**2; terms (n = 0, 1, ...): 0, 1, 4, 9, 16, 25, 36, 49, 64, 81, 100, 121, ... |
| Cube numbers n**3 | OGF x*(1 + 4x + x**2)/(1 - x)**4; n**3 = (sum_(k=1..n) k)**2 - (sum_(k=1..n-1) k)**2; terms (n = 0, 1, ...): 0, 1, 8, 27, 64, 125, 216, 343, 512, 729, 1000, 1331, ... |
| Tetrahedral numbers Te_n = n(n + 1)(n + 2)/6 | OGF x/(1 - x)**4; Te_n = C(n+2, 3); sum_(k=1..n) T_k; terms (n = 0, 1, ...): 0, 1, 4, 10, 20, 35, 56, 84, 120, 165, 220, 286, ... |
| Pentatope numbers C(n + 3, 4) | OGF x/(1 - x)**5; fourth diagonal of Pascal triangle; terms (n = 0, 1, ...): 0, 1, 5, 15, 35, 70, 126, 210, 330, 495, 715, 1001, ... |
| Pronic (oblong) numbers n(n + 1) | OGF 2x/(1 - x)**3; n(n + 1) = 2*T_n; product of consecutive integers; terms (n = 0, 1, ...): 0, 2, 6, 12, 20, 30, 42, 56, 72, 90, 110, 132, ... |
| Pentagonal numbers P_5(n) = n(3n - 1)/2 | OGF x*(1 + 2x)/(1 - x)**3; generalised pentagonal numbers 0, 1, 2, 5, 7, 12, 15, 22, 26, ... (n(3n -+ 1)/2) appear in Euler pentagonal theorem; terms (n = 0, 1, ...): 0, 1, 5, 12, 22, 35, 51, 70, 92, 117, 145, 176, ... |
| Hexagonal numbers H_n = n(2n - 1) | OGF x*(1 + 3x)/(1 - x)**3; H_n = T_(2n-1); every hexagonal number is triangular; terms (n = 0, 1, ...): 0, 1, 6, 15, 28, 45, 66, 91, 120, 153, 190, 231, ... |
| Heptagonal numbers n(5n - 3)/2 | OGF x*(1 + 4x)/(1 - x)**3; terms (n = 0, 1, ...): 0, 1, 7, 18, 34, 55, 81, 112, 148, 189, 235, 286, ... |
| Octagonal numbers n(3n - 2) | OGF x*(1 + 5x)/(1 - x)**3; terms (n = 0, 1, ...): 0, 1, 8, 21, 40, 65, 96, 133, 176, 225, 280, 341, ... |
| Polygonal numbers P(s, n) = ((s - 2)*n**2 - (s - 4)*n)/2 | OGF x*(1 + (s - 3)*x)/(1 - x)**3; s = 3 triangular, 4 square, 5 pentagonal, 6 hexagonal, 7 heptagonal, 8 octagonal; P(s, n) = (s - 2)*T_(n-1) + n; every positive integer is a sum of at most s s-gonal numbers (Fermat polygonal number theorem, proved by Cauchy) |
| Centered hexagonal numbers 3n(n + 1) + 1 | OGF (1 + 4x + x**2)/(1 - x)**3; differences of consecutive cubes: n**3 - (n-1)**3 = 3n(n-1) + 1; terms (n = 0, 1, ...): 1, 7, 19, 37, 61, 91, 127, 169, 217, 271, 331, 397, ... |
| Centered square numbers 2n(n + 1) + 1 | OGF (1 + x)**2/(1 - x)**3; sum of two consecutive squares n**2 + (n+1)**2; terms (n = 0, 1, ...): 1, 5, 13, 25, 41, 61, 85, 113, 145, 181, 221, 265, ... |
| Centered triangular numbers (3n**2 + 3n + 2)/2 | OGF (1 + x + x**2)/(1 - x)**3; terms (n = 0, 1, ...): 1, 4, 10, 19, 31, 46, 64, 85, 109, 136, 166, 199, ... |
| Square pyramidal numbers n(n + 1)(2n + 1)/6 | OGF x*(1 + x)/(1 - x)**4; sum_(k=1..n) k**2; only n = 1, 24 give a perfect square (cannonball problem); terms (n = 0, 1, ...): 0, 1, 5, 14, 30, 55, 91, 140, 204, 285, 385, 506, ... |
| Octahedral numbers n(2n**2 + 1)/3 | OGF x*(1 + x)**2/(1 - x)**4; terms (n = 0, 1, ...): 0, 1, 6, 19, 44, 85, 146, 231, 344, 489, 670, 891, ... |
| Star (centered 12-gonal) numbers 6n(n - 1) + 1 | OGF x*(1 + 10x + x**2)/(1 - x)**3 (n >= 1); central hexagram numbers; stella octangula numbers n*(2n**2 - 1) are a different sequence; terms (n = 1, 2, ...): 1, 13, 37, 73, 121, 181, 253, 337, 433, 541, 661, 793, ... |
| Pentagonal pyramidal numbers n**2*(n + 1)/2 | OGF x*(1 + 2x)/(1 - x)**4; terms (n = 0, 1, ...): 0, 1, 6, 18, 40, 75, 126, 196, 288, 405, 550, 726, ... |
| Dodecahedral numbers n(3n - 1)(3n - 2)/2 | third-order figurate numbers: 0, 1, 20, 84, 220, ...; terms (n = 0, 1, ...): 0, 1, 20, 84, 220, 455, 816, 1330, 2024, 2925, 4060, 5456, ... |
| Icosahedral numbers n(5n**2 - 5n + 2)/2 | 0, 1, 12, 48, 124, 255, ...; terms (n = 0, 1, ...): 0, 1, 12, 48, 124, 255, 456, 742, 1128, 1629, 2260, 3036, ... |
| **Combinatorial sequences (counting objects)** | |
| Factorial n! | EGF 1/(1 - x); n! = Gamma(n + 1); Stirling n! ~ sqrt(2*pi*n)*(n/e)**n; number of permutations of n objects; terms (n = 0, 1, ...): 1, 1, 2, 6, 24, 120, 720, 5040, 40320, 362880, 3628800, 39916800, ... |
| Double factorial n!! (n!! = n*(n - 2)!!, 0!! = (-1)!! = 1) | (2n)!! = 2**n*n!, (2n - 1)!! = (2n)!/(2**n*n!); n!!*(n - 1)!! = n!; (2n - 1)!! counts perfect matchings of 2n points; terms (n = 0, 1, ...): 1, 1, 2, 3, 8, 15, 48, 105, 384, 945, 3840, 10395, 46080, 135135, ... |
| Primorial p_n# = product of the first n primes | n = 0, 1, 2, ...: product of primes <= p_n; ln(p_n#) = theta(p_n) ~ p_n (prime number theorem); terms (n = 0, 1, ...): 1, 2, 6, 30, 210, 2310, 30030, 510510, 9699690, 223092870, ... |
| Derangements (subfactorial) !n | !n = (n - 1)*(!(n-1) + !(n-2)) = n*!(n-1) + (-1)**n; !n = n!*sum_(k=0..n) (-1)**k/k! = round(n!/e); EGF e**(-x)/(1 - x); !n/n! -> 1/e; terms (n = 0, 1, ...): 1, 0, 1, 2, 9, 44, 265, 1854, 14833, 133496, 1334961, 14684570, ... |
| Left factorial !n = sum_(k=0..n-1) k! | !n = 0, 1, 2, 4, 10, 34, ...; Kurepa conjecture: gcd(!n, n!) = 2 for n >= 2; terms (n = 0, 1, ...): 0, 1, 2, 4, 10, 34, 154, 874, 5914, 46234, ... |
| Catalan numbers C_n | C_n = C(2n, n)/(n + 1) = C(2n, n) - C(2n, n+1); C_(n+1) = sum_(i=0..n) C_i*C_(n-i); C_(n+1) = 2(2n + 1)*C_n/(n + 2); OGF (1 - sqrt(1 - 4x))/(2x); C_n ~ 4**n/(n**(3/2)*sqrt(pi)); terms (n = 0, 1, ...): 1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862, 16796, 58786, ... |
| Central binomial coefficients C(2n, n) | OGF 1/sqrt(1 - 4x); n*C(2n, n) = 2(2n - 1)*C(2n - 2, n - 1); C(2n, n) ~ 4**n/sqrt(pi*n); sum_(k) C(n,k)**2; terms (n = 0, 1, ...): 1, 2, 6, 20, 70, 252, 924, 3432, 12870, 48620, 184756, 705432, ... |
| Motzkin numbers M_n | M_(n+1) = M_n + sum_(k=0..n-1) M_k*M_(n-1-k); (n + 2)*M_n = (2n + 1)*M_(n-1) + 3(n - 1)*M_(n-2); OGF (1 - x - sqrt(1 - 2x - 3x**2))/(2x**2); M_n ~ 3**(n + 3/2)/(2*sqrt(pi)*n**(3/2)); counts lattice paths with steps U, D, H not below the axis; terms (n = 0, 1, ...): 1, 1, 2, 4, 9, 21, 51, 127, 323, 835, 2188, 5798, ... |
| Large Schroeder numbers S_n | S_n = sum_(k) Narayana-type: number of lattice paths from (0,0) to (n,n) with steps (1,0), (0,1), (1,1) staying weakly below the diagonal; (n + 1)*S_n = 3(2n - 1)*S_(n-1) - (n - 2)*S_(n-2); OGF (1 - x - sqrt(1 - 6x + x**2))/(2x); growth (3 + 2*sqrt(2))**n; terms (n = 0, 1, ...): 1, 2, 6, 22, 90, 394, 1806, 8558, 41586, 206098, 1037718, 5293446, ... |
| Little (small) Schroeder numbers s_n = S_n/2 (n >= 1) | 1, 1, 3, 11, 45, 197, 903, ...: number of bracketings of n + 1 symbols with each bracket having at least two entries; s_n = (S_n)/2; terms (n = 0, 1, ...): 1, 1, 3, 11, 45, 197, 903, 4279, 20793, 103049, ... |
| Central Delannoy numbers D(n, n) | D(n, n) = sum_(k) C(n,k)*C(n+k,k) = sum_(k) C(n,k)**2*2**k; OGF 1/sqrt(1 - 6x + x**2); D(n, n) ~ (3 + 2*sqrt(2))**n/(2*sqrt(pi*n*(3*sqrt(2) - 4))), growth rate 3 + 2*sqrt(2) = 5.8284...; terms (n = 0, 1, ...): 1, 3, 13, 63, 321, 1683, 8989, 48639, 265729, 1462563, 8097453, 45046719, ... |
| Bell numbers B_n (set partitions of n elements) | B_(n+1) = sum_(k=0..n) C(n,k)*B_k; EGF exp(e**x - 1); Dobinski B_n = (1/e)*sum_(k>=0) k**n/k!; B_n = sum_(k) S(n,k); ln(B_n) ~ n*(ln n - ln ln n - 1 + ...); terms (n = 0, 1, ...): 1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147, 115975, 678570, ... |
| Stirling numbers of the second kind S(n, k), row n = 5 | S(n, k) = k*S(n-1, k) + S(n-1, k-1); S(n, k) = (1/k!)*sum_(j=0..k) (-1)**(k-j)*C(k,j)*j**n; EGF (e**x - 1)**k/k!; x**n = sum_(k) S(n,k)*x(x-1)...(x-k+1); S(n, 2) = 2**(n-1) - 1; S(n, n-1) = C(n, 2); terms (n = 0, 1, ...): 0, 1, 15, 25, 10, 1, ... |
| Stirling numbers of the first kind (unsigned) \|s(n, k)\|, row n = 5 | \|s(n, k)\| = (n - 1)*\|s(n-1, k)\| + \|s(n-1, k-1)\|; counts permutations of n with k cycles; sum_(k) \|s(n,k)\| = n!; rising factorial x(x+1)...(x+n-1) = sum_(k) \|s(n,k)\|*x**k; \|s(n, 1)\| = (n-1)!; \|s(n, n-1)\| = C(n, 2); \|s(n,2)\| = (n-1)!*H_(n-1); terms (n = 0, 1, ...): 0, 24, 50, 35, 10, 1, ... |
| Lah numbers L(n, k), row n = 4 (k = 1..4) | L(n, k) = C(n-1, k-1)*n!/k!; x(x+1)...(x+n-1) = sum_(k) L(n,k)*x(x-1)...(x-k+1) (rising factorial in terms of falling factorials); row sums 1, 3, 13, 73, 501 (n = 1..5), the involution-related numbers of Laguerre-type; terms (n = 1, 2, ...): 24, 36, 12, 1, ... |
| Eulerian numbers A(n, k), row n = 4 (permutations of 4 with k descents) | A(n, k) = (k + 1)*A(n-1, k) + (n - k)*A(n-1, k-1); sum_(k) A(n, k) = n!; symmetric A(n, k) = A(n, n-1-k); sum_(k) A(n,k)*C(x+k, n) = x**n (Worpitzky); terms (n = 0, 1, ...): 1, 11, 11, 1, ... |
| Euler zigzag (up/down) numbers A_n | EGF sec(x) + tan(x); A_n counts alternating permutations; A_(n+1) = (1/2)*sum_(k=0..n) C(n,k)*A_k*A_(n-k) (n >= 1); A_n ~ 2*(2/pi)**(n+1)*n!; terms (n = 0, 1, ...): 1, 1, 1, 2, 5, 16, 61, 272, 1385, 7936, 50521, 353792, 2702765, 22368256, ... |
| Euler (secant) numbers \|E_(2n)\| | EGF sec(x) = sum_(n) \|E_(2n)\|*x**(2n)/(2n)!; signed Euler numbers E_(2n) = (-1)**n*\|E_(2n)\| have EGF sech(x); \|E_(2n)\| ~ 8*sqrt(n/pi)*(4n/(pi*e))**(2n); E_(2n+1) = 0; terms (n = 0, 1, ...): 1, 1, 5, 61, 1385, 50521, 2702765, 199360981, ... |
| Tangent numbers T_(2n+1) = A_(2n+1) | 1, 2, 16, 272, 7936, 353792, ...: EGF tan(x) = sum_(n>=0) T_(2n+1)*x**(2n+1)/(2n+1)!; T_(2n-1) = (-1)**(n-1)*2**(2n)*(2**(2n) - 1)*B_(2n)/(2n); terms (n = 0, 1, ...): 1, 2, 16, 272, 7936, 353792, 22368256, 1903757312, ... |
| Bernoulli numbers B_n (B_1 = -1/2 convention) | sum_(k=0..m) C(m+1, k)*B_k = 0 (m >= 1); EGF x/(e**x - 1); B_(2n) = (-1)**(n+1)*2*(2n)!*zeta(2n)/(2*pi)**(2n); B_(2n+1) = 0 (n >= 1); \|B_(2n)\| ~ 4*sqrt(pi*n)*(n/(pi*e))**(2n); von Staudt-Clausen: B_(2n) + sum_(p-1 \| 2n) 1/p is an integer; terms (n = 0, 1, ...): 1, -1/2, 1/6, 0, -1/30, 0, 1/42, 0, -1/30, 0, 5/66, 0, -691/2730, 0, ... |
| Bernoulli polynomial values B_n(0), B_n(1), B_n(1/2) | B_n(0) = B_n; B_n(1) = (-1)**n*B_n (B_1(1) = +1/2); B_n(1/2) = (2**(1-n) - 1)*B_n; B_n(x + 1) - B_n(x) = n*x**(n-1); EGF t*e**(x*t)/(e**t - 1); sum_(k=0..m-1) k**n = (B_(n+1)(m) - B_(n+1))/(n + 1); terms (n = 0, 1, ...): 1, 0, -1/12, 0, 7/240, 0, -31/1344, 0, 127/3840, 0, ... |
| Genocchi numbers G_n | G_n = 2*(1 - 2**n)*B_n: 0, 1, -1, 0, 1, 0, -3, 0, 17, 0, -155, 0, 2073, ...; EGF 2*x/(e**x + 1) = sum G_n x**n/n!; terms (n = 0, 1, ...): 0, 1, -1, 0, 1, 0, -3, 0, 17, 0, -155, 0, 2073, ... |
| Partition numbers p(n) | p(n) = sum_(k>=1) (-1)**(k+1)*(p(n - k(3k-1)/2) + p(n - k(3k+1)/2)) (Euler pentagonal); OGF prod_(k>=1) 1/(1 - x**k); p(n) ~ e**(pi*sqrt(2n/3))/(4*n*sqrt(3)) (Hardy-Ramanujan); Ramanujan congruences p(5n + 4) = 0 mod 5, p(7n + 5) = 0 mod 7, p(11n + 6) = 0 mod 11; terms (n = 0, 1, ...): 1, 1, 2, 3, 5, 7, 11, 15, 22, 30, 42, 56, 77, 101, 135, 176, 231, 297, 385, 490, ... |
| Partitions into distinct parts q(n) | OGF prod_(k>=1) (1 + x**k) = prod_(k>=1) 1/(1 - x**(2k-1)) (Euler: equals partitions into odd parts); q(n) ~ e**(pi*sqrt(n/3))/(4*3**(1/4)*n**(3/4)); terms (n = 0, 1, ...): 1, 1, 1, 2, 2, 3, 4, 5, 6, 8, 10, 12, 15, 18, 22, 27, ... |
| Fubini (ordered Bell) numbers a_n | number of weak orderings of n elements; a_n = sum_(k) k!*S(n,k); EGF 1/(2 - e**x); a_n ~ n!/(2*(ln 2)**(n+1)); terms (n = 0, 1, ...): 1, 1, 3, 13, 75, 541, 4683, 47293, 545835, 7087261, 102247563, 1622632573, ... |
| Involution numbers I_n (permutations with sigma**2 = id) | I_n = I_(n-1) + (n - 1)*I_(n-2); EGF exp(x + x**2/2); also number of Young tableaux with n cells; I_n ~ (n/e)**(n/2)*e**(sqrt(n) - 1/4)/sqrt(2); terms (n = 0, 1, ...): 1, 1, 2, 4, 10, 26, 76, 232, 764, 2620, 9496, 35696, ... |
| Riordan numbers R_n | (n + 1)*R_n = (n - 1)*(2*R_(n-1) + 3*R_(n-2)); OGF (1 + x - sqrt(1 - 2x - 3x**2))/(2*x*(1 + x)); Motzkin paths without horizontal steps at height 0; M_n = R_n + R_(n+1); terms (n = 0, 1, ...): 1, 0, 1, 1, 3, 6, 15, 36, 91, 232, 603, 1585, ... |
| Fine numbers F_n | OGF 2/(1 + 2x + sqrt(1 - 4x)); C_n = 2*F_n + F_(n-1); counts Dyck paths with no hills; terms (n = 0, 1, ...): 1, 0, 1, 2, 6, 18, 57, 186, 622, 2120, 7338, ... |
| Narayana numbers N(n, k), row n = 5 (k = 1..5) | N(n, k) = (1/n)*C(n,k)*C(n,k-1); row sums are the Catalan numbers C_n; N(n,k) = N(n, n+1-k); number of Dyck paths of semilength n with k peaks; terms (n = 1, 2, ...): 1, 10, 20, 10, 1, ... |
| Ballot numbers B(n, k) = (n - k + 1)/(n + 1)*C(n + k, k), column k = 3 | number of lattice paths with n up-steps and k down-steps (k <= n) never going below the axis; B(n, n) = C_n; Bertrand ballot: probability candidate A stays strictly ahead is (a - b)/(a + b); terms (n = 3, 4, ...): 5, 14, 28, 48, 75, 110, 154, 208, 273, ... |
| **Arithmetic functions and number-theoretic sequences** | |
| Prime numbers p_n | p_n ~ n*ln(n) (prime number theorem); p_n = n*(ln n + ln ln n - 1 + (ln ln n - 2)/ln n - ... ); Bertrand: p_(n+1) < 2*p_n; Dusart bounds n*(ln n + ln ln n - 1) < p_n < n*(ln n + ln ln n) for n >= 6; terms (n = 1, 2, ...): 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61, 67, 71, ... |
| Prime counting function pi(10**k) | pi(x) ~ x/ln(x) ~ li(x) = integral(2..x) dt/ln(t); pi(x) = li(x) + O(x*e**(-c*sqrt(ln x))); under RH \|pi(x) - li(x)\| < sqrt(x)*ln(x)/(8*pi) for x >= 2657; values for k = 1..8; terms (n = 1, 2, ...): 4, 25, 168, 1229, 9592, 78498, 664579, 5761455, ... |
| Euler totient phi(n) | phi(n) = n*prod_(p\|n) (1 - 1/p); sum_(d\|n) phi(d) = n; DGF zeta(s - 1)/zeta(s); sum_(k<=n) phi(k) ~ 3*n**2/pi**2; phi(n) >= n/(e**gamma_E*ln ln n + 3/ln ln n); terms (n = 1, 2, ...): 1, 1, 2, 2, 4, 2, 6, 4, 6, 4, 10, 4, 12, 6, 8, 8, 16, 6, 18, 8, 12, 10, 22, 8, ... |
| Mobius function mu(n) | mu(n) = (-1)**k if n is a product of k distinct primes, 0 if n has a square factor; sum_(d\|n) mu(d) = [n = 1]; DGF 1/zeta(s); Mobius inversion f = sum g <=> g(n) = sum_(d\|n) mu(n/d) f(d); terms (n = 1, 2, ...): 1, -1, -1, 0, -1, 1, -1, 0, 0, 1, -1, 0, -1, 1, 1, 0, -1, 0, -1, 0, 1, 1, -1, 0, 0, 1, 0, 0, -1, -1, ... |
| Mertens function M(n) = sum_(k<=n) mu(k) | M(n) = o(n) is equivalent to the prime number theorem; M(n) = O(n**(1/2 + eps)) for every eps iff the Riemann hypothesis holds; \|M(n)\| < sqrt(n) for n < 10**14 but the Mertens conjecture is false (Odlyzko-te Riele); terms (n = 1, 2, ...): 1, 0, -1, -1, -2, -1, -2, -2, -2, -1, -2, -2, -3, -2, -1, -1, -2, -2, -3, -3, -2, -1, -2, -2, -2, -1, -1, -1, -2, -3, ... |
| Divisor sum sigma(n) = sum_(d\|n) d | multiplicative; sigma(p**a) = (p**(a+1) - 1)/(p - 1); DGF zeta(s)*zeta(s - 1); n is perfect if sigma(n) = 2n; sum_(k<=n) sigma(k) ~ pi**2*n**2/12; Robin: sigma(n) < e**gamma_E*n*ln ln n (n > 5040) iff RH; terms (n = 1, 2, ...): 1, 3, 4, 7, 6, 12, 8, 15, 13, 18, 12, 28, 14, 24, 24, 31, 18, 39, 20, 42, 32, 36, 24, 60, ... |
| Number of divisors d(n) = tau(n) = sigma_0(n) | multiplicative; d(p**a) = a + 1; DGF zeta(s)**2; sum_(k<=n) d(k) = n*ln n + (2*gamma_E - 1)*n + O(sqrt(n)) (Dirichlet divisor problem); d(n) = O(n**eps); terms (n = 1, 2, ...): 1, 2, 2, 3, 2, 4, 2, 4, 3, 4, 2, 6, 2, 4, 4, 5, 2, 6, 2, 6, 4, 4, 2, 8, ... |
| Number of distinct prime factors omega(n) | additive; average order ln ln n (Hardy-Ramanujan); Erdos-Kac: (omega(n) - ln ln n)/sqrt(ln ln n) -> N(0, 1) in distribution; terms (n = 1, 2, ...): 0, 1, 1, 1, 1, 2, 1, 1, 1, 2, 1, 2, 1, 2, 2, 1, 1, 2, 1, 2, 2, 2, 1, 2, 1, 2, 1, 2, 1, 3, ... |
| Number of prime factors with multiplicity Omega(n) | completely additive; Liouville lambda(n) = (-1)**Omega(n); sum_(k<=n) Omega(k) = n*ln ln n + O(n); terms (n = 1, 2, ...): 0, 1, 1, 2, 1, 2, 1, 3, 2, 2, 1, 3, 1, 2, 2, 4, 1, 3, 1, 3, 2, 2, 1, 4, 2, 2, 3, 3, 1, 3, ... |
| Liouville function lambda(n) = (-1)**Omega(n) | completely multiplicative; DGF zeta(2s)/zeta(s); sum_(d\|n) lambda(d) = 1 if n is a square, else 0; Polya conjecture L(n) = sum_(k<=n) lambda(k) <= 0 fails first at n = 906150257; terms (n = 1, 2, ...): 1, -1, -1, 1, -1, 1, -1, -1, 1, 1, -1, -1, -1, 1, 1, 1, -1, -1, -1, -1, 1, 1, -1, 1, 1, 1, -1, -1, -1, -1, ... |
| Von Mangoldt function Lambda(n) | Lambda(n) = ln(p) if n = p**k (k >= 1), 0 otherwise; sum_(d\|n) Lambda(d) = ln n; DGF -zeta'(s)/zeta(s); psi(x) = sum_(n<=x) Lambda(n) ~ x (PNT); terms (n = 1, 2, ...): 0.0, 0.6931, 1.0986, 0.6931, 1.6094, 0.0, 1.9459, 0.6931, 1.0986, 0.0, 2.3979, 0.0, 2.5649, 0.0, 0.0, 0.6931, ... |
| Radical rad(n) = product of distinct primes dividing n | rad(n) = n/prod p**(a-1); abc conjecture: c < K_eps*rad(abc)**(1 + eps) for coprime a + b = c; terms (n = 1, 2, ...): 1, 2, 3, 2, 5, 6, 7, 2, 3, 10, 11, 6, 13, 14, 15, 2, 17, 6, 19, 10, 21, 22, 23, 6, ... |
| Ramanujan tau function tau(n) | q*prod_(k>=1) (1 - q**k)**24 = sum tau(n)*q**n (discriminant modular form Delta); multiplicative: tau(m*n) = tau(m)*tau(n) for gcd(m,n) = 1; Deligne: \|tau(p)\| <= 2*p**(11/2); tau(n) = sigma_11(n) mod 691; terms (n = 1, 2, ...): 1, -24, 252, -1472, 4830, -6048, -16744, 84480, -113643, -115920, 534612, -370944, ... |
| Sums of two squares r_2(n) | r_2(n) = 4*(d_1(n) - d_3(n)) (divisors = 1, 3 mod 4); theta**2: sum r_2(n) q**n; average (1/N)*sum_(n<=N) r_2(n) -> pi (Gauss circle); terms (n = 0, 1, ...): 1, 4, 4, 0, 4, 8, 0, 0, 4, 4, 8, 0, 0, 8, 0, 0, 4, 8, 4, 0, ... |
| Collatz total stopping time (steps to reach 1) of n | number of steps of the map n -> n/2 (n even), 3n + 1 (n odd) until 1 is reached; the Collatz conjecture says it is always finite; record holders: n = 1, 2, 3, 6, 7, 9, 18, 25, 27, 54, 73, 97, 129, 171, 231, 313, 327, 649, 703, 871 (27 needs 111 steps with maximum 9232); terms (n = 1, 2, ...): 0, 1, 7, 2, 5, 8, 16, 3, 19, 6, 14, 9, 9, 17, 17, 4, 12, 20, 20, 7, 7, 15, 15, 10, 23, 10, 111, 18, 18, 18, ... |
| Look-and-say sequence (Conway) | a_(n+1) = description of a_n: 1, 11, 21, 1211, 111221, 312211, 13112221, ...; length L_n ~ lambda**n with Conway constant lambda = 1.3035772690... (the unique real root of a degree-71 polynomial); terms (n = 1, 2, ...): 1, 11, 21, 1211, 111221, 312211, 13112221, 1113213211, ... |
| Look-and-say lengths | 1, 2, 2, 4, 6, 6, 8, 10, 14, 20, 26, 34, 46, 62, 78: ratio L_(n+1)/L_n -> 1.30357726903...; terms (n = 1, 2, ...): 1, 2, 2, 4, 6, 6, 8, 10, 14, 20, 26, 34, 46, 62, 78, ... |
| Thue-Morse sequence t_n = (number of 1 bits of n) mod 2 | t_(2n) = t_n, t_(2n+1) = 1 - t_n; OGF prod_(k>=0) (1 - x**(2**k)) generates (-1)**t_n; cube-free and overlap-free; its Hankel/Prouhet property: sums of equal powers over the 0 and 1 classes agree for 2**m blocks; terms (n = 0, 1, ...): 0, 1, 1, 0, 1, 0, 0, 1, 1, 0, 0, 1, 0, 1, 1, 0, 1, 0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1, 0, 0, 1, ... |
| Fibonacci word f (limit of S_n = S_(n-1) S_(n-2), S_0 = 0, S_1 = 01) | limit word 0100101001001...; f_n = floor((n + 2)/phi**2) - floor((n + 1)/phi**2) for n >= 0; Sturmian, aperiodic, frequency of the letter 0 is 1/phi; the n-th prefix S_n has length F_(n+2); terms (n = 0, 1, ...): 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, ... |
| Kolakoski sequence (self-describing run lengths of 1s and 2s) | 1, 2, 2, 1, 1, 2, 1, 2, 2, 1, 2, 2, 1, 1, 2, ...: the sequence equals its own run-length encoding; the density of 1s is conjectured to be 1/2 (open); terms (n = 1, 2, ...): 1, 2, 2, 1, 1, 2, 1, 2, 2, 1, 2, 2, 1, 1, 2, 1, 1, 2, 2, 1, 2, 1, 1, 2, 1, 2, 2, 1, 1, 2, ... |
| Golomb sequence (a_n = number of times n appears; a_1 = 1, a_(n+1) = 1 + a_(n + 1 - a(a_n))) | 1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 6, ...; non-decreasing, a_n ~ phi**(2 - phi)*n**(phi - 1); terms (n = 1, 2, ...): 1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 6, 7, 7, 7, 7, 8, 8, 8, 8, 9, ... |
| Ulam numbers (1, 2; next term is the least integer that is uniquely a sum of two earlier distinct terms) | 1, 2, 3, 4, 6, 8, 11, 13, 16, 18, 26, 28, 36, 38, 47, 48, 53, 57, 62, 69, 72, 77, 82, 87, 97, 99, ...; density about 0.074 (empirical); Ulam sequence behaviour is unproven; terms (n = 1, 2, ...): 1, 2, 3, 4, 6, 8, 11, 13, 16, 18, 26, 28, 36, 38, 47, 48, 53, 57, 62, 69, 72, 77, 82, 87, 97, 99, ... |
| Hofstadter Q-sequence (Q(1) = Q(2) = 1, Q(n) = Q(n - Q(n-1)) + Q(n - Q(n-2))) | 1, 1, 2, 3, 3, 4, 5, 5, 6, 6, 6, 8, 8, 8, 10, 9, 10, 11, 11, 12, ...; chaotic; well-definedness for all n is open; terms (n = 1, 2, ...): 1, 1, 2, 3, 3, 4, 5, 5, 6, 6, 6, 8, 8, 8, 10, 9, 10, 11, 11, 12, 12, 12, 12, 16, ... |
| Hofstadter G-sequence (G(0) = 0, G(n) = n - G(G(n-1))) | G(n) = floor((n + 1)/phi); 0, 1, 1, 2, 3, 3, 4, 4, 5, 6, 6, 7, 8, 8, 9, 9, ...; terms (n = 0, 1, ...): 0, 1, 1, 2, 3, 3, 4, 4, 5, 6, 6, 7, 8, 8, 9, 9, 10, 11, 11, 12, 12, 13, 14, 14, ... |
| Hofstadter H-sequence (H(0) = 0, H(n) = n - H(H(H(n-1)))) | H(n)/n appears numerically to converge to 0.6823278038... (real root of x**3 + x = 1); the limit is not proved; terms (n = 0, 1, ...): 0, 1, 1, 2, 3, 4, 4, 5, 5, 6, 7, 7, 8, 9, 10, 10, 11, 12, 13, 13, 14, 14, ... |
| Hofstadter-Conway $10000 sequence a(n) = a(a(n - 1)) + a(n - a(n - 1)), a(1) = a(2) = 1 | 1, 1, 2, 2, 3, 4, 4, 4, 5, 6, 7, 7, 8, 8, 8, 8, 9, ...; a(n)/n -> 1/2; a(2**k) = 2**(k-1) for all k (Conway; the limit a(n)/n -> 1/2 is a theorem); terms (n = 1, 2, ...): 1, 1, 2, 2, 3, 4, 4, 4, 5, 6, 7, 7, 8, 8, 8, 8, 9, 10, 11, 12, 12, 13, ... |
| Recaman sequence (a_0 = 0, a_n = a_(n-1) - n if positive and unused, else a_(n-1) + n) | 0, 1, 3, 6, 2, 7, 13, 20, 12, 21, 11, 22, 10, 23, 9, 24, 8, 25, 43, 62, ...; conjectured to contain every nonnegative integer; terms (n = 0, 1, ...): 0, 1, 3, 6, 2, 7, 13, 20, 12, 21, 11, 22, 10, 23, 9, 24, 8, 25, 43, 62, 42, 63, 41, 18, ... |
| Stern's diatomic sequence s(n) (s(0) = 0, s(1) = 1, s(2n) = s(n), s(2n + 1) = s(n) + s(n + 1)) | 0, 1, 1, 2, 1, 3, 2, 3, 1, 4, 3, 5, 2, 5, 3, 4, ...; s(n)/s(n+1) enumerates every positive rational exactly once (Calkin-Wilf tree); max over [2**k, 2**(k+1)] is F_(k+2); terms (n = 0, 1, ...): 0, 1, 1, 2, 1, 3, 2, 3, 1, 4, 3, 5, 2, 5, 3, 4, 1, 5, 4, 7, 3, 8, 5, 7, ... |
| Sylvester sequence s_(n+1) = s_n**2 - s_n + 1, s_0 = 2 | 2, 3, 7, 43, 1807, 3263443, 10650056950807, ...; s_n = 1 + s_0*s_1*...*s_(n-1); sum_(n>=0) 1/s_n = 1; s_n ~ c**(2**(n+1)) with c = 1.2640847353...; closest greedy Egyptian fraction expansion of 1; terms (n = 0, 1, ...): 2, 3, 7, 43, 1807, 3263443, 10650056950807, ... |
| Euclid-Mullin sequence (a_1 = 2, a_(n+1) = least prime factor of a_1*...*a_n + 1) | 2, 3, 7, 43, 13, 53, 5, 6221671, 38709183810571, ...; conjectured to contain every prime; terms (n = 1, 2, ...): 2, 3, 7, 43, 13, 53, 5, 6221671, ... |
| Josephus problem J(n) (every 2nd person eliminated, survivor position) | J(2**m + l) = 2*l + 1 (0 <= l < 2**m); J(n) = 1 + 2*n - 2**(floor(log2 n) + 1) = binary rotation left of n; J(1), J(2), ...; terms (n = 1, 2, ...): 1, 1, 3, 1, 3, 5, 7, 1, 3, 5, 7, 9, 11, 13, 15, 1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 29, 31, ... |
| Hamming (regular, 5-smooth) numbers 2**a*3**b*5**c | 1, 2, 3, 4, 5, 6, 8, 9, 10, 12, 15, 16, 18, 20, 24, 25, 27, 30, ...; counting function ~ (ln x)**3/(6*ln 2*ln 3*ln 5); terms (n = 1, 2, ...): 1, 2, 3, 4, 5, 6, 8, 9, 10, 12, 15, 16, 18, 20, 24, 25, 27, 30, 32, 36, 40, 45, 48, 50, ... |
| Lucky numbers (sieve: remove every k-th survivor, k the next surviving number) | 1, 3, 7, 9, 13, 15, 21, 25, 31, 33, 37, 43, 49, 51, 63, 67, 69, 73, 75, 79, 87, 93, 99, ...; asymptotic density like primes: n-th lucky ~ n*ln(n); terms (n = 1, 2, ...): 1, 3, 7, 9, 13, 15, 21, 25, 31, 33, 37, 43, 49, 51, 63, 67, 69, 73, 75, 79, 87, 93, 99, ... |
| Happy numbers (iterating the sum of squares of digits reaches 1) | 1, 7, 10, 13, 19, 23, 28, 31, 32, 44, 49, 68, 70, 79, 82, 86, 91, 94, 97, 100, ...; unhappy numbers enter the cycle 4, 16, 37, 58, 89, 145, 42, 20, 4; terms (n = 1, 2, ...): 1, 7, 10, 13, 19, 23, 28, 31, 32, 44, 49, 68, 70, 79, 82, 86, 91, 94, 97, 100, ... |
| Perfect numbers (sigma(n) = 2n) | 6, 28, 496, 8128, 33550336, 8589869056, ...; every even perfect number is 2**(p-1)*(2**p - 1) with 2**p - 1 prime (Euclid-Euler); odd perfect numbers unknown; terms (n = 1, 2, ...): 6, 28, 496, 8128, 33550336, 8589869056, ... |
| Amicable pairs (sigma(m) - m = n, sigma(n) - n = m) | (220, 284), (1184, 1210), (2620, 2924), (5020, 5564), (6232, 6368), (10744, 10856), ...; terms (n = 0, 1, ...): 220, 284, 1184, 1210, 2620, 2924, ... |
| Farey sequence F_n lengths \|F_n\| = 1 + sum_(k=1..n) phi(k) | 2, 3, 5, 7, 11, 13, 19, 23, 29, 33, ...; \|F_n\| ~ 3*n**2/pi**2; consecutive terms a/b < c/d satisfy b*c - a*d = 1; mediant property; terms (n = 1, 2, ...): 2, 3, 5, 7, 11, 13, 19, 23, 29, 33, ... |
| Continued fraction of e (simple) | [2; 1, 2, 1, 1, 4, 1, 1, 6, 1, 1, 8, ...] = [2; 1, 2k, 1]_(k>=1); convergents p_n/q_n: 2, 3, 8/3, 11/4, 19/7, 87/32, 106/39, 193/71, ...; terms (n = 0, 1, ...): 2, 1, 2, 1, 1, 4, 1, 1, 6, 1, 1, 8, 1, 1, 10, 1, 1, 12, 1, 1, ... |
| Continued fraction of pi (simple) | [3; 7, 15, 1, 292, 1, 1, 1, 2, 1, 3, 1, 14, 2, 1, 1, 2, 2, 2, 2, ...]; convergents 3, 22/7, 333/106, 355/113, 103993/33102, 104348/33215, ...; no pattern known; terms (n = 0, 1, ...): 3, 7, 15, 1, 292, 1, 1, 1, 2, 1, 3, 1, 14, 2, 1, 1, 2, 2, 2, 2, ... |
| Continued fraction of sqrt(2) and the golden ratio | sqrt(2) = [1; 2, 2, 2, ...] with convergents 1, 3/2, 7/5, 17/12, 41/29, 99/70, ...; phi = [1; 1, 1, 1, ...] with convergents F_(n+1)/F_n: 1, 2, 3/2, 5/3, 8/5, ...; both periodic (quadratic irrationals, Lagrange); terms (n = 0, 1, ...): 1, 2, 2, 2, 2, 2, 2, 2, ... |
| Euler constant partial sums and harmonic numbers H_n (numerators/denominators) | H_n = sum_(k=1..n) 1/k = 1, 3/2, 11/6, 25/12, 137/60, 49/20, 363/140, 761/280, ...; H_n = ln(n) + gamma_E + 1/(2n) - 1/(12n**2) + 1/(120n**4) - ...; H_n is never an integer for n >= 2; terms (n = 1, 2, ...): 1, 3/2, 11/6, 25/12, 137/60, 49/20, 363/140, 761/280, ... |
| Gregory-Leibniz partial sums 4*sum_(k=0..n) (-1)**k/(2k + 1) | 4, 8/3, 52/15, 304/105, ... -> pi; the error alternates in sign and is ~ 1/n; Euler-transformed or Richardson-accelerated versions converge much faster; terms (n = 0, 1, ...): 4, 8/3, 52/15, 304/105, ... |

==================== LINEAR RECURRENCES, GENERATING FUNCTIONS, AND Z-TRANSFORMS ====================

Linear Recurrence Theory:

Linear Recurrence with Constant Coefficients: a_(n+k) = c_1*a_(n+k-1) + ... + c_k*a_n + g(n) (homogeneous when g = 0); order k, characteristic polynomial chi(r) = r**k - c_1*r**(k-1) - ... - c_k
Characteristic Equation Method (Distinct Roots): chi has distinct roots r_1, ..., r_k => a_n = A_1*r_1**n + ... + A_k*r_k**n with A_i fixed by the initial values (Vandermonde system)
Repeated Roots: a root r of multiplicity m contributes (A_0 + A_1*n + ... + A_(m-1)*n**(m-1))*r**n
Complex Roots: a conjugate pair r = rho*e**(+-i*theta) contributes rho**n*(A*cos(n*theta) + B*sin(n*theta)) for real sequences
Second-Order Closed Form: a_(n+2) = p*a_(n+1) + q*a_n, roots r_1, r_2 = (p +- sqrt(p**2 + 4q))/2; distinct => a_n = A*r_1**n + B*r_2**n; double root r = p/2 => a_n = (A + B*n)*r**n
Non-Homogeneous Recurrence: general solution = general homogeneous solution + any particular solution; particular solutions by undetermined coefficients or variation of parameters (generating functions)
Undetermined Coefficients (Polynomial Forcing): g(n) = polynomial of degree d and 1 not a root of chi => try a polynomial of degree d; if 1 is a root of multiplicity m multiply the trial by n**m
Undetermined Coefficients (Exponential Forcing): g(n) = c*s**n and s not a root of chi => particular solution A*s**n; if s is a root of multiplicity m use A*n**m*s**n
Resonance Rule: forcing term that solves the homogeneous recurrence produces secular growth by a factor n**m, m = multiplicity of the matching root
Asymptotic Growth of Solutions: a_n = Theta(n**(m-1)*rho**n) where rho is the largest root modulus and m the multiplicity of the dominant root(s) (if no cancellation by initial values)
Stability of a Linear Recurrence: a_n -> 0 for all initial data <=> all roots satisfy \|r_i\| < 1 (Schur-Cohn / Jury criteria for polynomials); bounded for all data <=> all \|r_i\| <= 1 with those on the unit circle simple
Matrix Form of a Linear Recurrence: v_n = (a_(n+k-1), ..., a_n)**T satisfies v_(n+1) = C*v_n with the companion matrix C of chi; v_n = C**n*v_0; det(r*I - C) = chi(r)
Cayley-Hamilton and Recurrences: every entry of A**n satisfies the linear recurrence with characteristic polynomial equal to the characteristic polynomial of A
Fast Evaluation by Matrix Power: a_n in O(k**3*log n) arithmetic operations by repeated squaring of the companion matrix; for Fibonacci [[1,1],[1,0]]**n = [[F_(n+1), F_n], [F_n, F_(n-1)]]
Fast Doubling for Fibonacci: F_(2n) = F_n*(2*F_(n+1) - F_n), F_(2n+1) = F_n**2 + F_(n+1)**2 (O(log n) multiplications)
Generating Function Method (Homogeneous): A(x) = sum a_n x**n = P(x)/Q(x) with Q(x) = 1 - c_1*x - ... - c_k*x**k (reciprocal characteristic polynomial) and deg P < k determined by the initial values
Rational Generating Function Theorem: (a_n) satisfies a linear recurrence with constant coefficients <=> sum a_n x**n is a rational function
Partial Fractions to Closed Form: A(x) = sum_i sum_j C_(ij)/(1 - r_i*x)**j => a_n = sum_i sum_j C_(ij)*C(n + j - 1, j - 1)*r_i**n
Coefficient Extraction from Rational Functions: [x**n] 1/(1 - r*x)**j = C(n + j - 1, j - 1)*r**n
Z-Transform Definition: Z{a_n}(z) = sum_(n>=0) a_n*z**(-n) (region of convergence \|z\| > R); the shift property Z{a_(n+1)} = z*A(z) - z*a_0
Z-Transform Method for Recurrences: transform a_(n+2) = p*a_(n+1) + q*a_n to A(z)*(z**2 - p*z - q) = a_0*z**2 + (a_1 - p*a_0)*z, then invert by partial fractions
Z-Transform Pairs: Z{1} = z/(z - 1); Z{r**n} = z/(z - r); Z{n} = z/(z - 1)**2; Z{n*r**n} = r*z/(z - r)**2; Z{cos(n*w)} = z*(z - cos w)/(z**2 - 2*z*cos(w) + 1); Z{sin(n*w)} = z*sin(w)/(z**2 - 2*z*cos(w) + 1)
Z-Transform Properties: linearity; Z{r**n*a_n}(z) = A(z/r); Z{n*a_n} = -z*A'(z); convolution Z{a * b} = A(z)*B(z); initial value a_0 = lim_(z->inf) A(z); final value lim a_n = lim_(z->1) (z - 1)*A(z) when it exists
Inverse Z-Transform: a_n = (1/(2*pi*i)) integral over \|z\| = R of A(z)*z**(n-1) dz = sum of residues of A(z)*z**(n-1)
Linear Recurrence with Variable Coefficients (Holonomic/P-Recursive): sum_(i=0..k) p_i(n)*a_(n+i) = 0 with polynomial p_i; generating function satisfies a linear ODE with polynomial coefficients (D-finite)
Closure of D-Finite Sequences: sums, Hadamard products and Cauchy products of D-finite (P-recursive) sequences are D-finite; algebraic generating functions are D-finite
Birkhoff-Trjitzinsky Asymptotics: P-recursive sequences have asymptotic expansions of the form rho**n*n**alpha*(ln n)**beta*exp(c*n**gamma)*(1 + O(1/n))
Poincare-Perron Theorem: a_(n+k) + p_1(n)*a_(n+k-1) + ... + p_k(n)*a_n = 0 with p_i(n) -> c_i has roots r_j of lim chi of distinct moduli => a_(n+1)/a_n -> r_j for some root r_j
Berlekamp-Massey Algorithm: from 2k terms of a linear recurring sequence over a field it finds the shortest linear recurrence in O(k**2) operations
Rational Roots and Integer Sequences: integer sequences satisfying a linear recurrence with monic integer characteristic polynomial; the dominant root is an algebraic integer (Perron number if positive coefficients)
Skolem-Mahler-Lech Theorem: the zero set {n : a_n = 0} of a linear recurrence over a field of characteristic 0 is a finite union of arithmetic progressions and a finite set
Pisot Numbers and Fractional Parts: if the dominant root is a Pisot number theta > 1 then ||theta**n|| -> 0 (distance to nearest integer), e.g. phi**n is close to L_n
Binet-Type Closed Form via Roots: for a_n = sum_i A_i r_i**n the A_i = -r_i*P(1/r_i)/Q'(1/r_i) in terms of the generating function numerator P and denominator Q (simple roots)
Convolution of Recurrences: if a_n has characteristic roots {r_i} and b_n has {s_j} then a_n*b_n has roots {r_i*s_j} and a_n + b_n has roots {r_i} union {s_j}
Order of a Product of Sequences: product of recurrences of orders k and l has order at most k*l; the sum has order at most k + l
Sequence of Partial Sums: s_n = a_0 + ... + a_n satisfies a recurrence with characteristic polynomial (r - 1)*chi(r)
Subsequence of a Linear Recurrence: a_(m*n + j) satisfies a linear recurrence of order k with characteristic roots r_i**m
Linear Recurrence mod m: any linear recurrence modulo m with invertible last coefficient is purely periodic; the period divides the order of the companion matrix in GL_k(Z/m); Pisano period pi(m) for Fibonacci mod m (pi(10) = 60, pi(2) = 3, pi(5) = 20)

Solved Linear Recurrences Table:

| recurrence and initial values | closed form / generating function (and first terms) |
|-------------------------------|-----------------------------------------------------|
| a_n = 5*a_(n-1) - 6*a_(n-2), a_0 = 1, a_1 = 4 | roots 2, 3: a_n = 2*3**n - 2**n; OGF (1 - x)/((1 - 2x)*(1 - 3x)); terms (n = 0, 1, ...): 1, 4, 14, 46, 146, 454, 1394, 4246, 12866, 38854, ... |
| a_n = 4*a_(n-1) - 4*a_(n-2), a_0 = 1, a_1 = 3 | double root 2: a_n = (n + 2)*2**(n-1); OGF (1 - x)/(1 - 2x)**2; terms (n = 0, 1, ...): 1, 3, 8, 20, 48, 112, 256, 576, 1280, 2816, ... |
| a_n = 2*a_(n-1) - 2*a_(n-2), a_0 = 0, a_1 = 1 | complex roots 1 +- i = sqrt(2)*e**(+-i*pi/4): a_n = 2**(n/2)*sin(n*pi/4); OGF x/(1 - 2x + 2x**2); terms (n = 0, 1, ...): 0, 1, 2, 2, 0, -4, -8, -8, 0, 16, ... |
| a_n = a_(n-1) + 2*a_(n-2), a_0 = 2, a_1 = 1 | roots 2, -1: a_n = 2**n + (-1)**n (Jacobsthal-Lucas); terms (n = 0, 1, ...): 2, 1, 5, 7, 17, 31, 65, 127, 257, 511, ... |
| a_n = a_(n-1) - a_(n-2), a_0 = 0, a_1 = 1 | roots e**(+-i*pi/3): a_n = (2/sqrt(3))*sin(n*pi/3), period 6; terms (n = 0, 1, ...): 0, 1, 1, 0, -1, -1, 0, 1, 1, 0, ... |
| a_n = -a_(n-2), a_0 = 1, a_1 = 0 | roots +-i: a_n = cos(n*pi/2), period 4; terms (n = 0, 1, ...): 1, 0, -1, 0, 1, 0, -1, 0, 1, 0, ... |
| a_n = 3*a_(n-1) - 3*a_(n-2) + a_(n-3), a_0 = 0, a_1 = 1, a_2 = 4 | triple root 1: a_n = A + B*n + C*n**2 = n**2; sequences with (E - 1)**3 a = 0 are quadratic polynomials in n; terms (n = 0, 1, ...): 0, 1, 4, 9, 16, 25, 36, 49, 64, 81, ... |
| a_n = 6*a_(n-1) - 9*a_(n-2), a_0 = 1, a_1 = 0 | double root 3: a_n = (1 - n)*3**n; terms (n = 0, 1, ...): 1, 0, -9, -54, -243, -972, -3645, -13122, -45927, -157464, ... |
| a_n = 2*a_(n-1) + 1 (Tower of Hanoi), a_0 = 0 | a_n = 2**n - 1; terms (n = 0, 1, ...): 0, 1, 3, 7, 15, 31, 63, 127, 255, 511, ... |
| a_n = 3*a_(n-1) - 2, a_0 = 0 | fixed point 1: a_n - 1 = 3**n*(a_0 - 1) so a_n = 1 - 3**n; terms (n = 0, 1, ...): 0, -2, -8, -26, -80, -242, -728, -2186, -6560, -19682, ... |
| a_n = a_(n-1) + n, a_0 = 0 | telescoping: a_n = n*(n + 1)/2; terms (n = 0, 1, ...): 0, 1, 3, 6, 10, 15, 21, 28, 36, 45, ... |
| a_n = 2*a_(n-1) + n, a_0 = 1 | particular solution -n - 2: a_n = 3*2**n - n - 2; terms (n = 0, 1, ...): 1, 3, 8, 19, 42, 89, 184, 375, 758, 1525, ... |
| a_n = 2*a_(n-1) + 2**n (resonance), a_0 = 1 | a_n = (n + 1)*2**n; terms (n = 0, 1, ...): 1, 4, 12, 32, 80, 192, 448, 1024, 2304, 5120, ... |
| a_n = 3*a_(n-1) + 3**n (resonance), a_0 = 0 | a_n = n*3**n; terms (n = 0, 1, ...): 0, 3, 18, 81, 324, 1215, 4374, 15309, 52488, 177147, ... |
| a_n = 2*a_(n-1) + n*2**n (double resonance), a_0 = 0 | a_n = n*(n + 1)*2**(n-1); terms (n = 0, 1, ...): 0, 2, 12, 48, 160, 480, 1344, 3584, 9216, 23040, ... |
| a_n = a_(n-1) + 2**n, a_0 = 1 | a_n = 2**(n+1) - 1; terms (n = 0, 1, ...): 1, 3, 7, 15, 31, 63, 127, 255, 511, 1023, ... |
| a_n = a_(n-1) + a_(n-2), a_0 = a_1 = 1 | a_n = F_(n+1) = number of compositions of n into parts 1 and 2 (also tilings of a 1 x n strip by squares and dominoes); terms (n = 0, 1, ...): 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, ... |
| a_n = a_(n-1) + a_(n-2), a_0 = 1, a_1 = 2 | a_n = F_(n+2) = number of binary strings of length n with no two consecutive 1s; terms (n = 0, 1, ...): 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, ... |
| a_n = a_(n-1) + 2*a_(n-2), a_0 = a_1 = 1 | a_n = (2**(n+1) + (-1)**n)/3 = J_(n+1): tilings of a 2 x n board by dominoes and 2 x 2 squares; terms (n = 0, 1, ...): 1, 1, 3, 5, 11, 21, 43, 85, 171, 341, ... |
| a_n = a_(n-1) + a_(n-3), a_0 = a_1 = a_2 = 1 | Narayana's cows; real root of x**3 = x**2 + 1 is 1.4655712...; terms (n = 0, 1, ...): 1, 1, 1, 2, 3, 4, 6, 9, 13, 19, ... |
| a_n = a_0 + a_1 + ... + a_(n-1) (full history), a_0 = 1 | a_n = 2**(n-1) (n >= 1): the number of compositions of n; terms (n = 0, 1, ...): 1, 1, 2, 4, 8, 16, 32, 64, 128, 256, ... |
| a_n = 1 + a_0 + ... + a_(n-1), a_0 = 1 | a_n = 2**n; terms (n = 0, 1, ...): 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, ... |
| a_n = n*a_(n-1), a_0 = 1 | a_n = n! (first-order variable-coefficient recurrence: product of coefficients); terms (n = 0, 1, ...): 1, 1, 2, 6, 24, 120, 720, 5040, 40320, 362880, ... |
| a_n = (2n - 1)*a_(n-1), a_0 = 1 | a_n = (2n - 1)!! = (2n)!/(2**n*n!); terms (n = 0, 1, ...): 1, 1, 3, 15, 105, 945, 10395, 135135, 2027025, 34459425, ... |
| a_n = n*a_(n-1) + 1, a_0 = 1 | a_n = n!*sum_(k=0..n) 1/k! = floor(e*n!) for n >= 1; terms (n = 0, 1, ...): 1, 2, 5, 16, 65, 326, 1957, 13700, 109601, 986410, ... |
| a_n = (4n - 2)*a_(n-1)/(n + 1) (P-recursive), a_0 = 1 | a_n = C_n = C(2n, n)/(n + 1) (Catalan numbers); terms (n = 0, 1, ...): 1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862, ... |
| a_n = (n - 1)*(a_(n-1) + a_(n-2)) (P-recursive), a_0 = 1, a_1 = 0 | a_n = !n = n!*sum_(k=0..n) (-1)**k/k! (derangements); terms (n = 0, 1, ...): 1, 0, 1, 2, 9, 44, 265, 1854, 14833, 133496, ... |
| a_n = 3*a_(n-1) - a_(n-2), a_0 = 0, a_1 = 1 | roots (3 +- sqrt(5))/2 = phi**(+-2): a_n = F_(2n); terms (n = 0, 1, ...): 0, 1, 3, 8, 21, 55, 144, 377, 987, 2584, ... |
| a_n = 2*a_(n-1) + a_(n-2), a_0 = 0, a_1 = 1 | roots 1 +- sqrt(2): a_n = ((1 + sqrt(2))**n - (1 - sqrt(2))**n)/(2*sqrt(2)) (Pell numbers); terms (n = 0, 1, ...): 0, 1, 2, 5, 12, 29, 70, 169, 408, 985, ... |
| h_i = p*h_(i+1) + q*h_(i-1) (gambler's ruin), h_0 = 0, h_N = 1, p + q = 1 | h_i = (1 - (q/p)**i)/(1 - (q/p)**N) for p != q; h_i = i/N for p = q = 1/2 (probability of reaching N before 0 from i) |
| D_i = 1 + p*D_(i+1) + q*D_(i-1), D_0 = D_N = 0 (expected duration of the gambler's ruin) | D_i = i/(q - p) - (N/(q - p))*(1 - (q/p)**i)/(1 - (q/p)**N) for p != q; D_i = i*(N - i) for p = q = 1/2 |
| A**n for A = [[2, 1], [1, 2]] (eigenvalues 3 and 1) | A**n = [[(3**n + 1)/2, (3**n - 1)/2], [(3**n - 1)/2, (3**n + 1)/2]]; entries satisfy a_(n+2) = 4*a_(n+1) - 3*a_n |
| A**n for A = [[1, 1], [1, 0]] | A**n = [[F_(n+1), F_n], [F_n, F_(n-1)]]; det = (-1)**n gives Cassini's identity F_(n+1)*F_(n-1) - F_n**2 = (-1)**n |
| Fibonacci sequence modulo m (Pisano period pi(m)) | pi(2) = 3, pi(3) = 8, pi(4) = 6, pi(5) = 20, pi(10) = 60; pi(m) <= 6m with equality iff m = 2*5**k; Fibonacci mod 10 repeats with period 60 |
| a_n = 2*cos(t)*a_(n-1) - a_(n-2), a_0 = 1, a_1 = cos(t) | a_n = cos(n*t) = T_n(cos t) (Chebyshev polynomial of the first kind); with a_0 = 0, a_1 = 1 the solution is sin(n*t)/sin(t) = U_(n-1)(cos t) |

==================== DIVIDE-AND-CONQUER RECURRENCES AND NONLINEAR ITERATIONS ====================

Divide-and-Conquer and Nonlinear Recurrence Rules:

Divide-and-Conquer Recurrence: T(n) = a*T(n/b) + f(n), a >= 1, b > 1, T(1) = Theta(1); the recursion tree has log_b(n) levels with a**k nodes of cost f(n/b**k)
Master Theorem Case 1: f(n) = O(n**(log_b(a) - eps)) for some eps > 0 => T(n) = Theta(n**(log_b a))
Master Theorem Case 2: f(n) = Theta(n**(log_b a)*(log n)**k), k >= 0 => T(n) = Theta(n**(log_b a)*(log n)**(k+1))
Master Theorem Case 3: f(n) = Omega(n**(log_b(a) + eps)) and a*f(n/b) <= c*f(n) for some c < 1 (regularity) => T(n) = Theta(f(n))
Master Theorem Failure Gap: f(n) = n**(log_b a)/log n lies between cases 1 and 2 and is not covered; T(n) = 2*T(n/2) + n/log n has T(n) = Theta(n*log log n)
Akra-Bazzi Theorem: T(x) = g(x) + sum_(i=1..k) a_i*T(b_i*x + h_i(x)), a_i > 0, 0 < b_i < 1, \|h_i(x)\| = O(x/(log x)**2), g polynomially bounded => T(x) = Theta(x**p*(1 + integral(1..x) g(u)/u**(p+1) du)) where sum a_i*b_i**p = 1
Akra-Bazzi Special Case: T(n) = a*T(n/b) + n**c gives p = log_b(a) and recovers the Master Theorem (T = Theta(n**p) if c < p, Theta(n**p*log n) if c = p, Theta(n**c) if c > p)
Recursion Tree Sum: T(n) = sum_(k=0..log_b n) a**k*f(n/b**k) + Theta(n**(log_b a)) (leaves)
Unrolling (Iteration) Method: expand the recurrence repeatedly and sum the series; for T(n) = T(n-1) + f(n) get T(n) = T(0) + sum f(k)
Substitution Method: guess T(n) = O(g(n)) and prove by induction with a strengthened hypothesis (subtract a lower-order term) when the naive hypothesis fails
Change of Variables: T(2**m) = S(m) converts T(n) = 2*T(sqrt n) + log n to S(m) = 2*S(m/2) + m giving T(n) = Theta(log n*log log n)
Linear Decrease Recurrence: T(n) = T(n - 1) + f(n) => T(n) = Theta(sum f(k)); T(n) = a*T(n - 1) + f(n) with a > 1 => T(n) = Theta(a**n)
Fibonacci-Type Recurrence in Algorithms: T(n) = T(n-1) + T(n-2) + c grows as phi**n (naive Fibonacci recursion makes 2*F_(n+1) - 1 calls)
Master Theorem for Subtractive Recurrence: T(n) = a*T(n - b) + f(n) with f = Theta(n**d): a < 1 => Theta(n**d), a = 1 => Theta(n**(d+1)), a > 1 => Theta(n**d*a**(n/b))
Recurrences with Floors and Ceilings: T(n) = T(floor(n/2)) + T(ceil(n/2)) + n has the same order Theta(n*log n); exact solution sum_(k) ... = n*ceil(log2 n) + n - 2**ceil(log2 n) (merge sort comparisons bound)
Randomised Recurrence (Quicksort): C_n = n + 1 + (2/n)*sum_(k=0..n-1) C_k, C_0 = 0 => C_n = 2(n + 1)*H_n - 2n ~ 2n*ln n - 0.846n
Median-of-Medians Recurrence: T(n) <= T(n/5) + T(7n/10) + c*n gives T(n) = O(n) since 1/5 + 7/10 < 1 (Akra-Bazzi p < 1)
Karatsuba Recurrence: T(n) = 3*T(n/2) + O(n) => T(n) = Theta(n**(log2 3)) = Theta(n**1.585)
Strassen Recurrence: T(n) = 7*T(n/2) + O(n**2) => T(n) = Theta(n**(log2 7)) = Theta(n**2.807)
Schonhage-Strassen / FFT Recurrence: T(n) = 2*T(n/2) + Theta(n) => T(n) = Theta(n*log n)
Cache-Oblivious and Parallel Recurrences: work W(n) = a*W(n/b) + f(n) and span S(n) = S(n/b) + g(n) analysed separately; parallelism W/S

Fixed Points, Stability, and Iteration Rules:

Fixed Point Definition: x* with g(x*) = x*; the sequence x_(n+1) = g(x_n) converging (g continuous) has limit a fixed point
Stability of a Fixed Point (Scalar Map): g'(x*) with \|g'(x*)\| < 1 => attracting (locally asymptotically stable); \|g'(x*)\| > 1 => repelling; \|g'(x*)\| = 1 inconclusive (second-order test)
Neutral Fixed Point Cases: g'(x*) = 1 and g''(x*) != 0 => semi-stable (attracting on one side); g'(x*) = -1 with Schwarzian derivative S g(x*) < 0 => attracting, > 0 => repelling
Cobweb Analysis: staircase between y = g(x) and y = x; monotone convergence for 0 < g' < 1, spiral for -1 < g' < 0, divergence for \|g'\| > 1
Periodic Orbit Stability: an n-cycle {x_1, ..., x_n} has multiplier lambda = product g'(x_i); attracting iff \|lambda\| < 1
Sharkovsky's Theorem: continuous g: R -> R with a point of period 3 has points of every period; order 3 > 5 > 7 > ... > 2*3 > 2*5 > ... > 2**2*3 > ... > 2**3 > 2**2 > 2 > 1
Li-Yorke Theorem: period three implies chaos (uncountable scrambled set)
Period-Doubling Cascade: as the parameter r increases, a stable period 2**k orbit loses stability at r_k with (r_k - r_(k-1))/(r_(k+1) - r_k) -> delta = 4.669201609... (Feigenbaum constant, universal for unimodal maps with quadratic maximum)
Feigenbaum Constants: delta = 4.66920160910299..., alpha = 2.50290787509589... (scaling of the width of the bifurcation fork), universal across smooth unimodal maps
Lyapunov Exponent of an Orbit: lambda = lim_(n->inf) (1/n)*sum_(k=0..n-1) ln\|g'(x_k)\|; lambda > 0 indicates sensitive dependence on initial conditions (chaos); lambda < 0 stable periodic behaviour
Invariant Density (Ergodic Theory): the logistic map at r = 4 has invariant density 1/(pi*sqrt(x*(1 - x))) with Lyapunov exponent ln 2
Banach Fixed-Point Rate: x_(n+1) = g(x_n) with Lipschitz constant q < 1 converges with \|x_n - x*\| <= q**n*\|x_0 - x*\|
Newton Iteration: x_(n+1) = x_n - f(x_n)/f'(x_n); simple root => e_(n+1) ~ (f''(x*)/(2f'(x*)))*e_n**2 (quadratic); root of multiplicity m => linear with ratio (m - 1)/m; modified Newton x_n - m*f/f' restores quadratic convergence
Newton Basin of Attraction: for f(z) = z**n - 1 the Newton map has n basins with a fractal Julia boundary (Cayley's problem)
Halley's Method: x_(n+1) = x_n - 2*f*f'/(2*f'**2 - f*f''), cubic convergence; Householder methods of order d + 1 use d derivatives
Secant Method: x_(n+1) = x_n - f(x_n)*(x_n - x_(n-1))/(f(x_n) - f(x_(n-1))); order (1 + sqrt(5))/2 = 1.618...
Steffensen's Method: x_(n+1) = x_n - f(x_n)**2/(f(x_n + f(x_n)) - f(x_n)), derivative-free quadratic convergence (Aitken applied to fixed-point iteration)
Bisection: interval halving, x_n within (b - a)/2**n of a root; one bit of accuracy per step; linear convergence ratio 1/2
Regula Falsi and Illinois Method: false position converges linearly (one endpoint can stall); Illinois halves the stagnant function value restoring superlinear order about 1.442
Brent's Method: combines bisection, secant and inverse quadratic interpolation with guaranteed convergence
Babylonian (Heron) Square Root: x_(n+1) = (x_n + a/x_n)/2 converges quadratically to sqrt(a): e_(n+1) = e_n**2/(2*x_n), monotone decreasing from n = 1
Newton for Reciprocal: x_(n+1) = x_n*(2 - a*x_n) => 1 - a*x_(n+1) = (1 - a*x_n)**2 (quadratic, division-free)
Newton for Inverse Square Root: x_(n+1) = x_n*(3 - a*x_n**2)/2 => converges to 1/sqrt(a) for 0 < x_0 < sqrt(3/a)
Arithmetic-Geometric Mean Iteration: a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n) => a_n, b_n -> M(a_0, b_0); a_n - b_n decreases quadratically; M(1, sqrt(2)) = 1.19814023473... (Gauss constant 1/M(1, sqrt 2) = 0.8346268...)
Gauss AGM and Elliptic Integral: 1/M(a, b) = (2/pi)*integral(0..pi/2) dtheta/sqrt(a**2*cos**2(theta) + b**2*sin**2(theta)); K(k) = pi/(2*M(1, sqrt(1 - k**2)))
Brent-Salamin / Gauss-Legendre Algorithm for pi: a_0 = 1, b_0 = 1/sqrt(2), t_0 = 1/4, p_0 = 1; a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n), t_(n+1) = t_n - p_n*(a_n - a_(n+1))**2, p_(n+1) = 2*p_n; pi ~ (a_(n+1) + b_(n+1))**2/(4*t_(n+1)); digits double each step
Continued Fraction Convergents: p_n = a_n*p_(n-1) + p_(n-2), q_n = a_n*q_(n-1) + q_(n-2), p_(-1) = 1, q_(-1) = 0, p_0 = a_0, q_0 = 1; p_n*q_(n-1) - p_(n-1)*q_n = (-1)**(n-1)
Continued Fraction Approximation Bound: \|x - p_n/q_n\| < 1/(q_n*q_(n+1)) < 1/q_n**2; convergents are best rational approximations of the second kind; \|x - p_n/q_n\| > 1/(q_n*(q_(n+1) + q_n))
Lagrange Theorem on Continued Fractions: the continued fraction of x is eventually periodic iff x is a quadratic irrational; sqrt(d) has a purely periodic tail with palindromic period
Pell Equation Solutions via Convergents: the smallest solution of x**2 - d*y**2 = 1 is the convergent p_k/q_k of sqrt(d) at the end of the first period (k = period length - 1 if even, 2*period - 1 if odd)
Hurwitz Theorem: for irrational x infinitely many p/q satisfy \|x - p/q\| < 1/(sqrt(5)*q**2), and sqrt(5) is best possible (golden ratio is hardest to approximate)
Khinchin-Levy Theorems: for almost every x the geometric mean of the partial quotients converges to Khinchin's constant K = 2.6854520010...; q_n**(1/n) -> e**(pi**2/(12*ln 2)) = 3.2758... (Levy constant)
Gauss-Kuzmin Distribution: for almost every x the partial quotient a_n has asymptotic frequency P(a = k) = -log2(1 - 1/(k + 1)**2)
Chaos in the Doubling Map: x_(n+1) = 2*x_n mod 1 has Lyapunov exponent ln 2, periodic points dense, binary expansion shift
Rotation Map: x_(n+1) = x_n + alpha mod 1 is periodic for rational alpha and equidistributed (Weyl) for irrational alpha
Mandelbrot Orbit: z_(n+1) = z_n**2 + c, z_0 = 0; c is in the Mandelbrot set iff the orbit stays bounded iff \|z_n\| <= 2 for all n; escape radius 2
Julia Set Escape Criterion: for z_(n+1) = z_n**2 + c escape iff \|z_n\| > max(2, \|c\|) at some step
Collatz-Type Maps and Cycles: n -> n/2 or 3n + 1 has the trivial cycle 4, 2, 1; all tested n < 2**68 reach it (no proof)
Quadratic Map Conjugacy: x -> x**2 + c is conjugate to the logistic map r*x*(1 - x) with c = r/2*(1 - r/2)
Henon Map Iteration: (x, y) -> (1 - a*x**2 + y, b*x) with a = 1.4, b = 0.3 has a strange attractor of fractal dimension about 1.26

Divide-and-Conquer and Iteration Examples Table:

| recurrence or iteration | solution / limit / order |
|-------------------------|--------------------------|
| **Divide-and-conquer recurrences** | |
| T(n) = T(n/2) + 1 | Theta(log n) (binary search) |
| T(n) = T(n/2) + n | Theta(n) |
| T(n) = 2*T(n/2) + 1 | Theta(n) |
| T(n) = 2*T(n/2) + n | Theta(n*log n) (merge sort, FFT) |
| T(n) = 2*T(n/2) + n**2 | Theta(n**2) |
| T(n) = 2*T(n/2) + n*log n | Theta(n*(log n)**2) |
| T(n) = 2*T(n/2) + n/log n | Theta(n*log log n) (gap case) |
| T(n) = 3*T(n/2) + n | Theta(n**(log2 3)) (Karatsuba) |
| T(n) = 4*T(n/2) + n | Theta(n**2) |
| T(n) = 4*T(n/2) + n**2 | Theta(n**2*log n) |
| T(n) = 7*T(n/2) + n**2 | Theta(n**(log2 7)) (Strassen) |
| T(n) = 8*T(n/2) + n**2 | Theta(n**3) (naive recursive matrix multiplication) |
| T(n) = T(n/3) + T(2n/3) + n | Theta(n*log n) (Akra-Bazzi, p = 1) |
| T(n) = T(n/5) + T(7n/10) + n | Theta(n) (median of medians, p < 1) |
| T(n) = T(sqrt(n)) + 1 | Theta(log log n) |
| T(n) = 2*T(sqrt(n)) + log n | Theta(log n*log log n) |
| T(n) = T(n - 1) + n | Theta(n**2) (n*(n + 1)/2 for T(0) = 0) |
| T(n) = T(n - 1) + 1/n | H_n = ln n + gamma_E + o(1) |
| T(n) = 2*T(n - 1) + 1 | 2**n - 1 (Tower of Hanoi) |
| T(n) = T(n - 1) + T(n - 2) | Theta(phi**n) (naive Fibonacci) |
| T(n) = sum_(k=0..n-1) T(k) + 1, T(0) = 1 | 2**n |
| T(n) = (2/n)*sum_(k=0..n-1) T(k) + n | 2*n*ln n + O(n) (quicksort average) |
| C_n = n + 1 + (2/n)*sum_(k=0..n-1) C_k, C_0 = 0 | C_n = 2*(n + 1)*H_n - 2*n ~ 2*n*ln n - 0.846*n (quicksort average comparisons) |
| T(n) = T(floor(n/2)) + T(ceil(n/2)) + n - 1, T(1) = 0 | n*ceil(log2 n) - 2**ceil(log2 n) + 1 (merge sort comparisons, worst case) |
| T(n) = T(floor(n/2)) + 1, T(1) = 1 | floor(log2 n) + 1 (number of bits of n) |
| J(2n) = 2*J(n) - 1, J(2n + 1) = 2*J(n) + 1, J(1) = 1 | J(n) = 2*(n - 2**floor(log2 n)) + 1 (Josephus) |

==================== SEQUENCE TRANSFORMATIONS AND CONVERGENCE ACCELERATION ====================

Sequence Transformation and Acceleration Rules:

Sequence Transformation: a map T: (s_n) -> (t_n); regular if lim s_n = L implies lim t_n = L; accelerates (s_n) if (t_n - L)/(s_n - L) -> 0
Aitken Delta-Squared Process: t_n = s_n - (s_(n+1) - s_n)**2/(s_(n+2) - 2*s_(n+1) + s_n) = (s_n*s_(n+2) - s_(n+1)**2)/(s_(n+2) - 2*s_(n+1) + s_n)
Aitken Exactness: A(s)_n = L for all n if s_n = L + c*r**n (r != 1, c != 0): the process annihilates one geometric error term
Aitken Acceleration Theorem: s_n -> L linearly with (s_(n+1) - L)/(s_n - L) -> r, \|r\| < 1 => the Aitken sequence t_n -> L and (t_n - L)/(s_n - L) -> 0
Aitken Failure Cases: Aitken does not accelerate logarithmically convergent sequences (ratio -> 1) in general and can be unstable when the denominator is small
Steffensen's Method (Acceleration Form): apply Aitken within the fixed-point iteration x_(n+1) = g(x_n): x -> x - (g(x) - x)**2/(g(g(x)) - 2*g(x) + x); quadratic convergence for simple fixed points
Shanks Transformation: e_k(s_n) = det[[s_n, ..., s_(n+k)], [Delta s_n, ..., Delta s_(n+k)], ..., [Delta s_(n+k-1), ..., Delta s_(n+2k-1)]]/det[[Delta**2 s_n, ..., Delta**2 s_(n+k-1)], ..., [Delta**2 s_(n+k-1), ..., Delta**2 s_(n+2k-2)]]; e_1 = Aitken
Shanks Exactness: e_k(s_n) = L exactly if s_n = L + sum_(i=1..k) c_i*r_i**n (distinct r_i != 1): e_k annihilates k exponential terms
Wynn's Epsilon Algorithm: epsilon_(-1)**(n) = 0, epsilon_0**(n) = s_n, epsilon_(k+1)**(n) = epsilon_(k-1)**(n+1) + 1/(epsilon_k**(n+1) - epsilon_k**(n)); then epsilon_(2k)**(n) = e_k(s_n) (Shanks) and odd columns are auxiliary
Wynn Epsilon Singular Rule: when two entries coincide the division is singular; use the singular-rule modification or skip the column
Pade Connection: epsilon_(2k)**(n) is the [n + k / k] Pade approximant value of the series evaluated at the point whose partial sums are s_n
Richardson Extrapolation: if A(h) = A + a_1*h**p_1 + a_2*h**p_2 + ... (p_1 < p_2) then (2**(p_1)*A(h/2) - A(h))/(2**(p_1) - 1) = A + O(h**(p_2)); iterating removes successive powers
Richardson for Sequences with Power Errors: s_n = L + c/n + O(1/n**2) => 2*s_(2n) - s_n = L + O(1/n**2); s_n = L + c/n**p + ... => (2**p*s_(2n) - s_n)/(2**p - 1)
Romberg Integration: T_(k,0) = trapezoid with 2**k panels, T_(k,m) = (4**m*T_(k,m-1) - T_(k-1,m-1))/(4**m - 1); T_(k,m) has error O(h**(2m+2)); exact for polynomials up to degree 2m + 1
Bulirsch-Stoer: Richardson extrapolation in h**2 of the modified midpoint rule for ODEs with rational extrapolation
Euler-Maclaurin Basis of Richardson: the trapezoid error has an expansion in even powers of h, justifying Romberg
Euler Transform: sum_(n>=0) (-1)**n*a_n = sum_(n>=0) (-1)**n*Delta**n a_0/2**(n+1), Delta**n a_0 = sum_(k) (-1)**(n-k)*C(n,k)*a_k; accelerates alternating series with smooth a_n
Van Wijngaarden Transformation: partial averaging of consecutive partial sums repeatedly (Euler transform on partial sums) for alternating series
Cohen-Villegas-Zagier Acceleration: for alternating sum (-1)**k*a_k with a_k = integral x**k dmu, the algorithm d = (3 + sqrt 8)**n, ... gives error O((3 + sqrt 8)**(-n)) = O(5.83**(-n)) with n terms
Kummer's Transformation: replace sum a_n by sum (a_n - lambda*b_n) + lambda*sum b_n with b_n ~ a_n/lambda and sum b_n known (e.g. telescoping), improving the decay of the terms
Levin Transformations: t, u and v transforms L_k^(n)(beta, s, omega) = sum_(j) (-1)**j*C(k,j)*((beta + n + j)/(beta + n + k))**(k-1)*s_(n+j)/omega_(n+j) / sum_(j) (-1)**j*C(k,j)*((beta + n + j)/(beta + n + k))**(k-1)/omega_(n+j); t: omega_n = a_n, u: omega_n = (beta + n)*a_n, v: omega_n = a_n*a_(n+1)/(a_n - a_(n+1))
Levin-Type Model Sequence: s_n = L + omega_n*(c_0 + c_1/(n + beta) + ... + c_(k-1)/(n + beta)**(k-1)) is annihilated exactly by L_k^(n)
Brezinski theta and Iterated Aitken: theta-algorithm theta_(2k+1)**(n) = theta_(2k-1)**(n+1) + 1/Delta theta_(2k)**(n), theta_(2k+2)**(n) = theta_(2k)**(n+1) + (Delta theta_(2k)**(n+1)*Delta theta_(2k+1)**(n+1))/Delta**2 theta_(2k+1)**(n); good for logarithmic convergence
Rho Algorithm (Wynn): rho_(-1)**(n) = 0, rho_0**(n) = s_n, rho_(k+1)**(n) = rho_(k-1)**(n+1) + (k + 1)/(rho_k**(n+1) - rho_k**(n)); accelerates logarithmically convergent sequences with s_n = L + sum c_j/n**j
Cesaro Means: (C,1) sigma_n = (s_0 + ... + s_n)/(n + 1); (C,k) iterates; regular; Cesaro summability implies Abel summability with the same value
Holder Means: H_1 = Cesaro; H_k = k-fold iterated arithmetic mean; (H,k) summability is equivalent to (C,k) summability
Abel Summation Method: A(sum a_n) = lim_(x->1-) sum a_n*x**n when it exists; regular; stronger than all Cesaro methods
Borel Summation: B(sum a_n) = lim_(t->inf) e**(-t)*sum s_n*t**n/n! (exponential means of partial sums) or integral(0..inf) e**(-t)*sum a_n*t**n/n! dt
Euler (E, q) Means: t_n = (1 + q)**(-n)*sum_(k=0..n) C(n,k)*q**(n-k)*s_k; regular; Euler (E,1) mean averages binomially
Silverman-Toeplitz Regularity: a triangular matrix method (t_(nk)) is regular iff sup_n sum_k \|t_(nk)\| < inf, t_(nk) -> 0 for each k, sum_k t_(nk) -> 1
Tauberian Theorems: conditions on the terms (a_n = O(1/n), a_n >= 0 with slow variation, n*a_n -> 0) under which summability by a regular method implies convergence; Hardy-Littlewood: Abel summable with a_n = O(1/n) => convergent
Lacunary Series and Hardy: a_n = 0 except for n = n_k with n_(k+1)/n_k > q > 1 => Abel summable implies convergent (Hardy-Littlewood gap theorem)
Pade Approximants as Transformations: the [n/m] Pade approximant of f(x) = sum a_k x**k matches the first n + m + 1 coefficients; epsilon algorithm computes the staircase sequence; Stieltjes series have convergent Pade sequences
Continued-Fraction Acceleration: the even part of a continued fraction K(a_n/b_n) corresponds to the Euler-type contraction of the convergents; Stern-Stolz and Pringsheim theorems control convergence
Anderson Acceleration: for fixed-point iterations x_(k+1) = g(x_k) form x_(k+1) = sum_i alpha_i*g(x_(k-m+i)) with alpha minimising the combined residual \|sum alpha_i*(g(x_i) - x_i)\|, sum alpha_i = 1; equivalent to a multi-secant quasi-Newton method and related to GMRES for linear g
Nesterov Acceleration of Gradient Descent: x_(k+1) = y_k - (1/L)*grad f(y_k), y_(k+1) = x_(k+1) + (k/(k + 3))*(x_(k+1) - x_k), y_0 = x_0; f(x_k) - f* = O(L*\|x_0 - x*\|**2/k**2) for convex L-smooth f (optimal among first-order methods); for mu-strongly convex f with constant momentum (sqrt(L) - sqrt(mu))/(sqrt(L) + sqrt(mu)) the rate is (1 - sqrt(mu/L))**k
Chebyshev Semi-Iterative Method: the polynomial acceleration x_k = p_k(A)*x_0 with p_k = T_k((b + a - 2t)/(b - a))/T_k((b + a)/(b - a)) minimises the worst residual over spectrum [a, b]; rate ((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k
Dekker-Type Convergence Acceleration for Sums: sum_(k=1..n) a_k with a_k ~ c/k**2: s_n = L - c/n + O(1/n**2); correct by adding c/n (or the Euler-Maclaurin tail integral(n..inf) a(x) dx)
Euler-Maclaurin Tail Estimate: sum_(k>n) f(k) = integral(n..inf) f - f(n)/2 - sum_(j>=1) B_(2j)*f^(2j-1)(n)/(2j)! (asymptotic)

Convergence Acceleration Examples Table:

| series / sequence and method | result |
|------------------------------|--------|
| Leibniz series pi/4 = sum (-1)**k/(2k + 1): partial sums s_0..s_11 | s_11 = 0.7646006915 (error 2.1e-02); Aitken delta-squared A(s) at n = 9: 0.7853516796 (error 4.6e-05); twice-iterated Aitken at n = 7: 0.7853977157 (error 4.5e-07) |
| Wynn epsilon algorithm on the same partial sums s_0..s_11 | epsilon_8 (Shanks e_4 transform of s_3..s_11) = 0.7853981601 (error 3.3e-09) versus unaccelerated error 2.1e-02 |
| Alternating harmonic series ln(2) = sum (-1)**k/(k + 1): s_0..s_11 | s_11 = 0.6532106782 (error 4.0e-02); Aitken at n = 9: 0.6930657507 (error 8.1e-05) |
| Euler transform of ln(2) = sum (-1)**n/(n + 1) = sum (-1)**n*Delta**n a_0/2**(n+1) | with a_n = 1/(n + 1): Delta**n a_0 = (-1)**n/(n + 1), so the transformed series is sum 1/((n + 1)*2**(n+1)) = ln 2; 15 terms give 0.6931453746 (error 1.8e-06) |
| Fixed-point iteration x_(n+1) = cos(x_n), x_0 = 1 (limit 0.7390851332) | x_8 = 0.7504177618 (error 1.1e-02); Aitken at n = 6: 0.7389922430 (error 9.3e-05); Steffensen (Aitken applied inside the iteration) from x_0 = 1 reaches machine precision within 5 steps |
| Richardson extrapolation for sum_(k<=n) 1/k**2 (error ~ 1/n - 1/(2n**2) + ...): R(n) = 2*s_(2n) - s_n | R(10) = 1.64255876, R(20) = 1.64432468, R(40) = 1.64477977 vs pi**2/6 = 1.64493407; error O(1/n**2) |
| Romberg integration of integral(0..1) e**x dx = e - 1 (trapezoid T_k with 2**k panels, k = 0..4, then Richardson columns) | T_4 = 1.7188411286 (error 5.6e-04); R(4,4) = 1.718281828459 (error 3.3e-14) |
| s_n = 2*(1 - 2**(-n)) (partial sums of a geometric series) | Aitken is exact: A(s)_n = 2 for every n (Shanks e_1 annihilates one exponential term) |
| s_n = 1 + 2**(-n) + 4**(-n) | Shanks e_2 (epsilon_4) is exact: e_2(s_n) = 1 for every n; in general e_k annihilates k exponential terms |
| Cesaro (C,1) mean of s_n = 1 - 1 + 1 - ... (Grandi), partial sums 1, 0, 1, 0, ... | (s_0 + ... + s_n)/(n + 1) -> 1/2; Abel sum lim_(x->1-) 1/(1 + x) = 1/2 |
| Levin u-transform of partial sums s_n (a_n the n-th term, remainder estimate omega_n = (n + 1)*a_n) | L_k^(n) = sum_(j=0..k) w_j*s_(n+j) / sum_(j=0..k) w_j with w_j = (-1)**j*C(k,j)*((n + j + 1)/(n + k + 1))**(k-1)/((n + j + 1)*a_(n+j)); effective for logarithmically convergent series: for zeta(2) = sum 1/m**2 with n = 0, k = 10 (11 partial sums) the error is about 3e-10 |

==================== DIFFERENCE CALCULUS ON SEQUENCES ====================

Difference Calculus Rules:

Difference Operators on Sequences: Delta a_n = a_(n+1) - a_n (forward), nabla a_n = a_n - a_(n-1) (backward), E a_n = a_(n+1) (shift), delta a_n = a_(n+1/2) - a_(n-1/2) (central), mu a_n = (a_(n+1/2) + a_(n-1/2))/2 (average)
Operator Identities: E = 1 + Delta = (1 - nabla)**(-1); Delta = E*nabla; delta = E**(1/2) - E**(-1/2); Delta**n = (E - 1)**n = sum_(k) (-1)**(n-k)*C(n,k)*E**k
Linearity of Delta: Delta(c*a + d*b) = c*Delta a + d*Delta b; Delta commutes with E and with itself; Delta is a bounded operator on l**inf with norm 2
Characterisation of Polynomial Sequences: a_n is a polynomial of degree d in n iff Delta**(d+1) a = 0 and Delta**d a != 0; then Delta**d a_n = d!*(leading coefficient)
Newton Series Expansion: a_n = sum_(k>=0) C(n, k)*Delta**k a_0 (finite sum for polynomial sequences; formal otherwise); the coefficients Delta**k a_0 are the binomial transform of a
Binomial Transform: b_n = sum_(k) C(n,k)*a_k, a_n = sum_(k) (-1)**(n-k)*C(n,k)*b_k; EGF B(x) = e**x*A(x); OGF B(x) = A(x/(1 - x))/(1 - x)
Stirling Transform: b_n = sum_(k) S(n,k)*a_k with S the Stirling numbers of the second kind (EGF B(x) = A(e**x - 1)); inverse uses signed Stirling numbers of the first kind
Difference Equation Order and Solutions: a linear difference equation of order k has a k-dimensional solution space; the homogeneous equation sum_(i) p_i(n)*E**i a_n = 0 with p_0, p_k nonvanishing has solutions determined by k initial values
Casoratian (Discrete Wronskian): C(n) = det[y_j(n + i - 1)]_(i,j=1..k); solutions y_1, ..., y_k are linearly independent iff C(0) != 0; C(n + 1) = (-1)**k*p_0(n)/p_k(n)*C(n)
Variation of Parameters (Discrete): particular solution of a_(n+1) = p(n)*a_n + g(n) is a_n = P(n)*(a_0 + sum_(k<n) g(k)/P(k + 1)) with P(n) = product_(j<n) p(j)
First-Order Linear Difference Equation: a_(n+1) = p*a_n + q has solution a_n = p**n*(a_0 - q/(1 - p)) + q/(1 - p) (p != 1) and a_n = a_0 + n*q (p = 1)
Abel's Transformation: sum_(k=m..n) a_k*Delta b_k = a_(n+1)*b_(n+1) - a_m*b_m - sum_(k=m..n) b_(k+1)*Delta a_k; summation by parts for series tests (Dirichlet, Abel)
Summability by the Antidifference: sum f(k) is Gosper-summable if there is a hypergeometric antidifference; Gosper's algorithm decides this: t_(k+1)/t_k = rational function => find polynomial solution of a linear equation
Zeilberger's Algorithm: finds a recurrence in n for definite sums F(n) = sum_k t(n, k) with t hypergeometric in both arguments (creative telescoping)
Hypergeometric Term: t_(k+1)/t_k is a rational function of k; Delta-closed form sums exist for C(n,k)-type terms only in special cases (Gosper-summable: sum k*k!, sum 1/(k(k+1)); not Gosper-summable: sum C(n,k), sum 1/k)
Wilf-Zeilberger Pairs: F(n+1,k) - F(n,k) = G(n,k+1) - G(n,k) proves identities sum_k F(n,k) = const; example: sum_k C(n,k) = 2**n with F(n,k) = C(n,k)/2**n
Chebyshev and Orthogonal Difference Equations: Hahn, Krawtchouk, Meixner, Charlier polynomials are eigenfunctions of second-order difference operators (discrete classical orthogonal polynomials)
Discrete Laplacian: (L a)_n = a_(n+1) - 2*a_n + a_(n-1) = Delta nabla a_n; eigenvectors e**(i*n*theta) with eigenvalue -4*sin**2(theta/2); on a cycle Z/NZ the eigenvalues are -4*sin**2(pi*k/N)
Discrete Heat Equation: u_n(t + dt) = u_n + (dt/h**2)*(u_(n+1) - 2*u_n + u_(n-1)) is stable iff dt/h**2 <= 1/2 (von Neumann)
Discrete Fourier Transform of a Sequence: A_k = sum_(n=0..N-1) a_n*e**(-2*pi*i*n*k/N), a_n = (1/N)*sum_k A_k*e**(2*pi*i*n*k/N); circular convolution <-> product; Delta a corresponds to multiplication by (e**(2*pi*i*k/N) - 1)
Summation of Series via Differences: sum_(n>=0) a_n x**n with Delta**k a eventually zero is rational with denominator (1 - x)**k
Mean Value Theorem for Differences: a_n = f(n) with f in C**1 => Delta a_n = f'(xi) for some xi in (n, n + 1); Delta**k a_n = f^(k)(xi) for some xi in (n, n + k)
Gregory-Newton Interpolation Error: f(x) - sum_(k<=m) C(s,k)*Delta**k f(x_0) = f^(m+1)(xi)*h**(m+1)*C(s, m + 1) with s = (x - x_0)/h
Difference Tables and Error Detection: for data equal to a polynomial plus noise the k-th differences amplify noise by up to 2**k; used to locate outliers
Cardinal Series (Sampling): band-limited f(t) = sum_n f(n*T)*sinc((t - n*T)/T) (Shannon-Whittaker); the sampling sequence determines f uniquely when the bandwidth < 1/(2T)
Discrete Calculus Analogies: Delta <-> d/dx; n^(k) <-> x**k; 2**n <-> e**x; sum <-> integral; summation by parts <-> integration by parts; Newton series <-> Taylor series

Difference Calculus Identities Table:

| identity | statement (and conditions) |
|----------|----------------------------|
| Forward difference operator Delta f(n) | Delta f(n) = f(n + 1) - f(n); Delta**k f(n) = sum_(j=0..k) (-1)**(k-j)*C(k,j)*f(n + j) |
| Shift, backward and central operators | E f(n) = f(n + 1) = (1 + Delta) f(n); nabla f(n) = f(n) - f(n - 1); delta f(n) = f(n + 1/2) - f(n - 1/2); E = e**D (D = d/dx for functions of a real variable); Delta = e**D - 1, so D = ln(1 + Delta) = Delta - Delta**2/2 + Delta**3/3 - ... |
| Newton forward-difference formula | f(n) = sum_(k=0..n) C(n,k)*Delta**k f(0) (n a nonnegative integer); f(x) = sum_(k>=0) C(x,k)*Delta**k f(0) for polynomial f (finite sum) |
| Falling factorial n^(k) = n*(n - 1)*...*(n - k + 1) | Delta n^(k) = k*n^(k-1); n^(0) = 1; n^(k) = k!*C(n,k); x**n = sum_(k) S(n,k)*x^(k) (Stirling numbers of the second kind) |
| Rising factorial n^[k] = n*(n + 1)*...*(n + k - 1) | Delta n^[k] = k*(n + 1)^[k-1]; n^[k] = (n + k - 1)^(k); x^[n] = sum_(k) \|s(n,k)\|*x**k (unsigned Stirling numbers of the first kind) |
| Indefinite sum of falling factorials | sum_(n=a..b-1) n^(k) = (b^(k+1) - a^(k+1))/(k + 1) (discrete analogue of integral x**k dx) |
| Antidifference of binomial coefficients | Delta C(n, k) = C(n, k - 1); sum_(j=0..n-1) C(j, k) = C(n, k + 1) (hockey stick) |
| Difference of an exponential | Delta a**n = (a - 1)*a**n; sum_(n=0..N-1) a**n = (a**N - 1)/(a - 1) (a != 1) |
| Product rule for differences | Delta(u*v)(n) = u(n)*Delta v(n) + v(n + 1)*Delta u(n) = u(n + 1)*Delta v(n) + v(n)*Delta u(n) |
| Quotient rule for differences | Delta(u/v)(n) = (v(n)*Delta u(n) - u(n)*Delta v(n))/(v(n)*v(n + 1)) |
| Leibniz rule for higher differences | Delta**n(u*v)(m) = sum_(k=0..n) C(n,k)*Delta**k u(m)*Delta**(n-k) v(m + k) |
| Summation by parts (Abel) | sum_(n=a..b-1) u(n)*Delta v(n) = u(b)*v(b) - u(a)*v(a) - sum_(n=a..b-1) v(n + 1)*Delta u(n) |
| Fundamental theorem of finite calculus | sum_(n=a..b-1) Delta F(n) = F(b) - F(a); if Delta F = f then F is an antidifference (indefinite sum) of f, unique up to a periodic function of period 1 |
| Differences of polynomials | deg P = d => deg Delta P = d - 1 and Delta**d P = d!*(leading coefficient); Delta**(d+1) P = 0; conversely a sequence with Delta**(d+1) a = 0 is a polynomial of degree <= d in n |
| Difference of a power n**k | Delta n**k = sum_(j=0..k-1) C(k,j)*n**j; Delta n**2 = 2n + 1, Delta n**3 = 3n**2 + 3n + 1 |
| Difference of factorial, harmonic, and alternating sequences | Delta n! = n*n!; Delta H_n = 1/(n + 1); Delta (-1)**n = -2*(-1)**n; Delta 2**n = 2**n; Delta F_n = F_(n-1) (Fibonacci) |
| Difference of trigonometric sequences | Delta sin(a*n + b) = 2*sin(a/2)*cos(a*n + a/2 + b); Delta cos(a*n + b) = -2*sin(a/2)*sin(a*n + a/2 + b) |
| Difference of logarithm and Gamma functions | Delta ln n = ln(1 + 1/n); Delta ln Gamma(n) = ln n; Delta psi(n) = 1/n (digamma); sum_(n=1..N-1) ln n = ln((N - 1)!) |
| Euler-Maclaurin summation formula | sum_(k=a..b) f(k) = integral(a..b) f(x) dx + (f(a) + f(b))/2 + sum_(j=1..m) B_(2j)/(2j)!*(f^(2j-1)(b) - f^(2j-1)(a)) + R_m, R_m = -integral(a..b) B_(2m)(x - floor(x))/(2m)!*f^(2m)(x) dx (periodic Bernoulli polynomial) |
| Gregory-Newton / Stirling interpolation | Newton interpolation through equally spaced nodes x_0 + k*h: p(x) = sum_(k) C((x - x_0)/h, k)*Delta**k f(x_0); the error is f^(n+1)(xi)*h**(n+1)*C(s, n+1) with s = (x - x_0)/h |
| Finite difference approximations of derivatives | f'(x) ~ (f(x + h) - f(x))/h (O(h)); (f(x + h) - f(x - h))/(2h) (O(h**2)); f''(x) ~ (f(x + h) - 2f(x) + f(x - h))/h**2 (O(h**2)); D**k f = h**(-k)*Delta**k f + O(h) |
| Difference equation analogues | Delta a_n = r*a_n => a_n = a_0*(1 + r)**n; Delta**2 a = 0 => a_n = A + B*n; a_(n+1) - a_n = c => arithmetic progression; Delta**2 a_n = c => a_n = a_0 + n*Delta a_0 + c*n*(n - 1)/2 |
| Bernoulli polynomials and sums of powers | Delta B_(k+1)(n)/(k + 1) = n**k; sum_(j=0..n-1) j**k = (B_(k+1)(n) - B_(k+1)(0))/(k + 1) (Faulhaber) |
| Sum of consecutive integers via the antidifference | sum_(n=a..b) n = ((b + 1)^(2) - a^(2))/2 = ((b + 1)*b - a*(a - 1))/2 |
| Differences of Fibonacci numbers | Delta F_n = F_(n+1) - F_n = F_(n-1) (n >= 1); sum_(n=0..N-1) F_n = F_(N+1) - 1 = F_(N+1) - F_1; so F_(n+1) is an antidifference of F_n up to a constant |
| Euler-Maclaurin as an operator identity | sum_(k=0..n-1) f(k) = Delta**(-1) f(n) - Delta**(-1) f(0) with Delta**(-1) = (e**D - 1)**(-1) = D**(-1) - 1/2 + sum_(j>=1) B_(2j)/(2j)!*D**(2j-1); applying to f gives the Euler-Maclaurin formula |

==================== ASYMPTOTICS OF SEQUENCES AND SUMS ====================

Asymptotic Methods for Sequences:

Asymptotic Equivalence of Sequences: a_n ~ b_n <=> a_n/b_n -> 1; a_n = b_n*(1 + o(1)); preserved under products, quotients and powers but not under sums, differences or exponentials
Asymptotic Expansion of a Sequence: a_n ~ sum_k c_k*phi_k(n) with phi_(k+1) = o(phi_k) means a_n - sum_(k<K) c_k*phi_k(n) = O(phi_K(n)) for each K; typical scales n**(-k), n**(-k/2), (ln n)**(-k)
Landau Symbols for Sequences: O, o, Theta, Omega as in the function case; a_n = O(b_n) iff limsup \|a_n/b_n\| < inf
Euler-Maclaurin Summation for Sequences: sum_(k=1..n) f(k) = integral(1..n) f + (f(1) + f(n))/2 + C + sum_(j=1..m) B_(2j)/(2j)!*f^(2j-1)(n) + R_m with C a constant determined by f (gamma_E for 1/x, zeta(s) type constants for powers)
Integral Comparison Bounds: f decreasing positive => integral(1..n+1) f <= sum_(k=1..n) f(k) <= f(1) + integral(1..n) f; the difference sum_(k<=n) f(k) - integral(1..n) f converges
Stirling's Formula (Derivation via Laplace/Wallis): n! = Gamma(n + 1) = integral(0..inf) t**n*e**(-t) dt ~ sqrt(2*pi*n)*(n/e)**n; the constant sqrt(2*pi) follows from Wallis' product
Laplace's Method for Sequences: a_n = integral e**(n*phi(x)) g(x) dx ~ g(x_0)*sqrt(2*pi/(n*\|phi''(x_0)\|))*e**(n*phi(x_0)) with a nondegenerate interior maximum x_0
Saddle-Point Method for Coefficients: [z**n] f(z) = (1/(2*pi*i)) contour integral f(z)/z**(n+1) dz; deform through the saddle z = r solving r*f'(r)/f(r) = n
Hayman Admissibility: f with nonnegative coefficients satisfying Hayman's conditions has a_n ~ f(r)/(r**n*sqrt(2*pi*b(r))), r*f'(r)/f(r) = n, b = r*(r*f'/f)'; entire functions e**z, e**(e**z - 1), e**(z + z**2/2) are admissible
Darboux Method: if f(z) = (1 - z/rho)**alpha*g(z) with g analytic in a larger disc and alpha not a nonnegative integer then [z**n] f ~ g(rho)*rho**(-n)*n**(-alpha-1)/Gamma(-alpha)
Singularity Analysis (Flajolet-Odlyzko): for Delta-analytic f near the dominant singularity rho, f(z) ~ (1 - z/rho)**(-alpha) transfers to [z**n] f ~ rho**(-n)*n**(alpha-1)/Gamma(alpha); O- and o-transfers hold similarly
Exponential Growth Rate: limsup \|a_n\|**(1/n) = 1/R with R the radius of convergence (Cauchy-Hadamard); subexponential factors n**beta given by the type of the dominant singularity
Pringsheim's Theorem: a power series with nonnegative coefficients has a singularity at z = R on the positive real axis (R = radius of convergence)
Meinardus Theorem: partition-type products prod (1 - x**n)**(-a_n) with Dirichlet series D(s) = sum a_n/n**s having abscissa alpha give asymptotics of the coefficients: ln r(n) ~ (1 + 1/alpha)*(Gamma(alpha + 1)*zeta(alpha + 1)*A)**(1/(alpha+1))*n**(alpha/(alpha+1))
Hardy-Ramanujan-Rademacher Formula: p(n) is the integer nearest to the sum of the first O(sqrt(n)) terms of the Rademacher series (exact convergent series, circle method)
Circle Method: coefficients a_n = (1/(2*pi*i)) contour integral F(z)/z**(n+1) dz evaluated on a circle of radius r(n) at the saddle point (r = e**(-pi/sqrt(6n)) for partitions), split into major arcs near roots of unity and minor arcs
Tauberian Theorems for Sequences: Hardy-Littlewood-Karamata: a_n >= 0, sum a_n*e**(-n*s) ~ C*s**(-rho) as s -> 0+ => sum_(k<=n) a_k ~ C*n**rho/Gamma(rho + 1); Wiener-Ikehara for Dirichlet series
Abel-Plana and Boole Formulae: sum_(k>=0) f(k) = integral(0..inf) f + f(0)/2 + i*integral(0..inf) (f(i*t) - f(-i*t))/(e**(2*pi*t) - 1) dt for f analytic in the right half-plane with growth conditions
Poisson Summation: sum_(n in Z) f(n) = sum_(k in Z) f^(k) with f^(k) = integral f(x)*e**(-2*pi*i*k*x) dx (f Schwartz); gives exponentially small corrections to Euler-Maclaurin for Gaussians
Dominant Balance for Recurrences: for a_(n+1) = F(n, a_n) assume a_n ~ c*n**alpha and balance the dominant terms; example a_(n+1) = a_n + 1/a_n gives a_n**2 ~ 2n
Asymptotics of Solutions of Linear Recurrences with Polynomial Coefficients: Birkhoff-Adams: solutions behave like (n!)**s*rho**n*n**beta*exp(c*n**gamma)*(ln n)**delta with formal series corrections; Newton polygon determines (s, rho, gamma)
Large Deviations for Sums of Sequences: ln P(S_n >= n*a) ~ -n*I(a) with I(a) = sup_t (t*a - ln E e**(t*X)) (Cramer); exponential rate in a, not polynomial
Berry-Esseen for Sequences of Sums: sup_x \|P(S_n/(sigma*sqrt(n)) <= x) - Phi(x)\| <= C*E\|X\|**3/(sigma**3*sqrt(n)); Edgeworth expansions refine with terms in n**(-1/2), n**(-1)
Zeta-Function Regularisation of Divergent Sums: sum_(k>=1) k**p := zeta(-p), giving zeta(0) = -1/2, zeta(-1) = -1/12, zeta(-3) = 1/120, zeta(-2k) = 0; these are analytic-continuation values, not limits of partial sums
Ramanujan Summation Constant: sum_(k=1..n) f(k) = C(f) + integral(1..n) f + f(n)/2 + sum B_(2j)*f^(2j-1)(n)/(2j)! with C(f) the Ramanujan-regularised value; for f(k) = k**p it equals zeta(-p) (p != -1)

Asymptotic Expansions Table:

| sequence or sum | asymptotic expansion (and conditions) |
|-----------------|----------------------------------------|
| n! (Stirling series) | n! ~ sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12n) + 1/(288n**2) - 139/(51840n**3) - 571/(2488320n**4) + ...); the series is asymptotic (divergent) with error smaller than the first omitted term |
| ln(n!) (Stirling series) | ln(n!) = n*ln(n) - n + (1/2)*ln(2*pi*n) + 1/(12n) - 1/(360n**3) + 1/(1260n**5) - 1/(1680n**7) + ... |
| ln Gamma(x) (Stirling, x -> +inf) | ln Gamma(x) = (x - 1/2)*ln(x) - x + (1/2)*ln(2*pi) + sum_(k>=1) B_(2k)/(2k*(2k - 1)*x**(2k-1)) = ... + 1/(12x) - 1/(360x**3) + 1/(1260x**5) - ...; valid for \|arg x\| < pi |
| Gamma(x + a)/Gamma(x + b) (x -> +inf) | ~ x**(a - b)*(1 + (a - b)*(a + b - 1)/(2x) + O(1/x**2)) |
| Harmonic numbers H_n | H_n = ln(n) + gamma_E + 1/(2n) - 1/(12n**2) + 1/(120n**4) - 1/(252n**6) + ... |
| sum_(k=1..n) 1/sqrt(k) | 2*sqrt(n) + zeta(1/2) + 1/(2*sqrt(n)) - 1/(24*n**(3/2)) + ..., zeta(1/2) = -1.4603545088... |
| sum_(k=1..n) k**p (p > -1, p != 0) | n**(p+1)/(p + 1) + n**p/2 + p*n**(p-1)/12 + ... + zeta(-p) (Euler-Maclaurin; for p a positive integer the series terminates: Faulhaber) |
| sum_(k=1..n) k*ln(k) (hyperfactorial) | (n**2/2 + n/2 + 1/12)*ln(n) - n**2/4 + ln(A) + O(1/n**2), A = 1.2824271291... (Glaisher-Kinkelin constant); prod_(k=1..n) k**k ~ A*n**(n**2/2 + n/2 + 1/12)*e**(-n**2/4) |
| Central binomial coefficient C(2n, n) | 4**n/sqrt(pi*n)*(1 - 1/(8n) + 1/(128n**2) + 5/(1024n**3) - 21/(32768n**4) + ...) |
| Catalan number C_n | 4**n/(sqrt(pi)*n**(3/2))*(1 - 9/(8n) + 145/(128n**2) - ...) |
| Binomial coefficient C(n, k) for k = alpha*n | C(n, alpha*n) ~ e**(n*H(alpha))/sqrt(2*pi*n*alpha*(1 - alpha)), H(alpha) = -alpha*ln(alpha) - (1 - alpha)*ln(1 - alpha) (entropy) |
| Binomial coefficient C(n, k) for fixed k | C(n, k) ~ n**k/k! (n -> inf, k fixed); C(n, k) ~ n**k/k!*e**(-k**2/(2n)) for k = o(n**(2/3)) |
| Gaussian (de Moivre-Laplace) local asymptotic | C(n, k)*2**(-n) ~ sqrt(2/(pi*n))*e**(-(2k - n)**2/(2n)) for \|k - n/2\| = O(sqrt(n)) |
| Wallis ratio / central binomial | (2n)!!/(2n - 1)!! ~ sqrt(pi*n)*(1 + 1/(8n) + 1/(128n**2) - ...); (2n - 1)!!/(2n)!! ~ 1/sqrt(pi*n)*(1 - 1/(8n) + ...) |
| Bell numbers B_n (saddle point) | B_n ~ n!*exp(e**r - 1)/(r**n*sqrt(2*pi*n*(1 + r))) where r*e**r = n, i.e. r = W(n) (Lambert W; Hayman admissibility of exp(e**z - 1)); ln(B_n) = n*(ln n - ln ln n - 1 + (ln ln n)/ln n + ...) |
| Euler zigzag numbers A_n | A_n ~ 2*(2/pi)**(n+1)*n! (n -> inf); \|E_(2n)\| ~ 8*sqrt(n/pi)*(4n/(pi*e))**(2n) |
| Bernoulli numbers B_(2n) | \|B_(2n)\| ~ 4*sqrt(pi*n)*(n/(pi*e))**(2n); more precisely B_(2n) = (-1)**(n+1)*2*(2n)!*zeta(2n)/(2*pi)**(2n) |
| Partition numbers p(n) (Hardy-Ramanujan) | p(n) ~ e**(pi*sqrt(2n/3))/(4*n*sqrt(3)) (n -> inf); ln p(n) ~ pi*sqrt(2n/3); the relative error is O(1/sqrt(n)) |
| Partition numbers p(n) (Rademacher exact series) | p(n) = (1/(pi*sqrt(2)))*sum_(k>=1) A_k(n)*sqrt(k)*d/dn [sinh((pi/k)*sqrt((2/3)*(n - 1/24)))/sqrt(n - 1/24)], A_k(n) = sum_(h mod k, gcd(h,k)=1) e**(pi*i*s(h,k) - 2*pi*i*n*h/k), s(h,k) Dedekind sum; the series converges, truncation after k = O(sqrt(n)) terms and rounding gives p(n) |
| Distinct-part partitions q(n) | q(n) ~ e**(pi*sqrt(n/3))/(4*3**(1/4)*n**(3/4)) |
| Derangements !n and permutations without long cycles | !n = n!/e + O(1/n); more precisely !n = n!/e*(1 + O(1/n!)) rounding: !n = round(n!/e) for n >= 1 |
| Prime counting function pi(x) | pi(x) ~ x/ln(x)*(1 + 1/ln x + 2/ln(x)**2 + 6/ln(x)**3 + ...) ~ li(x) = integral(2..x) dt/ln t (prime number theorem); pi(x) - li(x) = O(x*e**(-c*sqrt(ln x))) (Vinogradov-Korobov form); for x = 10**5: pi = 9592, li = 9629.8... |
| Chebyshev functions | theta(x) = sum_(p<=x) ln p ~ x, psi(x) = sum_(n<=x) Lambda(n) ~ x (equivalent to the PNT); psi(x) = x - sum_rho x**rho/rho - ln(2*pi) - (1/2)*ln(1 - x**(-2)) (von Mangoldt explicit formula) |
| Mertens theorems | sum_(p<=x) ln(p)/p = ln(x) + O(1); sum_(p<=x) 1/p = ln ln x + M + O(1/ln x) with M = 0.2614972128...; prod_(p<=x) (1 - 1/p) ~ e**(-gamma_E)/ln x |
| Dirichlet divisor problem: sum_(n<=x) d(n) | x*ln(x) + (2*gamma_E - 1)*x + Delta(x), Delta(x) = O(x**(131/416)) (Huxley); conjectured O(x**(1/4 + eps)); Omega(x**(1/4)) |
| sum_(n<=x) sigma(n) | pi**2*x**2/12 + O(x*ln x) |
| sum_(n<=x) phi(n) | 3*x**2/pi**2 + O(x*ln x); average order phi(n) ~ 6n/pi**2 |
| Squarefree numbers up to x | Q(x) = 6*x/pi**2 + O(sqrt(x)); density 1/zeta(2) = 6/pi**2 = 0.6079... |
| Number of integers n <= x coprime to a fixed m | x*phi(m)/m + O(2**omega(m)); sum_(n<=x) 1_(gcd(n,m)=1) ~ (phi(m)/m)*x |
| Average order of omega(n) and Omega(n) | sum_(n<=x) omega(n) = x*ln ln x + B_1*x + O(x/ln x) with B_1 = M = 0.2614972...; sum_(n<=x) Omega(n) = x*ln ln x + B_2*x + O(x/ln x) with B_2 = M + sum_p 1/(p*(p - 1)) = 1.0346538... |
| Hardy-Ramanujan inequality | #{n <= x : omega(n) = k} <= C*x/ln x*(ln ln x + C')**(k-1)/(k - 1)!; typical n has ln ln n prime factors (Hardy-Ramanujan theorem; Erdos-Kac gives normality) |
| Stirling number and Bell asymptotic (fixed k) | S(n, k) ~ k**n/k! (n -> inf, k fixed); \|s(n, k)\| ~ (n - 1)!*(ln n)**(k-1)/(k - 1)! (n -> inf, k fixed) |
| Darboux / Flajolet-Odlyzko transfer | if f(z) = (1 - z/rho)**(-alpha) with alpha not in {0, -1, -2, ...} then [z**n] f(z) ~ rho**(-n)*n**(alpha-1)/Gamma(alpha)*(1 + a_1/n + ...); for log factors [z**n] (1 - z/rho)**(-alpha)*(ln(1/(1 - z/rho)))**beta ~ rho**(-n)*n**(alpha-1)*(ln n)**beta/Gamma(alpha) |
| Square-root singularity | [z**n] sqrt(1 - z/rho) ~ -rho**(-n)/(2*sqrt(pi)*n**(3/2)); [z**n] 1/sqrt(1 - z/rho) ~ rho**(-n)/sqrt(pi*n) |
| Hayman admissible functions (saddle point) | if f(z) = sum a_n z**n is Hayman-admissible then a_n ~ f(r_n)/(r_n**n*sqrt(2*pi*b(r_n))) where r_n solves r*f'(r)/f(r) = n and b(r) = r*d/dr(r*f'/f); examples: e**z (a_n = 1/n!), e**(e**z - 1) (Bell numbers), polynomial exponentials |
| Saddle point method for n! | 1/n! = (1/(2*pi*i))*contour integral e**z/z**(n+1) dz; the saddle point is z = n and gives n! ~ sqrt(2*pi*n)*(n/e)**n |
| Laplace method (discrete) / Gaussian approximation of sums | sum_k e**(-n*phi(k/n)) ~ n*integral e**(-n*phi(t)) dt ~ n*sqrt(2*pi/(n*phi''(t_0)))*e**(-n*phi(t_0)) near the minimum t_0 (Euler-Maclaurin with exponentially small corrections) |
| Convolution asymptotics (subexponential) | a_n ~ c*rho**(-n)*n**beta, B(z) analytic in \|z\| < rho + eps => [z**n] A(z)*B(z) ~ B(rho)*a_n; [z**n] A(z)**2 ~ 2*A(rho)*a_n for beta < -1 (one big jump principle) |
| Bell numbers: logarithmic asymptotics (de Bruijn) | ln(B_n) = n*ln(n) - n*ln ln n - n + n*ln ln n/ln n + n/ln n + O(n*(ln ln n)**2/(ln n)**2) |
| Integer partitions into at most k parts / fixed k | p_k(n) ~ n**(k-1)/(k!*(k - 1)!) (n -> inf, k fixed); partitions into parts of size at most k have OGF prod_(j=1..k) 1/(1 - x**j) |
| Random permutation statistics | expected number of cycles H_n ~ ln n + gamma_E; variance ~ ln n; P(random permutation of n is a derangement) -> 1/e; longest cycle ~ 0.6243*n (Golomb-Dickman constant) |
| Fibonacci and linear recurrences | a_n = sum c_i*r_i**n ~ c_1*r_1**n for the dominant root r_1; F_n = round(phi**n/sqrt(5)); error \|F_n - phi**n/sqrt(5)\| = \|psi\|**n/sqrt(5) < 1/2 for n >= 0 |

==================== SEQUENCES OF FUNCTIONS ====================

Sequences of Functions: Modes of Convergence and Theorems:

Pointwise Convergence: f_n -> f pointwise on E <=> forall x in E, forall eps>0 exists N(x, eps): n >= N => \|f_n(x) - f(x)\| < eps
Uniform Convergence: f_n -> f uniformly on E <=> forall eps>0 exists N(eps): n >= N => sup_(x in E) \|f_n(x) - f(x)\| < eps <=> \|f_n - f\|_inf -> 0
Uniform Cauchy Criterion: (f_n) converges uniformly on E <=> forall eps exists N: m, n >= N => sup_E \|f_m - f_n\| < eps (C_b(E) with the sup norm is complete)
Uniform Limit Theorem: f_n continuous on E and f_n -> f uniformly => f continuous; pointwise limits of continuous functions need not be continuous (x**n on [0, 1])
Interchange of Limit and Integral: f_n -> f uniformly on [a, b] with f_n Riemann integrable => f integrable and lim integral f_n = integral f; (bounded convergence for Riemann integrals needs f Riemann integrable)
Interchange of Limit and Derivative: f_n differentiable on [a, b], f_n(x_0) converges, f_n' -> g uniformly => f_n -> f uniformly and f' = g
Dini's Theorem: K compact, f_n continuous, f_n monotone in n for every x, f_n -> f pointwise with f continuous => f_n -> f uniformly
Dini for Series: continuous nonnegative terms with sum convergent pointwise to a continuous function on compact K => uniform convergence
Weierstrass M-Test: \|f_k(x)\| <= M_k on E and sum M_k < inf => sum f_k converges absolutely and uniformly on E
Abel Uniform Test: sum a_k(x) uniformly convergent and b_k(x) uniformly bounded monotone in k => sum a_k*b_k uniformly convergent
Dirichlet Uniform Test: partial sums of a_k(x) uniformly bounded and b_k(x) monotone with b_k -> 0 uniformly => sum a_k*b_k converges uniformly
Equicontinuity: a family F is equicontinuous at x_0 if forall eps exists delta independent of f in F: \|x - x_0\| < delta => \|f(x) - f(x_0)\| < eps
Arzela-Ascoli Theorem: K compact metric, F subset C(K) is relatively compact in the sup norm <=> F is uniformly bounded and equicontinuous; every uniformly bounded equicontinuous sequence has a uniformly convergent subsequence
Montel Theorem (Analytic Functions): a locally uniformly bounded family of holomorphic functions on a domain is normal (relatively compact in the topology of locally uniform convergence)
Weierstrass Convergence Theorem (Analytic): f_n holomorphic, f_n -> f locally uniformly => f holomorphic and f_n^(k) -> f^(k) locally uniformly; Hurwitz: zeros converge
Stone-Weierstrass Approximation: a subalgebra of C(K, R) that separates points and contains constants is dense in the sup norm; polynomials are dense in C[a, b] (Weierstrass), trigonometric polynomials in C(T)
Bernstein Polynomial Convergence: B_n f(x) = sum_(k=0..n) f(k/n)*C(n,k)*x**k*(1 - x)**(n-k) -> f(x) uniformly on [0, 1] for continuous f; error O(omega_f(1/sqrt(n))), and B_n f -> f in C**k when f in C**k
Fejer's Theorem: for continuous 2*pi-periodic f the Cesaro means sigma_N f = F_N * f converge uniformly to f
Dirichlet Kernel Divergence: continuous functions can have Fourier series diverging at a point (du Bois-Reymond; Kolmogorov: L**1 functions with a.e. divergent series); Carleson: L**2 functions have a.e. convergent Fourier series
Pointwise Convergence of Fourier Series (Dini Test): f 2*pi-periodic integrable and integral (f(x + t) + f(x - t) - 2*S)/t dt absolutely convergent near 0 => S_N f(x) -> S; at a jump S = (f(x+) + f(x-))/2
Gibbs Phenomenon: Fourier partial sums of a step function overshoot by about 8.95 percent of the jump (2*Si(pi)/pi - 1 = 0.17898...) near the discontinuity, the overshoot does not vanish as N -> inf
L**p Convergence: f_n -> f in L**p iff \|f_n - f\|_p -> 0; L**p is complete (Riesz-Fischer); convergence in L**p implies a subsequence converging a.e.
Convergence in Measure: f_n -> f in measure iff mu(\|f_n - f\| > eps) -> 0; a.e. convergence on finite measure spaces implies convergence in measure (Egorov); in measure implies a.e. convergence of a subsequence (Riesz)
Relations Between Modes (Finite Measure): uniform => pointwise => a.e. => in measure; uniform => L**p; L**p => in measure; none of the converses holds without extra conditions (domination, uniform integrability, passing to a subsequence)
Dominated Convergence in L**p: f_n -> f a.e. and \|f_n\| <= g in L**p => f_n -> f in L**p
Vitali Convergence Theorem: f_n -> f in measure and (\|f_n\|**p) uniformly integrable (finite measure) <=> f_n -> f in L**p
Weak Convergence in L**p: f_n -> f weakly iff integral f_n*g -> integral f*g for all g in L**q; bounded sequences in L**p (1 < p < inf) have weakly convergent subsequences (reflexivity); Radon-Riesz: weak convergence plus norm convergence gives strong convergence
Mazur's Lemma: weak limit of f_n is a strong limit of convex combinations of the f_n
Lusin and Egorov: measurable functions are nearly continuous; pointwise convergence is nearly uniform
Riemann-Lebesgue Lemma for Function Sequences: integral f(x)*sin(n*x) dx -> 0 for f in L**1 (oscillation destroys the integral: sin(n x) -> 0 weakly, not strongly)
Weak-* Limits of Oscillations: sin(n*x)**2 -> 1/2 weak-*, cos(n*x) -> 0, f(n*x) -> mean of f for 1-periodic f; the weak limit of a nonlinear image is not the image of the weak limit
Pointwise Limits of Continuous Functions: Baire class 1 functions are limits of continuous functions; a pointwise limit is continuous on a dense G_delta set (Baire)
Taylor Polynomial Convergence: p_n(x) = sum_(k<=n) f^(k)(a)*(x - a)**k/k! -> f(x) uniformly on \|x - a\| <= r iff the Taylor remainder R_n -> 0 uniformly (analytic functions with radius > r)
Power Series Uniform Convergence: sum c_k*(x - a)**k converges uniformly on every closed subdisc of the open disc of convergence |x - a| < R; at |x - a| = R behaviour varies (Abel's theorem on the endpoint)
Cesaro Means of Fourier Series Converge in L**p: sigma_N f -> f in L**p (1 <= p < inf) and uniformly for continuous f; S_N f -> f in L**p for 1 < p < inf (M. Riesz)
Approximate Identities: phi_eps >= 0, integral phi_eps = 1, mass outside every ball -> 0 => phi_eps * f -> f in L**p (p < inf) and locally uniformly for continuous f
Mollification: f * rho_eps is C**inf and converges to f in L**p, locally uniformly for continuous f, and in C**k when f in C**k
Compactness in L**p (Kolmogorov-Riesz-Frechet): a bounded F in L**p(R**n) is relatively compact iff translations are equicontinuous in L**p-norm and tails are uniformly small
Sobolev Compactness (Rellich-Kondrachov): the embedding W**(1,p)(Omega) -> L**q(Omega) is compact for q < p* = n*p/(n - p) on bounded Lipschitz Omega
Gamma-Convergence of Function Sequences: F_n Gamma-> F if (liminf) f_n -> f => F(f) <= liminf F_n(f_n) and (recovery) exists f_n -> f with limsup F_n(f_n) <= F(f); minimisers converge to minimisers under equicoercivity
Hausdorff Distance Between Graphs: uniform convergence implies convergence of graphs in the Hausdorff metric; the converse requires monotone functions
Convergence Radius for Sequences of Polynomials: Chebyshev, Legendre, Hermite expansions converge in ellipses (Bernstein ellipses) in the complex plane determined by the singularities of f
Spectral Convergence Rate: for analytic f the Chebyshev coefficients decay as rho**(-n) (rho = sum of semi-axes of the Bernstein ellipse of analyticity), for f in C**k as n**(-k)
Borel-Cantelli for Functions: sum mu(\|f_n\| > eps) < inf => f_n -> 0 a.e.; used to extract a.e. convergent subsequences from convergence in measure
Law of Large Numbers as Function-Sequence Limit: (1/n)*sum f(x_k) -> integral f for equidistributed sequences x_k (Weyl) and f Riemann integrable; for iid samples a.s.

Sequences of Functions Examples Table:

| sequence f_n(x) on E | pointwise limit, and mode of convergence |
|----------------------|------------------------------------------|
| **Pointwise but not uniform** | |
| x**n on [0, 1] | 0 for x < 1, 1 at x = 1 (pointwise; not uniform: sup_x f_n(x) = 1; uniform on [0, a], a < 1; converges in L**p to 0 for all p < inf) |
| x**n on [0, 1) | 0 pointwise; not uniform on [0, 1); uniform on [0, a] for each a < 1 |
| x**n on [-1, 1] | 0 on (-1, 1), 1 at x = 1, divergent at x = -1 |
| n*x*e**(-n*x**2) on [0, inf) | 0 pointwise; sup = sqrt(n/(2e)) -> inf so not uniform; integral(0..inf) = 1/2 for every n (limit of integrals 1/2 != integral of limit 0) |
| n*x*(1 - x**2)**n on [0, 1] | 0 pointwise; integral = n/(2n + 2) -> 1/2 (no interchange) |
| x/(1 + n*x**2) on R | 0 uniformly (sup = 1/(2*sqrt(n)) -> 0); derivatives f_n'(0) = 1 do not converge to 0'(0) = 0 |
| sin(n*x)/sqrt(n) on R | 0 uniformly (sup <= 1/sqrt(n)); the derivatives sqrt(n)*cos(n*x) are unbounded and have no limit: uniform convergence of f_n does not give convergence of f_n' |
| sin(n*x)/n on R | 0 uniformly (sup <= 1/n); the derivatives f_n'(x) = cos(n*x) have no pointwise limit for x != 0 mod 2*pi: derivative interchange needs uniform convergence of f_n' |
| n**2*x*(1 - x)**n on [0, 1] | 0 pointwise; integral = n**2/((n + 1)*(n + 2)) -> 1 (concentration at 0) |
| x**n - x**(2n) on [0, 1] | 0 pointwise; sup = 1/4 (at x**n = 1/2) so not uniform (Dini fails: not monotone in n) |
| f_n(x) = max(0, 1 - n*\|x - 1/n\|) on [0, 1] (tent) | 0 pointwise; sup = 1 so not uniform; integral = 1/n -> 0 |
| f_n(x) = 1_([n, n + 1])(x) on R | 0 pointwise (and in measure on bounded sets), integral 1 for each n (escape to infinity) |
| f_n(x) = n*1_([0, 1/n])(x) on [0, 1] | 0 for x > 0 (a.e.), integral 1 for each n (concentration; not uniformly integrable) |
| f_n(x) = (1/n)*1_([0, n])(x) on R | 0 uniformly; integral = 1 (spreading out) |
| **Uniform convergence** | |
| x/n on [0, a] | 0 uniformly (sup = a/n); not uniform on R |
| x**n/n on [0, 1] | 0 uniformly (sup = 1/n) |
| x**n*(1 - x) on [0, 1] | 0 uniformly (max at x = n/(n+1): ~ 1/(e*n)) |
| (1 + x/n)**n on [-a, a] | e**x uniformly (error O(a**2*e**a/n)); not uniform on R |
| sum_(k=0..n) x**k/k! on [-a, a] | e**x uniformly (tail <= a**(n+1)*e**a/(n + 1)!) |
| sum_(k=0..n) x**k on [-a, a], a < 1 | 1/(1 - x) uniformly (error a**(n+1)/(1 - a)); not uniform on (-1, 1) |
| sqrt(x**2 + 1/n) on R | \|x\| uniformly (error <= 1/sqrt(n)); smooth approximations of \|x\| |
| \|x\|**(1 + 1/n) on [-1, 1] | \|x\| uniformly |
| x**(1/n) on [a, 1], a > 0 | 1 uniformly; on (0, 1] pointwise limit 1 (x > 0) but not uniform (inf = 0 near 0): sup_(0 < x <= 1) (1 - x**(1/n)) = 1 |
| (1 - x/n)**n on [0, a] | e**(-x) uniformly |
| n*sin(x/n) on [-a, a] | x uniformly |
| n*(x**(1/n) - 1) on [a, b], 0 < a < b | ln(x) uniformly |
| arctan(n*x) on [a, inf), a > 0 | pi/2 uniformly; on R pointwise limit (pi/2)*sign(x), not uniform |
| tanh(n*x) on \|x\| >= a | sign(x) uniformly; on R not uniform (limit discontinuous at 0) |
| e**(-n*x) on [a, inf), a > 0 | 0 uniformly; on [0, inf) pointwise limit 1_(x = 0), not uniform |
| (sin(x))**n on [0, pi] | 0 a.e.; at x = pi/2 equals 1: not uniform |
| Bernstein polynomial B_n f of a continuous f on [0, 1] | f uniformly (Weierstrass approximation) |
| Fejer mean sigma_N f of continuous 2*pi-periodic f | f uniformly |
| Fourier partial sum S_N f of piecewise C**1 periodic f | f uniformly on closed intervals of continuity; Gibbs overshoot (about 9% of the jump) near discontinuities |
| Chebyshev interpolant p_n of analytic f on [-1, 1] | f uniformly, error O(rho**(-n)) |
| polynomial interpolant of 1/(1 + 25*x**2) at equispaced nodes on [-1, 1] | diverges for \|x\| > 0.726 (Runge phenomenon); Chebyshev nodes converge |
| **L**p and other modes** | |
| f_n = n**(1/p)*1_([0, 1/n]) on [0, 1] | 0 a.e. and in measure; \|f_n\|_p = 1, so no convergence in L**p |
| typewriter sequence f_(2**k + j) = 1_([j/2**k, (j + 1)/2**k]) | 0 in L**p (p < inf) and in measure, but no pointwise convergence anywhere |
| f_n(x) = sin(n*x) on [0, 2*pi] | 0 weakly in L**2 (Riemann-Lebesgue) but \|f_n\|_2**2 = pi: no strong convergence |
| f_n(x) = sqrt(n)*phi(n*x) with phi in C_c**inf | 0 weakly in L**2, not strongly; \|f_n\|_2 = \|phi\|_2 |
| f_n(x) = e**(i*n*x) on [0, 2*pi] | 0 weakly in L**p (1 < p < inf), not in norm |
| f_n(x) = r_n(x) (Rademacher functions) on [0, 1] | 0 weakly in L**2; r_n**2 = 1 so no strong convergence; Khinchin inequalities |
| f_n(x) = f(x + n) for f in L**p(R) | 0 weakly (1 < p < inf) by translation to infinity; no norm convergence |
| f_n(x) = f(n*x) for f in L**1(R) | 0 in L**1 (norm = \|f\|_1/n) |
| f_n(x) = n**(1/p)*f(n*x), f in L**p(R) | norm-preserving rescaling; converges weakly to 0 (1 < p < inf) |

==================== STOCHASTIC SEQUENCES: RANDOM WALKS, MARTINGALES, MARKOV CHAINS, ERGODIC AVERAGES ====================

Stochastic Sequence Rules:

Random Walk: S_n = X_1 + ... + X_n with iid steps; simple random walk has X_i = +-1 with probability 1/2; E S_n = n*mu, Var S_n = n*sigma**2
Simple Random Walk Distribution: P(S_(2n) = 0) = C(2n, n)/4**n ~ 1/sqrt(pi*n); P(S_n = k) = C(n, (n + k)/2)/2**n; S_n/sqrt(n) -> N(0, 1)
Polya Recurrence Theorem: simple random walk on Z**d is recurrent for d = 1, 2 and transient for d >= 3; return probabilities p_d: 1, 1, 0.3405 (d = 3), 0.1932 (d = 4), 0.1352 (d = 5)
Gambler's Ruin: walk with up-probability p and down-probability q = 1 - p from i, absorbing at 0 and N: P(hit N first) = (1 - (q/p)**i)/(1 - (q/p)**N) (p != q), i/N (p = q = 1/2); expected duration i*(N - i) for p = 1/2
Reflection Principle: P(max_(k<=n) S_k >= a) = 2*P(S_n > a) + P(S_n = a) for the simple symmetric walk (a > 0); arcsine laws for the last zero and the time spent positive
Arcsine Law: for the simple symmetric random walk P(last zero before time 2n is at 2k) = C(2k,k)*C(2n-2k,n-k)/4**n ~ 1/(pi*sqrt(k*(n - k))); the fraction of time spent positive converges to the arcsine distribution
Ballot Theorem: in an election where A gets a votes and B gets b < a votes, the probability A is strictly ahead throughout the count is (a - b)/(a + b)
Strong Law of Large Numbers: X_i iid, E\|X_1\| < inf => S_n/n -> E X_1 almost surely; for E\|X_1\| = inf, limsup \|S_n\|/n = inf a.s.
Central Limit Theorem and Donsker: (S_n - n*mu)/(sigma*sqrt(n)) -> N(0, 1); the path S_(floor(nt))/(sigma*sqrt(n)) -> Brownian motion in C[0, 1]
Law of the Iterated Logarithm: limsup S_n/sqrt(2*n*ln ln n) = sigma, liminf = -sigma a.s. (Hartman-Wintner); the cluster set of S_n/sqrt(2 n ln ln n) is [-sigma, sigma]
Sparre Andersen / Spitzer Theory: P(S_1 > 0, ..., S_n > 0) = C(2n, n)/4**n for symmetric continuous steps (distribution-free); generating function exp(sum_(k) P(S_k > 0) x**k/k)
Kolmogorov Zero-One Law: tail events of independent sequences have probability 0 or 1; {S_n converges}, {limsup S_n/n > c} are tail events
Hewitt-Savage Zero-One Law: exchangeable events of iid sequences have probability 0 or 1
Three-Series Theorem: sum X_n of independent terms converges a.s. iff for some c: sum P(\|X_n\| > c) < inf, sum E[X_n; \|X_n\| <= c] converges, sum Var(X_n; \|X_n\| <= c) < inf
Kolmogorov's Maximal Inequality: P(max_(k<=n) \|S_k\| >= t) <= Var(S_n)/t**2 for independent mean-zero summands
Martingale: (M_n, F_n) with E\|M_n\| < inf, M_n F_n-measurable and E[M_(n+1) \| F_n] = M_n; sub/supermartingales with >= and <=
Martingale Examples: S_n of a fair walk; S_n**2 - n; e**(t*S_n)/(cosh t)**n; product of iid mean-1 factors; Polya urn fraction; likelihood ratios; Doob martingale E[X \| F_n]
Doob's Decomposition: submartingale X_n = M_n + A_n with M martingale and A predictable nondecreasing (A_0 = 0); unique
Optional Stopping Theorem: M martingale, T stopping time with E T < inf and bounded increments (or T bounded, or M uniformly integrable) => E M_T = E M_0
Doob's Martingale Convergence Theorem: sup_n E M_n^+ < inf => M_n converges a.s. to an integrable M_inf; uniformly integrable martingales converge also in L**1; L**p-bounded (p > 1) converge in L**p
Doob's Maximal Inequalities: P(max_(k<=n) M_k >= t) <= E M_n^+/t for submartingales; \|max_(k<=n) \|M_k\|\|_p <= (p/(p - 1))*\|M_n\|_p for p > 1
Azuma-Hoeffding Inequality: martingale with \|M_k - M_(k-1)\| <= c_k => P(M_n - M_0 >= t) <= exp(-t**2/(2*sum c_k**2))
Doob-Meyer and Quadratic Variation: for a square-integrable martingale <M>_n = sum E[(M_k - M_(k-1))**2 \| F_(k-1)] makes M**2 - <M> a martingale; M_n/<M>_n -> 0 a.s. on {<M>_inf = inf}
Martingale Strong Law: sum E[(M_k - M_(k-1))**2]/k**2 < inf => M_n/n -> 0 a.s.
Galton-Watson Process: Z_(n+1) = sum_(i=1..Z_n) xi_i with mean m; Z_n/m**n is a martingale converging a.s.; extinction probability q is the smallest root of f(q) = q (f offspring pgf); extinction a.s. iff m <= 1
Polya Urn: start with a red and b blue balls, add one ball of the drawn color; the fraction of red converges a.s. to a Beta(a, b) random variable
Markov Chain: P(X_(n+1) = j \| X_0..X_n) = P_(ij) with transition matrix P; n-step probabilities P**n; Chapman-Kolmogorov P**(m+n) = P**m*P**n
Markov Chain Classification: states communicate if mutually reachable; recurrent if P(return) = 1, transient otherwise; positive recurrent if the expected return time is finite; period d(i) = gcd{n : P**n_(ii) > 0}
Stationary Distribution: pi = pi*P with sum pi_i = 1; for an irreducible chain it exists iff positive recurrent and then pi_i = 1/E_i[T_i] (unique)
Markov Chain Convergence Theorem: irreducible, aperiodic, positive recurrent => \|P**n(i, .) - pi\|_TV -> 0 for every start i; periodic chains converge in Cesaro mean
Perron-Frobenius for Stochastic Matrices: P irreducible and aperiodic => eigenvalue 1 is simple and dominates, \|P**n(i,j) - pi_j\| <= C*lambda_2**n with lambda_2 the second-largest eigenvalue modulus
Ergodic Theorem for Markov Chains: irreducible positive recurrent => (1/n)*sum_(k<n) f(X_k) -> sum_i pi_i*f(i) a.s. for every f in L**1(pi)
Mixing Time and Spectral Gap: for reversible chains t_mix(eps) <= (1/gamma)*ln(1/(eps*pi_min)), gamma = 1 - lambda_2; lower bound t_mix >= (1/gamma - 1)*ln(1/(2*eps))
Reversibility (Detailed Balance): pi_i*P_ij = pi_j*P_ji => pi stationary; Metropolis-Hastings chains are constructed this way
Absorbing Chains: fundamental matrix N = (I - Q)**(-1), expected steps to absorption t = N*1, absorption probabilities B = N*R
Hitting Times and Commute Times: for a reversible chain E_i T_j + E_j T_i = 2*|E|*R_eff(i, j) (graph with effective resistance R_eff)
Cover Time Bounds: simple random walk on a connected graph has cover time <= 2*|E|*(|V| - 1); on the complete graph K_n it is (n - 1)*H_(n-1) ~ n*ln n
Birkhoff Ergodic Theorem: T measure preserving, f in L**1 => (1/n)*sum_(k<n) f(T**k x) -> E[f \| I] a.e. and in L**1; for ergodic T the limit is integral f dmu
von Neumann Mean Ergodic Theorem: (1/n)*sum_(k<n) U**k f -> P f in L**2 (P projection onto invariant vectors)
Weyl Equidistribution Theorem (Discrepancy Form): x_n = {n*alpha} (alpha irrational) is equidistributed on [0, 1): (1/N)*sum_(n<=N) f(x_n) -> integral(0..1) f for Riemann integrable f; discrepancy D_N = O((ln N)**(1 + eps)/N) for almost every alpha, D_N -> 0 for every irrational alpha
Kronecker Theorem and Weyl Criterion: (x_n) equidistributed mod 1 iff (1/N)*sum e**(2*pi*i*h*x_n) -> 0 for every integer h != 0
Van der Corput Sequence: x_n = radical inverse of n in base b; star discrepancy D_N* <= C*ln N/N (optimal order for one-dimensional sequences); Halton and Sobol sequences have D_N* = O((ln N)**d/N) in d dimensions (low-discrepancy, quasi-Monte Carlo)
Koksma-Hlawka Inequality: \|(1/N)*sum f(x_n) - integral f\| <= V_HK(f)*D_N* with V_HK the Hardy-Krause variation
Kakutani-Type and Rotation Sequences: {n*alpha}, {n**2*alpha} (Weyl for polynomials) equidistributed for irrational alpha; {log n} is not equidistributed mod 1
Benford's Law: for a_n = 2**n the leading digit d has asymptotic frequency log10(1 + 1/d) (equidistribution of n*log10 2 mod 1); also for n!, Fibonacci numbers and many geometric-type sequences
Birkhoff Averages for the Logistic Map r = 4: (1/n)*sum f(x_k) -> integral f(x)/(pi*sqrt(x*(1 - x))) dx for almost every x_0
Stationary Process Limits: for stationary ergodic sequences the sample mean converges a.s. to E X; the CLT requires mixing (strong mixing with summable coefficients) and variance sigma**2 = sum_(k in Z) Cov(X_0, X_k)
Autoregressive Sequence: X_n = phi*X_(n-1) + eps_n with \|phi\| < 1 has stationary variance sigma**2/(1 - phi**2) and autocorrelation phi**k; unit root phi = 1 is the random walk
Moving Average Sequence: X_n = eps_n + theta*eps_(n-1) has autocorrelation theta/(1 + theta**2) at lag 1 and 0 beyond
Branching and Coalescent Limits: Wright-Fisher frequencies converge to the Wright-Fisher diffusion; Kingman coalescent has pairwise coalescence rate 1 and expected time to the MRCA 2*(1 - 1/n)
Stochastic Approximation (Robbins-Monro): x_(n+1) = x_n - a_n*(h(x_n) + noise_n), sum a_n = inf, sum a_n**2 < inf => x_n -> root of h a.s. under standard conditions; a_n = c/n gives sqrt(n)*(x_n - x*) -> N(0, c**2*sigma**2/(2*c*h'(x*) - 1)) when 2*c*h'(x*) > 1
Kiefer-Wolfowitz and SPSA: finite-difference stochastic approximation for minimisation with a_n, c_n satisfying sum a_n = inf, sum a_n*c_n < inf, sum (a_n/c_n)**2 < inf
Stochastic Gradient Descent as a Markov Chain: x_(k+1) = x_k - eta*g(x_k, xi_k) is a time-homogeneous Markov chain; for constant eta the law of x_k converges to a stationary distribution around the minimiser with variance O(eta)

Stochastic Sequences Table:

| process or sequence | limit / law / rate |
|---------------------|--------------------|
| **Random walks** | |
| simple symmetric random walk S_n, P(S_(2n) = 0) | C(2n, n)/4**n ~ 1/sqrt(pi*n); sum over n diverges, so the walk is recurrent in d = 1 |
| S_n/sqrt(n) for simple symmetric walk | N(0, 1) in distribution |
| E\|S_n\| for simple symmetric walk | sqrt(2*n/pi) (1 + O(1/n)) |
| max_(k<=n) S_k / sqrt(n) | \|N(0, 1)\| in distribution (reflection principle) |
| number of returns to 0 up to time 2n | ~ sqrt(2n)*\|N(0,1)\| in distribution; expected number sqrt(4n/pi) |
| P(S_k > 0 for all 1 <= k <= 2n) | C(2n, n)/2**(2n + 1) ~ 1/(2*sqrt(pi*n)) |
| S_n for steps with mean mu > 0 | S_n/n -> mu a.s.; S_n -> +inf a.s. |
| S_n for Cauchy steps | S_n/n has the same Cauchy law as X_1 (no LLN) |
| S_n for steps with infinite mean (Pareto alpha < 1) | S_n/n**(1/alpha) -> stable law of index alpha |
| E[T] for gambler's ruin with p = 1/2, start i, boundaries 0 and N | i*(N - i) |
| P(simple walk hits +a before -b) | b/(a + b) (symmetric); martingale optional stopping |
| E[T] for symmetric walk to exit (-a, b) | a*b |
| Brownian scaling limit of random walk | sqrt(n)**(-1)*S_(floor(nt)) -> B_t (Donsker) |
| **Markov chains** | |
| two-state chain P = [[1 - a, a], [b, 1 - b]] | pi = (b/(a + b), a/(a + b)); P**n(i, .) -> pi geometrically with ratio \|1 - a - b\| |
| lazy random walk on the cycle Z/NZ | uniform stationary law, spectral gap (1 - cos(2*pi/N))/2 ~ pi**2/N**2, mixing time of order N**2 |
| random walk on hypercube {0,1}**d (lazy) | uniform; mixing time (1/2)*d*ln d, cutoff phenomenon |
| riffle shuffle of 52 cards | seven shuffles needed for total variation distance < 1/2 (Bayer-Diaconis: (3/2)*log2 n) |
| top-to-random shuffle of n cards | mixing time n*ln n (coupon collector) |
| Ehrenfest urn with N balls | binomial(N, 1/2) stationary law; relaxation time N/2 |
| birth-death chain with rates p_i, q_i | pi_i proportional to prod_(j=1..i) p_(j-1)/q_j (detailed balance) |
| M/M/1 queue with rates lambda < mu | geometric stationary law pi_n = (1 - rho)*rho**n, rho = lambda/mu; E L = rho/(1 - rho) |
| PageRank chain P_alpha = alpha*P + (1 - alpha)*(1/n)*1*1**T | unique stationary vector; power iteration converges at rate alpha**k |
| Metropolis chain for target pi with symmetric proposal | stationary pi (detailed balance); geometric ergodicity needs drift and minorisation |
| Gibbs sampler on a Gaussian with correlation rho | converges geometrically with rate rho**2 per sweep |
| **Martingales and urns** | |
| M_n = S_n**2 - n for simple walk | martingale; E M_n = 0 |
| M_n = exp(t*S_n)/cosh(t)**n | positive martingale; converges a.s. to 0 for t != 0 |
| Z_n/m**n for Galton-Watson with mean m > 1 | converges a.s. to W with E W = 1 if E[xi log xi] < inf (Kesten-Stigum) |
| Polya urn fraction of red balls from (a, b) | converges a.s. to Beta(a, b) |
| likelihood ratio L_n = prod f_1(X_i)/f_0(X_i) under f_0 | martingale converging a.s. to 0 (if f_1 != f_0) |
| X_n = prod_(i<=n) U_i with E U = 1, U positive nondegenerate | converges a.s. to 0 although E X_n = 1 (not uniformly integrable) |
| Doob martingale E[X \| F_n] | converges a.s. and in L**1 to E[X \| F_inf] (Levy upward theorem) |
| **Ergodic averages and equidistribution** | |
| (1/N)*sum_(n<=N) f({n*alpha}), alpha irrational | integral(0..1) f (f Riemann integrable) |
| (1/N)*sum_(n<=N) e**(2*pi*i*h*n*alpha) | (e**(2*pi*i*h*alpha*(N+1)) - e**(2*pi*i*h*alpha))/(N*(e**(2*pi*i*h*alpha) - 1)) = O(1/(N*\|\|h*alpha\|\|)) -> 0 |
| leading digit of 2**n | digit d has frequency log10(1 + 1/d) (Benford) |
| {sqrt(n)} (fractional parts) | equidistributed on [0, 1) |
| {n**2*alpha} (alpha irrational) | equidistributed (Weyl) |
| {ln n} | not equidistributed (no limit distribution: the empirical measure oscillates) |
| van der Corput sequence base 2 | D_N* <= (1 + log2 N)/N (low discrepancy) |
| (1/n)*sum_(k<n) 1_(A)(T**k x) | mu(A) for ergodic T and a.e. x |
| Collatz-type orbit averages | no limit theorem known |
| Birkhoff average of x for the doubling map | 1/2 for almost every x (frequency of binary digits) |
| Borel normal number theorem | almost every x has digit frequencies 1/b in every base b |

==================== Q-SEQUENCES AND Q-ANALOGUES ====================

q-Sequence Definitions:

q-Number: [n]_q = (1 - q**n)/(1 - q) = 1 + q + ... + q**(n-1); [n]_q -> n as q -> 1; the symmetric form (q**(n/2) - q**(-n/2))/(q**(1/2) - q**(-1/2)) equals q**(-(n-1)/2)*[n]_q
q-Factorial: [n]_q! = [1]_q [2]_q ... [n]_q = (q; q)_n/(1 - q)**n; [0]_q! = 1; [n]_q! = sum over permutations of n of q**inv(sigma)
q-Pochhammer Symbol: (a; q)_n = prod_(k=0..n-1) (1 - a*q**k); (a; q)_infinity = prod_(k>=0) (1 - a*q**k) for |q| < 1; (a; q)_(m+n) = (a; q)_m*(a*q**m; q)_n
q-Binomial (Gaussian) Coefficient: [n, k]_q = (q; q)_n/((q; q)_k*(q; q)_(n-k)); a polynomial in q of degree k*(n - k) with nonnegative integer coefficients, palindromic and unimodal
Euler's Partition Generating Function: sum_n p(n)*q**n = 1/(q; q)_infinity = prod_(k>=1) 1/(1 - q**k) (|q| < 1)
Geometric q-Series and Convergence: sum_(n>=0) q**n = 1/(1 - q) for |q| < 1; (a; q)_infinity converges absolutely for |q| < 1 and defines an analytic function of a
q-Sequences and Orthogonal Polynomials: q-Hermite, q-Laguerre, little q-Jacobi and Askey-Wilson polynomials satisfy three-term recurrences whose coefficients are q-numbers; Askey scheme (q-version) organises them
Rogers-Ramanujan Continued Fraction: R(q) = q**(1/5)/(1 + q/(1 + q**2/(1 + q**3/(1 + ...)))) = q**(1/5)*(q; q**5)_infinity*(q**4; q**5)_infinity/((q**2; q**5)_infinity*(q**3; q**5)_infinity)
Basic Hypergeometric Series: r_phi_s(a_1, ..., a_r; b_1, ..., b_s; q, z) = sum_(n>=0) (a_1, ..., a_r; q)_n/((b_1, ..., b_s; q)_n*(q; q)_n)*((-1)**n*q**(n(n-1)/2))**(1 + s - r)*z**n
Heine Transformations: 2phi1(a, b; c; q, z) = ((b; q)_infinity*(a*z; q)_infinity)/((c; q)_infinity*(z; q)_infinity)*2phi1(c/b, z; a*z; q, b)
q-Analogue of the Binomial Theorem: sum_(n>=0) (a; q)_n/(q; q)_n*z**n = (a*z; q)_infinity/(z; q)_infinity for |z| < 1; a = q**(-N) gives the finite q-binomial theorem
Cauchy Binomial Theorem: prod_(k=0..n-1) (1 + q**k*z) = sum_(k=0..n) q**(k*(k-1)/2)*[n, k]_q*z**k
q-Lucas and Fibonacci Polynomials: q-analogues F_n(q), L_n(q) of Fibonacci and Lucas numbers (Carlitz, Schur) with F_n(1) = F_n; Schur's polynomials relate to Rogers-Ramanujan
Heine Limit: q-hypergeometric series reduce to ordinary hypergeometric series as q -> 1 after the substitution (q**a; q)_n/(1 - q)**n -> (a)_n
Modular Forms and q-Series: the Dedekind eta function eta(tau) = q**(1/24)*(q; q)_infinity with q = e**(2*pi*i*tau) satisfies eta(-1/tau) = sqrt(-i*tau)*eta(tau) and eta(tau + 1) = e**(pi*i/12)*eta(tau)
Ramanujan Tau as q-Series: Delta(tau) = q*(q; q)_infinity**24 = sum tau(n)*q**n; Jacobi: (q; q)_infinity**3 = sum_(n>=0) (-1)**n*(2n + 1)*q**(n(n+1)/2)
Lambert Series: sum_(n>=1) a_n*q**n/(1 - q**n) = sum_(m>=1) (sum_(d | m) a_d)*q**m; with a_n = 1 gives the divisor function d(m), with a_n = n gives sigma(m), with a_n = mu(n) gives q
Eisenstein Series: E_k(q) = 1 - (2k/B_k)*sum_(n>=1) sigma_(k-1)(n)*q**n (k even >= 4); E_4 = 1 + 240*sum sigma_3(n)*q**n, E_6 = 1 - 504*sum sigma_5(n)*q**n
Theta Series: theta_3(q) = sum_(n in Z) q**(n**2) = (q**2; q**2)_infinity*(-q; q**2)_infinity**2; theta_3(q)**2 = 1 + 4*sum_(n>=1) (d_1(n) - d_3(n))*q**n (sums of two squares)
q-Difference Equations: f(q*x) = A(x)*f(x); the q-exponential e_q(x) solves D_q e_q(x) = e_q(x); linear q-difference equations have meromorphic solutions (Birkhoff-Guenther theory)
Quantum Calculus Limits: lim_(q->1-) D_q f(x) = f'(x) for differentiable f; lim_(q->1-) integral(0..a) f d_q x = integral(0..a) f dx for Riemann integrable f
q-Series Identities as Partition Bijections: Euler's distinct-equals-odd parts, Glaisher's theorem and Rogers-Ramanujan counting use Franklin's involution and Garsia-Milne bijections


q-Sequence Identities Table:

| q-sequence or identity | statement / values |
|------------------------|--------------------|
| Gaussian binomial [2, 1]_q | 1 + q; value at q = 1 is C(2,1) = 2; palindromic of degree 1 |
| Gaussian binomial [3, 1]_q | 1 + q + q**2; value at q = 1 is C(3,1) = 3; palindromic of degree 2 |
| Gaussian binomial [4, 1]_q | 1 + q + q**2 + q**3; value at q = 1 is C(4,1) = 4; palindromic of degree 3 |
| Gaussian binomial [4, 2]_q | 1 + q + 2*q**2 + q**3 + q**4; value at q = 1 is C(4,2) = 6; palindromic of degree 4 |
| Gaussian binomial [5, 2]_q | 1 + q + 2*q**2 + 2*q**3 + 2*q**4 + q**5 + q**6; value at q = 1 is C(5,2) = 10; palindromic of degree 6 |
| Gaussian binomial [6, 3]_q | 1 + q + 2*q**2 + 3*q**3 + 3*q**4 + 3*q**5 + 3*q**6 + 2*q**7 + q**8 + q**9; value at q = 1 is C(6,3) = 20; palindromic of degree 9 |
| Galois numbers G_n(q) = sum_k [n, k]_q (number of subspaces of F_q**n), q = 2 | 1, 2, 5, 16, 67, 374, 2825, ... (n = 0, 1, ...); q = 3: 1, 2, 6, 28, 212, ...; G_n(1) = 2**n |
| q-Fibonacci (Carlitz-Schur) F_n(q) = F_(n-1)(q) + q**(n-2)*F_(n-2)(q), F_0 = 0, F_1 = 1 | F_3 = 1 + q, F_4 = 1 + q + q**2, F_5 = 1 + q + q**2 + q**3 + q**4, F_6 = 1 + q + q**2 + q**3 + 2*q**4 + q**5 + q**6; F_n(1) = F_n (Fibonacci) |
| (q; q)_infinity = prod_(k>=1) (1 - q**k) (Euler function) | 1 - q - q**2 + q**5 + q**7 - q**12 - q**15 + q**22 + q**26 - ... = sum_(k in Z) (-1)**k*q**(k*(3k - 1)/2) (Euler pentagonal number theorem) |
| 1/(q; q)_infinity | sum p(n)*q**n = 1 + q + 2q**2 + 3q**3 + 5q**4 + 7q**5 + 11q**6 + 15q**7 + 22q**8 + 30q**9 + 42q**10 + ... |
| prod_(k>=1) (1 + q**k) | sum q(n)*q**n = 1 + q + q**2 + 2q**3 + 2q**4 + 3q**5 + 4q**6 + 5q**7 + 6q**8 + 8q**9 + ... (partitions into distinct parts = odd parts) |
| Jacobi theta identity at z = 1 | prod_(n>=1) (1 - q**(2n))*(1 + q**(2n-1))**2 = sum_(n in Z) q**(n**2) = 1 + 2q + 2q**4 + 2q**9 + ... |
| Rogers-Ramanujan identity (first) | sum_(n>=0) q**(n**2)/(q; q)_n = prod_(k>=0) 1/((1 - q**(5k+1))*(1 - q**(5k+4))) = 1 + q + q**2 + q**3 + 2q**4 + 2q**5 + 3q**6 + ...: partitions with parts differing by at least 2 = partitions into parts = 1, 4 mod 5 |
| Rogers-Ramanujan identity (second) | sum_(n>=0) q**(n**2 + n)/(q; q)_n = prod_(k>=0) 1/((1 - q**(5k+2))*(1 - q**(5k+3))): partitions with parts >= 2 differing by at least 2 = partitions into parts = 2, 3 mod 5 |
| Euler identity for the q-exponential e_q(z) | sum_(n>=0) z**n/(q; q)_n = 1/(z; q)_infinity (\|q\| < 1, \|z\| < 1)  |
| Euler identity for the second q-exponential E_q(z) | sum_(n>=0) q**(n*(n-1)/2)*z**n/(q; q)_n = (-z; q)_infinity |
| q-binomial theorem (finite) | prod_(k=0..n-1) (1 + q**k*z) = sum_(k=0..n) q**(k*(k-1)/2)*[n, k]_q*z**k (Gauss) |
| q-Vandermonde convolution | [m + n, r]_q = sum_k [m, k]_q*[n, r - k]_q*q**((m - k)*(r - k)) |
| q-Pascal recurrences | [n, k]_q = [n-1, k-1]_q + q**k*[n-1, k]_q = q**(n-k)*[n-1, k-1]_q + [n-1, k]_q |
| q-binomial product formula | [n, k]_q = (q; q)_n/((q; q)_k*(q; q)_(n-k)) = prod_(j=1..k) (1 - q**(n - k + j))/(1 - q**j) |
| Limit q -> 1 | [n]_q = (1 - q**n)/(1 - q) -> n; [n]_q! -> n!; [n, k]_q -> C(n, k); (q**a; q)_n/(1 - q)**n -> (a)_n (Pochhammer rising factorial); q-exponential e_q(z*(1 - q)) -> e**z |
| Jacobi triple product | sum_(n in Z) z**n*q**(n**2) = prod_(m>=1) (1 - q**(2m))*(1 + z*q**(2m-1))*(1 + q**(2m-1)/z) (\|q\| < 1, z != 0)  |
| Euler pentagonal recurrence | p(n) = p(n-1) + p(n-2) - p(n-5) - p(n-7) + p(n-12) + p(n-15) - ...; the exponents are the generalised pentagonal numbers k(3k -+ 1)/2 |
| q-Catalan (Carlitz-Riordan) C_n(q) = sum_(k=0..n-1) q**((k+1)*(n-k-1))*C_k(q)*C_(n-k-1)(q), C_0 = 1 | C_n(1) = C_n; C_n(q) = sum over Dyck paths of q**(area statistic); first values C_0 = C_1 = 1, C_2 = 1 + q, C_3 = 1 + q + 2*q**2 + q**3 (Carlitz-Riordan convention) |
| MacMahon q-analogue of n! | [n]_q! = prod_(k=1..n) (1 - q**k)/(1 - q) = sum_(sigma in S_n) q**inv(sigma) (inversion generating function); majorindex has the same distribution (MacMahon) |
| Gaussian polynomial as partition generating function | [m + n, n]_q = sum_(lambda in box m x n) q**\|lambda\| (partitions fitting inside an m x n rectangle); coefficients are unimodal (Sylvester) and sum to C(m + n, n)  |
| q-Gamma function | Gamma_q(x) = (q; q)_infinity/(q**x; q)_infinity*(1 - q)**(1 - x) (0 < q < 1) satisfies Gamma_q(x + 1) = [x]_q*Gamma_q(x) and Gamma_q(x) -> Gamma(x) as q -> 1- |
| q-derivative and q-integral | D_q f(x) = (f(q*x) - f(x))/((q - 1)*x) -> f'(x); D_q x**n = [n]_q*x**(n-1); integral(0..a) f(x) d_q x = (1 - q)*a*sum_(k>=0) q**k*f(a*q**k) (Jackson integral) |
| q-Taylor and q-binomial series | (1 - z)**(-a)-analogue: sum_(n>=0) (a; q)_n/(q; q)_n*z**n = (a*z; q)_infinity/(z; q)_infinity (q-binomial theorem, \|z\| < 1)  |
| Heine hypergeometric series 2phi1 | 2phi1(a, b; c; q, z) = sum_(n>=0) (a; q)_n*(b; q)_n/((c; q)_n*(q; q)_n)*z**n; Gauss summation at z = c/(a*b): (c/a; q)_infinity*(c/b; q)_infinity/((c; q)_infinity*(c/(a*b); q)_infinity) |
| Ramanujan partition congruence generating functions | sum p(5n + 4)*q**n = 5*prod (1 - q**(5k))**5/(1 - q**k)**6; hence p(5n + 4) = 0 mod 5 |
| Number of F_q-points and subspaces | the number of k-dimensional subspaces of F_q**n (q a prime power) is [n, k]_q; the number of invertible n x n matrices is q**(n(n-1)/2)*prod_(k=1..n) (q**k - 1) |
| q-Lucas theorem at roots of unity | for omega a primitive d-th root of unity, [n, k]_omega = C(floor(n/d), floor(k/d))*[n mod d, k mod d]_omega |

==================== SEQUENCES IN MACHINE LEARNING AND OPTIMIZATION ====================

Machine-Learning Sequence Rules:

Learning-Rate Schedule: a sequence eta_t > 0 used by an iterative optimiser; common families constant, step decay, exponential decay, polynomial decay, cosine annealing, inverse square root, linear warmup then decay
Robbins-Monro Conditions: sum_t eta_t = inf and sum_t eta_t**2 < inf guarantee convergence of stochastic approximation; satisfied by eta_t = c/t**alpha for 1/2 < alpha <= 1
Harmonic Step Sizes: eta_t = c/t gives sum eta_t = c*H_T ~ c*ln T -> inf and sum eta_t**2 = c**2*zeta(2) = c**2*pi**2/6 < inf
Polynomial Step Sizes: eta_t = c/t**alpha: sum_(t<=T) t**(-alpha) ~ T**(1-alpha)/(1 - alpha) (alpha < 1), ~ ln T (alpha = 1), converges (alpha > 1); sum of squares converges iff alpha > 1/2
Constant Step Size: eta_t = eta violates sum eta_t**2 < inf; iterates of SGD hover around the optimum with stationary variance O(eta*sigma**2/mu)
Step-Decay Schedule: eta_t = eta_0*gamma**floor(t/s); piecewise constant; sum_(t<=T) eta_t = O(eta_0*s/(1 - gamma)) for gamma < 1 (finite total movement)
Exponential Decay: eta_t = eta_0*gamma**t has sum eta_t = eta_0/(1 - gamma) < inf: the iterates cannot travel further than (G*eta_0)/(1 - gamma) from the start
Inverse Square-Root Schedule (Transformers): eta_t = eta_0*min(t/T_w, sqrt(T_w/t)) with warmup length T_w; sum eta_t diverges, sum eta_t**2 ~ eta_0**2*T_w*ln(T/T_w) diverges logarithmically
Cosine Annealing: eta_t = eta_min + (eta_max - eta_min)*(1 + cos(pi*t/T))/2, decreasing from eta_max to eta_min over t in [0, T]; warm restarts reset t every period
Linear Warmup: eta_t = eta_max*min(1, t/T_w); avoids early instability of adaptive methods (variance of second-moment estimate)
One-Cycle and Triangular Policies: eta cycles linearly between bounds eta_min and eta_max with step length s; used with momentum cycled in the opposite direction
Exponential Moving Average (EMA): m_t = beta*m_(t-1) + (1 - beta)*g_t, m_0 = 0; m_t = (1 - beta)*sum_(k=1..t) beta**(t-k)*g_k; effective window 1/(1 - beta); weights sum to 1 - beta**t
EMA Bias Correction: m_hat_t = m_t/(1 - beta**t) makes the weights sum to 1; m_hat_1 = g_1; for constant gradients m_hat_t = g exactly
Debiased EMA Variance: for iid g_t with variance sigma**2 the variance of m_t is sigma**2*(1 - beta)/(1 + beta)*(1 - beta**(2t)) -> sigma**2*(1 - beta)/(1 + beta)
Momentum (Heavy Ball): v_(t+1) = beta*v_t + g_t, x_(t+1) = x_t - eta*v_(t+1) (Polyak); with constant gradient g the velocity converges to g/(1 - beta): effective step eta/(1 - beta)
Heavy-Ball on Quadratics: optimal parameters eta = 4/(sqrt(L) + sqrt(mu))**2, beta = ((sqrt(L) - sqrt(mu))/(sqrt(L) + sqrt(mu)))**2 give rate (sqrt(kappa) - 1)/(sqrt(kappa) + 1) per iteration
Nesterov Momentum: v_(t+1) = beta*v_t - eta*grad f(x_t + beta*v_t), x_(t+1) = x_t + v_(t+1); optimal O(1/t**2) for convex L-smooth f
Adam: m_t = beta_1*m_(t-1) + (1 - beta_1)*g_t, v_t = beta_2*v_(t-1) + (1 - beta_2)*g_t**2, update x_t = x_(t-1) - eta*m_hat_t/(sqrt(v_hat_t) + eps) with bias corrections m_hat_t = m_t/(1 - beta_1**t), v_hat_t = v_t/(1 - beta_2**t)
Adam Bias-Correction Factors: 1/(1 - beta_1**t) and 1/(1 - beta_2**t) equal 10 and 1000 at t = 1 for beta_1 = 0.9, beta_2 = 0.999 and tend to 1 as t -> inf (about 1 + beta**t for large t)
Adam Update Bound (Kingma-Ba): the bias-corrected step satisfies \|m_hat_t/sqrt(v_hat_t)\| <= (1 - beta_1)/sqrt(1 - beta_2) when (1 - beta_1) > sqrt(1 - beta_2), and <= 1 otherwise; so the per-coordinate step is bounded by eta times these constants
Adam Divergence (Reddi et al.): Adam with constant beta_2 can fail to converge on simple convex problems; AMSGrad uses v_hat_t = max(v_hat_(t-1), v_t) to restore monotone second moments
RMSprop and Adagrad: Adagrad v_t = sum_(k<=t) g_k**2, step eta*g_t/sqrt(v_t + eps) (effective rate eta/sqrt(t) for iid gradients); RMSprop replaces the sum by an EMA so the effective rate does not vanish
Adagrad Regret: for convex losses with bounded gradients regret R_T = O(sqrt(T)) coordinatewise: sum_(t<=T) g_t**2/sqrt(sum_(k<=t) g_k**2) <= 2*sqrt(sum_(t<=T) g_t**2)
Weight Decay and L2 Regularisation: decoupled weight decay x_(t+1) = (1 - eta*lambda)*x_t - eta*update; the multiplier (1 - eta*lambda)**t decays exponentially: after t steps the contribution of x_0 is scaled by (1 - eta*lambda)**t ~ e**(-eta*lambda*t)
Polyak-Ruppert Averaging: x_bar_T = (1/T)*sum_(t<=T) x_t with eta_t = c*t**(-alpha), 1/2 < alpha < 1 attains the optimal asymptotic covariance H**(-1)*Sigma*H**(-1)/T
Exponential Moving Average of Weights (Model EMA): theta_ema <- decay*theta_ema + (1 - decay)*theta; decay 0.999 averages over about 1000 steps; stabilises generalisation
SGD Convergence Rates: convex L-smooth: E f(x_bar_T) - f* = O(1/sqrt(T)) with eta ~ 1/sqrt(T); strongly convex: O(1/T) with eta_t ~ 1/(mu*t); constant eta gives linear convergence to a noise ball of radius O(eta)
Gradient Descent Rates: L-smooth convex: f(x_T) - f* <= L*\|x_0 - x*\|**2/(2T) (eta = 1/L); mu-strongly convex: \|x_T - x*\|**2 <= (1 - mu/L)**T*\|x_0 - x*\|**2
Sum of Learning Rates and Distance Travelled: \|x_T - x_0\| <= G*sum_(t<T) eta_t for gradients bounded by G; schedules with finite sum limit how far the iterate can move
Loss Curve Sequences: validation losses typically follow a power law L(t) ~ L_inf + a*t**(-b); Chinchilla form L(N, D) = E + A/N**alpha + B/D**beta in parameters N and tokens D
Scaling-Law Limits: as N, D -> inf the loss approaches the irreducible entropy E; compute-optimal allocations N_opt ~ C**a, D_opt ~ C**b with a + b = 1
Training Sequence of Weights: W_t in R**(d x d) under gradient flow with small initialisation shows sequential saddle-to-saddle learning of singular modes (Saxe et al.): mode i is learned at time ~ (1/(s_i))*ln(s_i/u_0)
Lottery Ticket and Pruning Sequences: iterative magnitude pruning keeps a fraction (1 - p)**k of weights after k rounds of pruning rate p
Quantisation Error Sequence: b-bit uniform quantisation has error <= Delta/2 with step Delta = range/(2**b - 1), mean squared error Delta**2/12; error halves per additional bit
Beam Search and Sampling Sequences: sequence log-probabilities sum_t log p(y_t \| y_<t) decrease with length; length normalisation divides by T**alpha
Temperature Sampling Sequences: softmax(z/T) with T -> 0 concentrates on argmax (greedy decoding); T -> inf gives uniform; top-p / top-k truncations restrict support
Attention Weight Sequences: softmax(q.k_i/sqrt(d)) are positive and sum to 1; as the scale grows the attention becomes one-hot on the maximal score (hard attention); entropy bounded by ln n
Positional Encoding Sequences: sin(pos/10000**(2i/d)), cos(pos/10000**(2i/d)): geometric progression of wavelengths from 2*pi to 10000*2*pi; relative offsets are rotations (linear maps) of the encoding
Discount Sequences in Reinforcement Learning: return G_t = sum_(k>=0) gamma**k*r_(t+k) with 0 <= gamma < 1 is a geometric series bounded by r_max/(1 - gamma); effective horizon 1/(1 - gamma)
Bellman Iteration as a Contraction: value iteration V_(k+1) = T V_k with \|T V - T W\|_inf <= gamma*\|V - W\|_inf converges linearly to V*; error \|V_k - V*\|_inf <= gamma**k*\|V_0 - V*\|_inf
Temporal-Difference Step Sizes: Q-learning converges a.s. if sum alpha_t(s, a) = inf and sum alpha_t(s, a)**2 < inf for every state-action pair and all pairs are visited infinitely often
Eligibility Traces: e_t = gamma*lambda*e_(t-1) + grad v; the lambda-return is an exponentially weighted average of n-step returns with weights (1 - lambda)*lambda**(n-1)
GAE Weights: advantage estimator A_t = sum_(l>=0) (gamma*lambda)**l*delta_(t+l) with delta_t = r_t + gamma*V(s_(t+1)) - V(s_t); an exponentially weighted sum, effective horizon 1/(1 - gamma*lambda)
Cumulative Regret Sequences: UCB has regret O(sqrt(K*T*ln T)) (gap-free) and O(sum ln T/Delta_i) (gap-dependent); Thompson sampling has comparable bounds; exponential weights regret O(sqrt(T*ln K))
Exponential-Weights (Hedge) Update: w_(t+1, i) = w_(t, i)*e**(-eta*loss_(t,i)); regret <= ln K/eta + eta*T/8 for losses in [0, 1]; optimal eta = sqrt(8*ln K/T) gives sqrt(T*ln(K)/2)
Online Gradient Descent Regret: eta_t = D/(G*sqrt(t)) gives regret <= (3/2)*D*G*sqrt(T) for convex G-Lipschitz losses on a domain of diameter D
Stochastic Gradient Langevin Dynamics: x_(t+1) = x_t - eta_t*grad f + sqrt(2*eta_t)*noise with sum eta_t = inf and sum eta_t**2 < inf samples the posterior asymptotically (Welling-Teh)
Diffusion Model Noise Schedules: forward process x_t = sqrt(abar_t)*x_0 + sqrt(1 - abar_t)*eps with abar_t = prod_(s<=t) (1 - beta_s); linear beta_t from 1e-4 to 0.02 gives abar_T ~ 4e-5 for T = 1000; cosine schedule abar_t = cos**2((t/T + s)/(1 + s)*pi/2)/cos**2(s/(1 + s)*pi/2)
Signal-to-Noise Ratio Sequence: SNR(t) = abar_t/(1 - abar_t) decreases monotonically from large values to about 0; log-SNR is the natural time variable in continuous-time diffusion
Batch Norm Running Statistics: running mean mu_t = (1 - m)*mu_(t-1) + m*mu_batch (EMA with momentum m); converges to the population mean as t -> inf when batches are iid
Initialisation Variance Sequences: Xavier variance 2/(n_in + n_out), He variance 2/n_in keep activation variance constant across layers; layer-wise variance obeys q_(l+1) = sigma_w**2*E[phi(sqrt(q_l)*z)**2] + sigma_b**2
Vanishing and Exploding Sequences: norms of back-propagated gradients \|J_l ... J_1\| behave like lambda_max**l: decay (lambda < 1) or growth (lambda > 1) geometrically; residual connections give J = I + small
Loss Spikes and Gradient Clipping: clipping g_t -> g_t*min(1, c/\|g_t\|) bounds the step size by eta*c and preserves direction
Training Sequence Metrics: perplexity = exp(mean negative log-likelihood); bits per character = ln-loss/ln 2; both are monotone transforms of the cross-entropy sequence

Machine-Learning Sequences Table:

| sequence | value / limit / bound |
|----------|-----------------------|
| Adam bias-correction factors 1/(1 - beta_1**t), beta_1 = 0.9 for t = 1, 2, 3, 10, 50 | 10.0000, 5.2632, 3.6900, 1.5353, 1.0052 -> 1 |
| Adam bias-correction factors 1/(1 - beta_2**t), beta_2 = 0.999 for t = 1, 10, 100, 1000, 10000 | 1000.0000, 100.4508, 10.5033, 1.5815, 1.0000 -> 1 |
| Adam bias-corrected first moment for constant gradient g, m_0 = 0 | m_t = (1 - beta_1**t)*g so m_hat_t = g for every t >= 1 (exact) |
| Adam second moment with g_t = g constant | v_t = (1 - beta_2**t)*g**2 and v_hat_t = g**2 for every t; the Adam step is eta*g/(\|g\| + eps) |
| EMA weights (1 - beta)*beta**(t - k), beta = 0.9, window of the last 10 steps | sum_(j=0..9) (1 - beta)*beta**j = 1 - beta**10 = 0.6513 of total mass; half-life ln(2)/ln(1/beta) = 6.58 steps |
| EMA effective sample size N_eff = (sum w)**2/sum w**2 | (1 + beta)/(1 - beta) as t -> inf (beta = 0.9 gives 19; beta = 0.999 gives 1999) |
| Warmup + inverse square root schedule at t = T_w, 4*T_w, 100*T_w | eta_0*(1, 1/2, 1/10) (value eta_0*sqrt(T_w/t) after warmup) |
| Harmonic partial sums of eta_t = 1/t | sum_(t<=T) 1/t = H_T: H_10 = 2.9290, H_100 = 5.1874, H_1000 = 7.4855, H_(10**6) = 14.3927; grows like ln T + 0.5772 |
| Sum of squares of harmonic steps | sum_(t=1..inf) 1/t**2 = pi**2/6 = 1.6449340668...; tail sum_(t>T) 1/t**2 ~ 1/T |
| Sum of eta_t = t**(-alpha) for alpha = 1/2, 2/3, 1, 3/2 | T**(1/2)*2, 3*T**(1/3), ln T + gamma_E, zeta(3/2) = 2.6124 (converges): divergent for alpha <= 1, convergent for alpha > 1 |
| Step decay eta_t = eta_0*gamma**floor(t/s), gamma = 0.1, s = 30 epochs | total learning rate mass sum ~ eta_0*s/(1 - gamma) = 33.3*eta_0 (finite) |
| Cosine schedule eta_t = (eta_max/2)*(1 + cos(pi*t/T)) | eta_0 = eta_max, eta_(T/2) = eta_max/2, eta_T = 0; average over [0, T] is eta_max/2; derivative zero at both ends |
| Discounted return with constant reward r and discount gamma | G = r/(1 - gamma); gamma = 0.99 gives horizon 100, gamma = 0.999 gives 1000; truncated at H steps: r*(1 - gamma**H)/(1 - gamma) |
| Value iteration contraction error | \|V_k - V*\|_inf <= gamma**k*\|V_0 - V*\|_inf; reaching accuracy eps needs k >= ln(\|V_0 - V*\|/eps)/ln(1/gamma) ~ ln(1/eps)/(1 - gamma) iterations |
| GD on f(x) = (1/2)*lambda*x**2 with step eta | x_t = (1 - eta*lambda)**t*x_0: converges iff 0 < eta*lambda < 2; fastest at eta*lambda = 1 (one step); oscillates for 1 < eta*lambda < 2 |
| GD with momentum on f(x) = (1/2)*lambda*x**2 | x_(t+1) = (1 + beta - eta*lambda)*x_t - beta*x_(t-1); characteristic roots modulus sqrt(beta) when (1 + beta - eta*lambda)**2 < 4*beta (critical damping at equality): rate sqrt(beta) |
| Heavy-ball optimal rate for condition number kappa | (sqrt(kappa) - 1)/(sqrt(kappa) + 1) per step versus (kappa - 1)/(kappa + 1) for gradient descent; kappa = 100 gives 0.818 vs 0.980 |
| Hedge (exponential weights) regret bound | R_T <= ln(K)/eta + eta*T/8; eta = sqrt(8*ln(K)/T) gives R_T <= sqrt(T*ln(K)/2) |
| Diffusion alpha-bar for a linear beta schedule 1e-4 to 0.02 over T = 1000 | abar_T = prod (1 - beta_t) ~ 4.0e-5; abar_(T/2) ~ 0.0786; sqrt(abar_T) ~ 0.0064: almost pure noise at t = T |
| Quantisation: b-bit uniform quantiser with range R | step Delta = R/(2**b - 1); error <= Delta/2; MSE = Delta**2/12; SQNR ~ 6.02*b + 1.76 dB for a full-scale sinusoid |
| Positional encoding wavelengths 2*pi*10000**(2i/d), i = 0..d/2 - 1 | geometric progression from 2*pi to nearly 2*pi*10000; ratio 10000**(2/d) between consecutive frequencies |
| Xavier / He initialisation variances | Var(W) = 2/(n_in + n_out) (Glorot, tanh/linear), 2/n_in (He, ReLU); keeps Var(a_(l+1)) = Var(a_l) to first order |
| Chinchilla scaling law | L(N, D) = E + A/N**alpha + B/D**beta with fitted alpha ~ 0.34, beta ~ 0.28, E ~ 1.69 (Hoffmann et al.); compute-optimal N and D scale roughly equally with compute |
| Label smoothing / softmax temperature sequences | softmax(z/T) entropy increases monotonically in T from 0 (T -> 0) to ln n (T -> inf) |

==== FALLBACK AND APPROXIMATION METHODS: SEQUENCES ====

Sequence Fallback Diagnosis and Method Selection:

| situation or probe | method and decision rule |
|---|---|
| **Decide which fallback applies** | |
| Exact terms (integers or rationals), no known rule | try in order: constant-recursive guess by Berlekamp-Massey, P-recursive guess by Hankel/Beckermann-Labahn, algebraic or D-finite guess, automatic-sequence kernel test, OEIS-style lookup of differences and transforms, integer relation among the limit constants |
| Floating terms of a convergent sequence | classify convergence by the ratio probe, then extrapolate with the transformation of that class (below), then identify the limit by PSLQ/LLL |
| Terms of a divergent sequence | fit growth law n**g*c**n (ratio method), exp-polylog growth by log-log fits, or Borel/Pade on the generating function (see series catalog) |
| Chaotic, pseudorandom or noisy sequence | Lyapunov exponent, correlation dimension, spectral test, statistical test batteries (Statistical and Pseudorandom Diagnostics chapter) |
| **Convergence-class probe on d_n = s_(n+1) - s_n** | |
| ratio d_n/d_(n-1) -> q, abs(q) < 1 | linear: Aitken/Steffensen/Wynn epsilon; checked Steffensen on x = cos(x) from x0 = 1: one Aitken pass lands on 0.7390851332151607 to double precision (the fixed-point is a linear contraction) |
| ratio -> 1 with n*(1 - ratio) -> p + 1 | logarithmic with s_n - S ~ c*n**-p: Richardson in 1/n (checked below), Levin u, Wynn rho |
| ratio -> -q | alternating: Levin t, Euler/Cohen-Villegas-Zagier, epsilon |
| ratio erratic | several modes or noise: Levin u/v with a long window, Pade/Prony fit of modes, or the mode-fitting by Hankel SVD |
| Exponent probe p ~ log2((s_n - s_(n/2))/(s_(2n) - s_n)) | measured 0.4996, 0.9995, 1.9992 for p = 0.5, 1, 2 (series sum k**(-1-p)) at n = 2000; the estimate feeds the exponent list of generalised Richardson |
| Rate (order) probe for iterations | e_n = abs(x_n - x*): estimate order q = ln(e_(n+1)/e_n)/ln(e_n/e_(n-1)); measured q = 2.00 for Newton on x**2 = 2 within three steps; for unknown x* use d_n = abs(x_(n+1) - x_n) instead |

Recurrence and Formula Guessing From Terms:

Berlekamp-Massey Algorithm (fallback): from 2L terms of a linear recurrence of order L over a field it returns the shortest recurrence by iterated discrepancy updates; cost O(N**2) field operations for N terms, O(M(N)*log N) with half-gcd; checked over the rationals: terms 1, 2, 5, 13, ... of a(n) = 3a(n-1) - a(n-2) + 2a(n-3) recovered L = 3 with connection polynomial 1 - 3x + x**2 - 2x**3 from 7 terms
Berlekamp-Massey Termination Rule: accept order L only when the discrepancy is 0 for the last N - 2L terms with N - 2L >= 5 spare confirmations; with exactly 2L terms the result is always a recurrence (no verification); failure mode: the sequence has a larger true order than N/2, then BM returns spurious L ~ N/2
Berlekamp-Massey Over Finite Fields and Modular Reconstruction: run mod several primes p and reconstruct rational coefficients by CRT plus rational reconstruction (Wang); avoids coefficient swell; cost O(N**2) mod p per prime; use p of 31 to 63 bits and 2 extra primes as check
Linear Complexity Profile Diagnostic: BM's L_n versus n should follow n/2 for random sequences with fluctuation O(1); a profile with L_n stuck below n/2 indicates structure (an LFSR of that order); used as pseudo-random test (see statistical chapter)
Hankel Determinant Order Detection: the rank of the Hankel matrix H = (a_(i+j)) equals the order of a linear recurrence; numerical rank by SVD with threshold 1e-10 times largest singular value; for exact data use fraction-free determinant or modular rank; a sharp gap in singular values locates the order
Pade Approximant Guessing of Rational Generating Functions: the diagonal Pade [L/L] of sum a_n x**n with a rank-L Hankel matrix gives P/Q exactly; a_n = (coefficient of 1/Q) satisfy the recurrence from Q; cost O(L**2) with Levinson-type recursions; checked numerically in exact fractions for Fibonacci with L = 2
Prony and Matrix Pencil Method: fit a_n = sum_ c_j*z_j**n from 2K values: the z_j are roots of the Prony polynomial or eigenvalues of the shifted Hankel pencil; cost O(K**3); condition number grows when roots cluster; with noise use Hankel SVD truncation (ESPRIT, matrix pencil) which achieves near Cramer-Rao accuracy
Holonomic Guessing of P-Recursive Sequences: find polynomials p_0..p_r of degree at most d with sum_ p_j(n)*a_(n+j) = 0 by solving a linear system of size (r+1)(d+1) with at least (r+1)(d+1) + margin equations; cost O(((r+1)(d+1))**omega); recovers Catalan numbers (order 1, degree 1) and Apery numbers (order 2, degree 3) as classical tests
Guessing by Modular Linear Algebra and Hankel Lattice (Kauers Guess Package Style): solve over F_p, lift by CRT, verify with extra terms; for order r and degree d needs N > (r+1)(d+2) terms; failures: sequences needing high degree (d > 20) or non-holonomic like partition numbers or the primes
Beckermann-Labahn Fraction-Free Order Basis: computes simultaneous Hermite-Pade and matrix Pade approximants in O(m**omega*M(n)*log n)-type cost without division; yields all recurrences of bounded order and degree as a basis; used to guess systems of P-recurrences and coupled sequences
Hermite-Pade Guessing of Algebraic Generating Functions: find P_j(x) with sum_ P_j(x)*F(x)**j = O(x**N), degree d in x and k in F; needs N > (k+1)(d+1) terms; algebraic gf of Catalan numbers (x*C**2 - C + 1 = 0) recovered from 8 terms
Guessing Differential Equations for Generating Functions: find sum_ q_j(x)*F**(j)(x) = 0 with polynomial q_j; equivalent to P-recursive guess via the transform x**k*d/dx <-> n; use whichever side has smaller degree
Guessing Algebraic Differential Equations (Non-Holonomic): for partition-type series use nonlinear ADEs F'**2 etc. only with specific templates (Klazar style); largest unknown; no general guarantee
Guessing Quasi-Polynomial and Rational Sequences by Finite Differences: the difference table of a polynomial sequence of degree d has constant d-th difference; quasi-polynomials (periodic coefficients) produce repeated pattern in differences of lag m; cost one table and O(N**2) with N terms
Rational Generating Function from Transfer Matrix Guess: assume a_n = u*M**n*v, with M an r x r unknown; the Hankel SVD gives a realisation (Ho-Kalman, balanced truncation of the Hankel matrix) with exact minimal order for noise-free data
Symbolic Regression Alternatives for Closed Forms: fit a_n = P(n)*c**n + ... exponential-polynomial by BM roots and the Vandermonde solve for coefficient polynomials; leads to closed form without symbolic solvers; check by two extra terms
Combinatorial Species and Transfer-Method Guess: if terms count words avoiding patterns, the sequence is C-finite (finite automaton transfer matrix); detect by BM and by minimal DFA construction from small cases
Inverse Symbolic Identification of Terms (OEIS-Style Lookup): canonical keys are the sequence, its differences, partial sums, binomial transform and Euler transform; hash the first 10 to 15 terms with offset normalisation; a unique hit at length 12 is strong evidence, collisions at length 6 are common
Binomial and Euler Transforms as Normal Forms: b_n = sum_k C(n,k) a_k, Euler transform from the product prod (1 - x**k)**(-a_k); removing them often turns a guess target into a C-finite or algebraic one; each transform costs O(N**2)

Limit Extrapolation by Convergence Class:

Aitken Delta-Squared on Sequences: A_n = s_n - (delta s_n)**2/delta2 s_n; exact for s_n = S + c*q**n; error ratio of A_n to s_n tends to 0 for linear convergence q != 1 and tends to 1 for logarithmic convergence (no gain); checked on fixed-point iterations
Steffensen Iteration: x_(n+1) = x_n - (g(x_n) - x_n)**2/(g(g(x_n)) - 2*g(x_n) + x_n) turns a linearly convergent fixed-point map into a quadratically convergent iteration with two evaluations of g per step; fails when g'(x*) = 1 (logarithmic) and when the second difference vanishes; checked: cos fixed point 0.7390851332151607 in 4 steps
Wynn Epsilon Algorithm for Sequences: eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)); even columns equal Shanks transforms e_k(s_n); exact for sums of k geometric modes; cost O(k**2); checked on ln2 partial sums: eps_10 from 13 terms error 4.4e-9 versus raw 3.7e-2
Epsilon on Oscillating Sequences: for s_n = S + sum c_j*q_j**n with complex-conjugate q_j (oscillation) the epsilon algorithm with k = 2 modes is exact; use even columns only; breakdown near equal consecutive entries (apply singular rule)
Brezinski Theta Algorithm for Sequences: theta_(2k+1)^(n) = theta_(2k-1)^(n+1) + 1/delta theta_(2k)^(n), theta_(2k+2)^(n) = theta_(2k)^(n+1) + delta theta_(2k)^(n+1)*delta theta_(2k+1)^(n+1)/delta2 theta_(2k+1)^(n); accelerates some logarithmic sequences where epsilon fails
Wynn Rho Algorithm for Sequences: rho_(k+1)^(n) = rho_(k-1)^(n+1) + (n + k + 1)/(rho_k^(n+1) - rho_k^(n)); exact for sequences with rational tail in n; accelerates logarithmic convergence s_n ~ S + c/n**p; cost O(k**2)
Richardson Extrapolation on Sequences: with nodes N, 2N, 4N, ... T_k = (2**k*T_(k-1)(2N) - T_(k-1)(N))/(2**k - 1) removes powers of 1/N one at a time; checked: partial sums of 1/k**2 at N = 10, 20, ..., 160 give error 3.2e-10 after 4 columns versus 9.5e-2 raw
Richardson with Geometric Node Ratio Choice: doubling nodes (ratio 2) make weights bounded (sum abs weights < 3) and stable; ratio close to 1 (n, n+1, n+2) makes weights grow like n**k and amplifies noise by 10**k; always use geometric node growth unless data comes in sequence
Generalised Richardson (Bulirsch-Stoer) for Mixed Powers: error model sum c_j*h**(p_j) with arbitrary exponents p_j: Neville recursion T_(j,k) = (h_j**(p_k)*T_(j+1,k-1) - h_(j+k)**(p_k)*T_(j,k-1))/(...) (Stoer-Bulirsch); exponent list from probe or from theory (Euler-Maclaurin with endpoint singularity)
Levin u, t, v Transformations for Sequences: L_k^(n) with remainder estimate omega_n = (n+beta)*delta s_(n-1) (u), delta s_(n-1) (t), delta s_(n-1)*delta s_n/(delta s_(n-1) - delta s_n) (v); u for logarithmic, t for alternating, v for mixed; checked: Levin u on ln2 N=10 error 2.3e-13; on zeta(2) N=12 error 1.6e-10; cost O(k) per entry
Weniger Transformations for Sequences: delta (Levin u with Pochhammer weights) and variants for factorially divergent input (Weniger 1989 Computer Physics Reports); accelerates the partial sums of Stieltjes-type divergent series; cost O(k) per entry
Sidi W and mW Algorithm for Sequences: recursion in two arrays with cost O(k**2) per row and no binomial weights, stable; mW for sequences with slowly growing node sets n_l = 2**l or Gauss points; use when abs(delta s_n) has different magnitude scales
Brezinski-Redivo-Zaglia E-Algorithm for Sequences: general linear extrapolation with auxiliary sequences g_j(n); contains Richardson, Shanks, Levin, Overholt, Germain-Bronne; solves the (k+1)-dimensional system by O(k**2) recursion per entry; use when the error model is known but not covered by one named method
Overholt and Germain-Bronne Methods: sequences whose error ratio is asymptotically known (rho_n -> rho) are accelerated with T_n = (s_(n+1) - rho_n*s_n)/(1 - rho_n); cost O(1); gain depends on how fast rho_n converges
Iterated Methods and Nested Transformations: apply Aitken repeatedly (A**k) for linear, Levin after Aitken for combined classes; each layer removes one error mode but doubles noise amplification
Chebyshev Extrapolation Through Noise: with noisy s_n choose the extrapolation order k by the plateau of column differences; stop when two consecutive columns increase in difference by factor above 2
Stability and Noise Floor of Extrapolation: error amplification of column k equals sum abs weights; Levin t on alternating data ~ 1; Levin u on positive data ~ 2**k (digits lost 0.3*k); Richardson ratio 2: below 3; epsilon odd columns: unbounded; reported digits cannot exceed data digits minus log10 amplification
Convergence Acceleration by Cohen-Villegas-Zagier on Alternating Sequences: for s_n partial sums of sum (-1)**k a_k with a_k a Hausdorff moment sequence the n-term algorithm gives error below 2*(3+sqrt(8))**-n = 2*5.828**-n times a_0; checked: n = 10 error 3.4e-10 on ln2
Euler Transform of Alternating Sequence Sums: replace the alternating sum by sum delta**n a_0/2**(n+1); convergent for completely monotone a_k; effective rate about 1/2 per difference; (unchecked) combine with van Wijngaarden averaging to remove log tails
Limit by Trapezoid Rule Analogy for Sums: for s_N = sum_(k<=N) f(k) use the Euler-Maclaurin expansion to extract s_infinity - s_N ~ sum of Bernoulli terms at N; error order f**(2m) at N; replaces extrapolation if f analytic
Padé Extrapolation of Sequences in a Parameter: a sequence s(h) with analytic dependence on h = 1/n is extrapolated to h = 0 by rational interpolation (Bulirsch-Stoer rational extrapolation, rho-form of Thiele) beating polynomial Richardson when s has poles near h = 0
Bulirsch-Stoer Rational Extrapolation: Neville-type recursion with the rational (Stoer-Bulirsch) update in h**2 on the step sequence 2, 4, 6, 8, 12, ...; cost like polynomial Richardson; wins when the sequence has poles in h near 0 (textbook statement, recursion not rechecked here)
Anderson Acceleration of Vector Fixed-Point Sequences: x_(k+1) = sum_ alpha_j g(x_(k-m+j)) with alpha minimising the residual of the last m differences (least squares); equals a quasi-Newton or GMRES-like method; memory m vectors, cost O(m**2 n) per step; for linear g it matches GMRES(m) (Walker-Ni); failure: stagnation at too small m
Vector Epsilon and Topological Epsilon Algorithms: for vector sequences use the vector epsilon (Samuelson inverse of vector) or the topological epsilon (scalar product with fixed vector y); the minimal polynomial extrapolation (MPE) and reduced rank extrapolation (RRE) are the Krylov versions: cost O(k**2 n) for window k; exact for linear iterations after k steps where k is the minimal polynomial degree
Minimal Polynomial Extrapolation and Reduced Rank Extrapolation: from differences u_j = x_(j+1) - x_j solve a least-squares problem of the Krylov subspace of dimension k; MPE exact if k >= degree of minimal polynomial of the iteration matrix; restarts every k+1 steps; for nonlinear fixed point they behave like quasi-Newton
Ratio Method for Radius of Convergence and Growth of Sequences: for a_n ~ c*n**g*mu**n use r_n = a_n/a_(n-1) = mu*(1 + g/n + O(1/n**2)); linear fit in 1/n gives mu and g; checked: a_n = 2.5**n*n**(-1.5): from n = 100 and 200 the fit gives mu = 2.49995, g = -1.4944
Domb-Sykes Plot Method: plot ratio r_n against 1/n and extrapolate to 1/n = 0 for mu; the slope over mu gives g; use Richardson in 1/n for more digits; with alternating ratios (complex singularity pair) fit with two-step ratio or use Pade
Neville Extrapolation of Ratio Estimators: apply Richardson to r_n in 1/n; each stage removes one correction in 1/n and halves the error 4-fold; measure by two successive estimates
Fit of n**g*c**n Form by Least Squares on Logs: ln a_n = ln C + g*ln n + n*ln c solve the three-parameter linear least squares on a window n0..n1; unbiased if corrections O(1/n) are included with extra column 1/n; error in g ~ 1/n0 without correction; failure for oscillating signs (take abs, handle sign pattern separately)
Differential Approximants for Sequences: fit the generating function with a linear ODE with polynomial coefficients (degree K, order d) from the first N coefficients; singularity locations and exponents come out of the ODE; error in the critical exponent 1e-3 to 1e-5 for lattice series of order 20 to 40; cost small linear system
Biased Fits for Known Singularity: if the singular point z_c is known a priori the sequence a_n/c**n is fitted with exponent g from n*(r_n/mu - 1) which converges at O(1/n) with a single parameter, reducing noise
Asymptotic Series Fit for a_n (Richardson on Gamma-Type Ratios): when a_n ~ n!*c**n*n**g the ratio a_n/(n*a_(n-1)) -> c*(1 + g/n); same linear fit; find C by Richardson on a_n/(n!*c**n*n**g)
Coefficient Asymptotics by Singularity Analysis of Generating Function: if the gf has a unique dominant singularity z0 with local form (1 - z/z0)**(-alpha) then a_n ~ z0**-n*n**(alpha-1)/Gamma(alpha); detection by Pade pole position; correction O(1/n)
Saddle-Point Asymptotics for Sequences from Generating Functions: a_n ~ f(r)/(r**n*sqrt(2*pi*b(r))) with r from r*f'(r)/f(r) = n; for entire-function gf (Bell-type numbers); error O(1/n); fails when saddle merge or oscillating contributions (several saddles)
Rate and Order of Convergence of Iterative Sequences:

Order Estimator by Three Errors: q ~ ln(e_(n+1)/e_n)/ln(e_n/e_(n-1)) with e_n = abs(x_n - x*); for unknown x* use d_n = abs(x_(n+1) - x_n); checked: Newton for sqrt(2) estimated order 1.9 to 2.1 over three steps; errors below 1e-12 produce rounding noise, so stop estimating earlier
Asymptotic Error Constant Estimator: C = e_(n+1)/e_n**q; for linear convergence C = abs(g'(x*)) and equals the ratio probe limit; for Newton C = abs(f''/(2f')); report both order and constant together
Computational Order of Convergence (COC): rho ~ ln(abs((x_(n+1) - x*)/(x_n - x*)))/ln(abs((x_n - x*)/(x_(n-1) - x*))) with x* replaced by x_(n+1) from the sequence; biased low by a factor 1 - 1/n-like for fixed truncation
Efficiency Index of Iterations: E = q**(1/w) with w evaluations per step (Ostrowski); Newton sqrt(2) = 1.414, Halley 3**(1/3) = 1.442, Steffensen sqrt(2) = 1.414 (derivative-free); choose by the efficiency index; high-order schemes pay only when f evaluation cost dominates
Secant and Muller Order Laws: secant order (1 + sqrt(5))/2 = 1.618, Muller 1.839 (largest root of t**3 = t**2 + t + 1), Steffensen 2; observed order estimator distinguishes them in 5 steps from 1e-2
Convergence Region Diagnostics for Iterations: compute the spectral radius of the Jacobian at the fixed point (linear rate); probes of basin through random starts; failure to converge with period-2 cycle means abs(g') >= 1
Error Propagation in Recursions and Stability:

Miller Backward Recurrence: for the minimal solution of a three-term recurrence start at large N with arbitrary values f_(N+1) = 0, f_N = 1 and recur downward, then normalise by a known sum; error of the result falls like the dominance ratio to the power N - n; checked for J_n(1) via f_(n-1) = 2n*f_n/x - f_(n+1) with N = 40: J_21(1) = 9.2276e-27 (forward recurrence gave -9.7e7 for the same value)
Miller Starting Index Rule: choose N by increase until the normalised value stabilises to the target digits; verify by doubling N; starting too low gives error of the order of the dominance ratio to the power N - n
Forward Recurrence Instability Law: for a recurrence with solutions y_dominant and y_minimal the forward error amplification of the minimal solution is y_dominant(n)/y_minimal(n) times eps; Bessel J_21(1) forward: relative error 1e43; always compute minimal solutions backward
Olver Algorithm for Inhomogeneous Three-Term Recurrences: solve the boundary-value problem by Gaussian elimination of the tridiagonal system with stopping criterion on the pivot sequence; cost O(N) with automatic choice of N by a bound on the error; handles inhomogeneous terms where Miller fails
Gautschi Backward Algorithms for Minimal Solutions: continued fraction ratio r_n = y_(n+1)/y_n by the Steed or modified Lentz algorithm; the minimal solution is y_n = r_(n-1)*...*r_0*y_0; cost O(N); Lentz modified with tiny = 1e-30 guards against division by zero
Modified Lentz Algorithm: f_0 = b_0 or tiny; C_0 = f_0, D_0 = 0; D_j = 1/(b_j + a_j*D_(j-1)), C_j = b_j + a_j/C_(j-1), f_j = f_(j-1)*C_j*D_j; stop when abs(C_j*D_j - 1) < eps; cost two divisions per term; checked pattern for tan and ratios of Bessel functions
Recurrence Stability Check by Condition of Linear Recurrence: for y_(n+1) = a_n*y_n + b_n*y_(n-1) estimate the growth ratio of two independent solutions; if the target solution is the slower one the forward recurrence is unstable (loses digits n*log10 ratio)
Error Propagation by Linearised Recurrence: perturbation delta_(n+1) = (partial map) delta_n; amplification product of derivatives; for the logistic map at r = 4 the error doubles each step (Lyapunov exponent ln 2 = 0.693, measured 0.693143); the forward-computed orbit loses all digits after about 52 iterations in double precision
Compensated Recurrence Evaluation (Shadowing): chaotic orbits computed numerically follow a true orbit (shadowing) for the whole length though not the orbit of the initial value; use multiple-precision with about L*lambda/ln(2) extra bits to track a specific orbit of length L (L bits at Lyapunov ln 2)
Stable Evaluation of Partial Sums by Compensated or Pairwise Schemes: see Compensated and Accurate Summation (series part); for sequences defined by prefix sums use Kahan/Neumaier carried through the recursion
Condition Number of Linear Recurrence Initial Values: for the characteristic roots r_j the sensitivity of a_n to the initial conditions grows like max abs(r_j)**n times Vandermonde conditioning; use exact rational or integer arithmetic for the first terms
Exact Integer Arithmetic for Recurrences: use big integers or modular arithmetic with CRT for recurrences with integer coefficients; matrix power by squaring O(r**3 log n) multiplications for the n-th term of C-finite sequence; Fiduccia O(r**2 log n) by polynomial x**n mod characteristic polynomial; with FFT O(M(r) log r log n)
Kitamasa and Fiduccia Method for n-th Term: compute x**n mod charpoly(x) by repeated squaring and read off the combination of initial terms; cost O(r**2 log n) naive or O(M(r)*log n) with FFT; checked on Fibonacci (r = 2), F_100 recovered exactly
Binary Splitting for P-Recursive Sequences: evaluate a_n for P-recursive recurrences with polynomial coefficients in O(M(n)*log n) bit operations via matrix products arranged as a product tree; fast for factorial-like sequences (n! and Apery numbers)
Baby-Step Giant-Step Factorial Algorithm (Chudnovsky-Chudnovsky): n! mod p and holonomic a_N mod p in O(sqrt(N)*log N) operations by evaluating the matrix product at sqrt(N) equally spaced points; used for large-index modular terms
Lucas and Matrix Methods for Linear Recurrences Modulo m: period via Pisano; fast doubling for Fibonacci F_(2n) = F_n*(2*F_(n+1) - F_n); cost O(log n) arithmetic steps; checked F_10 = 55
Integer Relation and Constant Identification:

PSLQ Algorithm: finds integer vector m with m.x = 0 for a real vector x using partial sums and Hermite reduction; terminates with a relation of norm below any bound if exists, with working precision at least n*d digits for a relation among n numbers with coefficients of d digits; cost O(n**3 + n**2 log(bound)); checked toy case: relation among 1, sqrt(2), 3 + 2*sqrt(2) is (3, 2, -1) (brute force over small integers returns (-3, -2, 1) up to sign)
LLL Integer Relation Method: lattice basis of identity rows with last column scaled by 10**D times x; the shortest reduced vector gives the relation; cost polynomial in n and D; lattice dimension 10 to 50 typical; proceeds with Z-lattice reduction by LLL with delta = 0.99 for sharper short vectors
Precision Law for Integer Relation Detection: a relation with n terms and coefficient height H is detected only if the working precision exceeds n*log10(H) digits plus a margin of about 10 digits; relation with 5 terms and H = 100 needs 20 digits; a failure at lower precision gives only spurious 'relations' of large norm
Fraction Detection by Continued Fractions: for a single real x take the continued fraction with convergents p/q and accept when abs(x - p/q) < 10**(-2*digits(q) - margin); error of convergent bound 1/(q*q_(n+1)); used to recognise rational limits from numerical extrapolations
Algebraic Number Recognition by Minimal Polynomial Search: apply PSLQ to the powers 1, x, ..., x**d for d up to a bound; degree d and height H require (d+1)*log10(H) digits; checked: sqrt(2) + sqrt(3) satisfies x**4 - 10*x**2 + 1 (coefficients 1, 0, -10, 0, 1)
Limit Recognition Using Basis of Constants: express limit as rational combination of a basis such as 1, pi, pi**2, ln 2, zeta(3), Catalan G; select the basis by weight and structure of the problem (Bailey-Borwein); tolerance 10**-(n*d); verify by recomputation at higher precision
BBP-Type Formula Discovery: PSLQ on 1 and a vector of base-b hypergeometric sums finds digit-extraction formulas pi = sum_ (4/(8k+1) - 2/(8k+4) - 1/(8k+5) - 1/(8k+6))/16**k; each relation needs at least 100 digits for 8 to 10 terms
Euler-Mascheroni and Other Constants by Extrapolation plus Relation: sequence H_n - ln n - gamma ~ 1/(2n) - 1/(12n**2) + ...; Richardson in 1/n with subtracted ln n accelerates to 30 digits with n = 2**j*100; then check relation search
Automatic Sequences and Finite-Automaton Detection:

Automatic Sequence Definition and Kernel Test: sequence a(n) is k-automatic iff its k-kernel (set of subsequences a(k**e*n + r), 0 <= r < k**e) is finite; test by computing kernel elements up to length bound and checking that the number of distinct subsequences stabilises; checked: Thue-Morse t(2n) = t(n), t(2n+1) = 1 - t(n) hold for n < 32 (kernel size 2)
Cobham Theorem for Base Dependence: a sequence automatic in two multiplicatively independent bases k, l is eventually periodic; test base dependence by checking the two kernels; excludes automatic detection for sequences already known periodic
Automata Inference from Terms (Angluin-Style DFAO Guess): infer the minimal deterministic finite automaton with output from the first k**m terms by merging indistinguishable states (Myhill-Nerode on suffixes of base-k digits); cost O(k**m*m) states bounded; reliable if the actual automaton has fewer than k**(m/2) states
Christol Theorem for Algebraic over Finite Fields: a sequence over F_q is q-automatic iff its generating function is algebraic over F_q(x); gives a polynomial equation check by Hermite-Pade over F_p to detect hidden automata (Rudin-Shapiro, paperfolding)
Morphic and Substitutive Sequence Detection: sequences a = coding of fixed point of a uniform or non-uniform morphism; detect by factor complexity p(n) (number of distinct length-n factors): automatic sequences have p(n) = O(n); Sturmian have p(n) = n + 1; check by suffix automaton
Factor Complexity and Subword Complexity Test: p(n) <= n for some n implies eventual periodicity (Morse-Hedlund); p(n) = n + 1 for all n means Sturmian (quasi-periodic like Fibonacci word); count factors up to length L = log2(length) to avoid sampling saturation
Rudin-Shapiro, Paperfolding and Thue-Morse Fingerprints: Thue-Morse has 2-kernel size 2, Rudin-Shapiro kernel size 4, regular paperfolding kernel size 4; distinct fingerprint by kernel counts; spectrum: Thue-Morse is singular continuous, Rudin-Shapiro absolutely continuous (flat) Fourier spectrum
Regular Sequences (Allouche-Shallit): k-regular sequences (finitely generated Z-module of the k-kernel) include binary digit sums, ruler function, Stern diatomic; guess by a linear representation (Hankel rank of the matrix indexed by words) with O(rank**3) cost; recurrences a(2n) = a(n), a(2n+1) = a(n) + a(n+1) for Stern checked pattern
Hankel Matrix Rank for Regular Sequences: the rank of the infinite Hankel-like matrix (a(k**e*n + r)) over the words equals the dimension of the minimal linear representation; compute numerically on n < k**m with SVD; gap detects regularity
Skew and Morphic Words to Complexity: for sequences from non-uniform morphisms Cobham-type tests are replaced by Durand's results on return words; detect by growth of the number of return words; cost small
Pseudorandom and Chaotic Sequence Diagnostics:

Lyapunov Exponent Estimation for 1D Maps: lambda = lim (1/N) sum ln abs f'(x_n); N = 10**5 gives error ~ 1/sqrt N times variance 0.01 to 0.05; checked: logistic r = 4 gives 0.693143 against ln2 = 0.693147; failure at periodic windows (tiny lambda sign ambiguity)
Lyapunov Exponent from Time Series (Rosenstein, Wolf): estimate divergence rate of nearest-neighbour pairs after embedding with delay tau and dimension m; cost O(N log N) with kd-tree; sensitivity to noise: bias toward 0 when noise amplitude is above the divergence scale
Embedding Dimension and Delay Selection: delay tau from the first minimum of the average mutual information or the first zero of the autocorrelation; embedding dimension from false nearest neighbours (fraction below 1 percent) or Cao's method; typical m = 3 to 7; Takens theorem needs m >= 2d + 1
Correlation Dimension (Grassberger-Procaccia): C(r) = fraction of pairs closer than r scales as r**D2; slope in log-log region; needs N > 10**(D2/2) points (Eckmann-Ruelle); noise saturates slopes at small r; fail when D2 estimated above 2*log10 N
Entropy Estimators for Sequences (Block, Lempel-Ziv, Approximate and Sample Entropy): block entropy H_L/L -> h; Lempel-Ziv complexity c(n)*log2(n)/n -> h for ergodic sources; ApEn and SampEn with m = 2 and r = 0.2 times standard deviation; sample size at least 10**m to 30**m
Kolmogorov Complexity Proxy by Compression: compress the sequence with LZMA/bzip2 and report length ratio; length ratio below 0.9 on 10**6 bits indicates structure; not a proof of randomness, only a lower detection
Poincare Recurrence and Return-Time Statistics: for mixing sequences the return time to an epsilon cylinder is exponentially distributed with mean 1/mu (Kac); deviation detects periodic structure
Power Spectrum and Periodogram Tests: FFT of the sequence: white noise has flat spectrum with chi-squared (2 dof) fluctuations; peaks above 3 times mean at false-alarm probability e**-3 per frequency (Fisher g-test for the largest peak); cost O(N log N)
Autocorrelation and Ljung-Box Test: Q = N(N+2) sum_(k=1..h) r_k**2/(N-k) is chi-squared with h dof under independence; choose h = ln N; false-positive rate controlled by the level
Serial and Gap Tests of Marsaglia: chi-squared tests on overlapping m-tuples (serial), gap lengths between visits to a window, and poker/coupon collector; for a generator pass requires p-values uniform in (0.001, 0.999)
Birthday Spacings and Collision Tests: for N points in a cell space of size M with N**3/M**2 about 1, spacings between sorted birthdays collisions are Poisson with mean N**3/(4M); detects lattice structure in linear congruential generators
Spectral Test for Linear Congruential Generators (Knuth): compute the shortest dual lattice vector nu_t via the Fincke-Pohst or Dieter algorithm for each dimension t; figure of merit nu_t/nu_t* above 0.4; failure at nu_2 small (bad multiplier); cost small for t <= 8
Diehard, TestU01 (SmallCrush, Crush, BigCrush) and NIST SP 800-22 Batteries: collections of p-value tests; quality rule: failures with p < 1e-10 or > 1 - 1e-10 are definitive, p in (1e-4, 1e-2) retest with new seeds; cost BigCrush needs about 10**12 bits and hours
Monobit, Runs and Longest-Run Tests (NIST): monobit statistic S_n/sqrt(n) with erfc(abs(s)/sqrt 2) p-value; runs test on number of runs versus 2 n pi (1 - pi); longest-run-of-ones tests block frequency; each test needs n >= 100 bits (monobit) and n >= 128 for runs
Linear Complexity Test with Berlekamp-Massey: the linear complexity of a random binary sequence of length N is N/2 + O(1); deviation T = (-1)**M*(L - mu) + 2/9 distribution chi-squared over blocks; detects LFSR-based generators with L < N/2; for N = 10**6 detect LFSR of length 10**4 from 2*10**4 bits
Matrix Rank Test (Binary Rank): rank of 32 x 32 binary matrices from the sequence: probabilities 0.2888, 0.5776, 0.1336 for ranks 32, 31, below 31; detects linear dependence; cost small
Discrete Fourier (Spectral) Test: count of peaks in the DFT above threshold sqrt(2.995732274 n) for bits +-1; expected 95 percent below; detects periodic features
Approximate Entropy and Cumulative Sums Test: tests of random-walk excursions in the sequence of +-1; maximum excursion z satisfies Kolmogorov-type distribution; used to detect drift
Random Excursion and Variant Tests: counts visits to states -4..4 in cycles of the walk; chi-squared of the visits distribution per state; requires at least 500 cycles
Maurer Universal Statistical Test: mean log2 of distances between repeated L-bit blocks (L = 6 to 16, Q = 10*2**L initialisation blocks); expected value tabulated (L = 6: 5.2177052); detects compressibility
Kolmogorov-Smirnov and Anderson-Darling for Uniformity: for real-valued pseudorandom outputs compare the empirical cdf with uniform; KS statistic D sqrt(n) below 1.36 at 5 percent; Anderson-Darling more sensitive in tails; sample sizes at least 100
Randomness Reliability Rule for Test Batteries: apply Bonferroni or Benjamini-Hochberg adjustment over the number of tests; 100 independent tests at level 0.01 produce one expected failure so do not reject on a single failure
Random Walk and Level Crossing Tests of Sequences: record maximum and number of returns of the walk of +-1 steps; expected sqrt(2n/pi) maximum scale; used with long-run tests
Weyl Equidistribution and Discrepancy Test for Fractional Parts: sequence frac(n*alpha) is equidistributed for irrational alpha with discrepancy bounded by O(log N/N) for alpha of bounded type (Fibonacci ratio 0.618); test D_N for general sequences with KS; (Koksma-Hlawka links to integration error)
Low-Discrepancy Sequence Fallback Generators: when a sequence must fill space evenly use Halton (bases primes), Sobol (direction numbers), Niederreiter, or Kronecker (frac(n*(alpha_1,...,alpha_d))) with alpha_j = frac(sqrt(p_j)); discrepancy O(log**d N/N) versus O(N**-1/2) random
Statistical and Pseudorandom Diagnostics Counterexamples and Failure Modes:

Counterexample to Berlekamp-Massey Inference: the sequence of primes or partitions has no short recurrence; BM returns L about N/2 and a recurrence with no predictive power; reject when predicted next term fails on 5 holdout terms
Counterexample to Levin Extrapolation: oscillating sequence with two incommensurate frequencies and decay n**-1 is poorly handled by t with one mode; use u/v or the Prony fit with 2 complex modes
Counterexample to Richardson: s_n = S + c*n**-0.5*sin(ln n) (log-periodic correction) has no power expansion; Richardson ladders converge to the wrong value up to the log-periodic amplitude; detect by differences with alternating sign of the extrapolated column
Counterexample to Ratio Method: a_n = n**g*c**n*(1 + (-1)**n/2) has two interleaved subsequences; ratio oscillates 3 to 1/3; analyse even and odd terms separately before fitting
Counterexample to PSLQ with Insufficient Digits: relation of 6 terms with coefficients of 20 digits requires 120 digits; 60-digit input returns bounded-norm junk; always verify with 10 extra digits
Counterexample to Aitken on Slowly Varying Ratios: s_n = sum 1/k**2 tail ratio r_n = (n/(n+1))**2 near 1; Aitken error remains O(1/n) not smaller
Counterexample for Miller Recurrence Without Normalisation Sum: using a wrong normalisation (e.g. J_0 only when J_0(x) = 0 near root) divides by tiny number; for x near a zero of J_0 use the sum relation 1 = J_0 + 2*sum J_(2k) instead
Counterexample to Correlation Dimension on Small Data: N = 1000 points of a 6-dimensional chaotic attractor yield D2 near 2.5 only; the bound N >= 10**(D2/2) fails at D2 = 6
Counterexample to Spectral Test Alone: RANDU (multiplier 65539 modulo 2**31) passes one-dimensional tests but all triples lie on 15 planes; the spectral test with t = 3 detects it (textbook statement, figure not rechecked)
Diagnostics for Extrapolation Reports: report the extrapolated value, the last two column differences, the class assumed, the order k and the noise floor; accept when differences decrease monotonically and agree to the target for three columns
Cross-Validation of Guessed Recurrences: hold out the last 20 percent of terms; a guessed recurrence is accepted only if it predicts all held-out terms exactly (integer) or to relative 1e-12 (floating); use at least 5 held-out terms
Information Criterion for Order Selection: choose the order r of a fitted recurrence or mode model by the knee of the singular values or by AIC/BIC computed from residual norm; use for noisy Prony fits
Limit Certification by Interval Arithmetic of Tail: for monotone bounded sequences certify the limit enclosure [s_n, s_n + bound] using a rigorous bound on the next-difference ratio (contraction rate q < 1: error <= abs(d_n)*q/(1 - q)); for log convergence use the integral tail bound
Asymptotics of Recurrences and Perron-Type Fallbacks:

Poincare-Perron Theorem (fallback): for a_(n+k) + c_1(n)*a_(n+k-1) + ... + c_k(n)*a_n = 0 with c_j(n) -> c_j and characteristic roots of distinct moduli, the ratio a_(n+1)/a_n tends to a characteristic root; first test for growth rate of a recurrence without closed form; fails when root moduli coincide (use Birkhoff-Trjitzinsky)
Birkhoff-Trjitzinsky Asymptotic Series for Recurrences: solutions of linear recurrences with polynomial coefficients have formal series a_n ~ Gamma(n)**r * mu**n * n**g * (ln n)**q * sum_j c_j*n**(-j/p); coefficients solve by substitution and Newton polygon of the recurrence; cost O(order**3) per exponent; Wimp-Zeilberger and Kauers-Zeilberger algorithms implement it
Wimp-Zeilberger Asymptotics: for holonomic recurrence determine growth by Newton polygon of the indicial polynomial; each polygon edge slope gives exponent r (factorial) and root mu; dominant solution may not be the actual sequence, so the initial values must be projected by numerics (compute 200 terms, fit constants by least squares on dominant terms)
Minimal Solution Identification for Three-Term Recurrences: the pair of solutions with ratio y_dominant/y_minimal growing; the sequence given by a continued fraction is minimal (Pincherle theorem: continued fraction converges iff a minimal solution exists); gives algorithmic criterion for backward computation
Pincherle Theorem Check: the continued fraction b_0 + K(a_n/b_n) converges to -y_1/y_0 for the minimal solution; test numerically by comparing modified Lentz at truncations N and 2N; difference below 1e-12 certifies minimal behaviour
Zeilberger Creative Telescoping for Sums as Sequences: when a_n = sum_k F(n, k) with hypergeometric F, the algorithm returns a recurrence for a_n of minimal order; cost solves a linear system whose size grows like (order*degree); fails when F is not proper hypergeometric
Petkovsek Hyper Algorithm for Hypergeometric Solutions: decides whether a linear recurrence with polynomial coefficients has hypergeometric solutions (ratio rational in n) by enumerating leading/trailing coefficient factorisations; cost exponential in worst case for polynomial degrees; fallback when none exists is Abramov d'Alembertian or numerics
Abramov-Petkovsek Rational Solution Search: find rational solutions via denominator bound from the leading coefficient dispersion; cost polynomial; tested on a_(n+1) = (n+1)*a_n/n type
Richardson on Recurrence Terms for Hidden Asymptotics: compute a_n for n = N, 2N, ..., take ratio a_n/(n**g*mu**n) and extrapolate in 1/n; successive refinement achieves 8 to 12 digits for the constant C with N = 50 to 100 terms
Method of Differences for Polynomial Sequences: finite difference table to degree d with constant dth difference identifies polynomial; Newton forward form gives closed form; exact rational arithmetic; detect polynomial of degree 5 from 7 terms with the last difference zero check
Sequence Acceleration by Continued Fraction Conversion (Quotient-Difference Algorithm): e_k^(n), q_k^(n) from Rutishauser recurrences q_(k+1)^(n) = q_k^(n+1) + e_k^(n+1) - e_k^(n), e_(k+1)^(n) = e_k^(n+1)*q_(k+1)^(n+1)/q_(k+1)^(n); gives continued-fraction (S-fraction or J-fraction) of the generating function and poles by q_k limits (Hadamard detection of poles); unstable for ill-conditioned data
Stieltjes and Chebyshev Algorithms for Moment Sequences: from moments mu_k compute J-fraction coefficients alpha_k, beta_k; condition grows like 10**(1.5 n) for monomial moments on [0,1]; use modified moments with Chebyshev basis or discretised Stieltjes procedure to recover accuracy; for Hamburger or Stieltjes sequences the results are the Jacobi matrix of the measure
Gauss Quadrature from Moments (Golub-Welsch Reuse): the eigenvalues of the n x n Jacobi matrix (alpha_k, beta_k) give nodes and eigenvector first components squared give weights; cost O(n**2) with QR; applied to estimate limits of moment sequences and to bracket Stieltjes sums
Continued Fraction Acceleration of Limits: the convergents of a continued fraction (Wallis, Euler, Gauss) converge for a larger domain than series; evaluate by modified Lentz with tiny = 1e-30; Euler-Wallis recurrence forward; error bound via the tail: convergence rate set by minimal solution ratio
Stern-Brocot and Farey Search for Rational Limits: bounded denominators q <= Q reach best rational approximations within 1/(q*Q); use for detecting rational limits from numerical data with 12 digits: Q up to 10**5
Padé Acceleration of Slowly Convergent Fixed-Point Sequences (Anderson-Shanks Hybrid): for vector sequences use the Anderson window m = 5 to 10 on the residual differences; for scalar use Wynn
Monte Carlo and Stochastic Sequence Diagnostics:

Integrated Autocorrelation Time and Effective Sample Size: tau_int = 1/2 + sum_(k>=1) rho_k with windowing (Sokal: cut at k > c*tau_int with c = 5 to 6); N_eff = N/(2*tau_int); standard error of the mean sqrt(2*tau_int*var/N); failure for heavy-tailed or non-stationary chains
Batch Means and Overlapping Batch Means: split the chain into b batches of length N/b with b = N**(1/2); the variance of batch means estimates asymptotic variance with error O(N**(-1/3)) per Chien-Goldsman-Melamed; consistent without parametric model; cost O(N)
Gelman-Rubin R-hat and Split R-hat: compare between-chain and within-chain variance: R-hat = sqrt(((n-1)/n*W + B/n)/W); require split R-hat < 1.01 with at least 4 chains of 1000 or more; failure when chains share the same bias
Geweke Diagnostic for Stationarity: compare the means of the first 10 percent and last 50 percent of a chain with spectral-density variance estimates; z-score within +-2 for convergence; a drift gives a large value
Heidelberger-Welch Stationarity and Half-Width Test: iterate discarding initial fractions until a Cramer-von Mises test passes; half-width of the mean confidence interval below a target relative error (0.1); standard in coda
Cumulative Sum (CUSUM) Change Point Detection: S_k = sum (x_i - mean) with maximum of abs(S_k)/(sigma*sqrt n) distributed as Kolmogorov (sup of Brownian bridge); change point at argmax; level 1.36 for 5 percent
Hill Estimator for Heavy-Tailed Sequences: alpha_hat^-1 = (1/k)*sum_(i=1..k) ln(x_(i)/x_(k+1)) over top-k order statistics; choose k by plateau in Hill plot (about sqrt N); infinite-variance cases show alpha below 2 (sample variance diverges); bias for slowly varying correction
Fit of Extreme Value Distribution to Block Maxima or Exceedances (Pickands-Balkema-de Haan): generalised Pareto fit for excesses over a high threshold u (the 90 to 99 percent quantile); shape xi from maximum likelihood with cost O(N); threshold stability plot to select u
Bootstrap Error Estimate for Sequence Limits: block bootstrap for dependent data with block length N**(1/3); estimates the standard error of the extrapolated limit with 200 to 1000 resamples; cost 1000 times the extrapolation
Martingale Convergence Rate Check: for sequences satisfying E(x_(n+1)|F_n) = x_n use the Azuma-Hoeffding bound P(abs(x_n - x_0) > t) <= 2*exp(-t**2/(2*sum c_k**2)) with bounded increments c_k; gives explicit tails for the limit
Law of Iterated Logarithm Envelope: abs(S_n - n*mu) <= sigma*sqrt(2*n*ln ln n) infinitely often with equality; used as an envelope diagnostic for random walks; useless for finite deterministic sequences
Stochastic Approximation Step-Size Fallback (Robbins-Monro, Polyak-Ruppert Averaging): x_(n+1) = x_n - a_n*g_n with a_n = a/n**gamma, gamma in (1/2, 1); averaging gives asymptotically optimal variance with rate 1/sqrt(n); the rate of the last iterate is n**(-gamma/2)
Quasi-Monte Carlo Error Rate Estimate by Randomised Shifts: Cranley-Patterson random shift with 8 to 32 shifts of a Sobol or lattice rule gives an unbiased estimator and an error estimate from the sample standard deviation across shifts; error O(N**-1*(ln N)**d) for smooth integrands
Growth-Law Probes and Special Asymptotic Fallbacks for Sequences:

Growth Class Probe by Log Transforms: slope of ln a_n against ln n constant means polynomial n**g; slope of ln a_n against n constant means exponential; slope of ln ln a_n against n constant means doubly exponential (Sylvester, Fermat numbers); curvature of ln a_n against n*ln n constant means factorial; choose the plot whose slope stabilises first
Doubly Exponential Sequence Fit: a_(n+1) ~ a_n**2 gives ln a_n ~ c*2**n; estimate c from ln a_n/2**n -> c converging with error O(2**-n); example Sylvester: ln a_n/2**n converges quickly because the correction is a_n**-1-sized
Factorial and Stirling Fallback: n! ~ sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12n) + 1/(288 n**2) - ...); checked n = 10: relative error of leading term 8.37e-3 against 1/(12n) = 8.33e-3; use Gamma ratios Gamma(n+a)/Gamma(n+b) ~ n**(a-b) with Bernoulli-polynomial corrections
Hardy-Ramanujan-Rademacher Expansion for Partition-Type Sequences: p(n) ~ exp(pi*sqrt(2n/3))/(4*n*sqrt 3) with relative error O(n**-1/2); the improved argument n - 1/24 and Rademacher's convergent series sum_k A_k(n)*(...) give exact values after about sqrt(n) terms; checked n = 100: p = 190569292, leading form 1.99281e8, shifted form 1.98301e8 (both overshoot, convergent series needed for exactness)
Prime Counting Fallback Approximations: pi(x) ~ li(x) with error O(sqrt(x)*ln x) under RH; Riemann R(x) = sum mu(k)/k*li(x**(1/k)) improves it to a few units for x up to 10**10; for exact need sieving or Meissel-Lehmer-Lagarias-Miller-Odlyzko with O(x**(2/3)) cost
Smoothing by Cesaro, Abel and Riesz Means for Oscillating Sequences: the (C,1) mean (1/n)*sum s_k of a bounded oscillating sequence converges when the sequence is Cesaro summable; higher-order (C,k) for polynomially growing amplitude; regular and consistent; slow: error of order 1/n for linear oscillations
Subtract-Leading-Term-Then-Extrapolate: remove a known asymptotic leading term (like ln n in H_n - ln n) before Richardson to turn a divergent sequence into a convergent one; for H_n - ln n -> 0.5772156649 the error expansion is 1/(2n) - 1/(12n**2) + ..., so 1/n Richardson applies (digit count not rechecked here)
Even-Odd Subsequence Splitting for Two-Frequency Errors: if the error has terms in (-1)**n split into even and odd subsequences, extrapolate each (both converge to the same limit) and compare; difference measures the oscillating amplitude; cheaper than a Levin t with a high order
Variable Change to Fit Algebraic Exponents (h = n**(-1/p)): when the error is c*n**(-1/p)*(1 + d/n**(1/p) + ...) use h = n**(-1/p) so that Richardson with integer powers of h applies; need p from the exponent probe
Power Method Convergence Law: x_(k+1) = A*x_k/norm gives eigenvector error O(abs(lambda_2/lambda_1)**k) and Rayleigh quotient error O(abs(lambda_2/lambda_1)**(2k)) for symmetric A; Aitken on the Rayleigh sequence gains a further factor; stagnation when lambda_2 is close to lambda_1 (use Lanczos)
Lanczos Ritz Value Convergence Law: for symmetric matrices the extreme Ritz value error after k steps is bounded by (tan(angle)/T_(k-1)(1 + 2*gap))**2; convergence rate (1 - sqrt(gap))-like per step; better than the power method by a square root of the gap ratio
Inverse Iteration Shift Law: (A - sigma I)**-1 gives rate abs((lambda_1 - sigma)/(lambda_2 - sigma)); Rayleigh quotient iteration is cubic for symmetric A; choose sigma by Gershgorin or by the previous Ritz value
Sequences Generated by Newton-Type Iterations: error recurrence e_(n+1) ~ C*e_n**q gives log(1/e_n) doubling for q = 2; count correct digits d_n and check d_(n+1) = q*d_n; checked: Newton on x**2 = 2 doubles digits per step
Contractive Error Bound for Fixed-Point Sequences (A Posteriori): if g is a contraction with constant L < 1 then abs(x_n - x*) <= L/(1 - L)*abs(x_n - x_(n-1)); needs a certified L (interval derivative bound); Aitken estimate replaces L by observed ratio when not certified
Kantorovich and Smale alpha-Theory Certification: if abs of Newton's first step times a Lipschitz constant satisfies alpha = beta*gamma <= (13 - 3*sqrt 17)/4 = 0.1577 then Newton converges quadratically from x_0; gives certified sequences without exact root knowledge
Hankel SVD Denoising (Cadzow Iteration): alternate projection of a noisy sequence onto Hankel matrices of rank r: SVD truncation then anti-diagonal averaging; converges to a rank-r Hankel structure; cost O(N**2 r) per sweep with Lanczos; recovers modes under 10 to 20 dB noise
Gaussian Process and Spline Extrapolation of Limits (Not Recommended Without Model): extrapolation outside the sample window has unbounded error; allowed only when a convergence model (Richardson, Levin) fails and only with reported error from the posterior; prefer a model-based fit
Window Choice for Asymptotic Fits (Stability Plot): repeat the fit on windows n0..N for several n0 and check the parameter against n0; plateau in n0 indicates asymptotic regime; the trend 1/n0 indicates missing correction terms, add an extra term
