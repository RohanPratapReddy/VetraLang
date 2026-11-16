# numerics_float: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| scalar float64 functions listed in INTERFACES.md | done | series and reduction, no intrinsic beyond sqrt and fabs; smoke case fsc_smoke |
| float32 forms, complex float, fenv, nextafter and payload functions, special functions (bessel, legendre, zeta, expint), float distributions | blocked | remain stubs in numerics/surface; need generics or more work |
| ulp-level accuracy | subset | about 1e-14 relative; rigorous tests against a long precision oracle still to write |
| transforms (dft, fft, dct, dst, dht, wht, goertzel, ntt, prev_fast_len) | done | ftransform part; n up to 4096, O(n^2) for dft/dct/dst/dht; rest of the tr_ stubs (stft, wavelets, cwt, czt, multi dimensional, radon, hough) stay blocked: need generics or tensors |
| vectors (dot, hermitian, metric, cross, triple products, outer, project, MGS, householder, givens) | done | fvector part; get_blas_funcs, get_lapack_funcs, tiled gemm pipeline stay blocked (closures, async) |
| bit level, complex (pairs), special (zeta, expint, bessel j i k y, spherical), orthogonal polynomials, random helpers, narrow ops, fma (error free), fromfp | done | fscalar_more; fma is exact except rare double rounding; narrow ops round twice |
| real, short time, n dimensional, lapped, wavelet, chirp, projection transforms; idst; exact ntt convolution; fourier series; residue_s | done | ftransform_more, ftransform |
| fht, ifht, fhtoffset (FFTLog, complex gamma), residuez, prng entropy seeding fsm, pipelines | blocked | complex gamma and unit delay forms not built; fsm needs the machine directive |

Rigorous tests (tests/stdlib/math: fscalar_rigorous, fscalar_more_rigorous, ftransform_rigorous): scalar functions agree with the host libm to 1e-12 relative (erfc, lgamma, tgamma 1e-11), remainder and fmod are exact, nextafter treats both zeros as one. Known accuracy limit: num_cyl_bessel_j and num_cyl_bessel_i lose digits between x = 8 and the asymptotic switch (absolute error up to about 2e-9 at x = 20) because of power series cancellation; tests use 1e-8 there.
