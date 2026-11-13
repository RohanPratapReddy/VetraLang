Scope: Exhaustive catalog of mathematical series: convergence theory and every standard test (n-th term, comparison, ratio, root, integral, Raabe, Bertrand, Gauss, Kummer, condensation, Leibniz, Dirichlet, Abel, rearrangement, Cauchy products), power/Taylor/Maclaurin series of elementary and special functions (Bernoulli/Euler number series, Gamma, zeta, Bessel, Airy, elliptic, polylogarithm, Lambert W) with radii, series algebra and Lagrange inversion, named sums and special values (zeta/eta/lambda/beta, Euler sums, pi series, binomial and harmonic sums), Faulhaber and finite sums, hypergeometric summation theorems, q-series and modular series (partitions, Lambert, theta, Eisenstein), Fourier series and orthogonal expansions (Legendre, Chebyshev, Hermite, Laguerre, Bessel, spherical harmonics, wavelets), Laurent/Puiseux/formal power series and generating functions, Dirichlet series and Euler products, asymptotic series and Borel summation, summability methods and Tauberian theorems, matrix and operator series (exponential, Neumann, Magnus, BCH, Dyson, Trotter), stochastic series (Karhunen-Loeve, Wiener chaos, Edgeworth), and series in machine learning and numerical analysis.

Cauchy-Hadamard Radius of Convergence: 1/R = limsup_(n->inf) |a_n|**(1/n) -> sum a_n*(z - z_0)**n converges abs. for |z - z_0| < R, diverges for |z - z_0| > R
Termwise Differentiation: inside |z - z_0| < R, (sum a_n*(z - z_0)**n)' -> sum n*a_n*(z - z_0)**(n-1) (same R)
Termwise Integration: inside |z - z_0| < R, integral sum a_n*(z - z_0)**n dz -> C + sum a_n/(n+1)*(z - z_0)**(n+1) (same R)
Abel's Limit Theorem: if sum a_n converges, lim_(x->1-) sum a_n*x**n -> sum a_n
Taylor's Theorem: f(x) = sum_(n=0..inf) (f^(n)(c) / n!) * (x - c)**n (for analytic f within R)
Cauchy Product of Power Series: (sum a_n*x**n)*(sum b_n*x**n) -> sum_(n>=0) (sum_(k=0..n) a_k*b_(n-k))*x**n
Lagrange Inversion Theorem: y = f(x) with f(0)=0, f'(0)!=0 -> [y**n] f**(-1)(y) = (1/n) * [x**(n-1)] (x / f(x))**n
Cesaro Summability (C, 1): lim_(N->inf) (1/N)*sum_(n=0..N-1) s_n = S
Abel Summability: lim_(r->1-) sum_(n>=0) a_n*r**n = S
Borel Summability: integral(0..inf) e**(-t) * (sum_(n>=0) a_n*t**n / n!) dt = S
Euler Transform (alternating acceleration): sum_(n>=0) (-1)**n * a_n -> sum_(k>=0) (-1)**k * (Delta**k a_0) / 2**(k+1)
Euler-Maclaurin Summation: sum_(k=a+1..b) f(k) -> integral(a..b) f(x) dx + sum_(k=1..p) (B_k/k!)*(f^(k-1)(b) - f^(k-1)(a)) + R_p


Power, Taylor, and Maclaurin Series Table:

| expression | series expansion and radius of convergence |
|------------|--------------------------------------------|
| **Geometric and Binomial** | |
| 1 / (1 - x) | sum_(n=0..inf) x**n, \|x\| < 1 |
| 1 / (1 + x) | sum_(n=0..inf) (-1)**n * x**n, \|x\| < 1 |
| 1 / (1 - x)**2 | sum_(n=1..inf) n * x**(n-1), \|x\| < 1 |
| 1 / (1 - x)**(k+1) | sum_(n=0..inf) C(n + k, k) * x**n, \|x\| < 1 |
| (1 + x)**alpha (Newton Binomial) | sum_(n=0..inf) C(alpha, n) * x**n, \|x\| < 1 (all x if alpha in N) |
| 1 / sqrt(1 - x) | sum_(n=0..inf) C(2n, n) / 4**n * x**n, \|x\| < 1 |
| sqrt(1 + x) | sum_(n=0..inf) (-1)**n * C(2n, n) / ((1 - 2*n)*4**n) * x**n, \|x\| <= 1 |
| **Exponentials and Logarithms** | |
| e**x | sum_(n=0..inf) x**n / n!, all x in C |
| e**(-x**2) | sum_(n=0..inf) (-1)**n * x**(2n) / n!, all x in C |
| a**x | sum_(n=0..inf) (x * ln(a))**n / n!, all x in C |
| ln(1 + x) | sum_(n=1..inf) (-1)**(n-1) * x**n / n, -1 < x <= 1 |
| -ln(1 - x) | sum_(n=1..inf) x**n / n, -1 <= x < 1 |
| ln((1 + x) / (1 - x)) | 2 * sum_(n=0..inf) x**(2n + 1) / (2n + 1), \|x\| < 1 |
| **Trigonometric and Inverse Trigonometric** | |
| sin(x) | sum_(n=0..inf) (-1)**n * x**(2n + 1) / (2n + 1)!, all x in C |
| cos(x) | sum_(n=0..inf) (-1)**n * x**(2n) / (2n)!, all x in C |
| tan(x) | sum_(n=1..inf) (-1)**(n-1) * 2**(2n)*(2**(2n) - 1)*B_(2n) / (2n)! * x**(2n - 1), \|x\| < pi/2 |
| sec(x) | sum_(n=0..inf) (-1)**n * E_(2n) / (2n)! * x**(2n), \|x\| < pi/2 |
| asin(x) | sum_(n=0..inf) C(2n, n) / (4**n * (2n + 1)) * x**(2n + 1), \|x\| <= 1 |
| atan(x) | sum_(n=0..inf) (-1)**n * x**(2n + 1) / (2n + 1), \|x\| <= 1 |
| **Hyperbolic and Special Functions** | |
| sinh(x) | sum_(n=0..inf) x**(2n + 1) / (2n + 1)!, all x in C |
| cosh(x) | sum_(n=0..inf) x**(2n) / (2n)!, all x in C |
| tanh(x) | sum_(n=1..inf) 2**(2n)*(2**(2n) - 1)*B_(2n) / (2n)! * x**(2n - 1), \|x\| < pi/2 |
| asinh(x) | sum_(n=0..inf) (-1)**n * C(2n, n) / (4**n * (2n + 1)) * x**(2n + 1), \|x\| <= 1 |
| atanh(x) | sum_(n=0..inf) x**(2n + 1) / (2n + 1), \|x\| < 1 |
| erf(x) | (2/sqrt(pi)) * sum_(n=0..inf) (-1)**n * x**(2n + 1) / (n! * (2n + 1)), all x in C |
| Si(x) | sum_(n=0..inf) (-1)**n * x**(2n + 1) / ((2n + 1) * (2n + 1)!), all x in C |
| Li_s(z) (Polylogarithm) | sum_(n=1..inf) z**n / n**s, \|z\| < 1 |
| W_0(x) (Lambert W) | sum_(n=1..inf) (-n)**(n-1) / n! * x**n, \|x\| < 1/e |
| J_nu(x) (Bessel 1st kind) | sum_(m=0..inf) (-1)**m / (m! * Gamma(m + nu + 1)) * (x/2)**(2m + nu), all x |
| I_nu(x) (Modified Bessel) | sum_(m=0..inf) 1 / (m! * Gamma(m + nu + 1)) * (x/2)**(2m + nu), all x |

==================== LAURENT, FOURIER, ORTHOGONAL, AND ASYMPTOTIC SERIES ====================

Complex, Spectral & Asymptotic Series Rules:

Laurent Series: f(z) = sum_(n=-inf..inf) c_n*(z - z_0)**n, c_n = (1/(2*pi*i)) * oint_C f(w)/(w - z_0)**(n+1) dw on r_1 < |z - z_0| < r_2
Fourier Series (Trigonometric, period 2*L): f(x) ~ a_0/2 + sum_(n>=1) (a_n*cos(n*pi*x/L) + b_n*sin(n*pi*x/L))
Fourier Series (Complex, period T): f(t) ~ sum_(n=-inf..inf) c_n * e**(i*n*w_0*t), c_n = (1/T)*integral(0..T) f(t)*e**(-i*n*w_0*t) dt
Parseval's Identity (Fourier Series): (1/T)*integral(0..T) |f(t)|**2 dt -> sum_(n=-inf..inf) |c_n|**2
Generalized Orthogonal Series: f(x) ~ sum_(n>=0) (<f, phi_n>_w / ||phi_n||_w**2) * phi_n(x)
Poincare Asymptotic Series: f(x) ~ sum_(n>=0) a_n*x**(-n) iff |f(x) - sum_(n=0..N) a_n*x**(-n)| = O(x**(-N-1)) as x -> inf

Laurent, Fourier, and Asymptotic Series Table:

| expression | series expansion |
|------------|------------------|
| e**(1/z) (essential singularity at 0) | sum_(n=0..inf) 1 / (n! * z**n), \|z\| > 0 |
| 1 / (z*(z - 1)) on 0 < \|z\| < 1 | -sum_(n=-1..inf) z**n |
| 1 / (z*(z - 1)) on \|z\| > 1 | sum_(n=2..inf) z**(-n) |
| Square wave (odd, period 2*pi, +-1) | (4/pi) * sum_(k=0..inf) sin((2k + 1)*x) / (2k + 1) |
| Triangle wave (even, period 2*pi) | (8/pi**2) * sum_(k=0..inf) (-1)**k * sin((2k + 1)*x) / (2k + 1)**2 (or cos) |
| Sawtooth wave (x on (-pi, pi)) | 2 * sum_(n=1..inf) (-1)**(n+1) * sin(n*x) / n |
| x**2 on [-pi, pi] (Fourier) | pi**2/3 + 4 * sum_(n=1..inf) (-1)**n * cos(n*x) / n**2 |
| erfc(x) asymptotic (x -> +inf) | (e**(-x**2) / (sqrt(pi)*x)) * sum_(n=0..N) (-1)**n * (2n - 1)!! / (2*x**2)**n |
| ln(Gamma(x)) Stirling asymptotic (x -> +inf) | (x - 1/2)*ln(x) - x + (1/2)*ln(2*pi) + sum_(k=1..N) B_(2k) / (2k*(2k-1)*x**(2k-1)) |
| Ei(x) asymptotic (x -> +inf) | (e**x / x) * sum_(n=0..N) n! / x**n |

==================== DIRICHLET, HYPERGEOMETRIC, Q-SERIES, MATRIX, AND STOCHASTIC SERIES ====================

Advanced Series Rules & Expansions:

| expression | series expansion |
|------------|------------------|
| Riemann zeta(s) (Dirichlet) | sum_(n=1..inf) n**(-s), Re(s) > 1 |
| 1 / zeta(s) (Mobius Dirichlet) | sum_(n=1..inf) mu(n) * n**(-s), Re(s) > 1 |
| -zeta'(s) / zeta(s) (Von Mangoldt) | sum_(n=1..inf) Lambda(n) * n**(-s), Re(s) > 1 |
| Dirichlet L(s, chi) | sum_(n=1..inf) chi(n) * n**(-s) |
| Lambert series sum a_n*x**n/(1 - x**n) | sum_(m=1..inf) (sum_(d\|m) a_d) * x**m |
| Eisenstein series G_(2k)(tau) | 2*zeta(2k) + (2*(2*pi*i)**(2k)/(2k-1)!) * sum_(n>=1) sigma_(2k-1)(n) * q**n |
| Generalized Hypergeometric _pF_q(a; b; z) | sum_(n=0..inf) (prod_(i=1..p) (a_i)_n / prod_(j=1..q) (b_j)_n) * z**n / n! |
| Basic q-Hypergeometric _r phi_s | sum_(n=0..inf) (prod (a_i;q)_n / prod (b_j;q)_n) * ((-1)**n*q**(n*(n-1)/2))**(1+s-r) * z**n / (q;q)_n |
| Jacobi Triple Product | prod_(n>=1) (1 - q**(2n))*(1 + q**(2n-1)*z)*(1 + q**(2n-1)/z) = sum_(n=-inf..inf) q**(n**2) * z**n |
| Euler Pentagonal Number Theorem | prod_(n>=1) (1 - q**n) = sum_(k=-inf..inf) (-1)**k * q**(k*(3*k - 1)/2) |
| Neumann Operator Series (\|\|T\|\| < 1) | (I - T)**(-1) = sum_(n=0..inf) T**n |
| Matrix Exponential Series | e**A = sum_(n=0..inf) A**n / n! |
| Dyson Time-Ordered Series | I + sum_(n=1..inf) integral(t0..t) dt1 ... integral(t0..t_(n-1)) H(t1)...H(tn) dtn |
| Euler's Continued Fraction for Series | a_0 + a_0*a_1 + a_0*a_1*a_2 + ... = a_0 / (1 - a_1/(1 + a_1 - a_2/(1 + a_2 - ...))) |
| Karhunen-Loeve Stochastic Series | X(t) = sum_(k=1..inf) sqrt(lambda_k) * Z_k * phi_k(t) (orthogonal in L**2) |
| Wiener-Ito Chaos Expansion | F = sum_(n=0..inf) I_n(f_n) (orthogonal Hermite chaos in L**2(W)) |
| Volterra Nonlinear System Series | y(t) = y_0 + sum_(n=1..inf) integral h_n(tau_1..tau_n) * prod u(t - tau_i) dtau |

==================== CONVERGENCE THEORY AND TESTS ====================


Convergence Tests and Theorems:

