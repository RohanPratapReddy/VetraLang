# PART 7: DISCRETE FOLDERS

- **NOTE**: 37 folders: 8 calculus, 15 math, 14 transformations. None has a shadow-tree specification. Each has a "FALLBACK AND APPROXIMATION METHODS" section (documented), which the chains below condense. All chains are **proposed**.
- **NOTE**: Common ladder: table identity with hypotheses, exact structural reduction, decision procedure, peer hand-off, asymptotic or approximation scheme with guarantee, heuristic (labelled), honest failure.

## Table of Contents

1. Discrete calculus
2. Discrete mathematics
3. Discrete transformations

# 1. DISCRETE CALCULUS

| Folder | Linking rules and peers | Fallback chain | Honest limit |
| :--- | :--- | :--- | :--- |
| `difference-equations` | R14 through z and partial fractions; recurrences; solve (characteristic roots); sequences | closed form by class, generating function, direct iteration, backward (Miller, Olver) recursion for minimal solutions, asymptotics, long-time simulation with error control | forward recursion unstable for minimal solutions; chaotic maps: no pointwise long-time value |
| `discrete-asymptotics` | limits, series, sequences, residues | exact extensions, Tauberian and saddle methods with hypotheses checked, resummation, coefficient extraction on circles, generalised Richardson | asymptotic claim without error bound labelled so |
| `discrete-sums` | R1, R10; finite-differences (antidifference), series, special sequences | polynomial and rational summation, Gosper (decides hypergeometric indefinite sums, cited), creative telescoping for definite sums, Euler-Maclaurin, acceleration, compensated or exact evaluation, Monte Carlo with variance | no hypergeometric closed form (a proof for that class only); divergent |
| `discrete-variational` | pde, ode (structure preserving), discrete-optimization, solve | discrete Euler-Lagrange solve, projection, splitting, dynamic programming, graph cut when submodular is verified | local stationary point only unless convex |
| `discrete-vector-calculus` | matrix, eigen, graph-theory, curl, divergence | exact incidence identities, Hodge decomposition by direct or structured solvers, iterative, randomized | bad mesh weights reported; cohomology obstructions |
| `finite-differences` | gradient (stencils and step), series (error terms), matrix (differentiation matrices) | exact operator calculus on expressions; numeric differentiation by access type: complex step, hyper-dual, Ridders, noise-aware, scattered, spectral | part 3 statuses; noise floor |
| `partial-difference-equations` | pde, z (2D), matrix, fft2d | exact and Kronecker methods, fast direct, multigrid and Krylov, lattice Boltzmann as labelled approximation, Monte Carlo for Green functions, refinement and error estimates | instability reported by amplification test |
| `q-time-scale` | difference-equations, series, integral, special sequences | symbolic q and time-scale rules, Jackson and Hahn quadrature, dynamic equation stepping, certification against the classical limit `q -> 1` | `q` outside the convergence domain; graininess conditions (regressivity) |

# 2. DISCRETE MATHEMATICS

