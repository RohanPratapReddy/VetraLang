# advmath discrete: interfaces

Import `$import: $am::discrete::src::discrete;`. Entry: `dis_dispatch(method, variant, a, na, out, &nout)`; `dis_method_find(name)`; `dis_family(m)` (0 calculus, 1 math, 2 transformations).

| id | method | arguments -> output |
| :--- | :--- | :--- |
| 0 | finite_difference | [k, n, v...] -> k-th forward difference |
| 1 | sum_powers | [p (0..3), n] -> sum of i^p |
| 2 | falling_factorial | [n, k] |
| 3, 4 | ntt, inverse_ntt | [n (power of two <= 64), v...] modulo 998244353 |
| 5 | convolution | [na, nb, a..., b...] exact linear |
| 6 | walsh_hadamard | [n, v...] |
| 7 | haar_integer | [n, v...] -> sums then differences |
| 8 | mod_pow | [b, e, m] |
| 9 | extended_gcd | [a, b] -> [g, x, y] |
| 10 | is_prime | [n] |
| 11 | binomial | [n, k] checked |
| 12-21 | dft, fft, dtft, stft, discrete_laplace, hilbert_radon, graph_signal_transform, karhunen_loeve, variational_discrete, asymptotics_discrete | gated |

Errors: the common `ADV_E_*` status codes; gated entries answer `ADV_E_GATE`.
