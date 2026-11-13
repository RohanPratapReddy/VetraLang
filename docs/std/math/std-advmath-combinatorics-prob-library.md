# ADVMATH PACKAGE MEMBER: PERMUTATIONS, COMBINATIONS & PROBABILITY THEORY ($std::advmath::combinatorics_prob)

- **NOTE**: Member #7 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::combinatorics_prob` (complete **`scipy.stats`** parity) and `$std::advmath::cluster` (complete **`scipy.cluster`** `vq` & `hierarchy` parity), pairing directly with `<random>` PRNG hardware engines in [`$std::numerics`](std-numerics-library.md) and [`$std::linalg::random`](std-matrix-tensor-library.md).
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
    Combinatorics, Distribution, BetaDist, NormalDist,
    BinomialDist, PoissonDist, BayesUpdater, MarkovChain,
    RvContinuous, RvDiscrete, RvHistogram, CensoredData, QmcEngine, Sobol, Halton, LatinHypercube, PoissonDisk,
    GaussianKDE, SciPyStatsSuite, ClusterVQ, ClusterHierarchy, ClusterNode, DisjointSet,
    GaussianMixtureKernel, ClusteringEvalMetrics, FeatureStatScorer, KernelDensityKernel,
    TorchDistributionEngine, BijectorTransform, KlRegistry,
    ProbabilitySuite, CopulaModel, McmcSamplerMethod, HypothesisTestReport,
    HiddenMarkovModel, CombinatoricsProbError, $state_prob_model_uninitialized, $state_prob_combinatorial_enumerating,
    $state_prob_bayesian_conjugate_updating, $state_prob_mcmc_hmc_leapfrog, $state_prob_markov_ergodic_power, $state_prob_posterior_converged,
    $state_prob_improper_distribution_fault, ProbabilityAndMcmcStateMachine, execute_nuts_hmc_posterior_pipeline
};
```

## 2A. Complete `scipy.stats` (`$std::advmath::combinatorics_prob`) & `scipy.cluster` (`$std::advmath::cluster`) Parity

```vetra
$trait: RvContinuous { $fn:"pdf"(&self, float64 x) -> float64; $fn:"logpdf"(&self, float64 x) -> float64; $fn:"cdf"(&self, float64 x) -> float64; $fn:"sf"(&self, float64 x) -> float64; $fn:"ppf"(&self, float64 q) -> float64; $fn:"isf"(&self, float64 q) -> float64; $fn:"moment"(&self, u32 n) -> float64; $fn:"stats"(&self, str moments <- "mv") -> $arr[float64]; $fn:"fit"(&self, &$arr[float64] data) -> $arr[float64]; }
$trait: RvDiscrete   { $fn:"pmf"(&self, i64 k) -> float64; $fn:"logpmf"(&self, i64 k) -> float64; $fn:"cdf"(&self, i64 k) -> float64; $fn:"ppf"(&self, float64 q) -> i64; $fn:"expect"(&self) -> float64; }
$struct: RvHistogram { $arr[float64] hist; $arr[float64] bin_edges; } # Empirical distribution over binned histogram
$struct: CensoredData { $arr[float64] uncensored; $arr[float64] left; $arr[float64] right; $arr[(float64, float64)] interval; }

# Full scipy.stats Distribution Families:
# - Continuous (100+): norm, t, chi2, f, gamma, beta, expon, lognorm, weibull_min/max, pareto, cauchy, laplace, logistic,
#   gumbel_l/r, genextreme, skewnorm, studentized_range, dirichlet, wishart, invwishart, multivariate_normal, multivariate_t, matrix_normal
# - Discrete (20+): binom, poisson, geom, nbinom, hypergeom, randint, bernoulli, boltzmann, planck, skellam, zipf, multinomial

$trait: QmcEngine { $fn:"random"(&mut self, usize n <- 1u) -> Mat[float64]; $fn:"fast_forward"(&mut self, usize n) -> &mut Self; $fn:"reset"(&mut self) -> &mut Self; }
$cls: ($name <- "Sobol"; $impl <- "QmcEngine") { $mtd: "random_base2"($mut self, u32 m) -> Mat[float64]; }
$cls: ($name <- "Halton"; $impl <- "QmcEngine") {}
$cls: ($name <- "LatinHypercube"; $impl <- "QmcEngine") {}
$cls: ($name <- "PoissonDisk"; $impl <- "QmcEngine") { $mtd: "fill_space"($mut self) -> Mat[float64]; }

