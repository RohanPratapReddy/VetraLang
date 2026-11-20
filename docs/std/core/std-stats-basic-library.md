# BASIC STATISTICS LIBRARY ($std::stats_basic)

- **NOTE**: Covers Python `statistics` (public constants, functions, classes only). Pure `COMPUTE`. Every function is generic over `T: Real` and runs on `f64` only when the float gate of `std-numerics-library.md` is open; the integer/`Rational` forms (`*_exact`) are always available and are exact.
- **NOTE**: Snake_case, no digits/hyphens in identifiers.

## 1. Purpose and dependencies

Averages, spread, quantiles, correlation, regression, kernel density and a normal distribution class. Depends on `std-numerics-library.md` (`Rational`, `Complex`, random engines for `kde_random` and `samples`), `std-math-library.md` (`sqrt`, `exp`, `erf`, integer helpers), `std-algorithms-library.md` (sort, select), `std-iterators-and-algorithms-library.md`, `std-collections-library.md` (`Counter`-style tally for `mode`).

## 2. Python-to-Vetra mapping

Data parameters are `Iterable[T]`; empty input returns `ERR_STATS_EMPTY`, never a panic.

### 2.1 Functions

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `mean(data)` | `mean[T: Real](Iterable[T] data) -> Result[T, StatsError]` | exact summation (compensated/`Rational`) |
| `fmean(data, weights)` | `fmean(Iterable[f64] data, Option[Iterable[f64]] weights) -> Result[f64, StatsError]` | float gate; `ERR_STATS_WEIGHT_MISMATCH` |
| `geometric_mean(data)` | `geometric_mean(Iterable[f64] data) -> Result[f64, StatsError]` | non-positive input: `ERR_STATS_DOMAIN` |
| `harmonic_mean(data, weights)` | `harmonic_mean(Iterable[f64] data, Option[Iterable[f64]] weights) -> Result[f64, StatsError]` | negative: `ERR_STATS_DOMAIN`; zero gives 0 |
| `median(data)` | `median[T: Real](Iterable[T] data) -> Result[T, StatsError]` | mean of two middles when even |
| `median_low(data)` `median_high(data)` | `median_low[T: Ord](...) -> Result[T, StatsError]`; `median_high` | no averaging; any ordered type |
| `median_grouped(data, interval)` | `median_grouped(Iterable[f64] data, f64 interval <- 1.0) -> Result[f64, StatsError]` | interpolated, as Python |
| `mode(data)` | `mode[T: Hash + Eq](Iterable[T] data) -> Result[T, StatsError]` | first of the most common |
| `multimode(data)` | `multimode[T: Hash + Eq](Iterable[T] data) -> $list[T]` | empty input gives empty list; first-seen order |
| `pstdev(data, mu)` `stdev(data, xbar)` | `pstdev[T: Real](Iterable[T] data, Option[T] mu) -> Result[f64, StatsError]`; `stdev(..., Option[T] xbar)` | `stdev` needs at least two points: `ERR_STATS_TOO_FEW` |
| `pvariance(data, mu)` `variance(data, xbar)` | `pvariance[T: Real](...) -> Result[T, StatsError]`; `variance` | exact for integers and `Rational` |
| `quantiles(data, n, method)` | `quantiles(Iterable[f64] data, uint32 n <- 4u, QuantileMethod method <- Exclusive) -> Result[$list[f64], StatsError]` | `QuantileMethod` is `Exclusive` or `Inclusive`; `n < 1`: `ERR_STATS_BAD_PARAM` |
| `correlation(x, y, method)` | `correlation(Iterable[f64] x, Iterable[f64] y, CorrelationMethod method <- Linear) -> Result[f64, StatsError]` | `Linear` or `Ranked` (Spearman); constant input: `ERR_STATS_DEGENERATE` |
| `covariance(x, y)` | `covariance(Iterable[f64] x, Iterable[f64] y) -> Result[f64, StatsError]` | sample covariance |
| `linear_regression(x, y, proportional)` | `linear_regression(Iterable[f64] x, Iterable[f64] y, bool proportional <- false) -> Result[LinearRegression, StatsError]` | |
| `kde(data, h, kernel, cumulative)` | `kde(Iterable[f64] data, f64 h, KdeKernel kernel <- Normal, bool cumulative <- false) -> Result[Fn[(f64) -> f64], StatsError]` | returns a closure over a copy of the data |
| `kde_random(data, h, kernel, seed)` | `kde_random[Gen](Iterable[f64] data, f64 h, KdeKernel kernel, &mut Gen rng) -> Result[Fn[() -> f64], StatsError]` | |
| exact variants | `mean_exact`, `variance_exact`, `pvariance_exact`, `median_exact` over `Rational` | Vetra addition, no float gate |

