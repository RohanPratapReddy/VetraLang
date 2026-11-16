# stats_basic: interfaces

Facade `../stats_basic.vtra`; import `$import: $sc::stats_basic;` (`--root sc=<vetra>/std/core/src`). Data are `&[int64]`; fractional results are reduced `num`/`den` pairs (`den > 0`); statuses are `int64` (0 success, positive `ERR_STATS_*`). Sums must stay below 2^62. Functions that need order sort the slice in place; `stats_mode` and `stats_multimode` keep input order.

| Part | Exports |
| :--- | :--- |
| `exact` | `stats_mean`, `stats_mean_exact`, `stats_fmean_exact` (weights), `stats_median_low/high/exact`, `stats_median_grouped_exact`, `stats_mode`, `stats_multimode`, `stats_pvariance_exact`, `stats_variance_exact`, `stats_pstdev_floor`, `stats_stdev_floor`, `stats_quantiles_exact` (numerators over `n`), `stats_covariance_exact`, `stats_linear_regression_exact`, `stats_isqrt`, `stats_sort`, `stats_gcd`, `stats_frac` |
| `gated` | kernel, quantile and correlation method constants; stubs for geometric/harmonic mean, correlation, kde, NormalDist |
| `errors` | `ERR_STATS_*` local values (band pending) |
| `floats` | `stats_fmean`, `stats_fmean_weighted`, `stats_geometric_mean` (float64 and int64 floor forms), `stats_harmonic_mean`, `stats_fpvariance/fvariance/fpstdev/fstdev`, `stats_fcorrelation`, `stats_kde`, `stats_kde_eval` (closure kernel), `stats_kernel_*`, `NormalDist`, `stats_normaldist_new/from_samples/pdf/cdf/variance`, `stats_fexp`, `stats_flog`, `stats_erf`. Level 8; results through `&float64`, status int64 |
`floats` also: `StatsRng` with `stats_rng_seed/uniform`, `stats_normaldist_inv_cdf/overlap/samples`, `stats_kde_random`; `gated` keeps only constants.