$cls: ($name <- "GaussianKDE") {
    $static $method: "new"(&Mat[float64] dataset, Option[float64] bw_method <- None) -> GaussianKDE;
    $mtd: "evaluate"($self_ref, &Mat[float64] points) -> $arr[float64];
    $mtd: "resample"($self_ref, usize size) -> Mat[float64];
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
    $mtd: "is_leaf"($self_ref) -> bool;
    $mtd: "pre_order"($self_ref) -> $arr[usize];
}

$cls: ($name <- "DisjointSet") {
    $mtd: "add"($mut self, usize x) -> void;
    $mtd: "merge"($mut self, usize x, usize y) -> bool;
    $mtd: "connected"($self_ref, usize x, usize y) -> bool;
    $mtd: "subsets"($self_ref) -> $arr[$arr[usize]];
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
    $fn:"forward"(&self, &Mat[float64] x) -> Mat[float64];
    $fn:"inverse"(&self, &Mat[float64] y) -> Mat[float64];
    $fn:"log_abs_det_jacobian"(&self, &Mat[float64] x, &Mat[float64] y) -> $arr[float64]; # Exp, Sigmoid, Affine, StickBreaking, Tanh, Softplus, LowerCholesky, ComposeTransform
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

---

# 3. HAMILTONIAN MONTE CARLO (`NUTS`), COPULAS, HYPOTHESIS TESTS & FORMAL `$stmac` SPECIFICATION

## 1. No-U-Turn Sampler (`NUTS` / `HMC`), Copulas & Frequentist/Bayesian Hypothesis Testing
- **Hamiltonian Monte Carlo (`NUTS`) & Sequential Monte Carlo (`SMC`)**: Uses `RevTape` reverse-mode automatic differentiation gradients $\nabla_\theta \ln p(\theta | \mathcal{D})$ with symplectic leapfrog integration and Gelman–Rubin $\hat{R}$ / Effective Sample Size (`ESS`) diagnostics!
- **Copulas (`CopulaModel`) & Hypothesis Testing (`HypothesisTestReport`)**: Gaussian, Student-$t$, Clayton, Gumbel, and Frank copulas (Sklar's theorem); Welch's $t$-test, Mann–Whitney $U$, Kolmogorov–Smirnov two-sample test, Pearson $\chi^2$, and Shapiro–Wilk normality test.

```vetra
$enum: McmcSamplerMethod      { MetropolisHastings, SliceSampler, HamiltonianHMC, NoUTurnNuts, AffineInvariantEnsemble }
$enum: CopulaFamily           { GaussianCopula, StudentTCopula, ClaytonArchimedean, GumbelArchimedean, FrankArchimedean }
@error_band("E12080..E12099")
$enum: CombinatoricsProbError { NegativeProbabilityOrUnnormalized,FactorialOverflowU128, NonStochasticTransitionRow, McmcDivergentEnergyTransition }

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

$stmac: ProbabilityAndMcmcStateMachine {
    $states: {
        $state_prob_model_uninitialized,
        $state_prob_combinatorial_enumerating,
        $state_prob_bayesian_conjugate_updating,
        $state_prob_mcmc_hmc_leapfrog,
        $state_prob_markov_ergodic_power,
        $state_prob_posterior_converged,
        $state_prob_improper_distribution_fault
    };
    $initial: $state_prob_model_uninitialized;
    $terminal: { $state_prob_posterior_converged, $state_prob_improper_distribution_fault };

    $trans: $state_prob_model_uninitialized -> $state_prob_improper_distribution_fault : "probabilities_negative_or_sum_not_unity";
    $trans: $state_prob_model_uninitialized -> $state_prob_combinatorial_enumerating : "init_steinhaus_johnson_trotter_or_lucas";
    $trans: $state_prob_combinatorial_enumerating -> $state_prob_posterior_converged : "enumeration_or_exact_count_completed";
    $trans: $state_prob_model_uninitialized -> $state_prob_bayesian_conjugate_updating : "apply_exact_conjugate_prior_update";
    $trans: $state_prob_bayesian_conjugate_updating -> $state_prob_posterior_converged : "posterior_hyperparameters_updated";
    $trans: $state_prob_model_uninitialized -> $state_prob_mcmc_hmc_leapfrog : "warmup_dual_averaging_mass_matrix";
    $trans: $state_prob_mcmc_hmc_leapfrog -> $state_prob_posterior_converged : "r_hat_below_1_01_and_ess_sufficient";
    $trans: $state_prob_model_uninitialized -> $state_prob_markov_ergodic_power : "solve_stationary_left_eigenvector_pi";
    $trans: $state_prob_markov_ergodic_power -> $state_prob_posterior_converged : "ergodic_stationary_distribution_converged";
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "execute_nuts_hmc_posterior_pipeline"(Fn[float64(&$arr[float64])] log_prob, &$arr[float64] init_theta) -> Result[McmcChainSummary, CombinatoricsProbError] {
    $ret StatisticalInferenceEngine::sample_mcmc_nuts(log_prob, init_theta, 1000u, 500u);
}
```

---

# 5. COMPLETE API REFERENCE ADDENDUM — COPULAS, HMM, EDGE CASES & BENCHMARKS

## 1. Missing Structs (`CopulaModel`, `HiddenMarkovModel`) & Checked Combinatorics

```vetra
$cls: "CopulaModel" {
    $attr: family: CopulaFamily;
    $attr: dim: u32;
    $attr: theta_or_corr: Mat[float64];
    $mtd: "fit"(&Mat[float64] u_uniform, CopulaFamily family) -> Result[CopulaModel, CombinatoricsProbError];
    $mtd: "pdf"($self_ref, &Mat[float64] u) -> $arr[float64];
    $mtd: "sample"($self_ref, u64 n_samples, u64 seed <- 0u) -> Mat[float64];
}

$cls: "HiddenMarkovModel" {
    $attr: start_prob: $arr[float64];
    $attr: trans_mat: Mat[float64];
    $attr: emission_params: Mat[float64];
    $mtd: "viterbi"($self_ref, &$arr[u32] obs) -> ($arr[u32] state_seq, float64 log_prob);
    $mtd: "forward_backward"($self_ref, &$arr[u32] obs) -> (Mat[float64] gamma_posteriors, float64 log_likelihood);
}

$fn:"factorial_checked"(u64 n) -> Result[u128, CombinatoricsProbError]; # Err(FactorialOverflowU128) for n > 34
$fn:"combinations_checked"(u64 n, u64 k) -> Result[u128, CombinatoricsProbError];
```

## 2. Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / `CombinatoricsProbError` | Notes |
| :--- | :--- | :--- |
| `factorial_checked(n > 34)` | `Err(FactorialOverflowU128)` | `34! < 2^128 < 35!`; use `lgamma(n + 1.0)` for `n > 34` |
| `MarkovChain` row sum `!= 1.0 +- 1e-9` or `< 0` | `NonStochasticTransitionRow` | Audited on construction |
| `kl_divergence(P, Q)` where `P[i] > 0 && Q[i] == 0` | `+Inf` | `0 * log(0 / q) == 0` by convention |
| `Combinatorics::comb_mod_prime` | `O(p_digits * log p)` via Lucas theorem | Exact for arbitrarily large `n, k` |
| `ClusterVQ::kmeans` | `O(N * K * D * iter)` | SIMD-accelerated Euclidean distance in `$vmem.$tier0_cache` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CombinatoricsProbError` -> `@error_band("E12080..E12099")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `Combinatorics`, `ProbabilitySuite`, `SciPyStatsSuite`, and `ClusterHierarchy` are stateless & `$sync`-safe; `QmcEngine` (`Sobol`, `Halton`) mutates its internal counter (`&mut self`) and should be cloned/fast-forwarded per `$worker_pool` lane.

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

