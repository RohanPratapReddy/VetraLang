Scope: Discrete geometry, matroids and combinatorial topology: lattice points (Pick, Ehrhart, h*-vectors, Minkowski, Blichfeldt, Gauss circle, Frobenius coins), convex polytopes (faces, Euler relation, f-vectors, Platonic/Archimedean/Catalan/regular-polytope data, Dehn-Sommerville, Upper and Lower Bound Theorems, cyclic polytopes, Gale diagrams, zonotopes, permutahedra, associahedra, polytope counts), Helly/Caratheodory/Radon/Tverberg/Caratheodory-type theorems, tilings, packings and coverings (Kepler, Thue, kissing numbers, lattices, wallpaper and frieze groups, Penrose and aperiodic tilings), hyperplane and line arrangements (region counts, characteristic polynomials, Zaslavsky, Orlik-Solomon), Voronoi and Delaunay structures, triangulations and geometric graphs (crossing number, Szemeredi-Trotter, Erdos distinct distances, Sylvester-Gallai, happy ending, art gallery), simplicial and cell complexes (Euler characteristic, Betti numbers, homology of surfaces and small complexes, nerve lemma, Sperner, Borsuk-Ulam, Kneser), matroids (axioms, cryptomorphisms, rank, circuits, closure, duality, minors, representability, greedy, intersection and union, Tutte polynomial, counts, named matroids), oriented matroids and chirotopes, and a final part on fallback and approximation methods for geometry that cannot be computed exactly (robust predicates, exact geometric computation, randomized incremental construction, epsilon-nets, coresets, approximate nearest neighbour, volume and Ehrhart estimation).

==================== LATTICE POINTS: PICK, EHRHART AND GEOMETRY OF NUMBERS ====================

Pick Theorem And Planar Lattice Polygons:
Pick Theorem: a simple polygon with integer vertices has area A = I + B/2 - 1 (I interior and B boundary lattice points)
Pick Boundary Count: B = sum over edges of gcd(abs(dx),abs(dy)) for a lattice polygon
Pick Converse Failure: Pick formula needs a simple lattice polygon; it fails for self-intersecting polygons and has no analogue for the same form in 3D (Reeve tetrahedra)
Pick Via Euler: triangulate into unimodular triangles of area 1/2; T = 2I + B - 2 triangles, giving Pick from V - E + F = 2
Pick Unimodular Triangle: a lattice triangle has area exactly 1/2 iff it contains no lattice point other than its vertices
Pick Equation Count: lattice polygon of area A has 2A = 2I + B - 2 (twice-area is an integer)
Reeve Tetrahedron: T_r with vertices (0,0,0),(1,0,0),(0,1,0),(1,1,r) has volume r/6 and only four lattice points for every r >= 1
Reeve Counterexample Consequence: volume is not determined by I and B in dimension 3; Ehrhart needs the full polynomial L(t)
Lattice Polygon Area Formula: shoelace A = (1/2)*abs(sum_(i) (x_i*y_(i+1) - x_(i+1)*y_i)) is an integer multiple of 1/2 for lattice vertices
Lattice Width Of A Polygon: width_Z(P) = min over primitive integer u of (max_P u.x - min_P u.x); interior-point-free convex lattice bodies have bounded width (flatness)
Polygon Lattice Equivalence: lattice polygons are equivalent under unimodular affine maps GL_2(Z) x Z**2; 16 equivalence classes of reflexive polygons (exactly one interior point)
Reflexive Polygon Boundary Law: for a reflexive polygon B + B* = 12 where B* is the boundary count of the polar polygon (12-theorem)
Jarnik Arc: strictly convex lattice curve of length L contains at most about 3*(2*pi)**(-1/3) * L**(2/3) lattice points (Jarnik 1926)
Lagarias-Ziegler Finiteness: lattice d-polytopes with k >= 1 interior points form finitely many unimodular equivalence classes
Ehrhart Theory Core:
Lattice Point Enumerator: for a lattice polytope P in R**d, L_P(t) = #(t*P intersect Z**d) for integer t >= 1
Ehrhart Theorem: for a lattice polytope P of dimension d, L_P(t) is a polynomial in t of degree d
Ehrhart Leading Coefficient: coefficient of t**d in L_P is the normalized relative volume vol_d(P)
Ehrhart Second Coefficient: coefficient of t**(d-1) is half the sum of the relative normalized volumes of the facets (boundary lattice measure over 2)
Ehrhart Constant Term: L_P(0) = 1 (Euler characteristic of the polytope)
Ehrhart Quasi-Polynomial: for a rational polytope with denominator D, L_P(t) is a quasi-polynomial of period dividing D with constant leading coefficient
Ehrhart Period Collapse Example: a rational polytope can have period smaller than the denominator of its vertices (period collapse) but never larger than the lcm of denominators
Ehrhart Reciprocity: for a lattice polytope P, L_P(-t) = (-1)**d * #(t*interior(P) intersect Z**d) for integer t >= 1
Ehrhart Series: Ehr_P(z) = sum_(t>=0) L_P(t)*z**t = h*(z)/(1 - z)**(d+1) with h*(z) a polynomial of degree at most d
Ehrhart h-star Vector: h*_0 = 1, h*_1 = #(P intersect Z**d) - d - 1, and the entries are nonnegative integers (Stanley)
Ehrhart h-star Sum: h*(1) = sum_i h*_i = d! * vol_d(P) (normalized volume)
Ehrhart h-star Degree: deg h* = d + 1 - (smallest integer t >= 1 with interior(t*P) containing a lattice point) (Stanley reciprocity)
Ehrhart h-star Last Entry: h*_d = # interior lattice points of P
Ehrhart h-star From Counts: h*(z) = (1 - z)**(d+1) * sum_(t>=0) L_P(t) z**t, i.e. h*_k = sum_(j=0..k) (-1)**(k-j) * C(d+1,k-j) * L_P(j)
Ehrhart Inversion: L_P(t) = sum_(k=0..d) h*_k * C(t + d - k, d)
Ehrhart Unimodular Simplex: standard simplex Delta_d = conv(0,e_1..e_d): L(t) = C(t+d,d), h*(z) = 1
Ehrhart Unit Cube: [0,1]**d has L(t) = (t+1)**d and h*(z) = Eulerian polynomial A_d(z) = sum_(k) A(d,k) z**k (number of permutations of d with k descents)
Ehrhart Cross-Polytope: conv(+-e_i) in R**d has h*(z) = (1 + z)**d, L(t) = sum_(k=0..d) 2**k * C(d,k) * C(t,k)
Ehrhart Product Law: L_(P x Q)(t) = L_P(t) * L_Q(t) and h* of a product follows from multiplying the Ehrhart series
Ehrhart Free Sum Law: for lattice polytopes P and Q with the origin as relative interior lattice point, h*_(P (+) Q)(z) = h*_P(z) * h*_Q(z)
Ehrhart Pyramid Law: for a lattice pyramid over P, the h*-vector of the pyramid equals that of the base P
Ehrhart Dilate Law: L_(mP)(t) = L_P(m*t)
Ehrhart Unimodular Invariance: L_P is invariant under unimodular affine maps and under lattice translations
Ehrhart Dimension Two: L_P(t) = A*t**2 + (B/2)*t + 1 with A the area and B the boundary lattice count (equivalent to Pick)
Ehrhart Dimension Three: L_P(t) = V*t**3 + (S/2)*t**2 + c_1*t + 1 with V volume, S half-sum of normalized facet areas, c_1 undetermined by V and S
Ehrhart Gorenstein Criterion: h* is symmetric (h*_i = h*_(d-s-i)) iff P is Gorenstein of index s (reflexive when s = 0 after translation) (Stanley, Hibi)
Reflexive Polytope Counts: number of reflexive polytopes up to unimodular equivalence by dimension d=1..4: 1, 16, 4319, 473800776
Ehrhart IDP Property: P has the integer decomposition property if every lattice point of t*P is a sum of t lattice points of P; implies normal semigroup algebra
Ehrhart Normality Chain: unimodular triangulation => IDP (normal) => Cohen-Macaulay semigroup ring; converses fail in dimension >= 5
Ehrhart Non-Negativity Of L Coefficients: coefficients of L_P need not be nonnegative for d >= 3 (Reeve tetrahedron r >= 13 has negative t-coefficient)
Ehrhart Reeve Polynomial: L_(T_r)(t) = (r/6)*t**3 + t**2 + (2 - r/6)*t + 1
Ehrhart Triangle: triangle conv((0,0),(a,0),(0,b)) with a,b integers has L(t) = a*b*t**2/2 + (a + b + gcd(a,b))*t/2 + 1
Ehrhart Simplex Of Lattice Volume: a lattice d-simplex with normalized volume m has h*(1) = m and h*_i in {0..m}
Ehrhart Stapledon Inequalities: h*_(d) + h*_(d-1) + ... + h*_(d-i) <= h*_1 + ... + h*_(i+1) for 0 <= i <= floor((d-1)/2)
Ehrhart Mixed Version: the lattice-point count of t_1*P_1 + ... + t_k*P_k is a polynomial in t_1..t_k of total degree d (Bernstein-Kushnirenko)
Ehrhart Weighted Version: sum over lattice points of t*P of a polynomial f of degree m is a polynomial of degree d + m in t (Euler-Maclaurin for polytopes)
Brion Theorem: sum_(x in P cap Z**d) exp(<x,xi>) = sum over vertices v of exp(<v,xi>) * (cone generating function of the tangent cone at v), as rational functions
Barvinok Algorithm: counts lattice points of a rational polytope in fixed dimension in polynomial time by signed decomposition of cones into unimodular cones
Barvinok Cost: time polynomial in the input size for fixed d; the number of signed unimodular cones is O(n**(d))*(log D)**d
Ehrhart Computation By Interpolation: L_P is determined by L_P(1..d) (d values besides L(0)=1) via Newton forward-difference interpolation
Ehrhart Coefficient Formula Via Todd: L_P(t) = sum over faces F of P of vol(F)*t**dim(F) * (Todd/Euler-Maclaurin angle weights) (Berline-Vergne local formula)
Ehrhart Faces Weights: Berline-Vergne local formula gives L_P(t) = sum_(F) alpha(F,P)*vol(F)*t**dim F with rational angle-like weights alpha invariant under symmetries and additive under tilings
McMullen Local Formula: weights depend only on the tangent cone of each face; they exist, are not unique in general for d >= 4 beyond the Berline-Vergne choice
Ehrhart Ring: the Ehrhart ring of an IDP polytope is the normal affine semigroup ring k[C_P cap Z**(d+1)] with Hilbert series Ehr_P(z)
Gauss Circle And Lattice Counts In Balls:
Gauss Circle Problem: N(r) = #{(x,y) in Z**2 : x**2 + y**2 <= r**2} = pi*r**2 + E(r)
Gauss Circle Error Bounds: E(r) = O(r**(2/3)) (Sierpinski, van der Corput); best known exponent about r**(131/208) (Huxley 2003)
Sum Of Two Squares Count: r_2(n) = 4*(d_1(n) - d_3(n)) with d_j(n) the number of divisors congruent to j mod 4 (Jacobi)
Sum Of Four Squares Count: r_4(n) = 8*sum_(d | n, 4 not dividing d) d (Jacobi)
Sum Of Two Squares Mean: sum_(n<=x) r_2(n) = pi*x + O(x**(1/3)) and the average of r_2(n) is pi
Dirichlet Divisor Problem: D(x) = sum_(n<=x) d(n) = x*log x + (2*gamma - 1)*x + Delta(x), Delta(x) = O(x**(131/416)) (Huxley), conjecture O(x**(1/4+eps))
Lattice Points In A Ball: number of Z**d points in a radius-r ball is vol(B_d)*r**d + O(r**(d-2)) for d >= 5, and is O(r**(d-2)) tight for d >= 5; d=3 error O(r**(21/16)) (Heath-Brown), d=4 error O(r**2 log r)
Minkowski Convex Body Theorem: a convex body K in R**d symmetric about the origin with vol(K) > 2**d contains a nonzero lattice point of Z**d; compact K needs vol(K) >= 2**d
Minkowski Lattice Version: for a lattice Lambda of determinant det(Lambda), symmetric convex K with vol(K) > 2**d * det(Lambda) contains a nonzero point of Lambda
Minkowski Second Theorem: successive minima lambda_1 <= ... <= lambda_d of K with respect to Lambda satisfy (2**d / d!) * det(Lambda) <= lambda_1*...*lambda_d * vol(K) <= 2**d * det(Lambda)
Minkowski Linear Forms: |L_i(x)| <= c_i, with prod c_i >= abs(det A), has a nonzero integer solution x for a real matrix A
Minkowski Dirichlet Approximation: for real alpha and N >= 1 there are integers p, q with 1 <= q <= N and abs(q*alpha - p) < 1/N
Minkowski Hermite Constant: gamma_d = sup over lattices (lambda_1(Lambda)**2 / det(Lambda)**(2/d)); gamma_d <= 4/pi * Gamma(2 + d/2)**(2/d) (Minkowski)
Hermite Constants Known: gamma_1 = 1, gamma_2**2 = 4/3, gamma_3**3 = 2, gamma_4**4 = 4, gamma_5**5 = 8, gamma_6**6 = 64/3, gamma_7**7 = 64, gamma_8 = 2, gamma_24 = 4 (Korkine-Zolotarev, Blichfeldt, Cohn-Kumar)
Blichfeldt Theorem: a measurable set S in R**d with vol(S) > 1 contains two distinct points whose difference is in Z**d; more generally vol(S) > m gives m+1 points with pairwise integer differences
Van Der Corput Convex Set Version: a convex body symmetric about the origin with volume > m*2**d contains at least m pairs +-x of nonzero lattice points
Flatness Dimension Two: planar convex lattice-free bodies have lattice width at most 1 + 2/sqrt(3) = 2.1547 (Hurkens)
Lenstra Algorithm: integer programming in fixed dimension is polynomial time via LLL basis reduction and flatness (Lenstra 1983)
Frobenius Coin Problem:
Frobenius Number Definition: g(a_1..a_n) is the largest integer not representable as a nonnegative integer combination of coprime a_i
Frobenius Two Generators: g(a,b) = a*b - a - b for coprime a,b, and exactly (a-1)(b-1)/2 positive integers are not representable
Frobenius Three Generators: no closed polynomial formula; Selmer-Beyer and Rodseth give continued-fraction algorithms (Euclid-like) in time O(log a_1)
Frobenius Sylvester Genus: number of gaps of a numerical semigroup S = <a,b> is (a-1)(b-1)/2 and g = 2*(genus) - 1 for symmetric semigroups
Frobenius Arithmetic Progression: g(a, a+d, ..., a+s*d) = (floor((a-2)/s) + 1)*a + (d-1)*(a-1) - 1 (Roberts) for gcd(a,d)=1
Frobenius Bound: g(a_1<...<a_n) <= (a_1 - 1)*(a_n - 1) - 1 (Schur) and g <= 2*a_(n-1)*floor(a_n/n) - a_n (Erdos-Graham)
Frobenius Aliasing With Ehrhart: the count of representations of m by (a_1..a_n) is a quasi-polynomial of degree n-1 in m, with leading term m**(n-1)/((n-1)!*prod a_i) (Popoviciu for n=2)
Popoviciu Formula: number of solutions of a*x + b*y = m in nonnegative integers is m/(a*b) - {b**(-1)*m/a} - {a**(-1)*m/b} + 1 with {.} fractional part, inverses mod a and mod b
Frobenius NP Hardness: computing g(a_1..a_n) is NP-hard for variable n (Ramirez-Alfonsin), polynomial for fixed n (Kannan, Barvinok-Woods)
Flatness Theorem: a convex body K in R**d with no interior lattice point has lattice width at most f(d); f(d) = Omega(d) and f(d) = O(d*log(d)**8) (Reis-Rothvoss), earlier O(d**(4/3)*polylog d)
Ehrhart Hibi Inequality: if h*_d > 0 then h*_1 <= h*_i for 2 <= i <= d-1 (Hibi lower bound theorem)
Ehrhart Stanley Inequality: with s = deg h*, h*_0 + h*_1 + ... + h*_i <= h*_s + h*_(s-1) + ... + h*_(s-i) for 0 <= i <= floor(s/2)
Ehrhart Reflexive Palindromy: P (translated to have the origin interior) is reflexive iff h*_i = h*_(d-i) for all i, and then L_P(t-1) = (-1)**d * L_P(-t)
Polygon Lattice Class Counts: lattice polygons with exactly one interior lattice point form 16 unimodular classes (the reflexive polygons), with boundary counts B between 3 and 9

==================== CONVEX POLYTOPES: FACES, F-VECTORS AND EULER RELATION ====================

