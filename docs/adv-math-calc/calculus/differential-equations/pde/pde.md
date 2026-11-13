Scope: Exhaustive catalog of partial differential equations (PDEs) and their general, complete, fundamental, weak, similarity, and soliton solutions: 1st-order linear/quasilinear/nonlinear (characteristics, Burgers, Eikonal, Hamilton-Jacobi), 2nd-order classification (elliptic, parabolic, hyperbolic, mixed), Laplace/Poisson/Helmholtz/biharmonic, heat/diffusion/Fokker-Planck/Black-Scholes, wave/Klein-Gordon/telegraph, weak/Sobolev/Lax-Milgram, Cole-Hopf, solitons/IST (KdV, sine-Gordon, NLS), fluid/conservation laws (Navier-Stokes, Euler, Rankine-Hugoniot), porous medium, minimal surface, Monge-Ampere, and geometric flows.

General vs Complete vs Particular vs Weak Solution: PDE general solution involves arbitrary functions; complete integral has n constants (envelope gives singular); BCs/ICs fix particular; weak solution satisfies integral test-function identity
2nd-Order Semilinear Classification: A*u_xx + B*u_xy + C*u_yy + ... = 0 => B**2 - 4*A*C < 0 (Elliptic), = 0 (Parabolic), > 0 (Hyperbolic)
Method of Characteristics (1st-Order Quasilinear): a(x,y,u)*u_x + b(x,y,u)*u_y = c(x,y,u) <=> dx/a = dy/b = du/c
Separation of Variables (Eigenfunction Expansion): u(x,t) = sum_n c_n * X_n(x) * T_n(t) via Sturm-Liouville completeness on bounded domains
Integral Transform PDE Reduction: Fourier transform on R**n converts d_x -> i*k; Laplace transform on t >= 0 converts d_t -> s*U - u_0
Green's Function & Fundamental Solution: L_x G(x, y) = delta(x - y) => particular solution u(x) = int G(x, y)*f(y) dy
Duhamel's Principle (Inhomogeneous Evolution): u_t = L u + f(x, t), u(0)=0 => u(t) = int_(0..t) S(t - s)*f(., s) ds (propagator S)
Maximum Principle (Elliptic & Parabolic): harmonic/heat solutions attain extrema on boundary (elliptic) or parabolic boundary => uniqueness
Rankine-Hugoniot & Lax Entropy Condition: shock speed s = [f(u)] / [u]; physical admissibility requires f'(u_L) > s > f'(u_R)
Self-Similar (Similarity) Reduction: scaling symmetry gives u(x,t) = t**(-alpha) * F(x / t**beta), reducing PDE to ODE for F


PDE Table:

| PDE type / equation | general, fundamental & special solutions |
|---|---|
| **First-Order Linear, Quasilinear & Nonlinear PDEs** | |
| Linear transport u_t + c*u_x = 0 | general: u(x, t) = f(x - c*t); IVP u(x,0) = g(x) => g(x - c*t) |
| Damped / forced transport u_t + c*u_x + a*u = S(x, t) | u(x, t) = g(x - c*t)*e**(-a*t) + int_(0..t) e**(-a*(t-s))*S(x - c*(t-s), s) ds |
| Inviscid Burgers u_t + u*u_x = 0 | implicit u = g(x - u*t); shock time t_* = -1/min g'(x); rarefaction fan u = x/t (u_L < u_R) |
| Eikonal equation abs(nabla u)**2 = n(x)**2 | ray characteristics dx/ds = nabla u, dp/ds = n*nabla n; viscosity solution for caustics |
| Hamilton-Jacobi u_t + H(nabla u) = 0 (convex H) | Hopf-Lax formula: u(x, t) = inf_y (g(y) + t * L((x - y)/t)), L = Legendre transform of H |
| Clairaut 1st-order PDE u = x*u_x + y*u_y + f(u_x, u_y) | complete integral: u = a*x + b*y + f(a, b); singular envelope by eliminating (a, b) |
| **Elliptic PDEs (Laplace, Poisson, Helmholtz, Biharmonic)** | |
| 2D Laplace u_xx + u_yy = 0 | general: Re f(z) for holomorphic f; fundamental: -(1/(2*pi))*ln(r); disk Poisson kernel |
| 3D / nD Laplace Delta u = 0 | 3D fundamental: 1/(4*pi*r); n>=3: 1/((n-2)*area(S**(n-1))*r**(n-2)); spherical harmonics r**l * Y_l^m |
| Poisson Delta u = f on R**n | u(x) = -int G(x, y)*f(y) dy (Newtonian potential + boundary layer potentials) |
| Helmholtz Delta u + k**2 * u = 0 | 2D outgoing fundamental: -(i/4)*H_0^(1)(k*r); 3D: e**(i*k*r)/(4*pi*r) (Sommerfeld radiation) |
| Screened Poisson (Modified Helmholtz) Delta u - m**2 * u = 0 | 2D fundamental: K_0(m*r)/(2*pi); 3D Yukawa: e**(-m*r)/(4*pi*r) |
| Biharmonic Delta**2 u = f | 2D fundamental: (1/(8*pi))*r**2*ln(r); Airy stress function & Kirchhoff plate solutions |
| **Parabolic PDEs (Heat, Diffusion, Fokker-Planck, Black-Scholes)** | |
| 1D Heat u_t = alpha * u_xx (x in R) | fundamental: (4*pi*alpha*t)**(-1/2)*e**(-x**2/(4*alpha*t)); step IC => (1/2)*erfc(-x/sqrt(4*alpha*t)) |
| nD Heat u_t = alpha * Delta u | u(x,t) = (4*pi*alpha*t)**(-n/2) * int e**(-abs(x-y)**2/(4*alpha*t)) * g(y) dy |
| Bounded rod Heat on [0, L] (Dirichlet u=0) | Fourier series: sum_(n=1..inf) b_n * sin(n*pi*x/L) * e**(-alpha*(n*pi/L)**2*t) |
| Advection-diffusion u_t + v . nabla u = alpha * Delta u | moving Gaussian fundamental: (4*pi*alpha*t)**(-n/2) * e**(-abs(x - v*t)**2 / (4*alpha*t)) |
| Fisher-KPP reaction-diffusion u_t = D*u_xx + r*u*(1 - u) | traveling wavefronts u(x - c*t) connecting u=1 to u=0 for all speeds c >= 2*sqrt(r*D) |
| Black-Scholes V_t + (1/2)*sigma**2*S**2*V_SS + r*S*V_S - r*V = 0 | log-transform reduces to heat equation => closed-form European call/put (N(d_1), N(d_2)) |
| Fokker-Planck p_t = -nabla . (mu*p) + (1/2)*sum d_ij(D_ij*p) | for mu = -nabla V, D = 2*T*I: stationary Gibbs-Boltzmann special solution p_* ~ e**(-V(x)/T) |
| **Hyperbolic PDEs (Wave, Klein-Gordon, Telegraph, Mixed)** | |
| 1D Wave u_tt = c**2 * u_xx | general d'Alembert: F(x - c*t) + G(x + c*t); IVP: (1/2)*(g(x-ct)+g(x+ct)) + (1/(2c))*int_(x-ct..x+ct) h(s) ds |
| 2D Wave u_tt = c**2 * Delta u | Poisson's method of descent (integral over disk r <= ct; persistent wake, no sharp Huygens) |
| 3D Wave u_tt = c**2 * Delta u | Kirchhoff spherical means: (1/(4*pi*c**2*t)) * iint_(abs(y-x)=ct) h(y) dS + d_t(...) (sharp Huygens) |
| Klein-Gordon u_tt - c**2 * Delta u + m**2 * u = 0 | dispersive plane wave e**(i*(k.x - w*t)) with w**2 = c**2*abs(k)**2 + m**2 |
| Telegrapher's u_tt + (a+b)*u_t + a*b*u = c**2 * u_xx | damped finite-speed wave; modified Bessel I_0, I_1 Riemann function |
| Tricomi (mixed type) u_yy + y*u_xx = 0 | elliptic for y > 0, parabolic at y = 0, hyperbolic for y < 0 (transonic flow) |

==================== NONLINEAR, INTEGRABLE SOLITONS, FLUID, QUANTUM, VARIATIONAL, AND GEOMETRIC PDES ====================

Advanced PDE Theorems:

Weak Formulation & Lax-Milgram Theorem: B[u, v] = L(v) for all v in H_0**1; bounded & coercive B => unique weak solution u in H_0**1
Cole-Hopf Transformation: u = -2*nu * (phi_x / phi) converts viscous Burgers u_t + u*u_x = nu*u_xx into linear heat phi_t = nu*phi_xx
Inverse Scattering Transform (IST) & Lax Pair: PDE written as L_t = [B, L] is integrable; scattering data evolves linearly to yield N-solitons
Backlund & Darboux Transformations: first-order differential relation between two PDE solutions generates multi-solitons from seed solution
Noether's Theorem for PDEs: continuous symmetry of action int L(x, u, du) dx yields conserved current d_mu J^mu = 0
Crandall-Lions Viscosity Solutions: weak framework for fully nonlinear 1st/2nd-order PDEs via smooth test-function comparison
Leray-Hopf Weak Solutions (Navier-Stokes): global-in-time weak solutions satisfying energy inequality (1/2)*norm(u)**2 + nu*int norm(nabla u)**2 <= E_0

Advanced PDE Table:

| nonlinear / geometric PDE | general, special & soliton solutions |
|---|---|
| Viscous Burgers u_t + u*u_x = nu*u_xx | Cole-Hopf exact integral; traveling tanh shock profile (u_L+u_R)/2 - ((u_L-u_R)/2)*tanh((u_L-u_R)*(x-ct)/(4*nu)) |
| Korteweg-de Vries (KdV) u_t + 6*u*u_x + u_xxx = 0 | 1-soliton: (c/2)*sech**2((sqrt(c)/2)*(x - c*t - x_0)); cnoidal waves & N-soliton Hirota tau-function |
| Sine-Gordon u_tt - u_xx + sin(u) = 0 | kink/antikink: 4*atan(exp(+- (x - v*t)/sqrt(1 - v**2))); oscillating breather solution |
| Nonlinear Schrodinger (NLS) i*psi_t + psi_xx + 2*k*abs(psi)**2*psi = 0 | focusing (k>0): bright sech soliton; defocusing (k<0): dark tanh soliton |
| Time-Dependent Schrodinger i*hbar*psi_t = H*psi | unitary propagator e**(-i*H*t/hbar); stationary eigenstates psi_n(x)*e**(-i*E_n*t/hbar) |
| Incompressible Navier-Stokes u_t + (u.nabla)u = -nabla p/rho + nu*Delta u | exact special solutions: Poiseuille parabolic pipe, Couette shear, Taylor-Green decaying vortex, Lamb-Oseen |
| Compressible Euler conservation laws U_t + F(U)_x = 0 | Riemann problem self-similar waves: shocks, contact discontinuities, and rarefaction fans |
| Porous medium equation u_t = Delta(u**m) (m > 1) | Barenblatt-Pattle compactly supported self-similar solution (finite propagation speed) |
| Minimal surface div(nabla u / sqrt(1 + abs(nabla u)**2)) = 0 | exact special surfaces: plane, catenoid, helicoid, Scherk doubly periodic surface |
| Monge-Ampere det(D**2 u) = f(x) | convex Alexandrov/viscosity solution; quadratic radial & Brenier optimal-transport map |
| Allen-Cahn & Cahn-Hilliard phase-field PDEs | tanh diffuse interface profile; Ostwald ripening & spinodal decomposition |
| Ricci Flow d_t g = -2 * Ric(g) | shrinking round sphere g(t) = (1 - 2*(n-1)*t)*g_0; Bryant & Hamilton cigar solitons |

==================== CLASSIFICATION, WELL-POSEDNESS, CHARACTERISTICS AND BOUNDARY CONDITIONS ====================

Classification Rules:

PDE Order and Linearity: order = highest derivative; linear if unknown and its derivatives appear linearly; semilinear (nonlinear only in lower order), quasilinear (linear in highest derivatives), fully nonlinear otherwise
Homogeneous vs Inhomogeneous: L u = 0 vs L u = f; solutions of L u = 0 form a vector space (linear L)
Principal Symbol: for L = sum_(abs(alpha) = m) a_alpha(x) D**alpha + lower, the principal symbol is sigma(x, xi) = sum a_alpha(x) (i*xi)**alpha
Characteristic Surface: surface phi = 0 is characteristic iff sigma(x, grad phi) = 0 (principal symbol vanishes on the conormal)
Second-Order Discriminant: A*u_xx + B*u_xy + C*u_yy + l.o.t. = 0 is elliptic if B**2 - 4*A*C < 0, parabolic if = 0, hyperbolic if > 0
Elliptic nD Classification: sum a_ij u_(x_i x_j) + l.o.t.: elliptic iff matrix (a_ij) definite; hyperbolic iff one eigenvalue sign differs from the rest (n - 1 same sign); parabolic iff some eigenvalue is zero
Ultrahyperbolic: more than one positive and more than one negative eigenvalue of (a_ij); ill-posed for Cauchy data
Strict Hyperbolicity (Systems): u_t + sum A_j(x, t) u_(x_j) = 0 hyperbolic iff sum xi_j A_j has real eigenvalues for all real xi; strictly if distinct; symmetric A_j gives symmetric hyperbolic
Characteristic Equations (2nd order 2D): A*dy**2 - B*dx*dy + C*dx**2 = 0 gives dy/dx = (B +- sqrt(B**2 - 4*A*C))/(2*A)
Canonical Form Hyperbolic: xi = phi_1, eta = phi_2 (characteristic coordinates) gives u_(xi eta) + l.o.t. = 0; or u_(ss) - u_(tt) + l.o.t. = 0
Canonical Form Parabolic: one family of characteristics: u_(eta eta) + l.o.t. = 0
Canonical Form Elliptic: xi = Re phi, eta = Im phi for complex characteristic phi gives u_(xi xi) + u_(eta eta) + l.o.t. = 0
Constant-Coefficient Reduction: u = e**(a*x + b*y)*v eliminates first-order terms in canonical forms
Hadamard Well-Posedness: existence, uniqueness, and continuous dependence on data in a specified norm; ill-posed otherwise
Hadamard Ill-Posedness Example: Laplace u_xx + u_yy = 0, u(x,0) = 0, u_y(x,0) = sin(n*x)/n has u = sinh(n*y)*sin(n*x)/n**2, data -> 0 but solution blows up as n -> inf
Cauchy Problem: PDE with data u, normal derivatives on a noncharacteristic hypersurface; solvable (locally, analytic data) by Cauchy-Kovalevskaya
Cauchy-Kovalevskaya Theorem: analytic coefficients, analytic data on a noncharacteristic analytic hypersurface => unique local analytic solution
Holmgren Uniqueness Theorem: linear PDE with analytic coefficients: Cauchy problem has at most one solution (even in distributions) for noncharacteristic data
Lewy Example: the equation u_x + i*u_y - 2*i*(x + i*y)*u_t = f(t) has no local solution for f not analytic: smooth coefficients, no solvability
Cauchy Problem Types: Elliptic: boundary value (Dirichlet/Neumann) problems well-posed; Parabolic: initial-boundary value problem (forward time); Hyperbolic: initial value (Cauchy) problem with finite speed
Dirichlet Condition: u = g on boundary
Neumann Condition: du/dn = g on boundary (compatibility int_Omega f = int_(boundary) g for Poisson)
Robin Condition: alpha*u + beta*du/dn = g on boundary
Periodic Condition: u(x + L) = u(x), u_x(x + L) = u_x(x)
Mixed Condition: Dirichlet on part of boundary, Neumann on remainder
Transmission / Interface Condition: continuity of u and of k*du/dn across an interface
Initial-Boundary Value Compatibility: data at corners must match at t = 0 for smoothness of solution
Dirichlet-to-Neumann Map: Lambda g = du/dn|_(boundary) where Delta u = 0, u = g; pseudodifferential operator of order 1
Green's First Identity: int_Omega (v*Delta u + grad v . grad u) dx = int_(boundary) v*du/dn dS
Green's Second Identity: int_Omega (v*Delta u - u*Delta v) dx = int_(boundary) (v*du/dn - u*dv/dn) dS
Divergence Theorem: int_Omega div F dx = int_(boundary) F . n dS
Mean Value Property: u harmonic => u(x) = average of u over any sphere (and ball) centered at x contained in the domain
Converse Mean Value: continuous u with the mean value property on all spheres is harmonic
Weyl's Lemma: a distribution (or L**1_loc function) with Delta u = 0 in the weak sense is a smooth harmonic function
Quasilinear Characteristics: a*u_x + b*u_y = c with a, b, c depending on (x, y, u): characteristic ODEs dx/dt = a, dy/dt = b, du/dt = c
Fully Nonlinear First Order (Charpit): F(x, y, u, p, q) = 0: dx/dt = F_p, dy/dt = F_q, du/dt = p*F_p + q*F_q, dp/dt = -(F_x + p*F_u), dq/dt = -(F_y + q*F_u)
Complete Integral: two-parameter family u = phi(x, y, a, b) of solutions of first-order PDE; general integral by envelope of a one-parameter subfamily; singular integral by full envelope
Lagrange-Charpit Compatibility: auxiliary equation G(x,y,u,p,q) = c compatible with F = 0 iff [F, G] = 0
Cauchy Data for First Order: data on a noncharacteristic curve: a*dy/ds - b*dx/ds != 0 gives local solution by characteristics
Method of Characteristics for Systems: strictly hyperbolic 2x2 system U_t + A(U) U_x = 0 has Riemann invariants constant along characteristics dx/dt = lambda_i
Riemann Invariants: scalar functions r_i(U) with grad r_i . A = lambda_i grad r_i: conserved along i-th characteristic
Domain of Dependence (Hyperbolic): value u(x, t) depends only on data in the backward characteristic cone (wave: ball of radius c*t)
Range of Influence: data at point x_0 affects only the forward cone abs(x - x_0) <= c*t
Duality: Distribution Solutions: u in D'(Omega) solves L u = f iff <u, L*phi> = <f, phi> for all test functions phi
Hypoelliptic Operator: L u in C**inf => u in C**inf; elliptic and heat operators are hypoelliptic (Hormander condition), wave operator is not
Hormander Sum-of-Squares Theorem: X_0 + sum X_j**2 hypoelliptic if the X_j and iterated commutators span the tangent space
Fundamental Solution Definition: L E = delta; then u = E * f solves L u = f (compact support f)
Malgrange-Ehrenpreis Theorem: every nonzero constant-coefficient linear PDE operator has a fundamental solution in D'
Lewy-Mizohata: operators with non-analytic first-order terms may fail local solvability
Superposition Principle: linear homogeneous PDE with homogeneous BC: sum c_n u_n and integral c(k) u_k dk are solutions
Dimensional Analysis (Buckingham pi) for PDE: nondimensionalization reduces parameters; Reynolds, Peclet, Mach, Froude numbers as coefficients
Scaling Invariance: u_t = u_xx invariant under (x, t) -> (a*x, a**2*t); wave equation under (x, t) -> (a*x, a*t); similarity variable x/sqrt(t) or x/t

Classification Table:

| PDE | type and canonical data |
|---|---|
| **Type by Discriminant** | |
| u_xx + u_yy = 0 (Laplace) | elliptic, B**2 - 4*A*C = -4 < 0 |
| u_xx + u_yy = f (Poisson) | elliptic |
| u_xx + u_yy + k**2*u = 0 (Helmholtz) | elliptic; with k**2 > 0 not coercive (resonances) |
| u_t = u_xx (heat) | parabolic, B**2 - 4*A*C = 0 (u_t first-order in time) |
| u_tt = c**2*u_xx (wave) | hyperbolic, discriminant 4*c**2 > 0 |
| u_xy = 0 | hyperbolic, general solution f(x) + g(y) |
| u_xx + 2*u_xy + u_yy = 0 | parabolic; (d/dx + d/dy)**2 u = 0 => u = f(x - y) + x*g(x - y) |
| u_xx - 2*u_xy - 3*u_yy = 0 | hyperbolic, (d_x - 3*d_y)(d_x + d_y) u = 0 => u = F(x - y) + G(3*x + y) |
| u_xx + y*u_yy = 0 | elliptic for y > 0, hyperbolic y < 0 (Tricomi type, mixed) |
| y*u_xx + u_yy = 0 | Tricomi: elliptic y > 0, hyperbolic y < 0, degenerate parabolic y = 0 |
| u_xx - x*u_yy = 0 | hyperbolic for x > 0, elliptic for x < 0 |
| u_xx + x*u_yy = 0 | elliptic for x > 0, hyperbolic for x < 0 |
| Keldysh equation x*u_xx + u_yy = 0 | elliptic x > 0, hyperbolic x < 0 |
| Euler-Poisson-Darboux u_tt + (k/t)*u_t = c**2*Delta u | hyperbolic for t > 0 (singular at t = 0 for k != 0) |
| Schrodinger i*u_t = -Delta u | dispersive (not classified; first order in t and complex) |
| Biharmonic Delta**2 u = 0 | elliptic of order 4 |
| Beam / plate u_tt + Delta**2 u = 0 | dispersive-type (no finite speed) |
| Kuramoto-Sivashinsky u_t + u*u_x + u_xx + u_xxxx = 0 | parabolic fourth-order (anti-diffusive at low k) |
| Cahn-Hilliard u_t = Delta(f(u) - eps**2*Delta u) | parabolic fourth-order |
| Euler (fluids) | hyperbolic system (subsonic / supersonic: elliptic-hyperbolic mixed for steady flow) |
| Stokes steady | elliptic system |
| Navier-Stokes incompressible | parabolic-elliptic (pressure constraint) |
| Maxwell's equations | symmetric hyperbolic system |
| Elasticity (Navier-Cauchy) steady | elliptic system (strongly elliptic if mu > 0, 2*mu + lambda > 0) |
| Elastic waves | hyperbolic with P-wave speed sqrt((lambda + 2*mu)/rho), S-wave sqrt(mu/rho) |
| Hamilton-Jacobi u_t + H(grad u) = 0 | first-order nonlinear, hyperbolic-type (characteristics) |
| Monge-Ampere det D**2 u = f | elliptic when f > 0 and u convex |
| p-Laplace div(abs(grad u)**(p-2)*grad u) = 0 | degenerate (p > 2) or singular (p < 2) elliptic |
| Minimal surface | quasilinear elliptic |
| Eikonal abs(grad u) = n | first-order fully nonlinear |
| Burgers u_t + u*u_x = 0 | first-order quasilinear hyperbolic |
| **Canonical Form Examples** | |
| x**2*u_xx - y**2*u_yy = 0 | hyperbolic: xi = x*y, eta = x/y gives mixed form u_(xi eta) + ... (x, y > 0) |
| u_xx + 2*u_xy + 5*u_yy = 0 | elliptic: characteristic y - (1 +- 2*i)*x = const; xi = y - x, eta = 2*x gives u_(xi xi) + u_(eta eta) = 0 |
| u_xx + 4*u_xy + 4*u_yy = 0 | parabolic: xi = 2*x - y, eta = x gives u_(eta eta) = 0 |
| u_xx - u_yy = 0 | hyperbolic: xi = x + y, eta = x - y gives u_(xi eta) = 0 |
| u_xx + 2*u_xy - 3*u_yy = 0 | hyperbolic, (d_x - d_y)(d_x + 3*d_y) u = 0 => u = f(x + y) + g(3*x - y) |

==================== CANONICAL EQUATIONS AND THEIR EXACT SOLUTIONS ====================

Canonical Equation Rules:

