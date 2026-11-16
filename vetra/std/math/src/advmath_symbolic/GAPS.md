# advmath_symbolic: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| expression arena, parser, printer, evaluator, derivative | done | 2048 nodes, variables a..z |
| acat_*_text: derivative, gradient, jacobian, hessian, divergence, curl, integrate (rule based), integrate_definite, integrate_numeric, limit, sequence_limit, residue, contour_integral, series_expand, series_sum, approximate_function, expand, together, factor, apart, solve_equation | done | polynomial and rational degree below 16; integrate answers ADV_E_GATE when no rule applies (products of unlike factors, integration by parts) |
| ser_approximate_taylor_polynomial, dcalc_saddle_point_coeff | done | on expression text |
| acat_ode_*, acat_pde_*, acat_sequence_closed_form, acat_eigen_catalog_lookup, acat_matrix_identity, the transform rule entries | blocked | no ODE or PDE solver, no catalog data tables, rule entries are hosted by the transforms engine rules |
