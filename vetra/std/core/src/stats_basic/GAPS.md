# stats_basic: gaps

| Item | Status |
| :--- | :--- |
| mean, fmean (weighted, exact), median family, median_grouped (integer interval), mode, multimode | done over int64 |
| variance, pvariance, stdev, pstdev | done exact; stdev as integer floor only |
| quantiles, covariance, linear_regression | done exact |
| geometric_mean, harmonic_mean, correlation, kde, kde_random | blocked: f64, closures, random engines (stubs) |
| NormalDist class and arithmetic | blocked: f64, classes (stubs) |
| generic `T: Real`, Rational and Decimal data | blocked: generics and traits; sums limited to 2^62 |

Rigorous tests needed later: Python doc examples, ties, overflow limits, both quantile methods with n of 10, degenerate regression.
