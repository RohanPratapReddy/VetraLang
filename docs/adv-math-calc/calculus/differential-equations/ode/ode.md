Scope: Exhaustive catalog of ordinary differential equations (ODEs) and their general, particular, and singular solutions: existence/uniqueness (Picard-Lindelof, Peano), first-order (separable, linear, homogeneous, Bernoulli, Riccati, exact, Clairaut, Lagrange, Abel), second/higher-order linear, special-function/Sturm-Liouville ODEs (Bessel, Legendre, Hermite, Laguerre, Chebyshev, Airy, hypergeometric, Mathieu), linear/Floquet systems, nonlinear/chaotic/integrable (Duffing, Van der Pol, Lotka-Volterra, Lorenz, Painleve), singular perturbations (WKBJ, matched asymptotics), stochastic (SDEs), and fractional ODEs.

General vs Particular vs Singular Solution: n-th order ODE general solution has n independent constants C_1..C_n; IVP/BVP fixes particular solution; singular solution is an envelope not in the C-family
Picard-Lindelof (Cauchy-Lipschitz) Theorem: y' = f(x, y) continuous & Lipschitz in y near (x_0, y_0) => unique local solution
Peano Existence Theorem: f(x, y) continuous near (x_0, y_0) => at least one local solution (uniqueness may fail without Lipschitz)
Superposition Principle (Linear ODE): L(y) = 0 homogeneous => sum c_i*y_i solves L(y)=0; L(y) = g(x) => y = y_h + y_p
Wronskian & Abel's Identity: W(y_1..y_n)(x) = W(x_0) * exp(-int_(x_0..x) p_1(s) ds); W != 0 <=> linear independence
Reduction of Order: given y_1 of y'' + p(x)*y' + q(x)*y = 0, second solution y_2 = y_1 * int (exp(-int p dx) / y_1**2) dx
Exactness & Integrating Factor: M(x,y)dx + N(x,y)dy = 0 exact <=> dM/dy = dN/dx; else multiply by mu(x) = exp(int (M_y - N_x)/N dx)
Variation of Parameters (Lagrange): y_p = sum u_i(x)*y_i(x) where W*u' = (0, ..., 0, g(x))^T
Undetermined Coefficients: for constant-coeff L(D)y = P_m(x)*e**(r*x)*cos(w*x), ansatz multiplies by x**k (k = multiplicity of r + i*w)
Laplace Transform ODE Method: L(y^(n)) = s**n*Y(s) - sum_(j=0..n-1) s**(n-1-j)*y^(j)(0) reduces linear IVP to algebra
Power Series & Frobenius Method: ordinary point -> sum a_n*(x - x_0)**n; regular singular -> x**r * sum a_n*x**n via indicial r(r-1) + p_0*r + q_0 = 0 (3 root-difference cases)
Phase-Plane & Hartman-Grobman Linearization: x' = f(x) near hyperbolic equilibrium x_* behaves like x' = J_f(x_*)*(x - x_*)


ODE Table:

| ODE type / equation | general, particular & singular solutions |
|---|---|
| **First-Order ODEs (General & Singular)** | |
| Separable dy/dx = g(x)*h(y) | int dy/h(y) = int g(x) dx + C; plus singular/equilibrium roots h(y_*) = 0 |
| First-order linear y' + P(x)*y = Q(x) | y = (1/mu(x))*(int mu(x)*Q(x) dx + C), mu(x) = exp(int P(x) dx) |
| Homogeneous (degree 0) y' = F(y / x) | sub u = y/x => int du / (F(u) - u) = ln abs(x) + C; plus rays y = u_* * x where F(u_*) = u_* |
| Bernoulli y' + P(x)*y = Q(x)*y**n (n != 0, 1) | sub u = y**(1-n) => u' + (1-n)*P(x)*u = (1-n)*Q(x) (linear); plus trivial y = 0 (n > 0) |
| Riccati y' = q_0(x) + q_1(x)*y + q_2(x)*y**2 | given particular y_1: y = y_1 + 1/u (linear in u); or y = -u'/(q_2*u) => 2nd-order linear |
| Exact M(x,y)dx + N(x,y)dy = 0 | implicit Psi(x, y) = C where dPsi/dx = M, dPsi/dy = N |
| Clairaut y = x*y' + f(y') | general: y = C*x + f(C); singular envelope: x = -f'(p), y = f(p) - p*f'(p) |
| Lagrange / d'Alembert y = x*f(y') + g(y') | set p = y' => dx/dp + (f'(p)/(f(p) - p))*x = -g'(p)/(f(p) - p); singular rays f(p_*) = p_* |
| Non-Lipschitz Peano ODE y' = 3*y**(2/3), y(0) = 0 | particular y = x**3, trivial y = 0, plus piecewise delayed branches y = 0 (x<=a), (x-a)**3 (x>a) |
| Abel ODE (1st kind) y' = f_3*y**3 + f_2*y**2 + f_1*y + f_0 | reducible to canonical y' = y**3 + I(x) via Tschirnhaus/gauge transform; integrable for constant invariant |
| **Second-Order & Higher-Order Linear ODEs** | |
| Constant-coeff a*y'' + b*y' + c*y = 0 (D = b**2 - 4*a*c) | D>0: C_1*e**(r_1*x) + C_2*e**(r_2*x); D=0: (C_1 + C_2*x)*e**(r*x); D<0: e**(alpha*x)*(C_1*cos(beta*x) + C_2*sin(beta*x)) |
| Driven oscillator y'' + 2*zeta*w_0*y' + w_0**2*y = F_0*cos(w*t) | y_h (under/critical/overdamped) + particular A*cos(w*t - phi); resonance at zeta=0, w=w_0 => (F_0/(2*w_0))*t*sin(w_0*t) |
| Cauchy-Euler x**2*y'' + a*x*y' + b*y = 0 | r(r-1)+a*r+b=0: C_1*x**(r_1)+C_2*x**(r_2); repeated: (C_1+C_2*ln x)*x**r; complex: x**alpha*(C_1*cos(beta*ln x)+C_2*sin(beta*ln x)) |
| Missing y: F(x, y', y'') = 0 | sub p = y' => 1st-order F(x, p, p') = 0, then y = int p(x) dx + C_2 |
| Autonomous missing x: F(y, y', y'') = 0 | sub p = y', y'' = p*(dp/dy) => 1st-order in (y, p) |
| n-th order constant-coeff P(D)y = 0 | sum_j (sum_(k=0..m_j-1) C_(j,k)*x**k) * e**(r_j*x) over roots r_j of multiplicity m_j |
| **Classical Special-Function & Sturm-Liouville ODEs** | |
| Bessel x**2*y'' + x*y' + (x**2 - nu**2)*y = 0 | general: C_1*J_nu(x) + C_2*Y_nu(x) (or J_nu, J_(-nu) for non-integer nu) |
| Modified Bessel x**2*y'' + x*y' - (x**2 + nu**2)*y = 0 | general: C_1*I_nu(x) + C_2*K_nu(x) |
| Legendre (1 - x**2)*y'' - 2*x*y' + n*(n + 1)*y = 0 | general: C_1*P_n(x) + C_2*Q_n(x); bounded on [-1,1] for integer n>=0 => polynomial P_n(x) |
| Hermite y'' - 2*x*y' + 2*n*y = 0 | polynomial special solution H_n(x) = (-1)**n * e**(x**2) * d**n/dx**n (e**(-x**2)) |
| Laguerre x*y'' + (1 - x)*y' + n*y = 0 | polynomial special solution L_n(x) = (e**x / n!) * d**n/dx**n (x**n * e**(-x)) |
| Chebyshev (1 - x**2)*y'' - x*y' + n**2*y = 0 | T_n(x) = cos(n*acos(x)), U_n(x) = sin((n+1)*acos(x))/sin(acos(x)) |
| Airy y'' - x*y = 0 | general: C_1*Ai(x) + C_2*Bi(x) (oscillatory for x < 0, exponential for x > 0) |
| Gauss Hypergeometric x*(1-x)*y'' + (c-(a+b+1)*x)*y' - a*b*y = 0 | near x=0: C_1*_2F_1(a,b;c;x) + C_2*x**(1-c)*_2F_1(a-c+1,b-c+1;2-c;x) |
| Kummer Confluent Hypergeometric x*y'' + (c - x)*y' - a*y = 0 | general: C_1*M(a, c, x) + C_2*U(a, c, x) |
| Mathieu y'' + (a - 2*q*cos(2*x))*y = 0 | Mathieu functions ce_n(x,q), se_n(x,q); Floquet stability tongues |
| **Linear & Periodic Systems** | |
| Constant matrix system x' = A*x | x(t) = e**(A*t)*x_0 (Jordan blocks give t**k * e**(lambda*t) generalized eigenvectors) |
| Nonhomogeneous linear system x' = A(t)*x + g(t) | x(t) = Phi(t)*c + Phi(t)*int_(t_0..t) Phi(s)**(-1)*g(s) ds (fundamental matrix Phi) |
| Floquet periodic system x' = A(t)*x (A(t+T) = A(t)) | Phi(t) = P(t)*e**(B*t), P(t+T) = P(t); characteristic multipliers = eig(e**(B*T)) |

==================== NONLINEAR, INTEGRABLE, SINGULAR-PERTURBATION, STOCHASTIC, AND FRACTIONAL ODES ====================

Advanced ODE Theorems:

Sturm-Liouville Spectral & Oscillation Theorem: -(p*y')' + q*y = lambda*w*y on [a,b] => real simple eigenvalues lambda_0 < lambda_1 < ..., orthogonal eigenfunctions with n zeros
BVP Green's Function Construction: L y = f with homogeneous BCs => y(x) = int_(a..b) G(x, s)*f(s) ds; jump [dG/dx]_(x=s) = 1/p(s)
Painleve Property & Transcendents: movable singularities are at most poles => defines irreducible Painleve transcendents P_I..P_VI
Poincare-Bendixson Theorem: bounded 2D autonomous orbit with no equilibria approaches a closed periodic limit cycle (no chaos in 2D)
Lyapunov Direct Stability Method: V(x_*) = 0, V(x) > 0 => V'(x) <= 0 implies stability; V'(x) < 0 implies asymptotic stability
WKBJ (Liouville-Green) Asymptotics: eps**2 * y'' = Q(x)*y => y ~ Q(x)**(-1/4) * exp(+- (1/eps) * int sqrt(Q(s)) ds) away from turning points
Matched Asymptotic Expansions: singular perturbation eps*y'' + a(x)*y' + b(x)*y = 0 splits into outer solution + inner boundary layer (Prandtl matching)
Ito Stochastic Differential Equation (SDE): dX_t = mu(X_t,t)*dt + sigma(X_t,t)*dW_t; Ito's lemma df = (f_t + mu*f_x + (1/2)*sigma**2*f_xx)*dt + sigma*f_x*dW_t

Advanced ODE Table:

| nonlinear / generalized ODE | general, particular & special solutions |
|---|---|
| Logistic (Verhulst) y' = r*y*(1 - y/K) | general: K / (1 + A*e**(-r*t)); special equilibria y = 0 (unstable), y = K (stable) |
| Exact nonlinear pendulum theta'' + (g/L)*sin(theta) = 0 | Jacobi elliptic sn(w_0*t, k); separatrix homoclinic orbit theta = 4*atan(e**(w_0*t)) - pi |
| Duffing oscillator x'' + delta*x' + alpha*x + beta*x**3 = gamma*cos(w*t) | perturbation/harmonic balance; bistable hysteresis, period-doubling & chaos |
| Van der Pol x'' - mu*(1 - x**2)*x' + x = 0 | unique stable limit cycle (Lienard); relaxation oscillation for mu >> 1 |
| Lotka-Volterra x' = a*x - b*x*y, y' = d*x*y - c*y | conserved first integral H = d*x - c*ln x + b*y - a*ln y = C (closed periodic orbits) |
| Lorenz system x'=sigma*(y-x), y'=x*(rho-z)-y, z'=x*y-beta*z | pitchfork bifurcation; strange attractor with sensitive dependence (sigma=10, beta=8/3, rho=28) |
| Lane-Emden y'' + (2/x)*y' + y**n = 0, y(0)=1, y'(0)=0 | exact special solutions: n=0 -> 1 - x**2/6; n=1 -> sin(x)/x; n=5 -> (1 + x**2/3)**(-1/2) |
| Painleve I & II: y'' = 6*y**2 + t; y'' = 2*y**3 + t*y + alpha | irreducible meromorphic Painleve transcendents P_I, P_II (special rational/Airy solutions for integer alpha) |
| Geometric Brownian Motion dS_t = mu*S_t dt + sigma*S_t dW_t | S_t = S_0 * exp((mu - sigma**2/2)*t + sigma*W_t) (log-normal) |
| Ornstein-Uhlenbeck dX_t = -theta*(X_t - mu)*dt + sigma*dW_t | X_t = mu + (X_0 - mu)*e**(-theta*t) + sigma*int_(0..t) e**(-theta*(t-s)) dW_s |
| Fractional relaxation ^C D_t^alpha y + lambda*y = 0 (0<alpha<=1) | y(t) = y_0 * E_alpha(-lambda * t**alpha) (Mittag-Leffler function; recovers e**(-lambda*t) at alpha=1) |

==================== EXISTENCE, UNIQUENESS, CONTINUATION AND PARAMETER DEPENDENCE ====================

Existence and Uniqueness Rules:

Gronwall Inequality (differential form): u' <= beta(t)*u on [a,b] => u(t) <= u(a)*exp(int_(a..t) beta(s) ds)
Gronwall Inequality (integral form): u(t) <= alpha(t) + int_(a..t) beta(s)*u(s) ds, beta >= 0, u continuous => u(t) <= alpha(t) + int_(a..t) alpha(s)*beta(s)*exp(int_(s..t) beta(r) dr) ds
Gronwall Inequality (constant alpha): u(t) <= C + int_(a..t) beta(s)*u(s) ds with beta >= 0 => u(t) <= C*exp(int_(a..t) beta(s) ds)
Gronwall Inequality (Lipschitz uniqueness use): u(t) <= L*int_(a..t) u(s) ds, u >= 0 => u = 0 (uniqueness of IVP solutions under Lipschitz f)
Picard Iteration: y_(k+1)(x) = y_0 + int_(x_0..x) f(s, y_k(s)) ds converges uniformly on abs(x - x_0) <= h = min(a, b/M) (M = max abs f on rectangle) to the unique solution
Picard Error Bound: abs(y_k(x) - y(x)) <= (M/L)*(L*h)**(k+1)/(k+1)! * e**(L*h) (L = Lipschitz constant in y)
Banach Fixed Point Proof of Picard-Lindelof: the Picard operator is a contraction in the weighted norm sup e**(-2*L*abs(x - x_0))*abs(y(x)) on C[x_0 - h, x_0 + h]
Global Existence for Linear Growth: if abs(f(t, y)) <= a(t) + b(t)*abs(y) with a, b continuous on [t_0, T], solutions extend to all of [t_0, T]
Global Lipschitz Global Existence: f continuous and Lipschitz in y uniformly on [a,b] x R**n => unique solution exists on all of [a,b] for every initial value
Continuation (Extension) Theorem: maximal solution of y' = f(t,y), f locally Lipschitz on open D, leaves every compact subset of D as t -> t_max-
Blow-up Alternative: maximal interval (alpha, omega) with omega < inf => abs(y(t)) -> inf as t -> omega- (when D = I x R**n)
Osgood Uniqueness Criterion: abs(f(t,y1) - f(t,y2)) <= omega(abs(y1 - y2)) with omega(0) = 0 and int_(0..eps) ds/omega(s) = inf => uniqueness of IVP
Osgood Non-Lipschitz Example: y' = y*ln(1/y) (y > 0 small) satisfies Osgood condition, hence unique solution y(0)=0 is y = 0
Nagumo Uniqueness Criterion: abs(f(t,y1) - f(t,y2)) <= k*abs(y1 - y2)/(t - t_0) for t > t_0 with 0 < k < 1 => uniqueness of y' = f(t,y), y(t_0) = y_0 (forward in t)
Dependence on Initial Data: f locally Lipschitz => flow phi(t; t_0, y_0) is continuous in (t, t_0, y_0), abs(phi(t;y_0) - phi(t;y_1)) <= abs(y_0 - y_1)*e**(L*abs(t - t_0))
Smooth Dependence on Initial Data and Parameters: f in C**k in (t, y, mu) => solution y(t; t_0, y_0, mu) is C**k in all arguments
Variational Equation: z = d(phi)/d(y_0) solves z' = D_y f(t, phi(t))*z, z(t_0) = I
Parameter Sensitivity Equation: s = d(phi)/d(mu) solves s' = D_y f*s + D_mu f, s(t_0) = 0
Liouville Formula for Flow Jacobian: det(d(phi_t)/d(y_0)) = exp(int_(t_0..t) div f(s, phi(s)) ds); divergence-free f gives volume-preserving flow
Peano with Maximal Interval: for continuous f on open D, every IVP has a maximal solution; the set of solutions at a point is compact and connected (Kneser)
Kneser Theorem: the set of values at time t of all solutions of an IVP with continuous f is a compact connected set (continuum)
Comparison Theorem for ODEs: y' <= f(t, y), z' >= f(t, z), y(t_0) <= z(t_0), f Lipschitz in y => y(t) <= z(t) for t >= t_0
Maximal and Minimal Solutions: continuous f => IVP has a minimal and a maximal solution on a common interval; they bound all other solutions
Lipschitz Continuity Test: f in C**1 in y on a convex set with abs(D_y f) <= L => f is Lipschitz in y with constant L (mean value inequality)
Differential Inequality Escape Time: y' >= y**p (p > 1), y(0) = y_0 > 0 => blow-up at T <= y_0**(1-p)/(p - 1)
Periodic Solution Uniqueness: autonomous y' = f(y) in R**1, f locally Lipschitz => every bounded solution is monotone and converges to an equilibrium (no periodic orbits)
Autonomous Time Translation: if y(t) solves y' = f(y) then y(t + c) solves it too; trajectories in phase space never cross (uniqueness)
Non-Autonomous to Autonomous Reduction: y' = f(t, y) is equivalent to the autonomous system (y, tau)' = (f(tau, y), 1)
Higher-Order to First-Order Reduction: y**(n) = F(t, y, ..., y**(n-1)) <=> Y' = (Y_2, ..., Y_n, F(t, Y_1..Y_n)) with Y_k = y**(k-1)

First-Order ODE Extended Table:

| first-order ODE | solution method and result |
|---|---|
| **Elementary Closed Forms** | |
| y' = a*y (a constant) | y = C*e**(a*x); half-life/doubling time ln(2)/abs(a) |
| y' = a*y + b (a != 0) | y = C*e**(a*x) - b/a; equilibrium -b/a |
| y' = f(x) | y = int f(x) dx + C (quadrature) |
| y' = f(y) (autonomous) | x = int dy/f(y) + C; equilibria f(y_*) = 0; y monotone between equilibria |
| y' = x*y | y = C*e**(x**2/2) |
| y' = -x/y | y**2 + x**2 = C (circles) |
| y' = y**2 | y = -1/(x + C), plus y = 0; finite-time blow-up at x = -C |
| y' = y**2 + 1 | y = tan(x + C), blow-up at x + C = pi/2 + k*pi |
| y' = 1 - y**2 | y = tanh(x + C) (abs(y)<1), coth(x + C) (abs(y)>1), y = +-1 equilibria |
| y' = y*(1 - y) | y = 1/(1 + C*e**(-x)); equilibria 0 (unstable) and 1 (stable) |
| y' = sqrt(y) (y >= 0) | y = (x + C)**2/4 for x + C >= 0; also y = 0; nonunique at y = 0 |
| y' = y**(1/3) | y = (2*(x + C)/3)**(3/2) for x + C >= 0; also y = 0; nonunique at y = 0 |
| y' = abs(y) | y = C*e**x (C > 0 branch y>0), y = C*e**(-x) (C < 0 branch y<0); y(0) = 0 gives only y = 0 (f Lipschitz) |
| y' = e**(x + y) | -e**(-y) = e**x + C |
| y' = sin(x)*cos(y) | ln abs(sec(y) + tan(y)) = -cos(x) + C |
| y' = (1 + y**2)/(1 + x**2) | y = tan(atan(x) + C) = (x + c)/(1 - c*x) |
| y' = (x + y)**2 | sub v = x + y: y = -x + tan(x + C) |
| y' = (x + y + 1)**2 | sub v = x + y + 1: y = -x - 1 + tan(x + C) |
| y' = f(a*x + b*y + c) | sub v = a*x + b*y + c => v' = a + b*f(v) (separable) |
| y' = (x - y + 1)/(x + y - 3) | linear-fractional: shift (x, y) = (1 + X, 2 + Y) reaches homogeneous (X - Y)/(X + Y) |
| **Linear and Reducible-to-Linear** | |
| y' + y/x = g(x) | (x*y)' = x*g(x) => y = (1/x)*(int x*g dx + C) |
| y' + 2*x*y = x | y = 1/2 + C*e**(-x**2) |
| y' - y = e**(2*x) | y = e**(2*x) + C*e**x |
| y' + y = sin(x) | y = (sin(x) - cos(x))/2 + C*e**(-x) |
| y' + y = x | y = x - 1 + C*e**(-x) |
| x*y' + y = x**2 (x != 0) | y = x**2/3 + C/x |
| y' + a*y = b*e**(c*x) (c != -a) | y = b*e**(c*x)/(a + c) + C*e**(-a*x) |
| y' + a*y = b*e**(-a*x) | y = (b*x + C)*e**(-a*x) (resonance) |
| y' + a*y = cos(w*x) | y = (a*cos(w*x) + w*sin(w*x))/(a**2 + w**2) + C*e**(-a*x) |
| y' + a*y = sin(w*x) | y = (a*sin(w*x) - w*cos(w*x))/(a**2 + w**2) + C*e**(-a*x) |
| y' + P(x)*y = Q(x), y(x_0) = y_0 | y = e**(-int_(x_0..x) P)*(y_0 + int_(x_0..x) Q(s)*e**(int_(x_0..s) P) ds) |
| Linear with delta forcing y' + a*y = delta(x - x_0) | y = e**(-a*(x - x_0))*H(x - x_0) (jump 1 at x_0) |
| y' = y/(x + y**2) | treat x as unknown: dx/dy = x/y + y => x = y**2 + C*y |
| (y**2 - x)*y' = 1 | x as unknown: dx/dy + x = y**2 => x = y**2 - 2*y + 2 + C*e**(-y) |
| y' = 1/(x*cos(y) + sin(2*y)) | dx/dy = x*cos(y) + sin(2*y) linear in x: x = C*e**(sin y) - 2*(1 + sin(y)) |
| **Bernoulli Instances** | |
| y' + y = y**2 | y = 1/(1 + C*e**x), plus y = 0 |
| y' - y = x*y**2 | u = 1/y: u' + u = -x => y = 1/(C*e**(-x) - x + 1) |
| y' + y/x = x*y**2 | y = 1/(C*x - x**2) (u = 1/y: u' - u/x = -x), plus y = 0 |
| y' = y + y**3 | y**(-2) = C*e**(-2*x) - 1 |
| y' + y = y**(1/2) | u = sqrt(y): y = (1 + C*e**(-x/2))**2, plus y = 0 |
| y' = r*y - s*y**n | u = y**(1-n): y**(1-n) = s/r + C*e**((1-n)*r*x) (r != 0, n != 1) |
| Verhulst-Gompertz y' = r*y*ln(K/y) | y = K*exp(-C*e**(-r*t)); u = ln(y) linear |
| Theta-logistic y' = r*y*(1 - (y/K)**theta) | y = K*(1 + C*e**(-r*theta*t))**(-1/theta) |
| Monod-type y' = a*y - b*y**(3/2) | u = y**(-1/2): y**(-1/2) = (b/a) + C*e**(-a*t/2) |
| **Riccati Instances** | |
| y' = y**2 - x**2 + 1 | particular y = x; general y = x + 1/(u) with u' = -2*x*u - 1 |
| y' = y**2 - 2*x*y + x**2 + 1 | particular y = x; general y = x + 1/(C - x) |
| y' = y**2 + a*y + b (constant) | roots r_1, r_2 of r**2 + a*r + b: (y - r_1)/(y - r_2) = C*e**((r_1 - r_2)*x) when r_1 != r_2 |
| x**2*y' + x*y + x**2*y**2 = 1 | particular y = 1/x; general y = 1/x + 1/u (u linear first-order) |
| Riccati with constant-ratio cross ratio | four solutions y_1..y_4 have constant cross-ratio (y_1 - y_3)(y_2 - y_4)/((y_1 - y_4)(y_2 - y_3)) |
| y' + y**2 = q(x) | y = u'/u where u'' = q(x)*u (linearization) |
| y' = y**2 + 1/(4*x**2) | y = -u'/u with u'' + u/(4*x**2) = 0 => u = sqrt(x)*(C_1 + C_2*ln x) (x > 0) |
| Riccati to Schrodinger y' = -y**2 + (V(x) - E) | y = u'/u where -u'' + V*u = E*u |
| Riccati 2nd-order link y' = q_0 + q_1*y + q_2*y**2 | y = -u'/(q_2*u), u'' - (q_1 + q_2'/q_2)*u' + q_0*q_2*u = 0 |
| **Exact and Integrating Factors** | |
| (2*x*y + 3)dx + (x**2 - 1)dy = 0 | exact: x**2*y + 3*x - y = C |
| (y*cos(x) + 2*x*e**y)dx + (sin(x) + x**2*e**y - 1)dy = 0 | exact: y*sin(x) + x**2*e**y - y = C |
| y dx - x dy = 0 | mu = 1/x**2 gives -d(y/x) = 0 => y = C*x |
| x dy - y dx: integrating factors | 1/x**2 => d(y/x); 1/y**2 => -d(x/y); 1/(x*y) => d(ln(y/x)); 1/(x**2 + y**2) => d(atan(y/x)) |
| x dy + y dx | d(x*y); mu = 1/(x*y) => d(ln(x*y)) |
| x dx + y dy | d((x**2 + y**2)/2); mu = 1/(x**2 + y**2) => d(ln(x**2 + y**2)/2) |
| Integrating factor mu(y) | (N_x - M_y)/M a function of y alone only => mu = exp(int (N_x - M_y)/M dy) |
| Integrating factor mu(x*y) | (N_x - M_y)/(x*M - y*N) function of z = x*y only => mu = exp(int that dz) |
| Integrating factor mu(x + y) | (M_y - N_x)/(N - M) function of z = x + y only => mu = exp(int that dz) |
| Integrating factor mu(x**2 + y**2) | (M_y - N_x)/(2*(x*N - y*M)) function of z = x**2 + y**2 only => mu = exp(int that dz) |
| Euler Homogeneity Integrating Factor | M dx + N dy = 0 with M, N homogeneous of equal degree, x*M + y*N != 0 => mu = 1/(x*M + y*N) |
| Separable Integrating Factor | M = y*f(x*y), N = x*g(x*y) with f != g => mu = 1/(x*M - y*N) |
| Exactness via potential | exact form Psi = int M dx + h(y), h' = N - d/dy int M dx |
| Existence of integrating factor | for C**1 coefficients M, N not both zero, M dx + N dy = 0 has an integrating factor locally (not necessarily elementary) |
| (3*x**2*y + y**2)dx + (x**3 + 2*x*y)dy = 0 | exact: x**3*y + x*y**2 = C |
| (x**2 + y**2 + x)dx + x*y dy = 0 | (M_y - N_x)/N = 1/x => mu = x; x**4/4 + x**2*y**2/2 + x**3/3 = C |
| **Homogeneous and Linear-Fractional** | |
| y' = (x + y)/x | y = x*(ln abs(x) + C) |
| y' = (x**2 + y**2)/(x*y) | y**2 = x**2*(2*ln abs(x) + C) |
| y' = (x - y)/(x + y) | x**2 - 2*x*y - y**2 = C |
| y' = (x + y)/(x - y) | ln(sqrt(x**2 + y**2)) = atan(y/x) + C (polar: r = C*e**theta) |
| y' = y/x + tan(y/x) | sin(y/x) = C*x |
| y' = y/x + (y/x)**2 | y = -x/(ln abs(x) + C), plus y = 0 |
| y' = (a_1*x + b_1*y + c_1)/(a_2*x + b_2*y + c_2), determinant != 0 | translate to intersection point of the two lines, then homogeneous |
| same with a_1*b_2 - a_2*b_1 = 0 | sub v = a_1*x + b_1*y => separable |
| Isobaric (weighted homogeneous) y' = x**(k-1)*F(y/x**k) | sub y = x**k * u => separable |
| Polar form of x dx + y dy = F*(x dy - y dx) | in r, theta: r' = F(theta)*r type separable equation |
| **Orthogonal Trajectories and Families** | |
| Orthogonal trajectory rule | F(x, y, y') = 0 family; orthogonal: replace y' by -1/y' |
| Family y = C*x | orthogonal: x**2 + y**2 = C |
| Family x**2 + y**2 = C | orthogonal: y = K*x |
| Family y = C*x**2 | orthogonal: x**2 + 2*y**2 = K |
| Family x*y = C | orthogonal: x**2 - y**2 = K |
| Family y**2 = 4*a*x (parabolas) | orthogonal: 2*x**2 + y**2 = K (ellipses) |
| Confocal conics x**2/(a**2 + C) + y**2/(b**2 + C) = 1 | family (parameter C) is self-orthogonal: each orthogonal trajectory is again a confocal conic |
| Isogonal trajectories at angle alpha | replace y' by (y' - tan(alpha))/(1 + y'*tan(alpha)) |
| Logarithmic spirals r = C*e**(k*theta) | cut radii at constant angle atan(1/k); orthogonal family r = K*e**(-k*theta) |
| Polar orthogonal trajectories | F(r, theta, dr/dtheta) = 0 => orthogonal: replace dr/dtheta by -r**2/(dr/dtheta) |
| Cardioid family r = a*(1 + cos(theta)) | orthogonal family r = b*(1 - cos(theta)) |
| **Clairaut, Lagrange, Implicit, Singular** | |
| y = x*y' + (y')**2 | general y = C*x + C**2; singular y = -x**2/4 (envelope) |
| y = x*y' + 1/y' | general y = C*x + 1/C; singular y**2 = 4*x |
| y = x*y' + sqrt(1 + y'**2) | general y = C*x + sqrt(1 + C**2); singular x**2 + y**2 = 1 (unit circle envelope) |
| y = x*y' - (y')**3 | general y = C*x - C**3; singular 27*y**2 = 4*x**3 |
| Clairaut y = x*y' + f(y') method | differentiate: (x + f'(p))*p' = 0; p' = 0 gives lines, x = -f'(p) gives singular envelope |
| Clairaut singular solution (is envelope) | exists when f'' != 0; envelope is the Legendre transform of f |
| Generalized Clairaut F(x*y' - y, y') = 0 | y = C*x - phi(C) where F(phi(C), C) = 0 |
| Lagrange y = 2*x*y' + (y')**2 | p = y': dx/dp = -2*x/p - 2 => x = -2*p/3 + C/p**2, y = 2*x*p + p**2 (parametric) |
| Lagrange y = x*(1 + y') + (y')**2 | f(p) = 1 + p, f(p) - p = 1 never zero: no singular rays; parametric solution via dx/dp + x = -2*p |
| y = x*y' + f(y') extended (Legendre) | Legendre transform: general line family C*x + f(C), and its envelope f*(x) |
| (y')**2 - y**2 = 0 | y = C*e**x or y = C*e**(-x) (factor into y' = +-y) |
| (y')**2 - 5*y' + 6 = 0 | y' = 2 or 3: y = 2*x + C or y = 3*x + C |
| (y')**2 = y | y = (x + C)**2/4, plus singular y = 0 |
| y'**2 = 4*y**3 | y = 1/(x + C)**2, plus singular y = 0 |
| y'**2 = 1 - y**2 | y = sin(x + C), singular y = +-1 (not obtained from C) |
| y'**2 = y*(1 - y) | y = sin**2((x + C)/2); y = 0 and y = 1 singular |
| Discriminant curve test | for F(x,y,p) = 0 the p-discriminant {F = 0, F_p = 0} yields candidates; envelope must also satisfy the ODE |
| Singular vs envelope vs cusp/tac locus | p-discriminant locus may be envelope (singular solution), cusp locus, or tac locus; only the envelope is a solution |
| Method of differentiation for y = f(x, y') | p = y' => p = f_x + f_p*p' reducing order in (x, p) |
| Method of differentiation for x = f(y, y') | dx/dy = 1/p = f_y + f_p*dp/dy |
| **Phase Line and Autonomous Dynamics** | |
| Phase-line stability | y' = f(y): equilibrium y_* stable if f'(y_*) < 0, unstable if f'(y_*) > 0; semi-stable if f changes no sign |
| Saddle-node scalar y' = r + y**2 | equilibria y = +-sqrt(-r) for r < 0, none for r > 0; blow-up solutions |
| Transcritical scalar y' = r*y - y**2 | equilibria 0 and r, exchange stability at r = 0 |
| Pitchfork scalar y' = r*y - y**3 | supercritical: equilibria 0 and +-sqrt(r) (r > 0) |
| Time to reach y from y_0 | T = int_(y_0..y) ds/f(s) if f has no zero between y_0 and y; infinite if an equilibrium lies in between |
| Equilibria cannot be reached in finite time | f Lipschitz near y_* => solutions approach y_* only as t -> inf |

==================== SECOND-ORDER AND HIGHER-ORDER LINEAR THEORY ====================

Linear ODE Rules:

Linear Constant-Coefficient Root Cases: a*y'' + b*y' + c*y = 0 with r = (-b +- sqrt(b**2 - 4*a*c))/(2*a); distinct real, repeated real, complex pair give the three solution shapes
Characteristic Polynomial: y = e**(r*x) solves P(D)y = 0 iff P(r) = 0, D = d/dx
Annihilator Method: if Q(D) annihilates g then Q(D)P(D)y = 0 contains the particular solution of P(D)y = g
Exponential Shift Theorem: P(D)(e**(a*x)*f(x)) = e**(a*x)*P(D + a)f(x)
Operator Inverse on Exponentials: P(D)y = e**(a*x) with P(a) != 0 => y_p = e**(a*x)/P(a); if a is a root of multiplicity m, y_p = x**m*e**(a*x)/P**(m)(a)
Operator Inverse on Sines/Cosines: P(D)y = cos(w*x) => y_p = Re(e**(i*w*x)/P(i*w)) if P(i*w) != 0
Operator Inverse on Polynomials: P(D)y = x**m with P(0) != 0 => y_p = (1/P(D)) x**m expanded as a power series in D truncated at D**m
Wronskian Definition (n=2): W(y_1, y_2) = y_1*y_2' - y_1'*y_2
Wronskian Dichotomy: solutions of the same linear homogeneous ODE with continuous coefficients have W identically zero or never zero
Abel's Identity (2nd order): y'' + p*y' + q*y = 0 => W(x) = W(x_0)*exp(-int_(x_0..x) p(s) ds)
Abel's Identity (n-th order): y**(n) + p_1*y**(n-1) + ... = 0 => W' = -p_1*W
Wronskian of Functions Not Solving a Common ODE: W = 0 on an interval does not imply linear dependence (example y_1 = x**3, y_2 = abs(x)**3 on R)
Second Solution from Wronskian: y_2 = y_1*int W/y_1**2 dx with W = exp(-int p dx)
Variation of Parameters (2nd order): y_p = -y_1*int y_2*g/W dx + y_2*int y_1*g/W dx for y'' + p*y' + q*y = g
Variation of Parameters Green Form: y_p(x) = int_(x_0..x) [y_1(s)*y_2(x) - y_1(x)*y_2(s)]/W(s) * g(s) ds, satisfying y_p(x_0) = y_p'(x_0) = 0
Initial-Value Green Function: G(x, s) = (y_1(s)*y_2(x) - y_1(x)*y_2(s))/W(s) for x >= s, zero otherwise (causal)
Reduction to Normal Form: y'' + p*y' + q*y = 0 with y = u*exp(-(1/2)*int p) gives u'' + (q - p'/2 - p**2/4)*u = 0
Liouville Transformation: (p*y')' + q*y = lambda*w*y with t = int sqrt(w/p) dx and y = (w*p)**(-1/4)*u gives u_tt + (lambda - Q(t))*u = 0
Sturm Separation Theorem: zeros of two independent solutions of y'' + q*y = 0 interlace
Sturm Comparison Theorem: y'' + q_1*y = 0, z'' + q_2*z = 0, q_2 >= q_1, q_2 != q_1 => between two zeros of y there is a zero of z
Sturm Oscillation by Constants: y'' + q*y = 0 with q >= m**2 > 0 => zeros separated by at most pi/m
Lyapunov Inequality: if y'' + q*y = 0 has a nontrivial solution with y(a) = y(b) = 0 then int_a^b abs(q) ds > 4/(b - a)
Kneser Oscillation Criterion: y'' + q*y = 0 on [1, inf): limsup x**2*q(x) < 1/4 => nonoscillatory; liminf x**2*q(x) > 1/4 => oscillatory
Wintner Oscillation Criterion: lim_(t->inf) (1/t)*int_1^t int_1^s q(r) dr ds = +inf => y'' + q*y = 0 oscillatory (int_1^inf q = inf alone is not sufficient in general)
Prufer Transformation: y = r*sin(theta), p*y' = r*cos(theta) for (p*y')' + q*y = 0 gives theta' = cos**2(theta)/p + q*sin**2(theta), counts zeros through theta
Riccati Link of Oscillation: y'' + q*y = 0 with w = y'/y gives w' + w**2 + q = 0; blow-up of w corresponds to zeros of y
Zeros Count for Airy-type: y'' + x*y = 0 has infinitely many positive zeros, spacing ~ pi/sqrt(x)
Reduction of Order (general n): known solution y_1 of a linear n-th order ODE; sub y = y_1*v, then v' satisfies a linear ODE of order n - 1
Cauchy-Euler n-th order: x**n*y**(n) + ... + a_0*y = 0 under x = e**t becomes constant-coefficient ODE
Legendre Linear Substitution: (a*x + b)**2*y'' + A*(a*x + b)*y' + B*y = 0 reduces by a*x + b = e**t to constant coefficients
Euler Operator: x*d/dx maps x**r to r*x**r, so x**n*D**n = theta*(theta - 1)...(theta - n + 1) with theta = x*d/dx
Self-Adjoint Form: y'' + p*y' + q*y = 0 multiplied by mu = exp(int p) is (mu*y')' + mu*q*y = 0
Lagrange Identity: u*L[v] - v*L[u] = d/dx[p*(u*v' - u'*v)] for L = d/dx(p*d/dx) + q
Green's Identity: int_a^b (u*L[v] - v*L[u]) dx = [p*(u*v' - u'*v)]_a^b
Exact Linear Second-Order ODE: a_2*y'' + a_1*y' + a_0*y = 0 is exact iff a_2'' - a_1' + a_0 = 0, then (a_2*y' + (a_1 - a_2')*y)' = 0
Adjoint ODE: L*[v] = (a_2*v)'' - (a_1*v)' + a_0*v; L is self-adjoint iff a_2' = a_1
Integrating Factor of Linear Second-Order ODE: mu solves the adjoint equation L*[mu] = 0
Dimension of Solution Space: n-th order linear homogeneous ODE with continuous coefficients has solution space of dimension n
Existence on Whole Interval: linear ODE with continuous coefficients on interval I has unique solution on all of I for any IVP

Second-Order Linear Table:

| equation | general solution / key result |
|---|---|
| **Constant Coefficients** | |
| y'' + y = 0 | C_1*cos(x) + C_2*sin(x) |
| y'' - y = 0 | C_1*e**x + C_2*e**(-x) = A*cosh(x) + B*sinh(x) |
| y'' + k**2*y = 0 | C_1*cos(k*x) + C_2*sin(k*x) |
| y'' - k**2*y = 0 | C_1*cosh(k*x) + C_2*sinh(k*x) |
| y'' = 0 | C_1 + C_2*x |
| y'' + 2*y' + y = 0 | (C_1 + C_2*x)*e**(-x) |
| y'' - 2*y' + 5*y = 0 | e**x*(C_1*cos(2*x) + C_2*sin(2*x)) |
| y'' - 3*y' + 2*y = 0 | C_1*e**x + C_2*e**(2*x) |
| y'' + 2*a*y' + b*y = 0 | e**(-a*x)*(C_1*e**(sqrt(a**2 - b)*x) + C_2*e**(-sqrt(a**2 - b)*x)) |
| y''' - y = 0 | C_1*e**x + e**(-x/2)*(C_2*cos(sqrt(3)*x/2) + C_3*sin(sqrt(3)*x/2)) |
| y''' + y = 0 | C_1*e**(-x) + e**(x/2)*(C_2*cos(sqrt(3)*x/2) + C_3*sin(sqrt(3)*x/2)) |
| y'''' - y = 0 | C_1*e**x + C_2*e**(-x) + C_3*cos(x) + C_4*sin(x) |
| y'''' + y = 0 | e**(x/sqrt(2))*(A*cos(x/sqrt(2)) + B*sin(x/sqrt(2))) + e**(-x/sqrt(2))*(C*cos(x/sqrt(2)) + D*sin(x/sqrt(2))) |
| y'''' + 4*y = 0 | e**x*(C_1*cos(x) + C_2*sin(x)) + e**(-x)*(C_3*cos(x) + C_4*sin(x)) |
| y**(4) + 2*y'' + y = 0 | (C_1 + C_2*x)*cos(x) + (C_3 + C_4*x)*sin(x) |
| y**(n) = 0 | polynomial of degree <= n - 1 |
| y**(n) - y = 0 | sum_(k=0..n-1) C_k*exp(w_k*x), w_k = e**(2*pi*i*k/n) (n-th roots of unity) |
| (D - a)**m y = 0 | e**(a*x)*(C_0 + C_1*x + ... + C_(m-1)*x**(m-1)) |
| y'' + 2*y' + 5*y = 0 | e**(-x)*(C_1*cos(2*x) + C_2*sin(2*x)) (underdamped) |
| y'' + 4*y' + 4*y = 0 | (C_1 + C_2*x)*e**(-2*x) (critically damped) |
| y'' + 5*y' + 4*y = 0 | C_1*e**(-x) + C_2*e**(-4*x) (overdamped) |
| **Undetermined Coefficients Table** | |
| Forcing g = P_m(x) (polynomial degree m) | y_p = x**s*Q_m(x), s = multiplicity of root 0 of the characteristic polynomial |
| Forcing g = P_m(x)*e**(a*x) | y_p = x**s*Q_m(x)*e**(a*x), s = multiplicity of a as root |
| Forcing g = e**(a*x)*(P(x)*cos(b*x) + R(x)*sin(b*x)) | y_p = x**s*e**(a*x)*(Q_1(x)*cos(b*x) + Q_2(x)*sin(b*x)), deg Q_i = max(deg P, deg R), s = multiplicity of a + i*b |
| y'' + y = x**2 | y_p = x**2 - 2 |
| y'' - y = e**x | y_p = (x/2)*e**x |
| y'' + y = sin(x) | y_p = -(x/2)*cos(x) |
| y'' + y = cos(x) | y_p = (x/2)*sin(x) |
| y'' + 4*y = sin(2*x) | y_p = -(x/4)*cos(2*x) |
| y'' + 3*y' + 2*y = e**(-x) | y_p = x*e**(-x) |
| y'' - 2*y' + y = e**x | y_p = (x**2/2)*e**x |
| y'' + y' = x | y_p = x**2/2 - x |
| y'' - 4*y = x*e**(2*x) | y_p = e**(2*x)*(x**2/8 - x/16) |
| y'' + 2*y' + 2*y = e**(-x)*cos(x) | y_p = (x/2)*e**(-x)*sin(x) |
| y'' + w**2*y = cos(w*x) | y_p = (x/(2*w))*sin(w*x) (resonance) |
| y'' + w_0**2*y = cos(w*x), w != w_0 | y_p = cos(w*x)/(w_0**2 - w**2) |
| y'' + w_0**2*y = cos(w*x), y(0) = y'(0) = 0 (beats) | y = (cos(w*x) - cos(w_0*x))/(w_0**2 - w**2) = (2/(w_0**2 - w**2))*sin((w_0 + w)*x/2)*sin((w_0 - w)*x/2) |
| y'' + y = sec(x) (variation of parameters) | y_p = cos(x)*ln(cos(x)) + x*sin(x), abs(x) < pi/2 |
| y'' + y = tan(x) | y_p = -cos(x)*ln(sec(x) + tan(x)), abs(x) < pi/2 |
| y'' + y = csc(x) | y_p = -x*cos(x) + sin(x)*ln(sin(x)), 0 < x < pi |
| y'' - y = 1/x | y_p = (1/2)*(e**x*int e**(-s)/s ds - e**(-x)*int e**s/s ds), via exponential integrals |
| y'' - 2*y' + y = e**x/x | y_p = x*e**x*ln(x) - x*e**x (x > 0) |
| y'' + 2*y' + y = e**(-x)*ln(x) | y_p = e**(-x)*((x**2/2)*ln(x) - (3/4)*x**2) (x > 0) |
| **Euler-Cauchy and Reducible Equations** | |
| x**2*y'' - 2*y = 0 | C_1*x**2 + C_2/x (x > 0) |
| x**2*y'' + x*y' + y = 0 | C_1*cos(ln x) + C_2*sin(ln x) |
| x**2*y'' - x*y' + y = 0 | (C_1 + C_2*ln x)*x |
| x**2*y'' + x*y' - n**2*y = 0 | C_1*x**n + C_2*x**(-n) (n != 0); n = 0: C_1 + C_2*ln x |
| x**2*y'' + 3*x*y' + y = 0 | (C_1 + C_2*ln x)/x |
| x**3*y''' + 3*x**2*y'' + x*y' = 0 | C_1 + C_2*ln x + C_3*(ln x)**2 |
| x**2*y'' + a*x*y' + b*y = x**m (non-resonant) | y_p = x**m/(m*(m-1) + a*m + b) if denominator != 0 |
| (a*x + b)**2*y'' + A*(a*x + b)*y' + B*y = 0 | sub a*x + b = e**t, constant coefficients |
| y'' = f(y) (conservative) | (1/2)*y'**2 - int f dy = E; x = int dy/sqrt(2*E + 2*F(y)), F' = f |
| y'' = f(y') (missing x, y) | p = y': x = int dp/f(p) + C_1, y = int p dx |
| y'' = f(x) | y = int int f + C_1*x + C_2 |
| y'' = 2*y**3 | first integral y'**2 = y**4 + C |
| y'' = e**y | first integral y'**2 = 2*e**y + C (quadrature x = int dy/sqrt(2*e**y + C)) |
| y'' + y'**2 = 0 | y = ln(x + C_1) + C_2 |
| y'' = y'**2/y | y = C_2*e**(C_1*x) (or y = const) |
| x*y'' = y' | y = C_1*x**2 + C_2 |
| x*y'' + y' = 0 | y = C_1*ln x + C_2 |
| y*y'' = y'**2 | y = C_2*e**(C_1*x) (or y = const) |
| y*y'' + y'**2 = 0 | y**2 = C_1*x + C_2 |
| y'' = (1 + y'**2)**(3/2)/R | constant curvature 1/R: circle (x - a)**2 + (y - b)**2 = R**2 (branch y'' > 0 lower arc of circle) |
| Catenary y'' = (1/a)*sqrt(1 + y'**2) | y = a*cosh((x - c)/a) + b |
| Brachistochrone (1 + y'**2)*y = 2*R | cycloid x = R*(t - sin t), y = R*(1 - cos t) |
| Homogeneous in y: F(x, y, y', y'') with F(x, k*y, k*y', k*y'') = k**m*F | sub y = exp(int u dx) gives a first-order equation (Riccati-type) for u |
| Equidimensional in x: F(k*x, y, y'/k, y''/k**2) = F | sub x = e**t, then missing t |
| Scale-invariant (Emden-Fowler type) y'' = A*x**n*y**m | scaling group x -> a*x, y -> a**((n+2)/(1-m))*y: reduces order by Lie method |

==================== LINEAR SYSTEMS, MATRIX EXPONENTIAL, FLOQUET AND PHASE PORTRAITS ====================

Linear System Rules:

Matrix Exponential Definition: e**(A*t) = sum_(k=0..inf) (A*t)**k/k!, converges for all square A; d/dt e**(A*t) = A*e**(A*t)
Matrix Exponential Properties: e**(A+B) = e**A*e**B if A*B = B*A; (e**A)**(-1) = e**(-A); e**(P*A*P**(-1)) = P*e**A*P**(-1)
Determinant of Exponential (Liouville/Jacobi): det(e**A) = e**(tr A)
Spectral Mapping: eigenvalues of e**A are e**(lambda_i) with the same algebraic multiplicities
Exponential Norm Bound: norm(e**(A*t)) <= e**(mu(A)*t), mu(A) = lambda_max((A + A**T)/2) (logarithmic norm), t >= 0
Spectral Abscissa Growth: norm(e**(A*t)) <= C*(1 + t)**(m-1)*e**(alpha*t), alpha = max Re(lambda), m = largest Jordan block size on the axis alpha
Jordan Block Exponential: J = lambda*I + N (N nilpotent, size m) => e**(J*t) = e**(lambda*t)*sum_(k=0..m-1) N**k*t**k/k!
Eigen-Method for x' = A*x: each eigenpair (lambda, v) gives solution e**(lambda*t)*v; n independent eigenvectors give a fundamental set
Complex Eigenpair Real Solutions: lambda = a + i*b, v = u + i*w => e**(a*t)*(u*cos(b*t) - w*sin(b*t)) and e**(a*t)*(u*sin(b*t) + w*cos(b*t))
Generalized Eigenvector Solutions: (A - lambda*I)v_2 = v_1 => solutions e**(lambda*t)*v_1 and e**(lambda*t)*(t*v_1 + v_2)
Cayley-Hamilton Exponential: e**(A*t) = sum_(k=0..n-1) c_k(t)*A**k with c_k solving the scalar ODE p(D)c = 0 (p = char. polynomial) and c_k**(j)(0) = delta_(jk)
Putzer Algorithm: e**(A*t) = sum_(k=0..n-1) r_(k+1)(t)*P_k with P_0 = I, P_k = prod_(j<=k)(A - lambda_j*I); r_1' = lambda_1*r_1, r_(k+1)' = lambda_(k+1)*r_(k+1) + r_k, r_1(0) = 1, r_k(0) = 0
Lagrange-Sylvester Interpolation: for diagonalizable A, e**(A*t) = sum_i e**(lambda_i*t)*prod_(j != i)(A - lambda_j*I)/(lambda_i - lambda_j)
Resolvent Formula: e**(A*t) = (1/(2*pi*i)) contour_integral e**(z*t)*(z*I - A)**(-1) dz around the spectrum
Laplace Resolvent: L{e**(A*t)}(s) = (s*I - A)**(-1) for Re(s) > max Re(lambda)
Fundamental Matrix: Phi' = A(t)*Phi with det Phi != 0; any other fundamental matrix is Phi*C (C constant invertible)
Liouville's Formula for Systems: det Phi(t) = det Phi(t_0)*exp(int_(t_0..t) tr A(s) ds)
Transition Matrix Properties: Phi(t, s) = Phi(t)*Phi(s)**(-1); Phi(t, s)*Phi(s, r) = Phi(t, r); d/dt Phi(t, s) = A(t)*Phi(t, s)
Peano-Baker Series: Phi(t, s) = I + int_s^t A(r_1) dr_1 + int_s^t A(r_1) int_s^(r_1) A(r_2) dr_2 dr_1 + ...
Magnus Expansion: Phi(t) = exp(Omega(t)), Omega = int A + (1/2) int_0^t int_0^(s_1) [A(s_1), A(s_2)] ds_2 ds_1 + ...
Commuting Coefficient Case: if A(t)*A(s) = A(s)*A(t) for all t, s then Phi(t) = exp(int_0^t A(s) ds)
Variation of Constants (Duhamel): x' = A*x + g(t), x(t_0) = x_0 => x(t) = e**(A*(t - t_0))*x_0 + int_(t_0..t) e**(A*(t - s))*g(s) ds
Adjoint System: y' = -A(t)**T*y has fundamental matrix (Phi**T)**(-1); y**T*x is constant along solutions of both
Reduction of Systems to Scalar ODE: x' = A*x with cyclic vector => x_1 solves the scalar ODE given by the characteristic polynomial of A
Companion Matrix: y**(n) + a_(n-1)*y**(n-1) + ... + a_0*y = 0 <=> x' = C*x, characteristic polynomial of C is lambda**n + a_(n-1)*lambda**(n-1) + ... + a_0
Floquet Theorem: x' = A(t)*x, A(t + T) = A(t) => Phi(t + T) = Phi(t)*Monodromy, Monodromy = Phi(0)**(-1)*Phi(T); Phi(t) = P(t)*e**(B*t) with P T-periodic
Floquet Multipliers and Exponents: multipliers mu_i = eig(Monodromy); exponents rho_i with mu_i = e**(rho_i*T) (rho_i defined mod 2*pi*i/T)
Floquet Stability: zero solution asymptotically stable iff all abs(mu_i) < 1; stable iff abs(mu_i) <= 1 with semisimple unit-modulus multipliers
Floquet Multiplier Product: mu_1*...*mu_n = exp(int_0^T tr A(s) ds)
Floquet Real Square: real A(t) => Monodromy**2 = e**(2*T*B) with real B (period-doubling to get real Floquet form)
Hill's Equation y'' + q(t)*y = 0, q(t + T) = q(t): multipliers satisfy mu**2 - Delta*mu + 1 = 0, Delta = tr Monodromy; stable if abs(Delta) < 2, unstable if abs(Delta) > 2
Lyapunov Floquet Reduction: x = P(t)*z turns x' = A(t)*x into constant-coefficient z' = B*z
Lyapunov Equation (Continuous): A**T*P + P*A = -Q has unique solution P = int_0^inf e**(A**T*t)*Q*e**(A*t) dt if A Hurwitz (Q > 0 gives P > 0)
Stable Subspace Decomposition: R**n = E_s + E_c + E_u, spans of generalized eigenvectors with Re(lambda) <0, =0, >0; each invariant
Hyperbolic Linear System: no eigenvalue on the imaginary axis; flow topologically conjugate to contraction x -> -x on E_s and expansion on E_u
Exponential Dichotomy: x' = A(t)*x splits as stable and unstable solutions with norm(Phi(t)*P*Phi(s)**(-1)) <= K*e**(-a*(t-s)), t >= s, and complementary estimate for t <= s

Phase Portrait and Linear Systems Table:

| planar linear system x' = A*x (tau = tr A, Delta = det A) | classification of the origin |
|---|---|
| **Classification by Trace and Determinant** | |
| Delta < 0 | saddle (real eigenvalues of opposite sign), unstable |
| Delta > 0, tau**2 - 4*Delta > 0, tau < 0 | stable node (both eigenvalues real negative), asymptotically stable |
| Delta > 0, tau**2 - 4*Delta > 0, tau > 0 | unstable node (both real positive) |
| Delta > 0, tau**2 - 4*Delta < 0, tau < 0 | stable spiral (focus), eigenvalues a +- i*b, a < 0 |
| Delta > 0, tau**2 - 4*Delta < 0, tau > 0 | unstable spiral |
| Delta > 0, tau = 0 | center (purely imaginary eigenvalues), closed orbits (ellipses), stable not asymptotically |
| Delta > 0, tau**2 = 4*Delta | degenerate node: star (A = lambda*I) or improper node (one Jordan block) |
| Delta = 0, tau != 0 | line of equilibria along the null space of A; other orbits are parallel lines |
| Delta = 0, tau = 0, A != 0 | shear: nilpotent A, orbits are parallel lines, linear drift |
| A = 0 | every point is an equilibrium |
| Parabola tau**2 = 4*Delta | boundary between nodes and spirals in the (tau, Delta) plane |
| Positive Delta axis (tau = 0) | boundary between stable and unstable spirals (centers) |
| **Explicit Planar Matrix Exponentials** | |
| A = [[a, 0], [0, b]] | e**(A*t) = diag(e**(a*t), e**(b*t)) |
| A = [[a, 1], [0, a]] | e**(A*t) = e**(a*t)*[[1, t], [0, 1]] |
| A = [[0, -b], [b, 0]] | e**(A*t) = [[cos(b*t), -sin(b*t)], [sin(b*t), cos(b*t)]] (rotation) |
| A = [[a, -b], [b, a]] | e**(A*t) = e**(a*t)*[[cos(b*t), -sin(b*t)], [sin(b*t), cos(b*t)]] |
| A = [[0, 1], [-w**2, 0]] | e**(A*t) = [[cos(w*t), sin(w*t)/w], [-w*sin(w*t), cos(w*t)]] |
| A = [[0, 1], [w**2, 0]] | e**(A*t) = [[cosh(w*t), sinh(w*t)/w], [w*sinh(w*t), cosh(w*t)]] |
| A = [[0, 1], [0, 0]] | e**(A*t) = [[1, t], [0, 1]] |
| A = [[0, 1], [-1, -2]] (critically damped) | e**(A*t) = e**(-t)*[[1 + t, t], [-t, 1 - t]] |
| General 2x2, A**2 = tau*A - Delta*I | e**(A*t) = e**(tau*t/2)*(cosh(d*t) I + (sinh(d*t)/d)*(A - (tau/2) I)), d = sqrt(tau**2/4 - Delta) |
| 2x2 with complex eigenvalues a +- i*b | e**(A*t) = e**(a*t)*(cos(b*t) I + (sin(b*t)/b)*(A - a*I)) |
| 2x2 with repeated eigenvalue lambda | e**(A*t) = e**(lambda*t)*(I + t*(A - lambda*I)) |
| Projection form A = lambda_1*P_1 + lambda_2*P_2 | e**(A*t) = e**(lambda_1*t)*P_1 + e**(lambda_2*t)*P_2 |
| Rank-one nilpotent N, N**2 = 0 | e**(N*t) = I + N*t |
| Skew-symmetric A | e**(A*t) orthogonal, det = 1 (rotation group SO(n)) |
| Symmetric A | e**(A*t) symmetric positive definite with eigenvalues e**(lambda_i*t) |
| Hamiltonian A (J A symmetric) | e**(A*t) symplectic |
| Traceless A | det e**(A*t) = 1 (volume preserving) |
| Kronecker sum A (+) B | e**((A (+) B)*t) = e**(A*t) (x) e**(B*t) (Kronecker product) |
| Block triangular [[A, C], [0, B]] | e**(t*M) = [[e**(A*t), int_0^t e**(A*(t-s))*C*e**(B*s) ds], [0, e**(B*t)]] |
| Augmented matrix for forcing [[A, b], [0, 0]] | e**(t*M) = [[e**(A*t), A**(-1)*(e**(A*t) - I)*b], [0, 1]] (A invertible), solves x' = A*x + b |
| **Worked Planar Systems** | |
| x' = [[1, 2], [3, 2]]*x | eigenvalues 4, -1: saddle; x = C_1*e**(4*t)*(1, 3/2) + C_2*e**(-t)*(1, -1) |
| x' = [[-1, 0], [0, -2]]*x | stable node, x = (C_1*e**(-t), C_2*e**(-2*t)) |
| x' = [[0, 1], [-1, 0]]*x | center; x = (cos t, -sin t)*C_1 + (sin t, cos t)*C_2, circles x**2 + y**2 = const |
| x' = [[-1, 1], [-1, -1]]*x | stable spiral, eigenvalues -1 +- i |
| x' = [[2, 1], [0, 2]]*x | unstable improper node, x = e**(2*t)*(C_1 + C_2*t, C_2) |
| Damped oscillator as system x' = v, v' = -w_0**2 x - 2*zeta*w_0*v | eigenvalues -zeta*w_0 +- w_0*sqrt(zeta**2 - 1): spiral for zeta < 1, node for zeta > 1 |
| Coupled tanks / compartment model x' = [[-a, b], [a, -b]]*x | eigenvalues 0 and -(a + b): conserved total x_1 + x_2, relaxation to equilibrium x_1/x_2 = b/a |
| Two coupled oscillators m x_1'' = -k x_1 - k_c (x_1 - x_2) (identical) | normal modes: in-phase w = sqrt(k/m), out-of-phase w = sqrt((k + 2*k_c)/m) |
| Jordan form n = 3 single block | e**(J*t) = e**(lambda*t)*[[1, t, t**2/2], [0, 1, t], [0, 0, 1]] |
| Stability criterion (Routh-Hurwitz, n = 2) | lambda**2 + a_1*lambda + a_0: Hurwitz iff a_1 > 0 and a_0 > 0 |
| Routh-Hurwitz (n = 3) | lambda**3 + a_2*lambda**2 + a_1*lambda + a_0: Hurwitz iff a_2, a_1, a_0 > 0 and a_2*a_1 > a_0 |
| Routh-Hurwitz (n = 4) | lambda**4 + a_3*lambda**3 + a_2*lambda**2 + a_1*lambda + a_0: Hurwitz iff all a_i > 0, a_3*a_2 > a_1, a_3*a_2*a_1 > a_1**2 + a_3**2*a_0 |
| Hurwitz polynomial necessary condition | all coefficients of a real Hurwitz polynomial are positive |
| Lienard-Chipart criterion | Hurwitz iff a_i > 0 and alternate Hurwitz determinants positive (half the determinants) |
| Cohn-Schur (discrete-time) criterion for z**2 + a_1*z + a_0 | roots in unit disk iff abs(a_0) < 1 and abs(a_1) < 1 + a_0 |
| Jury test (n = 2) | polynomial a*z**2 + b*z + c, a > 0, has roots in unit disk iff abs(c) < a and abs(b) < a + c |

==================== SPECIAL-FUNCTION ODES, SERIES AND ASYMPTOTIC METHODS ====================

Series and Asymptotic Method Rules:

Ordinary Point Theorem: y'' + p*y' + q*y = 0 with p, q analytic at x_0 => two independent power series solutions with radius of convergence at least the distance to the nearest singularity of p or q in the complex plane
Regular Singular Point: x_0 is regular singular if (x - x_0)*p and (x - x_0)**2*q are analytic at x_0; otherwise irregular singular
Indicial Equation: r*(r - 1) + p_0*r + q_0 = 0 with p_0 = lim (x - x_0)p, q_0 = lim (x - x_0)**2 q
Frobenius Case 1 (r_1 - r_2 not an integer): y_i = (x - x_0)**(r_i)*sum a_n*(x - x_0)**n, two series solutions
Frobenius Case 2 (r_1 = r_2): y_1 = x**r*sum a_n*x**n, y_2 = y_1*ln x + x**r*sum b_n*x**n
Frobenius Case 3 (r_1 - r_2 = N positive integer): y_1 = x**(r_1)*sum a_n*x**n (always exists), y_2 = c*y_1*ln x + x**(r_2)*sum b_n*x**n (c may be 0)
Frobenius Radius of Convergence: Frobenius series converge at least up to the nearest other singular point
Point at Infinity Classification: x = inf is regular singular for y'' + p*y' + q*y = 0 iff x*p(x) and x**2*q(x) have finite limits as x -> inf (sub t = 1/x)
Fuchs Relation: Fuchsian ODE of second order with n finite singularities plus infinity: sum of all indicial exponents = n - 1 (for n + 1 singular points total, sum equals n - 1)
Riemann P-Symbol: second-order Fuchsian ODE with exactly three regular singular points (0, 1, inf) is determined by exponents (a_1, a_2; b_1, b_2; c_1, c_2) with a_1 + a_2 + b_1 + b_2 + c_1 + c_2 = 1
Fuchs Theorem: all solutions near a regular singular point have the form of Frobenius series (with logs); irregular points can have essential singular behavior
Irregular Singular Point Rank (Poincare rank): y'' = x**k*y has an irregular singular point at infinity of rank (k + 2)/2
Thome Normal Solution: formal solution at irregular point exp(Q(1/x))*x**rho*sum c_n*x**n, usually divergent asymptotic series
Stokes Phenomenon: asymptotic expansions of a solution change coefficients across Stokes lines (e.g. Airy functions at arg x = +-2*pi/3)
Liouville-Green (WKB) Approximation: y'' = (lambda**2*f + g)*y, y ~ f**(-1/4)*exp(+-lambda*int sqrt(f) dx) with error bound controlled by the variation of the error-control function
WKB Connection Formula (turning point): y'' + (1/eps**2)*Q*y = 0 with Q simple zero at a: solutions connect via Airy functions, giving Bohr-Sommerfeld quantization
Bohr-Sommerfeld Quantization: int_(x_1..x_2) sqrt(2*m*(E - V(x))) dx = (n + 1/2)*pi*hbar for smooth wells with two turning points
WKB Error Estimate: relative error O(eps) away from turning points for eps**2*y'' = Q*y
Langer Uniform Transformation: improved WKB near regular singular points replaces l*(l + 1) by (l + 1/2)**2
Laplace Method for Integrals: int_a^b e**(lambda*phi(x)) g(x) dx ~ g(x_0)*sqrt(2*pi/(lambda*abs(phi''(x_0))))*e**(lambda*phi(x_0)) at interior maximum x_0 (lambda -> inf)
Stationary Phase: int g(x)*e**(i*lambda*phi(x)) dx ~ g(x_0)*sqrt(2*pi/(lambda*abs(phi''(x_0))))*e**(i*lambda*phi(x_0) + i*(pi/4)*sgn(phi''(x_0))) at a nondegenerate stationary point
Steepest Descent Method: deform contour through saddle points of phi in the complex plane where Im(phi) is constant
Laplace-Type Integral Solution of ODEs: y(x) = int_C e**(x*t)*v(t) dt solves a linear ODE with polynomial coefficients when v satisfies the transformed first-order ODE and boundary terms vanish
Boundary Layer Thickness: eps*y'' + a(x)*y' + b(x)*y = 0, a > 0 on [0,1], layer at x = 0 of width O(eps/a(0)) with inner variable xi = x/eps
Outer-Inner Matching (Van Dyke): lim of inner solution as xi -> inf equals lim of outer solution as x -> 0
Multiple Scales Method: slowly varying amplitude for y'' + y + eps*h(y, y') = 0 via T = eps*t, solvability condition removes secular terms
Averaging Method: x' = eps*f(t, x) with f T-periodic: x(t) = z(t) + O(eps) on t = O(1/eps), z' = eps*(1/T)*int_0^T f(s, z) ds
Poincare-Lindstedt Method: y'' + y + eps*y**3 = 0 has frequency w = 1 + (3/8)*eps*A**2 - (21/256)*eps**2*A**4 + ... for amplitude A
Regular Perturbation Expansion: y = y_0 + eps*y_1 + ... with y_j solving the linearized problem about y_0 with forcing from lower orders
Secular Term: terms like t*sin(t) in naive expansions signal nonuniformity, repaired by multiple scales or Lindstedt
Singular Perturbation Tikhonov Theorem: eps*y' = f(x, y), x' = g(x, y), f_y < 0 along slow manifold f = 0 => solutions approach the slow manifold uniformly
Fenichel Theory: normally hyperbolic slow manifolds persist as invariant slow manifolds for small eps > 0
Asymptotic Expansion of Bessel at Large x: J_nu(x) ~ sqrt(2/(pi*x))*(cos(x - nu*pi/2 - pi/4) - ((4*nu**2 - 1)/(8*x))*sin(x - nu*pi/2 - pi/4) + ...)
Newton Polygon Method: dominant balance of terms in the ODE at a singular point determines the leading exponents (formal solutions)

Classical Special-Function ODE Table:

| ODE | solutions and key facts |
|---|---|
| **Bessel Family** | |
| Bessel x**2*y'' + x*y' + (x**2 - nu**2)*y = 0 | J_nu(x) = sum_(k=0..inf) (-1)**k/(k!*Gamma(k + nu + 1))*(x/2)**(2*k + nu); Y_nu = (J_nu*cos(nu*pi) - J_(-nu))/sin(nu*pi) |
| Bessel order 0 | J_0(x) = sum (-1)**k*(x/2)**(2*k)/(k!)**2, J_0(0) = 1; Y_0(x) = (2/pi)*(ln(x/2) + gamma)*J_0(x) + ... |
| Bessel half-integer nu = 1/2 | J_(1/2)(x) = sqrt(2/(pi*x))*sin(x); J_(-1/2)(x) = sqrt(2/(pi*x))*cos(x) |
| Bessel nu = 3/2 | J_(3/2)(x) = sqrt(2/(pi*x))*(sin(x)/x - cos(x)) |
| Bessel Wronskian | W(J_nu, Y_nu)(x) = 2/(pi*x); W(J_nu, J_(-nu)) = -2*sin(nu*pi)/(pi*x) |
| Bessel recurrences | J_(nu-1) + J_(nu+1) = (2*nu/x)*J_nu; J_(nu-1) - J_(nu+1) = 2*J_nu'; (x**nu*J_nu)' = x**nu*J_(nu-1); (x**(-nu)*J_nu)' = -x**(-nu)*J_(nu+1) |
| Bessel derivative at zero order | J_0' = -J_1; J_1' = J_0 - J_1/x |
| Bessel integral representation (integer n) | J_n(x) = (1/pi)*int_0^pi cos(n*tau - x*sin(tau)) d tau |
| Bessel generating function | e**((x/2)*(t - 1/t)) = sum_(n=-inf..inf) J_n(x)*t**n |
| Jacobi-Anger expansion | e**(i*x*sin(theta)) = sum_n J_n(x)*e**(i*n*theta); cos(x*sin theta) = J_0 + 2*sum J_(2k)*cos(2*k*theta) |
| Bessel addition theorem | J_n(x + y) = sum_k J_k(x)*J_(n-k)(y) |
| Bessel zeros | j_(nu,k) ~ (k + nu/2 - 1/4)*pi for large k (McMahon); first zeros of J_0: 2.4048, 5.5201, 8.6537 |
| Bessel orthogonality | int_0^1 x*J_nu(a*x)*J_nu(b*x) dx = 0 for distinct zeros a, b of J_nu; norm (1/2)*J_(nu+1)(a)**2 |
| Hankel functions | H_nu^(1) = J_nu + i*Y_nu, H_nu^(2) = J_nu - i*Y_nu; H_nu^(1)(x) ~ sqrt(2/(pi*x))*e**(i*(x - nu*pi/2 - pi/4)) |
| Modified Bessel I_nu | I_nu(x) = sum_k (x/2)**(2*k + nu)/(k!*Gamma(k + nu + 1)) = i**(-nu)*J_nu(i*x); I_nu(x) ~ e**x/sqrt(2*pi*x) |
| Modified Bessel K_nu | K_nu(x) = (pi/2)*(I_(-nu) - I_nu)/sin(nu*pi); K_nu(x) ~ sqrt(pi/(2*x))*e**(-x) |
| Modified Bessel half-integer | K_(1/2)(x) = sqrt(pi/(2*x))*e**(-x); I_(1/2)(x) = sqrt(2/(pi*x))*sinh(x) |
| Modified Bessel Wronskian | W(I_nu, K_nu)(x) = -1/x |
| Spherical Bessel x**2*y'' + 2*x*y' + (x**2 - l*(l + 1))*y = 0 | j_l(x) = sqrt(pi/(2*x))*J_(l+1/2)(x); j_0 = sin(x)/x; j_1 = sin(x)/x**2 - cos(x)/x; y_0 = -cos(x)/x |
| Generalized Bessel x**2*y'' + (1 - 2*a)*x*y' + (b**2*c**2*x**(2*c) + a**2 - nu**2*c**2)*y = 0 | y = x**a*Z_nu(b*x**c) (Z any cylinder function) |
| y'' + (a**2 - (nu**2 - 1/4)/x**2)*y = 0 | y = sqrt(x)*Z_nu(a*x) |
| y' = x**2 + y**2 (Riccati-Bessel) | y = -u'/u, u = sqrt(x)*(C_1*J_(1/4)(x**2/2) + C_2*J_(-1/4)(x**2/2)) |
| y'' + x**m*y = 0 | y = sqrt(x)*Z_(1/(m+2))((2/(m+2))*x**((m+2)/2)) (m != -2) |
| Kelvin functions y'' + y'/x - i*y = 0 | ber(x) + i*bei(x) = J_0(x*e**(3*i*pi/4)) |
| Struve H_nu: x**2*y'' + x*y' + (x**2 - nu**2)*y = (4*(x/2)**(nu+1))/(sqrt(pi)*Gamma(nu + 1/2)) | particular solution H_nu(x) = sum (-1)**k*(x/2)**(2*k+nu+1)/(Gamma(k + 3/2)*Gamma(k + nu + 3/2)) |
| **Legendre Family** | |
| Legendre (1 - x**2)*y'' - 2*x*y' + n*(n + 1)*y = 0 | P_n(x) = (1/(2**n*n!))*d**n/dx**n (x**2 - 1)**n (Rodrigues); P_n(1) = 1, P_n(-x) = (-1)**n*P_n(x) |
| Legendre polynomials | P_0 = 1, P_1 = x, P_2 = (3*x**2 - 1)/2, P_3 = (5*x**3 - 3*x)/2, P_4 = (35*x**4 - 30*x**2 + 3)/8 |
| Legendre recurrence | (n + 1)*P_(n+1) = (2*n + 1)*x*P_n - n*P_(n-1) |
| Legendre derivative relation | (1 - x**2)*P_n' = n*(P_(n-1) - x*P_n); P_(n+1)' - P_(n-1)' = (2*n + 1)*P_n |
| Legendre generating function | 1/sqrt(1 - 2*x*t + t**2) = sum_n P_n(x)*t**n (abs(t) < 1) |
| Legendre orthogonality | int_(-1..1) P_m*P_n dx = 2*delta_(mn)/(2*n + 1) |
| Legendre Q_n second kind | Q_n(x) = (1/2)*P_n(x)*ln((1 + x)/(1 - x)) - W_(n-1)(x); Q_0 = (1/2)*ln((1 + x)/(1 - x)) = atanh(x); Q_1 = x*atanh(x) - 1 |
| Legendre Laplace integral | P_n(x) = (1/pi)*int_0^pi (x + sqrt(x**2 - 1)*cos(phi))**n d phi |
| Legendre addition theorem | P_l(cos gamma) = (4*pi/(2*l + 1))*sum_(m=-l..l) Y_l^m(theta,phi)*conj(Y_l^m(theta',phi')) |
| Associated Legendre (1 - x**2)*y'' - 2*x*y' + (n*(n + 1) - m**2/(1 - x**2))*y = 0 | P_n^m(x) = (-1)**m*(1 - x**2)**(m/2)*d**m/dx**m P_n(x) (Condon-Shortley phase) |
| Associated Legendre orthogonality | int_(-1..1) P_l^m*P_k^m dx = (2/(2*l + 1))*((l + m)!/(l - m)!)*delta_(lk) |
| Associated Legendre low order | P_1^1 = -sqrt(1 - x**2); P_2^1 = -3*x*sqrt(1 - x**2); P_2^2 = 3*(1 - x**2) |
| Spherical harmonics | Y_l^m(theta, phi) = sqrt((2*l + 1)/(4*pi)*(l - m)!/(l + m)!)*P_l^m(cos theta)*e**(i*m*phi), orthonormal on S**2 |
| Legendre functions of nonintegral degree | singular at x = -1 unless nu integer; P_nu(x) = 2F1(-nu, nu + 1; 1; (1 - x)/2) |
| **Hermite, Laguerre, Chebyshev, Gegenbauer, Jacobi** | |
| Hermite physicists' y'' - 2*x*y' + 2*n*y = 0 | H_0 = 1, H_1 = 2*x, H_2 = 4*x**2 - 2, H_3 = 8*x**3 - 12*x, H_4 = 16*x**4 - 48*x**2 + 12 |
| Hermite recurrence | H_(n+1) = 2*x*H_n - 2*n*H_(n-1); H_n' = 2*n*H_(n-1) |
| Hermite orthogonality | int_R H_m*H_n*e**(-x**2) dx = sqrt(pi)*2**n*n!*delta_(mn) |
| Hermite generating function | e**(2*x*t - t**2) = sum_n H_n(x)*t**n/n! |
| Hermite probabilists' y'' - x*y' + n*y = 0 | He_n(x) = 2**(-n/2)*H_n(x/sqrt(2)); He_2 = x**2 - 1, He_3 = x**3 - 3*x; weight e**(-x**2/2), norm sqrt(2*pi)*n! |
| Hermite functions (oscillator) | psi_n(x) = (2**n*n!*sqrt(pi))**(-1/2)*H_n(x)*e**(-x**2/2) solves psi'' + (2*n + 1 - x**2)*psi = 0 |
| Mehler kernel | sum_n (rho**n/(2**n*n!))*H_n(x)*H_n(y) = (1 - rho**2)**(-1/2)*exp((2*x*y*rho - (x**2 + y**2)*rho**2)/(1 - rho**2)) |
| Laguerre x*y'' + (1 - x)*y' + n*y = 0 | L_0 = 1, L_1 = 1 - x, L_2 = (x**2 - 4*x + 2)/2, L_3 = (-x**3 + 9*x**2 - 18*x + 6)/6 |
| Laguerre orthogonality | int_0^inf L_m*L_n*e**(-x) dx = delta_(mn) |
| Laguerre generating function | e**(-x*t/(1 - t))/(1 - t) = sum_n L_n(x)*t**n |
| Laguerre recurrence | (n + 1)*L_(n+1) = (2*n + 1 - x)*L_n - n*L_(n-1) |
| Associated Laguerre x*y'' + (alpha + 1 - x)*y' + n*y = 0 | L_n^(alpha)(x) = sum_(k=0..n) (-1)**k*binomial(n + alpha, n - k)*x**k/k!; weight x**alpha*e**(-x), norm Gamma(n + alpha + 1)/n! |
| Chebyshev first kind (1 - x**2)*y'' - x*y' + n**2*y = 0 | T_n(cos theta) = cos(n*theta); T_0 = 1, T_1 = x, T_2 = 2*x**2 - 1, T_3 = 4*x**3 - 3*x, T_4 = 8*x**4 - 8*x**2 + 1 |
| Chebyshev recurrence | T_(n+1) = 2*x*T_n - T_(n-1); U_(n+1) = 2*x*U_n - U_(n-1) |
| Chebyshev orthogonality | int_(-1..1) T_m*T_n/sqrt(1 - x**2) dx = pi (m=n=0), pi/2 (m=n>=1), 0 otherwise |
| Chebyshev second kind (1 - x**2)*y'' - 3*x*y' + n*(n + 2)*y = 0 | U_n(cos theta) = sin((n + 1)*theta)/sin(theta); weight sqrt(1 - x**2), norm pi/2 |
| Chebyshev zeros and extrema | T_n zeros cos((2*k - 1)*pi/(2*n)), k = 1..n; extrema cos(k*pi/n), where T_n = (-1)**k |
| Chebyshev minimax property | monic T_n/2**(n-1) has smallest sup norm 2**(1-n) on [-1,1] among monic degree n polynomials |
| Chebyshev product | T_m*T_n = (T_(m+n) + T_(abs(m-n)))/2; T_m(T_n(x)) = T_(m*n)(x) |
| Gegenbauer (1 - x**2)*y'' - (2*lambda + 1)*x*y' + n*(n + 2*lambda)*y = 0 | C_n^(lambda); generating function (1 - 2*x*t + t**2)**(-lambda) = sum C_n^(lambda)*t**n; weight (1 - x**2)**(lambda - 1/2) |
| Gegenbauer special cases | C_n^(1/2) = P_n (Legendre); C_n^(1) = U_n; lim_(lambda->0) C_n^(lambda)/lambda = (2/n)*T_n |
| Jacobi (1 - x**2)*y'' + (beta - alpha - (alpha + beta + 2)*x)*y' + n*(n + alpha + beta + 1)*y = 0 | P_n^(alpha,beta)(x) = ((alpha + 1)_n/n!)*2F1(-n, n + alpha + beta + 1; alpha + 1; (1 - x)/2); weight (1 - x)**alpha*(1 + x)**beta |
| Jacobi special cases | P_n^(0,0) = P_n; P_n^(-1/2,-1/2) proportional to T_n; P_n^(1/2,1/2) proportional to U_n |
| Jacobi orthogonality | int_(-1..1) P_m^(alpha,beta)*P_n^(alpha,beta)*(1-x)**alpha*(1+x)**beta dx = 2**(alpha+beta+1)/(2*n+alpha+beta+1)*Gamma(n+alpha+1)*Gamma(n+beta+1)/(Gamma(n+alpha+beta+1)*n!)*delta_(mn) |
| Three-term recurrence (all classical OPs) | x*p_n = a_n*p_(n+1) + b_n*p_n + c_n*p_(n-1); roots are nodes of Gaussian quadrature |
| Rodrigues formula (classical) | p_n(x) = (1/(K_n*w(x)))*d**n/dx**n (w(x)*sigma(x)**n), sigma polynomial of degree <= 2 |
| Pearson equation | (sigma*w)' = tau*w characterizes the weight of classical orthogonal polynomials; ODE sigma*y'' + tau*y' + lambda_n*y = 0 |
| **Airy, Parabolic Cylinder, Mathieu, Lame, Whittaker** | |
| Airy y'' - x*y = 0 | Ai(x) = (1/pi)*int_0^inf cos(t**3/3 + x*t) dt; Ai(0) = 3**(-2/3)/Gamma(2/3) approx 0.35503; Ai'(0) = -3**(-1/3)/Gamma(1/3) approx -0.25882 |
| Airy Bi | Bi(0) = 3**(-1/6)/Gamma(2/3) approx 0.61493; Bi'(0) = 3**(1/6)/Gamma(1/3) approx 0.44829 |
| Airy Wronskian | W(Ai, Bi) = 1/pi |
| Airy in terms of Bessel | Ai(x) = (1/pi)*sqrt(x/3)*K_(1/3)((2/3)*x**(3/2)) for x > 0; Ai(-x) = (sqrt(x)/3)*(J_(1/3) + J_(-1/3))((2/3)*x**(3/2)) |
| Airy asymptotics x -> +inf | Ai(x) ~ e**(-zeta)/(2*sqrt(pi)*x**(1/4)), Bi(x) ~ e**(zeta)/(sqrt(pi)*x**(1/4)), zeta = (2/3)*x**(3/2) |
| Airy asymptotics x -> -inf | Ai(-x) ~ sin(zeta + pi/4)/(sqrt(pi)*x**(1/4)), Bi(-x) ~ cos(zeta + pi/4)/(sqrt(pi)*x**(1/4)) |
| Airy zeros | Ai zeros a_k ~ -(3*pi*(4*k - 1)/8)**(2/3): -2.3381, -4.0879, -5.5206 |
| Airy integral of Ai | int_(-inf..inf) Ai(x) dx = 1; int_0^inf Ai(x) dx = 1/3 |
| Scorer function y'' - x*y = 1/pi | Gi and Hi (inhomogeneous Airy), Hi(x) = (1/pi)*int_0^inf exp(-t**3/3 + x*t) dt |
| Weber (parabolic cylinder) y'' + (nu + 1/2 - x**2/4)*y = 0 | D_nu(x); D_n(x) = 2**(-n/2)*e**(-x**2/4)*H_n(x/sqrt(2)) for integer n >= 0 |
| Parabolic cylinder alternative form y'' - (x**2/4 + a)*y = 0 | U(a, x) = D_(-a-1/2)(x); V(a, x) second solution |
| Parabolic cylinder Wronskian | W(U(a,x), V(a,x)) = sqrt(2/pi) |
| Mathieu y'' + (a - 2*q*cos(2*x))*y = 0 | Floquet solution e**(mu*x)*p(x); stability boundaries a = a_n(q), b_n(q); a_0(q) = -q**2/2 + 7*q**4/128 + ... |
| Mathieu small q | a_0 = -q**2/2 + 7*q**4/128, a_1 = 1 + q - q**2/8, b_1 = 1 - q - q**2/8, b_2 = 4 - q**2/12, a_2 = 4 + 5*q**2/12 |
| Mathieu period | ce_n, se_n have period pi (n even) or 2*pi (n odd); ce_n(x, 0) = cos(n*x), se_n(x, 0) = sin(n*x) |
| Modified Mathieu y'' - (a - 2*q*cosh(2*x))*y = 0 | Ce_n, Se_n (x -> i*x in Mathieu) |
| Hill (general periodic potential) y'' + (a + sum_k q_k*cos(2*k*x))*y = 0 | generalizes Mathieu; gap structure of the Hill spectrum |
| Lame y'' + (h - n*(n + 1)*k**2*sn**2(x, k))*y = 0 | finite-gap potentials, n integer: finitely many instability intervals (n of them in the spectrum) |
| Whittaker W'' + (-1/4 + kappa/x + (1/4 - mu**2)/x**2)*W = 0 | M_(kappa,mu)(x) = e**(-x/2)*x**(mu + 1/2)*M(mu - kappa + 1/2, 1 + 2*mu, x); W_(kappa,mu) = e**(-x/2)*x**(mu + 1/2)*U(mu - kappa + 1/2, 1 + 2*mu, x) |
| Coulomb wave y'' + (1 - 2*eta/rho - L*(L + 1)/rho**2)*y = 0 | F_L(eta, rho), G_L(eta, rho) regular/irregular Coulomb functions |
| Spheroidal wave ((1 - x**2)*y')' + (lambda - c**2*x**2 - m**2/(1 - x**2))*y = 0 | angular prolate/oblate functions S_(mn)(c, x); reduces to Legendre at c = 0 |
| Heun equation y'' + (gamma/x + delta/(x - 1) + epsilon/(x - a))*y' + (alpha*beta*x - q)/(x*(x - 1)*(x - a))*y = 0 | four regular singular points 0, 1, a, inf; Heun function Hl(a, q; alpha, beta, gamma, delta; x) |
| **Hypergeometric Family** | |
| Gauss hypergeometric x*(1 - x)*y'' + (c - (a + b + 1)*x)*y' - a*b*y = 0 | 2F1(a,b;c;x) = sum (a)_n*(b)_n/((c)_n*n!)*x**n, abs(x) < 1 |
| Gauss summation | 2F1(a,b;c;1) = Gamma(c)*Gamma(c - a - b)/(Gamma(c - a)*Gamma(c - b)), Re(c - a - b) > 0 |
| Euler transformation | 2F1(a,b;c;x) = (1 - x)**(c - a - b)*2F1(c - a, c - b; c; x) |
| Pfaff transformation | 2F1(a,b;c;x) = (1 - x)**(-a)*2F1(a, c - b; c; x/(x - 1)) |
| Euler integral | 2F1(a,b;c;x) = Gamma(c)/(Gamma(b)*Gamma(c - b))*int_0^1 t**(b-1)*(1 - t)**(c-b-1)*(1 - x*t)**(-a) dt, Re(c) > Re(b) > 0 |
| Hypergeometric special: 2F1(1,1;2;x) | -ln(1 - x)/x |
| Hypergeometric special: 2F1(a,b;b;x) | (1 - x)**(-a) |
| Hypergeometric special: 2F1(1/2,1/2;3/2;x**2) | asin(x)/x |
| Hypergeometric special: 2F1(1/2,1;3/2;-x**2) | atan(x)/x |
| Hypergeometric special: 2F1(-n, b; c; 1) | (c - b)_n/(c)_n (Chu-Vandermonde) |
| Hypergeometric K and E | K(k) = (pi/2)*2F1(1/2,1/2;1;k**2); E(k) = (pi/2)*2F1(-1/2,1/2;1;k**2) |
| Hypergeometric Legendre | P_n(x) = 2F1(-n, n + 1; 1; (1 - x)/2) |
| Hypergeometric Chebyshev | T_n(x) = 2F1(-n, n; 1/2; (1 - x)/2) |
| Hypergeometric exponents | at 0: 0, 1 - c; at 1: 0, c - a - b; at infinity: a, b (Riemann scheme) |
| Kummer connection | 2F1 solutions at x = 0, 1, inf are connected by 24 Kummer solutions via Gamma-function connection coefficients |
| Kummer confluent x*y'' + (c - x)*y' - a*y = 0 | M(a,c,x) = 1F1(a;c;x) = sum (a)_n/((c)_n*n!)*x**n; M(a,c,x) = e**x*M(c - a, c, -x) |
| Kummer asymptotics | M(a,c,x) ~ Gamma(c)/Gamma(a)*e**x*x**(a - c) as x -> +inf; U(a,c,x) ~ x**(-a) |
| Kummer special | M(a,a,x) = e**x; M(1,2,x) = (e**x - 1)/x; M(1/2,3/2,-x**2) = sqrt(pi)*erf(x)/(2*x) |
| Kummer-Bessel link | M(nu + 1/2, 2*nu + 1, 2*i*x) = Gamma(1 + nu)*e**(i*x)*(x/2)**(-nu)*J_nu(x) |
| Kummer-Hermite and Laguerre links | M(-n, 1/2, x**2) proportional to H_(2n)(x); M(-n, alpha + 1, x) = n!*L_n^(alpha)(x)/(alpha + 1)_n |
| Tricomi U integral | U(a,c,x) = (1/Gamma(a))*int_0^inf e**(-x*t)*t**(a-1)*(1 + t)**(c-a-1) dt, Re(a) > 0, x > 0 |
| Error function y'' + 2*x*y' = 0 | y = C_1 + C_2*erf(x) |
| Incomplete gamma ODE x*y'' + (1 - a + x)*y' = 0 | y = C_1 + C_2*gamma(a, x) up to normalization (confluent hypergeometric special) |
| Generalized hypergeometric pFq | pFq(a_1..a_p; b_1..b_q; x) = sum prod(a_i)_n/prod(b_j)_n*x**n/n!; solves an ODE of order max(p, q + 1) |
| 3F2 Saalschutz (balanced) | 3F2(-n, a, b; c, 1 + a + b - c - n; 1) = (c - a)_n*(c - b)_n/((c)_n*(c - a - b)_n) |
| Barnes integral | 2F1(a,b;c;x) = (Gamma(c)/(Gamma(a)*Gamma(b)))*(1/(2*pi*i)) int Gamma(a+s)*Gamma(b+s)*Gamma(-s)/Gamma(c+s)*(-x)**s ds |
| Meijer G-function | G^(m,n)_(p,q) solves a linear ODE of order max(p,q); contains all classical special functions |

==================== LAPLACE-TRANSFORM METHOD AND STURM-LIOUVILLE THEORY ====================

Laplace Method for ODE Rules:

Transform of Derivatives: L{y'} = s*Y - y(0), L{y''} = s**2*Y - s*y(0) - y'(0), L{y'''} = s**3*Y - s**2*y(0) - s*y'(0) - y''(0)
Transform of t-Weighted Terms: L{t*y(t)} = -Y'(s); L{t**2*y} = Y''(s); converts linear ODEs with linear coefficients into first-order ODEs in s
Transfer Function: P(D)y = Q(D)u with zero initial data => Y(s) = (Q(s)/P(s))*U(s); poles are characteristic roots
Convolution Solution: y = h*u where h = L**(-1){Q/P} is the impulse response; y(t) = int_0^t h(t - s)*u(s) ds
Impulse Response of 2nd Order: y'' + a*y' + b*y = delta(t) => h(t) = (e**(r_1*t) - e**(r_2*t))/(r_1 - r_2) H(t), roots r_1 != r_2
Step Response: unit step input yields y = int_0^t h(s) ds; steady-state value Q(0)/P(0) if P Hurwitz
Final Value Theorem: lim_(t->inf) y(t) = lim_(s->0) s*Y(s) if all poles of s*Y(s) are in the open left half-plane
Initial Value Theorem: lim_(t->0+) y(t) = lim_(s->inf) s*Y(s)
Shifting for Discontinuous Forcing: L{g(t - a) H(t - a)} = e**(-a*s)*G(s); piecewise forcing solved by superposing delayed responses
Periodic Forcing Transform: g of period T => G(s) = (1/(1 - e**(-s*T)))*int_0^T e**(-s*t)*g(t) dt
Laplace Solution of Systems: x' = A*x + g, x(0) = x_0 => X(s) = (s*I - A)**(-1)*(x_0 + G(s))
Bromwich Inversion: y(t) = (1/(2*pi*i))*int_(c - i*inf..c + i*inf) Y(s)*e**(s*t) ds, c right of all singularities
Heaviside Expansion: simple poles s_k of Q/P: y(t) = sum_k Q(s_k)/P'(s_k)*e**(s_k*t)
Heaviside Expansion Multiple Poles: pole of order m at s_0: residue of Y(s)*e**(s*t) = (1/(m-1)!)*d**(m-1)/ds**(m-1)[(s - s_0)**m*Y(s)*e**(s*t)] at s_0

Laplace Method Table (ODE IVPs):

| IVP | Laplace solution |
|---|---|
| **Constant-Coefficient IVPs** | |
| y' + a*y = 0, y(0) = y_0 | Y = y_0/(s + a) => y = y_0*e**(-a*t) |
| y' - y = 1, y(0) = 0 | Y = 1/(s*(s - 1)) => y = e**t - 1 |
| y'' + y = 0, y(0) = a, y'(0) = b | Y = (a*s + b)/(s**2 + 1) => y = a*cos t + b*sin t |
| y'' - y = 0, y(0) = a, y'(0) = b | y = a*cosh t + b*sinh t |
| y'' + 3*y' + 2*y = 0, y(0) = 1, y'(0) = 0 | Y = (s + 3)/((s + 1)*(s + 2)) => y = 2*e**(-t) - e**(-2*t) |
| y'' + 2*y' + y = 0, y(0) = 0, y'(0) = 1 | Y = 1/(s + 1)**2 => y = t*e**(-t) |
| y'' + 2*y' + 5*y = 0, y(0) = 0, y'(0) = 2 | Y = 2/((s + 1)**2 + 4) => y = e**(-t)*sin(2*t) |
| y'' + 4*y = sin(2*t), y(0) = y'(0) = 0 | Y = 2/(s**2 + 4)**2 => y = (sin(2*t) - 2*t*cos(2*t))/8 |
| y'' + w**2*y = F_0*cos(w*t), y(0) = y'(0) = 0 | Y = F_0*s/(s**2 + w**2)**2 => y = (F_0/(2*w))*t*sin(w*t) |
| y'' + y = H(t - a), y(0) = y'(0) = 0 | y = (1 - cos(t - a))*H(t - a) |
| y'' + y = delta(t - a), y(0) = y'(0) = 0 | y = sin(t - a)*H(t - a) |
| y'' + 3*y' + 2*y = e**(-t), y(0) = y'(0) = 0 | Y = 1/((s + 1)**2*(s + 2)) => y = t*e**(-t) - e**(-t) + e**(-2*t) |
| y' + y = sin t, y(0) = 0 | Y = 1/((s + 1)*(s**2 + 1)) => y = (e**(-t) + sin t - cos t)/2 |
| y' + 2*y = t*e**(-2*t), y(0) = 0 | y = (t**2/2)*e**(-2*t) |
| y'' - 2*y' + y = e**t, y(0) = y'(0) = 0 | Y = 1/(s - 1)**3 => y = (t**2/2)*e**t |
| y''' = 6, y(0) = y'(0) = y''(0) = 0 | y = t**3 |
| y'''' = 24*t, y derivatives zero at 0 | y = t**5/5 |
| y' + y = f(t) with f periodic square wave | y = e**(-t)*y_0 + int_0^t e**(-(t-s))*f(s) ds; steady-state periodic response |
| **Variable-Coefficient via t-multiplication** | |
| t*y'' + y' + t*y = 0, y(0) = 1 | Y' = -s*Y/(s**2 + 1) => Y = 1/sqrt(s**2 + 1) => y = J_0(t) |
| t*y'' + (1 - t)*y' + n*y = 0, y(0) = 1 | polynomial solution y = L_n(t) (Laguerre), transform Y = (s - 1)**n/s**(n+1) |
| t*y'' + 2*y' + t*y = 0, y(0) = 1 | y = sin(t)/t |
| t*y' - y = 0 | y = C*t; transform: -s*Y' - 2*Y = 0 gives Y = C/s**2 |
| y'' + t*y' - y = 0, y(0) = 0, y'(0) = 1 | y = t (polynomial solution, Laplace transform 1/s**2) |
| Integral equation y(t) = f(t) + int_0^t k(t - s)*y(s) ds | Y = F/(1 - K); e.g. k = 1 gives y = f + int e**(t-s) f(s) ds |
| Abel integral equation int_0^t y(s)/sqrt(t - s) ds = f(t) | Y = F*sqrt(s)/sqrt(pi) => y(t) = (1/pi)*d/dt int_0^t f(s)/sqrt(t - s) ds |
| Volterra equation y(t) = 1 + int_0^t (t - s)*y(s) ds | Y = s/(s**2 - 1) => y = cosh t |
| Delay equation y'(t) = -y(t - 1), y(t) = 1 for t in [-1, 0] | method of steps: y = 1 - t on [0,1]; characteristic s = -e**(-s) |
| Differential-integral equation y' = 1 - int_0^t y ds, y(0) = 0 | Y = 1/(s**2 + 1) => y = sin t |

Sturm-Liouville Rules:

Sturm-Liouville Problem: -(p*y')' + q*y = lambda*w*y on (a,b) with p, w > 0, plus self-adjoint boundary conditions (Dirichlet, Neumann, Robin, periodic, or singular-endpoint conditions)
Lagrange-Green Identity for SL Operator: int_a^b (u*L[v] - v*L[u]) dx = [p*(u*v' - u'*v)]_a^b with L = -(p*y')' + q*y
Self-Adjoint Boundary Conditions: separated alpha_1*y(a) + alpha_2*y'(a) = 0, beta_1*y(b) + beta_2*y'(b) = 0, or periodic y(a) = y(b), y'(a) = y'(b) (p(a) = p(b))
Real Eigenvalues: regular SL operator is self-adjoint in L**2(w dx) => all eigenvalues real
Orthogonality: eigenfunctions of distinct eigenvalues satisfy int_a^b y_m*y_n*w dx = 0
Simple Spectrum (separated BC): each eigenvalue of a regular SL problem has multiplicity one; eigenvalues lambda_0 < lambda_1 < ... -> +inf
Oscillation Theorem: eigenfunction y_n has exactly n zeros in (a,b) (regular SL, separated BC)
Completeness: eigenfunctions form an orthonormal basis of L**2((a,b), w dx); expansion f = sum c_n*y_n, c_n = int f*y_n*w dx/int y_n**2*w dx
Eigenfunction Expansion Convergence: f in C**2 satisfying BC => uniform and absolute convergence; f piecewise smooth => pointwise convergence to mean of one-sided limits
Parseval Identity: int f**2 w dx = sum c_n**2*norm(y_n)**2
Rayleigh Quotient: lambda = (int (p*y'**2 + q*y**2) dx + boundary terms)/int w*y**2 dx; lambda_0 = min over admissible y
Min-Max Principle: lambda_n = min over (n+1)-dim subspaces of max Rayleigh quotient
Eigenvalue Asymptotics (Weyl for SL): lambda_n ~ (n*pi/int_a^b sqrt(w/p) dx)**2 as n -> inf
Eigenvalue Comparison: increasing q or p raises each eigenvalue; increasing w lowers each eigenvalue
Hadamard Variation of Eigenvalue: d(lambda)/d(eps) = int (delta_p*y'**2 + delta_q*y**2 - lambda*delta_w*y**2) dx/int w*y**2 dx for normalized perturbation
Green's Function Spectral Expansion: G(x,s) = sum_n y_n(x)*y_n(s)/(lambda_n - lambda) (normalized in L**2_w)
Green's Function Construction: G(x,s) = y_1(x_<)*y_2(x_>)/(p*W) with y_1 satisfying left BC, y_2 right BC, p*W constant, for L y = f
Green's Function Jump Condition: G continuous at x = s, dG/dx jumps by -1/p(s) for L = -(p*y')' + q*y
Fredholm Alternative for BVP: L y = f with homogeneous self-adjoint BC has a solution iff f is orthogonal (L**2_w) to every solution of the homogeneous adjoint problem; solution then unique up to adding homogeneous solutions
Generalized Green's Function: if lambda = 0 is an eigenvalue with eigenfunction y_0, solve L G = delta(x - s) - y_0(x)*y_0(s)/norm(y_0)**2 with int G*y_0 = 0
Singular SL: endpoints with p(a) = 0 or infinite interval; Friedrichs boundary condition (boundedness) picks discrete spectrum for Legendre, Bessel; continuous spectrum for Schrodinger on R with decaying potential
Weyl Limit-Point/Limit-Circle: at a singular endpoint all solutions in L**2_w (limit circle: boundary condition needed) or only one (limit point: no BC)
Prufer Angle for SL: y = r*sin(theta), p*y' = r*cos(theta): theta' = cos**2/p + (lambda*w - q)*sin**2, eigenvalues correspond to theta(b) = theta(a) + n*pi (separated BC)
Shooting Method: solve IVP y'' = f(x, y, y'), y(a) = A, y'(a) = s; adjust s so that y(b; s) = B (secant/Newton on s); needs unique solvability of the BVP
Multiple Shooting: split [a,b] into subintervals with unknown initial values and matching conditions; improves stability for stiff or unstable IVPs
Finite-Difference BVP: y'' ~ (y_(i+1) - 2*y_i + y_(i-1))/h**2 gives tridiagonal system, O(h**2) accuracy
BVP Existence (Lipschitz): y'' = f(x, y) with abs(f_y) <= L and L*(b - a)**2/8 < 1 has a unique solution for Dirichlet data y(a) = A, y(b) = B
Maximum Principle for BVP: -y'' + c*y = 0 with c >= 0 on (a,b), y(a) = A, y(b) = B => min(A, B, 0) <= y <= max(A, B, 0); hence uniqueness of the Dirichlet problem
Sturm-Liouville Transformation to Schrodinger Form: Liouville transformation yields -u'' + Q*u = lambda*u (Q = q/w + ...)
Inverse Sturm-Liouville (Borg): the spectra of two BC choices determine q uniquely; Gelfand-Levitan integral equation recovers q from spectral data
Eigenvalue Counting (Dirichlet): N(lambda) = #{lambda_n < lambda} ~ sqrt(lambda)*(b - a)/pi

Standard Sturm-Liouville Eigenproblem Table:

| problem | eigenvalues and eigenfunctions |
|---|---|
| **Interval Problems for y'' + lambda*y = 0 on [0, L]** | |
| Dirichlet y(0) = y(L) = 0 | lambda_n = (n*pi/L)**2, y_n = sin(n*pi*x/L), n = 1, 2, ...; norm**2 = L/2 |
| Neumann y'(0) = y'(L) = 0 | lambda_n = (n*pi/L)**2, y_n = cos(n*pi*x/L), n = 0, 1, ...; norm**2 = L/2 (n >= 1), L (n = 0) |
| Mixed y(0) = 0, y'(L) = 0 | lambda_n = ((n + 1/2)*pi/L)**2, y_n = sin((n + 1/2)*pi*x/L), n = 0, 1, ... |
| Mixed y'(0) = 0, y(L) = 0 | lambda_n = ((n + 1/2)*pi/L)**2, y_n = cos((n + 1/2)*pi*x/L), n = 0, 1, ... |
| Periodic y(0) = y(L), y'(0) = y'(L) | lambda_n = (2*n*pi/L)**2, eigenfunctions cos(2*n*pi*x/L), sin(2*n*pi*x/L) (double for n >= 1) |
| Antiperiodic y(0) = -y(L), y'(0) = -y'(L) | lambda_n = ((2*n + 1)*pi/L)**2, cos and sin of (2*n + 1)*pi*x/L (double) |
| Robin y(0) = 0, y'(L) + h*y(L) = 0 (h > 0) | lambda = k**2, k roots of tan(k*L) = -k/h, y = sin(k*x) |
| Robin y'(0) - h*y(0) = 0, y'(L) + h*y(L) = 0 (h > 0) | k roots of tan(k*L) = 2*h*k/(k**2 - h**2), y = k*cos(k*x) + h*sin(k*x) |
| Dirichlet on [a, b] | lambda_n = (n*pi/(b - a))**2, y_n = sin(n*pi*(x - a)/(b - a)) |
| Dirichlet with -y'' + c*y | lambda_n = (n*pi/L)**2 + c |
| Dirichlet for y'' + lambda*y = 0 on [0, pi] | lambda_n = n**2, y = sin(n*x); Fourier sine series basis |
| Fourier series on [-pi, pi] | basis 1, cos(n*x), sin(n*x), eigenvalue n**2 under periodic BC |
| **Weighted and Euler-Type Problems** | |
| (x*y')' + (lambda/x)*y = 0 on [1, e], y(1) = y(e) = 0 | lambda_n = (n*pi)**2, y_n = sin(n*pi*ln x), weight 1/x |
| x**2*y'' + x*y' + lambda*y = 0 on [1, b], Dirichlet | lambda_n = (n*pi/ln b)**2, y_n = sin(n*pi*ln x/ln b) |
| x**2*y'' + 2*x*y' + lambda*y = 0, y(1) = y(e) = 0 | lambda_n = 1/4 + (n*pi)**2, y_n = x**(-1/2)*sin(n*pi*ln x) |
| Cauchy-Euler eigenproblem on [1,2] | transform t = ln x gives constant coefficient problem |
| **Classical Singular Problems** | |
| Legendre ((1 - x**2)*y')' + lambda*y = 0 on [-1, 1], y bounded | lambda_n = n*(n + 1), y_n = P_n(x), weight 1 |
| Associated Legendre | lambda_n = n*(n + 1), y = P_n^m, n >= abs(m) |
| Bessel (x*y')' + (lambda*x - nu**2/x)*y = 0 on [0, 1], y(1) = 0 | lambda = j_(nu,k)**2, y = J_nu(j_(nu,k)*x), weight x |
| Bessel with Neumann y'(1) = 0 | lambda = (j'_(nu,k))**2, zeros of J_nu'; for nu = 0 also lambda = 0 with y = 1 |
| Bessel with Robin y'(1) + h*y(1) = 0 | lambda = k**2 where k*J_nu'(k) + h*J_nu(k) = 0 |
| Laguerre (x*e**(-x)*y')' + n*e**(-x)*y = 0 | lambda_n = n, y = L_n(x), weight e**(-x) on [0, inf) |
| Hermite (e**(-x**2)*y')' + 2*n*e**(-x**2)*y = 0 | lambda_n = 2*n, y = H_n(x), weight e**(-x**2) on R |
| Chebyshev ((1 - x**2)**(1/2)*y')' + n**2*(1 - x**2)**(-1/2)*y = 0 | lambda_n = n**2, y = T_n(x), weight (1 - x**2)**(-1/2) |
| Quantum harmonic oscillator -psi'' + x**2*psi = E*psi on R | E_n = 2*n + 1, psi_n = H_n(x)*e**(-x**2/2) |
| Radial hydrogen-like (Laguerre) | E_n = -1/(2*n**2) (atomic units), R_(nl) involves L_(n-l-1)^(2*l+1) |
| Particle in a box -psi'' = E*psi, psi(0) = psi(L) = 0 | E_n = (n*pi/L)**2 (units hbar = 2*m = 1), n = 1, 2, ... |
| Finite square well V = -V_0 on abs(x) < a (hbar = 1, 2*m = 1) | k = sqrt(E + V_0), kappa = sqrt(-E): even states k*tan(k*a) = kappa, odd states -k*cot(k*a) = kappa; finitely many bound states, at least one |
| Delta potential -psi'' - g*delta(x)*psi = E*psi | single bound state psi = e**(-g*abs(x)/2), E = -g**2/4 (g > 0) |
| Poschl-Teller -psi'' - l*(l + 1)*sech**2(x)*psi = E*psi | bound states E = -(l - j)**2, j = 0..l-1; reflectionless for integer l |
| Morse potential V = D*(1 - e**(-a*x))**2 | E_n = hbar*w*(n + 1/2) - (hbar*w*(n + 1/2))**2/(4*D), w = a*sqrt(2*D/m) |
| Airy-type (linear potential) -psi'' + x*psi = E*psi on x > 0, psi(0) = 0 | E_n = -a_n where a_n are zeros of Ai (negative) so E_n = abs(a_n) |
| Dirichlet eigenvalue on unit disk | j_(m,k)**2 with eigenfunctions J_m(j_(m,k)*r)*e**(i*m*theta); lowest j_(0,1)**2 = 5.7832 |
| Mathieu characteristic values | a_n(q), b_n(q) as eigenvalues for periodic/antiperiodic BC |
| Dirichlet on [0,1] with -y'' + q*y, q constant | lambda_n = (n*pi)**2 + q |

==================== NONLINEAR SPECIAL ODES: PAINLEVE, EMDEN-FOWLER, LIENARD AND ELLIPTIC-FUNCTION EQUATIONS ====================

Nonlinear Special ODE Rules:

Painleve Test: movable singularities of all solutions are poles (no movable branch points or essential singularities); necessary for integrability of many ODEs
Painleve Classification (Painleve, Gambier): second-order y'' = R(t, y, y') rational in y, y', analytic in t, with Painleve property reduces to Riccati/linear/elliptic types or to one of the six Painleve equations P_I..P_VI
Painleve Transcendents Irreducibility: for generic parameters P_I..P_VI solutions are not expressible via classical functions (Umemura, Nishioka)
Painleve Hamiltonian Structure: each P_J is the isomonodromic deformation equation of a linear ODE and has a polynomial Hamiltonian (Okamoto)
Painleve Backlund Transformations: P_II, P_III, P_IV, P_V, P_VI admit affine Weyl group symmetry generating rational and special-function solutions
Abel Equation of the Second Kind: y*y' - y = R(x) is the canonical form of the second-kind Abel equation (first kind: y' = f_3*y**3 + f_2*y**2 + f_1*y + f_0)
Weierstrass Equation: (y')**2 = 4*y**3 - g_2*y - g_3 => y = P(x + c; g_2, g_3)
Jacobi Elliptic Functions as Solutions: sn' = cn*dn, cn' = -sn*dn, dn' = -k**2*sn*cn; sn**2 + cn**2 = 1, dn**2 + k**2*sn**2 = 1
Elliptic ODE Quartic Form: (y')**2 = (1 - y**2)*(1 - k**2*y**2) => y = sn(x + c, k)
Duffing Conservative Energy: x'' + alpha*x + beta*x**3 = 0 has first integral E = x'**2/2 + alpha*x**2/2 + beta*x**4/4
Lienard Theorem: x'' + f(x)*x' + g(x) = 0, f even, g odd, g(x)*x > 0 (x != 0), F(x) = int_0^x f odd with single positive zero a and F -> inf monotone for x > a => unique stable limit cycle
Lienard Transformation: x'' + f(x)*x' + g(x) = 0 <=> x' = y - F(x), y' = -g(x), F = int_0^x f
Van der Pol Relaxation Limit: mu >> 1: period T ~ (3 - 2*ln 2)*mu, slow manifold y = x**3/3 - x
Van der Pol Small mu: limit cycle amplitude 2 + O(mu**2), frequency 1 - mu**2/16 + O(mu**4)
Bendixson-Dulac Criterion: if div(B*F) has one sign and is not identically zero on a simply connected region, the planar system x' = F has no closed orbit there
Emden-Fowler Equation: y'' = A*x**n*y**m has first integrals/reductions via the scaling group x -> a*x, y -> a**((n+2)/(1-m))*y
Emden-Chandrasekhar Equation: y'' + (2/x)*y' + y**n = 0 reduces to an autonomous 2D system via t = ln x, y = x**(-2/(n-1))*w, solvable for n = 0, 1, 5 in closed form
Lane-Emden Radius (finite surface): for 0 <= n < 5 the solution has a first zero xi_1 (n = 0: sqrt(6); n = 1: pi; n = 5: infinite)
Riccati-Schwarzian Relation: if y_1, y_2 solve y'' + q*y = 0 then w = y_2/y_1 satisfies the Schwarzian equation S(w) = 2*q with S(w) = w'''/w' - (3/2)*(w''/w')**2
Schwarzian Invariance: S(M(w)) = S(w) for Mobius M(w) = (a*w + b)/(c*w + d), ad - bc != 0
Schwarzian Chain Rule: S(f o g) = (S(f) o g)*g'**2 + S(g)
Ermakov-Pinney Equation: y'' + q(x)*y = c/y**3 has general solution y = sqrt(A*u**2 + 2*B*u*v + C*v**2) with u, v solving z'' + q*z = 0, A*C - B**2 = c/W**2
Ermakov Invariant: for rho'' + w**2*rho = 1/rho**3 and x'' + w**2*x = 0: I = (1/2)*((rho*x' - rho'*x)**2 + (x/rho)**2) is constant
Hill-Type Parametric Resonance: x'' + w_0**2*(1 + h*cos(gamma*t))*x = 0 unstable near gamma = 2*w_0/n (primary tongue gamma = 2*w_0, growth rate h*w_0/4)
Kapitza Effective Potential: x'' = -V'(x) + a*w*cos(w*t)*f(x) has averaged effective potential V + (a**2/(4*w**2))*f(x)**2 (fast vibration limit)
Hamiltonian Systems Rule: q' = dH/dp, p' = -dH/dq; H conserved, flow symplectic and volume preserving (Liouville's theorem)
Poincare Recurrence Theorem: volume-preserving flow on a bounded set returns arbitrarily close to initial points infinitely often (almost all)
Noether Theorem (mechanics): continuous symmetry of L(q, q', t) gives a conserved quantity; time translation -> energy, space translation -> momentum, rotation -> angular momentum
Lagrangian to Hamiltonian: H(q,p) = p*q' - L with p = dL/dq' (Legendre transform, L strictly convex in q')
Euler-Lagrange Equation: d/dt(dL/dq') - dL/dq = 0
Euler Rigid Body Equations: I_1*w_1' = (I_2 - I_3)*w_2*w_3 and cyclic permutations; kinetic energy and squared angular momentum are conserved
Liouville-Arnold Theorem: Hamiltonian system with n independent Poisson-commuting integrals on a compact connected level set is integrable by quadratures; motion is quasi-periodic on an n-torus (action-angle variables)
KAM Theorem: for a nondegenerate integrable Hamiltonian H_0(I) + eps*H_1 with analytic perturbation, most (positive-measure) invariant tori with Diophantine frequencies persist, deformed, for small eps
Diophantine Condition: abs(k . w) >= gamma/abs(k)**tau for all nonzero integer k, tau >= n - 1
Birkhoff Normal Form: near an elliptic equilibrium, symplectic changes remove nonresonant terms to arbitrary finite order
Poincare-Birkhoff Theorem: an area-preserving twist map of the annulus has at least two fixed points
Arnold Diffusion: in more than two degrees of freedom, KAM tori do not confine orbits; slow drift can occur along resonance webs (generic expectation, proven in classes)
Smale Horseshoe: transversal homoclinic point of a planar diffeomorphism implies an invariant Cantor set conjugate to the full shift on two symbols
Melnikov Method: M(t_0) = int_(-inf..inf) f(q_0(t)) ^ g(q_0(t), t + t_0) dt; simple zero => transversal homoclinic intersection => chaos for small perturbation
Lyapunov Exponent: lambda = lim_(t->inf) (1/t)*ln(abs(delta(t))/abs(delta(0))); positive for chaotic orbits
Kaplan-Yorke Dimension: D_KY = j + (lambda_1 + ... + lambda_j)/abs(lambda_(j+1)), j largest with nonnegative partial sum
Sharkovskii Ordering: 3 > 5 > 7 > ... > 2*3 > 2*5 > ... > 4*3 > ... > 8 > 4 > 2 > 1; period 3 implies all periods (continuous map of the interval)
Li-Yorke Theorem: continuous interval map with a period-3 point has chaotic orbits of all periods
Feigenbaum Constants: period-doubling cascade ratio delta = 4.669201609... and scaling alpha = 2.502907875... (universal for unimodal maps)

Special Nonlinear ODE Table:

| equation | solution / key facts |
|---|---|
| **Painleve Equations** | |
| P_I: y'' = 6*y**2 + t | no parameters; Boutroux tritronquee solutions with pole-free sectors; asymptotics y ~ +-sqrt(-t/6) |
| P_II: y'' = 2*y**3 + t*y + alpha | alpha = 0: y = 0 is a solution; Airy-function solutions for alpha = n + 1/2; rational solutions for integer alpha |
| P_II rational solutions | alpha = 0: y = 0; alpha = 1: y = -1/t; alpha = 2: y = 1/t - 3*t**2/(t**3 + 4) |
| P_II Hastings-McLeod solution | alpha = 0: y ~ Ai(t) as t -> +inf, y ~ sqrt(-t/2) as t -> -inf (Tracy-Widom distribution connection) |
| P_II Backlund transformation | y_(alpha+1) = -y_alpha - (alpha + 1/2)/(y_alpha' + y_alpha**2 + t/2) |
| P_III: y'' = y'**2/y - y'/t + (alpha*y**2 + beta)/t + gamma*y**3 + delta/y | four parameters; special solutions via Bessel functions; reduces to D_6 normal form |
| P_IV: y'' = y'**2/(2*y) + (3/2)*y**3 + 4*t*y**2 + 2*(t**2 - alpha)*y + beta/y | Hermite/parabolic cylinder special solutions; rational solutions on the Okamoto lattice |
| P_V: y'' = (1/(2*y) + 1/(y - 1))*y'**2 - y'/t + ((y - 1)**2/t**2)*(alpha*y + beta/y) + gamma*y/t + delta*y*(y + 1)/(y - 1) | Kummer/Whittaker special solutions; delta = 0 reduces to P_III |
| P_VI | y'' = (1/2)*(1/y + 1/(y-1) + 1/(y-t))*y'**2 - (1/t + 1/(t-1) + 1/(y-t))*y' + y*(y-1)*(y-t)/(t**2*(t-1)**2)*(alpha + beta*t/y**2 + gamma*(t-1)/(y-1)**2 + delta*t*(t-1)/(y-t)**2); Gauss hypergeometric special solutions |
| KdV self-similar reduction | u = (3*t)**(-2/3)*U(z), z = x/(3*t)**(1/3), leads to P_II; stationary KdV traveling waves lead to Weierstrass elliptic functions |
| Painleve and random matrices | Tracy-Widom F_2(s) = exp(-int_s^inf (x - s)*q(x)**2 dx), q = Hastings-McLeod solution of P_II |
| **Emden-Fowler and Related** | |
| Lane-Emden n = 0 | y = 1 - x**2/6, first zero sqrt(6) approx 2.449 |
| Lane-Emden n = 1 | y = sin(x)/x, first zero pi |
| Lane-Emden n = 5 | y = (1 + x**2/3)**(-1/2), infinite radius, finite mass |
| Lane-Emden n = 2, 3, 4 | numerical: first zeros 4.3529, 6.8968, 14.9716 |
| Lane-Emden n = 3 (Eddington) | xi_1 = 6.89685, -xi_1**2*theta'(xi_1) = 2.01824 |
| Lane-Emden series | theta = 1 - x**2/6 + n*x**4/120 - n*(8*n - 5)*x**6/15120 + ... |
| Thomas-Fermi y'' = y**(3/2)/sqrt(x), y(0) = 1, y(inf) = 0 | no closed form; y'(0) = -1.5880710...; Sommerfeld approximate y ~ 144/x**3 at large x (exact solution of the singular branch) |
| Gelfand-Bratu y'' + lambda*e**y = 0, y(0) = y(1) = 0 | y = -2*ln(cosh((x - 1/2)*theta/2)/cosh(theta/4)) with theta = sqrt(2*lambda)*cosh(theta/4); two solutions for 0 < lambda < lambda_c = 3.5138, none for lambda > lambda_c |
| **Duffing, Van der Pol, Lienard** | |
| Undamped Duffing x'' + alpha*x + beta*x**3 = 0 | x = A*cn(Omega*t, k) (beta > 0, alpha > 0): Omega**2 = alpha + beta*A**2, k**2 = beta*A**2/(2*(alpha + beta*A**2)) |
| Hardening Duffing frequency | w ~ sqrt(alpha)*(1 + 3*beta*A**2/(8*alpha)) (small amplitude) |
| Double-well Duffing x'' = x - x**3 | equilibria 0 (saddle), +-1 (centers); homoclinic x = sqrt(2)*sech(t); energy E = x'**2/2 - x**2/2 + x**4/4 |
| Duffing forced harmonic balance | A**2*((alpha - w**2 + 3*beta*A**2/4)**2 + (delta*w)**2) = F**2 for x'' + delta*x' + alpha*x + beta*x**3 = F*cos(w*t) |
| Duffing jump phenomenon | up to three amplitude branches (two stable, one unstable) for a frequency range, hysteresis |
| Van der Pol x'' - mu*(1 - x**2)*x' + x = 0 | origin unstable focus/node for mu > 0; unique stable limit cycle (Lienard); small mu amplitude 2 |
| Rayleigh equation x'' + (x'**2/3 - 1)*x' + x = 0 | differentiating and setting y = x' gives Van der Pol y'' + (y**2 - 1)*y' + y = 0 (mu = 1); unique limit cycle |
| Lienard equation x'' + f(x)*x' + x = 0 with f quadratic | at most one limit cycle (Lins-de Melo-Pugh) |
| Pendulum with torque and damping theta'' + delta*theta' + sin(theta) = I | for I < 1 two equilibria sin(theta) = I; for I > 1 only rotating motion; hysteresis between rotating and equilibrium states for small delta |
| Josephson junction (RCSJ) | same equation as damped driven pendulum; hysteretic I-V curve |
| Mathieu parametric oscillator | Floquet instability tongues around a = n**2, q = 0 |
| Inverted pendulum with vibrating pivot (Kapitza) | stabilized when a**2*w**2 > 2*g*l (small a/l, large w) |
| Rayleigh-Plesset (bubble) R*R'' + (3/2)*R'**2 = (p_B - p_inf)/rho | Rayleigh collapse time t_c = 0.915*R_0*sqrt(rho/Delta p) |
| Michaelis-Menten-Henri: s' = -V*s/(K + s) | implicit: K*ln(s_0/s) + (s_0 - s) = V*t; solution s = K*W((s_0/K)*e**((s_0 - V*t)/K)) with Lambert W |
| Lambert W solution of y' = -y/(1 + y) type | y*e**y = C*e**(-t): y = W(C*e**(-t)) |
| Clausius-Clapeyron/Antoine style | d ln p/dT = L/(R*T**2) => p = p_0*exp(-(L/R)*(1/T - 1/T_0)) |
| Chemostat/Monod growth | S' = D*(S_0 - S) - mu_max*S*x/(Y*(K + S)); washout stability condition |
| Chua circuit | 3-D piecewise-linear system with double-scroll chaotic attractor |
| Moore-Spiegel, Chen, Lu and Sprott systems | named 3-D chaotic flows with quadratic nonlinearities and strange attractors |
| Lane-Emden critical exponent y'' + ((N - 1)/x)*y' + y**p = 0, y(0) = 1, N > 2 | p = (N + 2)/(N - 2): y = (1 + x**2/(N*(N - 2)))**(-(N - 2)/2) (exact positive entire solution) |

==================== STABILITY, BIFURCATION, CHAOS AND NAMED DYNAMICAL MODELS ====================

Stability and Dynamics Rules:

Lyapunov Stability Definitions: x_* stable if for each eps exists delta with abs(x(0) - x_*) < delta => abs(x(t) - x_*) < eps for t >= 0; asymptotically stable if also x(t) -> x_*
Lyapunov Direct Method (stability): V continuous, V(x_*) = 0, V > 0 elsewhere, V' <= 0 along orbits => x_* stable
Lyapunov Direct Method (asymptotic): V' < 0 for x != x_* => asymptotically stable; if V radially unbounded => globally asymptotically stable
LaSalle Invariance Principle: V' <= 0 on a compact positively invariant set => orbits tend to the largest invariant set inside {V' = 0}
Chetaev Instability Theorem: V > 0 in a region near x_*, V = 0 on its boundary there, V' > 0 in the region => x_* unstable
Lyapunov Indirect Method: x' = f(x), A = Df(x_*): all Re(lambda) < 0 => asymptotically stable; some Re(lambda) > 0 => unstable; Re = 0 undecided
Lyapunov Function for Linear Systems: A Hurwitz => V = x**T*P*x with A**T*P + P*A = -Q (Q > 0) is a strict Lyapunov function
Hartman-Grobman Theorem: near a hyperbolic equilibrium the flow is topologically conjugate to the linearized flow (homeomorphism, in general not differentiable)
Stable Manifold Theorem: hyperbolic equilibrium has local stable and unstable manifolds, tangent to E_s and E_u, as smooth as f
Center Manifold Theorem: eigenspace E_c of dimension k yields an invariant C**r manifold tangent to E_c; reduced dynamics y' = g(y, h(y)) decides stability
Center Manifold Approximation: for y' = B*y + f(y, z), z' = C*z + g(y, z) (B on the center space, C hyperbolic) the graph z = h(y) satisfies Dh(y)*(B*y + f(y, h)) = C*h + g(y, h), h(0) = Dh(0) = 0, solved order by order
Poincare-Bendixson Theorem: bounded orbit of a planar C**1 flow with finitely many equilibria in its omega-limit set either tends to an equilibrium, is periodic, or the omega-limit set contains equilibria and connecting orbits (homoclinic/heteroclinic cycle)
Poincare-Bendixson Corollary: planar systems cannot be chaotic; every bounded omega-limit set with no equilibrium is a periodic orbit
Index Theory: Poincare index of a closed orbit is +1; a periodic orbit encloses equilibria with indices summing to +1 (saddle -1; node, focus, center +1)
Bendixson Negative Criterion: div f != 0 with constant sign on simply connected D => no periodic orbit in D
Gradient Systems: x' = -grad V(x) have no periodic orbits; V strictly decreases except at equilibria
Hamiltonian Planar Systems: x' = H_y, y' = -H_x: centers at strict local extrema of H, saddles at saddle points of H
Reversible Systems: if R(x, y) = (-x, y) reverses time then orbits symmetric about x = 0 near a center persist as a center under perturbation
Normal Form Saddle-Node: x' = mu + x**2; equilibria x = +-sqrt(-mu) for mu < 0; none for mu > 0
Normal Form Transcritical: x' = mu*x - x**2; equilibria 0 and mu exchanging stability
Normal Form Supercritical Pitchfork: x' = mu*x - x**3; equilibrium 0 stable for mu < 0, stable branches +-sqrt(mu) for mu > 0
Normal Form Subcritical Pitchfork: x' = mu*x + x**3 - x**5; hysteresis loop; unstable branches +-sqrt(-mu) for mu < 0
Normal Form Hopf (polar): r' = mu*r - r**3, theta' = w; supercritical: stable limit cycle radius sqrt(mu) for mu > 0
Normal Form Hopf (subcritical): r' = mu*r + r**3 - r**5; for -1/4 < mu < 0 unstable cycle r**2 = (1 - sqrt(1 + 4*mu))/2 and stable large cycle r**2 = (1 + sqrt(1 + 4*mu))/2 (hysteresis, jump to large cycle)
Hopf Bifurcation Theorem: eigenvalues cross the imaginary axis at +-i*w transversally and first Lyapunov coefficient l_1 != 0 => periodic orbits of amplitude proportional to sqrt(abs(mu)); l_1 < 0 supercritical (stable cycle), l_1 > 0 subcritical (unstable cycle)
First Lyapunov Coefficient (planar x' = -w*y + f(x,y), y' = w*x + g(x,y)): l_1 = (1/16)*(f_xxx + f_xyy + g_xxy + g_yyy) + (1/(16*w))*(f_xy*(f_xx + f_yy) - g_xy*(g_xx + g_yy) - f_xx*g_xx + f_yy*g_yy), derivatives at the equilibrium (Guckenheimer-Holmes)
Bogdanov-Takens Bifurcation: double-zero eigenvalue; unfolding x' = y, y' = mu_1 + mu_2*y + x**2 +- x*y includes saddle-node, Hopf and homoclinic curves
Cusp Bifurcation: x' = mu_1 + mu_2*x - x**3 gives fold curves meeting at a cusp point; bistability region
Period-Doubling (Flip) Bifurcation: Floquet multiplier crosses -1; period-2 cycle appears
Neimark-Sacker Bifurcation: discrete map with complex multiplier crossing the unit circle gives invariant closed curve
Homoclinic Bifurcation: saddle loop forms periodic orbit of period -> inf as mu -> mu_c; Shilnikov: saddle-focus homoclinic with Re(lambda_s)/Re(lambda_u) conditions gives horseshoes
SNIC (Saddle-Node on Invariant Circle): period T ~ C/sqrt(mu) as mu -> 0+ (square-root divergence, zero-frequency onset)
Fold Bifurcation of Cycles: two periodic orbits (stable and unstable) collide
Lyapunov-Schmidt Reduction: reduces bifurcation problem F(x, mu) = 0 near a singular point to finite-dimensional bifurcation equation
Normal Form Theory: x' = Ax + f(x) can be conjugated to remove nonresonant monomials; resonance condition lambda_j = sum m_i*lambda_i
Logistic Map: x_(n+1) = r*x_n*(1 - x_n): fixed point 1 - 1/r stable for 1 < r < 3; period doubling at r = 3, 1 + sqrt(6) = 3.449, accumulation r_inf = 3.5699; chaos beyond; period-3 window at r = 1 + sqrt(8) = 3.8284
Logistic Map r = 4: x_n = sin**2(2**n*theta*pi) exact solution; invariant density 1/(pi*sqrt(x*(1-x))); Lyapunov exponent ln 2
Henon Map: x' = 1 - a*x**2 + y, y' = b*x; classical a = 1.4, b = 0.3 strange attractor, Lyapunov exponents approx 0.42 and -1.62; fixed points x = (-(1-b) +- sqrt((1-b)**2 + 4a))/(2a)
Tent Map: x -> mu*min(x, 1 - x), mu = 2 full tent chaos with Lyapunov exponent ln 2
Standard Map: p' = p + K*sin(theta), theta' = theta + p'; area preserving; last KAM torus breaks near K approx 0.9716
Arnold Tongues: circle map theta' = theta + Omega - (K/(2*pi))*sin(2*pi*theta): mode-locking regions p/q widen with K, devil's staircase at K = 1
Sensitive Dependence: nearby orbits separate like e**(lambda_max*t); predictability horizon ~ (1/lambda_max)*ln(Delta/delta_0)
Strange Attractor Dimension: Lorenz attractor correlation/fractal dimension approx 2.06 (sigma=10, beta=8/3, rho=28)

Named Dynamical System Table:

| system | equilibria, invariants and chaos facts |
|---|---|
| **Lorenz, Rossler and Related Chaotic Flows** | |
| Lorenz x' = sigma*(y - x), y' = x*(rho - z) - y, z' = x*y - beta*z | equilibria origin and C_+- = (+-sqrt(beta*(rho-1)), +-sqrt(beta*(rho-1)), rho - 1) for rho > 1 |
| Lorenz divergence | div f = -(sigma + 1 + beta) < 0: phase volume shrinks as e**(-(sigma + 1 + beta)*t) |
| Lorenz origin stability | origin stable for rho < 1; pitchfork at rho = 1; C_+- stable for 1 < rho < rho_H |
| Lorenz Hopf point | rho_H = sigma*(sigma + beta + 3)/(sigma - beta - 1) = 24.7368 (sigma = 10, beta = 8/3) |
| Lorenz absorbing ellipsoid | trajectories enter bounded region: x**2 + y**2 + (z - sigma - rho)**2 <= C |
| Lorenz exponents (sigma=10, beta=8/3, rho=28) | lambda approx (0.906, 0, -14.572); Kaplan-Yorke D approx 2.062 |
| Lorenz at rho = 28 | equilibria C_+- = (+-6*sqrt(2), +-6*sqrt(2), 27) approx (+-8.485, +-8.485, 27) |
| Rossler x' = -y - z, y' = x + a*y, z' = b + z*(x - c) | classical a = 0.2, b = 0.2, c = 5.7: chaotic spiral attractor; period-doubling route as c increases |
| Rossler equilibria | x_+- = (c +- sqrt(c**2 - 4*a*b))/2, y = -x/a, z = x/a |
| Chen system x' = a*(y - x), y' = (c - a)*x - x*z + c*y, z' = x*y - b*z | a = 35, b = 3, c = 28 chaotic |
| Lu system x' = a*(y - x), y' = -x*z + c*y, z' = x*y - b*z | a = 36, b = 3, c = 20 chaotic; bridges Lorenz and Chen |
| Chua circuit x' = alpha*(y - x - f(x)), y' = x - y + z, z' = -beta*y | double scroll for alpha approx 15.6, beta approx 28, piecewise-linear f |
| Jerk equation x''' + 2.017*x'' - x'**2 + x = 0 | one of Sprott's algebraically simple chaotic flows (A = 2.017) |
| Double pendulum | 4D Hamiltonian system; chaotic above energy threshold, regular for small oscillations; normal modes for small angles |
| Double pendulum small-angle modes (equal m, l) | w**2 = (g/l)*(2 +- sqrt(2)) |
| Kicked rotor | standard map; chaos onset at K approx 1 (global); diffusion D approx K**2/2 for large K |
| Henon-Heiles x'' = -x - 2*x*y, y'' = -y - x**2 + y**2 | H = (p_x**2 + p_y**2)/2 + (x**2 + y**2)/2 + x**2*y - y**3/3; regular for E < 1/12, chaotic mixed above up to escape energy 1/6 |
| Lotka-Volterra x' = x*(a - b*y), y' = y*(-c + d*x) | equilibria (0,0) saddle, (c/d, a/b) center; first integral d*x - c*ln x + b*y - a*ln y; period T ~ 2*pi/sqrt(a*c) small orbits |
| Lotka-Volterra with logistic prey | x' = r*x*(1 - x/K) - b*x*y, y' = d*x*y - c*y: interior equilibrium x_* = c/d, stable focus/node (Lyapunov function exists) |
| Rosenzweig-MacArthur | x' = r*x*(1 - x/K) - a*x*y/(1 + a*h*x), y' = e*a*x*y/(1 + a*h*x) - m*y; paradox of enrichment (Hopf as K increases) |
| Competitive Lotka-Volterra x_i' = r_i*x_i*(1 - sum a_ij*x_j/K_i) | coexistence iff a_12 < K_1/K_2 and a_21 < K_2/K_1 (two species weak competition) |
| May-Leonard (cyclic competition) | heteroclinic cycle; stability of interior point depends on alpha + beta versus 2 |
| Kermack-McKendrick SIR S' = -beta*S*I/N, I' = beta*S*I/N - gamma*I, R' = gamma*I | R_0 = beta/gamma; epidemic grows iff R_0*S(0)/N > 1; final size (S(0) ~ N): ln(S_inf/N) = -R_0*(1 - S_inf/N) |
| SIR invariants | S + I + R = N; dI/dS = -1 + N/(R_0*S); peak I_max = N*(1 - (1 + ln R_0)/R_0) for S(0) ~ N, I(0) ~ 0 |
| SIS model I' = beta*I*(1 - I/N) - gamma*I | logistic: I_* = N*(1 - 1/R_0) endemic if R_0 > 1 |
| SEIR S' = -beta*S*I, E' = beta*S*I - sigma*E, I' = sigma*E - gamma*I | R_0 = beta*S_0/gamma (N-scaled); next generation matrix eigenvalue |
| SIR with vital dynamics (births = deaths = mu*N) | endemic equilibrium S_* = N/R_0 with R_0 = beta/(gamma + mu); damped oscillations of angular frequency approx sqrt(mu*(R_0 - 1)*(gamma + mu)) |
| Gompertz tumor growth N' = r*N*ln(K/N) | N = K*exp(ln(N_0/K)*e**(-r*t)) |
| Von Bertalanffy growth L' = k*(L_inf - L) | L = L_inf - (L_inf - L_0)*e**(-k*t) |
| Allee effect N' = r*N*(N/A - 1)*(1 - N/K) | strong Allee: extinction threshold A (unstable), carrying capacity K stable |
| Chemostat/Monod | mu(S) = mu_max*S/(K_s + S); washout equilibrium stable iff D > mu(S_0) |
| Hodgkin-Huxley C*V' = I - g_Na*m**3*h*(V - E_Na) - g_K*n**4*(V - E_K) - g_L*(V - E_L) | gating x' = alpha_x*(1 - x) - beta_x*x; resting V approx -65 mV; Hopf bifurcation at I approx 9.8 uA/cm**2 |
| FitzHugh-Nagumo v' = v - v**3/3 - w + I, w' = eps*(v + a - b*w) | equilibrium where v - v**3/3 - (v + a)/b + I = 0; Hopf when 1 - v_*^2 = eps*b (trace zero); relaxation oscillations small eps |
| Morris-Lecar and Hindmarsh-Rose | 2D / 3D conductance-based reductions; bursting via slow-fast structure |
| Izhikevich neuron v' = 0.04*v**2 + 5*v + 140 - u + I, u' = a*(b*v - u) | reset v -> c, u -> u + d when v >= 30 mV; spiking/bursting repertoire |
| Brusselator x' = A + x**2*y - (B + 1)*x, y' = B*x - x**2*y | equilibrium (A, B/A); Hopf at B = 1 + A**2; stable limit cycle for B > 1 + A**2 |
| Oregonator, Lotka chemical oscillator, Schnakenberg | Hopf-driven chemical oscillations; Schnakenberg u' = a - u + u**2*v, v' = b - u**2*v, equilibrium (a + b, b/(a + b)**2) |
| Selkov glycolytic x' = -x + a*y + x**2*y, y' = b - a*y - x**2*y | equilibrium (b, b/(a + b**2)); Hopf when b**2 = (1 - 2*a ± sqrt(1 - 8*a))/2 |
| Gierer-Meinhardt / Turing kinetic conditions | kinetics stable (tr J < 0, det J > 0) but with diffusion unstable when d*f_u + g_v > 0 and (d*f_u + g_v)**2 > 4*d*det J |
| Goodwin oscillator | negative feedback loop with Hill function: oscillation requires Hill coefficient n > 8 for 3 stages |
| Repressilator | 3-gene ring with Hill repression; limit-cycle oscillations for sufficiently strong cooperativity |
| Toggle switch u' = a/(1 + v**n) - u, v' = a/(1 + u**n) - v | bistable for n > 1 and a large; symmetric saddle plus two stable states |
| Kuramoto model theta_i' = w_i + (K/N)*sum sin(theta_j - theta_i) | order parameter r*e**(i*psi) = (1/N) sum e**(i*theta_j); K_c = 2/(pi*g(0)) for unimodal frequency density g |
| Duffing-Holmes | x'' + delta*x' - x + x**3 = gamma*cos(w*t): Melnikov threshold gamma/delta > (4*cosh(pi*w/2))/(3*sqrt(2)*pi*w) |
| Pendulum nonlinear period | T = 4*K(sin(theta_0/2))/w_0 = 2*pi/w_0*(1 + theta_0**2/16 + 11*theta_0**4/3072 + ...) |
| Pendulum energy | E = theta'**2/2 - w_0**2*cos(theta); separatrix E = w_0**2 |
| Pendulum small-angle damped | theta'' + 2*zeta*w_0*theta' + w_0**2*theta = 0 |

==================== PHYSICAL AND BIOLOGICAL MODELS WITH CLOSED-FORM SOLUTIONS ====================

Physical Model Rules:

Damped Oscillator Parameters: x'' + 2*zeta*w_0*x' + w_0**2*x = 0; zeta < 1 underdamped, zeta = 1 critical, zeta > 1 overdamped
Quality Factor and Decay: Q = 1/(2*zeta); amplitude envelope e**(-zeta*w_0*t); energy decays at rate 2*zeta*w_0
Logarithmic Decrement: delta = ln(x_n/x_(n+1)) = 2*pi*zeta/sqrt(1 - zeta**2)
Steady-State Driven Response: x'' + 2*zeta*w_0*x' + w_0**2*x = (F/m)*cos(w*t) => amplitude A = (F/m)/sqrt((w_0**2 - w**2)**2 + (2*zeta*w_0*w)**2), phase tan(phi) = 2*zeta*w_0*w/(w_0**2 - w**2)
Resonance Peak: amplitude maximal at w_r = w_0*sqrt(1 - 2*zeta**2) (zeta < 1/sqrt(2)), A_max = (F/m)/(2*zeta*w_0**2*sqrt(1 - zeta**2))
Power Absorbed: mean power P = (F**2/(2*m))*(2*zeta*w_0*w**2)/((w_0**2 - w**2)**2 + (2*zeta*w_0*w)**2), maximum at w = w_0, bandwidth ~ 2*zeta*w_0
Conservation of Energy (Central Force): E = m*v**2/2 + V(r) constant; angular momentum L = m*r**2*theta' constant
Kepler Orbit Equation: u = 1/r satisfies u'' + u = G*M/h**2 (h = r**2 theta') => r = (h**2/(G*M))/(1 + e*cos(theta - theta_0))
Kepler Third Law: T**2 = 4*pi**2*a**3/(G*M) for elliptical orbit with semi-major axis a
Vis-Viva Equation: v**2 = G*M*(2/r - 1/a)
Kepler's Equation: M = E - e*sin(E) (mean anomaly M = n*t, eccentric anomaly E); r = a*(1 - e*cos E); tan(nu/2) = sqrt((1 + e)/(1 - e))*tan(E/2)
Orbit Energy: specific energy eps = v**2/2 - G*M/r = -G*M/(2*a) (ellipse), 0 (parabola), > 0 (hyperbola); eccentricity e = sqrt(1 + 2*eps*h**2/(G*M)**2)
Rocket Equation (Tsiolkovsky): dv = -v_e*d(ln m) => Delta v = v_e*ln(m_0/m_f)
Projectile with Linear Drag: m*v' = m*g - k*v => v(t) = v_t*(1 - e**(-k*t/m)) (falling, v_t = m*g/k)
Projectile with Quadratic Drag: m*v' = m*g - c*v**2 => v(t) = v_t*tanh(g*t/v_t), v_t = sqrt(m*g/c); distance fallen x = (v_t**2/g)*ln(cosh(g*t/v_t))
Rising Projectile with Quadratic Drag: m*v' = -m*g - c*v**2 => v = v_t*tan(atan(v_0/v_t) - g*t/v_t); max height (v_t**2/(2*g))*ln(1 + v_0**2/v_t**2)
Linear Drag Trajectory: x(t) = (m*v_x0/k)*(1 - e**(-k*t/m)), y(t) = -(m*g/k)*t + (m/k)*(v_y0 + m*g/k)*(1 - e**(-k*t/m))
Newton's Law of Cooling: T' = -k*(T - T_env) => T = T_env + (T_0 - T_env)*e**(-k*t)
Radioactive Decay: N' = -lambda*N => N = N_0*e**(-lambda*t); half-life t_1/2 = ln(2)/lambda; mean life 1/lambda
Bateman Equations (decay chain): N_n(t) = N_1(0)*sum_(i=1..n) c_i*e**(-lambda_i*t), c_i = (prod_(j=1..n-1) lambda_j)/prod_(j != i)(lambda_j - lambda_i) for distinct lambda_j
Secular Equilibrium: lambda_1 << lambda_2 => N_2/N_1 -> lambda_1/lambda_2 (activities equal)
Transient Equilibrium: lambda_1 < lambda_2 => N_2/N_1 -> lambda_1/(lambda_2 - lambda_1)
Two-Step Chain: N_1' = -lambda_1*N_1, N_2' = lambda_1*N_1 - lambda_2*N_2 => N_2 = N_1(0)*lambda_1/(lambda_2 - lambda_1)*(e**(-lambda_1*t) - e**(-lambda_2*t)), peak at t = ln(lambda_2/lambda_1)/(lambda_2 - lambda_1)
RC Circuit: R*C*V_c' + V_c = V_s => V_c = V_s + (V_0 - V_s)*e**(-t/(R*C)); time constant tau = R*C
RL Circuit: L*I' + R*I = V => I = (V/R)*(1 - e**(-R*t/L)); time constant L/R
Series RLC Circuit: L*q'' + R*q' + q/C = V(t); w_0 = 1/sqrt(L*C), zeta = (R/2)*sqrt(C/L); critical resistance R_c = 2*sqrt(L/C)
RLC Impedance: Z = R + i*(w*L - 1/(w*C)); resonance at w_0 = 1/sqrt(L*C), Q = (1/R)*sqrt(L/C)
Mass-Spring Frequency: m*x'' + k*x = 0 => w = sqrt(k/m), period 2*pi*sqrt(m/k); springs in parallel add k, in series add 1/k
Pendulum Small Angle: theta'' + (g/L)*theta = 0 => period 2*pi*sqrt(L/g)
Physical Pendulum: I*theta'' + m*g*d*sin(theta) = 0, small-angle period 2*pi*sqrt(I/(m*g*d))
Torsional Pendulum: I*theta'' + kappa*theta = 0, period 2*pi*sqrt(I/kappa)
Coupled Pendulums: x_1'' = -w_0**2*x_1 - kappa*(x_1 - x_2), x_2'' similar: modes w_0 (in phase) and sqrt(w_0**2 + 2*kappa) (anti-phase); beats at frequency difference
Brachistochrone and Tautochrone: cycloid x = R*(t - sin t), y = R*(1 - cos t); period of oscillation on an inverted cycloid is 4*pi*sqrt(R/g) independent of amplitude
Catenary and Hanging Cable: y = a*cosh((x - c)/a) + b with a = T_H/(w) (horizontal tension over weight per length)
Elastica / Euler Buckling: EI*y'''' + P*y'' = 0 on [0, L] pinned: critical load P_cr = pi**2*E*I/L**2; mode sin(pi*x/L)
Beam Equation: EI*y'''' = q(x); uniformly loaded simply supported beam y = q*x*(L**3 - 2*L*x**2 + x**3)/(24*E*I)
Cantilever Beam Deflection: end load P: y(x) = P*x**2*(3*L - x)/(6*E*I), tip deflection P*L**3/(3*E*I)
Euler-Bernoulli Beam Frequencies: simply supported w_n = (n*pi/L)**2*sqrt(E*I/(rho*A)); cantilever beta_n*L = 1.8751, 4.6941, 7.8548 (roots of cos(beta*L)*cosh(beta*L) = -1)
Hanging Chain Small Oscillations: y_tt = g*(x*y_x)_x (x from free end) gives modes J_0(2*w*sqrt(x/g)); frequencies from J_0(2*w*sqrt(L/g)) = 0
Free Fall in Gravitational Field: r'' = -G*M/r**2 radial: time to fall from rest at r_0: t = (pi/2)*sqrt(r_0**3/(2*G*M))
Escape Velocity: v_esc = sqrt(2*G*M/r); circular velocity sqrt(G*M/r)
Hohmann Transfer: Delta v_1 = sqrt(mu/r_1)*(sqrt(2*r_2/(r_1 + r_2)) - 1), Delta v_2 = sqrt(mu/r_2)*(1 - sqrt(2*r_1/(r_1 + r_2)))
Two-Body Reduction: relative motion r'' = -mu*r/abs(r)**3 with mu = G*(m_1 + m_2) reduced mass problem
Euler Three-Body Collinear and Lagrange Equilateral Solutions: exact periodic solutions with masses at rigid configuration rotating uniformly
Lagrange Points of Restricted Three-Body Problem: L_1, L_2, L_3 collinear (unstable), L_4, L_5 equilateral stable iff mass ratio mu < (1 - sqrt(23/27))/2 = 0.03852 (Routh criterion)
Chemical Kinetics Order Rules: rate = -d[A]/dt = k*[A]**n; half-life t_1/2 = ln 2/k (n = 1), 1/(k*[A]_0) (n = 2), [A]_0/(2*k) (n = 0)
Arrhenius Law: k = A*exp(-E_a/(R*T)); d ln k/dT = E_a/(R*T**2)
Michaelis-Menten Quasi-Steady State: v = V_max*[S]/(K_M + [S]), V_max = k_cat*[E]_T, K_M = (k_(-1) + k_cat)/k_1
Lineweaver-Burk: 1/v = (K_M/V_max)*(1/[S]) + 1/V_max (straight line)
Hill Equation: theta = [L]**n/(K**n + [L]**n); Hill coefficient n measures cooperativity
Competitive Inhibition: v = V_max*[S]/(K_M*(1 + [I]/K_i) + [S])
Drug Pharmacokinetics (one compartment, first order absorption): C(t) = (F*D*k_a/(V*(k_a - k_e)))*(e**(-k_e*t) - e**(-k_a*t)); t_max = ln(k_a/k_e)/(k_a - k_e)
Intravenous Infusion: C(t) = (R/(k_e*V))*(1 - e**(-k_e*t)); steady state R/(k_e*V)
Repeated Dosing Accumulation: accumulation factor 1/(1 - e**(-k_e*tau)) for dosing interval tau (first-order elimination)
Two-Compartment Model: bi-exponential C(t) = A*e**(-alpha*t) + B*e**(-beta*t), alpha, beta eigenvalues of the rate matrix
Compound Interest ODE: M' = r*M + s => M = (M_0 + s/r)*e**(r*t) - s/r; loan payoff time ln(s/(s - r*M_0))/r
Population with Harvesting: P' = r*P*(1 - P/K) - H: maximum sustainable yield H = r*K/4 at P = K/2; collapse for H > r*K/4
Tumor and Growth Laws: exponential, logistic, Gompertz, von Bertalanffy, Richards y' = r*y*(1 - (y/K)**nu) are standard growth models, all solvable by a power substitution
Richards Growth: y = K/(1 + Q*e**(-r*nu*t))**(1/nu) solves y' = r*y*(1 - (y/K)**nu)
Cable Equation Steady State: lambda**2*V'' = V => V = V_0*e**(-x/lambda), lambda = sqrt(r_m/r_i)
Hodgkin-Huxley Resting Equilibrium: V_rest solves sum_ion g_ion*(V - E_ion) = 0 at gating steady states
Tank Mixing Problem: V*c' = c_in*r - c*r (constant volume) => c = c_in + (c_0 - c_in)*e**(-r*t/V)
Tank with Changing Volume: V(t) = V_0 + (r_in - r_out)*t; c' + (r_out/V)*c = c_in*r_in/V solved by integrating factor (V/V_0)**(r_out/(r_in - r_out))
Torricelli Draining: A*h' = -a*sqrt(2*g*h) => sqrt(h) = sqrt(h_0) - (a/A)*sqrt(g/2)*t; empties at t = (A/a)*sqrt(2*h_0/g)
Hanging Mass on Spring with Gravity: x'' + w**2*x = g gives equilibrium shift x_eq = g/w**2
Light Damped Pendulum Energy Decay: energy E ~ E_0*e**(-gamma*t) with gamma = b/m (viscous damping)
Skydiver with Both Drags: v' = g - a*v - b*v**2 => v_t = (-a + sqrt(a**2 + 4*b*g))/(2*b)

==================== DELAY, FRACTIONAL, IMPULSIVE, STOCHASTIC, DAE AND LIE-SYMMETRY METHODS ====================

Generalized ODE Rules:

Delay Differential Equation (DDE): y'(t) = f(t, y(t), y(t - tau)) needs initial function on [-tau, 0]; solution space infinite-dimensional
Method of Steps: solve successively on [0,tau], [tau,2*tau], ..., each an ODE; solutions are piecewise smoother (C**k on [k*tau, (k+1)*tau])
Characteristic Equation of Linear DDE: y' = a*y + b*y(t - tau): lambda = a + b*e**(-lambda*tau); infinitely many roots, finitely many in each right half-plane
Hayes Stability Theorem: y' = -b*y(t - tau) (b > 0) asymptotically stable iff 0 < b*tau < pi/2; Hopf at b*tau = pi/2 with frequency pi/(2*tau)
Lambert W Solution: lambda = a + W_k(b*tau*e**(-a*tau))/tau gives the characteristic roots of y' = a*y + b*y(t - tau)
Wright's Equation: y' = -alpha*y(t - 1)*(1 + y(t)): Hopf bifurcation at alpha = pi/2; Wright proved global attractivity of 0 for alpha <= 3/2, Wright's conjecture extends this to alpha < pi/2
Hutchinson (Delayed Logistic): y' = r*y*(1 - y(t - tau)/K): equilibrium K stable iff r*tau < pi/2, periodic solutions beyond
Mackey-Glass Equation: x' = beta*x(t - tau)/(1 + x(t - tau)**n) - gamma*x: chaotic for tau approx 17, n = 10, beta = 0.2, gamma = 0.1
Neutral DDE: d/dt(y(t) - c*y(t - tau)) = f(t, y, y(t - tau)); stability requires abs(c) < 1 for the neutral part
Distributed Delay: y' = -int_0^inf k(s)*y(t - s) ds with k an exponential kernel reduces to an ODE system (linear chain trick)
State-Dependent Delay: tau = tau(y(t)); solution theory via C**1 semiflow on a solution manifold
Impulsive ODE: x' = f(t, x) for t != t_k, x(t_k+) = x(t_k-) + I_k(x(t_k-)); piecewise continuous, left-continuous solutions
Impulsive Linear Solution: x' = A*x, x(t_k+) = (I + B_k)*x(t_k-) => for t_k < t <= t_(k+1): x(t) = e**(A*(t - t_k))*(I + B_k)*e**(A*(t_k - t_(k-1)))*...*(I + B_1)*e**(A*t_1)*x_0
Periodic Impulses Stability: x' = A*x with impulse (I + B) every T: stable iff spectral radius of (I + B)*e**(A*T) < 1
Pulsed Vaccination / Dosing: x' = -k*x, x(nT+) = x(nT-) + D: steady-state peak D/(1 - e**(-k*T)), trough D*e**(-k*T)/(1 - e**(-k*T))
Hybrid (Switched) Systems: x' = A_sigma(t)*x; common quadratic Lyapunov function sufficient for stability under arbitrary switching; dwell time conditions otherwise
Filippov Solutions: discontinuous x' = f(x) replaced by differential inclusion x' in convex hull of limiting values; sliding mode on discontinuity surface
Riemann-Liouville Fractional Integral: I**alpha f(t) = (1/Gamma(alpha))*int_0^t (t - s)**(alpha - 1)*f(s) ds, alpha > 0
Riemann-Liouville Derivative: D**alpha f = d**n/dt**n I**(n - alpha) f, n = ceil(alpha)
Caputo Derivative: ^C D**alpha f = I**(n - alpha) f**(n), n = ceil(alpha); Caputo accepts classical initial conditions
Caputo-RL Relation: ^C D**alpha f = D**alpha (f - sum_(k=0..n-1) f**(k)(0)*t**k/k!)
Fractional Power Rule: D**alpha t**p = Gamma(p + 1)/Gamma(p + 1 - alpha) * t**(p - alpha) for p > -1; Caputo derivative of constant is 0
Laplace Transform of Caputo Derivative: L{^C D**alpha f} = s**alpha*F(s) - sum_(k=0..n-1) s**(alpha - 1 - k)*f**(k)(0)
Laplace Transform of Riemann-Liouville Derivative: L{D**alpha f} = s**alpha*F(s) - sum_(k=0..n-1) s**k*(D**(alpha - 1 - k) f)(0)
Mittag-Leffler Function: E_(alpha,beta)(z) = sum_(k=0..inf) z**k/Gamma(alpha*k + beta); E_(1,1)(z) = e**z; E_(2,1)(-z**2) = cos z; E_(1/2,1)(z) = e**(z**2)*erfc(-z)
Laplace Transform of Mittag-Leffler: L{t**(beta - 1)*E_(alpha,beta)(-lambda*t**alpha)} = s**(alpha - beta)/(s**alpha + lambda), Re(s) > lambda**(1/alpha)
Fractional Linear ODE: ^C D**alpha y + lambda*y = f(t), 0 < alpha <= 1 => y = y_0*E_alpha(-lambda*t**alpha) + int_0^t (t - s)**(alpha - 1)*E_(alpha,alpha)(-lambda*(t - s)**alpha)*f(s) ds
Fractional Oscillator: ^C D**alpha y + w**2*y = 0, 1 < alpha <= 2, y(0) = 1, y'(0) = 0 => y = E_alpha(-w**2*t**alpha)
Mittag-Leffler Decay: E_alpha(-t) ~ 1/(Gamma(1 - alpha)*t) as t -> inf (0 < alpha < 1), algebraic (not exponential) relaxation
Fractional Stability (Matignon): ^C D**alpha x = A*x (0 < alpha < 1) asymptotically stable iff abs(arg(lambda_i)) > alpha*pi/2 for all eigenvalues
Fractional Existence: ^C D**alpha y = f(t, y) with Lipschitz f has unique continuous solution (Banach fixed point for Volterra integral form)
Abel-Volterra Form: ^C D**alpha y = f(t, y) <=> y(t) = sum y_k t**k/k! + (1/Gamma(alpha))*int_0^t (t - s)**(alpha - 1)*f(s, y(s)) ds
Stochastic Differential Equation (Ito): dX_t = mu(X_t, t) dt + sigma(X_t, t) dW_t; strong solution unique if mu, sigma Lipschitz with linear growth
Ito Isometry: E[(int_0^T f dW)**2] = E[int_0^T f**2 dt]
Ito Lemma: df(X_t, t) = (f_t + mu*f_x + (1/2)*sigma**2*f_xx) dt + sigma*f_x dW_t
Ito Product Rule: d(X*Y) = X dY + Y dX + d<X,Y>
Quadratic Variation: (dW)**2 = dt, dW*dt = 0, dt**2 = 0
Stratonovich-Ito Conversion: dX = sigma(X) o dW <=> dX = (1/2)*sigma*sigma' dt + sigma dW (Ito form)
Stratonovich Chain Rule: classical chain rule holds: d f(X) = f'(X) o dX
Feynman-Kac: u(x, t) = E[g(X_T) e**(-int_t^T V(X_s) ds) | X_t = x] solves u_t + L u - V u = 0, u(T) = g
Fokker-Planck from SDE: p_t = -(mu*p)_x + (1/2)*(sigma**2*p)_xx for dX = mu dt + sigma dW
Stochastic Euler-Maruyama: X_(n+1) = X_n + mu*h + sigma*sqrt(h)*xi_n, xi ~ N(0,1); strong order 1/2, weak order 1
Milstein Scheme: adds (1/2)*sigma*sigma'*((dW)**2 - h): strong order 1
Langevin Equation: m*v' = -gamma*v + sqrt(2*gamma*k_B*T)*xi(t) => OU velocity, stationary variance k_B*T/m, diffusion D = k_B*T/gamma (Einstein)
Einstein Relation: D = mu_mobility*k_B*T; mean-square displacement 2*d*D*t in d dimensions
Kolmogorov Backward Equation: u(x, t) = E[g(X_T) | X_t = x] satisfies u_t + mu*u_x + (1/2)*sigma**2*u_xx = 0
Girsanov Theorem: dW_t' = dW_t + theta_t dt is Brownian under Q with dQ/dP = exp(-int theta dW - (1/2) int theta**2 dt) (Novikov condition)
Stochastic Stability: dX = a*X dt + b*X dW is almost surely stable iff a < b**2/2 (Lyapunov exponent a - b**2/2); mean-square stable iff 2*a + b**2 < 0
Differential-Algebraic Equation (DAE): F(t, x, x') = 0 with F_(x') singular; semi-explicit x' = f(x, z), 0 = g(x, z)
DAE Index: differentiation index = minimal number of differentiations of F = 0 needed to get an ODE for x'; index-1 semi-explicit iff g_z invertible
DAE Index 2 Hessenberg: x' = f(x, z), 0 = g(x) with g_x*f_z invertible; constraint hidden, requires index reduction
Pendulum as DAE: x'' = -lambda*x, y'' = -lambda*y - g, x**2 + y**2 = L**2 (index 3); differentiate three times for lambda
Kronecker Canonical Form: linear constant pencil E*x' = A*x with det(s*E - A) not identically zero decomposes into ODE part and nilpotent part of index nu
Regular Pencil Solution: E*x' = A*x + f; nilpotent block N*z' = z + g => z = -sum_(k=0..nu-1) N**k*g**(k): requires f differentiable nu - 1 times
Implicit ODE (Singular Perturbation Link): eps*z' = g(x, z) with eps -> 0 gives DAE 0 = g(x, z) (reduced problem)
Lie Symmetry of ODE: one-parameter group x -> x + eps*xi(x, y), y -> y + eps*eta(x, y) mapping solutions to solutions; infinitesimal generator X = xi*d/dx + eta*d/dy
Lie Prolongation: X**(1) = X + (eta_x + (eta_y - xi_x)*y' - xi_y*y'**2)*d/dy'; symmetry iff X**(n)(F)|_(F = 0) = 0
Canonical Coordinates: for a symmetry with generator X find r, s with X r = 0, X s = 1; the ODE becomes ds/dr = G(r) (quadrature)
Order Reduction by Symmetry: n-th order ODE with one symmetry reduces to (n-1)-th order in invariants; n symmetries forming a solvable group give solution by quadratures (Lie)
Standard Symmetries: autonomous y'' = f(y, y') has X = d/dx; scale-invariant ODEs have X = x*d/dx + q*y*d/dy; homogeneous degree-0 ODEs y' = F(y/x) have X = x*d/dx + y*d/dy
Symmetry Algebra of y'' = 0: eight-dimensional sl(3, R) generated by d/dx, d/dy, x d/dx, y d/dy, x d/dy, y d/dx, x**2 d/dx + x*y d/dy, x*y d/dx + y**2 d/dy
Maximum Symmetry Dimensions: n-th order scalar ODE (n >= 2) has at most n + 4 point symmetries (n >= 3), 8 for n = 2; maximum attained iff linearizable to y**(n) = 0
Noether Correspondence for ODE: variational symmetries of the action yield first integrals I with dI/dt = 0 along solutions
Integrating Factor from Symmetry: if X = xi*d/dx + eta*d/dy is a symmetry of M dx + N dy = 0 then mu = 1/(xi*M + eta*N) is an integrating factor (where the denominator is nonzero)
Linearization Criterion (Lie): second-order ODE y'' = F(x, y, y') is linearizable by point transformation iff F is at most cubic in y' with two compatibility conditions on coefficients (Lie's criterion)
Linear ODE Symmetry: n-th order linear homogeneous ODE has the scaling symmetry y d/dy and the superposition symmetries sum c_i y_i(x) d/dy

==================== NUMERICAL METHODS FOR ODES ====================

Numerical ODE Rules:

Explicit Euler: y_(n+1) = y_n + h*f(t_n, y_n); order 1; stability function R(z) = 1 + z; region abs(1 + z) <= 1
Implicit (Backward) Euler: y_(n+1) = y_n + h*f(t_(n+1), y_(n+1)); order 1; R(z) = 1/(1 - z); A-stable and L-stable
Trapezoidal Rule (Crank-Nicolson): y_(n+1) = y_n + (h/2)*(f_n + f_(n+1)); order 2; R(z) = (1 + z/2)/(1 - z/2); A-stable, not L-stable
Implicit Midpoint Rule: y_(n+1) = y_n + h*f(t_n + h/2, (y_n + y_(n+1))/2); order 2; symplectic; same R as trapezoidal rule
Explicit Midpoint: y_(n+1) = y_n + h*f(t_n + h/2, y_n + (h/2)*f_n); order 2; R(z) = 1 + z + z**2/2
Heun (Improved Euler): y_(n+1) = y_n + (h/2)*(f_n + f(t_n + h, y_n + h*f_n)); order 2
Ralston Method (order 2): weights 1/4, 3/4, nodes 0, 2/3; minimizes the leading error constant for order 2
Classical Runge-Kutta RK4: y_(n+1) = y_n + (h/6)*(k_1 + 2*k_2 + 2*k_3 + k_4); order 4; R(z) = 1 + z + z**2/2 + z**3/6 + z**4/24
RK 3/8 Rule: order 4; k_2 = f(t + h/3, y + h*k_1/3), k_3 = f(t + 2*h/3, y - h*k_1/3 + h*k_2), k_4 = f(t + h, y + h*(k_1 - k_2 + k_3)); weights 1/8, 3/8, 3/8, 1/8
Kutta Third Order: nodes 0, 1/2, 1; weights 1/6, 2/3, 1/6; order 3
Butcher Tableau: c | A over b**T; explicit iff A strictly lower triangular; consistency sum_j a_ij = c_i, sum b_i = 1
Order Conditions (through 3): order 1: sum b_i = 1; order 2: sum b_i c_i = 1/2; order 3: sum b_i c_i**2 = 1/3 and sum b_i a_ij c_j = 1/6
Order Conditions (order 4): sum b_i c_i**3 = 1/4, sum b_i c_i a_ij c_j = 1/8, sum b_i a_ij c_j**2 = 1/12, sum b_i a_ij a_jk c_k = 1/24
Butcher Order Barriers: explicit RK of s stages attains order p <= s; order p = s only for s <= 4; order 5 needs 6 stages; order 6 needs 7; order 7 needs 9; order 8 needs 11 stages
Number of Order Conditions: orders 1..8 need 1, 2, 4, 8, 17, 37, 85, 200 conditions (rooted trees count)
Gauss-Legendre Collocation: s-stage Gauss collocation has order 2*s; A-stable, symplectic; R(z) = Pade (s, s) approximant of e**z
Radau IIA: s-stage order 2*s - 1; L-stable, stiffly accurate; R(z) = Pade (s-1, s) approximant of e**z
Lobatto IIIA/IIIB/IIIC: order 2*s - 2; IIIC L-stable; IIIA/IIIB pair symplectic when combined
Collocation Methods: implicit RK based on polynomial of degree s through nodes c_i; order >= s, = 2*s for Gauss nodes
Diagonally Implicit RK (SDIRK): lower triangular A with constant diagonal gamma; one LU per step
SDIRK2 (L-stable, order 2): gamma = 1 - 1/sqrt(2); stiffly accurate
Rosenbrock Methods: linearly implicit RK using the Jacobian, (I - gamma*h*J)k_i = h*f(...) + ...; no nonlinear solves; orders 2 to 6 in common use
Embedded Pairs and Local Error Estimation: two methods of orders p, p - 1 share stages; err = norm(y_hat - y)
Step Size Control: h_new = h*min(f_max, max(f_min, 0.9*(tol/err)**(1/(p+1)))), p order of the lower method (or p + 1 convention)
Local vs Global Error: local truncation error O(h**(p+1)), global error O(h**p) for a stable convergent order-p method on a bounded interval
Convergence Theorem (Dahlquist): consistency + zero-stability <=> convergence for linear multistep methods
Dahlquist First Barrier: zero-stable k-step linear multistep method has order at most k + 2 (k even), k + 1 (k odd), and at most k for explicit methods
Dahlquist Second Barrier: A-stable linear multistep methods have order at most 2; the trapezoidal rule has the smallest error constant (-1/12)
Adams-Bashforth 2: y_(n+1) = y_n + (h/2)*(3*f_n - f_(n-1)); order 2
Adams-Bashforth 3: y_(n+1) = y_n + (h/12)*(23*f_n - 16*f_(n-1) + 5*f_(n-2)); order 3
Adams-Bashforth 4: y_(n+1) = y_n + (h/24)*(55*f_n - 59*f_(n-1) + 37*f_(n-2) - 9*f_(n-3)); order 4
Adams-Moulton 2 (Trapezoid): y_(n+1) = y_n + (h/2)*(f_(n+1) + f_n); order 2
Adams-Moulton 3: y_(n+1) = y_n + (h/12)*(5*f_(n+1) + 8*f_n - f_(n-1)); order 3
Adams-Moulton 4: y_(n+1) = y_n + (h/24)*(9*f_(n+1) + 19*f_n - 5*f_(n-1) + f_(n-2)); order 4
Predictor-Corrector (PECE): predict by Adams-Bashforth, correct by Adams-Moulton; local error estimated by difference
Backward Differentiation Formulas (BDF): BDF1 = backward Euler; BDF2: y_(n+1) - (4/3)*y_n + (1/3)*y_(n-1) = (2/3)*h*f_(n+1); order k for BDFk, k = 1..6 zero-stable, k = 1, 2 A-stable
BDF3: y_(n+1) - (18/11)*y_n + (9/11)*y_(n-1) - (2/11)*y_(n-2) = (6/11)*h*f_(n+1); order 3
BDF4: y_(n+1) - (48/25)*y_n + (36/25)*y_(n-1) - (16/25)*y_(n-2) + (3/25)*y_(n-3) = (12/25)*h*f_(n+1); order 4
Milne-Simpson Method: y_(n+1) = y_(n-1) + (h/3)*(f_(n+1) + 4*f_n + f_(n-1)); order 4 but weakly unstable
Leapfrog (Midpoint Two-Step): y_(n+1) = y_(n-1) + 2*h*f_n; order 2; weakly stable, parasitic root -1
Nystrom Methods: explicit multistep based on y_(n+1) = y_(n-1) + int f; Nystrom 2-step equals leapfrog
Stormer-Verlet (Leapfrog for q'' = F(q)): q_(n+1) = 2*q_n - q_(n-1) + h**2*F(q_n); order 2, symplectic, time-reversible
Velocity Verlet: v_(n+1/2) = v_n + (h/2)*a_n, q_(n+1) = q_n + h*v_(n+1/2), v_(n+1) = v_(n+1/2) + (h/2)*a_(n+1); order 2, symplectic
Symplectic Euler: p_(n+1) = p_n - h*H_q(p_(n+1), q_n), q_(n+1) = q_n + h*H_p(p_(n+1), q_n); order 1, symplectic
Yoshida Fourth-Order Composition: Verlet steps with substeps w_1 = 1/(2 - 2**(1/3)), w_0 = -2**(1/3)/(2 - 2**(1/3)) (triple jump) gives order 4
Backward Error Analysis: a symplectic method of order p is the exact flow of a modified Hamiltonian H~ = H + h**p*H_p + ... (truncated asymptotic series)
Symplectic Energy Error: for analytic H the energy error of an order-p symplectic integrator stays O(h**p) over times of order e**(c/h) (no secular drift)
Stability Region: S = {z in C: abs(R(z)) <= 1}; A-stable if left half-plane in S; L-stable if also R(inf) = 0
Stiffness: ratio of largest to smallest decay rates large; explicit methods need h < c/abs(lambda_max); implicit A-stable methods allow h set by accuracy
Test Equation: y' = lambda*y, Re(lambda) < 0; numerical solution y_n = R(h*lambda)**n*y_0
Explicit Euler Stability Limit: real lambda: h <= 2/abs(lambda); RK4: real interval (-2.785, 0]
Stability Interval of Explicit RK: s-stage order-s methods (s = 1..4): real stability limits 2, 2, 2.51, 2.785
Dormand-Prince 5(4) (DOPRI5): 7 stages with FSAL; order 5 solution with embedded order 4; used in ode45
Fehlberg RKF45: 6 stages; order 4 solution with order 5 estimate (local extrapolation optional)
Cash-Karp 5(4): 6-stage embedded pair of orders 5 and 4
Bogacki-Shampine 3(2): 4 stages with FSAL; used in ode23
FSAL Property (First Same As Last): last stage of step n equals first stage of step n+1, saving one evaluation
Dense Output: continuous extension u(t_n + theta*h) of order p* via polynomial in theta using stage values
Richardson Extrapolation: for method of order p, y = (2**p*y_(h/2) - y_h)/(2**p - 1) has order p + 1; extrapolation methods (Bulirsch-Stoer) give high order
Gragg-Bulirsch-Stoer: modified midpoint with smoothing and h**2-extrapolation; error has expansion in even powers of h
Exponential Euler: y_(n+1) = e**(h*A)*y_n + h*phi_1(h*A)*g(y_n) for y' = A*y + g(y); phi_1(z) = (e**z - 1)/z
Phi Functions: phi_0(z) = e**z, phi_(k+1)(z) = (phi_k(z) - 1/k!)/z; phi_k(z) = int_0^1 e**((1 - s)*z)*s**(k-1)/(k-1)! ds
Exponential Time Differencing ETD-RK4 (Cox-Matthews): fourth-order exponential Runge-Kutta for stiff semilinear problems (coefficients with phi_1, phi_2, phi_3)
Integrating Factor Methods: y = e**(t*A)*w removes stiff linear part; apply explicit RK to w
IMEX Euler: y_(n+1) = y_n + h*f_E(y_n) + h*f_I(y_(n+1)); first order for split problem y' = f_E + f_I
IMEX-BDF2: (3*y_(n+1) - 4*y_n + y_(n-1))/(2*h) = f_I(y_(n+1)) + 2*f_E(y_n) - f_E(y_(n-1)); second order
IMEX Runge-Kutta ARS(2,2,2): second-order additive scheme with implicit L-stable part (gamma = 1 - 1/sqrt(2))
Lie-Trotter Splitting: y' = (A + B)y: e**(h*B)*e**(h*A) order 1; Strang: e**(h*A/2)*e**(h*B)*e**(h*A/2) order 2
Operator Splitting Error: Lie splitting local error (h**2/2)*[A,B]; Strang local error O(h**3)
Boundary Value Collocation: Gauss collocation or finite differences for two-point BVPs; error O(h**(2*s)) at mesh points for collocation
Shooting vs Collocation: collocation preferred for stiff/unstable BVPs
Lipschitz Stability of RK: global error bound E <= (C*h**p/L)*(e**(L*(T - t_0)) - 1)
Error Constant of Euler: local error (h**2/2)*y''(xi); global error ~ h*(e**(L*t) - 1)*M/(2*L)
Order of Taylor Series Methods: Taylor method of order p uses derivatives y**(k) via automatic differentiation; local error O(h**(p+1))
Nordsieck Representation: store scaled derivatives (y, h*y', h**2*y''/2, ...) for variable-order variable-step multistep implementations
Zero-Stability Root Condition: roots of first characteristic polynomial rho(xi) inside or on unit circle, roots on circle simple
Consistency Conditions (LMM): rho(1) = 0, rho'(1) = sigma(1)
Absolute Stability Boundary Locus: z(theta) = rho(e**(i*theta))/sigma(e**(i*theta)) traces the boundary of the stability region of a linear multistep method
Contractivity and B-Stability: monotone f (one-sided Lipschitz nu <= 0) => B-stable methods satisfy norm(y_(n+1) - z_(n+1)) <= norm(y_n - z_n); algebraic stability (b_i >= 0, M = B*A + A**T*B - b*b**T >= 0) implies B-stability
Stiff Order Reduction: for stiff problems the effective order (stage order) can fall below classical order; stage order of Gauss = s, Radau IIA = s
Newton Iteration in Implicit Methods: solve (I - h*gamma*J) delta = -residual; simplified Newton reuses J and LU factorization

Numerical Method Table (Butcher Tableaus and Stability Functions):

| method | tableau / coefficients / order and stability |
|---|---|
| **Explicit Runge-Kutta Tableaus** | |
| Forward Euler | c = (0); A = (0); b = (1); order 1, s = 1 |
| Explicit midpoint | c = (0, 1/2); a_21 = 1/2; b = (0, 1); order 2 |
| Heun 2 | c = (0, 1); a_21 = 1; b = (1/2, 1/2); order 2 |
| Ralston 2 | c = (0, 2/3); a_21 = 2/3; b = (1/4, 3/4); order 2 |
| Kutta 3 | c = (0, 1/2, 1); a_21 = 1/2, a_31 = -1, a_32 = 2; b = (1/6, 2/3, 1/6); order 3 |
| Heun 3 | c = (0, 1/3, 2/3); a_21 = 1/3, a_32 = 2/3; b = (1/4, 0, 3/4); order 3 |
| Classical RK4 | c = (0, 1/2, 1/2, 1); a_21 = 1/2, a_32 = 1/2, a_43 = 1; b = (1/6, 1/3, 1/3, 1/6); order 4 |
| RK 3/8 | c = (0, 1/3, 2/3, 1); b = (1/8, 3/8, 3/8, 1/8); order 4 |
| Dormand-Prince nodes | c = (0, 1/5, 3/10, 4/5, 8/9, 1, 1); order 5(4) |
| Dormand-Prince b (order 5) | b = (35/384, 0, 500/1113, 125/192, -2187/6784, 11/84, 0) |
| Dormand-Prince b-hat (order 4) | b_hat = (5179/57600, 0, 7571/16695, 393/640, -92097/339200, 187/2100, 1/40) |
| Fehlberg 4(5) nodes | c = (0, 1/4, 3/8, 12/13, 1, 1/2) |
| Cash-Karp nodes | c = (0, 1/5, 3/10, 3/5, 1, 7/8) |
| Bogacki-Shampine | c = (0, 1/2, 3/4, 1); b = (2/9, 1/3, 4/9, 0), b_hat = (7/24, 1/4, 1/3, 1/8); order 3(2) |
| **Implicit Runge-Kutta Tableaus** | |
| Backward Euler | c = (1); A = (1); b = (1); order 1 |
| Implicit midpoint (Gauss 1) | c = (1/2); A = (1/2); b = (1); order 2 |
| Trapezoidal (Lobatto IIIA 2) | c = (0, 1); A = ((0, 0), (1/2, 1/2)); b = (1/2, 1/2); order 2 |
| Gauss 2-stage | c = (1/2 - sqrt(3)/6, 1/2 + sqrt(3)/6); b = (1/2, 1/2); A = ((1/4, 1/4 - sqrt(3)/6), (1/4 + sqrt(3)/6, 1/4)); order 4 |
| Radau IA 1 / IIA 1 | both equal backward Euler (order 1) |
| Radau IIA 2-stage | c = (1/3, 1); A = ((5/12, -1/12), (3/4, 1/4)); b = (3/4, 1/4); order 3 |
| Lobatto IIIA 3-stage | c = (0, 1/2, 1); b = (1/6, 2/3, 1/6); order 4 (Simpson collocation) |
| SDIRK2 (gamma = 1 - 1/sqrt(2)) | A = ((gamma, 0), (1 - gamma, gamma)); b = (1 - gamma, gamma); order 2, L-stable |
| Alexander SDIRK3 | gamma = 0.4358665215 (root of gamma**3 - 3*gamma**2 + 3*gamma/2 - 1/6 = 0); order 3, L-stable |
| Crouzeix 2-stage DIRK | gamma = (3 + sqrt(3))/6; order 3, A-stable |
| **Stability Functions R(z)** | |
| Forward Euler | R(z) = 1 + z; disk center -1 radius 1 |
| RK2 (any explicit 2-stage order 2) | R(z) = 1 + z + z**2/2; real interval (-2, 0] |
| RK3 (any 3-stage order 3) | R(z) = 1 + z + z**2/2 + z**3/6; real interval (-2.5127, 0] |
| RK4 (4-stage order 4) | R(z) = 1 + z + z**2/2 + z**3/6 + z**4/24; real interval (-2.7853, 0], imaginary interval up to 2*sqrt(2) |
| Backward Euler | R(z) = 1/(1 - z); stable outside disk center 1 radius 1; L-stable |
| Trapezoidal / Implicit midpoint | R(z) = (1 + z/2)/(1 - z/2); abs(R) = 1 on the imaginary axis; A-stable, R(inf) = -1 |
| Pade (1,1), (0,1), (1,0) | trapezoidal, backward Euler, forward Euler |
| Pade (2,2) (Gauss 2-stage) | R(z) = (1 + z/2 + z**2/12)/(1 - z/2 + z**2/12); A-stable, order 4 |
| Radau IIA 2-stage | R(z) = (1 + z/3)/(1 - 2*z/3 + z**2/6); L-stable, order 3 |
| SDIRK2 | R(z) = (1 + (1 - 2*gamma)*z)/(1 - gamma*z)**2; L-stable for gamma = 1 - 1/sqrt(2) |
| BDF2 stability | characteristic roots of (3/2 - z)*xi**2 - 2*xi + 1/2 = 0; A-stable |
| Adams-Bashforth 2 stability | real interval (-1, 0); not A-stable |
| Adams-Moulton 3 stability | real interval (-6, 0) |
| Midpoint multistep (leapfrog) stability | stable only for purely imaginary z with abs(z) < 1 |
| Verlet on harmonic oscillator | stable iff h*w < 2; exact phase error (h*w)**2/24 per unit |
| Exponential stability of Euler on y' = lambda*y | y_n -> 0 iff abs(1 + h*lambda) < 1 |
| **Truncation Errors and Constants** | |
| Euler | local error (h**2/2)*y'' |
| Trapezoid | local error -(h**3/12)*y''' |
| Implicit midpoint | local error (h**3/24)*y''' |
| RK4 | local error O(h**5); global O(h**4); y_h(T) = y(T) + h**4*e_4(T) + ... (asymptotic expansion) |
| Adams-Bashforth 2 | error constant 5/12 |
| Adams-Moulton 2 | error constant -1/12 |
| BDF2 | error constant -2/9 |
| Simpson's rule (Milne) | error constant -1/90 |
| Gear/BDF coefficients table | order k: alpha_0 = 1, beta_0 = (sum_(j=1..k) 1/j)**(-1) |

==================== ODES IN MACHINE LEARNING, CONTROL AND ENGINEERING ====================

ML and Control Rules:

Neural ODE: dh/dt = f_theta(h(t), t), h(0) = x; output h(T); depth becomes continuous time; ResNet h_(k+1) = h_k + f(h_k) is forward Euler
Adjoint Sensitivity Method: a(t) = dL/dh(t) solves da/dt = -a**T*df/dh with a(T) = dL/dh(T); dL/dtheta = -int_T^0 a**T*df/dtheta dt; memory O(1) in depth
Adjoint of Parameters: augmented state (h, a, dL/dtheta) integrated backward in time with a single ODE solve
Continuous Normalizing Flow: dz/dt = f(z, t); log p(z(T)) = log p(z(0)) - int_0^T tr(df/dz) dt (instantaneous change of variables)
Hutchinson Trace Estimator for FFJORD: tr(A) = E[eps**T*A*eps], E[eps] = 0, Cov(eps) = I, gives unbiased divergence estimates
Flow Matching: train v_theta(x, t) to match conditional vector field u_t(x | x_1); ODE dx/dt = v_theta transports noise to data; linear path x_t = (1 - t)*x_0 + t*x_1 has u = x_1 - x_0
Rectified Flow: dz/dt = v(z, t) with v minimizing E abs((x_1 - x_0) - v(x_t, t))**2; straight-line couplings reduce transport cost
Probability Flow ODE (Diffusion Models): for dx = f dt + g dW the deterministic dx/dt = f - (1/2)*g**2*grad log p_t(x) has the same marginals p_t
Score-Based SDE and Reverse SDE: reverse-time dx = (f - g**2*grad log p_t) dt + g d W_bar
DDIM Sampling: deterministic update x_(t-1) = sqrt(a_(t-1))*(x_t - sqrt(1 - a_t)*eps_theta)/sqrt(a_t) + sqrt(1 - a_(t-1))*eps_theta is Euler discretization of the probability-flow ODE
Gradient Flow: x' = -grad f(x); f decreases: d f/dt = -abs(grad f)**2; gradient descent is forward Euler with step size h
Gradient Flow Convergence: f mu-strongly convex => abs(x(t) - x_*) <= e**(-mu*t)*abs(x(0) - x_*); Polyak-Lojasiewicz f - f_* <= abs(grad f)**2/(2*mu) => f(x(t)) - f_* <= e**(-2*mu*t)*(f(x_0) - f_*)
Gradient Descent Stability: x_(k+1) = x_k - h*grad f(x_k) stable on quadratic with curvature L iff h < 2/L; optimal h = 2/(L + mu)
Heavy-Ball Momentum ODE: x'' + gamma*x' + grad f(x) = 0 (Polyak); critical damping gives accelerated rates for quadratics
Nesterov ODE (Su-Boyd-Candes): x'' + (3/t)*x' + grad f(x) = 0 yields f(x(t)) - f_* <= 2*abs(x_0 - x_*)**2/t**2 for convex f
Mirror Descent Flow: d/dt grad psi(x) = -grad f(x); natural gradient flow x' = -G(x)**(-1)*grad f(x)
Wasserstein Gradient Flow: rho_t = div(rho*grad(delta F/delta rho)); heat equation is the Wasserstein gradient flow of entropy (JKO scheme)
Stochastic Gradient Flow (SDE limit of SGD): dx = -grad f dt + sqrt(h)*Sigma**(1/2) dW, h learning rate, Sigma gradient-noise covariance
Gradient Flow of Deep Linear Networks: conserved quantity W_(i+1)**T*W_(i+1) - W_i*W_i**T constant along gradient flow
Neural Tangent Kernel Dynamics: f' = -eta*K*(f - y) for wide networks; linear ODE with convergence along eigenvectors of K at rates eta*lambda_i
State-Space Model (continuous): x' = A*x + B*u, y = C*x + D*u; solution x(t) = e**(A*t)*x_0 + int_0^t e**(A*(t - s))*B*u(s) ds
S4/S5 Discretization (zero-order hold): A_bar = e**(Delta*A), B_bar = A**(-1)*(e**(Delta*A) - I)*B; x_(k+1) = A_bar*x_k + B_bar*u_k
Bilinear (Tustin) Discretization: A_bar = (I - Delta*A/2)**(-1)*(I + Delta*A/2), B_bar = (I - Delta*A/2)**(-1)*Delta*B (used in S4)
Mamba Selective SSM: parameters Delta, B, C depend on input; discretized with ZOH; recurrence parallelizable by associative scan
HiPPO-LegS Matrix: x'(t) = -(1/t)*A*x + (1/t)*B*u with A_nk = sqrt(2*n + 1)*sqrt(2*k + 1) (n > k), n + 1 (n = k), 0 (n < k); optimal online polynomial (Legendre) projection of the input history
Convolution View of LTI SSM: y = K * u with kernel K_k = C*A_bar**k*B_bar
Liquid Time-Constant Network: x' = -(1/tau + f(x, u))*x + f(x, u)*A; time constant depends on input
Neural CDE: dz = f_theta(z) dX_t driven by a control path X; continuous-time RNN limit
Universal ODE / SINDy: x' = Theta(x)*Xi with sparse regression over a library of functions identifies governing ODEs from data
Koopman Operator View: nonlinear ODE x' = F(x) acts on observables g by linear operator d/dt g = L g = F . grad g; DMD approximates its spectrum
Hamiltonian / Symplectic Networks: learned H_theta with q' = dH/dp, p' = -dH/dq conserves H_theta exactly under the flow
Lipschitz Constraint for Neural ODE Invertibility: f Lipschitz in h => flow map is a homeomorphism; contractive residual blocks (Lip < 1) invertible by fixed-point iteration
Linear Time-Invariant System Solution: x' = A*x + B*u, x(0) = x_0 => y(t) = C*e**(A*t)*x_0 + int_0^t C*e**(A*(t - s))*B*u(s) ds + D*u(t)
Transfer Function: G(s) = C*(s*I - A)**(-1)*B + D; poles are eigenvalues of A (for minimal realizations)
Controllability Matrix: C_ctrl = [B, A*B, ..., A**(n-1)*B]; (A, B) controllable iff rank C_ctrl = n (Kalman)
Observability Matrix: O = [C; C*A; ...; C*A**(n-1)]; (A, C) observable iff rank O = n
PBH Test: (A, B) controllable iff rank [lambda*I - A, B] = n for every eigenvalue lambda of A
Controllability Gramian: W_c(T) = int_0^T e**(A*t)*B*B**T*e**(A**T*t) dt; invertible iff controllable; minimum-energy control u(t) = B**T*e**(A**T*(T - t))*W_c(T)**(-1)*(x_1 - e**(A*T)*x_0)
Lyapunov Equation for Gramians: A*W_c + W_c*A**T + B*B**T = 0 (A Hurwitz); A**T*W_o + W_o*A + C**T*C = 0
Pole Placement (Ackermann): u = -K*x with K = [0, ..., 0, 1]*C_ctrl**(-1)*p(A), p desired characteristic polynomial (single input)
Luenberger Observer: xhat' = A*xhat + B*u + L*(y - C*xhat); error e' = (A - L*C)*e; separation principle for K and L
Algebraic Riccati Equation (LQR): A**T*P + P*A - P*B*R**(-1)*B**T*P + Q = 0; optimal u = -R**(-1)*B**T*P*x; cost x_0**T*P*x_0
Kalman-Bucy Filter: P' = A*P + P*A**T - P*C**T*V**(-1)*C*P + W; gain K = P*C**T*V**(-1)
Hamilton-Jacobi-Bellman for Control: -V_t = min_u [l(x, u) + grad V . f(x, u)]; LQR has V = x**T*P(t)*x
Pontryagin Maximum Principle: optimal (x, p): x' = dH/dp, p' = -dH/dx, u* maximizes/minimizes H(x, p, u); H constant for autonomous problems
Bang-Bang Control: time-optimal linear system with bounded control |u| <= 1 has switching function p**T*B changing sign at most n - 1 times (real eigenvalues)
Double Integrator Time-Optimal: x'' = u, abs(u) <= 1: switching curve x_1 = -x_2*abs(x_2)/2
Bode/Nyquist Stability: closed loop stable iff the Nyquist plot of L(s) encircles -1 counterclockwise as many times as L has right-half-plane poles
Routh-Hurwitz Array: number of sign changes in the first column equals the number of right-half-plane roots
Stability Margins: gain margin 1/abs(L(i*w_pc)), phase margin pi + arg L(i*w_gc)
PID Controller: u = K_p*e + K_i*int e dt + K_d*e'; Ziegler-Nichols tuning from ultimate gain K_u and period P_u: K_p = 0.6*K_u, T_i = P_u/2, T_d = P_u/8
Second-Order System Specs: overshoot M_p = e**(-pi*zeta/sqrt(1 - zeta**2)); settling time 4/(zeta*w_n) (2%); rise time ~ 1.8/w_n
Lyapunov Stability in Control: V = x**T*P*x with A**T*P + P*A < 0; Lur'e systems: circle and Popov criteria for sector nonlinearities
Describing Function: for N(a) memoryless nonlinearity, limit cycle predicted when 1 + N(a)*G(i*w) = 0
Input-Output Stability: small-gain theorem: feedback of systems with gains g_1*g_2 < 1 is stable
Passivity: V' <= u**T*y; passive systems in negative feedback are stable (Kalman-Yakubovich-Popov lemma for linear case)
Model Predictive Control: solve finite-horizon optimal control from the current state at each sampling time (receding horizon)
Heat Conduction Lumped Capacitance: C*T' = -hA*(T - T_inf) => T = T_inf + (T_0 - T_inf)*e**(-t*hA/C), Biot number Bi < 0.1 validity
Mass-Spring-Damper Transfer Function: G(s) = 1/(m*s**2 + c*s + k); DC gain 1/k
Kalman Filter Discrete Riccati: P_(k|k-1) = F*P_(k-1|k-1)*F**T + Q; K = P*H**T*(H*P*H**T + R)**(-1)

==== FALLBACK AND APPROXIMATION METHODS: ODE ====
Problem classification and solver selection:
Solver selection by stiffness ratio: estimate S = max|Re lambda|/min|Re lambda| over the spectrum of the Jacobian (power or Arnoldi iteration on J, or the Gershgorin bound); an explicit method is step-limited by h*rho(J) <= about 3.3 (real-axis limit of RK4 is 2.785, of DP5 about 3.3), so if h_accuracy*rho(J) > 3 for the requested tolerance the problem is stiff for that tolerance and an implicit method is cheaper; the test is tolerance dependent, not intrinsic.
Stiffness detection by step-size rejection pattern: for an explicit embedded pair, a step size pinned at h about 3.3/rho(J) with error estimate far below tolerance and an oscillating accept-reject sequence is the signature of stability-limited stepping; the cheap diagnostic is the ratio h_used/h_accuracy-predicted (below 0.1 means switch to a stiff solver); DP45 stiffness detection (Shampine) uses h*|k7-k6|/|y5-y4| as a dominant-eigenvalue estimate against the stability boundary.
Automatic stiffness switching (LSODA, Petzold): Adams-Moulton PECE up to order 12 while non-stiff, BDF up to order 5 when the estimated step ratio shows stability limiting; switching test compares the step sizes the two families would take under the same tolerance; cost of a wrong choice is a factor 10 to 1000 in function evaluations.
Solver selection by oscillation: highly oscillatory nonstiff y'' = -w**2 y + g with w*h > 1 is not stiff in the damping sense; explicit RK needs about 10 steps per period at 1e-6 (order 5), a Gautschi or Filon-type exponential method allows w*h of order 1 independent of w, and multiple scales or averaging replaces the integration if the amplitude equations are slow.
Solver selection by conservation structure: Hamiltonian, reversible or constrained flow with long horizon T >> 1/h -> symplectic or symmetric composition; energy drift of a nonsymplectic order-p method grows linearly in t while a symplectic one is bounded O(h**p) over times exp(c/h) for analytic H; short horizon with tight tolerance -> a high-order Taylor or RK method wins despite drift.
Solver selection by dimension: n <= 10 dense Jacobian and direct LU (cost n**3/3 per factorization, reused for several steps); n up to 1e4 sparse direct LU with coloured finite-difference Jacobian (n_colors extra f-evaluations); n >= 1e5 matrix-free Newton-Krylov (GMRES) with an approximate-factorization or block preconditioner, or an exponential/IMEX method that avoids implicit solves; time-parallel methods only when n is small and the number of steps large.
Solver selection by accuracy target: tol 1e-3..1e-5 -> order 3 to 5 embedded RK (BS23, DP5) or ROS34PW for stiff; tol 1e-6..1e-10 -> order 7 to 9 (Verner 7/8/9, Tsitouras-style 9(8)) or variable-order BDF/Adams to order 12; tol below 1e-12 -> Taylor method with order 20 to 40 or extrapolation with 8 to 16 columns, or multiprecision; work per digit grows slowly with order, so the cost-optimal order scales roughly as log(1/tol).
Solver selection by dense-output demand: if many output times or events are required use a pair with a continuous extension of the same order as the method (DP5 with 4th order Hermite-type interpolant, Verner pairs with order 6 and 8 interpolants); using cubic Hermite on a 5th order method caps the interpolation error at O(h**4) and spoils event location accuracy.
Solver selection by discontinuity: a discontinuity in f (switching, friction, impacts) at an unknown time destroys the order of any method that steps across it (local error O(h) at the step containing it); use event location and restart, or a switching-detection method (Stewart, Mannshardt) on a smoothed indicator; do not shrink tolerance to compensate.
Solver selection by delay or memory: constant or state-dependent delays require dense output history and discontinuity tracking; integro-differential and fractional memory require quadrature rules for the convolution (Lubich convolution quadrature, order p from a BDF generating function) and cost O(N**2) unless fast (Fourier, sum-of-exponentials) evaluation reduces it to O(N log N) or O(N log**2 N).
Solver selection by DAE index: index 1 (semi-explicit with regular algebraic Jacobian) -> BDF, Radau, ROS with mass matrix; index 2 -> Radau IIA, projection methods or index reduction; index 3 (mechanical constraints) -> GGL stabilization, Baumgarte not recommended, or reduce to index 1 by Pantelides plus dummy derivatives; the index sets the local error scaling: BDF variable-step on index 3 loses all accuracy in the algebraic variables unless error control is restricted to the differential components.
Solver selection by noise: stochastic differential equations need strong order (pathwise) versus weak order (moments) decision; Euler-Maruyama has strong 0.5 and weak 1, Milstein strong 1 with a commutativity condition for systems; adaptive step choice must be driven by a bounded-increment Brownian bridge to avoid bias.
Solver selection by parameter sweep or ensemble: thousands of small independent problems -> batched (GPU) fixed-step or per-trajectory adaptive kernels with lock-step masking; the divergence penalty of per-trajectory adaptivity on SIMD hardware is the ratio of max to mean step count.
Complexity decision table for linear problems y' = A y: dense A small -> scaling-and-squaring Pade matrix exponential; large sparse -> Krylov action expm(tA)v with m=20 to 60 (error about exp(-m**2/(5 rho t)) for rho t >> m); constant-coefficient with many time points -> eigendecomposition or Chebyshev polynomial of A.
Failure signature table for ODE solvers: solution drifting along a constraint manifold -> use projection or symplectic; step size collapse to machine precision -> finite-time blow-up, singularity or a non-Lipschitz right-hand side (y' = y**(1/3)); error estimator always far below tolerance with huge steps -> underresolved fast mode skipped by an implicit method (L-stability damps it, which is correct only if the mode is truly transient); different solvers disagree beyond tolerance -> chaos or an ill-posed IVP; check by repeating with tolerance divided by 100.
Explicit Runge-Kutta embedded pairs:
Dormand-Prince DP5(4) (RKDP): 7 stages, 6 effective with FSAL, local order 5 propagated solution (local extrapolation) and 4th order embedded; the coefficients c = (0,1/5,3/10,4/5,8/9,1,1), last row b5 = (35/384,0,500/1113,125/192,-2187/6784,11/84,0) and embedded b4 = (5179/57600,0,7571/16695,393/640,-92097/339200,187/2100,1/40); minimizes the 6th order error constants (principal error norm about 1e-3 smaller than Fehlberg 4(5)); measured empirical order 5.9 for the 5th order local-extrapolated global error on y' = -y + sin t with a step sequence, consistent with order 5 when the error constant is small (a cancellation can make the measured order read high); stability real-axis interval about [-3.3, 0].
Cash-Karp 5(4) (fallback): 6 stages without FSAL, embedded 4th order with the property that the 5th order formula has small error constants; chosen when the error estimate must stay valid for stiff-ish components, since the lower order estimate has a larger stability interval; costs 6 stages per step versus 6 effective for DP5, so DP5 is usually preferred.
Bogacki-Shampine BS3(2): 4 stages with FSAL (3 effective), order 3 with embedded order 2, error constants small enough for tolerances 1e-2 to 1e-4; the default non-stiff low-order pair in ode23; cost 3 f-evaluations per step; use when f is cheap and accuracy modest or when the solution is only moderately smooth.
Fehlberg RKF45 and RKF78: the first embedded pairs; local error control on the lower order formula while advancing with it (no local extrapolation in the original), which makes the global error behave like order 4 rather than 5; RKF7(8) coefficient tables are 13 stages with a large error constant; superseded by DP and Verner pairs, listed to diagnose legacy results.
Verner efficient pairs 6(5), 7(6), 8(7), 9(8): stage counts 9, 10 (or 10 with FSAL variants), 13 (12 effective) and 16 (plus dense output extension 21); designed with minimal principal error norms and robust variants with larger stability regions; use for tolerances 1e-8 to 1e-14 where DP5 needs too many steps; dense output of the same order costs extra stages (for order 8 about 5 additional evaluations per output interval).
Tsitouras 5(4) (2011): 7 stages with FSAL, coefficients optimized by numerical search rather than derived; about 10 to 20 percent fewer function evaluations than DP5 at tolerances 1e-6 to 1e-8 across test suites; free 4th order interpolant; the default in DifferentialEquations.jl Tsit5; failure case: its stability region is somewhat smaller than DP5 in the imaginary direction, so near-undamped oscillators need a smaller tolerance for the same phase fidelity.
Tsitouras-Papakostas and Papakostas-Tsitouras high order pairs: 9(8) and 8(7) optimized with 16 stages (RK9 variants); minimal error coefficients; compared against Verner 9(8) on the Hull-Enright-Fellen-Sedgwick problems the difference is within 20 percent in total evaluations.
Feagin RK10, RK12, RK14: explicit methods of orders 10, 12 and 14 with 17, 25 and 35 stages and embedded error estimators of order 8, 10 and 12; used for tolerances 1e-14 to 1e-30 in long-term celestial mechanics with extended precision; the stage counts rise faster than order so cost per unit of log accuracy is only competitive above about 1e-15; failure case: roundoff accumulation of the many stages in double precision makes order 12 pointless above 1e-13.
Runge-Kutta-Nystrom for y'' = f(t,y): RKN pairs of order 4(3) to 12(10) (Dormand-El-Mikkawy-Prince, Brankin-Gladwell-Dormand-Houwen-Prince) use fewer function evaluations than first order system RK for the same order (about half the stages beyond order 5); cost per step is the stage count with no velocity right-hand-side evaluation; use for orbital mechanics and N-body without velocity-dependent forces; failure case: velocity dependent forces need generalized RKN which is not fully specialized.
Butcher order conditions and counts: number of rooted trees up to order p gives the order conditions: 1, 2, 4, 8, 17, 37, 85, 200, 486, 1205 for p = 1..10; an s-stage explicit method reaches order p <= s for p <= 4, and the minimum stages for orders 5 to 10 are 6, 7, 9, 11, 17 (order 8 requires 11, order 10 at least 17); beyond order 4 order p needs more than p stages, which is the structural reason low-order methods win at moderate tolerance.
Local extrapolation versus lower-order propagation: propagating the higher order solution (extrapolation mode) gives global error about the same order as the high formula though the estimate controls the lower; error per step (EPS) controls local error, error per unit step (EPUS) scales by 1/h and gives global error proportional to tolerance for decreasing tolerance, which matches users' expectation of tolerance proportionality; choose EPUS for problems where global error is the target and EPS for long-time integration where steps naturally become huge.
Step-size control by proportional-integral (PI) and PID controllers (Gustafsson, Soderlind): h_new = h*(tol/err_n)**(a/p) * (tol/err_(n-1))**(b/p) with a about 0.7, b about -0.4 for a method of order p; reduces step-size oscillation and rejection rate compared with the elementary controller h*(tol/err)**(1/(p+1)); measured on a stiff Van der Pol, the number of rejected steps falls by 30 to 60 percent; H211b digital filter controller gives smoother steps with parameter b = 4.
Safety factor and step ratio limits: standard values h_new = h*min(facmax, max(facmin, 0.9*(tol/err)**(1/(p+1)))) with facmin 0.2 and facmax 5 (10 after rejection forbidden); after a rejected step set facmax = 1; for implicit methods keep h constant if the ratio is within [1, 1.2] to avoid refactoring the iteration matrix.
Initial step selection (Hairer-Norsett-Wanner): d0 = ||y0||, d1 = ||f(t0,y0)||, h0 = 0.01*d0/d1, take one explicit Euler step, estimate d2 = ||f(t0+h0, y1) - f(t0,y0)||/h0, then h1 = (0.01/max(d1,d2))**(1/(p+1)) and h = min(100*h0, h1); costs 2 f-evaluations and avoids a catastrophic first step on stiff or fast-start problems.
Error norm for mixed scale systems: weighted RMS norm sqrt((1/n) sum (e_i/(atol_i + rtol*max(|y_i|,|ynew_i|)))**2) rather than max norm; the RMS version makes the step independent of dimension n for homogeneous errors, the max norm is safer for sparse localized errors; use atol_i per component for variables crossing zero (a scalar atol of 1e-6 on a concentration of 1e-12 produces garbage).
Dense output for explicit RK (continuous extension): Hermite-type interpolant built from stage values with free parameters; a continuous extension of order q <= p-1 costs zero extra stages (DP5 has 4th order from existing stages) while uniform order p needs extra stages (Owren-Zennaro: order 5 interpolants need 2 extra stages); a dense output of lower order than the method breaks event location accuracy and DDE solutions (which use history values).
Event location and root finding in dense output: monitor g(t,y(t)) sign change over each step, then solve g(t, u(t)) = 0 with a bracketing method (Brent or Illinois) on the continuous extension, tolerance well below the integration tolerance; handle simultaneous events, grazing (double root, missed by the sign test: use derivative sign change of g or step-size cap) and chattering (Zeno); after the event restart the solver with a fresh history because multistep methods and FSAL stages are invalid across a discontinuity.
Stiff solvers and linearly implicit methods:
Rosenbrock-W methods (ROS34PW2, ROS34PW3, Rodas5P): linearly implicit Runge-Kutta where the Jacobian is allowed to be inexact (W-methods) so the same LU factorization (I - gamma*h*J) can be reused over several steps; stage equations (I - gamma*h*J)k_i = h*f(y + sum a_ij k_j) + h*J*sum gamma_ij k_j with the extra order conditions of W-theory; stiffly accurate versions (Rodas5P order 5(4), 8 stages) damp parasitic modes; failure: order reduction near order 2 on PDE semidiscretizations with time-dependent boundary conditions.
Rosenbrock-Euler step verification: the linearly implicit Euler step y1 = y0 + (I - h*J)^(-1) h*f(y0) is exact for linear problems with exact J and has order 1; a pure-Python Rosenbrock-type test on y' = -50(y - cos t) showed first-order error ratios near 2 when h halves from 0.05 to 0.025 for a variant without the df/dt term; a two-stage Rosenbrock with gamma = 1 + 1/sqrt(2) (ROS2, Verwer) achieves order 2 and L-stability with a single LU per step and two linear solves; it must include the df/dt term for non-autonomous problems or the order drops to 1.
Rosenbrock-method Jacobian reuse policy: refactor when the step size changes by more than 20 percent or when the contraction of the error estimate worsens; for W-methods the order is kept for any J approximation, but the stage coefficients assume that the error estimate remains valid only when ||J - J_exact|| h stays below about 1; exact Jacobian methods (Rodas) lose order when the J is approximated by finite differences with relative perturbation above sqrt(eps).
Radau IIA with decoupled Newton (RADAU5, Hairer-Wanner): 3-stage, order 5, stiffly accurate, L-stable, algebraically stable; the 3n x 3n Newton matrix I - h*A kron J is decoupled by transforming A**(-1) to a real eigenvalue gamma and a complex pair (alpha +/- i beta), so the cost is one real LU of order n and one complex LU of order n (about 5 real LU equivalents) instead of 27 n**3/3; convergence criterion: Newton rate theta = ||dz_(k+1)||/||dz_k|| < 0.8 else reduce h; variable-order version RADAU (orders 5, 9, 13 with 3, 5, 7 stages) available.
Radau IIA tableau constants (3-stage): c = ((4 - sqrt 6)/10, (4 + sqrt 6)/10, 1); the real eigenvalue of A**(-1) is gamma = 3.637834 (6 digits); the complex pair is 2.681083 +/- 3.050430 i; stage order is 3 which is why the error constant for stiff problems behaves like order 3 until the limiting stiff accuracy is reached (order reduction on very stiff problems measured by Prothero-Robinson test y' = lambda(y - g(t)) + g'(t) with lambda -> -infinity).
Prothero-Robinson order-reduction test: y' = lambda*(y - g(t)) + g'(t) with large negative lambda shows the effective order min(p, q+1) with stage order q for z = h*lambda -> -infinity; Radau IIA shows order s+1 for s stages; Gauss methods show order s; BDF show the full order; use it to choose a stiff method when stage order matters (nonlinear PDE semidiscretizations with boundary-induced stiffness).
SDIRK (singly diagonally implicit) methods: lower triangular A with constant diagonal gamma, so the same iteration matrix I - h*gamma*J is used for all stages and for factorization reuse; SDIRK4 (Hairer-Wanner) 5 stages order 4 L-stable with gamma = 1/4; ESDIRK variants with an explicit first stage keep stage order 2 and FSAL-like reuse; TR-BDF2 (gamma = 2 - sqrt 2) is a second-order L-stable ESDIRK widely used in circuit simulation; cost: s Newton solves per step but only one factorization.
TR-BDF2 (Bank et al.): trapezoid step to t + gamma*h followed by BDF2 using the points t, t+gamma*h and t+h with gamma = 2 - sqrt(2) giving equal Newton matrix for both stages and L-stability; the stability function is L-stable with R(infinity) = 0; error constant about 0.04 hence a good default for semiconductor and circuit problems with modest tolerance.
Variable-order variable-step BDF (DASSL, CVODE BDF, VODE): orders 1 to 5 in Nordsieck or fixed-leading-coefficient form; order selection compares error estimates at orders q-1, q, q+1 and chooses the one allowing the largest step; stability: BDF1 and BDF2 are A-stable, BDF3 to 5 are A(alpha) with alpha = 86.0, 73.3, 51.8 degrees, BDF6 is unstable (0-unstable); error constants of order 1 to 5: 1/2, 2/9, 3/22, 12/125, 10/137; the modified Newton iteration reuses the Jacobian up to 20 steps unless convergence rate exceeds about 0.9.
Numerical differentiation formulas NDF (Shampine-Reichelt, ode15s): BDF with an additional term kappa*gamma_k*(y_(n+1) - y_(n+1)^(0)) with kappa in {-0.1850, -1/9, -0.0823, -0.0415, 0} for orders 1 to 5 reduces the error constants by 26 percent at order 1 and slightly improves the efficiency at the price of a smaller A(alpha) angle (order 3: 80 -> 66 degrees).
Variable step multistep consistency: variable-step BDF2 is zero-stable for step ratios r_n = h_n/h_(n-1) < 1 + sqrt(2) = 2.414 (Grigorieff); BDF3 for r < 1.28 and BDF4 for r < 1.1; hence keep changes of step ratios within [0.5, 2] for BDF2 and limit for higher orders; fixed-coefficient (Nordsieck) implementations interpolate the history instead and avoid the restriction at the cost of a stability drop.
Nordsieck vector representation: stores scaled derivatives z_j = h**j y^(j)/j! for j = 0 to q with prediction by the Pascal triangle matrix multiplication and correction by adding l*e (l a vector of method coefficients); changing step size is a diagonal scaling by (h_new/h)**j; used in LSODE, CVODE and Gear's original code, giving O(q n) work per step for the predictor.
Gear predictor-corrector with Newton: predictor via Taylor extrapolation of Nordsieck array, corrector solves y - gamma*h*f(t,y) = rhs by modified Newton with J updated rarely; convergence test uses the rate-based estimate ||delta_m|| * rho/(1 - rho) < 0.33*tolerance; reducing the step by 4 on Newton failure and forced Jacobian reevaluation; cost per step for dense n is dominated by the n**3/3 LU only on refactorization.
IMEX additive Runge-Kutta ARK4(3)6L[2]SA (Kennedy-Carpenter): six-stage additive pair with an ESDIRK implicit part and explicit part, order 4 with embedded 3, stage order 2, L-stable in the implicit part; used in reaction-diffusion and convection-diffusion where the stiff linear diffusion is treated implicitly and advection explicitly; the splitting accuracy needs the coupled order conditions, so mixing arbitrary explicit and implicit methods yields only order 2.
IMEX multistep (SBDF, Ascher-Ruuth-Wetton): SBDF2 (3 y_(n+1) - 4 y_n + y_(n-1))/(2h) = f_I(y_(n+1)) + 2 f_E(y_n) - f_E(y_(n-1)); order 2 stable when the explicit part is bounded by a fraction of the implicit damping (CFL times viscosity condition); cost one implicit solve per step and no extra explicit evaluations; failure: if the explicit part is stiff the scheme is unstable regardless of order.
Rosenbrock-Krylov and exponential Rosenbrock methods (EXPRB32, EXPRB43, Hochbruck-Ostermann): exponential integrators that linearize y' = f(y) around y_n to get y' = J y + g(y) with g quasi-small, using phi functions phi_k(hJ) applied through Krylov projections; EXPRB43 stage order 4; cost per step m Arnoldi steps per stage (m = 10 to 50) of sparse J times vector; efficient when J is large with eigenvalues on a negative real segment or a long imaginary axis.
Extrapolation methods (Gragg-Bulirsch-Stoer and GBS-AEM, SEULEX): Gragg modified-midpoint with smoothing and harmonic sequence n_j = 2j (2, 4, 6, 8, 10, 12); column k of the extrapolation tableau gives order 2k with error expansion in h**2 only; for stiff problems use the linearly implicit Euler with the sequence n_j = j (1, 2, 3, 4, 5, 6, 7, 8 in SEULEX, extrapolation of order k in column k); order and step size control by work per unit step; parallelism: the k sequences are independent so the speedup is near k in wall time; for tolerances 1e-12 and smooth problems GBS is competitive with the best Taylor methods.
Gragg-Bulirsch-Stoer step formulae: with step H and n_j substeps, y_1 = y_0 + h f(y_0), y_(i+1) = y_(i-1) + 2h f(y_i), then smoothing in the form S = (y_(n-1) + 2 y_n + y_(n+1))/4; the error series in h**2 allows Aitken-Neville extrapolation T_(k,j) = T_(k,j-1) + (T_(k,j-1) - T_(k-1,j-1))/((n_k/n_(k-j+1))**2 - 1).
Dense output for extrapolation methods (Hairer-Ostermann): derivative values at the substep points give a polynomial of degree 2k with continuous order 2k - 3 or so, requiring extra function evaluations (in practice reuse of substep derivatives); needed for event location with GBS since step sizes are very large (up to 10 to 100 times RK).
Exponential integrators for stiff semilinear problems:
Exponential time differencing ETD and exponential Runge-Kutta: for u' = L u + N(u), with L stiff linear and N smooth, treat L exactly via phi functions phi_1(z) = (e**z - 1)/z, phi_2(z) = (e**z - 1 - z)/z**2, phi_3(z) = (e**z - 1 - z - z**2/2)/z**3; exponential Euler u_(n+1) = e**(hL) u_n + h phi_1(hL) N(u_n) is first order and exact for N constant; cost per step is the cost of phi_k(hL)*vector.
ETDRK4 (Cox-Matthews): order 4 with stages a = e**(hL/2) u + (hL)^(-1)(e**(hL/2) - I) N(u), b analogous, c = e**(hL/2) a + (hL)^(-1)(e**(hL/2) - I)(2 N(b) - N(u)); the formula suffers cancellation when hL has eigenvalues near zero (error about eps/|hL|**3 for the phi_3-type coefficients); Kassam-Trefethen fix evaluates the coefficient functions by a contour integral (1/(2 pi i)) integral over a circle of radius at least 1 around each element (32 to 64 points) and restores full accuracy.
Lawson (integrating factor) methods: substitute v = e**(-tL) u so that v' = e**(-tL) N(e**(tL) v) and apply any explicit RK to v, order is the RK order but the exact stiff part is lost for non-diagonal L (stage order 1 and non-preservation of fixed points); preferable to ETD only when the nonlinear term is small and the frequency separation is huge; failure: it does not preserve steady states (fixed point of u' = L u + N is not fixed under Lawson RK).
Krylov-based action of phi functions: phi_k(hA)b ~ V_m phi_k(hH_m) e_1 ||b|| with Arnoldi (nonsymmetric) or Lanczos (symmetric) basis; error behaves like exp(-m**2/(5 rho h)) in the superlinear regime m >= sqrt(rho h) and like exp(-m) beyond it; augmented-Krylov trick: phi_k of order up to p evaluated at once with extended matrix [[A, b, 0..],[0, 0, I..]] (Sidje EXPOKIT, Niesen-Wright), cost one Krylov subspace for all phi_1 to phi_p; restarting with m = 30 and a posteriori error estimate beta*h_(m+1,m)*|e_m^T phi_1(h H_m) e_1|.
Scaling-and-squaring with Pade for small dense expm(A) (Higham 2005 and Al-Mohy-Higham 2009): choose degree 3, 5, 7, 9 or 13 Pade and scaling s so that ||A||/2**s <= theta_m with theta_13 = 5.37; backward error is below unit roundoff by design; cost for degree 13 about 6 matrix multiplications plus one solve plus s squarings; used for exponential integrators on n <= 1000 and for linear constant-coefficient IVPs.
Leja-point interpolation of phi_k(hA)v: polynomial interpolation in Leja points of the field-of-values estimate, avoiding inner products (no orthogonalization, good for parallel GPUs); error decays like (rho h/(4 m))**m style once m exceeds rho h, cost m sparse mat-vec only; used for exponential propagation in quantum dynamics, with a degree adaptivity to a local tolerance.
Chebyshev expansion of e**(tA) v (Tal-Ezer and Kosloff): e**(t A) = sum_k c_k T_k(A scaled to [-1,1]) with c_k = (2 - delta_k0) i**k J_k(t R) for a Hamiltonian spectrum scaled to [-R, R], with Bessel coefficients decaying superexponentially after k > t R; three-term recurrence costs 1 matvec per term; the number of terms is about t R + 10 for 1e-10 accuracy; used for quantum propagation and heat flow without any linear solves.
Multirate, multistep and Adams methods:
Adams-Bashforth-Moulton PECE in variable-step variable-order form (DE/STEP, Shampine-Gordon): divided-difference form of Adams formulas with orders 1 to 12, predictor from Adams-Bashforth and corrector from Adams-Moulton evaluated once (PECE) with local extrapolation; tolerance proportional behavior for nonstiff smooth problems with expensive f since cost is 2 evaluations per step regardless of order (RK of order 8 needs 13); stability region shrinks with order (the order 12 real interval is below 0.1 in length), so Adams loses to RK as soon as stiffness appears.
Adams stability interval versus order: absolute stability intervals on the negative real axis of Adams-Bashforth orders 1 to 4 are 2, 1, 6/11, 3/10; Adams-Moulton orders 3 and above are 6, 3, 90/251; the PECE intervals are larger than AB with same order; because of the small intervals Adams codes cannot be used above mild stiffness.
Milne-Simpson and instability: the explicit Milne-Simpson methods are weakly unstable for h*lambda negative (the parasitic root of modulus above 1 exceeds the principal root); do not use as a general purpose method; the Dahlquist second barrier (A-stable linear multistep order at most 2, smallest error constant for trapezoidal) explains why high order stiff solvers use BDF A(alpha) or implicit RK.
Dahlquist barriers: first barrier -- a zero-stable k-step linear multistep method has order at most k+2 (k even), k+1 (k odd), k for explicit; second barrier -- an A-stable linear multistep method has order at most 2 and the trapezoidal rule has the smallest error constant 1/12; Dahlquist's equivalence theorem: convergence = consistency + zero-stability; these bounds select BDF (A(alpha)) over A-stable multistep for orders above 2.
Second derivative multistep (Enright 1974, SD-BDF): BDF using f' to reach A-stability up to order 4 (and order 5 with A(alpha) of 80 degrees) with cost of the second derivative via Jacobian times f; useful when J*f is cheap (matrix-free Jacobian-vector product); error constants about 3 to 10 times smaller than BDF.
Multirate Runge-Kutta (Kvaerno, Gunther-Sandu, Sandu MRI-GARK): fast components stepped with micro steps h/m inside macro steps with coupling by interpolation or an MIS/MRI corrected forcing; order up to 4 achieved by MRI-GARK with stability for the slow-fast coupling; cost per macro step is s_slow slow evaluations and m*s_fast fast evaluations, a speedup of about the ratio of timescales for 2 scale problems; failure: coupling interpolation error limits to order 2 in naive "slowest-first" schemes.
Local time stepping (LTS) and Adams-Bashforth multirate: in the discontinuous Galerkin and finite volume contexts, Grote-Mitkova leap-frog LTS makes the cost scale with the local rather than global refinement; for semidiscretized wave equations with a small cell cluster the speedup is the ratio of the global CFL step to the weighted-average local step.
Geometric, symplectic and energy-preserving integrators:
Symplectic composition and splitting methods: Yoshida triple jump S4 = S2(g1 h) S2(g0 h) S2(g1 h) with g1 = 1/(2 - 2**(1/3)) = 1.3512071919596578 and g0 = -2**(1/3)/(2 - 2**(1/3)) = -1.7024143839193153 gives order 4 from the second order Stormer-Verlet; Suzuki fractal 5-fold composition uses g = 1/(4 - 4**(1/3)) and order 4; efficient high orders 6 and 8 by Kahan-Li and McLachlan with 9 or 17 stages of reduced error constants versus Yoshida's 7 and 15; negative substeps are the failure mode for dissipative or stiff problems.
Blanes-Moan optimized splitting for H = A + B with small B: order 4 method of 6 stages and error constants about 1/100 of Yoshida's; Runge-Kutta-Nystrom symplectic variants SRKN6B and the Blanes-Moan 11-stage 6th order give the lowest cost per unit accuracy for planetary N-body at tolerance 1e-8 to 1e-12 (energy error floor from roundoff).
Wisdom-Holman mapping for N-body: H = H_Kepler + eps*H_interaction, step = exp(h/2 B) exp(h A) exp(h/2 B) with A solved exactly by Kepler (universal variable) and B by kicks; energy error is O(eps*h**2) instead of O(h**2) so the step can be 1/20 of the shortest period; failure: close encounters (eps*H_interaction large) need symplectic correctors or switching (Mercury hybrid integrator, MERCURIUS).
Symplectic correctors and processing (Wisdom, Blanes): the conjugated method Phi_h = chi_h o Phi~_h o chi_h^(-1) with kernel Phi~ cheaper and processor chi applied only at output times lowering error constants by 1 to 2 orders of magnitude at no cost per step; cost is a one-time processor application at output.
Gauss collocation implicit symplectic RK with fixed-point iteration for non-stiff Hamiltonian problems: Gauss s=3 order 6 symplectic and symmetric, nodes c = (1/2 - sqrt(15)/10, 1/2, 1/2 + sqrt(15)/10); use fixed-point iteration (with extrapolated starting values from the previous step) converging when h*L < 1/||A||, so cost is about 3 to 8 function evaluations per stage; iteration to roundoff is mandatory (stopping at tolerance destroys symplecticity through drift of the invariants).
Backward error analysis and modified Hamiltonian: a symplectic method of order p applied to analytic H with step h is exactly the flow of H~ = H + h**p H_p + h**(p+1) H_(p+1) (truncated series) up to exponentially small error exp(-c/h) when truncated at optimal order N ~ 1/h; consequences: energy oscillates with amplitude O(h**p) and no secular drift for time up to exp(c/h); detecting loss: if the observed energy error grows linearly the iteration tolerance or step size changes violated symplecticity (adaptive step sizes destroy symplectic behavior unless time-reversible adaptive schemes are used).
Reversible adaptive step size (Hut-Makino-McMillan, Huang-Leimkuhler): use a Poincare time transformation dt = g(q,p) ds with g chosen from a monitor function, and a symmetric integrator in the fictitious time s (the Hamiltonian (H - E0)*g is a new Hamiltonian); retains long-time energy behavior and permits variable steps for eccentric orbits; the explicit version works only for separable cases in extended phase space with the Preto-Tremaine splitting.
Discrete gradient and average-vector-field (AVF) methods: y_(n+1) = y_n + h S * integral_0^1 grad H(y_n + s*(y_(n+1) - y_n)) ds preserves H exactly for y' = S grad H with skew S, order 2, symmetric, cost one implicit solve; the integral is exact for polynomial H (Gauss quadrature of matching degree); Gonzalez midpoint discrete gradient is an alternative; measured for the Kepler problem the energy error is at roundoff while the phase error is order 2.
Projection methods for invariants: after each step project y_(n+1) onto {g(y) = g(y_0)} by y~ = y + J^T lambda with J = g'(y), solving J(y~) J(y)^T lambda = g0 - g(y) by Newton (typically 1 or 2 iterations, with reuse of J LU); preserves invariants to roundoff and order is maintained; the projection symmetric variants preserve reversibility (Hairer); failure: conserved quantities are preserved but symplecticity and phase quality are not.
Lie group integrators (Crouch-Grossman, Munthe-Kaas): for y' = A(t,y) y on matrix group G with Lie algebra g, RKMK method computes in the algebra via dexp inverse series truncated at order p - 2 and advances with the exponential map; preserves orthogonality, unitarity or determinant; cost is the matrix exponential per stage (Cayley or quasi-Cayley approximations for orthogonal groups with n**3 flops instead of expm); failure: dexp**(-1) series needs a Lie bracket depth that is expensive unless commutator-free (CF) variants are used.
Magnus expansion for linear y' = A(t) y: y(t+h) = exp(Omega(h)) y(t), Omega = integral A + (1/2) integral integral [A(s1), A(s2)] ds2 ds1 (first two terms; higher terms add nested commutators); the 4th order scheme with Gauss-Legendre nodes c = 1/2 -/+ sqrt(3)/6 reads Omega = (h/2)(A1 + A2) - (sqrt(3) h**2/12) [A1, A2]; preserves unitarity, order 6 variant with 3 Gauss nodes and 3 commutators; convergence requires integral ||A|| ds < pi; used for time-dependent Schrodinger equations with highly oscillatory potentials (Filon-Magnus).
Fer expansion and Zassenhaus splitting: the Fer expansion y = e**(F1) e**(F2) e**(F3) and Zassenhaus exp(A+B) = e**A e**B e**(C2) e**(C3) with nested-commutator exponents C_k; used when a product form of the flow is preferable to a single exponential; Zassenhaus is used for splitting with pre-computed commutators to speed the exponential of sums of sparse operators.
Variational (discrete Lagrangian) integrators: discrete Euler-Lagrange equations from a discrete action sum with symplectic, momentum-preserving structure by Noether (a discrete symmetry yields a conserved discrete momentum); variational integrators with time adaptive step require the Hamiltonian extension (Kane-Marsden-Ortiz) to keep the energy near constant; see Discrete Euler-Lagrange equations in the discrete-variational-calculus catalog for the derivation.
Multisymplectic and structure preserving PDE semi-discretizations: for conservation PDEs (KdV, NLS) the Preissman box scheme and the Fourier-Galerkin Hamiltonian truncation reduce to canonical Hamiltonian ODEs for which symplectic ODE integrators apply directly; for wave problems with high frequencies use trigonometric integrators (Gautschi/Deuflhard methods) whose error is independent of the frequency in the amplitude but needs step restrictions on resonances (h*omega away from multiples of pi).
Trigonometric and Gautschi-type integrators for y'' + Omega**2 y = g(y): y_(n+1) - 2 y_n cos(h Omega) + y_(n-1) = h**2 sinc**2(h Omega/2) g(y_n) (Gautschi with filter psi = sinc**2); second order with error independent of the size of Omega in the sense of step size restrictions (h*omega can be larger than 1), but resonances at h*omega = k*pi require mollified versions (Hairer-Lubich: g(Phi y) with Phi = sinc(h Omega)); errors at the 1e-6 level with 4 steps per period.
Heterogeneous multiscale and Filon-type methods for highly oscillatory ODE: for y' = i w y + g(t, y) with fast phase use the modulated Fourier expansion: y(t) = sum_k z_k(t) e**(i k w t), where z_k satisfy slowly varying equations; exploits invariants (energy near conservation) and permits h >> 1/w; Filon-type quadrature replaces highly oscillatory integrals with error O(1/w**(s+1)) using s nodes with derivatives, so the cost is independent of w.
Boundary value problems and continuation:
Single shooting conditioning: for y' = f(t,y), g(y(a), y(b)) = 0 the shooting map F(s) = g(s, y(b; s)) has Jacobian condition number growing like exp(L*(b-a)) with L the largest Lyapunov-type growth rate of the linearization; if exp(L(b-a)) exceeds 1/eps the shooting fails in double precision even for well-conditioned BVPs (tested widely for y'' = lambda**2 y with lambda*(b-a) > 20); the diagnostic is the growth of the fundamental matrix norm.
Multiple shooting (Bock, Deuflhard-Bader): partition into m subintervals, unknowns s_0..s_(m-1), matching conditions y(t_(j+1); s_j) = s_(j+1), the Jacobian is block bidiagonal with a boundary row, and the growth factor drops to exp(L*(b-a)/m); the structured linear system is solved by condensing (Gauss on the blocks) with cost O(m n**3) or by stable compactification (Gauss-Jordan on the blocks) and the method becomes stable if m >= L*(b-a)/ln(1/eps) roughly.
Riccati and stable-compactification solvers for linear BVPs: a continuous orthogonalization (Godunov, Davey) integrates an orthonormal basis of the solution space keeping vectors independent, so that the growing mode does not swamp the decaying one; cost about 2 to 3 times the plain IVP integration; used in the Sturm-Liouville and hydrodynamic stability problems (Orr-Sommerfeld) where shooting loses accuracy.
Collocation for BVPs with Gauss points and monomial basis (COLSYS, COLNEW, Ascher-Christiansen-Russell): piecewise polynomials of degree k+m-1 for an order m ODE on each mesh interval, collocation at k Gauss-Legendre points; global error O(h**(k+m)) at mesh points (superconvergence order 2k at nodes) and O(h**(k+m)) uniformly; mesh selection by equidistribution of an a posteriori error estimate obtained by comparing solutions on h and h/2 meshes; cost per Newton iteration O(N k**2 m**2 n**3) with sparse almost-block-diagonal structure.
Almost block diagonal (ABD) linear algebra for collocation: the Newton matrix has bandwidth about (k+m)*n and is solved by alternating row-column elimination (Diaz, Fairweather, Keast; COLROW) with fill-in confined to the blocks; cost O(N*(k+m)**3 n**3), memory linear in N, better than banded LU by a factor of about 2.
Lobatto IIIA and boundary value codes of Cash-Wright (TWPBVP, TWPBVPC): mono-implicit Runge-Kutta formulas (order 4 to 6, MIRK) in a deferred correction framework; the deferred correction solves a low order problem exactly then corrects with high order residuals; error estimate by two-term difference; very robust for singular perturbations with thin layers and automatic conditioning monitoring.
Mono-implicit Runge-Kutta (MIRK) formulas for BVP: stage values Y_i = (1 - v_i) y_n + v_i y_(n+1) + h sum_j z_ij f(Y_j); method requires only the unknowns at the mesh points; MIRK4 with 3 stages and MIRK6 with 4 stages are the usual orders; a dense continuous extension of order p-1 (or p with extra stages) is needed for defect control (BVP4C solves with a C1 cubic Hermite and 4th order Lobatto IIIA).
Defect control for BVP codes: the residual (defect) of the continuous solution d(t) = z'(t) - f(t, z(t)) is controlled instead of the global error (Enright, Muir; BVP_SOLVER); small defect implies the solution is the exact solution of a nearby problem with perturbation of the same size, which gives a backward-error guarantee; the norm used is max of the defect scaled by 1 + |f| per component.
Finite difference BVP on nonuniform meshes: second order central scheme for y'' = f with a mesh of size h_i gives error O(h**2) only on smooth meshes (h_(i+1)/h_i = 1 + O(h)); on sharply graded meshes the truncation error is O(h) locally but the global error still second order (supraconvergence, Kreiss-Manteuffel-Swartz-Wendroff-White); use compact fourth order Numerov y_(i+1) - 2y_i + y_(i-1) = (h**2/12)(f_(i+1) + 10 f_i + f_(i-1)) for y'' = f(t,y) with nodes uniform and order 4.
Numerov method verification: for y'' = -k**2 y the Numerov recursion has phase error per step O((k h)**6)/240 versus (k h)**4/12 for central difference: measured order 4 for general f and with only 3 points per stencil; the matrix from Numerov is tridiagonal so the solution cost is O(N) per Newton step; failure: nonuniform meshes degrade it to order 3.
Chebyshev spectral collocation for BVP (Trefethen, Weideman-Reddy, Boyd): unknowns at N+1 Chebyshev-Gauss-Lobatto points x_j = cos(j pi/N), the differentiation matrix D has entries D_ij = (c_i/c_j)(-1)**(i+j)/(x_i - x_j) and D_ii = -sum_(j != i) D_ij; error decays geometrically (rho**(-N), rho from the Bernstein ellipse of analyticity) for analytic solutions; cost O(N**2) per matrix action and O(N**3) to solve dense systems; conditioning of D**2 grows like N**4 which limits N to about 10**3 in double precision without preconditioning.
Spectral BVP with sparse ultraspherical or Olver-Townsend method: represent the solution in Chebyshev T basis and the derivative in the ultraspherical C^(k) basis so the operators are banded (differentiation upper triangular with one superdiagonal, multiplication by a function banded with the bandwidth of its Chebyshev degree); the linear system is almost banded, solved with cost O(N) (adaptive QR), condition number of order N**0 to N**2 instead of N**4; the method behind Chebfun's chebop.
Chebyshev-tau, Galerkin and Chebop adaptive solvers: boundary conditions are imposed by replacing the highest rows (tau) or by basis recombination (Galerkin, Shen), preserving a banded structure; the result at tolerance 1e-13 uses typically 50 to 300 coefficients for smooth coefficients; stopping criterion: trailing coefficients below tol times the max coefficient for 17 consecutive entries (plateau detection).
Continuation (homotopy) for nonlinear BVP: embed the problem in a parameter family F(y, lambda) = 0 and track the solution branch using a predictor (tangent via the bordered system) and corrector (Newton) with pseudo-arclength constraint (y - y_old)^T t + (lambda - lambda_old) t_lambda = ds, so that folds (limit points where F_y is singular) are passed; step size ds control by Newton iteration count (halve if more than 6, double if fewer than 3); software AUTO, MATCONT, BVP continuation in BVP_SOLVER.
Bordered system and fold detection: a limit point is flagged when det F_y changes sign along the branch while the bordered matrix [[F_y, F_lambda],[t^T]] stays nonsingular; a branch point is detected by test functions (bialternate products of the Jacobian for Hopf: det(2 J circ I) sign changes), followed by branch switching using the Lyapunov-Schmidt reduced algebraic bifurcation equation.
Newton-Kantorovich and quasilinearization for BVP: replace the nonlinear ODE by the sequence of linear BVPs y_(k+1)'' = f(y_k) + f_y(y_k)(y_(k+1) - y_k) with quadratic convergence under the Kantorovich conditions and a good starting profile; a damping parameter (Armijo line search on the natural monotonicity test of Deuflhard) avoids divergence; initial profiles from continuation in a small parameter or from the asymptotic outer solution.
Singular and layer BVP fallback: singular perturbation y'' eps = f has boundary layers of width eps**(1/2): use Shishkin or Bakhvalov meshes (piecewise uniform with transition point min(1/2, sigma eps ln N / beta)) giving uniform error O(N**(-1) ln N) for upwind or O(N**(-2) ln**2 N) for central schemes independent of eps; on a standard uniform mesh the error is O(1) when h > eps.
Eigenvalue BVP by shooting and Prufer transformation (Sturm-Liouville): theta' = (1/p) cos**2 theta + (lambda w - q) sin**2 theta counts zeros so the n-th eigenvalue is found by bisection on the oscillation count; Matslise-style constant perturbation methods with piecewise constant coefficient approximations give eigenvalues of high index with error O(h**(2q)) uniform in the index n; used when a spectral matrix method would deliver unreliable high eigenvalues.
Delay and neutral differential equations:
Method of steps for DDE y'(t) = f(t, y(t), y(t - tau)): on each interval [k tau, (k+1) tau] the delayed term is the known previous solution, so the problem becomes an ODE; discontinuities in derivatives of order k propagate: a jump in y' at t = 0 appears in y'' at t = tau, in y''' at 2 tau (for retarded DDE the solution smooths by one derivative per delay), so the integrator must stop at these breaking points or lose order.
Continuous Runge-Kutta for DDE (Bellen-Zennaro, Shampine-Thompson dde23): an embedded pair with a continuous extension of the same order as the method (order 4 or 5) evaluated at delayed times; lower order interpolation of the history gives global order of the interpolant; breaking point tracking with ddesd-like state-dependent delays tau(t,y) found by event location of t - tau(t, y(t)) hitting a previous breaking point.
State-dependent delays and vanishing delays: tau(t,y) -> 0 introduces a neutral-like singularity (e.g., pantograph y' = a y(t) + b y(q t) with 0 < q < 1) where the delayed argument approaches t at t = 0; the solution of the pantograph equation is analytic but not entire for q < 1, with the convergence of the Dirichlet series sum a_n(q) t**n and the step-size cannot grow geometrically for q < 1 in explicit codes.
Neutral DDE y'(t) = f(t, y, y(t - tau), y'(t - tau)): discontinuities do not smooth (a jump in y' propagates as a jump in y' at every multiple of tau); the integrator must treat the history derivative accurately: use RADAR5 (Radau IIA, order 5, handles neutral and state-dependent delays with implicit step) or DDE23 (Shampine-Thompson) extension, and require the neutral stability condition |d f/d y'(t - tau)| < 1 else the problem is ill-posed.
Stability of DDE numerics (P-stability, GP-stability): a method is P-stable if it preserves the asymptotic stability of y' = a y(t) + b y(t - tau) for all step sizes with tau = m h and a, b stable; implicit RK methods with continuous extensions of Gauss and Radau type are GP-stable for linear scalar DDE; the stability region of the exact DDE is the set |b| < -a (for a < 0, real coefficients) union a rotation parameter region characterized by sin(w tau) curves.
Characteristic roots of linear DDE (Breda-Maset-Vermiglio, DDE-BIFTOOL): the infinitesimal generator of the solution semigroup is discretized by Chebyshev pseudospectral collocation (N about 10 to 20 points), giving eigenvalues approximating the rightmost characteristic roots with spectral accuracy: error O(N**(-N)) times a constant; used to compute stability charts and Hopf bifurcation points of delay systems.
Lambert W for scalar linear DDE: y'(t) = a y(t) + b y(t - tau) has characteristic roots s_k = (1/tau) W_k(b tau e**(-a tau)) + a, k an integer; the rightmost root comes from the principal or the 0 and -1 branch; stability holds iff the real part of the rightmost root is negative; each root is a solution of the characteristic equation s - a - b e**(-s tau) = 0, which can be verified by direct substitution.
Differential-algebraic equations:
DAE index and Pantelides structural analysis: build the bipartite equation-variable graph, find a maximal matching, and differentiate the equations in an alternating-path set until the matching is perfect; the number of differentiations gives the structural index (at most the differentiation index) and the dummy derivative method (Mattsson-Soderlind) chooses states to remove drift; Pantelides fails on problems where the structural index differs from the true index (symbolic cancellation in a Jacobian, signature matrix of Pryce delivering exact results).
Pryce's structure method and Sigma-method: signature matrix Sigma with sigma_ij the highest derivative order of variable j in equation i, solve an assignment problem for offsets c_i and d_j with c_i >= 0; the system Jacobian J_ij = d f_i / d x_j^(d_j - c_i) must be nonsingular for the method to apply; the index equals max c_i + (1 if some d_j equals 0); Taylor-series DAE solvers (DAETS) use this to propagate Taylor coefficients order by order.
Semi-explicit index 1 DAE solved by BDF or Radau: y' = f(y,z), 0 = g(y,z) with g_z nonsingular; the algebraic variables inherit the order of the method for BDF at variable step with constant error, and for Radau IIA order 2s-1 in both; the implicit system with mass matrix M = diag(I, 0) is solved by the modified Newton, with the algebraic component excluded from the error norm for index 2 and 3 problems (scaled by h**(index-1)).
Index 2 problems (Hessenberg index 2) y' = f(y,z), 0 = g(y): Radau IIA yields order 2s-1 in y and s in z for index 2 (at least s in z), BDF variable-step with step ratio restrictions attains order k in y and k in z; in Newton iterations for index 2 the error estimator should be multiplied by h to avoid scaling by 1/h of the algebraic part (Hairer-Wanner h-scaling).
Index 3 mechanical systems (GGL formulation): q' = v - G(q)^T mu, M v' = F - G^T lambda, 0 = g(q), 0 = G(q) v; stabilized by the Gear-Gupta-Leimkuhler formulation to index 2 with algebraic variables lambda and mu; the Newton matrix is solved by block elimination; the Baumgarte stabilization with parameters (alpha, beta) has no robust choice and is not recommended for long time or stiff cases.
Projection methods for constrained mechanics (SHAKE, RATTLE, Rattle with velocity constraints): RATTLE is the symmetric symplectic Verlet scheme on the constraint manifold, second order for q and v with both position and velocity constraints enforced exactly at each step; each step solves a nonlinear system for lambda by the iterative SHAKE sweep (Gauss-Seidel on the constraints) with typical tolerance 1e-10 relative; cost O(n_constraints) for chain molecules and O(n**3) for general.
Rosenbrock for DAE (RODAS, GRK4A) and Radau for DAE with mass matrix: handle M y' = f(y) with singular M by writing the stage equations with the mass matrix in the iteration matrix (M - gamma h J); Rodas order 4(3) works for index 1; the extension to index 2 requires specialized coefficients; the methods produce derivative information for the algebraic part by the transformation when stiffly accurate.
Consistent initialization of DAEs: compute y(t0) and y'(t0) that satisfy g(y, y', t) = 0 and all hidden constraints; the BDF startup requires consistent derivative; the Brenan-Campbell-Petzold DAEs initializer solves the system with a pseudo-timestep (BDF1 with tiny h) and Newton; failure: inconsistent initial conditions produce a huge first residual and a step size of order roundoff; the diagnostic is the residual of the differentiated constraints.
Stochastic differential equations:
Euler-Maruyama convergence laws: for dX = a dt + b dW with globally Lipschitz coefficients strong order 1/2 (E|X_T - X_N|**2)**(1/2) <= C h**(1/2), weak order 1 (|E phi(X_T) - E phi(X_N)| <= C h) for smooth phi; the strong order is sharp (additive noise gives order 1); with superlinear drift the explicit scheme diverges in L2 (Hutzenthaler-Jentzen-Kloeden) while the tamed Euler scheme (a/(1 + h|a|)) converges with strong order 1/2.
Milstein scheme: X_(n+1) = X_n + a h + b dW + (1/2) b b' (dW**2 - h), strong order 1 under Lipschitz-differentiable b; for multidimensional noise with non-commuting diffusion fields it requires Levy areas A_ij = (1/2) integral (W_i dW_j - W_j dW_i), whose simulation costs O(1/h) per step (Gaines-Lyons, Wiktorsson), so use the commutative-noise or diagonal-noise cases or derivative-free versions; weak order 1 same as Euler.
Stochastic Runge-Kutta (Roessler SRK, Kloeden-Platen): derivative-free SRK schemes with strong order 1 or 1.5 (additive noise) or weak order 2, 3 with only O(1) evaluations per step; SRA1, SRA3 (additive noise, strong order 1.5) and SRI (strong order 1.5) as in Roessler; adaptive time stepping (Burrage, Lamba) using the difference between embedded Euler and Heun estimates.
Stiff SDE solvers: drift-implicit Euler with strong order 1/2; the exact test equation dX = lambda X dt + mu X dW is mean-square stable iff 2 Re(lambda) + |mu|**2 < 0 and drift-implicit Euler (theta = 1) preserves this for all h; the implicit midpoint (theta = 1/2) is not stable for stiff noise; use split-step backward Euler (SSBE) or a balanced implicit method (Milstein-Platen-Schurz).
Mean-square stability of the stochastic theta method: for the test dX = lambda X dt + mu X dW the discrete mean square factor is E|R|**2 = ((1 + (1 - theta) h lambda)**2 + h mu**2)/(1 - theta h lambda)**2; for lambda = -10, mu = 3 at theta = 1 and h = 0.1 this equals ((1 - 0)**2 + 0.9)/4 = 0.475 < 1, stable (checked by direct arithmetic); for real lambda the method is mean-square stable for all h when theta >= 1/2 and 2 lambda + mu**2 < 0.
Multilevel Monte Carlo for SDE (Giles): estimator sum over levels l of E[P_l - P_(l-1)] with Euler on step h_l = 2**(-l) T and coupling of Brownian increments between levels; variance of the level difference is O(h_l) for Euler and O(h_l**2) for Milstein, giving total cost O(eps**(-2)) for Milstein versus O(eps**(-3)) for plain Monte Carlo with Euler at accuracy eps in the RMS error; levels allocated by N_l proportional to sqrt(V_l h_l).
Quasi-Monte Carlo with Brownian bridge for path functionals: the Brownian bridge or PCA construction orders the Gaussian increments by importance and lowers the effective dimension, restoring the near O(1/N) convergence of Sobol points (instead of N**(-1/2)) for smooth payoffs with effective dimension about 5 to 10; Owen scrambling gives an unbiased error estimate by independent randomizations.
Fokker-Planck and the moment closures as an alternative to path simulation: the density p(x,t) satisfies d_t p = -d_x(a p) + (1/2) d_xx(b**2 p); finite volume with Chang-Cooper scheme preserves positivity and the equilibrium for Ornstein-Uhlenbeck at any h; only viable for dimension at most 3 and fails beyond 4 where Monte Carlo or sparse grid is required; moment closure (Gaussian or cumulant truncation) is unbounded in error for multimodal densities.
Exact and bridge simulation: for geometric Brownian motion and the Ornstein-Uhlenbeck process the Gaussian transition density gives exact simulation at any step; the Cox-Ingersoll-Ross process uses the noncentral chi-squared exact sampler or the quadratic-exponential (Andersen) scheme which keeps positivity with weak error O(h) when the Feller condition fails; Euler for CIR requires truncation (full truncation scheme) to remain defined.
Stochastic simulation of chemical kinetics (Gillespie SSA, tau-leaping): SSA exact with cost proportional to the number of reaction events; tau-leaping advances by Poisson jumps K_j = P(a_j tau) with tau chosen so that propensities change by at most epsilon (Cao-Gillespie-Petzold, epsilon about 0.03); the explicit tau-leap has weak order 1 and can produce negative populations (binomial tau-leaping fixes it); hybrid (chemical Langevin or deterministic ODE) for fast partitions.
Taylor-series, Lie-series and automatic differentiation methods:
Taylor series ODE method of order p: with the recurrence of Taylor coefficients (Moore, Barton, Jorba-Zou): for y' = f(y) with elementary operations the coefficients c_(k+1) = (1/(k+1)) [f(y(t))]_k obtained by the automatic differentiation of the expression with cost O(p**2) per step (convolutions) and error h**(p+1) times the next coefficient; pure-Python check on y' = y**2, y(0) = 1: with h = 0.3 error 3.5e-3 at p = 4, 2.8e-5 at p = 8, 1.8e-9 at p = 16 (exact c_k = 1, remainder 0.3**(p+1)/(1 - 0.3)), matching the predicted geometric law.
Optimal Taylor order and step size (Jorba-Zou): for tolerance eps choose p = -0.5 ln(eps) + 1 and h = rho/e**2 with rho the estimated radius of convergence from the last two coefficients (rho = min((||c_p||)**(-1/p), ||c_(p-1)||**(-1/(p-1)))); at eps = 1e-16 the order is about 19 to 20 and the cost per step O(p**2) f-operations; high order Taylor beats RK above 1e-10 for expensive f-structures when f is a composition of elementary functions.
TIDES and Taylor code generation (Abad-Barrio-Blesa-Rodriguez): translates an ODE system to a sequence of elementary operations (rational, exponential, trigonometric, powers) via a code generator that produces C or Fortran code evaluating all Taylor coefficients up to order p; speed advantage over RK of order 8 of factor 2 to 10 for 1e-14 accuracy; supports multiple precision (MPFR) for accuracy beyond double; the step size uses the convergence radius estimate with an extra safety factor.
Taylor methods in the Floating-point jet formalism (taylor package by Jorba and Zou; ODE.jl TaylorIntegration): store the jets as truncated polynomial arrays of order p and overloaded arithmetic; cost for multiplication is O(p**2), for exp and trigonometric O(p**2) by the recurrence (e.g., u = exp(v): u_(k) = (1/k) sum_(j=1..k) j v_j u_(k-j)); transcendental arguments inside f are the standard failure to be checked: functions without a recurrence (non-D-finite) require preceding differential representation.
Taylor coefficients of elementary functions by ODE recurrence: u = exp v gives u' = v' u, so k u_k = sum_(j=1..k) j v_j u_(k-j); u = ln v gives v u' = v', u_k = (v_k - (1/k) sum_(j=1..k-1) j u_j v_(k-j))/v_0; sine and cosine need a coupled recurrence k s_k = sum j v_j c_(k-j) and k c_k = -sum j v_j s_(k-j); u = v**a gives v u' = a u v', k v_0 u_k = sum_(j=1..k) (a j - (k - j)) v_j u_(k-j); all are checked algebraic identities.
Taylor models and the Berz-Makino arithmetic: a Taylor model is a pair (P, I) of polynomial P of order n and an interval remainder I with f(x) in P(x) + I over the domain; arithmetic closes with remainder bounds and the wrapping effect is reduced by higher order (the dependence problem decays with order, the overestimation is O(w**(n+1)) for domain width w); used for validated integration and global optimization.
Lie series method: y(t+h) = sum_(k=0..p) (h**k/k!) (D**k) y(t) with D = f . grad the Lie derivative, which for polynomial vector fields yields the same coefficients as the Taylor recurrence but term by term via the recursion D**(k+1) y = D(D**k y); symbolic Lie series of high order are expensive (expression swell) unless using the recurrences of coefficient arrays (Grobner-Knapp); applied to celestial mechanics with exact N-body in the Kepler variables.
Automatic differentiation of the ODE solution for sensitivities: forward sensitivity S' = f_y S + f_p requires solving n*(n_p + 1) equations (cost about (1 + n_p)x per step), adjoint sensitivity requires a backward integration with checkpointing (revolve or binomial) with cost independent of n_p; the adjoint of an explicit RK step is the RK step with transposed tableau (discretize-then-optimize) giving exact discrete gradients but not the continuous adjoint accuracy.
Adjoint sensitivity analysis with checkpointing (CVODES, Revolve): forward solve stores c checkpoints, backward integration of the adjoint system lambda' = -f_y^T lambda - g_y^T from T to 0 recomputes forward segments from checkpoints; extra memory c*n and extra work factor about log(N)/log(c+1) of the forward cost under the binomial schedule (Griewank-Walther); the continuous adjoint can fail to match the gradient of the discretized objective by O(h**p).
Stiff sensitivities and variational equations: for stiff problems the sensitivity system inherits the stiffness and must be integrated implicitly together with the state (staggered corrector shares the Newton matrix, simultaneous corrector doubles size); error control should include the sensitivities in the norm (sensitivity error control) else the parameter gradients lose accuracy by factors of 10 to 1000.
Neural ODE and continuous adjoint with reversible solvers: the memory-free reverse integration of the state in the adjoint is unstable for dissipative flows (reverse solution diverges like exp(|lambda| T)); use checkpointed or asynchronous leapfrog reversible solver (ALF, MALI) to get exact gradient with O(1) memory at order 2; failure: backsolve with plain dopri5 gives gradients with relative error above 1e-2 for stiff or chaotic flows.
Parallel-in-time and iterative methods:
Parareal (Lions-Maday-Turinici): U_(n+1)^(k+1) = G(U_n^(k+1)) + F(U_n^k) - G(U_n^k) with coarse G and fine F propagators; converges after at most N iterations and superlinearly in k for the linear case with error bound proportional to (C T)**k/k! at finite k; speedup at most N/K where K is the number of iterations and N the number of time slices, with efficiency below 1/K; for hyperbolic and oscillatory problems the iteration count grows with the wave number and parareal is ineffective.
Parareal speedup and efficiency formula: with cost ratio c = cost(G)/cost(F) per slice, the total time is K (N cost(G) + cost(F)) and sequential time N cost(F), so speedup = N/(K (1 + N c)) (K iterations); for N = 100, K = 5, c = 0.01 the speedup is 100/(5*2) = 10; the speedup cannot exceed 1/c and tends to saturate.
PFASST (Emmett-Minion): parallel full approximation scheme in space and time, combining spectral deferred correction (SDC) sweeps on each time slice with FAS coarsening in space and in the quadrature nodes; parallel efficiency 40 to 60 percent, better than parareal (about 1/K) for diffusion type problems since the SDC sweeps are cheap with hierarchy; used for PDE with space-time parallelism on 10**5 cores.
Spectral deferred correction (Dutt-Greengard-Rokhlin): solves the Picard integral equation y(t) = y0 + integral f at Gauss-Lobatto nodes by repeated low-order sweeps (Euler) on the residual equation; each sweep raises the order by 1 up to the quadrature order 2M - 2, so M nodes and K sweeps give order min(K, 2M - 2); stability region shrinks for implicit or explicit SDC with numbers of sweeps and stiffness (order reduction for stiff problems).
Multigrid reduction in time (MGRIT, Falgout et al., XBraid): parallel-in-time multigrid with F- and C-relaxation on a time grid of coarsening factor m; convergence factor independent of N for parabolic problems (about 0.1 to 0.3), cost per cycle about (1 + 2/m) fine propagations; speedup of order N/(K (1 + 2/m)) where the multilevel hierarchy replaces parareal's sequential coarse solve; nonlinear problems use FAS version.
Space-time multigrid and ParaExp: ParaExp (Gander-Giraldo) for linear problems with an inhomogeneity y' = A y + g(t): split the time interval into slices where the homogeneous problem (propagator exp(A tau), costing Krylov action) is propagated in parallel and the inhomogeneous particular solution with zero initial value is solved with any ODE method; the total parallelism is perfect with N processes and cost about twice sequential (two solves); used for wave equations where parareal fails.
Waveform relaxation (Picard-Lindelof iteration and Jacobi/Gauss-Seidel waveform relaxation): for y' = f(t, y) the iterate y^(k+1)' = f(t, y^(k+1), y^(k)) in decoupled blocks converges superlinearly on finite intervals, with the bound ||y - y^(k)|| <= (L T)**k/k! ||y - y^(0)||; windowing is needed for stiff or unstable problems; used for circuit simulation (Lelarasmee, Ruehli, Sangiovanni-Vincentelli); the acceleration by multigrid in time (MGWR) removes the dependence on window length.
Picard iteration verification: for y' = y, y(0) = 1 the Picard iterates are the truncated exponential series sum (t**j/j!) up to j = k; the error after k iterations on [0, T] is bounded by e**T T**(k+1)/(k+1)!; for T = 1 and k = 10 the bound is 6.8e-8, consistent with the 1/(k+1)! law; Chebyshev-Picard iteration (Bai-Junkins) on Chebyshev nodes allows parallel evaluation of f at all nodes and the integral by a fixed matrix, giving machine precision with about 20 iterations for smooth nonstiff problems.
Anderson acceleration of fixed-point and Newton-Krylov in implicit stages: apply Anderson mixing with depth m = 3 to 5 on the implicit stage equation (Walker-Ni) instead of Newton for large systems or with matrix-free; convergence resembles GMRES on linear problems; failure: stagnation without line search for strongly nonlinear problems; stop when ||residual|| is below 0.1 times the local truncation error tolerance (inexact Newton with the forcing term eta ~ 0.1).
Inexact Newton-Krylov in implicit time stepping (Brown-Hindmarsh, SUNDIALS KINSOL, CVODE): solve the Newton correction by GMRES with the Jacobian-vector product approximated J v = (f(y + sigma v) - f(y))/sigma with sigma = sqrt(eps)*(1 + ||y||)/||v||, forcing eta from the Eisenstat-Walker choice; preconditioner from the approximate Jacobian (diagonal blocks, ILU, or operator splitting) is essential, since the GMRES iteration count grows like the stiffness ratio unpreconditioned.
Validated and rigorous integration:
Validated integration with interval Taylor (Moore, Lohner AWA, VNODE-LP): enclose the flow by a priori bounds from the Picard-Lindelof operator on a rough enclosure (Banach fixed point test) then advance the Taylor series with a remainder interval from the (p+1)-st Taylor coefficient on the enclosure; wrapping effect is controlled by QR (parallelepiped) or Lohner's coordinate transformation, with a ellipsoid or Taylor model alternative; guaranteed width growth bound exp(lambda t) for linearization of unstable flows.
Lohner QR method for wrapping effect: represent the reachable set as y_n + A_n r_n + [-e, e] with A_(n+1) = Q_(n+1) from QR decomposition of the propagated interval matrix; reduces the exponential overestimation of the parallelepiped method for rotating flows; the interval method without it grows by factor sqrt(2) per rotation by 45 degrees (the harmonic oscillator blows up as 2**(t/pi) with naive interval step).
CAPD library (Kapela, Zgliczynski, Wilczak): C1 Lohner method and Taylor models with rigorous bounds on the Poincare maps; used for computer-assisted proofs of periodic orbits, the Lorenz attractor (Tucker 2002) and chaos in the Rossler system; the enclosure width grows like exp(lambda_1 t) so the usable horizon is about ln(1/eps_machine)/lambda_1 Lyapunov times (about 36 in double precision, less with wrapping).
Taylor model integration (Berz-Makino COSY INFINITY) with shrink wrapping: global polynomial enclosure of the flow as a function of the initial condition with the remainder small (order 10 to 20) so that the set image remains accurate for several Lyapunov times; the shrink-wrap method absorbs the remainder into the polynomial coefficients; fails for long-time chaotic flows because of exponential growth of the nonlinear terms.
Interval Newton and Krawczyk for BVP and periodic orbits: apply the Krawczyk operator K(X) = c - Y F(c) + (I - Y F'(X))(X - c) to a Poincare map; if K(X) is a subset of the interior of X then a unique solution exists in X, certifying periodic orbits; precondition Y as the inverse of the midpoint Jacobian, with shift to the near root; the contraction test requires ||I - Y F'(X)|| < 1 (checked in the rigorous arithmetic).
Radii polynomial approach and rigorous continuation (van den Berg, Lessard): validate a Newton-like operator T on a Banach space of Fourier or Chebyshev coefficients by constructing radii polynomials p(r) with p(r) < 0 for some r in (0, r_max) certifying a unique zero within radius r; computer-assisted proofs of existence of periodic orbits, homoclinic and heteroclinic connections in ODEs and PDEs.
Asymptotic and perturbation methods:
Regular perturbation and secular terms: for y' = f(y, eps) with a smooth dependence on eps the expansion y = y_0 + eps y_1 + eps**2 y_2 holds uniformly on t = O(1) but secular terms (t sin t) in y_1 make it fail for t = O(1/eps); the diagnostic is a growth in the linearized variational solution; the cure is multiple scales, averaging or renormalization group methods (Chen-Goldenfeld-Oono).
Multiple scales analysis (Bender-Orszag, Kevorkian-Cole): for x'' + x + eps h(x, x') = 0 introduce the slow time T = eps t and the ansatz x = A(T) e**(it) + c.c.; removing secular terms yields amplitude equations 2 i A' = -<h> (resonant average); for Duffing eps x**3 gives frequency shift omega = 1 + (3/8) eps a**2 where a is the amplitude, checked by RK4 integration at eps = 0.1 and a = 1: measured omega = 1.03672 versus first order 1.0375, and the second order value 1 + (3/8) eps a**2 - (21/256) eps**2 a**4 = 1.03668 matches to 4e-5.
Method of averaging (Krylov-Bogoliubov, Sanders-Verhulst-Murdock): x' = eps f(x, t) with periodic dependence, the averaged system y' = eps <f>(y) with <f> = (1/T) integral_0^T f dt keeps |x - y| = O(eps) on the time scale 1/eps; second order averaging gives O(eps**2) on 1/eps; for the hyperbolic fixed points the error holds uniformly in time; the KAM approach is needed for the integrable case on exponentially long times.
Poincare-Lindstedt method: rescale time tau = omega t with omega = omega_0 + eps omega_1 + eps**2 omega_2 (truncated series) choosing the omega_k to remove the secular terms in each order; for the Duffing oscillator x'' + x + eps x**3 = 0 with x(0) = a, the first order gives omega = 1 + (3/8) eps a**2; for the Van der Pol limit cycle, the amplitude is 2 and omega = 1 - eps**2/16 + O(eps**4); breaks down near separatrices (frequency goes to 0 logarithmically).
Matched asymptotic expansions for singular perturbation: eps y'' + a(x) y' + b(x) y = 0 with a > 0 has a boundary layer at x = 0 of thickness eps/a(0); outer solution y_o solves the reduced equation a y' + b y = 0, inner variable xi = x/eps, matching by Van Dyke's rule (the m-term inner expansion of the n-term outer equals the n-term outer expansion of the m-term inner); the uniform composite y_c = y_o + y_i - common part is accurate to O(eps); failure: turning point with a(x0) = 0 or interior layers need nonstandard scalings.
Boundary-layer width diagnostic: layers for eps y'' + a y' + b y = 0 have width eps/|a|, shock layers for u u' = eps u'' have width eps, corner layers at the matching of two outer solutions; a uniform mesh with h larger than the layer width produces oscillations of amplitude O(1) for central differences; the Peclet number a h/(2 eps) < 1 guarantees monotone solutions.
WKB approximation (Liouville-Green): for eps**2 y'' = Q(x) y the leading terms y ~ Q**(-1/4) exp(+/- (1/eps) integral sqrt(Q) dx) with relative error O(eps) away from turning points, bounded by the variation of the error control function F = integral Q**(-1/4) (d**2/dx**2)(Q**(-1/4)) dx (Olver); at turning points use the Airy connection formula giving the Bohr-Sommerfeld condition integral_a^b p dx = (n + 1/2) pi eps with error O(eps**2) per level for smooth wells (the exact for harmonic oscillator).
Normal forms, resummation and power-series numerics:
Birkhoff and Poincare-Dulac normal forms for numerics: near an equilibrium remove nonresonant monomials order by order via near-identity changes of variable solving the homological equation L_A h = g (with eigenvalue denominators lambda.m - lambda_j that are small divisors near resonance); truncating at order N gives the dynamics with remainder O(r**(N+1)) and for Hamiltonian elliptic points the action variables are conserved to exp(-c/r) times (Nekhoroshev); use for the reduced slow dynamics and bifurcation analysis (center manifold, Hopf coefficient).
Center manifold reduction numerics: compute h(u) in x = u + h(u), invariance equation Dh(u)(A u + f) = B h + g, solved as a power series in u by the homological equation, or by collocation (Chebyshev) for the unique smooth manifold; reduces a n-dimensional problem to dimension of the critical eigenspace; first Lyapunov coefficient l1 = Re(c1)/omega computed to find the Hopf type; checked on Van der Pol (l1 < 0 supercritical).
Frobenius series numerics: near a regular singular point x0 with indicial exponents r1, r2, the series y = (x - x0)**r sum a_k (x - x0)**k with a_k from the recurrence P(r + k) a_k = -sum_(j=1..k) Q_j(r + k - j) a_(k-j); when r1 - r2 is a positive integer the second solution has a logarithm term, and the recurrence for the first solution breaks down for r2 (the division by P(r2 + N) = 0): compute the log coefficient from the limit; radius of convergence equal to the distance to the nearest other singularity.
Power series evaluation, analytic continuation by stepping: the series solution at x0 with radius R is re-expanded at x1 = x0 + 0.5*R after evaluating y and y' there, giving analytic continuation along a path with cost O(N**2) per Taylor re-expansion for linear D-finite ODE with polynomial coefficients (N terms), or O(N) via the three-term recurrence; with error control by the tail estimate of the geometric ratio; used by the Chudnovsky-Chudnovsky/Mezzarobba method and in arbitrary precision (arb) with rigorous bounds.
Numerical analytic continuation of D-finite functions (Mezzarobba, Chudnovsky-Chudnovsky, van der Hoeven): bit-burst algorithm evaluates y at a point z by splitting z into pieces z_k of 2**k bits and binary splitting of the Taylor series between consecutive points, reaching the quasi-optimal cost O(M(n) log**2 n) for n bits of precision; rigorous tail bounds by majorant series (Cauchy majorants for the recurrence); basis of the arb function evaluation of hypergeometric functions.
Pade and Pade-Hermite approximants for ODE solutions: the [L/M] Pade approximant of a power series solution resums beyond the radius of convergence and locates poles (singularities) of the solution (poles of the Pade approximant converge to poles of the function; spurious pole-zero pairs (Froissart doublets) have residue below the noise level and are detected by that); the convergence in capacity (Stahl, Nuttall-Pommerenke) holds for meromorphic or algebraic branch cuts; Hermite-Pade type extends to algebraic ODE with branch points; compute by the QD algorithm or the robust SVD-based method (Gonnet-Guettel-Trefethen).
Singularity location by Taylor series ratio and Domb-Sykes plots: for a solution with nearest singularity at t_* of type (t_* - t)**(-alpha) the coefficients obey c_(k+1)/c_k = (1/t_*) (1 - (1 - alpha)/(k+1)) approximately, so the plot of c_(k+1)/c_k versus 1/k is a straight line with intercept 1/t_* and slope -(1-alpha)/t_*; used to detect blow-up time for y' = y**2, y(0) = 1: c_k = 1, t_* = 1, alpha = 1 exactly (the line is flat at intercept 1).
Blow-up and finite-time singularity continuation: for y' = y**p with p > 1 the solution y = (y0**(1-p) - (p-1) t)**(-1/(p-1)) blows up at t_* = y0**(1-p)/(p-1) so a fixed step integrator fails; use the arclength reparametrization ds = dt/(1 + ||f(y)||) or the change of variables u = 1/y**(p-1) that makes the singularity linear and finite; the reparametrized integral reaches t_* with the monotone speed, and t_* estimate is by the extrapolation of u(s) to zero.
Borel-Pade summation for divergent series solutions: for a formal series sum a_k x**k with a_k ~ k! A**(-k) (Gevrey 1), the Borel transform B(t) = sum a_k t**k/k! has radius A, the Laplace integral integral_0^infinity e**(-t) B(x t) dt is evaluated using the Pade continuation of B, valid when no singularity lies on the integration ray; on a Stokes line (singularity on the ray) use lateral summation (average of the two lateral integrals gives the median sum) and the exponentially small jump; checked on the Euler series sum (-1)**k k! x**k whose Borel sum is e**(1/x) E1(1/x)/x.
Optimal truncation and error of asymptotic series solutions: truncate the divergent series at the smallest term k_opt about 1/(A x), the error is of order e**(-1/(A x)) times powers of x; for the Euler series at x = 0.1 the smallest term is at k = 10 with size 10!*1e-10 = 3.6e-4 (exact arithmetic: 3628800e-10), which bounds the achievable accuracy of the unresummed series; hyperasymptotics (Berry-Howls, Olde Daalhuis) continues past the smallest term for improved accuracy.
Stokes phenomenon in ODE asymptotics: solutions of linear ODE with irregular singular point (Airy, Bessel at infinity) have an asymptotic expansion that is valid only in a sector; the subdominant exponential switches on across the Stokes line with the multiplier S (Airy: Stokes multiplier i); numerics: connect by integrating along rays in the complex plane avoiding the Stokes lines (steepest path) for stable evaluation; verified for Airy by direct integration comparing with the e**(-(2/3) z**(3/2)) leading behavior.
Exact WKB and Voros resurgence: for eps**2 psi'' = Q psi the Borel-summed WKB series and Stokes graphs of the quadratic differential Q dx**2 give exact quantization conditions with exponentially small corrections; Delabaere-Dillinger-Pham formula for quartic potentials; numerics: Pade-Borel resummation of the Voros symbols; used to resolve the tunneling splittings that standard WKB cannot give.
Newton polygon and dominant balance for local behavior: for an ODE near a singularity or at infinity find the power of the leading behaviors y ~ C (x - x0)**r by testing dominant balances among the terms (Bender-Orszag); if the exponents are irrational or the leading coefficient must be a free constant, the Painleve test (Kovalevskaya exponents with resonance conditions) decides whether the solutions are single valued (Painleve property); used to diagnose the non-integrability of a system and to select the algorithm for blow-up.
Painleve test (Ablowitz-Ramani-Segur): substitute y ~ a (x - x0)**p, determine p and a by dominant balance, find the resonances r (the exponents at which arbitrary constants enter) from the linearization, and verify compatibility conditions (no logarithms); passing the test indicates integrability by the inverse scattering approach, failing indicates movable branch points (ODE solutions with branch points after the continuation) and a global tool such as Pade needs care.
Linear algebra, Floquet and invariant objects:
Matrix exponential and fundamental matrix for periodic systems (Floquet): the monodromy matrix M = Phi(T) from integrating the variational equation over one period yields multipliers mu_i = eigenvalues of M and Floquet exponents lambda_i = ln mu_i/T; the stability of the periodic orbit requires |mu_i| < 1 for all nontrivial multipliers; for Hill's equation use the Hill determinant (Hill-Whittaker) or the Floquet-Fourier (harmonic balance) with Toeplitz matrix of order 2N + 1; the numerical conditioning of M is exp(sum of the positive exponents), losing digits for strongly unstable orbits, remedied by multiple shooting monodromy (periodic Schur decomposition, Lust 2001).
Lyapunov exponents by QR and the Benettin algorithm: integrate the variational equation with an orthonormal frame, re-orthonormalize with QR every tau, and accumulate lambda_i = (1/(N tau)) sum_k ln R_(ii)^(k); the convergence is O(1/sqrt(T)) (statistical) and O(1/T) for the finite-time; discrete QR on the stable and unstable manifolds converge the exponents; check by the sum of the exponents equal to the mean divergence of the flow (Lorenz: lambda_1 + lambda_2 + lambda_3 = -(sigma + 1 + beta) = -13.667 for sigma = 10, beta = 8/3).
Finite-size and covariant Lyapunov vectors (Ginelli, Wolfe-Samelson): backward-forward algorithm yields covariant vectors from the Gram-Schmidt vectors by solving upper triangular systems with R factors recorded; cost 3 to 4 times the exponent computation and memory proportional to the stored R-matrices; used for hyperbolicity tests (angle between stable and unstable directions).
Harmonic balance and Galerkin for periodic solutions: substitute x(t) = sum_(|k| <= N) c_k e**(i k w t) and solve the algebraic system for c_k and w (with phase condition), with spectral accuracy for analytic solutions; the Jacobian is a block Toeplitz-plus-diagonal matrix with condition proportional to N**(2m) for an order m ODE; used in nonlinear circuit simulation, rotordynamics, and continuation (MANLAB, HarmonicBalance.jl).
Periodic orbit continuation via collocation (AUTO, MATCONT): orbit y(t) on the scaled interval [0,1] with period T unknown, collocation with Gauss points (ntst = 20 to 40 intervals, ncol = 4) and the integral phase condition integral y_old'^T y dt = 0; Floquet multipliers from the collocation system by the structure (condensation of parameters); detect period doubling (mu = -1), torus (complex pair) and fold (mu = 1) bifurcations.
Shooting-free invariant manifolds (Krauskopf-Osinga, parametrization method of Cabre-Fontich-de la Llave): compute stable and unstable manifolds by solving the invariance equation K(lambda theta) = phi_t(K(theta)) with Taylor coefficients and a homological equation of order k with the nonresonance condition lambda**k != mu_j (the denominators), providing the manifold with a rigorous error a posteriori; reaching large globalization by continuation of orbit segments (growth of geodesic circles).
Koopman operator and DMD as data-driven fallbacks: for a system with no closed form but observed snapshots, dynamic mode decomposition fits a linear operator A with X' = A X by SVD truncation (rank r), the eigenvalues approximate the Koopman spectrum for the observables used, with the error governed by the span of the dictionary (EDMD); fails for systems with continuous spectrum or strong transients without delay embedding (Hankel DMD with window larger than twice the number of modes).
Model reduction for large ODE (POD-Galerkin, balanced truncation, DEIM): linear time-invariant systems use balanced truncation with the error bound ||G - G_r||_infinity <= 2 sum_(k>r) sigma_k (Hankel singular values); nonlinear systems use POD of snapshots with the discrete empirical interpolation for the nonlinearity (cost then independent of full dimension); the failure modes are the Kolmogorov n-width barrier for advection dominated systems and the instability of the Galerkin projection (fixes: least-squares Petrov-Galerkin).
Error estimation, tolerance proportionality and verification:
Global error estimation by Richardson (step doubling): run with h and h/2, global error of the finer approximately (y_(h/2) - y_h)/(2**p - 1) and local extrapolation gives the order p+1 value y_(h/2) + (y_(h/2) - y_h)/(2**p - 1); cost 3 times a single run for the two-fold redundancy but the estimate is asymptotic; for p = 4 the factor is 1/15, checked: RK4 on y' = -y + sin t over [0,1] errors 4.17, 4.09, 4.04 empirical orders for h = 0.2, 0.1, 0.05.
Global error by solving the adjoint problem (a posteriori for ODE, Estep, Cao-Petzold): the error at time T satisfies e(T) = sum over steps of local residual weighted by the solution of the adjoint equation, e(T) ~ integral z(t)^T r(t) dt with the dual z' = -f_y^T z, z(T) = psi (the quantity of interest); the numerical cost is a backward adjoint solve of the same order, giving the goal oriented error indicators for step size adaption on the quantity of interest.
Global error by the tolerance proportionality test: a code is tolerance proportional if the global error scales linearly with the tolerance; compute at tol, tol/10, tol/100: log10 of the achieved error against log10 of the tolerance should have slope 1 (a slope of about 0.8 to 1.2 is considered acceptable for Runge-Kutta with EPUS control, and 0.5 to 0.7 for Gear-type under error per step); a slope below 0.5 signals a stability limit, above 1.5 an overly conservative estimator.
Defect (residual) based verification: continuous extension u(t), compute the defect delta(t) = u'(t) - f(t, u(t)) at sample points; the true error satisfies ||e|| <= integral exp(L(t - s)) ||delta(s)|| ds (Gronwall with the logarithmic norm in place of L reduces overestimation); for the logarithmic norm negative (contractive flow) the bound is ||e|| <= max||delta||/|mu|; use as an independent check of the dense output rather than the step estimator.
Backward error view of ODE solvers: a numerical solution is the exact solution of y' = f(y) + delta(t) with ||delta|| <= defect bound; for the condition of the problem the forward error is bounded by the condition number of the flow (exp(L T) in general; polynomial for the neutrally stable flows), so the judgement of accuracy is based on the sensitivity: compute the finite-time Lyapunov exponent to say whether a tolerance of 1e-10 can deliver 1e-6 at the final time.
Two-solver comparison and reference solutions: compare two methods of different families (DP5 versus a BDF or Taylor) at tol and 0.01 tol; agreement within the larger tolerance times a factor 10 supports the claim; use the high order Taylor or extrapolated reference at 1e-14 in multiprecision (arbitrary precision Taylor series, TIDES) to generate the benchmark for the work-precision diagram (log tolerance versus log function evaluations or cpu time).
Work-precision diagram methodology: plot the achieved error versus cost for tolerances from 1e-3 down to 1e-12 in decades as a log-log curve for each method; the curves of order p methods are straight lines of slope about -1/p in log error versus log cost (cost per step constant); the cross-over between methods (BS3, DP5, Verner 8, Taylor 20) gives the tolerance ranges of optimality; ensure the same norm and initial step to remove bias.
Roundoff error and compensated summation in long integrations: the roundoff in stepping y_(n+1) = y_n + h*phi accumulates like sqrt(N) eps in random-walk behavior or N eps in biased accumulation (Brouwer's law for the energy in the N-body Hamiltonian problems: error grows like t**(1/2) for random roundoff); use Kahan compensated summation or the incremental form (store y_n and the correction term as a double-double pair) for the accumulation of the solution updates; this reduces the secular error by 2 to 3 orders for N > 1e6 steps.
Brouwer's law and the limit of precision: for long-term symplectic integration with step h and roundoff eps, the energy error grows like eps*sqrt(N) (Brouwer 1937) with N the steps, so a method of order p cannot reach below that, hence the choice of h is the balance of truncation error C h**p versus the roundoff eps/h*sqrt(T): the optimal step h* = (eps sqrt(T)/(p C T))**(1/(p+1)) minimizing the sum.
Verification by manufactured solutions and order tests: choose any smooth u(t) and set the source term g = u' - f(t, u) so that the exact solution is known; verify the empirical order log2(e_h/e_(h/2)) approaches the nominal order within 0.1 on a sequence of at least 4 refinement levels, staying outside the roundoff plateau (e > 100 eps) and verifying the stiffness order reduction with a Prothero-Robinson variant: BDF2 measured order 2.0, RK4 order 4.0 to 4.2, DP5 order about 5 on y' = -y + sin t.
Event detection, dense output and discontinuity handling:
Event location with Hermite interpolation of the root function: on a step with g(t_n) g(t_(n+1)) < 0 find the root by Brent's method on the cubic Hermite interpolant of g using g and its derivative g' = g_t + g_y f at the ends, accuracy limited by the interpolant (order 4); a post event step refines by the single Newton iteration on the integrator output (the local method, see Shampine-Gladwell-Brankin, event location for ODE); failure: several roots in one step missed if g oscillates inside the step, mitigated by the bound on |g''| h**2 < |g| at the end points.
Impact and Zeno behavior: for a bouncing ball with restitution e < 1 the sequence of event times accumulates at t_Z = (1 + e)/(1 - e) times the time of the first fall; the integrator will never pass t_Z by event restart; the remedy is an event counter with a switch to a sticking/contact-resting mode (Moreau time stepping, event-capturing) or a regularization by the minimum time between events.
Time-stepping for nonsmooth mechanics (Moreau-Jean, event-capturing): impact and friction handled as measure differential inclusions, M dv = F dt + R di with the complementarity condition 0 <= lambda perp g(q) >= 0; first order in energy but robust to the accumulation of the events; the error is O(sqrt h) in the velocities for nonlinear impacts and O(h) for the positions; used when the number of events per unit time is huge (granular media, Zeno).
Filippov systems and sliding modes: for x' = f_+ if h(x) > 0 and f_- if h(x) < 0 the crossing is sliding if both f_+ and f_- point toward the surface; the sliding vector field is the convex combination f_s = (1 - alpha) f_- + alpha f_+ with alpha = n.f_-/(n.(f_- - f_+)) that is tangent to the surface; the explicit method chatters around h = 0 with amplitude O(h); the switching-aware solver (Dieci-Lopez) detects the sliding and integrates f_s on the surface.
Discontinuity tracking for the right-hand side with time-dependent forcing: the step across a breakpoint t_b (a step input or a piecewise forcing) loses to order 1 error h**(p+1) times jump; provide breakpoints to the solver (tstops, d_discontinuities) so that steps end exactly at them and the FSAL and multistep history are reset; the multistep codes require restart at order 1 after a discontinuity.
Dense output for multistep and BDF: the Nordsieck array provides the interpolant of degree q with order q + 1 for free at output times (no extra function evaluations), and for Adams codes the interpolating polynomial through past values (divided differences); evaluation cost O(q) per output; after the variable order step the derivative continuity is C0 (not C1) which matters for the event root polishing.
Method of lines, fractional and special problem classes:
Method of lines (MOL) for PDEs as ODE: semidiscretize in space (finite differences, finite volume, spectral, discontinuous Galerkin) to obtain a stiff or nonstiff system of dimension N_x; the diffusion eigenvalues scale like -4 nu/h**2 so explicit stability needs dt < h**2/(2 nu), making implicit or exponential time integrators advantageous when N_x is large; hyperbolic problems with eigenvalues on the imaginary axis need RK with a stability region reaching the imaginary axis (SSP methods or RK4/DP5 with limit about 2.8 and 3.1 on the imaginary axis).
Strong stability preserving (SSP) Runge-Kutta (Shu-Osher): convex combinations of forward Euler steps preserve any norm bound valid for Euler under dt <= dt_FE; SSPRK(3,3) y1 = y + dt F(y), y2 = (3/4) y + (1/4)(y1 + dt F(y1)), y_(n+1) = (1/3) y + (2/3)(y2 + dt F(y2)) with SSP coefficient 1; the optimal 10-stage SSPRK(10,4) has SSP coefficient 6 (effective 0.6 per stage); the SSP coefficient of explicit methods of order greater than 4 does not exist (Ruuth-Spiteri) for linear multi-step methods of order 5 or higher with positive coefficients (barrier).
Order barriers for SSP: explicit SSP RK methods have order at most 4 (no order 5 with positive coefficients) and an explicit SSP multistep of order p > 4 does not exist; implicit SSP RK methods have order at most 6 and SSP coefficient at most 2 for implicit methods with order over 1 (the implicit midpoint rule has the optimal coefficient 2); this makes SSP methods inappropriate for high accuracy smooth problems.
Rosenbrock-type methods for index 1 PDE (MOL with boundary conditions as algebraic constraints): the boundary values as algebraic variables produce a DAE of index 1 or 2, the numerics suffer order reduction because the stage order is limited; use W-methods with stiffly accurate coefficients or treat the Dirichlet conditions by lifting the data (subtract an extension) so that the semidiscrete problem is an ODE with homogeneous conditions.
Fractional ODE of order alpha (Caputo): D**alpha y = f(t, y) with the Volterra form y(t) = sum_(k<m) y0_k t**k/k! + (1/Gamma(alpha)) integral_0^t (t - s)**(alpha-1) f(s, y(s)) ds; the solutions are nonsmooth at t = 0 (behaves like t**alpha), hence uniform-mesh product integration (Diethelm-Ford-Freed predictor-corrector) has order min(2, 1 + alpha) only for smooth data and order alpha otherwise; graded meshes t_j = T (j/N)**r with r = (p)/alpha restore the order; cost O(N**2) without fast convolution.
Fractional linear multistep and convolution quadrature (Lubich): approximate the Riemann-Liouville integral by weights from the power series of the generating function delta(zeta)**(-alpha) with delta the characteristic function of a BDF method of order p <= 6, preserving order p for sufficiently smooth data with the correction terms at the singular start; the Gruenwald-Letnikov first order form has weights w_k = (-1)**k binom(alpha, k) computed by the recurrence w_k = w_(k-1) (1 - (alpha + 1)/k).
Fast evaluation of memory terms (Jiang-Zhang-Zhang-Zhang, Li): approximate the kernel (t - s)**(-alpha-1) by a sum of exponentials with about 20 to 40 terms over [dt, T] with a relative error 1e-8 (the error uniform in the interval), converting the history sum into recursion with O(N log(T/dt)) cost and O(log) memory; failure when the interval spans too many scales and the number of exponentials grows like log(T/dt) log(1/eps).
Integro-differential and Volterra equations (Runge-Kutta collocation, Brunner): y(t) = g(t) + integral_0^t K(t, s, y(s)) ds solved by the collocation in the piecewise polynomial space with the Gauss points; the order is s at the grid points for the general collocation and the superconvergence 2 s at mesh points for the Gauss points holds only for the classical (non-Volterra) problems; the local superconvergence at the mesh points of order 2s, global s + 1, with the singularity at the origin reducing order for weakly singular kernels (Abel equations) unless the graded mesh is used.
Hybrid and impulsive systems: impulses at fixed times t_k with jumps y(t_k+) = y(t_k-) + J_k handled by integrating the continuous flow between impulses with the tstops at t_k; for state-triggered impulses use the event location and treat the jump by the post event restart (the condition on the order is the same as for discontinuities); the impulsive system of Lyapunov stability needs the dwell-time condition for the stability.
ODE with parameters and uncertainty (polynomial chaos, intrusive and nonintrusive): expand y(t, xi) = sum_k y_k(t) Psi_k(xi) with orthonormal polynomials of the random inputs, Galerkin projection leads to a coupled ODE system of size P = binom(d + p, p) for total degree p in d variables; spectral convergence for smooth dependence but the long-time integration of the stochastic Galerkin system suffers a secular growth of the polynomial degree needed (loss of accuracy in time for the oscillators: Wiener-Askey breakdown), remedied by the time dependent bases or the multi-element.
Physics-informed neural ODE solvers with error control: minimize the residual of the network u_theta(t) in the collocation points together with the initial condition (hard constraint u = y0 + t N_theta(t) enforces the data exactly); the empirical error is not controlled by the loss, but the a posteriori bound ||e|| <= integral exp(L (t - s)) ||residual(s)|| ds (Gronwall) gives a certificate; PINN typically attains only 1e-3 to 1e-5 relative error on nonstiff problems, far worse than the classical RK, so use only for parametric families, inverse problems or high dimension.
Neural operator and surrogate for a parametric ODE family: train the map from parameters and initial data to the trajectory on samples generated by an accurate solver; the generalization error is O(N_samples**(-1/2)) times the Rademacher complexity (data dependent) and no guarantee beyond the training distribution; the validity monitor compares the surrogate residual defect against the solver tolerance on a small random sample, falling back to the classical solver when the defect exceeds the tolerance.
Reference problem and selection checks (diagnostics catalog):
Stiff benchmark selection: the Robertson problem (y1' = -0.04 y1 + 1e4 y2 y3, y2' = 0.04 y1 - 1e4 y2 y3 - 3e7 y2**2, y3' = 3e7 y2**2) with the eigenvalue ratio about 1e11 at t of order 1e2 to 1e11; explicit DP5 needs more than 1e9 steps in 0 <= t <= 1e11 while BDF or Radau needs under 200 steps; an unmistakable test that a stiff solver is in place, with the conservation y1 + y2 + y3 = 1 as the linear invariant that all Runge-Kutta and linear multistep methods preserve to roundoff.
Linear invariants and quadratic invariants of ODE solvers: every Runge-Kutta and linear multistep method preserves linear invariants exactly; Runge-Kutta methods preserve quadratic invariants y^T C y iff they satisfy the algebraic stability relation b_i a_ij + b_j a_ji = b_i b_j (Cooper), which Gauss and Lobatto IIIA-IIIB pairs satisfy and explicit methods never do (so the explicit methods drift in the norm for the rotating flows, for the harmonic oscillator RK4 with h = 0.1 has |R(i h)| - 1 = -h**6/144 = -6.9e-9 per step, measured -6.94e-9).
Van der Pol mu = 1000 as the stiff oscillator test: relaxation oscillation with the period about 1.6 mu; the explicit solver requires step sizes limited to about 1e-3 by the stiffness with 1e6 steps, BDF solver takes about 600 steps at 1e-6; the Jacobian eigenvalues alternate between -1000-type and O(1) during the slow phase and reach a change of sign at the jump, requiring the Jacobian refresh.
Hairer-Wanner stiff detection by the dominant eigenvalue estimate: for the explicit Runge-Kutta with stages k_i, the stiffness indicator rho = ||k_s - k_(s-1)||/||g_s - g_(s-1)|| with g the stage arguments approximates the dominant Jacobian eigenvalue |lambda|; the stiffness is flagged if h rho > the boundary of the stability region (3.3 for DP5) for 10 consecutive steps (Shampine-Hiebert); the cost is zero as the stages are available.
Choosing the Newton tolerance and error control for the implicit stages: the nonlinear iteration is stopped when the estimated increment is below 0.01 to 0.1 of the integration tolerance (kappa tol with kappa about 0.1 for BDF, 0.03 for Radau), so that the nonlinear iteration error does not pollute the local error estimate; use the Jacobian from the last successful step while the convergence rate is below 0.8.
Selecting between Radau and BDF in practice: for tolerances below 1e-6 and smooth solutions or when the stiff problem has strong oscillatory modes (imaginary eigenvalues), Radau IIA order 5 (or 9) beats BDF (A(alpha) angle up to 73 degrees at order 3 and 52 at order 5 hence BDF is poor for oscillatory stiff); for loose tolerances (1e-3 to 1e-4) and large dimension BDF is cheaper per step since only a single real LU and no stage coupling.
Selecting an IMEX or exponential integrator in practice: use IMEX when the stiff linear part is cheap to invert (diffusion on a regular grid, FFT diagonalizable) and the nonlinear part is moderate, giving cost of one FFT pair per stage; use ETDRK4 when the stiff linear part is diagonal (spectral) and accurate resolution of the exponentially decaying modes needs no step restriction; use a fully implicit method only if the nonlinearity is itself stiff.
Kuramoto-Sivashinsky verification case: u_t = -u u_x - u_xx - u_xxxx on a periodic domain with N = 128 Fourier modes and L = 32 pi; with ETDRK4 (Kassam-Trefethen contour coefficient evaluation) the step h = 0.25 reproduces the chaotic attractor, while IFRK4 and explicit RK require h below 1e-3 to remain stable, a factor of 250 in the number of steps; the stiffness ratio is about 1e6 due to the k**4 term.
Brusselator and Oregonator as nonlinear stiff oscillation tests: the dimensionless Oregonator with eps = 4e-2 and 1e-4 shows relaxation oscillations with the stiffness increasing with decreasing eps, a standard workload for the Rosenbrock and Radau codes; the number of steps scales like eps**(-1/2) in the explicit stability limit and as O(1) for the L-stable codes.
Diagnosing nonstiff failure from chaotic or sensitive flows: the Lorenz or the three-body problem integrated to T = 100 Lyapunov times produce solutions that no tolerance can certify beyond the horizon ln(1/tol)/lambda_1; the diagnostic is the comparison of two precision levels (double against 100-digit Taylor integration) showing the divergence time; do not assert a trajectory beyond the horizon, only statistics (invariant measures, shadowing lemma guarantees a nearby true orbit).
Shadowing and statistical validity for chaos: the shadowing lemma implies that a numerical orbit with one-step error delta lies within epsilon of a true orbit for hyperbolic systems; the computed long-time averages of smooth observables converge (the invariant measure) though the individual trajectories do not; the least squares shadowing sensitivity (Wang) fails for the adjoint sensitivity (diverging like exp(lambda_1 T)) and gives well-defined derivatives of the long time averages.
Linear multistep error constants: for the order p method with the characteristic polynomials rho and sigma, the local error is C_(p+1) h**(p+1) y**(p+1) with C_(p+1) = (1/(p+1)!) (sum_j alpha_j j**(p+1) - (p+1) sum_j beta_j j**p); Adams-Moulton orders 1 to 5 have constants -1/2, -1/12, -1/24, -19/720, -3/160; Adams-Bashforth orders 1 to 5 have 1/2, 5/12, 3/8, 251/720, 95/288; the table is used to compare the methods.
Stage order, stiff accuracy and L-stability: the stage order q (the largest q with sum_j a_ij c_j**(k-1) = c_i**k/k for all i and k <= q) determines the order reduction on stiff problems to q + 1 in the limit h*lambda to -infinity (for the problems with a stiff component forced by the time dependent boundary data); stiffly accurate means that the last row of A equals b, so y_(n+1) = Y_s and R(infinity) = 0 (L-stability); the Radau IIA has q = s, DIRK has q = 1, ESDIRK q = 2.
Order of accuracy and stability function check: an s-stage method has the stability function R(z) = 1 + z b^T (I - zA)**(-1) 1 and R(z) = e**z + O(z**(p+1)) exactly for order p; checked for the Radau IIA 2-stage, R(z) = (1 + z/3)/(1 - 2z/3 + z**2/6), whose series agrees with e**z through z**3 with R(z) - e**z = -z**4/72 + O(z**5) (measured ratio -0.0148 at z = 0.05 tending to -1/72 = -0.0139); the L-stability is the limit R(infinity) = 0.
Scaling and units to control stiffness artifacts: nondimensionalize variables so that components are O(1) before choosing atol and norms, and scale algebraic or conserved variables to avoid the mixed-scale norms (the iteration then declares convergence early for the small components); in chemical kinetics with concentrations spanning 1e-20 to 1, use log-variable or a component-wise atol of 1e-3 times the smallest relevant magnitude to avoid positivity violation.
Positivity and bound-preserving integration: positivity for y' = P(y) - D(y) y (production-destruction systems) is preserved by Patankar-type schemes (modified Patankar-Runge-Kutta, Burchard-Deleersnijder-Meister) of order 2 or 3 which are unconditionally positive and conservative by weighting the destruction terms with y_(n+1)/y_n, costing a linear solve per stage; classical RK of order above 1 cannot be unconditionally positive (Bolley-Crouzeix barrier).
Additional high-performance variants and implementation details:
Local error estimator for Radau IIA with the embedded formula: the raw difference is replaced by the filtered form err = (I - h gamma0 J)**(-1) (gamma0 h f(t_n, y_n) + e1 Z1 + e2 Z2 + e3 Z3) with the stage increments Z_i and constants e_i = (-13 - 7 sqrt 6, -13 + 7 sqrt 6, -1)/3 and gamma0 = 1/gamma (Hairer-Wanner), which removes the stiff components from the raw difference and makes the estimator reliable for stiff problems; cost one extra solve with the already available LU.
Simplified Newton iteration for Radau starting values: extrapolate the stage values from the previous step's collocation polynomial (Z_i^(0) = q(t_n + c_i h) - y_n), which reduces the Newton iterations from about 4 to 2 per step for smooth solutions; with the default Newton tolerance 0.03 times the integration tolerance and the Jacobian reuse threshold on theta < 0.001 hold the Jacobian, and the iteration matrix is refactored after a change in h greater than 20 percent.
Order selection in variable-order BDF (Brayton-Gustavson-Hachtel, Shampine): estimate the local error for the orders q - 1, q, q + 1 from the backward differences nabla**(q+1) y, and choose the order that maximizes the predicted step size h_q = h (tol/err_q)**(1/(q+1)); order change allowed only after q + 1 steps with the constant step (to let the differences settle); increases are blocked if the last step was rejected; the combined policy keeps the efficiency for the problems with varying smoothness.
Fixed leading coefficient BDF (Jackson-Sacks-Davis, DASSL): the corrector coefficients are kept constant (alpha_s = -1/(sum 1/j)) while the history is interpolated to the new step size on every change; this permits Jacobian reuse with only mild degradation of the stability (zero-stability margin is lost for ratio above 2) and avoids the variable-coefficient cost O(q**2) per step; DASSL implements it for DAE of index at most 1.
Error control for index 2 and 3 DAEs: exclude the algebraic components from the error test or scale the error in the algebraic variables by h**(index - 1) factors; otherwise the error estimate of order O(h**(-(index-1))) in the constraint forces step size to collapse; the DASSL option to exclude algebraic variables is documented for the index 2 and index 3 problems; check the rejection ratio as the diagnostic of mis-scaling.
Matrix-free Jacobian-vector products by complex step or forward mode AD: J v computed to machine precision as Im(f(y + i eps v))/eps with eps = 1e-20 (complex step, requires analytic f with the complex arithmetic) or by the forward mode with directional derivative in one extra f cost; removes the finite difference truncation error O(sigma) and the cancellation error O(eps/sigma) of the (f(y + sigma v) - f(y))/sigma formula, whose optimum error is about sqrt(eps) = 1.5e-8.
Sparse Jacobian by graph coloring (Curtis-Powell-Reid, Coleman-More): columns of J that are structurally orthogonal share a color; the Jacobian evaluates in n_colors directional derivatives instead of n; for the banded J of bandwidth b: n_colors = 2b + 1; for 2D 5-point stencils n_colors is 5 independent of n; the symmetric structure uses the star coloring and the substitution or direct recovery with potentially fewer colors; implemented as a pre-processing step (SparseDiffTools, ColPack).
Jacobian-free exponential propagation versus implicit Newton cost comparison: the implicit step with Newton-GMRES costs N_newton times N_gmres (about 2 to 10 times about 10 to 100) operator applications, while the Krylov exponential step costs m (20 to 60) applications and no nonlinear iteration; the exponential integrator wins when the stiff part is nearly linear and the spectrum is nearly real negative or imaginary; it loses when nonlinear stiffness (chemistry) dominates.
Adaptive Krylov dimension and restarted phi-function evaluation: choose m from the a posteriori error estimate err_m = beta h_(m+1,m) |e_m^T phi_1(h H_m) e_1| and enlarge m by 1.5 until err_m below 0.1 tol, or restart by time substepping (Niesen-Wright adaptive scheme uses the correction on the substep tau = h/2 when the dimension exceeds m_max); the happy breakdown h_(m+1,m) = 0 signals the exact result (invariant subspace); implemented in EXPOKIT and phipm.
Exponential multistep and ETD Adams-Bashforth: ETD-AB(k) integrates the exact linear flow and the polynomial extrapolation of N(u) by the last k values: u_(n+1) = e**(hL) u_n + h sum_j beta_j(hL) N_(n-j) with beta_j combinations of phi_1 to phi_k; one N evaluation per step (cost advantage over ETDRK4 with 4 per step) but a smaller stability region than ETDRK4 (the order 4 has a small stability disk for the reaction terms), and the multistep start requires the self-starting RK.
Stiff order conditions for exponential integrators (Hochbruck-Ostermann): the classical order conditions are insufficient; the stiff order conditions on the stage order (the stage of order 1 limits convergence unless the quantities of the ODE are smooth), e.g., ETDRK4 of Cox-Matthews has the stiff order only 3 for the parabolic problem while the Krogstad scheme (ETDRK4-B) and Hochbruck-Ostermann EXPRK5s8 reach stiff order 4 and 5 (the last with the 8 stages); the order reduction is seen in the semilinear heat equation with nonhomogeneous boundary data.
Runge-Kutta order conditions via B-series and Butcher trees: the B-series Phi(y0) = y0 + sum_t (h**|t|/sigma(t)) a(t) F(t)(y0) expands the numerical flow; the method has order p iff the elementary weights Phi(t) = 1/gamma(t) for all trees t with |t| <= p; the number of the trees (1, 1, 2, 4, 9, 20, 48, 115, 286, 719) for each order 1 to 10 counts the nonplanar trees while the order conditions total over RK is the cumulative sum (1, 2, 4, 8, 17, 37, 85, 200, 486, 1205); the B-series framework analyzes also the symplecticity, the energy preservation, and the composition methods (Hairer-Lubich-Wanner).
Energy-preserving B-series methods (Quispel, Celledoni et al.): a method preserves the energy for all Hamiltonian systems if it is a B-series with the specific structure; the average vector field method is the unique B-series energy preserving (the AVF), no RK method can preserve the energy of all polynomial Hamiltonians exactly (Celledoni-McLachlan-McLaren-Owren-Quispel-Wright), though the Hamiltonian boundary value methods (HBVM) of the degree s achieve the arbitrary high order with the energy error O(h**(2k)) with k Gauss nodes in the integral.
Hamiltonian boundary value methods (HBVM(k,s), Brugnano-Iavernaro-Trigiante): a class of energy-conserving high order methods based on the continuous stage Runge-Kutta: the polynomial of degree s approximating the vector field is integrated with the quadrature of k nodes, k >= s; for the polynomial Hamiltonian of degree nu and k >= nu s / 2 the energy is conserved exactly; the order is 2s; the Newton system dimension is s times the problem dimension, while the cost of the quadrature is carried by the function evaluations at k nodes.
Multirate and subcycling with energy conserving splitting: for H = H_fast + H_slow with the slow forces integrated with the large step (Verlet-I/r-RESPA: velocity kicks with the slow forces at the outer step, inner time step h/m for the fast): reversible and symplectic with the resonance instability when m h omega_fast approaches multiples of pi (Mollified impulse (MOLLY, Izaguirre-Reich-Skeel) and the Garcia-Archilla-Sanz-Serna-Skeel average the slow force to fix; about 2 to 4 times speedup in the molecular dynamics.
Sundman and regularization transformations for singular flows: near collisions in the Kepler problem the Levi-Civita transformation in the plane (z -> w**2, ds = dt/r) transforms the equation of the motion to the harmonic oscillator and the Kustaanheimo-Stiefel transformation in 3D (4D oscillator); a fixed step in the fictitious time s resolves the close encounters, and combined with the time-transformed symmetric method reduces the energy error by orders of magnitude for the eccentricity e > 0.9; the failure of the plain adaptive RK is the spiralling error when r approaches 0.
Spectral and pseudospectral time evolution for the linear constant coefficient ODE: for y' = A y with A diagonalizable by the unitary transform U, the exact solution y(t) = U exp(t Lambda) U* y0 is applicable at arbitrary time without stepping (cost 2 transforms); the Fourier spectral discretization of periodic PDEs gives a diagonal A; the error is that of the spatial discretization alone and the aliasing control uses the 3/2 rule or the 2/3 dealiasing for the quadratic nonlinearity.
Collocation polynomial approach with the continuous output: the s-stage collocation method defines a polynomial u of degree s with u(t_n) = y_n and u'(t_n + c_i h) = f(t_n + c_i h, u(t_n + c_i h)); the continuous output has the order s (collocation order) and the uniform error order s + 1 only for the Gauss and Radau nodes with the defect-free; for the quadrature nodes of order p the stage order equals s and the global order p; one verifies the collocation condition by evaluating the defect at the nodes (zero at the collocation points to roundoff).
Piecewise Chebyshev (Clenshaw-Curtis in time) and Chebyshev-Picard path approximation: the solution on the interval of length H is represented by the Chebyshev series with N + 1 coefficients computed by the iteration of the integration operator; the number of Picard iterations needed is about the Lipschitz number L H times the factor; the stepping with the interval length chosen H L about 1 to 2 with N about 20 gives 1e-13 accuracy for smooth problems; the method is parallel over the N nodes; implemented in Chebfun's ode113-like solvers (chebfun.ode) and in the astrodynamics (MCPI).
Sparse Tau and operator-based time stepping: the ultraspherical spectral method applied to the time variable gives the space-time global approach where the discretization is a banded Kronecker system, solved by the generalized Sylvester equation (Townsend-Olver) with cost O(N**2 M) vs the stepping; the global in time spectral method is stable for the long intervals when the problem is linear and the cost is moderate (the dense Sylvester solves in 2D).
Rigorous enclosure of the dissipative ODE by the logarithmic norm and the differential inequalities: mu(J) < 0 on a convex region implies contraction with rate |mu|, giving the error bound e(t) <= e0 exp(mu t) + (delta/|mu|)(1 - exp(mu t)) for the defect delta; the one-sided Lipschitz constant is the right tool for the stiff problems since the Lipschitz constant L can be 1e6 while the mu is negative: the Gronwall estimate with L overestimates the global error by exp(L T), the logarithmic norm estimate does not.
Dahlquist test equation extended and nonlinear stability (B-stability, algebraic stability): the B-stability: the contractivity of the numerical solutions for the problems with the one-sided Lipschitz constant nu <= 0 (< f(y) - f(z), y - z > <= 0) is guaranteed by the algebraic stability (b_i >= 0 and M = (b_i a_ij + b_j a_ji - b_i b_j) positive semidefinite); the Gauss, Radau IIA, Lobatto IIIC methods are algebraically stable; the A-stable methods like the SDIRK with the nonnegative weights and the Rosenbrock ones are not necessarily B-stable, hence the failure for the nonlinear stiff problems.
Nonlinear convergence for the stiff systems (B-convergence, Frank-Schneid-Ueberhuber): the error bound C h**q uniform in the stiffness for the problems with the one-sided Lipschitz constant, with the B-convergence order q usually equals the stage order or the stage order plus 1 (Radau IIA: s on the nonlinear B-convergence, for the linear case 2s - 1); thus the observed order reduction on the nonlinear stiff problems as the one-sided Lipschitz nu is a model (the Kaps problem tests the order reduction for the nonstiff and the stiff limit).
Kaps problem for the order reduction: y1' = -(eps**(-1) + 2) y1 + eps**(-1) y2**2, y2' = y1 - y2 - y2**2 with y(0) = (1, 1) and exact solution y1 = exp(-2t), y2 = exp(-t); for eps = 1e-6 the BDF methods retain the order while the Radau IIA 3-stage has the observed order 3 (stage order) or 4 instead of 5 and the Rosenbrock methods reduce to the order 2 to 3; the exact solution allows the direct error computation, a standard check for the methods.
Initial value for the second order ODE reduction: the system y'' = f(t, y, y') rewritten as the first order of twice the dimension is safe for the RK; for the conservative f(t, y) the RKN methods and the Verlet use half the memory and the evaluations; for the highly oscillatory f the preferable exponential Gautschi-type; for the singular perturbation (eps y'' = f(t, y, y')) rewrite as the Lienard variables to the first order system with the stiff relaxation.
Linear stability check by direct root finding of the discrete characteristic polynomial: for the multistep method the stability polynomial rho(xi) - z sigma(xi) = 0 with the parasitic roots must be tracked: all the roots must lie inside or on the unit circle for z in the target region with the simple roots on the circle; the boundary locus method z(theta) = rho(e**(i theta))/sigma(e**(i theta)) draws the stability region boundary for theta in [0, 2 pi] (BDF2: z(theta) = 3/2 - 2 e**(-i theta) + (1/2) e**(-2 i theta), whose real part is nonnegative on the whole circle hence A-stable); verified by evaluating the real part on a grid.
Fixed-point and contraction diagnostics for implicit stages: the simple iteration Z^(k+1) = h (A kron I) F(Z^(k)) converges iff h L ||A|| < 1, so for the stiff problems with L h >> 1 the fixed-point loop diverges and the Newton method is mandatory; the diagnostic ratio theta_k = ||dZ_k||/||dZ_(k-1)|| above 0.9 for two iterations means abort and reduce h.
Verlet energy error constant check on the harmonic oscillator: with q'' = -q and step h the Stormer-Verlet scheme conserves the modified energy H~ = (p**2 + q**2 (1 - h**2/4))/2 exactly, so the energy error is bounded by about h**2/8 times q**2 and oscillates without drift (checked algebraically: the one-step map has determinant 1 and trace 2 - h**2); the phase error per unit time is h**2/24 to leading order.
Order of the Magnus method versus the Gauss collocation for linear time-dependent systems: the Magnus integrator of order 4 requires 2 evaluations of A(t) and 1 commutator per step plus one matrix exponential; the Gauss collocation of the same order needs the solution of a 2n x 2n linear system per step; for the unitary evolution only the Magnus keeps the exact unitarity (to the accuracy of the exponential), the Gauss keeps it too for the algebraically stable linear problems.
Event-free alternative for threshold crossing, the smoothed switch: replace a step function by tanh((g)/delta) with delta of order of the target accuracy times the local scale; the stiffness grows as 1/delta and the order is lost for delta of the order h; a regularization is acceptable only when the exact switching is not required, otherwise event location with the restart is the correct fallback.
Choosing h for the explicit Euler baseline versus the advanced method: the baseline error C h on y' = -y + sin t needs h = 1e-8 for the 1e-8 accuracy (1e8 steps) while DP5 achieves the same with about 100 steps at tol 1e-8 (7 stages, about 700 function evaluations) and a Taylor method of order 20 with about 10 steps; this comparison fixes the cost-order law log(cost) ~ log(1/tol)/p.
Implicit versus explicit on a stiff test, measured: for y' = -1000 (y - cos t), y(0) = 1, h = 0.05, 20 steps, explicit Euler gives -1.5e29 at t = 1 (amplification factor |1 - 50| = 49 per step), while implicit Euler gives 0.5411 versus the exact cos(1) = 0.5403 within the first order error 8e-4; implicit Euler is unconditionally stable and L-stable, which is the reason it tracks the slow manifold.
