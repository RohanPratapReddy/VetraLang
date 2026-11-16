# ADVMATH PACKAGE MEMBER: PERMUTATIONS, COMBINATIONS & PROBABILITY THEORY ($std::advmath::combinatorics_prob)

- **NOTE**: Member #7 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::combinatorics_prob` (complete **`scipy.stats`** parity) and `$std::advmath::cluster` (complete **`scipy.cluster`** `vq` & `hierarchy` parity), pairing directly with `<random>` PRNG hardware engines in [`$std::numerics`](std-numerics-library.md) and [`$std::linalg::random`](std-matrix-tensor-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model)**: counting, density/CDF/quantile evaluation, descriptive statistics and closed-form tests are pure computation: **COMPUTE** (no `$handle`, never blocks). Long-running or data-parallel operations (`sample_mcmc_nuts`, `bootstrap`, `permutation_test`, `monte_carlo_test`, `fit` by numerical MLE, `kmeans`, `linkage`, `GaussianMixtureKernel` EM loops, `iter_*` over more than `2^20` items) have an `_async` form returning `$handle[Result[T, CombinatoricsProbError]]`; completion arrives through `$intr`/`$intr_cycle` and is cancellable through a `CancelToken`. Nothing in this document is a SYNC-GATE.

## Table of Contents

1. Enumerative & Algorithmic Combinatorics (1.1 table, 1.2 exact-range limits, 1.3 checked family, 1.4 iteration & ranking)
2. Probability Calculus, Distributions & Markov Chains (2.1 axioms/information, 2.2 distributions + moment table, 2.3 conjugate updates, 2.4 Markov chains, 2A scipy.stats / scipy.cluster parity, 2B distribution catalog, 2C sampling algorithms)
3. Hamiltonian Monte Carlo, Copulas & Hypothesis Tests
4. Bayesian & MCMC Sampling Pipeline (`$stmac`)
5. Errors, Copulas, HMM, Edge Cases, Execution Classes, Tests, Benchmarks & Migration

---

# 1. ENUMERATIVE & ALGORITHMIC COMBINATORICS (`Combinatorics`)

## 1.1 Primitive table

| Combinatorial Primitive | Mathematical Definition | Capabilities & Overflow/Modulo Safety |
| :--- | :--- | :--- |
| **`factorial` / `double_factorial` / `derangements`** | $n!$, $n!!$, $!n = n!\sum_{k=0}^n \frac{(-1)^k}{k!}$ | Exact `u128` up to $34!$, log-space `lgamma(n+1)`, zero-fixed-point derangement count |
| **Permutations (`permutations_count`, `iter_permutations`)** | $P(n, k) = \frac{n!}{(n-k)!}$; Multiset $\frac{n!}{\prod k_i!}$; Circular $(n-1)!$ | Overflow-safe multiplicative product, lexicographic rank/unrank, lazy **Heap** & **Steinhaus–Johnson–Trotter** iterators |
| **Combinations (`combinations_count`, `iter_combinations`)** | $C(n, k) = \binom{n}{k}$; With-rep **Stars-and-Bars** $\binom{n+k-1}{k}$; Multinomial | Symmetry $k \leftarrow \min(k, n-k)$, exact `u128`, modular **Lucas Theorem mod prime $p$** (`comb_mod_prime`) |
| **Special Counting Numbers** | Stirling 1st $s(n,k)$ & 2nd $S(n,k)$, Bell $B_n$, Catalan $C_n = \frac{1}{n+1}\binom{2n}{n}$, Partitions $p(n)$ | Pascal triangle DP, Euler pentagonal theorem for $p(n)$, Inclusion–Exclusion & Burnside orbit counting |

```vetra
$cls: "Combinatorics" {
    $mtd: "factorial_exact"(u64 n) -> u128;
    $mtd: "double_factorial"(u64 n) -> u128;
    $mtd: "derangements"(u64 n) -> u128;
    $mtd: "falling_pochhammer"(float64 x, u32 k) -> float64;
    $mtd: "rising_pochhammer"(float64 x, u32 k) -> float64;
    $mtd: "permutations_count"(u64 n, u64 k) -> u128;
    $mtd: "multiset_permutations_count"(&$arr[u64] group_counts_ki) -> u128;
    $mtd: "circular_permutations_count"(u64 n, bool reflection_symmetric <- false) -> u128;
    $mtd: "combinations_count"(u64 n, u64 k) -> u128;
    $mtd: "combinations_with_rep_count"(u64 n, u64 k) -> u128; # Stars-and-bars C(n+k-1, k)
    $mtd: "multinomial_coeff"(&$arr[u64] ks) -> u128;
    $mtd: "comb_mod_prime"(u64 n, u64 k, u64 prime_p) -> u64; # Lucas Theorem!
    $mtd: "stirling_first"(u32 n, u32 k, bool signed_kind <- false) -> i128;
    $mtd: "stirling_second"(u32 n, u32 k) -> u128;
    $mtd: "bell_number"(u32 n) -> u128;
    $mtd: "catalan_number"(u32 n) -> u128;
    $mtd: "integer_partitions_count"(u32 n) -> u128;
    $mtd: "next_permutation"[T]($mut $arr[T] seq) -> bool;
    $mtd: "nth_permutation"[T](&$arr[T] sorted_items, u128 lex_rank) -> $arr[T];
    $mtd: "iter_permutations"[T](&$arr[T] items, u64 r) -> $iter[$arr[T]];
    $mtd: "iter_combinations"[T](&$arr[T] items, u64 r, bool with_replacement <- false) -> $iter[$arr[T]];
}
```

---

## 1.2 Exact-range limits (`u128` / `i128`) — verified table

Every counting function is exact in `u128` (`i128` for signed Stirling numbers) inside the ranges below and returns `Err(ERR_COMBINATORICS_PROB_FACTORIAL_OVERFLOW_U128)` from its `*_checked` form beyond them (the plain forms panic under `$dev` and wrap-check under `$release` like all unchecked arithmetic of the language; use `*_checked` or `lgamma`-based `log_*` forms for larger arguments). The limits are exact boundaries: the first excluded argument is the first whose value is `>= 2^128 = 3.4028e38`.

| Function | Largest exact argument | Value at the limit / first overflow |
| :--- | :-: | :--- |
| `factorial_exact(n)` | `n = 34` | `34! = 295232799039604140847618609643520000000`; `35! = 1.03e40` |
| `double_factorial(n)` | `n = 56` | `57!! = 495179769008019818390136611716089140625` is `2^128.54` |
| `derangements(n)` | `n = 34` | `!34 = n!/e` rounded, `1.086e38`; `!35 = 3.8e39` |
| `catalan_number(n)` | `n = 69` | `C_70` overflows |
| `bell_number(n)` | `n = 42` | `B_42 = 35742549198872617291353508656626642567`; `B_43` overflows |
| `integer_partitions_count(n)` | `n = 1458` | `p(1458) = 336988065393447621514574974879775699372`; `p(1459)` overflows |
| `stirling_second(n, k)` | `n = 43` for every `k` | the maximum over `k` of `S(44, k)` overflows |
| `combinations_count(n, k)` | every `k` for `n <= 131`; `C(132, 66)` is the first central binomial `>= 2^128` | beyond `n = 131` the answer depends on `k`; use `combinations_checked` |
| `permutations_count(n, k)` | `n!/(n-k)!` while the running product `< 2^128` | `P(34, 34) = 34!` |
| `multinomial_coeff(ks)` | while `(sum ks)! / prod ks_i!` fits | computed as a product of binomials `C(k_1+...+k_j, k_j)` so intermediates never exceed the result |
| `stirling_first(n, k, signed)` | `|s(n, k)|` fits `i128` | `|s(n,k)| <= n!`, hence always for `n <= 34`; larger `n` depends on `k` |

Reference values used by the tests of 5.2: `factorial_exact(20) = 2432902008176640000`, `double_factorial(7) = 105`, `derangements(5) = 44`, `combinations_count(52, 5) = 2598960`, `combinations_with_rep_count(5, 3) = 35` (`= C(7, 3)`), `multinomial_coeff([3, 2, 1]) = 60`, `catalan_number(10) = 16796`, `bell_number(5) = 52`, `stirling_second(5, 3) = 25`, `stirling_first(5, 2, false) = 50`, `integer_partitions_count(10) = 42`, `circular_permutations_count(5, false) = 24`, `circular_permutations_count(5, true) = 12` (reflection halves it for `n >= 3`), `comb_mod_prime(1000, 500, 13)` by Lucas (digits `1000 = 5*169 + 11*13 + 12` base 13 is `(5, 11, 12)`, `500 = 2*169 + 12*13 + 6` is `(2, 12, 6)`; since the middle digit `k_1 = 12 > n_1 = 11` one factor `C(11, 12) = 0`, so the result is `0`).

## 1.3 Checked and logarithmic families

