Scope: Partial difference equations on lattices and finite grids: discrete Laplace, Poisson, Helmholtz, heat, wave, advection, diffusion-reaction, Schroedinger and Klein-Gordon equations on Z**d and on rectangles with Dirichlet, Neumann, periodic, antiperiodic and mixed conditions (stencils, exact eigenfunctions and eigenvalues, sine/cosine/Fourier diagonalisation, determinants, exact inverses, spanning-tree counts); lattice Green functions and heat kernels (1D, 2D with Bessel I_n and complete elliptic integral forms, 3D Watson integrals, triangular, honeycomb, cubic lattices, return probabilities and Polya numbers, asymptotics); discrete harmonic functions, maximum principles, Harnack and Liouville theorems, discrete potential theory (hitting probabilities, capacity, potential kernel, effective resistance with exact values), the random-walk correspondence; separation of variables and eigenfunction expansions on named domains; finite-difference schemes for PDE (consistency, truncation error, Lax equivalence, von Neumann amplification factors and exact stability regions for FTCS, upwind, Lax-Friedrichs, Lax-Wendroff, Beam-Warming, leapfrog, Crank-Nicolson, DuFort-Frankel, ADI, Richardson, box and other schemes, modified equations, numerical dispersion and dissipation, GKS and energy stability, summation by parts, conservation, monotone schemes, Godunov barrier, TVD limiters); iterative solvers and multigrid for lattice problems (Jacobi, Gauss-Seidel, SOR, local Fourier analysis); discrete Burgers, KdV, sine-Gordon, Toda, Volterra, Ablowitz-Ladik and other discrete integrable lattices with conserved quantities and solitons; lattice-gas and lattice Boltzmann definitions and moments; and a fallback part of advanced fast-solver, multigrid, Krylov, compact/WENO, spectral, exponential-integrator, splitting, lattice Boltzmann, asymptotic and Monte-Carlo methods.

==================== DISCRETE OPERATORS, STENCILS AND EXACT SPECTRA ====================

Operator Definitions and Conventions:
Discrete Laplacian on h Z**d: (Delta_h u)(x) -> h**(-2) * sum_(i=1..d) (u(x + h*e_i) + u(x - h*e_i) - 2*u(x)) (2d+1 point star; order 2; Delta_h = sum of second central differences delta_i**2 / h**2)
Fourier Symbol of the Lattice Laplacian: Delta_h e**(i*k.x) -> -(4/h**2) * sum_(i=1..d) sin(h*k_i/2)**2 * e**(i*k.x) (k in the Brillouin zone [-pi/h, pi/h]**d; every plane wave is an exact eigenfunction)
Graph Laplacian Sign Convention: L = D - A (positive semidefinite, L = -Delta_h*h**2 on Z**d with unit weights); Delta_graph = A - D = -L; the random-walk generator is P - I = -D**(-1)*L (see graph-signal catalog for the spectral theory)
Weighted Laplacian on a Network: (L u)(x) -> sum_(y ~ x) c(x,y)*(u(x) - u(y)) with symmetric conductances c(x,y) = c(y,x) > 0; quadratic form <u, L u> = (1/2) sum_(x,y) c(x,y)*(u(x) - u(y))**2
Discrete Green First Identity: sum_(x in V) v(x)*(L u)(x) -> (1/2) sum_(x,y) c(x,y)*(u(x) - u(y))*(v(x) - v(y)) (finite graph; symmetric form, so L is self-adjoint with <u, L u> >= 0)
Discrete Green Second Identity: sum_(x in V) (v*(L u) - u*(L v))(x) -> 0 on a finite graph without boundary; with a boundary set the sum over interior nodes equals the sum of normal-flux differences across boundary edges
Dirichlet Problem Matrix: for u = g on the boundary B and (Delta_h u) = f on interior I, the interior matrix is L_II (principal submatrix of L); L_II is an irreducibly diagonally dominant symmetric M-matrix when the graph is connected and B is nonempty, hence invertible with entrywise positive inverse
Neumann and Periodic Singularity: L1 = 0 so pure Neumann or periodic Poisson problems L u = f are solvable iff sum_x f(x) = 0 (compatibility); the solution is unique up to an additive constant
Discrete Poisson Equation: -Delta_h u = f on the interior with u = 0 outside, 5-point star in 2D, h**2*f on the right side after scaling; error u_h - u = O(h**2) when u is in C**4 (maximum norm, Dirichlet, by the discrete maximum principle)
Discrete Helmholtz Equation: (Delta_h + k**2) u = f; on Z**d plane waves exist iff (4/h**2)*sum_(i) sin(h*k_i/2)**2 = k**2 (numerical dispersion, pollution: phase error grows like k**3 h**2 L)
Discrete Heat Equation: du_x/dt = (Delta_h u)(x) on h Z**d (semi-discrete); solution u(t) = e**(t*Delta_h) u(0), a continuous-time simple random walk with total jump rate 2d/h**2 (kernel in the heat kernels chapter); stable, positivity preserving and l**1 and l**infinity contractive
Discrete Wave Equation (Semi-Discrete): d**2 u_x/dt**2 = c**2 (Delta_h u)(x); dispersion relation omega(k) = (2*c/h)*sqrt(sum_i sin(h*k_i/2)**2) (d = 1: omega = (2c/h)*\|sin(h*k/2)\|), group velocity c*cos(h*k/2) in 1D
Discrete Klein-Gordon Equation: d**2 u_x/dt**2 = c**2 (Delta_h u)(x) - m**2 u_x; dispersion omega(k)**2 = m**2 + (4*c**2/h**2) sum_i sin(h*k_i/2)**2; gap omega >= m
Discrete Schroedinger Equation: i*du_x/dt = -(Delta_h u)(x) + V(x)*u_x on h Z**d; free dispersion E(k) = (4/h**2) sum_i sin(h*k_i/2)**2 in [0, 4d/h**2] with E = \|k\|**2 + O(h**2 \|k\|**4) near k = 0; evolution is unitary on l**2 (Delta_h is bounded self-adjoint)
Discrete Advection Equation (Semi-Discrete): du_x/dt + a*(u_x - u_(x-h))/h = 0 (upwind, a > 0): dispersion omega(k) = (a/h)*(sin(k*h) - i*(1 - cos(k*h))), damping rate (a/h)*(1 - cos(k*h)) = 2a*sin(k*h/2)**2/h
Discrete Diffusion-Reaction Equation: du_x/dt = D*(Delta_h u)(x) + f(u_x) (e.g. Fisher-KPP f = r*u*(1 - u), discrete front speed c_h(r,D) >= 2*sqrt(r*D) for the linearisation on h Z in the pulled regime; speed approaches 2*sqrt(r*D) as h -> 0)
Mehrstellen Principle: a compact stencil L_h u = R_h f with right-side averaging R_h f = f + (h**2/12)*Delta_h f gives order 4 for -Delta u = f with the 9-point (2D) or 19-point (3D) operators
Symbol of a General Constant-Coefficient Stencil: for (L_h u)(x) = sum_(m in S) w_m u(x + m*h) the plane wave e**(i*k.x) is an eigenfunction with eigenvalue sum_(m in S) w_m e**(i*h*m.k); real-symmetric stencils give real symbols
Order of a Stencil by Symbol: L_h approximates the operator with symbol p(k) to order r iff symbol(L_h)(k) - p(k) = O(h**r) as h*k -> 0 (consistency in Fourier space)

Standard Stencils and Their Truncation Errors:

