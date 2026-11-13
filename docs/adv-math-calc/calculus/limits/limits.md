Scope: Exhaustive catalog of mathematical limits: epsilon-delta/epsilon-N/epsilon-M definitions for finite, infinite, one-sided and unbounded limits; every limit law with its failure cases; continuity and uniform continuity; squeeze, comparison and monotone limits; L'Hopital variants and counterexamples; Taylor/little-o method; asymptotic equivalence, Landau symbols, Hardy fields and Gruntz comparability; exhaustive tables of standard limits (algebraic, radical, exponential/logarithmic of every base, trigonometric, hyperbolic and inverse functions, growth hierarchy, powers and roots of n, factorial and Stirling forms, harmonic numbers and gamma_E, Wallis, e-type limits, infinite products, Gamma/Beta/zeta/erf/Bessel/Airy/Lambert W/elliptic/exponential-integral limits, Dirichlet/Fresnel/Frullani integrals); indeterminate forms with worked reductions; multivariable (path, polar, iterated, directional, Frechet) and complex limits (Riemann sphere, poles, essential singularities, Picard, Abel); limits of integrals and sums (DCT/MCT/Fatou, Riemann sums, Laplace's method, stationary phase, Watson, Riemann-Lebesgue, Abel/Tauberian theorems, summability); distributional and nascent-delta limits with Sokhotski-Plemelj; topological, order-theoretic and categorical limits (limsup/liminf, inverse/direct limits, pullbacks/pushouts, products/coproducts, ultralimits, Gromov-Hausdorff, Gamma-convergence); probabilistic limits (all convergence modes, LLN, CLT, Slutsky, continuous mapping, Portmanteau, Glivenko-Cantelli, delta method, extreme values); and numerics/machine-learning limits (machine epsilon, finite differences, iteration orders, softmax temperature, activation saturation, step sizes, gradient flow, large-width/NTK/mean-field limits, random-matrix laws, Lipschitz constants).