```vetra
$cls: "CombinatoricsChecked" {
    $mtd: "factorial_checked"(u64 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "double_factorial_checked"(u64 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "derangements_checked"(u64 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "permutations_checked"(u64 n, u64 k) -> Result[u128, CombinatoricsProbError];          # k > n -> Ok(0)
    $mtd: "combinations_checked"(u64 n, u64 k) -> Result[u128, CombinatoricsProbError];          # k > n -> Ok(0)
    $mtd: "multinomial_checked"(&$arr[u64] ks) -> Result[u128, CombinatoricsProbError];
    $mtd: "catalan_checked"(u32 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "bell_checked"(u32 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "partitions_checked"(u32 n) -> Result[u128, CombinatoricsProbError];
    $mtd: "log_factorial"(u64 n) -> float64;                   # lgamma(n+1); exact table for n <= 170, Stirling series with Bernoulli corrections above (<= 1 ulp)
    $mtd: "log_combinations"(u64 n, u64 k) -> float64;         # lgamma(n+1) - lgamma(k+1) - lgamma(n-k+1) without cancellation (uses log1p for k << n)
    $mtd: "nth_combination"(u64 n, u64 k, u128 lex_rank) -> Result[$arr[u64], CombinatoricsProbError];   # lexicographic unranking via the combinatorial number system
    $mtd: "rank_combination"(u64 n, &$arr[u64] sorted_subset) -> Result[u128, CombinatoricsProbError];
    $mtd: "rank_permutation"[T](&$arr[T] sorted_items, &$arr[T] perm) -> Result[u128, CombinatoricsProbError];   # Lehmer code, O(n log n) with a Fenwick tree
    $mtd: "integer_partitions_iter"(u32 n) -> $iter[$arr[u32]];                 # lexicographically decreasing, Kelleher-Cordova ascending-composition algorithm, O(1) amortised per partition
    $mtd: "set_partitions_iter"(u32 n) -> $iter[$arr[u32]];                      # restricted-growth strings, Bell(n) items
    $mtd: "gray_code"(u64 i) -> u64;                                             # i ^ (i >> 1)
    $mtd: "burnside_orbit_count"(&$arr[u128] fixed_point_counts, u128 group_order) -> Result[u128, CombinatoricsProbError];   # (1/|G|) sum fix(g), exact division check
    $mtd: "inclusion_exclusion"(u32 n_sets, Fn[i128(u64)] intersection_size) -> i128;     # over all non-empty subset masks, n_sets <= 40
}
```

## 1.4 Iteration, ranking and execution class

`next_permutation` is Narayana's algorithm (the C++ `std::next_permutation` contract: rearranges to the lexicographically next permutation and returns `false`, leaving the sequence sorted ascending, when none exists). `iter_permutations(items, r)` yields `r`-permutations in lexicographic index order (`itertools.permutations` order); `iter_combinations` yields `itertools.combinations` / `combinations_with_replacement` order. The Heap and Steinhaus–Johnson–Trotter generators yield adjacent-transposition order and are selected by `PermutationOrder::{Lexicographic, Heap, SteinhausJohnsonTrotter, MinimalChange}` through `iter_permutations_ordered`. All generators are lazy `$iter[...]` (generators use `$yld`), allocate `O(r)` scratch, and are COMPUTE; to feed a `$worker_pool`, split the lexicographic rank space `[0, n!)` into chunks with `nth_permutation(rank)`.

# 2. PROBABILITY CALCULUS, BAYESIAN INFERENCE, DISTRIBUTIONS & MARKOV CHAINS (`ProbabilitySuite`)

## 2.1 Probability Axioms, Information Theory & Concentration Bounds
- **Bayes & Conditional Probability**: Exact Bayes' rule $P(A|B) = \frac{P(B|A)P(A)}{\sum_i P(B|A_i)P(A_i)}$, Conjugate Bayesian updaters (`Beta–Binomial`, `Gamma–Poisson`, `Dirichlet–Multinomial`, `Normal–Normal`), Conditional Independence checkers, Law of Total Probability.
- **Information & Distance Metrics**: Shannon Entropy $H(X)$, Joint/Conditional Entropy, Mutual Information $I(X;Y)$, **Kullback–Leibler Divergence** $D_{\text{KL}}(P \| Q)$, **Jensen–Shannon Distance**, and Bhattacharyya / Total Variation distance.
- **Probability Concentration Inequalities**: Exact analytical tail bounds via **Markov**, **Chebyshev**, **Chernoff**, and **Hoeffding** inequalities, plus Law of Large Numbers (LLN) & Berry–Esseen Central Limit Theorem (CLT) error bounds!

Exact formulas used by `ProbabilitySuite` (all COMPUTE, `float64`):

| Method | Definition | Edge behaviour |
| :--- | :--- | :--- |
| `conditional_prob(p_ab, p_b)` | `P(A given B) = P(A and B) / P(B)` | `p_b == 0` -> `NaN`; `p_ab > p_b` or any argument outside `[0,1]` -> `ERR_COMBINATORICS_PROB_NEGATIVE_PROBABILITY_OR_UNNORMALIZED` (checked form `conditional_prob_checked`) |
| `shannon_entropy(probs, base)` | `-sum p_i log_base p_i`, terms with `p_i == 0` contribute `0` | probs must sum to `1 +- 1e-9`; `H([0.5, 0.25, 0.25]) = 1.5` bits |
| `kl_divergence(P, Q)` | `sum P_i log(P_i / Q_i)` in nats | `P_i > 0, Q_i == 0` -> `+Inf`; asymmetric; `>= 0` (Gibbs); computed as `sum P_i (log P_i - log Q_i)` with `xlogy` to avoid `0 * -Inf` |
| `jensen_shannon_distance(P, Q, base)` | `sqrt(( KL(P, M) + KL(Q, M) ) / 2)`, `M = (P + Q) / 2` | symmetric, finite for disjoint supports, `<= sqrt(log 2)` nats (`<= 1` in base 2); it is a metric |
| `chebyshev_tail_bound(k)` | `P(abs(X - mu) >= k sigma) <= 1 / k^2` | returns `1.0` for `k <= 1` (vacuous), `0.25` at `k = 2` |
| `hoeffding_bound(n, eps, range)` | two-sided `P(abs(mean - E mean) >= eps) <= 2 exp(-2 n eps^2 / range^2)`, clipped to `<= 1` | `n = 0` -> `1.0`; `eps <= 0` -> `ERR_COMBINATORICS_PROB_INVALID_PARAMETER` in the checked form; `hoeffding_bound(100, 0.1, 1.0) = 0.2707` |
| `markov_bound(mean, a)` | `P(X >= a) <= mean / a` for `X >= 0` | `a <= 0` -> `ERR_COMBINATORICS_PROB_INVALID_PARAMETER` |
| `chernoff_bound_binomial(n, p, delta)` | upper tail `P(X >= (1+delta) n p) <= exp(-delta^2 n p / (2 + delta))`; lower tail `P(X <= (1-delta) n p) <= exp(-delta^2 n p / 2)` | `delta` in `(0, 1]` for the lower tail |
| `mutual_information(joint)` | `sum_{x,y} p(x,y) log( p(x,y) / (p(x) p(y)) )` | `>= 0`, `= 0` iff independent |
| `berry_esseen_bound(rho3, sigma, n)` | `sup_x abs(F_n(x) - Phi(x)) <= C rho3 / (sigma^3 sqrt(n))` with `C = 0.4748` (Shevtsova 2011) | `rho3 = E abs(X - mu)^3` |


## 2.2 Analytical Discrete & Continuous Distributions (`Distribution`)
Every distribution implements a uniform interface exposing exact analytical `pmf`/`pdf`, `log_pmf`/`log_pdf`, cumulative `cdf`, survival `sf` ($1 - F(x)$ without cancellation), inverse quantile `ppf`, moment-generating `mgf`, characteristic `cf`, analytical `mean`/`variance`/`skewness`/`kurtosis`/`entropy`, MLE fitting (`fit_mle`), and PRNG sampling bound to `$std::numerics::random`:
- **Discrete**: `BernoulliDist(p)`, `BinomialDist(n, p)`, `MultinomialDist(n, probs)`, `PoissonDist(lambda)`, `GeometricDist(p)`, `NegativeBinomialDist(r, p)`, `HypergeometricDist(N, K, n)`, `DiscreteUniformDist(a, b)`, `ZipfDist(s)`, `CategoricalDist(probs)`.
- **Continuous**: `UniformDist(a, b)`, `NormalDist(mu, sigma)`, `MultivariateNormalDist(mu_vec, cov_mat)`, `LogNormalDist(mu, sigma)`, `ExponentialDist(rate)`, `GammaDist(alpha, beta)`, `BetaDist(alpha, beta)`, `ChiSquaredDist(df)`, `StudentTDist(df)`, `SnedecorFDist(d1, d2)`, `WeibullDist(k, scale)`, `CauchyDist(x0, gamma)`, `LaplaceDist(mu, b)`, `ParetoDist(xm, alpha)`, `RayleighDist(sigma)`, `DirichletDist(alphas)`, `VonMisesDist(mu, kappa)`.

Parameter domains and closed-form moments (the contract every `Distribution` implementation must satisfy; undefined moments return `NaN`, never an error; invalid parameters are rejected by the constructor with `ERR_COMBINATORICS_PROB_INVALID_PARAMETER`):

