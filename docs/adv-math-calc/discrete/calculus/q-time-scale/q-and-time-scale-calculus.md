Scope: q-calculus, Hahn calculus and time-scale calculus as the unification of differential, difference and quantum calculus: q-numbers, q-factorials, q-Pochhammer symbols, Gaussian binomials, q-gamma and q-beta functions, the Jackson q-derivative and q-integral (product, quotient and chain rules, q-Leibniz, q-Taylor, q-integration by parts, q-Cauchy repeated integral), q-exponentials, q-trigonometric, q-hyperbolic and q-Bessel functions, post-quantum (p,q) and beta-derivatives, basic hypergeometric series (Heine, Jackson, Watson transformations, q-Gauss, q-Chu-Vandermonde, q-Pfaff-Saalschutz, q-Dixon, Dougall and Jackson sums, Ramanujan 1psi1, Rogers-Fine), Euler, Jacobi, quintuple and Rogers-Ramanujan identities, Bailey pairs and chains, theta and eta functions, linear q-difference equations (q-Casoratian, Adams, Birkhoff, q-Gevrey), the Askey scheme with q-Hermite, little and big q-Jacobi, q-Hahn, Al-Salam-Chihara and Askey-Wilson polynomials, q-Bernstein operators, the Hahn difference operator with its integral and discrete Hahn polynomials, quantum h-calculus, time-scale calculus (jump operators, delta, nabla and diamond derivatives, Cauchy integral, chain and product rules, Hilger exponential, trigonometric and Taylor functions, dynamic equations, Sturm-Liouville and Riccati equations, Gronwall and Holder inequalities, time-scale Laplace transform and its Z, hZ and q**N_0 specialisations), fractional difference calculus (nabla, delta, Grunwald-Letnikov, q-fractional and time-scale fractional operators), Sheffer, Appell, binomial-type and q-Appell sequences, exact tables verified by computation, and a final part of fallback and approximation methods (q-Zeilberger and q-holonomic methods, modular reduction of eta and theta, q to 1 asymptotics and Euler-Maclaurin for q-series, Richardson-extrapolated Jackson sums, Golub-Welsch quadrature for q-measures, q-Borel-Laplace summation, hybrid time-scale solvers, convolution quadrature and fast fractional convolution, certification and cross-checks).

==================== Q-CALCULUS: Q-NUMBERS, Q-FACTORIALS, Q-POCHHAMMER SYMBOLS AND GAUSSIAN BINOMIALS ====================

Conventions and Notation of q-Calculus:

