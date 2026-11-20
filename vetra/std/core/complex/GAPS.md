# complex: gaps

| Item | Status |
| :--- | :--- |
| layout, constructors, polar form, conjugate, arithmetic, comparisons, roots, powers, exp, log, trig, hyperbolic, inverses, sinc (doc 1, 3, 5.1, 6, 7, 11 comparisons, 4.1 zeros/ones/linspace/vander) | done over float64; accuracy about 1e-12 (series kernel) |
| integer complex (Gaussian) add, sub, mul, divmod, gcd | done over int64 |
| text format and parse | done |
| complex step derivative and central difference helpers | done (closure arguments) |
| generic `$cmplx($_dtype)` over other widths | float32 storage and int64 only; other widths blocked on a generic struct with `$_dtype` |
| `$operator` overloads and `$impl` / `$cls` composition | blocked: the compiler has no user operator declaration; `cx_op_*` functions are the hooks |
| multi-mode multiply/divide (matmul, kron, einsum), tensor storage (sections 1.3, 2), autograd, devices, decompositions, FFT, polynomials beyond polyval, deep learning layers, reductions beyond sum/prod/mean, indexing and reshaping (sections 2, 8 to 12) | stubs in `gated` |
| gamma, lgamma, digamma, erf, Bessel i0 on complex arguments | stub |
| random samplers, weight initializers | not built |
| fast math kernels (vectorised sin/cos/exp, hyper-dual numbers, jets, multicomplex) | not built; the kernel is scalar |

Rigorous tests needed later: branch cuts, signed zero, overflow near the magnitude limit, special values, accuracy against 1 ulp, all width variants.
