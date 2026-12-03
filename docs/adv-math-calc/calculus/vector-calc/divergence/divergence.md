Scope: Exhaustive catalog of mathematical divergence: nD Cartesian, Einstein summation, coordinate-free flux-per-volume limit, algebraic & second-order identities, Gauss-Ostrogradsky theorem, solenoidal criterion, cylindrical/spherical/curvilinear coordinates, inverse-square & singular fields, Riemannian Voss-Weyl, codifferential *d*, tensor/stress divergence, distributional/Rankine-Hugoniot jump, Liouville phase-space, information-geometric divergences (KL, JS, Bregman, Renyi), neural score/Hutchinson trace, and discrete FVM/DEC divergence. Expanded coverage: definitions (flux density, Jacobian trace, Lie derivative of volume form) and index notation; divergence and Laplacian formulas in Cartesian, polar, cylindrical, spherical, parabolic/elliptic cylindrical, prolate/oblate spheroidal, toroidal, bipolar, bispherical, paraboloidal, general curvilinear (1/J d_i(J F^i)) and Riemannian forms; full identity tables (products, Laplacian of products and compositions, vector Laplacian, Bochner, Euler homogeneity, tensor/stress divergence, dyads); distributional divergence (Coulomb and 2D log sources), H(div) and normal traces, Bogovskii and Helmholtz-Leray theory; Gauss/Green/Stokes-Cartan/Reynolds/Leibniz/Pohozaev/Rellich/Noether theorems; large tables of divergences of standard polynomial, radial, fluid, source and electromagnetic fields; physical conservation laws (continuity, Gauss laws, Navier-Stokes, Euler, shallow water, Fokker-Planck, Liouville, Vlasov, MHD, elasticity, Rankine-Hugoniot); numerical divergence (finite difference, finite volume, MAC grids, DEC, Raviart-Thomas/BDM, projection methods, divergence cleaning); and machine-learning uses (continuous normalizing flows, Hutchinson estimators, probability-flow ODEs, score matching, Stein identities, divergence-free networks, dissipativity).

Cartesian nD Divergence: nabla . F = sum_(i=1..n) dF_i / dx_i (= dF_x/dx + dF_y/dy + dF_z/dz in 3D)
Einstein Summation Form: nabla . F = d_i F_i (trace of Jacobian J_F = tr(nabla F))
Flux-Per-Volume Definition: (nabla . F)(p) = lim_(vol(V)->0) (1 / vol(V)) * iint_(dV) F . n dS
Linearity of Divergence: nabla . (a*F + b*G) = a*(nabla . F) + b*(nabla . G) (constants a, b)
Scalar-Vector Product Rule: nabla . (phi * F) = phi * (nabla . F) + (nabla phi) . F
Divergence of Cross Product: nabla . (F x G) = G . (nabla x F) - F . (nabla x G)
Divergence of Gradient (Laplacian): nabla . (nabla phi) = nabla**2 phi = Delta phi
Divergence of Curl (Solenoidal Identity): nabla . (nabla x F) = 0 (for C**2 vector field F)
Solenoidal / Vector Potential Criterion: nabla . F = 0 on contractible domain <=> F = nabla x A (in 3D, closed 2-form)
Gauss-Ostrogradsky Divergence Theorem: iiint_V (nabla . F) dV = iint_(dV) F . n dS
Green's First Identity (Integration by Parts): iiint_V (phi * Delta psi + nabla phi . nabla psi) dV = iint_(dV) phi * (nabla psi . n) dS
Continuity Equation / Reynolds Transport: d/dt int_(V(t)) rho dV = int_(V(t)) (d rho/dt + nabla . (rho*v)) dV


Divergence Table:

| vector field / expression | divergence (nabla . F) |
|---|---|
| **Basic Cartesian & Polynomial Fields** | |
| Constant field (c_1, ..., c_n) | 0 |
| Position vector r = (x_1, ..., x_n) in R**n | n (3 in 3D, 2 in 2D) |
| Radial power field r**p * r_vec in R**n | (p + n) * r**p (r > 0; 0 when p = -n) |
| Linear matrix field A * x | tr(A) = sum_i A_(ii) |
| Rigid-body rotation omega x r | 0 (incompressible) |
| Pure shear (a*y, 0, 0) | 0 |
| Anisotropic stretch (a*x, b*y, c*z) | a + b + c |
| Polynomial monomial (x**a * y**b, y**c * z**d, z**e * x**f) | a*x**(a-1)*y**b + c*y**(c-1)*z**d + e*z**(e-1)*x**f |
| **Central, Inverse-Square & Singular Fields** | |
| Central radial field f(r) * r_hat in R**n | f'(r) + ((n - 1) / r) * f(r) (r > 0) |
| 3D Coulomb / Newtonian r_vec / r**3 | 0 on R**3 \ {0}; 4*pi * delta**3(r) distributionally |
| nD Newtonian kernel r_vec / r**n | 0 on R**n \ {0}; area(S**(n-1)) * delta**n(r) distributionally |
| 2D logarithmic source (x, y) / (x**2 + y**2) | 0 on R**2 \ {0}; 2*pi * delta**2(r) distributionally |
| Yukawa / screened potential field e**(-m*r) * r_vec / r**3 | -m * e**(-m*r) / r**2 (r > 0) + 4*pi * delta**3(r) |
| **Cylindrical, Spherical & Curvilinear Coordinates** | |
| Cylindrical F = (F_rho, F_phi, F_z) | (1/rho)*d(rho*F_rho)/drho + (1/rho)*dF_phi/dphi + dF_z/dz |
| Cylindrical purely radial F = f(rho) * e_rho | f'(rho) + f(rho)/rho |
| Cylindrical purely azimuthal F = f(rho) * e_phi | 0 |
| Spherical F = (F_r, F_theta, F_phi) | (1/r**2)*d(r**2*F_r)/dr + (1/(r*sin(theta)))*d(F_theta*sin(theta))/dtheta + (1/(r*sin(theta)))*dF_phi/dphi |
| Spherical radial field F = f(r) * e_r | f'(r) + (2/r)*f(r) |
| Orthogonal curvilinear (h_1, h_2, h_3) | (1/(h_1*h_2*h_3)) * (d_1(h_2*h_3*F_1) + d_2(h_1*h_3*F_2) + d_3(h_1*h_2*F_3)) |
| **Trigonometric, Exponential, Fluid & Neural/ML Fields** | |
| Plane wave A * e**(i*(k . r - w*t)) | i * (k . A) * e**(i*(k . r - w*t)) (0 if transverse k . A = 0) |
| Taylor-Green 2D vortex (sin x * cos y, -cos x * sin y, 0) | 0 (incompressible) |
| Gaussian radial field e**(-r**2 / 2) * r_vec in R**n | (n - r**2) * e**(-r**2 / 2) |
| Hyvarinen score field s(x) = nabla_x ln p(x) | Delta_x ln p(x) (used in score matching loss) |
| Softmax / log-sum-exp gradient field nabla LSE(x) | sum_i p_i*(1 - p_i) = 1 - sum_i p_i**2 (p = softmax(x)) |

==================== MANIFOLD, TENSOR, DISTRIBUTIONAL, INFORMATION-GEOMETRIC, AND DISCRETE DIVERGENCE ====================

Advanced Divergence Theorems:

Riemannian Voss-Weyl Divergence: div_g(X) = (1 / sqrt(abs(det g))) * d_i (sqrt(abs(det g)) * X^i) = nabla_i X^i
Exterior Calculus Codifferential Form: div(X) = * d * (X^flat) = -delta(X^flat) on an oriented Riemannian 3-manifold (delta = -* d * on 1-forms in dimension 3; in general div X = -delta X^flat)
2-Tensor / Stress Divergence: (div T)_i = d_j T_(ij) (Cartesian) or nabla_j T^(ij) (manifold; Cauchy momentum rho*(dv/dt) = div(sigma) + f)
Distributional (Weak) Divergence: <nabla . F, phi> = -<F, nabla phi> for all test functions phi in C_c**infty(R**n)
Graph / Network Divergence: (div_G f)(v) = sum_(u ~ v) w_(uv) * f_(uv) (negative adjoint of graph gradient)
Liouville's Theorem (Hamiltonian Phase Space): div(X_H) = sum_i (d/dq_i(dH/dp_i) + d/dp_i(-dH/dq_i)) = 0 (volume-preserving)
Discrete Finite-Volume (FVM) Divergence: (div_h F)_K = (1 / vol(K)) * sum_(e in dK) F_e . n_(K,e) * area(e)
Statistical f-Divergence Framework: D_f(P || Q) = int f(dP / dQ) dQ for convex f with f(1) = 0 (non-negative by Jensen)

Advanced Divergence Table:

| generalized operator / divergence type | formula / condition |
|---|---|
| Piecewise smooth F with jump across surface S | H(g)*(nabla . F) + delta(g)*([F] . nabla g) (Rankine-Hugoniot normal flux jump) |
| Gauss's law in electrostatics | nabla . E = rho / eps_0 |
| Gauss's law for magnetism (no monopoles) | nabla . B = 0 |
| Einstein tensor divergence (contracted Bianchi) | nabla_mu G^(mu nu) = 0 (local energy-momentum conservation) |
| Kullback-Leibler (KL) divergence D_KL(P \|\| Q) | sum p(x) * ln(p(x) / q(x)) >= 0 (Gibbs' inequality; asymmetric) |
| Jensen-Shannon (JS) divergence D_JS(P \|\| Q) | (1/2)*D_KL(P \|\| M) + (1/2)*D_KL(Q \|\| M), M = (P + Q)/2 (symmetric, bounded in [0, ln 2]) |
| Total Variation (TV) distance | (1/2) * sum abs(p(x) - q(x)) (f(t) = (1/2)*abs(t - 1)) |
| Squared Hellinger distance H**2(P, Q) | (1/2) * int (sqrt(dP) - sqrt(dQ))**2 (symmetric, in [0, 1]) |
| Pearson Chi-Square divergence | int ((dP - dQ)**2 / dQ) (f(t) = (t - 1)**2) |
| Bregman divergence D_F(p, q) | F(p) - F(q) - <nabla F(q), p - q> (strictly convex F) |
| Renyi alpha-divergence D_alpha(P \|\| Q) | (1 / (alpha - 1)) * ln(sum p(x)**alpha * q(x)**(1 - alpha)) (lim_(alpha->1) = D_KL) |
| Hutchinson stochastic trace estimator (Neural ODE) | nabla . f(x) = E_(v ~ N(0,I)) [v^T * J_f(x) * v] |
| Discrete FVM Gauss conservation | sum_K vol(K) * (div_h F)_K = sum_(boundary e) F_e . n_e * area(e) |
| Discrete DEC divergence-of-curl exactness | d_2 * d_1 = 0 identically on any simplicial or cubical mesh |

==================== DIVERGENCE DEFINITIONS AND COORDINATE FORMULAS IN ALL STANDARD ORTHOGONAL SYSTEMS ====================

Divergence Definitions and Forms:

Component Form Definition: nabla . F = sum_(i=1..n) d F_i/d x_i for F = (F_1, ..., F_n) in C**1 on an open subset of R**n
Flux Density Limit: (nabla . F)(p) = lim_(V->p) (1 / vol(V)) * iint_(dV) F . n dS, with V shrinking to p and n the outward unit normal (coordinate-free definition)
Divergence as Trace of Jacobian: nabla . F = tr(J_F) with J_F the matrix (d F_i / d x_j), invariant under orthogonal changes of Cartesian coordinates
Divergence as Jacobian Determinant Rate: d/dt det(D phi_t) = (div v)(phi_t) det(D phi_t) for the flow phi_t of x' = v(x) (Liouville formula)
Divergence as Volume Expansion Rate: (1/vol(V(t))) d vol(V(t))/dt -> (nabla . v)(p) as V(t) shrinks to p, for material volumes transported by v
Divergence as Lie Derivative: L_X vol = (div X) vol, with vol the Riemannian (or Euclidean) volume form and X a vector field
Divergence Operator Notation: div F = nabla . F = F_(i,i) = d_i F_i with summation over repeated indices
Divergence of Vector Field Units: if F has units [F] and length scale L then div F has units [F]/L
Divergence Is a Scalar: under orthogonal x -> Q x with Q in O(n), (nabla . F')(x') = (nabla . F)(x) for F'(x') = Q F(x) (invariant scalar, no pseudo-scalar sign)
Divergence Under Scaling: if G(x) = F(a*x) with constant a then (div G)(x) = a * (div F)(a*x)
Divergence Under Translation: div[F(x - x0)] = (div F)(x - x0)
Divergence of Constant Coefficient Linear Combinations: div(a F + b G) = a div F + b div G
Divergence Symbol: the symbol of div is sigma(xi) F = i xi . F, surjective for xi != 0 with kernel the hyperplane xi-perp
Divergence Kernel on R3: ker(div) on smooth fields = {curl A} (every solenoidal field has a vector potential on R**3)
Divergence Adjoint Gradient: integral(phi div F dV) = -integral(F . nabla phi dV) for phi F compactly supported (div and -grad are formal adjoints)
Divergence of Vector Field in nD Cartesian: div F = d_1 F_1 + ... + d_n F_n (n = 1: F'(x); n = 2: planar divergence; n = 3: spatial)
Divergence in 1D: div F = dF/dx and the divergence theorem reduces to the fundamental theorem of calculus: integral(a..b) F' dx = F(b) - F(a)
Sphere Flux Form: (nabla . F)(p) = lim_(r->0) (1/vol(B_r)) * oint_(S_r(p)) F . n dS with balls B_r(p) (special case of the flux density limit)
Normal Component Flux Meaning: F . n is the volumetric flow rate per unit area of the field F crossing a surface with normal n

Index Notation and Tensor Identities:

| expression | value / identity |
|---|---|
| Divergence in index notation | d_i F_i (sum over i) |
| Divergence of row-convention tensor T | (div T)_i = d_j T_(ij) (divergence on the last index, rows are vectors) |
| Divergence of column-convention tensor T | (div T)_j = d_i T_(ij) (divergence on the first index) |
| Divergence of symmetric tensor | div T = (d_j T_(ij)) independent of convention when T = T**T |
| Div of phi I | div(phi I) = nabla phi |
| Div of phi T | div(phi T) = phi div T + T nabla phi (row convention, T nabla phi = T_(ij) d_j phi) |
| Div of dyad a (x) b (row convention) | div(a (x) b) = a (nabla . b) + (b . nabla) a with (a (x) b)_(ij) = a_i b_j |
| Div of dyad b (x) a (row convention) | (div (b (x) a))_i = d_j (b_i a_j) = b_i (nabla . a) + (a . nabla) b_i |
| Div of position dyad | div(x (x) x) = (n + 1) x in R**n (row convention) |
| Div of identity | div I = 0 |
| Div of A x with constant matrix A | div(A x) = tr(A) |
| Div of quadratic form times constant vector | div((x**T A x) c) = c . (A + A**T) x for constant A and constant vector c |
| Div of Hessian | div(nabla**2 u) = nabla (Delta u) (row convention, C**3 u) |
| Div of cofactor of Hessian | div(cof(D**2 u)) = 0 (Piola-type identity for gradients) |
| Divergence form of Monge-Ampere | det(D**2 u) = (1/n) div(cof(D**2 u) nabla u) |
| Div of gradient dyad | div(nabla u (x) nabla u) = (Delta u) nabla u + nabla (abs(nabla u)**2 / 2) |
| Stress-energy of scalar field | div(nabla u (x) nabla u - (1/2) abs(nabla u)**2 I) = (Delta u) nabla u |
| Div of Maxwell stress (electric) | div(eps_0 (E (x) E - (1/2) abs(E)**2 I)) = eps_0 (div E) E - eps_0 E x (curl E) = rho E for curl E = 0 |
| Levi-Civita and divergence | d_i (eps_(ijk) d_j F_k) = 0 |
| Divergence of cross product (index) | d_i (eps_(ijk) F_j G_k) = eps_(ijk) (d_i F_j) G_k + eps_(ijk) F_j d_i G_k |
| Trace of product of Jacobians | tr(J_F J_G) = d_i F_j d_j G_i |
| Trace of Jacobian square | tr(J**2) = d_i F_j d_j F_i = norm(S)_F**2 - norm(Omega)_F**2 (S, Omega symmetric and skew parts of J) |
| Jacobian Frobenius split | norm(J)_F**2 = norm(S)_F**2 + norm(Omega)_F**2 |
| Divergence and strain trace | div F = tr(S) (the antisymmetric part of J has zero trace) |
| Deviatoric strain | S_dev = S - (1/n)(div F) I (traceless part of symmetric gradient) |

Orthogonal Curvilinear Divergence Formulas:

| coordinate setting | divergence formula (physical components F_i, scale factors h_i) |
|---|---|
| General orthogonal (q_1,q_2,q_3) | nabla . F = (1/(h_1 h_2 h_3)) (d(h_2 h_3 F_1)/dq_1 + d(h_3 h_1 F_2)/dq_2 + d(h_1 h_2 F_3)/dq_3) |
| Gradient in orthogonal coordinates | nabla phi = sum_i (1/h_i) (d phi/dq_i) e_i |
| Laplacian in orthogonal coordinates | Delta phi = (1/(h_1 h_2 h_3)) sum_i d/dq_i ((h_1 h_2 h_3/h_i**2) d phi/dq_i) |
| Cartesian (x,y,z) | d_x F_x + d_y F_y + d_z F_z |
| 2D Polar (r,theta), h = (1, r) | div F = (1/r) d(r F_r)/dr + (1/r) d F_theta/d theta = d F_r/dr + F_r/r + (1/r) d F_theta/d theta |
| 2D Polar Laplacian | Delta u = u_rr + u_r/r + u_(theta theta)/r**2 |
| Cylindrical (rho,phi,z) | div F = (1/rho) d(rho F_rho)/d rho + (1/rho) d F_phi/d phi + d F_z/dz |
| Cylindrical Laplacian | Delta u = (1/rho) d/d rho (rho d u/d rho) + (1/rho**2) d**2 u/d phi**2 + d**2 u/dz**2 |
| Spherical (r,theta,phi), theta polar | div F = (1/r**2) d(r**2 F_r)/dr + (1/(r sin theta)) d(sin theta F_theta)/d theta + (1/(r sin theta)) d F_phi/d phi |
| Spherical Laplacian | Delta u = (1/r**2) d/dr (r**2 du/dr) + (1/(r**2 sin theta)) d/d theta (sin theta du/d theta) + (1/(r**2 sin(theta)**2)) d**2 u/d phi**2 |
| Parabolic cylindrical (sigma,tau,z), h_sigma = h_tau = h = sqrt(sigma**2 + tau**2), h_z = 1 | div F = (1/h**2) (d(h F_sigma)/d sigma + d(h F_tau)/d tau) + d F_z/dz |
| Parabolic cylindrical Laplacian | Delta u = (1/(sigma**2 + tau**2)) (u_(sigma sigma) + u_(tau tau)) + u_zz |
| Elliptic cylindrical (mu,nu,z), h = a sqrt(sinh(mu)**2 + sin(nu)**2), h_z = 1 | div F = (1/h**2) (d(h F_mu)/d mu + d(h F_nu)/d nu) + d F_z/dz |
| Elliptic cylindrical Laplacian | Delta u = (1/(a**2 (sinh(mu)**2 + sin(nu)**2))) (u_(mu mu) + u_(nu nu)) + u_zz |
| Prolate spheroidal (xi,eta,phi), h_xi = h_eta = h = a sqrt(sinh(xi)**2 + sin(eta)**2), h_phi = a sinh xi sin eta | div F = (1/(h**2 h_phi)) (d(h h_phi F_xi)/d xi + d(h h_phi F_eta)/d eta + d(h**2 F_phi)/d phi) |
| Oblate spheroidal (xi,eta,phi), h = a sqrt(sinh(xi)**2 + sin(eta)**2), h_phi = a cosh xi cos eta | div F = (1/(h**2 h_phi)) (d(h h_phi F_xi)/d xi + d(h h_phi F_eta)/d eta + d(h**2 F_phi)/d phi) |
| Toroidal (sigma,tau,phi), h = a/(cosh tau - cos sigma), h_phi = a sinh tau/(cosh tau - cos sigma) | div F = (1/(h**2 h_phi)) (d(h h_phi F_sigma)/d sigma + d(h h_phi F_tau)/d tau + d(h**2 F_phi)/d phi) |
| Bipolar cylindrical (sigma,tau,z), h = a/(cosh tau - cos sigma), h_z = 1 | div F = (1/h**2) (d(h F_sigma)/d sigma + d(h F_tau)/d tau) + d F_z/dz |
| Bispherical (sigma,tau,phi), h = a/(cosh tau - cos sigma), h_phi = a sin sigma/(cosh tau - cos sigma) | div F = (1/(h**2 h_phi)) (d(h h_phi F_sigma)/d sigma + d(h h_phi F_tau)/d tau + d(h**2 F_phi)/d phi) |
| Paraboloidal (sigma,tau,phi), h = sqrt(sigma**2 + tau**2), h_phi = sigma tau | div F = (1/(h**2 h_phi)) (d(h h_phi F_sigma)/d sigma + d(h h_phi F_tau)/d tau + d(h**2 F_phi)/d phi) |
| Conformal planar coordinates (u,v) with h_u = h_v = h = abs(f'(w)) | div F = (1/h**2) (d(h F_u)/du + d(h F_v)/dv) and Delta u = (1/h**2)(u_uu + u_vv) |
| Axisymmetric (rho,z) swirl-free field | div F = (1/rho) d(rho F_rho)/d rho + d F_z/dz (stream function Psi: F_rho = -(1/rho) d Psi/dz, F_z = (1/rho) d Psi/d rho gives div F = 0) |
| Spherical axisymmetric (r,theta) | div F = (1/r**2) d(r**2 F_r)/dr + (1/(r sin theta)) d(sin theta F_theta)/d theta |
| Spherical radial-only F = f(r) e_r | div F = f' + 2 f/r = (1/r**2) (r**2 f)' |
| n-sphere radial field in R**n | div(f(r) e_r) = f' + (n - 1) f/r = r**(1-n) (r**(n-1) f)' |
| Radial Laplacian in R**n | Delta u(r) = u'' + ((n - 1)/r) u' = r**(1-n) (r**(n-1) u')' |
| Hyperspherical angular divergence | div on S**(n-1) of tangential field X: (1/sqrt(g)) d_i (sqrt(g) X**i), with Laplace-Beltrami Delta_S = (1/sqrt g) d_i (sqrt g g**(ij) d_j) |

General Curvilinear and Riemannian Divergence:

| setting | formula |
|---|---|
| Curvilinear coordinates q**i with Jacobian J = abs(det(dx/dq)) | div F = (1/J) d_i (J F**i) with contravariant components F**i = F . grad q**i |
| Riemannian manifold (M,g) | div_g X = (1/sqrt(abs(det g))) d_i (sqrt(abs(det g)) X**i) = nabla_i X**i |
| Christoffel form | nabla_i X**i = d_i X**i + Gamma**i_(ik) X**k with Gamma**i_(ik) = d_k ln sqrt(abs(det g)) |
| Divergence of covector | div(alpha) = g**(ij) nabla_i alpha_j |
| Laplace-Beltrami operator | Delta_g u = div_g(grad_g u) = (1/sqrt g) d_i (sqrt g g**(ij) d_j u) |
| Cylindrical metric volume | sqrt(g) = rho giving div F = (1/rho) d_i (rho F**i) (contravariant components) |
| Spherical metric volume | sqrt(g) = r**2 sin theta |
| Divergence of tensor on manifold | (div T)**i = nabla_j T**(ij) = d_j T**(ij) + Gamma**i_(jk) T**(kj) + Gamma**j_(jk) T**(ik) |
| Divergence of symmetric tensor via sqrt g | (div T)**i = (1/sqrt g) d_j (sqrt g T**(ij)) + Gamma**i_(jk) T**(jk) (symmetric T) |
| Divergence of antisymmetric tensor | nabla_j A**(ij) = (1/sqrt g) d_j (sqrt g A**(ij)) (Christoffel terms cancel) |
| Divergence of a density vector | for a vector density X with weight 1, div X = d_i X**i without any metric factors |
| Divergence theorem on manifold with boundary | integral_M div_g X dvol = integral_(dM) g(X, n) d sigma |
| Hodge star and divergence | div X = *d*(X^flat) with sign: (div X) = -delta(X^flat) where delta is the codifferential |
| Divergence in Minkowski space | d_mu J**mu = (1/c) d(c rho)/dt + nabla . J, continuity of 4-current |
| Divergence on a 2-surface | div_S X = (1/sqrt g) d_a (sqrt g X**a) for tangent X on surface with metric g_(ab) |
| Surface divergence of normal field | div_S n = 2 H = kappa_1 + kappa_2 (sum of principal curvatures, outward normal convention) |
| Tangential divergence on sphere of radius R | div_S X = (1/(R sin theta)) (d(sin(theta) X_theta)/d theta + d X_phi/d phi) for physical components |
| Divergence of time-dependent flow map | d/dt ln J(t,x) = (div v)(t, phi_t(x)) for Jacobian determinant J of the flow map |

==================== DIVERGENCE IDENTITIES AND SECOND-ORDER OPERATORS ====================

Product Rules and First-Order Identities:

| identity | statement (smooth fields, Cartesian) |
|---|---|
| Divergence of scalar times vector | nabla . (phi F) = phi (nabla . F) + (nabla phi) . F |
| Divergence of curl | nabla . (nabla x F) = 0 (F in C**2) |
| Divergence of cross product | nabla . (F x G) = G . (nabla x F) - F . (nabla x G) |
| Divergence of phi grad psi | nabla . (phi nabla psi) = nabla phi . nabla psi + phi Delta psi |
| Divergence of antisymmetrised gradient | nabla . (phi nabla psi - psi nabla phi) = phi Delta psi - psi Delta phi |
| Divergence of grad cross grad | nabla . (nabla phi x nabla psi) = 0 |
| Divergence of constant cross F | nabla . (a x F) = -a . (nabla x F) (a constant) |
| Divergence of F cross constant | nabla . (F x a) = a . (nabla x F) (a constant) |
| Divergence of r cross F | nabla . (r x F) = -r . (nabla x F) |
| Divergence of r cross grad phi | nabla . (r x nabla phi) = 0 (angular momentum operator is divergence-free) |
| Divergence of convective term | nabla . ((F . nabla) G) = (F . nabla)(nabla . G) + tr(J_F J_G) = (F . nabla)(nabla . G) + (d_i F_j)(d_j G_i) |
| Divergence of self-convection | nabla . ((F . nabla) F) = (F . nabla)(nabla . F) + (d_i F_j)(d_j F_i) |
| Divergence of F times its divergence | nabla . (F (nabla . F)) = (nabla . F)**2 + F . nabla (nabla . F) |
| Divergence of (F . nabla) F for solenoidal F | nabla . ((F . nabla) F) = d_i F_j d_j F_i = norm(S)_F**2 - (1/2) abs(nabla x F)**2 |
| Divergence of Lamb vector | nabla . (omega x v) = v . (nabla x omega) - omega . omega = v . (nabla x omega) - abs(omega)**2 (omega = curl v) |
| Divergence of position times scalar | nabla . (phi r) = n phi + r . nabla phi (n = dimension) |
| Euler's identity for homogeneous functions | r . nabla f = k f for f homogeneous of degree k (f(t x) = t**k f(x)), hence nabla . (f r) = (n + k) f |
| Euler's identity for homogeneous vector fields | (r . nabla) F = k F for F homogeneous of degree k |
| Divergence of homogeneous radial field | nabla . (f(r) r_vec) = n f + r f' (f differentiable, r > 0) |
| Divergence of r**p r_vec | nabla . (r**p r_vec) = (n + p) r**p |
| Divergence of r**p r_hat | nabla . (r**p r_hat) = (n + p - 1) r**(p-1) |
| Divergence of r**p a | nabla . (r**p a) = p r**(p-2) (a . r_vec) (a constant) |
| Divergence of a cross r | nabla . (a x r) = 0 (a constant) |
| Divergence of g(r) (a x r) | nabla . (g(r) (a x r)) = 0 (rotation field times radial function has zero divergence) |
| Divergence of constant matrix field | nabla . (A x) = tr(A) |
| Divergence of normalised field | nabla . (r/abs(r)) = (n - 1)/r |
| Divergence of unit vector field n = nabla u/abs(nabla u) | nabla . (nabla u/abs(nabla u)) = (n - 1) * (mean curvature of level sets) = (Delta u - n . (nabla**2 u) n)/abs(nabla u) |
| Mean curvature operator | nabla . (nabla u / sqrt(1 + abs(nabla u)**2)) = sum of principal curvatures of the graph of u (minimal surface equation when set to 0, domain in R**n) |
| p-Laplacian | Delta_p u = nabla . (abs(nabla u)**(p-2) nabla u) (p = 2 gives Delta u, p = 1 gives mean curvature operator) |
| Divergence of sum | nabla . (F + G) = nabla . F + nabla . G |
| Divergence of J_F**T F | nabla . (J_F**T F) = Delta (abs(F)**2/2) since J_F**T F = nabla (abs(F)**2/2) with (J_F)_(ij) = d_j F_i |

Laplacian Identities:

| expression | identity |
|---|---|
| Laplacian definition | Delta f = nabla . (nabla f) = sum_i d**2 f/d x_i**2 |
| Product rule | Delta (f g) = f Delta g + 2 nabla f . nabla g + g Delta f |
| Laplacian of square | Delta (f**2) = 2 f Delta f + 2 abs(nabla f)**2 |
| Laplacian of composition | Delta (phi(u)) = phi'(u) Delta u + phi''(u) abs(nabla u)**2 |
| Laplacian of log | Delta ln u = Delta u/u - abs(nabla u)**2/u**2 (u > 0) |
| Laplacian of exponential | Delta e**u = e**u (Delta u + abs(nabla u)**2) |
| Laplacian of power | Delta u**p = p u**(p-1) Delta u + p (p - 1) u**(p-2) abs(nabla u)**2 |
| Laplacian of radial power | Delta r**p = p (p + n - 2) r**(p-2) in R**n |
| Harmonic radial functions | r**(2-n) (n >= 3), ln r (n = 2), r (n = 1, as piecewise linear) are harmonic for r > 0 |
| Laplacian of radial function | Delta f(r) = f'' + ((n - 1)/r) f' = r**(1-n) (r**(n-1) f')' |
| Laplacian of squared radius | Delta r**2 = 2 n |
| Laplacian of linear function | Delta (a . x) = 0 |
| Laplacian of quadratic form | Delta (x**T A x) = 2 tr(A) for any constant square matrix A |
| Laplacian of x . F | Delta (x . F) = x . Delta F + 2 nabla . F |
| Bochner formula flat | (1/2) Delta abs(nabla u)**2 = norm(nabla**2 u)_F**2 + nabla u . nabla (Delta u) |
| Bochner formula for vector field | (1/2) Delta abs(F)**2 = norm(nabla F)_F**2 + F . Delta F |
| Bochner formula Riemannian | (1/2) Delta_g abs(nabla u)**2 = abs(nabla**2 u)**2 + <nabla u, nabla Delta u> + Ric(nabla u, nabla u) |
| Bochner formula for 1-form harmonic | on a compact manifold with Ric >= 0, harmonic 1-forms are parallel (Bochner theorem) |
| Vector Laplacian componentwise | Delta F = (Delta F_x, Delta F_y, Delta F_z) in Cartesian coordinates |
| Vector Laplacian general | Delta F = nabla (nabla . F) - nabla x (nabla x F) |
| Divergence of vector Laplacian | nabla . (Delta F) = Delta (nabla . F) |
| Curl of vector Laplacian | nabla x (Delta F) = Delta (nabla x F) |
| Biharmonic operator | Delta**2 u = Delta (Delta u) = nabla . (nabla (Delta u)) |
| Laplacian of div | Delta (div F) = div (Delta F) |
| Laplacian in cylindrical for vector (radial) | (Delta F)_rho = Delta F_rho - F_rho/rho**2 - (2/rho**2) d F_phi/d phi |
| Laplacian in cylindrical for vector (azimuthal) | (Delta F)_phi = Delta F_phi - F_phi/rho**2 + (2/rho**2) d F_rho/d phi |
| Laplacian of vector in spherical (radial) | (Delta F)_r = Delta F_r - 2 F_r/r**2 - (2/(r**2 sin theta)) (d(sin theta F_theta)/d theta + d F_phi/d phi) |
| Divergence of gradient of harmonic function | nabla . (nabla u) = 0 if Delta u = 0 |
| Maximum principle | if Delta u >= 0 in bounded connected U then max over closure of U is attained on the boundary (subharmonic functions) |
| Mean value property | Delta u = 0 in B_r(x) implies u(x) = (1/vol(B_r)) integral_(B_r(x)) u dV = (1/area(S_r)) oint_(S_r(x)) u dS |
| Mean value expansion | (1/area(S_r)) oint_(S_r(x)) u dS = u(x) + (r**2/(2 n)) Delta u(x) + O(r**4) |
| Laplacian as limit of averages | Delta u(x) = lim_(r->0) (2 n/r**2) ((1/area(S_r)) oint_(S_r(x)) u dS - u(x)) |
| Laplacian eigenfunctions on interval | Delta u = -k**2 u with u = sin(k x), cos(k x); Dirichlet [0,L]: k = m pi/L, m = 1, 2, ... |
| Laplacian eigenvalues on torus | on R**n/(2 pi Z)**n eigenfunctions e**(i k . x) with eigenvalue -abs(k)**2, k in Z**n |
| Laplacian eigenvalues on unit disc | Dirichlet: lambda = -j_(m,s)**2 with eigenfunctions J_m(j_(m,s) r) e**(i m theta), j_(m,s) the s-th zero of J_m |
| Laplacian eigenvalues on sphere | Delta_S Y_(lm) = -l (l + 1) Y_(lm) on the unit 2-sphere, multiplicity 2 l + 1 |
| Weyl law | N(lambda) ~ (omega_n vol(U)/(2 pi)**n) lambda**(n/2) for Dirichlet Laplacian eigenvalues counting function as lambda -> inf, omega_n volume of unit n-ball |
| Fourier symbol of Laplacian | Delta -> -abs(k)**2, nabla . -> i k . , nabla -> i k |
| Helmholtz operator | (Delta + k**2) u = 0 with fundamental solution e**(i k r)/(4 pi r) (outgoing, 3D, e**(-i w t) convention) |
| Modified Helmholtz / Yukawa | (Delta - m**2) G = delta gives G = -e**(-m r)/(4 pi r) in 3D |
| Poisson problem | -Delta u = f in U, u = 0 on boundary has unique solution u = integral G(x,y) f(y) dy with Green's function G |
| Divergence form elliptic operator | L u = -nabla . (A(x) nabla u) with A symmetric positive definite (conductivity, diffusion tensor) |
| Divergence form with lower order | L u = -nabla . (A nabla u) + b . nabla u + c u |
| Non-divergence form | L u = -a_(ij) d_i d_j u + b_i d_i u + c u, relation: -nabla . (A nabla u) = -a_(ij) d_ij u - (d_j a_(ij)) d_i u |
| Heat equation | d u/dt = nabla . (kappa nabla u) = kappa Delta u for constant kappa |
| Wave equation | d**2 u/dt**2 = c**2 Delta u = c**2 nabla . (nabla u) |
| Schrodinger Laplacian | i hbar d psi/dt = -(hbar**2/(2 m)) Delta psi + V psi |
| Vector Laplacian split | Delta F = nabla (nabla . F) - nabla x nabla x F separates the longitudinal and transverse parts of Delta F |
| Green's function in R**n | Phi(x) = -1/((n - 2) omega_(n-1) abs(x)**(n-2)) (n >= 3) and Phi(x) = (1/(2 pi)) ln abs(x) (n = 2) satisfy Delta Phi = delta |
| Surface area of unit sphere | omega_(n-1) = 2 pi**(n/2)/Gamma(n/2) (area of S**(n-1), omega_1 = 2 pi, omega_2 = 4 pi) |

==================== DISTRIBUTIONAL DIVERGENCE, SOBOLEV SPACES AND THEOREMS ====================

Distributional and Weak Divergence:

Distributional Divergence Definition: <div F, phi> = -<F, nabla phi> for F in L**1_loc(R**n; R**n) and test functions phi in C_c**infty
Coulomb Distribution Identity: div (r_vec/r**3) = 4 pi delta**3(r) in R**3 (equivalently Delta (1/r) = -4 pi delta**3(r))
Newtonian Kernel nD: div (r_vec/r**n) = omega_(n-1) delta**n(r) in R**n with omega_(n-1) = 2 pi**(n/2)/Gamma(n/2) the area of the unit sphere S**(n-1)
Logarithmic Source in 2D: div (r_vec/r**2) = 2 pi delta**2(r) in R**2 (Delta ln r = 2 pi delta)
Fundamental Solution of Laplacian: Delta Phi = delta with Phi = -1/(4 pi r) in 3D and Phi = (1/(2 pi)) ln r in 2D
1D Fundamental Solution: d**2/dx**2 (abs(x)/2) = delta(x), div in 1D of H(x) is delta(x)
Divergence of Heaviside Field: div (H(x_1) e_1) = delta(x_1) in R**n
Divergence of Vector with Jump: for F = F_+ on side n.x > c and F_- on the other side, div F = {div F} + [F . n] delta(n . x - c) with jump [F . n] = (F_+ - F_-) . n
Surface Delta Convention: delta_S defined by <delta_S, phi> = integral_S phi dS, and div(F H(g)) = H(g) div F + (F . nabla g) delta(g)
Dipole Layer Divergence: div (p delta(r - r_0)) = -(p . nabla) delta(r - r_0) (gives the electric dipole charge density rho = -p . nabla delta)
Point Source Flow 3D: v = (Q/(4 pi)) r_vec/r**3 has div v = Q delta**3(r) (volume source of strength Q per unit time)
Point Source Flow 2D: v = (Q/(2 pi)) r_vec/r**2 has div v = Q delta**2(r) (source of strength Q per unit length)
Line Source 3D: v = (q/(2 pi rho)) e_rho (line source along z) has div v = q delta**2(rho)
Dipole Source Flow: velocity v = nabla phi with phi = -(p . nabla)(1/(4 pi r)) (a source-sink dipole of moment p) satisfies div v = Delta phi = (p . nabla) delta**3(r) in D' (and div v = 0 for r > 0)
Dipole Charge Density: an ideal electric dipole p at the origin has charge density rho = -p . nabla delta**3(r), so div E = rho/eps_0 distributionally
Weak Divergence Definition: G in L**2 is the weak divergence of F in L**2 if integral(G phi dV) = -integral(F . nabla phi dV) for all phi in C_c**infty
H(div) Space: H(div; U) = {F in L**2(U; R**n): div F in L**2(U)} with graph norm norm(F)**2 + norm(div F)**2
Normal Trace Theorem: the map F -> F . n|_(dU) extends from C**infty(closure U) to a bounded surjection H(div; U) -> H**(-1/2)(dU) for Lipschitz U
Green Formula in H(div): integral_U (div F) q dV + integral_U F . nabla q dV = <F . n, q>_(dU) for F in H(div; U), q in H**1(U)
Normal Continuity: piecewise smooth F is in H(div) iff the normal component F . n is continuous across interfaces (tangential component may jump)
H0(div): closure of C_c**infty in H(div), equal to {F in H(div): F . n = 0 on dU}
Divergence is Onto L2: for bounded Lipschitz U, div: H(div; U) -> L**2(U) is surjective, and onto L**2_0(U) (zero mean) from H**1_0(U; R**n) (Bogovskii operator)
Bogovskii Operator: for f in L**2_0(U) there exists v in H**1_0(U; R**n) with div v = f and norm(v)_(H**1) <= C norm(f)_(L**2) (C depends on U)
Inf-Sup (LBB) Condition: inf_(q in L**2_0) sup_(v in H**1_0) integral(q div v dV)/(norm(q)_(L**2) norm(v)_(H**1)) >= beta > 0 on bounded Lipschitz domains (Necas, Bogovskii)
Sobolev Space of Divergence-Free Fields: H_div = closure of {v in C_c**infty: div v = 0} in L**2, equal to {v in L**2: div v = 0, v . n = 0}
Helmholtz-Weyl Decomposition: L**2(U; R**n) = H_div (+) {nabla p: p in H**1(U)} (Leray, orthogonal)
Leray Projector: P: L**2 -> H_div defined by P F = F - nabla p where Delta p = div F in U with d p/d n = F . n on dU
Divergence-Free Extension by Zero: if div F = 0 in U then the extension of F by zero is divergence-free in R**n (in D') iff F . n = 0 on the boundary
Distribution Derivative Commutes: curl and div commute with convolution: div(F * rho) = (div F) * rho for mollifiers rho
Div-Curl Regularity: on a smooth bounded domain, F in L**p with div F in L**p, curl F in L**p and F . n = 0 (or n x F = 0) satisfies F in W**(1,p) for 1 < p < inf
Div-Curl Lemma (Compensated Compactness): if F_k -> F weakly in L**2, G_k -> G weakly in L**2, with div F_k and curl G_k bounded in L**2 (or compact in H**(-1)) then F_k . G_k -> F . G in the sense of distributions (Murat-Tartar)
Weak Continuity of Determinant: det(nabla u_k) -> det(nabla u) in D' for u_k -> u weakly in W**(1,p), p > n, from the divergence structure of det
Div-Curl Estimate: norm(F)_(H**1) <= C (norm(div F)_(L**2) + norm(curl F)_(L**2) + norm(F . n)_(H**(1/2)(dU)) + norm(F)_(L**2)) for F in H**1(U) on a smooth bounded domain
Gaffney Inequality: norm(nabla F)_(L**2)**2 <= C (norm(div F)**2 + norm(curl F)**2 + norm(F)**2) for F . n = 0 or n x F = 0 on boundary

Divergence Theorem and Integral Identities:

Gauss-Ostrogradsky Divergence Theorem Statement: for a bounded domain V in R**n with piecewise C**1 boundary and outward unit normal n, and F in C**1(closure V; R**n), integral_V div F dV = oint_(dV) F . n dS
Divergence Theorem Lipschitz Domain: holds for F in W**(1,1)(V; R**n) with trace on Lipschitz boundary
Divergence Theorem Unbounded Domain: integral_(R**n) div F dV = 0 if abs(F) = o(r**(1-n)) at infinity (F in C**1)
Divergence Theorem with Point Singularities: if F is C**1 except at points x_k in V then integral over V minus small balls of div F dV = oint_(dV) F . n dS - sum_k oint_(S_eps(x_k)) F . n dS (spheres S_eps(x_k) oriented with outward normal from x_k), with the limit eps -> 0 taken
Divergence Theorem in 2D: iint_D div F dA = oint_(dD) F . n ds with n the outward normal (equivalent to Green's theorem for the 90-degree rotated field)
Gradient Theorem Volume Form: integral_V nabla phi dV = oint_(dV) phi n dS
Curl Theorem Volume Form: integral_V nabla x F dV = oint_(dV) n x F dS
Integration by Parts Scalar-Vector: integral_V phi div F dV = oint_(dV) phi F . n dS - integral_V F . nabla phi dV
Tensor Divergence Theorem: integral_V div T dV = oint_(dV) T n dS (row convention (div T)_i = d_j T_(ij))
Divergence Theorem for Dyad: integral_V (a (nabla . b) + (b . nabla) a) dV = oint_(dV) a (b . n) dS
Green's First Identity: integral_V (phi Delta psi + nabla phi . nabla psi) dV = oint_(dV) phi (d psi/d n) dS
Green's Second Identity: integral_V (phi Delta psi - psi Delta phi) dV = oint_(dV) (phi d psi/d n - psi d phi/d n) dS
Green's Third Identity: for u in C**2(closure V) and x in V, u(x) = integral_V Phi(x - y) Delta u(y) dV_y + oint_(dV) (u d Phi/d n_y - Phi d u/d n_y) dS_y with Phi the fundamental solution of Delta
Green's Representation Formula (Poisson Problem): u(x) = integral_V G(x,y) (-Delta u)(y) dV_y - oint_(dV) u (d G/d n_y) dS_y for Dirichlet Green's function G (G = 0 on boundary, -Delta G = delta)
Gauss Law for Gravity: oint_(dV) g . n dS = -4 pi G M_(enc) for g = -nabla Phi with Delta Phi = 4 pi G rho
Newton Shell Theorem from Gauss: for spherical symmetry g(r) = -G M(r)/r**2 and zero field inside a thin uniform shell
Gauss Law Electrostatics: oint_(dV) E . n dS = Q_(enc)/eps_0
Mean Value Theorem from Divergence Theorem: for harmonic u, d/dr ((1/area(S_r)) oint_(S_r) u dS) = (1/area(S_r)) oint_(S_r) d u/d n dS = (1/area(S_r)) integral_(B_r) Delta u dV = 0
Neumann Compatibility Condition: Delta u = f in V with d u/d n = g on dV is solvable only if integral_V f dV = oint_(dV) g dS (Fredholm alternative, solution unique up to a constant)
Fredholm Alternative for Poisson Neumann: kernel of the Neumann Laplacian is the constants, so solvability requires f orthogonal to constants in the compatible sense above
Dirichlet Uniqueness from Green's First Identity: Delta u = 0, u = 0 on dV gives integral(abs(nabla u)**2) = 0 so u = 0
Robin Condition Energy: -Delta u = f, d u/d n + alpha u = 0 (alpha > 0) gives integral abs(nabla u)**2 + alpha oint u**2 = integral f u
Energy Identity for Heat Equation: d/dt (1/2) integral u**2 dV = -kappa integral abs(nabla u)**2 dV + oint kappa u d u/d n dS
Maximum Principle from Green: if Delta u = 0 and u in C**2, Hopf lemma at boundary maximum gives d u/d n > 0 unless u is constant
Reynolds Transport Theorem: d/dt integral_(V(t)) f dV = integral_(V(t)) (d f/dt + nabla . (f v)) dV = integral_(V(t)) d f/dt dV + oint_(dV(t)) f v . n dS for V(t) moving with velocity v
Reynolds Transport (Material Form): d/dt integral_(V(t)) rho phi dV = integral_(V(t)) rho D phi/Dt dV when d rho/dt + nabla . (rho v) = 0 (material volume)
Leibniz Integral Rule 1D: d/dt integral_(a(t))^(b(t)) f(x,t) dx = f(b,t) b'(t) - f(a,t) a'(t) + integral_(a(t))^(b(t)) d f/dt dx
Leibniz Rule Surface Form: d/dt integral_(V(t)) f dV = integral_V d f/dt dV + oint_(dV) f w . n dS with w the boundary velocity
Euler Expansion Formula: D J/Dt = J nabla . v for the Jacobian J = det(dx/dX) of the material map (Lagrangian volume ratio)
Piola Identity: nabla_X . (J F**(-T)) = 0 for the deformation gradient F = nabla_X x (cofactor divergence-free)
Nanson Formula: n da = J F**(-T) N dA relating deformed and reference oriented area elements
Helmholtz Decomposition Theorem: F = nabla phi + nabla x A with phi = -(1/(4 pi)) integral(div F(y)/abs(x - y) dV_y) (+ boundary terms) and A = (1/(4 pi)) integral(curl F(y)/abs(x - y) dV_y) for decaying F
Helmholtz Decomposition Scalar Potential: Delta phi = div F, with phi = integral Phi(x - y) div F(y) dV_y, Phi = -1/(4 pi r)
Hodge Decomposition of 1-Forms: alpha = d f + delta beta + h with h harmonic on a compact manifold (div-free part delta beta, curl-free part d f)
Hodge Decomposition Bounded Domain: F = nabla p + curl A + h with h in the finite-dimensional space of harmonic fields (div h = 0, curl h = 0, tangential boundary conditions)
Stokes-Cartan Theorem: integral_M d omega = integral_(dM) omega for oriented compact M with boundary and omega a smooth (n-1)-form
Divergence Theorem from Stokes-Cartan: apply to omega = i_X vol: d omega = (div X) vol and omega restricted to dM = (X . n) dsigma
Divergence Theorem as FTC: n = 1, V = (a,b): integral(a..b) F' dx = F(b) - F(a)
Weighted Divergence Theorem: integral_V div(w F) dV = oint_(dV) w F . n dS for a density w, so integral_V w div F dV = oint w F . n dS - integral_V F . nabla w dV
Pohozaev Identity: for -Delta u = f(u) in bounded star-shaped V with u = 0 on dV and F(s) = integral(0..s) f, n integral_V F(u) dV - ((n - 2)/2) integral_V u f(u) dV = (1/2) oint_(dV) (x . n) (d u/d n)**2 dS
Rellich Identity: for u in H**2 with u = 0 on dV, integral_V Delta u (x . nabla u) dV = ((n - 2)/2) integral_V abs(nabla u)**2 dV + (1/2) oint_(dV) (x . n) (d u/d n)**2 dS
Rellich Identity with Constant Field: for harmonic u in V, oint_(dV) ((h . nabla u)(d u/d n) - (1/2)(h . n) abs(nabla u)**2) dS = 0 for every constant vector h (since div((h . nabla u) nabla u - (1/2) abs(nabla u)**2 h) = (h . nabla u) Delta u)
Noether Current Conservation: a continuous symmetry of the action gives a current j**mu with d_mu j**mu = 0 on shell, hence dQ/dt = 0 for Q = integral(j**0 d**3 x) with vanishing flux at infinity
Energy-Momentum Conservation: d_mu T**(mu nu) = 0 on shell for translation-invariant field theories (divergence-free stress-energy tensor)
Local Charge Conservation: d rho/dt + nabla . J = 0 follows from Maxwell equations since nabla . (nabla x H) = 0
Conservation Laws General: any equation d u/dt + nabla . F(u) = 0 has d/dt integral_V u dV = -oint F . n dS (conserved quantity when flux vanishes)
Level Set Flux Derivative: by the coarea formula d/dc integral_(g < c) h dV = integral_(g = c) h/abs(nabla g) dS for smooth g with nabla g != 0 on the level set
Coarea Formula: integral_(R**n) f abs(nabla g) dV = integral_R (integral_(g = c) f dS) dc (smooth g, f integrable)

==================== LARGE TABLE OF DIVERGENCES OF STANDARD FIELDS ====================

Divergences of Polynomial, Linear and Elementary Fields:

| vector field F | divergence |
|---|---|
| F = (x, y, z) | 3 |
| F = (x, y) in R**2 | 2 |
| F = (x, 0, 0) | 1 |
| F = (y, 0, 0) | 0 |
| F = (x, -y, 0) | 0 (hyperbolic stagnation flow) |
| F = (x, y, -2 z) | 0 (axisymmetric stagnation flow) |
| F = (a x, a y, a z) | 3 a |
| F = (x**2, y**2, z**2) | 2 (x + y + z) |
| F = (x y, y z, z x) | x + y + z |
| F = (y z, z x, x y) | 0 |
| F = (x**2 y, y**2 z, z**2 x) | 2 x y + 2 y z + 2 z x |
| F = (x**3, y**3, z**3) | 3 (x**2 + y**2 + z**2) |
| F = (y**2, z**2, x**2) | 0 |
| F = (sin x, sin y, sin z) | cos x + cos y + cos z |
| F = (e**x, e**y, e**z) | e**x + e**y + e**z |
| F = (sin y, cos z, sin x) | 0 |
| F = (x e**y, y e**z, z e**x) | e**y + e**z + e**x |
| F = (cos x cos y, sin x sin y, 0) | -sin x cos y + sin x cos y = 0 |
| F = (x, y, z)/(1 + r**2) | (3 + r**2)/(1 + r**2)**2 |
| F = (x, y, z) e**(-r**2) | (3 - 2 r**2) e**(-r**2) |
| F = (x, y, z) e**(-r**2/2) in R**3 | (3 - r**2) e**(-r**2/2) |
| F = x/abs(x) in R**n | (n - 1)/r (unit radial field) |
| F = (x, y, z) abs(r)**p | (3 + p) r**p |
| F = (x, y, z)/r**3 | 0 for r > 0, 4 pi delta**3(r) in D' |
| F = (x, y)/r**2 in R**2 | 0 for r > 0, 2 pi delta**2(r) in D' |
| F = (x, y, z)/r in R**3 | 2/r |
| F = (x, y, z)/r**2 | 1/r**2 |
| F = f(r) r_hat in R**3 | f' + 2 f/r |
| F = r_hat/r**2 | 0 (r > 0) |
| F = r_hat/r | 1/r**2 |
| F = r_hat r**p in R**3 | (p + 2) r**(p-1) |
| F = A x with constant matrix A | tr(A) |
| F = A x with A skew | 0 |
| F = A x with A symmetric trace-free | 0 |
| F = omega x r | 0 (rigid rotation is incompressible) |
| F = grad u | Delta u |
| F = grad u with u = x**2 + y**2 + z**2 | 6 |
| F = grad (x y z) | 0 (Delta of x y z is 0) |
| F = grad (r**2/2) | n |
| F = grad(e**x sin y) | 0 (harmonic u = e**x sin y) |
| F = grad (ln r) in R**2 | 0 for r > 0, 2 pi delta**2 |
| F = grad (1/r) in R**3 | 0 for r > 0, -4 pi delta**3 |
| F = curl A | 0 |
| F = grad phi x grad psi | 0 |
| F = a x r | 0 |
| F = (-y, x, 0)/(x**2 + y**2) | 0 for (x,y) != 0 (vortex field is solenoidal) |
| F = (-y, x, 0) f(x**2 + y**2) | 0 for any C**1 f (swirl fields) |
| F = f(rho) e_phi in cylindrical | 0 |
| F = f(rho) e_rho in cylindrical | f' + f/rho |
| F = f(z) e_z | f'(z) |
| F = f(rho, z) e_z | d f/dz |
| F = f(r, theta) e_phi in spherical | 0 |
| F = f(r) e_theta in spherical | (cot theta/r) f(r) |
| F = f(r) e_phi | 0 |
| F = (g(theta)/r**2) e_r in spherical (axisymmetric) | 0 for r > 0 (the radial term (1/r**2) d(g)/dr vanishes) |
| F = (u(y), 0, 0) shear | 0 |
| F = (U, V, W) constant | 0 |
| F = (y, -x)/r (unit swirl) | 0 |
| F = (x z, y z, -z**2) | 0 |
| F = (x z, y z, -(x**2 + y**2)/2) | 2 z |
| F = (x, y, 0) in R**3 | 2 |

Divergences of Fluid, Vortex and Source Fields:

| field | divergence |
|---|---|
| Uniform flow (U, V, W) | 0 |
| Couette flow (U y/h, 0, 0) | 0 |
| Plane Poiseuille flow (G (h**2 - y**2)/(2 mu), 0, 0) | 0 |
| Pipe Poiseuille flow (0, 0, w_0 (1 - rho**2/R**2)) | 0 |
| Solid-body rotation (-Omega y, Omega x, 0) | 0 |
| Free vortex (Gamma/(2 pi rho)) e_phi | 0 for rho > 0 |
| Rankine vortex (purely azimuthal) | 0 |
| Lamb-Oseen vortex | 0 |
| Burgers vortex velocity (-a x/2, -a y/2, a z) plus swirl | 0 (radial part gives -a, axial part +a) |
| Stagnation flow (a x, -a y) | 0 |
| Plane stagnation point flow (a x, a y) | 2 a (source-like expansion, not incompressible) |
| Axisymmetric stagnation (a x, a y, -2 a z) | 0 |
| Taylor-Green 2D (sin x cos y, -cos x sin y) | 0 |
| Taylor-Green 3D (sin x cos y cos z, -cos x sin y cos z, 0) | 0 |
| Kolmogorov flow (sin(k y), 0, 0) | 0 |
| ABC flow (A sin z + C cos y, B sin x + A cos z, C sin y + B cos x) | 0 |
| Ekman spiral (u(z), v(z), 0) | 0 |
| Hill's vortex interior velocity | 0 (stream-function velocity field) |
| Stokes stream function velocity v_rho = -(1/rho) d Psi/dz, v_z = (1/rho) d Psi/d rho | 0 identically |
| Planar field (d psi/dy, -d psi/dx) | 0 |
| Point source flow in 3D (Q/(4 pi)) r_hat/r**2 | 0 for r > 0, Q delta**3(r) |
| Point source flow in 2D (Q/(2 pi)) r_hat/r | 0 for r > 0, Q delta**2(r) |
| Line source (q/(2 pi rho)) e_rho | 0 for rho > 0, q delta**2(rho) |
| Point sink (-Q/(4 pi)) r_hat/r**2 | -Q delta**3(r) |
| Source-sink doublet potential flow (nabla of p . r/(4 pi r**3) type) | 0 for r > 0 (gradient of a harmonic function) |
| Uniform flow plus source (Rankine half-body) | U e_x + (Q/(4 pi)) r_hat/r**2: div = Q delta**3(r) |
| Flow past sphere (potential) | div v = 0 for r > a (grad of harmonic potential) |
| Potential vortex pair | 0 away from vortices |
| Radial expansion (Hubble flow) H r_vec | 3 H |
| Cosmological expansion in R**n | H r_vec has divergence n H |
| Shear plus axial strain (a y, 0, b z) | b (not incompressible unless b = 0) |
| Swirl field (-y, x)/(1 + r**2) | 0 |
| Gaussian blob velocity grad e**(-r**2) | Delta e**(-r**2) = (4 r**2 - 2 n) e**(-r**2) in R**n |
| Heat flux q = -k grad T with T the 3D heat kernel (4 pi kappa t)**(-3/2) e**(-r**2/(4 kappa t)) | div q = -k Delta T = -(k/kappa) d T/dt (kappa = k/(rho c)) |
| Heat kernel flux q = -k grad G_t with G_t the heat kernel of d u/dt = kappa Delta u | div q = -k Delta G_t = -(k/kappa) d G_t/dt |
| Darcy flow v = -(K/mu) nabla p, p = -(Q mu/(2 pi K h)) ln r | 0 for r > 0 (radial well flow), Q/h delta**2 at the well |
| Gravitational field g = -G M r_vec/r**3 | 0 outside mass, -4 pi G M delta**3(r) |
| Gravitational field inside uniform sphere g = -(4 pi G rho/3) r_vec | -4 pi G rho |

Divergences of Electromagnetic and Other Physical Fields:

| field | divergence |
|---|---|
| Point charge E = q r_vec/(4 pi eps_0 r**3) | (q/eps_0) delta**3(r) |
| Uniformly charged ball field E = rho_0 r_vec/(3 eps_0) inside | rho_0/eps_0 |
| Uniformly charged ball field outside E = Q r_vec/(4 pi eps_0 r**3) | 0 for r > R |
| Infinite line charge E = (lambda/(2 pi eps_0 rho)) e_rho | (lambda/eps_0) delta**2(rho) |
| Infinite plane charge E = (sigma/(2 eps_0)) sign(z) e_z | (sigma/eps_0) delta(z) |
| Electric dipole field E = (1/(4 pi eps_0)) (3 (p . r_hat) r_hat - p)/r**3 | 0 for r > 0 (distributionally div E = -(p . nabla) delta**3/eps_0 plus the contact term of the dipole) |
| Parallel-plate capacitor field E = (sigma/eps_0) e_z between plates | 0 between plates, (sigma/eps_0) delta(z - z_plate) jumps on the plates |
| Magnetic field of wire (mu_0 I/(2 pi rho)) e_phi | 0 |
| Magnetic dipole field B (with the contact term (2 mu_0/3) m delta**3(r)) | 0 everywhere in D' (div B = 0) |
| Uniform magnetic field B_0 | 0 |
| Magnetic field of solenoid | 0 (inside uniform field, outside zero, no monopoles) |
| Dirac monopole field g r_hat/r**2 | 4 pi g delta**3(r) (violates div B = 0; requires the string) |
| Electric field of plane wave E_0 e**(i (k . r - w t)) | i (k . E_0) e**(...) = 0 for transverse waves k . E_0 = 0 |
| Poynting vector S = E x H | H . (curl E) - E . (curl H) = -H . dB/dt - E . dD/dt - E . J (Poynting theorem) |
| Time-averaged Poynting vector of a lossless plane wave | 0 (uniform, div S = 0) |
| Displacement field D = eps E | rho_free (Gauss law in media) |
| Polarization P | -rho_bound = div P |
| Bound current J_b = curl M | div J_b = 0 |
| Gradient of potential for harmonic V | div(-grad V) = 0 where Delta V = 0 |
| Poisson electrostatics | div(-eps grad V) = rho_free |
| Navier-Stokes viscous stress div | div(2 mu S) = mu Delta v + mu grad(div v) (constant mu, S symmetric gradient) |
| Divergence of viscous stress incompressible | div(2 mu S) = mu Delta v (div v = 0) |
| Cauchy stress equilibrium | div sigma + f = 0 |
| Linear elasticity Navier operator | div(C : eps(u)) = (lambda + mu) grad(div u) + mu Delta u (isotropic homogeneous) |
| Divergence of strain tensor symmetric gradient | div(sym nabla u) = (1/2)(Delta u + nabla (div u)) |
| Maxwell stress tensor T_M (electric plus magnetic parts) | div T_M = rho E + J x B + eps_0 mu_0 dS/dt with S = E x H (force density on charges plus field momentum rate) |
| Stress-energy of electromagnetism | d_mu T**(mu nu) = -F**(nu lambda) J_lambda (Lorentz force density; overall sign depends on the signature convention) |
| Einstein tensor divergence | nabla_mu G**(mu nu) = 0 (contracted Bianchi identity) |
| Divergence of Ricci tensor | nabla_mu R**(mu nu) = (1/2) nabla**nu R (contracted Bianchi) |
| Metric compatibility | nabla_mu g**(mu nu) = 0 |
| Killing vector divergence | nabla_mu K**mu = 0 for Killing K (isometries preserve volume) |
| Conformal Killing vector K with L_K g = 2 phi g | nabla . K = n phi |

==================== PHYSICAL LAWS, CONSERVATION LAWS AND PDES IN DIVERGENCE FORM ====================

Continuity, Transport and Conservation Laws:

Continuity Equation Mass: d rho/dt + nabla . (rho v) = 0 (conservation of mass for density rho and velocity v)
Continuity Equation Material Derivative Form: D rho/Dt + rho nabla . v = 0 with D/Dt = d/dt + v . nabla
Incompressibility Condition: nabla . v = 0 iff D rho/Dt = 0 (volume-preserving flow); constant density implies nabla . v = 0
Charge Conservation: d rho_e/dt + nabla . J = 0
Probability Conservation: d rho/dt + nabla . j = 0 with j = (hbar/m) Im(psi* nabla psi) and rho = abs(psi)**2 (Schrodinger)
Energy Conservation Poynting: d u/dt + nabla . S = -J . E with u = (1/2)(eps_0 E**2 + B**2/mu_0) and S = E x B/mu_0
Momentum Conservation Cauchy: d(rho v)/dt + nabla . (rho v (x) v - sigma) = rho g (sigma Cauchy stress, row convention)
Momentum Equation Non-Conservative Form: rho (d v/dt + (v . nabla) v) = nabla . sigma + rho g
Energy Equation Fluid: d E/dt + nabla . ((E + p) v) = nabla . (sigma_v v) + nabla . (k nabla T) + rho g . v with E = rho (e + abs(v)**2/2)
Heat Equation Divergence Form: rho c d T/dt = nabla . (k nabla T) + q (q volumetric source, Fourier law q_flux = -k nabla T)
Fourier Law: q_flux = -k nabla T and the energy balance d(rho e)/dt + nabla . q_flux = q
Fick's Law and Diffusion: J = -D nabla c, d c/dt = nabla . (D nabla c) + R
Convection-Diffusion Equation: d c/dt + nabla . (v c - D nabla c) = s (conservative form), equivalent to d c/dt + v . nabla c = nabla . (D nabla c) + s for nabla . v = 0
Advection Form vs Conservative Form: d c/dt + v . nabla c = d c/dt + nabla . (v c) - c nabla . v
Darcy Flow: v = -(K/mu) nabla p with nabla . v = q gives the elliptic equation -nabla . ((K/mu) nabla p) = q
Richards Equation: d theta/dt = nabla . (K(theta) nabla (psi + z)) (unsaturated flow, conservative form)
Poisson-Boltzmann: -nabla . (eps nabla phi) = rho_f + sum_i q_i n_i e**(-q_i phi/(k T))
Gauss Law Electric: nabla . E = rho/eps_0 and nabla . D = rho_free
Gauss Law Magnetic: nabla . B = 0 (no magnetic monopoles)
Gauss Law Gravity: nabla . g = -4 pi G rho with g = -nabla Phi and Delta Phi = 4 pi G rho
Poisson Equation Electrostatics: Delta V = -rho/eps_0
Poisson Equation in Media: nabla . (eps nabla V) = -rho_free
Magnetostatics Constraint: nabla . B = 0 with Coulomb gauge nabla . A = 0, Delta A = -mu_0 J
Navier-Stokes Incompressible: d v/dt + (v . nabla) v = -(1/rho) nabla p + nu Delta v + g with nabla . v = 0
Navier-Stokes Compressible: d(rho v)/dt + nabla . (rho v (x) v + p I - tau) = rho g with tau = mu (nabla v + nabla v**T) + lambda (nabla . v) I
Stokes Equations: -mu Delta v + nabla p = f, nabla . v = 0 (creeping flow)
Poisson Pressure Equation: for incompressible Navier-Stokes without body force, taking the divergence of the momentum equation gives Delta p = -rho d_i v_j d_j v_i = rho (abs(omega)**2/2 - norm(S)_F**2)
Pressure Poisson Q-Form: Delta p = 2 rho Q with Q = (1/2)(norm(Omega)_F**2 - norm(S)_F**2) for incompressible flow without body force divergence
Neumann Pressure Boundary Condition: d p/d n = rho (nu Delta v + g - d v/dt) . n on rigid boundary from the momentum equation
Compatibility Condition Incompressible Flow: oint_(dV) v . n dS = 0 for boundary data in incompressible flow (total in/out flux zero)
Euler Equations 1D Conservative Form: d U/dt + d F(U)/dx = 0 with U = (rho, rho u, E), F = (rho u, rho u**2 + p, (E + p) u)
Euler Equations nD Conservative Form: d U/dt + nabla . F(U) = 0 with fluxes F_i = (rho v_i, rho v v_i + p e_i, (E + p) v_i)
Ideal Gas Closure: p = (gamma - 1)(E - (1/2) rho abs(v)**2) and sound speed c = sqrt(gamma p/rho)
Hyperbolic Conservation Law: d u/dt + nabla . f(u) = 0 (scalar, f: R -> R**n flux, entropy solutions via Kruzhkov)
Burgers Equation: d u/dt + d(u**2/2)/dx = 0 (conservative), characteristic speed u
Rankine-Hugoniot Condition: a shock x = s(t) of d u/dt + d f(u)/dx = 0 satisfies s [u] = [f(u)], i.e. s = (f(u_R) - f(u_L))/(u_R - u_L)
Rankine-Hugoniot for Burgers: s = (u_L + u_R)/2 with Lax admissibility u_L > u_R
Rankine-Hugoniot Multi-D: for a discontinuity across a surface moving with normal speed s, s [U] = [F . n] (jump of flux normal component)
Rankine-Hugoniot Euler Mass: s [rho] = [rho u], momentum s [rho u] = [rho u**2 + p], energy s [E] = [(E + p) u]
Lax Entropy Condition: f'(u_L) > s > f'(u_R) for a genuine shock of a convex scalar flux
Oleinik Entropy Condition: (u(x+h,t) - u(x,t))/h <= C/t for convex flux (one-sided Lipschitz bound)
Entropy Inequality: d eta(u)/dt + nabla . q(u) <= 0 for convex entropy eta with entropy flux q, q' = eta' f'
Shallow Water Equations: d h/dt + nabla . (h u) = 0, d (h u)/dt + nabla . (h u (x) u + (g/2) h**2 I) = -g h nabla b (bed topography b)
Shallow Water Energy Balance: for flat bed and smooth solutions d/dt (h abs(u)**2/2 + g h**2/2) + nabla . (u (h abs(u)**2/2 + g h**2)) = 0
Traffic Flow LWR: d rho/dt + d(rho v(rho))/dx = 0 (conservation of cars, flux q = rho v(rho))
Fokker-Planck Equation: d p/dt = -nabla . (f p) + (1/2) d_i d_j (D_(ij) p) = -nabla . (f p - (1/2) nabla . (D p))
Fokker-Planck as Continuity: d p/dt + nabla . (p v_eff) = 0 with effective velocity v_eff = f - (1/2) D nabla log p (for constant isotropic D)
Liouville Equation: d f/dt + nabla_x . (v f) + nabla_p . (F f) = 0 (phase-space density continuity)
Liouville Theorem: for Hamiltonian flow div_z(X_H) = d/dq (d H/dp) - d/dp (d H/dq) = 0 so density is conserved along trajectories, D f/Dt = 0
Vlasov Equation: d f/dt + v . nabla_x f + (q/m)(E + v x B) . nabla_v f = 0 and nabla_v . (v x B) = 0 so the force term is divergence-free in velocity space
Vlasov-Poisson System: d f/dt + v . nabla_x f - nabla_x phi . nabla_v f = 0, Delta phi = integral f dv - rho_b
Boltzmann Equation: d f/dt + v . nabla_x f + (F/m) . nabla_v f = Q(f, f) with collision conservation of mass, momentum, energy
Kramers-Moyal Expansion: d p/dt = sum_(k>=1) ((-1)**k/k!) d**k (D_k p)/d x**k in 1D (conservative form, D_k the k-th jump moment rate)
Continuity Equation for Gradient Flow: d rho/dt = nabla . (rho nabla (delta F/delta rho)) (Wasserstein gradient flow)
Porous Medium Equation: d u/dt = Delta (u**m) = nabla . (m u**(m-1) nabla u)
Allen-Cahn / Cahn-Hilliard: d u/dt = Delta u - W'(u) (nonconserved) and d u/dt = Delta (W'(u) - eps**2 Delta u) = nabla . (M nabla mu) (conserved)
Reaction-Diffusion: d u/dt = nabla . (D nabla u) + R(u) (flux form with sources)
Linear Elasticity Equilibrium: nabla . sigma + f = 0 with sigma = C : eps(u), eps = sym nabla u
Elastodynamics: rho d**2 u/dt**2 = nabla . sigma + f
Lame-Navier Equation: (lambda + mu) nabla (nabla . u) + mu Delta u + f = rho d**2 u/dt**2
Beltrami-Michell Equations: in elastostatics with constant Poisson ratio nu and constant body force, Delta sigma + (1/(1 + nu)) nabla nabla (tr sigma) = 0
Hydrostatic Equilibrium: nabla p = rho g, taking the divergence: Delta p = nabla . (rho g)
Ideal MHD Magnetic Field Constraint: nabla . B = 0 preserved by dB/dt = nabla x (v x B) since nabla . (nabla x ...) = 0
MHD Momentum Conservative Form: d(rho v)/dt + nabla . (rho v v + (p + B**2/(2 mu_0)) I - B B/mu_0) = 0
Resistive MHD: d B/dt = nabla x (v x B) - nabla x (eta nabla x B) with nabla . B = 0 preserved
Maxwell Wave Divergence Conditions: nabla . E = 0 and nabla . B = 0 (free space, no charges) imply transverse plane waves k . E_0 = 0
Divergence of Current Density Steady: nabla . J = 0 in steady conduction, J = sigma E, so nabla . (sigma nabla V) = 0
Complex Permittivity Divergence: nabla . ((eps + i sigma/w) E) = 0 for time-harmonic fields in a conducting medium without free charge

Kinetic Moments: taking moments of a kinetic equation (Boltzmann, Vlasov) over velocity yields balance laws d_t U + nabla . F(U) = source in divergence form

==================== NUMERICAL DIVERGENCE, FINITE VOLUME, MIXED ELEMENTS AND PROJECTION METHODS ====================

Finite Difference, Finite Volume and Staggered Grids:

Central Difference Divergence: (div F)_(i,j,k) approx (F_x(i+1,j,k) - F_x(i-1,j,k))/(2 dx) + (F_y(i,j+1,k) - F_y(i,j-1,k))/(2 dy) + (F_z(i,j,k+1) - F_z(i,j,k-1))/(2 dz), truncation error O(h**2)
Staggered (MAC) Divergence: (div u)_(i,j) = (u_(i+1/2,j) - u_(i-1/2,j))/dx + (v_(i,j+1/2) - v_(i,j-1/2))/dy with face-centred velocities (second-order, compact)
MAC Grid Layout: pressure at cell centres, u at vertical faces (i+-1/2,j), v at horizontal faces (i,j+-1/2) (Harlow-Welch), avoids pressure checkerboarding
Collocated Grid Checkerboard Problem: central div-grad on a collocated grid decouples odd and even points (null space of wide stencil Laplacian); fixed by Rhie-Chow interpolation
Fourth-Order Divergence Stencil: (-f(x+2h) + 8 f(x+h) - 8 f(x-h) + f(x-2h))/(12 h) per direction, error O(h**4)
Finite Volume Divergence: (div_h F)_K = (1/vol(K)) sum_(e in dK) F_e . n_(K,e) area(e)
Finite Volume Conservation: sum_K vol(K) (div_h F)_K = sum_(boundary faces e) F_e . n_e area(e) (interior fluxes telescope)
Finite Volume Update: u_K**(n+1) = u_K**n - (dt/vol(K)) sum_(e in dK) F_(K,e)**n area(e) for d u/dt + nabla . F(u) = 0
Numerical Flux Consistency: F_(K,e)(u,u) = F(u) . n_e and conservation F_(K,e)(u,v) = -F_(L,e)(v,u) across face e between cells K, L
Lax-Friedrichs Flux: F_(i+1/2) = (1/2)(f(u_i) + f(u_(i+1))) - (dx/(2 dt)) (u_(i+1) - u_i), stable under CFL, first order, monotone
Local Lax-Friedrichs (Rusanov) Flux: F_(i+1/2) = (1/2)(f(u_i) + f(u_(i+1))) - (1/2) a_max (u_(i+1) - u_i) with a_max = max abs(f'(u)) over the two states
Upwind Flux for Linear Advection: F_(i+1/2) = a u_i for a > 0 and a u_(i+1) for a < 0 (first order, monotone)
Godunov Flux: F_(i+1/2) = f(u*(0; u_i, u_(i+1))) with u* the exact Riemann solution at x/t = 0
Roe Flux: F_(i+1/2) = (1/2)(f(u_L) + f(u_R)) - (1/2) abs(A_roe) (u_R - u_L) with Roe-averaged Jacobian A_roe satisfying f(u_R) - f(u_L) = A_roe (u_R - u_L)
HLL Flux: F = (s_R f_L - s_L f_R + s_L s_R (u_R - u_L))/(s_R - s_L) for s_L < 0 < s_R (two-wave approximation)
CFL Condition: dt max(abs(a))/dx <= 1 for explicit upwind schemes in 1D, and sum_i dt abs(a_i)/dx_i <= 1 for multi-D unsplit upwind
Lax-Wendroff Theorem: if a consistent conservative scheme has solutions bounded in L**inf and converging a.e. to u then u is a weak solution of the conservation law
Lax Equivalence Theorem: for a well-posed linear initial value problem, consistency and stability of a finite difference scheme are equivalent to convergence
Total Variation Diminishing: TV(u**(n+1)) <= TV(u**n) for monotone and TVD (Harten) schemes; Godunov theorem: linear monotone schemes are at most first order
MUSCL Reconstruction: piecewise linear slope-limited reconstruction (minmod, van Leer, MC) gives second-order accuracy in smooth regions and TVD
WENO Reconstruction: fifth-order weighted ENO reconstruction by nonlinear combination of three third-order stencils
Discontinuous Galerkin Divergence: integral_K (div F_h) v dV = -integral_K F_h . nabla v dV + oint_(dK) F_hat . n v dS with numerical flux F_hat
Summation by Parts: discrete operators with H D + D**T H = B (boundary matrix) mimic integral(u v_x dx) + integral(u_x v dx) = [u v], giving energy stability
Mimetic Divergence: div_h = -grad_h**T (adjoint pair on staggered grids) preserving the discrete Gauss theorem
Discrete Divergence-Curl Exactness: div_h curl_h = 0 and curl_h grad_h = 0 exactly on mimetic and DEC discretisations
Spectral Divergence: (div F)^(k) = i k . F^(k) with exponential accuracy for smooth periodic fields; Orszag 2/3 dealiasing for nonlinear terms
Divergence via Chebyshev Differentiation: collocation differentiation matrix D_N, (div F)_(ij) = (D_N F_x)_(ij) + (F_y D_N**T)_(ij)
Divergence Operator on Unstructured Mesh: (div_h F)_T = (1/vol(T)) sum_(f in dT) (F_f . n_f) area(f) with F_f interpolated to face centres
Least-Squares Gradient and Divergence: Green-Gauss gradient (1/vol) sum_f phi_f n_f area_f and least-squares gradient, both second-order on regular meshes
Green-Gauss Gradient: (nabla phi)_K = (1/vol(K)) sum_(f in dK) phi_f n_f area(f), exact for linear phi if phi_f is exact face value
Discrete Divergence Theorem on Graph: sum_v (div_G f)(v) = 0 for antisymmetric edge flows (total net outflow vanishes, each edge counted twice with opposite signs)
Graph Divergence: (div_G f)(v) = sum_(u ~ v) w_(uv) f_(vu) for antisymmetric edge flows f (net outflow convention f_(vu) = flow from v to u), equal to minus the adjoint of the graph gradient (grad_G g)_(uv) = g(v) - g(u)
Graph Laplacian: L = D - A = grad_G**T W grad_G (combinatorial), positive semidefinite, kernel = constants on each connected component, and div_G grad_G g = -L g in the outflow convention

Mixed Finite Elements and Divergence-Conforming Spaces:

| concept | statement |
|---|---|
| Raviart-Thomas RT_k on triangle (k >= 0) | dimension (k + 1)(k + 3), P_k**2 + x P_k homogeneous, div RT_k = P_k (discontinuous), normal components continuous |
| Raviart-Thomas RT_k on tetrahedron (k >= 0) | dimension (k + 1)(k + 2)(k + 4)/2 (RT_0: 4), div RT_k = P_k |
| Lowest-order RT_0 on triangle | F = a + b x with a in R**2, b in R: 3 degrees of freedom (normal fluxes through edges), constant divergence 2 b |
| Brezzi-Douglas-Marini BDM_k on triangle (k >= 1) | dimension (k + 1)(k + 2), full P_k**2, div BDM_k = P_(k-1) |
| BDM_k on tetrahedron (k >= 1) | dimension (k + 1)(k + 2)(k + 3)/2 (BDM_1: 12), div BDM_k = P_(k-1) |
| Brezzi-Douglas-Fortin-Marini BDFM_k | intermediate space between RT_(k-1) and BDM_k with normal components in P_k on edges and divergence in P_(k-1) |
| Nedelec H(div) on cubes (RTN) | Raviart-Thomas-Nedelec on hexahedra with normal component continuity, lowest order has 6 face dofs |
| Degrees of freedom of RT | normal moments on faces/edges against P_k and interior moments against P_(k-1)**n |
| Fortin interpolation | commuting property div Pi_h F = P_h div F (L**2 projection of div F onto the discrete divergence space) |
| Commuting diagram | H(curl) --curl--> H(div) --div--> L**2 with interpolants Pi_h**curl, Pi_h**div, P_h satisfying div Pi_h**div = P_h div |
| Exact discrete sequence | P1 --grad--> Nedelec --curl--> RT --div--> P0 with exactness on contractible domains |
| Mixed Poisson problem | find (sigma, u) in H(div) x L**2: (sigma, tau) - (u, div tau) = 0 and (div sigma, v) = (-f, v) (sigma = grad u, flux formulation) |
| Brezzi inf-sup (BB) conditions | coercivity of a(.,.) on ker(B) and inf_q sup_tau b(tau, q)/(norm(tau) norm(q)) >= beta (saddle point well-posedness) |
| Error estimate RT_k | norm(sigma - sigma_h)_(H(div)) <= C h**(k+1) (abs(sigma)_(H**(k+1)) + abs(div sigma)_(H**(k+1))) and norm(u - u_h) <= C h**(k+1) |
| Hybridised mixed method | Lagrange multiplier on facets enforces normal continuity and permits static condensation; equals mixed method up to postprocessing |
| Stokes LBB condition | the velocity-pressure pair (V_h, Q_h) is stable if inf_(q_h) sup_(v_h) (q_h, div v_h)/(norm(q_h) norm(v_h)_(H**1)) >= beta > 0 independent of h |
| Taylor-Hood P2-P1 | continuous quadratic velocity, continuous linear pressure; LBB stable, convergence O(h**2) in H**1 (velocity), O(h**2) in L**2 (pressure) |
| P1-P1 on same mesh | not LBB-stable (checkerboard pressures), needs stabilisation (Brezzi-Pitkaranta, PSPG) |
| MINI element | P1 plus bubble velocity with P1 pressure, LBB-stable at lowest order |
| Crouzeix-Raviart P1 nonconforming-P0 | nonconforming P1 velocity (edge midpoint continuity) with piecewise constant pressure, LBB-stable and locally mass conserving |
| Scott-Vogelius P_k-P_(k-1)disc | exactly divergence-free velocities on barycentric-refined (Powell-Sabin or Clough-Tocher) meshes for k >= d |
| Discretely divergence-free subspace | Z_h = {v_h in V_h: (q_h, div v_h) = 0 for all q_h}, Z_h subset of the exactly div-free space only for Scott-Vogelius and H(div)-conforming spaces with div V_h subset Q_h |
| H(div)-conforming DG for Navier-Stokes | exact divergence-free velocity with pressure-robust estimates (Cockburn, Kanschat, Schotzau; Lehrenfeld-Schoeberl) |
| Pressure robustness | velocity error independent of pressure (and viscosity) when div V_h subset Q_h so that discrete gradient fields are orthogonal to Z_h (Linke) |
| Divergence-free spline spaces | B-spline discrete de Rham sequence (Buffa, de Falco, Sangalli): div of compatible spline velocity spaces gives exactly divergence-free fields |
| Divergence stabilisation grad-div | add gamma (div u_h, div v_h) to enforce discrete mass conservation (Olshanskii, Reusken) |
| Discrete Helmholtz-Hodge decomposition | u_h = z_h + grad p_h with z_h in Z_h and p_h in Q_h solves a Poisson problem (L**2 projection) |
| Divergence of a piecewise polynomial | for piecewise smooth F_h with continuous normal components, div F_h in L**2 equals the elementwise div (no delta contributions across faces) |
| Saddle point system | [A B**T; B 0] [u; p] = [f; 0] with B the discrete divergence matrix and Schur complement S = B A**(-1) B**T |
| Uzawa iteration | p**(k+1) = p**k + omega (B u**k - g) with u**k = A**(-1)(f - B**T p**k) |
| Block preconditioner for Stokes | diag(A, M_p) with M_p pressure mass matrix, eigenvalues bounded independent of h by the LBB constant |
| Augmented Lagrangian | A + gamma B**T M_p**(-1) B penalises the discrete divergence (Fortin-Glowinski) |

Projection Methods, Divergence Cleaning and Constraints:

Chorin Projection Method: u* = u**n + dt(-(u**n . nabla) u**n + nu Delta u**n + g), solve Delta phi = (1/dt) nabla . u*, u**(n+1) = u* - dt nabla phi (enforces nabla . u**(n+1) = 0, phi approximates pressure/rho)
Projection Step Poisson Equation: Delta phi = (nabla . u*)/dt with Neumann condition d phi/d n = (u* - u_boundary) . n/dt (consistent boundary conditions)
Helmholtz-Hodge Projection: P u* = u* - nabla Delta**(-1) nabla . u* is the L**2 orthogonal projector onto divergence-free fields with zero normal component
Incremental Pressure Correction: u* from the momentum equation with grad p**n then solve Delta (p**(n+1) - p**n) = (rho/dt) nabla . u*, accuracy second order in velocity (Van Kan, Goda)
Kim-Moin Scheme: fractional step using the intermediate velocity with exact boundary treatment, second order in time
Fractional Step Splitting Error: velocity-correction schemes with Neumann pressure boundary conditions develop a numerical boundary layer limiting pressure accuracy near walls
Pressure-Poisson Compatibility: discrete Poisson problem D G p = D u*/dt (D discrete divergence, G discrete gradient) solvable iff D u* integrates to the boundary flux of u_boundary
Approximate Projection: using a collocated approximation L approx D G gives velocities div-free only to O(h**2) (Almgren-Bell-Crutchfield)
SIMPLE Algorithm: semi-implicit pressure-linked iteration for steady incompressible flow: solve momentum for u*, solve a pressure-correction Poisson equation derived from the discrete continuity equation, update p = p* + alpha_p p' and u = u* + u' (underrelaxation alpha_p)
Artificial Compressibility: d p/dt + c**2 nabla . u = 0 (Chorin 1967), driving nabla . u -> 0 for steady problems
Penalty Method Incompressibility: nabla . u = -p/lambda with lambda -> inf, reducing to a viscous operator div(2 mu S) + lambda grad(div u)
Divergence Cleaning Projection (MHD): B_clean = B - nabla phi with Delta phi = nabla . B (Brackbill-Barnes) applied periodically
Powell Eight-Wave Source Terms: add -(nabla . B) (0, B, v, v . B) to the MHD equations to make the system Galilean invariant and advect divergence errors with the flow
Dedner Hyperbolic Divergence Cleaning: d B/dt + ... + nabla psi = 0, d psi/dt + c_h**2 nabla . B = -(c_h**2/c_p**2) psi propagates and damps nabla . B errors (GLM formulation)
Constrained Transport: face-centred B updated by discrete Stokes theorem with edge-centred electromotive force, preserving div_h B = 0 to round-off because d_2 d_1 = 0
Vector Potential Update: evolve A with dA/dt = -E (temporal gauge) and set B = curl_h A: divergence-free by construction

Discrete Gauss Law Preservation: Yee scheme preserves div_h(eps E) = rho_h if charge continuity is satisfied discretely (charge-conserving current deposition, Villasenor-Buneman, Esirkepov)
Charge-Conserving Current Deposition: J_h computed so that (rho_h**(n+1) - rho_h**n)/dt + div_h J_h = 0 exactly on the grid
Divergence Constraint in Maxwell Evolution: d(div B)/dt = 0 follows from Faraday, d(div E - rho/eps_0)/dt = 0 follows from Ampere-Maxwell and continuity
Incompressibility Constraint on Particles: SPH / MPM enforce div v = 0 through pressure projection or density invariance conditions
Divergence-Free Wavelets: wavelets psi_(j,k) = curl of scalar wavelet (Urban, Lemarie-Rieusset) provide bases for solenoidal fields in L**2
Divergence-Free Interpolation: radial basis function interpolation with matrix-valued kernel (-Delta I + nabla nabla**T) phi gives exactly solenoidal interpolants (Narcowich-Ward)

Automatic Differentiation Divergence: (div F)(x) = sum_i d F_i/d x_i computed with n JVPs (or n VJPs) of unit vectors, cost O(n) times the cost of F

==================== DIVERGENCE IN MACHINE LEARNING, FLOWS AND PROBABILITY ====================

Divergence in Normalizing Flows and Dynamics:

Instantaneous Change of Variables: for the ODE dx/dt = f(x(t), t) the density satisfies d log p(x(t), t)/dt = -tr(d f/d x) = -(nabla . f)(x(t), t) (neural ODE, Chen et al. 2018)
Log-Density Along a Trajectory: log p(x(T)) = log p(x(0)) - integral(0..T) (nabla . f)(x(t), t) dt
Liouville Formula for Flow Map: det(D phi_t(x)) = exp(integral(0..t) (nabla . f)(phi_s(x), s) ds)
Continuous Normalizing Flow Likelihood: log p_1(x_1) = log p_0(x_0) - integral(0..1) tr(d f/d x) dt with x_0 = phi_1**(-1)(x_1) (change of variables for CNFs)
Discrete Change of Variables: log p_X(x) = log p_Z(g(x)) + log abs(det(d g/d x)) (compare: continuous time replaces log det by integral of divergence)
Residual Flow Determinant: for x -> x + g(x) with Lip(g) < 1, log det(I + J_g) = sum_(k>=1) ((-1)**(k+1)/k) tr(J_g**k) (Behrmann et al. 2019)
Hutchinson Trace Estimator: tr(A) = E[v**T A v] for random v with E[v] = 0 and E[v v**T] = I (Gaussian or Rademacher), so nabla . f(x) = E[v**T J_f(x) v]
Hutchinson via VJP: v**T J_f(x) v computed by one reverse-mode pass (v**T J_f, a vector-Jacobian product) followed by a dot product with v, cost O(cost of f)
Skilling-Hutchinson Estimator: unbiased single-sample divergence estimator used in FFJORD (Grathwohl et al. 2019), with noise vector v fixed during the ODE solve
Hutchinson Variance Gaussian: for symmetric part A_s = (J + J**T)/2, Var(v**T J v) = 2 norm(A_s)_F**2 for v ~ N(0, I)
Hutchinson Variance Rademacher: Var(v**T J v) = 2 (norm(A_s)_F**2 - sum_i (A_s)_(ii)**2) for v_i = +-1 with equal probability (zero for diagonal J)
Hutchinson++ and Variance Reduction: low-rank deflation of top eigen-directions reduces variance to O(1/m) for m matrix-vector products (Meyer et al. 2021)
Exact Divergence by Coordinates: nabla . f = sum_i d f_i/d x_i requires n JVPs or n VJPs (cost O(n) evaluations of f)
Triangular Jacobian Trace: if f_i depends only on x_1, ..., x_i (autoregressive/triangular) then J_f is lower triangular and tr(J_f) = sum_i d f_i/d x_i uses only diagonal entries computed in one pass
Exact Trace via Structured Networks: with f(x) = W_2 sigma(W_1 x) one has tr(J) = sum_k sigma'(z_k) (W_1)_k . (W_2)_(.,k) = tr(W_2 diag(sigma'(W_1 x)) W_1)
Probability Flow ODE: for the SDE dx = f dt + g dw the deterministic flow dx/dt = f - (1/2) g**2 nabla log p_t(x) has the same marginals p_t (Song et al. 2021)
Fokker-Planck as Continuity Equation: d p_t/dt + nabla . (p_t v_t) = 0 with v_t = f - (1/2) g**2 nabla log p_t for scalar diffusion coefficient g
Probability Flow Likelihood: log p_0(x_0) = log p_T(x_T) + integral(0..T) (nabla . f_tilde)(x_t, t) dt with f_tilde = f - (1/2) g**2 nabla log p_t (divergence of the probability flow)
Divergence of Score in Probability Flow: nabla . f_tilde = nabla . f - (1/2) g**2 Delta log p_t (drift divergence minus half squared diffusion times Laplacian of log density)
Reverse-Time SDE: dx = [f - g**2 nabla log p_t] dt + g d w_bar (Anderson 1982) with the score as the only learned quantity
Flow Matching Continuity Condition: a velocity field u_t generates the path p_t iff d p_t/dt + nabla . (p_t u_t) = 0 (Lipman et al. 2023)
Conditional Flow Matching Marginalisation: u_t(x) = E[u_t(x | z) | x_t = x] = integral(u_t(x | z) p_t(x | z) q(z) dz)/p_t(x) satisfies the continuity equation of the marginal path
Rectified Flow Continuity: straight path x_t = (1 - t) x_0 + t x_1 has velocity E[x_1 - x_0 | x_t] and continuity equation preserved
Optimal Transport Dynamic Form: minimise integral(0..1) integral(p_t abs(v_t)**2 dx) dt subject to d p_t/dt + nabla . (p_t v_t) = 0 (Benamou-Brenier formulation of W_2**2)
Wasserstein Gradient Flow: d p/dt = nabla . (p nabla (delta F/delta p)) with F[p] = integral p log p dx giving the heat equation d p/dt = Delta p
Langevin Dynamics Stationary Density: Fokker-Planck flux J = p nabla U + nabla p = 0 gives p proportional to e**(-U) (zero-flux stationary state, divergence of flux vanishes)
Detailed Balance and Zero Divergence: stationary solutions with nonzero divergence-free probability current exist for non-reversible dynamics (irreversible Langevin, Hamiltonian MCMC)
Hamiltonian Monte Carlo Volume Preservation: leapfrog integrator is symplectic so its Jacobian determinant is 1, equivalent to divergence-free Hamiltonian vector field
Hamiltonian Vector Field Divergence: for X_H = (d H/d p, -d H/d q) div X_H = d**2 H/(d q d p) - d**2 H/(d p d q) = 0
Dissipative System Volume Contraction: for x' = f(x) with nabla . f < 0 phase-space volume shrinks at rate exp(integral div f dt) (Lorenz system: div = -(sigma + 1 + beta))
Lorenz System Divergence: for (sigma(y - x), x(rho - z) - y, x y - beta z), div = -sigma - 1 - beta < 0 (volume contraction, attractor of zero volume)
Lyapunov Exponent Sum: sum_i lambda_i = time average of nabla . f along trajectories (sum of Lyapunov exponents equals mean divergence)
Dissipativity Condition: x . f(x) <= -alpha abs(x)**2 + beta implies absorbing ball and bounded trajectories
One-Sided Lipschitz Condition: (f(x) - f(y)) . (x - y) <= L abs(x - y)**2 gives abs(phi_t(x) - phi_t(y)) <= e**(L t) abs(x - y); L < 0 means contraction
Logarithmic Norm and Divergence: mu_2(J) = lambda_max((J + J**T)/2) >= tr(J)/n, hence nabla . f <= n mu_2(J) pointwise
Lipschitz Bound on Divergence: if f is L-Lipschitz in Euclidean norm then abs(nabla . f) = abs(tr J) <= n L (and <= sqrt(n) norm(J)_F)
Spectral Norm Bound: abs(tr J) <= n * norm(J)_2 for every matrix J (used with spectral normalisation in invertible networks)
Neural ODE Volume Conservation: if f_theta is divergence-free, the flow is volume-preserving and log-density is conserved along trajectories (no log det term, e.g., symplectic networks)
Divergence-Free Neural Field via Antisymmetric Potential: F_i = sum_j d_j A_(ij) (A_(ij) = -A_(ji)) has div F = 0 identically (n = 3: F = curl a for vector potential a)
Divergence-Free 2D Network: F = (d psi/dy, -d psi/dx) from a scalar neural stream function psi_theta (exactly solenoidal)
Divergence-Free 3D Network from Vector Potential: F = nabla x A_theta, evaluated by automatic differentiation; div F = 0 to machine precision
Mass-Conserving Physics-Informed Networks: parametrise velocity by a stream function or vector potential, or add the penalty lambda E[(nabla . u_theta)**2] to the loss
Continuity Residual Loss: L_cont = E[(d rho_theta/dt + nabla . (rho_theta u_theta))**2] for networks representing density and velocity fields (PINN residual)
Neumann Compatibility in PINNs: boundary data must satisfy oint g dS = integral f dV for Delta u = f with Neumann data g, otherwise no solution exists
Conservative Neural Flux Closure: learning F_theta(u) in d_t u + div F_theta(u) = 0 (conservative form) preserves global mass by telescoping of interface fluxes (Conservative neural PDE solvers)
Finite-Volume Neural Network: update u_K <- u_K - (dt/vol K) sum_(e) F_theta(u_K, u_L) . n_e area(e) with antisymmetric numerical flux F_theta(u_K,u_L) = -F_theta(u_L,u_K) guaranteeing conservation
Graph Neural Network Message Passing as Divergence: sum_(u ~ v) f(h_u, h_v) with antisymmetric edge function f(h_u,h_v) = -f(h_v,h_u) conserves total node mass (discrete divergence structure)
Equivariant Divergence-Free Vector Fields: for rotation-equivariant networks, div F is an invariant scalar field: div[Q F(Q**T x)](x) = (div F)(Q**T x) for Q in O(n)
Divergence-Free Convolution Kernels: convolution with kernel Phi = (-Delta I + nabla nabla**T) phi (matrix-valued) maps vector fields to solenoidal fields
Gaussian Process with Divergence-Free Kernel: F ~ GP(0, (-Delta I + nabla nabla**T) k) has div F = 0 almost surely; curl-free analogue uses -nabla nabla**T k
Gaussian Process Divergence Observation: observing div F or flux integrals (linear functionals of a GP) gives GP regression with kernel derivatives d_(x_i) d_(x'_i) k
Stein Operator: (A_p f)(x) = f(x) . nabla log p(x) + nabla . f(x) (vector-valued f), with E_p[A_p f] = 0 when f p vanishes at infinity (Stein identity from the divergence theorem)
Stein's Identity Gaussian: E[(x - mu) g(x)] = Sigma E[nabla g(x)] for x ~ N(mu, Sigma) and smooth g of moderate growth
Stein's Lemma Scalar: E[(x - mu) g(x)] = sigma**2 E[g'(x)] for x ~ N(mu, sigma**2)
Stein Discrepancy: S(q, p) = sup over f in F of E_q[f . nabla log p + nabla . f] vanishing iff q = p (kernel Stein discrepancy with RKHS unit ball)
Kernelized Stein Discrepancy: KSD**2 = E_(x,x' ~ q)[u_p(x, x')] with u_p(x,x') = s_p(x)**T k s_p(x') + s_p(x)**T nabla_(x') k + nabla_x k**T s_p(x') + tr(nabla_x nabla_(x') k)
Stein Variational Gradient Descent: x_i <- x_i + eps phi(x_i) with phi(x) = (1/m) sum_j (k(x_j, x) nabla log p(x_j) + nabla_(x_j) k(x_j, x)) (divergence term acts as repulsion)
Hyvarinen Score Matching Objective: J(theta) = E_p[(1/2) abs(s_theta(x))**2 + nabla . s_theta(x)] + const equals (1/2) E_p abs(s_theta - nabla log p)**2 minus a constant (integration by parts, Hyvarinen 2005)
Score Matching Integration by Parts: E_p[s_theta . nabla log p] = integral(s_theta . nabla p dx) = -integral(p nabla . s_theta dx) (boundary terms vanish for decaying p)
Sliced Score Matching: E_v E_x[v**T J_(s_theta) v + (1/2)(v . s_theta)**2] with random projections v, replacing the full divergence by directional derivative (Song et al. 2019)
Denoising Score Matching Identity: E_(x ~ p_sigma) abs(s_theta(x) - nabla log p_sigma(x))**2 differs from E abs(s_theta(x) - nabla log p_sigma(x | x_0))**2 by a constant independent of theta (Vincent 2011)
Tweedie's Formula: E[x_0 | x] = x + sigma**2 nabla log p_sigma(x) for x = x_0 + sigma eps, connecting score and posterior mean
Divergence of Gaussian Score: for p = N(mu, Sigma), s(x) = -Sigma**(-1)(x - mu) and nabla . s = -tr(Sigma**(-1))
Divergence of Mixture Score: nabla . nabla log p = Delta log p = (Delta p)/p - abs(nabla p)**2/p**2
Divergence of Log-Sum-Exp Gradient: nabla . nabla LSE(x) = sum_i p_i (1 - p_i) = 1 - sum_i p_i**2 (p = softmax(x))
Divergence of Softmax Map: nabla . softmax(x) = sum_i p_i (1 - p_i) (trace of Jacobian diag(p) - p p**T)
Divergence of Gradient of Neural Network: Delta f_theta(x) = tr(Hessian of f_theta), computed by Hutchinson Hessian-vector products v**T H v
Laplacian Regularisation: penalise Delta f_theta(x) or E abs(Delta f)**2 (smoothness), eikonal and Laplacian losses in implicit surfaces
Eikonal Equation and Divergence: a signed distance function d has abs(nabla d) = 1 and Delta d = sum of principal curvatures of its level sets (away from the medial axis, sign by normal convention)
Poisson Surface Reconstruction: indicator function chi solves Delta chi = nabla . V with V the smoothed oriented point normal field (Kazhdan et al. 2006)
Helmholtz-Hodge Decomposition in Learning: any vector field V = nabla phi + nabla x A + h; divergence-free part obtained by solving Delta phi = nabla . V
Divergence-Free Flow Fields in Graphics: velocity = curl of a noise potential gives incompressible procedural fluids (curl noise, Bridson 2007)
Graph Divergence in Learning: (div f)(v) = sum_u w_(vu) f_(vu) used in graph signal processing, flow-based ranking and total variation on graphs
Graph Total Variation and Divergence: total variation min_u norm(grad u - g)**2 dual problem involves div of a bounded flow field p with abs(p) <= 1 (Chambolle dual)
Chambolle Projection: for TV denoising the dual variable p satisfies u = f - lambda div p with abs(p_(i,j)) <= 1 (divergence is the adjoint of -gradient)
Adjoint Relation Gradient-Divergence: <grad u, p> = -<u, div p> on a grid with consistent boundary conditions (used in TV-regularised inverse problems and primal-dual algorithms)
Optical Flow Divergence: div w of the image flow measures expansion (looming); for approach along the optical axis to a fronto-parallel plane div w = 2/tau with tau the time to contact
Neural Transport Maps Jacobian: for T = nabla phi (Brenier map) the Monge-Ampere equation det(D**2 phi) = p_0/p_1(nabla phi) relates the Hessian determinant to the density ratio
Brenier-Monge-Ampere Divergence Structure: det(D**2 phi) = (1/n) nabla . (cof(D**2 phi) nabla phi)

Fokker-Planck Residual Loss: physics-informed loss E[(d p/dt + nabla . (f p) - (1/2) Delta (g**2 p))**2] for stochastic dynamics
Reinforcement Learning Mass Flow: occupancy measure d_pi satisfies the flow conservation constraint sum_a d(s,a) = (1 - gamma) mu_0(s) + gamma sum_(s',a') P(s | s',a') d(s',a') (divergence of state-action flow)
Network Flow Conservation: sum_(e out of v) f_e - sum_(e into v) f_e = b_v (graph divergence equals supply), the discrete form of nabla . f = source

==== FALLBACK AND APPROXIMATION METHODS: DIVERGENCE ====

Diagnosis, Method Selection And Cost Of Divergence Without A Closed Form:

| situation | method and law |
|---|---|
| **Field type** | |
| Analytic code F(x) of d inputs | automatic differentiation: div F = trace J exactly; cost d JVP passes (forward) or d VJP passes (reverse), or 1 pass with Hutchinson (unbiased, variance law in the Hutchinson entry); complex-step gives machine precision with d complex evaluations |
| Samples on a structured grid | smooth and periodic -> Fourier (error decays like the field spectrum, N=16 gives 1.8e-7 and N=24 gives 9.7e-13 for exp(sin x) in the checked 1D derivative); smooth non-periodic -> Chebyshev or Fourier continuation; rough or shocked -> FV flux form or WENO, never pointwise high order |
| Samples on scattered points or an unstructured mesh | Green-Gauss on cells (conservative, first order inexact on skewed meshes), weighted least-squares gradient rows (exact for linear fields on any mesh), RBF-FD or MLS (order set by polynomial degree), SPH with kernel-gradient correction |
| Noisy samples | never difference directly: white noise of standard deviation sigma gives a central-difference noise of sigma/(sqrt(2)*h) per partial derivative, growing as h shrinks; use Savitzky-Golay, Tikhonov, TV, Kalman or a Gauss-theorem loop integral (flux averaging) |
| Field must satisfy div = 0 | project (Helmholtz or Chorin), clean (GLM, Powell), or construct (curl of a potential, stream function, div-free kernels): the choice follows the Constraint entries below |
| Field lives on a surface or manifold | surface divergence by tangential projection, closest-point extension, level-set band, or DEC: see Discrete Helmholtz-Hodge Decomposition and Quality, Convergence And Failure Modes Of DEC in the discrete vector calculus catalog |
| **Cost orders (d dimensions, N unknowns, n stencil points)** | |
| Pointwise stencil | O(d*n) per point, memory O(1); compact Pade adds one tridiagonal solve per line, O(N) total |
| Spectral on N^d grid | O(N^d log N) with FFT (3 transforms per field for gradient, 1 inverse per output) |
| Chebyshev dense matrix per line | O(N^2) per line, O(d*N^(d+1)) total; rounding error grows like N^2*eps for a first derivative |
| RBF-FD per node | build O(n^3) (dense local solve, n about 2*binom(p+d,d)), apply O(n) |
| Helmholtz or Chorin projection | one Poisson solve: FFT/DCT O(N log N), multigrid O(N), preconditioned CG O(N^(1+1/d)) |
| Hutchinson | M JVP or VJP passes, error ~ \|\|J_sym\|\|_F/sqrt(M) |

Finite Difference Divergence On Structured Grids:

Central difference divergence order law: (F(x+h)-F(x-h))/(2h) -> F' + (h**2/6)*F''' + O(h**4) per component; measured error ratio h=0.1 to h=0.05 is 4.00 for sin at x=1 (checked), so the divergence error is second order with constant sum_i (h_i**2/6)*d3F_i/dx_i3.
Staggered (half-cell) difference divergence order law: (F(x+h/2)-F(x-h/2))/h -> F' + (h**2/24)*F''' ; leading constant is 4 times smaller than the central difference of the same h (measured ratio central/staggered error 3.9985 at h=0.1, checked); the MAC divergence of face fluxes is therefore both more accurate and free of the 2h checkerboard null space.
Fourth-order central divergence stencil: (F(-2h)-8F(-h)+8F(h)-F(2h))/(12h) with error (h**4/30)*F^(5); cost 4 reads per component; use when the field is smooth over 5 points and the grid has no boundary within 2 cells.
Fourth-order staggered divergence stencil: (27*(F(h/2)-F(-h/2)) - (F(3h/2)-F(-3h/2)))/(24h) with error (3*h**4/640)*F^(5); the constant is smaller than the collocated fourth-order stencil by a factor 21 and the stencil has width 3 cells.
Compact Pade divergence (Lele): (1/3)*f'(i-1)+f'(i)+(1/3)*f'(i+1) = (14/9)*(f(i+1)-f(i-1))/(2h) + (1/9)*(f(i+2)-f(i-2))/(4h) is sixth order; alpha=1/4,a=3/2,b=0 is the fourth-order scheme; cost one tridiagonal (periodic cyclic) solve per grid line, spectral-like resolution up to about 0.6*pi of the Nyquist wavenumber.
One-sided boundary closures: a boundary divergence closure one order lower than the interior is allowed only if the interior is order p and the closure order is at least p-1 (global order p for hyperbolic problems, Gustafsson-Kreiss-Oliger, and p-2 for parabolic ones); otherwise use summation-by-parts closures with simultaneous approximation terms to keep energy stability.
Summation-by-parts divergence operator: D = H**(-1)*Q with H a positive diagonal norm and Q + Q**T = B (boundary matrix); discretely mimics integration by parts, so the discrete divergence theorem sum(H*D*F) = boundary flux holds exactly; interior order 2p with boundary order p (diagonal norm) or 2p-1 (block norm).
Collocated divergence checkerboard failure: central divergence with step 2h annihilates the mode (-1)**(i+j), so a pressure projection on a collocated grid with the 2h Laplacian decouples odd and even points; fix by the compact 5-point Laplacian (div of face-interpolated gradients), Rhie-Chow interpolation or the approximate projection.
Floating-point optimum step of a divergence difference: total error of a central difference is eps*|F|/h + (h**2/6)*|F'''| with minimum at h = (3*eps*|F|/|F'''|)**(1/3), about 6e-6 relative in double giving 1e-11 accuracy: use complex-step or AD instead when F is evaluable by code.
Non-uniform grid divergence with smooth stretching: map x = x(xi) with uniform xi, div = (1/x_xi)*dF/dxi ; keep smooth stretching ratio under 1.1 to 1.2 per cell since the leading error constant changes to (h_l*h_r/6)*F''' with a first-order term (h_r-h_l)/2*F'' for non-centred points.

Curvilinear, Metric And Conservation Forms:

Strong conservation form of the divergence on a curvilinear grid: div F = (1/J)*sum_i d/dxi_i (J*grad(xi_i).F); the discrete metric terms must satisfy the metric identity sum_i d/dxi_i (J*grad(xi_i)) = 0 or a constant field acquires a spurious divergence of the size of the metric error.
Geometric conservation law metric evaluation: compute the cofactors J*xi_x in the conservative curl form (Thomas-Lombard) so that the discrete identity holds to rounding for any grid; naive cross-product metrics break it on twisted grids in 3D; see Curvilinear And Non-Uniform Grids, Geometric Conservation Law in the discrete vector calculus catalog.
Covariant versus contravariant components for the divergence: div F = (1/sqrt(g))*d(sqrt(g)*F^i)/dx^i uses the contravariant components F^i and metric determinant g; using physical components needs the scale factors h_i with div = (1/(h1 h2 h3))*sum d(h2 h3 F1)/du1; the coordinate singularity on an axis needs a staggered radial grid not containing r=0.
Polar axis treatment: with cell-centred radial points the axis flux vanishes (area 0) so the divergence at the first ring uses (r_1/2 flux)/(r_1**2/2*dtheta-area), which is finite and second order; collocated r=0 points need special averaging and cause a time-step limit by the angular cell size.
Cut-cell finite volume divergence: divergence from face fluxes weighted by open face area fractions needs flux redistribution or cell merging below volume fraction 0.5 to keep the explicit CFL; consistency drops to first order in cut cells but the global solution stays second order (Berger-Colella, Pember).

Finite Volume And Gauss-Theorem Evaluation:

Finite volume Gauss divergence: div F ~ (1/V)*sum_f (F_f.n_f)*A_f exact for any F when F_f is the exact face-average flux, second order when F_f is the face-midpoint value of a field with smooth second derivative; the sum telescopes so total divergence over a region equals the boundary flux to rounding, which finite differences do not guarantee.
Green-Gauss cell gradient of the components (divergence needs only the trace): grad phi ~ (1/V)*sum_f phi_f*S_f is exact for linear phi only when phi_f is linearly interpolated at true face centroids and the cell closes (sum S_f = 0); face interpolation by cell-centre average on skewed meshes is not second order (error proportional to skewness, can be first order or inconsistent).
Weighted least-squares gradient for divergence: minimise sum_j w_j*(phi_j - phi_0 - g.(x_j-x_0))**2 with w_j = 1/|x_j-x_0|**q; exact for linear fields on any neighbour set with rank d, order 2 for the gradient with error O(h) on arbitrary stencils (second order on symmetric stencils); condition number grows with stencil anisotropy so use QR and scaled coordinates.
Node-based Green-Gauss on dual cells: median-dual control volumes make the node gradient exact for linear fields on triangles and tetrahedra and equal to the P1 finite-element gradient average; cost one pass over edges, 2 flux updates per edge.
Divergence on Voronoi meshes: the two-point flux uses (F_j-F_i)/|x_j-x_i| consistent only when the primal and Voronoi edges are orthogonal (Delaunay-Voronoi); for non-orthogonal meshes add the deferred-correction cross-diffusion term or use a multi-point stencil (MPFA) to avoid O(1) inconsistency.
Flux limiting of divergence reconstructions: when F has jumps use the face flux from monotone reconstruction (MUSCL, WENO5 with order 5 smooth and 3 at critical points); the divergence is a conservative difference of numerical fluxes, convergent to the weak solution by Lax-Wendroff theorem if consistent and the scheme converges.
Gauss-law flux evaluation by surface quadrature: a closed surface integral of F.n over a smooth periodic parameterisation converges geometrically with the trapezoid rule, and over triangles with Gauss-Dunavant rules of degree q at O(h**(q+1)) per triangle; the enclosed divergence integral is the exact volume integral for sampled fields only if F is continuous across the surface.
Monte Carlo flux for noisy samples: estimate the enclosed divergence as flux through random points on a closed surface, error sigma/sqrt(M) with M points, reduced to O(M**(-1+eps)) by a lattice or Sobol rule on a smooth parameterisation; use as an independent check of a grid divergence field.
Differentiation by integration (Lanczos): the central derivative at 0 is f'(0) ~ (3/(2*h**3))*integral_{-h}^{h} t*f(t) dt with error O(h**2); for divergence apply per component or use the flux form over a ball.

Spectral, Chebyshev And Fourier Differentiation:

Fourier divergence: div F = IFFT(i*k.F_hat) with Nyquist-mode derivative set to zero for odd order to keep the result real; for analytic F the error is O(rho**(-N)) (measured max error 4.3e-3 at N=8, 1.8e-7 at N=16, 9.7e-13 at N=24 for exp(sin x)); cost 1 forward plus 1 inverse per component and dimension.
Dealiasing of nonlinear divergence terms: the divergence of a quadratic flux u_i*u_j computed pseudo-spectrally aliases wavenumbers above 2N/3 unless the 2/3 truncation rule or 3/2 padding is used; padding by 3/2 costs a factor 3.4 in 2D and 3.4 times more memory in 3D relative to unpadded.
Gibbs failure of spectral divergence: a field with a jump gives O(1) oscillations and O(1) error in the divergence away from the jump (convergence only O(1/N) at distance); apply exponential filter sigma(eta)=exp(-alpha*eta**p) with alpha=36 for p of 8 to 16 or switch to WENO/FV.
Chebyshev differentiation matrix: D_ij = (c_i/c_j)*(-1)**(i+j)/(x_i-x_j) for i different j and D_ii = -sum_(j different i) D_ij (negative-sum trick, reduces rounding); error for analytic F decays like rho**(-N) with rho the Bernstein ellipse parameter; spectral radius N**2 so explicit stability needs dt = O(N**(-2)).
Chebyshev divergence rounding law: the first-derivative matrix has norm O(N**2) so eps-level data errors appear amplified to O(N**2*eps) (about 1e-12 for N=100); higher derivatives grow like N**(2m); use barycentric or negative-sum form and the recurrence on coefficients.
Fourier continuation for non-periodic spectral divergence (FC-Gram, Bruno-Lyon): extend F to a larger periodic interval by a precomputed blending of boundary Gram polynomials; accuracy O(h**(d-1)) with d matching points and cost O(N log N); alternative is Fourier extension with an oversampled least-squares frame (condition up to 1e16 yet accuracy stable by regularised SVD).
Legendre-Gauss-Lobatto spectral element divergence: tensor GLL points of degree p per element, differentiation matrix D with exactness for polynomials degree p; global conforming divergence through continuity of normal flux; error O(h**(min(p+1,s))) in H1-like norm for field smoothness s; use mass-lumped GLL for explicit schemes.
Radial basis function differentiation with global kernels: the divergence of an RBF interpolant sum(c_j*phi(|x-x_j|)) gives spectral accuracy for Gaussian or multiquadric kernels with shape parameter epsilon small, at the price of condition number up to 1e20; stable algorithms RBF-QR or Contour-Pade or the flat-limit polynomial limit restore accuracy.
RBF-FD divergence weights: for each node solve the local augmented system [Phi P; P**T 0][w;l] = [L phi; L p] with polyharmonic phi=r**3 (or r**5) plus polynomials of degree p; order O(h**(p+1-1)) = h**p for a first-order operator, stencil n about 2*binom(p+d,d) (p=3,d=2 gives n=20), cost O(n**3) per node setup; hyperviscosity needed in time-dependent problems for the spurious eigenvalues.
Moving least squares divergence: MLS fit of degree p with weight w(r/h) gives derivative error O(h**(p+1-1)) and is exact for polynomials of degree p, with cost one small (n by dim P) weighted solve per evaluation; derivatives of the shape functions must be computed from the full weighted normal equations, not by dropping the derivative of the moment matrix (inconsistent diffusion-derivative).
Smoothed particle hydrodynamics divergence with gradient correction: difference form (div F)_i = sum_j V_j*(F_j-F_i).grad_i W_ij is exact for constant F but only O(h) consistent for linear F; multiplying grad W by the correction matrix L_i = (sum_j V_j*(x_j-x_i) tensor grad_i W_ij)**(-1) restores exactness for linear fields (Randles-Libersky); symmetric form needed for momentum conservation.

Automatic Differentiation And Stochastic Divergence Estimators:

Exact divergence by forward mode: div F(x) = sum_i d F_i/dx_i computed from d JVPs with seed e_i extracting the diagonal J_ii; cost d times the cost of F, memory 2 times; best for d under about 8 or when J is sparse with a small chromatic number.
Exact divergence by reverse mode: d VJPs with seed e_i extracts rows of J then the diagonal; cost d*(3 to 5 times cost of F) with tape memory O(cost of F); preferable when F has fewer outputs than inputs, which is not the case here, so forward mode is usually cheaper for divergence (square Jacobian, forward-over-nothing).
Hutchinson divergence estimator: div F = E_z[z.(J z)] for E[z z**T]=I; with Rademacher z the variance is 2*(||J_sym||_F**2 - sum_i J_ii**2) and with Gaussian z it is 2*||J_sym||_F**2, J_sym=(J+J**T)/2 (checked: measured variance 16.35 over 4e4 draws against 16.51 predicted for a random 6 by 6 matrix); one JVP or VJP per sample.
Hutchinson standard error and sample count: error ~ sqrt(2)*||J_sym||_F/sqrt(M) so relative accuracy delta needs M ~ 2*||J_sym||_F**2/(delta*|div F|)**2; the estimator is hopeless when div F is much smaller than ||J||_F (nearly solenoidal fields) since the variance does not shrink with div F.
Hutchinson variance reduction by diagonal control variate: using Rademacher already kills the diagonal term; subtracting a cheap Jacobian-trace model div_hat (low-rank, finite difference on a coarse set) and estimating only the residual divergence gives variance 2*||(J-J_hat)_sym||_F**2.
Hutch++ divergence estimator: sketch k=m/3 columns S (Gaussian), QR Q=orth(J S), exact trace on the range tr(Q**T J Q) plus Hutchinson on the deflated residual (I-QQ**T) J (I-QQ**T); for PSD J_sym error eps*tr with O(1/eps) products instead of Hutchinson's O(1/eps**2) (Meyer-Musco-Musco-Woodruff); for indefinite divergence Jacobians the bound is in terms of ||J_sym - J_k||_F, still beneficial when the spectrum decays.
XTrace and Na-Hutch++ variants: leave-one-out exchangeable sketch (XTrace, Epperly-Tropp-Webber) gives an unbiased estimator with the Hutch++ rate using the same m products and improved constants, costing m JVP plus O(m**2*d) flops for the reconstruction.
Structured exact trace by coloured probing: if J has bandwidth b (stencil local or autoregressive structure), a distance-b colouring with c colours needs only c JVPs with probe vectors the sum of the colour indicators to give the exact divergence, since cross terms vanish; for lower-triangular Jacobians (autoregressive flows) 1 pass of a masked network gives the diagonal exactly.
Stein-lemma divergence from function values only: E[z.F(x+sigma z)] = sigma*E[div F(x+sigma z)] for z Gaussian, so a gradient-free unbiased estimate of the Gaussian-smoothed divergence needs M evaluations of F (error ~ ||F||/(sigma*sqrt(M))); antithetic pairs z, -z halve the leading error when F is smooth.
Directional finite-difference version of Hutchinson: (z.(F(x+h*z)-F(x-h*z)))/(2h) with Rademacher z replaces the JVP by a central difference when no AD is available, with bias O(h**2*third-derivative) and noise in ratio eps/h.
Taylor-mode or complex-step divergence: complex-step F(x+i*h*e_k) with h=1e-20 gives J_kk to machine precision (Im part divided by h), so div F costs d complex evaluations with no subtractive cancellation; requires an analytic code path (no abs, comparison on complex values, conjugation).
Jacobian sparsity colouring for divergence: for sparse J (PDE stencil), CPR colouring with c colours gives the full J in c JVPs, c about the stencil size (5 for 2D, 7 for 3D standard cross), cutting d JVPs to c; star colouring exploits symmetry (J_sym) and requires fewer colours than distance-2.

Divergence Of Neural And Learned Fields:

Autodiff divergence of an implicit neural field F_theta(x): sum_i d F_i/dx_i via d JVPs or Hutchinson (continuous normalising flows use 1 VJP with Rademacher noise per ODE step, FFJORD, variance as above); exact divergence needs a network with structured Jacobian (triangular or low-rank plus diagonal) to cost 1 pass.
Divergence-free by construction: in 2D u = (d psi/dy, -d psi/dx) from a scalar network psi, in 3D u = curl A_theta (gauge freedom A -> A + grad lambda) so div u = 0 holds to the AD precision (rounding of second derivatives, around 1e-7 in float32), independent of training loss.
Soft div loss (physics-informed constraint) failure mode: penalising ||div F_theta||_2**2 on collocation points does not bound div between points nor in the L-infinity norm; convergence rate of the true residual depends on the network smoothness and sampling; validate on a denser independent grid.
Spectral bias of coordinate networks for derivatives: ReLU networks have a piecewise-constant gradient, so the divergence is a measure and AD gives wrong (zero or constant) values; use smooth activations (SIREN sine, softplus, GELU) and Sobolev training with derivative data to bound the derivative error.
Fourier neural operator divergence: a field represented on a grid with FFT layers gives the divergence by the spectral formula with the layer truncation modes; the learned operator error in L2 does not bound the derivative error; check with the spectral energy of the high-wavenumber residual.
Divergence-free kernel interpolation (matrix-valued RBF): K_df = (Delta*I - grad grad**T) phi(r) gives divergence-free interpolants of scattered vector data (Narcowich-Ward), curl-free uses -grad grad**T phi; interpolant exact div-free everywhere, native-space error O(h**(m)) for a kernel of smoothness m, condition number of the dense Gram matrix O(N**3) cost and ill-conditioning like a scalar kernel.
Divergence-free Gaussian process regression: place a GP on a potential or use K_df of the squared exponential kernel; posterior mean and variance of div F is exactly zero, and the predictive derivative covariance is the second derivative of the kernel, cost O(N**3 d**3) dense or O(N*d) with inducing points.
Divergence-free wavelet bases: the divergence of the Lemarie-Rieusset (or Urban) wavelets is again a biorthogonal wavelet, so the projection onto solenoidal fields is a coefficient filter with O(N) cost and nearly diagonal compression of a smooth field.

Noisy And Scattered Data: Regularised Divergence:

Savitzky-Golay derivative filter for divergence components: local polynomial fit of degree k over 2m+1 points, first-derivative weights for k=2 or 3 are w_j = j/sum_i i**2 = 3*j/(m*(m+1)*(2*m+1)), derivative = sum_j w_j*f_j/h; noise standard deviation sigma*sqrt(3/(m*(m+1)*(2*m+1)))/h; for m=2 the weights are (-2,-1,0,1,2)/10; bias O(h**k m**k f^(k+1)).
Savitzky-Golay order and window choice: derivative bias grows like (m*h)**k*|f^(k+1)|/(k+1)! while noise falls like m**(-3/2); choose m near (sigma/(h*|f^(k+1)|))**(2/(2*k+3)) by cross-validation; polynomial degree 3 for the first derivative is as good as degree 2 for the same window in noise but removes the leading odd-order bias.
Tikhonov-regularised differentiation of noisy components: minimise ||A u - f||**2 + alpha*||L u||**2 with A integration, L = d/dx or d**2/dx**2; alpha by L-curve, generalised cross-validation or discrepancy principle alpha with ||A u - f|| = delta*sqrt(n); gives error O(delta**(1/2)) for the first derivative when u'' is bounded (the optimal rate for this smoothness).
Total-variation regularised differentiation (Chartrand): minimise ||A u - f||**2 + alpha*TV(u) with lagged diffusivity or ADMM, keeps jumps of the derivative (piecewise-smooth divergence such as a shock-bounded source); cost O(N) per iteration with tridiagonal solves, 20 to 50 iterations; staircasing of u is the failure mode.
Kalman-smoother differentiation: model the component as an integrated random walk (state (x, x'), process noise q), Rauch-Tung-Striebel smoother gives x' with variance from the Riccati recursion; equal to a cubic smoothing spline with smoothing parameter q/sigma**2; cost O(N) and works on irregular time samples.
Smoothing spline derivative: minimise sum (f_i-s(x_i))**2 + lam*int s''**2 gives a cubic spline with O(N) banded solve; the derivative has error O(h**(1/2)) pointwise bound at the optimal lam (L2 rate n**(-2/5) for the function and n**(-1/5) for the first derivative for a class with two derivatives, m=2), automatic lam by generalised cross-validation.
Wavelet thresholded divergence: transform each component with wavelets of vanishing moments above the derivative order, soft threshold at sigma*sqrt(2*ln N) (universal), differentiate in the wavelet basis; adaptive to local regularity with near minimax rate N**(-(s-1)/(2*s+1)); costs O(N).
Divergence from noisy velocity by flux averaging: average the Gauss-theorem flux over a box of side L instead of differencing; noise of the divergence estimate ~ sigma/(L*sqrt(number of boundary samples)) falls with L while bias grows as L**2*(nabla**2 div)/24; choose L from a bias-variance table before any pointwise differencing.
Gaussian-process or kriging divergence for scattered noisy samples: GP derivative posterior uses cov(F_i, dF_j/dx_j) = d k/dx; divergence mean = sum_i d/dx_i of the posterior mean, with hyperparameters by marginal likelihood; cost O(N**3) or O(N*m**2) with m inducing points; the kernel must be smooth (squared exponential or Matern with smoothness above 2).
Mollified or weak divergence of discontinuous data: for BV fields the divergence is a measure; evaluate integral of div F against a smooth test function psi as -integral F.grad psi (weak form), which needs no pointwise derivative and converges at the quadrature order of the integral; singular part carries the jump [F.n] across surfaces (Rankine-Hugoniot).
Divergence from particle or point-cloud velocity: build a kernel density estimate and use div(rho u) = continuity residual, or Voronoi cell volume change rate: (d V_i/dt)/V_i = div u at particle i exactly in the Lagrangian cell, error from the tessellation tracking, cost O(N log N) per frame.
Divergence and compressibility from experimental PIV planes: only du/dx + dv/dy is measured in the plane; use mass conservation integrated across the plane (stereo PIV w_z) or assume incompressibility to estimate dw/dz = -(du/dx + dv/dy) as a quality check on the data; random error of du/dx is about sigma_u/(h*sqrt(2)) for central differences.

Enforcing Divergence-Free Constraints:

Chorin projection (exact on a MAC grid): u* from the momentum step, solve D G p = D u*/dt with D the discrete divergence and G = -D**T, then u = u* - dt*G p; the new divergence is the Poisson residual (machine precision for a direct solve, tolerance tol of the iterative one); cost one Poisson solve per step.
Approximate projection on collocated grids (Almgren-Bell-Colella-Howell-Welcome): the Poisson operator is the compact L = D_face G_face, but the collocated gradient is applied afterwards, so div of the final cell-centred field is O(h**2)*(third derivative) rather than rounding; the projection is not idempotent and not a true orthogonal projection, which causes mild numerical dissipation.
Projection boundary conditions: the Neumann problem for the pressure has compatibility sum(div u*)*V = boundary flux; with outflow boundary the solvability is automatic, with closed domains remove the mean (null space of the singular Poisson matrix) and keep the solution up to a constant.
Pressure-correction splitting error (Chorin vs rotational incremental form, Timmermans-Minev-van de Vosse): the standard non-incremental projection is first order in time with a numerical pressure boundary layer; the incremental rotational form is second order for velocity and improves the pressure to about O(dt**(3/2)) in L2.
Grad-div stabilisation: add gamma*(div u, div v) with gamma about 1 to the Stokes or Navier-Stokes weak form (Olshanskii-Reusken); reduces the discrete divergence error of non-conforming pairs (Taylor-Hood) by a factor growing with gamma and improves pressure robustness while worsening the linear-system conditioning like gamma.
Scott-Vogelius and divergence-conforming pairs: Raviart-Thomas or BDM with discontinuous pressure yields exactly div-free discrete velocity (div V_h = Q_h by the commuting diagram, polynomial degree k to k-1), with divergence-conforming DG (Cockburn-Kanschat-Schotzau) adding upwind tangential jumps for the viscous term.
Pressure-robust reconstruction (Linke): apply an H(div)-conforming reconstruction operator to the test functions of the right-hand side (BDM reconstruct), making the velocity error independent of the pressure norm and of the Reynolds number 1/nu; one reconstruct per step, local cost O(p**d) per cell.
Divergence cleaning in MHD with projection (Brackbill-Barnes): solve L phi = div B each step, B = B - grad phi; exact to the tolerance and conservation of momentum is lost since the magnetic energy is changed; cost one Poisson solve per step.
Hyperbolic divergence cleaning (GLM-Dedner): dB/dt + grad psi = 0 and d psi/dt + c_h**2*div B = -(c_h**2/c_p**2)*psi with c_h the largest wave speed and c_p**2 = c_r*c_h with the common choice c_r = 0.18; divergence errors are transported at speed c_h and damped at rate c_h**2/c_p**2; costs one extra scalar field and a CFL-limited wave speed.
Powell eight-wave source terms for divergence: add -div B*(0, B, u, u.B) to the induction and energy equations so div B errors are advected with the flow; non-conservative (violates exact momentum conservation of order the div B error) but stable and very cheap, zero extra fields.
Constrained transport (Evans-Hawley): store the magnetic flux density on faces and the electric field on edges; B update B_f -= dt*(oint E.dl)/A makes the discrete divergence of B a sum of cancelling edge terms, so div B stays at the initial value to rounding; upwind CT (Gardiner-Stone) averages Godunov face fluxes to edge EMFs with a second order accurate mix.
Staggered Yee update as constrained transport: the Yee curl-curl update leaves the discrete divergence of B unchanged for any dt, and charge-conserving current deposition (Villasenor-Buneman, Esirkepov) keeps div E = rho/eps0 for all steps; non-conserving deposition requires a Marder correction.
Marder divergence correction: add d*grad(div E - rho/eps0) to the E update, equivalent to diffusing the Gauss-law error epsilon with coefficient d; explicit stability needs d*dt <= h**2/(2*dim); multiple passes per step (3 to 5) suffice for PIC.
Divergence-free initialisation by stream function or vector potential: u = curl A on a staggered mesh with A on edges gives div u = 0 to rounding by the discrete identity div curl = 0 (Whitney 1-form edges, 2-form faces); in 2D u = (psi_y, -psi_x) at faces using node values of psi.
Divergence-free procedural turbulence (curl noise, Bridson): u = curl of vector noise potential, boundary-modulated by the ramp function of the distance to obstacles so that u.n = 0; exactly div-free analytically and with compatible finite differences to rounding; cost 1 curl per sample.
Divergence-free interpolation on a MAC grid: interpolate face fluxes with the Raviart-Thomas (Whitney) basis, which gives piecewise-linear normal components and exact div-free interpolation of a div-free discrete field, while bilinear component interpolation does not preserve div = 0.
Augmented Lagrangian (Uzawa) for strict incompressibility: iterate u_(k+1) solving (A + r*B**T B) u = f + r*B**T B u_k - B**T p_k, then p_(k+1) = p_k - r*B u_(k+1); the divergence residual contracts faster for larger r (a factor of order nu/(nu+r) per iteration), at the price of worse conditioning of A + r*B**T B.

Helmholtz-Hodge And Potential-Based Divergence Splitting Numerics:

Periodic Helmholtz projection by FFT: P u_hat(k) = u_hat - k*(k.u_hat)/|k|**2 for k different 0; the post-projection spectral divergence is round-off (maximum 2.9e-14 on a 16 by 16 random periodic field, checked); the mean mode k=0 is kept; cost 2*d FFTs.
Nyquist handling in projection: set the Nyquist component of the projected field and its wavenumber derivative to zero (or use symmetric wavenumber 0 at k=N/2) so that the real field has an exactly zero discrete divergence and the projection is a true real projection.
Poisson solve for the scalar potential on a bounded box (Neumann or Dirichlet): L phi = div u with DCT-I or DST by separability costs O(N log N); multigrid O(N) with red-black Gauss-Seidel smoothing and convergence factor about 0.1 per V-cycle; conjugate gradients with incomplete Cholesky preconditioning O(N**(1+1/d)).
Natural Helmholtz-Hodge decomposition on bounded domains (Bhatia-Norgard-Pascucci-Bremer): u = grad D + curl R + h with boundary conditions n.curl R = 0 on the boundary, tangential flux zero for D, harmonic remainder h; computed by two Poisson problems and a least-squares projection for h; uniqueness requires the boundary condition choice.
Vector-potential recovery in 3D (u div-free to A): solve curl curl A = curl u with Coulomb gauge div A = 0 by the three-component Poisson (-Delta A = omega) on periodic boxes or with the tree-cotree gauge (set A=0 on the edges of a spanning tree) on edge-element meshes; Biot-Savart integral direct cost O(N**2) or O(N) with FMM.
Biot-Savart from vorticity (field reconstruction): u(x) = (1/(4*pi))*integral omega(y) x (x-y)/|x-y|**3 dy; the regularised kernel K_delta = (1/4pi) (x-y)/(|x-y|**2+delta**2)**(3/2) gives error O(delta**2) smoothing plus O((h/delta)**m) quadrature, converging when delta = h**q with q<1 (Beale-Majda); cost with FMM O(N), treecode O(N log N).
Vortex blob divergence consistency: blob velocity fields u = sum Gamma_j*K_delta(x-x_j) are exactly div-free (K is a curl) for any set of weights; the fidelity of omega = curl u needs gamma_j*(blob overlap) controlled so that the smoothed vorticity interpolation error O((h/delta)**m + delta**p) holds, redistribute or remesh particles periodically.
Fast multipole for div-free reconstruction: far-field truncated multipole with p terms has relative error about theta**(p+1) with theta the opening angle (about 0.5 for p=8 giving 1e-3 to 1e-4 in 3D), cost O(N) and the potential-derived velocity is exactly div-free by differentiating a potential expansion.
Helmholtz decomposition on triangular meshes: solve L phi = div_V u (cotangent Laplacian, vertex area) and L_dual psi = curl_dual u, remainder harmonic; both are Poisson problems of O(N) with multigrid; see Edge Flows, Curl And Helmholtz Decomposition On Clique Complexes and Discrete Helmholtz-Hodge Decomposition in the discrete vector calculus catalog.
Divergence-free projection by least-squares (mass-conserving interpolation, Sherman): minimise int |u - u0|**2 subject to div u = 0 by Lagrange multiplier lambda with Laplace(lambda) = -div u0; used for wind-field and ocean-flow adjustment; one Poisson solve and one gradient, which makes the corrected field the L2-nearest div-free field.

Finite Element Recovery Of Divergence And Error Estimation:

H(div) recovery commuting identity: for Raviart-Thomas RT_k (or BDM_(k+1)) the divergence maps onto discontinuous P_k exactly (div V_h = W_h), so the finite element divergence is the L2 projection of div u with order k+1 and no recovery needed (Arnold-Falk-Winther); see Spaces P_r Lambda^k And P_r^- Lambda^k (Arnold-Falk-Winther) in the discrete catalog.
Superconvergent patch recovery (Zienkiewicz-Zhu SPR): least-squares fit of a polynomial of the same degree as the element to the Gauss-point (superconvergent) values over each nodal patch; recovered gradient (and divergence by summation) converges at O(h**(p+1)) on uniform meshes versus O(h**p) raw, constant effectivity of the error estimator tends to 1; fails near boundaries and on very irregular meshes.
Zienkiewicz-Zhu error estimator effectivity: eta = ||sigma* - sigma_h|| with sigma* recovered; effectivity index theta = eta/||e|| tends to 1 under superconvergence, 0.9 to 1.2 typical on smooth problems, drops below 0.5 on singular problems without graded meshes.
Equilibrated flux recovery (Prager-Synge, Braess-Schoberl): construct a div-conforming flux sigma* with div sigma* = f in each element, then ||grad(u-u_h)|| <= ||sigma* + grad u_h|| guaranteed (constant free) with local patchwise mixed problems; cost O(N) with small patches of size n_patch.
Recovery by averaging (Clement or nodal averaging) of divergence of non-conforming fields: nodal average of element divergences is O(h) at nodes for P1 elements, O(h**2) superconvergent only on symmetric (parallelogram) patches.
Residual a posteriori divergence estimator: eta_K**2 = h_K**2*||f - div(sigma_h)||**2 + sum_(edges) h_e*||[sigma_h.n]||**2, reliable and efficient up to mesh-independent constants for H(div) problems; used for adaptive refinement with Dorfler marking theta about 0.5.
Div recovery with Nedelec edge elements: curl N_k = RT_k, so in 3D a div-free flux u = curl A_h is exactly div-free in the space of RT faces (div curl = 0 as an identity of the exact sequence), and the local divergence error of u_h arises only from the nonconformity of the data.

Surfaces, Level Sets And Manifolds:

Surface divergence by tangential projection: div_Gamma F = tr((I - n n**T)*grad F) = div F - n.(grad F) n for a field extended off the surface; the extension is irrelevant when F is tangent only and the normal is smooth; error is the normal-derivative term n.(dF/dn) if F is extended with non-constant normal behaviour.
Closest point method for divergence on a surface: extend F constantly in the normal direction by F(cp(x)), compute the divergence with standard finite differences in a band of half-width of order (p+2)*h*sqrt(d)/2 for Lagrange interpolation degree p and interpolate; high-order accuracy with Lagrange interpolation of degree p; vector fields need the rotation of components at the closest point.
Level-set surface divergence: with signed distance phi, normal n = grad phi/|grad phi| and P = I - n n**T, evaluate div_Gamma by finite differences on the narrow band; accuracy O(h**2) away from the medial axis and degrades at curvature radius below 2h; cost O(N_band).
Surface finite element divergence: tangential vector fields in Raviart-Thomas elements transported by the contravariant Piola map on a flat triangulation approximating Gamma: geometric consistency error O(h**2) with piecewise linear surfaces plus the discretisation error; the divergence theorem on closed surfaces integral div_Gamma F dA = 0 holds exactly for tangent fields.
Discrete exterior calculus divergence on triangle meshes: divergence as the dual boundary of the star of 1-cochains, vertex value = (1/A_v)*sum over incident edges of (cotan weight form flux); exact discrete Stokes holds for any mesh, convergence only for regular or Delaunay meshes; see Hodge Star, Codifferential And Laplace-de Rham Operator and Convergence Results, Obstructions And Counterexamples in the discrete vector calculus catalog.
Spherical divergence with spectral harmonics: expand the vector field in vector spherical harmonics (or the pair (div, vorticity) scalar potentials), div = -Laplace_S Psi with spectral accuracy in degree L; transform cost O(L**3) per field with fast transforms and the pole singularity avoided by the double-Fourier-sphere method.

Diagnostics, Error Laws And Failure Modes:

Divergence residual norms: report ||div u_h||_(L2), ||div u_h||_(L inf) and the flux closure error max over random cells of |sum_f u.n A|/(V*|u|/h); exact conservation shows the closure error at the rounding level (1e-15 relative), second order schemes show 1e-3 at h=0.1.
Convergence order from a grid sequence (Richardson): p ~ log2(e_h/e_(h/2)) and extrapolated divergence d_h + (d_h-d_(2h))/(2**p-1); grid convergence index GCI = 1.25*|d_(h/2)-d_h|/(2**p-1)/|d_(h/2)| gives a 95 percent bound for three grids with safety factor 1.25.
Test of div curl = 0: compute div(curl A) for random A; compatible staggered or mimetic operators give 1e-16, collocated central stencils give exactly 0 only on periodic uniform grids, FD on curvilinear grids give O(h**2) metric error unless the GCL form is used.
Test for hidden nonzero mean flux: sum over the periodic domain of the divergence must be exactly 0 for any periodic field; a nonzero sum signals an inconsistent boundary closure or dropped metric terms.
Pre-asymptotic failure at under-resolved fields: central divergence of sin(k*x) has relative error (k*h)**2/6 so error 1 percent at 10 points per wavelength and 50 percent at 3.5 points per wavelength, where the spectral and compact schemes are 1e-4 and 1e-3 respectively; a mode with k*h above pi/2 for the central stencil gives amplitude below 64 percent.
Modified wavenumber table: central difference k_eff*h = sin(k*h), staggered k_eff*h = 2*sin(k*h/2), fourth-order central = (4/3)*sin(k*h) - (1/6)*sin(2*k*h), Lele sixth-order Pade k_eff*h = (a*sin(k*h) + (b/2)*sin(2*k*h))/(1 + 2*alpha*cos(k*h)); see Fourier Symbols And Modified Wavenumbers Of Grid Operators in the discrete catalog.
Interval or certified check of a div-free claim: with rational or interval arithmetic evaluate div F symbolically at test points and the Lipschitz bound of div F on a box; to certify |div F|<tol on a box use a Taylor model of order 2 with remainder bound, cost grows exponentially with dimension d.
Two-method comparison rule: compare spectral and finite-volume divergence on the same data; difference larger than the estimated truncation error of the cheaper method signals under-resolution or a discontinuity; an agreement to the cheaper method's predicted error is the acceptance test.

Fluid, Electromagnetic And Transport Uses Of Computed Divergence:

Compressibility and dilatation from data: the dilatation Theta = div u of a measured or simulated flow identifies compression regions (large negative values) and shocklets; evaluate it with the conservative FV divergence and use the Ducros switch s = Theta**2/(Theta**2+omega**2+1e-30) to blend central and upwind fluxes.
Continuity residual as a data-quality diagnostic: for incompressible data the RMS of div u divided by the RMS of |grad u| (dimensionless) should be below the PIV random error level of about sigma_u/(h*|grad u|*sqrt(2)); values of order 1 flag registration or out-of-plane errors.
Mass-conserving interpolation from scattered wind or ocean data: minimise the L2 distance to the observations subject to div u = 0 with boundary flux constraints (Sasaki variational adjustment), one Poisson solve with Neumann data, residual divergence at the Poisson tolerance; the adjustment size gives the quality indicator.
Gauss-law charge from computed fields: Q_enc = eps0*integral div E dV = eps0*closed-surface flux; with a charge-conserving staggered scheme the discrete Gauss law holds to rounding for all t if it holds initially, and the error from other schemes grows linearly in time and is measured by max|div E - rho/eps0|.
Electrostatic field of scattered charges without grids: direct sum div E = rho/eps0 is trivial, but solving E = -grad phi by P3M or particle-mesh gives E with force error O(h**2) (CIC) and O(h**4) for TSC with Ewald splitting; cost O(N log N); the divergence of the mesh-interpolated field differs from rho by the assignment error.
Divergence of the Poynting vector and energy balance check: sum over cells (div S) + d u/dt + J.E must vanish to O(dt**2, h**2) for a second-order Yee scheme and to rounding for the discrete Poynting theorem of the staggered leapfrog; use as an invariant monitor.
Kinematic mass conservation on the free surface: depth-averaged continuity d h/dt + div(h u) = 0 with well-balanced hydrostatic reconstruction (Audusse) that preserves the lake at rest to rounding while the plain flux difference creates a divergence of order g*h*(bed slope error).
Lagrangian transport from div u: the Jacobian of the flow map obeys d ln J/dt = div u along trajectories, so the volume change of a material region is computed by integrating div u along the path (error from the ODE integrator, order 4 with RK4) or by the determinant of the flow-map gradient; the two agree to the interpolation error and test incompressibility.
Particle-in-cell divergence of the current: charge continuity d rho/dt + div J = 0 requires J deposited from the particle displacement across cell faces (Esirkepov second order or Umeda zigzag) and holds to rounding at the face level, while J = q*v*S interpolation violates it at small but accumulating levels, corrected by Marder.
Smoothed-particle divergence of velocity for density: the continuity density d rho_i/dt = rho_i*sum_j V_j*(u_i-u_j).grad_i W_ij needs the symmetric pair form for mass conservation; consistency O(h**2) after kernel normalisation Shepard filtering every 20 to 30 steps removes the density noise.
Smoothed-particle hyperbolic divergence cleaning: the GLM cleaning of Dedner extended to SPH uses a scalar psi on particles with the SPH divergence of B and damping time scale tau = h/(sigma*c_h); constrained versions (Tricco-Price) conserve the energy of the magnetic field better than Powell source terms.

Further Numerical Variants And Failure Cases:

Dispersion-relation-preserving (DRP) divergence stencil (Tam-Webb): choose the coefficients of a seven-point central stencil to minimise integral |k_eff*h - k*h|**2 over (0, 1.1) instead of maximising the Taylor order; gives 4th order formal accuracy with resolution of about 5 points per wavelength at 0.4 percent error; coefficients a1..a3 = 0.77088238, -0.16670590, 0.02084314 (standard; unchecked here).
Optimised compact scheme with spectral filtering (Visbal-Gaitonde): sixth-order compact divergence plus a tridiagonal filter alpha_f*(f_(i-1)+f_(i+1)) + f_i with alpha_f in (-0.5, 0.5) (0.45 typical) applied every step to remove grid-to-grid oscillations without noticeable damping below k*h of 0.5*pi.
Weighted essentially non-oscillatory (WENO5) numerical flux divergence: smooth data order 5, drop to order 3 at a critical point (WENO-Z restores order 5) and 1 at a shock; cost about 3 times a linear 5th-order flux due to the smoothness indicators; the divergence is the conservative flux difference, F(i+1/2)-F(i-1/2) over h.
Discontinuous Galerkin divergence in an element: modal basis degree p with weak form of div and numerical flux on faces gives hp-convergence O(h**(p+1)) for L2 and cost O(p**(d+1)) per element for sum-factorisation tensor elements; the local divergence is not continuous across faces, which matters for post-processing.
Residual distribution or flux-vector splitting derivative on hexahedral cells with the face-averaged Gauss form: use Gauss-quadrature face points of order higher than the polynomial degree to avoid aliasing in the product of metric and flux (under-integration instabilities in SEM and DG).
Rounding structure of the FV divergence on very different cells: summing six face fluxes of magnitude F_big with a difference of order epsilon_rel yields absolute rounding error of order 6*eps*F_big/V, so for nearly uniform fields subtract a reference value F_0 from all faces first (exactly cancelling sum(S_f) = 0) to eliminate the bias.
Failure of the pointwise divergence on non-smooth coefficients: a field F = k(x)*grad u with a jump in k has a continuous normal flux but a discontinuous grad u, so the pointwise divergence of the interpolated gradient is wrong near the jump; use harmonic averages of k at faces for the flux (second order in the sense of the flux).
Adaptive mesh refinement divergence at coarse-fine boundaries: the flux matching (reflux) step makes the composite divergence conservative; without it a spurious source of order (h_c-h_f)/h_c times the flux appears at the interface (Berger-Colella reflux).
Tensor-product low-rank compression of the divergence on high-dimensional data (d above 4): represent F in tensor-train format with ranks r; derivative in each direction acts on one core at cost O(d*n*r**2), so the divergence rank is at most 2r, and rounding with SVD truncation threshold eps controls error to eps*||F||.
Sparse-grid divergence: on a sparse grid of level n with combination technique, the first derivative converges at O(h_n**2*log(1/h_n)**(d-1)) for mixed second derivatives of bounded variation, with N ~ h_n**(-1)*log(1/h_n)**(d-1) points instead of h**(-d); divergence evaluation costs O(N*d).
Differentiation in the frequency domain for irregular samples (NUFFT): non-uniform FFT of type 1 and 2 with kernel width w gives the Fourier divergence of scattered data with relative error about 10**(-w+1) and cost O(N log N + M*w**d); accuracy depends on the oversampling factor 2 and on the data being band-limited.
Stability of the Fourier divergence for aliased input: if the field has content above N/2 the computed divergence has aliased modes folded to low k with the wrong sign for odd derivatives (k -> k - N), error of the order of the field amplitude in these modes times k*h, not small.
Tolerance policy in the divergence fallback ladder: use the exact AD or symbolic divergence if F is available as code, the structured FV or spectral divergence if sampled, a regularised estimator if noisy (Savitzky-Golay with m chosen by the bias-variance rule), a Gauss-flux average for discontinuous data, and verify any result by the two-method comparison and the flux closure check of the diagnostics chapter.