q-Calculus Base Conventions: the base q is a fixed complex (usually real) number; 0 < q < 1 is the standard range for infinite products and Jackson integrals, q > 1 is reduced to it by q -> 1/q, q = 1 is the classical limit (q -> 1 is always the correspondence principle)
q-Bracket (q-Number): [n]_q = (1 - q**n)/(1 - q) = 1 + q + ... + q**(n-1) (n = 0,1,2,...; [0]_q = 0, [1]_q = 1, [n]_1 = n); for complex a, [a]_q = (1 - q**a)/(1 - q)
Symmetric (Quantum-Group) Bracket: [n]_(sym) = (q**n - q**(-n))/(q - q**(-1)) = q**(1-n)*[n]_(q**2), invariant under q -> 1/q; [n]_(sym) -> n as q -> 1
q-Bracket Addition Rule: [n+m]_q = [n]_q + q**n*[m]_q for integers (or complex) n, m (so [n+1]_q = 1 + q*[n]_q = [n]_q + q**n)
q-Bracket Difference Identity: [a]_q - [b]_q = q**b*[a-b]_q, and [a]_q = [b]_q + q**b*[a-b]_q (the identity behind every q-Pascal rule)
q-Bracket at q -> 1: lim_(q->1) [a]_q = a for every complex a (L'Hopital in q)
q-Bracket at q = -1: [n]_(-1) = 1 if n odd, 0 if n even
q-Bracket at Roots of Unity: [n]_z = 0 for z a primitive d-th root of unity (d > 1) iff d divides n; [n]_q is the product of the cyclotomic polynomials Phi_d(q) over d > 1, d \| n
q-Bracket Cyclotomic Factorisation: [n]_q = prod_(d\|n, d>1) Phi_d(q) (cyclotomic factorisation of 1 + q + ... + q**(n-1))
q-Factorial: [n]_q! = [1]_q*[2]_q*...*[n]_q = (q;q)_n/(1 - q)**n, [0]_q! = 1; [n]_q! -> n! as q -> 1
q-Double Factorial: [2n]_q!! = [2]_q*[4]_q*...*[2n]_q and [2n+1]_q!! = [1]_q*[3]_q*...*[2n+1]_q (so [n]_q! = [n]_q!!*[n-1]_q!!)
q-Falling Factorial (Jackson): [x]_(q,k) = [x]_q*[x-1]_q*...*[x-k+1]_q = (1 - q**x)(1 - q**(x-1))...(1 - q**(x-k+1))/(1 - q)**k, k = 0,1,2,...
q-Rising Factorial (Jackson): [x]^(q,k) = [x]_q*[x+1]_q*...*[x+k-1]_q = (q**x;q)_k/(1 - q)**k, whose q -> 1 limit is Pochhammer (x)_k
q-Shifted Factorial Definition: (a;q)_n = prod_(j=0..n-1) (1 - a*q**j), (a;q)_0 = 1, n = 0,1,2,...
q-Shifted Factorial, Infinite: (a;q)_inf = prod_(j=0..inf) (1 - a*q**j), absolutely convergent for \|q\| < 1 and all complex a; analytic in a, entire of order 0
Multiple-Argument Convention: (a_1,a_2,...,a_m;q)_n = (a_1;q)_n*(a_2;q)_n*...*(a_m;q)_n, also for n = inf
q-Shifted Factorial, General Index: (a;q)_nu = (a;q)_inf/(a*q**nu;q)_inf for complex nu (\|q\| < 1, a*q**nu not a pole)
q-Shifted Factorial, Negative Index: (a;q)_(-n) = 1/(a*q**(-n);q)_n = (-q/a)**n*q**(n*(n-1)/2)/(q/a;q)_n, n = 1,2,...
q-Pochhammer Law of Exponents: (a;q)_(n+m) = (a;q)_n*(a*q**n;q)_m for integers (or complex nu) n, m
Truncation Identity: (a;q)_n = (a;q)_inf/(a*q**n;q)_inf, \|q\| < 1
Reversal of a Finite Product: (a;q)_n = (-a)**n*q**(n*(n-1)/2)*(q**(1-n)/a;q)_n (reverses the order of the n factors)
Shift by -n: (a*q**(-n);q)_n = (-a)**n*q**(-n*(n+1)/2)*(q/a;q)_n
Negative-Power Pochhammer: (q**(-n);q)_k = (q;q)_n/(q;q)_(n-k)*(-1)**k*q**(k*(k-1)/2 - n*k), 0 <= k <= n; zero for k > n
Index Subtraction Formula: (a;q)_(n-k) = (a;q)_n/(q**(1-n)/a;q)_k*(-q/a)**k*q**(k*(k-1)/2 - n*k), 0 <= k <= n
Quadratic Doubling: (a;q)_(2n) = (a,a*q;q**2)_n and (a**2;q**2)_n = (a,-a;q)_n
Quadratic Doubling, Infinite: (a**2;q**2)_inf = (a,-a;q)_inf and (a;q)_inf = (a,a*q;q**2)_inf
q-Pochhammer Inversion in q: (a;q**(-1))_n = (-a)**n*q**(-n*(n-1)/2)*(1/a;q)_n (base inversion of a finite product)
Classical Limit of the Pochhammer Symbol: lim_(q->1) (q**a;q)_n/(1 - q)**n = (a)_n = a*(a+1)*...*(a+n-1)
Euler Function: phi(q) = (q;q)_inf = prod_(n=1..inf) (1 - q**n), \|q\| < 1; the basic modular object, eta(tau) = q**(1/24)*(q;q)_inf with q = e**(2*pi*i*tau)
Gaussian Binomial (q-Binomial) Definition: [n,k]_q = (q;q)_n/((q;q)_k*(q;q)_(n-k)) = [n]_q!/([k]_q!*[n-k]_q!) for 0 <= k <= n, zero otherwise; a polynomial in q with nonnegative integer coefficients
q-Binomial for General Upper Index: [a,k]_q = (q**(a-k+1);q)_k/(q;q)_k = [a]_q*[a-1]_q*...*[a-k+1]_q/[k]_q! for complex a, integer k >= 0
q-Binomial, Infinite Upper Index: lim_(n->inf) [n,k]_q = 1/(q;q)_k (\|q\| < 1)
q-Binomial Symmetry: [n,k]_q = [n,n-k]_q; degree k*(n-k), leading and trailing coefficients 1
q-Binomial Inversion of Base: [n,k]_(1/q) = q**(-k*(n-k))*[n,k]_q
q-Binomial Absorption: [n,k]_q = [n]_q/[k]_q*[n-1,k-1]_q (k >= 1)
q-Binomial Sum of Coefficients: [n,k]_q at q = 1 is C(n,k); the coefficient of q**m counts partitions of m fitting in a k x (n-k) box
q-Binomial as Inversion Generating Function: [n,k]_q = sum over 0-1 words of length n with k ones of q**inv(w) (inv = number of pairs of positions i < j with w_i = 1, w_j = 0)
q-Binomial Theorem (Finite, Rothe-Cauchy): (-x;q)_n = prod_(j=0..n-1) (1 + x*q**j) = sum_(k=0..n) q**(k*(k-1)/2)*[n,k]_q*x**k, and with x -> -x the Gauss alternating sum sum_(k=0..n) (-1)**k*q**(k*(k-1)/2)*[n,k]_q = delta_(n,0)
q-Binomial at q = -1: [n,k]_(-1) = C(floor(n/2),floor(k/2)) unless n is even and k is odd, in which case it is 0 (q-Lucas with d = 2)
q-Binomial at Roots of Unity (q-Lucas): for z a primitive d-th root of unity, n = d*n_1 + n_0, k = d*k_1 + k_0 with 0 <= n_0, k_0 < d, [n,k]_z = C(n_1,k_1)*[n_0,k_0]_z (see the Gaussian binomial entries of the discrete-summation catalog for the finite-field and Pascal rules)
q-Binomial Central Value at q = -1: [2n,n]_(-1) = C(n,n/2) for n even and 0 for n odd
Rogers-Szego Polynomials: H_n(x\|q) = sum_(k=0..n) [n,k]_q*x**k, three-term recurrence H_(n+1)(x\|q) = (1+x)*H_n(x\|q) - x*(1 - q**n)*H_(n-1)(x\|q), H_0 = 1, H_1 = 1 + x

Tables of q-Factorials, Gaussian Binomials, Partition Generating Functions, q-Bernoulli and q-Stirling Numbers:

| q-object | exact data |
|---|---|
| **Coefficients of [n]_q! (q**0 upward, list)** | |
| [2]_q! | [1,1]; value at q=1 is 2, degree 1 |
| [3]_q! | [1,2,2,1]; value at q=1 is 6, degree 3 |
| [4]_q! | [1,3,5,6,5,3,1]; value at q=1 is 24, degree 6 |
| [5]_q! | [1,4,9,15,20,22,20,15,9,4,1]; value at q=1 is 120, degree 10 |
| [6]_q! | [1,5,14,29,49,71,90,101,101,90,71,49,29,14,5,1]; value at q=1 is 720, degree 15 |
| [7]_q! | [1,6,20,49,98,169,259,359,455,531,573,573,531,455,359,259,169,98,49,20,6,1]; value at q=1 is 5040, degree 21 |
| **Coefficients of the Gaussian binomial [n,k]_q (q**0 upward)** | |
| [2,1]_q | [1,1]; sum = 2, degree 1 |
| [3,1]_q | [1,1,1]; sum = 3, degree 2 |
| [4,1]_q | [1,1,1,1]; sum = 4, degree 3 |
| [4,2]_q | [1,1,2,1,1]; sum = 6, degree 4 |
| [5,1]_q | [1,1,1,1,1]; sum = 5, degree 4 |
| [5,2]_q | [1,1,2,2,2,1,1]; sum = 10, degree 6 |
| [6,1]_q | [1,1,1,1,1,1]; sum = 6, degree 5 |
| [6,2]_q | [1,1,2,2,3,2,2,1,1]; sum = 15, degree 8 |
| [6,3]_q | [1,1,2,3,3,3,3,2,1,1]; sum = 20, degree 9 |
| [7,1]_q | [1,1,1,1,1,1,1]; sum = 7, degree 6 |
| [7,2]_q | [1,1,2,2,3,3,3,2,2,1,1]; sum = 21, degree 10 |
| [7,3]_q | [1,1,2,3,4,4,5,4,4,3,2,1,1]; sum = 35, degree 12 |
| [8,1]_q | [1,1,1,1,1,1,1,1]; sum = 8, degree 7 |
| [8,2]_q | [1,1,2,2,3,3,4,3,3,2,2,1,1]; sum = 28, degree 12 |
| [8,3]_q | [1,1,2,3,4,5,6,6,6,6,5,4,3,2,1,1]; sum = 56, degree 15 |
| [8,4]_q | [1,1,2,3,5,5,7,7,8,7,7,5,5,3,2,1,1]; sum = 70, degree 16 |
| **Galois numbers G_n(q) = sum_(k=0..n) [n,k]_q (subspaces of F_q**n for q a prime power)** | |
| G_0(q) | at q=2 is 1; at q=3 is 1; at q=1 is 1 |
| G_1(q) | at q=2 is 2; at q=3 is 2; at q=1 is 2 |
| G_2(q) | at q=2 is 5; at q=3 is 6; at q=1 is 4 |
| G_3(q) | at q=2 is 16; at q=3 is 28; at q=1 is 8 |
| G_4(q) | at q=2 is 67; at q=3 is 212; at q=1 is 16 |
| G_5(q) | at q=2 is 374; at q=3 is 2664; at q=1 is 32 |
| G_6(q) | at q=2 is 2825; at q=3 is 56632; at q=1 is 64 |
| G_7(q) | at q=2 is 29212; at q=3 is 2052656; at q=1 is 128 |
| **Generating functions of partitions as q-Pochhammer symbols (coefficients of q**0..q**15)** | |
| 1/(q;q)_inf = sum p(n)*q**n | [1,1,2,3,5,7,11,15,22,30,42,56,77,101,135,176] (partition numbers) |
| (-q;q)_inf = 1/(q;q**2)_inf | [1,1,1,2,2,3,4,5,6,8,10,12,15,18,22,27] (partitions into distinct parts = into odd parts, Euler) |
| (q;q)_inf | [1,-1,-1,0,0,1,0,1,0,0,0,0,-1,0,0,-1] (pentagonal number theorem: exponents n(3n-1)/2) |
| **Carlitz q-Bernoulli numbers beta_n (q(q*beta+1)**n - beta_n = delta_(n,1), umbral beta**k = beta_k)** | |
| beta_0, beta_1, beta_2 | 1; -1/(1+q); q/((1+q)*(1+q+q**2)); beta_n -> Bernoulli number B_n (B_1 = -1/2) as q -> 1 |
| Al-Salam q-Bernoulli numbers b_n defined by t/(e_q(t) - 1) = sum b_n*t**n/[n]_q! | b_0 = 1, b_1 = -1/(1+q), b_2 = q**2/((1+q)*(1+q+q**2)) (so b_2 = q*beta_2; the two q-analogues differ) |
| **q-Stirling numbers of the second kind S_q(n,k) (S_q(n+1,k) = q**(k-1)*S_q(n,k-1) + [k]_q*S_q(n,k), S_q(0,0) = 1)** | |
| S_q(2,1), S_q(2,2) | 1; q |
| S_q(3,k), k = 1,2,3 | 1; 2*q + q**2; q**3 |
| S_q(4,k), k = 1..4 | 1; 3*q + 3*q**2 + q**3; 3*q**3 + 2*q**4 + q**5; q**6 |
| S_q(5,k), k = 1..5 | 1; 4*q + 6*q**2 + 4*q**3 + q**4; 6*q**3 + 8*q**4 + 7*q**5 + 3*q**6 + q**7; 4*q**6 + 3*q**7 + 2*q**8 + q**9; q**10 |

q-Gamma and q-Beta Functions:

q-Gamma Function (Jackson, 0 < q < 1): Gamma_q(x) = (q;q)_inf/(q**x;q)_inf*(1 - q)**(1-x), meromorphic in x with simple poles at x = -m + 2*pi*i*k/ln(q), m = 0,1,2,..., k integer; Gamma_q(1) = Gamma_q(2) = 1
q-Gamma Function (q > 1, Moak form): Gamma_q(x) = (q**(-1);q**(-1))_inf/(q**(-x);q**(-1))_inf*(q - 1)**(1-x)*q**(x*(x-1)/2), with Gamma_q(1) = 1
q-Gamma Functional Equation: Gamma_q(x+1) = [x]_q*Gamma_q(x), hence Gamma_q(n+1) = [n]_q! for n = 0,1,2,...
q-Gamma Limit: lim_(q->1) Gamma_q(x) = Gamma(x) (Gosper's proof), locally uniform away from the poles
q-Gamma Reflection-Type Integral (Ismail): 1/Gamma_q(z) = sin(pi*z)/pi*integral(0..inf) t**(-z) dt/(-t*(1-q);q)_inf for 0 < Re z < 1, 0 < q < 1 (no elementary q-analogue of Gamma(z)*Gamma(1-z) = pi/sin(pi*z) is known)
q-Gamma Multiplication Formula: Gamma_q(n*x)*Gamma_r(1/n)*Gamma_r(2/n)*...*Gamma_r((n-1)/n) = ([n]_q)**(n*x-1)*Gamma_r(x)*Gamma_r(x+1/n)*...*Gamma_r(x+(n-1)/n) with r = q**n (q-analogue of Gauss multiplication)
q-Gamma Stirling Formula (Moak, 0 < q < 1): log Gamma_q(x) = (x - 1/2)*log[x]_q + Li_2(1 - q**x)/log q + C_q + o(1) as x -> +inf, C_q = (1/2)*log(2*pi) + (1/2)*log((q-1)/log q) - (1/24)*log q + log sum_(m=-inf..inf) (r**(m*(6*m+1)) - r**((3*m+1)*(2*m+1))), r = e**(4*pi**2/log q); Li_2 is the dilogarithm
q-Gamma Log-Convexity: Gamma_q is log-convex on (0,inf) for 0 < q < 1 (Askey, Moak)
q-Gamma Integral (Kac-Cheung form): Gamma_q(s) = integral(0..1/(1-q)) t**(s-1)*(q*(1-q)*t;q)_inf d_q t = integral(0..1/(1-q)) t**(s-1)*E_q(-q*t) d_q t, Re s > 0, 0 < q < 1
q-Gamma Raabe Formula (0 < q < 1): integral(0..1) log Gamma_q(x) dx = (1/2)*log(1 - q) - zeta(2)/log q + log (q;q)_inf
q-Gamma Special Values: Gamma_(e**(-2*pi))(1/2) = e**(-7*pi/8)*sqrt(e**(2*pi) - 1)/(2**(9/8)*pi**(3/4))*Gamma(1/4) and Gamma_(e**(-pi))(1/2) = e**(-7*pi/16)*sqrt(e**pi - 1)*(1 + sqrt(2))**(1/4)/(2**(15/16)*pi**(3/4))*Gamma(1/4) (analogues of Gamma(1/2) = sqrt(pi))
q-Beta Function: B_q(x,y) = Gamma_q(x)*Gamma_q(y)/Gamma_q(x+y), tending to the Euler beta function as q -> 1
q-Beta Integral (Jackson): B_q(x,y) = integral(0..1) t**(x-1)*(t*q;q)_inf/(t*q**y;q)_inf d_q t, Re x > 0, Re y > 0, 0 < q < 1
q-Beta, Integer Second Argument: B_q(x,n) = integral(0..1) t**(x-1)*(q*t;q)_(n-1) d_q t = [n-1]_q!/([x]_q*[x+1]_q*...*[x+n-1]_q), n = 1,2,..., in particular B_q(x,1) = 1/[x]_q

q-Derivative (Jackson Derivative): Definition and Rules:

q-Derivative Definition: D_q f(x) = (f(q*x) - f(x))/((q - 1)*x) for x != 0, q != 1 (also written (d/dx)_q f); D_q f(0) = f'(0) when f is differentiable at 0
q-Differential: d_q f(x) = f(q*x) - f(x) and d_q x = (q - 1)*x, so D_q f = d_q f/d_q x
Operator Form of D_q: D_q = (Q - 1)/((q - 1)*x) with the dilation Q f(x) = f(q*x), Q = q**(x*d/dx) = e**(ln(q)*x*d/dx); equivalently Q = 1 + (q - 1)*x*D_q
Classical Limit of D_q: lim_(q->1) D_q f(x) = f'(x) for every f differentiable at x
D_q as a Series in Ordinary Derivatives: D_q f(x) = sum_(k=0..inf) (q - 1)**k*x**k*f**(k+1)(x)/(k+1)! (f analytic, series convergent), so D_q f = f' + (q-1)*x*f''/2 + (q-1)**2*x**2*f'''/6 + ...
D_q in the Inverse Base: D_(1/q) f(x) = (D_q f)(x/q) (reflection q -> 1/q of the Jackson derivative)
q-Derivative Linearity: D_q(a*f + b*g) = a*D_q f + b*D_q g
q-Product Rule: D_q(f*g)(x) = f(q*x)*D_q g(x) + g(x)*D_q f(x) = f(x)*D_q g(x) + g(q*x)*D_q f(x)
q-Quotient Rule: D_q(f/g)(x) = (g(x)*D_q f(x) - f(x)*D_q g(x))/(g(x)*g(q*x)) when g(x)*g(q*x) != 0
q-Reciprocal Rule: D_q(1/g)(x) = -D_q g(x)/(g(x)*g(q*x))
q-Chain Rule for Power Substitution: D_q f(c*x**k) = (D_(q**k) f)(c*x**k)*D_q(c*x**k) for a constant c and integer k >= 1 (the chain rule has this form only for substitutions g(x) = c*x**k)
q-Derivative of a Monomial: D_q x**s = [s]_q*x**(s-1) for complex s (x > 0), in particular D_q x**n = [n]_q*x**(n-1)
q-Derivative of Negative Powers: D_q x**(-n) = -q**(-n)*[n]_q*x**(-n-1) = [-n]_q*x**(-n-1), n = 1,2,...
q-Derivative of the Logarithm: D_q ln x = ln(q)/((q - 1)*x) (x > 0), which tends to 1/x as q -> 1
q-Derivative of the q-Binomial Power: D_q (x - a)_q**n = [n]_q*(x - a)_q**(n-1), where (x - a)_q**n = prod_(j=0..n-1) (x - a*q**j), n = 1,2,...
q-Derivative of a Shifted Factorial in x: D_q (a*x;q)_n = -a*[n]_q*(a*q*x;q)_(n-1), n = 1,2,...
q-Derivative of the Infinite Product: D_q (a*x;q)_inf = -a/(1 - q)*(a*q*x;q)_inf and D_q 1/(a*x;q)_inf = a/((1 - q)*(a*x;q)_inf) for 0 < q < 1
Higher q-Derivative of a Monomial: D_q**n x**m = [m]_q!/[m-n]_q!*x**(m-n) for 0 <= n <= m, and 0 for n > m
Explicit Higher q-Derivative (Form 1): D_q**n f(x) = 1/((1-q)**n*x**n)*sum_(k=0..n) (-1)**k*[n,k]_q*q**(k*(k-1)/2 - (n-1)*k)*f(q**k*x)
Explicit Higher q-Derivative (Form 2): D_q**n f(x) = (-1)**n*q**(-n*(n-1)/2)/((1-q)**n*x**n)*sum_(r=0..n) (-1)**r*[n,r]_q*q**(r*(r-1)/2)*f(q**(n-r)*x)
q-Leibniz Formula: D_q**n (f*g)(x) = sum_(k=0..n) [n,k]_q*(D_q**k f)(q**(n-k)*x)*(D_q**(n-k) g)(x)
q-Derivatives at Zero: (D_q**n f)(0) = f**(n)(0)*[n]_q!/n! whenever the ordinary n-th derivative exists at 0
q-Taylor Series at Zero (Jackson): f(z) = sum_(n=0..inf) (D_q**n f)(0)*z**n/[n]_q! (the coefficients equal f**(n)(0)/n!, so this is the Maclaurin series and converges exactly where it does)
q-Taylor Formula about a Point (Jackson, Annaby-Mansour): f(x) = sum_(k=0..n-1) (D_q**k f)(a)*(x - a)_q**k/[k]_q! + R_n(x), R_n(x) = integral(a..x) (x - q*t)_q**(n-1)/[n-1]_q!*D_q**n f(t) d_q t, with (x - q*t)_q**(n-1) = prod_(j=1..n-1) (x - q**j*t); for a polynomial of degree < n the remainder vanishes
q-Monotonicity: for 0 < q < 1 and D_q f >= 0 on (0,b] one has f(q*x) <= f(x) for 0 < x <= b
q-Periodic Functions: D_q f = 0 on (0,inf) if and only if f(q*x) = f(x), whose solutions include non-constant functions such as cos(2*pi*ln(x)/ln(q))
Post-Quantum (p,q) Derivative: D_(p,q) f(x) = (f(p*x) - f(q*x))/((p - q)*x) for x != 0, p != q; D_(1,q) = D_q exactly and D_(p,1) = D_p
(p,q)-Number: [n]_(p,q) = (p**n - q**n)/(p - q) = sum_(k=0..n-1) p**(n-1-k)*q**k = p**(n-1)*[n]_(q/p); D_(p,q) x**n = [n]_(p,q)*x**(n-1)
Beta-Derivative: D_beta f(t) = (f(beta(t)) - f(t))/(beta(t) - t) for a strictly increasing continuous beta with beta(t) != t; beta(t) = q*t gives D_q and beta(t) = t + h gives the forward difference quotient (the common root of q-, h- and time-scale derivatives)

Jackson Integral and q-Integration:

Jackson Integral on (0,a]: integral(0..a) f(x) d_q x = (1 - q)*a*sum_(j=0..inf) q**j*f(a*q**j), 0 < q < 1
Jackson Integral on [a,b]: integral(a..b) f(x) d_q x = integral(0..b) f(x) d_q x - integral(0..a) f(x) d_q x
Jackson Integral on the Half Line: integral(0..inf) f(x) d_q x = (1 - q)*sum_(j=-inf..inf) q**j*f(q**j)
Jackson Integral for q > 1: integral(0..a) f(x) d_q x = (q - 1)*a*sum_(j=1..inf) q**(-j)*f(a*q**(-j))
Jackson Convergence Theorem: for 0 < q < 1, if \|f(x)*x**alpha\| is bounded on [0,A) for some 0 <= alpha < 1, then the Jackson integral converges on [0,A) to a q-antiderivative F of f that is continuous at 0 with F(0) = 0
q-Integral as Riemann-Stieltjes Sum: integral(0..a) f(x) d_q x is the Riemann sum of f over the geometric partition a*q**j (weights (1-q)*a*q**j, j >= 0), equivalently a Riemann-Stieltjes integral against a step function
Limit q -> 1 of the Jackson Integral: lim_(q->1) integral(0..a) f(x) d_q x = integral(0..a) f(x) dx for every bounded Riemann integrable f on [0,a]
q-Fundamental Theorem, Part 1: if F is continuous at 0 and D_q F = f then integral(0..x) f(t) d_q t = F(x) - F(0)
q-Fundamental Theorem, Part 2: D_q integral(0..x) f(t) d_q t = f(x) for f continuous at 0 or satisfying the Jackson condition
q-Integral of a q-Derivative on [a,b]: integral(a..b) D_q F(x) d_q x = F(b) - F(a)
q-Integration by Parts, Form 1: integral(a..b) f(x)*D_q g(x) d_q x = [f(x)*g(x)]_a^b - integral(a..b) D_q f(x)*g(q*x) d_q x
q-Integration by Parts, Form 2: integral(a..b) f(q*x)*D_q g(x) d_q x = [f(x)*g(x)]_a^b - integral(a..b) D_q f(x)*g(x) d_q x
q-Integral of a Monomial: integral(0..a) x**s d_q x = a**(s+1)/[s+1]_q for Re s > -1; for s = -1 the q-integral of 1/x diverges
q-Integral Dilation: integral(0..a) f(c*x) d_q x = (1/c)*integral(0..c*a) f(u) d_q u for c > 0
q-Integral Positivity: for 0 < q < 1, f >= 0 on [0,a] implies integral(0..a) f d_q x >= 0, and \|integral(0..a) f d_q x\| <= integral(0..a) \|f\| d_q x (positive weights)
q-Integral of q-Exponentials: integral(0..x) e_q(a*t) d_q t = (e_q(a*x) - 1)/a and integral(0..x) E_q(a*q*t) d_q t = (E_q(a*x) - 1)/a for a != 0, 0 < q < 1
q-Cauchy Formula for Repeated Integration: the n-fold iterated q-integral from 0 to x of f equals integral(0..x) (x - q*t)_q**(n-1)/[n-1]_q!*f(t) d_q t, n = 1,2,...
q-Integral of a q-Binomial Power: integral(0..1) (q*x;q)_n d_q x = 1/[n+1]_q for n = 0,1,2,... (from B_q(1,n+1))

q-Exponential, q-Trigonometric and q-Hyperbolic Functions:

q-Exponential e_q (Jackson, 0 < q < 1): e_q(x) = sum_(n=0..inf) x**n/[n]_q! = 1/((1 - q)*x;q)_inf for \|x\| < 1/(1 - q); meromorphic in x with simple poles at x = q**(-k)/(1 - q), k = 0,1,2,...
q-Exponential E_q (Jackson, 0 < q < 1): E_q(x) = sum_(n=0..inf) q**(n*(n-1)/2)*x**n/[n]_q! = (-(1 - q)*x;q)_inf, an entire function of x
q-Exponential for q > 1: e_q(x) = sum_(n=0..inf) x**n/[n]_q! is entire (since [n]_q! grows like q**(n*(n-1)/2)) and e_q = E_(1/q) with the roles of the two exponentials exchanged
Inverse Relation of the q-Exponentials: e_q(x)*E_q(-x) = 1 for 0 < q < 1 and \|x\| < 1/(1 - q)
Exchange of Base: e_(1/q)(x) = E_q(x) for 0 < q < 1 (all x, the left side being entire for base > 1)
q-Exponential Eigenfunction Property: D_q e_q(a*x) = a*e_q(a*x) and D_q E_q(a*x) = a*E_q(a*q*x); the solution of D_q y = a*y, y(0) = 1 is e_q(a*x)
q-Exponential Functional Equations: e_q(q*x) = (1 - (1 - q)*x)*e_q(x) and E_q(q*x) = E_q(x)/(1 + (1 - q)*x), 0 < q < 1
q-Exponential Limit: lim_(q->1) e_q(x) = lim_(q->1) E_q(x) = e**x, locally uniformly in x
q-Exponential Logarithm Series: log e_q(x) = sum_(n=1..inf) ((1 - q)*x)**n/(n*(1 - q**n)) for 0 < q < 1, \|(1 - q)*x\| < 1; hence (1 - q)*log e_q(x/(1 - q)) -> Li_2(x) as q -> 1 (dilogarithm)
q-Exponential Addition Formula: e_q(x)*e_q(y) = e_q(x + y) when the quantities q-commute, y*x = q*x*y (Schutzenberger, Cigler); it fails for commuting numbers x, y
q-Exponential Product Form E_q: E_q(x) = (-(1-q)*x;q)_inf = prod_(k=0..inf) (1 + (1 - q)*q**k*x), whose zeros are x = -q**(-k)/(1 - q)
Tsallis q-Exponential (a different object): exp_q(x) = (1 + (1 - q)*x)**(1/(1 - q)) for 1 + (1 - q)*x > 0, inverse of ln_q(x) = (x**(1-q) - 1)/(1 - q), with d/dx exp_q(x) = exp_q(x)**q (nonextensive statistics, not Jackson's q-calculus)
q-Cosine and q-Sine (Jackson): cos_q(x) = (e_q(i*x) + e_q(-i*x))/2 = sum_(n=0..inf) (-1)**n*x**(2*n)/[2*n]_q! and sin_q(x) = (e_q(i*x) - e_q(-i*x))/(2*i) = sum_(n=0..inf) (-1)**n*x**(2*n+1)/[2*n+1]_q!
q-Cosine and q-Sine Companions: Cos_q(x) = (E_q(i*x) + E_q(-i*x))/2 = sum_(n=0..inf) (-1)**n*q**(n*(2*n-1))*x**(2*n)/[2*n]_q! and Sin_q(x) = (E_q(i*x) - E_q(-i*x))/(2*i) = sum_(n=0..inf) (-1)**n*q**(n*(2*n+1))*x**(2*n+1)/[2*n+1]_q!
q-Trigonometric Derivatives: D_q sin_q(x) = cos_q(x), D_q cos_q(x) = -sin_q(x), D_q Sin_q(x) = Cos_q(q*x), D_q Cos_q(x) = -Sin_q(q*x)
q-Euler Formula: e_q(i*x) = cos_q(x) + i*sin_q(x) and E_q(i*x) = Cos_q(x) + i*Sin_q(x)
q-Pythagorean Identities: cos_q(x)*Cos_q(x) + sin_q(x)*Sin_q(x) = 1 and sin_q(x)*Cos_q(x) = cos_q(x)*Sin_q(x) (from e_q(i*x)*E_q(-i*x) = 1; the usual cos**2 + sin**2 = 1 does not hold for q != 1)
q-Hyperbolic Functions: cosh_q(x) = (e_q(x) + e_q(-x))/2 and sinh_q(x) = (e_q(x) - e_q(-x))/2, Cosh_q(x) = (E_q(x) + E_q(-x))/2 and Sinh_q(x) = (E_q(x) - E_q(-x))/2
q-Hyperbolic Derivatives: D_q sinh_q(x) = cosh_q(x), D_q cosh_q(x) = sinh_q(x), D_q Sinh_q(x) = Cosh_q(q*x), D_q Cosh_q(x) = Sinh_q(q*x)
q-Hyperbolic Identities: cosh_q(x)*Cosh_q(x) - sinh_q(x)*Sinh_q(x) = 1 and sinh_q(x)*Cosh_q(x) = cosh_q(x)*Sinh_q(x)
q-Hyperbolic Series: cosh_q(x) = sum_(n=0..inf) x**(2*n)/[2*n]_q! and sinh_q(x) = sum_(n=0..inf) x**(2*n+1)/[2*n+1]_q!
Jackson q-Bessel Function of the First Kind: J_nu^((1))(x;q) = (q**(nu+1);q)_inf/(q;q)_inf*(x/2)**nu*2phi1(0,0;q**(nu+1);q,-x**2/4), \|x\| < 2, 0 < q < 1
Jackson q-Bessel Function of the Second Kind: J_nu^((2))(x;q) = (q**(nu+1);q)_inf/(q;q)_inf*(x/2)**nu*0phi1(-;q**(nu+1);q,-q**(nu+1)*x**2/4) with 0phi1(-;c;q,z) = sum_(n=0..inf) q**(n*(n-1))*z**n/((q;q)_n*(c;q)_n), entire in x
Relation of the Two Jackson Bessel Functions: J_nu^((2))(x;q) = (-x**2/4;q)_inf*J_nu^((1))(x;q) for \|x\| < 2
q-Bessel Classical Limit: lim_(q->1) J_nu^((1))((1 - q)*x;q) = J_nu(x) (Bessel function of the first kind)

Tables of q-Derivatives of Elementary Functions:

| function f(x) | D_q f(x) (0 < q < 1 unless noted, x != 0) |
|---|---|
| **Powers and logarithms** | |
| x**s (s complex, x > 0) | [s]_q*x**(s-1) = (1 - q**s)/(1 - q)*x**(s-1) |
| 1/x | -x**(-2)/q = -q**(-1)*x**(-2) |
| sqrt(x) | (1 - q**(1/2))/(1 - q)*x**(-1/2) = x**(-1/2)/(1 + q**(1/2)) |
| ln x | ln(q)/((q - 1)*x) |
| **q-Exponentials and q-trigonometric functions** | |
| e_q(a*x) | a*e_q(a*x) |
| E_q(a*x) | a*E_q(a*q*x) |
| sin_q(a*x) | a*cos_q(a*x) |
| cos_q(a*x) | -a*sin_q(a*x) |
| sinh_q(a*x) | a*cosh_q(a*x) |
| cosh_q(a*x) | a*sinh_q(a*x) |
| **q-Pochhammer products in the variable** | |
| (a*x;q)_n | -a*[n]_q*(a*q*x;q)_(n-1), n = 1,2,... |
| (a*x;q)_inf | -a/(1 - q)*(a*q*x;q)_inf |
| 1/(a*x;q)_inf | a/((1 - q)*(a*x;q)_inf) |
| (x - a)_q**n = prod_(j=0..n-1) (x - a*q**j) | [n]_q*(x - a)_q**(n-1) |
| **Rational and composite functions** | |
| 1/(1 + x**2) | -(1 + q)*x/((1 + x**2)*(1 + q**2*x**2)) |
| 1/(1 - a*x) | a/(1 - a*q*x)/(1 - a*x) |

Exact Values and Constants of q-Calculus (computed and cross-checked):

| quantity | exact or computed value |
|---|---|
| **q-Brackets [n]_q at fixed q (n = 1..12, exact)** | |
| [n]_q, n = 1..12, q = 2 | 1, 3, 7, 15, 31, 63, 127, 255, 511, 1023, 2047, 4095 |
| [n]_q, n = 1..12, q = 3 | 1, 4, 13, 40, 121, 364, 1093, 3280, 9841, 29524, 88573, 265720 |
| [n]_q, n = 1..12, q = 1/2 | 1, 3/2, 7/4, 15/8, 31/16, 63/32, 127/64, 255/128, 511/256, 1023/512, 2047/1024, 4095/2048 |
| [n]_q, n = 1..12, q = -2 | 1, -1, 3, -5, 11, -21, 43, -85, 171, -341, 683, -1365 |
| **Jackson q-integrals of monomials at q = 1/2: integral(0..1) x**n d_q x = 1/[n+1]_q (exact)** | |
| integral(0..1) x**0 d_q x, q = 1/2 | 1 |
| integral(0..1) x**1 d_q x, q = 1/2 | 2/3 |
| integral(0..1) x**2 d_q x, q = 1/2 | 4/7 |
| integral(0..1) x**3 d_q x, q = 1/2 | 8/15 |
| integral(0..1) x**4 d_q x, q = 1/2 | 16/31 |
| integral(0..1) x**5 d_q x, q = 1/2 | 32/63 |
| integral(0..1) x**6 d_q x, q = 1/2 | 64/127 |
| integral(0..1) x**7 d_q x, q = 1/2 | 128/255 |
| integral(0..1) x**8 d_q x, q = 1/2 | 256/511 |
| integral(0..1) x**9 d_q x, q = 1/2 | 512/1023 |
| integral(0..1) x**10 d_q x, q = 1/2 | 1024/2047 |
| **Euler function (q;q)_inf and (-q;q)_inf (12 significant digits)** | |
| (q;q)_inf and (-q;q)_inf at q = 1/10 | 0.890010099999 and 1.11223456914 |
| (q;q)_inf and (-q;q)_inf at q = 2/10 | 0.760332795871 and 1.26050080671 |
| (q;q)_inf and (-q;q)_inf at q = 3/10 | 0.612648154213 and 1.47214342609 |
| (q;q)_inf and (-q;q)_inf at q = 4/10 | 0.451860550846 and 1.80256395507 |
| (q;q)_inf and (-q;q)_inf at q = 5/10 | 0.288788095087 and 2.38423102903 |
| (q;q)_inf and (-q;q)_inf at q = 6/10 | 0.143121482145 and 3.61389004789 |
| (q;q)_inf and (-q;q)_inf at q = 7/10 | 0.0423158973846 and 7.2009768327 |
| (q;q)_inf and (-q;q)_inf at q = 8/10 | 0.00336800585242 and 28.4612743188 |
| (q;q)_inf and (-q;q)_inf at q = 9/10 | 1.28606743428e-06 and 1744.16862515 |
| **q-exponential e_q(1) = 1/((1-q);q)_inf and Gamma_q(1/2) (12 significant digits)** | |
| e_q(1) and Gamma_q(1/2) at q = 1/10 | 11.0999091817 and 1.27964149821 |
| e_q(1) and Gamma_q(1/2) at q = 2/10 | 6.1986771918 and 1.38187398634 |
| e_q(1) and Gamma_q(1/2) at q = 3/10 | 4.62726392892 and 1.4571207387 |
| e_q(1) and Gamma_q(1/2) at q = 4/10 | 3.88278216948 and 1.51881600566 |
| e_q(1) and Gamma_q(1/2) at q = 5/10 | 3.46274661946 and 1.57203272579 |
| e_q(1) and Gamma_q(1/2) at q = 6/10 | 3.19910384979 and 1.61932545142 |
| e_q(1) and Gamma_q(1/2) at q = 7/10 | 3.02033120328 and 1.66218988588 |
| e_q(1) and Gamma_q(1/2) at q = 8/10 | 2.89159996563 and 1.70158888372 |
| e_q(1) and Gamma_q(1/2) at q = 9/10 | 2.79441775058 and 1.73818435156 |

Further Gaussian Binomial, Galois and q-Stirling Tables:

| q-object | exact data |
|---|---|
| **Further Gaussian binomials [n,k]_q (coefficients of q**0 upward)** | |
| [9,1]_q | [1,1,1,1,1,1,1,1,1]; sum = 9 |
| [9,2]_q | [1,1,2,2,3,3,4,4,4,3,3,2,2,1,1]; sum = 36 |
| [9,3]_q | [1,1,2,3,4,5,7,7,8,8,8,7,7,5,4,3,2,1,1]; sum = 84 |
| [9,4]_q | [1,1,2,3,5,6,8,9,11,11,12,11,11,9,8,6,5,3,2,1,1]; sum = 126 |
| [10,1]_q | [1,1,1,1,1,1,1,1,1,1]; sum = 10 |
| [10,2]_q | [1,1,2,2,3,3,4,4,5,4,4,3,3,2,2,1,1]; sum = 45 |
| [10,3]_q | [1,1,2,3,4,5,7,8,9,10,10,10,10,9,8,7,5,4,3,2,1,1]; sum = 120 |
| [10,4]_q | [1,1,2,3,5,6,9,10,13,14,16,16,18,16,16,14,13,10,9,6,5,3,2,1,1]; sum = 210 |
| [10,5]_q | [1,1,2,3,5,7,9,11,14,16,18,19,20,20,19,18,16,14,11,9,7,5,3,2,1,1]; sum = 252 |
| [11,1]_q | [1,1,1,1,1,1,1,1,1,1,1]; sum = 11 |
| [11,2]_q | [1,1,2,2,3,3,4,4,5,5,5,4,4,3,3,2,2,1,1]; sum = 55 |
| [11,3]_q | [1,1,2,3,4,5,7,8,10,11,12,12,13,12,12,11,10,8,7,5,4,3,2,1,1]; sum = 165 |
| [11,4]_q | [1,1,2,3,5,6,9,11,14,16,19,20,23,23,24,23,23,20,19,16,14,11,9,6,5,3,2,1,1]; sum = 330 |
| [11,5]_q | [1,1,2,3,5,7,10,12,16,19,23,25,29,30,32,32,32,30,29,25,23,19,16,12,10,7,5,3,2,1,1]; sum = 462 |
| [12,1]_q | [1,1,1,1,1,1,1,1,1,1,1,1]; sum = 12 |
| [12,2]_q | [1,1,2,2,3,3,4,4,5,5,6,5,5,4,4,3,3,2,2,1,1]; sum = 66 |
| [12,3]_q | [1,1,2,3,4,5,7,8,10,12,13,14,15,15,15,15,14,13,12,10,8,7,5,4,3,2,1,1]; sum = 220 |
| [12,4]_q | [1,1,2,3,5,6,9,11,15,17,21,23,27,28,31,31,33,31,31,28,27,23,21,17,15,11,9,6,5,3,2,1,1]; sum = 495 |
| [12,5]_q | [1,1,2,3,5,7,10,13,17,21,26,30,35,39,43,46,48,49,49,48,46,43,39,35,30,26,21,17,13,10,7,5,3,2,1,1]; sum = 792 |
| [12,6]_q | [1,1,2,3,5,7,11,13,18,22,28,32,39,42,48,51,55,55,58,55,55,51,48,42,39,32,28,22,18,13,11,7,5,3,2,1,1]; sum = 924 |
| **Galois numbers G_n(q) at q = 2 and q = 3 (number of subspaces of F_q**n)** | |
| G_8 | 417199 at q = 2; 127902864 at q = 3 |
| G_9 | 8283458 at q = 2; 13721229088 at q = 3 |
| G_10 | 229755605 at q = 2; 2544826627424 at q = 3 |
| G_11 | 8933488744 at q = 2; 815300788443072 at q = 3 |
| G_12 | 488176700923 at q = 2; 452436459318538048 at q = 3 |
| **q-Stirling numbers of the second kind S_q(n,k), n = 6,7 (S_q(n+1,k) = q**(k-1)*S_q(n,k-1) + [k]_q*S_q(n,k); [x]_q**n = sum_k S_q(n,k)*[x]_q*[x-1]_q*...*[x-k+1]_q)** | |
| S_q(6,k), k = 1..6 | 1; 5*q + 10*q**2 + 10*q**3 + 5*q**4 + q**5; 10*q**3 + 20*q**4 + 25*q**5 + 19*q**6 + 11*q**7 + 4*q**8 + q**9; 10*q**6 + 15*q**7 + 16*q**8 + 13*q**9 + 7*q**10 + 3*q**11 + q**12; 5*q**10 + 4*q**11 + 3*q**12 + 2*q**13 + q**14; q**15 |
| S_q(7,k), k = 1..7 | 1; 6*q + 15*q**2 + 20*q**3 + 15*q**4 + 6*q**5 + q**6; 15*q**3 + 40*q**4 + 65*q**5 + 69*q**6 + 56*q**7 + 34*q**8 + 16*q**9 + 5*q**10 + q**11; 20*q**6 + 45*q**7 + 66*q**8 + 73*q**9 + 62*q**10 + 43*q**11 + 25*q**12 + 11*q**13 + 4*q**14 + q**15; 15*q**10 + 24*q**11 + 28*q**12 + 27*q**13 + 22*q**14 + 13*q**15 + 7*q**16 + 3*q**17 + q**18; 6*q**15 + 5*q**16 + 4*q**17 + 3*q**18 + 2*q**19 + q**20; q**21 |
| **q-Stirling numbers of the first kind: [x]_q*[x-1]_q*...*[x-n+1]_q = sum_k s_q(n,k)*[x]_q**k, s_q(n+1,k) = q**(-n)*(s_q(n,k-1) - [n]_q*s_q(n,k))** | |
| s_q(1,1), s_q(2,1), s_q(2,2) | 1; -1/q; q**(-1) |
| s_q(3,k), k = 1..3 (values 2, -3, 1 at q = 1) | (1+q)/q**3; -(2+q)/q**3; 1/q**3 |

Cyclotomic Factorisation, Finite q-Pochhammer Polynomials and the Finite q-Binomial Theorem (Tables):

| polynomial | coefficient list (q**0 upward) |
|---|---|
| **Cyclotomic polynomials Phi_d(q) and the factorisation [n]_q = product of Phi_d(q) over d dividing n, d > 1** | |
| Phi_2(q) | [1,1] |
| Phi_3(q) | [1,1,1] |
| Phi_4(q) | [1,0,1] |
| Phi_5(q) | [1,1,1,1,1] |
| Phi_6(q) | [1,-1,1] |
| Phi_7(q) | [1,1,1,1,1,1,1] |
| Phi_8(q) | [1,0,0,0,1] |
| Phi_9(q) | [1,0,0,1,0,0,1] |
| Phi_10(q) | [1,-1,1,-1,1] |
| Phi_11(q) | [1,1,1,1,1,1,1,1,1,1,1] |
| Phi_12(q) | [1,0,-1,0,1] |
| [6]_q (example of the factorisation) | (1+q)*(1+q+q**2)*(1-q+q**2) = Phi_2*Phi_3*Phi_6 = 1+q+q**2+q**3+q**4+q**5 |
| **Finite q-Pochhammer products (q;q)_n and (-q;q)_n as polynomials (coefficients of q**0 upward)** | |
| (q;q)_1 and (-q;q)_1 | [1,-1] and [1,1] |
| (q;q)_2 and (-q;q)_2 | [1,-1,-1,1] and [1,1,1,1] |
| (q;q)_3 and (-q;q)_3 | [1,-1,-1,0,1,1,-1] and [1,1,1,2,1,1,1] |
| (q;q)_4 and (-q;q)_4 | [1,-1,-1,0,0,2,0,0,-1,-1,1] and [1,1,1,2,2,2,2,2,1,1,1] |
| (q;q)_5 and (-q;q)_5 | [1,-1,-1,0,0,1,1,1,-1,-1,-1,0,0,1,1,-1] and [1,1,1,2,2,3,3,3,3,3,3,2,2,1,1,1] |
| (q;q)_6 and (-q;q)_6 | [1,-1,-1,0,0,1,0,2,0,-1,-1,-1,-1,0,2,0,1,0,0,-1,-1,1] and [1,1,1,2,2,3,4,4,4,5,5,5,5,4,4,4,3,2,2,1,1,1] |
| (q;q)_7 and (-q;q)_7 | [1,-1,-1,0,0,1,0,1,1,0,-1,-1,-2,0,0,0,2,1,1,0,-1,-1,0,-1,0,0,1,1,-1] and [1,1,1,2,2,3,4,5,5,6,7,7,8,8,8,8,8,7,7,6,5,5,4,3,2,2,1,1,1] |
| (q;q)_8 and (-q;q)_8 | [1,-1,-1,0,0,1,0,1,0,1,0,-1,-2,-1,0,-1,1,1,2,1,1,-1,0,-1,-2,-1,0,1,0,1,0,1,0,0,-1,-1,1] and [1,1,1,2,2,3,4,5,6,7,8,9,10,11,12,13,13,13,14,13,13,13,12,11,10,9,8,7,6,5,4,3,2,2,1,1,1] |
| **Finite q-binomial theorem: coefficient of x**k in (x;q)_n is (-1)**k*q**(k(k-1)/2)*[n,k]_q (lists of q-coefficients, q**0 upward)** | |
| (x;q)_2, coefficients of x**0..x**2 | [1]; [-1,-1]; [0,1] |
| (x;q)_3, coefficients of x**0..x**3 | [1]; [-1,-1,-1]; [0,1,1,1]; [0,0,0,-1] |
| (x;q)_4, coefficients of x**0..x**4 | [1]; [-1,-1,-1,-1]; [0,1,1,2,1,1]; [0,0,0,-1,-1,-1,-1]; [0,0,0,0,0,0,1] |
| (x;q)_5, coefficients of x**0..x**5 | [1]; [-1,-1,-1,-1,-1]; [0,1,1,2,2,2,1,1]; [0,0,0,-1,-1,-2,-2,-2,-1,-1]; [0,0,0,0,0,0,1,1,1,1,1]; [0,0,0,0,0,0,0,0,0,0,-1] |
| (x;q)_6, coefficients of x**0..x**6 | [1]; [-1,-1,-1,-1,-1,-1]; [0,1,1,2,2,3,2,2,1,1]; [0,0,0,-1,-1,-2,-3,-3,-3,-3,-2,-1,-1]; [0,0,0,0,0,0,1,1,2,2,3,2,2,1,1]; [0,0,0,0,0,0,0,0,0,0,-1,-1,-1,-1,-1,-1]; [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1] |
| **Gaussian binomials at q = -1 (q-Lucas with d = 2)** | |
| [2,k]_(-1), k = 0..2 | 1, 0, 1 |
| [3,k]_(-1), k = 0..3 | 1, 1, 1, 1 |
| [4,k]_(-1), k = 0..4 | 1, 0, 2, 0, 1 |
| [5,k]_(-1), k = 0..5 | 1, 1, 2, 2, 1, 1 |
| [6,k]_(-1), k = 0..6 | 1, 0, 3, 0, 3, 0, 1 |
| [7,k]_(-1), k = 0..7 | 1, 1, 3, 3, 3, 3, 1, 1 |
| [8,k]_(-1), k = 0..8 | 1, 0, 4, 0, 6, 0, 4, 0, 1 |
| [9,k]_(-1), k = 0..9 | 1, 1, 4, 4, 6, 6, 4, 4, 1, 1 |

q-Brackets at Roots of Unity and Gaussian Binomial Values:

q-Bracket at a Primitive Root of Unity: for zeta = e**(2*pi*i/d) one has [n]_zeta = e**(i*pi*(n-1)/d)*sin(pi*n/d)/sin(pi/d), so \|[n]_zeta\| = \|sin(pi*n/d)/sin(pi/d)\| is periodic in n with period d and vanishes exactly when d divides n
Symmetric Bracket at q = e**(i*theta): [n]_(sym) = sin(n*theta)/sin(theta), real and equal to the Chebyshev polynomial U_(n-1)(cos theta)
Quantum Dimensions at Roots of Unity: at theta = pi/(k+2) the values [n]_(sym) = sin(n*pi/(k+2))/sin(pi/(k+2)), n = 1,...,k+1, are positive and [k+2]_(sym) = 0; these are the quantum dimensions of the simple objects of the SU(2) fusion category at level k, for example k = 3 gives 1, 1.618..., 1.618..., 1 (the golden ratio 2*cos(pi/5) = [2]_(sym) at q = e**(i*pi/5))

| Gaussian binomial row | values [n,k]_q for k = 0..n |
|---|---|
| **[n,k]_q at q = 2 (number of k-dimensional subspaces of F_2**n)** | |
| [2,k]_2 | 1, 3, 1 |
| [3,k]_2 | 1, 7, 7, 1 |
| [4,k]_2 | 1, 15, 35, 15, 1 |
| [5,k]_2 | 1, 31, 155, 155, 31, 1 |
| [6,k]_2 | 1, 63, 651, 1395, 651, 63, 1 |
| [7,k]_2 | 1, 127, 2667, 11811, 11811, 2667, 127, 1 |
| [8,k]_2 | 1, 255, 10795, 97155, 200787, 97155, 10795, 255, 1 |
| [9,k]_2 | 1, 511, 43435, 788035, 3309747, 3309747, 788035, 43435, 511, 1 |
| [10,k]_2 | 1, 1023, 174251, 6347715, 53743987, 109221651, 53743987, 6347715, 174251, 1023, 1 |
| [11,k]_2 | 1, 2047, 698027, 50955971, 866251507, 3548836819, 3548836819, 866251507, 50955971, 698027, 2047, 1 |
| [12,k]_2 | 1, 4095, 2794155, 408345795, 13910980083, 114429029715, 230674393235, 114429029715, 13910980083, 408345795, 2794155, 4095, 1 |
| **[n,k]_q at q = 3 (number of k-dimensional subspaces of F_3**n)** | |
| [2,k]_3 | 1, 4, 1 |
| [3,k]_3 | 1, 13, 13, 1 |
| [4,k]_3 | 1, 40, 130, 40, 1 |
| [5,k]_3 | 1, 121, 1210, 1210, 121, 1 |
| [6,k]_3 | 1, 364, 11011, 33880, 11011, 364, 1 |
| [7,k]_3 | 1, 1093, 99463, 925771, 925771, 99463, 1093, 1 |
| [8,k]_3 | 1, 3280, 896260, 25095280, 75913222, 25095280, 896260, 3280, 1 |
| [9,k]_3 | 1, 9841, 8069620, 678468820, 6174066262, 6174066262, 678468820, 8069620, 9841, 1 |
| [10,k]_3 | 1, 29524, 72636421, 18326727760, 500777836042, 1506472167928, 500777836042, 18326727760, 72636421, 29524, 1 |
| [11,k]_3 | 1, 88573, 653757313, 494894285941, 40581331447162, 366573514642546, 366573514642546, 40581331447162, 494894285941, 653757313, 88573, 1 |
| [12,k]_3 | 1, 265720, 5883904390, 13362799477720, 3287582741506063, 89117945389585840, 267598665689058580, 89117945389585840, 3287582741506063, 13362799477720, 5883904390, 265720, 1 |

==================== Q-HYPERGEOMETRIC (BASIC HYPERGEOMETRIC) SERIES, Q-SERIES IDENTITIES AND PARTITIONS ====================

Basic Hypergeometric Series: Definitions and Convergence:

Unilateral Basic Hypergeometric Series: r_phi_s(a_1,...,a_r;b_1,...,b_s;q,z) = sum_(n=0..inf) (a_1,...,a_r;q)_n/((q,b_1,...,b_s;q)_n)*[(-1)**n*q**(n*(n-1)/2)]**(1+s-r)*z**n (\|q\| < 1; b_j not of the form q**(-m))
Standard Case r = s + 1: (s+1)_phi_s(a_1,...,a_(s+1);b_1,...,b_s;q,z) = sum_(n=0..inf) (a_1,...,a_(s+1);q)_n/(q,b_1,...,b_s;q)_n*z**n, the q-analogue of (s+1)F_s
Bilateral Basic Hypergeometric Series: r_psi_r(a_1,...,a_r;b_1,...,b_r;q,z) = sum_(n=-inf..inf) (a_1,...,a_r;q)_n/(b_1,...,b_r;q)_n*z**n, with the general-index convention (a;q)_(-n) = 1/(a*q**(-n);q)_n
Convergence of r_phi_s (\|q\| < 1): absolutely convergent for all z if r < s + 1; for \|z\| < 1 if r = s + 1; for z = 0 only (non-terminating) if r > s + 1; the series terminates if some a_i = q**(-m), m = 0,1,2,...
Convergence of the Bilateral Series: r_psi_r converges absolutely for \|b_1*...*b_r/(a_1*...*a_r)\| < \|z\| < 1 (\|q\| < 1)
Classical Limit of r_phi_s: lim_(q->1) r_phi_s(q**(a_1),...,q**(a_r);q**(b_1),...,q**(b_s);q,(q-1)**(1+s-r)*z) = r_F_s(a_1,...,a_r;b_1,...,b_s;z)
Terminating Series Convention: if a_r = q**(-n) then r_phi_s is a finite sum of n + 1 terms and is a rational function of the remaining parameters
Balanced (Saalschutzian) Series: a (s+1)_phi_s series with z = q and b_1*...*b_s = q*a_1*...*a_(s+1) (terminating with a_(s+1) = q**(-n) is the case with closed forms for s = 2)
Well-Poised Series: an (s+1)_phi_s series with q*a_1 = a_2*b_1 = a_3*b_2 = ... = a_(s+1)*b_s (parameter pairing a_1*q = a_j*b_(j-1))
Very-Well-Poised Series: well-poised with a_2 = q*sqrt(a_1), a_3 = -q*sqrt(a_1), b_1 = sqrt(a_1), b_2 = -sqrt(a_1), so the factor (1 - a*q**(2n))/(1 - a) appears in the n-th term
Heine q-Hypergeometric Function: 2phi1(a,b;c;q,z) = sum_(n=0..inf) (a,b;q)_n/((q,c;q)_n)*z**n, \|z\| < 1, \|q\| < 1; limit q -> 1 gives Gauss 2F1
Heine's q-Difference Equation: for Phi(z) = 2phi1(a,b;c;q,z): q*(1 - z)*Phi(z) + (q*(a + b)*z - q - c)*Phi(q*z) + (c - a*b*q*z)*Phi(q**2*z) = 0
Heine Transformation 1: 2phi1(a,b;c;q,z) = (b,a*z;q)_inf/(c,z;q)_inf*2phi1(c/b,z;a*z;q,b), \|z\| < 1, \|b\| < 1
Heine Transformation 2: 2phi1(a,b;c;q,z) = (c/b,b*z;q)_inf/(c,z;q)_inf*2phi1(a*b*z/c,b;b*z;q,c/b), \|z\| < 1, \|c/b\| < 1
Heine Transformation 3 (Euler Type): 2phi1(a,b;c;q,z) = (a*b*z/c;q)_inf/(z;q)_inf*2phi1(c/a,c/b;c;q,a*b*z/c), \|z\| < 1, \|a*b*z/c\| < 1
Jackson Transformation of 2phi1: 2phi1(a,b;c;q,z) = (a*z;q)_inf/(z;q)_inf*2phi2(a,c/b;c,a*z;q,b*z), \|z\| < 1
Thomae-Jackson q-Integral for 2phi1: 2phi1(q**a,q**b;q**c;q,z) = Gamma_q(c)/(Gamma_q(b)*Gamma_q(c-b))*integral(0..1) t**(b-1)*(t*q;q)_inf/(t*q**(c-b);q)_inf*(t*z*q**a;q)_inf/(t*z;q)_inf d_q t, Re c > Re b > 0, \|z\| < 1 (q-Euler integral)
Rogers-Fine Identity: sum_(n=0..inf) (a;q)_n/(b;q)_n*z**n = sum_(n=0..inf) (a;q)_n*(a*z*q/b;q)_n*b**n*z**n*q**(n**2-n)*(1 - a*z*q**(2*n))/((b;q)_n*(z;q)_(n+1)), \|z\| < 1, \|b*z\| < 1 after rearrangement

Summation Theorems for Basic Hypergeometric Series:

q-Binomial Theorem: 1phi0(a;-;q,z) = sum_(n=0..inf) (a;q)_n/(q;q)_n*z**n = (a*z;q)_inf/(z;q)_inf for \|z\| < 1, \|q\| < 1
Euler's q-Exponential Sums: sum_(n=0..inf) z**n/(q;q)_n = 1/(z;q)_inf and sum_(n=0..inf) (-1)**n*q**(n*(n-1)/2)*z**n/(q;q)_n = (z;q)_inf (\|q\| < 1, \|z\| < 1 for the first; all z for the second)
q-Gauss Sum: 2phi1(a,b;c;q,c/(a*b)) = (c/a,c/b;q)_inf/(c,c/(a*b);q)_inf for \|c/(a*b)\| < 1
q-Chu-Vandermonde Sum, First Form: 2phi1(a,q**(-n);c;q,q) = a**n*(c/a;q)_n/(c;q)_n
q-Chu-Vandermonde Sum, Second Form: 2phi1(a,q**(-n);c;q,c*q**n/a) = (c/a;q)_n/(c;q)_n
q-Pfaff-Saalschutz Sum: 3phi2(a,b,q**(-n);c,a*b*q**(1-n)/c;q,q) = (c/a,c/b;q)_n/(c,c/(a*b);q)_n
q-Kummer (Bailey-Daum) Sum: 2phi1(a,b;a*q/b;q,-q/b) = (-q;q)_inf*(a*q,a*q**2/b**2;q**2)_inf/((a*q/b,-q/b;q)_inf), \|q/b\| < 1
1phi1 Sum (Ramanujan-Gauss Type): 1phi1(a;c;q,c/a) = (c/a;q)_inf/(c;q)_inf for \|c/a\| < 1
q-Dixon Sum: 4phi3(a,-q*a**(1/2),b,c;-a**(1/2),a*q/b,a*q/c;q,q*a**(1/2)/(b*c)) = (a*q,q*a**(1/2)/b,q*a**(1/2)/c,a*q/(b*c);q)_inf/(a*q/b,a*q/c,q*a**(1/2),q*a**(1/2)/(b*c);q)_inf, \|q*a**(1/2)/(b*c)\| < 1
q-Dougall 6phi5 Sum (Non-Terminating, Rogers): 6phi5(a,q*a**(1/2),-q*a**(1/2),b,c,d;a**(1/2),-a**(1/2),a*q/b,a*q/c,a*q/d;q,a*q/(b*c*d)) = (a*q,a*q/(b*c),a*q/(b*d),a*q/(c*d);q)_inf/(a*q/b,a*q/c,a*q/d,a*q/(b*c*d);q)_inf, \|a*q/(b*c*d)\| < 1
Jackson 8phi7 Sum (Terminating, Balanced Very-Well-Poised): 8phi7(a,q*a**(1/2),-q*a**(1/2),b,c,d,e,q**(-n);a**(1/2),-a**(1/2),a*q/b,a*q/c,a*q/d,a*q/e,a*q**(n+1);q,q) = (a*q,a*q/(b*c),a*q/(b*d),a*q/(c*d);q)_n/(a*q/b,a*q/c,a*q/d,a*q/(b*c*d);q)_n when a**2*q**(n+1) = b*c*d*e
Watson Transformation (Terminating): 8phi7(a,q*a**(1/2),-q*a**(1/2),b,c,d,e,q**(-n);a**(1/2),-a**(1/2),a*q/b,a*q/c,a*q/d,a*q/e,a*q**(n+1);q,a**2*q**(n+2)/(b*c*d*e)) = (a*q,a*q/(d*e);q)_n/(a*q/d,a*q/e;q)_n*4phi3(a*q/(b*c),d,e,q**(-n);a*q/b,a*q/c,d*e*q**(-n)/a;q,q)
Ramanujan 1psi1 Sum: 1psi1(a;b;q,z) = sum_(n=-inf..inf) (a;q)_n/(b;q)_n*z**n = (q,b/a,a*z,q/(a*z);q)_inf/(b,q/a,z,b/(a*z);q)_inf for \|b/a\| < \|z\| < 1, \|q\| < 1
Classical Limits of the Closed-Form Sums: q-Gauss tends to the Gauss 2F1(1) sum, the q-Dougall 6phi5 sum to the Dougall very-well-poised 5F4(1) sum and Jackson 8phi7 to the Dougall terminating 7F6(1) sum as q -> 1 (with parameters q**a, q**b, ...)

Theta-Type Identities and Product Formulas:

Jacobi Triple Product (Product Side): sum_(n=-inf..inf) q**(n**2)*z**n = (q**2;q**2)_inf*(-q*z;q**2)_inf*(-q/z;q**2)_inf for \|q\| < 1, z != 0
Jacobi Triple Product (Standard Form): sum_(n=-inf..inf) (-1)**n*q**(n*(n-1)/2)*z**n = (q,z,q/z;q)_inf
Euler Pentagonal Number Theorem: (q;q)_inf = sum_(n=-inf..inf) (-1)**n*q**(n*(3*n-1)/2) = 1 - q - q**2 + q**5 + q**7 - q**12 - q**15 + ...
Jacobi's Identity (Cube of the Euler Function): (q;q)_inf**3 = sum_(n=0..inf) (-1)**n*(2*n+1)*q**(n*(n+1)/2)
Gauss Triangular Sum: sum_(n=0..inf) q**(n*(n+1)/2) = (q**2;q**2)_inf/(q;q**2)_inf
Gauss Theta Sum: sum_(n=-inf..inf) q**(n**2) = (q**2;q**2)_inf*(-q;q**2)_inf**2
Quintuple Product Identity: sum_(n=-inf..inf) q**(n*(3*n+1)/2)*(z**(3*n) - z**(-3*n-1)) = (q,q*z,1/z;q)_inf*(q*z**2,q/z**2;q**2)_inf, z != 0
Euler's Partition Identity: (-q;q)_inf = 1/(q;q**2)_inf, so the number of partitions of n into distinct parts equals the number into odd parts
Euler-Durfee Identity: 1/(q;q)_inf = sum_(n=0..inf) q**(n**2)/(q;q)_n**2 (Durfee square decomposition)
Ramanujan Congruences for Partitions: p(5*n+4) = 0 mod 5, p(7*n+5) = 0 mod 7, p(11*n+6) = 0 mod 11 for all n >= 0
Hardy-Ramanujan Asymptotics: p(n) ~ e**(pi*sqrt(2*n/3))/(4*n*sqrt(3)) as n -> inf (ratio 0.956 at n = 100 and 0.978 at n = 399); Rademacher's convergent series is p(n) = (1/(pi*sqrt(2)))*sum_(k=1..inf) A_k(n)*sqrt(k)*d/dn [sinh((pi/k)*sqrt((2/3)*(n - 1/24)))/sqrt(n - 1/24)], whose first term already gives p(100) = 190568944.7 against the exact 190569292
Lambert Series for Divisor Functions: sum_(n=1..inf) q**n/(1 - q**n) = sum_(n=1..inf) d(n)*q**n and sum_(n=1..inf) n*q**n/(1 - q**n) = sum_(n=1..inf) sigma(n)*q**n (\|q\| < 1)
Rogers-Ramanujan Identity 1: sum_(n=0..inf) q**(n**2)/(q;q)_n = 1/(q,q**4;q**5)_inf (partitions with difference at least 2 equal partitions into parts congruent to 1 or 4 mod 5)
Rogers-Ramanujan Identity 2: sum_(n=0..inf) q**(n*(n+1))/(q;q)_n = 1/(q**2,q**3;q**5)_inf (partitions with difference at least 2 and smallest part at least 2 equal partitions into parts congruent to 2 or 3 mod 5)
Rogers-Ramanujan Continued Fraction: R(q) = q**(1/5)/(1 + q/(1 + q**2/(1 + q**3/(1 + ...)))) = q**(1/5)*(q,q**4;q**5)_inf/(q**2,q**3;q**5)_inf for \|q\| < 1
Andrews-Gordon Identity (k = 3, i = 3 Case): sum over n_1,n_2 >= 0 of q**(N_1**2 + N_2**2)/((q;q)_(n_1)*(q;q)_(n_2)) with N_1 = n_1 + n_2, N_2 = n_2 equals prod over n not congruent to 0, +-3 mod 7 of 1/(1 - q**n); the general case has moduli 2*k+1 and residues 0, +-i
Andrews-Gordon Identity (k = 3, i = 1,2 Cases): replacing q**(N_1**2+N_2**2) by q**(N_1**2+N_2**2+N_1+N_2) (i = 1) or q**(N_1**2+N_2**2+N_2) (i = 2) gives the product over n not congruent to 0, +-i mod 7 of 1/(1 - q**n)
Slater's List: L. J. Slater (1952) tabulated 130 Rogers-Ramanujan-type identities obtained from Bailey pairs by Bailey's lemma

Bailey Pairs, Bailey Lemma and Bailey Chains:

Bailey Pair Definition: sequences (alpha_n, beta_n) are a Bailey pair relative to a if beta_n = sum_(r=0..n) alpha_r/((q;q)_(n-r)*(a*q;q)_(n+r)) for all n >= 0
Bailey Pair Inversion: alpha_n = (1 - a*q**(2*n))*sum_(j=0..n) (a*q;q)_(n+j-1)*(-1)**(n-j)*q**((n-j)*(n-j-1)/2)*beta_j/(q;q)_(n-j)
Unit Bailey Pair: alpha_n = (a;q)_n*(1 - a*q**(2*n))*(-1)**n*q**(n*(n-1)/2)/((q;q)_n*(1 - a)), beta_n = delta_(n,0) (a != 1; for a = 1 the alpha_0 = 1, alpha_n = (-1)**n*q**(n*(n-1)/2)*(1 + q**n))
Bailey's Lemma: if (alpha_n,beta_n) is a Bailey pair relative to a then so is alpha'_n = (rho_1,rho_2;q)_n*(a*q/(rho_1*rho_2))**n*alpha_n/(a*q/rho_1,a*q/rho_2;q)_n, beta'_n = sum_(j=0..n) (rho_1,rho_2;q)_j*(a*q/(rho_1*rho_2);q)_(n-j)*(a*q/(rho_1*rho_2))**j*beta_j/((q;q)_(n-j)*(a*q/rho_1,a*q/rho_2;q)_n)
Bailey Lemma Limit Case rho_1,rho_2 -> inf: alpha'_n = a**n*q**(n**2)*alpha_n and beta'_n = sum_(j=0..n) a**j*q**(j**2)*beta_j/(q;q)_(n-j)
Bailey Chain: iterating Bailey's lemma yields a sequence of Bailey pairs (the Bailey chain); letting n -> inf in the limit case gives the identity sum_(n>=0) a**n*q**(n**2)*beta_n = 1/(a*q;q)_inf*sum_(n>=0) a**n*q**(n**2)*alpha_n
Rogers-Ramanujan Identity from the Unit Bailey Pair: with a = 1 and the unit pair after one step, sum_(n>=0) q**(n**2)/(q;q)_n = (1/(q;q)_inf)*sum_(n=-inf..inf) (-1)**n*q**(n*(5*n-1)/2) = 1/(q,q**4;q**5)_inf (Jacobi triple product)

Further q-Series Identities of Euler, Gauss, Lebesgue, Goellnitz-Gordon and Slater Type:

Euler Identity for the Distinct-Part Product: sum_(n=0..inf) q**(n*(n+1)/2)/(q;q)_n = (-q;q)_inf for \|q\| < 1
Gauss Identity of Sum Type: sum_(n=0..inf) q**(n**2)/(q**2;q**2)_n = (-q;q**2)_inf for \|q\| < 1
Euler Identity at x = q: sum_(n=0..inf) q**n/(q;q)_n = 1/(q;q)_inf (the q-exponential sum 1/(x;q)_inf at x = q, so that the right side is the partition generating function)
Lebesgue Identity: sum_(n=0..inf) (a;q)_n*q**(n*(n+1)/2)/(q;q)_n = (a*q;q**2)_inf*(-q;q)_inf for \|q\| < 1
Goellnitz-Gordon Identity 1: sum_(n=0..inf) q**(n**2)*(-q;q**2)_n/(q**2;q**2)_n = 1/(q,q**4,q**7;q**8)_inf
Goellnitz-Gordon Identity 2: sum_(n=0..inf) q**(n**2+2*n)*(-q;q**2)_n/(q**2;q**2)_n = 1/(q**3,q**4,q**5;q**8)_inf
Rogers-Slater Identity (Mod 5 with Even Factor): sum_(n=0..inf) q**(n**2)/(q**4;q**4)_n = 1/((-q**2;q**2)_inf*(q,q**4;q**5)_inf) for \|q\| < 1
Euler Pentagonal Recurrence for Partitions: p(n) = sum_(k>=1) (-1)**(k+1)*(p(n - k*(3*k-1)/2) + p(n - k*(3*k+1)/2)) with p(m) = 0 for m < 0 and p(0) = 1 (the coefficient identity (q;q)_inf*sum p(n)*q**n = 1)
Partitions in a Box: the number of partitions of m into at most k parts each of size at most n - k is the coefficient of q**m in [n,k]_q (k*(n-k) is the maximal size)
Euler's Theorem on Distinct and Odd Parts: the number of partitions of n into distinct parts equals the number of partitions of n into odd parts, because (-q;q)_inf = prod_(n>=1) (1 + q**n) = prod_(n>=1) (1 - q**(2*n))/(1 - q**n) = 1/(q;q**2)_inf

Named Values and Partition Counts:

| quantity | value |
|---|---|
| **Special values of Euler and theta functions** | |
| (q;q)_inf at q = e**(-2*pi) | e**(pi/12)*Gamma(1/4)/(2*pi**(3/4)) = 0.99812907... (from the Dedekind eta value eta(i) = Gamma(1/4)/(2*pi**(3/4)) with eta(tau) = q**(1/24)*(q;q)_inf) |
| theta_3 = sum_(n in Z) q**(n**2) at q = e**(-pi) | pi**(1/4)/Gamma(3/4) = 1.0864348... |
| theta_3 at q = e**(-2*pi) | sqrt(2 + sqrt(2))/2*pi**(1/4)/Gamma(3/4) = 1.00373488..., a fixed algebraic multiple of the value at q = e**(-pi) |
| Rogers-Ramanujan fraction R(e**(-2*pi)) | sqrt((5 + sqrt(5))/2) - (sqrt(5) + 1)/2 = 0.2840790438... (Ramanujan) |
| (q;q)_inf at q = 1/2 | 0.288788095086602... |
| **Partition numbers p(n) (exact)** | |
| p(10), p(20), p(30) | 42, 627, 5604 |
| p(40), p(50) | 37338, 204226 |
| p(100) | 190569292 |
| p(200) | 3972999029388 |

Jacobi Theta Functions, Dedekind Eta and Arithmetic Applications of q-Products:

Theta Functions as q-Products (Nome q): theta_3(q) = sum_(n in Z) q**(n**2) = (q**2;q**2)_inf*(-q;q**2)_inf**2, theta_4(q) = sum_(n in Z) (-1)**n*q**(n**2) = (q**2;q**2)_inf*(q;q**2)_inf**2, theta_2(q) = sum_(n in Z) q**((n+1/2)**2) = 2*q**(1/4)*(q**2;q**2)_inf*(-q**2;q**2)_inf**2, \|q\| < 1
Jacobi Quartic Identity: theta_3(q)**4 = theta_2(q)**4 + theta_4(q)**4
Landen-Type Theta Relations: theta_3(q)*theta_4(q) = theta_4(q**2)**2, theta_3(q)**2 + theta_4(q)**2 = 2*theta_3(q**2)**2 and theta_3(q)**2 - theta_4(q)**2 = 2*theta_2(q**2)**2
Dedekind Eta Function: eta(tau) = q**(1/24)*(q;q)_inf with q = e**(2*pi*i*tau), Im tau > 0; eta(tau + 1) = e**(pi*i/12)*eta(tau)
Eta Modular Inversion: eta(-1/tau) = sqrt(-i*tau)*eta(tau) (checked numerically at tau = 1.3*i), with eta(i) = Gamma(1/4)/(2*pi**(3/4))
Ramanujan Tau Function: Delta(tau) = q*(q;q)_inf**24 = sum_(n>=1) tau(n)*q**n with tau(1..8) = 1, -24, 252, -1472, 4830, -6048, -16744, 84480
Jacobi Two-Square Theorem: the number of representations of n as a sum of two squares of integers (order and sign counted) is r_2(n) = 4*sum_(d\|n) chi_4(d), where chi_4 is the nontrivial character mod 4, from the coefficients of theta_3(q)**2
Jacobi Four-Square Theorem: r_4(n) = 8*sum_(d\|n, 4 not dividing d) d, from the coefficients of theta_3(q)**4
Partition Recurrence through the Divisor Sum: n*p(n) = sum_(k=1..n) sigma(k)*p(n - k) (logarithmic derivative of 1/(q;q)_inf, with sigma(k) the sum of divisors of k)

==================== Q-DIFFERENCE EQUATIONS, Q-ORTHOGONAL POLYNOMIALS AND Q-SPECIAL FUNCTIONS ====================

Linear q-Difference Equations: Structure and Solutions:

Linear q-Difference Equation: sum_(k=0..n) a_k(x)*y(q**k*x) = b(x) with a_0, a_n not identically zero; the homogeneous solutions form a vector space over the field of q-periodic functions p(q*x) = p(x)
Dimension of the Solution Space: for q not of modulus 1 and meromorphic coefficients the homogeneous equation of order n has an n-dimensional solution space over the field of q-periodic (q-elliptic) meromorphic functions on the punctured plane (Birkhoff, Adams)
q-Casoratian: W(x) = det[y_j(q**i*x)]_(i,j=0..n-1); for y(q**2*x) + a_1(x)*y(q*x) + a_0(x)*y(x) = 0 one has W(q*x) = a_0(x)*W(x), so the solutions are independent over the q-periodic functions iff W is not identically zero
Constant-Coefficient q-Difference Equation: sum_(k=0..n) c_k*y(q**k*x) = 0 has the solutions x**s whenever sum_(k=0..n) c_k*w**k = 0 with w = q**s, i.e. s = ln(w)/ln(q); the general solution is sum_j p_j(x)*x**(s_j) with q-periodic p_j for distinct roots w_j
First-Order Homogeneous q-Difference Equation: y(q*x) = a*y(x) has solutions x**(ln a/ln q)*p(x) with p q-periodic
First-Order Equation with Linear Factor: y(q*x) = (1 - a*x)*y(x) is solved by y = 1/(a*x;q)_inf and y(q*x) = y(x)/(1 - a*x) by y = (a*x;q)_inf (0 < \|q\| < 1)
General First-Order Product Equation: y(q*x) = prod_i (1 - a_i*x)/prod_j (1 - b_j*x)*y(x) is solved by y = (b_1*x,...,b_m*x;q)_inf/(a_1*x,...,a_n*x;q)_inf for 0 < \|q\| < 1
Jacobi Theta Equation: theta(x;q) = (x,q/x;q)_inf = (q;q)_inf**(-1)*sum_(n=-inf..inf) (-1)**n*q**(n*(n-1)/2)*x**n satisfies theta(q*x;q) = -theta(x;q)/x; every solution of y(q*x) = -y(x)/x is p(x)*theta(x;q) with q-periodic p
First-Order Inhomogeneous Equation, Power Right-Hand Side: y(q*x) - y(x) = x**m has the particular solution x**m/(q**m - 1) for m != 0, and y(q*x) - y(x) = 1 has the particular solution ln(x)/ln(q)
q-Exponential Equation: D_q y = a*y has the solution y = e_q(a*x) (\|a*x\| < 1/(1 - q)); the general solution is e_q(a*x)*p(x) with p q-periodic
q-Harmonic Oscillator: D_q**2 y + omega**2*y = 0 has the solutions cos_q(omega*x) and sin_q(omega*x); D_q**2 y = omega**2*y has cosh_q(omega*x) and sinh_q(omega*x) (equivalently e_q(+-omega*x))
Formal Power-Series Solutions near x = 0: for sum_k a_k(x)*y(q**k*x) = 0 with a_k analytic and a_k(0) constants, y = x**s*sum_(m>=0) c_m*x**m is a formal solution when sum_k a_k(0)*q**(k*s) = 0 (indicial equation in w = q**s); the coefficients are fixed recursively unless two exponents differ by an element of the lattice q**Z (resonance)
Adams' Theorem (regular singular case, 0 < \|q\| < 1): if the exponents are non-resonant then the formal solutions x**s*sum_m c_m*x**m converge in a disc, giving n convergent independent solutions at x = 0 (Adams 1929; Birkhoff 1913)
Newton Polygon of a q-Difference Equation: the slopes of the Newton polygon of the valuations v(a_k) at x = 0 give the slopes of the formal solutions (Birkhoff-Guenther, Ramis); for nonzero slopes the formal series solutions are in general divergent of q-Gevrey type
q-Gevrey Divergence: a divergent formal solution of an analytic q-difference equation has coefficients growing like q**(-m**2/(2*k)) (q-Gevrey order 1/k for slope k), and is summed by the q-Borel-Laplace method of Ramis-Zhang
Heine's q-Hypergeometric Equation: Phi(z) = 2phi1(a,b;c;q,z) satisfies q*(1 - z)*Phi(z) + (q*(a+b)*z - q - c)*Phi(q*z) + (c - a*b*q*z)*Phi(q**2*z) = 0 and so does z**(1-gamma)*2phi1(a*q/c,b*q/c;q**2/c;q,z) with c = q**gamma (second solution at z = 0)
Birkhoff Connection Matrix: the matrix relating the fundamental systems at x = 0 and x = inf of a regular q-difference equation has entries that are ratios of Jacobi theta functions theta(x;q) (q-periodic coefficients), by Birkhoff (1913) and Birkhoff-Guenther (1941)
q-Euler-Cauchy Equation: x**2*D_q**2 y + a*x*D_q y + b*y = 0 has the solutions x**s with [s]_q*[s-1]_q + a*[s]_q + b = 0 (from D_q x**s = [s]_q*x**(s-1) and D_q**2 x**s = [s]_q*[s-1]_q*x**(s-2))

Askey Scheme and q-Orthogonal Polynomials:

Askey Scheme, Hypergeometric Top Level: Wilson and Racah polynomials (4F3) are at the top; below them 3F2 (continuous dual Hahn, continuous Hahn, Hahn, dual Hahn), 2F1 (Meixner-Pollaczek, Jacobi, pseudo Jacobi, Meixner, Krawtchouk), 2F0/1F1 (Laguerre, Bessel, Charlier) and Hermite at the bottom, connected by limit relations
Askey Scheme, Basic Hypergeometric Level: Askey-Wilson and q-Racah (4phi3) at the top; 3phi2 (continuous dual q-Hahn, continuous q-Hahn, big q-Jacobi, q-Hahn, dual q-Hahn), 2phi1 (Al-Salam-Chihara, q-Meixner-Pollaczek, continuous q-Jacobi, big q-Laguerre, little q-Jacobi, q-Meixner, quantum q-Krawtchouk, q-Krawtchouk, affine q-Krawtchouk, dual q-Krawtchouk), 2phi0/1phi1 (continuous big q-Hermite, continuous q-Laguerre, little q-Laguerre, q-Laguerre, q-Bessel, q-Charlier, Al-Salam-Carlitz I and II) and 1phi0 (continuous q-Hermite, Stieltjes-Wigert, discrete q-Hermite I and II) at the bottom
Completeness of the Askey Scheme: no further family of the form p_n(x) = 4F3-type (q + 1)F_q(-n, n + mu, a_1(x),...,a_(q-1)(x); b_1,...,b_q; 1) with q > 3 and degree-one a_i(x) of this additive structure exists (Cheikh-Lamiri-Ouni)
Continuous q-Hermite Polynomials: H_n(x\|q) with x = cos(theta) defined by 2*x*H_n = H_(n+1) + (1 - q**n)*H_(n-1), H_0 = 1, H_1 = 2*x
Continuous q-Hermite Explicit Form: H_n(cos(theta)\|q) = sum_(k=0..n) [n,k]_q*e**(i*(n-2*k)*theta)
Continuous q-Hermite Orthogonality: integral(0..pi) H_m(cos theta\|q)*H_n(cos theta\|q)*\|(e**(2*i*theta);q)_inf\|**2 d theta = 2*pi*(q;q)_n/(q;q)_inf*delta_(m,n), 0 < q < 1
Continuous q-Hermite Generating Function: sum_(n=0..inf) H_n(cos theta\|q)*t**n/(q;q)_n = 1/(t*e**(i*theta),t*e**(-i*theta);q)_inf for \|t\| < 1
Continuous q-Hermite Limits: H_n(x\|0) = U_n(x) the Chebyshev polynomial of the second kind, and lim_(q->1) (2/(1 - q))**(n/2)*H_n(x*sqrt((1-q)/2)\|q) = H_n(x) (physicists' Hermite polynomial)
Rogers-Szego Link: H_n(cos theta\|q) = e**(i*n*theta)*h_n(e**(-2*i*theta)\|q) where h_n(x\|q) = sum_(k=0..n) [n,k]_q*x**k are the Rogers-Szego polynomials
Little q-Jacobi Polynomials: p_n(x;a,b\|q) = 2phi1(q**(-n),a*b*q**(n+1);a*q;q,q*x), degree n in x
Little q-Jacobi Orthogonality: sum_(k=0..inf) (b*q;q)_k/(q;q)_k*(a*q)**k*p_m(q**k;a,b\|q)*p_n(q**k;a,b\|q) = (a*b*q**2;q)_inf/(a*q;q)_inf*(1 - a*b*q)*(a*q)**n/(1 - a*b*q**(2*n+1))*(q,b*q;q)_n/(a*q,a*b*q;q)_n*delta_(m,n) for 0 < a*q < 1, b*q < 1
q-Hahn Polynomials: Q_n(x;a,b,N\|q) = 3phi2(q**(-n),a*b*q**(n+1),x;a*q,q**(-N);q,q), n = 0,1,...,N, polynomial of degree n in the lattice variable q**(-x)
q-Hahn Orthogonality (Weight): sum_(x=0..N) (a*q,q**(-N);q)_x/(q,q**(-N)/b;q)_x*(a*b*q)**(-x)*Q_m(q**(-x))*Q_n(q**(-x)) = 0 for m != n
Askey-Wilson Polynomials: p_n(x;a,b,c,d\|q) = a**(-n)*(a*b,a*c,a*d;q)_n*4phi3(q**(-n),a*b*c*d*q**(n-1),a*e**(i*theta),a*e**(-i*theta);a*b,a*c,a*d;q,q), x = cos(theta), degree n in x, symmetric in a, b, c, d
Askey-Wilson Integral: (1/(2*pi))*integral(0..pi) (e**(2*i*theta),e**(-2*i*theta);q)_inf/prod_(s in {a,b,c,d}) (s*e**(i*theta),s*e**(-i*theta);q)_inf d theta = (a*b*c*d;q)_inf/(q,a*b,a*c,a*d,b*c,b*d,c*d;q)_inf, \|a\|,\|b\|,\|c\|,\|d\| < 1, 0 < q < 1
Askey-Wilson Orthogonality: the p_n are orthogonal on [-1,1] with respect to the weight function equal to the integrand of the Askey-Wilson integral, and the squared norms are ratios of q-Pochhammer products (Askey-Wilson 1985)
Askey-Wilson Limit Cases: letting d = 0, then c = 0 etc. gives continuous dual q-Hahn, Al-Salam-Chihara, continuous big q-Hermite and continuous q-Hermite (q-analogues of continuous dual Hahn, Meixner-Pollaczek, Hermite)
Stieltjes-Wigert Polynomials: S_n(x;q) = (1/(q;q)_n)*1phi1(q**(-n);0;q,-q**(n+1)*x), whose moment problem is indeterminate (Stieltjes 1894, Wigert 1923): the log-normal weight is one of infinitely many orthogonality measures
q-Orthogonal Polynomials Favard Property: every family satisfying a three-term recurrence x*p_n = A_n*p_(n+1) + B_n*p_n + C_n*p_(n-1) with A_(n-1)*C_n > 0 is orthogonal with respect to a positive measure (Favard theorem; the same for q-families)
q-Bernstein Polynomials (Phillips): B_(n,q)(f;x) = sum_(k=0..n) f([k]_q/[n]_q)*[n,k]_q*x**k*prod_(s=0..n-k-1) (1 - q**s*x); reproduces constants and linear functions, B_(n,q)(f;0) = f(0), B_(n,q)(f;1) = f(1), positive for 0 < q <= 1
q-Bernstein Limit Operator (fixed q): for 0 < q < 1, lim_(n->inf) B_(n,q)(f;x) = (x;q)_inf*sum_(k=0..inf) f(1 - q**k)*x**k/(q;q)_k (Il'inskii-Ostrovska), which differs from f unless f is affine, e.g. f(t) = t**2 gives 0.195 against 0.09 at q = 1/2, x = 0.3
q-Bernstein Convergence for q_n -> 1: if 0 < q_n < 1 and q_n -> 1 then B_(n,q_n)(f) -> f uniformly on [0,1] for every continuous f (Phillips, via Bohman-Korovkin with f = 1, t, t**2)
Hahn-Exton q-Bessel Function: J_nu^((3))(x;q) = (q**(nu+1);q)_inf/(q;q)_inf*x**nu*1phi1(0;q**(nu+1);q,q*x**2) and lim_(q->1) J_nu^((3))((1 - q)*x;q) = J_nu(2*x)

Further q-Orthogonal Families, Linearisation and Explicit Polynomials:

Al-Salam-Chihara Polynomials: Q_n(x;a,b\|q) = a**(-n)*(a*b;q)_n*3phi2(q**(-n),a*e**(i*theta),a*e**(-i*theta);a*b,0;q,q), x = cos(theta), with 2*x*Q_n = Q_(n+1) + (a + b)*q**n*Q_n + (1 - q**n)*(1 - a*b*q**(n-1))*Q_(n-1)
Al-Salam-Chihara Orthogonality: the Q_n(x;a,b\|q) are orthogonal on [-1,1] (theta in [0,pi]) with the weight (e**(2*i*theta),e**(-2*i*theta);q)_inf/(a*e**(i*theta),a*e**(-i*theta),b*e**(i*theta),b*e**(-i*theta);q)_inf for \|a\|, \|b\| < 1, 0 < q < 1
Little q-Laguerre Polynomials: p_n(x;a\|q) = 2phi1(q**(-n),0;a*q;q,q*x) (the b = 0 case of little q-Jacobi), orthogonal by sum_(k>=0) (a*q)**k/(q;q)_k*p_m(q**k)*p_n(q**k) = (a*q)**n*(q;q)_n/((a*q;q)_n*(a*q;q)_inf)*delta_(m,n), 0 < a*q < 1
Little q-Jacobi First Polynomials: p_0 = 1 and p_1(x;a,b\|q) = 1 - (1 - a*b*q**2)*x/(1 - a*q)
Big q-Jacobi Polynomials: P_n(x;a,b,c;q) = 3phi2(q**(-n),a*b*q**(n+1),x;a*q,c*q;q,q), degree n in x
Big q-Jacobi Orthogonality: integral(c*q..a*q) (x/a,x/c;q)_inf/(x,b*x/c;q)_inf*P_m(x)*P_n(x) d_q x = 0 for m != n (Jackson integral over the points a*q**(k+1) and c*q**(k+1)), with 0 < a*q < 1, 0 <= b*q < 1, c < 0
Big q-Jacobi Norm (n = 0, q-Beta Integral): integral(c*q..a*q) (x/a,x/c;q)_inf/(x,b*x/c;q)_inf d_q x = a*q*(1-q)*(q,c/a,a*q/c,a*b*q**2;q)_inf/((a*q,b*q,c*q,a*b*q/c;q)_inf)
Rogers Linearisation Formula for Continuous q-Hermite: H_m(x\|q)*H_n(x\|q) = sum_(k=0..min(m,n)) (q;q)_m*(q;q)_n/((q;q)_k*(q;q)_(m-k)*(q;q)_(n-k))*H_(m+n-2*k)(x\|q), with positive coefficients for 0 < q < 1

| function | explicit form (x = cos(theta)) |
|---|---|
| **Continuous q-Hermite polynomials H_n(x\|q) in powers of x (recurrence 2*x*H_n = H_(n+1) + (1 - q**n)*H_(n-1))** | |
| H_0(x\|q) | 1 |
| H_1(x\|q) | 2*x |
| H_2(x\|q) | 4*x**2 + (-1 + q) |
| H_3(x\|q) | 8*x**3 + (-4 + 2*q + 2*q**2)*x |
| H_4(x\|q) | 16*x**4 + (-12 + 4*q + 4*q**2 + 4*q**3)*x**2 + (1 - q - q**3 + q**4) |
| H_5(x\|q) | 32*x**5 + (-32 + 8*q + 8*q**2 + 8*q**3 + 8*q**4)*x**3 + (6 - 4*q - 2*q**2 - 2*q**3 - 2*q**4 + 2*q**5 + 2*q**6)*x |
| H_6(x\|q) | 64*x**6 + (-80 + 16*q + 16*q**2 + 16*q**3 + 16*q**4 + 16*q**5)*x**4 + (24 - 12*q - 8*q**2 - 8*q**3 - 4*q**4 - 8*q**5 + 8*q**6 + 4*q**7 + 4*q**8)*x**2 + (-1 + q + q**3 - q**4 + q**5 - q**6 - q**8 + q**9) |
| H_7(x\|q) | 128*x**7 + (-192 + 32*q + 32*q**2 + 32*q**3 + 32*q**4 + 32*q**5 + 32*q**6)*x**5 + (80 - 32*q - 24*q**2 - 24*q**3 - 16*q**4 - 16*q**5 - 16*q**6 + 16*q**7 + 16*q**8 + 8*q**9 + 8*q**10)*x**3 + (-8 + 6*q + 2*q**2 + 4*q**3 + 2*q**6 - 4*q**7 - 4*q**8 - 2*q**10 + 2*q**11 + 2*q**12)*x |

Three-Term Recurrences of Hahn-Type and q-Hahn-Type Families:

Hahn Polynomial Three-Term Recurrence: -x*Q_n(x) = A_n*Q_(n+1)(x) - (A_n + C_n)*Q_n(x) + C_n*Q_(n-1)(x) with Q_n = Q_n(x;alpha,beta,N), A_n = (n+alpha+beta+1)*(n+alpha+1)*(N-n)/((2*n+alpha+beta+1)*(2*n+alpha+beta+2)) and C_n = n*(n+alpha+beta+N+1)*(n+beta)/((2*n+alpha+beta)*(2*n+alpha+beta+1)) (checked exactly in rational arithmetic)
Little q-Jacobi Three-Term Recurrence: -x*p_n(x) = A_n*p_(n+1)(x) - (A_n + C_n)*p_n(x) + C_n*p_(n-1)(x) with p_n = p_n(x;a,b\|q), A_n = q**n*(1 - a*q**(n+1))*(1 - a*b*q**(n+1))/((1 - a*b*q**(2*n+1))*(1 - a*b*q**(2*n+2))) and C_n = a*q**n*(1 - q**n)*(1 - b*q**n)/((1 - a*b*q**(2*n))*(1 - a*b*q**(2*n+1))) (checked numerically for the normalisation 2phi1(q**(-n),a*b*q**(n+1);a*q;q,q*x))
Symmetry of the Askey-Wilson Polynomials: p_n(x;a,b,c,d\|q) is invariant under every permutation of (a,b,c,d) although the 4phi3 form is not manifestly symmetric (checked for n = 1,2,3 over all 24 permutations)
Continuous q-Hermite at x = 1: H_n(1\|q) = sum_(k=0..n) [n,k]_q = G_n(q), the Galois number (the number of subspaces of F_q**n at prime-power q), by the explicit form at theta = 0
Continuous q-Hermite at x = 0: H_(2*m)(0\|q) = (-1)**m*(q;q**2)_m and H_(2*m+1)(0\|q) = 0 (the Gauss alternating q-binomial sum at theta = pi/2)

==================== HAHN DIFFERENCE CALCULUS, JACKSON-HAHN INTEGRAL AND DISCRETE HAHN POLYNOMIALS ====================

Hahn Difference Operator and Its Calculus:

Hahn Difference Operator: D_(q,omega) f(x) = (f(q*x + omega) - f(x))/((q - 1)*x + omega) for x != omega_0 = omega/(1 - q), q != 1 (0 < q < 1, omega > 0 in the standard setting), with D_(q,omega) f(omega_0) = f'(omega_0) if f is differentiable there
Hahn Shift Map: theta(x) = q*x + omega has the fixed point omega_0 = omega/(1 - q) and satisfies theta**k(x) = q**k*x + omega*[k]_q and theta**k(x) - omega_0 = q**k*(x - omega_0), k = 0,1,2,...
Limit Cases of the Hahn Operator: D_(q,0) = D_q (Jackson), D_(q,omega) -> (f(x + omega) - f(x))/omega as q -> 1 (forward difference quotient), and both tend to f' as q -> 1 with omega -> 0
Hahn-Jackson Conjugacy: with g(u) = f(u + omega_0) one has D_(q,omega) f(x) = (D_q g)(x - omega_0); so the Hahn calculus is Jackson's q-calculus written in the translated variable u = x - omega_0 (for q != 1)
Hahn Product Rule: D_(q,omega)(f*g)(x) = f(theta(x))*D_(q,omega) g(x) + g(x)*D_(q,omega) f(x) = f(x)*D_(q,omega) g(x) + g(theta(x))*D_(q,omega) f(x)
Hahn Quotient Rule: D_(q,omega)(f/g)(x) = (g(x)*D_(q,omega) f(x) - f(x)*D_(q,omega) g(x))/(g(x)*g(theta(x))) when g(x)*g(theta(x)) != 0
Hahn Power Function: (x - a)_(q,omega)**n = prod_(j=0..n-1) (x - theta**j(a)), n = 0,1,2,..., a q,omega-analogue of (x - a)**n with D_(q,omega) (x - a)_(q,omega)**n = [n]_q*(x - a)_(q,omega)**(n-1)
Hahn-Taylor Formula: f(x) = sum_(k=0..n-1) (D_(q,omega)**k f)(a)*(x - a)_(q,omega)**k/[k]_q! + remainder, exact (finite) for polynomials f of degree < n (transport of the q-Taylor formula by the conjugacy)
Hahn Integral from omega_0: integral(omega_0..x) f(t) d_(q,omega) t = ((1 - q)*x - omega)*sum_(k=0..inf) q**k*f(theta**k(x)) for 0 < q < 1, the series converging because theta**k(x) -> omega_0
Hahn Integral on [a,b]: integral(a..b) f(t) d_(q,omega) t = integral(omega_0..b) f d_(q,omega) t - integral(omega_0..a) f d_(q,omega) t
Hahn Fundamental Theorem: D_(q,omega) integral(omega_0..x) f(t) d_(q,omega) t = f(x) and integral(a..b) D_(q,omega) F(t) d_(q,omega) t = F(b) - F(a) for f continuous at omega_0
Hahn Integral as Translated Jackson Integral: integral(omega_0..x) f(t) d_(q,omega) t = integral(0..x-omega_0) f(u + omega_0) d_q u (so convergence follows from the Jackson convergence theorem)
Hahn Exponential: the solution of D_(q,omega) y = a*y with y(omega_0) = 1 is y(x) = e_q(a*(x - omega_0)) (the q-exponential in the translated variable); for q -> 1 it becomes (1 + a*omega)**((x-x_0)/omega)
Hahn Operator in Nevanlinna Theory: D_(q,c) g(z) = (g(q*z + c) - g(z))/((q - 1)*z + c) is the operator for which the logarithmic derivative lemma and a second fundamental theorem hold for meromorphic functions of zero order (Hahn-difference Nevanlinna theory, 2025)

Discrete Hahn and Related Polynomials:

Hahn Polynomials: Q_n(x;alpha,beta,N) = 3F2(-n,n+alpha+beta+1,-x;alpha+1,-N;1), n = 0,1,...,N (alpha, beta > -1 or alpha, beta < -N), a polynomial of degree n in x (Chebyshev 1907, rediscovered by Hahn 1949)
Hahn Orthogonality: sum_(x=0..N) binomial(alpha+x,x)*binomial(beta+N-x,N-x)*Q_m(x)*Q_n(x) = (-1)**n*(n+alpha+beta+1)_(N+1)*(beta+1)_n*n!/((2*n+alpha+beta+1)*(alpha+1)_n*(-N)_n*N!)*delta_(m,n), with Pochhammer symbols (a)_k = a*(a+1)*...*(a+k-1)
Hahn First Polynomial: Q_1(x;alpha,beta,N) = 1 - (alpha + beta + 2)*x/((alpha + 1)*N)
Hahn Difference Equation: n*(n+alpha+beta+1)*y(x) = B(x)*y(x+1) - (B(x) + D(x))*y(x) + D(x)*y(x-1) for y = Q_n(x;alpha,beta,N), with B(x) = (x + alpha + 1)*(x - N) and D(x) = x*(x - beta - N - 1)
Discrete Chebyshev (Gram) Polynomials: for alpha = beta = 0 the Hahn polynomials are orthogonal with respect to the uniform weight on {0,...,N} (discrete Chebyshev polynomials up to normalisation)
Hahn to Jacobi Limit: lim_(N->inf) Q_n(N*x;alpha,beta,N) = 2F1(-n,n+alpha+beta+1;alpha+1;x), the Jacobi polynomial normalised to 1 at x = 0
Hahn to Krawtchouk Limit: lim_(t->inf) Q_n(x;p*t,(1-p)*t,N) = 2F1(-n,-x;-N;1/p) = K_n(x;p,N) (Krawtchouk polynomial), 0 < p < 1
Dual Hahn Polynomials: R_n(lambda(x);gamma,delta,N) = 3F2(-n,-x,x+gamma+delta+1;gamma+1,-N;1) with lambda(x) = x*(x + gamma + delta + 1), orthogonal on the quadratic lattice lambda(x), x = 0,...,N
q-Hahn to Hahn Limit: lim_(q->1) Q_n(q**(-x);q**alpha,q**beta,N\|q) = Q_n(x;alpha,beta,N) for n, x, N integers (q-Hahn polynomials with a = q**alpha, b = q**beta)

Discrete Hahn Polynomial Tables and Quantum (h-) Calculus:

| Hahn data | exact values |
|---|---|
| **Hahn polynomials Q_n(x;alpha,beta,N) with alpha = 0, beta = 0, N = 4: values at x = 0..4** | |
| Q_0(x), x = 0..4 | 1, 1, 1, 1, 1 |
| Q_1(x), x = 0..4 | 1, 1/2, 0, -1/2, -1 |
| Q_2(x), x = 0..4 | 1, -1/2, -1, -1/2, 1 |
| Q_3(x), x = 0..4 | 1, -2, 0, 2, -1 |
| Q_4(x), x = 0..4 | 1, -4, 6, -4, 1 |
| weight binomial(alpha+x,x)*binomial(beta+N-x,N-x), x = 0..4 | 1, 1, 1, 1, 1 |
| **Hahn polynomials Q_n(x;alpha,beta,N) with alpha = 1, beta = 1, N = 3: values at x = 0..3** | |
| Q_0(x), x = 0..3 | 1, 1, 1, 1 |
| Q_1(x), x = 0..3 | 1, 1/3, -1/3, -1 |
| Q_2(x), x = 0..3 | 1, -2/3, -2/3, 1 |
| Q_3(x), x = 0..3 | 1, -2, 2, -1 |
| weight binomial(alpha+x,x)*binomial(beta+N-x,N-x), x = 0..3 | 4, 6, 6, 4 |
| **Hahn polynomials Q_n(x;alpha,beta,N) with alpha = 1/2, beta = 3/2, N = 4: values at x = 0..4** | |
| Q_0(x), x = 0..4 | 1, 1, 1, 1, 1 |
| Q_1(x), x = 0..4 | 1, 1/3, -1/3, -1, -5/3 |
| Q_2(x), x = 0..4 | 1, -2/3, -1, 0, 7/3 |
| Q_3(x), x = 0..4 | 1, -2, 3/5, 12/5, -3 |
| Q_4(x), x = 0..4 | 1, -11/3, 33/5, -33/5, 11/3 |
| weight binomial(alpha+x,x)*binomial(beta+N-x,N-x), x = 0..4 | 1155/128, 315/32, 525/64, 175/32, 315/128 |

Quantum h-Calculus (Kac-Cheung):

h-Differential and h-Derivative: d_h f(x) = f(x + h) - f(x), d_h x = h, D_h f(x) = (f(x + h) - f(x))/h, D_h f -> f' as h -> 0
h-Derivative of Monomials: D_h x**n = (1/h)*sum_(k=1..n) binomial(n,k)*x**(n-k)*h**k; the h-falling power x_(h)**(n) = x*(x - h)*...*(x - (n-1)*h) has D_h x_(h)**(n) = n*x_(h)**(n-1)
h-Integral: integral(a..b) f(x) d_h x = h*sum_(j=0..(b-a)/h-1) f(a + j*h) when b - a is a multiple of h, a Riemann sum with step h that tends to the Riemann integral as h -> 0
h-Fundamental Theorem: if D_h F = f then integral(a..b) f d_h x = F(b) - F(a) (the telescoping sum)
h-Integration by Parts: integral(a..b) f(x)*D_h g(x) d_h x = [f*g]_a^b - integral(a..b) D_h f(x)*g(x + h) d_h x
Quantum Calculus as Calculus without Limits: both D_q and D_h reduce f to a ratio of finite differences d f/d x, and the classical limits q -> 1, h -> 0 recover f'(x); Hahn's operator contains both (D_(q,omega) with omega = 0 or q = 1)

==================== TIME-SCALE CALCULUS: JUMP OPERATORS, DELTA AND NABLA DERIVATIVES AND INTEGRALS ====================

Time Scales, Jump Operators and Classification of Points:

Time Scale: a time scale (measure chain) T is a nonempty closed subset of the real line, with the relative topology and order of R (Hilger 1988)
Forward Jump Operator: sigma(t) = inf{s in T : s > t}, with sigma(max T) = max T
Backward Jump Operator: rho(t) = sup{s in T : s < t}, with rho(min T) = min T
Graininess Functions: mu(t) = sigma(t) - t >= 0 (forward graininess) and nu(t) = t - rho(t) >= 0 (backward graininess)
Classification of Points: t is right-scattered if sigma(t) > t, right-dense if sigma(t) = t, left-scattered if rho(t) < t, left-dense if rho(t) = t, isolated if both scattered, dense if both dense
Derived Set T**kappa: T**kappa = T minus a left-scattered maximum (if T has one) and T_kappa = T minus a right-scattered minimum; the delta derivative lives on T**kappa
Composition with the Jump: f**sigma(t) = f(sigma(t)) and f**rho(t) = f(rho(t))
Discrete Time Scale Reading: if every point is isolated and T = {t_k}_(k in Z) with t_k < t_(k+1), then sigma(t_k) = t_(k+1), rho(t_k) = t_(k-1), mu(t_k) = t_(k+1) - t_k
Rd-Continuity: f is rd-continuous if it is continuous at right-dense points and has finite left-sided limits at left-dense points; every continuous function is rd-continuous and every rd-continuous function has an antiderivative
Ld-Continuity: f is ld-continuous if it is continuous at left-dense points and has finite right-sided limits at right-dense points; ld-continuous functions have nabla antiderivatives
Regressive Functions: p is regressive if 1 + mu(t)*p(t) != 0 for all t in T**kappa and positively regressive if 1 + mu(t)*p(t) > 0; the sets are denoted R and R**+
Hilger Delta Function: delta_a^H(t) = 1/mu(a) for t = a and 0 for t != a (a right-scattered); it unifies the Dirac delta (mu = 0 limit) and the Kronecker delta (mu = 1)
Natural Measure of a Time Scale: mu_Delta(A) = lambda(rho**(-1)(A)) with lambda Lebesgue measure and rho the backward shift on R; the delta integral is the Lebesgue-Stieltjes integral integral(over [r,s)) f d mu_Delta and the delta derivative is the Radon-Nikodym derivative df/d mu_Delta

Standard Time Scales (jump operators, graininess, derivative and integral):

| time scale T | sigma(t), mu(t) and the delta derivative / integral |
|---|---|
| **Continuous and uniformly discrete scales** | |
| R | sigma(t) = t, mu = 0; f^Delta = f'; integral(a..b) f Delta t = integral(a..b) f(t) dt |
| Z | sigma(t) = t + 1, mu = 1; f^Delta = f(t+1) - f(t) (forward difference); integral(a..b) f Delta t = sum_(t=a..b-1) f(t) |
| h*Z (h > 0) | sigma(t) = t + h, mu = h; f^Delta = (f(t+h) - f(t))/h; integral(a..b) f Delta t = h*sum_(k=0..(b-a)/h-1) f(a + k*h) |
| **Geometric and polynomial scales** | |
| q**N_0 = {1,q,q**2,...} (q > 1) | sigma(t) = q*t, mu(t) = (q - 1)*t, rho(t) = t/q; f^Delta = D_q f (Jackson q-derivative); integral(a..b) f Delta t = sum_(t in [a,b)) (q - 1)*t*f(t), the Jackson q-integral |
| closure of q**Z union {0} (0 < q < 1) | sigma(t) = t/q, mu(t) = (1/q - 1)*t; the delta derivative is the Jackson derivative in the base 1/q: f^Delta(t) = (f(t/q) - f(t))/((1/q - 1)*t) |
| N_0**2 = {0,1,4,9,...} | sigma(t) = (sqrt(t) + 1)**2, mu(t) = 2*sqrt(t) + 1, rho(t) = (sqrt(t) - 1)**2 |
| {sqrt(n)} (n in N_0) | sigma(t) = sqrt(t**2 + 1), mu(t) = sqrt(t**2 + 1) - t |
| harmonic numbers {H_n} (n in N_0) | sigma(H_n) = H_(n+1), mu(H_n) = 1/(n+1); f^Delta(H_n) = (n+1)*(f(H_(n+1)) - f(H_n)) |
| **Mixed scales** | |
| union of intervals [k*(a+b), k*(a+b)+a], k in Z | periodic scale with dense intervals of length a and gaps b; sigma(t) = t on the interior of each interval and sigma(t) = t + b at the right endpoint k*(a+b)+a, mu = b there |
| Cantor set | right-scattered points are the left endpoints of removed gaps (mu = gap length), all other points are right-dense; Cantor-type dynamic equations are time-scale dynamic equations |

Delta Derivative and Differentiation Rules:

Delta Derivative (Hilger Derivative): f^Delta(t) at t in T**kappa is the number (if it exists) such that for every eps > 0 there is a neighbourhood U of t with \|f(sigma(t)) - f(s) - f^Delta(t)*(sigma(t) - s)\| <= eps*\|sigma(t) - s\| for all s in U
Delta Derivative at Right-Scattered Points: if t is right-scattered and f is continuous at t then f^Delta(t) = (f(sigma(t)) - f(t))/mu(t)
Delta Derivative at Right-Dense Points: if t is right-dense then f^Delta(t) = lim_(s->t) (f(t) - f(s))/(t - s) when the limit exists
Delta Differentiability and Continuity: if f is delta differentiable at t then f is continuous at t, and f(sigma(t)) = f(t) + mu(t)*f^Delta(t)
Delta Sum and Constant Rules: (f + g)^Delta = f^Delta + g^Delta and (a*f)^Delta = a*f^Delta for constants a
Delta Product Rule: (f*g)^Delta = f^Delta*g + f**sigma*g^Delta = f*g^Delta + f^Delta*g**sigma
Delta Reciprocal Rule: (1/f)^Delta = -f^Delta/(f*f**sigma) when f(t)*f(sigma(t)) != 0
Delta Quotient Rule: (f/g)^Delta = (f^Delta*g - f*g^Delta)/(g*g**sigma) when g(t)*g(sigma(t)) != 0
Delta Derivative of Powers of t: (t)^Delta = 1, (t**2)^Delta = t + sigma(t), (t**3)^Delta = t**2 + t*sigma(t) + sigma(t)**2 and in general (t**n)^Delta = sum_(k=0..n-1) t**k*sigma(t)**(n-1-k) (reduces to n*t**(n-1) on R, to (t+1)**n - t**n on Z)
Potzsche Chain Rule: for g: T -> R delta differentiable and f: R -> R continuously differentiable, (f o g)^Delta(t) = (integral(0..1) f'(g(t) + h*mu(t)*g^Delta(t)) dh)*g^Delta(t)
Chain Rule with a Strictly Increasing Change of Variable: if nu: T -> R is strictly increasing with T~ = nu(T) a time scale and w: T~ -> R then (w o nu)^Delta = (w^(Delta~) o nu)*nu^Delta
Derivative of the Inverse Function: if nu is strictly increasing with nu^Delta > 0 then (nu**(-1))^(Delta~)(s) = 1/(nu^Delta(nu**(-1)(s))) on T~ = nu(T)
Mean Value Inequalities: if f, g are delta differentiable with \|f^Delta\| <= g^Delta on [a,b)_T then \|f(b) - f(a)\| <= g(b) - g(a) (time-scale mean value theorem; equality is replaced by inequality)
Hilger Differentiability of Sums over Isolated Points: on an isolated-point time scale delta differentiability of any f is automatic, and f^Delta(t_k) = (f(t_(k+1)) - f(t_k))/(t_(k+1) - t_k)
Partial Delta Derivatives: for f(t,s) on T_1 x T_2 the partial delta derivatives are taken variable by variable, so partial differential and partial difference equations are both partial dynamic equations
Higher Delta Derivatives: f^(Delta**n) is the n-fold delta derivative defined on T**(kappa**n); on T = hZ it equals h**(-n)*Delta_h**n f with the forward difference Delta_h f(t) = f(t+h) - f(t)

Delta Integral:

Delta Antiderivative (Cauchy Integral): for rd-continuous f there is F with F^Delta = f on T**kappa; integral(r..s) f(t) Delta t = F(s) - F(r), independent of the choice of F
Integral over One Graininess Step: integral(t..sigma(t)) f(tau) Delta tau = mu(t)*f(t) for t in T**kappa
Delta Integral over Isolated Points: if [a,b)_T consists of isolated points then integral(a..b) f(t) Delta t = sum_(t in [a,b)_T) mu(t)*f(t)
Linearity, Additivity and Orientation: integral(a..b) (alpha*f + beta*g) Delta t = alpha*integral f + beta*integral g, integral(a..b) + integral(b..c) = integral(a..c), integral(b..a) = -integral(a..b), integral(a..a) = 0
Monotonicity and Triangle Inequality: if f <= g on [a,b)_T then integral f <= integral g, and \|integral(a..b) f Delta t\| <= integral(a..b) \|f\| Delta t
Delta Integration by Parts, Form 1: integral(a..b) f**sigma(t)*g^Delta(t) Delta t = [f*g]_a^b - integral(a..b) f^Delta(t)*g(t) Delta t
Delta Integration by Parts, Form 2: integral(a..b) f(t)*g^Delta(t) Delta t = [f*g]_a^b - integral(a..b) f^Delta(t)*g**sigma(t) Delta t
Delta Integral of f**sigma: integral(a..b) f**sigma(t) Delta t = integral(a..b) f(t) Delta t + integral(a..b) mu(t)*f^Delta(t) Delta t when f^Delta is rd-continuous
Improper Delta Integral: integral(a..inf) f(t) Delta t = lim_(b->inf) integral(a..b) f(t) Delta t
Delta Fundamental Theorem of Calculus: d/dt integral(a..t) f(s) Delta s = f(t) for rd-continuous f, and integral(a..t) f^Delta(s) Delta s = f(t) - f(a) for f with rd-continuous delta derivative
Delta Leibniz Rule (Parameter Integrals): (integral(a..t) f(t,s) Delta s)^Delta = f(sigma(t),t) + integral(a..t) f^(Delta_t)(t,s) Delta s
Multiple Delta Integral (Fubini): for T_1 x T_2 integrals over rectangles can be iterated in either order (Lebesgue Delta-integral Fubini theorem of Bohner-Guseinov)
Gronwall Inequality on Time Scales: if u is rd-continuous, beta >= 0 is regressive and rd-continuous, and u(t) <= alpha + integral(t_0..t) beta(s)*u(s) Delta s then u(t) <= alpha*e_beta(t,t_0) for t >= t_0
Bernoulli-Type Inequalities for e_p: for p >= 0 regressive and t >= s, 1 + integral(s..t) p(tau) Delta tau <= e_p(t,s) <= e**(integral(s..t) p(tau) Delta tau)

Nabla and Diamond Calculus:

Nabla Derivative: f^nabla(t) = (f(t) - f(rho(t)))/nu(t) at left-scattered t (f continuous), f^nabla(t) = lim_(s->t) (f(t) - f(s))/(t - s) at left-dense t when the limit exists
Delta-Nabla Relations: if f^Delta is continuous on T**kappa then f is nabla differentiable and f^nabla(t) = f^Delta(rho(t)); if f^nabla is continuous on T_kappa then f is delta differentiable and f^Delta(t) = f^nabla(sigma(t))
Nabla Integral over Isolated Points: integral(a..b) f(t) nabla t = sum_(t in (a,b]_T) nu(t)*f(t) for isolated points
Nabla Product Rule: (f*g)^nabla = f^nabla*g + f**rho*g^nabla = f*g^nabla + f^nabla*g**rho
Nabla Integration by Parts: integral(a..b) f(t)*g^nabla(t) nabla t = [f*g]_a^b - integral(a..b) f^nabla(t)*g**rho(t) nabla t
Nabla Exponential Function: e-hat_p(t,s) = exp(integral(s..t) xi-hat_(nu(tau))(p(tau)) nabla tau) with xi-hat_h(z) = -Log(1 - h*z)/h, defined for nu-regular p (1 - nu*p != 0); e-hat_p^nabla = p*e-hat_p, e-hat_p(s,s) = 1
Nabla Exponential on Z and on hZ: e-hat_p(n,0) = (1 - p)**(-n) on Z and (1 - h*p)**(-(t-s)/h) on hZ (backward step: y(t) - y(t - h) = h*p*y(t))
Nabla Exponential Group Law: p-hat-plus q = p + q - nu*p*q and ominus-hat p = -p/(1 - nu*p), so e-hat_p*e-hat_q = e-hat_(p plus-hat q)
Diamond-Alpha Derivative: f^(diamond alpha)(t) = alpha*f^Delta(t) + (1 - alpha)*f^nabla(t) for 0 <= alpha <= 1 whenever both exist; alpha = 1 gives the delta and alpha = 0 the nabla derivative; the combined derivative is a convex combination of forward and backward differences
Duality of Delta and Nabla on the Reflected Time Scale: for T* = {-t : t in T} and f*(t) = f(-t) one has (f*)^Delta(t) = -(f^nabla)(-t), so every delta statement has a nabla twin

==================== TIME-SCALE EXPONENTIAL, TRIGONOMETRIC AND TAYLOR FUNCTIONS, DYNAMIC EQUATIONS AND LAPLACE TRANSFORM ====================

Hilger Complex Plane, Circle Operations and the Exponential Function:

Circle Plus and Circle Minus: p (+) q = p + q + mu*p*q, (-)p = -p/(1 + mu*p) and p (-) q = (p - q)/(1 + mu*q) for regressive p, q; (R,(+)) is an abelian group with identity 0
Cylinder Transformation: xi_h(z) = Log(1 + h*z)/h for h > 0 and xi_0(z) = z, mapping the Hilger numbers C_h = {z != -1/h} one-to-one onto the strip Z_h = {z : -pi/h < Im z <= pi/h}
Time-Scale Exponential Function: e_p(t,s) = exp(integral(s..t) xi_(mu(tau))(p(tau)) Delta tau) for regressive rd-continuous p; it is the unique solution of y^Delta = p*y, y(s) = 1
Exponential Function, Basic Properties: e_0(t,s) = 1, e_p(t,t) = 1, e_p(sigma(t),s) = (1 + mu(t)*p(t))*e_p(t,s), e_p(t,s)*e_p(s,r) = e_p(t,r)
Exponential Function, Inverse and Product Rules: 1/e_p(t,s) = e_p(s,t) = e_((-)p)(t,s), e_p(t,s)*e_q(t,s) = e_(p (+) q)(t,s), e_p(t,s)/e_q(t,s) = e_(p (-) q)(t,s)
Quotient Derivative of Exponentials: (e_p/e_q)^Delta = (p - q)*e_p/e_q**sigma = (p - q)/(1 + mu*q)*e_p/e_q
Positivity of the Exponential: if p is positively regressive then e_p(t,s) > 0 for all t, s; if 1 + mu*p < 0 at a point the sign of e_p alternates there
Exponential on R: e_p(t,s) = exp(integral(s..t) p(tau) d tau), and e_lambda(t,s) = e**(lambda*(t-s)) for constant lambda
Exponential on hZ: e_lambda(t,s) = (1 + h*lambda)**((t-s)/h) for constant lambda (on Z, e_lambda(t,s) = (1 + lambda)**(t-s)); for variable p, e_p(t,s) = prod_(k=0..(t-s)/h-1) (1 + h*p(s + k*h))
Exponential on the Geometric Scale q**N_0 (q > 1): e_p(q**m,1) = prod_(k=0..m-1) (1 + (q - 1)*q**k*p(q**k)), and for constant p = lambda this equals ((1 - q)*lambda;q)_m (a finite q-shifted factorial), the finite q-exponential
Exponential on the Harmonic Scale {H_n}: e_lambda(H_n,0) = prod_(k=1..n) (1 + lambda/k) = Gamma(n + lambda + 1)/(Gamma(lambda + 1)*Gamma(n + 1)) = binomial(n + lambda, n)
Hilger Real and Imaginary Parts: Re_h(z) = (\|1 + h*z\| - 1)/h and Im_h(z) = Arg(1 + h*z)/h for z in C_h, h > 0; then \|e_z(t,s)\| = e_(Re_h(z))(t,s) on hZ
Stability Region on hZ (Hilger Disc): lim_(t->inf) e_lambda(t,0) = 0 on hZ iff \|1 + h*lambda\| < 1, i.e. lambda in the open disc of centre -1/h and radius 1/h; on R the region is Re lambda < 0 (Hilger discs shrink to the left half plane as h -> 0)
Matrix Exponential on a Time Scale: for a regressive matrix function A (I + mu*A invertible) the problem Y^Delta = A*Y, Y(s) = I has the unique solution e_A(t,s); for constant A on hZ, e_A(t,s) = (I + h*A)**((t-s)/h) and det e_A(t,s) = e_ell(t,s) with ell = (det(I + mu*A) - 1)/mu
Time-Scale Cosine and Sine: cos_p = (e_(i*p) + e_(-i*p))/2 and sin_p = (e_(i*p) - e_(-i*p))/(2*i) for p with i*p regressive (every real p), with cos_p^Delta = -p*sin_p and sin_p^Delta = p*cos_p
Time-Scale Pythagorean Identity: cos_p(t,s)**2 + sin_p(t,s)**2 = e_(mu*p**2)(t,s) (equal to 1 on R and to 2**(t-s) for p = 1 on Z)
Time-Scale Hyperbolic Functions: cosh_p = (e_p + e_(-p))/2 and sinh_p = (e_p - e_(-p))/2 for p regressive with -p regressive, cosh_p^Delta = p*sinh_p, sinh_p^Delta = p*cosh_p and cosh_p**2 - sinh_p**2 = e_(-mu*p**2)
Exponential via Taylor Monomials: e_lambda(t,s) = sum_(k>=0) lambda**k*h_k(t,s); for finitely many time-scale points between s and t this is a finite sum (binomial or q-binomial theorem), e.g. on Z, (1 + lambda)**n = sum_k binomial(n,k)*lambda**k

Taylor Monomials and Taylor's Formula:

Taylor Monomials h_k: h_0(t,s) = 1 and h_(k+1)(t,s) = integral(s..t) h_k(tau,s) Delta tau, so h_k^Delta(t,s) = h_(k-1)(t,s)
Taylor Monomials g_k: g_0(t,s) = 1 and g_(k+1)(t,s) = integral(s..t) g_k(sigma(tau),s) Delta tau, with g_k(t,s) = (-1)**k*h_k(s,t)
Taylor Monomials on R, Z and hZ: h_k(t,s) = (t-s)**k/k! on R, binomial(t-s,k) on Z, and (t-s)*(t-s-h)*...*(t-s-(k-1)*h)/k! on hZ
Taylor Monomials on the Geometric Scale: on q**N_0, h_k(t,s) = prod_(j=0..k-1) (t - q**j*s)/[k]_q! = (t - s)_q**k/[k]_q! (the q-Taylor kernel of Jackson's formula)
Taylor's Formula on Time Scales: f(t) = sum_(k=0..n) h_k(t,s)*f^(Delta**k)(s) + integral(s..t) h_n(t,sigma(tau))*f^(Delta**(n+1))(tau) Delta tau for f with rd-continuous (n+1)-st delta derivative
Taylor's Formula on Z (Newton): f(t) = sum_(k=0..n) binomial(t-s,k)*Delta**k f(s) + remainder, the Newton forward difference formula (see the finite-difference calculus catalog)
Taylor's Formula on the Geometric Scale: f(t) = sum_(k=0..n) (D_q**k f)(s)*(t - s)_q**k/[k]_q! + remainder, the q-Taylor formula of Jackson
Taylor Monomial Laplace Transform: L{h_k(.,0)}(z) = 1/z**(k+1) on every time scale unbounded above with 0 in T

Dynamic Equations and Their Solutions:

Initial Value Problem: y^Delta = f(t,y), y(t_0) = y_0 with f rd-continuous in t and Lipschitz in y has a unique forward solution on [t_0,inf)_T (Hilger, Bohner-Peterson); on a right-scattered point the step is exactly y(sigma(t)) = y(t) + mu(t)*f(t,y(t)) (forward Euler is exact on discrete time scales)
First-Order Linear Equation: y^Delta = p(t)*y + f(t), y(t_0) = y_0 with p regressive and rd-continuous has the unique solution y(t) = e_p(t,t_0)*y_0 + integral(t_0..t) e_p(t,sigma(tau))*f(tau) Delta tau (variation of constants)
First-Order Linear Equation with Constant Coefficient: y^Delta = lambda*y + f has y(t) = e_lambda(t,t_0)*y_0 + integral(t_0..t) e_lambda(t,sigma(tau))*f(tau) Delta tau, which on Z is y_n = (1+lambda)**n*y_0 + sum_(k=0..n-1) (1+lambda)**(n-1-k)*f_k
Second-Order Constant Coefficients: y^(Delta Delta) + a*y^Delta + b*y = 0 has the solutions e_(lambda_1)(t,t_0), e_(lambda_2)(t,t_0) for the roots of lambda**2 + a*lambda + b = 0, which must be regressive and distinct (independent of the time scale because (e_lambda)^Delta = lambda*e_lambda)
Double Root on a Time Scale: for lambda_1 = lambda_2 = lambda the second solution is not (t - t_0)*e_lambda in general; one uses y = e_lambda(t,t_0)*integral(t_0..t) 1/(1 + mu(tau)*lambda) Delta tau (reduction of order)
Self-Adjoint Second-Order Equation: (p*y^Delta)^Delta + q*y**sigma = 0 with p > 0 has the Wronskian relation p*(y_1*y_2^Delta - y_1^Delta*y_2) = constant for any two solutions (Liouville formula), checked exactly on Z
Sturm-Liouville Dynamic Equation: -(p*y^Delta)^Delta + q*y**sigma = lambda*w*y**sigma is the self-adjoint dynamic eigenvalue problem; on Z it is the Jacobi matrix (three-term) eigenvalue problem and on R the classical Sturm-Liouville problem
Riccati Dynamic Equation: if y solves (p*y^Delta)^Delta + q*y**sigma = 0 then z = p*y^Delta/y satisfies z^Delta + q + z**2/(p + mu*z) = 0 (with p + mu*z > 0); the Riccati transformation relates oscillation to solvability
Stability of Constant-Coefficient First-Order Equation: y^Delta = lambda*y on a time scale with constant graininess mu > 0 has the zero solution asymptotically stable iff \|1 + mu*lambda\| < 1
Periodic Time Scales: for a time scale with T + omega = T and periodic p the monodromy e_p(t + omega,t) is constant and the equation y^Delta = p*y has a periodic solution iff e_p(omega,0) = 1 (the Floquet multiplier is e_p(omega,0))
Linear System Liouville Formula: for Y^Delta = A*Y one has (det Y)^Delta = ell*det Y with ell = (det(I + mu*A) - 1)/mu, so det Y(t) = det Y(t_0)*e_ell(t,t_0)

Laplace Transform on Time Scales:

Time-Scale Laplace Transform: L{f}(z) = integral(0..inf) f(t)*e_((-)z)**sigma(t,0) Delta t for f of exponential order, 0 in T, T unbounded above, z regressive (Bohner-Peterson 2001 and Davis-Gravagna-Jackson-Marks 2007)
Laplace Transform of the Constant: L{1}(z) = 1/z; L{e_a(.,0)}(z) = 1/(z - a) for the exponential function e_a (a regressive)
Laplace Transform of the Delta Derivative: L{f^Delta}(z) = z*L{f}(z) - f(0) for f of exponential order with the transform defined
Laplace Transform of Trigonometric and Hyperbolic Functions: L{cos_omega(.,0)}(z) = z/(z**2 + omega**2), L{sin_omega(.,0)}(z) = omega/(z**2 + omega**2), L{cosh_omega(.,0)}(z) = z/(z**2 - omega**2), L{sinh_omega(.,0)}(z) = omega/(z**2 - omega**2), with the same table for every time scale
Laplace Transform of the Hilger Delta: L{delta_a^H}(z) = e_((-)z)(sigma(a),0) = e_((-)z)(a,0)/(1 + mu(a)*z) for a right-scattered in T
Laplace Transform on R: the classical transform integral(0..inf) f(t)*e**(-z*t) dt (mu = 0, e_((-)z)(t,0) = e**(-z*t))
Laplace Transform on Z: L{f}(z) = sum_(k>=0) f(k)*(1 + z)**(-k-1) = Z{f}(1+z)/(1+z), tying the time-scale transform to the z-transform with the substitution w = 1 + z (see the z-transform catalog)
Laplace Transform on hZ: L{f}(z) = h*sum_(k>=0) f(k*h)*(1 + h*z)**(-k-1)
Laplace Transform on the Geometric Scale: L{f}(z) = sum_(k>=0) (q - 1)*q**k*f(q**k)*prod_(j=0..k) 1/(1 + (q - 1)*q**j*z) for q > 1
Laplace Transform Uniqueness: two functions of exponential order whose transforms agree on a set of regressive z in the region of convergence coincide on T (injectivity of the transform)
Time-Scale Exponential Order: f is of exponential order r > 0 if \|f(t)\| <= K*e_r(t,0) for large t; its transform exists for regressive z in the region where e_((-)z)(t,0)*e_r(t,0) is integrable, e.g. \|1 + z\| > 1 + r on Z

Unification Table: Differential, Difference and q-Difference Calculus:

| concept | R / Z / q**N_0 (q > 1) |
|---|---|
| **Derivative and integral** | |
| delta derivative | f'(t) / f(t+1) - f(t) / (f(q*t) - f(t))/((q-1)*t) |
| delta integral over [a,b) | integral(a..b) f dt / sum_(t=a..b-1) f(t) / sum over t in [a,b) of (q-1)*t*f(t) |
| product rule | (f*g)' = f'*g + f*g' / Delta(f*g) = f*Delta g + g(t+1)*Delta f / D_q(f*g) = f(q*t)*D_q g + g*D_q f |
| **Exponential and Taylor monomials** | |
| e_lambda(t,0) | e**(lambda*t) / (1 + lambda)**t / ((1 - q)*lambda;q)_m at t = q**m |
| Taylor monomial h_k(t,s) | (t-s)**k/k! / binomial(t-s,k) / (t - s)_q**k/[k]_q! with (t - s)_q**k = prod_(j<k) (t - q**j*s) |
| Laplace transform | integral f(t)*e**(-z*t) dt / sum_k f(k)*(1+z)**(-k-1) / sum_k (q-1)*q**k*f(q**k)/prod_(j<=k)(1 + (q-1)*q**j*z) |
| decay of e_lambda(t,0) as t -> inf (lambda != 0) | Re lambda < 0 / \|1 + lambda\| < 1 / never, since the factors 1 + (q-1)*q**k*lambda have modulus tending to infinity (unbounded graininess) |

Time-Scale Tables: Taylor Monomials, Derivatives and Laplace Pairs:

| time scale | closed form |
|---|---|
| **Taylor monomials h_2(t,s) and h_3(t,s) (h_k^Delta = h_(k-1), h_k(s,s) = 0)** | |
| T = Z, s = 0 | h_2 = t*(t-1)/2, h_3 = t*(t-1)*(t-2)/6 (binomial(t,k)) |
| T = h*Z, s = 0 | h_2 = t*(t-h)/2, h_3 = t*(t-h)*(t-2*h)/6 |
| T = q**N_0 (q > 1), s = 1 | h_2 = (t-1)*(t-q)/(1+q), h_3 = (t-1)*(t-q)*(t-q**2)/((1+q)*(1+q+q**2)) |
| T = N_0**2, s = 0, t = m**2 | h_1 = t, h_2 = m*(m-1)*(3*m**2 - m - 1)/6 (= sum_(k<m) (2*k+1)*k**2) |
| T = {H_n} harmonic numbers, s = 0, t = H_n | h_2(H_n,0) = (H_n**2 - H_n^(2))/2 with H_n^(2) = sum_(k<=n) 1/k**2 |
| **Delta derivatives of t**2 and t**3 (f^Delta = (f(sigma) - f)/mu on isolated points)** | |
| T = R | (t**2)' = 2*t, (t**3)' = 3*t**2 |
| T = Z | Delta t**2 = 2*t + 1, Delta t**3 = 3*t**2 + 3*t + 1 |
| T = h*Z | (t**2)^Delta = 2*t + h, (t**3)^Delta = 3*t**2 + 3*h*t + h**2 |
| T = q**N_0 | (t**2)^Delta = (1 + q)*t, (t**3)^Delta = (1 + q + q**2)*t**2 |
| T = N_0**2, t = m**2 | (t**2)^Delta = t + (m+1)**2 = m**2 + (m+1)**2, (t**3)^Delta = t**2 + t*(m+1)**2 + (m+1)**4 |
| **Laplace transform pairs on T = h*Z (h >= 0; h = 0 is the real line), valid for regressive z with the transform convergent** | |
| L{1}(z) and L{t}(z) | 1/z and 1/z**2 (t = h_1(t,0)) |
| L{t**2}(z) | 2/z**3 + h/z**2 (t**2 = 2*h_2(t,0) + h*t on hZ) |
| L{e_a(.,0)}(z) and L{cos_w}(z) | 1/(z - a) and z/(z**2 + w**2) |

Inequalities on Time Scales:

Holder Inequality on Time Scales: integral(a..b) \|f(t)*g(t)\| Delta t <= (integral(a..b) \|f\|**p Delta t)**(1/p)*(integral(a..b) \|g\|**r Delta t)**(1/r) for p > 1, 1/p + 1/r = 1 (for sums it is the weighted Holder inequality with weights mu(t))
Cauchy-Schwarz Inequality on Time Scales: (integral(a..b) f*g Delta t)**2 <= integral(a..b) f**2 Delta t*integral(a..b) g**2 Delta t
Minkowski Inequality on Time Scales: (integral(a..b) \|f + g\|**p Delta t)**(1/p) <= (integral(a..b) \|f\|**p Delta t)**(1/p) + (integral(a..b) \|g\|**p Delta t)**(1/p) for p >= 1
Jensen Inequality on Time Scales: for a convex function phi, phi(integral(a..b) f Delta t/(b - a)) <= integral(a..b) phi(f) Delta t/(b - a) (Agarwal-Bohner-Peterson)

Further Exponential Functions on Z:

Exponential on Z with Rational Rate: e_(c/t)(n,1) = prod_(k=1..n-1) (1 + c/k) = Gamma(n + c)/(Gamma(1 + c)*Gamma(n)) for T = {1,2,3,...}, regressive for c > -1

Integrals and s-Derivatives of Time-Scale Exponentials and Monomials:

Delta Integral of the Exponential: integral(a..b) e_lambda(t,s) Delta t = (e_lambda(b,s) - e_lambda(a,s))/lambda for constant regressive lambda != 0
Delta Integral of Taylor Monomials: integral(a..b) h_k(t,s) Delta t = h_(k+1)(b,s) - h_(k+1)(a,s), k = 0,1,2,...
Derivative of the Exponential in the Base Point: the delta derivative of e_p(t,s) with respect to s is -p(s)*e_p(t,sigma(s)) (checked on a mixed time scale with variable p)
Derivative of the Taylor Monomial in the Base Point: the delta derivative of h_k(t,s) with respect to s is -h_(k-1)(t,sigma(s)) for k >= 1 (checked on a mixed time scale)

==================== FRACTIONAL DIFFERENCE AND Q-FRACTIONAL CALCULUS, UMBRAL, SHEFFER AND Q-APPELL SEQUENCES ====================

Nabla Fractional Calculus and Grunwald-Letnikov Operators:

Nabla Fractional Sum: (nabla_a**(-nu) f)(t) = sum_(s=a+1..t) (t - rho(s))**(rising nu-1)/Gamma(nu)*f(s) with the rising factorial t**(rising mu) = Gamma(t + mu)/Gamma(t); for nu = 1 it is the ordinary sum sum_(s=a+1..t) f(s)
Nabla Fractional Sum as a Convolution: (nabla_a**(-nu) f)(t) = sum_(k=0..t-a-1) binomial(k + nu - 1, k)*f(t - k) = sum_(k) Gamma(k + nu)/(Gamma(nu)*k!)*f(t - k), the convolution with the coefficients of (1 - z)**(-nu)
Nabla Fractional Difference (Riemann-Liouville type): nabla_a**nu f(t) = nabla**N nabla_a**(-(N - nu)) f(t), N = ceil(nu); in convolution form nabla_a**nu f(t) = sum_(k=0..t-a-1) binomial(k - nu - 1, k)*f(t - k), the Grunwald-Letnikov formula with step 1
Nabla Index Law (Exact Semigroup): nabla_a**(-mu) nabla_a**(-nu) = nabla_a**(-mu-nu) for all real mu, nu (also negative orders) when f is extended by zero before a, because (1 - z)**(-mu)*(1 - z)**(-nu) = (1 - z)**(-mu-nu); the delta fractional operators obey it only with shifted domains and initial terms
Z-Transform of Nabla Fractional Operators: for causal f with Z-transform F(z), Z{nabla**(-nu) f}(z) = (1 - z**(-1))**(-nu)*F(z) and Z{nabla**nu f}(z) = (1 - z**(-1))**nu*F(z) (see the z-transform catalog)
Nabla Fractional Sum of a Power: (nabla_a**(-nu) (s - a)**(rising mu))(t) = Gamma(mu + 1)/Gamma(mu + nu + 1)*(t - a)**(rising mu + nu) for mu > -1, nu > 0 (rising factorial s**(rising mu) = Gamma(s + mu)/Gamma(s)); the nabla analogue of the Riemann-Liouville power rule, exact with the sum starting at s = a + 1
Caputo-Type Delta Fractional Difference: Delta_C**nu f = Delta_a**(-(N - nu)) Delta**N f for N - 1 < nu <= N, and for 0 < nu < 1 the Riemann-Liouville and Caputo differences differ by an initial term: Delta**nu_RL f(t) - Delta**nu_C f(t) = (t - a)**(falling -nu)/Gamma(1 - nu)*f(a)
Delta Fractional Sum, Integer Orders: the Atici-Eloe sum Delta_a**(-nu) f(t) = (1/Gamma(nu))*sum_(s=a..t-nu) (t - s - 1)**(falling nu-1)*f(s) reduces to sum_(s=a..t-1) f(s) for nu = 1 and sum_(s=a..t-2) (t - s - 1)*f(s) for nu = 2 (see the fractional sum entries of the difference-equations catalog)
Fractional Delta Sum of a Constant: Delta_a**(-nu) 1 = (t - a)**(falling nu)/Gamma(nu + 1) for t in {a + nu, a + nu + 1,...}
Grunwald-Letnikov Weight Partial Sums: sum_(k=0..n) w_k**(alpha) = (-1)**n*binomial(alpha - 1, n) (telescoping of the generating function (1 - z)**alpha/(1 - z)), so the truncated sum vanishes as n -> inf for alpha > 0
Grunwald-Letnikov Accuracy: h**(-alpha)*sum_(k=0..n) w_k**(alpha)*f(t - k*h) approximates the Riemann-Liouville derivative with error O(h) for sufficiently smooth f (a first-order scheme; higher-order variants are in the fallback part)
Fractional Differencing Weights for alpha = 3/2: w_0..w_5 = 1, -3/2, 3/8, 1/16, 3/128, 3/256 (the order 1/2 weights are tabulated in the difference-equations catalog)

q-Fractional Calculus:

q-Fractional Integral (Al-Salam, Agarwal): (I_q**alpha f)(x) = x**(alpha-1)/Gamma_q(alpha)*integral(0..x) (q*t/x;q)_(alpha-1)*f(t) d_q t with (q*t/x;q)_(alpha-1) = (q*t/x;q)_inf/(q**alpha*t/x;q)_inf, alpha > 0, 0 < q < 1
q-Fractional Integral of a Power: I_q**alpha x**beta = Gamma_q(beta + 1)/Gamma_q(alpha + beta + 1)*x**(alpha + beta) for beta > -1, alpha > 0
q-Fractional Integral, Integer Order: for alpha = n = 1,2,... I_q**n f(x) = integral(0..x) (x - q*t)_q**(n-1)/[n-1]_q!*f(t) d_q t, the n-fold iterated Jackson integral (q-Cauchy formula)
q-Fractional Integral Index Law: I_q**alpha I_q**beta f = I_q**(alpha+beta) f (semigroup property of the Al-Salam q-fractional integral)
q-Fractional Integral Classical Limit: lim_(q->1) I_q**alpha f(x) = (1/Gamma(alpha))*integral(0..x) (x - t)**(alpha-1)*f(t) dt, the Riemann-Liouville fractional integral
q-Riemann-Liouville Derivative: D_q**alpha f = D_q**m I_q**(m - alpha) f with m = ceil(alpha), and D_q**alpha x**beta = Gamma_q(beta + 1)/Gamma_q(beta - alpha + 1)*x**(beta - alpha)
q-Caputo Derivative: (C D_q**alpha f) = I_q**(m - alpha) D_q**m f, with value zero on the monomials x**j, j = 0,...,m-1, in contrast to the Riemann-Liouville q-derivative
Fractional q-Difference Initial Value Problem (Riemann-Liouville): D_q**alpha y = f(x,y) with m - 1 < alpha <= m has the solution family y(x) = sum_(j=1..m) c_j*x**(alpha - j) + I_q**alpha f(x,y(x)), because D_q**alpha x**(alpha - j) = 0 for j = 1..m (the reciprocal q-gamma vanishes at non-positive integers)

Fractional Calculus on Time Scales:

Fractional Integral on a Time Scale: (I_a**alpha f)(t) = integral(a..t) h_(alpha-1)(t,sigma(s))*f(s) Delta s with the generalised Taylor monomials h_(alpha-1), as developed by Bastos, Mozyrska and Torres; for alpha = n it is the n-fold delta integral
Time-Scale Fractional Integral on Z: on T = Z the kernel is h_(alpha-1)(t,sigma(s)) = (t - s - 1)**(falling alpha-1)/Gamma(alpha), so the construction reproduces the Atici-Eloe delta fractional sum
Fractional Dynamic Equations: Riemann-Liouville and Caputo dynamic equations on T are Volterra equations with the kernel h_(alpha-1); for T = Z they are the fractional difference equations of the difference-equations catalog
Memory Property of Fractional Differences: the Grunwald-Letnikov and nabla fractional operators have algebraically decaying weights k**(-alpha-1)/Gamma(-alpha), so the value at time t depends on the whole history and a finite-memory truncation introduces an O(L**(-alpha)) error for truncation length L

Sheffer Sequences, Appell and Binomial-Type Sequences:

Sheffer Sequence (Generating Function): a polynomial sequence s_n(x) is Sheffer for the pair (A,B) iff sum_(n>=0) s_n(x)*t**n/n! = A(t)*exp(x*B(t)) with A(0) != 0, B(0) = 0, B'(0) != 0; equivalently Q s_n = n*s_(n-1) for the shift-equivariant operator Q = B**(-1)(D)
Appell Sequences: Sheffer sequences with B(t) = t (Q = D): sum s_n(x)*t**n/n! = A(t)*e**(x*t), s_n(x) = sum_k binomial(n,k)*a_k*x**(n-k) with A(t) = sum a_k*t**k/k!, and s_n' = n*s_(n-1)
Sequences of Binomial Type: A(t) = 1: p_n(x + y) = sum_k binomial(n,k)*p_k(x)*p_(n-k)(y) with p_0 = 1, p_n(0) = 0 (n >= 1); the basic sequences of delta operators
Sheffer Identity: if s_n is Sheffer for Q and p_n is the basic sequence of Q then s_n(x + y) = sum_k binomial(n,k)*p_k(x)*s_(n-k)(y); for Appell sequences p_k(x) = x**k
Umbral Composition: (p_n o q)(x) = sum_k a_(n,k)*q_k(x) for p_n = sum_k a_(n,k)*x**k; Sheffer sequences form a group under it with identity x**n, Appell sequences form an abelian normal subgroup and binomial-type sequences a (non-normal, non-abelian) subgroup
Pincherle Derivative: T' = T*x - x*T = [T,x] for a linear operator T on polynomials; for T = f(D) one has T' = f'(D), and f(D) is a delta operator iff f(0) = 0, f'(0) != 0
Hermite Polynomials as an Appell Sequence: He_n(x) (probabilists') has sum He_n(x)*t**n/n! = e**(x*t - t**2/2), A(t) = e**(-t**2/2), B(t) = t, and He_n' = n*He_(n-1)
Laguerre Polynomials as a Sheffer Sequence: n!*L_n^((alpha))(x) is Sheffer with A(t) = (1 - t)**(-alpha-1) and B(t) = -t/(1 - t), because sum_(n>=0) L_n^((alpha))(x)*t**n = (1 - t)**(-alpha-1)*exp(-x*t/(1 - t)) for \|t\| < 1; the associated delta operator is Q = B**(-1)(D) = D/(D - 1)
Touchard (Exponential) Polynomials: T_n(x) = sum_(k=0..n) S(n,k)*x**k with S the Stirling numbers of the second kind is of binomial type with B(t) = e**t - 1: sum T_n(x)*t**n/n! = exp(x*(e**t - 1)), T_n(x + y) = sum_k binomial(n,k)*T_k(x)*T_(n-k)(y)
Lah Polynomials: L_n(x) = sum_(k=1..n) binomial(n-1,k-1)*(n!/k!)*x**k (unsigned Lah numbers) is of binomial type with sum L_n(x)*t**n/n! = exp(x*t/(1 - t)) for \|t\| < 1
Complete Bell Polynomials: sum_(n>=0) B_n(x_1,...,x_n)*t**n/n! = exp(sum_(k>=1) x_k*t**k/k!), hence the addition formula B_n(x_1+y_1,...,x_n+y_n) = sum_k binomial(n,k)*B_k(x_1,...,x_k)*B_(n-k)(y_1,...,y_(n-k))
Transfer of Identities (Mullin-Rota): the umbral map x**n -> p_n(x) for the basic sequence p_n of a delta operator Q turns every identity for powers into an identity for p_n (see the umbral calculus entries of the finite-difference catalog for Delta, nabla, Abel and central factorial cases)

q-Umbral Calculus: q-Appell and q-Sheffer Sequences:

q-Appell Sequences (Al-Salam): A_n(x) with D_q A_n = [n]_q*A_(n-1); generating function sum_(n>=0) A_n(x)*t**n/[n]_q! = A(t)*e_q(x*t); explicitly A_n(x) = sum_(k=0..n) [n,k]_q*a_k*x**(n-k) with A(t) = sum a_k*t**k/[k]_q!
q-Bernoulli Polynomials (Al-Salam-Carlitz): sum_(n>=0) B_n(x;q)*t**n/[n]_q! = t*e_q(x*t)/(e_q(t) - 1), so B_n(x;q) = sum_k [n,k]_q*b_k*x**(n-k), D_q B_n(x;q) = [n]_q*B_(n-1)(x;q), and B_n(x;q) -> B_n(x) as q -> 1 (b_k as in the table of q-Bernoulli numbers)
q-Taylor Series as q-Umbral Newton Series: f(x) = sum_n (D_q**n f)(a)*(x - a)_q**n/[n]_q! expands f in the q-basic sequence (x - a)_q**n of D_q, the q-binomial-type analogue of the Newton and Taylor series
Hahn q-Basic Sequence: the Hahn power (x - a)_(q,omega)**n vanishes at x = a and satisfies D_(q,omega) p_n = [n]_q*p_(n-1), so p_n/[n]_q! is the q-basic sequence of D_(q,omega) and gives the Hahn-Taylor series (the Hahn analogue of the Newton and Taylor series)
Time-Scale Sheffer Link: on T = hZ the delta operator Delta/h has the basic sequence of falling factorials x(x - h)...(x - (k-1)*h) (Newton) and on q**N_0 the operator D_q has the q-basic sequence (x - 1)_q**k/[k]_q! (Taylor monomials h_k), unifying the umbral calculus of Rota-Roman across time scales

Tables of Grunwald-Letnikov, Nabla Fractional and Dynamic-Equation Solutions:

| operator | exact weights or values |
|---|---|
| **Grunwald-Letnikov weights w_k(alpha) = (-1)**k*binomial(alpha,k) (coefficients of (1 - z)**alpha), k = 0..7, exact** | |
| alpha = 1/4 | 1, -1/4, -3/32, -7/128, -77/2048, -231/8192, -1463/65536, -4807/262144 |
| alpha = 1/2 | 1, -1/2, -1/8, -1/16, -5/128, -7/256, -21/1024, -33/2048 |
| alpha = 3/4 | 1, -3/4, -3/32, -5/128, -45/2048, -117/8192, -663/65536, -1989/262144 |
| alpha = 3/2 | 1, -3/2, 3/8, 1/16, 3/128, 3/256, 7/1024, 9/2048 |
| alpha = 2 | 1, -2, 1, 0, 0, 0, 0, 0 |
| alpha = 5/2 | 1, -5/2, 15/8, -5/16, -5/128, -3/256, -5/1024, -5/2048 |
| **Nabla fractional sum weights binomial(k + nu - 1, k) (coefficients of (1 - z)**(-nu)), k = 0..7, exact** | |
| nu = 1/4 | 1, 1/4, 5/32, 15/128, 195/2048, 663/8192, 4641/65536, 16575/262144 |
| nu = 1/2 | 1, 1/2, 3/8, 5/16, 35/128, 63/256, 231/1024, 429/2048 |
| nu = 3/4 | 1, 3/4, 21/32, 77/128, 1155/2048, 4389/8192, 33649/65536, 129789/262144 |
| nu = 1 | 1, 1, 1, 1, 1, 1, 1, 1 |
| nu = 2 | 1, 2, 3, 4, 5, 6, 7, 8 |
| nu = 5/2 | 1, 5/2, 35/8, 105/16, 1155/128, 3003/256, 15015/1024, 36465/2048 |
| **Dynamic-equation solutions verified by direct recursion** | |
| T = Z: y^Delta = lambda*y + f, y_0 | y_n = (1 + lambda)**n*y_0 + sum_(k=0..n-1) (1 + lambda)**(n-1-k)*f(k) |
| T = Z: y^(Delta Delta) + a*y^Delta + b*y = 0 | y_n = c_1*(1 + lambda_1)**n + c_2*(1 + lambda_2)**n with lambda**2 + a*lambda + b = 0; example a = -3/2, b = 1/2 (lambda = 1, 1/2): y_n = c_1*2**n + c_2*(3/2)**n |
| T = q**N_0: y^Delta = lambda*y, y(1) = 1 | y(q**m) = prod_(k=0..m-1) (1 + (q-1)*q**k*lambda) = ((1-q)*lambda;q)_m |
| T = Z, e_lambda(n,0) with lambda = -1 | (1 + lambda)**n = 0 for n >= 1: the solution of y^Delta = -y is killed in one step (regressive fails: 1 + mu*lambda = 0) |

Table of Sheffer Families (generating functions sum s_n(x)*t**n/n! = A(t)*exp(x*B(t))):

| family | A(t), B(t) and delta operator Q = B**(-1)(D) |
|---|---|
| **Appell sequences (B(t) = t, Q = D)** | |
| Hermite He_n (probabilists') | A = e**(-t**2/2), B = t |
| Bernoulli polynomials B_n(x) | A = t/(e**t - 1), B = t (B_n(x+1) - B_n(x) = n*x**(n-1)) |
| Euler polynomials E_n(x) | A = 2/(e**t + 1), B = t (E_n(x+1) + E_n(x) = 2*x**n) |
| **Sheffer sequences with other delta operators** | |
| Hermite H_n (physicists') | A = e**(-t**2), B = 2*t, Q = D/2 (H_n' = 2*n*H_(n-1)) |
| n! times Laguerre L_n^(alpha) | A = (1 - t)**(-alpha-1), B = -t/(1 - t), Q = D/(D - 1) |
| Charlier C_n(x;a) | A = e**t, B = ln(1 - t/a), Q = a*(1 - e**D) = -a*Delta, so -a*Delta C_n = n*C_(n-1) |
| **Sequences of binomial type (A = 1)** | |
| falling factorial x(x-1)...(x-n+1) | B = ln(1 + t), Q = e**D - 1 = Delta |
| rising factorial x(x+1)...(x+n-1) | B = -ln(1 - t), Q = 1 - e**(-D) = nabla |
| Touchard (exponential) T_n(x) | B = e**t - 1, Q = ln(1 + D) |
| Lah L_n(x) (unsigned Lah numbers) | B = t/(1 - t), Q = D/(1 + D) |
| Abel A_n(x;a) = x*(x - a*n)**(n-1) | B(t) = W(t) with W = t*e**(-a*W), Q = D*e**(a*D) |

==================== FALLBACK AND APPROXIMATION METHODS: Q-CALCULUS, HAHN AND TIME-SCALE CALCULUS ====================

Diagnosis and Selection of a Fallback Method:

Decision Tree for a q-Series or q-Product Target: if q is rational with small height use exact rational or integer arithmetic (Gaussian binomials, finite products); if 0 < \|q\| < 0.9 sum the defining series with a ratio-test tail bound; if \|q\| > 0.9 (so that terms ~ log(1/eps)/log(1/\|q\|) exceed 10**2) switch to the modular, asymptotic or Euler-Maclaurin methods of the numerical part; on or near \|q\| = 1 only modular reduction (eta, theta) or q -> 1 asymptotics apply because the natural boundary makes direct summation impossible
Decision Tree for a Time-Scale Target: constant graininess mu -> reduce to the difference equation on hZ (z-transform with w = 1 + h*z); geometric scale q**N_0 -> reduce to q-calculus; isolated points of any kind -> exact forward recursion y(sigma(t)) = y(t) + mu(t)*f(t,y); dense intervals -> a standard ODE method of order p; mixed scales -> the hybrid solver whose global order is that of the dense-interval method
When No Closed Form Exists for a q-Hypergeometric Value: first test q-Gosper and q-Zeilberger decidability, then known transformations (Heine, Jackson, Watson, Bailey), then evaluate numerically by the fastest-converging equivalent form, and finally certify with an independent second representation (q-integral or modular form)
Conditioning of q-Products near q = 1: for q = e**(-eps) one has log (q;q)_inf = -pi**2/(6*eps) + O(log eps), so the product underflows double precision once eps < 2.3e-3 (q > 0.9977); measured (q;q)_inf = 0.0 in floating point for q = 0.999 while its logarithm is -1639.74, so all evaluations must be carried in the log domain with the sign tracked separately
Cost Law of Direct q-Series Summation: a series with terms decaying like \|q\|**(n**2/2) needs about sqrt(2*ln(1/eps)/ln(1/\|q\|)) terms, a series with geometric decay \|z\|**n needs ln(1/eps)/ln(1/\|z\|) terms; the quadratic-exponent series (theta, Rogers-Ramanujan, Bailey-lattice sums) are always preferred over the geometric ones when both representations exist
Symptoms Selecting the Modular Method: the argument tau = log(q)/(2*pi*i) has Im tau < 0.5, the number of terms of the direct product exceeds 10**3, or the target is an eta, theta, Eisenstein or q-gamma value at a q within 10**(-2) of 1
Symptoms Selecting the Asymptotic q -> 1 Method: the quantity is a smooth function of z = q**x with parameters fixed and eps = -ln q -> 0 (Li_2 leading term, Euler-Maclaurin corrections), for instance log (z;q)_inf, Gamma_q(x) with x of order 1/eps, and Jackson sums
Symptoms Selecting a Transformation (Heine, Jackson, Bailey): the argument z of a 2phi1 satisfies \|z\| > 0.9 or the parameters make c/(a*b) close to 1; the three Heine forms have arguments z, b, c/b and a*b*z/c, and the cheapest is the one with the smallest modulus
Selecting a Fractional or Memory Operator Scheme: smooth data vanishing at the origin -> convolution quadrature of order 2 (BDF2) or higher; data with a power singularity t**gamma -> graded meshes or correction terms; very long histories (N > 10**4) -> fast or oblivious convolution (FFT or sum of exponentials) in place of the O(N**2) direct sum
Decision Rule for q-Difference Equations with Divergent Solutions: formal power-series solutions with nonzero Newton polygon slopes diverge (q-Gevrey) and must be summed by q-Borel-Laplace; slopes zero (regular singular case) give convergent solutions by Adams' theorem and are computed by recurrence

Exact-Method Extensions (Symbolic):

q-Gosper Algorithm: given a proper q-hypergeometric term t_k (t_(k+1)/t_k a rational function of q**k) the algorithm decides whether sum t_k has a q-hypergeometric antidifference T_k with T_(k+1) - T_k = t_k and constructs it (Koornwinder 1993); example sum_(k=1..n) q**k/((1 - q**k)*(1 - q**(k+1))) = (1/(1 - q))*(1/(1 - q) - 1/(1 - q**(n+1)))
q-Zeilberger Algorithm (Creative Telescoping): for a bivariate proper q-hypergeometric term F(n,k) it finds a recurrence sum_j c_j(q,q**n)*S(n+j) = 0 for S(n) = sum_k F(n,k) with a certificate R(n,k)*F(n,k), which proves identities of the q-Chu-Vandermonde, q-Saalschutz and Rogers-Ramanujan types (Paule-Riese 1997; Koornwinder 1993)
q-Wilf-Zeilberger Pairs: (F,G) with F(n+1,k) - F(n,k) = G(n,k+1) - G(n,k) certify sums by telescoping; sums of proper q-hypergeometric terms are q-holonomic (Wilf-Zeilberger 1992), so they satisfy linear q-difference equations in n and in x with polynomial coefficients
q-Holonomic Closure Properties: sums, products, q-Hadamard products and sections of q-holonomic sequences are q-holonomic, and each closure operation is implemented by guessing a recurrence from computed values at rational q with Gaussian elimination in the field Q(q) or by modular reconstruction (cost polynomial in the order and degree)
q-Petkovsek Algorithm (q-Hyper): decides whether a linear q-recurrence with polynomial coefficients has q-hypergeometric solutions and finds all of them by factoring the leading and trailing coefficients; it is the q-analogue of Petkovsek's Hyper
Bailey Transform and Bailey Lattice: iterating the limit case of Bailey's lemma k times yields multisum-to-product identities of Andrews-Gordon type with q**(N_1**2 + ... + N_k**2) convergence factors; the transformed multisum converges like \|q\|**(n**2) and replaces slowly convergent sums as soon as \|q\| > 0.9
Heine Transformation Selection Rule: among the three Heine forms and the direct series choose the representation with the smallest convergence radius ratio; measured for a = 0.6, b = 0.7, c = 0.8, q = 1/2, z = 0.95 the direct series needs 616 terms, Heine form 1 needs 84 terms (argument b = 0.7) and Heine form 3 needs 46 terms (argument a*b*z/c = 0.4987), all three agreeing to 1e-13
Watson Reduction of an 8phi7: the terminating Watson transformation converts a very-well-poised balanced 8phi7 with n + 1 terms into a 4phi3 with n + 1 terms, lowering the number of Pochhammer symbols per term from 8 + 8 to 4 + 4
Modular Transformations of q-Products: for q = e**(2*pi*i*tau) the Jacobi triple product and eta satisfy eta(-1/tau) = sqrt(-i*tau)*eta(tau) and eta(tau + 1) = e**(i*pi/12)*eta(tau), and for a general element of SL(2,Z) a 24th-root-of-unity multiplier computed by Dedekind sums; with q = e**(-eps) this gives the exact identity log (q;q)_inf = -pi**2/(6*eps) + (1/2)*log(2*pi/eps) + eps/24 + log(q~;q~)_inf with q~ = e**(-4*pi**2/eps), exact up to the exponentially small q~-product
Gaussian Binomial Evaluation by q-Lucas Reduction: at a root of unity z of order d, [n,k]_z = binomial(floor(n/d),floor(k/d))*[n mod d,k mod d]_z so only d**2 values of the small table are needed, with exact integer arithmetic (checked for d = 2..6 and n <= 12)

Numerical Evaluation of q-Products, q-Series and Theta Functions Near |q| = 1:

Theta Function Flip: theta_3(e**(-pi*t)) = t**(-1/2)*theta_3(e**(-pi/t)); for t < 1 the right side needs 1-2 terms instead of about sqrt(37/(pi*t)) (measured: t = 10**(-6) needs one term against about 3431 direct terms), with relative error at rounding level
Eta Evaluation by Reduction to the Fundamental Domain: iterate tau -> tau - round(Re tau) (phase e**(i*pi*k/12)) and tau -> -1/tau (factor 1/sqrt(-i*tau)) until \|tau\| >= 1, \|Re tau\| <= 1/2 where \|q\| <= e**(-pi*sqrt(3)) = 0.0043, then sum the product; cost O(log(1/Im tau)) reductions plus about 5 product factors (measured: tau = 0.41 + 0.005i needs 6 reductions and 5 factors against 1317 direct factors, relative error 2e-15)
Euler Function for q = e**(-eps), Small eps: log (q;q)_inf = -pi**2/(6*eps) + (1/2)*log(2*pi/eps) + eps/24 + log(q~;q~)_inf with q~ = e**(-4*pi**2/eps); measured agreement with the direct log-sum of 60000 factors to 5e-11 at eps = 10**(-3) (the direct sum is limited by accumulated rounding, the closed form by nothing)
Asymptotic Expansion of log (z;q)_inf as q -> 1: with q = e**(-eps), log (z;q)_inf = -Li_2(z)/eps + (1/2)*log(1 - z) - (eps/12)*z/(1 - z) + O(eps**3) for z in (0,1); measured remainder after the first two terms is -0.0833*eps*(z = 1/2) and after the third term 6.5e-5, 1.0e-6, 8.3e-9 at eps = 0.2, 0.05, 0.01 (cubic decay)
Euler-Maclaurin for q-Series with q = e**(-eps): sum_(n>=0) phi(eps*n) = (1/eps)*integral(0..inf) phi + phi(0)/2 - sum_(k>=1) B_(2k)*eps**(2k-1)*phi**(2k-1)(0)/(2k)! for smooth rapidly decaying phi; measured with phi(x) = 1/(1 + x**2 + e**x) at eps = 0.05 the error is 1.0e-3 after the first two terms and 4.9e-7 after the eps-term
Log-Domain Accumulation of q-Pochhammer Products: compute log (a;q)_n as sum of log1p(-a*q**j) with Kahan or pairwise summation and count the signs of negative factors; (q;q)_n underflows in double precision for q > 0.9977 once n is a few multiples of 1/eps, whereas the log-domain value keeps relative error of order n*2**(-53)
High-Precision q-Product with Decimal Arithmetic: (q;q)_inf to d digits needs N = d*ln(10)/ln(1/q) factors at cost O(N*M(d)) with multiplication cost M(d); for q = 1 - 10**(-3) and d = 50 this is 1.15e5 factors, whereas the modular formula needs O(1) factors and O(M(d)) work, which is the recommended method
q-Gamma Stirling Asymptotics with Measured Constant: log Gamma_q(x) = (x - 1/2)*log[x]_q + Li_2(1 - q**x)/log q + C_q + o(1) for 0 < q < 1 with the constant C_q of the q-gamma Stirling entry; measured at q = 0.45 the error of the leading terms is 1.9e-7 at x = 16 and 3.1e-10 at x = 24 (geometric decay like q**x), so x >= 24 needs no further correction at 1e-9
Large-n Gaussian Binomial Asymptotics: for fixed k and q > 1, [n,k]_q = q**(k*(n-k))/((1/q;1/q)_k)*(1 + O(q**(-(n-k)))) (measured ratio 0.99318, 0.9999933, 1 - 6.5e-9 at q = 2, k = 3, n = 10, 20, 30), and for 0 < q < 1, [n,k]_q -> 1/(q;q)_k with the same geometric rate
Rogers-Ramanujan Continued Fraction Evaluation: backward evaluation R(q) = q**(1/5)/(1 + q/(1 + q**2/(1 + ...))) truncated at depth N converges super-geometrically (error 1.7e-2, 6.5e-4, 9.4e-6, 4.8e-8, 5.7e-14 for N = 1, 2, 3, 4, 6 at q = 0.35, machine precision from N = 8), the decay being roughly like q**(N**2/2)
Heine Continued Fraction and Backward Recurrence for Ratios of 2phi1: contiguous relations of 2phi1 give a three-term recurrence in a parameter shift; the dominant solution is evaluated by backward recurrence (Miller's algorithm) started at an arbitrary level and normalised by a known sum, with error decaying geometrically with the starting depth
Evaluation of 2phi1 by Argument Reduction: apply the Heine transformation whose argument is smallest among z, b, c/b and a*b*z/c, so that the term count drops from ln(eps)/ln(\|z\|) to ln(eps)/ln of the chosen modulus (616 -> 46 terms in the measured example)
q-Exponential Evaluation: e_q(x) = 1/((1 - q)*x;q)_inf for \|x\| < 1/(1 - q) is evaluated through the logarithmic series sum ((1 - q)*x)**n/(n*(1 - q**n)) (cost O(n_max) with geometric decay at ratio (1 - q)*\|x\|) or by the product, and E_q(x) = (-(1 - q)*x;q)_inf is entire and always evaluated by the product; the identity e_q(x)*E_q(-x) = 1 serves as the residual check
Zeros and Poles of q-Exponentials: e_q has simple poles at x = q**(-k)/(1 - q) (k >= 0) and E_q has simple zeros at x = -q**(-k)/(1 - q); near them evaluate the product with log1p of the factor (1 - q)*q**k*x to avoid cancellation
Ordinary-Derivative Series versus q-Derivative at q Near 1: D_q f(x) = f'(x) + (q - 1)*x*f''(x)/2 + ...; for \|q - 1\|*\|x\| below the square root of the machine epsilon the difference quotient (f(q*x) - f(x))/((q - 1)*x) loses half the digits (roundoff u*\|f\|/(\|q - 1\|*\|x\|)) while its truncation error is only \|q - 1\|*\|x\|*\|f''\|/2, so for analytic f evaluate D_q f by the series in ordinary derivatives

Jackson and Hahn Integrals, q-Quadrature and Extrapolation:

Jackson Sum Error Law: for q = e**(-eps) and smooth f the Jackson sum has the expansion J_q(f) = integral(0..a) f dx + c_1*eps + c_2*eps**2 + ... (first-order accurate; measured error -0.0307, -0.0152, -0.0076, -0.0038 at eps = 0.2, 0.1, 0.05, 0.025 for f = cos on [0,1])
Richardson Extrapolation of Jackson Sums: 2*J(eps) - J(2*eps) is second order and (8*J(eps) - 6*J(2*eps) + J(4*eps))/3 is third order (measured errors 4.9e-4, 2.6e-4, 8.3e-5, 2.3e-5 and 1.4e-3, 1.9e-4, 2.3e-5, 2.9e-6 at eps = 0.2,...,0.025, with error ratios approaching 4 and 8 per halving), each costing one further Jackson sum with the base q**2, q**4
Powers in Jackson Sums: for f(x) = x**s with s > -1 the Jackson integral is a^(s+1)/[s+1]_q in closed form, which differs from the classical value a^(s+1)/(s+1) by the factor (s+1)/[s+1]_q = 1 + O(eps); a product x**s*g(x) with analytic g is integrated termwise by this formula (error geometric in the number of terms)
Gauss-Type Quadrature for q-Weights by Golub-Welsch: the nodes and weights of the n-point Gaussian rule for the continuous q-Hermite measure are the eigenvalues and squared first eigenvector components of the Jacobi matrix with off-diagonals sqrt((1 - q**k)/4); measured for q = 1/2, n = 6 the rule reproduces all moments up to degree 11 to 1e-16 with nodes +-0.1836, +-0.5339, +-0.8301
Moments and Recurrence Coefficients of q-Measures: the monic continuous q-Hermite polynomials satisfy x*p_n = p_(n+1) + ((1 - q**n)/4)*p_(n-1), so the moments follow the Catalan-type path counts weighted by (1 - q**k)/4 (m_2 = (1 - q)/4 = 0.125 at q = 1/2, m_4 = 0.0390625, m_6 = 0.017333984375)
Askey-Wilson Integral as a Certificate: the closed form (a*b*c*d;q)_inf/(q,a*b,a*c,a*d,b*c,b*d,c*d;q)_inf equals a smooth periodic integral, which the midpoint rule integrates with geometric (spectral) accuracy, so 4000 nodes reproduced it to 1e-15 relative error; use it as an independent check of any Askey-Wilson normalisation
q-Beta Integral Cross-Check: Gamma_q(x)*Gamma_q(y)/Gamma_q(x+y) must equal the Jackson integral of t**(x-1)*(t*q;q)_inf/(t*q**y;q)_inf; with 250/(-log10 q) Jackson nodes the two agreed to 5e-16 relative (q = 0.2, 0.5, 0.8) and the pair gives a two-method certificate
Hahn Integral by Translation: integral over the Hahn lattice theta**k(x) equals the Jackson integral of f(u + omega_0) in the variable u = x - omega_0 and is summed and extrapolated exactly as a Jackson sum, with omega_0 = omega/(1 - q)

Orthogonal Polynomials and Special Functions of the Askey Scheme (Numerics):

Three-Term Recurrence for Evaluation: evaluate orthonormal q-polynomials by the three-term recurrence in n, which is stable inside the spectrum (the continuous q-Hermite and Askey-Wilson families for x in [-1,1]) with error growth O(n); outside the support the minimal solution must be computed by backward recurrence (Miller)
Clenshaw Summation for q-Polynomial Series: sum c_n*p_n(x) is evaluated with the Clenshaw algorithm using the recurrence coefficients (cost 2n, backward stable for x in the support), without forming the polynomials explicitly
Hypergeometric Evaluation of Hahn Polynomials Loses Digits: summing the 3F2 definition in double precision for alpha = beta = 0, N = 40, x = 20 gives relative errors 1.1e-12 (n = 10), 2.4e-9 (n = 20), 5.7e-8 (n = 30) compared with exact rational arithmetic; use the three-term recurrence in n or exact rational evaluation for N above 30
Discrete Orthogonality Check for Hahn and q-Hahn Families: with the weights binomial(alpha+x,x)*binomial(beta+N-x,N-x) and (a*q,q**(-N);q)_x/(q,q**(-N)/b;q)_x*(a*b*q)**(-x) the Gram matrices have vanishing off-diagonal entries (exactly in rational arithmetic for Hahn, below 1e-8 times the first weight in double precision for q-Hahn with N = 4)
q-Bernstein Operators for Approximation: B_(n,q_n)(f) with q_n -> 1 approximates continuous f uniformly (Phillips) at the Bernstein rate omega(f,[n]_q**(-1/2)), so for higher accuracy use Chebyshev-type or rational approximation (see the functional-approx catalog) instead
Fixed-q Bernstein Limit as a Fast Evaluator: for 0 < q < 1 the limit operator (x;q)_inf*sum_k f(1 - q**k)*x**k/(q;q)_k is a rapidly convergent sum and approximates f only for affine f (measured 0.195 against 0.09 for f = t**2 at x = 0.3, q = 1/2), so it is a test case, not an approximation method

q-Difference Equations: Summation, Recurrences and Continued Fractions:

Power-Series Solution of a Regular q-Difference Equation: for sum_k a_k(x)*y(q**k*x) = 0 with polynomial a_k insert y = sum c_m*x**m to get a finite-order recurrence for c_m, solved forward with the radius of convergence set by the nearest zero of the leading coefficient and a ratio-test tail estimate; resonances (exponent differences in q**Z) need the Frobenius-type shift
Analytic Continuation of q-Series Solutions: a solution convergent in a small disc is continued to \|x\| large through the q-difference equation in system form Y(q*x) = A(x)*Y(x), i.e. Y(x) = A(x/q)**(-1)*...*Y(x/q**m), at cost O(log(\|x\|)/log(1/\|q\|)) matrix steps with no accuracy loss when A is well conditioned
q-Borel-Laplace Summation of Divergent Series: for a formal series f = sum a_n*x**n of q-Gevrey level k (\|a_n\| <= C*rho**n*\|q\|**(-n**2/(2*k))) the q-Borel transform sum a_n*q**(n**2/(2*k))*xi**n converges, and the q-Laplace transform of level k (a Jackson-type sum with a theta-function kernel) resums f along each admissible direction; sums along adjacent directions differ by theta-function Stokes terms (Ramis-Zhang)
q-Difference Boundary Problems by Shooting or Collocation: use the q-lattice {x_0*q**j} where the operator acts as a banded matrix (D_q is bidiagonal in the lattice basis), giving an O(N) solve per boundary-value problem and exact discretisation of polynomial solutions
Matrix Form of D_q on the q-Lattice: on the nodes x_j = q**j (j = 0..N) D_q f(x_j) = (f(x_(j+1)) - f(x_j))/((q - 1)*x_j) is a bidiagonal matrix that is the definition of D_q itself (exact, with D_q x = 1), so q-difference equations are solved exactly on the lattice and only the interpretation of the lattice solution as a function needs interpolation

Time-Scale Dynamic Equations: Solvers, Stability and Transforms:

Hybrid Solver for Mixed Time Scales: advance on each dense interval with a Runge-Kutta method of order p and across each right-scattered point with the exact step y(sigma(t)) = y(t) + mu(t)*f(t,y(t)); the global order is exactly p because the jump steps carry no error (measured for y^Delta = -0.8*y on [0,1] union {1.5} union [2,3] with RK4: errors 3.5e-5, 1.8e-6, 1.1e-7, 6.3e-9 for 2, 4, 8, 16 steps per interval, ratio 16-19 per halving)
Event Handling at Gaps: locate the next right-scattered point sigma(t) > t, clip the step to arrive at it exactly (a step that overshoots a gap leaves T and yields a meaningless value), and restart the step-size controller after each jump because the local error constant changes
Delta versus Nabla Formulation and Stability: the delta equation y^Delta = lambda*y is forward Euler with growth factor 1 + mu*lambda, stable iff \|1 + mu*lambda\| < 1 (Hilger disc of radius 1/mu), whereas the nabla equation y^nabla = lambda*y is backward Euler with growth factor 1/(1 - nu*lambda), decaying for every nu > 0 when Re lambda < 0; stiff problems on discrete time scales should use the nabla form
Large Graininess and the Hilger Disc: for mu*\|lambda\| > 2 with lambda < 0 the exponential e_lambda(t,0) = prod (1 + mu_k*lambda) alternates in sign and grows, which is the true solution of the dynamic equation (not a numerical artefact); diagnose by computing 1 + mu*lambda before choosing step sizes
Stable Evaluation of e_p(t,s): compute prod (1 + mu_k*p_k) in the log domain as sum log1p(mu_k*p_k) with the sign of each factor tracked (measured: product 0.034944 recovered to 1e-16 including negative factors), and use the cylinder transformation xi_mu(p) = log1p(mu*p)/mu only when 1 + mu*p > 0
Regressivity Failure: when 1 + mu*p is within rounding of 0 the exponential vanishes on one step and the time-scale initial value problem becomes non-invertible backwards in time; test regressivity with a relative tolerance and fall back to forward-only propagation
Matrix Exponential e_A on Time Scales: on an isolated stretch multiply the factors (I + mu_k*A) with cost O(m*n**3) for m points and n unknowns; on a dense interval compute expm(A*(t - s)) by scaling and squaring with a degree-13 Pade approximant (relative error at rounding level, cost about 6 matrix products plus one solve), switching per interval
Krylov Evaluation of e_A for Large Systems: for a dense interval of length L and sparse A of norm omega the action expm(A*L)*v is computed by Arnoldi or Lanczos in a Krylov space of dimension m, with m of the order of omega*L in general and of order sqrt(omega*L) for symmetric negative semidefinite A (Hochbruck-Lubich), with an a posteriori error estimate from the last basis coefficient; on isolated points apply the factors (I + mu_k*A) matrix-free
Time-Scale Laplace Inversion on Z by FFT: x_n = (r**n/N)*sum_k F(r*e**(2*pi*i*k/N))*e**(2*pi*i*k*n/N) (the transform on Z being a z-transform) has an aliasing error of about \|x_(n+N)\|*r**N (measured 3.9e-3, 1.5e-5, 2.3e-10 for N = 8, 16, 32 with x_n = 2**(-n), r = 1, error 2**(-N)); choose r so that r**N*max\|x\| is below the target and N a power of two
Inversion of Time-Scale Laplace Transforms for Rational Transforms: since L{e_a(.,0)}(z) = 1/(z - a), a rational transform is inverted by partial fractions into a sum of exponentials e_(a_j)(t,0) (and Taylor-monomial terms for repeated poles), on every time scale
Sturm-Liouville Dynamic Eigenproblem on Z: the tridiagonal (Jacobi) matrix of -(p*y^Delta)^Delta + q*y**sigma = lambda*y**sigma has its k-th eigenvalue located by Sturm-sequence bisection in O(N) per bisection step, so each eigenvalue costs O(N*log(1/eps)), and the Sturm count gives the oscillation number of the eigenfunction (discrete Sturm theory)
Gronwall-Based A Posteriori Error Bound: for an approximate solution u of y^Delta = f(t,y) with residual r = u^Delta - f(t,u) and Lipschitz constant L >= 0 the error obeys \|u - y\|(t) <= e_L(t,t_0)*(\|u(t_0) - y_0\| + integral(t_0..t) \|r\| Delta s), a certified bound valid on every time scale
Time-Scale Jacobian and Sensitivities: forward sensitivities S = d y/d y_0 satisfy S^Delta = (d f/d y)*S and are propagated by the same hybrid solver; the adjoint equation is solved backward over the same points and costs one backward sweep independent of the number of parameters (see the adjoint-sensitivity entries of the derivative registry)

Fractional Difference, q-Fractional and Memory Operators (Numerics):

Grunwald-Letnikov Scheme Order and Weights: the first-order scheme h**(-alpha)*sum_k w_k*f(t - k*h) has error O(h) (measured ratio 2.00 per halving on I**(1/2) of t**2), uses the recursion w_k = w_(k-1)*(1 - (alpha+1)/k) at O(1) per weight, and is unconditionally stable as a fractional integral (alpha < 0 weights positive)
Convolution Quadrature of Order Two (BDF2 Generating Function): the weights are the Taylor coefficients of (3/2 - 2*z + z**2/2)**(-alpha) (computed by the J.C.P. Miller recurrence in O(N**2) or by FFT in O(N log N)); measured second-order convergence on the fractional integral I**(1/2) of t**2 with errors 9.2e-4, 2.3e-4, 5.8e-5, 1.5e-5 for h = 1/20,...,1/160 (ratio 3.96-3.99) against 1.9e-2, 9.4e-3, 4.7e-3, 2.4e-3 for the first-order scheme
Convolution Quadrature of Higher Order: the BDF-p generating function delta(z) = sum_(j=1..p) (1 - z)**j/j with p <= 6 gives order p when f vanishes to order p - 1 at the origin (otherwise correction weights are required), and the weights of delta(z)**(-alpha) are computed by the same recurrence (Lubich 1986)
Shifted Grunwald Formula: for the fractional derivative of order alpha in (1,2) in space-fractional diffusion use the weights w_k(alpha) applied to f(x - (k-1)*h) (index shifted by one), which is first-order accurate but makes the implicit scheme unconditionally stable, whereas the unshifted formula is unstable; Richardson extrapolation restores second order (Meerschaert-Tadjeran)
L1 Scheme for the Caputo Derivative: for alpha in (0,1) and u in C**2[0,T] the L1 quadrature of u' with piecewise-linear interpolation has error O(tau**(2-alpha)) and positive weights, and on graded meshes t_j = T*(j/N)**r with r >= (2-alpha)/alpha it recovers the full 2 - alpha order for solutions with t**alpha initial singularity
Fractional Adams-Bashforth-Moulton Predictor-Corrector: Diethelm-Ford-Freed predictor-corrector for D**alpha y = f(t,y) has error O(h**min(2,1+alpha)) for sufficiently smooth solutions at O(N**2) cost, with the product-integration weights a_(j,n+1), b_(j,n+1) in closed form from Gamma functions
Fast Convolution for Long Histories: the discrete convolution sum_(k<=n) w_k*f_(n-k) over all n costs O(N**2) directly; the online FFT-based block algorithm costs O(N log**2 N) and the oblivious quadrature of Schadle-Lopez-Fernandez-Lubich costs O(N log N) operations with O(log N) memory using contour-integral representations of the generating function
Sum-of-Exponentials Approximation of Power Kernels: the kernel k**(-alpha-1) on [1,N] is approximated within eps by O(log N*log(1/eps)) exponentials (Jiang-Zhang-Zhang-Zhang), so the history sum is updated by recurrences in O(N*N_exp) total time and O(N_exp) memory
Initial Singularities of Fractional Problems: solutions of D**alpha y = f behave like t**alpha near 0 so uniform meshes drop to order alpha; remedies are graded meshes, subtraction of the leading singular terms (Diethelm-Ford), or Taylor-type series expansion t**(alpha*j + k) for short time (hybrid with the numerical scheme)
Nabla Fractional Sum by the Convolution Weights: nabla**(-nu) f(t) = sum binomial(k+nu-1,k)*f(t-k) is a Toeplitz convolution with positive weights growing like k**(nu-1)/Gamma(nu); use the weight recursion c_k = c_(k-1)*(nu + k - 1)/k and FFT convolution for N > 10**3, rounding error N*2**(-53)*\|f\|*c_N
q-Fractional Integral by the Jackson Sum: I_q**alpha f(x) is computed as a Jackson sum with the factor (q*t/x;q)_(alpha-1) = (q*t/x;q)_inf/(q**alpha*t/x;q)_inf evaluated in the log domain; measured agreement with the exact power rule Gamma_q(beta+1)/Gamma_q(alpha+beta+1)*x**(alpha+beta) to 1e-8 with 300 Jackson nodes at q = 0.4
Mittag-Leffler Function Evaluation for Fractional Equations: for E_(alpha,beta)(z) use the power series for \|z\| < 1, the integral representation (Hankel contour) for moderate \|z\| and the asymptotic series for large \|z\| (Gorenflo-Loutchko-Luchko, Garrappa), choosing by region of the (alpha, z) plane because for large \|z\| the power series suffers cancellation (its terms grow to about exp(\|z\|**(1/alpha)) before decaying)

Certification, Error Control and Cross-Checks:

Rigorous Tail Bound for (a;q)_inf: for \|q\| < 1 and \|a*q**N\| < 1 the truncation error obeys \|(a*q**N;q)_inf - 1\| <= exp(\|a\|*\|q\|**N/((1 - \|q\|)*(1 - \|a*q**N\|))) - 1, measured at a = 0.9, q = 0.6, N = 10: actual 0.013536, linear bound 0.013679, exponential bound 0.013773
Ratio-Test Tail Bound for q-Hypergeometric Series: if \|t_(n+1)/t_n\| <= rho < 1 for all n >= N then \|sum_(n>=N) t_n\| <= \|t_N\|*rho/(1 - rho); for 2phi1 the ratio tends to \|z\| from the explicit form (1 - a*q**n)(1 - b*q**n)/((1 - q**(n+1))(1 - c*q**n))*z, which gives a computable N
Two-Method Certificate for q-Hypergeometric Values: evaluate by the series and by an independent representation (Thomae-Jackson q-integral, a Heine-transformed series, or the modular formula) and accept only when the two values agree to the target tolerance (measured agreement 1e-13 between three representations of 2phi1 at z = 0.95)
Residual Check for q-Difference Equations: substitute the computed y into the equation sum a_k(x)*y(q**k*x) and verify the residual (for Heine's equation below 1e-14 at the test points) at several random points; the residual is the backward error and is meaningful even when the solution has no closed form
Identity Testing by Random Evaluation: a conjectured q-series identity between expressions of degree d in q is validated with probability at least 1 - d/\|S\| by evaluating both sides at random rational q in a set S (Schwartz-Zippel) in exact rational arithmetic for terminating sums, or at several real q in (0,1) to 1e-12 for infinite ones
Integer-Relation Detection for q-Constants: PSLQ or LLL applied to numerically computed values of products and series at rational q (precision at least (number of terms) times (digits of coefficients)) recovers closed forms such as the Rogers-Ramanujan products, with the recovered relation then proven by q-Zeilberger or modular arguments
Interval Arithmetic for Time-Scale and q-Quantities: evaluating 1 + mu*p, log1p and the products with outward rounding gives rigorous enclosures of e_p(t,s) and (a;q)_n, with enclosure width growing like n*2**(-52) for a product of n factors; combine with the rigorous tail bound for infinite products
Backward Stability of Recurrences in n: three-term recurrences of q-orthogonal polynomials are evaluated forward in the oscillatory region and backward (Miller) for the minimal solution outside it; a forward evaluation outside the support loses digits in proportion to the logarithm of the growth of the dominant solution, which is detected by comparing with the backward value or with the exact rational recurrence at rational q

Approximation by Simpler Functions (Pointers):

Polynomial and Rational Approximation of Smooth Targets: replace a q-special function by its Chebyshev or Pade approximant on the interval of interest (see the Chebyshev and Pade entries of the functional-approx catalog) when the target is smooth in x and q is fixed; the meromorphic function e_q(x) (simple poles q**(-k)/(1 - q)) has diagonal Pade approximants converging in capacity (Nuttall-Pommerenke)
Continuum Limit as a First Approximation: for q = e**(-eps) with eps small replace q-objects by their classical limits ([n]_q -> n, Gamma_q -> Gamma, e_q -> exp, D_q -> d/dx, Jackson integral -> Riemann integral) with the first corrections of relative size O(eps) given by the expansions of the numerical part; time-scale objects with mu small similarly reduce to the ODE limit with O(max mu) corrections
Interpolation on the q-Lattice: functions known at the nodes a*q**j are interpolated exactly (for polynomials) by the q-Newton series sum (D_q**k f)(a)*(x - a)_q**k/[k]_q! (see the interpolation entries of the finite-difference catalog for the conditioning of other node sets)
Neural and Kernel Surrogates for High-Parameter q-Series: a surrogate trained on certified evaluations of q-hypergeometric functions over a parameter box (with the Askey-Wilson integral and q-Gauss sums as exactness constraints) is acceptable only with the two-method certificate applied at a random sample of points
