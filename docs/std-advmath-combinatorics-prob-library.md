# ADVMATH PACKAGE MEMBER: PERMUTATIONS, COMBINATIONS & PROBABILITY THEORY ($std::advmath::combinatorics_prob)

- **NOTE**: Member #7 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::combinatorics_prob`, pairing directly with `<random>` PRNG hardware engines in [`$std::numerics`](std-numerics-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. ENUMERATIVE & ALGORITHMIC COMBINATORICS (`Combinatorics`)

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

# 2. PROBABILITY CALCULUS, BAYESIAN INFERENCE, DISTRIBUTIONS & MARKOV CHAINS (`ProbabilitySuite`)

## 1. Probability Axioms, Information Theory & Concentration Bounds
- **Bayes & Conditional Probability**: Exact Bayes' rule $P(A|B) = \frac{P(B|A)P(A)}{\sum_i P(B|A_i)P(A_i)}$, Conjugate Bayesian updaters (`Beta–Binomial`, `Gamma–Poisson`, `Dirichlet–Multinomial`, `Normal–Normal`), Conditional Independence checkers, Law of Total Probability.
- **Information & Distance Metrics**: Shannon Entropy $H(X)$, Joint/Conditional Entropy, Mutual Information $I(X;Y)$, **Kullback–Leibler Divergence** $D_{\text{KL}}(P \| Q)$, **Jensen–Shannon Distance**, and Bhattacharyya / Total Variation distance.
- **Probability Concentration Inequalities**: Exact analytical tail bounds via **Markov**, **Chebyshev**, **Chernoff**, and **Hoeffding** inequalities, plus Law of Large Numbers (LLN) & Berry–Esseen Central Limit Theorem (CLT) error bounds!

## 2. Analytical Discrete & Continuous Distributions (`Distribution`)
Every distribution implements a uniform interface exposing exact analytical `pmf`/`pdf`, `log_pmf`/`log_pdf`, cumulative `cdf`, survival `sf` ($1 - F(x)$ without cancellation), inverse quantile `ppf`, moment-generating `mgf`, characteristic `cf`, analytical `mean`/`variance`/`skewness`/`kurtosis`/`entropy`, MLE fitting (`fit_mle`), and PRNG sampling bound to `$std::numerics::random`:
- **Discrete**: `BernoulliDist(p)`, `BinomialDist(n, p)`, `MultinomialDist(n, probs)`, `PoissonDist(lambda)`, `GeometricDist(p)`, `NegativeBinomialDist(r, p)`, `HypergeometricDist(N, K, n)`, `DiscreteUniformDist(a, b)`, `ZipfDist(s)`, `CategoricalDist(probs)`.
- **Continuous**: `UniformDist(a, b)`, `NormalDist(mu, sigma)`, `MultivariateNormalDist(mu_vec, cov_mat)`, `LogNormalDist(mu, sigma)`, `ExponentialDist(rate)`, `GammaDist(alpha, beta)`, `BetaDist(alpha, beta)`, `ChiSquaredDist(df)`, `StudentTDist(df)`, `SnedecorFDist(d1, d2)`, `WeibullDist(k, scale)`, `CauchyDist(x0, gamma)`, `LaplaceDist(mu, b)`, `ParetoDist(xm, alpha)`, `RayleighDist(sigma)`, `DirichletDist(alphas)`, `VonMisesDist(mu, kappa)`.

```vetra
$trait: Distribution {
    $fn:"mean"($self_ref) -> float64;
    $fn:"variance"($self_ref) -> float64;
    $fn:"entropy"($self_ref) -> float64;
    $fn:"cdf"($self_ref, float64 x) -> float64;
    $fn:"sf"($self_ref, float64 x) -> float64;
    $fn:"ppf"($self_ref, float64 q) -> float64;
    $fn:"mgf"($self_ref, float64 t) -> float64;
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
    $mtd: "n_step_transition"($self_ref, u64 steps_n) -> Mat[float64];
    $mtd: "stationary_distribution"($self_ref) -> $arr[float64]; # Solves pi * P == pi
    $mtd: "absorbing_fundamental_matrix"($self_ref) -> (Mat[float64] N_inv_I_minus_Q, $arr[float64] expected_steps_to_absorb);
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
    Combinatorics, Distribution, BetaDist, NormalDist, BinomialDist, PoissonDist,
    BayesUpdater, MarkovChain, ProbabilitySuite
};
```