| Distribution (parameters) | Support | Mean | Variance | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `BernoulliDist(p)`, `p` in `[0,1]` | `{0,1}` | `p` | `p(1-p)` | `entropy = -p log p - (1-p) log(1-p)` |
| `BinomialDist(n, p)` | `0..n` | `n p` | `n p (1-p)` | `pmf` via saddle-point (Loader) for `n > 1000`, no overflow |
| `PoissonDist(lambda)`, `lambda >= 0` | `0..inf` | `lambda` | `lambda` | `pmf(k) = exp(k ln lambda - lambda - lgamma(k+1))` |
| `GeometricDist(p)`, `p` in `(0,1]` | `1,2,...` (trials to first success) | `1/p` | `(1-p)/p^2` | `scipy.stats.geom` convention |
| `NegativeBinomialDist(r, p)`, `r > 0` | `0..inf` (failures before `r`-th success) | `r(1-p)/p` | `r(1-p)/p^2` | real-valued `r` allowed |
| `HypergeometricDist(N, K, n)` | `max(0, n+K-N)..min(n, K)` | `n K / N` | `n (K/N)(1-K/N)(N-n)/(N-1)` | `N, K, n` integers, `K, n <= N` |
| `DiscreteUniformDist(a, b)` | `a..b` | `(a+b)/2` | `((b-a+1)^2 - 1)/12` | |
| `ZipfDist(s)`, `s > 1` | `1,2,...` | `zeta(s-1)/zeta(s)` for `s > 2` else `NaN` | `zeta(s-2)/zeta(s) - mean^2` for `s > 3` else `NaN` | `scipy.stats.zipf` |
| `UniformDist(a, b)` | `[a, b]` | `(a+b)/2` | `(b-a)^2 / 12` | |
| `NormalDist(mu, sigma)`, `sigma > 0` | `R` | `mu` | `sigma^2` | `entropy = 0.5 ln(2 pi e sigma^2)`; `ppf` by Wichura AS241 (relative error `< 1e-16`) |
| `LogNormalDist(mu, sigma)` | `(0, inf)` | `exp(mu + sigma^2/2)` | `(exp(sigma^2) - 1) exp(2 mu + sigma^2)` | |
| `ExponentialDist(rate)` | `[0, inf)` | `1/rate` | `1/rate^2` | memoryless; `sf = exp(-rate x)` |
| `GammaDist(alpha, beta)` (shape, **rate**) | `(0, inf)` | `alpha/beta` | `alpha/beta^2` | `cdf` = regularised lower incomplete gamma `P(alpha, beta x)` |
| `BetaDist(alpha, beta)` | `[0, 1]` | `alpha/(alpha+beta)` | `alpha beta / ((alpha+beta)^2 (alpha+beta+1))` | `cdf` = regularised incomplete beta `I_x(alpha, beta)` |
| `ChiSquaredDist(df)` | `[0, inf)` | `df` | `2 df` | `= GammaDist(df/2, 1/2)` |
| `StudentTDist(df)` | `R` | `0` for `df > 1` else `NaN` | `df/(df-2)` for `df > 2`, `+Inf` for `1 < df <= 2`, else `NaN` | heavy tails; `cdf` via `I_x(df/2, 1/2)` |
| `SnedecorFDist(d1, d2)` | `[0, inf)` | `d2/(d2-2)` for `d2 > 2` | `2 d2^2 (d1+d2-2) / (d1 (d2-2)^2 (d2-4))` for `d2 > 4` | |
| `WeibullDist(k, scale)` | `[0, inf)` | `scale Gamma(1+1/k)` | `scale^2 (Gamma(1+2/k) - Gamma(1+1/k)^2)` | |
| `CauchyDist(x0, gamma)` | `R` | undefined (`NaN`) | undefined (`NaN`) | `median = x0`; moments and `mgf` do not exist, `cf = exp(i x0 t - gamma abs(t))` |
| `LaplaceDist(mu, b)` | `R` | `mu` | `2 b^2` | |
| `ParetoDist(xm, alpha)` | `[xm, inf)` | `alpha xm/(alpha-1)` for `alpha > 1` | `xm^2 alpha / ((alpha-1)^2 (alpha-2))` for `alpha > 2` | |
| `RayleighDist(sigma)` | `[0, inf)` | `sigma sqrt(pi/2)` | `(4 - pi) sigma^2 / 2` | |
| `VonMisesDist(mu, kappa)` | circle `[-pi, pi)` | circular mean `mu` | circular variance `1 - I1(kappa)/I0(kappa)` | |
| `DirichletDist(alphas)` | simplex | `alpha_i / alpha_0` | `alpha_i (alpha_0 - alpha_i) / (alpha_0^2 (alpha_0 + 1))` | |

`pdf`/`pmf` are evaluated in log space (`log_pdf`, `log_pmf`) and exponentiated last, so no intermediate overflows; `sf(x)` is computed directly (e.g. `0.5 * erfc(x / sqrt(2))` for the normal), never as `1 - cdf(x)`; `ppf(q)` for `q` outside `[0,1]` returns `NaN`, `ppf(0)`/`ppf(1)` return the support endpoints; `cdf` at a point outside the support is `0` or `1`; `log_pdf` outside the support is `-Inf`. `fit_mle` uses the closed form when one exists (normal: sample mean and `1/n` variance; exponential: `1/mean`; Poisson: mean; Bernoulli/binomial: proportion; uniform: min/max; Laplace: median and mean absolute deviation) and otherwise Newton–Raphson on the score with the method-of-moments start, returning `ERR_COMBINATORICS_PROB_NO_CONVERGENCE` after `max_iter = 100`. The returned `$arr[float64]` is in the constructor-argument order.

```vetra
$trait: Distribution {
    $fn:"mean"() -> float64;
    $fn:"variance"() -> float64;
    $fn:"entropy"() -> float64;
    $fn:"cdf"(float64 x) -> float64;
    $fn:"sf"(float64 x) -> float64;
    $fn:"ppf"(float64 q) -> float64;
    $fn:"mgf"(float64 t) -> float64;
}

$struct: BetaDist     { float64 alpha; float64 beta; } # Implements Distribution + pdf(x)
$struct: NormalDist   { float64 mu; float64 sigma; }   # Implements Distribution + pdf(x), z_score(x)
$struct: BinomialDist { u64 n; float64 p; }            # Implements Distribution + pmf(k)
$struct: PoissonDist  { float64 lambda; }              # Implements Distribution + pmf(k)

$cls: "BayesUpdater" {
    $mtd: "discrete_posterior"(&$arr[float64] prior_probs, &$arr[float64] likelihoods) -> ($arr[float64] posterior, float64 marginal_evidence);
    $mtd: "beta_binomial"(BetaDist prior, u64 successes, u64 trials) -> BetaDist;
    $mtd: "gamma_poisson"(float64 alpha0, float64 beta0, &$arr[u64] counts) -> (float64 alpha_post, float64 beta_post);
    $mtd: "dirichlet_multinomial"(&$arr[float64] alphas0, &$arr[u64] obs_counts) -> $arr[float64];
}

$cls: "MarkovChain" {
    $field: Mat[float64] transition_P;      # Row-stochastic transition matrix P[i, j]
    $mtd: "n_step_transition"(u64 steps_n) -> Mat[float64];   # P^n by repeated squaring, O(d^3 log n)
    $mtd: "stationary_distribution"() -> Result[$arr[float64], CombinatoricsProbError]; # solves pi P = pi, sum pi = 1 by the GTH (Grassmann-Taksar-Heyman) elimination: no subtractions, backward stable; non-unique (reducible) chains return ERR_COMBINATORICS_PROB_NO_CONVERGENCE
    $mtd: "absorbing_fundamental_matrix"() -> (Mat[float64] N_fundamental, $arr[float64] expected_steps_to_absorb);  # N = (I - Q)^-1 over the transient block Q; expected steps t = N * 1; absorption probabilities B = N * R
}

$cls: "ProbabilitySuite" {
    $mtd: "conditional_prob"(float64 p_a_and_b, float64 p_b) -> float64;
    $mtd: "shannon_entropy"(&$arr[float64] probs, float64 log_base <- 2.0) -> float64;
    $mtd: "kl_divergence"(&$arr[float64] P, &$arr[float64] Q) -> float64;
    $mtd: "jensen_shannon_distance"(&$arr[float64] P, &$arr[float64] Q) -> float64;
    $mtd: "chebyshev_tail_bound"(float64 k_stddevs) -> float64;
    $mtd: "hoeffding_bound"(u64 n_samples, float64 eps, float64 range_b_minus_a <- 1.0) -> float64;
    $mtd: "clt_normal_approx"(float64 sample_mean_target, float64 pop_mu, float64 pop_sigma, u64 n) -> NormalDist;
}

$export: {
    Combinatorics, Distribution, BetaDist, NormalDist,
    BinomialDist, PoissonDist, BayesUpdater, MarkovChain,
    RvContinuous, RvDiscrete, RvHistogram, CensoredData, QmcEngine, Sobol, Halton, LatinHypercube, PoissonDisk,
    GaussianKDE, SciPyStatsSuite, ClusterVQ, ClusterHierarchy, ClusterNode, DisjointSet,
    GaussianMixtureKernel, ClusteringEvalMetrics, FeatureStatScorer, KernelDensityKernel,
    TorchDistributionEngine, BijectorTransform, KlRegistry,
    ProbabilitySuite, CopulaModel, McmcSamplerMethod, HypothesisTestReport,
    HiddenMarkovModel, CombinatoricsProbError, CombinatoricsChecked, NutsConfig, ConvergenceDiagnostics, McmcChainSummary, StatisticalInferenceEngine, CopulaFamily, $state_prob_model_uninitialized, $state_prob_combinatorial_enumerating,
    $state_prob_bayesian_conjugate_updating, $state_prob_mcmc_hmc_leapfrog, $state_prob_markov_ergodic_power, $state_prob_posterior_converged,
    $state_prob_improper_distribution_fault, ProbabilityAndMcmcStateMachine, execute_nuts_hmc_posterior_pipeline
};
```

## 2A. Complete `scipy.stats` (`$std::advmath::combinatorics_prob`) & `scipy.cluster` (`$std::advmath::cluster`) Parity


