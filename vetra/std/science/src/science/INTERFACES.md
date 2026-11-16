# science module: interfaces and conventions

Facade `../science.vtra`, part `core`. Import `$import: $sm::science;` (compile with `--root sm=<vetra>/std/science/src`). Status is an `int64` (0 success, else the band number 12420..12439). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

scc_dim_mul/div/pow/eq/is_one, scc_const_mantissa, scc_const_exp10, scc_isqrt, scc_combine_quadrature, scc_solve_multiphysics (stub).
