Scope: Exhaustive catalog of mathematical curl (rotational / vorticity): 3D Cartesian, 2D scalar curl, Levi-Civita & determinant forms, coordinate-free circulation limit, algebraic & second-order vector identities, Stokes' theorem, Helmholtz-Hodge decomposition, cylindrical/spherical/curvilinear coordinates, electromagnetic & Beltrami fields, exterior calculus, 7D octonionic curl, tensor curl, distributional/jump curl, and discrete DEC/Yee-grid curl. Expanded coverage: definitions and index notation; curl formulas in Cartesian, polar, cylindrical, spherical, parabolic/elliptic cylindrical, prolate/oblate spheroidal, toroidal, bipolar, bispherical, paraboloidal and general curvilinear/covariant (Christoffel, Levi-Civita) form; full identity tables (products, curl curl, Lamb vector, Jacobian antisymmetric part); Helmholtz/Hodge decompositions, Clebsch/Euler potentials, Beltrami and force-free fields, vector potentials and gauge freedom; differential forms and Poincare lemma; Stokes/Green/Kelvin/Helmholtz-vortex/Biot-Savart/Ampere/Faraday theorems and Maxwell curl equations in all standard forms; large tables of curls of standard fluid, vortex and electromagnetic fields; tensor/matrix curl with row/column conventions, Saint-Venant compatibility, curl in 2D/4D/nD, quaternionic/Clifford, complex-analytic and relativistic settings; discrete and numerical curl (finite differences, Yee grid, spectral, vorticity-streamfunction, Whitney/Nedelec elements, DEC, graph Hodge theory); and machine-learning uses (curl-free/divergence-free networks, score fields, game dynamics, optical flow).

Cartesian 3D Curl: nabla x F = (dF_z/dy - dF_y/dz) e_x + (dF_x/dz - dF_z/dx) e_y + (dF_y/dx - dF_x/dy) e_z
Levi-Civita Index Form: (nabla x F)_i = eps_(ijk) * d_j F_k (Einstein summation over j,k in {1,2,3})
2D Scalar Curl (Vorticity): curl_2D(F_x, F_y) = dF_y/dx - dF_x/dy = (nabla x (F_x, F_y, 0)) . e_z
Circulation-Per-Area Definition: (nabla x F)(p) . n = lim_(|S|->0) (1 / |S|) * oint_(dS) F . dr
Linearity of Curl: nabla x (a*F + b*G) = a*(nabla x F) + b*(nabla x G) (constants a, b)
Scalar-Vector Product Rule: nabla x (phi * F) = phi * (nabla x F) + (nabla phi) x F
Curl of Cross Product: nabla x (F x G) = F*(nabla . G) - G*(nabla . F) + (G . nabla)F - (F . nabla)G
Gradient of Dot Product Identity: nabla(F . G) = (F . nabla)G + (G . nabla)F + F x (nabla x G) + G x (nabla x F)
Curl of Gradient (Irrotational Identity): nabla x (nabla phi) = 0 (for C**2 scalar field phi)
Divergence of Curl (Solenoidal Identity): nabla . (nabla x F) = 0 (for C**2 vector field F)
Curl of Curl (Vector Laplacian): nabla x (nabla x F) = nabla(nabla . F) - nabla**2 F
Conservative Field Criterion: nabla x F = 0 on simply connected domain U <=> F = nabla phi (exact 1-form)
Stokes' Theorem (Classical 3D): iint_S (nabla x F) . n dS = oint_(dS) F . dr
Green's Theorem (2D Curl Form): iint_D (dF_y/dx - dF_x/dy) dA = oint_(dD) F . dr
Kelvin Circulation Theorem: d/dt oint_(C(t)) v . dr = oint_(C(t)) (dv/dt) . dr = 0 (barotropic inviscid flow)


Curl Table:

