# MELLIN TRANSFORM TREE CONTAINER — `MellinTree` (`$std::tree::mellin`) : A FROZEN SCALE-INVARIANT INTEGRAL TRANSFORM TREE OVER `mellin-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::mellin` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc` tree suite.
- **NOTE**: Its leaves are **exactly the 371 entries** of [`mellin-transforms.md`](./mellin-transforms.md) (264 table rows + 107 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a function on `(0, inf)` or a harmonic/Dirichlet sum, what is its Mellin transform `M{f}(s)`, its fundamental strip `alpha < Re(s) < beta`, its Bromwich inverse, and its small/large-argument asymptotics?"*

```mermaid
flowchart LR
    CAT["mellin-transforms.md<br/>(371 entries)"] --> BLD["MellinTreeBuilder"] --> BIN[".vmel (mmap, CRC32C)"] --> TREE["MellinTree"] --> EMIT["MellinEmitter / MellinBarnesResidue"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **5 Parts**, **13 Chapters**, **24 Groups**, **371 Leaves** (107 rules + 264 rows), **43 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **6320 B (~6.2 KiB)**; Cold (Tier 4) = 16N: 5936 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: MellinKind : u8 { DefinitionStrip = 0, OperationalRule = 1, ElementaryPair = 2, SpecialFunctionPair = 3, HarmonicDirichletSum = 4, AsymptoticMellinBarnes = 5, WedgePDE = 6, FoxHMeijerG = 7 }
$struct: MellinLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: MellinBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: MellinLeafCold { u32 lhs_str_off; u32 rhs_str_off; u32 source_line; u16 flags; u8 domain_tag; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, EMISSION & `.vmel` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`MellinEpochGuard`); `.vmel` magic `"VMEL"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8311..E8318`)
```vetra
$struct: $state_meltree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_meltree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_meltree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_meltree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_meltree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_meltree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_meltree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "mellin_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_meltree_empty;
    $transition: ($from <- &$state_meltree_empty,          $to <- &$state_meltree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_meltree_ingesting; }
    $transition: ($from <- &$state_meltree_ingesting,      $to <- &$state_meltree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_meltree_canonicalizing; }
    $transition: ($from <- &$state_meltree_canonicalizing, $to <- &$state_meltree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_meltree_phf_building; }
    $transition: ($from <- &$state_meltree_phf_building,   $to <- &$state_meltree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_meltree_frozen_ready; }
    $transition: ($from <- &$state_meltree_empty,          $to <- &$state_meltree_mmap_readonly,  $guard <- (bin_opened == true))             { $current_state <- &$state_meltree_mmap_readonly; }
    $transition: ($from <- &$state_meltree_mmap_readonly,  $to <- &$state_meltree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_meltree_corrupted; }
}
$struct: MellinRuleNotFound        { u32 code <- 8311u; str error_id <- "E8311"; str head; str message; }
$struct: MellinDomainViolation     { u32 code <- 8312u; str error_id <- "E8312"; u32 leaf; str detail; str message; }
$struct: MellinCatalogCorruptError { u32 code <- 8318u; str error_id <- "E8318"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, MellinKind },
    $struct: { MellinLeafHot, MellinBranchRecord, MellinLeafCold,
               $state_meltree_empty, $state_meltree_ingesting, $state_meltree_canonicalizing, $state_meltree_phf_building, $state_meltree_frozen_ready, $state_meltree_mmap_readonly, $state_meltree_corrupted,
               MellinRuleNotFound, MellinDomainViolation, MellinCatalogCorruptError },
    $stmac:  { mellin_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`laplace-transforms.md`](../laplacian/laplace-transforms.md), [`fourier-transforms.md`](../fourier/fourier-transforms.md), [`residues.md`](../../calculus/residues/residues.md), [`mellin-transforms.md`](./mellin-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Definition, Fundamental Strip, Operational Rules & Transform Pairs)** | 0 | 28 | 28 |
| P01.C01 | Core Mellin Definitions & Operational Rules | 0 | 12 | 12 |
| P01.C02 | Mellin Transform Pairs Table | 12 | 28 | 16 |
| **P02** | **MELLIN-BARNES INTEGRALS, RAMANUJAN MASTER THEOREM, HARMONIC SUMS & WEDGE PDES** | 28 | 36 | 8 |
| P02.C01 | Advanced Mellin Asymptotic & Analytic Theorems | 28 | 32 | 4 |
| P02.C02 | Advanced Mellin Table | 32 | 36 | 4 |
| **P03** | **DEFINITION, FUNDAMENTAL STRIP, INVERSION THEOREMS AND TRANSFORM RELATIONS** | 36 | 218 | 182 |
| P03.C01 | Core Rules | 36 | 55 | 19 |
| P03.C02 | Mellin Operational Rules | 55 | 78 | 23 |
| P03.C03 | Extended Mellin Transform Pairs Table | 78 | 174 | 96 |
| P03.C04 | Additional Elementary and Logarithmic Pairs Table | 174 | 188 | 14 |
| P03.C05 | Statistical Physics and Theta-Type Mellin Values Table | 188 | 203 | 15 |
| P03.C06 | Worked Operational Applications Table | 203 | 218 | 15 |
| **P04** | **NUMERICS, SIGNAL AND IMAGE PROCESSING, MACHINE LEARNING AND ANALYTIC NUMBER THEORY** | 218 | 351 | 133 |
| P04.C01 | Core Rules | 218 | 247 | 29 |
| P04.C02 | Dirichlet Series, Probability, Transform Relations, Finance, Mellin-Barnes and Harmonic Sum Table | 247 | 351 | 104 |
| **P05** | **ZETA REGULARIZATION, EULER-MACLAURIN, SADDLE-POINT INVERSION AND FURTHER THEOREMS** | 351 | 371 | 20 |
| P05.C01 | Core Rules | 351 | 371 | 20 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `mellin-transforms.md`, 444 lines, SHA-256 `78b725162238403e1ed6ccf6e65c2639d84ea5ccaa7045779fec815f09c912cf` |
| Table rows parsed | 264 |
| Rule lines parsed | 107 |
| **Leaves emitted below** | **371** |
| Source pipe-lines accounted for | 295 = 264 rows + 107 rule rows + 7 header rows + 7 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 371 of 371 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Definition, Fundamental Strip, Operational Rules & Transform Pairs)  (leaves 0..27)


#### P01.C01 Core Mellin Definitions & Operational Rules  (leaves 0..11, 12 leaves)

> Scope: Exhaustive catalog of Mellin transforms and inverse Mellin transforms: definition, fundamental strip of holomorphy, pointwise and L**2 inversion (Bromwich, Plancherel, Parseval), relations to the bilateral Laplace, Fourier, Laplace, Stieltjes, Hankel and cosine/sine transforms and to Dirichlet series, operational properties (scaling, power and logarithm multiplication, x -> 1/x, power substitution, Euler operator, derivative and integral rules, multiplicative convolution, correlation and product theorems, strip translation, analytic continuation and pole-to-asymptotics dictionary), a numerically checked pair table (powers and truncated powers, rational and algebraic functions, logarithms and inverse trigonometric functions, exponentials, Gaussians, erf/erfc, trigonometric and hyperbolic kernels, Bose-Einstein/Fermi-Dirac/theta kernels, Gamma/Beta/zeta/eta/Lerch/polylogarithm, Bessel J/Y/I/K, Struve, Airy, exponential integrals, hypergeometric 1F1/2F1/0F1, Meijer G and Fox H, orthogonal polynomial weights), Dirichlet series of arithmetic functions (mu, phi, sigma_k, Lambda, d, 1/zeta) with Perron's formula and the prime/divisor/partition asymptotics, Mellin-Barnes integrals, Barnes lemmas and Ramanujan's master theorem, harmonic sums and Flajolet-Odlyzko type asymptotics, Lindelof/Phragmen-Lindelof convexity, probability (products, ratios, moments, Zipf/power-law/log-normal/Gamma/Beta/Weibull/Pareto/stable laws), PDE (wedge, Euler and crack problems), finance (Black-Scholes, Asian options, Dufresne), analytic number theory (Riemann xi, Hecke), fast Mellin transform and Fourier-Mellin image descriptors, scale-equivariant machine learning, multidimensional and distributional Mellin transforms, zeta regularization and Paley-Wiener/Hardy-Titchmarsh type theorems.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `df378ea9` | `Rule` | `Forward Mellin Transform` | `M{f}(s) = F(s) = int_(0..inf) x**(s - 1) * f(x) dx, analytic in fundamental strip alpha < Re(s) < beta` |
| 1 | `a7afc2d8` | `Rule` | `Inverse Mellin Transform (Bromwich)` | `f(x) = (1 / (2*pi*i)) * int_(c - i*inf..c + i*inf) x**(-s) * F(s) ds (c in (alpha, beta))` |
| 2 | `daa39e5f` | `Rule` | `Bilateral Laplace & Fourier Equivalence` | `sub x = e**(-t) => M{f}(s) = L_B{f(e**(-t))}(s) = F{f(e**(-t))}(-i*s)` |
| 3 | `b110859c` | `Rule` | `Linearity` | `M{a*f + b*g}(s) = a*F(s) + b*G(s) on intersection of strips` |
| 4 | `90511249` | `Rule` | `Scaling Property (a > 0)` | `M{f(a*x)}(s) = a**(-s) * F(s) (strip unchanged)` |
| 5 | `bcad575f` | `Rule` | `Power Multiplication (Shift in s)` | `M{x**a * f(x)}(s) = F(s + a) (strip shifted: alpha - Re(a) < Re(s) < beta - Re(a))` |
| 6 | `4649f8aa` | `Rule` | `Argument Power (p != 0)` | `M{f(x**p)}(s) = (1 / abs(p)) * F(s / p) (x**(-1) gives F(-s), strip (-beta, -alpha))` |
| 7 | `981c958f` | `Rule` | `Euler Differential Operator` | `M{(x * d/dx)**n f(x)}(s) = (-s)**n * F(s) (provided boundary terms vanish)` |
| 8 | `83f1aab7` | `Rule` | `n-th Derivative Rule` | `M{f^(n)(x)}(s) = (-1)**n * (Gamma(s)/Gamma(s - n)) * F(s - n)` |
| 9 | `d125ec6b` | `Rule` | `Integration Rule` | `M{int_(0..x) f(t) dt}(s) = -(1/s) * F(s + 1); M{int_(x..inf) f(t) dt}(s) = (1/s) * F(s + 1)` |
| 10 | `d062c6a8` | `Rule` | `Multiplicative Mellin Convolution` | `(f *_* g)(x) = int_(0..inf) f(t)*g(x/t)*(dt/t) => M{f *_* g}(s) = F(s)*G(s)` |
| 11 | `30e1a247` | `Rule` | `Parseval-Mellin Formula` | `int_(0..inf) f(x)*g(x) dx = (1/(2*pi*i)) * int_(c - i*inf..c + i*inf) F(s)*G(1 - s) ds` |


#### P01.C02 Mellin Transform Pairs Table  (leaves 12..27, 16 leaves)

| ord | key | kind | expression | Mellin transform M{f}(s) & fundamental strip |
|---:|:---|:---|:---|:---|
| | | | **Elementary & Algebraic Pairs** | |
| 12 | `8e780c6d` | `Row` | `Delta impulse delta(x - x_0) (x_0 > 0)` | `x_0**(s - 1), entire in C` |
| 13 | `61407ec4` | `Row` | `Truncated power x**a * H(1 - x)` | `1 / (s + a), Re(s) > -Re(a)` |
| 14 | `0b3d8a62` | `Row` | `Tail power x**a * H(x - 1)` | `-1 / (s + a), Re(s) < -Re(a)` |
| 15 | `da28d0fd` | `Row` | `(1 + x)**(-1)` | `pi / sin(pi*s), 0 < Re(s) < 1` |
| 16 | `61bddd9d` | `Row` | `(1 + x)**(-a) (Re(a) > 0)` | `B(s, a - s) = Gamma(s)*Gamma(a - s)/Gamma(a), 0 < Re(s) < Re(a)` |
| 17 | `28e814f5` | `Row` | `(1 - x)**(a - 1) * H(1 - x) (Re(a) > 0)` | `B(s, a) = Gamma(s)*Gamma(a)/Gamma(s + a), Re(s) > 0` |
| 18 | `b914898a` | `Row` | `ln(1 + x)` | `pi / (s * sin(pi*s)), -1 < Re(s) < 0` |
| | | | **Exponential, Trigonometric & Zeta Pairs** | |
| 19 | `e4e71e4b` | `Row` | `e**(-a*x) (Re(a) > 0)` | `a**(-s) * Gamma(s), Re(s) > 0 (Cahen-Mellin integral)` |
| 20 | `41eda2d7` | `Row` | `e**(-a*x**2) (a > 0)` | `(1/2) * a**(-s/2) * Gamma(s/2), Re(s) > 0` |
| 21 | `62f9a945` | `Row` | `sin(a*x) (a > 0)` | `a**(-s) * Gamma(s) * sin(pi*s / 2), -1 < Re(s) < 1` |
| 22 | `a3a08108` | `Row` | `cos(a*x) (a > 0)` | `a**(-s) * Gamma(s) * cos(pi*s / 2), 0 < Re(s) < 1` |
| 23 | `ea9564c0` | `Row` | `(e**x - 1)**(-1) (Bose-Einstein)` | `Gamma(s) * zeta(s), Re(s) > 1` |
| 24 | `6693e198` | `Row` | `(e**x + 1)**(-1) (Fermi-Dirac)` | `(1 - 2**(1 - s)) * Gamma(s) * zeta(s), Re(s) > 0` |
| | | | **Special Function Pairs** | |
| 25 | `59d5387d` | `Row` | `Bessel J_nu(a*x) (a > 0)` | `(2**(s-1) * a**(-s) * Gamma((s+nu)/2)) / Gamma((nu-s)/2 + 1), -Re(nu) < Re(s) < 3/2` |
| 26 | `6b77fae7` | `Row` | `Modified Bessel K_nu(a*x) (a > 0)` | `2**(s-2) * a**(-s) * Gamma((s+nu)/2) * Gamma((s-nu)/2), Re(s) > abs(Re(nu))` |
| 27 | `977f3cc4` | `Row` | `Complementary error function erfc(x)` | `Gamma((s + 1)/2) / (sqrt(pi) * s), Re(s) > 0` |