| stencil | statement (verified numerically) |
|---|---|
| **Laplacian stencils** | |
| 2D 5-point star | (u_(i+1,j) + u_(i-1,j) + u_(i,j+1) + u_(i,j-1) - 4u_(ij))/h**2 = Delta u + (h**2/12)(u_xxxx + u_yyyy) + O(h**4) |
| 2D 9-point compact (Mehrstellen) | (4*(4 nearest neighbours) + (4 diagonal neighbours) - 20*u)/(6h**2) = Delta u + (h**2/12) Delta**2 u + O(h**4); isotropic to order h**2 |
| 2D 9-point symbol | -(4/h**2)(sin(a/2)**2 + sin(b/2)**2) + (8/(3*h**2)) sin(a/2)**2 sin(b/2)**2 with a = h*k_x, b = h*k_y (checked against the cos form (-20 + 8cos a + 8cos b + 4cos a cos b)/(6h**2)) |
| 2D 9-point with Mehrstellen right side | L_9 u = f + (h**2/12) Delta_h f (f = -Delta u) gives truncation O(h**4) |
| 3D 7-point star | (sum of 6 neighbours - 6u)/h**2 = Delta u + (h**2/12)(u_xxxx + u_yyyy + u_zzzz) + O(h**4) |
| 3D 19-point Mehrstellen | lambda_max = 16/3, r_max = 3/8, nu_max = sqrt(3)/2 (the same value as the 2D 9-point operator; scanned) |
| Triangular lattice (6 neighbours at 60 degrees) | (2/(3h**2)) * (sum of 6 neighbours - 6u) = Delta u + O(h**2); symbol (2/(3h**2))(-6 + 2*(cos k1 + cos k2 + cos(k1 + k2))) in the oblique basis |
| **Higher-order operators** | |
| 1D biharmonic 5-point | (u_(i+2) - 4u_(i+1) + 6u_i - 4u_(i-1) + u_(i-2))/h**4 = u'''' + (h**2/6) u^(6) + O(h**4) |
| 2D biharmonic 13-point | (20u - 8*(4 nn) + 2*(4 diagonal) + (4 at distance 2 on axes))/h**4 = Delta**2 u + O(h**2); symbol (4/h**2)**2 (sin(a/2)**2 + sin(b/2)**2)**2 (equals Delta_h**2) |
| Delta_h**2 versus 13-point | the 13-point stencil is exactly the square of the 5-point operator (centre 20, nn -8, diagonal 2, distance-2 axial 1) |
| Biharmonic Dirichlet boundary | clamped plate: u = u_n = 0 handled with a ghost value u_(ghost) = u_(interior mirror); simply supported: u = Delta u = 0 gives the product of two Dirichlet Poisson solves |

Exact Spectra of Tridiagonal and Band Matrices (verified by residual):

| matrix | eigenvalues, eigenvectors, determinant |
|---|---|
| **Tridiagonal Toeplitz** | |
| tridiag(b, a, c) of order n (b = subdiagonal, c = superdiagonal), bc > 0 | lambda_k = a + 2*sqrt(b*c)*cos(k*pi/(n + 1)), k = 1..n; v_k(j) = (b/c)**(j/2) sin(j*k*pi/(n + 1)) |
| tridiag(b, a, c), bc < 0 | lambda_k = a + 2*i*sqrt(-b*c)*cos(k*pi/(n + 1)): eigenvalues on the vertical line Re = a; matrix is non-normal in general when b != c |
| determinant of tridiag(b, a, c) | D_n = (r_1**(n+1) - r_2**(n+1))/(r_1 - r_2), r_(1,2) roots of r**2 - a*r + b*c = 0 (a**2 != 4bc); D_n = (n + 1)*(a/2)**n when a**2 = 4bc |
| characteristic polynomial of T_N = tridiag(-1,2,-1) | det(x*I - T_N) = U_N((x - 2)/2) with U_N the Chebyshev polynomial of the second kind |
| **1D second difference T_N = tridiag(-1, 2, -1), N interior nodes** | |
| Dirichlet-Dirichlet eigenvalues | lambda_k = 2 - 2*cos(k*pi/(N+1)) = 4*sin(k*pi/(2*(N+1)))**2, k = 1..N, simple, in (0, 4) |
| Dirichlet-Dirichlet eigenvectors | v_k(j) = sin(j*k*pi/(N+1)); orthogonal; normalised sqrt(2/(N+1))*sin(j*k*pi/(N+1)) (DST-I matrix, orthogonal and involutory) |
| Dirichlet-Dirichlet determinant | det T_N = N + 1 |
| Dirichlet-Dirichlet inverse (exact) | (T_N**(-1))_(ij) = min(i,j)*(N + 1 - max(i,j))/(N + 1) (discrete Green function of -d**2/dx**2 on [0,1] with h = 1/(N+1)) |
| trace and total sum of the inverse | trace T_N**(-1) = N*(N + 2)/6; sum_(i,j) (T_N**(-1))_(ij) = N*(N + 1)*(N + 2)/12 |
| extreme eigenvalues and condition number | lambda_min = 4*sin(pi/(2*(N+1)))**2 ~ (pi/(N+1))**2, lambda_max = 4*cos(pi/(2*(N+1)))**2, cond_2 = cot(pi/(2*(N+1)))**2 ~ 4*(N+1)**2/pi**2 |
| trace and Frobenius norm | trace T_N = 2N; sum_(i,j) (T_N)_(ij)**2 = 6N - 2 = sum_k lambda_k**2 |
| Dirichlet-Neumann (u_0 = 0, ghost u_(N+1) = u_N: last diagonal entry 1) | lambda_k = 4*sin((2k - 1)*pi/(2*(2N + 1)))**2, k = 1..N; v_k(j) = sin(j*(2k - 1)*pi/(2N + 1)); det = 1; inverse entries min(i,j) |
| Neumann-Neumann cell-centred (diagonal 1,2,...,2,1) | lambda_k = 4*sin(k*pi/(2N))**2, k = 0..N-1; v_k(j) = cos(k*pi*(j - 1/2)/N); the DCT-II basis; lambda_0 = 0 with constant vector; eigenvalues are those of the path-graph Laplacian |
| Neumann-Neumann vertex-centred (nodes 0..N, end rows 2u_0 - 2u_1) | lambda_k = 4*sin(k*pi/(2N))**2, k = 0..N; v_k(j) = cos(j*k*pi/N); matrix not symmetric, symmetrised by weights 1/2 at the end nodes (DCT-I) |
| Periodic (circulant), N nodes | lambda_k = 2 - 2*cos(2*pi*k/N), k = 0..N-1; v_k(j) = e**(2*pi*i*j*k/N); lambda_k = lambda_(N-k) (double) for 0 < k < N/2; det = 0 |
| Antiperiodic (u_N = -u_0), N nodes | lambda_k = 2 - 2*cos((2k + 1)*pi/N), k = 0..N-1; v_k(j) = cos((2k + 1)*pi*j/N) and sin; eigenvalues double except possibly the middle one |
| Discrete Fourier matrix diagonalises the circulant | F*C*F**(-1) = diag(hat c_k) with hat c_k = sum_j c_j e**(-2*pi*i*j*k/N); cost O(N log N) per application (FFT) |
| Tridiagonal solve | Thomas algorithm (LU without pivoting): O(N) operations and storage; stable for diagonally dominant matrices such as tridiag(-1,2,-1) with Dirichlet ends |

Two- and Three-Dimensional Product Domains (Kronecker structure):

| domain, operator | exact eigenvalues, eigenvectors and invariants |
|---|---|
| **Rectangle Dirichlet** | |
| M x N interior points, 5-point, matrix I (x) T_N + T_M (x) I | lambda_(jk) = 4*sin(j*pi/(2*(M+1)))**2 + 4*sin(k*pi/(2*(N+1)))**2, j = 1..M, k = 1..N; v_(jk)(a,b) = sin(a*j*pi/(M+1)) sin(b*k*pi/(N+1)) |
| determinant equals spanning-tree count | det(I (x) T_N + T_M (x) I) = number of spanning trees of the (M+1) x (N+1) grid graph: 4, 15, 56 (M = 1), 192, 2415 (M = 2), 100352 (M = N = 3), 557568000 (M = N = 4) |
| square M = N | lambda_(jk) = lambda_(kj): eigenvalues with j != k have multiplicity >= 2; extreme values 8*sin(pi/(2*(N+1)))**2 and 8*cos(pi/(2*(N+1)))**2; cond_2 = cot(pi/(2*(N+1)))**2 (same as 1D) |
| 2D Dirichlet Green function | G = (I (x) T_N + T_M (x) I)**(-1): G((a,b),(a',b')) = (4/((M+1)*(N+1))) sum_(j=1..M) sum_(k=1..N) sin(a*j*pi/(M+1)) sin(a'*j*pi/(M+1)) sin(b*k*pi/(N+1)) sin(b'*k*pi/(N+1))/lambda_(jk) (exact double sine sum, cost O(MN) per entry, O(MN log) per column by DST) |
| 2D 9-point Mehrstellen operator on the same rectangle | same eigenvectors, lambda_(jk) = (4/h**2)(sa**2 + sb**2) - (8/(3*h**2)) sa**2 sb**2 with sa = sin(j*pi/(2*(M+1))), sb = sin(k*pi/(2*(N+1))) |
| Kronecker sum / product spectra | spec(A (+) B) = {lambda_i(A) + mu_j(B)} for A (x) I + I (x) B; spec(A (x) B) = {lambda_i*mu_j}; common eigenvectors v_i (x) w_j (diagonalisable factors) |
| **Rectangle Neumann, periodic, mixed** | |
| Neumann cell-centred M x N | lambda_(jk) = 4*sin(j*pi/(2M))**2 + 4*sin(k*pi/(2N))**2, j = 0..M-1, k = 0..N-1; vectors cos(j*pi*(a - 1/2)/M) cos(k*pi*(b - 1/2)/N) (2D DCT-II) |
| doubly periodic torus M x N | lambda_(jk) = 4*sin(j*pi/M)**2 + 4*sin(k*pi/N)**2, j = 0..M-1, k = 0..N-1; vectors e**(2*pi*i*(a*j/M + b*k/N)) (2D DFT); kernel = constants |
| Dirichlet in x, periodic in y | lambda_(jk) = 4*sin(j*pi/(2*(M+1)))**2 + 4*sin(k*pi/N)**2, vectors sin(a*j*pi/(M+1)) e**(2*pi*i*b*k/N) |
| Dirichlet in x, Neumann cell-centred in y | lambda_(jk) = 4*sin(j*pi/(2*(M+1)))**2 + 4*sin(k*pi/(2N))**2, vectors sin x cos y |
| Mixed Dirichlet-Neumann edges | each edge factor replaced by the 1D DN eigenpair with the 2N + 1 denominator |
| **Cuboid, hexagonal, honeycomb** | |
| 3D Dirichlet cuboid L x M x N | lambda_(ijk) = sum of three 4*sin(.)**2 terms; vectors product of three sines; 7-point Poisson matrix order L*M*N |
| triangular lattice torus (oblique basis) | graph Laplacian eigenvalues 6 - 2*(cos(2*pi*j/M) + cos(2*pi*k/N) + cos(2*pi*(j/M + k/N))) in [0, 9] (checked on a 60 x 60 grid of wavevectors) |
| honeycomb adjacency (two-site cell) | eigenvalues +-\|f(k)\| with f = 1 + e**(i*k1) + e**(i*k2), \|f\|**2 = 3 + 2*cos k1 + 2*cos k2 + 2*cos(k1 - k2) in [0, 9]; spectrum [-3, 3]; Dirac points at (k1,k2) = (2*pi/3, -2*pi/3) and (-2*pi/3, 2*pi/3) where f = 0 |
| hypercubic Z**d | Laplacian symbol 2*sum_i (1 - cos k_i) in [0, 4d]; spectral gap on the N**d torus 4*sin(pi/N)**2 |


==================== LATTICE GREEN FUNCTIONS, HEAT KERNELS AND RANDOM WALKS ====================

Heat Kernels and Propagators on Z**d (exact):
Continuous-Time Heat Kernel on Z: du_n/dt = u_(n+1) + u_(n-1) - 2*u_n with u(0) = delta_0 has solution p_t(n) -> e**(-2*t) * I_n(2*t) (I_n modified Bessel function, I_(-n) = I_n; sum_n p_t(n) = 1; checked against the ODE and the unit mass)
Heat Kernel on Z**d: p_t(x) -> prod_(i=1..d) e**(-2*t) * I_(x_i)(2*t) (product of 1D kernels since the Laplacian is a Kronecker sum; generator = sum of second differences, rate 1 per directed edge)
Fourier Form of the Heat Kernel: p_t(x) -> (2*pi)**(-d) integral([-pi,pi]**d) e**(-2*t*sum_i (1 - cos k_i) + i*k.x) dk
Bessel Semigroup Law: sum_(n in Z) I_n(a)*I_(m-n)(b) -> I_m(a + b) (equivalent to p_s * p_t = p_(s+t); checked numerically)
Bessel Generating Function: sum_(n in Z) I_n(x)*z**n -> e**((x/2)*(z + 1/z)) (z != 0); gives the characteristic function of the discrete heat kernel
Moments of the 1D Heat Kernel: sum_n n**2 p_t(n) -> 2*t; sum_n n**4 p_t(n) -> 2*t + 12*t**2 (Skellam-type difference of two Poisson(t) variables; cumulants 2t for all even orders; checked at t = 0.7)
Heat Kernel Large-Time Asymptotics: p_t(x) ~ (4*pi*t)**(-d/2) e**(-\|x\|**2/(4*t)) (1 + O(1/t)) as t -> inf for \|x\| = O(sqrt(t)); on-diagonal e**(-2t) I_0(2t) ~ (4*pi*t)**(-1/2)*(1 + 1/(16*t) + ...)
Uniform Bessel Asymptotics: e**(-2t) I_n(2t) = (4*pi*t)**(-1/2) e**(-n**2/(4t)) (1 + O(1/t + n**4/t**3)), uniformly for n = o(t**(3/4)); for n of order t the kernel has large-deviation form exp(-t*(2 - sqrt(4 + nu**2) + nu*asinh(nu/2))) with nu = n/t (Debye expansion of I_n)
Heat Kernel Positivity and Contractivity: p_t(x,y) > 0 for t > 0 on a connected graph; e**(-tL) is a Markov semigroup: row sums 1, l**p contractive for 1 <= p <= inf, spectrum in (0,1]
Davies-Gaffney and Gaussian Bounds on Z**d: c_1 t**(-d/2) e**(-C_1 \|x\|**2/t) <= p_t(x) <= c_2 t**(-d/2) e**(-C_2 \|x\|**2/t) for t >= \|x\| (Delmotte; Hebisch-Saloff-Coste), with sub-Gaussian exp(-c*\|x\|*log(\|x\|/t)) beyond the ballistic scale
Varopoulos-Carne Bound: for a reversible Markov chain P**n(x,y) <= 2*sqrt(pi(y)/pi(x)) * e**(-d(x,y)**2/(2*n)); on Z**d with symmetric simple walk P(S_n = y) <= 2*e**(-\|y\|_1**2/(2n))
Nash Inequality and On-Diagonal Decay: \|f\|_2**(2 + 4/d) <= C*<f, L f>*\|f\|_1**(4/d) on Z**d is equivalent to sup_x p_t(x,x) <= C*t**(-d/2)
Local Central Limit Theorem (Simple Random Walk on Z**d): P(S_n = x) = 2*(d/(2*pi*n))**(d/2) e**(-d*\|x\|**2/(2n)) (1 + O(1/n)) for n + sum_i x_i even (bipartite parity, factor 2), zero otherwise
Lattice Wave Kernel: u'' = Delta u on Z with u(0) = delta_0, u'(0) = 0 has solution u_n(t) = J_(2n)(2*t) (Bessel J, J_(-m) = (-1)**m J_m); with u(0) = 0, u'(0) = delta_0: u_n(t) = (1/2) integral(0..2t) J_(2n)(s) ds (checked against the ODE)
Lattice Schroedinger Propagator: i*dpsi_n/dt = -(psi_(n+1) + psi_(n-1) - 2*psi_n) with psi(0) = delta_0 has psi_n(t) = e**(-2*i*t) * i**n * J_n(2*t); sum_n \|psi_n\|**2 = 1; ballistic spreading at speed 2 (front at n = 2t, Airy-type edge)
Free Quantum Walk Speed Bound: for the discrete Schroedinger equation on Z with unit hopping the maximal group velocity of E(k) = 2 - 2*cos(k) is 2 (at k = pi/2), so psi_n(t) is exponentially small for \|n\| > 2t (Bessel J_n(2t) decays superexponentially for n > 2t)
Klein-Gordon on a Chain: u'' = Delta u - m**2 u has solution kernel (1/(2*pi)) integral(-pi..pi) cos(omega(k)*t) e**(i*k*n) dk with omega(k) = sqrt(m**2 + 4*sin(k/2)**2); for m = 0 this is J_(2n)(2*t) (see Lattice Wave Kernel)

Resolvents and Lattice Green Functions (exact):

| lattice and quantity | exact formula, validity, check |
|---|---|
| **One dimension** | |
| 1D resolvent of -Delta on Z | G(n; E) = ((E - sqrt(E**2 - 4))/2)**\|n\| / sqrt(E**2 - 4) for E > 2; solves E*G(n) - G(n+1) - G(n-1) = delta_(n,0) (exact: rho + 1/rho = E) |
| 1D return generating function | U(z) = sum_(n>=0) P(S_(2n) = 0) z**(2n) = 1/sqrt(1 - z**2), \|z\| < 1 (P(S_(2n) = 0) = C(2n,n)/4**n) |
| first-return distribution on Z | f_(2n) = C(2n,n)/((2n - 1)*4**n), F(z) = 1 - sqrt(1 - z**2), U(z) = 1/(1 - F(z)) (convolution identity checked n <= 11) |
| 1D recurrence | U(1) = inf so the simple walk on Z is recurrent; P(S_(2n) = 0) ~ 1/sqrt(pi*n) |
| **Two dimensions (square lattice)** | |
| 2D return generating function | U(z) = sum_n (C(2n,n)/4**n)**2 z**(2n) = (2/pi) K(z) with K the complete elliptic integral of the first kind of modulus z (checked z = 0.6 with AGM) |
| 2D resolvent at the origin | G(0; E) = (1/(4*pi**2)) double integral over [-pi,pi]**2 of 1/(E - 2 cos x - 2 cos y) = (2/(pi*E)) K(4/E) for E > 4 (modulus 4/E; checked E = 4.5 by 1D quadrature) |
| 2D resolvent through Bessel functions | G(m,n; E) = integral(0..inf) e**(-E*t) I_m(2t) I_n(2t) dt (E > 4); for E = 4 it diverges logarithmically (recurrence) |
| 2D resolvent reduced to one integral | G(m,n; E) = (1/(2*pi)) integral(-pi..pi) e**(i*m*x) rho(x)**\|n\| / sqrt((E - 2 cos x)**2 - 4) dx with rho(x) = a - sqrt(a**2 - 1), a = E - 2 cos x (the basis of the exact tables below) |
| 2D recurrence | sum_n (C(2n,n)/4**n)**2 = inf (terms ~ 1/(pi*n)); the simple walk on Z**2 is recurrent (Polya 1921) |
| 2D closed-walk numbers | number of closed walks of length 2n on Z**2 = C(2n,n)**2: 1, 4, 36, 400, 4900, 63504 (checked by dynamic programming) |
| **Three dimensions** | |
| closed-walk numbers on Z**3 | 1, 6, 90, 1860, 44730, 1172556 for lengths 0, 2, 4, 6, 8, 10 (checked by dynamic programming); closed form sum_(i+j+k=n) (2n)!/(i! j! k!)**2 |
| Watson integral (simple cubic) | u(3) = sum_n P(S_(2n) = 0) = (1/pi**3) integral([0,pi]**3) 3 dx dy dz/(3 - cos x - cos y - cos z) = sqrt(6)*Gamma(1/24) Gamma(5/24) Gamma(7/24) Gamma(11/24)/(32*pi**3) = 1.516386059151978 |
| Watson integral W_3 | (1/pi**3) integral([0,pi]**3) dx dy dz/(3 - cos x - cos y - cos z) = u(3)/3 = 0.505462019717326; G_(L**(-1))(0,0) = u(3)/6 = 0.252731 (Green function of the unit-conductance Laplacian) |
| Polya constant d = 3 | escape probability 1/u(3) = 0.659462670...; return probability p(3) = 1 - 1/u(3) = 0.340537329551 (checked by integrating e**(-t) I_0(t/3)**3 over [0,inf)) |
| body-centred cubic Watson integral | (1/pi**3) integral([0,pi]**3) dx dy dz/(1 - cos x cos y cos z) = Gamma(1/4)**4/(4*pi**3) = 1.393203929685676 = sum_n (C(2n,n)/4**n)**3 (checked by partial sums with tail) |
| **Higher dimensions and Polya numbers** | |
| Polya recurrence integral | u(d) = integral(0..inf) e**(-t) I_0(t/d)**d dt, p(d) = 1 - 1/u(d): d = 3: 0.340537, 4: 0.193206, 5: 0.135179, 6: 0.104715, 7: 0.0858449, 8: 0.0729126 (computed by quadrature with asymptotic tails to 1e-8) |
| u(d) values | u(4) = 1.239467, u(5) = 1.156308, u(6) = 1.116963, u(7) = 1.093906, u(8) = 1.078647; p(d) = 1/(2d) + 2/(2d)**2 + O(d**(-3)) as d -> inf (from P(S_2 = 0) = 1/(2d) and P(S_4 = 0) = 3/(2d)**2 - 3/(2d)**3) |
| closed walks on Z**4, Z**5 | length 2: 2d (8, 10); length 4: 6*d*(2d - 1) = 168 (d = 4), 270 (d = 5), 90 (d = 3), 36 (d = 2) (checked) |
| Polya theorem | the simple symmetric random walk on Z**d is recurrent iff d <= 2 (transient for d >= 3: expected number of returns u(d) - 1 < inf) |

Closed Walks on Other Lattices (exact counts, checked by dynamic programming):

| lattice | closed walks starting and ending at the origin |
|---|---|
| triangular lattice (6 neighbours), lengths 0..10 | 1, 0, 6, 12, 90, 360, 2040, 10080, 54810, 290640, 1588356 |
| honeycomb lattice (3 neighbours), even lengths 0..12 | 1, 3, 15, 93, 639, 4653, 35169 (odd lengths 0, bipartite) |
| diamond lattice (4 neighbours), even lengths 0..10 | 1, 4, 28, 256, 2716, 31504 |
| body-centred cubic (8 neighbours) | C(2n,n)**3: 1, 8, 216, 8000 for lengths 0, 2, 4, 6 |
| face-centred cubic (12 neighbours), lengths 0..8 | 1, 0, 12, 48, 540, 4320, 42240, 403200, 4038300 |
| simple cubic (6 neighbours) | 1, 6, 90, 1860, 44730, 1172556 (lengths 0, 2, ..., 10) |
| square lattice | C(2n,n)**2 (n = 0..5: 1, 4, 36, 400, 4900, 63504) |
| hypercubic Z**d length 4 | 6*d*(2d - 1) (d = 2: 36; d = 3: 90; d = 4: 168; d = 5: 270) |

Green Function Asymptotics and Potential Kernels:
Green Function Asymptotics on Z**d (d >= 3): G(0,x) = sum_n P(S_n = x) ~ a_d/\|x\|**(d-2) with a_d = (d/2)*Gamma(d/2 - 1)*pi**(-d/2) (a_3 = 3/(2*pi) = 0.477465, checked); relative error O(\|x\|**(-2))
Potential Kernel on Z (Simple Walk): a(x) = sum_n (P(S_n = 0) - P(S_n = x)) = \|x\| (Spitzer); harmonic off the origin, a(0) = 0, (P - I) a = delta_0 with P the one-step operator
Potential Kernel on Z**2: a(x) = sum_n (P(S_n = 0) - P(S_n = x)) with a(1,0) = 1, a(1,1) = 4/pi, a(2,0) = 4 - 8/pi; a(x) = (2/pi) ln\|x\| + (2*gamma + 3*ln 2)/pi + O(\|x\|**(-2)) (Spitzer, gamma = Euler constant); harmonic off the origin with (P a)(0) = 1
Resistance on Z**2 Through the Potential Kernel: R(0,x) = a(x)/2 for unit resistors; R(x) ~ (1/pi)*(ln\|x\| + gamma + (3/2)*ln 2) (error ~ \|x\|**(-2); checked at \|x\| = 10, 40)
Stationary Green Function Series: G_E(x,y) = integral(0..inf) e**(-E*t) p_t(x,y) dt with p_t the heat kernel; the 3D simple-cubic G at E = 0 equals u(3)/6 and is the effective-resistance potential of the unit-resistor cubic lattice
Hitting Probability by Green Function: for the simple walk on Z**3 started at 0, P(hit x) = G(0,x)/G(0,0) ~ 3/(2*pi*u(3)*\|x\|) = 0.3149/\|x\| for large \|x\|, with G(0,0) = u(3) = 1.516386

Random Walk Statements on Z (discrete-time, p = 1/2):
Reflection Principle and Ballot: P(S_n = x) = C(n, (n + x)/2)/2**n for n + x even; number of paths 0 -> x of length n not touching level a > max(0,x) equals C(n, (n+x)/2) - C(n, (n + 2a - x)/2)
Gambler's Ruin: P_x(hit N before 0) = x/N and E_x[T_exit from (0,N)] = x*(N - x) (discrete harmonic and discrete Poisson solutions with L = Delta/2)
Arcsine Law: P(last visit to 0 by time 2n is at 2k) = u_(2k)*u_(2n-2k) with u_(2m) = C(2m,m)/4**m, hence P(<= 2k) ~ (2/pi)*arcsin(sqrt(k/n))
Expected Hitting Times on a Path Graph: on {0,...,N} with reflecting ends, E_0[T_N] = N**2; commute time between ends = 2*N**2 = 2*\|E\|*R_eff with R_eff = N
Local Time and Return Time: for the simple walk on Z the expected number of visits to 0 up to time 2n is sum_(m=0..n) C(2m,m)/4**m ~ 2*sqrt(n/pi), and the first return time has infinite mean (P(T > 2n) ~ 1/sqrt(pi*n))
Random Walk Generator Correspondence: the generator of the simple walk on Z**d is (1/(2d))*sum_i (T_i + T_i**(-1) - 2) = Delta_h/(2d) for h = 1; harmonic functions are exactly the martingale functions of the walk


==================== DISCRETE HARMONIC FUNCTIONS, MAXIMUM PRINCIPLES AND POTENTIAL THEORY ====================

Discrete Harmonic Functions and Maximum Principles:
Discrete Harmonic Function: u: V -> R is harmonic at x if (Lu)(x) = sum_(y ~ x) c(x,y)*(u(x) - u(y)) = 0, i.e. u(x) equals the conductance-weighted average of its neighbours (mean value property; on Z**d: average over the 2d neighbours)
Discrete Maximum Principle: on a finite connected graph, if u is harmonic at every interior vertex then max_V u and min_V u are attained on the boundary B; if the maximum is attained at an interior vertex then u is constant on the connected component of that vertex
Strong Maximum Principle for Subharmonic Functions: if Lu <= 0 on the interior I (i.e. u(x) <= average of neighbours) then max over I union B of u is attained on B; with Lu >= 0 (superharmonic) the minimum is attained on B
Comparison Principle: if Lu <= Lv on I and u <= v on B, then u <= v on I (apply the maximum principle to u - v)
Uniqueness and Existence for the Discrete Dirichlet Problem: for connected graph, boundary set B nonempty, boundary values g and interior source f the problem Lu = f on I, u = g on B has exactly one solution u = L_II**(-1)(f - L_IB g) (L_II invertible, an irreducibly diagonally dominant M-matrix)
Probabilistic Representation: for unit conductances and degree c(x), u(x) = E_x[g(S_tau)] + E_x[sum_(t < tau) f(S_t)/c(S_t)] solves Lu = f on I, u = g on B, with S the simple random walk and tau its exit time from I; for harmonic u: u(x) = sum_(b in B) H(x,b) g(b) with harmonic measure H(x,b) = P_x(S_tau = b)
Green Function of a Subset: G_I(x,y) = E_x[number of visits to y before exiting I] = ((I - P_II)**(-1))(x,y); for the walk on the interval {0,...,N}: G(x,y) = 2*min(x,y)*(N - max(x,y))/N (checked via T_N inverse); Dirichlet problem u = G_I f_scaled
Dynkin Formula: for the walk S, E_x[f(S_tau)] - f(x) = E_x[sum_(t < tau) ((P - I) f)(S_t)] for bounded stopping times and f with finite expectations
Exit Time and Squared Displacement: on Z**d, E_0[tau_B] = E_0[\|S_tau\|**2] for exit times tau with E tau < inf (\|S_n\|**2 - n is a martingale for the simple walk, optional stopping); for the interval (-a,b) in d = 1: E tau = a*b
M-Matrix Criterion for the Discrete Maximum Principle: A = (a_ij) with a_ij <= 0 for i != j, a_ii > 0, strictly (or irreducibly) diagonally dominant has A**(-1) >= 0 entrywise, hence A u >= 0 implies u >= 0 (inverse-positive); equivalent to the discrete maximum principle for A
Stencils Satisfying the Discrete Maximum Principle: 5-point and 7-point stars, the 9-point Mehrstellen operator (corner weights positive: off-diagonals all negative after sign change), the triangular-lattice 7-point operator; the 13-point biharmonic stencil and fourth-order compact stencils with mixed-sign weights do not

Harnack, Gradient and Liouville Theorems on Lattices:
Discrete Harnack Inequality (Z**d): there is C(d) such that for every R and every function u >= 0 harmonic in the ball B(0, 2*R) of Z**d: max_(B(0,R)) u <= C(d) * min_(B(0,R)) u (Lawler; also holds on graphs of polynomial growth with Poincare inequality)
Discrete Gradient Estimate: for u harmonic in B(x, R) of Z**d: \|u(x + e_i) - u(x)\| <= C(d)*max_(B(x,R)) \|u\|/R (derivative estimate, Lawler-Limic)
Discrete Liouville Theorem (bounded): a bounded harmonic function on Z**d (d >= 1) is constant (Blackwell 1955; Choquet-Deny on abelian groups)
Discrete Liouville Theorem (positive): a positive harmonic function of the simple random walk on Z**d is constant; for a general step distribution mu on Z**d every positive mu-harmonic function is a mixture of exponentials e**(lambda.x) with sum_s mu(s) e**(lambda.s) = 1 (Choquet-Deny)
Liouville Theorem for Polynomial Growth (Heilbronn): a harmonic function on Z**d with \|u(x)\| <= C*(1 + \|x\|)**k is a polynomial of degree <= k; in particular a harmonic function of sublinear growth is constant
Dimension of Discrete Harmonic Polynomials: harmonic polynomials of degree <= n on Z**d have the same dimension as the continuous ones: 2n + 1 for d = 2 and (n + 1)**2 for d = 3 (the discrete Laplacian maps P_n onto P_(n-2); verified by exact rank computation for n <= 5)
Harmonic Polynomials on Z**2 (verified by substitution): x*y; x**2 - y**2; x**3 - 3*x*y**2; 3*x**2*y - y**3; x**4 - 6*x**2*y**2 + y**4 - (x**2 + y**2) (the continuum Re z**4 needs the lower-order correction -(x**2 + y**2) because Delta_h(x**4 - 6 x**2 y**2 + y**4) = 4)
Harmonic Exponentials: u(x,y) = e**(a*x + b*y) is harmonic for the 5-point Laplacian iff cosh a + cosh b = 2; for a = i*k: cos k + cosh b = 2, b = acosh(2 - cos k) (discrete analogue of sinh(k y) with cosh(b) = 2 - cos k)
Discrete Analytic (Preholomorphic) Functions (Ferrand-Duffin): f on Z[i] with f(z + 1 + i) - f(z) = i*(f(z + 1) - f(z + i)) (z = x + i*y; checked for f = z, z**2); the relation is the discrete Cauchy-Riemann equation on each unit square
Poisson Boundary of Z**d: bounded harmonic functions of every nearest-neighbour random walk on Z**d are constant (trivial Poisson boundary); the Martin boundary of the simple walk on Z**d is the one-point set for d >= 3 (G(x,y)/G(0,y) -> 1 as y -> inf)
Liouville Failure Example: on the 3-regular tree T_3 (non-amenable, exponential growth) there are nonconstant bounded harmonic functions (nontrivial Poisson boundary), so the Liouville theorem is a property of polynomial growth/amenability

Separation of Variables for Discrete Harmonic Functions (exact):

| problem | exact solution (verified by substitution) |
|---|---|
| **Rectangle** | |
| Dirichlet problem on {1..M} x {1..N}, data g(m) on the top row n = N + 1, zero elsewhere | u(m,n) = sum_(j=1..M) c_j sin(j*pi*m/(M+1)) sinh(l_j*n)/sinh(l_j*(N+1)) with cosh(l_j) = 2 - cos(j*pi/(M+1)), c_j = (2/(M+1)) sum_m g(m) sin(j*pi*m/(M+1)) |
| discrete sinh decay rate | l_j = acosh(2 - cos(j*pi/(M+1))) ~ j*pi/(M+1) for small j (the lowest mode j = 1 decays like e**(-l_1*distance)) |
| strip of width M + 1 | u(m,n) = sum_j c_j sin(j*pi*m/(M+1)) e**(-l_j*n) for data on n = 0 and bounded for n >= 0 |
| periodic strip | u(m,n) = sum_k c_k e**(2*pi*i*k*m/M) e**(-b_k*n), cosh b_k = 2 - cos(2*pi*k/M), plus affine mean part a + b*n |
| **Poisson solves by transforms** | |
| rectangular Dirichlet Poisson problem | u_hat(j,k) = f_hat(j,k)*h**2/lambda_(jk) in the DST-I basis; cost O(M N log(M N)) with the FFT-based DST (exact discrete solution, no truncation of the series) |
| Neumann or periodic Poisson | divide by lambda_(jk) for (j,k) != (0,0); require f_hat(0,0) = 0 (compatibility), choose mean of u freely |
| Dirichlet-Neumann | use sine-cosine mixed transform (denominators 2N + 1 for the mixed direction) |

Capacity, Hitting and Equilibrium Measures:
Hitting Probability on a Graph: for a finite set A and the walk started at x, the function h_A(x) = P_x(hit A) is the unique solution of L h = 0 off A, h = 1 on A, h -> 0 at infinity (transient case)
Capacity of a Finite Set in Z**d (d >= 3): cap(A) = sum_(x in A) P_x(S_n not in A for all n >= 1) = 1^T G_A**(-1) 1 with G_A = (G(x,y))_(x,y in A) the Green matrix; cap(A) >= 0 monotone increasing in A
Equilibrium Measure: e_A(x) = P_x(never return to A) for x in A solves G_A e_A = 1 on A; P_x(hit A) = sum_(y in A) G(x,y) e_A(y)
Capacity of a Point in Z**3: cap({0}) = 1/G(0,0) = 1/u(3) = 0.659463 (escape probability)
Capacity of Two Points: cap({0,x}) = 2/(G(0,0) + G(0,x)); for x = e_1 in Z**3: G(0,e_1) = G(0,0) - 1 = u(3) - 1 = 0.516386 so cap = 2/(2*u(3) - 1) = 0.983874
Green Function at a Neighbour: G(0,e_1) = G(0,0) - 1 (from (I - P) G = delta_0 with P the one-step operator and symmetry of the lattice)
Capacity of a Ball: cap(B_n) ~ n**(d-2)/a_d as n -> inf with a_d = (d/2)*Gamma(d/2 - 1)*pi**(-d/2) the Green asymptotics constant (d = 3: (2*pi/3)*n = 2.0944*n)
Capacity and Transience: a set A is hit infinitely often by the walk with probability 1 or 0 (Wiener test): sum_n 2**(-n*(d-2)) cap(A cap annulus_n) = inf iff A is recurrent (Ito-McKean/Lawler)
Hitting Distribution from Infinity on Z**2: for finite A the limit H_A(y) = lim_(\|x\| -> inf) P_x(first hit of A is y) exists, sum_y H_A(y) = 1; for A = {0, e_1} it equals 1/2 at each point (symmetry); logarithmic capacity defined through the potential kernel a(x)
Commute Time Identity: E_a[T_b] + E_b[T_a] = 2*\|E\|*R_eff(a,b) for the simple random walk on a finite graph with unit conductances (sum of conductances over directed edges = 2*\|E\|)
Effective Resistance Definition: R_eff(a,b) = (u(a) - u(b)) for the potential with unit current injected at a and extracted at b; equals (e_a - e_b)^T L^+ (e_a - e_b) with L^+ the pseudoinverse
Thomson (Dirichlet) Principle: R_eff(a,b) = min over unit flows from a to b of sum_e r(e)*i(e)**2; conductance C_eff = min over u with u(a) = 1, u(b) = 0 of sum_e c(e) (u(x) - u(y))**2 (Dirichlet energy)
Rayleigh Monotonicity: increasing any conductance (or deleting a resistor's resistance) does not increase R_eff; cutting an edge never decreases it; shorting two vertices never increases it
Nash-Williams Criterion: if disjoint cutsets Pi_k separate a from infinity, R_eff(a -> inf) >= sum_k (sum_(e in Pi_k) c(e))**(-1); on Z**2 with cutsets the squares of radius k this gives divergence (recurrence)
Foster Theorem: for a finite connected graph with unit resistors sum_(edges e) R_eff(e) = \|V\| - 1 (checked on the 3 x 3 grid: 8); for edge-transitive infinite lattices R_eff(adjacent) = \|V\|/\|E\| per fundamental domain: square 1/2, cubic 1/3 (1/d for Z**d), triangular 1/3, honeycomb 2/3
Kirchhoff Index: Kf(G) = sum_(a < b) R_eff(a,b) = n * sum_(i=2..n) 1/mu_i (mu_i nonzero Laplacian eigenvalues); path P_n: (n - 1) n (n + 1)/6; cycle C_N: N*(N**2 - 1)/12; both checked exactly
Resistance of the Cycle and Complete Graph: R_eff on C_N between nodes at distance k is k*(N - k)/N; on K_n between any two nodes 2/n; on the hypercube Q_3: adjacent 7/12, antipodal 5/6 (exact rational computation)
Escape Probability and Resistance to Infinity: for a transient network P_a(never return to a) = 1/(c(a)*R_eff(a -> inf)); on Z**3 with unit conductances R_eff(0 -> inf) = u(3)/6 = 0.252731 and c(0) = 6 giving 1/u(3) again

Effective Resistance on Grids (unit resistors, exact):

| network and pair | exact value (verified by rational arithmetic or by quadrature to 1e-9) |
|---|---|
| **Infinite square lattice Z**2** | |
| nearest neighbours (1,0) | 1/2 |
| diagonal neighbours (1,1) | 2/pi |
| (2,0) | 2 - 4/pi |
| (2,1) | 4/pi - 1/2 |
| (2,2) | 8/(3*pi) |
| (3,0) | 17/2 - 24/pi |
| (3,1) | 46/(3*pi) - 4 |
| (3,2) | 1/2 + 4/(3*pi) |
| (4,0) | 40 - 368/(3*pi) |
| diagonal (n,n) | (2/pi)*sum_(k=1..n) 1/(2k - 1) (n = 3: 46/(15*pi); n = 4: 352/(105*pi)) |
| double integral form | R(m,n) = (1/(4*pi**2)) double integral over [-pi,pi]**2 of (1 - cos(m*x + n*y))/(2 - cos x - cos y) dx dy = (1/pi) integral(0..pi) (1 - cos(m*x)*t(x)**n)/sqrt((2 - cos x)**2 - 1) dx with t = (2 - cos x) - sqrt((2 - cos x)**2 - 1) |
| **Finite grids P_m x P_n, opposite corners** | |
| 2 x 2 (4-cycle) | 1 |
| 2 x 3 | 7/5 |
| 2 x 4 | 15/8 |
| 3 x 3 | 3/2 |
| 3 x 4 | 121/69 |
| 4 x 4 | 13/7 |
| 5 x 5 | 47/22 |
| **Other lattices** | |
| Z**1 | R(0,x) = \|x\| |
| Z**3 nearest neighbour | R(0,e_1) = 1/3; R(0 -> inf) = 0.252731 |
| triangular lattice nearest neighbour | 1/3 (Foster) |
| honeycomb lattice nearest neighbour | 2/3 (Foster) |


==================== SEPARATION OF VARIABLES, EIGENFUNCTION EXPANSIONS AND DISCRETE FOURIER METHODS ====================

Eigenfunction Expansions on Named Domains:
Semi-Discrete Heat Equation on an Interval (Dirichlet): u_j(t) = sum_(k=1..N) c_k e**(-lambda_k*t/h**2) sin(j*k*pi/(N+1)) with lambda_k = 4*sin(k*pi/(2*(N+1)))**2, c_k = (2/(N+1)) sum_j u_j(0) sin(j*k*pi/(N+1)) (exact solution of u' = -(T_N/h**2) u)
Semi-Discrete Wave Equation on an Interval (Dirichlet): u_j(t) = sum_k (a_k cos(omega_k*t) + b_k sin(omega_k*t)/omega_k) sin(j*k*pi/(N+1)), omega_k = (2*c/h)*sin(k*pi/(2*(N+1))); highest frequency omega_N = (2*c/h)*cos(pi/(2*(N+1))) < 2*c/h
Fully Discrete FTCS Heat on an Interval: u_j^n = sum_k c_k (1 - r*lambda_k)**n sin(j*k*pi/(N+1)), r = D*dt/h**2; stable iff r*lambda_N <= 2 i.e. r <= 1/(2*cos(pi/(2*(N+1)))**2) (slightly above 1/2 on a finite grid, 1/2 as N -> inf)
Fully Discrete theta-Method Heat on an Interval: amplification g_k = (1 - (1 - theta)*r*lambda_k)/(1 + theta*r*lambda_k); unconditionally stable iff theta >= 1/2; for theta < 1/2 stable iff r <= 1/(2*(1 - 2*theta)) (theta = 0: FTCS; theta = 1/2: Crank-Nicolson, g in (-1, 1); theta = 1: backward Euler)
Fully Discrete Leapfrog Wave on an Interval: modes a_k^(n+1) = 2*(1 - 2*nu**2*s_k**2) a_k^n - a_k^(n-1), nu = c*dt/h, s_k = sin(k*pi/(2*(N+1))); stable iff nu*s_N <= 1 i.e. nu <= 1/cos(pi/(2*(N+1))) (nu <= 1 in the limit)
Exact Fully Discrete Wave Dispersion: leapfrog satisfies sin(omega*dt/2) = nu*sin(k*h/2) exactly for plane waves on Z (nu = c*dt/h, real omega iff nu\|sin(k*h/2)\| <= 1); at nu = 1 the scheme is exact for the 1D wave equation
Heat Equation on a Rectangle (semi-discrete): u_(jk)(t) = c_(jk) e**(-lambda_(jk)*t/h**2) with lambda_(jk) = 4*sin(j*pi/(2*(M+1)))**2 + 4*sin(k*pi/(2*(N+1)))**2; slowest decay rate lambda_(11)/h**2 ~ pi**2*(1/L_x**2 + 1/L_y**2)
Heat Equation on a Torus (semi-discrete): hat u(k,t) = hat u(k,0) e**(-4*t*sum_i sin(k_i/2)**2); mean conserved, all other modes decay
Duhamel Formula for the Forced Heat Equation: u(t) = e**(-t*L) u(0) + integral(0..t) e**(-(t-s)*L) f(s) ds, mode by mode: u_hat_k(t) = e**(-lambda_k t) u_hat_k(0) + integral(0..t) e**(-lambda_k (t - s)) f_hat_k(s) ds
Spectral Decay Rates and Smoothing: for the lowest mode lambda_1 = 4*sin(pi/(2*(N+1)))**2 ~ (pi/(N+1))**2, so the decay time of the slowest Dirichlet mode on [0,1] with h = 1/(N+1) is 1/(pi**2 D) (independent of N to O(h**2)); the discrete Poincare inequality sum u_j**2 <= (1/lambda_1) <u, T_N u> follows
Eigenvalue Convergence (Dirichlet Interval): lambda_k(h)/h**2 = (2/h)**2 sin(k*pi*h/2)**2 -> (k*pi)**2 with relative error -(k*pi*h)**2/12 + O(h**4), always from below
Discrete Sturm-Liouville Problem: for -(p_j (u_(j+1) - u_j)) + (p_(j-1) (u_j - u_(j-1))) + q_j u_j = lambda*w_j u_j with p > 0, w > 0 the eigenvalues are real and simple (Jacobi matrix), the k-th eigenvector has exactly k - 1 sign changes (oscillation theorem)
Fourier Method for Periodic Problems: for du/dt = a*D_h u on N periodic nodes the DFT diagonalises D_h: hat u_k(t) = e**(a*t*symbol(k)) hat u_k(0), cost O(N log N) per time step with an FFT; exact for band-limited data when symbol = i*k (spectral derivative)
Spectral (Fourier) Differentiation Multiplier: for N even the spectral first derivative multiplies hat u_k by i*k for \|k\| < N/2 and by 0 for k = N/2 (Nyquist mode), the second derivative by -k**2 (including Nyquist); the matrix is D_N with entries (-1)**(j-m)/2 cot((j-m)*h/2) (h = 2*pi/N)
Aliasing: on N periodic nodes the modes k and k + N coincide (e**(i*k*x_j) = e**(i*(k+N)*x_j)); a product of two modes with wavenumbers k_1, k_2 aliases onto k_1 + k_2 - N when k_1 + k_2 > N/2
Dealiasing Rules: for quadratic nonlinearities the 3/2 rule (pad to M >= 3*N/2) removes aliasing of the retained modes exactly; the 2/3 rule truncates modes with \|k\| > N/3; cubic nonlinearities need the 2x rule (M >= 2*N)
Parseval on the Lattice: sum_(j=0..N-1) \|u_j\|**2 = (1/N) sum_(k=0..N-1) \|hat u_k\|**2 (unnormalised DFT); on Z: sum_n \|u_n\|**2 = (1/2*pi) integral(-pi..pi) \|U(k)\|**2 dk
Lattice Fourier Transform on Z**d: U(k) = sum_x u(x) e**(-i*k.x) (k in the torus [-pi,pi]**d); convolution theorem U*V pairs with (u * v)(x); the Laplacian acts as multiplication by -2*sum_i (1 - cos k_i)
Z-Transform Treatment of Lattice Recurrences: the 1D heat step u^(n+1) = u^n + r*delta**2 u^n has Z-transform in n with pole z = 1 - 4*r*sin(k/2)**2 per mode; ROC \|z\| > max over k of \|1 - 4 r sin(k/2)**2\|
Discrete Sine and Cosine Transform Pairs for Boundary Types: Dirichlet at both ends of cell-vertices: DST-I; Neumann at both cell-centres: DCT-II (with DCT-III inverse); Neumann at both vertices: DCT-I; periodic: DFT; Dirichlet-Neumann mixed: type with 2N + 1 denominators
Fast Solvers on Product Domains: A Dirichlet or Neumann Poisson problem on an M x N grid costs O(M N log(M N)) with a 2D DST or DCT; one direction transformed and tridiagonal systems solved in the other costs O(M N log M) (partial diagonalisation)


==================== FINITE-DIFFERENCE SCHEMES: CONSISTENCY, STABILITY AND CONVERGENCE THEORY ====================

Definitions and Fundamental Theorems:
Finite-Difference Scheme (two-level, constant coefficient): u^(n+1)_j = sum_(s=-p..q) alpha_s u^n_(j+s) with alpha_s depending on the ratios nu = a*dt/dx or r = D*dt/dx**2; symbol g(theta) = sum_s alpha_s e**(i*s*theta), theta = k*dx in [-pi, pi] (the amplification factor)
Local Truncation Error: tau = (L_h u - (L u)_h) with u the exact solution; a scheme has order (p, q) if tau = O(dx**p + dt**q); consistent iff tau -> 0 as dx, dt -> 0
Consistency in Fourier Space: a one-step scheme for u_t = P(d/dx) u is consistent of order p iff g(theta) = e**(dt*P(i*theta/dx)) (1 + O(theta**(p+1))) as theta -> 0 for dt/dx**m fixed (m = order of P)
Lax-Richtmyer Stability: a scheme is stable if \|(S_h)**n\| <= K for all n*dt <= T with K independent of h and n (S_h the one-step solution operator on l**2 or l**infinity)
Lax Equivalence Theorem: for a well-posed linear initial-value problem and a consistent finite-difference scheme, stability is necessary and sufficient for convergence (Lax-Richtmyer 1956; the global error is bounded by K*T*max truncation error)
von Neumann Necessary Condition: stability in l**2 requires \|g(theta)\| <= 1 + C*dt for all theta in [-pi, pi] (spectral radius of the amplification matrix at most 1 + O(dt))
von Neumann Sufficiency: for constant-coefficient two-level scalar schemes on periodic domains or Z (and amplification matrices that are normal or uniformly diagonalisable) \|g(theta)\| <= 1 + C*dt is necessary and sufficient for l**2 stability (Parseval)
Kreiss Matrix Theorem: for the family of amplification matrices G(theta) the bound sup_n \|G**n\| <= K is equivalent to the resolvent condition \|(z*I - G)**(-1)\| <= C/(\|z\| - 1) for \|z\| > 1, and to the existence of H with I <= H <= C' I and G* H G <= H (up to the dimension-dependent constant K <= e*N*C)
Strang Perturbation Theorem: if a scheme is stable and B is a bounded perturbation operator with \|B\| = O(1), then S_h + dt*B is stable (lower-order terms do not affect stability); therefore stability can be analysed on the principal part with frozen coefficients
Frozen Coefficient Principle: for variable-coefficient problems a necessary condition is that the scheme with coefficients frozen at every point is stable (Ryabenkii-Filippov for the necessity of frozen von Neumann; Kreiss for sufficiency under smoothness and dissipativity)
Parseval Identity: sum_j \|u_j\|**2*dx = (1/(2*pi)) integral(-pi..pi) \|U(theta)\|**2 dtheta (dx-scaled l**2 norm), so \|u^n\|_2 = \|g**n U_0\|_2 and stability reduces to the sup of \|g**n\| over theta
Courant-Friedrichs-Lewy Necessary Condition: for u_t + a*u_x = 0 the numerical domain of dependence of u^n_j must contain the physical domain of dependence: \|a\|*dt/dx <= (stencil half-width)/1 (explicit scheme using u_(j-p),...,u_(j+q) needs -q <= a*dt/dx <= p)
CFL Number Conventions: Courant number nu = a*dt/dx (advection), diffusion number r = D*dt/dx**2 (parabolic), wave Courant number nu = c*dt/dx; for a d-dimensional hyperbolic scheme the relevant limit is sum_i \|a_i\|*dt/dx_i
Order Barrier for Explicit Linear Schemes (Lax-Wendroff type): an explicit 3-point scheme for u_t + a*u_x = 0 cannot be consistent of order 2 while monotone; the unique second-order 3-point scheme is Lax-Wendroff (nu(nu-1)/2, 1 - nu**2, nu(nu+1)/2)
Godunov Order Barrier (Linear Monotone Schemes): a linear monotone (positive-coefficient) scheme for u_t + a*u_x = 0 has order at most 1 (Godunov 1959); second-order accuracy needs nonlinear (limited) schemes or non-monotone ones
Monotonicity and the Discrete Maximum Principle: a two-level scheme u^(n+1)_j = sum_s alpha_s u^n_(j+s) is monotone iff all alpha_s >= 0 (with sum alpha_s = 1 for consistency), then min u^n <= u^(n+1)_j <= max u^n (l**infinity stability, non-oscillatory)
l**p Stability of the Linear Advection Schemes: a scheme with alpha_s >= 0 is l**1 and l**infinity (and by interpolation l**p) contractive; \|g\| <= 1 alone gives only l**2 stability, and for p != 2 the von Neumann condition is not sufficient
Dahlquist Equivalence (Method of Lines): the semi-discrete system du/dt = A_h u integrated by a Runge-Kutta/multistep method is stable iff dt*lambda(A_h) lies in the absolute stability region for all eigenvalues (normal A_h), with transient growth possible for non-normal A_h (use pseudospectra)
Stability by the Energy Method: if the scheme satisfies \|u^(n+1)\| <= \|u^n\| in a discrete norm obtained by summing \|u\|**2 (with boundary-weighted inner product for summation-by-parts), stability holds for variable coefficients and boundaries without Fourier assumptions
Two-Step and Multistep Schemes as Systems: a three-level scheme is rewritten as a vector scheme (u^(n+1), u^n)**T with a 2 x 2 amplification matrix G(theta); stability needs the roots of the characteristic polynomial \|g_i\| <= 1 and simple unit-modulus roots (root condition)
Root Condition for Three-Level Schemes (real coefficients): both roots of g**2 + p*g + q = 0 lie in the closed unit disc iff \|q\| <= 1 and \|p\| <= 1 + q (Schur-Cohn/Jury for degree 2); for the Richardson and DuFort-Frankel schemes the roots are found from this quadratic, with complex coefficients (leapfrog advection) one solves the quadratic explicitly
Dissipativity (Kreiss) of Order 2r: a scheme is dissipative of order 2r if \|g(theta)\| <= 1 - delta*\|sin(theta/2)\|**(2r) for \|theta\| <= pi; dissipative consistent schemes remain stable under variable (smooth) coefficients (Kreiss 1964, Parlett 1966)
Lax-Wendroff Dissipativity Order: Lax-Wendroff has \|g\|**2 = 1 - 4*nu**2*(1 - nu**2)*sin(theta/2)**4, dissipative of order 4 for \|nu\| < 1; upwind has \|g\|**2 = 1 - 4*nu*(1 - nu)*sin(theta/2)**2 (order 2 for 0 < nu < 1)
Time-Step Selection from Spectral Radius: for semi-discrete du/dt = A u with explicit RK, dt <= (real-axis or imaginary-axis stability limit of the method)/rho(A); rho(central first difference) = a/dx, rho(second difference) = 4*D/dx**2

Exact Stability Regions of One-Step and Method-of-Lines Schemes (verified by scanning \|g\| on theta in [0, pi]):

| scheme (advection u_t + a u_x = 0, nu = a dt/dx, a > 0) | amplification factor, modulus, stability region |
|---|---|
| **Forward-time central-space (FTCS)** | |
| formula | u_j^(n+1) = u_j - (nu/2)(u_(j+1) - u_(j-1)) |
| amplification | g = 1 - i*nu*sin(theta); \|g\|**2 = 1 + nu**2 sin(theta)**2 > 1: unstable for every nu != 0; stable in the Lax-Richtmyer sense only if dt = O(dx**2) (\|g\|**2 <= 1 + nu**2) |
| **Upwind (donor cell)** | |
| formula | u_j^(n+1) = u_j - nu (u_j - u_(j-1)) (a > 0) |
| amplification | g = 1 - nu(1 - e**(-i*theta)); \|g\|**2 = 1 - 4 nu (1 - nu) sin(theta/2)**2; stable iff 0 <= nu <= 1; exact shift at nu = 1; monotone for 0 <= nu <= 1 |
| **Downwind** | |
| formula | u_j^(n+1) = u_j - nu (u_(j+1) - u_j) (a > 0) |
| amplification | g = 1 - nu(e**(i*theta) - 1); \|g\|**2 = 1 + 4 nu (1 + nu) sin(theta/2)**2: unstable for every nu > 0 (stable for -1 <= nu <= 0, the upwind direction when a < 0) |
| **Lax-Friedrichs** | |
| formula | u_j^(n+1) = (u_(j+1) + u_(j-1))/2 - (nu/2)(u_(j+1) - u_(j-1)) |
| amplification | g = cos(theta) - i*nu*sin(theta); \|g\|**2 = 1 - (1 - nu**2) sin(theta)**2; stable iff \|nu\| <= 1; monotone for \|nu\| <= 1 |
| **Lax-Wendroff (LW)** | |
| formula | u_j^(n+1) = u_j - (nu/2)(u_(j+1) - u_(j-1)) + (nu**2/2)(u_(j+1) - 2 u_j + u_(j-1)) |
| amplification | g = 1 - nu**2 (1 - cos theta) - i*nu*sin(theta); \|g\|**2 = 1 - 4 nu**2 (1 - nu**2) sin(theta/2)**4; stable iff \|nu\| <= 1; exact at nu = 1; not monotone |
| **Beam-Warming (second-order upwind)** | |
| formula | u_j^(n+1) = u_j - (nu/2)(3 u_j - 4 u_(j-1) + u_(j-2)) + (nu**2/2)(u_j - 2 u_(j-1) + u_(j-2)) |
| amplification | \|g\|**2 = 1 - 4 nu (2 - nu)(1 - nu)**2 sin(theta/2)**4 (verified); stable iff 0 <= nu <= 2; exact shift at nu = 1 and nu = 2; not monotone |
| **Fromm (average of LW and Beam-Warming)** | |
| formula | u_j^(n+1) = u_j - (nu/4)(u_(j+1) + 3 u_j - 5 u_(j-1) + u_(j-2)) + (nu**2/4)(u_(j+1) - u_j - u_(j-1) + u_(j-2)) |
| amplification | g = (g_LW + g_BW)/2; stable iff 0 <= nu <= 1 (scanning); second order; no u_xx term in the modified equation, leading dispersive coefficient (1 - nu)(1 - 2 nu)/12 and dissipative u_xxxx coefficient -(1 - nu)(1 - nu + nu**2)/8 (units a dx**m) |
| **Leapfrog (CTCS, three-level)** | |
| formula | u_j^(n+1) = u_j^(n-1) - nu (u_(j+1)^n - u_(j-1)^n) |
| amplification | g**2 + 2 i nu sin(theta) g - 1 = 0, g_(1,2) = -i nu sin(theta) +- sqrt(1 - nu**2 sin(theta)**2); \|g\| = 1 iff \|nu\| <= 1 (non-dissipative); unstable for \|nu\| > 1; second root is the computational mode (g_1 g_2 = -1) |
| **Implicit upwind (backward Euler)** | |
| formula | u_j^(n+1) + nu (u_j^(n+1) - u_(j-1)^(n+1)) = u_j^n |
| amplification | g = 1/(1 + nu(1 - e**(-i*theta))); \|g\| <= 1 for all nu >= 0 (unconditionally stable, first order, strongly dissipative) |
| **Crank-Nicolson advection (central)** | |
| formula | u_j^(n+1) - u_j^n + (nu/4)(u_(j+1)^(n+1) - u_(j-1)^(n+1) + u_(j+1)^n - u_(j-1)^n) = 0 |
| amplification | g = (1 - i(nu/2) sin theta)/(1 + i(nu/2) sin theta); \|g\| = 1 for all nu (unconditionally stable, non-dissipative, second order) |
| **Box (Wendroff) scheme** | |
| formula | (u_j^(n+1) + u_(j+1)^(n+1) - u_j^n - u_(j+1)^n)/(2 dt) + a (u_(j+1)^(n+1) - u_j^(n+1) + u_(j+1)^n - u_j^n)/(2 dx) = 0 |
| amplification | g = (1 - i nu tan(theta/2))/(1 + i nu tan(theta/2)); \|g\| = 1 for all nu (unconditionally stable, second order); exact dispersion relation tan(omega dt/2) = nu tan(k dx/2), so the scheme is exact (omega = a k) at nu = 1 |
| **Two-dimensional upwind and Lax-Wendroff** | |
| 2D unsplit upwind | g = 1 - nu_x (1 - e**(-i theta_x)) - nu_y (1 - e**(-i theta_y)); stable iff nu_x + nu_y <= 1 (checked); with dimensional splitting stable iff max(nu_x, nu_y) <= 1 |
| 2D Lax-Wendroff (unsplit, cross term via central D_x D_y) | g = 1 - i(nu_x sin a + nu_y sin b) - nu_x**2 (1 - cos a) - nu_y**2 (1 - cos b) - nu_x nu_y sin a sin b; stable iff nu_x**(2/3) + nu_y**(2/3) <= 1 (checked numerically; equal courant numbers nu <= 2**(-3/2) = 0.3536) |
| **Method of lines with Runge-Kutta** | |
| central difference + forward Euler | unstable for all nu > 0 (imaginary eigenvalues lie outside the unit disc about -1) |
| central difference + RK2 | unstable for all nu > 0 (\|R(i*y)\|**2 = 1 + y**4/4) |
| central difference + RK3 | stable iff nu <= sqrt(3) = 1.732 (imaginary-axis limit of RK3) |
| central difference + RK4 | stable iff nu <= 2*sqrt(2) = 2.828 (imaginary-axis limit of RK4) |
| first-order upwind + RK1, RK2 | stable iff nu <= 1 (circle of radius nu centred at -nu inside the stability region of real limit 2) |
| first-order upwind + RK3 | stable iff nu <= 1.256 (real-axis limit 2.513/2) |
| first-order upwind + RK4 | stable iff nu <= 1.392 (real-axis limit 2.785/2) |
| real-axis limits of RK1..RK4 | 2, 2, 2.5127, 2.7853 (explicit Runge-Kutta of orders 1..4 with s = p stages) |

Parabolic and Wave Schemes: Exact Amplification Factors and Stability (r = D dt/dx**2, nu = c dt/dx; verified by scanning and by runs):

| scheme | formula, amplification factor, stability |
|---|---|
| **1D heat equation u_t = D u_xx** | |
| FTCS | u_j^(n+1) = u_j + r (u_(j+1) - 2 u_j + u_(j-1)); g = 1 - 4 r sin(theta/2)**2; stable iff r <= 1/2 (g in [-1,1]); positive (maximum principle) iff r <= 1/2; at r = 1/2 g = cos(theta); at r = 1/6 the dx**2 truncation term vanishes |
| FTCS on a finite Dirichlet grid with N interior points | stable iff r <= 1/(2 cos(pi/(2(N+1)))**2) (exact, from lambda_max = 4 cos(pi/(2(N+1)))**2) |
| BTCS (backward Euler) | (1 + 2r) u_j^(n+1) - r (u_(j+1)^(n+1) + u_(j-1)^(n+1)) = u_j^n; g = 1/(1 + 4 r sin(theta/2)**2) in (0,1]; unconditionally stable, positive for all r, first order in time |
| Crank-Nicolson | g = (1 - 2 r sin(theta/2)**2)/(1 + 2 r sin(theta/2)**2) in (-1, 1]; unconditionally stable, second order, non-oscillatory (positive) iff r <= 1 (otherwise high modes alternate in sign, g -> -1 as r -> inf) |
| theta-method | g = (1 - 4 (1 - theta) r s**2)/(1 + 4 theta r s**2), s = sin(theta_k/2); unconditionally stable iff theta >= 1/2; for theta < 1/2 stable iff r <= 1/(2 (1 - 2 theta)); order 2 in time only at theta = 1/2 |
| Richardson (leapfrog in time) | u_j^(n+1) = u_j^(n-1) + 2 r (u_(j+1) - 2 u_j + u_(j-1)); g**2 + 8 r sin(theta/2)**2 g - 1 = 0 with roots -4 r s**2 +- sqrt(16 r**2 s**4 + 1), one root of modulus > 1 for every theta != 0: unconditionally unstable |
| DuFort-Frankel | (1 + 2r) u_j^(n+1) = (1 - 2r) u_j^(n-1) + 2 r (u_(j+1) + u_(j-1)); g = (2 r cos(theta) +- sqrt(1 - 4 r**2 sin(theta)**2))/(1 + 2r), \|g\| <= 1 for all r > 0 (unconditionally stable, explicit); consistent with u_t = D u_xx only if dt/dx -> 0 (truncation term -D (dt/dx)**2 u_tt, hyperbolic) |
| Saul'yev asymmetric (alternating sweeps) | (1 + r) u_j^(n+1) = (1 - r) u_j^n + r (u_(j-1)^(n+1) + u_(j+1)^n) swept left to right, mirrored on alternate steps; explicit, unconditionally stable, consistent only if dt/dx -> 0 |
| **Multi-dimensional heat equation (grid spacing h, r = D dt/h**2)** | |
| explicit FTCS in d dimensions | g = 1 - 4 r sum_(i=1..d) sin(theta_i/2)**2; stable iff r <= 1/(2d) (1/4 in 2D, 1/6 in 3D) |
| Crank-Nicolson in 2D (unfactored) | unconditionally stable, second order; one 2D Helmholtz-type solve per step |
| Peaceman-Rachford ADI (2D) | (I - (r/2) delta_x**2) u* = (I + (r/2) delta_y**2) u^n; (I - (r/2) delta_y**2) u^(n+1) = (I + (r/2) delta_x**2) u*; g = (1 - 2 r s_x**2)(1 - 2 r s_y**2)/((1 + 2 r s_x**2)(1 + 2 r s_y**2)); \|g\| <= 1 for all r (unconditionally stable, second order, tridiagonal solves only) |
| Douglas-Rachford ADI (2D) | (I - r delta_x**2)(I - r delta_y**2) u^(n+1) = (I + r**2 delta_x**2 delta_y**2) u^n (first order in dt); g = (1 + 16 r**2 s_x**2 s_y**2)/((1 + 4 r s_x**2)(1 + 4 r s_y**2)); 0 < g <= 1, unconditionally stable |
| Locally one-dimensional (LOD, fractional steps) | g = 1/((1 + 4 r s_x**2)(1 + 4 r s_y**2)) (backward Euler in each direction) in (0,1]; unconditionally stable, first order in dt (second order with Strang symmetrisation) |
| Douglas-Gunn (3D) | the three-stage ADI form is unconditionally stable in 3D with second-order accuracy (the naive extension of Peaceman-Rachford to 3D is only conditionally stable) |
| **Wave equation u_tt = c**2 u_xx** | |
| leapfrog (CTCS) | u_j^(n+1) = 2 u_j^n - u_j^(n-1) + nu**2 (u_(j+1)^n - 2 u_j^n + u_(j-1)^n); sin(omega dt/2) = nu sin(k dx/2); \|g\| = 1 iff \|nu\| <= 1; exact (no dispersion error) at nu = 1 |
| leapfrog in d dimensions (same h) | sin(omega dt/2)**2 = nu**2 sum_i sin(k_i h/2)**2; stable iff nu <= 1/sqrt(d); anisotropic phase speed for nu < 1/sqrt(d) |
| Newmark / implicit theta wave scheme | u^(n+1) - 2 u^n + u^(n-1) = nu**2 delta**2 (beta u^(n+1) + (1 - 2 beta) u^n + beta u^(n-1)); unconditionally stable iff beta >= 1/4, stable iff nu**2 (1 - 4 beta) <= 1 for beta < 1/4 (beta = 0 is leapfrog) |
| Yee staggered scheme (FDTD) | leapfrog in time of E and H on staggered grids; sin(omega dt/2)**2/(c dt)**2 = sum_i sin(k_i dx_i/2)**2/dx_i**2; stable iff c dt <= 1/sqrt(sum_i 1/dx_i**2) |
| Lax-Wendroff for the first-order system | stable iff \|nu\| <= 1 (same as scalar, applied to characteristic variables) |
| **Advection-diffusion u_t + a u_x = D u_xx** | |
| FTCS | g = 1 - 4 r sin(theta/2)**2 - i nu sin(theta); stable iff nu**2 <= 2 r and r <= 1/2 (cell Peclet number a dx/D = nu/r <= 2 for monotone behaviour) |
| upwind in advection + central in diffusion | g = 1 - nu(1 - e**(-i theta)) - 4 r sin(theta/2)**2; stable iff nu + 2 r <= 1; monotone iff nu + 2 r <= 1 |
| Cell Peclet (Reynolds) number | central differencing yields non-oscillatory steady solutions iff P = a dx/D <= 2 (coefficient of u_(j+1) in the steady stencil D/dx**2 - a/(2 dx) >= 0) |
| Scharfetter-Gummel exponential fitting | steady flux (D/dx) (B(-P) u_j - B(P) u_(j+1)) with Bernoulli function B(x) = x/(e**x - 1); exact for constant a and D, monotone for every P (M-matrix) |

Modified Equations (exact coefficients, verified by exact rational series of log g for 13 values of the parameter):
Modified Equation Method: for u_t = sum_(m >= 1) c_m ((dx)**(m-1) a) d**m u/dx**m the coefficients are c_m = [theta**m] log g(theta)/(i**m dt) rescaled, equal to the Warming-Hyett expansion when all time derivatives are eliminated using the PDE; dissipation = even-order terms, dispersion = odd-order terms
Modified Equation of FTCS Advection: u_t + a u_x = -(a**2 dt/2) u_xx - (a dx**2/6)(1 + 2 nu**2) u_xxx - (a dx**3/12) nu (2 + 3 nu**2) u_xxxx + ... (negative diffusion coefficient: unstable)
Modified Equation of Upwind: u_t + a u_x = (a dx/2)(1 - nu) u_xx - (a dx**2/6)(1 - nu)(1 - 2 nu) u_xxx + (a dx**3/24)(1 - nu)(1 - 6 nu + 6 nu**2) u_xxxx - (a dx**4/120)(1 - nu)(1 - 2 nu)(1 - 12 nu + 12 nu**2) u_xxxxx + ... (numerical viscosity a dx (1 - nu)/2, vanishes at nu = 1)
Modified Equation of Lax-Wendroff: u_t + a u_x = -(a dx**2/6)(1 - nu**2) u_xxx - (a dx**3/8) nu (1 - nu**2) u_xxxx - (a dx**4/120)(1 - nu**2)(1 + 6 nu**2) u_xxxxx - (a dx**5/48) nu (1 - nu**2) u_xxxxxx + ... (leading error dispersive, lagging phase; dissipation of order 4)
Modified Equation of Beam-Warming: u_t + a u_x = (a dx**2/6)(1 - nu)(2 - nu) u_xxx - (a dx**3/8)(1 - nu)**2 (2 - nu) u_xxxx + (a dx**4/120)(1 - nu)(2 - nu)(7 - 12 nu + 6 nu**2) u_xxxxx + ... (no u_xx term; leading error dispersive, phase leads)
Modified Equation of Fromm: u_t + a u_x = (a dx**2/12)(1 - nu)(1 - 2 nu) u_xxx - (a dx**3/8)(1 - nu)(1 - nu + nu**2) u_xxxx + ... (no u_xx term; dispersion coefficient is one half of Beam-Warming times (1 - 2 nu)/(2 - nu))
Modified Equation of Lax-Friedrichs: u_t + a u_x = (a dx/(2 nu))(1 - nu**2) u_xx + (a dx**2/3)(1 - nu**2) u_xxx - (a dx**3/(12 nu))(1 - nu**2)(1 - 3 nu**2) u_xxxx + ... (viscosity a dx (1 - nu**2)/(2 nu) is large for small nu: the scheme is overly diffusive, error ~ dx**2/dt)
Modified Equation of Leapfrog (physical mode): u_t + a u_x = -(a dx**2/6)(1 - nu**2) u_xxx - (a dx**4/120)(1 - nu**2)(1 - 9 nu**2) u_xxxxx - (a dx**6/5040)(1 - nu**2)(1 - 90 nu**2 + 225 nu**4) u_xxxxxxx + ... (only odd derivatives: purely dispersive, no dissipation)
Modified Equation of Crank-Nicolson Advection (central): u_t + a u_x = -(a dx**2/12)(2 + nu**2) u_xxx - (a dx**4/240)(2 + 10 nu**2 + 3 nu**4) u_xxxxx + ... (purely dispersive)
Modified Equation of Box Scheme: u_t + a u_x = (a dx**2/12)(1 - nu**2) u_xxx - (a dx**4/240)(1 - nu**2)(2 - 3 nu**2) u_xxxxx + ... (purely dispersive, phase leads for nu < 1)
Modified Equation of Implicit Upwind: u_t + a u_x = (a dx/2)(1 + nu) u_xx - (a dx**2/6)(1 + nu)(1 + 2 nu) u_xxx + ... (viscosity a dx (1 + nu)/2: implicit upwind is more diffusive than explicit upwind)
Modified Equation of RK4 with Central Differences: u_t + a u_x = -(a dx**2/6) u_xxx - (a dx**4/120)(1 - nu**4) u_xxxxx + (a dx**5/144) nu**5 u_xxxxxx + ... (the u_xxxxxx term is dissipative; dispersion of the spatial stencil unchanged at order dx**2)
Modified Equation of FTCS Heat: u_t = D u_xx + D (dx**2/12)(1 - 6 r) u_xxxx + D dx**4 (1/360 - r/12 + r**2/3) u_xxxxxx + ... (vanishing dx**2 term at r = 1/6)
Modified Equation of BTCS Heat: u_t = D u_xx + D (dx**2/12)(1 + 6 r) u_xxxx + D dx**4 (1/360 + r/12 + r**2/3) u_xxxxxx + ...
Modified Equation of Crank-Nicolson Heat: u_t = D u_xx + D (dx**2/12) u_xxxx + D dx**4 (1/360 + r**2/12) u_xxxxxx + ... (the dx**2 coefficient is independent of r: the time error is O(dt**2) and enters at u_xxxxxx)
Modified Equation of DuFort-Frankel Heat (space form): u_t = D u_xx + D dx**2 (1/12 - r**2) u_xxxx + D dx**4 (1/360 - r**2/3 + 2 r**4) u_xxxxxx + ... (r = D dt/dx**2 fixed; in time-derivative form u_t = D u_xx - D (dt/dx)**2 u_tt + ...)

Numerical Dispersion, Dissipation and Group Velocity (exact formulas):

| scheme | phase and group velocity, damping |
|---|---|
| **Semi-discrete advection (central 2nd order)** | |
| central, omega = (a/dx) sin(k dx) | phase velocity ratio sin(theta)/theta = 1 - theta**2/6 + ..., group velocity ratio cos(theta) (zero at theta = pi/2, equal to -1 at theta = pi: the 2dx wave travels backwards) |
| first-order upwind semi-discrete | omega = (a/dx)(sin(theta) - i(1 - cos(theta))): phase ratio sin(theta)/theta, damping rate 2 a sin(theta/2)**2/dx |
| 4th-order central (compact family see C01) | omega dx/a = (4/3) sin(theta) - (1/6) sin(2 theta); phase ratio 1 - theta**4/30 + ... |
| **Fully discrete advection** | |
| Lax-Wendroff | c_num/a = arctan(nu sin(theta)/(1 - nu**2 (1 - cos(theta))))/(nu theta) = 1 - (1 - nu**2) theta**2/6 + ...; damping per step 1 - \|g\| ~ nu**2 (1 - nu**2) theta**4/8 |
| Upwind | c_num/a = arctan(nu sin(theta)/(1 - nu + nu cos(theta)))/(nu theta) = 1 - (1 - nu)(1 - 2 nu) theta**2/6 + ...; damping 1 - \|g\| ~ nu (1 - nu) theta**2/2 |
| Beam-Warming | c_num/a = 1 + (1 - nu)(2 - nu) theta**2/6 + ... (leads the exact phase for 0 < nu < 1; lags for 1 < nu < 2) |
| Leapfrog (physical mode) | sin(omega dt) = nu sin(theta): c_num/a = arcsin(nu sin theta)/(nu theta) = 1 - (1 - nu**2) theta**2/6 + ...; group velocity ratio cos(theta)/sqrt(1 - nu**2 sin(theta)**2); the computational mode has g_2 = -conj(g_1) (alternates in sign every step, parasitic) |
| Crank-Nicolson (central) | tan(omega dt/2) = (nu/2) sin(theta): c_num/a = 2 arctan((nu/2) sin theta)/(nu theta) = 1 - (2 + nu**2) theta**2/12 + ... |
| Box | tan(omega dt/2) = nu tan(theta/2): exact dispersion at nu = 1; c_num/a = 1 + (1 - nu**2) theta**2/12 + ... |
| Lax-Friedrichs | amplitude \|g\|**2 = 1 - (1 - nu**2) sin(theta)**2; phase c_num/a = arctan(nu tan(theta))/(nu theta) for \|theta\| < pi/2 |
| **Waves** | |
| semi-discrete 1D wave | omega = (2 c/dx) \|sin(k dx/2)\|; phase ratio sin(theta/2)/(theta/2) = 1 - theta**2/24 + ...; group velocity c cos(theta/2); cutoff omega_max = 2 c/dx (Nyquist) |
| leapfrog wave | omega = (2/dt) arcsin(nu sin(theta/2)); phase ratio c_num/c = 2 arcsin(nu sin(theta/2))/(nu theta) = 1 - (1 - nu**2) theta**2/24 + ...; exact at nu = 1 |
| 2D five-point leapfrog wave | sin(omega dt/2)**2 = nu**2 (sin(k_x h/2)**2 + sin(k_y h/2)**2) (nu = c dt/h); leading phase error c_num/c = 1 - (h**2 k**2/24)((k_x**4 + k_y**4)/k**4 - nu**2) + ...: at nu = 1/sqrt(2) the error vanishes to this order along the grid diagonal and equals -h**2 k**2/48 along the axes |
| Pollution effect for Helmholtz | phase error in k*h of the 5-point scheme gives total phase error ~ k**3 h**2 L/24 over L; needs h ~ k**(-3/2) to keep a bounded error |


==================== CONSERVATION, MONOTONE AND TVD SCHEMES, BOUNDARY AND ENERGY STABILITY ====================

Conservative Schemes, Entropy and Monotone Schemes:
Conservation Form: u_j^(n+1) = u_j^n - (dt/dx)(F_(j+1/2) - F_(j-1/2)) with F_(j+1/2) = F(u_(j-p+1),...,u_(j+q)) (numerical flux); sum_j u_j dx is conserved exactly on periodic domains (telescoping) and F(u,...,u) = f(u) is consistency
Lax-Wendroff Theorem: if a consistent conservative scheme has solutions u_h bounded in l**infinity (uniformly in h) and converging a.e. to u as h -> 0, then u is a weak solution of u_t + f(u)_x = 0 (Lax-Wendroff 1960); non-conservative schemes may converge to wrong shock speeds
Entropy Condition and Entropy Inequality: weak solutions are unique under u_t + f(u)_x = 0 with an entropy pair (eta, psi): eta(u)_t + psi(u)_x <= 0 in the sense of distributions; a discrete entropy inequality eta(u_j^(n+1)) <= eta(u_j^n) - (dt/dx)(Psi_(j+1/2) - Psi_(j-1/2)) for the Kruzkov entropies implies convergence to the entropy solution
Monotone Scheme: u_j^(n+1) = H(u_(j-p),...,u_(j+q)) is monotone if dH/du_k >= 0 for all k; in conservation form F(a,b) must be nondecreasing in a and nonincreasing in b (E-scheme condition), under a CFL restriction on dt/dx
Convergence of Monotone Schemes (Harten-Hyman-Lax, Crandall-Majda): a consistent conservative monotone scheme converges to the entropy solution for scalar conservation laws; monotone schemes are l**1-contractive, l**infinity-stable, TVD for 1D, and at most first-order accurate (Godunov barrier)
Error Rate of Monotone Schemes (Kuznetsov): for BV initial data the L**1 error at time T is O(dx**(1/2)) and this rate is sharp for monotone schemes; for smooth solutions before shocks the rate is O(dx)
Godunov Flux: F(a,b) = min_(a <= u <= b) f(u) if a <= b; F(a,b) = max_(b <= u <= a) f(u) if a > b (exact Riemann solver for scalar laws); monotone under dt/dx max \|f'\| <= 1
Lax-Friedrichs Flux: F(a,b) = (f(a) + f(b))/2 - (dx/(2 dt)) (b - a) = (f(a) + f(b))/2 - (lambda/2)(b - a); monotone for dt/dx max\|f'\| <= 1; global Lax-Friedrichs uses lambda = max\|f'\| over the data range
Rusanov (Local Lax-Friedrichs) Flux: F(a,b) = (f(a) + f(b))/2 - (q/2)(b - a) with q = max(\|f'(a)\|, \|f'(b)\|) (or the maximum of \|f'\| between a and b); the simplest approximate Riemann solver (HLL with symmetric speeds +-q), entropy satisfying for convex scalar fluxes and used for systems
Engquist-Osher Flux: F(a,b) = f(0) + integral(0..a) max(f'(s),0) ds + integral(0..b) min(f'(s),0) ds; for Burgers F(a,b) = f(max(a,0)) + f(min(b,0)) (monotone; checked); equal to the Godunov flux except at transonic shocks (Burgers a = 0.5, b = -0.3: Godunov 0.125, Engquist-Osher 0.17)
Roe Flux (Linearised Riemann Solver): F(a,b) = (f(a) + f(b))/2 - \|A\| (b - a)/2 with A = (f(b) - f(a))/(b - a); for Burgers A = (a + b)/2; exact for single discontinuities but violates the entropy condition at transonic rarefactions (Burgers a = -1, b = 1: Roe 1/2, Godunov 0: a stationary expansion shock) and needs an entropy fix; not monotone
HLL Flux: F(a,b) = (s_R f(a) - s_L f(b) + s_L s_R (b - a))/(s_R - s_L) for s_L < 0 < s_R, with wave speed estimates s_L <= min f', s_R >= max f'; reduces to the pure upwind flux when s_L >= 0 or s_R <= 0; for systems with the Einfeldt/Davis speed estimates positivity-preserving
Discrete Cole-Hopf Transform (semi-discrete Burgers): if phi_j' = (nu/h**2)(phi_(j+1) - 2 phi_j + phi_(j-1)) and w_j = phi_(j+1)/phi_j then w_j' = (nu/h**2)(w_j w_(j+1) - w_j**2 - w_j/w_(j-1) + 1) (checked by random substitution): an exact linearisation of a lattice Burgers equation to the discrete heat equation
Ultradiscrete Burgers (Cellular Automaton Rule 184): u_j^(t+1) = u_j^t + min(u_(j-1)^t, 1 - u_j^t) - min(u_j^t, 1 - u_(j+1)^t), u in {0,1} reproduces the elementary cellular automaton rule 184 (traffic flow), conserving the particle number (checked); the continuum limit of the dependence u -> flux is the Burgers flux u(1 - u)
Discrete Conservation Laws for Semi-Discrete Schemes: the central scheme du_j/dt = -(f(u_(j+1)) - f(u_(j-1)))/(2 dx) conserves sum u_j dx; the energy sum u_j**2 is conserved for Burgers if the flux uses the split form (1/3)(u u_x + (u**2)_x) (Tadmor energy-conservative scheme)
Tadmor Entropy-Conservative Flux: F*(a,b) = integral(0..1) f(u(v_a + s (v_b - v_a))) ds in entropy variables v = eta'(u) (scalar case), satisfying (v_b - v_a) F* = psi(b) - psi(a) with the potential psi = v f - q; adding a numerical viscosity D (v_b - v_a) with D >= 0 gives an entropy-stable flux

TVD Schemes, Flux Limiters and Limiter Functions:
Total Variation: TV(u) = sum_j \|u_(j+1) - u_j\|; a scheme is TVD if TV(u^(n+1)) <= TV(u^n); TVD schemes are monotonicity-preserving (no new extrema) and l**infinity stable
Harten Theorem (Sufficient TVD Condition): if u_j^(n+1) = u_j^n - C_(j-1/2)(u_j - u_(j-1)) + D_(j+1/2)(u_(j+1) - u_j) with C_(j+1/2) >= 0, D_(j+1/2) >= 0 and C_(j+1/2) + D_(j+1/2) <= 1 for all j, then the scheme is TVD
Flux-Limited Lax-Wendroff Form (a > 0): u_j^(n+1) = u_j - nu(u_j - u_(j-1)) - (nu (1 - nu)/2)(phi(r_j)(u_(j+1) - u_j) - phi(r_(j-1))(u_j - u_(j-1))), r_j = (u_j - u_(j-1))/(u_(j+1) - u_j); phi = 0 gives upwind, phi = 1 gives Lax-Wendroff, phi = r gives Beam-Warming, phi = (1 + r)/2 gives Fromm
Sweby TVD Region: for 0 < nu <= 1 the flux-limited scheme is TVD if 0 <= phi(r) <= min(2 r, 2) (Sweby 1984; wider nu-dependent regions exist for nu < 1)
Second-Order TVD Region: second order at smooth extrema-free data requires phi(1) = 1 and phi lying between Beam-Warming (phi = r) and Lax-Wendroff (phi = 1); combined with TVD: min(r,1) <= phi(r) <= max(min(2 r, 1), min(r, 2)) for r > 0 (lower bound minmod, upper bound superbee; checked for all limiters below)
Symmetry of a Limiter: phi(r)/r = phi(1/r) makes the reconstruction independent of the direction in which the grid is traversed; satisfied by minmod, superbee, van Leer, MC, van Albada, OSPRE, UMIST, Sweby; Koren is not symmetric
Limiter Clipping at Extrema: any TVD limiter has phi(r) = 0 for r <= 0, so accuracy degrades to first order at smooth extrema (clipping); remedies: WENO, MP, and the extremum-preserving limiters of Suresh-Huynh
Koren Third-Order Property: phi(r) = max(0, min(2 r, (2 + r)/3, 2)) (kappa = 1/3 scheme) gives a flux-difference error O(dx**3) for smooth monotone data (verified numerically: observed order 2.9-2.95); the variant (1 + 2 r)/3 printed in some references gives only second order (observed 2.0)

Limiter Functions (formulas and exact values; all satisfy phi(1) = 1 and lie in the second-order TVD region):

| limiter | formula and values (phi(2), phi(1/2), limit r -> inf) |
|---|---|
| minmod | phi = max(0, min(1, r)); phi(2) = 1, phi(1/2) = 1/2, limit 1; most diffusive of the second-order TVD limiters |
| superbee (Roe) | phi = max(0, min(2 r, 1), min(r, 2)); phi(2) = 2, phi(1/2) = 1, limit 2; least diffusive, steepens smooth profiles into plateaus |
| van Leer | phi = (r + \|r\|)/(1 + \|r\|); phi(2) = 4/3, phi(1/2) = 2/3, limit 2; smooth, symmetric |
| monotonised central (MC, van Leer 1977) | phi = max(0, min(2 r, (1 + r)/2, 2)); phi(2) = 3/2, phi(1/2) = 3/4, limit 2 |
| van Albada | phi = (r**2 + r)/(r**2 + 1) (r > 0); phi(2) = 6/5, phi(1/2) = 3/5, limit 1; smooth, differentiable |
| Koren | phi = max(0, min(2 r, (2 + r)/3, 2)); phi(2) = 4/3, phi(1/2) = 5/6, limit 2; third order for smooth data, not symmetric |
| OSPRE (Waterson-Deconinck) | phi = 1.5 (r**2 + r)/(r**2 + r + 1) (r > 0); phi(2) = 9/7, phi(1/2) = 9/14, limit 3/2 |
| UMIST (Lien-Leschziner) | phi = max(0, min(2 r, (1 + 3 r)/4, (3 + r)/4, 2)); phi(2) = 5/4, phi(1/2) = 5/8, limit 2; limiter form of QUICK |
| Sweby family | phi = max(0, min(beta r, 1), min(r, beta)), 1 <= beta <= 2; beta = 1 minmod, beta = 2 superbee, beta = 3/2: phi(2) = 3/2, phi(1/2) = 3/4, limit 3/2 |
| first-order upwind / Lax-Wendroff / Beam-Warming / Fromm | phi = 0 / 1 / r / (1 + r)/2: none is a TVD second-order limiter (the last three leave the TVD region); LW and BW produce TV growth on a step (checked: TV 2.0 -> 2.85 and 3.21 at nu = 0.8) |
| limited schemes on a step (checked) | minmod, superbee, van Leer, MC and Koren keep TV = 2.0 exactly over 60 steps at nu = 0.8 on a square pulse |

Boundary Stability (GKS), Energy Methods and Summation by Parts:
GKS Theory (Gustafsson-Kreiss-Sundstrom): stability of a scheme on a half-line with boundary conditions requires, besides von Neumann stability of the interior scheme, that the normal-mode problem u_j^n = z**n phi_j (phi in l**2, \|z\| > 1) has no solution (no eigenvalue outside the unit disc) and no generalised eigenvalue on \|z\| = 1 with group velocity pointing into the domain
Godunov-Ryabenkii Condition: necessary for stability: the quarter-plane (half-line) problem must have no eigensolution z**n phi_j with \|z\| > 1 and phi in l**2 (no growing boundary-localised modes)
Group Velocity Criterion at Boundaries (Trefethen): a boundary closure can destabilise a scheme by reflecting a wave packet into the interior with growth when the interior group velocity points away from the boundary; the GKS normal-mode conditions are equivalent to the reflection coefficient of every boundary-incoming generalised eigenmode satisfying \|R\| <= 1
Summation-by-Parts Operator: D = P**(-1) Q with P symmetric positive definite and Q + Q**T = B = diag(-1, 0, ..., 0, 1) satisfies (u, D v)_P + (D u, v)_P = u_N v_N - u_0 v_0 (discrete integration by parts; see C01 for the matrices); the energy method then yields a bound d/dt \|u\|_P**2 = boundary terms
SBP-SAT Method: du/dt = -a D u - tau P**(-1) e_0 (u_0 - g(t)) for a > 0 with inflow at x_0: d/dt \|u\|_P**2 = -a u_N**2 + (a - 2 tau) u_0**2 + 2 tau u_0 g, dissipative iff tau >= a/2; tau = a is the characteristic (upwind-type) penalty
Energy Estimate for Upwind: sum_j (u_j^(n+1))**2 <= sum_j (u_j^n)**2 for 0 <= nu <= 1 (since the scheme is a convex combination: \|u^(n+1)\|_2 <= \|u^n\|_2 by Jensen); the inequality is strict by dissipation (1 - nu) nu sum (u_j - u_(j-1))**2
Energy Identity for Upwind: sum_j (u_j^(n+1))**2 = sum_j (u_j^n)**2 - nu (1 - nu) sum_j (u_j^n - u_(j-1)^n)**2 (exact, periodic); the dissipation term is the numerical diffusion
Energy Identity for Central Semi-Discretisation: d/dt sum_j u_j**2 = -(a/dx) sum_j u_j (u_(j+1) - u_(j-1)) = 0 on a periodic grid (skew-symmetric operator), so energy is conserved and the scheme is neutrally stable
Energy Method for Parabolic Schemes: for FTCS u^(n+1) = u^n + r delta**2 u^n on a periodic grid \|u^(n+1)\|**2 <= \|u^n\|**2 - 2 r (1 - 2 r) sum_j (u_(j+1) - u_j)**2 (using \|delta**2 u\|**2 <= 4 \|D_+ u\|**2), so the l**2 norm does not increase for r <= 1/2
Discrete Gronwall Lemma: if e^(n+1) <= (1 + C dt) e^n + dt tau then e^n <= e**(C T) (e^0 + T tau); used to convert stability plus truncation into convergence of order p
Truncation Error and Global Error: for a stable consistent scheme of orders (p, q) the global error satisfies \|u_h^n - u(t_n)\| <= K T (dx**p + dt**q) with K the stability constant (Lax-Richtmyer), assuming u in C**(p+1) (one extra derivative)
Stability of Variable-Coefficient and Nonlinear Schemes: linear stability of the frozen problem is necessary; for nonlinear conservation laws monotone/TVD and entropy-stable schemes give nonlinear stability in l**infinity/BV/L**2 respectively


==================== ITERATIVE SOLVERS, RELAXATION AND MULTIGRID FOR LATTICE PROBLEMS ====================

Relaxation Methods on the Model Problem (exact spectral radii, verified numerically):
Model Problem Matrix: A = I (x) T_N + T_N (x) I (N x N interior unknowns, 5-point Poisson, h = 1/(N+1)); eigenvalues 4 sin(j pi/(2(N+1)))**2 + 4 sin(k pi/(2(N+1)))**2, condition number cot(pi/(2(N+1)))**2 ~ 4 (N+1)**2/pi**2
Jacobi Iteration Matrix: B_J = I - D**(-1) A = (1/4)(adjacency of the grid) with eigenvalues mu_(jk) = (cos(j pi/(N+1)) + cos(k pi/(N+1)))/2; spectral radius rho_J = cos(pi/(N+1)) = 1 - pi**2 h**2/2 + O(h**4) (checked N = 5: 0.866025)
Jacobi on Rectangles: rho_J = (cos(pi/(M+1)) + cos(pi/(N+1)))/2 for an M x N interior grid; asymptotic convergence rate -ln rho_J ~ pi**2 h**2/2 (square)
Gauss-Seidel (Lexicographic): rho_GS = rho_J**2 = cos(pi/(N+1))**2 for consistently ordered matrices (Young 1950, Varga); converges twice as fast as Jacobi (checked N = 5: 0.75); red-black ordering has the same rate
SOR Optimal Parameter (Young): for a consistently ordered matrix with real Jacobi spectrum of radius rho_J < 1: omega_opt = 2/(1 + sqrt(1 - rho_J**2)); model problem: omega_opt = 2/(1 + sin(pi/(N+1)))
SOR Spectral Radius at the Optimum: rho(L_omega_opt) = omega_opt - 1 = (1 - sin(pi/(N+1)))/(1 + sin(pi/(N+1))) ~ 1 - 2 pi h (checked N = 5: omega_opt = 4/3, rho = 1/3, power-iteration rate 0.3336)
Young Relation for SOR: (lambda + omega - 1)**2 = lambda omega**2 mu**2 links every eigenvalue lambda of the SOR matrix to an eigenvalue mu of the Jacobi matrix (consistently ordered A); rho(L_omega) = ((omega mu_max + sqrt(omega**2 mu_max**2 - 4(omega - 1)))/2)**2 for omega <= omega_opt and omega - 1 for omega >= omega_opt
SOR Convergence Interval: for symmetric positive definite A, SOR converges iff 0 < omega < 2 (Ostrowski-Reich); omega = 1.5 gives rho = 0.5 and omega = 1.9 gives rho = 0.9 for N = 5 (Young relation, checked by iteration)
SSOR and Symmetric Iterations: symmetric GS/SSOR has the same rate as SOR at best but gives a symmetric preconditioner for conjugate gradients; with the optimal omega the preconditioned condition number is O(h**(-1)) (Axelsson)
Convergence Rate Table for the Model Problem (rho_J, rho_GS, omega_opt, rho_SOR, cond_2, iterations for 1e-6 reduction J / GS / SOR / CG):

| N (interior points per side) | computed values (exact formulas above) |
|---|---|
| **Spectral radii and iteration counts** | |
| N = 10 | rho_J = 0.959493, rho_GS = 0.920627, omega_opt = 1.560388, rho_SOR = 0.560388, cond = 48.37; iterations J 335, GS 168, SOR 24, CG 48 |
| N = 20 | rho_J = 0.988831, rho_GS = 0.977786, omega_opt = 1.740580, rho_SOR = 0.740580, cond = 178.06; iterations J 1231, GS 616, SOR 47, CG 93 |
| N = 50 | rho_J = 0.998103, rho_GS = 0.996210, omega_opt = 1.884018, rho_SOR = 0.884018, cond = 1053.5; iterations J 7278, GS 3639, SOR 113, CG 225 |
| N = 100 | rho_J = 0.999516, rho_GS = 0.999033, omega_opt = 1.939676, rho_SOR = 0.939676, cond = 4133.6; iterations J 28555, GS 14278, SOR 223, CG 445 |
| N = 1000 | rho_J = 0.99999508, rho_GS = 0.99999015, omega_opt = 1.993743, rho_SOR = 0.993743, cond = 4.06e5; iterations J 2.8e6, GS 1.4e6, SOR 2202, CG 4403 |
| asymptotic work (2D, N**2 unknowns, N**2 per sweep) | Jacobi/GS: O(N**4 log(1/eps)); SOR: O(N**3 log(1/eps)); CG: O(N**3 log(1/eps)); multigrid: O(N**2) |

Conjugate Gradient and Krylov Facts for the Model Problem:
CG Error Bound: \|e_k\|_A <= 2 ((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k \|e_0\|_A with kappa = cond_2(A); for the model problem (sqrt(kappa) - 1)/(sqrt(kappa) + 1) = tan(pi/4 - pi/(2(N+1))) exactly (checked), about 1 - 2 pi/(N+1)
CG Iteration Count: k >= (sqrt(kappa)/2) ln(2/eps) ~ ((N+1)/pi) ln(2/eps) iterations for relative A-norm error eps; N = 100: 445 iterations for 1e-6 (bound), observed counts are typically smaller because of spectrum clustering
CG Finite Termination and Eigenvalue Clusters: in exact arithmetic CG terminates in at most m steps, m = the number of distinct eigenvalues of A; the 2D model matrix has at most N(N + 1)/2 distinct eigenvalues because lambda_(jk) = lambda_(kj)
Chebyshev Semi-Iteration: with spectral bounds [lambda_min, lambda_max] of the preconditioned operator the error reduces like 1/T_k((lambda_max + lambda_min)/(lambda_max - lambda_min)) ~ 2 ((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k, needs eigenvalue bounds but no inner products (parallel)
Preconditioned CG Condition Numbers (model problem): none: O(h**(-2)); Jacobi (diagonal) scaling: unchanged on constant-coefficient problems; IC(0): O(h**(-2)) with a smaller constant; modified IC (MIC): O(h**(-1)) (Gustafsson); SSOR with optimal omega: O(h**(-1)); fast Poisson solver (exact, for the model problem and spectrally equivalent operators): O(1); multigrid/BPX: O(1)
Condition Number of the Dirichlet Interval Matrix: cond_2(T_N) = cot(pi/(2(N+1)))**2 exactly; cond_2 of the 2D model matrix is the same (same extreme eigenvalues up to doubling: 8 sin**2 and 8 cos**2)
Fast Poisson Solver Cost (2D, N x N): FFT/DST diagonalisation O(N**2 log N) flops, cyclic reduction (Buneman stabilised) O(N**2 log N), FACR(l) O(N**2 log log N) with l ~ log log N cyclic-reduction steps before the FFT; banded Cholesky O(N**4) flops and O(N**3) storage; nested dissection O(N**3) flops and O(N**2 log N) storage; 3D nested dissection O(N**6) flops

Local Fourier Analysis and Multigrid (exact smoothing factors, verified by scanning high frequencies):

| smoother / fact | exact value (2D 5-point Poisson unless stated) |
|---|---|
| **Smoothing factors mu (high frequencies max(\|theta_x\|, \|theta_y\|) >= pi/2)** | |
| weighted Jacobi, omega = 1 | mu = 1 (high-frequency mode (pi, pi) is not damped): Jacobi is not a smoother |
| weighted Jacobi, omega = 4/5 (optimal in 2D) | mu = 3/5; symbol 1 - omega (1 - (cos theta_x + cos theta_y)/2) |
| weighted Jacobi, omega = 2/3 | mu = 2/3 in 2D (1/3 in 1D, where omega = 2/3 is optimal) |
| weighted Jacobi, omega = 1/2 | mu = 3/4 in 2D, 1/2 in 1D |
| weighted Jacobi in 1D, omega = 2/3 | mu = 1/3 (optimal in 1D: the symbol 1 - omega (1 - cos theta) equals 1/3 at theta = pi/2 and -1/3 at theta = pi) |
| Gauss-Seidel lexicographic, 2D | mu = 1/2 (grid scan 0.49998 at theta = (pi/2, arccos 4/5)) |
| Gauss-Seidel lexicographic, 1D | mu = 1/sqrt(5) = 0.4472 |
| red-black Gauss-Seidel, 2D | mu = 1/4 (textbook value, Brandt; not machine-checked here) |
| **Multigrid cost** | |
| work of one V-cycle per fine-grid point | (cost per sweep) * 1/(1 - 2**(-d)): 4/3 in 2D, 8/7 in 3D (geometric series over coarse grids) |
| work of one W-cycle per fine-grid point | 1/(1 - 2*2**(-d)): 2 in 2D, 4/3 in 3D |
| full multigrid (FMG) | O(N**d) total work (about 2 V-cycle costs per level geometric sum), error reduced to discretisation level |
| asymptotic multigrid convergence | h-independent contraction factor rho_MG < 1 with \|e\|_A reduction per cycle ~ 0.05-0.2 for Poisson with red-black GS V(1,1) (textbook range) |

Multigrid and Domain Decomposition Theory (standard statements with conditions):
Two-Grid Convergence Factor: M_TG = S**nu2 (I - P A_H**(-1) R A) S**nu1; the smoothing property \|A S**nu\|_2 <= C h**(-2) eta(nu) (eta(nu) -> 0) and the approximation property \|A**(-1) - P A_H**(-1) R\|_2 <= C h**2 give \|M_TG\| <= C eta(nu1) independent of h (Hackbusch)
Coarse-Grid Correction Operator: e^(new) = (I - P A_H**(-1) R A) e with Galerkin coarse operator A_H = R A P (R = P**T) gives a projection that is A-orthogonal; for bilinear P the Galerkin coarse operator of the 5-point Laplacian is the 9-point stencil
Full Weighting and Bilinear Interpolation: full weighting R = (1/4) P**T in 2D (stencil [1 2 1; 2 4 2; 1 2 1]/16) is the Galerkin-compatible adjoint of bilinear interpolation P
Additive Schwarz (two-level): condition number kappa(M**(-1) A) <= C (1 + H/delta) independent of h and the number of subdomains (Dryja-Widlund), with H the subdomain diameter and delta the overlap; one-level: kappa = O(H**(-2) (1 + H/delta))
Schur Complement Preconditioning (non-overlapping): kappa(S) = O(1/(H h)) for the interface problem of the model problem and O((1 + log(H/h))**2) for balancing Neumann-Neumann/FETI-DP with coarse correction (Dryja-Smith-Widlund)


==================== DISCRETE INTEGRABLE SYSTEMS, LATTICE EQUATIONS AND SOLITONS ====================

Toda Lattice (verified by integration, Lax identity and substitution):
Toda Lattice Equations: q_n'' = e**(-(q_n - q_(n-1))) - e**(-(q_(n+1) - q_n)) (p_n = q_n'), Hamiltonian H = sum_n (p_n**2/2 + V(q_(n+1) - q_n)) with V(r) = e**(-r) + r - 1; nearest-neighbour exponential interaction (Toda 1967)
Toda Lattice Linearisation: for small displacements V(r) = r**2/2 - r**3/6 + r**4/24 - ... and the chain reduces to the harmonic lattice omega = 2 \|sin(k/2)\| (sound speed 1); matching the Fermi-Pasta-Ulam-Tsingou potential r**2/2 + (alpha/3) r**3 + (beta/4) r**4 gives alpha = -1/2, beta = 1/6
Flaschka Variables: a_n = (1/2) e**(-(q_(n+1) - q_n)/2), b_n = -p_n/2 turn the Toda lattice into a_n' = a_n (b_(n+1) - b_n), b_n' = 2 (a_n**2 - a_(n-1)**2)
Toda Lax Pair: L f(n) = a_n f(n+1) + a_(n-1) f(n-1) + b_n f(n) (Jacobi matrix), P f(n) = a_n f(n+1) - a_(n-1) f(n-1); dL/dt = [P, L] (checked on a random periodic state, residual 3e-11); the spectrum of L is conserved (isospectral flow)
Toda Conserved Quantities: tr L**k for all k (periodic chain of N particles gives N independent integrals in involution); tr L = -(1/2) sum p_n, tr L**2 = sum (b_n**2 + 2 a_n**2) = H/2; checked: H, sum p, tr L**3, tr L**4 conserved to 1e-12 over t in [0, 3] for N = 6
Toda Integrability: the periodic Toda lattice is Liouville integrable with N commuting integrals (Henon, Flaschka 1974); its spectral curve w**2 = Delta(lambda)**2 - 4, with Delta the Floquet discriminant (trace of the one-period monodromy matrix), is hyperelliptic of genus N - 1
Toda One-Soliton: with r_n = e**(-(q_n - q_(n-1))): r_n(t) = 1 + sinh(kappa)**2 / cosh(kappa n - t sinh(kappa))**2 solves (ln r_n)'' = r_(n+1) + r_(n-1) - 2 r_n (checked); speed sinh(kappa)/kappa > 1 (supersonic), amplitude sinh(kappa)**2, width ~ 1/kappa
Toda Hirota Bilinear Form: r_n = tau_(n+1) tau_(n-1)/tau_n**2 = 1 + (ln tau_n)'' with tau_n tau_n'' - (tau_n')**2 = tau_(n+1) tau_(n-1) - tau_n**2; one-soliton tau_n = 1 + e**(2(kappa n - t sinh kappa)) (checked by finite differences); N-soliton tau_n is a Wronskian/Casorati determinant
Toda and the QR Algorithm: the Toda flow on tridiagonal matrices is the continuous-time QR (Symes 1982, Deift-Nanda-Tomei): the time-1 map sampled at integers equals the QR iteration of exp(L); b_n converge to the eigenvalues in sorted order, a_n -> 0 as t -> inf for the open chain
Toda Continuum and KdV Limits: for long-wavelength small-amplitude data the Toda lattice reduces to the Boussinesq and (one-way) KdV equation; the Fermi-Pasta-Ulam-Tsingou chain also (Zabusky-Kruskal 1965), with the Toda chain as the integrable member
Toda Open Chain Asymptotics: for sufficiently fast decaying data the solution splits as t -> inf into a finite number of solitons and a decaying dispersive part (Kruger-Teschl, via the inverse scattering transform for the Jacobi operator L); collisions only phase-shift the solitons
Fermi-Pasta-Ulam-Tsingou Chain: H = sum p_n**2/2 + (r_n)**2/2 + (alpha/3) r_n**3 (alpha-FPUT) or + (beta/4) r_n**4 (beta-FPUT), r_n = q_(n+1) - q_n; non-integrable; near-recurrences at low energy (Fermi-Pasta-Ulam-Tsingou 1955, explained by KdV/mKdV solitons and Toda proximity)
Frenkel-Kontorova (Discrete Sine-Gordon) Chain: q_n'' = q_(n+1) + q_(n-1) - 2 q_n - sin(q_n) with energy E = sum (p_n**2/2 + (q_(n+1) - q_n)**2/2 + 1 - cos(q_n)) conserved (checked, rate 1e-14); non-integrable: kinks are pinned by the Peierls-Nabarro barrier and radiate phonons when moving

Volterra, Ablowitz-Ladik and Related Lattices:
Volterra (Lotka-Volterra, Kac-van Moerbeke) Lattice: a_n' = a_n (a_(n+1) - a_(n-1)); conserved (periodic, checked): sum_n a_n, sum_n (a_n**2/2 + a_n a_(n+1)), and sum_n ln a_n (from d/dt ln a_n = a_(n+1) - a_(n-1) telescoping)
Volterra-Toda Relationship: the Kac-van Moerbeke (Volterra) lattice is the square root of the Toda lattice: the Toda Jacobi operator arises from the Volterra Lax operator by a Miura-type transformation (Henon 1974, Kac-van Moerbeke 1975; see Teschl, Jacobi Operators and Completely Integrable Nonlinear Lattices); definition level
Ablowitz-Ladik Lattice: i q_n' = (q_(n+1) + q_(n-1))(1 + sigma \|q_n\|**2) - 2 q_n (sigma = +1 focusing, -1 defocusing; with the standard form i q_n' = q_(n+1) - 2 q_n + q_(n-1) + sigma \|q_n\|**2 (q_(n+1) + q_(n-1))); integrable discretisation of cubic NLS (Ablowitz-Ladik 1975)
Ablowitz-Ladik Conserved Quantities: sum_n ln(1 + sigma \|q_n\|**2) and sum_n (q*_n q_(n+1) + q_n q*_(n+1)) are conserved (both checked to 1e-13 for sigma = +-1, N = 7 periodic); the plain l**2 norm is NOT conserved (checked: 1.087 -> 1.158)
Ablowitz-Ladik Lax Pair: v_(n+1) = [[z, q_n], [r_n, 1/z]] v_n with r_n = -+ q*_n (sign set by the nonlinearity sign) and an associated time evolution; the AL scattering problem is the discrete analogue of the Zakharov-Shabat problem (Ablowitz-Ladik 1975)
Ablowitz-Ladik Bright Soliton: q_n(t) = sinh(beta) sech(beta n + 2 t sin(k) sinh(beta)) e**(i(k n - t(2 cos(k) cosh(beta) - 2))) solves the focusing equation (checked by substitution); sum_n ln(1 + \|q_n\|**2) = 2 beta (checked); soliton velocity -2 sin(k) sinh(beta)/beta
Discrete Nonlinear Schroedinger Equation (DNLS): i q_n' = -(q_(n+1) + q_(n-1) - 2 q_n) - g \|q_n\|**2 q_n; non-integrable; conserved sum \|q_n\|**2 and H = sum (\|q_(n+1) - q_n\|**2 - (g/2) \|q_n\|**4) (checked to 1e-13); supports discrete breathers (Aubry-MacKay anti-continuum limit) and self-trapping
Discrete Breathers: time-periodic, spatially localised solutions of DNLS and FPUT-type lattices exist near the anti-continuum limit (weak coupling) by implicit function theorem (MacKay-Aubry 1994); they are generic in nonlinear lattices with a bounded phonon band
Discrete-Time Toda (qd Algorithm): the discrete-time Toda equation is the Rutishauser qd algorithm: q_k^(n+1) + e_(k-1)^(n+1) = q_k^n + e_k^n, q_k^(n+1) e_k^(n+1) = q_(k+1)^n e_k^n; conserved (checked, 4 steps): sum_k (q_k + e_k) and prod_k q_k (the LR transformation of a tridiagonal matrix)
Calogero-Moser Particle System: H = sum p_i**2/2 + sum_(i<j) g**2/(x_i - x_j)**2 is Lax-integrable with N independent integrals tr L**k (Moser 1975); the hyperbolic and elliptic generalisations (Ruijsenaars-Schneider relativistic versions) are also integrable; definition level

Discrete Integrable Partial Difference Equations on Z**2 (ABS classification, verified by 3D consistency):
Lattice Equation Notation: x = x_(n,m), x_1 = x_(n+1,m), x_2 = x_(n,m+1), x_12 = x_(n+1,m+1); a quad equation Q(x, x_1, x_2, x_12; alpha_1, alpha_2) = 0 affine-linear in each argument, with lattice parameters alpha_i attached to the directions
Consistency Around the Cube (3D Consistency): equation Q is 3D-consistent if, given x, x_1, x_2, x_3, the values x_12, x_13, x_23 computed from the faces determine x_123 uniquely from all three remaining faces (integrability criterion of Adler-Bobenko-Suris and Nijhoff-Walker); checked below on random data
ABS List (Adler-Bobenko-Suris 2003): the affine-linear, D4-symmetric, 3D-consistent quad equations with the tetrahedron property are Q4, Q3, Q2, Q1, H3, H2, H1, A2, A1 (nine equations; Q4 is the Adler equation on an elliptic curve and the others are degenerations)
H1 (Lattice Potential KdV): (x - x_12)(x_1 - x_2) = alpha_1 - alpha_2; 3D-consistent (checked to 2e-16); linear solution x_(n,m) = c_1 n + c_2 m + c_0 for alpha_1 - alpha_2 = c_2**2 - c_1**2; reduces to the KdV equation in the continuum limit
H2: (x - x_12)(x_1 - x_2) + (alpha_2 - alpha_1)(x + x_1 + x_2 + x_12) + alpha_2**2 - alpha_1**2 = 0; 3D-consistent (checked to 4e-16)
H3 (delta = 0): alpha_1 (x x_1 + x_2 x_12) - alpha_2 (x x_2 + x_1 x_12) = 0; 3D-consistent (checked exactly), the multiplicative form of the lattice potential mKdV
Q1 (delta): alpha_1 (x - x_2)(x_1 - x_12) - alpha_2 (x - x_1)(x_2 - x_12) + delta**2 alpha_1 alpha_2 (alpha_1 - alpha_2) = 0; 3D-consistent for any delta (checked, delta = 0.7), the cross-ratio equation for delta = 0 (lattice Schwarzian KdV, discrete cross-ratio of four points on a quad)
Cross-Ratio Equation: (x - x_1)(x_12 - x_2)/((x_1 - x_12)(x_2 - x)) = alpha_1/alpha_2 is Q1(0) written as a cross-ratio condition; invariant under Moebius transformations of x
A1 and Q2, Q3, Q4: A1 (delta): alpha_1 (x + x_2)(x_1 + x_12) - alpha_2 (x + x_1)(x_2 + x_12) - delta**2 alpha_1 alpha_2 (alpha_1 - alpha_2) = 0 is 3D-consistent (checked to 7e-16, delta = 0.6); Q2, Q3, Q4 contain more terms and elliptic-function parametrisations (Q4 = Adler's equation); definition level
Hirota Discrete KdV: the lattice potential KdV (H1) is Hirota's 1977 discrete analogue of the KdV equation; N-soliton solutions via Casorati determinants; Backlund transformations are the lattice equations themselves (Nijhoff-Walker)
Periodic Reductions of Lattice Equations: restricting a 3D-consistent lattice equation to a periodic sublattice gives QRT and discrete Painleve maps (Papageorgiou-Nijhoff-Capel); definition level
QRT Maps and Invariants: the symmetric QRT map x_(n+1) = (f_1(x_n) - x_(n-1) f_2(x_n))/(f_2(x_n) - x_(n-1) f_3(x_n)) has a biquadratic invariant (Quispel-Roberts-Thompson 1988); the McMillan map x_(n+1) + x_(n-1) = 2 mu x_n/(1 + x_n**2) conserves I = x_n**2 x_(n+1)**2 + x_n**2 + x_(n+1)**2 - 2 mu x_n x_(n+1) (checked on 5 iterates, constant 0.1225)
Discrete Painleve Equations: d-PI: x_(n+1) + x_n + x_(n-1) = (alpha n + beta)/x_n + gamma; d-PII: x_(n+1) + x_(n-1) = (z_n x_n + a)/(1 - x_n**2) with z_n = alpha n + beta; singularity confinement is the discrete analogue of the Painleve property (Grammaticos-Ramani-Papageorgiou 1991); definition level
Ultradiscretisation: the limit eps -> 0 of eps ln(e**(a/eps) + e**(b/eps)) = max(a,b) maps sum/product to max/sum and turns discrete integrable equations into cellular automata (Tokihiro-Takahashi-Matsukidaira-Satsuma 1996); verified numerically: eps = 0.01 gives max(2,3) = 3.0000
Box-Ball System: balls on a line, carrier moves left to right, picks up a ball in an occupied box and drops one in an empty box if carrying; solitons are runs of k adjacent balls moving k boxes per time step (checked: sizes 3 and 2 move at speeds 3 and 2); ultradiscrete KdV (Takahashi-Satsuma 1990)
Box-Ball Conserved Quantities: number of balls, and the soliton content (the sizes of the Young-diagram rows from the Greene-Kleitman decomposition) are conserved; collisions only shift positions (phase shifts)
Rule 184 and Ultradiscrete Burgers: elementary cellular automaton rule 184 is the ultradiscrete Burgers equation u_j' = u_j + min(u_(j-1), 1 - u_j) - min(u_j, 1 - u_(j+1)) (checked on 30 steps of 40 sites): conserves the number of 1s and models traffic flow (particles move right if the next site is empty)

==================== CELLULAR AUTOMATA AND LATTICE BOLTZMANN DEFINITIONS WITH EXACT MOMENTS ====================

Cellular Automata and Lattice-Gas Definitions:
Elementary Cellular Automaton: x_j^(t+1) = f(x_(j-1)^t, x_j^t, x_(j+1)^t) on Z or a ring with states 0/1; Wolfram rule number R = sum_(a,b,c) f(a,b,c) 2**(4a + 2b + c); 256 rules; local, synchronous, deterministic
Rule 90: x_j^(t+1) = x_(j-1)^t XOR x_(j+1)^t generates Pascal's triangle modulo 2 (Sierpinski gasket): from a single 1, x_(j)^t = C(t, k) mod 2 at j = 2k - t (checked for t <= 15); linear over GF(2), so superposition holds
Rule 150: x_j^(t+1) = x_(j-1) XOR x_j XOR x_(j+1) (sum modulo 2); additive: the evolution of the XOR of two configurations is the XOR of the evolutions (checked)
Rule 110: Turing complete elementary cellular automaton (Cook 2004, announced by Wolfram); rule 30 is the standard chaotic pseudo-random generator rule
Conway Game of Life: two-dimensional automaton on Z**2 with Moore neighbourhood, B3/S23 (birth with 3 neighbours, survival with 2 or 3); Turing complete; not a PDE discretisation but a prototypical lattice dynamical system
Linear Cellular Automata as Difference Equations: over the finite field or ring Z_m the state is a Laurent polynomial x(z) = sum_j x_j z**j and a linear rule acts by multiplication x^(t) = f(z)**t x^(0) (rule 90: f = z + 1/z over GF(2); rule 150: f = z + 1 + 1/z); evolution analysed by polynomial algebra
HPP Lattice Gas: square lattice with four unit velocities, particles exclude per link; collision: head-on pair exchanges axis (E+W <-> N+S); conserves mass and momentum but the hydrodynamics are anisotropic (lattice tensor of rank 4 is not isotropic), no Galilean-correct Navier-Stokes limit
FHP Lattice Gas: triangular lattice with six unit velocities; two-body and three-body collisions conserve mass and momentum; the rank-4 lattice tensor is isotropic, hydrodynamic limit is Navier-Stokes with a non-Galilean factor g(rho) (Frisch-Hasslacher-Pomeau 1986)

Lattice Boltzmann Lattices (exact weights and moments, verified with rational arithmetic):

| lattice | weights, speed of sound, moment identities |
|---|---|
| **Common isotropy identities** | |
| rank 0, 1, 2 | sum_i w_i = 1, sum_i w_i c_i = 0, sum_i w_i c_i c_i = c_s**2 I with c_s**2 = 1/3 for all lattices below (checked) |
| rank 3, 4 | sum_i w_i c_i c_i c_i = 0 and sum_i w_i c_ia c_ib c_ic c_id = c_s**4 (delta_ab delta_cd + delta_ac delta_bd + delta_ad delta_bc) for all lattices below (checked symbolically for all index combinations) |
| **Lattices** | |
| D1Q3 | c in {0, +-1}, w = (2/3, 1/6, 1/6), c_s**2 = 1/3 |
| D2Q9 | c = (0,0), (+-1,0), (0,+-1), (+-1,+-1); w = 4/9 (rest), 1/9 (4 axis), 1/36 (4 diagonal); c_s**2 = 1/3 |
| D3Q15 | c = (0,0,0), (+-1,0,0) perms (6), (+-1,+-1,+-1) (8); w = 2/9, 1/9 (6), 1/72 (8); c_s**2 = 1/3 |
| D3Q19 | c = (0,0,0), 6 axis, 12 edge-diagonals (+-1,+-1,0) perms; w = 1/3, 1/18 (6), 1/36 (12); c_s**2 = 1/3 |
| D3Q27 | all c in {0,+-1}**3; w = 8/27 (rest), 2/27 (6 axis), 1/54 (12 edge), 1/216 (8 corner); c_s**2 = 1/3 |
| **Equilibrium and relaxation** | |
| second-order equilibrium | f_i**eq = w_i rho (1 + c_i.u/c_s**2 + (c_i.u)**2/(2 c_s**4) - u.u/(2 c_s**2)) = w_i rho (1 + 3 c_i.u + 9 (c_i.u)**2/2 - 3 u.u/2) (lattice units, c = 1) |
| equilibrium moments D2Q9 and D3Q19 | sum f_i**eq = rho, sum f_i**eq c_i = rho u, sum f_i**eq c_ia c_ib = rho (u_a u_b + c_s**2 delta_ab) exactly; for D2Q9 also sum f_i**eq c_ia c_ib c_ic = rho c_s**2 (u_a delta_bc + u_b delta_ac + u_c delta_ab) (checked with rational arithmetic) |
| BGK collision | f_i(x + c_i dt, t + dt) = f_i - (f_i - f_i**eq)/tau; stable only for tau > 1/2 |
| viscosity from Chapman-Enskog | shear viscosity nu = c_s**2 (tau - 1/2) dt = (2 tau - 1)/6 in lattice units (dx = dt = 1); recovers the weakly compressible Navier-Stokes equations with O(Ma**2) compressibility error |
| accuracy and scaling | second order in dx at diffusive scaling dt ~ dx**2, Mach number Ma = u/c_s << 1; LBM is an explicit scheme with local collision and nearest-neighbour streaming |
| bounce-back boundary | f_(i-bar)(x_b, t + dt) = f_i^*(x_b, t) (no-slip at the link midpoint to second order for the halfway variant) |
| collision invariants | mass sum f_i and momentum sum f_i c_i are conserved by BGK collision (mass and momentum moments of f**eq match f) |


==================== HEAT KERNELS BY IMAGES, SPECTRAL DENSITIES AND EXACT SMALL CASES ====================

Images, Traces and Biased Walks (exact, verified numerically):
Heat Kernel on a Ring by Images: for the cycle Z_N with generator the second difference, p_t^(ring)(x) = sum_(m in Z) p_t(x + m*N) = (1/N) sum_(k=0..N-1) e**(-t(2 - 2 cos(2 pi k/N))) cos(2 pi k x/N) with p_t(n) = e**(-2t) I_n(2t) (checked N = 7, t = 0.9, error 1e-12)
Heat Kernel on a Dirichlet Interval by Images: nodes 1..N with zeros at 0 and N + 1: p_t^D(x,y) = sum_(m in Z) (p_t(x - y + 2m(N+1)) - p_t(x + y + 2m(N+1))) = (2/(N+1)) sum_(k=1..N) e**(-4 t sin(k pi/(2(N+1)))**2) sin(k pi x/(N+1)) sin(k pi y/(N+1)) (checked N = 6)
Heat Kernel on a Neumann Interval (cell-centred) by Images: p_t^N(x,y) = sum_m (p_t(x - y + 2 m N) + p_t(x + y - 1 + 2 m N)) for cells 1..N with reflecting walls at 1/2 and N + 1/2, equal to the DCT-II expansion (1/N) sum_k (2 - delta_(k0)) e**(-4 t sin(k pi/(2N))**2) cos(k pi (x - 1/2)/N) cos(k pi (y - 1/2)/N) (checked N = 6)
Heat Trace on a Dirichlet Interval: sum_(k=1..N) e**(-4 t sin(k pi/(2(N+1)))**2) = sum_(x=1..N) sum_m (p_t(2m(N+1)) - p_t(2x + 2m(N+1))) (exact, checked N = 5, t = 0.9: 1.45957); for t << N**2 the terms with m != 0 are negligible and the trace is about N p_t(0) - sum_(x=1..N) p_t(2x)
Laplace Transform of the Bessel Heat Kernel: integral(0..inf) e**(-s t) I_n(2t) dt = rho**\|n\|/sqrt(s**2 - 4) with rho = (s - sqrt(s**2 - 4))/2 for s > 2 (the 1D lattice resolvent; checked s = 3, n = 0 and 2)
Biased Continuous-Time Walk: du_n/dt = lambda u_(n-1) + mu u_(n+1) - (lambda + mu) u_n with u(0) = delta_0 has u_n(t) = e**(-(lambda + mu) t) (lambda/mu)**(n/2) I_n(2 sqrt(lambda mu) t) (Skellam distribution of N_1 - N_2 with N_1 ~ Poisson(lambda t), N_2 ~ Poisson(mu t)); mean (lambda - mu) t, variance (lambda + mu) t (checked)
Biased Discrete-Time Walk: P(S_n = x) = C(n, (n + x)/2) p**((n + x)/2) q**((n - x)/2) for n + x even (p right, q = 1 - p left); recurrent iff p = 1/2; for p != q the expected number of returns is 1/\|p - q\| - 1
Gambler's Ruin with Bias (exact, p right, q = 1 - p, r = q/p != 1): P_x(hit N before 0) = (1 - r**x)/(1 - r**N) and E_x[T] = x/(q - p) - (N/(q - p))(1 - r**x)/(1 - r**N) (both checked with exact rational linear solves, p = 3/5, N = 8)
Hitting Time Theorem (Ballot): for the simple symmetric walk on Z the first passage time T_a to level a >= 1 has P(T_a = n) = (a/n) C(n, (n + a)/2) 2**(-n) (n + a even); generating function E[z**(T_a)] = ((1 - sqrt(1 - z**2))/z)**a (checked exactly for a = 1, 2, 3 and n <= 14)
Hitting Times on the Cycle: for the simple random walk on the cycle C_N the expected hitting time from distance k is E_k[T_0] = k (N - k) (checked exactly, N = 7); the expected cover time is N (N - 1)/2 (Aldous-Fill)
Closed Walks by the Trace Formula: the number of closed walks of length n at a vertex of the cycle C_N equals (1/N) sum_(k=0..N-1) (2 cos(2 pi k/N))**n (checked N = 5, 8, n = 2, 4, 6); for the torus C_M x C_N the product of the two traces
Pseudoinverse of the Cycle Laplacian: (L_(C_N)**+)(0, j) = (N**2 - 1)/(12 N) - j (N - j)/(2 N) (exact, checked N = 7), consistent with R_eff(0, j) = j (N - j)/N = (L**+)(0,0) + (L**+)(j,j) - 2 (L**+)(0,j)
Expected Range of the Walk: E[R_n] ~ sqrt(8 n/pi) for the simple walk on Z, ~ pi n/ln n on Z**2 (Dvoretzky-Erdos), and ~ n (1 - p(d)) = n/u(d) for d >= 3 (e.g. 0.659463 n on Z**3)
Expected Exit Time and Harmonic Measure on Squares (exact rational, simple walk started at the centre of the n x n interior block): n = 1: E[tau] = 1; n = 3: E[tau] = 9/2, harmonic measure along the top side (1/16, 1/8, 1/16); n = 5: E[tau] = 135/13, top side (3/104, 3/52, 1/13, 3/52, 3/104); every side carries total 1/4 by symmetry
Return Probabilities (exact): P(S_(2n) = 0) on Z: 1/2, 3/8, 5/16, 35/128, 63/256 for n = 1..5; on Z**2: 1/4, 9/64, 25/256, 1225/16384 for n = 1..4; on Z**3: 1/6, 5/72, 155/3888, 2485/93312 for n = 1..4 (from the closed-walk counts 6, 90, 1860, 44730 over 6**(2n))

Densities of States (exact):
Density of States on Z: for -Delta_h with eigenvalue E = 4 sin(k/2)**2 the density is rho(E) = 1/(pi sqrt(E (4 - E))) on (0, 4) with inverse-square-root band-edge (van Hove) singularities
Integrated Density of States on Z: N(E) = (2/pi) arcsin(sqrt(E)/2) for 0 <= E <= 4 (fraction of eigenvalues below E, checked on 2000 eigenvalues: N(1) = 0.3335 vs 1/3, N(2) = 1/2 exactly)
Density of States on Z**2: rho(E) = (1/(2 pi**2)) K(sqrt(1 - ((E - 4)/4)**2)) on (0, 8) (K complete elliptic integral of the first kind of modulus k); logarithmic van Hove singularity at the band centre E = 4; normalisation integral(0..8) rho = 1 (checked 0.99993 by quadrature) and bin mass of [1,2] matches the eigenvalue count
Van Hove Singularities on Z**3: critical points of 2 sum (1 - cos k_i) at k_i in {0, pi} give critical energies 0, 4, 8, 12; the density is continuous with square-root kinks (saddle points at E = 4 and 8) and sqrt edges at E = 0 and 12
Honeycomb Density of States: bands E = +-\|1 + e**(i k_1) + e**(i k_2)\| in [-3, 3]; the density vanishes linearly at the Dirac point E = 0 (Dirac cones at (k_1,k_2) = (+-2 pi/3, -+2 pi/3)) and has logarithmic van Hove singularities at E = +-1 (saddle points such as (pi, 0), where \|f\|**2 = 1)
Weyl Law for the Lattice Laplacian: the number of Dirichlet eigenvalues of -Delta on an L x L domain with spacing h below lambda is ~ L**2 lambda/(4 pi) for lambda h**2 << 1 (continuum Weyl) and saturates at the total count N**2 for lambda h**2 >= 8; the exact count is the number of (j,k) with 4 sin(j pi h/(2L))**2 + 4 sin(k pi h/(2L))**2 <= h**2 lambda
Resolvent Series by Closed Walks: G(0; E) = sum_(n >= 0) a_n/E**(n+1) with a_n the number of closed walks of length n at the origin; on Z**2: sum_n C(2n,n)**2/E**(2n+1) = (2/(pi E)) K(4/E) (checked E = 6 to 1e-16); large-E expansion 1/E + 4/E**3 + 36/E**5 + 400/E**7 + ...


==================== CFL AND STABILITY TABLES BY SPATIAL OPERATOR AND TIME INTEGRATOR ====================

Method-of-Lines Stability Limits for Advection (nu = a dt/dx; computed by scanning \|R(-nu s(theta))\| <= 1, bisection to 1e-7):

| spatial operator (symbol s(theta), u_t = -a D u) | maximal stable nu with forward Euler / RK2 / RK3 / RK4 (0 means unstable for every nu > 0) |
|---|---|
| **Central operators** | |
| second-order central, s = i sin(theta) | Euler 0, RK2 0, RK3 1.7321 (= sqrt 3), RK4 2.8284 (= 2 sqrt 2) |
| fourth-order central, s = i((4/3) sin(theta) - (1/6) sin(2 theta)) | Euler 0, RK2 0, RK3 1.2622, RK4 2.0612 (the maximum of the symbol is 1.372 = 2.8284/2.0612) |
| sixth-order central, s = i((3/2) sin(theta) - (3/10) sin(2 theta) + (1/30) sin(3 theta)) | Euler 0, RK2 0, RK3 1.0921, RK4 1.7834 |
| **Upwind-biased operators** | |
| first-order upwind, s = 1 - e**(-i theta) | Euler 1.0000, RK2 1.0000, RK3 1.2564, RK4 1.3926 |
| second-order upwind (Beam-Warming semi-discrete), s = (3 - 4 e**(-i theta) + e**(-2 i theta))/2 | Euler 0, RK2 0.5000, RK3 0.6281, RK4 0.6963 |
| third-order upwind-biased (2 u_(j+1) + 3 u_j - 6 u_(j-1) + u_(j-2))/6 | Euler 0, RK2 0.8741, RK3 1.6259, RK4 1.7453 |
| fifth-order upwind-biased (-2 u_(j-3) + 15 u_(j-2) - 60 u_(j-1) + 20 u_j + 30 u_(j+1) - 3 u_(j+2))/60 | Euler 0, RK2 0.1257, RK3 1.4350, RK4 1.732 |
| **Rules of thumb (derived from the tables)** | |
| central + RK2 | RK2 is weakly unstable on the imaginary axis (\|R(i y)\|**2 = 1 + y**4/4), growth only O(dt**2) per step: usable with dt ~ dx**(3/2) or with dissipation added |
| central + Euler | strongly unstable; Euler needs a dissipative (upwind or filtered) spatial operator |
| SSP and TVD Runge-Kutta | the forward-Euler CFL number c carries over: SSPRK(3,3) (Shu-Osher) has c = 1, SSPRK(5,4) c = 1.508, SSPRK(10,4) c = 6 (effective 0.6 per stage) |

Time-Integrator Facts for Semi-Discrete PDE (checked numerically):
Imaginary-Axis Stability Limits: RK3 sqrt(3) = 1.732, RK4 2*sqrt(2) = 2.828, Adams-Bashforth 2: 0 (unstable on the imaginary axis), AB3 0.722 (published 0.723), AB4 0.428 (published 0.43), leapfrog 1; these set dt <= limit/(max \|eigenvalue\|) for centred advection and wave operators
Real-Axis Stability Limits: Euler 2, RK2 2, RK3 2.5127, RK4 2.7853, AB2 1, AB3 6/11 = 0.5454, AB4 0.3; these set dt for diffusion (max eigenvalue 4 D/dx**2 so dt <= 0.5 dx**2/D for Euler/RK2, 0.628 dx**2/D for RK3, 0.696 dx**2/D for RK4)
Shu-Osher SSPRK(3,3): u1 = u + dt L(u); u2 = (3/4) u + (1/4)(u1 + dt L(u1)); u^(n+1) = (1/3) u + (2/3)(u2 + dt L(u2)); stability function R(z) = 1 + z + z**2/2 + z**3/6 (checked) with strong-stability-preserving coefficient 1
Stability of the theta-Method for Dispersive Problems: the Crank-Nicolson (theta = 1/2) scheme is unitary (\|g\| = 1) for imaginary eigenvalues for every time step, the backward Euler scheme damps; this is why CN is the standard for i u_t = H u
Cell-Centred Fully Discrete Advection-Diffusion (Courant-Peclet diagram): upwind + central is stable iff nu + 2 r <= 1, FTCS iff nu**2 <= 2 r <= 1; the cell Peclet number Pe = nu/r = a dx/D and the grid Reynolds number set the monotonicity region (Pe <= 2 for central advection)

Higher-Order Central Second Derivatives (explicit stability limits, exact rationals):

| order 2p of the central second-derivative stencil | maximal symbol lambda_max (at theta = pi), FTCS limit r_max = 2/lambda_max, leapfrog-wave limit nu_max = 2/sqrt(lambda_max) |
|---|---|
| **Table** | |
| p = 1 (second order) | lambda_max = 4, r_max = 1/2, nu_max = 1 |
| p = 2 (fourth order) | lambda_max = 16/3, r_max = 3/8, nu_max = sqrt(3)/2 = 0.8660 |
| p = 3 (sixth order) | lambda_max = 272/45, r_max = 45/136 = 0.3309, nu_max = 0.8135 |
| p = 4 (eighth order) | lambda_max = 2048/315, r_max = 315/1024 = 0.3076, nu_max = 0.7844 |
| p = 5 (tenth order) | lambda_max = 512/75, r_max = 75/256 = 0.2930, nu_max = 0.7655 |
| spectral limit p -> inf | lambda_max -> pi**2 (symbol k**2 at the Nyquist wavenumber), r_max -> 2/pi**2 = 0.2026, nu_max -> 2/pi = 0.6366 |

Schemes for Dispersive and Other Standard Equations (u_t = i u_xx type, KdV, Maxwell):
Schroedinger Crank-Nicolson: for i u_t = -u_xx (u_t = i u_xx) the scheme (1 - i (r/2) delta**2) u^(n+1) = (1 + i (r/2) delta**2) u^n gives g = (1 - 2 i r s**2)/(1 + 2 i r s**2), \|g\| = 1 exactly (unitary, unconditionally stable, second order), phase arg g = -2 arctan(2 r s**2) versus the exact -4 r s**2 (r = dt/dx**2, s = sin(theta/2)); preserves the l**2 norm exactly
Schroedinger Leapfrog (Visscher, Askar-Cakmak): u^(n+1) = u^(n-1) + 2 i r (delta**2 u^n) for i u_t = -u_xx gives g**2 + 8 i r s**2 g - 1 = 0, \|g\| = 1 iff 4 r s**2 <= 1 for all s, i.e. dt <= dx**2/4 (checked: r = 0.25 gives max \|g\| = 1.0, r = 0.26 gives 1.33); explicit, second order, three-level
Schroedinger FTCS: g = 1 - 4 i r s**2 has \|g\|**2 = 1 + 16 r**2 s**4 > 1: unconditionally unstable
Split-Step Fourier for NLS: i u_t = -u_xx + g\|u\|**2 u split into the linear step u -> F**(-1) e**(-i k**2 dt) F u and the nonlinear step u -> e**(-i g \|u\|**2 dt) u (exact for each part), Strang symmetrisation gives order 2, unconditionally stable and exactly norm-preserving, subject to resolving the nonlinear phase (g \|u\|**2 dt << 1) and aliasing
Zabusky-Kruskal KdV Scheme: u_t + u u_x + delta**2 u_xxx = 0 with leapfrog in time, (u_(j+1) + u_j + u_(j-1)) (u_(j+1) - u_(j-1))/(6 h) for the nonlinear term and (u_(j+2) - 2 u_(j+1) + 2 u_(j-1) - u_(j-2))/(2 h**3) for u_xxx; linear stability needs dt <= 2 h**3/(3 sqrt(3) delta**2) (the maximum of \|2 sin(theta) - sin(2 theta)\| is 3 sqrt(3)/2 = 2.598076, checked) plus an advective restriction
KdV Dispersion Relation (semi-discrete, central u_xxx stencil of Zabusky-Kruskal): for u_t + delta**2 u_xxx = 0 the lattice dispersion is omega(k) = -delta**2 (2 sin(k h) - sin(2 k h))/h**3 = -delta**2 k**3 (1 - k**2 h**2/4 + ...); the group velocity vanishes at cos(k h) = 1 and cos(k h) = -1/2 (k h = 2 pi/3)
Maxwell FDTD (Yee scheme): E and H staggered in space and time, update E^(n+1) = E^n + (dt/eps) curl H^(n+1/2), H^(n+3/2) = H^(n+1/2) - (dt/mu) curl E^(n+1); second order, conserves discrete divergence exactly and stable iff c dt <= (1/dx**2 + 1/dy**2 + 1/dz**2)**(-1/2) (cubic cell: c dt <= dx/sqrt(3))
2D Leapfrog Wave Anisotropy: at nu = 1/sqrt(2) and 10 points per wavelength the numerical phase speed ratio is 0.99163 along the axes and 1.00000 along the diagonal (computed from sin(omega dt/2) = nu sqrt(sin(k_x h/2)**2 + sin(k_y h/2)**2)), matching the leading error -(h**2 k**2/24)((k_x**4 + k_y**4)/k**4 - nu**2)
Arakawa Jacobian (energy and enstrophy conserving): J_A = (J^(++) + J^(+x) + J^(x+))/3 with J^(++) = [(zeta_(i+1,j) - zeta_(i-1,j))(psi_(i,j+1) - psi_(i,j-1)) - (zeta_(i,j+1) - zeta_(i,j-1))(psi_(i+1,j) - psi_(i-1,j))]/(4 h**2) and the two rotated forms; on a periodic grid sum J_A = sum psi J_A = sum zeta J_A = 0 exactly (checked to 1e-12 on random fields; each component alone fails at least one of the three) and J_A is second order (observed 1.995, 1.999)


==================== EXACT SMALL CASES, POLYNOMIAL EXACTNESS AND CONSERVED DISCRETE ENERGIES ====================

Exact Spectra of Small Cases (verified numerically to 1e-12):

| matrix | exact eigenvalues |
|---|---|
| **One-dimensional second difference T_N = tridiag(-1,2,-1)** | |
| N = 1 | 2 |
| N = 2 | 1, 3 |
| N = 3 | 2 - sqrt(2), 2, 2 + sqrt(2) |
| N = 4 | (3 - sqrt(5))/2, (5 - sqrt(5))/2, (3 + sqrt(5))/2, (5 + sqrt(5))/2 (golden-ratio values) |
| N = 5 | 2 - sqrt(3), 1, 2, 3, 2 + sqrt(3) |
| N = 6 | 2 - 2 cos(k pi/7), k = 1..6 (algebraic numbers of degree 3 with no real-radical form: casus irreducibilis) |
| N = 7 | 2 - sqrt(2 + sqrt(2)), 2 - sqrt(2), 2 - sqrt(2 - sqrt(2)), 2, 2 + sqrt(2 - sqrt(2)), 2 + sqrt(2), 2 + sqrt(2 + sqrt(2)) |
| **Two-dimensional Dirichlet 5-point matrices** | |
| 2 x 2 interior | 2, 4, 4, 6 |
| 3 x 3 interior | 4 - 2 sqrt(2) (x1), 4 - sqrt(2) (x2), 4 (x3), 4 + sqrt(2) (x2), 4 + 2 sqrt(2) (x1) |

Spanning Trees of Grids and Determinants (exact):
Spanning Tree Count by Eigenvalues: tau(P_m x P_n) = (1/(m n)) prod over (j,k) != (0,0) of (4 sin(j pi/(2m))**2 + 4 sin(k pi/(2n))**2) with 0 <= j < m, 0 <= k < n (Kirchhoff; checked 192 for 3 x 3, 100352 for 4 x 4, 557568000 for 5 x 5, 780 for 2 x 6)
Spanning Trees of the 2 x n Ladder: tau(P_2 x P_n) = ((2 + sqrt(3))**n - (2 - sqrt(3))**n)/(2 sqrt(3)) = 1, 4, 15, 56, 209, 780, 2911 for n = 1..7 (recurrence a_n = 4 a_(n-1) - a_(n-2); checked exactly for n <= 7)
Spanning Trees of the 3 x n Grid: 1, 15, 192, 2415, 30305 for n = 1..5 with recurrence a_n = 15 a_(n-1) - 32 a_(n-2) + 15 a_(n-3) - a_(n-4) (checked: 15*2415 - 32*192 + 15*15 - 1 = 30305)
Dirichlet Determinant Equals Spanning Tree Count: det(I (x) T_N + T_M (x) I) = tau(P_(M+1) x P_(N+1)) (checked M, N <= 4, e.g. 2415 for M = 2, N = 3); matrix-tree theorem with the boundary wired to a single grounded vertex
Spanning Tree Entropy of the Square Lattice: lim ln tau(P_n x P_n)/n**2 = 4 G/pi = 1.1662436 (G = Catalan constant 0.9159656, Kasteleyn/Temperley); finite values ln tau/n**2: 0.984 (n = 10), 1.076 (n = 20), 1.121 (n = 40), with a boundary correction of order -1.8 n

Effective Resistance of Small Graphs (exact rational, unit resistors):

| graph | resistance between adjacent vertices (and other pairs) |
|---|---|
| **Platonic and Petersen graphs** | |
| tetrahedron K_4 | 1/2 (all pairs) |
| octahedron | adjacent 5/12, antipodal 1/2 |
| cube Q_3 | adjacent 7/12, face diagonal 3/4, antipodal 5/6 |
| Petersen graph | adjacent 3/5 |
| cycle C_N | k (N - k)/N between vertices at distance k |
| complete graph K_n | 2/n |

Polynomial Exactness of the Lattice Laplacian and Exact Poisson Solutions (h = 1):

| statement | exact identity (checked symbolically or by exact rational solves) |
|---|---|
| **Discrete Laplacian of monomials** | |
| general power | (delta**2 x**n)(x) = sum_(m=1..floor(n/2)) 2 C(n, 2m) x**(n - 2m) (exact) |
| x**2, x**3, x**4, x**5, x**6 | 2; 6 x; 12 x**2 + 2; 20 x**3 + 10 x; 30 x**4 + 30 x**2 + 2 |
| exponentials and trigonometrics | delta**2 e**(a x) = (2 cosh(a) - 2) e**(a x); delta**2 cos(k x) = -(2 - 2 cos k) cos(k x) (exact eigenfunctions) |
| cubic exactness | the second difference differentiates polynomials of degree <= 3 exactly (h**2 u''''/12 truncation), so -u'' = f has an exact discrete solution whenever the exact solution is a cubic |
| **Exact discrete Poisson solutions on {1..M-1}, u_0 = u_M = 0** | |
| f = 1 | u_j = j (M - j)/2 (exactly the continuum parabola in lattice units): zero discretisation error |
| f = j | u_j = j (M**2 - j**2)/6 (exact cubic) |
| f = j**2 | u_j = j (M - j)(M**2 + M j + j**2 - 1)/12 (the -1 is the lattice correction; checked M = 5, 7, 9 exactly) |
| f = j**3 | u_j = -j**5/20 + j**3/12 + j (M**4/20 - M**2/12) (checked M = 5, 7, 9) |
| single mode f = sin(k x) (periodic) | u = sin(k x)/(2 - 2 cos k) versus the continuum sin(k x)/k**2: relative error (k/2)**2/sin(k/2)**2 - 1 = k**2/12 + O(k**4) (k = 0.3: 0.75e-2; k = 1: 8.77e-2) |

