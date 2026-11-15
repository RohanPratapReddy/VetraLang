Scope: Graph signal transforms and their inverses on finite graphs: graph signals and the matrices of a graph (adjacency, degree, combinatorial, symmetric-normalised, random-walk and signless Laplacians, incidence factorisations), graph shift operators and graph Fourier transforms from the adjacency matrix (Sandryhaila-Moura, Jordan form, nonderogatory shifts, polynomial filters) and from the Laplacian eigenbases (Shuman et al.), Parseval, generalised convolution, translation, modulation and dilation, frequency ordering, total variation, zero crossings and nodal domains, spectral inequalities (Cheeger, interlacing, matrix-tree, effective resistance, Kirchhoff and Foster), exact eigenvalue and eigenvector tables of named graphs (path, cycle, complete, complete bipartite, star, hypercube, Hamming, Johnson, Kneser, grid, torus, Petersen, Paley, circulants, Cayley graphs, line graphs, products, cospectral pairs) verified by exact or high-precision computation, graph filtering (polynomial, Chebyshev with exact error laws, Jackson-Chebyshev damping, Lanczos, ARMA and rational filters with stability conditions, heat and diffusion filters), spectral graph wavelets (Hammond kernels, Meyer-type tight frames, frame bounds), diffusion wavelets, Haar wavelets on graphs, bipartite two-channel and lifting multiresolution, Kron reduction, the windowed graph Fourier transform and vertex-frequency analysis, uncertainty principles, joint time-vertex transforms on product graphs, graph scattering, graph sampling and recovery (bandlimited sampling theorems, optimal sets, spectral proxies, Gershgorin-style conditions), denoising and regularised recovery (Tikhonov, total variation, Sobolev, diffusion), group Fourier transforms on Cayley graphs, directed-graph transforms (Jordan issues, magnetic Laplacian), spectral GNN layers at exact-definition level (ChebNet, GCN renormalisation, SGC, APPNP, GCNII, BernNet, ARMA and Cayley filters), mesh, simplicial (Hodge) and spherical needlet bases, and a final part of advanced fallback methods (Chebyshev and Lanczos filtering without eigendecomposition with cost and error laws, rational and shift-invert filtering, randomized and sketched spectral embedding, Nystrom, fast approximate graph Fourier transforms by Givens and Jacobi factorisation, power-method clustering, LOBPCG and restarted eigensolvers, FEAST contour filtering, coarsening and sparsification with spectral guarantees, sparse approximate inverses).

==================== GRAPH SIGNALS, MATRICES, SHIFT OPERATORS AND GRAPH FOURIER TRANSFORMS ====================

Graph Signals And The Matrices Of A Graph:

Graph Signal: a function f: V -> R (or C) on the N vertices of a graph G = (V, E, W), stored as a vector f in R**N indexed by the vertices; inner product <f, g> = sum_(i=1..N) conj(f(i))*g(i) (real signals: f^T g); no vertex ordering is canonical, so every transform below is defined up to a vertex relabelling P f
Weighted Adjacency Matrix: W (or A when unweighted) with W_ij = w_ij >= 0 on an edge (i, j) and 0 otherwise; undirected graphs have W = W^T, simple graphs have W_ii = 0, unweighted graphs have entries in {0, 1}
Degree Matrix: D = diag(d_1, ..., d_N) with d_i = sum_j W_ij (weighted degree); D = diag(W*1)
Combinatorial Laplacian: L = D - W, acting as (L f)(i) = sum_j W_ij*(f(i) - f(j)); rows sum to zero, symmetric positive semidefinite for undirected graphs with nonnegative weights
Symmetric Normalised Laplacian: L_sym = D**(-1/2)*L*D**(-1/2) = I - D**(-1/2)*W*D**(-1/2), defined when no vertex is isolated (all d_i > 0); symmetric, spectrum in [0, 2]
Random-Walk Laplacian: L_rw = D**(-1)*L = I - P with P = D**(-1)*W the transition matrix of the simple random walk (rows sum to 1); L_rw = D**(-1/2)*L_sym*D**(1/2) is similar to L_sym so the two have the same eigenvalues
Signless Laplacian: Q = D + W, positive semidefinite (x^T Q x = sum over edges of w_ij*(x_i + x_j)**2); its spectrum equals that of L exactly when every component is bipartite
Lazy Random Walk: (I + P)/2 = I - L_rw/2 with eigenvalues in [0, 1]; the column-stochastic form T = (I + W*D**(-1))/2 is the lazy diffusion operator used by diffusion wavelets and scattering
Oriented Incidence Factorisation: with B the \|E\| x N oriented incidence matrix (row of edge e = (i, j): +1 at i, -1 at j) and C = diag(w_e): L = B^T*C*B, so x^T L x = sum_(e=(i,j)) w_e*(x_i - x_j)**2
Dirichlet Form: x^T L x = sum_((i,j) in E) w_ij*(x_i - x_j)**2 = (1/2)*sum_(i,j) W_ij*(x_i - x_j)**2 with each undirected edge counted once in the first sum (machine-checked on 40 random graphs)
Normalised Dirichlet Form: x^T L_sym x = sum_((i,j) in E) w_ij*(x_i/sqrt(d_i) - x_j/sqrt(d_j))**2
Dirac Signal Energy: for the unit impulse delta_i, delta_i^T L delta_i = d_i (weighted degree) and delta_i^T L_sym delta_i = 1
Laplacian Spectrum Notation: 0 = lambda_0 <= lambda_1 <= ... <= lambda_(N-1) with orthonormal eigenvectors u_0, ..., u_(N-1); u_0 = 1/sqrt(N) on a connected graph; lambda_1 is the algebraic connectivity (Fiedler value) and u_1 a Fiedler vector
Kernel Of The Laplacian: dim ker L = number of connected components, ker L is spanned by the indicator vectors of the components; ker L_sym is spanned by D**(1/2) applied to those indicators (machine value: two disjoint triangles plus an isolated vertex has eigenvalue 0 with multiplicity 3 and eigenvalue 3 with multiplicity 4)
Courant-Fischer For Graphs: lambda_k = min over subspaces S with dim S = k + 1 of max over nonzero f in S of (f^T L f)/(f^T f) (k = 0..N-1); the Rayleigh quotient R(f) = f^T L f/f^T f lies in [lambda_0, lambda_(N-1)]
Regular Graph Coincidence: for a d-regular graph L = d*I - A, L_sym = L_rw = I - A/d and all three share eigenvectors, with lambda_L = d - mu_A and lambda_sym = 1 - mu_A/d
Complement Graph: the Laplacian of the complement G^c satisfies L(G^c) = N*I - J - L(G), so its nonzero-mode eigenvalues are N - lambda_k, k = 1..N-1 (machine-checked), and lambda_max(L) <= N with equality iff G^c is disconnected
Laplacian As Discrete Operator: on a path with free ends L is the negative second difference with Neumann (reflecting) boundary conditions; on a cycle it is the periodic second difference 2*f(i) - f(i-1) - f(i+1); L approximates -h**2*d**2/dx**2 on a uniform grid of spacing h
Manifold Limit Of Graph Laplacians: for points sampled i.i.d. from a smooth compact manifold M with density p, a Gaussian or epsilon-neighbourhood graph with bandwidth eps -> 0 slowly enough has the rescaled combinatorial Laplacian converging pointwise to the Laplace-Beltrami-type operator -Delta_M f - (2/p)*<grad p, grad f> (Belkin-Niyogi, Hein-Audibert-von Luxburg); the random-walk Laplacian removes the density term and the Coifman-Lafon alpha = 1 normalisation gives the pure Laplace-Beltrami operator
Directed Graph Matrices: for a directed weighted graph the adjacency W is not symmetric, out-degree d_i = sum_j W_ij, the random-walk Laplacian I - D**(-1)*W is not self-adjoint and has complex spectrum; undirected tools need a symmetrisation or the magnetic Laplacian (see the directed-graph part)

Spectral Inequalities And Identities (Machine-Checked On Random Graphs Unless Stated):

Trace Identities: tr(L) = sum_i d_i = 2*\|E\| (weighted: the sum of all W_ij), tr(L_sym) = N when no vertex is isolated, tr(A) = 0, tr(A**2) = 2*\|E\|, tr(A**3) = 6*(number of triangles), and tr(A**k) = number of closed walks of length k
Normalised Spectrum Range: all eigenvalues of L_sym lie in [0, 2]; the eigenvalue 2 occurs exactly as many times as there are bipartite connected components; for a connected bipartite graph with sides (V1, V2) the eigenvector is D**(1/2)*s with s = +1 on V1 and -1 on V2
Bipartite Spectral Symmetry: for a connected bipartite graph the spectrum of L_sym is symmetric about 1 (lambda <-> 2 - lambda via the sign matrix J = diag(+1 on V1, -1 on V2): J*L_sym*J = 2*I - L_sym) and the adjacency spectrum is symmetric about 0
Normalised Extremal Bounds: lambda_1(L_sym) <= N/(N - 1) <= lambda_(N-1)(L_sym) for N >= 2 without isolated vertices, with equality iff the graph is complete
Largest Laplacian Eigenvalue Bounds: d_max + 1 <= lambda_(N-1)(L) <= max over edges (i, j) of (d_i + d_j) <= 2*d_max, and lambda_(N-1)(L) <= N (Grone-Merris lower bound; Anderson-Morley upper bound); equality in the lower bound for K_(1,N-1) is lambda_max = N
Algebraic Connectivity Upper Bound: lambda_1(L) <= N/(N - 1)*d_min (Fiedler); lambda_1 > 0 iff the graph is connected
Matrix-Tree Theorem: the number of spanning trees tau(G) = det(L with one row and the same column deleted) = (1/N)*prod_(k=1..N-1) lambda_k; tau(K_N) = N**(N-2), tau(C_N) = N, tau(Petersen) = 2000, tau(Q_3) = 384, tau(Q_4) = 42467328, tau(K_(3,3)) = 81, tau(K_(4,4)) = 4096, tau(grid P_3 x P_3) = 192 (all computed exactly)
Effective Resistance: R_ij = (delta_i - delta_j)^T L^+ (delta_i - delta_j) for the Moore-Penrose pseudoinverse L^+; it is a metric, equals the voltage drop for unit current between i and j in the resistor network with conductances w_e
Foster Theorem: sum over edges e of w_e*R_e = N - 1 for a connected graph (checked on 10 random graphs with relative error below 1e-8); on edge-transitive graphs every edge has R_e = (N - 1)/\|E\|
Kirchhoff Index: Kf(G) = sum_(i<j) R_ij = N*sum_(k=1..N-1) 1/lambda_k
Cheeger Inequality (Normalised): with conductance h(G) = min over nonempty S != V of cut(S, S^c)/min(vol S, vol S^c) the bounds lambda_1(L_sym)/2 <= h(G) <= sqrt(2*lambda_1(L_sym)) hold (Chung; verified by brute force over all cuts of 40 random graphs)
Alon-Milman Inequality: for a d-regular graph with second-largest adjacency eigenvalue mu_2 and edge expansion h_E = min over \|S\| <= N/2 of \|E(S, S^c)\|/\|S\| the bounds (d - mu_2)/2 <= h_E <= sqrt(2*d*(d - mu_2)) hold (checked on Petersen, Q_3, Q_4, C_8, K_(3,3), Paley(13))
Interlacing Under Edge Addition: adding an edge with weight w to G gives lambda_k(L) <= lambda_k(L + w*b*b^T) <= lambda_(k+1)(L) for every k, with b = delta_i - delta_j (checked on 30 random edge insertions); eigenvalues are monotone non-decreasing in the edge weights
Discrete Courant Nodal Bound: for a connected graph and an eigenvalue lambda_k (0-indexed, simple) with an eigenvector that has no zero entry, the eigenvector has at most k + 1 strong nodal domains (maximal connected same-sign vertex sets); machine-checked on random graphs; Fiedler: u_1 has at most two weak nodal domains
Perron-Frobenius For Adjacency: for a connected graph the largest adjacency eigenvalue rho(A) is simple with a positive eigenvector, \|mu\| <= rho(A) for all eigenvalues, and -rho(A) is an eigenvalue iff the graph is bipartite; average degree <= rho(A) <= d_max
Cospectral Mates: the adjacency spectrum does not determine the graph: K_(1,4) and C_4 plus an isolated vertex have identical adjacency spectrum {2, 0, 0, 0, -2} (checked: equal characteristic polynomials) but different Laplacian spectra, and the 4 x 4 rook graph and the Shrikhande graph are non-isomorphic srg(16, 6, 2, 2) with the same spectrum {6, 2**6, -2**9} (computed); consequently the GFT eigenvalues alone never identify a graph
Spectrum Of The Complement Of Regular Graphs: for d-regular G on N vertices the adjacency eigenvalues of G^c are N - 1 - d (once) and -1 - mu_k for the other eigenvalues mu_k of G
Strongly Regular Graph Eigenvalues: for srg(n, k, lambda, mu) the nontrivial adjacency eigenvalues are the roots r, s of x**2 - (lambda - mu)*x - (k - mu) = 0; Petersen srg(10, 3, 0, 1) gives roots 1 and -2 (multiplicities 5 and 4), Paley(q) with q = 1 mod 4 is srg(q, (q-1)/2, (q-5)/4, (q-1)/4)
Closed Walk Count Example: the number of closed walks of length 5 in the Petersen graph is 3**5 + 5*1**5 + 4*(-2)**5 = 120, equal to tr(A**5) computed directly
Chung Diameter Bound: lambda_1(L_sym) >= 1/(D*vol(G)) for a connected graph with diameter D (Chung; machine-checked on 30 random graphs), the normalised analogue of Mohar's combinatorial bound
Normalised Second Moment Identity: sum_k (1 - lambda_k(L_sym))**2 = tr((D**(-1/2) A D**(-1/2))**2) = sum_(i,j) A_ij/(d_i*d_j) for an unweighted graph (verified on 30 random graphs), the second spectral moment of the random-walk operator

Graph Fourier Transform From The Laplacian (Shuman Et Al.):

Graph Fourier Transform Definition: with L = U*Lambda*U^T, U = [u_0 ... u_(N-1)] orthogonal and Lambda = diag(lambda_l), the GFT is f_hat(lambda_l) = <u_l, f> = sum_i u_l(i)*f(i), i.e. f_hat = U^T f (complex signals use conj(u_l(i)))
Inverse Graph Fourier Transform: f(i) = sum_(l=0..N-1) f_hat(lambda_l)*u_l(i), i.e. f = U*f_hat; exact because U is orthogonal (U^-1 = U^T, condition number 1)
Eigenvalue Ordering Convention: frequencies are the Laplacian eigenvalues lambda_l sorted ascending, low frequencies are smooth (small Dirichlet energy u_l^T L u_l = lambda_l), high frequencies oscillate across edges
DC Component: for a connected graph f_hat(0) = (1/sqrt(N))*sum_i f(i), i.e. the sum is sqrt(N)*f_hat(0), and a filter h(L) with h(0) = 1 preserves the sum
Dirac Spectrum: the GFT of delta_i is (u_0(i), u_1(i), ..., u_(N-1)(i)), the i-th row of U, with sum_l u_l(i)**2 = 1; the coherence mu = max_(i,l) \|u_l(i)\| lies in [1/sqrt(N), 1]
Eigenspace Projection Uniqueness: when lambda has multiplicity m the individual u_l are not unique (any orthonormal basis of the eigenspace works) and only the projection P_lambda f = sum_(l: lambda_l = lambda) f_hat(l)*u_l is canonical, so spectral-domain magnitudes are well defined only per eigenspace
Eigenvector Sign Ambiguity: u_l -> -u_l leaves L unchanged and flips the sign of f_hat(l); \|f_hat(l)\| is sign-invariant for simple eigenvalues
Graph Fourier Transform Cost: dense eigendecomposition costs O(N**3) once and each transform costs 2*N**2 flops (matrix-vector product) with N**2 memory; fast approximations are in the fallback part
Normalised Laplacian GFT: using L_sym = V*M*V^T the transform f_hat = V^T f is again orthonormal with frequencies mu_l in [0, 2]; the eigenvector for mu = 0 is D**(1/2)*1/sqrt(vol G), not constant
Random-Walk Laplacian GFT: right eigenvectors of L_rw are phi_l = D**(-1/2)*v_l with eigenvalue mu_l; they are D-orthonormal (phi_l^T D phi_m = delta_lm, checked), the transform is f_hat(l) = phi_l^T D f and the Parseval identity reads sum_i d_i*f(i)**2 = sum_l f_hat(l)**2
Which Laplacian: L is the choice for the Dirichlet-form smoothness x^T L x, L_sym removes degree bias and gives bounded spectrum [0, 2], L_rw describes diffusion/Markov dynamics; on regular graphs all coincide up to scale
Cycle GFT Is The DFT: for C_N the circulant L has complex eigenvectors u_k(j) = exp(2*pi*i*j*k/N)/sqrt(N) with eigenvalues 2 - 2*cos(2*pi*k/N) and the GFT equals the unitary DFT; eigenvalues for 0 < k < N/2 have multiplicity 2 so a real eigenbasis (cos, sin pairs) is only defined up to a rotation in each pair
Path GFT Is The DCT-II: for P_N the Laplacian eigenpairs are lambda_k = 2 - 2*cos(pi*k/N) with u_k(j) = sqrt(2/N)*cos(pi*k*(j + 1/2)/N) (k >= 1) and u_0 = 1/sqrt(N), exactly the orthonormal DCT-II basis (verified N = 2..11 with residual below 1e-12; GFT of [1, 2, 3, 4] on P_4 equals the orthonormal DCT-II [5, 2.230442, 0, 0.158513] up to sign)
Path Random-Walk Basis Is The DCT-I: the transition matrix of P_N (N >= 2) has eigenvectors cos(pi*k*j/(N-1)), j = 0..N-1, with P-eigenvalue cos(pi*k/(N-1)), so L_rw has eigenvalues 1 - cos(pi*k/(N-1)), k = 0..N-1, equal to those of L_sym(P_N) (verified N = 2..9)
Path Adjacency Basis Is The DST-I: A(P_N) has eigenpairs 2*cos(pi*k/(N+1)) with eigenvector sin(pi*k*(j+1)/(N+1)), k = 1..N, j = 0..N-1 (verified N = 2..11); the same vectors diagonalise tridiag(-1, 2, -1) = 2*I - A(P_N) with eigenvalues 2 - 2*cos(pi*k/(N+1))
Hypercube GFT Is The Walsh-Hadamard Transform: Q_d has L-eigenvectors the characters chi_S(x) = (-1)**\|S AND x\| (S subset of {1..d}) with eigenvalue 2*\|S\|; the GFT is the Walsh-Hadamard transform (verified for d = 1..5), frequency = Hamming weight of S
Grid And Torus GFT: the Cartesian products P_a x P_b and C_a x C_b have Laplacian eigenvalues lambda_i + lambda_j with tensor-product eigenvectors, so their GFT is the separable 2D DCT-II respectively 2D DFT (verified for (a, b) in {(2,3), (3,4), (4,4), (3,5)})

Boundary Variants Of The Path Laplacian And The Classical Transforms:
| Matrix (N x N) | Eigenpairs and the transform they give |
|---|---|
| **Free (Neumann) ends** | |
| Path Laplacian D - A of P_N | lambda_k = 2 - 2*cos(pi*k/N), vector cos(pi*k*(j + 1/2)/N), k = 0..N-1: DCT-II basis (DCT-III is its inverse) |
| **Dirichlet ends** | |
| tridiag(-1, 2, -1) | lambda_k = 2 - 2*cos(pi*k/(N + 1)), vector sin(pi*k*(j + 1)/(N + 1)), k = 1..N: DST-I basis |
| **Mixed ends** | |
| tridiag(-1, 2, -1) with entries (1, 2, ..., 2, 3) on the diagonal (free left end, antisymmetric right end) | lambda_k = 2 - 2*cos(pi*(k + 1/2)/N), vector cos(pi*(k + 1/2)*(j + 1/2)/N), k = 0..N-1: DCT-IV basis (verified N = 2..11) |
| **Periodic** | |
| circulant of C_N | lambda_k = 2 - 2*cos(2*pi*k/N), vector exp(2*pi*i*j*k/N): DFT basis |
| **Random-walk operator** | |
| P = D**(-1)*A of P_N | eigenvalue cos(pi*k/(N - 1)), vector cos(pi*k*j/(N - 1)): DCT-I basis |

Graph Fourier Transform From The Adjacency Matrix (Sandryhaila-Moura):

