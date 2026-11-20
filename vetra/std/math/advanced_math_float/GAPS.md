# advanced_math_float: gaps

## float (parts `float_*`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| gamma family, beta, erfcx, ndtri, log_ndtr, xlogy, exprel, comb_exact, faulhaber, bernoulli, legendre roots and gl weights | done | special part |
| finite differences, lattice heat step, q derivative, barycentric, richardson, wynn epsilon, sequency WHT, overlap add | done | numeric part |
| polygamma, inverse incomplete gamma and beta, dawson, faddeeva, elliptic, owens t, hermite, laguerre, jacobi roots, splines, pchip, krogh, remez, symbolic catalog entries (acat_*), sat, proofs, automata, coding | blocked | need series for each, generics for splines, or a computer algebra layer; the stubs stay |
| pipeline state machines (execute_*_pipeline, convergence fsm) | blocked | state machine directive, async |
| special_more, numeric_more, graph | done | polygamma, expn, erfi, dawsn, wofz (real axis), sici, spence, elliptic F E j and Carlson RF RD, gamma and beta inverses, owens t, lpmv, sph harm, krogh, pchip, natural splines, hermite laguerre jacobi nodes, dec grad div curl hodge cotan, symplectic, graph Fourier, KLT, swt, packets, big O, pid |
| dcalc_gosper_sum, dtr_qdht, dtr_fftlog, dtr_timescale_laplace, remez aaa pipeline | blocked | Gosper needs hypergeometric term algebra, qdht and fftlog Bessel zeros and complex gamma |

## symbolic (parts `symbolic_*`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| expression arena, parser, printer, evaluator, derivative | done | 2048 nodes, variables a..z |
| acat_*_text: derivative, gradient, jacobian, hessian, divergence, curl, integrate (rule based), integrate_definite, integrate_numeric, limit, sequence_limit, residue, contour_integral, series_expand, series_sum, approximate_function, expand, together, factor, apart, solve_equation | done | polynomial and rational degree below 16; integrate answers ADV_E_GATE when no rule applies (products of unlike factors, integration by parts) |
| ser_approximate_taylor_polynomial, dcalc_saddle_point_coeff | done | on expression text |
| acat_ode_*, acat_pde_*, acat_sequence_closed_form, acat_eigen_catalog_lookup, acat_matrix_identity, the transform rule entries | blocked | no ODE or PDE solver, no catalog data tables, rule entries are hosted by the transforms engine rules |
