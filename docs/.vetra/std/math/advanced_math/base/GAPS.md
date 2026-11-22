# advanced_math: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests written: tests/stdlib/math/surface_rigorous (python oracle vectors, differential cases with fixed seeds, every status code, mutation lines in mutation.table); gated names are checked against the document export list in surface_rigorous.

| Item | Status | Notes |
| :--- | :--- | :--- |
| the member table of the umbrella package | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| the package solver state machine and its pipelines | done | `adv_advmath_solver_convergence_fsm` (state, event, guard bits); pipelines are listed per part below |

## calculus_limits (parts `calculus_limits_*`)

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| dual number differentiation, finite differences, trapezoid and Simpson on samples, polynomial limits | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| symbolic differentiation and integration, limits by series, residues, vector calculus on floats | done | float/symbolic (`acat_*_text`), `calc_execute_adaptive_gk_pipeline` (adaptive Gauss-Kronrod 21, QUADPACK error scaling, float/solvers/quadrature); integration without a rule answers ADV_E_GATE and the definite form falls back to numeric quadrature |

## catalog (parts `catalog_*`)

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| rows, topics, hosts, status and method names of the coverage index | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| the catalog methods | done | every method of the coverage index has a real function: `acat_*_text` (float/symbolic), `acat_ode_classify`, `acat_ode_solve_symbolic`, `acat_pde_classify`, `acat_pde_solve_separable`, `acat_sequence_closed_form`, `acat_eigen_catalog_lookup`, `acat_matrix_identity` and the transform pair rules (float/rules); the gate stubs were removed |
| the rule tree containers of the transform documents (shadow tree engines) | blocked | tree containers are not a module here; the pair rules are closed forms with their region of convergence |

## combinatorics_prob (parts `combinatorics_prob_*`)

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| Stirling, Bell, Catalan, derangements, partitions, multinomial, ranking and unranking, rational binomial and hypergeometric probabilities | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| no U-turn Hamiltonian Monte Carlo | done | `comb_execute_nuts_hmc_posterior_pipeline` (float/solvers/sampling): symbolic gradient, dual averaging step size, splitmix64 stream from the seed |
| copulas, HMM, float distributions, inference engines | not built | no function exists; the document rows stay open |

## diffeq (parts `diffeq_*`)

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| rational Butcher tableaus (five methods), explicit RK on linear systems, exact linear recurrences | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| stiff implicit-explicit reaction diffusion (second order L-stable additive Runge-Kutta) | done | `deq_execute_stiff_imex_pde_pipeline` (float/solvers/imex); symplectic steps are `dcalc_symplectic_step` |
| implicit and adaptive ODE integrators, DAE, boundary value, Sturm-Liouville | not built | no function exists; the document rows stay open |

## discrete_calculus (parts `discrete_calculus_*`)

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| differences, sums from differences, exact finite difference weights, q-calculus, lattice heat step, Jury alias | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| Gosper summation | done | `dcalc_gosper_sum` (base/discrete/calculus/gosper, exact rational polynomial arithmetic; shift search bound 48); discrete exterior calculus, variational integrators and asymptotics are in float/numeric |

## discrete_math (parts `discrete_math_*`)

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| CRT, phi, Moebius, Jacobi, factorisation, Walsh and ANF, closure, DFA, master theorem, GF(256), Reed-Solomon parity, Hamming | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| SAT, proof checking, NFA and regex, CFG parsing, decoders, group and ring computations | done | logic part (see the next row) |
| logic part: sat_solve (DPLL, 64 variables), bool_simplify (Quine-McCluskey primes), nfa_to_dfa, regex_to_nfa, cfg_parse (CYK), proof_check (resolution), partial_order_info, ring_ideal, field_poly_irreducible (Rabin), rs_decode (GF(256)), bch_decode (length 15) | done | integer, level one; big_o_of is in advmath_float |

## discrete_transforms (parts `discrete_transforms_*`)

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| NTT and convolution, Walsh-Hadamard, integer Haar, linear and cyclic convolution, Karatsuba | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| wavelet packets, graph Fourier, Hilbert and Radon, KLT, discrete Laplace | done | float/numeric |
| quasi-discrete Hankel transform, FFTLog, time scale Laplace | done | `dtr_qdht`, `dtr_qdht_points`, `dtr_fftlog`, `dtr_timescale_laplace`, `dtr_bessel_zero` (float/numeric/transforms); qdht to 128 points, order nu >= 0; the time scale sum is truncated at the last grid point |

## geometry_fields (parts `geometry_fields_*`)

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| exact planar predicates, polygon area, point in polygon, hull, segments, Pick, Q32.32 quaternions | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| periodic Helmholtz-Hodge decomposition | done | `geo_execute_helmholtz_hodge_pipeline` (float/solvers/hodge): 3D spectral, n a power of two up to 16 |
| Qhull, Delaunay, meshes | not built | no function exists; the document rows stay open |

## roots_optimize (parts `roots_optimize_*`)

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| bisection, Newton, secant, rational roots, golden section, integer ternary search | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| constrained optimisation | done | `root_execute_constrained_slsqp_pipeline` (float/solvers/sqp): SQP with a damped BFGS Hessian, primal-dual active-set quadratic subproblems, L1 merit line search; not the dual least squares solver of SLSQP; at most 8 variables, 4 equalities, 6 inequalities |
| LBFGS, simplex, interior point, least squares, global methods | not built | no function exists; the document rows stay open |

## series_approx (parts `series_approx_*`)

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| Bernoulli, Taylor tables, power sums, Lagrange and Newton interpolation, continued fractions, Chebyshev nodes, Aitken | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| splines, special functions, Remez minimax | done | float/special, float/numeric, `ser_execute_remez_aaa_approx_pipeline` (float/solvers/remez: Remez exchange to degree 24, monomial coefficients in the mapped variable) |
| Pade, AAA rational approximation, RBF, scattered data | not built | no function exists; the pipeline name keeps the document spelling but implements the Remez part |