Graph Shift Operator: a matrix S with S_ij != 0 only if (j, i) is an edge, in the DSP_G framework S = A (adjacency of a directed weighted graph); the shifted signal is (A s)(i) = sum_j A_ij*s(j); other shifts used are L, L_sym and P
Directed Cycle Shift: the adjacency of the directed cycle on N vertices is the cyclic permutation matrix; it is circulant, its eigenvalues are the N-th roots of unity and its eigenvectors the DFT vectors, so DSP_G reduces to classical periodic time-series DSP
Graph Filter: h(A) = sum_(l=0..L-1) h_l*A**l, output s_out = h(A)*s; filters of this form are linear, shift-invariant (commute with A) and implementable with L - 1 shifts, cost O(L*\|E\|) for sparse A
Cayley-Hamilton Reduction: every polynomial in A equals a polynomial of degree less than deg m_A with m_A the minimal polynomial, so at most deg m_A independent filter coefficients exist (for symmetric A, deg m_A equals the number of distinct eigenvalues)
Shift-Invariant Filters Are Polynomials iff Nonderogatory: every matrix commuting with A is a polynomial in A iff the minimal polynomial of A equals its characteristic polynomial; for symmetric A this means all eigenvalues are simple (verified through the commutant dimension, see the table below)
Adjacency GFT: with A = V*J*V^(-1) the Jordan decomposition, the GFT is s_hat = V^(-1) s and the inverse is s = V s_hat; for diagonalisable A the matrix J is diagonal Lambda and the frequencies are the eigenvalues
Spectral Domain Filtering: for diagonalisable A the filter acts as s_hat_out = diag(h(lambda_k))*s_hat, so the frequency response is h(lambda_k) at the eigenvalue lambda_k (filtering is multiplication in the spectral domain)
Jordan Block Response: a Jordan block of size r at eigenvalue lambda is mapped by h to the upper-triangular Toeplitz matrix with first row (h(lambda), h'(lambda), h''(lambda)/2!, ..., h**(r-1)(lambda)/(r-1)!)
Undirected Adjacency GFT: for symmetric A the eigenvectors can be chosen orthonormal so the GFT is unitary and coincides with the Laplacian GFT on regular graphs (L = d*I - A, frequency mu_A = d - lambda_L)
Frequency Ordering For The Adjacency GFT: eigenvalues are complex or real with no natural order; Sandryhaila-Moura order them by total variation of the eigenvector, TV_G(v_k) = \|\|v_k - A_norm*v_k\|\|_1 = \|1 - lambda_k/\|lambda_max\|\|*\|\|v_k\|\|_1, so the eigenvalue closest to lambda_max is the lowest frequency
Adjacency Versus Laplacian: the adjacency shift is defined for directed graphs and generalises the time shift, the Laplacian is positive semidefinite with orthonormal eigenvectors and an energy interpretation x^T L x; for non-regular undirected graphs they give different bases

Commutant Dimension Of The Adjacency Matrix (Machine-Computed Exactly With Fractions):
| Graph | dim of {X : A X = X A} versus number of distinct adjacency eigenvalues |
|---|---|
| **Nonderogatory (all filters are polynomials)** | |
| P_4, P_5 | commutant dimension 4 and 5 equal to the 4 and 5 distinct (simple) eigenvalues: every shift-invariant filter is a polynomial in A |
| **Derogatory (more shift-invariant operators than polynomials)** | |
| K_4 | commutant dimension 10 = 3**2 + 1**2 from eigenvalue multiplicities (3, 1) versus only 2 polynomials: e.g. the transposition swapping two vertices commutes with A but is no polynomial in A |
| C_4 | commutant dimension 6 = 1 + 2**2 + 1 versus 3 distinct eigenvalues |
| C_5 | commutant dimension 9 = 1 + 2**2 + 2**2 versus 3 distinct eigenvalues |
| Q_3 | commutant dimension 20 = 1 + 3**2 + 3**2 + 1 versus 4 distinct eigenvalues |
| Petersen | commutant dimension 42 = 1 + 5**2 + 4**2 versus 3 distinct eigenvalues |

Frequency, Total Variation, Zero Crossings And Smoothness:

Dirichlet Energy In The Spectral Domain: f^T L f = sum_l lambda_l*\|f_hat(l)\|**2 and the Rayleigh quotient R(f) = sum_l lambda_l*\|f_hat(l)\|**2/sum_l \|f_hat(l)\|**2 is the spectral centroid of the signal (machine-checked; example P_4 with f = [1, 2, 3, 4]: f^T L f = 3)
Smoothness Lower Bound: for f orthogonal to the constant vector on a connected graph f^T L f >= lambda_1*\|\|f\|\|**2, with equality iff f is a Fiedler vector
Sobolev Smoothness Seminorms: \|\|f\|\|_(H^s)**2 = sum_l (1 + lambda_l)**s*\|f_hat(l)\|**2 = f^T (I + L)**s f for real s; the semi-norm f^T L**s f penalises high frequencies more strongly as s grows
p-Dirichlet Form: S_p(f) = sum_((i,j) in E) w_ij*\|f(i) - f(j)\|**p; p = 2 is the Laplacian quadratic form, p = 1 is the graph total variation TV(f) = sum_e w_e*\|f_i - f_j\| (piecewise-constant signals have small TV)
Zero Crossings: Z(f) = \|{(i, j) in E : f(i)*f(j) < 0}\| counts edges across which the sign changes, a combinatorial frequency measure
Path Zero Crossings: the Laplacian eigenvector of P_N for lambda_k = 2 - 2*cos(pi*k/N) has exactly k sign changes along the path (verified N = 2..11, all k), so frequency order equals zero-crossing order
Cycle Zero Crossings: for 0 < k < N/2 a real vector cos(2*pi*k*j/N + phi) with generic phase phi has exactly 2*k sign changes around C_N (verified N = 7, 8, 9, 12), so the double eigenvalue 2 - 2*cos(2*pi*k/N) carries 2k crossings
Hypercube Zero Crossings: the Walsh vector chi_S on Q_d changes sign exactly across the edges in the \|S\| directions i in S, so Z(chi_S) = \|S\|*2**(d-1) while lambda = 2*\|S\| (verified d = 1..5)
Graph Total Variation Of Sandryhaila-Moura: TV_G(s) = \|\|s - (1/\|lambda_max\|)*A*s\|\|_1; on the directed cycle C_5 the signal s = (1, 2, 3, 4, 5) has TV_G = 1 + 1 + 1 + 1 + 4 = 8
Bandlimited Space: PW_omega(G) = span{u_l : lambda_l <= omega}, the signals with f_hat(l) = 0 for lambda_l > omega; a K-bandlimited signal is supported on the first K eigenvectors (dimension K)
Frequency In The Normalised Laplacian: the largest frequency is 2 and is attained only by bipartite components, where the eigenvector alternates sign between the two sides after degree scaling

| Eigenvector index k on P_5 (lambda_k = 2 - 2*cos(pi*k/5)) | Zero crossings and l1 edge total variation of the unit-norm eigenvector |
|---|---|
| **Eigenvectors of the 5-vertex path (machine values)** | |
| k = 1, lambda = 0.381966 | 1 sign change, sum_e abs(u(i) - u(i+1)) = 1.203002 |
| k = 2, lambda = 1.381966 | 2 sign changes, edge l1 variation 2.288246 |
| k = 3, lambda = 2.618034 | 3 sign changes, edge l1 variation 3.149500 |
| k = 4, lambda = 3.618034 | 4 sign changes, edge l1 variation 3.702459 |

Parseval, Convolution, Translation, Modulation And Dilation On Graphs:

Parseval Relation: <f, g> = <f_hat, g_hat> and \|\|f\|\|_2**2 = sum_l \|f_hat(l)\|**2 for the Laplacian GFT (U orthogonal)
Generalised Graph Convolution: (f * g)(i) = sum_l f_hat(l)*g_hat(l)*u_l(i), i.e. GFT(f * g) = f_hat . g_hat (convolution in the vertex domain is pointwise multiplication in the spectral domain)
Convolution Algebra Properties: * is commutative, associative, distributive over addition, compatible with scalars, and has identity g_0(i) = sum_l u_l(i) (the signal with g_hat = 1)
Convolution Sum Rule: sum_i (f * g)(i) = sqrt(N)*f_hat(0)*g_hat(0) = (1/sqrt(N))*(sum_i f(i))*(sum_i g(i)) for connected graphs where u_0 = 1/sqrt(N)
Filter As Convolution: for a spectral kernel h the filtered signal h(L) f = U*h(Lambda)*U^T f = f * g with g_hat(l) = h(lambda_l); a vertex-domain filter exists for every real kernel (no causality constraint)
Generalised Translation: T_i g = sqrt(N)*(g * delta_i), i.e. (T_i g)(n) = sqrt(N)*sum_l g_hat(l)*u_l(i)*u_l(n); on the cycle C_N with the complex DFT eigenvectors this is the circular shift (T_i g)(n) = g(n - i) (verified numerically); on general graphs it is not an isometry and is not a group action
Generalised Modulation: (M_k g)(n) = sqrt(N)*u_k(n)*g(n); on C_N with complex eigenvectors it is the frequency shift exp(2*pi*i*k*n/N)*g(n)
Dilation: the spectral dilation of a kernel g_hat by scale t is g_hat(t*lambda), applied as g_hat(t*L); in the vertex domain it is a localised operator whose spatial spread grows with t
Polynomial Locality: if h is a polynomial of degree K then (h(L) f)(i) depends only on f at vertices within hop distance K of i, since L**k has nonzero entries only between vertices at distance at most k
Support Locality Theorem: the kernel entry (h(L))_(ij) = 0 whenever d_G(i, j) > K for a degree-K polynomial h, so the filtered impulse h(L) delta_i is supported in the K-hop ball around i (Hammond et al. Lemma 5.2)

==================== EXACT SPECTRA AND EIGENVECTORS OF NAMED GRAPHS (VERIFIED BY COMPUTATION) ====================

Closed-Form Laplacian And Adjacency Spectra Of Graph Families:
| Graph family (N vertices) | Spectrum (value^multiplicity) and eigenvectors |
|---|---|
| **Complete and bipartite graphs** | |
| Complete graph K_N | L: 0 and N with multiplicity N - 1; A: N - 1 and -1 with multiplicity N - 1; L_sym: 0 and N/(N - 1) with multiplicity N - 1; every vector orthogonal to 1 is an eigenvector, so the GFT basis is arbitrary on that subspace |
| Complete bipartite K_(m,n) | L: 0, n with multiplicity m - 1, m with multiplicity n - 1, and m + n (sides of sizes m and n); A: sqrt(m*n), -sqrt(m*n), 0^(m+n-2); verified for (m, n) in {(2,3), (3,3), (2,5), (4,4), (1,6)} |
| Star S_n = K_(1,n) (n leaves) | L: 0, 1^(n-1), n + 1; A: sqrt(n), -sqrt(n), 0^(n-1); eigenvalue 1 eigenvectors are the zero-sum vectors on the leaves |
| Complete multipartite K_(n_1,...,n_p), N = sum n_i | L: 0, N^(p-1), (N - n_i)^(n_i - 1) for each part i (verified for (2,2,2), (2,3,4), (3,3,3), (1,1,3)) |
| **Paths, cycles and wheels** | |
| Path P_N | L: 2 - 2*cos(pi*k/N), k = 0..N-1 (eigenvectors DCT-II); A: 2*cos(pi*k/(N + 1)), k = 1..N (eigenvectors DST-I); L_sym and L_rw: 1 - cos(pi*k/(N - 1)), k = 0..N-1 (L_rw eigenvectors DCT-I); all simple eigenvalues |
| Cycle C_N | L: 2 - 2*cos(2*pi*k/N), k = 0..N-1 (multiplicity 2 for 0 < k < N/2); A: 2*cos(2*pi*k/N); eigenvectors DFT; for even N the eigenvalue 4 of L (k = N/2) has the alternating eigenvector (-1)**j |
| Wheel W_N (hub plus C_N, N + 1 vertices) | L: 0, N + 1, 3 - 2*cos(2*pi*k/N) for k = 1..N - 1 (verified N = 4..8) |
| Prism C_N x K_2 | L: 2 - 2*cos(2*pi*k/N) and 4 - 2*cos(2*pi*k/N), k = 0..N-1 (verified N = 4, 5, 6) |
| Mobius ladder = circulant C_(2N)(1, N) | A: 2*cos(pi*k/N) + (-1)**k, k = 0..2N-1 (verified N = 4, 5, 6) |
| **Hypercubes and Hamming graphs** | |
| Hypercube Q_d (2**d vertices) | L: 2*j with multiplicity C(d, j), j = 0..d; A: d - 2*j with multiplicity C(d, j); eigenvectors Walsh characters chi_S, j = \|S\| |
| Hamming graph H(d, q) = K_q^(box d) | L: q*j with multiplicity C(d, j)*(q-1)**j; A: d*(q-1) - q*j with the same multiplicity (verified (d, q) in {(2,3), (3,3), (2,4), (3,2), (2,5)}); H(2, 4) has spectrum {6, 2^6, -2^9} like the Shrikhande graph |
| **Johnson and Kneser graphs** | |
| Johnson graph J(n, k) | A: (k - i)*(n - k - i) - i with multiplicity C(n, i) - C(n, i-1), i = 0..k (verified n <= 8; J(6, 3) = {9, 3^5, -1^9, -3^5}); degree k*(n - k) |
| Kneser graph K(n, k) (n >= 2k + 1) | A: (-1)**i*C(n - k - i, k - i) with multiplicity C(n, i) - C(n, i-1), i = 0..k (verified n <= 8); K(5, 2) is the Petersen graph, K(6, 2) = {6, 1^9, -3^5} |
| **Strongly regular graphs** | |
| Petersen graph | A: 3, 1^5, -2^4; L: 0, 2^5, 5^4; L_sym: 0, (2/3)^5, (5/3)^4; automorphism group S_5 of order 120 forces multiplicities 5 and 4 (irreducible S_5 representations of dimension 5 and 4) |
| Paley graph on q = 1 mod 4 (prime power) vertices | A: (q - 1)/2 once and (-1 + sqrt(q))/2, (-1 - sqrt(q))/2 each with multiplicity (q - 1)/2 (verified q = 5, 13, 17, 29); L: 0, (q - 1)/2 - (-1 + sqrt(q))/2 = (q - sqrt(q))/2 and (q + sqrt(q))/2 each (q - 1)/2 times; self-complementary |
| Clebsch graph srg(16, 5, 0, 2) (Cayley graph on Z_2**4 with generators e_1..e_4 and 1111) | A: 5, 1^10, -3^5; L: 0, 4^10, 8^5 (computed exactly) |
| Shrikhande graph and 4 x 4 rook graph, srg(16, 6, 2, 2) | A: 6, 2^6, -2^9 for both (non-isomorphic cospectral pair, computed); L: 0, 4^6, 8^9 |
| 3 x 3 rook graph K_3 box K_3 = L(K_(3,3)) = Paley(9) | A: 4, 1^4, -2^4; L: 0, 3^4, 6^4 (computed) |
| Heawood graph (incidence graph of the Fano plane, 14 vertices) | A: 3, -3, sqrt(2)^6, -sqrt(2)^6 (verified); bipartite so the spectrum is symmetric about 0 |
| **Circulants** | |
| Circulant graph C_N(S) with S = -S | A: sum_(s in S) exp(2*pi*i*s*k/N) = sum over s in S with s != N/2 of cos(2*pi*s*k/N) + (-1)**k if N/2 in S, k = 0..N-1 (verified C_8(1,3), C_9(1,2), C_12(1,5), C_10(2,3,5)); eigenvectors DFT |
| **Line graphs** | |
| Line graph L(G) of a k-regular graph with N vertices and M = N*k/2 edges | A: mu_i + k - 2 for each adjacency eigenvalue mu_i of G, and -2 with multiplicity M - N (verified for Petersen, K_5, Q_3, C_6); in general A(L(G)) = B^T B - 2I with B the unsigned vertex-edge incidence matrix |
| Octahedron K_(2,2,2) = L(K_4) | A: 4, 0^3, -2^2; L: 0, 4^3, 6^2 (computed) |
| Complement of Petersen = L(K_5) = J(5, 2) | A: 6, 1^4, -2^5; L: 0, 5^4, 8^5 (computed) |
| L(Petersen) | A: 4, 2^5, -1^4, -2^5; L: 0, 2^5, 5^4, 6^5 (computed) |

Product Graphs, Joins And Complements:

Cartesian Product Spectrum: for the Cartesian product G box H (vertex pairs, an edge when one coordinate is equal and the other adjacent) L = L_G (x) I + I (x) L_H, so Laplacian eigenvalues are lambda_i(G) + mu_j(H) with eigenvectors u_i (x) v_j; adjacency eigenvalues add likewise
Tensor Product Spectrum: for the tensor (categorical, Kronecker) product G x H the adjacency matrix is A_G (x) A_H with eigenvalues products lambda_i*mu_j (verified P_3 x C_4); the Laplacian is not additive
Strong Product Spectrum: for the strong product the adjacency eigenvalues are (lambda_i + 1)*(mu_j + 1) - 1 (verified P_3 with C_4)
Join Spectrum: for the join G1 v G2 (all edges between the vertex sets, n1 and n2 vertices) the Laplacian spectrum is 0, n1 + n2, mu_i + n2 for the nonzero-mode eigenvalues mu_i of G1 and nu_j + n1 for those of G2 (verified P_3 v C_4)
Grid Spectrum: P_a box P_b has L-eigenvalues 4 - 2*cos(pi*i/a) - 2*cos(pi*j/b), i in 0..a-1, j in 0..b-1 and eigenvectors cos(pi*i*(x + 1/2)/a)*cos(pi*j*(y + 1/2)/b) (the 2D DCT-II basis; verified)
Torus Spectrum: C_a box C_b has L-eigenvalues 4 - 2*cos(2*pi*i/a) - 2*cos(2*pi*j/b) with the 2D DFT eigenvectors (verified)
Hypercube As Iterated Product: Q_d = K_2 box ... box K_2 (d factors) so its spectrum is the d-fold sum of {0, 2} with binomial multiplicities
Rook Graph Spectrum: the rook graph K_m box K_n has L-eigenvalues 0 (once), m (m - 1 times), n (n - 1 times) and m + n ((m - 1)*(n - 1) times), the sums of the eigenvalues {0, m^(m-1)} of K_m and {0, n^(n-1)} of K_n (3 x 3 case computed: 0, 3^4, 6^4)
Algebraic Connectivity Of A Product: lambda_1(G box H) = min(lambda_1(G), lambda_1(H)), so the algebraic connectivity of a product is the smaller factor value
Laplacian Spectrum Of A Disjoint Union: the union of the spectra, with eigenvalue 0 multiplicity equal to the number of components
Laplacian Spectral Counting Of Trees: a tree on N vertices has tau = 1 and product of the nonzero Laplacian eigenvalues equal to N

Computed Laplacian Spectra Of Named Graphs (Exact Where Integers, 6 Digits Otherwise):

| Graph | Laplacian L = D - A spectrum (value^multiplicity; machine value to 6 digits when irrational) |
|---|---|
| **Laplacian spectra, machine computed** | |
| Laplacian spectrum of P3 | 0, 1, 3 |
| Laplacian spectrum of P4 | 0, 0.585786, 2, 3.414214 |
| Laplacian spectrum of P5 | 0, 0.381966, 1.381966, 2.618034, 3.618034 |
| Laplacian spectrum of P6 | 0, 0.267949, 1, 2, 3, 3.732051 |
| Laplacian spectrum of C3 | 0, 3^2 |
| Laplacian spectrum of C5 | 0, 1.381966^2, 3.618034^2 |
| Laplacian spectrum of C6 | 0, 1^2, 3^2, 4 |
| Laplacian spectrum of C7 | 0, 0.75302^2, 2.445042^2, 3.801938^2 |
| Laplacian spectrum of C8 | 0, 0.585786^2, 2^2, 3.414214^2, 4 |
| Laplacian spectrum of K4 | 0, 4^3 |
| Laplacian spectrum of K6 | 0, 6^5 |
| Laplacian spectrum of K_{2,3} | 0, 2^2, 3, 5 |
| Laplacian spectrum of K_{3,3} | 0, 3^4, 6 |
| Laplacian spectrum of K_{2,4} | 0, 2^3, 4, 6 |
| Laplacian spectrum of S_4 (star, 4 leaves) | 0, 1^3, 5 |
| Laplacian spectrum of S_5 (star, 5 leaves) | 0, 1^4, 6 |
| Laplacian spectrum of Q2 (= C4) | 0, 2^2, 4 |
| Laplacian spectrum of Q3 | 0, 2^3, 4^3, 6 |
| Laplacian spectrum of Q4 | 0, 2^4, 4^6, 6^4, 8 |
| Laplacian spectrum of grid P2 x P3 | 0, 1, 2, 3^2, 5 |
| Laplacian spectrum of grid P3 x P3 | 0, 1^2, 2, 3^2, 4^2, 6 |
| Laplacian spectrum of grid P3 x P4 | 0, 0.585786, 1, 1.585786, 2, 3^2, 3.414214, 3.585786, 4.414214, 5, 6.414214 |
| Laplacian spectrum of torus C3 x C3 | 0, 3^4, 6^4 |
| Laplacian spectrum of torus C4 x C4 (= Q4) | 0, 2^4, 4^6, 6^4, 8 |
| Laplacian spectrum of Petersen | 0, 2^5, 5^4 |
| Laplacian spectrum of Paley(5) (= C5) | 0, 1.381966^2, 3.618034^2 |
| Laplacian spectrum of Paley(13) | 0, 4.697224^6, 8.302776^6 |
| Laplacian spectrum of Paley(17) | 0, 6.438447^8, 10.561553^8 |
| Laplacian spectrum of prism C3 x K2 | 0, 2, 3^2, 5^2 |
| Laplacian spectrum of octahedron K_{2,2,2} = L(K4) | 0, 4^3, 6^2 |
| Laplacian spectrum of L(K5) (complement of Petersen) | 0, 5^4, 8^5 |
| Laplacian spectrum of L(K_{3,3}) (3 x 3 rook graph) | 0, 3^4, 6^4 |
| Laplacian spectrum of circulant C8(1,2) | 0, 2.585786^2, 4, 5.414214^2, 6^2 |
| Laplacian spectrum of circulant C10(1,3) | 0, 3^4, 5^4, 8 |

Computed Adjacency Spectra With Edge, Triangle And Spanning-Tree Counts:
| Graph | Adjacency spectrum (value^multiplicity) and number of edges, triangles, spanning trees |
|---|---|
| **Adjacency spectra, machine computed** | |
| Adjacency spectrum of P3 | -1.414214, 0, 1.414214; edges 2, triangles 0, spanning trees 1 |
| Adjacency spectrum of P4 | -1.618034, -0.618034, 0.618034, 1.618034; edges 3, triangles 0, spanning trees 1 |
| Adjacency spectrum of P5 | -1.732051, -1, 0, 1, 1.732051; edges 4, triangles 0, spanning trees 1 |
| Adjacency spectrum of P6 | -1.801938, -1.24698, -0.445042, 0.445042, 1.24698, 1.801938; edges 5, triangles 0, spanning trees 1 |
| Adjacency spectrum of C3 | -1^2, 2; edges 3, triangles 1, spanning trees 3 |
| Adjacency spectrum of C5 | -1.618034^2, 0.618034^2, 2; edges 5, triangles 0, spanning trees 5 |
| Adjacency spectrum of C6 | -2, -1^2, 1^2, 2; edges 6, triangles 0, spanning trees 6 |
| Adjacency spectrum of C7 | -1.801938^2, -0.445042^2, 1.24698^2, 2; edges 7, triangles 0, spanning trees 7 |
| Adjacency spectrum of C8 | -2, -1.414214^2, 0^2, 1.414214^2, 2; edges 8, triangles 0, spanning trees 8 |
| Adjacency spectrum of K4 | -1^3, 3; edges 6, triangles 4, spanning trees 16 |
| Adjacency spectrum of K6 | -1^5, 5; edges 15, triangles 20, spanning trees 1296 |
| Adjacency spectrum of K_{2,3} | -2.44949, 0^3, 2.44949; edges 6, triangles 0, spanning trees 12 |
| Adjacency spectrum of K_{3,3} | -3, 0^4, 3; edges 9, triangles 0, spanning trees 81 |
| Adjacency spectrum of K_{2,4} | -2.828427, 0^4, 2.828427; edges 8, triangles 0, spanning trees 32 |
| Adjacency spectrum of S_4 (star, 4 leaves) | -2, 0^3, 2; edges 4, triangles 0, spanning trees 1 |
| Adjacency spectrum of S_5 (star, 5 leaves) | -2.236068, 0^4, 2.236068; edges 5, triangles 0, spanning trees 1 |
| Adjacency spectrum of Q2 (= C4) | -2, 0^2, 2; edges 4, triangles 0, spanning trees 4 |
| Adjacency spectrum of Q3 | -3, -1^3, 1^3, 3; edges 12, triangles 0, spanning trees 384 |
| Adjacency spectrum of Q4 | -4, -2^4, 0^6, 2^4, 4; edges 32, triangles 0, spanning trees 42467328 |
| Adjacency spectrum of grid P2 x P3 | -2.414214, -1, -0.414214, 0.414214, 1, 2.414214; edges 7, triangles 0, spanning trees 15 |
| Adjacency spectrum of grid P3 x P3 | -2.828427, -1.414214^2, 0^3, 1.414214^2, 2.828427; edges 12, triangles 0, spanning trees 192 |
| Adjacency spectrum of grid P3 x P4 | -3.032248, -2.032248, -1.618034, -0.79618, -0.618034, -0.20382, 0.20382, 0.618034, 0.79618, 1.618034, 2.032248, 3.032248; edges 17, triangles 0, spanning trees 2415 |
| Adjacency spectrum of torus C3 x C3 | -2^4, 1^4, 4; edges 18, triangles 6, spanning trees 11664 |
| Adjacency spectrum of torus C4 x C4 (= Q4) | -4, -2^4, 0^6, 2^4, 4; edges 32, triangles 0, spanning trees 42467328 |
| Adjacency spectrum of Petersen | -2^4, 1^5, 3; edges 15, triangles 0, spanning trees 2000 |
| Adjacency spectrum of Paley(5) (= C5) | -1.618034^2, 0.618034^2, 2; edges 5, triangles 0, spanning trees 5 |
| Adjacency spectrum of Paley(13) | -2.302776^6, 1.302776^6, 6; edges 39, triangles 26, spanning trees 270672597 |
| Adjacency spectrum of Paley(17) | -2.561553^8, 1.561553^8, 8; edges 68, triangles 68, spanning trees 26891955273728 |
| Adjacency spectrum of prism C3 x K2 | -2^2, 0^2, 1, 3; edges 9, triangles 2, spanning trees 75 |
| Adjacency spectrum of octahedron K_{2,2,2} = L(K4) | -2^2, 0^3, 4; edges 12, triangles 8, spanning trees 384 |
| Adjacency spectrum of L(K5) (complement of Petersen) | -2^5, 1^4, 6; edges 30, triangles 30, spanning trees 2048000 |
| Adjacency spectrum of L(K_{3,3}) (3 x 3 rook graph) | -2^4, 1^4, 4; edges 18, triangles 6, spanning trees 11664 |
| Adjacency spectrum of circulant C8(1,2) | -2^2, -1.414214^2, 0, 1.414214^2, 4; edges 16, triangles 8, spanning trees 3528 |
| Adjacency spectrum of circulant C10(1,3) | -4, -1^4, 1^4, 4; edges 20, triangles 0, spanning trees 40500 |

Computed Normalised Laplacian Spectra:
| Graph | Normalised Laplacian L_sym = I - D**(-1/2) A D**(-1/2) spectrum (machine value, 6 digits) |
|---|---|
| **Normalised spectra, machine computed** | |
| Normalised Laplacian spectrum of P3 | 0, 1, 2 |
| Normalised Laplacian spectrum of P4 | 0, 0.5, 1.5, 2 |
| Normalised Laplacian spectrum of P5 | 0, 0.292893, 1, 1.707107, 2 |
| Normalised Laplacian spectrum of P6 | 0, 0.190983, 0.690983, 1.309017, 1.809017, 2 |
| Normalised Laplacian spectrum of C3 | 0, 1.5^2 |
| Normalised Laplacian spectrum of C5 | 0, 0.690983^2, 1.809017^2 |
| Normalised Laplacian spectrum of C6 | 0, 0.5^2, 1.5^2, 2 |
| Normalised Laplacian spectrum of C7 | 0, 0.37651^2, 1.222521^2, 1.900969^2 |
| Normalised Laplacian spectrum of C8 | 0, 0.292893^2, 1^2, 1.707107^2, 2 |
| Normalised Laplacian spectrum of K4 | 0, 1.333333^3 |
| Normalised Laplacian spectrum of K6 | 0, 1.2^5 |
| Normalised Laplacian spectrum of K_{2,3} | 0, 1^3, 2 |
| Normalised Laplacian spectrum of K_{3,3} | 0, 1^4, 2 |
| Normalised Laplacian spectrum of K_{2,4} | 0, 1^4, 2 |
| Normalised Laplacian spectrum of S_4 (star, 4 leaves) | 0, 1^3, 2 |
| Normalised Laplacian spectrum of S_5 (star, 5 leaves) | 0, 1^4, 2 |
| Normalised Laplacian spectrum of Q2 (= C4) | 0, 1^2, 2 |
| Normalised Laplacian spectrum of Q3 | 0, 0.666667^3, 1.333333^3, 2 |
| Normalised Laplacian spectrum of Q4 | 0, 0.5^4, 1^6, 1.5^4, 2 |
| Normalised Laplacian spectrum of grid P2 x P3 | 0, 0.5, 0.833333, 1.166667, 1.5, 2 |
| Normalised Laplacian spectrum of grid P3 x P3 | 0, 0.42265^2, 1^3, 1.57735^2, 2 |
| Normalised Laplacian spectrum of grid P3 x P4 | 0, 0.233524, 0.392375, 0.713421, 0.725708, 0.93677, 1.06323, 1.274292, 1.286579, 1.607625, 1.766476, 2 |
| Normalised Laplacian spectrum of torus C3 x C3 | 0, 0.75^4, 1.5^4 |
| Normalised Laplacian spectrum of torus C4 x C4 (= Q4) | 0, 0.5^4, 1^6, 1.5^4, 2 |
| Normalised Laplacian spectrum of Petersen | 0, 0.666667^5, 1.666667^4 |
| Normalised Laplacian spectrum of Paley(13) | 0, 0.782871^6, 1.383796^6 |
| Normalised Laplacian spectrum of Paley(17) | 0, 0.804806^8, 1.320194^8 |
| Normalised Laplacian spectrum of prism C3 x K2 | 0, 0.666667, 1^2, 1.666667^2 |
| Normalised Laplacian spectrum of octahedron K_{2,2,2} = L(K4) | 0, 1^3, 1.5^2 |
| Normalised Laplacian spectrum of L(K5) (complement of Petersen) | 0, 0.833333^4, 1.333333^5 |
| Normalised Laplacian spectrum of L(K_{3,3}) (3 x 3 rook graph) | 0, 0.75^4, 1.5^4 |
| Normalised Laplacian spectrum of circulant C8(1,2) | 0, 0.646447^2, 1, 1.353553^2, 1.5^2 |
| Normalised Laplacian spectrum of circulant C10(1,3) | 0, 0.75^4, 1.25^4, 2 |

Computed Conductance And Cheeger Bounds:
| Graph | conductance h = min cut(S)/min(vol S, vol S^c), lambda_2(L_sym), Cheeger bounds lambda_2/2 <= h <= sqrt(2 lambda_2) |
|---|---|
| **Conductance and Cheeger bounds, exact enumeration** | |
| Conductance data of P4 | h = 1/3 = 0.333333, lambda_2 = 0.500000, bounds [0.250000, 1.000000] |
| Conductance data of P6 | h = 1/5 = 0.200000, lambda_2 = 0.190983, bounds [0.095492, 0.618034] |
| Conductance data of C6 | h = 1/3 = 0.333333, lambda_2 = 0.500000, bounds [0.250000, 1.000000] |
| Conductance data of C8 | h = 1/4 = 0.250000, lambda_2 = 0.292893, bounds [0.146447, 0.765367] |
| Conductance data of K4 | h = 2/3 = 0.666667, lambda_2 = 1.333333, bounds [0.666667, 1.632993] |
| Conductance data of K_{3,3} | h = 5/9 = 0.555556, lambda_2 = 1.000000, bounds [0.500000, 1.414214] |
| Conductance data of S_5 | h = 1 = 1.000000, lambda_2 = 1.000000, bounds [0.500000, 1.414214] |
| Conductance data of Q3 | h = 1/3 = 0.333333, lambda_2 = 0.666667, bounds [0.333333, 1.154701] |
| Conductance data of Petersen | h = 1/3 = 0.333333, lambda_2 = 0.666667, bounds [0.333333, 1.154701] |
| Conductance data of prism C3 x K2 | h = 1/3 = 0.333333, lambda_2 = 0.666667, bounds [0.333333, 1.154701] |
| Conductance data of grid P3 x P3 | h = 1/3 = 0.333333, lambda_2 = 0.422650, bounds [0.211325, 0.919402] |
| Conductance data of C10 (n=10) | h = 1/5 = 0.200000, lambda_2 = 0.190983, bounds [0.095492, 0.618034] |
| Conductance data of Q4 | h = 1/4 = 0.250000, lambda_2 = 0.500000, bounds [0.250000, 1.000000] |

Exact Effective Resistances Of Named Graphs:
| Graph and vertex pair | Exact effective resistance (unit edge conductances) |
|---|---|
| **Effective resistances, exact rational arithmetic** | |
| Effective resistance, Petersen, adjacent vertices | 3/5 |
| Effective resistance, Petersen, non-adjacent vertices | 4/5 |
| Effective resistance, K5, any pair | 2/5 |
| Effective resistance, C8, antipodal (distance 4) | 2 |
| Effective resistance, C8, distance 2 | 3/2 |
| Effective resistance, P6, end to end | 5 |
| Effective resistance, Q3, adjacent | 7/12 |
| Effective resistance, Q3, antipodal | 5/6 |
| Effective resistance, K_{3,3}, same side | 2/3 |
| Effective resistance, K_{3,3}, opposite sides | 5/9 |
| Effective resistance, grid P3 x P3, corner to corner | 3/2 |
| Effective resistance, star S_5, leaf to leaf | 2 |

==================== GRAPH CONVOLUTION AND FILTERING: POLYNOMIAL, CHEBYSHEV, LANCZOS, ARMA AND RATIONAL ====================

Spectral Graph Filters And Their Costs:

Spectral Filter: for a kernel h: [0, lambda_max] -> R the filter is h(L) = U*h(Lambda)*U^T, output y = h(L) x with GFT y_hat(l) = h(lambda_l)*x_hat(l); only the values of h on the Laplacian spectrum matter
Polynomial Filter: h(L) = sum_(k=0..K) a_k*L**k is K-hop localised (the (i, j) entry vanishes if hop distance exceeds K; verified on P_8 for K = 1..4 including that the entry at distance exactly K is nonzero) and costs K sparse matrix-vector products, 2*K*\|E\| multiply-adds
Filter Operator Norm: \|\|h(L)\|\|_2 = max over eigenvalues \|h(lambda_l)\| and \|\|h(L) - g(L)\|\|_2 = max over the spectrum \|h - g\|, so approximation of h on the spectrum (or on the interval [0, lambda_max] containing it) controls the operator error uniformly in x
Filter Composition: h1(L)*h2(L) = (h1 h2)(L), the filters commute, and the inverse of a filter is the reciprocal kernel 1/h(lambda_l) when no h(lambda_l) vanishes
Low-Pass And High-Pass Kernels: ideal low-pass 1[lambda <= omega], heat e**(-tau*lambda), Tikhonov 1/(1 + alpha*lambda), Butterworth-type 1/(1 + (lambda/omega)**(2*m)), Gaussian e**(-lambda**2/(2*sigma**2)); complements 1 - h give high-pass kernels
Heat Kernel Filter: e**(-t*L) solves the heat equation dH/dt = -L*H, satisfies the semigroup law e**(-s*L)*e**(-t*L) = e**(-(s + t)*L), has nonnegative entries (since -L has nonnegative off-diagonal entries) and unit column sums (it is a stochastic matrix; machine-checked on a random graph), and converges to the projection onto ker L as t -> infinity
Tikhonov Filter: the minimiser of \|\|x - y\|\|**2 + alpha*x^T L x is x = (I + alpha*L)**(-1)*y, the spectral filter 1/(1 + alpha*lambda); it preserves the sum (h(0) = 1) and equals the rational kernel (1/alpha)/(lambda - p) with pole p = -1/alpha
Generalised Tikhonov: argmin \|\|x - y\|\|**2 + alpha*x^T L**s x has kernel 1/(1 + alpha*lambda**s); s = 1 Laplacian smoothing, larger s stronger high-frequency suppression
Exact Rational Check: for P_5, y = (1, -2, 5, 0, 3) and alpha = 3/2 the exact Tikhonov solution is x = (1765/2449, 1309/2449, 161/79, 3837/2449, 5241/2449) with sum x = sum y = 7 (gradient verified to vanish in exact rational arithmetic)
Wave And Schrodinger Kernels: the wave kernel cos(t*sqrt(lambda)) (PyGSP Wave) and the Schrodinger kernel e**(-i*t*L) (unitary) are spectral filters of the same form
Ideal Band-Pass Filter: the indicator of [a, b] has Chebyshev coefficients (after mapping the spectrum to [-1, 1] by y = 2*lambda/lambda_max - 1) c_0 = (2/pi)*(arccos(y_a) - arccos(y_b)) and c_k = (2/(pi*k))*(sin(k*arccos(y_a)) - sin(k*arccos(y_b))) with the h = c_0/2 + sum_(k>=1) c_k T_k convention (verified by quadrature)
Filter Banks From The Literature (PyGSP Library Catalogue): Heat, Wave, Expwin, Rectangular, Regular, Held, Simoncelli, Papadakis, Abspline, HalfCosine, Itersine, MexicanHat, Meyer, SimpleTight, Gabor and Modulation filter banks; the families Regular, Held, Simoncelli, Papadakis, HalfCosine, Itersine, Meyer and SimpleTight are designed as tight frames, and fast filtering is provided by Chebyshev and Lanczos approximations with cost linear in the number of edges
Filtering Without Eigendecomposition: the exact method costs O(N**3) once plus O(N**2) per signal; the polynomial (Chebyshev) and Krylov (Lanczos) methods cost O(K*\|E\|) per signal and never form U

Chebyshev Approximation Of Graph Filters (Exact Coefficient And Error Laws):

Scaled Laplacian: for a spectrum in [0, lambda_max] set L~ = (2/lambda_max)*L - I with spectrum in [-1, 1]; any upper bound lambda_max >= lambda_(N-1) is admissible (estimated by a few power or Lanczos iterations with a safety factor) at the price of effective degree
Chebyshev Recursion: T_0(L~) x = x, T_1(L~) x = L~ x, T_k(L~) x = 2*L~*T_(k-1)(L~) x - T_(k-2)(L~) x, so T_k(L~) x costs one sparse product per degree; in the eigenbasis T_k(L~) has eigenvalues cos(k*arccos(2*lambda/lambda_max - 1)) (machine-checked up to k = 5)
Chebyshev Filter Formula: h(L) x ~ (c_0/2)*x + sum_(k=1..K) c_k*T_k(L~) x with c_k = (2/pi)*integral(0..pi) h(lambda_max*(cos(theta) + 1)/2)*cos(k*theta) d theta (the convention c_0/2 is used in ChebNet, SGWT and PyGSP); total cost K*(2\|E\| + N) multiply-adds with 3 vectors of memory
Discrete Coefficient Quadrature: c_k ~ (2/M)*sum_(j=0..M-1) h(lambda(cos(theta_j)))*cos(k*theta_j), theta_j = pi*(j + 1/2)/M (Gauss-Chebyshev nodes); it is exact for polynomials of degree below 2*M - k
Chebyshev Aliasing Law: with M Gauss-Chebyshev nodes the computed coefficient is c_k^(M) = c_k + sum_(m>=1) (-1)**m*(c_(2*m*M - k) + c_(2*m*M + k)) for 0 <= k < M (T_(2M-k) and T_(2M+k) equal -T_k at the nodes and T_M vanishes there; verified exactly), so M >= 2*K + 16 is ample for smooth h
Uniform Truncation Error: sup over [0, lambda_max] of \|h - p_K\| <= sum_(k > K) \|c_k\|, hence \|\|h(L) x - p_K(L) x\|\|_2 <= (sum_(k>K) \|c_k\|)*\|\|x\|\|_2 for every x (verified on a 12-vertex random graph for K = 2, 4, 6, 8, 10)
Bernstein Ellipse Bound: if h(lambda_max*(z + 1)/2) is analytic in the open ellipse E_rho with foci -1, 1 and semi-axis sum rho and bounded by M there then \|c_k\| <= 2*M*rho**(-k) and sup error of the degree-K truncation <= 2*M*rho**(-K)/(rho - 1) (geometric convergence; entire functions converge superexponentially)
Heat Kernel Chebyshev Coefficients: h(lambda) = e**(-t*lambda) on [0, lambda_max] has c_k = 2*(-1)**k*e**(-a)*I_k(a) with a = t*lambda_max/2 and I_k the modified Bessel function, since e**(-a*y) = I_0(a) + 2*sum_(k>=1) (-1)**k*I_k(a)*T_k(y) (verified to 1e-12 for a in {0.5, 1.5, 3} and k <= 19); the exact truncation tail is 2*e**(-a)*sum_(k>K) I_k(a)
Heat Kernel Degree Law: e**(-a)*I_k(a) ~ exp(-k**2/(2*a))/sqrt(2*pi*a) for k = O(sqrt(a)) (ratio to the exact value 0.9979 at a = 100, k = 20 and 0.9995 at a = 400, k = 40), so the degree needed for tolerance eps is K ~ sqrt(2*a*ln(1/eps)) = O(sqrt(t*lambda_max)) rather than O(t*lambda_max)
Polynomial Order Needed For Heat Kernel Accuracy 1e-10:
| a = t*lambda_max/2 | Smallest degree K with tail sum_(k>K) abs(c_k) below 1e-10 (computed) |
|---|---|
| **Machine-computed degrees** | |
| a = 0.5 | K = 8 |
| a = 1 | K = 10 |
| a = 2 | K = 12 |
| a = 5 | K = 17 |
| a = 10 | K = 23 |
| a = 20 | K = 31 |
| a = 50 | K = 47 |
| a = 100 | K = 66 |
Measured Chebyshev Error Versus Bound: for the heat kernel t = 0.7 on a random 12-vertex graph the relative error \|\|p_K(L) x - h(L) x\|\|/\|\|x\|\| was 0.0978, 0.00578, 4.13e-4, 8.81e-6, 1.90e-7 for K = 2, 4, 6, 8, 10 against tail bounds 0.141, 0.0120, 5.57e-4, 1.60e-5, 3.12e-7 (bound never violated)
Chebyshev Is Near-Minimax: the truncated Chebyshev series is within a factor of 4 + (4/pi**2)*ln(K) of the best uniform polynomial approximation of degree K (Lebesgue constant of Chebyshev truncation is (4/pi**2)*ln(K) + O(1)), so no polynomial of the same degree improves the worst-case spectral error by more than that factor
Discontinuous Kernels And Gibbs Phenomenon: for the ideal low-pass indicator the truncated Chebyshev series converges only pointwise away from the jump with O(1/K) decay and about 9 percent overshoot (Gibbs), which Jackson damping or a smooth transition band removes
Sparse Matrix-Vector Cost: one product with the sparse Laplacian costs 2*\|E\| + N multiply-adds on an undirected graph with \|E\| undirected edges; K-degree Chebyshev filtering of a signal costs K*(2\|E\| + N) plus the O(K*N) accumulation
Chebyshev Filter Bank: for J filters sharing one signal the vectors T_k(L~) x (k <= K) are computed once, giving all J outputs for K sparse products plus J*K*N accumulation operations; the adjoint (analysis-to-signal) needs a separate recursion per filter, J*K sparse products
Chebyshev Frame Operator: the polynomial-approximated wavelet frame has frame operator G_K(L) with G_K(lambda) = sum_j p_(K,j)(lambda)**2, so the approximate transform is still a frame if G_K stays positive; \|G_K - G\| <= sum_j (2*max\|g_j\|*max\|g_j - p_(K,j)\| + max\|g_j - p_(K,j)\|**2) on the spectrum
Spectral Radius Estimate: lambda_max(L) is bounded above by max over edges of (d_i + d_j), by 2*d_max, and by N; power iteration or a few Lanczos steps give a tight lower estimate to which a margin of a few percent is added to preserve the [-1, 1] mapping

Jackson-Chebyshev Damping:

Jackson Kernel Coefficients: g_k = ((N - k + 1)*cos(pi*k/(N + 1)) + sin(pi*k/(N + 1))*cot(pi/(N + 1)))/(N + 1), k = 0..N-1 for an N-term series; g_0 = 1, g_k strictly decreasing and positive (checked N = 32), used as h_N = sum_k g_k*c_k*T_k
Jackson Coefficient Values: N = 8 gives g_k = 1, 0.939693, 0.792040, 0.597709, 0.397109, 0.223460, 0.097709, 0.025995 for k = 0..7 and N = 16 gives 1, 0.982973, 0.936444, 0.865835, 0.777122, 0.676508, 0.570107, 0.463644, 0.362184, 0.269915, 0.189981, 0.124369, 0.073873, 0.038113, 0.015618, 0.003972
Jackson Positivity And Monotone Smoothing: the Jackson kernel is a positive kernel so the damped approximant of an indicator takes values in [0, 1] (N = 32 step test: range [0.000077, 0.999958] versus [-0.0892, 1.0898] for the undamped partial sum, i.e. Gibbs overshoot removed), at the price of a transition width of order pi/N in the angle variable
Jackson Resolution: the damped approximation replaces the jump by a smooth step of width about pi*sqrt(1 - y**2)/N in y (Gaussian-like broadening with sigma ~ pi*sqrt(1 - y**2)/N), so the cut-off frequency is smeared by about lambda_max*pi/(2*N) at the band centre
Lorentz And Lanczos Sigma Damping Alternatives: the Lorentz kernel g_k = sinh(lambda*(1 - k/N))/sinh(lambda) (lambda a tunable parameter, typically 3 to 5) and the Lanczos sigma factor sin(pi*k/N)/(pi*k/N) are other damping factors; Jackson is the standard choice because it is positive and has near-optimal resolution
Ideal Filter Via Jackson: PyGSP computes the Jackson-damped Chebyshev coefficients of a band-pass indicator between a and b for use with cheby_op; the filter cost is the same as undamped filtering

Lanczos Filtering:

Lanczos Process: for symmetric L and start vector v the recurrence beta_(j+1)*q_(j+1) = L*q_j - alpha_j*q_j - beta_j*q_(j-1) (q_1 = v/\|\|v\|\|) builds an orthonormal Krylov basis Q_k and tridiagonal T_k = Q_k^T L Q_k after k sparse products (3-term recurrence in exact arithmetic; loses orthogonality in floating point unless reorthogonalised)
Lanczos Function Approximation: h(L) v ~ \|\|v\|\|*Q_k*h(T_k)*e_1, where h(T_k) is evaluated by the dense eigendecomposition of the k x k tridiagonal matrix at O(k**3) cost (or O(k**2) with specialised solvers); total k sparse products plus O(N*k) vector work for the three-term recurrence, N*k memory for the stored basis and O(N*k**2) flops if full reorthogonalisation is used
Lanczos Exactness On Polynomials: Q_k*p(T_k)*e_1*\|\|v\|\| = p(L) v exactly for every polynomial p of degree at most k - 1, and the quadratic form v^T p(L) v = \|\|v\|\|**2 * e_1^T p(T_k) e_1 holds for degree at most 2*k - 1 (Gauss quadrature property; machine-verified with k = 4 for powers 0..7 and failure at power 4 for the vector form)
Lanczos Quasi-Optimality: \|\|h(L) v - \|\|v\|\|*Q_k h(T_k) e_1\|\| <= 2*\|\|v\|\|*min over polynomials p of degree k - 1 of max over the spectrum \|h - p\| (Saad; machine-checked against twice the Chebyshev tail for k = 3, 4, 5, 6 with measured errors 0.042, 0.0107, 0.00176, 1.2e-4)
Lanczos Versus Chebyshev: Lanczos adapts to the spectral measure of v (error governed by the polynomial approximation on the spectrum, not on [0, lambda_max]), needs no lambda_max, but requires stored basis and dense small eigenproblems and is not a fixed linear operator in v; Chebyshev is a fixed linear polynomial and can be applied to many signals or composed with adjoints
Lanczos Filter Bank: one Krylov basis serves all filters h_1, ..., h_J applied to the same v (only the small matrices h_j(T_k) differ), whereas the adjoint requires a new Krylov space per input vector

ARMA And Rational Graph Filters:

ARMA_1 Recursion: y_(t+1) = psi*L*y_t + phi*x converges to y = phi*(I - psi*L)**(-1)*x iff \|psi\|*lambda_max < 1 and the filter response is H(lambda) = phi/(1 - psi*lambda) = r/(lambda - p) with p = 1/psi and r = -phi/psi
ARMA_1 Convergence Rate: the error contracts per iteration by the factor max over spectrum \|psi*lambda\| = \|psi\|*lambda_max (observed 0.4984 versus predicted 0.5 for psi = 0.5/lambda_max; divergence confirmed for psi = 1.05/lambda_max)
ARMA_K Parallel Form: H(lambda) = sum_(k=1..K) r_k/(lambda - p_k) realised by K parallel first-order recursions; stable iff \|p_k\| > lambda_max for every pole (real poles outside [0, lambda_max], or complex poles with \|p_k\| > lambda_max), cost K sparse products per iteration, T iterations give error O(max_k (lambda_max/\|p_k\|)**T)
Rational Filter Design: ARMA filters realise rational kernels P(lambda)/Q(lambda) with fewer degrees of freedom than a polynomial of equal accuracy for sharp transitions; their poles must stay away from the spectrum (distance to the spectrum controls conditioning and iteration count)
Rational Filter Via Linear Solve: (L - p*I) y = r*x for real p < 0 is a symmetric positive definite system with condition number (lambda_max + \|p\|)/\|p\|, solved by conjugate gradients in O(sqrt(kappa)) iterations; Tikhonov denoising is the case p = -1/alpha
Conjugate Gradient Error Law: the A-norm error after t steps on a symmetric positive definite system obeys \|\|e_t\|\|_A <= 2*((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**t*\|\|e_0\|\|_A (verified on I + 5*L(P_30) with kappa = 20.95 and rate 0.6414 for 15 steps)
Distributed ARMA Filtering: each ARMA iteration needs only neighbour communication (one exchange per sparse product), enabling decentralised computation on networks; time-varying signals can be tracked by running one iteration per sampling instant
Polynomial Degree For A Sharp Transition: the Chebyshev degree needed for a smoothed step whose transition occupies a fraction delta of the spectral interval scales as O(1/delta) (Jackson-type approximation theorem), which is the dependence rational and shift-and-invert filters improve (see the fallback part)
Heat Kernel Polynomial Versus Rational Approximation: e**(-t*L) is entire so polynomials approximate it superexponentially once the degree exceeds about sqrt(t*lambda_max), while rational (Pade-type or Zolotarev-type) approximants lead to shift-and-invert filters (see the fallback part)

==================== SPECTRAL GRAPH WAVELETS, DIFFUSION WAVELETS, HAAR AND LIFTING MULTIRESOLUTION ====================

Spectral Graph Wavelet Transform (Hammond-Vandergheynst-Gribonval):

Wavelet Generating Kernel: g: [0, infinity) -> R with g(0) = 0, g continuous with g(x) -> 0 as x -> infinity and (continuous admissibility) C_g = integral(0..infinity) g(x)**2/x dx finite; scaled operator T_g^t = g(t*L) = U*g(t*Lambda)*U^T
Spectral Graph Wavelet: psi_(t,n) = T_g^t delta_n, i.e. psi_(t,n)(m) = sum_l g(t*lambda_l)*u_l(n)*u_l(m); the wavelet coefficient of f is W_f(t, n) = <psi_(t,n), f> = (g(t*L) f)(n) = sum_l g(t*lambda_l)*f_hat(l)*u_l(n)
Scaling Function And Coefficients: phi_n = h(L) delta_n with a low-pass kernel h and coefficients S_f(n) = <phi_n, f> = (h(L) f)(n), added to capture the low-frequency content that bandpass kernels with g(0) = 0 miss
Scale Selection: the J scales t_1 > ... > t_J are logarithmically spaced; Hammond et al. set the smallest scale so the bandpass g(t_J*lambda) covers lambda_max and the largest scale so g(t_1*lambda) covers lambda_min = lambda_max/K for a design parameter K (typically 20), with lambda_max estimated from the graph
Hammond Wavelet Kernel: g(x) = x1**(-alpha)*x**alpha for x < x1; s(x) for x1 <= x <= x2; x2**beta*x**(-beta) for x > x2, with s the cubic fixed by s(x1) = s(x2) = 1, s'(x1) = alpha/x1, s'(x2) = -beta/x2 (g behaves like x**alpha at 0, a zero of order alpha at lambda = 0)
Hammond Kernel Standard Parameters: alpha = beta = 2, x1 = 1, x2 = 2 gives s(x) = -5 + 11*x - 6*x**2 + x**3 with s(1) = s(2) = 1, s'(1) = 2, s'(2) = -1 (verified exactly), g continuous at x = 1 and 2 (checked), maximum g = 1.3849 at x about 1.423 and g(x) = 4/x**2 for x > 2
Hammond Scaling Function: h(x) = gamma*exp(-(x/(0.6*lambda_min))**4) with gamma chosen so that h(0) equals the maximum value of g (Hammond et al. choice)
Frame Operator Identity: with W = (h(L); g(t_1 L); ...; g(t_J L)) stacked, W^T W = G(L) with G(lambda) = h(lambda)**2 + sum_(j=1..J) g(t_j*lambda)**2 and \|\|W f\|\|_2**2 = f^T G(L) f (machine-checked on a random 9-vertex graph with four scales)
Frame Bounds: A <= G(lambda_l) <= B on the spectrum gives A*\|\|f\|\|**2 <= \|\|W f\|\|**2 <= B*\|\|f\|\|**2 with the optimal bounds A = min_l G(lambda_l), B = max_l G(lambda_l); the frame is tight (A = B) iff G is constant on the spectrum (checked random example A = 0.0470, B = 2.388)
Frame Reconstruction: f = G(L)**(-1)*(h(L) S + sum_j g(t_j L) W_j) (the canonical dual frame, minimal l2 norm among the redundant representations; verified exactly on a random graph with three kernels)
Frame Redundancy: (J + 1)*N coefficients for N samples, redundancy J + 1; typical choices are J = 4 to 8 scales, trading spectral coverage and localisation against redundancy
Frame Conditioning And Inversion By Conjugate Gradient: the dual frame is applied by solving G(L) f = W^T c with CG whose convergence factor is (sqrt(B/A) - 1)/(sqrt(B/A) + 1), so a near-tight frame inverts in a few iterations
Wavelet Localisation: for kernels with g(0) = 0 and g smooth, psi_(t,n)(m) is concentrated near n for small t and decays with graph distance d_G(n, m); exactly zero beyond hop distance K when g(t*lambda) is replaced by a degree-K polynomial
Wavelet Sums: the wavelet-domain energy satisfies sum_(j,n) \|W_f(t_j, n)\|**2 + \|\|S_f\|\|**2 = f^T G(L) f; a signal with f_hat concentrated where G is flat is reconstructed stably
Spectral Wavelets On Cycle And Path: on C_N the SGWT coefficients are circular-convolution filterings with DFT multiplier g(t*(2 - 2*cos(2*pi*k/N))) and on P_N the multiplier acts in the DCT-II domain, so the SGWT is an undecimated redundant frequency-domain wavelet transform of the classical signal
Fast Spectral Graph Wavelet Transform: all wavelet and scaling coefficients are obtained by Chebyshev polynomial approximation of each kernel, cost O(K*\|E\| + J*K*N) per signal for the forward transform and O(J*K*\|E\|) for the adjoint (see the filtering part)
Spectral Graph Wavelet Properties: linearity in f, the stable isometry-like bound A*\|\|f\|\|**2 <= \|\|W f\|\|**2 <= B*\|\|f\|\|**2 and covariance under graph automorphisms (relabelling the vertices permutes the coefficients)
Wavelet Zero Mean: on a connected graph with g(0) = 0 the wavelet coefficients of the constant signal vanish, W_1(t, n) = g(0) = 0 for every n, equivalently sum_m psi_(t,n)(m) = 0

Tight Frames And Meyer-Type Kernels:

Tight Frame Condition: if h(lambda)**2 + sum_j g_j(lambda)**2 = 1 on the spectrum then W^T W = I (a Parseval frame): reconstruction is f = W^T W f, i.e. analysis followed by the adjoint, with no inversion
Smooth Transition Function: nu(x) = 0 for x <= 0, nu(x) = x**4*(35 - 84*x + 70*x**2 - 20*x**3) for 0 < x < 1, nu(x) = 1 for x >= 1 satisfies nu(x) + nu(1 - x) = 1 (verified on a grid), nu(1/2) = 1/2 and nu'(x) = 140*x**3*(1 - x)**3, so it is C**3 at the endpoints (the Meyer auxiliary function)
Meyer Pair Identity: cos(pi*nu(x)/2)**2 + sin(pi*nu(x)/2)**2 = 1, so a low-pass cos(pi*nu/2) and band-pass sin(pi*nu/2) joined along abutting transition intervals give sum of squares 1 (verified to 1e-15), the construction behind the Meyer wavelet filter bank (Leonardi-Van De Ville) and PyGSP Meyer
Itersine Tight Frame: with w(x) = sin((pi/2)*cos(pi*x)**2) the shifted windows satisfy w(x)**2 + w(x - 1/2)**2 = 1 (verified), so half-overlapping itersine bumps in the spectral variable give a tight graph frame (PyGSP Itersine)
Half-Cosine Tight Frame: PyGSP lists HalfCosine as a tight-frame bank of shifted cosine-shaped windows (tightness follows from the sin**2 + cos**2 = 1 mechanism of the Meyer pair identity)
Two-Filter Tight Banks: Regular, Held, Simoncelli and Papadakis produce a low-pass and a high-pass kernel with h0(lambda)**2 + h1(lambda)**2 = constant (tight frame of two filters)
Tight Frame Redundancy: a Parseval spectral frame with J + 1 kernels has redundancy J + 1, and every kernel can be applied by Chebyshev polynomials; if the kernels are polynomials of degree K the combined frame is exact in K hops

Diffusion Wavelets And Dyadic Diffusion Frames:

Diffusion Operator: T = D**(-1)*W (random walk) or D**(-1/2)*W*D**(-1/2) (symmetric) or the lazy variant (I + P)/2, with eigenvalues in [-1, 1] ([0, 1] for the lazy form) and dyadic powers T**(2**j) acting as diffusion at time 2**j
Dyadic Diffusion Frame: Psi_0 = I - T, Psi_j = T**(2**(j-1)) - T**(2**j) for j = 1..J together with the scaling operator T**(2**J) satisfy sum_(j=0..J) Psi_j + T**(2**J) = I exactly (telescoping; verified on a random graph) and the operators are polynomial in T
Lazy Diffusion Limit: for a connected graph the lazy walk T**t x tends to the degree-weighted mean (sum_i x_i)*pi with pi_i = d_i/vol(G) (verified to 1e-6 after 60 steps), so the scaling operator T**(2**J) is a coarse-grained average at large J
Coifman-Maggioni Diffusion Wavelets: a multiresolution built by repeatedly compressing the powers T**(2**j) to the numerical range (epsilon-rank via rank-revealing QR), scaling spaces V_j = range of the compressed T**(2**j) (nested, dimension decreasing), wavelet spaces W_j = orthogonal complement of V_(j+1) in V_j, orthonormal bases of scaling functions and wavelets at each level
Diffusion Wavelet Properties: V_0 contains the full space to precision epsilon, V_j are spectrum-adapted (spanned by eigenvectors with \|lambda\|**(2**j) > epsilon), the construction is multiscale for any graph with a spectral gap structure, and the cost is governed by the compressions (near-linear in N on graphs with fast spectral decay, O(N**3) worst case)
Diffusion Wavelets Versus Spectral Wavelets: the Coifman-Maggioni transform is critically sampled (orthonormal, adaptive supports) while spectral graph wavelets and the dyadic diffusion frame are redundant frames with fixed kernels and no vertex subsampling
Diffusion Scattering Wavelets: Gama-Bruna-Ribeiro scattering uses the lazy walk T = (I + W*D**(-1))/2 and Psi_j = T**(2**(j-1)) - T**(2**j) with Psi_0 = I - T, exactly the dyadic diffusion frame above (see the scattering part)
Diffusion Map Embedding: the eigenvectors of P = D**(-1)*W with eigenvalues mu_l give the embedding x -> (mu_l**t*phi_l(x)) whose Euclidean distance equals the diffusion distance at time t (Coifman-Lafon); for the lazy operator the weights are ((1 + mu_l)/2)**t

Haar And Tree Wavelets On Graphs:

Haar Basis On A Binary Hierarchy: for a balanced dyadic partition of N = 2**n vertices (a binary tree with leaves = vertices), the constant vector together with one Haar function per internal node (equal and opposite constants on the two child blocks, zero sum, normalised) gives an orthonormal basis of N vectors (verified N = 8 with Gram matrix equal to the identity)
Haar Basis On Arbitrary Hierarchies: for any rooted tree with leaves the vertices, with m_v children at internal node v, there are m_v - 1 orthonormal Haar functions per node (m = 2: one function a*1_A - b*1_B with a*\|A\| = b*\|B\| so it has zero sum; m > 2: Helmert-type functions comparing the first j children with child j + 1), and in total N - 1 functions plus the constant (verified on an 11-vertex tree with nodes of 2, 3 and 4 children)
Graph Haar Wavelets (Szlam-Maggioni-Coifman-Bremer, Gavish-Nadler-Coifman): a hierarchical partition of the graph (obtained by clustering, spectral bisection or the diffusion wavelet tree) induces an orthonormal Haar-like basis; the transform costs O(N) per signal (bottom-up block sums, each node combining its children in O(1) per child)
Haar Wavelet Coefficients: for f the coefficient at an internal node with children A and B is (mean_A f - mean_B f)*sqrt(\|A\|*\|B\|/(\|A\| + \|B\|)) (up to sign) and the scaling coefficient is sqrt(N)*mean(f), giving Parseval \|\|f\|\|**2 = sum of squared coefficients
Haar Approximation Property: Haar coefficients of a Lipschitz signal decay with the cluster diameter, giving nonlinear-approximation rates governed by the partition tree balance; piecewise-constant signals on clusters are sparse in the basis
Spectral Haar-Like Comparison: unlike spectral graph wavelets the Haar basis is not diagonal in the Laplacian eigenbasis; it is localised in the vertex domain without any eigendecomposition once the tree is built

Bipartite Two-Channel Filter Banks On Graphs (Narang-Ortega):

Bipartite Graph Splitting: a bipartite graph has vertex sets V1 and V2 with all edges between them; the sign matrix J = diag(+1 on V1, -1 on V2) satisfies J*L_sym*J = 2*I - L_sym so J*g(L_sym)*J = g(2*I - L_sym) (verified), and the spectrum of L_sym is symmetric about 1
Downsampling Operators: the two channels keep V1 respectively V2, with projections P_1 = (I + J)/2 and P_2 = (I - J)/2 so that downsampling and upsampling are P_1, P_2 and critical sampling holds: \|V1\| + \|V2\| = N
Orthogonal Bipartite Wavelet Filter Bank: choose h0(lambda) with h0(lambda)**2 + h0(2 - lambda)**2 = 2 and h1(lambda) = h0(2 - lambda), synthesis g0 = h0, g1 = h1; then H0*P_1*H0 + H1*P_2*H1 = I (perfect reconstruction, aliasing cancels automatically); verified with h0(lambda) = sqrt(2)*cos(pi*lambda/4) on a random connected bipartite graph, reconstruction error below 1e-9
Biorthogonal Bipartite Filter Bank: perfect reconstruction holds iff g0(lambda)*h0(lambda) + g0(2 - lambda)*h0(2 - lambda) = 2 with h1(lambda) = g0(2 - lambda) and g1(lambda) = h0(2 - lambda); verified with h0 positive and g0 = 2*h0/(h0**2 + h0(2 - lambda)**2)
Reconstruction Operator Of A General Bipartite Bank: x_rec = G0*P_1*H0*x + G1*P_2*H1*x = (1/2)*(G0*H0 + G1*H1)*x + (1/2)*(G0*J*H0 - G1*J*H1)*x, which equals x for every x exactly under the stated conditions and otherwise fails (measured error 1.93 for a deliberately wrong design)
Bipartite Decomposition Of General Graphs: the edges of any graph with chromatic number chi can be partitioned into ceil(log2(chi)) bipartite subgraphs (Harary-Hsu-Miller; K_5 has chi = 5 and splits into 3 bipartite subgraphs through the binary digits of the colour labels), so a multi-dimensional separable filter bank cascades one bipartite bank per subgraph
Coarsened Graph Between Levels: the graph on the downsampled set is built by Kron reduction (Schur complement) of the Laplacian or by connecting vertices through low-order two-hop paths; the choice controls how well the next level preserves the low-frequency spectrum
Narang-Ortega Filter Constraints: exact perfect reconstruction, critical sampling and orthogonality are achievable for bipartite graphs, but compact vertex support (polynomial filters) and orthogonality together generally force a trade-off; polynomial approximations of the spectral kernels are used in practice
Kron Reduction: for a vertex subset S the Schur complement L_S = L_SS - L_SR*L_RR**(-1)*L_RS (R = complement) is again a graph Laplacian (rows sum to zero, off-diagonal entries nonpositive, symmetric; verified exactly) whose effective resistances between vertices of S equal those of the original graph (verified exactly on Petersen)
Kron Reduction Examples: eliminating the interior of P_5 leaves the two end vertices joined with weight 1/4 (resistance 4), eliminating three alternate vertices of C_6 leaves antipodal vertices joined with weight 2/3 (resistance 3/2), and reducing the Petersen graph to the vertices {0, 3, 5, 7} (in the Kneser labelling) gives edge weights 20/77, 50/77, 90/77, 90/77, 85/77, 20/77 (computed exactly)
Kron Reduction Eigenvalue Ordering: for \|S\| vertices kept the ordered eigenvalues satisfy lambda_k(L) <= lambda_k(L_S) <= lambda_k(L_SS) for k = 0..\|S\|-1 (the first from the Schur complement being the inverse of a principal block of the pseudo-inverse, the second since L_S <= L_SS in the Loewner order; machine-checked on 30 random reductions)

Lifting Scheme On Graphs:

Split Predict Update: partition the vertices into even (kept) and odd sets, predict the odd values from even neighbours d = x_odd - P*x_even, update c = x_even + U*d; the inverse x_even = c - U*d, x_odd = d + P*x_even is exact for arbitrary P and U (verified), so perfect reconstruction needs no filter design
Lifting Vanishing Moment: if every row of the prediction matrix P sums to 1 then constant signals give d = 0 (verified), so the detail channel annihilates constants (one vanishing moment); higher moments need P exact on local polynomials (graph analogues use weighted local averaging or local regression)
Critical Sampling Of Lifting: the transform has exactly N coefficients (\|even\| + \|odd\|) and is invertible with cost O(\|E\|) per level for local predictors; invertibility does not require orthogonality
Haar Lifting On A Vertex Matching: pairing every odd vertex with one even neighbour (a matching of the graph, P = selection matrix, U = I/2) gives d = x_odd - x_even and c = x_even + d/2 = (x_even + x_odd)/2, the graph analogue of the S-transform with exact inverse x_even = c - d/2, x_odd = x_even + d
Graph Laplacian Pyramid: the Burt-Adelson style multiscale pyramid with Kron-reduced coarse graphs and Chebyshev-approximated low-pass filters; if each level keeps half the vertices the number of coefficients tends to 2*N (versus 4*N/3 in 2D image pyramids)
Wavelet Transforms On Graph Hierarchies: any of Haar trees, lifting and Kron reduced bipartite banks yield a multiscale decomposition with N - 1 detail coefficients and 1 scaling coefficient at the coarsest level; they differ in orthogonality (Haar, orthogonal bipartite), vanishing moments (lifting, spectral kernels) and vertex-domain locality

Spherical Needlets And Spectral Wavelets On Spheres:

Needlet Window Partition: with b**2(t) = phi(t/B) - phi(t) for a smooth cutoff phi equal to 1 on [0, 1/B] and 0 on [1, infinity), sum over j >= 0 of b(l/B**j)**2 = 1 - phi(l) = 1 for every integer degree l >= 1 (telescoping; verified for l = 1..63 with B = 2, a C-infinity cutoff, j up to 8), the Littlewood-Paley partition behind needlets
Needlet Definition: psi_(j,k)(x) = sqrt(lambda_(j,k))*sum_l b(l/B**j)*sum_(m=-l..l) Y_(lm)(x)*conj(Y_(lm)(xi_(j,k))) = sqrt(lambda_(j,k))*sum_l b(l/B**j)*((2*l + 1)/(4*pi))*P_l(x . xi_(j,k)) by the addition theorem, with cubature nodes xi_(j,k) and weights lambda_(j,k) exact for spherical polynomials of degree up to 2*floor(B**(j+1)) (Narcowich-Petrushev-Ward)
Needlet Tight Frame: sum over j, k of \|<f, psi_(j,k)>\|**2 = \|\|f\|\|_(L2(S**2))**2 for every f in L2 of the sphere (tight frame with bound 1, from the partition of unity and exact cubature), with kernels compactly supported in the spectral variable and exponentially localised in space
Needlet Coefficients: beta_(j,k) = <f, psi_(j,k)> = sqrt(lambda_(j,k))*(sum_l b(l/B**j)*f_l evaluated at xi_(j,k)) i.e. the band-pass projected f sampled at cubature nodes; the reconstruction is f = sum_(j,k) beta_(j,k)*psi_(j,k)
Spectral Wavelets On Graph Of The Sphere: a pixelisation graph (HEALPix) with Laplacian eigenvectors approximating spherical harmonics makes the spectral graph wavelet transform an approximate needlet-like frame; DeepSphere applies ChebNet filters on such graphs
Mexican Needlets: the kernel b(t) = t**(2*p)*exp(-t**2) replaces the compactly supported window and gives a frame with frame bounds depending on the scale ratio B (Geller-Marinucci); polynomial localisation in the spectral variable becomes exponential decay of the spatial kernel

==================== WINDOWED GRAPH FOURIER TRANSFORM, UNCERTAINTY PRINCIPLES, JOINT TIME-VERTEX TRANSFORMS AND GRAPH SCATTERING ====================

Windowed Graph Fourier Transform And Vertex-Frequency Analysis (Shuman-Ricaud-Vandergheynst):

Windowed Graph Fourier Atoms: for a window kernel g with spectral values g_hat(lambda_l) the atom at vertex i and graph frequency k is g_(i,k) = M_k T_i g, g_(i,k)(n) = N*u_k(n)*sum_l g_hat(lambda_l)*u_l(i)*u_l(n); the WGFT coefficient is S_f(i, k) = <f, g_(i,k)>, N**2 coefficients for N samples
WGFT Energy Identity: sum_(i,k) \|S_f(i, k)\|**2 = N**2*sum_n f(n)**2*sum_l g_hat(lambda_l)**2*u_l(n)**2 for every f (machine-verified on a random 8-vertex graph); hence the frame operator of the atoms is diagonal in the vertex domain, F = N**2*diag(w) with w(n) = sum_l g_hat(lambda_l)**2*u_l(n)**2
WGFT Frame Bounds: the atoms form a frame iff min_n w(n) > 0 with bounds A = N**2*min_n w(n) and B = N**2*max_n w(n); the canonical reconstruction is f(n) = (1/(N**2*w(n)))*sum_(i,k) S_f(i, k)*g_(i,k)(n)
WGFT On Vertex-Transitive Graphs: when w(n) is constant (cycles, hypercubes, Paley graphs, any vertex-transitive graph with a basis adapted to the symmetry) w(n) = \|\|g_hat\|\|**2/N and the WGFT is a tight frame with bound N*\|\|g_hat\|\|**2 = N*\|\|g\|\|**2 (machine-verified on C_8 with a heat kernel window)
WGFT Spectrogram: the spectrogram \|S_f(i, k)\|**2 gives local graph-frequency content near vertex i; on C_N with the DFT basis the WGFT reduces to the short-time Fourier transform with periodic windows
Localisation Of The Translated Window: T_i g is concentrated near i when g_hat decays smoothly (a polynomial kernel of degree K gives support within hop distance K), but T_i is not an isometry and \|\|T_i g\|\| depends on i through sum_l g_hat(lambda_l)**2*u_l(i)**2
Localisation Of The Modulated Kernel: modulation M_k shifts the spectral energy exactly on the cycle (complex DFT basis) but only approximately on general graphs, where the energy of M_k g spreads over eigenvalues near lambda_k (Shuman et al. give coherence-dependent bounds)
Vertex-Frequency Frame Variants: a spectrum-adapted version uses translated spectral kernels g_hat(lambda - lambda_k) (graph Gabor filter bank, PyGSP Gabor and Modulation); the window is applied to the spectrum and localised at vertex via the delta, giving N*K atoms for K filters
Redundancy Of The WGFT: N**2 coefficients for N samples, a redundancy factor N that is reduced in practice by subsampling the frequency index (K << N bands) or by wavelet-type dyadic frequency tilings
Parametric Polynomial Dictionaries: atoms of the form g_s(L) delta_i with g_s(lambda) = sum_(k<=K) alpha_(s,k)*lambda**k (Thanou-Shuman-Frossard) are K-hop localised, can be learned from data, and apply at O(K*\|E\|) per atom set
WGFT Of A Dirac Impulse: S_(delta_j)(i, k) = g_(i,k)(j) = N*u_k(j)*sum_l g_hat(lambda_l)*u_l(i)*u_l(j) = N*u_k(j)*(g * delta_i)(j), so the coefficient magnitude is the localised window at j times the eigenvector entry u_k(j)

Uncertainty Principles On Graphs:

Donoho-Stark Support Bound: for an orthonormal graph Fourier basis with coherence mu = max_(i,l) \|u_l(i)\|, every nonzero f satisfies \|supp f\|*\|supp f_hat\| >= 1/mu**2; the Dirac comb on the cycle C_(m**2) (m points, DFT again a comb of m points) and the indicator of a subcube of dimension r in Q_d (support 2**r, Walsh support 2**(d-r)) attain it (verified: 4 * 4 = 16 = N with mu**2 = 1/N)
Coherence Of Standard Graphs: C_N and Q_d have mu = 1/sqrt(N) (flat, Fourier-like bases, maximal uncertainty N), while graphs with localised Laplacian eigenvectors have mu close to 1 and permit simultaneous vertex and spectral localisation (the star S_n has hub entry sqrt(n/(n + 1)) in the eigenvector of lambda = n + 1, so mu tends to 1)
Prime Cycle Strengthening: for the cycle C_p with p prime the Chebotarev theorem (every square minor of the DFT matrix is nonsingular) gives \|supp f\| + \|supp f_hat\| >= p + 1, strictly stronger than the product bound near equality (Tao; see the DFT catalogue)
Vertex And Band Limiting Operators: for a vertex set S and spectral index set F define the projections D_S = diag(1_S) and B_F = U_F*U_F^T; a nonzero signal supported on S and bandlimited to F exists iff \|\|D_S B_F\|\|_2 = 1 (iff lambda_max(B_F D_S B_F) = 1)
Concentration Of Bandlimited Signals: for f in span(U_F) the fraction of energy outside the vertex set S equals \|\|D_(S^c) f\|\|**2/\|\|f\|\|**2 and max over f of this ratio is \|\|D_(S^c) B_F\|\|**2 = lambda_max(U_F^T D_(S^c) U_F) = 1 - sigma_min(U_(S,F))**2 (machine-verified on 10 random sampling sets), so energy concentrates on S with loss at most 1 - sigma_min**2
Tsitsvero-Barbarossa-Di Lorenzo Uncertainty Principle: with alpha = \|\|D_S x\|\| and beta = \|\|B_F x\|\| for a unit vector x (cosines of its angles to the two subspaces) and sigma = \|\|D_S B_F\|\|_2 the largest singular value, arccos(alpha) + arccos(beta) >= arccos(sigma) (the triangle inequality for angles between a vector and two subspaces; machine-checked on 6000 random vectors and the extremal eigenvector), and maximally concentrated signals are the eigenvectors of B_F D_S B_F (the graph analogue of prolate spheroidal wave functions)
Prolate Analogue: the eigenvectors of B_F D_S B_F with eigenvalues near 1 are bandlimited signals concentrated on S, and those near 0 are bandlimited signals essentially vanishing on S, just as the discrete prolate spheroidal sequences on the cycle
Agaskar-Lu Spreads: for a unit-norm signal the spectral spread is Delta_s**2(f) = f^T L_norm f (a normalised Laplacian quadratic form) and the graph spread about a centre vertex v0 is the second moment of the graph distance d(v0, .) weighted by f**2 (centre then optimised); both are nonnegative and not simultaneously arbitrarily small
Agaskar-Lu Uncertainty Curve: the set of achievable (graph spread, spectral spread) pairs has lower boundary gamma(s) = min Delta_g**2 subject to Delta_s**2 = s, which is a convex function of s attained by eigenvectors of the smallest eigenvalues of an affine family of matrices (spread operator plus a multiple of the Laplacian); convexity lets the curve be computed to accuracy eps with O(eps**(-1/2)) sparse eigenvalue evaluations
Graph Heisenberg Extremes: the signal with spectral spread 0 is the constant vector (D**(1/2)*1 for the normalised Laplacian) while a Dirac delta has graph spread 0 and spectral spread delta^T L_norm delta = 1 (d_i for the unnormalised L), so the extreme ends of the uncertainty curve are the DC vector and the Dirac impulses
Uncertainty And Sampling Link: a K-bandlimited signal is determined by samples on S iff no K-bandlimited signal vanishes on S^c complement, i.e. iff \|\|D_(S^c) B_K\|\|_2 < 1; thus the uncertainty-principle operators are exactly the sampling-uniqueness criterion
Elad-Bruckstein Union Of Bases: for two orthonormal bases with mutual coherence mu the sparsity of a signal in both obeys \|\|a\|\|_0 + \|\|b\|\|_0 >= 2/mu; in particular a graph basis U and the vertex (identity) basis have coherence max \|u_l(i)\|

Joint Time-Vertex Transforms:

Joint Fourier Transform: for X in R**(N x T) (N vertices, T time samples) X_hat = U^T*X*F_T^* with F_T the unitary DFT matrix; X_hat(l, k) is the amplitude at graph frequency lambda_l and temporal frequency omega_k = 2*pi*k/T; the inverse is X = U*X_hat*F_T
Joint Filters: a joint filter has response h(lambda, omega) and acts as X_out = U*(h o X_hat)*F_T (pointwise product in the joint domain); separable filters h(lambda, omega) = h_g(lambda)*h_t(omega) are products of graph and temporal filters
Cartesian Product Graph: G box C_T has Laplacian L (x) I_T + I_N (x) L_(C_T) with eigenvalues lambda_l + (2 - 2*cos(2*pi*k/T)) and eigenvectors u_l (x) F_T columns (verified on C_5 box C_4 with residual below 1e-9)
Product Graph Dirichlet Form: the quadratic form of the Cartesian product Laplacian on the stacked vector equals sum_t x_t^T L x_t + sum_(i,t) (x_i(t) - x_i(t+1))**2, the spatial plus temporal smoothness (verified exactly on a random example)
Product Graph Choices: the Cartesian product gives eigenvalue sums, the Kronecker (tensor) product eigenvalue products, the strong product (lambda + 1)*(mu + 1) - 1; a time-vertex framework uses the Cartesian choice because the temporal axis is a path or cycle of equal weights
Joint Spectrum Of Graph PDEs: the heat equation x(t) = e**(-t*L)*x(0) damps each graph frequency lambda_l like exp(-t*lambda_l), and the wave equation x'' = -L*x oscillates at temporal frequency omega = +-sqrt(lambda_l), so its joint spectrum lies on the parabola lambda = omega**2 (the motivation for time-vertex analysis of PDE states)
Joint Filter Design Accuracy: realising a joint filter by a polynomial in the product-graph Laplacian covers a restricted family of responses, while the JFT-based construction (graph polynomial approximation per temporal frequency, DFT on time) realises arbitrary joint responses; Grassi et al. report accuracy gains of up to two orders of magnitude
Joint Spectral Wavelets: products g_j(lambda)*h_m(omega) of graph kernels and temporal kernels form a joint frame, and if sum_j g_j**2 = 1 and sum_m h_m**2 = 1 then sum_(j,m) (g_j*h_m)**2 = 1, so the product of two tight frames is a tight time-vertex frame
Cost Of The Joint Transform: with a precomputed graph eigenbasis, one JFT costs 2*N**2*T flops for the GFT plus O(N*T*log T) for the FFTs; with Chebyshev filtering the cost per joint filter is K*(2\|E\|*T + N*T) plus O(N*T*log T)
Time-Varying Graph Signals On A Path Time Axis: with a path instead of a cycle in time the temporal basis is DCT-II (reflecting boundaries) and the joint spectrum is lambda_l + 2 - 2*cos(pi*k/T)

Graph Scattering Transforms:

Diffusion Scattering Construction: with the lazy walk T = (I + W*D**(-1))/2 and wavelets Psi_0 = I - T, Psi_j = T**(2**(j-1)) - T**(2**j) (j = 1..J), the scattering layer applies U[j]x = \|Psi_j x\| and the invariant features are the low-pass averages Phi*\|Psi_(j_m) \|...\|Psi_(j_1) x\|...\|\| with Phi = T**(2**J) (Gama-Bruna-Ribeiro)
Diffusion Frame Sum Of Squares: for the lazy-walk eigenvalue tau in [0, 1] the J + 2 filter responses (tau**(2**J), 1 - tau, tau**(2**(j-1)) - tau**(2**j)) have sum of squares in [0.1716, 1] over tau in [0, 1] for J = 6 (grid computation; upper bound 1 attained at tau = 0, 1; lower bounds 0.3471, 0.2535, 0.2051, 0.1834 for J = 1, 2, 3, 4), so the layer is a non-expansive frame with positive lower bound
Scattering Path Count: with J wavelets per layer there are J**m paths of length m (no ordering constraint like the Euclidean j1 < j2 holds for diffusion wavelets), so depth M gives sum_(m=0..M) J**m features per low-pass channel
Scattering Stability: the diffusion scattering representation is Lipschitz-stable to perturbations of the graph measured in a diffusion (weighted-Laplacian) metric, and invariant to vertex relabelling (permutation invariance), while the nonlinearity \|.\| is nonexpansive (Gama et al.)
Spectral Wavelet Scattering: Zou-Lerman generalise the scattering transform to graphs with spectral graph wavelets and show that features of the resulting network are approximately invariant to vertex permutations and stable to graph manipulations under certain conditions
Scattering Versus GCN: scattering uses frame filters at multiple scales with a fixed nonlinearity and no learning, capturing high-frequency information that a pure low-pass GCN (a single polynomial of the renormalised adjacency) discards
Moment Features: invariant scattering coefficients are global sums (1/N)*1^T U[p] x or higher moments \|.\|**q, giving a representation of fixed size independent of N
Energy Of One Scattering Layer: for a Parseval wavelet frame (Phi, Psi_1, ..., Psi_J) and real x, \|\|Phi x\|\|**2 + sum_j \|\|\|Psi_j x\|\|\|**2 = \|\|x\|\|**2 because the absolute value does not change the l2 norm; the energy of a signal is shared between the low-pass output and the next-layer inputs

==================== GRAPH SAMPLING, SIGNAL RECOVERY AND DENOISING ====================

Bandlimited Sampling Theory:

Bandlimited Graph Signals: PW_omega(G) = span{u_l : lambda_l <= omega}; a K-bandlimited signal has f = U_K*c with U_K the first K eigenvectors (N x K), dimension K, and for the adjacency GFT the K retained frequencies are those of lowest total variation (Chen-Varma-Sandryhaila-Kovacevic)
Sampling And Interpolation Operators: for a sample set S with \|S\| = M let U_(S,K) be the M x K submatrix of U_K with rows in S; samples are f_S = U_(S,K)*c and the reconstruction is f = U_K*(U_(S,K)^T U_(S,K))**(-1)*U_(S,K)^T f_S
Uniqueness Condition: a K-bandlimited signal is uniquely determined by its samples on S iff rank U_(S,K) = K, equivalently no nonzero K-bandlimited signal vanishes on S; necessarily \|S\| >= K
Equivalent Operator Criterion: uniqueness holds iff \|\|D_(S^c) B_K\|\|_2 < 1 where D_(S^c) is the projection onto the unsampled vertices and B_K = U_K U_K^T, because \|\|D_(S^c) B_K\|\|**2 = 1 - sigma_min(U_(S,K))**2 (machine-verified)
Exact Recovery Cost: with M = K and invertible U_(S,K) recovery is f = U_K*U_(S,K)**(-1)*f_S (O(K**3 + N*K) given the eigenbasis); with M > K least squares applies
Path Sampling Theorem: on P_8 every 3-subset of vertices uniquely determines a 3-bandlimited signal (verified for all 56 subsets); in general on P_N every K distinct vertices determine K-bandlimited signals because the first K DCT-II vectors are cos(k*theta_j), k < K, a Chebyshev system in x = cos(theta_j) with distinct nodes (Vandermonde argument)
Cycle Sampling Theorem: on C_N a (2m + 1)-dimensional real band (DC plus cos and sin up to frequency m) is determined by any 2m + 1 distinct vertices (trigonometric Vandermonde nonsingularity; verified for C_9, m = 2, all 126 subsets)
Two-Dimensional Bandlimited Criterion: with K = 2 and u_0 constant, two vertices i and j form a uniqueness set iff u_1(i) != u_1(j) (the 2 x 2 minor of U_(S,2) equals (u_1(j) - u_1(i))/sqrt(N) up to sign), so vertices with equal Fiedler-vector entries can never be sampled together; on a cycle two antipodal samples cannot determine the band spanned by cos and sin at frequency k because sin(2*pi*k*j/N) vanishes at both j = 0 and j = N/2
Noise Amplification: if y = f_S + n with n ~ N(0, sigma**2 I) the least-squares reconstruction has total mean-squared error sigma**2*tr((U_(S,K)^T U_(S,K))**(-1)) = sigma**2*sum_(i=1..K) 1/sigma_i**2(U_(S,K)) (exact since U_K has orthonormal columns); the worst-case error amplification is 1/sigma_min(U_(S,K))
Optimal Design Criteria: A-optimal minimises tr((U_S^T U_S)**(-1)), E-optimal maximises sigma_min(U_(S,K)) (minimises worst-case noise gain and equals the best localisation 1 - sigma_min**2), D-optimal maximises det(U_S^T U_S), the volume criterion
Greedy Sampling: choose S sequentially adding the vertex that most increases sigma_min (E-optimal) or log det(U_S^T U_S + eps*I) (D-optimal; F(S) = log det(U_S^T U_S + eps*I) is monotone and submodular, so greedy attains a (1 - 1/e) factor of the optimum of F(S) - F(empty set) in the standard sensor-selection analysis); the cost per step is O(N*K**2) with the basis given
Leverage Scores And Local Coherence: nu_i = \|\|U_K^T delta_i\|\|**2 = sum_(k<K) u_k(i)**2 with sum_i nu_i = K (verified: total 3.000000 for K = 3); vertices with large nu_i must be sampled with higher probability
Random Sampling Of Bandlimited Signals: sampling m vertices i.i.d. with probabilities p_i = nu_i/K (the optimal distribution) and weighting by 1/sqrt(p_i) gives a stable embedding of K-bandlimited signals with high probability once m is of order K*log(K) (matrix Chernoff bound; Puy-Tremblay-Gribonval-Vandergheynst), while uniform sampling needs m of order N*mu_K**2*log(K) with mu_K**2 = max_i nu_i
Sparse Spectral Support: if f_hat has at most s nonzeros in an unknown set, uniform random vertex sampling with m >= C*N*mu**2*s*log(N) samples (mu = max \|u_l(i)\|, flat when mu**2 = 1/N) allows l1 recovery (Candes-Romberg incoherent sampling) and the Donoho-Stark bound limits how few samples can suffice
Aggregation Sampling (Marques-Segarra-Leus-Ribeiro): sample a single vertex v of the shifted signals, y_k = (A**k x)(v), k = 0..M-1; x is recoverable from M = N such values iff the Krylov matrix [e_v^T; e_v^T A; ...; e_v^T A**(N-1)] has rank N, i.e. iff A has N distinct eigenvalues and u_l(v) != 0 for every l
Aggregation Sampling Examples: the Krylov rank from a single vertex is 6 of 6 for an end vertex or the vertex 2 of P_6, 3 of 10 for any Petersen vertex (3 distinct adjacency eigenvalues), 4 of 6 for C_6, 2 of 4 for K_4, 2 of 6 for the hub of the star S_5 (hub has zero component on the eigenvalue-0 eigenspace) and 3 of 6 for a leaf of S_5 (all computed)
Spectral Proxies (Anis-Gadde-Ortega): for the unsampled set S^c define Omega_k(S) = (min over nonzero x supported on S^c of \|\|L**k x\|\|/\|\|x\|\|)**(1/k) = (lambda_min of the S^c x S^c block of L**(2k))**(1/(2k)); every omega-bandlimited signal supported on S^c satisfies omega >= Omega_k, so S is a uniqueness set for PW_omega whenever omega < Omega_k(S) (checked on 25 random graphs against the exact cut-off frequency)
Spectral Proxy Monotonicity: Omega_k(S) is nondecreasing in k and bounded by the true cut-off frequency Omega(S) of the sampling set (the smallest omega admitting a nonzero omega-bandlimited signal vanishing on S); verified on 20 random graphs for k = 1..5; no eigendecomposition is needed, only sparse matrix powers and smallest-eigenvalue estimates
Gershgorin Bound For The Proxy: lambda_min(M) >= min_i (M_ii - sum_(j != i) \|M_ij\|) for the symmetric block M = (L**(2k))_(S^c S^c) (Gershgorin discs; verified on every random instance), giving a purely local, eigenvector-free certificate Omega_k(S) >= (min_i (M_ii - sum_(j != i)\|M_ij\|))**(1/(2k)) when the bound is positive
Greedy Spectral-Proxy Selection: iteratively add to S the vertex whose removal from S^c increases the smallest-eigenvalue estimate of the block most (the Anis et al. rule), with the smallest eigenvalue obtained by a few Lanczos or conjugate-gradient iterations; cost per candidate O(k*\|E\|*iterations)
Random-Walk Sampling: the vertices visited by a random walk are samples whose visit frequencies converge to the stationary law pi_i = d_i/vol(G) for a connected non-bipartite graph (use the lazy walk for bipartite graphs); inverse-probability weights 1/pi_i debias estimates of vertex averages, and coverage of all vertices needs the cover time (expected at most 2*\|E\|*(N - 1) steps, Aleliunas et al.)
Erdos-Renyi And Frame Cases: for graphs whose Fourier basis forms a frame with maximal robustness to erasures any K vertices suffice, and for Erdos-Renyi graphs random vertex sets of size about K give recovery with high probability (Chen et al.); bounds depend on the spectral coherence
Sampling-Recovery Trade-Off: increasing the bandwidth K lowers the approximation error of a non-bandlimited signal (energy beyond K) but raises the noise gain 1/sigma_min and the required \|S\| >= K
Noisy Non-Bandlimited Signals: for f = f_K + f_perp the least-squares estimate from S has bias U_K*(U_S^T U_S)**(-1)*U_S^T*f_perp,S whose norm is at most \|\|f_perp\|\|/sigma_min(U_(S,K)) (aliasing in the sampling sense)
Sampling Operators For Full-Band Signals (Filter Banks): a two-channel sampling filter bank splits a graph signal into lowpass and highpass parts and samples each on a different vertex subset (see the bipartite filter banks)

Regularised Recovery, Interpolation And Denoising:

Harmonic Interpolation: given values y on S, the minimiser of x^T L x subject to x_S = y is x_(S^c) = -(L_(S^c S^c))**(-1)*L_(S^c S)*y; it satisfies the mean-value property x_i = (1/d_i)*sum_j W_ij*x_j for i in S^c, the maximum principle (values stay within [min y, max y]) and equals the expected boundary value of a random walk stopped at S (Zhu-Ghahramani-Lafferty label propagation)
Harmonic Interpolation Examples: on P_5 with x_0 = 2 and x_4 = 10 the exact harmonic extension is (4, 6, 8) (linear interpolation, exact rational computation), and on the Petersen graph with values 1 at vertex 0 and 0 at a vertex at distance 2 the interpolated values lie in [3/8, 5/8] and satisfy the mean-value property exactly
Laplacian Regularised Recovery: argmin \|\|x_S - y\|\|**2 + alpha*x^T L**s x has the normal equations (D_S + alpha*L**s)*x = D_S*y (D_S the diagonal sampling projection, y zero-padded off S), reducing to the spectral filter 1/(1 + alpha*lambda**s) when every vertex is sampled
Tikhonov Denoising Risk: for y = x + n with n ~ N(0, sigma**2 I) and a spectral filter h, the risk is E\|\|h(L) y - x\|\|**2 = sum_l [(1 - h_l)**2*x_hat(l)**2 + sigma**2*h_l**2]; it is minimised by the oracle h_l = x_hat(l)**2/(x_hat(l)**2 + sigma**2)
Graph Wiener Filter: for a graph-stationary signal with covariance Sigma_x = U*diag(p(lambda_l))*U^T (covariance a polynomial or function of L) and white noise sigma**2, the MMSE estimate has spectral response p(lambda)/(p(lambda) + sigma**2) and total MMSE sum_l p_l*sigma**2/(p_l + sigma**2) (verified on a random 6-vertex graph)
Tikhonov As MAP Estimate: Tikhonov denoising is the maximum a posteriori estimate for y = x + n under a Gaussian Markov random field prior x ~ N(0, Q**(-1)) with precision Q = alpha*L/sigma**2 (singular along the constant, an improper prior), giving (I + alpha*L)**(-1) y
Total Variation Denoising On Graphs: x = argmin (1/2)*\|\|x - y\|\|**2 + alpha*sum_((i,j) in E) w_ij*\|x_i - x_j\| is piecewise constant over clusters of vertices, preserves the mean (1^T x = 1^T y since the incidence matrix annihilates 1), and tends to the constant mean(y)*1 for large alpha on a connected graph (verified on P_7)
TV Dual Problem: x = y - alpha*B^T z with z in R**\|E\| maximising -(1/2)*\|\|y - alpha*B^T z\|\|**2 over the box \|z_e\| <= w_e, solved (unit weights) by projected gradient with step 1/(alpha**2*lambda_max(B B^T)) = 1/(alpha**2*lambda_max(L)) (convergent, cost O(\|E\|) per iteration); verified on P_7 with y = (1, 1.2, 0.9, 3, 3.2, 2.9, 3.1) and alpha = 0.4 (solution (1.1667 x 3, 2.95 x 4), primal = dual = 0.808333 so zero duality gap) and for alpha = 50 the solution equals mean(y) = 2.185714
TV Optimality Conditions: at the solution z_e = sign(x_i - x_j)*w_e whenever x_i != x_j and \|z_e\| <= w_e otherwise (subdifferential of the absolute value); for large alpha there is a single cluster, for alpha = 0 none
Primal-Dual And ADMM Solvers For Graph TV: Chambolle-Pock primal-dual iterations or ADMM with the splitting z = B x and soft-thresholding prox of the absolute value at level alpha*w_e converge at rate O(1/k) in objective gap (O(1/k**2) accelerated variants)
Fused Lasso: TV regularisation with an additional l1 penalty on x is the graph fused lasso; as a generalized lasso its solution path in the regularisation parameter is piecewise linear (clusters may merge, and on general graphs also split)
Sobolev Regularisation And Smoothness Priors: replacing the quadratic form by x^T L**s x gives spectral filtering 1/(1 + alpha*lambda**s) (s = 1 Tikhonov, s = 2 bi-Laplacian, thin-plate analogue), with stronger smoothing of high frequencies as s grows and lower bias on smooth components
Diffusion Denoising: x(t) = e**(-t*L)*y is the solution of the heat equation started at y, with early stopping time t acting as the regularisation parameter (equivalent to the spectral filter e**(-t*lambda)); nonlinear anisotropic diffusion with edge-dependent weights (Perona-Malik on graphs) preserves discontinuities
Spectral Hard Thresholding: setting f_hat(l) = 0 for lambda_l > omega (ideal low-pass) is the orthogonal projection onto PW_omega and is optimal for signals known to be bandlimited, but has vertex-domain ringing; polynomial or Jackson-damped approximations reduce it
Wavelet Denoising On Graphs: thresholding the spectral graph wavelet coefficients (soft threshold sigma*sqrt(2*ln N) universal level for orthonormal transforms, with frame redundancy changing the noise covariance to W W^T) generalises VisuShrink to graphs
Compressive Recovery From Few Samples With A Smoothness Prior: minimising x^T L x subject to x_S = y interpolates smoothly; minimising \|\|x\|\|_1 over the GFT domain subject to sample constraints recovers spectrally sparse signals (needs incoherence of U and the identity basis)
Matrix Completion With Graph Regularisation: minimise \|\|P_Omega(X - M)\|\|**2 + alpha_r*tr(X^T L_r X) + alpha_c*tr(X L_c X^T) with row and column graph Laplacians, a convex quadratic with stationarity condition P_Omega(X - M) + alpha_r*L_r*X + alpha_c*X*L_c = 0 (a Sylvester equation when every entry is observed)
Graph Signal Interpolation As Kriging: with a GMRF precision Q the best linear unbiased prediction at unobserved vertices is x_(S^c) = -Q_(S^c S^c)**(-1)*Q_(S^c S)*y, the same algebra as harmonic interpolation with Q = L
Semi-Supervised Learning Link: label propagation iterates x <- P*x with the labelled values clamped and converges to the harmonic extension; the hitting-probability representation requires a connected graph so every unlabelled vertex reaches the labelled set

==================== CAYLEY GRAPHS, GROUP FOURIER TRANSFORMS AND DIRECTED-GRAPH TRANSFORMS ====================

Cayley Graphs And The Group Fourier Transform:

Cayley Graph Definition: for a finite group G and a symmetric generating set S = S**(-1) not containing the identity, Cay(G, S) has vertex set G and edges g ~ g*s (s in S); it is \|S\|-regular, connected iff S generates G, and vertex-transitive (left translations are automorphisms)
Group Algebra View: the adjacency operator is right multiplication by the group-algebra element sigma = sum_(s in S) s on the regular representation, so every polynomial filter p(A) is multiplication by p(sigma), and A commutes with all left translations
Abelian Cayley Graphs: for an abelian G the eigenvectors of every Cay(G, S) are the characters chi (the same basis for all S), with eigenvalue sum_(s in S) chi(s); so the GFT of any abelian Cayley graph is the group Fourier transform (DFT on Z_n, Walsh-Hadamard on Z_2**d, multidimensional DFT on Z_(n1) x ... x Z_(nk)) and only the frequency ordering depends on S
Shrikhande And Rook As Cayley Graphs: Cay(Z_4 x Z_4, {+-(1,0), +-(0,1), +-(1,1)}) (Shrikhande) and Cay(Z_4 x Z_4, {(a,0), (0,b) : a, b != 0}) (rook graph) both have the character eigenvalues giving the spectrum {6, 2**6, -2**9} (computed), although the graphs are non-isomorphic; the same eigenvectors, the same eigenvalue multiset, different graph
Nonabelian Spectrum Theorem: for a nonabelian G the eigenvalues of A = Cay(G, S) are the eigenvalues of the d_rho x d_rho matrices rho(sigma) = sum_(s in S) rho(s) over the irreducible representations rho of G, each eigenvalue of rho(sigma) occurring in A with multiplicity multiplied by d_rho (the dimension), since the regular representation contains rho exactly d_rho times
S_3 Transposition Graph: Cay(S_3, {all three transpositions}) = K_(3,3) has spectrum {3, 0**4, -3}: trivial representation gives 3, sign gives -3, and the 2-dimensional standard representation gives rho(sigma) = 0 (sum of the three reflections vanishes) with multiplicity 2*2 = 4 (computed and matched)
Class-Sum Formula: if S is a union of conjugacy classes then rho(sigma) is the scalar (1/d_rho)*sum_(s in S) chi_rho(s) times the identity, so the eigenvalue (1/d_rho)*sum_(s in S) chi_rho(s) occurs with multiplicity d_rho**2 (Diaconis-Shahshahani)
Transposition Graph Of S_n: for S = all transpositions the eigenvalue on the irreducible representation of the partition lambda is the content sum c(lambda) = sum over boxes (column index - row index) with multiplicity d_lambda**2; for S_4 the partitions (4), (3,1), (2,2), (2,1,1), (1,1,1,1) give 6, 2, 0, -2, -6 with multiplicities 1, 9, 4, 9, 1, exactly the computed spectrum {6, 2**9, 0**4, -2**9, -6}
Star Transposition Graph: for S = {(1 i) : i = 2..n} (not a union of classes) the eigenvalues of the sigma = Jucys-Murphy-type sum on the representation lambda are the contents of the removable boxes b of lambda with multiplicity d_lambda*d_(lambda minus b); for S_4 the spectrum is {+-3, +-2**6, +-1**3, 0**4} (computed) agreeing with this rule
Adjacent Transposition Graph: the Cayley graph of S_4 with generators (12), (23), (34) (bubble-sort graph) has no integer-only spectrum (the exact computation finds non-integer eigenvalues), illustrating that non-normal generating sets break the character-table shortcut
Group Fourier Transform: f_hat(rho) = sum_(g in G) f(g)*rho(g) (a d_rho x d_rho matrix for each irreducible unitary rho), inverse f(g) = (1/\|G\|)*sum_rho d_rho*tr(f_hat(rho)*rho(g**(-1))), Plancherel sum_g \|f(g)\|**2 = (1/\|G\|)*sum_rho d_rho*\|\|f_hat(rho)\|\|_F**2 (\|G\| = sum_rho d_rho**2, number of irreps = number of conjugacy classes)
Group Convolution Theorem: with (f * h)(g) = sum_x f(x)*h(x**(-1)*g) the transform satisfies (f * h)_hat(rho) = f_hat(rho)*h_hat(rho); for abelian G this is the pointwise product of characters
Cayley Graph Filtering: a filter p(A) on Cay(G, S) is the convolution with the element p(sigma) of the group algebra and is block-diagonalised by the group Fourier transform into the matrices p(rho(sigma)) acting on each d_rho-dimensional block, with each block repeated d_rho times
Cayley Translation Operators: group translations (T_h f)(g) = f(h**(-1)*g) are graph automorphisms commuting with A and are exactly the generalised translation on abelian Cayley graphs (circular shifts on C_N, XOR translation on Q_d), while on general graphs no such group action exists
Coherence Of Cayley Graphs: for abelian G the characters have constant modulus 1/sqrt(\|G\|), coherence mu = 1/sqrt(N), so the Donoho-Stark bound \|supp f\|*\|supp f_hat\| >= N holds
Fast Group Fourier Transforms: abelian groups are covered by FFT algorithms of O(N log N); for S_n, Clausen and Maslen-Rockmore subgroup-chain FFTs (S_n > S_(n-1) > ... with Gelfand-Tsetlin bases) need O(n**c * n!) operations for a small constant c against (n!)**2 for the direct transform (cost statements from the literature, constants not re-derived here)
Random Walk On S_n: the transposition shuffle (random transposition, with identity allowed) mixes in total variation with cutoff at (1/2)*n*ln(n) steps, proved from the character formula above (Diaconis-Shahshahani 1981)
Orbit Graphs And Gelfand Pairs: the Johnson graph J(n, k) and Kneser graph K(n, k) are orbit graphs of S_n on k-subsets; their eigenspaces are the irreducible S_n-modules of shape (n - i, i), of dimension C(n, i) - C(n, i-1) for i = 0..k, matching the multiplicities in the spectra table; Petersen = K(5, 2) has eigenspaces of dimension 1, 4, 5 (irreducibles (5), (4,1), (3,2))
Hypercube And Z_2**d: Q_d = Cay(Z_2**d, {e_1, ..., e_d}) with characters chi_S giving eigenvalue d - 2*\|S\| of A, and the Clebsch graph is Cay(Z_2**4, {e_1, e_2, e_3, e_4, 1111}) with spectrum {5, 1**10, -3**5}
Cayley Graph Counting: the number of closed walks of length k from the identity in Cay(G, S) equals (1/\|G\|)*sum_rho d_rho*tr(rho(sigma)**k), the generalisation of the cycle formula (1/N)*sum_j (2*cos(2*pi*j/N))**k

Directed-Graph Fourier Transforms:

Directed Adjacency Spectrum: a directed graph has a nonsymmetric adjacency matrix with complex eigenvalues and possibly non-orthogonal or missing eigenvectors; the adjacency GFT needs the Jordan decomposition A = V*J*V**(-1) whose eigenvector matrix V can be very ill-conditioned
Directed Path Is Defective: the adjacency (shift) of the directed path on N vertices is nilpotent with a single Jordan block, characteristic polynomial x**N, minimal polynomial x**N, one eigenvector, and N chain vectors e_1, ..., e_N as Jordan basis (verified for N = 5, N**4 != 0 = N**5), so the single frequency 0 carries the whole signal and no frequency resolution exists
Normal Digraphs: A is unitarily diagonalisable iff A*A^T = A^T*A (normal); directed cycles and circulant digraphs (Cayley digraphs of abelian groups) are normal with DFT eigenvectors, and any undirected graph is normal
Conditioning Of Defective Perturbations: for the matrix [[1, 1], [0, 1 + eps]] the eigenvector matrix [[1, 1], [0, eps]] has Frobenius condition number 20.1, 2000 and 2*10**6 for eps = 0.1, 0.001, 10**(-6), growing like 2/eps; the GFT via V is numerically unstable near a Jordan block
Schur-Based Directed GFT: A = Q*T*Q^* with Q unitary and T upper triangular always exists and is stable (cond(Q) = 1); it gives an orthonormal basis but p(A) = Q*p(T)*Q^* is triangular rather than diagonal, so filtering does not act pointwise on the spectral coefficients (Domingos-Moura)
Hermitian Dilation Basis: the symmetric matrix H = [[0, A], [A^T, 0]] has eigenvalues +-sigma_i(A) (singular values; verified on a random 5 x 5 matrix), giving an orthonormal basis on the bipartite double cover and a singular-value (SVD-based) spectrum for directed graphs
Chung Directed Laplacian: for a strongly connected aperiodic digraph with transition matrix P and Perron stationary vector phi (phi^T P = phi^T) set Phi = diag(phi); L = I - (1/2)*(Phi**(1/2)*P*Phi**(-1/2) + Phi**(-1/2)*P^T*Phi**(1/2)) is symmetric positive semidefinite with null vector phi**(1/2) (verified on 10 random strongly connected digraphs with a lazy walk), and satisfies a Cheeger inequality for the directed conductance (Chung 2005)
Magnetic Laplacian: L^(q) = D_s - A_s o exp(i*2*pi*q*(A - A^T)) with A_s = (A + A^T)/2 the symmetrised weights, D_s its degree matrix and o the entrywise product; L^(q) is Hermitian positive semidefinite (verified), so it has a unitary GFT with real frequencies, and q = 0 recovers the symmetrised combinatorial Laplacian
Magnetic Laplacian On Undirected Graphs: when A = A^T the phase factor is 1 and L^(q) equals the ordinary Laplacian for every q (verified on a random graph); the phase 2*pi*q encodes the direction of an edge as a rotation (q = 1/4 gives the multiples +-i)
Magnetic Laplacian Of The Directed Cycle: for the directed cycle C_n with one edge direction the eigenvalues of L^(q) are 1 - cos(2*pi*k/n + 2*pi*q), k = 0..n-1, with eigenvectors exp(2*pi*i*j*k/n)/sqrt(n) (verified for q in {0, 1/12, 1/4, 1/2}); at q = 0 this is the undirected cycle, and the shift in q rotates the spectrum along the circle
Directed Total Variation: TV_dir(x) = sum_((i,j): A_ij > 0) A_ij*max(x_i - x_j, 0) is the Lovasz extension of the directed cut function; it is convex and positively homogeneous, zero on signals that are nonincreasing along every edge direction (Sardellitti-Barbarossa-Di Lorenzo directed GFT minimises a spectral proxy of this quantity over orthonormal bases)
Random-Walk Spectrum Of Digraphs: the transition matrix P = D_out**(-1)*A has eigenvalues in the closed unit disc with eigenvalue 1 and, for a strongly connected aperiodic chain, all others strictly inside; the non-reversible chain has a complex spectrum and only the Chung symmetrisation or the multiplicative reversibilisation P*P^* is self-adjoint
Eulerian Digraphs: if in-degree equals out-degree at every vertex then phi is proportional to the degree vector D, Phi**(1/2)*P*Phi**(-1/2) = D**(-1/2)*A*D**(-1/2) and the Chung Laplacian equals I - (1/2)*D**(-1/2)*(A + A^T)*D**(-1/2), the normalised Laplacian of the symmetrised graph (A + A^T)/2

==================== SPECTRAL GRAPH NEURAL NETWORK LAYERS AT THE EXACT-DEFINITION LEVEL ====================

Spectral Convolution Layers:

Spectral Convolution (Bruna et al.): y = U*g_theta(Lambda)*U^T*x with a free diagonal g_theta (N parameters per filter), requiring the eigenbasis, O(N**2) per application, no vertex localisation and parameters tied to one graph
Smooth Spectral Parametrisation: g_theta(lambda) interpolated by splines or low-order polynomials from few parameters gives vertex-domain localisation (decay of the spectral kernel's smoothness becomes spatial decay) with O(1) parameters per filter independent of N
ChebNet Filter (Defferrard-Bresson-Vandergheynst): g_theta(Lambda) = sum_(k=0..K-1) theta_k*T_k(Lambda~) with Lambda~ = 2*Lambda/lambda_max - I, applied as y = sum_(k=0..K-1) theta_k*T_k(L~) x with T_k(L~) x from the recursion x_k = 2*L~*x_(k-1) - x_(k-2); K counts coefficients (polynomial degree K - 1, support radius K - 1 hops), K parameters per filter, cost O(K*\|E\|) per signal
ChebNet Multichannel Layer: y_(s,j) = sum_(i=1..F_in) g_(theta_(i,j))(L) x_(s,i) for sample s and output feature j, F_in*F_out*K parameters per layer
ChebNet Backpropagation: with x_(s,i,k) = T_k(L~) x_(s,i) the gradients are dE/dtheta_(i,j,k) = sum_s <x_(s,i,k), dE/dy_(s,j)> and dE/dx_(s,i) = sum_j g_(theta_(i,j))(L) dE/dy_(s,j), each again computed by the Chebyshev recursion at O(K*\|E\|) cost
ChebConv Convention In PyG: the library layer returns X' = sum_(k=1..K) Z**(k)*Theta**(k) with Z**(1) = X, Z**(2) = L^*X, Z**(k) = 2*L^*Z**(k-1) - Z**(k-2) and L^* = 2*L/lambda_max - I, with normalization options none (L = D - A), sym (L = I - D**(-1/2) A D**(-1/2)) and rw (L = I - D**(-1) A) and lambda_max optionally precomputed by a LaplacianLambdaMax transform (documentation)
Scaled Laplacian Range: for the normalised Laplacians lambda_max <= 2 so L~ = L_sym - I has spectrum in [-1, 1) when no bipartite component exists; using lambda_max = 2 without estimating it keeps the recursion stable (spectrum inside [-1, 1]) at the price of a slightly unused interval
Chebyshev Filter Locality: the output at vertex i depends on inputs within K - 1 hops, and the filter is exactly the degree-(K-1) polynomial h(lambda) = sum theta_k*T_k(2*lambda/lambda_max - 1)
Graph Pooling In ChebNet: graph coarsening by Graclus (multilevel normalised-cut clustering, level by level halving the vertices) and a balanced binary-tree ordering of the clusters turns graph pooling into 1D pooling of an array

Graph Convolutional Network (Kipf-Welling) And Renormalisation:

First-Order Chebyshev Reduction: with K = 2 and lambda_max ~ 2, g_theta * x ~ theta_0'*x + theta_1'*(L_sym - I)*x = theta_0'*x - theta_1'*D**(-1/2)*A*D**(-1/2)*x, and tying theta = theta_0' = -theta_1' gives theta*(I + D**(-1/2)*A*D**(-1/2))*x
Unrenormalised Operator Spectrum: I + D**(-1/2)*A*D**(-1/2) = 2*I - L_sym has spectrum in [0, 2] with the value exactly 2 attained (eigenvector D**(1/2)*1 per component; verified on 30 random graphs), so repeated application multiplies the dominant component by 2 per layer and gradients explode or vanish
Renormalisation Trick: A~ = A + I, D~_ii = sum_j A~_ij, A_hat = D~**(-1/2)*A~*D~**(-1/2) = I - L_sym(A~); verified on 30 random graphs that the spectrum of A_hat lies in (-1, 1] with 1 attained and L_sym(A~) has spectrum in [0, 2), so powers of A_hat stay bounded and contract all components except the dominant eigenvector
GCN Layer: H**(l+1) = sigma(A_hat*H**(l)*W**(l)) with node-wise form h_i' = sum over j in N(i) union {i} of (1/sqrt(d~_i*d~_j))*W**T*h_j, d~_i = 1 + deg(i); the documented PyG layer reproduces exactly X' = D^_(-1/2)*A^*D^_(-1/2)*X*Theta with weighted edges e_(j,i) and d^_i = 1 + sum_j e_(j,i)
GCN Two-Layer Model: Z = softmax(A_hat*ReLU(A_hat*X*W**(0))*W**(1)) trained with cross-entropy on the labelled nodes; cost O(\|E\|*C*H*F) with sparse A_hat and dense feature products
PyG Variants: the improved flag uses A~ = A + 2*I (a heavier self-loop), add_self_loops can be disabled (then normalisation uses degrees without loops), cached reuses the normalised adjacency in transductive training, and edge weights enter A~ as weights with the self-loop weight 1 (documentation)
GCN Spectral Interpretation: A_hat acts on the Laplacian eigenbasis of the self-looped graph with response 1 - lambda~ at each eigenvalue lambda~ in [0, 2) of L_sym(A~), a low-pass filter on [0, 1) that flips sign on (1, 2); K layers without nonlinearity apply (1 - lambda~)**K, amplifying the lowest frequencies and suppressing the highest
Over-Smoothing: as K -> infinity A_hat**K converges (verified to 1e-6 for K = 400 on random connected graphs) to the rank-one projection v*v^T/\|\|v\|\|**2 with v = D~**(1/2)*1 per connected component, so all node features become proportional to the square root of the degree; the rate is mu_2**K with mu_2 = max(\|1 - lambda~_1\|, \|1 - lambda~_max\|) < 1 (measured mu_2 between 0.54 and 0.80 on the random test graphs)
Random-Walk GCN Variant: D~**(-1)*A~ is row-stochastic with real spectrum in (-1, 1] and acts as the mean aggregation over neighbours and self; it is similar to A_hat through D~**(1/2)
SGC (Wu et al.): the simplified GCN is Y = softmax(A_hat**K*X*Theta) with the nonlinearities removed and the weight matrices collapsed; A_hat**K*X is precomputed once and the model is logistic regression, and spectrally it is the fixed low-pass filter (1 - lambda~)**K followed by a linear classifier
GPR-GNN Style Polynomials: learnable coefficients gamma_k (possibly negative) in sum_(k=0..K) gamma_k*A_hat**k*H generalise SGC and allow high-pass behaviour; BernNet constrains the response to be nonnegative through the Bernstein basis
Spectral Versus Spatial View: spectral layers are polynomials or rational functions of a shift operator (A_hat, L, L_sym) and are permutation-equivariant, vertex-localised when polynomial, and cost O(K*\|E\|) per layer; the message-passing form x_i' = sum_j a_ij*x_j is the same operator written node-wise

Personalised PageRank Propagation (PPNP And APPNP):

PPNP Propagation: Z = alpha*(I - (1 - alpha)*A_hat)**(-1)*H with H = f_theta(X) (predictions of a neural network applied node-wise) and teleport probability alpha in (0, 1), the matrix of personalised PageRank scores
APPNP Iteration: Z**(0) = H, Z**(k+1) = (1 - alpha)*A_hat*Z**(k) + alpha*H for k = 0..K-1; after K steps the effective filter is sum_(k<K) alpha*(1 - alpha)**k*A_hat**k + (1 - alpha)**K*A_hat**K and as K -> infinity the iteration converges to the PPNP matrix at the geometric rate (1 - alpha)**K (both statements machine-checked on 30 random graphs with alpha = 0.1)
APPNP Spectral Response: in terms of the self-looped Laplacian eigenvalue lambda~ the PPNP filter is alpha/(alpha + (1 - alpha)*lambda~), which equals the Tikhonov filter 1/(1 + beta*lambda~) with beta = (1 - alpha)/alpha (verified through I - (1 - alpha)*A_hat = alpha*(I + beta*L_sym(A~)) on random graphs), so PPNP is Laplacian-regularised denoising of the network outputs
APPNP Parameter Effect: small alpha means large effective neighbourhood (beta large, strong smoothing, response alpha/(alpha + 2*(1 - alpha)) at lambda~ = 2) and alpha near 1 means almost no propagation; PPR with alpha = 0.1 or 0.15 is a standard choice
APPNP Cost: K sparse products with the fixed A_hat, no extra parameters beyond f_theta, memory independent of K (the teleport term is reused); the dense PPNP inverse costs O(N**3) and is avoided
Personalised PageRank Walk Interpretation: Z_(ij) is alpha times the expected discounted number of visits to j of the walk started at i with continuation probability 1 - alpha (matrix geometric series sum_k alpha*(1 - alpha)**k*A_hat**k, here with the symmetric rather than row-normalised operator)

Deep And Adaptive Spectral GNNs:

GCNII Layer (Chen et al.): H**(l+1) = sigma(((1 - alpha_l)*P~*H**(l) + alpha_l*H**(0)) * ((1 - beta_l)*I + beta_l*W**(l))) with P~ = D~**(-1/2) A~ D~**(-1/2) and beta_l = log(lambda/l + 1) which is approximately lambda/l for large l; the two ingredients are the initial residual connection to H**(0) and the identity mapping that shrinks the weight matrix towards I as depth l grows (the abstract states these as the two techniques against over-smoothing)
GCNII Spectral Reading: with constant alpha_l = alpha and W = I the depth-L output is sum_(k<L) alpha*(1 - alpha)**k*P~**k*H**(0) + (1 - alpha)**L*P~**L*H**(0), an APPNP-like truncated personalised-PageRank series whose low-frequency part does not collapse to the dominant eigenvector as L grows
BernNet (He et al.): the filter h(lambda) on [0, 2] is estimated by the order-K Bernstein polynomial sum_(k=0..K) theta_k*b_(k,K)(lambda) with b_(k,K)(lambda) = (1/2**K)*C(K, k)*(2 - lambda)**(K - k)*lambda**k, applied as Z = sum_k theta_k*(1/2**K)*C(K, k)*(2*I - L)**(K - k)*L**k f(x), with L the normalised Laplacian
Bernstein Basis Facts: sum_k b_(k,K)(lambda) = 1 on [0, 2] (verified for K = 6), sum_k (2*k/K)*b_(k,K)(lambda) = lambda (linear reproduction, verified), sum_k (2*k/K)**2*b_(k,K)(lambda) = lambda**2 + lambda*(2 - lambda)/K (verified), b_(k,K)(0) = delta_(k,0) and b_(k,K)(2) = delta_(k,K) so the response interpolates theta_0 at lambda = 0 and theta_K at lambda = 2
Bernstein Shape Preservation: theta_k >= 0 for all k gives a nonnegative response, nondecreasing theta_k gives a nondecreasing response (high-pass shaped), convex coefficient sequences give convex responses; and with theta_k = h(2*k/K) the Bernstein polynomial of h converges uniformly to continuous h as K -> infinity (Weierstrass for the Bernstein operator)
ARMA Layer: graph convolutional layers with ARMA filters (Bianchi et al.) stack K parallel first-order recursions with trainable weights and a nonlinearity; with the nonlinearity removed they realise rational responses sum_k r_k/(lambda - p_k) (see the ARMA filters), and convergence of each recursion requires the spectral radius of its iteration operator to be below 1
CayleyNets (Levie et al.): the filter is a Cayley polynomial g_(c,h)(lambda) = c_0 + 2*Re(sum_(j=1..r) c_j*((h*lambda - i)/(h*lambda + i))**j) with real zoom h > 0 and complex coefficients c_j; the Cayley transform (h*lambda - i)/(h*lambda + i) has modulus 1 for real lambda and maps lambda = 0 to -1 and lambda -> infinity to 1 (verified), so the filter is a real trigonometric polynomial in the angle and is a rational function of lambda with poles at +-i/h, computed with approximate Jacobi iterations for the shifted linear systems (h*L + i*I)**(-1)
Rational Filter Locality In GNNs: a rational filter is not a finite-hop operator (its vertex kernel decays geometrically, controlled by the distance of the poles from the spectrum) but its Jacobi or Richardson iterations are K-hop truncations
GNN Layer Cost Summary: GCN, SGC, APPNP and GCNII need one sparse product per propagation step (about 2*\|E\|*F multiply-adds), ChebNet needs K - 1 sparse products with the Chebyshev recursion, BernNet needs K products to form the (2I - L)^(K-k) L^k terms (computed incrementally) and CayleyNets need r linear solves
Expressive Limit Of Polynomial Spectral Filters: a polynomial in A_hat is a message-passing operator, so on a regular graph with constant node features every vertex receives the same output, and two regular graphs of equal size and degree (cospectral or not) get identical vertex-wise outputs; such layers are bounded in discriminative power by the 1-WL colour refinement test (Xu et al., Morris et al.)

==================== MESH, SIMPLICIAL (HODGE) AND MANIFOLD FOURIER BASES ====================

Simplicial Complexes And Hodge Laplacians (Pointer To The Discrete Vector Calculus Catalogue C05):

Boundary Operators: for an oriented simplicial complex the boundary matrices partial_k: C_k -> C_(k-1) (columns = oriented k-simplices, entries +-1 on faces) satisfy partial_k*partial_(k+1) = 0 (verified on the boundary of the tetrahedron and on a 3 x 3 triangulated torus)
Hodge Laplacian: L_k = partial_k^T*partial_k + partial_(k+1)*partial_(k+1)^T (down part plus up part), symmetric positive semidefinite; L_0 = partial_1*partial_1^T is the graph Laplacian of the 1-skeleton and L_1 acts on edge flows
Hodge Theorem: ker L_k is isomorphic to the real homology H_k, dim ker L_k = Betti number beta_k, and C_k = im partial_(k+1) (+) im partial_k^T (+) ker L_k orthogonally; for edge flows this is the decomposition into curl-type (triangle boundary) flows, gradient flows and harmonic flows
Nonzero Spectra Coincide: the nonzero eigenvalues of partial_(k+1)*partial_(k+1)^T equal those of partial_(k+1)^T*partial_(k+1), so the nonzero spectrum of L_k is the union of the nonzero spectrum of the up Laplacian (shared with the down Laplacian of the next dimension) and the down Laplacian (shared with the previous dimension)
Boundary Of The Tetrahedron: the 2-sphere triangulated by the four triangles of the tetrahedron has L_0 = L(K_4) with spectrum {0, 4**3}, L_1 on the 6 edges with spectrum {4**6} (all of it from the up and down parts, no harmonic edge flow), L_2 on the 4 triangles with spectrum {0, 4**3}; Betti numbers (1, 0, 1) (computed exactly)
Triangulated Torus: the 3 x 3 periodic grid with one diagonal per square has 9 vertices, 27 edges, 18 triangles, Euler characteristic 9 - 27 + 18 = 0 and Betti numbers (1, 2, 1) over the rationals (computed by exact rank), so L_1 has a two-dimensional harmonic eigenspace (the two non-contractible cycles)
Graph As A One-Dimensional Complex: for the 1-skeleton of K_4 the edge Laplacian L_1 = partial_1^T*partial_1 has spectrum {0**3, 4**3}, the kernel dimension 3 = \|E\| - N + 1 being the cycle-space dimension, and its nonzero spectrum equals the nonzero Laplacian spectrum {4**3} of K_4
Euler-Poincare Relation: sum_k (-1)**k*beta_k = sum_k (-1)**k*f_k (f_k = number of k-simplices) as checked on both examples; the spectral version is sum_k (-1)**k*tr(exp(-t*L_k)) = chi independent of t (supertrace identity, from the cancellation of paired nonzero eigenvalues)
Simplicial Dirac Operator: D = partial + partial^T on the direct sum of all chain spaces satisfies D**2 = direct sum of the L_k (because partial**2 = 0), so its eigenvalues are plus and minus square roots of the nonzero Hodge eigenvalues together with zeros for the harmonic part
Topological Signal Processing: edge-flow Fourier bases are the eigenvectors of L_1, with the gradient part spanned by eigenvectors of the down Laplacian, the curl part by those of the up Laplacian, and harmonic flows at eigenvalue zero; filtering uses polynomials of L_1 with two separately weighted parts (down and up)

Mesh Laplacians And Manifold Harmonics:

Cotangent Laplacian: for a triangle mesh L_ij = -(cot(alpha_ij) + cot(beta_ij))/2 for each edge (i, j) with alpha_ij and beta_ij the two angles opposite the edge, L_ii = -sum_(j != i) L_ij (Pinkall-Polthier); it is symmetric, has zero row sums and represents the Dirichlet energy of piecewise linear functions exactly: f^T L f = integral over the mesh of \|grad f\|**2
Cotangent Weights On A Right Isosceles Pair: for the unit square cut by a diagonal into two right isosceles triangles the cotangent weights are 1/2 on each of the four sides (one opposite angle of 45 degrees, cotangent 1) and 0 on the diagonal (opposite angles of 90 degrees); on a regular grid of squares cut by parallel diagonals the interior rows of the cotangent Laplacian reduce exactly to the 5-point stencil 4, -1, -1, -1, -1 (machine-verified on a 4 x 4 vertex grid)
Cotangent Weight Positivity: the weight of an edge is nonnegative iff the two opposite angles sum to at most pi, so all weights are nonnegative exactly for Delaunay triangulations, which also makes the discrete maximum principle hold
Mass Matrices: the lumped mass matrix M is diagonal with entries one third of the incident triangle areas (barycentric) or the Voronoi cell areas, and the consistent mass matrix is the finite-element matrix of linear hat functions; the generalised eigenproblem L*phi = lambda*M*phi has M-orthonormal eigenvectors
Manifold Harmonics: the eigenvectors of L*phi = lambda*M*phi are the discrete Laplace-Beltrami eigenfunctions on the mesh (Vallet-Levy), giving a Fourier basis of mesh geometry; the first few capture coarse shape and truncation of the coordinate functions (x, y, z) gives spectral mesh compression (Karni-Gotsman)
M-Orthonormal Transform: with Phi the matrix of M-orthonormal eigenvectors (Phi^T*M*Phi = I) the transform is f_hat = Phi^T*M*f and the inverse f = Phi*f_hat, so the transform is orthogonal in the mass-weighted inner product, not the Euclidean one
Discrete Exterior Calculus Laplacian: Delta_0 = star_0**(-1)*d_0^T*star_1*d_0 with d_0 = partial_1^T the coboundary, star_0 the dual cell areas and star_1 = diag(dual edge length/primal edge length), which equals the cotangent weights for circumcentric duals; the Hodge Laplacian on k-forms is star_k**(-1)*d_k^T*star_(k+1)*d_k + d_(k-1)*star_(k-1)**(-1)*d_(k-1)^T*star_k
No Free Lunch For Discrete Laplacians (Wardetzky-Mathur-Kaelberer-Grinspun): no discrete Laplacian on general polyhedral meshes simultaneously has symmetry, locality, linear precision and positive weights, so every mesh Laplacian gives up at least one property
Pointwise Convergence Caveat: the cotangent Laplacian converges to the Laplace-Beltrami operator for regular or well-shaped meshes (for example, valence-six regular refinements) but not pointwise on arbitrary meshes; spectral convergence holds under uniform shape regularity
Laplace-Beltrami Spectra Of Model Manifolds: the circle of length 2*pi has eigenvalues k**2 (multiplicity 2 for k >= 1, eigenfunctions cos and sin), the unit sphere S**2 has l*(l + 1) with multiplicity 2*l + 1 (spherical harmonics), the flat torus [0, 2*pi]**2 has i**2 + j**2; the discrete counterparts are C_N with 4*sin(pi*k/N)**2 = (2*pi*k/N)**2*(1 + O((k/N)**2)) and the torus graph spectra above
Graph Spectra As Discretised Laplace Spectra: the Laplacian of C_N with spacing h = 2*pi/N satisfies h**(-2)*L(C_N) eigenvalues (4/h**2)*sin(pi*k/N)**2 -> k**2 as N -> infinity for fixed k, with relative error about (pi*k/N)**2/3

==================== EXPLICIT EIGENBASES, RANDOM-WALK QUANTITIES, EXPANDERS AND RANDOM-GRAPH SPECTRA ====================

Explicit Orthonormal Laplacian Eigenbases Of Small Graphs (Machine-Checked By Residual):
| Graph (vertices in the stated order) | Laplacian eigenvalue and orthonormal eigenvectors |
|---|---|
| **Paths** | |
| P_3 eigenbasis | 0: (1, 1, 1)/sqrt(3); 1: (1, 0, -1)/sqrt(2); 3: (1, -2, 1)/sqrt(6) |
| P_4 eigenbasis | 0: (0.5, 0.5, 0.5, 0.5); 0.585786: (0.6533, 0.2706, -0.2706, -0.6533); 2: (0.5, -0.5, -0.5, 0.5); 3.414214: (0.2706, -0.6533, 0.6533, -0.2706) (the orthonormal DCT-II matrix of size 4) |
| **Cycle, star and complete graph** | |
| C_4 eigenbasis | 0: (1, 1, 1, 1)/2; 2 (double): (1, 0, -1, 0)/sqrt(2) and (0, 1, 0, -1)/sqrt(2); 4: (1, -1, 1, -1)/2 |
| Star S_3 (hub first, three leaves) | 0: (1, 1, 1, 1)/2; 1 (double): (0, 1, -1, 0)/sqrt(2) and (0, 1, 1, -2)/sqrt(6); 4: (3, -1, -1, -1)/sqrt(12) |
| K_4 eigenbasis | 0: (1, 1, 1, 1)/2; 4 (triple): any orthonormal basis of the zero-sum vectors, for instance the Helmert vectors (1, -1, 0, 0)/sqrt(2), (1, 1, -2, 0)/sqrt(6), (1, 1, 1, -3)/sqrt(12) |

GFT Of The Signal (1, 2, 3, 4) On Four-Vertex Graphs (Machine-Computed Energies):
| Graph | Spectral energies of f = (1, 2, 3, 4) and Dirichlet energy |
|---|---|
| **Spectral energy tables** | |
| P_4 signal | squared spectral coefficients 25, 4.975, 0, 0.0251 at lambda = 0, 0.585786, 2, 3.414214 (coefficients 5, 2.230442, 0, 0.158513 in absolute value); f^T L f = 3 = 1 + 1 + 1 |
| C_4 signal | energy 25 at lambda = 0, 4 at lambda = 2 (double eigenspace), 1 at lambda = 4; f^T L f = 2*4 + 4*1 = 12 = 1 + 1 + 1 + 9 |
| K_4 signal | energy 25 at lambda = 0 and 5 at lambda = 4 (total 30); f^T L f = 4*5 = 20 = sum over pairs (f_i - f_j)**2 |

Spectra Of Further Named Families (Verified):
| Graph | Spectrum |
|---|---|
| **Bowtie and friendship graphs** | |
| Friendship graph F_n (n triangles sharing one vertex, N = 2n + 1) | L: 0, 1**(n-1), 3**n, 2*n + 1 (verified n = 2..5); A of F_3: 3, 1**2, -1**3, -2 |
| K_N minus one edge | L: 0, N - 2, N**(N-2) (verified N = 4..7) |
| **Large strongly regular graphs** | |
| Hoffman-Singleton graph srg(50, 7, 0, 1) (five pentagons and five pentagrams, vertex j of pentagon h joined to vertex h*i + j of pentagram i) | A: 7, 2**28, -3**21 (verified on the explicit construction); L: 0, 5**28, 10**21 |
| Odd graph O_4 = Kneser K(7, 3) | A: 4, 2**14, -1**14, -3**6 (computed) |
| Triangular graph T(6) = J(6, 2) | A: 8, 2**5, -2**9 (computed) |
| Rook graph K_3 box K_4 (line graph of K_(3,4)) | same spectrum as the Cartesian product: L: 0, 3**2, 4**3, 7**6 (verified through the product rule) |

Random Walks, Resistance And Hitting Times From The Laplacian Spectrum:

Pseudo-Inverse Of The Laplacian: L^+ = sum_(l >= 1) u_l*u_l^T/lambda_l (connected graph), symmetric, positive semidefinite, L*L^+ = I - 11^T/N; effective resistance R_ij = L^+_ii + L^+_jj - 2*L^+_ij
Cycle Pseudo-Inverse: (L^+)_(0,j) = (N**2 - 1)/(12*N) - j*(N - j)/(2*N) on C_N, so the diagonal is (N**2 - 1)/(12*N) and R_(0,j) = j*(N - j)/N (verified for N = 16 and consistent with the resistances table); on K_N L^+ = (1/N)*(I - J/N) and on a tree R_ij equals the hop distance
Hitting Times From L^+: h(i, j) = sum_k d_k*(L^+_ik - L^+_ij - L^+_jk + L^+_jj) (expected steps of the simple random walk from i to first reach j; verified on 10 random graphs for random targets), generalising to the weighted walk with degrees d_k
Commute Time Identity: h(i, j) + h(j, i) = vol(G)*R_ij with vol(G) = sum_k d_k (verified on the Petersen graph: 18 = 30*3/5 for adjacent vertices and 24 = 30*4/5 for non-adjacent vertices)
Kemeny Constant: sum_j pi_j*h(i, j) is independent of the start vertex i and equals sum_(k>=2) 1/(1 - mu_k) over the transition-matrix eigenvalues mu_k other than the first; for the Petersen graph mu in {1/3 (x5), -2/3 (x4)} gives 5*(3/2) + 4*(3/5) = 9.9 and exact rational hitting times confirm 99/10 from every start
Heat Kernel On The Infinite Path: for the Laplacian of the path Z the heat kernel is (e**(-t*L))_(0,j) = e**(-2*t)*I_j(2*t) (modified Bessel), and on C_N it is the periodised sum over m of e**(-2*t)*I_(j + m*N)(2*t) (verified for N = 16, t = 1.3 to 1e-10)
Heat Kernel Signature: HKS(i, t) = sum_l e**(-t*lambda_l)*u_l(i)**2 = (e**(-t*L))_ii, a return-probability-like invariant of the vertex; on vertex-transitive graphs it is constant and equals tr(e**(-t*L))/N (Petersen, t = 0.4: 0.378799 at every vertex, verified)
Return Probabilities And Spectral Counting: the t-step return probability of the walk from a vertex of a vertex-transitive d-regular graph is (1/N)*sum_k (mu_k/d)**t, and the trace of the heat kernel counts closed continuous-time walks
Mixing Time Bound: for the lazy reversible walk with spectral gap and second largest absolute eigenvalue mu_*, the total variation distance from the stationary law after t steps is at most (1/2)*sqrt(1/pi(x) - 1)*mu_*(lazy)**t (Levin-Peres-Wilmer), so t ~ ln(N/eps)/(1 - mu_*) steps suffice on regular graphs
Isoperimetric Lower Bound: the edge isoperimetric constant satisfies h_E >= lambda_1/2 (combinatorial L, sets with \|S\| <= N/2; verified exhaustively on 30 random graphs) and lambda_1 >= 4/(N*diam(G)) (Mohar; verified on the same graphs, with the path attaining order 1/N**2 growth)
Dirichlet Eigenvalues: deleting the rows and columns of a vertex set B (boundary) leaves the Dirichlet Laplacian L_(S S) with eigenvalue interlacing lambda_k(L) <= lambda_k(L_(S S)) <= lambda_(k + N - \|S\|)(L) (principal submatrix interlacing, verified on 20 random graphs), positive definite when every component meets B
Weight Scaling: multiplying all edge weights by c > 0 multiplies the combinatorial Laplacian eigenvalues by c and leaves L_sym, L_rw and the eigenvectors of every Laplacian unchanged (verified), so frequency scales depend on the weight normalisation but normalised-Laplacian GFTs do not
Graph Energy: E(G) = sum_i \|mu_i\| of the adjacency eigenvalues; 16 for Petersen (3 + 5*1 + 4*2), 8 for K_5 and C_6, 12 for Q_3, 6 for K_(3,3), 6 + 6*sqrt(13) = 27.633 for Paley(13) (computed)

Expanders, Ramanujan Graphs And Random-Graph Spectra:

Expander Mixing Lemma: for a d-regular graph with lambda = max(\|mu_2\|, \|mu_N\|) and vertex sets S, T, \|e(S, T) - d*\|S\|*\|T\|/N\| <= lambda*sqrt(\|S\|*\|T\|*(1 - \|S\|/N)*(1 - \|T\|/N)) (verified on 300 random pairs of subsets of the Petersen graph with lambda = 2)
Ramanujan Graphs: a connected d-regular graph is Ramanujan if every adjacency eigenvalue other than +-d satisfies \|mu\| <= 2*sqrt(d - 1); verified (computed spectra) for Petersen (largest nontrivial 2 <= 2.83), Paley(13) (2.30 <= 4.47), the Clebsch graph (3 <= 4), the Hoffman-Singleton graph (3 <= 4.90), K_4, Q_3 and C_8
Alon-Boppana Bound: every infinite family of connected d-regular graphs has lambda_2 >= 2*sqrt(d - 1) - o(1), so Ramanujan graphs are asymptotically optimal spectral expanders; Friedman proved random d-regular graphs satisfy lambda_2 <= 2*sqrt(d - 1) + eps with high probability (statements recalled from the literature)
Spectral Gap And Convergence Rate: on a d-regular graph the signal x - mean(x)*1 contracted by A/d satisfies \|\|(A/d)**t*(x - mean) \|\|_2 <= (lambda/d)**t*\|\|x - mean\|\|_2, so low-pass polynomial filtering and random-walk smoothing converge at the rate lambda/d fixed by the expansion
Erdos-Renyi Spectrum: for G(N, p) the nontrivial adjacency eigenvalues follow the semicircle law on [-2*sqrt(N*p*(1 - p)), 2*sqrt(N*p*(1 - p))] and the top eigenvalue is about N*p; a finite-size computation with N = 60 and p = 0.5 gave top eigenvalues 28.8, 31.4, 29.8 (N*p = 30), second eigenvalues 6.37, 6.24, 6.64 and smallest -7.84, -7.30, -7.85 against the semicircle edge 7.75
Laplacian Of Erdos-Renyi Graphs: the nonzero Laplacian eigenvalues concentrate in [N*p - 2*sqrt(N*p*(1 - p)), N*p + 2*sqrt(N*p*(1 - p))] (the degree N*p shifted by the semicircle), so the algebraic connectivity is about N*p - 2*sqrt(N*p*(1 - p)) for dense graphs
Two-Block Stochastic Block Model: the expected adjacency matrix (diagonal blocks p, off-diagonal blocks q, N/2 vertices per block, diagonal included) has eigenvalues N*(p + q)/2, N*(p - q)/2 and 0 with multiplicity N - 2 (verified for N = 20, p = 0.7, q = 0.2), and the second eigenvector is the block indicator (+1 on one block, -1 on the other)
Spectral Detectability Threshold: for a sparse two-block SBM with average within-block degree a and between-block degree b the block structure is detectable by spectral methods (non-backtracking or Bethe Hessian) iff (a - b)**2 > 2*(a + b) (Kesten-Stigum threshold; Decelle et al. conjecture, proved by Mossel-Neeman-Sly and Massoulie), whereas the plain adjacency or Laplacian eigenvectors fail earlier because of high-degree localisation
Graph Diffusion Convolution: S = sum_k theta_k*T**k with T the symmetric normalised transition operator and theta_k = alpha*(1 - alpha)**k (personalised PageRank) or theta_k = e**(-t)*t**k/k! (heat kernel); the heat weights sum to e**(-t*(I - T)) exactly (verified with 60 terms at t = 2), after which entries below a threshold are dropped to sparsify S

Counting Formulas And Spectral Bounds On Combinatorial Invariants (Verified):

Spanning Trees Of Complete Bipartite Graphs: tau(K_(m,n)) = m**(n-1)*n**(m-1) from the Laplacian spectrum 0, n**(m-1), m**(n-1), m + n (verified for (2,3), (3,3), (3,4), (4,4); 81 for K_(3,3), 4096 for K_(4,4))
Spanning Trees Of Hypercubes: tau(Q_d) = (1/2**d)*prod_(k=1..d) (2*k)**C(d, k) (verified: 384 for Q_3, 42467328 for Q_4, and the same formula for d = 2 gives 4)
Spanning Trees Of Wheels: tau(W_n) = L_(2*n) - 2 with L the Lucas numbers (2, 1, 3, 4, 7, 11, 18, ...), from the spectrum 0, n + 1, 3 - 2*cos(2*pi*k/n) (verified n = 3..8; W_3 = K_4 gives 16, W_4 gives 45, W_5 gives 121)
Spanning Trees Of K_N Minus An Edge And Friendship Graphs: tau(K_N - e) = (N - 2)*N**(N-3) (verified N = 4..7, e.g. 8 for N = 4, 75 for N = 5) and tau(F_n) = 3**n (verified n = 2, 3, 4)
Eigenvalue N Of The Laplacian: the multiplicity of N as a Laplacian eigenvalue equals the number of connected components of the complement graph minus 1 (verified on 20 random dense graphs; K_(3,4) gives 1, the octahedron gives 2)
Rank Of A Tree Adjacency Matrix: for a tree (forest) rank(A) = 2*nu with nu the matching number (verified on 15 random trees by exact rank and brute-force matching), so the number of zero adjacency eigenvalues is N - 2*nu
Bipartite Double Cover: the bipartite double cover of G has adjacency [[0, A], [A, 0]] and spectrum {+mu_i} union {-mu_i}; K_5 gives +-4, +-1**4 and the Petersen graph gives +-3, +-2**4, +-1**5 (the Desargues graph; computed), which is why bipartite covers share eigenvalues with the base up to sign
Hoffman Independence Bound: for a d-regular graph alpha(G) <= N*(-mu_N)/(d - mu_N) with mu_N the least adjacency eigenvalue, and chi(G) >= 1 - d/mu_N (Hoffman); verified by brute force: Petersen alpha = 4 = bound 4.0 and chi = 3 >= 2.5, K_(3,3) alpha = 3 = 3.0, Q_3 alpha = 4 = 4.0, C_5 alpha = 2 <= 2.236 and chi = 3 >= 2.236, K_4 alpha = 1 and chi = 4 = 4.0
Wilf And Brooks-Type Spectral Bounds: chi(G) <= 1 + mu_1 (Wilf; equality for complete graphs and odd cycles) with mu_1 the largest adjacency eigenvalue, and the Petersen graph satisfies chi = 3 <= 4
Spectral Bounds On Cut Size: for any vertex set S the cut satisfies cut(S, S^c) >= lambda_1*\|S\|*\|S^c\|/N and <= lambda_max*\|S\|*\|S^c\|/N (take x = 1_S - \|S\|/N in the Rayleigh quotient)
Cut Space And Cycle Space: R**\|E\| = im(B^T) (+) ker(B) orthogonally with dimensions N - c (gradient/cut space) and \|E\| - N + c (circulation/cycle space, c components; K_4 has 3 and 3), the graph case of the Hodge decomposition with L = B^T*B on vertices and B*B^T on edges
Graph Gradient And Divergence: with the oriented incidence B (\|E\| x N) the gradient is (grad f)_e = sqrt(w_e)*(f_i - f_j) and the divergence is its adjoint, so L = B^T*B and f^T L f = \|\|grad f\|\|**2 (machine-verified as the Dirichlet form identity)
Poisson Equation On A Graph: L*u = f is solvable iff sum_i f_i = 0 on each connected component (Fredholm alternative, since ker L is spanned by the component indicators), with solution u = L^+*f + c*1 (verified for a random zero-sum f)
Dirichlet-To-Neumann Map: for boundary vertices B and interior I the harmonic extension of boundary values g has Neumann data (L_BB - L_BI*L_II**(-1)*L_IB)*g, the Schur complement, i.e. the Kron-reduced Laplacian on B is the response matrix of the electrical network
Signed Graph Laplacian: for signed weights w_ij in R the Laplacian L = D_abs - W with D_abs the absolute degree is positive semidefinite (x^T L x = sum \|w_ij\|*(x_i - sign(w_ij)*x_j)**2 over edges), its kernel dimension is the number of balanced components; an all-negative triangle is unbalanced with spectrum {1, 1, 4} (positive definite) while a balanced triangle is switching-equivalent to the unsigned triangle with spectrum {0, 3, 3} (computed)
Hypergraph Laplacian (Zhou-Huang-Scholkopf): Delta = I - D_v**(-1/2)*H*W_e*D_e**(-1)*H^T*D_v**(-1/2) with incidence matrix H, edge weights W_e, vertex degrees D_v and edge sizes D_e; its spectrum lies in [0, 1] (verified for unit weights on 15 random hypergraphs) and the quadratic form is a normalised Dirichlet energy over hyperedges
Graph p-Laplacian: Delta_p f(i) = sum_j w_ij*\|f_i - f_j\|**(p-2)*(f_i - f_j) is nonlinear for p != 2 and equals L for p = 2; the variational second eigenvalue of the p-Laplacian tends to the Cheeger constant as p -> 1 (Buhler-Hein, statement recalled), which underlies 1-Laplacian spectral clustering

Spectral Measures, Densities And Lanczos-Quadrature Structure:

Vertex Spectral Measure: mu_v = sum_l u_l(v)**2*delta_(lambda_l) is a probability measure (sum_l u_l(v)**2 = 1) and (A**k)_(vv) = integral x**k d mu_v(x) (closed-walk counts), (h(L))_(vv) = integral h d mu_v for every spectral kernel h
Lanczos As Jacobi Matrix Of The Spectral Measure: Lanczos on L from the start vector delta_v produces the Jacobi (tridiagonal) matrix of mu_v, its Ritz values are the Gauss quadrature nodes of mu_v and the quadrature is exact for polynomials of degree at most 2*k - 1 (machine-verified for k = 4 on a 10-vertex random graph with start vector the Dirac)
Path From An Endpoint: Lanczos on the adjacency matrix of P_N started at an end vertex returns the adjacency matrix of P_N itself (all alpha_j = 0, all beta_j = 1), the spectral measure being the DST-I weights (2/(N + 1))*sin(pi*l/(N + 1))**2 at the points 2*cos(pi*l/(N + 1)), i.e. the Gauss-Chebyshev quadrature of the second kind
Arcsine Density Of The Path Laplacian: as N -> infinity the empirical eigenvalue distribution of L(C_N) (and L(P_N)) converges to the arcsine law with density 1/(pi*sqrt(lambda*(4 - lambda))) on [0, 4] and distribution function (2/pi)*arcsin(sqrt(x)/2) (computed for N = 1000: fractions 0.2310, 0.3330, 0.5000, 0.6670 at x = 0.5, 1, 2, 3 against 0.2301, 0.3333, 0.5000, 0.6667)
Lattice Spectra And Van Hove Singularity: the Laplacian spectrum of the 2D torus is the convolution of two arcsine laws on [0, 8] with a logarithmic singularity at lambda = 4 (the saddle points of 4 - 2*cos(a) - 2*cos(b)), so low-pass cut-offs near the band centre are spectrally dense there
Kesten-McKay Law: eigenvalue distributions of random d-regular graphs converge to the density d*sqrt(4*(d - 1) - x**2)/(2*pi*(d**2 - x**2)) on \|x\| <= 2*sqrt(d - 1) (integral checked to equal 1.000000 for d = 3, 4, 6), the regular-tree counterpart of Wigner's semicircle law (statement of the law recalled)
Laplacian Spectral Moments: sum_l lambda_l = 2*\|E\|, sum_l lambda_l**2 = sum_i d_i**2 + 2*\|E\| (the second moment of the Laplacian spectrum follows from tr(L**2) = sum_i (d_i**2 + d_i))

Graph Signal Models, Embeddings And Diffusion Operators:

Graph Wide-Sense Stationarity: a random graph signal is stationary when its covariance is diagonal in the graph Fourier basis, Sigma = U*diag(p)*U^T = P(L) for a spectral function p(lambda) (a polynomial in L when the eigenvalues are distinct), so the GFT coefficients are uncorrelated with variances p_l (the power spectral density)
Filtered White Noise: if w has covariance sigma**2*I and h is a spectral kernel then x = h(L)*w is stationary with covariance sigma**2*h(L)**2 and power spectral density sigma**2*h(lambda)**2, the graph analogue of coloured noise and the basis of the Wiener filter above
Laplacian Eigenmaps (Belkin-Niyogi): the embedding y_i in R**k minimising sum_(ij) w_ij*\|\|y_i - y_j\|\|**2 subject to Y^T D Y = I (and orthogonality to 1) is given by the eigenvectors of L*y = lambda*D*y with the smallest nonzero eigenvalues, i.e. the first k nontrivial eigenvectors of L_rw
Hall Spectral Layout: placing vertices at (u_1(i), u_2(i)) minimises the weighted squared edge length sum w_ij*\|\|p_i - p_j\|\|**2 among orthonormal zero-mean layouts, with value lambda_1 + lambda_2
Euler Smoothing Step: the explicit iteration x <- (I - eps*L)*x is stable iff eps <= 2/lambda_max and its contraction factor on the complement of 1 is max(\|1 - eps*lambda_1\|, \|1 - eps*lambda_max\|), minimised at eps = 2/(lambda_1 + lambda_max) with value (kappa - 1)/(kappa + 1), kappa = lambda_max/lambda_1 (verified on P_10: measured 0.9510565 equals the prediction)
Consensus Dynamics: x' = -L*x converges to the average mean(x(0))*1 with \|\|x(t) - mean*1\|\| <= e**(-lambda_1*t)*\|\|x(0) - mean*1\|\|, equality for the Fiedler component, so the algebraic connectivity is the convergence rate of continuous-time consensus
Graph Fourier Transform And Automorphisms: for an automorphism P (permutation with P*L*P^T = L) the eigenspaces are P-invariant, f_hat transforms by the representation of P on the eigenspace, and eigenvalue multiplicities are forced by irreducible representations of the automorphism group (Petersen: S_5 gives multiplicities 1, 4, 5)

==================== FALLBACK AND APPROXIMATION METHODS: GRAPH SIGNAL TRANSFORMS ====================

Diagnosis: Choosing Between Exact And Approximate Graph Transforms:

Exact Dense Eigendecomposition Regime: a full symmetric eigendecomposition of the N x N Laplacian costs about (4/3 + 2)*N**3 flops with eigenvectors (tridiagonal reduction plus QR or divide and conquer), N**2 memory and each transform 2*N**2 flops; it is the right tool up to N of a few thousand when many signals share one graph and exact frequencies are needed
Decision Table By Task: full spectrum with many signals on a small graph -> dense eigh; a smooth filter h(L) applied to few signals on a large graph -> Chebyshev or Lanczos at O(K*\|E\|); the K smallest eigenpairs (bandlimited basis, embedding, clustering) -> Lanczos with restarts, LOBPCG or Chebyshev-filtered subspace iteration; sharp transition filters or ideal band-pass -> rational (shift-and-invert, contour, ARMA) or Jackson-damped Chebyshev; Tikhonov/diffusion denoising -> preconditioned CG on (I + alpha*L); repeated transforms with the same approximate basis -> Givens factorisation of the GFT
Diagnostic Features: smoothness of the kernel h on [0, lambda_max] sets Chebyshev degree (analytic: geometric; jump: O(1/delta)), spectral gap relative to lambda_max sets Lanczos and power-method speed (Kaniel-Paige parameter gamma = (lambda_1 - lambda_0)/(lambda_max - lambda_1), tiny for path-like graphs), the condition number kappa = (lambda_max + s)/(lambda_min + s) of shifted systems sets CG iterations, and eigenvalue multiplicities or clusters make individual eigenvectors ill-defined so only spectral projectors should be targeted
Unknown Spectral Support Failure: Chebyshev filtering needs an upper bound lambda_est >= lambda_max; an underestimate by 1 percent, 10 percent, 50 percent makes \|T_20(t)\| = cosh(20*arccosh(2*lambda_max/lambda_est - 1)) = 27.7, 2.44e5, 1.02e15 (computed), so spectral components above lambda_est are amplified catastrophically; a safe bound is min(2*d_max, max over edges (d_i + d_j), N) or a Lanczos estimate plus the final Ritz residual
Gibbs And Transition Width Failure: a polynomial approximant of an ideal low-pass has an overshoot of about 9 percent of the jump and needs degree of order 1/delta for transition width delta (fraction of the spectral interval); remedies are Jackson damping (width pi*sqrt(1 - y**2)/N, overshoot removed), a smooth transition kernel, or rational filters
Eigenvalue Clusters Failure: for a repeated or tightly clustered eigenvalue (symmetric graphs: hypercubes, Petersen with multiplicities 5 and 4) individual Ritz vectors converge arbitrarily slowly or in any basis of the cluster; use block methods with block size at least the multiplicity or target the spectral projector by a filter instead
Cospectral And Symmetric Graph Failure: Krylov methods started from a symmetry-invariant vector see only the quotient spectrum (single-vertex Krylov rank 3 of 10 on Petersen, 2 of 4 on K_4, 2 of 6 for the hub of a star), so start vectors must be random and complete orbits need several independent starts
Dynamic And Streaming Graphs: when edges change slowly use incremental updates of eigenpairs (secular equation, below) or warm-started iterative eigensolvers; for time-varying signals on a fixed graph use ARMA recursions with one iteration per sample
Pointers To Related Catalogue Entries: for generic Krylov and CG theory see Lanczos recurrence (LA) and CG and Lanczos (LA) in the derivatives registry, for Zolotarev, AAA and rational Krylov approximation see Rational Minimax, Chebyshev-Pade, CF and Zolotarev Approximation and AAA, Rational Krylov, Vector Fitting and Loewner Framework in the functional approximation catalogue, and for Chebyshev interpolation Lebesgue constants see the same catalogue (Lebesgue constant of Chebyshev points)

Chebyshev Filtering Without Eigendecomposition: Evaluation, Cost And Error Control:

Clenshaw Evaluation: for h(L)x ~ (c_0/2)*x + sum_(k=1..K) c_k*T_k(L~) x set b_(K+1) = b_(K+2) = 0 and b_k = c_k*x + 2*L~*b_(k+1) - b_(k+2) for k = K..1, then the result is (c_0/2)*x + L~*b_1 - b_2; it uses 2 working vectors instead of storing K vectors, K sparse products, matches the three-term forward recursion to 1e-10 (machine-checked K = 9), but cannot share the T_k(L~)x between many filters as the forward recursion does
Chebyshev Coefficients By Fast Cosine Transform: the M Gauss-Chebyshev samples h(lambda(cos(theta_j))) give all coefficients c_0..c_(M-1) by one DCT-II in O(M*log(M)); adaptive degree choice doubles M until the trailing coefficients fall below the tolerance (Chebfun-style chopping), and the aliasing law c_k^(M) = c_k + sum_(m>=1) (-1)**m*(c_(2*m*M-k) + c_(2*m*M+k)) bounds the error of the discrete coefficients
Chebyshev Interpolation Versus Truncation: interpolating at the M Chebyshev points costs the same as the quadrature coefficients and has Lebesgue constant (2/pi)*ln(M) + O(1); the series truncation has Lebesgue constant (4/pi**2)*ln(K) + O(1) and both are within a logarithmic factor of the minimax polynomial, so the Remez algorithm gains at most a factor O(ln K) in the degree-K error
Filter Bank Block Recursion: stacking s signals as a dense N x s matrix turns the recursion into sparse-dense products (SpMM) whose arithmetic intensity grows with s (the sparse matrix is read once per block), which matters because sparse products are memory-bound, and the recursion vectors are shared across all filters of a bank
Heat-Kernel Degree Rule: for e**(-t*L) the degree needed for tolerance eps is K ~ sqrt(2*a*ln(1/eps)) with a = t*lambda_max/2 once a >= 20 (the computed degrees for tail below 1e-10 are 8, 10, 12, 17, 23, 31, 47, 66 for a = 0.5, 1, 2, 5, 10, 20, 50, 100), so large diffusion times cost O(sqrt(t*lambda_max)) sparse products, compared with O(t*lambda_max) for explicit Euler stepping
Heat Kernel Via Time-Stepping Comparison: explicit Euler needs t*lambda_max/(stability limit 2) = a steps with first-order accuracy; Chebyshev reaches machine precision in about sqrt(a) steps, which is the optimal polynomial rate for a Laplacian spectrum (Chebyshev semi-iteration optimality)
Spectral Density And Counting By Kernel Polynomial Method: moments mu_k = tr(T_k(L~))/N are estimated by Hutchinson with R random Rademacher vectors, mu_k ~ (1/(R*N))*sum_r z_r^T T_k(L~) z_r at K*R sparse products, and the density is (1/(pi*sqrt(1 - y**2)))*sum_k g_k*mu_k*T_k(y) with Jackson factors g_k; it estimates the number of eigenvalues in an interval without any decomposition (spectrum slicing, filter design from the spectral measure)
Hutchinson Variance Law: for symmetric A and Rademacher z, E[z^T A z] = tr(A) and Var(z^T A z) = 2*(\|\|A\|\|_F**2 - sum_i A_ii**2) (verified exactly by enumerating all 256 sign vectors for an 8-vertex Laplacian), so the relative error of the trace estimate with R samples is about sqrt(2*(\|\|A\|\|_F**2 - sum A_ii**2)/R)/\|tr A\| and diagonal-dominant matrices have small variance
Distributed Chebyshev Filtering: each recursion step needs one exchange of the current vector between graph neighbours, so K rounds of communication with message size 1 per edge direction compute the filter on a network without central coordination; the vector values stay bounded because the Chebyshev polynomials are bounded by 1 on the spectrum
Accuracy Certificate: the computed filtered signal differs from the exact h(L)x by at most (sum_(k>K)\|c_k\|)*\|\|x\|\| plus rounding of the recursion, which stays small because the three-term recursion on a spectrum inside [-1, 1] has no exponential growth (unlike the underestimated lambda_max case above); verifying the tail bound requires evaluating a few more coefficients than used (checking c_(K+1..K+8) are below tolerance)

Krylov Methods For Graph Spectral Quantities:

Lanczos Residual Identity: with A*Q_m = Q_m*T_m + beta_m*q_(m+1)*e_m^T the Ritz pair (theta_i, y_i = Q_m*s_i) has residual norm \|\|A*y_i - theta_i*y_i\|\| = beta_m*\|e_m^T s_i\| exactly (machine-verified on a 40-vertex path for m = 6, 10, 14, extremal Ritz pairs), which is the stopping criterion of Lanczos eigensolvers without ever forming the residual vector
Weyl Residual Enclosure: some eigenvalue lambda of the symmetric matrix satisfies \|theta - lambda\| <= \|\|A*y - theta*y\|\| for a unit vector y and Rayleigh quotient theta (verified for every Ritz pair above), and the Kato-Temple refinement \|theta - lambda\| <= \|\|r\|\|**2/gap holds when the gap to the rest of the spectrum is known
Kaniel-Paige Convergence Bound: for the extreme eigenvector u_0 of lambda_0 the angle to the m-step Krylov space satisfies tan(angle(u_0, K_m)) <= tan(angle(u_0, v))/T_(m-1)(1 + 2*gamma), gamma = (lambda_1 - lambda_0)/(lambda_max - lambda_1), i.e. rate about exp(-2*(m-1)*sqrt(gamma)); verified on P_40 where gamma = 0.0015 (tangent 0.998, 0.704, 0.359 for m = 6, 10, 14 against bounds 2.58, 2.20, 1.77), showing why smallest Laplacian eigenpairs of path-like graphs converge slowly without shift-and-invert or preconditioning
Thick-Restart Lanczos: keep the k best Ritz vectors plus the residual direction when the basis reaches m vectors (Wu-Simon), which is mathematically equivalent to implicit restarting with exact shifts for symmetric matrices, bounds memory at m*N and retains the Krylov-subspace residual identity after each restart
Implicit Restart (ARPACK-Type): apply p = m - k shifted QR steps to T_m with the unwanted Ritz values as shifts, which filters the starting vector by the polynomial prod (A - mu_j) without extra products (Sorensen); the convergence test uses the residual identity and locking of converged vectors avoids reconvergence
Lanczos Loss Of Orthogonality: in floating point the Lanczos vectors lose orthogonality exactly when a Ritz pair converges (Paige), producing ghost copies of converged eigenvalues; machine run on P_20 without reorthogonalisation for 60 steps gives 3 copies of the largest Laplacian eigenvalue in the Ritz spectrum, cured by full, partial (Simon) or selective reorthogonalisation at O(N*m**2) or lower cost
Shift-And-Invert For Interior Or Smallest Eigenpairs: running Lanczos on (L - sigma*I)**(-1) maps lambda to 1/(lambda - sigma) and multiplies the Kaniel-Paige parameter by (lambda_max - sigma)/(lambda_0 - sigma) (exact algebra), a large factor when sigma is close to lambda_0; for the smallest Laplacian eigenpairs use sigma < 0 (L + \|sigma\|*I is positive definite) with one sparse Cholesky or preconditioned CG solve per Lanczos step, and deflate the known constant eigenvector of L
Rayleigh Quotient Iteration: x <- (L - theta*I)**(-1) x with theta = x^T L x normalised converges cubically for symmetric matrices: measured eigenvalue errors 6.6e-2, 1.4e-3, 1.3e-9, 1.3e-14 on a 12-vertex random graph (machine-verified), but converges to an unpredictable eigenpair and each step needs a shifted indefinite solve, so it serves as the final polishing step after Lanczos
Jacobi-Davidson For Interior Eigenpairs: solve the projected correction equation (I - u*u^T)*(L - theta*I)*(I - u*u^T)*t = -r approximately by a few preconditioned Krylov steps, expand the search space by t and extract Ritz pairs; exact solves reproduce the cubic convergence of Rayleigh quotient iteration, while solving only to a modest relative accuracy gives linear convergence with a rate set by that accuracy
LOBPCG: for the smallest eigenpairs of a symmetric (generalised) problem iterate x_(k+1) = Rayleigh-Ritz minimiser over span{x_k, T*r_k, x_(k-1)} per vector (a block version uses 3p basis vectors), with r_k = L*x_k - theta_k*x_k and T an approximate inverse (Jacobi, incomplete Cholesky, algebraic multigrid) (Knyazev 2001); machine run for the Fiedler pair of P_30 with Jacobi preconditioning and constant deflation gave eigenvalue errors 3.1e-3, 1.1e-7, 2.1e-15 after 10, 30, 60 iterations (single-vector variant), and cost per iteration is one product with L, one application of T and a 3p x 3p dense Rayleigh-Ritz
LOBPCG Practicalities: orthonormalise the 3p basis with SVQB or Cholesky-QR with a pivot-free fallback, apply soft locking of converged vectors, compute with the orthogonal complement of the known null vector 1 for the Laplacian, and the method is the default fast path in large-scale spectral embedding because only matrix-vector products and a preconditioner are needed
Chebyshev-Filtered Subspace Iteration (Zhou-Saad): damp the unwanted interval [a, b] above the wanted eigenvalues by a degree-m Chebyshev polynomial and Rayleigh-Ritz on the filtered block; the amplification of an eigenvalue lambda < a relative to the damped interval is T_m((b + a - 2*lambda)/(b - a)) = cosh(m*arccosh(t)) (computed: 37.6 for m = 10, lambda = 0.01 with [a, b] = [0.1, 2], 47.3 at lambda = 0, 320 for m = 20 and lambda = 0.05), with no inner products inside the filter so communication is minimal
Hochbruck-Lubich Exponential Krylov Bound: for a symmetric negative semidefinite matrix with spectrum in [-4*rho, 0], the m-step Lanczos approximation of e**(tau*A)*v has error at most 10*exp(-m**2/(5*rho*tau)) for sqrt(4*rho*tau) <= m <= 2*rho*tau and at most (10/(rho*tau))*exp(-rho*tau)*(e*rho*tau/m)**m for m >= 2*rho*tau (stated as recalled from the literature; used only as an a priori degree guide for heat kernels with A = -L, 4*rho = lambda_max)
Block Krylov For Many Signals: with s signals or an eigenvalue multiplicity up to s use block Lanczos with block size s, which shares matrix products (SpMM) and resolves multiplicities up to the block size, at the cost of s*m basis vectors of memory

Rational And Contour Methods For Sharp Spectral Filters:

Shift-And-Invert Filtering: apply sum_(j=1..q) r_j*(L - p_j*I)**(-1) x with poles p_j outside the spectrum; each term is one sparse solve (CG for real poles p_j < 0 with condition number (lambda_max + \|p_j\|)/\|p_j\|, MINRES or complex-shift Krylov otherwise), poles are independent so the q solves run in parallel, and complex poles occur in conjugate pairs so only q/2 complex solves are needed for a real kernel
Rational Versus Polynomial Degree: to approximate the ideal low-pass indicator (sign function) with gap delta around the cut-off, polynomials need degree O(1/delta) while Zolotarev optimal rational functions achieve error eps with degree O(log(1/delta)*log(1/eps)) (stated from approximation theory; see the Zolotarev entry of the functional approximation catalogue), so rational filters win by orders of magnitude at sharp transitions if solves are cheap
Cauchy Integral Contour Filter: h(L)x = (1/(2*pi*i))*integral over a contour Gamma of h(z)*(z*I - L)**(-1) x dz with h analytic inside Gamma, discretised by the trapezoid or midpoint rule with q nodes on a circle or a conformally mapped contour, converging geometrically in q for a fixed annulus of analyticity (Hale-Higham-Trefethen), each node one shifted sparse solve
FEAST Projector: for the eigenvalues of L inside a circle of centre 0 and radius r, the q-point midpoint rule on the circle gives the rational filter rho(lambda) = sum_j w_j/(z_j - lambda) = 1/(1 + (lambda/r)**q) exactly for centre 0 (machine-verified for q = 4, 8 at lambda = 0.5, 0.9, 2.0), approximately 1 inside (\|lambda\| < r) and about (r/\|lambda\|)**q outside; q = 4, 8, 16 give values at lambda = 1.1 of 0.4058, 0.3181, 0.1787 and at lambda = 2 of 0.0588, 0.0039, 1.5e-5
FEAST Iteration: apply rho(L) to a block of M0 >= number of wanted eigenvalues random vectors (q shifted solves per vector), Rayleigh-Ritz on the filtered block, repeat; convergence per iteration for an eigenvalue outside the contour is the ratio \|rho(lambda_out)/rho(lambda_in)\| ~ (r/\|lambda_out\|)**q, so increasing q or the gap to the contour gives fast linear convergence; for symmetric L half of the nodes suffice by conjugate symmetry
Eigenvalue Counting By Sylvester Inertia: the number of eigenvalues of L below sigma equals the number of negative pivots of the LDL^T factorisation of L - sigma*I (Sylvester law of inertia); exact rational check on the Petersen Laplacian (spectrum 0, 2**5, 5**4) found 1 negative pivot at sigma = 1/2, 6 at sigma = 5/2 and 9/2 (all of 0 and 2**5 below, 5**4 above) and 10 at sigma = 6 and 7 (an unpivoted factorisation fails with a zero pivot when sigma hits an eigenvalue such as 4 in this example, so pivoting or a perturbed shift is used in practice); used for spectrum slicing to split [0, lambda_max] into intervals with balanced eigenvalue counts for parallel eigensolvers
Rational Krylov And Pole Selection: for the heat or sign function the poles are chosen by Zolotarev, AAA or Pade-type constructions (see the functional approximation catalogue entries named above); for an unknown spectrum adaptive pole selection (rational Krylov with greedy poles at the largest residual) gives interpolatory approximations with error given by the Blaschke-product-type rational interpolation formula
Cayley Transform Filters: the Cayley map C(lambda) = (h*lambda - i)/(h*lambda + i) sends [0, infinity) to the unit circle arc through -1 and 1, so g(lambda) = c_0 + 2*Re(sum_j c_j*C(lambda)**j) is a real rational filter with a single complex pole pair at +-i/h that is evaluated by r shifted solves with the same operator (h*L + i*I)
Graph Heat Kernel By Scaling: e**(-t*L) = (e**(-(t/s)*L))**s for scaling parameter s keeps the Chebyshev degree for each factor small but multiplies the cost by s, so scaling gains nothing for sparse-vector applications compared with the direct degree rule above; use it only for dense matrix exponentials

Polynomial Approximation Of Ideal Graph Filters:

Exact Polynomial Realisation: every spectral filter h(L) equals a polynomial of degree at most (number of distinct eigenvalues) - 1 (Lagrange interpolation at the distinct eigenvalues, equivalently Cayley-Hamilton), so the Petersen graph with eigenvalues {0, 2, 5} needs only degree 2 and Q_d needs degree d for any kernel; the degree is high only for graphs with many distinct eigenvalues (generic graphs have N)
Spectrum-Adapted Design: when the eigenvalues are known approximately (from a Lanczos run or a spectral density estimate) a polynomial can be fitted to h on the actual eigenvalue set by weighted least squares or linear programming minimax, which needs fewer degrees than the interval-wide Chebyshev bound whenever the spectrum has gaps (Lanczos filtering implicitly performs this fit for the spectral measure of the input)
Step Function Coefficients: the Chebyshev coefficients of the indicator of [-1, y_0) satisfy \|c_k\| = (2/(pi*k))*\|sin(k*arccos(y_0))\| (for y_0 = 0 the product \|c_k\|*k equals 2/pi = 0.637 exactly for odd k, verified at k = 21, 41, 81, 161), so the sup error of the truncation does not decrease (Gibbs) and the L2 error decays only like K**(-1/2)
Smooth Transition Decay: replacing the jump by the Meyer transition cos(pi*nu(t)/2) over a width delta makes the kernel C**3 and the Chebyshev coefficients decay algebraically at least like k**(-4) (Chebyshev coefficients of a function with absolutely continuous derivatives up to order 3 and a bounded-variation fourth derivative are O(k**(-4))); measured on [-0.2, 0.2] the coefficient magnitudes were 1.0e-2, 7.4e-4, 5.8e-6, 2.4e-7, 9.0e-9 at k = 20, 40, 80, 160, 320 (local slopes between -3.8 and -7.0, about -4.7 over the last two octaves)
Degree Selection From Transition Width: with Jackson damping the effective cut-off blur in the angle variable is about pi*sqrt(1 - y**2)/N, so a required spectral transition width delta_lambda around cut-off lambda_c (y_c = 2*lambda_c/lambda_max - 1) needs N of order pi*lambda_max*sqrt(1 - y_c**2)/(2*delta_lambda), larger near the band centre and smaller near the spectrum ends
Ideal Filter Via Rational Alternative: for a transition width that makes the polynomial degree larger than the cost of a few shifted solves, use the Zolotarev or contour filters described above; the q = 8 midpoint contour filter 1/(1 + (lambda/r)**8) (exact closed form) is 0.9961 at lambda = 0.5*r and 0.0039 at lambda = 2*r, a transition from 1 to 0 within a factor two in lambda using eight shifted solves (four complex-conjugate pairs)

Randomized, Sketched And Nystrom Spectral Methods:

Randomized Range Finder For Spectral Embedding: for a symmetric graph matrix A (normalised adjacency, signed Laplacian) draw a Gaussian N x (k + p) test matrix Omega, form Y = (A*A^T)**q*A*Omega, orthonormalise to Q and take the Rayleigh-Ritz eigenpairs of Q^T A Q; cost 2*(q + 1)*(k + p) sparse products plus O(N*(k + p)**2), with oversampling p = 5 to 10 (Halko-Martinsson-Tropp)
Randomized Error Bounds: E\|\|A - Q*Q^T*A\|\|_F <= (1 + k/(p - 1))**(1/2)*(sum_(j>k) sigma_j**2)**(1/2) and E\|\|A - Q*Q^T*A\|\|_2 <= (1 + sqrt(k/(p - 1)))*sigma_(k+1) + (e*sqrt(k + p)/p)*(sum_(j>k) sigma_j**2)**(1/2) for q = 0; power iterations improve the spectral bound towards sigma_(k+1) through the exponent 1/(2*q + 1) (bounds recalled from the paper and checked by 150 trials on a 50 x 50 symmetric matrix with sigma_j = (1 + j)**(-1.5), k = p = 5: mean Frobenius error 0.1269 below the bound 0.1909, mean spectral error 0.0570 below the bound 0.3629, and with one power step (Y = A**3*Omega) the mean spectral error fell to 0.0334 against sigma_(k+1) = 0.0680)
Randomized Subspace Iteration Failure Modes: slowly decaying spectra (typical of graph Laplacian bottom spectra and of normalised adjacency near the bulk) give little gain without power steps, power iterations need reorthogonalisation between applications to avoid loss of small singular directions, and for the smallest Laplacian eigenpairs one applies the method to lambda_bound*I - L or to a filter instead
Johnson-Lindenstrauss Sketch Of Spectral Embeddings: projecting N points of dimension k onto s = O(log(N)/eps**2) random Gaussian or sign directions preserves all pairwise distances within a factor 1 +- eps with high probability; for the embedding Y = U_k*Lambda_k**(-1/2) (commute-time embedding) squared distances equal effective resistances (up to the volume factor), so a sketch with s = O(log N/eps**2) Laplacian solves approximates all resistances
Effective Resistances By Sketching (Spielman-Srivastava): R_e = \|\|C**(1/2)*B*L^+*(delta_i - delta_j)\|\|_2**2, so projecting the \|E\|-dimensional rows by a random sign matrix Q of s = O(log(N)/eps**2) rows and solving s Laplacian systems L*z = B^T*C**(1/2)*Q^T gives all R_e within 1 +- eps (nearly-linear time with a fast Laplacian solver)
Spectral Sparsification By Resistance Sampling: sample q edges with replacement with probabilities p_e proportional to w_e*R_e (these sum to N - 1 by Foster) and give each draw weight w_e/(q*p_e); q = O(N*log(N)/eps**2) draws give a graph with O(N log N/eps**2) edges satisfying (1 - eps)*x^T L x <= x^T L~ x <= (1 + eps)*x^T L x for all x (Spielman-Srivastava); the sparsifier is unbiased, E[L~] = L
Sparsifier Measurements On The Complete Graph: for K_30 all resistances equal 2/30 so sampling is uniform over the 435 edges; with q = 200, 800, 3200 draws (159, 368, 435 distinct edges kept of 435) the maximum relative eigenvalue error of the sparsifier was 0.831, 0.458, 0.170 against sqrt(N*ln(N)/q) = 0.714, 0.357, 0.179 (machine run, single seed), consistent with the 1/sqrt(q) scaling
Nystrom Approximation Of A PSD Kernel Or Affinity Matrix: choose m landmark indices, C = K(:, landmarks) (N x m), W = K(landmarks, landmarks), K~ = C*W^+*C^T; exact when rank(K) = rank(W) = m (verified: rank-3 Gram matrix with 4 landmarks reproduced to 1e-9), cost O(N*m) kernel evaluations and O(N*m**2 + m**3) flops
Nystrom Error Measurements: for the Gaussian affinity exp(-8*(x - y)**2) on 21 equispaced points the maximum entrywise error of the Nystrom approximation with m = 3, 5, 8 equispaced landmarks was 0.348, 0.0141, 1.16e-4 (computed), showing the spectral-decay-controlled geometric improvement
Nystrom Eigen-Extension: with W = U_W*Lambda_W*U_W^T the approximate eigenpairs of K are lambda~_i = (N/m)*lambda_i(W) and u~_i = sqrt(m/N)*C*u_i(W)/lambda_i(W) (Williams-Seeger, Nystrom extension), the out-of-sample extension of a spectral embedding evaluates a new point by the same formula with its kernel row
Normalised Cut With Nystrom (Fowlkes-Belongie-Chung-Malik): estimate degrees from only the N x m block, d~ = C*(W^+*(C^T*1)), normalise, orthogonalise the approximate eigenvectors with one small m x m eigenproblem, and cluster; it avoids forming the N x N affinity matrix
Landmark Selection: uniform sampling is the default, ridge leverage score sampling (m = O(d_eff(lambda)*log N) landmarks, d_eff = tr(K*(K + lambda*I)**(-1))) gives relative-error guarantees, greedy pivoted Cholesky (partial Cholesky with diagonal pivoting) gives a deterministic landmark set with residual trace as the error measure
Nystrom Failure Modes: W close to singular makes W^+ amplify noise (truncate eigenvalues below a tolerance or regularise with W + mu*I), uniform landmarks miss small isolated clusters, and the approximation K~ <= K in the Loewner order is not a graph Laplacian (rows do not sum to zero) so Laplacian properties must be restored by renormalisation
Sketch-And-Solve For Laplacian Filtering: when N is too large to store a Krylov basis use a randomized sketch Omega^T*h(L)*Omega of the filter's action on s = O(k) random vectors to estimate its dominant spectral projections, together with Hutchinson estimates for traces such as tr(h(L))

Fast Approximate Graph Fourier Transforms By Givens And Jacobi Factorisation:

Givens Count Of An Exact Transform: every orthogonal N x N matrix is a product of at most N*(N - 1)/2 Givens rotations and a diagonal sign matrix (QR by Givens), no saving over a dense matrix; the Walsh-Hadamard (hypercube) GFT of size 2**d is exactly d*2**(d-1) = (N/2)*log2(N) butterfly Givens factors (each butterfly [[c, s], [s, -c]] with c = s = 1/sqrt(2) is a rotation times a sign flip; verified for d = 3), which is the structure fast GFTs imitate
Approximate Fast GFT (Le Magoarou-Gribonval): approximate the Laplacian eigenbasis by U ~ S_1*S_2*...*S_J with J Givens rotations S_j chosen greedily (a modified Jacobi eigenvalue algorithm that diagonalises L approximately), so that applying the transform costs 6*J flops (4 multiplications and 2 additions per rotation) and storage is 3*J numbers (two indices and an angle), compared with 2*N**2; with J of order N*log(N) the cost is that of an FFT
Jacobi Rotation Off-Norm Identity: a Jacobi rotation annihilating the (p, q) entry changes the sum of squared off-diagonal entries by exactly off(A')**2 = off(A)**2 - 2*a_pq**2 (machine-verified over 40 greedy rotations on a 9-vertex Laplacian)
Greedy Pivot Contraction: choosing the largest off-diagonal entry gives a_pq**2 >= off(A)**2/(N*(N - 1)), so off(A')**2 <= (1 - 2/(N*(N - 1)))*off(A)**2 per rotation (verified every step), hence about N*(N - 1)*ln(off_0/eps) rotations suffice for off-diagonal norm eps, and cyclic Jacobi sweeps converge quadratically asymptotically (off-norms 6.2, 2.4, 0.19, 1.1e-3, 7.9e-8, 1.8e-15 over the first six sweeps for a 10-vertex Laplacian)
Approximation Quality Of The Fast GFT: the quantity to control is the residual off-diagonal norm of S^T L S (and the relative error of the Dirichlet energies), and the factorised transform is orthogonal exactly (a product of rotations), so Parseval holds for the approximation even though the basis is not an eigenbasis; the frequency ordering is assigned by the diagonal entries of S^T L S
Treelet And Hierarchical Jacobi Transforms: the treelet transform applies Jacobi rotations hierarchically to the most correlated pair of variables to build a multiresolution orthonormal basis with a tree structure, a data-adaptive cousin of the greedy Givens factorisation
Truncated Eigenbasis As An Alternative: the K lowest eigenvectors (a bandlimited basis) computed by Lanczos or LOBPCG give a transform of cost 2*N*K and storage N*K, exact on K-bandlimited signals, which is the correct choice when the target space is bandlimited rather than the full spectrum
Butterfly And Hierarchical Factorisations: for graphs with geometric or hierarchical structure (path, grid, torus, tree) the exact GFT factors into O(N log N) operations (DCT, DFT, Haar), and general graphs can be partitioned recursively so that cross-partition coupling is low rank (hierarchical matrices), which is a route to approximate fast GFTs beyond the Givens construction

Spectral Clustering With Power Methods And Guarantees:

Power Iteration Clustering (Lin-Cohen): iterate v_(t+1) = P*v_t/\|\|P*v_t\|\|_1 with P = D**(-1)*A and stop early when the acceleration \|\|delta_t - delta_(t-1)\|\|_max < eps/N, delta_t = v_t - v_(t-1), then run k-means on the one-dimensional entries; early stopping exploits that cluster-wise averaging happens at the fast rates of the small eigenvalue ratios before collapse onto the stationary vector, giving a pseudo-eigenvector at O(\|E\|) per iteration
Power Method Rate: for M = lambda_bound*I - L restricted to the complement of 1 the iterate converges to the Fiedler vector with angle tangent shrinking by the factor (lambda_bound - lambda_2)/(lambda_bound - lambda_1) per iteration (observed error ratio 0.9891 after 80 iterations against the predicted asymptotic 0.9847 on a 14-vertex random graph), so it is only competitive when the gap lambda_2 - lambda_1 is a large fraction of lambda_bound
Orthogonal (Subspace) Iteration: block power iteration with QR re-orthonormalisation converges at the rate (\|mu_(k+1)\|/\|mu_k\|)**t for the dominant k-dimensional invariant subspace; polynomial acceleration (Chebyshev filter) improves the exponent to the Chebyshev rate and Krylov or LOBPCG improves it further
Shi-Malik Normalised Cut Relaxation: minimising the normalised cut relaxes to the generalised eigenproblem L*x = lambda*D*x, solved through L_sym or L_rw for the second eigenvector; the relaxation value lambda_1(L_sym) lower-bounds twice the optimal conductance by the Cheeger inequality
Sweep Cut Guarantee: ordering vertices by the entries of D**(-1/2)*v_1 (v_1 the Fiedler vector of L_sym) and taking the best prefix cut gives conductance at most sqrt(2*lambda_1) (Cheeger's proof is constructive; machine-verified on 25 random graphs)
Higher-Order Cheeger Inequality: for k-way partitions with k-way expansion rho(k) one has lambda_k/2 <= rho(k) <= O(k**2)*sqrt(lambda_k) (Lee-Oveis Gharan-Trevisan, later improved in the k-dependence), which justifies embedding with k eigenvectors and k-means rounding
Davis-Kahan Stability Of The Spectral Embedding: for the invariant subspace of a symmetric matrix perturbed by E, \|\|sin Theta\|\|_2 <= \|\|E\|\|_2/delta with delta the separation between the target eigenvalues of the perturbed matrix and the rest of the spectrum of the original (verified for the Fiedler vector under 20 random single-edge perturbations); small cluster gaps therefore amplify noise in the embedding
Spectral Clustering Normalisation Failure: with strongly varying degrees the unnormalised Laplacian eigenvectors localise on low-degree vertices, whereas L_rw or L_sym eigenvectors follow the cut structure; eigenvalue multiplicities larger than one make the embedding rotation-ambiguous (cluster by the projector, not the vectors)

Coarsening, Sparsification And Multilevel Methods With Spectral Guarantees:

Kron Reduction As Exact Coarsening: eliminating a vertex set R yields the Schur-complement Laplacian L_S on the kept set with identical effective resistances between kept vertices (machine-verified on Petersen) and ordered eigenvalues sandwiched lambda_k(L) <= lambda_k(L_S) <= lambda_k(L_SS), at the price of fill-in (the eliminated vertex's neighbourhood becomes a clique)
Restricted Spectral Approximation (Loukas): a coarsening with lifted coarse Laplacian L_c is a (k, eps) restricted spectral approximation when (1 - eps)*x^T L x <= x^T L_c x <= (1 + eps)*x^T L x for all x in the span of the first k eigenvectors, the criterion against which contraction heuristics (heavy edge, local variation) are measured (definition recalled from Loukas, graph reduction with spectral and cut guarantees)
Coarsening And Principal Eigenspaces (Loukas-Vandergheynst): conditions are given under which the principal eigenvalues and eigenspaces of the coarsened and original Laplacians are close, with dependence on the degree and eigenvalue distributions and on the ratio of coarsened to original size; for spectral clustering coarse eigenvectors then yield good assignments without refinement (abstract of arXiv 1802.07510)
Heavy-Edge Matching And Algebraic Distance: contract edges of largest normalised weight (w_ij/sqrt(d_i*d_j)) or smallest algebraic distance (differences of a few relaxed smooth vectors) to build a multilevel hierarchy, each level halving the vertex count at O(\|E\|) cost, as in Graclus and multilevel eigensolvers
Algebraic Multigrid As Fast Solver And Preconditioner: smoothed-aggregation or Lean AMG hierarchies give near-linear solves for Laplacians of mesh-like graphs and strong preconditioners for general graphs, with the constant vector kept exactly in the coarse space so L*x = b (b perpendicular to 1) is solved consistently
Approximate Cholesky For Laplacians (Kyng-Sachdeva): eliminate vertices in random order and replace each eliminated star by a sampled sparse approximation of its clique (the Schur complement), obtaining a sparse factor C with C*C^T spectrally close to L at O(\|E\| log**c N) cost; as a preconditioner it gives O(log(1/eps)) conjugate-gradient iterations (complexity statements as recalled from the literature)
Near-Linear Laplacian Solvers: Spielman-Teng and Koutis-Miller-Peng solvers solve L*x = b to relative error eps in time O(\|E\|*polylog(N)*log(1/eps)); the practical tools are the preconditioned CG methods above, with the effective-resistance sparsifier as the theoretical engine

Sparse Approximate Inverses And Preconditioning For Regularised Graph Systems:

Systems To Solve: Tikhonov, heat-implicit and PPR filters need (I + alpha*L)*x = y, shifted systems need (L + sigma*I)*x = y, and consistent Laplacian systems L*x = b with b perpendicular to 1 are solved by CG started from x_0 perpendicular to 1; the effective condition number is lambda_max/lambda_1 on the complement, so iterations scale like sqrt(lambda_max/lambda_1) (long paths and grids are slow)
SPAI (Grote-Huckle): the sparse approximate inverse M minimises \|\|A*M - I\|\|_F over a prescribed sparsity pattern, which decouples into N independent least-squares problems min \|\|A*m_j - e_j\|\|_2 over the pattern J_j of column j (small dense QR per column, embarrassingly parallel); the exact inverse is recovered with the full pattern and the pattern can be grown adaptively by residual
FSAI (Kolotilina-Yeremin): for SPD A and a lower-triangular pattern P_i per row, the factored inverse G with row g_i = A[P_i, P_i]**(-1)*e_i/sqrt(e_i^T A[P_i, P_i]**(-1) e_i) satisfies (G*A*G^T)_ii = 1 for all i (verified), minimises the Kaporin condition-number measure over the pattern, and is applied as the symmetric preconditioner G^T*G (two sparse triangular products)
FSAI Measurements: for A = I + 5*L(P_30) with kappa = 20.945 the FSAI preconditioner with lower bandwidth 1, 2, 4, 8 gave condition numbers 6.201, 3.279, 1.677, 1.092 (machine run)
AINV And Incomplete Factorisations: biconjugation (Benzi-Tuma AINV) builds A^(-1) ~ Z*D**(-1)*Z^T with dropping, and IC(0) (incomplete Cholesky with the pattern of A) is the standard cheap SPD preconditioner; for M-matrices such as I + alpha*L the incomplete factorisation exists for every pattern (Meijerink-van der Vorst)
Preconditioned CG Law: the error bound 2*((sqrt(kappa_M) - 1)/(sqrt(kappa_M) + 1))**t with kappa_M = kappa(M^(-1)*A) governs the preconditioned iteration; the CG bound was verified in the filtering part for kappa = 20.95
Polynomial Preconditioners: truncated Neumann or Chebyshev polynomials of A in the preconditioner need only sparse products and no triangular solves, which suits GPUs and reduces synchronisation, although the total number of matrix products is not reduced beyond that of Chebyshev semi-iteration
Matrix-Free Alternative For Tikhonov: the Tikhonov kernel 1/(1 + alpha*lambda) has its pole at -1/alpha, Bernstein ellipse parameter rho ~ 1 + 2/sqrt(alpha*lambda_max), hence Chebyshev degree about (1/2)*sqrt(alpha*lambda_max)*ln(1/eps) (computed K = 46, 92, 184 for tail below 1e-8 at alpha*lambda_max = 25, 100, 400 against the formula 46.1, 92.1, 184.2), the same order as the sqrt(kappa) CG iteration count but a fixed linear operator whose recursion can be shared by many right-hand sides

Certification, Dynamic Updates And Error Control:

Eigenpair Residual Certificate: for a unit vector y with Rayleigh quotient theta the interval [theta - \|\|r\|\|, theta + \|\|r\|\|] contains an eigenvalue and for an isolated eigenvalue with gap g the vector error satisfies sin(angle) <= \|\|r\|\|/g (Davis-Kahan); combine with Sylvester inertia counts to ensure that no eigenvalue was missed between computed Ritz values
Inertia Certificate For Eigenvalue Counts: counting negative pivots of the LDL^T factorisation of L - sigma*I at the interval endpoints a and b certifies the number of eigenvalues in [a, b) exactly in exact or interval arithmetic, detecting skipped eigenpairs (including multiplicities) that residual tests cannot see
Positive Semidefiniteness Certificate: L - lambda*(I - J/N) is positive semidefinite iff lambda <= lambda_1 (connected graph), so a Cholesky factorisation of L - (lambda - margin)*(I - J/N) + (small shift to the null direction) certifies a lower bound on the algebraic connectivity, whereas any Rayleigh quotient on 1-perpendicular vectors certifies an upper bound
Two-Method Comparison: compare the Chebyshev degree-K result with degree 2*K or with the Lanczos result; agreement to the tolerance with independent error mechanisms (polynomial tail versus Krylov quasi-optimality, factor 2) is strong evidence, and disagreement signals an underestimated lambda_max or a non-resolved spectrum
Residual And Backward Error For Linear Solves: the residual \|\|(I + alpha*L)*x - y\|\| / (\|\|I + alpha*L\|\|*\|\|x\|\| + \|\|y\|\|) is a backward error of the computed Tikhonov solution, and the forward error is bounded by the condition number kappa = 1 + alpha*lambda_max times that backward error
Rank-One Eigenupdate Secular Equation: adding an edge with weight w (L' = L + w*b*b^T, b = delta_i - delta_j, b_hat = U^T b) the new eigenvalues mu are the roots of 1 + w*sum_k b_hat_k**2/(lambda_k - mu) = 0, one in each interval between consecutive eigenvalues with b_hat_k nonzero (interlacing, verified for 30 insertions), found by safeguarded Newton or bisection in O(N) per root; the secular function at the seven new eigenvalues of a random 8-vertex test was below 1.2e-12 in absolute value
Dynamic Eigenvector Updates: the updated eigenvectors are u'_k proportional to U*(Lambda - mu_k*I)**(-1)*b_hat, numerically orthogonal only if the Gu-Eisenstat recomputation of b_hat is used; all new eigenvalues cost O(N**2) and a set of k new eigenvectors O(N**2*k), whereas forming all N vectors is a dense O(N**3) product (O(N**2*log N) with fast multipole techniques), so updating eigenvalues or a bandlimited subset is the cheap case
Backward Stability Of The GFT: the orthogonal eigenbasis computed by a backward-stable eigensolver satisfies \|\|U^T U - I\|\| = O(eps_machine) and \|\|L - U*Lambda*U^T\|\| = O(eps_machine*\|\|L\|\|), so GFT, filtering and inverse GFT are backward stable in the 2-norm, except near eigenvalue clusters where individual eigenvectors are ill-conditioned (error \|\|E\|\|/gap) while the cluster projector remains accurate
Interval Enclosures: rigorous enclosures of the spectrum of an integer or rational graph matrix follow from exact char-polynomial coefficients (Faddeev-LeVerrier in exact arithmetic) combined with Sturm sequences or Descartes isolation, as used here for the verified spectra tables; floating enclosures use verified eigenvalue bounds (Gershgorin discs of an approximately diagonalised matrix with a rigorous bound for the transformation)
Pointer To Functional Approximation: polynomial, rational, exponential-sum and kernel approximants of a filter response h (Chebyshev-Pade, Zolotarev, AAA, sinc and exponential sums, radial basis functions) are catalogued in the functional approximation catalogue; this part uses them as the spectral kernels h of graph filters without restating them