```vetra
$trait: RvContinuous { $fn:"pdf"(float64 x) -> float64; $fn:"logpdf"(float64 x) -> float64; $fn:"cdf"(float64 x) -> float64; $fn:"sf"(float64 x) -> float64; $fn:"ppf"(float64 q) -> float64; $fn:"isf"(float64 q) -> float64; $fn:"moment"(u32 n) -> float64; $fn:"stats"(str moments <- "mv") -> $arr[float64]; $fn:"fit"(&$arr[float64] data) -> $arr[float64]; }
$trait: RvDiscrete   { $fn:"pmf"(i64 k) -> float64; $fn:"logpmf"(i64 k) -> float64; $fn:"cdf"(i64 k) -> float64; $fn:"ppf"(float64 q) -> i64; $fn:"expect"() -> float64; }
$struct: RvHistogram { $arr[float64] hist; $arr[float64] bin_edges; } # Empirical distribution over binned histogram
$struct: CensoredData { $arr[float64] uncensored; $arr[float64] left; $arr[float64] right; $arr[(float64, float64)] interval; }

# Full scipy.stats Distribution Families:
# - Continuous (100+): norm, t, chi2, f, gamma, beta, expon, lognorm, weibull_min/max, pareto, cauchy, laplace, logistic,
#   gumbel_l/r, genextreme, skewnorm, studentized_range, dirichlet, wishart, invwishart, multivariate_normal, multivariate_t, matrix_normal
# - Discrete (20+): binom, poisson, geom, nbinom, hypergeom, randint, bernoulli, boltzmann, planck, skellam, zipf, multinomial

$trait: QmcEngine { $fn:"random"(usize n <- 1u) -> Mat[float64]; $fn:"fast_forward"(usize n) -> &$cslf; $fn:"reset"() -> &$cslf; }
$cls: ($name <- "Sobol"; $impl <- "QmcEngine") { $mtd: "random_base2"(u32 m) -> Mat[float64]; }
$cls: ($name <- "Halton"; $impl <- "QmcEngine") {}
$cls: ($name <- "LatinHypercube"; $impl <- "QmcEngine") {}
$cls: ($name <- "PoissonDisk"; $impl <- "QmcEngine") { $mtd: "fill_space"() -> Mat[float64]; }

$cls: ($name <- "GaussianKDE") {
    $static $method: "new"(&Mat[float64] dataset, Option[float64] bw_method <- None) -> GaussianKDE;
    $mtd: "evaluate"(&Mat[float64] points) -> $arr[float64];
    $mtd: "resample"(usize size) -> Mat[float64];
}

$cls: "SciPyStatsSuite" {
    # Summary & Distances: describe, gmean, hmean, pmean, tmean, tvar, tstd, tsem, trimboth, trim1, mode, moment,
    # skew, kurtosis, kstat, zscore, gzscore, iqr, sem, median_abs_deviation, variation, entropy, differential_entropy,
    # wasserstein_distance, wasserstein_distance_nd, energy_distance, rankdata, binned_statistic, binned_statistic_2d, binned_statistic_dd
    $mtd: "describe"(&$arr[float64] a) -> (usize nobs, (float64 min, float64 max), float64 mean, float64 variance, float64 skewness, float64 kurtosis);
    $mtd: "wasserstein_distance"(&$arr[float64] u_values, &$arr[float64] v_values) -> float64;
    $mtd: "energy_distance"(&$arr[float64] u_values, &$arr[float64] v_values) -> float64;
    # Correlation & Hypothesis Tests: pearsonr, spearmanr, kendalltau, pointbiserialr, somersd, linregress, theilslopes, siegelslopes,
    # ttest_1samp, ttest_ind, ttest_ind_from_stats, ttest_rel, chisquare, power_divergence, mannwhitneyu, wilcoxon, kruskal, friedmanchisquare,
    # f_oneway, alexandergovern, tukey_hsd, dunnett, ks_1samp, ks_2samp, anderson, anderson_ksamp, cramervonmises, epps_singleton_2samp,
    # shapiro, normaltest, jarque_bera, levene, bartlett, fligner, ansari, mood, brunnermunzel, fisher_exact, barnard_exact, boschloo_exact, chi2_contingency
    $mtd: "pearsonr"(&$arr[float64] x, &$arr[float64] y, str alternative <- "two-sided") -> (float64 statistic, float64 pvalue);
    $mtd: "spearmanr"(&$arr[float64] a, &$arr[float64] b) -> (float64 statistic, float64 pvalue);
    $mtd: "ttest_ind"(&$arr[float64] a, &$arr[float64] b, bool equal_var <- true) -> HypothesisTestReport;
    $mtd: "ks_2samp"(&$arr[float64] data1, &$arr[float64] data2, str alternative <- "two-sided") -> HypothesisTestReport;
    $mtd: "mannwhitneyu"(&$arr[float64] x, &$arr[float64] y) -> HypothesisTestReport;
    $mtd: "chi2_contingency"(&Mat[float64] observed, bool correction <- true) -> (float64 chi2, float64 p, u64 dof, Mat[float64] expected_freq);
    # Resampling & Goodness-of-Fit: ecdf, bootstrap, permutation_test, monte_carlo_test, fit, goodness_of_fit, qmc.discrepancy
    $mtd: "bootstrap"(&$arr[float64] data, Fn[float64(&$arr[float64])] statistic, u32 n_resamples <- 9999u, float64 confidence_level <- 0.95) -> (float64 low, float64 high, float64 standard_error);
    $mtd: "permutation_test"(&$arr[float64] x, &$arr[float64] y, Fn[float64(&$arr[float64], &$arr[float64])] statistic, u32 n_resamples <- 9999u) -> HypothesisTestReport;
}

# $std::advmath::cluster — Complete scipy.cluster.vq & scipy.cluster.hierarchy Parity
$cls: "ClusterVQ" {
    $mtd: "whiten"(&Mat[float64] obs, bool check_finite <- true) -> Mat[float64];
    $mtd: "vq"(&Mat[float64] obs, &Mat[float64] code_book) -> ($arr[usize] code, $arr[float64] dist);
    $mtd: "kmeans"(&Mat[float64] obs, usize k_or_guess, u32 iter <- 20u, float64 thresh <- 1e-5) -> (Mat[float64] codebook, float64 distortion);
    $mtd: "kmeans2"(&Mat[float64] data, usize k, u32 iter <- 10u, str minit <- "random") -> (Mat[float64] centroid, $arr[usize] label);
}

$cls: ($name <- "ClusterNode") {
    $attr: id: usize; $attr: left: Option[Box[ClusterNode]]; $attr: right: Option[Box[ClusterNode]]; $attr: dist: float64; $attr: count: usize;
    $mtd: "is_leaf"() -> bool;
    $mtd: "pre_order"() -> $arr[usize];
}

$cls: ($name <- "DisjointSet") {
    $mtd: "add"(usize x) -> void;
    $mtd: "merge"(usize x, usize y) -> bool;
    $mtd: "connected"(usize x, usize y) -> bool;
    $mtd: "subsets"() -> $arr[$arr[usize]];
}

$cls: "ClusterHierarchy" {
    $mtd: "linkage"(&Mat[float64] y, str method <- "single", str metric <- "euclidean") -> Mat[float64];
    # Specialized shortcuts: single, complete, average, weighted, centroid, median, ward
    $mtd: "fcluster"(&Mat[float64] Z, float64 t, str criterion <- "inconsistent") -> $arr[i32];
    $mtd: "fclusterdata"(&Mat[float64] X, float64 t, str criterion <- "inconsistent", str metric <- "euclidean", str method <- "single") -> $arr[i32];
    $mtd: "leaders"(&Mat[float64] Z, &$arr[i32] T) -> ($arr[usize] L, $arr[i32] M);
    $mtd: "dendrogram"(&Mat[float64] Z, u32 p <- 30u, Option[str] truncate_mode <- None, bool no_plot <- true) -> $dict;
    $mtd: "to_tree"(&Mat[float64] Z) -> ClusterNode;
    $mtd: "leaves_list"(&Mat[float64] Z) -> $arr[usize];
    $mtd: "cut_tree"(&Mat[float64] Z, Option[&$arr[usize]] n_clusters <- None, Option[&$arr[float64]] height <- None) -> Mat[i32];
    $mtd: "optimal_leaf_ordering"(&Mat[float64] Z, &$arr[float64] y) -> Mat[float64];
    $mtd: "cophenet"(&Mat[float64] Z, &$arr[float64] Y) -> (float64 c, $arr[float64] coph_dists);
    $mtd: "inconsistent"(&Mat[float64] Z, u32 d <- 2u) -> Mat[float64];
    $mtd: "is_valid_linkage"(&Mat[float64] Z) -> bool;
    $mtd: "is_monotonic"(&Mat[float64] Z) -> bool;
    $mtd: "correspond"(&Mat[float64] Z, &$arr[float64] Y) -> bool;
}

# Machine Learning Probabilistic, Feature Scoring & Cluster Validity Extensions (backing $std::ml)
$cls: "GaussianMixtureKernel" {
    $mtd: "em_step"(&Mat[float64] X, &$arr[float64] weights, &Mat[float64] means, &$arr[Mat[float64]] covs, str cov_type <- "full", float64 reg_covar <- 1e-6) -> (Mat[float64] log_resp, float64 lower_bound);
    $mtd: "variational_dirichlet_process_step"(&Mat[float64] X, float64 weight_concentration_prior, str prior_type <- "dirichlet_process") -> ($arr[float64] weights, Mat[float64] means, float64 lower_bound);
}

$cls: "KernelDensityKernel" {
    $mtd: "evaluate_log_density"(&Mat[float64] train_X, &Mat[float64] eval_X, float64 bandwidth, str kernel <- "gaussian") -> $arr[float64];
}

$cls: "FeatureStatScorer" {
    $mtd: "f_classif"(&Mat[float64] X, &$arr[i64] y) -> ($arr[float64] f_stat, $arr[float64] pvalues);
    $mtd: "f_regression"(&Mat[float64] X, &$arr[float64] y, bool center <- true) -> ($arr[float64] f_stat, $arr[float64] pvalues);
    $mtd: "r_regression"(&Mat[float64] X, &$arr[float64] y, bool center <- true) -> $arr[float64];
    $mtd: "mutual_info_classif"(&Mat[float64] X, &$arr[i64] y, u32 n_neighbors <- 3u) -> $arr[float64];
    $mtd: "mutual_info_regression"(&Mat[float64] X, &$arr[float64] y, u32 n_neighbors <- 3u) -> $arr[float64];
}

$cls: "ClusteringEvalMetrics" {
    $mtd: "silhouette_samples"(&Mat[float64] X, &$arr[i64] labels, str metric <- "euclidean") -> $arr[float64];
    $mtd: "silhouette_score"(&Mat[float64] X, &$arr[i64] labels, str metric <- "euclidean") -> float64;
    $mtd: "calinski_harabasz_score"(&Mat[float64] X, &$arr[i64] labels) -> float64;
    $mtd: "davies_bouldin_score"(&Mat[float64] X, &$arr[i64] labels) -> float64;
    $mtd: "adjusted_rand_score"(&$arr[i64] labels_true, &$arr[i64] labels_pred) -> float64;
    $mtd: "adjusted_mutual_info_score"(&$arr[i64] labels_true, &$arr[i64] labels_pred, str average_method <- "arithmetic") -> float64;
    $mtd: "normalized_mutual_info_score"(&$arr[i64] labels_true, &$arr[i64] labels_pred, str average_method <- "arithmetic") -> float64;
    $mtd: "homogeneity_completeness_v_measure"(&$arr[i64] labels_true, &$arr[i64] labels_pred, float64 beta <- 1.0) -> (float64 homogeneity, float64 completeness, float64 v_measure);
    $mtd: "fowlkes_mallows_score"(&$arr[i64] labels_true, &$arr[i64] labels_pred) -> float64;
    $mtd: "contingency_matrix"(&$arr[i64] labels_true, &$arr[i64] labels_pred) -> Mat[usize];
}

# Reparameterized Deep Learning Distribution & Bijector Kernels ($std::advmath::dl_distributions — torch.distributions & TFP parity)
$trait: BijectorTransform {
    $fn:"forward"(&Mat[float64] x) -> Mat[float64];
    $fn:"inverse"(&Mat[float64] y) -> Mat[float64];
    $fn:"log_abs_det_jacobian"(&Mat[float64] x, &Mat[float64] y) -> $arr[float64]; # Exp, Sigmoid, Affine, StickBreaking, Tanh, Softplus, LowerCholesky, ComposeTransform
}

$cls: "TorchDistributionEngine" {
    # Supports: Bernoulli, Categorical, OneHotCategorical, Multinomial, Dirichlet, Beta, Gamma, Normal, MultivariateNormal,
    # LowRankMultivariateNormal, StudentT, Laplace, Cauchy, Exponential, Poisson, RelaxedBernoulli/GumbelSoftmax, ContinuousBernoulli,
    # VonMises, Wishart, LKJCholesky, HalfNormal, HalfCauchy, LogNormal, Uniform, Gumbel, Independent, MixtureSameFamily, TransformedDistribution
    $mtd: "rsample_reparameterized"(str family, &$preg[float64] params, &$arr[usize] sample_shape) -> $preg[float64];
    $mtd: "log_prob"(str family, &$arr[float64] params, &Mat[float64] value) -> $arr[float64];
    $mtd: "entropy"(str family, &$arr[float64] params) -> $arr[float64];
    $mtd: "gumbel_softmax_sample"(&$preg[float64] logits, float64 tau <- 1.0, bool hard <- false) -> $preg[float64];
}

$cls: "KlRegistry" {
    $mtd: "kl_divergence"(str family_p, &$arr[float64] params_p, str family_q, &$arr[float64] params_q) -> $arr[float64];
    $mtd: "register_kl"(str family_p, str family_q, Fn[$arr[float64](&$arr[float64], &$arr[float64])] formula) -> void;
}
```