Polytope Definitions And Face Lattice:
H-V Representation: a polytope is the convex hull of finitely many points (V-polytope) equivalently a bounded intersection of finitely many halfspaces (H-polytope) (Minkowski-Weyl)
Face Definition: a face of P is P intersected with a supporting hyperplane, or P itself, or the empty set; dimensions -1..d
Faces Names: vertices (0-faces), edges (1-faces), ridges ((d-2)-faces), facets ((d-1)-faces)
Face Lattice: faces ordered by inclusion form a graded atomic and coatomic lattice of length d+1 (Eulerian lattice)
Combinatorial Equivalence: two polytopes are combinatorially equivalent iff their face lattices are isomorphic
Polytope Duality: the polar polytope P* = {y : <x,y> <= 1 for all x in P} (origin interior) has the face lattice reversed; (P*)* = P
Dual f-vector: f_i(P*) = f_(d-1-i)(P)
Simple Polytope: every vertex lies on exactly d facets (equivalently in exactly d edges); the dual of a simplicial polytope
Simplicial Polytope: every facet is a simplex; every proper face is a simplex
Neighbourly Polytope: a simplicial d-polytope is k-neighbourly if every k vertices form a face; a (floor(d/2))-neighbourly polytope is neighbourly
Neighbourly Property: a neighbourly d-polytope with d >= 4 has complete graph K_n skeleton (d=4: every pair of vertices is an edge)
Polytope Graph Steinitz: the graph of a 3-polytope is exactly a 3-connected planar graph (Steinitz theorem)
Balinski Theorem: the graph of a d-polytope is d-connected
Blind-Mani Kalai Theorem: the graph of a simple polytope determines its face lattice (Blind-Mani, Kalai's simple proof)
Ziegler Universality: realization spaces of 4-polytopes are universal in the sense of Mnev (Richter-Gebert)
Polytope Dimension Of Affine Hull: dim P = dim of its affine hull; f_(-1) = 1 (empty face) and f_d = 1 (P itself) are sometimes counted
Euler Relation:
Euler Polyhedron Formula: V - E + F = 2 for every convex 3-polytope (and every connected planar graph)
Euler-Poincare Relation: sum_(i=0..d-1) (-1)**i * f_i = 1 - (-1)**d for a d-polytope
Euler Relation Dimension Two: V - E = 0 (polygon has equally many vertices and edges)
Euler Relation Dimension Four: f_0 - f_1 + f_2 - f_3 = 0
Euler Relation Dimension Five: f_0 - f_1 + f_2 - f_3 + f_4 = 2
Euler Characteristic Sphere Boundary: boundary of a d-polytope is homeomorphic to S**(d-1) with Euler characteristic 1 + (-1)**(d-1)
Steinitz Inequalities Three Dimensions: f_0 <= 2*f_2 - 4 and f_2 <= 2*f_0 - 4 for every 3-polytope; 3-polytopes exist for all (f_0,f_2) satisfying them
Steinitz Edge Bounds: (3/2)*f_0 <= f_1 <= 3*f_0 - 6 for 3-polytopes (simple for the lower, simplicial for the upper)
Steinitz Face Edge Bound: (3/2)*f_2 <= f_1 <= 3*f_2 - 6
Three-Polytope Excluded Counts: there is no 3-polytope with exactly 7 edges; f_1 = 6 and 8, 9, 10, ... all occur
Polytope Counts By Vertices: combinatorial 3-polytopes with n vertices, n=4..12: 1, 2, 7, 34, 257, 2606, 32300, 440564, 6384634 (OEIS A000944)
Simplicial Polytope Counts: simplicial 3-polytopes with n vertices, n=4..12: 1, 1, 2, 5, 14, 50, 233, 1249, 7595 (OEIS A000109)
Eberhard Theorem: given p_3..p_k numbers of polygonal faces with sum (6-i)*p_i = 12 there is a simple 3-polytope with those face counts after adjusting p_6
Dimension Four Polytope Existence: the set of (f_0,f_1) pairs of 4-polytopes is exactly 10 <= 2*f_0 <= f_1 <= f_0*(f_0-1)/2 minus the pairs (6,12),(7,14),(8,17),(10,20) (Grunbaum)
Gale Evenness Condition: facets of the cyclic polytope C(n,d) are exactly the d-subsets of {1..n} such that every two non-members are separated by an even number of members
Gale Diagram: a d-polytope with n = d + k + 1 vertices has a Gale diagram of n points (or vectors) in R**k; faces correspond to complements whose relative interior contains the origin in their convex hull
Polytope With d+2 Vertices: simplicial d-polytopes with d+2 vertices are the free sums of two simplices T_a (+) T_b with a + b = d, a,b >= 1 (floor(d/2) types)
Free Sum Of Simplices: (T_a (+) T_b) has f_(k) vertices count a + b + 2 and facets (a+1)*(b+1)
Polytope With d+2 Vertices Count: combinatorial types of d-polytopes with d+2 vertices number floor(d**2/4) (Grunbaum)
Polytope With d+1 Vertices: the d-simplex is the only d-polytope with d+1 vertices
Polytope Prism And Pyramid: pyramid over a (d-1)-polytope Q has f_k = f_k(Q) + f_(k-1)(Q) for k >= 1 and f_0 = f_0(Q) + 1; prism has f_k(Q x I) = 2*f_k(Q) + f_(k-1)(Q)
Product Of Polytopes: f-polynomial f_(P x Q)(x) = f_P(x)*f_Q(x) with f_P(x) = sum_(i) f_i x**i over proper faces and P included
Bipyramid And Prism Duality: bipyramid over Q is dual to the prism over Q*
Truncation Of A Vertex: truncating a vertex of a simple d-polytope adds d-1 vertices (net) and 1 facet (the vertex figure)
Stellar Subdivision: stellar subdivision of a facet adds one vertex and d-1 net facets (a facet replaced by d new facets)
Vertex Figure: the vertex figure of v in a polytope is the intersection with a hyperplane just below v; its faces correspond to faces containing v
Polytope Diameter Hirsch: the Hirsch conjecture (diameter <= f - d for polytope with f facets) is false in general (Santos 2010, counterexample with d=43, f=86, diameter >= 44)
Polynomial Hirsch Conjecture: diameter of a d-polytope with f facets is polynomial in f and d; best upper bound f**(log2 d + 1) (Kalai-Kleitman), improved to (f-d)**(log2 O(d/log d)) variants (Sukegawa) and O(f**(log d)) hierarchy
Diameter Lower Bound Santos: the Santos prismatoid has diameter >= f - d + 1 for d = 43, f = 86
Klee-Walkup Theorem: the Hirsch bound is true for 3-polytopes and fails for unbounded polyhedra: 4-dimensional unbounded polyhedron with 8 facets has diameter 5 > 4
Polytopal Realization Of Graph Theory: a graph is the graph of a d-polytope for each of d connectivity conditions; Steinitz needs d=3 only
Valuation Euler Characteristic: the Euler characteristic chi(P) = 1 for a convex polytope is a valuation; the Dehn invariant is a valuation in 3D
Dehn Invariant Definition: D(P) = sum over edges of length(e) tensor (dihedral angle(e)/pi) in R tensor_Q (R/Qpi); invariant under scissors congruence
Dehn Theorem: a cube and a regular tetrahedron of equal volume are not scissors congruent since D(cube) = 0 and D(tetrahedron) != 0; (Hilbert's third problem)
Sydler Theorem: two polyhedra in R**3 are scissors congruent iff they have equal volume and equal Dehn invariant
Bolyai-Gerwien Theorem: any two polygons of equal area are scissors congruent (planar)
Cauchy Rigidity: convex 3-polytopes with congruent corresponding faces are congruent (Cauchy 1813)
Alexandrov Theorem: every metric on S**2 of non-negative curvature is the metric of a unique convex polyhedron (possibly degenerate)
Euclidean Platonic And Archimedean Data:
Platonic Existence: exactly five convex regular polyhedra: tetrahedron {3,3}, cube {4,3}, octahedron {3,4}, dodecahedron {5,3}, icosahedron {3,5}
Schlafli Symbol Condition: {p,q} is a convex regular polyhedron iff (p-2)*(q-2) < 4 with p,q >= 3
Platonic Counts: for {p,q}: V = 4*p/(4 - (p-2)*(q-2)), E = 2*p*q/(4 - (p-2)*(q-2)), F = 4*q/(4 - (p-2)*(q-2))
Platonic Symmetry Orders: full symmetry group orders are 24 (tetrahedron, S_4), 48 (cube and octahedron, S_4 x C_2), 120 (dodecahedron and icosahedron, A_5 x C_2); rotation groups 12, 24, 60
Platonic Vertex Degree And Face Sides: tetrahedron (3,3), cube (3 at each vertex, 4-gon faces), octahedron (4,3), dodecahedron (3,5), icosahedron (5,3), as (vertex degree q, face sides p)
Archimedean Count: exactly 13 Archimedean solids (vertex-transitive convex uniform polyhedra with regular faces, excluding prisms, antiprisms), plus the pseudo-rhombicuboctahedron (elongated square gyrobicupola) as the non-vertex-transitive extra
Catalan Count: the 13 Catalan solids are duals of Archimedean solids, face-transitive, with rhombic dodecahedron and triacontahedron among them
Prism And Antiprism Families: n-gonal prism has (2n, 3n, n+2) and antiprism (2n, 4n, 2n+2) for n >= 3 as (V,E,F)
Johnson Solids: exactly 92 convex polyhedra with regular faces that are not Platonic, Archimedean, prisms or antiprisms (Johnson 1966, Zalgaller 1969)
Deltahedra Count: exactly 8 strictly convex deltahedra (equilateral triangle faces): faces 4, 6, 8, 10, 12, 14, 16, 20 (Freudenthal-van der Waerden)
Polytope Truncation Archimedean: Archimedean solids come from truncation (T), rectification (R) and cantellation or omnitruncation (Wythoff construction) of Platonic solids plus snub forms
Wythoff Construction: uniform polyhedra arise from a Wythoff symbol p|q r with Coxeter group generated by reflections; 75 uniform polyhedra non-prismatic in total (Skilling, 75 with the great dirhombicosidodecahedron)
Uniform Polyhedra Count: 75 non-prismatic uniform polyhedra (including 5 Platonic and 13 Archimedean, 4 Kepler-Poinsot) plus the two infinite families prisms and antiprisms
Kepler-Poinsot Polyhedra: exactly four regular star polyhedra: small stellated dodecahedron {5/2,5}, great dodecahedron {5,5/2}, great stellated dodecahedron {5/2,3}, great icosahedron {3,5/2}
Kepler-Poinsot Euler Characteristic: chi = V - E + F equals -6 for the small stellated dodecahedron and great dodecahedron, 2 for the great stellated dodecahedron and great icosahedron
Kepler-Poinsot V E F: small stellated dodecahedron (12,30,12), great dodecahedron (12,30,12), great stellated dodecahedron (20,30,12), great icosahedron (12,30,20)
Regular Polytopes Counts By Dimension: convex regular polytopes: infinitely many polygons in d=2, 5 in d=3, 6 in d=4 (including 120-cell, 600-cell and 24-cell), 3 in each d >= 5 (simplex, cube, cross-polytope)
Regular Polytopes 4D Data: {3,3,3} 5-cell (5,10,10,5), {4,3,3} tesseract (16,32,24,8), {3,3,4} 16-cell (8,24,32,16), {3,4,3} 24-cell (24,96,96,24), {5,3,3} 120-cell (600,1200,720,120), {3,3,5} 600-cell (120,720,1200,600) as (f0,f1,f2,f3)
Regular Polytopes 4D Symmetry Orders: 5-cell 120, tesseract and 16-cell 384, 24-cell 1152, 120-cell and 600-cell 14400
Regular Star Polytopes Four-Dimensional: 10 Schlafli-Hess regular star 4-polytopes (Schlafli 1852, Hess 1883)
Exceptional Regular Dimension Four: 24-cell is self-dual with {3,4,3} and has no analogue in other dimensions; its vertices form the D4 root system
Regular Polytope Dimension Higher: in d >= 5 the only regular convex polytopes are the simplex, hypercube and cross-polytope (Schlafli)
Hypercube Face Counts: f_k(cube_d) = C(d,k)*2**(d-k); total faces 3**d including itself
Cross-Polytope Face Counts: f_k(cross_d) = 2**(k+1) * C(d,k+1)
Simplex Face Counts: f_k(simplex_d) = C(d+1,k+1)
Hypercube Volume And Diameter: unit d-cube has volume 1, long diagonal sqrt(d), circumradius sqrt(d)/2, inradius 1/2
Cross-Polytope Volume: the L1 unit ball of R**d has volume 2**d / d!
Regular Simplex Volume: a regular d-simplex of edge a has volume a**d * sqrt(d+1) / (d! * 2**(d/2)); circumradius a*sqrt(d/(2*(d+1)))
Regular Simplex Dihedral: dihedral angle of the regular d-simplex is arccos(1/d)
Simplex Centroid Distance: centroid-to-vertex over centroid-to-facet ratio is d for any simplex
Platonic Dihedral Angle: the dihedral angle theta of {p,q} satisfies sin(theta/2) = cos(pi/q)/sin(pi/p)
Cross-Polytope Dihedral Angle: the dihedral angle of the cross-polytope in R**d is arccos(-(d-2)/d) (90 degrees d=2, 109.47 degrees d=3, 120 degrees d=4)
Zonohedron Face Count: a zonohedron generated by n segments in general position (no three coplanar) has n*(n-1) faces, 2*n*(n-1) edges and n*(n-1)+2 vertices
Polytope Rational Realization: every 3-polytope has a realization with rational coordinates (Steinitz); in dimension 4 there are polytopes with no rational realization (Richter-Gebert)
Simple Polytope Dual Counts: simple 3-polytopes with n faces are the duals of simplicial ones with n vertices, with the same counts 1, 1, 2, 5, 14, 50, 233
Truncation Net Change: truncating a vertex of a simple 3-polytope adds 2 vertices, 3 edges and 1 face, preserving V - E + F

Platonic Solid Data Table:
| Solid {p,q} | (V, E, F), dual, rotation group order, faces |
|---|---|
| **Platonic solids** | |
| tetrahedron {3,3} | (4, 6, 4), dual self-dual, rotation group order 12, triangles |
| cube {4,3} | (8, 12, 6), dual octahedron, rotation group order 24, squares |
| octahedron {3,4} | (6, 12, 8), dual cube, rotation group order 24, triangles |
| dodecahedron {5,3} | (20, 30, 12), dual icosahedron, rotation group order 60, pentagons |
| icosahedron {3,5} | (12, 30, 20), dual dodecahedron, rotation group order 60, triangles |

Archimedean Solid Data Table:
| Solid and vertex configuration | (V, E, F) and dual Catalan solid |
|---|---|
| **Truncations and rectifications** | |
| truncated tetrahedron 3.6.6 | (12, 18, 8), dual triakis tetrahedron |
| cuboctahedron 3.4.3.4 | (12, 24, 14), dual rhombic dodecahedron |
| truncated cube 3.8.8 | (24, 36, 14), dual triakis octahedron |
| truncated octahedron 4.6.6 | (24, 36, 14), dual tetrakis hexahedron |
| icosidodecahedron 3.5.3.5 | (30, 60, 32), dual rhombic triacontahedron |
| truncated dodecahedron 3.10.10 | (60, 90, 32), dual triakis icosahedron |
| truncated icosahedron 5.6.6 | (60, 90, 32), dual pentakis dodecahedron |
| **Cantellations and omnitruncations** | |
| rhombicuboctahedron 3.4.4.4 | (24, 48, 26), dual deltoidal icositetrahedron |
| truncated cuboctahedron 4.6.8 | (48, 72, 26), dual disdyakis dodecahedron |
| rhombicosidodecahedron 3.4.5.4 | (60, 120, 62), dual deltoidal hexecontahedron |
| truncated icosidodecahedron 4.6.10 | (120, 180, 62), dual disdyakis triacontahedron |
| **Snub solids** | |
| snub cube 3.3.3.3.4 | (24, 60, 38), dual pentagonal icositetrahedron |
| snub dodecahedron 3.3.3.3.5 | (60, 150, 92), dual pentagonal hexecontahedron |

Catalan Solid Data Table:
| Catalan solid (dual of) | (V, E, F) and face type |
|---|---|
| **Catalan solids** | |
| triakis tetrahedron (dual of truncated tetrahedron) | (8, 18, 12) |
| rhombic dodecahedron (dual of cuboctahedron) | (14, 24, 12) |
| triakis octahedron (dual of truncated cube) | (14, 36, 24) |
| tetrakis hexahedron (dual of truncated octahedron) | (14, 36, 24) |
| rhombic triacontahedron (dual of icosidodecahedron) | (32, 60, 30) |
| triakis icosahedron (dual of truncated dodecahedron) | (32, 90, 60) |
| pentakis dodecahedron (dual of truncated icosahedron) | (32, 90, 60) |
| deltoidal icositetrahedron (dual of rhombicuboctahedron) | (26, 48, 24) |
| disdyakis dodecahedron (dual of truncated cuboctahedron) | (26, 72, 48) |
| deltoidal hexecontahedron (dual of rhombicosidodecahedron) | (62, 120, 60) |
| disdyakis triacontahedron (dual of truncated icosidodecahedron) | (62, 180, 120) |
| pentagonal icositetrahedron (dual of snub cube) | (38, 60, 24) |
| pentagonal hexecontahedron (dual of snub dodecahedron) | (92, 150, 60) |

Standard Polytope F-Vector Table:
| Polytope | (f_0, f_1, ..., f_(d-1)) |
|---|---|
| **Dimension 2** | |
| simplex Delta_2 | (3, 3) |
| cube [0,1]**2 | (4, 4) |
| cross-polytope in R**2 | (4, 4) |
| **Dimension 3** | |
| simplex Delta_3 | (4, 6, 4) |
| cube [0,1]**3 | (8, 12, 6) |
| cross-polytope in R**3 | (6, 12, 8) |
| **Dimension 4** | |
| simplex Delta_4 | (5, 10, 10, 5) |
| cube [0,1]**4 | (16, 32, 24, 8) |
| cross-polytope in R**4 | (8, 24, 32, 16) |
| **Dimension 5** | |
| simplex Delta_5 | (6, 15, 20, 15, 6) |
| cube [0,1]**5 | (32, 80, 80, 40, 10) |
| cross-polytope in R**5 | (10, 40, 80, 80, 32) |
| **Dimension 6** | |
| simplex Delta_6 | (7, 21, 35, 35, 21, 7) |
| cube [0,1]**6 | (64, 192, 240, 160, 60, 12) |
| cross-polytope in R**6 | (12, 60, 160, 240, 192, 64) |
| **Dimension 7** | |
| simplex Delta_7 | (8, 28, 56, 70, 56, 28, 8) |
| cube [0,1]**7 | (128, 448, 672, 560, 280, 84, 14) |
| cross-polytope in R**7 | (14, 84, 280, 560, 672, 448, 128) |
| **Dimension 8** | |
| simplex Delta_8 | (9, 36, 84, 126, 126, 84, 36, 9) |
| cube [0,1]**8 | (256, 1024, 1792, 1792, 1120, 448, 112, 16) |
| cross-polytope in R**8 | (16, 112, 448, 1120, 1792, 1792, 1024, 256) |

Cyclic Polytope F-Vector Table:
| C(n,d) with n vertices | (f_0, ..., f_(d-1)) from the h-vector h_i = C(n-d-1+i, i) |
|---|---|
| **Cyclic polytopes in dimension 3** | |
| C(4,3) | (4, 6, 4) |
| C(5,3) | (5, 9, 6) |
| C(6,3) | (6, 12, 8) |
| C(7,3) | (7, 15, 10) |
| C(8,3) | (8, 18, 12) |
| C(9,3) | (9, 21, 14) |
| C(10,3) | (10, 24, 16) |
| **Cyclic polytopes in dimension 4** | |
| C(5,4) | (5, 10, 10, 5) |
| C(6,4) | (6, 15, 18, 9) |
| C(7,4) | (7, 21, 28, 14) |
| C(8,4) | (8, 28, 40, 20) |
| C(9,4) | (9, 36, 54, 27) |
| C(10,4) | (10, 45, 70, 35) |
| C(11,4) | (11, 55, 88, 44) |
| **Cyclic polytopes in dimension 5** | |
| C(6,5) | (6, 15, 20, 15, 6) |
| C(7,5) | (7, 21, 34, 30, 12) |
| C(8,5) | (8, 28, 52, 50, 20) |
| C(9,5) | (9, 36, 74, 75, 30) |
| C(10,5) | (10, 45, 100, 105, 42) |
| C(11,5) | (11, 55, 130, 140, 56) |
| C(12,5) | (12, 66, 164, 180, 72) |
| **Cyclic polytopes in dimension 6** | |
| C(7,6) | (7, 21, 35, 35, 21, 7) |
| C(8,6) | (8, 28, 56, 68, 48, 16) |
| C(9,6) | (9, 36, 84, 117, 90, 30) |
| C(10,6) | (10, 45, 120, 185, 150, 50) |
| C(11,6) | (11, 55, 165, 275, 231, 77) |
| C(12,6) | (12, 66, 220, 390, 336, 112) |
| C(13,6) | (13, 78, 286, 533, 468, 156) |

Gauss Circle Count Table:
| r | N(r) = number of integer points with x**2+y**2 <= r**2, and pi*r**2 |
|---|---|
| **Radii r = 1..20** | |
| 1 | N = 5, pi*r**2 = 3.142, error 1.858 |
| 2 | N = 13, pi*r**2 = 12.566, error 0.434 |
| 3 | N = 29, pi*r**2 = 28.274, error 0.726 |
| 4 | N = 49, pi*r**2 = 50.265, error -1.265 |
| 5 | N = 81, pi*r**2 = 78.540, error 2.460 |
| 6 | N = 113, pi*r**2 = 113.097, error -0.097 |
| 7 | N = 149, pi*r**2 = 153.938, error -4.938 |
| 8 | N = 197, pi*r**2 = 201.062, error -4.062 |
| 9 | N = 253, pi*r**2 = 254.469, error -1.469 |
| 10 | N = 317, pi*r**2 = 314.159, error 2.841 |
| 11 | N = 377, pi*r**2 = 380.133, error -3.133 |
| 12 | N = 441, pi*r**2 = 452.389, error -11.389 |
| 13 | N = 529, pi*r**2 = 530.929, error -1.929 |
| 14 | N = 613, pi*r**2 = 615.752, error -2.752 |
| 15 | N = 709, pi*r**2 = 706.858, error 2.142 |
| 16 | N = 797, pi*r**2 = 804.248, error -7.248 |
| 17 | N = 901, pi*r**2 = 907.920, error -6.920 |
| 18 | N = 1009, pi*r**2 = 1017.876, error -8.876 |
| 19 | N = 1129, pi*r**2 = 1134.115, error -5.115 |
| 20 | N = 1257, pi*r**2 = 1256.637, error 0.363 |
| **Radii r = 50, 100, 200, 500, 1000** | |
| 50 | N = 7845, error -8.982 |
| 100 | N = 31417, error 1.073 |
| 200 | N = 125629, error -34.706 |
| 500 | N = 785349, error -49.163 |
| 1000 | N = 3141549, error -43.654 |

Sum Of Two Squares Count Table:
| n | r_2(n) (ordered signed representations) |
|---|---|
| **n = 0..40** | |
| 0 | 1 |
| 1 | 4 |
| 2 | 4 |
| 3 | 0 |
| 4 | 4 |
| 5 | 8 |
| 6 | 0 |
| 7 | 0 |
| 8 | 4 |
| 9 | 4 |
| 10 | 8 |
| 11 | 0 |
| 12 | 0 |
| 13 | 8 |
| 14 | 0 |
| 15 | 0 |
| 16 | 4 |
| 17 | 8 |
| 18 | 4 |
| 19 | 0 |
| 20 | 8 |
| 21 | 0 |
| 22 | 0 |
| 23 | 0 |
| 24 | 0 |
| 25 | 12 |
| 26 | 8 |
| 27 | 0 |
| 28 | 0 |
| 29 | 8 |
| 30 | 0 |
| 31 | 0 |
| 32 | 4 |
| 33 | 0 |
| 34 | 8 |
| 35 | 0 |
| 36 | 4 |
| 37 | 8 |
| 38 | 0 |
| 39 | 0 |
| 40 | 8 |

Regions Of Generic Hyperplane Arrangements:
| n hyperplanes in R**d | regions = sum_(i=0..d) C(n,i) |
|---|---|
| **Dimension 2** | |
| n = 1 | 2 |
| n = 2 | 4 |
| n = 3 | 7 |
| n = 4 | 11 |
| n = 5 | 16 |
| n = 6 | 22 |
| n = 7 | 29 |
| n = 8 | 37 |
| n = 9 | 46 |
| n = 10 | 56 |
| **Dimension 3** | |
| n = 1 | 2 |
| n = 2 | 4 |
| n = 3 | 8 |
| n = 4 | 15 |
| n = 5 | 26 |
| n = 6 | 42 |
| n = 7 | 64 |
| n = 8 | 93 |
| n = 9 | 130 |
| n = 10 | 176 |
| **Dimension 4** | |
| n = 1 | 2 |
| n = 2 | 4 |
| n = 3 | 8 |
| n = 4 | 16 |
| n = 5 | 31 |
| n = 6 | 57 |
| n = 7 | 99 |
| n = 8 | 163 |
| n = 9 | 256 |
| n = 10 | 386 |

Frobenius Number Table:
| Generators | g (largest non-representable integer) |
|---|---|
| **Two generators g = ab - a - b** | |
| (2, 3) | 1 |
| (3, 4) | 5 |
| (3, 5) | 7 |
| (4, 5) | 11 |
| (5, 7) | 23 |
| (6, 7) | 29 |
| (7, 11) | 59 |
| (11, 13) | 119 |
| **Three generators by direct search** | |
| (3, 5, 7) | 4 |
| (4, 6, 9) | 11 |
| (5, 7, 11) | 13 |
| (6, 9, 20) | 43 |
| (3, 7, 10) | 11 |
| (5, 8, 13) | 27 |
| **Chicken McNugget (6,9,20)** | |
| (6, 9, 20) | 43 is the largest non-representable count |

Cube Ehrhart h-star Table:
| Cube [0,1]**d | h*-vector (Eulerian numbers A(d,k)), normalized volume d! |
|---|---|
| d = 1 | [1], sum = 1 |
| d = 2 | [1, 1], sum = 2 |
| d = 3 | [1, 4, 1], sum = 6 |
| d = 4 | [1, 11, 11, 1], sum = 24 |
| d = 5 | [1, 26, 66, 26, 1], sum = 120 |
| d = 6 | [1, 57, 302, 302, 57, 1], sum = 720 |
| d = 7 | [1, 120, 1191, 2416, 1191, 120, 1], sum = 5040 |
| d = 8 | [1, 247, 4293, 15619, 15619, 4293, 247, 1], sum = 40320 |
| d = 9 | [1, 502, 14608, 88234, 156190, 88234, 14608, 502, 1], sum = 362880 |

==================== POLYTOPE COMBINATORICS: DEHN-SOMMERVILLE, BOUND THEOREMS AND SPECIAL POLYTOPES ====================

H-Vector And Dehn-Sommerville:
Simplicial h-Vector Definition: for a simplicial d-polytope P, sum_(i=0..d) h_i * x**(d-i) = sum_(i=0..d) f_(i-1) * (x-1)**(d-i) with f_(-1) = 1
Simplicial h From f: h_k = sum_(i=0..k) (-1)**(k-i) * C(d-i, k-i) * f_(i-1)
Simplicial f From h: f_(j-1) = sum_(i=0..j) C(d-i, j-i) * h_i
Dehn-Sommerville Equations: h_i = h_(d-i) for 0 <= i <= d for simplicial d-polytopes (and simplicial spheres)
Dehn-Sommerville Count: the equations leave floor(d/2) + 1 free parameters: the f-vector of a simplicial d-polytope lies in an affine space of dimension floor(d/2)
Dehn-Sommerville Dimension Three: f_1 = 3*f_0 - 6 and f_2 = 2*f_0 - 4 for simplicial 3-polytopes
Dehn-Sommerville Dimension Four: f_2 = 2*f_1 - 2*f_0 and f_3 = f_1 - f_0 for simplicial 4-polytopes
Dehn-Sommerville Simple Form: for a simple polytope h_i counts vertices with in-degree i with respect to a generic linear functional, and h_i = h_(d-i)
Eulerian Sphere Version: Dehn-Sommerville holds for Eulerian posets and for homology manifolds with Euler characteristic of the sphere; for general manifolds it picks up a term (1 - (-1)**d)*chi correction (Klee)
Klee Equations: for a simplicial (d-1)-dimensional homology manifold h_(d-i) - h_i = (-1)**i * C(d,i) * (chi - chi(S**(d-1))) for 0 <= i <= d
Simplicial h-Vector Positivity: h_i >= 0 and in fact h_i counts the number of facets with i "backward" edges in a line shelling
Shellability: the boundary complex of every polytope is shellable (Bruggesser-Mani), which gives nonnegativity and Dehn-Sommerville
Kalai Rigidity: g_i = h_i - h_(i-1) is nonnegative for 1 <= i <= floor(d/2) (g-theorem necessary part), with g_0 = 1
g-Theorem: (h_0..h_d) is the h-vector of a simplicial d-polytope iff h symmetric, g_i >= 0 for i <= d/2 and the g-vector is an M-sequence (Billera-Lee sufficiency, Stanley necessity 1980)
M-Sequence Definition: g_0 = 1, g_(i+1) <= g_i^(<i>) where a^(<i>) is the i-th Macaulay upper pseudo-power of a
Macaulay Representation: a = C(a_i,i) + C(a_(i-1),i-1) + ... + C(a_j,j) with a_i > ... > a_j >= j >= 1; then a^(<i>) = C(a_i+1,i+1) + ... + C(a_j+1,j+1)
Upper Bound Theorem: among simplicial d-polytopes with n vertices the cyclic polytope C(n,d) simultaneously maximizes every f_i (McMullen 1970)
Upper Bound Facets: f_(d-1)(P) <= C(n - ceil(d/2), floor(d/2)) + C(n - floor(d/2) - 1, ceil(d/2) - 1) for any d-polytope with n vertices
Upper Bound Facets Dimension Three: f_2 <= 2n - 4 and f_1 <= 3n - 6
Upper Bound Facets Dimension Four: f_3 <= n*(n-3)/2 and f_2 <= n*(n-3) for 4-polytopes with n vertices
Upper Bound Even Dimension Formula: for d = 2m the number of facets of C(n,d) is n/(n-m) * C(n-m,m)
Upper Bound Odd Dimension Formula: for d = 2m+1 the number of facets of C(n,d) is 2*C(n-m-1,m)
Upper Bound Asymptotic: facets of C(n,d) grow as Theta(n**floor(d/2)), the maximum possible for n points in R**d; fixed d gives O(n**floor(d/2)) bound for every convex hull
Dual Upper Bound: a simple d-polytope with m facets has at most C(m - ceil(d/2), floor(d/2)) + C(m - floor(d/2) - 1, ceil(d/2) - 1) vertices
Lower Bound Theorem: a simplicial d-polytope with n vertices has f_k >= phi_k(n,d) with equality for stacked polytopes (Barnette 1971, 1973)
Lower Bound Edges: f_1 >= d*n - C(d+1,2) for simplicial d-polytopes (d >= 3) with n vertices (Barnette)
Lower Bound Facets: f_(d-1) >= (d-1)*n - (d+1)*(d-2) for simplicial d-polytopes (Barnette)
Stacked Polytope: obtained from a d-simplex by repeatedly gluing a simplex onto a facet; has f_0 = n, f_(d-1) = (d-1)*n - (d+1)*(d-2)
Stacked Polytope Characterization: a simplicial d-polytope (d >= 3) is stacked iff its dual graph is a tree and iff equality holds in the Lower Bound Theorem for facets (Kalai)
Stanley g-Theorem g1: g_1 = n - d - 1 where n is the number of vertices; g_1 = 0 iff P is a simplex
Stanley Reisner Ring: the face ring k[Delta] of a simplicial complex Delta has Hilbert series sum_(i) f_(i-1) x**i/(1-x)**i = h(x)/(1-x)**d
Cohen-Macaulay Reisner Criterion: k[Delta] is Cohen-Macaulay iff reduced homology of the links of all faces vanishes below top dimension (Reisner 1976); polytope boundaries and shellable complexes satisfy it
Neighbourly Polytope Existence: neighbourly simplicial polytopes exist for all n >= d+1 when d is even (cyclic polytopes), and also for d odd ones, but the count is huge; Shemer sewing yields exponentially many in n
Cyclic Polytope Construction: C(n,d) = conv(gamma(t_1),...,gamma(t_n)) for the moment curve gamma(t) = (t, t**2, ..., t**d) and distinct reals t_i (combinatorial type independent of t_i)
Cyclic Polytope Neighbourliness: C(n,d) is floor(d/2)-neighbourly
Cyclic Polytope Edges: C(n,4) has all C(n,2) edges, C(n,2k) is k-neighbourly with complete (k-1)-skeleton
Polytope Minimal And Maximal Types: among simplicial d-polytopes with n vertices the cyclic ones maximize and stacked ones minimize all face numbers
Polytope Zonotope And Permutahedron:
Zonotope Definition: a zonotope is a Minkowski sum of finitely many segments; equivalently an affine projection of a cube
Zonotope Faces: a zonotope generated by n vectors spanning R**d has faces in bijection with covectors of the vector configuration (oriented matroid)
Zonotope Vertex Count: a zonotope Z(n,d) in general position has 2*sum_(i=0..d-1) C(n-1,i) vertices
Zonotope Zonotopal Tiling: zonotopal tilings of a 2n-gon correspond to elements of the higher Bruhat order B(n,2) (single-element extensions of the cyclic arrangement)
Zonotope Rhombic Tilings Of 2n-gon: number of rhombus tilings of a regular 2n-gon with n(n-1)/2 rhombi is 1, 2, 8, 62, 908, 24698 for n = 2..7 (OEIS A006245)
Permutahedron: Pi_n = conv of all permutations of (1..n) in R**n has dimension n-1, n! vertices, n!*(n-1)/2 edges and 2**n - 2 facets
Permutahedron Faces: the faces of Pi_n correspond to ordered set partitions of {1..n}; f_k counts ordered partitions into n-k blocks with k = 0..n-1
Permutahedron Zonotope: Pi_n is the Minkowski sum of the segments [e_i, e_j] for i < j
Permutahedron Dimension Table: Pi_3 hexagon (6 vertices), Pi_4 truncated octahedron (24 vertices, 36 edges, 14 faces)
Associahedron Diameter: the diameter of the d-dimensional associahedron is 2d - 6 for d >= 11 (Pournin 2014)
Associahedron Flip Graph: flip graph of triangulations of a convex n-gon has Catalan(n-2) vertices and degree n-3
Cyclohedron: the cyclohedron W_n has C(2n-2,n-1) vertices and is the graph associahedron of the n-cycle
Graph Associahedron: for a graph G the nestohedron of tubings has vertices equal to maximal tubings; for a path of n nodes it is the associahedron and for the complete graph the permutahedron
Birkhoff Polytope: B_n = doubly stochastic n x n matrices, dimension (n-1)**2, n! vertices, n**2 facets for n >= 3
Birkhoff Theorem: the extreme points of B_n are the permutation matrices (Birkhoff-von Neumann)
Birkhoff Volume: normalized volume of B_n: 1, 1, 3, 352, 4718075 for n=1..5 (OEIS A037302 starting at B_2=1)
Birkhoff Diameter: the graph of B_n has diameter 2 for n >= 4 (two permutation matrices are adjacent iff they differ by a cycle)
Transportation Polytope: nonnegative matrices with given row and column sums; vertices correspond to spanning forests of K_(m,n); nondegenerate ones have m*n - m - n + 1 dimension
Marginal Polytope Counting: number of m x n nonnegative integer matrices with given margins is the Ehrhart quasi-polynomial of the transportation polytope
Matching Polytope: conv of incidence vectors of matchings of G; facets for bipartite graphs described by x >= 0 and degree constraints (Birkhoff), non-bipartite adds odd-set constraints (Edmonds)
Spanning Tree Polytope: dimension |E| - 1 for connected G; vertices are the spanning trees; defined by the matroid base polytope facets (Edmonds)
Order Polytope: O(P) of a poset P = order-preserving maps to [0,1]; its volume is e(P)/n! (linear extensions) and Ehrhart polynomial counts order-preserving maps to {0..t} (order polynomial)
Chain Polytope: C(P) shares the volume e(P)/n! with O(P) (Stanley transfer); both have Ehrhart polynomial equal to the order polynomial in some form
Hypersimplex: Delta(k,n) = conv of 0/1 vectors with exactly k ones, dimension n-1, C(n,k) vertices, facets 2n for 2 <= k <= n-2; normalized volume is the Eulerian number A(n-1,k-1)
Hypersimplex Volume: normalized volume of Delta(k,n) = A(n-1,k-1) the Eulerian number (Stanley)
Fiber Polytope: Billera-Sturmfels fiber polytope of a projection of polytopes has vertices from coherent subdivisions; secondary polytope is the fiber polytope of simplex -> point configuration
Secondary Polytope: for n points in R**d the secondary polytope has dimension n - d - 1 and vertices indexed by regular triangulations (Gelfand-Kapranov-Zelevinsky)
Secondary Polytope Of Polygon: for n points in convex position in R**2 the secondary polytope is the associahedron of dimension n-3 with Catalan(n-2) vertices
Lawrence Polytope: Lawrence extension of a polytope gives a centrally symmetric polytope with the same Gale diagram doubled; used for universality constructions
Zonotope Hyperplane Duality: the zonotope Z generated by normals of a central arrangement A has faces dual to the faces of A, Z's vertices correspond to regions of A
Polytope Volume Formulas:
Simplex Volume Determinant: volume of conv(v_0..v_d) = abs(det(v_1 - v_0, ..., v_d - v_0)) / d!
Polytope Volume Triangulation: vol(P) = sum over simplices of any triangulation of P; the sum is independent of the triangulation
Lasserre Recursion: vol(P) = (1/d) * sum over facets F of dist(0, aff F) * vol_(d-1)(F)
Lawrence Volume Formula: for a simple polytope vol(P) = (1/d!) * sum over vertices v of (c.v + c0)**d / (prod_i (gamma_i(v)) * |det A_v|) (Lawrence 1991)
Cayley-Menger Determinant: vol(simplex)**2 = ((-1)**(d+1) / (2**d * d!**2)) * det(CM) with CM the bordered (d+2) x (d+2) squared-distance matrix
Cayley-Menger Triangle: d=2: 16*A**2 = 2a**2b**2 + 2b**2c**2 + 2c**2a**2 - a**4 - b**4 - c**4 (Heron)
Cayley-Menger Tetrahedron: 288*V**2 = det(CM) for d = 3 with squared edge lengths
Hyperbolic Polytope Volumes: finite volume hyperbolic polytopes are rigid (Mostow-Prasad) and volumes include 2.0298832 for the regular ideal tetrahedron (Lobachevsky function 3*Lambda(pi/3))
Polytope Monotone Path: monotone path polytope is the fiber polytope of projection P -> segment; vertices of the normal fan relate to coherent monotone paths
Ball Cube Section: every central hyperplane section of the unit cube [0,1]**d (through the centre) has (d-1)-volume between 1 and sqrt(2) (Hensley, Ball)
Brunn-Minkowski: vol(A + B)**(1/d) >= vol(A)**(1/d) + vol(B)**(1/d) for compact nonempty A and B in R**d
Isoperimetric Inequality In Plane: perimeter**2 >= 4*pi*area, equality for the disc
Steiner Formula: vol(K + t*B) = sum_(i=0..d) C(d,i)*W_i(K)*t**i (quermassintegrals) with W_0 = vol K and W_d = vol(B)
Mixed Volume: V(K_1..K_d) symmetric multilinear with vol(sum t_i K_i) = sum over i_1..i_d t_(i_1)...t_(i_d) V(K_(i_1)..K_(i_d))
Bernstein-Kushnirenko Theorem: the number of isolated solutions in (C*)**d of a generic sparse polynomial system with Newton polytopes P_i equals the mixed volume MV(P_1..P_d) (normalized so MV(P,...,P) = d! vol(P))
Minkowski Sum Of Polygons: the Minkowski sum of convex polygons with m and n edges has at most m+n edges and can be computed in O(m+n) by merging edge sequences
Minkowski Sum Complexity Polytopes: Minkowski sum of two 3-polytopes has complexity O(m*n) and vertices up to Theta(m*n) (Gritzmann-Sturmfels)

==================== CONVEXITY THEOREMS, COMBINATORIAL GEOMETRY AND GEOMETRIC GRAPHS ====================

Classical Convexity Theorems:
Caratheodory Theorem: a point in conv(S), S in R**d, lies in the convex hull of at most d+1 points of S
Caratheodory Conic Version: a point of the cone generated by S in R**d is a nonnegative combination of at most d linearly independent vectors of S
Steinitz Theorem Convex Hull: if a point lies in the interior of conv(S) then it lies in the interior of conv of at most 2d points of S
Radon Theorem: any d+2 points of R**d can be partitioned into two sets whose convex hulls intersect
Radon Point Count: the Radon partition of d+2 points in general position is unique
Helly Theorem: a finite family of at least d+1 convex sets in R**d with every d+1 intersecting has a common point
Helly Infinite Version: an infinite family of compact convex sets in R**d in which every d+1 intersect has nonempty intersection
Helly Fractional Version: if at least alpha*C(n,d+1) of the (d+1)-subfamilies of n convex sets in R**d intersect then some beta(alpha,d)*n of them have a common point, beta = 1 - (1-alpha)**(1/(d+1)) (Kalai)
Helly Colorful: if convex sets in R**d are colored with d+1 colors and every rainbow (d+1)-choice intersects then some color class has a common point (Lovasz)
Helly Quantitative Volume: if every d+1 of convex sets in R**d have intersection of volume >= 1 then the whole family has intersection of volume >= c_d with c_d >= d**(-2*d) (Barany-Katchalski-Pach)
Helly Number: the Helly number of a convexity space is the smallest h such that h-wise intersection implies intersection; Z**d convexity has Helly number 2**d (Doignon)
Doignon Theorem: if every 2**d (or fewer) of a finite family of convex sets in R**d has an integer point in common then the whole family has (Doignon 1973, Bell, Scarf)
Tverberg Theorem: any (r-1)*(d+1) + 1 points in R**d can be partitioned into r sets whose convex hulls have a common point
Tverberg Radon Case: r = 2 gives Radon d+2; for r = 3, d = 2 the bound is 7 points
Tverberg Optimal Bound: (r-1)*(d+1)+1 is tight and is the smallest number guaranteeing the partition for all point sets in general position
Topological Tverberg: for prime powers r any continuous map of the (r-1)(d+1)-simplex to R**d identifies r points from pairwise disjoint faces (Barany-Shlosman-Szucs, Ozaydin)
Topological Tverberg Counterexample: fails for r not a prime power (Frick 2015, building on Mabillard-Wagner and Ozaydin) for d >= 3r+1
Tverberg Centerpoint Link: every set of n points in R**d has a centerpoint with depth at least n/(d+1) (Helly applied to halfspaces)
Centerpoint Theorem: for n points in R**d there is a point such that every closed halfspace containing it contains at least ceil(n/(d+1)) of the points
Centerpoint Algorithm Plane: a centerpoint in the plane can be found in O(n) time (Matousek, Jadhav-Mukhopadhyay); a depth-n/3 centerpoint in the plane exists by Helly
Ham Sandwich Theorem: d measurable sets in R**d can be simultaneously bisected by one hyperplane (Stone-Tukey)
Ham Sandwich Algorithm Plane: bisecting two point sets in the plane by a line in O(n) time (Lo-Matousek-Steiger) using ham-sandwich cut via duality and prune-and-search
Borsuk-Ulam Theorem: any continuous map f: S**n -> R**n has a point x with f(x) = f(-x)
Lusternik-Schnirelmann: S**n cannot be covered by n+1 closed sets none of which contains antipodal points
Kneser Conjecture: the Kneser graph K(n,k) with n >= 2k has chromatic number n - 2k + 2 (Lovasz 1978)
Kneser Graph Data: K(5,2) is the Petersen graph with chromatic number 3; K(n,k) has C(n,k) vertices and degree C(n-k,k)
Erdos-Szekeres Convex Position: any set of C(2k-4,k-2)+1 points in general position in the plane contains k points in convex position; conjecture 2**(k-2) + 1 (proved by Suk up to 2**(k+o(k)))
Erdos-Szekeres Small Values: ES(3) = 3, ES(4) = 5, ES(5) = 9, ES(6) = 17 (Szekeres-Peters 2006); 17 points always contain a convex hexagon
Happy Ending Problem: any 5 points in general position in the plane contain 4 in convex position; 9 points contain a convex pentagon
Sylvester-Gallai Theorem: a finite non-collinear set of points in the plane determines at least one line through exactly two of them (Kelly)
Orchard Problem: the maximum number of 3-point lines among n points in the plane is floor(n*(n-3)/6) + 1 (Green-Tao for large n)
De Bruijn-Erdos Theorem: n non-collinear points in the plane determine at least n distinct lines (equality for near-pencil)
Beck Theorem: n points in the plane with at most n-k on a line determine at least c*n*k lines (Beck 1983)
Szemeredi-Trotter Theorem: the number of incidences of n points and m lines in the plane is O(n**(2/3)*m**(2/3) + n + m)
Szemeredi-Trotter Tightness: the bound is tight up to constants for all n, m with m in suitable ranges; lattice-based constructions achieve it
Szemeredi-Trotter Circles Analogue: n points and m unit circles have O(n**(2/3)*m**(2/3) + n + m) incidences; arbitrary circles have O(n**(3/5)*m**(4/5) + n + m)  (Clarkson et al.)
Erdos Distinct Distances: n points in the plane determine at least c*n/sqrt(log n) distinct distances (Guth-Katz 2010: Omega(n/log n)); the lattice gives O(n/sqrt(log n))
Erdos Unit Distances: the maximum number of unit distances among n points in the plane is at least n**(1+c/log log n) and at most O(n**(4/3)) (Spencer-Szemeredi-Trotter)
Erdos Unit Distance Upper Bound: u(n) = O(n**(4/3)) via crossing lemma; lower bound by lattice constructions n*exp(c*log n/log log n)
Unit Distances High Dimensions: in R**3 unit distances are O(n**(3/2)) bounded (Kaplan-Matousek-Safernova-Sharir) with lower bound n**(4/3) log log n
Erdos-Anning Theorem: an infinite set of points with all mutual distances integers must be collinear
Moser Worm And Kakeya: Kakeya set needle in plane rotated through 360 degrees has area arbitrarily small (Besicovitch) and Hausdorff dimension 2 in the plane (Davies)
Art Gallery Theorem: floor(n/3) guards are always sufficient and sometimes necessary to guard a simple polygon with n vertices (Chvatal, Fisk proof)
Art Gallery Fisk Proof: triangulate the polygon, 3-colour the vertices of the triangulation and pick the least frequent colour class (size at most floor(n/3))
Art Gallery Orthogonal: floor(n/4) guards for orthogonal polygons with n vertices (Kahn-Klawe-Kleitman)
Art Gallery Hardness: minimum guards for a simple polygon is NP-hard and in fact existential theory of the reals complete (Abrahamsen-Adamaszek-Miltzow)
Polygon Triangulation Count: number of triangulations of a convex n-gon is the Catalan number C_(n-2): 1, 2, 5, 14, 42, 132 for n = 4..9
Polygon Triangulation Diagonals: any triangulation of an n-gon uses n-3 diagonals and has n-2 triangles
Polygon Triangulation Algorithm: simple polygon triangulation in O(n) time (Chazelle 1991); practical ear-clipping runs in O(n**2) and sweep-line monotone partition in O(n log n)
Two Ears Theorem: every simple polygon with n >= 4 vertices has at least two non-overlapping ears (Meisters)
Rectilinear Crossing Number: cr-bar(K_n) for n = 5..12: 1, 3, 9, 19, 36, 62, 102, 153 (Aichholzer et al.); n = 5 gives 1, n = 6 gives 3
Crossing Number Of Complete Graph Guess: Hill conjecture cr(K_n) = (1/4)*floor(n/2)*floor((n-1)/2)*floor((n-2)/2)*floor((n-3)/2), known for n <= 12
Crossing Number Of Bipartite: Zarankiewicz conjecture cr(K_(m,n)) = floor(m/2)*floor((m-1)/2)*floor(n/2)*floor((n-1)/2), proven for min(m,n) <= 6 and for K_(7,7..10)
Crossing Lemma: a graph with n vertices and e >= 4n edges has cr(G) >= e**3/(64*n**2) (Ajtai-Chvatal-Newborn-Szemeredi, Leighton); best constant e**3/(29*n**2) (Pach-Toth, Ackerman: 1/29 for e >= 6.95n)
Crossing Lemma Simple Corollary: cr(G) >= e - 3n + 6 for simple planar-excess counts; the base inequality of the lemma
Thrackle Conjecture: a graph drawable with every pair of edges meeting exactly once has at most as many edges as vertices (Conway thrackle conjecture); known for e <= 1.4n
Planar Point Set Triangulation Counts: maximum number of triangulations of n points is at most 30**n (Sharir-Sheffer) and at least Omega(8.65**n) (Dumitrescu et al.); a convex n-gon has Catalan(n-2) ~ 4**n
Minimal Triangulation Lengths: the minimum weight triangulation of a point set is NP-hard (Mulzer-Rote) and approximable but exactly solved by DP for convex polygons in O(n**3)
Fary Theorem: every simple planar graph has a straight-line planar embedding; grid size O(n)xO(n) suffices (de Fraysseix-Pach-Pollack, Schnyder)
Schnyder Embedding: Schnyder woods give a planar straight-line embedding in an (n-2) x (n-2) grid in linear time
Koebe-Andreev-Thurston: every planar graph is the contact graph of interior-disjoint discs (circle packing theorem), unique up to Mobius transformations for triangulations
Circle Packing Rigidity: a triangulation of the sphere has a unique circle packing up to Mobius maps (Thurston, Rodin-Sullivan convergence to Riemann map)
Tutte Embedding: the barycentric embedding of a 3-connected planar graph with outer face fixed convexly is planar, found by solving a linear system (Tutte 1963)
Rigidity Theory:
Laman Theorem: a graph with n >= 2 vertices is generically minimally rigid in the plane iff it has 2n - 3 edges and every k-vertex subgraph has at most 2k - 3 edges
Rigidity Generic Maxwell Count: a generically rigid framework in R**d on n >= d vertices needs at least d*n - C(d+1,2) edges
Cauchy Arm Lemma: bending a convex polygon chain to increase the angles between consecutive edges strictly increases the closing distance (used for convex polyhedra rigidity)
Dehn Infinitesimal Rigidity: convex polyhedra are infinitesimally rigid (Dehn 1916)
Bricard Octahedra: flexible octahedra exist (Bricard types); Connelly constructed a flexible non-convex 3D polyhedron; Bellows conjecture: the volume of a flexible polyhedron is constant (Sabitov, Connelly-Sabitov-Walz)
Carpenter Rule Theorem: a simple planar polygonal chain can be straightened by continuous motion without self-intersection (Connelly-Demaine-Rote)
Maxwell-Cremona Correspondence: planar frameworks equilibrium stresses correspond to polyhedral liftings of the plane graph
Unit Disk Graphs And Packings:
Unit Disk Graph: vertices are points in the plane, edges join pairs at distance at most 1; recognition is existential-theory-of-the-reals complete
Planar Separator Theorem: every planar graph with n vertices has a separator of size at most sqrt(8*n) splitting into parts of at most 2n/3 vertices (Lipton-Tarjan)
Geometric Separator Theorem: for n disjoint balls in R**d with ply k there is a sphere separator intersecting O(k**(1/d)*n**(1-1/d)) balls (Miller-Teng-Thurston-Vavasis)
Delaunay Spanner Constant: the Delaunay triangulation has stretch factor at most 1.998 (Xia) and at least 1.5846 (Xia-Zhang)
Euclidean MST Subgraph: the minimum spanning tree is a subgraph of the Delaunay triangulation; EMST in the plane in O(n log n)
Gabriel Graph Hierarchy: nearest neighbor graph in relative neighbourhood graph in Gabriel graph in Delaunay triangulation, EMST in RNG

==================== PACKINGS, KISSING NUMBERS, LATTICES AND TILINGS ====================

Sphere Packing And Kissing Numbers:
Packing Density Definition: delta_d = sup over packings of (volume of spheres)/(volume of space)
Sphere Packing Dimension One: delta_1 = 1 (intervals tile the line)
Thue Theorem: delta_2 = pi/sqrt(12) = 0.9069 for equal discs in the plane, attained by the hexagonal lattice (Thue 1890, Fejes Toth 1940)
Kepler Conjecture: delta_3 = pi/sqrt(18) = 0.7405 attained by fcc and hcp packings (Hales 1998, formal proof Flyspeck 2014)
Viazovska Theorem: delta_8 = pi**4/384 = 0.2537 attained by the E8 lattice (Viazovska 2016)
Cohn-Kumar-Miller-Radchenko-Viazovska: delta_24 = pi**12/12! = 0.001930 attained by the Leech lattice (2016)
Densest Lattice Packing Known Dimensions: lattice packing optimal in d = 1..8 and d = 24 (Korkine-Zolotarev, Blichfeldt, Cohn-Kumar): A_2, A_3 = D_3, D_4, D_5, E_6, E_7, E_8, Leech
Packing Density Dimension Table: delta_2 = 0.9069, delta_3 = 0.7405, delta_4 >= 0.6169 (D_4, pi**2/16), delta_5 >= 0.4653 (D_5), delta_6 >= 0.3729 (E_6), delta_7 >= 0.2953 (E_7), delta_8 = 0.2537
Center Density: delta = (center density) * vol(B_d); D_4 center density 1/8, E_8 center density 1/16, Leech center density 1
Ball Volume: vol(B_d) = pi**(d/2)/Gamma(d/2 + 1); d = 2..8: pi, 4*pi/3, pi**2/2, 8*pi**2/15, pi**3/6, 16*pi**3/105, pi**4/24
Minkowski-Hlawka Bound: delta_d >= zeta(d)/2**(d-1) for lattice packings exists (Hlawka 1943); improved by Ball to (d-1)*zeta(d)/2**(d-1) and Venkatesh to c*d*log log d/2**d
Kabatiansky-Levenshtein Bound: delta_d <= 2**(-0.599*d*(1+o(1))); Cohn-Elkies LP bound gives delta_8 and delta_24 exactly
Cohn-Elkies Linear Program: if f radial Schwartz with f(0) = hat f(0) > 0, f(x) <= 0 for abs(x) >= r and hat f >= 0 then delta_d <= vol(B_(d))*(r/2)**d
Voronoi Lattice Cell: the Voronoi cell of a lattice point has at most 2*(2**d - 1) facets, and exactly that many for generic lattices (parallelohedron)
Parallelohedron Count: Voronoi cells of lattices: d=2 hexagon or rectangle, d=3 five types (cube, hexagonal prism, rhombic dodecahedron, elongated dodecahedron, truncated octahedron) (Fedorov), d=4 52 combinatorial types (Delaunay-Sandier)
Fedorov Parallelohedra: five three-dimensional parallelohedra: cube, hexagonal prism, rhombic dodecahedron, elongated dodecahedron, truncated octahedron
Voronoi Conjecture: every parallelohedron is an affine image of a Voronoi cell of a lattice (proved for primitive ones by Voronoi, true for d<=5 by Delaunay, Ordine, Zhitomirskii, Dutour-Sikiric, Garber)
Kissing Number Definition: tau_d = maximum number of non-overlapping unit balls tangent to a central unit ball
Kissing Number Known: tau_1 = 2, tau_2 = 6, tau_3 = 12 (Schutte-van der Waerden 1953), tau_4 = 24 (Musin 2003), tau_8 = 240 (Odlyzko-Sloane, Levenshtein), tau_24 = 196560
Kissing Number Table: d = 1..24 best known: 2, 6, 12, 24, 40, 72, 126, 240, 306, 500, 582, 840, 1154, 1606, 2564, 4320, 5346, 7398, 10668, 17400, 27720, 49896, 93150, 196560 (lower bounds except d = 1,2,3,4,8,24)
Kissing Number Upper Bounds: tau_5 <= 44, tau_6 <= 78, tau_7 <= 134, tau_9 <= 363, tau_10 <= 553 (Delsarte LP and semidefinite bounds)
Kissing Number Dimension 3 Gap: the 12 spheres around a central sphere in R**3 do not touch each other and leave room (the Newton-Gregory problem resolved: cannot add a 13th)
Kissing Number E8 Lattice: the 240 minimal vectors of E8: 112 of the form (+-1,+-1,0^6) and 128 of the form (+-1/2)^8 with even number of minus signs
Leech Lattice Kissing: 196560 minimal vectors of norm 4: 1104 of shape (+-2,+-2,0^22)/sqrt8, 97152 of shape (+-1^8,0^16) with Golay code support, 98304 of shape (-3,+-1^23)
Kissing Number Asymptotics: tau_d >= 2**(0.2075*d*(1+o(1))) (Wyner); tau_d <= 2**(0.401*d*(1+o(1))) (Kabatiansky-Levenshtein)
Lattice Kissing In Dimension: lattice kissing numbers dimension 1..8: 2, 6, 12, 24, 40, 72, 126, 240 attained by A_1, A_2, A_3, D_4, D_5, E_6, E_7, E_8
Root Lattice Data: A_n has n(n+1) minimal vectors, D_n has 2n(n-1), E_6 has 72, E_7 has 126, E_8 has 240 roots
Lattice Determinants: det of Gram matrix: A_n -> n+1, D_n -> 4, E_6 -> 3, E_7 -> 2, E_8 -> 1
Lattice Theta Series: Theta_L(q) = sum_(x in L) q**(x.x/2); E8 theta series = E_4(q) = 1 + 240 sum sigma_3(n) q**n; Leech theta = E_12 - 65520/691 * Delta
E8 Theta Coefficients: 1, 240, 2160, 6720, 17520, 30240, 60480 (240*sigma_3(n) for n=1..6)
Leech Theta Coefficients: 1, 0, 196560, 16773120, 398034000 (no vectors of norm 2)
Niemeier Lattices: exactly 24 even unimodular lattices of rank 24, the Leech lattice being the unique one with no roots (Niemeier 1973)
Unimodular Lattice Counts: even unimodular lattices exist only for d = 0 mod 8: 1 in dimension 8 (E8), 2 in dimension 16 (E8**2 and D16+), 24 in dimension 24, more than 10**7 in dimension 32 (King, Serre mass)
Lattice Packing Algorithm Hardness: shortest vector problem in lattices is NP-hard under randomised reductions (Ajtai, Micciancio) for L2 norm
Covering Problem: covering density theta_d = inf (total ball volume)/(space volume); theta_2 = 2*pi/sqrt(27) = 1.2092 (Kershner), theta_3 lattice best A_3* (bcc) 1.4635
Covering Density Dimension Three: best lattice covering in R**3 is the body-centred cubic lattice A_3* with density 5*sqrt(5)*pi/24 = 1.4635 (Bambah)
Thinnest Covering Low Dimension: thinnest lattice coverings are known for d = 1..5: A_d* for d <= 5 (Ryshkov-Baranovskii, Schurmann-Vallentin)
Tilings And Aperiodicity:
Regular Tilings Of The Plane: exactly three regular tilings by one regular polygon: triangles {3,6}, squares {4,4}, hexagons {6,3}
Semiregular Tilings: exactly eight semiregular (Archimedean, vertex-uniform) plane tilings by regular polygons: 3.3.3.3.6, 3.3.3.4.4, 3.3.4.3.4, 3.4.6.4, 3.6.3.6, 3.12.12, 4.6.12, 4.8.8
Vertex Configuration Angle Sum: regular polygons at a vertex of a plane tiling have interior angles summing to 360 degrees; 21 combinations exist of which 11 give uniform tilings
Uniform Tilings Count: 11 uniform tilings of the Euclidean plane by regular polygons (3 regular, 8 semiregular)
Hyperbolic Regular Tilings: {p,q} with (p-2)*(q-2) > 4 tiles the hyperbolic plane; {7,3} and {3,7}, {4,5}, {5,4}, {3,8}, {8,3}
Triangle Group Condition: the triangle group (p,q,r) is spherical if 1/p+1/q+1/r > 1, Euclidean if = 1 and hyperbolic if < 1
Euclidean Triangle Groups: the three Euclidean triangle groups (2,3,6), (2,4,4), (3,3,3)
Monohedral Convex Polygon Tilings: every triangle and every quadrilateral tiles the plane; there are exactly 15 families of convex pentagons that tile (Rao 2017 completes classification, last found 2015 by Mann-McLoud-Von Derau)
Convex Hexagon Tilings: exactly three types of convex hexagons tile the plane (Reinhardt 1918, Vaughan 1978)
Convex Polygon Tile Bound: no convex polygon with 7 or more sides tiles the plane monohedrally
Wang Tiles: a Wang tile set tiles the plane iff there is a tiling; the tiling problem is undecidable (Berger 1966)
Wang Tiles Aperiodic Minimum: the smallest known aperiodic Wang tile set has 11 tiles on 4 colours (Jeandel-Rao 2015)
Penrose Tilings: aperiodic tilings with kites and darts or two rhombi (thin 36 degrees and thick 72 degrees); ratio of thick to thin tiles tends to the golden ratio phi = 1.618
Penrose Properties: Penrose tilings have five-fold symmetry in diffraction, are repetitive, quasi-periodic and obtained by inflation with factor phi or by cut-and-project from Z**5
Einstein Hat Tile: the hat polykite (13-sided) is a single aperiodic monotile (Smith-Myers-Kaplan-Goodman-Strauss 2023); the spectre tile is a strictly chiral aperiodic monotile
Cut And Project: quasicrystal from lattice L in R**(m+n) projected to the physical space using a window W in the internal space; density = vol(W)/det(L)
Chair Tiling And Substitution: substitution tilings with Pisot inflation factor have pure point diffraction spectrum (Pisot substitution conjecture open in dimension > 1)
Fibonacci Tiling: one-dimensional quasicrystal from the substitution a -> ab, b -> a, with letter frequencies 1/phi and 1/phi**2
Wallpaper Groups: exactly 17 crystallographic plane groups (Fedorov 1891, Polya 1924)
Frieze Groups: exactly 7 discrete groups of isometries of the plane with translations in one direction only
Crystallographic Restriction: a lattice rotation has order 1, 2, 3, 4 or 6 in the plane (and 1,2,3,4,6 in 3D); in dimension d the allowed orders n satisfy phi(n) <= d
Space Groups: exactly 230 crystallographic space groups in 3D (219 up to orientation-preserving affine conjugacy, 230 counting enantiomorphic pairs)
Crystallographic Group Counts By Dimension: 2, 17, 219 (230), 4783 (4894 with chiral pairs), 222018 (222097), 28927922 for dimensions 1..6 (Bieberbach finiteness; Brown-Bulow-Neubuser-Wondratschek-Zassenhaus; Plesken-Schulz)
Bravais Lattices: 5 in 2D (oblique, rectangular, centred rectangular, hexagonal, square) and 14 in 3D
Point Groups: 10 crystallographic point groups in 2D, 32 in 3D
Bieberbach Theorem: a crystallographic group has a finite-index translation subgroup Z**d, finitely many isomorphism classes in each dimension (Bieberbach 1911)
Space Filling Polyhedra: the cube, truncated octahedron (Kelvin), rhombic dodecahedron, hexagonal prism, elongated dodecahedron tile R**3; regular tetrahedra do not tile (Aristotle error)
Tetrahedron Packing Density: regular tetrahedra pack with density at least 4000/4671 = 0.856347 (Chen-Engel-Glotzer 2010), upper bound 1 - 2.6e-25
Ellipsoid And Cube Packing: unit cubes pack with density 1; superball and ellipsoid packings reach 0.7707 (Donev-Stillinger-Chaikin-Torquato)
Circle Packing In A Square: the n-circle packing optimum is known for n <= 30 and n = 36 (Graham-Lubachevsky, Nurmela-Ostergard)
Square Packing In Square: s(n) = side of smallest square containing n unit squares: s(2) = s(3) = s(4) = 2, s(5) = 2 + 1/sqrt(2) = 2.7071, s(10) = 3 + 1/sqrt(2) = 3.7071 (Stenlund)
Tammes Problem: place n points on S**2 to maximize minimal distance; optimal known for n <= 14 and n = 24; n=12 is the icosahedron
Thomson Problem: minimum Coulomb energy of n electrons on S**2; E(2) = 0.5, E(3) = 1.7321, E(4) = 3.6742, E(5) = 6.4747, E(6) = 9.9853, E(12) = 49.165
Coxeter Cube Packing: Keller's conjecture (every cube tiling has a pair of cubes sharing a complete facet) is true iff d <= 7 (Mackey 2002, Lagarias-Shor false for d >= 10, Corradi-Szabo)

==================== ARRANGEMENTS, VORONOI, DELAUNAY AND CONVEX HULL COMPLEXITY ====================

Hyperplane And Line Arrangements:
Arrangement Definition: a hyperplane arrangement A is a finite set of affine hyperplanes in R**d; faces are the connected pieces of the strata, regions (chambers) the d-dimensional faces
Arrangement Lines Count: n lines in general position in the plane give C(n,2) vertices, n**2 edges, 1 + n + C(n,2) regions (faces)
Arrangement Generic Region Formula: n hyperplanes in general position in R**d give sum_(i=0..d) C(n,i) regions (Steiner, Schlafli)
Arrangement Bounded Regions: n generic hyperplanes in R**d have C(n-1,d) bounded regions
Arrangement Face Count: n generic hyperplanes in R**d have f_k = C(n,d-k) * sum_(i=0..k) C(n-d+k,i) k-faces
Arrangement Max Faces: the maximum number of k-faces of n hyperplanes in R**d is attained by general position (Buck)
Arrangement Complexity Total: the complexity (total number of faces) of an arrangement of n hyperplanes in R**d is O(n**d), computed in O(n**d) time (Edelsbrunner-O'Rourke-Seidel)
Zone Theorem: the total complexity of all faces of an arrangement of n hyperplanes in R**d meeting a given hyperplane is O(n**(d-1)) (Edelsbrunner-Seidel-Sharir)
Levels In Arrangements: the complexity of the (<= k)-level of n lines is O(n*k) (Clarkson-Shor) and the exact k-level of n lines is O(n*k**(1/3)) (Dey 1998)
k-Level Lower Bound: the complexity of the k-level of n lines can be Omega(n*exp(sqrt(log k))) (Toth, Nivasch)
k-Set Problem: the number of k-sets of n points in the plane is O(n*k**(1/3)) and Omega(n*exp(c*sqrt(log k)))
Davenport-Schinzel Sequences: lambda_s(n) is the maximum length of an (n,s)-DS sequence; lambda_1(n) = n, lambda_2(n) = 2n - 1, lambda_3(n) = Theta(n*alpha(n)) (Hart-Sharir)
DS Sequence Bounds: lambda_s(n) is nearly linear: Theta(n*alpha(n)) for s=3 and n*2**(alpha(n)**t) forms for s >= 4 (Agarwal-Sharir-Shor, Nivasch)
Lower Envelope Segments: the lower envelope of n segments in the plane has complexity Theta(n*alpha(n)) (Wiernik-Sharir)
Lower Envelope Surfaces Triangles: the lower envelope of n triangles in R**3 has complexity O(n**2*alpha(n)) and Omega(n**2*alpha(n)) (Sharir et al.)
Arrangement Of Circles: n circles in the plane have at most n*(n-1) + 2 faces (vertices up to n*(n-1)) with equality when all pairs cross twice
Arrangement Stretchability: not every pseudoline arrangement is stretchable (Pappus-type configurations; Ringel's non-Pappus; Shor proved stretchability is NP-hard, Mnev universality)
Sweep Of Arrangements: topological sweep of an arrangement of n lines runs in O(n**2) time and O(n) space (Edelsbrunner-Guibas)
Arrangement Duality: points (a,b) map to lines y = a*x - b; incidence and above/below order are preserved, vertical lines excluded
Arrangement Faces Counting Char Polynomial Link: number of regions r(A) = (-1)**d * chi_A(-1) and bounded regions b(A) = (-1)**rank * chi_A(1) (Zaslavsky)
Characteristic Polynomial:
Characteristic Polynomial Definition: chi_A(t) = sum over X in L(A) of mu(R^d, X) * t**dim X with L(A) the intersection poset ordered by reverse inclusion and mu the Mobius function
Characteristic Polynomial Whitney Form: chi_A(t) = sum over subsets B of A with nonempty intersection of (-1)**abs(B) * t**(d - rank B)
Zaslavsky Theorem: for a real arrangement the number of regions is r(A) = (-1)**d * chi_A(-1) and the number of bounded regions is b(A) = abs(chi_A(1))
Characteristic Polynomial Finite Field Method: for an arrangement defined over Z, chi_A(q) = number of points of F_q**d off all the hyperplanes mod q for large primes q (Athanasiadis)
Characteristic Polynomial Deletion-Restriction: chi_A(t) = chi_(A - H)(t) - chi_(A^H)(t) with A^H the restriction to H
Characteristic Polynomial Product: chi_(A1 x A2)(t) = chi_(A1)(t)*chi_(A2)(t) for products (direct sums)
Characteristic Polynomial Coning: for the cone cA of A, chi_(cA)(t) = (t - 1)*chi_A(t)
Characteristic Polynomial Generic: n generic hyperplanes in R**d: chi(t) = sum_(i=0..d) (-1)**i * C(n,i) * t**(d-i)
Poincare Polynomial: pi_A(t) = (-t)**d * chi_A(-1/t) is the Poincare polynomial of the complement of the complexified arrangement (Orlik-Solomon), with nonnegative coefficients (Betti numbers)
Orlik-Solomon Algebra: cohomology ring of the complement of a complex arrangement, generated by classes e_H subject to e_H1...e_Hk = 0 on dependent sets and the boundary relations
Orlik-Terao Algebra: algebra of reciprocals of linear forms; Hilbert series pi_A(t/(1-t)) (Terao 2002)
Free Arrangements: A is free if its module of logarithmic derivations is free; then chi_A(t) = prod_(i=1..d) (t - e_i) with exponents e_i (Terao factorization)
Terao Addition Deletion: for arrangements A, A' = A - H, A'' = A^H any two of (A free with exponents (e_1..e_d), A' free with (e_1..e_(d-1), e_d - 1), A'' free with (e_1..e_(d-1))) imply the third
Supersolvable Arrangements: supersolvable arrangements are free with exponents from the modular chain; the braid arrangement is supersolvable (Stanley, Jambu-Terao)
Characteristic Polynomial Coefficient Sign: coefficients of chi_A(t) alternate in sign and are the Whitney numbers of the first kind of the intersection lattice
Whitney Numbers Second Kind Arrangements: w_k = number of flats of rank k; for the braid arrangement these are Stirling numbers of the second kind
Coxeter Arrangement Factorization: the reflection arrangement of a finite Coxeter group W has chi(t) = prod_(i=1..l) (t - m_i) with m_i the exponents (Shephard-Todd, Solomon, Orlik-Solomon, Terao)
Coxeter Arrangement Exponents: A_n: 1, 2, ..., n; B_n: 1, 3, 5, ..., 2n-1; D_n: 1, 3, ..., 2n-3, n-1; E_6: 1, 4, 5, 7, 8, 11; E_7: 1, 5, 7, 9, 11, 13, 17; E_8: 1, 7, 11, 13, 17, 19, 23, 29; F_4: 1, 5, 7, 11; G_2: 1, 5; H_3: 1, 5, 9; H_4: 1, 11, 19, 29; I_2(m): 1, m-1
Coxeter Arrangement Regions: number of regions equals the group order |W| (A_n gives (n+1)!, B_n gives 2**n*n!, D_n gives 2**(n-1)*n!)
Coxeter Group Orders: |W(E_6)| = 51840, |W(E_7)| = 2903040, |W(E_8)| = 696729600, |W(F_4)| = 1152, |W(H_3)| = 120, |W(H_4)| = 14400, |W(G_2)| = 12
Coxeter Number Hyperplane Count: number of reflecting hyperplanes = sum of exponents = number of positive roots: A_n n(n+1)/2, B_n n**2, D_n n(n-1), E_6 36, E_7 63, E_8 120, F_4 24, H_3 15, H_4 60
Shi Arrangement: x_i - x_j = 0, 1 for 1 <= i < j <= n has chi(t) = t*(t-n)**(n-1) and (n+1)**(n-1) regions (Shi, Stanley)
Catalan Arrangement: x_i - x_j = -1, 0, 1 has chi(t) = t*(t-n-1)*(t-n-2)*...*(t-2n+1) and n! * C_n regions (Catalan-type, Athanasiadis)
Threshold Arrangement: x_i + x_j = 0 has chi related to the number of threshold graphs; regions count equal to sum counts of threshold graphs
Graphic Arrangement: for a graph G the arrangement x_i = x_j for edges ij has chi_A(t) equal to the chromatic polynomial chi_G(t) and regions equal acyclic orientations (Stanley 1973)
Graphic Arrangement Acyclic Orientations: number of regions = abs(chi_G(-1)) = number of acyclic orientations of G
Resonance Arrangement: x_S sums of subset-weights hyperplanes; regions equal 2, 6, 32, 370, 11292, 1066044, 347326352 for n = 1..7
Braid Arrangement Regions: n! regions for the arrangement x_i = x_j in R**n; chi(t) = t*(t-1)*...*(t-n+1)
Boolean Arrangement: coordinate hyperplanes x_i = 0 in R**n: chi(t) = (t-1)**n, 2**n regions
Hyperplane Arrangements Computed Table: braid A_2: chi = t(t-1)(t-2) with 6 regions; A_3: t(t-1)(t-2)(t-3), 24 regions; boolean B_2: (t-1)**2, 4 regions
Toric And Elliptic Arrangements: the number of regions of a toric arrangement is counted by the arithmetic Tutte polynomial of a list of vectors (Moci)
Arithmetic Tutte Polynomial: M(x,y) = sum_(A subset) m(A)*(x-1)**(r - r(A))*(y-1)**(abs(A) - r(A)) with multiplicity m(A) of the lattice index (Moci, Brandenburger-Moci)
Voronoi Diagrams And Delaunay Triangulations:
Voronoi Cell Definition: Vor(p) = {x : d(x,p) <= d(x,q) for all q in S}; convex polyhedron (intersection of halfspaces)
Delaunay Triangulation: dual of the Voronoi diagram; triangulation in which no point is inside the circumcircle of any triangle (empty circle property)
Delaunay Planar Counts: for n points in the plane with h on the convex hull, the Delaunay triangulation has 2n - 2 - h triangles and 3n - 3 - h edges (general position)
Voronoi Planar Counts: Voronoi diagram of n sites has at most 2n - 5 vertices and 3n - 6 edges (n >= 3); average number of Voronoi edges per cell is below 6
Voronoi Unbounded Cells: cells are unbounded iff the site is on the convex hull of the set
Delaunay Lifting Map: Delaunay triangulation of points in R**d is the projection of the lower convex hull of the lifted points (x, abs(x)**2) in R**(d+1) (Edelsbrunner-Seidel)
Delaunay Complexity Dimension d: the Delaunay triangulation of n points in R**d has complexity Theta(n**ceil(d/2)) worst case; Theta(n) for random or well-spread points
Delaunay Expected Planar: uniformly random points give expected degree of Voronoi cell 6 and expected Voronoi vertices count 2n
Delaunay Angle Optimality: the Delaunay triangulation maximizes the minimum angle among all triangulations of the point set (Lawson, Sibson)
Delaunay Flip Algorithm: Lawson flips from any triangulation terminate in O(n**2) flips with the Delaunay triangulation in the plane; not guaranteed to terminate in R**3
Delaunay Divide And Conquer: planar Delaunay in O(n log n) worst case (Guibas-Stolfi, Lee-Schachter); lower bound Omega(n log n) in algebraic decision tree via sorting
Fortune Sweepline: Voronoi diagram of n points in O(n log n) time and O(n) space (Fortune 1987)
Randomized Incremental Delaunay: expected O(n log n) in the plane and O(n**ceil(d/2)) in R**d (Clarkson-Shor, Guibas-Knuth-Sharir)
Bowyer-Watson Algorithm: insert a point by deleting all triangles whose circumcircle contains it and re-triangulating the hole; expected O(n log n) with random insertion
Constrained Delaunay: constrained Delaunay triangulation of a planar straight-line graph with n vertices is computed in O(n log n) (Chew)
Delaunay Refinement Ruppert: Ruppert's algorithm yields a mesh with minimum angle about 20.7 degrees (circumradius to shortest edge ratio sqrt(2)) and size within constant of optimal (local feature size)
Delaunay Refinement Chew: circumradius-to-shortest-edge bound B >= 1 gives min angle arcsin(1/(2B)); B = sqrt(2) in Ruppert gives 20.7 degrees (practice about 30 degrees)
Higher Order Voronoi: order-k Voronoi diagram has O(k*(n-k)) cells (Lee) and complexity O(k*n)
Farthest Point Voronoi: farthest point Voronoi diagram is a tree with O(n) complexity, computable in O(n log n)
Power Diagram: weighted Voronoi diagram with power distance abs(x-p)**2 - w_p; its dual is the regular (weighted Delaunay) triangulation
Alpha Complex: alpha shape of a point set is the subcomplex of the Delaunay triangulation of simplices with empty circumsphere radius at most alpha; filtration gives persistent homology
Voronoi Cell Area Sum: sum of the areas of cells equals the area of the domain; the first moment sum_p int_(Vor p) abs(x-p)**2 dx is the quantization energy minimized by centroidal Voronoi tessellations (Lloyd)
Lloyd Algorithm: alternates assigning points to Voronoi cells and moving sites to centroids; convergence to a critical point of the quantization energy (Du-Faber-Gunzburger)
Centroidal Voronoi Optimal In 2D: the optimal quantizer for uniform density in the plane is the hexagonal lattice (Fejes Toth, Newman) with second-moment constant 5/(36*sqrt3) = 0.0801875
Quantizer Constants: normalized second moment G of lattice quantizers: Z: 1/12 = 0.08333, A_2: 0.080188, A_3*: 0.078543, D_4: 0.076603, E_8: 0.071682, Leech: 0.065771
Nearest Neighbor Search Planar: point location in a Voronoi diagram answers nearest-neighbour queries in O(log n) with O(n) space after O(n log n) preprocessing
Voronoi Of Segments: Voronoi diagram of n disjoint segments has O(n) complexity with parabolic arcs and is computed in O(n log n)
Medial Axis: the medial axis of a simple polygon with n vertices is the Voronoi diagram of its boundary, a tree with O(n) arcs and computed in O(n log n) or O(n) (Chin-Snoeyink-Wang)
Convex Hull Complexity And Algorithms:
Convex Hull Plane Lower Bound: Omega(n log n) in the algebraic decision tree model; output-sensitive O(n log h) (Kirkpatrick-Seidel, Chan)
Graham Scan: convex hull of n points in the plane in O(n log n) time after sorting by angle
Jarvis March: gift wrapping in O(n*h) time with h hull vertices
Chan Algorithm: planar convex hull in O(n log h) time by combining grouping (size m) with Jarvis wrapping and the squaring trick m = 2**(2**t)
Quickhull: expected O(n log n), worst case O(n**2); Barber-Dobkin-Huhdanpaa generalization to d dimensions
Convex Hull 3D: convex hull of n points in R**3 in O(n log n) (Preparata-Hong divide and conquer) and O(n log h) (Chazelle-Matousek, Chan)
Convex Hull High Dimension: convex hull of n points in R**d takes Theta(n**floor(d/2)) worst case output and Chazelle's algorithm O(n log n + n**floor(d/2)) is optimal
Convex Hull Expected Size: for n uniform random points in a convex polygon the hull has expected Theta(log n) vertices; in a disc Theta(n**(1/3)); in a ball of R**d Theta(n**((d-1)/(d+1)))
Dual Hull Intersection: convex hull in the plane dual to intersection of halfplanes; halfspace intersection in R**d equal complexity by polarity
Linear Programming Fixed Dimension: Seidel's randomized incremental algorithm runs in expected O(d!*n); Clarkson and Matousek-Sharir-Welzl give subexponential bound O(d*n + exp(O(sqrt(d*log n))))
Smallest Enclosing Ball: Welzl's randomized algorithm computes the smallest enclosing ball in expected O((d+1)!*n) time; an LP-type problem of combinatorial dimension d+1
LP-Type Problems: problems with monotonicity and locality; combinatorial dimension delta; solved in expected O(delta**2*n + e**(O(sqrt(delta*log n)))) (Matousek-Sharir-Welzl)
Diameter Of Planar Set: the diameter of n points in the plane in O(n log n) by rotating calipers on the hull; in R**3 O(n log n) randomized (Clarkson-Shor), Omega(n log n) lower bound
Rotating Calipers: antipodal pairs of a convex n-gon computed in O(n); used for diameter, width, minimum bounding rectangle (Shamos, Toussaint)
Closest Pair: closest pair of n points in R**d in O(n log n) deterministic and O(n) expected time with hashing (Rabin, Khuller-Matias), Omega(n log n) in algebraic decision tree

==================== SIMPLICIAL AND CELL COMPLEXES: EULER CHARACTERISTIC, HOMOLOGY AND TOPOLOGICAL COMBINATORICS ====================

Simplicial Complex Basics:
Abstract Simplicial Complex: a family Delta of finite sets closed under taking subsets; dimension is max size minus 1; f_i counts i-dimensional faces
Geometric Realization: |Delta| is the union of geometric simplices; every abstract d-complex embeds in R**(2d+1)
Euler Characteristic Of Complex: chi(Delta) = sum_(i>=0) (-1)**i * f_i = sum_(i) (-1)**i * b_i (Euler-Poincare); Euler characteristic is independent of the field of coefficients
Reduced Euler Characteristic: reduced chi = chi - 1 = -f_(-1) + f_0 - f_1 + ..., equals sum (-1)**i * reduced b_i
Euler Characteristic Of Graph: chi(G) = V - E = b_0 - b_1, with b_1 = E - V + c the cyclomatic number (see Cycle Space in graph-theory)
Euler Characteristic Of Spheres: chi(S**n) = 1 + (-1)**n; of the torus 0; of RP**2 1; of the Klein bottle 0; of the closed orientable surface of genus g is 2 - 2g; non-orientable genus k gives 2 - k
Surface Classification: every closed connected surface is S**2, the connected sum of g tori, or the connected sum of k projective planes (Dyck-Mobius)
Surface Triangulation Edge Count: a triangulation of a closed surface with V vertices has E = 3*(V - chi), F = 2*(V - chi) so f_1 = 3*(f_0 - chi) and f_2 = 2*(f_0 - chi)
Heawood Bound: a triangulated closed surface with V vertices needs V >= (7 + sqrt(49 - 24*chi))/2 vertices (equality gives K_V embedding triangulation)
Heawood Formula: chromatic number of the surface of Euler characteristic chi < 2 is at most floor((7 + sqrt(49 - 24*chi))/2); equality except for the Klein bottle (Ringel-Youngs, Franklin) which needs 6
Csaszar Polyhedron: the 7-vertex triangulation of the torus has all 21 edges and 14 triangles, the Szilassi polyhedron is its dual with 7 mutually adjacent hexagonal faces
Szilassi Polyhedron: a toroidal polyhedron with 7 faces, each pair adjacent, V = 14, E = 21, F = 7
Sperner Lemma: any Sperner labeling of a triangulated n-simplex (labels in {0..n}, vertices on faces labelled from face vertices) has an odd number of fully labeled cells
Sperner To Brouwer: Sperner lemma implies Brouwer's fixed point theorem for the simplex by subdividing and compactness
KKM Lemma: if closed sets C_0..C_n cover the n-simplex and each face is covered by the corresponding C_i then the C_i have a common point
Nerve Theorem: for a finite cover of a space by closed convex sets (or contractible sets with contractible intersections) the nerve is homotopy equivalent to the union
Cech And Vietoris-Rips Complexes: Cech complex of balls radius r has simplices for subsets with common ball intersection; Rips complex has simplices for pairwise distance <= 2r; Rips(r) in Cech(r) in Rips(2r)
Jung Theorem: a set of diameter D in R**d lies in a ball of radius D*sqrt(d/(2*(d+1)))
Collapsibility: a complex that collapses to a point is contractible; the converse fails (Bing house, dunce hat)
Discrete Morse Theory: a discrete gradient pairs faces; critical cells number at least the sum of Betti numbers (weak Morse inequalities) and chi equals alternating count of critical cells (Forman)
Shellable Complex: a pure complex shellable when facets can be ordered with each F_j cap (earlier facets) pure of codimension 1; shellable implies homotopy equivalent to wedge of spheres
Vertex Decomposable Chain: vertex decomposable => shellable => sequentially Cohen-Macaulay; all strictly implied (Provan-Billera, Bjorner-Wachs)
Cohen-Macaulay Complex: Delta is CM over k when reduced homology of every link vanishes below top dimension; boundary of a polytope and matroid complexes are CM
Matroid Complex Shellable: the independence complex of any matroid is shellable (Bjorner), with h-vector (h_0,...,h_r) given by the Tutte polynomial coefficients: sum h_i x**(r-i) = T(x,1)-type relation (Brylawski)
Matroid Complex h-Vector: sum_(i) h_i * x**(r-i) = T_M(x,1) for the independence complex of M of rank r (Bjorner, Brylawski)
Betti Numbers From Boundary Matrices:
Betti Number Definition: b_k = dim ker(d_k) - dim im(d_(k+1)) with boundary matrices d_k: C_k -> C_(k-1)
Betti Rank Formula: b_k = f_k - rank(d_k) - rank(d_(k+1)) over a field
Torsion Example: RP**2 has H_1 = Z/2, so b_1 = 0 over Q but b_1 = 1 over GF(2)
Homology Of Spheres: H_k(S**n) = Z for k = 0, n and 0 otherwise
Homology Of Torus: H_0 = Z, H_1 = Z**2, H_2 = Z
Homology Of Klein Bottle: H_0 = Z, H_1 = Z + Z/2, H_2 = 0
Homology Of Genus g Surface: orientable: Z, Z**(2g), Z; non-orientable genus k: Z, Z**(k-1) + Z/2, 0
Homology Of Projective Spaces: H_*(RP**n; Z): Z, Z/2, 0, Z/2, ..., top Z if n odd, 0 if n even
Homology Of Complex Projective Space: H_(2k)(CP**n) = Z for 0 <= k <= n, zero in odd degrees; chi(CP**n) = n+1
Homology Of Wedge: reduced homology of a wedge sum is the direct sum of reduced homologies
Homology Of Product: Kunneth: H_n(X x Y; F) = sum_(i+j=n) H_i(X;F) tensor H_j(Y;F) over a field F
Homology Of Complete Graph: K_n has b_1 = C(n-1,2) and chi = n - n(n-1)/2
Homology Of Full Skeleton: the full k-skeleton of the n-simplex has b_k = C(n,k+1) and b_0 = 1 (all other Betti zero)
Homology Of Simplex Boundary: boundary of the n-simplex is S**(n-1): b_0 = 1 and b_(n-1) = 1
Homology Of Cross-Polytope: boundary complex of the d-dimensional cross-polytope is S**(d-1)
Euler Characteristic Of Product: chi(X x Y) = chi(X)*chi(Y); chi of a connected sum of closed n-manifolds M # N is chi(M) + chi(N) - 2 for n even
Euler Characteristic Inclusion Exclusion: chi(A union B) = chi(A) + chi(B) - chi(A cap B)
Euler Characteristic Of Covering: chi of an m-sheeted cover is m*chi
Gauss-Bonnet Combinatorial: for a triangulated closed surface sum over vertices of (6 - deg v) = 6*chi; discrete curvature sum 2*pi*chi
Descartes Angle Deficit: for a convex 3-polytope the sum over vertices of (2*pi - sum of face angles at v) = 4*pi
Betti Of Independence Complex Of Graphs: independence complex of the cycle C_n has homotopy type S**(k-1) wedge S**(k-1) for n = 3k and S**(k-1) for n = 3k+-1 (Kozlov)
Betti Of Matching Complex: the matching complex of K_(2m) has torsion in H_*; homology of M_n known (Bjorner-Lovasz-Vrecica-Zivaljevic)
Homotopy Type Of Complete Bipartite Matching: chessboard complex M_(m,n) is (nu-2)-connected for nu = min(m, n, floor((m+n+1)/3)) (Bjorner et al.)
Order Complex Of Boolean Lattice: the order complex of the proper part of B_n is the barycentric subdivision of the boundary of the (n-1)-simplex, homeomorphic to S**(n-2)
Mobius Function And Homology: for a bounded poset mu(0,1) = reduced chi of the order complex of the open interval (P. Hall)
Mobius Function Of Boolean Lattice: mu(A,B) = (-1)**(abs(B) - abs(A)) for A subset B
Mobius Function Of Partition Lattice: mu(0,1) of Pi_n is (-1)**(n-1)*(n-1)!
Mobius Function Of Subspace Lattice: mu(0,V) of the lattice of subspaces of F_q**n is (-1)**n*q**C(n,2)
Mobius Function Of Divisor Lattice: mu(1,n) = (-1)**k if n is a product of k distinct primes, 0 if n has a square factor
Computed Betti Number Tables:
Borsuk Ulam Combinatorial: Tucker lemma, any antipodal triangulation labelling with +-1..+-n has a complementary edge (Tucker 1946), equivalent to Borsuk-Ulam
Ham Sandwich By Tucker: the ham sandwich theorem for point sets is equivalent to a Tucker-type labeling statement
Alon Necklace Theorem: for q thieves (q-1)*k cuts suffice and are necessary (Alon 1987, topological proof using Borsuk-Ulam generalizations)
Fair Division Cake Theorem: envy-free division of the cake among 3 agents with 2 cuts exists (Stromquist, Su via Sperner)
Rental Harmony: for n tenants and n rooms an envy-free assignment with rent split exists (Su, Sperner-based)
Hex Theorem: exactly one player wins on a filled Hex board; equivalent to Brouwer in dimension 2 (Gale)
Goldberg Coxeter Triangulation: geodesic polyhedra from Goldberg-Coxeter construction GC(a,b) have 10*(a**2 + a*b + b**2) + 2 vertices, 30*(a**2 + a*b + b**2) edges and 20*(a**2+a*b+b**2) faces for icosahedral T = a**2 + a*b + b**2
Goldberg Polyhedra Data: the dual pentagon/hexagon polyhedron with T = a**2+a*b+b**2 has 10*T+2 faces (12 pentagons, 10*(T-1) hexagons), 30*T edges and 20*T vertices (Goldberg 1937)
Fullerene Counts: a fullerene C_n has exactly 12 pentagons and n/2 - 10 hexagons; isomer counts for n = 20, 24, 26, 28, 30, 32, 34, 36 are 1, 1, 1, 2, 3, 6, 6, 15 (OEIS A007894)

Betti Numbers And Euler Characteristic Table:
| Simplicial complex | f-vector, Betti numbers over Q (b0,b1,...), over GF(2), Euler characteristic chi |
|---|---|
| **Spheres and skeleta** | |
| 5-vertex 1-sphere (pentagon) | f = (5, 5), b over Q = (1, 1), b over GF(2) = (1, 1), chi = 0 |
| boundary of tetrahedron (S2) | f = (4, 6, 4), b over Q = (1, 0, 1), b over GF(2) = (1, 0, 1), chi = 2 |
| boundary of 4-simplex (S3) | f = (5, 10, 10, 5), b over Q = (1, 0, 0, 1), b over GF(2) = (1, 0, 0, 1), chi = 0 |
| boundary of 5-simplex (S4) | f = (6, 15, 20, 15, 6), b over Q = (1, 0, 0, 0, 1), b over GF(2) = (1, 0, 0, 0, 1), chi = 2 |
| octahedron boundary (S2) | f = (6, 12, 8), b over Q = (1, 0, 1), b over GF(2) = (1, 0, 1), chi = 2 |
| **Surfaces and graphs** | |
| 7-vertex torus (Csaszar-Mobius triangulation) | f = (7, 21, 14), b over Q = (1, 2, 1), b over GF(2) = (1, 2, 1), chi = 0 |
| 6-vertex real projective plane | f = (6, 15, 10), b over Q = (1, 0, 0), b over GF(2) = (1, 1, 1), chi = 1 |
| K4 graph (1-skeleton of tetrahedron) | f = (4, 6), b over Q = (1, 3), b over GF(2) = (1, 3), chi = -2 |
| K5 graph | f = (5, 10), b over Q = (1, 6), b over GF(2) = (1, 6), chi = -5 |
| K_(3,3) graph | f = (6, 9), b over Q = (1, 4), b over GF(2) = (1, 4), chi = -3 |
| full 2-skeleton of 4-simplex | f = (5, 10, 10), b over Q = (1, 0, 4), b over GF(2) = (1, 0, 4), chi = 5 |
| full 3-skeleton of 5-simplex | f = (6, 15, 20, 15), b over Q = (1, 0, 0, 5), b over GF(2) = (1, 0, 0, 5), chi = -4 |
| two filled triangles sharing a vertex | f = (5, 6, 2), b over Q = (1, 0, 0), b over GF(2) = (1, 0, 0), chi = 1 |
| two triangles sharing a vertex (edges only) | f = (5, 6), b over Q = (1, 2), b over GF(2) = (1, 2), chi = -1 |

Tutte Polynomial Table (Computed By Subset Expansion):
| Matroid | T(x,y), number of bases T(1,1), independent sets T(2,1), spanning sets T(1,2), T(2,2) |
|---|---|
| **Named and graphic matroids** | |
| uniform U_(2,4) | T = x**2 + y**2 + 2*x + 2*y; bases 6, independent sets 11, spanning sets 11 |
| uniform U_(2,5) | T = y**3 + x**2 + 2*y**2 + 3*x + 3*y; bases 10, independent sets 16, spanning sets 26 |
| uniform U_(3,5) | T = x**3 + 2*x**2 + y**2 + 3*x + 3*y; bases 10, independent sets 26, spanning sets 16 |
| uniform U_(3,6) | T = x**3 + y**3 + 3*x**2 + 3*y**2 + 6*x + 6*y; bases 20, independent sets 42, spanning sets 42 |
| uniform U_(4,8) | T = x**4 + y**4 + 4*x**3 + 4*y**3 + 10*x**2 + 10*y**2 + 20*x + 20*y; bases 70, independent sets 163, spanning sets 163 |
| M(K3) triangle | T = x**2 + x + y; bases 3, independent sets 7, spanning sets 4 |
| M(K4) | T = x**3 + y**3 + 3*x**2 + 4*x*y + 3*y**2 + 2*x + 2*y; bases 16, independent sets 38, spanning sets 38 |
| M(K5) | T = y**6 + 4*y**5 + x**4 + 5*x*y**3 + 10*y**4 + 6*x**3 + 10*x**2*y + 15*x*y**2 + 15*y**3 + 11*x**2 + 20*x*y + 15*y**2 + 6*x + 6*y; bases 125, independent sets 291, spanning sets 728 |
| M(K_(3,3)) | T = x**5 + 4*x**4 + y**4 + 10*x**3 + 9*x**2*y + 6*x*y**2 + 5*y**3 + 11*x**2 + 15*x*y + 9*y**2 + 5*x + 5*y; bases 81, independent sets 328, spanning sets 205 |
| M(C5) cycle on 5 edges | T = x**4 + x**3 + x**2 + x + y; bases 5, independent sets 31, spanning sets 6 |
| Fano matroid F7 | T = y**4 + x**3 + 3*y**3 + 4*x**2 + 7*x*y + 6*y**2 + 3*x + 3*y; bases 28, independent sets 57, spanning sets 92 |
| non-Fano matroid F7- | T = y**4 + x**3 + 3*y**3 + 4*x**2 + 6*x*y + 6*y**2 + 4*x + 4*y; bases 29, independent sets 58, spanning sets 93 |
| Vamos matroid V8 | T = x**4 + y**4 + 4*x**3 + 4*y**3 + 10*x**2 + 5*x*y + 10*y**2 + 15*x + 15*y; bases 65, independent sets 158, spanning sets 158 |

==================== MATROIDS: AXIOMS, CRYPTOMORPHISMS, OPERATIONS AND EXAMPLES ====================

Axiom Systems:
Independent Set Axioms: a family I of subsets of E is the independent sets of a matroid iff (I1) empty set in I, (I2) subsets of members are in I, (I3) if A, B in I with abs(A) < abs(B) then some x in B - A has A + x in I
Base Axioms: a nonempty family B is the bases of a matroid iff for A, B in B and x in A - B there is y in B - A with (A - x) + y in B (basis exchange)
Strong Base Exchange: for bases A, B and x in A - B there is y in B - A with both (A - x) + y and (B - y) + x bases (symmetric exchange, Brualdi)
Circuit Axioms: a family C of nonempty subsets is the circuits of a matroid iff no member contains another (C2) and for distinct C1, C2 in C and e in C1 cap C2, C1 union C2 - e contains a circuit (C3, circuit elimination)
Strong Circuit Elimination: for circuits C1 != C2, e in C1 cap C2 and f in C1 - C2 there is a circuit C with f in C subset C1 union C2 - e
Rank Axioms: r: 2**E -> Z>=0 is a matroid rank function iff r(empty) = 0, r(A) <= r(A + x) <= r(A) + 1 (unit increase) and submodular r(A cup B) + r(A cap B) <= r(A) + r(B)
Rank Submodular Equivalent: matroid rank is the unique integer submodular, monotone, normalized function with r(A) <= abs(A)
Closure Axioms: cl: 2**E -> 2**E is a matroid closure iff A subset cl(A), cl(cl(A)) = cl(A), A subset B => cl(A) subset cl(B), and exchange: x not in cl(A), x in cl(A + y) imply y in cl(A + x)
Flat Axioms: a family F of subsets is the flats of a matroid iff E in F, F closed under intersection, and for F in F the sets covering F partition E - F
Hyperplane Axioms: a family H of proper subsets is the hyperplanes iff no member contains another and for H1 != H2 in H and e not in H1 union H2 there is H3 in H with (H1 cap H2) + e subset H3
Spanning Set Axioms: spanning sets are the supersets of bases; a set is spanning iff its closure is E
Greedy Algorithm Axiom: a hereditary family I is a matroid independence system iff the greedy algorithm finds a max weight independent set for every nonnegative weight function (Rado-Edmonds)
Matroid Rank Value: r(M) = size of every basis; r(A) = max abs(I) over independent I subset A
Cryptomorphism Counts: independent sets, bases, circuits, rank, closure, flats, hyperplanes, spanning sets, open sets, cocircuits, and the greedy axiom are cryptomorphic descriptions of the same object
Loop And Coloop: loop is an element in no basis (a circuit of size 1); coloop (isthmus) is an element in every basis
Parallel Elements: two non-loop elements are parallel if they form a circuit of size 2; parallelism is an equivalence relation on non-loops
Simple Matroid: no loops and no parallel pairs; every matroid has a simplification (delete loops, keep one element per parallel class) with the same lattice of flats
Matroid Connectivity: M is connected if every pair of elements lies in a common circuit; every matroid is a direct sum of connected components
Direct Sum: M1 + M2 has independent sets I1 union I2 with Ii independent in Mi; rank is additive
Matroid Duality And Minors:
Dual Matroid: M* has bases {E - B : B a basis of M}; rank r*(A) = abs(A) - r(M) + r(E - A); (M*)* = M
Dual Circuits: circuits of M* are the cocircuits of M (minimal sets meeting every basis, complements of hyperplanes)
Dual Rank: r(M) + r(M*) = abs(E)
Planar Graph Duality: for a connected planar graph G with plane dual G*, M(G*) = M(G)* (Whitney)
Whitney Planarity: a graph is planar iff its cycle matroid has a graphic dual (equivalently the dual of M(G) is graphic)
Deletion And Contraction: M \ e has independent sets of M avoiding e; M / e has independent sets I with I + e independent (for non-loop e); (M \ e)* = M* / e
Minor: a minor is obtained by sequence of deletions and contractions in any order
Excluded Minor U_(2,4): a matroid is binary iff it has no U_(2,4)-minor (Tutte 1958)
Excluded Minors Regular: a matroid is regular (representable over every field) iff it has no U_(2,4), F7 or F7*-minor (Tutte)
Excluded Minors Graphic: a matroid is graphic iff it has none of U_(2,4), F7, F7*, M*(K5), M*(K_(3,3)) as a minor (Tutte 1959)
Excluded Minors Cographic: cographic iff none of U_(2,4), F7, F7*, M(K5), M(K_(3,3)) as a minor
Excluded Minors Ternary: a matroid is representable over GF(3) iff no U_(2,5), U_(3,5), F7 or F7* as a minor (Reid, Bixby, Seymour)
Excluded Minors GF(4): exactly 7 excluded minors for GF(4) representability (Geelen-Gerards-Kapoor 2000): U_(2,6), U_(4,6), P_6, F7-, (F7-)*, P_8, P_8''
Excluded Minors GF(5): conjecture finitely many (Rota's conjecture) known for GF(4), proven for all finite fields by Geelen-Gerards-Whittle (announced, 2014, not fully published)
Rota Conjecture: for each finite field F there are only finitely many excluded minors for F-representability (Geelen-Gerards-Whittle)
Excluded Minors Real: representability over the reals has infinitely many excluded minors (including non-Pappus, Vamos); no finite characterization
Matroid Representability:
Linear Representation: M[A] on the columns of a matrix A over a field F with independent sets the linearly independent column sets
Representable Matroid Dual: if M is represented by [I | D] then M* is represented by [-D^T | I]
Binary Matroid: representable over GF(2); circuit space is the cycle space; symmetric difference of circuits is a disjoint union of circuits
Binary Characterizations: M binary iff no U_(2,4)-minor iff the symmetric difference of two circuits contains a circuit iff every circuit meets every cocircuit in an even number of elements
Ternary Matroid Uniqueness: a ternary matroid has at most one representation over GF(3) up to projective equivalence (Brylawski-Lucas)
Binary Representation Uniqueness: a binary matroid has a unique representation over GF(2) up to row operations (Brylawski-Lucas)
Regular Matroid: representable over all fields; equivalent to totally unimodular matrix representation (Tutte)
Totally Unimodular Matrix: every square submatrix has determinant 0, +1 or -1; network matrices, incidence matrices of bipartite graphs and directed graphs are examples
Seymour Decomposition: every regular matroid is built from graphic, cographic and the exceptional matroid R10 by 1-, 2- and 3-sums (Seymour 1980)
R10 Matroid: the regular matroid on 10 elements rank 5 with automorphism group of order 320 (not graphic or cographic)
Graphic Matroid: cycle matroid M(G) with E as edges, independent sets the forests, rank r(A) = abs(V) - number of components of (V,A), circuits the cycles
Graphic Matroid Rank: r(M(G)) = n - c(G) for a graph with n vertices and c components
Graphic Matroid Duality: bonds (minimal cuts) are the circuits of the dual (cographic matroid)
Cographic Matroid: M*(G) with circuits the bonds; independent sets are edge sets whose removal leaves G connected
Bicircular Matroid: independent sets are edge sets each component with at most one cycle; rank is n minus the number of acyclic components
Frame Matroid: gain-graph matroids including signed-graphic matroid (Zaslavsky), with independent sets balanced-cycle-free ones
Transversal Matroid: independent sets of E that are partial transversals (matched into) of a set system A_1..A_m; rank given by the deficiency form of Hall's theorem (Edmonds-Fulkerson)
Gammoid: independent sets are the sets linkable by vertex-disjoint paths from a fixed set S in a digraph; duals of transversal matroids are strict gammoids
Strict Gammoid Duality: strict gammoids are exactly the duals of transversal matroids (Ingleton-Piff, Mason)
Laminar Matroid: independent sets I with abs(I cap A) <= c(A) on a laminar family; includes partition matroid
Partition Matroid: independent sets are subsets with at most k_i elements from each block of a partition, a direct sum of uniform matroids
Uniform Matroid: U_(r,n) has all subsets of size at most r independent; bases C(n,r); circuits are the (r+1)-subsets
Uniform Matroid Rank Duals: U_(r,n)* = U_(n-r,n); U_(n,n) free matroid (all elements coloops), U_(0,n) loops
Uniform Matroid Minors: U_(r,n) \ e = U_(r,n-1) and U_(r,n) / e = U_(r-1,n-1) for 0 < r < n
Free Matroid: all subsets independent; r(A) = abs(A)
Binary Uniform Matroids: U_(0,n), U_(n,n), U_(1,n) (n>=1), U_(n-1,n) and U_(2,3) are binary; U_(2,4) is the smallest non-binary matroid (excluded minor)
Algebraic Matroid: independent sets are algebraically independent sets of elements of a field extension; linear matroids over char 0 are algebraic
Vamos Matroid: rank 4 on 8 elements, 65 bases (70 four-sets minus 5 circuit-hyperplanes), not representable over any field (Ingleton inequality fails)
Fano Matroid F7: rank 3 on 7 points, 7 three-point lines, 28 bases; binary representable but over GF(2) only and over fields of characteristic 2
Non-Fano Matroid F7-: Fano with one line relaxed, representable over every field except characteristic 2; 29 bases
Pappus Matroid: rank 3 on 9 points with 9 lines; representable over every field with a commutative structure, non-Pappus is not representable over any field
Non-Pappus Matroid: Pappus matroid with one 3-point line relaxed; representable only over skew fields (division rings noncommutative)
Desargues Matroid: rank 3 on 10 points with 10 lines of 3 points; representable over every field and division ring, not over projective planes failing Desargues
Perles Configuration Matroid: rank 3 on 9 points forming a configuration representable only with irrational coordinates (involving sqrt 5)
Matroid Rank And Lattice Of Flats:
Geometric Lattice: the lattice of flats of a simple matroid; finite atomistic semimodular lattice (equivalently a geometric lattice)
Geometric Lattice Rank Function: rank of a flat is its matroid rank; semimodular r(x) + r(y) >= r(x meet y) + r(x join y)
Whitney Numbers First Kind: w_k = sum over flats F of rank k of mu(0,F); signs alternate; the characteristic polynomial chi_M(t) = sum_k w_k * t**(r - k)
Whitney Numbers Second Kind Matroid: W_k = number of flats of rank k; Dowling-Wilson top-heavy bound W_k <= W_(r-k) for 0 <= k <= r/2
Heron-Rota-Welsh Conjecture: the coefficients of the characteristic polynomial of a matroid, in absolute value, form a log-concave sequence (Adiprasito-Huh-Katz 2018 via Hodge theory for matroids)
Rota Top-Heavy Conjecture: the Whitney numbers of the second kind of a geometric lattice are unimodal (Huh-Wang for representable ones; general: Braden-Huh-Matherne-Proudfoot-Wang 2020)
Matroid Basis Exchange Graph: bases adjacent when they differ by one exchange; connected with diameter r*(n - r) at most and the basis graph of a matroid is Hamiltonian (Holzmann-Harary)
Basis Graph Diameter: the diameter of the basis graph of a matroid equals max over bases pairs of abs(B1 - B2)
Matroid Counts And Small Matroids:
Matroid Count Labelled: number of matroids on a labelled ground set of size n = 0..5: 1, 2, 5, 16, 68, 406 (OEIS A058673), n = 6: 3807, n = 7: 75164
Matroid Count Unlabelled: number of matroids on n = 0..9 elements up to isomorphism: 1, 2, 4, 8, 17, 38, 98, 306, 1724, 383172 (OEIS A055545; Mayhew-Royle 2008 for n = 9)
Simple Matroid Count Unlabelled: simple matroids on n = 0..9 elements: 1, 1, 1, 2, 4, 9, 26, 101, 950, 376467 (OEIS A002773 variant; n=9: 376467)
Knuth Lower Bound: number of matroids on n elements is at least 2**(C(n,n/2)/n) (Knuth 1974); upper bound doubly exponential 2**(O(C(n,n/2)*log n/n)) (Bansal-Pendavingh-van der Pol)
Paving Matroid: all circuits of size at least r (every (r-1)-subset independent); sparse paving: also the circuit-hyperplanes pairwise intersect in at most r-2 elements
Sparse Paving Relaxation: relaxing a circuit-hyperplane of a matroid yields a matroid with one more basis; Vamos and F7- are relaxations of rank-4/3 matroids
Johnson Graph Paving: sparse paving matroids of rank r on n elements correspond to independent sets of the Johnson graph J(n,r); Graham-Sloane bound C(n,r)/n for packing
Circuit Hyperplane Relaxation: M relaxing a circuit-hyperplane H gives M' with bases B(M) + H; Tutte polynomial T_M' = T_M - xy + x + y
Tutte Polynomial Relaxation Formula: relaxing a circuit-hyperplane changes T by x + y - x*y (Merino-de Mier-Noy)
Matroid Greedy Algorithm And Optimization:
Greedy Algorithm Matroid: sort elements by weight descending and add each if independence is preserved; returns a maximum weight basis; cost O(m log m + m * oracle)
Greedy Optimality Theorem: the greedy algorithm solves max weight independent set for every weight function iff the system is a matroid (Rado, Edmonds)
Kruskal As Greedy: minimum spanning tree is the greedy algorithm on the graphic matroid, O(m log n) with union-find
Matroid Base Polytope: conv of incidence vectors of bases = {x : x(A) <= r(A) for all A, x(E) = r(E), x >= 0} (Edmonds); vertices are the bases and edges are basis exchanges
Matroid Independence Polytope: P_I = {x >= 0 : x(A) <= r(A) for all A subset E} has integer vertices (the independent set incidence vectors)
Matroid Polytope Facets: facets of the base polytope of a connected matroid correspond to flats F with M|F and M/F connected plus coloop-free constraints (Feichtner-Sturmfels)
Matroid Intersection Theorem: max abs(I) over common independent sets I of M1, M2 equals min over A subset E of r1(A) + r2(E - A) (Edmonds)
Matroid Intersection Algorithm: augmenting path in the exchange graph; O(n*r**1.5)-type oracle calls with the Cunningham approach, O(n*r**2) with Edmonds
Weighted Matroid Intersection: max weight common independent set found by weight-splitting or shortest augmenting paths (Frank)
Matroid Intersection Polytope: P_I(M1) intersect P_I(M2) is integral (Edmonds), a total dual integrality statement
Matroid Union Theorem: M1 v M2 with independent sets I1 union I2 is a matroid with rank r(A) = min over B subset A of (r1(B) + r2(B) + abs(A - B)) (Nash-Williams, Edmonds)
Rado Theorem: a family of sets A_1..A_m has an independent transversal iff for every J subset {1..m}, r(union_(j in J) A_j) >= abs(J)
Matroid Partition: ground set partitioned into k independent sets iff abs(A) <= k*r(A) for all A (Edmonds); graph arboricity via Nash-Williams
Nash-Williams Arboricity: the minimum number of forests covering the edges of G is max over subgraphs H of ceil(e(H)/(v(H) - 1))
Nash-Williams Tutte Tree Packing: G has k edge-disjoint spanning trees iff for every partition P of V the number of edges between parts is at least k*(abs(P) - 1) (Tutte 1961, Nash-Williams 1961)
Matroid Base Packing Covering: a matroid has k disjoint bases iff abs(E - A) >= k*(r(M) - r(A)) for all A (Edmonds)
Submodular Function Minimization: matroid polytope membership reduces to min over A of r(A) - x(A) (polynomial by Grotschel-Lovasz-Schrijver or combinatorial Schrijver/Iwata-Fleischer-Fujishige)
Matroid Secretary Problem: online selection from a matroid with random order; constant competitive algorithm known for graphic, transversal, laminar; general matroids O(log log r) competitive (Lachish, Feldman-Svensson-Zenklusen)
Matroid Parity: given pairs of elements, find the largest set of pairs whose union is independent; polynomial for linear matroids (Lovasz 1980) and exponential in the oracle model (Jensen-Korte)
Matroid Parity Cost: Lovasz matroid parity for linear matroids in O(m*r**omega) via algebraic algorithms (Gabow-Stallmann, Cheung-Lau-Leung)
Tutte Polynomial And Matroid Invariants:
Tutte Polynomial Definition: T_M(x,y) = sum over A subset E of (x-1)**(r(E) - r(A)) * (y-1)**(abs(A) - r(A))
Tutte Polynomial Deletion-Contraction: T_M = T_(M\e) + T_(M/e) for e neither loop nor coloop; T_M = x*T_(M/e) for a coloop e; T_M = y*T_(M\e) for a loop e (Tutte-Grothendieck)
Tutte Polynomial Recipe Theorem: any function satisfying the deletion-contraction with a, b parameters is an evaluation of the Tutte polynomial (Brylawski)
Tutte Polynomial Duality: T_(M*)(x,y) = T_M(y,x)
Tutte Polynomial Direct Sum: T_(M1+M2) = T_M1 * T_M2
Tutte Polynomial Bases: T_M(1,1) = number of bases; T_M(2,1) = number of independent sets; T_M(1,2) = number of spanning sets; T_M(2,2) = 2**abs(E)
Tutte Polynomial Forests: T_G(2,1) = number of forests of G, T_G(1,2) = number of connected spanning subgraphs, T_G(1,1) = number of spanning trees
Tutte Polynomial Acyclic Orientations: T_G(2,0) = number of acyclic orientations; T_G(0,2) = number of totally cyclic orientations; T_G(1,0) = acyclic orientations with unique fixed source
Tutte Polynomial Chromatic: chromatic polynomial chi_G(t) = (-1)**(n-c) * t**c * T_G(1-t, 0)
Tutte Polynomial Flow Polynomial: flow polynomial F_G(t) = (-1)**(e-n+c) * T_G(0, 1-t)
Tutte Polynomial Reliability: all-terminal reliability R(p) = (1-p)**(n-1)*p**(e-n+1) * T_G(1, 1/p)
Tutte Polynomial Jones Polynomial: Jones polynomial of an alternating knot is T_G(-t, -1/t) up to a monomial, G the Tait graph (Thistlethwaite)
Tutte Polynomial Complexity: evaluating the Tutte polynomial of a graph is #P-hard except along (x-1)(y-1) = 1 and at (1,1), (-1,-1), (0,-1), (-1,0), (i,-i), (j, j**2), (j**2, j) (Jaeger-Vertigan-Welsh)
Crapo Beta Invariant: beta(M) = t_(1,0) = t_(0,1); beta = 0 iff M disconnected or a loop or coloop; beta(M) = 1 iff M is series-parallel
Series-Parallel Matroids: a connected matroid with beta = 1 is exactly a series-parallel network matroid; no U_(2,4), M(K4) minor (Brylawski)
Tutte Activity Expansion: T_M(x,y) = sum over bases B of x**i(B) * y**e(B) with internal and external activity (Tutte, Crapo)
Tutte Polynomial Of Uniform: T_(U_(r,n))(x,y) = sum_(i=1..r) C(n-i-1,r-i)*x**i + sum_(j=1..n-r) C(n-j-1,n-r-j)*y**j for 0 < r < n
Tutte Polynomial Of Cycle: T_(C_n)(x,y) = x**(n-1) + x**(n-2) + ... + x + y
Matroid Characteristic Polynomial: chi_M(t) = (-1)**r(M) * T_M(1-t, 0) = sum over A subset E of (-1)**abs(A) * t**(r(M) - r(A))
Matroid Characteristic Polynomial Factor: (t - 1) divides chi_M(t) for a matroid with at least one element and no loops
Matroid Characteristic Polynomial Free: supersolvable (modular chain) lattices factor chi(t) = prod (t - e_i) with positive integer roots (Stanley)
Orlik-Solomon Matroid Link: Poincare polynomial of an arrangement complement is the characteristic polynomial pi(t) = (-t)**r * chi(-1/t) of the matroid of normals
Matroid Broken Circuit Complex: the broken circuit complex has f-vector given by abs(Whitney numbers of the first kind) (Whitney, Rota, Wilf)
Broken Circuit Theorem: chi_M(t) = sum_(k) (-1)**k * (number of k-subsets of E containing no broken circuit) * t**(r - k) (Whitney)
Bjorner NBC Basis: nbc bases (bases with no broken circuit) count abs(T_M(1,0)) equal the number of regions beyond the bounded count

==================== ORIENTED MATROIDS, POLYMATROIDS AND RELATED STRUCTURES ====================

Oriented Matroid Axioms:
Chirotope Definition: chi: E**r -> {-1, 0, +1} is the chirotope of a rank r oriented matroid if it is alternating, not identically zero, and satisfies the 3-term Grassmann-Plucker relations (and the underlying support defines a matroid)
Chirotope Of Vector Configuration: chi(i_1..i_r) = sign det(v_(i_1), ..., v_(i_r)) for vectors v_i in R**r
Signed Circuits: circuits C = (C+, C-) with C = -C allowed; elimination for oriented circuits and symmetry axioms (Bland-Las Vergnas, Folkman-Lawrence)
Covectors And Topes: covectors are sign vectors of linear functionals on the vector configuration; topes are the maximal covectors (regions of the central arrangement)
Topes Count: the number of topes of a rank r oriented matroid of n elements in general position is 2*sum_(i=0..r-1) C(n-1,i) (Cover, Buck)
Folkman-Lawrence Topological Representation: every oriented matroid is represented by an arrangement of pseudospheres in S**(r-1) (Folkman-Lawrence 1978)
Euclidean Oriented Matroid: pseudoline arrangement in the plane corresponds to a rank 3 oriented matroid with a distinguished element at infinity
Realizable Oriented Matroids: non-realizable examples: rank 3 non-Pappus and Ringel configuration with 9 pseudolines; every rank 3 oriented matroid with at most 8 elements is realizable (Goodman-Pollack)
Smallest Non-Realizable Oriented Matroid: the smallest non-realizable (simple) rank 3 oriented matroid has 9 elements (non-Pappus)
Mnev Universality: realization spaces of rank 3 oriented matroids can be homotopy equivalent to any primary semialgebraic set over Z (Mnev 1988)
Realizability Complexity: deciding realizability of an oriented matroid is complete for the existential theory of the reals (Mnev, Shor, Richter-Gebert)
Oriented Matroid Duality: the dual of an oriented matroid has chirotope chi*(i_1..i_(n-r)) = sign(sigma) chi(complement); vectors and covectors interchange
Sign Vector Composition: X o Y has X_e if X_e != 0 else Y_e; covectors are closed under composition
Oriented Matroid Elimination: for covectors X, Y and e with X_e = -Y_e != 0 there is a covector Z with Z_e = 0 and Z_f = (X o Y)_f where X_f != -Y_f
Oriented Matroid Bland Lemma: the signed circuits meet the covectors orthogonally (orthogonality: supports meeting in a nonempty set have sign agreeing and disagreeing elements)
Oriented Matroid Linear Programming: the simplex pivot rule of Bland (smallest index) terminates without cycling for any oriented matroid program
Bland Rule: choose the lowest index entering and leaving variable among eligible; guarantees finite termination of the simplex method on degenerate problems
Oriented Matroid Programming Hirsch: oriented matroid programming with the simplex method has exponential diameter-type lower bounds under arbitrary pivots; the combinatorial analog of Hirsch fails (Santos)
Oriented Matroid Higher Bruhat: single-element extensions of the alternating oriented matroid correspond to elements of the higher Bruhat order B(n, k) (Manin-Schechtman, Ziegler)
Zonotopal Tilings And Oriented Matroids: fine zonotopal tilings of a zonotope Z(V) are in bijection with single-element liftings of the oriented matroid of V (Bohne-Dress theorem)
Bohne-Dress Theorem: zonotopal tilings of the zonotope Z(V) correspond bijectively to one-element liftings of the oriented matroid of V
Oriented Matroid Higher Order: positroids are oriented matroids whose maximal minors are all nonnegative; they stratify the totally nonnegative Grassmannian (Postnikov)
Totally Nonnegative Grassmannian: Gr(k,n) with all Plucker coordinates >= 0; cells indexed by Le-diagrams (Postnikov) and cluster structure of Gr(2,n) triangulations
Gr(2,n) Cluster Algebra: cluster variables correspond to diagonals of the n-gon; clusters to triangulations (Catalan(n-2) clusters)
Amplituhedron: image of the totally nonnegative Grassmannian under positive linear map; geometric formulation of scattering amplitudes (Arkani-Hamed-Trnka)
Polymatroids And Submodular Systems:
Polymatroid: f: 2**E -> R>=0 with f(empty) = 0, monotone and submodular; polymatroid polytope P_f = {x >= 0 : x(A) <= f(A)}
Polymatroid Greedy: max c.x over P_f solved by the greedy algorithm sorting c decreasingly; vertices are integral for integer f (Edmonds)
Polymatroid Intersection: max x(E) over P_f cap P_g equals min over A of f(A) + g(E - A) (Edmonds)
Submodular Polyhedron: P(f) = {x : x(A) <= f(A) for all A}; base polyhedron B(f) = P(f) cap {x(E) = f(E)} has vertices from greedy chains (Edmonds-Lovasz-Fujishige)
Lovasz Extension: f^(x) = sum_i x_(pi(i)) * (f(S_i) - f(S_(i-1))) is convex iff f is submodular; minimization of submodular f equals minimization of f^ over [0,1]**n
Submodular Minimization Algorithms: Grotschel-Lovasz-Schrijver ellipsoid, Iwata-Fleischer-Fujishige and Schrijver combinatorial algorithms in O(n**5*EO + n**6); Lee-Sidford-Wong cutting plane O(n**3*log**2 n*EO + n**4*polylog)
Submodular Maximization Greedy: monotone submodular maximization under a cardinality constraint is approximated within 1 - 1/e by greedy (Nemhauser-Wolsey-Fisher), tight unless P = NP (Feige)
Submodular Matroid Constraint: continuous greedy plus pipage/swap rounding gives 1 - 1/e for monotone submodular maximization over a matroid (Calinescu-Chekuri-Pal-Vondrak)
Delta-Matroid: family of feasible sets F with symmetric exchange: for A, B in F and x in A delta B there is y in A delta B with A delta {x,y} in F (Bouchet)
Delta-Matroid Examples: even delta-matroids include the skew-symmetric matrix principal-minor delta-matroid and the matchable-sets delta-matroid of a graph (sets of vertices coverable by matching)
Greedoid: set system (E,F) with accessibility and exchange; includes matroids, antimatroids (convex geometries) and branching greedoids (Korte-Lovasz)
Antimatroid: greedoid closed under union; equivalent to convex geometry with the anti-exchange closure; examples: convex sets of points, shelling of posets
Convex Geometry: closure with the anti-exchange property; extreme points and Krein-Milman type properties; Caratheodory number
Valuated Matroid: function omega on bases satisfying valuated exchange; tropical Plucker vectors (Dress-Wenzel)
Tropical Linear Space: tropicalization of a linear space is a polyhedral complex dual to a regular matroid subdivision of the matroid polytope (Speyer, Kapranov)
Matroid Subdivision: regular subdivisions of the matroid base polytope into matroid polytopes correspond to tropical linear spaces; Dressian Dr(k,n) contains the tropical Grassmannian Gr(k,n)
Dressian And Grassmannian: for Gr(2,n) the tropical Grassmannian equals the space of phylogenetic trees with n leaves, a fan with (2n-5)!! maximal cones
Phylogenetic Trees Count: number of binary unrooted trees with n labelled leaves is (2n-5)!! = 1, 3, 15, 105, 945 for n = 3..7
Matroid Bergman Fan: the Bergman fan of a matroid M is the support of the tropical linear space; dimension r - 1 and of pure type (Ardila-Klivans)
Lorentzian Polynomials: homogeneous polynomials with nonnegative coefficients whose Hessians have exactly one positive eigenvalue; basis generating polynomials of matroids are Lorentzian (Branden-Huh)

Mason Ultra Log-Concavity: the numbers I_k of independent sets of size k of a matroid on n elements satisfy I_k**2 >= (1 + 1/k)*(1 + 1/(n-k))*I_(k-1)*I_(k+1) (Mason conjecture; Anari-Liu-Oveis Gharan-Vinzant, Branden-Huh)
Dowling-Wilson Top-Heavy: the numbers W_k of rank-k flats of a rank r geometric lattice satisfy W_k <= W_(r-k) for 0 <= k <= r/2 (Dowling-Wilson 1974-75)
Matroid Counts Simple Unlabelled: simple matroids on n = 0..9 elements up to isomorphism: 1, 1, 1, 2, 4, 9, 26, 101, 950, 376467
Simple Pseudoline Arrangement Counts: simple arrangements of n pseudolines in the projective plane (reorientation classes of simple rank 3 oriented matroids) for n = 3..11: 1, 1, 1, 4, 11, 135, 4382, 312356, 41848591
Realizable Order Types: numbers of order types of n points in general position in the plane realizable by points for n = 3..10: 1, 2, 3, 16, 135, 3315, 158817, 14309547 (Aichholzer-Aurenhammer-Krasser)
Neighbourly 4-Polytope Counts: combinatorial types of neighbourly 4-polytopes with 8 vertices: 3; with 9 vertices: 23 (Altshuler-Steinberg)
Tutte Polynomial Potts Link: the partition function of the q-state Potts model on G is Z_G(q,v) = q**c * v**(n-c) * T_G(1 + q/v, 1 + v) (Fortuin-Kasteleyn)
Tutte Polynomial Coefficient Sign: all coefficients of T_M(x,y) are nonnegative integers (Crapo, via the activity expansion)
Cube Section Volume: every central hyperplane section of the unit cube [-1/2,1/2]**d has (d-1)-volume between 1 and sqrt(2) (Hensley, Ball)
Weaire-Phelan Foam: the Weaire-Phelan structure of an irregular dodecahedron and a tetrakaidecahedron partitions space into equal-volume cells with about 0.3 percent less surface area than Kelvin's truncated-octahedron foam
Delaunay Triangulation Three-Dimensional: Delaunay triangulation of n points in R**3 has O(n**2) tetrahedra worst case and Theta(n) for random points (expected about 6.77 n tetrahedra for Poisson points)
Reduced Euler Characteristic Value: reduced chi = chi - 1 = sum_(i >= -1) (-1)**i * f_i with f_(-1) = 1 counting the empty face, equal to the alternating sum of reduced Betti numbers
Euler Characteristic Of Join Formula: reduced chi(A * B) = - reduced chi(A) * reduced chi(B)
Hull Of Random Points In A Polygon: the expected number of hull vertices of n uniform random points in a convex k-gon is (2k/3)*log n + O(1) (Renyi-Sulanke)
Hull Of Random Points In A Disc: the expected number of hull vertices of n uniform random points in a disc grows as c*n**(1/3) (Renyi-Sulanke)
Delaunay Spanner Ratio: the Delaunay triangulation of a planar point set has stretch factor at most 1.998 (Xia) and at least 1.5846 (Xia-Zhang)
Spanner Greedy Theorem: the greedy t-spanner for t = 1 + eps has O(n/eps**d) edges for points in R**d and total weight O(weight of MST/eps**d)
Sylvester-Gallai Ordinary Lines: n non-collinear points in the plane determine at least 3n/7 ordinary lines (Kelly-Moser) and at least n/2 for large even n (Green-Tao)
Lenstra Integer Programming Cost: Lenstra 1983 gives integer programming in fixed dimension d in polynomial time; Kannan improves the dimension dependence to d**(O(d))
Heesch Number Record: the largest known Heesch number of a polygonal tile is 6 (Bojarski) and the question whether any finite value exceeds it is open

==================== FALLBACK AND APPROXIMATION METHODS: DISCRETE GEOMETRY AND MATROIDS ====================

Diagnosis And Method Selection:
Fallback Decision By Task: exact combinatorial structure (face lattice, Delaunay, arrangement cells) needs robust predicates or exact arithmetic; counting (lattice points, volume, regions) needs Barvinok-type exact or sampling estimates; nearest neighbour or range problems in high dimension need approximate structures; matroid optimisation needs only an independence oracle
Fallback Dimension Switch: output size of hulls, Delaunay and arrangements grows as n**floor(d/2), n**ceil(d/2) and n**d, so for d above about 4 to 6 switch from exact structure to sampling, sketching or approximate answers
Fallback Predicate Degeneracy: when inputs are integers or have repeated structure (cocircular, collinear), floating predicates return wrong signs; use exact or adaptive predicates plus symbolic perturbation, not tolerance epsilons
Fallback Output Sensitivity: prefer output-sensitive methods (Chan O(n log h), Clarkson-Shor expected bounds) when h or the output k is much smaller than the worst case
Fallback Oracle Model: for matroids given by an independence or rank oracle, all polynomial algorithms (greedy, intersection, union, parity for linear) use O(poly(n,r)) oracle calls; when only a representation matrix is available, rank computation is O(r**omega) per oracle
Robust Predicates And Exact Geometric Computation:
Orientation Predicate: orient2d(a,b,c) = sign((a_x - c_x)*(b_y - c_y) - (a_y - c_y)*(b_x - c_x)); in double precision the plain evaluation has relative error up to about 3*eps*(abs(detleft) + abs(detright)) with eps = 2**-53
Shewchuk Static Filter: if abs(det) > (3 + 16*eps)*eps*(abs(detleft) + abs(detright)) the floating sign is correct (Shewchuk orient2d stage A bound); otherwise escalate
Shewchuk Adaptive Predicates: orient2d, orient3d, incircle, insphere evaluated in stages A, B, C, D with expansion arithmetic; the exact result is returned and most inputs exit at stage A with about 2 to 3 times the cost of the naive evaluation
Floating Point Expansions: a number is represented as an unevaluated sum of nonoverlapping doubles (Priest, Shewchuk); two-sum and two-product (error-free transforms) give exact sums and products with 6 and 17 flops (or 2 with fma)
Two-Sum And Two-Product: two-sum(a,b) = (s, e) with s + e = a + b exactly in 6 flops (Knuth/Moller); two-product(a,b) = (p, e) with p + e = a*b exactly in 2 flops with fma (or 17 without, Dekker-Veltkamp splitting)
Interval Filter: evaluate the predicate with interval arithmetic (rounded up and down); if the interval excludes zero the sign is certified; failure rate is tiny for random inputs; cost about 3 to 4 times plain floating (Bronnimann-Burnikel-Pion, Bronnimann)
Semi-Static Filter: precomputed bound c*eps*max(abs(input))**k on the determinant error with c from a rounding analysis; branch-free and faster than interval filters when inputs are bounded
Lazy Exact Number Types: Lazy_exact_nt (CGAL style) stores an interval approximation and a DAG of the exact expression; exact evaluation only when the interval is inconclusive
Exact Geometric Computation Paradigm: all predicate outcomes are exact (Yap), constructions may be approximate if later predicates use the exact representation; guarantees combinatorial correctness of the output
Exact Predicates Rational Arithmetic: orient3d with rational coordinates of b bits needs integers of about 3b+3 bits; incircle3 needs about 4b+5 bits; use fixed-size big integers with static bit bounds
Simulation Of Simplicity: Edelsbrunner-Mucke symbolic perturbation replaces coordinate x_ij by x_ij + eps**(2**(i*d - j)) so all degeneracies resolve to a consistent sign; cost small; output corresponds to a perturbed (not original) input
Perturbation Failure Modes: symbolic perturbation changes the topology of degenerate inputs (e.g. cocircular points get a specific Delaunay triangulation) so the output must be interpreted accordingly
Snap Rounding: round arrangement vertices to grid cell centres and reroute segments through hot pixels; yields a robust arrangement with small Hausdorff displacement at most half a pixel diagonal (Hobby, Greene-Yao, Guibas-Marimont)
Robust Boolean Operations: exact Boolean operations on polyhedra via Nef polyhedra or exact plane-based representations (plane-based BSP with exact predicates); cost grows with bit-length growth in cascaded operations
Sign Of Determinant Fast: exact sign of an n x n integer determinant by modular residues plus floating-point filter in O(n**3) with early exit; Clarkson's method iterates a low precision Gram-Schmidt for orientation predicates in higher dimensions
Randomized Incremental And Sampling Methods:
Randomized Incremental Construction: insert objects in random order; backward analysis gives expected O(n log n) for planar Delaunay and trapezoidal maps, O(n**floor(d/2)) for hulls in R**d (Clarkson-Shor 1989, Seidel 1991)
Backward Analysis Principle: the expected work of inserting the k-th object equals the average over the k objects of the work of removing one, yielding sums of O(1/k)-type probabilities
Conflict Graph: maintain for each uncreated face the list of unprocessed points seeing it and for each point the list of faces it sees; expected total update cost O(n log n) (d=2,3), the engine of Clarkson-Shor hull
History DAG: point-location structure recording all created triangles with pointers to children; expected O(log n) query and O(n) space for random insertion order
Clarkson-Shor Technique: random sample R of size r from n objects has expected conflict-list size O(n/r) per configuration with defining set of constant size; used to bound k-sets, levels, and arrangement complexity
Clarkson-Shor Bound Use: the number of at most k-level vertices of an arrangement of n hyperplanes in R**d is O(n**floor(d/2) * k**ceil(d/2))
Epsilon-Net Theorem: for a range space of VC dimension d a random sample of size O((d/eps)*log(1/eps)) is an eps-net with constant probability (Haussler-Welzl); size O(d/eps * log(d/eps) + 1/eps*log(1/delta)) for failure delta
Epsilon-Approximation: a random sample of size O((d + log(1/delta))/eps**2) is an eps-approximation (relative counts within eps) of the range space with probability at least 1 - delta (Vapnik-Chervonenkis, Talagrand)
Epsilon-Net Sizes: halfspaces in R**3 and pseudodisks admit eps-nets of size O(1/eps) (Matousek-Seidel-Welzl, Pyrga-Ray); for general VC dimension the O(1/eps*log(1/eps)) is tight (Komlos-Pach-Woeginger)
Cuttings: a (1/r)-cutting of n hyperplanes in R**d is a partition into O(r**d) simplices each crossed by at most n/r hyperplanes; exists with O(r**d) cells and computed in O(n*r**(d-1)) (Chazelle-Friedman, Chazelle)
Hierarchical Cuttings: constructing geometrically decreasing cuttings gives optimal partition trees for simplex range searching with O(n) space and O(n**(1-1/d)) query time (Matousek 1992)
Simplex Range Searching Lower Bound: any structure with storage m answers simplex range queries in Omega(n/m**(1/d)) time (Chazelle); partition trees are optimal up to polylog
Random Sampling For LP-Type Problems: Clarkson's algorithm solves an LP-type problem with n constraints and combinatorial dimension delta in expected O(delta*n + (delta**delta)*sqrt(n)) via iterative reweighting
Iterative Reweighting Clarkson: double the weights of violated constraints each round; terminates in O(delta*log n) rounds with sample size O(delta**2) (Clarkson 1995, Welzl)
Sampling Estimate For Polytope Volume: hit-and-run or Gibbs random walk from a well-rounded body has mixing O*(d**3); volume computed with O*(d**4) membership oracle calls (Lovasz-Vempala), O*(d**3) with simulated annealing and Cousins-Vempala
Multiphase Volume Estimator: vol(K) = vol(K_0)*prod_(i=1..m) vol(K_i)/vol(K_(i-1)) with K_i = K intersect 2**(i/d)*B and m = O(d log d) phases; each ratio estimated by sampling uniform points in K_i
Volume Hardness: deterministic polynomial-time volume approximation within factor (c*d/log d)**d is impossible (Elekes, Barany-Furedi); randomized FPRAS exists (Dyer-Frieze-Kannan)
Hit-and-Run Mixing: starting from a distribution with density bounded by M the walk in a convex body K with R-ball containment reaches total variation eps in O*(d**2*R**2/r**2) steps (Lovasz-Vempala)
Counting Lattice Points Approximately: for rational polytopes in fixed dimension Barvinok is exact; in growing dimension use MCMC on contingency-type polytopes or sequential importance sampling (Chen-Diaconis-Holmes-Liu) with variance control by effective sample size
Ehrhart Estimation By Sampling: estimate L_P(t) by sampling uniform points from t*P cap Z**d via rejection from a bounding box; relative error eps with N = O(1/(eps**2*p)) samples where p is the lattice-point density of the box
Approximate Ehrhart Leading Terms: the leading coefficient vol(P) and half the boundary measure determine L_P(t) to within O(t**(d-2)); for large t the approximation vol(P)*t**d + (boundary)/2 * t**(d-1) gives relative error O(1/t**2) for smooth-enough dilates
Euler-Maclaurin For Lattice Points: sum_(x in tP cap Z**d) f(x) = integral over tP of f + boundary corrections with Berline-Vergne weights; truncating after k terms gives error O(t**(d - k))
Fast Barvinok Practical: LattE integrale and Normaliz compute Ehrhart (quasi)polynomials of rational polytopes in dimension 10 to 20 via triangulation, signed unimodular cone decomposition and lattice-point by Brion; cost grows like (number of vertices)*(log of determinants)**d
Dual Approach Coefficients Interpolation: the d+1 coefficients of L_P are recovered from L_P(0), ..., L_P(d) by solving a Vandermonde system; for quasi-polynomials of period q recover each residue class from d+1 values at t = r mod q, requiring q*(d+1) counts
Coresets And Sketching:
Coreset Definition: a coreset for a measure mu is a small weighted subset whose measure approximates mu(P) within (1 +- eps) for every query (shape, direction, center set)
Extent Coreset: a subset of size O(1/eps**((d-1)/2)) approximates the width of a point set in all directions within factor 1 + eps (Agarwal-Har-Peled-Varadarajan)
Minimum Enclosing Ball Coreset: Badoiu-Clarkson greedy iteration x_(i+1) = x_i + (p_far - x_i)/(i+1) converges to a (1+eps)-approximation after O(1/eps**2) steps; a coreset of size ceil(1/eps) suffices (Badoiu-Clarkson 2003, Kumar-Mitchell-Yildirim)
Epsilon Kernel: eps-kernel of size O(1/eps**((d-1)/2)) from an eps**(1/2)-grid and extremes along canonical directions; the size is tight for the unit sphere (Agarwal-Har-Peled-Varadarajan, Chan, Arya-da Fonseca-Mount)
k-Means Coreset: size O(k*eps**(-2)*min(k, eps**(-2))) independent of n and d for sensitivity sampling (Cohen-Addad-Larsen-Saulpic-Schwiegelshohn); k-median size O(k*eps**(-2)*min(...))
Sensitivity Sampling: sample points with probability proportional to sensitivity s(p) = max over centre sets of cost(p)/cost(P), with weights 1/(m*prob); total sensitivity bounds the sample size m = O(S*(d_VC + log(1/delta))/eps**2) (Feldman-Langberg)
Coreset Streaming Merge-And-Reduce: coresets compose (union of coresets of parts is a coreset of the union, coreset of a coreset has error compounding); merge-and-reduce gives streaming with O(log n) levels and eps' = eps/log n
Johnson-Lindenstrauss Dimension Reduction: random projection to m = O(eps**(-2)*log n) dimensions preserves all pairwise distances within 1 +- eps with high probability (Johnson-Lindenstrauss, Achlioptas, Ailon-Chazelle fast JL)
JL Lower Bound: dimension Omega(eps**(-2)*log n / log(1/eps)) is necessary (Larsen-Nelson 2017, tight)
Fast JL Transform: Hadamard times diagonal sign times sparse projection gives O(d log d + eps**(-2)*log n*...) per vector (Ailon-Chazelle 2006)
Sparse JL: sparse projections with s = O(eps**(-1)*log n) nonzeros per column suffice (Kane-Nelson 2014)
Johnson-Lindenstrauss Counting: m >= 4*ln(n)/(eps**2/2 - eps**3/3) guarantees all n**2 distances within 1 +- eps with positive probability (Dasgupta-Gupta); for n = 10**6, eps = 0.1: m about 5920
Approximate Nearest Neighbour And Search:
Approximate NN Definition: given eps, return a point within (1+eps)*(distance to the true nearest neighbour)
Kd-Tree Approximate NN: kd-tree with balanced splitting answers (1+eps)-NN in O(1/eps**d * log n) time and O(n) space (Arya-Mount-Netanyahu-Silverman-Wu), with priority search ordering
BBD Tree: balanced box-decomposition tree with fat boxes gives (1+eps)-NN in O(c_(d,eps)*log n) with c_(d,eps) = d*ceil(1 + 6d/eps)**d (Arya-Mount)
Locality Sensitive Hashing: a (r, cr, p1, p2) family gives (c)-approximate NN with query time O(n**rho) and space O(n**(1+rho)), rho = ln(1/p1)/ln(1/p2) (Indyk-Motwani)
LSH L1 And L2: Euclidean LSH achieves rho = 1/c**2 + O(log log n/log**(1/3) n) (Andoni-Indyk) and rho = 1/(2*c**2 - 1) data-dependent (Andoni-Razenshteyn), matching lower bounds
Cross-Polytope LSH: random rotation then nearest of the 2d vertices of a cross-polytope; achieves rho = 1/c**2 asymptotically with practical speed (Andoni et al. 2015)
Approximate Nearest Neighbour Graph Methods: navigable small-world graphs (HNSW) offer empirically O(log n) search with recall near 1; no worst-case guarantees in high intrinsic dimension
Navigable Graph Theory: greedy routing in a navigable graph with degree O(log n) works for doubling metrics; worst-case lower bounds exist for general metrics
Doubling Dimension Methods: cover trees and navigating nets answer exact NN in O(c**12*log n) time with doubling constant c (Beygelzimer-Kakade-Langford, Krauthgamer-Lee)
Approximate Range Counting: eps-approximate counting for halfspaces with O(n*eps**(-2)*log(1/delta)) space and O(log n) query via sampling or Haussler-Welzl nets
Well-Separated Pair Decomposition: for s > 0 a WSPD of n points has O(s**d*n) pairs and gives (1+eps)-spanners with O(n/eps**d) edges, approximate closest pair and MST in O(n log n) (Callahan-Kosaraju)
Fair Split Tree: balanced-aspect-ratio hierarchy built in O(n log n) used for WSPD, all nearest neighbours and k-nearest in O(n log n)
Theta Graph: partition the plane around each point into k cones and connect to the point whose projection on the cone bisector is nearest; stretch at most 1/(cos(2*pi/k) - sin(2*pi/k)) for k >= 9 (Ruppert-Seidel, Narasimhan-Smid)
Yao Graph And Greedy Spanner: greedy spanner by edge-length order achieves lightness O(1/eps**d) of MST weight and degree O(1/eps**(d-1)) (Althofer et al., Narasimhan-Smid)
Approximate Convex Hull And Polytope Approximation:
Approximate Hull Size: any convex body in R**d can be approximated within Hausdorff distance eps*diam by a polytope with O(1/eps**((d-1)/2)) vertices or facets (Dudley 1974, Bronshteyn-Ivanov), tight for the ball
Dudley Construction: take a maximal eps-separated subset of the sphere of directions, or the eps-net on the surface projected to the body; yields O(eps**(-(d-1)/2)) vertices by Hausdorff-distance bound for smooth convex bodies
Macbeath Regions: caps with doubling property give optimal approximate polytope membership queries in O(log(1/eps)) time with O(1/eps**((d-1)/2)) space (Arya-da Fonseca-Mount)
Approximate Polytope Membership: preprocess polytope P with n facets to answer (1+eps) membership: distinct answer allowed in the eps-boundary strip; query O(log 1/eps) with space O(1/eps**((d-1)/2)) (Arya-Mount)
Approximate Minkowski Sum: a (1+eps)-approximate Minkowski sum of convex bodies is the sum of their eps-kernels with size O(1/eps**((d-1)/2)) summands; cost independent of vertex counts
Approximate Diameter Width: width and diameter approximated within 1 +- eps in O(n + 1/eps**(d-1)) via eps-kernels (Chan)
Approximate Smallest Enclosing Shapes: smallest bounding box, ellipsoid, cylinder approximated through coresets in O(n + poly(1/eps)); Khachiyan barycentric algorithm for minimum volume enclosing ellipsoid converges at (1+eps) in O(n*d**3/eps) arithmetic operations
Khachiyan MVEE Iteration: Frank-Wolfe on the dual weights u: pick the point of maximal Mahalanobis norm and move weight toward it with step (kappa - d - 1)/((d+1)*(kappa - 1)); linear convergence after the initial phase
Approximate Counting And Matroid-Specific Fallbacks:
Matroid Basis Counting: counting bases of a matroid is #P-hard in general (graphic: spanning trees count by Kirchhoff in O(n**omega); for binary and general matroids exact counting is hard) but MCMC basis exchange walk mixes in O(r*log(r)) steps (Anari-Liu-Oveis Gharan-Vinzant 2019, using log-concavity)
Basis Exchange Walk Mixing: the down-up walk on bases of a matroid has spectral gap at least 1/r and mixing time O(r*log(n/eps)) steps, optimal for sampling uniform bases (ALOV, Cryan-Guo-Mousa)
Counting Bases Approximation: FPRAS for the number of bases of any matroid given an independence oracle via the basis exchange walk and telescoping product (Anari-Liu-Oveis Gharan-Vinzant, Cryan-Guo-Mousa)
Tutte Polynomial Hardness And Fallback: exact Tutte evaluation is #P-hard except on special points; use deletion-contraction with memoisation exponential in treewidth (Noble, Andrzejak) or Jerrum-Sinclair FPRAS on the positive Potts range for ferromagnetic points
Matroid Oracle Cost Fallbacks: for linear matroids replace independence oracle by rank via rank-one update of an LU decomposition; each oracle call costs O(r**2) amortised after an O(r**3) setup; for graphic matroids use union-find
Submodular Maximization Fast: lazy greedy (Minoux) maintains a priority queue of stale marginal gains, typically performing O(n) rather than O(n*k) oracle calls for monotone submodular objectives; stochastic greedy samples (n/k)*ln(1/eps) elements per step for a 1 - 1/e - eps guarantee
Matroid Parity And Matching Randomised: matroid parity for linear matroids in O(m*r**omega) via Lovasz's algebraic randomised rank algorithm over a large field (random substitution into the Pfaffian-like determinant, Schwartz-Zippel error at most deg/field size)
Rank Of Linear Matroid Fast: rank of a representation matrix over GF(q) by randomized sparse projection: O(nnz*r + r**omega) with Wiedemann Krylov for sparse over finite fields
Lattice Points And Geometry Of Numbers Fallbacks:
LLL Reduction For Closest Vector: Babai nearest plane after LLL gives CVP approximation factor 2**(d/2); LLL runs in O(d**4*log B) for integer bases with entries below B (Lenstra-Lenstra-Lovasz), practical delta = 0.99
BKZ Reduction: block size beta gives SVP approximation roughly gamma_beta**((d-1)/(beta-1)); cost 2**(O(beta)) per block via sieving/enumeration; used to approximate shortest vectors beyond LLL
Kannan Enumeration: exact shortest vector via enumeration with pruning in d**(d/(2e) + o(d)) time (Fincke-Pohst, Kannan, Hanrot-Stehle); sieving in 2**(0.292*d + o(d)) time and 2**(0.208*d) space (Becker-Ducas-Gama-Laarhoven)
Integer Programming Fallback: in dimension above about 10 use branch-and-bound with LP relaxation or cutting planes rather than Lenstra; Kannan-Lenstra complexity d**(O(d)) is theoretical
Lattice Point Counting In Large Balls: for r large compute N(r) = sum_(x) (2*floor(sqrt(r**2 - x**2)) + 1) in O(r), or in O(r**(2/3)) via the Voronoi/Van der Corput divide (Sierpinski-type summation, Lagarias-Odlyzko style via hyperbola method for the divisor problem in O(n**(1/3)))
Dirichlet Hyperbola Method: D(x) = sum_(n <= x) d(n) = 2*sum_(k <= sqrt x) floor(x/k) - floor(sqrt x)**2 in O(sqrt x), improved to O(x**(1/3)) by Voronoi/Lagarias-Odlyzko analytic methods
Frobenius Number Computation: Roundtable (Bocker-Liptak) and Dijkstra-type residue-class graph computations give g(a_1..a_n) in O(n*a_1) time and O(a_1) space; for fixed n Kannan polynomial and Barvinok-Woods generating-function methods
Roundtable Algorithm Residue: set n_r = smallest representable number congruent to r mod a_1 via shortest paths in a circulant graph; then g = max_r n_r - a_1 (Bocker-Liptak)
Topological And Homology Fallbacks:
Persistent Homology Reduction: the standard column reduction of the boundary matrix over GF(2) costs O(m**3) in the worst case but is nearly linear on typical filtrations; clearing, twist and cohomology (Chen-Kerber, de Silva-Morozov-Vejdemo-Johansson) give large practical speedups; Ripser computes Vietoris-Rips persistence with implicit coboundaries and apparent pairs
Persistence Stability: the bottleneck distance between persistence diagrams of tame functions is at most the sup norm of the difference (Cohen-Steiner-Edelsbrunner-Harer)
Discrete Morse Reduction: compute an acyclic matching with a coreduction heuristic to shrink a complex by orders of magnitude before computing homology; homology of the Morse complex equals the original (Forman, Mischaikow-Nanda)
Alpha Complex Instead Of Cech: for low dimension use the alpha complex (subcomplex of Delaunay) of size O(n**ceil(d/2)) instead of the Cech or Rips complex of size O(n**(k+1)) at dimension k
Witness Complex And Landmarks: choose m landmarks (maxmin sampling) and use the witness complex for homology of a manifold sample; size controlled by m not n (de Silva-Carlsson)
Smith Normal Form Over Z: homology with torsion from Smith normal form of integer boundary matrices in O(n**3) with modular Storjohann/Kannan-Bachem methods, or sparse elimination for sparse boundary matrices
Homology Over Fields: Betti numbers over Q by rank over a large prime GF(p) agree with rational ranks except at the finitely many primes dividing torsion; run two primes to detect p-torsion
Certification And Error Control:
Hull Certificate: a computed convex hull is verified by checking local convexity at every ridge and the Euler relation f_0 - f_1 + f_2 = 2 (d = 3) plus that all input points lie on the inner side of all facet planes (O(n*f) with exact predicates)
Delaunay Certificate: verify that every edge is locally Delaunay (empty circle test across each edge) and the triangulation covers the hull; local Delaunay implies global Delaunay in the plane
Arrangement Certificate: check the Euler relation V - E + F = 1 + number of connected components for planar arrangements and the Zaslavsky count of regions for hyperplane arrangements
Matroid Certificate: verify the basis exchange axiom on random pairs for an alleged matroid; to certify an optimization result use the dual weight-splitting certificate in matroid intersection (min-max with A subset E)
Cross-Check Two Methods: compute lattice-point counts both by Barvinok and by direct enumeration for small t; compute volumes by triangulation and by the Lawrence formula and compare; disagreement flags overflow or degeneracy
Interval Certified Volume: bound the volume of a polytope by sum of volumes of simplices with interval arithmetic; the width of the result is the certified error
Approximation Pointers: for approximating smooth bodies by polytopes, point sets by lattices and bodies by simpler shapes see the approximation chapters of the functional-approx catalog by name (piecewise-linear and spline approximation), and for sampling and Monte Carlo variance reduction see discrete-probability

Tutte Polynomial Treewidth Transfer: for graphs of treewidth w the Tutte polynomial is computed by transfer matrices over set partitions of the bag with Bell(w+1) states (Noble), practical for w up to about 10 to 12
Diameter Approximation Grid: a (1 - eps)-approximation of the diameter of n points in R**d in O(n + eps**(-(d-1))) time by extreme points over a grid of O(eps**(-(d-1)/2)) directions (Chan); a trivial 1/2-approximation comes from one farthest-point scan in O(n)
Floating Orientation Failure Mode: when abs(det) is below the rounding bound 3.3e-16*(abs(detleft) + abs(detright)) the double-precision sign of orient2d can be wrong, producing hulls that are not convex or triangulations with inverted triangles; the cure is the filtered exact predicate
Chow Ring Of Matroid: the Chow ring A(M) of a loopless matroid satisfies Poincare duality, the hard Lefschetz theorem and the Hodge-Riemann relations (Adiprasito-Huh-Katz), implying log-concavity of the characteristic polynomial coefficients
MDS Conjecture Uniform: U_(r,n) with 2 <= r <= n-2 is representable over GF(q) only if n <= q + 1 except for q even and r in {3, q-1} where n <= q + 2 (MDS conjecture, proved for q prime by Ball)