### Part P02 — MELLIN-BARNES INTEGRALS, RAMANUJAN MASTER THEOREM, HARMONIC SUMS & WEDGE PDES  (leaves 28..35)


#### P02.C01 Advanced Mellin Asymptotic & Analytic Theorems  (leaves 28..31, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 28 | `73d6f474` | `Rule` | `Ramanujan's Master Theorem` | `if f(x) = sum_(k=0..inf) (phi(k)/k!)*(-x)**k near 0, then M{f}(s) = Gamma(s)*phi(-s)` |
| 29 | `02539b08` | `Rule` | `Singularity-to-Asymptotics Dictionary: pole of order m+1 of F(s) at s = s_0 left of strip contributes (-1)**m/m! * res * x**(-s_0) * (ln x)**m as x` | `0+` |
| 30 | `72bcc1c7` | `Rule` | `Harmonic Sum Theorem` | `M{sum_k lambda_k * f(mu_k * x)}(s) = (sum_k lambda_k * mu_k**(-s)) * F(s) (separates weights & base)` |
| 31 | `9d53a813` | `Rule` | `Mellin-Barnes Representation` | `express hypergeometric, Meijer G, and Fox H functions as Bromwich integrals of Gamma products` |


#### P02.C02 Advanced Mellin Table  (leaves 32..35, 4 leaves)

| ord | key | kind | expression | transform / expansion / application |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 32 | `806422dd` | `Row` | `Wedge / Sector Laplace PDE r**2*u_rr + r*u_r + u_(tt) = 0` | `Mellin wrt r transforms to U_tt + s**2 * U = 0 (simple ODE in angle theta)` |
| 33 | `f3262227` | `Row` | `Meijer G-function G_(p,q)^(m,n)(x \| a_p; b_q)` | `inverse Mellin of prod Gamma(b_j+s)*prod Gamma(1-a_j-s) / (prod Gamma(1-b_j-s)*prod Gamma(a_j+s))` |
| 34 | `de33e702` | `Row` | `Jacobi theta function theta(t) = sum_(n>=1) e**(-n**2*pi*t)` | `M{theta}(s) = pi**(-s) * Gamma(s) * zeta(2*s) (proves Riemann zeta functional equation)` |
| 35 | `1eca7bb8` | `Row` | `Binary divide-and-conquer / trie harmonic sum` | `M{sum_(k>=0) f(2**k * x)}(s) = F(s) / (1 - 2**(-s)) (oscillatory log-periodic poles at 2*pi*i*k/ln 2)` |


### Part P03 — DEFINITION, FUNDAMENTAL STRIP, INVERSION THEOREMS AND TRANSFORM RELATIONS  (leaves 36..217)


#### P03.C01 Core Rules  (leaves 36..54, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 36 | `aac479a6` | `Rule` | `Fundamental Strip` | `the set of s = sigma + i*t for which int_0^inf x**(sigma - 1)*abs(f(x)) dx < inf is a vertical strip alpha < Re(s) < beta (possibly empty or a half-plane); the strip is determined by the behavior of f at 0 (f = O(x**(-alpha - eps))) and at infinity (f = O(x**(-beta + eps)))` |
| 37 | `f58703e0` | `Rule` | `Analyticity: F(s) = M{f}(s) is holomorphic in the open fundamental strip, and F(sigma + i*t)` | `0 as abs(t) -> inf uniformly on compact sigma-intervals (Riemann-Lebesgue lemma for the Mellin transform)` |
| 38 | `9f938bbf` | `Rule` | `Empty Strip Examples` | `f = 1 and f = e**x have no fundamental strip (no s with convergence); f = sin(x) and f = cos(x) are transformable only in conditionally convergent or Abel-summed senses` |
| 39 | `5dcaecfa` | `Rule` | `Two-Sided Behavior and Strip` | `f(x) ~ c_0*x**(a) at 0 and f(x) ~ c_inf*x**(-b) at infinity gives strip -a < Re(s) < b; the poles of F at s = -a and s = b with residues c_0 and -c_inf` |
| 40 | `b6a53f12` | `Rule` | `Pointwise Inversion Theorem` | `f piecewise smooth (locally of bounded variation) on (0, inf) and x**(c - 1)*f(x) in L**1((0, inf), dx) => (f(x+) + f(x-))/2 = (1/(2*pi*i)) lim_(T->inf) int_(c-i*T)^(c+i*T) F(s)*x**(-s) ds; absolutely convergent when F(c + i*t) in L**1(dt)` |
| 41 | `8ca58bc6` | `Rule` | `Inversion Contour Independence` | `the inverse integral is independent of c in (alpha, beta); shifting the contour across poles of the continuation of F adds residues x**(-s_j) (asymptotic expansions of f)` |
| 42 | `5aef1cfb` | `Rule` | `Mellin-Plancherel Theorem` | `M is a unitary map (up to the factor 1/sqrt(2*pi)) from L**2((0, inf), x**(2*c - 1) dx) onto L**2(Re(s) = c); int_0^inf abs(f(x))**2*x**(2*c - 1) dx = (1/(2*pi)) int_(-inf)^inf abs(F(c + i*t))**2 dt (c = 1/2 is the unitary line for L**2(dx))` |
| 43 | `9be9c5e2` | `Rule` | `Mellin-Parseval Formula (General Line)` | `int_0^inf f(x)*g(x)*x**(c - 1) dx = (1/(2*pi*i)) int_(Re(s) = c') F(s)*G(c - s) ds with c' and c - c' in the respective strips` |
| 44 | `e69ba753` | `Rule` | `Hausdorff-Young for the Mellin Transform` | `f in L**p((0, inf), x**(p*c - 1) dx), 1 <= p <= 2 => F(c + i*t) in L**q(dt), 1/p + 1/q = 1, with norm bound inherited from the Fourier transform in the logarithmic variable` |
| 45 | `e7b1f10e` | `Rule` | `Mellin as Bilateral Laplace Transform` | `with x = e**(-t), M{f}(s) = int_(-inf)^inf f(e**(-t))*e**(-s*t) dt = L_B{f(e**(-t))}(s); strips correspond to regions of convergence` |
| 46 | `231624c4` | `Rule` | `Mellin as Fourier Transform` | `F(c + i*w) = F_t{f(e**(-t))*e**(-c*t)}(w) with F_t{g}(w) = int g(t)*e**(-i*w*t) dt (exponentially weighted Fourier transform in the logarithmic variable)` |
| 47 | `fd41069a` | `Rule` | `Mellin-Dirichlet Series Relation` | `for A(s) = sum_(n>=1) a_n*n**(-s) and F(x) = sum_n a_n*f(n*x): M{F}(s) = A(s)*M{f}(s) (Dirichlet series of the weights times the Mellin transform of the base function); Perron: A(s)/s = M{sum_n a_n*H(1 - n*x)}(s)` |
| 48 | `53f1fcc3` | `Rule` | `Mellin-Laplace Relation: M{L f}(s) = Gamma(s)*M{f}(1 - s) where (L f)(p) = int_0^inf e**(-p*x)*f(x) dx; Laplace transform = Mellin multiplier Gamma(s) after reflection s` | `1 - s` |
| 49 | `2c596104` | `Rule` | `Mellin-Stieltjes Relation` | `M{S f}(s) = (pi/sin(pi*s))*M{f}(1 - s) for the Stieltjes transform (S f)(y) = int_0^inf f(x)/(x + y) dx (0 < Re(s) < 1)` |
| 50 | `0ada95d7` | `Rule` | `Mellin-Fourier Cosine and Sine Relations` | `M{F_c f}(s) = Gamma(s)*cos(pi*s/2)*M{f}(1 - s) and M{F_s f}(s) = Gamma(s)*sin(pi*s/2)*M{f}(1 - s) (cosine and sine transforms are Mellin multipliers)` |
| 51 | `16e39c6a` | `Rule` | `Mellin-Hankel Relation` | `M{H_nu f}(s) = 2**(s-1)*Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) * M{f}(2 - s) for H_nu f(k) = int_0^inf f(r)*J_nu(k*r)*r dr` |
| 52 | `d752d209` | `Rule` | `Fourier-Mellin Transform` | `for f(r, theta) in polar coordinates, FM_f(s, m) = int_0^inf int_0^(2*pi) f(r, theta)*r**(s - 1)*e**(-i*m*theta) dtheta dr; scaling f(a*r, theta + alpha) multiplies it by a**(-s)*e**(-i*m*alpha)` |
| 53 | `f34618fa` | `Rule` | `Multidimensional Mellin Transform` | `F(s_1, ..., s_n) = int_(R_+**n) x_1**(s_1 - 1) ... x_n**(s_n - 1)*f(x_1, ..., x_n) dx; strip becomes a tube domain in C**n; applies to products of independent variables, Mellin convolution in n variables` |
| 54 | `0699d194` | `Rule` | `Mellin Transform of Distributions` | `M{delta(x - a)}(s) = a**(s - 1) (entire); M{delta**(k)(x - a)}(s) = (-1)**k*(s - 1)(s - 2) ... (s - k)*a**(s - 1 - k); regularized by test functions of the form x**(s - 1) in D(0, inf); extends to the Zemanian-type space (Mellin analogue of the Fourier-Laplace transform of Schwartz distributions)` |


#### P03.C02 Mellin Operational Rules  (leaves 55..77, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 55 | `68452067` | `Rule` | `Scaling Property (Both Directions)` | `M{f(a*x)}(s) = a**(-s)*F(s) and M{f(x/a)}(s) = a**s*F(s) for a > 0 (strip unchanged)` |
| 56 | `258acff6` | `Rule` | `Power Scaling (Dilation by Power)` | `M{f(x**p)}(s) = (1/abs(p))*F(s/p) (p != 0; the strip (alpha, beta) of F becomes p*(alpha, beta), reflected for p < 0)` |
| 57 | `90afde23` | `Rule` | `Inversion x -> 1/x` | `M{f(1/x)}(s) = F(-s); strip (-beta, -alpha)` |
| 58 | `a47b92fc` | `Rule` | `Power Multiplication` | `M{x**a*f(x)}(s) = F(s + a) (strip shifted by -a); a may be complex` |
| 59 | `436bb17e` | `Rule` | `Logarithm Multiplication` | `M{(ln x)**n * f(x)}(s) = F**(n)(s) (derivative in s); e.g. M{ln(x)*e**(-x)}(s) = Gamma'(s) = Gamma(s)*psi(s)` |
| 60 | `7c948ac5` | `Rule` | `Euler Operator: M{x*f'(x)}(s) = -s*F(s) provided x**s*f(x)` | `0 at both ends; M{(x*d/dx)**n f}(s) = (-s)**n*F(s)` |
| 61 | `e581b9ee` | `Rule` | `Euler Operator with Shifted Parameter` | `M{(x*d/dx + a)*f}(s) = (a - s)*F(s); M{prod_(j=1..n) (x*d/dx + a_j) f}(s) = prod (a_j - s)*F(s)` |
| 62 | `e03bcabe` | `Rule` | `Derivative Rule` | `M{f'(x)}(s) = -(s - 1)*F(s - 1) (boundary terms vanish); M{f^(n)(x)}(s) = (-1)**n*(Gamma(s)/Gamma(s - n))*F(s - n)` |
| 63 | `4e5c9d1f` | `Rule` | `Weighted Derivative Rule` | `M{x**n*f^(n)(x)}(s) = (-1)**n*(Gamma(s + n)/Gamma(s))*F(s) = (-1)**n*s*(s + 1) ... (s + n - 1)*F(s) (Mellin symbol of the Cauchy-Euler operators)` |
| 64 | `aa709151` | `Rule` | `Second-Order Euler Operator` | `M{x**2*f''(x)}(s) = s*(s + 1)*F(s), M{x*f'(x)}(s) = -s*F(s), so M{x**2*f'' + a*x*f' + b*f}(s) = (s**2 + (1 - a)*s + b)*F(s)` |
| 65 | `636ce0ce` | `Rule` | `Integration Rule (From 0)` | `M{int_0^x f(t) dt}(s) = -(1/s)*F(s + 1), valid when s + 1 lies in the strip of f and Re(s) < 0` |
| 66 | `6efc112f` | `Rule` | `Integration Rule (To Infinity)` | `M{int_x^inf f(t) dt}(s) = (1/s)*F(s + 1) (Re(s) > 0)` |
| 67 | `6990058f` | `Rule` | `Integration Rule with Weight` | `M{(1/x) int_0^x f(t) dt}(s) = F(s)/(1 - s) (Hardy operator symbol), M{int_x^inf f(t) dt/t}(s) = F(s)/s` |
| 68 | `49bd4e23` | `Rule` | `Multiplicative (Mellin) Convolution` | `(f * g)(x) = int_0^inf f(t)*g(x/t) dt/t; M{f * g}(s) = F(s)*G(s) (common strip)` |
| 69 | `93679583` | `Rule` | `Mellin Convolution Properties` | `commutative, associative, f * delta(x - 1) = f, f * delta(x - a) = f(x/a); the convolution of f(x) and x**p is x**p * M{f}(-p) (power functions are eigenfunctions)` |
| 70 | `5e4c5b68` | `Rule` | `Mellin Correlation` | `(f o g)(x) = int_0^inf f(t*x)*g(t) dt; M{f o g}(s) = F(s)*G(1 - s)` |
| 71 | `c6406924` | `Rule` | `Mellin Product Theorem (Convolution in s)` | `M{f(x)*g(x)}(s) = (1/(2*pi*i)) int_(c-i*inf)^(c+i*inf) F(w)*G(s - w) dw` |
| 72 | `e75dcfe1` | `Rule` | `Strip Translation: multiplying by x**a shifts the strip by -a; scaling by a leaves the strip; x` | `1/x reflects the strip s -> -s; x -> x**p scales it by p` |
| 73 | `369bd3f4` | `Rule` | `Continuation Rule` | `subtracting the leading small-x terms c_k*x**(a_k)*H(1 - x) from f moves the left edge of the strip past s = -a_k (where F has the pole c_k/(s + a_k)); iterating continues F to the left through all poles` |
| 74 | `e05785b2` | `Rule` | `Analytic Continuation Across Poles: for f ~ sum c_k*x**(a_k) as x` | `0+, F(s) continues meromorphically to Re(s) > -a_N with simple poles at s = -a_k and residues c_k (poles of higher order for terms x**a (ln x)**m)` |
| 75 | `8f4ca6ce` | `Rule` | `Behavior at Infinity: for f ~ sum d_k*x**(-b_k) as x` | `+inf, F(s) continues to the right with poles at s = b_k and residues -d_k` |
| 76 | `8158eac3` | `Rule` | `Residue-Asymptotics Dictionary (Two Ends): a pole of order m + 1 of F at s_0 with principal part c*(s - s_0)**(-m-1) contributes (-1)**m*c*x**(-s_0)*(ln x)**m/m! to f(x) as x` | `0+ when s_0 lies to the left of the strip, and the negative of that term as x -> +inf when s_0 lies to the right` |
| 77 | `8508244b` | `Rule` | `Mellin Transform of Logarithmic Terms` | `f(x) = x**a*(ln(1/x))**m*H(1 - x) has F(s) = m!/(s + a)**(m+1) (Re(s) > -Re(a))` |