## 2B. Distribution catalog (`scipy.stats` families provided by `RvContinuous` / `RvDiscrete`)

Every name below is a `$struct` implementing the matching trait (`pdf/logpdf/cdf/sf/ppf/isf/moment/stats/fit` or `pmf/logpmf/cdf/ppf/expect`) with the parameter names of `scipy.stats` (`loc`, `scale`, shape parameters); parameter domains follow the table of 2.2 and the SciPy documentation. The generic fallback for a family without a closed-form `ppf` is bracketed Brent root-finding on `cdf` (`ERR_COMBINATORICS_PROB_NO_CONVERGENCE` if `max_iter = 200` is exhausted).

| Group | Families |
| :--- | :--- |
| Continuous, location-scale core | `norm`, `lognorm`, `t`, `chi`, `chi2`, `f`, `gamma`, `erlang`, `invgamma`, `beta`, `betaprime`, `expon`, `weibull_min`, `weibull_max`, `invweibull`, `pareto`, `lomax`, `genpareto`, `cauchy`, `halfcauchy`, `laplace`, `logistic`, `gumbel_r`, `gumbel_l`, `genextreme`, `rayleigh`, `maxwell`, `rice`, `nakagami`, `uniform`, `triang`, `trapezoid`, `loguniform` |
| Continuous, skew / heavy tail / generalised | `skewnorm`, `skewcauchy`, `exponnorm`, `norminvgauss`, `genhyperbolic`, `geninvgauss`, `invgauss`, `wald`, `recipinvgauss`, `johnsonsu`, `johnsonsb`, `levy`, `levy_l`, `levy_stable`, `pearson3`, `gennorm`, `genlogistic`, `genexpon`, `gengamma`, `exponweib`, `exponpow`, `burr`, `burr12`, `fisk`, `kappa3`, `kappa4`, `tukeylambda`, `crystalball`, `argus`, `moyal`, `landau`, `rel_breitwigner`, `jf_skew_t` |
| Continuous, bounded / folded / truncated / circular | `arcsine`, `anglit`, `cosine`, `semicircular`, `bradford`, `powerlaw`, `powerlognorm`, `powernorm`, `rdist`, `foldnorm`, `foldcauchy`, `halfnorm`, `halflogistic`, `halfgennorm`, `hypsecant`, `truncnorm`, `truncexpon`, `truncpareto`, `truncweibull_min`, `vonmises`, `vonmises_line`, `wrapcauchy`, `dgamma`, `dweibull`, `loggamma`, `loglaplace`, `laplace_asymmetric`, `gompertz`, `gibrat`, `mielke`, `fatiguelife`, `irwinhall`, `gausshyper` |
| Continuous, test-statistic distributions | `ksone`, `kstwo`, `kstwobign`, `studentized_range`, `nct`, `ncx2`, `ncf` |
| Multivariate | `multivariate_normal`, `multivariate_t`, `matrix_normal`, `dirichlet`, `dirichlet_multinomial`, `wishart`, `invwishart`, `multinomial`, `multivariate_hypergeometric`, `normal_inverse_gamma`, `random_correlation`, `special_ortho_group`, `ortho_group`, `unitary_group`, `random_table`, `vonmises_fisher` |
| Discrete | `bernoulli`, `binom`, `betabinom`, `betanbinom`, `boltzmann`, `dlaplace`, `geom`, `hypergeom`, `logser`, `nbinom`, `nchypergeom_fisher`, `nchypergeom_wallenius`, `nhypergeom`, `planck`, `poisson`, `poisson_binom`, `randint`, `skellam`, `yulesimon`, `zipf`, `zipfian` |