| Folder | Linking rules and peers | Fallback chain | Honest limit |
| :--- | :--- | :--- | :--- |
| `algebraic-structures` | number-theory, factor-expand, discrete-linear-algebra | structure tables, Schreier-Sims and matrix group methods, finite field factorisation, randomized group algorithms with certification | Monte Carlo answer labelled |
| `algorithm-complexity` | recurrences, asymptotics, optimization | master-type theorems with hypotheses, Akra-Bazzi, generating functions, approximation, FPT and sketching with guarantees | theorem does not apply |
| `automata-languages` | boolean-algebra, logic, graph-theory | exact constructions, lazy determinisation, antichains, Hopcroft-Karp equivalence, bounded model checking, learning, abstract interpretation | undecidable questions answered unknown; bounded check is not proof |
| `boolean-algebra` | logic, optimization, coding | exact two-level minimisation (small), heuristics, AIG and BDD, SAT-based exact synthesis, equivalence certificate | heuristic minimum not claimed minimal |
| `coding-crypto` | number-theory, algebraic-structures, linear algebra, walsh, ntt | syndrome and algebraic decoding, list, belief propagation, lattice reduction, statistical tests | decoding failure; statistical tests never prove security |
| `combinatorics` | recurrences, series, z, probability | bijection tables, symbolic method, recurrence, exact large integers, asymptotics, Monte Carlo counting, model counting, certified bounds | estimate with confidence |
| `discrete-geometry` | linear algebra, optimization, graph-theory | exact robust predicates, standard algorithms, randomized incremental, coresets, approximate search | degeneracy handled symbolically or rejected |
| `discrete-linear-algebra` | matrix, number-theory, ntt | modular, CRT and p-adic exact, black-box Krylov, randomized verification, verified floating bounds | probability of error stated |
| `discrete-optimization` | graph-theory, logic, matrix, probability | exact polynomial classes, integer programming, relaxations and rounding, Lagrangian, local search | return incumbent, bound and gap |
| `discrete-probability` | combinatorics, series, z (generating functions), matrix (chains) | exact rational, limit approximations with error bounds, saddlepoint, large deviations, importance sampling, MCMC with diagnostics | diagnostics cannot prove mixing |
| `graph-theory` | optimization, linear algebra, graph-signal, logic | class detection, polynomial algorithms, FPT, spectral and semidefinite, approximation with ratio, sampling, SAT | NP-hard beyond budget: bounds only |
| `logic-proofs` | boolean-algebra, automata, solve | preprocessing, complete search with proof log, local search (satisfiable only), SMT, bounded and unbounded model checking, approximate counting | unknown is a result; check proof certificates |
| `number-theory` | algebraic-structures, solve, ntt, coding | exact algorithms, sieves, probable primality then certificate, factoring and logarithm heuristics under budget, lattice relations (part 4 Section 8) | composite found without factor; probable prime |
| `recurrences-genfuncs` | z, partial-fractions, series, residues, sequences | characteristic roots, generating function with partial fractions, holonomic operations, coefficient asymptotics, series Newton iteration, guessing with validation | guessed recurrence is a conjecture |
| `sets-relations-functions` | logic, graph-theory (closure), probability | exact set and relation algebra, closure algorithms, sketches (Bloom, cuckoo, cardinality) with error rates | sketch answers carry false positive rates |

# 3. DISCRETE TRANSFORMATIONS

Shared reductions: linearity; convolution theorem (with padding for linear convolution); shift and modulation; separability in several dimensions; length factorisation; real-input symmetry; round trip and Parseval as verification.

| Folder | Linking rules and peers | Fallback chain | Honest limit |
| :--- | :--- | :--- | :--- |
| `convolution` | dft, fft, ntt | direct, overlap-add or save, FFT with error bound, NTT when exact integers are needed, sparse and approximate | float result not exact integers without the bound |
| `dft` | fft, dtft, z (samples on the circle) | closed pairs, direct small, fast plan, NUFFT, parametric estimation under model mismatch | leakage and resolution limits stated |
| `fft` | dft, ntt, real-trig | planner ladder: radix, mixed radix, prime factor, Rader, Bluestein; precision and layout choices | length handled, never silently truncated |
| `fft2d-nd` | fft, pde, convolution | separable, pruned, non-uniform, sparse, low rank | memory budget: out-of-core or refuse |
| `dtft` | fourier, z, dft | table, rational forms, chirp-z zoom, Goertzel, NUFFT | non-summable sequences: distributional |
| `discrete-laplace` | z, difference-equations, q-time-scale, inv-laplacian | exact on the time scale, relation to Z, numeric pole recovery, error control | region and graininess conditions |
| `dwt` | convolution, linear algebra | filter bank, lifting (integer exact), boundary handling, sparse inversion | length and boundary rule explicit |
| `real-trig` (DCT, DST, Hartley) | fft | via FFT with symmetric extension, type-specific inverses and scaling, approximate integer variants (labelled) | type and normalisation required |
| `walsh-hadamard` | coding, boolean-algebra | fast transform, sparse peeling, query learning, sampling | non-power-of-two: refuse or declared substitute |
| `ntt` | number-theory | root of unity check, multi-modular with bound, floating fallback with certification | no suitable root: change method |
| `graph-signal` | graph-theory, eigen, functional-approx | exact eigenbasis (small), Chebyshev, Krylov, rational and contour filters, randomized | repeated eigenvalues: basis not unique |
| `hankel-mellin-kl` | hankel-transform, mellin, matrix | exact kernels, quasi-discrete transform, low rank, randomized, special function accuracy | discretisation error separate from rounding |
| `hilbert-radon` | fourier, linear algebra, optimization | fast transforms, filtered back-projection, regularised iterative, limited-angle handling | inversion ill-posed: regularisation stated |
| `time-frequency` | dft, convolution, optimization | recursive and polyphase STFT, chirp-z, sparse and reassigned forms, phase retrieval with ambiguity | uncertainty trade-off; phase only up to global sign or shift |