Laplace Equation: Delta u = 0; harmonic functions are real-analytic, satisfy mean value property, maximum principle
Poisson Equation: Delta u = f; solution u = Phi * (-f) with Phi the fundamental solution (Delta Phi = delta)
Helmholtz Equation: Delta u + k**2*u = 0; time-harmonic waves
Modified Helmholtz: Delta u - kappa**2*u = 0; screened Poisson / Yukawa
Biharmonic Equation: Delta**2 u = 0; Airy stress functions and Stokes streamfunctions
Heat (Diffusion) Equation: u_t = D*Delta u; irreversible, smoothing, infinite propagation speed
Wave Equation: u_tt = c**2*Delta u; reversible, finite propagation speed c
Transport (Advection) Equation: u_t + b . grad u = 0; solution u(x, t) = g(x - b*t)
Klein-Gordon: u_tt - c**2*Delta u + m**2*u = 0; dispersion w**2 = c**2*k**2 + m**2
Telegraph Equation: u_tt + 2*a*u_t + b**2*u = c**2*u_xx; removes damping via u = e**(-a*t)*v: v_tt - c**2*v_xx + (b**2 - a**2)*v = 0
Schrodinger Equation: i*hbar*psi_t = -(hbar**2/(2*m))*Delta psi + V*psi; unitary evolution
Dirac Equation: (i*gamma^mu*d_mu - m)*psi = 0 (natural units); first-order relativistic spinor equation, squares to Klein-Gordon
Maxwell Equations: div E = rho/eps_0, div B = 0, curl E = -B_t, curl B = mu_0*J + mu_0*eps_0*E_t; each component satisfies the wave equation in vacuum with c = 1/sqrt(mu_0*eps_0)
Burgers Equation: u_t + u*u_x = nu*u_xx; Cole-Hopf linearizes
KdV Equation: u_t + 6*u*u_x + u_xxx = 0; integrable soliton equation
mKdV Equation: u_t + 6*u**2*u_x + u_xxx = 0; focusing form u_t - 6*u**2*u_x + u_xxx = 0
NLS Equation: i*psi_t + psi_xx + 2*abs(psi)**2*psi = 0 (focusing); integrable
Sine-Gordon Equation: u_tt - u_xx + sin(u) = 0; integrable
Fisher-KPP Equation: u_t = D*u_xx + r*u*(1 - u); minimal wave speed 2*sqrt(r*D)
Allen-Cahn Equation: u_t = eps**2*Delta u + u - u**3; L**2 gradient flow of Ginzburg-Landau energy
Cahn-Hilliard Equation: u_t = Delta(u**3 - u - eps**2*Delta u); H**(-1) gradient flow; mass conserved
Swift-Hohenberg Equation: u_t = r*u - (1 + Delta)**2*u - u**3; pattern formation near k = 1
Complex Ginzburg-Landau: A_t = A + (1 + i*alpha)*A_xx - (1 + i*beta)*abs(A)**2*A; Benjamin-Feir unstable if 1 + alpha*beta < 0
Porous Medium Equation: u_t = Delta(u**m), m > 1; finite speed of propagation, free boundary
p-Laplacian Evolution: u_t = div(abs(grad u)**(p-2)*grad u); p = 2 heat equation
Eikonal Equation: abs(grad u) = n(x); distance function for n = 1
Hamilton-Jacobi Equation: u_t + H(x, grad u) = 0; viscosity solutions
Monge-Ampere Equation: det(D**2 u) = f; optimal transport
Stokes Equations: -nu*Delta u + grad p = f, div u = 0
Euler Equations (Incompressible): u_t + (u . grad)u + grad p = 0, div u = 0
Navier-Stokes Equations: u_t + (u . grad)u + grad p = nu*Delta u + f, div u = 0
Navier-Cauchy (Linear Elasticity): mu*Delta u + (lambda + mu)*grad(div u) + f = rho*u_tt
Boltzmann Equation: f_t + v . grad_x f + F/m . grad_v f = Q(f, f); H-theorem, Maxwellian equilibria
Vlasov Equation: f_t + v . grad_x f + (q/m)*(E + v x B) . grad_v f = 0; collisionless plasma, coupled to Poisson/Maxwell
Landau Equation: f_t = div_v int A(v - v_*)*(f_* grad_v f - f grad_v* f_*) dv_*, A(z) = abs(z)**(gamma + 2)*(I - z (x) z/abs(z)**2); grazing limit of Boltzmann
Liouville Equation (Phase Space): rho_t + {rho, H} = 0; density transported by Hamiltonian flow
Einstein Field Equations: G_(mu nu) + Lambda*g_(mu nu) = 8*pi*G*T_(mu nu)/c**4; quasilinear hyperbolic in harmonic gauge
Yang-Mills Equations: D_mu F^(mu nu) = 0 with F = dA + A ^ A; hyperbolic in Lorenz gauge, conformally invariant in 4D
Black-Scholes Equation: V_t + (1/2)*sigma**2*S**2*V_SS + r*S*V_S - r*V = 0
Fokker-Planck / Kolmogorov Forward: p_t = -div(b*p) + (1/2)*sum_(ij) d_ij(a_ij*p)
Kolmogorov Backward: u_t + b . grad u + (1/2)*a : D**2 u = 0
Korteweg-de Vries-Burgers: u_t + u*u_x = nu*u_xx - delta*u_xxx; shock-soliton transition
Kuramoto-Sivashinsky: u_t + u*u_x + u_xx + u_xxxx = 0; spatio-temporal chaos
Kadomtsev-Petviashvili (KP): (u_t + 6*u*u_x + u_xxx)_x + 3*sigma**2*u_yy = 0 (KP-I: sigma**2 = -1, KP-II: sigma**2 = +1)
Benjamin-Ono: u_t + u*u_x + H(u_xx) = 0 (H Hilbert transform); algebraic solitons
Camassa-Holm: u_t - u_xxt + 3*u*u_x = 2*u_x*u_xx + u*u_xxx; peakon u = c*e**(-abs(x - c*t))
Boussinesq (Good): u_tt - u_xx + u_xxxx = (u**2)_xx; dispersion w**2 = k**2 + k**4 (well-posed)
Gross-Pitaevskii: i*psi_t = -(1/2)*Delta psi + V*psi + g*abs(psi)**2*psi
Hartree and Schrodinger-Poisson: i*psi_t = -Delta psi + (K * abs(psi)**2)*psi
Thin-Film Equation: u_t + (u**n*u_xxx)_x = 0 (n = 3 lubrication); fourth-order degenerate parabolic, conserves mass
Liouville Equation (PDE): Delta u = e**u; solutions u = ln(8*abs(f')**2/(1 - abs(f)**2)**2)-type in 2D, f holomorphic (Liouville's general solution)
Maxwell-Vlasov, Euler-Poisson, Vlasov-Poisson: coupled kinetic-field systems
Boltzmann Collision Invariants: mass, momentum, energy; entropy H = int f ln f
Chapman-Enskog: Navier-Stokes from Boltzmann at small Knudsen number
Prandtl Boundary Layer: u*u_x + v*u_y = U*U' + nu*u_yy, u_x + v_y = 0; Blasius similarity solution

Exact Solutions Table:

| equation | closed-form solutions |
|---|---|
| **Transport and First-Order** | |
| u_t + c*u_x = 0, u(x, 0) = g(x) | u = g(x - c*t) |
| u_t + c*u_x = f(x, t) | u = g(x - c*t) + int_0^t f(x - c*(t - s), s) ds |
| u_t + c*u_x + a*u = 0 | u = g(x - c*t)*e**(-a*t) |
| u_t + a(x)*u_x = 0 | characteristics dx/dt = a(x); u constant along them |
| u_t + x*u_x = 0 | u = g(x*e**(-t)) |
| u_t + t*u_x = 0 | u = g(x - t**2/2) |
| x*u_x + y*u_y = n*u | u = r**n*f(theta) homogeneous of degree n (Euler's theorem) |
| y*u_x - x*u_y = 0 | u = f(x**2 + y**2) (rotation invariants) |
| u_x + u_y = 0 | u = f(x - y) |
| a*u_x + b*u_y = 0 | u = f(b*x - a*y) |
| u_x + u_y = u | u = e**x*f(x - y) |
| u_x + 2*x*u_y = 0 | u = f(y - x**2) |
| x*u_x - y*u_y = 0 | u = f(x*y) |
| u_t + c*u_x = u**2 | u = g(x - c*t)/(1 - t*g(x - c*t)) (blows up at t = 1/g) |
| u*u_x + u_y = 0 (Burgers) | implicit u = g(x - u*y) |
| u_t + u*u_x = 0, g(x) = x | u = x/(1 + t) |
| u_t + u*u_x = 0, g = -x | u = -x/(1 - t), blow-up at t = 1 (gradient catastrophe) |
| u_t + u*u_x = 0, step u_L > u_R | shock at x = (u_L + u_R)*t/2 |
| u_t + u*u_x = 0, u_L < u_R | rarefaction: u = u_L (x < u_L*t), x/t (u_L*t < x < u_R*t), u_R (x > u_R*t) |
| Eikonal abs(u_x) = 1 on (0, 1), u(0) = u(1) = 0 | viscosity solution u = min(x, 1 - x) (distance to boundary) |
| u_x**2 + u_y**2 = 1 | complete integral u = a*x + sqrt(1 - a**2)*y + b; solution u = distance to a curve |
| u_t + u_x**2/2 = 0 (Hamilton-Jacobi) | Hopf-Lax: u = min_y (g(y) + (x - y)**2/(2*t)) |
| u_t + abs(u_x) = 0 | u(x,t) = min over abs(y - x) <= t of g(y) |
| u = x*u_x + y*u_y + f(u_x, u_y) (Clairaut) | complete integral u = a*x + b*y + f(a, b) |

Elliptic and Potential Theory Table:

| elliptic problem | solution / formula |
|---|---|
| **Fundamental Solutions of the Laplacian** | |
| 1D: u'' = delta | E(x) = abs(x)/2 |
| 2D: Delta u = delta | E(x) = (1/(2*pi))*ln(abs(x)) |
| 3D: Delta u = delta | E(x) = -1/(4*pi*abs(x)) |
| nD (n >= 3): Delta u = delta | E(x) = -1/(n*(n - 2)*omega_n*abs(x)**(n-2)), omega_n = volume of unit n-ball |
| Newtonian potential | u = E * f solves Delta u = f for f in C_c**2 (or Holder) on R**n |
| Surface area of unit sphere | area(S**(n-1)) = 2*pi**(n/2)/Gamma(n/2): S**1: 2*pi, S**2: 4*pi, S**3: 2*pi**2 |
| **Fundamental Solutions of Related Operators** | |
| Helmholtz (d_x**2 + k**2) 1D outgoing | G = -i*e**(i*k*abs(x))/(2*k) solves G'' + k**2*G = delta |
| Helmholtz 2D | G = (i/4)*H_0^(1)(k*abs(x)) solves (Delta + k**2)G = -delta |
| Helmholtz 3D | G = e**(i*k*abs(x))/(4*pi*abs(x)) solves (Delta + k**2)G = -delta |
| Modified Helmholtz (Delta - m**2) 1D | G = -e**(-m*abs(x))/(2*m) |
| Modified Helmholtz 2D | G = -K_0(m*abs(x))/(2*pi) |
| Modified Helmholtz 3D (Yukawa) | G = -e**(-m*abs(x))/(4*pi*abs(x)) |
| Biharmonic Delta**2 1D | E = abs(x)**3/12 |
| Biharmonic 2D | E = abs(x)**2*ln(abs(x))/(8*pi) |
| Biharmonic 3D | E = -abs(x)/(8*pi) |
| Poly-harmonic Delta**k in R**n (n odd or n > 2k) | E proportional to abs(x)**(2*k - n); even n <= 2k: abs(x)**(2*k - n)*ln abs(x) |
| Cauchy-Riemann operator d/d(zbar) | E = 1/(pi*z) |
| Laplace in half-space Green's function | G(x, y) = E(x - y) - E(x - y*), y* reflection of y across the boundary plane |
| **Disk, Ball, Half-Space** | |
| Poisson kernel unit disk | P(r, theta - phi) = (1 - r**2)/(1 - 2*r*cos(theta - phi) + r**2); u = (1/(2*pi)) int P(r, theta - phi)*g(phi) d phi |
| Poisson integral on disk radius a | u(r, theta) = (1/(2*pi)) int_0^(2*pi) (a**2 - r**2)/(a**2 - 2*a*r*cos(theta - phi) + r**2)*g(phi) d phi |
| Disk series solution | u = a_0/2 + sum_(n>=1) (r/a)**n*(a_n*cos(n*theta) + b_n*sin(n*theta)), Fourier coefficients of g |
| Exterior disk | u = a_0/2 + sum (a/r)**n*(a_n*cos(n*theta) + b_n*sin(n*theta)) bounded as r -> inf |
| Poisson kernel ball in R**n | K(x, y) = (R**2 - abs(x)**2)/(n*omega_n*R*abs(x - y)**n), u(x) = int_(abs(y)=R) K*g dS |
| Poisson kernel half-space R**n_+ | K(x, y) = 2*x_n/(n*omega_n*abs(x - y)**n); in 2D half-plane: y/(pi*(x**2 + y**2)) |
| Half-plane Dirichlet | u(x, y) = (y/pi) int g(s)/((x - s)**2 + y**2) ds |
| Harnack Inequality | u >= 0 harmonic in B_R(x_0): (R - r)/(R + r)**(n-1)*R**(n-2)*u(x_0) <= u(x) <= R**(n-2)*(R + r)/(R - r)**(n-1)*u(x_0), r = abs(x - x_0) < R; disk: (R - r)/(R + r)*u(0) <= u <= (R + r)/(R - r)*u(0) |
| Liouville Theorem | bounded (or one-sided bounded) harmonic functions on R**n are constant |
| Harmonic gradient estimate | abs(grad u(x_0)) <= (n/R)*sup_(B_R(x_0)) abs(u) for harmonic u (higher derivatives: Cauchy-type bounds) |
| Bocher Theorem | u >= 0 harmonic in a punctured ball: u = a*abs(x)**(2 - n) + h (n >= 3; a*ln(1/abs(x)) + h in 2D), a >= 0, h harmonic in the whole ball |
| Kelvin Transform | u*(x) = abs(x)**(2 - n)*u(x/abs(x)**2) harmonic if u is harmonic (inversion in unit sphere) |
| Hopf Lemma | u subharmonic, attains strict boundary max at x_0 with interior sphere => du/dn(x_0) > 0 |
| Strong Maximum Principle | u harmonic (subharmonic) on connected Omega attaining interior max => constant |
| Weak Maximum Principle | Delta u >= 0 on bounded Omega => max_closure u = max_boundary u |
| Comparison Principle | Delta u <= Delta v in Omega, u >= v on boundary => u >= v inside |
| Uniqueness for Dirichlet | difference of two solutions is harmonic with zero boundary values => zero (maximum principle or energy) |
| Energy Uniqueness (Neumann) | Dirichlet/Neumann energy int abs(grad w)**2 = 0 => w constant; Neumann unique up to constants |
| Dirichlet Principle | u minimizes (1/2) int abs(grad v)**2 - int f*v over v with v = g on the boundary iff -Delta u = f |
| Perron's Method | u(x) = sup of subharmonic functions below boundary data g; harmonic; attains g at regular boundary points |
| Wiener Criterion | boundary point regular iff sum 2**(k*(n-2))*cap(B(x_0, 2**(-k)) minus Omega) diverges |
| Exterior Cone Condition | boundary point satisfying exterior cone (or sphere) condition is regular for the Dirichlet problem |
| Layer Potentials: single layer | S phi(x) = int_(boundary) E(x - y)*phi(y) dS_y; continuous across the boundary, normal derivative jumps by phi |
| Layer Potentials: double layer | D phi(x) = int_(boundary) dE(x - y)/dn_y*phi(y) dS_y; jumps by phi across the boundary; interior/exterior limits (+-1/2 I + K)phi (sign convention dependent) |
| Dirichlet Problem via Double Layer | u = D phi with (1/2 I + K) phi = g (sign convention dependent): Fredholm second kind, uniquely solvable for C**2 boundaries |
| Neumann Problem via Single Layer | u = S phi with (-1/2 I + K*) phi = h (sign convention dependent); solvable iff int h = 0 |
| Conformal Invariance 2D | Dirichlet problem transports under holomorphic maps: u o f harmonic if u harmonic and f holomorphic |
| Dirichlet Problem on Annulus | u = A + B*ln r + sum (c_n*r**n + d_n*r**(-n))*(cos n*theta, sin n*theta) |
| Rectangle Dirichlet problem 0 < x < a, 0 < y < b | u = sum_n c_n*sin(n*pi*x/a)*sinh(n*pi*y/a), c_n = (2/(a*sinh(n*pi*b/a)))*int_0^a g(x)*sin(n*pi*x/a) dx for u(x, b) = g, others 0 |
| Strip 0 < y < pi, u(x, 0) = f, u(x, pi) = 0 | Fourier transform: u^(k, y) = f^(k)*sinh(k*(pi - y))/sinh(k*pi); Poisson kernel (1/(2*pi))*sin(y)/(cosh(x) - cos(y)) |
| Poisson on Disk with Green's function | G(x, y) = (1/(2*pi))*(ln abs(x - y) - ln(abs(y)*abs(x - y*))), y* = y/abs(y)**2 |
| Torsion Function of Disk | u = (a**2 - r**2)/4 solves Delta u = -1, u = 0 at r = a |
| Eigenfunction Expansion Solution | -Delta u = f in Omega, u = 0: u = sum <f, phi_n>/lambda_n*phi_n |
| Harmonic Measure | omega(x, A) = int_A K(x, y) dS_y on a ball; probability that Brownian motion from x exits through A |
| Brownian Motion Representation | u(x) = E_x[g(B_tau)] solves Delta u = 0, u = g on boundary (Kakutani) |
| Pizzetti Formula | average of analytic u over the sphere S_r(x) = sum_(k>=0) r**(2*k)/(2**k*k!*n*(n + 2)*...*(n + 2*k - 2))*Delta**k u(x) |
| Spherical Harmonics Decomposition | Delta = d_r**2 + (n-1)/r d_r + Delta_S/r**2; harmonic polynomials homogeneous degree l in R**3: r**l*Y_l^m with eigenvalue -l*(l + 1) of Delta_S |
| Exterior Laplace in 3D multipole expansion | u(x) = sum_(l,m) c_lm*Y_l^m(theta,phi)/r**(l+1) |
| Poisson's Formula (Sphere, 3D) | u(r,theta,phi) = (R**2 - r**2)/(4*pi*R) int g/(R**2 - 2*R*r*cos(gamma) + r**2)**(3/2) dS |
| Legendre generating expansion for point source | 1/abs(x - y) = sum_l r_<**l/r_>**(l+1)*P_l(cos gamma) |

Parabolic Equation Table:

| parabolic problem | solution / formula |
|---|---|
| **Heat Kernel and Whole-Space Problems** | |
| 1D heat kernel | Phi(x, t) = (4*pi*D*t)**(-1/2)*e**(-x**2/(4*D*t)), t > 0; int Phi dx = 1 |
| nD heat kernel | Phi(x, t) = (4*pi*D*t)**(-n/2)*e**(-abs(x)**2/(4*D*t)) |
| Cauchy problem u_t = D*u_xx, u(x, 0) = g | u = int Phi(x - y, t)*g(y) dy; smooth for t > 0 even for rough g |
| Inhomogeneous heat equation | u(x, t) = int_0^t int Phi(x - y, t - s)*f(y, s) dy ds (Duhamel) |
| Heat equation Fourier solution | u^(k, t) = g^(k)*e**(-D*k**2*t) |
| Heat kernel semigroup | Phi(., t) * Phi(., s) = Phi(., t + s); T(t) = e**(t*D*Delta) contraction on L**p, 1 <= p <= inf |
| Heat kernel moments | int x**2*Phi dx = 2*D*t; int x**4*Phi dx = 12*D**2*t**2 |
| Step initial data | u = (1/2)*(u_L + u_R) + ((u_R - u_L)/2)*erf(x/sqrt(4*D*t)) |
| Delta initial data | u = Phi(x, t) |
| Gaussian initial data u_0 = e**(-x**2/(2*s**2)) | u = s/sqrt(s**2 + 2*D*t)*e**(-x**2/(2*(s**2 + 2*D*t))) |
| Initial data cos(k*x) | u = e**(-D*k**2*t)*cos(k*x) |
| Initial data x**2 | u = x**2 + 2*D*t |
| Polynomial solutions of heat equation | 1, x, x**2 + 2*D*t, x**3 + 6*D*t*x, x**4 + 12*D*t*x**2 + 12*D**2*t**2 (heat polynomials) |
| Appell transform (D = 1) | if u(x, t) solves u_t = u_xx then t**(-1/2)*e**(-x**2/(4*t))*u(x/t, -1/t) solves it too (t > 0) |
| Similarity solution (error function) | u = F(x/sqrt(4*D*t)), F'' + 2*eta*F' = 0 => F = A + B*erf(eta) |
| Half-line Dirichlet u(0, t) = 0 | u = int_0^inf (Phi(x - y, t) - Phi(x + y, t))*g(y) dy (method of images, odd extension) |
| Half-line Neumann u_x(0, t) = 0 | u = int_0^inf (Phi(x - y, t) + Phi(x + y, t))*g(y) dy (even extension) |
| Half-line constant boundary u(0, t) = T_0, u(x,0) = 0 | u = T_0*erfc(x/sqrt(4*D*t)) |
| Half-line flux boundary -k*u_x(0, t) = q | u(0, t) = 2*q*sqrt(D*t/pi)/k; u = (2*q*sqrt(D*t)/k)*(ierfc(x/sqrt(4*D*t))) |
| Stefan problem (one-phase, melting) | interface s(t) = 2*lambda*sqrt(D*t) with transcendental equation lambda*e**(lambda**2)*erf(lambda) = St/sqrt(pi) |
| Heat equation with decay u_t = D*u_xx - a*u | u = e**(-a*t)*(Phi * g) |
| Heat with drift u_t = D*u_xx - v*u_x | u = (Phi * g)(x - v*t, t) (Galilean shift) |
| Advection-diffusion with reaction | u_t + v*u_x = D*u_xx - a*u: u = e**(-a*t)*(Phi * g)(x - v*t, t) |
| Ornstein-Uhlenbeck PDE p_t = (x*p)_x + D*p_xx | stationary p_* = sqrt(1/(2*pi*D))*e**(-x**2/(2*D)); transient Gaussian with mean m*e**(-t), variance D*(1 - e**(-2*t)) |
| Backward heat equation u_t = -u_xx | ill-posed (amplification e**(k**2*t)); needs regularization |
| **Bounded Domains and Eigenfunction Solutions** | |
| Rod [0, L], u(0) = u(L) = 0 | u = sum_n b_n*sin(n*pi*x/L)*e**(-D*(n*pi/L)**2*t), b_n = (2/L)*int_0^L g*sin(n*pi*x/L) dx |
| Rod, insulated ends u_x = 0 | u = a_0/2 + sum a_n*cos(n*pi*x/L)*e**(-D*(n*pi/L)**2*t) |
| Rod, mixed u(0) = 0, u_x(L) = 0 | modes sin((n + 1/2)*pi*x/L), e**(-D*((n + 1/2)*pi/L)**2*t) |
| Ring (periodic) | u = a_0/2 + sum (a_n*cos(2*pi*n*x/L) + b_n*sin(2*pi*n*x/L))*e**(-D*(2*pi*n/L)**2*t) |
| Rod with fixed end temperatures u(0) = A, u(L) = B | u = A + (B - A)*x/L + transient sum with zero BC |
| Rod with source f(x) (steady) | u_xx = -f/D, then transient decay with zero BC |
| Long-time asymptotics | u ~ b_1*sin(pi*x/L)*e**(-D*(pi/L)**2*t); decay rate = first Dirichlet eigenvalue |
| Disk (radial) u_t = D*(u_rr + u_r/r), u(a) = 0 | u = sum c_k*J_0(j_(0,k)*r/a)*e**(-D*(j_(0,k)/a)**2*t), c_k = 2/(a**2*J_1(j_(0,k))**2) int_0^a g*J_0(j_(0,k) r/a) r dr |
| Ball (radial) 3D u_t = D*(u_rr + 2*u_r/r), u(a) = 0 | u = (1/r) sum b_n*sin(n*pi*r/a)*e**(-D*(n*pi/a)**2*t) |
| Cylinder (radial and axial) | u = J_0(alpha_m*r/a)*sin(n*pi*z/L)*e**(-D*(alpha_m**2/a**2 + n**2*pi**2/L**2)*t) |
| Rectangle [0,a]x[0,b] Dirichlet | u = sum b_mn*sin(m*pi*x/a)*sin(n*pi*y/b)*e**(-D*pi**2*(m**2/a**2 + n**2/b**2)*t) |
| Product Solution | solutions of separable BC domains are products of 1D solutions: u(x,y,t) = u_1(x,t)*u_2(y,t) |
| Heat content decay | int u dx conserved with Neumann BC; decays with Dirichlet BC |
| Second Law / Entropy | d/dt int u*ln u = -int abs(grad u)**2/u <= 0 (u > 0, no flux) |
| Energy Estimate | d/dt int u**2 = -2*D*int abs(grad u)**2; norm(u(t))_2 <= norm(g)_2*e**(-D*lambda_1*t) |
| Maximum Principle (Parabolic) | u_t - D*Delta u <= 0 in Omega_T => max over closure attained on parabolic boundary (bottom and sides) |
| Strong Maximum Principle (Parabolic) | interior maximum at (x_0, t_0) implies u constant on Omega x [0, t_0] (connected Omega) |
| Li-Yau Inequality | positive solution of heat equation on complete manifold Ric >= 0: abs(grad u)**2/u**2 - u_t/u <= n/(2*t) |
| Gaussian Bounds | heat kernel on manifolds with Ric >= 0: c*V(x, sqrt(t))**(-1)*e**(-C*d**2/t) <= p_t(x, y) <= C*V(x, sqrt(t))**(-1)*e**(-c*d**2/t) |
| Nash Inequality | norm(u)_2**(2 + 4/n) <= C*norm(grad u)_2**2*norm(u)_1**(4/n) gives L**1 -> L**inf decay t**(-n/2) |
| Aronson Estimates | fundamental solution of divergence-form parabolic equations with bounded measurable coefficients has two-sided Gaussian bounds |
| De Giorgi-Nash-Moser Theorem | weak solutions of divergence-form uniformly elliptic/parabolic equations with measurable coefficients are Holder continuous and satisfy Harnack |
| Black-Scholes Reduction to Heat | S = K*e**x, tau = (T - t)*sigma**2/2, V = K*e**(alpha*x + beta*tau)*u gives u_tau = u_xx with alpha = -(k - 1)/2, beta = -(k + 1)**2/4, k = 2*r/sigma**2 |
| Black-Scholes European Call | C = S*N(d_1) - K*e**(-r*(T - t))*N(d_2), d_(1,2) = (ln(S/K) + (r +- sigma**2/2)*(T - t))/(sigma*sqrt(T - t)) |
| Black-Scholes European Put | P = K*e**(-r*(T - t))*N(-d_2) - S*N(-d_1); put-call parity C - P = S - K*e**(-r*(T - t)) |
| Black-Scholes Greeks | Delta = N(d_1), Gamma = N'(d_1)/(S*sigma*sqrt(T - t)), Vega = S*N'(d_1)*sqrt(T - t), Theta_call = -S*N'(d_1)*sigma/(2*sqrt(T - t)) - r*K*e**(-r*(T - t))*N(d_2) |
| Black-Scholes digital call | cash-or-nothing C = e**(-r*(T - t))*N(d_2) |
| Fokker-Planck Brownian motion with drift | p_t = -v*p_x + D*p_xx: Gaussian with mean v*t, variance 2*D*t |
| Fokker-Planck Gibbs stationary | b = -grad V, a = 2*T: p_* = Z**(-1)*e**(-V/T), detailed balance |
| Fokker-Planck Kramers equation | p_t + v*p_x - V'(x)*p_v = gamma*(v*p)_v + gamma*T*p_vv; stationary e**(-(v**2/2 + V)/T) |
| Smoluchowski Equation | p_t = d/dx(D*(p_x + V'*p/T)): overdamped limit of Kramers; spectral gap controls convergence (Bakry-Emery) |
| Kolmogorov Backward Equation | u_t = L u, L generator of diffusion; u(x, t) = E_x g(X_t) |
| Kolmogorov Forward = Fokker-Planck | p_t = L* p, L* adjoint generator |
| Fisher-KPP Traveling Wave | u(x - c*t) with u(-inf) = 1, u(+inf) = 0 exists iff c >= c_* = 2*sqrt(r*D); minimal speed selected by compactly supported data |
| Fisher-KPP Exact Wave (Ablowitz-Zeppetella) | c = 5*sqrt(r*D/6): u = (1 + C*exp(z*sqrt(r/(6*D))))**(-2), z = x - c*t, C > 0 |
| Fisher-KPP Bramson Log Correction | front position m(t) = c_*t - (3/(2*lambda_*))*ln t + O(1), lambda_* = sqrt(r/D) |
| Allen-Cahn Stationary Interface | eps**2*u'' = u**3 - u: u = tanh(x/(sqrt(2)*eps)); as eps -> 0 (suitable time scale) interfaces move by mean curvature |
| Allen-Cahn Energy | E[u] = int (eps/2)*abs(grad u)**2 + W(u)/eps, W = (1 - u**2)**2/4; Gamma-converges to a constant multiple of perimeter (Modica-Mortola) |
| Cahn-Hilliard Linearized Dispersion | growth rate sigma(k) = k**2*(1 - eps**2*k**2) about u = 0 for f(u) = u**3 - u: unstable for 0 < k < 1/eps (spinodal) |
| Cahn-Hilliard Equilibrium Profile | u = tanh(x/(sqrt(2)*eps)); interface width ~ eps; conserved total mass |
| Swift-Hohenberg Linearization | sigma(k) = r - (1 - k**2)**2; critical wavenumber k = 1, threshold r = 0; amplitude equation A_T = A + 4*A_XX - 3*abs(A)**2*A |
| Ginzburg-Landau Plane Wave | A = sqrt(1 - q**2)*e**(i*(q*x - w*t)), w = beta*(1 - q**2) + alpha*q**2; Eckhaus-stable for q**2 < 1/3 (real GL) |
| Porous Medium Barenblatt Solution | u(x, t) = t**(-alpha)*(C - (alpha*(m - 1)/(2*m*n))*abs(x)**2/t**(2*alpha/n))_+**(1/(m-1)), alpha = n/(n*(m - 1) + 2) |
| Porous Medium Finite Speed | free boundary radius R(t) ~ t**(1/(n*(m - 1) + 2)); Darcy law u_t = div(u*grad p), p = m*u**(m-1)/(m-1) |
| Fast Diffusion m < 1 | Barenblatt-type with algebraic tails for m_c = (n - 2)/n < m < 1; extinction in finite time for m < m_c |
| p-Laplacian Barenblatt | u = t**(-alpha)*(C - kappa*(abs(x)/t**beta)**(p/(p-1)))_+**((p-1)/(p-2)), p > 2, alpha = n/(n*(p - 2) + p), beta = alpha/n, kappa = ((p - 2)/p)*beta**(1/(p-1)) |
| Thin-Film Source-Type | u_t + (u**n u_xxx)_x = 0: compactly supported self-similar solutions, speed ~ t**(1/(n+4)) |
| Mean Curvature Flow | x_t = -H*nu for hypersurfaces in R**n; round sphere R(t) = sqrt(R_0**2 - 2*(n - 1)*t), extinction time R_0**2/(2*(n - 1)) |
| Curve Shortening Flow | circle shrinks R(t) = sqrt(R_0**2 - 2*t); Gage-Hamilton: convex curves shrink to round points; Grayson: embedded curves become convex |
| Ricci Flow | g_t = -2*Ric; round sphere S**n: g(t) = (1 - 2*(n - 1)*t/r_0**2)*g_0; Perelman entropy monotonic; Hamilton's theorem for positive Ricci in 3D |
| Gaussian Curvature / Harmonic Map Heat Flow | u_t = Delta u + A(u)(grad u, grad u); Eells-Sampson: converges for nonpositive target curvature |
| Total Variation Flow | u_t = div(grad u/abs(grad u)); finite extinction time; ROF denoising |
| Perona-Malik | u_t = div(g(abs(grad u))*grad u), g(s) = 1/(1 + s**2/K**2): forward-backward diffusion, edge preserving |
| Level-Set Equation | phi_t + F*abs(grad phi) = 0; curvature flow with F = -kappa |
| Hele-Shaw / Mullins-Sekerka | free boundary flows; Stefan problem with Gibbs-Thomson law |
| Kuramoto-Sivashinsky Linear Growth | sigma(k) = k**2 - k**4 for u_t + u_xx + u_xxxx = 0: unstable 0 < k < 1, max at k = 1/sqrt(2) |

Hyperbolic Equation and Wave Table:

| hyperbolic problem | solution / formula |
|---|---|
| **Wave Equation Solution Formulas** | |
| d'Alembert (1D) | u = (1/2)*(g(x - c*t) + g(x + c*t)) + (1/(2*c))*int_(x-c*t..x+c*t) h(s) ds for u(x,0) = g, u_t(x,0) = h |
| Inhomogeneous 1D wave | add (1/(2*c))*int_0^t int_(x-c*(t-s)..x+c*(t-s)) f(y, s) dy ds (Duhamel) |
| Half-line wave Dirichlet u(0, t) = 0 | odd extension of data about x = 0 (reflection with sign change) |
| Half-line wave Neumann u_x(0, t) = 0 | even extension of data (reflection without sign change) |
| Finite string [0, L] fixed ends | u = sum (A_n*cos(n*pi*c*t/L) + B_n*sin(n*pi*c*t/L))*sin(n*pi*x/L); A_n = (2/L) int g sin, B_n = (2/(n*pi*c)) int h sin |
| Plucked string (triangular initial shape, height h at x = a) | A_n = 2*h*L**2/(n**2*pi**2*a*(L - a))*sin(n*pi*a/L), B_n = 0 |
| Wave frequencies on string | w_n = n*pi*c/L, c = sqrt(T/rho); fundamental f_1 = c/(2*L) |
| Wave on string fixed at x = 0, free at x = L | modes sin((n + 1/2)*pi*x/L), w_n = (n + 1/2)*pi*c/L |
| Standing wave | u = A*sin(k*x)*cos(w*t), w = c*k |
| Traveling wave | u = f(k*x - w*t), phase speed c = w/k |
| Energy of wave | E = (1/2) int (u_t**2 + c**2*u_x**2) dx conserved; local energy law e_t - div(c**2*u_t*grad u) = 0 |
| Equipartition of energy | kinetic and potential energy approach each other for large times on R**n |
| 2D wave (Poisson / method of descent) | u(x, t) = (1/(2*pi*c))*(d/dt) iint_(abs(y - x) < c*t) g(y)/sqrt(c**2*t**2 - abs(y - x)**2) dy + (1/(2*pi*c)) iint h(y)/sqrt(c**2*t**2 - abs(y - x)**2) dy |
| 3D wave (Kirchhoff) | u(x, t) = (1/(4*pi*c**2*t)) iint_(abs(y - x) = c*t) h(y) dS_y + d/dt[(1/(4*pi*c**2*t)) iint_(abs(y - x) = c*t) g(y) dS_y] |
| Spherical mean form (3D) | u = d/dt(t*M_g(x, c*t)) + t*M_h(x, c*t), M = average over sphere of radius c*t |
| Euler-Poisson-Darboux Equation | spherical means M(r, t) solve M_tt = c**2*(M_rr + ((n - 1)/r)*M_r) |
| Huygens Principle | for odd n >= 3 disturbances are supported on the sphere abs(x - y) = c*t (no wake); fails for n = 1, 2 |
| Domain of Dependence | u(x, t) depends only on data on abs(y - x) <= c*t (ball), in 3D only on the sphere abs(y - x) = c*t |
| Radial 3D Wave | r*u satisfies the 1D wave equation: u = (F(r - c*t) + G(r + c*t))/r |
| Retarded Potential | u(x, t) = (1/(4*pi)) int f(y, t - abs(x - y)/c)/abs(x - y) dy solves u_tt/c**2 - Delta u = f (3D) |
| 1D fundamental solution | E(x, t) = (1/(2*c))*H(c*t - abs(x)) for u_tt - c**2*u_xx = delta(x)*delta(t) |
| 2D fundamental solution | E(x, t) = H(c*t - abs(x))/(2*pi*c*sqrt(c**2*t**2 - abs(x)**2)) |
| 3D fundamental solution | E(x, t) = delta(c*t - abs(x))/(4*pi*c*abs(x)) = delta(t - abs(x)/c)/(4*pi*c**2*abs(x)) |
| Wave in 1D with moving boundary | Doppler reflection: frequency w' = w*(1 - v/c)/(1 + v/c) |
| Reflection and Transmission at Interface | impedances Z_1, Z_2: R = (Z_1 - Z_2)/(Z_1 + Z_2), T = 2*Z_1/(Z_1 + Z_2) (displacement amplitude conventions vary) |
| Wave on circular membrane radius a (fixed edge) | u = J_m(j_(m,k)*r/a)*cos(m*theta)*cos(w*t), w = c*j_(m,k)/a; first frequency ratios 1 : 1.594 : 2.136 : 2.295 |
| Rectangular membrane | w_mn = c*pi*sqrt(m**2/a**2 + n**2/b**2); u = sin(m*pi*x/a)*sin(n*pi*y/b)*cos(w_mn*t) |
| Waves in cavity (3D box) | w = c*pi*sqrt(l**2/a**2 + m**2/b**2 + n**2/c_z**2) |
| Spherical cavity (Dirichlet) | w = c*pi*n/R for l = 0: u = sin(n*pi*r/R)/r; general: j_l(k*r)*Y_l^m, k = zeros of j_l divided by R |
| Wave equation in Fourier space | u^(k, t) = g^(k)*cos(c*abs(k)*t) + h^(k)*sin(c*abs(k)*t)/(c*abs(k)) |
| Klein-Gordon Fourier solution | u^ = g^*cos(w(k)*t) + h^*sin(w(k)*t)/w(k), w = sqrt(c**2*k**2 + m**2) |
| Klein-Gordon fundamental (1D) | E(x, t) = (1/(2*c))*H(c*t - abs(x))*J_0((m/c)*sqrt(c**2*t**2 - x**2)) for u_tt - c**2*u_xx + m**2*u = delta delta |
| Dispersion Relations | wave w = c*k; Klein-Gordon w**2 = c**2*k**2 + m**2; Schrodinger w = hbar*k**2/(2*m); KdV linear w = -k**3; water waves w**2 = g*k*tanh(k*h) |
| Group vs Phase Velocity | v_p = w/k, v_g = dw/dk; Klein-Gordon v_p*v_g = c**2 |
| Telegraph Equation (1D) | u_tt + 2*a*u_t = c**2*u_xx: u = e**(-a*t)*v with v_tt = c**2*v_xx + a**2*v; fundamental solution (1/(2*c))*e**(-a*t)*I_0((a/c)*sqrt(c**2*t**2 - x**2))*H(c*t - abs(x)) |
| Heaviside Distortionless Line | telegraph equation with R/L = G/C: solutions e**(-a*t)*F(x +- c*t) propagate without distortion |
| Damped Wave | u_tt + gamma*u_t = c**2*u_xx: Fourier modes decay like e**(-gamma*t/2) (for c*abs(k) > gamma/2); for gamma -> inf with t scaled, u_t = (c**2/gamma)*u_xx (diffusion limit) |
| Wave Decay | compactly supported data in odd n >= 3 give u(x, t) = 0 at fixed x for large t; in general norm(u(t))_inf <= C*t**(-(n-1)/2) (dispersive decay) |
| Strichartz Estimates (wave) | norm(u)_(L**q_t L**r_x) <= C*(norm(g)_(H**s) + norm(h)_(H**(s-1))) for wave-admissible (q, r): 1/q + (n - 1)/(2*r) <= (n - 1)/4, s = n/2 - n/r - 1/q |
| Dispersive Decay Schrodinger | norm(e**(i*t*Delta) g)_(L**inf) <= (4*pi*abs(t))**(-n/2)*norm(g)_(L**1) |
| Finite Propagation Speed | support of u(t) contained in supp(data) + B(0, c*t) |
| Energy Inequality for Local Domain of Dependence | E(t; B(x_0, R - c*t)) nonincreasing for 0 <= t <= R/c |
| Uniqueness (Wave) | energy method: difference w has E(0) = 0 => E(t) = 0 => w constant => w = 0 (Dirichlet) |
| Wave with Source: Duhamel Principle | u(t) = int_0^t S(t - s) f(s) ds where S(t) h solves homogeneous wave with data (0, h) |
| Wave Equation in Moving Medium | (d_t + v d_x)**2 u = c**2 u_xx; characteristics x = (v +- c)*t |
| Nonlinear Wave: Burgers-like | u_tt = (c(u)**2 u_x)_x: shock formation in finite time for genuinely nonlinear c'(u) != 0 (Lax, John) |
| John's Blow-Up (nonlinear wave) | u_tt - Delta u = abs(u)**p blows up for 1 < p <= p_S (Strauss exponent); p_S(3) = 1 + sqrt(2), solves (n-1)*p**2 - (n + 1)*p - 2 = 0 |
| Sine-Gordon Linear Limit | u_tt - u_xx + u = 0 for small u: Klein-Gordon with m = 1 |

==================== SOLITON, DISPERSIVE, FLUID, QUANTUM, ELASTIC AND KINETIC EQUATIONS ====================

Nonlinear Equation Rules:

Cole-Hopf Transformation: u = -2*nu*phi_x/phi turns u_t + u*u_x = nu*u_xx into phi_t = nu*phi_xx
Burgers Rankine-Hugoniot: shock speed s = [f(u)]/[u] = (u_L + u_R)/2 for f = u**2/2
General Rankine-Hugoniot: u_t + f(u)_x = 0: s*(u_R - u_L) = f(u_R) - f(u_L) across a discontinuity
Lax Entropy Condition: f'(u_L) > s > f'(u_R) (admissible shock for convex f)
Oleinik Entropy Condition: (u(x + a, t) - u(x, t))/a <= C/t for convex flux: unique entropy solution
Kruzhkov Entropy Condition: d_t abs(u - k) + d_x(sgn(u - k)*(f(u) - f(k))) <= 0 in D' for all k: well-posedness in L**1 (contraction)
Lax-Oleinik (Hopf-Lax) Formula: u_t + f(u)_x = 0 with f uniformly convex, u(x, t) = d/dx min_y [G(y) + t*L((x - y)/t)], G(y) = int_0^y g, L = Legendre transform of f
Genuinely Nonlinear and Linearly Degenerate: field i genuinely nonlinear if grad lambda_i . r_i != 0 (shocks and rarefactions), linearly degenerate if = 0 (contact discontinuities)
Riemann Problem: U_t + F(U)_x = 0 with step initial data; self-similar solution U(x/t) composed of shocks, rarefactions, contacts
Lax Theorem (Riemann problem): strictly hyperbolic, genuinely nonlinear or linearly degenerate fields: solvable for small jump
Glimm Theorem: small-BV data for strictly hyperbolic genuinely nonlinear systems have global weak solutions (Glimm scheme)
Bressan Theorem: uniqueness and stability of small-BV solutions for systems of conservation laws (SBV)
Entropy-Entropy Flux Pair: eta(U) convex, q'(U) = eta'(U)*F'(U); smooth solutions conserve eta, shocks dissipate: eta(U)_t + q(U)_x <= 0
Conservation Law Integral Form: d/dt int_a^b u dx = f(u(a)) - f(u(b))
Weak Solution of Conservation Law: int int (u*phi_t + f(u)*phi_x) dx dt + int g*phi(x, 0) dx = 0 for test functions phi
Inverse Scattering Transform: Lax pair L_t = [B, L]; scattering data (reflection coefficient r(k, t), eigenvalues kappa_n, norming constants c_n) evolves linearly: r(k, t) = r(k, 0)*e**(8*i*k**3*t) for KdV
Lax Pair for KdV: L = -d_x**2 + u, B = -4*d_x**3 + 6*u*d_x + 3*u_x; L_t = [B, L] is equivalent to u_t - 6*u*u_x + u_xxx = 0
Gelfand-Levitan-Marchenko Equation: K(x, y) + F(x + y) + int_x^inf K(x, s)*F(s + y) ds = 0; u = -2*d/dx K(x, x) (potential reconstruction)
Reflectionless Potentials: u(x) = -2*sum d_x**2 ln det(I + A(x)); N-soliton solutions of KdV from N bound states
KdV Conservation Laws: infinitely many: int u, int u**2, int (u**3 - u_x**2/2), ... (for u_t + 6*u*u_x + u_xxx = 0)
Miura Transformation: u = v**2 + v_x maps mKdV v_t - 6*v**2*v_x + v_xxx = 0 to KdV u_t - 6*u*u_x + u_xxx = 0
Hirota Bilinear Form (KdV): u = 2*(ln f)_xx, (D_x*D_t + D_x**4) f.f = 0 for u_t + 6*u*u_x + u_xxx = 0; N-soliton f = sum_(mu in {0,1}**N) exp(sum mu_j*eta_j + sum_(j<k) mu_j*mu_k*A_jk)
Hirota D-Operator: D_x**m D_t**n f.g = (d_x - d_x')**m (d_t - d_t')**n f(x,t) g(x',t')|_(x'=x, t'=t)
Backlund Transformation for Sine-Gordon (light-cone form u_xt = sin u): (u' + u)_x/2 = a*sin((u' - u)/2), (u' - u)_t/2 = (1/a)*sin((u' + u)/2); generates kinks from the vacuum
Darboux Transformation: psi -> psi_x - (phi_x/phi)*psi for Schrodinger operator L = -d_x**2 + u generates new potential u~ = u - 2*(ln phi)_xx
Painleve Test for PDEs (Weiss-Tabor-Carnevale): PDEs with Painleve property in all singularity manifolds are candidates for integrability
Zero-Curvature Representation: U_t - V_x + [U, V] = 0 encodes compatibility of psi_x = U*psi, psi_t = V*psi
Ablowitz-Kaup-Newell-Segur (AKNS) System: unifies KdV, mKdV, NLS, sine-Gordon via 2x2 spectral problem
Lie Symmetry of PDEs: one-parameter groups preserving the solution set; symmetry algebra from determining equations for infinitesimals (xi^i, eta)
Prolongation Formula: eta^(alpha) = D_alpha(eta - xi^j*u_j) + xi^j*u_(alpha j); infinitesimal criterion Pr(v)(Delta) = 0 when Delta = 0
Similarity Reduction: invariants of a symmetry subgroup reduce a PDE in n variables to n - 1 variables (ODE for n = 2)
Heat Equation Symmetries: translations in x, t; scaling x d_x + 2t d_t; Galilean-type 2t d_x - x u d_u; inversion t**2 d_t + t*x d_x - (x**2/4 + t/2) u d_u; u d_u; infinite superposition
Wave Equation Symmetries (1D): conformal group in light-cone coordinates: infinite-dimensional (u(x,t) -> F(x - t), G(x + t) reparameterizations of null coordinates)
Burgers Symmetries: translations, Galilean boost x -> x + a*t, u -> u + a, scaling (x, t, u) -> (lambda*x, lambda**2*t, u/lambda), projective t**2 d_t + t*x d_x + (x - t*u) d_u
KdV Symmetries: translations, Galilean x -> x + 6*lambda*t, u -> u + lambda; scaling x -> a*x, t -> a**3*t, u -> u/a**2
NLS Symmetries: gauge phase psi -> e**(i*a)*psi, translations, Galilean boost, scaling psi -> a*psi(a*x, a**2*t) (for the cubic power in the L**2-critical dimension n = 2 with the right amplitude scaling), pseudo-conformal (lens) transformation
Noether Theorem for PDEs: variational symmetry => conserved current: d_t T + d_x X = 0; time translation: energy, space translation: momentum, phase: charge/mass
Noether Currents of Wave/KG: stress-energy tensor T_(mu nu) with d**mu T_(mu nu) = 0; energy density (1/2)(u_t**2 + abs(grad u)**2 + m**2*u**2)
Pohozaev/Derrick Identities: stationary solutions of semilinear equations satisfy scaling identities that limit existence (no nontrivial solutions for supercritical powers)
Critical Exponents for Semilinear Elliptic -Delta u = u**p: Sobolev critical p = (n + 2)/(n - 2); no positive solutions on R**n for 1 < p < (n + 2)/(n - 2) (Gidas-Spruck), Aubin-Talenti bubbles at the critical exponent
Fujita Exponent: u_t = Delta u + u**p: global solutions exist for small data iff p > 1 + 2/n; all positive solutions blow up for 1 < p <= 1 + 2/n
Local Well-Posedness (Schrodinger): H**s theory; NLS cubic in R**3 is H**(1/2) critical, 1D cubic NLS is L**2 subcritical (global in L**2)
NLS Scaling and Criticality: psi_lambda = lambda**(2/(p-1))*psi(lambda*x, lambda**2*t) for i*psi_t + Delta psi = +-abs(psi)**(p-1)*psi: critical Sobolev index s_c = n/2 - 2/(p - 1)
Focusing NLS Blow-Up (Glassey): virial identity d**2/dt**2 int abs(x)**2*abs(psi)**2 = 16*E for critical NLS in 2D; E < 0 with finite variance => blow-up
Virial Identity: for i*psi_t + Delta psi + abs(psi)**(p-1)*psi = 0, d**2/dt**2 int abs(x)**2*abs(psi)**2 dx = 8*int abs(grad psi)**2 - (4*n*(p - 1)/(p + 1))*int abs(psi)**(p+1)
Ground State (Weinstein): sharp Gagliardo-Nirenberg inequality constant given by Q solving -Delta Q + Q = Q**p; mass threshold for critical focusing NLS in 2D is norm(Q)_2
Global Theory of Defocusing NLS: global in H**1 for energy-subcritical powers (Ginibre-Velo) with scattering for p > 1 + 4/n; energy-critical 3D quintic NLS scatters (Colliander-Keel-Staffilani-Takaoka-Tao)
Euler Equations Local Well-Posedness: u_0 in H**s, s > n/2 + 1 gives a unique local solution (Kato)
Beale-Kato-Majda Criterion: solution of Euler continues past T iff int_0^T norm(omega(t))_(L**inf) dt < inf
2D Euler Global Regularity: vorticity omega_t + u . grad omega = 0 conserved along flow; global smooth solutions (Yudovich for bounded omega)
Vorticity Equation (3D): omega_t + (u . grad) omega = (omega . grad) u + nu*Delta omega; stretching term
Kelvin Circulation Theorem: circulation around a material loop is conserved for inviscid barotropic flow
Bernoulli Equation (steady Euler): p/rho + abs(u)**2/2 + g*z = const along streamlines (and everywhere for irrotational flow)
Navier-Stokes Leray Theory: global weak solutions in L**2 with energy inequality; uniqueness and regularity open in 3D (Clay problem); 2D global smooth solutions (Ladyzhenskaya)
Prodi-Serrin Condition: weak solution u in L**q_t L**p_x with 2/q + 3/p <= 1, p > 3 is regular and unique
Caffarelli-Kohn-Nirenberg Theorem: the singular set of suitable weak solutions has 1D parabolic Hausdorff measure zero
Navier-Stokes Scaling: u_lambda = lambda*u(lambda*x, lambda**2*t), p_lambda = lambda**2*p(lambda*x, lambda**2*t); critical spaces L**3, H**(1/2), BMO**(-1) (Koch-Tataru)
Reynolds Number: Re = U*L/nu measures inertia/viscosity; transition to turbulence for Re order 10**3 (pipe) to 10**5
Kolmogorov 1941 Scaling: energy spectrum E(k) = C*eps**(2/3)*k**(-5/3) in inertial range; dissipation scale eta = (nu**3/eps)**(1/4)
Poiseuille/Hagen-Poiseuille Flow: pipe radius a, pressure gradient G: u = G*(a**2 - r**2)/(4*mu); flow rate Q = pi*G*a**4/(8*mu)
Plane Poiseuille Flow: channel width h: u = (G/(2*mu))*y*(h - y); mean velocity G*h**2/(12*mu)
Couette Flow: u = U*y/h between plates; torque/shear stress mu*U/h; circular Couette: u_theta = A*r + B/r
Stokes First Problem (Rayleigh): impulsively started plate: u = U*erfc(y/(2*sqrt(nu*t))); boundary layer thickness ~ sqrt(nu*t)
Stokes Second Problem: oscillating plate u = U*e**(-y/delta)*cos(w*t - y/delta), delta = sqrt(2*nu/w)
Taylor-Green Vortex (2D): u = e**(-2*nu*t)*(cos x*sin y, -sin x*cos y), exact NS solution with p = -(rho/4)*e**(-4*nu*t)*(cos 2x + cos 2y)
Lamb-Oseen Vortex: u_theta = (Gamma/(2*pi*r))*(1 - e**(-r**2/(4*nu*t))); core grows like sqrt(4*nu*t)
Burgers Vortex: u_r = -a*r/2, u_z = a*z, u_theta = (Gamma/(2*pi*r))*(1 - e**(-a*r**2/(4*nu))); stretching balances diffusion
Kolmogorov Flow: u = U*sin(k*y)*e_x solves steady Navier-Stokes with body force f = nu*k**2*U*sin(k*y)*e_x (laminar solution of sinusoidally forced flow)
Blasius Boundary Layer: f''' + f*f''/2 = 0, f(0) = f'(0) = 0, f'(inf) = 1; u = U*f'(eta), eta = y*sqrt(U/(nu*x)); f''(0) = 0.33206; delta_99 = 4.91*sqrt(nu*x/U)
Falkner-Skan Equation: f''' + f*f'' + beta*(1 - f'**2) = 0; wedge flows U = x**m, beta = 2*m/(m + 1); separation at beta = -0.1988
Stokes Law Drag: F = 6*pi*mu*a*U for a sphere at low Reynolds number; Oseen correction F ~ 6*pi*mu*a*U*(1 + 3*Re/8) with Re = a*U/nu
Stokes Flow Past Sphere: stream function psi = (U/2)*r**2*sin**2(theta)*(1 - 3*a/(2*r) + a**3/(2*r**3))
Stokeslet: u_i = (1/(8*pi*mu))*(delta_ij/r + x_i*x_j/r**3) F_j (fundamental solution of Stokes in 3D)
Potential Flow Past Cylinder: psi = U*(r - a**2/r)*sin(theta); surface speed 2*U*sin(theta); d'Alembert paradox (zero drag)
Joukowski Lift: L = rho*U*Gamma (Kutta-Joukowski theorem); Joukowski map z = zeta + c**2/zeta
Water Waves: linear dispersion w**2 = g*k*tanh(k*h); deep water w**2 = g*k (v_g = v_p/2); shallow water w = sqrt(g*h)*k
Shallow Water Equations: h_t + (h*u)_x = 0, (h*u)_t + (h*u**2 + g*h**2/2)_x = 0; hyperbolic with speeds u +- sqrt(g*h)
Dam-Break Solution (shallow water, dry bed): rarefaction h = (2*sqrt(g*h_0) - x/t)**2/(9*g) for -sqrt(g*h_0)*t < x < 2*sqrt(g*h_0)*t
Euler Equations of Gas Dynamics: rho_t + (rho*u)_x = 0, (rho*u)_t + (rho*u**2 + p)_x = 0, E_t + ((E + p)*u)_x = 0; eigenvalues u, u +- c, c = sqrt(gamma*p/rho)
Sod Shock Tube: Riemann data (rho, u, p) = (1, 0, 1) left and (0.125, 0, 0.1) right, gamma = 1.4: rarefaction, contact, shock; star-region p_* = 0.30313, u_* = 0.92745
Prandtl-Meyer, Oblique Shock Relations: tan(theta) = 2*cot(beta)*(M**2*sin**2(beta) - 1)/(M**2*(gamma + cos(2*beta)) + 2)
Normal Shock Relations: p_2/p_1 = 1 + 2*gamma*(M_1**2 - 1)/(gamma + 1); rho_2/rho_1 = (gamma + 1)*M_1**2/((gamma - 1)*M_1**2 + 2); M_2**2 = ((gamma - 1)*M_1**2 + 2)/(2*gamma*M_1**2 - (gamma - 1))
Sedov-Taylor Blast Wave: R(t) = xi_0*(E*t**2/rho_0)**(1/5), self-similar solution of Euler equations
Acoustic Equation: p_tt = c**2*Delta p with c = sqrt(gamma*p_0/rho_0); sound speed in air approx 343 m/s at 20 C
Linear Elasticity Waves: P-wave speed c_p = sqrt((lambda + 2*mu)/rho), S-wave speed c_s = sqrt(mu/rho); Helmholtz decomposition u = grad phi + curl psi
Rayleigh Surface Wave: speed c_R solves (2 - c_R**2/c_s**2)**2 = 4*sqrt(1 - c_R**2/c_p**2)*sqrt(1 - c_R**2/c_s**2); c_R approx 0.92*c_s for Poisson solid
Lame Parameters and Moduli: lambda = E*nu/((1 + nu)*(1 - 2*nu)), mu = E/(2*(1 + nu)), K = lambda + 2*mu/3
Kirchhoff-Love Plate: D*Delta**2 w = q, D = E*h**3/(12*(1 - nu**2)); simply supported rectangular plate Navier solution w = sum w_mn*sin(m*pi*x/a)*sin(n*pi*y/b)
Euler-Bernoulli Beam PDE: rho*A*w_tt + E*I*w_xxxx = q; modes w = X_n(x)*cos(w_n*t) with X_n from clamped/free/pinned conditions
Schrodinger Free Particle: psi(x, t) = (m/(2*pi*i*hbar*t))**(1/2)*int e**(i*m*(x - y)**2/(2*hbar*t))*psi_0(y) dy; kernel in nD (m/(2*pi*i*hbar*t))**(n/2)
Schrodinger Gaussian Packet: spreading width sigma(t) = sigma_0*sqrt(1 + (hbar*t/(2*m*sigma_0**2))**2)
Harmonic Oscillator Eigenfunctions: -(hbar**2/2m) psi'' + (m*w**2*x**2/2) psi = E psi: E_n = hbar*w*(n + 1/2), psi_n = (m*w/(pi*hbar))**(1/4)*(2**n*n!)**(-1/2)*H_n(sqrt(m*w/hbar)*x)*e**(-m*w*x**2/(2*hbar))
Mehler Kernel Propagator (Harmonic Oscillator): K(x, y, t) = sqrt(m*w/(2*pi*i*hbar*sin(w*t)))*exp(i*m*w*((x**2 + y**2)*cos(w*t) - 2*x*y)/(2*hbar*sin(w*t)))
Hydrogen Atom: E_n = -13.606 eV/n**2 (Rydberg), psi_(nlm) = R_(nl)(r)*Y_l^m, degeneracy n**2, Bohr radius a_0 = 0.529 angstrom
Hydrogen Radial Functions: R_10 = 2*a_0**(-3/2)*e**(-r/a_0), R_20 = (1/(sqrt(2)*a_0**(3/2)))*(1 - r/(2*a_0))*e**(-r/(2*a_0)), R_21 = (1/(2*sqrt(6)*a_0**(3/2)))*(r/a_0)*e**(-r/(2*a_0))
Infinite Square Well: E_n = n**2*pi**2*hbar**2/(2*m*L**2), psi_n = sqrt(2/L)*sin(n*pi*x/L)
Spherical Well/Free Particle in Sphere: radial solutions j_l(k*r), eigenvalues from zeros of j_l: l = 0: k*R = n*pi
Rigid Rotor: E_l = hbar**2*l*(l + 1)/(2*I), degeneracy 2*l + 1
Dirac Free Solutions: E = +- sqrt(p**2*c**2 + m**2*c**4); spin-1/2 spinors; Dirac hydrogen fine structure E_(nj) = mc**2*(1 + (alpha/(n - j - 1/2 + sqrt((j + 1/2)**2 - alpha**2)))**2)**(-1/2)
Gross-Pitaevskii Ground State (Thomas-Fermi): n(r) = (mu - V(r))/g for mu > V; harmonic trap radius R_TF = sqrt(2*mu/(m*w**2))
Maxwell Wave Equation: E_tt = c**2*Delta E (vacuum, div E = 0); plane wave E = E_0*e**(i*(k.x - w*t)), w = c*abs(k), transverse; Poynting vector S = E x B/mu_0
Maxwell Potentials: B = curl A, E = -grad phi - A_t; Lorenz gauge: box A = -mu_0 J, box phi = -rho/eps_0 (retarded solutions)
Liénard-Wiechert Potentials: phi = q/(4*pi*eps_0)*1/(R*(1 - n.beta)) at retarded time; radiation field ~ 1/R
Poisson-Boltzmann: Delta phi = kappa**2*sinh(phi) (symmetric electrolyte); Debye length 1/kappa; linearized Yukawa
Boltzmann H-Theorem: H(t) = int f ln f decreasing; equilibrium Maxwellian f = n*(m/(2*pi*k_B*T))**(3/2)*exp(-m*abs(v - u)**2/(2*k_B*T))
Vlasov-Poisson Landau Damping: linearized electrostatic wave (Bohm-Gross) damps at rate approx sqrt(pi/8)*w_p/(k*lambda_D)**3*exp(-1/(2*(k*lambda_D)**2) - 3/2) for k*lambda_D << 1
Bohm-Gross Dispersion: w**2 = w_p**2 + 3*k**2*v_th**2 for Langmuir waves; plasma frequency w_p = sqrt(n*e**2/(eps_0*m))
Jeans Instability: collapse for wavelength lambda > lambda_J = c_s*sqrt(pi/(G*rho_0)); dispersion w**2 = c_s**2*k**2 - 4*pi*G*rho_0
Rayleigh-Benard Linear Stability: critical Rayleigh number Ra_c = 27*pi**4/4 = 657.5 (free-free), 1707.8 (rigid-rigid)
Turing Instability: reaction-diffusion u_t = D_u*Delta u + f, v_t = D_v*Delta v + g unstable when stable kinetics and D_v/D_u large enough: d*f_u + g_v > 2*sqrt(d*det J)

Soliton and Nonlinear Wave Solution Table:

| equation | exact solutions |
|---|---|
| **KdV Family** | |
| KdV u_t + 6*u*u_x + u_xxx = 0, 1-soliton | u = (c/2)*sech**2((sqrt(c)/2)*(x - c*t - x_0)), c > 0; amplitude c/2, speed c |
| KdV u_t - 6*u*u_x + u_xxx = 0, 1-soliton | u = -(c/2)*sech**2((sqrt(c)/2)*(x - c*t - x_0)) |
| KdV 2-soliton | u = 2*(ln f)_xx, f = 1 + e**(eta_1) + e**(eta_2) + A_12*e**(eta_1 + eta_2), eta_j = k_j*(x - k_j**2*t) - delta_j, A_12 = ((k_1 - k_2)/(k_1 + k_2))**2 |
| KdV rational solution | u = -2/x**2 is a stationary solution of u_t + 6*u*u_x + u_xxx = 0 (limit of 2-soliton as k -> 0) |
| KdV N-soliton asymptotics | solitons emerge ordered by speed; each acquires a position shift (phase shift) after collisions; no change of shape |
| KdV soliton speed-amplitude | speed = 2*amplitude = 4*kappa**2 with width 1/kappa (u = 2*kappa**2*sech**2(kappa*(x - 4*kappa**2*t))) |
| mKdV soliton | u_t + 6*u**2*u_x + u_xxx = 0: u = c**(1/2)*sech(c**(1/2)*(x - c*t)) |
| BBM Equation u_t + u_x + u*u_x - u_xxt = 0 | solitary waves u = 3*(c - 1)*sech**2(0.5*sqrt((c - 1)/c)*(x - c*t)) for c > 1 |
| KdV-Burgers | traveling wave oscillatory shock for small viscosity; monotone for large viscosity |
| Benjamin-Ono soliton | u_t + 2*u*u_x + H(u_xx) = 0 with H f(x) = (1/pi) pv int f(y)/(y - x) dy: u = 2*c/(1 + c**2*(x - c*t)**2) (Lorentzian, algebraic decay) |
| Camassa-Holm peakon | u = c*e**(-abs(x - c*t)); multi-peakons u = sum p_i(t)*e**(-abs(x - q_i(t))) with Hamiltonian dynamics |
| Kadomtsev-Petviashvili | KP-II line soliton u = (c/2)*sech**2((sqrt(c)/2)*(x - c*t)); KP-I admits rational lump solutions decaying like 1/r**2 |
| **Sine-Gordon and Klein-Gordon Family** | |
| Sine-Gordon kink | u = 4*atan(exp(+-(x - v*t - x_0)/sqrt(1 - v**2))), abs(v) < 1; energy 8/sqrt(1 - v**2) |
| Sine-Gordon breather | u = 4*atan((sqrt(1 - w**2)/w)*sin(w*t)/cosh(sqrt(1 - w**2)*x)), 0 < w < 1 |
| Sine-Gordon kink-antikink | u = 4*atan(sinh(v*gamma*t)/(v*cosh(gamma*x))), gamma = 1/sqrt(1 - v**2) |
| Sine-Gordon static kink | u'' = sin u: u = 4*atan(e**x); topological charge 1 |
| phi**4 kink | phi_tt - phi_xx - phi + phi**3 = 0: kink phi = tanh(x/sqrt(2)), energy 2*sqrt(2)/3 |
| Sinh-Gordon | no kinks; u_tt - u_xx + sinh(u) = 0 |
| Klein-Gordon plane wave | u = A*cos(k*x - w*t), w = sqrt(c**2*k**2 + m**2) |
| Nonlinear Klein-Gordon: Q-balls and oscillons | long-lived localized lumps for phi**4-type potentials |
| **NLS Family** | |
| Focusing NLS bright soliton | i*psi_t + psi_xx + 2*abs(psi)**2*psi = 0: psi = eta*sech(eta*(x - 2*xi*t - x_0))*e**(i*(xi*x + (eta**2 - xi**2)*t + theta_0)) |
| NLS stationary soliton | psi = eta*sech(eta*x)*e**(i*eta**2*t) |
| Defocusing NLS black soliton | psi = rho*tanh(rho*x)*e**(-2*i*rho**2*t) |
| NLS plane waves | psi = A*e**(i*(k*x - (k**2 - 2*sigma*A**2)*t)), sigma = +1 focusing: i*psi_t + psi_xx + 2*sigma*abs(psi)**2*psi = 0 |
| Modulation (Benjamin-Feir) Instability | focusing NLS i*psi_t + psi_xx + 2*abs(psi)**2*psi = 0, plane wave amplitude A: perturbation wavenumber K grows at rate abs(K)*sqrt(4*A**2 - K**2) for abs(K) < 2*A, maximal 2*A**2 at K = sqrt(2)*A |
| Peregrine Soliton | psi = (1 - 4*(1 + 4*i*t)/(1 + 4*x**2 + 16*t**2))*e**(2*i*t): rogue wave rational solution of focusing NLS with unit background |
| Akhmediev Breather and Kuznetsov-Ma | periodic-in-x (Akhmediev) and periodic-in-t (Kuznetsov-Ma) breathers on the plane-wave background; Peregrine is the limit |
| NLS 2-soliton | bound states with breathing period for equal velocities (N-soliton formula, IST) |
| Davey-Stewartson, Zakharov-Shabat | 2D generalizations; ZS spectral problem is the Lax operator of NLS |
| Gross-Pitaevskii vortex | 2D radial: psi = f(r)*e**(i*theta), f(r) ~ r near 0, f -> 1; no closed form; healing length xi = 1/sqrt(2*g*n) |
| **Reaction-Diffusion and Front Solutions** | |
| Fisher-KPP Ablowitz-Zeppetella | u = (1 + e**(z/sqrt(6)))**(-2), z = x - 5*t/sqrt(6) for u_t = u_xx + u*(1 - u) |
| Nagumo equation u_t = u_xx + u*(1 - u)*(u - a) | front u = 1/(1 + e**(-(x - c*t)/sqrt(2))) with c = -sqrt(2)*(1/2 - a) (the stable state u = 1 invades u = 0 when a < 1/2, moving to the left) |
| Zeldovich-Frank-Kamenetskii (Combustion) | u_t = u_xx + u**2*(1 - u): exact front u = 1/(1 + e**((x - c*t)/sqrt(2))), speed c = 1/sqrt(2) |
| Burgers-Huxley u_t + u*u_x = u_xx + u*(1 - u)*(u - a) | tanh-type traveling front |
| Newell-Whitehead-Segel A_t = A_XX + A - A**3 | stationary kink A = tanh(X/sqrt(2)) |
| Sine-Gordon in Josephson junction | fluxon = kink, current-voltage steps (Fiske) |
| Hodgkin-Huxley Cable | traveling action-potential pulse; conduction speed grows with axon radius a roughly like sqrt(a) |
| FitzHugh-Nagumo Wave | u_t = u_xx + f(u) - w, w_t = eps*(u - gamma*w): fast and slow traveling pulses (Hastings, Carpenter) |
| Belousov-Zhabotinsky Waves | target patterns and spiral waves from excitable kinetics (Oregonator + diffusion) |
| Spiral Wave Rotation | Archimedean spiral far field with wavelength lambda and rotation period T; core tip dynamics |
| Turing Patterns | stripes, hexagons from instability of homogeneous state at wavenumber k_c; amplitude equations |
| Gray-Scott | u_t = D_u*Delta u - u*v**2 + F*(1 - u), v_t = D_v*Delta v + u*v**2 - (F + k)*v: spots, stripes, self-replicating pulses |
| Keller-Segel Chemotaxis | u_t = Delta u - chi*div(u*grad v), -Delta v = u - mean: finite-time blow-up in 2D if mass > 8*pi/chi |
| Lotka-Volterra Diffusion Systems | competition with diffusion: traveling wave invasion speed bound |

==================== SOLUTION METHODS: SEPARATION OF VARIABLES, TRANSFORMS, GREEN'S FUNCTIONS ====================

Solution Method Rules:

Separation of Variables: u = X(x)*T(t) in u_t = D*u_xx gives T'/(D*T) = X''/X = -lambda; spatial Sturm-Liouville problem selects lambda_n
Fourier Series Solution: expand initial data in the eigenfunctions of the spatial operator; coefficients by orthogonality
Fourier Transform Method: u^(k, t) = int u e**(-i*k*x) dx; d_x -> i*k; heat u^_t = -D*k**2*u^, wave u^_tt = -c**2*k**2*u^
Laplace Transform in Time: U(x, s) = int_0^inf e**(-s*t)*u dt; d_t -> s*U - u(x,0); converts heat and wave equations into ODEs in x
Hankel Transform: H_nu f(k) = int_0^inf f(r)*J_nu(k*r)*r dr, inverse same form; diagonalizes radial Laplacian: (d_r**2 + d_r/r - nu**2/r**2) -> -k**2
Mellin Transform: M f(s) = int_0^inf x**(s-1)*f(x) dx; converts Euler-type (scale-invariant) PDEs such as Laplace in a wedge and Black-Scholes into algebraic equations
Sine and Cosine Transforms: half-line problems with Dirichlet use sine transform, Neumann use cosine transform
Finite Fourier Transform: expansion in eigenfunctions of bounded intervals (finite sine, cosine transforms)
Method of Images: reflections of source across boundary planes enforce Dirichlet (odd) or Neumann (even) conditions on half-spaces, wedges with angle pi/n
Wedge Images: Dirichlet wedge of angle pi/n: 2*n images with alternating signs
Duhamel's Principle: inhomogeneous u_t = L u + f: u = int_0^t S(t - s) f(s) ds with S(t) the homogeneous propagator; for u_tt = L u + f: u = int_0^t W(t - s; f(s)) ds with W solving homogeneous problem with data (0, f(s))
Eigenfunction Expansion for Inhomogeneous Problems: u = sum a_n(t) phi_n(x) gives ODEs a_n' + D*lambda_n*a_n = f_n(t) (heat) or a_n'' + c**2*lambda_n*a_n = f_n (wave)
Subtraction of Steady State: inhomogeneous boundary data handled by u = v + w, w steady solution with the boundary data, v solves homogeneous BC
Non-homogeneous BC via Shifting Function: u = v + (A + (B - A)*x/L) for u(0) = A, u(L) = B
Resonance in Forced Wave Equation: forcing at an eigenfrequency produces a linearly growing response; the heat equation has no resonance (all modes decay)
Green's Function of Sturm-Liouville Operator: L G = delta; symmetric G(x, s) = G(s, x) for self-adjoint L
Green's Function Eigenfunction Expansion: G(x, y) = sum phi_n(x)*phi_n(y)/lambda_n for -Delta with Dirichlet BC
Method of Eigenfunction Expansion for Poisson: -Delta u = f: u = sum <f, phi_n>/lambda_n*phi_n
Causal Green's Function: for u_t - L u = delta(x - y)*delta(t - s), G = H(t - s)*K(x, y, t - s)
Reciprocity: G(x, y) = G(y, x) for self-adjoint problems; G(x, y; t - s) with time-reversal for adjoint problem
Characteristic Method for Quasilinear PDE: integrate the characteristic ODE system dx/dt = a, dy/dt = b, du/dt = c from data on an initial curve; the solution breaks down where the Jacobian of the characteristic map vanishes
Shock Fitting and Weak Solutions: add Rankine-Hugoniot jump along curve x = s(t) with ds/dt = [f]/[u]
Rarefaction Fan: for u_L < u_R (convex flux) solution u = (f')**(-1)(x/t) between characteristics f'(u_L) t and f'(u_R) t
Equal-Area Rule: shock position for inviscid Burgers determined by equal-area construction on multivalued profile
N-Wave: inviscid Burgers with compactly supported data at large t: u ~ (x/t) on abs(x) < sqrt(2*A*t), shocks at +-sqrt(2*A*t)
Similarity Solutions of the First Kind: u = t**(-a)*F(x/t**b) with a, b fixed by symmetry or conservation (heat kernel a = n/2, b = 1/2)
Similarity Solutions of the Second Kind: exponents determined by solvability (eigenvalue problem), not by dimensional analysis (e.g., Barenblatt filtration with absorption)
Traveling Wave Ansatz: u = U(x - c*t) reduces the PDE to an ODE in z = x - c*t; phase-plane analysis for reaction-diffusion fronts
Kirchhoff Transformation: v = int_0^u k(s) ds linearizes steady nonlinear conduction div(k(u) grad u) = 0 to Laplace's equation
Hodograph Transformation: swaps dependent and independent variables to linearize 2D steady gas dynamics and some quasilinear systems
Legendre Transformation: partial Legendre transform converts some 2D Monge-Ampere equations into linear equations
Lie Point Symmetry Reduction: find symmetries, form invariants, reduce to ODE (traveling waves from translations, similarity from scalings)
Reduction to Heat Equation: Burgers by Cole-Hopf; Black-Scholes by logarithmic change; Fokker-Planck for linear drift by Gaussian ansatz
Complex Variable Method: 2D Laplace via analytic functions u = Re f(z); conformal map to simple domains transports Dirichlet problems
Schwarz-Christoffel and Riemann Mapping: simply connected proper subdomain maps conformally to the disk; Dirichlet problem solved by Poisson integral composed with the map
Fourier Series on Disk: u(r, theta) = sum r**n*(a_n cos n*theta + b_n sin n*theta) (interior harmonic), r**(-n) (exterior)
Spherical Harmonic Expansion: u(r, theta, phi) = sum_(l,m) (A_lm*r**l + B_lm*r**(-l-1))*Y_l^m
Bessel Expansion in Cylinder: u(r, z) = sum A_k*J_0(alpha_k*r/a)*sinh(alpha_k*z/a)
Eigenfunction Orthogonality in Rectangle: sin(m*pi*x/a)*sin(n*pi*y/b) orthogonal with norm a*b/4
Integral Equation Reformulation (BIE): boundary integral equation for harmonic problems via layer potentials, reducing dimension by one

Separation of Variables Eigenfunction Table:

| domain / operator | eigenvalues and eigenfunctions |
|---|---|
| **Rectangle and Box (Dirichlet -Delta phi = lambda phi)** | |
| Interval [0, L] | lambda_n = (n*pi/L)**2, phi_n = sin(n*pi*x/L), n >= 1 |
| Rectangle [0,a] x [0,b] | lambda_mn = pi**2*(m**2/a**2 + n**2/b**2), phi_mn = sin(m*pi*x/a)*sin(n*pi*y/b), m, n >= 1 |
| Box [0,a] x [0,b] x [0,c] | lambda = pi**2*(l**2/a**2 + m**2/b**2 + n**2/c**2), product of sines |
| Square [0, pi]**2 | lambda = m**2 + n**2; multiplicities r_2-type: lambda = 5 (m, n) = (1,2), (2,1) double; lambda = 50 has multiplicity 3 ((1,7), (7,1), (5,5)) |
| Rectangle Neumann | lambda_mn = pi**2*(m**2/a**2 + n**2/b**2), phi = cos(m*pi*x/a)*cos(n*pi*y/b), m, n >= 0, lowest lambda = 0 (constant) |
| Rectangle periodic (torus) | lambda = (2*pi)**2*(m**2/a**2 + n**2/b**2), exponentials e**(2*pi*i*(m*x/a + n*y/b)), m, n in Z |
| **Disk (radius a)** | |
| Dirichlet disk | lambda_(m,k) = (j_(m,k)/a)**2, phi = J_m(j_(m,k)*r/a)*(cos(m*theta), sin(m*theta)); m = 0 simple, m >= 1 double |
| Dirichlet disk lowest | lambda_1 = (2.4048/a)**2 (m = 0), next (3.8317/a)**2 (m = 1, double), (5.1356/a)**2 (m = 2, double), (5.5201/a)**2 (m = 0, k = 2) |
| Neumann disk | lambda = (j'_(m,k)/a)**2 with J_m'(j') = 0; lowest nonzero (1.8412/a)**2 (m = 1), then (3.0542/a)**2 (m = 2), (3.8317/a)**2 (m = 0) |
| Zeros of Bessel functions | j_(0,k): 2.4048, 5.5201, 8.6537, 11.7915; j_(1,k): 3.8317, 7.0156, 10.1735; j_(2,k): 5.1356, 8.4172; j_(3,1) = 6.3802 |
| Zeros of J_nu' | j'_(1,1) = 1.8412, j'_(2,1) = 3.0542, j'_(0,1) = 3.8317 |
| Annulus a < r < b | eigenvalues from J_m(k*a)*Y_m(k*b) - J_m(k*b)*Y_m(k*a) = 0 (Dirichlet) |
| Sector of angle alpha (radius a) | phi = J_(n*pi/alpha)(j*r/a)*sin(n*pi*theta/alpha), eigenvalues (j_(n*pi/alpha,k)/a)**2 |
| Half-disk | sector with alpha = pi: orders n = 1, 2, ... |
| **Ball and Sphere** | |
| Dirichlet ball radius a (3D) | lambda = (z_(l,k)/a)**2 with z_(l,k) = zeros of spherical Bessel j_l, i.e. zeros of J_(l + 1/2); phi = j_l(z*r/a)*Y_l^m, degeneracy 2*l + 1 |
| Ball l = 0 | lambda = (n*pi/a)**2, phi = sin(n*pi*r/a)/r |
| Lowest Dirichlet eigenvalue ball | lambda_1 = (pi/a)**2 in 3D; (2.4048/a)**2 in 2D; Faber-Krahn minimizer |
| Sphere S**2 | -Delta_S Y = l*(l + 1)*Y, l = 0, 1, ...; multiplicity 2*l + 1; Y_l^m |
| Sphere S**n | eigenvalues l*(l + n - 1), multiplicity (2*l + n - 1)*(l + n - 2)!/(l!*(n - 1)!) |
| Circle S**1 | eigenvalues m**2, eigenfunctions e**(i*m*theta) (multiplicity 2 for m >= 1) |
| Torus T**2 = R**2/(2*pi*Z)**2 | eigenvalues m**2 + n**2, e**(i*(m*x + n*y)) |
| **Cylinder and Other Domains** | |
| Solid cylinder radius a, height L (Dirichlet) | lambda = (j_(m,k)/a)**2 + (n*pi/L)**2, phi = J_m(j_(m,k)*r/a)*(cos, sin)(m*theta)*sin(n*pi*z/L) |
| Equilateral triangle side s (Dirichlet) | lambda = (16*pi**2/(9*s**2))*(m**2 + m*n + n**2), m, n >= 1; lowest 16*pi**2/(3*s**2) |
| Right isosceles triangle legs a | lambda = (pi**2/a**2)*(m**2 + n**2), m > n >= 1 (half of square modes antisymmetric about the diagonal) |
| Ellipse | Mathieu functions in elliptic coordinates (Dirichlet): radial Mathieu equation Ce, Se |
| Parabolic cylinder coordinates | separation gives Weber equation; used for harmonic oscillator and parabolic geometry |
| Separable coordinate systems in R**3 | Helmholtz equation separates in 11 orthogonal coordinate systems (Eisenhart): Cartesian, circular cylindrical, elliptic cylindrical, parabolic cylindrical, spherical, prolate spheroidal, oblate spheroidal, parabolic, conical, ellipsoidal, paraboloidal |
| Helmholtz in spherical coordinates | u = (A*j_l(k*r) + B*y_l(k*r))*Y_l^m(theta, phi) |
| Helmholtz in cylindrical coordinates | u = (A*J_m(k_r*r) + B*Y_m(k_r*r))*e**(i*m*theta)*e**(i*k_z*z), k_r**2 + k_z**2 = k**2 |
| Laplace in spherical coordinates (axisymmetric) | u = sum (A_l*r**l + B_l*r**(-l-1))*P_l(cos theta) |
| Laplace in cylindrical (axisymmetric) | u = (A*I_0(k*r) + B*K_0(k*r))*(cos k*z, sin k*z) or J_0(k*r)*(e**(k*z), e**(-k*z)) |
| Laplace in polar (2D) | u = (A + B*ln r) + sum (c_n*r**n + d_n*r**(-n))*(cos n*theta, sin n*theta) |
| Laplace in wedge 0 < theta < alpha | u = r**(n*pi/alpha)*sin(n*pi*theta/alpha); corner singularity r**(pi/alpha) (alpha > pi: reentrant corner singular gradient) |
| Heat on sphere (radial) | u = (1/r)*sum b_n*sin(n*pi*r/a)*e**(-D*(n*pi/a)**2*t) |
| Wave on sphere: vibration of sphere surface (S**2) | frequencies w_l = c*sqrt(l*(l + 1))/R |
| Charged conducting sphere in uniform field E_0 | phi = -E_0*(r - a**3/r**2)*cos(theta) |
| Dielectric sphere in uniform field | inside uniform field 3*E_0/(eps_r + 2) (eps_r relative permittivity) |
| Point charge near grounded plane | phi = (q/(4*pi*eps_0))*(1/abs(x - y) - 1/abs(x - y*)) |
| Point charge and grounded sphere radius a at distance d from center | image charge -q*a/d at distance a**2/d from center |
| Conducting sphere capacitance | C = 4*pi*eps_0*a; disk capacitance 8*eps_0*a |

Transform Pairs for PDE Table:

| transform | standard results |
|---|---|
| Fourier transform of Gaussian | e**(-a*x**2) <-> sqrt(pi/a)*e**(-k**2/(4*a)) |
| Fourier transform of heat kernel | Phi(x, t) <-> e**(-D*k**2*t) |
| Fourier transform of wave kernel 1D | (1/(2c))*H(c*t - abs(x)) <-> sin(c*k*t)/(c*k) |
| Fourier transform of Poisson kernel half-plane | y/(pi*(x**2 + y**2)) <-> e**(-abs(k)*y) |
| Fourier transform of 1/abs(x) in 3D | 4*pi/abs(k)**2 |
| Fourier transform of e**(-m*r)/(4*pi*r) in 3D | 1/(k**2 + m**2) |
| Fourier transform of Newtonian kernel in 2D | -(1/(2*pi))*ln r <-> 1/abs(k)**2 (up to distribution regularization) |
| Fourier transform of sech | sech(x) <-> pi*sech(pi*k/2) |
| Fourier transform of sech**2 | sech**2(x) <-> pi*k/sinh(pi*k/2) |
| Hankel transform of Gaussian (order 0) | e**(-a*r**2) <-> (1/(2*a))*e**(-k**2/(4*a)) |
| Hankel transform of e**(-a*r)/r (order 0) | 1/sqrt(a**2 + k**2) |
| Hankel transform of e**(-a*r) (order 0) | a/(a**2 + k**2)**(3/2) |
| Hankel transform of a ring delta (order 0) | delta(r - R)/r <-> J_0(k*R) |
| Laplace transform in time of heat kernel | L{Phi(x, t)} = e**(-abs(x)*sqrt(s/D))/(2*sqrt(D*s)) |
| Laplace transform of erfc(x/(2*sqrt(D*t))) | e**(-x*sqrt(s/D))/s |
| Laplace transform of 1D wave kernel | (1/(2c))*e**(-abs(x)*s/c)/s |
| Laplace transform of 1/sqrt(pi*t)*e**(-a**2/(4*t)) | e**(-a*sqrt(s))/sqrt(s) |
| Laplace transform of a/(2*sqrt(pi*t**3))*e**(-a**2/(4*t)) | e**(-a*sqrt(s)) |
| Mellin transform of e**(-x) | Gamma(s) |
| Mellin transform of 1/(1 + x) | pi/sin(pi*s), 0 < Re(s) < 1 |
| Mellin transform of (1 + x)**(-a) | Gamma(s)*Gamma(a - s)/Gamma(a), 0 < Re(s) < a |
| Mellin convolution | M{f * g} = M f * M g for multiplicative convolution (f * g)(x) = int f(x/y) g(y) dy/y |
| Dispersion relation from Fourier-Laplace | plane wave e**(i*(k*x - w*t)): w(k) from symbol; w real iff dispersive-conservative |
| Fourier multiplier solution of u_t = i*P(D)u | u^(k, t) = e**(i*P(k)*t)*g^(k): Schrodinger P = -k**2, Airy P = k**3 (linear KdV u_t + u_xxx = 0 -> w = -k**3) |
| Airy kernel solution of u_t + u_xxx = 0 | u(x, t) = (3*t)**(-1/3)*int Ai((x - y)/(3*t)**(1/3))*g(y) dy |
| Poisson summation for periodic heat kernel | sum_n Phi(x + n*L, t) = (1/L)*sum_k e**(-D*(2*pi*k/L)**2*t)*e**(2*pi*i*k*x/L) (Jacobi theta identity) |
| Jacobi Theta Function | theta_3(0, q) = sum q**(n**2); theta_3(0, e**(-pi*s)) = s**(-1/2)*theta_3(0, e**(-pi/s)) |

==================== QUALITATIVE THEORY, FUNCTIONAL ANALYSIS, SPECTRAL THEORY AND REGULARITY ====================

Functional Analytic and Qualitative Rules:

Sobolev Space W^(k,p)(Omega): functions with weak derivatives up to order k in L**p; H**k = W^(k,2); norm (sum_(abs(alpha) <= k) norm(D**alpha u)_p**p)**(1/p)
H_0**1(Omega): closure of C_c**inf(Omega) in H**1; functions vanishing on the boundary in the trace sense
Weak Derivative Definition: v = D**alpha u weakly iff int u*D**alpha phi = (-1)**abs(alpha) int v*phi for all test functions phi in C_c**inf
Sobolev Embedding (subcritical): kp < n => W^(k,p) in L**q for p <= q <= p* = n*p/(n - k*p) (continuous), compact for q < p*
Morrey Embedding: p > n => W^(1,p) in C^(0, 1 - n/p) (Holder); kp > n => W^(k,p) in C^(k - ceil(n/p), alpha)
Gagliardo-Nirenberg-Sobolev Inequality: norm(u)_(L**(n/(n-1))) <= C*norm(grad u)_(L**1) for u in C_c**1(R**n), n >= 2; for 1 <= p < n: norm(u)_(p*) <= C*norm(grad u)_p
Sobolev Constant (Talenti): sharp norm(u)_(2*) <= S_n*norm(grad u)_2 with S_n**2 = (1/(pi*n*(n - 2)))*(Gamma(n)/Gamma(n/2))**(2/n), 2* = 2*n/(n - 2), n >= 3
Rellich-Kondrachov Compactness: bounded Omega with Lipschitz boundary: W^(1,p) -> L**q compact for q < p*; H**1 -> L**2 compact
Poincare Inequality: norm(u - mean(u))_(L**p) <= C*diam(Omega)*norm(grad u)_p on convex Omega; for u in H_0**1: norm(u)_2 <= norm(grad u)_2/sqrt(lambda_1)
Optimal Poincare Constant (convex, Payne-Weinberger): norm(u - mean)_2 <= (diam/pi)*norm(grad u)_2
Friedrichs Inequality: u in H_0**1(Omega): norm(u)_2 <= C*norm(grad u)_2 with C depending on width in one direction
Hardy Inequality: int abs(u)**2/abs(x)**2 <= (4/(n - 2)**2) int abs(grad u)**2 (n >= 3); 1D: int_0^inf (u/x)**2 <= 4 int u'**2
Trace Theorem: Omega Lipschitz, 1 <= p < inf: trace operator T: W^(1,p)(Omega) -> L**p(boundary) bounded; T: H**1 -> H**(1/2)(boundary) onto
Extension Theorem: Lipschitz domain: bounded linear extension operator W^(k,p)(Omega) -> W^(k,p)(R**n) (Stein)
Meyers-Serrin Theorem: C**inf(Omega) intersect W^(k,p)(Omega) is dense in W^(k,p)(Omega)
Fourier Characterization: H**s(R**n) = {u: (1 + abs(xi)**2)**(s/2)*u^ in L**2}; Sobolev embedding H**s in C**0 iff s > n/2
Dual Space H**(-1): dual of H_0**1; delta in H**(-s) for s > n/2
Lax-Milgram Theorem: bounded coercive bilinear form B on Hilbert space H and f in H* => unique u with B(u, v) = f(v) for all v and norm(u) <= norm(f)/alpha
Weak Formulation of Poisson: u in H_0**1: int grad u . grad v = int f*v for all v in H_0**1; unique by Riesz for f in H**(-1)
Galerkin Method: restrict to finite-dimensional V_h subset V: B(u_h, v_h) = f(v_h); Cea's lemma norm(u - u_h) <= (M/alpha)*inf_(v_h) norm(u - v_h)
Cea's Lemma: error of Galerkin solution is quasi-optimal with constant M/alpha (continuity over coercivity); symmetric case sqrt(M/alpha)
Aubin-Nitsche Duality: L**2 error of FEM O(h**(k+1)) for H**1 error O(h**k) with elliptic regularity
Babuska-Lax-Milgram (Inf-Sup): bilinear B with inf_u sup_v B(u, v)/(norm(u) norm(v)) >= beta > 0 and nondegeneracy => well-posed; basis for mixed methods (Stokes: LBB condition)
Ladyzhenskaya-Babuska-Brezzi (LBB) Condition: inf_q sup_v b(v, q)/(norm(v) norm(q)) >= beta; required for stable mixed discretizations of Stokes
Fredholm Alternative (PDE): for compact K, (I - K)u = f solvable iff f orthogonal to ker(I - K*); for -Delta u - lambda u = f with Dirichlet BC: unique solution iff lambda not an eigenvalue, otherwise solvable iff f orthogonal to eigenspace
Dirichlet Eigenvalue Problem: -Delta u = lambda u in Omega, u = 0 on boundary: 0 < lambda_1 < lambda_2 <= ... -> inf, eigenfunctions orthonormal basis of L**2, lambda_1 simple with positive eigenfunction
Rayleigh-Ritz Principle: lambda_1 = min_(u in H_0**1) int abs(grad u)**2/int u**2; lambda_k = min over k-dimensional subspaces of max Rayleigh quotient (Courant-Fischer)
Weyl's Law: N(lambda) = #{lambda_k <= lambda} ~ omega_n*vol(Omega)*lambda**(n/2)/(2*pi)**n, so lambda_k ~ 4*pi**2*(k/(omega_n*vol(Omega)))**(2/n)
Weyl Law Second Term (Ivrii): N(lambda) = (omega_n*vol/(2*pi)**n)*lambda**(n/2) -+ (omega_(n-1)*area(boundary)/(4*(2*pi)**(n-1)))*lambda**((n-1)/2) + o(lambda**((n-1)/2)), minus Dirichlet, plus Neumann
Faber-Krahn Inequality: among domains of given volume the ball minimizes the first Dirichlet eigenvalue: lambda_1(Omega) >= lambda_1(Omega*) with equality iff ball
Krahn-Szego Inequality: among domains of given volume the union of two equal balls minimizes lambda_2 (Dirichlet)
Payne-Polya-Weinberger Conjecture (Ashbaugh-Benguria): lambda_2/lambda_1 <= (lambda_2/lambda_1)(ball) for Dirichlet; for the disk the ratio is (j_(1,1)/j_(0,1))**2 = 2.539
Szego-Weinberger Inequality: among domains of given volume the ball maximizes the first nonzero Neumann eigenvalue mu_1
Cheeger Inequality: lambda_1 >= h**2/4 with h = inf area(boundary of A)/vol(A) (Cheeger constant)
Hearing the Shape of a Drum: Weyl asymptotics determine area and perimeter; Kac's question answered negatively (Gordon-Webb-Wolpert isospectral nonisometric planar domains)
Heat Trace Expansion: sum e**(-lambda_k*t) ~ (4*pi*t)**(-n/2)*(vol + (sqrt(pi*t)/2)*(-area_boundary) + ...) as t -> 0 (Dirichlet minus sign; Minakshisundaram-Pleijel)
Nodal Domain Theorem (Courant): k-th eigenfunction has at most k nodal domains; first eigenfunction does not change sign
Eigenvalue Bounds on Domain Monotonicity: Omega_1 subset Omega_2 => lambda_k(Omega_1) >= lambda_k(Omega_2) (Dirichlet)
Eigenvalues of Dirichlet Disk/Square Comparison: for unit area square lambda_1 = 2*pi**2 = 19.74; unit area disk lambda_1 = pi*j_(0,1)**2 = 18.17
Dirichlet-Neumann Bracketing: lambda_k^N <= lambda_k^D, used for Weyl law proofs via cubes
Semigroup Theory: C_0-semigroup T(t) on Banach space with generator A = lim_(h->0+) (T(h) - I)/h; norm(T(t)) <= M*e**(w*t); u' = A u, u(0) = u_0 => u = T(t) u_0
Hille-Yosida Theorem: closed densely defined A generates a contraction semigroup iff (0, inf) in resolvent set and norm((lambda - A)**(-1)) <= 1/lambda for lambda > 0
Lumer-Phillips Theorem: A dissipative (Re <Au, u> <= 0) with range(lambda - A) = X for some lambda > 0 generates a contraction semigroup
Stone's Theorem: A skew-adjoint iff A generates a strongly continuous unitary group e**(t*A); Schrodinger e**(-i*t*H) with H self-adjoint
Analytic Semigroups: Laplacian with Dirichlet BC generates an analytic contraction semigroup on L**p, 1 <= p < inf (smoothing)
Trotter Product Formula: e**(t*(A + B)) = lim (e**(t*A/n)*e**(t*B/n))**n (strong sense), basis for operator splitting
Sectorial Operators and Maximal Regularity: u' = A u + f in L**p(0, T; X) with A sectorial: solution norm bounded by norm(f) for Hilbert X (De Simon)
Mild vs Classical Solutions: u(t) = T(t) u_0 + int_0^t T(t - s) f(s) ds is a mild solution; classical if u_0 in D(A) and f regular
Lax Equivalence for Evolution PDEs: consistent finite-difference scheme for a well-posed linear IVP converges iff stable
Elliptic Regularity (H**2): Delta u = f in L**2, u in H_0**1, Omega convex or C**(1,1) => u in H**2 with norm(u)_(H**2) <= C*norm(f)_2
Elliptic Regularity (Interior): L u = f in H**k_loc => u in H**(k+2)_loc; coefficient smoothness required; elliptic regularity => C**inf for C**inf data
Schauder Estimates: L u = f with Holder coefficients: norm(u)_(C**(2, alpha)) <= C*(norm(f)_(C**alpha) + norm(u)_(C**0)) (interior and boundary versions)
Calderon-Zygmund L^p Estimates: norm(D**2 u)_p <= C*norm(Delta u)_p for 1 < p < inf (fails for p = 1, inf)
Agmon-Douglis-Nirenberg: L^p and Schauder estimates for elliptic systems up to the boundary
Harnack Chain: positive harmonic functions comparable on compact subsets of connected domains: sup_K u <= C(K, Omega) inf_K u
Liouville Theorem for Elliptic Systems: bounded entire solutions constant under ellipticity (scalar case); fails for some systems
Unique Continuation (Carleman): solution of Delta u = 0 vanishing on an open set vanishes identically (real analyticity); for Delta u = V*u with bounded V: weak and strong unique continuation (Aronszajn)
Aronszajn-Cordes: nontrivial solutions of abs(Delta u) <= C*(abs(u) + abs(grad u)) cannot vanish to infinite order at a point
Boundary Regularity: C**(1,alpha) domains yield C**(1,alpha) up to boundary; corners of angle alpha give u ~ r**(pi/alpha)
Singular Behavior at Reentrant Corner: Laplace in domain with interior angle omega > pi: u ~ r**(pi/omega)*sin(pi*theta/omega) so u not in H**2 (e.g. L-shape, omega = 3*pi/2, exponent 2/3)
Elliptic Maximum Principle with Zeroth Order: L u = a_ij u_ij + b_i u_i + c*u with c <= 0: sup u <= sup boundary u^+ for L u >= 0
Alexandrov-Bakelman-Pucci Estimate: L u >= f with c <= 0 in bounded Omega: sup u <= sup_(boundary) u^+ + C*diam(Omega)*norm(f^-)_(L**n)
Krylov-Safonov Harnack: nondivergence-form uniformly elliptic equations with measurable coefficients satisfy Harnack inequality and Holder regularity
Evans-Krylov Theorem: C**(2, alpha) regularity for concave fully nonlinear uniformly elliptic equations F(D**2 u) = 0
Caffarelli Theory: regularity for Monge-Ampere strictly convex solutions and fully nonlinear equations; obstacle problem free boundary regularity
Obstacle Problem: min over K = {v >= psi} of (1/2) int abs(grad v)**2 - int f*v; variational inequality; solution C**(1,1); free boundary regular except cusp/singular points (Caffarelli)
Variational Inequality (Stampacchia): B(u, v - u) >= f(v - u) for all v in closed convex K => unique u (Lions-Stampacchia theorem)
Euler-Lagrange Equation: minimizer of int F(x, u, grad u) dx satisfies -div(F_p) + F_u = 0
Direct Method of Calculus of Variations: coercive weakly lower semicontinuous functional on reflexive Banach space attains its minimum; convex F in p gives weak lower semicontinuity
Mountain Pass Theorem (Ambrosetti-Rabinowitz): coercive-type geometry plus Palais-Smale gives a critical point of positive energy level; semilinear elliptic existence
Moser-Trudinger Inequality: n = 2: sup over norm(grad u)_2 <= 1 of int e**(4*pi*u**2) < inf for u in H_0**1(Omega)
Bernstein Theorem: entire minimal graphs in R**(n+1) are hyperplanes for n <= 7; counterexamples exist for n >= 8 (Bombieri-De Giorgi-Giusti)
Ginzburg-Landau Energy Gamma-Limit: vortices with energy pi*abs(d)*ln(1/eps)
Energy Estimates (Hyperbolic): d/dt E(t) <= C*E(t) => E(t) <= E(0)*e**(C*t) (Gronwall) gives uniqueness and continuous dependence
Energy Method for Parabolic: d/dt (1/2) norm(u)_2**2 + int abs(grad u)**2 = int f*u <= ... => bounds in L**inf_t L**2 cap L**2_t H**1
Aubin-Lions Lemma: bounded in L**2_t H**1 with time derivative bounded in L**2_t H**(-1) => compact in L**2_t L**2; key for existence by Galerkin
Galerkin Existence Proof Scheme: finite-dimensional ODE approximations, a priori estimates, weak limit, identify nonlinear terms by compactness
Finite Speed of Propagation (Energy Proof): E(t; B(x_0, R - c*t)) nonincreasing
Decay of Solutions: heat kernel norm(u(t))_inf <= (4*pi*D*t)**(-n/2)*norm(g)_1; Strichartz for dispersive; Morawetz estimates for local decay
Conservation Laws and Entropy: d/dt int eta(u) dx <= 0 for convex entropy eta of scalar conservation law (Kruzhkov); dissipation at shocks
Hamilton-Jacobi Viscosity Solutions: u continuous with u - phi local max => phi_t + H(grad phi) <= 0 (sub), min => >= 0 (super); comparison and uniqueness (Crandall-Lions)
Free Wave Sobolev Conservation: norm(u(t))_(H**s) + norm(u_t(t))_(H**(s-1)) is conserved (equivalent norm) for the free wave equation
Besov and Triebel-Lizorkin Spaces: refinement scales of function spaces; Littlewood-Paley decomposition used in nonlinear estimates
Kato-Ponce Commutator Estimate: norm(J**s(f*g) - f*J**s g)_p <= C*(norm(grad f)_inf*norm(J**(s-1) g)_p + norm(J**s f)_p*norm(g)_inf); used for quasilinear hyperbolic well-posedness
Moser Calculus Inequality: norm(F(u))_(H**s) <= C(norm(u)_inf)*norm(u)_(H**s) for smooth F with F(0) = 0
Leray Projection: P = I - grad Delta**(-1) div projects onto divergence-free fields; Navier-Stokes u_t = nu*Delta u - P(u . grad u)
Hodge Decomposition: L**2 vector fields = gradient + divergence-free (tangential); Helmholtz-Weyl decomposition
De Rham Theorem (PDE form): vector field is a gradient iff curl-free on simply connected domain; weak form int f . phi = 0 for all div-free phi => f = grad p
Bogovskii Operator: right inverse of div: H_0**1 solution of div v = f for int f = 0, bounded Omega Lipschitz, norm(grad v)_p <= C*norm(f)_p
Korn Inequality: norm(grad u)_2**2 <= C*(norm(eps(u))_2**2 + norm(u)_2**2) for symmetric gradient eps; coercivity of elasticity
Saint-Venant Principle: self-equilibrated load effects decay exponentially from the loaded region (elliptic decay estimate)

==================== NUMERICAL PDE, STOCHASTIC PDE AND PDE IN MACHINE LEARNING ====================

Numerical PDE Rules:

Finite Difference Basics: D_+ u = (u_(j+1) - u_j)/h (order 1), D_- u (order 1), D_0 u = (u_(j+1) - u_(j-1))/(2h) (order 2)
Second Derivative Stencil: u'' ~ (u_(j+1) - 2*u_j + u_(j-1))/h**2, order 2, truncation error (h**2/12)*u''''
Fourth-Order Second Derivative: u'' ~ (-u_(j+2) + 16*u_(j+1) - 30*u_j + 16*u_(j-1) - u_(j-2))/(12*h**2), order 4
Fourth-Order First Derivative: u' ~ (-u_(j+2) + 8*u_(j+1) - 8*u_(j-1) + u_(j-2))/(12*h), order 4
One-Sided Second-Order Derivative: u' ~ (-3*u_j + 4*u_(j+1) - u_(j+2))/(2*h)
Five-Point Laplacian: Delta u ~ (u_(i+1,j) + u_(i-1,j) + u_(i,j+1) + u_(i,j-1) - 4*u_(i,j))/h**2, order 2; truncation (h**2/12)*(u_xxxx + u_yyyy)
Nine-Point Laplacian: (4*(neighbors N,S,E,W) + (diagonals) - 20*u)/(6*h**2); order 4 for harmonic problems with corrected right-hand side f + (h**2/12)*Delta f
Biharmonic 13-Point Stencil: Delta**2 u ~ (20*u_0 - 8*(N + S + E + W) + 2*(NE + NW + SE + SW) + (NN + SS + EE + WW))/h**4
Discrete Maximum Principle: five-point scheme for Poisson satisfies max principle; error O(h**2)
Eigenvalues of 1D Discrete Laplacian: tridiagonal (-1, 2, -1)/h**2 on N interior points: lambda_k = (4/h**2)*sin**2(k*pi*h/2), k = 1..N, h = 1/(N + 1); eigenvectors sin(k*pi*j*h)
Condition Number of Discrete Laplacian: kappa ~ 4/(pi*h)**2 = O(h**-2)
FTCS for Heat: u_j^(n+1) = u_j^n + r*(u_(j+1)^n - 2*u_j^n + u_(j-1)^n), r = D*dt/h**2; stable iff r <= 1/2; order O(dt) + O(h**2)
von Neumann Stability: substitute u_j^n = G**n*e**(i*k*j*h); stable if abs(G) <= 1 for all k (constant coefficients)
FTCS Amplification Factor: G = 1 - 4*r*sin**2(k*h/2)
BTCS (Implicit Euler) for Heat: (1 + 2*r)*u_j^(n+1) - r*(u_(j+1)^(n+1) + u_(j-1)^(n+1)) = u_j^n; G = 1/(1 + 4*r*sin**2(k*h/2)); unconditionally stable, O(dt) + O(h**2)
Crank-Nicolson for Heat: (I - (r/2)*L)u^(n+1) = (I + (r/2)*L)u^n; G = (1 - 2*r*sin**2(k*h/2))/(1 + 2*r*sin**2(k*h/2)); unconditionally stable, O(dt**2) + O(h**2); may oscillate for large r
Richardson Scheme: leapfrog in time for heat equation, unconditionally unstable
DuFort-Frankel Scheme: explicit unconditionally stable but inconsistent unless dt/h -> 0
theta-Method: u^(n+1) - u^n = r*(theta*L u^(n+1) + (1 - theta)*L u^n); stable for theta >= 1/2 unconditionally, theta < 1/2 needs r <= 1/(2*(1 - 2*theta))
ADI (Peaceman-Rachford) for 2D Heat: half step implicit in x, explicit in y, then swap; unconditionally stable, second order
Douglas-Gunn and Fractional-Step: splitting methods with factorized tridiagonal solves in each direction
Method of Lines: discretize space to get ODE system u' = A_h u; apply an ODE integrator; stability requires h*lambda(A_h) in the stability region
Upwind Scheme for u_t + a*u_x = 0 (a > 0): u_j^(n+1) = u_j^n - nu*(u_j^n - u_(j-1)^n), nu = a*dt/h; stable iff 0 <= nu <= 1; first order; modified equation u_t + a*u_x = (a*h/2)*(1 - nu)*u_xx (numerical diffusion)
Lax-Friedrichs Scheme: u_j^(n+1) = (u_(j+1)^n + u_(j-1)^n)/2 - (nu/2)*(u_(j+1)^n - u_(j-1)^n); stable iff abs(nu) <= 1; first order; G = cos(theta) - i*nu*sin(theta); dissipative
Lax-Wendroff Scheme: u_j^(n+1) = u_j^n - (nu/2)*(u_(j+1) - u_(j-1)) + (nu**2/2)*(u_(j+1) - 2*u_j + u_(j-1)); second order; stable iff abs(nu) <= 1; dispersive oscillations near discontinuities
Lax-Wendroff Amplification: G = 1 - 2*nu**2*sin**2(theta/2) - i*nu*sin(theta); abs(G)**2 = 1 - 4*nu**2*(1 - nu**2)*sin**4(theta/2)
Leapfrog for Advection: u_j^(n+1) = u_j^(n-1) - nu*(u_(j+1)^n - u_(j-1)^n); second order, stable for abs(nu) <= 1, non-dissipative, computational mode
Beam-Warming Scheme: second-order one-sided upwind (a > 0): involves u_(j-2), u_(j-1), u_j
Courant-Friedrichs-Lewy (CFL) Condition: numerical domain of dependence must contain the physical one: abs(a)*dt/h <= 1 for explicit schemes of u_t + a*u_x = 0
CFL for Wave Equation: c*dt/h <= 1 (1D), c*dt/h <= 1/sqrt(n) in n dimensions for standard leapfrog scheme
Leapfrog Wave Scheme: u_j^(n+1) = 2*u_j^n - u_j^(n-1) + nu**2*(u_(j+1)^n - 2*u_j^n + u_(j-1)^n); exact at nu = 1 in 1D; second order
Numerical Dispersion Relation (Wave Leapfrog): sin(w*dt/2) = nu*sin(k*h/2); phase error ~ (k*h)**2*(1 - nu**2)/24
Godunov Scheme: u_j^(n+1) = u_j^n - (dt/h)*(F(u_j^n, u_(j+1)^n) - F(u_(j-1)^n, u_j^n)) with F from exact Riemann solution; first order, monotone, entropy satisfying
Godunov Flux for Convex Scalar Flux: F(u_l, u_r) = min_(u in [u_l, u_r]) f(u) if u_l <= u_r, max_(u in [u_r, u_l]) f(u) if u_l > u_r
Roe Flux: F = (f(u_l) + f(u_r))/2 - (1/2)*abs(A_roe)*(u_r - u_l)
HLL Flux: F = (s_R*f_L - s_L*f_R + s_L*s_R*(u_R - u_L))/(s_R - s_L) for s_L < 0 < s_R
Lax-Friedrichs Flux: F = (f_L + f_R)/2 - (h/(2*dt))*(u_R - u_L); Rusanov: local maximal speed
Engquist-Osher Flux: upwind-type flux F = f(0) + int_0^(u_l) max(f', 0) + int_0^(u_r) min(f', 0)
Monotone Schemes: u_j^(n+1) = H(u_(j-1), u_j, u_(j+1)) nondecreasing in each argument => TVD, L**1-contraction, converge to entropy solution, at most first order (Godunov)
Harten TVD Condition: total variation nonincreasing; Godunov theorem: linear monotone/TVD schemes are at most first order
Flux Limiters and MUSCL: second-order TVD via slope limiters minmod, van Leer, superbee: psi(r) = max(0, min(1, r)) (minmod)
WENO Reconstruction: weighted essentially non-oscillatory, fifth order in smooth regions; nonlinear weights from smoothness indicators
Conservative Schemes (Lax-Wendroff Theorem): conservative consistent scheme with converging solutions converges to a weak solution
Modified Equation Analysis: truncation terms of the scheme give the PDE actually solved; even-order terms dissipate, odd-order disperse
Numerical Viscosity of Upwind: nu_num = a*h*(1 - nu)/2
Spectral Method (Fourier): derivative via multiplication by i*k in Fourier space; error decays faster than any power for analytic periodic functions (spectral accuracy); aliasing removed by 2/3 dealiasing rule
Chebyshev Collocation: nodes x_j = cos(pi*j/N); differentiation matrix D_ij = (c_i/c_j)*(-1)**(i+j)/(x_i - x_j) (i != j), D_ii = -x_i/(2*(1 - x_i**2)) (interior), D_00 = (2*N**2 + 1)/6, D_NN = -(2*N**2 + 1)/6
Pseudospectral Method: nonlinear terms evaluated in physical space, derivatives in spectral space; split-step Fourier for NLS: apply e**(-i*k**2*dt/2) in Fourier, nonlinear phase in physical space
Split-Step Fourier for NLS: Strang splitting second order
Gibbs Phenomenon: Fourier partial sums overshoot jump by about 8.95% of the jump (0.0895*jump)
Finite Element Method: weak form on piecewise polynomial space V_h; stiffness matrix K_ij = int grad phi_i . grad phi_j, load b_i = int f*phi_i
1D Linear Elements: stiffness (1/h)*[[1, -1], [-1, 1]] per element, mass (h/6)*[[2, 1], [1, 2]]; assembled stiffness tridiag (-1, 2, -1)/h, mass tridiag (1, 4, 1)*h/6
Linear Triangle Element Stiffness: K^e_ij = (b_i*b_j + c_i*c_j)/(4*A_e) with b_i = y_j - y_k, c_i = x_k - x_j; mass (A_e/12)*[[2,1,1],[1,2,1],[1,1,2]]
FEM Error Estimates: P_k elements: norm(u - u_h)_(H**1) <= C*h**k*abs(u)_(H**(k+1)), norm(u - u_h)_(L**2) <= C*h**(k+1)*abs(u)_(H**(k+1))
Superconvergence and Recovery: gradient recovery (Zienkiewicz-Zhu) gives O(h**(k+1)) at special points
A Posteriori Error Estimators: residual estimator eta_T**2 = h_T**2*norm(f + Delta u_h)_T**2 + sum h_E*norm([d u_h/dn])_E**2; basis for adaptive mesh refinement
Inverse Estimate and CFL for DG: norm(grad v_h) <= C*h**(-1)*norm(v_h); explicit DG time step restricted by dt ~ h/(2*k + 1)
Mass Lumping: row-sum diagonal mass matrix for explicit time stepping
Newmark-beta Method: structural dynamics integrator; beta = 1/4, gamma = 1/2 average acceleration is unconditionally stable second order
Finite Volume Method: cell averages u_i, d/dt u_i = -(F_(i+1/2) - F_(i-1/2))/h conservative; discrete conservation exact
Discontinuous Galerkin (DG): piecewise polynomial space with numerical fluxes at interfaces; for u_t + f(u)_x = 0 the semidiscrete scheme with upwind flux is stable (L**2); order k + 1/2 to k + 1 accuracy; RK-DG time stepping
Multigrid V-Cycle: smooth (Gauss-Seidel/Jacobi damped) then restrict residual, solve coarse, prolongate correction; convergence factor independent of h, cost O(N)
Jacobi Iteration for Poisson: spectral radius rho = cos(pi*h) (1D, 2D unit square), slow O(h**-2) iterations; Gauss-Seidel rho = cos**2(pi*h); SOR optimal omega = 2/(1 + sin(pi*h)), rho = omega - 1
Conjugate Gradient: iterations ~ sqrt(kappa) = O(h**-1) for Poisson; preconditioning by multigrid or incomplete Cholesky reduces
Fast Poisson Solver: FFT/DST diagonalization of discrete Laplacian on rectangles; O(N log N)
Operator Splitting: Lie e**(dt*B)*e**(dt*A) first order; Strang second order; Yoshida fourth order
IMEX Schemes: implicit stiff (diffusion), explicit nonlinear (advection); ETD exponential integrators for stiff semilinear PDE
Runge-Kutta in Time: SSP-RK3 (Shu-Osher): u1 = u + dt*L(u); u2 = (3/4)*u + (1/4)*(u1 + dt*L(u1)); u_new = (1/3)*u + (2/3)*(u2 + dt*L(u2)); preserves TVD with forward-Euler CFL
Dissipation and Dispersion Analysis: scheme amplitude |G| vs exact 1 (dissipation), phase error arg G - (-w*dt) (dispersion); upwind dissipative, Lax-Wendroff dispersive-leading, leapfrog neutral
Equivalent Matrix Stability (Lax-Richtmyer): consistent scheme converges iff stable (uniform boundedness of powers of the update operator)
Non-reflecting and Absorbing Boundary Conditions: Engquist-Majda one-way approximations; perfectly matched layer (PML) with complex coordinate stretching
Boundary Conditions in FD: Neumann by ghost points u_(-1) = u_1 - 2*h*g; Robin by modification of end equation
Staggered Grids: Yee scheme for Maxwell (E and H offset in space and time), second order, divergence preserving; MAC grid for incompressible flow
Projection Method (Chorin): predict velocity, project to divergence-free by solving Poisson for pressure; first/second order in time
SIMPLE Algorithm: semi-implicit pressure-linked correction for steady incompressible flow
Lattice Boltzmann Method: discrete-velocity BGK, recovers Navier-Stokes with nu = c_s**2*(tau - 1/2)*dt (c_s**2 = 1/3 for D2Q9)
Particle-In-Cell and Smoothed Particle Hydrodynamics: Lagrangian discretizations for Vlasov and free-surface flows
Level-Set and Fast Marching Methods: eikonal solver in O(N log N) by upwind ordered updates
Fast Sweeping: Gauss-Seidel sweeps in alternating directions for eikonal equation |grad u| = 1/f
Boundary Element Method: discretization of boundary integral equations; dense matrices accelerated by fast multipole O(N)
Fast Multipole Method: Coulomb/Laplace potentials from N sources in O(N) via multipole expansions; error decays geometrically in expansion order
Isogeometric and Meshfree Methods: NURBS basis in Galerkin; radial basis function collocation (Kansa) for scattered nodes
Reduced Basis and POD: low-dimensional projection of parametrized PDE solutions; error certified by a posteriori bounds
Verification Tools: convergence order from p = log(e_h/e_(h/2))/log(2); method of manufactured solutions: choose u, compute f = L u
Courant Number Dependence of Accuracy: Lax-Wendroff exact at nu = 1 for advection; upwind exact at nu = 1

Numerical PDE Table:

| scheme / problem | amplification factor, stability condition, order |
|---|---|
| **Heat Equation Schemes (r = D*dt/h**2)** | |
| FTCS | G = 1 - 4*r*sin**2(k*h/2); stable r <= 1/2; order (1, 2) |
| BTCS | G = 1/(1 + 4*r*sin**2(k*h/2)); unconditionally stable; order (1, 2) |
| Crank-Nicolson | G = (1 - 2*r*sin**2(k*h/2))/(1 + 2*r*sin**2(k*h/2)); unconditionally stable; order (2, 2) |
| FTCS 2D | stable iff r <= 1/4 (r_x + r_y <= 1/2) |
| FTCS in nD | stable iff r <= 1/(2*n) |
| ADI Peaceman-Rachford | unconditionally stable in 2D, second order |
| DuFort-Frankel | G roots from (1 + 2*r)*G**2 - 4*r*cos(k*h)*G - (1 - 2*r) = 0; unconditionally stable, inconsistent if dt/h fixed |
| Richardson (leapfrog heat) | unconditionally unstable |
| Fourth-order spatial FTCS | stable iff r <= 3/8 (-1/12, 4/3, -5/2 stencil) |
| **Advection Schemes (nu = a*dt/h)** | |
| Upwind | G = 1 - nu*(1 - e**(-i*theta)); stable 0 <= nu <= 1; order (1, 1) |
| Downwind | unconditionally unstable for a > 0 |
| FTCS advection (central) | G = 1 - i*nu*sin(theta); abs(G) > 1 for all nu != 0; unconditionally unstable |
| Lax-Friedrichs | G = cos(theta) - i*nu*sin(theta); stable abs(nu) <= 1; order 1 |
| Lax-Wendroff | G = 1 - 2*nu**2*sin**2(theta/2) - i*nu*sin(theta); stable abs(nu) <= 1; order 2 |
| Leapfrog | G**2 + 2*i*nu*sin(theta)*G - 1 = 0; abs(G) = 1 for abs(nu) <= 1; order 2 |
| Beam-Warming | stable 0 <= nu <= 2; order 2 |
| Fromm | average of Lax-Wendroff and Beam-Warming; stable 0 <= nu <= 1, order 2 |
| Implicit upwind | G = 1/(1 + nu*(1 - e**(-i*theta))); unconditionally stable |
| Box (Wendroff) scheme | implicit, unconditionally stable, second order, nondissipative |
| Semi-Lagrangian | unconditionally stable; trace characteristics back, interpolate; accuracy by interpolation degree |
| **Wave Equation Schemes** | |
| Leapfrog (standard) | stable c*dt/h <= 1; exact on grid for nu = 1 in 1D |
| Newmark (beta = 1/4, gamma = 1/2) | unconditionally stable, second order, no numerical damping |
| Lax-Wendroff on first-order system | stable abs(nu) <= 1 |
| Yee scheme (Maxwell 3D) | stable c*dt <= 1/sqrt(1/dx**2 + 1/dy**2 + 1/dz**2) |
| **Reference Values** | |
| Gibbs overshoot | approx 8.95% of jump (1.0895 for unit jump partial sums) |
| Optimal SOR parameter | omega_opt = 2/(1 + sqrt(1 - rho_J**2)) |
| Discrete Poisson eigenvalues 2D | lambda_(jk) = (4/h**2)*(sin**2(j*pi*h/2) + sin**2(k*pi*h/2)) |
| Spectral radius of Jacobi 2D | cos(pi*h) |
| Gauss-Seidel | spectral radius cos**2(pi*h), twice as fast as Jacobi |
| Stencil table: u_x | forward (u_1 - u_0)/h order 1; central (u_1 - u_(-1))/(2h) order 2; (-u_2 + 8u_1 - 8u_(-1) + u_(-2))/(12h) order 4 |
| Stencil table: u_xx | (u_1 - 2u_0 + u_(-1))/h**2 order 2; (-u_2 + 16u_1 - 30u_0 + 16u_(-1) - u_(-2))/(12h**2) order 4 |
| Stencil table: u_xxx | (u_2 - 2u_1 + 2u_(-1) - u_(-2))/(2h**3) order 2 |
| Stencil table: u_xxxx | (u_2 - 4u_1 + 6u_0 - 4u_(-1) + u_(-2))/h**4 order 2 |
| FEM 1D P1 on uniform mesh (Poisson) | reproduces the three-point finite-difference stencil for constant f |
| Courant number for 2D advection | dt <= h/(abs(a) + abs(b)) for upwind-type schemes |
| Mesh Peclet number | Pe_h = a*h/(2*D); central scheme for advection-diffusion oscillates for Pe_h > 1 |

Stochastic PDE and Machine-Learning PDE Rules:

Stochastic Heat Equation (Additive Noise): u_t = u_xx + xi(x, t) (space-time white noise): mild solution u = P_t u_0 + int_0^t int p_(t-s)(x - y) W(ds dy); Holder 1/4 - eps in time, 1/2 - eps in space (1D)
Stochastic Heat Equation Dimension: function-valued solution only for n = 1; in n >= 2 white-noise forcing requires colored noise or renormalization
Mild Solution (Walsh): u(t, x) = int p_t(x - y) u_0(y) dy + int_0^t int p_(t-s)(x - y) sigma(u(s, y)) W(ds, dy)
Stochastic Burgers and KPZ Equation: h_t = nu*h_xx + (lambda/2)*h_x**2 + sqrt(D)*xi; Cole-Hopf Z = e**(lambda*h/(2*nu)) solves the stochastic heat equation with multiplicative noise
KPZ Scaling: height fluctuations of size t**(1/3) with Tracy-Widom statistics (GUE or GOE depending on geometry); growth exponent 1/3, roughness exponent 1/2, dynamic exponent 3/2
Hairer Regularity Structures / Gubinelli Paracontrolled Calculus: well-posedness of singular SPDEs (KPZ, Phi**4_3, generalized PAM) by renormalization
Phi**4_2 and Phi**4_3 Models: dynamic Phi**4: u_t = Delta u - u**3 + xi with Wick renormalization (mass counterterm infinite in 2D logarithmically, 3D needs second-order counterterms)
Zakai Equation: filtering: dp = L* p dt + p*h dY (unnormalized conditional density); linear SPDE; Kushner-Stratonovich is the normalized nonlinear version
Kalman-Bucy as Zakai: Gaussian solution with mean and covariance following Riccati and linear equations
Stochastic Navier-Stokes: du = (nu*Delta u - P(u . grad u)) dt + dW; ergodicity with degenerate noise (Hairer-Mattingly)
Stochastic Allen-Cahn / Ginzburg-Landau: noise-driven nucleation; Freidlin-Wentzell large deviation action int abs(u_t - F(u))**2
Dean-Kawasaki Equation: density of interacting Brownian particles: rho_t = (1/2)*Delta rho + div(rho*grad(V * rho)) + div(sqrt(rho)*xi)/sqrt(N)
McKean-Vlasov Equation: dX = b(X, mu_t) dt + sigma dW, mu_t = law(X_t): nonlinear Fokker-Planck p_t = -div(b(x, p)*p) + (sigma**2/2)*Delta p; propagation of chaos
Wiener Chaos Expansion: Cameron-Martin decomposition of L**2 functionals of white noise by Hermite polynomials; used for SPDE solutions
Karhunen-Loeve Expansion: random field u(x, omega) = sum sqrt(lambda_k)*phi_k(x)*xi_k(omega) with covariance eigenpairs; truncation for uncertainty quantification
Polynomial Chaos / Stochastic Galerkin: expand in orthogonal polynomials of random inputs (Hermite-Gaussian, Legendre-uniform: Wiener-Askey scheme)
Monte Carlo Convergence: error O(M**(-1/2)) in number of samples independent of dimension; multilevel Monte Carlo reduces cost to O(eps**-2)
Feynman-Kac for PDE: u(x, t) = E[g(X_T) | X_t = x] for u_t + b.grad u + (1/2) tr(a D**2 u) = 0; Monte Carlo for high-dimensional PDE
Backward SDE (BSDE) and Semilinear PDE: Y_t = u(t, X_t), Z_t = sigma^T grad u: nonlinear Feynman-Kac (Pardoux-Peng) for u_t + L u + f(u, sigma grad u) = 0
Deep BSDE Method (Han-Jentzen-E): neural network approximates Z_t at time steps; trains to match terminal condition; solves PDEs in 100 dimensions
Physics-Informed Neural Network (PINN): u_theta; loss L = L_data + lambda_r*(1/N_r)*sum abs(F[u_theta](x_i))**2 + lambda_b*(1/N_b)*sum abs(B[u_theta](x_j) - g_j)**2 with F residual of PDE and B boundary operator
PINN Residual Examples: heat F = u_t - D*u_xx; Burgers F = u_t + u*u_x - nu*u_xx; Poisson F = Delta u + f; derivatives by automatic differentiation
PINN Failure Modes: spectral bias, loss imbalance, stiff or high-frequency problems; remedies: adaptive weights, causal training, Fourier features
Deep Ritz Method: minimize variational energy (E[u] = int (1/2) abs(grad u)**2 - f*u) with neural network ansatz, Dirichlet BC by penalty
Weak Adversarial Network (WAN): min-max over u and test function network for weak formulation
Fourier Neural Operator (FNO): v_(t+1)(x) = sigma(W*v_t(x) + F**(-1)(R_phi . F(v_t))(x)); learns solution operator a -> u between function spaces; resolution-invariant; keeps lowest k_max Fourier modes
DeepONet: G(u)(y) ~ sum_k b_k(u(x_1), ..., u(x_m)) t_k(y) (branch and trunk networks); universal approximation theorem for operators (Chen-Chen)
Neural Operator Universal Approximation: continuous operators between Banach spaces approximated on compact sets by FNO/DeepONet architectures
Graph Neural PDE Solvers and Mesh Networks: message passing as discretized operators (MeshGraphNets)
Diffusion Models and Fokker-Planck: forward SDE dx = f dt + g dW gives p_t solving Fokker-Planck p_t = -div(f*p) + (g**2/2)*Delta p; score s = grad log p_t; reverse SDE uses score
Score Matching Objective: E_t E_(x_0) E_(x_t | x_0) lambda(t)*abs(s_theta(x_t, t) - grad_(x_t) log p_(t|0)(x_t | x_0))**2 (denoising score matching)
Variance-Preserving Diffusion: dx = -(1/2)*beta(t)*x dt + sqrt(beta(t)) dW; perturbation kernel N(x_0*e**(-(1/2) int beta), (1 - e**(-int beta)) I)
Variance-Exploding Diffusion: dx = sqrt(d sigma**2/dt) dW; kernel N(x_0, (sigma(t)**2 - sigma(0)**2) I)
Optimal Transport Monge-Ampere: Brenier map T = grad phi with phi convex, det(D**2 phi(x)) = rho_0(x)/rho_1(grad phi(x)); Monge cost c = abs(x - y)**2/2
Benamou-Brenier Formula: W_2**2(rho_0, rho_1) = min int_0^1 int rho*abs(v)**2 dx dt s.t. rho_t + div(rho*v) = 0; fluid-mechanics formulation of optimal transport
Kantorovich Duality: sup over (phi, psi) with phi(x) + psi(y) <= c(x, y) of int phi d rho_0 + int psi d rho_1 = min over couplings of int c d pi
Sinkhorn Algorithm: entropic regularized OT solved by alternating scaling u = a./(K*v), v = b./(K^T*u) with Gibbs kernel K = e**(-C/eps)
Wasserstein Gradient Flows: rho_t = div(rho*grad(delta F/delta rho)): F = int rho ln rho gives heat equation; F = int V rho gives drift; F = (1/(m - 1)) int rho**m gives porous medium
Mean-Field Games (Lasry-Lions): -u_t - nu*Delta u + H(x, grad u) = F(x, m), m_t - nu*Delta m - div(m*H_p(x, grad u)) = 0, m(0) = m_0, u(T) = G(x, m(T)); backward HJB coupled to forward Fokker-Planck
Hamilton-Jacobi-Bellman Equation: -V_t = inf_u {L(x, u) + grad V . f(x, u) + (1/2) tr(sigma sigma^T D**2 V)}; V(T) = g; optimal feedback u* attains inf
Linear-Quadratic HJB: V = x^T*P(t)*x + c(t): Riccati ODE for P; closed-form feedback u = -R**(-1) B^T P x
Merton Problem: HJB for power utility has power-form value function; optimal constant risky fraction (mu - r)/(gamma*sigma**2)
Hopf-Lax and Neural Solvers for Hamilton-Jacobi: u(x, t) = min_y (g(y) + t*L((x - y)/t)); neural/Hopf-based solvers avoid the curse of dimensionality for convex Hamiltonians
Neural Tangent Kernel for PDEs: PINN training dynamics linearized: d theta/dt = -grad L; eigenvalue disparities between boundary and residual kernels explain slow convergence
Physics-Constrained Priors: Hamiltonian / Lagrangian neural networks enforce conservation; symmetry-equivariant architectures encode PDE symmetries
Lie Symmetry Data Augmentation: apply group transformations preserving the PDE (translations, scalings, Galilean boosts) to augment datasets
Koopman and Dynamic Mode Decomposition for PDE: spatial discretizations approximated by linear operators on observables; eigenvalues give growth/decay/frequency
Sparse Regression PDE-FIND: u_t = Theta(u, u_x, u_xx, ...) Xi with sparse Xi recovers Burgers, KdV, Navier-Stokes from data
Neural Closure and Super-Resolution Models: learn subgrid terms for coarse PDE solvers
Differentiable Physics and Adjoint PDE Optimization: gradients through PDE solvers by adjoint equation; shape optimization with adjoint of Poisson/Stokes/Navier-Stokes
Adjoint Method for PDE-Constrained Optimization: min J(u, m) s.t. F(u, m) = 0: Lagrangian L = J + <lambda, F>; adjoint F_u^T lambda = -J_u; gradient dJ/dm = J_m + F_m^T lambda
Inverse Problems and Regularization: Tikhonov min norm(A m - d)**2 + alpha*norm(m)**2; Bayesian posterior exp(-misfit - prior); ill-posedness of backward heat and Cauchy problem for Laplace
Calderon Problem: determining conductivity from the Dirichlet-to-Neumann map; unique in n >= 3 (Sylvester-Uhlmann), 2D (Astala-Paivarinta); Calderon-type EIT

