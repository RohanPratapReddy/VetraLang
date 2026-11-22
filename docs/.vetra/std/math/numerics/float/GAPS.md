# numerics_float: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| scalar float64 functions listed in INTERFACES.md | done | series and reduction, no intrinsic beyond sqrt and fabs; smoke case fsc_smoke |
| float32 forms, complex float values, fenv rounding modes, float distributions | not built | float32 and a complex value type are not built (float64 only; complex travels as re, im pairs); no stub remains; nextafter, payload and the special functions are built (fscalar_more) |
| ulp-level accuracy | subset | about 1e-14 relative; rigorous tests against a long precision oracle still to write |
| transforms (dft, fft, dct, dst, dht, wht, goertzel, ntt, prev_fast_len) | done | ftransform part; n up to 4096, O(n^2) for dft/dct/dst/dht; stft, wavelets, cwt, czt, multi dimensional, radon and hough are in ftransform_more |
| vectors (dot, hermitian, metric, cross, triple products, outer, project, MGS, householder, givens) | done | fvector part; get_blas_funcs, get_lapack_funcs, tiled gemm pipeline stay blocked (closures, async) |
| bit level, complex (pairs), special (zeta, expint, bessel j i k y, spherical), orthogonal polynomials, random helpers, narrow ops, fma (error free), fromfp | done | fscalar_more; fma is exact except rare double rounding; narrow ops round twice |
| real, short time, n dimensional, lapped, wavelet, chirp, projection transforms; idst; exact ntt convolution; fourier series; residue_s | done | ftransform_more, ftransform |
| fht, ifht, fhtoffset (FFTLog on a complex log gamma, hankel part), residuez (zdomain part, simple poles) | done | n a power of two up to 4096 and (mu + 1 +- q) / 2 > 0 for the Hankel transform; residuez rejects poles closer than tol and a pole at the origin |

Rigorous tests (tests/stdlib/math: fscalar_rigorous, fscalar_more_rigorous, ftransform_rigorous): scalar functions agree with the host libm to 1e-12 relative (erfc, lgamma, tgamma 1e-11), remainder and fmod are exact, nextafter treats both zeros as one. Integer-order num_cyl_bessel_j uses Miller backward recurrence for 3 < x <= 25 + nu^2/2 and meets 1e-12 relative (tests); non integer order still uses the power series, which loses digits for large x.