Epsilon-Delta Definition: lim_(x->a) f(x) = L <=> forall eps>0 exists delta>0: 0 < |x - a| < delta => |f(x) - L| < eps
Uniqueness of Limit: if lim_(x->a) f(x) = L_1 and L_2 -> L_1 = L_2
Sum / Difference Law: lim (f(x) +- g(x)) -> lim f(x) +- lim g(x) (when both finite)
Product / Constant Multiple Law: lim (f(x) * g(x)) -> (lim f(x)) * (lim g(x))
Quotient Law: lim (f(x) / g(x)) -> (lim f(x)) / (lim g(x)), provided lim g(x) != 0
Composition (Continuity) Law: lim_(x->a) g(x) = L and f continuous at L -> lim_(x->a) f(g(x)) = f(L)
One-Sided Criterion: lim_(x->a) f(x) = L <=> lim_(x->a-) f(x) = L and lim_(x->a+) f(x) = L
Squeeze (Sandwich) Theorem: g(x) <= f(x) <= h(x) near a and lim g = lim h = L -> lim f(x) = L
L'Hopital's Rule (0/0 or inf/inf): lim f(x)/g(x) -> lim f'(x)/g'(x) (when g'(x) != 0 near a and RHS exists)
Exponential-Log Indeterminate Reduction (1**inf, 0**0, inf**0): lim f(x)**g(x) -> e**(lim g(x) * ln(f(x)))
Zero-Times-Infinity Reduction (0 * inf): lim f(x)*g(x) -> lim f(x) / (1 / g(x)) (0/0 or inf/inf)
Infinity-Minus-Infinity Reduction (inf - inf): combine into single fraction or rationalize conjugates before L'Hopital/Taylor
Taylor / Little-o Expansion Method: expand numerator & denominator to first non-vanishing order around a
Rational Dominance at Infinity: lim_(x->+-inf) (a_m*x**m + ...)/(b_n*x**n + ...) -> 0 (m < n), a_m/b_n (m = n), +-inf (m > n)


Limits Table:

| expression (and point) | limit |
|------------------------|-------|
| **Algebraic and Rational** | |
| lim_(x->a) C | C |
| lim_(x->a) x | a |
| lim_(x->a) (x**n - a**n) / (x - a) | n * a**(n - 1) |
| lim_(h->0) (sqrt(x + h) - sqrt(x)) / h | 1 / (2 * sqrt(x)) (x > 0) |
| lim_(x->inf) (sqrt(x**2 + a*x + b) - x) | a / 2 |
| lim_(x->-inf) (sqrt(x**2 + a*x + b) + x) | -a / 2 |
| lim_(x->0) \|x\| / x | DNE (left -1, right +1) |
| lim_(x->0+) 1 / x | +inf |
| lim_(x->0-) 1 / x | -inf |
| **Exponentials and Logarithms** | |
| lim_(x->inf) (1 + 1/x)**x | e |
| lim_(x->0) (1 + x)**(1/x) | e |
| lim_(x->inf) (1 + a/x)**(b*x) | e**(a * b) |
| lim_(x->0) (e**x - 1) / x | 1 |
| lim_(x->0) (a**x - 1) / x (a > 0) | ln(a) |
| lim_(x->0) (e**x - 1 - x) / x**2 | 1 / 2 |
| lim_(x->0) ln(1 + x) / x | 1 |
| lim_(x->0+) x**p * ln(x) (p > 0) | 0 |
| lim_(x->inf) (ln(x))**p / x**q (q > 0) | 0 |
| lim_(x->inf) x**p / e**(q*x) (q > 0) | 0 |
| lim_(x->0+) x**x | 1 |
| lim_(x->0+) 0**x | 0 |
| lim_(x->inf) x**(1/x) | 1 |
| **Trigonometric and Inverse Trigonometric** | |
| lim_(x->0) sin(x) / x | 1 |
| lim_(x->0) sin(a*x) / (b*x) | a / b |
| lim_(x->0) (1 - cos(x)) / x | 0 |
| lim_(x->0) (1 - cos(x)) / x**2 | 1 / 2 |
| lim_(x->0) tan(x) / x | 1 |
| lim_(x->0) (tan(x) - sin(x)) / x**3 | 1 / 2 |
| lim_(x->0) sin(1 / x) | DNE (oscillates in [-1, 1]) |
| lim_(x->0) x * sin(1 / x) | 0 (Squeeze) |
| lim_(x->0) asin(x) / x | 1 |
| lim_(x->0) atan(x) / x | 1 |
| lim_(x->+inf) atan(x) | pi / 2 |
| lim_(x->-inf) atan(x) | -pi / 2 |
| **Hyperbolic, Activations, and Special Functions** | |
| lim_(x->0) sinh(x) / x | 1 |
| lim_(x->0) (cosh(x) - 1) / x**2 | 1 / 2 |
| lim_(x->+inf) tanh(x) | 1 |
| lim_(x->-inf) tanh(x) | -1 |
| lim_(x->+inf) sigmoid(x) | 1 |
| lim_(x->-inf) sigmoid(x) | 0 |
| lim_(x->+inf) softplus(x) / x | 1 |
| lim_(x->+inf) erf(x) | 1 |
| lim_(x->-inf) erf(x) | -1 |
| lim_(x->0+) x * Gamma(x) | 1 |
| lim_(x->0+) Gamma(x) - 1/x | -gamma_E |
| lim_(x->inf) Si(x) | pi / 2 |

==================== MULTIVARIABLE, COMPLEX, MEASURE, DISTRIBUTIONAL, AND STOCHASTIC LIMITS ====================

Advanced Limit Theorems:

Multivariable Path-Independence: lim_(x->a) f(x) = L requires identical limit along all paths; differing path limits => DNE
Iterated vs Simultaneous Limit: lim_x lim_y f(x,y) and lim_y lim_x f(x,y) may exist and differ, or exist when lim_((x,y)->(0,0)) DNE
Casorati-Weierstrass (Essential Singularity): near essential singularity z_0, f(D\{z_0}) is dense in C (Picard: omits at most 1 value)
Monotone Convergence Theorem (MCT): 0 <= f_n increasing to f -> lim integral f_n d mu = integral f d mu
Dominated Convergence Theorem (DCT): f_n -> f a.e. and |f_n| <= g in L**1 -> lim integral f_n d mu = integral f d mu
Fatou's Lemma: f_n >= 0 -> integral (liminf f_n) d mu <= liminf integral f_n d mu
Uniform Convergence Interchange: f_n -> f uniformly on [a,b] -> lim integral(a..b) f_n = integral(a..b) lim f_n
Sokhotski-Plemelj Formula: lim_(eps->0+) 1 / (x +- i*eps) -> P.V.(1/x) -+ i*pi*delta(x)

Advanced Limits Table:

| expression / limit type | result / condition |
|-------------------------|--------------------|
| lim_((x,y)->(0,0)) x*y / (x**2 + y**2) | DNE (value m/(1+m**2) along y = m*x) |
| lim_((x,y)->(0,0)) x**2*y / (x**2 + y**2) | 0 (\|.\| <= r*\|cos**2*sin\| <= r -> 0) |
| lim_(eps->0+) (1/pi) * eps / (x**2 + eps**2) | delta(x) (Poisson/Cauchy nascent delta) |
| lim_(eps->0+) (1/sqrt(4*pi*eps)) * e**(-x**2/(4*eps)) | delta(x) (heat-kernel nascent delta) |
| lim_(W->inf) sin(W*x) / (pi*x) | delta(x) (Dirichlet nascent delta) |
| Set-theoretic limsup A_n / liminf A_n | limsup = intersection_(N) union_(n>=N) A_n (i.o.); liminf = union_(N) intersection_(n>=N) A_n (a.a.) |
| Projective / Inverse limit lim_<- A_i | subobject of prod A_i compatible with transition morphisms |
| Inductive / Direct limit lim_-> A_i | quotient of disjoint union A_i by equivalence under morphisms |
| Almost sure convergence X_n -> X a.s. | P(lim X_n = X) = 1 |
| Convergence in probability X_n ->_P X | forall eps>0, lim P(\|X_n - X\| > eps) = 0 |
| Convergence in L**p: X_n ->_(L**p) X | lim E[\|X_n - X\|**p] = 0 |
| Convergence in distribution X_n ->_d X | lim F_n(x) = F(x) at continuity points <=> phi_n(t) -> phi(t) (Levy) |

==================== FOUNDATIONS: DEFINITIONS, LIMIT LAWS, AND FAILURE CASES ====================

Epsilon-Delta, Epsilon-N, and Epsilon-M Variants:

Epsilon-N Definition (Sequences): lim_(n->inf) a_n = L <=> forall eps>0 exists N: n >= N => |a_n - L| < eps
Epsilon-M Definition (Limit at +inf): lim_(x->+inf) f(x) = L <=> forall eps>0 exists M: x > M => |f(x) - L| < eps
Epsilon-M Definition (Limit at -inf): lim_(x->-inf) f(x) = L <=> forall eps>0 exists M: x < -M => |f(x) - L| < eps
Right-Hand Limit Definition: lim_(x->a+) f(x) = L <=> forall eps>0 exists delta>0: a < x < a + delta => |f(x) - L| < eps
Left-Hand Limit Definition: lim_(x->a-) f(x) = L <=> forall eps>0 exists delta>0: a - delta < x < a => |f(x) - L| < eps
Infinite Limit at a Finite Point (+inf): lim_(x->a) f(x) = +inf <=> forall K exists delta>0: 0 < |x - a| < delta => f(x) > K
Infinite Limit at a Finite Point (-inf): lim_(x->a) f(x) = -inf <=> forall K exists delta>0: 0 < |x - a| < delta => f(x) < K
Infinite Limit at Infinity (+inf, +inf): lim_(x->+inf) f(x) = +inf <=> forall K exists M: x > M => f(x) > K
Infinite Limit at Infinity (-inf at +inf): lim_(x->+inf) f(x) = -inf <=> forall K exists M: x > M => f(x) < K
Divergent Sequence to Infinity: a_n -> +inf <=> forall K exists N: n >= N => a_n > K (a_n -> inf in modulus: \|a_n\| -> inf, no sign)
One-Sided Infinite Limit Definition: lim_(x->a+) f(x) = +inf <=> forall K exists delta>0: a < x < a + delta => f(x) > K
Vertical Asymptote Criterion: x = a is a vertical asymptote of f if some one-sided limit at a is +inf or -inf
Horizontal Asymptote Criterion: y = L is a horizontal asymptote if lim_(x->+inf) f(x) = L or lim_(x->-inf) f(x) = L
Oblique Asymptote Criterion: y = m*x + c is an asymptote at +inf iff m = lim f(x)/x and c = lim (f(x) - m*x) both exist finite
Topological (Neighbourhood) Definition: lim_(x->a) f(x) = L <=> for every neighbourhood V of L there is a deleted neighbourhood U of a with f(U cap dom f) in V (a must be a limit point of dom f)
Extended-Real Neighbourhoods: neighbourhoods of +inf are (K, +inf], of -inf are [-inf, K); with them every monotone sequence has a limit in [-inf, +inf]
Limit Point Requirement: lim_(x->a) f(x) is defined only if a is a limit point of dom f; the value f(a) (even its existence) never affects the limit
Heine (Sequential) Criterion: lim_(x->a) f(x) = L <=> for every sequence x_n in dom f \ {a} with x_n -> a, f(x_n) -> L
Heine Criterion for Non-Existence: two sequences x_n, y_n -> a (x_n, y_n != a) with f(x_n) -> L_1 != L_2 (or one diverging) => lim_(x->a) f(x) DNE
Cauchy Criterion for Functions: finite lim_(x->a) f(x) exists <=> forall eps>0 exists delta>0: 0 < |x - a| < delta and 0 < |y - a| < delta => |f(x) - f(y)| < eps
Cauchy Criterion at Infinity: finite lim_(x->+inf) f(x) exists <=> forall eps>0 exists M: x, y > M => |f(x) - f(y)| < eps
Uniqueness in Hausdorff Spaces: limits of nets/filters are unique in a Hausdorff target space; in non-Hausdorff spaces (e.g. indiscrete) a sequence can converge to every point
Local Boundedness: lim_(x->a) f(x) = L finite => f is bounded on some deleted neighbourhood of a
Local Sign Preservation: lim_(x->a) f(x) = L > 0 => f(x) > L/2 > 0 on some deleted neighbourhood of a
Order Preservation (non-strict): f <= g near a and both limits exist => lim f <= lim g (strict f < g only gives lim f <= lim g, e.g. 0 < x**2 but lim_(x->0) x**2 = 0)
Absolute Value Law: lim f = L => lim |f| = |L|; the converse holds only when L = 0 (lim \|f\| = 0 <=> lim f = 0)
Shifted Zero-Limit Form: lim_(x->a) f(x) = L <=> lim_(x->a) (f(x) - L) = 0
Translation Reduction: lim_(x->a) f(x) = lim_(h->0) f(a + h)
Inversion Reduction: lim_(x->0+) f(x) = lim_(t->+inf) f(1/t); lim_(x->0-) f(x) = lim_(t->-inf) f(1/t)
Limit Equals "Divergence to Infinity" Convention: lim f = +inf means divergence in R with a specific behaviour; the limit does not exist as a real number
Subsequence Limit Principle: lim_(x->a) f(x) = L => lim f(x_n) = L along every sequence x_n -> a, x_n != a (necessary direction of Heine)

Limit Laws and Their Failure Cases:

Sum Law with Infinite Limits: f -> L finite, g -> +-inf => f + g -> +-inf; f -> +inf, g -> +inf => f + g -> +inf; f -> +inf, g -> -inf is the indeterminate form inf - inf
Product Law with Infinite Limits: f -> L != 0, g -> +-inf => f*g -> sign(L)*(+-inf); f -> +-inf, g -> +-inf => +-inf by sign rule; f -> 0, g -> inf is indeterminate (0*inf)
Quotient Law with Infinite Limits: f -> L finite, g -> +-inf => f/g -> 0; f -> L != 0, g -> 0 with g of one sign near a => f/g -> +-inf; 0/0 and inf/inf indeterminate
Reciprocal Law: f -> L != 0 => 1/f -> 1/L; f -> 0 and f > 0 near a => 1/f -> +inf; f -> 0 and f < 0 => 1/f -> -inf; \|f\| -> 0 => \|1/f\| -> +inf
Integer Power Law: f -> L => f**n -> L**n for integer n >= 1 (and n <= -1 if L != 0)
Root Law: f -> L and f >= 0 near a => f**(1/n) -> L**(1/n); for odd n the sign restriction is not needed
Bounded-Times-Null Law: g bounded near a and f -> 0 => f*g -> 0 (even if lim g does not exist)
Power-Exponential Law: f -> A > 0 and g -> B finite => f**g -> A**B; any other combination of (A, B) in {(0,0), (1,+-inf), (+inf,0)} is an indeterminate form
Squared Limit Law: f**2 -> L**2 does not imply f -> L (counter: a_n = (-1)**n has a_n**2 = 1 -> 1) but f**2 -> 0 <=> f -> 0
Sum Law Failure (neither limit exists): f = sin(1/x), g = -sin(1/x) near 0 => f + g = 0 -> 0 although neither lim f nor lim g exists
Product Law Failure (neither limit exists): f = g = sign(sin(1/x)) has no limit at 0 but f*g = 1 -> 1 wherever sin(1/x) != 0; f = sin(1/x), g = sin(1/x) gives f*g = sin**2(1/x) with no limit
Quotient Law Failure (0/0): f = x**2, g = x => f/g -> 0; f = x, g = x**2 => f/g DNE (+-inf); f = x, g = x => 1: the value of lim f/g is not determined by lim f = lim g = 0
Composition Failure Without Continuity: g(x) = 0, f(y) = 0 (y != 0), f(0) = 1 => lim_(x->0) f(g(x)) = 1 but lim_(y->0) f(y) = 0
Composition Law (Substitution, general): lim_(x->a) g(x) = b with g(x) != b near a, and lim_(y->b) f(y) = L => lim_(x->a) f(g(x)) = L (the condition g != b can be replaced by continuity of f at b)
Change-of-Variable Rule: lim_(x->a) f(x) = lim_(t->b) f(phi(t)) when phi is a continuous bijection near b with phi(b) = a, phi(t) != a for t != b
Max/Min Law: lim max(f, g) = max(lim f, lim g) and lim min(f, g) = min(lim f, lim g) (both finite, continuity of max/min)
Floor Function One-Sided Limits: lim_(x->n-) floor(x) = n - 1, lim_(x->n+) floor(x) = n (n integer); lim_(x->n) floor(x) DNE
Limit of Monotone Function: f monotone on (a, b) => lim_(x->a+) f(x) and lim_(x->b-) f(x) exist in [-inf, +inf] (equal to inf or sup)
Limit of Inverse Function: f continuous strictly monotone on an interval => f**(-1) continuous and lim_(y->f(a)) f**(-1)(y) = a
Periodic Function Limit: f periodic (period T > 0) and lim_(x->+inf) f(x) = L exists => f is constant = L
Limit of Derivative at Infinity: f -> L finite and f' -> M (exists) as x -> +inf => M = 0
Derivative-Limit Theorem (Slope): f continuous at a, differentiable near a, f'(x) -> M as x -> a => f'(a) exists and equals M
Mean-Slope Limit: lim_(x->+inf) f'(x) = M (finite or +-inf) => lim_(x->+inf) f(x)/x = M
Difference Limit Implies Slope: lim_(x->+inf) (f(x + 1) - f(x)) = M => lim_(x->+inf) f(x)/x = M (f locally bounded)
Cesaro Mean for Functions: f locally integrable and f(x) -> L as x -> +inf => (1/x) * integral(0..x) f(t) dt -> L
Barbalat's Lemma: f uniformly continuous on [0, inf) and integral(0..inf) f(t) dt converges => lim_(t->+inf) f(t) = 0
Limit of Integrable Monotone Function: f >= 0 decreasing and integral(1..inf) f converges => x*f(x) -> 0 as x -> +inf
Convex Function at Infinity: f convex on R and bounded above => f constant; f convex => lim_(x->+inf) f(x)/x exists in (-inf, +inf]
Intermediate-Value Limit Bridge: f continuous on [a, b), f(a) < 0 < lim_(x->b-) f(x) => f has a zero in (a, b)

Failure Cases of Limit Laws and Standard Counterexamples:

| expression (and point) | result / what it shows |
|------------------------|------------------------|
| **Counterexamples to naive limit manipulation** | |
| lim_(x->0) sin(1/x) + (-sin(1/x)) | 0 (sum has a limit although neither summand does) |
| lim_(x->0) sin(1/x) * x | 0 (bounded times null; product law not needed) |
| lim_(x->0) f(g(x)), g(x) = 0, f(0) = 1, f(y) = 0 else | 1 (while lim_(y->0) f(y) = 0: composition needs continuity) |
| lim_(x->0) x * floor(1/x) | 1 (squeeze: 1 - x < x*floor(1/x) <= 1) |
| lim_(x->0) floor(1/x) / (1/x) | 1 (floor(t)/t -> 1 as t -> +-inf) |
| lim_(x->0) x**2 * sin(1/x**2) | 0 (bounded times null) |
| lim_(x->0) (x**2 * sin(1/x**2))' (derivative) | DNE (derivative exists everywhere but is unbounded near 0: limit of derivative need not equal derivative) |
| lim_(x->0) x**2 * sin(1/x) derivative at 0 | f'(0) = 0 although f'(x) = 2x*sin(1/x) - cos(1/x) has no limit at 0 |
| lim_(x->0) x / \|x\| | DNE (left -1, right +1) |
| lim_(x->0) 1 / x**2 | +inf (both sides agree) |
| lim_(x->0) 1 / x | DNE in R (left -inf, right +inf; only one-point-compactified limit infinity exists) |
| lim_(x->0) 1 / \|x\| | +inf |
| lim_(x->0) sin(x) / \|x\| | DNE (left -1, right +1) |
| lim_(x->0) cos(1/x) | DNE (oscillates between -1 and 1) |
| lim_(x->0) x * cos(1/x) | 0 (squeeze \|x\|) |
| lim_(x->0) sin(1/x) / (1/x) | 0 (x*sin(1/x)) |
| lim_(x->+inf) sin(x) | DNE (periodic non-constant) |
| lim_(x->+inf) sin(x) / x | 0 (squeeze 1/x) |
| lim_(x->+inf) x * sin(x) | DNE (unbounded oscillation, neither +inf nor -inf) |
| lim_(x->+inf) (x + sin(x)) / x | 1 |
| lim_(x->+inf) x + sin(x) | +inf (x - 1 <= x + sin(x)) |
| lim_(x->+inf) (2*x + sin(x)) / (x - cos(x)) | 2 |
| lim_(x->+inf) (x + sin(x)) / (x + cos(x)) | 1 |
| lim_(x->+inf) (sin(x) + 2) / (cos(x) + 2) | DNE (periodic non-constant) |
| lim_(x->+inf) (1 + 1/x)**x * sin(x) | DNE (e times sin(x)) |
| lim_(n->inf) (-1)**n | DNE (subsequential limits -1 and +1) |
| lim_(n->inf) (-1)**n / n | 0 |
| lim_(n->inf) sin(n) | DNE (n mod 2*pi dense in the circle: every value in [-1, 1] is a subsequential limit) |

Continuity, Uniform Continuity, Squeeze, Monotone Limits, and Mean-Value Links:

Continuity via Limits: f is continuous at a (a in dom f, a limit point) <=> lim_(x->a) f(x) = f(a)
Continuity Epsilon-Delta: f continuous at a <=> forall eps>0 exists delta>0: |x - a| < delta => |f(x) - f(a)| < eps
Removable Discontinuity: lim_(x->a) f(x) = L exists finite but f(a) != L or f(a) undefined; redefining f(a) = L repairs continuity
Jump Discontinuity: both one-sided limits exist finite and differ; jump = f(a+) - f(a-)
Infinite / Essential (Second-Kind) Discontinuity: at least one one-sided limit is infinite or does not exist
Monotone Functions: a monotone function has only jump discontinuities, at most countably many
Continuity of Composition: g continuous at a and f continuous at g(a) => f o g continuous at a
Sequential Continuity: f continuous at a <=> x_n -> a implies f(x_n) -> f(a) (metric spaces)
Uniform Continuity Definition: forall eps>0 exists delta>0: for all x, y: |x - y| < delta => |f(x) - f(y)| < eps (delta independent of the point)
Heine-Cantor Theorem: f continuous on a compact metric space => f uniformly continuous
Uniform Continuity and Limits at Endpoints: f continuous on (a, b) bounded interval is uniformly continuous <=> lim_(x->a+) f and lim_(x->b-) f exist finite
Uniform Continuity on Unbounded Interval: f continuous on [0, inf) with finite lim_(x->inf) f(x) => f uniformly continuous
Lipschitz Implies Uniform Continuity: |f(x) - f(y)| <= K*|x - y| => uniformly continuous with delta = eps/K; the converse fails (sqrt(x) on [0, 1])
Uniformly Continuous Extension: f uniformly continuous on dense D of a metric space into a complete space => unique continuous extension to the closure, f(x) = lim f(d_n) for d_n -> x
Uniformly Continuous Functions Are Linearly Bounded: f uniformly continuous on R => \|f(x)\| <= A + B*\|x\|
Failure of Uniform Continuity: 1/x on (0, 1], x**2 on R, sin(x**2) on R and sin(1/x) on (0, 1] are continuous but not uniformly continuous
Squeeze Theorem (Sequences): b_n <= a_n <= c_n for n >= N and b_n -> L, c_n -> L => a_n -> L
Squeeze for Infinite Limits: f >= g near a and g -> +inf => f -> +inf; f <= g and g -> -inf => f -> -inf
Squeeze at Zero (Absolute Version): \|f(x) - L\| <= g(x) and g(x) -> 0 => f(x) -> L
Comparison Test for Limits (Order Limits): f <= g near a with limits F, G => F <= G
Monotone Convergence for Sequences: a_n increasing and bounded above => a_n -> sup a_n; decreasing and bounded below => a_n -> inf a_n; unbounded monotone => +-inf
Monotone Limit of Functions at Infinity: f increasing on [a, inf) => lim_(x->+inf) f(x) = sup f in (-inf, +inf]
Nested Interval Property: nested closed bounded intervals [a_n, b_n] with b_n - a_n -> 0 shrink to a single point c = lim a_n = lim b_n
Bolzano-Weierstrass for Sequences: bounded sequence has a convergent subsequence (existence of limit points, not of the limit)
Fixed-Point Limit Rule: x_(n+1) = g(x_n), g continuous, x_n -> L => L = g(L)
Recursion Limit Technique: if a_(n+1) = g(a_n) is monotone and bounded then its limit is a fixed point of g (solve L = g(L), select the root consistent with monotonicity)
Mean Value Limit Form (Cauchy): lim_(x->a) (f(x) - f(a))/(g(x) - g(a)) = lim_(c->a) f'(c)/g'(c) when the latter exists (Cauchy MVT: f'(c)/g'(c) = (f(x) - f(a))/(g(x) - g(a)) for some c between a and x)
Derivative as Limit: f'(a) = lim_(h->0) (f(a + h) - f(a))/h = lim_(x->a) (f(x) - f(a))/(x - a)
Symmetric Derivative: lim_(h->0) (f(a + h) - f(a - h))/(2*h) = f'(a) when f is differentiable at a; the symmetric limit can exist without differentiability (f = \|x\| at 0 gives 0)
Second Derivative as Limit: f''(a) = lim_(h->0) (f(a + h) - 2*f(a) + f(a - h))/h**2 when f''(a) exists; the converse fails (f = x*\|x\| has symmetric second difference 0 at a = 0 but f''(0) does not exist)
Higher-Order Taylor Limit (Peano): f n times differentiable at a => f(x) = sum_(k=0..n) f^(k)(a)*(x - a)**k/k! + o((x - a)**n)
Limit Definition of Integral (Riemann): integral(a..b) f(x) dx = lim_(\|P\|->0) sum f(t_i)*(x_i - x_(i-1)) for f Riemann integrable
Limit Definition of Exponential: e**x = lim_(n->inf) (1 + x/n)**n for all real (and complex) x
Limit Definition of ln: ln(x) = lim_(n->inf) n*(x**(1/n) - 1) = lim_(h->0) (x**h - 1)/h for x > 0
Limit Definition of Power: x**a = lim_(n->inf) (1 + a*ln(x)/n)**n for x > 0, all real a
Limit Definition of e: e = lim_(n->inf) (1 + 1/n)**n = lim_(n->inf) sum_(k=0..n) 1/k! = lim_(n->inf) n/(n!)**(1/n)

L'Hopital, Taylor, Asymptotic, and Hierarchy Rules:

L'Hopital Rule (0/0, finite point): f, g differentiable near a (a excluded), f, g -> 0, g' != 0 near a, lim f'/g' = L (finite or +-inf) => lim f/g = L
L'Hopital Rule (inf/inf): g -> +-inf (f need not tend to infinity), g' != 0 near a, lim f'/g' = L (finite or +-inf) => lim f/g = L
L'Hopital at Infinity: same statements for x -> +-inf with f, g differentiable on a neighbourhood of infinity
L'Hopital One-Sided Version: valid for x -> a+ and x -> a- separately, with hypotheses on the one-sided interval
L'Hopital Converse Failure: lim f/g can exist while lim f'/g' DNE: f = x**2*sin(1/x), g = x at 0 gives f/g -> 0 but f'/g' = 2x*sin(1/x) - cos(1/x) has no limit
L'Hopital Cycling Failure: lim_(x->+inf) sinh(x)/cosh(x) = 1 but differentiating swaps sinh and cosh forever without resolving the limit; divide by e**x instead
L'Hopital Failure (g' vanishing): f = x + sin(x)*cos(x), g = e**(sin x)*f: f'/g' -> 0 as x -> +inf (where defined) but f/g = e**(-sin x) has no limit; the hypothesis g' != 0 near the point is essential
L'Hopital Requires Indeterminate Form: (1 + x)/x at 0 is not 0/0; formal differentiation gives 1/1 = 1 whereas the true behaviour is +-inf (no limit in R)
Repeated L'Hopital: applicable as long as each intermediate quotient is again 0/0 or inf/inf and conditions hold; the n-fold quotient f^(n)/g^(n) gives the answer when it exists
Cauchy Mean Value Theorem: f, g continuous on [a, b], differentiable on (a, b), g' != 0 => exists c: (f(b) - f(a))/(g(b) - g(a)) = f'(c)/g'(c) (the proof tool for L'Hopital)
Stolz-Cesaro Analogue of L'Hopital: lim a_n/b_n = lim (a_(n+1) - a_n)/(b_(n+1) - b_n) for strictly monotone b_n -> inf (or a_n, b_n -> 0 with b_n strictly decreasing)
Taylor Method for Quotients: f = A*(x - a)**p + o((x - a)**p), g = B*(x - a)**q + o((x - a)**q), A, B != 0 => lim f/g = 0 (p > q), A/B (p = q), +-inf (p < q)
Taylor Method for Compositions: substitute the expansion of the inner function into the outer; keep terms through the first order that survives the cancellation
Little-o Calculus (Algebra of o): o(x**m) + o(x**n) = o(x**min(m, n)); x**m * o(x**n) = o(x**(m + n)); o(x**n)**k = o(x**(nk)); o(x**n) in o(x**m) for n > m
Big-O Algebra: O(f) + O(g) = O(max(\|f\|, \|g\|)); O(f)*O(g) = O(f*g); o(f)*O(g) = o(f*g); O(f) is closed under bounded multiples
Landau Theta, Omega Definitions: f = Theta(g) <=> c\|g\| <= \|f\| <= C\|g\| near the point; f = Omega(g) <=> \|f\| >= c\|g\|; f = O(g) <=> \|f\| <= C\|g\|; f = o(g) <=> f/g -> 0
Limit Characterisation of Landau Classes: lim \|f/g\| < inf => f = O(g); lim f/g = 0 => f = o(g); 0 < lim \|f/g\| < inf => f = Theta(g) (converse implications need limsup/liminf)
Limsup/Liminf Characterisation: f = O(g) <=> limsup \|f/g\| < inf; f = Omega(g) <=> liminf \|f/g\| > 0 (g != 0 near the point)
Asymptotic Equivalence Definition: f ~ g <=> lim f/g = 1; equivalent to f = g*(1 + o(1)) and to f - g = o(g)
Equivalence Relation Property: ~ is reflexive, symmetric, transitive; f ~ g and f -> L != 0, inf => g -> L (same limit); equivalence does not preserve differences (x + 1 ~ x but (x + 1) - x = 1 != 0)
Multiplicative Replacement Rule: lim f*g = lim f_1*g_1 if f ~ f_1 and g ~ g_1 (if either limit exists); the same holds for quotients and for powers f**c with constant c
Additive Replacement Failure: replacing summands by equivalents inside a difference is invalid: tan x ~ x and sin x ~ x, yet tan x - sin x ~ x**3/2 (not 0 at that order)
Equivalence of Exponentials: f ~ g does not imply e**f ~ e**g; it holds iff f - g -> 0
Equivalence of Logarithms: f ~ g and f -> L in [0, +inf] with L != 1 => ln f ~ ln g; fails for L = 1 (1 + x ~ 1 + 2*x at 0 but ln(1 + x) ~ x while ln(1 + 2*x) ~ 2*x)
Equivalence under Composition: f ~ g as y -> b and phi(x) -> b => f(phi(x)) ~ g(phi(x))
Standard Equivalents at 0: sin x ~ x, tan x ~ x, arcsin x ~ x, arctan x ~ x, sinh x ~ x, tanh x ~ x, ln(1 + x) ~ x, e**x - 1 ~ x, 1 - cos x ~ x**2/2, (1 + x)**a - 1 ~ a*x (a != 0), a**x - 1 ~ x*ln(a) (a > 0, a != 1)
Standard Equivalents at +inf: sqrt(x**2 + 1) ~ x, ln(x + 1) ~ ln x, x**2 + x ~ x**2, e**x + x**100 ~ e**x, Gamma(x + 1) ~ sqrt(2*pi*x)*(x/e)**x
Hardy Field Definition: a field of germs at +inf of real functions closed under differentiation; every element is eventually of constant sign, and ultimately monotone
Hardy Field Limit Theorem: every f in a Hardy field has lim_(x->+inf) f(x) in [-inf, +inf] (limits exist, no oscillation)
Hardy Field Examples: germs at +inf of rational functions; of logarithmico-exponential (L) functions built from R and x by +, -, *, /, exp, log (Hardy's L-functions form a Hardy field)
Hardy's L-Functions Theorem: for f, g in the L-class the ratio f/g is eventually monotone and has a limit in [-inf, +inf]; hence L-functions are totally ordered by growth at +inf
Comparability Class (Gruntz): f and g are comparable if lim_(x->+inf) \|log f\|/\|log g\| is finite nonzero (same exponential scale); f >> g if f/g -> inf
Gruntz Algorithm Steps: (1) compute the mrv set of the expression at +inf, (2) rewrite all mrv members as powers of one representative w -> 0+, (3) expand in w with coefficients from lower comparability classes (recursively), (4) the leading term decides: exponent of w, sign and limit of its coefficient
Mrv Set (Gruntz): the set of subexpressions of maximal comparability class among all exp/log subexpressions; limit determined by the leading term of the asymptotic expansion in the mrv variable
Comparability Hierarchy: ln ln x << (ln x)**a << x**b << c**x << x**x << e**(x**2) << e**(e**x) as x -> +inf (a > 0, b > 0, c > 1; strict, each is o of the next)
Scale of Comparison: a totally ordered family (phi_a) with phi_a = o(phi_b) for a < b; asymptotic expansions are series in a scale; power-log scale: x**a*(ln x)**b with lexicographic order
Asymptotic Series: sum a_n*phi_n(x) with phi_(n+1) = o(phi_n) is an asymptotic expansion of f if f - sum_(k<n) a_k*phi_k = O(phi_n) for each n (no convergence implied)
Uniqueness of Asymptotic Expansion: coefficients a_n of an asymptotic expansion of f in a fixed scale are unique; a function can have several expansions in different scales
Asymptotic Integration/Differentiation: asymptotic series can be integrated term by term; term-by-term differentiation requires f' to have an asymptotic expansion
Dominant Balance Method: determine the asymptotic behaviour of a solution of an equation by balancing the two largest terms and checking the rest are smaller
Order Relation Transitivity: f = o(g), g = O(h) => f = o(h); f = O(g), g = o(h) => f = o(h); f = O(g), g = O(h) => f = O(h)
Bachmann-Landau Mixed Rule: f ~ g <=> f = g + o(g); f = Theta(g) does not imply f ~ g
Big-O Negation Pitfall: f = O(g) says nothing about the behaviour of f - g or about the existence of the limit f/g
Factorial Position in the Hierarchy: c**n << n! << n**n for fixed c > 1 as n -> inf, and n! ~ sqrt(2*pi*n)*(n/e)**n

==================== EXTENDED STANDARD LIMITS TABLES ====================

Standard Limits (Algebraic, Rational, and Radical):

| expression (and point) | limit (and conditions) |
|------------------------|------------------------|
| **Polynomial and rational at a point** | |
| lim_(x->1) (x**n - 1) / (x - 1) | n (n a positive integer; any real n also gives n) |
| lim_(x->a) (x**m - a**m) / (x**n - a**n) | (m / n) * a**(m - n) (a != 0, n != 0) |
| lim_(x->1) (x**m - 1) / (x**n - 1) | m / n (n != 0) |
| lim_(x->2) (x**2 - 4) / (x - 2) | 4 |
| lim_(x->-1) (x**3 + 1) / (x + 1) | 3 |
| lim_(x->3) (x**2 - 9) / (x**2 - 5*x + 6) | 6 |
| lim_(x->1) (x**3 - 1) / (x**2 - 1) | 3 / 2 |
| lim_(x->1) (x**n - 1 - n*(x - 1)) / (x - 1)**2 | n*(n - 1) / 2 (n a positive integer) |
| lim_(x->1) (x + x**2 + ... + x**n - n) / (x - 1) | n*(n + 1) / 2 |
| lim_(x->0) ((1 + x)**a - 1) / x | a (a real) |
| lim_(x->0) ((1 + x)**a - 1 - a*x) / x**2 | a*(a - 1) / 2 |
| lim_(x->0) ((1 + x)**a - (1 + x)**b) / x | a - b |
| lim_(x->0) ((1 + a*x)**m - (1 + b*x)**m) / x | m*(a - b) |
| lim_(x->0) (1/x - 1/(x*(1 + x))) | 1 |
| lim_(x->0) (1/x - 1/(e**x - 1)) | 1 / 2 |
| lim_(x->0) (1/sin(x) - 1/x) | 0 |
| lim_(x->0) (1/x - cot(x)) | 0 |
| lim_(x->0) (1/sin(x)**2 - 1/x**2) | 1 / 3 |
| lim_(x->0) (1/x**2 - cot(x)**2) | 2 / 3 |
| **Rational functions at infinity** | |
| lim_(x->+-inf) (a*x + b) / (c*x + d) | a / c (c != 0) |
| lim_(x->+-inf) (3*x**2 + 2*x) / (5*x**2 - 1) | 3 / 5 |
| lim_(x->+-inf) (x**2 + 1) / (x**2 - 1) | 1 |
| lim_(x->+inf) (x**3 + x) / (2*x**2) | +inf |
| lim_(x->-inf) (x**3 + x) / (2*x**2) | -inf |
| lim_(x->+-inf) x**2 / (x**3 + 1) | 0 |
| lim_(x->+inf) ((x**2 + 1)/(x + 1) - x) | -1 |
| lim_(x->+inf) P(x) (polynomial of degree d >= 1, leading coefficient a) | +inf if a > 0; -inf if a < 0 |
| lim_(x->-inf) P(x) (polynomial of degree d >= 1, leading coefficient a) | sign(a) * (-1)**d * inf |
| lim_(x->0+) x**p | 0 (p > 0); 1 (p = 0); +inf (p < 0) |
| lim_(x->+inf) x**p | +inf (p > 0); 1 (p = 0); 0 (p < 0) |
| **Radicals and roots at a point** | |
| lim_(x->0) (sqrt(1 + x) - 1) / x | 1 / 2 |
| lim_(x->0) (sqrt(1 + x) - sqrt(1 - x)) / x | 1 |
| lim_(x->0) (cbrt(1 + x) - 1) / x | 1 / 3 |
| lim_(x->0) ((1 + x)**(1/n) - 1) / x | 1 / n (n != 0) |
| lim_(x->0) (sqrt(1 + x) - 1 - x/2) / x**2 | -1 / 8 |
| lim_(x->0) (sqrt(1 + x) + sqrt(1 - x) - 2) / x**2 | -1 / 4 |
| lim_(x->0) (sqrt(1 + x**2) - 1) / x**2 | 1 / 2 |
| lim_(x->0) (1 - sqrt(1 - x**2)) / x**2 | 1 / 2 |
| lim_(x->4) (sqrt(x) - 2) / (x - 4) | 1 / 4 |
| lim_(x->a) (sqrt(x) - sqrt(a)) / (x - a) | 1 / (2*sqrt(a)) (a > 0) |
| lim_(x->a) (x**(1/n) - a**(1/n)) / (x - a) | a**(1/n - 1) / n (a > 0) |
| lim_(x->0) (sqrt(a + x) - sqrt(a - x)) / x | 1 / sqrt(a) (a > 0) |
| lim_(x->0) (cbrt(1 + x) - cbrt(1 - x)) / x | 2 / 3 |
| lim_(x->0) (sqrt(1 + tan(x)) - sqrt(1 + sin(x))) / x**3 | 1 / 4 |
| **Radicals at infinity** | |
| lim_(x->+inf) (sqrt(x**2 + x) - x) | 1 / 2 |
| lim_(x->+inf) x * (sqrt(x**2 + 1) - x) | 1 / 2 |
| lim_(x->+inf) (sqrt(x + 1) - sqrt(x)) | 0 |
| lim_(x->+inf) sqrt(x) * (sqrt(x + 1) - sqrt(x)) | 1 / 2 |
| lim_(x->+inf) (sqrt(x**2 + 2*x + 3) - sqrt(x**2 - x + 1)) | 3 / 2 |
| lim_(x->+inf) (sqrt(x + sqrt(x)) - sqrt(x)) | 1 / 2 |
| lim_(x->+inf) (sqrt(x + sqrt(x + sqrt(x))) - sqrt(x)) | 1 / 2 |
| lim_(x->+inf) (cbrt(x**3 + x**2) - x) | 1 / 3 |
| lim_(x->+inf) ((x**n + a*x**(n - 1) + ...)**(1/n) - x) | a / n (n >= 1 integer, lower-order terms arbitrary) |
| lim_(x->+inf) sqrt(x**2 + 1) / x | 1 |
| lim_(x->-inf) sqrt(x**2 + 1) / x | -1 |
| lim_(x->+-inf) (x**2 + 1)**(1/2) / \|x\| | 1 |
| lim_(x->+inf) (sqrt(x**2 + 1) + x) / x | 2 |
| lim_(x->+inf) (cbrt(x + 1) - cbrt(x)) | 0 |
| lim_(x->+inf) x**(2/3) * (cbrt(x + 1) - cbrt(x)) | 1 / 3 |

Standard Limits (Roots, Powers, and Factorials of n):

| sequence limit (n -> inf) | limit (and conditions) |
|---------------------------|------------------------|
| **Roots and powers of n** | |
| lim n**(1/n) | 1 |
| lim a**(1/n) | 1 (a > 0) |
| lim (ln(n))**(1/n) | 1 |
| lim (n**k)**(1/n) | 1 (k fixed real) |
| lim (a**n + b**n)**(1/n) | max(a, b) (a, b >= 0) |
| lim (a_1**n + ... + a_k**n)**(1/n) | max(a_1, ..., a_k) (a_i >= 0) |
| lim (n + 1)**(1/n) - n**(1/n) | 0 |
| lim n**(1/ln(n)) | e |
| lim n * (n**(1/n) - 1) / ln(n) | 1 |
| lim n * (a**(1/n) - 1) | ln(a) (a > 0) |
| lim n**2 * (a**(1/n) - a**(1/(n + 1))) | ln(a) (a > 0) |
| lim n * (sqrt(1 + 1/n) - 1) | 1 / 2 |
| lim n * (cbrt(n + 1) - cbrt(n)) / n**(1/3) | 1 / 3 |
| lim (n!)**(1/n) / n | 1 / e |
| lim n / (n!)**(1/n) | e |
| lim (n**n / n!)**(1/n) | e |
| lim (binomial(2n, n))**(1/n) | 4 |
| lim (binomial(n, floor(n/2)))**(1/n) | 2 |
| lim (n!)**(1/n) | +inf |
| lim (2n)! / (n!)**2 / 4**n * sqrt(n) | 1 / sqrt(pi) |
| lim (a_n)**(1/n) = lim a_(n+1) / a_n | when the latter limit exists (a_n > 0) |
| **Growth of geometric, polynomial, factorial** | |
| lim n**k / a**n | 0 (a > 1, k real) |
| lim a**n / n! | 0 (a real) |
| lim n! / a**n | +inf (a real) |
| lim n! / n**n | 0 |
| lim n**n / n! | +inf |
| lim n! * e**n / n**n / sqrt(n) | sqrt(2*pi) |
| lim q**n | 0 (\|q\| < 1); 1 (q = 1); +inf (q > 1); DNE (q <= -1) |
| lim n**k * q**n | 0 (\|q\| < 1) |
| lim (1/n!) * sum_(k=0..n) k! | 1 |
| lim n! / (n + 1)! | 0 |
| lim (n + 1)**k / n**k | 1 |
| lim (2**n + 3**n) / (3**n + 4**n) | 0 |
| lim (2**n + 3**n) / (3**n - 2**n) | 1 |
| lim (n**2 + 2**n) / (3**n + n**3) | 0 |
| lim ln(n!) / (n * ln(n)) | 1 |
| lim (ln(n!) - n*ln(n) + n) / ln(n) | 1 / 2 |
| lim n**(ln n) / 2**n | 0 |
| lim n**(ln n) / n**k | +inf (k fixed) |
| lim (ln n)**n / n**(ln n) | +inf |
| lim n**(ln ln n) / n**k | +inf (k fixed) |
| lim (ln n)**(ln n) / n**k | +inf (k fixed) |
| lim n / 2**n | 0 |
| lim sqrt(n) * q**n | 0 (\|q\| < 1) |
| **e-type sequence limits** | |
| lim (1 + 1/n)**n | e |
| lim (1 - 1/n)**n | 1 / e |
| lim (1 + x/n)**n | e**x |
| lim (1 + 1/n)**(n + 1) | e |
| lim (1 + 1/n)**(2*n) | e**2 |
| lim (1 + 1/(2*n))**n | sqrt(e) |
| lim (1 + 2/n)**n | e**2 |
| lim ((n + 1)/(n - 1))**n | e**2 |
| lim (n/(n + 1))**n | 1 / e |
| lim ((n + a)/(n + b))**n | e**(a - b) |
| lim (1 - 1/n**2)**n | 1 |
| lim (1 + 1/n**2)**n | 1 |
| lim (1 + 1/sqrt(n))**n | +inf |
| lim (1 + 1/n)**(n**2) / e**n | e**(-1/2) |
| lim n * (e - (1 + 1/n)**n) | e / 2 |
| lim (1 + 1/n)**n * (1 + 1/n) | e |
| lim (cos(1/n))**(n**2) | e**(-1/2) |
| lim (n * sin(1/n))**(n**2) | e**(-1/6) |
| lim (1 + sin(1/n))**n | e |
| lim (1 + 1/n + 1/n**2)**n | e |
| lim (1 + a/n + b/n**2)**n | e**a |
| lim (n * tan(1/n))**(n**2) | e**(1/3) |
| lim (1 + 1/n)**(n**2) * e**(-n) | e**(-1/2) |
| lim (sum_(k=0..n) 1/k!) | e |
| lim n * n! * (e - sum_(k=0..n) 1/k!) | 1 |
| lim sin(2*pi*e*n!) | 0 (e*n! = integer + 1/(n+1) + o(1/n)) |
| lim n * sin(2*pi*e*n!) | 2*pi |
| lim n * sin(1/n) | 1 |
| lim n * sin(pi/n) | pi |
| lim n * tan(1/n) | 1 |
| lim n**2 * (1 - cos(1/n)) | 1 / 2 |
| lim sin(pi*sqrt(n**2 + 1)) | 0 |
| lim sin(pi*sqrt(n**2 + n)) | DNE (equals (-1)**n * cos(pi/(8*n) + ...), subsequential limits -1 and 1) |
| lim cos(pi*n) | DNE (= (-1)**n) |
| lim sqrt(n**2 + n) - n | 1 / 2 |
| lim n - sqrt(n**2 - n) | 1 / 2 |
| lim (n**2 + n)**(1/2) - (n**2 - n)**(1/2) | 1 |

Standard Limits (Exponential and Logarithm, All Bases):

| expression (and point) | limit (and conditions) |
|------------------------|------------------------|
| **Exponential limits at 0** | |
| lim_(x->0) (a**x - 1) / x | ln(a) (a > 0) |
| lim_(x->0) (a**x - b**x) / x | ln(a / b) (a, b > 0) |
| lim_(x->0) (a**x - 1) / (b**x - 1) | ln(a) / ln(b) (a > 0, b > 0, b != 1) |
| lim_(x->0) (e**(a*x) - e**(b*x)) / x | a - b |
| lim_(x->0) (e**x - e**(-x)) / x | 2 |
| lim_(x->0) (e**x - 1 - x) / x**2 | 1 / 2 |
| lim_(x->0) (e**x - 1 - x - x**2/2) / x**3 | 1 / 6 |
| lim_(x->0) (e**x - sum_(k=0..n) x**k/k!) / x**(n+1) | 1 / (n + 1)! |
| lim_(x->0) (e**x - cos(x)) / x | 1 |
| lim_(x->0) (e**x - e**(sin x)) / (x - sin x) | 1 |
| lim_(x->0) (e**(tan x) - e**(sin x)) / (tan x - sin x) | 1 |
| lim_(x->0) (e**(x**2) - 1) / x**2 | 1 |
| lim_(x->0) (e**(3*x) - 1) / sin(2*x) | 3 / 2 |
| lim_(x->0) (e**x - 1) / sin(x) | 1 |
| lim_(x->0) (2**x - 3**x) / x | ln(2/3) |
| lim_(x->0) (cosh(x) - e**(x**2/2)) / x**4 | -1 / 12 |
| lim_(x->0) (e**(x) - (1 + x)) / (x * sin x) | 1 / 2 |
| lim_(x->0) (x * e**x - sin x) / x**2 | 1 |
| lim_(x->0-) e**(1/x) | 0 |
| lim_(x->0) e**(-1/x**2) / x**n | 0 (all n: every derivative of e**(-1/x**2) at 0 equals 0) |
| lim_(x->+inf) e**x / x**n | +inf (all n) |
| lim_(x->-inf) e**x * \|x\|**n | 0 (all n) |
| **Logarithm limits** | |
| lim_(x->0) ln(1 + x) / x | 1 |
| lim_(x->0) (ln(1 + x) - x) / x**2 | -1 / 2 |
| lim_(x->0) (ln(1 + x) - x + x**2/2) / x**3 | 1 / 3 |
| lim_(x->0) log_a(1 + x) / x | 1 / ln(a) (a > 0, a != 1) |
| lim_(x->0) ln(cos(x)) / x**2 | -1 / 2 |
| lim_(x->0) ln(1 + sin x) / x | 1 |
| lim_(x->0) ln(1 + x)/ sin(x) | 1 |
| lim_(x->1) ln(x) / (x - 1) | 1 |
| lim_(x->1) ln(x) / (x**a - 1) | 1 / a (a != 0) |
| lim_(x->1) (x**a - 1) / (x**b - 1) | a / b (b != 0) |
| lim_(x->1) (ln(x) - x + 1) / (x - 1)**2 | -1 / 2 |
| lim_(x->0) (ln(1 + x) - ln(1 - x)) / x | 2 |
| lim_(x->0) ln((1 + x)/(1 - x)) / x | 2 |
| lim_(x->0) (ln(1 + x) - sin x) / x**2 | -1 / 2 |
| lim_(x->0+) x**p * ln(x) | 0 (p > 0) |
| lim_(x->0+) x**p * \|ln(x)\|**q | 0 (p > 0, q real) |
| lim_(x->0+) ln(x) | -inf |
| lim_(x->0+) ln(x) / ln(sin x) | 1 |
| lim_(x->0+) ln(sin x) / ln(x) | 1 |
| lim_(x->0+) ln(x) * ln(1 - x) | 0 |
| lim_(x->0+) x * ln(x)**2 | 0 |
| lim_(x->0+) 1 / (x * ln(x)) | -inf (x*ln(x) -> 0 through negative values) |
| lim_(x->+inf) ln(x) | +inf |
| lim_(x->+inf) (ln(x + 1) - ln(x)) | 0 |
| lim_(x->+inf) x * (ln(x + 1) - ln(x)) | 1 |
| lim_(x->+inf) ln(x) / ln(x + 1) | 1 |
| lim_(x->+inf) ln(ln(x)) / ln(x) | 0 |
| lim_(x->+inf) (ln(x))**p / x**q | 0 (q > 0) |
| lim_(x->+inf) log_a(x) / log_b(x) | ln(b) / ln(a) (a, b > 0, != 1) |
| lim_(x->+inf) ln(1 + e**x) / x | 1 |
| lim_(x->+inf) (ln(1 + e**x) - x) | 0 |
| lim_(x->-inf) ln(1 + e**x) | 0 |
| lim_(x->+inf) x**(1/ln(x)) | e |
| lim_(x->+inf) (ln(x))**(1/x) | 1 |
| lim_(x->+inf) (ln(1 + x**2)) / ln(x) | 2 |
| lim_(x->+inf) ln(x**a + 1) / ln(x) | a (a > 0) |
| **Power-exponential forms (0**0, inf**0, 1**inf)** | |
| lim_(x->0+) x**x | 1 |
| lim_(x->0+) (1/x)**x | 1 |
| lim_(x->0+) x**(1/x) | 0 |
| lim_(x->0+) x**(sin x) | 1 |
| lim_(x->0+) (sin x)**x | 1 |
| lim_(x->0+) (sin x)**(tan x) | 1 |
| lim_(x->0+) (tan x)**(sin x) | 1 |
| lim_(x->0+) x**(x**x) | 0 |
| lim_(x->0+) x**(1/ln(x)) | e |
| lim_(x->0+) (x**x)**x | 1 |
| lim_(x->0+) x**(x**2) | 1 |
| lim_(x->0+) (-ln(x))**x | 1 |
| lim_(x->0+) (1 + x)**(1/x) | e |
| lim_(x->0) (1 + a*x)**(b/x) | e**(a*b) |
| lim_(x->0) (1 + sin x)**(1/x) | e |
| lim_(x->0) (1 + tan x)**(1/sin x) | e |
| lim_(x->0) (cos x)**(1/x**2) | e**(-1/2) |
| lim_(x->0) (cos x)**(1/x) | 1 |
| lim_(x->0) (cosh x)**(1/x**2) | e**(1/2) |
| lim_(x->0) (sin(x)/x)**(1/x**2) | e**(-1/6) |
| lim_(x->0) (sin(x)/x)**(3/x**2) | e**(-1/2) |
| lim_(x->0) (x/sin(x))**(1/x**2) | e**(1/6) |
| lim_(x->0) (tan(x)/x)**(1/x**2) | e**(1/3) |
| lim_(x->0) ((e**x - 1)/x)**(1/x) | sqrt(e) |
| lim_(x->0) ((1 + x)/(1 - x))**(1/x) | e**2 |
| lim_(x->0) ((1 + a*x)/(1 + b*x))**(1/x) | e**(a - b) |
| lim_(x->0) (e**x + x)**(1/x) | e**2 |
| lim_(x->0) ((a**x + b**x)/2)**(1/x) | sqrt(a*b) (a, b > 0) |
| lim_(x->0) ((a**x + b**x + c**x)/3)**(1/x) | (a*b*c)**(1/3) (a, b, c > 0) |
| lim_(x->0) (1 + x**2)**(1/x) | 1 |
| lim_(x->0) ((1 + x)**(1/x) - e) / x | -e / 2 |
| lim_(x->+inf) (1 + 1/x)**x | e |
| lim_(x->-inf) (1 + 1/x)**x | e |
| lim_(x->+inf) (1 + a/x)**(b*x) | e**(a*b) |
| lim_(x->+inf) (1 - 1/x)**x | 1 / e |
| lim_(x->+inf) (x/(x + 1))**x | 1 / e |
| lim_(x->+inf) ((x + 1)/(x - 1))**x | e**2 |
| lim_(x->+inf) (1 + 1/x)**(x**2) | +inf |
| lim_(x->+inf) (1 + 1/x**2)**x | 1 |
| lim_(x->+inf) ((x**2 + 1)/(x**2 - 1))**(x**2) | e**2 |
| lim_(x->+inf) (cos(1/x))**(x**2) | e**(-1/2) |
| lim_(x->+inf) (1 + sin(1/x))**x | e |
| lim_(x->+inf) (x**(1/x) - 1) * x / ln(x) | 1 |
| lim_(x->+inf) (e**x + 1)**(1/x) | e |
| lim_(x->-inf) (e**x + 1)**(1/x) | 1 |
| lim_(x->+inf) (x**a + 1)**(1/ln(x)) | e**a (a > 0) |
| lim_(x->+inf) x**(1/x) | 1 |
| lim_(x->+inf) (a**x + b**x)**(1/x) | max(a, b) (a, b > 0) |
| lim_(x->-inf) (a**x + b**x)**(1/x) | min(a, b) (a, b > 0) |
| lim_(x->+inf) (x + 1)**(1/ln(x)) | e |

Standard Limits (Trigonometric and Inverse Trigonometric):

| expression (and point) | limit (and conditions) |
|------------------------|------------------------|
| **Sine, tangent, and secant-type limits at 0** | |
| lim_(x->0) sin(a*x) / x | a |
| lim_(x->0) sin(a*x) / sin(b*x) | a / b (b != 0) |
| lim_(x->0) tan(a*x) / tan(b*x) | a / b (b != 0) |
| lim_(x->0) sin(a*x) / tan(b*x) | a / b (b != 0) |
| lim_(x->0) (x - sin x) / x**3 | 1 / 6 |
| lim_(x->0) (tan x - x) / x**3 | 1 / 3 |
| lim_(x->0) (x - sin x) / (x - tan x) | -1 / 2 |
| lim_(x->0) (sin x - x cos x) / x**3 | 1 / 3 |
| lim_(x->0) (tan x - sin x) / x**3 | 1 / 2 |
| lim_(x->0) (tan x - sin x) / sin(x)**3 | 1 / 2 |
| lim_(x->0) (sin(tan x) - tan(sin x)) / x**7 | 1 / 30 |
| lim_(x->0+) (x - sin x) / x**5 | +inf (x - sin x ~ x**3/6; the two-sided limit DNE: -inf from the left) |
| lim_(x->0) (sin x - x + x**3/6) / x**5 | 1 / 120 |
| lim_(x->0) (tan x - x - x**3/3) / x**5 | 2 / 15 |
| lim_(x->0) x / sin(x) | 1 |
| lim_(x->0) x * cot(x) | 1 |
| lim_(x->0) (1 - x * cot(x)) / x**2 | 1 / 3 |
| lim_(x->0) x * csc(x) | 1 |
| lim_(x->0) sin(x**2) / x | 0 |
| lim_(x->0) sin(x**2) / (1 - cos x) | 2 |
| lim_(x->0) sin(sin x) / x | 1 |
| lim_(x->0) sin(pi*x) / x | pi |
| lim_(x->1) sin(pi*x) / (1 - x) | pi |
| lim_(x->0+) sin(x) / sqrt(1 - cos x) | sqrt(2) |
| lim_(x->0-) sin(x) / sqrt(1 - cos x) | -sqrt(2) |
| lim_(x->0) sin(x) / \|x\| | DNE (left -1, right +1) |
| lim_(x->0) (sin x)**2 / x**2 | 1 |
| **Cosine limits at 0** | |
| lim_(x->0) (1 - cos x) / x**2 | 1 / 2 |
| lim_(x->0) (1 - cos(a*x)) / (1 - cos(b*x)) | a**2 / b**2 (b != 0) |
| lim_(x->0) (cos(a*x) - cos(b*x)) / x**2 | (b**2 - a**2) / 2 |
| lim_(x->0) (1 - cos x) / x | 0 |
| lim_(x->0) (1 - cos x) / sin(x) | 0 |
| lim_(x->0) (1 - cos x) / tan(x)**2 | 1 / 2 |
| lim_(x->0) (cos x - 1 + x**2/2) / x**4 | 1 / 24 |
| lim_(x->0) (cos x - e**(-x**2/2)) / x**4 | -1 / 12 |
| lim_(x->0) (1 - cos(x) * cos(2*x)) / x**2 | 5 / 2 |
| lim_(x->0) (1 - cos(x) * cos(2*x) * cos(3*x)) / x**2 | 7 |
| lim_(x->0) (1 - cos(x)**n) / x**2 | n / 2 (n a positive integer) |
| lim_(x->0) (1 - sqrt(cos x)) / x**2 | 1 / 4 |
| lim_(x->0) (1 - cos(x)**(1/n)) / x**2 | 1 / (2*n) (n > 0) |
| lim_(x->0) (cos(x) - cos(3*x)) / (1 - cos(2*x)) | 2 |
| lim_(x->0) (1 - cos(1 - cos x)) / x**4 | 1 / 8 |
| **Shifted-point trigonometric limits** | |
| lim_(x->a) (sin x - sin a) / (x - a) | cos(a) |
| lim_(x->a) (cos x - cos a) / (x - a) | -sin(a) |
| lim_(x->a) (tan x - tan a) / (x - a) | sec(a)**2 (cos a != 0) |
| lim_(h->0) (sin(x + h) - sin(x - h)) / h | 2*cos(x) |
| lim_(h->0) (sin(x + h) - 2*sin(x) + sin(x - h)) / h**2 | -sin(x) |
| lim_(x->pi/2) (pi/2 - x) * tan(x) | 1 |
| lim_(x->pi/2) cos(x) / (pi/2 - x) | 1 |
| lim_(x->pi/2) (1 - sin x) / (pi/2 - x)**2 | 1 / 2 |
| lim_(x->pi/2) (sec x - tan x) | 0 |
| lim_(x->pi/2-) tan(x) | +inf |
| lim_(x->pi/2+) tan(x) | -inf |
| lim_(x->pi) sin(x) / (pi - x) | 1 |
| lim_(x->pi) (1 + cos x) / (pi - x)**2 | 1 / 2 |
| lim_(x->pi/4) (sin x - cos x) / (x - pi/4) | sqrt(2) |
| lim_(x->pi/4) (tan x - 1) / (x - pi/4) | 2 |
| lim_(x->pi/4) (sqrt(2)*cos x - 1) / (1 - tan x) | 1 / 2 |
| lim_(x->pi/6) (2*sin x - 1) / (6*x - pi) | sqrt(3) / 6 |
| lim_(x->pi/3) (1 - 2*cos x) / (pi - 3*x) | -sqrt(3) / 3 |
| lim_(x->0) tan(pi/4 + x)**(1/x) | e**2 |
| **Trigonometric limits at infinity and for sequences** | |
| lim_(x->+inf) sin(x) / x | 0 |
| lim_(x->+inf) x * sin(1/x) | 1 |
| lim_(x->+inf) x**2 * sin(1/x) | +inf |
| lim_(x->+inf) x * (1 - cos(1/x)) | 0 |
| lim_(x->+inf) x**2 * (1 - cos(1/x)) | 1 / 2 |
| lim_(x->+inf) x * tan(1/x) | 1 |
| lim_(x->+inf) (sin(x) + cos(x)) / x | 0 |
| lim_(x->+inf) cos(1/x) | 1 |
| lim_(x->+inf) sin(sqrt(x + 1)) - sin(sqrt(x)) | 0 |
| lim_(x->+inf) cos(sqrt(x + 1)) - cos(sqrt(x)) | 0 |
| lim_(x->+inf) (1/x) * integral(0..x) sin(t)**2 dt | 1 / 2 |
| **Inverse trigonometric limits** | |
| lim_(x->0) asin(x) / x | 1 |
| lim_(x->0) acos(x) | pi / 2 |
| lim_(x->0) atan(a*x) / (b*x) | a / b (b != 0) |
| lim_(x->0) (asin x - x) / x**3 | 1 / 6 |
| lim_(x->0) (x - atan x) / x**3 | 1 / 3 |
| lim_(x->0) (atan x - x + x**3/3) / x**5 | 1 / 5 |
| lim_(x->0) (asin x - atan x) / x**3 | 1 / 2 |
| lim_(x->0) (asin x - sin x) / x**3 | 1 / 3 |
| lim_(x->0) (tan x - atan x) / x**3 | 2 / 3 |
| lim_(x->0) asin(x) / atan(x) | 1 |
| lim_(x->0) atan(x) / sin(x) | 1 |
| lim_(x->1-) acos(x) / sqrt(2 * (1 - x)) | 1 |
| lim_(x->-1+) acos(x) | pi |
| lim_(x->1-) asin(x) | pi / 2 |
| lim_(x->0+) atan(1/x) | pi / 2 |
| lim_(x->0-) atan(1/x) | -pi / 2 |
| lim_(x->0) atan(1/x) | DNE (left -pi/2, right +pi/2) |
| lim_(x->+inf) x * (pi/2 - atan x) | 1 |
| lim_(x->+-inf) atan(x) / x | 0 |
| lim_(x->+inf) (atan(x + 1) - atan(x)) | 0 |
| lim_(x->+inf) x**2 * (atan(x + 1) - atan(x)) | 1 |
| lim_(x->+inf) acot(x) | 0 |
| lim_(x->+inf) asec(x) | pi / 2 |
| lim_(x->+inf) acsc(x) | 0 |

Standard Limits (Hyperbolic, Inverse Hyperbolic, and Growth Hierarchy):

| expression (and point) | limit (and conditions) |
|------------------------|------------------------|
| **Hyperbolic limits** | |
| lim_(x->0) tanh(x) / x | 1 |
| lim_(x->0) (sinh x - x) / x**3 | 1 / 6 |
| lim_(x->0) (x - tanh x) / x**3 | 1 / 3 |
| lim_(x->0) (cosh x - cos x) / x**2 | 1 |
| lim_(x->0) (sinh x - sin x) / x**3 | 1 / 3 |
| lim_(x->0) (cosh(a*x) - 1) / (cosh(b*x) - 1) | a**2 / b**2 (b != 0) |
| lim_(x->0) (cosh x - 1 - x**2/2) / x**4 | 1 / 24 |
| lim_(x->0) x * coth(x) | 1 |
| lim_(x->0+) coth(x) | +inf |
| lim_(x->0-) coth(x) | -inf |
| lim_(x->+inf) sinh(x) / e**x | 1 / 2 |
| lim_(x->+inf) cosh(x) / e**x | 1 / 2 |
| lim_(x->+inf) cosh(x) / sinh(x) | 1 |
| lim_(x->+-inf) coth(x) | +-1 |
| lim_(x->+inf) sech(x) | 0 |
| lim_(x->+inf) e**(2*x) * (1 - tanh x) | 2 |
| lim_(x->+inf) (cosh x)**(1/x) | e |
| lim_(x->+inf) (sinh x)**(1/x) | e |
| lim_(x->+inf) (ln(cosh x) - x) | -ln(2) |
| lim_(x->+inf) (ln(2 * sinh x) - x) | 0 |
| lim_(x->+inf) (cosh(x) - sinh(x)) | 0 |
| lim_(x->+inf) (cosh(x + a) / cosh(x)) | e**a |
| **Inverse hyperbolic limits** | |
| lim_(x->0) asinh(x) / x | 1 |
| lim_(x->0) atanh(x) / x | 1 |
| lim_(x->0) (x - asinh x) / x**3 | 1 / 6 |
| lim_(x->0) (atanh x - x) / x**3 | 1 / 3 |
| lim_(x->1-) atanh(x) | +inf |
| lim_(x->1-) atanh(x) / ln(1/(1 - x)) | 1 / 2 |
| lim_(x->1+) acosh(x) / sqrt(2*(x - 1)) | 1 |
| lim_(x->+inf) asinh(x) / ln(x) | 1 |
| lim_(x->+inf) (asinh(x) - ln(2*x)) | 0 |
| lim_(x->+inf) (acosh(x) - ln(2*x)) | 0 |
| lim_(x->-inf) (asinh(x) + ln(2*\|x\|)) | 0 |
| lim_(x->+inf) acoth(x) | 0 |
| lim_(x->0+) asech(x) - ln(2/x) | 0 |
| lim_(x->0+) acsch(x) - ln(2/x) | 0 |
| **Growth-rate hierarchy (x -> +inf, a, b, c > 0, d > 1)** | |
| lim (ln x)**a / x**b | 0 |
| lim x**b / (ln x)**a | +inf |
| lim x**a / d**x | 0 |
| lim d**x / x**a | +inf |
| lim d**x / x! (x integer) | 0 |
| lim x! / x**x | 0 |
| lim x**x / e**(x**2) | 0 |
| lim e**(c*x) / e**(x**2) | 0 |
| lim e**(x**2) / e**(e**x) | 0 |
| lim x / ln(x) | +inf |
| lim ln(ln x) / (ln x)**a | 0 |
| lim ln(x) / ln(ln x) | +inf |
| lim x**(ln x) / e**(x**a) | 0 |
| lim x**(ln x) / x**c | +inf |
| lim (ln x)**(ln x) / x**c | +inf |
| lim e**(sqrt(ln x)) / x**a | 0 |
| lim e**(sqrt(ln x)) / (ln x)**a | +inf |
| lim e**(sqrt(x)) / x**a | +inf |
| lim e**(sqrt(x)) / e**(c*x) | 0 |
| lim 2**(2**n) / 3**n | +inf |
| lim x**x / d**x | +inf |
| lim (x + 1)! / x! / x | 1 |
| lim log_2(x)**2 / sqrt(x) | 0 |
| lim sqrt(ln x) / ln(ln x) | +inf |
| lim (ln x)**a * x**(-b) | 0 |
| lim x * e**(-x) | 0 |
| lim x**2 * e**(-sqrt(x)) | 0 |
| lim ln(x**a + 1) / ln(x**b + 1) | a / b |

Standard Limits (Stirling, Harmonic, Gamma_E, Wallis, and Product Forms):

| expression (n -> inf unless stated) | limit (and conditions) |
|-------------------------------------|------------------------|
| **Stirling and factorial asymptotics** | |
| lim n! / (sqrt(2*pi*n) * (n/e)**n) | 1 |
| lim (ln(n!) - n*ln(n) + n - (1/2)*ln(2*pi*n)) | 0 |
| lim n * (ln(n!) - n*ln(n) + n - (1/2)*ln(2*pi*n)) | 1 / 12 |
| lim (n**n * e**(-n) * sqrt(2*pi*n)) / n! | 1 |
| lim_(x->+inf) Gamma(x + 1) / (sqrt(2*pi*x) * (x/e)**x) | 1 |
| lim_(x->+inf) ln(Gamma(x)) / (x * ln(x)) | 1 |
| lim_(x->+inf) Gamma(x + a) / (Gamma(x) * x**a) | 1 (a real) |
| lim_(x->+inf) Gamma(x + 1/2) / (Gamma(x) * sqrt(x)) | 1 |
| lim binomial(2n, n) * sqrt(pi*n) / 4**n | 1 |
| lim binomial(2n, n) / 4**n | 0 (but sqrt(n) * binomial(2n, n)/4**n -> 1/sqrt(pi)) |
| lim (2n)! / (2**(2n) * (n!)**2 * sqrt(n)) | 1 / sqrt(pi) |
| lim (2**(2n) * (n!)**2) / ((2n)! * sqrt(n)) | sqrt(pi) |
| lim (2n - 1)!! / (2n)!! * sqrt(n) | 1 / sqrt(pi) |
| lim ((2n)!! / (2n - 1)!!)**2 / n | pi |
| lim (2n)!! / (2n + 1)!! * sqrt(n) | sqrt(pi) / 2 |
| lim binomial(n, k) / n**k | 1 / k! (k fixed) |
| lim binomial(n + k, k) / n**k | 1 / k! (k fixed) |
| lim binomial(n, n/2) * sqrt(n) / 2**n | sqrt(2/pi) (n even) |
| lim n!/(n**(n + 1/2) * e**(-n)) | sqrt(2*pi) |
| **Wallis product forms** | |
| lim prod_(k=1..n) (4*k**2) / (4*k**2 - 1) | pi / 2 |
| lim prod_(k=1..n) (2k)(2k)/((2k - 1)(2k + 1)) | pi / 2 |
| lim_(n->inf) integral(0..pi/2) sin(x)**(2n) dx / integral(0..pi/2) sin(x)**(2n+1) dx | 1 (basis of the Wallis product) |
| lim sqrt(n) * integral(0..pi/2) sin(x)**n dx | sqrt(pi/2) |
| lim sqrt(n) * integral(0..1) (1 - x**2)**n dx | sqrt(pi) / 2 |
| lim sqrt(n) * integral(0..1) (1 + x**2)**(-n) dx | sqrt(pi) / 2 |
| **Harmonic numbers and Euler's constant** | |
| lim (H_n - ln(n)) | gamma_E = 0.5772156649... |
| lim H_n / ln(n) | 1 |
| lim n * (H_n - ln(n) - gamma_E) | 1 / 2 |
| lim (H_(2n) - H_n) | ln(2) |
| lim sum_(k=1..n) 1/(n + k) | ln(2) |
| lim sum_(k=n+1..n**2) 1/k - ln(n) | 0 |
| lim sum_(k=1..n) n / (n**2 + k**2) | pi / 4 |
| lim sum_(k=1..n) k / (n**2 + k**2) | ln(2) / 2 |
| lim sum_(k=1..n) 1 / sqrt(n**2 + k) | 1 |
| lim sum_(k=1..n) k / n**2 | 1 / 2 |
| lim sum_(k=1..n) k**a / n**(a + 1) | 1 / (a + 1) (a > -1) |
| lim sum_(k=1..n) sin(k*pi/n) / n | 2 / pi |
| lim sum_(k=1..n) 1 / (k * (k + 1)) | 1 |
| lim sum_(k=1..n) 1 / (k * (k + 1) * (k + 2)) | 1 / 4 |
| lim sum_(k=1..n) 1 / k**2 | pi**2 / 6 |
| lim sum_(k=1..n) (-1)**(k-1) / k | ln(2) |
| lim (sum_(k=1..n) 1/(2*k - 1) - (1/2)*ln(n)) | ln(2) + gamma_E / 2 |
| lim (sum_(k=1..n) ln(k) / k - (ln n)**2 / 2) | gamma_1 = -0.0728158... (first Stieltjes constant) |
| lim_(s->1+) (zeta(s) - 1/(s - 1)) | gamma_E |
| lim_(s->1) (s - 1) * zeta(s) | 1 |
| lim_(x->0) (psi(x) + 1/x) | -gamma_E (psi = digamma) |
| lim_(x->+inf) (psi(x) - ln(x)) | 0 |
| lim_(x->+inf) x * psi'(x) | 1 |
| lim_(x->+inf) (ln(x) - psi(x)) * x | 1 / 2 |
| **Infinite products** | |
| lim prod_(k=1..n) (1 + 1/k**2) | sinh(pi) / pi = 3.676078... |
| lim prod_(k=2..n) (1 - 1/k**2) | 1 / 2 |
| lim prod_(k=1..n) (1 - 1/(4*k**2)) | 2 / pi |
| lim prod_(k=1..n) (1 - x**2/(k**2 * pi**2)) | sin(x) / x |
| lim prod_(k=1..n) cos(x / 2**k) | sin(x) / x (x != 0) |
| lim prod_(k=0..n) (1 + x**(2**k)) | 1 / (1 - x) (\|x\| < 1) |
| lim prod_(k=2..n) (1 - 1/k) | 0 (equals 1/n) |
| lim prod_(k=1..n) (1 + 1/k) | +inf (equals n + 1) |
| lim prod_(k=2..n) (k**3 - 1) / (k**3 + 1) | 2 / 3 |
| lim prod_(k=1..n) (1 + k/n**2) | e**(1/2) |
| lim prod_(k=1..n) (1 + k**2/n**3) | e**(1/3) |
| lim (prod_(k=1..n) (n + k))**(1/n) / n | 4 / e |
| lim (prod_(k=1..n) (1 + k/n))**(1/n) | 4 / e |
| lim (prod_(k=1..n) k**k)**(1/n**2) / sqrt(n) | e**(-1/4) |
| lim_(n->inf) prod_(p <= n, p prime) (1 - 1/p) * ln(n) | e**(-gamma_E) (Mertens' third theorem) |
| lim_(n->inf) (sum_(p <= n, p prime) 1/p - ln(ln(n))) | M = 0.2614972... (Meissel-Mertens constant) |
| lim_(x->+inf) pi(x) * ln(x) / x | 1 (prime number theorem) |
| lim_(n->inf) p_n / (n * ln(n)) | 1 (p_n = nth prime) |
| lim_(x->+inf) (1/x) * sum_(n <= x) mu(n) | 0 (equivalent to the prime number theorem) |

Standard Limits (Gamma, Beta, Zeta, Error Function, Bessel, Airy, Lambert W, Elliptic):

| expression (and point) | limit (and conditions) |
|------------------------|------------------------|
| **Gamma and Beta function limits** | |
| lim_(x->0+) x * Gamma(x) | 1 |
| lim_(x->0+) Gamma(x) | +inf |
| lim_(x->0-) Gamma(x) | -inf |
| lim_(x->-n) (x + n) * Gamma(x) | (-1)**n / n! (n = 0, 1, 2, ...) |
| lim_(x->+inf) Gamma(x) | +inf |
| lim_(x->+inf) Gamma(x + 1) / Gamma(x) / x | 1 |
| lim_(x->0+) (Gamma(x) - 1/x) | -gamma_E |
| lim_(x->0) (Gamma(1 + x) - 1) / x | -gamma_E |
| lim_(x->0) (Gamma(1 + x) * Gamma(1 - x) - 1) / x**2 | pi**2 / 6 |
| lim_(x->0) Gamma(1 + x) * Gamma(1 - x) | 1 |
| lim_(x->1) Gamma(x) | 1 |
| lim_(x->+inf) Gamma(x + a) / Gamma(x + b) / x**(a - b) | 1 |
| lim_(x->+inf) B(x, y) * x**y / Gamma(y) | 1 (y > 0 fixed) |
| lim_(x->0+) x * B(x, y) | 1 (y > 0) |
| lim_(x->+inf) binomial(x, k) / x**k * k! | 1 (k fixed) |
| lim_(n->inf) n**x * B(n, x) | Gamma(x) (x > 0) |
| lim_(n->inf) n! * n**x / (x * (x + 1) * ... * (x + n)) | Gamma(x) (Gauss product, x not 0, -1, -2, ...) |
| lim_(n->inf) (1 - t/n)**n for t < n integrated: integral(0..n) (1 - t/n)**n * t**(x-1) dt | Gamma(x) (Re x > 0) |
| lim_(x->+inf) ln(Gamma(x + 1)) - x*ln(x) + x | +inf (grows like (1/2) * ln(2*pi*x)) |
| **Riemann zeta, eta, and L-functions** | |
| lim_(s->1+) zeta(s) | +inf |
| lim_(s->1) (s - 1) * zeta(s) | 1 |
| lim_(s->+inf) zeta(s) | 1 |
| lim_(s->+inf) 2**s * (zeta(s) - 1) | 1 |
| lim_(sigma->+inf) zeta(sigma + i*t) | 1 (uniformly in t) |
| lim_(s->1) eta(s) | ln(2) (eta = Dirichlet eta, eta(s) = (1 - 2**(1 - s)) * zeta(s)) |
| lim_(s->1) (1 - 2**(1 - s)) * zeta(s) | ln(2) |
| lim_(s->+inf) eta(s) | 1 |
| lim_(s->1+) (s - 1) * L(s, chi_0) | phi(q) / q (chi_0 principal character mod q) |
| lim_(s->1) L(s, chi_4) | pi / 4 (chi_4 non-principal mod 4) |
| lim_(s->1+) (s - 1) * sum_(n >= 1) 1/n**s | 1 |
| lim_(x->+inf) (sum_(n=1..x) 1/n**s - x**(1-s)/(1 - s)) | zeta(s) (s > 0, s != 1) |
| **Error function and relatives** | |
| lim_(x->+-inf) erf(x) | +-1 |
| lim_(x->0) erf(x) / x | 2 / sqrt(pi) |
| lim_(x->+inf) x * e**(x**2) * erfc(x) | 1 / sqrt(pi) |
| lim_(x->+inf) erfc(x) / (e**(-x**2) / (x*sqrt(pi))) | 1 |
| lim_(x->+inf) (1 - Phi(x)) / (phi(x) / x) | 1 (Mills ratio; Phi, phi standard normal cdf, pdf) |
| lim_(x->+inf) 2 * x * D(x) | 1 (D = Dawson function, D(x) ~ 1/(2*x)) |
| lim_(x->0) D(x) / x | 1 |
| lim_(x->+inf) integral(x..inf) e**(-t**2) dt * 2*x * e**(x**2) | 1 |
| lim_(x->0) (erf(x) - 2*x/sqrt(pi)) / x**3 | -2 / (3*sqrt(pi)) |
| lim_(y->1-) erfinv(y) | +inf |
| **Bessel and related** | |
| lim_(x->0) J_nu(x) / x**nu | 1 / (2**nu * Gamma(nu + 1)) (nu > -1, not a negative integer) |
| lim_(x->0) J_0(x) | 1 |
| lim_(x->0) (1 - J_0(x)) / x**2 | 1 / 4 |
| lim_(x->+inf) J_nu(x) | 0 (J_nu(x) = sqrt(2/(pi*x)) * cos(x - nu*pi/2 - pi/4) + O(x**(-3/2))) |
| lim_(x->+inf) sqrt(x) * J_nu(x) | DNE (oscillates with amplitude sqrt(2/pi)) |
| lim_(x->+inf) sqrt(2*pi*x) * e**(-x) * I_nu(x) | 1 |
| lim_(x->+inf) sqrt(2*x/pi) * e**x * K_nu(x) | 1 |
| lim_(x->0) I_nu(x) / x**nu | 1 / (2**nu * Gamma(nu + 1)) (nu > -1) |
| lim_(x->0+) K_nu(x) * x**nu | 2**(nu - 1) * Gamma(nu) (nu > 0) |
| lim_(x->0+) K_0(x) / (-ln(x)) | 1 |
| lim_(x->0+) Y_0(x) / ln(x) | 2 / pi |
| lim_(x->0+) Y_nu(x) * x**nu | -Gamma(nu) * 2**nu / pi (nu > 0) |
| lim_(nu->+inf) J_nu(x) * sqrt(2*pi*nu) * (2*nu/(e*x))**nu | 1 (x > 0 fixed) |
| lim_(n->inf) J_n(n * sech(alpha)) * sqrt(2*pi*n*tanh(alpha)) * e**(n*(alpha - tanh(alpha))) | 1 (alpha > 0, Debye) |
| **Airy functions** | |
| lim_(x->+inf) Ai(x) | 0 |
| lim_(x->+inf) Ai(x) / (e**(-(2/3)*x**(3/2)) / (2*sqrt(pi)*x**(1/4))) | 1 |
| lim_(x->+inf) Bi(x) / (e**((2/3)*x**(3/2)) / (sqrt(pi)*x**(1/4))) | 1 |
| lim_(x->+inf) Ai(-x) | 0 (Ai(-x) ~ sin((2/3)*x**(3/2) + pi/4) / (sqrt(pi) * x**(1/4))) |
| lim_(x->-inf) Ai(x) * \|x\|**(1/4) | DNE (oscillates, amplitude 1/sqrt(pi)) |
| lim_(x->-inf) Bi(x) | 0 |
| **Lambert W** | |
| lim_(x->+inf) W(x) / ln(x) | 1 (principal branch W_0) |
| lim_(x->+inf) (W(x) - ln(x) + ln(ln(x))) | 0 |
| lim_(x->+inf) W(x) | +inf |
| lim_(x->0) W(x) / x | 1 |
| lim_(x->-1/e+) W_0(x) | -1 |
| lim_(x->-1/e+) (W_0(x) + 1) / sqrt(2*(1 + e*x)) | 1 |
| lim_(x->0-) W_(-1)(x) | -inf |
| lim_(x->0-) W_(-1)(x) / ln(-x) | 1 |
| **Elliptic integrals** | |
| lim_(k->0) K(k) | pi / 2 |
| lim_(k->0) (K(k) - pi/2) / k**2 | pi / 8 |
| lim_(k->0) (E(k) - pi/2) / k**2 | -pi / 8 |
| lim_(k->1-) E(k) | 1 |
| lim_(k->1-) K(k) | +inf |
| lim_(k->1-) (K(k) - ln(4 / sqrt(1 - k**2))) | 0 |
| lim_(k->1-) K(k) / ln(1 / sqrt(1 - k**2)) | 1 |
| **Exponential integral, logarithmic integral, sine and cosine integrals** | |
| lim_(x->0+) (E_1(x) + ln(x)) | -gamma_E |
| lim_(x->0+) (Ei(x) - ln(x)) | gamma_E |
| lim_(x->+inf) x * e**x * E_1(x) | 1 |
| lim_(x->+inf) li(x) * ln(x) / x | 1 |
| lim_(x->0+) (Ci(x) - ln(x)) | gamma_E |
| lim_(x->+inf) Ci(x) | 0 |
| lim_(x->0) Si(x) / x | 1 |
| lim_(x->+inf) Si(x) | pi / 2 |
| lim_(x->-inf) Si(x) | -pi / 2 |
| lim_(x->+inf) x * (pi/2 - Si(x)) | DNE (equals cos(x) + O(1/x): oscillates in [-1, 1]) |
| lim_(x->+inf) x * Ci(x) | DNE (equals sin(x) + O(1/x)) |
| lim_(x->+inf) Shi(x) / (e**x / (2*x)) | 1 |

Dirichlet, Fresnel, Frullani, and Oscillatory-Integral Limits:

| expression | limit (and conditions) |
|------------|------------------------|
| lim_(R->+inf) integral(0..R) sin(x)/x dx | pi / 2 |
| lim_(R->+inf) integral(-R..R) sin(x)/x dx | pi |
| lim_(lambda->+inf) integral(0..a) sin(lambda*x)/x dx | pi / 2 (a > 0) |
| lim_(lambda->+inf) integral(0..a) sin(lambda*x)/x dx | -pi / 2 (a < 0, i.e. odd in a) |
| lim_(R->+inf) integral(0..R) (1 - cos x)/x**2 dx | pi / 2 |
| lim_(R->+inf) integral(0..R) sin(x)**2 / x**2 dx | pi / 2 |
| lim_(R->+inf) integral(0..R) sin(x)**3 / x dx | pi / 4 |
| lim_(R->+inf) integral(0..R) sin(a*x) / x dx | (pi/2) * sign(a) |
| lim_(R->+inf) integral(0..R) sin(x**2) dx | (1/2) * sqrt(pi/2) |
| lim_(R->+inf) integral(0..R) cos(x**2) dx | (1/2) * sqrt(pi/2) |
| lim_(R->+inf) integral(0..R) sin(pi*t**2/2) dt | 1 / 2 (Fresnel S(inf)) |
| lim_(R->+inf) integral(0..R) cos(pi*t**2/2) dt | 1 / 2 (Fresnel C(inf)) |
| lim_(R->+inf) integral(0..R) sin(x)/sqrt(x) dx | sqrt(pi/2) |
| lim_(R->+inf) integral(0..R) cos(x)/sqrt(x) dx | sqrt(pi/2) |
| lim_(R->+inf) integral(0..R) sin(x)/x**p dx | Gamma(1 - p)*cos(pi*p/2) (0 < p < 2, p != 1; equals pi/2 at p = 1) |
| lim_(R->+inf) integral(0..R) x*sin(x)/(1 + x**2) dx | pi / (2*e) |
| lim_(R->+inf) integral(0..R) cos(x)/(1 + x**2) dx | pi / (2*e) |
| lim_(R->+inf) integral(1..R) sin(x)/x dx | pi/2 - Si(1) |
| lim_(R->+inf) integral(0..R) sin(x)*e**(-a*x)/x dx | atan(1/a) (a > 0; equals pi/2 - atan(a)) |
| lim_(R->+inf) integral(0..R) (f(a*x) - f(b*x))/x dx | (f(0) - f(+inf)) * ln(b/a) (Frullani: f continuous, f(+inf) exists, a, b > 0) |
| lim_(R->+inf) integral(0..R) (e**(-a*x) - e**(-b*x))/x dx | ln(b/a) (a, b > 0) |
| lim_(R->+inf) integral(0..R) (cos(a*x) - cos(b*x))/x dx | ln(b/a) (a, b > 0; the integrand is bounded at 0) |
| lim_(lambda->+inf) integral(a..b) f(x)*sin(lambda*x) dx | 0 (Riemann-Lebesgue, f in L**1) |
| lim_(n->inf) integral(-pi..pi) f(x)*cos(n*x) dx | 0 (Riemann-Lebesgue) |
| integral(0..pi) sin((n + 1/2)*t) / sin(t/2) dt | pi (for every integer n >= 0; D_n(t) = 1 + 2*sum_(k=1..n) cos(k*t)) |
| lim_(n->inf) integral(-pi..pi) D_n(t) f(x - t) dt / (2*pi) | f(x) (D_n Dirichlet kernel; at points of Dini continuity) |
| lim_(n->inf) integral(-pi..pi) F_n(t) f(x - t) dt / (2*pi) | f(x) (F_n Fejer kernel, f continuous at x; uniformly if f continuous periodic) |

==================== INDETERMINATE FORMS AND WORKED REDUCTIONS ====================

Indeterminate Forms and Determinate Forms:

Seven Indeterminate Forms: 0/0, inf/inf, 0*inf, inf - inf, 1**inf, 0**0, inf**0 (the value of the limit of f/g, f*g, f - g, f**g is not determined by the limits of f and g alone)
Determinate Forms: inf + inf = inf, inf * inf = inf, 0 + 0 = 0, 0**inf = 0 (base -> 0+), inf**inf = inf, c/0+- (c != 0) = +-inf (by sign), c/inf = 0, 0**(positive) = 0, (+inf)**(negative) = 0
Form 0/0 Reduction: factor and cancel, rationalize, use standard limits, L'Hopital, or Taylor series
Form inf/inf Reduction: divide numerator and denominator by the dominant term, or apply L'Hopital, or compare growth rates
Form 0*inf Reduction: write f*g = f/(1/g) (0/0) or g/(1/f) (inf/inf); choose the arrangement whose derivative is simpler
Form inf - inf Reduction: combine over a common denominator, multiply by the conjugate, or factor the dominant term out (x - sqrt(x**2 + x) = x*(1 - sqrt(1 + 1/x)))
Form 1**inf Reduction: f**g = exp(g*ln f); since ln f ~ f - 1 when f -> 1, lim f**g = exp(lim g*(f - 1)) whenever that limit exists
Form 0**0 Reduction: f**g = exp(g*ln f); with f -> 0+ and g -> 0 reduce g*ln f to a quotient g/(1/ln f)
Form inf**0 Reduction: f**g = exp(g*ln f); with f -> inf and g -> 0 reduce g*ln f to ln f/(1/g)
Rule of 1**inf (Exponential Shortcut): lim f(x)**g(x) = e**(lim g(x)*(f(x) - 1)) when f -> 1, g -> +-inf and the limit of g*(f - 1) exists
Taylor Reduction Principle: every indeterminate form built from analytic functions at a finite point reduces to the leading coefficients after expanding each function to the first non-cancelling order
Substitution for One-Sided Limits: lim_(x->+inf) f(x) = lim_(t->0+) f(1/t); lim_(x->0+) f(x) = lim_(t->+inf) f(1/t)
Conjugate Multiplication Rule: sqrt(A) - sqrt(B) = (A - B)/(sqrt(A) + sqrt(B)); cbrt(A) - cbrt(B) = (A - B)/(cbrt(A)**2 + cbrt(A)*cbrt(B) + cbrt(B)**2)
Dominant-Term Rule: for x -> +inf factor the fastest-growing term out of every sum, keeping remaining terms in the form 1 + o(1)
Zero Times Bounded: f -> 0 and g bounded => f*g -> 0; infinity times an oscillating bounded factor is not determined (x*sin x has no limit at +inf)

Indeterminate Forms with Worked Reductions:

| expression (form) | reduction and value |
|-------------------|---------------------|
| **0/0** | |
| lim_(x->0) sin(x)/x (0/0) | standard limit 1 |
| lim_(x->0) (e**x - 1)/x (0/0) | derivative of e**x at 0 equals 1 |
| lim_(x->0) (1 - cos x)/x**2 (0/0) | half-angle: 2*sin(x/2)**2/x**2 = (1/2)*(sin(x/2)/(x/2))**2 -> 1/2 |
| lim_(x->1) (x**3 - 1)/(x - 1) (0/0) | factor: x**2 + x + 1 -> 3 |
| lim_(x->0) (sqrt(1 + x) - 1)/x (0/0) | conjugate: 1/(sqrt(1 + x) + 1) -> 1/2 |
| lim_(x->0) (x - sin x)/x**3 (0/0) | Taylor: sin x = x - x**3/6 + ... -> 1/6; or L'Hopital 3 times |
| lim_(x->0) (e**x - 1 - x)/x**2 (0/0) | L'Hopital twice: e**x/2 -> 1/2 |
| lim_(x->0) (tan x - x)/(x - sin x) (0/0) | Taylor: (x**3/3)/(x**3/6) = 2 |
| lim_(x->0) (x*cos x - sin x)/x**3 (0/0) | Taylor: (x - x**3/2 - x + x**3/6)/x**3 = -1/3 |
| lim_(x->0) (a**x - b**x)/x (0/0) | ln(a) - ln(b) (derivative at 0) |
| lim_(x->0) (ln(1 + x) - x)/x**2 (0/0) | L'Hopital: (1/(1 + x) - 1)/(2x) -> -1/2 |
| lim_(x->0) (sin(x) - x)/(cos(x) - 1) (0/0) | (-x**3/6)/(-x**2/2) -> 0 |
| lim_(x->0) (sqrt(1 + x) - sqrt(1 - x))/x (0/0) | conjugate: 2/(sqrt(1 + x) + sqrt(1 - x)) -> 1 |
| lim_(x->0) tan(5x)/sin(3x) (0/0) | (5x)/(3x) -> 5/3 |
| lim_(x->0) (e**(x) - e**(-x) - 2x)/(x - sin x) (0/0) | (x**3/3)/(x**3/6) -> 2 |
| lim_(x->0) (cos x - 1 + x**2/2)/x**4 (0/0) | Taylor: 1/24 |
| lim_(x->0) (arctan x - arcsin x)/x**3 (0/0) | Taylor: (-x**3/3 - x**3/6)/x**3 = -1/2 |
| **inf/inf** | |
| lim_(x->+inf) (3x**2 + 1)/(x**2 - 5) (inf/inf) | divide by x**2 -> 3 |
| lim_(x->+inf) ln(x)/x (inf/inf) | L'Hopital: (1/x)/1 -> 0 |
| lim_(x->+inf) e**x/x**2 (inf/inf) | L'Hopital twice: e**x/2 -> +inf |
| lim_(x->+inf) x/e**x (inf/inf) | L'Hopital: 1/e**x -> 0 |
| lim_(x->+inf) (2**x + 3**x)/(3**x - 2**x) (inf/inf) | divide by 3**x -> 1 |
| lim_(x->+inf) sqrt(x**2 + 1)/(2x + 1) (inf/inf) | divide by x -> 1/2 |
| lim_(x->+inf) (x + sin x)/(x - cos x) (inf/inf) | divide by x -> 1 (L'Hopital inapplicable: ratio of derivatives oscillates) |
| lim_(x->+inf) ln(x**2 + 1)/ln(x) (inf/inf) | ln(x**2(1 + x**(-2)))/ln x -> 2 |
| lim_(x->+inf) x**x/e**(x*ln x) (inf/inf) | identical -> 1 |
| lim_(n->inf) (1 + 2 + ... + n)/n**2 (inf/inf) | n(n + 1)/(2n**2) -> 1/2 |
| lim_(n->inf) (1**2 + 2**2 + ... + n**2)/n**3 (inf/inf) | n(n + 1)(2n + 1)/(6n**3) -> 1/3 |
| **0*inf** | |
| lim_(x->0+) x*ln(x) (0*inf) | ln(x)/(1/x) is -inf/inf: L'Hopital (1/x)/(-1/x**2) = -x -> 0 |
| lim_(x->+inf) x*sin(1/x) (inf*0) | sin(t)/t with t = 1/x -> 1 |
| lim_(x->pi/2-) (pi/2 - x)*tan(x) (0*inf) | = (pi/2 - x)*sin x/cos x -> 1 |
| lim_(x->0+) sqrt(x)*ln(x) (0*inf) | -> 0 |
| lim_(x->1) (1 - x)*tan(pi*x/2) (0*inf) | t = 1 - x: t*cot(pi*t/2) -> 2/pi |
| lim_(x->+inf) x*(e**(1/x) - 1) (inf*0) | (e**t - 1)/t with t = 1/x -> 1 |
| lim_(x->0+) x*e**(1/x) (0*inf) | e**(1/x)/(1/x) -> +inf (exponential beats power) |
| lim_(x->0) x*cot(x) (0*inf) | x/tan x -> 1 |
| **inf - inf** | |
| lim_(x->+inf) (sqrt(x**2 + x) - x) (inf - inf) | conjugate: x/(sqrt(x**2 + x) + x) -> 1/2 |
| lim_(x->0+) (1/x - 1/ln(1 + x)) (inf - inf) | common denominator: (ln(1 + x) - x)/(x ln(1 + x)) -> -1/2 |
| lim_(x->0) (1/sin x - 1/x) (inf - inf) | (x - sin x)/(x sin x) -> 0 |
| lim_(x->0) (1/x - 1/(e**x - 1)) (inf - inf) | (e**x - 1 - x)/(x(e**x - 1)) -> 1/2 |
| lim_(x->1) (1/ln x - 1/(x - 1)) (inf - inf) | (x - 1 - ln x)/((x - 1) ln x) -> 1/2 |
| lim_(x->+inf) (x - ln x) (inf - inf) | x(1 - ln(x)/x) -> +inf |
| lim_(x->+inf) (e**x - x**100) (inf - inf) | e**x(1 - x**100/e**x) -> +inf |
| lim_(x->+inf) (x - sqrt(x)) (inf - inf) | sqrt(x)(sqrt(x) - 1) -> +inf |
| lim_(x->+inf) (ln(x + 1) - ln(x)) (inf - inf) | ln(1 + 1/x) -> 0 |
| lim_(x->pi/2) (tan x - sec x) (inf - inf) | (sin x - 1)/cos x -> 0 |
| lim_(x->0) (cot x - 1/x) (inf - inf) | -> 0 |
| lim_(x->0) (1/x**2 - 1/sin(x)**2) (inf - inf) | (sin(x)**2 - x**2)/(x**2 sin(x)**2) -> -1/3 |
| lim_(x->+inf) (x*e**(1/x) - x - 1) (inf - inf) | x(e**(1/x) - 1) - 1 -> 0 |
| **1**inf** | |
| lim_(x->+inf) (1 + 1/x)**x (1**inf) | exp(x*ln(1 + 1/x)) -> e |
| lim_(x->0) (1 + x)**(1/x) (1**inf) | exp(ln(1 + x)/x) -> e |
| lim_(x->0) (cos x)**(1/x**2) (1**inf) | exp(ln(cos x)/x**2) -> e**(-1/2) |
| lim_(x->0) (sin x/x)**(1/x**2) (1**inf) | exp(ln(sin x/x)/x**2) -> e**(-1/6) |
| lim_(x->1) x**(1/(1 - x)) (1**inf) | exp(ln(x)/(1 - x)) -> e**(-1) |
| lim_(x->+inf) (1 + a/x)**x (1**inf) | e**a |
| lim_(x->0) ((a**x + b**x)/2)**(1/x) (1**inf) | exp(lim ln((a**x + b**x)/2)/x) = exp((ln a + ln b)/2) = sqrt(a*b) |
| lim_(x->0) (1 + x**2)**(1/x**2) (1**inf) | e |
| lim_(x->+inf) (1 + 1/x)**(x**2) (1**inf form) | exp(x**2 ln(1 + 1/x)) = exp(x - 1/2 + ...) -> +inf (not e: exponent*(f - 1) -> inf) |
| **0**0 and inf**0** | |
| lim_(x->0+) x**x (0**0) | exp(x ln x) -> e**0 = 1 |
| lim_(x->0+) x**(1/ln x) (0**0) | exp(1) = e |
| lim_(x->0+) (sin x)**x (0**0) | exp(x ln sin x) -> 1 |
| lim_(x->0+) (1/x)**(sin x) (inf**0) | exp(-sin x ln x) -> 1 |
| lim_(x->+inf) x**(1/x) (inf**0) | exp(ln x/x) -> 1 |
| lim_(x->+inf) (ln x)**(1/x) (inf**0) | exp(ln ln x/x) -> 1 |
| lim_(x->+inf) (x + 1)**(1/ln x) (inf**0) | exp(ln(x + 1)/ln x) -> e |
| lim_(x->0+) (cot x)**(sin x) (inf**0) | exp(sin x ln cot x) -> 1 |
| lim_(x->pi/2-) (tan x)**(cos x) (inf**0) | exp(cos x ln tan x) -> 1 |
| lim_(x->0+) (ln(1/x))**x (inf**0) | exp(x ln ln(1/x)) -> 1 |
| lim_(x->0+) x**(x**x) (0**1) | x**1 -> 0 (not indeterminate after x**x -> 1) |
| lim_(x->+inf) (e**x + x)**(1/x) (inf**0) | exp(ln(e**x + x)/x) -> e |
| lim_(x->+inf) (x**2 + 1)**(1/ln x) (inf**0) | e**2 |

==================== MULTIVARIABLE AND COMPLEX LIMITS ====================

Multivariable Limit Theory:

Multivariable Epsilon-Delta: lim_(x->a) f(x) = L (x, a in R**n) <=> forall eps>0 exists delta>0: 0 < \|x - a\| < delta => \|f(x) - L\| < eps (Euclidean norm; any norm on R**n gives the same notion)
Path Test: if two paths (or one path with different limits) to a give different limits of f, then lim_(x->a) f(x) DNE; agreeing path limits do not prove existence
Polar Coordinate Test (R**2): lim_((x,y)->(0,0)) f = L <=> sup over theta of \|f(r cos theta, r sin theta) - L\| -> 0 as r -> 0+ (uniformity in theta is essential)
Squeeze in Several Variables: \|f(x) - L\| <= g(\|x - a\|) with g(r) -> 0 as r -> 0+ => lim f = L
Iterated Limits: lim_(x->a) lim_(y->b) f(x, y) and the reverse order may both exist and differ, or exist while the double limit DNE
Moore-Osgood Theorem: if lim_((x,y)->(a,b)) f exists and the inner limits exist, then both iterated limits exist and equal the double limit; if lim_(y->b) f(x,y) exists uniformly in x and lim_(x->a) f(x,y) exists for each y, iterated and double limits agree
Directional Limits: the limit along the ray t -> 0+ in direction u is lim_(t->0+) f(a + t u); existence in every direction does not imply existence of the multivariable limit
Curve-Family Failure: f has limit L along every line through a but not along the parabola y = x**2 (f = x**2*y/(x**4 + y**2) at 0: every line gives 0, y = x**2 gives 1/2)
Frechet Differentiability via Limits: f is differentiable at a <=> lim_(h->0) \|f(a + h) - f(a) - Df(a) h\| / \|h\| = 0
Gateaux vs Frechet: Gateaux (directional) limit lim_(t->0) (f(a + t v) - f(a))/t for all v does not imply Frechet differentiability; linear in v + local boundedness near a for Lipschitz maps gives Frechet
Partial Derivatives as One-Variable Limits: df/dx at (a,b) = lim_(h->0) (f(a + h, b) - f(a, b))/h
Existence of Partials Without Continuity: f = x*y/(x**2 + y**2) (f(0,0) = 0) has both partials 0 at the origin but is discontinuous there
Continuity of Multivariable Functions: f continuous at a <=> lim_(x->a) f(x) = f(a); composition and sums, products, quotients (denominator != 0) preserve continuity
Limits Along Curves Parametrized: lim_(t->0) f(gamma(t)) for every continuous curve gamma through a with gamma(t) != a must equal L (Heine form)
Limits in Metric and Topological Spaces: lim_(x->a) f(x) = L <=> for each neighbourhood V of L exists a neighbourhood U of a with f(U \ {a}) in V; compactness of the codomain gives limit points but not limits
Squeeze with Homogeneous Functions: if f(x) = P(x)/Q(x) with P, Q homogeneous of degrees p, q then \|f\| <= C \|x\|**(p - q): limit 0 at the origin if p > q; no limit unless P/Q constant if p = q; infinity-type if p < q (when Q has no zero on the unit sphere)

Multivariable Limits Table:

| expression (and point) | limit (and conditions) |
|------------------------|------------------------|
| **Limits that exist** | |
| lim_((x,y)->(0,0)) x**2*y/(x**2 + y**2) | 0 (polar: r*cos(t)**2*sin(t)) |
| lim_((x,y)->(0,0)) x*y/sqrt(x**2 + y**2) | 0 (\|.\| <= r/2) |
| lim_((x,y)->(0,0)) x**3/(x**2 + y**2) | 0 (\|.\| <= r) |
| lim_((x,y)->(0,0)) (x**2 - y**2)/(x**2 + y**2) * x*y | 0 (\|.\| <= r**2/2) |
| lim_((x,y)->(0,0)) (x**2 + y**2) * sin(1/(x**2 + y**2)) | 0 (bounded times null) |
| lim_((x,y)->(0,0)) sin(x**2 + y**2)/(x**2 + y**2) | 1 |
| lim_((x,y)->(0,0)) (1 - cos(x**2 + y**2))/(x**2 + y**2)**2 | 1 / 2 |
| lim_((x,y)->(0,0)) (e**(x*y) - 1)/(x*y) | 1 (x*y != 0) |
| lim_((x,y)->(0,0)) sin(x*y)/y | 0 |
| lim_((x,y)->(0,0)) sin(x*y)/(x*y) | 1 (x*y != 0) |
| lim_((x,y)->(0,0)) (x**2*y**2)/(x**2 + y**2) | 0 |
| lim_((x,y)->(0,0)) (x**4 + y**4)/(x**2 + y**2) | 0 |
| lim_((x,y)->(0,0)) (x**2 + y**2)/(sqrt(x**2 + y**2 + 1) - 1) | 2 |
| lim_((x,y)->(0,0)) ln(1 + x**2 + y**2)/(x**2 + y**2) | 1 |
| lim_((x,y)->(0,0)) atan(x**2 + y**2)/(x**2 + y**2) | 1 |
| lim_((x,y)->(1,2)) (x**2 + y**2 - x*y) | 3 (continuous polynomial) |
| lim_((x,y,z)->(0,0,0)) x*y*z/(x**2 + y**2 + z**2) | 0 (spherical coordinates: \|.\| <= r) |
| lim_((x,y,z)->(0,0,0)) (x**2 + y**2 + z**2) * ln(x**2 + y**2 + z**2) | 0 |
| lim_((x,y)->(0,0)) (x**2 + y**2)**(x**2 + y**2) | 1 |
| lim_((x,y)->(0,0)) \|x\|**\|y\| | DNE (along y = 0 it is 1 for x != 0; along x = 0 it is 0 for y != 0) |
| **Limits that do not exist** | |
| lim_((x,y)->(0,0)) x*y/(x**2 + y**2) | DNE (value m/(1 + m**2) along y = m*x) |
| lim_((x,y)->(0,0)) (x**2 - y**2)/(x**2 + y**2) | DNE (value (1 - m**2)/(1 + m**2) along y = m*x) |
| lim_((x,y)->(0,0)) x/(x**2 + y**2) | DNE (along y = 0 it is 1/x, unbounded with sign change; along x = 0 it is 0) |
| lim_((x,y)->(0,0)) x**2/(x**2 + y**2) | DNE (1 along y = 0, 0 along x = 0) |
| lim_((x,y)->(0,0)) x*y**2/(x**2 + y**4) | DNE (0 along every line, 1/2 along x = y**2) |
| lim_((x,y)->(0,0)) x**2*y/(x**4 + y**2) | DNE (0 along every line, 1/2 along y = x**2) |
| lim_((x,y)->(0,0)) x**3*y/(x**6 + y**2) | DNE (0 along every line, 1/2 along y = x**3) |
| lim_((x,y)->(0,0)) (x + y)/(x - y) | DNE (value (1 + m)/(1 - m) along y = m*x) |
| lim_((x,y)->(0,0)) 1/(x**2 + y**2) | +inf (infinite limits are allowed in the extended sense) |
| lim_((x,y)->(0,0)) 1/(x*y) | DNE (+inf for x*y > 0 side, -inf for x*y < 0 side) |
| lim_((x,y)->(0,0)) sin(1/(x**2 + y**2)) | DNE (oscillates along any ray) |
| **Iterated limits** | |
| lim_(x->0) lim_(y->0) x*y/(x**2 + y**2) | 0 (inner limit 0 for x != 0) |
| lim_(y->0) lim_(x->0) (x**2 - y**2)/(x**2 + y**2) | -1 |
| lim_(x->0) lim_(y->0) (x**2 - y**2)/(x**2 + y**2) | +1 |
| lim_(x->0) lim_(y->0) x**2*y**2/(x**2*y**2 + (x - y)**2) | 0 (inner limit y -> 0 gives 0 for x != 0; reverse order also 0), yet the double limit DNE (value 1 along y = x) |
| lim_(m->inf) lim_(n->inf) m/(m + n) | 0 |
| lim_(n->inf) lim_(m->inf) m/(m + n) | 1 |
| lim_(m->inf) lim_(n->inf) cos(m! * pi * x)**(2n) | 1 if x rational, 0 if irrational (Dirichlet function as iterated limit; no continuity) |
| **Frechet and directional limits** | |
| lim_(h->0) \|\|f(a + h) - f(a) - Df(a) h\|\|/\|\|h\|\| | 0 (definition of the Frechet derivative) |
| lim_(t->0) (f(a + t v) - f(a))/t | D_v f(a) (directional derivative, Gateaux if linear in v) |
| lim_((x,y)->(0,0)) x**2*y/(x**4 + y**2) along y = m*x | 0 (every line gives 0; the double limit still DNE) |

Complex Limit Theory:

Complex Limit Definition: lim_(z->z_0) f(z) = L <=> forall eps>0 exists delta>0: 0 < \|z - z_0\| < delta => \|f(z) - L\| < eps (the limit must be independent of the direction of approach in the plane)
Complex Limit via Real and Imaginary Parts: lim f = L <=> lim Re f = Re L and lim Im f = Im L (as functions of two real variables)
Limit at Infinity (Riemann Sphere): lim_(z->inf) f(z) = L <=> forall eps exists R: \|z\| > R => \|f(z) - L\| < eps; equivalent to lim_(w->0) f(1/w) = L
Infinite Limit in C: lim_(z->z_0) f(z) = inf <=> \|f(z)\| -> +inf (there is a single complex infinity, not +inf and -inf)
Chordal Metric: d(z, w) = 2\|z - w\|/(sqrt(1 + \|z\|**2) sqrt(1 + \|w\|**2)), d(z, inf) = 2/sqrt(1 + \|z\|**2); convergence in d equals convergence on the Riemann sphere
Cauchy-Riemann Condition for Differentiability: f = u + i v is complex-differentiable at z_0 <=> u, v real-differentiable there and u_x = v_y, u_y = -v_x
Limit and Analyticity: f analytic on a punctured disc: the singularity at z_0 is removable (limit exists finite), a pole (limit inf), or essential (no limit in the extended plane)
Riemann Removable Singularity Theorem: f analytic on 0 < \|z - z_0\| < r and bounded near z_0 => lim_(z->z_0) f(z) exists finite and f extends analytically
Pole Characterization: f has a pole of order m at z_0 <=> lim_(z->z_0) (z - z_0)**m f(z) exists finite nonzero (and m is minimal)
Residue as Limit: Res(f, z_0) = lim_(z->z_0) (z - z_0) f(z) (simple pole); Res = (1/(m-1)!) lim d**(m-1)/dz**(m-1) [(z - z_0)**m f(z)] (pole of order m)
Casorati-Weierstrass Theorem: at an essential singularity z_0, for every w in C, r > 0, eps > 0 there is z with 0 < \|z - z_0\| < r and \|f(z) - w\| < eps (image of every punctured neighbourhood is dense)
Great Picard Theorem: at an essential singularity z_0, f takes every complex value, with at most one exception, infinitely often in every punctured neighbourhood of z_0
Little Picard Theorem: a non-constant entire function omits at most one complex value
Entire Function Limit at Infinity: an entire function with finite limit at infinity (lim_(z->inf) f(z) = L) is constant (Liouville); a polynomial of degree d >= 1 has lim_(z->inf) f(z) = inf
Meromorphic at Infinity: f has a removable singularity, pole, or essential singularity at inf according to g(w) = f(1/w) at w = 0; rational functions are exactly meromorphic functions on the Riemann sphere
Schwarz Lemma and Limits: f: D -> D analytic, f(0) = 0 => \|f(z)\| <= \|z\|, \|f'(0)\| <= 1; equality means rotation
Hurwitz Theorem: f_n analytic on a domain, f_n -> f locally uniformly, f not identically 0 => zeros of f are limits of zeros of f_n (counted with multiplicity in small discs)
Weierstrass Convergence Theorem: locally uniform limit of analytic functions is analytic, and f_n^(k) -> f^(k) locally uniformly
Montel's Theorem: a locally uniformly bounded family of analytic functions is normal (every sequence has a locally uniformly convergent subsequence)
Vitali-Porter Theorem: f_n locally bounded and f_n(z) converges on a set with a limit point in the domain => f_n converges locally uniformly
Radius of Convergence via Limits (Cauchy-Hadamard): 1/R = limsup_(n->inf) \|a_n\|**(1/n); if lim \|a_(n+1)/a_n\| exists then R = lim \|a_n/a_(n+1)\|
Abel's Theorem (Radial Limit): sum a_n converges with sum S and radius of convergence 1 => lim_(r->1-) sum a_n r**n = S (nontangential approach in a Stolz angle)
Abel Without Converse: lim_(r->1-) sum a_n r**n can exist while sum a_n diverges (sum (-1)**n r**n -> 1/2); converse holds under Tauber's condition n*a_n -> 0
Argument Principle Limit Form: (1/(2*pi*i)) integral over gamma f'/f dz = Z - P (zeros minus poles inside); Rouche's theorem compares f and f + g when \|g\| < \|f\| on the contour
Complex Exponential Limit: lim_(n->inf) (1 + z/n)**n = e**z for all complex z
Principal Branch Discontinuity: Log(z) = ln\|z\| + i Arg(z) has lim_(z->-x, Im z -> 0+-) Log(z) = ln(x) +- i*pi (x > 0): jump across the negative real axis
Stokes Phenomenon: the asymptotic expansion of an analytic function at infinity changes coefficient across Stokes rays; the limit along different directions can differ (e**(-z) as z -> inf in Re z > 0 vs Re z < 0)

Complex Limits Table:

| expression (and point) | limit (and conditions) |
|------------------------|------------------------|
| **Elementary complex limits** | |
| lim_(z->z_0) z | z_0 |
| lim_(z->0) z**2/z | 0 |
| lim_(z->0) conj(z)/z | DNE (e**(-2*i*theta) along the ray arg z = theta) |
| lim_(z->0) z/conj(z) | DNE (e**(2*i*theta)) |
| lim_(z->0) Re(z)/\|z\| | DNE (cos(theta) along each ray) |
| lim_(z->0) Re(z)**2/\|z\| | 0 |
| lim_(z->0) z * conj(z)/\|z\| | 0 |
| lim_(z->0) sin(z)/z | 1 |
| lim_(z->0) (e**z - 1)/z | 1 |
| lim_(z->0) (cos z - 1)/z**2 | -1 / 2 |
| lim_(z->0) log(1 + z)/z | 1 (principal branch) |
| lim_(z->0) (1 + z)**(1/z) | e (principal branch) |
| lim_(z->i) (z**2 + 1)/(z - i) | 2*i |
| lim_(z->1) (z**n - 1)/(z - 1) | n |
| lim_(z->z_0) (f(z) - f(z_0))/(z - z_0) | f'(z_0) (the complex derivative; independent of direction) |
| lim_(z->0) (e**(1/z)) | DNE (essential singularity: 0 along the negative real axis, +inf along the positive real axis, bounded along the imaginary axis) |
| lim_(z->0) sin(1/z) | DNE (essential singularity: unbounded along the imaginary axis) |
| lim_(z->0) z * sin(1/z) | DNE for complex z (along z = i*y it equals y*sinh(1/y) -> +inf; along the real axis it tends to 0) |
| lim_(z->0) z**2 * e**(1/z) | DNE (essential singularity) |
| lim_(z->0) z * e**(-1/z**2) | DNE (essential singularity: 0 along the real axis, +inf along z = i*y since -1/z**2 = 1/y**2) |
| lim_(z->inf) e**z | DNE (essential singularity at infinity) |
| lim_(z->inf) 1/z | 0 |
| lim_(z->inf) z/(z + 1) | 1 |
| lim_(z->inf) (a*z + b)/(c*z + d) | a/c (Mobius map, c != 0) |
| lim_(z->-d/c) (a*z + b)/(c*z + d) | inf (ad - bc != 0, pole of the Mobius map) |
| lim_(n->inf) (1 + z/n)**n | e**z |
| lim_(n->inf) (1 + i*x/n)**n | e**(i*x) = cos x + i*sin x (x real) |
| lim_(n->inf) z**n | 0 if \|z\| < 1; 1 if z = 1; DNE if \|z\| = 1, z != 1; inf if \|z\| > 1 |
| **Poles, residues, zeros** | |
| lim_(z->0) z * (1/z) | 1 (residue of 1/z) |
| lim_(z->0) z * cot(z) | 1 (cot z has residue 1 at 0) |
| lim_(z->k*pi) (z - k*pi) * cot(z) | 1 (k integer) |
| lim_(z->k*pi) (z - k*pi)/sin(z) | (-1)**k |
| lim_(z->0) z**2/sin(z)**2 | 1 |
| lim_(z->0) (1/z - cot z) | 0 |
| lim_(z->-n) (z + n) * Gamma(z) | (-1)**n / n! (n = 0, 1, 2, ...) |
| lim_(z->1) (z - 1) * zeta(z) | 1 (zeta has a simple pole at 1 with residue 1) |
| lim_(z->0) (z * e**z)/(e**z - 1) | 1 |
| lim_(z->2*pi*i*k) (z - 2*pi*i*k)/(e**z - 1) | 1 (k integer) |
| lim_(z->e**(i*theta)) (z**n - 1)/(z - e**(i*theta)) | n * e**(i*(n - 1)*theta) when e**(i*n*theta) = 1 |
| lim_(z->inf) z * (e**(1/z) - 1) | 1 |
| lim_(z->inf) z**2 * (e**(1/z) - 1 - 1/z) | 1 / 2 |
| lim_(z->0) (e**z - 1 - z)/z**2 | 1 / 2 |
| lim_(z->0) (sin z - z)/z**3 | -1 / 6 |
| lim_(z->0) (tan z - z)/z**3 | 1 / 3 |
| lim_(z->0) (cosh z - 1)/z**2 | 1 / 2 |
| lim_(z->0) (sqrt(1 + z) - 1)/z | 1 / 2 (principal branch) |
| lim_(z->pi*i) (e**z + 1)/(z - pi*i) | -1 |
| lim_(z->i) (z**2 + 1)/(z**4 - 1) | -1 / 2 (cancel z**2 + 1: 1/(z**2 - 1)) |
| **Series, radial, and branch limits** | |
| lim_(r->1-) sum_(n=0..inf) (-1)**n r**n | 1 / 2 (Abel sum of Grandi's series) |
| lim_(r->1-) sum_(n=1..inf) (-1)**(n-1) r**n / n | ln(2) |
| lim_(r->1-) sum_(n=0..inf) (-1)**n r**(2n+1)/(2n + 1) | pi / 4 |
| lim_(r->1-) (1 - r) * sum_(n=0..inf) a_n r**n | L if a_n -> L (Abel summability of convergent sequences) |
| lim_(z->1, z in unit disc) (1 - z) * sum_(n>=0) z**n | 1 |
| lim_(y->0+) Log(-x + i*y) | ln(x) + i*pi (x > 0) |
| lim_(y->0+) Log(-x - i*y) | ln(x) - i*pi (x > 0) |
| lim_(y->0+) sqrt(-x + i*y) | i*sqrt(x) (principal branch, x > 0) |
| lim_(y->0+) sqrt(-x - i*y) | -i*sqrt(x) (principal branch, x > 0) |
| lim_(y->0+) 1/(x + i*y) | P.V. 1/x - i*pi*delta(x) (distributional) |
| lim_(y->0+) Im(1/(x - i*y))/pi | delta(x) (Poisson kernel limit) |

==================== LIMITS OF INTEGRALS, SUMS, AND SERIES ====================

Interchange, Asymptotic, and Summability Theorems:

Dominated Convergence Theorem: f_n -> f a.e., \|f_n\| <= g, g in L**1 => integral \|f_n - f\| -> 0 and lim integral f_n = integral f
Monotone Convergence Theorem (Increasing): 0 <= f_n increasing, f_n -> f a.e. => lim integral f_n = integral f (value may be +inf)
Monotone Convergence (Decreasing, Finite Integral): f_n >= 0 decreasing to f a.e. with integral f_1 < inf => lim integral f_n = integral f
Fatou's Lemma (General Form): f_n >= 0 measurable => integral liminf f_n <= liminf integral f_n; strict inequality is possible (f_n = n * 1_[0, 1/n] -> 0 a.e., integral = 1)
Reverse Fatou Lemma: f_n <= g with g in L**1 => limsup integral f_n <= integral limsup f_n
Generalized Dominated Convergence: f_n -> f a.e., \|f_n\| <= g_n, g_n -> g a.e., integral g_n -> integral g < inf => integral f_n -> integral f
Vitali Convergence Theorem: f_n -> f a.e. on a finite measure space, (f_n) uniformly integrable <=> f_n -> f in L**1
Scheffe's Lemma: f_n >= 0, f_n -> f a.e., integral f_n -> integral f < inf => \|f_n - f\|_1 -> 0
Brezis-Lieb Lemma: f_n -> f a.e., sup \|f_n\|_p < inf (0 < p < inf) => lim (\|f_n\|_p**p - \|f_n - f\|_p**p) = \|f\|_p**p
Counterexample to Interchange (Escape to Infinity): f_n = 1_[n, n+1] -> 0 pointwise, integral f_n = 1 (no integrable dominating function)
Counterexample to Interchange (Concentration): f_n = n * 1_[0, 1/n] -> 0 a.e., integral = 1 for all n (not uniformly integrable)
Counterexample to Interchange (Riemann): f_n = n*x*(1 - x**2)**n on [0, 1] -> 0 pointwise, integral f_n = n/(2n + 2) -> 1/2
Uniform Convergence Interchange (Integrals): f_n -> f uniformly on [a, b] (Riemann integrable f_n) => lim integral(a..b) f_n = integral(a..b) f
Differentiation Interchange: f_n differentiable, f_n' -> g uniformly, f_n(x_0) converges => f_n -> f uniformly with f' = g
Interchange of Limit and Sum (Tannery's Theorem): \|a_k(n)\| <= M_k with sum M_k < inf and a_k(n) -> a_k as n -> inf => lim_(n) sum_k a_k(n) = sum_k a_k
Weierstrass M-Test and Limits: \|f_k(x)\| <= M_k, sum M_k < inf => sum f_k converges uniformly; limits of the summands (continuity) pass to the sum
Dini's Theorem: f_n continuous, monotone in n, converging pointwise to a continuous f on a compact set => the convergence is uniform
Arzela-Ascoli Theorem: an equicontinuous, uniformly bounded sequence of functions on a compact metric space has a uniformly convergent subsequence
Leibniz Integral Rule (Parameter Differentiation): d/dt integral(a(t)..b(t)) f(x,t) dx = f(b,t) b' - f(a,t) a' + integral(a..b) df/dt dx (f, df/dt continuous)
Continuity of Parametric Integrals: F(t) = integral f(x, t) dx is continuous at t_0 if f(x, .) is continuous at t_0 a.e. and \|f(x, t)\| <= g(x) in L**1
Riemann Sums as Limits: lim_(n->inf) (1/n) sum_(k=1..n) f(k/n) = integral(0..1) f(x) dx for f Riemann integrable on [0, 1]
General Riemann Sum Limit: lim_(\|P\|->0) sum f(t_i) (x_i - x_(i-1)) = integral(a..b) f for Riemann integrable f, all tags t_i
Darboux Sums: lower sum L(P) increases, upper sum U(P) decreases under refinement; f integrable <=> inf U - sup L = 0
Riemann-Lebesgue Lemma: f in L**1(R) => lim_(\|xi\|->inf) integral f(x) e**(-i*xi*x) dx = 0
Riemann-Lebesgue (Fourier Coefficients): f in L**1(T) => c_n(f) -> 0 as \|n\| -> inf
Laplace's Method (Interior Maximum): integral(a..b) e**(M*phi(x)) g(x) dx ~ g(x_0) * sqrt(2*pi/(M*\|phi''(x_0)\|)) * e**(M*phi(x_0)) as M -> inf (phi has unique non-degenerate maximum at x_0 in (a, b), g(x_0) != 0, g continuous)
Laplace's Method (Endpoint Maximum): integral(a..b) e**(M*phi(x)) g(x) dx ~ g(a) * e**(M*phi(a)) / (M*\|phi'(a)\|) if the maximum is at x = a with phi'(a) < 0
Laplace Method with Cubic or Higher Degeneracy: phi(x) = phi(x_0) - c*(x - x_0)**(2k) => integral ~ g(x_0) * 2*Gamma(1/(2k)) / (2k*(M*c)**(1/(2k))) * e**(M*phi(x_0))
Stationary Phase: integral g(x) e**(i*lambda*phi(x)) dx ~ g(x_0) * sqrt(2*pi/(lambda*\|phi''(x_0)\|)) * e**(i*lambda*phi(x_0) + i*(pi/4)*sign(phi''(x_0))) at a non-degenerate stationary point as lambda -> inf
Method of Steepest Descent: deform the contour through the saddle point z_0 of phi (phi'(z_0) = 0) along the path of steepest descent of Re phi
Watson's Lemma: integral(0..T) t**(alpha) f(t) e**(-x*t) dt with f(t) ~ sum_(n) a_n t**(n*beta) as t -> 0+ => asymptotic series sum_(n) a_n * Gamma(alpha + n*beta + 1) / x**(alpha + n*beta + 1) as x -> +inf (alpha > -1)
Abel's Theorem (Series): sum a_n converges => lim_(x->1-) sum a_n x**n = sum a_n (power series radius 1)
Tauber's Theorem: lim_(x->1-) sum a_n x**n = S and n*a_n -> 0 => sum a_n = S
Hardy-Littlewood Tauberian Theorem: a_n >= 0, sum a_n x**n ~ 1/(1 - x) as x -> 1- => sum_(k<=n) a_k ~ n
Karamata Tauberian Theorem: a_n >= 0, sum a_n e**(-s*n) ~ C * s**(-rho) as s -> 0+ => sum_(k<=n) a_k ~ C*n**rho/Gamma(rho + 1) (rho >= 0)
Wiener-Ikehara Theorem: a_n >= 0, F(s) = sum a_n/n**s converges for Re s > 1 and extends continuously to Re s >= 1 except for a simple pole at s = 1 with residue c => sum_(n<=x) a_n ~ c*x
Cesaro Summability: s_n = sum_(k<=n) a_k, sigma_n = (s_0 + ... + s_n)/(n+1) -> S => (C,1)-sum = S; convergent series are Cesaro summable to the same value (regularity)
Abel-Cesaro Hierarchy: convergent => Cesaro (C,1) summable => Abel summable, with the same value; none of the reverse implications holds in general
Borel Summability: sum a_n is Borel summable if lim_(x->inf) e**(-x) sum_(n) s_n x**n/n! exists (s_n = partial sums), and equals that limit
Euler Transform and Binomial Means: lim_(n->inf) 2**(-n) sum_(k=0..n) C(n,k) s_k = S for convergent s_n -> S (Euler (E,1) mean is regular)
Silverman-Toeplitz Theorem: the matrix summation method (t_(nk)) is regular (maps convergent sequences to convergent with same limit) <=> sum_k \|t_(nk)\| bounded, t_(nk) -> 0 for each k, sum_k t_(nk) -> 1
Euler-Maclaurin Limit Form: sum_(k=a..b) f(k) = integral(a..b) f + (f(a) + f(b))/2 + sum_(j=1..m) B_(2j)/(2j)! (f^(2j-1)(b) - f^(2j-1)(a)) + R_m (asymptotic limit relation as b -> inf)
Integral Comparison Constant: lim_(N->inf) (sum_(k=1..N) f(k) - integral(1..N) f) exists for f positive decreasing and gives e.g. gamma_E for f = 1/x
Convolution Approximation (Approximate Identity): phi_eps(x) = eps**(-n) phi(x/eps), phi >= 0, integral phi = 1 => phi_eps * f -> f in L**p (1 <= p < inf) and uniformly for f uniformly continuous bounded
Lebesgue Differentiation Theorem: f in L**1_loc(R**n) => lim_(r->0) (1/\|B_r(x)\|) integral over B_r(x) f = f(x) for a.e. x
Fundamental Theorem Limit Form: F(x) = integral(a..x) f, f continuous at x_0 => F'(x_0) = lim_(h->0) (1/h) integral(x_0..x_0+h) f = f(x_0)
Mollifier Limit: f_eps = rho_eps * f is smooth, f_eps -> f in L**p, uniformly on compacts if f is continuous
Law of Small Numbers (Poisson Limit of Binomial): n*p_n -> lambda => C(n,k) p_n**k (1 - p_n)**(n-k) -> e**(-lambda) lambda**k / k!
Mean Value Limit of Integrals: lim_(n->inf) integral(0..1) x**n f(x) dx = 0 for bounded f; lim_(n->inf) n * integral(0..1) x**n f(x) dx = f(1) for f continuous at 1
Dirac Approximation by x**n: (n + 1) * x**n on [0, 1] approximates delta at x = 1: lim_(n->inf) (n + 1) integral(0..1) x**n f(x) dx = f(1) for f continuous at 1
Integral Mean Limit: lim_(p->inf) (integral \|f\|**p dmu)**(1/p) = ess sup \|f\| (finite measure, f in L**inf); lim_(p->0+) ((1/mu(X)) integral \|f\|**p)**(1/p) = exp((1/mu(X)) integral ln\|f\|) (geometric mean)

Limits of Integrals and Sums Table:

| expression | limit (and conditions) |
|------------|------------------------|
| **Riemann sums and Cesaro-type sums** | |
| lim_(n->inf) (1/n) * sum_(k=1..n) k/n | 1 / 2 |
| lim_(n->inf) (1/n) * sum_(k=1..n) (k/n)**2 | 1 / 3 |
| lim_(n->inf) (1/n) * sum_(k=1..n) sqrt(k/n) | 2 / 3 |
| lim_(n->inf) (1/n) * sum_(k=1..n) e**(k/n) | e - 1 |
| lim_(n->inf) (1/n) * sum_(k=1..n) 1/(1 + k/n) | ln(2) |
| lim_(n->inf) (1/n) * sum_(k=1..n) sin(pi*k/n) | 2 / pi |
| lim_(n->inf) (1/n) * sum_(k=1..n) 1/(1 + (k/n)**2) | pi / 4 |
| lim_(n->inf) sum_(k=1..n) 1/sqrt(n**2 + k**2) | ln(1 + sqrt(2)) = asinh(1) |
| lim_(n->inf) sum_(k=1..n) n/(n**2 + k**2) | pi / 4 |
| lim_(n->inf) sum_(k=1..n) k/(n**2 + k**2) | ln(2) / 2 |
| lim_(n->inf) sum_(k=1..n) 1/(n + k) | ln(2) |
| lim_(n->inf) sum_(k=1..n) k**p / n**(p + 1) | 1 / (p + 1) (p > -1) |
| lim_(n->inf) (1/n) * sum_(k=1..n) ln(k/n) | -1 |
| lim_(n->inf) (n!)**(1/n) / n | 1 / e (via (1/n) * sum ln(k/n) -> -1) |
| lim_(n->inf) (1/n) * sum_(k=0..n-1) (k/n)**p | 1 / (p + 1) (p > -1) |
| lim_(n->inf) (1/n**2) * sum_(k=1..n) k * sin(k/n) | sin(1) - cos(1) |
| lim_(n->inf) (1/n) * sum_(k=1..n) f(a + k*(b - a)/n) * (b - a) | integral(a..b) f(x) dx (f Riemann integrable) |
| lim_(n->inf) (1/n) * sum_(k=1..n) cos(k*pi/n)**2 | 1 / 2 |
| lim_(n->inf) (1/n) * sum_(k=1..n) f(k*alpha mod 1) | integral(0..1) f (alpha irrational, f Riemann integrable: Weyl equidistribution) |
| lim_(N->inf) (1/N) sum_(n=1..N) a_n | L if a_n -> L (Cesaro) |
| lim_(n->inf) (a_1 * a_2 * ... * a_n)**(1/n) | L if a_n -> L > 0 (geometric Cesaro mean) |
| lim_(n->inf) n / (1/a_1 + ... + 1/a_n) | L if a_n -> L > 0 (harmonic Cesaro mean) |
| lim_(n->inf) (a_1 + ... + a_n)/n - (a_1 * ... * a_n)**(1/n) | 0 if a_n converges to a positive limit |
| **Integrals depending on a parameter (limits)** | |
| lim_(n->inf) integral(0..1) x**n dx | 0 |
| lim_(n->inf) n * integral(0..1) x**n dx | 1 |
| lim_(n->inf) integral(0..1) n * x**n * f(x) dx | f(1) (f continuous at 1) |
| lim_(n->inf) integral(0..1) x**n * sin(x) dx | 0 |
| lim_(n->inf) integral(0..pi/2) sin(x)**n dx | 0 |
| lim_(n->inf) sqrt(n) * integral(0..pi/2) sin(x)**n dx | sqrt(pi / 2) |
| lim_(n->inf) integral(0..inf) e**(-n*x) f(x) dx * n | f(0) (f continuous at 0, bounded by polynomial growth) |
| lim_(n->inf) n * integral(0..1) (1 - x)**n f(x) dx | f(0) (f continuous at 0) |
| lim_(n->inf) integral(0..1) (1 + x/n)**n dx | e - 1 |
| lim_(n->inf) integral(0..n) (1 - x/n)**n dx | 1 |
| lim_(n->inf) integral(0..n) (1 - x/n)**n x**(s-1) dx | Gamma(s) (Re s > 0) |
| lim_(n->inf) integral(0..1) n*x**(n-1) * f(x) dx | f(1) (f continuous at 1) |
| lim_(n->inf) integral(0..1) sin(n*x) dx | 0 |
| lim_(n->inf) integral(0..2*pi) f(x)*cos(n*x) dx | 0 (f in L**1) |
| lim_(n->inf) integral(0..1) \|sin(n*x)\| dx | 2 / pi (weak limit of \|sin(n x)\| is its mean 2/pi) |
| lim_(n->inf) integral(0..1) f(x) * \|sin(n*x)\| dx | (2/pi) * integral(0..1) f (f in L**1) |
| lim_(n->inf) integral(0..1) f(x) * sin(n*x)**2 dx | (1/2) * integral(0..1) f |
| lim_(n->inf) integral(0..1) f(x) * g(n*x) dx | (integral(0..1) g) * integral(0..1) f (g 1-periodic integrable, f in L**1) |
| lim_(n->inf) integral(0..1) n * x**n dx | 1 |
| lim_(n->inf) integral(0..inf) sin(x)/x * e**(-x/n) dx | pi / 2 |
| lim_(n->inf) integral(-inf..inf) e**(-x**2) * cos(n*x) dx | 0 (equals sqrt(pi) * e**(-n**2/4)) |
| lim_(n->inf) integral(-inf..inf) (1 + x**2/n)**(-(n+1)/2) dx | sqrt(2*pi) (Student-t kernel -> Gaussian kernel e**(-x**2/2)) |
| lim_(n->inf) integral(0..inf) x**n e**(-x) dx / (n! ) | 1 |
| lim_(t->0+) integral(0..inf) e**(-t*x) sin(x)/x dx | pi / 2 |
| lim_(t->0+) integral(0..inf) e**(-t*x**2) dx * sqrt(t) | sqrt(pi) / 2 |
| lim_(a->0+) integral(-inf..inf) a/(pi*(x**2 + a**2)) f(x) dx | f(0) (f bounded continuous at 0: Poisson kernel) |
| **Laplace's method asymptotics (M -> +inf)** | |
| integral(-inf..inf) e**(-M*x**2/2) dx | sqrt(2*pi/M) (exact) |
| integral(0..inf) e**(-M*x) g(x) dx | g(0)/M + g'(0)/M**2 + ... (Watson, g smooth at 0) |
| integral(0..1) x**M dx = 1/(M + 1) | ~ 1/M |
| integral(0..1) e**(-M*x**2) dx | ~ (1/2) * sqrt(pi/M) |
| integral(0..pi/2) e**(-M*sin(x)**2) dx | ~ (1/2) * sqrt(pi/M) |
| integral(0..pi) e**(M*cos(x)) dx | ~ e**M * sqrt(pi/(2*M)) |
| integral(0..2*pi) e**(M*cos(x)) dx = 2*pi*I_0(M) | ~ e**M * sqrt(2*pi/M) |
| integral(0..inf) x**M * e**(-x) dx = Gamma(M + 1) | ~ sqrt(2*pi*M) * (M/e)**M (Stirling via Laplace) |
| integral(0..1) (1 - x**2)**M dx | ~ sqrt(pi/(4*M)) |
| integral(-inf..inf) e**(-M*x**4) dx | 2*Gamma(5/4) * M**(-1/4) = Gamma(1/4) * M**(-1/4) / 2 (exact) |
| integral(0..inf) e**(-M*(x + 1/x)) dx/x = 2*K_0(2*M) | ~ sqrt(pi/M) * e**(-2*M) (equivalently K_0(2M) ~ sqrt(pi/(4*M)) e**(-2M)) |
| integral(0..inf) e**(-M*sinh(x)) dx | ~ 1/M |
| integral(0..1) t**(a - 1) * (1 - t)**(b - 1) * e**(-M*t) dt | ~ Gamma(a) / M**a (a > 0) |
| integral(-inf..inf) e**(i*M*x**2) dx | sqrt(pi/M) * e**(i*pi/4) (Fresnel, exact) |
| integral(-inf..inf) e**(i*M*(x**3/3 - x)) dx | 2*pi * M**(-1/3) * Ai(-M**(2/3)) (exact scaling identity; decays like M**(-1/2) with oscillation) |

==================== DISTRIBUTIONAL LIMITS AND NASCENT DELTA FAMILIES ====================

Distributional Convergence Rules:

Weak-* Convergence of Distributions: T_n -> T in D'(R**d) <=> T_n(phi) -> T(phi) for every test function phi in C_c**inf
Nascent Delta Criterion: phi_eps >= 0, integral phi_eps = 1, mass outside every fixed ball -> 0 as eps -> 0+ => phi_eps -> delta in D' and phi_eps * f -> f for f bounded continuous
Approximate Identity Theorem: phi_eps = eps**(-d) phi(x/eps), phi in L**1, integral phi = 1 => phi_eps * f -> f in L**p (1 <= p < inf) and locally uniformly for continuous f
Scaling of Delta: delta(a*x) = delta(x)/\|a\| (a != 0); delta(g(x)) = sum over simple zeros x_i of delta(x - x_i)/\|g'(x_i)\|
Derivative of Heaviside: H'(x) = delta(x) in D'; derivative of sign(x) is 2*delta(x); derivative of \|x\| is sign(x)
Sokhotski-Plemelj Formula (Distributions): lim_(eps->0+) 1/(x +- i*eps) = P.V. 1/x -+ i*pi*delta(x) in D'(R)
Sokhotski-Plemelj for Contour Integrals: lim_(z->t+-) (1/(2*pi*i)) integral_C f(s)/(s - z) ds = +-(1/2) f(t) + (1/(2*pi*i)) P.V. integral_C f(s)/(s - t) ds (f Holder continuous)
Principal Value Distribution: P.V.(1/x)(phi) = lim_(eps->0+) integral over \|x\| > eps of phi(x)/x dx = integral(0..inf) (phi(x) - phi(-x))/x dx
Finite Part (Hadamard): F.P.(1/x**2)(phi) = lim_(eps->0+) (integral over \|x\| > eps phi(x)/x**2 dx - 2*phi(0)/eps); equals -(P.V. 1/x)' in D'
Fourier Transform Limits of Delta: F[delta] = 1; F[1] = 2*pi*delta; F[e**(i*a*x)] = 2*pi*delta(xi - a) (convention integral f e**(-i*xi*x) dx)
Poisson Summation Distribution: sum_(n in Z) delta(x - n) = sum_(k in Z) e**(2*pi*i*k*x) in D'(R) (Dirac comb is self-dual under the Fourier transform)
Fourier Series Converges in D': for f in L**1(T) the partial sums S_N f -> f in D'(T) and Fejer means sigma_N f -> f in L**1
Oscillatory Limits in D': e**(i*n*x) -> 0 in D' as n -> inf (Riemann-Lebesgue); sin(n*x)/x -> pi*delta(x)
Weak Limits of Oscillating Functions: sin(n*x)**2 -> 1/2, cos(n*x) -> 0, \|sin(n*x)\| -> 2/pi in the weak-* sense; a weak limit of a nonlinear function is not the function of the weak limit
Compensated Compactness Limit: weak limits commute with products only under extra structure (div-curl lemma): u_n -> u, v_n -> v weakly with div u_n, curl v_n compact in H**(-1) => u_n . v_n -> u . v in D'
Heat Kernel Limit: G_t(x) = (4*pi*t)**(-d/2) e**(-\|x\|**2/(4t)) -> delta in D' as t -> 0+; u = G_t * f solves u_t = Laplacian u, u(t) -> f
Poisson Kernel Limit: P_y(x) = y/(pi*(x**2 + y**2)) -> delta in D'(R) as y -> 0+; harmonic extension u(x, y) = P_y * f -> f as y -> 0+
Schrodinger / Free Evolution Limit: e**(i*t*Laplacian) f -> f as t -> 0 in L**2; its kernel is not an approximate identity (oscillatory, not positive)
Gaussian Limit of Large Variance: N(0, sigma**2) density -> 0 locally uniformly as sigma -> inf (not a delta); as sigma -> 0 it -> delta
Distributional Limit of Power Functions: x_+**s/Gamma(s + 1) -> delta(x) as s -> -1 (analytic continuation in s of the homogeneous distribution)
Regularization of Powers: x_+**a has poles at a = -1, -2, ... with residue delta^(k-1)(x)/(k-1)! at a = -k
Weak Convergence of Measures: mu_n -> mu weakly <=> integral f dmu_n -> integral f dmu for all bounded continuous f (vague: f in C_c; narrow = weak for probability measures)
Prokhorov's Theorem: a family of probability measures on a Polish space is relatively weakly compact <=> it is tight
Schwartz Kernel and Limits: a sequence of continuous linear maps T_n: D -> D' converging pointwise has a continuous limit (Banach-Steinhaus for barrelled spaces)

Nascent Delta Families Table:

| family phi_eps(x) | limit as eps -> 0+ (or parameter limit) |
|-------------------|-----------------------------------------|
| **Standard nascent deltas on R** | |
| (1/pi) * eps / (x**2 + eps**2) | delta(x) (Poisson / Cauchy kernel) |
| (1/sqrt(4*pi*eps)) * e**(-x**2/(4*eps)) | delta(x) (heat kernel, variance 2*eps) |
| (1/(eps*sqrt(2*pi))) * e**(-x**2/(2*eps**2)) | delta(x) (Gaussian, standard deviation eps) |
| (1/(2*eps)) * 1_(\|x\| < eps) | delta(x) (box kernel) |
| (1/eps) * max(0, 1 - \|x\|/eps) | delta(x) (triangle / hat kernel) |
| (1/(2*eps)) * e**(-\|x\|/eps) | delta(x) (Laplace kernel) |
| sin(x/eps)/(pi*x) | delta(x) (Dirichlet / sinc kernel, not positive) |
| (1/(2*pi*eps)) * (sin(x/(2*eps))/(x/(2*eps)))**2 | delta(x) (Fejer-type kernel on R, mass 1) |
| (1/(4*eps)) * sech(x/(2*eps))**2 | delta(x) (logistic kernel, integral 1) |
| 1/(eps*(e**(x/eps) + 2 + e**(-x/eps))) | delta(x) (same as logistic) |
| eps**(-1) * phi(x/eps), phi >= 0, integral phi = 1 | delta(x) (any rescaled bump) |
| (n/sqrt(pi)) * e**(-n**2*x**2) (n -> inf) | delta(x) |
| (n/2) * e**(-n*\|x\|) | delta(x) (n -> inf) |
| n / (pi * (1 + n**2*x**2)) | delta(x) (n -> inf) |
| (1 - cos(n*x))/(pi*n*x**2) | delta(x) (n -> inf, Fejer on R) |
| (n + 1) * x**n 1_[0,1] | delta(x - 1) (n -> inf) |
| n * 1_[0, 1/n](x) | delta(x) in D'(R) (one-sided box, mass 1) |
| **Nascent deltas on the circle and half-line** | |
| P_r(theta) = (1 - r**2)/(1 - 2*r*cos(theta) + r**2) / (2*pi) | delta_periodic(theta) as r -> 1- (Poisson kernel of the disc) |
| F_N(theta) = (1/N) * (sin(N*theta/2)/sin(theta/2))**2 / (2*pi) | delta_periodic(theta) as N -> inf (Fejer kernel, positive) |
| D_N(theta) = sin((N + 1/2)*theta)/(2*pi*sin(theta/2)) | delta_periodic(theta) in D' as N -> inf (Dirichlet kernel, not an approximate identity in L**1) |
| sum_(n in Z) e**(-n**2*t) * e**(i*n*x) / (2*pi) | delta_periodic(x) as t -> 0+ (periodic heat kernel) |
| **Nascent derivatives and powers** | |
| d/dx of (1/pi)*eps/(x**2 + eps**2) | delta'(x) as eps -> 0+ (derivative of a nascent delta) |
| x/(x**2 + eps**2) | P.V. 1/x as eps -> 0+ |
| Re 1/(x + i*eps) | P.V. 1/x as eps -> 0+ |
| Im 1/(x - i*eps) / pi | delta(x) as eps -> 0+ |
| (1/(2*pi*i)) * (1/(x - i*eps) - 1/(x + i*eps)) | delta(x) as eps -> 0+ |
| (eps/2) * \|x\|**(eps - 1) * 1_(\|x\| < 1) | delta(x) as eps -> 0+ (mass exactly 1 on (-1, 1)) |
| (x**2 + eps**2)**(-1) * eps/pi | delta(x) (same as Poisson) |
| x_+**s / Gamma(s + 1) | delta(x) as s -> -1 |
| ln(x**2 + eps**2) | ln\|x\|**2 in D' as eps -> 0+ (locally integrable limit) |

==================== TOPOLOGICAL, ORDER-THEORETIC, AND CATEGORICAL LIMITS ====================

Topological and Categorical Limit Rules:

Limsup and Liminf of Real Sequences: limsup a_n = inf_N sup_(n>=N) a_n = lim_N sup_(n>=N) a_n; liminf a_n = sup_N inf_(n>=N) a_n; both exist in [-inf, +inf]
Limsup/Liminf Characterisation of Convergence: lim a_n exists in [-inf, +inf] <=> limsup a_n = liminf a_n; limsup is the largest and liminf the smallest subsequential limit
Limsup Arithmetic: limsup (a_n + b_n) <= limsup a_n + limsup b_n; liminf (a_n + b_n) >= liminf a_n + liminf b_n; limsup (-a_n) = -liminf a_n (whenever sums are defined)
Limsup of Products: a_n, b_n >= 0 => limsup (a_n * b_n) <= (limsup a_n)(limsup b_n) (not both 0 and inf); equality if one sequence converges to a positive limit
Limsup Ratio-Root Inequality: liminf \|a_(n+1)/a_n\| <= liminf \|a_n\|**(1/n) <= limsup \|a_n\|**(1/n) <= limsup \|a_(n+1)/a_n\|
Limsup and Liminf of Functions: limsup_(x->a) f(x) = lim_(r->0+) sup_(0<\|x-a\|<r) f(x); f has a limit at a <=> limsup = liminf
Upper and Lower Semicontinuity: f is upper semicontinuous at a <=> limsup_(x->a) f(x) <= f(a); lower semicontinuous <=> liminf >= f(a); continuous <=> both
Set-Theoretic Limsup and Liminf: limsup A_n = intersection_N union_(n>=N) A_n (infinitely often); liminf A_n = union_N intersection_(n>=N) A_n (eventually always); liminf A_n subset limsup A_n
Set Limits and Indicators: 1_(limsup A_n) = limsup 1_(A_n), 1_(liminf A_n) = liminf 1_(A_n); lim A_n exists iff 1_(A_n) converges pointwise
Continuity of Measure: A_n increasing => mu(union A_n) = lim mu(A_n); A_n decreasing with mu(A_1) < inf => mu(intersection A_n) = lim mu(A_n)
Fatou for Sets: mu(liminf A_n) <= liminf mu(A_n); mu(limsup A_n) >= limsup mu(A_n) if mu(union A_n) < inf
Borel-Cantelli Lemma 1: sum P(A_n) < inf => P(limsup A_n) = 0
Borel-Cantelli Lemma 2: A_n independent and sum P(A_n) = inf => P(limsup A_n) = 1
Kolmogorov Zero-One Law: tail events of independent random variables have probability 0 or 1
Net and Filter Convergence: x_alpha -> x in a topological space <=> every neighbourhood of x contains the net eventually; filter F -> x <=> F contains the neighbourhood filter of x
Compactness via Limits: a space is compact <=> every net has a convergent subnet <=> every ultrafilter converges; in metric spaces <=> every sequence has a convergent subsequence
Cluster Points: x is a cluster point of a sequence if every neighbourhood of x contains infinitely many terms; limit points of subsequences = cluster points in first countable spaces
Hausdorff Characterisation: X is Hausdorff <=> every net (filter) converges to at most one point
Closure via Limits: x in closure(A) <=> there is a net in A converging to x (a sequence suffices in first countable spaces)
Product Topology Convergence: a net in prod X_i converges <=> every coordinate net converges (convergence in the product topology is coordinatewise)
Pointwise Convergence Topology: f_n -> f in R**X pointwise <=> convergence in the product topology; not metrizable for uncountable X
Uniform Convergence Metric: d(f, g) = sup \|f - g\|; the uniform limit of continuous functions is continuous
Compact-Open Topology: f_n -> f in C(X, Y) (X locally compact Hausdorff) <=> uniform convergence on compacta
Order Topology Limits (Complete Lattice): in a complete lattice limsup x_n = inf_N sup_(n>=N) x_n, liminf = sup_N inf_(n>=N) x_n; monotone sequences converge to sup (inf)
Categorical Limit Definition: lim F for F: J -> C is an object L with a cone (L -> F(j))_j universal among cones; unique up to unique isomorphism
Categorical Colimit Definition: colim F is an object with a cocone (F(j) -> C)_j universal among cocones
Product as Limit: the limit of a discrete diagram is the product prod_i X_i with its projections; the colimit is the coproduct (disjoint union / direct sum)
Terminal and Initial Objects: terminal object = limit of the empty diagram; initial object = colimit of the empty diagram
Equalizer as Limit: lim of the parallel pair f, g: X -> Y is {x : f(x) = g(x)}; coequalizer = Y / (f(x) ~ g(x))
Pullback as Limit: X x_Z Y = {(x, y) : f(x) = g(y)} is the limit of X -> Z <- Y; in Set, Top, Grp, Ring, Mod
Pushout as Colimit: X +_Z Y is the colimit of X <- Z -> Y; amalgamated sum in Grp (free product with amalgamation), gluing in Top
Inverse (Projective) Limit: lim_<- A_i = {(a_i) in prod A_i : phi_ij(a_i) = a_j for i >= j} for an inverse system over a directed set
Direct (Inductive) Limit: lim_-> A_i = (disjoint union A_i)/~ for a directed system; a_i ~ a_j <=> phi_(i k)(a_i) = phi_(j k)(a_j) for some k
Completeness Theorem for Categories: a category has all small limits <=> it has all products and equalizers; Set, Top, Grp, Ring, Mod_R, CRing, Cat have all small limits and colimits
Limits Commute with Limits: right adjoints preserve limits (RAPL); left adjoints preserve colimits; Hom(X, -) preserves limits
Filtered Colimits Commute with Finite Limits: in Set (and in module categories) filtered colimits are exact: lim_-> commutes with finite limits
Adjoint Functor Theorem (Freyd): a functor between complete categories (small hom-sets, solution set condition) has a left adjoint <=> it preserves all small limits
Cofinality: a cofinal functor between directed sets does not change the colimit/limit; lim_-> over a directed set with a cofinal sequence is a sequential colimit
Mittag-Leffler Condition: a countable inverse system of abelian groups satisfying Mittag-Leffler has lim^1 = 0; surjective transition maps imply Mittag-Leffler
Profinite Group Limit: Z_hat = lim_<- Z/nZ; Z_p = lim_<- Z/p**n Z; Galois group of an infinite extension = lim_<- Gal(L_i/K) over finite subextensions
p-adic Integers as Limits: Z_p = lim_<- Z/p**n; a sequence a_n in Z_p converges iff v_p(a_(n+1) - a_n) -> inf
Cantor Space as Limit: {0,1}**N = lim_<- {0,1}**n; compact totally disconnected metrizable
Stone-Cech Compactification: beta X = the Hausdorff compactification characterized by the universal property for maps into compact Hausdorff spaces; points = ultrafilters on a discrete X
Ultrafilter Limit (Ultralimit): lim_(n->U) x_n = x if {n : d(x_n, x) < eps} in U for every eps > 0; every sequence in a compact Hausdorff space has an ultralimit
Ultraproduct Limit (Los): prod X_n / U is the ultraproduct; a first-order sentence holds in the ultraproduct <=> it holds in U-almost all factors
Ultralimit of Metric Spaces: lim_U (X_n, d_n, p_n) = {(x_n) with d_n(x_n, p_n) bounded}/~ with d = lim_U d_n; asymptotic cones are ultralimits of rescalings (X, d/n, p)
Gromov-Hausdorff Distance: d_GH(X, Y) = inf over metric embeddings into Z of d_H(X, Y) in Z; X_n -> X in d_GH defines convergence of compact metric spaces; the space of compact metric spaces mod isometry is complete
Gromov Precompactness Theorem: a family of compact metric spaces is d_GH-precompact <=> uniformly bounded diameter and uniformly totally bounded (covering numbers N(eps) <= N_0(eps))
Hausdorff Metric Convergence: A_n -> A in the Hausdorff metric on compact subsets <=> limsup A_n = liminf A_n = A (Kuratowski convergence for compact sets in a compact space)
Kuratowski Convergence of Sets: A_n -> A in the Kuratowski sense <=> limsup A_n = liminf A_n = A, with limsup = {x : every neighbourhood meets A_n infinitely often}, liminf = {x : every neighbourhood meets A_n eventually}
Mosco and Gamma Convergence: F_n Gamma-converges to F if (liminf inequality) x_n -> x => F(x) <= liminf F_n(x_n) and (recovery sequence) exists x_n -> x with limsup F_n(x_n) <= F(x); minimizers converge to minimizers under equicoercivity
Fundamental Theorem of Gamma-Convergence: F_n Gamma-> F and equicoercive => min F_n -> min F and cluster points of minimizers of F_n are minimizers of F
Weak Topology Limits: x_n -> x weakly in a Banach space <=> f(x_n) -> f(x) for all f in the dual; weak limits are norm-lsc: \|x\| <= liminf \|x_n\|
Banach-Alaoglu: the closed unit ball of the dual is weak-* compact; in a separable space it is sequentially weak-* compact
Radon-Riesz Property: in L**p (1 < p < inf) f_n -> f weakly and \|f_n\|_p -> \|f\|_p => f_n -> f in norm
Direct Limit of Groups: lim_-> Z/p**n Z (via multiplication by p) = Z(p**inf) = Z[1/p]/Z, the Prufer group
Colimit of Spaces: S**inf = colim S**n is contractible; CP**inf = colim CP**n = BU(1) = K(Z, 2)
Homotopy Limits and Colimits: hocolim and holim are derived functors of colim and lim for diagrams of spaces; telescopes realize sequential hocolims
Inverse Limits of Compact Spaces: an inverse limit of non-empty compact Hausdorff spaces is non-empty and compact Hausdorff
Cantor Intersection Theorem: nested non-empty compact sets have non-empty intersection
Baire Category Limit: a pointwise limit of continuous functions on a complete metric space is continuous on a dense G_delta (Baire class 1 functions)
Egorov's Theorem: f_n -> f a.e. on a finite measure space => for every eps > 0 there is a set of measure < eps outside which f_n -> f uniformly
Lusin's Theorem: a measurable function on a finite measure space equals a continuous function off a set of measure < eps

Topological and Categorical Limits Table:

| object / construction | description of the limit |
|-----------------------|---------------------------|
| **Sequences and sets** | |
| limsup of a_n = (-1)**n*(1 + 1/n) | 1 (liminf = -1) |
| limsup of a_n = sin(n) | 1 (liminf = -1: n mod 2*pi dense) |
| limsup of a_n = n*(-1)**n | +inf (liminf = -inf) |
| limsup / liminf of a_n = (1 + (-1)**n)*n | limsup = +inf, liminf = 0 |
| limsup of A_n = (0, 1/n) subset R | empty set (each x > 0 leaves eventually); liminf also empty |
| limsup / liminf of A_n = [0, 1] (n even), [1, 2] (n odd) | limsup A_n = [0, 2], liminf A_n = {1} |
| lim of A_n = (-1/n, 1) | [0, 1) (the sets decrease in n; intersection) |
| limsup of A_n = {x in R**d : \|x\| = 1 + (-1)**n/n} | liminf = limsup = unit sphere |
| lim of the sets [0, 1 + 1/n] | [0, 1] (decreasing: intersection) |
| lim of the sets [0, 1 - 1/n] | [0, 1) (increasing: union) |
| lim of the sets (n, inf) | empty set (decreasing intersection) |
| **Inverse and direct limits** | |
| lim_<- Z/p**n Z (maps reduction mod p**n) | Z_p (p-adic integers) |
| lim_<- Z/nZ (n ordered by divisibility) | Z_hat (profinite completion of Z) |
| lim_<- (R**n with projections R**(n+1) -> R**n) | R**N (product topology; sequences) |
| lim_<- (A/I**n A) | I-adic completion of A |
| lim_-> (Z --p--> Z --p--> Z ...) | Z[1/p] |
| lim_-> (Z/p --p--> Z/p**2 --p--> Z/p**3 ...) | Z(p**inf) = Z[1/p]/Z (Prufer group) |
| lim_-> (S**n subset S**(n+1)) | S**inf (contractible CW complex) |
| lim_-> (GL_n(R) subset GL_(n+1)(R)) | GL(R) (stable general linear group) |
| lim_-> (Q-vector spaces V_n subset V_(n+1)) | the union, an infinite-dimensional space |
| lim_-> (K_n finite extensions, K_n subset K_(n+1)) | the union field (algebraic closure when exhausting all finite extensions) |
| **Products, pullbacks, and general limits** | |
| limit of a discrete diagram {X_i} | product prod X_i with projections |
| colimit of a discrete diagram {X_i} | coproduct: disjoint union (Set, Top), direct sum (Ab, Mod), free product (Grp), tensor product (CRing) |
| limit of the empty diagram | terminal object (point in Set/Top; trivial group; zero object in Ab) |
| colimit of the empty diagram | initial object (empty set; trivial group in Grp) |
| limit of X -> Z <- Y (pullback) | X x_Z Y = {(x, y) : f(x) = g(y)} |
| colimit of X <- Z -> Y (pushout) | X +_Z Y: Set quotient of X + Y by f(z) ~ g(z); amalgamated free product in Grp |
| equalizer of f, g: X -> Y | {x in X : f(x) = g(x)} (kernel when Y is a group and g = 0) |
| coequalizer of f, g: X -> Y | Y / ~ generated by f(x) ~ g(x) (cokernel when g = 0) |
| kernel as a limit | pullback of f: X -> Y along 0: 1 -> Y |
| intersection of subobjects | pullback A x_X B |
| preimage f**(-1)(B) | pullback of B -> Y along f: X -> Y |
| fibre product of schemes X x_S Y | pullback in the category of S-schemes |
| **Ultralimits and metric limits** | |
| ultralimit of (-1)**n along a non-principal ultrafilter U | +1 or -1 depending on whether the even integers belong to U |
| ultralimit of bounded real sequence along U | exists and is a cluster point of the sequence |
| Gromov-Hausdorff limit of the circles S**1_(1/n) of length 1/n | a point |
| Gromov-Hausdorff limit of the tori T**2 with sides (1, 1/n) | the circle of length 1 |
| Gromov-Hausdorff limit of the grids (1/n)*Z**d cap [0, 1]**d | the cube [0, 1]**d (with the metric induced by the norm used on Z**d) |
| Gromov-Hausdorff limit of (Z, d/n) | R (asymptotic cone of Z) |
| asymptotic cone of Z**d (word metric from the standard generators) | (R**d, l**1 norm) |
| asymptotic cone of a hyperbolic group | a real tree |

==================== PROBABILISTIC AND STATISTICAL LIMITS ====================

Convergence Modes and Limit Theorems:

Almost Sure Convergence: X_n -> X a.s. <=> P(lim X_n = X) = 1 <=> for every eps > 0, P(sup_(m>=n) \|X_m - X\| > eps) -> 0
Convergence in Probability: X_n ->_P X <=> for every eps > 0, P(\|X_n - X\| > eps) -> 0
Convergence in L**p: X_n ->_(L**p) X <=> E\|X_n - X\|**p -> 0 (p >= 1 gives a norm; L**p convergence implies convergence in probability)
Convergence in Distribution: X_n ->_d X <=> F_n(x) -> F(x) at every continuity point x of F <=> E f(X_n) -> E f(X) for every bounded continuous f
Implication Chain: a.s. convergence => convergence in probability => convergence in distribution; L**p convergence => convergence in probability; L**q => L**p for q > p (finite measure)
Convergence in Distribution to a Constant: X_n ->_d c <=> X_n ->_P c (the only case where the weakest mode implies the stronger one)
Partial Converse (Subsequence): X_n ->_P X => some subsequence X_(n_k) -> X a.s.
Uniform Integrability and Vitali: X_n ->_P X and (X_n) uniformly integrable <=> X_n -> X in L**1; implies E X_n -> E X
Dominated Convergence (Probabilistic): X_n -> X a.s. and \|X_n\| <= Y with E Y < inf => E X_n -> E X
Counterexample a.s. versus L**1: X_n = n * 1_(U < 1/n) (U uniform on (0,1)) -> 0 pointwise (every outcome U > 0) hence a.s. and in probability, but E X_n = 1 for all n
Counterexample in Probability versus a.s.: typewriter sequence 1_(I_n), I_n sliding dyadic intervals of length 2**(-k), P(I_n) -> 0 gives convergence in probability and in L**p, but X_n(w) = 1 infinitely often for every w
Counterexample Distribution versus Probability: X_n = (-1)**n * X for symmetric X has the same law as X, so converges in distribution but not in probability unless X = 0 a.s.
Portmanteau Theorem: X_n ->_d X <=> E f(X_n) -> E f(X) for f bounded Lipschitz <=> limsup P(X_n in F) <= P(X in F) for closed F <=> liminf P(X_n in G) >= P(X in G) for open G <=> P(X_n in A) -> P(X in A) for P(X in boundary A) = 0
Levy Continuity Theorem: X_n ->_d X <=> phi_n(t) -> phi(t) for all t, where phi is a characteristic function; if phi_n(t) -> g(t) pointwise and g is continuous at 0 then g is a characteristic function and X_n ->_d
Continuous Mapping Theorem: X_n ->_d X and g continuous on a set of P_X-probability 1 => g(X_n) ->_d g(X); same for ->_P and ->_(a.s.)
Slutsky's Theorem: X_n ->_d X and Y_n ->_P c (constant) => X_n + Y_n ->_d X + c, X_n * Y_n ->_d c*X, X_n/Y_n ->_d X/c (c != 0)
Skorokhod Representation Theorem: X_n ->_d X on a Polish space => there exist Y_n =_d X_n, Y =_d X on a common probability space with Y_n -> Y a.s.
Prokhorov Theorem: tightness <=> relative sequential compactness in weak convergence (Polish spaces); Helly selection: every sequence of distribution functions has a vaguely convergent subsequence
Scheffe Theorem (Densities): f_n -> f a.e. (densities) => \|f_n - f\|_1 -> 0, hence total variation convergence and convergence in distribution
Weak Law of Large Numbers (Khinchin): X_i iid with E\|X_1\| < inf => (1/n) sum_(i=1..n) X_i ->_P E X_1
Strong Law of Large Numbers (Kolmogorov): X_i iid, E\|X_1\| < inf <=> (1/n) sum X_i -> E X_1 a.s.; if E\|X_1\| = inf the averages diverge a.s. (limsup \|S_n\|/n = inf)
SLLN Under Finite Variance: X_i independent with sum Var(X_i)/i**2 < inf => (1/n) sum (X_i - E X_i) -> 0 a.s. (Kolmogorov)
Chebyshev Weak Law: X_i uncorrelated with Var(X_i) <= C => (1/n) sum (X_i - E X_i) -> 0 in L**2 and in probability at rate O(n**(-1/2))
Etemadi SLLN: pairwise independent identically distributed X_i with E\|X_1\| < inf => SLLN
Glivenko-Cantelli Theorem: F_n(x) = (1/n) sum 1_(X_i <= x) empirical cdf of iid sample => sup_x \|F_n(x) - F(x)\| -> 0 a.s.
Dvoretzky-Kiefer-Wolfowitz Inequality: P(sup_x \|F_n(x) - F(x)\| > eps) <= 2*e**(-2*n*eps**2) for all n, eps > 0
Donsker Theorem: sqrt(n)*(F_n - F) converges weakly in D[-inf, inf] to F(.) composed with a Brownian bridge B(F(x))
Central Limit Theorem (Lindeberg-Levy): X_i iid, mean mu, variance sigma**2 in (0, inf) => sqrt(n)*(X_bar_n - mu)/sigma ->_d N(0, 1)
Lindeberg-Feller CLT: independent X_ni with sum Var = s_n**2, Lindeberg condition (1/s_n**2) sum E[(X_i - mu_i)**2 1_(\|X_i - mu_i\| > eps*s_n)] -> 0 => (S_n - E S_n)/s_n ->_d N(0, 1); conversely Lindeberg is necessary when max Var/s_n**2 -> 0
Lyapunov CLT: sum E\|X_i - mu_i\|**(2+delta)/s_n**(2+delta) -> 0 for some delta > 0 => CLT holds (implies Lindeberg)
Berry-Esseen Theorem: X_i iid with E\|X_1 - mu\|**3 = rho < inf => sup_x \|P((S_n - n*mu)/(sigma*sqrt(n)) <= x) - Phi(x)\| <= C*rho/(sigma**3*sqrt(n)) with C <= 0.4748
Multivariate CLT: X_i iid in R**d, mean mu, covariance Sigma => sqrt(n)*(X_bar_n - mu) ->_d N(0, Sigma)
Cramer-Wold Device: X_n ->_d X in R**d <=> t . X_n ->_d t . X for all t in R**d
Delta Method: sqrt(n)*(T_n - theta) ->_d N(0, sigma**2) and g differentiable at theta with g'(theta) != 0 => sqrt(n)*(g(T_n) - g(theta)) ->_d N(0, g'(theta)**2*sigma**2)
Second-Order Delta Method: g'(theta) = 0, g''(theta) != 0 => n*(g(T_n) - g(theta)) ->_d (sigma**2*g''(theta)/2) * chi**2_1
Multivariate Delta Method: sqrt(n)*(T_n - theta) ->_d N(0, Sigma) and g differentiable => sqrt(n)*(g(T_n) - g(theta)) ->_d N(0, Dg Sigma Dg**T)
Law of the Iterated Logarithm (Hartman-Wintner): X_i iid, mean 0, variance sigma**2 => limsup S_n/sqrt(2*n*ln(ln n)) = sigma a.s., liminf = -sigma
Strassen Functional LIL: the paths S_(floor(nt))/sqrt(2n ln ln n) are a.s. relatively compact in C[0,1] with limit set the Strassen ball {f : f(0) = 0, integral f'**2 <= 1}
Poisson Limit Theorem: S_n ~ Binomial(n, p_n), n*p_n -> lambda => S_n ->_d Poisson(lambda)
De Moivre-Laplace Theorem: Binomial(n, p) standardised -> N(0, 1); P(S_n = k) ~ (1/sqrt(2*pi*n*p*q)) e**(-(k - n*p)**2/(2*n*p*q)) (local limit)
Local Limit Theorem (Gnedenko): X_i iid lattice, span h, finite variance => sup_k \|sqrt(n)*sigma*P(S_n = k) / h - phi((k - n*mu)/(sigma*sqrt(n)))\| -> 0
Law of Rare Events (Le Cam): total variation distance between a sum of independent Bernoulli(p_i) and Poisson(sum p_i) is at most sum p_i**2
Stable Laws: if (S_n - b_n)/a_n converges to a non-degenerate law, the limit is stable with index alpha in (0, 2]; domain of attraction of alpha < 2 requires regularly varying tails of index -alpha
Extreme Value Theory (Fisher-Tippett-Gnedenko): (M_n - b_n)/a_n ->_d G, a non-degenerate limit, implies G is Gumbel, Frechet, or Weibull (generalized extreme value)
Gumbel Limit for Exponentials: M_n = max of n iid Exp(1) => M_n - ln(n) ->_d Gumbel with cdf e**(-e**(-x))
Frechet and Weibull Limits: Pareto tails 1 - F(x) ~ x**(-alpha): M_n/n**(1/alpha) ->_d Frechet(alpha); bounded support with tail (1 - x)**alpha: n**(1/alpha)*(M_n - 1) ->_d reversed Weibull
Maximum of Normals: M_n of n iid N(0, 1): a_n*(M_n - b_n) ->_d Gumbel with a_n = sqrt(2 ln n), b_n = sqrt(2 ln n) - (ln ln n + ln(4*pi))/(2*sqrt(2 ln n))
Glivenko-Cantelli for Quantiles: sample quantile F_n**(-1)(p) -> F**(-1)(p) a.s. at continuity points of the inverse; sqrt(n)(F_n**(-1)(p) - F**(-1)(p)) ->_d N(0, p(1-p)/f(F**(-1)(p))**2)
Martingale Convergence Theorem (Doob): L**1-bounded martingale M_n -> M_inf a.s. with E\|M_inf\| < inf; uniformly integrable <=> convergence in L**1; L**p-bounded (p > 1) => convergence in L**p
Martingale CLT: martingale difference array with conditional variance sum -> sigma**2 in probability and Lindeberg-type condition => sum -> N(0, sigma**2)
Azuma-Hoeffding Concentration: bounded differences \|M_k - M_(k-1)\| <= c_k => P(\|M_n - M_0\| >= t) <= 2*exp(-t**2/(2*sum c_k**2))
Ergodic Theorem (Birkhoff): T measure-preserving, f in L**1 => (1/n) sum_(k<n) f(T**k x) -> E[f \| I] a.e. and in L**1; limit = integral f dmu for ergodic T
Von Neumann Mean Ergodic Theorem: U unitary on a Hilbert space => (1/n) sum_(k<n) U**k x -> P x (orthogonal projection on the fixed space) in norm
Markov Chain Convergence Theorem: irreducible aperiodic positive recurrent chain => \|P**n(x, .) - pi\|_TV -> 0 for every initial x; ergodic theorem (1/n) sum f(X_k) -> pi(f) a.s.
Perron-Frobenius Limit: stochastic matrix P irreducible and aperiodic => P**n -> 1 pi (rank-one limit, each row pi) with geometric rate \|lambda_2\|**n
Mixing Time Bound: for a reversible ergodic chain with spectral gap gamma and minimum stationary mass pi_min, t_mix(eps) <= (1/gamma)*ln(1/(eps*pi_min))
Random Walk Recurrence (Polya): simple random walk on Z**d is recurrent for d <= 2 and transient for d >= 3; P(return) = 1 for d = 1, 2 and ~ 0.3405 for d = 3
Donsker Invariance Principle: S_(floor(nt))/(sigma*sqrt(n)) ->_d Brownian motion in C[0, 1] (or D[0, 1])
Renewal Theorem: iid interarrival times with mean mu => N(t)/t -> 1/mu a.s. and E N(t)/t -> 1/mu (elementary renewal theorem); (Blackwell) E[N(t, t+h]] -> h/mu for non-lattice F
Cramer's Large Deviation Theorem: P(X_bar_n >= a) = e**(-n*I(a) + o(n)) for a > mu, with rate function I(a) = sup_t (t*a - ln E e**(t*X)) (Legendre transform of the cumulant generating function)
Varadhan's Lemma and Laplace Principle: lim (1/n) ln E e**(n*F(X_n)) = sup_x (F(x) - I(x)) when X_n satisfies a large-deviation principle with rate I
Wasserstein Convergence: W_p(mu_n, mu) -> 0 <=> mu_n -> mu weakly and integral \|x\|**p dmu_n -> integral \|x\|**p dmu (finite p-th moments)
Total Variation vs Weak Convergence: TV convergence => weak convergence; the converse fails (delta_(1/n) -> delta_0 weakly with TV distance 1)
Convergence of Moments: X_n ->_d X and sup_n E\|X_n\|**(p + delta) < inf for some delta > 0 => E X_n**p -> E X**p; without uniform integrability moments may fail to converge
Hoeffding-Type Law: X_i independent in [a_i, b_i] => P(S_n - E S_n >= t) <= exp(-2*t**2/sum (b_i - a_i)**2)
Convergence of Empirical Measures: mu_n = (1/n) sum delta_(X_i) -> mu weakly a.s. (Varadarajan); sup over a Glivenko-Cantelli class of \|mu_n(f) - mu(f)\| -> 0 a.s.
Mean Squared Error Decomposition and Consistency: an estimator theta_n is consistent if theta_n ->_P theta; MSE = Var + bias**2 -> 0 implies consistency
Asymptotic Normality of MLE: under regularity, sqrt(n)(theta_hat - theta_0) ->_d N(0, I(theta_0)**(-1)) (I = Fisher information)
Wilks' Theorem: -2*ln(likelihood ratio) ->_d chi**2_k under H_0 with k restricted parameters

Probabilistic Limits Table:

| statement | limit and conditions |
|-----------|----------------------|
| **Elementary probabilistic limits** | |
| lim_(n->inf) (1 - 1/n)**n | 1/e (probability that a random permutation-like event avoids all n trials) |
| lim_(n->inf) P(no fixed point of a random permutation of n) | 1/e (derangements: !n/n! -> 1/e) |
| lim_(n->inf) (1 - 1/n)**(n*t) | e**(-t) |
| lim_(n->inf) P(X_n = k), X_n ~ Binomial(n, lambda/n) | e**(-lambda) * lambda**k / k! |
| lim_(n->inf) P(no success in n independent trials with p = c/n) | e**(-c) |
| lim_(n->inf) P(gap > t/n between consecutive uniform order statistics) | e**(-t) |
| lim_(n->inf) n * min(U_1, ..., U_n) in distribution | Exp(1) (P(n*min > t) = (1 - t/n)**n -> e**(-t)) |
| lim_(n->inf) max(U_1, ..., U_n) | 1 (almost surely and in L**p) |
| lim_(n->inf) n * (1 - max(U_1, ..., U_n)) in distribution | Exp(1) |
| lim_(n->inf) max(E_1, ..., E_n) - ln(n) in distribution (E_i iid Exp(1)) | Gumbel (cdf e**(-e**(-x))) |
| lim_(n->inf) max(X_1, ..., X_n)/n for iid standard Cauchy | in distribution: 1/(pi*E) with E ~ Exp(1) (Frechet(1) law, cdf e**(-1/(pi*x)) for x > 0) |
| lim_(n->inf) (1/n) * sum_(k=1..n) 1/k | 0 |
| lim_(n->inf) E[max of n standard normals]/sqrt(2*ln(n)) | 1 |
| lim_(n->inf) (1/n) sum_(i=1..n) X_i | E X (a.s., SLLN) |
| lim_(n->inf) S_n/sqrt(n) for iid mean-zero variance sigma**2 | N(0, sigma**2) in distribution |
| lim_(n->inf) sqrt(n) * (X_bar_n - mu) | N(0, sigma**2) in distribution |
| lim_(n->inf) (1/n) * sum_(i=1..n) X_i**2 | E X**2 (a.s., SLLN applied to X_i**2) |
| lim_(n->inf) S_n**2/n for iid N(0, 1) | chi**2_1 in distribution |
| lim_(n->inf) (1/n) * ln(prod_(i=1..n) X_i) | E ln X (a.s., X_i > 0, E\|ln X\| < inf) |
| lim_(n->inf) (X_1 * ... * X_n)**(1/n) | exp(E ln X) (geometric mean, SLLN) |
| lim_(n->inf) E\|X_bar_n - mu\| * sqrt(n) | sigma*sqrt(2/pi) |
| lim_(n->inf) P(\|S_n\| <= sqrt(n)) | 2*Phi(1) - 1 = 0.6827 |
| lim_(n->inf) P(S_n = 0) for simple random walk, n even | 0 (equals C(n, n/2)/2**n ~ sqrt(2/(pi*n))) |
| lim_(n->inf) sqrt(n) * P(S_(2n) = 0) | 1/sqrt(pi) (simple random walk: P(S_(2n) = 0) = C(2n, n)/4**n) |
| lim_(n->inf) P(Binomial(2n, 1/2) = n) * sqrt(pi*n) | 1 |
| lim_(n->inf) P(S_n/sqrt(n) <= x) | Phi(x) uniformly in x (Polya) |
| **Convergence modes: examples** | |
| X_n = X + 1/n | converges to X surely (everywhere), a.s., in probability, L**p, distribution |
| X_n = n * 1_(U < 1/n) (U ~ Uniform(0, 1)) | X_n -> 0 a.s. and in probability, not in L**1 (E X_n = 1) |
| X_n = 1_(U < 1/n) | X_n -> 0 a.s., in probability, in L**p for all p (E X_n**p = 1/n) |
| X_n = (-1)**n * Z, Z ~ N(0, 1) | X_n ->_d N(0, 1) but does not converge in probability |
| X_n = Z for all n (fixed Z ~ N(0,1)); X = -Z | X_n ->_d X (same law) but not in probability |
| X_n = 1_(I_n)(U), I_n the typewriter intervals | converges to 0 in probability and in L**p, but not a.s. (limsup = 1 for every outcome) |
| X_n = n**2 * 1_(U < 1/n**2) | X_n -> 0 a.s. (Borel-Cantelli), but E X_n = 1 (not uniformly integrable) |
| X_n = n * 1_(U < 1/n**2) | converges to 0 a.s. and in L**1 (E X_n = 1/n) |
| X_n ~ N(0, 1/n) | X_n -> 0 in probability, L**2, and distribution; not a.s. unless coupled |
| X_n = (1/n) * sum_(i=1..n) Z_i, Z_i iid N(0, 1) | X_n -> 0 a.s. and in L**2 (variance 1/n) |
| X_n ~ Uniform(0, 1/n) | X_n ->_d delta_0 |
| X_n ~ Exponential(rate n) | X_n ->_P 0 and L**p (E X_n**p = Gamma(p+1)/n**p) |
| X_n ~ Binomial(n, lambda/n) | X_n ->_d Poisson(lambda) |
| X_n ~ Uniform{1/n, 2/n, ..., 1} | X_n ->_d Uniform(0, 1) |
| X_n ~ Uniform{0, 1, ..., n-1}/n | X_n ->_d Uniform(0, 1) |
| X_n ~ N(mu_n, sigma_n**2), mu_n -> mu, sigma_n -> sigma >= 0 | ->_d N(mu, sigma**2) (delta_mu if sigma = 0) |
| X_n ~ N(0, n) | no limit in distribution (mass escapes to infinity; not tight) |
| X_n ~ Cauchy | F_n identical: ->_d Cauchy; X_bar_n of Cauchy samples has the same law as X_1 (no LLN) |
| X_n = student t with n degrees of freedom | ->_d N(0, 1) |
| X_n = chi**2_n/n | ->_P 1, and sqrt(n)*(chi**2_n/n - 1) ->_d N(0, 2) |
| X_n = (chi**2_n - n)/sqrt(2*n) | ->_d N(0, 1) |
| X_n = Gamma(n, 1)/n | ->_P 1 and a.s. under natural coupling (SLLN for exponentials) |
| X_n = (1/n) * Poisson(n * lambda) | ->_P lambda |
| X_n ~ Beta(a*n, b*n) | ->_P a/(a + b) |
| X_n ~ Beta(a, n) times n | ->_d Gamma(a, 1) |
| X_n ~ Geometric(p_n = lambda/n) divided by n | ->_d Exponential(lambda) |
| X_n = sup_x \|F_n(x) - F(x)\| | -> 0 a.s. (Glivenko-Cantelli), sqrt(n)*X_n ->_d Kolmogorov distribution (sup of Brownian bridge) |
| P(sqrt(n)*sup_x \|F_n(x) - F(x)\| <= t) | -> 1 - 2*sum_(k=1..inf) (-1)**(k-1) e**(-2*k**2*t**2) (Kolmogorov distribution, F continuous) |

==================== NUMERICAL ANALYSIS AND MACHINE-LEARNING LIMITS ====================

Numerical and Machine-Learning Limit Rules:

Machine Epsilon Definition: eps_mach = inf{eps > 0 : fl(1 + eps) > 1} = 2**(-p + 1) for a binary format with p significand bits (unit roundoff u = eps_mach/2 under round-to-nearest)
IEEE Machine Epsilons: float16 2**(-10) = 9.77e-4; bfloat16 2**(-7) = 7.81e-3; float32 2**(-23) = 1.19e-7; float64 2**(-52) = 2.22e-16
Catastrophic Cancellation Limit: fl(a - b) has relative error up to eps_mach*(\|a\| + \|b\|)/\|a - b\| -> inf as a -> b; reformulate (e.g. expm1, log1p, hypot) to avoid it
Stable Limit Evaluations: (1 - cos x)/x**2 is computed as 2*(sin(x/2)/x)**2, (e**x - 1)/x as expm1(x)/x, ln(1 + x) as log1p(x), sqrt(x**2 + y**2) as hypot(x, y)
Finite Difference Limit: f'(x) = lim_(h->0) (f(x + h) - f(x))/h; truncation error O(h), roundoff error O(eps_mach/h); optimal h ~ sqrt(eps_mach) (forward), ~ eps_mach**(1/3) (central)
Central Difference Error: (f(x + h) - f(x - h))/(2h) = f'(x) + h**2 f'''(x)/6 + O(h**4); total error minimised at h ~ (3*eps_mach*\|f/f'''\|)**(1/3)
Complex-Step Derivative: f'(x) = lim_(h->0) Im f(x + i*h)/h with error O(h**2) and no cancellation (f real-analytic)
Richardson Extrapolation Limit: A(h) = A + c_1 h**p + c_2 h**(2p) + ... => (2**p A(h/2) - A(h))/(2**p - 1) = A + O(h**(2p)); iterating gives Romberg integration
Convergence Order Definition: x_n -> x* with order q and rate C if lim \|x_(n+1) - x*\|/\|x_n - x*\|**q = C in (0, inf); q = 1 with C < 1 is linear, q = 1 with C = 0 superlinear, q = 2 quadratic
Quotient Convergence Factors: Q-linear, Q-superlinear, Q-quadratic convergence use the ratio of consecutive errors; R-order uses a majorising sequence
Newton Iteration Limit: f(x*) = 0, f'(x*) != 0, f in C**2 => lim e_(n+1)/e_n**2 = f''(x*)/(2 f'(x*)) (quadratic); multiple root of multiplicity m => linear with ratio (m - 1)/m
Secant Method Limit: e_(n+1) ~ C e_n e_(n-1) with C = f''/(2f'), order phi = (1 + sqrt(5))/2
Gradient Descent on a Strongly Convex Quadratic: x_(k+1) = x_k - eta*grad f(x_k), f = (1/2) x**T A x - b**T x => x_k -> A**(-1) b iff 0 < eta < 2/lambda_max, with rate max(\|1 - eta lambda_min\|, \|1 - eta lambda_max\|); optimal eta = 2/(lambda_min + lambda_max) gives (kappa - 1)/(kappa + 1)
Gradient Flow Limit: x'(t) = -grad f(x(t)) => f(x(t)) nonincreasing and x(t) converges to a critical point for analytic f (Lojasiewicz); for strongly convex f, x(t) -> argmin exponentially fast
Gradient Descent to Gradient Flow: with step eta, x_(floor(t/eta)) -> x(t) uniformly on [0, T] as eta -> 0 for f with Lipschitz gradient
Learning-Rate Schedule Limits: eta_t = eta_0/(1 + t/T) -> 0 with sum eta_t = inf (harmonic), sum eta_t**2 < inf; constant eta_t does not -> 0 and leaves a noise floor of order eta
Robbins-Monro Conditions: sum eta_t = inf and sum eta_t**2 < inf => stochastic approximation x_(t+1) = x_t - eta_t (g(x_t) + noise) converges a.s. to the root under standard conditions
Polyak-Ruppert Averaging: x_bar_T = (1/T) sum x_t with eta_t ~ t**(-alpha), alpha in (1/2, 1) => sqrt(T)(x_bar_T - x*) ->_d N(0, H**(-1) Sigma H**(-1)) (asymptotically optimal)
SGD Noise Floor: constant step eta on a mu-strongly convex L-smooth objective with gradient noise sigma**2: limsup E\|x_t - x*\|**2 = O(eta*sigma**2/mu)
EMA Limit: m_t = beta*m_(t-1) + (1 - beta)*g_t with m_0 = 0 => m_t = (1 - beta) sum_(k=1..t) beta**(t-k) g_k; if g_t -> g then m_t -> g; if g_t = g constant then m_t = (1 - beta**t) g
Momentum Limit (Heavy Ball): v_(t+1) = beta v_t + g_t, x_(t+1) = x_t - eta v_(t+1): constant gradient gives v_t -> g/(1 - beta), effective step eta/(1 - beta)
Adam Bias Correction: m_hat_t = m_t/(1 - beta_1**t), v_hat_t = v_t/(1 - beta_2**t); the factors 1/(1 - beta**t) -> 1 as t -> inf, and for t = 1 equal 1/(1 - beta)
Adam Update Magnitude Limit: with constant gradient g, m_hat_t -> g, v_hat_t -> g**2, so the update eta*m_hat_t/(sqrt(v_hat_t) + eps) -> eta*sign(g) for \|g\| >> eps and -> eta*g/eps as g -> 0
Adam Epsilon Limits: as eps -> 0 Adam becomes sign-like (RMSprop-like normalised); as eps -> inf Adam becomes SGD with momentum with step eta/eps
RMSprop Limit: v_t = rho v_(t-1) + (1 - rho) g_t**2 -> E g**2 for stationary g; the step eta g/sqrt(v_t + eps) is bounded by eta/sqrt(1 - rho) per coordinate
Softmax Temperature Limits: softmax(z/T)_i = e**(z_i/T)/sum_j e**(z_j/T) -> one-hot on argmax (T -> 0+, unique maximum) and -> uniform 1/n (T -> +inf)
Softmax Negative Temperature: T -> 0- concentrates on argmin
Log-Sum-Exp Limit: T*ln(sum_j e**(z_j/T)) -> max_j z_j as T -> 0+; and -> +inf (like T ln n) as T -> inf; max z <= LSE_T(z) <= max z + T ln n
Softmax Gradient at Extreme Logits: d softmax_i/d z_j = softmax_i (delta_ij - softmax_j) -> 0 as the output saturates (vanishing gradient)
Sigmoid Saturation: sigma(x) = 1/(1 + e**(-x)) -> 1 (x -> +inf), 0 (x -> -inf), sigma'(x) = sigma(x)(1 - sigma(x)) -> 0 exponentially
Tanh Saturation: tanh(x) -> +-1, tanh'(x) = 1 - tanh(x)**2 -> 0
ReLU Family Limits: ReLU(x) = max(0, x); leaky ReLU max(alpha x, x) -> ReLU as alpha -> 0; softplus(beta x)/beta -> ReLU(x) as beta -> inf
GELU Limits: GELU(x) = x Phi(x) -> x as x -> +inf, -> 0 as x -> -inf; GELU(x)/x -> 1/2 near 0 (derivative at 0 is 1/2)
Swish Limits: x sigma(beta x) -> ReLU(x) as beta -> inf and -> x/2 as beta -> 0
Lipschitz Constants of Activations: sigma' <= 1/4, tanh' <= 1, ReLU' in {0, 1}, softplus' = sigma <= 1; composition Lipschitz constant <= product of layer norms
Lipschitz Constant Characterisation: L(f) = sup_(x != y) \|f(x) - f(y)\|/\|x - y\|; for differentiable f on a convex domain L(f) = sup_x \|Df(x)\|_op, and L(f o g) <= L(f) L(g)
Vanishing/Exploding Gradient Limit: product of per-layer Jacobians with spectral norm < 1 -> 0 and > 1 -> inf exponentially in depth; critical initialization keeps the norm at O(1)
Large-Width Limit (Neal): a single-hidden-layer network with iid weights and 1/sqrt(width) output scaling converges to a Gaussian process as width -> inf (CLT)
Neural Tangent Kernel (Jacot et al.): in the infinite-width limit with NTK parametrization the kernel Theta_t(x, x') = grad f(x) . grad f(x') is deterministic and constant during training: f_t follows kernel gradient flow
Lazy (Linearized) Training: f(x; w) ~ f(x; w_0) + grad_w f(x; w_0) . (w - w_0) holds as width -> inf; features do not move (relative weight change -> 0)
Mean-Field Limit (Mei-Montanari-Nguyen, Chizat-Bach): a two-layer net with 1/width scaling has empirical measure of neurons mu_t converging to the Wasserstein gradient flow of the energy functional on measures
muP / Maximal-Update Parametrization: scaling rules for width -> inf in which feature learning is preserved and hyperparameters transfer across widths
Infinite-Depth Limit: residual networks with branch scaling 1/sqrt(L) converge to neural SDEs / ODEs (neural ODE) as depth L -> inf
Infinite-Width Deep Networks (NNGP): K**(l+1)(x, x') = sigma_w**2 E_(f ~ N(0, K**l)) [phi(f(x)) phi(f(x'))] + sigma_b**2, with deterministic kernel recursion
Edge of Chaos: the correlation map c -> c**(l+1) has fixed point 1; chi_1 = sigma_w**2 E[phi'(z)**2] = 1 separates the ordered (chi_1 < 1) and chaotic (chi_1 > 1) phases
Batch Normalisation Limit: normalising by (sigma**2 + eps)**(1/2): eps -> 0 gives exact standardisation (undefined when sigma -> 0); eps -> inf scales the input by 1/sqrt(eps)
Layer-Norm Scale Invariance: LN(c x) = LN(x) for c > 0; gradient w.r.t. the pre-norm weights scales as 1/\|w\|
Cross-Entropy Saturation: -ln(softmax_y(z)) -> 0 as z_y - max_(j != y) z_j -> +inf and grows linearly (like the margin) as the margin -> -inf
Label Smoothing Limit: eps -> 0 recovers the one-hot target; eps -> 1 gives the uniform target
Weight Decay Limit: L2 regularisation lambda\|w\|**2: as lambda -> inf minimiser -> 0, as lambda -> 0+ -> the minimum-norm minimiser among empirical-risk minimisers (ridge-less limit)
Ridge Regression Limits: w_lambda = (X**T X + lambda I)**(-1) X**T y -> pseudoinverse solution X**+ y as lambda -> 0+; -> (1/lambda) X**T y as lambda -> inf
Implicit Bias of Gradient Descent: GD on separable logistic regression: w_t/\|w_t\| -> max-margin SVM direction as t -> inf; GD on underdetermined least squares from zero init converges to the minimum-norm interpolant
Double Descent Limit: proportional asymptotics n, d -> inf with d/n -> gamma: ridgeless test risk peaks at gamma = 1 and then decreases
Marchenko-Pastur Law: eigenvalue distribution of (1/n) X X**T for X (p x n) iid entries variance 1, p/n -> gamma in (0, inf) converges to MP law with support [(1 - sqrt(gamma))**2, (1 + sqrt(gamma))**2] (plus atom at 0 if gamma > 1)
Wigner Semicircle Law: eigenvalue distribution of W/sqrt(n) (W symmetric, iid entries variance 1) converges to the semicircle on [-2, 2]
Tracy-Widom Limit: for Wigner matrices W (symmetric, iid entries mean 0 variance 1) n**(2/3) * (lambda_max(W/sqrt(n)) - 2) ->_d TW_beta (beta = 1 for GOE, 2 for GUE)
Law of Large Numbers for Minibatch Gradients: (1/B) sum_(i<=B) grad l_i -> E grad l as B -> inf; noise covariance scales as 1/B
Linear Scaling Rule: scaling the batch size by k and the learning rate by k keeps the SDE limit of SGD invariant for small eta (eta/B fixed)
SDE Limit of SGD: dX = -grad f(X) dt + sqrt(eta/B * Sigma(X)) dW as eta -> 0 with fixed eta/B (weak approximation of order 1)
Langevin Limit: dX = -grad f(X) dt + sqrt(2T) dW has stationary density proportional to e**(-f/T); as T -> 0 mass concentrates on argmin f (Laplace method)
Simulated Annealing Limit: with T_k >= c/ln(k + 2) and c large the chain converges in probability to the global minimiser set (Hajek)
Hamiltonian / Leapfrog Limit: leapfrog step size h -> 0 with fixed trajectory length approximates the exact Hamiltonian flow with error O(h**2); energy error stays bounded (symplectic)
Euler Method Convergence: y_(n+1) = y_n + h f(t_n, y_n) converges to the ODE solution as h -> 0 with global error O(h) (f Lipschitz)
Stiffness Limit: for y' = -lambda y explicit Euler is stable only for h < 2/lambda; implicit Euler y_(n+1) = y_n/(1 + h lambda) -> 0 for every h > 0 (A-stable)
Compound-Interest Limit and Discretisation: (1 + r/n)**(n t) -> e**(r t) as n -> inf (continuous compounding)
Quadrature Convergence Limits: composite trapezoid error -> 0 as O(h**2); Simpson O(h**4); Gauss-Legendre with n nodes exact for degree 2n - 1 and converges geometrically for analytic integrands
Interpolation Limit (Runge): equispaced polynomial interpolation of 1/(1 + 25 x**2) on [-1, 1] diverges as n -> inf near the endpoints; Chebyshev nodes converge
Lebesgue Constant: equispaced nodes Lambda_n ~ 2**(n+1)/(e n ln n) -> inf exponentially; Chebyshev nodes Lambda_n ~ (2/pi) ln n + 0.9625...
Weierstrass Approximation Limit: for f continuous on [a, b] the Bernstein polynomials B_n f(x) = sum_k f(k/n) C(n,k) x**k (1 - x)**(n-k) -> f uniformly
Power Method Limit: x_k = A**k x_0/\|A**k x_0\| -> dominant eigenvector, with rate \|lambda_2/lambda_1\|**k if lambda_1 is simple dominant and x_0 has a nonzero component
Condition Number Limit: kappa(A) = sigma_max/sigma_min -> inf as A -> singular; relative perturbation error in the solution of Ax = b is bounded by kappa(A) times relative data error
Krylov / CG Limit: conjugate gradients on an SPD system converges in at most n steps in exact arithmetic with error bound ((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k

Numerics and Machine-Learning Limits Table:

| expression | limit (and conditions) |
|------------|------------------------|
| **Machine arithmetic and numerical differentiation** | |
| lim_(h->0) (f(x + h) - f(x))/h (exact arithmetic) | f'(x) |
| lim_(h->0) (f(x + h) - f(x - h))/(2*h) | f'(x) (central difference, error ~ h**2*f'''/6) |
| lim_(h->0) (f(x + h) - 2*f(x) + f(x - h))/h**2 | f''(x) (error ~ h**2*f''''/12) |
| lim_(h->0) Im f(x + i*h)/h | f'(x) (complex step, real-analytic f) |
| lim_(h->0) (-f(x + 2h) + 8f(x + h) - 8f(x - h) + f(x - 2h))/(12h) | f'(x) (five-point stencil, error O(h**4)) |
| lim_(h->0) (3f(x) - 4f(x - h) + f(x - 2h))/(2h) | f'(x) (backward second-order formula) |
| lim_(n->inf) (1 + 1/n)**n computed in floating point | 1 (for n >= 2**53 the sum 1 + 1/n rounds to 1: the numerical limit differs from e) |
| lim_(x->0) fl((1 - cos x)/x**2) in floating point | 0 once x**2 < eps_mach-level (true limit 1/2; the naive formula suffers cancellation) |
| lim_(x->0) expm1(x)/x | 1 |
| lim_(x->0) log1p(x)/x | 1 |
| lim_(x->0) (sqrt(1 + x) - 1)/x computed as x/(x*(sqrt(1 + x) + 1)) | 1/2 (stable form) |
| lim_(x->inf) sqrt(x**2 + 1) - x computed as 1/(sqrt(x**2 + 1) + x) | 0 (stable form) |
| lim_(n->inf) eps_mach (float32) | 2**(-23) = 1.1920929e-07 (constant, not a limit) |
| lim_(p->inf) 2**(1 - p) | 0 (machine epsilon of a p-bit significand) |
| lim_(k->inf) fl(sum_(j=1..k) 1/j) in float32 | stagnates near 15.4 (the term 1/k drops below eps_mach times the sum) |
| lim_(n->inf) (1 + x/n)**n via (1 + x/n) in floating point | e**x only while n < 1/eps_mach; fails beyond |
| **Sequences of iterates** | |
| lim_(n->inf) x_n, x_(n+1) = (x_n + 2/x_n)/2, x_0 = 1 | sqrt(2) (Babylonian, quadratic) |
| lim_(n->inf) x_n, x_(n+1) = cos(x_n) | 0.7390851332... (Dottie number, unique fixed point of cos) |
| lim_(n->inf) x_n, x_(n+1) = sqrt(2 + x_n), x_0 = 0 | 2 |
| lim_(n->inf) x_n, x_(n+1) = 1 + 1/x_n, x_0 = 1 | (1 + sqrt(5))/2 (ratios of Fibonacci numbers) |
| lim_(n->inf) x_n, x_(n+1) = x_n**2, \|x_0\| < 1 | 0 (doubly exponential) |
| lim_(n->inf) x_n, x_(n+1) = 1/(2 - x_n), x_0 in [0, 1) | 1 (monotone, slow: e_n ~ 1/n) |
| lim_(n->inf) x_n, x_(n+1) = ln(1 + x_n), x_0 > 0 | 0 (sub-linear: n*x_n -> 2) |
| lim_(n->inf) x_n, x_(n+1) = sin(x_n), x_0 in (0, pi) | 0 (sqrt(n/3)*x_n -> 1) |
| lim_(n->inf) a_n, AGM a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n) | M(a_0, b_0), the common limit (quadratic convergence) |
| lim_(n->inf) p_n/q_n of the continued fraction [a_0; a_1, a_2, ...] | the value of the continued fraction (convergents) |
| lim_(n->inf) x_n, Newton on f(x) = x**2 - a, x_0 > 0 | sqrt(a) |
| lim_(n->inf) x_n, Newton on f(x) = x**3 - 2*x + 2, x_0 = 0 | no limit (2-cycle 0, 1) |
| lim_(n->inf) x_n, x_(n+1) = r*x_n*(1 - x_n), 0 < r <= 1 | 0 |
| lim_(n->inf) x_n, x_(n+1) = r*x_n*(1 - x_n), 1 < r < 3 | 1 - 1/r (attracting fixed point) |
| lim_(n->inf) x_n, x_(n+1) = r*x_n*(1 - x_n), r = 3.2 | attracting period-2 orbit (no limit, two subsequential limits) |
| lim_(k->inf) (r_k - r_(k-1))/(r_(k+1) - r_k), r_k period-doubling thresholds of the logistic map | delta = 4.669201609... (Feigenbaum) |
| **Optimization and learning dynamics** | |
| lim_(t->inf) x_t, GD on f = (1/2)*lambda*x**2 with eta < 2/lambda | 0 (rate \|1 - eta*lambda\|) |
| lim_(t->inf) x_t, GD on f = (1/2)*lambda*x**2 with eta = 2/lambda, x_0 != 0 | DNE (x_t = (-1)**t*x_0) |
| lim_(t->inf) x_t, GD on f = (1/2)*lambda*x**2 with eta > 2/lambda | inf in modulus (divergence) |
| lim_(eta->0, t = k*eta fixed) x_k | x(t) (Euler scheme of gradient flow) |
| lim_(t->inf) x(t) of x' = -x | 0 |
| lim_(t->inf) f(x(t)) for gradient flow of a bounded-below f | exists (nonincreasing, bounded) and grad f(x(t)) -> 0 along the flow |
| lim_(t->inf) \|w_t\|, GD on separable logistic loss | +inf (log t growth) |
| lim_(t->inf) w_t/\|w_t\|, GD on separable logistic loss | max-margin (hard-margin SVM) direction |
| lim_(t->inf) 1/t * sum_(s<=t) 1/s | 0 (harmonic partial sums grow like ln t, divided by t) |
| lim_(T->inf) sum_(t<=T) 1/t | +inf (Robbins-Monro first condition) |
| lim_(T->inf) sum_(t<=T) 1/t**2 | pi**2/6 (second condition satisfied) |
| lim_(T->inf) sum_(t<=T) t**(-alpha) | +inf iff alpha <= 1; converges iff alpha > 1 |
| lim_(T->inf) sum_(t<=T) (1 - beta)*beta**(T - t) | 1 (EMA weights sum to 1 - beta**T -> 1) |
| lim_(t->inf) 1/(1 - beta**t) | 1 (Adam bias-correction factor, 0 < beta < 1) |
| lim_(t->inf) (1 - beta**t)/(1 - beta) | 1/(1 - beta) (geometric sum; effective window length) |
| lim_(beta->1-) (1 - beta) * sum_(k>=0) beta**k a_k | lim a_k if it exists (Abel mean; EMA of a convergent sequence) |
| lim_(t->inf) m_t, m_t = beta*m_(t-1) + (1 - beta)*g | g (constant input, 0 < beta < 1, m_0 arbitrary) |
| lim_(t->inf) v_t = rho v_(t-1) + (1 - rho)*g**2 | g**2 (constant g) |
| eta_T of the cosine schedule eta_t = (eta_0/2)*(1 + cos(pi*t/T)) | 0 (final value; eta_0 at t = 0) |
| lim_(t->inf) eta_0*gamma**t (exponential decay, 0 < gamma < 1) | 0 (sum eta_t < inf: Robbins-Monro first condition fails) |
| lim_(t->inf) eta_0/sqrt(t) | 0 (sum diverges, sum of squares diverges logarithmically: second condition fails) |
| lim_(t->inf) sqrt(t) * (x_bar_t - x*) in distribution (Polyak-Ruppert) | N(0, H**(-1) Sigma H**(-1)) |
| lim_(warmup length -> 0) linear warmup eta_t = eta_max*min(1, t/T_w) | constant eta_max schedule |
| **Activations, softmax, and normalisation** | |
| lim_(x->+inf) sigma(x) = 1/(1 + e**(-x)) | 1 |
| lim_(x->-inf) sigma(x) | 0 |
| lim_(x->+-inf) sigma'(x) = sigma(x)*(1 - sigma(x)) | 0 (sigma' ~ e**(-\|x\|)) |
| lim_(x->0) sigma(x) | 1/2 |
| lim_(x->+-inf) tanh'(x) | 0 |
| lim_(x->+inf) ReLU(x)/x | 1 |
| lim_(x->-inf) ReLU(x) | 0 |
| lim_(alpha->0) max(alpha*x, x) | ReLU(x) (leaky ReLU) |
| lim_(beta->inf) (1/beta)*ln(1 + e**(beta*x)) | max(0, x) (softplus with sharpness beta) |
| lim_(beta->0+) (1/beta)*ln(1 + e**(beta*x)) - ln(2)/beta | x/2 |
| lim_(x->+inf) ln(1 + e**x) - x | 0 |
| lim_(x->-inf) ln(1 + e**x) | 0 (like e**x) |
| lim_(x->+inf) GELU(x) - x | 0 |
| lim_(x->-inf) GELU(x) | 0 |
| lim_(x->+inf) x*sigma(x) - x | 0 (swish) |
| lim_(beta->inf) x*sigma(beta*x) | max(0, x) (swish with sharpness beta) |
| lim_(x->-inf) ELU(x) = alpha*(e**x - 1) | -alpha |
| lim_(x->+inf) softsign(x) = x/(1 + \|x\|) | 1 |
| lim_(T->0+) softmax(z/T)_i | 1 if z_i = max z (unique), 0 otherwise (argmax one-hot) |
| lim_(T->0+) softmax(z/T)_i with k tied maxima | 1/k on the tied indices, 0 elsewhere |
| lim_(T->+inf) softmax(z/T)_i | 1/n (uniform) |
| lim_(T->0+) T*ln(sum_j e**(z_j/T)) | max_j z_j |
| lim_(T->+inf) (T*ln(sum_j e**(z_j/T)) - T*ln(n)) | mean(z) (first-order expansion: LSE_T = T ln n + mean(z) + O(1/T)) |
| lim_(T->0+) -T*ln(sum_j e**(-z_j/T)) | min_j z_j (soft-min) |
| lim_(z_y - max_(j != y) z_j -> +inf) -ln softmax_y(z) | 0 |
| lim_(margin -> -inf) -ln softmax_y(z) / \|margin\| | 1 (linear growth) |
| lim_(x->+inf) sigma(x)**n | 1 |
| lim_(n->inf) sigma(n*x) | 1_(x > 0) + (1/2)*1_(x = 0) (Heaviside as sigmoid sharpness -> inf) |
| lim_(n->inf) (1/2)*(1 + tanh(n*x)) | H(x) for x != 0 (Heaviside limit) |
| lim_(n->inf) n*sigma'(n*x) | delta(x) in D' (sigma' is a bump with integral 1) |
| lim_(n->inf) sqrt(x**2 + 1/n**2) | \|x\| (smooth absolute value) |
| lim_(p->inf) (sum_i \|x_i\|**p)**(1/p) | max_i \|x_i\| (l**p norm tends to l**inf) |
| lim_(p->0+) sum_i \|x_i\|**p | number of nonzero entries (l**0 pseudo-norm) |
| lim_(p->1+) \|x\|_p | \|x\|_1 |
| lim_(eps->0) x/sqrt(x**2 + eps**2) | sign(x) for x != 0 |
| lim_(eps->0) (x - mean)/sqrt(var + eps) | standardised value (batch/layer norm), undefined at var = 0 as eps -> 0 |
| lim_(sigma->0) E[phi(x + sigma*Z)] | phi(x) (randomised smoothing of a continuous phi) |
| lim_(p->0) dropout rescaled x*mask/(1 - p) | x (identity) |
| **Width, depth, and kernel limits** | |
| lim_(m->inf) (1/sqrt(m)) * sum_(i=1..m) a_i*phi(w_i . x), iid a_i, w_i | Gaussian process N(0, K(x, x')) with K = E[a**2]*E[phi(w . x) phi(w . x')] (Neal) |
| lim_(m->inf) Theta_m(x, x') (empirical NTK of width m) | deterministic limit Theta_inf(x, x') (NTK parametrization) |
| lim_(m->inf) \|\|w_t - w_0\|\|/\|\|w_0\|\| | 0 (lazy training; relative weight movement O(1/sqrt(m))) |
| lim_(m->inf) (1/m) sum_(i=1..m) delta_(theta_i(t)) | mu_t, solution of the mean-field (Wasserstein) gradient flow |
| lim_(L->inf) h_L, h_(l+1) = h_l + (1/L)*f(h_l, l/L) | solution of the neural ODE h'(s) = f(h(s), s) at s = 1 |
| lim_(L->inf) h_L, h_(l+1) = h_l + (1/sqrt(L))*f(h_l)*xi_l (iid noise) | solution of an SDE (neural SDE) |
| lim_(l->inf) q_l, q_(l+1) = sigma_w**2*E[phi(sqrt(q_l)*z)**2] + sigma_b**2 | a fixed point q* of the variance map when the iteration converges (z ~ N(0, 1)) |
| lim_(l->inf) c_l, correlation map of a deep tanh network at chi_1 < 1 | 1 (ordered phase: inputs become perfectly correlated) |
| lim_(l->inf) c_l, correlation map at chi_1 > 1 | c* < 1 (chaotic phase) |
| lim_(n->inf) (1/n) X X**T eigenvalue distribution (p/n -> gamma) | Marchenko-Pastur law with ratio gamma |
| lim_(n->inf) eigenvalue distribution of W/sqrt(n) | semicircle law on [-2, 2], density sqrt(4 - x**2)/(2*pi) |
| lim_(n->inf) lambda_max(W/sqrt(n)) | 2 (a.s.) |
| lim_(n->inf) lambda_max((1/n) X X**T), p/n -> gamma | (1 + sqrt(gamma))**2 (a.s., Bai-Yin) |
| lim_(n->inf) lambda_min((1/n) X X**T), p/n -> gamma < 1 | (1 - sqrt(gamma))**2 (a.s., Bai-Yin) |
| lim_(n->inf) lambda_max(W/sqrt(n)) fluctuation n**(2/3)*(lambda_max - 2) | Tracy-Widom law |
| lim_(lambda->0+) (X**T X + lambda I)**(-1) X**T y | X**+ y (Moore-Penrose pseudoinverse solution; minimum-norm least squares) |
| lim_(lambda->+inf) lambda*(X**T X + lambda I)**(-1) X**T y | X**T y |
| lim_(k->inf) x_k, power iteration x_(k+1) = A x_k/\|A x_k\| | dominant eigenvector (direction), \|lambda_2/lambda_1\|**k rate |
| limsup_(k->inf) (\|e_k\|_A/\|e_0\|_A)**(1/k) for conjugate gradients on an SPD system | <= (sqrt(kappa) - 1)/(sqrt(kappa) + 1) |
| lim_(h->0) global error of the Euler method on y' = f(t, y) | 0 (O(h) for Lipschitz f) |
| lim_(n->inf) B_n f(x) (Bernstein polynomial) | f(x) uniformly on [0, 1] for continuous f |
| lim_(n->inf) max_x \|f(x) - p_n(x)\| (Chebyshev interpolation, analytic f) | 0 geometrically fast |
| lim_(n->inf) max_x \|1/(1 + 25 x**2) - p_n(x)\| (equispaced interpolation, Runge) | +inf |
