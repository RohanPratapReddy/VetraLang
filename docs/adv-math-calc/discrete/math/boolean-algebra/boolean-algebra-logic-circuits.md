Scope: Boolean algebra and digital logic (discrete counterpart of the continuous catalogs): axiomatisations and structure of Boolean algebras (Huntington, Robbins, Stone, free and finite algebras, Boolean rings), identity tables, expansions (Shannon, Davio, ANF/Reed-Muller, Walsh, Fourier, Boolean derivative), counts of Boolean functions and equivalence classes (P, NP, NPN, monotone/Dedekind, threshold, self-dual, unate, symmetric, degenerate, bent), Post's lattice of clones with bases and machine-counted class sizes, functional completeness and Sheffer functions, canonical and minimal two-level forms (minterms, implicants, Karnaugh, Quine-McCluskey, Petrick, Espresso statements), gates and universal-set constructions with gate counts, circuit complexity (Shannon counting, Lupanov, known lower bounds, AC/NC/TC classes, monotone bounds), adders (ripple, carry-lookahead, carry-select, prefix adders Kogge-Stone/Brent-Kung/Sklansky/Han-Carlson with simulated gate counts and depths), multipliers (array, Wallace, Dadda, Booth, Baugh-Wooley), dividers, shifters, ALU and combinational building blocks, sequential logic (latches, flip-flops, counters, shift registers, LFSR, state machines, timing), number representations (two-complement, Gray, BCD, IEEE 754 formats and decoding, minifloat and decimal formats), error detection and correction circuits (parity, Hamming, SECDED, CRC, TMR), hazards and races, BDD/ZDD and other decision diagrams with machine-computed sizes, and a final part of fallback and approximation methods (heuristic two-level and multilevel minimisation, AIG rewriting, SAT-based exact synthesis, BDD ordering heuristics, approximate and stochastic circuits, precision and word-length control, logic locking) with order laws, costs, constants, failure modes and diagnostics. Propositional logic, SAT and proof systems are in M01 (logic-and-proof); set-theoretic Boolean lattices and order theory in M02; automata, minimisation of finite automata and complexity classes in M07; coding theory proper in M11.

==================== BOOLEAN ALGEBRA: AXIOMS, STRUCTURE AND LAWS ====================

Axiomatisations and Structure:
Boolean Algebra Definition: a set B with two binary operations and, or, a unary complement not and constants 0 != 1 such that and/or are commutative, associative and distribute over each other, 0 and 1 are the identities of or and and, and x and not x = 0, x or not x = 1; equivalently a complemented distributive bounded lattice (lattice view in M02)
Huntington Axioms 1904: commutativity of + and *, distributivity of each over the other, identities x + 0 = x and x * 1 = x, and complements x + x' = 1, x * x' = 0 form a complete axiom set for Boolean algebra (associativity, idempotence, absorption and uniqueness of complements are theorems)
Huntington 1933 Equation: a commutative and associative algebra with + and ' satisfying (x' + y')' + (x' + y)' = x is a Boolean algebra
Robbins Algebra: commutative, associative algebra with n(n(x + y) + n(x + n(y))) = x; the Robbins conjecture (every Robbins algebra is Boolean) was proved by automated reasoning (McCune 1996, EQP)
Sheffer Single Axiom: Boolean algebra can be axiomatised by one equation in the single operation nand (Sheffer 1913 stroke); the shortest known single axiom uses six occurrences of the stroke (McCune et al. 2002)
Two-Element Algebra Completeness: an identity holds in every Boolean algebra iff it holds in the two-element algebra {0,1}; checking an identity in n variables needs at most 2**n evaluations and is coNP-complete in general (tautology problem, M01)
Finite Boolean Algebras: every finite Boolean algebra is isomorphic to the power set of its set of atoms, so it has exactly 2**k elements and there is exactly one Boolean algebra of size 2**k up to isomorphism and none of any other finite size
Free Boolean Algebra: the free Boolean algebra on n generators is the algebra of n-variable Boolean functions, has 2**(2**n) elements and 2**n atoms (the minterms); on countably many generators it is the countable atomless Boolean algebra (unique up to isomorphism)
Atoms and Join-Irreducibles: in a finite Boolean algebra every element is the join of the atoms below it and this representation is unique; the minterms of n variables are the atoms of the free algebra
Order Relation: x <= y iff x and y = x iff x or y = y iff x and not y = 0 iff not x or y = 1; implicant relation of functions f <= g means f(a) <= g(a) for all points a
Stone Representation Theorem: every Boolean algebra is isomorphic to the algebra of clopen subsets of its Stone space (compact totally disconnected Hausdorff); finite case is the power-set theorem; dualities in M01 (Stone and Priestley Dualities) and M02
Boolean Ring Correspondence: (B, xor, and) is a commutative ring with x*x = x and x + x = 0 (characteristic 2) and every such Boolean ring arises from a unique Boolean algebra with x or y = x xor y xor (x and y), not x = x xor 1 (Stone 1936)
Boolean Ring Polynomials: every element of the free Boolean ring on n generators is a unique multilinear polynomial over GF(2) with 2**n monomials (algebraic normal form), so a Boolean function has exactly one ANF
Duality Principle: interchanging and with or and 0 with 1 in a valid Boolean identity gives a valid identity; the dual f^d(x) = not f(not x) satisfies (f^d)^d = f, f is self-dual iff f^d = f
Self-Dual Function Count: there are 2**(2**(n-1)) self-dual functions of n >= 1 variables (value at x determines value at the complement of x); equivalently self-dual n-variable functions correspond to all functions of n-1 variables
Complement Uniqueness: in a distributive lattice a complement, if it exists, is unique; in a Boolean algebra x and y = 0 and x or y = 1 imply y = not x
Boolean Algebra of Subsets Instance: for a universe U the power set with intersection, union, set complement, empty set and U is a Boolean algebra (set identities in M02); every finite Boolean algebra arises this way
Interval Subalgebra: for a in a Boolean algebra B the interval [0,a] is a Boolean algebra with relative complement a and not x, and B is isomorphic to [0,a] x [0,not a]
Homomorphism and Ideals: ideals of a Boolean algebra correspond to ring ideals of the Boolean ring, prime ideals equal maximal ideals and correspond to ultrafilters (M02); quotient by an ideal is again a Boolean algebra
Complete and Atomic Algebras: a power set algebra is complete and atomic; Lindenbaum-Tarski algebra of propositional logic on infinitely many variables is atomless and countable, so not complete (M01)
Boolean Satisfiability Link: a formula is satisfiable iff its Lindenbaum class is not 0 in the free algebra; satisfiability, algorithms and thresholds are in M01 (SAT and SMT part)

Boolean Identities Table:
| expression | result |
|---|---|
| **Basic laws (verified exhaustively on three variables)** | |
| commutativity | x + y = y + x and x*y = y*x |
| associativity | (x + y) + z = x + (y + z) and (x*y)*z = x*(y*z) |
| distributivity of and over or | x*(y + z) = x*y + x*z |
| distributivity of or over and | x + y*z = (x + y)*(x + z) |
| identity | x + 0 = x and x*1 = x |
| domination | x + 1 = 1 and x*0 = 0 |
| complement | x + x' = 1 and x*x' = 0 |
| idempotence | x + x = x and x*x = x |
| involution | (x')' = x |
| absorption | x + x*y = x and x*(x + y) = x |
| **De Morgan and derived laws** | |
| De Morgan or | (x + y)' = x'*y' |
| De Morgan and | (x*y)' = x' + y' |
| generalised De Morgan | (f(x1,...,xn))' = f^d(x1',...,xn') with f^d the dual function |
| redundancy | x + x'*y = x + y and x*(x' + y) = x*y |
| adjacency (uniting) | x*y + x*y' = x and (x + y)*(x + y') = x |
| consensus (sum form) | x*y + x'*z + y*z = x*y + x'*z |
| consensus (product form) | (x + y)*(x' + z)*(y + z) = (x + y)*(x' + z) |
| multiplexer POS form | x*y + x'*z = (x' + y)*(x + z) |
| Shannon in one step | f = x*f(1,...) + x'*f(0,...) |
| **Exclusive-or and equivalence** | |
| definition of xor | x xor y = x*y' + x'*y = (x + y)*(x*y)' |
| xor via or | x + y = x xor y xor x*y |
| xor associativity | (x xor y) xor z = x xor (y xor z) |
| xor distributes over and | x*(y xor z) = x*y xor x*z |
| xor with constants | x xor 0 = x and x xor 1 = x' and x xor x = 0 and x xor x' = 1 |
| xnor | x xnor y = (x xor y)' = x xor y xor 1 = x*y + x'*y' |
| xor of n variables | x1 xor ... xor xn = 1 iff an odd number of xi equal 1 |
| complement through xor | (x xor y)' = x' xor y = x xor y' |
| majority forms | maj(x,y,z) = x*y + y*z + x*z = (x + y)*(y + z)*(x + z) = x*y xor y*z xor x*z |
| **Implication, conditional and threshold forms** | |
| implication | x -> y = x' + y = (x*y')' |
| biconditional | x <-> y = (x -> y)*(y -> x) = x xnor y |
| contraposition | (x -> y) = (y' -> x') |
| conditional (if-then-else) | ite(x,y,z) = x*y + x'*z = (x -> y)*(x' -> z) |
| ite negation | (ite(x,y,z))' = ite(x,y',z') |
| ite symmetry | ite(x,y,z) = ite(x',z,y) |
| majority self-duality | maj(x',y',z') = (maj(x,y,z))' |
| majority with constants | maj(x,y,0) = x*y and maj(x,y,1) = x + y |
| nand and nor | x nand y = (x*y)' and x nor y = (x + y)' and neither is associative |
| nand to basic | x' = x nand x and x*y = (x nand y) nand (x nand y) and x + y = (x nand x) nand (y nand y) |

Expansions and Spectral Forms:
Shannon Expansion: f(x1,...,xn) = xi * f\|xi=1 + xi' * f\|xi=0 (also (xi + f\|xi=0)(xi' + f\|xi=1)); iterating on all variables gives the minterm canonical form and the decision tree behind BDDs (compare Shannon Cofactor Decomposition in M01)
Positive Davio Expansion: f = f\|xi=0 xor xi*(f\|xi=0 xor f\|xi=1) = f0 xor xi*df/dxi, the Reed-Muller step used by positive-polarity ANF and by KFDDs
Negative Davio Expansion: f = f\|xi=1 xor xi'*(f\|xi=0 xor f\|xi=1), used for negative-polarity Reed-Muller forms
Boolean Derivative: df/dxi = f\|xi=0 xor f\|xi=1 equals 1 exactly at the points where flipping xi flips f; f does not depend on xi iff df/dxi = 0; chain d(f xor g) = df xor dg, d(f*g) = f*dg xor g*df xor df*dg
Quantification Operators: existential quantification (smoothing) exists xi f = f\|xi=0 + f\|xi=1, universal quantification (consensus) forall xi f = f\|xi=0 * f\|xi=1, and the Boolean derivative f\|xi=0 xor f\|xi=1; all three are computed on BDDs by one Apply on the two cofactors
Algebraic Normal Form: unique representation f = xor over S subset of {1..n} of a_S * prod_(i in S) xi with a_S in {0,1}; a_S = xor over x <= chi_S of f(x) (Moebius inversion on the subset lattice)
ANF Degree Rule: the algebraic degree of f equals n iff f has an odd number of true points (the coefficient of x1...xn is the parity of the weight); degree of f xor g <= max of degrees
Fast Moebius Transform: ANF coefficients from a truth table of 2**n bits by an in-place butterfly with n*2**(n-1) XORs (machine-checked n = 3, 5, 8: 12, 80, 1024); the transform is its own inverse over GF(2)
Reed-Muller Polarities: fixed-polarity Reed-Muller forms use xi or xi' consistently, 2**n polarities per function, each unique; mixed-polarity (Kronecker) forms allow Shannon, positive-Davio or negative-Davio per variable (3**n expansion trees)
Walsh-Hadamard Transform: W_f(a) = sum_x (-1)**(f(x) + a.x) with f in {0,1}; computed with n*2**n additions by the fast butterfly (machine-checked 24, 160, 2048 operations for n = 3, 5, 8); inverse is the same transform divided by 2**n
Parseval for Walsh Spectrum: sum_a W_f(a)**2 = 2**(2n) for every Boolean function; W_f(0) = 2**n - 2*wt(f)
Nonlinearity: NL(f) = 2**(n-1) - max_a abs(W_f(a))/2 is the Hamming distance to the nearest affine function; machine-checked maxima 1, 2, 6 for n = 2, 3, 4 and 10 for majority of 5 variables
Fourier Expansion over the Cube: for F: {-1,1}**n -> {-1,1}, F = sum_S Fhat(S) chi_S with chi_S(x) = prod_(i in S) x_i, Fhat(S) = E[F chi_S]; Parseval sum_S Fhat(S)**2 = 1; degree and spectrum relate to sensitivity and influence
Probability Polynomial: the multilinear polynomial f*(p1,...,pn) = sum over true points of prod (pi or 1 - pi) gives Pr[f = 1] for independent inputs with Pr[xi = 1] = pi; parity gives (1 - prod(1 - 2 pi))/2 (piling-up lemma)
Symmetric Function Representation: a symmetric function of n variables is determined by its value vector (v_0,...,v_n) on input weights, so there are 2**(n+1) symmetric functions (machine-checked 8, 16, 32 for n = 2, 3, 4)
Cofactor Counting: an n-variable function has 2n single-variable cofactors; the number of distinct subfunctions after fixing a set of variables determines the width of the BDD level for that order (see Variable Ordering below)
Cube Counting: the Boolean n-cube has 3**n subcubes (product terms), C(n,j)*2**(n-j) of dimension j, and a term with k literals covers 2**(n-k) minterms

==================== BOOLEAN FUNCTION COUNTS, EQUIVALENCE CLASSES AND POST'S LATTICE ====================

Counting Boolean Functions:
| expression | result |
|---|---|
| **Totals and basic subfamilies (n = 0, 1, 2, ...)** | |
| all functions of n variables | 2**(2**n): 2, 4, 16, 256, 65536, 4294967296, 18446744073709551616 for n = 0..6 |
| functions with exactly k true points | C(2**n, k); balanced functions (k = 2**(n-1)): 2, 6, 70, 12870 for n = 1..4 (machine-checked) |
| 0-preserving f(0...0) = 0 and 1-preserving f(1...1) = 1 | 2**(2**n - 1) each; both together 2**(2**n - 2) (n = 3: 128, 128, 64; n = 4: 32768, 32768, 16384, machine-checked) |
| self-dual functions | 2**(2**(n-1)): 2, 4, 16, 256 for n = 1..4; a self-dual function preserves 0 iff it preserves 1, so exactly half of them are in P |
| affine functions (a0 + a1 x1 + ... + an xn over GF(2)) | 2**(n+1): 4, 8, 16, 32 for n = 1..4; linear (a0 = 0): 2**n |
| symmetric functions | 2**(n+1): 4, 8, 16, 32 for n = 1..4 (machine-checked) |
| unate functions (monotone or antimonotone in each variable) | 4, 14, 104, 2170 for n = 1..4 (machine-checked); n = 3 equals the number of threshold functions 104 |
| degenerate functions (independent of some variable), n >= 1 | 2, 6, 38, 942, 325262 for n = 1..5 (OEIS A005530; first four machine-checked) |
| nondegenerate functions (depend on all n variables) | sum_(k=0..n) (-1)**(n-k) * C(n,k) * 2**(2**k): 2, 2, 10, 218, 64594, 4294642034 for n = 0..5 (OEIS A000371; n <= 4 machine-checked) |
| **Monotone functions: Dedekind numbers M(n)** | |
| values n = 0..9 | 2, 3, 6, 20, 168, 7581, 7828354, 2414682040998, 56130437228687557907788, 286386577668298411128469151667598498812366 (OEIS A000372; n <= 6 machine-recounted) |
| equivalent objects | monotone functions of n variables = antichains of subsets of an n-set = elements of the free distributive lattice on n generators = upsets of the Boolean lattice = one more than the number of abstract simplicial complexes on n labelled points |
| recurrence by pairs | M(n) = number of pairs (f,g) of monotone (n-1)-variable functions with f <= g (used to machine-check M(6) = 7828354 by 57 million bit tests) |
| M(5) refutes Birkhoff conjecture | M(5) = 7581 is not divisible by (2**5 - 1)(2**5 - 2) = 930, disproving the conjecture of divisibility by (2**n - 1)(2**n - 2) |
| parity of M(n) | M(n) is even when n is even; M(9) is congruent to 6 mod 210 (Jakel/Van Hirtum et al. 2023; checked on the tabulated value) |
| M(9) computation | computed in 2023 independently by Jakel (matrix multiplication with symmetries of the free distributive lattice found by Formal Concept Analysis, arXiv 2304.00895) and by Van Hirtum et al. (FPGA supercomputing); no closed form is known |
| **Further monotone and self-dual counts** | |
| self-dual monotone functions n = 0..9 | 0, 1, 2, 4, 12, 81, 2646, 1422564, 229809982112, 423295099074735261880 (OEIS A001206, Hosten-Morris numbers; n <= 5 machine-checked) |
| meaning of A001206 | maximal intersecting families, nondominated coteries on n players, and monotone functions in T0^2 on n-1 variables (machine-checked: intersecting monotone functions 2, 4, 12, 81 for n = 1..4) |
| nondegenerate monotone functions | 2, 1, 2, 9, 114, 6894, 7785062 for n = 0..6 (OEIS A006126, antichain covers) |
| single complete (Sheffer) functions | machine-counted by Post's criterion: 2 binary (nand, nor), 56 ternary, 16256 quaternary; none of one variable |
| bent functions | 8 for n = 2 and 896 for n = 4 (machine-checked by Walsh flatness), 5425430528 for n = 6 (literature), none for odd n; every machine-checked 4-variable bent function has algebraic degree 2 = n/2 (Rothaus bound deg <= n/2 for n >= 4) |
| threshold functions n = 0..8 | 2, 4, 14, 104, 1882, 94572, 15028134, 8378070864, 17561539552946 (OEIS A000609; n <= 4 machine-checked by weight search) |
| self-dual threshold link | the number of self-dual threshold functions of n+1 variables equals the number of threshold functions of n variables (Muroga/King) |