`KdeKernel`: `Normal` (alias `Gauss`), `Logistic`, `Sigmoid`, `Rectangular` (alias `Uniform`), `Triangular`, `Parabolic` (alias `Epanechnikov`), `Quartic` (alias `Biweight`), `Triweight`, `Cosine`.

### 2.2 Classes

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `StatisticsError` | `StatsError` band (section 3) | subclass of value error in Python; here a band |
| `LinearRegression` (named tuple `slope`, `intercept`) | `$struct: "LinearRegression" { f64 slope; f64 intercept; }` | |
| `NormalDist(mu, sigma)` | `$class: "NormalDist" { $field: f64 mean_value; $field: f64 stdev_value; $fn:"new"(f64 mu, f64 sigma) -> Result[NormalDist, StatsError]; }` | negative sigma: `ERR_STATS_BAD_PARAM` |
| `NormalDist.mean` `.median` `.mode` `.stdev` `.variance` (properties) | `$method:"mean"() -> f64`, `median`, `mode`, `stdev`, `variance` | |
| `NormalDist.from_samples(data)` | `$fn:"from_samples"(Iterable[f64] data) -> Result[NormalDist, StatsError]` | |
| `NormalDist.samples(n, seed)` | `$method:"samples"[Gen](uint64 n, &mut Gen rng) -> $list[f64]` | |
| `NormalDist.pdf(x)` `.cdf(x)` `.inv_cdf(p)` | `$method:"pdf"(f64 x) -> f64`; `cdf`; `inv_cdf(f64 p) -> Result[f64, StatsError]` | `p` outside (0,1): `ERR_STATS_BAD_PARAM`; `inv_cdf` Wichura AS241 |
| `NormalDist.overlap(other)` | `$method:"overlap"(&NormalDist o) -> f64` | |
| `NormalDist.quantiles(n)` | `$method:"quantiles"(uint32 n <- 4u) -> $list[f64]` | |
| `NormalDist.zscore(x)` | `$method:"zscore"(f64 x) -> Result[f64, StatsError]` | zero sigma: `ERR_STATS_DEGENERATE` |
| `+ - * /` with number or `NormalDist` | `add sub mul div` as `$method` returning `Result[NormalDist, StatsError]` (number operand shifts/scales; two distributions add independent variances); unary `neg`, `pos`, equality, hash | |

`statistics` has no public variables.

## 3. Error band

Band `StatsError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_STATS_EMPTY` | no data points |
| `ERR_STATS_TOO_FEW` | fewer points than the estimator needs |
| `ERR_STATS_DOMAIN` | value outside domain (non-positive geometric mean, negative harmonic mean) |
| `ERR_STATS_BAD_PARAM` | bad `n`, `h`, sigma or probability |
| `ERR_STATS_WEIGHT_MISMATCH` | weights length differs or sum is zero |
| `ERR_STATS_DEGENERATE` | zero variance where a ratio is required |
| `ERR_STATS_LENGTH_MISMATCH` | `x` and `y` lengths differ |

## 4. Decisions

| Item | Decision |
| :--- | :--- |
| float use | all float entry points behind the float gate; exact `Rational` variants provided meanwhile |
| `Decimal`/`Fraction` data | accepted through the `Real` trait |
| NaN input | rejected for order statistics (`ERR_STATS_DOMAIN`), propagated for sums |
| numeric type of `mean` for ints | `f64` result under the gate, `Rational` result via `mean_exact` |

## 5. Examples

```vetra
assert_eq(median_low([1, 3, 5, 7]).unwrap(), 3);
$var: NormalDist nd <- NormalDist::new(0.0, 1.0)?;
assert_close(nd.cdf(0.0), 0.5, 1e-12);
$var: LinearRegression r <- linear_regression([1.0, 2.0, 3.0], [2.0, 4.0, 6.0], false)?;
```

## 6. Tests

1. Known-answer means (`mean`, `fmean`, `geometric_mean`, `harmonic_mean`) and weights.
2. `median` family on odd/even sizes; `median_grouped` Python examples.
3. `mode`/`multimode` ties and empty input.
4. `variance`/`stdev` family: exact for ints, errors for one point.
5. `quantiles` both methods with `n` 4 and 10.
6. `correlation` linear and ranked, `covariance`, `linear_regression` with `proportional`.
7. `NormalDist` pdf/cdf/inv_cdf round trip, arithmetic, `overlap`, `zscore`.
8. `kde` integrates to about one; `kde_random` reproducible with a fixed seed.