Exact Discrete Solutions of the Wave Equation and Conserved Energies:
Lattice d'Alembert Solution: for the leapfrog scheme u_j^(n+1) = u_(j+1)^n + u_(j-1)^n - u_j^(n-1) (nu = 1) the general solution is u_j^n = f(j + n) + g(j - n) (checked), i.e. the scheme transports exactly along both characteristics; any other nu has numerical dispersion
Leapfrog Conserved Energy: for u^(n+1) = 2 u^n - u^(n-1) + nu**2 delta**2 u^n on a periodic grid, E^(n+1/2) = (1/2) \|u^(n+1) - u^n\|**2 + (nu**2/2) <u^(n+1), -delta**2 u^n> is conserved exactly (checked to 1e-15 over 6 steps); it is positive definite exactly under the CFL stability condition (nu <= 1 in 1D)
Verlet Modified Energy: for x'' = -w**2 x the Stormer-Verlet step with step dt conserves exactly E~ = v**2/2 + (w**2/2)(1 - w**2 dt**2/4) x**2 (checked to 1e-15 for w dt = 0.52); the numerical orbit is an ellipse with sin(omega_num dt/2) = w dt/2 (stable iff w dt < 2), and the true energy oscillates by O(w**2 dt**2)
Symplectic Lattice Integrators: the Verlet/leapfrog scheme applied to Hamiltonian lattices (Toda, FPUT, Frenkel-Kontorova) is symplectic with bounded energy error O(dt**2) over exponentially long times (backward error analysis), unlike non-symplectic Runge-Kutta, whose energy drifts
Discrete Poincare and Friedrichs Inequalities: for Dirichlet data sum_j u_j**2 <= (1/lambda_1) sum_j (u_(j+1) - u_j)**2 with lambda_1 = 4 sin(pi/(2(N+1)))**2 (sharp, equality for the first sine mode); for Neumann (mean zero) the constant is lambda_1 = 4 sin(pi/(2N))**2; for the 2D Dirichlet square lambda_1 = 8 sin(pi/(2(N+1)))**2 -> 2 pi**2 h**2
Compatibility Condition for Neumann Problems: the cell-centred Neumann Poisson system -delta**2 u = f with reflecting walls is solvable iff sum_j f_j = 0 (mass balance); the solution is determined up to an additive constant