#### P03.C03 Extended Mellin Transform Pairs Table  (leaves 78..173, 96 leaves)

| ord | key | kind | expression | Mellin transform / result and strip of validity |
|---:|:---|:---|:---|:---|
| | | | **Powers, rational and algebraic functions** | |
| 78 | `7167f965` | `Row` | `(1 + x**2)**(-a) (Re(a) > 0)` | `(1/2)*B(s/2, a - s/2) = Gamma(s/2)*Gamma(a - s/2)/(2*Gamma(a)), 0 < Re(s) < 2*Re(a)` |
| 79 | `c0dc563f` | `Row` | `1/(1 + x**p) (p > 0)` | `(pi/p)/sin(pi*s/p), 0 < Re(s) < p` |
| 80 | `f0f6793e` | `Row` | `1/(1 + x)**2` | `Gamma(s)*Gamma(2 - s) = (1 - s)*pi/sin(pi*s), 0 < Re(s) < 2` |
| 81 | `8e4f83f8` | `Row` | `1/(a + x) (a > 0)` | `pi*a**(s-1)/sin(pi*s), 0 < Re(s) < 1` |
| 82 | `b3db75c2` | `Row` | `1/(a**2 + x**2) (a > 0)` | `(pi/2)*a**(s-2)/sin(pi*s/2), 0 < Re(s) < 2` |
| 83 | `124d0649` | `Row` | `x/(1 + x**2)` | `(pi/2)/sin(pi*(s + 1)/2) = (pi/2)/cos(pi*s/2), -1 < Re(s) < 1` |
| 84 | `a870cbf6` | `Row` | `x**b/(1 + x)**a` | `B(s + b, a - s - b), 0 < Re(s + b) < Re(a)` |
| 85 | `01ff2b3d` | `Row` | `(1 - x**2)**(a-1)*H(1 - x) (Re(a) > 0)` | `(1/2)*B(s/2, a), Re(s) > 0` |
| 86 | `3b41eab7` | `Row` | `x**b*(1 - x)**(a-1)*H(1 - x)` | `B(s + b, a), Re(s + b) > 0, Re(a) > 0` |
| 87 | `bb8e3c63` | `Row` | `(x - 1)**(-a)*H(x - 1) (0 < Re(a) < 1)` | `B(1 - a, a - s), Re(s) < Re(a)` |
| 88 | `f37509b6` | `Row` | `(ln(1/x))**(a-1)*H(1 - x) (Re(a) > 0)` | `Gamma(a)/s**a, Re(s) > 0` |
| 89 | `05f35a2a` | `Row` | `H(1 - x) (step on (0, 1))` | `1/s, Re(s) > 0` |
| 90 | `ce09308d` | `Row` | `H(x - 1) (step on (1, inf))` | `-1/s, Re(s) < 0` |
| 91 | `6a6530a4` | `Row` | `H(x - a) - H(x - b) (0 < a < b, indicator of [a, b])` | `(b**s - a**s)/s, all s (entire)` |
| 92 | `771c31ac` | `Row` | `x**c for 0 < x < 1 and x**(-d) for x > 1 (c, d > 0, two-sided power)` | `1/(s + c) + 1/(d - s), -c < Re(s) < d (pole pair on both sides of the strip)` |
| | | | **Logarithms and inverse trigonometric functions** | |
| 93 | `a348aede` | `Row` | `ln(1 + 1/x)` | `pi/(s*sin(pi*s)), 0 < Re(s) < 1` |
| 94 | `4a64dd92` | `Row` | `ln(1 + x**2)` | `pi/(s*sin(pi*s/2)), -2 < Re(s) < 0` |
| 95 | `3238b5ce` | `Row` | `ln abs(1 - x)` | `(pi/s)*cot(pi*s), -1 < Re(s) < 0` |
| 96 | `88b14fcf` | `Row` | `ln abs((1 + x)/(1 - x))` | `(pi/s)*tan(pi*s/2), -1 < Re(s) < 1, s != 0` |
| 97 | `c2e72315` | `Row` | `arctan(x)` | `-pi/(2*s*cos(pi*s/2)), -1 < Re(s) < 0` |
| 98 | `0c85e00d` | `Row` | `arctan(1/x) = pi/2 - arctan(x)` | `pi/(2*s*cos(pi*s/2)), 0 < Re(s) < 1` |
| 99 | `e20af102` | `Row` | `arctan(x)/x` | `-pi/(2*(s - 1)*cos(pi*(s - 1)/2)), 0 < Re(s) < 1` |
| 100 | `be627d88` | `Row` | `ln(x)*f(x) for f = 1/(1 + x)` | `F'(s) = d/ds [pi/sin(pi*s)] = -pi**2*cos(pi*s)/sin(pi*s)**2, 0 < Re(s) < 1` |
| 101 | `52723a24` | `Row` | `ln(x)**2/(1 + x)` | `F''(s) = pi**3*(1 + cos(pi*s)**2)/sin(pi*s)**3, 0 < Re(s) < 1` |
| 102 | `61252f0d` | `Row` | `(ln x)**n * e**(-x)` | `Gamma**(n)(s), the n-th derivative of Gamma, Re(s) > 0; n = 1: Gamma(s)*psi(s)` |
| | | | **Exponentials, Gaussians and error functions** | |
| 103 | `8322acc7` | `Row` | `e**(-a*x**p) (a > 0, p > 0)` | `Gamma(s/p)*a**(-s/p)/p, Re(s) > 0` |
| 104 | `435d720b` | `Row` | `e**(-x**2/2)` | `2**(s/2 - 1)*Gamma(s/2), Re(s) > 0` |
| 105 | `86d4bf96` | `Row` | `e**(-1/x) (inverse exponential)` | `Gamma(-s), Re(s) < 0 (from f(1/x) rule)` |
| 106 | `4b80aa23` | `Row` | `e**(-a*x - b/x) (a, b > 0)` | `2*(b/a)**(s/2)*K_s(2*sqrt(a*b)), all s` |
| 107 | `3a31e4f3` | `Row` | `e**(-x - 1/x)` | `2*K_s(2), all s` |
| 108 | `27b4832a` | `Row` | `1 - e**(-x)` | `-Gamma(s), -1 < Re(s) < 0` |
| 109 | `849c00a1` | `Row` | `e**(-x) - 1 + x` | `Gamma(s), -2 < Re(s) < -1` |
| 110 | `f3898c68` | `Row` | `erfc(x)` | `Gamma((s + 1)/2)/(sqrt(pi)*s), Re(s) > 0` |
| 111 | `46f0769b` | `Row` | `erf(x)` | `-Gamma((s + 1)/2)/(sqrt(pi)*s), -1 < Re(s) < 0` |
| 112 | `c70a66a0` | `Row` | `e**(x**2)*erfc(x)` | `Gamma(s/2)/(2*cos(pi*s/2)), 0 < Re(s) < 1 (Mittag-Leffler E_(1/2)(-x))` |
| 113 | `9f33f026` | `Row` | `E_alpha(-x) (Mittag-Leffler function, 0 < alpha < 1)` | `Gamma(s)*Gamma(1 - s)/Gamma(1 - alpha*s), 0 < Re(s) < 1` |
| 114 | `0071c37b` | `Row` | `E_1(x) = int_x^inf e**(-t)/t dt` | `Gamma(s)/s, Re(s) > 0` |
| 115 | `293a3b50` | `Row` | `Gamma(a, x) (upper incomplete Gamma)` | `Gamma(a + s)/s, Re(s) > max(0, -Re(a))` |
| 116 | `e2c29a21` | `Row` | `gamma(a, x) (lower incomplete Gamma)` | `-Gamma(a + s)/s, -Re(a) < Re(s) < 0` |
| 117 | `24946a09` | `Row` | `e**(-x)*L_n^(alpha)(x) (Laguerre)` | `Gamma(s)*(alpha + 1 - s)_n/n!, Re(s) > 0 (Pochhammer symbol (c)_n)` |
| | | | **Trigonometric and hyperbolic functions (Abel-summed where conditionally convergent)** | |
| 118 | `3e55e6c4` | `Row` | `sin(x)` | `Gamma(s)*sin(pi*s/2), -1 < Re(s) < 1` |
| 119 | `b642425f` | `Row` | `cos(x)` | `Gamma(s)*cos(pi*s/2), 0 < Re(s) < 1` |
| 120 | `fcfedb89` | `Row` | `1 - cos(x)` | `-Gamma(s)*cos(pi*s/2), -2 < Re(s) < 0` |
| 121 | `670f4b36` | `Row` | `sin(x)**2` | `-2**(-s-1)*Gamma(s)*cos(pi*s/2), -2 < Re(s) < 0` |
| 122 | `c91d10ab` | `Row` | `sin(x)/x` | `Gamma(s - 1)*sin(pi*(s - 1)/2) = -Gamma(s - 1)*cos(pi*s/2), 0 < Re(s) < 2` |
| 123 | `cf65f825` | `Row` | `cos(x**2)` | `(1/2)*Gamma(s/2)*cos(pi*s/4), 0 < Re(s) < 2` |
| 124 | `0c720604` | `Row` | `sin(x**2)` | `(1/2)*Gamma(s/2)*sin(pi*s/4), -2 < Re(s) < 2` |
| 125 | `d3d7d127` | `Row` | `e**(-x)*sin(x)` | `Gamma(s)*sin(pi*s/4)/2**(s/2), Re(s) > -1` |
| 126 | `f881a7c8` | `Row` | `e**(-x)*cos(x)` | `Gamma(s)*cos(pi*s/4)/2**(s/2), Re(s) > 0` |
| 127 | `5ca5cc13` | `Row` | `1/(e**x - 1) - 1/x + 1/2` | `Gamma(s)*zeta(s), -1 < Re(s) < 0` |
| 128 | `b53048b6` | `Row` | `x/(e**x - 1)` | `Gamma(s + 1)*zeta(s + 1), Re(s) > 0` |
| 129 | `3190e3d3` | `Row` | `e**x/(e**x - 1)**2 = 1/(4*sinh(x/2)**2)` | `Gamma(s)*zeta(s - 1), Re(s) > 2` |
| 130 | `ae0c425e` | `Row` | `1/sinh(x)` | `2*(1 - 2**(-s))*Gamma(s)*zeta(s), Re(s) > 1` |
| 131 | `af25bd33` | `Row` | `1/cosh(x)` | `2*Gamma(s)*beta(s) (Dirichlet beta), Re(s) > 0` |
| 132 | `d7f34a03` | `Row` | `1/cosh(x)**2` | `2**(2 - s)*Gamma(s)*eta(s - 1), Re(s) > 0` |
| 133 | `dee76536` | `Row` | `1 - tanh(x) = 2/(e**(2*x) + 1)` | `2**(1 - s)*(1 - 2**(1 - s))*Gamma(s)*zeta(s), Re(s) > 0` |
| 134 | `3de53735` | `Row` | `x/sinh(x)` | `2*(1 - 2**(-s-1))*Gamma(s + 1)*zeta(s + 1), Re(s) > 0` |
| 135 | `4ef8305d` | `Row` | `1/(1 + e**x)` | `(1 - 2**(1 - s))*Gamma(s)*zeta(s) = Gamma(s)*eta(s), Re(s) > 0` |
| 136 | `d4ce038f` | `Row` | `1/(e**x - 1)` | `Gamma(s)*zeta(s), Re(s) > 1` |
| 137 | `e9a5d09c` | `Row` | `x**(a-1)/(e**x - 1)` | `Gamma(s + a - 1)*zeta(s + a - 1), Re(s + a) > 2` |
| 138 | `a986c947` | `Row` | `1/(e**x - 1) with e**x replaced by e**(x**2) (e**(x**2) - 1)**(-1)` | `(1/2)*Gamma(s/2)*zeta(s/2), Re(s) > 2` |
| | | | **Bessel, Struve, Airy and exponential-integral families** | |
| 139 | `857fc78d` | `Row` | `J_nu(a*x)` | `2**(s-1)*a**(-s)*Gamma((s + nu)/2)/Gamma(1 + (nu - s)/2), -Re(nu) < Re(s) < 3/2` |
| 140 | `c5303cfc` | `Row` | `J_nu(x)**2` | `Gamma((1 - s)/2)*Gamma(nu + s/2)/(2*sqrt(pi)*Gamma(1 - s/2)*Gamma(1 + nu - s/2)), -2*Re(nu) < Re(s) < 1` |
| 141 | `275280f3` | `Row` | `Y_nu(x)` | `-(2**(s-1)/pi)*Gamma((s + nu)/2)*Gamma((s - nu)/2)*cos((s - nu)*pi/2), abs(Re(nu)) < Re(s) < 3/2` |
| 142 | `07b249d6` | `Row` | `Y_0(x)` | `-(2**(s-1)/pi)*Gamma(s/2)**2*cos(pi*s/2), 0 < Re(s) < 3/2` |
| 143 | `75ea5bda` | `Row` | `K_nu(a*x)` | `2**(s-2)*a**(-s)*Gamma((s + nu)/2)*Gamma((s - nu)/2), Re(s) > abs(Re(nu))` |
| 144 | `c7f35ce4` | `Row` | `K_0(x)` | `2**(s-2)*Gamma(s/2)**2, Re(s) > 0` |
| 145 | `31297f82` | `Row` | `e**(-x)*I_nu(x)` | `Gamma(1/2 - s)*Gamma(s + nu)/(2**s*sqrt(pi)*Gamma(1 + nu - s)), -Re(nu) < Re(s) < 1/2` |
| 146 | `4391facf` | `Row` | `x**nu*K_nu(x) (nu > -1/2)` | `2**(s + nu - 2)*Gamma(s/2 + nu)*Gamma(s/2), Re(s) > 0` |
| 147 | `78e1042a` | `Row` | `Struve H_0(x) - Y_0(x) = (2/pi) int_0^inf e**(-x*t)/sqrt(1 + t**2) dt` | `(1/pi)*Gamma(s)*Gamma(s/2)*Gamma((1 - s)/2)/sqrt(pi), 0 < Re(s) < 1` |
| 148 | `2b02a910` | `Row` | `Struve H_0(x)` | `(2**(s-1)/pi)*Gamma(s/2)**2*sin(pi*s/2)*tan(pi*s/2), 0 < Re(s) < 1` |
| 149 | `2fcbf037` | `Row` | `Ai(x) (x > 0)` | `Gamma(s)/(3**((s+2)/3)*Gamma((s + 2)/3)), Re(s) > 0` |
| 150 | `6cd39e00` | `Row` | `Ai(x) check values` | `s = 1: int_0^inf Ai(x) dx = 1/3; s = 2: int_0^inf x*Ai(x) dx = -Ai'(0) = 3**(-4/3)/Gamma(4/3) = 0.25882` |
| 151 | `7cc22b1f` | `Row` | `Si(x) = int_0^x sin(t)/t dt` | `-Gamma(s)*sin(pi*s/2)/s, -1 < Re(s) < 0` |
| 152 | `e210cef4` | `Row` | `Ci(x) = -int_x^inf cos(t)/t dt` | `-Gamma(s)*cos(pi*s/2)/s, 0 < Re(s) < 1` |
| 153 | `358dc8fa` | `Row` | `si(x) = Si(x) - pi/2 = -int_x^inf sin(t)/t dt` | `-Gamma(s)*sin(pi*s/2)/s, 0 < Re(s) < 1` |
| 154 | `5fbcc983` | `Row` | `Ei(-x) = -E_1(x)` | `-Gamma(s)/s, Re(s) > 0` |
| 155 | `ab9d7b31` | `Row` | `Li_a(-x) (polylogarithm of negative argument)` | `pi/((-s)**a*sin(pi*s)), -1 < Re(s) < 0 (a = 0: -x/(1 + x), a = 1: -ln(1 + x))` |
| 156 | `3b59d38f` | `Row` | `Li_a(e**(-x)) = sum_(n>=1) e**(-n*x)/n**a` | `Gamma(s)*zeta(s + a), Re(s) > max(0, 1 - Re(a))` |
| 157 | `bced2148` | `Row` | `1F1(a; b; -x) (Kummer)` | `Gamma(b)*Gamma(s)*Gamma(a - s)/(Gamma(a)*Gamma(b - s)), 0 < Re(s) < Re(a)` |
| 158 | `d65410bc` | `Row` | `2F1(a, b; c; -x) (Gauss)` | `Gamma(c)*Gamma(s)*Gamma(a - s)*Gamma(b - s)/(Gamma(a)*Gamma(b)*Gamma(c - s)), 0 < Re(s) < min(Re(a), Re(b))` |
| 159 | `daff1d20` | `Row` | `0F1(; b; -x) = Gamma(b)*x**((1-b)/2)*J_(b-1)(2*sqrt(x))` | `Gamma(b)*Gamma(s)/Gamma(b - s), 0 < Re(s) < b/2 + 1/4` |
| 160 | `6710ed51` | `Row` | `U(a, b, x) (Tricomi confluent hypergeometric)` | `Gamma(s)*Gamma(a - s)*Gamma(1 + s - b)/(Gamma(a)*Gamma(1 + a - b)), max(0, Re(b) - 1) < Re(s) < Re(a)` |
| | | | **Meijer G, Fox H and orthogonal-polynomial weights** | |
| 161 | `98acbfbe` | `Row` | `G_(0,1)^(1,0)(x \| -; b) = x**b*e**(-x)` | `Gamma(b + s), Re(s) > -Re(b)` |
| 162 | `26ed21c8` | `Row` | `G_(1,1)^(1,1)(x \| 1 - a; 0) = Gamma(a)*(1 + x)**(-a)` | `Gamma(s)*Gamma(a - s), 0 < Re(s) < Re(a)` |
| 163 | `02670c80` | `Row` | `G_(0,2)^(1,0)(x \| a, b) = x**((a+b)/2)*J_(a-b)(2*sqrt(x))` | `Gamma(a + s)/Gamma(1 - b - s) (strip convergence conditional)` |
| 164 | `cd6335ae` | `Row` | `G_(0,2)^(2,0)(x \| a, b) = 2*x**((a+b)/2)*K_(a-b)(2*sqrt(x))` | `Gamma(a + s)*Gamma(b + s), Re(s) > -min(Re(a), Re(b))` |
| 165 | `b882d94e` | `Row` | `G_(1,2)^(1,1)(x \| 1 - a; 0, 1 - b) = (Gamma(a)/Gamma(b))*1F1(a; b; -x)` | `Gamma(s)*Gamma(a - s)/Gamma(b - s)` |
| 166 | `349cbec0` | `Row` | `G_(2,2)^(1,2)(x \| 1 - a, 1 - b; 0, 1 - c) = (Gamma(a)*Gamma(b)/Gamma(c))*2F1(a, b; c; -x)` | `Gamma(s)*Gamma(a - s)*Gamma(b - s)/Gamma(c - s)` |
| 167 | `9308f482` | `Row` | `G_(p,q)^(m,n)(x \| a_p; b_q) general definition` | `(1/(2*pi*i)) int_L prod_(j<=m) Gamma(b_j + s)*prod_(j<=n) Gamma(1 - a_j - s)/(prod_(j>m) Gamma(1 - b_j - s)*prod_(j>n) Gamma(a_j + s)) x**(-s) ds (Mellin transform = the Gamma quotient)` |
| 168 | `27587ca3` | `Row` | `Fox H_(p,q)^(m,n)(x \| (a_j, A_j); (b_j, B_j))` | `Mellin transform prod Gamma(b_j + B_j*s)*prod Gamma(1 - a_j - A_j*s)/(prod Gamma(1 - b_j - B_j*s)*prod Gamma(a_j + A_j*s)) (generalizes Meijer G to scaled arguments)` |
| 169 | `7e0d8dbc` | `Row` | `Mittag-Leffler E_(alpha, beta)(-x) as Fox H_(1,2)^(1,1)` | `Mellin transform Gamma(s)*Gamma(1 - s)/Gamma(beta - alpha*s), 0 < Re(s) < 1` |
| 170 | `e0a07d79` | `Row` | `x**a*(1 - x)**b*H(1 - x) (Jacobi weight)` | `B(s + a, b + 1), Re(s + a) > 0, Re(b) > -1` |
| 171 | `52964a55` | `Row` | `x**a*e**(-x) (Gamma weight)` | `Gamma(s + a), Re(s) > -Re(a)` |
| 172 | `802e5d99` | `Row` | `x**a*(1 + x)**(-a-b) (beta prime weight)` | `B(s + a, b - s), -Re(a) < Re(s) < Re(b)` |
| 173 | `3571d3ff` | `Row` | `e**(-x**2)*H_(2*m)(x) (Hermite weight, even order)` | `(-1)**m*2**(2*m-1)*Gamma(s/2)*((1 - s)/2)_m, Re(s) > 0 (from H_(2m)(x) = (-1)**m*2**(2m)*m!*L_m^(-1/2)(x**2)); m = 1: (s - 1)*Gamma(s/2)` |