Bridge (`RvHistogram`, `rv_histogram`) and user-defined families (`rv_continuous` / `rv_discrete` subclassing) are `RvHistogram` and a user type implementing `RvContinuous`/`RvDiscrete` (only `pdf` or `cdf` is mandatory; the trait provides defaults for the rest, as SciPy's `_pdf`/`_cdf` fallbacks). `rv.freeze(...)` is the constructor of the corresponding `$struct`.

## 2C. Sampling algorithms and RNG binding

Sampling binds to a `$std::numerics::random` engine passed explicitly (`&mut Rng`), never to a hidden global; the same engine state and the same method give the same stream on every ISA (fixed algorithm, fixed draw order). Algorithms: normal — ziggurat (Marsaglia–Tsang, 256 strips, tail by Marsaglia's method); exponential — ziggurat; gamma — Marsaglia–Tsang squeeze for `alpha >= 1`, boost `alpha < 1` by `U^(1/alpha)`; beta — ratio of gammas (Cheng's BB for `alpha, beta > 1`); chi-squared/t/F — from gamma/normal; binomial — inversion for `n p < 10`, BTPE (Kachitvichyanukul–Schmeiser) otherwise; Poisson — multiplication (Knuth) for `lambda < 10`, PTRS (Hörmann) otherwise; hypergeometric — HIN/H2PE; multinomial — conditional binomials; Dirichlet — normalised gammas; multivariate normal — `mu + L z` with `L` the Cholesky factor (`ERR_COMBINATORICS_PROB_NOT_POSITIVE_DEFINITE`, or SVD when `method = "svd"`); categorical — Walker/Vose alias table, `O(1)` per draw after `O(k)` setup. Draws from `n` iid items split across `$worker_pool` lanes use `jumped()` sub-streams so the result is independent of the lane count only when the caller fixes `lane_count`.

---

# 3. HAMILTONIAN MONTE CARLO (`NUTS`), COPULAS, HYPOTHESIS TESTS & FORMAL `$stmac` SPECIFICATION

## 3.1 No-U-Turn Sampler (`NUTS` / `HMC`), Copulas & Frequentist/Bayesian Hypothesis Testing
- **Hamiltonian Monte Carlo (`NUTS`) & Sequential Monte Carlo (`SMC`)**: Uses `RevTape` reverse-mode automatic differentiation gradients $\nabla_\theta \ln p(\theta | \mathcal{D})$ with symplectic leapfrog integration and Gelman–Rubin $\hat{R}$ / Effective Sample Size (`ESS`) diagnostics!
- **Copulas (`CopulaModel`) & Hypothesis Testing (`HypothesisTestReport`)**: Gaussian, Student-$t$, Clayton, Gumbel, and Frank copulas (Sklar's theorem); Welch's $t$-test, Mann–Whitney $U$, Kolmogorov–Smirnov two-sample test, Pearson $\chi^2$, and Shapiro–Wilk normality test.

```vetra
$enum: McmcSamplerMethod      { MetropolisHastings, SliceSampler, HamiltonianHMC, NoUTurnNuts, AffineInvariantEnsemble }
$enum: CopulaFamily           { GaussianCopula, StudentTCopula, ClaytonArchimedean, GumbelArchimedean, FrankArchimedean }
@error_band("E12080..E12099")
$enum: CombinatoricsProbError : uint16 {
    ERR_COMBINATORICS_PROB_NEGATIVE_PROBABILITY_OR_UNNORMALIZED = 12080,   # a probability < 0 or > 1, or a pmf/row/prior whose sum differs from 1 by more than 1e-9 (legacy NegativeProbabilityOrUnnormalized)
    ERR_COMBINATORICS_PROB_FACTORIAL_OVERFLOW_U128              = 12081,   # exact count does not fit u128 (legacy FactorialOverflowU128; used by every *_checked count, not only factorial)
    ERR_COMBINATORICS_PROB_NON_STOCHASTIC_TRANSITION_ROW        = 12082,   # MarkovChain / HMM row with a negative entry or sum != 1 +- 1e-9 (legacy NonStochasticTransitionRow)
    ERR_COMBINATORICS_PROB_MCMC_DIVERGENT_ENERGY_TRANSITION     = 12083,   # NUTS: |delta H| > 1000 on every attempt of a transition, or non-finite log density at theta_init (legacy McmcDivergentEnergyTransition)
    ERR_COMBINATORICS_PROB_INVALID_PARAMETER                    = 12084,   # distribution parameter outside its domain (sigma <= 0, p not in [0,1], df <= 0, ...)
    ERR_COMBINATORICS_PROB_EMPTY_INPUT                          = 12085,   # empty sample / empty weight vector / n_resamples == 0
    ERR_COMBINATORICS_PROB_DIM_MISMATCH                         = 12086,   # incompatible lengths or matrix shapes
    ERR_COMBINATORICS_PROB_NOT_PRIME_MODULUS                    = 12087,   # comb_mod_prime with a non-prime modulus
    ERR_COMBINATORICS_PROB_SINGULAR_COVARIANCE                  = 12088,   # covariance rank-deficient where a Cholesky factor is required
    ERR_COMBINATORICS_PROB_NOT_POSITIVE_DEFINITE                = 12089,   # matrix not symmetric positive definite (copula correlation, MVN covariance)
    ERR_COMBINATORICS_PROB_NO_CONVERGENCE                       = 12090,   # numerical MLE / EM / root-finding for ppf exhausted max_iter
    ERR_COMBINATORICS_PROB_RANK_OUT_OF_RANGE                    = 12091,   # nth_permutation rank >= n!, nth_combination rank >= C(n, k)
    ERR_COMBINATORICS_PROB_UNSUPPORTED_FAMILY                   = 12092,   # family string not in the 2B catalog (TorchDistributionEngine / KlRegistry)
    ERR_COMBINATORICS_PROB_DEGENERATE_SAMPLE                    = 12093,   # zero variance where a statistic divides by it (t-test, pearsonr, zscore with ddof)
    ERR_COMBINATORICS_PROB_CANCELLED                            = 12094,   # CancelToken fired on an _async operation
    ERR_COMBINATORICS_PROB_CENSORING_INCONSISTENT               = 12095    # CensoredData with an interval whose lower bound exceeds its upper bound
}

$struct: HypothesisTestReport {
    float64 test_statistic;
    float64 p_value;
    float64 degrees_of_freedom;
    Arr[float64:2] confidence_interval_95;
    bool reject_null_at_0_05;
}

$struct: McmcChainSummary {
    Mat[float64] posterior_draws;           # (num_samples x dim_params)
    Vec[float64] posterior_mean;
    Vec[float64] r_hat_gelman_rubin;
    Vec[float64] effective_sample_size_ess;
    u32 divergent_transitions;
}

$cls: "StatisticalInferenceEngine" {
    $mtd: "sample_mcmc_nuts"(Fn[float64(&$arr[float64])] log_posterior_fn, &$arr[float64] theta_init, u32 num_draws <- 2000u, u32 warmup <- 1000u) -> Result[McmcChainSummary, CombinatoricsProbError];
    $mtd: "welch_t_test"(&$arr[float64] sample_a, &$arr[float64] sample_b) -> HypothesisTestReport;
    $mtd: "kolmogorov_smirnov_test"(&$arr[float64] sample, &Distribution ref_dist) -> HypothesisTestReport;
}
```

## 3.2 NUTS configuration, diagnostics and test formulas

```vetra
$struct: NutsConfig {
    u32 num_draws <- 1000u;
    u32 warmup <- 1000u;                      # step-size dual averaging (Nesterov, gamma 0.05, t0 10, kappa 0.75) + diagonal mass-matrix windows (75, 25, 50 ... 50 iterations)
    float64 target_accept <- 0.8;             # Stan adapt_delta
    u32 max_tree_depth <- 10u;                # at most 2^10 - 1 leapfrog steps per transition
    float64 divergence_threshold <- 1000.0;   # |delta H| above this marks a divergent transition
    u32 num_chains <- 4u;                     # chains run as independent $routine lanes, each with its own jumped RNG stream
    u64 seed <- 0u;
    $arr[float64] mass_diag <- [];            # empty: adapt
}

$struct: ConvergenceDiagnostics {
    Vec[float64] split_r_hat;                 # Vehtari et al. 2021 rank-normalised split-R-hat; threshold 1.01
    Vec[float64] ess_bulk;                    # effective sample size, threshold >= 400 (100 per chain) per parameter
    Vec[float64] ess_tail;
    float64 max_energy_bfmi_deficit;          # E-BFMI < 0.3 flags a poorly adapted momentum resampling
    u32 divergent_transitions;
    u32 max_treedepth_hits;
}
```

`sample_mcmc_nuts(log_posterior_fn, theta_init, num_draws, warmup)` keeps its positional form and runs `NutsConfig` defaults; `sample_mcmc_nuts_with(log_posterior_fn, theta_init, &NutsConfig)` and `sample_mcmc_nuts_async(...) -> $handle[Result[McmcChainSummary, CombinatoricsProbError]]` are the configurable/async forms. The gradient `grad log p` comes from the reverse-mode tape (`RevTape`) of `$std::tensor`/WUBE; a non-finite log density or gradient at `theta_init` returns `ERR_COMBINATORICS_PROB_MCMC_DIVERGENT_ENERGY_TRANSITION` immediately, while a divergent transition mid-run is counted in `divergent_transitions` and the transition is rejected (the chain continues). The leapfrog integrator is symplectic and reversible: `p <- p + (eps/2) grad(q); q <- q + eps M^-1 p; p <- p + (eps/2) grad(q)`. Memory: `posterior_draws` is `num_chains * num_draws * dim * 8 B` in `$tier2_dram`, written once.

Closed-form test statistics (COMPUTE):

| Test | Statistic | Degrees of freedom / reference | Verified example |
| :--- | :--- | :--- | :--- |
| `welch_t_test(a, b)` | `t = (mean_a - mean_b) / sqrt(s_a^2/n_a + s_b^2/n_b)` (`s^2` unbiased) | Welch–Satterthwaite `nu = (s_a^2/n_a + s_b^2/n_b)^2 / ((s_a^2/n_a)^2/(n_a-1) + (s_b^2/n_b)^2/(n_b-1))`; `p = 2 sf_t(abs(t), nu)` | `a = [27.5, 21.0, 19.0, 23.6, 17.0, 17.9, 16.9, 20.1, 21.9, 22.6, 23.1, 19.6, 19.0, 21.7, 21.4]`, `b = [27.1, 22.0, 20.8, 23.4, 23.4, 23.5, 25.8, 22.0, 24.8, 20.2, 21.9, 22.1, 22.9, 20.5, 24.4]`: `mean_a = 20.82`, `mean_b = 22.9867`, `t = -2.4554`, `nu = 24.9885` |
| `ttest_ind(a, b, equal_var <- true)` | pooled `t = (mean_a - mean_b) / (s_p sqrt(1/n_a + 1/n_b))` | `nu = n_a + n_b - 2` | same data, pooled `nu = 28` |
| `kolmogorov_smirnov_test`, `ks_2samp` | `D = sup_x abs(F_a(x) - F_b(x))` | exact distribution for `n_a n_b <= 10000`, asymptotic Kolmogorov otherwise | `ks_2samp([1,2,3], [1.1,2.1,3.1])`: `D = 1/3`, exact `p = 1.0` |
| `chi2_contingency` | `sum (O - E)^2 / E`, `E = row_i col_j / total` | `(r-1)(c-1)`; Yates correction when `dof == 1` and `correction` | |
| `mannwhitneyu` | `U = R_1 - n_1(n_1+1)/2` with mid-ranks | exact for `n < 8` without ties, normal approximation with tie correction otherwise | |
| `pearsonr` | `r = cov(x, y) / (sd_x sd_y)` | `t = r sqrt((n-2)/(1-r^2))`, `n-2` dof; zero variance -> `ERR_COMBINATORICS_PROB_DEGENERATE_SAMPLE` | |

---

# 4. BAYESIAN & MCMC SAMPLING PIPELINE (`$stmac`)

```vetra
$struct: $state_prob_model_uninitialized {
    u64 session_id;
}

$struct: $state_prob_combinatorial_enumerating {
    u128 current_lex_rank;
    u128 total_cardinality;
}

$struct: $state_prob_bayesian_conjugate_updating {
    u64 observations_assimilated;
    float64 log_marginal_evidence;
}

$struct: $state_prob_mcmc_hmc_leapfrog {
    u32 chain_draw_idx;
    u32 tree_depth;
    float64 step_size_eps;
    float64 hamiltonian_delta_H;
}

$struct: $state_prob_markov_ergodic_power {
    u64 power_iteration;
    float64 spectral_gap_1_minus_lambda2;
}

$struct: $state_prob_posterior_converged {
    float64 max_r_hat;
    float64 min_ess;
    float64 posterior_entropy_bits;
}

$struct: $state_prob_improper_distribution_fault {
    CombinatoricsProbError error_code;
}

$stmac: ($name <- "ProbabilityAndMcmcStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_prob_model_uninitialized,
        $struct:$state_prob_combinatorial_enumerating,
        $struct:$state_prob_bayesian_conjugate_updating,
        $struct:$state_prob_mcmc_hmc_leapfrog,
        $struct:$state_prob_markov_ergodic_power,
        $struct:$state_prob_posterior_converged,
        $struct:$state_prob_improper_distribution_fault
    ];
    $init: $struct:$state_prob_model_uninitialized;
    $terminal: [ $struct:$state_prob_posterior_converged, $struct:$state_prob_improper_distribution_fault ];

    $transition: (from: $state_prob_model_uninitialized,           to: $state_prob_improper_distribution_fault,   on: probabilities_negative_or_sum_not_unity);
    $transition: (from: $state_prob_model_uninitialized,           to: $state_prob_combinatorial_enumerating,     on: init_steinhaus_johnson_trotter_or_lucas);
    $transition: (from: $state_prob_combinatorial_enumerating,     to: $state_prob_posterior_converged,           on: enumeration_or_exact_count_completed);
    $transition: (from: $state_prob_model_uninitialized,           to: $state_prob_bayesian_conjugate_updating,   on: apply_exact_conjugate_prior_update);
    $transition: (from: $state_prob_bayesian_conjugate_updating,   to: $state_prob_posterior_converged,           on: posterior_hyperparameters_updated);
    $transition: (from: $state_prob_model_uninitialized,           to: $state_prob_mcmc_hmc_leapfrog,             on: warmup_dual_averaging_mass_matrix);
    $transition: (from: $state_prob_mcmc_hmc_leapfrog,             to: $state_prob_posterior_converged,           on: r_hat_below_1_01_and_ess_sufficient);
    $transition: (from: $state_prob_mcmc_hmc_leapfrog,             to: $state_prob_improper_distribution_fault,   on: divergent_energy_transition);
    $transition: (from: $state_prob_model_uninitialized,           to: $state_prob_markov_ergodic_power,          on: solve_stationary_left_eigenvector_pi);
    $transition: (from: $state_prob_markov_ergodic_power,          to: $state_prob_posterior_converged,           on: ergodic_stationary_distribution_converged);
    $transition: (from: $state_prob_markov_ergodic_power,          to: $state_prob_improper_distribution_fault,   on: non_stochastic_row_detected);
}

@tier_hint(sram)
$fn: "execute_nuts_hmc_posterior_pipeline"(Fn[float64(&$arr[float64])] log_prob, &$arr[float64] init_theta) -> Result[McmcChainSummary, CombinatoricsProbError] {
    $ret StatisticalInferenceEngine::sample_mcmc_nuts(log_prob, init_theta, 1000u, 500u);
}
```

---

# 5. ERRORS, COPULAS, HMM, EDGE CASES, EXECUTION CLASSES, TESTS & MIGRATION

## 5.1 Copulas, Hidden Markov Models & Checked Combinatorics

```vetra
$cls: "CopulaModel" {
    $attr: family: CopulaFamily;
    $attr: dim: u32;
    $attr: theta_or_corr: Mat[float64];
    $mtd: "fit"(&Mat[float64] u_uniform, CopulaFamily family) -> Result[CopulaModel, CombinatoricsProbError];
    $mtd: "pdf"(&Mat[float64] u) -> $arr[float64];
    $mtd: "sample"(u64 n_samples, u64 seed <- 0u) -> Mat[float64];
}

$cls: "HiddenMarkovModel" {
    $attr: start_prob: $arr[float64];
    $attr: trans_mat: Mat[float64];
    $attr: emission_params: Mat[float64];
    $mtd: "viterbi"(&$arr[u32] obs) -> ($arr[u32] state_seq, float64 log_prob);
    $mtd: "forward_backward"(&$arr[u32] obs) -> (Mat[float64] gamma_posteriors, float64 log_likelihood);
}

$fn:"factorial_checked"(u64 n) -> Result[u128, CombinatoricsProbError]; # Err(FactorialOverflowU128) for n > 34
$fn:"combinations_checked"(u64 n, u64 k) -> Result[u128, CombinatoricsProbError];
```

Copula definitions (`u, v` in `(0, 1)`, bivariate form; `CopulaModel` generalises Archimedean families by the generator `phi`):

| Family | `C(u, v)` | Parameter | Kendall `tau` | Tail dependence |
| :--- | :--- | :--- | :--- | :--- |
| `GaussianCopula` | `Phi_rho( Phi^-1(u), Phi^-1(v) )` | correlation `rho` in `(-1, 1)`, matrix SPD | `(2/pi) asin(rho)` | none (`0`) |
| `StudentTCopula` | `t_{rho, nu}( t_nu^-1(u), t_nu^-1(v) )` | `rho`, `nu > 2` | `(2/pi) asin(rho)` | symmetric `2 t_{nu+1}( -sqrt((nu+1)(1-rho)/(1+rho)) )` |
| `ClaytonArchimedean` | `(u^-theta + v^-theta - 1)^(-1/theta)` | `theta > 0`, `phi(t) = (t^-theta - 1)/theta` | `theta / (theta + 2)` | lower `2^(-1/theta)` |
| `GumbelArchimedean` | `exp( -( (-ln u)^theta + (-ln v)^theta )^(1/theta) )` | `theta >= 1`, `phi(t) = (-ln t)^theta` | `1 - 1/theta` | upper `2 - 2^(1/theta)` |
| `FrankArchimedean` | `-(1/theta) ln( 1 + (e^(-theta u) - 1)(e^(-theta v) - 1)/(e^(-theta) - 1) )` | `theta != 0` | `1 - 4/theta (1 - D_1(theta))` (`D_1` Debye) | none |

`fit` estimates by inversion of Kendall `tau` (Archimedean, `O(n^2)` or `O(n log n)` Knight algorithm) or by maximum pseudo-likelihood on rank-transformed data `u_i = rank_i / (n + 1)`; `sample` uses the conditional-distribution method (Archimedean) or `z = L g`, `u = Phi(z)` (Gaussian). An invalid correlation (`not SPD`) is `ERR_COMBINATORICS_PROB_NOT_POSITIVE_DEFINITE`; `theta` outside the family domain is `ERR_COMBINATORICS_PROB_INVALID_PARAMETER`.

HMM numerics: `forward_backward` uses per-step scaling `c_t = 1 / sum_i alpha_t(i)` (so `log P(obs) = - sum_t log c_t`) and `viterbi` runs in log space (`O(T N^2)` time, `O(T N)` back-pointers); rows must satisfy the stochastic invariant, else `ERR_COMBINATORICS_PROB_NON_STOCHASTIC_TRANSITION_ROW`. `baum_welch(obs, max_iter, tol) -> Result[HiddenMarkovModel, CombinatoricsProbError]` (EM; `ERR_COMBINATORICS_PROB_NO_CONVERGENCE`) is the training entry point.


## 5.2 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / `CombinatoricsProbError` | Notes |
| :--- | :--- | :--- |
| `factorial_checked(n > 34)` | `Err(FactorialOverflowU128)` | `34! < 2^128 < 35!`; use `lgamma(n + 1.0)` for `n > 34` |
| `MarkovChain` row sum `!= 1.0 +- 1e-9` or `< 0` | `NonStochasticTransitionRow` | Audited on construction |
| `kl_divergence(P, Q)` where `P[i] > 0 && Q[i] == 0` | `+Inf` | `0 * log(0 / q) == 0` by convention |
| `Combinatorics::comb_mod_prime` | `O(p_digits * log p)` via Lucas theorem | Exact for arbitrarily large `n, k` |
| `ClusterVQ::kmeans` | `O(N * K * D * iter)` | SIMD-accelerated Euclidean distance in `$vmem.$tier0_cache` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CombinatoricsProbError` -> `@error_band("E12080..E12099")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `Combinatorics`, `ProbabilitySuite`, `SciPyStatsSuite`, and `ClusterHierarchy` are stateless & `$sync`-safe; `QmcEngine` (`Sobol`, `Halton`) mutates its internal counter (mutating operation) and should be cloned/fast-forwarded per `$worker_pool` lane.

```vetra
$test: "advmath_combinatorics_and_stats_smoke" {
    assert_eq(Combinatorics::combinations_count(52u, 5u), 2598960u128);
    assert_eq(Combinatorics::catalan_number(5u), 42u128);
    $var: BetaDist post <- BayesUpdater::beta_binomial(BetaDist { alpha: 1.0, beta: 1.0 }, 7u, 10u);
    assert_true(abs(post.alpha - 8.0) < 1e-12 && abs(post.beta - 4.0) < 1e-12);
    $var: HypothesisTestReport ks <- SciPyStatsSuite::ks_2samp(&[1.0, 2.0, 3.0], &[1.1, 2.1, 3.1]);
    assert_true(ks.p_value > 0.5);
}
```

## 5.3 Execution class, errors and memory by API group

| API group | Class | Errors (`CombinatoricsProbError::`) | Memory / tier | Concurrency |
| :--- | :--- | :--- | :--- | :--- |
| `Combinatorics` counts, `*_checked`, `log_*` | COMPUTE | `ERR_..._FACTORIAL_OVERFLOW_U128`, `ERR_..._RANK_OUT_OF_RANGE`, `ERR_..._NOT_PRIME_MODULUS` | none (Pascal/Stirling rows `O(n)` scratch, `$tier0_cache`) | pure, `$sync` |
| `iter_*`, `next_permutation` | COMPUTE lazy `$iter` | none (`r > n` yields an empty iterator) | `O(r)` | one iterator per routine |
| `Distribution` / `RvContinuous` / `RvDiscrete` evaluation | COMPUTE | `ERR_..._INVALID_PARAMETER` (constructor), `NaN` for out-of-domain arguments | none; precomputed constants in the struct | pure |
| `fit` / `fit_mle` | COMPUTE (closed form) or ASYNC (iterative) | `ERR_..._NO_CONVERGENCE`, `ERR_..._DEGENERATE_SAMPLE`, `ERR_..._EMPTY_INPUT` | `O(n)` | pure |
| sampling (`rvs`) | COMPUTE per draw; ASYNC for bulk `n >= 2^20` | none | caller buffer | `&mut Rng` exclusive |
| `HypothesisTestReport` closed-form tests | COMPUTE | `ERR_..._DEGENERATE_SAMPLE`, `ERR_..._DIM_MISMATCH`, `ERR_..._EMPTY_INPUT` | `O(n)` ranks/sorts | pure |
| `bootstrap`, `permutation_test`, `monte_carlo_test`, `sample_mcmc_nuts*`, `kmeans`, `linkage` | ASYNC (`$handle`) when `n_resamples * n >= 2^22` else COMPUTE | adds `ERR_..._CANCELLED`, `ERR_..._MCMC_DIVERGENT_ENERGY_TRANSITION` | resample buffers `$tier2_dram`; `linkage` condensed matrix `n(n-1)/2 * 8 B` | lanes use `jumped()` RNG streams |
| `GaussianKDE`, `QmcEngine` | COMPUTE (`evaluate` is `O(n m d)`; ASYNC above `2^26` kernel evaluations) | `ERR_..._SINGULAR_COVARIANCE` (KDE bandwidth) | dataset borrowed | `QmcEngine` has mutating operations |

## 5.4 Additional tests and benchmarks

```vetra
$test: "advmath_combinatorics_exact_limits" {
    assert_eq(Combinatorics::factorial_exact(20u), 2432902008176640000u128);
    assert_eq(CombinatoricsChecked::factorial_checked(34u).unwrap(), 295232799039604140847618609643520000000u128);
    assert_eq(CombinatoricsChecked::factorial_checked(35u).err().unwrap(), CombinatoricsProbError::ERR_COMBINATORICS_PROB_FACTORIAL_OVERFLOW_U128);
    assert_eq(Combinatorics::double_factorial(7u), 105u128);
    assert_eq(Combinatorics::derangements(5u), 44u128);
    assert_eq(Combinatorics::bell_number(42u), 35742549198872617291353508656626642567u128);
    assert_eq(CombinatoricsChecked::bell_checked(43u).err().unwrap(), CombinatoricsProbError::ERR_COMBINATORICS_PROB_FACTORIAL_OVERFLOW_U128);
    assert_eq(Combinatorics::integer_partitions_count(10u), 42u128);
    assert_eq(Combinatorics::stirling_second(5u, 3u), 25u128);
    assert_eq(Combinatorics::multinomial_coeff(&[3u, 2u, 1u]), 60u128);
    assert_eq(Combinatorics::comb_mod_prime(1000u, 500u, 13u), 0u);          # Lucas: C(11, 12) = 0
    assert_eq(CombinatoricsChecked::combinations_checked(132u, 66u).err().unwrap(), CombinatoricsProbError::ERR_COMBINATORICS_PROB_FACTORIAL_OVERFLOW_U128);
}

$test: "advmath_distribution_moments_and_tests" {
    assert_close(BinomialDist { n: 10u, p: 0.5 }.pmf(3u), 0.1171875, 1e-15, 1e-18);
    assert_close(PoissonDist { lambda: 2.0 }.pmf(3u), 0.18044704431548356, 1e-15, 1e-18);
    assert_close(NormalDist { mu: 0.0, sigma: 1.0 }.cdf(1.96), 0.9750021048517795, 1e-14, 1e-17);
    assert_close(ProbabilitySuite::shannon_entropy(&[0.5, 0.25, 0.25], 2.0), 1.5, 1e-15, 1e-18);
    assert_close(ProbabilitySuite::hoeffding_bound(100u, 0.1, 1.0), 0.2706705664732254, 1e-15, 1e-18);
    assert_close(ProbabilitySuite::chebyshev_tail_bound(2.0), 0.25, 0.0, 1e-15);
    $var: MarkovChain mc <- MarkovChain::new(Mat::from([[0.9, 0.1], [0.5, 0.5]])).unwrap();
    $var: $arr[float64] pi <- mc.stationary_distribution().unwrap();
    assert_close(pi[0], 5.0 / 6.0, 1e-12, 1e-15);
    $var: HypothesisTestReport w <- StatisticalInferenceEngine::welch_t_test(&WELCH_A, &WELCH_B);   # fixtures of 3.2
    assert_close(w.test_statistic, -2.4554, 1e-4, 1e-7);
    assert_close(w.degrees_of_freedom, 24.9885, 1e-4, 1e-7);
    assert_eq(MarkovChain::new(Mat::from([[0.9, 0.2], [0.5, 0.5]])).err().unwrap(), CombinatoricsProbError::ERR_COMBINATORICS_PROB_NON_STOCHASTIC_TRANSITION_ROW);
}

$bench: "advmath_comb_mod_prime_lucas_1e18"(iterations: 100_000, warmup: 1_000) { }
$bench: "advmath_normal_ppf_1m"(iterations: 100, warmup: 5) { }            # AS241, expected < 25 ns/call
$bench: "advmath_nuts_100d_gaussian"(iterations: 5, warmup: 1) { }         # reports ESS/sec and gradient evaluations per draw
```

## 5.5 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source construct | Vetra equivalent | Notes |
| :--- | :--- | :--- |
| Python `math.factorial/comb/perm`, `itertools.permutations/combinations(_with_replacement)`, `sympy.functions.combinatorial` | `factorial_exact/combinations_count/permutations_count`, `iter_permutations/iter_combinations`, `stirling_*`, `bell_number`, `catalan_number` | exact `u128` window with `*_checked` instead of unbounded ints |
| C++ `std::next_permutation`, Rust `itertools::permutations/combinations`, Java Guava `Collections2.permutations`, Commons Math `CombinatoricsUtils` | `next_permutation`, `iter_*`, `CombinatoricsChecked::*` | lazy generators with `$yld` |
| `scipy.stats.<dist>` (`.pdf/.cdf/.ppf/.rvs/.fit/.stats`) | `RvContinuous`/`RvDiscrete` (2A, 2B) | explicit `&mut Rng` instead of `random_state` |
| `scipy.stats.ttest_*`, `mannwhitneyu`, `ks_2samp`, `pearsonr`, `chi2_contingency`, `bootstrap`, `permutation_test` | `SciPyStatsSuite` (2A) | results in `HypothesisTestReport` |
| C++ `<random>` distributions, Rust `rand_distr`, Boost.Math distributions, Java Commons Math `distribution.*`, Apache `RealDistribution` | `Distribution` trait + 2C samplers | quantile/survival functions included, not only sampling |
| Stan / PyMC / `emcee` / `blackjax` NUTS | `sample_mcmc_nuts*`, `NutsConfig`, `ConvergenceDiagnostics` | split-R-hat and bulk/tail ESS as in ArviZ |
| `sklearn.mixture.GaussianMixture`, `sklearn.neighbors.KernelDensity`, `sklearn.metrics.cluster`, `sklearn.feature_selection` | `GaussianMixtureKernel`, `KernelDensityKernel`, `ClusteringEvalMetrics`, `FeatureStatScorer` | kernels only; estimators live in `$std::ml` |
| `scipy.cluster.vq/hierarchy` | `ClusterVQ`, `ClusterHierarchy` | identical linkage-matrix layout (`n-1` rows of `idx1, idx2, dist, count`) |
| `torch.distributions`, TensorFlow Probability `Bijector` | `TorchDistributionEngine`, `BijectorTransform`, `KlRegistry` | reparameterised sampling through the WUBE tape |
| `hmmlearn`, `statsmodels` HMM, `copulas`/`copulae` | `HiddenMarkovModel`, `CopulaModel` | 5.1 |

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advmath-catalog-index.md`](std-advmath-catalog-index.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `binomial`, `stirling`, `partition_count`, `genfunc_coeff` | n,k | bigint | `Overflow` | float log-gamma | [combinatorics](../../adv-math-calc/discrete/math/combinatorics/) , [recurrences-genfuncs](../../adv-math-calc/discrete/math/recurrences-genfuncs/) |
| `discrete_distribution` | params | pmf/cdf | `BadParam` | sampling | [discrete-probability](../../adv-math-calc/discrete/math/discrete-probability/) |
