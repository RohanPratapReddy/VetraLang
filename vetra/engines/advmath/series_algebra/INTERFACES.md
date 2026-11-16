# advmath series_algebra: interfaces

Import `$import: $am::series_algebra::src::series_algebra;`. Entry: `sal_dispatch(method, variant, a, na, out, &nout)`; `sal_method_find(name)`. Rational values are num/den pairs.

| id | method | band | arguments -> output |
| :--- | :--- | :--- | :--- |
| 0 | series_expand | exact | [fn (0 exp, 1 sin, 2 cos, 3 geometric, 4 ln(1+x)), terms] -> coefficient pairs |
| 1 | series_sum | exact | [a num, a den, r num, r den, n] -> sum of a r^k, k < n |
| 2 | series_converges | exact | [r num, r den] -> [1 when |r| < 1] |
| 3 | sequence_closed_form | exact | [n, k, c1..ck, s0..s(k-1)] -> [s_n] |
| 4 | sequence_limit | exact | [np, nq, p..., q...] -> [kind, num, den] |
| 5 | approximate_function | exact | [n] -> Chebyshev T_n coefficients |
| 6 | apart | exact | [np, a, b, p...] -> [A num, A den, B num, B den] |
| 7 | together | exact | [p1, a, p2, b] -> [n0, n1, d0, d1, d2] |
| 8, 10 | factor, solve_equation | exact | [A, B, C] -> [kind, r1 num, r1 den, r2 num, r2 den] |
| 9 | expand | exact | [k, r1..rk] -> coefficients of prod (x - ri) |
| 11 | eigen_catalog_lookup | exact | 2x2 [a, b, c, d] -> eigenvalues as factor |
| 12 | matrix_identity | exact | [a, b, c, d] -> [det, trace, Cayley-Hamilton] |
| 13, 14 | approximate_pade, series_asymptotic | gated | |

Errors: E16031 series, E16041 sequences, E16051 partial fractions and algebra, E16111 approximation (base + kind).