#### P03.C04 Additional Elementary and Logarithmic Pairs Table  (leaves 174..187, 14 leaves)

| ord | key | kind | expression | Mellin transform / result and strip of validity |
|---:|:---|:---|:---|:---|
| | | | **Further elementary, logarithmic and polylogarithm-type pairs (numerically checked)** | |
| 174 | `906693a9` | `Row` | `x**b*e**(-a*x**2) (a > 0)` | `(1/2)*a**(-(s + b)/2)*Gamma((s + b)/2), Re(s + b) > 0` |
| 175 | `ed598cf3` | `Row` | `(1 + x**p)**(-a) (p > 0, a > 0)` | `(1/p)*B(s/p, a - s/p), 0 < Re(s) < p*Re(a)` |
| 176 | `7dfd38da` | `Row` | `x**b/(1 + x**p)**a` | `(1/p)*B((s + b)/p, a - (s + b)/p), 0 < Re(s + b) < p*Re(a)` |
| 177 | `fd3ad561` | `Row` | `x/(1 + x**2)**2` | `(1/2)*B((s + 1)/2, 2 - (s + 1)/2) = (1/2)*Gamma((s + 1)/2)*Gamma((3 - s)/2), -1 < Re(s) < 3` |
| 178 | `7abde65e` | `Row` | `1/(x**2 + 2*x*cos(phi) + 1) (abs(phi) < pi)` | `pi*sin((1 - s)*phi)/(sin(phi)*sin(pi*s)), 0 < Re(s) < 2` |
| 179 | `c6dbafe9` | `Row` | `ln(1 - e**(-x))` | `-Gamma(s)*zeta(s + 1), Re(s) > 0` |
| 180 | `bf5a5343` | `Row` | `ln(1 + e**(-x))` | `Gamma(s)*eta(s + 1), Re(s) > 0 (eta = Dirichlet eta)` |
| 181 | `12fa3eef` | `Row` | `coth(x) - 1 = 2/(e**(2*x) - 1)` | `2**(1 - s)*Gamma(s)*zeta(s), Re(s) > 1` |
| 182 | `c278adfb` | `Row` | `arctan(x**2)` | `-pi/(2*s*cos(pi*s/4)), -2 < Re(s) < 0 (power-scaling rule with p = 2)` |
| 183 | `53bbf2f7` | `Row` | `K_(1/2)(x) = sqrt(pi/(2*x))*e**(-x)` | `sqrt(pi/2)*Gamma(s - 1/2), Re(s) > 1/2 (consistent with the K_nu formula at nu = 1/2)` |
| 184 | `f1f67ad1` | `Row` | `1/(1 + x)**3` | `Gamma(s)*Gamma(3 - s)/2, 0 < Re(s) < 3` |
| 185 | `eaada33f` | `Row` | `x**(-1/2)*e**(-x) (gamma weight a = -1/2)` | `Gamma(s - 1/2), Re(s) > 1/2` |
| 186 | `5c09c2ff` | `Row` | `f(x) = 1/(1 + x**2)**(1/2) (x**(-1) tail)` | `(1/2)*B(s/2, 1/2 - s/2) = Gamma(s/2)*Gamma((1 - s)/2)/(2*sqrt(pi)), 0 < Re(s) < 1` |
| 187 | `dcc79b9f` | `Row` | `H(1 - x)*(1 - x**2)**(-1/2)` | `(sqrt(pi)/2)*Gamma(s/2)/Gamma((s + 1)/2), Re(s) > 0 (= int_0^(pi/2) sin(t)**(s-1) dt)` |


#### P03.C05 Statistical Physics and Theta-Type Mellin Values Table  (leaves 188..202, 15 leaves)