Definition of Convergence: sum_(n>=1) a_n converges iff the partial sums S_N = sum_(n=1..N) a_n have a finite limit; the Cauchy criterion: for every eps > 0 there is N with |sum_(k=m+1..n) a_k| < eps for all n > m >= N
n-th Term (Divergence) Test: if lim a_n != 0 (or does not exist) then sum a_n diverges; lim a_n = 0 is necessary but not sufficient (harmonic series)
Absolute vs Conditional Convergence: sum a_n converges absolutely if sum |a_n| converges (then sum a_n converges, and |sum a_n| <= sum |a_n|); conditionally if sum a_n converges but sum |a_n| diverges
Geometric Series Test: sum r**n converges iff |r| < 1, with sum_(n>=0) r**n = 1/(1 - r); partial sums (1 - r**(N+1))/(1 - r)
Comparison Test: if 0 <= a_n <= b_n eventually: sum b_n converges -> sum a_n converges; sum a_n diverges -> sum b_n diverges
Limit Comparison Test: a_n, b_n > 0 and lim a_n/b_n = L in (0, inf): sum a_n and sum b_n converge or diverge together; if L = 0 and sum b_n converges then sum a_n converges; if L = inf and sum b_n diverges then sum a_n diverges
Ratio Test (d'Alembert): L = lim |a_(n+1)/a_n|: L < 1 -> absolutely convergent; L > 1 (or = inf) -> divergent; L = 1 inconclusive; general form with limsup/liminf: limsup < 1 converges, liminf > 1 diverges
Root Test (Cauchy): L = limsup |a_n|**(1/n): L < 1 -> absolutely convergent; L > 1 -> divergent; L = 1 inconclusive; stronger than the ratio test: liminf |a_(n+1)/a_n| <= liminf |a_n|**(1/n) <= limsup |a_n|**(1/n) <= limsup |a_(n+1)/a_n|
Integral Test (Maclaurin-Cauchy): f >= 0 decreasing on [1, inf), a_n = f(n): sum a_n converges iff integral(1..inf) f(x) dx converges; remainder bounds integral(N+1..inf) f <= sum_(n>N) a_n <= integral(N..inf) f; Euler constant gamma = lim (sum_(k=1..N) 1/k - ln N)
Cauchy Condensation Test: a_n >= 0 decreasing: sum_(n>=1) a_n converges iff sum_(k>=0) 2**k * a_(2**k) converges; yields p-series and Bertrand series results
p-Series Test: sum_(n>=1) 1/n**p converges iff p > 1 (sum = zeta(p)); sum_(n>=1) 1/n diverges (harmonic), H_N = ln N + gamma + O(1/N)
Bertrand Series Test: sum_(n>=2) 1/(n**p * (ln n)**q) converges iff p > 1, or p = 1 and q > 1; extended: sum 1/(n ln n (ln ln n)**q) converges iff q > 1, and iterated logarithm series likewise
Raabe's Test (Raabe-Duhamel): a_n > 0, R = lim n*(a_n/a_(n+1) - 1): R > 1 -> converges; R < 1 -> diverges; R = 1 inconclusive
Bertrand's Ratio Test: a_n > 0, B = lim ln(n)*(n*(a_n/a_(n+1) - 1) - 1): B > 1 -> converges; B < 1 -> diverges; B = 1 inconclusive (applies when Raabe gives R = 1)
Gauss's Test: a_n/a_(n+1) = 1 + h/n + c_n/n**r with r > 1, c_n bounded: converges if h > 1, diverges if h <= 1
Kummer's Test: a_n > 0, p_n > 0 with sum 1/p_n divergent; K = lim (p_n*a_n/a_(n+1) - p_(n+1)): K > 0 -> converges; K < 0 -> diverges; p_n = 1 gives the ratio test, p_n = n gives Raabe's test, p_n = n ln n gives Bertrand's test
Abel-Pringsheim Theorem: if a_n >= 0, a_n decreasing, sum a_n converges, then lim n*a_n = 0
Leibniz (Alternating Series) Test: a_n >= 0, a_n decreasing to 0: sum (-1)**n a_n converges; error bound |S - S_N| <= a_(N+1) with the sign of the first omitted term
Dirichlet's Test: partial sums A_N = sum_(n<=N) a_n bounded and b_n decreasing to 0 (or of bounded variation with b_n -> 0): sum a_n*b_n converges
Abel's Test: sum a_n converges and (b_n) monotone and bounded: sum a_n*b_n converges
Summation by Parts (Abel Transformation): sum_(n=m..N) a_n*b_n = A_N*b_N - A_(m-1)*b_m - sum_(n=m..N-1) A_n*(b_(n+1) - b_n), A_n = sum_(k<=n) a_k
Cauchy-Hadamard Theorem: power series sum c_n*z**n has radius R with 1/R = limsup |c_n|**(1/n) = lim |c_(n+1)/c_n| (when this limit exists); convergence on |z| < R, divergence on |z| > R, boundary needs separate analysis
Abel's Theorem on Boundary Convergence: if sum c_n R**n converges (R radius), then lim_(x->R-) sum c_n x**n = sum c_n R**n (also non-tangentially in the complex disc)
Weierstrass M-Test: |f_n(x)| <= M_n on E with sum M_n < inf: sum f_n converges absolutely and uniformly on E
Uniform Convergence Tests (Dirichlet/Abel for functions): Dirichlet: partial sums of f_n uniformly bounded and g_n decreasing uniformly to 0; Abel: sum f_n uniformly convergent and g_n uniformly bounded monotone: then sum f_n*g_n converges uniformly
Term-by-Term Differentiation Theorem: if sum f_n converges at a point and sum f_n' converges uniformly on [a, b] then sum f_n converges uniformly and (sum f_n)' = sum f_n'
Term-by-Term Integration Theorem: if sum f_n converges uniformly on [a, b] (f_n continuous) then integral sum f_n = sum integral f_n; under dominated or monotone convergence also holds without uniformity (Fubini-Tonelli for series)
Riemann Rearrangement Theorem: if sum a_n converges conditionally then for every L in [-inf, inf] there is a rearrangement with sum = L; absolutely convergent series have all rearrangements equal (Dirichlet)
Dirichlet Rearrangement Theorem: absolutely convergent series: every rearrangement converges to the same sum; in particular sum_(n>=1) (-1)**(n-1)/n**2 may be freely rearranged
Rearrangement of the Alternating Harmonic Series: ln 2 = 1 - 1/2 + 1/3 - ...; the rearrangement taking p positive terms for each q negative ones sums to ln 2 + (1/2)*ln(p/q)
Cauchy Product Theorem (Mertens): if sum a_n converges absolutely and sum b_n converges (to A, B) then the Cauchy product c_n = sum_(k=0..n) a_k*b_(n-k) converges to A*B; if both converge only conditionally the product may diverge
Abel's Theorem on Cauchy Products: if sum a_n, sum b_n and their Cauchy product sum c_n all converge, then sum c_n = (sum a_n)*(sum b_n)
Cesaro Theorem on Cauchy Products: if sum a_n and sum b_n converge, their Cauchy product is (C,1) summable to the product of the sums
Cauchy Product Counterexample: a_n = b_n = (-1)**n/sqrt(n+1) converge by Leibniz but the Cauchy product has |c_n| >= 1 (diverges)
Pringsheim / Double Series Theorem: for a_(mn) >= 0: sum_m sum_n a_(mn) = sum_n sum_m a_(mn) (Tonelli), and sum over any enumeration agrees; for signed terms require sum |a_(mn)| < inf (Fubini)
Infinite Product Convergence: prod (1 + a_n) converges (to a nonzero limit) iff sum ln(1 + a_n) converges; absolutely convergent iff sum |a_n| < inf; prod (1 - 1/n**2) over n >= 2 = 1/2
Stolz-Cesaro Theorem: (b_n) strictly increasing to inf: lim a_n/b_n = lim (a_(n+1) - a_n)/(b_(n+1) - b_n) when the right limit exists; special case Cesaro mean: a_n -> L implies (a_1 + ... + a_n)/n -> L
Kronecker's Lemma: if sum a_n converges and 0 < b_n increases to inf then (1/b_N) sum_(n<=N) b_n*a_n -> 0
Cauchy's Condensation for Integrals vs Series: the series and integral tests agree for monotone f: sum f(n) and integral f(x) dx have the same convergence behavior
Condition for Conditional Convergence of sum sin(n*x)/n**p: converges for all real x if p > 0; converges absolutely iff p > 1; at x = 0 mod pi the series is identically 0
Dirichlet's Test Application (Trigonometric): sum_(n=1..N) cos(n*x) and sum sin(n*x) are bounded for x not in 2*pi*Z (by 1/|sin(x/2)|), so sum cos(n*x)/n**p, sum sin(n*x)/n**p converge for p > 0
Hardy's Test (Hardy-Littlewood) for Series: if a_n = O(1/n) and sum a_n is Abel summable to S then sum a_n converges to S (Tauberian)
Tauber's Theorem: if a_n = o(1/n) and lim_(x->1-) sum a_n*x**n = S then sum a_n = S
Schlomilch Condensation (general): a_n decreasing, positive, n_k increasing integers with bounded ratio of gaps: sum a_n and sum (n_(k+1) - n_k)*a_(n_k) converge together
Comparison with Integral for Remainder Estimate: for f decreasing: sum_(n=1..N) f(n) - integral(1..N) f(x) dx converges to a constant (Euler-Mascheroni type)
Rate Relation Between Ratio and Root Tests: ratio test limit L implies root test limit L; the root test can succeed when the ratio test fails (e.g., a_n = 2**(-n - (-1)**n))
Logarithmic Test: if L = lim ln(1/a_n)/ln n then L > 1 -> sum a_n converges, L < 1 -> diverges (a_n > 0)
Ermakoff's Test: f positive decreasing: if lim e**x * f(e**x)/f(x) = L then L < 1 -> sum f(n) converges, L > 1 -> diverges
Cauchy Criterion for Uniform Convergence: sum f_n converges uniformly on E iff sup_(x in E) |sum_(k=m+1..n) f_k(x)| -> 0 as m, n -> inf
Dini's Theorem for Series: if f_n >= 0 continuous on compact K and sum f_n converges pointwise to a continuous function, then the convergence is uniform
Comparison of Series Types: absolutely convergent => unconditionally convergent (every rearrangement) in R^n; in infinite dimensions Dvoretzky-Rogers: unconditional != absolute convergence
Cauchy Sequence Form of Telescoping Series: sum_(n=1..N) (b_n - b_(n+1)) = b_1 - b_(N+1); converges iff b_N has a limit, sum = b_1 - lim b_N
| series | behavior (convergence / sum) |
|---|---|
| **Basic series (convergence and sums)** | |
| sum_(n>=0) r**n | 1/(1 - r) for \|r\| < 1; diverges for \|r\| >= 1 |
| sum_(n>=1) 1/n | diverges (harmonic); H_N = ln N + gamma + 1/(2N) - 1/(12N**2) + ... |
| sum_(n>=1) 1/n**p | converges iff p > 1; value zeta(p) |
| sum_(n>=1) (-1)**(n-1)/n**p | converges absolutely iff p > 1; conditionally for 0 < p <= 1 (sum eta(p)); diverges for p <= 0 |
| sum_(n>=2) 1/(n*ln(n)**q) | converges iff q > 1 |
| sum_(n>=3) 1/(n*ln(n)*ln(ln(n))**q) | converges iff q > 1 |
| sum_(n>=2) 1/(n**p*ln(n)**q) | converges iff p > 1 or (p = 1 and q > 1) |
| sum_(n>=1) 1/(n*(n + 1)) | = 1 (telescoping: 1/n - 1/(n+1)) |
| sum_(n>=1) 1/(n*(n + 1)*(n + 2)) | = 1/4 |
| sum_(n>=1) 1/(n*(n + k)) | = H_k/k (k a positive integer) |
| sum_(n>=1) 1/(4*n**2 - 1) | = 1/2 |
| sum_(n>=1) 1/(n**2 - a**2) | = 1/(2*a**2) - pi*cot(pi*a)/(2*a) (a not integer) |
| sum_(n>=1) 1/(n**2 + a**2) | = (pi*a*coth(pi*a) - 1)/(2*a**2) (a != 0) |
| sum_(n>=1) (-1)**n/(n**2 + a**2) | = (pi*a*csch(pi*a) - 1)/(2*a**2) (a != 0) |
| sum_(n>=1) n*x**n | = x/(1 - x)**2 for \|x\| < 1 |
| sum_(n>=1) n**2*x**n | = x*(1 + x)/(1 - x)**3 for \|x\| < 1 |
| sum_(n>=1) n**3*x**n | = x*(1 + 4*x + x**2)/(1 - x)**4 for \|x\| < 1 |
| sum_(n>=0) x**n/n! | = e**x for all x |
| sum_(n>=1) n/2**n | = 2 |
| sum_(n>=1) n**2/2**n | = 6 |
| sum_(n>=1) n/3**n | = 3/4 |
| sum_(n>=0) (n + 1)/2**n | = 4 |
| sum_(n>=1) n/(n + 1)! | = 1 |
| sum_(n>=0) 1/n! | = e |
| sum_(n>=0) (-1)**n/n! | = 1/e |
| sum_(n>=1) 1/(n*2**n) | = ln 2 |
| sum_(n>=1) 1/(n*3**n) | = ln(3/2) |
| sum_(n>=1) (-1)**(n+1)/(n*2**n) | = ln(3/2) |
| **Series decided by the ratio test** | |
| sum n!/n**n | converges (ratio -> 1/e < 1) |
| sum n**n/n! | diverges (ratio -> e > 1) |
| sum n**k/a**n (a > 1) | converges for every fixed k |
| sum x**n/n! | converges absolutely for all x (ratio -> 0) |
| sum n!*x**n | radius 0: diverges for every x != 0 |
| sum C(2n, n)*x**n | radius 1/4 (ratio -> 4*\|x\|); diverges at x = 1/4 (terms ~ 1/sqrt(pi*n)) and at x = -1/4 conditionally converges (Leibniz), sum = 1/sqrt(2) |
| sum (n!)**2/(2n)! | converges (ratio -> 1/4) |
| sum (n!)**2 * 2**n/(2n)! | converges (ratio -> 2/4 = 1/2 < 1) |
| sum 2**n*n**2/(n**2 + 1)**n | converges (root -> 0) |
| sum (3n)!/((n!)**3*27**n) | diverges (ratio -> 1; terms ~ sqrt(3)/(2*pi*n)) |
| sum 2**n*n!/n**n | converges (ratio -> 2/e < 1) |
| sum 3**n*n!/n**n | diverges (ratio -> 3/e > 1) |
| **Series decided by the root test** | |
| sum (n/(n + 1))**(n**2) | converges (root -> 1/e) |
| sum (1 + 1/n)**(-n**2) | converges (root -> 1/e) |
| sum (1 - 1/n)**(n**2) | converges (root -> 1/e) |
| sum (n/(2n + 1))**n | converges (root -> 1/2) |
| sum (ln n)**(-n) | converges (root -> 0) |
| sum (1 + 1/n)**n/2**n | converges (root -> 1/2) |
| sum 2**(-n - (-1)**n) | converges by the root test (root -> 1/2); the ratio test is inconclusive |
| sum (arctan(n)/2)**n | converges (root -> pi/4 < 1) |
| sum (n**(1/n) - 1)**n | converges (root -> 0) |
| sum n**n/(2**n*n!) | diverges (ratio -> e/2 > 1) |
| **Series decided by comparison, limit comparison and integral tests** | |
| sum 1/(n**2 + 1) | converges (compare 1/n**2); sum = (pi*coth(pi) - 1)/2 |
| sum 1/(2n + 1) | diverges (limit comparison with 1/n) |
| sum sin(1/n) | diverges (limit comparison with 1/n) |
| sum (1 - cos(1/n)) | converges (~ 1/(2n**2)) |
| sum (e**(1/n) - 1 - 1/n) | converges (~ 1/(2n**2)) |
| sum (e**(1/n**2) - 1) | converges (~ 1/n**2) |
| sum (n**(1/n) - 1) | diverges (~ ln(n)/n) |
| sum ln(1 + 1/n) | diverges (partial sums ln(N + 1)) |
| sum (ln(1 + 1/n) - 1/n) | converges (~ -1/(2n**2)) |
| sum 1/(ln n) | diverges (> 1/n) |
| sum 1/(ln n)**(ln n) | converges (term = n**(-ln ln n), eventually < 1/n**2) |
| sum 1/n**(1 + 1/n) | diverges (limit comparison with 1/n: n**(-1/n) -> 1) |
| sum (sqrt(n + 1) - sqrt(n)) | diverges (~ 1/(2 sqrt(n))) |
| sum (sqrt(n + 1) - sqrt(n))/n | converges (~ 1/(2 n**(3/2))) |
| sum (sqrt(n + 1) - sqrt(n))*ln(n)/n | converges |
| sum n/(n**3 + 1) | converges (compare 1/n**2) |
| sum (ln n)/n**2 | converges (integral test) |
| sum_(n>=2) 1/(n*ln(n)**2) | converges (integral test: integral(2..inf) dx/(x*ln(x)**2) = 1/ln 2) |
| sum 1/(n*sqrt(ln n)) | diverges (integral test) |
| sum n*e**(-n**2) | converges (integral test) |
| sum e**(-sqrt(n)) | converges (integral test: integral e**(-sqrt(x)) dx = 2(sqrt(x) + 1) e**(-sqrt(x))) |
| sum a**(ln n) (a > 0) | = sum n**(ln a): converges iff a < 1/e |
| sum 1/(n**p*(ln n)**q) | Bertrand classification above |
| sum (1 - n*sin(1/n)) | converges (~ 1/(6 n**2)) |
| sum (arctan(n + 1) - arctan(n)) | converges (telescoping: pi/2 - arctan 1) |
| sum (a**(1/n) - 1) (a > 0, a != 1) | diverges (~ ln(a)/n) |
| sum (cosh(1/n) - 1) | converges (~ 1/(2n**2)) |
| sum tan(1/n**2) | converges (~ 1/n**2) |
| sum 1/(n**2*sin(1/n)) | diverges (~ 1/n) |
| sum ((n + 1)/n)**(n)/n**2 | converges (term ~ e/n**2) |
| sum 1/p over primes p | diverges (Euler; sum_(p<=x) 1/p = ln ln x + M + o(1), M = 0.2614972128...) |
| sum 1/(n*ln n*ln ln n) | diverges (integral = ln ln ln n) |

==================== POWER SERIES, TAYLOR AND MACLAURIN EXPANSIONS WITH RADII OF CONVERGENCE ====================


Elementary Functions: General Terms:

| function | Maclaurin series (general term) and radius of convergence |
|---|---|
| **Geometric, binomial and algebraic** | |
| 1 / (1 - x)**3 | sum_(n>=0) C(n + 2, 2)*x**n, \|x\| < 1 |
| 1 / (1 - x)**m | sum_(n>=0) C(n + m - 1, m - 1)*x**n (shown for m = 4), \|x\| < 1 |
| (1 + x)**(1/3) | sum_(n>=0) C(1/3, n)*x**n = 1 + x/3 - x**2/9 + 5*x**3/81 - ..., \|x\| <= 1 |
| (1 + x)**(-1/2) | sum_(n>=0) (-1)**n*C(2n, n)*x**n/4**n, \|x\| < 1 (converges at x = 1) |
| (1 - x)**(-3/2) | sum_(n>=0) (2n + 1)*C(2n, n)*x**n/4**n, \|x\| < 1 |
| sqrt(1 - x) | 1 - sum_(n>=1) C(2n, n)*x**n/((2n - 1)*4**n), \|x\| <= 1 |
| 1 / sqrt(1 - 4*x) | sum_(n>=0) C(2n, n)*x**n, \|x\| < 1/4 |
| (1 - sqrt(1 - 4*x))/(2*x) (Catalan generating function) | sum_(n>=0) C(2n, n)/(n + 1)*x**n = 1 + x + 2*x**2 + 5*x**3 + 14*x**4 + ..., \|x\| <= 1/4 |
| sqrt(1 - 4*x) | 1 - 2*sum_(n>=1) C(2n - 2, n - 1)/n*x**n, \|x\| <= 1/4 |
| 1 / (sqrt(1 - 4*x))*((1 - sqrt(1 - 4*x))/(2*x))**2 | sum_(n>=0) C(2n + 2, n)*x**n, \|x\| < 1/4 |
| 1 / (1 - x - x**2) | sum_(n>=0) F_(n+1)*x**n, \|x\| < 1/phi = 0.6180... |
| x / (1 - x - x**2) | sum_(n>=0) F_n*x**n (Fibonacci), \|x\| < (sqrt(5) - 1)/2 |
| **Exponential and logarithmic** | |
| e**(a*x) (a = 3) | sum_(n>=0) a**n*x**n/n!, all x |
| a**x (a = 3) | sum_(n>=0) (ln a)**n*x**n/n!, all x |
| e**(x**2) | sum_(n>=0) x**(2n)/n!, all x |
| (e**x - 1)/x | sum_(n>=0) x**n/(n + 1)!, all x |
| (e**x - 1 - x)/x**2 | sum_(n>=0) x**n/(n + 2)!, all x |
| x*e**x | sum_(n>=1) x**n/(n - 1)!, all x |
| e**x/(1 - x) | sum_(n>=0) (sum_(k=0..n) 1/k!)*x**n, \|x\| < 1 |
| e**x*sin(x) | sum_(n>=0) 2**(n/2)*sin(n*pi/4)*x**n/n!, all x |
| e**x*cos(x) | sum_(n>=0) 2**(n/2)*cos(n*pi/4)*x**n/n!, all x |
| ln(1 + x) | sum_(n>=1) (-1)**(n+1)*x**n/n, -1 < x <= 1 |
| ln(1 - x) | -sum_(n>=1) x**n/n, -1 <= x < 1 |
| ln(1 + x**2) | sum_(n>=1) (-1)**(n+1)*x**(2n)/n, \|x\| <= 1 |
| ln(1 + x)/x | sum_(n>=0) (-1)**n*x**n/(n + 1), -1 < x <= 1 |
| -ln(1 - x)/x | sum_(n>=0) x**n/(n + 1), -1 <= x < 1 |
| ln(1 + x)/(1 + x) | sum_(n>=1) (-1)**(n+1)*H_n*x**n, \|x\| < 1 |
| -ln(1 - x)/(1 - x) | sum_(n>=1) H_n*x**n, \|x\| < 1 |
| ln(1 - x)**2 | 2*sum_(n>=2) H_(n-1)*x**n/n, \|x\| <= 1 |
| ln(1 + x)**2 | 2*sum_(n>=2) (-1)**n*H_(n-1)*x**n/n, -1 < x <= 1 |
| ln(1 - x**3) - ln(1 - x) | sum_(n>=1) c_n*x**n/n with c_n = 1 - 3*[3 divides n] (= ln(1 + x + x**2)), \|x\| < 1 |
| ln((1 + x)/(1 - x)) | 2*sum_(n>=0) x**(2n+1)/(2n + 1) = 2*atanh(x), \|x\| < 1 |
| ln(sqrt((1 + x)/(1 - x))) | sum_(n>=0) x**(2n+1)/(2n + 1), \|x\| < 1 |
| ln(1 + e**x) (softplus) | ln 2 + x/2 + sum_(n>=1) (2**(2n) - 1)*B_(2n)*x**(2n)/(2n*(2n)!) = ln 2 + x/2 + x**2/8 - x**4/192 + x**6/2880 - ..., \|x\| < pi |
| ln(cosh x) | sum_(n>=1) 2**(2n)*(2**(2n) - 1)*B_(2n)*x**(2n)/(2n*(2n)!) = x**2/2 - x**4/12 + x**6/45 - ..., \|x\| < pi/2 |
| ln(cos x) | -sum_(n>=1) 2**(2n-1)*(2**(2n) - 1)*\|B_(2n)\|*x**(2n)/(n*(2n)!) = -x**2/2 - x**4/12 - x**6/45 - ..., \|x\| < pi/2 |
| ln(sin(x)/x) | -sum_(n>=1) 2**(2n-1)*\|B_(2n)\|*x**(2n)/(n*(2n)!) = -x**2/6 - x**4/180 - x**6/2835 - ..., \|x\| < pi |
| ln(sinh(x)/x) | sum_(n>=1) 2**(2n-1)*B_(2n)*x**(2n)/(n*(2n)!) = x**2/6 - x**4/180 + x**6/2835 - ..., \|x\| < pi |
| **Trigonometric and hyperbolic (Bernoulli and Euler numbers)** | |
| sin(x)/x (sinc) | sum_(n>=0) (-1)**n*x**(2n)/(2n + 1)!, all x |
| (1 - cos x)/x**2 | sum_(n>=0) (-1)**n*x**(2n)/(2n + 2)!, all x |
| sin(x)**2 | sum_(n>=1) (-1)**(n+1)*2**(2n-1)*x**(2n)/(2n)!, all x |
| cos(x)**2 | 1 + sum_(n>=1) (-1)**n*2**(2n-1)*x**(2n)/(2n)!, all x |
| sin(x)**3 | sum_(n>=0) (-1)**n*(3 - 3**(2n+1))*x**(2n+1)/(4*(2n + 1)!) = (3*sin(x) - sin(3x))/4, all x |
| cos(x)**3 | sum_(n>=0) (-1)**n*(3 + 3**(2n))*x**(2n)/(4*(2n)!), all x |
| cos(x)*cosh(x) | sum_(n>=0) (-4)**n*x**(4n)/(4n)!, all x |
| sin(x)*sinh(x) | 2*sum_(n>=0) (-4)**n*x**(4n+2)/(4n + 2)!, all x |
| tan(x) | sum_(n>=1) (-1)**(n-1)*2**(2n)*(2**(2n) - 1)*B_(2n)*x**(2n-1)/(2n)! = x + x**3/3 + 2*x**5/15 + 17*x**7/315 + ..., \|x\| < pi/2 |
| cot(x) | 1/x + sum_(n>=1) (-1)**n*2**(2n)*B_(2n)*x**(2n-1)/(2n)! = 1/x - x/3 - x**3/45 - 2*x**5/945 - ..., 0 < \|x\| < pi |
| x*cot(x) | sum_(n>=0) (-1)**n*2**(2n)*B_(2n)*x**(2n)/(2n)!, \|x\| < pi |
| csc(x) | sum_(n>=0) (-1)**(n+1)*(2**(2n) - 2)*B_(2n)*x**(2n-1)/(2n)! = 1/x + x/6 + 7*x**3/360 + 31*x**5/15120 + ..., 0 < \|x\| < pi |
| x/sin(x) | sum_(n>=0) (-1)**(n+1)*(2**(2n) - 2)*B_(2n)*x**(2n)/(2n)!, \|x\| < pi |
| sec(x) | sum_(n>=0) (-1)**n*E_(2n)*x**(2n)/(2n)! = 1 + x**2/2 + 5*x**4/24 + 61*x**6/720 + ..., \|x\| < pi/2 |
| ln(sec(x) + tan(x)) (inverse Gudermannian) | sum_(n>=0) \|E_(2n)\|*x**(2n+1)/(2n + 1)! = x + x**3/6 + x**5/24 + 61*x**7/5040 + ..., \|x\| < pi/2 |
| 2*atan(tanh(x/2)) (Gudermannian gd(x)) | sum_(n>=0) E_(2n)*x**(2n+1)/(2n + 1)! = x - x**3/6 + x**5/24 - 61*x**7/5040 + ..., \|x\| < pi |
| tanh(x) | sum_(n>=1) 2**(2n)*(2**(2n) - 1)*B_(2n)*x**(2n-1)/(2n)! = x - x**3/3 + 2*x**5/15 - 17*x**7/315 + ..., \|x\| < pi/2 |
| coth(x) | sum_(n>=0) 2**(2n)*B_(2n)*x**(2n-1)/(2n)! = 1/x + x/3 - x**3/45 + 2*x**5/945 - ..., 0 < \|x\| < pi |
| x*coth(x) | sum_(n>=0) 2**(2n)*B_(2n)*x**(2n)/(2n)!, \|x\| < pi |
| sech(x) | sum_(n>=0) E_(2n)*x**(2n)/(2n)! = 1 - x**2/2 + 5*x**4/24 - 61*x**6/720 + ..., \|x\| < pi/2 |
| csch(x) | sum_(n>=0) (2 - 2**(2n))*B_(2n)*x**(2n-1)/(2n)! = 1/x - x/6 + 7*x**3/360 - ..., 0 < \|x\| < pi |
| x/(e**x - 1) (Bernoulli generating function) | sum_(n>=0) B_n*x**n/n! (B_1 = -1/2), \|x\| < 2*pi |
| x*e**x/(e**x - 1) | sum_(n>=0) (-1)**n*B_n*x**n/n! (= x + x/(e**x - 1)), \|x\| < 2*pi |
| 1/(1 + e**(-x)) (logistic sigmoid) | 1/2 + sum_(n>=1) (2**(2n) - 1)*B_(2n)*x**(2n-1)/(2n)! = 1/2 + x/4 - x**3/48 + x**5/480 - 17*x**7/80640 + ..., \|x\| < pi |
| tanh(x/2) | 2*sum_(n>=1) (2**(2n) - 1)*B_(2n)*x**(2n-1)/(2n)!, \|x\| < pi |
| atan(x) | sum_(n>=0) (-1)**n*x**(2n+1)/(2n + 1), \|x\| <= 1 |
| atan(x)/x | sum_(n>=0) (-1)**n*x**(2n)/(2n + 1), \|x\| <= 1 |
| atan(x)**2 | sum_(n>=1) (-1)**(n-1)*x**(2n)/n * (1 + 1/3 + ... + 1/(2n - 1)) = x**2 - 2*x**4/3 + 23*x**6/45 - ..., \|x\| <= 1 |
| atan(x)/(1 + x**2) | sum_(n>=0) (-1)**n*(1 + 1/3 + ... + 1/(2n + 1))*x**(2n+1), \|x\| < 1 |
| asin(x) | sum_(n>=0) C(2n, n)*x**(2n+1)/(4**n*(2n + 1)) = x + x**3/6 + 3*x**5/40 + 5*x**7/112 + ..., \|x\| <= 1 |
| acos(x) | pi/2 - sum_(n>=0) C(2n, n)*x**(2n+1)/(4**n*(2n + 1)), \|x\| <= 1 |
| asin(x)**2 | (1/2)*sum_(n>=1) (2x)**(2n)/(n**2*C(2n, n)) = x**2 + x**4/3 + 8*x**6/45 + ..., \|x\| <= 1 |
| asin(x)/sqrt(1 - x**2) | sum_(n>=0) 4**n*(n!)**2*x**(2n+1)/(2n + 1)! = x + 2*x**3/3 + 8*x**5/15 + ..., \|x\| < 1 |
| asinh(x) | sum_(n>=0) (-1)**n*C(2n, n)*x**(2n+1)/(4**n*(2n + 1)), \|x\| <= 1 |
| asinh(x)**2 | (1/2)*sum_(n>=1) (-1)**(n-1)*(2x)**(2n)/(n**2*C(2n, n)), \|x\| <= 1 |
| atanh(x) | sum_(n>=0) x**(2n+1)/(2n + 1), \|x\| < 1 |
| sqrt(1 + x**2) | sum_(n>=0) C(1/2, n)*x**(2n), \|x\| <= 1 |
| 1 / sqrt(1 + x**2) | sum_(n>=0) (-1)**n*C(2n, n)*x**(2n)/4**n, \|x\| < 1 |
| 1 / (1 + x**2) | sum_(n>=0) (-1)**n*x**(2n), \|x\| < 1 |
| x / (1 + x**2) | sum_(n>=0) (-1)**n*x**(2n+1), \|x\| < 1 |

Special Functions: Taylor Series with Radius of Convergence:

| function | series and radius |
|---|---|
| **Error function family and exponential integrals** | |
| erf(x) | (2/sqrt(pi))*sum_(n>=0) (-1)**n*x**(2n+1)/(n!*(2n + 1)), all x in C |
| erfc(x) | 1 - (2/sqrt(pi))*sum_(n>=0) (-1)**n*x**(2n+1)/(n!*(2n + 1)), all x in C |
| erfi(x) = -i*erf(i*x) | (2/sqrt(pi))*sum_(n>=0) x**(2n+1)/(n!*(2n + 1)), all x in C |
| e**(-x**2)*erfi(x)*sqrt(pi)/2 (Dawson function F(x)) | sum_(n>=0) (-1)**n*2**n*x**(2n+1)/(2n + 1)!!, all x |
| integral(0..x) e**(-t**2) dt | sum_(n>=0) (-1)**n*x**(2n+1)/(n!*(2n + 1)), all x |
| Si(x) = integral(0..x) sin(t)/t dt | sum_(n>=0) (-1)**n*x**(2n+1)/((2n + 1)*(2n + 1)!), all x |
| Shi(x) = integral(0..x) sinh(t)/t dt | sum_(n>=0) x**(2n+1)/((2n + 1)*(2n + 1)!), all x |
| Ci(x) - gamma - ln(x) | Ci(x) = gamma + ln(x) + sum_(n>=1) (-1)**n*x**(2n)/(2n*(2n)!), x > 0 (entire apart from ln) |
| Chi(x) - gamma - ln(x) | Chi(x) = gamma + ln(x) + sum_(n>=1) x**(2n)/(2n*(2n)!), x > 0 |
| Ei(x) - gamma - ln\|x\| | Ei(x) = gamma + ln(\|x\|) + sum_(n>=1) x**n/(n*n!), x != 0 real (principal value) |
| E1(x) + gamma + ln(x) | E1(x) = -gamma - ln(x) - sum_(n>=1) (-x)**n/(n*n!), \|arg x\| < pi |
| li(x) = Ei(ln x) near x = 1 (u = ln x) | li(x) = gamma + ln(\|ln x\|) + sum_(n>=1) (ln x)**n/(n*n!), x > 0, x != 1 |
| S(x) = integral(0..x) sin(pi*t**2/2) dt (Fresnel) | sum_(n>=0) (-1)**n*(pi/2)**(2n+1)*x**(4n+3)/((2n + 1)!*(4n + 3)), all x |
| C(x) = integral(0..x) cos(pi*t**2/2) dt (Fresnel) | sum_(n>=0) (-1)**n*(pi/2)**(2n)*x**(4n+1)/((2n)!*(4n + 1)), all x |
| **Gamma function, digamma, and zeta** | |
| 1/Gamma(z) | sum_(k>=1) c_k*z**k, entire function: c_1 = 1, c_2 = gamma = 0.5772156649015, c_3 = -0.6558780715203, c_4 = -0.0420026350341, c_5 = 0.1665386113823, c_6 = -0.0421977345555, c_7 = -0.0096219715279, c_8 = 0.0072189432467 |
| Gamma(1 + z) | sum_(k>=0) g_k*z**k, \|z\| < 1: g_0 = 1, g_1 = -gamma, g_2 = 0.9890559953280, g_3 = -0.9074790760809, g_4 = 0.9817280868344, g_5 = -0.9819950689031 |
| ln(Gamma(1 + z)) | -gamma*z + sum_(k>=2) zeta(k)*(-z)**k/k, \|z\| < 1 |
| ln(Gamma(1 + z)) + ln(Gamma(1 - z)) | ln(pi*z/sin(pi*z)) = sum_(k>=1) zeta(2k)*z**(2k)/k, \|z\| < 1 |
| psi(1 + z) (digamma) | -gamma + sum_(k>=2) (-1)**k*zeta(k)*z**(k-1), \|z\| < 1 |
| psi'(1 + z) (trigamma) | sum_(k>=2) (-1)**k*(k - 1)*zeta(k)*z**(k-2), \|z\| < 1 |
| psi(1 + z) - psi(1) | sum_(k>=2) (-1)**k*zeta(k)*z**(k-1) = zeta(2)*z - zeta(3)*z**2 + zeta(4)*z**3 - ..., \|z\| < 1 |
| psi(z) near z = 0 | -1/z - gamma + zeta(2)*z - zeta(3)*z**2 + ..., 0 < \|z\| < 1 |
| Gamma(z) near z = 0 (Laurent) | 1/z - gamma + (gamma**2/2 + pi**2/12)*z - ..., 0 < \|z\| < 1 |
| Gamma(z) near z = -n (Laurent) | (-1)**n/n! * (1/(z + n) + psi(n + 1) + O(z + n)) |
| zeta(s) near s = 1 (Laurent, Stieltjes constants) | 1/(s - 1) + sum_(n>=0) (-1)**n*gamma_n*(s - 1)**n/n!, gamma_0 = 0.5772156649, gamma_1 = -0.0728158455, gamma_2 = -0.0096903632, gamma_3 = 0.0020538344, gamma_4 = 0.0023253701; 0 < \|s - 1\| < inf (zeta - 1/(s-1) entire) |
| zeta(s) at s = 0 (Taylor) | zeta(0) = -1/2, zeta'(0) = -ln(2*pi)/2 |
| Gamma(z) via Weierstrass product | 1/Gamma(z) = z*e**(gamma*z)*prod_(n>=1) (1 + z/n)*e**(-z/n), all z |
| Gamma(z) via Euler product | Gamma(z) = (1/z)*prod_(n>=1) (1 + 1/n)**z/(1 + z/n), z not in {0, -1, -2, ...} |
| Gamma(z) via Gauss limit | Gamma(z) = lim_(n->inf) n!*n**z/(z*(z + 1)*...*(z + n)), z not in {0, -1, -2, ...} |
| **Bessel functions** | |
| J_n(x) (integer n) | sum_(k>=0) (-1)**k*(x/2)**(2k+n)/(k!*(k + n)!), all x; J_n(x) = (1/pi) integral(0..pi) cos(n*t - x*sin(t)) dt |
| I_n(x) (integer n) | sum_(k>=0) (x/2)**(2k+n)/(k!*(k + n)!), all x; I_n(x) = (1/pi) integral(0..pi) e**(x*cos(t))*cos(n*t) dt |
| J_nu(x) (general order) | sum_(k>=0) (-1)**k*(x/2)**(2k+nu)/(k!*Gamma(k + nu + 1)), x > 0 (x**nu times an entire function of x**2) |
| I_nu(x) (general order) | sum_(k>=0) (x/2)**(2k+nu)/(k!*Gamma(k + nu + 1)), x > 0 (x**nu times an entire function of x**2) |
| J_0(x) | 1 - x**2/4 + x**4/64 - x**6/2304 + ..., all x |
| J_1(x) | x/2 - x**3/16 + x**5/384 - ..., all x; J_1 = -J_0' |
| J_(1/2)(x) and J_(-1/2)(x) | sqrt(2/(pi*x))*sin(x) and sqrt(2/(pi*x))*cos(x) |
| J_(3/2)(x) | sqrt(2/(pi*x))*(sin(x)/x - cos(x)) |
| I_(1/2)(x) and I_(-1/2)(x) | sqrt(2/(pi*x))*sinh(x) and sqrt(2/(pi*x))*cosh(x) |
| Y_0(x) | (2/pi)*(ln(x/2) + gamma)*J_0(x) + (2/pi)*sum_(k>=1) (-1)**(k+1)*H_k*(x/2)**(2k)/(k!)**2, x > 0 |
| Y_1(x) | -2/(pi*x) + (2/pi)*ln(x/2)*J_1(x) - (1/pi)*sum_(k>=0) (-1)**k*(psi(k + 1) + psi(k + 2))*(x/2)**(2k+1)/(k!*(k + 1)!), x > 0 |
| Y_n(x) (integer n >= 0) | -(1/pi)*sum_(k=0..n-1) (n - k - 1)!/k! * (x/2)**(2k-n) + (2/pi)*ln(x/2)*J_n(x) - (1/pi)*sum_(k>=0) (psi(k + 1) + psi(n + k + 1))*(-1)**k*(x/2)**(2k+n)/(k!*(n + k)!) |
| Y_nu(x) | (J_nu(x)*cos(nu*pi) - J_(-nu)(x))/sin(nu*pi), nu not an integer |
| K_0(x) | -(ln(x/2) + gamma)*I_0(x) + sum_(k>=1) H_k*(x/2)**(2k)/(k!)**2, x > 0; K_0(x) = integral(0..inf) e**(-x*cosh t) dt |
| K_nu(x) | (pi/2)*(I_(-nu)(x) - I_nu(x))/sin(nu*pi), nu not an integer; K_n by the limit nu -> n |
| K_1(x) | 1/x + ln(x/2)*I_1(x) - (1/2)*sum_(k>=0) (psi(k + 1) + psi(k + 2))*(x/2)**(2k+1)/(k!*(k + 1)!), x > 0 |
| Bessel generating function | e**((x/2)*(t - 1/t)) = sum_(n=-inf..inf) J_n(x)*t**n, t != 0, all x |
| Jacobi-Anger Expansion | e**(i*x*sin(theta)) = sum_(n=-inf..inf) J_n(x)*e**(i*n*theta); e**(i*x*cos(theta)) = sum_(n=-inf..inf) i**n*J_n(x)*e**(i*n*theta) |
| cos(x*sin(theta)) and sin(x*sin(theta)) | J_0(x) + 2*sum_(k>=1) J_(2k)(x)*cos(2k*theta) and 2*sum_(k>=0) J_(2k+1)(x)*sin((2k + 1)*theta) |
| cos(x*cos(theta)) and sin(x*cos(theta)) | J_0(x) + 2*sum_(k>=1) (-1)**k*J_(2k)(x)*cos(2k*theta) and 2*sum_(k>=0) (-1)**k*J_(2k+1)(x)*cos((2k + 1)*theta) |
| e**(x*cos(theta)) (modified) | I_0(x) + 2*sum_(n>=1) I_n(x)*cos(n*theta) |
| Neumann Series of 1 | 1 = J_0(x) + 2*sum_(k>=1) J_(2k)(x), all x |
| Neumann Series of cos and sin | cos(x) = J_0(x) + 2*sum_(k>=1) (-1)**k*J_(2k)(x); sin(x) = 2*sum_(k>=0) (-1)**k*J_(2k+1)(x) |
| Neumann Series of x | x = 2*sum_(k>=0) (2k + 1)*J_(2k+1)(x) |
| Bessel Addition Theorem (Graf, integer order) | J_n(x + y) = sum_(k=-inf..inf) J_k(x)*J_(n-k)(y) |
| Sum of Squares | J_0(x)**2 + 2*sum_(n>=1) J_n(x)**2 = 1, all x |
| Bessel Parseval / Lommel | sum_(n=-inf..inf) J_n(x)**2 = 1; sum_(n=-inf..inf) n*J_n(x)**2 = 0 |
| Product Series of Bessel Functions | J_mu(x)*J_nu(x) = sum_(k>=0) (-1)**k*Gamma(mu + nu + 2k + 1)*(x/2)**(mu+nu+2k)/(k!*Gamma(mu + k + 1)*Gamma(nu + k + 1)*Gamma(mu + nu + k + 1)) |
| Spherical Bessel j_0, j_1 | j_0(x) = sin(x)/x = sum (-1)**n*x**(2n)/(2n + 1)!; j_1(x) = sin(x)/x**2 - cos(x)/x = x/3 - x**3/30 + x**5/840 - ...; j_n(x) = sqrt(pi/(2x))*J_(n+1/2)(x) |
| Spherical Bessel j_n(x) series | j_n(x) = x**n/(2n + 1)!! * sum_(k>=0) (-x**2/2)**k/(k!*(2n + 3)(2n + 5)...(2n + 2k + 1)), all x |
| Rayleigh Plane Wave Expansion | e**(i*k*r*cos(gamma)) = sum_(l>=0) (2l + 1)*i**l*j_l(k*r)*P_l(cos(gamma)) |
| Bessel Zero Asymptotics (McMahon) | j_(nu,k) ~ beta - (4nu**2 - 1)/(8*beta) - ..., beta = (k + nu/2 - 1/4)*pi, k -> inf |
| Bessel Large-x (Hankel) Expansion | J_nu(x) ~ sqrt(2/(pi*x))*(P(nu, x)*cos(chi) - Q(nu, x)*sin(chi)), chi = x - nu*pi/2 - pi/4, P ~ 1 - (mu-1)(mu-9)/(2!(8x)**2) + ..., Q ~ (mu-1)/(8x) - ..., mu = 4nu**2 |
| Modified Bessel Large-x Expansion | I_nu(x) ~ e**x/sqrt(2*pi*x)*(1 - (mu - 1)/(8x) + (mu - 1)(mu - 9)/(2!(8x)**2) - ...), K_nu(x) ~ sqrt(pi/(2x))*e**(-x)*(1 + (mu - 1)/(8x) + (mu - 1)(mu - 9)/(2!(8x)**2) + ...), mu = 4*nu**2, x -> +inf |
| Fourier-Bessel Series | f(x) = sum_(k>=1) c_k*J_nu(alpha_k*x/a) on 0 < x < a, c_k = 2/(a**2*J_(nu+1)(alpha_k)**2) * integral(0..a) x*f(x)*J_nu(alpha_k*x/a) dx, J_nu(alpha_k) = 0 (nu > -1) |
| Dini Series | f(x) = sum_k c_k*J_nu(lambda_k*x) with lambda_k the positive roots of H*J_nu(lambda*a) + lambda*J_nu'(lambda*a) = 0 (Robin boundary condition, H a constant), c_k = integral x*f*J_nu dx/norm_k |
| **Airy, elliptic, polylogarithm, Lambert W** | |
| Airy Ai(x) | c_1*f(x) - c_2*g(x), f = 1 + x**3/6 + x**6/180 + x**9/12960 + ..., g = x + x**4/12 + x**7/504 + x**10/45360 + ...; coefficients a_(k+3) = a_k/((k + 3)*(k + 2)) for y'' = x*y; c_1 = Ai(0) = 3**(-2/3)/Gamma(2/3) = 0.3550280539, c_2 = -Ai'(0) = 3**(-1/3)/Gamma(1/3) = 0.2588194038; all x |
| Airy Bi(x) | sqrt(3)*(c_1*f(x) + c_2*g(x)), all x; Bi(0) = 3**(-1/6)/Gamma(2/3) = 0.6149266274 |
| Airy Ai(x) Integral Form | Ai(x) = (1/pi)*integral(0..inf) cos(t**3/3 + x*t) dt, all real x |
| Airy Ai(x) Large-x Asymptotic | Ai(x) ~ e**(-zeta)/(2*sqrt(pi)*x**(1/4)) * sum_(k>=0) (-1)**k*u_k/zeta**k, zeta = (2/3)*x**(3/2), u_0 = 1, u_1 = 5/72, u_k = Gamma(3k + 1/2)/(54**k*k!*Gamma(k + 1/2)), x -> +inf |
| Airy Ai(-x) Oscillatory Asymptotic | Ai(-x) ~ (1/(sqrt(pi)*x**(1/4)))*(sin(zeta + pi/4)*sum_(k>=0) (-1)**k*u_(2k)/zeta**(2k) - cos(zeta + pi/4)*sum_(k>=0) (-1)**k*u_(2k+1)/zeta**(2k+1)), zeta = (2/3)*x**(3/2), x -> +inf |
| Complete Elliptic Integral K(k) | (pi/2)*sum_(n>=0) [ (2n)!/(2**(2n)*(n!)**2) ]**2*k**(2n) = (pi/2)*2F1(1/2, 1/2; 1; k**2) = (pi/2)*(1 + k**2/4 + 9*k**4/64 + 25*k**6/256 + ...), \|k\| < 1 |
| Complete Elliptic Integral E(k) | (pi/2)*sum_(n>=0) [ (2n)!/(2**(2n)*(n!)**2) ]**2*k**(2n)/(1 - 2n) = (pi/2)*2F1(-1/2, 1/2; 1; k**2) = (pi/2)*(1 - k**2/4 - 3*k**4/64 - 5*k**6/256 - ...), \|k\| < 1 |
| K(k) via AGM | K(k) = pi/(2*AGM(1, sqrt(1 - k**2))), 0 <= k < 1 |
| K(k) near k = 1 | K(k) = ln(4/k') + (1/4)*(ln(4/k') - 1)*k'**2 + ..., k' = sqrt(1 - k**2) -> 0 |
| Nome and Elliptic Modulus | q = exp(-pi*K'(k)/K(k)) = m/16 + 8*(m/16)**2 + 84*(m/16)**3 + 992*(m/16)**4 + ..., m = k**2 |
| Elliptic Integral K via Theta | K(k) = (pi/2)*theta_3(q)**2, k = theta_2(q)**2/theta_3(q)**2, k' = theta_4(q)**2/theta_3(q)**2, with nome q |
| Incomplete Elliptic Integral F(phi, k) | sum_(n>=0) (C(2n, n)/4**n)*k**(2n)*integral(0..phi) sin(t)**(2n) dt; F(phi, k) = integral(0..phi) dt/sqrt(1 - k**2*sin(t)**2), \|k\| < 1 |
| Complete Elliptic Integral Legendre Relation | E*K' + E'*K - K*K' = pi/2 (E = E(k), E' = E(k'), K' = K(k')) |
| Polylogarithm Li_s(z) | sum_(n>=1) z**n/n**s, \|z\| < 1 (analytic continuation to C minus [1, inf)); Li_1(z) = -ln(1 - z), Li_0(z) = z/(1 - z), Li_(-1)(z) = z/(1 - z)**2 |
| Li_(-n)(z) (negative integer order) | (z*d/dz)**n (z/(1 - z)) = sum_(k=0..n) k!*S(n + 1, k + 1)*(z/(1 - z))**(k+1) = z*A_n(z)/(1 - z)**(n+1) with Eulerian polynomial A_n, \|z\| < 1 |
| Li_(-2)(z) and Li_(-3)(z) | z*(1 + z)/(1 - z)**3 and z*(1 + 4z + z**2)/(1 - z)**4 |
| Dilogarithm Li_2(x) integral form | -integral(0..x) ln(1 - t)/t dt = sum_(n>=1) x**n/n**2, x <= 1 |
| Dilogarithm Special Values | Li_2(1) = pi**2/6, Li_2(-1) = -pi**2/12, Li_2(1/2) = pi**2/12 - ln(2)**2/2, Li_2(0) = 0 |
| Dilogarithm Golden-ratio Values | Li_2((3 - sqrt(5))/2) = pi**2/15 - ln((1 + sqrt(5))/2)**2; Li_2((sqrt(5) - 1)/2) = pi**2/10 - ln((1 + sqrt(5))/2)**2 |
| Dilogarithm Reflection | Li_2(x) + Li_2(1 - x) = pi**2/6 - ln(x)*ln(1 - x), 0 < x < 1 |
| Dilogarithm Inversion | Li_2(x) + Li_2(1/x) = -pi**2/6 - ln(-x)**2/2, x < 0 |
| Li_3(1/2) | 7*zeta(3)/8 - pi**2*ln(2)/12 + ln(2)**3/6 |
| Li_s(1) and Li_s(-1) | Li_s(1) = zeta(s) (Re s > 1); Li_s(-1) = -eta(s) = -(1 - 2**(1-s))*zeta(s) |
| Li_s(z) Duplication | Li_s(z) + Li_s(-z) = 2**(1-s)*Li_s(z**2) |
| Bose-Einstein / Fermi-Dirac Integrals | integral(0..inf) x**(s-1)/(e**x/z - 1) dx = Gamma(s)*Li_s(z); integral(0..inf) x**(s-1)/(e**x/z + 1) dx = -Gamma(s)*Li_s(-z) |
| Clausen Function | Cl_2(theta) = sum_(n>=1) sin(n*theta)/n**2 = Im Li_2(e**(i*theta)) = -integral(0..theta) ln(2*sin(t/2)) dt, Cl_2(pi/2) = G (Catalan) |
| Lerch Transcendent | Phi(z, s, a) = sum_(n>=0) z**n/(n + a)**s, \|z\| < 1 (or \|z\| = 1, Re s > 1); Phi(z, s, 1) = Li_s(z)/z; Phi(1, s, a) = zeta(s, a) |
| Hurwitz Zeta | zeta(s, a) = sum_(n>=0) (n + a)**(-s), Re s > 1, a > 0; zeta(s, 1) = zeta(s); zeta(-n, a) = -B_(n+1)(a)/(n + 1) |
| Hurwitz Zeta Sum Rules | sum_(k=0..q-1) zeta(s, a + k/q) = q**s*zeta(s, q*a); zeta(s, 1/2) = (2**s - 1)*zeta(s); zeta(s) = q**(-s)*sum_(r=1..q) zeta(s, r/q) |
| Lambert W_0(x) (principal branch) | sum_(n>=1) (-n)**(n-1)*x**n/n! = x - x**2 + 3*x**3/2 - 8*x**4/3 + ..., \|x\| < 1/e; W*e**W = x |
| Tree function T(x) = -W_0(-x) | sum_(n>=1) n**(n-1)*x**n/n! = x + x**2 + 3*x**3/2 + 8*x**4/3 + ..., \|x\| <= 1/e; T = x*e**T (rooted labeled trees) |
| 1/(1 - T(x)) | sum_(n>=0) n**n*x**n/n!, \|x\| < 1/e |
| e**(a*T(x)) | sum_(n>=0) a*(a + n)**(n-1)*x**n/n!, \|x\| < 1/e (a != 0 real; n = 0 term is 1) |
| W_0(x)/x = e**(-W_0(x)) | sum_(n>=0) (-n - 1)**(n)*x**n/(n + 1)!, \|x\| < 1/e |
| Lambert W Branch Point Expansion | W(x) = -1 + p - p**2/3 + 11*p**3/72 - 43*p**4/540 + ..., p = sqrt(2*(e*x + 1)), x near -1/e |
| Lambert W Asymptotics | W_0(x) ~ ln x - ln ln x + ln ln x/ln x + ..., x -> inf |
| Lambert W Integrals and Derivative | W'(x) = W/(x*(1 + W)); integral W(x) dx = x*(W(x) - 1 + 1/W(x)) + C |

==================== PRODUCTS, COMPOSITIONS, RECIPROCALS, AND SERIES REVERSION ====================


Series Algebra and Lagrange Inversion:

Product of Power Series: (sum a_n x**n)*(sum b_n x**n) = sum c_n x**n with c_n = sum_(k=0..n) a_k*b_(n-k); radius >= min(R_a, R_b)
Reciprocal of a Power Series: 1/(sum a_n x**n) = sum b_n x**n, b_0 = 1/a_0, b_n = -(1/a_0)*sum_(k=1..n) a_k*b_(n-k) (a_0 != 0); radius = distance to the nearest zero of the function
Quotient of Power Series: P/Q = sum c_n x**n with Q*C = P: c_n = (p_n - sum_(k=1..n) q_k*c_(n-k))/q_0
Composition of Power Series (g(0) = 0): f(g(x)) = sum_n f_n*g(x)**n: coefficient of x**m is sum_(n=1..m) f_n*[x**m] g(x)**n (finite sum); Faa di Bruno formula [x**m] f(g(x)) = sum_n f_n * B_(m,n)(1!g_1, 2!g_2, ...)/m!
Power of a Power Series (J.C.P. Miller recurrence): (sum a_n x**n)**alpha = sum b_n x**n with b_0 = a_0**alpha, b_n = (1/(n*a_0)) * sum_(k=1..n) (alpha*k - n + k)*a_k*b_(n-k)
Exponential of a Power Series (g(0) = 0): e**g = sum b_n x**n with b_0 = 1, b_n = (1/n) sum_(k=1..n) k*g_k*b_(n-k)
Logarithm of a Power Series (a_0 = 1): ln(sum a_n x**n) = sum l_n x**n, l_n = a_n - (1/n) sum_(k=1..n-1) k*l_k*a_(n-k)
Lagrange Inversion Theorem: y = f(x), f(0) = 0, f'(0) != 0: [y**n] f**(-1)(y) = (1/n)*[x**(n-1)] (x/f(x))**n
Lagrange-Burmann Formula: [y**n] H(f**(-1)(y)) = (1/n)*[x**(n-1)] H'(x)*(x/f(x))**n for n >= 1; equivalently [x**n] H(x)*f'(x)*(x/f(x))**(n+1) (n >= 0)
Lagrange Inversion (implicit form): w = y*phi(w), phi(0) != 0: [y**n] H(w) = (1/n)*[x**(n-1)] H'(x)*phi(x)**n (n >= 1); and H(w)/(1 - y*phi'(w)) = sum_n [x**n] H(x)*phi(x)**n * y**n
Lagrange-Good Multivariate Inversion: w_i = y_i*phi_i(w_1..w_k): [y**n] H(w) = [x**n] H(x)*phi(x)**n*det(delta_ij - (x_j/phi_i)*d phi_i/d x_j)
Newton Iteration for Series Inverse: g_(k+1) = g_k*(2 - f*g_k) mod x**(2**(k+1)) computes 1/f in O(M(n)); sqrt, exp, log similar
Series of an Implicit Function: F(x, y) = 0 with F(0, 0) = 0, F_y(0, 0) != 0 has a unique analytic solution y(x) (implicit function theorem); coefficients from F(x, y(x)) = 0 order by order
Hadamard Product: (sum a_n x**n) (.) (sum b_n x**n) = sum a_n*b_n x**n; radius >= R_a*R_b; for rational/algebraic series the Hadamard product is D-finite
Radius of Convergence of a Composite: f(g(z)) is analytic where g(z) is in the disc of f and z in the disc of g; the true radius is the distance to the nearest singularity of the composite (use the singularity analysis of the closed form)
Radius and Singularity Rule: radius of convergence of a power series = distance from the center to the nearest singularity of its analytic continuation (Cauchy-Taylor), for functions meromorphic or analytic except isolated singularities
| function | Maclaurin series and radius |
|---|---|
| **Products and compositions (computed by power series arithmetic)** | |
| e**(sin x) | 1 + x + x**2/2 - x**4/8 - x**5/15 - x**6/240 + x**7/90 + ..., all x |
| e**(cos x) | e*(1 - x**2/2 + x**4/6 - 31*x**6/720 + 379*x**8/40320 - 1639*x**10/907200 + 150349*x**12/479001600 + ...), all x |
| e**(tan x) | 1 + x + x**2/2 + x**3/2 + 3*x**4/8 + 37*x**5/120 + 59*x**6/240 + ..., \|x\| < pi/2 |
| e**x/cos(x) | 1 + x + x**2 + 2*x**3/3 + x**4/2 + 3*x**5/10 + 19*x**6/90 + ..., \|x\| < pi/2 |
| sin(sin x) | x - x**3/3 + x**5/10 - 8*x**7/315 + 13*x**9/2520 - 47*x**11/49896 + 15481*x**13/97297200 + ..., all x |
| cos(sin x) | 1 - x**2/2 + 5*x**4/24 - 37*x**6/720 + 457*x**8/40320 - 389*x**10/172800 + 599*x**12/1520640 + ..., all x |
| sin(tan x) | x + x**3/6 - x**5/40 - 55*x**7/1008 - 143*x**9/3456 - 968167*x**11/39916800 - 7000033*x**13/566092800 + ..., \|x\| < pi/2 |
| tan(sin x) | x + x**3/6 - x**5/40 - 107*x**7/5040 - 73*x**9/24192 + 41897*x**11/39916800 + 3027637*x**13/6227020800 + ..., all real x |
| sin(x*e**x) | x + x**2 + x**3/3 - x**4/3 - 7*x**5/10 - 7*x**6/10 - 16*x**7/35 + ..., all x |
| e**(x*e**x) | 1 + x + 3*x**2/2 + 5*x**3/3 + 41*x**4/24 + 49*x**5/30 + 1057*x**6/720 + ..., all x |
| e**(e**x - 1) (Bell number generating function) | 1 + x + x**2 + 5*x**3/6 + 5*x**4/8 + 13*x**5/30 + 203*x**6/720 + ..., all x; coefficients B_n/n! with Bell numbers 1, 1, 2, 5, 15, 52, 203, ... |
| 1/(2 - e**x) (ordered Bell / Fubini numbers) | 1 + x + 3*x**2/2 + 13*x**3/6 + 25*x**4/8 + 541*x**5/120 + 1561*x**6/240 + ..., \|x\| < ln 2; coefficients a_n/n! with a_n = 1, 1, 3, 13, 75, 541, ... |
| 1/(1 - ln(1 + x)) | 1 + x + x**2/2 + x**3/3 + x**4/6 + 7*x**5/60 + 19*x**6/360 + ..., \|x\| < e - 1 |
| ln(1 + ln(1 + x)) | x - x**2 + 7*x**3/6 - 35*x**4/24 + 19*x**5/10 - 917*x**6/360 + 8791*x**7/2520 + ..., \|x\| < 1 |
| ln(1 + sin x) | x - x**2/2 + x**3/6 - x**4/12 + x**5/24 - x**6/45 + 61*x**7/5040 + ..., \|x\| < pi/2 |
| sqrt(1 + sin x) | 1 + x/2 - x**2/8 - x**3/48 + x**4/384 + x**5/3840 - x**6/46080 + ..., \|x\| < pi/2 |
| (x/sin x)**2 | 1 + x**2/3 + x**4/15 + 2*x**6/189 + x**8/675 + 2*x**10/10395 + 1382*x**12/58046625 + ..., \|x\| < pi |
| sinh(x)/(1 - x) | x + x**2 + 7*x**3/6 + 7*x**4/6 + 47*x**5/40 + 47*x**6/40 + 5923*x**7/5040 + ..., \|x\| < 1 |
| tan(x)*e**x | x + x**2 + 5*x**3/6 + x**4/2 + 41*x**5/120 + 71*x**6/360 + 137*x**7/1008 + ..., \|x\| < pi/2 |
| sec(x)*tan(x) | x + 5*x**3/6 + 61*x**5/120 + 277*x**7/1008 + 50521*x**9/362880 + 540553*x**11/7983360 + 199360981*x**13/6227020800 + ..., \|x\| < pi/2 |
| sec(x)**2 | 1 + x**2 + 2*x**4/3 + 17*x**6/45 + 62*x**8/315 + 1382*x**10/14175 + 21844*x**12/467775 + ..., \|x\| < pi/2 (derivative of tan x) |
| tan(x)**2 | x**2 + 2*x**4/3 + 17*x**6/45 + 62*x**8/315 + 1382*x**10/14175 + 21844*x**12/467775 + ..., \|x\| < pi/2 |
| tanh(x)/x | 1 - x**2/3 + 2*x**4/15 - 17*x**6/315 + 62*x**8/2835 - 1382*x**10/155925 + 21844*x**12/6081075 + ..., \|x\| < pi/2 |
| sin(x)/cosh(x) | x - 2*x**3/3 + 3*x**5/10 - 13*x**7/105 + 163*x**9/3240 - 12721*x**11/623700 + 24373*x**13/2948400 + ..., \|x\| < pi/2 |
| x/(e**x - 1) squared | 1 - x + 5*x**2/12 - x**3/12 + x**4/240 + x**5/720 - x**6/6048 + ..., \|x\| < 2*pi |
| exp(x)/(1 + x) | 1 + x**2/2 - x**3/3 + 3*x**4/8 - 11*x**5/30 + 53*x**6/144 - 103*x**7/280 + ..., \|x\| < 1 |
| exp(-x)/(1 - x) (derangement generating function) | 1 + x**2/2 + x**3/3 + 3*x**4/8 + 11*x**5/30 + 53*x**6/144 + 103*x**7/280 + ..., \|x\| < 1; coefficients D_n/n! (derangements 1, 0, 1, 2, 9, 44, ...) |
| exp(x + x**2/2) (involution generating function) | 1 + x + x**2 + 2*x**3/3 + 5*x**4/12 + 13*x**5/60 + 19*x**6/180 + ..., all x; coefficients I_n/n! (involutions 1, 1, 2, 4, 10, 26, 76, ...) |
| (e**x - 1)**2/2 (Stirling numbers of the second kind) | x**2/2 + x**3/2 + 7*x**4/24 + x**5/8 + 31*x**6/720 + x**7/80 + 127*x**8/40320 + ..., all x; coefficient of x**n/n! is S(n, 2) = 2**(n-1) - 1 |
| ln(1 + x)**2/2 (Stirling numbers of the first kind) | x**2/2 - x**3/2 + 11*x**4/24 - 5*x**5/12 + 137*x**6/360 - 7*x**7/20 + 363*x**8/1120 + ..., \|x\| < 1; coefficient of x**n/n! is s(n, 2) (signed) |
| 1/(1 - x*e**x) | 1 + x + 2*x**2 + 7*x**3/2 + 37*x**4/6 + 87*x**5/8 + 767*x**6/40 + ..., \|x\| < W(1) = 0.567143... |
| **Series reversion (Lagrange inversion)** | |
| inverse of y = x*e**x: W_0(y) | y - y**2 + 3*y**3/2 - 8*y**4/3 + 125*y**5/24 - 54*y**6/5 + 16807*y**7/720 + ..., \|y\| < 1/e |
| inverse of y = sin x: asin(y) | y + y**3/6 + 3*y**5/40 + 5*y**7/112 + 35*y**9/1152 + 63*y**11/2816 + 231*y**13/13312 + ..., \|y\| <= 1 |
| inverse of y = tan x: atan(y) | y - y**3/3 + y**5/5 - y**7/7 + y**9/9 - y**11/11 + y**13/13 + ..., \|y\| <= 1 |
| inverse of y = sinh x: asinh(y) | y - y**3/6 + 3*y**5/40 - 5*y**7/112 + 35*y**9/1152 - 63*y**11/2816 + 231*y**13/13312 + ..., \|y\| <= 1 |
| inverse of y = tanh x: atanh(y) | y + y**3/3 + y**5/5 + y**7/7 + y**9/9 + y**11/11 + y**13/13 + ..., \|y\| < 1 |
| inverse of y = e**x - 1: ln(1 + y) | y - y**2/2 + y**3/3 - y**4/4 + y**5/5 - y**6/6 + y**7/7 + ..., \|y\| < 1 |
| inverse of y = x - x**2 | y + y**2 + 2*y**3 + 5*y**4 + 14*y**5 + 42*y**6 + 132*y**7 + ..., \|y\| <= 1/4; (1 - sqrt(1 - 4y))/2 (Catalan numbers) |
| inverse of y = x + x**2 | y - y**2 + 2*y**3 - 5*y**4 + 14*y**5 - 42*y**6 + 132*y**7 + ..., \|y\| <= 1/4; (sqrt(1 + 4y) - 1)/2 (signed Catalan numbers) |
| inverse of y = x/(1 + x) | y + y**2 + y**3 + y**4 + y**5 + y**6 + y**7 + ..., \|y\| < 1; y/(1 - y) |
| inverse of y = x*e**(-x): tree function T(y) | y + y**2 + 3*y**3/2 + 8*y**4/3 + 125*y**5/24 + 54*y**6/5 + 16807*y**7/720 + ..., \|y\| <= 1/e |
| inverse of y = x - x**3 | y + y**3 + 3*y**5 + 12*y**7 + 55*y**9 + 273*y**11 + 1428*y**13 + ..., \|y\| <= 2/(3*sqrt(3)) |
| inverse of y = x + x**2/2: sqrt(1 + 2y) - 1 | y - y**2/2 + y**3/2 - 5*y**4/8 + 7*y**5/8 - 21*y**6/16 + 33*y**7/16 + ..., \|y\| <= 1/2 |
| inverse of Gudermannian gd(x): ln(sec y + tan y) | y + y**3/6 + y**5/24 + 61*y**7/5040 + 277*y**9/72576 + 50521*y**11/39916800 + 41581*y**13/95800320 + ..., \|y\| < pi/2 |

==================== NAMED SUMS, SPECIAL VALUES, AND SUMMATION FORMULAS ====================


Zeta, Eta, Lambda, and Beta Values:

| sum | closed form and conditions |
|---|---|
| **Even zeta values (Bernoulli numbers)** | |
| zeta(2) = sum_(n>=1) 1/n**2 | pi**2/6 |
| zeta(4) = sum_(n>=1) 1/n**4 | pi**4/90 |
| zeta(6) = sum_(n>=1) 1/n**6 | pi**6/945 |
| zeta(8) = sum_(n>=1) 1/n**8 | pi**8/9450 |
| zeta(10) = sum_(n>=1) 1/n**10 | pi**10/93555 |
| zeta(12) = sum_(n>=1) 1/n**12 | 691*pi**12/638512875 |
| zeta(14) = sum_(n>=1) 1/n**14 | 2*pi**14/18243225 |
| zeta(16) = sum_(n>=1) 1/n**16 | 3617*pi**16/325641566250 |
| zeta(18) = sum_(n>=1) 1/n**18 | 43867*pi**18/38979295480125 |
| zeta(20) = sum_(n>=1) 1/n**20 | 174611*pi**20/1531329465290625 |
| zeta(22) = sum_(n>=1) 1/n**22 | 155366*pi**22/13447856940643125 |
| zeta(24) = sum_(n>=1) 1/n**24 | 236364091*pi**24/201919571963756521875 |
| zeta(2k) general | (-1)**(k+1)*B_(2k)*(2*pi)**(2k)/(2*(2k)!), k >= 1 |
| zeta(2) (Basel problem) | pi**2/6 = 1.6449340668... |
| **Eta, lambda and beta values** | |
| eta(2) = sum_(n>=1) (-1)**(n+1)/n**2 | pi**2*1/12 |
| lambda(2) = sum_(n>=0) 1/(2n + 1)**2 | pi**2*1/8 |
| eta(4) = sum_(n>=1) (-1)**(n+1)/n**4 | pi**4*7/720 |
| lambda(4) = sum_(n>=0) 1/(2n + 1)**4 | pi**4*1/96 |
| eta(6) = sum_(n>=1) (-1)**(n+1)/n**6 | pi**6*31/30240 |
| lambda(6) = sum_(n>=0) 1/(2n + 1)**6 | pi**6*1/960 |
| eta(8) = sum_(n>=1) (-1)**(n+1)/n**8 | pi**8*127/1209600 |
| lambda(8) = sum_(n>=0) 1/(2n + 1)**8 | pi**8*17/161280 |
| eta(10) = sum_(n>=1) (-1)**(n+1)/n**10 | pi**10*73/6842880 |
| lambda(10) = sum_(n>=0) 1/(2n + 1)**10 | pi**10*31/2903040 |
| beta(1) = sum_(n>=0) (-1)**n/(2n + 1)**1 | pi**1/4 |
| beta(3) = sum_(n>=0) (-1)**n/(2n + 1)**3 | pi**3/32 |
| beta(5) = sum_(n>=0) (-1)**n/(2n + 1)**5 | 5*pi**5/1536 |
| beta(7) = sum_(n>=0) (-1)**n/(2n + 1)**7 | 61*pi**7/184320 |
| beta(9) = sum_(n>=0) (-1)**n/(2n + 1)**9 | 277*pi**9/8257536 |
| beta(11) = sum_(n>=0) (-1)**n/(2n + 1)**11 | 50521*pi**11/14863564800 |
| beta(13) = sum_(n>=0) (-1)**n/(2n + 1)**13 | 540553*pi**13/1569592442880 |
| beta(2) = G (Catalan's constant) | sum_(n>=0) (-1)**n/(2n + 1)**2 = 0.9159655941772190... |
| eta(1) = ln 2 | sum_(n>=1) (-1)**(n+1)/n = ln 2 = 0.6931471805... |
| eta(s) in terms of zeta | eta(s) = (1 - 2**(1-s))*zeta(s), Re s > 0 (s != 1 + 2*pi*i*k/ln 2) |
| lambda(s) in terms of zeta | lambda(s) = (1 - 2**(-s))*zeta(s), Re s > 1 |
| eta(3) and lambda(3) | eta(3) = 3*zeta(3)/4; lambda(3) = 7*zeta(3)/8 |
| zeta(3) (Apery's constant) | sum_(n>=1) 1/n**3 = 1.2020569031595942...; irrational (Apery 1978); no known closed form in pi |
| **Zeta at non-positive integers and Ramanujan sums** | |
| zeta(-0) (analytic continuation) | -1/2 = 1 + 1 + 1 + ... (zeta-regularized) |
| zeta(-1) (analytic continuation) | -1/12 = 1 + 2 + 3 + ... (zeta-regularized) |
| zeta(-3) (analytic continuation) | 1/120 = sum n**3 (zeta-regularized) |
| zeta(-5) (analytic continuation) | -1/252 = sum n**5 (zeta-regularized) |
| zeta(-7) (analytic continuation) | 1/240 = sum n**7 (zeta-regularized) |
| zeta(-9) (analytic continuation) | -1/132 = sum n**9 (zeta-regularized) |
| zeta(-11) (analytic continuation) | 691/32760 = sum n**11 (zeta-regularized) |
| zeta(-2k) trivial zeros | zeta(-2k) = 0 for k = 1, 2, 3, ... |
| zeta(-n) general | zeta(-n) = -B_(n+1)/(n + 1) (n >= 1, with B_1 = -1/2 gives zeta(0) = -1/2) |
| zeta(1 - 2k) from Bernoulli | zeta(1 - 2k) = -B_(2k)/(2k), k >= 1 |
| Functional Equation of zeta | zeta(s) = 2**s*pi**(s-1)*sin(pi*s/2)*Gamma(1 - s)*zeta(1 - s), s != 1; equivalently xi(s) = (1/2)*s*(s - 1)*pi**(-s/2)*Gamma(s/2)*zeta(s) = xi(1 - s) |
| zeta'(0) and zeta''(0) | zeta'(0) = -ln(2*pi)/2; zeta'(-1) = 1/12 - ln(A) (A = Glaisher-Kinkelin constant 1.2824271291...) |
| Euler Product | zeta(s) = prod_(p prime) 1/(1 - p**(-s)), Re s > 1 |
| **Euler sums and harmonic number series** | |
| sum_(n>=1) H_n/n**2 | 2*zeta(3) |
| sum_(n>=1) H_n/n**3 | pi**4/72 = (5/4)*zeta(4) |
| sum_(n>=1) H_n/n**4 | 3*zeta(5) - zeta(2)*zeta(3) |
| sum_(n>=1) H_n/n**5 | (7/4)*zeta(6) - (1/2)*zeta(3)**2 |
| sum_(n>=1) H_n/n**q (Euler's formula, q >= 2) | (1 + q/2)*zeta(q + 1) - (1/2)*sum_(k=1..q-2) zeta(k + 1)*zeta(q - k) |
| sum_(n>=1) (-1)**(n+1)*H_n/n | pi**2/12 - ln(2)**2/2 |
| sum_(n>=1) (-1)**(n+1)*H_n/n**2 | 5*zeta(3)/8 |
| sum_(n>=1) H_n/(n*2**n) | pi**2/12 |
| sum_(n>=1) H_n/2**n | 2*ln(2) |
| sum_(n>=1) H_n*x**n (x = 1/2) | -ln(1 - x)/(1 - x) (\|x\| < 1) |
| sum_(n>=1) H_n**2/n**2 | 17*pi**4/360 |
| sum_(n>=1) H_n^(2)/n**2 (H_n^(2) = sum_(k<=n) 1/k**2) | (7/4)*zeta(4) = 7*pi**4/360 |
| sum_(n>=1) H_n/(n + 1)**2 (shifted) | zeta(3) |
| sum_(n>=1) H_n/(n*(n + 1)) | zeta(2) = pi**2/6 (Abel summation: H_1 + sum_(n>=2) 1/n**2) |
| sum_(n>=1) H_n**2/(n*(n + 1)) type and Euler-Apery sums | expressible via zeta values and ln 2; see Flajolet-Salvy (weight <= 7 closed forms in terms of zeta values) |
| Linear Euler Sum Theorem (Flajolet-Salvy) | sum_(n>=1) H_n/n**q is a polynomial in zeta values for q >= 2; for odd weight q + 1 every double sum S_(p,q) reduces to zeta products (Borwein-Girgensohn) |
| Harmonic number asymptotics | H_n = ln(n) + gamma + 1/(2n) - sum_(k>=1) B_(2k)/(2k*n**(2k)) = ln n + gamma + 1/(2n) - 1/(12n**2) + 1/(120n**4) - 1/(252n**6) + ... |
| H_n generating function | sum_(n>=1) H_n*x**n = -ln(1 - x)/(1 - x), \|x\| < 1 |
| Euler-Mascheroni constant | gamma = lim_(n->inf) (H_n - ln n) = 0.5772156649... = -integral(0..inf) e**(-x)*ln(x) dx = sum_(k>=2) (-1)**k*zeta(k)/k |

Pi, Logarithm, Exponential and Binomial Series:

| series | value |
|---|---|
| **Series for pi** | |
| sum_(k>=0) (-1)**k/(2k + 1) (Leibniz-Gregory-Madhava) | pi/4 |
| sqrt(12)*sum_(k>=0) (-1)**k/((2k + 1)*3**k) (Madhava) | pi |
| 3 + 4*sum_(k>=1) (-1)**(k+1)/(2k*(2k + 1)*(2k + 2)) (Nilakantha) | pi |
| sum_(k>=0) 2**(k+1)*(k!)**2/(2k + 1)! (Euler) | pi |
| 2*sum_(k>=0) k!/(2k + 1)!! | pi |
| 6*sum_(k>=0) C(2k, k)/(4**k*(2k + 1)*2**(2k+1)) = 6*asin(1/2) (Newton) | pi |
| sum_(k>=0) (1/16**k)*(4/(8k + 1) - 2/(8k + 4) - 1/(8k + 5) - 1/(8k + 6)) (BBP) | pi |
| 4*atan(1/5) - atan(1/239) (Machin) | pi/4 |
| Machin Series | pi/4 = 4*sum_(k>=0) (-1)**k/((2k + 1)*5**(2k+1)) - sum_(k>=0) (-1)**k/((2k + 1)*239**(2k+1)) |
| atan(1/2) + atan(1/3) (Euler) | pi/4 |
| 12*atan(1/18) + 8*atan(1/57) - 5*atan(1/239) (Gauss) | pi/4 |
| 6*atan(1/8) + 2*atan(1/57) + atan(1/239) (Takano-type) | pi/4 |
| 44*atan(1/57) + 7*atan(1/239) - 12*atan(1/682) + 24*atan(1/12943) (Stormer) | pi/4 |
| (2*sqrt(2)/9801)*sum_(k>=0) (4k)!*(1103 + 26390k)/((k!)**4*396**(4k)) (Ramanujan) | 1/pi |
| Ramanujan Series Digits per Term | each term adds about 8 correct decimal digits of 1/pi |
| 12*sum_(k>=0) (-1)**k*(6k)!*(13591409 + 545140134k)/((3k)!*(k!)**3*640320**(3k + 3/2)) (Chudnovsky) | 1/pi |
| Chudnovsky Series Digits per Term | each term adds about 14.18 correct decimal digits of 1/pi |
| sum_(k>=0) C(2k, k)**3*(42k + 5)/4096**k (Ramanujan) | 16/pi |
| sum_(k>=0) (1/2)_k**3*(6k + 1)/(k!**3*4**k) (Ramanujan) | 4/pi |
| sum_(k>=0) (-1)**k*(4k + 1)*((1/2)_k/k!)**3 (Bauer) | 2/pi |
| Wallis Product | pi/2 = prod_(n>=1) (2n)**2/((2n - 1)*(2n + 1)) = prod_(n>=1) 4n**2/(4n**2 - 1) |
| Viete Product | 2/pi = prod_(n>=1) cos(pi/2**(n+1)) = (sqrt(2)/2)*(sqrt(2 + sqrt(2))/2)*(sqrt(2 + sqrt(2 + sqrt(2)))/2)*... |
| Euler Sine Product | sin(pi*x) = pi*x*prod_(n>=1) (1 - x**2/n**2), all x; cos(pi*x) = prod_(n>=1) (1 - 4x**2/(2n - 1)**2) |
| Euler Product for sinh/cosh | sinh(x) = x*prod_(n>=1) (1 + x**2/(n**2*pi**2)); cosh(x) = prod_(n>=1) (1 + 4x**2/((2n - 1)**2*pi**2)) |
| Gamma Reflection (pi) | Gamma(1/2) = sqrt(pi) = integral(-inf..inf) e**(-x**2) dx; pi = Gamma(1/2)**2 |
| **Logarithm and exponential constants** | |
| sum_(n>=1) (-1)**(n+1)/n | ln 2 |
| sum_(n>=1) 1/(n*2**n) | ln 2 |
| (2/3)*sum_(k>=0) 1/((2k + 1)*9**k) | ln 2 |
| sum_(n>=1) 1/(n*(2n - 1)) | 2*ln 2 |
| sum_(n>=1) 1/(n*(4n**2 - 1)) | 2*ln 2 - 1 |
| sum_(n>=1) (-1)**(n+1)/(n*2**n) | ln(3/2) |
| sum_(n>=1) 1/(n*(2n + 1)) | 2 - 2*ln 2 |
| sum_(n>=1) 1/(2**n - 1) (Erdos-Borwein) | sum_(n>=1) d(n)/2**n = 1.6066951524... |
| sum_(n>=1) 1/F_n (reciprocal Fibonacci constant) | 3.3598856662... |
| sum_(n>=1) n**(-n) (Sophomore's dream) | integral(0..1) x**(-x) dx = 1.2912859970... |
| sum_(n>=1) (-1)**(n+1)*n**(-n) | integral(0..1) x**x dx = 0.7834305107... |
| sum_(n>=0) 1/n! | e |
| sum_(n>=0) (-1)**n/n! | 1/e |
| sum_(n>=0) (2n + 2)/(2n + 1)! | e |
| sum_(n>=0) n**1/n! (Dobinski) | 1*e (Bell number B_1 = 1) |
| sum_(n>=0) n**2/n! (Dobinski) | 2*e (Bell number B_2 = 2) |
| sum_(n>=0) n**3/n! (Dobinski) | 5*e (Bell number B_3 = 5) |
| sum_(n>=0) n**4/n! (Dobinski) | 15*e (Bell number B_4 = 15) |
| sum_(n>=0) n**5/n! (Dobinski) | 52*e (Bell number B_5 = 52) |
| sum_(n>=0) n**6/n! (Dobinski) | 203*e (Bell number B_6 = 203) |
| Dobinski's Formula | B_k = (1/e)*sum_(n>=0) n**k/n! (Bell numbers), k >= 0 |
| sum_(n>=0) 1/(2n)! | cosh(1) |
| sum_(n>=0) 1/(2n + 1)! | sinh(1) |
| sum_(n>=1) n/(n + 1)!  | 1 |
| sum_(n>=1) 1/(n**2*C(2n, n)) | pi**2/18 = zeta(2)/3 |
| sum_(n>=1) 1/C(2n, n) | 1/3 + 2*pi*sqrt(3)/27 |
| sum_(n>=0) 1/C(2n, n) | 4/3 + 2*pi*sqrt(3)/27 |
| sum_(n>=1) 1/(n*C(2n, n)) | pi*sqrt(3)/9 |
| sum_(n>=1) (-1)**(n+1)/(n**3*C(2n, n)) | 2*zeta(3)/5 |
| sum_(n>=1) 1/(n**4*C(2n, n)) | 17*pi**4/3240 |
| sum_(n>=0) C(2n, n)/(4**n*(2n + 1)) = asin(1) | pi/2 |
| sum_(n>=1) C(2n, n)/(n*4**n)*x**n at x = 1/2 | 2*ln(2/(1 + sqrt(1/2))) |
| sum_(n>=1) C(2n, n)*x**n/(n*4**n) | 2*ln(2/(1 + sqrt(1 - x))), \|x\| <= 1 |
| Catalan Numbers Sum | sum_(n>=0) C_n/4**n = 2 (C_n = C(2n, n)/(n + 1)); sum_(n>=0) C_n*x**n = (1 - sqrt(1 - 4x))/(2x), \|x\| <= 1/4 |
| sum_(n>=1) (-1)**(n+1)*x**n/n**2 at x = 1 | pi**2/12 = eta(2) |
| G = sum_(n>=0) (-1)**n/(2n + 1)**2 = (pi/8)*ln(2 + sqrt(3)) + (3/8)*sum_(n>=0) 1/((2n + 1)**2*C(2n, n)) | 0.9159655941772190... |
| sum_(n>=1) sin(n)/n | (pi - 1)/2 |
| sum_(n>=1) cos(n)/n | -ln(2*sin(1/2)) |
| sum_(n>=1) sin(n*x)/n (0 < x < 2*pi) | (pi - x)/2 |
| sum_(n>=1) cos(n*x)/n (0 < x < 2*pi) | -ln(2*sin(x/2)) |
| sum_(n>=1) cos(n*x)/n**2 (0 <= x <= 2*pi) | pi**2/6 - pi*x/2 + x**2/4 |
| sum_(n>=1) sin(n*x)/n**3 (0 <= x <= 2*pi) | pi**2*x/6 - pi*x**2/4 + x**3/12 |
| sum_(n>=1) cos(n*x)/n**4 (0 <= x <= 2*pi) | pi**4/90 - pi**2*x**2/12 + pi*x**3/12 - x**4/48 |

Finite Sums, Power Sums, and Summation Formulas:

| sum | closed form |
|---|---|
| **Faulhaber power sums (Bernoulli numbers)** | |
| sum_(k=1..n) k**0 | n |
| sum_(k=1..n) k**1 | n**2/2 + n/2 |
| sum_(k=1..n) k**2 | n**3/3 + n**2/2 + n/6 |
| sum_(k=1..n) k**3 | n**4/4 + n**3/2 + n**2/4 |
| sum_(k=1..n) k**4 | n**5/5 + n**4/2 + n**3/3 - n/30 |
| sum_(k=1..n) k**5 | n**6/6 + n**5/2 + 5*n**4/12 - n**2/12 |
| sum_(k=1..n) k**6 | n**7/7 + n**6/2 + n**5/2 - n**3/6 + n/42 |
| sum_(k=1..n) k**7 | n**8/8 + n**7/2 + 7*n**6/12 - 7*n**4/24 + n**2/12 |
| sum_(k=1..n) k**8 | n**9/9 + n**8/2 + 2*n**7/3 - 7*n**5/15 + 2*n**3/9 - n/30 |
| sum_(k=1..n) k**9 | n**10/10 + n**9/2 + 3*n**8/4 - 7*n**6/10 + n**4/2 - 3*n**2/20 |
| sum_(k=1..n) k**10 | n**11/11 + n**10/2 + 5*n**9/6 - n**7 + n**5 - n**3/2 + 5*n/66 |
| Faulhaber's Formula | sum_(k=1..n) k**p = (1/(p + 1))*sum_(j=0..p) C(p + 1, j)*B_j^+*n**(p+1-j) with B_1^+ = +1/2 (B_j^+ = B_j except j = 1) |
| Bernoulli Polynomial Form | sum_(k=0..n-1) k**p = (B_(p+1)(n) - B_(p+1))/(p + 1) = (B_(p+1)(n) - B_(p+1)(0))/(p + 1) |
| Euler-Maclaurin for Power Sums | sum_(k=1..n) k**p = n**(p+1)/(p + 1) + n**p/2 + sum_(j>=2, even) B_j*p!/(j!*(p - j + 1)!)*n**(p-j+1) |
| Sum of Squares and Cubes Relation | sum_(k=1..n) k**3 = (sum_(k=1..n) k)**2 = (n*(n + 1)/2)**2 (Nicomachus) |
| **Odd numbers, products, and factorial sums** | |
| sum_(k=1..n) (2k - 1) | n**2 |
| sum_(k=1..n) (2k - 1)**2 | n*(2n - 1)*(2n + 1)/3 |
| sum_(k=1..n) (2k - 1)**3 | n**2*(2n**2 - 1) |
| sum_(k=1..n) (2k)**2 | 2n(n + 1)(2n + 1)/3 |
| sum_(k=1..n) k*(k + 1) | n(n + 1)(n + 2)/3 |
| sum_(k=1..n) k*(k + 1)*(k + 2) | n(n + 1)(n + 2)(n + 3)/4 |
| sum_(k=1..n) 1/(k*(k + 1)) | n/(n + 1) |
| sum_(k=1..n) 1/(k*(k + 1)*(k + 2)) | 1/4 - 1/(2(n + 1)(n + 2)) |
| sum_(k=1..n) 1/(4k**2 - 1) | n/(2n + 1) |
| sum_(k=1..n) k*k! | (n + 1)! - 1 |
| sum_(k=1..n) k/(k + 1)! | 1 - 1/(n + 1)! |
| sum_(k=0..n) r**k (r != 1) | (r**(n+1) - 1)/(r - 1) |
| sum_(k=0..n) k*r**k (r != 1) | r*(1 - (n + 1)*r**n + n*r**(n+1))/(1 - r)**2 |
| sum_(k=0..n) k**2*r**k (r != 1) | r*(1 + r - (n + 1)**2*r**n + (2n**2 + 2n - 1)*r**(n+1) - n**2*r**(n+2))/(1 - r)**3 |
| sum_(k=1..n) H_k | (n + 1)*H_n - n |
| sum_(k=1..n) k*H_k | (n(n + 1)/2)*H_(n+1) - n(n + 1)/4 |
| sum_(k=1..n) H_k/k | (H_n**2 + H_n^(2))/2 |
| sum_(k=1..n) H_k**2 | (n + 1)*H_n**2 - (2n + 1)*H_n + 2n |
| sum_(k=1..n) F_k (Fibonacci) | F_(n+2) - 1 |
| sum_(k=1..n) F_k**2 | F_n*F_(n+1) |
| sum_(k=1..n) F_(2k) | F_(2n+1) - 1 |
| sum_(k=1..n) F_(2k-1) | F_(2n) |
| sum_(k=0..n) C(n, k) | 2**n |
| sum_(k=0..n) (-1)**k*C(n, k) (n >= 1) | 0 |
| sum_(k=0..n) C(n, k)**2 (Vandermonde) | C(2n, n) |
| sum_(k=0..n) k*C(n, k) | n*2**(n-1) |
| sum_(k=0..n) k**2*C(n, k) | n(n + 1)*2**(n-2) |
| sum_(k=0..n) (-1)**k*C(n, k)/(k + 1) | 1/(n + 1) |
| sum_(k=0..n) C(n, k)/(k + 1) | (2**(n+1) - 1)/(n + 1) |
| sum_(k=1..n) (-1)**(k+1)*C(n, k)/k | H_n |
| sum_(k=1..n) (-1)**(k+1)*C(n, k)*H_k | 1/n |
| sum_(k=0..n) C(n, k)*H_k | 2**n*(H_n - sum_(j=1..n) 1/(j*2**j)) |
| sum_(k=m..n) C(k, m) (hockey stick, m = 2) | C(n + 1, 3) |
| sum_(k=0..n) C(m + k, k) (m = 3) | C(n + 4, n) |
| sum_(k=0..n) C(n, k)*C(m, r - k) (Vandermonde, m = 4, r = 3) | C(n + 4, 3) |
| sum_(k=0..n) C(n + k, k)/2**k | 2**n |
| sum_(k=0..n) C(2k, k)*C(2(n - k), n - k) | 4**n |
| sum_(k=0..n) C(n, 2k) (even binomials, n >= 1) | 2**(n-1) |
| sum_(k=0..n) (-1)**k*C(2n, k) (n >= 1) | (-1)**n*C(2n - 1, n) |
| sum_(k=1..n) sin(k*x) (x = 1.1) | sin(n*x/2)*sin((n + 1)*x/2)/sin(x/2) |
| sum_(k=1..n) cos(k*x) (x = 1.1) | sin(n*x/2)*cos((n + 1)*x/2)/sin(x/2) |
| 1 + 2*sum_(k=1..n) cos(k*x) (Dirichlet kernel) | sin((n + 1/2)*x)/sin(x/2) |
| sum_(k=-n..n) (1 - \|k\|/(n + 1))*e**(i*k*x) (Fejer kernel, real) | (1/(n + 1))*(sin((n + 1)*x/2)/sin(x/2))**2 |
| sum_(k=0..n-1) cos(a + k*d) | sin(n*d/2)*cos(a + (n - 1)*d/2)/sin(d/2) |
| prod_(k=1..n) (1 + 1/k) | n + 1 |
| prod_(k=2..n) (1 - 1/k**2) | (n + 1)/(2n) |
| prod_(k=1..n) (2k)/(2k - 1) | 4**n/C(2n, n) |
| prod_(k=0..n-1) cos(x/2**(k+1)) | sin(x)/(2**n*sin(x/2**n)) |

Hypergeometric Series: Definitions and Summation Theorems:

| series | value or identity |
|---|---|
Pochhammer Symbol: (a)_n = a*(a + 1)*...*(a + n - 1) = Gamma(a + n)/Gamma(a), (a)_0 = 1; (1)_n = n!; (1/2)_n = (2n)!/(4**n*n!); (-m)_n = (-1)**n*m!/(m - n)! for n <= m, 0 for n > m
Generalized Hypergeometric Series: pFq(a_1..a_p; b_1..b_q; z) = sum_(n>=0) (a_1)_n...(a_p)_n/((b_1)_n...(b_q)_n)*z**n/n!; radius of convergence inf (p <= q), 1 (p = q + 1), 0 (p > q + 1) unless it terminates
Convergence at z = 1 (p = q + 1): pFq(a; b; 1) converges absolutely iff Re(sum b - sum a) > 0; converges conditionally at z = -1 iff Re(sum b - sum a) > -1
Termination: pFq terminates (is a polynomial in z) iff some a_i is a non-positive integer -m: degree m
Hypergeometric Differential Equation (Gauss): z*(1 - z)*w'' + (c - (a + b + 1)*z)*w' - a*b*w = 0 has the solution 2F1(a, b; c; z) at z = 0; singular points 0, 1, inf; exponents 0, 1 - c at 0; 0, c - a - b at 1; a, b at inf
Generalized Hypergeometric ODE: [theta*(theta + b_1 - 1)...(theta + b_q - 1) - z*(theta + a_1)...(theta + a_p)] w = 0, theta = z*d/dz; solved by pFq
Euler Integral for 2F1: 2F1(a, b; c; z) = Gamma(c)/(Gamma(b)*Gamma(c - b)) * integral(0..1) t**(b-1)*(1 - t)**(c-b-1)*(1 - z*t)**(-a) dt, Re c > Re b > 0, |arg(1 - z)| < pi
Contiguous Relations (example): (c - a)*2F1(a - 1, b; c; z) + (2a - c + (b - a)*z)*2F1(a, b; c; z) + a*(z - 1)*2F1(a + 1, b; c; z) = 0
Derivative of 2F1: d/dz 2F1(a, b; c; z) = (a*b/c)*2F1(a + 1, b + 1; c + 1; z); d**n/dz**n = (a)_n(b)_n/(c)_n * 2F1(a + n, b + n; c + n; z)
Euler Transformation: 2F1(a, b; c; z) = (1 - z)**(c-a-b)*2F1(c - a, c - b; c; z), |z| < 1
Pfaff Transformation: 2F1(a, b; c; z) = (1 - z)**(-a)*2F1(a, c - b; c; z/(z - 1)); also = (1 - z)**(-b)*2F1(c - a, b; c; z/(z - 1))
Kummer's Transformation of 1F1: 1F1(a; c; z) = e**z*1F1(c - a; c; -z), all z
Quadratic Transformation (example): 2F1(a, b; 2b; z) = (1 - z/2)**(-a)*2F1(a/2, a/2 + 1/2; b + 1/2; (z/(2 - z))**2)
Connection Formula at z = 1: 2F1(a, b; c; z) = Gamma(c)Gamma(c - a - b)/(Gamma(c - a)Gamma(c - b)) * 2F1(a, b; a + b - c + 1; 1 - z) + (1 - z)**(c-a-b)*Gamma(c)Gamma(a + b - c)/(Gamma(a)Gamma(b)) * 2F1(c - a, c - b; c - a - b + 1; 1 - z)
Barnes Integral Representation: 2F1(a, b; c; z) = Gamma(c)/(Gamma(a)Gamma(b)) * (1/(2*pi*i)) integral(-i*inf..i*inf) Gamma(a + s)Gamma(b + s)Gamma(-s)/Gamma(c + s) * (-z)**s ds, |arg(-z)| < pi
Confluent Limit: lim_(b->inf) 2F1(a, b; c; z/b) = 1F1(a; c; z); lim_(a,b->inf) 2F1(a, b; c; z/(a*b)) = 0F1(; c; z)
Whittaker Functions: M_(k,m)(z) = e**(-z/2)*z**(m+1/2)*1F1(m - k + 1/2; 1 + 2m; z); Kummer U(a, c, z) = Gamma(1 - c)/Gamma(a - c + 1)*1F1(a; c; z) + Gamma(c - 1)/Gamma(a)*z**(1-c)*1F1(a - c + 1; 2 - c; z)
| 2F1(a, b; c; 1) (Gauss) with a = 1/2, b = 1/3, c = 5 | Gamma(c)*Gamma(c - a - b)/(Gamma(c - a)*Gamma(c - b)), Re(c - a - b) > 0 |
| Gauss's Summation Theorem | 2F1(a, b; c; 1) = Gamma(c)*Gamma(c - a - b)/(Gamma(c - a)*Gamma(c - b)), Re(c - a - b) > 0, c not in {0, -1, ...} |
| 2F1(-n, b; c; 1) (Chu-Vandermonde) with n = 3, b = 0.7, c = 2.2 | (c - b)_n/(c)_n |
| Chu-Vandermonde Identity | 2F1(-n, b; c; 1) = (c - b)_n/(c)_n, equivalently sum_(k=0..n) C(m, k)*C(r, n - k) = C(m + r, n) |
| 2F1(a, b; 1 + a - b; -1) (Kummer) with a = 0.6, b = 0.1 | Gamma(1 + a - b)*Gamma(1 + a/2)/(Gamma(1 + a)*Gamma(1 + a/2 - b)) |
| 3F2(-n, a, b; c, 1 + a + b - c - n; 1) (Saalschutz) with n = 3, a = 0.7, b = 0.4, c = 1.9 | (c - a)_n*(c - b)_n/((c)_n*(c - a - b)_n) |
| Pfaff-Saalschutz Theorem (balanced 3F2) | 3F2(-n, a, b; c, 1 + a + b - c - n; 1) = (c - a)_n*(c - b)_n/((c)_n*(c - a - b)_n) |
| 3F2(a, b, c; 1 + a - b, 1 + a - c; 1) (Dixon) with a = 0.3, b = 0.1, c = 0.2 | Gamma(1 + a/2)Gamma(1 + a - b)Gamma(1 + a - c)Gamma(1 + a/2 - b - c)/(Gamma(1 + a)Gamma(1 + a/2 - b)Gamma(1 + a/2 - c)Gamma(1 + a - b - c)), Re(a/2 - b - c) > -1 |
| 3F2(a, b, c; (a + b + 1)/2, 2c; 1) (Watson) with a = 0.3, b = 0.5, c = 2.5 | sqrt(pi)*Gamma(c + 1/2)*Gamma((a + b + 1)/2)*Gamma(c - (a + b - 1)/2)/(Gamma((a + 1)/2)*Gamma((b + 1)/2)*Gamma(c - (a - 1)/2)*Gamma(c - (b - 1)/2)) |
| Dougall's 5F4 Sum (well-poised) | 5F4(a, 1 + a/2, b, c, d; a/2, 1 + a - b, 1 + a - c, 1 + a - d; 1) = Gamma(1 + a - b)*Gamma(1 + a - c)*Gamma(1 + a - d)*Gamma(1 + a - b - c - d)/(Gamma(1 + a)*Gamma(1 + a - b - c)*Gamma(1 + a - b - d)*Gamma(1 + a - c - d)), Re(a - b - c - d) > -1 |
| **Clausen, Euler, and Pfaff identities (checked)** | |
| 2F1(a, b; c; z) = (1 - z)**(c-a-b)*2F1(c - a, c - b; c; z) (Euler transformation) | identity for \|z\| < 1 |
| 2F1(a, b; c; z) = (1 - z)**(-a)*2F1(a, c - b; c; z/(z - 1)) (Pfaff transformation) | identity for \|z\| < 1 |
| 1F1(a; c; z) = e**z*1F1(c - a; c; -z) (Kummer) | identity for all z |
| 2F1(a, b; a + b + 1/2; z)**2 = 3F2(2a, 2b, a + b; 2a + 2b, a + b + 1/2; z) (Clausen) | \|z\| < 1 |
| 2F1(a, b; 2b; z) = (1 - z/2)**(-a)*2F1(a/2, a/2 + 1/2; b + 1/2; (z/(2 - z))**2) (quadratic) | \|z\| < 1 |
| **Special cases of pFq (checked)** | |
| 2F1(1, 1; 2; -z) = ln(1 + z)/z | closed form |
| 2F1(a, b; b; z) = (1 - z)**(-a) | closed form |
| 2F1(1/2, 1; 3/2; -z**2) = atan(z)/z | closed form |
| 2F1(1/2, 1/2; 3/2; z**2) = asin(z)/z | closed form |
| 2F1(1, 1; 3/2; z**2) = asin(z)/(z*sqrt(1 - z**2)) | closed form |
| 2F1(1/2, 1; 3/2; z**2) = atanh(z)/z | closed form |
| 2F1(a, -a; 1/2; sin(x)**2) = cos(2*a*x) | closed form |
| 2F1(a, 1 - a; 3/2; sin(x)**2) = sin((2a - 1)*x)/((2a - 1)*sin(x)) | closed form |
| 2F1(a, a + 1/2; 1/2; z**2) = ((1 + z)**(-2a) + (1 - z)**(-2a))/2 | closed form |
| 2F1(a, a + 1/2; 3/2; z**2) = ((1 + z)**(1-2a) - (1 - z)**(1-2a))/(2*z*(1 - 2a)) | closed form |
| 2F1(1/2, 1/2; 1; k**2) = 2*K(k)/pi | complete elliptic integral |
| 2F1(-1/2, 1/2; 1; k**2) = 2*E(k)/pi | complete elliptic integral |
| 1F1(1; 2; z) = (e**z - 1)/z | closed form |
| 1F1(1/2; 3/2; -x**2) = sqrt(pi)*erf(x)/(2x) | closed form |
| 1F1(a; a; z) = e**z | closed form |
| 0F1(; 1/2; -x**2/4) = cos(x) | closed form |
| 0F1(; 3/2; -x**2/4) = sin(x)/x | closed form |
| 0F1(; 1; -x**2/4) = J_0(x) | Bessel function of order 0 |
| 0F1(; nu + 1; x**2/4) = Gamma(nu + 1)*(x/2)**(-nu)*I_nu(x) (nu = 2) | modified Bessel |
| 2F1(1, 1; 2; z) = -ln(1 - z)/z | closed form |
| 2F1(2, 1; 1; z) = 1/(1 - z)**2 and 1F0(a; ; z) = (1 - z)**(-a) | closed form |
| Leading terms of well-known pFq | e**z = 0F0(; ; z); (1 - z)**(-a) = 1F0(a; ; z); sin z = z*0F1(; 3/2; -z**2/4); cosh z = 0F1(; 1/2; z**2/4); erf(z) = (2z/sqrt(pi))*1F1(1/2; 3/2; -z**2) |
| Hermite as 1F1 | H_(2n)(x) = (-1)**n*(2n)!/n! * 1F1(-n; 1/2; x**2); H_(2n+1)(x) = (-1)**n*(2n + 1)!/n! * 2x * 1F1(-n; 3/2; x**2) |
| Laguerre as 1F1 | L_n^(alpha)(x) = C(n + alpha, n) * 1F1(-n; alpha + 1; x) |
| Legendre as 2F1 | P_n(x) = 2F1(-n, n + 1; 1; (1 - x)/2) |
| Chebyshev as 2F1 | T_n(x) = 2F1(-n, n; 1/2; (1 - x)/2); U_n(x) = (n + 1)*2F1(-n, n + 2; 3/2; (1 - x)/2) |
| Gegenbauer as 2F1 | C_n^(lambda)(x) = (2*lambda)_n/n! * 2F1(-n, n + 2*lambda; lambda + 1/2; (1 - x)/2) |
| Jacobi as 2F1 | P_n^(alpha, beta)(x) = (alpha + 1)_n/n! * 2F1(-n, n + alpha + beta + 1; alpha + 1; (1 - x)/2) |
| Incomplete Beta as 2F1 | B_x(a, b) = x**a/a * 2F1(a, 1 - b; a + 1; x), 0 <= x < 1 |
| Incomplete Gamma as 1F1 | gamma(a, x) = x**a/a * 1F1(a; a + 1; -x); Gamma(a, x) = Gamma(a) - gamma(a, x) |
| Exponential Integral as 2F2 | Ei-type: Ein(x) = integral(0..x) (1 - e**(-t))/t dt = x*2F2(1, 1; 2, 2; -x) |
| Dilogarithm as 3F2 | Li_2(z) = z*3F2(1, 1, 1; 2, 2; z), \|z\| <= 1 |
| Arcsine Squared as 3F2 | asin(z)**2 = z**2*3F2(1, 1, 1; 3/2, 2; z**2), \|z\| <= 1 |
| **Hypergeometric orthogonal polynomial families: generating functions (checked)** | |
| Legendre Generating Function | 1/sqrt(1 - 2*x*t + t**2) = sum_(n>=0) P_n(x)*t**n, \|t\| < 1, \|x\| <= 1 |
| Chebyshev T Generating Function | (1 - x*t)/(1 - 2*x*t + t**2) = sum_(n>=0) T_n(x)*t**n, \|t\| < 1 |
| Chebyshev U Generating Function | 1/(1 - 2*x*t + t**2) = sum_(n>=0) U_n(x)*t**n, \|t\| < 1 |
| Chebyshev log Generating Function | -ln(1 - 2*x*t + t**2)/2 = sum_(n>=1) T_n(x)*t**n/n, \|t\| < 1 |
| Hermite (physicists) Generating Function | e**(2*x*t - t**2) = sum_(n>=0) H_n(x)*t**n/n!, all x, t |
| Hermite (probabilists) Generating Function | e**(x*t - t**2/2) = sum_(n>=0) He_n(x)*t**n/n!, all x, t |
| Laguerre Generating Function | (1 - t)**(-alpha-1)*e**(-x*t/(1 - t)) = sum_(n>=0) L_n^(alpha)(x)*t**n, \|t\| < 1 |
| Gegenbauer Generating Function | (1 - 2*x*t + t**2)**(-lambda) = sum_(n>=0) C_n^(lambda)(x)*t**n, \|t\| < 1 |
| Laplace-type Generating Function for Jacobi | 2**(alpha+beta)/(R*(1 - t + R)**alpha*(1 + t + R)**beta) = sum_(n>=0) P_n^(alpha, beta)(x)*t**n, R = sqrt(1 - 2*x*t + t**2) |
| Rodrigues Formulas | P_n(x) = (1/(2**n*n!)) d**n/dx**n (x**2 - 1)**n; H_n(x) = (-1)**n*e**(x**2)*d**n/dx**n e**(-x**2); L_n^(alpha)(x) = x**(-alpha)*e**x/n! * d**n/dx**n (e**(-x)*x**(n+alpha)) |
| Three-Term Recurrences | (n + 1)*P_(n+1) = (2n + 1)*x*P_n - n*P_(n-1); T_(n+1) = 2x*T_n - T_(n-1); H_(n+1) = 2x*H_n - 2n*H_(n-1); (n + 1)*L_(n+1) = (2n + 1 - x)*L_n - n*L_(n-1) |

==================== Q-SERIES, PARTITIONS, LAMBERT SERIES, THETA AND MODULAR SERIES ====================


q-Series, Partitions, Theta Functions, and Eisenstein Series:

| series or product | expansion and conditions |
|---|---|
| **Partition generating functions (exact integer series)** | |
| prod_(n>=1) 1/(1 - q**n) | sum_(n>=0) p(n)*q**n = 1, 1, 2, 3, 5, 7, 11, 15, 22, 30, 42, 56, 77, 101 + ..., \|q\| < 1 (partitions of n) |
| prod_(n>=1) (1 + q**n) | sum_(n>=0) Q(n)*q**n = 1, 1, 1, 2, 2, 3, 4, 5, 6, 8, 10, 12, 15, 18 + ... (partitions into distinct parts) |
| Euler's Theorem (distinct = odd) | prod_(n>=1) (1 + q**n) = prod_(n>=1) 1/(1 - q**(2n-1)): the number of partitions into distinct parts equals the number into odd parts |
| prod_(n>=1) (1 - q**n) (Euler pentagonal number theorem) | sum_(k=-inf..inf) (-1)**k*q**(k*(3k - 1)/2) = 1 - q - q**2 + q**5 + q**7 - q**12 - q**15 + q**22 + q**26 - ... |
| Euler's Recurrence for p(n) | p(n) = sum_(k>=1) (-1)**(k+1)*(p(n - k*(3k - 1)/2) + p(n - k*(3k + 1)/2)), p(0) = 1, p(m) = 0 for m < 0 |
| Hardy-Ramanujan Asymptotic | p(n) ~ e**(pi*sqrt(2n/3))/(4*n*sqrt(3)), n -> inf (Rademacher exact convergent series) |
| Ramanujan's Partition Congruences | p(5n + 4) = 0 mod 5; p(7n + 5) = 0 mod 7; p(11n + 6) = 0 mod 11 |
| Ramanujan's Identity for p(5n + 4) | sum_(n>=0) p(5n + 4)*q**n = 5*prod_(n>=1) (1 - q**(5n))**5/(1 - q**n)**6 |
| Rogers-Ramanujan Identity (first) | sum_(n>=0) q**(n**2)/(q; q)_n = prod_(n>=0) 1/((1 - q**(5n+1))*(1 - q**(5n+4))), \|q\| < 1 |
| Rogers-Ramanujan Identity (second) | sum_(n>=0) q**(n**2 + n)/(q; q)_n = prod_(n>=0) 1/((1 - q**(5n+2))*(1 - q**(5n+3))), \|q\| < 1 |
| Gauss's Triangular Number Series | sum_(n>=0) q**(n(n + 1)/2) = prod_(n>=1) (1 - q**(2n))/(1 - q**(2n-1)), \|q\| < 1 |
| Jacobi's Identity (cube of the Euler function) | prod_(n>=1) (1 - q**n)**3 = sum_(n>=0) (-1)**n*(2n + 1)*q**(n(n+1)/2) |
| Jacobi Triple Product | prod_(n>=1) (1 - q**(2n))*(1 + z*q**(2n-1))*(1 + q**(2n-1)/z) = sum_(n=-inf..inf) z**n*q**(n**2), \|q\| < 1, z != 0 |
| Quintuple Product Identity | prod_(n>=1) (1 - q**n)*(1 - z*q**n)*(1 - q**(n-1)/z)*(1 - z**2*q**(2n-1))*(1 - q**(2n-1)/z**2) = sum_(n=-inf..inf) q**(n(3n+1)/2)*(z**(3n) - z**(-3n-1)) |
| **q-binomial theorem and q-hypergeometric series (checked numerically)** | |
| q-Exponential Series (Euler) | sum_(n>=0) z**n/(q; q)_n = 1/(z; q)_inf, \|z\| < 1, \|q\| < 1; sum_(n>=0) (-1)**n*q**(n(n-1)/2)*z**n/(q; q)_n = (z; q)_inf |
| q-Binomial Theorem | sum_(n>=0) (a; q)_n/(q; q)_n * z**n = (a*z; q)_inf/(z; q)_inf, \|z\| < 1, \|q\| < 1 |
| q-Pochhammer Symbol | (a; q)_n = prod_(k=0..n-1) (1 - a*q**k); (a; q)_inf = prod_(k>=0) (1 - a*q**k) for \|q\| < 1 |
| q-Binomial Coefficient | [n; k]_q = (q; q)_n/((q; q)_k*(q; q)_(n-k)); sum_(k=0..n) [n; k]_q*q**(k(k-1)/2)*z**k = (-z; q)_n (q-binomial theorem, finite) |
| Gaussian Polynomial Limit | lim_(q->1) [n; k]_q = C(n, k); [n; k]_q counts k-dimensional subspaces of F_q**n for prime power q |
| Basic Hypergeometric Series | rphi_s(a_1..a_r; b_1..b_s; q, z) = sum_(n>=0) (a_1..a_r; q)_n/((b_1..b_s, q; q)_n) * ((-1)**n*q**(n(n-1)/2))**(1 + s - r) * z**n |
| q-Gauss Summation | 2phi1(a, b; c; q, c/(a*b)) = (c/a, c/b; q)_inf/(c, c/(a*b); q)_inf, \|c/(a*b)\| < 1 |
| q-Chu-Vandermonde | 2phi1(q**(-n), b; c; q, q) = (c/b; q)_n/(c; q)_n * b**n |
| q-Saalschutz (Pfaff-Saalschutz) | 3phi2(q**(-n), a, b; c, a*b*q**(1-n)/c; q, q) = (c/a, c/b; q)_n/(c, c/(a*b); q)_n |
| q-Binomial / q-Taylor | (1 - x)**n -> (x; q)_n; q-derivative D_q f(x) = (f(x) - f(q*x))/((1 - q)*x) -> f' as q -> 1 |
| q-Gamma Function | Gamma_q(x) = (q; q)_inf/(q**x; q)_inf * (1 - q)**(1-x), 0 < q < 1; lim_(q->1) Gamma_q(x) = Gamma(x) |
| **Lambert series (exact integer series)** | |
| sum_(n>=1) q**n/(1 - q**n) | sum_(m>=1) d(m)*q**m = q + 2q**2 + 2q**3 + 3q**4 + 2q**5 + 4q**6 + ..., \|q\| < 1 (d(m) = number of divisors) |
| sum_(n>=1) n*q**n/(1 - q**n) | sum_(m>=1) sigma(m)*q**m = q + 3q**2 + 4q**3 + 7q**4 + 6q**5 + 12q**6 + ..., \|q\| < 1 |
| sum_(n>=1) n**k*q**n/(1 - q**n) | sum_(m>=1) sigma_k(m)*q**m, sigma_k(m) = sum_(d\|m) d**k |
| sum_(n>=1) phi(n)*q**n/(1 - q**n) | q/(1 - q)**2 = sum_(m>=1) m*q**m (Euler phi: sum_(d\|m) phi(d) = m) |
| sum_(n>=1) mu(n)*q**n/(1 - q**n) | q (Moebius: sum_(d\|m) mu(d) = [m = 1]) |
| sum_(n>=1) q**n/(1 + q**n) | sum_(m>=1) (d_odd(m) - d_even(m))*q**m (number of odd divisors minus number of even divisors) |
| Lambert Series Rearrangement | sum_(n>=1) a_n*q**n/(1 - q**n) = sum_(m>=1) (sum_(d\|m) a_d)*q**m for \|q\| < 1 whenever sum \|a_n\|*\|q\|**n converges (absolute convergence justifies the rearrangement) |
| Lambert Series at Roots of Unity | sum_(n>=1) 1/(2**n - 1) = sum_(m>=1) d(m)/2**m = 1.6066951524...; sum_(n>=1) 1/(2**n + 1) = 0.7645... |
| **Eisenstein series, discriminant, theta functions (exact integer series)** | |
| E_4(q) = 1 + 240*sum_(n>=1) sigma_3(n)*q**n | 1 + 240q + 2160q**2 + 6720q**3 + 17520q**4 + 30240q**5 + ... = (theta_2**8 + theta_3**8 + theta_4**8)/2 |
| E_6(q) = 1 - 504*sum_(n>=1) sigma_5(n)*q**n | 1 - 504q - 16632q**2 - 122976q**3 - 532728q**4 - ... |
| E_2(q) = 1 - 24*sum_(n>=1) sigma_1(n)*q**n | 1 - 24q - 72q**2 - 96q**3 - 168q**4 - ... (quasimodular weight 2) |
| General Eisenstein Series E_(2k) | E_(2k)(q) = 1 - (4k/B_(2k)) * sum_(n>=1) sigma_(2k-1)(n)*q**n (= 1 + 240*sum for k = 2, -504 for k = 3) |
| Eisenstein G_(2k) lattice sum | G_(2k)(tau) = sum_((m,n) != (0,0)) 1/(m*tau + n)**(2k) = 2*zeta(2k)*E_(2k)(q), q = e**(2*pi*i*tau), k >= 2 |
| Ramanujan Delta Function | Delta(q) = q*prod_(n>=1) (1 - q**n)**24 = sum_(n>=1) tau(n)*q**n = q - 24q**2 + 252q**3 - 1472q**4 + 4830q**5 - 6048q**6 - 16744q**7 + 84480q**8 - ... |
| Modular Discriminant Identity | E_4**3 - E_6**2 = 1728*Delta (exact in q-series) |
| j-Invariant | j(q) = E_4**3/Delta = 1/q + 744 + 196884q + 21493760q**2 + 864299970q**3 + 20245856256q**4 + ... (Moonshine) |
| Ramanujan tau Congruences and Multiplicativity | tau(m*n) = tau(m)*tau(n) for gcd(m, n) = 1; tau(p**(k+1)) = tau(p)*tau(p**k) - p**11*tau(p**(k-1)); \|tau(p)\| <= 2*p**(11/2) (Deligne); tau(n) = sigma_11(n) mod 691 |
| theta_3(q) = sum_(n=-inf..inf) q**(n**2) | 1 + 2q + 2q**4 + 2q**9 + 2q**16 + ... = prod_(n>=1) (1 - q**(2n))*(1 + q**(2n-1))**2, \|q\| < 1 |
| Sum of Two Squares Theta Identity | theta_3(q)**2 = 1 + 4*sum_(n>=1) (d_1(n) - d_3(n))*q**n, r_2(n) = 4*(d_1(n) - d_3(n)), d_j(n) = #{d \| n: d = j mod 4} |
| Jacobi's Four-Square Theorem | theta_3(q)**4 = 1 + 8*sum_(n>=1) (sum_(d\|n, 4 does not divide d) d)*q**n; r_4(n) = 8*sum_(d\|n, 4 not\| d) d |
| Jacobi Quartic Identity | theta_3(q)**4 = theta_2(q)**4 + theta_4(q)**4, \|q\| < 1 |
| theta_2, theta_4 and Dedekind Eta | theta_2(q) = 2*q**(1/4)*sum_(n>=0) q**(n(n+1)) ; theta_4(q) = sum_(n) (-1)**n*q**(n**2); eta(tau) = q**(1/24)*prod_(n>=1) (1 - q**n), q = e**(2*pi*i*tau); eta(tau)**24 = Delta |
| Theta Transformation (Jacobi inversion) | sum_(n=-inf..inf) e**(-pi*n**2*t) = t**(-1/2)*sum_(n=-inf..inf) e**(-pi*n**2/t), t > 0 |
| Partition Function as a Modular Form | sum_(n>=0) p(n)*q**n = q**(1/24)/eta(tau): 1/eta is a weakly holomorphic modular form of weight -1/2 |

==================== FOURIER SERIES AND ORTHOGONAL EXPANSIONS ====================


Fourier Series Theory:

Fourier Coefficients (period 2*pi): a_n = (1/pi) integral(-pi..pi) f(x)*cos(n*x) dx (n >= 0), b_n = (1/pi) integral(-pi..pi) f(x)*sin(n*x) dx (n >= 1), c_n = (1/(2*pi)) integral(-pi..pi) f(x)*e**(-i*n*x) dx
Real and Complex Relations: c_n = (a_n - i*b_n)/2 for n > 0, c_(-n) = conj(c_n) for real f, c_0 = a_0/2; a_n = c_n + c_(-n), b_n = i*(c_n - c_(-n))
Period 2L: f(x) ~ a_0/2 + sum_(n>=1) (a_n*cos(n*pi*x/L) + b_n*sin(n*pi*x/L)), a_n = (1/L) integral(-L..L) f*cos(n*pi*x/L) dx, b_n = (1/L) integral(-L..L) f*sin(n*pi*x/L) dx
Half-Range Expansions: on (0, L): even extension gives the cosine series f ~ a_0/2 + sum a_n*cos(n*pi*x/L), a_n = (2/L) integral(0..L) f*cos(n*pi*x/L) dx; odd extension gives the sine series f ~ sum b_n*sin(n*pi*x/L), b_n = (2/L) integral(0..L) f*sin(n*pi*x/L) dx
Symmetry Rules: f even -> b_n = 0; f odd -> a_n = 0 (a_0 = 0); half-wave symmetry f(x + pi) = -f(x) -> only odd harmonics; quarter-wave symmetries give cos or sin only on odd harmonics
Dirichlet's Theorem (pointwise convergence): f piecewise smooth (piecewise C**1) of period 2*pi: the Fourier series converges at every x to (f(x+) + f(x-))/2; uniformly on closed intervals of continuity
Dini Test: if integral_0^delta |f(x + t) + f(x - t) - 2*S|/t dt < inf then the Fourier series converges to S at x
Jordan Test: f of bounded variation near x: the Fourier series converges to (f(x+) + f(x-))/2
Dirichlet-Jordan Uniform Convergence: f continuous and of bounded variation on the period: the Fourier series converges uniformly to f
Fejer's Theorem: for f integrable, sigma_N(x) = (1/(N + 1)) sum_(n=0..N) S_n(x) = (f * F_N)(x) -> (f(x+) + f(x-))/2 at jump points and for f continuous sigma_N -> f uniformly (F_N is the Fejer kernel)
Dirichlet Kernel: D_N(x) = sum_(n=-N..N) e**(i*n*x) = sin((N + 1/2)*x)/sin(x/2); S_N(f; x) = (1/(2*pi)) integral f(x - t)*D_N(t) dt; integral(-pi..pi) D_N = 2*pi
Fejer Kernel: F_N(x) = (1/(N + 1))*(sin((N + 1)*x/2)/sin(x/2))**2 >= 0, (1/(2*pi)) integral F_N = 1 (positive approximate identity)
Poisson Kernel: P_r(x) = sum_(n=-inf..inf) r**|n|*e**(i*n*x) = (1 - r**2)/(1 - 2*r*cos(x) + r**2), 0 <= r < 1; Abel means A_r f = f * P_r -> f as r -> 1-
Lebesgue Constants: L_N = (1/(2*pi)) integral |D_N(t)| dt = (4/pi**2)*ln(N) + O(1); hence the Fourier partial sums are not uniformly bounded on C(T) and there exist continuous functions with divergent Fourier series at a point (du Bois-Reymond)
Carleson-Hunt Theorem: f in L**p(T), p > 1: S_N f -> f almost everywhere (Carleson 1966, p = 2; Hunt for p > 1)
Kolmogorov's Counterexample: there is f in L**1(T) whose Fourier series diverges almost everywhere (and an f with everywhere divergence)
L**2 Convergence (Riesz-Fischer): f in L**2(T): ||f - S_N f||_2 -> 0; {e**(i*n*x)} is a complete orthonormal system in L**2(0, 2*pi) (normalized by 1/sqrt(2*pi))
Parseval's Identity: (1/(2*pi)) integral(-pi..pi) |f|**2 dx = sum_(n=-inf..inf) |c_n|**2 = a_0**2/4 + (1/2) sum_(n>=1) (a_n**2 + b_n**2)
Generalized Parseval: (1/(2*pi)) integral f*conj(g) dx = sum_n c_n(f)*conj(c_n(g))
Bessel's Inequality: sum_(n=-N..N) |c_n|**2 <= (1/(2*pi)) integral |f|**2 for every N (equality in the limit iff the system is complete)
Riemann-Lebesgue Lemma: f in L**1: c_n -> 0 as |n| -> inf; smoother f gives faster decay: f in C**k with f**(k) of bounded variation -> c_n = O(1/n**(k+1))
Decay vs Smoothness: f has k continuous derivatives (periodic) and f**(k+1) in L**2: sum n**(2k+2)*|c_n|**2 < inf; f analytic in a strip |Im x| < a iff |c_n| = O(e**(-a*|n|)) (exponential decay)
Term-by-Term Differentiation: f continuous periodic, f' piecewise continuous: the Fourier series of f' is the termwise derivative, c_n(f') = i*n*c_n(f)
Term-by-Term Integration: for f piecewise continuous with mean 0: the integral of f has Fourier series obtained termwise, c_n(F) = c_n(f)/(i*n) (n != 0); termwise integration is always allowed
Convolution Theorem on the Circle: c_n(f * g) = c_n(f)*c_n(g) with (f * g)(x) = (1/(2*pi)) integral f(t)*g(x - t) dt
Gibbs Phenomenon: at a jump discontinuity of size J partial sums overshoot by about J*((1/pi)*Si(pi) - 1/2) = 0.08949*J (about 8.9% of the jump) and the overshoot does not vanish as N -> inf; Fejer means (sigma_N) show no Gibbs phenomenon
Wirtinger's Inequality: f periodic, C**1, with integral f = 0: integral |f|**2 <= integral |f'|**2 (period 2*pi), equality iff f = a*cos x + b*sin x
Isoperimetric Inequality via Fourier: for a closed curve of length L enclosing area A: L**2 >= 4*pi*A (Hurwitz proof via Parseval and Wirtinger)
Poisson Summation Formula: sum_(n=-inf..inf) f(n) = sum_(k=-inf..inf) f^(k), f^(xi) = integral f(x)*e**(-2*pi*i*x*xi) dx (f Schwartz or f, f^ with decay O(1/(1 + |x|**(1+eps))))
Poisson Summation (scaled): sum_(n) f(n*T) = (1/T) sum_(k) f^(k/T); sampling in time <-> periodization in frequency (aliasing)
Shannon-Whittaker Sampling Theorem: if f is band-limited with spectrum in [-B, B] (B < 1/(2T)): f(t) = sum_(n=-inf..inf) f(n*T)*sinc((t - n*T)/T), sinc(x) = sin(pi*x)/(pi*x)
Heat Equation Solution by Fourier Series: u_t = k*u_xx on (0, pi), u = 0 at ends: u(x, t) = sum_(n>=1) b_n*e**(-k*n**2*t)*sin(n*x), b_n = (2/pi) integral(0..pi) u(x, 0)*sin(n*x) dx
Fourier Series Solution of the Wave Equation: u_tt = c**2*u_xx on (0, L), fixed ends: u = sum_(n>=1) (A_n*cos(n*pi*c*t/L) + B_n*sin(n*pi*c*t/L))*sin(n*pi*x/L)
Fourier Series in Several Variables: f on T**d: f ~ sum_(k in Z**d) c_k*e**(i*k.x), c_k = (2*pi)**(-d) integral f*e**(-i*k.x) dx; Parseval holds in L**2(T**d); Fejer/Poisson kernels are products
Discrete Fourier Transform (finite series): X_k = sum_(n=0..N-1) x_n*e**(-2*pi*i*k*n/N), x_n = (1/N) sum_(k=0..N-1) X_k*e**(2*pi*i*k*n/N); Parseval: sum |x_n|**2 = (1/N) sum |X_k|**2
| function on one period | Fourier series and conditions |
|---|---|
| **Standard waveforms (checked numerically)** | |
| Square wave, odd, +1 on (0, pi), -1 on (-pi, 0) | (4/pi)*sum_(k>=0) sin((2k + 1)*x)/(2k + 1); converges to 0 at jumps; Gibbs overshoot about 17.9% of amplitude 1 (8.9% of jump 2) |
| Sawtooth f(x) = x on (-pi, pi) | 2*sum_(n>=1) (-1)**(n+1)*sin(n*x)/n; converges to 0 at x = (2m + 1)*pi |
| f(x) = (pi - x)/2 on (0, 2*pi) | sum_(n>=1) sin(n*x)/n, 0 < x < 2*pi (value 0 at x = 0) |
| Triangle wave f(x) = \|x\| on (-pi, pi) | pi/2 - (4/pi)*sum_(k>=0) cos((2k + 1)*x)/(2k + 1)**2 (uniform convergence) |
| Triangle wave, odd, amplitude 1 (period 2*pi) | (8/pi**2)*sum_(k>=0) (-1)**k*sin((2k + 1)*x)/(2k + 1)**2 |
| f(x) = x**2 on [-pi, pi] | pi**2/3 + 4*sum_(n>=1) (-1)**n*cos(n*x)/n**2 (uniform) |
| f(x) = x**3 on (-pi, pi) | sum_(n>=1) (-1)**(n+1)*(2*pi**2/n - 12/n**3)*sin(n*x) |
| f(x) = x*(pi - x) on [0, pi] (odd extension) | (8/pi)*sum_(k>=0) sin((2k + 1)*x)/(2k + 1)**3 on [0, pi] |
| \|sin x\| (full-wave rectified sine) | 2/pi - (4/pi)*sum_(k>=1) cos(2k*x)/(4k**2 - 1) |
| max(0, sin x) (half-wave rectified sine) | 1/pi + sin(x)/2 - (2/pi)*sum_(k>=1) cos(2k*x)/(4k**2 - 1) |
| cos(a*x) on [-pi, pi] (a not an integer, a = 0.7) | (sin(a*pi)/pi)*(1/a + 2*a*sum_(n>=1) (-1)**n*cos(n*x)/(a**2 - n**2)) |
| sin(a*x) on (-pi, pi) (a = 0.7) | (2*sin(a*pi)/pi)*sum_(n>=1) (-1)**(n+1)*n*sin(n*x)/(n**2 - a**2) |
| e**(a*x) on (-pi, pi) (a = 0.8) | (sinh(a*pi)/pi)*(1/a + 2*sum_(n>=1) (-1)**n*(a*cos(n*x) - n*sin(n*x))/(a**2 + n**2)) |
| cosh(a*x) on [-pi, pi] (a = 0.8) | (sinh(a*pi)/pi)*(1/a + 2*a*sum_(n>=1) (-1)**n*cos(n*x)/(a**2 + n**2)) |
| Rectangular pulse f(x) = 1 for \|x\| < w, 0 for w < \|x\| < pi (w = 1) | w/pi + (2/pi)*sum_(n>=1) sin(n*w)*cos(n*x)/n (value 1/2 at the edges) |
| B_1(x/(2*pi)) sawtooth (x in (0, 2*pi)) | -(1/pi)*sum_(n>=1) sin(n*x)/n = B_1(x/(2*pi)) = x/(2*pi) - 1/2, 0 < x < 2*pi |
| Bernoulli Polynomial Fourier Series | B_n(x) = -n!/(2*pi*i)**n * sum_(k != 0) e**(2*pi*i*k*x)/k**n, 0 <= x <= 1 (n >= 2); 0 < x < 1 for n = 1 |
| B_2(x) = x**2 - x + 1/6 (0 <= x <= 1) | (1/pi**2)*sum_(n>=1) cos(2*pi*n*x)/n**2 |
| **Poisson-kernel and logarithmic series (checked)** | |
| 1 + 2*sum_(n>=1) r**n*cos(n*x) | (1 - r**2)/(1 - 2*r*cos(x) + r**2) (Poisson kernel), \|r\| < 1 |
| sum_(n>=0) r**n*cos(n*x) | (1 - r*cos(x))/(1 - 2*r*cos(x) + r**2), \|r\| < 1 |
| sum_(n>=1) r**n*sin(n*x) | r*sin(x)/(1 - 2*r*cos(x) + r**2), \|r\| < 1 |
| sum_(n>=1) r**n*cos(n*x)/n | -(1/2)*ln(1 - 2*r*cos(x) + r**2), \|r\| <= 1 (x not 0 when r = 1) |
| sum_(n>=1) r**n*sin(n*x)/n | atan2(r*sin(x), 1 - r*cos(x)) = atan(r*sin(x)/(1 - r*cos(x))), \|r\| <= 1 |
| sum_(n>=1) r**(2n-1)*cos((2n - 1)*x)/(2n - 1) | (1/4)*ln((1 + 2r*cos(x) + r**2)/(1 - 2r*cos(x) + r**2)), \|r\| < 1 |
| Cauchy-Poisson / Harmonic Extension | u(r, theta) = sum_(n=-inf..inf) c_n*r**\|n\|*e**(i*n*theta) solves Laplace's equation in the unit disc with boundary values f(theta) |
| **Fourier series of kernels and Parseval consequences (checked)** | |
| Parseval for x on (-pi, pi): sum 1/n**2 | pi**2/6 |
| Parseval for x**2: sum 1/n**4 | pi**4/90 |
| Square wave Parseval: sum_(k>=0) 1/(2k + 1)**2 | pi**2/8 |
| Triangle wave at x = 0: sum_(k>=0) 1/(2k + 1)**2 | pi**2/8 |
| sum_(n>=1) 1/(4n**2 - 1) (from \|sin x\|) | 1/2 |
| sum_(n>=1) (-1)**(n+1)/(4n**2 - 1) (from \|sin x\| at x = pi/2) | (pi - 2)/4 |

Orthogonal Polynomials and Orthogonal Expansions:

Orthogonal Expansion Theorem: if {phi_n} is a complete orthogonal system in L**2(a, b; w): f = sum_n c_n*phi_n in L**2 with c_n = <f, phi_n>_w/||phi_n||_w**2 and Parseval ||f||**2 = sum_n |c_n|**2*||phi_n||**2
Sturm-Liouville Expansion Theorem: for the regular problem -(p*y')' + q*y = lambda*w*y with separated boundary conditions: eigenvalues lambda_1 < lambda_2 < ... -> inf are real and simple, eigenfunctions are orthogonal with weight w and complete in L**2_w; piecewise smooth f has a pointwise convergent expansion
Legendre Orthogonality: integral(-1..1) P_m(x)*P_n(x) dx = 2/(2n + 1)*delta_(mn); expansion f = sum c_n*P_n, c_n = (2n + 1)/2 * integral(-1..1) f*P_n dx
Chebyshev Orthogonality: integral(-1..1) T_m*T_n/sqrt(1 - x**2) dx = pi*delta_(mn) (m = n = 0), (pi/2)*delta_(mn) (n >= 1); T_n(cos(theta)) = cos(n*theta), U_n(cos(theta)) = sin((n + 1)*theta)/sin(theta)
Hermite Orthogonality: integral(-inf..inf) H_m*H_n*e**(-x**2) dx = sqrt(pi)*2**n*n!*delta_(mn); integral He_m*He_n*e**(-x**2/2) dx = sqrt(2*pi)*n!*delta_(mn)
Laguerre Orthogonality: integral(0..inf) L_m^(alpha)*L_n^(alpha)*x**alpha*e**(-x) dx = Gamma(n + alpha + 1)/n! * delta_(mn), alpha > -1
Jacobi Orthogonality: integral(-1..1) P_m^(a,b)*P_n^(a,b)*(1 - x)**a*(1 + x)**b dx = 2**(a+b+1)/(2n + a + b + 1)*Gamma(n + a + 1)Gamma(n + b + 1)/(Gamma(n + a + b + 1)*n!) * delta_(mn)
Gegenbauer Orthogonality: integral(-1..1) C_m^(lambda)*C_n^(lambda)*(1 - x**2)**(lambda - 1/2) dx = pi*2**(1-2*lambda)*Gamma(n + 2*lambda)/(n!*(n + lambda)*Gamma(lambda)**2)*delta_(mn)
Completeness of Classical Polynomials: Legendre, Jacobi, Gegenbauer, Chebyshev on [-1, 1]; Laguerre on [0, inf); Hermite on R: polynomials are dense in L**2_w for these weights (determinate moment problems)
Chebyshev Series of an Analytic Function: f analytic inside the Bernstein ellipse E_rho (foci +-1, semi-axes sum rho) with |f| <= M: f = sum' c_n*T_n(x), |c_n| <= 2*M*rho**(-n); truncation error after N terms <= 2*M*rho**(-N)/(rho - 1) (spectral accuracy)
Chebyshev Coefficients via Cosine Transform: c_n = (2/pi) integral(0..pi) f(cos t)*cos(n*t) dt = (2/N) sum_(k=0..N)'' f(cos(k*pi/N))*cos(n*k*pi/N) (discrete, Clenshaw-Curtis nodes), computed by FFT in O(N log N)
Clenshaw Recurrence: evaluate sum c_k*T_k(x): b_(N+1) = b_(N+2) = 0, b_k = c_k + 2x*b_(k+1) - b_(k+2), result (c_0 - ... ) = b_0 - x*b_1 (backward stable)
Gauss Quadrature via Orthogonal Polynomials: n-point rule integral w*f ~ sum w_i*f(x_i) with x_i the zeros of the degree-n orthogonal polynomial; exact for polynomials of degree <= 2n - 1 (Gauss-Legendre, Gauss-Chebyshev, Gauss-Hermite, Gauss-Laguerre, Gauss-Jacobi)
Gauss-Chebyshev and Clenshaw-Curtis: integral(-1..1) f/sqrt(1 - x**2) dx ~ (pi/n) sum_(k=1..n) f(cos((2k - 1)*pi/(2n))); Clenshaw-Curtis uses extrema nodes cos(k*pi/n)
Spherical Harmonics: Y_l^m(theta, phi) = sqrt((2l + 1)/(4*pi)*(l - m)!/(l + m)!)*P_l^m(cos(theta))*e**(i*m*phi), |m| <= l; orthonormal: integral Y_l^m*conj(Y_(l')^(m')) dOmega = delta_(ll')*delta_(mm')
Laplace Series on the Sphere: f(theta, phi) = sum_(l>=0) sum_(m=-l..l) a_(lm)*Y_l^m(theta, phi), a_(lm) = integral f*conj(Y_l^m) dOmega; Parseval integral |f|**2 dOmega = sum |a_(lm)|**2; Delta_S Y_l^m = -l(l + 1)*Y_l^m
Addition Theorem for Spherical Harmonics: P_l(cos(gamma)) = (4*pi/(2l + 1)) sum_(m=-l..l) Y_l^m(theta, phi)*conj(Y_l^m(theta', phi')), cos(gamma) = cos(theta)cos(theta') + sin(theta)sin(theta')cos(phi - phi')
Multipole Expansion: 1/|x - y| = sum_(l>=0) (r_<**l/r_>**(l+1))*P_l(cos(gamma)) = 4*pi*sum_(l,m) 1/(2l + 1) * r_<**l/r_>**(l+1) * Y_l^m(theta, phi)*conj(Y_l^m(theta', phi')), r_< = min(|x|, |y|), r_> = max
Funk-Hecke Theorem: for a zonal kernel g: integral_(S**2) g(x.y)*Y_l(y) dOmega(y) = lambda_l*Y_l(x), lambda_l = 2*pi integral(-1..1) g(t)*P_l(t) dt (Legendre coefficients of g)
Zernike Polynomials (unit disc): V_n^m(rho, phi) = R_n^m(rho)*e**(i*m*phi), R_n^m(rho) = sum_(k=0..(n-m)/2) (-1)**k*(n - k)!/(k!*((n + m)/2 - k)!*((n - m)/2 - k)!) * rho**(n-2k); orthogonal over the disc: integral V_n^m*conj(V_(n')^(m')) rho drho dphi = pi/(n + 1)*delta_(nn')*delta_(mm')
Fourier-Bessel Series: f(x) = sum_(k>=1) c_k*J_nu(alpha_k*x/a), c_k = 2/(a**2*J_(nu+1)(alpha_k)**2) integral(0..a) x*f(x)*J_nu(alpha_k*x/a) dx, alpha_k positive zeros of J_nu; orthogonality integral(0..a) x*J_nu(alpha_j*x/a)*J_nu(alpha_k*x/a) dx = (a**2/2)*J_(nu+1)(alpha_k)**2*delta_(jk)
Hankel Transform: F(k) = integral(0..inf) f(r)*J_nu(k*r)*r dr, f(r) = integral(0..inf) F(k)*J_nu(k*r)*k dk (continuous limit of Fourier-Bessel series)
Haar Wavelet System: h(x) = 1 on [0, 1/2), -1 on [1/2, 1), 0 elsewhere; h_(jk)(x) = 2**(j/2)*h(2**j*x - k), j >= 0, 0 <= k < 2**j; {1} union {h_(jk)} is an orthonormal basis of L**2(0, 1)
Haar Expansion: f = <f, 1> + sum_(j>=0) sum_(k=0..2**j - 1) <f, h_(jk)>*h_(jk) in L**2; the partial sum over j < J is the conditional expectation of f onto dyadic intervals of length 2**(-J) (martingale approximation)
Multiresolution Analysis (Mallat): nested spaces V_j with V_j subset V_(j+1), union dense in L**2, intersection {0}, f(x) in V_j iff f(2x) in V_(j+1), integer shifts of the scaling function phi form an orthonormal basis of V_0; phi(x) = sqrt(2) sum h_k*phi(2x - k), psi(x) = sqrt(2) sum g_k*phi(2x - k), g_k = (-1)**k*h_(1-k)
Wavelet Reconstruction: f = sum_k c_(J,k)*phi_(J,k) + sum_(j>=J) sum_k d_(j,k)*psi_(j,k); fast wavelet transform computes coefficients in O(N) by filtering and downsampling
Daubechies Filter Conditions: orthonormality sum h_k*h_(k+2m) = delta_(m0), normalization sum h_k = sqrt(2), p vanishing moments: sum (-1)**k*k**m*h_k = 0 for m < p; D4: h = ((1 + sqrt(3)), (3 + sqrt(3)), (3 - sqrt(3)), (1 - sqrt(3)))/(4*sqrt(2))
Shannon Wavelet and Sinc Basis: phi(x) = sinc(x) = sin(pi*x)/(pi*x), shifts {sinc(x - n)} orthonormal basis of the Paley-Wiener space of band-limited functions with spectrum in [-1/2, 1/2]
Frames and Riesz Bases: a frame {phi_n}: A*||f||**2 <= sum |<f, phi_n>|**2 <= B*||f||**2; reconstruction f = sum <f, S**(-1)*phi_n>*phi_n with frame operator S; Gabor and wavelet frames are redundant expansions
Karhunen-Loeve / Mercer Expansion (deterministic): symmetric positive kernel K on [a, b]**2: K(s, t) = sum_k lambda_k*e_k(s)*e_k(t) uniformly, with integral K(s, t)*e_k(t) dt = lambda_k*e_k(s) (Mercer's theorem); trace sum lambda_k = integral K(t, t) dt
Schmidt/Singular Value Expansion: compact operator T: T f = sum_k sigma_k*<f, v_k>*u_k with sigma_k -> 0; best rank-r approximation error ||T - T_r|| = sigma_(r+1) (Eckart-Young-Mirsky)
| function / identity | expansion and conditions |
|---|---|
| **Polynomial tables (exact; orthogonality checked numerically)** | |
| P_0(x) (Legendre) | 1 |
| P_1(x) (Legendre) | x |
| P_2(x) (Legendre) | 3*x**2/2 - 1/2 |
| P_3(x) (Legendre) | 5*x**3/2 - 3*x/2 |
| P_4(x) (Legendre) | 35*x**4/8 - 15*x**2/4 + 3/8 |
| P_5(x) (Legendre) | 63*x**5/8 - 35*x**3/4 + 15*x/8 |
| P_6(x) (Legendre) | 231*x**6/16 - 315*x**4/16 + 105*x**2/16 - 5/16 |
| T_0(x) (Chebyshev, first kind) | 1 |
| T_1(x) (Chebyshev, first kind) | x |
| T_2(x) (Chebyshev, first kind) | 2*x**2 - 1 |
| T_3(x) (Chebyshev, first kind) | 4*x**3 - 3*x |
| T_4(x) (Chebyshev, first kind) | 8*x**4 - 8*x**2 + 1 |
| T_5(x) (Chebyshev, first kind) | 16*x**5 - 20*x**3 + 5*x |
| T_6(x) (Chebyshev, first kind) | 32*x**6 - 48*x**4 + 18*x**2 - 1 |
| U_0(x) (Chebyshev, second kind) | 1 |
| U_1(x) (Chebyshev, second kind) | 2*x |
| U_2(x) (Chebyshev, second kind) | 4*x**2 - 1 |
| U_3(x) (Chebyshev, second kind) | 8*x**3 - 4*x |
| U_4(x) (Chebyshev, second kind) | 16*x**4 - 12*x**2 + 1 |
| U_5(x) (Chebyshev, second kind) | 32*x**5 - 32*x**3 + 6*x |
| H_0(x) (Hermite, physicists) | 1 |
| H_1(x) (Hermite, physicists) | 2*x |
| H_2(x) (Hermite, physicists) | 4*x**2 - 2 |
| H_3(x) (Hermite, physicists) | 8*x**3 - 12*x |
| H_4(x) (Hermite, physicists) | 16*x**4 - 48*x**2 + 12 |
| H_5(x) (Hermite, physicists) | 32*x**5 - 160*x**3 + 120*x |
| H_6(x) (Hermite, physicists) | 64*x**6 - 480*x**4 + 720*x**2 - 120 |
| He_0(x) (Hermite, probabilists) | 1 |
| He_1(x) (Hermite, probabilists) | x |
| He_2(x) (Hermite, probabilists) | x**2 - 1 |
| He_3(x) (Hermite, probabilists) | x**3 - 3*x |
| He_4(x) (Hermite, probabilists) | x**4 - 6*x**2 + 3 |
| He_5(x) (Hermite, probabilists) | x**5 - 10*x**3 + 15*x |
| He_6(x) (Hermite, probabilists) | x**6 - 15*x**4 + 45*x**2 - 15 |
| L_0(x) (Laguerre) | 1 |
| L_1(x) (Laguerre) | -x + 1 |
| L_2(x) (Laguerre) | x**2/2 - 2*x + 1 |
| L_3(x) (Laguerre) | -x**3/6 + 3*x**2/2 - 3*x + 1 |
| L_4(x) (Laguerre) | x**4/24 - 2*x**3/3 + 3*x**2 - 4*x + 1 |
| L_5(x) (Laguerre) | -x**5/120 + 5*x**4/24 - 5*x**3/3 + 5*x**2 - 5*x + 1 |
| **Legendre expansions (coefficients verified by quadrature)** | |
| \|x\| on [-1, 1] | (1/2)*P_0 + (5/8)*P_2 - (3/16)*P_4 + (13/128)*P_6 - (17/256)*P_8 + ...; coefficient of P_(2k) = (-1)**(k+1)*(4k + 1)*(2k - 2)!/(2**(2k)*(k - 1)!*(k + 1)!) for k >= 1 (converges in L**2, pointwise at all x) |
| sign(x) on [-1, 1] | sum_(k>=0) (-1)**k*(4k + 3)*(2k)!/(2**(2k+1)*k!*(k + 1)!)*P_(2k+1)(x) = (3/2)*P_1 - (7/8)*P_3 + (11/16)*P_5 - ... |
| x**2 and x**3 | x**2 = (1/3)*P_0 + (2/3)*P_2; x**3 = (3/5)*P_1 + (2/5)*P_3 |
| x**n in Legendre polynomials | x**n = sum_(k=0..floor(n/2)) (2n - 4k + 1)*n!/(2**k*k!*(2n - 2k + 1)!!) * P_(n-2k)(x) |
| e**(a*x) in Legendre polynomials | e**(a*x) = sum_(n>=0) (2n + 1)*i_n(a)*P_n(x), i_n(a) = sqrt(pi/(2a))*I_(n+1/2)(a) (modified spherical Bessel), all a, \|x\| <= 1 |
| e**(i*k*x) in Legendre polynomials | e**(i*k*x) = sum_(n>=0) i**n*(2n + 1)*j_n(k)*P_n(x) (plane wave expansion, j_n spherical Bessel) |
| Dirac Delta / Closure for Legendre | delta(x - y) = sum_(n>=0) ((2n + 1)/2)*P_n(x)*P_n(y) on (-1, 1) (distributional) |
| ln(1 - x) and 1/(1 - x) near the endpoint (Legendre) | ln((1 - x)/2) = -1 - sum_(n>=1) ((2n + 1)/(n*(n + 1)))*P_n(x), -1 <= x < 1 |
| **Chebyshev expansions (verified numerically)** | |
| e**(a*x) | I_0(a) + 2*sum_(n>=1) I_n(a)*T_n(x), all a, \|x\| <= 1 |
| sqrt(1 - x**2) | 2/pi - (4/pi)*sum_(k>=1) T_(2k)(x)/(4k**2 - 1), \|x\| <= 1 |
| \|x\| | 2/pi + (4/pi)*sum_(k>=1) (-1)**(k+1)*T_(2k)(x)/(4k**2 - 1), \|x\| <= 1 |
| acos(x) | pi/2 - (4/pi)*sum_(k>=0) T_(2k+1)(x)/(2k + 1)**2, \|x\| <= 1 |
| 1/(a - x) (a > 1) | (1/sqrt(a**2 - 1))*(1 + 2*sum_(n>=1) rho**n*T_n(x)), rho = a - sqrt(a**2 - 1), \|x\| <= 1 (geometric convergence, rate rho) |
| **Hermite, Laguerre, Haar and Fourier-Bessel expansions (verified)** | |
| x**n in Hermite polynomials | x**n = (n!/2**n)*sum_(k=0..floor(n/2)) H_(n-2k)(x)/(k!*(n - 2k)!) |
| e**(a*x) in Hermite polynomials | e**(a*x) = e**(a**2/4)*sum_(n>=0) (a/2)**n*H_n(x)/n!, all a, x |
| x**n in Laguerre polynomials | x**n = n!*sum_(k=0..n) (-1)**k*C(n, k)*L_k(x) |
| e**(-a*x) in Laguerre polynomials | e**(-a*x) = sum_(n>=0) a**n/(1 + a)**(n+1)*L_n(x), a > -1/2, x >= 0 |
| Mehler's Formula | sum_(n>=0) (rho/2)**n/n! * H_n(x)*H_n(y) = (1 - rho**2)**(-1/2)*exp((2*x*y*rho - (x**2 + y**2)*rho**2)/(1 - rho**2)), \|rho\| < 1 |
| Hardy-Hille Formula (Laguerre) | sum_(n>=0) n!/Gamma(n + alpha + 1)*L_n^(alpha)(x)*L_n^(alpha)(y)*t**n = (x*y*t)**(-alpha/2)/(1 - t)*exp(-(x + y)*t/(1 - t))*I_alpha(2*sqrt(x*y*t)/(1 - t)), \|t\| < 1 |
| f(x) = x on [0, 1] in the Haar basis | x = 1/2 - sum_(j>=0) sum_(k=0..2**j - 1) (2**(-3j/2)/4)*h_(jk)(x); <x, h_(jk)> = -2**(-3j/2)/4 for every k |
| Haar Parseval for f = x | \|\|x\|\|**2 = 1/3 = (1/2)**2 + sum_(j>=0) 2**j*(2**(-3j)/16) = 1/4 + (1/16)*sum 4**(-j) = 1/4 + 1/12 |
| Daubechies D4 Scaling Filter | h = ((1 + sqrt(3))/(4*sqrt(2)), (3 + sqrt(3))/(4*sqrt(2)), (3 - sqrt(3))/(4*sqrt(2)), (1 - sqrt(3))/(4*sqrt(2))) = (0.4829629131, 0.8365163037, 0.2241438680, -0.1294095226); sum h_k = sqrt(2), sum h_k**2 = 1, two vanishing moments |
| 1 on (0, 1) in Fourier-Bessel (J_0) series | 1 = 2*sum_(k>=1) J_0(alpha_k*x)/(alpha_k*J_1(alpha_k)), J_0(alpha_k) = 0, 0 <= x < 1 (alpha_1 = 2.4048, alpha_2 = 5.5201, alpha_3 = 8.6537) |
| Sine series for 1 on (0, pi) | 1 = (4/pi)*sum_(k>=0) sin((2k + 1)*x)/(2k + 1), 0 < x < pi |
| Eigenfunctions of the Fixed-String Problem | y'' = -lambda*y, y(0) = y(L) = 0: lambda_n = (n*pi/L)**2, y_n = sin(n*pi*x/L), n >= 1 |
| Eigenfunctions of the Quantum Harmonic Oscillator | -y''/2 + x**2*y/2 = E*y: E_n = n + 1/2, y_n = h_n(x) (Hermite functions) |
| Eigenfunctions of the Hydrogen Radial Problem | energies E_n = -1/(2n**2) (a.u.), radial functions R_(nl)(r) ~ r**l*e**(-r/n)*L_(n-l-1)^(2l+1)(2r/n) (associated Laguerre) |

==================== LAURENT, PUISEUX, FORMAL POWER SERIES, DIRICHLET SERIES AND EULER PRODUCTS ====================


Laurent, Puiseux, and Formal Power Series:

Laurent's Theorem: f analytic on the annulus r_1 < |z - z_0| < r_2 has a unique expansion f = sum_(n=-inf..inf) c_n*(z - z_0)**n converging absolutely and locally uniformly there, c_n = (1/(2*pi*i)) oint f(w)/(w - z_0)**(n+1) dw; c_n = 0 for n < 0 iff the singularity at z_0 is removable
Classification by Laurent Principal Part: principal part sum_(n<0) c_n*(z - z_0)**n: zero -> removable; finitely many terms (pole of order m = -min n) -> pole; infinitely many -> essential singularity (Casorati-Weierstrass, Picard)
Residue and Laurent Coefficient: Res_(z=z_0) f = c_(-1); for a pole of order m: Res = (1/(m-1)!) lim d**(m-1)/dz**(m-1) [(z - z_0)**m f(z)]; for a simple pole of g/h: g(z_0)/h'(z_0)
Laurent Expansion in Different Annuli: a rational function has a different Laurent series in each annulus between consecutive pole moduli; use partial fractions and geometric series in z/a (|z| < |a|) or a/z (|z| > |a|)
Laurent Series Arithmetic: Laurent series in K((x)) multiply by the Cauchy product (finite negative parts); a nonzero series c_m*x**m + ... has inverse x**(-m)*(1/c_m + ...); K((x)) is a field of fractions of K[[x]]
Formal Power Series Ring K[[x]]: a_0 + a_1 x + ... with coefficientwise addition and Cauchy product; a unit iff a_0 != 0; K[[x]] is a local integral domain and a discrete valuation ring with valuation v(f) = min {n: a_n != 0}; complete in the x-adic topology
Formal Composition: f(g(x)) is defined in K[[x]] when g(0) = 0; (f o g)' = (f' o g)*g' (chain rule); the group of invertible series x + a_2 x**2 + ... under composition (Nottingham/Lagrange group)
Formal Exponential and Logarithm: over Q: exp(f) = sum f**n/n! for f(0) = 0 and log(1 + f) = sum (-1)**(n+1) f**n/n; exp(f + g) = exp(f)*exp(g), log(fg) = log f + log g (inverse isomorphisms between (xQ[[x]], +) and (1 + xQ[[x]], *))
Formal Derivative and Taylor Formula: D(sum a_n x**n) = sum n*a_n x**(n-1); a_n = D**n f(0)/n! over Q; in characteristic p use Hasse derivatives D**(n) x**m = C(m, n) x**(m-n)
Hensel / Newton Lifting for Power Series: if F(x, y) in K[[x]][y], y_0 in K simple root of F(0, y): there is a unique y(x) in K[[x]] with F(x, y(x)) = 0 and y(0) = y_0, obtained by Newton iteration y_(k+1) = y_k - F(x, y_k)/F_y(x, y_k) (precision doubles)
Weierstrass Preparation Theorem: F in K[[x, y]] with F(0, y) of order m in y: F = U*P with U a unit and P a monic polynomial of degree m in y with coefficients in xK[[x]] except the leading one (Weierstrass polynomial)
Newton-Puiseux Theorem: K algebraically closed of characteristic 0: every root y of P(x, y) = 0 (P a polynomial in y over K((x))) is a Puiseux series sum_(k >= k_0) a_k*x**(k/n) for some n; the field of Puiseux series union_n K((x**(1/n))) is algebraically closed
Newton Polygon Method: for P(x, y) = sum a_ij x**i y**j: the lower convex hull of the points (j, v(a_j)) has slopes -s giving the leading exponents y ~ c*x**s of the roots, c solving the characteristic (edge) polynomial; recurse on the substituted series to get all terms
Puiseux Series Branch Structure: a branch with ramification index e (smallest n with y in K((x**(1/n)))) corresponds to a cycle of e conjugate series obtained by x**(1/e) -> zeta_e*x**(1/e); the Puiseux characteristic gives the topology of the plane curve singularity
Generalized Power Series (Hahn series): K((x**G)) with well-ordered supports in an ordered group G: algebraically closed when K is algebraically closed of characteristic 0 and G divisible; contains Puiseux and Laurent series
Lagrange Reversion in K[[x]]: if f(x) = x + a_2 x**2 + ..., its compositional inverse g is unique and coefficients are given by Lagrange's formula g_n = (1/n)*[x**(n-1)] (x/f(x))**n (n >= 1)
Exponential Generating Function Operations: A(x) = sum a_n x**n/n!, B(x) = sum b_n x**n/n!: product has coefficients sum_k C(n, k)*a_k*b_(n-k) (binomial convolution); A' shifts a_(n+1); exp(A) counts set partitions into blocks counted by A
Ordinary Generating Function Operations: (sum a_n x**n)/(1 - x) gives partial sums; x*d/dx multiplies a_n by n; 1/(1 - x)*A(x/(1 - x)) is the binomial transform sum_k C(n, k) a_k; A(x**k) places a_n at index k*n
Binomial Transform: b_n = sum_(k=0..n) C(n, k)*a_k <-> a_n = sum_(k=0..n) (-1)**(n-k)*C(n, k)*b_k; generating functions B(x) = A(x/(1 - x))/(1 - x)
Cauchy Product of Formal Series and Convergence: if both series have positive radius, the product has radius at least min R_a, R_b and the formal product agrees with the analytic one
Symmetric Function Generating Functions: sum_n e_n t**n = prod_i (1 + x_i*t); sum_n h_n t**n = prod_i 1/(1 - x_i*t); sum_(n>=1) p_n t**(n-1) = sum_i x_i/(1 - x_i*t); Newton: n*e_n = sum_(k=1..n) (-1)**(k-1)*e_(n-k)*p_k
| function | Laurent / Puiseux / formal series |
|---|---|
| **Laurent series (checked)** | |
| 1/sin(x)**2 | x**-2 + 1/3 + x**2/15 + 2*x**4/189 + x**6/675 + 2*x**8/10395 + 1382*x**10/58046625 + ..., 0 < \|x\| < pi |
| 1/sinh(x)**2 | x**-2 - 1/3 + x**2/15 - 2*x**4/189 + x**6/675 - 2*x**8/10395 + 1382*x**10/58046625 + ..., 0 < \|x\| < pi |
| 1/(e**x - 1) | x**-1 - 1/2 + x/12 - x**3/720 + x**5/30240 - x**7/1209600 + x**9/47900160 + ..., 0 < \|x\| < 2*pi (= sum_(n>=0) B_n*x**(n-1)/n!) |
| e**(1/z) | sum_(n>=0) 1/(n!*z**n), 0 < \|z\| < inf (essential singularity at 0) |
| e**(z + 1/z) | sum_(n=-inf..inf) I_n(2)*z**n, z != 0 (generating function of modified Bessel I_n) |
| sin(1/z) | sum_(n>=0) (-1)**n/((2n + 1)!*z**(2n+1)), z != 0 |
| 1/(z - a) for \|z\| > \|a\| | sum_(n>=0) a**n/z**(n+1) |
| 1/(1 - z)**2 for \|z\| > 1 | sum_(n>=2) (n - 1)/z**n |
| 1/(z**2 - 1) on 0 < \|z - 1\| < 2 | 1/(2*(z - 1)) - (1/4)*sum_(n>=0) (-1)**n*(z - 1)**n/2**n |
| 1/(z**2 - 1) on \|z\| > 1 | sum_(n>=1) z**(-2n) |
| 1/(z**2 - 1) on \|z\| < 1 | -sum_(n>=0) z**(2n) |
| z/(z**2 + 1) on \|z\| > 1 | sum_(n>=0) (-1)**n*z**(-2n-1) |
| pi*cot(pi*z) near z = 0 | 1/z - 2*sum_(k>=1) zeta(2k)*z**(2k-1), 0 < \|z\| < 1 |
| Weierstrass p-function | p(z) = 1/z**2 + sum_(k>=2) (2k - 1)*G_(2k)*z**(2k-2), 0 < \|z\| < min \|omega\|, G_(2k) = sum' omega**(-2k) (g_2 = 60 G_4, g_3 = 140 G_6) |
| p(z) differential equation and coefficients | p'**2 = 4*p**3 - g_2*p - g_3; c_2 = g_2/20, c_3 = g_3/28, c_(k) = 3/((2k + 3)*(k - 3)) * sum_(m=2..k-2) c_m*c_(k-m) for k >= 4 (p = 1/z**2 + c_2 z**2 + c_3 z**4 + ...) |
| Gamma(z)*Gamma(1 - z) near integers | pi/sin(pi*z) = 1/z + 2*sum_(k>=1) (1 - 2**(1-2k))*zeta(2k)*z**(2k-1), 0 < \|z\| < 1 |
| Riemann xi/zeta near s = 1 (Laurent) | zeta(s) = 1/(s - 1) + gamma - gamma_1*(s - 1) + gamma_2*(s - 1)**2/2 - ..., see Stieltjes constants above |
| **Puiseux series (checked)** | |
| y**2 = x + x**2 | y = +-x**(1/2)*(1 + x)**(1/2) = +-(x**(1/2) + x**(3/2)/2 - x**(5/2)/8 + x**(7/2)/16 - ...), \|x\| < 1; two conjugate branches (ramification index 2) |
| y**2 = x**3 (cusp) | y = +-x**(3/2); one cycle of two conjugate Puiseux series |
| y**3 = x**2 | y = omega**k*x**(2/3), k = 0, 1, 2, omega = e**(2*pi*i/3); ramification index 3 |
| y**2 = x**2*(1 + x) (node) | y = +-x*(1 + x)**(1/2) = +-(x + x**2/2 - x**3/8 + ...): two analytic (non-ramified) branches |
| y**2 - 2*x*y + x**3 = 0 | y = x +- sqrt(x**2 - x**3) = x +- x*sqrt(1 - x): y = x*(1 + sqrt(1 - x)) or x*(1 - sqrt(1 - x)) = x*(x/2 + x**2/8 + ...) (two analytic branches) |
| y**2 = x**3 + x**4 (tacnode-type/cusp with correction) | y = +-x**(3/2)*(1 + x)**(1/2) = +-(x**(3/2) + x**(5/2)/2 - x**(7/2)/8 + ...) |
| Algebraic Function Branch at a Simple Root (Hensel) | for y**2 - 4*x*y + ... generic: the root y(x) is analytic (power series) near x_0 where the discriminant is nonzero |
| Catalan Series as a Puiseux Branch | y = (1 - sqrt(1 - 4x))/2: y = x + x**2 + 2x**3 + 5x**4 + ... (analytic branch of y = x + y**2); the other branch (1 + sqrt(1 - 4x))/2 = 1 - x - x**2 - ... near x = 0 |
| **Exponential generating functions and combinatorial series (checked)** | |
| Motzkin Numbers | M(x) = (1 - x - sqrt(1 - 2x - 3x**2))/(2x**2) = 1 + x + 2x**2 + 4x**3 + 9x**4 + 21x**5 + 51x**6 + 127x**7 + ..., \|x\| < 1/3 |
| Large Schroder Numbers | S(x) = (1 - x - sqrt(1 - 6x + x**2))/(2x) = 1 + 2x + 6x**2 + 22x**3 + 90x**4 + 394x**5 + 1806x**6 + ..., \|x\| < 3 - 2*sqrt(2) |
| Central Delannoy Numbers | 1/sqrt(1 - 6x + x**2) = sum_(n>=0) D_n*x**n = 1 + 3x + 13x**2 + 63x**3 + 321x**4 + 1683x**5 + ..., \|x\| < 3 - 2*sqrt(2) |
| Fuss-Catalan Numbers (p = 3) | B_3(x) = 1 + x*B_3(x)**3 = sum_(n>=0) C(3n, n)/(2n + 1)*x**n = 1 + x + 3x**2 + 12x**3 + 55x**4 + 273x**5 + ..., \|x\| < 4/27 |
| Fuss-Catalan Generalization (Lagrange) | B_p(x) = 1 + x*B_p(x)**p: [x**n] B_p(x)**r = r/(p*n + r)*C(p*n + r, n) (r != 0) |
| Euler Zigzag (Up/Down) Numbers | sec(x) + tan(x) = sum_(n>=0) A_n*x**n/n! with A_n = 1, 1, 1, 2, 5, 16, 61, 272, 1385, 7936, ... (alternating permutations); A_(2n) = \|E_(2n)\|, A_(2n+1) = tangent number T_(2n+1) |
| Bell Numbers | B_n = 1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147, ...: e**(e**x - 1) = sum B_n*x**n/n! |
| Stirling Numbers of the Second Kind | sum_(n>=k) S(n, k)*x**n/n! = (e**x - 1)**k/k!; S(n, k) = (1/k!) sum_(j=0..k) (-1)**(k-j)*C(k, j)*j**n |
| Stirling Numbers of the First Kind (unsigned) | sum_(n>=k) c(n, k)*x**n/n! = (-ln(1 - x))**k/k!; sum_(k) c(n, k)*y**k = y*(y + 1)*...*(y + n - 1) |
| Bernoulli Numbers EGF | x/(e**x - 1) = sum B_n*x**n/n!: B_0 = 1, B_1 = -1/2, B_2 = 1/6, B_4 = -1/30, B_6 = 1/42, B_8 = -1/30, B_10 = 5/66, B_12 = -691/2730, B_14 = 7/6 |
| Euler Numbers EGF | 1/cosh(x) = sum E_(2n)*x**(2n)/(2n)!: E_0 = 1, E_2 = -1, E_4 = 5, E_6 = -61, E_8 = 1385, E_10 = -50521 |
| Tangent Numbers | tan(x) = sum T_(2n+1)*x**(2n+1)/(2n + 1)!: T = 1, 2, 16, 272, 7936, 353792, ... |
| Genocchi Numbers | 2x/(e**x + 1) = sum G_n*x**n/n!: G_1 = 1, G_2 = -1, G_4 = 1, G_6 = -3, G_8 = 17, G_10 = -155 (G_n = 2(1 - 2**n)*B_n) |
| Bernoulli Polynomial Generating Function | x*e**(t*x)/(e**x - 1) = sum_(n>=0) B_n(t)*x**n/n!, \|x\| < 2*pi; B_n(t) = sum_(k) C(n, k)*B_k*t**(n-k) |
| Euler Polynomial Generating Function | 2*e**(t*x)/(e**x + 1) = sum_(n>=0) E_n(t)*x**n/n!, \|x\| < pi |
| Eulerian Numbers | sum_(n>=0) sum_(k) A(n, k)*t**k*x**n/n! = (t - 1)/(t - e**((t - 1)*x)); A(n, k) = number of permutations of n with k descents |
| Partition into at most k Parts / Gaussian Binomial | sum_(n>=0) p_(<=k)(n)*q**n = 1/((1 - q)(1 - q**2)...(1 - q**k)), \|q\| < 1 |
| Compositions and Fibonacci | sum_(n>=0) c_n x**n = 1/(1 - x/(1 - x)) = (1 - x)/(1 - 2x) (compositions of n: 2**(n-1) for n >= 1); compositions with parts in {1, 2}: 1/(1 - x - x**2) |

Dirichlet Series and Euler Products:

Dirichlet Series: A(s) = sum_(n>=1) a_n*n**(-s), s = sigma + i*t; a half-plane of convergence Re s > sigma_c, absolute convergence Re s > sigma_a with sigma_c <= sigma_a <= sigma_c + 1; A is analytic for Re s > sigma_c
Abscissa of Convergence: sigma_c = limsup_(N->inf) ln|A_N|/ln N when sum a_n diverges (A_N = sum_(n<=N) a_n); sigma_a = limsup ln(sum_(n<=N) |a_n|)/ln N when sum |a_n| diverges; if sum a_n converges then sigma_c <= 0
Uniqueness and Identity: a Dirichlet series that vanishes for all Re s > sigma has all a_n = 0; A(s) = B(s) for all large Re s implies a_n = b_n
Dirichlet Convolution: (sum a_n n**(-s))*(sum b_n n**(-s)) = sum (a * b)_n n**(-s), (a * b)_n = sum_(d|n) a_d*b_(n/d); the product of series converges absolutely wherever both do
Euler Product for Completely Multiplicative a_n: sum a_n n**(-s) = prod_(p prime) 1/(1 - a_p*p**(-s)) for Re s > sigma_a
Euler Product for Multiplicative a_n: sum a_n n**(-s) = prod_p (sum_(k>=0) a_(p**k)*p**(-k*s)), Re s > sigma_a
Perron's Formula: sum_(n<=x)' a_n = (1/(2*pi*i)) integral(c - i*inf..c + i*inf) A(s)*x**s/s ds, c > max(0, sigma_a), x not an integer (' halves the term at x = n)
Landau's Theorem (non-negative coefficients): if a_n >= 0 then the real point sigma_c of A(s) is a singularity of A; the abscissa of convergence is the first singularity on the real axis
Bohr's Theorem on Absolute Convergence: sigma_a - sigma_c <= 1 in general, and every value in [0, 1] occurs; for a series with bounded coefficients sigma_c <= sigma_u <= sigma_a <= 1
Mellin Transform Connection: sum a_n*f(n*x) has Mellin transform F(s)*A(s) in s: integral(0..inf) x**(s-1) sum a_n f(n x) dx = F(s)*sum a_n*n**(-s)
Riemann Hypothesis: all nontrivial zeros of zeta(s) lie on the line Re s = 1/2; equivalent to sum_(n<=x) mu(n) = O(x**(1/2 + eps)) and to pi(x) = li(x) + O(sqrt(x)*ln x)
Prime Number Theorem: pi(x) ~ x/ln x, psi(x) = sum_(n<=x) Lambda(n) ~ x; equivalent to zeta(1 + i*t) != 0 for all real t
Mertens' Theorems: sum_(p<=x) ln(p)/p = ln x + O(1); sum_(p<=x) 1/p = ln ln x + M + O(1/ln x), M = 0.2614972128...; prod_(p<=x) (1 - 1/p) ~ e**(-gamma)/ln x
Dirichlet L-function: L(s, chi) = sum chi(n)*n**(-s) = prod_p (1 - chi(p)*p**(-s))**(-1), Re s > 1; for non-principal chi converges for Re s > 0; L(1, chi) != 0 (Dirichlet's theorem on primes in arithmetic progressions)
Functional Equation of L-functions: for a primitive character chi mod q: Lambda(s, chi) = (q/pi)**((s+a)/2)*Gamma((s + a)/2)*L(s, chi) = (tau(chi)/(i**a*sqrt(q)))*Lambda(1 - s, conj(chi)), a = 0 for even, 1 for odd chi
Special L-values: L(1, chi_4) = pi/4; L(2, chi_4) = G; L(3, chi_4) = pi**3/32; L(1, chi_(-3)) = pi/(3*sqrt(3)); L(0, chi) = -B_(1, chi) = -(1/q) sum a*chi(a) for odd chi
Hurwitz and Lerch Series: zeta(s, a) = sum_(n>=0) (n + a)**(-s), Re s > 1; Hurwitz formula zeta(1 - s, a) = (2*Gamma(s)/(2*pi)**s) sum_(n>=1) cos(pi*s/2 - 2*pi*n*a)/n**s for Re s > 1, 0 < a <= 1
Epstein Zeta and Lattice Sums: Z(s) = sum'_(m,n) (m**2 + n**2)**(-s) = 4*zeta(s)*L(s, chi_4), Re s > 1 (Dedekind zeta of Q(i) is zeta(s)*L(s, chi_4))
Wiener-Ikehara Tauberian Theorem: if A(s) = sum a_n n**(-s) with a_n >= 0 extends to Re s >= 1 except a simple pole at s = 1 with residue c, then sum_(n<=x) a_n ~ c*x (Wiener-Ikehara Tauberian theorem)
| Dirichlet series | identity and conditions |
|---|---|
| **Multiplicative functions and their Dirichlet series (numerically checked)** | |
| sum_(n>=1) 1/n**s | zeta(s), Re s > 1 |
| sum_(n>=1) mu(n)*n**(-s) | 1/zeta(s), Re s > 1 |
| sum_(n>=1) \|mu(n)\|*n**(-s) | zeta(s)/zeta(2s), Re s > 1 |
| sum_(n>=1) lambda(n)*n**(-s) (Liouville) | zeta(2s)/zeta(s), Re s > 1 |
| sum_(n>=1) d(n)*n**(-s) | zeta(s)**2, Re s > 1 |
| sum_(n>=1) sigma(n)*n**(-s) | zeta(s)*zeta(s - 1), Re s > 2 |
| sum_(n>=1) phi(n)*n**(-s) | zeta(s - 1)/zeta(s), Re s > 2 |
| sum_(n>=1) d(n)**2*n**(-s) | zeta(s)**4/zeta(2s), Re s > 1 (Ramanujan) |
| sum_(n>=1) sigma(n)**2*n**(-s) | zeta(s)*zeta(s - 1)**2*zeta(s - 2)/zeta(2s - 2), Re s > 3 (Ramanujan, a = b = 1) |
| sum_(n>=1) sigma(n)*d(n)*n**(-s) | zeta(s)**2*zeta(s - 1)**2/zeta(2s - 1), Re s > 2 (Ramanujan, a = 1, b = 0) |
| sum_(n>=1) sigma_a(n)*n**(-s) | zeta(s)*zeta(s - a), Re s > max(1, 1 + Re a) |
| sum_(n>=1) 2**omega(n)*n**(-s) | zeta(s)**2/zeta(2s), Re s > 1 (omega(n) = number of distinct prime factors; 2**omega(n) = number of squarefree divisors) |
| sum_(n>=1) sigma_a(n)*sigma_b(n)*n**(-s) | zeta(s)*zeta(s - a)*zeta(s - b)*zeta(s - a - b)/zeta(2s - a - b), Re s > max(1, 1 + a, 1 + b, 1 + a + b) (Ramanujan) |
| sum_(n>=1) r_2(n)*n**(-s) | 4*zeta(s)*L(s, chi_4), Re s > 1 (r_2(n) = number of representations as a sum of two squares) |
| sum_(n>=1) gcd-type: sum_(n>=1) (sum_(k=1..n) gcd(k, n))*n**(-s) | zeta(s - 1)**2/zeta(s), Re s > 2 (Pillai function) |
| sum_(n>=1) Lambda(n)*n**(-s) | -zeta'(s)/zeta(s), Re s > 1 (Lambda = von Mangoldt function) |
| sum_(n>=1) ln(n)*n**(-s) | -zeta'(s), Re s > 1 |
| sum_(n>=1) omega(n)*n**(-s) | zeta(s)*P(s), P(s) = sum_p p**(-s) the prime zeta function, Re s > 1 |
| sum_(n>=1) Omega(n)*n**(-s) | zeta(s)*sum_(k>=1) P(k*s) |
| Prime Zeta Function | P(s) = sum_p p**(-s) = sum_(k>=1) mu(k)/k * ln(zeta(k*s)), Re s > 1; P(s) ~ ln(1/(s - 1)) as s -> 1+ |
| sum_(n>=1) 1/n**s over n with fixed residue class | sum_(n = a mod q) n**(-s) = q**(-s)*zeta(s, a/q) (Hurwitz zeta) |
| sum_(n>=1) chi(n)*n**(-s) with chi = chi_4 (mod 4) | beta(s) = 4**(-s)*(zeta(s, 1/4) - zeta(s, 3/4)) = 1 - 3**(-s) + 5**(-s) - 7**(-s) + ... |
| sum_(n>=1) (-1)**(n-1)*n**(-s) | eta(s) = (1 - 2**(1-s))*zeta(s), Re s > 0 |
| Dirichlet Series of the Characteristic Function of Squares | sum_(n>=1) n**(-2s) = zeta(2s) |
| Dirichlet Series of Squarefree Numbers | sum_(n squarefree) n**(-s) = zeta(s)/zeta(2s) |
| Dirichlet Series of k-free Numbers | sum_(n k-free) n**(-s) = zeta(s)/zeta(k*s) |
| Dirichlet Series of Powerful Numbers | sum_(n powerful) n**(-s) = zeta(2s)*zeta(3s)/zeta(6s) |
| Dirichlet Series of Jordan's Totient | sum J_k(n)*n**(-s) = zeta(s - k)/zeta(s), J_k(n) = n**k*prod_(p\|n) (1 - p**(-k)) |
| Dirichlet Series of Ramanujan Sum | sum_(n>=1) c_n(m)*n**(-s) = sigma_(1-s)(m)/zeta(s), Re s > 1 |
| **Summatory function asymptotics** | |
| sum_(n<=x) d(n) | x*ln(x) + (2*gamma - 1)*x + O(x**(1/3)) (Dirichlet divisor problem: exponent theta in [1/4, 131/416]) |
| sum_(n<=x) sigma(n) | pi**2*x**2/12 + O(x*ln x) |
| sum_(n<=x) phi(n) | 3*x**2/pi**2 + O(x*ln x) |
| sum_(n<=x) mu(n)**2 | 6*x/pi**2 + O(sqrt(x)) |
| sum_(n<=x) mu(n) | o(x) (equivalent to the PNT); O(x**(1/2 + eps)) iff the Riemann hypothesis holds |
| sum_(n<=x) Lambda(n) | psi(x) ~ x; psi(x) = x - sum_rho x**rho/rho - ln(2*pi) - (1/2)*ln(1 - x**(-2)) (explicit formula over nontrivial zeros rho) |
| sum_(n<=x) r_2(n) | pi*x + O(x**(1/3)) (Gauss circle problem: number of lattice points in a disc of radius sqrt(x)) |
| sum_(n<=x) 1/n | ln x + gamma + O(1/x) |
| sum_(p<=x) 1/p | ln ln x + M + O(1/ln x), M = 0.2614972128... (Meissel-Mertens constant) |
| prod_(p<=x) (1 - 1/p) | e**(-gamma)/ln(x)*(1 + O(1/ln x)) (Mertens' third theorem) |

==================== ASYMPTOTIC SERIES, BOREL SUMMATION, AND SUMMABILITY METHODS ====================


Asymptotic Series and Methods:

Poincare Asymptotic Series: f(x) ~ sum_(n>=0) a_n*(x - x_0)**(-n) as x -> inf iff for each N: f(x) - sum_(n=0..N) a_n*x**(-n) = O(x**(-N-1)) (no convergence required; coefficients unique)
Asymptotic Scale: a sequence phi_n with phi_(n+1) = o(phi_n); f ~ sum a_n*phi_n(x) iff f - sum_(n<N) a_n*phi_n = O(phi_N); series in x**(-n), x**(-n/m), (ln x)**(-n), or e**(-n*x) are standard scales
Optimal Truncation (Superasymptotics): for a divergent asymptotic series with terms a_n ~ n!/A**n*x**(-n), the error is minimal when truncating just before the smallest term (n ~ A*x) and is of size ~ sqrt(2*pi*A*x)*e**(-A*x) (exponentially small)
Gevrey-1 Condition: f ~ sum a_n*x**n with |a_n| <= C*A**n*n!: Borel summable in directions avoiding singularities of the Borel transform; resurgence relates divergent growth to exponentially small corrections
Watson's Lemma: I(x) = integral(0..T) e**(-x*t)*f(t) dt with f(t) ~ sum a_n*t**(n + beta - 1) as t -> 0+ (beta > 0): I(x) ~ sum a_n*Gamma(n + beta)/x**(n+beta) as x -> +inf
Laplace's Method: integral(a..b) f(t)*e**(x*g(t)) dt with g having a unique interior maximum at c, g''(c) < 0, f(c) != 0: ~ f(c)*e**(x*g(c))*sqrt(2*pi/(x*|g''(c)|)) as x -> +inf; full series by Watson's lemma after the change of variable g(c) - g(t) = s
Stirling's Formula via Laplace's Method: Gamma(x + 1) = integral(0..inf) t**x*e**(-t) dt ~ sqrt(2*pi*x)*(x/e)**x*(1 + 1/(12x) + 1/(288x**2) - 139/(51840x**3) - 571/(2488320x**4) + ...)
Method of Stationary Phase: integral f(t)*e**(i*x*phi(t)) dt with phi'(c) = 0, phi''(c) != 0: ~ f(c)*sqrt(2*pi/(x*|phi''(c)|))*e**(i*x*phi(c) + i*(pi/4)*sign(phi''(c))) as x -> +inf
Method of Steepest Descent (Saddle Point): integral over C of f(z)*e**(x*h(z)) dz with saddle point h'(z_0) = 0, deform C through z_0 along the steepest descent path: ~ f(z_0)*e**(x*h(z_0))*sqrt(2*pi/(-x*h''(z_0))) (direction chosen so that Re(h'' * dz**2) < 0)
Stokes Phenomenon: the coefficients of subdominant exponentials in an asymptotic expansion jump across Stokes lines (where the subdominant term is maximally small relative to the dominant one); the jump is smooth (error function) across a Stokes layer of width O(x**(-1/2)) (Berry smoothing)
Stokes Structure of the Airy Function: Ai(z) ~ e**(-zeta)/(2*sqrt(pi)*z**(1/4))*sum (-1)**k*u_k/zeta**k, zeta = (2/3)*z**(3/2), holds for |arg z| < pi; Stokes lines (e**(-zeta) maximally dominant over e**(zeta)) at arg z = +-2*pi/3, anti-Stokes lines (|e**(-zeta)| = |e**(zeta)|) at arg z = +-pi/3 and pi
Borel Summation: a_n*x**n formal series with Borel transform B(t) = sum a_n*t**n/n! analytically continuable to a neighborhood of [0, inf): S(x) = integral(0..inf) e**(-t)*B(x*t) dt = (1/x) integral(0..inf) e**(-s/x)*B(s) ds, defined and asymptotic to the series
Borel Summation of Euler's Series: sum_(n>=0) (-1)**n*n!*x**n ~ integral(0..inf) e**(-t)/(1 + x*t) dt = e**(1/x)*E_1(1/x)/x (x > 0)
Laplace-Borel Singularities: singularities of the Borel transform B(t) at t = A_k (nonzero) correspond to exponentially small terms e**(-A_k/x) of the resurgent structure; positive real singularities obstruct Borel summability on the positive axis (lateral summation S_(+-) differs by Stokes constants)
Pade Summation of Divergent Series: the diagonal Pade approximants [N/N] of the series sum a_n*x**n often converge where the series diverges (Stieltjes series: guaranteed convergence); also Borel-Pade, Euler-Pade, and continued-fraction acceleration
Stieltjes Series and Moment Problem: f(x) = integral(0..inf) dmu(t)/(1 + x*t) ~ sum (-1)**n*m_n*x**n with moments m_n = integral t**n dmu; Carleman's condition sum m_n**(-1/(2n)) = inf ensures determinacy and convergence of Pade approximants to f
Endpoint Asymptotics by Repeated Integration by Parts: integral(a..b) f(t)*e**(i*x*t) dt ~ e**(i*x*t)/(i*x)*sum_(k>=0) (-1)**k*f**(k)(t)/(i*x)**k evaluated between a and b (f smooth, x -> inf; Riemann-Lebesgue decay with exact endpoint series)
Euler-Maclaurin as an Asymptotic Series: sum_(k=a..b) f(k) ~ integral(a..b) f + (f(a) + f(b))/2 + sum_(j>=1) B_(2j)/(2j)!*(f**(2j-1)(b) - f**(2j-1)(a)); generally divergent, remainder controlled by integral of |f**(2p)|
Abel-Plana Formula: sum_(n=0..inf) f(n) = integral(0..inf) f(x) dx + f(0)/2 + i*integral(0..inf) (f(i*t) - f(-i*t))/(e**(2*pi*t) - 1) dt, f analytic in Re z >= 0 with growth conditions (exact, not asymptotic)
Abel-Plana (alternating): sum_(n=0..inf) (-1)**n*f(n) = f(0)/2 + i*integral(0..inf) (f(i*t) - f(-i*t))/(2*sinh(pi*t)) dt
Euler-Maclaurin Remainder: R_p = -integral(a..b) P_(2p)(x)*f**(2p)(x)/(2p)! dx with P_n the periodic Bernoulli function; |R_p| <= (2*zeta(2p)/(2*pi)**(2p)) integral |f**(2p)| dx
| function | asymptotic series (x -> +inf unless stated) |
|---|---|
| **Stirling, erfc, exponential integrals (numerically checked)** | |
| Gamma(x) (Stirling series) | sqrt(2*pi/x)*(x/e)**x*(1 + 1/(12x) + 1/(288x**2) - 139/(51840x**3) - 571/(2488320x**4) + 163879/(209018880x**5) + 5246819/(75246796800x**6) - ...), x -> +inf, \|arg x\| < pi |
| n! (Stirling) | sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12n) + 1/(288n**2) - 139/(51840n**3) - ...); 1 + 1/(12n) <= n!/(sqrt(2*pi*n)*(n/e)**n) <= e**(1/(12n)) (Robbins bounds) |
| ln(Gamma(x)) (Stirling series) | (x - 1/2)*ln(x) - x + (1/2)*ln(2*pi) + sum_(k=1..N) B_(2k)/(2k*(2k - 1)*x**(2k-1)) + R_N, R_N bounded by the first omitted term (for x > 0) |
| psi(x) (digamma asymptotic) | ln(x) - 1/(2x) - sum_(k>=1) B_(2k)/(2k*x**(2k)) = ln x - 1/(2x) - 1/(12x**2) + 1/(120x**4) - 1/(252x**6) + ... |
| Beta function / binomial asymptotics | C(2n, n) ~ 4**n/sqrt(pi*n)*(1 - 1/(8n) + 1/(128n**2) + 5/(1024n**3) - ...) |
| Gamma(x + a)/Gamma(x + b) (Tricomi-Erdelyi) | x**(a-b)*(1 + (a - b)*(a + b - 1)/(2x) + ...), x -> +inf |
| erfc(x) (asymptotic series) | e**(-x**2)/(sqrt(pi)*x) * sum_(n=0..N) (-1)**n*(2n - 1)!!/(2x**2)**n = e**(-x**2)/(sqrt(pi)*x)*(1 - 1/(2x**2) + 3/(4x**4) - 15/(8x**6) + ...), x -> +inf, \|arg x\| < 3*pi/4 |
| E_1(x) (asymptotic series) | e**(-x)/x * sum_(n>=0) (-1)**n*n!/x**n = e**(-x)/x*(1 - 1/x + 2/x**2 - 6/x**3 + 24/x**4 - ...), \|arg x\| < 3*pi/2 |
| Ei(x) (asymptotic series) | e**x/x * sum_(n>=0) n!/x**n = e**x/x*(1 + 1/x + 2/x**2 + 6/x**3 + ...), x -> +inf |
| Si(x) and Ci(x) (asymptotic) | Si(x) = pi/2 - cos(x)/x*(1 - 2!/x**2 + 4!/x**4 - ...) - sin(x)/x**2*(1 - 3!/x**2 + 5!/x**4 - ...); Ci(x) = sin(x)/x*(1 - 2!/x**2 + ...) - cos(x)/x**2*(1 - 3!/x**2 + ...) |
| Fresnel integrals (asymptotic) | C(x) = 1/2 + f(x)*sin(pi*x**2/2) - g(x)*cos(pi*x**2/2), S(x) = 1/2 - f(x)*cos(pi*x**2/2) - g(x)*sin(pi*x**2/2), f(x) ~ 1/(pi*x)*(1 - 3/(pi*x**2)**2 + ...), g(x) ~ 1/(pi**2*x**3)*(1 - 15/(pi*x**2)**2 + ...) |
| Incomplete Gamma Gamma(a, x) (asymptotic) | x**(a-1)*e**(-x)*(1 + (a - 1)/x + (a - 1)(a - 2)/x**2 + ...), x -> +inf |
| Bessel J_nu(x), Y_nu(x) (Hankel) | J_nu(x) ~ sqrt(2/(pi*x))*(cos(chi)*sum_k (-1)**k*a_(2k)(nu)/x**(2k) - sin(chi)*sum_k (-1)**k*a_(2k+1)(nu)/x**(2k+1)), chi = x - nu*pi/2 - pi/4, a_k(nu) = ((4nu**2 - 1)(4nu**2 - 9)...(4nu**2 - (2k - 1)**2))/(k!*8**k) |
| Bessel K_nu(x) (large x) | K_nu(x) ~ sqrt(pi/(2x))*e**(-x)*sum_(k>=0) a_k(nu)/x**k, a_k as above |
| Bessel I_nu(x) (large x) | I_nu(x) ~ e**x/sqrt(2*pi*x)*sum_(k>=0) (-1)**k*a_k(nu)/x**k (plus an exponentially small e**(-x) term that is invisible on the positive axis) |
| Bessel Transition and Debye Asymptotics | J_nu(nu*sech(alpha)) ~ e**(nu*(tanh(alpha) - alpha))/sqrt(2*pi*nu*tanh(alpha)), nu -> inf, alpha > 0 (Debye); J_nu(nu + a*nu**(1/3)) ~ (2/nu)**(1/3)*Ai(-2**(1/3)*a) (Airy transition) |
| Zeta Function at Large Arguments | zeta(s) = 1 + 2**(-s) + 3**(-s) + ... = 1 + 2**(-s) + O(3**(-s)), s -> +inf; zeta(s) - 1 ~ 2**(-s) |
| Partition Function (Hardy-Ramanujan) | p(n) ~ e**(pi*sqrt(2n/3))/(4*n*sqrt(3)) as n -> inf; relative error O(n**(-1/2)) |
| Asymptotics of Bernoulli numbers | B_(2n) ~ (-1)**(n+1)*4*sqrt(pi*n)*(n/(pi*e))**(2n) as n -> inf; \|B_(2n)\| = 2*(2n)!*zeta(2n)/(2*pi)**(2n) |
| Asymptotics of Euler numbers | \|E_(2n)\| ~ 8*sqrt(n/pi)*(4n/(pi*e))**(2n) |
| Central Binomial Coefficient and Catalan Numbers | C_n = C(2n, n)/(n + 1) ~ 4**n/(n**(3/2)*sqrt(pi))*(1 - 9/(8n) + ...) |
| Fibonacci Numbers | F_n = (phi**n - psi**n)/sqrt(5) ~ phi**n/sqrt(5) (exponentially accurate), phi = (1 + sqrt(5))/2 |
| Harmonic Numbers | H_n ~ ln n + gamma + 1/(2n) - 1/(12n**2) + 1/(120n**4) - ... |
| Number of Primes | pi(x) ~ x/ln x*(1 + 1/ln x + 2/ln(x)**2 + 6/ln(x)**3 + ...) ~ li(x) |
| Airy and Parabolic Cylinder Asymptotics (WKB) | y'' = x*y type: y ~ x**(-1/4)*e**(+-(2/3)*x**(3/2)); WKB: y ~ Q(x)**(-1/4)*e**(+-integral sqrt(Q) dx)*(1 + O(1/lambda)) for y'' = lambda**2*Q(x)*y, lambda -> inf |
| Laplace Method Example (n!) | integral(0..inf) t**n*e**(-t) dt ~ sqrt(2*pi*n)*(n/e)**n (Gaussian approximation at the maximum t = n) |
| Method of Steepest Descent Example (Airy) | Ai(x) = (1/(2*pi*i)) integral exp(t**3/3 - x*t) dt ~ e**(-(2/3)*x**(3/2))/(2*sqrt(pi)*x**(1/4)) from the saddle t = sqrt(x) |
| Watson's Lemma Example | integral(0..inf) e**(-x*t)/(1 + t) dt ~ 1/x - 1/x**2 + 2/x**3 - 6/x**4 + ... = e**x*E_1(x) |

Summability Methods and Tauberian Theorems:

Knopp-Euler Method (E, q): s_n^(E,q) = (1/(1 + q)**n)*sum_(k=0..n) C(n, k)*q**(n-k)*s_k for q > 0; regular (convergence implies the same limit); (E, q) sums sum z**n beyond the unit disc for z in the disc |z + q| < 1 + q
Ramanujan Summation: for smooth f the Ramanujan sum is C = -f(0)/2 - sum_(k>=1) B_(2k)/(2k)!*f**(2k-1)(0) (read formally/asymptotically): for f(n) = n**m it gives zeta(-m): -1/12 (m = 1), -1/2 (m = 0), 1/120 (m = 3)
Acceleration - Cohen-Villegas-Zagier: for S = sum_(k>=0) (-1)**k*a_k with a_k = integral(0..1) x**k dmu(x) (a_k moments of a positive measure): d = (3 + sqrt(8))**n, d = (d + 1/d)/2, b = -1, c = -d, s = 0; for k = 0..n-1: c = b - c, s += c*a_k, b = (k + n)*(k - n)*b/((k + 1/2)*(k + 1)); then S ~ s/d with error O(5.828**(-n))
Acceleration - Levin Transformations: Levin u-, t-, v-transforms use the remainder estimates omega_n = (n + beta)*a_n, a_n, a_n*a_(n+1)/(a_n - a_(n+1)) respectively in a nonlinear weighted difference of partial sums; effective for logarithmically convergent and alternating series
Regular Summability Method: a summation method assigning S to a series is regular if it assigns the ordinary sum to every convergent series; Silverman-Toeplitz: the matrix method s_n -> sum_k t_(nk)*s_k is regular iff sum_k |t_(nk)| <= M, t_(nk) -> 0 for each k, and sum_k t_(nk) -> 1
Cesaro Summability (C, 1): S = lim_(N->inf) (s_1 + ... + s_N)/N where s_n = a_1 + ... + a_n; convergence implies (C, 1) summability to the same value; example 1 - 1 + 1 - ... = 1/2
Cesaro Summability (C, k): (C, k) mean s_n^(k) = sum_(j<=n) C(n - j + k - 1, k - 1)*s_j/C(n + k, k); (C, k) summable implies (C, k + 1) summable (same value); for k = 0 ordinary convergence
Holder Summability (H, k): iterated arithmetic means s_n -> (s_1 + ... + s_n)/n applied k times; (H, k) and (C, k) are equivalent for every integer k >= 1 (Knopp-Schnee theorem)
Abel Summability: S = lim_(x->1-) sum a_n*x**n (series convergent for |x| < 1); (C, k) summability implies Abel summability with the same value, and Abel's theorem: convergence implies Abel summability
Borel Summability (exponential method): S = lim_(t->inf) e**(-t)*sum_(n>=0) s_n*t**n/n! (sum method) or the Borel integral sum a_n*t**n/n! integrated against e**(-t); Borel summability implies Abel summability for regular series
Euler Transformation of Series: sum_(n>=0) (-1)**n*a_n = sum_(k>=0) (-1)**k*(Delta**k a)_0/2**(k+1) with (Delta**k a)_0 = sum_(j) (-1)**(k-j)*C(k, j)*a_j (forward differences); accelerates alternating series with smooth a_n
Riesz Means (R, lambda_n, k): S = lim_(x->inf) sum_(lambda_n < x) (1 - lambda_n/x)**k*a_n; for lambda_n = n and k = 1 reduces to the (C, 1) means; Riesz summability gives the Dirichlet-series analog of Cesaro summability
Norlund Means: with weights p_n >= 0 and P_n = p_0 + ... + p_n: S = lim (p_(n)*s_0 + p_(n-1)*s_1 + ... + p_0*s_n)/P_n (regular iff p_n/P_n -> 0); includes Cesaro (p_n = C(n + k - 1, n))
Mittag-Leffler Star Summation: for f analytic at 0, the Mittag-Leffler star (all points reachable by rays avoiding singularities) is the region where the Mittag-Leffler / Borel-type polynomial sums converge to the analytic continuation
Cauchy-Euler Summation of Geometric-Type Series: sum_(n>=0) z**n = 1/(1 - z) is assigned by Abel/Euler/Borel summation for all z != 1 in the Mittag-Leffler star; e.g. z = -1 gives 1/2, z = 2 gives -1 (formal value)
Zeta Regularization: sum_(n>=1) n**(-s) is assigned zeta(s); sum n**k := zeta(-k) = -B_(k+1)/(k + 1): 1 + 1 + 1 + ... = -1/2, 1 + 2 + 3 + ... = -1/12, 1 + 4 + 9 + ... = 0, 1 + 8 + 27 + ... = 1/120
Smoothed Asymptotics Approach: for a smooth cutoff eta (eta(0) = 1, compact support): sum n*eta(n/N) = N**2*c_0 - 1/12 + O(1/N) with c_0 = integral x*eta(x) dx: the finite constant term -1/12 is cutoff-independent (Tao's smoothed sum)
Dirichlet-Series Regularization: sum a_n := value of the analytic continuation of sum a_n*n**(-s) to s = 0 (zeta regularization), e.g. sum (-1)**(n-1) = eta(0) = 1/2, sum (-1)**(n-1)*n = eta(-1) = 1/4
Hardy's Tauberian Theorem: if a_n = O(1/n) and sum a_n*x**n -> S as x -> 1- (Abel summable) then sum a_n converges to S; Tauber's original: a_n = o(1/n) suffices
Littlewood's Tauberian Theorem: a_n = O(1/n) is enough: if sum a_n*x**n -> S as x -> 1- and a_n = O(1/n) then sum a_n converges to S (Littlewood 1911)
Karamata's Tauberian Theorem: a_n >= 0 and sum a_n*e**(-n*t) ~ t**(-rho)*L(1/t) as t -> 0+ (rho >= 0, L slowly varying) implies sum_(n<=N) a_n ~ N**rho*L(N)/Gamma(rho + 1)
Hardy-Littlewood Karamata (Ordinary Version): a_n >= 0 and sum a_n*x**n ~ 1/(1 - x)**rho as x -> 1- imply sum_(n<=N) a_n ~ N**rho/Gamma(rho + 1)
Wiener's Tauberian Theorem: if f in L**1(R) with nonvanishing Fourier transform and f * g -> a*integral f for bounded g with slowly oscillating behavior, then h * g -> a*integral h for all h in L**1 (basis of the PNT proofs)
Frobenius Theorem (Abel and Cesaro): Cesaro (C, 1) summable implies Abel summable to the same sum (Frobenius 1880), and (C, k) summability implies Abel summability
Summability of Fourier Series (Fejer): the (C, 1) means of the Fourier series of a continuous periodic function converge uniformly to f; the Fourier series of an L**1 function is (C, 1) summable almost everywhere to f (Lebesgue); Abel-Poisson means converge to f at every Lebesgue point
Summability of Power Series Outside the Disc: the Borel polygon / Mittag-Leffler star: sum z**n is Borel summable for Re z < 1 (to 1/(1 - z)); Euler (E, q) summation of sum z**n converges for |z + q| < 1 + q, i.e. in a disc around -q extending beyond |z| < 1
Acceleration - Aitken Delta-Squared: s_n' = s_n - (s_(n+1) - s_n)**2/(s_(n+2) - 2*s_(n+1) + s_n); exact for geometric-type sequences s_n = S + c*r**n; iterate for repeated acceleration
Acceleration - Shanks Transform and Wynn Epsilon: e_k(s_n) = det of Hankel-type ratios; epsilon algorithm: eps_(-1)^(n) = 0, eps_0^(n) = s_n, eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)); even columns eps_(2k)^(n) are Pade approximants [n + k/k] when s_n are partial sums of a power series
Acceleration - Richardson Extrapolation: if s(h) = S + c_1*h**p_1 + c_2*h**p_2 + ..., then (2**(p_1)*s(h/2) - s(h))/(2**(p_1) - 1) eliminates the h**p_1 term; repeated gives Romberg integration
Acceleration - Euler-Maclaurin Tail Estimation: sum_(n>N) f(n) = integral(N..inf) f - f(N)/2 - sum_(k>=1) B_(2k)/(2k)!*f**(2k-1)(N) + R: gives high accuracy for slowly convergent monotone series
Acceleration - Kummer's Transformation: if b_n ~ a_n with known sum B = sum b_n and lim a_n/b_n = c != 0: sum a_n = c*B + sum (1 - c*b_n/a_n)*a_n, the new series converging faster
Acceleration - Euler-Maclaurin vs Pade: Euler-Maclaurin accelerates smooth monotone series; Shanks/epsilon/Pade work for power-series partial sums; Levin-type transforms handle logarithmic convergence (a_n ~ n**(-s))
| series | summability result |
|---|---|
| **Classical divergent series assigned values (checked where numerical)** | |
| 1 - 1 + 1 - 1 + ... (Grandi) | (C, 1) = Abel = Borel = 1/2 (not convergent) |
| 1 - 2 + 3 - 4 + ... | Abel sum 1/4 = eta(-1); (C, 2) = 1/4; not (C, 1) summable |
| 1 - 1 + 1 - 1 + ... (partial-sum oscillation) | partial sums 1, 0, 1, 0, ... -> (C, 1) limit 1/2 |
| 1 - 3 + 5 - 7 + ... (odd numbers alternating) | Abel sum 0 (sum_(n>=0) (-1)**n*(2n + 1)*x**n = (1 - x)/(1 + x)**2 -> 0) |
| 1 - 4 + 9 - 16 + ... | Abel sum 0 = eta(-2) (sum (-1)**n*n**2*x**n = x*(1 - x)/(1 + x)**3 -> 0) |
| 1 + 2 + 3 + 4 + ... (zeta-regularized / Ramanujan) | -1/12 = zeta(-1); smoothed: sum n*eta(n/N) = c_0*N**2 - 1/12 + O(1/N) |
| 1 + 1 + 1 + 1 + ... (zeta-regularized) | -1/2 = zeta(0) |
| 1 + 4 + 9 + 16 + ... | 0 = zeta(-2) |
| 1 + 8 + 27 + 64 + ... | 1/120 = zeta(-3) |
| 1 + 2 + 4 + 8 + ... (geometric, r = 2) | Abel/Euler/Borel (analytic continuation of 1/(1 - r)): -1; not Cesaro summable |
| 1 + r + r**2 + ... for \|r\| > 1, r != 1 (Borel/Euler regularization) | 1/(1 - r) in the Mittag-Leffler star (all r except [1, inf)) |
| sum_(n>=0) (-1)**n*n!*x**n (Euler's divergent series) | Borel sum e**(1/x)*E_1(1/x)/x for x > 0; asymptotic series at x -> 0+; Pade [N/N] converges to the same value |
| sum_(n>=1) (-1)**(n+1)*n**k (k >= 0) | Abel/zeta: eta(-k) = (1 - 2**(k+1))*zeta(-k) = (2**(k+1) - 1)*B_(k+1)/(k + 1): k = 0: 1/2, k = 1: 1/4, k = 2: 0, k = 3: -1/8 |
| sum_(n>=1) sin(n*x) (Abel) | (1/2)*cot(x/2), x not in 2*pi*Z (Abel sum, bounded partial sums average) |
| sum_(n>=0) cos(n*x) (Abel) | 1/2 (x not in 2*pi*Z) |
| sum_(n>=1) n*cos(n*x) (Abel) | -1/(4*sin(x/2)**2) (x not in 2*pi*Z) |
| 1/2 - 1 + 3/2 - ... (power-type) reference: eta(0) = 1/2, eta(-1) = 1/4 | consistent with Abel sums of sum (-1)**(n-1)*n**k |
| prod_(n>=1) n (zeta-regularized product) | sqrt(2*pi) (from -zeta'(0) = ln(sqrt(2*pi)): prod n = e**(-zeta'(0))) |
| Zeta-regularized Product of n + a | prod_(n>=0) (n + a) = sqrt(2*pi)/Gamma(a) (Lerch, from -zeta'(0, a) = ln(sqrt(2*pi)/Gamma(a))) |
| **Summability comparison table** | |
| Convergent -> (C, 1) | Cesaro (C, 1) is regular: s_n -> S implies (s_1 + ... + s_n)/n -> S |
| (C, k) -> (C, k + 1) | each (C, k) is included in (C, k + 1) with the same value; the converse fails (1 - 2 + 3 - ... is (C, 2) but not (C, 1)) |
| (C, k) -> Abel | every (C, k) summable series is Abel summable to the same value |
| Abel -> Borel? | Borel and Abel are consistent when both apply; Borel summability of a series with Borel transform of exponential type implies Abel summability |
| Consistency of Regular Methods | two regular methods of the same type (e.g. Cesaro (C, k), Abel, Borel, Euler) assign the same value to every series both sum (Hardy's consistency theorem for the classical methods); inclusion holds as C(k) subset Abel subset Borel for sequence-to-function methods of exponential type |
| Non-regular Example (Ramanujan constant) | Ramanujan sum C(1) of sum n is -1/12 but zeta-regularization is not a regular matrix method (not linear shift-invariant in general) |
| Cesaro Sum of Fourier Series at a Jump | sigma_N f(x0) -> (f(x0+) + f(x0-))/2 (Fejer); partial sums S_N oscillate with Gibbs overshoot, sigma_N does not |
| Euler Transformation Example | ln 2 = sum_(n>=0) (-1)**n/(n + 1) = sum_(k>=0) 1/((k + 1)*2**(k+1)) (forward differences of 1/(n + 1) are (-1)**k/(k + 1)) |

==================== MATRIX, OPERATOR, AND LIE-ALGEBRAIC SERIES ====================


Matrix and Operator Series:

Matrix Exponential Series: e**A = sum_(k>=0) A**k/k! converges absolutely for every square matrix (entire in A); ||e**A|| <= e**(||A||); e**(A + B) = e**A*e**B whenever [A, B] = 0 (the converse is false in general)
Properties of the Matrix Exponential: det(e**A) = e**(tr A); (e**A)**(-1) = e**(-A); e**(P*A*P**(-1)) = P*e**A*P**(-1); d/dt e**(t*A) = A*e**(t*A) = e**(t*A)*A; e**(A (+) B) = e**A (x) e**B for the Kronecker sum A (x) I + I (x) B
Neumann Series: (I - T)**(-1) = sum_(k>=0) T**k whenever ||T|| < 1 in an operator norm (more generally spectral radius rho(T) < 1); error after N terms <= ||T||**N/(1 - ||T||)
Resolvent Neumann Expansion: (lambda*I - A)**(-1) = sum_(k>=0) A**k/lambda**(k+1) for |lambda| > rho(A); the resolvent is analytic outside the spectrum with Laurent expansion at infinity given by the moments A**k
Perturbation Neumann (Dyson-Born) Series: (A + V)**(-1) = A**(-1) - A**(-1)*V*A**(-1) + A**(-1)*V*A**(-1)*V*A**(-1) - ... converging when ||A**(-1)*V|| < 1; the Born series for scattering is the same expansion of the Lippmann-Schwinger equation
Matrix Logarithm Series: log(I + A) = sum_(k>=1) (-1)**(k+1)*A**k/k for ||A|| < 1; e**(log(I + A)) = I + A; principal logarithm exists for matrices with no eigenvalues on (-inf, 0]
Binomial Series for Matrices: (I + A)**alpha = sum_(k>=0) C(alpha, k)*A**k for ||A|| < 1 (matrix square root: alpha = 1/2); the principal power for matrices with spectrum off (-inf, 0]
Matrix Trigonometric and Hyperbolic Series: cos(A) = sum (-1)**k*A**(2k)/(2k)!, sin(A) = sum (-1)**k*A**(2k+1)/(2k + 1)!, cosh, sinh analogously; e**(i*A) = cos A + i*sin A; cos(A)**2 + sin(A)**2 = I (single matrix A)
Cayley-Hamilton and Finite Reduction: p(lambda) = det(lambda*I - A) satisfies p(A) = 0, so any power series f(A) = sum_(k<n) c_k(A)*A**k with n = size (Putzer / Lagrange-Sylvester interpolation)
Lagrange-Sylvester Interpolation Formula: f(A) = sum_i f(lambda_i)*prod_(j != i) (A - lambda_j*I)/(lambda_i - lambda_j) for distinct eigenvalues; with multiplicities use the Hermite form (confluent) = sum_k sum_(j<m_k) f**(j)(lambda_k)/j! * (A - lambda_k*I)**j * P_k
Jordan Block Functional Calculus: f(J_m(lambda)) = sum_(j=0..m-1) f**(j)(lambda)/j! * N**j with N the nilpotent shift matrix (N**m = 0); e**(J_m(lambda)) = e**lambda*(I + N + N**2/2! + ... + N**(m-1)/(m - 1)!)
Nilpotent Exponential: N**m = 0: e**(t*N) = sum_(k<m) t**k*N**k/k! (polynomial in t, finite)
Closed Form for 2 x 2 Matrices: e**A = e**(tau/2)*(cosh(delta)*I + (sinh(delta)/delta)*(A - (tau/2)*I)), tau = tr A, delta**2 = tau**2/4 - det A (delta = 0 gives I + (A - tau/2*I) times e**(tau/2))
Rodrigues Rotation Formula: for an axis omega (unit vector u) and angle theta: e**(theta*[u]_x) = I + sin(theta)*[u]_x + (1 - cos(theta))*[u]_x**2 (so(3) exponential), [u]_x the cross-product matrix
Lie-Trotter Product Formula: e**(A + B) = lim_(n->inf) (e**(A/n)*e**(B/n))**n; error ||(e**(A/n)*e**(B/n))**n - e**(A + B)|| <= (1/(2n))*||[A, B]||*e**(||A|| + ||B||)
Strang Splitting: e**(h(A + B)) = e**(hA/2)*e**(hB)*e**(hA/2) + O(h**3); symmetric (second order) global error O(h**2)
Higher-Order Splitting (Yoshida, Suzuki): S_2(h) = e**(hA/2)e**(hB)e**(hA/2); S_4(h) = S_2(s*h)**2*S_2((1 - 4s)*h)*S_2(s*h)**2 with s = 1/(4 - 4**(1/3)) gives fourth order
Trotter-Kato Theorem: for generators A, B of contraction semigroups with A + B closable: e**(t*(A + B)) = strong limit of (e**(t*A/n)*e**(t*B/n))**n (operators on a Banach space)
Baker-Campbell-Hausdorff Formula: log(e**X*e**Y) = X + Y + (1/2)[X, Y] + (1/12)([X, [X, Y]] + [Y, [Y, X]]) - (1/24)[Y, [X, [X, Y]]] - (1/720)([Y, [Y, [Y, [Y, X]]]] + [X, [X, [X, [X, Y]]]]) + ..., converges for ||X|| + ||Y|| < ln 2
Dynkin's Explicit BCH Form: log(e**X*e**Y) = sum_(n>=1) ((-1)**(n-1)/n) sum_(p_i + q_i > 0) [X**p_1 Y**q_1 ... X**p_n Y**q_n]/((sum (p_i + q_i)) * prod p_i!*q_i!), with [X**p Y**q ...] right-nested commutators
Zassenhaus Formula: e**(t*(X + Y)) = e**(t*X)*e**(t*Y)*e**(-t**2*[X, Y]/2)*e**(t**3*(2*[Y, [X, Y]] + [X, [X, Y]])/6)*...
Hadamard Lemma (Adjoint Action): e**X*Y*e**(-X) = e**(ad_X) Y = Y + [X, Y] + (1/2!)[X, [X, Y]] + (1/3!)[X, [X, [X, Y]]] + ...; ad_X(Y) = [X, Y]
Derivative of the Exponential Map: d/dt e**(X(t)) = integral(0..1) e**(s*X)*X'*e**((1 - s)*X) ds = ((e**(ad_X) - 1)/ad_X)(X')*e**X, with (e**z - 1)/z = sum_(k>=0) z**k/(k + 1)!
Duhamel / Variation of Constants: e**(t*(A + B)) = e**(t*A) + integral(0..t) e**((t - s)*(A + B))*B*e**(s*A) ds = e**(t*A) + integral(0..t) e**((t - s)*A)*B*e**(s*(A + B)) ds; iteration gives the Dyson series in B
Dyson Series (Time-Ordered Exponential): U(t, t_0) = T exp(integral(t_0..t) A(s) ds) = I + sum_(n>=1) integral(t_0 <= t_n <= ... <= t_1 <= t) A(t_1)*...*A(t_n) dt_n...dt_1 solves U' = A(t)*U, U(t_0) = I; converges absolutely for continuous A
Peano-Baker Series: Phi(t, s) = I + integral(s..t) A(t_1) dt_1 + integral(s..t) A(t_1) integral(s..t_1) A(t_2) dt_2 dt_1 + ... = Dyson series for the state transition matrix of x' = A(t)*x
Magnus Expansion: U(t) = e**(Omega(t)), Omega = sum_(k>=1) Omega_k: Omega_1 = integral_0^t A(t_1) dt_1, Omega_2 = (1/2) integral_0^t integral_0^(t_1) [A(t_1), A(t_2)] dt_2 dt_1, Omega_3 = (1/6) integral integral integral ([A_1, [A_2, A_3]] + [A_3, [A_2, A_1]]); converges for integral_0^t ||A(s)|| ds < pi (Moan-Niesen)
Magnus Expansion Properties: preserves quasi-Lie-group structure: if A(t) lies in a Lie algebra g then Omega(t) in g, so the truncated exponential stays in the Lie group (unitary, symplectic, orthogonal); basis of Magnus integrators of order 4, 6, ...
Fer Expansion: U(t) = e**(F_1)*e**(F_2)*e**(F_3)*... with F_1 = integral_0^t A(s) ds (infinite product of exponentials of increasingly high-order commutator terms): an alternative to the Magnus expansion that also stays in the Lie group
Chen Iterated Integrals (Path Signature): for a path x: [0, T] -> R**d the signature S(x)_(0,T) = (1, integral dx, integral integral dx (x) dx, ...) = sum_(k>=0) integral over simplex dx^(i_1)...dx^(i_k); solves the linear CDE dS = S (x) dx; Chen's identity S_(s,u)*S_(u,t) = S_(s,t)
Volterra Series: y(t) = h_0 + sum_(n>=1) integral...integral h_n(tau_1, ..., tau_n)*u(t - tau_1)...u(t - tau_n) dtau_1...dtau_n: analytic nonlinear system identification; converges for sufficiently small inputs (radius of convergence depends on ||u||)
Operator Power Series and Spectral Radius: sum a_k*T**k converges (in norm) if limsup |a_k|**(1/k)*rho(T) < 1 (spectral radius rho(T) = lim ||T**k||**(1/k) by Gelfand's formula), diverges if > 1 for T with an eigenvalue on the spectral circle
Gelfand's Spectral Radius Formula: rho(T) = lim_(k->inf) ||T**k||**(1/k) = inf_k ||T**k||**(1/k); Neumann series converges iff rho(T) < 1
Holomorphic Functional Calculus (Riesz-Dunford): f(T) = (1/(2*pi*i)) oint_Gamma f(z)*(z*I - T)**(-1) dz for f analytic near the spectrum and Gamma winding once around it; agrees with the power series calculus and the spectral theorem for normal T
Spectral Projections: P_k = (1/(2*pi*i)) oint_(|z - lambda_k| = eps) (z*I - A)**(-1) dz; sum_k P_k = I, P_j*P_k = delta_(jk)*P_k, A = sum_k (lambda_k*P_k + N_k) with nilpotent N_k = (A - lambda_k*I)*P_k
Kato-Rellich / Rayleigh-Schrodinger Perturbation Series: for H(g) = H_0 + g*V with isolated simple eigenvalue E_0: E(g) = E_0 + g*<V> + g**2*sum_(m != 0) |<m|V|0>|**2/(E_0 - E_m) + ..., an analytic series with positive radius (Kato-Rellich); typically divergent for anharmonic oscillators (Bender-Wu, Borel summable)
Exponential of a Sum via Lie Algebra Nilpotency: if [X, Y] commutes with both X and Y (Heisenberg algebra) then e**(X + Y) = e**X*e**Y*e**(-[X, Y]/2) (BCH terminates after the commutator)
Weyl Relation: e**(a*X)*e**(b*Y) = e**(a*b*[X, Y])*e**(b*Y)*e**(a*X) when [X, Y] is central
| matrix series | identity / value and verification |
|---|---|
| **Machine-checked matrix identities (3 x 3 numerical test matrices)** | |
| (I - T)**(-1) = sum T**k | Neumann series, \|\|T\|\| < 1 (checked with \|\|T\|\| = 0.48) |
| (lambda*I - A)**(-1) = sum A**k/lambda**(k+1) | \|lambda\| > rho(A); checked at lambda = 3 |
| exp(log(I + A)) = I + A | \|\|A\|\| < 1 (checked) |
| (I + A)**(1/2) = sum C(1/2, k)*A**k | its square equals I + A (checked), \|\|A\|\| < 1 |
| det(e**A) = e**(tr A) | checked for a random 3 x 3 matrix |
| e**A*e**(-A) = I | checked |
| e**(A (x) I + I (x) B) = e**A (x) e**B | Kronecker sum / product identity, checked for 2 x 2 matrices |
| e**A for 2 x 2 matrices (closed form) | e**(tau/2)*(cosh(delta)*I + (sinh(delta)/delta)*(A - (tau/2)*I)); checked |
| e**A for 2 x 2 with complex eigenvalues | e**(tau/2)*(cos(omega)*I + (sin(omega)/omega)*(A - (tau/2)*I)), omega**2 = det A - tau**2/4 (checked) |
| exp(theta*[u]_x) = I + sin(theta)*[u]_x + (1 - cos(theta))*[u]_x**2 | Rodrigues formula, \|u\| = 1 (checked) |
| e**(J_3(lambda)) = e**lambda*(I + N + N**2/2) | Jordan block exponential (checked) |
| e**X*Y*e**(-X) = sum ad_X**k(Y)/k! | Hadamard lemma (checked) |
| d/dt e**(X + t*Y) at t = 0 | integral(0..1) e**(s*X)*Y*e**((1 - s)*X) ds (checked by finite differences) |
| (e**(A/n)*e**(B/n))**n -> e**(A + B) | Lie-Trotter product formula: global error O(1/n) (checked: ratio of errors for n = 40, 80 is 2.00) |
| (e**(A/(2n))*e**(B/n)*e**(A/(2n)))**n -> e**(A + B) | Strang splitting: global error O(1/n**2) (checked: ratio for n = 40, 80 is 4.00) |
| log(e**X*e**Y) = X + Y + [X, Y]/2 + ([X, [X, Y]] + [Y, [Y, X]])/12 - [Y, [X, [X, Y]]]/24 + ... | BCH series; truncation error O(eps**5) (checked: error ratio for eps = 0.2, 0.1 is 31.8 ~ 32) |
| e**(X + Y) = e**X*e**Y*e**(-[X, Y]/2)*... | Zassenhaus formula; truncating after the commutator factor leaves O(t**3) error (checked: ratio for t = 0.2, 0.1 is 8.3 ~ 8) |
| Magnus truncation Omega_1 only vs Omega_1 + Omega_2 | local error O(h**3) with Omega_1, O(h**5) with Omega_2 added (checked on x' = A(t)x: error ratios for h = 0.1, 0.05 are 7.2 and 31.1) |
| H**(-1) = alpha*sum_(k>=0) (I - alpha*H)**k | Neumann series for the inverse Hessian, converges iff 0 < alpha < 2/lambda_max(H) for H symmetric positive definite (checked); truncated at J terms (LiSSA, influence functions) the error contracts like (1 - alpha*lambda_min)**J |
| Newton / Richardson iteration | x_(k+1) = x_k + alpha*(b - H*x_k) gives x_k = alpha*sum_(j<k) (I - alpha*H)**j*b -> H**(-1)*b: truncated Neumann = Richardson iteration |
| Chebyshev Semi-Iteration | replacing powers (I - alpha*H)**j by Chebyshev polynomials T_j on [lambda_min, lambda_max] improves the contraction factor from (kappa - 1)/(kappa + 1) to (sqrt(kappa) - 1)/(sqrt(kappa) + 1) |
| Matrix Geometric Series with a Finite Sum | sum_(k=0..n-1) T**k = (I - T**n)*(I - T)**(-1) for I - T invertible |
| Von Neumann Series for Bounded Operators | (I - T)**(-1) = sum T**k in operator norm; also holds for unbounded T with \|\|T**n\|\| -> 0 (strong resolvent) |
| Sherman-Morrison-Woodbury as a Series | (A + u*v^T)**(-1) = A**(-1) - (A**(-1)*u*v^T*A**(-1))/(1 + v^T*A**(-1)*u): the Neumann series of the rank-one perturbation sums exactly |

==================== STOCHASTIC SERIES, MACHINE LEARNING, AND NUMERICAL ANALYSIS SERIES ====================


Stochastic Series Expansions:

Karhunen-Loeve Theorem: X centered, mean-square continuous on [a, b] with covariance K: X(t) = sum_(k>=1) sqrt(lambda_k)*Z_k*e_k(t), Z_k uncorrelated with mean 0, variance 1 (independent N(0,1) for Gaussian X), (lambda_k, e_k) eigenpairs of integral K(s, t)*e_k(t) dt = lambda_k*e_k(s); convergence in L**2 uniformly in t
KL Truncation Error: E||X - X_N||**2 = sum_(k>N) lambda_k = integral K(t, t) dt - sum_(k<=N) lambda_k; truncation after N terms is the optimal N-dimensional linear approximation in mean square (Karhunen-Loeve optimality)
Mercer's Theorem: K continuous symmetric positive semidefinite: K(s, t) = sum lambda_k*e_k(s)*e_k(t) converging absolutely and uniformly on [a, b]**2; trace sum lambda_k = integral K(t, t) dt
Wiener Chaos Decomposition: L**2(Omega, sigma(W), P) = direct sum_(n>=0) H_n (homogeneous chaoses): every F in L**2 has a unique expansion F = sum_(n>=0) I_n(f_n) with symmetric kernels f_n and E[F**2] = sum n!*||f_n||**2 (Wiener-Ito)
Multiple Wiener-Ito Integrals and Hermite Polynomials: I_n(h**(x)n) = ||h||**n*He_n(W(h)/||h||) for a unit-norm direction: He_n are the probabilists' Hermite polynomials; E[He_m(Z)*He_n(Z)] = n!*delta_(mn) for Z ~ N(0, 1)
Stroock's Formula: kernels of the chaos expansion f_n = (1/n!) E[D**n F] (Malliavin derivative), so F = sum (1/n!) I_n(E[D**n F])
Exponential Martingale as Hermite Series: exp(lambda*W_t - lambda**2*t/2) = sum_(n>=0) lambda**n*t**(n/2)*He_n(W_t/sqrt(t))/n! (generating function of He_n), a martingale for every lambda
Cameron-Martin Expansion: F in L**2(Wiener space) is determined by its Wiener-Hermite coefficients; Wiener-Hermite series F = sum c_alpha*H_alpha(xi) (multi-index Hermite polynomials of the Gaussian variables xi_k = integral e_k dW)
Polynomial Chaos (Wiener-Askey scheme): for independent inputs xi with density w: u(xi) = sum_alpha c_alpha*Phi_alpha(xi), Phi_alpha orthogonal w.r.t. w (Gaussian-Hermite, uniform-Legendre, gamma-Laguerre, beta-Jacobi, Poisson-Charlier); exponential mean-square convergence for analytic u
Polynomial Chaos Statistics: mean = c_0, variance = sum_(alpha != 0) c_alpha**2*E[Phi_alpha**2], Sobol indices S_i = sum_(alpha supported on i) c_alpha**2*E[Phi_alpha**2]/Var
Kolmogorov's Three-Series Theorem: independent X_n: sum X_n converges a.s. iff for some A > 0 all three series converge: sum P(|X_n| > A), sum E[X_n 1(|X_n| <= A)], sum Var(X_n 1(|X_n| <= A))
Rademacher Series: sum a_n*epsilon_n with epsilon_n i.i.d. +-1 converges a.s. iff sum a_n**2 < inf (Kolmogorov-Khinchin); Khinchin inequality E|sum a_n epsilon_n|**p ~ (sum a_n**2)**(p/2)
Random Power Series (Steinhaus): f(z) = sum xi_n*z**n with xi_n i.i.d. standard (complex) Gaussian: radius of convergence is a.s. 1 and the unit circle is a.s. a natural boundary (Paley-Zygmund); with a_n xi_n: radius = 1/limsup |a_n|**(1/n) a.s.
Random Fourier Series (Paley-Zygmund, Salem-Zygmund): sum a_n*xi_n*cos(n*x + phi_n) with i.i.d. random signs/phases converges a.s. uniformly iff sum_(n>=1) (sum_(k>=n) a_k**2)**(1/2)/(n*sqrt(ln n)) < inf (Marcus-Pisier); Salem-Zygmund CLT for lacunary series
Brownian Motion as a Fourier (Paley-Wiener) Series: W(t) = Z_0*t + sqrt(2) sum_(k>=1) Z_k*sin(k*pi*t)/(k*pi) on [0, 1] (Brownian bridge plus a drift term); converges uniformly a.s. (Ito-Nisio)
Levy-Ciesielski Construction: W(t) = sum_(n>=0) sum_(k) Z_(n,k)*S_(n,k)(t) with Schauder functions S_(n,k) (integrals of Haar functions) and Z_(n,k) i.i.d. N(0, 1); converges uniformly a.s.
Ito-Taylor Expansion: for dX = a(X) dt + b(X) dW: X_(t+h) = X_t + a*h + b*DW + (1/2)*b*b'*(DW**2 - h) + a'*b*Z + (1/2)*(a*a' + b**2*a''/2)*h**2 + ... (Milstein scheme keeps the b*b' term, strong order 1)
Wong-Zakai and Stratonovich Series: limits of Wiener-chaos-truncated (piecewise linear) approximations converge to Stratonovich solutions: dX = b(X) o dW = b(X) dW + (1/2)*b*b' dt
Cumulant Series (Characteristic Function): ln E[e**(i*t*X)] = sum_(n>=1) kappa_n*(i*t)**n/n! for X with all moments (asymptotic or convergent near 0 if E e**(c|X|) < inf); kappa_1 = mu, kappa_2 = sigma**2, kappa_3 = third central moment, kappa_4 = mu_4 - 3*sigma**4
Gram-Charlier A Series: f(x) = phi(x)*sum_(n>=0) (c_n/n!)*He_n(x), c_n = E[He_n(X)] (X standardized); c_0 = 1, c_1 = c_2 = 0, c_3 = kappa_3, c_4 = kappa_4 (orthogonal expansion of f/phi in Hermite polynomials; convergent if f/sqrt(phi) in L**2)
Edgeworth Expansion: for the standardized sum of n i.i.d. variables: f_n(x) = phi(x)*(1 + (kappa_3/(6*sqrt(n)))*He_3(x) + (1/n)*(kappa_4*He_4(x)/24 + kappa_3**2*He_6(x)/72) + O(n**(-3/2))); distribution function F_n(x) = Phi(x) - phi(x)*(kappa_3*He_2(x)/(6*sqrt(n)) + ...)
Cornish-Fisher Expansion: quantile of the standardized variable: x_p = z + (z**2 - 1)*kappa_3/6 + (z**3 - 3z)*kappa_4/24 - (2z**3 - 5z)*kappa_3**2/36 + ..., z = Phi**(-1)(p)
Lyapunov / Berry-Esseen Bound: sup_x |F_n(x) - Phi(x)| <= C*rho/(sigma**3*sqrt(n)), rho = E|X - mu|**3, C <= 0.4748 (Shevtsova); the first Edgeworth term is sharp
Series for the Normal Distribution Function: Phi(x) = 1/2 + (1/sqrt(2*pi)) sum_(n>=0) (-1)**n*x**(2n+1)/(2**n*n!*(2n + 1)) = 1/2 + (e**(-x**2/2)/sqrt(2*pi)) sum_(n>=0) x**(2n+1)/(2n + 1)!!, all x
Mills Ratio Asymptotics: (1 - Phi(x))/phi(x) ~ 1/x - 1/x**3 + 3/x**5 - 15/x**7 + ... as x -> +inf (alternating asymptotic series, bounds 1/x - 1/x**3 < Mills < 1/x)
Series for the Poisson and Binomial Distributions: P(N = k) = e**(-lambda)*lambda**k/k!, sum_k P = 1; Poisson generating function G(z) = e**(lambda*(z - 1)); binomial G(z) = (1 - p + p*z)**n
Ruin and Renewal Series: renewal function m(t) = sum_(n>=1) F**(*n)(t) (Neumann series of the convolution operator), Cramer-Lundberg ruin probability psi(u) = (1 - rho)*sum_(n>=1) rho**n*H**(*n)(u) (Pollaczek-Khinchine geometric compound series)
| series | identity (checked) |
|---|---|
| **Karhunen-Loeve and chaos expansions (numerically checked)** | |
| Brownian motion on [0, 1]: W(t) = sum_(k>=1) Z_k*sqrt(2)*sin((k - 1/2)*pi*t)/((k - 1/2)*pi) | covariance min(s, t) = sum_(k>=1) 2*sin((k - 1/2)*pi*s)*sin((k - 1/2)*pi*t)/((k - 1/2)**2*pi**2); eigenvalues lambda_k = 1/((k - 1/2)**2*pi**2), eigenfunctions sqrt(2)*sin((k - 1/2)*pi*t) |
| Brownian bridge on [0, 1]: B(t) = sum_(k>=1) Z_k*sqrt(2)*sin(k*pi*t)/(k*pi) | covariance min(s, t) - s*t = sum 2*sin(k*pi*s)*sin(k*pi*t)/(k**2*pi**2); lambda_k = 1/(k**2*pi**2) |
| KL Trace Identity for Brownian Motion | sum_(k>=1) lambda_k = sum_(k>=1) 1/((k - 1/2)**2*pi**2) = 1/2 = integral(0..1) t dt |
| KL Trace Identity for the Brownian Bridge | sum_(k>=1) 1/(k**2*pi**2) = 1/6 = integral(0..1) t*(1 - t) dt |
| Ornstein-Uhlenbeck (exponential covariance e**(-c\|s - t\|)) on [-a, a] | eigenvalues lambda_k = 2*c/(w_k**2 + c**2), w_k solving c - w*tan(w*a) = 0 (even modes) and w + c*tan(w*a) = 0 (odd modes); eigenfunctions cos(w_k*t)/sqrt(a + sin(2*w_k*a)/(2*w_k)) and sin(w_k*t)/sqrt(a - sin(2*w_k*a)/(2*w_k)) |
| e**(lambda*W_t - lambda**2*t/2) | sum_(n>=0) lambda**n*t**(n/2)*He_n(W_t/sqrt(t))/n! (chaos expansion; verified numerically) |
| W_t**2 | = (W_t**2 - t) + t: chaos orders 2 and 0 (W_t**2 - t = t*He_2(W_t/sqrt(t)) = 2*integral_0^t W_s dW_s) |
| W_t**3 | = t**(3/2)*He_3(W_t/sqrt(t)) + 3*t*W_t: chaos orders 3 and 1 (He_3(x) = x**3 - 3x) |
| W_t**4 | = t**2*He_4(W_t/sqrt(t)) + 6*t*(W_t**2 - t) + 3*t**2: orders 4, 2, 0 (He_4(x) = x**4 - 6x**2 + 3) |
| Ito Isometry Series | E[(sum_n I_n(f_n))**2] = sum_n n!*\|\|f_n\|\|**2 (orthogonality of chaos orders) |
| Hermite Moments of Gaussian | E[He_n(Z)] = delta_(n0), E[He_m(Z)*He_n(Z)] = n!*delta_(mn), E[Z**(2n)] = (2n - 1)!! = (2n)!/(2**n*n!) |
| Gram-Charlier / Edgeworth Terms | He_3(x) = x**3 - 3x, He_4(x) = x**4 - 6x**2 + 3, He_6(x) = x**6 - 15x**4 + 45x**2 - 15 |
| Phi(x) (Taylor and Mills-type convergent series) | 1/2 + (1/sqrt(2*pi))*sum (-1)**n*x**(2n+1)/(2**n*n!*(2n + 1)) = 1/2 + (e**(-x**2/2)/sqrt(2*pi))*sum_(n>=0) x**(2n+1)/(2n + 1)!! (both converge for all x; checked) |
| Mills ratio (verified at x = 6) | (1 - Phi(x))/phi(x) ~ 1/x - 1/x**3 + 3/x**5 - 15/x**7 + 105/x**9 - ..., x -> +inf |

Series in Machine Learning and Numerical Analysis:

Log-Sum-Exp Bounds: max_i x_i <= LSE(x) = ln sum_i e**(x_i) <= max_i x_i + ln n; tau*LSE(x/tau) -> max x_i as tau -> 0+ (bounds max <= tau*LSE(x/tau) <= max + tau*ln n)
Stable Log-Sum-Exp: LSE(x) = m + ln sum_i e**(x_i - m), m = max x_i: all exponents <= 0, no overflow; softmax(x)_i = e**(x_i - m)/sum_j e**(x_j - m)
Softmax Jacobian: d softmax_i/d x_j = p_i*(delta_ij - p_j), i.e. diag(p) - p*p^T (positive semidefinite, rank <= n - 1, null vector 1)
Cross-Entropy Gradient and Hessian: L = -ln p_y with p = softmax(z): dL/dz = p - e_y, d**2L/dz**2 = diag(p) - p*p^T; second-order Taylor L(z + d) = L(z) + (p - e_y).d + (1/2) d^T (diag(p) - p p^T) d + O(|d|**3)
Taylor Expansion of Logistic Loss: ln(1 + e**(-z)) = ln 2 - z/2 + z**2/8 - z**4/192 + z**6/2880 - ..., |z| < pi (softplus series at 0)
Loss Expansion (Taylor) Around Parameters: L(theta + d) = L + g^T d + (1/2) d^T H d + (1/6) T[d, d, d] + ...; Gauss-Newton replaces H by J^T*H_out*J; trust-region and Newton steps use the quadratic model
Neumann Series for Inverse Hessian-Vector Products: H**(-1)*v = alpha*sum_(j>=0) (I - alpha*H)**j*v for 0 < alpha < 2/lambda_max(H), H symmetric positive definite; the truncated recursion h_(j+1) = v + (I - alpha*H)*h_j (LiSSA, influence functions) needs only Hessian-vector products and has error (1 - alpha*lambda_min)**J
Taylor-Mode Automatic Differentiation (Jets): propagate truncated Taylor polynomials f(x_0 + t) = sum_k f_k t**k through the computation graph; for exp: y_k = (1/k) sum_(j=1..k) j*x_j*y_(k-j); for log: y_k = (x_k - (1/k) sum_(j=1..k-1) j*y_j*x_(k-j))/x_0; for sin/cos by the coupled recurrence s_k = (1/k) sum j*u_j*c_(k-j), c_k = -(1/k) sum j*u_j*s_(k-j)
Finite Difference Stencils from Taylor Series: central: f'(x) = (f(x + h) - f(x - h))/(2h) - h**2*f'''/6 + ...; f''(x) = (f(x + h) - 2f(x) + f(x - h))/h**2 - h**2*f''''/12 + ...; fourth order: f'(x) = (-f(x + 2h) + 8f(x + h) - 8f(x - h) + f(x - 2h))/(12h) + O(h**4)
Complex-Step Derivative: f'(x) = Im f(x + i*h)/h + O(h**2) for real-analytic f: no subtractive cancellation, h can be 1e-20
Richardson Extrapolation of Finite Differences: D(h) = f' + c_2*h**2 + c_4*h**4 + ...: D_1(h) = (4*D(h/2) - D(h))/3 removes the h**2 term, D_2 = (16*D_1(h/2) - D_1(h))/15 the h**4 term (Romberg tableau)
Numerically Stable Elementary Series: expm1(x) = x + x**2/2 + x**3/6 + ... and log1p(x) = x - x**2/2 + x**3/3 - ... for small |x| avoid cancellation in e**x - 1 and ln(1 + x); sinc(x) = 1 - x**2/6 + x**4/120 near 0; (1 - cos x)/x**2 = 1/2 - x**2/24 + ...
Kahan and Pairwise Summation: naive summation error grows O(n*eps); pairwise O(eps*log n); Kahan compensated O(eps) independent of n (with the correction c = (t - s) - y)
Chebyshev Approximation Error: best degree-n polynomial approximation E_n(f) <= error of the truncated Chebyshev series <= sum_(k>n) |c_k|; for f analytic in the Bernstein ellipse E_rho with |f| <= M: E_n <= 2*M*rho**(-n)/(rho - 1) (geometric convergence)
Remez / Minimax Equioscillation Theorem: the best degree-n approximation p* of continuous f on [a, b] is characterized by an error that attains +-E_n with alternating signs at n + 2 points; Chebyshev interpolation is within a factor (2/pi) ln(n) + 2 of best
Pade Approximation of Activation Functions: tanh(x) ~ x*(15 + x**2)/(15 + 6*x**2) (Pade [3/2], error O(x**7)); sigmoid(x) = 1/2 + (1/2)*tanh(x/2); exp(x) ~ (12 + 6x + x**2)/(12 - 6x + x**2) ([2/2]); used for fast and hardware-friendly nonlinearities
GELU Series: GELU(x) = x*Phi(x) = x/2 + (1/sqrt(2*pi))*(x**2 - x**4/6 + x**6/40 - x**8/336 + ...), all x; tanh form 0.5*x*(1 + tanh(sqrt(2/pi)*(x + 0.044715*x**3))) approximates it with error below 1e-3
Random Fourier Features: a shift-invariant kernel k(x - y) = E_(w ~ p) cos(w.(x - y)) (Bochner): z(x) = sqrt(2/D)*(cos(w_i.x + b_i))_(i<=D) gives k(x, y) ~ z(x).z(y) with uniform error O(sqrt(ln(1/delta)/D)) (Rahimi-Recht)
Gaussian Kernel Feature Expansion: e**(-|x - y|**2/2) = e**(-|x|**2/2)*e**(-|y|**2/2)*sum_(n>=0) (x.y)**n/n!: an exact infinite-dimensional feature map from the exponential series (Taylor features truncate this at degree p)
Positional Encoding as Fourier Features: PE(pos, 2i) = sin(pos/10000**(2i/d)), PE(pos, 2i + 1) = cos(pos/10000**(2i/d)): a geometric ladder of frequencies; PE(pos + k) is a rotation of PE(pos) (angle addition), so relative offsets are linear in the features
Neumann Series for Value Functions: V = sum_(k>=0) gamma**k*P**k*r = (I - gamma*P)**(-1)*r for gamma < 1 (P stochastic, ||P||_inf = 1): Bellman equation; iterative policy evaluation is the truncated series
Discounted Return and GAE: G_t = sum_(k>=0) gamma**k*r_(t+k) (sum <= R_max/(1 - gamma)); generalized advantage A_t = sum_(l>=0) (gamma*lambda)**l*delta_(t+l), delta_t = r_t + gamma*V(s_(t+1)) - V(s_t) (geometric series in gamma*lambda)
Exponential Moving Average as a Geometric Series: m_t = (1 - beta)*sum_(i=1..t) beta**(t-i)*g_i, weights sum to 1 - beta**t, hence Adam's bias correction m_t/(1 - beta**t); effective window 1/(1 - beta)
Robbins-Monro Step Size Conditions: sum_t alpha_t = inf and sum_t alpha_t**2 < inf guarantee convergence of stochastic approximation: alpha_t = 1/t**p works iff 1/2 < p <= 1 (p-series tests)
Regret Sums: sum_(t=1..T) 1/sqrt(t) <= 2*sqrt(T) and sum_(t=1..T) 1/t <= 1 + ln T give the O(sqrt(T)) regret of online gradient descent and O(ln T) for strongly convex losses
PageRank and Katz Series: pi = (1 - alpha)*sum_(k>=0) alpha**k*P**k*v = (1 - alpha)*(I - alpha*P)**(-1)*v; Katz centrality x = sum_(k>=1) (beta*A)**k*1 with beta < 1/rho(A)
Graph Heat Kernel and Chebyshev Filters: e**(-t*L) = sum_k (-t*L)**k/k! (L graph Laplacian); spectral filters g(L)x ~ sum_(k<=K) theta_k*T_k(L~)*x with L~ = 2L/lambda_max - I (ChebNet) computed by the three-term recurrence in O(K|E|)
Softmax Attention Taylor Linearization: e**(q.k/sqrt(d)) = sum_n (q.k)**n/(n!*d**(n/2)): truncating at order p yields polynomial-kernel attention computable in linear time via tensor features (Taylor/Performer-style approximations)
Neural Tangent Kernel Expansion: f(x; theta_0 + d) = f(x; theta_0) + grad f(x; theta_0).d + O(|d|**2): in the wide limit the first-order term is exact and training is kernel regression with K(x, x') = grad f(x).grad f(x')
Series Solutions of ODEs (Frobenius): y'' + p(x)*y' + q(x)*y = 0 with regular singular point x_0: y = (x - x_0)**r*sum a_n*(x - x_0)**n where r solves the indicial equation r(r - 1) + p_0*r + q_0 = 0; the radius is at least the distance to the nearest other singularity
Picard and Taylor Series Methods for ODEs: y' = f(x, y): Taylor series method computes y_k recursively (jets) with step limited by the radius of convergence; Picard iteration y_(n+1) = y_0 + integral f(t, y_n) dt converges locally (contraction mapping)
| expression | expansion (machine-checked) |
|---|---|
| **Activation functions and ML expansions** | |
| sigmoid(x) = 1/(1 + e**(-x)) | 1/2 + x/4 - x**3/48 + x**5/480 - 17*x**7/80640 + 31*x**9/1451520 - ..., \|x\| < pi |
| softplus(x) = ln(1 + e**x) | ln 2 + x/2 + x**2/8 - x**4/192 + x**6/2880 - ..., \|x\| < pi |
| tanh(x) | x - x**3/3 + 2*x**5/15 - 17*x**7/315 + ..., \|x\| < pi/2 |
| GELU(x) = x*Phi(x) | x/2 + (1/sqrt(2*pi))*(x**2 - x**4/6 + x**6/40 - x**8/336 + x**10/3456 - ...), all x |
| SiLU/Swish x*sigmoid(x) | x/2 + x**2/4 - x**4/48 + x**6/480 - ..., \|x\| < pi |
| ELU for x < 0 (alpha = 1): e**x - 1 | x + x**2/2 + x**3/6 + ..., all x |
| Softsign x/(1 + \|x\|) (x > 0) | x - x**2 + x**3 - ... = x*sum (-x)**n, 0 < x < 1 |
| log(1 + e**(-z)) logistic loss | ln 2 - z/2 + z**2/8 - z**4/192 + ..., \|z\| < pi |
| Hinge-smoothing: sqrt(1 + x**2) - 1 | x**2/2 - x**4/8 + x**6/16 - ..., \|x\| < 1 (pseudo-Huber) |
| LogSumExp at the uniform point x = c*1 + d | ln n + c + (1/n)*sum d_i + (1/(2n))*sum d_i**2 - (1/(2n**2))*(sum d_i)**2 + O(\|d\|**3) |
| softmax(x) at x = 0 (n classes) | p_i = 1/n + (1/n)*(x_i - mean(x)) + O(\|x\|**2) |
| **Numerical analysis series (checked)** | |
| Central difference f'(x) | (f(x + h) - f(x - h))/(2h) = f'(x) + h**2*f'''(x)/6 + h**4*f**(5)(x)/120 + ... |
| Second-derivative stencil | (f(x + h) - 2f(x) + f(x - h))/h**2 = f''(x) + h**2*f''''(x)/12 + h**4*f**(6)(x)/360 + ... |
| Fourth-order first-derivative stencil | (-f(x + 2h) + 8f(x + h) - 8f(x - h) + f(x - 2h))/(12h) = f'(x) - h**4*f**(5)(x)/30 + ... |
| Forward difference (first order) | (f(x + h) - f(x))/h = f'(x) + h*f''(x)/2 + h**2*f'''(x)/6 + ... |
| Complex step | f'(x) = Im f(x + i*h)/h + h**2*f'''(x)/6 + ... (checked numerically with h = 1e-20) |
| Chebyshev coefficients of e**x on [-1, 1] | c_n = 2*I_n(1): 2.5321, 1.1303, 0.2715, 0.0443, 0.0055, 0.00055, ... (decay faster than any geometric rate; error after degree n about c_(n+1)) |
| Clenshaw evaluation of a Chebyshev series | b_k = c_k + 2x*b_(k+1) - b_(k+2), S = c_0/2 + x*b_1 - b_2 (checked on e**x) |
| tanh(x) Pade [3/2] | x*(15 + x**2)/(15 + 6*x**2) = tanh(x) + O(x**7) |
| exp(x) Pade [2/2] | (12 + 6x + x**2)/(12 - 6x + x**2) = e**x + O(x**5) |
| **Convergence acceleration and tail estimates (checked)** | |
| Aitken Delta-squared on Leibniz partial sums | s'_n = s_n - (s_(n+1) - s_n)**2/(s_(n+2) - 2*s_(n+1) + s_n): 12 partial sums of the Leibniz series gain about two digits |
| Wynn epsilon algorithm | eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)); eps_(2k)^(n) are Pade [n + k/k]-type values: 9 Leibniz partial sums give pi/4 to about 5 digits in the eps_6 column (checked) |
| Euler-Maclaurin tail estimate | sum_(n>N) 1/n**2 = 1/N - 1/(2N**2) + 1/(6N**3) - 1/(30N**5) + ... |
| Kummer acceleration example | sum_(n>=1) 1/(n**2*(n + 1)) = sum (1/n**2 - 1/(n*(n + 1))) = zeta(2) - 1 |
| Romberg / Richardson table | T_(k,0) trapezoid with 2**k panels; T_(k,m) = (4**m*T_(k,m-1) - T_(k-1,m-1))/(4**m - 1) eliminates the h**(2m) error terms of the Euler-Maclaurin expansion |
