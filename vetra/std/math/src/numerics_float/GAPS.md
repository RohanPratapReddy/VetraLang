# numerics_float: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| scalar float64 functions listed in INTERFACES.md | done | series and reduction, no intrinsic beyond sqrt and fabs; smoke case fsc_smoke |
| float32 forms, complex float, fenv, nextafter and payload functions, special functions (bessel, legendre, zeta, expint), float distributions | blocked | remain stubs in numerics/surface; need generics or more work |
| ulp-level accuracy | subset | about 1e-14 relative; rigorous tests against a long precision oracle still to write |
| transforms (dft, fft, dct, dst, dht, wht, goertzel, ntt, prev_fast_len) | done | ftransform part; n up to 4096, O(n^2) for dft/dct/dst/dht; rest of the tr_ stubs (stft, wavelets, cwt, czt, multi dimensional, radon, hough) stay blocked: need generics or tensors |
| vectors (dot, hermitian, metric, cross, triple products, outer, project, MGS, householder, givens) | done | fvector part; get_blas_funcs, get_lapack_funcs, tiled gemm pipeline stay blocked (closures, async) |
