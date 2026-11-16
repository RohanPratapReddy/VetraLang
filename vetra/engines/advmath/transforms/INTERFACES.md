# advmath transforms: interfaces

Import `$import: $am::transforms::src::transforms;`. Entry: `trn_dispatch(method, variant, a, na, out, &nout)`; `trn_method_find(name)`.

| id | method | band | arguments -> output |
| :--- | :--- | :--- | :--- |
| 0 | fourier_rule | exact | [pair 0, n, a] t^n e^(-a t) u(t) -> [coef, a, order] for coef / (a + jw)^order; a <= 0 is E16062 |
| 1 | inv_fourier_rule | exact | [coef num, coef den, a, order] -> [num, den, power, -a] |
| 2 | laplace_rule | exact | [0, n, a] t^n e^(a t) -> [n!, a, n + 1] (Re s > a) |
| 3 | inv_laplace_rule | exact | [coef num, coef den, a, order] -> [num, den, power, a] |
| 4 | z_rule | exact | [pair (0 a^n, 1 n a^n), _, a] -> [coef, a, order]; a = 0 is E16082 |
| 5 | inv_z_rule | exact | [coef num, coef den, a, order 1..2] -> same |
| 6 | hankel_rule | fixed | [a, k] Q32.32, e^(-a r) order zero -> a / (a^2 + k^2)^(3/2) |
| 7 | mellin_rule | exact | [s] e^(-x) -> (s - 1)! for 1 <= s <= 20 |
| 8-11 | inv_mellin, numeric transforms | gated | |

Errors: E16061 fourier, E16071 laplace, E16081 z, E16091 mellin, E16101 hankel (base + kind).