| ord | key | kind | expression | Mellin transform / result and strip of validity |
|---:|:---|:---|:---|:---|
| | | | **Statistical-physics integrals and theta-type series as Mellin values** | |
| 188 | `ffbfaf72` | `Row` | `int_0^inf x**3/(e**x - 1) dx (Stefan-Boltzmann)` | `Gamma(4)*zeta(4) = pi**4/15` |
| 189 | `cbc006a7` | `Row` | `int_0^inf x**2/(e**x - 1) dx (photon number)` | `Gamma(3)*zeta(3) = 2*zeta(3)` |
| 190 | `7ba7b417` | `Row` | `int_0^inf x/(e**x - 1) dx` | `Gamma(2)*zeta(2) = pi**2/6` |
| 191 | `c3ad6bed` | `Row` | `int_0^inf x**(1/2)/(e**x - 1) dx (Bose-Einstein condensation integral)` | `Gamma(3/2)*zeta(3/2) = (sqrt(pi)/2)*zeta(3/2)` |
| 192 | `1798e0bd` | `Row` | `int_0^inf x**(1/2)/(e**x + 1) dx (Fermi gas integral)` | `Gamma(3/2)*eta(3/2) = (sqrt(pi)/2)*(1 - 2**(-1/2))*zeta(3/2)` |
| 193 | `3e84b4dd` | `Row` | `int_0^inf x/(e**x + 1) dx` | `Gamma(2)*eta(2) = pi**2/12` |
| 194 | `5ed1c12b` | `Row` | `int_0^inf x**2/(e**x + 1) dx` | `Gamma(3)*eta(3) = (3/2)*zeta(3)` |
| 195 | `4fb4ea76` | `Row` | `int_0^inf x**3/(e**x + 1) dx` | `Gamma(4)*eta(4) = 7*pi**4/120` |
| 196 | `f4f3eeba` | `Row` | `int_0^inf x**(s-1)*e**x/(e**x - 1)**2 dx (specific-heat integral)` | `Gamma(s)*zeta(s - 1); s = 3: 2*zeta(2) = pi**2/3; s = 4: 6*zeta(3)` |
| 197 | `ea9cbfc0` | `Row` | `e**x/(e**x + 1)**2 = 1/(4*cosh(x/2)**2)` | `Gamma(s)*eta(s - 1), Re(s) > 0` |
| 198 | `bbdfd8eb` | `Row` | `sum_(n in Z) e**(-pi*n**2*x) - 1 = 2*psi(x)` | `2*pi**(-s)*Gamma(s)*zeta(2*s), Re(s) > 1/2 (theta function, Riemann's second proof of the functional equation)` |
| 199 | `0e1192b5` | `Row` | `Lambert series sum_(n>=1) 1/(e**(n*x) - 1)` | `Gamma(s)*zeta(s)**2, Re(s) > 1 (divisor-function generating series)` |
| 200 | `e17af5fe` | `Row` | `Lambert series sum_(n>=1) n/(e**(n*x) - 1)` | `Gamma(s)*zeta(s)*zeta(s - 1), Re(s) > 2 (sigma_1 generating series)` |
| 201 | `74dc4ef5` | `Row` | `Lambert series sum_(n>=1) mu(n)/(e**(n*x) - 1)` | `= e**(-x) by Mobius inversion; Mellin transform Gamma(s)*zeta(s)/zeta(s) = Gamma(s)` |
| 202 | `4255373f` | `Row` | `Mellin transform of x-dependent geometric sums sum_(k>=0) f(q**k*x) (0 < q < 1)` | `F(s)/(1 - q**s), poles at s = 2*pi*i*m/ln(1/q) (log-periodic oscillations of q-series)` |


#### P03.C06 Worked Operational Applications Table  (leaves 203..217, 15 leaves)

| ord | key | kind | expression | Mellin transform / result and strip of validity |
|---:|:---|:---|:---|:---|
| | | | **Worked applications of the operational rules (each checked numerically)** | |
| 203 | `d7bb3f20` | `Row` | `Scaling: M{e**(-a*x)}(s) with a = 2.3` | `a**(-s)*Gamma(s) = 2.3**(-s)*Gamma(s)` |
| 204 | `fed8cb25` | `Row` | `Power multiplication: M{x**a*e**(-x)}(s)` | `Gamma(s + a), strip Re(s) > -Re(a)` |
| 205 | `a28a441f` | `Row` | `Euler operator: M{x*d/dx e**(-x)}(s)` | `-s*Gamma(s) = -Gamma(s + 1) (matches M{-x*e**(-x)})` |
| 206 | `38640845` | `Row` | `Hardy operator on e**(-x): (1/x) int_0^x e**(-t) dt = (1 - e**(-x))/x` | `Gamma(s)/(1 - s) = -Gamma(s - 1), 0 < Re(s) < 1` |
| 207 | `4ff3d891` | `Row` | `Logarithm multiplication: M{ln(x)*e**(-x)}(s)` | `Gamma'(s) = Gamma(s)*psi(s)` |
| 208 | `f70adc4c` | `Row` | `Mellin convolution: (e**(-x) * e**(-x))(x) = int_0^inf e**(-t - x/t) dt/t` | `2*K_0(2*sqrt(x)), M = Gamma(s)**2` |
| 209 | `c7574fc3` | `Row` | `Mellin convolution: (1/(1 + x) * 1/(1 + x))(x) = int_0^inf dt/((1 + t)*(t + x))` | `ln(x)/(x - 1) with M = (pi/sin(pi*s))**2, 0 < Re(s) < 1` |
| 210 | `37650cc4` | `Row` | `Product theorem (convolution in s): M{e**(-x)*e**(-x)}(s)` | `(1/(2*pi*i)) int Gamma(w)*Gamma(s - w) dw = 2**(-s)*Gamma(s) (also Barnes beta integral)` |
| 211 | `40ebc0df` | `Row` | `Parseval-Mellin: int_0^inf e**(-x)*e**(-x) dx = 1/2` | `(1/(2*pi*i)) int_(Re(s)=1/2) Gamma(s)*Gamma(1 - s) ds = (1/2)*int_(-inf)^inf dt/cosh(pi*t) = 1/2` |
| 212 | `22cb3576` | `Row` | `Parseval-Mellin with a Gaussian: int_0^inf e**(-x**2)*e**(-x**2) dx = sqrt(pi/8)` | `(1/(2*pi*i)) int_(Re(s)=1/2) F(s)*F(1 - s) ds with F(s) = Gamma(s/2)/2` |
| 213 | `ec42e4d7` | `Row` | `Plancherel on the line Re(s) = 1/2: f = e**(-x)` | `int_0^inf e**(-2*x) x**0 dx = 1/2 = (1/(2*pi)) int_(-inf)^inf abs(Gamma(1/2 + i*t))**2 dt = (1/(2*pi)) int_(-inf)^inf pi/cosh(pi*t) dt` |
| 214 | `996018fa` | `Row` | `Inverse transform residues: f(x) = (1/(2*pi*i)) int Gamma(s)*x**(-s) ds closed to the left` | `sum_(n>=0) (-1)**n*x**n/n! = e**(-x) (Cahen-Mellin)` |
| 215 | `1379c30e` | `Row` | `Inverse transform of pi/sin(pi*s) (0 < c < 1)` | `(1/(2*pi*i)) int pi/sin(pi*s)*x**(-s) ds = 1/(1 + x); closing left gives sum (-x)**n, closing right gives sum (-1)**n*x**(-n-1) (the two series of 1/(1 + x))` |
| 216 | `3b3e5fa6` | `Row` | `Inverse transform of Gamma(s)*Gamma(a - s)/Gamma(a)` | `(1 + x)**(-a) for any a > 0 and 0 < c < a` |
| 217 | `a34d00cb` | `Row` | `Inverse transform of Gamma(s)**2` | `2*K_0(2*sqrt(x)) (x > 0)` |


### Part P04 — NUMERICS, SIGNAL AND IMAGE PROCESSING, MACHINE LEARNING AND ANALYTIC NUMBER THEORY  (leaves 218..350)


#### P04.C01 Core Rules  (leaves 218..246, 29 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 218 | `96aa5ce1` | `Rule` | `Discrete Mellin Transform via the Logarithmic Grid` | `with x = e**u, F(c + i*w) = int_(-inf)^inf f(e**u)*e**(c*u)*e**(i*w*u) du; sample f at x_k = x_0*e**(k*h), apply the trapezoid rule and the FFT in k, giving F on the vertical line Re(s) = c at frequencies w_m = 2*pi*m/(N*h) (cost O(N log N))` |
| 219 | `33715f4f` | `Rule` | `Fast Mellin Transform Accuracy` | `trapezoid error decays geometrically for f(e**u)*e**(c*u) analytic in a strip around the real u-axis (exponential decay at both ends); aliasing requires the log-spectrum to be band-limited, and truncation requires decay at x_0 and x_0*e**(N*h)` |
| 220 | `3274fdd7` | `Rule` | `Fast Mellin Inversion` | `f(x_k) = (x_k**(-c)/(2*pi)) int F(c + i*w)*e**(-i*w*u_k) dw by an inverse FFT of F(c + i*w_m) on a uniform w-grid; the contour Re(s) = c must lie in the fundamental strip` |
| 221 | `5f704529` | `Rule` | `Mellin Convolution by FFT` | `(f * g)(e**u) = int f(e**v)*g(e**(u - v)) dv is an ordinary convolution of the log-grid samples (the measure dt/t becomes dv), so it is computed by FFT in O(N log N)` |
| 222 | `c27b243f` | `Rule` | `Scale-Invariance of the Mellin Magnitude: M{f(a*x)}(c + i*w) = a**(-c)*e**(-i*w*ln a)*F(c + i*w); the magnitude on Re(s) = 0 (when it converges) is exactly scale invariant, and on Re(s) = 1/2 for the energy-normalized scaling f` | `sqrt(a)*f(a*x) only the phase changes` |
| 223 | `b297339c` | `Rule` | `Fourier-Mellin Invariants (Casasent-Psaltis)` | `for an image g(x, y), the modulus of the 2D Fourier transform is translation invariant; resampling it in log-polar coordinates turns rotation by alpha and scaling by a into a translation (alpha, ln a); a second Fourier transform magnitude yields a translation, rotation and scale invariant descriptor` |
| 224 | `cae6bf6e` | `Rule` | `Mellin-Fourier Shift Detection` | `scale a and rotation alpha between two images are the peak of the phase correlation of their log-polar resampled spectrum magnitudes (Reddy-Chatterji registration)` |
| 225 | `c3f077bf` | `Rule` | `Fourier-Mellin Transform on the Plane` | `F_M(s, m) = int_0^inf int_0^(2*pi) f(r, theta)*r**(s - 1)*e**(-i*m*theta) dtheta dr with s = c + i*w; invariants A_m(w) = abs(F_M(c + i*w, m)) up to a**(-c); unitary at c = 1 for L**2(R**2)` |
| 226 | `90a0ba45` | `Rule` | `Scale-Covariant Neural Layers: layers acting by Mellin convolution commute with dilations x` | `a*x; log-polar resampling turns rotations and scalings of images into translations, so ordinary convolutions on the log-polar grid become scale- and rotation-equivariant` |
| 227 | `4187e4d0` | `Rule` | `Mellin Features for Power-Law Learning Curves` | `neural scaling laws L(N) ~ c*N**(-alpha) + L_inf correspond to a pole of the Mellin transform of the loss curve at s = alpha; log-periodic corrections correspond to poles on a vertical line (discrete scale invariance)` |
| 228 | `dc5eaeba` | `Rule` | `Mellin Transform of the Logistic Function: M{1/(1 + e**x)}(s) = Gamma(s)*eta(s), Re(s) > 0 (eta = Dirichlet eta function); the sigmoid 1/(1 + e**(-x)) on x < 0 reduces to this by x` | `-x` |
| 229 | `212212c3` | `Rule` | `Mellin Transform of Heavy-Tailed Distributions` | `tail exponent alpha (P(X > x) ~ c*x**(-alpha)) is the right-most pole of E[X**(s-1)] at s = alpha + 1 (Tauberian: simple pole <=> regular variation)` |
| 230 | `af3d9558` | `Rule` | `Tauberian Theorem (Wiener-Ikehara, Mellin Form)` | `F(s) = int_1^inf f(x)*x**(-s - 1) dx with f nondecreasing and F(s) - c/(s - 1) continuous on Re(s) >= 1 => f(x) ~ c*x; used with zeta for the prime number theorem` |
| 231 | `ebe355dd` | `Rule` | `Perron's Formula` | `sum_(n<=x) a_n = (1/(2*pi*i)) int_(c-i*inf)^(c+i*inf) A(s)*x**s/s ds (c > sigma_a, x not an integer; half the last term at integers); truncated form has error O(x**c/T * sum abs(a_n)/n**c)` |
| 232 | `e3901618` | `Rule` | `Perron Formula for the Mobius Function` | `M(x) = sum_(n<=x) mu(n) = (1/(2*pi*i)) int x**s/(s*zeta(s)) ds; the Riemann hypothesis is equivalent to M(x) = O(x**(1/2 + eps)) via the poles of 1/zeta at the zeros` |
| 233 | `9da6592d` | `Rule` | `Perron Formula for the Euler Phi Function` | `sum_(n<=x) phi(n) = (1/(2*pi*i)) int zeta(s - 1)/zeta(s)*x**s/s ds = 3*x**2/pi**2 + O(x*ln x) (residues at s = 2 and s = 0)` |
| 234 | `4aa69451` | `Rule` | `Perron Formula for the Divisor Function` | `sum_(n<=x) d(n) = (1/(2*pi*i)) int zeta(s)**2*x**s/s ds: double pole at s = 1 gives x*ln(x) + (2*gamma_E - 1)*x, remaining error O(x**(1/3)) (Voronoi)` |
| 235 | `1ab63f4a` | `Rule` | `Perron Formula for Primes` | `psi(x) = sum_(n<=x) Lambda(n) = (1/(2*pi*i)) int -(zeta'(s)/zeta(s))*x**s/s ds = x - sum_rho x**rho/rho - ln(2*pi) - (1/2)*ln(1 - x**(-2)) (x not a prime power)` |
| 236 | `6cd9a1a5` | `Rule` | `Riemann's Functional Equation by Mellin Transform: with psi(x) = sum_(n>=1) e**(-pi*n**2*x), the Jacobi relation 2*psi(x) + 1 = x**(-1/2)*(2*psi(1/x) + 1) gives pi**(-s/2)*Gamma(s/2)*zeta(s) = 1/(s*(s - 1)) + int_1^inf psi(x)*(x**(s/2 - 1) + x**((1 - s)/2 - 1)) dx, symmetric under s` | `1 - s` |
| 237 | `ff70dc24` | `Rule` | `Mellin Transform of the Theta Function` | `int_0^inf (theta_3(0, e**(-pi*x)) - 1)/2 * x**(s/2 - 1) dx = pi**(-s/2)*Gamma(s/2)*zeta(s), Re(s) > 1 (the Mellin transform of psi evaluated at s/2)` |
| 238 | `9454de08` | `Rule` | `Hecke's Converse Theorem` | `a Dirichlet series with functional equation and suitable growth is the Mellin transform of a modular form: L(f, s) = (2*pi)**s*M{f(i*y) - a_0}(s)/Gamma(s); the Mellin transform of f(i*y) over y in (0, inf) encodes the L-function` |
| 239 | `c5800fc5` | `Rule` | `Mellin Transform of Cusp Forms` | `Lambda(f, s) = (2*pi)**(-s)*Gamma(s)*L(f, s) = int_0^inf f(i*y)*y**(s - 1) dy, entire with Lambda(f, k - s) = (-1)**(k/2)*Lambda(f, s) for level one weight k` |
| 240 | `55304843` | `Rule` | `Riemann-Mellin Formula for Xi` | `xi(s) = (1/2)*s*(s - 1)*pi**(-s/2)*Gamma(s/2)*zeta(s) = 1/2 + (s*(s - 1)/2) int_1^inf psi(x)*(x**(s/2 - 1) + x**((1 - s)/2 - 1)) dx (entire and symmetric, xi(s) = xi(1 - s))` |
| 241 | `2a3dd04d` | `Rule` | `Mellin Transform and Euler Product` | `sum_n a_n*n**(-s) with a_n multiplicative has Euler product prod_p (1 + a_p*p**(-s) + a_(p**2)*p**(-2*s) + ...), and the Mellin transform of the harmonic sum factorizes accordingly` |
| 242 | `a1c10596` | `Rule` | `Dirichlet Convolution and Mellin Product` | `(a * b)(n) = sum_(d \| n) a(d)*b(n/d) has Dirichlet series A(s)*B(s), the discrete analogue of the Mellin convolution theorem` |
| 243 | `95cbe7ac` | `Rule` | `Partition Generating Function by Mellin Analysis: ln P(e**(-x)) = sum_(n,k>=1) e**(-n*k*x)/k has Mellin transform Gamma(s)*zeta(s)*zeta(s + 1) (Re(s) > 1); poles at s = 1, 0, -1 give ln P(e**(-x)) = pi**2/(6*x) + (1/2)*ln(x/(2*pi)) - x/24 + O(e**(-4*pi**2/x)) as x` | `0+` |
| 244 | `3ab5b7be` | `Rule` | `Mellin Transform of the Bernoulli-Type Kernel` | `int_0^inf x**(s-1)*(1/(e**(2*pi*x) - 1) - 1/(2*pi*x) + 1/2) dx = (2*pi)**(-s)*Gamma(s)*zeta(s), -1 < Re(s) < 0` |
| 245 | `2ecc8c2e` | `Rule` | `Mellin Transform of Orthogonal Polynomials on (0, inf)` | `Laguerre L_n^(alpha) with weight x**alpha*e**(-x): M{x**alpha*e**(-x)*L_n^(alpha)(x)}(s) = Gamma(s + alpha)*(1 - s)_n/n!` |
| 246 | `cb9416b5` | `Rule` | `Mellin Transform of Shifted Legendre Polynomials` | `int_0^1 x**(s-1)*P_n(1 - 2*x) dx = (1 - s)_n/(s)_(n+1) (Re(s) > 0; Pochhammer symbols; n = 1: (1 - s)/(s*(s + 1)))` |


