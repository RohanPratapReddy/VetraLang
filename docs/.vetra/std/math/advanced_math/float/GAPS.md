# advanced_math_float: gaps

## float (parts `float_*`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| gamma family, beta, erfcx, ndtri, log_ndtr, xlogy, exprel, comb_exact, faulhaber, bernoulli, legendre roots and gl weights | done | special part |
| finite differences, lattice heat step, q derivative, barycentric, richardson, wynn epsilon, sequency WHT, overlap add | done | numeric part |
| polygamma, inverse incomplete gamma and beta, dawson, faddeeva, elliptic, owens t, hermite, laguerre, jacobi roots, splines, pchip, krogh, symbolic catalog entries (acat_*), sat, proofs, automata, coding | done | see the rows below; the gate stubs were removed |
| pipeline state machines (convergence fsm of the umbrella, DSP, transform engine, PRNG seeding) | done | pure transition functions in the level one surface parts (the machine directive is not available in the compiler this library builds with); execute_*_pipeline functions are in the solvers part below |
| special_more, numeric_more, graph | done | polygamma, expn, erfi, dawsn, wofz (real axis), sici, spence, elliptic F E j and Carlson RF RD, gamma and beta inverses, owens t, lpmv, sph harm, krogh, pchip, natural splines, hermite laguerre jacobi nodes, dec grad div curl hodge cotan, symplectic, graph Fourier, KLT, swt, packets, big O, pid |
| dcalc_gosper_sum, dtr_qdht, dtr_fftlog, dtr_timescale_laplace, remez pipeline | done | Gosper in base/discrete/calculus (exact rationals), qdht, fftlog, time scale Laplace in float/numeric/transforms, Remez in float/solvers; the AAA half of the pipeline name is not built |

## symbolic (parts `symbolic_*`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| expression arena, parser, printer, evaluator, derivative | done | 2048 nodes, variables a..z |
| acat_*_text: derivative, gradient, jacobian, hessian, divergence, curl, integrate (rule based), integrate_definite, integrate_numeric, limit, sequence_limit, residue, contour_integral, series_expand, series_sum, approximate_function, expand, together, factor, apart, solve_equation | done | polynomial and rational degree below 16; integrate answers ADV_E_GATE when no rule applies (products of unlike factors, integration by parts) |
| ser_approximate_taylor_polynomial, dcalc_saddle_point_coeff | done | on expression text |
| acat_ode_*, acat_pde_*, acat_sequence_closed_form, acat_eigen_catalog_lookup, acat_matrix_identity, the transform rule entries | done | rules part below |
| acat_residue_text | done | simple and multiple poles up to order six by Taylor series, additivity over sums and constant multiples |
| acat_apart_text | subset | distinct real roots of the denominator; repeated or complex roots answer ADV_E_GATE (no repeated-root or quadratic-factor terms yet) |
| acat_integrate_text | subset | rule based; an integrand without a rule answers ADV_E_GATE and the definite form then uses numeric quadrature |

## solvers (parts `solvers_*`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| `calc_execute_adaptive_gk_pipeline` | done | adaptive Gauss-Kronrod 21 on an expression, finite bounds, QUADPACK error scaling, 200 subintervals; no infinite bounds, no epsilon extrapolation |
| `comb_execute_nuts_hmc_posterior_pipeline` | done | dimension 1 to 8, symbolic gradient, 10 doublings at most; the chain is fixed by the seed |
| `deq_execute_stiff_imex_pde_pipeline` | done | Dirichlet reaction diffusion, up to 512 interior points, the reaction is an expression of one variable |
| `geo_execute_helmholtz_hodge_pipeline` | done | periodic cube, n a power of two from 2 to 16; Nyquist wave numbers are zeroed |
| `root_execute_constrained_slsqp_pipeline` | done | SQP, not the dual least squares solver of SLSQP; limits in the part header |
| `ser_execute_remez_aaa_approx_pipeline` | subset | the Remez exchange only (degree up to 24); AAA rational approximation is not built |
| `ctl_execute_sampled_control_pipeline` | done | first order nominal plant, one input; state held by the caller |
| function arguments | blocked | the documents pass closures (`Fn[float64(float64)]`); the language has no closures, so every function slot is expression text of the symbolic arena (docs/std/language-feature-requests.md) |

## rules (parts `rules_*`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| `acat_ode_classify`, `acat_ode_solve_symbolic` | subset | first order classes by structure; closed form only for constant coefficient linear homogeneous equations |
| `acat_pde_classify`, `acat_pde_solve_separable` | subset | second order classification; separation of variables for the heat, wave and rectangle Laplace problems with zero ends |
| `acat_sequence_closed_form` | subset | constant coefficient linear recurrences without a zero characteristic root |
| `acat_eigen_catalog_lookup`, `acat_matrix_identity` | subset | six eigenvalue families, five identities, order at most 6 |
| `acat_fourier_rule`, `acat_inv_fourier_rule`, `acat_laplace_rule`, `acat_inv_laplace_rule`, `acat_z_rule`, `acat_inv_z_rule`, `acat_hankel_rule`, `acat_mellin_rule` | subset | closed form pair tables at real arguments with their regions of convergence; complex arguments and the rule tree engines of the documents are not built |