| vector field / expression | curl (nabla x F) |
|---|---|
| **Basic Cartesian & Polynomial Fields** | |
| Constant field (c_x, c_y, c_z) | (0, 0, 0) |
| Position vector r = (x, y, z) | (0, 0, 0) |
| Scaled radial power r**p * r_vec | (0, 0, 0) (r > 0) |
| Linear matrix field A * r | (A_32 - A_23, A_13 - A_31, A_21 - A_12) (axial vector of skew(A)) |
| Rigid-body rotation omega x r | 2 * omega (constant angular velocity) |
| 2D rigid rotation (-omega*y, omega*x, 0) | (0, 0, 2*omega) |
| Pure shear (a*y, 0, 0) | (0, 0, -a) |
| Symmetric stretch (a*x, b*y, c*z) | (0, 0, 0) |
| Cross-axis linear (y*z, z*x, x*y) | (0, 0, 0) (gradient of x*y*z) |
| Cyclic quadratic (y**2, z**2, x**2) | (-2*z, -2*x, -2*y) |
| Polynomial monomial (x**a * y**b * z**c, 0, 0) | (0, c*x**a*y**b*z**(c-1), -b*x**a*y**(b-1)*z**c) |
| **Central, Conservative & Singular Fields** | |
| Central radial field f(r) * r_hat | (0, 0, 0) (r > 0, C**1 f) |
| Coulomb / Newtonian r_vec / r**3 | (0, 0, 0) on R**3 \ {0} |
| 2D irrotational vortex (-y, x, 0) / (x**2 + y**2) | (0, 0, 0) on R**2 \ {0} (non-simply-connected, circ = 2*pi) |
| Rankin vortex core (omega*r_perp for r<=R, K/r_perp for r>R) | 2*omega*e_z (r < R), 0 (r > R) |
| Biot-Savart infinite wire (mu_0*I/(2*pi)) * (-y, x, 0)/(x**2+y**2) | mu_0 * I * delta(x) * delta(y) * e_z |
| **Cylindrical, Spherical & Curvilinear Coordinates** | |
| Cylindrical F = (F_rho, F_phi, F_z) | ((1/rho)*dF_z/dphi - dF_phi/dz) e_rho + (dF_rho/dz - dF_z/drho) e_phi + (1/rho)*(d(rho*F_phi)/drho - dF_rho/dphi) e_z |
| Cylindrical azimuthal swirl F = f(rho) * e_phi | (f'(rho) + f(rho)/rho) * e_z |
| Cylindrical helical field (0, a*rho, b) | 2*a * e_z |
| Spherical F = (F_r, F_theta, F_phi) | (1/(r*sin(theta)))*(d(F_phi*sin(theta))/dtheta - dF_theta/dphi) e_r + (1/r)*((1/sin(theta))*dF_r/dphi - d(r*F_phi)/dr) e_theta + (1/r)*(d(r*F_theta)/dr - dF_r/dtheta) e_phi |
| Spherical purely azimuthal F = f(r,theta) * e_phi | (1/(r*sin(theta)))*d(f*sin(theta))/dtheta e_r - (1/r)*d(r*f)/dr e_theta |
| Orthogonal curvilinear (h_1, h_2, h_3) | (1/(h_1*h_2*h_3)) * det([h_1*e_1, h_2*e_2, h_3*e_3; d_1, d_2, d_3; h_1*F_1, h_2*F_2, h_3*F_3]) |
| **Trigonometric, Exponential & Electromagnetic Fields** | |
| Plane wave E_0 * e**(i*(k . r - w*t)) | i * (k x E_0) * e**(i*(k . r - w*t)) |
| Beltrami / ABC flow (A sin z + C cos y, B sin x + A cos z, C sin y + B cos x) | F itself (eigenfield of curl with lambda = 1) |
| Taylor-Green 2D vortex (sin x * cos y, -cos x * sin y, 0) | (0, 0, 2 * sin x * sin y) |
| Uniform B-field vector potential A = (1/2) * (B_0 x r) | B_0 |
| Magnetic dipole vector potential A = (mu_0/(4*pi)) * (m x r)/r**3 | (mu_0/(4*pi)) * (3*(m . r_hat)*r_hat - m)/r**3 (r > 0) |
| Exponentially damped swirl e**(-a*r**2) * (-y, x, 0) | (0, 0, 2*(1 - a*r**2)*e**(-a*r**2)) (r**2 = x**2 + y**2) |

==================== GENERALIZED, EXTERIOR CALCULUS, TENSOR, DISTRIBUTIONAL, AND DISCRETE CURL ====================

Advanced Curl Theorems:

Exterior Derivative (1-Form to 2-Form): d(F_1 dx + F_2 dy + F_3 dz) = (dF_3/dy - dF_2/dz) dy^dz + (dF_1/dz - dF_3/dx) dz^dx + (dF_2/dx - dF_1/dy) dx^dy
Musical / Hodge Correspondence: curl(F) = (* d (F^flat))^sharp on oriented Riemannian 3-manifold
nD Antisymmetric Exterior Curl: (d F)_(ij) = d_i F_j - d_j F_i (valid for any dimension n >= 2)
7D Octonionic Cross-Product Curl: (nabla_7 x F)_i = sum_(j,k=1..7) c_(ijk) * d_j F_k (exists only in R**3 and R**7)
Covariant Curl on Riemannian Manifold: (d alpha)_(ij) = nabla_i alpha_j - nabla_j alpha_i = d_i alpha_j - d_j alpha_i (torsion-free Christoffel terms cancel)
2-Tensor Curl & Saint-Venant Compatibility: (nabla x T)_(ij) = eps_(ikl) * d_k T_(lj); strain eps compatible <=> nabla x (nabla x eps)^T = 0
Distributional (Weak) Curl: <nabla x F, phi> = <F, nabla x phi> for all test fields phi in C_c**infty(R**3, R**3)
Helmholtz-Hodge Decomposition: F = -nabla phi + nabla x A + h (irrotational + solenoidal + harmonic components)
Discrete Exterior Calculus (DEC) Curl: (curl_h F)_f = (1 / area(f)) * sum_(e in df) orient(f,e) * F_e * len(e)

Advanced Curl Table:

| generalized operator / field | curl result / condition |
|---|---|
| 1-form alpha = F_i dx^i on R**n | d alpha = sum_(i<j) (d_i F_j - d_j F_i) dx^i ^ dx^j |
| Piecewise smooth F with jump across surface S | H(g)*(nabla x F) + delta(g)*(nabla g x [F]) (tangential jump condition n x [F]) |
| Infinite solenoid B = B_0 inside, 0 outside (rho = R) | B_0 * delta(rho - R) * e_phi (= mu_0 * J_s; corrected sign: curl B = -(dB_z/drho) e_phi) |
| 2D point vortex (-y, x, 0)/(x**2 + y**2) (distributional) | 2*pi * delta(x)*delta(y) * e_z |
| Maxwell-Faraday law | nabla x E = -dB/dt |
| Ampere-Maxwell law | nabla x B = mu_0 * J + mu_0 * eps_0 * dE/dt |
| Force-free Beltrami / Chandrasekhar-Kendall mode | nabla x B = lambda * B (lambda != 0 scalar) |
| Gauge invariance of magnetic vector potential | nabla x (A + nabla chi) = nabla x A = B |
| Discrete Yee-grid (FDTD) curl z-component | (E_y(i+1/2,j) - E_y(i-1/2,j))/dx - (E_x(i,j+1/2) - E_x(i,j-1/2))/dy |
| Discrete DEC curl-of-gradient exactness | d_1 * d_0 = 0 identically on any simplicial or cubical mesh |

==================== CURL DEFINITIONS AND COORDINATE FORMULAS IN ALL STANDARD ORTHOGONAL SYSTEMS ====================

Curl Definitions and Forms:

Component Limit Definition: (nabla x F) . n = lim_(S->p) (1 / area(S)) * oint_(dS) F . dr over a small planar loop with unit normal n (right-hand rule, F C**1)
Determinant Form (Cartesian): nabla x F = det([e_x, e_y, e_z; d/dx, d/dy, d/dz; F_x, F_y, F_z]) expanded along the first row (formal determinant, derivatives act on F_j)
Cross-Product Operator Form: nabla x F = sum_(i) e_i x (dF/dx_i) (sum over Cartesian directions i = 1,2,3)
Curl as Antisymmetric Derivative: d_i F_j - d_j F_i = eps_(ijk) * (nabla x F)_k (so the antisymmetric part of the Jacobian determines the curl)
Component Curl Notation: curl F = rot F = nabla x F (rot is the European notation; vorticity omega = curl v for velocity v)
Directional Definition via Surface Integral: nabla x F = lim_(V->p) (1 / vol(V)) * iint_(dV) n x F dS (coordinate-free curl via boundary surface integral, outward normal n)
Curl Rotation Interpretation: for a small paddle wheel in the field F with axis n, the angular velocity is (1/2) * (nabla x F) . n
Rotation Rate and Vorticity: a fluid element of velocity field v rotates rigidly with local angular velocity (1/2) * curl v = omega / 2
Dimension of Curl: if F has units [F] and length scale L then curl F has units [F]/L (1/s for a velocity field)
Pseudovector Nature of Curl: under reflection x -> -x the curl of a polar vector field is an axial vector (pseudovector) field
Curl Under Rotation: for a rotation matrix Q in SO(3), curl[Q F(Q**T x)](x) = Q (curl F)(Q**T x) (covariant under proper rotations)
Curl Under Improper Orthogonal Map: for orthogonal Q with det(Q) = -1, curl[Q F(Q**T x)] = -Q (curl F)(Q**T x)
Curl Under Scaling: if G(x) = F(a*x) with constant a then (curl G)(x) = a * (curl F)(a*x)
Curl Under Translation: curl[F(x - x0)] = (curl F)(x - x0) (translation invariance)
Curl in Moving Frame: in a frame rotating with constant angular velocity Omega the relative velocity satisfies curl v_rel = curl v_abs - 2*Omega
Curl Locality: curl F at p depends only on the first derivatives of F at p (a first-order differential operator)
Symbol of Curl: the principal symbol of curl is sigma(xi) F = i * (xi x F) (a constant-rank operator with kernel xi * scalar, rank 2 for xi != 0)
Curl Kernel on R**3: ker(curl) on smooth fields over R**3 = {grad phi} (all curl-free fields are gradients)
Curl Range on R**3: range(curl) = {G: div G = 0} for smooth fields over R**3 (every solenoidal field is a curl)
Curl Adjoint Property: on R**3 with decay, integral(G . curl F dV) = integral(F . curl G dV) (curl is formally self-adjoint)
Curl Symmetric Bilinear Form: integral(G . curl F dV) - integral(F . curl G dV) = oint (F x G) . n dS (boundary term)
Curl Integration by Parts Vector Form: iiint_V (nabla x F) dV = iint_(dV) n x F dS (outward unit normal n)
Curl-Gradient Surface Form: iint_S (n x nabla phi) dS = oint_(dS) phi dr (Stokes for a scalar)
Generalized Stokes with Cross Product: iint_S (n x nabla) x F dS = oint_(dS) dr x F (Kelvin-Stokes generalization, suitable orientation)
Generalized Kelvin-Stokes (Dot Form): iint_S (dS x nabla) . F = oint_(dS) dr . F (equals the classical Stokes theorem since (dS x nabla) . F = dS . (nabla x F))

Index Notation and Levi-Civita Identities:

| expression | value / identity |
|---|---|
| (nabla x F)_i with summation | eps_(ijk) * d_j F_k (summation over repeated indices j,k) |
| Levi-Civita symbol eps_(ijk) | +1 for (123),(231),(312); -1 for (132),(213),(321); 0 if any index repeated |
| eps_(ijk) * eps_(imn) | delta_(jm) * delta_(kn) - delta_(jn) * delta_(km) |
| eps_(ijk) * eps_(ijn) | 2 * delta_(kn) |
| eps_(ijk) * eps_(ijk) | 6 |
| eps_(ijk) * eps_(lmn) | det of the 3x3 matrix with entries delta between (i,j,k) and (l,m,n) |
| Cross product index form (a x b)_i | eps_(ijk) * a_j * b_k |
| Triple product a . (b x c) | eps_(ijk) * a_i * b_j * c_k = det([a; b; c]) |
| Index form of curl of curl | (nabla x (nabla x F))_i = d_i d_j F_j - d_j d_j F_i |
| Index form curl grad = 0 | eps_(ijk) * d_j d_k phi = 0 (antisymmetric times symmetric, C**2 phi) |
| Index form div curl = 0 | d_i (eps_(ijk) d_j F_k) = 0 (mixed second derivatives symmetric) |
| Index form of curl(phi F) | eps_(ijk) * (d_j phi) * F_k + phi * eps_(ijk) * d_j F_k |
| Index form of curl(F x G) | d_j (F_i G_j - F_j G_i) (derived from eps_(ijk) eps_(klm) d_j (F_l G_m)) |
| Vorticity-strain splitting of Jacobian | d_j F_i = S_(ij) + Omega_(ij), S = (1/2)(J + J**T), Omega = (1/2)(J - J**T), J_(ij) = d_j F_i |
| Axial vector of Omega | Omega_(ij) = (1/2)(d_j F_i - d_i F_j) = -(1/2) * eps_(ijk) * (nabla x F)_k |
| Jacobian antisymmetric action | (J - J**T) a = (nabla x F) x a for any constant vector a, J_(ij) = d_j F_i |
| Magnitude of curl from Jacobian | abs(nabla x F)**2 = (1/2) * norm(J - J**T)_F**2 (Frobenius norm) |
| Curl in terms of skew part | nabla x F = vec(J - J**T) with vec(W) = (W_32, W_13, W_21), J_(ij) = d_j F_i |
| Trace and curl of Jacobian | tr(J) = nabla . F (symmetric part), curl F comes only from the antisymmetric part |
| Second invariant of velocity gradient | Q = (1/2) * (norm(Omega)_F**2 - norm(S)_F**2) (Q-criterion, positive in vortex cores, incompressible flow) |
| Helicity density | h = F . (nabla x F) = eps_(ijk) F_i d_j F_k |
| Curl of Lamb-type product omega x v | curl(omega x v) = omega * (nabla . v) - v * (nabla . omega) + (v . nabla) omega - (omega . nabla) v |

Orthogonal Curvilinear Coordinates General Formulas:

| coordinate setting | curl formula (physical components F_i, scale factors h_i) |
|---|---|
| General orthogonal (q_1,q_2,q_3), e_i unit vectors | (nabla x F)_1 = (1/(h_2*h_3))*(d(h_3*F_3)/dq_2 - d(h_2*F_2)/dq_3), and cyclic permutations for components 2 and 3 |
| General orthogonal, component 2 | (nabla x F)_2 = (1/(h_3*h_1))*(d(h_1*F_1)/dq_3 - d(h_3*F_3)/dq_1) |
| General orthogonal, component 3 | (nabla x F)_3 = (1/(h_1*h_2))*(d(h_2*F_2)/dq_1 - d(h_1*F_1)/dq_2) |
| Scale factor definition | h_i = abs(dr/dq_i) = sqrt((dx/dq_i)**2 + (dy/dq_i)**2 + (dz/dq_i)**2) |
| Right-handed orthogonal condition | e_1 x e_2 = e_3 and (dr/dq_i) . (dr/dq_j) = 0 for i != j |
| Curl of gradient in curvilinear coordinates | (nabla x nabla phi)_1 = (1/(h_2*h_3))*(d/dq_2(h_3*(1/h_3)*d phi/dq_3) - d/dq_3(h_2*(1/h_2)*d phi/dq_2)) = 0 (equality of mixed partials) |
| Curl of coordinate-direction field F = (1/h_1) e_1 | (nabla x e_1/h_1) = 0 (gradient of q_1) |
| Curl of F = h_1 e_1 (= dr/dq_1) | (2/h_3)*(d h_1/dq_3) e_2 - (2/h_2)*(d h_1/dq_2) e_3 |
| Curl of a basis vector e_1 | nabla x e_1 = (1/h_3)*(1/h_1)*d h_1/dq_3 e_2 - (1/h_1)*(1/h_2)*d h_1/dq_2 e_3 |
| Lame coefficients relation | h_i**2 = g_(ii) in orthogonal coordinates (g_(ij) = 0 for i != j), sqrt(g) = h_1*h_2*h_3 |
| Volume element | dV = h_1*h_2*h_3 dq_1 dq_2 dq_3 |
| Covariant components relation | F_i(covariant) = h_i * F_i(physical) (orthogonal coordinates) |
| Contravariant relation | F**i = F_i(physical)/h_i (orthogonal coordinates) |

Standard Coordinate Systems Curl Table:

| coordinate system and scale factors | curl formulas |
|---|---|
| Cartesian (x,y,z), h = (1,1,1) | (curl F)_x = d_y F_z - d_z F_y, (curl F)_y = d_z F_x - d_x F_z, (curl F)_z = d_x F_y - d_y F_x |
| 2D Cartesian scalar curl | curl_2D F = d_x F_y - d_y F_x (z-component of 3D curl for a z-independent planar field) |
| 2D Polar (r,theta), h = (1, r), x = r cos theta, y = r sin theta | curl_2D F = (1/r)*(d(r*F_theta)/dr - dF_r/dtheta) = dF_theta/dr + F_theta/r - (1/r)*dF_r/dtheta |
| 2D Polar swirl F = f(r) e_theta | curl_2D = f'(r) + f(r)/r = (1/r)*d(r f)/dr |
| 2D Polar radial F = g(r) e_r | curl_2D = 0 |
| 2D scalar curl of rotation by 90 degrees | for F = (-d_y psi, d_x psi) the 2D curl is Laplacian of psi: curl_2D F = Delta psi |
| Cylindrical (rho,phi,z), h = (1, rho, 1), x = rho cos phi, y = rho sin phi | (curl F)_rho = (1/rho) dF_z/dphi - dF_phi/dz, (curl F)_phi = dF_rho/dz - dF_z/drho, (curl F)_z = (1/rho)(d(rho F_phi)/drho - dF_rho/dphi) |
| Spherical (r,theta,phi), h = (1, r, r sin theta), theta polar angle | (curl F)_r = (1/(r sin theta))(d(sin theta F_phi)/dtheta - dF_theta/dphi), (curl F)_theta = (1/r)((1/sin theta) dF_r/dphi - d(r F_phi)/dr), (curl F)_phi = (1/r)(d(r F_theta)/dr - dF_r/dtheta) |
| Parabolic cylindrical (sigma,tau,z), x = (sigma**2 - tau**2)/2, y = sigma*tau, h_sigma = h_tau = sqrt(sigma**2 + tau**2) = h, h_z = 1 | (curl F)_sigma = (1/h) dF_z/dtau - dF_tau/dz, (curl F)_tau = dF_sigma/dz - (1/h) dF_z/dsigma, (curl F)_z = (1/h**2)(d(h F_tau)/dsigma - d(h F_sigma)/dtau) |
| Elliptic cylindrical (mu,nu,z), x = a cosh mu cos nu, y = a sinh mu sin nu, h_mu = h_nu = a*sqrt(sinh(mu)**2 + sin(nu)**2) = h, h_z = 1 | (curl F)_mu = (1/h) dF_z/dnu - dF_nu/dz, (curl F)_nu = dF_mu/dz - (1/h) dF_z/dmu, (curl F)_z = (1/h**2)(d(h F_nu)/dmu - d(h F_mu)/dnu) |
| Prolate spheroidal (xi,eta,phi), x = a sinh xi sin eta cos phi, y = a sinh xi sin eta sin phi, z = a cosh xi cos eta, h_xi = h_eta = a*sqrt(sinh(xi)**2 + sin(eta)**2) = h, h_phi = a sinh xi sin eta | (curl F)_xi = (1/(h h_phi))(d(h_phi F_phi)/deta - d(h F_eta)/dphi), (curl F)_eta = (1/(h h_phi))(d(h F_xi)/dphi - d(h_phi F_phi)/dxi), (curl F)_phi = (1/h**2)(d(h F_eta)/dxi - d(h F_xi)/deta) |
| Oblate spheroidal (xi,eta,phi), x = a cosh xi cos eta cos phi, y = a cosh xi cos eta sin phi, z = a sinh xi sin eta, h_xi = h_eta = a*sqrt(sinh(xi)**2 + sin(eta)**2) = h, h_phi = a cosh xi cos eta | (left-handed ordering (sigma,tau,phi): multiply every component below by -1, or reorder as (tau,sigma,phi)) same as prolate with h_phi = a cosh xi cos eta: (curl F)_xi = (1/(h h_phi))(d(h_phi F_phi)/deta - d(h F_eta)/dphi), (curl F)_phi = (1/h**2)(d(h F_eta)/dxi - d(h F_xi)/deta) |
| Toroidal (sigma,tau,phi), x = a sinh tau cos phi/(cosh tau - cos sigma), y = a sinh tau sin phi/(cosh tau - cos sigma), z = a sin sigma/(cosh tau - cos sigma), h_sigma = h_tau = a/(cosh tau - cos sigma) = h, h_phi = a sinh tau/(cosh tau - cos sigma) | (left-handed ordering (sigma,tau,phi): multiply every component below by -1, or reorder as (tau,sigma,phi)) (curl F)_sigma = (1/(h h_phi))(d(h_phi F_phi)/dtau - d(h F_tau)/dphi), (curl F)_tau = (1/(h h_phi))(d(h F_sigma)/dphi - d(h_phi F_phi)/dsigma), (curl F)_phi = (1/h**2)(d(h F_tau)/dsigma - d(h F_sigma)/dtau) |
| Bipolar cylindrical (sigma,tau,z), x = a sinh tau/(cosh tau - cos sigma), y = a sin sigma/(cosh tau - cos sigma), h_sigma = h_tau = a/(cosh tau - cos sigma) = h, h_z = 1 | (curl F)_sigma = (1/h) dF_z/dtau - dF_tau/dz, (curl F)_tau = dF_sigma/dz - (1/h) dF_z/dsigma, (curl F)_z = (1/h**2)(d(h F_tau)/dsigma - d(h F_sigma)/dtau) |
| Bispherical (sigma,tau,phi), x = a sin sigma cos phi/(cosh tau - cos sigma), y = a sin sigma sin phi/(cosh tau - cos sigma), z = a sinh tau/(cosh tau - cos sigma), h_sigma = h_tau = a/(cosh tau - cos sigma) = h, h_phi = a sin sigma/(cosh tau - cos sigma) | (curl F)_sigma = (1/(h h_phi))(d(h_phi F_phi)/dtau - d(h F_tau)/dphi), (curl F)_tau = (1/(h h_phi))(d(h F_sigma)/dphi - d(h_phi F_phi)/dsigma), (curl F)_phi = (1/h**2)(d(h F_tau)/dsigma - d(h F_sigma)/dtau) |
| Paraboloidal (rotational, sigma,tau,phi), x = sigma tau cos phi, y = sigma tau sin phi, z = (tau**2 - sigma**2)/2, h_sigma = h_tau = sqrt(sigma**2 + tau**2) = h, h_phi = sigma*tau | (left-handed ordering (sigma,tau,phi): multiply every component below by -1, or reorder as (tau,sigma,phi)) (curl F)_sigma = (1/(h h_phi))(d(h_phi F_phi)/dtau - d(h F_tau)/dphi), (curl F)_tau = (1/(h h_phi))(d(h F_sigma)/dphi - d(h_phi F_phi)/dsigma), (curl F)_phi = (1/h**2)(d(h F_tau)/dsigma - d(h F_sigma)/dtau) |
| Log-polar / conformal planar (u,v) with z = x + i y = f(u + i v) analytic, h_u = h_v = abs(f'(w)) = h | curl_2D F = (1/h**2)(d(h F_v)/du - d(h F_u)/dv) |
| Axisymmetric swirl-free field F = (F_rho(rho,z), 0, F_z(rho,z)) | curl F = (dF_rho/dz - dF_z/drho) e_phi (only azimuthal component) |
| Axisymmetric toroidal field F = F_phi(rho,z) e_phi | curl F = -(dF_phi/dz) e_rho + (1/rho) d(rho F_phi)/drho e_z |
| Spherical axisymmetric poloidal F = (F_r, F_theta, 0) of (r,theta) | curl F = (1/r)(d(r F_theta)/dr - dF_r/dtheta) e_phi |
| Spherical field F = g(r) e_theta | curl F = (1/r)*d(r g)/dr e_phi |
| Spherical radial-only F = f(r) e_r | curl F = 0 |
| Cylindrical field F = f(rho) e_z | curl F = -f'(rho) e_phi |
| Cylindrical field F = f(z) e_rho | curl F = f'(z) e_phi |

General Curvilinear, Covariant and Riemannian Curl:

| setting | formula |
|---|---|
| Non-orthogonal basis e_i = dr/dq**i, covariant components F_i = F . e_i | (curl F)**i = (1/sqrt(g)) * [ijk] * d_j F_k with [ijk] the permutation symbol and sqrt(g) = e_1 . (e_2 x e_3) (right-handed) |
| Covariant curl with Levi-Civita tensor | (curl F)**i = eps**(ijk) * nabla_j F_k with eps**(ijk) = [ijk]/sqrt(g) |
| Christoffel cancellation | eps**(ijk) * nabla_j F_k = eps**(ijk) * (d_j F_k - Gamma**l_(jk) F_l) = eps**(ijk) * d_j F_k since Gamma**l_(jk) is symmetric in (j,k) (torsion-free connection) |
| Covariant curl of covariant vector as 2-form | (d F)_(ij) = nabla_i F_j - nabla_j F_i = d_i F_j - d_j F_i (Christoffel terms cancel) |
| Levi-Civita tensor with lowered indices | eps_(ijk) = sqrt(g) * [ijk] |
| Curl with mixed index position | (curl F)_i = g_(il) * (1/sqrt(g)) * [ljk] * d_j F_k |
| Christoffel symbols of the second kind | Gamma**l_(jk) = (1/2) g**(lm) (d_j g_(mk) + d_k g_(mj) - d_m g_(jk)) |
| Curl on a Riemannian 3-manifold | curl F = (star d F^flat)^sharp, F^flat_i = g_(ij) F**j |
| Curl on a 2-surface (scalar curl) | curl_S F = (1/sqrt(g)) * (d_1 F_2 - d_2 F_1) for covariant components F_i on a surface with metric g_(ij) |
| Curl on sphere of radius R in (theta,phi), covariant components | curl_S F = (1/(R**2 sin theta)) * (d_theta F_phi_cov - d_phi F_theta_cov) (sqrt(g) = R**2 sin theta) |
| Metric of cylindrical coordinates | g = diag(1, rho**2, 1), sqrt(g) = rho |
| Metric of spherical coordinates | g = diag(1, r**2, r**2 sin(theta)**2), sqrt(g) = r**2 sin theta |

==================== CURL IDENTITIES, POTENTIALS AND DECOMPOSITIONS ====================

Product Rules and First-Order Identities:

| identity | statement (smooth fields, Cartesian 3D) |
|---|---|
| Curl of gradient | nabla x (nabla phi) = 0 (phi in C**2) |
| Curl of scalar times vector | nabla x (phi F) = phi (nabla x F) + (nabla phi) x F |
| Curl of scalar times constant vector | nabla x (phi a) = (nabla phi) x a (a constant) |
| Curl of phi grad psi | nabla x (phi nabla psi) = (nabla phi) x (nabla psi) |
| Antisymmetric Clebsch form | nabla x (phi nabla psi - psi nabla phi) = 2 (nabla phi) x (nabla psi) |
| Divergence of grad cross grad | nabla . ((nabla phi) x (nabla psi)) = 0 |
| Curl of cross product | nabla x (F x G) = F (nabla . G) - G (nabla . F) + (G . nabla) F - (F . nabla) G |
| Curl of constant cross F | nabla x (a x F) = a (nabla . F) - (a . nabla) F (a constant) |
| Curl of F cross constant | nabla x (F x a) = (a . nabla) F - a (nabla . F) (a constant) |
| Curl of a cross grad phi | nabla x (a x nabla phi) = a Delta phi - nabla (a . nabla phi) (a constant) |
| Gradient of dot product | nabla (F . G) = (F . nabla) G + (G . nabla) F + F x (nabla x G) + G x (nabla x F) |
| Gradient of half-square | nabla (abs(F)**2 / 2) = (F . nabla) F + F x (nabla x F) |
| Lamb vector form of convection | (F . nabla) F = nabla (abs(F)**2 / 2) - F x (nabla x F) = nabla (abs(F)**2 / 2) + (nabla x F) x F |
| Curl of convective term | nabla x ((F . nabla) F) = nabla x ((nabla x F) x F) |
| Curl of Lamb vector (omega x v) | nabla x (omega x v) = (v . nabla) omega - (omega . nabla) v + omega (nabla . v) (omega = curl v, nabla . omega = 0) |
| Curl of position-cross | nabla x (r x F) = r (nabla . F) - 2 F - (r . nabla) F |
| Curl of r cross constant | nabla x (r x a) = -2 a (a constant) |
| Curl of constant cross r | nabla x (a x r) = 2 a (a constant) |
| Curl of g(r)(a x r) | nabla x (g(r) (a x r)) = 2 g(r) a + g'(r) r a - (g'(r)/r) (a . r) r (r = abs(r) > 0) |
| Curl of r**n a | nabla x (r**n a) = n r**(n-2) (r x a) (a constant, r > 0) |
| Curl of f(r) r_vec | nabla x (f(r) r_vec) = 0 for C**1 f, r > 0 |
| Curl of grad of function of r | nabla x (f'(r) r_vec / r) = 0 |
| Curl of grad dot a | nabla x (nabla (a . F)) = 0 for C**2 scalar a . F |
| Curl of curl F in Cartesian | nabla x (nabla x F) = nabla (nabla . F) - Delta F (Delta acts componentwise, Cartesian only) |
| Vector Laplacian definition | Delta F = nabla (nabla . F) - nabla x (nabla x F) (valid definition in curvilinear coordinates) |
| Laplacian of curl commutes | Delta (nabla x F) = nabla x (Delta F) (constant-coefficient operators commute) |
| Curl of vector Laplacian | nabla x (Delta F) = -nabla x nabla x nabla x F |
| Triple curl | nabla x nabla x nabla x F = -Delta (nabla x F) (for C**3 F, Cartesian, from curl curl = grad div - Delta and curl grad = 0) |
| Grad-div-curl relation | Delta F = nabla (nabla . F) - nabla x (nabla x F) |
| Div-curl relation | nabla . (nabla x F) = 0 |
| Div of F cross G | nabla . (F x G) = G . (nabla x F) - F . (nabla x G) |
| Curl-free solenoidal field is harmonic | if curl F = 0 and div F = 0 then Delta F = 0 (components are harmonic) |
| Curl-free and div-free implies harmonic potential | curl F = 0 and div F = 0 on simply connected U => F = nabla phi with Delta phi = 0 |
| Curl and curl of F phi expansion | nabla x (phi F) in components: (nabla x (phi F))_i = eps_(ijk) (d_j phi F_k + phi d_j F_k) |
| Dot with curl identity (product) | nabla . (phi (nabla x F)) = (nabla phi) . (nabla x F) |
| Curl of F cross grad phi | nabla x (F x nabla phi) = F Delta phi - (nabla phi)(nabla . F) + ((nabla phi) . nabla) F - (F . nabla)(nabla phi) |
| Curl and a constant vector | (nabla x F) x a = nabla (F . a) - (a . nabla) F (a constant) |
| Directional derivative of F via curl | (a . nabla) F = nabla (F . a) - (nabla x F) x a (constant a) |
| Curl of frozen-in field | for incompressible flow v and omega = curl v: d omega/dt = nabla x (v x omega) + nu Delta omega |
| Curl of convective acceleration | nabla x ((v . nabla) v) = nabla x (omega x v) (omega = curl v, since the gradient term has zero curl) |
| Curl of pressure-gradient force | nabla x ((1/rho) nabla p) = -(1/rho**2) nabla rho x nabla p (baroclinic torque, sign included) |
| Curl of conservative body force | nabla x (nabla Phi) = 0 |
| Curl of Coriolis acceleration | nabla x (2 Omega x v) = 2 ((nabla . v) Omega - (Omega . nabla) v) (Omega constant) |
| Curl of centrifugal acceleration | nabla x (Omega x (Omega x r)) = 0 (it equals -nabla (abs(Omega x r)**2 / 2)) |

Helmholtz, Hodge, Clebsch, Potentials and Gauge:

Helmholtz Decomposition Theorem R3: for F in C**1 decaying faster than 1/r with div F and curl F decaying fast, F = -nabla phi + nabla x A with phi = (1/(4 pi)) integral((nabla' . F(r'))/abs(r - r') dV') and A = (1/(4 pi)) integral((nabla' x F(r'))/abs(r - r') dV')
Helmholtz Decomposition with Boundary Terms: on bounded V, F = -nabla phi + nabla x A with phi = (1/4pi)[integral(div F/R dV') - oint(F . n'/R dS')] and A = (1/4pi)[integral(curl F/R dV') - oint(n' x F/R dS')], R = abs(r - r')
Uniqueness of Helmholtz Decomposition: F is determined on R**3 by its divergence, its curl and decay at infinity (difference is harmonic and bounded, hence zero by Liouville)
Hodge Decomposition on Bounded Domain: L**2(U; R**3) = nabla H**1 (+) curl H(curl) (+) harmonic fields, with harmonic fields of dimension b_1 (F.n = 0 type) or b_2 (n x F = 0 type)
Dimension of Harmonic Fields: for bounded connected U in R**3 with Lipschitz boundary, dim{F: curl F = 0, div F = 0, F . n = 0} = b_1(U) (genus) and dim{F: curl F = 0, div F = 0, n x F = 0} = b_2(U) = (number of boundary components) - 1
Hodge Decomposition (Compact Manifold): Omega**k = d Omega**(k-1) (+) delta Omega**(k+1) (+) H**k, dim H**k = b_k (orthogonal in L**2; omega = d alpha + delta beta + h)
Poincare Lemma for Curl-Free Fields: on star-shaped U about 0, curl F = 0 => F = nabla phi with phi(x) = integral(t=0..1) F(t x) . x dt
Poincare Lemma for Solenoidal Fields: on star-shaped U about 0, div F = 0 => F = curl A with A(x) = integral(t=0..1) t * (F(t x) x x) dt
Vector Potential of Uniform Field: A = (1/2) B_0 x r gives curl A = B_0; also A = (-B_0 y, 0, 0) and A = (0, B_0 x, 0) both give curl A = (0, 0, B_0) (Landau gauges)
Gauge Freedom of Vector Potential: curl (A + nabla chi) = curl A for every C**2 scalar chi (A is defined up to a gradient)
Coulomb Gauge Condition: nabla . A = 0, always attainable by chi solving Delta chi = -nabla . A; then curl curl A = -Delta A and Delta A = -mu_0 J (magnetostatics)
Lorenz Gauge Condition: nabla . A + (1/c**2) dV/dt = 0 giving box A = -mu_0 J and box V = -rho/eps_0 with box = Delta - (1/c**2) d**2/dt**2
Temporal Gauge: V = 0, E = -dA/dt, B = curl A (residual gauge chi(x) independent of time)
Gauge Transformation (Full): A -> A + nabla chi, V -> V - d chi/dt leaves E = -nabla V - dA/dt and B = curl A unchanged
Axial (Poincare) Gauge: r . A = 0 with A(x) = -integral(t=0..1) t (x x B(t x)) dt (B = curl A)
Clebsch Representation of Field: F = nabla phi + alpha nabla beta (generic 3D field, phi, alpha, beta scalar potentials), curl F = nabla alpha x nabla beta
Euler Potentials of Solenoidal Field: B = nabla alpha x nabla beta has div B = 0 and B . nabla alpha = B . nabla beta = 0 (field lines are intersections of level sets of alpha, beta)
Clebsch Pfaffian Integrability: F = f nabla g locally (f, g scalars) if and only if F . (nabla x F) = 0 (Frobenius, F != 0)
Helicity and Clebsch Potentials: for B = nabla alpha x nabla beta, A = alpha nabla beta gives curl A = B and helicity integral(A . B dV) = 0 in the domain of validity (Euler potentials cannot represent nonzero helicity globally)
Magnetic Helicity: H_m = integral(A . B dV), gauge invariant if B . n = 0 on boundary; d H_m/dt = 0 in ideal MHD
Fluid Helicity: H = integral(v . omega dV) (omega = curl v), conserved by Euler flow when n . omega = 0 on boundary
Helicity Topological Meaning: H = sum over pairs of linked vortex lines Lk_(ij) Gamma_i Gamma_j (Moffatt, thin tubes) in the absence of twist and writhe corrections
Linear Force-Free Field: nabla x B = alpha B with constant alpha implies nabla . B = 0 and Delta B = -alpha**2 B
Nonlinear Force-Free Field: nabla x B = alpha(x) B with B . nabla alpha = 0 (current parallel to field, J x B = 0)
Beltrami Field Eigen Equation: nabla x F = lambda F implies Delta F = -lambda**2 F, nabla . F = 0 (lambda != 0)
Beltrami Field Cross Product Vanishing: F x (nabla x F) = 0 for Beltrami fields, so (F . nabla) F = nabla (abs(F)**2 / 2)
Trkalian Field: nabla x F = lambda F with constant lambda (Trkal); steady Euler solutions with Lamb vector zero
Chandrasekhar-Kendall Functions: with Delta psi + lambda**2 psi = 0, T = nabla x (psi e_z) and S = (1/lambda) nabla x T satisfy nabla x T = lambda S and nabla x S = lambda T, so T + S and T - S are curl eigenfields with eigenvalues +lambda and -lambda
Eigenfields of Curl on Torus: on R**3/(2 pi Z)**3 the curl has eigenvalues +- abs(k) for each wave vector k != 0 with helical modes h_(+-)(k) e**(i k . x), curl h_(+-) = +- abs(k) h_(+-)
Helical Decomposition: any solenoidal periodic field equals sum_k [a_+(k) h_+(k) + a_-(k) h_-(k)] e**(i k . x) with curl h_(+-)(k) = +- abs(k) h_(+-)(k)
Fourier Space Curl: (curl F)^(k) = i k x F^(k) and (curl curl F)^(k) = abs(k)**2 P_sol(k) F^(k) with P_sol = I - k k**T / abs(k)**2
Leray Projection onto Solenoidal Fields: P = I - nabla Delta**(-1) nabla . with symbol I - k k**T/abs(k)**2; curl P = curl, div P = 0
Curl of Solenoidal Field Representation: for div F = 0 on R**3, F = curl (-Delta)**(-1) curl F (F is recovered from its vorticity)
Stream Function Vector Potential: 3D incompressible velocity v = curl psi with div psi = 0 gives omega = -Delta psi
2D Stream Function: v = (d psi/dy, -d psi/dx) gives div v = 0 and omega = d v/dx - d u/dy = -Delta psi
Alternate 2D Sign Convention: v = (-d psi/dy, d psi/dx) gives omega = Delta psi
Axisymmetric Stokes Stream Function: v_rho = -(1/rho) d psi/dz, v_z = (1/rho) d psi/drho, omega_phi = -(1/rho) E**2 psi with E**2 = d**2/drho**2 - (1/rho) d/drho + d**2/dz**2
Scalar Potential for Poloidal-Toroidal: solenoidal F = nabla x (T r_vec) + nabla x nabla x (P r_vec) (Chandrasekhar, T toroidal, P poloidal scalars)
Toroidal Poloidal Fields in Spherical Harmonics: toroidal part has zero radial component: r_hat . (nabla x (T r_vec)) = 0
Curl-Free Vector Potential Gauge: nabla x A = 0 implies A = nabla chi on simply connected domains (pure gauge)
Aharonov-Bohm Phase: phase = (q/hbar) oint A . dl = q Phi_B / hbar (gauge invariant even where B = 0, multiply connected region)
Dirac Monopole Vector Potential: A = g (1 - cos theta)/(r sin theta) e_phi gives curl A = g r_hat / r**2 away from the Dirac string theta = pi
Wire Vector Potential: infinite straight wire along z with current I has A = -(mu_0 I/(2 pi)) ln(rho) e_z + const with curl A = (mu_0 I/(2 pi rho)) e_phi
Solenoid Vector Potential: infinite solenoid radius R, interior field B_0 e_z: A_phi = B_0 rho/2 (rho < R) and B_0 R**2/(2 rho) (rho > R)
Ideal Solenoid Flux: Phi = B_0 pi R**2 = oint A . dl for any loop encircling the solenoid

==================== DIFFERENTIAL FORMS, THEOREMS, VORTEX DYNAMICS AND ELECTROMAGNETISM ====================

Differential Forms and Exterior Calculus:

Musical Isomorphism Flat: F^flat = F_x dx + F_y dy + F_z dz (1-form of a vector field in Euclidean R**3)
Exterior Derivative of 0-Form: d phi = (d phi/dx) dx + (d phi/dy) dy + (d phi/dz) dz = (nabla phi)^flat
Curl as Hodge Star of d: (nabla x F)^flat = * d (F^flat) in oriented Euclidean R**3
Curl-Grad Exactness: d**2 = 0 gives * d d phi = 0, i.e. nabla x nabla phi = 0
Div-Curl Exactness: d (d F^flat) = 0 gives nabla . (nabla x F) = 0 (via 2-form dF^flat = i_(curl F) vol)
Divergence as Hodge of d: (nabla . F) vol = d (i_F vol) (i_F interior product, 2-form i_F vol = F_x dy^dz + F_y dz^dx + F_z dx^dy)
Vector Calculus de Rham Complex: 0 -> Omega**0 --d--> Omega**1 --d--> Omega**2 --d--> Omega**3 -> 0 corresponds to scalars --grad--> vectors --curl--> vectors --div--> scalars
Closed Form Equals Curl-Free: d alpha = 0 for alpha = F^flat iff nabla x F = 0
Exact Form Equals Gradient: alpha = d phi iff F = nabla phi
Poincare Lemma for Forms: on a contractible (or star-shaped) open set every closed k-form (k >= 1) is exact
De Rham Cohomology H1: H**1_dR(U) = {curl-free fields}/{gradient fields}, finite dimensional with dimension b_1(U) for compact-boundary domains
Cohomology Class of Vortex: on R**3 minus the z-axis, alpha = (x dy - y dx)/(x**2 + y**2) = d(theta) is closed but not exact (period 2 pi), H**1 = R
Periods of Closed 1-Form: if curl F = 0 then oint_gamma F . dr depends only on the homology class of gamma
Hodge Star in R3 on 1-Forms: *dx = dy^dz, *dy = dz^dx, *dz = dx^dy
Curl as Codifferential on 2-Forms: for a 2-form beta with * beta = G^flat in R**3, delta beta = * d * beta (sign + for n = 3, k = 2) and (delta beta)^sharp = curl G
Vorticity 2-Form: omega = d(v^flat) = i_(curl v) vol, with vortex lines as the kernel of omega
Euler Equation in Forms: d(v^flat)/dt + i_v d(v^flat) = -d(p + abs(v)**2/2) (incompressible Euler, unit density, conservative forces)
Kelvin Theorem in Forms: d/dt oint over a material loop of v^flat = 0 for Euler flow (circulation of the 1-form v^flat transported by the flow)
Lie Derivative of Vorticity 2-Form: (d/dt + L_v) d(v^flat) = 0 for incompressible Euler flow with potential forces (vorticity frozen in)
Cartan Magic Formula: L_X = d i_X + i_X d, so L_X (d alpha) = d (L_X alpha)
Exterior Derivative of 2-Form in R3: d(G_x dy^dz + G_y dz^dx + G_z dx^dy) = (nabla . G) dx^dy^dz
Maxwell in Forms: F = dA (2-form on spacetime), dF = 0 contains curl E = -dB/dt and div B = 0; d * F = * J contains the other two equations
Spacetime Potential Form: A = -V dt + A_x dx + A_y dy + A_z dz gives F = dA with B = curl A and E = -nabla V - dA/dt
Exterior Derivative in R4 (curl of 1-form): (dA)_(mu nu) = d_mu A_nu - d_nu A_mu has 6 independent components (3 electric, 3 magnetic)
Exterior Derivative in R2: d(F_1 dx + F_2 dy) = (d_x F_2 - d_y F_1) dx^dy (scalar curl is the coefficient)
Exterior Derivative in Rn: for 1-form alpha = F_i dx**i, (d alpha)_(ij) = d_i F_j - d_j F_i has n(n-1)/2 independent components
Curl in Dimension Count: the curl of a 1-form in R**n is a 2-form; it is a vector field only for n = 3 (and via 7D cross product n = 7 for a different operation)
Closedness Conditions Count: curl F = 0 in R**n means n(n-1)/2 equations d_i F_j = d_j F_i
Integrability Condition: F = nabla phi exists locally iff d_i F_j = d_j F_i for all i, j (Clairaut condition)
Stokes-Cartan Theorem: integral over M of d omega = integral over dM of omega for compact oriented M with boundary (contains Green, Stokes, divergence, FTC)
Hodge Decomposition 1-Forms R3: alpha = d f + delta beta + h with h harmonic (curl h = 0 = div h)

Stokes, Green and Related Theorems:

Kelvin-Stokes Theorem Statement: for compact oriented piecewise smooth surface S in R**3 with piecewise C**1 boundary curve oriented by the right-hand rule relative to n, and F in C**1 on a neighbourhood of S, iint_S (nabla x F) . n dS = oint_(dS) F . dr
Orientation Rule for Stokes: if the thumb of the right hand points along n then the fingers curl along the positive direction of dS; reversing n reverses the boundary direction and the sign of both sides
Stokes Surface Independence: for two surfaces S_1, S_2 with the same oriented boundary curve, iint_(S_1) curl F . n dS = iint_(S_2) curl F . n dS (curl F is solenoidal)
Flux of Curl through Closed Surface: oint_(closed S) (nabla x F) . n dS = 0 for C**1 F (boundary of a closed surface is empty)
Stokes for Surfaces with Corners: holds for piecewise smooth boundary; interior edges between patches cancel with opposite orientations
Stokes for Parametrised Surface: iint_D (nabla x F)(r(u,v)) . (r_u x r_v) du dv = oint_(dD) F(r(u,v)) . dr with positive orientation of dD
Green's Theorem in the Plane: oint_(dD) (P dx + Q dy) = iint_D (dQ/dx - dP/dy) dA, dD counterclockwise, D bounded by piecewise C**1 curves, P and Q C**1
Green's Theorem Area Formulas: Area(D) = (1/2) oint (x dy - y dx) = oint x dy = -oint y dx
Green Theorem Multiply Connected Domain: for D with holes, outer boundary counterclockwise and inner boundaries clockwise: oint_(dD) F . dr = iint_D curl_2D F dA
Green's Theorem Vector Form (Tangent): oint_(dD) F . T ds = iint_D (nabla x F) . e_z dA
Green's Theorem Normal Form: oint_(dD) F . n ds = iint_D (nabla . F) dA (planar divergence theorem, n outward)
Circulation Theorem for Conservative Field: if F = nabla phi then oint_C F . dr = 0 for every closed piecewise C**1 curve C
Path Independence: oint_C F . dr = 0 for all closed C in connected open U iff F = nabla phi on U (F continuous)
Line Integral of Gradient: integral_C nabla phi . dr = phi(end) - phi(start)
Potential Reconstruction: phi(x) = integral_(path from x0 to x) F . dr for a curl-free F on a simply connected domain
Curl-Free Test on Simply Connected Domain: F in C**1(U), U simply connected, curl F = 0 => F is conservative
Winding Number Circulation: for F = (-y, x)/(x**2 + y**2), oint_C F . dr = 2 pi * (winding number of C around origin)
Stokes with Line Singularity: if F is singular on a curve (for example a vortex line) then curl F contains a delta-function term supported on the curve and Stokes holds with curl F in the distributional sense
Dirac String Flux: for the Dirac potential A = g(1 - cos theta)/(r sin theta) e_phi the flux of curl A through a sphere (away from the string) equals 4 pi g, and the string carries the compensating flux -4 pi g so that div(curl A) = 0 distributionally
Kelvin Circulation Theorem Statement: Gamma(C(t)) = oint_(C(t)) v . dr is constant in time for a material loop C(t) in inviscid flow with density a function of pressure only and conservative body forces
Kelvin Circulation with Rotation: in a frame rotating with Omega, the absolute circulation oint (v_rel + Omega x r) . dr is conserved; relative circulation changes by 2 Omega . d(area vector)
Bjerknes Circulation Theorem: d Gamma/dt = -oint (1/rho) dp = iint (1/rho**2) (nabla rho x nabla p) . n dS for baroclinic inviscid flow
Viscous Circulation Change: d Gamma/dt = nu oint (Delta v) . dr = -nu oint (nabla x omega) . dr (incompressible)
Helmholtz First Theorem: for inviscid barotropic flow fluid particles lying on a vortex line at one time remain on a vortex line (vortex lines are material lines)
Helmholtz Second Theorem: the strength (circulation) of a vortex tube is constant along its length, a consequence of nabla . omega = 0
Helmholtz Third Theorem: vortex tubes cannot start or end in the fluid; they form closed loops, extend to infinity or end on a boundary
Helmholtz Fourth Theorem: the circulation of a vortex tube is constant in time for a barotropic inviscid flow with conservative forces
Vorticity Equation Incompressible: D omega/Dt = (omega . nabla) v + nu Delta omega
Vorticity Equation Compressible Baroclinic: D omega/Dt = (omega . nabla) v - omega (nabla . v) + (1/rho**2) nabla rho x nabla p + nu-terms
Vorticity per Density Equation: D (omega/rho)/Dt = ((omega/rho) . nabla) v + (1/rho**3) nabla rho x nabla p (inviscid, conservative forces)
Cauchy Vorticity Formula: omega(x(a,t),t) = (omega_0(a) . nabla_a) x(a,t) for inviscid incompressible flow with Lagrangian map x(a,t), a = initial position
Vortex Stretching Term: (omega . nabla) v = S omega for the strain-rate tensor S (omega . nabla v = omega . S since the rotation part gives omega x omega/2 = 0)
Enstrophy Balance Incompressible Periodic: d/dt (1/2) integral(abs(omega)**2 dV) = integral(omega . S omega dV) - nu integral(abs(nabla omega)**2 dV)
2D Enstrophy Conservation: in 2D the vorticity equation D omega/Dt = nu Delta omega has no stretching, so enstrophy decays: dZ/dt = -nu integral(abs(nabla omega)**2 dA)
Ertel Potential Vorticity: q = (1/rho) omega_a . nabla lambda is materially conserved, D q/Dt = 0, for inviscid adiabatic flow with D lambda/Dt = 0 and omega_a absolute vorticity
Shallow Water Potential Vorticity: q = (zeta + f)/h with D q/Dt = 0 (zeta = vertical vorticity, f Coriolis, h depth)
Crocco Theorem: steady inviscid flow v x omega = nabla H - T nabla s with total enthalpy H = h + abs(v)**2/2
Bernoulli from Lamb Form: steady Euler: nabla (p/rho + abs(v)**2/2 + Phi) = v x omega, so Bernoulli function is constant along streamlines and vortex lines
Beltrami Flow Bernoulli: for v x omega = 0 the Bernoulli function p/rho + abs(v)**2/2 + Phi is constant everywhere
Biot-Savart Law for Velocity: v(x) = (1/(4 pi)) integral(omega(x') x (x - x') / abs(x - x')**3 dV') for solenoidal omega decaying at infinity
Biot-Savart for 2D Vorticity: v(x) = (1/(2 pi)) integral(omega(x') (-(y - y'), x - x') / abs(x - x')**2 dA') with omega = d v_y/dx - d v_x/dy (point vortex of circulation Gamma gives Gamma (-y, x)/(2 pi r**2))
Biot-Savart Law Magnetostatics: B(x) = (mu_0/(4 pi)) integral(J(x') x (x - x') / abs(x - x')**3 dV')
Biot-Savart for Thin Wire: B(x) = (mu_0 I/(4 pi)) oint (dl' x (x - x'))/abs(x - x')**3
Velocity of Straight Vortex Filament: v = Gamma/(2 pi rho) e_phi around infinite straight vortex of circulation Gamma
Finite Segment Biot-Savart: field of straight segment seen at perpendicular distance d under angles alpha_1, alpha_2: B = (mu_0 I/(4 pi d)) (sin alpha_2 - sin alpha_1)
Thin Vortex Ring Speed: U approx (Gamma/(4 pi R)) (ln(8 R/a) - 1/4) for a ring of radius R and core radius a with uniform vorticity core
Kelvin Waves on Vortex Filament Local Induction: dr/dt = (Gamma/(4 pi)) ln(L/a) * kappa * b (binormal motion proportional to curvature)
Ampere's Law Integral: oint_C B . dl = mu_0 I_enc (magnetostatics, I_enc through any surface spanning C)
Ampere's Law Differential: nabla x B = mu_0 J (steady currents, nabla . J = 0)
Ampere-Maxwell Law Integral: oint_C B . dl = mu_0 I_enc + mu_0 eps_0 d/dt iint_S E . n dS
Faraday's Law Integral: oint_C E . dl = -d/dt iint_S B . n dS (fixed loop C)
Faraday Law Moving Loop: EMF = oint_C (E + v x B) . dl = -d Phi_B/dt for a loop moving with velocity v
Faraday Differential: nabla x E = -dB/dt
Electrostatic Curl-Free Condition: nabla x E = 0 for static fields, so E = -nabla V and oint E . dl = 0
Maxwell Curl Equations in Vacuum: nabla x E = -dB/dt and nabla x B = mu_0 J + mu_0 eps_0 dE/dt
Maxwell Equations in Linear Media: nabla x E = -dB/dt and nabla x H = J_f + dD/dt with D = eps E, B = mu H
Maxwell with Magnetization Polarization: nabla x B = mu_0 (J_f + nabla x M + dP/dt) + mu_0 eps_0 dE/dt (bound currents J_b = nabla x M, J_p = dP/dt)
Maxwell in Potential Form: with B = nabla x A, E = -nabla V - dA/dt: nabla x nabla x A + (1/c**2) d**2 A/dt**2 + (1/c**2) nabla (dV/dt) = mu_0 J
Maxwell in Lorenz Gauge: Delta A - (1/c**2) d**2 A/dt**2 = -mu_0 J (wave equation, source current J)
Maxwell Time-Harmonic with exp(-i w t): nabla x E = i w B, nabla x H = J - i w D (complex amplitudes)
Maxwell Time-Harmonic with exp(+i w t): nabla x E = -i w B, nabla x H = J + i w D (engineering convention with j = i)
Vector Helmholtz Equation: nabla x nabla x E - k**2 E = i w mu J with k**2 = w**2 mu eps for exp(-i w t) fields
Wave Equation from Maxwell: nabla x nabla x E = -mu_0 eps_0 d**2 E/dt**2 and nabla . E = 0 give Delta E = (1/c**2) d**2 E/dt**2 in vacuum without sources
Plane Wave Curl Relations: for E = E_0 exp(i(k . r - w t)) the Faraday law gives B = (k x E)/w and nabla x B = -i (w/c**2) E in vacuum
Poynting Identity: nabla . (E x H) = H . (nabla x E) - E . (nabla x H) = -H . dB/dt - E . J - E . dD/dt
Lorentz Reciprocity: for time-harmonic fields in reciprocal media with exp(-i w t) and sources J_1, J_2, nabla . (E_1 x H_2 - E_2 x H_1) = E_2 . J_1 - E_1 . J_2
Magnetic Energy and Curl: (1/2) integral(B . H dV) = (1/2) integral(A . J dV) for static fields decaying fast
Lorentz Force Density from Curl B: with curl B = mu_0 J, f = J x B = (1/mu_0)((B . nabla) B - nabla (B**2/2))
Maxwell Stress Form of Lorentz Force: J x B = (1/mu_0) nabla . (B B - (B**2/2) I) for div B = 0, curl B = mu_0 J
Ideal MHD Induction Equation: dB/dt = nabla x (v x B) - nabla x (eta nabla x B) with magnetic diffusivity eta
Frozen-in Flux (Alfven): for eta = 0 magnetic flux through any material surface is constant, d/dt iint B . n dS = 0
Curl in MHD Momentum: rho Dv/Dt = -nabla p + (1/mu_0) (nabla x B) x B
Alfven Waves: perturbations satisfy d**2 b/dt**2 = v_A**2 (B_0/abs(B_0) . nabla)**2 b with v_A = abs(B_0)/sqrt(mu_0 rho)

==================== LARGE TABLE OF CURLS OF STANDARD FIELDS ====================

Curls of Elementary Polynomial and Linear Fields:

| vector field F | curl F |
|---|---|
| F = (0, 0, 0) | (0, 0, 0) |
| F = (x, 0, 0) | (0, 0, 0) |
| F = (y, 0, 0) | (0, 0, -1) |
| F = (0, x, 0) | (0, 0, 1) |
| F = (y, x, 0) | (0, 0, 0) (gradient of x*y) |
| F = (-y, x, 0) | (0, 0, 2) |
| F = (y, -x, 0) | (0, 0, -2) |
| F = (z, 0, 0) | (0, 1, 0) |
| F = (0, 0, x) | (0, -1, 0) |
| F = (0, z, 0) | (-1, 0, 0) |
| F = (0, 0, y) | (1, 0, 0) |
| F = (-z, 0, x) | (0, -2, 0) |
| F = (0, -z, y) | (2, 0, 0) |
| F = (x*y, 0, 0) | (0, 0, -x) |
| F = (0, x*y, 0) | (0, 0, y) |
| F = (y**2, 0, 0) | (0, 0, -2*y) |
| F = (x**2 * y, -x * y**2, 0) | (0, 0, -y**2 - x**2) |
| F = (y*z, x*z, x*y) | (0, 0, 0) (gradient of x*y*z) |
| F = (x**2, y**2, z**2) | (0, 0, 0) |
| F = (y*z, z*x, x*y) + (-y, x, 0) | (0, 0, 2) |
| F = (z**2, x**2, y**2) | (2*y, 2*z, 2*x) |
| F = (y*z**2, 0, 0) | (0, 2*y*z, -z**2) |
| F = (sin y, cos z, sin x) | (sin z, -cos x, -cos y) |
| F = (e**y, e**z, e**x) | (-e**z, -e**x, -e**y) |
| F = (x, y, z) f(x,y,z) with scalar f | (nabla f) x r_vec = (z f_y - y f_z, x f_z - z f_x, y f_x - x f_y) |
| F = A r with A = [0 -c b; c 0 -a; -b a 0] | (2*a, 2*b, 2*c) (here A r = omega x r with omega = (a, b, c)) |
| F = omega x r with omega = (a, b, c) | (2*a, 2*b, 2*c) |
| F = A r for general constant matrix A | (A_32 - A_23, A_13 - A_31, A_21 - A_12) (A_(ij) = coefficient of x_j in F_i) |
| F = A r with A symmetric | (0, 0, 0) (gradient of (1/2) r . A r) |
| F = A r with A skew | 2 * axial(A) (A r = omega x r, curl = 2 omega) |
| Simple shear (gamma*y, 0, 0) | (0, 0, -gamma) |
| Couette flow (U*y/h, 0, 0) | (0, 0, -U/h) |
| Poiseuille flow (G*(h**2 - y**2)/(2*mu), 0, 0) | (0, 0, G*y/mu) |
| Pipe Poiseuille flow (0, 0, w_0*(1 - rho**2/R**2)) | (0, 2*w_0*rho/R**2, 0) in cylindrical (e_phi component) |
| Uniform flow (U, V, W) | (0, 0, 0) |
| Stagnation point flow (a*x, -a*y, 0) | (0, 0, 0) |
| Hyperbolic flow (a*y, a*x, 0) | (0, 0, 0) |
| Spiral flow (a*x - w*y, a*y + w*x, 0) | (0, 0, 2*w) |
| Solid-body rotation in cylindrical (0, Omega*rho, 0) | (0, 0, 2*Omega) |
| Free vortex in cylindrical (0, Gamma/(2*pi*rho), 0) | 0 for rho > 0, Gamma * delta**2(x,y) e_z distributionally |
| F = (y, z, x) | (-1, -1, -1) |
| F = grad of any C**2 scalar | (0, 0, 0) |
| F = (x*z, y*z, -(x**2 + y**2)/2) | (-2*y, 2*x, 0) |


Curls of Central, Vortex, Dipole and Singular Fields:

| field | curl |
|---|---|
| Coulomb / Newtonian field r_vec / r**3 | 0 on R**3 \ {0} (distributionally also 0: it is the gradient of -1/r) |
| Radial power field r**p r_hat | 0 for r > 0 (gradient of r**(p+1)/(p+1), or of ln r if p = -1) |
| Gravitational field of a point mass -G*M*r_vec/r**3 | 0 (r > 0) |
| 2D point vortex (-y, x, 0)/(x**2 + y**2) | 0 for (x,y) != 0, 2*pi*delta(x)*delta(y) e_z distributionally |
| 2D point vortex of circulation Gamma | Gamma*delta(x - x0)*delta(y - y0) e_z |
| Vortex filament along z axis: (Gamma/(2*pi*rho)) e_phi | Gamma * delta**2(rho) e_z |
| Vortex sheet (u(y) = +U for y>0, -U for y<0) in x direction | (0, 0, -2*U*delta(y)) |
| Rankine vortex (omega*rho for rho<=R, omega*R**2/rho for rho>R), e_phi | 2*omega e_z for rho<R, 0 for rho>R (continuous velocity, vorticity jump) |
| Lamb-Oseen vortex (Gamma/(2*pi*rho))(1 - e**(-rho**2/(4*nu*t))) e_phi | (Gamma/(4*pi*nu*t)) e**(-rho**2/(4*nu*t)) e_z |
| Burgers vortex azimuthal (Gamma/(2*pi*rho))(1 - e**(-a*rho**2/(4*nu))) e_phi | (Gamma*a/(4*pi*nu)) e**(-a*rho**2/(4*nu)) e_z (with axial stretching w = a*z, radial u_rho = -a*rho/2) |
| Gaussian vortex v_phi = (Gamma/(2 pi rho))(1 - e**(-rho**2/s**2)) | (Gamma/(pi s**2)) e**(-rho**2/s**2) e_z |
| Kaufmann (Scully) vortex v_phi = (Gamma/(2 pi)) rho/(rho**2 + r_c**2) | (Gamma/pi) r_c**2/(rho**2 + r_c**2)**2 e_z |
| Taylor vortex v_phi = (Gamma rho/(8 pi nu t**2)) e**(-rho**2/(4 nu t)) | omega_z = (Gamma/(8 pi nu t**2)) (2 - rho**2/(2 nu t)) e**(-rho**2/(4 nu t)) |
| Hill's spherical vortex interior (stream function psi = (3/4) U rho**2 (1 - (rho**2 + z**2)/a**2)) | omega_phi = 15*U*rho/(2*a**2) e_phi, 0 outside (r > a) |
| Taylor-Green vortex in 2D (sin x cos y, -cos x sin y, 0) | (0, 0, 2 sin x sin y) |
| Taylor-Green with decay e**(-2 nu t) | omega_z = 2 e**(-2 nu t) sin x sin y (exact Navier-Stokes solution) |
| 3D Taylor-Green initial field (sin x cos y cos z, -cos x sin y cos z, 0) | (-cos x sin y sin z, -sin x cos y sin z, 2 sin x sin y cos z) |
| ABC flow (A sin z + C cos y, B sin x + A cos z, C sin y + B cos x) | the same field: curl F = F |
| Kolmogorov flow (sin(k*y), 0, 0) | (0, 0, -k*cos(k*y)) |
| Kolmogorov flow forced (U cos(n y), 0, 0) | (0, 0, n*U*sin(n*y)) |
| Cellular flow u = (sin x cos y, -cos x sin y) | vorticity d_x u_y - d_y u_x = 2 sin x sin y (stream function psi = sin x sin y with u = (d_y psi, -d_x psi), omega = -Delta psi) |
| Stuart cat's-eye vortices (sinh y, k sin x)/(cosh y + k cos x), 0<k<1 | omega_z = (k**2 - 1)/(cosh y + k cos x)**2 (exact Euler solution, psi = ln(cosh y + k cos x)) |
| Ekman spiral u = U(1 - e**(-z/D) cos(z/D)), v = U e**(-z/D) sin(z/D), w = 0 | (U/D) e**(-z/D) (sin(z/D) - cos(z/D), sin(z/D) + cos(z/D), 0) |
| Shear layer tanh profile (U tanh(y/delta), 0, 0) | (0, 0, -(U/delta) sech(y/delta)**2) |
| Blasius-type boundary layer (u(y), 0, 0) | (0, 0, -u'(y)) |
| Jet profile (U sech(y/b)**2, 0, 0) | (0, 0, (2*U/b) sech(y/b)**2 tanh(y/b)) |
| Bickley jet and Gaussian jet (e**(-y**2), 0, 0) | (0, 0, 2*y*e**(-y**2)) |
| Planar flow F = (u(x,y), v(x,y), 0) | (0, 0, v_x - u_y) (curl is always along z) |
| Planar F = (-psi_y, psi_x, 0) | (0, 0, Delta psi) |
| Axisymmetric swirl F = (0, f(rho,z), 0) | (-d f/dz, 0, (1/rho) d(rho f)/drho) |
| Taylor-Couette flow v_phi = A rho + B/rho | 2*A e_z (the B/rho part is irrotational) |
| Taylor-Couette A,B from cylinders (Omega_1, Omega_2, R_1, R_2) | A = (Omega_2 R_2**2 - Omega_1 R_1**2)/(R_2**2 - R_1**2), B = R_1**2 R_2**2 (Omega_1 - Omega_2)/(R_2**2 - R_1**2), vorticity 2A |
| Wave-number-k shear wave (0, sin(k x), 0) | (0, 0, k cos(k x)) |
| Gradient field of Gaussian grad e**(-r**2) | 0 |
| Linear Beltrami field (sin(k z), cos(k z), 0) | (k sin(k z), k cos(k z), 0) = k F (curl F = k F, circularly polarised) |
| Circularly polarised Trkalian (cos(k z), -sin(k z), 0) | (k cos(k z), -k sin(k z), 0) = k F (curl = (-d_z F_y, d_z F_x, 0)) |
| Arnold-Beltrami-Childress special A=B=C=1 | curl F = F with F = (sin z + cos y, sin x + cos z, sin y + cos x) |
| Rotating Ekman-Couette velocity (u(z), v(z), 0) | (-v'(z), u'(z), 0) |

Curls of Electromagnetic Fields:

| field | curl |
|---|---|
| Electrostatic field E = -nabla V | 0 |
| Field of point charge E = q r_vec/(4 pi eps_0 r**3) | 0 (r > 0) |
| Magnetic field of infinite straight wire B = (mu_0 I/(2 pi rho)) e_phi | 0 for rho > 0, mu_0 I delta**2(rho) e_z distributionally |
| Magnetic field of wire of radius R with uniform current density: B_phi = mu_0 I rho/(2 pi R**2) inside | curl B = (mu_0 I/(pi R**2)) e_z inside (rho < R), 0 outside |
| Ideal solenoid B = B_0 e_z for rho < R, 0 outside | B_0 delta(rho - R) e_phi (= mu_0 K delta(rho - R) with surface current K = (B_0/mu_0) e_phi; curl B = -(dB_z/drho) e_phi) |
| Finite-current slab field B = (0, B(x), 0) | curl B = (0, 0, dB/dx) |
| Current sheet B = B_0 sign(x) e_y | 2 B_0 delta(x) e_z = mu_0 K delta(x) e_z |
| Circular loop field (axis) B_z = mu_0 I R**2/(2 (R**2 + z**2)**(3/2)) | 0 off the loop, mu_0 I delta-supported on the loop (Biot-Savart, exact fields away from the wire have curl zero) |
| Magnetic dipole field B = (mu_0/(4 pi)) (3 (m . r_hat) r_hat - m)/r**3 | 0 for r > 0 (distributionally mu_0 nabla x (m delta**3(r)) from the dipole magnetization) |
| Magnetic dipole vector potential A = (mu_0/(4 pi)) m x r_vec/r**3 | B itself as above (r > 0) |
| Electric dipole field E = (1/(4 pi eps_0)) (3 (p . r_hat) r_hat - p)/r**3 | 0 for r > 0 (gradient of potential p . r_hat/(4 pi eps_0 r**2)) |
| Uniform magnetic field B_0 e_z | 0 |
| Linearly varying B = (0, B_0 x, 0) | (0, 0, B_0) (requires current density J_z = B_0/mu_0) |
| Gradient of Coulomb potential field -nabla (1/r) | 0 |
| Plane wave E = E_0 e**(i (k . r - w t)) | nabla x E = i (k x E_0) e**(i (k . r - w t)) = -dB/dt with B = (k x E_0)/w e**(i (k . r - w t)) |
| Standing wave E = (sin(k z) cos(w t), 0, 0) | (0, k cos(k z) cos(w t), 0) |
| TE rectangular waveguide mode E_y = E_0 sin(pi x/a) e**(i (beta z - w t)) | (-i beta E_y, 0, (pi/a) E_0 cos(pi x/a) e**(i (beta z - w t))) |
| Alfven wave perturbation b = b_0 cos(k z - w t) e_x | (0, -k b_0 sin(k z - w t), 0) (curl b = (0, d_z b_x, 0)) |
| Force-free flux rope B = B_0 (0, J_1(alpha rho), J_0(alpha rho)) in (rho,phi,z) | alpha B (Lundquist solution: curl B = alpha B) |
| Lundquist field components | B_z = B_0 J_0(alpha rho), B_phi = B_0 J_1(alpha rho), curl B = alpha B with J_n Bessel functions |
| Vector potential of uniform field A = (1/2) B_0 x r | B_0 |
| Vector potential A = (-B_0 y, 0, 0) | (0, 0, B_0) |
| Vector potential of straight wire A = -(mu_0 I/(2 pi)) ln(rho) e_z | (mu_0 I/(2 pi rho)) e_phi |
| Dirac monopole A = g (1 - cos theta)/(r sin theta) e_phi | g r_hat/r**2 (r > 0, away from the string) |
| Hertzian dipole vector potential A = (mu_0 i w p/(4 pi)) (e**(i k r)/r) e_z | -(mu_0 i w p/(4 pi)) (i k - 1/r) (e**(i k r)/r) sin(theta) e_phi (from curl(f(r) e_z) = f'(r) r_hat x e_z = -f'(r) sin(theta) e_phi) |

==================== CURL OF TENSOR AND MATRIX FIELDS, HIGHER DIMENSIONS, AND OTHER SETTINGS ====================

Curl of Tensor and Matrix Fields:

Column Convention Tensor Curl: (curl T)_(ij) = eps_(ikl) d_k T_(lj) (curl applied to each column of T, T_(lj) the l-th component of column j)
Row Convention Tensor Curl: (curl T)_(ij) = eps_(jkl) d_k T_(il) (curl applied to each row of T)
Row and Column Relation: curl_row(T) = (curl_col(T**T))**T
Divergence Conventions: (div T)_i = d_j T_(ij) for row convention (div of each row), (div T)_j = d_i T_(ij) for column convention
Gradient Convention: (nabla u)_(ij) = d_j u_i (Jacobian, rows are gradients of components) versus d_i u_j (transpose, column convention)
Curl of Gradient of Vector (Row Convention): curl_row(nabla u) = 0 for C**2 vector field u with (nabla u)_(ij) = d_j u_i
Div Curl for Tensors: div_row(curl_row T) = 0 (each row curl is solenoidal)
Curl of Scalar Times Identity: curl_col(phi I) = [nabla phi]_x (skew matrix, [g]_x a = g x a) and curl_row(phi I) = -[nabla phi]_x
Curl of Symmetric Gradient: curl_row(sym nabla u) = (1/2) curl_row((nabla u)**T) (since curl of nabla u vanishes)
Incompatibility Operator: inc(eps) = curl (curl eps)**T = nabla x eps x nabla (symmetric tensor second-order operator, Saint-Venant)
Saint-Venant Compatibility: a symmetric strain field eps on a simply connected domain is the symmetrized gradient sym(nabla u) of some displacement u iff inc(eps) = 0
Incompatibility in 2D: inc(eps) = d**2 eps_xx/dy**2 + d**2 eps_yy/dx**2 - 2 d**2 eps_xy/(dx dy) = 0 (planar compatibility equation)
Infinitesimal Rotation Vector: w = (1/2) nabla x u with rotation tensor W = (1/2)(nabla u - (nabla u)**T) and W a = w x a
Strain-Displacement Split: nabla u = eps + W with eps symmetric strain, W skew rotation, axial vector w = (1/2) curl u
Curl of Rotation Field: nabla x w = -(1/2) Delta u + (1/2) nabla (nabla . u) (from curl curl u = grad div u - Delta u)
Airy Stress Function 2D: sigma_xx = d**2 chi/dy**2, sigma_yy = d**2 chi/dx**2, sigma_xy = -d**2 chi/(dx dy) satisfies equilibrium div sigma = 0 identically (Airy = curl curl)
Maxwell Stress Function: sigma = curl curl Phi = inc(Phi) (Phi symmetric tensor field) automatically gives div sigma = 0
Curl of Outer Product: curl_col(a b**T) with column j equal to b_j * a: (curl_col(a b**T))_(ij) = b_j (nabla x a)_i + ((nabla b_j) x a)_i
Curl of Tensor Times Constant Matrix: curl_col(T A) = curl_col(T) A for constant matrix A (columns of T A are constant combinations of the columns of T)
Hessian Form of Vorticity Gradient: d_k (curl v)_i = eps_(ijl) d_j d_k v_l (derivative commutes with curl)
Curl of Dyad of Gradients: curl_col(nabla phi (x) c) = (nabla x nabla phi) c**T = 0 for constant c
Fourier Symbol of Tensor Curl: curl_col(T)^(k)_(ij) = i eps_(ikl) k_k T^_(lj) = i [k]_x T^ (matrix [k]_x T^ with [k]_x skew)
Skew Matrix Operator: [k]_x = [0 -k_3 k_2; k_3 0 -k_1; -k_2 k_1 0], so [k]_x a = k x a and [k]_x**2 = k k**T - abs(k)**2 I
Curl as Skew Symbol: curl corresponds to symbol i [k]_x and curl curl to symbol -[k]_x**2 = abs(k)**2 I - k k**T
Curl of 2-Tensor via Exterior Calculus: vector-valued 1-form T = T_(ij) e_i dx**j has exterior derivative d T = (d_k T_(ij)) e_i dx**k ^ dx**j, which reproduces curl_row
Piola Identity: div (cof F) = 0 for F = nabla chi a deformation gradient (curl of gradient rows vanishes)
Piola Identity Row Form: d_J (cof F)_(iJ) = 0 with cof F = det(F) F**(-T) for deformation gradients F = nabla chi
Curl of Deformation Gradient: curl_row F = 0 for F = nabla chi (compatibility of the deformation gradient, Hadamard jump condition [F] = a (x) n)
Hadamard Jump Condition: a continuous map with gradient jump across a surface with normal n satisfies [nabla chi] = a (x) n (rank-one connection), equivalent to curl compatibility
Curl of Velocity Gradient: curl_row(L) = 0 where L = nabla v (vorticity gradient identity: d_k L_(ij) - d_j L_(ik) relates Hessians of v)

Curl in Other Dimensions and Algebras:

| setting | statement |
|---|---|
| Curl in R**2 (scalar) | rot F = d_x F_y - d_y F_x, a scalar (or the pseudoscalar coefficient of dx^dy) |
| Planar vector curl of scalar psi | rot_vec(psi) = (d_y psi, -d_x psi) with rot_vec being the perpendicular gradient (a 90-degree rotation of nabla psi) |
| Perpendicular gradient identities | div(nabla-perp psi) = 0, curl_2D(nabla-perp psi) = -Delta psi, curl_2D(nabla psi) = 0 |
| 2D curl of curl (vector form) | curl_vec(curl_2D F) = (d_y (d_x F_y - d_y F_x), -d_x (d_x F_y - d_y F_x)) = nabla-perp (curl_2D F) |
| Curl in R**4 | the exterior derivative maps 1-forms to 2-forms (6 components); no vector curl exists in 4D |
| Curl in R**n via 2-form | (curl F)_(ij) = d_i F_j - d_j F_i, an antisymmetric matrix field equal to J**T - J with J_(ij) = d_j F_i |
| Closed 1-form in nD | curl_n F = 0 iff J symmetric iff F locally gradient |
| Seven-dimensional curl | (nabla x F)_i = c_(ijk) d_j F_k with c_(ijk) the octonionic structure constants; curl curl F = grad div F - Delta F still holds in 7D |
| Octonion cross product identity | a x (a x b) = -abs(a)**2 b + (a . b) a in R**3 and R**7 (only these dimensions admit a binary cross product) |
| Quaternionic nabla on pure vector | D = i d_x + j d_y + k d_z gives D F = -(nabla . F) + (nabla x F) for pure quaternion F = F_x i + F_y j + F_z k |
| Quaternionic D squared | D D F = -Delta F componentwise, D**2 = -Delta (Dirac-type square root of the Laplacian) |
| Dirac-Fueter regularity | F is left-regular (D F = 0) iff div F = 0 and curl F = 0 for pure vector F (Moisil-Teodorescu system) |
| Clifford algebra nabla F | nabla F = nabla . F + nabla ^ F with nabla ^ F = I (nabla x F) where I = e_1 e_2 e_3 is the unit pseudoscalar |
| Geometric calculus identity | nabla ^ nabla ^ F = 0 (generalizes curl grad = 0 and div curl = 0), nabla**2 = nabla . nabla = Delta |
| Geometric product bivector curl | curl F as the bivector nabla ^ F with dual vector curl F, magnitude abs(nabla ^ F) = abs(curl F) |
| Complex analysis Cauchy-Riemann | 2 d_z (F_1 + i F_2) = (nabla . F) + i (d_x F_2 - d_y F_1) with d_z = (d_x - i d_y)/2 |
| Polya vector | for f = u + i v the field F = conj(f) = (u, -v) has div F = u_x - v_y and curl_2D F = -v_x - u_y, so f is holomorphic iff F is divergence-free and curl-free |
| Holomorphic function and fields | if f is analytic then (Re f, -Im f) = grad(Re integral f dz) with potential Re(g), g' = f |
| Cauchy-Riemann in polar form | d u/dr = (1/r) d v/dtheta, d v/dr = -(1/r) d u/dtheta |
| Curl on Lie group (left-invariant 1-form) | (d alpha)(X,Y) = -alpha([X,Y]) for left-invariant alpha, X, Y (Maurer-Cartan structure) |
| Contact form curl condition | theta ^ d theta != 0 in 3D iff F . curl F != 0 for F^flat = theta (F non-integrable) |
| Frobenius condition | the plane field ker(F^flat) is integrable iff F . curl F = 0 (F^flat ^ d F^flat = 0) |
| Helicity density and contact | F . curl F = * (F^flat ^ d F^flat), nonzero iff the plane field is a contact structure |
| Beltrami field and contact structure | curl F = lambda F with lambda != 0 gives a contact form F^flat ^ d F^flat = lambda abs(F)**2 vol (nonzero where F != 0) |
| General relativity vorticity of congruence | omega_(ab) = h_a**c h_b**d nabla_[d u_c] for timelike unit congruence u (vorticity tensor, orthogonal to u) |
| Raychaudhuri equation with vorticity | d theta/d tau = -(1/3) theta**2 - sigma_(ab) sigma**(ab) + omega_(ab) omega**(ab) - R_(ab) u**a u**b |
| Elasticity rotation vector | local rotation w = (1/2) curl u (small strains); finite rotation from polar decomposition F = R U, with curl_row F = 0 for F = nabla chi |
| Cosserat microrotation | Cosserat continuum adds independent rotation field phi; curvature kappa = nabla phi and strain gamma = nabla u + eps . phi; (1/2) curl u compared with phi |
| Curl in Minkowski spacetime (signature -+++, A_mu = (-V, A)) | F_(mu nu) = d_mu A_nu - d_nu A_mu with E_i = F_(i0) and B_i = (1/2) eps_(ijk) F_(jk) |

==================== DISCRETE AND NUMERICAL CURL ====================

Finite Difference and Yee Grid Curl:

Central Difference Curl Component: (curl F)_z approx (F_y(i+1,j,k) - F_y(i-1,j,k))/(2 dx) - (F_x(i,j+1,k) - F_x(i,j-1,k))/(2 dy) with truncation error O(dx**2 + dy**2)
Forward Difference Curl: one-sided differences give O(h) accuracy; second-order one-sided stencils (-3,4,-1)/(2h) restore O(h**2) at boundaries
Fourth-Order Stencil: d f/dx approx (-f(x+2h) + 8 f(x+h) - 8 f(x-h) + f(x-2h))/(12 h) with error O(h**4) used componentwise in the curl
Yee Cell Staggering: E_x at (i+1/2, j, k), E_y at (i, j+1/2, k), E_z at (i, j, k+1/2), B_x at (i, j+1/2, k+1/2), B_y at (i+1/2, j, k+1/2), B_z at (i+1/2, j+1/2, k) (edge-centred E, face-centred B)
Yee Update Faraday: B_z**(n+1/2)(i+1/2,j+1/2,k) = B_z**(n-1/2) - dt [ (E_y(i+1,j+1/2,k) - E_y(i,j+1/2,k))/dx - (E_x(i+1/2,j+1,k) - E_x(i+1/2,j,k))/dy ]
Yee Discrete Divergence-Free Preservation: if div_h B = 0 at t = 0 then div_h B = 0 for all time because div_h curl_h = 0 exactly on the Yee grid
Yee CFL Stability: dt <= 1/(c sqrt(1/dx**2 + 1/dy**2 + 1/dz**2)) for the leapfrog scheme in 3D
Numerical Dispersion of Yee: sin**2(w dt/2)/(c dt)**2 = sum_(i) sin**2(k_i dx_i/2)/dx_i**2 (discrete dispersion relation)
Discrete curl-curl Operator on Yee Grid: C**T C with C the edge-to-face incidence matrix scaled by lengths; positive semidefinite with null space the discrete gradients
Staggered MAC Grid Vorticity: omega_z at cell corners (i+1/2,j+1/2) = (v(i+1,j+1/2) - v(i,j+1/2))/dx - (u(i+1/2,j+1) - u(i+1/2,j))/dy
Circulation-Based Discrete Curl: (curl_h F)_f = (1/area(f)) sum_(e in boundary f) o(f,e) integral_e F . dr (exact for conservative fields)
Mimetic Curl Property: curl_h grad_h = 0 and div_h curl_h = 0 hold exactly for mimetic schemes
Spectral Curl: (curl F)^(k) = i k x F^(k) in the Fourier basis, exponential accuracy for smooth periodic fields (spectral differentiation)
Spectral Vorticity Computation: omega^(k) = i (k_x v^ - k_y u^) in 2D and omega^(k) = i k x u^(k) in 3D, dealiasing by 2/3 rule for products
Vorticity-Streamfunction Formulation: d omega/dt + u . nabla omega = nu Delta omega with Delta psi = -omega and u = (d psi/dy, -d psi/dx)
Vorticity-Velocity Formulation 3D: d omega/dt + (u . nabla) omega - (omega . nabla) u = nu Delta omega with Delta u = -nabla x omega
Discrete Biot-Savart (Vortex Method): u(x) = sum_j Gamma_j K_delta(x - x_j) with K_delta(r) = (1/(2 pi)) (-r_y, r_x)/(abs(r)**2 + delta**2) (Lamb-Oseen regularisation in 2D)
Vortex Blob Method Convergence: with particle spacing h, core size delta and smoothing kernel of order m the error is O(delta**m) + O((h/delta)**q) so overlap h/delta < 1 is required
Helmholtz Projection Numerics: u_sol = u - nabla Delta**(-1) nabla . u by Poisson solve (Fourier, multigrid, or CG)
Curl via Automatic Differentiation: (curl F)_i = eps_(ijk) d_j F_k computed from the Jacobian by autograd, cost 3 reverse sweeps or 3 forward sweeps
Curl Operator via Jacobian-Vector Products: (curl F) x a = (J - J**T) a for chosen unit vectors a allows extraction with two JVP/VJP passes per component
Matrix-Free Curl Cost: a stencil curl costs O(N) with N grid points (12 loads per point for central 3D differences)

Discrete Exterior Calculus, Whitney Forms and Finite Elements:

| concept | statement |
|---|---|
| Discrete differential on a simplicial complex | d_0: C**0 -> C**1 (node to edge, (d_0 f)_(ij) = f_j - f_i), d_1: C**1 -> C**2 (edge to face), d_2: C**2 -> C**3, with d_(k+1) d_k = 0 |
| Incidence matrix of edges | d_0 has rows = edges and columns = nodes with entries -1, +1 on the tail and head of each oriented edge |
| Discrete curl-of-gradient | d_1 d_0 = 0 (curl of gradient vanishes exactly because every face boundary visits each node twice with opposite signs) |
| Discrete divergence-of-curl | d_2 d_1 = 0 exactly on any simplicial or cubical complex |
| Discrete Hodge star (2D circumcentric) | (star_1)_e = (dual edge length)/(primal edge length), (star_0)_v = dual cell area, (star_2)_f = 1/area(f) |
| Discrete curl operator with metric | curl_h = M_f**(-1) d_1 M_e where M_e and M_f are edge and face Hodge (mass) matrices and d_1 is the edge-to-face incidence matrix |
| Hodge Laplacian on 1-cochains | L_1 = d_0 d_0**T + d_1**T d_1 with ker(L_1) of dimension b_1 (first Betti number) on a graph/complex (with identity metric) |
| Hodge decomposition on edge flows | C**1 = im(d_0) (+) im(d_1**T) (+) ker(L_1) (gradient + curl (solenoidal) + harmonic) |
| Graph curl (cycle flow) | on a graph with triangles, the curl of an edge flow f on triangle (i,j,k) is f_ij + f_jk + f_ki (sum of flow around the triangle) |
| HodgeRank | a pairwise comparison edge flow Y decomposes into gradient flow (global ranking s, Y approx d_0 s), triangular curl, and harmonic flow; ranking by least squares d_0**T d_0 s = d_0**T Y |
| Graph Laplacian as divergence of gradient | L_0 = d_0**T d_0 = D - A, kernel dimension = number of connected components b_0 |
| Betti numbers of a graph | b_0 = number of components, b_1 = E - V + b_0 (cycle rank) when there are no triangles |
| Whitney 0-form | W_i = lambda_i (barycentric coordinate, P1 nodal element) |
| Whitney 1-form (edge element) | N_(ij) = lambda_i nabla lambda_j - lambda_j nabla lambda_i on a simplex, tangential component along edge ij equals 1/length, zero on other edges |
| Curl of Whitney edge function | nabla x N_(ij) = 2 nabla lambda_i x nabla lambda_j (constant on each simplex) |
| Whitney 2-form (face element) | W_(ijk) = 2 (lambda_i nabla lambda_j x nabla lambda_k + lambda_j nabla lambda_k x nabla lambda_i + lambda_k nabla lambda_i x nabla lambda_j) with div W = 6 nabla lambda_i . (nabla lambda_j x nabla lambda_k) |
| Finite element exact sequence | H**1 --grad--> H(curl) --curl--> H(div) --div--> L**2, with discrete subspaces P1/Nedelec/Raviart-Thomas/P0 commuting with interpolation |
| H(curl) space | H(curl; U) = {F in L**2(U; R**3): curl F in L**2}, functions have tangential trace n x F in H**(-1/2)(div) on the boundary |
| Tangential continuity | piecewise smooth F is in H(curl) iff the tangential component F . t is continuous across element faces (normal component may jump) |
| Nedelec first kind degree k on tetrahedron | dimension k (k + 2)(k + 3)/2 (lowest order k = 1: 6 edge dofs, Whitney elements) |
| Nedelec second kind degree k on tetrahedron | dimension (k + 1)(k + 2)(k + 3)/2 (k = 1: 12) with full P_k vector polynomials |
| Nedelec first kind triangle degree k | dimension k (k + 2) (k = 1: 3 edge dofs) |
| Nedelec lowest-order hexahedron | 12 edge dofs; F_x in span{1, y, z, y z}, F_y in span{1, x, z, x z}, F_z in span{1, x, y, x y} on the reference cube |
| Degrees of freedom of Nedelec elements | tangential moments on edges (and faces, interior) of F against P_(k-1) polynomials |
| Curl-conforming interpolation commuting property | curl (Pi_h F) = Pi_h**div (curl F) for the canonical interpolants (commuting diagram) |
| Discrete compactness property | needed for Maxwell eigenproblem approximation: edge elements avoid spurious modes (no pollution of the spectrum by gradients) |
| Maxwell eigenproblem | curl curl E = lambda E with n x E = 0: infinite-dimensional kernel of gradients, positive eigenvalues of the curl-curl operator on div-free fields |
| Spurious mode phenomenon | nodal (H**1-conforming) elements for vector Maxwell produce non-physical eigenvalues; H(curl)-conforming elements reproduce the kernel exactly |
| Curl-curl variational form | find E in H_0(curl) with integral(curl E . curl v dV) - k**2 integral(E . v dV) = integral(f . v dV) for all v in H_0(curl) |
| Stability by Hodge decomposition | on the (discrete weakly) div-free subspace norm(curl v) controls norm(v) (Friedrichs inequality, harmonic fields excluded) |
| Discrete Helmholtz decomposition | E_h = grad p_h + z_h with p_h in H**1 nodal space and z_h discrete weakly div-free (orthogonal projection onto grad space solves a Poisson problem) |
| Graded mesh interpolation error | norm(F - Pi_h F)_(H(curl)) <= C h**k (seminorm(F)_(H**k) + seminorm(curl F)_(H**k)) for degree-k Nedelec first kind |
| Spectral element curl | tensor-product Gauss-Lobatto bases: exact curl-grad cancellation with Gauss-Lobatto-Legendre histopolation (compatible spectral elements) |
| Isogeometric curl-conforming splines | B-spline spaces of mixed degrees form a discrete de Rham complex preserving curl grad = 0 and div curl = 0 exactly (Buffa, de Falco, Sangalli) |
| Algebraic multigrid for curl-curl | needs hybrid smoother (Hiptmair): nodal-gradient correction handles the kernel of curl |
| Hiptmair-Xu preconditioner | auxiliary space method for H(curl) using the discrete gradient and vector nodal spaces, mesh-independent condition number |
| Time-domain discontinuous Galerkin curl | DG flux uses n x [E] and n x [H] jumps (central/upwind), energy-stable with upwind penalty |
| Perfectly matched layer | stretched-coordinate curl: nabla_s = (1/s_x d_x, 1/s_y d_y, 1/s_z d_z) replaces nabla in Maxwell curl equations |
| Divergence cleaning in MHD | add psi: dB/dt + curl E + nabla psi = 0 with d psi/dt + c_h**2 div B = -(c_h**2/c_p**2) psi (Dedner hyperbolic-parabolic cleaning) |
| Constrained transport | face-centred B updated by discrete Stokes on edge E (Evans-Hawley), preserves div_h B exactly via d_2 d_1 = 0 |

==================== CURL IN MACHINE LEARNING AND DATA SCIENCE ====================

Curl-Free and Divergence-Free Learned Fields:

Conservative Neural Field: F_theta = nabla phi_theta for a scalar network phi_theta has curl F_theta = 0 exactly (curl-free by construction, Jacobian symmetric)
Input Convex Neural Network Gradient: F = nabla phi with phi input-convex gives a monotone curl-free field, the Brenier map in optimal transport
Divergence-Free Network 3D: F_theta = nabla x A_theta for a vector potential network A_theta gives div F = 0 exactly (computed by autograd on A)
Divergence-Free Network 2D: F_theta = (d psi_theta/dy, -d psi_theta/dx) from a scalar stream function network (div F = 0, vorticity -Delta psi)
Divergence-Free nD via Antisymmetric Potential: F_i = sum_j d_j A_(ij) with A_(ij) = -A_(ji) is divergence-free in R**n (Poincare lemma for (n-1)-forms)
Curl-Free Penalty Loss: penalise norm(J_F - J_F**T)_F**2 (antisymmetric Jacobian part), equivalent to abs(curl F)**2 in 3D up to a factor 2
Curl Penalty Identity: norm(J - J**T)_F**2 = 2 abs(nabla x F)**2 in 3D with J_(ij) = d_j F_i
Helmholtz Decomposition in Learning: any field F = nabla phi + nabla x A + h, learned as sum of potential network, vector-potential network and harmonic part; the curl-free part carries the conservative (potential) behaviour
Helmholtz-Hodge Decomposition Networks: neural Helmholtz-Hodge decomposition fits phi_theta and A_theta by minimising norm(F - nabla phi - nabla x A)**2 with gauge fixing div A = 0
Divergence-Free and Curl-Free Kernels (Matrix-Valued RBF): Phi_df = (-Delta I + nabla nabla**T) phi and Phi_cf = -nabla nabla**T phi are matrix-valued kernels producing div-free and curl-free interpolants (Narcowich-Ward, Fuselier)
Gaussian Process Curl-Free Prior: F = nabla g with g ~ GP(0,k) has covariance Cov(F(x), F(x')) = nabla_x nabla_(x')**T k(x, x') (curl-free GP)
Gaussian Process Divergence-Free Prior: F = nabla x G for a vector GP G, covariance (-Delta I + nabla nabla**T) k for isotropic k (for div-free, matrix-valued kernel construction)
Score Field Conservativeness: a vector field s(x) is the score nabla log p of some density iff its Jacobian is symmetric, d_i s_j = d_j s_i (curl-free on a simply connected domain)
Unconstrained Score Networks: a network s_theta need not be conservative; its Jacobian antisymmetric part measures the deviation from any exact gradient field
Score Matching Curl Regularisation: add lambda * E norm(J_s - J_s**T)_F**2 or parametrise s = nabla E_theta (energy-based, curl-free by construction)
Hamiltonian-Dissipative Decomposition of Dynamics: x' = F(x) with F = -nabla V + J nabla H where J is the antisymmetric structure matrix (conservative gradient flow plus Hamiltonian rotational part)
Jacobian Symmetric-Antisymmetric Split for Games: J = S + A with S = (J + J**T)/2 (potential part, curl-free) and A = (J - J**T)/2 (Hamiltonian/rotational part), game is potential iff A = 0 and Hamiltonian iff S = 0 (Balduzzi et al. 2018)
Potential Game Criterion: simultaneous gradient field xi = (nabla_1 l_1, ..., nabla_n l_n) is a gradient of a potential iff Jacobian of xi is symmetric (curl-free)
Rotational Dynamics in GANs: for the bilinear game min_x max_y x*y the simultaneous gradient field xi = (y, -x) has curl_2D xi = -2 and gradient descent-ascent spirals outward
Symplectic Gradient Adjustment: xi_SGA = xi + lambda A**T xi with A = (J - J**T)/2 (Balduzzi et al.), counteracts rotation from the antisymmetric part
Consensus Optimization: xi + gamma * J**T xi = xi + gamma * nabla (abs(xi)**2 / 2), adds a gradient field of half the squared norm of xi (Mescheder et al.)
Optimistic Gradient Descent-Ascent: x_(t+1) = x_t - 2 eta xi(x_t) + eta xi(x_(t-1)), converges for bilinear games with nonzero rotation
Extragradient Method: x_(t+1/2) = x_t - eta xi(x_t), x_(t+1) = x_t - eta xi(x_(t+1/2)); contracts on skew (pure rotation) dynamics
Eigenvalue Criterion for Dynamics: for linear dynamics x' = -J x with J = S + A, pure rotation (S = 0) has purely imaginary eigenvalues and oscillates without convergence
Curl Condition for Conservative Fields in Reinforcement Learning: a successor-feature or advantage field F is the gradient of a value function iff curl F = 0
Equivariant Vector Fields: for G-equivariant F(g x) = rho(g) F(x), curl commutes with rotations: curl[Q F(Q**T x)] = Q (curl F)(Q**T x) for proper rotations Q
SE(3)-Equivariant Neural Fields: network with F(R x + t) = R F(x) produces vector outputs whose curl is a pseudovector, consistent with the rotation covariance of the curl
Rotation-Equivariant Curl Features: abs(curl F) and F . curl F (helicity density) are invariant scalars under SO(3); F . curl F changes sign under reflections
Optical Flow Smoothness Terms: Horn-Schunck minimises integral((I_x u + I_y v + I_t)**2 + alpha**2 (abs(nabla u)**2 + abs(nabla v)**2)) with u, v flow components
Div-Curl Regularised Optical Flow: regulariser integral(lambda_d (div w)**2 + lambda_c (curl w)**2) (Suter, second-order div-curl smoothness) with w = (u, v)
Helmholtz Decomposition of Optical Flow: w = nabla phi + nabla-perp psi with div w = Delta phi (sources, expansion) and curl w = -Delta psi (rotation) in 2D
Optical Flow Divergence and Curl Meaning: divergence measures looming/expansion and 2D curl measures rotation about the line of sight; both are first-order flow invariants (Koenderink-van Doorn)
Flow Matching Vector Field Curl: the marginal velocity field of conditional flow matching with Gaussian probability paths is generally not curl-free, but a curl-free velocity field is a gradient flow (optimal-transport-like)
Probability Flow Velocity Curl: for the diffusion probability flow ODE velocity v = f - (1/2) g**2 nabla log p, curl v = curl f (score term is curl-free), so a curl-free drift keeps the flow irrotational
Wasserstein Gradient Flow Velocity: in the continuity equation d rho/dt + div(rho v) = 0 the optimal velocity is a gradient v = nabla phi (irrotational), unique among velocities with the same density path
Benamou-Brenier Optimality: minimising integral(rho abs(v)**2) over paths gives velocity v = nabla phi, i.e. curl v = 0 (potential flow)
Gradient-Flow Neural ODE: x' = nabla phi_theta(x) integrates a gradient field, whose velocity has zero curl and Jacobian equal to the symmetric Hessian of phi_theta
Hamiltonian Neural Network Field: X_H = (d H/dp, -d H/dq) is divergence-free and generally has nonzero curl (rotational/symplectic structure)
Lagrangian Fluid Learning Vorticity: neural fluid emulators predict velocity then compute vorticity omega = curl v by automatic differentiation; enstrophy and helicity as diagnostic losses
Physics-Informed Neural Network Vorticity Loss: residual of omega_t + u . nabla omega - nu Delta omega computed with autograd of the network output (u, v) = nabla-perp psi to impose div u = 0
Graph Neural Network Curl: on a mesh or graph the discrete curl d_1 f on triangles measures non-conservative edge flow; Hodge-aware GNNs separate gradient, curl and harmonic parts
Topological Data Analysis Harmonic Flows: harmonic edge flows (ker L_1) count independent holes b_1 in the data complex and are the discrete analogues of curl-free div-free fields
Simplicial Neural Networks: Hodge Laplacian L_1 = d_0 d_0**T + d_1**T d_1 acts on edge signals, mixing gradient and curl (rotational) components
Curl Noise in Computer Graphics: a divergence-free procedural velocity field v = nabla x (A) with A a vector noise potential (Bridson et al. 2007) gives incompressible turbulence-like advection
Curl Noise 2D: v = (d n/dy, -d n/dx) for a scalar noise n gives a divergence-free procedural flow
Vortex Detection by Lambda-2 and Q: vortices identified by Q = (1/2)(norm(Omega)**2 - norm(S)**2) > 0 and the second eigenvalue lambda_2 of S**2 + Omega**2 < 0 (Hunt; Jeong-Hussain)
Normalized Helicity: cos(angle between v and omega) = v . omega / (abs(v) abs(omega)) equals +-1 for Beltrami flows
Vector Field Topology Curl: critical points with complex Jacobian eigenvalues are foci or centres and have nonzero antisymmetric Jacobian part

==== FALLBACK AND APPROXIMATION METHODS: CURL ====

Diagnosis, Method Selection And Cost Of Curl Without A Closed Form:

| situation | method and law |
|---|---|
| **Field type** | |
| Analytic code F(x) of 3 inputs | automatic differentiation: the Jacobian J costs 3 JVP (forward) or 3 VJP (reverse) passes, curl F = (J32-J23, J13-J31, J21-J12) from the antisymmetric part W=(J-J**T)/2, \|curl F\|**2 = 2*\|\|W\|\|_F**2; complex-step needs 3 complex evaluations for all 9 partials |
| Samples on a structured grid | smooth periodic -> Fourier (curl = IFFT(i k x F_hat), error O(rho**(-N)), 1.8e-7 at N=16 and 9.7e-13 at N=24 on the checked exp(sin x) derivative); smooth non-periodic -> Chebyshev or Fourier continuation; rough -> circulation (Stokes loop) form on staggered edges |
| Samples on scattered points or unstructured mesh | weighted least-squares gradient rows, RBF-FD or MLS (order p), SPH with kernel-gradient correction, or mesh Stokes circulation on faces; H(curl) elements for FEM fields |
| Noisy samples | do not difference directly; use circulation over a loop (averaging), Savitzky-Golay, Tikhonov, Kalman smoother or wavelet thresholding; vorticity noise sigma/(sqrt(2)*h) per central partial |
| Field must be curl-free (potential flow) | gradient of a scalar potential, curl-free kernels, projection (Helmholtz), or compatible gradient on edges (discrete curl grad = 0 identity) |
| Field is a curl of an unknown potential | vector potential A with Coulomb gauge from Poisson, tree-cotree gauge on edges, or Biot-Savart integral |
| Field on a surface or manifold | surface curl by tangential projection, closest-point extension, level-set band, DEC: see Discrete Helmholtz-Hodge Decomposition in the discrete vector calculus catalog |
| **Cost orders** | |
| Pointwise stencil | 6 one-dimensional derivatives per point (3D), O(n) each; compact Pade adds O(N) tridiagonal solves |
| Spectral 3D on N**3 grid | 3 forward FFT, 3 inverse for curl; O(N**3 log N) |
| Hutchinson-type estimate of the curl norm | one JVP and one VJP per sample give W z, with \|curl F\|**2 = 2*\|\|W\|\|_F**2 and E\|W z\|**2 = \|\|W\|\|_F**2, see the Hutchinson entries of the stochastic chapter |
| Biot-Savart reconstruction of A or u | direct O(N**2), fast multipole O(N), FFT O(N log N) on periodic boxes |

Finite Difference Curl On Collocated, Staggered And Curvilinear Grids:

Central difference curl order law: each of the six partials (F(x+h)-F(x-h))/(2h) = F' + (h**2/6)*F''' + O(h**4), so the curl error is second order with constants (h_j**2/6)*(d3F_i/dx_j3); measured error ratio 4.00 for h to h/2 on sin at x=1 (checked).
Staggered (Yee) curl order law: edge circulation over a face divided by face area is (F(x+h/2) - F(x-h/2))/h per partial, error (h**2/24)*F''' and ratio of the central to staggered error 3.9985 at h=0.1 (checked), four times smaller leading constant; no checkerboard null space.
Fourth-order central curl stencil (F(-2h)-8F(-h)+8F(h)-F(2h))/(12h) with error (h**4/30)*F^(5); fourth-order staggered stencil (27*(F(h/2)-F(-h/2)) - (F(3h/2)-F(-3h/2)))/(24h) with error 3*h**4/640*F^(5); the staggered form needs 4 reads per partial and has the smaller constant.
Compact Pade (Lele) sixth-order curl: (1/3)*f'(i-1)+f'(i)+(1/3)*f'(i+1) = (14/9)*(f(i+1)-f(i-1))/(2h) + (1/9)*(f(i+2)-f(i-2))/(4h), alpha=1/4,a=3/2 gives fourth order; one tridiagonal solve per grid line, six lines (3D) per point; spectral-like resolution up to about 0.6*pi of the Nyquist wavenumber.
Compatibility div curl = 0 on collocated central stencils: with the same central operator in each direction, the mixed differences commute on a uniform periodic grid, so div curl = 0 to rounding; on a non-uniform or curvilinear grid the identity fails at the metric error level unless the discrete curl is built in conservative form.
Curl grad = 0 on a staggered grid by construction: the Yee edge gradient and face circulation satisfy curl grad = 0 as an exact summation (each edge appears twice with opposite sign); the identity holds to rounding independent of h, field smoothness and boundary treatment.
Yee scheme second order on a smooth uniform mesh: leapfrog time difference with the staggered curl; error O(h**2 + dt**2); numerical dispersion relation sin**2(omega*dt/2)/(c*dt)**2 = sum_i sin**2(k_i*h/2)/h**2, stable for c*dt <= h/sqrt(3) in 3D (Courant); degrades to first order at material interfaces unless subpixel smoothing or conformal path methods (Dey-Mittra, Yu-Mittra) are used.
Subpixel smoothing at dielectric interfaces: replace the permittivity by an anisotropic average (Farjadpour-Meep: harmonic mean normal and arithmetic mean tangential) on boundary voxels; restores second-order convergence of the curl-curl eigenvalues without refining the grid, cost one preprocessing pass.
Non-uniform and stretched staggered curl: edge circulation over a cell face of local sizes h_a, h_b gives (F(x+h_b/2)-F(x-h_a/2))/((h_a+h_b)/2) with a first-order error (h_b-h_a)/4*F''; keep smooth stretching ratios below 1.1 to retain second order.
Curvilinear curl in strong conservation form: curl F = (1/J)*sum_i (x_xi_i) x d/dxi_i F in contravariant basis or the conservative form (1/J)*d/dxi_j (eps_ijk F_k^(cov)) with covariant components F_k = F.dx/dxi_k; the discrete metric must satisfy the identity eps_ijk d/dxi_j (x_xi_k) = 0 (GCL) or a constant (curl-free) field acquires spurious circulation.
Covariant components for edge circulation: on a generalised grid the line integral along a coordinate edge is the integral of F.x_xi dxi, which equals the covariant component times the coordinate length; the circulation form therefore never needs the metric inverse, and the curl-free identity (curl of a gradient) holds to rounding.
Orthogonal curvilinear systems with scale factors h_i: curl F = (1/(h1 h2 h3))*det[h1 e1, h2 e2, h3 e3; d/du1, d/du2, d/du3; h1 F1, h2 F2, h3 F3]; on the symmetry axis components with h_i = 0 need a staggered radial grid; cylindrical and spherical centre cells use averaged circulation to avoid the 1/r singular multiplication.
Summation-by-parts curl: operators with D = H**(-1)*Q and Q + Q**T = B satisfy the discrete Stokes identity sum(H*curl F . G) - sum(H*F . curl G) = boundary term to rounding; interior order 2p, boundary closure order p, energy stability proven for Maxwell with simultaneous approximation terms.
One-sided boundary curl closures: global order equals the boundary closure order plus 1 for hyperbolic systems (Gustafsson-Kreiss-Oliger) so a closure one order lower than the interior preserves global accuracy; reflection errors from lower-order closures at material interfaces are the failure mode in time-domain Maxwell.
Floating-point optimum step of a difference curl: total error eps*|F|/h + (h**2/6)*|F'''| minimised at h = (3*eps*|F|/|F'''|)**(1/3), roughly 6e-6 relative in double (1e-11 accuracy); use complex-step or AD when F is evaluable by code.

Spectral, Chebyshev, RBF And Meshless Curl:

Fourier curl: curl F = IFFT(i k x F_hat) with the Nyquist component of every odd derivative set to zero for a real result; spectral accuracy for periodic analytic fields (1.8e-7 at N=16 and 9.7e-13 at N=24 for the checked exp(sin x) derivative); cost 3 forward and 3 inverse FFTs.
Curl of a Fourier field is exactly solenoidal and its divergence is zero mode by mode: i k . (i k x F_hat) = 0 identically, so the spectral discrete identity div curl = 0 holds to rounding (checked indirectly through the projection test, 2.9e-14 residual divergence).
Dealiasing for the nonlinear vorticity term curl(u x omega): the product is quadratic, so apply the 2/3 truncation rule (cutoff |k| < N/3) or 3/2 padding; skipping it produces aliasing energy pile-up at high k and spurious growth at CFL near 1.
Chebyshev curl: differentiation matrix D_ij = (c_i/c_j)*(-1)**(i+j)/(x_i-x_j), D_ii = -sum_(j different i) D_ij (negative-sum trick); error O(rho**(-N)) for analytic F on [-1,1]; rounding amplified like N**2*eps (about 1e-12 at N=100); explicit stability dt = O(N**(-2)).
Fourier continuation (Bruno, FC-Gram) for non-periodic spectral curl: extend each component to a larger periodic interval by a Gram-polynomial blend with d matching points; accuracy O(h**(d-1)) and cost O(N log N) per line; alternative is the Fourier extension frame with regularised least squares.
Spectral element curl with Gauss-Lobatto-Legendre nodes: tensor-product differentiation matrix exact for degree p polynomials; conforming discretisation requires tangential continuity for H(curl) fields (edge degrees of freedom), error O(h**p) in the H(curl) norm for degree p Nedelec elements of the first kind.
Global RBF curl accuracy and conditioning: global RBF (Gaussian, multiquadric, flat limit) gives spectral curl accuracy with condition number up to 1e20 for a small shape parameter; stable algorithms RBF-QR, Contour-Pade or polynomial-limit schemes restore double precision; cost O(N**3) global, O(N*n**3) local.
RBF-FD curl weights: solve [Phi P; P**T 0][w;l] = [L phi; L p] for each operator L = d/dx_j with polyharmonic spline r**3 (or r**5) plus polynomials degree p; order h**p for first derivatives, stencil size n about 2*binom(p+d,d), hyperviscosity or ghost-node boundary treatment for stable time stepping; curl uses the same stencil with three different L.
Curl-free matrix-valued kernel interpolation: K_cf = -grad grad**T phi(r) interpolates scattered samples of a curl-free field exactly curl-free everywhere (Narcowich-Ward), div-free uses the complementary kernel (Delta*I - grad grad**T) phi; native space error O(h**m) for kernel smoothness m, condition number O(N**3) of the Gram matrix.
Moving least squares curl: fit degree p with weight w(r/h), exact for polynomials of degree p, derivative error O(h**p), local weighted normal equations per point; the derivative of the moment matrix must be retained in the derivative formula or the derivative is inconsistent.
Smoothed particle hydrodynamics curl with correction: (curl F)_i = sum_j V_j*(F_j-F_i) x grad_i W_ij is exact for constant F and O(h) for linear F; the corrective matrix L_i = (sum_j V_j (x_j-x_i) tensor grad_i W_ij)**(-1) restores exact curl of linear fields (Randles-Libersky); particle disorder noise is the limit.
Least-squares curl on scattered neighbours: minimise sum_j w_j*|F_j - F_0 - J (x_j-x_0)|**2 for the 3 by 3 Jacobian J, curl = axial vector of (J - J**T); exact for linear fields on any neighbour set of rank 3; the condition number of the 3 by 3 moment matrix measures stencil quality, with QR on scaled coordinates preferred.

Circulation, Stokes-Loop And Finite Volume Curl:

Circulation (Stokes) form of curl on a mesh face: (curl F).n ~ (1/A)*sum_edges F_e.t_e*L_e exact for the face-averaged normal curl when F_e are exact edge-circulation values; error second order for midpoint values on planar faces; sum over the faces of a closed cell of circulation-based fluxes cancels (each edge counted twice) so the discrete divergence of the curl is exactly zero.
Eight-point loop (Raffel) circulation estimate of the out-of-plane vorticity on a PIV grid: omega_z = Gamma/(4*h**2) with Gamma = h*[(u(i-1,j-1)+2*u(i,j-1)+u(i+1,j-1)) + (v(i+1,j-1)+2*v(i+1,j)+v(i+1,j+1)) - (u(i+1,j+1)+2*u(i,j+1)+u(i-1,j+1)) - (v(i-1,j+1)+2*v(i-1,j)+v(i-1,j-1))]; second order, computed noise std sqrt(24)/4*sigma/h = 1.22*sigma/h versus 1.0*sigma/h for the central difference, so the loop is a smoothing stencil, not a noise reduction.
Least-squares vorticity on PIV data: fit a local polynomial over a (2m+1) window and differentiate; noise sigma*sqrt(3/(m*(m+1)*(2*m+1)))/h for the derivative of a linear fit window; for m=2 and h=1 the noise gain is sqrt(0.1)=0.32 sigma versus 0.71 sigma for central differences.
Loop circulation averaging for noisy data: circulation around a square loop of side L from edge samples with spacing h has noise std of the vorticity of order sigma*sqrt(4*L/h)*h/L**2 = 2*sigma*sqrt(h)/L**(3/2), falling with the loop size, while the truncation bias grows like L**2*(laplacian of omega)/24; pick L from a bias-variance table instead of nearest-neighbour differences.
Finite-volume curl on unstructured cells by the Gauss-type identity: integral curl F dV = -closed-surface integral F x n dA gives the cell-averaged curl (1/V)*sum_f (n_f x F_f)*A_f with a sign for the orientation; exact for linear F when F_f are face-centroid values and the cell closes; skewed face interpolation breaks second order.
Divergence-conforming and curl-conforming mimetic finite differences (Lipnikov-Manzini-Shashkov): the support-operator method defines the curl as the adjoint of the discrete grad or of the flux div with a symmetric positive mass matrix; the discrete identities curl grad = 0 and div curl = 0 hold exactly on polyhedral meshes with convergence of second order.
Compact Stokes closure on triangular meshes: the 2D scalar curl on a triangle uses the three edge-tangential samples and the area, curl = (1/A)*sum_e F.t_e L_e exactly equals the average of curl over the triangle for linear fields; for Whitney 1-form interpolation this is exact for the interpolated field, see Whitney Forms (Definition And Properties) in the discrete catalog.

Automatic Differentiation And Stochastic Curl Estimators:

Exact curl by forward mode: three JVPs with seeds e1,e2,e3 give the nine partials; curl is the antisymmetric part; cost 3 times the cost of F and memory 2 times; forward-over-nothing is cheaper than reverse when inputs equal outputs.
Exact curl by reverse mode: three VJPs with seeds e1,e2,e3 give the rows of J; same count (3 passes), tape memory O(cost of F); the curl components also equal the contraction of VJP outputs, so one VJP with seed e_k gives (grad F_k) components.
Vorticity magnitude and Q-criterion from the Jacobian: with S=(J+J**T)/2, W=(J-J**T)/2, |omega|**2 = 2*||W||_F**2 and Q = (||W||_F**2 - ||S||_F**2)/2, lambda_2 from the second eigenvalue of S**2+W**2; one Jacobian pass per point, 9 partials, closed-form 3 by 3 eigenvalue (cubic) via the trigonometric formula.
Hutchinson estimate of the squared curl norm: ||W||_F**2 = E_z|W z|**2 for E[z z**T] = I, one JVP J z and one VJP J**T z give W z = (J z - J**T z)/2; the variance of one Gaussian sample is 2*||W**T W||_F**2, so the relative error of M samples is about sqrt(2)*||W**T W||_F/(||W||_F**2*sqrt(M)), between sqrt(2/M) (isotropic W) and sqrt(2/M)*sqrt(rank) factors for low rank.
Hutchinson-type curl magnitude estimator, concrete form: sample z, compute a = J z (forward) and b = J**T z (reverse), then |a-b|**2/4 = |W z|**2 is an unbiased sample of ||W||_F**2 = |omega|**2/2; two passes per sample; the estimator is unbiased for the squared magnitude only (take the square root of the mean, a small positive bias in |omega|).
Trace-based identity for curl magnitude: tr(J**T J) - tr(J J) = 2*||W||_F**2 = |omega|**2, so the vorticity energy follows from two trace estimates, each estimated by Hutchinson with the variance law 2*||A_sym||_F**2 (Gaussian) of the forms A = J**T J and A = J*J; checked variance law of Hutchinson on random matrices, 16.35 measured versus 16.51 predicted.
Hutch++ for curl-energy norms: apply deflation to J**T J (PSD) where the guarantee holds, error eps*tr with O(1/eps) products; the trace of J*J is not PSD so only the empirical benefit applies.
Complex-step curl: F(x+i*h*e_k) with h=1e-20 gives the k-th column of J to machine precision from the imaginary part; curl needs 3 complex evaluations (about 2 to 4 times the real cost each), no step-size tuning; fails with non-analytic operations (abs, max, comparisons, conjugation).
Jacobian colouring when the field depends on a stencil: curl of a discrete field on a grid has Jacobian bandwidth one stencil, a distance-2 colouring needs about 7 (central cross in 3D) colours per variable, so the curl of a PDE residual field costs about 21 JVPs instead of 3*N.
Taylor-mode higher curl: curl curl F = grad div F - Delta F needs second derivatives; Taylor jets of order 2 deliver all required second partials in one propagated truncated polynomial of cost about 6 times the function cost per direction; used for Maxwell curl-curl residuals in learned fields.

Noisy Data: Regularised And Filtered Curl:

Savitzky-Golay vorticity components: local polynomial degree k over 2m+1 points, first derivative weights w_j = 3*j/(m*(m+1)*(2*m+1)) for k=2 or 3, noise sigma*sqrt(3/(m*(m+1)*(2*m+1)))/h, for m=2 weights (-2,-1,0,1,2)/10 and noise gain 0.316*sigma/h; bias O((m*h)**k * f^(k+1)).
Optimal Savitzky-Golay window for vorticity: balance bias (m*h)**k*|f^(k+1)|/(k+1)! against noise sqrt(3)*sigma/(h*m**(3/2)); the minimiser m ~ (sigma/(h*|f^(k+1)|))**(2/(2*k+3)); choose by leave-one-out cross-validation with cost O(N*m).
Tikhonov differentiation of noisy velocity components: minimise ||A u - f||**2 + alpha*||L u||**2, alpha by discrepancy principle (residual = delta*sqrt(n)), L-curve or generalised cross-validation; error O(delta**(1/2)) for the first derivative if u'' is bounded (optimal order); cost O(N) with banded solves.
Total-variation regularised differentiation (Chartrand): minimise ||A u - f||**2 + alpha*TV(u) by lagged diffusivity or ADMM; preserves jumps in the derivative (vortex sheets, shear layers); 20 to 50 iterations of tridiagonal solves, staircase failure mode in smooth regions.
Kalman-RTS smoothing for vorticity along a line or trajectory: integrated random walk state (x, x'), process noise q and measurement noise sigma**2, the smoother equals a cubic smoothing spline with lambda = sigma**2/q; O(N) cost, irregular sampling allowed, derivative variance from the Riccati recursion.
Wavelet-thresholded curl: for each component compute a wavelet transform with more vanishing moments than the derivative order, soft-threshold at sigma*sqrt(2*ln N), differentiate in the wavelet basis; near-minimax rate N**(-(s-1)/(2*s+1)) for derivative estimation with smoothness s; O(N) cost.
Divergence-free pre-filtering before curl: noise of a measured incompressible field has a divergence part; project onto solenoidal fields (Helmholtz projection) before computing vorticity, which removes the irrotational noise fraction (about 1/3 of white noise variance in 3D, 1/2 in 2D) and leaves curl unchanged.
Gaussian-process curl for scattered noisy data: derivative covariance cov(F_i, dF_j/dx_k) = d k/dx_k; place a curl-free or div-free matrix kernel to encode the physics; posterior curl mean and variance exact from the kernel derivatives; cost O(N**3) or O(N*m**2) with inducing points.
Lanczos differentiation by integration: f'(0) ~ (3/(2*h**3))*integral_{-h}^{h} t*f(t) dt with error O(h**2) and exact for linear f; applied component-wise to get vorticity from line-averaged data; noise stable relative to the pointwise central difference because the kernel is an integral average.
Mollifier approach and weak curl: for fields with jumps the curl is a distribution (vortex sheet: n x [F]); evaluate the test integral of curl F . psi as the integral of F . curl psi + boundary terms, which converges at the quadrature order without differentiating the data.
Confidence checks on PIV vorticity: the random error of a central difference partial is sigma_u/(sqrt(2)*h), and the vorticity from two partials is sigma_u/h; report the signal-to-noise ratio |omega|*h/sigma_u and treat values below 3 as unreliable.

Constraints, Projections And Potentials For Curl:

Helmholtz projection by FFT: u_s = u_hat - k*(k.u_hat)/|k|**2; the curl is unchanged by the projection (curl grad = 0), the post-projection divergence is rounding (2.9e-14 on a 16 by 16 random field, checked); cost 2*d FFTs; the mean mode is untouched.
Curl-free projection: the irrotational part u_i = k*(k.u_hat)/|k|**2 equals the gradient of the solution of Delta phi = div u; subtracting it from u gives the solenoidal part with the same curl; on bounded domains the harmonic fields (kernel of curl and div with boundary conditions) add b_1 dimensions (first Betti number).
Vector potential from a given curl (A from omega): solve -Delta A = omega with div A = 0 for the Coulomb gauge; periodic boxes diagonal in Fourier space (A_hat = i k x omega_hat/|k|**2, cost 3 FFT pairs), bounded domains with tree-cotree gauge on edge elements to remove the null space of the curl-curl operator.
Biot-Savart reconstruction of velocity from vorticity: u(x) = (1/(4*pi))*integral omega(y) x (x-y)/|x-y|**3 dy; regularised kernel with core delta converges when delta = h**q, q<1 (Beale-Majda) with error O(delta**2)+O((h/delta)**m); cost with FMM O(N), treecode O(N log N); velocity is exactly div-free.
Vortex blob method: particles with circulation Gamma_j and core radius delta (Lamb-Oseen u_theta = Gamma/(2*pi*r)*(1-exp(-r**2/delta**2))); the vorticity field is a mollified sum with second order kernels; redistribute or remesh every few steps to keep overlap h/delta below 1; Lagrangian vortex-stretching term omega.grad u evaluated by the kernel gradient.
Fast multipole for Biot-Savart: p-term expansion with error about theta**(p+1) (theta about 0.5, p=8 gives 1e-3 to 1e-4); cost O(N); velocity from derivatives of a vector potential expansion is exactly div-free.
Divergence cleaning for vorticity fields: the vorticity of an incompressible flow must satisfy div omega = 0, but measured or evolved omega does not; project omega onto the solenoidal space by the same Helmholtz projection before vortex-stretching or Biot-Savart steps, otherwise vortex lines appear to start and end in the fluid.
Curl-free initialisation by potential: u = grad phi on a staggered grid with phi at nodes gives curl u = 0 to rounding by the discrete curl grad = 0; gradient on edges equals the potential difference between endpoints (Whitney 0-form to 1-form).
Constrained transport for the induction equation: the curl of the EMF on edges updates face fluxes of B; div B preserved to rounding; edge-averaged EMF from face Godunov fluxes (Gardiner-Stone) maintains the stability of upwind schemes, cost 12 edge EMFs per cell in 3D.
Gauge choice for A in numerical Maxwell: Coulomb gauge requires a Poisson solve per step; Lorenz gauge gives wave equations with no solve but couples to the scalar potential; temporal gauge (phi=0) needs a div-free correction for the divergence error; tree-cotree gauging on edge elements removes the null space for the static curl-curl system at small cost O(N).
Helmholtz-Hodge decomposition on bounded domains: u = grad D + curl R + h with natural boundary conditions (Bhatia et al); D from L D = div u with Neumann data, R from curl curl R = curl u with tangential constraints, harmonic remainder h by least squares; two Poisson solves at O(N) with multigrid.

Finite Element Curl Recovery And Error Control:

H(curl) commuting exactness: Nedelec elements of the first kind N_k satisfy curl N_k = RT_k exactly so the curl of the finite element field is the L2 projection-like exact image in the face space; no recovery is needed for the curl; see Spaces P_r Lambda^k And P_r^- Lambda^k (Arnold-Falk-Winther) in the discrete catalog.
Edge-element curl-curl eigenvalue problem spurious modes: nodal elements produce spurious eigenvalues; the Nedelec edge discretisation yields a kernel of dimension equal to the number of nodes minus components (gradients) and correct nonzero eigenvalues with order h**(2k) for k-th order elements on smooth problems (Boffi).
Nodal element Maxwell failure: with continuous nodal elements for the vector field, the curl-curl problem converges to a wrong limit on non-convex domains (singular fields lie outside H1); the penalty variant (grad div) converges only on convex domains; use Nedelec elements or weighted regularisation.
Superconvergent recovery of the curl for nodal elements: Zienkiewicz-Zhu patch recovery of partials of each component gives O(h**(p+1)) curl on regular meshes versus O(h**p) raw; fails near boundaries and on irregular meshes; the recovered curl is not exactly div-free.
Recovery of the field gradient and the curl from edge degrees of freedom: Whitney interpolation, curl = per-face circulation divided by area, constant on each simplex; averaging over patches gives a continuous approximation with O(h) pointwise error on irregular meshes.
Residual a posteriori curl estimator: eta_K**2 = h_K**2*||f - curl mu**(-1) curl u_h||**2 + h_K**2*||div(eps u_h)||**2 + sum_(faces) h_F*(||[mu**(-1) curl u_h x n]||**2 + ||[eps u_h . n]||**2) (Beck-Hiptmair-Hoppe-Wohlmuth), reliable and efficient up to constants; Dorfler marking theta about 0.5.
Equilibrated flux estimator for H(curl): construct a div-free flux in H(curl) from patchwise mixed problems giving a guaranteed (constant-free) upper bound (Braess-Schoberl for Maxwell); cost O(N) with small patches.
Domain decomposition for curl-curl (Hiptmair-Xu auxiliary space): solve in the edge space by Hiptmair smoother (Gauss-Seidel on edges plus gradient correction with nodal Poisson), condition number O(1) independent of h, cost O(N) per V-cycle; essential for the large kernel of curl.

Surfaces, Level Sets And Closest-Point Methods:

Surface curl by tangential projection: for a field F extended off the surface, the scalar surface curl is n.(curl F) computed from the tangential Jacobian P*grad F*P (P = I - n n**T), and the surface vector curl of a scalar psi is n x grad_Gamma psi, the surface gradient rotated by 90 degrees.
Stream function on a surface: tangent field u = n x grad_Gamma psi is exactly div_Gamma-free for any psi (surface identity div_Gamma (n x grad_Gamma psi) = 0), computed with the Laplace-Beltrami operator; the discrete version uses cotangent weights and holds to rounding on triangle meshes by DEC duality.
Closest point method for curl on surfaces: extend the data constantly along the normal by F(cp(x)), evaluate finite differences on a Cartesian band of half-width of order (p+2)*h*sqrt(d)/2 for Lagrange interpolation degree p, high-order accuracy; vector fields require rotation of components at the closest point.
Level-set curl and circulation: with signed distance phi, projection P = I - n n**T, evaluate surface circulation integrals by Heaviside-smoothed delta on the band; error O(h**2) for smooth surfaces away from the medial axis, degrading below curvature radius 2h.
Surface finite element curl: tangential Raviart-Thomas or Nedelec elements by Piola transform on flat triangulations of the surface; geometric consistency error O(h**2); the surface Hodge-Laplace problem solved with the mixed form retains the exactness div_Gamma curl_Gamma = 0.
Discrete exterior calculus curl on a triangle mesh: scalar curl at a vertex = dual boundary of the dual edge circulation divided by dual area; circulation along primal edges obeys Stokes exactly for any triangulation, convergence only on regular or Delaunay-like meshes; see Hodge Star, Codifferential And Laplace-de Rham Operator and Convergence Results, Obstructions And Counterexamples in the discrete catalog.
Vector spherical harmonics curl on the sphere: decompose F = grad_S Phi + n x grad_S Psi, curl_S F = -Delta_S Psi; spectral accuracy in degree L with transform cost O(L**3) and the double Fourier sphere method avoids polar singular terms.

Lagrangian Coherent Structures, Particle And Vortex Diagnostics:

Vortex identification from the velocity gradient tensor: Q = (||W||_F**2 - ||S||_F**2)/2 > 0 (Hunt), lambda_2 < 0 (Jeong-Hussain) for the second eigenvalue of S**2 + W**2, swirling strength lambda_ci from the complex eigenvalue pair of J (Zhou-Adrian-Balachandar), and the Omega ratio ||W||**2/(||W||**2+||S||**2+eps) with a small regulariser eps; all from the 9 partials, one Jacobian pass.
Finite-time Lyapunov exponent from the flow map: FTLE(x0,T) = (1/|T|)*ln(sqrt(lambda_max(C))) with C = (dphi/dx0)**T (dphi/dx0), derivative of the flow map by central differences on an auxiliary grid of spacing delta (error O(delta**2) plus the integrator error of order p) or by integrating the variational equations; ridges mark transport barriers.
Variational equation for the flow-map gradient: d(Dphi)/dt = J(x(t))*Dphi with J = grad F, integrated together with the trajectory (state augmentation with 9 more equations in 3D), accurate to the integrator order and free of auxiliary-grid truncation; exponential growth bound exp(lambda_max*T) governs the required relative tolerance.
Lagrangian-averaged vorticity deviation (LAVD): LAVD(x0) = integral over time of |omega(x(t),t) - mean omega| dt; computed along trajectories with the vorticity from AD or the grid curl; rotationally coherent vortex boundaries are closed level curves of LAVD (Haller et al), objective (frame-invariant).
Lagrangian descriptors: M(x0) = integral of |dx/dt| dt along trajectories; singular features coincide with invariant manifolds; needs no flow-map gradient (no curl of velocity), cost one trajectory per point and a bounded integrand length.
Vorticity transport along Lagrangian paths (Cauchy): omega(x(t),t) = Dphi(x0)*omega_0/rho-ratio in incompressible flow, so vorticity follows from the flow-map gradient without differencing the velocity data; the dominant error is the interpolation of the flow map.
Kelvin circulation checks: circulation around a material loop is constant in inviscid barotropic flow; use it as an invariant monitor for any curl computation with relative drift below 1e-4 over the run for second order vortex methods.

Diagnostics, Error Laws And Failure Modes:

Test of curl grad = 0: compute curl(grad phi) for random phi; the staggered edge operators give 1e-16, collocated central stencils give 0 only on uniform periodic grids, curvilinear grids give O(h**2) unless covariant edge components are used.
Test of div curl = 0 as a global diagnostic: random A, compute div(curl A); mimetic operators give rounding, so any residual above 1e-13 flags a metric or boundary closure inconsistency.
Stokes closure test: for random loops compare the circulation integral of F with the surface integral of the computed curl; the relative defect measures the curl error; for a second-order scheme it behaves like (h/L)**2, for the Yee-type staggered form it is zero to rounding by construction.
Richardson order estimate for the curl: p ~ log2(e_h/e_(h/2)) and extrapolated curl c_h + (c_h-c_(2h))/(2**p-1); the grid convergence index with safety factor 1.25 on three grids gives a bound; if the observed order is below the nominal order by more than 0.3, suspect a boundary closure, interface or singularity.
Under-resolution error of the central curl for a mode sin(k*x): relative error (k*h)**2/6 so 1 percent at 10 points per wavelength, 50 percent near 3.5 points per wavelength, whereas the spectral and Lele sixth-order schemes give about 1e-4 and 1e-3 respectively at 10 points per wavelength.
Modified wavenumber table: central k_eff*h = sin(k*h), staggered 2*sin(k*h/2), fourth-order central (4/3)*sin(k*h) - (1/6)*sin(2*k*h), Lele sixth-order Pade (a*sin(k*h) + (b/2)*sin(2*k*h))/(1 + 2*alpha*cos(k*h)); see Fourier Symbols And Modified Wavenumbers Of Grid Operators in the discrete catalog.
Singular fields and the curl: a point vortex u = Gamma/(2*pi*r)*e_theta has curl zero away from the origin and a delta distribution Gamma*delta(x) at it; any grid curl converges there only weakly (circulation around the cell is exact, the pointwise value diverges like 1/h**2); use circulation and regularised blobs.
Two-method comparison rule: compare the spectral or AD curl with the circulation-based curl on the same data; disagreement above the cheaper method's truncation estimate flags under-resolution, aliasing or a discontinuity; equality within that estimate is the acceptance test.
Interval certification of a curl-free claim: evaluate curl F on interval boxes with a second-order Taylor model, bound the Lipschitz remainder; cost grows exponentially in dimension; use rational arithmetic at test points to certify exactly polynomial fields.
Tolerance ladder for the curl fallback: AD or symbolic if F is code, staggered or compact grid curl if sampled and smooth, circulation or Savitzky-Golay estimates if noisy, Stokes-loop forms if discontinuous, then verify by the Stokes closure and curl grad = 0 tests above and by the two-method comparison.

Electromagnetic, Maxwell And Magnetohydrodynamic Curl Uses:

Discontinuous Galerkin Maxwell curl: nodal or modal basis degree p with upwind numerical flux on the tangential jumps, convergence O(h**(p+1/2)) on general meshes and O(h**(p+1)) on suitable meshes, cost per element O(p**d) per derivative with sum factorisation, explicit time step dt ~ h/(p**2*c) with low-storage Runge-Kutta; spurious modes absent for upwind fluxes.
Perfectly matched layer and curl in unbounded domains: complex coordinate stretching makes the curl operators anisotropic complex, damping outgoing waves with reflection about exp(-2*k*integral sigma dx/c) for continuous profiles and discretisation reflection for jump profiles that controls the practical thickness (10 to 20 cells with polynomial grading of order 2 to 3).
Conformal FDTD (Dey-Mittra, Yu-Mittra): modify the edge lengths and face areas of cut cells in the Yee update, curl circulation divided by the cut area, restoring second-order accuracy at curved perfect conductors; the stable time step shrinks with the smallest cut area, repaired by the enlarged-cell technique.
Curl-curl eigenproblem with edge elements: nonzero eigenvalues converge as h**(2k) for degree k Nedelec elements on smooth problems with a kernel of gradients of nodal dimension; shift-invert Lanczos in the complement of the gradient kernel (after Helmholtz projection) removes the spurious zero cluster.
Curl-curl solver with Krylov methods: the singular curl-curl system (kernel = gradients) is solvable by CG when the right-hand side is divergence-free; the auxiliary-space Hiptmair-Xu preconditioner gives mesh-independent iteration counts (about 15 to 30 for a 1e-8 residual); the time-harmonic form has an indefinite shifted operator needing GMRES or sweeping preconditioners.
Biot-Savart field of a current: B(x) = (mu0/(4*pi))*integral J(y) x (x-y)/|x-y|**3 dV; for line currents exact segment formulas apply (finite straight segment closed form) with cost O(N); for volumetric currents quadrature of order q with Duffy transformation for near-singular points; FMM O(N) for large coil sets.
Computing B from a vector potential on edges: B = curl A through face circulation gives div B = 0 to rounding; A from the magnetostatic curl-curl problem with Coulomb gauge via tree-cotree or penalty; the total field error is O(h**k) for degree-k edge elements.
Force-free field extrapolation from boundary magnetograms (nonlinear force-free field): the curl B = alpha*B, B.grad alpha = 0 problem is solved by optimisation (Wheatland-Sturrock-Roumeliotis), Grad-Rubin iteration or magnetofrictional relaxation; constants: convergence is first order in iteration, loss function L = integral (|curl B x B|**2 + |div B|**2)/B**2 dV measures the violation.
Linear force-free field by Fourier series (Chiu-Hilton, alpha constant): curl B = alpha*B solved mode by mode with the dispersion constraint k**2 > alpha**2 on the lower boundary data, cost O(N log N) and truncation at the data resolution; fails for non-constant alpha.
Spectral MHD vorticity-current form: evolve the vorticity omega = curl u and the current J = curl B in a periodic box with spectral curl, the Elsasser variables z+- = u +- B with nonlinear terms computed with 3/2 dealiasing; solenoidality preserved to rounding because the curl of an arbitrary field is exactly div-free in Fourier space.
Magnetic helicity numerics: H = integral A.B dV depends on the gauge for open domains; on periodic boxes it equals sum over k of (A_hat.conj(B_hat)) with A_hat = i k x B_hat/|k|**2 and is conserved by the ideal flow to the time-stepping error; compute with the Coulomb-gauge A from the Fourier relation, accurate to rounding.
Maxwell curl charge conservation and Gauss law: with staggered Yee updates div B is preserved to rounding and div E - rho/eps0 is preserved when the current satisfies the discrete continuity (Esirkepov); otherwise the Marder correction diffuses the Gauss error with coefficient d and d*dt <= h**2/(2*dim) for explicit stability.
Absorbing boundaries via first-order Mur or Higdon operators: use only as a cheap fallback (reflection about 1e-2 at normal incidence for Mur first order, 1e-3 for second order) before choosing the PML.
Dispersion error of the Yee curl on an axis: in one dimension at the magic time step c*dt = h the scheme is exact (phase speed ratio 1); for a general Courant number S = c*dt/h the phase speed ratio is (2/(S*k*h))*asin(S*sin(k*h/2)) = 1 - (1-S**2)*(k*h)**2/24 + O((k*h)**4), a 1.2 percent error at 10 points per wavelength for S = 0.5.

Vorticity Form, Fluid And Transport Applications Of The Curl:

Vorticity-stream function formulation in 2D: omega = -Delta psi, u = (psi_y, -psi_x), advance omega by the Arakawa Jacobian (conserves energy and enstrophy for the semi-discrete system) with a Poisson solve each step by FFT or multigrid in O(N log N) or O(N); boundary vorticity from Thom or Woods formula with first or second order accuracy and a known boundary-layer error.
Vorticity from velocity on non-periodic walls: second order one-sided differences or the Woods boundary formula omega_w = -2*(psi_1 - psi_w)/h**2 - (2/h)*U_wall (first-order Thom has error O(h)); wall vorticity noise from a velocity noise sigma scales as sigma/h and dominates the wall-shear estimate.
Vector potential and stream function for flux conservation: in 3D incompressible flow use the vector potential formulation (A, omega) with periodic Fourier solution A_hat = i k x omega_hat/|k|**2, avoiding the pressure; cost 3 FFT pairs for A and 3 for omega, with exact solenoidality.
Vortex-stretching term omega.grad u: in the Jacobian J, the stretching vector is J omega, computed with the same Jacobian pass as the vorticity; conservative forms (curl(u x omega) with the 3/2 rule) are preferred in spectral codes, giving energy-conservation errors of rounding order for the semi-discrete system when written in rotational form.
Enstrophy and helicity density from data: enstrophy |omega|**2/2 (from the antisymmetric part) and helicity u.omega are quadratic in the curl; white noise of standard deviation sigma adds a bias to the enstrophy |omega|**2/2 of 3*sigma**2/(2*h**2) for central differences in 3D (each curl component has variance sigma**2/h**2 and the half sum over three components); subtract this noise floor estimated from the spectrum tail or use a filtered curl.
Vorticity from scattered particle velocities (Lagrangian particle tracking): least-squares local polynomial on a neighbour set of at least 10 points in 3D for a linear model (4 unknowns per component), vorticity noise sigma/(h*sqrt(n)) with n neighbours; use the Voronoi or ensemble-weighted (binning) estimator with the number of tracks per bin above 30.
Fluid circulation and Kelvin theorem check: circulation along material loops of tracked particles is invariant in inviscid barotropic flow; its drift measures the curl error of the interpolation and the temporal truncation, a robust global diagnostic of any vorticity reconstruction.
Vortex sheet and vortex filament regularisation: the curl of a delta-supported vorticity is singular; Krasny desingularisation with delta**2 inside the Biot-Savart kernel regularises the Kelvin-Helmholtz roll-up with accuracy limited by the noise level and the particle spacing; the filament method uses the local induction approximation plus the cut-off length a (Rosenhead-Moore).
Potential flow and Helmholtz fallback: if curl u is negligible (measured noise-limited), reconstruct u = grad phi by Poisson with Neumann data; the correction from the curl-free assumption is assessed through the residual ||u - grad phi||/||u|| compared with the vorticity noise estimate.
Rigid rotation and shear separation: in a 2D measured field decompose the local Jacobian into rotation W (vorticity/2) and strain S; if |W|**2 > ||S||**2 the point is vortical (Q > 0); the local rotation rate estimate has error sigma/(2*h) with central differences, and Savitzky-Golay windows with m=2 reduce the noise by the factor sqrt(0.1)/sqrt(0.5) = 0.45.
Material derivative of the vorticity from tracks: along trajectories Dw/Dt = J w + nu*Laplace w; the stretching J w follows from AD or the flow-map gradient; check the vorticity balance residual against the viscous term to validate the reconstructed vorticity field.

Surface, Potential And Numerical Failure Modes Of The Curl:

Curl of a non-conservative field and the existence of a potential: a field with curl F = 0 on a multiply connected domain may still have nonzero circulation around holes (first Betti number b_1); numerical test: circulation around the generating loops, compute with Stokes edge sums; zero gives an exact potential on the domain.
Poincare lemma failure with holes: a potential exists on a simply connected region only; the harmonic fields (curl = 0, div = 0 with boundary conditions) number b_1 in 2D and 3D domains and must be computed (basis by solving a Laplace problem with cut jumps) and removed or added explicitly; see Edge Flows, Curl And Helmholtz Decomposition On Clique Complexes in the discrete catalog.
Hodge decomposition cost: for a mesh with N unknowns, two Poisson-type solves (nodal Laplacian and edge or dual Laplacian) cost O(N) with algebraic multigrid and the harmonic part costs b_1 more solves (a handful for typical meshes).
Boundary condition choice of the potential-based curl-free projection: Neumann for the scalar potential gives a field with prescribed normal component, Dirichlet gives prescribed tangential fields; mixing them gives the wrong solution of the Hodge problem; apply the pair appropriate for the relative-cohomology question.
Aliasing of vorticity in under-sampled spatial fields: vorticity peaks narrower than 2 grid cells are lost or underestimated by the central difference by the factor sin(k*h)/(k*h) (0.64 at k*h = pi/2, 0.0 at k*h = pi) and the spectral version loses the mode entirely beyond Nyquist.
Directional bias of the curl stencil on skewed meshes: the unweighted least-squares curl on a stencil with anisotropic neighbour distribution has a bias proportional to the stencil anisotropy; use the weighted LS with w_j = 1/|dx_j|**2 and the stencil radius tied to the smallest eigenvalue of the 3 by 3 moment matrix.
Non-orthogonal grid cross-derivative terms: the curl on a skewed Cartesian-like grid gets cross-derivative contributions; the covariant-edge-based circulation form avoids them and gives the same exact identities (curl grad = 0) independent of the skewness angle.
Singular-point diagnosis from the discrete curl: concentrated vorticity (point vortex, line source) appears as a 1/h**2 peak in the nodal curl of the discrete field; check the total circulation Gamma by the loop sum, which converges exactly while the peak amplitude does not, and decide whether a regularised blob is appropriate.
Low-rank structure of the vorticity Jacobian: for a vector field with low-rank structure (few dominant modes), compress the Jacobian by randomised SVD with q oversampling and compute vorticity as the antisymmetric part of the low-rank factor product at cost O(N*k) instead of O(N*d); accuracy governed by the tail singular value.
Inverse problem for the field from curl data (inverse curl): u = curl^-1 omega unique up to a gradient and harmonic part; the least-squares solution has condition number growing as 1/h for the nodal Laplacian and 1/h**2 for the edge system; solved with multigrid or Fourier methods and checked by the residual of curl u - omega.

Additional Curl Estimators And Structured Cases:

Curl from the divergence of a rotated field in 2D: the scalar curl of (u,v) equals the divergence of (v,-u), so any divergence routine (FV, spectral, SBP, Hutchinson) applies after a 90 degree rotation of components; the identity is exact for the discrete staggered operators when the rotated components live on the dual edges.
Curl of an axisymmetric field in cylindrical components: curl F = (-dF_theta/dz, written completely as (-dF_theta/dz) e_r + (dF_r/dz - dF_z/dr) e_theta + (1/r)*(d(r*F_theta)/dr - dF_r/dtheta) e_z, and for axisymmetry dF/dtheta = 0 so the third term is (1/r)*d(r*F_theta)/dr; evaluate with r on a half-shifted grid to avoid r = 0.
Helical or Beltrami field generation: curl u = lambda*u fields are built from Fourier modes with helical basis h_pm(k) = e_1 +- i*e_2 (eigenvalue +-|k| of curl), exact eigenfunctions of the discrete spectral curl, used for helicity-controlled initial conditions in turbulence codes.
Chebyshev-Fourier curl for a channel or pipe: Fourier in the periodic directions, Chebyshev in the wall-normal direction; cost O(N**3 log N) in 3D and Chebyshev matrix error N**2*eps at the walls; one-sided boundary derivatives become exact conditions on the polynomial interpolant.
Complex-step limits for the curl: the complex-step Jacobian has no subtractive cancellation, error of about eps relative, but the step must satisfy h*|F'''|/|F'| below 1e-3 in the Taylor remainder h**2*F'''/6 which is satisfied by h = 1e-20 for any double precision data of order 1.
Implicit function differentiation of a field defined by a solver (PDE-defined F(x) = G(x, y*(x)) with y* the solution of R(x,y)=0): J = G_x - G_y R_y**(-1) R_x gives curl and divergence with one adjoint or tangent solve per row of J (three in 3D); cost 3 linear solves with the already factored R_y.
Adjoint curl for field-valued quantities: for a scalar functional the gradient costs 1 adjoint solve, but the curl of a computed vector field needs 3 tangent (forward) solves or 3 adjoint solves with seeds e_k; choose the cheaper by comparing the number of outputs and the factorisation reuse.
Sampling-theory limit for vorticity: a field band-limited to k_max is represented exactly by N >= 2*k_max*L/(2*pi) samples per direction; below that the curl has aliasing errors that cannot be repaired by any filter; test by comparing results at N and 3N/2 (relative change above 1e-3 flags the limit).