Asymptotics and Bounds for Counts:
Dedekind Number Bounds: C(n, floor(n/2)) <= log2 M(n) <= C(n, floor(n/2)) * (1 + O(log n / n)) (Kleitman 1969 and Kleitman-Markowsky 1975 upper bound; lower bound counts subfamilies of the middle layer, Sperner)
Korshunov Asymptotics: M(n) = (1 + o(1)) * 2**C(n,n/2) * exp(a(n)) for even n with a(n) = C(n, n/2 - 1) * (2**(-n/2) + n**2 * 2**(-n-5) - n * 2**(-n-4)); odd n has a related formula with b(n) + c(n); the formula errs by 9.8, 10.2, 4.1, -3.3 percent at n = 2, 4, 6, 8
Dedekind Summation Formula: M(n) = sum_(k=1..2**(2**n)) prod_(j=1..2**n-1) prod_(i=0..j-1) (1 - b_i(k) * b_j(k) * prod_m (1 - b_m(i) + b_m(i) * b_m(j))) (Kisielewicz), exact but useless for computation (2**(2**n) terms)
Threshold Count Asymptotics: the number T(n) of threshold functions satisfies 2**(n**2 * (1 - 10/ln n)) <= T(n) <= 2*sum_(k=0..n) C(2**n - 1, k) <= 2**(n**2 - log2(n!) + 1) (Zuev 1989 lower bound, Schlafli-Cover upper bound), so log2 T(n) = n**2 (1 - o(1)), far below the 2**n of log2 of all functions
Cover Counting Formula: N points in general position in R**d have exactly 2 * sum_(k=0..d-1) C(N-1, k) dichotomies by homogeneous hyperplanes (Schlafli, Cover 1965); threshold functions are separable dichotomies of the 2**n cube vertices with d = n+1, which are not in general position, so only the upper bound 2*sum_(k=0..n) C(2**n - 1, k) holds (3882 versus the true 1882 for n = 4)
Fraction of Threshold Functions: the proportion of n-variable functions that are threshold is 1, 0.875, 0.406, 0.0287, 2.2e-5 for n = 1..5 (14/16, 104/256, 1882/65536, 94572/2**32, computed from the table), dropping doubly exponentially
Almost All Functions Complex: all but a vanishing fraction of the 2**(2**n) functions are not monotone, not unate, not threshold, not read-once and not symmetric; the count of any family of size 2**(o(2**n)) is negligible (counting argument behind Shannon's theorem)

Equivalence Classes of Boolean Functions:
| expression | result |
|---|---|
| **Classes under variable permutation (P) and phase changes** | |
| P-classes n = 0..6 (permute inputs) | 2, 4, 12, 80, 3984, 37333248, 25626412338274304 (OEIS A003180; n <= 4 machine-checked by orbit counting; also number of unlabeled hypergraphs allowing empty edges) |
| NP-classes n = 0..6 (permute and complement inputs) | 2, 3, 6, 22, 402, 1228158, 400507806843728 (OEIS A000616; n <= 4 machine-checked) |
| NPN-classes n = 0..6 (also complement output) | 1, 2, 4, 14, 222, 616126, 200253952527184 (OEIS A000370; n <= 4 machine-checked) |
| NPN asymptotics | number of NPN classes ~ 2**(2**n) / (n! * 2**(n+1)) (Harrison 1966), because the group of order n!*2**(n+1) acts almost freely |
| **Use of classes** | |
| group order | the NPN group acting on n-variable functions has order 2**(n+1) * n! (768 for n = 4); orbits of size 768 or smaller |
| 4-input classes in synthesis | 222 NPN classes of 4-input functions are the complete library of cut functions for rewriting and mapping (Boolean matching by canonical form, see Fallback part) |
| 5-input classes | 616126 NPN classes make exhaustive 5-input exact synthesis possible (Knuth TAOCP 7.1.2 tabulates all) but 6-input classes (about 2e14) are out of reach |
| canonical form cost | computing the canonical NPN form of an n-input truth table by brute force costs 2**(n+1)*n! table permutations; practical exact algorithms prune with signatures (cofactor counts, symmetries) |
| affine-equivalence classes | OEIS A000214 lists 3, 5, 10, 32, 382, 15768919 as classes of Boolean functions under the affine group AG(n,2) (index offset not re-derived here) |

Machine-Counted Class Sizes of Post Clones:
| expression | result |
|---|---|
| **Sizes of clone intersections on n variables (n = 1, 2, 3, 4)** | |
| P0 (0-preserving) | 2, 8, 128, 32768 |
| P (0- and 1-preserving) | 1, 4, 64, 16384 |
| M (monotone) | 3, 6, 20, 168 (Dedekind) |
| M and P (monotone, constant-preserving) | 1, 4, 18, 166 |
| M and P0 | 2, 5, 19, 167 |
| D (self-dual) | 2, 4, 16, 256 |
| D and P (self-dual, constant-preserving) | 1, 2, 8, 128 = 2**(2**(n-1) - 1) |
| D and M (self-dual monotone, clone generated by maj) | 1, 2, 4, 12 (OEIS A001206 shifted) |
| A (affine) | 4, 8, 16, 32 |
| A and D (affine self-dual) | 2, 4, 8, 16 |
| A and P (affine and constant-preserving) | 1, 2, 4, 8 |
| U (essentially unary: constants and literals) | 4, 6, 8, 10 = 2n + 2 |
| U and M (constants and variables) | 3, 4, 5, 6 = n + 2 |
| Lambda (conjunctions of variables and the constant 0) | 3, 5, 9, 17 = 2**n + 1 |
| V (disjunctions of variables and the constant 1) | 3, 5, 9, 17 = 2**n + 1 |
| T0**2 (f(a) = f(b) = 1 implies a and b nonzero) | 2, 6, 40, 1376 |
| T0**3 | 2, 6, 38, 944 |
| M and T0**2 (intersecting monotone functions) | 2, 4, 12, 81 |

Post's Lattice of Clones:
Clone Definition: a clone on {0,1} is a set of Boolean functions closed under composition and containing all projections; for a set B of connectives [B] is the smallest clone containing B; Post (1941) described all clones
Post Lattice Size: the lattice of clones on {0,1} is countably infinite, every clone is finitely generated, and there are eight infinite families indexed by k >= 2 plus finitely many other clones; the lattice of clones on three or more elements has the cardinality of the continuum (Janov-Muchnik 1959)
Post Symmetry: duality f -> f^d (not f(not x)) is an automorphism of the lattice exchanging 0 and 1 roles (P0 with P1, T0**k with T1**k, Lambda with V)
Post Functional Completeness: a set of connectives is functionally complete iff it is contained in none of the five maximal clones T0 (0-preserving), T1 (1-preserving), M (monotone), A (affine) and D (self-dual); restated criterion in M01 (Post classification)
Threshold Function th(n,k): th(n,k)(x) = 1 iff at least k of x1..xn are 1; th(n,1) is the n-fold or, th(n,n) the n-fold and, th(3,2) = maj; these generate the infinite families of Post's lattice
Clone Table:
| expression | result |
|---|---|
| **Clones containing both constants or large (basis)** | |
| all functions | basis or, not (also nand, nor) |
| P0 (0-preserving) | basis or, xor |
| P1 (1-preserving) | basis and, implies |
| P (constant-preserving) | basis x ? y : z (if-then-else) |
| M (monotone) | basis and, or, 0, 1 |
| MP0, MP1, MP | bases and/or/0, and/or/1, and/or |
| D (self-dual) | basis maj, not |
| DP | basis maj, x xor y xor z |
| DM | basis maj alone (monotone self-dual functions) |
| A (affine) | basis xnor (equivalence), 0 |
| AD, AP0, AP1, AP | bases not with x xor y xor z, xor, xnor, x xor y xor z |
| U (essentially unary) | basis not, 0 |
| UD, UM, UP0, UP1 | bases not, constants 0 and 1 together, 0, 1 |
| Lambda, LambdaP0, LambdaP1, LambdaP | bases and/0/1, and/0, and/1, and |
| V, VP0, VP1, VP | bases or/0/1, or/0, or/1, or |
| **Infinite families (k >= 2)** | |
| T0**k | basis th(k+1,k) with nonimplication (x and not y); consists of f with f(a1) = ... = f(ak) = 1 implying a1 and ... and ak nonzero; T0**inf = nonimplication |
| T1**k | basis th(k+1,2) with implication; dual of T0**k; T1**inf = implication |
| PT0**k, PT1**k | constant-preserving subclones of the T families; bases th(k+1,k) with x and (y -> z) and th(k+1,2) with x or (y xor z) |
| MT0**k, MT1**k | monotone subclones with constants; bases th(k+1,k) with 0 and th(k+1,2) with 1 |
| MPT0**k, MPT1**k | monotone constant-preserving subclones; MPT0**2 basis maj with x and (y or z); for k >= 3 basis th(k+1,k) (resp. th(k+1,2)) alone |
| bottom clone | the clone of projections only, basis empty |
| **Containments to remember** | |
| maximal clones | T0 = P0, T1 = P1, M, A, D are exactly the five maximal clones |
| minimal clones | the minimal nontrivial clones are generated by: constant 0, constant 1, not (negation), and, or, maj (self-dual monotone), and x xor y xor z (Post) |
| chain of T families | T0**2 contains T0**3 contains ... contains T0**inf, and the intersection of all T0**k is T0**inf (functions bounded above by a variable) |
| maj in the lattice | DM = [maj] consists exactly of the monotone self-dual functions (machine count 1, 2, 4, 12 for n = 1..4, projections included) |

Boolean Function Complexity Measures:
| expression | result |
|---|---|
| **Query and combinatorial measures** | |
| sensitivity s(f) | max over x of the number of coordinates i with f(x) != f(x xor e_i); machine-checked: parity s = n, majority of n (odd) s = (n+1)/2 (n = 3, 5, 7, 9: 2, 3, 4, 5) |
| block sensitivity bs(f) | maximum number of disjoint blocks of coordinates, each flipping f at some input; s <= bs <= D(f) |
| certificate complexity C(f) | max over x of the smallest set of coordinates fixing f(x); bs <= C <= D |
| decision tree depth D(f) | minimum worst-case number of queries; D(f) <= C0(f)*C1(f) (certificate product) |
| polynomial degree deg(f) | degree of the unique real multilinear polynomial in {0,1} variables; deg <= D |
| Sensitivity Theorem (Huang 2019) | bs(f) <= s(f)**4 and deg(f) >= sqrt(s(f)); previously open for 30 years (Nisan-Szegedy sensitivity conjecture) |
| polynomial relations among measures | D(f) <= deg(f)**3 (Midrijanis), D(f) <= bs(f)**3 (Nisan), bs(f) <= deg(f)**2 (Nisan-Szegedy), so s, bs, C, D, deg are polynomially related for total functions |
| parity | s = bs = C = D = deg = n (full complexity, but circuit size n-1 over xor gates) |
| OR of n variables | s = bs = C = D = n, deg = n, quantum query complexity Theta(sqrt n) (Grover) |
| **Influence and spectrum** | |
| influence of variable i | Inf_i(f) = Pr over uniform x of [f(x) != f(x xor e_i)]; total influence I(f) = sum_i Inf_i(f) = average sensitivity |
| total influence examples | parity I = n (machine-checked); majority of odd n has I = n*C(n-1,(n-1)/2)/2**(n-1) ~ sqrt(2n/pi) (machine-checked 1.5, 1.875, 2.1875, 2.4609 for n = 3, 5, 7, 9) |
| Poincare inequality | for F: {-1,1}**n -> {-1,1}, Var(F) = 4*Pr[F = 1]*Pr[F = -1] = sum over nonempty S of Fhat(S)**2 <= sum_S \|S\| Fhat(S)**2 = I(F) |
| edge-isoperimetric inequality | a vertex set S of the n-cube has at least \|S\|*(n - log2 \|S\|) edges leaving it, with equality for subcubes (Harper, Bernstein, Hart) |
| KKL theorem | every balanced f has a variable with Inf_i >= c*log n / n (Kahn-Kalai-Linial 1988); Friedgut junta theorem: f of influence I is epsilon-close to a junta on 2**(O(I/epsilon)) variables |

==================== CANONICAL FORMS AND TWO-LEVEL MINIMISATION ====================

Canonical and Normal Forms:
Minterm Definition: the minterm m_i of n variables is the product of all n literals true exactly at the input whose binary index is i; there are 2**n minterms (the atoms of the free algebra), m_i * m_j = 0 for i != j and sum_i m_i = 1
Maxterm Definition: the maxterm M_i is the sum of all n literals false exactly at index i, with M_i = (m_i)'; there are 2**n maxterms and M_i + M_j = 1 for i != j
Canonical Sum of Products: f = sum over true points i of m_i, unique for each function (the full disjunctive normal form); it has weight(f) terms and n * weight(f) literals
Canonical Product of Sums: f = product over false points i of M_i, unique (full conjunctive normal form); conversion between the forms exchanges the sets of true and false indices
Shorthand Notation: f = Sigma m(i1,...,ik) lists minterm indices of the ON-set, f = Pi M(j1,...) the maxterm indices of the OFF-set, and Sigma d(...) the don't-care set of an incompletely specified function; Sigma m and Pi M index sets partition {0,...,2**n - 1}
Cost Measures: two-level cost is counted as number of terms, number of literals, number of gate inputs, or product lines of a PLA (area proportional to (2n + m) * p for n inputs, m outputs and p product terms); multilevel cost uses factored literals or gate equivalents
Parity Needs Exponential Normal Forms: the n-variable parity function has 2**(n-1) prime implicants and both its minimum DNF and CNF have 2**(n-1) terms of n literals (machine-checked prime counts 4, 8, 16, 32 for n = 3..6)
Terms Needed in Machine-Checked Cases: over all 4-variable functions the minimum SOP has at most 8 terms and 32 literals (achieved by parity and xnor), distribution of minimum term counts for nonzero functions 1:81, 2:1804, 3:13472, 4:28904, 5:17032, 6:3704, 7:512, 8:26 (exact search over all 65535 functions)
Minimum SOP Table for Fewer Variables: nonzero 2-variable functions need 1 term (9 functions) or 2 terms (6); 3-variable nonzero functions need 1 (27), 2 (130), 3 (88) or 4 (10) terms (machine-checked, minimum terms first)
Maximal Number of Prime Implicants: a function of n variables can have up to about 3**n / n prime implicants (Chandra-Markowsky 1978, order of magnitude); exact maxima machine-found: 6 for n = 3 and 13 for n = 4
Blake Canonical Form: the disjunction of all prime implicants (Blake 1937, the complete sum) is the unique irredundant-with-absorption representation containing every prime; it is obtained from any SOP by iterated consensus and absorption
Iterated Consensus Method: repeatedly add consensus terms (x*A + x'*B gives A*B when A*B has no complementary pair) and delete absorbed terms until stable (Quine 1952, Tison 1967 organises it by variable); output is the set of all primes
Quine's Theorem: a minimum-cost SOP for a function (cost monotone in term size) uses only prime implicants; hence two-level minimisation is a prime generation step followed by a set covering step
Karnaugh Map Adjacency: a Karnaugh map orders rows and columns by the reflected Gray code so that cells differ in exactly one variable between neighbours (including wraparound); a rectangle of 2**k true cells aligned to the grid is a product term of n - k literals
Karnaugh Map Limits: maps are practical to 4 variables, usable to 6 (stacked layers, adjacent layers also adjacent), and unusable beyond; for 5 variables mirror symmetry about the centre line adds adjacencies
Don't-Care Exploitation: treat don't-care cells as 1 for enlarging prime implicants but do not require them to be covered; with d don't cares there are 2**d completions and exact minimisation chooses the best implicitly
Implicant Definitions: an implicant is a product term contained in f; a prime implicant is an implicant no proper subterm of which is an implicant; an essential prime covers a minterm no other prime covers; a cover is irredundant if no term can be removed
Essential Prime Rule: all essential primes belong to every minimum cover; after removing the minterms they cover, row dominance and column dominance reductions apply to the covering matrix
Cyclic Prime Chart: when no essential prime exists and no dominance applies the chart is cyclic; the smallest example f = Sigma m(0,1,2,5,6,7) has six primes (00-, 0-0, -01, -10, 1-1, 11-), no essential prime and two minimum covers of 3 terms (machine-checked)
Quine-McCluskey Worked Example: f = Sigma m(4,8,10,11,12,15) + d(9,14) has prime implicants -100, 10--, 1--0, 1-1- (written A B C D) and a unique 3-term minimum cover BC'D' + AB' + AC (machine-checked; matches the standard textbook example)
Quine-McCluskey Procedure: group minterms (and don't cares) by number of ones, combine terms from adjacent groups differing in one bit to terms with a dash, mark combined terms, repeat; unmarked terms are the primes; then solve the covering table
Quine-McCluskey Complexity: running time and memory grow exponentially in n (up to about 3**n/n primes) and the covering step is set cover (NP-hard); practical limit near 10-15 inputs for the classical tabular form and somewhat more with implicit methods
Minimum DNF Hardness: computing a minimum DNF from a truth table is NP-complete (Masek 1979) and and NP-hard to approximate within a factor n**gamma for some constant gamma > 0 (Umans 1999)
Petrick's Method: write the covering condition as a product over minterms of sums of the primes covering them, multiply out with absorption and pick the product with fewest terms (or lowest cost); exponential in the worst case
Covering Table Reductions: essential columns, row dominance (drop a minterm whose cover set contains another's) and column dominance (drop a prime covered at no greater cost by another) iterate to a cyclic core; Gimpel's reduction handles some cyclic cores
Multi-Output Minimisation: shared product terms across outputs reduce PLA area; the primes of interest are multi-output primes (tags of outputs sharing a term) and minimisation of multi-output functions is again a covering problem (Quine-McCluskey extension, Espresso-MV)
Positional Cube Notation: each variable is coded with two bits (one per phase) with 10 and 01 for the two literals, 11 for absent (dash) and 00 for a void cube; cube intersection is bitwise and, supercube is bitwise or, cofactors are shifts
Espresso Loop: EXPAND (grow each cube to a prime against the OFF-set), IRREDUNDANT (select a minimal subcover), REDUCE (shrink cubes to enable a different expansion), repeated until the cost stops decreasing; the result is prime and irredundant but not guaranteed minimum; reported savings are orders of magnitude in time and memory against Quine-McCluskey (Brayton et al. 1984)
Espresso Unate Recursive Paradigm: tautology checking, cover complement and containment are computed by Shannon recursion on the most binate variable with unate-cover shortcuts; unate covers are tautologies iff they contain the universal cube
Espresso-Exact and Scherzo: exact minimisation generates all primes (by consensus or implicit methods) and solves unate covering by branch and bound with reductions; ZDD-based implicit methods (Coudert-Madre, Minato) handle thousands of primes without enumeration
Espresso Software: original ESPRESSO C code version 2.3 dated 1988 from Berkeley, ESPRESSO-AB/EQNTOTT update 9.0 of 2008, Logic Friday GUI and PyEDA bindings; input is a PLA truth table with type fd (ON and DC sets) or fr (ON and OFF sets)
Hazard-Free Two-Level Minimisation: Nowick-Dill method computes dynamic-hazard-free primes (dhf-primes) covering the required cubes while avoiding privileged cubes; the minimum hazard-free cover can be larger than the minimum cover and may not exist for some transitions
Lower Bounds for Covers: an independent set of minterms no two of which share an implicant gives a lower bound on the number of terms in any cover; a fooling set of size 2**(n-1) for parity proves its DNF size
Ashenhurst-Curtis Decomposition: f(X) = g(h(A), B) with A and B disjoint (simple disjoint decomposition) exists iff the decomposition chart for bound set A has column multiplicity at most 2; general Curtis decomposition with column multiplicity mu needs ceil(log2 mu) intermediate functions
Column Multiplicity Bound: for a bound set of size b out of n variables the column multiplicity satisfies mu <= min(2**b, 2**(2**(n-b))); decompositions are the basis of LUT mapping and functional decomposition in synthesis
Sum-of-Products versus Factored Form: a factored form (parenthesised expression tree) with L literals needs at most L - 1 two-input gates; factoring reduces literals, e.g. ac + ad + bc + bd = (a + b)(c + d) from 8 to 4 literals
Algebraic Division: weak (algebraic) division F = Q*D + R treats variables as independent symbols so that Q and D have disjoint support; kernels and co-kernels (Brayton-McMullen 1982) are the candidate divisors for multilevel factoring (see Fallback part)
Boolean Division and Don't Cares: Boolean division uses identities x*x' = 0 and x*x = x and external or internal don't cares (satisfiability, observability) to find more divisors than algebraic division at higher cost

Machine-Checked Two-Level Statistics:
| expression | result |
|---|---|
| **Exhaustive over all functions** | |
| n = 2: nonzero functions by minimum terms | 1 term: 9, 2 terms: 6 |
| n = 3: nonzero functions by minimum terms | 1: 27, 2: 130, 3: 88, 4: 10 |
| n = 4: nonzero functions by minimum terms | 1: 81, 2: 1804, 3: 13472, 4: 28904, 5: 17032, 6: 3704, 7: 512, 8: 26 |
| max literals in a minimum SOP (terms first) | 4, 12, 32 for n = 2, 3, 4 |
| maximum prime implicants | 6 for n = 3, 13 for n = 4 |
| greedy prime-cover heuristic suboptimal | 4096 of the 65535 nonzero 4-variable functions (6.25 percent); 66 of 300 random 5-variable functions at density 1/2 (maximum excess 2 terms) |
| **Hazard property of the complete sum** | |
| SOP of all primes is static-1-hazard-free | machine-checked for every 3- and 4-variable function: every pair of adjacent true minterms lies in a common prime (Eichelberger 1965) |

==================== GATES, UNIVERSAL SETS AND GATE-LEVEL COSTS ====================

Gates and Universal Constructions:
| expression | result |
|---|---|
| **Gate counts in NAND2 (machine-verified; NOR2 duals identical)** | |
| NOT | 1 NAND (tie inputs) |
| AND2 | 2 NAND |
| OR2 | 3 NAND |
| XOR2 | 4 NAND (shared nand(x,y) fed to two more nands) |
| XNOR2 | 5 NAND |
| MUX2 (data a, b select s) | 4 NAND including the select inverter |
| half adder | 5 NAND (xor 4 plus the shared nand inverted) |
| full adder | 9 NAND2 (standard construction; minimality 9 is a literature result, not re-proved here) |
| **Two-input gate counts over all 16 binary gates (machine-computed exact minima)** | |
| maj3 = ab + ac + bc | 4 gates (complemented inputs and outputs free) |
| xor3 | 2 gates |
| mux x1 ? x2 : x3 | 3 gates |
| and3 and or3 | 2 gates |
| hardest 3-variable functions | 24 of the 256 functions need 4 gates; counts by cost 0..4 are 8, 30, 114, 80, 24 (exhaustive search over circuits with sharing) |
| **Static CMOS transistor counts** | |
| inverter | 2 transistors |
| NAND2 and NOR2 | 4 each; NANDk and NORk use 2k |
| AND2 and OR2 | 6 (NAND/NOR plus inverter) |
| AOI21 and OAI21 | 6; AOI22 and OAI22 8 |
| XOR2 from four NAND2 | 16; a complex-gate static form with input inverters 12; pass-gate XOR variants fewer but with degraded swing or weaker drive |
| mirror full adder | 28 transistors (Weste-Harris), carry from an inverting majority gate and sum from the inverted carry |

Gate-Level Delay and Cost Models:
Logical Effort Delay: gate delay d = g*h + p in units of tau where g is logical effort, h electrical effort (load over input capacitance) and p parasitic delay; inverter g = 1, p = 1; NANDk g = (k+2)/3, p = k; NORk g = (2k+1)/3, p = k; two-input XOR g about 4 (Sutherland-Sproull-Harris)
FO4 Delay: an inverter driving four identical inverters has delay (g = 1, h = 4, p = 1) = 5 tau, the technology-independent FO4 unit used to quote logic depth
Optimal Stage Effort: a path of N stages with path effort F = G*B*H has minimum delay N*F**(1/N) + P and best stage effort near 3.6 to 4, so the best number of stages is about log4(F)
Gate Equivalents: area is quoted in NAND2 equivalents (1 GE); typical standard-cell ratios inverter 0.5-0.67, NAND2 1, XOR2 2-3, full adder 5-7, D flip-flop 4-7 GE
Tree Depth for Wide Gates: an n-input AND, OR or XOR built from 2-input gates needs n - 1 gates and depth ceil(log2 n); with k-input gates depth ceil(log_k n); balanced XOR tree of 16 inputs: 15 XOR2 and depth 4 (machine-checked)
Fan-In Limits: practical standard-cell libraries stop at 4-input NAND/NOR and 4-input AOI because series stacks of more than 4 transistors slow sharply (quadratic RC growth)
Equality Comparator: n-bit equality a = b costs n XNOR plus an n-input AND tree: 2n - 1 two-input gates and depth 1 + ceil(log2 n)
Magnitude Comparator: a > b is the carry-out of a + not b computed as a prefix problem (propagate-generate pairs with the same operator as adders), depth O(log n) and size O(n)
Decoder: an n-to-2**n decoder needs 2**n n-input ANDs; predecoding in groups of two or three variables with a second AND level reduces gate count and fan-in at the price of one more level
Encoder and Priority Encoder: a 2**n-to-n encoder uses n OR gates of 2**(n-1) inputs; the priority encoder resolves multiple active lines by masking lower-priority inputs with a prefix OR chain
Multiplexer Tree: a 2**k-to-1 multiplexer is a tree of 2**k - 1 two-way multiplexers with depth k; AND-OR form uses 2**k ANDs and one 2**k-input OR; OBDD-shaped (machine-checked BDD sizes 3, 7, 15 for k = 1..3 with select variables first)
Demultiplexer: a 1-to-2**k demultiplexer is the decoder gated by the data bit, 2**k ANDs of k + 1 inputs
Barrel Shifter: shifting or rotating n bits by any amount uses ceil(log2 n) stages of n two-way multiplexers (n*ceil(log2 n) multiplexers) and depth ceil(log2 n); arithmetic shifts add sign fill, funnel shifters merge two words
Leading-Zero Counter: the number of leading zeros of an n-bit word has ceil(log2(n+1)) bits and is computed by a tree combining (all-zero, count) pairs with depth O(log n) and O(n) gates (Oklobdzija)
Population Count: the number of ones of n bits is computed by a tree of full and half adders with n - floor(log2 n) - 1 full adders when column-compressing (machine-checked n < 2000) and depth O(log n)
Majority and Threshold Circuits: maj3 needs four 2-input gates over all 16 gates and also with and/or only (ab + c(a + b)); majority of n bits has monotone formulas of size O(n**5.3) (probabilistic proof, Valiant 1984) and explicit polynomial-size ones via sorting networks (AKS)
Constant-Depth Wide-Gate Circuits: an unbounded fan-in AND/OR layer computes any function in depth 2 (DNF) with 2**(n-1) gates worst case, so depth-2 is universal but exponential in size for parity
Wired Logic and Tri-State: open-collector or tri-state outputs realise wired-AND or bus-multiplexing; at most one driver may be active, enforced by one-hot enables (timing hazards on enable overlap)
Gate Symbols and Bubble Pushing: an inverting bubble can be moved across a gate by De Morgan, turning NAND into OR with inverted inputs; bubble pushing converts AND-OR to NAND-NAND and OR-AND to NOR-NOR at equal gate count

==================== CIRCUIT COMPLEXITY: COUNTING, BOUNDS AND CLASSES ====================

Models and Measures:
Boolean Circuit: a directed acyclic graph with n inputs and gates from a basis (B2 = all 16 two-input functions, U2 = B2 without xor and xnor, or and/or/not with fan-in 2 or unbounded); size = number of gates, depth = longest input-output path, formula = circuit whose gates have fan-out 1 (a tree), formula size = number of leaves
Complexity Measures: C(f) minimum circuit size, D(f) minimum depth, L(f) minimum formula size over the chosen basis; D(f) >= ceil(log2 n) for f depending on all n inputs with fan-in 2, C(f) <= L(f), D(f) = O(log L(f)) (Spira, Brent depth reduction)
Basis Dependence: sizes over B2 and U2 differ by a constant factor at most 3 (replace xor by three gates) and the exponents of polynomial bounds are basis independent
Shannon Counting Argument: the number of circuits with s two-input gates over B2 on n inputs is at most (n+s) * (16*(n+s)**2)**s, which falls below 2**(2**n) unless s >= (1 - o(1)) * 2**n / n, so almost all n-variable functions need circuits of size about 2**n / n (Shannon 1949)
Lupanov Upper Bound: every n-variable function has a circuit of size (1 + o(1)) * 2**n / n over B2 and over U2 (Lupanov 1958), so the Shannon function max_f C(f) equals (1 + o(1)) 2**n / n; for formulas the corresponding value is (1 + o(1)) * 2**n / log2 n (Lupanov)
Machine-Computed Counting Bound: the count prod_(i=0..s-1) 16*C(n+i,2) * (n+s) >= 2**(2**n) first holds at s = 2, 2, 4, 7, 13, 23, 41, 75, 136 for n = 3..11 (against 2**n/n = 2.7, 4, 6.4, 10.7, 18.3, 32, 56.9, 102, 186); the true maximum for n = 3 is 4 (exhaustive, below)
Exact Circuit Sizes for Three Variables: exhaustive search over circuits with sharing over B2 (negation and constants free) shows 8 functions need 0 gates, 30 need 1, 114 need 2, 80 need 3 and 24 need 4 (maximum 4, machine-computed); majority and exactly-one-of-three need 4, xor3 needs 2, mux needs 3
Exact Sizes for Four and Five Variables: Knuth (TAOCP 7.1.2) tabulated exact minimum gate counts over B2 for all 222 NPN classes of 4-variable functions (maximum 7) and for all 616126 NPN classes of 5 variables (maximum 12); 6-variable exact values are out of reach by exhaustion
Circuit Minimisation Problem MCSP: given a truth table and s decide whether C(f) <= s; in NP, not known to be NP-complete (tied to natural-proofs barriers by Kabanets-Cai 2000); the partial-function version was shown NP-hard (Hirahara 2022)
Size Hierarchy: for s(n) up to about 2**n / n, circuits of size s + O(s) compute strictly more functions than size s, by counting
Time to Circuit Translation: a language in TIME(t(n)) has circuits of size O(t(n) log t(n)) (Pippenger-Fischer), O(t(n)) for oblivious machines; P is contained in P/poly, so a superpolynomial circuit lower bound for an NP function would separate P from NP

Lower Bounds on Explicit Functions:
| expression | result |
|---|---|
| **General circuits** | |
| best explicit bounds for n-input functions over B2 | 2n (Paul 1977), 2.5n (Stockmeyer), 3n - o(n) (Blum 1984), (3 + 1/86)n - o(n) (Find-Golovnev-Hirsch-Kulikov 2016), 3.1n - o(n) (Li-Yang 2022); no superlinear bound is known for any function in NP |
| parity over B2 | exactly n - 1 xor gates |
| parity over U2 (and/or with free negation) | exactly 3(n - 1) gates (Schnorr 1974) |
| lower bounds over U2 | 5n - o(n) (Iwama-Morizumi 2002), improving 4.5n (Lachish-Raz 2001) |
| **Formulas** | |
| Subbotovskaya 1961 | parity needs De Morgan formulas of size Omega(n**1.5) by random restrictions |
| Khrapchenko 1971 | parity needs De Morgan formula size at least n**2 (leaves), tight |
| Neciporuk 1966 | explicit functions need formula size Omega(n**2 / log n) over B2 |
| Andreev function and Hastad 1998 | formula size n**(3 - o(1)) over De Morgan; Tal 2014 refined to n**3 / (log**2 n * (log log n)**3) |
| **Constant depth** | |
| Ajtai 1983, Furst-Saxe-Sipser 1984 | parity is not in AC0 (polynomial size, constant depth, unbounded fan-in and/or) |
| Hastad 1986/1987 | depth-d circuits for parity need size 2**(Omega(n**(1/(d-1)))), tight up to the constant in the exponent |
| Hastad switching lemma | a width-w DNF hit by a random restriction leaving each variable free with probability p becomes a decision tree of depth at least t with probability at most (5*p*w)**t |
| Razborov-Smolensky 1987 | AC0 circuits with mod-p gates (p prime) need exponential size for mod-q with q not a power of p; majority is not in AC0[p] of subexponential size |
| Williams 2011, Murray-Williams 2018 | NEXP is not in ACC0 and NQP is not in ACC0 (algorithmic method from faster satisfiability for ACC0 circuits) |
| **Monotone circuits** | |
| Razborov 1985 | monotone circuits for the clique function need size n**(Omega(log n)); Alon-Boppana 1987 improved this to exponential, 2**(Omega((n/log n)**(1/3))) for a suitable clique size |
| Andreev 1985, Tardos 1988 | explicit NP function with exponential monotone complexity; a function in P (Tardos, from the Lovasz theta function) with exponential monotone but polynomial general complexity |
| Rossman 2008 | bounded-depth circuits (with negations) deciding k-clique on n-vertex graphs for constant k need size Omega(n**(k/4)) |
| majority | monotone circuits of size O(n log n) via AKS sorting networks (depth O(log n)); monotone formulas of size O(n**5.3) by Valiant's probabilistic construction |
| **Barriers** | |
| natural proofs (Razborov-Rudich 1997) | a constructive, large combinatorial property useful against P/poly would break strong pseudorandom generators; known AC0 and ACC-type proofs are natural |
| relativization and algebrization | diagonalisation-based proofs relativize and cannot separate P from NP (Baker-Gill-Solovay 1975); algebrizing techniques also fail (Aaronson-Wigderson 2008) |
| Karp-Lipton | if NP has polynomial-size circuits then the polynomial hierarchy collapses to its second level; Adleman: BPP is in P/poly |
| Kannan 1982 | the class Sigma_2 intersect Pi_2 contains functions with no circuits of size n**k for any fixed k |

Circuit Classes and Their Inclusions:
NC Hierarchy: NC**i is the class of functions with polynomial-size, depth O(log**i n) circuits of fan-in 2 and/or/not; NC = union of NC**i; NC**0 has constant depth so each output depends on O(1) inputs
AC Hierarchy: AC**i is the same with unbounded fan-in and/or gates; AC**0 contains addition and comparison but not parity or majority; NC**i is contained in AC**i is contained in NC**(i+1)
TC and ACC Classes: TC**i adds majority (threshold) gates of unbounded fan-in; ACC0[m] adds mod-m gates to AC0; chain NC0 < AC0 < AC0[p] < ACC0 <= TC0 <= NC1 (strictness of the first steps is known, TC0 versus NC1 is open)
Class Inclusion Chain: NC0, AC0, ACC0, TC0, NC1, L (logspace), NL, AC1, NC2, ..., NC, P with each class contained in the next; whether NC = P is open (circuit value is P-complete and believed not parallelisable)
Uniformity: DLOGTIME-uniform families have a deterministic log-time machine that reads n in binary and answers questions about gate types and wiring; DLOGTIME-uniform AC0 equals first-order logic with BIT predicates (Barrington-Immerman-Straubing), see finite model theory in M01 and complexity classes in M07
Spira and Brent Depth Reduction: a formula of size s can be rebalanced to depth O(log s) (Spira 1971), so polynomial-size formulas are exactly the class NC1 (polynomial-size, logarithmic-depth bounded fan-in circuits)
Barrington's Theorem: NC1 equals the languages decided by width-5 polynomial-length permutation branching programs (Barrington 1989), by a commutator-based simulation of formulas in the group A5
Karchmer-Wigderson Games: the minimum depth of a circuit computing f equals the communication complexity of the game in which two players holding x in f**-1(1) and y in f**-1(0) must find a coordinate where they differ; depth lower bounds follow from communication bounds
Arithmetic in Circuit Classes: addition and comparison of n-bit numbers are in AC0, iterated addition and multiplication in TC0 (carry-save trees plus majority, Wallace-tree style), division and iterated multiplication also in DLOGTIME-uniform TC0 (Hesse-Allender-Barrington 2002)
Multiplication Complexity: schoolbook O(n**2), Karatsuba O(n**1.585), Schonhage-Strassen O(n log n log log n), Harvey-van der Hoeven 2021 O(n log n) bit operations (algorithmic statements belong to the algorithm-complexity and number-theory catalogs)
Symmetric Function Upper Bounds: every symmetric function has circuits of size O(n) over B2 (about 4.5n + o(n) by Demenkov-Kojevnikov-Kulikov-Yaroslavtsev 2010, majority included); mod-3 has circuits of size 3n + o(n); popcount by column compression needs n - floor(log2 n) - 1 full adders (machine-checked)
Branching Program Bounds: Neciporuk gives n**2 / log**2 n lower bounds for deterministic branching programs of explicit functions; OBDD sizes appear in the BDD part; polynomial-size branching programs capture nonuniform logspace L/poly
Random Restrictions: fixing each variable independently to 0 or 1 or leaving it free (probability p of free) shrinks formula size by about p**1.5 (Subbotovskaya), improved to p**(2 - o(1)) (Hastad), and collapses AC0 circuits, the engine of the constant-depth lower bounds

==================== ADDERS: RIPPLE, LOOKAHEAD, PREFIX, SELECT AND SKIP ====================

Adder Fundamentals:
Half Adder: sum = a xor b and carry = a and b (2 gates, depth 1; 5 NAND2); the pair counts the ones among two bits
Full Adder: sum = a xor b xor cin and cout = a*b + cin*(a xor b) = maj(a, b, cin) (5 two-input gates; depth 3 from the a and b inputs and 2 from cin); a full adder is a (3,2) counter: a + b + cin = sum + 2*cout (machine-checked over all inputs)
Generate and Propagate: g_i = a_i and b_i and p_i = a_i xor b_i (or t_i = a_i or b_i, the transmit form); carries obey c_(i+1) = g_i + p_i * c_i and sum s_i = p_i xor c_i; with t_i in place of p_i the carry equation still holds because g_i implies t_i
Ripple-Carry Adder: n full adders in a chain with 5n - 3 two-input gates when the first stage is a half adder (machine-checked 37, 77, 157, 317 for n = 8, 16, 32, 64) and depth 2n - 1; delay linear in n through the carry chain
Carry-Lookahead Equations: c_(i+1) = g_i + p_i*g_(i-1) + p_i*p_(i-1)*g_(i-2) + ... + p_i...p_0*c_0 flattens the chain into two-level logic with fan-in growing with i, so wide blocks use block generate G and block propagate P: G = g3 + p3 g2 + p3 p2 g1 + p3 p2 p1 g0 and P = p3 p2 p1 p0 for four bits
Group Carry Lookahead: 4-bit lookahead units combine blocks hierarchically (as in the 74182 unit); for n = 4**k the carry delay is about 2k gate-group delays, so O(log_4 n) with fan-in 4, and the cost is O(n) gates
Parallel-Prefix Formulation: define the associative operator (g2,p2) o (g1,p1) = (g2 + p2*g1, p2*p1) (more significant operand first); the carry into bit i + 1 is the first component of the prefix (g_i,p_i) o ... o (g_0,p_0), so any prefix network is an adder carry network (Brent-Kung 1982)
Prefix Network Costs: gate count of a prefix adder in 2-input AND/OR/XOR gates equals 2n + 3 * (number of prefix operator cells) (machine-checked for every architecture below, n = 4..64), because each cell costs 3 gates and the n - 1 final cells need no propagate; depth is the number of cell levels times 2 plus a constant
Snir Lower Bound: a prefix circuit on n inputs with size s and depth d satisfies s + d >= 2n - 2 (Snir 1986), so networks cannot be simultaneously minimal in size and depth; Kogge-Stone, Sklansky and Brent-Kung sit at different corners of the tradeoff
Kogge-Stone Adder: ceil(log2 n) levels of prefix cells with fan-out 2 and span doubling per level; n*log2(n) - n + 1 cells for n a power of two (machine-checked 17, 49, 129, 321 for n = 8, 16, 32, 64), simulated depth 2*log2(n) + 1 gate delays; wiring congestion and area grow as n log n (Kogge-Stone 1973)
Brent-Kung Adder: 2*log2(n) - 1 cell levels and 2n - 2 - log2(n) cells (machine-checked 11, 26, 57, 120), simulated depth 4*log2(n) - 2 gate delays; minimum cell count among logarithmic-depth regular networks, low fan-out and wiring (Brent-Kung 1982, area O(n log n) layout in time O(log n))
Sklansky Adder: log2(n) cell levels and (n/2)*log2(n) cells (machine-checked 12, 32, 80, 192), simulated depth 2*log2(n) + 2; fan-out doubles each level up to n/2, so real delay grows with buffering (Sklansky 1960 conditional-sum structure)
Han-Carlson Adder: Kogge-Stone on the odd positions plus one extra level, log2(n) + 1 cell levels and (n/2)*log2(n) cells (machine-checked 12, 32, 80, 192), simulated depth 2*log2(n) + 3; halves the wiring of Kogge-Stone for one more level
Ladner-Fischer Family: prefix networks of depth log2(n) + k for k = 0, 1, 2, ... interpolate between the Sklansky-like minimum-depth extreme and the linear-size Brent-Kung-like extreme; for fixed k the size is linear in n with a constant that decreases as k grows (Ladner-Fischer 1980)
Knowles Family: Kogge-Stone variants with fan-out 2**j at level j chosen from the sequence [x1,x2,...], trading wire count against fan-out; [1,1,1,1] is Kogge-Stone (Knowles 1999)
Lynch-Swartzlander and Hybrid Adders: hybrids use Manchester carry chains in dynamic or pass-transistor logic; lower area than Kogge-Stone with log depth but need a process that supports the chain
Ling Adder: with transmit t_i and pseudo-carry H_(i+1) = g_i + c_i the carry satisfies c_(i+1) = t_i * H_(i+1) and H_(i+1) = g_i + t_(i-1) * H_i, so the carry network needs one fewer gate delay in the first level and the sum is s_i = p_i xor (t_(i-1) H_i) (machine-checked exhaustively n = 6; Ling 1981)
Carry-Skip Adder: ripple blocks each with a block-propagate AND and a skip OR: cout = ripple_cout + P_block * cin; block size b gives delay about (n/b + b) skip steps, optimum b near sqrt(n/2) and O(sqrt n) delay; variable blocks and two skip levels improve to O(n**(1/3)), multilevel to O(log n); false paths make static depth pessimistic
Carry-Select Adder: each block computed twice (carry-in 0 and 1) by ripple adders and selected by a multiplexer chain once the true carry arrives; uniform blocks give depth O(sqrt n) with uniform size sqrt n, variable block sizes increasing by one per block (about sqrt(2n) blocks) keep each block just in time; cost about twice the ripple adder plus multiplexers
Conditional-Sum Adder: recursive carry-select halving the block size to bits, depth O(log n) and O(n log n) gates with fan-out up to n/2 (Sklansky); the bottom level pairs 2-bit conditional sums
Carry-Increment Adder: ripple blocks with a prefix chain on block carries and an incrementer per block; less area than carry-select at similar depth (Zimmermann 1997 survey of adder architectures for cell-based design)
Carry-Save Adder: a row of n independent full adders reduces three n-bit operands to two (sum vector and carry vector shifted left) in constant depth (2 XOR delays), the basis of multi-operand addition and multiplier reduction trees
4:2 Compressor: two cascaded full adders map four bits of equal weight plus a carry-in to sum, carry and carry-out with x1+x2+x3+x4+cin = sum + 2*(carry + cout); cout does not depend on cin (machine-checked), so compressors chain horizontally without a carry ripple
Redundant and Signed-Digit Adders: carry-free signed-digit addition (digit set {-1,0,1} in radix 2, Avizienis 1961) adds two n-digit numbers in constant depth independent of n; conversion back to binary needs a carry-propagate adder
Residue Adders: in a residue number system with pairwise coprime moduli (for example 2**k - 1, 2**k, 2**k + 1) addition is independent per modulus; modulo 2**k - 1 uses an end-around carry adder, modulo 2**k + 1 a diminished-one adder
End-Around Carry: one's-complement addition adds the carry-out back into the least significant position; modulo 2**n - 1 adders implement the same by a second carry-propagate pass or a cyclic prefix network
Incrementer: x + 1 needs n - 1 AND gates for the prefix of low-order ones plus n xor (or half-adder chain), depth O(log n) with a prefix AND tree; decrement uses the prefix of low-order zeros
Adder-Subtractor: a - b = a + not b + 1; one adder with b xor sub on each b bit and carry-in sub implements both; sign flags N (msb), Z (all zero), C (carry-out) and V = c_(n-1) xor c_n
Comparison from Subtraction Flags: unsigned a < b iff C = 0 after a + not b + 1 (borrow), signed a < b iff N xor V = 1, a = b iff Z = 1, unsigned a > b iff C = 1 and Z = 0 (machine-checked exhaustively n = 6)
Saturating and Overflow Arithmetic: two's-complement overflow occurs iff the carries into and out of the sign bit differ, equivalently both operands share a sign that the result lacks; saturation replaces the result by 2**(n-1) - 1 or -2**(n-1) (machine-checked n = 6)
BCD Adder: decimal digits add with a binary 4-bit adder and +6 correction when the sum exceeds 9 (carry K = C4 + S3*(S2 + S1)); machine-checked for all digit pairs and carry-in
Adder Selection Rules: ripple for short words and area-critical paths, carry-select or carry-skip for medium widths in standard-cell flows, Brent-Kung or Han-Carlson when wiring and power matter, Kogge-Stone or Sklansky with buffering for the fastest 32-128 bit adders, Ling variants in custom logic
Adder Delay Lower Bound: any adder in a bounded fan-in basis has depth at least log2 n + O(1) because the most significant output depends on all 2n inputs (information-theoretic fan-in bound), so prefix adders are within a constant factor of optimal depth

Simulated Adder Netlists:
| expression | result |
|---|---|
| **Simulated adder netlists n = 8 (2-input AND/OR/XOR gates, unit gate delay, exhaustively or randomly checked)** | |
| ripple-carry 8-bit | prefix cells none, gates 37 (AND 15, OR 7, XOR 15), depth 15 |
| Kogge-Stone 8-bit | prefix cells 17, gates 67 (AND 35, OR 17, XOR 15), depth 7 |
| Sklansky 8-bit | prefix cells 12, gates 52 (AND 25, OR 12, XOR 15), depth 8 |
| Brent-Kung 8-bit | prefix cells 11, gates 49 (AND 23, OR 11, XOR 15), depth 10 |
| Han-Carlson 8-bit | prefix cells 12, gates 52 (AND 25, OR 12, XOR 15), depth 9 |
| **Simulated adder netlists n = 16 (2-input AND/OR/XOR gates, unit gate delay, exhaustively or randomly checked)** | |
| ripple-carry 16-bit | prefix cells none, gates 77 (AND 31, OR 15, XOR 31), depth 31 |
| Kogge-Stone 16-bit | prefix cells 49, gates 179 (AND 99, OR 49, XOR 31), depth 9 |
| Sklansky 16-bit | prefix cells 32, gates 128 (AND 65, OR 32, XOR 31), depth 10 |
| Brent-Kung 16-bit | prefix cells 26, gates 110 (AND 53, OR 26, XOR 31), depth 14 |
| Han-Carlson 16-bit | prefix cells 32, gates 128 (AND 65, OR 32, XOR 31), depth 11 |
| carry-skip block 4 16-bit | gates 92 (AND 43, OR 18, XOR 31, NOT 0), structural depth 34 |
| carry-skip block 8 16-bit | gates 86 (AND 39, OR 16, XOR 31, NOT 0), structural depth 32 |
| carry-select uniform blocks of 4 16-bit | gates 149 (AND 67, OR 39, XOR 40, NOT 3), structural depth 16 |
| **Simulated adder netlists n = 32 (2-input AND/OR/XOR gates, unit gate delay, exhaustively or randomly checked)** | |
| ripple-carry 32-bit | prefix cells none, gates 157 (AND 63, OR 31, XOR 63), depth 63 |
| Kogge-Stone 32-bit | prefix cells 129, gates 451 (AND 259, OR 129, XOR 63), depth 11 |
| Sklansky 32-bit | prefix cells 80, gates 304 (AND 161, OR 80, XOR 63), depth 12 |
| Brent-Kung 32-bit | prefix cells 57, gates 235 (AND 115, OR 57, XOR 63), depth 18 |
| Han-Carlson 32-bit | prefix cells 80, gates 304 (AND 161, OR 80, XOR 63), depth 13 |
| carry-skip block 4 32-bit | gates 192 (AND 91, OR 38, XOR 63, NOT 0), structural depth 70 |
| carry-skip block 8 32-bit | gates 184 (AND 87, OR 34, XOR 63, NOT 0), structural depth 66 |
| carry-select uniform blocks of 4 32-bit | gates 325 (AND 147, OR 87, XOR 84, NOT 7), structural depth 28 |
| **Simulated adder netlists n = 64 (2-input AND/OR/XOR gates, unit gate delay, exhaustively or randomly checked)** | |
| ripple-carry 64-bit | prefix cells none, gates 317 (AND 127, OR 63, XOR 127), depth 127 |
| Kogge-Stone 64-bit | prefix cells 321, gates 1091 (AND 643, OR 321, XOR 127), depth 13 |
| Sklansky 64-bit | prefix cells 192, gates 704 (AND 385, OR 192, XOR 127), depth 14 |
| Brent-Kung 64-bit | prefix cells 120, gates 488 (AND 241, OR 120, XOR 127), depth 22 |
| Han-Carlson 64-bit | prefix cells 192, gates 704 (AND 385, OR 192, XOR 127), depth 15 |
| carry-skip block 4 64-bit | gates 392 (AND 187, OR 78, XOR 127, NOT 0), structural depth 142 |
| carry-skip block 8 64-bit | gates 380 (AND 183, OR 70, XOR 127, NOT 0), structural depth 134 |
| carry-select uniform blocks of 4 64-bit | gates 677 (AND 307, OR 183, XOR 172, NOT 15), structural depth 52 |

==================== MULTIPLIERS, DIVIDERS, ALU AND DATAPATH BLOCKS ====================

Multiplier Architectures:
Partial Product Matrix: the product of n-bit unsigned a and b is the sum of n**2 bits a_i*b_j of weight 2**(i+j) arranged in columns; generation costs n**2 AND gates in one gate delay and the reduction of the columns is the whole problem
Braun Array Multiplier: carry-save rows with a ripple final adder, n*(n-2) full adders and n half adders, total 6n**2 - 8n two-input gates and depth 4n - 4 for n >= 3 (machine-checked n = 3..16: 30, 64, 168, 320, 1408 gates for n = 3, 4, 6, 8, 16 and depth 8, 12, 20, 28, 60)
Wallace Tree: reduce each column greedily with (3,2) counters (full adders) and (2,2) counters at every stage until every column has at most two bits, then add the two rows with a fast adder (Wallace 1964); O(log n) stages of constant depth each so multiplication is in O(log n) depth
Wallace Stage Count: stage counts follow the height sequence 2, 3, 4, 6, 9, 13, 19, 28, 42, 63, 94 (each term floor(3/2) times the previous): n rows need as many stages as there are terms of the sequence below n (machine-checked stage counts 3, 3, 4, 5, 6, 7, 8 for n = 5, 6, 8, 12, 16, 24, 32, identical for Wallace and Dadda)
Dadda Multiplier: reduces only as much as the next height d_j in 2, 3, 4, 6, 9, 13, ... requires, postponing work to later stages (Dadda 1965); full adders n**2 - 4n + 3 and half adders n - 1 for n x n, final adder of 2n - 2 bits (machine-checked n = 3..32, 8 x 8 gives 35 full and 7 half adders as in the standard figure)
Wallace versus Dadda: both have the same number of stages; Dadda uses fewer counters but a wider final adder; the greedy Wallace variant simulated here costs 36 full and 25 half adders at 8 x 8 (textbook figures with fewer half adders show 38 full adders), so exact counts depend on the variant while the stage counts agree
Reduction Tree Delay: with a 3:2 counter delay of two XOR delays the multiplier delay is one AND + about 2*log_(1.5)(n/2) XOR delays for the tree + the final adder delay; 4:2 compressor trees reduce stage count by roughly one third
Booth Radix-4 Recoding: with the overlapping triple (y_(2i+1), y_(2i), y_(2i-1)) the digit is -2*y_(2i+1) + y_(2i) + y_(2i-1) in {-2,-1,0,1,2}, so a signed n-bit multiplier needs n/2 partial products (machine-checked for all 8-bit signed multipliers: digits reproduce y); an unsigned n-bit multiplier needs n/2 + 1
Booth Digit Table: bits 000 -> 0, 001 -> +a, 010 -> +a, 011 -> +2a, 100 -> -2a, 101 -> -a, 110 -> -a, 111 -> 0 (select signals: one = y_(2i) xor y_(2i-1), two = a function of all three bits, neg = y_(2i+1)); negative digits add a correction bit at the partial product LSB
Higher-Radix Booth: radix-8 recoding halves rows again but needs the hard multiple 3a computed by an adder before the tree; radix-2**k generally needs the odd multiples 3a, 5a, ... precomputed
Baugh-Wooley Two's-Complement Multiplier: signed a*b mod 2**(2n) equals the unsigned partial product sum with the 2n-2 cross terms a_i b_(n-1) and a_(n-1) b_i (i < n-1) complemented and constants 2**n and 2**(2n-1) added (machine-checked exhaustively n = 5)
Sign Extension Trick: the sign extension of every partial product is replaced by one inverted sign bit per row plus a constant row (1 in the extension columns), removing the long sign-extension columns in two's-complement array and Booth multipliers
Squarer: x**2 = sum_i x_i * 2**(2i) + sum_(i<j) x_i x_j * 2**(i+j+1) needs about n**2/2 partial product bits instead of n**2 because symmetric terms double and x_i * x_i = x_i
Multiply-Accumulate and FMA: a fused multiply-add merges the accumulator into the partial-product tree as an extra row, giving a single rounding; the floating-point FMA aligns the addend, uses a leading-zero anticipator and one final rounding
Truncated and Approximate Multipliers: discarding the least significant columns and adding a compensation constant reduces area roughly in proportion to the discarded partial products at an error bounded by the weights of the discarded columns; DRUM and logarithmic multipliers trade error for area (see Fallback part)
Karatsuba and Toom-Cook in Hardware: Karatsuba reduces multiplications from 4 to 3 per halving (n**1.585) at the cost of extra additions; hardware break-even is near 32-64 bits; Toom-3 uses 5 multiplications of third-size operands (n**1.465)
Constant Multiplication: multiplication by a fixed constant uses shift-add networks with canonical signed digit (CSD) recoding, at most ceil(n/2) nonzero digits and no two adjacent nonzero digits; multiple-constant multiplication shares subexpressions (Hartley 1996, Dempster-Macleod)

Simulated Reduction Trees:
| expression | result |
|---|---|
| **Simulated reduction trees for the 4 x 4 unsigned multiplier (product verified, final adder excluded)** | |
| Wallace (greedy 3:2 and 2:2 per column) 4x4 | 4 full adders, 6 half adders, 2 reduction stages, 4 final-adder columns of height 2 |
| Dadda 4x4 | 3 full adders, 3 half adders, 2 reduction stages, 6 final-adder columns of height 2 |
| **Simulated reduction trees for the 8 x 8 unsigned multiplier (product verified, final adder excluded)** | |
| Wallace (greedy 3:2 and 2:2 per column) 8x8 | 36 full adders, 25 half adders, 4 reduction stages, 11 final-adder columns of height 2 |
| Dadda 8x8 | 35 full adders, 7 half adders, 4 reduction stages, 14 final-adder columns of height 2 |
| **Simulated reduction trees for the 16 x 16 unsigned multiplier (product verified, final adder excluded)** | |
| Wallace (greedy 3:2 and 2:2 per column) 16x16 | 196 full adders, 78 half adders, 6 reduction stages, 25 final-adder columns of height 2 |
| Dadda 16x16 | 195 full adders, 15 half adders, 6 reduction stages, 30 final-adder columns of height 2 |
| **Simulated reduction trees for the 32 x 32 unsigned multiplier (product verified, final adder excluded)** | |
| Wallace (greedy 3:2 and 2:2 per column) 32x32 | 900 full adders, 216 half adders, 8 reduction stages, 55 final-adder columns of height 2 |
| Dadda 32x32 | 899 full adders, 31 half adders, 8 reduction stages, 62 final-adder columns of height 2 |

Division and Square Root:
Restoring Division: n iterations each subtract the divisor, test the sign and restore if negative; one n-bit carry-propagate subtract per quotient bit gives O(n * t_add) latency
Non-Restoring Division: remainder digit alternates between adding and subtracting the divisor (quotient digits in {-1,+1}), one add/subtract per bit and no restore step, with a final correction and conversion of the {-1,+1} digit string to binary
SRT Division: quotient digits in a redundant set {-a,...,a} chosen from a few leading bits of the remainder and divisor (Sweeney-Robertson-Tocher); radix 2 with digits {-1,0,1} and a normalised divisor in [1/2, 1) needs a 3-bit remainder estimate; radix 4 with {-2..2} and redundancy rho = 2/3 uses a table indexed by about 7 remainder bits and 4 divisor bits; carry-save remainder avoids carry propagation
Pentium FDIV Bug: the 1994 Intel Pentium radix-4 SRT divider had five missing entries in its quotient-selection lookup table, causing rare errors in the fourth significant digit; the table must satisfy containment inequalities for every cell
Newton-Raphson Reciprocal: x_(k+1) = x_k * (2 - d*x_k) satisfies 1 - d*x_(k+1) = (1 - d*x_k)**2 (quadratic convergence); with seed x_0 = 48/17 - 32/17 * d on d in [1/2, 1] the relative error is at most 1/17 (2**-4.09) and machine-checked maxima after 1..4 iterations are 2**-8.2, 2**-16.3, 2**-32.7, 2**-65.4, so 3 iterations suffice for single and 4 for double precision before the final correction
Goldschmidt Division: multiply numerator and denominator by successive factors F_k = 2 - D_k so that D_k tends to 1 and N_k to the quotient; the two multiplications per step are independent (pipelinable) but rounding errors do not self-correct like Newton
Digit-Recurrence Square Root: shares hardware with SRT division, one digit per iteration with residual w_(j+1) = r*w_j - s_(j+1)*(2*S_j + s_(j+1)*r**(-(j+1))); reciprocal square root by Newton y_(k+1) = y_k*(3 - x*y_k**2)/2 converges quadratically
CORDIC: rotation by pseudo-rotations x' = x - d*y*2**-i, y' = y + d*x*2**-i, z' = z - d*atan(2**-i), d = +1 or -1 by the sign of z; gain K = prod_(i>=0) sqrt(1 + 2**(-2i)) = 1.6467602581 (1/K = 0.6072529350, machine-checked) and after N iterations the angle error is about 2**-(N-1) (measured sine errors 7.6e-3, 3.0e-5, 1.2e-7, 4.6e-10 for N = 8, 16, 24, 32); only shifts and adds are needed

ALU and Combinational Datapath:
ALU Structure: a bit-slice ALU computes add, subtract, and, or, xor, set-less-than and pass operations; the adder dominates delay and operation select adds a multiplexer; flags N, Z, C and V come from the adder (see Adders part)
74181 ALU: the classic 4-bit ALU with mode input M and select inputs S3..S0 computes 16 logic functions (M = 1) and 16 arithmetic functions (M = 0, carry-in selected) with carry-lookahead outputs group generate and group propagate
Zero and Sign Detect: zero detect of n bits is an n-input NOR tree of n - 1 two-input gates and depth ceil(log2 n); the sign is the top bit; parity flag is an xor tree
Shifter and Rotator: barrel shifters (see Barrel Shifter) with n*ceil(log2 n) multiplexers, funnel shifters for double-word shifts, and logical, arithmetic and rotate modes selected by the fill bit
ROM and PLA as Universal Circuits: any m-output function of n inputs is a ROM with 2**n words of m bits (decoder plus OR array, area 2**n * m) or a PLA with an AND plane of p product lines and an OR plane (area about (2n + m) * p); both are exponential in n for random functions
Lookup Table Mapping: a k-input LUT realises any function of k variables (2**(2**k) functions) with 2**k configuration bits; an n-input function with n > k needs at most 2**(n-k+1) - 1 k-LUTs by Shannon expansion (2**(n-k) LUTs for the leaves plus a multiplexer tree), the loose upper bound used before decomposition
Datapath Bit-Slicing and Regularity: wide datapaths replicate one cell per bit; regular structures (array multipliers, Brent-Kung trees) trade logic depth for wiring regularity and are preferred when routing dominates delay
Pipeline Registers in Datapaths: inserting registers after reduction stages cuts the clock period to about one stage delay plus register overhead at the cost of latency; multiplier pipelines usually register after the Booth encoder, after the tree and after the final adder

==================== SEQUENTIAL LOGIC: LATCHES, FLIP-FLOPS, COUNTERS, STATE MACHINES AND TIMING ====================

Latches and Flip-Flops:
| expression | result |
|---|---|
| **Characteristic equations (machine-checked over all inputs)** | |
| SR latch/flip-flop | Q+ = S + R'*Q with the constraint S*R = 0 (S = R = 1 forbidden); NOR latch holds on 00, sets on 10, resets on 01 |
| NAND SR latch (active-low inputs) | Q+ = S' + R*Q in terms of the asserted-low inputs; both inputs low is forbidden and both high holds |
| D latch (level-sensitive) | Q+ = D while the enable is high and Q holds while low (transparent latch); two opposite-phase latches form a master-slave edge-triggered D flip-flop |
| D flip-flop | Q+ = D at the active clock edge |
| T flip-flop | Q+ = T xor Q (toggles when T = 1) |
| JK flip-flop | Q+ = J*Q' + K'*Q (J = K = 1 toggles, J = K = 0 holds, no forbidden input) |
| **Excitation (what the input must be for a desired transition Q -> Q+)** | |
| D | D = Q+ |
| T | T = Q xor Q+ |
| JK | (0,0): J = 0, K = x; (0,1): J = 1, K = x; (1,0): J = x, K = 1; (1,1): J = x, K = 0 |
| SR | (0,0): S = 0, R = x; (0,1): S = 1, R = 0; (1,0): S = 0, R = 1; (1,1): S = x, R = 0 |
| **Conversions (machine-checked)** | |
| JK from D | J = D, K = D' gives Q+ = D; JK from T: J = K = T gives Q+ = Q xor T |
| SR from JK | S = J*Q', R = K*Q (never both 1) gives Q+ = J*Q' + K'*Q |
| D from JK | D = J*Q' + K'*Q is the JK next-state function fed to a D flip-flop |

Flip-Flop Timing and Metastability:
Setup and Hold Times: data must be stable t_su before and t_h after the active clock edge; a violation can drive the flip-flop metastable (output between logic levels for an unbounded but exponentially distributed time)
Clock-to-Output Delay: t_cq (minimum and maximum) is the delay from clock edge to a stable Q; the register-to-register path timing uses t_cq,max for setup and t_cq,min for hold
Maximum Clock Frequency: T >= t_cq,max + t_logic,max + t_su + t_skew (setup constraint on every register-to-register path), so f_max = 1/T_min; reducing logic depth by pipelining shortens T at the cost of latency
Hold Constraint: t_cq,min + t_logic,min >= t_h + t_skew; hold violations are independent of frequency and are fixed by delay insertion
Clock Skew and Jitter: positive skew (capture clock later than launch) helps setup and hurts hold on that path; jitter and uncertainty are subtracted from the available period
Metastability MTBF: MTBF = exp(t_r/tau) / (T_w * f_clk * f_data) with resolution time t_r, device time constant tau, vulnerability window T_w and event rates; each added synchroniser stage multiplies MTBF by exp(T/tau)
Two-Flop Synchroniser: a single-bit asynchronous input is sampled by two cascaded flip-flops in the destination domain; multi-bit buses require Gray coding, handshakes or asynchronous FIFOs because skew breaks binary encoding
Asynchronous FIFO Pointers: read and write pointers are kept in Gray code (one bit changes per increment, machine-checked adjacency for n <= 11) so a pointer sampled mid-transition is off by at most one; FIFO depth is a power of two for the wraparound to preserve the property
Reset Strategies: synchronous reset adds a gate to the D path, asynchronous reset needs recovery and removal times; reset deassertion is synchronised to the clock to avoid metastability across the register file
Clock Gating and Latch Time Borrowing: an enable latch plus AND gate suppresses clock pulses without glitches; two-phase latch designs let a slow stage borrow time from its neighbour as long as the loop total fits the cycle
Retiming: moving registers across combinational nodes preserves input-output behaviour when the number of registers on every cycle is unchanged; minimum period retiming is solved in polynomial time (Leiserson-Saxe 1983, O(V*E*log V) with the W and D matrices)
Static Timing Analysis: arrival times propagate through the gate DAG in linear time (longest and shortest paths); slack = required - arrival; false paths and multi-cycle paths are declared by constraints

Counters, Shift Registers and LFSRs:
Ripple Counter: n toggle flip-flops each clocked by the previous output give a modulus 2**n counter in n flip-flops with total delay n*t_cq before the top bit settles; output decode glitches during ripple
Synchronous Binary Counter: all flip-flops share one clock and bit i toggles when all lower bits are 1; the incrementer needs n - 1 XOR, n - 2 AND and one NOT in a chain (machine-checked gate counts 1 NOT + 3 XOR + 2 AND for n = 4 and 1 + 15 + 14 for n = 16), depth n - 1 for the AND chain or O(log n) with a prefix tree
Counter Modulus: a counter with N states needs ceil(log2 N) flip-flops; modulo-N counting by synchronous reset or load on the terminal count N - 1; decade (BCD) counters reset on 9
Switching Activity of Counters: over one full period an n-bit binary counter has 2**(n+1) - 2 bit toggles in 2**n steps, i.e. 2 - 2**(1-n) toggles per clock on average (1.875 for n = 4), a reflected Gray counter exactly 1 per clock, a Johnson counter 1 and a ring counter 2
Ring Counter: an n-bit one-hot circulating shift register has exactly n states (machine-checked period 2..8 for n = 2..8) and needs no decoding but only n of the 2**n states are used
Johnson Counter: the twisted ring counter (inverted feedback) cycles through 2n states (machine-checked 4, 6, ..., 16 for n = 2..8); each state decodes with one two-input AND, and only one bit changes per clock
Gray Counter: the reflected-binary count g = b xor (b >> 1) changes one bit per step including the wrap (machine-checked for n <= 11); it needs a binary counter plus xor layer or a dedicated toggle-bit logic
Shift Register Types: serial-in serial-out, serial-in parallel-out, parallel-in serial-out and universal (load, shift left, shift right, hold) built from D flip-flops and 4-way multiplexers; an n-stage register delays the input by n cycles
LFSR Definition: a linear feedback shift register of degree n shifts a word and feeds back the XOR of tapped bits; with connection polynomial p(x) of degree n over GF(2) the sequence period divides 2**n - 1 and the nonzero-state period equals the order of x modulo p
Maximal-Length LFSR: the period is exactly 2**n - 1 iff p is primitive; the number of primitive polynomials of degree n is phi(2**n - 1)/n (machine-checked 1, 2, 2, 6, 6, 18, 16, 48, 60, 176, 144, 630, 756 for n = 2..14 by exhaustive primitivity tests)
Primitive Trinomials: x**n + x**k + 1 with a single XOR exists for n = 2, 3, 4, 5, 6, 7, 9, 10, 11, 15, 17, 18, 20, 21, 22, 23, 25, 28, 29, 31, 33, 35, 36, 39 (machine-checked n <= 40; none for n = 8, 12, 13, 14, 16, 19, 24, 26, 27, 30, 32, 34, 37, 38, 40)
PRBS Polynomials: the standard test sequences use primitive trinomials PRBS7 x**7 + x**6 + 1, PRBS9 x**9 + x**5 + 1, PRBS11 x**11 + x**9 + 1, PRBS15 x**15 + x**14 + 1, PRBS23 x**23 + x**18 + 1 and PRBS31 x**31 + x**28 + 1 (all verified primitive); period 2**n - 1
LFSR Tap Examples: Fibonacci LFSRs with taps (3,2), (4,3), (5,3), (7,6), (8,6,5,4) and (16,15,13,4) have periods 7, 15, 31, 127, 255, 65535 (machine-checked by simulation)
Galois versus Fibonacci Form: the Galois (internal-XOR) form has at most one XOR gate in any path, giving a shorter critical path, and generates the same sequence up to a state reindexing for the same polynomial
All-Zero Lockup and de Bruijn Extension: an XOR-feedback LFSR locks at the all-zero state; adding a NOR of the other n - 1 bits into the feedback XOR extends the cycle to the full 2**n states (de Bruijn sequence of order n, there are 2**(2**(n-1) - n) such sequences)
Nonlinear Feedback Shift Registers: feedback functions with nonlinear terms (Grain, Trivium, Bivium) give sequences with high linear complexity; period analysis in the pseudorandomness part of M11
Cyclic Redundancy Check as LFSR: CRC is polynomial division over GF(2) carried out by an LFSR (see Error Detection part)

State Machines:
Moore and Mealy Machines: a Moore machine's output depends on the state only, a Mealy machine's on state and input; the Mealy machine often needs fewer states but its outputs can glitch with input changes and must be registered for clean timing
State Table and Diagram: the next-state function delta and output function lambda in tabular form; minimal logic is obtained from K-maps or minimisation of the encoded tables
Mealy-Moore Conversion: every Mealy machine with s states and r distinct outputs has an equivalent Moore machine with at most s*r states, and every Moore machine is a Mealy machine with the same states
State Minimisation: completely specified machines are minimised in O(s log s) by partition refinement (Hopcroft 1971, equivalence classes by Myhill-Nerode, see M07), incompletely specified machines require the NP-hard compatible-set covering problem (Pfleeger 1973) and a closed cover
State Assignment Counts: there are (2**k)! / (2**k - s)! injective assignments of s states to k-bit codes; for s = 2**k bijections form orbits of size k! * 2**k under variable permutation and complementing, giving 3 distinct assignments for 4 states in 2 bits and 840 for 8 states in 3 bits (machine-computed)
State Encodings: binary minimises flip-flops, Gray encodings reduce switching, one-hot uses s flip-flops with one hot bit and shallow next-state logic (fast, FPGA-friendly), Johnson and output-coded encodings are special cases; the assignment problem is NP-hard (heuristics NOVA, JEDI, MUSTANG in Fallback part)
Sequence Detectors: a Mealy detector for an overlapping binary pattern of length L needs L states, a Moore detector L + 1 (KMP failure-link automaton; strings ending in the pattern have a minimal DFA of L + 1 states)
Synchronous Design Rule: all state changes occur at clock edges and combinational feedback is forbidden; asynchronous (fundamental-mode) machines require race-free state assignment and are analysed with flow tables
Flow Tables and Races: in an asynchronous machine two state variables changing simultaneously cause a race (critical if the final state depends on the order, noncritical otherwise); race-free assignments add unused states or use one-hot / Gray-adjacent transitions (Huffman, Tracey)
Essential Hazards: a hazard in asynchronous sequential logic where an input change races its own delayed copies through the next-state logic; it cannot be removed by logic redundancy, only by delay constraints

==================== NUMBER REPRESENTATIONS: INTEGERS, FIXED POINT, GRAY, BCD AND FLOATING POINT ====================

Integer Representations:
| expression | result |
|---|---|
| **n-bit signed and unsigned encodings** | |
| unsigned | values 0..2**n - 1, arithmetic modulo 2**n |
| sign-magnitude | values -(2**(n-1) - 1)..2**(n-1) - 1 with two zeros (+0 and -0); addition needs sign comparison |
| one's complement | values -(2**(n-1) - 1)..2**(n-1) - 1 with two zeros; negate by bit inversion, addition with end-around carry |
| two's complement | values -2**(n-1)..2**(n-1) - 1 with one zero and an asymmetric range; negate = invert + 1; arithmetic modulo 2**n is the same circuit as unsigned |
| offset binary (excess-2**(n-1)) | value v stored as v + 2**(n-1), used in ADC codes and (with the related bias 2**(w-1) - 1) for IEEE exponents; order preserving as unsigned |
| negabinary (base -2) | n bits represent -2*(2**n - 1)/3 .. (2**n - 1)/3 for even n and -(2**n - 2)/3 .. (2**(n+1) - 1)/3 for odd n (machine-checked n <= 8; n = 4 gives -10..5), every integer has a unique representation, no sign bit |
| **Two's-complement facts (machine-checked n = 6)** | |
| negate | -x = ~x + 1 = ~(x - 1); negating the minimum -2**(n-1) returns itself (overflow) |
| sign extension | replicating the sign bit preserves the value; truncation preserves it iff the discarded bits equal the new sign bit |
| overflow of addition | occurs iff both operands have the same sign and the result the opposite, equivalently carry into the sign bit differs from carry out |
| arithmetic right shift | x >> k equals floor(x / 2**k) (machine-checked, -7 >> 1 = -4) while C-style division truncates toward zero (-7 / 2 = -3) |
| multiplication | the low n bits of the product are the same for signed and unsigned operands; the upper half differs, which is why signed and unsigned multiply-high instructions exist |
| comparison | signed a < b iff N xor V after a - b, unsigned a < b iff no carry out of a + ~b + 1 |

Fixed-Point and Quantisation:
Fixed-Point Qm.n Format: m integer and n fractional bits (plus sign) represent multiples of 2**-n in [-2**m, 2**m - 2**-n]; addition is exact when no overflow, a product of Qm1.n1 and Qm2.n2 is exact in Q(m1+m2).(n1+n2) and is rounded or truncated to the working format
Quantisation Error Model: rounding to a grid of spacing Delta gives error uniform in [-Delta/2, Delta/2] with variance Delta**2/12 (measured 0.0765, 0.0825, 0.0865 against 1/12 = 0.0833 for 8, 12, 16-bit sine quantisation at integer grid); truncation has bias -Delta/2
SQNR of Uniform Quantisation: a full-scale sine quantised to B bits has SQNR 6.02*B + 1.76 dB (machine-measured 50.2, 74.0, 97.9 dB for B = 8, 12, 16 against 49.9, 74.0, 98.1)
Rounding Modes for Fixed Point: truncation (floor), round half up, round half away from zero, round half to even (unbiased), stochastic rounding (unbiased in expectation); round-half-to-even avoids drift in long accumulations
Saturation versus Wraparound: wrapping two's-complement overflow turns a large positive into a large negative; saturating arithmetic clamps at the extremes and is required in many DSP and image kernels
Block Floating Point: a block of fixed-point values shares one exponent chosen from the maximum magnitude (used in FFT and neural accelerators); small values in a block lose relative precision because only the mantissa width B bits is available per element
Logarithmic Number System: a value is stored as sign and fixed-point log2 magnitude so multiplication is addition; addition needs a table-based function log2(1 + 2**d) (Gaussian logarithm) and costs more than float addition
Residue Number System: integers modulo a set of pairwise coprime moduli m_1..m_k represent values in [0, M) with M the product; addition and multiplication are carry-free per channel and reconstruction uses the Chinese remainder theorem (number-theory catalog); sign detection, comparison and division are hard

BCD and Decimal Codes:
| expression | result |
|---|---|
| **Four-bit decimal codes** | |
| 8421 BCD | digit d stored as its binary value 0000..1001, six of sixteen patterns unused; adder needs +6 correction |
| excess-3 | digit d stored as d + 3 (0011..1100), self-complementing: 9's complement is bitwise inversion (machine-checked) |
| 2421 (Aiken) | weights 2,4,2,1 with digits 0-4 as 0000..0100 and 5-9 as 1011..1111, self-complementing (machine-checked) |
| 5421 | weights 5,4,2,1, an alternative weighted code that is not self-complementing |
| 2-out-of-5 | ten codewords with exactly two ones among five bits (C(5,2) = 10), detects any single-bit error |
| biquinary | two-bit-pair-plus-five-bit one-hot code, error checking by one-hot constraints (7 bits per digit) |
| Gray BCD (Glixon) | consecutive digits differ in one bit including 9 to 0 for rotary decimal encoders |
| **Packing and conversion** | |
| packed BCD | two digits per byte; 4 bits per digit encode 10 values, overhead 4/log2(10) = 1.204 against pure binary (20 percent) |
| densely packed decimal (DPD) | three digits in 10 bits using 1000 of the 1024 patterns, overhead 10/(3*log2 10) = 1.0034 (0.34 percent); used by IEEE 754 decimal formats |
| double dabble (shift-and-add-3) | binary to BCD by repeatedly adding 3 to every BCD digit >= 5 before each left shift of the binary word (machine-checked 16-bit); reverse is shift-and-subtract-3 |
| BCD correction adder | add digit pairs in binary, add 6 when the sum exceeds 9 or the carry is set, carry K = C4 + S3*(S2 + S1) (machine-checked for all digit pairs) |
| 9's and 10's complement | decimal subtraction by adding the 10's complement (9's complement + 1) with end-around carry in 9's complement form; excess-3 gives the 9's complement by inversion |

Gray Code:
Reflected Binary Gray Code: g = b xor (b >> 1) and the inverse b = prefix xor of g (b_i = g_i xor b_(i+1)); consecutive values differ in one bit, cyclically (machine-checked for n <= 11)
Recursive Construction: R_1 = 0, 1 and R_(n+1) = 0R_n followed by 1 R_n reversed; the 2**n codewords form a Hamiltonian cycle on the n-cube
Transition Sequence: step k (1 <= k < 2**n) flips bit v_2(k) (the ruler function), so bit j changes 2**(n-1-j) times in the open sequence; the cyclic wrap flips the top bit once more (machine-checked n <= 11)
Gray Code Counting: the number of Hamiltonian cycles of the n-cube is 1, 6, 1344, 906545760 for n = 2..5 (undirected; n <= 4 machine-checked as 2, 12, 2688 directed cycles from vertex 0)
Gray Code Increment: the next Gray word flips bit 0 if the parity of the word is even, otherwise flips the bit left of the least significant set bit; so a Gray counter needs only parity and priority logic
Balanced and Single-Track Gray Codes: balanced codes equalise the transition counts of the bits (for every n there is a cyclic Gray code whose counts differ by at most 2, Bhat-Savage 1996); single-track codes use one track pattern shifted along the circle (rotary encoders)
Non-Binary Gray Codes: reflected n-ary Gray codes change one digit by +1 or -1 per step (modular variants wrap); used in multiple-valued logic and flash-memory level coding
Gray Code in Karnaugh Maps and Hazard Avoidance: row and column labels follow the Gray code so adjacency equals Hamming distance one; counters crossing clock domains use Gray encoding to make sampling errors off by one

IEEE 754 Binary Formats:
Binary Floating-Point Value: a finite number is (-1)**s * 2**e * (b_0 . f) with precision p digits; normal numbers have biased exponent 1..2**w - 2 and hidden bit 1 so value (-1)**s * 2**(E - bias) * (1 + F/2**(p-1)); subnormals have E = 0 and value (-1)**s * 2**(1 - bias) * (F/2**(p-1))
Special Encodings: E = 0 and F = 0 are signed zeros; E all ones and F = 0 are signed infinities; E all ones and F != 0 are NaNs with the top fraction bit distinguishing quiet NaN (set) from signaling NaN (clear) and the rest a payload
Parameters from Field Widths: bias = 2**(w-1) - 1, emax = bias, emin = 1 - bias, max finite (2 - 2**(1-p)) * 2**emax, min normal 2**emin, min subnormal 2**(emin - p + 1), epsilon 2**(1-p), unit roundoff u = 2**-p for round to nearest
Decoding Verified: struct-level decode matches float32 and float64 hardware values (1.0 = 0x3F800000 and 0x3FF0000000000000, 0.1 = 0x3DCCCCCD and 0x3FB999999999999A, max float32 3.4028235e38 = 0x7F7FFFFF, min subnormal float32 1.4e-45 = 0x00000001, float64 5e-324 = 0x1, half 65504 = 0x7BFF and 2**-24 = 0x0001)
Encoding Counts: binary32 has 2**32 patterns of which 16777214 are NaNs, 2 infinities and 4278190079 distinct finite values (4261412864 normal encodings and 16777214 nonzero subnormal encodings); binary64 has 9007199254740990 NaN patterns and 18437736874454810623 distinct finite values; binary16 has 2046 NaN patterns and 63487 distinct finite values (machine-computed)
Spacing and Ulp: in [2**e, 2**(e+1)) the spacing is 2**(e-p+1) and there are 2**(p-1) floats; ulp(1.0) = 2.22e-16 for double and 2**-23 for single; doubling the value doubles the spacing (machine-checked)
Rounding Modes: roundTiesToEven (default), roundTiesToAway, roundTowardPositive, roundTowardNegative and roundTowardZero; ties-to-even gives 2**53 + 1 -> 2**53 and 2**53 + 3 -> 2**53 + 4 in double (machine-checked)
Correct Rounding Requirement: addition, subtraction, multiplication, division, square root, fused multiply-add and conversions must return the exactly rounded result of the infinitely precise value (IEEE 754-2008, FMA added); elementary functions such as exp, log, sin are recommended but not required to be correctly rounded
Rounding Error Bound: for round to nearest \|fl(x) - x\| <= u*\|x\| for normal x with u = 2**-p, so the standard model fl(a op b) = (a op b)(1 + delta), \|delta\| <= u (machine-measured max relative product error 1.107e-16 below u = 1.110e-16)
Sterbenz Lemma: if y/2 <= x <= 2y in a binary format with subnormals then x - y is computed exactly (no violation in 100000 random double cases); the basis of cancellation-free error-free transformations
0.1 in Binary: 0.1 is stored as 3602879701896397 / 2**55 in double and 13421773 / 2**27 in single, so 0.1 + 0.2 = 0x3FD3333333333334 differs from 0.3 = 0x3FD3333333333333 (the sum is 0.30000000000000004)
Round-Trip Decimal Digits: a binary format of precision p needs ceil(1 + p*log10(2)) decimal digits to identify every value (5 half, 9 single, 17 double, 21 x87, 36 quad) and preserves floor((p-1)*log10(2)) digits from decimal to binary and back (3, 6, 15, 18, 33)
Shortest Round-Trip Printing: the shortest decimal that parses back to the same binary value is produced by Steele-White/Dragon4, Grisu with fallback, Ryu (Adams 2018, exact fixed tables, no big numbers) or Schubfach; all are exact up to the choice of tie handling
Exceptions: invalid operation (0/0, inf - inf, sqrt of negative, signaling NaN) returns a quiet NaN; division by zero returns signed infinity; overflow returns infinity or the largest finite per rounding mode; underflow when a tiny inexact result arises; inexact whenever the rounded result differs; flags are sticky
Underflow Detection: tininess may be detected before rounding or after rounding; gradual underflow (subnormals) guarantees x - y = 0 iff x = y
Comparison and Total Order: comparisons with NaN are unordered (all of <, =, > false, != true); the totalOrder predicate orders -NaN < -inf < ... < -0 < +0 < ... < +inf < +NaN and is implemented by flipping all bits of negative encodings and the sign bit of positive ones (machine-checked on 5000 doubles)
Signed Zero and Branch Cuts: +0 and -0 compare equal but 1/+0 = +inf and 1/-0 = -inf; atan2, sqrt and complex branch cuts depend on the sign of zero (Kahan)
Fused Multiply-Add Properties: fma(a,b,c) = round(a*b + c) with one rounding; it gives exact product error a*b - round(a*b) = fma(a, b, -round(a*b)) (used in error-free transformations and correctly rounded division/sqrt iterations)
Nearly Exact Operations: scaling by a power of two (scaleB) is exact barring overflow and underflow; nextUp and nextDown step one ulp; remainder is exact; logB extracts the exponent; classification predicates isNormal, isSubnormal, isFinite, isNaN, isInfinite
Conversion Facts: integers up to 2**p convert exactly to a p-bit significand format (2**24 to float, 2**53 to double); float to integer conversion truncates or rounds per mode and overflows to implementation-defined results in many languages

IEEE 754 Format Table:
| expression | result |
|---|---|
| **Binary interchange and common formats (machine-computed from the field widths)** | |
| binary16 (half) | sign 1, exponent 5, stored significand 10, precision p = 11, bias 15, emin -14, emax 15, max finite 6.5504e+4, min normal 6.1035e-5, min subnormal 5.9605e-8, epsilon 2**(1-p) = 9.7656e-4, decimal digits preserved 3, round-trip 5 |
| bfloat16 | sign 1, exponent 8, stored significand 7, precision p = 8, bias 127, emin -126, emax 127, max finite 3.3895e+38, min normal 1.1755e-38, min subnormal 9.1835e-41, epsilon 2**(1-p) = 7.8125e-3, decimal digits preserved 2, round-trip 4 |
| binary32 (single) | sign 1, exponent 8, stored significand 23, precision p = 24, bias 127, emin -126, emax 127, max finite 3.4028e+38, min normal 1.1755e-38, min subnormal 1.4013e-45, epsilon 2**(1-p) = 1.1921e-7, decimal digits preserved 6, round-trip 9 |
| TF32 (19-bit compute format) | sign 1, exponent 8, stored significand 10, precision p = 11, bias 127, emin -126, emax 127, max finite 3.4012e+38, min normal 1.1755e-38, min subnormal 1.1479e-41, epsilon 2**(1-p) = 9.7656e-4, decimal digits preserved 3, round-trip 5 |
| binary64 (double) | sign 1, exponent 11, stored significand 52, precision p = 53, bias 1023, emin -1022, emax 1023, max finite 1.7977e+308, min normal 2.2251e-308, min subnormal 4.9407e-324, epsilon 2**(1-p) = 2.2204e-16, decimal digits preserved 15, round-trip 17 |
| x87 extended (80-bit, explicit integer bit) | sign 1, exponent 15, stored significand 64, precision p = 64, bias 16383, emin -16382, emax 16383, max finite 1.1897e+4932, min normal 3.3621e-4932, min subnormal 3.6452e-4951, epsilon 2**(1-p) = 1.0842e-19, decimal digits preserved 18, round-trip 21 (the leading integer bit is stored explicitly; total width 80) |
| binary128 (quad) | sign 1, exponent 15, stored significand 112, precision p = 113, bias 16383, emin -16382, emax 16383, max finite 1.1897e+4932, min normal 3.3621e-4932, min subnormal 6.4752e-4966, epsilon 2**(1-p) = 1.9259e-34, decimal digits preserved 33, round-trip 36 |
| binary256 (octuple) | sign 1, exponent 19, stored significand 236, precision p = 237, bias 262143, emin -262142, emax 262143, max finite 1.6113e+78913, min normal 2.4824e-78913, min subnormal 2.2480e-78984, epsilon 2**(1-p) = 9.0557e-72, decimal digits preserved 71, round-trip 73 |
| **Minifloat and decimal formats** | |
| FP8 E4M3 (OCP/NVIDIA) | sign 1, exponent 4, mantissa 3, bias 7, no infinities and a single NaN pattern per sign (S.1111.111), max finite 448, min subnormal 2**-9 = 0.001953125 (machine-decoded over all 256 codes, 2 NaN encodings) |
| FP8 E5M2 | sign 1, exponent 5, mantissa 2, bias 15, IEEE-style infinities and NaNs, max finite 57344, min subnormal 2**-16 = 1.52587890625e-5 (machine-decoded, 6 NaN and 2 infinity encodings) |
| FP4 E2M1 | magnitudes 0, 0.5, 1, 1.5, 2, 3, 4, 6 (machine-decoded), sign bit doubles the set, no infinities or NaNs |
| microscaling (MX) formats | a block of 32 elements of FP8, FP6 or FP4 shares one 8-bit power-of-two scale (E8M0) in the OCP microscaling specification |
| decimal32 | decimal digits p = 7, emax 96, emin -95, bias 101, max 9.999999e96 (BID or DPD encoding) |
| decimal64 | p = 16, emax 384, emin -383, bias 398, max 9.999999999999999e384 |
| decimal128 | p = 34, emax 6144, emin -6143, bias 6176, max 9.99...9e6144 (34 nines) |
| decimal cohorts | decimal formats are not normalised: 1.0 and 1.00 are distinct encodings of the same value (a cohort); quantize and sameQuantum operations manage exponents |
| posit (Gustafson 2017) | tapered precision with regime, exponent and fraction fields, one zero, one NaR (not a real), no infinities or subnormals; definition-level only, not part of IEEE 754 |
| double-double | an unevaluated sum of two doubles gives about 106 bits (p about 106 significand bits, 31-32 decimal digits) with the exponent range of double, built from TwoSum and TwoProduct (see Fallback part) |

==================== ERROR DETECTION AND CORRECTION CIRCUITS ====================

Parity, Hamming and SECDED Circuits:
Parity Bit: even (odd) parity appends the xor (xnor) of the data bits so the total number of ones is even (odd); it detects every odd number of bit errors and no even number; the generator is an xor tree of n - 1 XOR2 gates with depth ceil(log2 n)
Two-Dimensional Parity: parity over rows and columns of a bit matrix detects all 1, 2 and 3 bit errors and corrects any single error (the row and column parities that fail locate the bit)
Hamming Single-Error-Correcting Bound: k data bits need r check bits with 2**r >= k + r + 1 (machine-computed r = 2, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9 for k = 1, 4, 8, 11, 16, 26, 32, 57, 64, 120, 128, 247, 256); equality gives the perfect Hamming codes (2**r - 1, 2**r - 1 - r)
SECDED Check Bits: single-error-correcting double-error-detecting (extended Hamming) codes need r + 1 checks, giving (72,64) with 8, (39,32) with 7, (22,16) with 6 and (13,8) with 5 check bits (from the r column above)
Hamming (7,4) Code: parity bits at positions 1, 2, 4 cover the positions whose binary index contains that bit; the three-bit syndrome equals the position of a single error (machine-checked: all 16 codewords, all 7 single errors corrected); minimum distance 3, weight distribution 1, 0, 0, 7, 7, 0, 0, 1 (machine-computed)
Extended Hamming (8,4) Code: adding an overall parity bit gives minimum distance 4 and weight distribution 1 at 0, 14 at 4, 1 at 8 (machine-computed); a nonzero syndrome with overall parity 0 signals an uncorrectable double error
Hamming Encoder and Decoder Cost: each check bit is an xor of a subset of the bits, in (7,4) three XOR3 (two XOR2 each) on the encoder side and three XOR4 syndromes plus a 3-to-8 decoder and seven correcting XORs on the decoder side; the correction path adds a decoder delay and is the critical path of memory ECC
Hsiao SECDED Codes: parity-check columns of odd weight (all columns distinct) make every double error give an even-weight syndrome and a single error an odd-weight one, reducing gates and delay against extended Hamming; the (72,64) Hsiao matrix uses 56 columns of weight 3 (C(8,3) = 56) and 8 of weight 5
Chipkill and Symbol Codes: server memory uses Reed-Solomon or other symbol-correcting codes over bytes or nibbles to survive the failure of a whole DRAM device; scrubbing reads and rewrites to stop error accumulation (codes proper in M11)
Berger Code: appending the binary count of zero bits of a k-bit word (ceil(log2(k+1)) check bits: 3, 4, 5, 6, 7 for k = 4, 8, 16, 32, 64) detects all unidirectional errors (Berger 1961), optimal among separable codes for this error type
m-out-of-n Codes: all words with exactly m ones among n bits detect all unidirectional errors (any 0-to-1 only or 1-to-0 only error changes the weight); the code has C(n,m) words and 2-out-of-5 is the decimal case
Two-Rail Code and Checkers: each bit travels with its complement; a two-rail checker tree built from (x,y) -> (x1*y1 + x2*y2, x1*y2 + x2*y1) cells is self-checking, producing a valid pair only if all input pairs were valid (Carter-Schneider)
Residue and AN Arithmetic Codes: an operand carries its residue modulo a check base m (often 2**a - 1 for cheap mod logic), arithmetic results are checked against the residues of the operands; errors multiple of m go undetected; AN codes multiply the data by a constant A (such as 3) so legal values are multiples of A
Triple Modular Redundancy: three copies feed a majority voter maj3; reliability R_TMR = 3*R**2 - 2*R**3 (0.972 for R = 0.9, 0.99970 for R = 0.99, equal to R at R = 0.5, machine-computed) so TMR helps only for R > 0.5; the voter and the clock are single points of failure unless replicated
N-Modular Redundancy: majority of N = 2f + 1 modules masks f failures with reliability sum_(k >= f+1) C(N,k) R**k (1-R)**(N-k) (0.99144 for N = 5 and R = 0.9); duplication with comparison only detects
Totally Self-Checking Circuits: a circuit is fault-secure if every single fault yields either the correct codeword or a noncodeword output and self-testing if every fault is revealed by some codeword input; the combination (TSC) allows concurrent error detection with codes
Single Stuck-At Fault Model: each of the 2 * (number of lines) stuck-at-0 and stuck-at-1 faults is considered; a test vector for line x stuck-at-v activates the fault (x = not v) and propagates the difference to an output, with condition (not v xor x)*dF/dx = 1 using the Boolean derivative; fault collapsing by equivalence and dominance reduces the list
Test Generation: ATPG is NP-complete (Ibarra-Sahni 1975); D-algorithm (Roth 1966), PODEM (Goel 1981), FAN and modern SAT-based test generation succeed in practice on industrial circuits; scan chains turn registers into controllable and observable points
Signature Analysis and BIST: a linear feedback register (MISR) compacts the output stream into a signature; for random error streams the aliasing probability is about 2**-n for an n-bit register (measured 0.0038 against 2**-8 = 0.0039 with an 8-bit CRC polynomial on 64-bit error patterns)

Cyclic Redundancy Checks:
CRC Definition: for message polynomial M(x) over GF(2) and generator G(x) of degree r, the check bits are the remainder of x**r * M(x) divided by G(x); the codeword is divisible by G; with initial value, bit reflection and final xor parameters the standard catalogue entries are defined by their check value on the ASCII string 123456789
CRC Detection Properties: a CRC with an r-bit generator having nonzero constant term detects all burst errors of length at most r (machine-checked for CRC-16 poly 0x1021 on all burst patterns of length 1..16 in 64-bit frames), detects a fraction 1 - 2**-(r-1) of bursts of length r + 1 and 1 - 2**-r of longer bursts (exactly 40 of 1310720 length-17 bursts undetected in the check, as predicted)
CRC and Parity Factor: if (x + 1) divides G(x) every odd-weight error is detected; if G has period (order of x) larger than the frame length all double errors are detected
CRC Linearity: CRC is affine over GF(2): crc(a xor b) = crc(a) xor crc(b) xor crc(0...0); CRCs of concatenations combine by multiplying by x**(8n) modulo G (as in zlib crc32_combine)
CRC Software Algorithms: bitwise shift register (one bit per iteration), byte-wise table of 256 entries, slicing-by-4 and slicing-by-8 with 4 or 8 tables, and carry-less multiplication folding (PCLMULQDQ) at several bytes per cycle; hardware uses parallel LFSR unrolling by the matrix power A**w for w bits per clock
CRC Catalogue Table:
| expression | result |
|---|---|
| **Machine-verified check values on 123456789 (width, polynomial, init, reflect in/out, xor out)** | |
| CRC-5/USB | width 5, poly 0x05, init 0x1F, reflected, xorout 0x1F, check 0x19 |
| CRC-8 (SMBus) | width 8, poly 0x07, init 0, not reflected, xorout 0, check 0xF4 |
| CRC-16/CCITT-FALSE | width 16, poly 0x1021, init 0xFFFF, not reflected, xorout 0, check 0x29B1 |
| CRC-16/XMODEM | width 16, poly 0x1021, init 0, not reflected, xorout 0, check 0x31C3 |
| CRC-16/ARC | width 16, poly 0x8005, init 0, reflected, xorout 0, check 0xBB3D |
| CRC-16/MODBUS | width 16, poly 0x8005, init 0xFFFF, reflected, xorout 0, check 0x4B37 |
| CRC-24/OPENPGP | width 24, poly 0x864CFB, init 0xB704CE, not reflected, xorout 0, check 0x21CF02 |
| CRC-32 (ISO-HDLC, Ethernet, zlib, PNG) | width 32, poly 0x04C11DB7, init 0xFFFFFFFF, reflected, xorout 0xFFFFFFFF, check 0xCBF43926 (equals zlib.crc32) |
| CRC-32C (Castagnoli, iSCSI, SSE4.2 crc32 instruction) | width 32, poly 0x1EDC6F41, init 0xFFFFFFFF, reflected, xorout 0xFFFFFFFF, check 0xE3069283 |
| CRC-32/MPEG-2 | width 32, poly 0x04C11DB7, init 0xFFFFFFFF, not reflected, xorout 0, check 0x0376E6E7 |
| CRC-32/BZIP2 | width 32, poly 0x04C11DB7, init 0xFFFFFFFF, not reflected, xorout 0xFFFFFFFF, check 0xFC891918 |
| CRC-64/ECMA-182 | width 64, poly 0x42F0E1EBA9EA3693, init 0, not reflected, xorout 0, check 0x6C40DF5F0B497347 |
| CRC-64/XZ | width 64, poly 0x42F0E1EBA9EA3693, init all ones, reflected, xorout all ones, check 0x995DC9BBDF1939FA |
| **Non-CRC checksums (machine-checked)** | |
| Fletcher-16 | two running sums modulo 255; check values 0xC8F0 for abcde, 0x2057 for abcdef and 0x0627 for abcdefgh |
| Adler-32 | sums A (init 1) and B modulo 65521 (largest prime below 2**16, machine-checked), value B*65536 + A; Wikipedia gives 0x11E60398 (equals zlib.adler32) |
| Internet checksum (RFC 1071) | ones' complement sum of 16-bit words, transmitted complemented so that recomputing over data plus checksum gives 0xFFFF (machine-checked); detects all single-bit errors but is blind to word reordering and to 0x0000 versus 0xFFFF |

==================== HAZARDS, RACES AND GLITCH ANALYSIS ====================

Combinational Hazards:
Static-1 Hazard: the output should stay 1 across a single input change but momentarily drops to 0; occurs in AND-OR circuits when two adjacent true minterms are covered by different product terms, as in f = AB + A'C with B = C = 1 and A changing
Static-0 Hazard: the output should stay 0 but briefly rises to 1; a two-level AND-OR realisation of a sum of products has no static-0 hazards under single input change, a two-level OR-AND realisation has no static-1 hazards
Dynamic Hazard: the output changes more than once (for example 1, 0, 1, 0) when it should change once; needs at least three paths of different delay from the changing input, so it appears in multilevel circuits
Function Hazard: a hazard caused by two or more inputs changing together; it exists in the function itself and cannot be removed by adding gates, only avoided by constraining the input changes (or by delays)
Single-Input-Change Theorem: a two-level SOP circuit is free of static-1 hazards under every single input change iff every pair of adjacent true minterms is covered by a common product term; the SOP of all prime implicants always has this property (Eichelberger 1965; machine-checked for all 3- and 4-variable functions)
Consensus Term Fix: adding the consensus term BC to f = AB + A'C removes the static-1 hazard when A changes with B = C = 1 (Huffman); machine-simulated with unit gate delays the output sequence is 1, 1, 0, 1, 1, 1 without BC and constant 1 with it
Cost of Hazard-Free Minimum Covers: among nonconstant functions no minimum-term cover is static-1-hazard-free for 0 of 14 functions of two variables, 52 of 254 of three variables and 41288 of 65534 of four variables (machine-computed, all minimum-term covers enumerated), so hazard-free two-level logic often needs extra terms
Multiple-Input-Change Hazards: for a transition between two input points the required cubes (the transition cube for static transitions) must each be covered by a single product term and privileged cubes must not be intersected partially (Nowick-Dill, Eichelberger); the problem may have no solution when a function hazard exists
Dynamic Hazards in Two-Level Logic: a two-level AND-OR circuit with no static hazards under single input change has no dynamic hazards for single input changes; multilevel networks need path-based analysis (Kung 1992 hazard-preserving transformations)
Ternary Simulation: evaluate the circuit in the three-valued algebra {0, 1, X} with X for the changing signal (Eichelberger 1965, Brzozowski-Seger); an X at the output after the two-pass procedure signals a potential static hazard, an exact test for combinational hazards of the gate-level netlist under unbounded delays
Hazard Detection on Karnaugh Maps: two adjacent true cells not sharing a loop reveal a static-1 hazard; adjacent zero cells in a POS design reveal static-0; extra redundant loops add the consensus terms
Glitch Power: a glitching node toggles more than the functional minimum; in array multipliers and long adder chains a large share of dynamic power is glitches, reduced by path balancing, retiming and registering intermediate values
Delay Models: a transport (pure) delay model lets every pulse through; an inertial delay model filters pulses shorter than the gate delay; hazards in unit-delay simulation are conservative for inertial and exact for transport models
Contamination versus Propagation Delay: t_pd is the maximum and t_cd the minimum delay from input change to output change; glitches and hold violations arise from t_cd < t_pd mismatches along reconvergent paths
Gate Delay Elmore Estimate: an RC line has 50 percent delay about 0.69 R*C for a lumped load and 0.38 R*C for a distributed line of total resistance R and capacitance C

Asynchronous Circuit Hazards and Races:
Muller C-Element: the output follows the inputs when they agree and holds otherwise, Q+ = a*b + Q*(a + b) (machine-checked); the basic state-holding gate of speed-independent and delay-insensitive asynchronous circuits
Critical Race: in a fundamental-mode machine a critical race arises when the final stable state depends on which of two simultaneously changing state variables flips first; noncritical races lead to the same final state either way
Race-Free State Assignment: for a flow table assign state codes so that every transition changes one variable (or races are noncritical); Huffman's method adds extra states and Tracey's method (1966) uses multiple codes per state with transition-adjacency conditions
Hazard-Free Latch Behaviour: an SR latch built from a cross-coupled pair needs both set and reset inputs not to overlap; a D latch implemented as AB + A'C-style multiplexer needs the consensus term to avoid a glitch when the enable switches while D = Q = 1
Mutual Exclusion and Arbiters: a mutual-exclusion element decides between nearly simultaneous requests and can go metastable for unbounded time with exponentially decaying probability (see MTBF); arbiters are the unavoidable source of metastability in asynchronous systems
Burst-Mode and Fundamental-Mode Machines: Nowick-Yun burst-mode machines allow multiple input changes in a burst followed by output bursts and are synthesised with hazard-free two-level logic (3D tool)
Self-Timed and Delay-Insensitive Codes: dual-rail and 1-of-n encodings with a return-to-zero protocol make data validity self-evident, removing hazards at the cost of two wires per bit and completion detection trees

==================== BINARY DECISION DIAGRAMS AND OTHER DECISION DIAGRAMS ====================

ROBDD Definition and Operations:
ROBDD Definition: a rooted DAG with two terminals 0 and 1 and decision nodes labelled by variables in a fixed order along every path, each with a low (variable = 0) and a high (variable = 1) child; reduced by merging isomorphic subgraphs and removing nodes whose two children coincide (Bryant 1986), after which the diagram is canonical for the function and order
Canonicity Consequences: equivalence of two functions is pointer equality after construction, tautology and satisfiability tests are O(1), number of satisfying assignments is computed in O(size) by one bottom-up pass weighting skipped levels by powers of two
Apply Operation: f op g for any binary connective is computed by simultaneous Shannon recursion with a memoisation table in O(\|f\| * \|g\|) time and result size at most \|f\| * \|g\|; ITE(f,g,h) is the universal operator with the same bound product
Restriction and Quantification: restrict(f, x = b) is O(\|f\|); exists x f and forall x f are Apply of the two restrictions (O(\|f\|**2) for one variable); composition f(g/x) is ITE(g, f\|x=1, f\|x=0)
Relational Product: the image of a state set S under transition relation T is exists x (S(x) and T(x,x')) fused into one pass by and-exists; the engine of symbolic model checking (McMillan, Burch-Clarke-Dill-Hwang 1990, states 10**20 and beyond)
Complemented Edges: marking an edge as negating the target makes negation O(1) and roughly halves the node count; canonicity is kept by allowing the mark only on low edges (single terminal), a convention many packages use (CUDD, Brace-Rudell-Bryant)
Shared Multi-Rooted BDDs: a vector of functions over one variable order is stored in a single shared DAG so common subfunctions are stored once; equality of any two outputs is a pointer comparison
Unique and Computed Tables: nodes are hash-consed in a unique table so reduction is automatic; Apply results are cached in a lossy computed table; garbage collection reclaims dead nodes and dynamic reordering is triggered when the table doubles
Maximum ROBDD Size: the largest ROBDD of an n-variable function has 2 + sum_(i=0..n-1) min(2**i, 2**(2**(n-i)) - 2**(2**(n-i-1))) nodes including terminals, which is about 2**n / n (machine-checked: maximum 3, 5, 9 decision nodes for n = 2, 3, 4)
Level Counts for Random Functions: all 65536 four-variable functions under one fixed order have between 0 and 9 decision nodes with counts 2, 8, 48, 236, 960, 3248, 8928, 17666, 23280, 11160 for 0..9 nodes (machine-computed); for n = 3 the counts are 2, 6, 24, 62, 88, 74 for 0..5 nodes
Decision Tree Size: the unreduced tree of n variables has 2**n - 1 decision nodes and 2**n leaves; reduction by merging collapses it to the BDD

Sizes of Standard Functions:
| expression | result |
|---|---|
| **Machine-computed ROBDD decision-node counts** | |
| parity of n variables (any order) | 2n - 1 nodes (3, 7, 11, 15, 19 for n = 2, 4, 6, 8, 10) |
| AND (or OR) of n variables | n nodes |
| x1 x2 + x3 x4 + ... + x(n-1) xn with the natural order | n nodes (4, 6, 8, 10, 12 for n = 4, 6, 8, 10, 12) |
| the same function with order x1 x3 x5 ... then x2 x4 ... | 2**(n/2 + 1) - 2 nodes (6, 14, 30, 62, 126 for n = 4..12), exponential |
| carry-out of an n-bit adder, bits interleaved a_i b_i in either significance order | 3n - 1 nodes (5, 8, 11, 14, 17 for n = 2..6) |
| the same carry-out with all a bits before all b bits | 2**(n+1) - 2 nodes (6, 14, 30, 62, 126 for n = 2..6) |
| majority of n variables (symmetric threshold) | floor((n+1)**2 / 4) nodes (4, 6, 9, 12, 16, 20 for n = 3..8) |
| symmetric functions in general | O(n**2) nodes in any order because the width of level i is at most i + 1 |
| multiplexer with k select bits and 2**k data bits, select bits first | 2**(k+1) - 1 nodes (3, 7, 15 for k = 1, 2, 3); with selects last 5, 29, 509 nodes |
| hidden weighted bit HWB(x) = x[wt(x)] for n = 3..7 | minimum over orders / maximum over orders: 3 / 5, 7 / 9, 14 / 15, 21 / 25, 31 / 41; 55 nodes for n = 8 in natural order |
| middle product bit of n x n multiplication | minimum / maximum over orders 6 / 7 for n = 2 and 12 / 22 for n = 3; 41 nodes for n = 4 in natural order |
| **Exponential lower bounds (literature)** | |
| multiplication | the middle bit of the product of two n-bit numbers has no OBDD smaller than 2**(floor(n/2))/61 - 4 nodes in any order (Woelfel 2005; Bryant 1991 gave 2**(n/8)) |
| hidden weighted bit | OBDD size 2**(Omega(n)) in any order (Bryant 1991), regarded as the simplest function with exponential BDDs |
| integer multiplication | a polynomial-size OBDD for multiplication would put integer factorisation in P/poly, which is not known to be false |
| Boolean functions in general | almost all functions need OBDDs of size Theta(2**n / n) |

Variable Ordering:
Order Sensitivity: the BDD size depends on the function and the variable order from linear to exponential (example above 2 n versus 2**(n/2 + 1)); good orders place related variables near each other (interleaving the bits of arithmetic operands)
Exact Ordering by Dynamic Programming: Friedman-Supowit (1990) computes an optimal order in O(n**2 * 3**n) time and O(2**n) space by building optimal ordered prefixes over variable subsets (machine-checked equal to brute force over all permutations on random functions of 5 and 6 variables)
Ordering Hardness: deciding whether a given order can be improved (is there an order giving at most k nodes) is NP-complete (Bollig-Wegener 1996) and approximating the optimum within any constant factor is NP-hard (Sieling 2002), so practical packages use heuristics
Sifting Reordering: Rudell's sifting (1993) moves each variable through every position by adjacent level swaps (each swap costs the nodes at the two levels) and leaves it at the best position; it is the default in CUDD; window permutation and group sifting restrict or bind moves
Static Ordering Heuristics: topological order from the circuit netlist, depth-first fan-in order, interleaving of operand bits, and FORCE (centre-of-gravity placement from hypergraph) give initial orders before dynamic reordering
Quantum Ordering Algorithm: a minimum OBDD with its order is found in O*(2.77286**n) quantum time and space with exponentially small error (Tani, arXiv 1909.12658; also adapts to ZDDs) against the classical O*(3**n) dynamic program of Friedman-Supowit

Other Decision Diagram Families:
ZDD Zero-Suppressed Decision Diagram: Minato 1993 modified the reduction rule so a node whose high edge goes to the 0-terminal is removed (instead of nodes with equal children), which is canonical and tuned to sparse families of sets; the number of 1-paths equals the number of sets
ZDD Size Examples: the family of all k-subsets of an n-set has k*(n - k + 1) ZDD nodes while the BDD of the indicator function has (k + 1)*(n - k + 1) - 1 (machine-checked n, k = 6,2; 8,2; 8,3; 10,3 giving ZDD 10, 14, 18, 24 and BDD 14, 20, 23, 31); a single set of size 1 over 20 variables takes 1 ZDD node and 20 BDD nodes
ZDD Operations: union, intersection, difference, product, quotient, change(v), subset0, subset1 and count are computed recursively with caching; ZDDs solve combinatorial problems (frequent itemsets, graph path and tiling enumeration, knight's tours, N-queens) and two-level minimisation implicitly
Free BDD and Read-Once Branching Programs: a free BDD (FBDD) tests each variable at most once on every path but with path-dependent orders; polynomial size FBDDs are strictly more powerful than OBDDs for functions such as the permutation matrix function, while equivalence checking becomes randomised
Multi-Terminal BDD and Algebraic Decision Diagrams: terminals take real or integer values so MTBDDs/ADDs represent pseudo-Boolean functions, vectors and matrices (sparse matrix algorithms, probabilistic model checking)
Binary Moment Diagrams: BMDs and *BMDs represent word-level arithmetic functions with the moment decomposition f = f_0 + x*(f_1 - f_0) (linear in each variable, integer edge weights); n-bit multipliers have linear-size *BMDs (Bryant-Chen 1995) so arithmetic circuits can be verified when ordinary BDDs blow up
Kronecker Functional Decision Diagrams: KFDDs choose among Shannon, positive Davio and negative Davio expansions per variable (3**n decomposition type lists); parity of n variables has n decision nodes in an all-positive-Davio diagram (every high edge goes to the constant 1) versus 2n - 1 in an ROBDD
SDD and d-DNNF: sentential decision diagrams (Darwiche 2011) generalise OBDDs with a vtree and are canonical; d-DNNF circuits give linear-time model counting and weighted model counting and are the targets of knowledge compilers (c2d, d4); BDD is a special case via decision nodes
Branching Programs: a branching program is a DAG with variable-labelled branching nodes; OBDD inside FBDD inside general branching programs; width-5 polynomial-length programs equal NC1 (Barrington) and polynomial-size branching programs capture L/poly
Quantum Decision Diagrams: QMDD and LIQUi\|> style structures represent unitary matrices or state vectors by hierarchical decomposition with complex edge weights; reuse of identical blocks provides compression analogous to BDD merging
BDD Software: CUDD (Somenzi), BuDDy, Sylvan (parallel multi-core), CMU BDD; Adiar implements Reduce and Apply as I/O-efficient external-memory algorithms (Solvsten et al., arXiv 2104.12101)
Applications of BDDs: logic synthesis and technology mapping, combinational and sequential equivalence checking, symbolic model checking, fault-tree analysis, product configuration, Bayesian network inference, Datalog evaluation and private information retrieval

==================== FALLBACK AND APPROXIMATION METHODS: BOOLEAN ALGEBRA AND LOGIC CIRCUITS ====================

Diagnosis and Method Selection:
| expression | result |
|---|---|
| **Choosing by size of the problem** | |
| up to 4 inputs | exact minimisation by Karnaugh map or Quine-McCluskey; optimal multilevel circuit by lookup in the 222-class NPN database (exact sizes tabulated by Knuth) |
| 5 inputs | exact synthesis by SAT or table lookup over the 616126 NPN classes is feasible; two-level exact minimisation is instantaneous |
| 6 to about 16 inputs, dense truth table | exact two-level minimisation if the number of primes stays below a few hundred thousand (implicit ZDD primes beyond); otherwise heuristic Espresso loop |
| more than 16 inputs or many outputs | heuristic two-level (Espresso, multi-output) or multilevel AIG rewriting scripts; truth tables are no longer an option beyond about 36 variables (2**36 bits = 8 GiB) |
| function given as a netlist | AIG with structural hashing and SAT sweeping for equivalence and optimisation; BDDs only when a good order is known or found by sifting |
| arithmetic structure (adders, multipliers, comparators) | word-level methods (algebraic rewriting, *BMD) and architecture selection from the Adders and Multipliers parts, not generic logic minimisation |
| exact cost unnecessary or error allowed | approximate logic synthesis and approximate arithmetic with stated error metrics, certified by exact error computation |
| **Choosing by the structure of the function** | |
| symmetric function | counter-based realisation (popcount then threshold) or BDD of O(n**2) nodes; two-level form is exponential for parity and thresholds |
| unate or monotone function | unate recursive paradigm (covers are tautologies iff they contain the universal cube); minimal DNF is unique (the set of minimal true points) |
| XOR-rich or linear-over-GF(2) function | ANF or Reed-Muller form, XAG with multiplicative-complexity minimisation, Davio decompositions; sum of products explodes |
| thin-fan-in control logic | BDD or AIG; BDDs excellent when a good order exists (interleaved related variables) |
| hidden weighted bit, multiplier-like | BDDs blow up (exponential for every order) so use SAT or algebraic methods |
| many equivalent internal nodes (optimised versus original netlist) | SAT sweeping (FRAIG): simulation signatures propose merges, SAT proves them |
Truth Table Feasibility Limit: an n-input truth table occupies 2**n bits (128 MiB at n = 30, 8 GiB at n = 36) and bit-parallel simulation processes 64 input patterns per machine word; beyond roughly 40 inputs exhaustive enumeration is impossible even on GPUs and only symbolic or sampled methods remain
Order of Cost Laws Used to Choose: Quine-McCluskey needs time and memory up to about 3**n / n, Espresso is polynomial in the cover sizes per iteration, BDD size is bounded by about 2**n / n in the worst case but linear for structured functions, SAT-based exact synthesis cost grows exponentially in the number of gates r (the unsatisfiable proof for size r - 1 dominates)
Cost of Exact versus Heuristic Minimisation Measured: the greedy prime-cover heuristic is suboptimal on 6.25 percent of the 65535 nonzero 4-variable functions (4096 functions: excess 1 term for 4094 of them and 2 terms for 2 of them) and on 22 percent (66 of 300) of random 5-variable functions at density 1/2 with maximum excess 2 terms; the gap grows with n, which is why exact covering is run on the reduced cyclic core

Heuristic Two-Level Minimisation:
Espresso Cost and Convergence: each EXPAND-IRREDUNDANT-REDUCE iteration is polynomial in the cover sizes (\|ON\| cubes, \|OFF\| cubes, n variables); typically two to five iterations run before the cost stops improving, and the final cover is prime and irredundant but only locally minimal
Espresso Failure Modes: local minima when REDUCE/EXPAND cannot trade a term (cost stalls above the optimum), huge OFF-sets for functions with small ON-set (expansion tests against the OFF-set are expensive; use the complement-free signature variant), and many-output functions where output phase and sharing decisions dominate
Espresso-Signature: an exact minimiser that restricts covering to the primes generated from signature cubes (for each minterm the intersection of all primes containing it), shrinking the prime table by orders of magnitude on many benchmarks (McGeer-Sanghavi-Brayton-Sangiovanni-Vincentelli 1993)
Espresso Exact Mode: primes by consensus, then branch-and-bound unate covering with essential, dominance and Gimpel reductions; lower bound from a maximal independent set of rows (a set of minterms pairwise not covered by one prime), upper bound from a greedy cover; the independent-set bound is at most the LP relaxation bound
Implicit Prime Generation: store sets of primes as a ZDD over 2n literal variables and compute all primes without enumerating them (Coudert-Madre, Minato); handles functions with astronomically many primes where enumeration fails, then solves covering with implicit reductions (Scherzo)
Set Cover Guarantee of Greedy Covering: choosing at every step the prime that covers most uncovered minterms yields a cover within a factor H(\|ON\|) = 1 + 1/2 + ... + 1/\|ON\| (about ln \|ON\| + 1) of the minimum (Chvatal 1979), and covers (1 - 1/e) of the achievable weight within the first k picks of the maximum-coverage version
SAT and MaxSAT Minimum DNF: encode k terms by 2n selection variables per term (positive literal, negative literal, absent), clauses force every ON minterm to be covered and forbid every OFF minterm; iterate k downward; handles functions whose prime table explodes at the cost of an encoding of size O(k * 2**n) clauses
Output Phase Assignment: for m outputs a PLA may implement either each output or its complement (2**m choices), chosen by heuristics (Espresso opoall) to minimise shared product terms
Don't-Care Exploitation Heuristics: assign don't cares to maximise cube sharing across outputs and to enlarge primes; exact don't-care assignment is a covering problem over the 2**d completions solved implicitly by minimising the ON plus DC cover with DC cubes not required
Approximate Two-Level Minimisation under Error Budget: choose terms by greatest minterms covered per literal until the uncovered ON fraction is at most the permitted error rate; the greedy partial cover guarantee is the (1 - 1/e) maximum-coverage bound; evaluate the exact error rate by counting covered minterms

Multilevel Logic Optimisation and AIG Methods:
Kernel and Co-Kernel Extraction: a kernel of an SOP F is a cube-free quotient F / c for a cube c (the co-kernel); common kernels give shared divisors for multilevel factoring (Brayton-McMullen 1982); the number of kernels can be exponential so extraction is limited to level-0 kernels or bounded depth
Algebraic Weak Division: for given F and D the quotient Q (the largest cube set with Q*D contained in F with disjoint support) and the remainder R = F - Q*D are unique and computed in O(\|F\| * \|D\|) by intersecting the cube quotients
Rectangle Covering: common-cube and kernel extraction is cast as covering the cube-literal matrix by maximal rectangles (Rudell, Rajski-Vasudevamurthy); greedy value function counts literals saved
Factoring Quality: the literal count of the factored form is the standard area proxy; quick factoring uses one divisor per step and good factoring chooses the best kernel; neither is optimal, and optimal factoring of an SOP is NP-hard
Internal Don't Cares: satisfiability don't cares (input patterns that cannot occur at a node), observability don't cares (patterns that do not affect any output) and compatible observability don't cares (CODC, valid simultaneously for several nodes) are computed with BDDs or SAT, restricted to a window of a few logic levels to bound cost
AIG Structure: an and-inverter graph has two-input AND nodes and complemented edges, converts any gate network in linear time, and is hashed so structurally equal nodes merge (structural hashing); the representation of choice in ABC
DAG-Aware Rewriting: for each node enumerate its 4-input cuts, compute the NPN class (222 classes, machine count) of the cut function and replace the cone by a precomputed minimum-size subgraph when the net node count (counting nodes saved by the maximum fan-out-free cone and shared logic) decreases (Mishchenko-Chatterjee-Brayton 2006); one pass is near linear in the AIG size
AIG Balancing: AND trees are collected into supergates and rebuilt by repeatedly merging the two earliest-arriving leaves; the resulting depth is the minimum possible for unit-delay two-input gates, ceil(log2 sum_i 2**a_i) for leaf arrival levels a_i (machine-checked against a subset dynamic program on 20000 random instances)
Refactoring and Resubstitution: refactoring collapses a node's cone to a larger cut (up to about 10 inputs), factors the SOP and keeps the result if smaller; resubstitution expresses a node as a function of existing divisors (up to 1 to 3 added gates) found by simulation signatures verified by SAT or BDD
ABC Optimisation Scripts: the standard script resyn2 is balance; rewrite; refactor; balance; rewrite; rewrite -z; balance; refactor -z; rewrite -z; balance, run repeatedly until the node count is stable; heavier flows (dch, deepsyn, iterated random restarts) escape local minima by structural choices
SAT Sweeping (FRAIG): random simulation partitions nodes into candidate equivalence classes by signatures, SAT calls prove or refute each pair (counterexamples refine the classes), and proved-equal nodes are merged; cost is dominated by the number of SAT calls on the hardest pair (Mishchenko-Chatterjee-Jiang-Brayton 2005)
Choice Nodes and Structural Bias: dch computes functionally equivalent structural alternatives and stores them as choice nodes so the mapper is not locked into the structure of one synthesis result
Cut Enumeration and Priority Cuts: k-feasible cuts of a node are all sets of at most k nodes separating it from the inputs; their number grows quickly with k, so priority cuts keep only the best C cuts per node (C near 8) ranked by delay then area flow (Mishchenko-Cho-Chatterjee-Brayton 2007)
FlowMap Depth-Optimal LUT Mapping: for a unit-delay model the minimum-depth K-LUT mapping of a DAG is found in polynomial time by labelling each node with the minimum height of a K-feasible min-cut via max-flow (Cong-Ding 1994); minimising the LUT count is NP-hard, so area recovery uses area flow and exact local area heuristics (DAOmap)
Boolean Matching for Standard Cells: the cut function is canonicalised under NPN (permutation, input and output negation) and looked up in the library hash of NPN classes; inputs up to 5 or 6 are handled by canonical-form hashing, larger by supergates (compositions of library cells precomputed up to a depth)
Bi-Decomposition: f = g op h with disjoint or overlapping supports for op in OR, AND, XOR; existence is tested by BDD or SAT (Mishchenko-Steinbach-Perkowski 2001) and yields balanced low-depth structures
Curtis Bound-Set Selection: decomposition is attempted for bound sets of size 2 to k and kept when the column multiplicity is at most 2**(k-1) (so that the new subfunction saves a variable); sets are chosen by symmetry and support-sharing heuristics
Fixed-Polarity Reed-Muller Search: all 2**n polarities give distinct FPRM forms; the best polarity is searched exhaustively for small n and by greedy bit flipping or genetic search for larger n; the transform per polarity uses the n*2**(n-1)-XOR butterfly (machine-counted)
Multiplicative Complexity: the number of AND gates in an XOR-AND graph is lower bounded by deg(f) - 1; all 4-variable functions need at most 3 AND gates and all 5-variable functions at most 4 (Turan-Peralta 2014); it governs cost in garbled-circuit, MPC and homomorphic encryption settings where XOR is free

SAT-Based Exact Synthesis and Resubstitution:
Exact Synthesis Encoding: for r gates on n inputs introduce selection variables choosing the two fan-ins of each gate (O(r*(n + r)**2) of them), operator variables (4 free bits per gate for a normal-form two-input gate) and one simulation variable per gate per truth-table row (r * 2**n), with clauses O(r * 2**n * (n + r)**2) tying them together (Kojevnikov-Kulikov-Yaroslavtsev 2009, single-selection-variable form of Haaswijk-Soeken-Mishchenko-De Micheli)
Symmetry Breaking in Exact Synthesis: fix a topological gate order (each gate's fan-in index below its own), force every gate to be used, forbid dominated operators, order the fan-in pair lexicographically and fix DAG shapes by enumerating fences (Knuth); these cut the search by orders of magnitude
Incremental and Lazy Row Encoding: add only the truth-table rows that falsify the current model (counterexample guided), instead of all 2**n rows, so 5-input exact synthesis takes seconds and small 6-input functions minutes
Exact Synthesis Limits: practical optimum proofs reach about 12 gates for 5-input functions and about 7 to 8 gates for general 6-input functions; the UNSAT proof at size r - 1 is the certificate of optimality and the dominant cost
NPN Database for Rewriting: precomputed minimum AIGs for all 222 four-input NPN classes (and sometimes depth-optimal versions) are the library for DAG-aware rewriting; larger databases (5-input practical classes) are used by exact-synthesis based resynthesis
Craig Interpolation for Resubstitution: if a node f must equal a function of divisors g_i, an interpolant of the unsatisfiable formula (on-set conflicts) with the off-set yields a candidate resubstitution function without enumeration (Lee-Jiang-Huang 2008)
Cardinality and Weighted Variants: minimal AND count (multiplicative complexity), minimal depth, or minimal number of majority gates are obtained by changing the gate-operator constraints and the cost encoding (cardinality networks or totalizers) of the same SAT skeleton

BDD Ordering Heuristics and Size Control:
Sifting Measured Behaviour: one pass of Rudell sifting (each variable tried at every position) from a random start order reached the exact optimum in 11 of 40 random 7-variable functions and reduced the mean excess over the optimum from 4.35 to 1.3 nodes (mean optimum 37.3 nodes), so sifting is a strong but not exact local search (machine-measured with full recomputation of sizes)
Sifting on Structured Functions: for x1 x2 + x3 x4 + ... started from the worst order sifting recovers the optimum n nodes from 30, 62, 126 nodes at n = 8, 10, 12 (machine-checked), the typical case where related variables are separated and one pass brings them together
Sifting Cost Law: moving one variable across all n positions costs n adjacent swaps, each proportional to the number of nodes on the two swapped levels, so a pass is O(n * \|BDD\|) swap work in the best case and the total grows with repeated passes until convergence; reordering is triggered when the node count doubles
Window Permutation and Group Sifting: window permutation tries all k! orders of k adjacent variables (k = 2..4); group sifting and symmetric sifting move variables known to be symmetric or to belong to a related group as a block, preserving good interleavings found earlier
Global Ordering Heuristics: static orders from the netlist (depth-first from outputs, Fujita and Malik fan-in heuristics), operand-bit interleaving for arithmetic, FORCE hypergraph centre-of-gravity placement and genetic or annealing searches are used to start dynamic reordering from a reasonable point
Lower Bound by Level Width: any order has at least as many nodes at a level as there are distinct cofactors depending on that variable after fixing the variables above, which is the quantity the Friedman-Supowit dynamic program minimises; a bound on the minimum size follows from the width of the narrowest cut over variable subsets
Partitioned BDDs: represent a function as a set of window functions each with its own variable order (Narayan et al. 1996), trading canonicity for size; useful when no single order works (for example parts of multipliers)
Conjunctive Partitioning and Early Quantification: the transition relation is kept as a conjunction of clustered pieces (cluster size threshold of a few thousand nodes) and variables are quantified as soon as no later conjunct mentions them, ordering conjuncts by variable lifetime (Burch et al., IWLS95 heuristic of Ranjan et al.)
BDD Approximation by Subsetting and Supersetting: when the exact BDD is too large a dense subset of the on-set is kept (remap under-approximation, short-paths, Ravi-Somenzi 1995) for under-approximate reachability or bug hunting, and a superset by merging nodes for over-approximate proofs
Switching to SAT: when the BDD node limit is exceeded (for example after reordering fails) a SAT-based or interpolation-based algorithm continues from the same model; hybrid SAT-BDD sweeping uses BDDs for small cones and SAT for large ones
Word-Level Diagrams as Fallback: if bit-level BDDs of an arithmetic circuit blow up, binary moment diagrams or algebraic (Groebner basis) rewriting verify it in polynomial time for standard multiplier architectures (Bryant-Chen 1995; Kaufmann-Biere)
External-Memory and Parallel BDDs: Adiar computes Reduce and Apply as iterative I/O-efficient algorithms for diagrams larger than main memory; Sylvan parallelises operations over shared unique and computed tables with lock-free hashing

Approximate and Error-Tolerant Circuits:
| expression | result |
|---|---|
| **Lower-part OR adder (LOA), n = 8, lower k bits ORed, carry into the upper adder = AND of bit k-1 (machine-measured over all 65536 input pairs)** | |
| k = 1 | error rate 0.25, mean error distance 0.25, worst-case error 1, mean relative error 0.00135 |
| k = 2 | error rate 0.4375, MED 0.625, WCE 2, MRED 0.00335 |
| k = 3 | error rate 0.578125, MED 1.375, WCE 4, MRED 0.00728 |
| k = 4 | error rate 0.68359, MED 2.875, WCE 8, MRED 0.01489 |
| k = 5 | error rate 0.76270, MED 5.875, WCE 16, MRED 0.02930 |
| k = 6 | error rate 0.82202, MED 11.875, WCE 32, MRED 0.05566 |
| k = 7 | error rate 0.86652, MED 23.875, WCE 64, MRED 0.10123 |
| closed forms fitted to the table | error rate 1 - (3/4)**k, MED (3 * 2**(k-1) - 1)/8, WCE 2**(k-1) for uniformly random operands (matches all seven rows) |
| **Speculative carry-window adder, n = 8, each carry computed from the previous w bits only** | |
| w = 1 | error rate 0.6599, worst-case error 340 |
| w = 2 | error rate 0.3516, WCE 288 |
| w = 3 | error rate 0.1553, WCE 272 |
| w = 4 | error rate 0.0625, WCE 256 |
| w = 5 | error rate 0.0234, WCE 256 |
| w = 6 | error rate 0.00781, WCE 256 |
| w = 7 | error rate 0.00195, WCE 256 |
| large n | error rate about (n - w)/2**(w + 2) (Monte Carlo n = 32: 0.0997, 0.0230, 0.0053, 0.0010 for w = 6, 8, 10, 12 against 0.1016, 0.0234, 0.0054, 0.0012) |
Carry Chain Statistics: for random operands the longest carry-propagation chain has mean about log2(n) - 0.7 (machine-measured 2.15, 3.26, 4.29, 5.32, 6.33 for n = 8, 16, 32, 64, 128), the basis of average-case asynchronous adders and speculative adders (Burks-Goldstine-von Neumann 1946)
Speculation Needs Error Detection: the speculative adder has a small error rate but a worst-case error of at least 2**n (a wrongly dropped carry into the top bit; measured 256 for n = 8 and w >= 4), so variable-latency adders add an error detector and a correction cycle rather than accepting the error
Error Metrics: error rate ER = Pr[result != exact], mean error distance MED = E\|result - exact\|, normalised MED = MED/(max exact value), mean relative error distance MRED = E[\|result - exact\|/exact], worst-case error WCE = max \|result - exact\| and bias E[result - exact]; relative metrics diverge near zero outputs
Exact Error Computation: ER = (number of satisfying inputs of the miter output)/2**n by BDD satisfy-count or #SAT; WCE is found by binary search with SAT on the miter interpreted as a binary number (log2 of the output range SAT calls), MED by weighted BDD or ADD traversal
Monte Carlo Error Estimation: estimating an error probability to within epsilon with confidence 1 - delta needs N >= ln(2/delta)/(2*epsilon**2) samples (Hoeffding; 26492 for epsilon = delta = 0.01, 3800452 for 0.001), independent of n; rare errors (probability below epsilon) need importance sampling or exact counting
Approximate Logic Synthesis Flow: repeat (pick a substitution or simplification that changes the function on few inputs, estimate the error by simulation on 10**4 to 10**6 random vectors, accept if under the budget) and finish with exact verification by BDD or SAT; SASIMI substitutes a signal by another almost-equal signal, ALSRAC resubstitutes using approximate care sets, and BLASYS factorises the truth table as Boolean matrices
Truncation and Compensation: truncating the t least significant columns of a multiplier gives a negative bias that a constant correction term cancels; the remaining error is bounded by the weight of the discarded columns; fixed-width multipliers keep n output bits with a variable correction from the dropped carries
Logarithmic Multiplier (Mitchell): approximating log2(1 + x) by x turns multiplication into addition of fixed-point logarithms; the result always underestimates, with maximum relative error 1/9 = 11.1 percent and mean about 3.8 percent (machine-measured over all 8-bit pairs: 0.1111 and 0.0376); piecewise corrections reduce the error at the cost of extra logic
Dynamic-Range Unbiased Multipliers: keep the k leading bits of each operand (leading-one detection), force the lowest kept bit to 1 to remove bias, multiply the k-bit values and shift back; the error is close to zero mean and its relative size roughly halves with each additional kept bit
Approximate Compressors: 4:2 and 3:2 compressors with simplified truth tables (a few of the 32 input rows wrong) reduce partial-product reduction logic; error rate and error distance are evaluated exactly by enumerating the 2**5 inputs and weighting by column significance
Stochastic Computing: a probability p in [0,1] is a random bit stream with density p; an AND gate multiplies independent streams (p * q), a multiplexer with select density 1/2 adds scaled (p + q)/2, a counter or accumulator converts back; the estimate has standard deviation sqrt(p*q*(1 - p*q)/L) for stream length L (machine-checked at L = 64..4096) so b-bit precision needs about 4**(b-1) bits
Stochastic Computing Failure Mode: correlated streams break the independence assumption (AND of a stream with itself yields p instead of p**2: measured 0.502 for p = 0.5 against 0.25, independent streams 0.252); streams need independent generators or decorrelating delays, and deterministic low-discrepancy (unary or Sobol) streams reduce the error from O(1/sqrt(L)) to about O(1/L)
Timing-Speculative and Voltage-Scaled Logic: running below the worst-case voltage or period lets rarely exercised long paths fail; Razor-style shadow latches detect and replay (error-resilient), while pure approximate designs accept the errors; carry-chain statistics above give the failure probability of adders
Error Accumulation in Pipelines: independent zero-mean errors add in variance, biased errors add linearly, and feedback loops (accumulators, recursive filters) amplify bias; an approximate block inside an accumulator needs unbiased rounding or a compensation term

Precision, Word-Length and Exactness Fallbacks:
Range Analysis for Integer Bits: interval arithmetic gives guaranteed but pessimistic bounds (dependency problem: x - x is not [0,0]), affine arithmetic tracks linear correlations, SMT or ILP and simulation-based dynamic analysis give tight or empirical ranges; integer bits are the ceiling of log2 of the maximum magnitude
Fractional Bits from an Error Budget: each rounding adds noise of variance 2**(-2f)/12 for f fractional bits (machine-measured 0.0765 to 0.0865 at unit grid against 1/12 for sine data), and the output noise is the sum of such terms weighted by squared gains; word-length optimisation chooses f_i minimising cost subject to the output noise limit
Word-Length Search: greedy min+1 starts from the smallest uniform word length that meets the specification and increments the variable with the best error reduction per bit of cost (Constantinides-Cheung-Luk, Cantin-Sentieys); exhaustive search is exponential in the number of variables
Format Selection Rules: bfloat16 keeps the 8-bit exponent range of float32 for training, fp16 gives three more mantissa bits for narrow-range data, FP8 E4M3 serves forward activations and weights and E5M2 gradients (Micikevicius et al. 2022); block formats with a shared scale (MX) trade element range for storage
Stochastic Rounding: rounding up with probability equal to the fractional position makes the rounding error zero-mean, so accumulation error grows like sqrt(n)*u rather than n*u; machine-measured with an 11-bit significand accumulating 0.001 one hundred thousand times: round-to-nearest stagnates at 4.0 while stochastic rounding reaches 99.6 (exact 100)
Error-Free Transformations: TwoSum (Knuth, 6 flops, no precondition) returns s = fl(a + b) and the exact error e with s + e = a + b; FastTwoSum needs \|a\| >= \|b\| (3 flops); Veltkamp splitting with constant 2**27 + 1 (134217729) and Dekker's product give TwoProduct in 17 flops, and with FMA e = fma(a, b, -p) in 2 flops; all exact barring overflow and underflow (machine-checked on 20000 random pairs)
Compensated Summation Comparison: measured on 100000 numbers in [0,1] plus a cancelling pair of size 1e8: naive and Kahan summation both have error 1.07e-9 (0.048 u sum\|x\|) because Kahan fails when a summand exceeds the running sum, while Neumaier's variant and Ogita-Rump-Oishi Sum2 give 1.6e-12 (7.2e-5 u sum\|x\|); on wide-dynamic-range data naive 6.3e-6, Kahan and pairwise 3.6e-7, Neumaier and Sum2 1.1e-7
Summation Error Bounds: recursive summation (n - 1) u sum\|x_i\|, pairwise summation about log2(n) u sum\|x_i\|, Kahan 2u + O(n u**2) times sum\|x_i\| (Higham), Sum2 of Ogita-Rump-Oishi u\|s\| + gamma_(n-1)**2 sum\|x_i\| (as accurate as double-double summation); worst-case bounds exceed measured errors by factors of 10**5 or more
Double-Double and Quad-Double: a number is an unevaluated sum of two (four) doubles giving about 106 (212) bits; addition costs about 20 flops and multiplication about 10 flops with FMA; failure modes are loss of the 2**-106 relative guarantee near overflow, subnormals and an invalid renormalisation
Interval Arithmetic with Outward Rounding: lower bounds rounded toward -inf and upper bounds toward +inf give enclosures that are guaranteed but overestimate by the dependency problem and the wrapping effect; used for validated numerics (certified predicate evaluation and verified solvers)
Adaptive Exact Predicates: Shewchuk's orient2d first evaluates the determinant in floating point and accepts it if \|det\| exceeds the static bound (3 + 16 eps) * eps * (\|detleft\| + \|detright\|) with eps = 2**-53, then refines with expansion arithmetic only in near-degenerate cases (Shewchuk 1997); robust geometry predicates are the standard use of expansions
Reproducible Summation: results independent of summation order use pre-rounding to fixed exponent bins (Demmel-Nguyen) or long accumulators so that parallel and sequential sums agree bitwise
Exact Division by Constants: for a fixed divisor d an n-bit unsigned quotient is the high part of one multiplication, floor(x/d) = (x*m) >> (n + s) with m = ceil(2**(n+s)/d) valid when m*d - 2**(n+s) <= 2**s (Granlund-Montgomery); machine-checked exhaustively at 16 bits and on 100000 random 32-bit inputs
Division by Constants Table: 32-bit magic multipliers and shifts found by the search: d = 3: m = 0xAAAAAAAB, s = 1; d = 5: 0xCCCCCCCD, s = 2; d = 7: 0x124924925 (33 bits, needs a fixup or 64-bit multiply), s = 3; d = 10: 0xCCCCCCCD, s = 3; d = 1000: 0x10624DD3 (274877907), s = 6 (total shift 38)
Mixed-Precision Iterative Refinement: solve in low precision and correct the residual in high precision; converges when kappa(A) * u_low is below 1 (linear algebra catalog), the same pattern gives accurate dot products from low-precision multipliers with exact accumulators
Correctly Rounded Functions: the table maker's dilemma means the hardest-to-round cases of elementary functions need working precision well above p (about 2p to 3p bits for binary64); libraries combine fast paths with a precise fallback guided by a rounding test (Ziv's strategy)

Logic Locking and Obfuscation Fallbacks:
Logic Locking Basics: XOR or XNOR key gates are inserted on internal wires so that the correct key restores the original function and a wrong key flips outputs; random insertion is broken by the SAT attack below, and fault-analysis-based placement (maximising output corruption, Rajendran et al. 2012) raises corruption but not SAT resistance
SAT Attack: with an oracle and the locked netlist, find a distinguishing input pattern (DIP) with a miter on two key copies, query the oracle, add the I/O constraint to both copies and repeat until no DIP exists, then any satisfying key is correct (Subramanyan-Ray-Malik 2015); for random XOR locking the number of DIPs is small and the attack finishes in seconds on large benchmarks
Point-Function Locks: SARLock flips the output only when the input equals the key and the key is wrong, so each DIP rules out exactly one wrong key and the attack needs 2**k - 1 DIPs for a k-bit key (machine-checked for k = 2..6: 3, 7, 15, 31, 63); Anti-SAT (Xie-Srivastava 2016) uses complementary blocks g and not g and also forces an exponential number of DIPs
Locking with Low Error Rate and AppSAT: point-function locks make a wrong key almost correct (error rate 2**-k), so the approximate SAT attack (AppSAT) stops early with a key that has negligible output error even though it is not exact; combined schemes pair a point function with a high-corruption lock
Stripped-Functionality Locking: SFLL-HD(h) strips the function on the inputs at Hamming distance h from the key and restores it with a key-dependent block, giving C(k, h) protected input patterns and a tunable tradeoff between SAT resistance and approximate-attack resistance
Removal and Structural Attacks: point-function blocks are recognisable structurally (a large AND comparator) and can be removed by signal-probability-skew analysis; security claims therefore require evaluation against SAT, removal, bypass and machine-learning structural attacks
Precision Locking: a precision lock uses key bits to enable the accurate datapath (full adders, full multiplier columns) while a wrong key leaves an approximate datapath (for example the LOA lower part above) so the circuit works but at degraded accuracy; the achieved security is measured by the error metrics (ER, MED, WCE) of wrong keys and by whether a SAT attack with an error-bound constraint recovers a good key, and no standard security theorem is claimed for such schemes

Sequential and Datapath Synthesis Fallbacks:
Incompletely Specified State Minimisation: NP-hard (Pfleeger 1973); practical flow computes maximal compatibles by pairwise implied-pair tables, selects a closed minimal cover with branch and bound (exact STAMINA-style) or heuristic reduction, and verifies output equivalence on the specified behaviours
State Assignment Heuristics: KISS and NOVA satisfy input-encoding constraints by embedding groups of states in subcubes, JEDI and MUSTANG minimise a weighted adjacency graph distance (fanin or fanout oriented), and one-hot encoding is the standard FPGA choice with shallow next-state logic
Register Retiming: minimum-period retiming solves W and D matrix constraints with shortest paths and feasibility checks (Leiserson-Saxe 1983, O(V*E*log V)); minimum-area retiming at a fixed period is a min-cost flow problem
Prefix Network Synthesis: graph-based and search-based heuristics build prefix adders under delay and area constraints (Zimmermann's timing-driven prefix synthesis, ETH thesis 1997, and the reinforcement-learning PrefixRL of Roy et al. 2021, which reports adders smaller than classical prefix baselines at equal delay) and are verified against the prefix operator associativity
Compressor Tree Optimisation: three-greedy and delay-driven (TDM, Oklobdzija 1996) tree construction connects late-arriving bits to fast full adder inputs; integer linear programming finds minimum-compressor trees for FPGA generalised parallel counters (Kumm-Zipf)
Multiplier Architecture Choice: Booth radix-4 with Wallace or Dadda trees and a prefix final adder for general multipliers; array multipliers for regularity or small widths; constant coefficient multipliers by CSD shift-add networks; truncation for fixed-width outputs
Bitwidth-Aware Synthesis: operand widths from range analysis let the tool prune unused partial products and carry chain stages, often saving more area than gate-level optimisation of full-width logic
Clock-Domain and Asynchronous Fallbacks: if synchronisers cannot be used (continuous-time interfaces), mutual-exclusion elements and handshake or dual-rail protocols replace sampling; Gray-code pointers plus two-flop synchronisers carry multi-bit counters across domains safely

Verification, Certification and Error Control:
Miter-Based Equivalence Checking: two circuits are equivalent iff the xor-or miter over corresponding outputs is unsatisfiable; structural hashing and SAT sweeping reduce the miter to the difference cones before the final SAT call, and proof logs (DRAT, LRAT) certify the result (proof formats in M01)
Random Simulation Detection Probability: if two circuits differ on a fraction q of inputs, N random vectors expose the difference with probability 1 - (1 - q)**N, so N = ln(1/delta)/q vectors give confidence 1 - delta; differences on exponentially few inputs (such as point functions) are invisible and need formal methods
Hard Miters: combinational equivalence of two different multiplier architectures defeats BDDs and CDCL solvers beyond small widths (runtime growing roughly exponentially with width even for 10 to 16 bits), because internal equivalences are few; algebraic rewriting or word-level BMDs are the fallback
Algebraic Verification of Multipliers: the circuit is converted to polynomials over Z[x] with field relations x**2 = x for bits, gate polynomials are rewritten in reverse topological order by Groebner basis reduction and the specification polynomial a*b - sum 2**i z_i must reduce to zero (Kaufmann-Biere); works for array, Wallace and Dadda multipliers and needs extra work for Booth recoding
Schwartz-Zippel Identity Testing: two multilinear arithmetisations of Boolean functions that differ as polynomials of degree d differ at a random point of a field F with probability at least 1 - d/\|F\|, giving randomised equivalence tests for circuits (and BDD equivalence checks with random fingerprints)
Certified Optimality of Exact Synthesis: an UNSAT answer at size r - 1 with a checkable DRAT proof certifies that r gates are optimal; for two-level minimisation the lower-bound certificate is an independent set of minterms (no two covered by one prime)
Certifying Approximate Circuits: report ER exactly by #SAT or BDD, WCE by SAT-bounded binary search, and mean metrics by BDD or sampling with Hoeffding intervals; approximate designs must state whether the metrics assume uniform random inputs, since real input distributions can change ER and bias by orders of magnitude
Exhaustive Verification Limits: all 2**n inputs can be simulated for n up to about 32 on a CPU (4 billion patterns bit-parallel) and 40 on a GPU cluster; 32-bit adders have 2**64 input pairs, so adder verification relies on structure (prefix operator proofs) not enumeration

Failure Modes and Diagnostics:
| expression | result |
|---|---|
| **Method: failure mode -> diagnostic -> remedy** | |
| Quine-McCluskey | prime table explosion (memory) -> count of terms at each combination pass growing above 10**6 -> switch to Espresso or implicit ZDD primes |
| Espresso heuristic | cost stalls above optimum -> compare with exact covering on the reduced cyclic core, or with a different starting cover order -> run exact mode or random restarts |
| unate covering | branch and bound too slow -> gap between independent-set bound and best cover stays large -> add Gimpel reductions, LP bound or MaxSAT |
| BDD construction | node limit exceeded -> growth with each Apply, level widths exceeding 10**6 -> reorder (sifting), partition, switch to SAT or algebraic methods |
| BDD for multiplier or hidden weighted bit | exponential size in every order -> sizes double per extra bit -> never use BDDs; use SAT, *BMD or algebraic methods |
| AIG rewriting | node count stops decreasing -> repeated resyn2 reaches fixed point -> use structural choices (dch), deeper cuts, SAT-based resubstitution, or exact synthesis on small windows |
| SAT-based exact synthesis | timeouts for r above about 12 (5 inputs) or about 8 (6 inputs) -> UNSAT proof at r - 1 does not finish -> add fences and symmetry breaking, restrict topology, or accept a heuristic bound |
| approximate adder or multiplier | error much larger than the formula predicts -> inputs are not uniform (sparse or sign-extended operands) -> measure the error metrics on the real input trace |
| speculative adder | rare but huge errors -> WCE of 2**n -> add detection and correction cycle, or choose the window w from the target error rate |
| stochastic computing | wrong products from correlated streams -> test self-AND density against p**2 -> use independent random sources or delay decorrelators |
| Kahan summation | no improvement over naive when a term exceeds the running sum -> compare with Neumaier or Sum2 on shuffled data -> use Neumaier, Sum2 or exact accumulators |
| low-precision accumulation | stagnation when increments fall below half an ulp of the sum -> accumulated value stops growing -> use stochastic rounding, higher precision accumulator or block summation |
| fixed-point design | silent wraparound overflow -> compare against a floating-point golden model on stress vectors -> saturating arithmetic or more integer bits from range analysis |
| SAT attack on a locked netlist | SARLock-type locks need 2**k DIPs -> DIP count grows linearly with oracle queries -> use AppSAT for an approximately correct key and evaluate the residual error rate |
| ripple or skip adder timing | static depth overstates delay (false paths) -> longest structural path exceeds the true sensitisable path -> use sensitisation-aware timing analysis |
| hazard-free two-level cover | no hazard-free cover exists for a multiple-input change (function hazard) -> required cube not contained in any implicant -> constrain input changes or add handshake |
| metastability | synchroniser MTBF too low -> MTBF formula with resolution time -> add a flip-flop stage or lower the sampling rate |