#### P04.C02 Dirichlet Series, Probability, Transform Relations, Finance, Mellin-Barnes and Harmonic Sum Table  (leaves 247..350, 104 leaves)

| ord | key | kind | expression | Mellin transform / result and strip of validity |
|---:|:---|:---|:---|:---|
| | | | **Dirichlet series of arithmetic functions (Mellin transforms of harmonic sums sum_n a(n)*f(n*x))** | |
| 247 | `c6d91a8f` | `Row` | `sum_(n>=1) e**(-n*x)` | `Gamma(s)*zeta(s), Re(s) > 1` |
| 248 | `6b5de6fe` | `Row` | `sum_(n>=1) mu(n)*e**(-n*x)` | `Gamma(s)/zeta(s), Re(s) > 1` |
| 249 | `bcc90915` | `Row` | `sum_(n>=1) phi(n)*e**(-n*x)` | `Gamma(s)*zeta(s - 1)/zeta(s), Re(s) > 2` |
| 250 | `90cac80c` | `Row` | `sum_(n>=1) sigma_k(n)*e**(-n*x) (k >= 0)` | `Gamma(s)*zeta(s)*zeta(s - k), Re(s) > k + 1` |
| 251 | `c3b609a9` | `Row` | `sum_(n>=1) d(n)*e**(-n*x) (divisor function)` | `Gamma(s)*zeta(s)**2, Re(s) > 1` |
| 252 | `ce1dad27` | `Row` | `sum_(n>=1) Lambda(n)*e**(-n*x) (von Mangoldt)` | `-Gamma(s)*zeta'(s)/zeta(s), Re(s) > 1` |
| 253 | `a0814c67` | `Row` | `sum_(n>=1) lambda(n)*e**(-n*x) (Liouville)` | `Gamma(s)*zeta(2*s)/zeta(s), Re(s) > 1` |
| 254 | `5bd41f6c` | `Row` | `sum_(n>=1) abs(mu(n))*e**(-n*x) (squarefree indicator)` | `Gamma(s)*zeta(s)/zeta(2*s), Re(s) > 1` |
| 255 | `b8c0fb5f` | `Row` | `sum_(n>=1) 2**omega(n)*e**(-n*x)` | `Gamma(s)*zeta(s)**2/zeta(2*s), Re(s) > 1` |
| 256 | `ee27c40d` | `Row` | `sum_(n>=1) (-1)**(n-1)*e**(-n*x)` | `Gamma(s)*eta(s) = Gamma(s)*(1 - 2**(1-s))*zeta(s), Re(s) > 0` |
| 257 | `bf1715a1` | `Row` | `sum_(n>=1) e**(-n**2*x)` | `Gamma(s)*zeta(2*s), Re(s) > 1/2` |
| 258 | `f7614630` | `Row` | `sum_(n>=1) n**a*e**(-n*x)` | `Gamma(s)*zeta(s - a), Re(s) > a + 1` |
| 259 | `4a763ea3` | `Row` | `sum_(n>=1) sigma_k(n)*e**(-n*x)/n**k` | `Gamma(s)*zeta(s)*zeta(s + k), Re(s) > 1` |
| 260 | `9bb782a6` | `Row` | `sum_(n>=1) chi(n)*e**(-n*x) (Dirichlet character chi)` | `Gamma(s)*L(s, chi), Re(s) > 1 (Re(s) > 0 if chi is nonprincipal); chi_4: sum = e**(-x)/(1 + e**(-2*x)) = 1/(2*cosh(x)) and M = Gamma(s)*beta(s)` |
| 261 | `ae5faeab` | `Row` | `sum_(n>=0) z**n*e**(-(n + a)*x) (Lerch series)` | `Gamma(s)*Phi(z, s, a) (Lerch transcendent), Re(s) > 1 (abs(z) <= 1)` |
| 262 | `b559d15b` | `Row` | `sum_(n>=0) e**(-(n + a)*x) = e**(-a*x)/(1 - e**(-x))` | `Gamma(s)*zeta(s, a) (Hurwitz zeta), Re(s) > 1, a > 0` |
| 263 | `ec1a5e71` | `Row` | `sum_(n>=1) H(1 - n*x) = floor(1/x)` | `zeta(s)/s, Re(s) > 1 (Perron: M of a counting function = Dirichlet series divided by s)` |
| 264 | `ad1dea57` | `Row` | `sum_(n<=1/x) a(n) = sum_n a(n)*H(1 - n*x)` | `A(s)/s, Re(s) > sigma_a, with A(s) = sum a(n)*n**(-s)` |
| 265 | `b36bb8cf` | `Row` | `fractional part {1/x}` | `-zeta(s)/s, 0 < Re(s) < 1` |
| 266 | `c108516b` | `Row` | `fractional part {x}` | `zeta(-s)/s, -1 < Re(s) < 0` |
| 267 | `a0e4273f` | `Row` | `floor(x) for x > 0` | `not Mellin-transformable (grows like x) ; floor(1/x) has M = zeta(s)/s` |
| 268 | `a27e2586` | `Row` | `sum_(n>=1) f(n*x) with f(x) = 1/(1 + x**2)` | `M = (pi/2)*zeta(s)/sin(pi*s/2), 1 < Re(s) < 2` |
| | | | **Mellin transforms of probability densities (moment functions E[X**(s-1)])** | |
| 269 | `8986f0af` | `Row` | `Exponential(1): e**(-x)` | `Gamma(s), Re(s) > 0; moments E[X**n] = n!` |
| 270 | `fd54ed40` | `Row` | `Gamma(k, theta): x**(k-1)*e**(-x/theta)/(Gamma(k)*theta**k)` | `theta**(s-1)*Gamma(k + s - 1)/Gamma(k), Re(s) > 1 - k` |
| 271 | `79acaadf` | `Row` | `Beta(a, b): x**(a-1)*(1 - x)**(b-1)*H(1 - x)/B(a, b)` | `B(a + s - 1, b)/B(a, b), Re(s) > 1 - a` |
| 272 | `e6d2ec8c` | `Row` | `Beta prime(a, b): x**(a-1)*(1 + x)**(-a-b)/B(a, b)` | `B(a + s - 1, b - s + 1)/B(a, b), 1 - a < Re(s) < b + 1` |
| 273 | `1a94f56c` | `Row` | `Weibull(k, lambda): (k/lambda)*(x/lambda)**(k-1)*e**(-(x/lambda)**k)` | `lambda**(s-1)*Gamma(1 + (s - 1)/k), Re(s) > 1 - k` |
| 274 | `5dda5099` | `Row` | `Pareto(x_m, alpha): alpha*x_m**alpha/x**(alpha+1) for x >= x_m` | `alpha*x_m**(s-1)/(alpha + 1 - s), Re(s) < alpha + 1` |
| 275 | `b8f02446` | `Row` | `Inverse Gamma(k, theta): theta**k*x**(-k-1)*e**(-theta/x)/Gamma(k)` | `theta**(s-1)*Gamma(k - s + 1)/Gamma(k), Re(s) < k + 1` |
| 276 | `bac6d370` | `Row` | `Log-normal(mu, sigma**2): e**(-(ln x - mu)**2/(2*sigma**2))/(x*sigma*sqrt(2*pi))` | `e**(mu*(s - 1) + sigma**2*(s - 1)**2/2), all s` |
| 277 | `8960cd0d` | `Row` | `Half-normal: sqrt(2/pi)*e**(-x**2/2)` | `2**((s - 1)/2)*Gamma(s/2)/sqrt(pi), Re(s) > 0` |
| 278 | `b32614e2` | `Row` | `Half-Cauchy: 2/(pi*(1 + x**2))` | `1/sin(pi*s/2), 0 < Re(s) < 2 (only moments of order < 1 exist)` |
| 279 | `e0ca5d55` | `Row` | `Chi-square(k): x**(k/2-1)*e**(-x/2)/(2**(k/2)*Gamma(k/2))` | `2**(s-1)*Gamma(k/2 + s - 1)/Gamma(k/2), Re(s) > 1 - k/2` |
| 280 | `d531c101` | `Row` | `F(d_1, d_2) (ratio of scaled chi-squares)` | `(d_2/d_1)**(s-1)*Gamma(d_1/2 + s - 1)*Gamma(d_2/2 - s + 1)/(Gamma(d_1/2)*Gamma(d_2/2)), 1 - d_1/2 < Re(s) < d_2/2 + 1` |
| 281 | `dea4978e` | `Row` | `Positive alpha-stable X (E[e**(-lambda*X)] = e**(-lambda**alpha), 0 < alpha < 1)` | `E[X**(s-1)] = Gamma(1 - (s - 1)/alpha)/Gamma(2 - s), Re(s) < alpha + 1 (Zolotarev)` |
| 282 | `f6a2d6ff` | `Row` | `Mittag-Leffler distribution (X = S**(-alpha), S positive alpha-stable)` | `E[X**(s-1)] = Gamma(s)/Gamma(1 + alpha*(s - 1)), Re(s) > 0 (moments E[X**n] = n!/Gamma(1 + alpha*n))` |
| 283 | `00ed350d` | `Row` | `Product Z = X*Y of independent positive variables` | `f_Z(z) = int_0^inf f_X(t)*f_Y(z/t) dt/t (Mellin convolution); M_Z(s) = M_X(s)*M_Y(s)` |
| 284 | `88cdea60` | `Row` | `Ratio Z = X/Y of independent positive variables` | `M_Z(s) = M_X(s)*M_Y(2 - s); f_Z(z) = int_0^inf f_X(z*t)*f_Y(t)*t dt` |
| 285 | `2fb998d6` | `Row` | `Power Z = X**p (p != 0)` | `M_Z(s) = M_X(p*(s - 1) + 1) (E[Z**(s-1)] = E[X**(p*(s-1))])` |
| 286 | `483505eb` | `Row` | `Product of n independent U(0, 1) variables` | `density (ln(1/z))**(n-1)/(n - 1)! on (0, 1), Mellin transform 1/s**n, Re(s) > 0` |
| 287 | `2c451237` | `Row` | `Ratio of two independent Exp(1) variables` | `density 1/(1 + z)**2 (beta prime(1, 1)), M = Gamma(s)*Gamma(2 - s) = M_X(s)*M_X(2 - s)` |
| 288 | `51318dd2` | `Row` | `Gamma(a + b) * Beta(a, b) = Gamma(a) (independent factors)` | `Gamma(a + b + s - 1)/Gamma(a + b) * B(a + s - 1, b)/B(a, b) = Gamma(a + s - 1)/Gamma(a)` |
| 289 | `2d8014a8` | `Row` | `Product of independent Gamma(a)*Gamma(b)` | `M(s) = Gamma(a + s - 1)*Gamma(b + s - 1)/(Gamma(a)*Gamma(b)); density 2*z**((a+b)/2 - 1)*K_(a-b)(2*sqrt(z))/(Gamma(a)*Gamma(b)) (Bessel K)` |
| 290 | `09917154` | `Row` | `Product of independent log-normals` | `log-normal with added mu and sigma**2 (M multiplies, exponents add)` |
| 291 | `177e357c` | `Row` | `Benford law (first digit and scale invariance)` | `a scale-invariant density on [1, 10) is proportional to 1/x: P(d) = log10(1 + 1/d); Mellin transform of the mantissa density has poles at s = 2*pi*i*k/ln(10)` |
| 292 | `b9b0007c` | `Row` | `Zipf/power-law pmf p_n = n**(-a)/zeta(a)` | `Dirichlet series: sum_n p_n*n**(-w) = zeta(a + w)/zeta(a); moments E[N**(s-1)] = zeta(a - s + 1)/zeta(a), finite iff Re(s) < a` |
| 293 | `761f6368` | `Row` | `Moment determinacy of the log-normal` | `M(s) = e**(mu*(s-1) + sigma**2*(s-1)**2/2) is entire but the law is not determined by its moments (Heyde 1963): Mellin transform on a vertical line vs moments on the integer lattice` |
| | | | **Mellin transforms in the sciences (PDE, finance, number theory)** | |
| 294 | `176b15f7` | `Row` | `Black-Scholes PDE V_t + (sigma**2/2)*S**2*V_SS + r*S*V_S - r*V = 0 under Mellin transform in S` | `V~_tau = [(sigma**2/2)*s*(s + 1) - r*(s + 1)]*V~ (tau = T - t), an ODE in tau for each s (M{S**2*V_SS} = s*(s + 1)*V~, M{S*V_S} = -s*V~)` |
| 295 | `bb807a7f` | `Row` | `Mellin transform of the put payoff (K - S)**+` | `K**(s+1)/(s*(s + 1)), Re(s) > 0` |
| 296 | `803a16aa` | `Row` | `Mellin transform of the call payoff (S - K)**+` | `K**(s+1)/(s*(s + 1)), Re(s) < -1` |
| 297 | `70fef6db` | `Row` | `Black-Scholes European put by Mellin inversion` | `P(S) = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) S**(-s)*K**(s+1)/(s*(s + 1))*e**(T*((sigma**2/2)*s*(s + 1) - r*(s + 1))) ds, c > 0 (Gaussian decay in Im s; equals K*e**(-r*T)*Phi(-d_2) - S*Phi(-d_1))` |
| 298 | `7bed3a02` | `Row` | `Black-Scholes European call by Mellin inversion` | `C(S) = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) S**(-s)*K**(s+1)/(s*(s + 1))*e**(T*(...)) ds, c < -1 (same integrand with the contour left of -1; put-call parity relates the two)` |
| 299 | `a3d08591` | `Row` | `Geometric Asian option (continuous averaging)` | `closed form: log-normal average with variance sigma**2*T/3 and drift (r - sigma**2/2)/2 - sigma**2/12 (Black-Scholes on the geometric mean)` |
| 300 | `be7af2bb` | `Row` | `Arithmetic Asian option via Mellin-Barnes` | `price expressed through the Mellin transform of the density of A = (1/T) int_0^T S_t dt (Geman-Yor Laplace transform, Mellin-Barnes series in the moments E[A**n])` |
| 301 | `b9675a75` | `Row` | `Dufresne identity` | `int_0^inf e**(2*B_t - 2*mu*t) dt has the law of 1/(2*gamma_mu) with gamma_mu ~ Gamma(mu, 1), mu > 0 (Mellin transform of an inverse-gamma law)` |
| 302 | `f04b7eaa` | `Row` | `Mellin transform of the log-normal sum (Milevsky-Posner)` | `reciprocal-gamma approximation: sum of correlated log-normals ~ 1/Gamma matched by the first two Mellin moments` |
| 303 | `fb0f9db6` | `Row` | `Mellin transform and moments of option payoffs` | `E[(S_T)**(s)] = M of the density at s + 1 for geometric Brownian motion: exp(s*(ln S_0 + (r - sigma**2/2)*T) + s**2*sigma**2*T/2)` |
| 304 | `938017f2` | `Row` | `Cauchy-Euler equation x**2*u'' + a*x*u' + b*u = 0` | `Mellin transform: (s*(s + 1) - a*s + b)*U(s) = 0 up to boundary terms; power solutions x**(-s_k) with s_k roots of s**2 + (1 - a)*s + b = 0` |
| 305 | `695e4531` | `Row` | `Inhomogeneous Euler equation x**2*u'' + a*x*u' + b*u = f(x)` | `U(s) = F(s)/(s*(s + 1) - a*s + b) = F(s)/(s**2 + (1 - a)*s + b); u(x) = (1/(2*pi*i)) int x**(-s)*U(s) ds, a Mellin convolution of f with a power kernel` |
| 306 | `c6cc5db0` | `Row` | `Laplace equation in a wedge 0 < theta < alpha: u_rr + u_r/r + u_thetatheta/r**2 = 0` | `M_r: s**2*U + U_thetatheta = 0, U = A(s)*cos(s*theta) + B(s)*sin(s*theta); boundary data at theta = 0, alpha give the Mellin symbol` |
| 307 | `2628e972` | `Row` | `Stress singularity at a crack or corner (Williams eigenproblem)` | `Mellin in r gives s from sin(2*s*alpha) = +- s*sin(2*alpha); stress ~ r**(s - 1), re-entrant corners give Re(s) < 1 (singular)` |
| 308 | `26c86478` | `Row` | `Stieltjes transform S f(y) = int_0^inf f(x)/(x + y) dx` | `M[S f](s) = (pi/sin(pi*s))*M[f](1 - s), 0 < Re(s) < 1 (Mellin multiplier pi/sin(pi*s))` |
| 309 | `02775e9a` | `Row` | `Laplace transform L f(p) = int_0^inf e**(-p*x)*f(x) dx` | `M[L f](s) = Gamma(s)*M[f](1 - s)` |
| 310 | `c3521972` | `Row` | `Fourier cosine transform F_c f(y) = int_0^inf f(x)*cos(x*y) dx` | `M[F_c f](s) = Gamma(s)*cos(pi*s/2)*M[f](1 - s), 0 < Re(s) < 1` |
| 311 | `692e0fdf` | `Row` | `Fourier sine transform F_s f(y) = int_0^inf f(x)*sin(x*y) dx` | `M[F_s f](s) = Gamma(s)*sin(pi*s/2)*M[f](1 - s), -1 < Re(s) < 1` |
| 312 | `c9a22099` | `Row` | `Hankel transform H_nu f(k) = int_0^inf f(r)*J_nu(k*r)*r dr` | `M[H_nu f](s) = 2**(s-1)*Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) * M[f](2 - s)` |
| 313 | `72618dce` | `Row` | `Hilbert-type / Hardy-Hilbert operator (T f)(y) = int_0^inf f(x)/(x + y) dx` | `Mellin multiplier pi/sin(pi*s) at the line Re(s) = 1/2, norm pi on L**2(0, inf) (Hilbert inequality)` |
| 314 | `703ad078` | `Row` | `Hardy operator (H f)(x) = (1/x) int_0^x f(t) dt` | `Mellin multiplier 1/(1 - s), Re(s) < 1; norm p/(p - 1) on L**p (Hardy inequality)` |
| 315 | `8698d303` | `Row` | `Dual Hardy operator (H* f)(x) = int_x^inf f(t)/t dt` | `Mellin multiplier 1/s, Re(s) > 0` |
| 316 | `5680e5d9` | `Row` | `Cesaro-type operator (C f)(x) = int_0^1 f(x*t) dt` | `Mellin multiplier 1/(1 - s)` |
| 317 | `5b699623` | `Row` | `Riemann-Liouville fractional integral I**a f(x) = (1/Gamma(a)) int_0^x (x - t)**(a-1)*f(t) dt` | `M[I**a f](s) = Gamma(1 - a - s)/Gamma(1 - s) * M[f](s + a), Re(s) < 1 - Re(a)` |
| 318 | `6c6718e9` | `Row` | `Erdelyi-Kober operator I_(eta, alpha) f(x) = (x**(-eta-alpha)/Gamma(alpha)) int_0^x t**eta*(x - t)**(alpha-1)*f(t) dt` | `M[I f](s) = Gamma(eta + 1 - s)/Gamma(eta + alpha + 1 - s) * M[f](s)` |
| 319 | `5a36001b` | `Row` | `Weyl fractional integral W**a f(x) = (1/Gamma(a)) int_x^inf (t - x)**(a-1)*f(t) dt` | `M[W**a f](s) = Gamma(s)/Gamma(s + a) * M[f](s + a), Re(s) > 0` |
| 320 | `1360794b` | `Row` | `Mellin-Barnes in Feynman integrals (Symanzik)` | `1/(A + B)**lambda = (1/(2*pi*i)) int Gamma(-z)*Gamma(lambda + z)/Gamma(lambda)*B**z*A**(-lambda-z) dz; splits a propagator sum into powers (one-loop and two-loop integrals)` |
| | | | **Mellin-Barnes integrals, Barnes lemmas and Ramanujan's master theorem** | |
| 321 | `388a9f26` | `Row` | `Cahen-Mellin integral` | `e**(-x) = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) Gamma(s)*x**(-s) ds (c > 0); residues at s = -n are (-1)**n*x**n/n!` |
| 322 | `b34dcead` | `Row` | `Mellin-Barnes for (1 + x)**(-a)` | `(1 + x)**(-a) = (1/(2*pi*i*Gamma(a))) int Gamma(s)*Gamma(a - s)*x**(-s) ds, 0 < c < Re(a)` |
| 323 | `8461b21e` | `Row` | `Barnes first lemma` | `(1/(2*pi*i)) int_(-i*inf..i*inf) Gamma(a + s)*Gamma(b + s)*Gamma(c - s)*Gamma(d - s) ds = Gamma(a + c)*Gamma(a + d)*Gamma(b + c)*Gamma(b + d)/Gamma(a + b + c + d) (contour separates the poles of Gamma(a + s), Gamma(b + s) from those of Gamma(c - s), Gamma(d - s))` |
| 324 | `8116a6e8` | `Row` | `Barnes second lemma` | `(1/(2*pi*i)) int Gamma(a + s)*Gamma(b + s)*Gamma(c + s)*Gamma(d - s)*Gamma(e - s)/Gamma(a + b + c + d + e + s) ds = Gamma(a + d)*Gamma(a + e)*Gamma(b + d)*Gamma(b + e)*Gamma(c + d)*Gamma(c + e)/(Gamma(a + b + d + e)*Gamma(a + c + d + e)*Gamma(b + c + d + e))` |
| 325 | `6954df34` | `Row` | `Ramanujan's master theorem` | `f(x) = sum_(k>=0) phi(k)*(-x)**k/k! => int_0^inf x**(s-1)*f(x) dx = Gamma(s)*phi(-s) (under growth conditions on phi in Re(k) >= -delta, Carlson-type)` |
| 326 | `3ea72ae2` | `Row` | `Ramanujan master theorem example (1 + x)**(-a)` | `phi(k) = (a)_k = Gamma(a + k)/Gamma(a): M = Gamma(s)*Gamma(a - s)/Gamma(a)` |
| 327 | `fc1c1e8b` | `Row` | `Ramanujan master theorem example e**(-x)` | `phi(k) = 1: M = Gamma(s)` |
| 328 | `1245d89f` | `Row` | `Ramanujan master theorem example 1/(1 + x)` | `phi(k) = k!: M = Gamma(s)*Gamma(1 - s) = pi/sin(pi*s)` |
| 329 | `d9b761ef` | `Row` | `Ramanujan master theorem example x**(nu/2)*J_nu(2*sqrt(x))` | `phi(k) = 1/Gamma(k + nu + 1): M = Gamma(s)/Gamma(nu + 1 - s)` |
| 330 | `d8a25a9f` | `Row` | `Ramanujan master theorem example 1F1(a; b; -x)` | `phi(k) = (a)_k/(b)_k: M = Gamma(s)*Gamma(a - s)*Gamma(b)/(Gamma(a)*Gamma(b - s))` |
| 331 | `6ccb2253` | `Row` | `Ramanujan master theorem for the Mittag-Leffler function E_alpha(-x)` | `phi(k) = k!/Gamma(alpha*k + 1): M = Gamma(s)*Gamma(1 - s)/Gamma(1 - alpha*s)` |
| 332 | `47eba0bc` | `Row` | `Mellin-Barnes integral for 2F1(a, b; c; -x)` | `2F1(a, b; c; -x) = (Gamma(c)/(Gamma(a)*Gamma(b))) (1/(2*pi*i)) int Gamma(s)*Gamma(a - s)*Gamma(b - s)/Gamma(c - s) x**(-s) ds (closing right: series in 1/x with poles at s = a + n, b + n)` |
| 333 | `3a3b7ea3` | `Row` | `Meijer G-function (definition)` | `G_(p,q)^(m,n)(x \| a_p; b_q) = (1/(2*pi*i)) int_L prod_(j=1..m) Gamma(b_j + s)*prod_(j=1..n) Gamma(1 - a_j - s)/(prod_(j=m+1..q) Gamma(1 - b_j - s)*prod_(j=n+1..p) Gamma(a_j + s)) x**(-s) ds` |
| 334 | `837dc8a6` | `Row` | `Meijer G convergence regions` | `for p + q < 2*(m + n): L is a vertical line and the integral converges absolutely for abs(arg x) < (m + n - (p + q)/2)*pi; for p + q = 2*(m + n) conditional convergence on abs(arg x) = 0 under parameter conditions` |
| 335 | `90b53a44` | `Row` | `Meijer G multiplicative convolution` | `int_0^inf G_(p,q)^(m,n)(a*t)*G_(p',q')^(m',n')(b*x/t) dt/t = G-function of order (p + p', q + q') with (m + m', n + n') (Mellin transforms multiply)` |
| 336 | `39ebcfa3` | `Row` | `Multiplication theorem for Mellin-Barnes: Slater theorem (series at 0)` | `closing the contour to the left gives G_(p,q)^(m,n)(x) = sum over poles of the Gamma(b_j + s) of residues x**(b_j + k) (generalized hypergeometric series pFq(-x), when poles are simple)` |
| 337 | `51bcda1d` | `Row` | `Asymptotic expansion at infinity from poles to the right` | `poles of F(s) at s = s_j to the right of the strip give f(x) ~ -sum_j Res(x**(-s)*F(s), s_j) as x -> +inf (sign from clockwise closure)` |
| | | | **Harmonic sums, singularity analysis and convexity (Flajolet-Gourdon-Dumas, Lindelof)** | |
| 338 | `12ddc307` | `Row` | `Harmonic sum theorem` | `F(x) = sum_k lambda_k*f(mu_k*x) => M{F}(s) = (sum_k lambda_k*mu_k**(-s))*M{f}(s) (Dirichlet series in the frequencies mu_k, valid where both factors converge)` |
| 339 | `4de278c6` | `Row` | `Direct mapping theorem` | `if f(x) ~ sum_k c_k*x**(a_k) (ln x)**(m_k) as x -> 0+ then M{f}(s) has poles at s = -a_k (order m_k + 1) with the corresponding singular expansions; a pole contributes to F in the continuation to the left of the fundamental strip` |
| 340 | `befc62d2` | `Row` | `Converse mapping theorem` | `F(s) meromorphic in Re(s) <= c with F(s) = O(abs(s)**(-r)), r > 1, along vertical lines (finitely many poles) => f(x) = -sum_poles Res(F(s)*x**(-s)) + O(x**(-c)) as x -> 0+ (Flajolet-Gourdon-Dumas)` |
| 341 | `e086f178` | `Row` | `Mellin asymptotics for sum_(n>=1) e**(-n*x) (x -> 0+)` | `M = Gamma(s)*zeta(s): poles at s = 1 (residue 1) and s = -n (residue (-1)**n*zeta(-n)/n!) => sum ~ 1/x - 1/2 + x/12 - x**3/720 + ... (asymptotic, not convergent)` |
| 342 | `6cdc845c` | `Row` | `Mellin asymptotics for theta sum_(n>=1) e**(-n**2*x) (x -> 0+)` | `M = Gamma(s)*zeta(2*s): poles at s = 1/2 (residue sqrt(pi)/2) and s = 0 (residue -1/2) => (1/2)*sqrt(pi/x) - 1/2 + O(x**A) for every A (zeta(-2k) = 0)` |
| 343 | `51481bf5` | `Row` | `Digital-sum harmonic series sum_(k>=0) e**(-2**k*x) (x -> 0+)` | `M = Gamma(s)/(1 - 2**(-s)): double pole at s = 0 and simple poles at s = 2*pi*i*k/ln 2 => log2(1/x) + 1/2 - gamma_E/ln(2) + P(log2 x) with P periodic of mean 0, \|P\| ~ 1e-6 (Fourier coefficients Gamma(2*pi*i*k/ln 2)/ln 2)` |
| 344 | `33898fb6` | `Row` | `Binary divide-and-conquer recurrence T(n) = 2*T(n/2) + n` | `harmonic sum sum_k 2**k*f(n/2**k): F(s)/(1 - 2**(1 - s)) => oscillating n*log2(n) + n*P(log2 n) (log-periodic fluctuation) when poles on Re(s) = 1` |
| 345 | `d6248235` | `Row` | `Lindelof representation of alternating sums` | `sum_(n>=1) (-1)**n*F(n) = -(1/(2*i)) int_(c-i*inf..c+i*inf) F(s)/sin(pi*s) ds (c in (0, 1) for F decaying; Lindelof 1905 contour integral, equivalent to the pi/sin(pi*s) kernel of the residues catalog)` |
| 346 | `d2f38d5a` | `Row` | `Lindelof sum representation for sum_n F(n)*x**n` | `Mellin-Barnes form: sum_(n>=0) F(n)*(-x)**n = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) (pi/sin(pi*s))*F(-s)*x**(-s) ds, 0 < c < 1 (poles of the kernel at s = -n)` |
| 347 | `59e77d9d` | `Row` | `Convexity bound via Phragmen-Lindelof for Mellin transforms` | `if F is analytic in a strip a <= Re(s) <= b of finite order and abs(F(a + i*t)) = O(abs(t)**alpha), abs(F(b + i*t)) = O(abs(t)**beta) then abs(F(sigma + i*t)) = O(abs(t)**(alpha*(b - sigma)/(b - a) + beta*(sigma - a)/(b - a))) (log-convexity of the Lindelof function mu(sigma))` |
| 348 | `21eac923` | `Row` | `Lindelof function of zeta` | `mu(sigma) = limsup ln abs(zeta(sigma + i*t))/ln t: mu(sigma) = 0 for sigma >= 1, mu(sigma) = 1/2 - sigma for sigma <= 0, convex, so mu(sigma) <= (1 - sigma)/2 on [0, 1] (convexity bound); Lindelof hypothesis mu(1/2) = 0` |
| 349 | `b093e3b7` | `Row` | `Mellin transform and decay in vertical strips` | `f analytic in the sector abs(arg x) < theta with abs(f) = O(abs(x)**(-c)) uniformly => abs(F(c + i*t)) = O(e**(-theta*abs(t))) (exponential decay along vertical lines; Mellin analogue of Paley-Wiener)` |
| 350 | `0b43f0f7` | `Row` | `Inverse statement (Paley-Wiener-Mellin)` | `F analytic in a strip with abs(F(c + i*t)) = O(e**(-theta*abs(t))) uniformly in compact sub-strips <=> f extends analytically to the sector abs(arg x) < theta` |