==================== BOUNDARIES, IRREGULAR DOMAINS, NONUNIFORM GRIDS, STAGGERED GRIDS ====================

Boundary Treatment and Nonuniform Grids (verified):
Nonuniform Second Derivative (three points, arms a to the right and b to the left): f''(x) ~ 2 (f(x + a)/(a (a + b)) + f(x - b)/(b (a + b)) - f(x)/(a b)) with error (a - b) f'''/3 + O(h**2): exact for quadratics (checked), first-order accurate pointwise when a != b
Shortley-Weller Discretisation: for the Poisson problem on an irregular domain with boundary arms theta_i h < h use the nonuniform second derivative in each direction; the matrix remains a symmetric-positive-definite-after-scaling M-matrix, pointwise truncation O(h) but global error O(h**2) (supraconvergence, checked order 1.02 for the pointwise error with arms 0.7 h, 1.0 h)
Supraconvergence on Smoothly Graded Grids: for x_j = x(j h) with smooth x(.) the three-point formula gives O(h**2) global error even though the pointwise truncation is O(h) (Kreiss-Manteuffel-Swartz-Wendroff-White)
Neumann Boundary by Ghost Point: u_(-1) = u_1 - 2 h g (vertex-centred) gives a second-order approximation of u'(0) = g and the end row (2 u_0 - 2 u_1)/h**2 = f_0 - 2 g/h; the one-sided first-order alternative loses one order
Cell-Centred versus Vertex-Centred Neumann: the reflecting cell-centred operator has diagonal (1,2,...,2,1) and is symmetric; the vertex-centred operator has end rows (2,-2) and is symmetrised by weights 1/2 at the end nodes; both give O(h**2) errors
Harmonic Averaging for Discontinuous Coefficients: for (a(x) u')' with piecewise constant a the cell-centred flux a_(j+1/2) = 2 a_j a_(j+1)/(a_j + a_(j+1)) (harmonic mean) reproduces the exact piecewise-linear solution at cell centres to rounding (checked 4e-16 for a jump 1 to 10); arithmetic averaging is only O(1) accurate across jumps
Mixed Derivative Stencil: u_xy ~ (u_(i+1,j+1) - u_(i+1,j-1) - u_(i-1,j+1) + u_(i-1,j-1))/(4 h**2) with error O(h**2) (checked order 2.0000)
Anisotropic Diffusion 7-Point Stencil: for a u_xx + 2 b u_xy + c u_yy with b >= 0: [b (u_(++) + u_(--)) + (a - b)(u_(+0) + u_(-0)) + (c - b)(u_(0+) + u_(0-)) - (2a + 2c - 2b) u_0]/h**2 is second order (checked) and monotone (M-matrix, discrete maximum principle) iff b <= min(a, c); the 9-point stencil with the central mixed term has corner weights of both signs (+-b/(2h**2)) and is never monotone unless b = 0
Collocated Grid Checkerboard Decoupling: the central discrete operator D_0 D_0 (two central first differences) has symbol -sin(theta)**2/h**2 which vanishes at theta = pi: the 2h-checkerboard pressure mode is in the null space, so collocated pressure-velocity schemes need Rhie-Chow interpolation
Marker-and-Cell (MAC) Staggered Grid: pressure at cell centres, u at vertical faces, v at horizontal faces; the discrete divergence-gradient product is the compact 5-point Laplacian (no checkerboard mode), and the discrete Helmholtz-Hodge decomposition is exact (div G = -L, G^T = -div)
Chorin Projection Method: u* = u^n + dt (-(u.grad)u + nu Delta u), solve Delta p = div u*/dt, u^(n+1) = u* - dt grad p; first order in time with splitting error O(dt) in the pressure; pressure Poisson requires the compatibility sum of boundary fluxes = 0
CFL for the Incompressible Navier-Stokes Explicit Step: dt <= min(dx/\|u\|_max, dx**2/(4 nu)) in 2D (advective and viscous limits; dx**2/(6 nu) in 3D), plus the Euler/RK3/RK4 stability factors of the tables above
Discrete Maximum Principle for the Heat theta-Scheme: for the 1D theta-method the coefficient of u_j^n is 1 - 2 (1 - theta) r >= 0 iff r (1 - theta) <= 1/2 (in d dimensions r (1 - theta) <= 1/(2d)); the implicit part is an M-matrix for every r, so the scheme is monotone iff r (1 - theta) <= 1/(2d) (theta = 1/2: r <= 1)
Mass and Energy Decay for the Lattice Heat Equation: with Neumann or periodic boundary conditions sum_j u_j is conserved by FTCS, BTCS and Crank-Nicolson, and sum_j u_j**2 is non-increasing iff the amplification factors satisfy \|g\| <= 1 (r <= 1/2 for FTCS); the discrete entropy sum u ln u decreases for positive-preserving schemes

Reaction-Diffusion, Travelling Waves and Coupled Map Lattices:
Lattice Fisher-KPP Front Speed: for u_t = D delta_h**2 u + r u (1 - u) on h Z the linear spreading speed is c(h) = min over lambda > 0 of (r + (2 D/h**2)(cosh(lambda h) - 1))/lambda, with c(h) = 2 sqrt(r D) (1 + r h**2/(24 D) + O(h**4)) (checked r = D = 1: h = 1 gives 2.0734, h = 0.5 gives 2.0201, h = 0.1 gives 2.00083, correction 4.16e-4 vs 4.17e-4)
Bramson Correction: the front of the pulled Fisher-KPP equation lags the linear spreading position c t by (3/(2 lambda*)) ln t with lambda* = sqrt(r/D) (continuous case), so the instantaneous front speed approaches c from below like c - 3/(2 lambda* t)
Propagation Failure in Bistable Lattices: u_n' = D (u_(n+1) + u_(n-1) - 2 u_n) + u_n (1 - u_n)(u_n - a) has a critical coupling D*(a) > 0 below which fronts are pinned (speed exactly 0) for a in (0,1) (Keener 1987, Zinner 1992), unlike the continuum with D > 0
Coupled Map Lattice (Kaneko): x_i^(t+1) = (1 - eps) f(x_i^t) + (eps/2)(f(x_(i+1)^t) + f(x_(i-1)^t)); a space-time discrete (state continuous) analogue of reaction-diffusion; the homogeneous state x_i = x^t has Fourier modes with multiplier (1 - eps (1 - cos k)) f'(x^t)
Synchronisation of Coupled Maps: for global coupling x_i^(t+1) = (1 - eps) f(x_i) + (eps/N) sum_j f(x_j) the synchronised chaotic state is transversally stable iff exp(Lyapunov exponent of f) \|1 - eps\| < 1, i.e. eps in (1 - e**(-lambda_0), 1 + e**(-lambda_0))
Continuum Limit of the Lattice Heat Equation: if u_j(t) = U(j h, t) with U smooth then h**(-2) delta**2 U = U_xx + (h**2/12) U_xxxx + ..., so the lattice heat flow is the heat flow with a fourth-order dispersive correction; the lattice diffusion coefficient D h**(-2) is bounded by 4 D/h**2 in operator norm (eigenvalues up to 4D/h**2)


==================== EXACT LATTICE VALUES, EXTRA SCHEMES AND FINITE-ELEMENT/MRT DICTIONARY ====================

Additional Exact Values on Z**2 (recursion by harmonicity and verified against 1e-9 quadrature; every value is r + s/pi with rational r, s):

| quantity | exact value |
|---|---|
| **Effective resistance R(m,n) = a(m,n)/2 (potential kernel a)** | |
| R(4,1) | -49/2 + 80/pi = 0.964791 |
| R(4,2) | 6 - 236/(15 pi) = 0.991924 |
| R(4,3) | -1/2 + 24/(5 pi) = 1.027887 |
| R(5,0) | 401/2 - 1880/(3 pi) = 1.025805 |
| R(5,1) | -140 + 6646/(15 pi) = 1.032500 |
| R(5,2) | 97/2 - 2236/(15 pi) = 1.050606 |
| R(5,3) | -8 + 998/(35 pi) = 1.076379 |
| R(5,4) | 1/2 + 40/(21 pi) = 1.106305 |
| R(5,5) | 1126/(315 pi) = 1.137832 |
| **Recursion and potential kernel** | |
| recursion rules | a(x) harmonic off the origin: a(x + e_1) + a(x - e_1) + a(x + e_2) + a(x - e_2) = 4 a(x) (x != 0); with a(0) = 0, a(1,0) = 1, a(n,n) = (4/pi) sum_(k=1..n) 1/(2k - 1) and a(n+1,n) = 2 a(n,n) - a(n,n-1) every value follows |
| killed Green function | the Green function of the simple random walk on Z**2 killed at 0 is G(x,y) = a(x) + a(y) - a(x - y) (Spitzer, standard theorem; not machine-checked here) |
| resolvent values G(0; E) = (2/(pi E)) K(4/E) | E = 4.5: 0.316235, E = 5: 0.254050, E = 6: 0.192012, E = 8: 0.134148, E = 10: 0.104406 |
| nearest-neighbour resolvent | G(1,0; E) = (E G(0; E) - 1)/4: E = 5: 0.067562, E = 6: 0.038018, E = 8: 0.018296 (from (E - adjacency) G = delta_0 at the origin) |

Closed Walks on Z**d (polynomials in d, exact, fitted to exact counts and checked for d = 1..n+2):
Closed Walks of Length 2: 2 d (steps to a neighbour and back)
Closed Walks of Length 4: 6 d (2 d - 1) = 12 d**2 - 6 d (d = 1: 6, d = 2: 36, d = 3: 90, d = 4: 168)
Closed Walks of Length 6: 20 d (6 d**2 - 9 d + 4) = 120 d**3 - 180 d**2 + 80 d (d = 1: 20, d = 2: 400, d = 3: 1860, d = 4: 5120, d = 5: 10900)
Closed Walks of Length 8: 70 d (24 d**3 - 72 d**2 + 82 d - 33) = 1680 d**4 - 5040 d**3 + 5740 d**2 - 2310 d (d = 1: 70, d = 2: 4900, d = 3: 44730, d = 4: 190120)
Closed Walks General Formula: number of closed walks of length 2n on Z**d = (2n)! sum over (k_1,...,k_d), sum k_i = n of prod (k_i!)**(-2) (multinomial count), a polynomial of degree n in d with leading coefficient (2n)!/n!
Polya Numbers for d = 9, 10, 12: u(9) = 1.067746, p(9) = 0.063448; u(10) = 1.059544, p(10) = 0.056198; u(12) = 1.047986, p(12) = 0.045789 (same quadrature and tail method as p(3..8))

Further Schemes and Their Exact Properties (verified):

| scheme | exact statement |
|---|---|
| **Equivalent forms of Lax-Wendroff** | |
| MacCormack predictor-corrector (linear a) | u* = u_j - nu(u_(j+1) - u_j), u^(n+1) = (u_j + u*_j - nu(u*_j - u*_(j-1)))/2 equals Lax-Wendroff exactly for constant coefficients (difference 1e-16) |
| Richtmyer two-step | u*_(j+1/2) = (u_j + u_(j+1))/2 - (nu/2)(u_(j+1) - u_j), u^(n+1) = u_j - nu(u*_(j+1/2) - u*_(j-1/2)) equals Lax-Wendroff exactly for constant a (difference 1e-16); for nonlinear fluxes they differ and are second order |
| **BDF2 and semi-Lagrangian** | |
| BDF2 for heat | (3 u^(n+1) - 4 u^n + u^(n-1))/(2 dt) = D delta**2 u^(n+1)/dx**2: (3 + 2 lam) g**2 - 4 g + 1 = 0 with lam = 4 r sin(theta/2)**2, g = (2 +- sqrt(1 - 2 lam))/(3 + 2 lam); \|g\| <= 1 for all r (A-stable, second order, checked); for lam > 1/2 \|g\|**2 = 1/(3 + 2 lam) |
| semi-Lagrangian advection | u_j^(n+1) = I_p[u^n](x_j - a dt) with Lagrange interpolation of degree p over p + 1 nodes centred on the foot of the characteristic: \|g\| <= 1 for every nu = a dt/dx (unconditionally stable, checked for p = 1..5 with fractional part alpha in [0,1]); p = 1 equals upwind with fractional Courant number, p = 2 equals Lax-Wendroff with fractional Courant number |
| exponential (integrating-factor) time stepping for diffusion | e**(-dt L) applied exactly to each Fourier mode: g = e**(-4 r sin(theta/2)**2): unconditionally stable, exact in time; the error is the spatial one (see modified equations) |
| **Finite-element and compact dictionary** | |
| mass matrix of linear elements | M = (h/6) tridiag(1, 4, 1) with eigenvalues (h/3)(2 + cos(k pi/(N+1))), k = 1..N (condition number tends to 3); lumped mass h I |
| weighted mass family | M_beta = tridiag(beta, 1 - 2 beta, beta): semi-discrete wave dispersion omega**2 h**2 = (2 - 2 cos(theta))/(1 - 2 beta (1 - cos(theta))); beta = 0 is the finite-difference scheme (omega**2 too small by 1 - theta**2/12), beta = 1/6 the consistent finite element mass (too large by 1 + theta**2/12; observed relative error -0.0075 and +0.0075 at theta = 0.3), beta = 1/12 is fourth order (relative error -3.4e-5 at theta = 0.3) |
| Numerov (Collatz) compact scheme | (u_(j+1) - 2 u_j + u_(j-1))/h**2 = (f_(j+1) + 10 f_j + f_(j-1))/12 for u'' = f is fourth order (observed 3.9981, 3.9995) and equals the beta = 1/12 weighted-mass form; for the Helmholtz equation it gives phase error O((k h)**4) |
| 4th-order 13-point Laplacian | (-60 u + 16 (4 nearest neighbours) - (4 neighbours at distance 2 on the axes))/(12 h**2) = Delta u + O(h**4) (observed order 4.0019, 4.0005); wide stencil, not monotone |
| **Euler equations, Roe average and MRT basis** | |
| 1D Euler system | U = (rho, rho u, E), F = (rho u, rho u**2 + p, u (E + p)), E = p/(gamma - 1) + rho u**2/2, eigenvalues u, u +- c with c**2 = gamma p/rho |
| Roe averages | u~ = (sqrt(rho_L) u_L + sqrt(rho_R) u_R)/(sqrt(rho_L) + sqrt(rho_R)), H~ likewise, c~**2 = (gamma - 1)(H~ - u~**2/2); the matrix A(u~, H~) satisfies A (U_R - U_L) = F_R - F_L exactly (checked to 1e-16 for random left and right states) |
| D2Q9 MRT orthogonal moment basis | rows 1; -4 + 3 \|c\|**2; 4 - (21/2)\|c\|**2 + (9/2)\|c\|**4; c_x; (-5 + 3 \|c\|**2) c_x; c_y; (-5 + 3 \|c\|**2) c_y; c_x**2 - c_y**2; c_x c_y are mutually orthogonal over the nine velocities (checked), with norms squared 9, 36, 36, 6, 12, 6, 12, 4, 4 (d'Humieres) |
| two-relaxation-time (TRT) magic parameter | Lambda = (tau_+ - 1/2)(tau_- - 1/2) = 3/16 makes the bounce-back wall location viscosity independent in Poiseuille flow (Ginzburg; textbook) |


==================== SPECTRAL LATTICE DIFFERENTIATION, HARMONIC POLYNOMIALS, SYSTEMS AND ABSORBING BOUNDARIES ====================

Spectral (Fourier) Differentiation on Periodic Lattices (verified numerically):
Fourier Differentiation Matrix: for N even and nodes x_j = 2 pi j/N the spectral first-derivative matrix has entries D_(ij) = (1/2) (-1)**(i-j) cot((x_i - x_j)/2) (i != j), D_(ii) = 0; it differentiates every trigonometric polynomial of degree < N/2 exactly (checked 2e-14 on sin 3x + cos 5x at N = 16) and annihilates the Nyquist cosine (checked)
Spectral Accuracy: for analytic periodic u the error of spectral differentiation decays geometrically: max error 4.3e-3, 3.8e-5, 1.8e-7, 9.6e-13 for exp(sin x) at N = 8, 12, 16, 24 (rate e**(-c N)); for u in C**m it is O(N**(-m)) (algebraic)
Spectral Operator Norms and Time Steps: the Fourier first-derivative multiplier i k, \|k\| <= N/2, has spectral radius N/2 and the second-derivative multiplier -k**2 has spectral radius (N/2)**2; explicit Runge-Kutta then needs a dt (N/2) <= 2.8284 (RK4, advection) and D dt (N/2)**2 <= 2.7853 (RK4, diffusion), i.e. dt = O(1/N) and O(1/N**2)
CFL for Fourier Pseudo-Spectral Advection: with RK4, dt <= 2.8284/(a N/2) = 5.657/(a N), i.e. a dt/dx <= 2.8284/pi = 0.900 (dx = 2 pi/N); with RK3, a dt/dx <= 1.732/pi = 0.551; the finite-difference counterpart with second order central RK4 is 2.828
Trapezoid Rule Exactness: on N equispaced periodic points the trapezoid sum (2 pi/N) sum f(x_j) integrates e**(i k x) exactly for \|k\| < N, so the lattice mean equals the Fourier coefficient with error only from coefficients at k = +-N, +-2N, ... (aliasing error), spectrally small for smooth f
Gibbs Phenomenon: Fourier partial sums of a jump (unit step amplitude 1, jump 2) overshoot by 17.898 percent of the half-jump (1.178980 observed with 201 terms; limit (2/pi) Si(pi) = 1.1789797), independent of N: spectral differentiation of discontinuous data is not convergent in the maximum norm; filtering (exponential, Lanczos sigma) restores convergence away from the jump
Aliasing Example: on N = 8 periodic points cos(7 x_j) = cos(x_j) so wavenumber 7 appears as wavenumber 1 (folding about the Nyquist wavenumber N/2 = 4); in a pseudo-spectral product of modes k_1, k_2 the result at k_1 + k_2 > N/2 is folded onto k_1 + k_2 - N
Spectral Versus Finite Difference Resolution: Fourier methods need only the Nyquist limit of 2 points per wavelength in space; with the C01 resolving criterion \|kappa' - kappa\| <= 0.01 second-order central differences need about 16 points per wavelength, fourth order 7.9, sixth order 5.8 (C01 modified-wavenumber tables)

Discrete Harmonic Polynomials on Z**2 (solved over the rationals and verified by substitution on a 7 x 7 window; the Re and Im parts of z**n corrected by lower-degree terms):
Degree-4 Harmonic Polynomials: x**4 - 6 x**2 y**2 + y**4 - 2 y**2 and 4 x**3 y - 4 x y**3 (the imaginary part Im z**4 = 4 x**3 y - 4 x y**3 is already discrete harmonic; the real part needs the correction -2 y**2, equivalently -(x**2 + y**2) plus the harmonic x**2 - y**2)
Degree-5 Harmonic Polynomials: x**5 - 10 x**3 y**2 + 5 x y**4 - 10 x y**2 and 5 x**4 y - 10 x**2 y**3 + y**5 - (10/3) y**3
Degree-6 Harmonic Polynomials: x**6 - 15 x**4 y**2 + 15 x**2 y**4 - y**6 - 5 x**4 + 5 y**4 and 6 x**5 y - 20 x**3 y**3 + 6 x y**5 - 20 x y**3
Discrete Versus Continuous Harmonic Polynomials: the leading homogeneous part of a discrete harmonic polynomial of degree n is a continuous harmonic homogeneous polynomial; the lower-order terms (the lattice corrections) are fixed up to adding lower-degree discrete harmonic polynomials (dimension 2 per degree in 2D, 1 for degree 0)

Hyperbolic Systems, Absorbing Boundaries and Radiation Conditions:
Systems u_t + A u_x = 0 with A Diagonalisable: A = R Lambda R**(-1), schemes act on the characteristic variables w = R**(-1) u; the amplification matrix of FTCS, Lax-Friedrichs, Lax-Wendroff is the scalar factor with nu replaced by nu Lambda, so stability requires the scalar condition for every eigenvalue: rho(A) dt/dx <= 1 for Lax-Friedrichs, Lax-Wendroff and leapfrog
Friedrichs (Upwind) Scheme for Systems: u_j^(n+1) = u_j - (dt/dx)(A**+ (u_j - u_(j-1)) + A**- (u_(j+1) - u_j)) with A**+- the positive and negative parts of A; stable iff rho(A) dt/dx <= 1 for symmetric A (Friedrichs positive-type scheme, l**2 contractive by convexity)
Wave Equation as a First-Order System: u_tt = c**2 u_xx becomes v_t = c**2 w_x, w_t = v_x with v = u_t, w = u_x; the eigenvalues of the flux matrix are +-c and the characteristic variables are v +- c w, so any scalar transport scheme applied to each characteristic variable gives a stable scheme under the same CFL number
Leapfrog Wave Equation as a Two-Level System: (u^(n+1), u^n) with amplification matrix [[2 - 4 nu**2 s**2, -1], [1, 0]], s = sin(theta/2): eigenvalues are roots of g**2 - 2 (1 - 2 nu**2 s**2) g + 1 = 0, \|g\| = 1 iff nu \|s\| <= 1
Radiation (Non-Reflecting) Boundary at nu = 1: for the 1D leapfrog wave scheme with nu = 1 the boundary update u_N^(n+1) = u_(N-1)^n is exactly non-reflecting for waves leaving through x_N (right-moving solution g(j - n); checked: residual 0); for nu != 1 the update is no longer exact
Mur First-Order Absorbing Boundary: u_N^(n+1) = u_(N-1)^n + ((nu - 1)/(nu + 1))(u_(N-1)^(n+1) - u_N^n), a discretisation of the one-way equation u_t + c u_x = 0 at the boundary (Engquist-Majda 1977, Mur 1981); it reduces to the exact update above at nu = 1 and its reflection coefficient at normal incidence depends on nu and the wavelength
Perfectly Matched Layer (Berenger): a layer with complex coordinate stretching x -> x + (i/omega) integral sigma(s) ds absorbs outgoing waves without reflection at the continuous level for every angle and frequency; the discrete reflection is O((sigma dx)**p) with a polynomially graded conductivity sigma(x) = sigma_max (x/d)**p (p = 2..4); definition level
Sponge Layer: a damping term -gamma(x) u_t with a smooth profile gamma(x) switched on over a distance L much longer than the wavelength absorbs outgoing waves, and the reflection decreases the more smoothly gamma rises; definition level


==================== SPECTRAL SUMS, MASSIVE GREEN FUNCTIONS, DETERMINANTS AND HALF-PLANE KERNELS ====================

Spectral Power Sums and Trigonometric Sums (exact, verified by exact rational computation or to 1e-15):
Power Sums of Eigenvalues of T_N (N >= 4): sum_k lambda_k = 2N; sum_k lambda_k**2 = 6N - 2; sum_k lambda_k**3 = 20N - 12; sum_k lambda_k**4 = 70N - 58 (traces of T_N**m; the numbers 2, 6, 20, 70 are the central binomial coefficients C(2m,m) and the constants arise from the boundary)
Inverse Power Sums of Eigenvalues of T_N: sum_k 1/lambda_k = N(N + 2)/6; sum_k 1/lambda_k**2 = N(N + 2)(2N**2 + 4N + 9)/180; sum_k 1/lambda_k**3 = N/35 + 4N**2/105 + 61 N**3/1890 + 47 N**4/2520 + 2 N**5/315 + N**6/945 (traces of T_N**(-m), fitted to exact rational values for N = 4..11)
Cosecant Sums: sum_(k=1..N) csc(k pi/(N+1))**2 = ((N+1)**2 - 1)/3 and sum_(k=1..N) csc(k pi/(N+1))**4 = ((N+1)**2 - 1)((N+1)**2 + 11)/45; sum_(k=1..N) sin(k pi/(N+1))**2 = (N + 1)/2 (all checked, N = 4, 7)
Resistance and Kirchhoff Sums: for the path with N nodes sum_(k=1..N-1) 1/(4 sin(k pi/(2N))**2) = (N**2 - 1)/6 and for the cycle sum_(k=1..N-1) 1/(4 sin(k pi/N)**2) = (N**2 - 1)/12 (nonzero Laplacian eigenvalue reciprocals; checked, N = 4, 7), giving Kf(P_N) = N (N**2 - 1)/6 and Kf(C_N) = N (N**2 - 1)/12
Zeta-Regularised Determinants of Graph Laplacians: the product of the nonzero Laplacian eigenvalues is N tau(G) with tau the number of spanning trees: det'(L_(C_N)) = N**2 (tau = N) and det'(L_(P_N)) = N (tau = 1); the Dirichlet matrix has det(T_N) = N + 1

Determinants and Massive Green Functions (exact, verified):
Dirichlet Chain with Mass: det(m**2 I + T_N) = sinh((N+1) theta)/sinh(theta) with 2 cosh(theta) = 2 + m**2 (checked N = 3, 6, m**2 = 0.7); reduces to N + 1 as m -> 0
Periodic Chain with Mass: det(m**2 I + C_N) = 2 cosh(N theta) - 2 with 2 cosh(theta) = 2 + m**2 (checked N = 3, 6); the free energy of the lattice Gaussian field on the ring
Massive Green Function on Z: G_m(n) = e**(-theta \|n\|)/(2 sinh(theta)) with 2 cosh(theta) = 2 + m**2 solves (m**2 - delta**2) G = delta_0 (exact); the correlation length is 1/theta = 1/acosh(1 + m**2/2) ~ 1/m
Massive Green Function on the Ring: G_(m,N)(n) = cosh(theta (N/2 - \|n\|))/(2 sinh(theta) sinh(N theta/2)) for 0 <= \|n\| <= N/2 (checked to 1e-16 against the matrix inverse, N = 7), obtained from G_m by images
Massive Green Function on Z**2: G(0; m**2) = (2/(pi (4 + m**2))) K(4/(4 + m**2)) (the resolvent at E = 4 + m**2); logarithmic divergence as m -> 0: G ~ (1/(4 pi)) ln(32/m**2) (checked: m**2 = 1e-6 gives 1.375198 versus 1.375198) (lattice field theory propagator, Euclidean)
Dirichlet Partition Function Interpretation: det(m**2 I - Delta_h) = the partition function of the Gaussian lattice field (product of eigenvalues), and ln det = sum over closed walks (1/n) tr(A**n) series, converging for m**2 > 0 with radius governed by the largest eigenvalue 2d of the adjacency

Hitting Probabilities and Half-Plane Kernels (exact, verified by quadrature to 1e-10):
Hitting the Origin from a Neighbour: in Z**d (d >= 3) P_(e_1)(hit 0) = G(e_1)/G(0) = (u(d) - 1)/u(d) = p(d), the Polya return probability (0.340537 for d = 3, 0.193206 for d = 4); in d <= 2 the probability is 1
Harmonic Measure of the Half-Plane: for the simple walk on Z**2 started at (0, y) with y >= 1 the position where it first hits the axis y = 0 has law H(y; x) = (1/(2 pi)) integral(-pi..pi) e**(i k x) rho(k)**y dk with rho(k) = (2 - cos k) - sqrt((2 - cos k)**2 - 1) (discrete Poisson kernel; sums to 1; decays like y/(pi x**2) for large x (checked: 3.1662e-3 versus 3.1831e-3 at x = 10, y = 1; 7.046e-4 versus 7.074e-4 at x = 30, y = 2), a Cauchy-like tail)
Half-Plane Kernel at Height 1 (exact): H(1; 0) = 1 - 2/pi = 0.363380, H(1; 1) = 2/pi - 1/2 = 0.136620, H(1; 2) = 10/(3 pi) - 1 = 0.061033, H(1; 3) = 38/(3 pi) - 4 = 0.031925 (all four checked to 1e-10; the series sum over x equals 1)
Conservation Laws of the Semi-Discrete KdV (Zabusky-Kruskal): for periodic data the scheme du_j/dt = -(u_(j+1) + u_j + u_(j-1))(u_(j+1) - u_(j-1))/(6h) - delta**2 (u_(j+2) - 2 u_(j+1) + 2 u_(j-1) - u_(j-2))/(2 h**3) conserves sum u_j and sum u_j**2 exactly (checked to 1e-15 over 1500 RK4 steps); the third invariant only approximately
Energy-Conserving Split Form of Burgers: u_t = -(1/3)(D_0(u**2) + u D_0 u) with the central difference D_0 conserves sum u_j and sum u_j**2 on periodic grids (checked 1e-15 over 1500 RK4 steps), whereas the plain conservative central form u_t = -D_0(u**2)/2 conserves only sum u_j (energy drifted from 2.82828 to 2.84911)

Higher-Order Terms of Modified Equations (continued, exact, same convention as above: coefficient of a dx**(m-1) d**m u/dx**m):
Modified Equation of Lax-Wendroff, Higher Terms: u_xxxxxx coefficient -nu (1 - nu**2)/48 (already above) and u_xxxxxxx coefficient -(1 - nu**2)(1 + 120 nu**2 - 90 nu**4)/5040
Modified Equation of Beam-Warming, Sixth Order: u_xxxxxx coefficient -(1 - nu)**2 (2 - nu)/48 (dissipative for 0 < nu < 2)
Modified Equation of Upwind, Sixth and Seventh Order: u_xxxxxx coefficient (1/720 - 31 nu/720 + nu**2/4 - 13 nu**3/24 + nu**4/2 - nu**5/6) and u_xxxxxxx coefficient (-1/5040 + nu/80 - 43 nu**2/360 + 5 nu**3/12 - 2 nu**4/3 + nu**5/2 - nu**6/7)
Modified Equation of Lax-Friedrichs, Fifth and Sixth Order: u_xxxxx coefficient -(1 - nu**2)(2 - 3 nu**2)/15 and u_xxxxxx coefficient (1 - nu**2)(2 - 15 nu**2 + 15 nu**4)/(90 nu)
Modified Equation of FTCS Advection, Fifth to Seventh Order: u_xxxxx coefficient -(1 + 20 nu**2 + 24 nu**4)/120, u_xxxxxx coefficient -(nu/45 + nu**3/6 + nu**5/6), u_xxxxxxx coefficient -(1/5040 + 13 nu**2/360 + nu**4/6 + nu**6/7)
Modified Equation of Crank-Nicolson Advection, Seventh Order: u_xxxxxxx coefficient -(1/5040 + 13 nu**2/1440 + nu**4/96 + nu**6/448) (purely dispersive, all even-derivative coefficients vanish)
Modified Equation of the Box Scheme, Seventh Order: u_xxxxxxx coefficient (17/20160 - 11 nu**2/2880 + nu**4/192 - nu**6/448) (purely dispersive)
Modified Equation of Leapfrog, Seventh Order: u_xxxxxxx coefficient -(1 - nu**2)(1 - 90 nu**2 + 225 nu**4)/5040 (already listed in the leapfrog entry)

Iteration Matrices of Block and Higher-Dimensional Relaxation (model problem):
Line (Block) Jacobi: solving each grid line exactly (tridiagonal solve) gives rho = cos(pi/(N+1))/(2 - cos(pi/(N+1))) ~ 1 - pi**2 h**2 for the N x N model problem (checked N = 5: 0.763708 by power iteration), twice as fast as point Jacobi
Line Gauss-Seidel and Line SOR: for consistently ordered block tridiagonal matrices rho_LGS = rho_LJ**2 and the optimal line SOR parameter omega = 2/(1 + sqrt(1 - rho_LJ**2)) gives rho = omega - 1 ~ 1 - 2 sqrt(2) pi h (Young's theory for block 2-cyclic matrices; improvement by sqrt(2) over point SOR)
Three-Dimensional Model Problem: for the 7-point Poisson matrix on an N x N x N cube the Jacobi spectral radius is again cos(pi/(N+1)) (average of three equal cosines), rho_GS = cos**2, omega_opt = 2/(1 + sin(pi/(N+1))); cond(A) = cot(pi/(2(N+1)))**2 as in 1D and 2D
Rectangular Model Problem: for an M x N grid rho_J = (cos(pi/(M+1)) + cos(pi/(N+1)))/2 and omega_opt = 2/(1 + sqrt(1 - rho_J**2)); anisotropic coefficients a u_xx + b u_yy replace the average by (a cos(pi/(M+1)) + b cos(pi/(N+1)))/(a + b)

==================== BENCHMARK SOLUTIONS, STENCIL SPECTRAL LIMITS AND ADDITIONAL EXACT LATTICE VALUES ====================

Exact Benchmark Solutions for Validating Lattice Schemes (residuals checked by finite differences, 1e-6 or better):

| equation and solution | exact solution and parameters |
|---|---|
| **Nonlinear evolution equations** | |
| viscous Burgers u_t + u u_x = nu u_xx | u = (u_L + u_R)/2 - ((u_L - u_R)/2) tanh((u_L - u_R)(x - s t)/(4 nu)) with s = (u_L + u_R)/2 (u_L > u_R; residual 6e-7 for u_L = 2, u_R = 0.5, nu = 0.3); the steady shock width is 4 nu/(u_L - u_R) |
| KdV u_t + 6 u u_x + u_xxx = 0 | soliton u = (c/2) sech(sqrt(c)(x - c t)/2)**2, speed c (residual 1e-6, c = 1.7) |
| Fisher-KPP u_t = u_xx + u(1 - u) | Ablowitz-Zeppetella front u = (1 + exp((x - 5 t/sqrt(6))/sqrt(6)))**(-2) with speed 5/sqrt(6) = 2.0412 (residual 4e-10); the minimal speed is 2 |
| Nagumo u_t = u_xx + u(1 - u)(u - a) | u = 1/(1 + exp((x - c t)/sqrt(2))) with c = (1 - 2 a)/sqrt(2) (residual 1e-9, a = 0.3); the front moves toward the state 0 for a < 1/2 |
| sine-Gordon u_tt - u_xx + sin u = 0 | kink u = 4 arctan(exp(gamma (x - v t))), gamma = 1/sqrt(1 - v**2) (residual 3e-7, v = 0.6) |
| heat equation u_t = u_xx | Gaussian u = exp(-x**2/(4 t))/sqrt(4 pi t) (residual 6e-9) |
| **Discrete exact solutions** | |
| lattice Cole-Hopf shock | phi_j(t) = 1 + exp(kappa j + lambda t) with lambda = (nu/h**2)(2 cosh(kappa) - 2) solves the lattice heat equation; w_j = phi_(j+1)/phi_j solves w_j' = (nu/h**2)(w_j w_(j+1) - w_j**2 - w_j/w_(j-1) + 1): a discrete Burgers shock profile |
| Toda soliton | r_n = 1 + sinh(kappa)**2 sech(kappa n - t sinh kappa)**2 (see the Toda entries) |
| Ablowitz-Ladik soliton | q_n = sinh(beta) sech(beta n + 2 t sin k sinh beta) e**(i(k n - t(2 cos k cosh beta - 2))) |
| lattice d'Alembert at nu = 1 | u_j^n = f(j + n) + g(j - n) |
| steady lattice Poiseuille flow | -nu delta**2 u = G (constant force) with no-slip u_0 = u_M = 0 has the exact discrete parabola u_j = G j (M - j)/(2 nu) (a polynomial of degree 2, reproduced exactly by the second difference) |

Spectral Limits of Standard Stencils (maximum of the symbol, scanned on a 61 point grid in each angle; sets the explicit stability limits r_max = 2/lambda_max and nu_max = 2/sqrt(lambda_max)):

| stencil (h**2 times the negative Laplacian) | lambda_max, r_max, nu_max |
|---|---|
| **Second-order and compact stencils** | |
| 2D 5-point | lambda_max = 8, r_max = 1/4 (FTCS heat), nu_max = 1/sqrt(2) (leapfrog wave) |
| 2D 9-point Mehrstellen | lambda_max = 16/3, r_max = 3/8 (a larger explicit time step than the 5-point), nu_max = sqrt(3)/2 |
| 3D 7-point | lambda_max = 12, r_max = 1/6, nu_max = 1/sqrt(3) |
| 3D 19-point Mehrstellen | lambda_max = 16/3, r_max = 3/8, nu_max = sqrt(3)/2 (the same value as the 2D 9-point operator; scanned) |
| 2D 13-point fourth-order (axis-extended) | lambda_max = 32/3, r_max = 3/16, nu_max = sqrt(3)/(2 sqrt(2)) = 0.612 |
| triangular lattice (2/3)(6 - 2 sum of three cosines) | lambda_max = 6, r_max = 1/3 (explicit heat in lattice units with the six neighbours) |

Additional Exact Values on Z**2 and the Triangular Lattice (verified):

| quantity | exact value |
|---|---|
| **Sixth shell of the square-lattice resistance (recursion, checked against quadrature to 1e-13)** | |
| R(6,0) | 1042 - 49052/(15 pi) = 1.084231 |
| R(6,1) | -1569/2 + 2468/pi = 1.088799 |
| R(6,2) | 336 - 36824/(35 pi) = 1.101621 |
| R(6,3) | -161/2 + 26924/(105 pi) = 1.120718 |
| R(6,4) | 10 - 1252/(45 pi) = 1.143912 |
| R(6,5) | -1/2 + 236/(45 pi) = 1.169359 |
| R(6,6) | 13016/(3465 pi) = 1.195706 |
| **Triangular lattice effective resistance (unit resistors, 6 neighbours; quadrature accurate to 2e-7)** | |
| nearest neighbour | 1/3 (Foster) |
| next-nearest (distance sqrt 3) | 2 sqrt(3)/pi - 2/3 = 0.435992 |
| distance 2 | 8/3 - 4 sqrt(3)/pi = 0.461351 |

Time-Stepping Safeguards for Rough Data:
Crank-Nicolson Oscillations for Nonsmooth Data: for rough initial data or discontinuities the CN amplification g -> -1 for high modes at large r = D dt/dx**2 leaves undamped sign-alternating errors (checked: a square pulse, N = 40, r = 20 gave 7 sign changes of the discrete slope after 5 steps); backward Euler or BDF2 damps them
Rannacher Time Stepping: start Crank-Nicolson with two half-size backward Euler steps (Rannacher 1984); this damps the high-frequency components of nonsmooth data and restores second-order accuracy and monotonicity for parabolic problems (checked: 0 sign changes versus 7 for plain CN on the same pulse; same total time)
Numerical Viscosity and Discontinuity Smearing: for a linear advected discontinuity the modified-equation viscosity (a dx (1 - nu)/2 for upwind, a dx (1 - nu**2)/(2 nu) for Lax-Friedrichs) makes the transition width grow like sqrt(2 nu_num t); a nonlinear shock under a conservative monotone scheme reaches a steady profile of width O(dx) because the nonlinear steepening balances the numerical viscosity

==================== COMPLETE EIGENSYSTEMS OF THE SECOND DIFFERENCE FOR ALL SYMMETRIC END CONDITIONS ====================

End-Condition Classification (matrix T_N^(dL,dR) = tridiag(-1, 2, -1) with the corner diagonal entries replaced by d_L and d_R):
Ghost Value Rule: the corner entry d encodes the ghost value v_0 = (2 - d_L) v_1 at the left and v_(N+1) = (2 - d_R) v_N at the right: d = 1 is even symmetry about the half-sample point (Neumann between nodes), d = 2 is Dirichlet at the whole-sample point (v_0 = 0), d = 3 is odd symmetry about the half-sample point (Dirichlet between nodes)
General Quantisation: eigenvalues are lambda = 2 - 2 cos(theta) = 4 sin(theta/2)**2 with eigenvectors built from cos(theta (j - 1/2)) or sin(theta (j - 1/2)) (half-sample ends) or sin(theta j) (whole-sample Dirichlet end); the quantisation condition equates the left and right phase functions and gives the theta lists below (all nine combinations checked by residual for N = 4 and N = 6)

Table of All Nine Symmetric End-Condition Combinations (eigenvalues 4 sin(theta/2)**2, j = 1..N):

| (d_L, d_R) | theta values, eigenvector, determinant, associated transform |
|---|---|
| **Same-type ends** | |
| (1,1): Neumann-Neumann between nodes | theta = k pi/N, k = 0..N-1; v_j = cos(theta (j - 1/2)); det = 0 (constant null vector); DCT-II |
| (3,3): Dirichlet-Dirichlet between nodes | theta = k pi/N, k = 1..N; v_j = sin(theta (j - 1/2)); det = 4N; DST-II |
| (2,2): Dirichlet-Dirichlet at nodes | theta = k pi/(N+1), k = 1..N; v_j = sin(theta j); det = N + 1; DST-I |
| **Mixed half-sample ends** | |
| (1,3): Neumann left, Dirichlet right (both between nodes) | theta = (2k - 1) pi/(2N), k = 1..N; v_j = cos(theta (j - 1/2)); det = 2; DCT-IV |
| (3,1): Dirichlet left, Neumann right (both between nodes) | theta = (2k - 1) pi/(2N), k = 1..N; v_j = sin(theta (j - 1/2)); det = 2; DST-IV |
| **Mixed whole-sample and half-sample ends** | |
| (1,2): Neumann between nodes left, Dirichlet at node right | theta = (2k - 1) pi/(2N + 1), k = 1..N; v_j = cos(theta (j - 1/2)); det = 1; DCT of the 2N + 1 family |
| (2,1): Dirichlet at node left, Neumann between nodes right | theta = (2k - 1) pi/(2N + 1), k = 1..N; v_j = sin(theta j); det = 1 (inverse entries min(i,j)); DST of the 2N + 1 family |
| (2,3): Dirichlet at node left, Dirichlet between nodes right | theta = 2 k pi/(2N + 1), k = 1..N; v_j = sin(theta j); det = 2N + 1; inverse entries min(i,j)(2N + 1 - 2 max(i,j))/(2N + 1) (checked N = 4, 5) |
| (3,2): Dirichlet between nodes left, Dirichlet at node right | theta = 2 k pi/(2N + 1), k = 1..N; v_j = sin(theta (j - 1/2)); det = 2N + 1 |
| **Inverse and consequences** | |
| inverse of the (3,3) matrix | first row (2N + 1 - 2j)/(4N), j = 1..N (checked N = 4: 7/16, 5/16, 3/16, 1/16; N = 5: 9/20, 7/20, 1/4, 3/20, 1/20); determinant 4N |
| rectangles with mixed end conditions | the 2D matrix I (x) T^(dL,dR) + T^(d'L,d'R) (x) I has eigenvalues 4 sin(theta/2)**2 + 4 sin(theta'/2)**2 and product eigenvectors for every pair of the nine combinations above (and the periodic/antiperiodic cases for the cylinder/torus) |

==================== SYMBOL CALCULUS FOR LATTICE OPERATORS AND MULTIDIMENSIONAL STABILITY ====================

Symbol Calculus and Fourier Analysis of Lattice Schemes:
Composition of Stencils: the symbol of a product of constant-coefficient stencil operators is the product of their symbols (convolution of weights), so the symbol of the 13-point biharmonic stencil is the square of the 5-point symbol (checked in the stencil tables), and an ADI step is a product of one-dimensional factors
Adjoint and Self-Adjointness: the l**2 adjoint of a stencil reverses the offsets and conjugates the weights, so its symbol is the complex conjugate; a stencil is self-adjoint iff w_m = conj(w_(-m)) and then the symbol is real
Positive-Type Stencils: a stencil with w_m >= 0 for m != 0 and sum_m w_m = 0 has a real symbol bounded above by 0 attained at theta = 0, and -L is monotone (discrete maximum principle); this characterises the 5-point, 7-point, 9-point Mehrstellen, triangular and hexagonal Laplacians
Symbol Order Conditions for Advection: a one-step scheme with amplification g(theta) is consistent of order p for u_t + a u_x = 0 iff g(theta) = e**(-i nu theta)(1 + O(theta**(p+1))) as theta -> 0 with nu = a dt/dx fixed; equivalently -arg g/nu theta = 1 + O(theta**p) (phase) and \|g\| = 1 + O(theta**(p+1)) (amplitude)
Dissipation and Dispersion from the Symbol: write g = e**(-d(theta) - i omega(theta) dt); then d = -ln\|g\| is the damping per step, c_num = omega/k the phase speed and v_g = d omega/dk = (dx/dt)(d(-arg g)/d theta) the group velocity; dissipative of order 2r iff d ~ theta**(2r) and dispersive when the odd-order modified-equation terms dominate
Number of Roots and Time Levels: a scheme using q + 1 time levels has q amplification roots g_1(theta), ..., g_q(theta); one physical root and q - 1 parasitic (computational) roots; the parasitic roots must satisfy \|g\| <= 1 with simple roots on the unit circle (leapfrog: g_2 = -conj g_1)
Szego Theory for Toeplitz Matrices: the eigenvalues of the N x N Hermitian Toeplitz matrix T_N(f) with symbol f lie in [min f, max f] and are distributed like the values f(2 pi k/N) as N -> infinity (Szego first limit theorem); for the tridiagonal symbol 2 - 2 cos theta the eigenvalues are exactly f(k pi/(N+1)) (Dirichlet) and the extreme ones converge as (pi/(N+1))**2 and 4 - (pi/(N+1))**2
Non-Normal Toeplitz Operators and Pseudospectra: for non-symmetric Toeplitz matrices (upwind or Lax-Wendroff with boundary closures) the finite-N spectrum can be a single point or a line (bidiagonal: all eigenvalues equal 1 - nu) while the Toeplitz operator spectrum is the curve g(theta), and powers of the matrix may grow transiently; stability on a bounded interval requires pseudospectra or the GKS conditions, not the Fourier condition alone (Reddy-Trefethen 1990, Trefethen-Embree)
Variable Coefficients by Freezing: for u_t + a(x) u_x = 0 the frozen-coefficient symbol g(theta; nu(x)) with nu(x) = a(x) dt/dx must satisfy the von Neumann condition at every x; this is necessary, and sufficient for dissipative schemes with smooth a (Kreiss, Richtmyer-Morton)
Eigenfunction Expansion Versus Fourier Stability on Bounded Domains: on a bounded grid with Dirichlet conditions the Fourier modes sin(j k pi/(N+1)) replace the plane waves; for symmetric operators the two analyses agree and the stability limit is the extreme eigenvalue of the finite matrix (slightly weaker than the infinite-grid limit, e.g. FTCS r <= 1/(2 cos(pi/(2(N+1)))**2))
Z-Transform in Time of a Lattice Problem: applying the Z-transform in n and the lattice Fourier transform in j to a one-step scheme gives U(z, theta) = z U_0(theta)/(z - g(theta)); the solution is the inverse transform by residues at the poles z = g(theta), and the unilateral Z-transform handles the initial layer exactly

Multidimensional Hyperbolic Stability Regions (checked by scanning the amplification factor on a 121 x 121 grid of wavenumbers):

| scheme | stability region |
|---|---|
| **Two- and three-dimensional advection** | |
| unsplit upwind, u_t + a u_x + b u_y = 0 | nu_x + nu_y <= 1 (checked: 0.5 + 0.5 stable, 0.5 + 0.52 unstable) |
| unsplit Lax-Wendroff with the mixed term | nu_x**(2/3) + nu_y**(2/3) <= 1 (checked; equal Courant numbers nu <= 0.3536) |
| Lax-Wendroff without the mixed (cross) term | unstable for every nu > 0 (threshold 4e-5 by scanning): the cross derivative term u_xy is essential for stability in 2D |
| Lax-Friedrichs in d dimensions | stable iff sum_i nu_i**2 <= 1/d (2D: nu_x**2 + nu_y**2 <= 1/2, checked: nu_x = 0.2 gives nu_y <= 0.6795 versus sqrt(0.5 - 0.04) = 0.6782; 3D with equal nu: nu <= 1/3, checked 0.33333) |
| dimensionally split Lax-Wendroff (Strang) | stable iff max(nu_x, nu_y) <= 1, second order, composition of two one-dimensional stable steps |
| leapfrog wave equation in d dimensions | nu <= 1/sqrt(d) (same h in each direction; see the scheme table) |

==================== SMALL-GRAPH DATA, WALK COUNTS, TODA INVARIANTS AND LATTICE QUADRATURE ====================

Toda Invariants and Walk Counts (exact, verified numerically):
Explicit Toda Integrals in Flaschka Variables (periodic, N sites): tr L**2 = sum_n (b_n**2 + 2 a_n**2); tr L**3 = sum_n (b_n**3 + 3 a_n**2 (b_n + b_(n+1))); tr L**4 = sum_n (b_n**4 + 4 a_n**2 (b_n**2 + b_n b_(n+1) + b_(n+1)**2) + 2 a_n**4 + 4 a_n**2 a_(n+1)**2) (checked on a random 7-site state to 1e-15); these polynomials are conserved by the Toda flow
Closed Walks on the Complete Graph K_n: the number of closed walks of length m at a vertex is ((n - 1)**m + (-1)**m (n - 1))/n (checked n = 4, 5, m = 2..5)
Closed Walks on the Hypercube Q_d: the number of closed walks of length m at a vertex is 2**(-d) sum_(k=0..d) C(d,k) (d - 2k)**m (checked d = 3, 4, m = 2, 4, 6); adjacency eigenvalues d - 2k with multiplicity C(d,k)
Closed Walks on the Cycle: (1/N) sum_(k=0..N-1) (2 cos(2 pi k/N))**m (checked above); on the infinite chain C(m, m/2)

Small-Graph Spectra, Spanning Trees and Hitting Times (exact):

| graph | exact data (rank and determinant computations in rational arithmetic) |
|---|---|
| **Laplacian spectra** | |
| Petersen graph | 0 (x1), 2 (x5), 5 (x4); spanning trees 2000; resistance between adjacent vertices 3/5 and between non-adjacent vertices 4/5 |
| cube Q_3 | 0 (x1), 2 (x3), 4 (x3), 6 (x1); spanning trees 384 |
| octahedron | 0 (x1), 4 (x3), 6 (x2); spanning trees 384 |
| complete graph K_n | 0 (x1), n (x(n-1)); spanning trees n**(n-2) (Cayley; K_5: 125) |
| **Expected hitting time to the antipodal vertex of Q_d (Ehrenfest chain, exact)** | |
| d = 1, 2, 3 | 1, 4, 10 |
| d = 4, 5, 6 | 64/3, 128/3, 416/5 |
| growth | the values 1, 4, 10, 21.33, 42.67, 83.2 roughly double with each added dimension (hitting the antipode needs of order 2**d steps) |

Lattice Boltzmann Lattices as Quadratures:
Degree of Exactness of the LBM Lattices: the weights and speeds of D1Q3, D2Q9, D3Q15, D3Q19 and D3Q27 integrate polynomials of degree <= 5 exactly against the Maxwellian weight with c_s**2 = 1/3 (isotropy of the 4th-rank tensor, odd moments zero; all checked); the mixed sixth moments sum w c_x**4 c_y**2 = 1/9 = 3 c_s**6 and sum w c_x**2 c_y**2 c_z**2 = 1/27 = c_s**6 also agree with the Maxwellian
Failure of Sixth-Order Isotropy: the pure sixth moment is sum_i w_i c_ix**6 = 1/3 for D2Q9, D3Q15, D3Q19 and D3Q27 (checked), whereas the Maxwellian gives 15 c_s**6 = 5/9: these lattices are not exact at degree 6, which limits the accuracy of the equilibrium expansion at order u**3 and gives the Galilean-invariance error O(u**3) of the standard lattice Boltzmann stress tensor

==================== FALLBACK AND APPROXIMATION METHODS: PARTIAL DIFFERENCE EQUATIONS ====================

Diagnosis and Selection of a Method for Lattice and Grid Problems:
Selector Separable Constant-Coefficient Problem: rectangle, box, torus or cylinder with constant coefficients and Dirichlet, Neumann, periodic or mixed sides is solved exactly (to rounding) by DST/DCT/FFT diagonalisation, cost O(N log N) per direction (2D Poisson O(N**2 log N)); no iteration, no discretisation of the algebra; verified: 2D DST solve of a 15 x 15 Poisson system leaves residual 2.4e-15
Selector One Direction Variable: coefficients varying in one direction only (stratified media) are handled by transforming the other directions and solving N independent tridiagonal systems (partial diagonalisation, O(M N log M) in 2D, O(M N L log) in 3D)
Selector Irregular Domain with Fast Box Solver: embed the domain in a rectangle and use the capacitance-matrix (Buzbee-Dorr-George-Golub) or embedded-boundary approach so that each iteration costs one fast Poisson solve plus a dense p x p system for p boundary points
Selector General Sparse Elliptic Problem: smooth coefficients on structured grids use geometric multigrid O(N); unstructured or jumping coefficients use algebraic multigrid or sparse direct (nested dissection) with 2D cost O(n**1.5) flops and 3D O(n**2) for n unknowns; use iterative solvers when the factor does not fit in memory (3D beyond roughly 10**6 unknowns per node)
Selector Parabolic and Stiff Problems: when dt is limited by diffusion (dt <= dx**2/(2 d D) explicit) use implicit or exponential integrators; when stiffness is in the linear part only use ETD or integrating-factor Runge-Kutta; when reaction is stiff but diffusion is not use IMEX with the reaction implicit
Selector Hyperbolic Problems: smooth solutions use high-order central/compact schemes with RK and filtering or spectral/DG; discontinuous solutions use TVD/WENO/entropy-stable flux with SSPRK; strongly dispersive linear waves use split-step Fourier or exponential propagators
Selector Long-Time Hamiltonian Lattice Dynamics: use symplectic or energy-conserving integrators (Verlet, Gauss collocation, Lobatto IIIA-B for lattice Hamiltonians); dissipative RK drifts energy secularly while symplectic schemes keep it within O(dt**p) over exponentially long times
Selector Rough or High-Contrast Coefficients: standard multigrid and plain Schwarz lose robustness; use algebraic multigrid with energy-minimising interpolation, FETI-DP/BDDC with coefficient-aware primal constraints, or GenEO coarse spaces whose condition number is bounded independently of the contrast
Selector Point Value Versus Field: a single point value of a lattice harmonic function or a heat-kernel average in high dimension is cheaper by random-walk Monte Carlo (cost eps**(-2) walks, independent of dimension) than by a grid method (cost N**d); full fields use deterministic solvers
Selector Stability Diagnostics Before Running: compute max eigenvalue of the spatial operator (Gershgorin bound 4 d D/h**2 for diffusion, a/h * sqrt(d) for advection), choose dt below the integrator's stability limit divided by it (see the CFL tables), and test with a pure Fourier mode: observed amplification must reproduce g(theta)
Selector Observed Order and Validation: refine h by 2 and compute p = log2(e_h/e_(h/2)); a lattice solver is validated when p matches the formal order for smooth manufactured solutions (verified: 5-point Poisson gives 1.97 and 1.98, extrapolated pair 3.93)

Exact-Method Extensions (Direct, Kronecker and Structured Solves):
Sylvester Form of Separable Problems: A X + X B = C with A = Q_A Lambda_A Q_A**T and B symmetric is solved exactly by X = Q_A ((Q_A**T C Q_B)/(lambda_i + mu_j)) Q_B**T (Bartels-Stewart/transform solve, O(N**3), or O(N**2 log N) when Q are DST matrices); the 5-point Poisson matrix is the case A = B = T_N
Three-Dimensional Separable Solve: transform two directions by DST and solve L tridiagonal systems of order N per transformed pair: O(N**3 log N) flops for the 7-point Poisson problem; exact for the discrete system
Cylindrical and Annular Domains: Poisson on a periodic-azimuth, Dirichlet-radial lattice uses an FFT in the periodic direction and an independent tridiagonal solve per Fourier mode (the variable coefficient 1/r and the mode number m enter the tridiagonal entries); exact, O(M N log M)
Capacitance Matrix Method: for an irregular region Omega inside a rectangle with fast solver A**(-1), the Dirichlet data on Omega boundary are enforced through the p x p capacitance matrix C = (A**(-1))_(boundary) (Woodbury (A + U V**T)**(-1) = A**(-1) - A**(-1) U (I + V**T A**(-1) U)**(-1) V**T A**(-1)); cost p fast solves to build plus O(p**3) or an iterative solve with each step one fast solve
Woodbury and Rank-p Corrections: if the lattice operator differs from a fast-solvable one by a rank-p perturbation (defects, impurities, point sources) the solution follows from p + 1 fast solves and a p x p system (exact); the Dyson equation G = G_0 + G_0 V G is the physics form
Tridiagonal Inverse Structure: the inverse of a nonsingular irreducible tridiagonal matrix is semiseparable, (A**(-1))_(ij) = u_i v_j for i <= j (Gantmacher-Krein; verified: the 2 x 2 minor of the upper triangle vanishes to 0 exactly for a random 6 x 6 matrix), so the full Green function of a 1D lattice problem costs O(N) to store
Continued-Fraction Resolvent (Haydock/Lanczos): for a Jacobi matrix with diagonal b_n and off-diagonal a_n the local Green function is G_00(E) = 1/(E - b_0 - a_0**2/(E - b_1 - a_1**2/(E - b_2 - ...))); for the free half-line g = 1/(E - g) converges to (E - sqrt(E**2 - 4))/2 (verified: 0.381966 at E = 3, 60 iterations); conditionally stable evaluation by backward recurrence
Cyclic Reduction (Odd-Even Reduction): eliminating every second unknown of a tridiagonal (or block tridiagonal) system halves the size per level; for scalar tridiagonal systems O(N) work (verified against the Thomas algorithm to 2e-16); the block version for the 2D Poisson matrix costs O(N**2 log N) and loses stability without the Buneman stabilisation (compute p = residual-form updates instead of the raw right side)
FACR (Fourier Analysis and Cyclic Reduction): l steps of block cyclic reduction followed by FFT solves on the reduced N/2**l lines and back substitution; work O(N**2 log log N) for the optimal l ~ log2 log2 N (Hockney 1965, Swarztrauber 1977), the fastest classical direct 2D Poisson method
Toeplitz and Circulant Solves: constant-coefficient 1D lattice systems are circulant (FFT diagonalisation O(N log N)) or Toeplitz (Levinson-Durbin O(N**2), superfast Bareiss/Schur-type O(N log**2 N), preconditioned CG with circulant preconditioner O(N log N)); non-periodic Toeplitz with Dirichlet ends is exactly diagonalised only for tridiagonal (DST) cases
Recursion for Lattice Green Functions: harmonicity a(x + e_1) + a(x - e_1) + a(x + e_2) + a(x - e_2) = 4 a(x) off the origin generates all values of the Z**2 potential kernel from a(1,0) = 1 and the diagonal a(n,n) = (4/pi) sum 1/(2k - 1) (exact rational pairs r + s/pi); in floating point the outward recursion amplifies rounding by about 5.4 per step (observed error 3e-14 at distance 5, 1.3e-10 at 10, 3e-3 at 20, garbage at 30), so use exact arithmetic or the quadrature representation beyond distance about 10
Exact Green Function Through Transform Quadrature: G(m,n; E) = (1/(2 pi)) integral(-pi..pi) e**(i m x) rho(x)**\|n\| / sqrt((E - 2 cos x)**2 - 4) dx evaluates any square-lattice value with a smooth periodic integrand (trapezoid rule converges geometrically for E > 4); near the band edge E -> 4 use the substitution with half-angle and tanh-sinh or Gauss-Kronrod (the integrand has an integrable singularity of the form 1/sqrt)

Fast Direct and Hierarchical Solvers:
Nested Dissection Ordering (George 1973): recursive separators on an n = N x N grid give fill O(n log n) and work O(n**1.5) in 2D; on an N x N x N grid fill O(n**(4/3)) and work O(n**2); optimal order for planar graphs (Lipton-Rose-Tarjan); implemented in METIS/SCOTCH-based multifrontal codes
Multifrontal Method with Low-Rank Frontal Matrices: the dense fronts of nested dissection for elliptic PDEs have off-diagonal blocks of numerically low rank; HSS/BLR/H-matrix compression reduces 2D work to O(n log n) (or O(n)) and 3D work to O(n**(4/3)) with tolerance-controlled accuracy, giving preconditioners that converge in a handful of Krylov iterations
Hierarchical Matrices (H, H2): the inverse of the 5-point Laplacian (and of any elliptic operator on a quasi-uniform grid) admits an H-matrix approximation with block ranks growing like log(1/eps)**(d); inversion, LU and matrix-matrix products cost O(N log**2 N) and storage O(N log N) (Hackbusch, Bebendorf, Grasedyck)
Fast Poisson on Non-Periodic Boxes by Even/Odd Extension: Neumann sides use DCT-I/II, Dirichlet sides DST-I/II, mixed sides DST/DCT of the 2N + 1 family; all four are real FFT-based with 2.5 N log2 N flops per direction and orthonormal (stable, condition number 1 of the transform)
Fast Poisson in Three Dimensions at Scale: pencil/slab decomposition with global transposes (2D FFT-based transpose algorithms) gives O(N**3 log N) flops with 2-3 all-to-all communication phases; the communication volume dominates beyond ~10**4 cores (use multigrid or FFT-free local solvers)
Sparse Direct Memory Wall: a 3D 7-point Poisson problem on N**3 = 10**6 points needs of the order of 10**8-10**9 factor entries (O(n**(4/3))) and about 10**12 flops (O(n**2)); this fixes the crossover to iterative methods
Direct Solvers for Periodic and Wrapped Lattices (Sherman-Morrison): a periodic tridiagonal system is a rank-1 modification of a tridiagonal matrix: solve two tridiagonal systems and combine (cost 2 Thomas solves, exact); the 2D torus Poisson problem is diagonalised by 2D FFT with the (0,0) mode set to zero (compatibility)

Multigrid, Domain Decomposition and Krylov Methods (measured rates):
Geometric Multigrid V(1,1) Measured: for the 31 x 31 5-point Poisson problem with red-black Gauss-Seidel smoothing, full weighting, bilinear prolongation and rediscretised coarse operators the residual reduction per V(1,1) cycle was 0.053, 0.072, 0.085, 0.091, 0.095, 0.099, 0.102, 0.104 (asymptotically about 0.10, in line with the textbook range 0.05-0.2)
Multigrid Cycle Cost and Choice: V-cycle 4/3 sweeps per fine point in 2D (8/7 in 3D), W-cycle 2 (4/3), F-cycle between; full multigrid (FMG) with one V-cycle per level reaches discretisation accuracy with O(N**d) work and is the standard high-performance choice
Multigrid for Anisotropic Operators: point smoothers fail when a u_xx + eps u_yy with eps << 1 (smoothing factor tends to 1); remedies are semi-coarsening in the strongly coupled direction, line (tridiagonal) relaxation in it, or alternating-direction line smoothers; with line relaxation and full coarsening the factor is bounded independently of eps
Algebraic Multigrid (Ruge-Stueben, Smoothed Aggregation): coarse variables and interpolation built from the matrix graph: classical AMG uses strong connections and F/C splitting with direct or standard interpolation, smoothed aggregation builds piecewise-constant prolongation smoothed by one Jacobi step; both give O(n) solves with grid-independent factors on M-matrix problems (complexity of operator 1.2-2.5)
BPX and Hierarchical Basis Preconditioners: B = sum_k I_k D_k**(-1) I_k**T (additive multilevel) gives condition number O(1) for -Delta_h on quasi-uniform meshes (Bramble-Pasciak-Xu 1990); the hierarchical basis preconditioner gives O(log**2(1/h)) in 2D
Chebyshev Smoother: polynomial smoothing of degree k targeting [lambda_max/alpha, lambda_max] with alpha about 4 to 30 needs no inner products and parallelises ideally; optimal polynomial minimises max over the interval of \|p(lambda)\|, with reduction 1/T_k((alpha + 1)/(alpha - 1)) of the interval error
Additive and Multiplicative Schwarz: one-level additive Schwarz has kappa(M**(-1) A) = O(H**(-2) (1 + H/delta)); adding a coarse space gives kappa <= C (1 + H/delta) independent of h and of the number of subdomains (Dryja-Widlund); multiplicative Schwarz is a block Gauss-Seidel with the same bound for the error propagation operator
Restricted Additive Schwarz (RAS): replacing the sum over overlapping subdomains by the restricted prolongation (each unknown updated only by the subdomain owning it) halves communication and often converges in fewer GMRES iterations than AS, but yields a non-symmetric preconditioner (no CG)
BDDC and FETI-DP: non-overlapping methods with coarse constraints at corners/edges reach kappa <= C (1 + log(H/h))**2 for the model problem independent of the number of subdomains (Dohrmann, Farhat et al., Mandel-Dohrmann-Tezaur)
Krylov Methods on the Model Problem: CG iterations for 1e-6 residual reduction on the 31 x 31 Poisson system: observed 82 versus the sqrt(kappa) bound 148 (kappa = cot(pi/64)**2 = 407); preconditioned by an exact fast Poisson solver CG takes 1 iteration; with incomplete Cholesky O(N) iterations, with MIC about N**(1/2), with multigrid O(1)
GMRES(m) Restart Failure Mode: restarted GMRES can stagnate for non-normal lattice operators (convection-dominated discretisations) although full GMRES converges; use larger m, deflated restarting (GMRES-DR) or augmented Krylov, and check pseudospectra rather than eigenvalues
MINRES and Symmetric Indefinite Lattice Problems: Helmholtz-type operators (Delta_h + k**2) are indefinite for k**2 above lambda_min; MINRES/SYMMLQ apply, multigrid is not directly applicable (coarse-grid correction loses its sign); use shifted-Laplacian preconditioners (Delta_h + (1 + 0.5 i) k**2) with multigrid (Erlangga-Oosterlee-Vuik), grid-dependent but weakly k-dependent iteration counts
Deflation and Coarse Corrections: remove the near-null space (low modes) from CG by a Galerkin projection onto the span of precomputed eigenvectors or subdomain-constant vectors; the effective condition number is lambda_max/lambda_(k+1); for the 1D Dirichlet matrix the first k modes sin(j k pi/(N+1)) are known exactly
Parallel-in-Time Methods for Lattice Evolution: Parareal (Lions-Maday-Turinici) corrects a coarse propagator G by fine F: U_(n+1)^(k+1) = G(U_n^(k+1)) + F(U_n^k) - G(U_n^k), converging in K iterations with speedup at most N_t/K; it fails for hyperbolic problems (growth of the error bound); MGRIT and PFASST generalise it (multigrid in time, spectral deferred corrections)
Waveform Relaxation for Lattice Systems: Picard iteration on the whole time interval for coupled lattice ODEs converges superlinearly on finite intervals (error ~ (C T)**k/k!), with linear rates only for infinite windows; Gauss-Seidel/Jacobi waveform relaxation with overlap gives parallelism for large lattices (Lelarasmee-Ruehli-Sangiovanni-Vincentelli)

High-Order, Compact, WENO, DG and Spectral Lattice Methods:
Compact Pade Schemes for PDE (see C01 tables): tridiagonal compact derivatives reach order 4 (Pade) to 6 (Lele) with nearest-neighbour stencils at cost one extra tridiagonal solve per derivative, with spectral-like resolution and exact boundary closures from one-sided compact stencils (stability of boundary closure checked by GKS or SBP-compatible closures)
WENO5 Reconstruction: fifth-order flux on smooth data from three third-order candidate stencils with linear weights (1/10, 6/10, 3/10); nonlinear weights omega_k = alpha_k/sum alpha, alpha_k = d_k/(eps + beta_k)**2, eps = 1e-6; smoothness indicators beta_k are the squares of H1-type seminorms; drops to third order at critical points; WENO-Z (Borges et al.) uses tau_5 = \|beta_0 - beta_2\| to restore fifth order there
Weighted ENO Limits and Costs: WENO5 costs about 3-5 times a second-order MUSCL scheme per step but achieves the accuracy of 3-5 times finer MUSCL grids on smooth data with shocks; the CFL limit with SSPRK(3,3) is nu <= 1 (upwind-biased linear part)
Discontinuous Galerkin on Lattices: degree p polynomial in each cell with upwind numerical fluxes: order p + 1 in L**2, semi-discrete energy stability for linear advection (d/dt \|u\|**2 = -jump terms <= 0), CFL dt <= C h/((2p + 1) \|a\|) with RK of order p + 1 (Cockburn-Shu); cell-local mass matrices make the scheme explicit and communication-minimal
Spectral Element and Chebyshev Collocation: Chebyshev differentiation matrices have spectral radius O(N**2) for the first derivative and O(N**4) for the second, so explicit time steps scale as dt = O(N**(-2)) (advection) and O(N**(-4)) (diffusion) near the boundaries (clustered points); use implicit or exponential time stepping for diffusion; spectral element methods use Gauss-Lobatto nodes per element with tensor-product sum factorisation (O(N**(d+1)) per element)
Spectral Filtering and Vanishing Viscosity: exponential filter sigma(eta) = exp(-alpha eta**(2p)), alpha = -ln eps_machine (about 36), p >= 2 applied to the modal coefficients removes aliasing and Gibbs oscillations of strength with the spectral accuracy kept for smooth data; spectral vanishing viscosity (Tadmor) preserves entropy stability with decay at high modes
Summation-by-Parts Operators of High Order (see C01 and the boundary chapter): diagonal-norm SBP with interior order 2p and boundary order p give global order p + 1; block-norm operators have boundary order 2p - 1 and global order 2p; with SAT penalties they give provably energy-stable multi-block lattice discretisations for hyperbolic and parabolic problems (Kreiss-Scherer, Carpenter-Nordstrom-Gottlieb, Fernandez-Hicken-Zingg)
ADER and Lax-Wendroff Type High-Order Time Stepping: Cauchy-Kovalevskaya time derivatives replace time derivatives by space derivatives to build a one-step scheme of any order (Toro); LW2 is the first member; the stencil grows with the order and the stable CFL number shrinks with the order
Semi-Lagrangian with High-Order Interpolation: tracing characteristics back and interpolating (Lagrange degree p, verified stable for p = 1..5 with centred stencils) removes the CFL limit; accuracy O(dx**(p+1)/dt) + O(dt**q) means dt must not be taken too small; conservative variants (cell-integrated semi-Lagrangian) preserve mass

Stiff Lattice Time Integration (exponential integrators, splitting, IMEX):
Exponential Time Differencing Runge-Kutta (Cox-Matthews ETDRK4): for u' = L u + N(u) with L diagonalised (Fourier modes) the update uses phi functions of h L: coefficients f_1 = (-4 - z + e**z (4 - 3z + z**2))/(h**2 L**3), f_2 = (2 + z + e**z (z - 2))/(h**2 L**3), f_3 = (-4 - 3z - z**2 + e**z (4 - z))/(h**2 L**3) with z = h L; verified order 4 on a scalar stiff test (observed 3.90, 3.94, 3.97) and the coefficients are subject to cancellation for small z
Evaluating phi Functions Stably: the formulas for phi_k(z) suffer catastrophic cancellation for \|z\| < 1 (relative error ~ eps/z**k); use Taylor series for small \|z\|, scaling-and-squaring with a Pade approximant, or the Kassam-Trefethen contour-integral average phi_k(z) = (1/M) sum_(m) phi_k(z + r e**(i theta_m)) with M = 32 points on a circle of radius 1, which is uniformly accurate
Krylov Exponential Propagators (Expokit, Hochbruck-Lubich): exp(t A) v for a large sparse symmetric negative semidefinite A with spectrum in [-4 rho, 0] (lattice Laplacian, rho ~ d D/h**2) is computed by Lanczos/Arnoldi projection to dimension m with error at most 10 exp(-m**2/(5 rho t)) for sqrt(4 rho t) <= m <= 2 rho t (and 10/(rho t) e**(-rho t) (e rho t/m)**m for m >= 2 rho t); cost m matrix-vector products per step with no CFL restriction on t
Chebyshev Expansion of Propagators: exp(-t x) = I_0(t) + 2 sum_(k >= 1) (-1)**k I_k(t) T_k(x) on [-1, 1] (verified at x = 0.9, t = 3 to 1e-12 with 16 terms; convergence once k > t), so exp(-t L) v for a lattice operator scaled to [-1, 1] needs about rho t + O(log 1/eps) matrix-vector products; for exp(-i H t) the coefficients are (2 - delta_(k0)) (-i)**k J_k(t) with Bessel J (the lattice Schroedinger propagator J_n(2t) is the k-th term at the free lattice)
Integrating-Factor Runge-Kutta: v = e**(-L t) u removes the stiff linear term exactly and applies RK4 to the transformed nonlinear term: order 4 for smooth data, simpler than ETDRK4 but with larger error constants and a stiff-order reduction; ETD is generally preferred (Kassam-Trefethen 2005 compare on KdV, Allen-Cahn, Kuramoto-Sivashinsky)
Lie and Strang Splitting Orders (verified): for u' = (A + B) u with non-commuting A, B the Lie-Trotter product has error O(dt) (observed 1.06, 1.03), Strang e**(A dt/2) e**(B dt) e**(A dt/2) has O(dt**2) (2.01, 2.00), and the Yoshida/Suzuki triple jump with gamma_1 = 1/(2 - 2**(1/3)), gamma_2 = -2**(1/3)/(2 - 2**(1/3)) has O(dt**4) (3.95, 3.99); higher orders need negative substeps (backward diffusion unstable) or complex coefficients
Splitting for Reaction-Diffusion and Dispersive Lattices: Strang splitting of u_t = D Delta u + f(u) solves the diffusion part by an exact lattice kernel or implicit step and the reaction by its exact ODE flow; order 2 with the commutator error constant proportional to [f, Delta]; boundary conditions for the intermediate stage reduce the order to 1 or 3/2 for Dirichlet data unless corrected
Commutator-Free and Adjoint-Based Splittings: Blanes-Casas-Murua composition schemes of order 4-6 with positive (or complex with positive real part) coefficients avoid negative time steps for dissipative problems; order conditions are polynomial equations in the coefficients (4 conditions at order 4)
IMEX Runge-Kutta and BDF: additive Runge-Kutta pairs (Ascher-Ruuth-Spiteri, Kennedy-Carpenter) treat advection explicitly and diffusion or stiff terms implicitly; ARK4(3)6L[2]SA has a stiffly accurate L-stable implicit part and order 4; IMEX-BDF2 uses the extrapolated explicit term with BDF2 for the implicit one; the explicit part retains its own CFL restriction
Rosenbrock and W-Methods for Stiff Lattice ODEs: linearly implicit one-step methods need a Jacobian (or approximation: W-methods tolerate inexact Jacobian) and one linear solve per stage with the same matrix; order 4 pairs (RODAS) are standard for stiff lattice reaction-diffusion with embedded error estimates; a good fit for multigrid or Krylov linear solves
Exponentially Fitted and Exact Lattice Schemes (Mickens): schemes that reproduce exactly the decay and oscillation of the linear part, for example u_(n+1) = e**(-lambda dt) u_n for the heat mode and the Crank-Nicolson unitary map for the lattice Schroedinger equation, are free of numerical damping/phase at the fitted frequency but not uniformly accurate
Symplectic Integrators for Lattice Hamiltonians: the Verlet/leapfrog step conserves exactly the modified energy E~ = v**2/2 + (w**2/2)(1 - w**2 dt**2/4) x**2 for a harmonic mode (verified to 1e-15); the Gauss collocation methods of order 2s conserve quadratic invariants (norm of the lattice Schroedinger equation) exactly; implicit midpoint is the simplest
Stiff Order Reduction and Boundary Effects: Runge-Kutta methods of classical order p show stage order q < p on stiff problems and observe order min(p, q + 1) in space-time errors (Prothero-Robinson); remedies are stiffly accurate methods, boundary-corrected stage values, or exponential integrators whose order does not degrade for smooth data
Adaptive Time Stepping with Embedded Pairs: use an embedded RK pair (Dormand-Prince 5(4), Bogacki-Shampine 3(2)) with PI control dt_new = dt (tol/err)**(0.7/p) (tol/err_old)**(0.4/p) clamped to [0.2, 5] times dt; the accepted step is bounded by the stability limit of the lattice operator, so error control alone cannot prevent instability (stiff eigenvalue limits dt)

Lattice Boltzmann as an Approximate PDE Solver:
Lattice Boltzmann Accuracy and Scaling: second order in dx at fixed relaxation time under acoustic scaling dt ~ dx (error O(dx**2) + O(Ma**2)); with diffusive scaling dt ~ dx**2 the compressibility error also vanishes as dx**2; the viscosity nu = c_s**2 (tau - 1/2) dt and the Mach number Ma = u/c_s control the error; lattice units dx = dt = 1 fix c_s**2 = 1/3
Lattice Boltzmann Measured Decay: a 16 x 16 periodic Taylor-Green vortex with tau = 0.8 (nu = 0.1), U_0 = 0.02 decays at rate 0.031041 over 300 steps versus the Navier-Stokes rate 2 nu k**2 = 0.030843 (relative error 0.6 percent), verifying the viscosity relation
BGK Instability and Collision Operators: BGK becomes unstable as tau -> 1/2 (small viscosity); MRT relaxes the nine orthogonal moments independently (shear modes at 1/tau, others free) and is stable at high Reynolds numbers; TRT with magic parameter 3/16 fixes the wall position; regularised LBM and cumulant LBM improve robustness at Ma up to about 0.3
Entropic and Adaptive Lattice Boltzmann: the entropic LBM (ELBM) chooses the over-relaxation parameter alpha at each node to keep the H-function Sum f_i ln(f_i/w_i) non-increasing (Karlin et al.), giving unconditional nonlinear stability for BGK at the cost of one scalar root solve per node
Lattice Boltzmann Boundary Conditions: bounce-back (halfway variant is second order with wall at the link midpoint), Zou-He for velocity/pressure on straight walls, Bouzidi-Firdaouss-Lallemand interpolated bounce-back for curved walls (second order), and Guo/regularised non-equilibrium extrapolation; all conserve mass up to the boundary treatment
Grid Refinement in Lattice Boltzmann: acoustic scaling across a refinement interface with the relaxation times related by tau_f = 2 tau_c - 1/2 and rescaling of the non-equilibrium part (Dupuis-Chopard), second-order accuracy at the interface; cost-effective for wall-bounded flows because the fine grid takes 2 substeps per coarse step
Lattice Boltzmann Performance: D3Q19 needs 19 distribution functions per node, about 150-250 flops per node update and 304 bytes of memory traffic per update in double precision, so performance is memory bound: GLUPS = bandwidth/304 bytes (about 3 GLUPS at 900 GB/s); the AA-pattern or esoteric twist update halves the memory footprint (single array)

Asymptotic Lattice Green Functions and Monte Carlo Evaluation:
Asymptotic Potential Kernel on Z**2 with Corrections: a(x) = (2/pi) ln\|x\| + (2 gamma + 3 ln 2)/pi - cos(4 theta)/(6 pi \|x\|**2) + O(\|x\|**(-4)) with theta the polar angle of x (verified against exact values: at (5,0) the residual after the leading terms is -2.36e-3 versus predicted -2.12e-3, at (4,3) 1.80e-3 versus 1.79e-3, at (5,5) 1.05e-3 versus 1.06e-3); the cos 4 theta term is the lattice anisotropy
Asymptotic Lattice Green Function on Z**3: G(0,x) = (3/(2 pi \|x\|))(1 + O(\|x\|**(-2))) with the leading constant 3/(2 pi) = 0.477465 verified; the O(\|x\|**(-2)) correction is an angular term of cubic symmetry; use exact potential theory or Fourier quadrature for small \|x\| and the expansion beyond
Asymptotics from Singularity Analysis: the large-distance behaviour of G(x; E) follows from the expansion of the symbol 2 sum (1 - cos k_i) = \|k\|**2 - (1/12) sum k_i**4 + ...: the quartic term gives the angular anisotropy at relative order \|x\|**(-2) and E-dependent exponential decay e**(-m(E) \|x\|) with m = acosh(1 + E/2) in 1D (m = sqrt(E) for small E)
Random-Walk Monte Carlo for Discrete Harmonic Functions: u(x) = E_x[g(S_tau)] estimated by M independent walks has statistical error sigma/sqrt(M) independent of the dimension and of the domain size (checked: 200000 walks gave the top-side exit probabilities 0.0632, 0.1250, 0.0622 versus the exact 1/16, 1/8, 1/16 with standard error 0.00067); cost per walk E[tau] ~ L**2 steps for a domain of size L
Variance Reduction for Lattice Walks: control variates with a known harmonic function (u(x) = x_1 is harmonic), antithetic reflections, importance sampling with a Doob h-transform (walk conditioned by a positive harmonic function, e.g. the lattice potential kernel), splitting/Russian roulette; with an exact h-transform the variance of the estimator is zero
Walk on Spheres and Discrete Analogues: in the continuum, jumping to a uniform point of the largest sphere inside the domain avoids time stepping near boundaries (O(log(1/delta)) steps to reach a delta-neighbourhood); on a lattice the analogue is the walk on squares with the exact lattice harmonic measure of the square (needs the precomputed Poisson kernel tables, e.g. the 3 x 3 and 5 x 5 exit distributions above)
Quasi-Monte Carlo and Multilevel Monte Carlo for Lattice Problems: randomised Sobol/lattice sequences give error O(M**(-1) (log M)**d) for the smooth functionals of walks in moderate dimension; multilevel Monte Carlo (Giles) on a hierarchy of lattice resolutions with variance decay beta > gamma (cost exponent) achieves O(eps**(-2)) total cost for lattice SPDE and diffusion expectations
Feynman-Kac Representation for the Lattice Heat Equation: u(x,t) = E_x[u_0(S_t) exp(integral V(S_s) ds)] with S the continuous-time lattice walk of jump rate 2d D/h**2 (exponential waiting times, Gillespie sampling) solves du/dt = D Delta_h u + V u exactly (no time discretisation error); the importance of exponentiated weights degrades the variance for large integral V
Exact Sampling of the Lattice Heat Kernel: the continuous-time walk position at time t is a difference of Poisson variables per coordinate (Skellam), so p_t(x) = e**(-2t) I_x(2t) can be sampled directly in O(1) per coordinate without simulating jumps

Error Estimation, Extrapolation, Adaptivity and Certification:
Richardson Extrapolation for Lattice Poisson (verified): the 5-point solution has an expansion u_h = u + c_2 h**2 + c_4 h**4 + ... for smooth data on the unit square; with the coincident nodes of h and h/2 the combination (4 u_(h/2) - u_h)/3 raises the order to 4 (observed 3.93: max error 3.6e-4 at h = 1/8 and 2.4e-5 at h = 1/16, versus 1.4e-2 and 3.6e-3 unextrapolated); further extrapolation gives order 6 if the expansion exists (not with corner singularities)
Tau-Extrapolation and Defect Correction: multigrid FAS with tau-extrapolation or defect correction on a second-order discretisation reaches fourth order at the cost of a second-order solve (the 9-point Mehrstellen right-side correction (h**2/12) Delta_h f is the same idea, order 4 on the lattice)
Grid Convergence Index (Roache): GCI = F_s \|(f_2 - f_1)/f_1\|/(r**p - 1) with safety factor F_s = 1.25 for three grids, refinement ratio r and observed order p = ln((f_3 - f_2)/(f_2 - f_1))/ln r; a posteriori error band for lattice solutions without exact solutions
A Posteriori Residual Estimates: for -Delta u = f the residual of the interpolated or reconstructed solution bounds the error in the energy norm through the continuous problem's stability (\|e\|_1 <= C \|r\|_(-1)); on the lattice r = f + Delta_h u_h is zero by construction so use a higher-order reconstruction or the recovered gradient (Zienkiewicz-Zhu) for the estimator
Comparison-Function Error Bound (certified, discrete maximum principle): for the 5-point Dirichlet problem on the unit square \|u_h\|_inf <= \|f\|_inf/8 because w = (x(1 - x) + y(1 - y))/4 satisfies -Delta_h w = 1 exactly on the lattice (cubic exactness; verified: residual 5e-15, max w = 1/8); with any consistent bound on the truncation error tau this certifies \|u - u_h\|_inf <= \|tau\|_inf/8
Certified Spectral Bounds: Gershgorin discs of the 5-point matrix give lambda in (0, 8]; the exact interval for the lattice Laplacian on a rectangle is [4 sin(pi/(2(M+1)))**2 + 4 sin(pi/(2(N+1)))**2, 4 cos(pi/(2(M+1)))**2 + 4 cos(pi/(2(N+1)))**2]; interval arithmetic or Weyl inequalities propagate perturbations of coefficients into rigorous enclosures
Backward Error of a Lattice Solve: for A x = b and computed x the normwise backward error is \|r\|/(\|A\| \|x\| + \|b\|); stationary iterations are stopped when the residual stagnates at this level (about 1e-16 times cond-free factors), and a posteriori forward error is at most cond(A) times it (cond(T_N) = cot(pi/(2(N+1)))**2)
Adaptive Mesh Refinement (Berger-Oliger, Berger-Colella): nested refinement patches with subcycling in time (refinement ratio r_t = r_x), conservative flux correction (refluxing) at coarse-fine boundaries to preserve exact discrete conservation, error flagged by Richardson or gradient indicators with buffer cells; stability with subcycling requires the CFL limit on each level
Two-Method Comparison for Certification: solve with two independent schemes of different type (for example the 5-point and the 9-point Mehrstellen discretisation, or a finite-difference and a spectral discretisation) and take their difference as an error estimate; agreement to the expected order is evidence that both implementations and boundary treatments are correct
Verification of Lattice Codes by Exact Solutions: use the exact discrete eigenfunctions (sin, cos, plane waves with the lattice dispersion), the exact polynomial Poisson solutions of this catalog (cubic exactness), the discrete harmonic polynomials, d'Alembert at nu = 1, and the conserved quantities of the integrable lattices (Toda, Ablowitz-Ladik) as machine-precision unit tests
