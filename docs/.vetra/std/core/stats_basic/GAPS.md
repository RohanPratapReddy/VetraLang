# stats_basic: gaps

| Item | Status |
| :--- | :--- |
| mean, fmean (weighted, exact), median family, median_grouped (integer interval), mode, multimode | done over int64 |
| variance, pvariance, stdev, pstdev | done exact; stdev as integer floor only |
| quantiles, covariance, linear_regression | done exact |
| geometric_mean, harmonic_mean, fmean (weighted), pvariance, variance, pstdev, stdev, linear correlation | done over float64 (`floats`, level 8); exp and log by series, about 1e-12 relative |
| kde at a point with closure kernels (normal, rectangular, triangular, parabolic), NormalDist as a struct with new, from_samples, pdf, cdf | done; cdf uses the Maclaurin erf (accurate to about 1e-6 for |z| below 3.5, saturated beyond 5) |
| kde_random (normal, rectangular, triangular), NormalDist inv_cdf (bisection), overlap, samples with a xorshift generator `StatsRng` | done |
| all nine kde kernels (pdf, cdf, inverse cdf, kde, cumulative kde, kde_random), ranked (Spearman) correlation | done; erf by a positive series (about 1e-14) |
| generic `T: Real` over Rational and Decimal data | blocked: Rational and Decimal types; integer sums limited to 2^62 |

Rigorous tests needed later: Python doc examples, ties, overflow limits, both quantile methods with n of 10, degenerate regression.