### Part P05 — ZETA REGULARIZATION, EULER-MACLAURIN, SADDLE-POINT INVERSION AND FURTHER THEOREMS  (leaves 351..370)


#### P05.C01 Core Rules  (leaves 351..370, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 351 | `947a1a80` | `Rule` | `Zeta-Regularized Euler-Maclaurin Expansion: for f smooth with rapid decay at infinity, sum_(n>=1) f(n*x) ~ (1/x) int_0^inf f(t) dt + sum_(k>=0) zeta(-k)*f^(k)(0)*x**k/k! as x` | `0+ (poles of zeta(s)*F(s)*x**(-s) at s = 1 and s = -k)` |
| 352 | `c8debd25` | `Rule` | `Euler-Maclaurin Equivalence` | `with F(s) = M{f}(s) the series above is the residue expansion at s = 1 (main term F(1)/x) and at s = -k (terms zeta(-k)*(-1)**k*F-residue); zeta(-k) = -B_(k+1)/(k + 1) reproduces the Bernoulli numbers` |
| 353 | `a3a008d8` | `Rule` | `Heat Kernel Zeta Function` | `zeta_A(s) = sum_n lambda_n**(-s) = (1/Gamma(s)) int_0^inf t**(s-1)*Tr(e**(-t*A)) dt; a heat-trace expansion Tr e**(-t*A) ~ sum_k a_k*t**((k - d)/2) gives poles of zeta_A at s = (d - k)/2 with residue a_k/Gamma((d - k)/2)` |
| 354 | `3285f863` | `Rule` | `Zeta-Regularized Determinant` | `det A = e**(-zeta_A'(0)) and zeta_A(0) = a_d - dim ker A; the regularized sum sum_(n>=1) n = zeta(-1) = -1/12 enters the zero-point energy (1/2)*sum n of a string` |
| 355 | `51439186` | `Rule` | `Casimir Sum by Mellin Regularization` | `sum_(n>=1) n*e**(-n*eps) = 1/eps**2 - 1/12 + O(eps**2), so the finite part equals zeta(-1) = -1/12 (poles of Gamma(s)*zeta(s - 1) at s = 2 and s = -1)` |
| 356 | `b1620a6c` | `Rule` | `Gamma Function as a Mellin Transform` | `Gamma(s) = M{e**(-x)}(s); the functional equation Gamma(s + 1) = s*Gamma(s) is the Euler-operator rule M{x*d/dx e**(-x)}(s) = -s*Gamma(s) = M{-x*e**(-x)}(s), and the reflection formula Gamma(s)*Gamma(1 - s) = pi/sin(pi*s) = M{1/(1 + x)}(s)` |
| 357 | `240b118d` | `Rule` | `Beta Function as a Mellin Transform` | `B(s, b) = M{(1 - x)**(b-1)*H(1 - x)}(s) and B(s + a, b - s) = M{x**a*(1 + x)**(-a-b)}(s); the identity B(a, b) = Gamma(a)*Gamma(b)/Gamma(a + b) follows from the convolution theorem applied to x**a*e**(-x) and x**b*e**(-x)` |
| 358 | `08592e01` | `Rule` | `Mellin-Barnes Inversion by Saddle Point` | `for large x, (1/(2*pi*i)) int Gamma(s)*x**(-s) ds is dominated by the saddle at s = x (Stirling: Gamma(s)*x**(-s) ~ sqrt(2*pi/s)*(s/(e*x))**s), recovering e**(-x); the same method gives the large-x behavior of Meijer G-functions` |
| 359 | `8897574d` | `Rule` | `Closing Left vs Closing Right` | `for F(s)*x**(-s) the vertical integral is evaluated by residues to the left (series in powers of x, convergent for small x when the left poles are simple and Gamma-type decay holds) and to the right (series in inverse powers, valid for large x)` |
| 360 | `91ddd3d8` | `Rule` | `Barnes Beta Integral (Limit Case)` | `(1/(2*pi*i)) int_(Re(s)=c) Gamma(a + s)*Gamma(b - s) ds = 2**(-(a + b))*Gamma(a + b) for -a < c < b (the Mellin product theorem for x**a*e**(-x) and x**b*e**(-x) at x = 1)` |
| 361 | `451d9949` | `Rule` | `Mellin Transform of Sums (Not Multiplicative)` | `the Mellin transform diagonalizes products and ratios of independent positive variables, whereas sums require the Laplace or characteristic function; Mellin-Barnes bridges via M{L f}(s) = Gamma(s)*M{f}(1 - s)` |
| 362 | `d784355a` | `Rule` | `Paley-Wiener Theorem for the Mellin Transform` | `f in L**2((0, inf), dx) vanishes for x > 1 iff F(s) = M{f}(s) belongs to the Hardy space H**2 of the half-plane Re(s) > 1/2 (sup over sigma > 1/2 of int abs(F(sigma + i*t))**2 dt is finite); the substitution x = e**(-u) transports the classical Paley-Wiener theorem` |
| 363 | `45f05810` | `Rule` | `Mellin Transform Uniqueness` | `if F(s) = 0 on a vertical line inside the fundamental strip then f = 0 almost everywhere (injectivity of the Fourier transform in the logarithmic variable)` |
| 364 | `51e20251` | `Rule` | `Carlson's Theorem` | `an entire function F of exponential type less than pi along the imaginary direction that vanishes at the nonnegative integers is identically zero; justifies Ramanujan's master theorem (phi is determined by its integer values)` |
| 365 | `1cfeb8af` | `Rule` | `Wiener Tauberian Theorem on the Multiplicative Group` | `translates are dense iff the Mellin transform has no zeros on the line Re(s) = c; underlies Tauberian theorems for Dirichlet series (Wiener-Ikehara)` |
| 366 | `f1b5d4a1` | `Rule` | `Mellin Transform on Spaces of Distributions with Compact Support in (0, inf)` | `for u of compact support, M{u}(s) = <u, x**(s - 1)> is entire of exponential type (Paley-Wiener-Schwartz for the multiplicative group)` |
| 367 | `55a409a8` | `Rule` | `Mellin Transform of Radial Functions in R**n` | `for f(abs(x)) the n-dimensional Mellin transform over R_+**n reduces to Gamma-weighted one-dimensional transforms; M{f(abs(x))}(s) over the polar variable r: int_(R**n) abs(x)**(s - n) f(abs(x)) dx = omega_n*M{f}(s) with omega_n the area of the unit sphere` |
| 368 | `fb223bd1` | `Rule` | `Mellin Transform in Polar Coordinates (Plane)` | `integrals int_(R**2) abs(x)**(s - 2) f(x) dx = int_0^(2*pi) M_r{f(r, theta)}(s) dtheta (Riesz potentials, Fourier-Mellin transform of angular harmonics)` |
| 369 | `343e047c` | `Rule` | `Multiple Mellin-Barnes Representations` | `Appell functions F_1, ..., F_4, Horn functions and Lauricella functions have multiple Mellin-Barnes integrals with products of Gamma functions and powers x**(-s)*y**(-t) of the variables` |
| 370 | `7d090e2a` | `Rule` | `Slater's Theorem` | `if the poles of Gamma(b_j + s) (j <= m) are simple (b_j - b_k not an integer), closing the contour to the left expresses G_(p,q)^(m,n)(x) as a sum of m generalized hypergeometric series pFq in x multiplied by x**(b_h)` |


# 17. REGENERATION
Rebuild `.vmel` from `mellin-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
