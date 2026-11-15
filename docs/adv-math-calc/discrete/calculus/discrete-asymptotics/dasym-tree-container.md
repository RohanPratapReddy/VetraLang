# DISCRETE LIMITS AND ASYMPTOTICS TREE CONTAINER — `DasymTree` (`$std::tree::dasym`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-limits-and-asymptotics.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dasym` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 683 entries** of [`discrete-limits-and-asymptotics.md`](./discrete-limits-and-asymptotics.md) (181 table rows + 502 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16411..E16418` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"discrete limits and asymptotics: rates, coefficient asymptotics, Tauberian results, acceleration and fallbacks"*

```mermaid
flowchart LR
    CAT["discrete-limits-and-asymptotics.md<br/>(683 entries)"] --> BLD["DasymTreeBuilder"] --> V[".vdasym (mmap, CRC32C)"] --> TREE["DasymTree"] --> EMIT["DasymEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **16 Parts**, **61 Chapters**, **84 Groups**, **683 Leaves** (502 rules + 181 rows), **162 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **12952 B (~12.6 KiB)**; Cold (Tier 4) = 16N: 10928 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DasymLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DasymBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DasymLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdasym` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DasymEpochGuard`); `.vdasym` magic `"VDASYM"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16411..E16418`)
```vetra
$struct: $state_dasymtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dasymtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dasymtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dasymtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dasymtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dasymtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dasymtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dasym_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dasymtree_empty;
    $transition: ($from <- &$state_dasymtree_empty,          $to <- &$state_dasymtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dasymtree_ingesting; }
    $transition: ($from <- &$state_dasymtree_ingesting,      $to <- &$state_dasymtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dasymtree_canonicalizing; }
    $transition: ($from <- &$state_dasymtree_canonicalizing, $to <- &$state_dasymtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dasymtree_phf_building; }
    $transition: ($from <- &$state_dasymtree_phf_building,   $to <- &$state_dasymtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dasymtree_frozen_ready; }
    $transition: ($from <- &$state_dasymtree_empty,          $to <- &$state_dasymtree_mmap_readonly,  $guard <- (vdasym_opened == true))            { $current_state <- &$state_dasymtree_mmap_readonly; }
    $transition: ($from <- &$state_dasymtree_mmap_readonly,  $to <- &$state_dasymtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dasymtree_corrupted; }
}
$struct: DasymRuleNotFound        { u32 code <- 16411u; str error_id <- "E16411"; str head; str message; }
$struct: DasymOutsideValidity     { u32 code <- 16412u; str error_id <- "E16412"; u32 leaf; str validity_note; str message; }
$struct: DasymCatalogCorruptError { u32 code <- 16418u; str error_id <- "E16418"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DasymLeafHot, DasymBranchRecord, DasymLeafCold,
               $state_dasymtree_empty, $state_dasymtree_ingesting, $state_dasymtree_canonicalizing, $state_dasymtree_phf_building, $state_dasymtree_frozen_ready, $state_dasymtree_mmap_readonly, $state_dasymtree_corrupted,
               DasymRuleNotFound, DasymOutsideValidity, DasymCatalogCorruptError },
    $stmac:  { dasym_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-limits-and-asymptotics.md`](./discrete-limits-and-asymptotics.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **ORDER SYMBOLS, GROWTH SCALES AND ASYMPTOTIC EXPANSIONS OF SEQUENCES** | 0 | 51 | 51 |
| P01.C01 | Order Symbols for Sequences (limit n -> inf unless stated) | 0 | 12 | 12 |
| P01.C02 | Algebra of Order Symbols (sequences, n -> inf) | 12 | 25 | 13 |
| P01.C03 | Growth Hierarchy of Sequences (each entry: left side is o of the right side) | 25 | 40 | 15 |
| P01.C04 | Asymptotic Scales and Expansions of Sequences | 40 | 51 | 11 |
| **P02** | **LIMITS OF SEQUENCES, CONVERGENCE RATES, STOLZ-CESARO AND DISCRETE MEAN-VALUE RESULTS** | 51 | 111 | 60 |
| P02.C01 | Rates and Orders of Convergence of Sequences (error e_n = a_n - L, L the limit) | 51 | 66 | 15 |
| P02.C02 | Stolz-Cesaro Theorem and Cesaro-Type Limits | 66 | 85 | 19 |
| P02.C03 | Limits Obtained from Stolz-Cesaro and Cesaro Theorems (n -> inf) | 85 | 103 | 18 |
| P02.C04 | Discrete Mean-Value Theorems and Rolle-Type Results | 103 | 111 | 8 |
| **P03** | **ASYMPTOTICS OF CLASSICAL DISCRETE QUANTITIES** | 111 | 191 | 80 |
| P03.C01 | Stirling's Formula, Gamma Function and Factorial Bounds | 111 | 125 | 14 |
| P03.C02 | Factorial-Type Asymptotic Table | 125 | 138 | 13 |
| P03.C03 | Binomial and Multinomial Asymptotics | 138 | 150 | 12 |
| P03.C04 | Catalan-Type, Lattice-Path and Tree Numbers | 150 | 163 | 13 |
| P03.C05 | Set Partitions, Stirling, Eulerian, Bell and Number-Type Sequences | 163 | 179 | 16 |
| P03.C06 | Harmonic Numbers, Euler Constant and Reciprocal Sums | 179 | 191 | 12 |
| **P04** | **INTEGER PARTITIONS: HARDY-RAMANUJAN-RADEMACHER, MEINARDUS AND RELATED COUNTS** | 191 | 214 | 23 |
| P04.C01 | Partition Function Asymptotics and Exact Formulas | 191 | 206 | 15 |
| P04.C02 | Meinardus Theorem for Partition-Type Counts | 206 | 214 | 8 |
| **P05** | **ARITHMETIC FUNCTIONS, PRIMES AND LATTICE POINTS: ASYMPTOTIC SUMMATORY FORMULAS** | 214 | 256 | 42 |
| P05.C01 | Summatory Functions of Divisor-Type Functions | 214 | 230 | 16 |
| P05.C02 | Prime Counting and the Prime Number Theorem | 230 | 249 | 19 |
| P05.C03 | Smooth Numbers, Squares Sums and Lattice Point Counts | 249 | 256 | 7 |
| **P06** | **ASYMPTOTICS OF SUMS: EULER-MACLAURIN, BOOLE, ABEL-PLANA, LAPLACE, MELLIN AND POISSON METHODS** | 256 | 282 | 26 |
| P06.C01 | Euler-Maclaurin and Related Summation Formulas (asymptotic use; exact finite-sum identities are in the discrete-summation catalog) | 256 | 269 | 13 |
| P06.C02 | Laplace's Method for Sums | 269 | 276 | 7 |
| P06.C03 | Mellin Transform Method for Harmonic Sums (x -> 0+) | 276 | 282 | 6 |
| **P07** | **COEFFICIENT ASYMPTOTICS: CAUCHY BOUNDS, DARBOUX, SINGULARITY ANALYSIS, SADDLE POINT AND LAGRANGE TREES** | 282 | 329 | 47 |
| P07.C01 | Growth Rate, Cauchy Bounds and Location of Singularities | 282 | 292 | 10 |
| P07.C02 | Flajolet-Odlyzko Transfer Theorems and the Standard Scale | 292 | 310 | 18 |
| P07.C03 | Saddle-Point Method and Large Powers | 310 | 322 | 12 |
| P07.C04 | Lagrange Inversion, Tree Functions and Coefficient Asymptotics | 322 | 329 | 7 |
| **P08** | **ABELIAN AND TAUBERIAN THEOREMS FOR SEQUENCES AND SERIES** | 329 | 366 | 37 |
| P08.C01 | Summability Methods and Abelian Theorems | 329 | 337 | 8 |
| P08.C02 | Tauberian Theorems (conditions turning summability into convergence) | 337 | 355 | 18 |
| P08.C03 | Summability Values of Standard Divergent Series | 355 | 366 | 11 |
| **P09** | **CONVERGENCE ACCELERATION OF DISCRETE LIMITS** | 366 | 401 | 35 |
| P09.C01 | Aitken, Steffensen, Shanks and the Epsilon Algorithm | 366 | 380 | 14 |
| P09.C02 | Richardson-Type Extrapolation | 380 | 392 | 12 |
| P09.C03 | Transformations for Alternating and Special Series | 392 | 401 | 9 |
| **P10** | **RECURRENCE ASYMPTOTICS: MASTER THEOREM, AKRA-BAZZI, FLUCTUATIONS AND GROWTH CONSTANTS** | 401 | 427 | 26 |
| P10.C01 | Divide-and-Conquer Recurrences | 401 | 414 | 13 |
| P10.C02 | Linear Recurrence Growth Constants (dominant root of the characteristic polynomial; ratio a_(n+1)/a_n tends to it for positive-coefficient recurrences) | 414 | 427 | 13 |
| **P11** | **PROBABILISTIC DISCRETE ASYMPTOTICS: LARGE DEVIATIONS, LOCAL LIMITS, OCCUPANCY AND RANDOM STRUCTURES** | 427 | 463 | 36 |
| P11.C01 | Large Deviations and Normal Approximation for Binomial Sums | 427 | 440 | 13 |
| P11.C02 | Occupancy, Collisions and Coupon Collection | 440 | 446 | 6 |
| P11.C03 | Random Permutations and Random Mappings | 446 | 452 | 6 |
| P11.C04 | Sums, Products and Special Constants of Discrete Limits | 452 | 463 | 11 |
| **P12** | **ORDER RELATIONS BETWEEN STANDARD SEQUENCES, EXTREME ORDERS AND AVERAGE ORDERS** | 463 | 546 | 83 |
| P12.C01 | Order Relations Between Standard Sequences (n -> inf, constants fixed; each row is a proved comparison) | 463 | 495 | 32 |
| P12.C02 | Extreme Orders of Arithmetic Functions | 495 | 501 | 6 |
| P12.C03 | Average Orders and Counting Functions of Arithmetic Sets | 501 | 514 | 13 |
| P12.C04 | Bounds and Inequalities for Discrete Quantities (all machine-checked in the stated ranges) | 514 | 522 | 8 |
| P12.C05 | Continued Fractions, Euclid and Diophantine Limits | 522 | 531 | 9 |
| P12.C06 | Special Functions of Integer Index (asymptotics as the index n -> inf) | 531 | 541 | 10 |
| P12.C07 | Finite Field and Matrix Counting Limits | 541 | 546 | 5 |
| **P13** | **RAPIDLY AND SLOWLY CONVERGENT SEQUENCES FOR CONSTANTS, COUNTING LIMITS OF LATTICE MODELS AND RIEMANN SUMS** | 546 | 578 | 32 |
| P13.C01 | Convergence Rates of Classical Sequences for Constants (digits measured in exact Decimal arithmetic) | 546 | 560 | 14 |
| P13.C02 | Constants Defined by Discrete Limits and Sums (all machine-checked numerically) | 560 | 571 | 11 |
| P13.C03 | Riemann Sums as Discrete Limits (rate by Euler-Maclaurin) | 571 | 578 | 7 |
| **P14** | **FURTHER COEFFICIENT ASYMPTOTICS: ESSENTIAL SINGULARITIES, PERMUTATION CLASSES, TRIGONOMETRIC AND ROGERS-RAMANUJAN COUNTS** | 578 | 590 | 12 |
| P14.C01 | Coefficients of Functions With Essential Singularities and Permutation Classes | 578 | 586 | 8 |
| P14.C02 | Rogers-Ramanujan and Congruence-Restricted Partitions (Meinardus applications) | 586 | 590 | 4 |
| **P15** | **SIZES, DIGIT COUNTS, INFORMATION BOUNDS, UNIMODALITY AND GROWTH OF COUNTING SEQUENCES** | 590 | 605 | 15 |
| P15.C01 | Digit Counts, Information Bounds and Entropy | 590 | 599 | 9 |
| P15.C02 | Unimodality, Log-Concavity and Modes of Counting Sequences | 599 | 605 | 6 |
| **P16** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE LIMITS AND ASYMPTOTICS** | 605 | 683 | 78 |
| P16.C01 | Fallback Diagnosis: Choosing a Method When No Catalog Asymptotic Applies | 605 | 613 | 8 |
| P16.C02 | Exact Extensions That Stay Symbolic | 613 | 621 | 8 |
| P16.C03 | Borel-Pade Resummation, Optimal Truncation and Hyperasymptotics | 621 | 632 | 11 |
| P16.C04 | Cauchy-FFT Coefficient Extraction and Numerical Saddle-Point Methods | 632 | 641 | 9 |
| P16.C05 | Extrapolation Selection and Conditioning (measured digits, exact Decimal arithmetic unless stated) | 641 | 652 | 11 |
| P16.C06 | Coefficient Singularity Detection and Series Analysis | 652 | 657 | 5 |
| P16.C07 | Rigorous Error Bounds and Certification | 657 | 665 | 8 |
| P16.C08 | Fast Evaluation of Counting Sequences and Asymptotic Constants | 665 | 673 | 8 |
| P16.C09 | Failure Cases and Counterexamples of Each Fallback Method | 673 | 683 | 10 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-limits-and-asymptotics.md`, 960 lines, SHA-256 `dd8e2b32f7d7c7b2f7e0a40c0be71a7a74fe323d69ed9c463d22dbedb3a62309` |
| Table rows parsed | 181 |
| Rule lines parsed | 502 |
| **Leaves emitted below** | **683** |
| Source pipe-lines accounted for | 240 = 181 rows + 502 rule rows + 12 header rows + 12 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 683 of 683 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — ORDER SYMBOLS, GROWTH SCALES AND ASYMPTOTIC EXPANSIONS OF SEQUENCES  (leaves 0..50)


#### P01.C01 Order Symbols for Sequences (limit n -> inf unless stated)  (leaves 0..11, 12 leaves)

> Scope: Discrete limits and asymptotics: order symbols (O, o, Theta, Omega, omega, ~, Vinogradov) with their algebra and limit characterisations, growth hierarchies, asymptotic scales and expansions of sequences (uniqueness, operations, optimal truncation); limits of sequences and rates of convergence (Q- and R-order, linear, logarithmic), Stolz-Cesaro, Cesaro/Toeplitz means, Kronecker lemma, Fekete lemma, discrete mean-value results and discrete l'Hopital; asymptotics of discrete quantities (Stirling with coefficients and bounds, Gamma ratios, binomials and entropy forms, Catalan/Motzkin/Fuss-Catalan, Bell, Stirling and Eulerian numbers, Bernoulli/Euler numbers, derangements, involutions, trees, harmonic numbers, partitions with Hardy-Ramanujan-Rademacher and Meinardus, divisor, totient and prime-counting forms, Mertens, smooth numbers, lattice points); asymptotics of sums (Euler-Maclaurin with zeta constants, Boole, Abel-Plana, Laplace method for sums, Mellin transform method, Poisson summation); coefficient asymptotics from generating functions (Cauchy bounds, Darboux, Flajolet-Odlyzko transfer theorems, standard scale, meromorphic, saddle-point, Hayman admissibility, large powers, Lagrange inversion trees, Meinardus, circle method); Abelian and Tauberian theorems (Tauber, Littlewood, Hardy-Littlewood, Karamata, Wiener-Ikehara, Ingham); convergence acceleration of discrete limits (Aitken, Steffensen, Richardson-Salzer, Euler, van Wijngaarden, Cohen-Villegas-Zagier, Levin, Wynn epsilon, rho, theta, Lubkin, Kummer, Domb-Sykes) with measured digit counts; divide-and-conquer recurrence asymptotics (master theorem, Akra-Bazzi) and fluctuating asymptotics; probabilistic discrete asymptotics (local limits, birthday and coupon collector, permutation statistics); and a final part of fallback and approximation methods (Borel-Pade and hyperasymptotics, Cauchy-FFT coefficient extraction, numerical saddle-point and contour methods, differential approximants, extrapolation selection by sequence class, rigorous error bounds).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `2556801d` | `Rule` | `Big-O: a_n = O(b_n)` | `there are C > 0 and n_0 with abs(a_n) <= C*abs(b_n) for all n >= n_0 (equivalently limsup abs(a_n/b_n) < inf when b_n != 0 eventually); a statement a_n = O(b_n) is one-way (read left to right), O(b_n) denotes an unspecified sequence of this class` |
| 1 | `1af195c5` | `Rule` | `Little-o: a_n = o(b_n)` | `for every eps > 0 there is n_0(eps) with abs(a_n) <= eps*abs(b_n) for n >= n_0 (equivalently a_n/b_n -> 0 when b_n != 0 eventually); o(1) is exactly a null sequence, O(1) exactly a bounded sequence` |
| 2 | `84941ffd` | `Rule` | `Asymptotic Equivalence: a_n ~ b_n` | `a_n/b_n -> 1 (equivalently a_n = b_n*(1 + o(1))); an equivalence relation on eventually nonzero sequences; implies a_n = Theta(b_n); a_n ~ b_n only fixes the leading behaviour, not the difference (n + sqrt(n) ~ n)` |
| 3 | `50044a4c` | `Rule` | `Big-Theta (Knuth): a_n = Theta(b_n)` | `a_n = O(b_n) and b_n = O(a_n) (equivalently c_1*abs(b_n) <= abs(a_n) <= c_2*abs(b_n) eventually with c_1, c_2 > 0); an equivalence relation, strictly weaker than ~` |
| 4 | `beb0d35e` | `Rule` | `Big-Omega (Knuth): a_n = Omega(b_n)` | `b_n = O(a_n) (a lower bound for all large n); the Hardy-Littlewood Omega differs: a_n = Omega_HL(b_n) means limsup abs(a_n/b_n) > 0, i.e. a_n = o(b_n) fails, and Omega_+- records both signs of large values` |
| 5 | `7e104c15` | `Rule` | `Little-omega: a_n = omega(b_n)` | `b_n = o(a_n) (equivalently abs(a_n/b_n) -> inf)` |
| 6 | `6c2c1ab0` | `Rule` | `Vinogradov Notation` | `a << b means a = O(b); a >> b means b = O(a); a << b << a means a = Theta(b); the constants may depend on declared parameters only` |
| 7 | `8c7032dc` | `Rule` | `Limit Characterisation of Orders` | `if L = lim abs(a_n/b_n) exists in [0, inf] then L = 0 gives o, L < inf gives O, 0 < L < inf gives Theta, L = 1 gives ~ (for positive terms), L = inf gives omega` |
| 8 | `9e97abd3` | `Rule` | `Order Without a Limit` | `a_n = O(b_n) does not need lim a_n/b_n to exist: a_n = (2 + (-1)**n)*n is Theta(n) but a_n/n oscillates between 1 and 3 (so a_n is not ~ c*n for any c)` |
| 9 | `a1746d19` | `Rule` | `Order Relations Between Symbols` | `o(b) implies O(b); Theta(b) = O(b) and Omega(b) together; ~ implies Theta; O, Omega are reflexive and transitive (preorders); Theta is symmetric; o and omega are transitive and irreflexive` |
| 10 | `5b781d58` | `Rule` | `Order Symbols at a Finite Point: the same definitions with n` | `inf replaced by x -> a and neighbourhoods (for example sin(x) = x + O(x**3) as x -> 0); for sequences with parameter h = 1/n the two forms coincide` |
| 11 | `e8310744` | `Rule` | `Two-Sided and Multi-Index Variants` | `a(n,m) = O(b(n,m)) uniformly in a stated region (for example uniformly for 1 <= k <= n); without the stated uniformity an expression such as sum_(k<=n) O(k) is meaningless as a bound` |


#### P01.C02 Algebra of Order Symbols (sequences, n -> inf)  (leaves 12..24, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 12 | `d4d26bf6` | `Rule` | `Sum Rule` | `O(f) + O(g) = O(max(abs(f), abs(g))); in particular O(f) + O(f) = O(f) and o(f) + o(f) = o(f); O(f) + o(f) = O(f)` |
| 13 | `b6d12eb2` | `Rule` | `Product Rule` | `O(f)*O(g) = O(f*g); O(f)*o(g) = o(f*g); o(f)*o(g) = o(f*g); f*O(g) = O(f*g)` |
| 14 | `8bd92855` | `Rule` | `Composition of Orders` | `O(O(f)) = O(f); o(O(f)) = o(f); O(o(f)) = o(f); O(f) = O(c*f) for every constant c != 0` |
| 15 | `e38f9311` | `Rule` | `Power Rule: (O(f))**k = O(f**k) for fixed integer k >= 1; (1 + O(eps_n))**k = 1 + O(eps_n) for fixed real k when eps_n` | `0` |
| 16 | `2e63df4c` | `Rule` | `Reciprocal Rule: 1/(1 + O(eps_n)) = 1 - O(eps_n) when eps_n` | `0; 1/(a + o(1)) = 1/a + o(1) for a != 0` |
| 17 | `40ecfd0f` | `Rule` | `Absorption of Lower Orders` | `if g = o(f) then f + g ~ f and f + g = f*(1 + o(1)); if g = O(f) only, f + g may fail to be ~ f` |
| 18 | `2deb50e4` | `Rule` | `Equivalence and Arithmetic` | `a_n ~ b_n and c_n ~ d_n imply a_n*c_n ~ b_n*d_n, a_n/c_n ~ b_n/d_n and a_n**s ~ b_n**s for positive terms and real s; the sum a_n + c_n ~ b_n + d_n needs same-sign terms (n + 1 ~ n and -n ~ -n but the sum 1 is not ~ 0)` |
| 19 | `91245026` | `Rule` | `Equivalence and Exponentials: a_n ~ b_n does not imply e**a_n ~ e**b_n (a_n = n + 1, b_n = n); the correct condition is a_n - b_n` | `0` |
| 20 | `ee4c9ed4` | `Rule` | `Equivalence and Logarithms: if a_n ~ b_n and b_n` | `inf (or b_n -> L in (0, inf) with L != 1) then ln a_n ~ ln b_n; fails for b_n -> 1 (a_n = 1 + 1/n, b_n = 1 + 1/n**2)` |
| 21 | `be23f904` | `Rule` | `Equivalence and Summation (divergent case)` | `a_n ~ b_n, b_n > 0 and sum b_n = inf imply sum_(k<=n) a_k ~ sum_(k<=n) b_k` |
| 22 | `f446008d` | `Rule` | `Equivalence and Summation (convergent case)` | `a_n ~ b_n, b_n > 0 and sum b_n < inf imply the tails sum_(k>n) a_k ~ sum_(k>n) b_k` |
| 23 | `0d06b6f7` | `Rule` | `Order of Partial Sums` | `for b_k >= 0, sum_(k<=n) O(b_k) = O(sum_(k<=n) b_k) with one constant C valid for all k; for non-uniform constants the sum of n terms needs an explicit uniformity statement` |
| 24 | `f35ef46e` | `Rule` | `Landau Symbols Versus Taylor Remainders` | `f(x) = sum_(k<n) f^(k)(a)*(x-a)**k/k! + O((x-a)**n) for f in C^n; with f in C^(n+1) the remainder is O((x-a)**(n+1)); the discrete form uses Delta**k f` |


#### P01.C03 Growth Hierarchy of Sequences (each entry: left side is o of the right side)  (leaves 25..39, 15 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Strict Growth Chain (n -> inf, all constants fixed)** | |
| 25 | `e136310b` | `Row` | `ln ln n, (ln n)**a, n**eps, n**b, c**n, n!, n**n, c**(n**2)` | `each term is o of the next for a > 0, 0 < eps < b, c > 1: (ln n)**a = o(n**eps), n**b = o(c**n), c**n = o(n!), n! = o(n**n), n**n = o(c**(n**2))` |
| 26 | `d22b9a40` | `Row` | `ln n!, n ln n` | `ln n! = n*ln(n) - n + O(ln n), hence ln n! ~ n*ln n and n! = e**(Theta(n ln n))` |
| 27 | `31c78416` | `Row` | `quasi-polynomial n**(ln n)` | `n**b = o(n**(ln n)) and n**(ln n) = o(c**n) for every b and every c > 1 (sits between polynomial and exponential)` |
| 28 | `65bb828c` | `Row` | `exp(sqrt(ln n))` | `between every power of ln n and every n**eps: (ln n)**a = o(exp(sqrt(ln n))) and exp(sqrt(ln n)) = o(n**eps)` |
| 29 | `95a45c63` | `Row` | `exp(c*n**a), 0 < a < 1` | `stretched exponential: n**b = o(exp(c*n**a)) and exp(c*n**a) = o(d**n) for every d > 1 (the scale of ln p(n) ~ pi*sqrt(2n/3))` |
| | | | **Iterated Logarithms and Inverse Functions** | |
| 30 | `e1e715cd` | `Row` | `ln* n (iterated logarithm)` | `grows slower than ln ln n and than every fixed iterate ln^(k) n` |
| 31 | `187b48e0` | `Row` | `alpha(n) inverse Ackermann` | `grows slower than every fixed number of iterated logarithms ln*(ln*(...)); alpha(n) <= 4 for all practical n` |
| 32 | `a6540f55` | `Row` | `Fibonacci F_n, golden ratio phi` | `F_n ~ phi**n/sqrt(5) with phi = (1 + sqrt(5))/2, so ln F_n ~ n*ln(phi)` |
| | | | **Sums of Powers and Logarithms (Theta level)** | |
| 33 | `6ec7c7cb` | `Row` | `sum_(k<=n) k**a, a > -1` | `~ n**(a+1)/(a+1) (Stolz-Cesaro with b_n = n**(a+1))` |
| 34 | `8f3ecd57` | `Row` | `sum_(k<=n) 1/k` | `~ ln n` |
| 35 | `89ad0a09` | `Row` | `sum_(k<=n) ln k` | `~ n*ln n (Euler-Maclaurin: n*ln n - n + (1/2) ln n + ln(sqrt(2*pi)) + 1/(12n) - ...)` |
| 36 | `b8ca42ba` | `Row` | `sum_(k<=n) k*ln k` | `~ (n**2/2)*ln n (exactly ln of the hyperfactorial)` |
| 37 | `b2c56e6d` | `Row` | `sum_(k<=n) 1/(k ln k)` | `~ ln ln n (diverges), whereas sum 1/(k (ln k)**2) converges (Bertrand scale)` |
| 38 | `cb2bb49c` | `Row` | `sum_(k<=n) k**k` | `~ n**n (dominated by the last term, ratio of consecutive terms -> inf)` |
| 39 | `3bf3ab1a` | `Row` | `sum_(k<=n) k!` | `~ n!*(1 + 1/n + 1/n**2 + 2/n**3 + 5/n**4 + 15/n**5 + 52/n**6 + ...) (the coefficient of n**(-j) is the Bell number B_(j-1) for j >= 1)` |


#### P01.C04 Asymptotic Scales and Expansions of Sequences  (leaves 40..50, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 40 | `c3229ede` | `Rule` | `Asymptotic Scale: a sequence of positive sequences phi_k(n) with phi_(k+1)(n) = o(phi_k(n)) (n` | `inf); standard scales are n**(-k), n**(-k/2), n**a*(ln n)**b, and exponential-logarithmic scales closed under addition, multiplication and powers (Hardy fields)` |
| 41 | `380758d0` | `Rule` | `Poincare Asymptotic Expansion` | `a_n ~ sum_(k>=0) c_k*phi_k(n) means a_n - sum_(k<K) c_k*phi_k(n) = O(phi_K(n)) (equivalently o(phi_(K-1))) for every K; the series need not converge` |
| 42 | `066de5c2` | `Rule` | `Uniqueness of Expansions` | `for a fixed scale the coefficients are unique, c_K = lim_(n->inf) (a_n - sum_(k<K) c_k*phi_k(n))/phi_K(n); different sequences can share all coefficients (a_n and a_n + exp(-sqrt(n)) have the same expansion in the scale n**(-k))` |
| 43 | `cc8f9e1d` | `Rule` | `Algebra of Asymptotic Expansions` | `expansions in the scale n**(-k) can be added, multiplied (Cauchy product), divided when c_0 != 0, and composed with 1/(1 + x) type maps; powers and exponentials of expansions follow by formal series operations` |
| 44 | `d6a3c63c` | `Rule` | `Differences of Expansions` | `if a_n ~ sum_(k>=0) c_k*n**(-k) then Delta a_n = a_(n+1) - a_n has the expansion obtained termwise from (n+1)**(-k) - n**(-k) (valid because shifts by one unit preserve O(n**(-K)) bounds), unlike differentiation of expansions of functions, which needs a separate hypothesis` |
| 45 | `e8db8623` | `Rule` | `Summation of Expansions` | `a termwise sum of an expansion is not an expansion of the partial sum; sum_(k<=n) a_k needs Euler-Maclaurin with an additive constant fixed by the whole sequence, c_0*n + c_1*ln(n) + C + c_2*(-1/n) + ...` |
| 46 | `63dd5c2d` | `Rule` | `Exponentially Small Terms` | `expansions in n**(-k) cannot see terms of size exp(-c*n**a); for the integer partitions the correction to ln of the modular formula is O(exp(-4*pi**2/t))` |
| 47 | `29a3d109` | `Rule` | `Optimal Truncation of Divergent Expansions` | `when c_k ~ k!/A**k the terms c_k*n**(-k) decrease until k ~ A*n and then grow; the smallest term has size ~ sqrt(2*pi*A*n)*exp(-A*n) and bounds the attainable accuracy of the truncated sum (for the Euler series sum (-1)**k*k!*x**k at x = 0.1 the smallest term is 10!*0.1**10 = 3.6288e-4 against sqrt(2*pi/x)*exp(-1/x) = 3.599e-4)` |
| 48 | `3ace5305` | `Rule` | `Gevrey-1 Asymptotic Series` | `coefficients bounded by C*A**(-k)*k! (factorial divergence); the Borel transform converges in a disc of radius A and the series is Borel summable if it extends to a sector (see the fallback part)` |
| 49 | `1fb16b3b` | `Rule` | `Expansions with Logarithms` | `a_n ~ n**a*sum_(j>=0) sum_(k>=0) c_(j,k)*(ln n)**j*n**(-k) is the typical form for coefficients with logarithmic singularities (a_n = H_n = ln n + gamma + 1/(2n) - ...)` |
| 50 | `620f2cc8` | `Rule` | `Stirling Large-Order Behaviour` | `the Stirling coefficients c_k = B_(2k)/(2k*(2k-1)) satisfy c_k ~ (-1)**(k+1)*2*(2k-2)!/(2*pi)**(2k), so the series ln n! - (n ln n - n + (1/2) ln(2 pi n)) has factorial divergence with Borel singularities at +-2*pi*i` |


### Part P02 — LIMITS OF SEQUENCES, CONVERGENCE RATES, STOLZ-CESARO AND DISCRETE MEAN-VALUE RESULTS  (leaves 51..110)


#### P02.C01 Rates and Orders of Convergence of Sequences (error e_n = a_n - L, L the limit)  (leaves 51..65, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 51 | `450596e1` | `Rule` | `Q-Order of Convergence` | `the sequence has Q-order p >= 1 if limsup abs(e_(n+1))/abs(e_n)**p = C with 0 < C < inf; p = 1 with C < 1 is Q-linear (rate C), p = 1 with C = 0 is Q-superlinear, p = 2 quadratic, p = 3 cubic` |
| 52 | `e497f2b2` | `Rule` | `R-Order of Convergence` | `the sequence has R-order p if abs(e_n) <= eps_n for a sequence eps_n of Q-order p (R-order is implied by Q-order and is the weaker notion; monotonicity of errors is not required)` |
| 53 | `bcdda6cb` | `Rule` | `Linear Convergence Rate` | `abs(e_n) ~ c*r**n with 0 < r < 1 gives -log10(r) digits per step; the number of steps for d digits is about d/(-log10 r)` |
| 54 | `19d00ce1` | `Rule` | `Sublinear (Logarithmic) Convergence: abs(e_(n+1))/abs(e_n)` | `1; typical form e_n ~ c*n**(-s) with ratio 1 - s/n + O(1/n**2), digits grow like s*log10(n) so each extra digit multiplies the work by 10**(1/s)` |
| 55 | `e57f9013` | `Rule` | `Superlinear Convergence of Order p` | `abs(e_n) ~ C**((p**n - 1)/(p - 1))*abs(e_0)**(p**n); the number of correct digits is multiplied by p at every step once the error is small` |
| 56 | `edf30cca` | `Rule` | `Estimating the Order From Iterates` | `p ~ ln(abs(e_(n+1)/e_n))/ln(abs(e_n/e_(n-1))); when L is unknown use the differences d_n = abs(a_(n+1) - a_n), valid for p > 1 (for linear convergence the same formula returns 1)` |
| 57 | `6fca7873` | `Rule` | `Delahaye-Germain-Bonne Remanence Theorem: no sequence transformation can accelerate every sequence of a class S which is too large; in particular none accelerates all monotone logarithmically convergent sequences (a_(n+1) - L)/(a_n - L)` | `1, so every accelerator is tied to an assumed error model (Brezinski-Redivo Zaglia)` |
| 58 | `623ce5dc` | `Rule` | `Definition of Acceleration: a transformation T maps a_n to t_n and accelerates a_n if (t_n - L)/(a_n - L)` | `0; it is regular if it preserves the limit for every convergent sequence; the Shanks, Aitken and Richardson transformations are regular on their kernels but not on all convergent sequences` |
| 59 | `19b164d8` | `Rule` | `Newton Iteration Rates` | `quadratic convergence at a simple root with e_(n+1) ~ (f''(L)/(2 f'(L)))*e_n**2; at a root of multiplicity m the convergence is linear with rate (m-1)/m` |
| 60 | `307caa7c` | `Rule` | `Secant and Halley Rates` | `the secant iteration has R-order (1 + sqrt(5))/2 = 1.6180339887; Halley's iteration converges cubically at simple roots` |
| 61 | `9c5c7423` | `Rule` | `Fixed-Point Iteration Rate` | `x_(n+1) = g(x_n) with g'(L) = 0 and g^(k)(L) = 0 for 1 <= k < p, g^(p)(L) != 0 converges with order p and constant abs(g^(p)(L))/p!; with 0 < abs(g'(L)) < 1 the rate is abs(g'(L)); g'(L) = 1 gives logarithmic convergence (see Parabolic Fixed Points in the difference-equations catalog)` |
| 62 | `ffb7d2f7` | `Rule` | `Ratio of Consecutive Terms: if a_(n+1)/a_n` | `r then a_n**(1/n) -> r, and the terms are r**n*e**(o(n)); finer information needs a_(n+1)/a_n = r*(1 + alpha/n + O(1/n**2)), which gives a_n ~ C*r**n*n**alpha with C > 0 for a convergent constant C` |
| 63 | `3668d278` | `Rule` | `Gauss-Type Ratio Theorem` | `if a_(n+1)/a_n = 1 + alpha/n + O(1/n**2) with a_n > 0 then a_n*n**(-alpha) converges to a positive limit, in particular a_n = Theta(n**alpha) (this is the discrete form of the Gauss and Raabe tests)` |
| 64 | `dbfae2e5` | `Rule` | `Ostrowski Limit-Set Theorem: if a_n is bounded and a_(n+1) - a_n` | `0 then the set of limit points of a_n is the whole interval [liminf a_n, limsup a_n]; a_(n+1) - a_n -> 0 alone does not give convergence (ln n, sqrt(n), H_n)` |
| 65 | `69c72364` | `Rule` | `Differences and Linear Growth: Delta a_n` | `L implies a_n/n -> L (Stolz-Cesaro with b_n = n); in particular Delta a_n -> 0 gives only a_n = o(n), and the converse fails (see Failure of the Converse)` |


#### P02.C02 Stolz-Cesaro Theorem and Cesaro-Type Limits  (leaves 66..84, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 66 | `81d842c7` | `Rule` | `Stolz-Cesaro (inf/inf form): if b_n is strictly increasing with b_n` | `inf (a_n arbitrary) and (a_(n+1) - a_n)/(b_(n+1) - b_n) -> l in [-inf, inf] then a_n/b_n -> l; the same holds for b_n strictly decreasing to -inf` |
| 67 | `d4afbfb4` | `Rule` | `Stolz-Cesaro (0/0 form): if a_n` | `0, b_n -> 0 and b_n strictly decreasing (or increasing) then (a_(n+1) - a_n)/(b_(n+1) - b_n) -> l implies a_n/b_n -> l` |
| 68 | `0346b2ee` | `Rule` | `Stolz-Cesaro for liminf and limsup` | `with b_n strictly increasing to inf, liminf (Delta a_n/Delta b_n) <= liminf (a_n/b_n) <= limsup (a_n/b_n) <= limsup (Delta a_n/Delta b_n)` |
| 69 | `8852d875` | `Rule` | `Failure of the Converse: a_n = n + (-1)**n, b_n = n has a_n/b_n` | `1 while (a_(n+1) - a_n)/(b_(n+1) - b_n) = 1 + 2*(-1)**(n+1) alternates between 3 and -1 (the discrete analogue of the failure of the converse of l'Hopital)` |
| 70 | `689ff5ec` | `Rule` | `Discrete l'Hopital Rule` | `the Stolz-Cesaro theorem is the sequence version of l'Hopital's rule, with Delta replacing d/dx; it needs b_n strictly monotone and no condition on a_n beyond the existence of the limit of the difference quotient` |
| 71 | `4125c5e1` | `Rule` | `Cesaro Mean Theorem: a_n` | `L implies (a_1 + ... + a_n)/n -> L (Stolz-Cesaro with b_n = n); for L = +-inf also true; the converse fails ((-1)**n has Cesaro limit 0 but diverges)` |
| 72 | `2bd2493a` | `Rule` | `Geometric Mean Theorem: a_n > 0 and a_n` | `L in [0, inf] imply (a_1*...*a_n)**(1/n) -> L (apply the Cesaro mean theorem to ln a_n)` |
| 73 | `08bd1081` | `Rule` | `Cauchy Ratio-to-Root Theorem: a_n > 0 and a_(n+1)/a_n` | `L imply a_n**(1/n) -> L; the converse fails (a_n = 2**((-1)**n) has a_n**(1/n) -> 1 but a_(n+1)/a_n alternates between 4 and 1/4)` |
| 74 | `ffe268e0` | `Rule` | `Ratio-Root Inequality` | `liminf a_(n+1)/a_n <= liminf a_n**(1/n) <= limsup a_n**(1/n) <= limsup a_(n+1)/a_n for a_n > 0` |
| 75 | `9c11902a` | `Rule` | `Harmonic Mean Theorem: a_n > 0 and a_n` | `L > 0 imply n/(1/a_1 + ... + 1/a_n) -> L; with the arithmetic and geometric means the chain A >= G >= H holds termwise` |
| 76 | `f58683d1` | `Rule` | `Toeplitz Lemma (weighted means): p_k > 0, P_n = p_1 + ... + p_n` | `inf and a_n -> L imply (p_1*a_1 + ... + p_n*a_n)/P_n -> L` |
| 77 | `e40e29e9` | `Rule` | `Silverman-Toeplitz Theorem: the matrix method s_n` | `sum_k t_(nk)*s_k is regular (maps every convergent sequence to a sequence with the same limit) iff sum_k abs(t_(nk)) <= M for all n, t_(nk) -> 0 for each k, and sum_k t_(nk) -> 1` |
| 78 | `c76c9161` | `Rule` | `Kronecker Lemma: if sum_(n>=1) a_n converges and 0 < b_n increases to inf then (1/b_n)*sum_(k<=n) b_k*a_k` | `0` |
| 79 | `041946d9` | `Rule` | `Cesaro-Stolz Summation Corollary` | `if Delta a_n ~ c*n**(alpha-1) with alpha > 0 then a_n ~ c*n**alpha/alpha; if sum_(k<=n) b_k diverges and a_n ~ b_n with b_n > 0 then sum_(k<=n) a_k ~ sum_(k<=n) b_k` |
| 80 | `636ac2ad` | `Rule` | `Fekete Subadditive Lemma` | `if a_(m+n) <= a_m + a_n for all m, n then lim a_n/n exists in [-inf, inf) and equals inf_n a_n/n; for superadditive sequences lim a_n/n = sup_n a_n/n; used for existence of growth constants (connective constant, entropy, Lyapunov exponent)` |
| 81 | `bfd5656c` | `Rule` | `Fekete Generalisation (de Bruijn-Erdos)` | `if a_(m+n) <= a_m + a_n + phi(m + n) with phi nondecreasing and sum phi(n)/n**2 convergent then a_n/n still converges` |
| 82 | `57e281d5` | `Rule` | `Weyl Equidistribution Averages: for irrational alpha and Riemann integrable f on [0, 1], (1/N)*sum_(n=0..N-1) f(frac(n*alpha))` | `integral(0..1) f(x) dx (ergodic mean of the rotation); Weyl criterion: equidistribution iff (1/N)*sum e**(2*pi*i*h*x_n) -> 0 for every integer h != 0` |
| 83 | `08245074` | `Rule` | `Koksma Inequality` | `abs((1/N)*sum_(n<N) f(x_n) - integral(0..1) f) <= V(f)*D_N* with V(f) the total variation and D_N* the star discrepancy; for badly approximable alpha the rotation has D_N* = O(ln N/N)` |
| 84 | `346fa2b3` | `Rule` | `Cesaro Means of Fourier-Type Sequences: (1/N)*sum_(n=1..N) e**(i*n*theta)` | `0 for theta not in 2*pi*Z with bound 2/(N*abs(e**(i*theta) - 1)), so the Cesaro limit of a bounded oscillatory sequence is 0 although it diverges` |


#### P02.C03 Limits Obtained from Stolz-Cesaro and Cesaro Theorems (n -> inf)  (leaves 85..102, 18 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Power and Harmonic Sums** | |
| 85 | `19a17512` | `Row` | `(1**p + 2**p + ... + n**p)/n**(p+1), p > -1` | `1/(p+1)` |
| 86 | `76628b35` | `Row` | `(1 + 1/2 + ... + 1/n)/ln n` | `1` |
| 87 | `ffaf1c35` | `Row` | `(1/n)*(1 + 1/2 + ... + 1/n)` | `0 (Cesaro mean of 1/k, equal to H_n/n ~ ln(n)/n)` |
| 88 | `8169ca92` | `Row` | `(1/n**2)*sum_(k=1..n) floor(k*x), real x` | `x/2` |
| 89 | `054d1fc7` | `Row` | `(1 + 2 + ... + n)/n**2` | `1/2` |
| | | | **Roots and Factorial-Type Limits** | |
| 90 | `33ec8e6f` | `Row` | `(n!)**(1/n)/n` | `1/e (ratio theorem with (n+1)!/(n+1)**(n+1)*n**n/n! = (n/(n+1))**n -> 1/e)` |
| 91 | `38816636` | `Row` | `(n!)**(1/n)` | `~ n/e and tends to inf` |
| 92 | `347af4e8` | `Row` | `binom(2n, n)**(1/n)` | `4` |
| 93 | `affd34df` | `Row` | `binom(2n, n)/binom(2n+2, n+1)` | `1/4 (equals (n+1)/(2*(2n+1)), consecutive central binomial ratio)` |
| 94 | `4ade0341` | `Row` | `(a_1 + ... + a_n)/n for a_n = n**(1/n)` | `1 (Cesaro mean of a sequence tending to 1)` |
| 95 | `5543cf3e` | `Row` | `(1/sqrt(n))*(1 + 1/sqrt(2) + ... + 1/sqrt(n))` | `2 (Stolz-Cesaro with b_n = sqrt(n): sum_(k<=n) k**(-1/2) ~ 2*sqrt(n))` |
| 96 | `795cb4a2` | `Row` | `n*(n**(1/n) - 1)/ln n` | `1` |
| | | | **Ratio-of-Sums Limits** | |
| 97 | `bd8150bb` | `Row` | `(sum_(k=1..n) k**k)/n**n` | `1` |
| 98 | `b90d965f` | `Row` | `(sum_(k=0..n) k!)/n!` | `1` |
| 99 | `737cce71` | `Row` | `(sum_(k=0..n) 2**k)/2**n` | `2` |
| 100 | `c83c0121` | `Row` | `(ln n!)/(n ln n)` | `1` |
| 101 | `04674a51` | `Row` | `(sum_(k=1..n) ln k)/(n ln n)` | `1` |
| 102 | `fda2eb59` | `Row` | `(a_n - a_(n-1))/(b_n - b_(n-1)) for a_n = H_n, b_n = ln n` | `-> 1 since ln(1 + 1/n) ~ 1/n (checks H_n ~ ln n)` |


#### P02.C04 Discrete Mean-Value Theorems and Rolle-Type Results  (leaves 103..110, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 103 | `94448318` | `Rule` | `Discrete Mean-Value Inequality` | `for a real sequence and m < n, min_(m<=k<n) Delta a_k <= (a_n - a_m)/(n - m) <= max_(m<=k<n) Delta a_k (the average slope is an average of the one-step slopes)` |
| 104 | `79ff7a5f` | `Rule` | `Discrete Cauchy Mean Value Theorem` | `for b strictly increasing, (a_n - a_m)/(b_n - b_m) lies between the minimum and maximum of Delta a_k/Delta b_k over m <= k < n (mediant inequality: a weighted mean of the quotients with weights Delta b_k > 0)` |
| 105 | `a05cc4c0` | `Rule` | `Discrete Rolle Theorem` | `if a_m = a_n with m < n then Delta a_k >= 0 for some k and Delta a_j <= 0 for some j in [m, n-1]; a strictly positive and a strictly negative step both occur unless the sequence is constant on [m, n]` |
| 106 | `0e0686dd` | `Rule` | `Mean Value for Higher Differences` | `for f in C**k, Delta**k f(x) = f**(k)(xi) for some xi in (x, x + k) (h = 1); for h > 0, Delta_h**k f(x) = h**k*f**(k)(xi) with xi in (x, x + k*h)` |
| 107 | `4486430e` | `Rule` | `Discrete Taylor Theorem (Newton Series)` | `f(n + t) = sum_(k=0..m-1) binom(t, k)*Delta**k f(n) + R_m with R_m = binom(t, m)*f**(m)(xi) for f in C**m and real t, xi in the convex hull of n, n + m - 1 and n + t (interpolation error of the m-point Newton polynomial); for integer t the Newton series is finite and exact with m = t + 1` |
| 108 | `6e540481` | `Rule` | `Discrete Monotonicity Criterion` | `Delta a_n >= 0 for all n iff a_n is nondecreasing; Delta**2 a_n >= 0 iff a_n is convex; a convex sequence on n >= 0 that is bounded above is nonincreasing (Delta a_n is nondecreasing and must stay <= 0)` |
| 109 | `13332701` | `Rule` | `Discrete Fermat Principle` | `an interior local maximum (a_n >= a_(n-1) and a_n >= a_(n+1)) forces Delta a_(n-1) >= 0 >= Delta a_n; a sequence with Delta a_n changing sign once has a unique peak` |
| 110 | `b243a3e4` | `Rule` | `Discrete Intermediate Value` | `an integer sequence with abs(Delta a_n) <= 1 takes every integer between a_m and a_n on [m, n] (a lattice path cannot skip values)` |


### Part P03 — ASYMPTOTICS OF CLASSICAL DISCRETE QUANTITIES  (leaves 111..190)


#### P03.C01 Stirling's Formula, Gamma Function and Factorial Bounds  (leaves 111..124, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 111 | `039659c5` | `Rule` | `Stirling's Formula: n! ~ sqrt(2*pi*n)*(n/e)**n (n` | `inf); equivalently ln n! = n*ln(n) - n + (1/2)*ln(2*pi*n) + o(1); Gamma(z) ~ sqrt(2*pi/z)*(z/e)**z for z -> inf in the sector abs(arg z) < pi - delta` |
| 112 | `3b48ca7b` | `Rule` | `Stirling Series with Remainder` | `ln n! = n*ln(n) - n + (1/2)*ln(2*pi*n) + sum_(k=1..m) B_(2k)/(2k*(2k-1)*n**(2k-1)) + R_m(n) for real n > 0, and R_m has the sign of, and is bounded in modulus by, the first omitted term B_(2m+2)/((2m+2)*(2m+1)*n**(2m+1))` |
| 113 | `8413c9c2` | `Rule` | `Stirling Coefficients Gamma Form` | `Gamma(z) ~ sqrt(2*pi/z)*(z/e)**z*sum_(k>=0) g_k/z**k with g_0..g_6 = 1, 1/12, 1/288, -139/51840, -571/2488320, 163879/209018880, 5246819/75246796800 (the coefficients of exp(sum_k B_(2k)/(2k*(2k-1)*z**(2k-1))))` |
| 114 | `b79c805b` | `Rule` | `Robbins Bounds` | `sqrt(2*pi*n)*(n/e)**n*e**(1/(12n+1)) < n! < sqrt(2*pi*n)*(n/e)**n*e**(1/(12n)) for every integer n >= 1` |
| 115 | `46be5e95` | `Rule` | `Gamma Ratio Expansion: Gamma(z+a)/Gamma(z+b) ~ z**(a-b)*(1 + (a-b)*(a+b-1)/(2z) + O(z**(-2))) for fixed real a, b as z` | `inf in abs(arg z) < pi` |
| 116 | `fb80dd74` | `Rule` | `Gamma(n+1/2)` | `Gamma(n + 1/2) = (2n)!*sqrt(pi)/(4**n*n!) ~ sqrt(2*pi)*(n/e)**n*(1 - 1/(24n) + 1/(1152*n**2) - ...)` |
| 117 | `2e2d67ce` | `Rule` | `Gosper Approximation` | `n! ~ sqrt((2n + 1/3)*pi)*(n/e)**n with ln-error about -1/(144*n**2) (error of order n**(-2), measured)` |
| 118 | `dc15be6b` | `Rule` | `Ramanujan Approximation` | `n! ~ sqrt(pi)*(n/e)**n*(8n**3 + 4n**2 + n + 1/30)**(1/6) with ln-error of order n**(-4) (measured 9.49e-12 at n = 100)` |
| 119 | `190afb72` | `Rule` | `Burnside Approximation` | `n! ~ sqrt(2*pi)*((n + 1/2)/e)**(n + 1/2) with ln-error about 1/(24n) (order n**(-1), measured), a simple but only first-order improvement over crude forms` |
| 120 | `e28e25b2` | `Rule` | `Nemes Approximation` | `Gamma(z) ~ sqrt(2*pi/z)*((z + 1/(12z - 1/(10z)))/e)**z with ln-error of order z**(-5) (measured 1.96e-8 at z = 8, 6.2e-10 at z = 16, 1.9e-11 at z = 32)` |
| 121 | `b8262a2a` | `Rule` | `Wallis Product Form` | `(2n)!!/(2n-1)!! = 4**n/binom(2n, n) ~ sqrt(pi*n)*(1 + 1/(8n) + ...); the partial product prod_(k=1..n) (2k)**2/((2k-1)*(2k+1)) = (pi/2)*(1 - 1/(4n) + O(1/n**2)) increases to pi/2` |
| 122 | `5a048cdd` | `Rule` | `Legendre Formula` | `the exponent of the prime p in n! is v_p(n!) = sum_(k>=1) floor(n/p**k) = (n - s_p(n))/(p - 1) with s_p(n) the base-p digit sum; hence ln n! = sum_(p<=n) v_p(n!)*ln p` |
| 123 | `316f1580` | `Rule` | `Hyperfactorial Constant` | `sum_(k=1..n) k*ln k = (n**2/2 + n/2 + 1/12)*ln n - n**2/4 + ln A + O(1/n**2) with Glaisher-Kinkelin constant A = 1.2824271291006226 (A = exp(1/12 - zeta'(-1)))` |
| 124 | `fd06f195` | `Rule` | `Barnes G Asymptotics` | `ln G(n+1) = ln prod_(k=1..n-1) k! = (n**2/2)*ln n - 3*n**2/4 + (n/2)*ln(2*pi) - (1/12)*ln n + zeta'(-1) + O(1/n**2) with zeta'(-1) = -0.1654211437004509` |


#### P03.C02 Factorial-Type Asymptotic Table  (leaves 125..137, 13 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Factorials and Double Factorials** | |
| 125 | `1435f530` | `Row` | `n!` | `sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12n) + 1/(288*n**2) - 139/(51840*n**3) - 571/(2488320*n**4) + ...)` |
| 126 | `04a316a0` | `Row` | `(2n-1)!! = (2n)!/(2**n*n!)` | `~ sqrt(2)*(2n/e)**n (ln-error O(1/n))` |
| 127 | `727802a6` | `Row` | `(2n)!! = 2**n*n!` | `~ sqrt(2*pi*n)*(2n/e)**n` |
| 128 | `835e552e` | `Row` | `(3n)!/(n!)**3` | `~ sqrt(3)*27**n/(2*pi*n) (multinomial with equal parts)` |
| 129 | `733b703d` | `Row` | `(2n)!/(n!)**2 = binom(2n, n)` | `~ 4**n/sqrt(pi*n)*(1 - 1/(8n) + 1/(128*n**2) + 5/(1024*n**3) - 21/(32768*n**4) + ...)` |
| 130 | `524cae97` | `Row` | `1/binom(2n, n)` | `~ sqrt(pi*n)/4**n (reciprocal central binomial)` |
| 131 | `8fd86574` | `Row` | `n!/(n/e)**n` | `~ sqrt(2*pi*n); the ratio increases the relative accuracy to 1/(12n) in the next order` |
| | | | **Hyper- and Super-Factorials** | |
| 132 | `04320c9f` | `Row` | `H(n) = prod_(k=1..n) k**k` | `~ A*n**(n**2/2 + n/2 + 1/12)*e**(-n**2/4), A = 1.2824271291` |
| 133 | `102bed5b` | `Row` | `G(n+1) = prod_(k=0..n-1) k!` | `ln G(n+1) = (n**2/2)*ln n - 3*n**2/4 + (n/2)*ln(2*pi) - (1/12)*ln n + zeta'(-1) + ...` |
| 134 | `e3b568ce` | `Row` | `prod_(k=1..n) k! (superfactorial sf(n))` | `= G(n+2); ln sf(n) ~ (n**2/2)*ln n - 3*n**2/4 + ...` |
| | | | **Prime-Related Products** | |
| 135 | `480f0161` | `Row` | `p# = prod_(q<=p) q (primorial)` | `ln p# = theta(p) ~ p (equivalent to the prime number theorem)` |
| 136 | `b040cc29` | `Row` | `lcm(1, 2, ..., n)` | `ln lcm(1..n) = psi(n) ~ n (equivalent to the prime number theorem); lcm(1..n) >= 2**n for n >= 7 (Nair; machine-checked for n < 3000)` |
| 137 | `0bc8d5be` | `Row` | `n! divisible by p exactly` | `v_p(n!) = (n - s_p(n))/(p - 1) (Legendre), so v_2(n!) = n - s_2(n)` |


#### P03.C03 Binomial and Multinomial Asymptotics  (leaves 138..149, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 138 | `bcbc86a6` | `Rule` | `Binomial With Fixed k: binom(n, k) ~ n**k/k! as n` | `inf for fixed k, with binom(n, k) = (n**k/k!)*(1 - k(k-1)/(2n) + O(n**(-2)))` |
| 139 | `e78e535f` | `Rule` | `Binomial Entropy Form` | `for fixed 0 < alpha < 1 with alpha*n integer, binom(n, alpha*n) ~ 2**(n*H(alpha))/sqrt(2*pi*n*alpha*(1-alpha)) with the binary entropy H(alpha) = -alpha*log2(alpha) - (1-alpha)*log2(1-alpha); relative error O(1/n)` |
| 140 | `b695b8c0` | `Rule` | `Binomial Entropy Bounds` | `for 0 < alpha < 1 and alpha*n integer, 2**(n*H(alpha))/sqrt(8*n*alpha*(1-alpha)) <= binom(n, alpha*n) <= 2**(n*H(alpha))/sqrt(2*pi*n*alpha*(1-alpha)) (MacWilliams-Sloane, machine-checked for sampled n up to 400)` |
| 141 | `9e0980cb` | `Rule` | `Binomial Elementary Bounds` | `(n/k)**k <= binom(n, k) <= (e*n/k)**k for 1 <= k <= n; and sum_(j<=alpha*n) binom(n, j) <= 2**(n*H(alpha)) for 0 < alpha <= 1/2` |
| 142 | `e5c10c10` | `Rule` | `Binomial Tail Sum Below the Middle` | `for 0 < alpha < 1/2, sum_(j<=alpha*n) binom(n, j) ~ binom(n, alpha*n)*(1 - alpha)/(1 - 2*alpha) (geometric tail with ratio alpha/(1-alpha))` |
| 143 | `6f0db9a5` | `Rule` | `de Moivre-Laplace Local Limit` | `binom(n, k)*p**k*(1-p)**(n-k) = (1/sqrt(2*pi*n*p*q))*exp(-(k - n*p)**2/(2*n*p*q))*(1 + o(1)) uniformly for abs(k - n*p) = o((n*p*q)**(2/3)); the case p = 1/2 gives binom(n, n/2 + x*sqrt(n)/2) ~ 2**n*sqrt(2/(pi*n))*e**(-x**2/2)` |
| 144 | `04325f79` | `Rule` | `Multinomial Entropy Form` | `n!/(k_1!*...*k_m!) with k_i = alpha_i*n ~ exp(n*H(alpha))/((2*pi*n)**((m-1)/2)*sqrt(alpha_1*...*alpha_m)) with the natural-log entropy H = -sum alpha_i*ln(alpha_i)` |
| 145 | `09a6ed1a` | `Rule` | `Poisson Limit of the Binomial: binom(n, k)*p**k*(1-p)**(n-k)` | `e**(-lambda)*lambda**k/k! as n -> inf with n*p -> lambda; Le Cam bound: the total variation distance between Bin(n, p) and Poisson(n*p) is at most n*p**2 (for n = 100, p = 0.02 the exact distance is 0.0046 against the bound 0.04)` |
| 146 | `108c8a65` | `Rule` | `Franel and Apery-Type Central Sums` | `sum_k binom(n, k)**2 = binom(2n, n) exactly, with growth 4**n/sqrt(pi*n); the Franel numbers f_n = sum_k binom(n, k)**3 satisfy f_n ~ (2*sqrt(3)/(3*pi))*8**n/n (constant 0.367553, confirmed by Richardson extrapolation to 1e-6)` |
| 147 | `a2225ac7` | `Rule` | `Alternating Binomial Sums` | `sum_(k=0..n) (-1)**k*binom(n, k)*f(k) = (-1)**n*Delta**n f(0) (n-th difference), which is the discrete source of Rice-type integrals in the fallback part` |
| 148 | `133dbd66` | `Rule` | `Trinomial and Central Coefficient Growth` | `the central trinomial coefficient [x**n](1 + x + x**2)**n ~ 3**(n + 1/2)/(2*sqrt(pi*n)) (large-powers saddle point with B(z) = 1 + z + z**2, zeta = 1)` |
| 149 | `0489452d` | `Rule` | `Catalan Series Expansion` | `C_n = binom(2n, n)/(n + 1) = 4**n/(sqrt(pi)*n**(3/2))*(1 - 9/(8n) + 145/(128*n**2) - 1155/(1024*n**3) + ...)` |


#### P03.C04 Catalan-Type, Lattice-Path and Tree Numbers  (leaves 150..162, 13 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Catalan Family** | |
| 150 | `f7088797` | `Row` | `Catalan number C_n = binom(2n, n)/(n+1)` | `~ 4**n/(sqrt(pi)*n**(3/2)); ratio C_n/C_(n-1) = 4*(1 - 3/(2n) + O(1/n**2)) (Domb-Sykes slope -3/2)` |
| 151 | `fa921f13` | `Row` | `Fuss-Catalan A_n(m) = binom(m*n, n)/((m-1)*n + 1)` | `~ sqrt(m/(2*pi*(m-1)**3))*(m**m/(m-1)**(m-1))**n*n**(-3/2) for integer m >= 2 (m = 2 gives Catalan; machine-checked for m = 3, 4)` |
| 152 | `3957cf24` | `Row` | `Motzkin number M_n` | `~ 3**(n + 3/2)/(2*sqrt(pi)*n**(3/2)) (constant 3*sqrt(3)/(2*sqrt(pi)) = 1.4658; relative error O(1/n))` |
| 153 | `155c98d1` | `Row` | `Large Schroeder number S_n (1, 2, 6, 22, 90, ...)` | `~ (1/2)*sqrt((3*sqrt(2) + 4)/pi)*(3 + 2*sqrt(2))**n*n**(-3/2), constant 0.80989 (numerically confirmed by Richardson extrapolation to 1e-5)` |
| 154 | `5a6a61be` | `Row` | `Central Delannoy number D_n = sum_k binom(n, k)*binom(n+k, k)` | `~ (1 + sqrt(2))/(2**(5/4)*sqrt(pi))*(3 + 2*sqrt(2))**n/sqrt(n), constant 0.57268 (numerically confirmed to 1e-6)` |
| 155 | `0dfd4b38` | `Row` | `Narayana numbers N(n, k) = (1/n)*binom(n, k)*binom(n, k-1)` | `row sums are the Catalan numbers C_n; as a distribution in k they are asymptotically normal with mean (n+1)/2 and variance (n-1)*(n+1)/(4*(2n-1)) ~ n/8, so the peak is about 2*C_n/sqrt(pi*n) (relative error 0.4 percent at n = 400)` |
| | | | **Trees and Forests** | |
| 156 | `ea153d7e` | `Row` | `Cayley count of labelled trees n**(n-2)` | `exact; rooted labelled trees n**(n-1); the tree function T(z) = z*e**T(z) has [z**n] T = n**(n-1)/n! ~ e**n/(sqrt(2*pi)*n**(3/2))` |
| 157 | `49c63910` | `Row` | `Rooted unlabelled trees T(n) (1, 1, 2, 4, 9, 20, 48, ...)` | `~ c*rho**(-n)*n**(-3/2) with 1/rho = 2.9557652857 and c = 0.4399240126 (Otter; machine-checked to 1e-3 at n = 200, 400)` |
| 158 | `1bf291b3` | `Row` | `Unrooted unlabelled trees t(n) (1, 1, 1, 2, 3, 6, 11, 23, ...)` | `~ 0.5349496061*(2.9557652857)**n*n**(-5/2) (Otter; the exponent changes from -3/2 to -5/2 under unrooting)` |
| 159 | `06ea052f` | `Row` | `Labelled rooted forests on n vertices` | `(n+1)**(n-1)` |
| 160 | `e6daddb1` | `Row` | `Internal path length of a random binary search tree (equal to the mean number of comparisons of quicksort)` | `exactly 2*(n+1)*H_n - 4n ~ 2n*ln(n) + (2*gamma - 4)*n + 2*ln(n) + ... (the recurrence C_n = n - 1 + (2/n)*sum_(k<n) C_k verified in exact rationals for n < 60)` |
| | | | **Lattice-Path Counts** | |
| 161 | `7da52837` | `Row` | `Central binomial path count` | `binom(2n, n) ~ 4**n/sqrt(pi*n); probability of a return to zero at step 2n for the simple random walk is binom(2n, n)/4**n ~ 1/sqrt(pi*n)` |
| 162 | `3ac952b9` | `Row` | `Nonnegative walk probability` | `the number of +-1 walks of length 2n that never go below 0 equals binom(2n, n), so the probability is binom(2n, n)/4**n ~ 1/sqrt(pi*n) (reflection principle)` |


#### P03.C05 Set Partitions, Stirling, Eulerian, Bell and Number-Type Sequences  (leaves 163..178, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 163 | `2fb47694` | `Rule` | `Bell Number Saddle Point` | `with r the solution of r*e**r = n, B_n ~ n!*exp(n/r - 1)/(r**n*sqrt(2*pi*n*(r + 1))) (Moser-Wyman; relative error O(1/n), machine-checked for n = 50, 100, 200)` |
| 164 | `0058d611` | `Rule` | `Bell Number de Bruijn Expansion` | `ln(B_n)/n = ln n - ln ln n - 1 + (ln ln n)/ln n + 1/ln n + (ln ln n)**2/(2*(ln n)**2) + ... (series in 1/ln n, converging only logarithmically: at n = 399 the five listed terms give 3.665 against 3.706 exactly)` |
| 165 | `1737f3dc` | `Rule` | `Stirling Numbers of the Second Kind (fixed k): S(n, k) ~ k**n/k! as n` | `inf; exact S(n, 2) = 2**(n-1) - 1, S(n, n-1) = binom(n, 2), S(n, 3) = (3**n - 3*2**n + 3)/6` |
| 166 | `5570adeb` | `Rule` | `Stirling Numbers of the First Kind (fixed k)` | `c(n, k) ~ (n-1)!*(ln n)**(k-1)/(k-1)! with relative error O(1/ln n); exact c(n, 2) = (n-1)!*H_(n-1), c(n, n-1) = binom(n, 2)` |
| 167 | `70ba4344` | `Rule` | `Stirling Numbers Generating Behaviour` | `sum_k c(n, k)*x**k = x*(x+1)*...*(x+n-1) = Gamma(x+n)/Gamma(x), so c(n, k) is asymptotically Gaussian in k with mean H_n and variance H_n - H_n**(2) (Goncharov central limit theorem)` |
| 168 | `c07996ac` | `Rule` | `Eulerian Numbers` | `A(n, k) (permutations with k descents) sums to n!, is symmetric A(n, k) = A(n, n-1-k), is asymptotically normal with mean (n-1)/2 and variance (n+1)/12, and has peak value ~ n!*sqrt(6/(pi*(n+1))) (relative error 1.0 percent at n = 160)` |
| 169 | `9e4ccdd3` | `Rule` | `Ordered Bell (Fubini) Numbers` | `a(n) = sum_(k>=0) k!*S(n, k) ~ n!/(2*(ln 2)**(n+1)) (dominant singularity at z = ln 2 of 1/(2 - e**z); relative error exponentially small, below 1e-9 at n = 100)` |
| 170 | `b415f65c` | `Rule` | `Euler Zigzag Numbers` | `the number A_n of alternating permutations (1, 1, 1, 2, 5, 16, 61, 272, ...) satisfies A_n = 2*n!*(2/pi)**(n+1)*(1 + O(3**(-n))) from the pole of sec(x) + tan(x) at x = pi/2 (checked: relative deviation about 1e-10 at n = 20 and 1e-15 at n = 60)` |
| 171 | `0cc80779` | `Rule` | `Bernoulli Number Growth` | `abs(B_(2n)) ~ 4*sqrt(pi*n)*(n/(pi*e))**(2n) and abs(B_(2n)) = 2*(2n)!*zeta(2n)/(2*pi)**(2n); B_(2n) alternates in sign as (-1)**(n+1)` |
| 172 | `99dc6e20` | `Rule` | `Euler Number Growth` | `abs(E_(2n)) ~ 8*sqrt(n/pi)*(4n/(pi*e))**(2n) and E_(2n) alternates in sign as (-1)**n (E_0 = 1, E_2 = -1, E_4 = 5, E_6 = -61, E_8 = 1385)` |
| 173 | `202e8963` | `Rule` | `Derangements: D_n = round(n!/e) for n >= 1 (machine-checked for n <= 16), D_n/n!` | `1/e with error abs(D_n - n!/e) < 1/(n+1); the probability that a random permutation has no fixed point tends to 1/e` |
| 174 | `ed4a4485` | `Rule` | `Involutions` | `I_n (1, 1, 2, 4, 10, 26, 76, ...) ~ (1/sqrt(2))*(n/e)**(n/2)*e**(sqrt(n) - 1/4) with relative error O(n**(-1/2)) (measured 0.29/sqrt(n)); equal to the number of standard Young tableaux with n cells` |
| 175 | `ba1f07ba` | `Rule` | `Necklace and Lyndon Counts` | `the number of k-ary necklaces of length n is (1/n)*sum_(d divides n) phi(d)*k**(n/d) ~ k**n/n, and the number of Lyndon words is (1/n)*sum_(d divides n) mu(d)*k**(n/d) ~ k**n/n` |
| 176 | `00be8365` | `Rule` | `Fibonacci and Lucas Growth: F_n = round(phi**n/sqrt(5)), L_n = round(phi**n) for n >= 2 with phi = (1 + sqrt(5))/2, and F_(n+1)/F_n` | `phi with error alternating in sign and of size 1/(sqrt(5)*F_n**2)` |
| 177 | `5d685529` | `Rule` | `Longest Increasing Subsequence` | `for a uniform random permutation of n, E(L_n) = 2*sqrt(n) + c*n**(1/6) + o(n**(1/6)) with c = -1.7711 (Logan-Shepp, Vershik-Kerov, Baik-Deift-Johansson, Tracy-Widom GUE fluctuations of order n**(1/6)); standard result, not machine-checked here` |
| 178 | `f63335ea` | `Rule` | `Landau Function` | `the maximal order g(n) of an element of the symmetric group S_n satisfies ln g(n) ~ sqrt(n*ln n) (Landau); standard result, not machine-checked here` |


#### P03.C06 Harmonic Numbers, Euler Constant and Reciprocal Sums  (leaves 179..190, 12 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Harmonic Numbers** | |
| 179 | `374b3154` | `Row` | `H_n = sum_(k=1..n) 1/k` | `ln n + gamma + 1/(2n) - 1/(12*n**2) + 1/(120*n**4) - 1/(252*n**6) + 1/(240*n**8) - ... (coefficients -B_(2k)/(2k)); gamma = 0.5772156649015329` |
| 180 | `9021f757` | `Row` | `H_n - ln(n + 1/2)` | `gamma + 1/(24*n**2) + O(n**(-3)) (shifted argument removes the 1/(2n) term)` |
| 181 | `2c476ad7` | `Row` | `H_n^(2) = sum_(k=1..n) 1/k**2` | `pi**2/6 - 1/n + 1/(2*n**2) - 1/(6*n**3) + 1/(30*n**5) - ...` |
| 182 | `9ef44db9` | `Row` | `H_n^(s) for s > 1` | `zeta(s) - n**(1-s)/(s-1) + n**(-s)/2 - s*n**(-s-1)/12 + ...` |
| 183 | `b84e9cf3` | `Row` | `H_n^(s) for 0 < s < 1` | `n**(1-s)/(1-s) + zeta(s) + n**(-s)/2 - s*n**(-s-1)/12 + ...; for s = 1/2: 2*sqrt(n) + zeta(1/2) + 1/(2*sqrt(n)) - ... with zeta(1/2) = -1.4603545088` |
| 184 | `ad3c7deb` | `Row` | `sum_(k=1..n) H_k = (n+1)*H_n - n` | `n*ln n + (gamma - 1)*n + ln n + gamma + 1/2 + O(1/n)` |
| 185 | `5005e19d` | `Row` | `sum_(k=1..n) 1/(2k-1) = H_(2n) - H_n/2` | `(1/2)*ln n + ln 2 + gamma/2 + O(1/n)` |
| 186 | `55f8da82` | `Row` | `digamma psi(n + 1) = H_n - gamma` | `ln n + 1/(2n) - 1/(12*n**2) + 1/(120*n**4) - ...` |
| 187 | `93a3fb16` | `Row` | `sum_(k=1..n) (-1)**(k-1)/k` | `ln 2 + (-1)**(n-1)*(1/(2n) - 1/(4*n**2) + 1/(8*n**4) - 1/(4*n**6) + ...) (Watson lemma with 1/(e**t + 1))` |
| 188 | `0424c458` | `Row` | `sum_(k<=n) 1/(k*ln k), n >= 2` | `ln ln n + C + O(1/(n ln n)) (diverges slowly)` |
| 189 | `2d2f1f7c` | `Row` | `sum_(k<=n) 1/sqrt(k)` | `2*sqrt(n) + zeta(1/2) + 1/(2*sqrt(n)) - 1/(24*n**(3/2)) + ...` |
| 190 | `6874d044` | `Row` | `sum_(k<=n) sqrt(k)` | `(2/3)*n**(3/2) + sqrt(n)/2 + zeta(-1/2) + 1/(24*sqrt(n)) + ... with zeta(-1/2) = -0.2078862250` |


### Part P04 — INTEGER PARTITIONS: HARDY-RAMANUJAN-RADEMACHER, MEINARDUS AND RELATED COUNTS  (leaves 191..213)


#### P04.C01 Partition Function Asymptotics and Exact Formulas  (leaves 191..205, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 191 | `a74630ff` | `Rule` | `Hardy-Ramanujan Asymptotic Formula: p(n) ~ exp(pi*sqrt(2n/3))/(4*n*sqrt(3)) as n` | `inf (Hardy-Ramanujan 1918, Uspensky 1920); for n = 1000 the formula is 1.415 percent above p(1000) = 24061467864032622473692149727991` |
| 192 | `a174ce38` | `Rule` | `Hardy-Ramanujan Series` | `p(n) ~ (1/(2*pi*sqrt(2)))*sum_(k=1..v) A_k(n)*sqrt(k)*d/dn[exp((pi/k)*sqrt(2*(n - 1/24)/3))/sqrt(n - 1/24)] with v of order sqrt(n); the error after v terms is of the order of the next term (p(200) is the nearest integer to the sum of five terms)` |
| 193 | `94d766ec` | `Rule` | `Kloosterman-Type Sum A_k(n)` | `A_k(n) = sum over h mod k with gcd(h, k) = 1 of exp(pi*i*s(h, k) - 2*pi*i*n*h/k), where s(h, k) = sum_(r=1..k-1) (r/k - 1/2)*((h*r/k)) is the Dedekind sum and ((x)) = x - floor(x) - 1/2 for non-integer x, 0 otherwise; A_k(n) is real, abs(A_k(n)) <= k, A_1 = 1, A_2(n) = (-1)**n` |
| 194 | `e20fbd62` | `Rule` | `Rademacher Exact Formula` | `p(n) = (1/(pi*sqrt(2)))*sum_(k>=1) sqrt(k)*A_k(n)*d/dn[sinh((pi/k)*sqrt(2*(n - 1/24)/3))/sqrt(n - 1/24)] (convergent; the k-th term is of order exp((pi/k)*sqrt(2n/3)), checked for n = 50, 100, 200 with eight terms to error below 0.5)` |
| 195 | `783f37ba` | `Rule` | `Rademacher Truncation Bound` | `with R(n, N) the error after N terms, abs(R(n, N)) < 44*pi**2/(225*sqrt(3))*N**(-1/2) + (pi*sqrt(2)/75)*sqrt(N/(n-1))*sinh((pi/N)*sqrt(2n/3)) for n >= 2, N >= 1 (Rademacher; checked for n in {20, 50, 100} and N in {1, 2, 3, 4, 6, 8}, the actual error being at most 11 percent of the bound)` |
| 196 | `710ae81e` | `Rule` | `Partition Cost Statements` | `the pentagonal recurrence p(n) = sum_(k>=1) (-1)**(k+1)*(p(n - k*(3k-1)/2) + p(n - k*(3k+1)/2)) costs O(n**(3/2)) big-integer additions for all p(0..n); the Rademacher formula evaluates a single p(n) in time n**(1/2 + eps) for every eps > 0 (Johansson), matching the O(sqrt(n)) digits of the answer` |
| 197 | `cd9f28e1` | `Rule` | `Partition Generating Function Modular Form: ln prod_(k>=1) (1 - e**(-k*t))**(-1) = pi**2/(6t) + (1/2)*ln(t/(2*pi)) - t/24 + O(exp(-4*pi**2/t)) as t` | `0+ (Dedekind eta transformation; checked to 1e-6 at t = 0.5, 0.2)` |
| 198 | `9aa01e1a` | `Rule` | `Hardy-Ramanujan Inequality` | `p(n) < exp(pi*sqrt(2n/3)) for every n >= 1 (checked for n <= 1200), and p(n) = exp(pi*sqrt(2n/3) - ln(4*sqrt(3)*n) + o(1))` |
| 199 | `be6e5111` | `Rule` | `Ingham Tauberian Theorem for Partitions: if f(e**(-t)) = sum_n a_n*e**(-n*t) with a_n >= 0 nondecreasing and ln f(e**(-t)) ~ c/t as t` | `0+ then ln a_n ~ 2*sqrt(c*n); with c = pi**2/6 this gives ln p(n) ~ pi*sqrt(2n/3) (logarithmic asymptotics only)` |
| 200 | `f44aa2ef` | `Rule` | `Partitions with Parts Bounded in Number` | `for fixed k, the number of partitions of n into at most k parts (equivalently with parts at most k) is ~ n**(k-1)/(k!*(k-1)!), the same for exactly k parts; for k = 2 the exact value is floor(n/2) + 1 (machine-checked for k = 2, 3, 4 at n = 3000)` |
| 201 | `9342a252` | `Rule` | `Partitions into Distinct Parts` | `q(n) ~ exp(pi*sqrt(n/3))/(4*3**(1/4)*n**(3/4)); q(n) equals the number of partitions of n into odd parts (Euler, machine-checked to 2 percent at n = 1000, 3000)` |
| 202 | `bd72ed36` | `Rule` | `Plane Partitions (Wright)` | `pp(n) ~ zeta(3)**(7/36)/(2**(11/36)*sqrt(3*pi)*n**(25/36))*exp(3*zeta(3)**(1/3)*(n/2)**(2/3) + zeta'(-1)) with zeta'(-1) = -0.1654211437; generating function prod_(k>=1) (1 - x**k)**(-k) (MacMahon); machine-checked to 1 percent at n = 500, 1500` |
| 203 | `107ac75e` | `Rule` | `Compositions` | `the number of compositions of n is 2**(n-1) and with k parts binom(n-1, k-1); the number of compositions into parts at least 2 is the Fibonacci number F_(n-1); the number of compositions into odd parts is F_n` |
| 204 | `3a3d95a2` | `Rule` | `Erdos-Lehner Largest Part` | `the largest part of a uniformly random partition of n is (sqrt(6n)/(2*pi))*ln(n)*(1 + o(1)) (standard Erdos-Lehner result; not machine-checked here)` |
| 205 | `fd52bcc4` | `Rule` | `Partitions into Primes` | `ln of the number of partitions of n into prime parts ~ 2*pi*sqrt(n/(3*ln n)) (Roth-Szekeres; standard result, not machine-checked here)` |


#### P04.C02 Meinardus Theorem for Partition-Type Counts  (leaves 206..213, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 206 | `12d57773` | `Rule` | `Meinardus Setting` | `for a sequence a_n >= 0 let f(z) = prod_(n>=1) (1 - z**n)**(-a_n) = sum r(n)*z**n and D(s) = sum a_n*n**(-s); assume D has an abscissa of convergence alpha > 0, a meromorphic continuation to Re(s) >= -C0 with a single simple pole at s = alpha with residue A, and growth conditions of Meinardus on f(e**(-t - i*y)) away from the real axis` |
| 207 | `f73b93fe` | `Rule` | `Meinardus Asymptotic Formula` | `r(n) ~ C*n**kappa*exp(n**(alpha/(alpha+1))*(1 + 1/alpha)*(A*Gamma(alpha+1)*zeta(alpha+1))**(1/(alpha+1))) with kappa = (D(0) - 1 - alpha/2)/(1 + alpha) and C = e**(D'(0))*(2*pi*(1 + alpha))**(-1/2)*(A*Gamma(alpha+1)*zeta(alpha+1))**((1 - 2*D(0))/(2 + 2*alpha))` |
| 208 | `e6fe62de` | `Rule` | `Meinardus Check Ordinary Partitions` | `a_n = 1, D = zeta(s), alpha = 1, A = 1, D(0) = -1/2, D'(0) = -ln(2*pi)/2 give kappa = -1, exponent pi*sqrt(2n/3) and C = 1/(4*sqrt(3)), reproducing the Hardy-Ramanujan formula` |
| 209 | `c73ecd40` | `Rule` | `Meinardus Check Plane Partitions` | `a_n = n, D(s) = zeta(s-1), alpha = 2, A = 1, D(0) = zeta(-1) = -1/12, D'(0) = zeta'(-1) give kappa = -25/36, exponent 3*zeta(3)**(1/3)*(n/2)**(2/3) and the Wright constant` |
| 210 | `643939f8` | `Rule` | `Meinardus Example Partitions into Squares` | `a_n = 1 if n is a perfect square else 0, D(s) = zeta(2s), alpha = 1/2, A = 1/2, D(0) = -1/2, D'(0) = -ln(2*pi) give r(n) ~ 0.05715*n**(-7/6)*exp(3.3074*n**(1/3)) (machine-checked: ratio 0.966 at n = 2000, 0.976 at n = 6000, error about 0.43*n**(-1/3))` |
| 211 | `7d68158c` | `Rule` | `Meinardus Example Partitions into Parts From an Arithmetic Progression` | `a_n = 1 for n congruent to r mod m (gcd(r, m) = 1), D(s) = m**(-s)*zeta(s, r/m) (Hurwitz zeta), alpha = 1, A = 1/m, leading exponent pi*sqrt(2n/(3m)); the exponent kappa involves D(0) = 1/2 - r/m` |
| 212 | `e35e59a7` | `Rule` | `Meinardus Check Distinct Parts` | `prod (1 + z**n) = prod (1 - z**n)**(-a_n) with a_n = 1 for odd n, 0 for even n, D(s) = (1 - 2**(-s))*zeta(s), alpha = 1, A = 1/2, D(0) = 0, D'(0) = -ln(2)/2 give kappa = -3/4, exponent pi*sqrt(n/3) and C = 1/(4*3**(1/4)), reproducing q(n)` |
| 213 | `de9f9a8a` | `Rule` | `Meinardus Exclusion Partitions into Primes` | `a_p = 1 for primes has D(s) = P(s) (prime zeta function) with a logarithmic singularity at s = 1 and no simple pole, so Meinardus theorem does not apply directly (the Roth-Szekeres analysis gives the logarithmic asymptotics)` |


### Part P05 — ARITHMETIC FUNCTIONS, PRIMES AND LATTICE POINTS: ASYMPTOTIC SUMMATORY FORMULAS  (leaves 214..255)


#### P05.C01 Summatory Functions of Divisor-Type Functions  (leaves 214..229, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 214 | `bc307c78` | `Rule` | `Dirichlet Divisor Problem` | `D(x) = sum_(n<=x) d(n) = x*ln(x) + (2*gamma - 1)*x + Delta(x) with Delta(x) = O(x**theta); the hyperbola method gives theta = 1/2, Voronoi gives 1/3 (with a logarithm), Huxley (2003) gives theta <= 131/416, and Hardy-Landau show Delta(x) = Omega(x**(1/4)); the conjecture is theta = 1/4 (unsolved)` |
| 215 | `6c10d836` | `Rule` | `Hyperbola Method Identity` | `D(x) = 2*sum_(k<=sqrt(x)) floor(x/k) - floor(sqrt(x))**2 (exact, machine-checked for x up to 5000), evaluating D(x) in O(sqrt(x)) operations; D(10**6) = 13970034 with Delta(10**6) = 92.1 and Delta(10**8) = 360.6` |
| 216 | `8281391e` | `Rule` | `Dirichlet Series Behind Divisor Sums` | `sum d(n)*n**(-s) = zeta(s)**2 with a double pole at s = 1, which produces the term x*ln(x) + (2*gamma - 1)*x via Perron's formula` |
| 217 | `d648f495` | `Rule` | `Divisor Function Average Orders` | `average of d(n) is ln n + 2*gamma - 1; sum_(n<=x) d(n)/n = (1/2)*ln(x)**2 + 2*gamma*ln(x) + O(1); sum_(n<=x) d(n)**2 ~ x*ln(x)**3/pi**2 (Ramanujan, standard)` |
| 218 | `63dde014` | `Rule` | `Sigma Function Sums` | `sum_(n<=x) sigma(n) = (pi**2/12)*x**2 + O(x*ln x); sum_(n<=x) sigma(n)/n = (pi**2/6)*x + O(ln x); for alpha > 0, alpha != 1, sum_(n<=x) sigma_alpha(n) = zeta(alpha+1)*x**(alpha+1)/(alpha+1) + O(x**max(1, alpha))` |
| 219 | `3d023651` | `Rule` | `Euler Totient Sums` | `sum_(n<=x) phi(n) = (3/pi**2)*x**2 + O(x*ln x); sum_(n<=x) phi(n)/n = (6/pi**2)*x + O(ln x); the probability that two random integers are coprime is 6/pi**2` |
| 220 | `5efd0e03` | `Rule` | `Reciprocal Totient Sum` | `sum_(n<=x) 1/phi(n) = (zeta(2)*zeta(3)/zeta(6))*(ln x + gamma - sum_p ln(p)/(p**2 - p + 1)) + o(1) with zeta(2)*zeta(3)/zeta(6) = 1.9435964368 and sum_p ln(p)/(p**2 - p + 1) = 0.6083812180 (machine-checked: the constant -0.060573 is reproduced at x = 2*10**6)` |
| 221 | `209ee15b` | `Rule` | `Squarefree Count` | `Q(x) = #{n <= x: n squarefree} = (6/pi**2)*x + O(sqrt(x)) (checked to 0.1 percent at x = 2*10**6)` |
| 222 | `a31c933d` | `Rule` | `Moebius Sums` | `sum_(n<=x) mu(n) = o(x) (equivalent to the prime number theorem), sum_(n>=1) mu(n)/n = 0 (conditionally convergent, equivalent to the prime number theorem), and M(x) = sum_(n<=x) mu(n) = O(x**(1/2 + eps)) for every eps > 0 iff the Riemann hypothesis` |
| 223 | `e3ff3d93` | `Rule` | `Mertens Conjecture Disproved` | `abs(M(n)) < sqrt(n) holds for 1 < n <= 2*10**6 (maximum ratio 0.894, machine-checked) but the conjecture is false (Odlyzko-te Riele 1985: limsup M(n)/sqrt(n) > 1.06 and liminf < -1.009); no explicit counterexample is known` |
| 224 | `591c1e74` | `Rule` | `Number of Prime Factors` | `sum_(n<=x) omega(n) = x*ln ln x + B_1*x + O(x/ln x) with B_1 = M = 0.2614972128 (the Meissel-Mertens constant); omega, Omega have normal order ln ln n (Hardy-Ramanujan) and variance ~ ln ln x (Turan, error term of constant size)` |
| 225 | `10bf1279` | `Rule` | `Erdos-Kac Theorem: (omega(n) - ln ln n)/sqrt(ln ln n) tends in distribution to the standard normal law for n chosen uniformly in [1, x] as x` | `inf, with convergence rate O(1/sqrt(ln ln x))` |
| 226 | `2658802c` | `Rule` | `Landau Counts of Integers with k Prime Factors` | `for fixed k, #{n <= x: omega(n) = k} ~ #{n <= x: Omega(n) = k} ~ x*(ln ln x)**(k-1)/((k-1)!*ln x) (standard, convergence is very slow)` |
| 227 | `514b7260` | `Rule` | `Maximal Order of the Divisor Function` | `ln d(n) <= (ln 2 + o(1))*ln(n)/ln ln n with equality attained along highly composite numbers; d(n) = O(n**eps) for every eps > 0` |
| 228 | `47e1ec3c` | `Rule` | `Robin Inequality` | `sigma(n) < e**gamma*n*ln ln n for every n > 5040 iff the Riemann hypothesis (Robin 1984); machine-checked for 5040 < n <= 2*10**6, and the inequality fails at n = 5040 itself` |
| 229 | `470d4df2` | `Rule` | `Rosser-Schoenfeld Totient Bound` | `n/phi(n) < e**gamma*ln ln n + 2.50637/ln ln n for n >= 3 (sharp at n = 223092870, the primorial of 23); machine-checked for 3 <= n <= 2*10**6 (sampled)` |


#### P05.C02 Prime Counting and the Prime Number Theorem  (leaves 230..248, 19 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Prime Number Theorem and Equivalent Forms** | |
| 230 | `b938a311` | `Row` | `pi(x)` | `~ x/ln x ~ li(x) = integral(0..x) dt/ln t (principal value) as x -> inf (Hadamard, de la Vallee Poussin 1896); pi(10**6) = 78498, li(10**6) = 78627.549` |
| 231 | `3a9c0986` | `Row` | `theta(x) = sum_(p<=x) ln p, psi(x) = sum_(p**k<=x) ln p` | `theta(x) ~ psi(x) ~ x; psi(x) - theta(x) = O(sqrt(x))` |
| 232 | `b4e2697d` | `Row` | `p_n (n-th prime)` | `~ n ln n; p_n = n*(ln n + ln ln n - 1 + (ln ln n - 2)/ln n - ((ln ln n)**2 - 6*ln ln n + 11)/(2*(ln n)**2) + ...) (machine-checked to 0.1 percent at n = 100000, p_100000 = 1299709)` |
| 233 | `57b881b5` | `Row` | `pi(x) asymptotic series` | `x/ln x*(1 + 1/ln x + 2/(ln x)**2 + 6/(ln x)**3 + ... + k!/(ln x)**k) (divergent; coefficients k!)` |
| | | | **Explicit Inequalities (all machine-checked in the stated ranges)** | |
| 234 | `acbe4e7e` | `Row` | `Rosser-Schoenfeld pi(x) bounds` | `x/ln x*(1 + 1/(2 ln x)) < pi(x) for x >= 59 and pi(x) < x/ln x*(1 + 3/(2 ln x)) for x > 1 (checked for x <= 2*10**6)` |
| 235 | `cbb80b17` | `Row` | `Dusart pi(x) bounds` | `x/ln x*(1 + 1/ln x) <= pi(x) for x >= 599 and pi(x) <= x/ln x*(1 + 1.2762/ln x) for x > 1 (checked for x <= 2*10**6)` |
| 236 | `cbe0f6a7` | `Row` | `Rosser nth prime bounds` | `n*(ln n + ln ln n - 1) < p_n < n*(ln n + ln ln n) for n >= 6 (checked for 6 <= n <= pi(2*10**6))` |
| 237 | `d2cfc4d2` | `Row` | `Bertrand postulate` | `for every n >= 1 there is a prime p with n < p <= 2n (Chebyshev); Nagura: a prime in [n, 6n/5] for n >= 25` |
| | | | **Error Terms (standard statements)** | |
| 238 | `db53c277` | `Row` | `de la Vallee Poussin` | `pi(x) = li(x) + O(x*exp(-c*sqrt(ln x))) for some c > 0` |
| 239 | `552ee7fb` | `Row` | `Vinogradov-Korobov` | `pi(x) = li(x) + O(x*exp(-c*(ln x)**(3/5)*(ln ln x)**(-1/5))) for some c > 0` |
| 240 | `e2036fd0` | `Row` | `Riemann hypothesis consequence` | `pi(x) = li(x) + O(sqrt(x)*ln x); Schoenfeld: abs(pi(x) - li(x)) < sqrt(x)*ln(x)/(8*pi) for x >= 2657 under RH; psi(x) - x = O(sqrt(x)*(ln x)**2)` |
| 241 | `af8bf961` | `Row` | `Chebyshev bias` | `for x = 10**6 the primes of the form 4k+3 exceed those of the form 4k+1: 39322 versus 39175 (Dirichlet density 1/2 each: pi(x; 4, a) ~ li(x)/2)` |
| | | | **Mertens Theorems and Products** | |
| 242 | `99572945` | `Row` | `sum_(p<=x) ln(p)/p` | `ln x + E + o(1), E = -1.33258 (machine-checked at x = 2*10**6)` |
| 243 | `b449c9db` | `Row` | `sum_(p<=x) 1/p` | `ln ln x + M + O(1/ln x) with M = 0.2614972128476428 (Meissel-Mertens; machine-checked to 2e-4 at x = 2*10**6)` |
| 244 | `e6327742` | `Row` | `prod_(p<=x) (1 - 1/p)` | `~ e**(-gamma)/ln x (machine-checked to 0.1 percent at x = 2*10**6)` |
| 245 | `44fc6a16` | `Row` | `Brun theorem` | `sum over twin primes of 1/p + 1/(p+2) converges, B_2 = 1.9021605831 (standard); the number of twin prime pairs below x is O(x/(ln x)**2)` |
| | | | **Prime Patterns (Conjectural Density Forms)** | |
| 246 | `e8dd3913` | `Row` | `Hardy-Littlewood twin prime count` | `pi_2(x) ~ 2*C_2*integral(2..x) dt/(ln t)**2 with C_2 = 0.6601618158; for x = 2*10**6 the count 14871 matches the integral 14880.6 (0.07 percent)` |
| 247 | `0353d0e2` | `Row` | `Cramer conjecture on prime gaps` | `limsup (p_(n+1) - p_n)/(ln p_n)**2 = 1 (conjecture, probabilistic model); proven: p_(n+1) - p_n = O(p_n**0.525) (Baker-Harman-Pintz)` |
| 248 | `c91ba3ef` | `Row` | `Dirichlet theorem` | `every arithmetic progression a mod q with gcd(a, q) = 1 contains infinitely many primes, with pi(x; q, a) ~ li(x)/phi(q)` |


#### P05.C03 Smooth Numbers, Squares Sums and Lattice Point Counts  (leaves 249..255, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 249 | `e1e31478` | `Rule` | `Dickman Function: rho(u) = 1 for 0 <= u <= 1 and u*rho'(u) = -rho(u - 1) for u > 1 (delay differential equation); rho(u) = 1 - ln(u) on [1, 2] so rho(2) = 1 - ln 2 = 0.30685; rho(u) = u**(-u*(1 + o(1))) as u` | `inf` |
| 250 | `b15a70bb` | `Rule` | `Smooth Number Count: Psi(x, y) = #{n <= x: all prime factors <= y} ~ x*rho(u) with u = ln x/ln y as x` | `inf with fixed u (and uniformly for y >= (ln x)**(1 + eps)); at x = 10**6, y = 10**3 the ratio Psi/x is 0.344 against rho(2) = 0.307 (correction of relative size O(1/ln y), machine-checked)` |
| 251 | `8691d4dc` | `Rule` | `Landau-Ramanujan Constant` | `the number of n <= x that are sums of two squares ~ K*x/sqrt(ln x) with K = 0.7642236536; the error is O(1/ln x) relative, so at x = 10**6 the observed constant is still about 5 percent from K` |
| 252 | `430ea7ad` | `Rule` | `Gauss Circle Problem` | `N(r) = #{(a, b) in Z**2: a**2 + b**2 <= r**2} = pi*r**2 + E(r) with E(r) = O(r**(2/3)) (Sierpinski), conjecturally O(r**(1/2 + eps)), and E(r) = Omega(r**(1/2)*(ln r)**(1/4)) (Hardy); machine-checked E(100) = 1.07, E(1000) = -43.65` |
| 253 | `b82cc8d7` | `Rule` | `Lattice Points Under a Hyperbola` | `#{(a, b): a, b >= 1, a*b <= x} = D(x), so Dirichlet divisor problem is the lattice point problem of the hyperbola with the same method (Voronoi, van der Corput) improving the error exponent` |
| 254 | `573c0a57` | `Rule` | `Sums of Squares Average` | `sum_(n<=x) r_2(n) = pi*x + O(x**(1/3)) where r_2(n) counts representations as a sum of two squares (equivalent to the circle problem with r**2 = x)` |
| 255 | `8892c038` | `Rule` | `Geometric Exponential Sum Bound` | `for real theta and integer h, abs(sum_(n=1..N) e**(2*pi*i*h*n*theta)) <= 1/(2*dist(h*theta, Z)) with dist the distance to the nearest integer, a bound independent of N; this is the engine of the Weyl criterion for n*theta` |


### Part P06 — ASYMPTOTICS OF SUMS: EULER-MACLAURIN, BOOLE, ABEL-PLANA, LAPLACE, MELLIN AND POISSON METHODS  (leaves 256..281)


#### P06.C01 Euler-Maclaurin and Related Summation Formulas (asymptotic use; exact finite-sum identities are in the discrete-summation catalog)  (leaves 256..268, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 256 | `a110d2be` | `Rule` | `Euler-Maclaurin Formula With Remainder` | `for integers a < n and f in C**(2m)[a, n], sum_(j=a..n) f(j) = integral(a..n) f(x) dx + (f(a) + f(n))/2 + sum_(s=1..m-1) (B_(2s)/(2s)!)*(f**(2s-1)(n) - f**(2s-1)(a)) + integral(a..n) ((B_(2m) - B~_(2m)(x))/(2m)!)*f**(2m)(x) dx, with B~_k the periodic Bernoulli function (DLMF 2.10.1)` |
| 257 | `7731896e` | `Rule` | `Euler-Maclaurin Remainder Bound` | `abs(R_m) <= (2*zeta(2m)/(2*pi)**(2m))*integral(a..n) abs(f**(2m)(x)) dx; if f**(2m) and f**(2m+2) do not change sign on [a, inf) and tend to 0 then the remainder has the sign of, and is smaller in modulus than, the first omitted term (machine-checked for sum 1/k**2 with n = 10 and m = 1..4)` |
| 258 | `4d1e5985` | `Rule` | `Euler-Maclaurin Constant Form` | `for f with decaying derivatives, sum_(k=1..n) f(k) = C_f + integral(1..n) f(x) dx + f(n)/2 + sum_(s>=1) (B_(2s)/(2s)!)*f**(2s-1)(n) + (asymptotic series in the derivatives at n only), and the constant C_f (a regularised value of the sum) is not determined by the local expansion at n` |
| 259 | `4a5e34c4` | `Rule` | `Power Sums With Zeta Constant` | `for a != -1, sum_(k=1..n) k**a ~ zeta(-a) + n**(a+1)/(a+1) + n**a/2 + sum_(j>=1) (B_(2j)/(2j)!)*a*(a-1)*...*(a-2j+2)*n**(a-2j+1); the constant term is the zeta value zeta(-a) (a = 1/2: -0.2078862250, a = -1/2: -1.4603545088)` |
| 260 | `f99fe407` | `Rule` | `Logarithmic Sums and zeta Derivatives` | `sum_(k=1..n) (ln k)**m = (-1)**m*zeta**(m)(0) + (polynomial in n and ln n of degree m+1) + (decaying terms); for m = 1 the constant is ln sqrt(2*pi) = -zeta'(0), for m = 2 it is zeta''(0) = -2.0063564559 (machine-checked: sum (ln k)**2 = n*L**2 - 2*n*L + 2*n + L**2/2 + L/(6n) + zeta''(0) + O(1/n**2) with L = ln n)` |
| 261 | `79a76e65` | `Rule` | `Euler-Maclaurin for Alternating Sums (Boole Operator Form)` | `sum_(k>=0) (-1)**k*f(n + k) ~ f(n)/2 - f'(n)/4 + f'''(n)/48 - f**(5)(n)/480 + 17*f**(7)(n)/80640 - ... (the series of 1/(1 + e**D) in the derivative operator D; the coefficients are Euler-type: 1/(1 + e**x) = 1/2 - x/4 + x**3/48 - x**5/480 + 17*x**7/80640 - ...; machine-checked for f = 1/x at n = 40)` |
| 262 | `c577f226` | `Rule` | `Alternating Euler-Maclaurin Tail Example` | `sum_(k>n) (-1)**(k-1)/k = (-1)**n*(1/(2n) - 1/(4*n**2) + 1/(8*n**4) - 1/(4*n**6) + ...), so the n-th partial sum of the alternating harmonic series differs from ln 2 by about 1/(2n), error alternating in sign` |
| 263 | `9a9eb187` | `Rule` | `Abel-Plana Formula: for f analytic on the closed strip a <= Re(z) <= n with f(z) = o(e**(2*pi*abs(Im z))) as Im z` | `+-inf uniformly in the strip, sum_(j=a..n) f(j) = integral(a..n) f(x) dx + f(a)/2 + f(n)/2 + i*integral(0..inf) (f(a + i*y) - f(a - i*y))/(e**(2*pi*y) - 1) dy - (same at n) (DLMF 2.10.2, machine-checked for f(x) = e**(-x) from a = 0 with n -> inf)` |
| 264 | `01ae7bf4` | `Rule` | `Euler-Maclaurin Versus Abel-Plana` | `Euler-Maclaurin gives an asymptotic series in derivatives at the ends, Abel-Plana gives the exact correction as an integral over the imaginary direction and is the tool when f is analytic and large derivatives make the series useless (see the fallback part)` |
| 265 | `70069d97` | `Rule` | `Poisson Summation Formula` | `sum_(n in Z) f(n) = sum_(k in Z) fhat(k) with fhat(k) = integral f(x)*e**(-2*pi*i*k*x) dx, valid for Schwartz functions and under mild decay conditions; the discrete form of the continuous Fourier transform duality` |
| 266 | `4dc099f4` | `Rule` | `Theta Function Inversion` | `sum_(n in Z) e**(-pi*n**2*t) = t**(-1/2)*sum_(k in Z) e**(-pi*k**2/t) for t > 0 (exact, checked at t = 0.3, 1, 2.5); hence sum_(n in Z) e**(-n**2/N) = sqrt(pi*N)*(1 + 2*e**(-pi**2*N) + 2*e**(-4*pi**2*N) + ...) with exponentially small corrections` |
| 267 | `c5eb8b29` | `Rule` | `Gaussian Sum Asymptotics` | `sum_(n in Z) e**(-n**2/(2N)) = sqrt(2*pi*N)*(1 + O(e**(-2*pi**2*N))) (checked at N = 100), so a Gaussian sum equals its integral to exponentially small error` |
| 268 | `5f52549d` | `Rule` | `Sum of Smooth Periodic Samples` | `for an analytic 1-periodic function g in the strip abs(Im z) < a, (1/N)*sum_(j=0..N-1) g(j/N) differs from integral(0..1) g by O(e**(-2*pi*a*N)) (the trapezoid rule on a period is spectrally accurate; see the Cauchy-trapezoid entries of the fallback part)` |


#### P06.C02 Laplace's Method for Sums  (leaves 269..275, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 269 | `936fdfa8` | `Rule` | `Laplace Method for Sums (interior maximum)` | `sum_k exp(n*phi(k/n)) over integer k in [0, n] with phi in C**2 and a unique interior maximum at x_0 with phi''(x_0) < 0 satisfies sum ~ n*sqrt(2*pi/(n*abs(phi''(x_0))))*exp(n*phi(x_0))*(1 + O(1/n)), i.e. sqrt(2*pi*n/abs(phi''(x_0)))*exp(n*phi(x_0)) (sum and integral agree up to exponentially small terms for analytic phi)` |
| 270 | `c45952a9` | `Rule` | `Laplace Method for Sums (endpoint maximum)` | `if the maximum is at the endpoint x_0 = 0 with phi'(0) < 0 then sum_(k>=0) exp(n*phi(k/n)) ~ exp(n*phi(0))/(1 - exp(phi'(0))) (geometric sum; Euler-Maclaurin gives the sum, not the integral, as leading term)` |
| 271 | `de4dd790` | `Rule` | `Laplace Method Discrete Gaussian Check` | `sum_(k in Z) e**(-k**2/(2n)) = sqrt(2*pi*n) up to exponentially small error, and binom(2n, n) = sum_k binom(n, k)**2 ~ 4**n/sqrt(pi*n) follows from the Gaussian profile binom(n, k) ~ 2**n*sqrt(2/(pi*n))*exp(-2*(k - n/2)**2/n) (sum of its squares is 4**n*(2/(pi*n))*sqrt(pi*n)/2)` |
| 272 | `ea143501` | `Rule` | `Laplace Method With Amplitude` | `sum_k g(k/n)*exp(n*phi(k/n)) ~ g(x_0)*sqrt(2*pi*n/abs(phi''(x_0)))*exp(n*phi(x_0)) when g is continuous and g(x_0) != 0; if g(x_0) = 0 the next term of the Laplace expansion is needed` |
| 273 | `d51a77f9` | `Rule` | `Sums Dominated by Terms Near the Maximum` | `sum_(k>=0) x**k/k! = e**x and the dominant k is near x with Gaussian width sqrt(x); Poisson tail sum_(k<=n) e**(-n)*n**k/k! = 1/2 + 2/(3*sqrt(2*pi*n)) + O(1/n) (machine-checked at n = 100)` |
| 274 | `0983d2fc` | `Rule` | `Ramanujan Problem on e**n/2` | `e**n/2 = sum_(k=0..n-1) n**k/k! + theta_n*n**n/n! with theta_n = 1/3 + 4/(135*n) - 8/(2835*n**2) - 16/(8505*n**3) + ... (Ramanujan, Szego, Watson; machine-checked: theta_100 = 0.33362935 against 0.33362935, error 2e-9)` |
| 275 | `65fc859f` | `Rule` | `Ramanujan Q Function` | `Q(n) = sum_(k=1..n) n!/((n-k)!*n**k) ~ sqrt(pi*n/2) - 1/3 + (1/12)*sqrt(pi/(2n)) - 4/(135*n) + ... (machine-checked at n = 100, 1000, 5000); the expected number of draws until the first repeated value when sampling uniformly from n values is 1 + Q(n) ~ sqrt(pi*n/2) + 2/3` |


#### P06.C03 Mellin Transform Method for Harmonic Sums (x -> 0+)  (leaves 276..281, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 276 | `307c6572` | `Rule` | `Mellin Method for sum f(n*x): if f*(s) = integral(0..inf) f(t)*t**(s-1) dt is the Mellin transform of f in a strip then sum_(n>=1) f(n*x) = (1/(2*pi*i))*integral f*(s)*zeta(s)*x**(-s) ds, and the asymptotic expansion as x` | `0+ is the sum of residues of f*(s)*zeta(s)*x**(-s) to the left of the strip` |
| 277 | `ec31f23e` | `Rule` | `Mellin Table sum e**(-n*x)` | `f*(s) = Gamma(s), residues at s = 1 (zeta pole, gives 1/x), s = 0 (gives zeta(0) = -1/2) and s = -k (gives (-x)**k*zeta(-k)/k!) so that sum_(n>=1) e**(-n*x) = 1/x - 1/2 + x/12 - x**3/720 + x**5/30240 - ... (machine-checked to 1e-9 at x = 0.1)` |
| 278 | `01f92129` | `Rule` | `Mellin Table Divisor Sum` | `sum_(n>=1) d(n)*e**(-n*x) = (gamma - ln x)/x + 1/4 - x/144 - x**3/86400 - ... (double pole of Gamma(s)*zeta(s)**2*x**(-s) at s = 1; zeta(-2k) = 0 removes the even terms; machine-checked to 1e-6 at x = 0.05, 0.02); equal to the Lambert series sum_(n>=1) 1/(e**(n*x) - 1)` |
| 279 | `7ed7e47e` | `Rule` | `Mellin Table Logarithmic Product` | `ln prod (1 - e**(-n*x)) = -pi**2/(6x) - (1/2)*ln(x/(2*pi)) + x/24 + exponentially small (the Mellin analysis of the Dedekind eta function; the exact modular transformation shows no further power terms)` |
| 280 | `17d17e01` | `Rule` | `Mellin-Perron Formula` | `sum_(n<=x) a_n = (1/(2*pi*i))*integral(c - i*inf .. c + i*inf) A(s)*x**s/s ds for A(s) = sum a_n*n**(-s) absolutely convergent at Re(s) = c > 0 (x not an integer; at an integer x the sum includes a_x/2); poles of A(s)*x**s/s give the main terms of the summatory function` |
| 281 | `c60733bd` | `Rule` | `Mellin-Perron Example` | `A(s) = zeta(s)**2 gives the residue at s = 1 equal to x*ln(x) + (2*gamma - 1)*x, the main term of the Dirichlet divisor sum, with the remaining contour integral controlling Delta(x)` |


### Part P07 — COEFFICIENT ASYMPTOTICS: CAUCHY BOUNDS, DARBOUX, SINGULARITY ANALYSIS, SADDLE POINT AND LAGRANGE TREES  (leaves 282..328)


#### P07.C01 Growth Rate, Cauchy Bounds and Location of Singularities  (leaves 282..291, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 282 | `9bf089e7` | `Rule` | `Cauchy Coefficient Formula` | `a_n = (1/(2*pi*i))*integral over abs(z) = r of f(z)/z**(n+1) dz = (1/(2*pi))*integral(0..2*pi) f(r*e**(i*t))*r**(-n)*e**(-i*n*t) dt for 0 < r < R, the starting point of all coefficient asymptotics` |
| 283 | `0feba7a4` | `Rule` | `Cauchy Estimate` | `abs(a_n) <= max over abs(z) = r of abs(f(z))/r**n for every 0 < r < R; for nonnegative coefficients a_n <= min over 0 < r < R of f(r)/r**n (checked for the Bell numbers, n = 50, where the bound overestimates by a factor of about sqrt(2*pi*n*(r+1)))` |
| 284 | `53c16082` | `Rule` | `Cauchy-Hadamard and Exponential Growth` | `limsup abs(a_n)**(1/n) = 1/R with R the radius of convergence; the sequence is exponentially bounded iff R > 0 and of the form rho**(-n)*n**beta*(ln n)**gamma up to constants when the dominant singularity is isolated and algebraic-logarithmic` |
| 285 | `a82efe15` | `Rule` | `Pringsheim Theorem` | `if all a_n >= 0 then z = R (the radius of convergence) is a singularity of f; hence the exponential growth rate of nonnegative sequences is read from the positive real axis` |
| 286 | `9359118e` | `Rule` | `Ratio and Domb-Sykes Method` | `for a_n ~ C*rho**(-n)*n**(-alpha-1), a_n/a_(n-1) = rho**(-1)*(1 - (alpha+1)/n + O(1/n**2)); plotting a_n/a_(n-1) against 1/n gives the intercept 1/rho and the slope -(alpha+1)/rho (Catalan numbers: intercept 4, slope -6, machine-checked at n = 399)` |
| 287 | `ecf42a8c` | `Rule` | `Riemann-Lebesgue Decay` | `if f(e**(i*t)) is p times continuously differentiable on the circle of convergence then a_n = o(n**(-p)); analytic continuation across the circle at all points but finitely many gives the Darboux and transfer theorems` |
| 288 | `2958f72f` | `Rule` | `Darboux Method` | `if f(z) = (1 - z/rho)**alpha*g(z) with g analytic in abs(z) < rho + eps and g(rho) != 0, alpha not a nonnegative integer, then [z**n] f ~ g(rho)*rho**(-n)*n**(-alpha-1)/Gamma(-alpha), and full expansions follow from g(z) = sum_k g_k*(1 - z/rho)**k (Darboux 1878)` |
| 289 | `cff893ad` | `Rule` | `Darboux With Several Singularities` | `if f has finitely many singularities zeta_j on its circle of convergence with local forms f(z) ~ c_j*(1 - z/zeta_j)**(alpha_j) then [z**n] f = sum over the singularities of the individual Darboux contributions up to a remainder o(rho**(-n)*n**(-alpha_max - 1)); contributions of equal alpha_j combine with the phases zeta_j**(-n) (periodic fluctuations)` |
| 290 | `ce65bcf5` | `Rule` | `Darboux Lemma for Remainders` | `if the function h has p continuous derivatives on the closed circle (after subtracting the local singular terms) then the contribution to [z**n] is o(rho**(-n)*n**(-p))` |
| 291 | `b8fac1cb` | `Rule` | `Singular Expansion Notation` | `f(z) = sum_j c_j*(1 - z/rho)**(alpha_j) (ln(1/(1 - z/rho)))**(beta_j) + (analytic part); the dominant term with smallest Re(alpha_j) (then largest beta_j) determines the leading asymptotics, and every term of the expansion transfers termwise by the transfer theorems` |


#### P07.C02 Flajolet-Odlyzko Transfer Theorems and the Standard Scale  (leaves 292..309, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 292 | `77fb5610` | `Rule` | `Delta-Domain` | `Delta(phi, R) = {z: abs(z) < R, z != 1, abs(arg(z - 1)) > phi} with R > 1 and 0 < phi < pi/2 (an indented disc: the disc of radius R with an angular sector at z = 1 removed); a function is Delta-analytic if it is analytic on such a domain, and the argument is rescaled to put the dominant singularity at z = 1` |
| 293 | `988cc6ed` | `Rule` | `Transfer Theorem (big-O and small-o): if f is Delta-analytic and f(z) = O((1 - z)**alpha) (respectively o) as z` | `1 in the domain then [z**n] f = O(n**(-alpha-1)) (respectively o); the exponent alpha can be any complex number and the O-constant depends only on the domain and the constant in the singular O-estimate (Flajolet-Odlyzko 1990)` |
| 294 | `838c3a55` | `Rule` | `Transfer Theorem (equivalence)` | `if f is Delta-analytic and f(z) ~ (1 - z)**alpha with alpha not a nonpositive integer then [z**n] f ~ n**(-alpha-1)/Gamma(-alpha); for alpha a nonnegative integer with a logarithmic factor the formulas below apply` |
| 295 | `abd3b161` | `Rule` | `Coefficients of (1 - z)**(-alpha)` | `[z**n] (1 - z)**(-alpha) = binom(n + alpha - 1, n) = Gamma(n + alpha)/(Gamma(alpha)*Gamma(n + 1)) ~ n**(alpha-1)/Gamma(alpha)*(1 + alpha*(alpha-1)/(2n) + alpha*(alpha-1)*(alpha-2)*(3*alpha-1)/(24*n**2) + alpha**2*(alpha-1)**2*(alpha-2)*(alpha-3)/(48*n**3) + ...) for alpha not a nonpositive integer (machine-checked at n = 2000 for alpha = 1.5, 0.5, -0.5, 2.5)` |
| 296 | `12db6b3e` | `Rule` | `Standard Scale With Logarithms` | `[z**n] (1 - z)**(-alpha)*((1/z)*ln(1/(1 - z)))**beta ~ n**(alpha-1)/Gamma(alpha)*(ln n)**beta*(1 + sum_(k>=1) C_k/(ln n)**k) with C_k = binom(beta, k)*Gamma(alpha)*(d**k/ds**k)(1/Gamma(s)) at s = alpha for alpha not a nonpositive integer (Flajolet-Odlyzko); for alpha = -m a nonpositive integer the leading term is beta*(-1)**m*m!*n**(-m-1)*(ln n)**(beta-1) (the first nonvanishing term, since 1/Gamma(-m) = 0 and (1/Gamma)'(-m) = (-1)**m*m!)` |
| 297 | `fc76fd2d` | `Rule` | `Standard Scale Check Harmonic Numbers` | `alpha = 1, beta = 1 gives C_1 = -psi(1) = gamma and [z**n] ln(1/(1-z))/(1-z) = H_n ~ ln n + gamma; alpha = 1, beta = 2 gives C_1 = 2*gamma, C_2 = gamma**2 - pi**2/6 and [z**n] (ln(1/(1-z)))**2/(1-z) = H_n**2 - H_n**(2) ~ (ln n + gamma)**2 - pi**2/6 (machine-checked at n = 300)` |
| 298 | `65072966` | `Rule` | `Integer Exponents With Logarithm` | `[z**n] (1 - z)**k*ln(1/(1 - z)) = (-1)**k*k!/(n*(n-1)*...*(n-k)) ~ (-1)**k*k!/n**(k+1) for integer k >= 0 (exact partial-fraction identity, machine-checked for k = 1, 2, 3)` |
| 299 | `65f63b60` | `Rule` | `Square-Root Singularity` | `f(z) = a - b*sqrt(1 - z/rho) + O(1 - z/rho) gives [z**n] f ~ b*rho**(-n)*n**(-3/2)/(2*sqrt(pi)) (from Gamma(-1/2) = -2*sqrt(pi)); typical for trees, maps, and any solution of a smooth implicit equation at a branch point` |
| 300 | `1885f55c` | `Rule` | `Inverse Square Root` | `[z**n] (1 - z)**(-1/2) = binom(2n, n)/4**n ~ 1/sqrt(pi*n)*(1 - 1/(8n) + 1/(128*n**2) + ...); [z**n] (1 - z)**(1/2) ~ -1/(2*sqrt(pi)*n**(3/2))` |
| 301 | `d24c47d7` | `Rule` | `Meromorphic Functions` | `if f is meromorphic in abs(z) < R with poles zeta_j, f(z) = c/(1 - z/zeta_1)**m + ... then [z**n] f = (polynomial of degree m-1 in n)*zeta_1**(-n) + ... exactly up to R**(-n) corrections; for a dominant simple pole [z**n] f = c*zeta_1**(-n)*(1 + O((zeta_1/R)**n)) (Fibonacci: F_n = phi**n/sqrt(5)*(1 + O(phi**(-2n))), checked at n = 300)` |
| 302 | `f01bdbd2` | `Rule` | `Periodicity and Several Dominant Poles` | `if the support of the sequence lies in an arithmetic progression of difference d > 1 the function has d dominant singularities on its circle of convergence of equal modulus and the coefficients oscillate (1/(1 - z**2) has coefficients 1, 0, 1, 0, ...); the transfer theorem applies to each singularity separately` |
| 303 | `f10ceb28` | `Rule` | `Algebraic Functions` | `a branch of an algebraic function with an algebraic singularity of Puiseux exponent p/q at its dominant singularity gives coefficients ~ C*rho**(-n)*n**(-p/q - 1); the exponent is -3/2 for generic branch points (square root) and a coefficient asymptotic with a rational exponent never has a logarithm` |
| 304 | `61e0e98f` | `Rule` | `Drmota-Lalley-Woods Theorem` | `for a strongly connected positive polynomial system y = P(z, y) (nonlinear, aperiodic) every component has a square-root singularity at a common radius rho, so [z**n] y_j ~ c_j*rho**(-n)*n**(-3/2)` |
| 305 | `f451831a` | `Rule` | `D-Finite Functions` | `a function satisfying a linear ODE with polynomial coefficients has finitely many singularities, each of the form (1 - z/zeta)**alpha*(ln(1/(1 - z/zeta)))**k times an analytic function with alpha a root of an indicial polynomial at a regular singular point; coefficients then have the form zeta**(-n)*n**(-alpha-1)*(ln n)**k (algebraic-logarithmic asymptotics, with exceptions only for irregular singular points)` |
| 306 | `50fde5bd` | `Rule` | `Composition Schema (three regimes)` | `for A(z) = B(C(z)) with C having nonnegative coefficients and radius rho_C, B of radius rho_B: if C(rho_C) < rho_B (subcritical) then [z**n] A ~ B'(C(rho_C))*[z**n] C; if C(rho_C) = rho_B (critical) and both have square-root singularities then A has a (1 - z/rho)**(1/4) singularity and [z**n] A is of order rho**(-n)*n**(-5/4); if C reaches the value rho_B at a point z < rho_C (supercritical) the singularity is the one of B composed with the smooth branch of C and inherits the exponent of B (n**(-3/2) for a square-root B); standard statement (Flajolet-Sedgewick), not machine-checked here` |
| 307 | `67fe1546` | `Rule` | `Bender Theorem (composition with fast-growing sequences)` | `if a_(n-1) = o(a_n) and sum_(k=r..n-r) abs(a_k*a_(n-k)) = O(a_(n-r)) then [z**n] F(z, A(z)) = sum_(k=0..r-1) d_k*a_(n-k) + O(a_(n-r)) with d_k = [z**k] dF/dw (z, A(z)) (factorially growing sequences: the leading behaviour is d_0*a_n)` |
| 308 | `4baf67b1` | `Rule` | `Bender Example Indecomposable Permutations` | `with A(z) = sum_(n>=1) n!*z**n and I(z) = 1 - 1/(1 + A(z)), the number of indecomposable permutations satisfies I_n/n! = 1 - 2/n - 1/n**2 - 5/n**3 + O(n**(-4)) (values 1, 1, 3, 13, 71, 461, ...; machine-checked at n = 100, 200)` |
| 309 | `7fcf76e5` | `Rule` | `Quasi-Powers Theorem (Hwang): if bivariate generating function coefficients p_n(u) = [z**n] F(z, u) satisfy p_n(u)/p_n(1) = A(u)*B(u)**(beta_n)*(1 + O(1/kappa_n)) uniformly near u = 1 with beta_n, kappa_n` | `inf, then the associated statistic is asymptotically normal with mean beta_n*B'(1)/B(1) + O(1) and variance beta_n*(...) + O(1) and rate O(1/sqrt(beta_n) + 1/kappa_n) (standard statement)` |


#### P07.C03 Saddle-Point Method and Large Powers  (leaves 310..321, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 310 | `5e42c9a7` | `Rule` | `Saddle-Point Principle` | `[z**n] f(z) = (1/(2*pi*i))*integral f(z)*z**(-n-1) dz; with f(z)*z**(-n) = exp(h(z)), pick the real saddle r_n with h'(r_n) = 0 (for positive coefficients r_n minimises f(r)/r**n), deform the circle to abs(z) = r_n; the integral concentrates on abs(arg z) of order 1/sqrt(n) and equals f(r_n)*r_n**(-n)/sqrt(2*pi*b(r_n))*(1 + o(1)) under the conditions of Hayman admissibility` |
| 311 | `b7d3522b` | `Rule` | `Hayman Functions and the Two Auxiliary Functions` | `for f(z) = sum a_n*z**n entire with a_n >= 0 put a(r) = r*f'(r)/f(r) (mean of the Boltzmann distribution) and b(r) = r*a'(r) (its variance); the saddle point r_n is defined by a(r_n) = n` |
| 312 | `19d3e27a` | `Rule` | `Hayman Admissibility: f(z) = sum a_n*z**n with a_n >= 0 eventually and f(r) > 0 for r near the radius R is admissible if (H1) b(r)` | `inf as r -> R, (H2) there is theta_0(r) in (0, pi) with f(r*e**(i*t)) ~ f(r)*exp(i*t*a(r) - t**2*b(r)/2) uniformly for abs(t) <= theta_0(r), and (H3) f(r*e**(i*t)) = o(f(r)/sqrt(b(r))) uniformly for theta_0(r) <= abs(t) <= pi` |
| 313 | `e8134595` | `Rule` | `Hayman Theorem` | `if f is admissible then a_n ~ f(r_n)/(r_n**n*sqrt(2*pi*b(r_n))) with a(r_n) = n, and the coefficients of exp(P(z)) for P a real polynomial with positive leading coefficient and the functions exp(e**z - 1), exp(z + z**2/2), e**z are admissible; admissibility is preserved by f*g, e**f, f + polynomial under mild conditions (Hayman 1956)` |
| 314 | `ac54d9d6` | `Rule` | `Hayman Example Exponential` | `f = e**z gives a(r) = r, b(r) = r, r_n = n, a_n = 1/n! ~ e**n/(n**n*sqrt(2*pi*n)) (Stirling's formula recovered)` |
| 315 | `18253fe4` | `Rule` | `Hayman Example Bell Numbers` | `f = exp(e**z - 1) gives a(r) = r*e**r = n at the saddle r, b = n*(r + 1), and B_n ~ n!*e**(n/r - 1)/(r**n*sqrt(2*pi*n*(r + 1))), the Moser-Wyman form above` |
| 316 | `3446ede7` | `Rule` | `Hayman Example Involutions` | `f = exp(z + z**2/2) gives a(r) = r + r**2 = n, r = (sqrt(1 + 4n) - 1)/2, b = r*(1 + 2*r) and I_n/n! ~ exp(r + r**2/2)/(r**n*sqrt(2*pi*r*(1 + 2*r))) (machine-checked: ln-error 0.0016 at n = 100 and 0.00055 at n = 299, order 1/n)` |
| 317 | `5eae1dcc` | `Rule` | `Large Powers Theorem (saddle point for [z**n] A(z)*B(z)**n)` | `for A, B analytic at 0 with nonnegative coefficients, B(0) != 0, B not a function of z**d (aperiodic), let zeta in (0, R) solve zeta*B'(zeta) = B(zeta); then [z**n] A(z)*B(z)**n ~ A(zeta)*(B(zeta)/zeta)**n/sqrt(2*pi*n*zeta**2*B''(zeta)/B(zeta)) (machine-checked for B = (1+z)**m with m = 2, 3, 5 and n = 300)` |
| 318 | `139ba132` | `Rule` | `Large Powers Example Binomials` | `B = (1 + z)**m gives zeta = 1/(m - 1), [z**n] (1 + z)**(m*n) = binom(m*n, n) ~ sqrt(m/(2*pi*(m-1)*n))*(m**m/(m-1)**(m-1))**n (m = 2: 4**n/sqrt(pi*n))` |
| 319 | `e8588f86` | `Rule` | `Large Powers Example Central Trinomial` | `B = 1 + z + z**2, zeta = 1, B(1) = 3, B''/B = 2/3 give [z**n] (1 + z + z**2)**n ~ 3**(n + 1/2)/(2*sqrt(pi*n)) (machine-checked at n = 400)` |
| 320 | `a85a27b8` | `Rule` | `Saddle Point for Narrow Peaks` | `the Gaussian approximation fails when two saddles coalesce or when abs(f) on the circle has secondary maxima of comparable size; uniform expansions (Airy, Pearcey, Chester-Friedman-Ursell) or summation over several saddles are needed` |
| 321 | `f68dd4d1` | `Rule` | `Saddle Point Expansion to Higher Order` | `[z**n] f = f(r_n)*r_n**(-n)/sqrt(2*pi*b(r_n))*(1 + c_1/n + c_2/n**2 + ...), where c_1 combines the third and fourth derivatives of h(z) = ln f(z) - n*ln z at r_n (Watson lemma for the Gaussian integral); for f = e**z the series is the inverse Stirling series 1/n! = e**n/(n**n*sqrt(2*pi*n))*(1 - 1/(12n) + 1/(288*n**2) + 139/(51840*n**3) - ...)` |


#### P07.C04 Lagrange Inversion, Tree Functions and Coefficient Asymptotics  (leaves 322..328, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 322 | `f9cc0bef` | `Rule` | `Lagrange Inversion Theorem` | `if T(z) = z*phi(T(z)) with phi(0) != 0 then [z**n] T(z) = (1/n)*[u**(n-1)] phi(u)**n and [z**n] H(T(z)) = (1/n)*[u**(n-1)] H'(u)*phi(u)**n for any analytic H` |
| 323 | `5dbef488` | `Rule` | `Meir-Moon Tree Asymptotics` | `if phi has nonnegative coefficients, phi(0) > 0, phi is not linear and has radius R > tau, and tau in (0, R) solves phi(tau) = tau*phi'(tau), then T has radius rho = tau/phi(tau) and [z**n] T ~ sqrt(phi(tau)/(2*pi*phi''(tau)))*rho**(-n)*n**(-3/2) (aperiodic case: the exponents of phi with nonzero coefficient have gcd 1; otherwise restrict n to the residue class forced by the period)` |
| 324 | `fbe8ae3a` | `Rule` | `Meir-Moon Example Catalan` | `phi(u) = (1 + u)**2 gives tau = 1, rho = 1/4, sqrt(phi/(2*pi*phi'')) = 1/sqrt(pi) and [z**n] T = C_n ~ 4**n/(sqrt(pi)*n**(3/2)) (T = z*(1 + T)**2 has [z**n] T = C_n)` |
| 325 | `4f5da1ab` | `Rule` | `Meir-Moon Example Cayley` | `phi(u) = e**u gives tau = 1, rho = 1/e, constant 1/sqrt(2*pi) and [z**n] T = n**(n-1)/n! ~ e**n/(sqrt(2*pi)*n**(3/2))` |
| 326 | `d5d46eb0` | `Rule` | `Meir-Moon Example Fuss-Catalan` | `phi(u) = (1 + u)**m gives tau = 1/(m - 1), rho = (m-1)**(m-1)/m**m and constant sqrt(m/(2*pi*(m-1)**3)); phi(u) = 1 + u + u**2 gives tau = 1, rho = 1/3, constant sqrt(3/(4*pi)) and [z**n] T = M_(n-1) (Motzkin; machine-checked at n = 500)` |
| 327 | `f9b216d7` | `Rule` | `Smooth Implicit Function Schema` | `if y(z) solves y = G(z, y) with G having nonnegative coefficients, G(0, 0) = 0 and the characteristic system G(z, y) = y, G_y(z, y) = 1 has a positive solution (rho, tau) inside the analyticity domain then y has a square-root singularity at rho and [z**n] y ~ gamma*rho**(-n)*n**(-3/2) with gamma = sqrt(rho*G_z/(2*pi*G_yy)) (aperiodic case)` |
| 328 | `5fe7c399` | `Rule` | `Catalan-Type Asymptotic Domb-Sykes Check` | `for T = z*phi(T) with the square-root singularity the ratio a_n/a_(n-1) = (1/rho)*(1 - 3/(2n) + O(1/n**2)) and the slope -3/2 identifies the singularity type from numerical coefficients` |


### Part P08 — ABELIAN AND TAUBERIAN THEOREMS FOR SEQUENCES AND SERIES  (leaves 329..365)


#### P08.C01 Summability Methods and Abelian Theorems  (leaves 329..336, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 329 | `f05000e5` | `Rule` | `Abel Summability` | `sum a_n is Abel summable to S if the power series sum a_n*x**n converges for 0 <= x < 1 and lim_(x->1-) sum a_n*x**n = S; Abel's theorem (Abelian direction): a convergent series with sum S is Abel summable to S` |
| 330 | `f1bec767` | `Rule` | `Cesaro Summability (C, 1) and (C, k)` | `sum a_n is (C, 1) summable to S if the means sigma_n = (s_0 + ... + s_n)/(n+1) of the partial sums converge to S; (C, k) iterates the mean k times with the binomial normalisation binom(n + k, k); (C, k) summability implies (C, k+1) summability to the same value (consistency)` |
| 331 | `815b9e04` | `Rule` | `Holder Means and Equivalence` | `the Holder method (H, k) (k-fold arithmetic means of the partial sums) and the Cesaro method (C, k) are equivalent for every integer k >= 1 (Knopp-Schnee), so either may be used to define the same summable class` |
| 332 | `ae080c9a` | `Rule` | `Frobenius Theorem` | `(C, 1) summability to S implies Abel summability to S; more generally (C, k) summability implies Abel summability to the same value for every k >= 0, so Abel is stronger than every Cesaro method` |
| 333 | `c9d04af2` | `Rule` | `Regularity of Methods` | `a method is regular if convergent series are summed to their limit; Abel, (C, k) with k >= 0 and Euler methods are regular; the Silverman-Toeplitz conditions characterise regular matrix methods` |
| 334 | `64c7ce09` | `Rule` | `Abelian Theorem for Asymptotics: if a_n ~ c*n**(rho - 1)*L(n) with rho > 0 and L slowly varying then sum_(n>=0) a_n*e**(-n*t) ~ c*Gamma(rho)*t**(-rho)*L(1/t) as t` | `0+ (machine-checked for a_n = sqrt(n): sum sqrt(n) e**(-n t) ~ Gamma(3/2) t**(-3/2) at t = 1e-4); no positivity condition is needed in this direction` |
| 335 | `f67648a9` | `Rule` | `Abelian Value of Partial Sums: if sum_(k<=n) a_k ~ c*n**rho*L(n) with rho >= 0 then sum a_n*e**(-n*t) ~ c*Gamma(rho + 1)*t**(-rho)*L(1/t) as t` | `0+ (the Abelian half of the Hardy-Littlewood-Karamata theorem, true without sign conditions)` |
| 336 | `3014abca` | `Rule` | `Smoothed Sums (Abel Regularisation of Divergent Series)` | `sum_(n>=1) n*e**(-eps*n) = 1/eps**2 - 1/12 + eps**2/240 - ..., so the divergent sum 1 + 2 + 3 + ... has the Abel-type regularised value -1/12 = zeta(-1) after removal of the 1/eps**2 divergence (machine-checked at eps = 0.1, 0.03)` |


#### P08.C02 Tauberian Theorems (conditions turning summability into convergence)  (leaves 337..354, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 337 | `aabd348e` | `Rule` | `Tauber Theorem (1897)` | `if sum a_n is Abel summable to S and a_n = o(1/n) then sum a_n converges to S (the first Tauberian theorem)` |
| 338 | `dcafe3e6` | `Rule` | `Littlewood Theorem (1910)` | `if sum a_n is Abel summable to S and a_n = O(1/n) then sum a_n converges to S (a strengthening of Tauber's theorem from o(1/n) to O(1/n))` |
| 339 | `d27ed4ff` | `Rule` | `Hardy-Littlewood One-Sided Theorem` | `if sum a_n is Abel summable to S and n*a_n >= -K for a constant K (one-sided Tauberian condition) then sum a_n converges to S (Hardy-Littlewood 1913); the same conclusion holds for (C, 1) summability under the same one-sided condition (Landau 1910)` |
| 340 | `b6c9cef7` | `Rule` | `Hardy Theorem for Cesaro Means` | `if sum a_n is (C, 1) summable to S and a_n = O(1/n) then sum a_n converges to S (Hardy 1910)` |
| 341 | `e4116596` | `Rule` | `Landau-Schmidt Slow-Decrease Theorem: if the partial sums s_n satisfy lim_(n->inf) min over n <= m <= n*(1 + delta) of (s_m - s_n) >= 0 as delta` | `0+ (slow decrease) and sum a_n is Abel or (C, 1) summable to S then s_n -> S (Schmidt 1925; slow decrease includes the conditions n*a_n >= -K and a_n = O(1/n))` |
| 342 | `ec36113a` | `Rule` | `Nonnegative Terms Theorem` | `if a_n >= 0 and lim_(x->1-) sum a_n*x**n = S < inf then sum a_n = S (monotone convergence; the trivial Tauberian case)` |
| 343 | `78152abc` | `Rule` | `Hardy-Littlewood Tauberian Theorem (1914): if a_n >= 0 and sum a_n*e**(-n*y) ~ 1/y as y` | `0+ then sum_(k<=n) a_k ~ n (equivalently sum a_n*x**n ~ 1/(1-x) as x -> 1- implies sum_(k<=n) a_k ~ n); the condition a_n >= 0 can be replaced by a_n = O(1) or a_n >= -K` |
| 344 | `36224d16` | `Rule` | `Karamata Tauberian Theorem: if a_n >= 0 and sum_(n>=0) a_n*e**(-n*t) ~ t**(-rho)*L(1/t) as t` | `0+ with rho >= 0 and L slowly varying then sum_(k<=n) a_k ~ n**rho*L(n)/Gamma(rho + 1) as n -> inf (Karamata 1930, a short proof of the Hardy-Littlewood theorem via Weierstrass approximation)` |
| 345 | `0ce41141` | `Rule` | `Karamata Example Divisor Function` | `sum_(n>=1) d(n)*e**(-n*t) ~ ln(1/t)/t gives rho = 1, L(x) = ln x and so sum_(k<=n) d(k) ~ n*ln n (the leading term of the Dirichlet divisor sum)` |
| 346 | `cde0d762` | `Rule` | `Monotone Density Theorem` | `if the partial sums satisfy sum_(k<=n) a_k ~ c*n**rho*L(n) with rho > 0 and a_n is eventually monotone then a_n ~ c*rho*n**(rho-1)*L(n) (differencing an asymptotic requires monotonicity of the increments)` |
| 347 | `0d91dd4b` | `Rule` | `Regular Variation Definitions: L is slowly varying if L(c*x)/L(x)` | `1 for every c > 0 (ln x, ln ln x, exp(sqrt(ln x)*cos(ln ln x)) are examples); f is regularly varying of index rho if f(c*x)/f(x) -> c**rho; the uniform convergence theorem and the representation theorem (L(x) = c(x)*exp(integral eps(t)/t dt) with c(x) -> c and eps(t) -> 0) hold` |
| 348 | `0c970708` | `Rule` | `Wiener Tauberian Theorem: if K in L**1(R) has nowhere vanishing Fourier transform and f in L**inf(R) satisfies (K*f)(x)` | `c*integral K as x -> inf then (g*f)(x) -> c*integral g for every g in L**1(R); the engine behind the Wiener-Ikehara theorem` |
| 349 | `c47be347` | `Rule` | `Wiener-Ikehara Theorem: if A(x) >= 0 is nondecreasing and f(s) = integral(0..inf) A(x)*e**(-s*x) dx converges for Re(s) > 1 with f(s) - c/(s - 1) extending continuously to the closed half plane Re(s) >= 1 then A(x)*e**(-x)` | `c as x -> inf` |
| 350 | `dccf865b` | `Rule` | `Wiener-Ikehara for Dirichlet Series` | `if a_n >= 0 and F(s) = sum a_n*n**(-s) converges for Re(s) > 1 with F(s) - c/(s - 1) continuous on Re(s) >= 1 then sum_(n<=x) a_n ~ c*x; with a_n = Lambda(n) and F = -zeta'/zeta this gives psi(x) ~ x (prime number theorem, using zeta(1 + i*t) != 0; machine-checked: psi(10**6)/10**6 = 1.0000 within 2e-3)` |
| 351 | `920ac502` | `Rule` | `Delange Tauberian Theorem` | `if a_n >= 0 and F(s) = sum a_n*n**(-s) = g(s)/(s - 1)**rho + h(s) for Re(s) > 1 with g, h continuous on Re(s) >= 1 and rho > 0, then sum_(n<=x) a_n ~ g(1)*x*(ln x)**(rho-1)/Gamma(rho) (Delange 1954; used for counting integers with multiplicative structure)` |
| 352 | `43cf3497` | `Rule` | `Ingham Tauberian Theorem: for a nondecreasing sequence a_n >= 0 with f(t) = sum a_n*e**(-n*t), if ln f(t) ~ c*t**(-beta) as t` | `0+ (beta > 0) then ln a_n ~ (1 + 1/beta)*(c*beta)**(1/(beta + 1))*n**(beta/(beta + 1)) (Legendre transform of c*t**(-beta)); beta = 1 gives ln a_n ~ 2*sqrt(c*n) (partitions with c = pi**2/6) and beta = 2, c = zeta(3) gives the plane-partition exponent 3*zeta(3)**(1/3)*(n/2)**(2/3)` |
| 353 | `5e2ed9bc` | `Rule` | `Tauberian Remainder Theorems` | `Korevaar and Ganelius type results convert a known rate in the Abelian relation into a rate in the Tauberian conclusion with logarithmic loss (for example the error in the prime number theorem from the zero-free region of zeta); in general the remainder in the Tauberian direction is worse than in the Abelian direction` |
| 354 | `d8ab844e` | `Rule` | `Bounded Terms Are Not Enough` | `sum (-1)**n has bounded terms and is Abel summable to 1/2 yet diverges, so a Tauberian condition must control the size of a_n at the scale o(1/n), O(1/n) or one-sidedly (Tauber, Littlewood, Hardy-Littlewood)` |


#### P08.C03 Summability Values of Standard Divergent Series  (leaves 355..365, 11 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Alternating and Polynomial-Alternating Series** | |
| 355 | `e858a306` | `Row` | `sum_(n>=0) (-1)**n` | `not convergent; (C, 1) = Abel = 1/2 (1/(1 + x) at x = 1)` |
| 356 | `69263a8e` | `Row` | `sum_(n>=0) (-1)**n*(n + 1) = 1 - 2 + 3 - 4 + ...` | `(C, 1) divergent (the means oscillate), (C, 2) = Abel = 1/4 (1/(1 + x)**2 at x = 1; machine-checked)` |
| 357 | `580f3650` | `Row` | `sum_(n>=0) (-1)**n*n**2` | `Abel summable to 0 (the power series equals -x*(1 - x)/(1 + x)**3, which tends to 0)` |
| 358 | `3e75bc1e` | `Row` | `sum_(n>=0) (-1)**n*n` | `Abel = (C, 2) = -1/4; the (C, 1) means oscillate with amplitude above 0.2 and the (C, 2) mean is -0.25 within 5e-3 at n = 4000 (machine-checked)` |
| | | | **Trigonometric Series** | |
| 359 | `963e8363` | `Row` | `sum_(n>=1) cos(n*theta), theta not in 2*pi*Z` | `not convergent; (C, 1) = Abel = -1/2` |
| 360 | `28159cea` | `Row` | `sum_(n>=1) sin(n*theta), theta not in 2*pi*Z` | `not convergent; (C, 1) = Abel = (1/2)*cot(theta/2)` |
| 361 | `2249abc9` | `Row` | `sum_(n>=0) e**(i*n*theta) = 1/(1 - e**(i*theta))` | `Abel and (C, 1) value for theta not in 2*pi*Z (the Poisson kernel limit)` |
| | | | **Zeta-Type Regularised Values (not Abel sums)** | |
| 362 | `077dc556` | `Row` | `1 + 2 + 3 + ...` | `-1/12 = zeta(-1) (zeta-regularised; the smoothed sum is 1/eps**2 - 1/12 + O(eps**2)); not Abel summable (the power series diverges to +inf at x -> 1-)` |
| 363 | `a5817850` | `Row` | `1 + 1 + 1 + ... (n >= 1)` | `-1/2 = zeta(0) (zeta-regularised); the smoothed sum sum_(n>=1) e**(-eps*n) = 1/eps - 1/2 + eps/12 - ...` |
| 364 | `9a9982da` | `Row` | `1 - 1 + 1 - 1 + ... (Grandi series)` | `1/2 by Abel, (C, 1) and the Euler method; the partial sums oscillate between 1 and 0` |
| | | | **Euler Series (Gevrey-1)** | |
| 365 | `52962e4b` | `Row` | `sum_(n>=0) (-1)**n*n!*x**n` | `divergent for every x != 0 (radius of convergence 0, so Abel summability is undefined); Borel sum e**(1/x)*E_1(1/x)/x = integral(0..inf) e**(-t)/(1 + x*t) dt for x > 0` |


### Part P09 — CONVERGENCE ACCELERATION OF DISCRETE LIMITS  (leaves 366..400)


#### P09.C01 Aitken, Steffensen, Shanks and the Epsilon Algorithm  (leaves 366..379, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 366 | `c137ce25` | `Rule` | `Aitken Delta-Squared Process: A_n = a_n - (Delta a_n)**2/(Delta**2 a_n) = (a_n*a_(n+2) - a_(n+1)**2)/(a_(n+2) - 2*a_(n+1) + a_n); exact for a_n = L + c*r**n with r != 1 (the kernel of the process is the set of sequences with geometric error); for a_n - L ~ c*r**n with abs(r) < 1, (A_n - L)/(a_n - L)` | `0` |
| 367 | `560a4d73` | `Rule` | `Aitken on Logarithmic Convergence: if a_n - L ~ c*n**(-p) then (A_n - L)/(a_n - L)` | `1/(p + 1), a constant-factor gain only and the order of convergence is not improved (partial sums of zeta(2), p = 1: the ratio is 0.485 at n = 30, tending to 1/2; machine-checked)` |
| 368 | `8d52eff4` | `Rule` | `Aitken on Alternating Series` | `for the Leibniz series (pi/4, ratio -1 in the terms) 22 terms give 1.96 digits while Aitken on the same data gives 5.23 digits (using s_20, s_21, s_22); iterating the process 6 times on 40 partial sums gives 20.2 digits (machine-checked)` |
| 369 | `5145a3d8` | `Rule` | `Iterated Aitken Process` | `apply Delta**2 repeatedly to the output sequence (m passes use 2m + 1 terms); it is not the Shanks transformation of order m, but it removes successive geometric components in practice and is often more robust against irregularities than the determinant form` |
| 370 | `9d0d66f3` | `Rule` | `Steffensen Iteration` | `for x_(n+1) = g(x_n) compute y = g(x_n), z = g(y), x_(n+1) = x_n - (y - x_n)**2/(z - 2*y + x_n) (Aitken applied at each step); quadratic convergence to a fixed point L whenever g'(L) != 1; for x = cos x starting at 0.5 the correct digits are 0.62, 2.11, 5.06, 10.94, 22.7 per iteration (machine-checked, doubling each step)` |
| 371 | `26911bca` | `Rule` | `Shanks Transformation` | `e_k(s_n) = det(H1)/det(H2) with H1 the (k+1) x (k+1) matrix whose first row is s_n, ..., s_(n+k) and whose later rows are Delta s_(n+i+j) (i = 0..k-1, j = 0..k), and H2 the k x k Hankel matrix of entries Delta**2 s_(n+i+j); exact for s_n = S + sum_(j=1..k) c_j*lambda_j**n with distinct lambda_j != 1; e_1 is the Aitken process; machine-checked in exact rationals that e_2 recovers S for two geometric components and that eps_(2k) equals e_k for k = 1, 2, 3` |
| 372 | `f17f2602` | `Rule` | `Wynn Epsilon Algorithm` | `eps_(-1)^(n) = 0, eps_0^(n) = s_n, eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)); the even columns eps_(2k)^(n) = e_k(s_n) are the Shanks transforms, the odd columns are auxiliary (reciprocal differences); cost O(N**2) operations and O(N) memory for N terms by diagonal-wise evaluation` |
| 373 | `28eb8673` | `Rule` | `Epsilon Algorithm and Pade Approximants` | `with s_n the partial sums of f(z) = sum c_j*z**j, eps_(2k)^(n) is the Pade approximant [n + k/k] of f evaluated at z = 1; the epsilon table is the Pade table's staircase sequence for series at the fixed point z = 1` |
| 374 | `2f647752` | `Rule` | `Epsilon Algorithm on the Leibniz Series` | `from 25 partial sums, eps_6 gives 5.25 digits, eps_12 9.84 digits, eps_20 15.97 digits and eps_24 19.03 digits (about 0.8 digits per column, machine-checked; the raw sum with 25 terms gives about 1.9 digits)` |
| 375 | `5b083a33` | `Rule` | `Epsilon Algorithm Numerical Behaviour` | `in 16-digit working arithmetic the Leibniz table peaks at 17.0 digits at eps_20 and then degrades to 16.0 at eps_24 and 15.1 at eps_28 (cancellation in the differences), whereas with 30-digit arithmetic eps_28 reaches 22.1 digits; stop when the difference between neighbouring entries in a column ceases to decrease` |
| 376 | `9a2a8880` | `Rule` | `Epsilon Algorithm Failure Modes` | `the algorithm breaks down when eps_k^(n+1) = eps_k^(n) (zero division) and then the singular rule or the Wynn-Cordellier or Brezinski-Redivo Zaglia particular rules must be used; on logarithmically convergent sequences it accelerates little (the kernel is geometric)` |
| 377 | `8e2622b5` | `Rule` | `Wynn Rho Algorithm` | `rho_(-1)^(n) = 0, rho_0^(n) = s_n, rho_(k+1)^(n) = rho_(k-1)^(n+1) + (x_(n+k+1) - x_n)/(rho_k^(n+1) - rho_k^(n)) with x_n = n + 1 (or n + beta); the even column rho_(2k)^(n) is the value at infinity of the rational function of type [k/k] in x interpolating (x_i, s_i) for i = n..n+2k, hence exact when s_n = r(x_n) with r rational of degree k/k (machine-checked for k = 1, 2 in exact rationals) and effective for logarithmic sequences: zeta(2) partial sums give 4.41, 8.61, 12.80, 16.98 digits for rho_4, rho_8, rho_12, rho_16 from 20 terms (about 1.06 digits per column)` |
| 378 | `9d2d92af` | `Rule` | `Brezinski Theta Algorithm` | `theta_(-1)^(n) = 0, theta_0^(n) = s_n, theta_(2k+1)^(n) = theta_(2k-1)^(n+1) + 1/(theta_(2k)^(n+1) - theta_(2k)^(n)), theta_(2k+2)^(n) = theta_(2k)^(n+1) + (theta_(2k)^(n+2) - theta_(2k)^(n+1))*(theta_(2k+1)^(n+2) - theta_(2k+1)^(n+1))/(theta_(2k+1)^(n+2) - 2*theta_(2k+1)^(n+1) + theta_(2k+1)^(n)); accelerates both linear and logarithmic convergence (zeta(2) partial sums: even columns 2, 5, 8 give 5.99, 13.14, 15.57 digits from 30 terms, machine-checked)` |
| 379 | `e5263da2` | `Rule` | `Lubkin W Transformation` | `W_n = s_(n+1) - Delta s_n*Delta s_(n+1)*Delta**2 s_(n+1)/(Delta s_(n+2)*Delta**2 s_n - Delta s_n*Delta**2 s_(n+1)); designed for logarithmic convergence (zeta(2) partial sums: n = 30 gives 5.33 digits against 1.50 raw, machine-checked)` |


#### P09.C02 Richardson-Type Extrapolation  (leaves 380..391, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 380 | `b4af4a4f` | `Rule` | `Richardson Extrapolation Model` | `a(h) = L + c_1*h**(p_1) + c_2*h**(p_2) + ... with known exponents p_1 < p_2 < ...; the Neville tableau R_(k,0) = a(h_k), R_(k,m) = (q**(p_m)*R_(k,m-1) - R_(k-1,m-1))/(q**(p_m) - 1) for geometric steps h_k = h_0*q**(-k) removes one exponent per column and raises the order from p_1 to p_(m+1)` |
| 381 | `fab13cf6` | `Rule` | `Richardson for Expansions in 1/n (Salzer form)` | `if a_n = L + c_1/n + c_2/n**2 + ... then L_m(n) = sum_(j=0..m) (-1)**(m-j)*(n + j)**m*a_(n+j)/(j!*(m-j)!) removes the first m terms (exact for a polynomial of degree m in 1/n); error O(n**(-m-1)); partial sums of zeta(2) at n = 10 give 3.90, 6.89 and 11.99 digits for m = 2, 4, 8 (machine-checked)` |
| 382 | `599da46e` | `Rule` | `Richardson Noise Amplification (equispaced Salzer)` | `the weights sum to 1 but their absolute sum is 243 (m = 2), 1.44e4 (m = 4), 1.22e7 (m = 8) and 1.33e12 (m = 16) at n = 10, so rounding errors in the data are amplified by these factors and 7 digits are lost at m = 8, 12 at m = 16` |
| 383 | `5b2906dd` | `Rule` | `Richardson Noise Amplification (geometric steps, q = 2, exponents 1, 2, 3, ...)` | `the sum of absolute weights of R_(K,K) is 7.29 (K = 4), 8.19 (K = 8), 8.25 (K = 12) and converges to about 8.26, so geometric Richardson loses at most one digit regardless of K; this is why Romberg-type tableaux are stable while equispaced polynomial extrapolation is not` |
| 384 | `be19c56d` | `Rule` | `Romberg Form` | `with the trapezoidal rule T(h) and exponents 2, 4, 6, ... (Euler-Maclaurin), R_(k,m) = (4**m*R_(k,m-1) - R_(k-1,m-1))/(4**m - 1) (Romberg integration); the corresponding discrete-limit use is extrapolating sums of smooth terms by halving the step` |
| 385 | `abf52acd` | `Rule` | `Choice of the Sequence of Steps` | `geometric (q = 2 or 3/2) or Bulirsch (2, 3, 4, 6, 8, 12, ...) step sequences keep consecutive step ratios bounded and the extrapolation weights modest (measured above for q = 2); arithmetic sequences n_k = n_0 + k lead to the ill-conditioned Salzer weights and need high-precision arithmetic` |
| 386 | `147e8558` | `Rule` | `E-Algorithm (Brezinski-Havie)` | `for s_n = S + sum_(j=1..k) a_j*g_j(n) with known auxiliary sequences g_j, E_k^(n) = E_(k-1)^(n) - g_(k-1,k)^(n)*Delta E_(k-1)^(n)/Delta g_(k-1,k)^(n) equivalently (E_(k-1)^(n)*g_(k-1,k)^(n+1) - E_(k-1)^(n+1)*g_(k-1,k)^(n))/(g_(k-1,k)^(n+1) - g_(k-1,k)^(n)), with g_(k,i)^(n) updated by the same cross rule; contains Richardson (g_j = x_n**j), Shanks (g_j = Delta s_(n+j-1)), Levin and Overholt as special cases; machine-checked that g_j(n) = (n+1)**(-j) reproduces the Salzer formula to 1e-50` |
| 387 | `3d8d164f` | `Rule` | `Levin Transformations` | `L_k^(n)(beta, s, omega) = sum_(j=0..k) (-1)**j*binom(k, j)*((beta + n + j)**(k-1))*s_(n+j)/omega_(n+j) divided by the same sum without s; the variants omega_n = Delta s_(n-1) (t), (beta + n)*Delta s_(n-1) (u), Delta s_(n-1)*Delta s_n/(Delta s_(n-1) - Delta s_n) (v) are exact for s_n = S + omega_n*P(1/(beta + n)) with a polynomial of degree k-1 (Levin 1973, Smith-Ford)` |
| 388 | `48085e79` | `Rule` | `Levin Variants Measured` | `on zeta(2) partial sums (n = 1, k = 10, beta = 1) the t, u, v variants give 1.89, 10.24, 10.29 digits (u and v suited to logarithmic convergence); on the Leibniz series they give 14.73, 13.64, 15.14 digits (t and v suited to alternating series); machine-checked` |
| 389 | `453629a5` | `Rule` | `Levin Variants Rounding` | `Levin u and v at working precision 16 digits give 11.5 and 8.8 digits on the zeta(2) data against 10.2 and 10.3 digits in exact arithmetic (v loses about 1.5 digits to cancellation in the weights; the sums have alternating binomial weights of size up to 2**k)` |
| 390 | `673fe181` | `Rule` | `Weniger Delta and J Transformations` | `variants of the Levin transformation with Pochhammer weights (beta + n)_(k-1) in place of powers, designed for series with factorial-type remainders and stable for logarithmic, linear and factorially divergent series (Weniger 1989, review math/0306302); formulas not reproduced here and not machine-checked` |
| 391 | `181aa8a8` | `Rule` | `Sidi Transformations` | `the d-transformation and the W-transformation of Sidi fit a_n ~ n**gamma*sum c_i*n**(-i) type tails (and oscillatory integrals) by a generalised Richardson procedure on a_n and a subsequence of indices; they are exact for the matching model and remain stable for infinitely oscillatory or logarithmic sequences (see the fallback part)` |


#### P09.C03 Transformations for Alternating and Special Series  (leaves 392..400, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 392 | `2461f0eb` | `Rule` | `Euler Transformation` | `sum_(k>=0) (-1)**k*a_k = sum_(k>=0) (-1)**k*Delta**k a_0/2**(k+1) with Delta**k a_0 = sum_j (-1)**(k-j)*binom(k, j)*a_j; for a_k = 1/(k+1) (ln 2) 20 terms give 7.36 digits and 30 terms 10.54 digits (machine-checked, about 0.35 digits per term)` |
| 393 | `2cb89581` | `Rule` | `Euler-van Wijngaarden Averaging: repeated averaging of the partial sums of an alternating series (s_n` | `(s_n + s_(n+1))/2); for ln 2 with 40 partial sums and 15 averaging passes the error is 1.1e-17 (16.94 digits, machine-checked), the repeated-average triangle being the Euler transformation in binomial form` |
| 394 | `f4a42592` | `Rule` | `Cohen-Villegas-Zagier Algorithm` | `for sum (-1)**k*a_k with a_k = integral(0..1) x**k d mu(x) (a moment sequence), put d = (3 + sqrt(8))**n, d = (d + 1/d)/2, b = -1, c = -d, and for k = 0..n-1: c = b - c, s = s + c*a_k, b = (k + n)*(k - n)*b/((k + 1/2)*(k + 1)); the value S = s/d has error at most 2/(3 + sqrt(8))**n * the integral of d mu, i.e. about 0.7655 digits per term` |
| 395 | `e60bcf39` | `Rule` | `Cohen-Villegas-Zagier Measured` | `for ln 2 = sum (-1)**k/(k + 1) the algorithm with n = 10, 20, 30 terms gives 9.47, 17.74, 25.74 digits (law n*log10(3 + sqrt(8)) = 7.66, 15.31, 22.97 plus about 2 digits); for the Leibniz series 25 terms give more than 17 digits (machine-checked, exact Decimal arithmetic)` |
| 396 | `438501fe` | `Rule` | `Chebyshev-Type Acceleration for Alternating Series` | `the polynomial P_n(x) = T_n(1 - 2*x)/T_n(3) built from the Chebyshev polynomial T_n underlies the Cohen-Villegas-Zagier algorithm (d = T_n(3) = ((3 + sqrt(8))**n + (3 - sqrt(8))**n)/2) and gives the convergence rate (3 + sqrt(8))**(-n) = 5.83**(-n) for moment sequences` |
| 397 | `83a9c520` | `Rule` | `Kummer Transformation: if a_n/b_n` | `lambda with sum b_n known then sum a_n = lambda*sum b_n + sum (1 - lambda*b_n/a_n)*a_n, where the new series converges faster; for zeta(2) = sum 1/n**2 with b_n = 1/(n(n+1)) (sum b_n = 1) the series becomes 1 + sum 1/(n**2*(n+1)) whose partial sum with N = 200 has error 1/(2*N**2) = 1.25e-5 against 5e-3 for the direct partial sum (machine-checked: error*2*N**2 = 0.992)` |
| 398 | `627efec3` | `Rule` | `Euler-Maclaurin as Acceleration` | `sum_(k<n) f(k) + integral(n..inf) f + f(n)/2 - sum_(s>=1) B_(2s)/(2s)!*f**(2s-1)(n) for smooth monotone f; for zeta(2) with n = 20 and five Bernoulli terms the error is 3e-18 (17.5 digits, machine-checked), far beyond the 1/n = 0.05 of the plain partial sum` |
| 399 | `9c5a5c44` | `Rule` | `Extrapolation With a Known Exponent` | `if a_n - L ~ c*n**(-p) with p known, L ~ (n**p*a_n - (n-1)**p*a_(n-1))/(n**p - (n-1)**p) removes the leading term exactly (it is Richardson extrapolation with x_n = n**(-p)); the remaining error is of the next order of the expansion` |
| 400 | `1788c9ec` | `Rule` | `Domb-Sykes Ratio Method for Coefficients` | `the sequence r_n = a_n/a_(n-1) = (1/rho)*(1 - (alpha + 1)/n + O(1/n**2)) is extrapolated linearly in 1/n to estimate rho and then the slope gives the exponent alpha; two-point and Neville refinements are Richardson extrapolation of r_n in 1/n` |


### Part P10 — RECURRENCE ASYMPTOTICS: MASTER THEOREM, AKRA-BAZZI, FLUCTUATIONS AND GROWTH CONSTANTS  (leaves 401..426)


#### P10.C01 Divide-and-Conquer Recurrences  (leaves 401..413, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 401 | `fe0af0c5` | `Rule` | `Master Theorem` | `for T(n) = a*T(n/b) + f(n) with a >= 1, b > 1 and the exponent c = log_b(a): if f(n) = O(n**(c - eps)) then T(n) = Theta(n**c); if f(n) = Theta(n**c*(ln n)**k) with k > -1 then T(n) = Theta(n**c*(ln n)**(k+1)); if f(n) = Omega(n**(c + eps)) and a*f(n/b) <= delta*f(n) for some delta < 1 (regularity) then T(n) = Theta(f(n))` |
| 402 | `3d67f8e0` | `Rule` | `Master Theorem Gap Cases` | `f(n) = Theta(n**c/ln n) gives T(n) = Theta(n**c*ln ln n) and f(n) = Theta(n**c*(ln n)**k) with k < -1 gives T(n) = Theta(n**c); the three cases do not cover f without a regularity condition (for example f(n) = n**c*(2 + sin n)) or f between the cases without a polylogarithmic ratio, where Akra-Bazzi or direct summation is needed` |
| 403 | `465e4127` | `Rule` | `Akra-Bazzi Theorem` | `for T(x) = g(x) + sum_(i=1..k) a_i*T(b_i*x + h_i(x)) with a_i > 0, 0 < b_i < 1, abs(h_i(x)) = O(x/(ln x)**2) and g polynomially bounded in derivative, let p solve sum a_i*b_i**p = 1; then T(x) = Theta(x**p*(1 + integral(1..x) g(u)/u**(p+1) du)) (Akra-Bazzi 1998, covers unequal splits and floor/ceiling perturbations)` |
| 404 | `8a52f89e` | `Rule` | `Akra-Bazzi Example Unequal Split` | `T(n) = T(n/2) + T(n/3) + n has p = 0.78788491 (root of (1/2)**p + (1/3)**p = 1, machine-checked), p < 1 so the integral term dominates and T(n) = Theta(n)` |
| 405 | `fcba82e6` | `Rule` | `Exact Solutions for Powers of Two` | `T(n) = 2*T(n/2) + n with T(1) = 0 gives T(2**k) = k*2**k (machine-checked for k <= 20); T(n) = 3*T(n/2) + n with T(1) = 1 gives T(2**k) = 3**(k+1) - 2**(k+1) (Karatsuba, machine-checked); T(n) = 7*T(n/2) + n**2 gives Theta(n**(log2 7)) = Theta(n**2.8074) (Strassen)` |
| 406 | `45c99c7e` | `Rule` | `Merge Sort Worst Case` | `W(n) = W(floor(n/2)) + W(ceil(n/2)) + n - 1 with W(1) = 0 has the closed form W(n) = n*ceil(log2 n) - 2**ceil(log2 n) + 1 (machine-checked for 2 <= n < 5000) and W(n) = n*log2(n) - theta(n)*n + 1 with theta(n) oscillating periodically in log2 n between 0.9139 and 1 (measured over 2 <= n <= 200000, equal to 1 at powers of two)` |
| 407 | `1f9137df` | `Rule` | `Simple Recurrences of Powers and Roots` | `T(n) = T(n-1) + n gives n(n+1)/2; T(n) = 2*T(n-1) + 1 with T(0) = 0 gives 2**n - 1; T(n) = T(sqrt(n)) + 1 gives log2 ln n + O(1); T(n) = 2*T(sqrt(n)) + ln n gives Theta(ln n * ln ln n) (substitute m = ln n)` |
| 408 | `df169e4c` | `Rule` | `Average-Case Quicksort Recurrence` | `C_n = n - 1 + (2/n)*sum_(k<n) C_k has the solution C_n = 2*(n+1)*H_n - 4n = 2n*ln n + (2*gamma - 4)*n + 2*ln n + 2*gamma + 1 + O(1/n) (verified in exact rationals for n < 60)` |
| 409 | `f11942ca` | `Rule` | `Quickselect Expected Comparisons` | `the expected number of comparisons of randomised Hoare selection of the median is 2*(1 + ln 2)*n + o(n) = 3.386*n (Knuth; standard result, not machine-checked here)` |
| 410 | `0977e893` | `Rule` | `Digit-Sum Recurrence and Fluctuation` | `S(n) = sum_(k<n) s_2(k) satisfies S(2**m) = m*2**(m-1) exactly (machine-checked for m <= 15) and S(n) = (n/2)*log2(n) + n*F(log2 n) with F continuous, periodic of period 1, nowhere differentiable (Trollope-Delange); the observed range of F(log2 n) is [-0.2076, 0] for 1 < n <= 3*10**5, equal to 0 at powers of two` |
| 411 | `2549cf05` | `Rule` | `Josephus Problem` | `the survivor of the elimination of every second person among n people (numbered 1..n) is J(n) = 2*(n - 2**floor(log2 n)) + 1 = 2n + 1 - 2**(floor(log2 n) + 1) (machine-checked for n < 500), a left rotation of the binary expansion of n` |
| 412 | `57bf9f52` | `Rule` | `Periodic Fluctuations in Asymptotics` | `recurrences with floor and ceiling at base b give Theta(n**c) with a periodic factor P(log_b n) (nonconstant continuous 1-periodic P), so a limit lim T(n)/n**c may fail to exist although T(n) = Theta(n**c); examples are the mergesort constant and the digit sum above` |
| 413 | `508741e2` | `Rule` | `Mellin-Perron Tools for Divide-and-Conquer` | `T(n) with a_n = a*a_(n/b) + f(n) has the Dirichlet series sum a_n*n**(-s) with poles on the vertical line Re(s) = log_b(a) spaced by 2*pi*i/ln b; the residues give the Fourier coefficients of the periodic fluctuation (Flajolet-Grabner-Kirschenhofer-Prodinger-Tichy)` |


#### P10.C02 Linear Recurrence Growth Constants (dominant root of the characteristic polynomial; ratio a_(n+1)/a_n tends to it for positive-coefficient recurrences)  (leaves 414..426, 13 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Named Linear Recurrences (limit of a_(n+1)/a_n, all machine-checked)** | |
| 414 | `d7d20342` | `Row` | `Fibonacci F_(n+1) = F_n + F_(n-1)` | `phi = (1 + sqrt(5))/2 = 1.6180339887` |
| 415 | `f492ad27` | `Row` | `Pell P_(n+1) = 2*P_n + P_(n-1)` | `1 + sqrt(2) = 2.4142135624` |
| 416 | `89dd2c47` | `Row` | `Jacobsthal J_(n+1) = J_n + 2*J_(n-1)` | `2, with J_n = (2**n - (-1)**n)/3 exactly` |
| 417 | `9a3ee816` | `Row` | `Tribonacci T_(n+1) = T_n + T_(n-1) + T_(n-2)` | `1.8392867552 (real root of x**3 = x**2 + x + 1)` |
| 418 | `9d45bf8b` | `Row` | `Tetranacci` | `1.9275619755 (real root of x**4 = x**3 + x**2 + x + 1)` |
| 419 | `d7003d93` | `Row` | `k-bonacci (sum of the previous k terms)` | `root r_k of x**(k+1) - 2*x**k + 1 = 0 other than 1; r_k -> 2 with 2 - r_k ~ 2**(-k) (machine-checked for k = 5, 10, 20: 0.03405, 9.81e-4, 9.54e-7)` |
| 420 | `3786061b` | `Row` | `Padovan and Perrin a_(n+1) = a_(n-1) + a_(n-2)` | `plastic number 1.3247179572 (real root of x**3 = x + 1)` |
| 421 | `691019cf` | `Row` | `Narayana cows a_(n+1) = a_n + a_(n-2)` | `1.4655712319 (real root of x**3 = x**2 + 1)` |
| | | | **Nonlinear and Holonomic Growth Constants** | |
| 422 | `c6584951` | `Row` | `Apery numbers b_n = sum_k binom(n, k)**2*binom(n+k, k)**2` | `b_n ~ c*(17 + 12*sqrt(2))**n*n**(-3/2) with c = (1 + sqrt(2))**2/(2**(9/4)*pi**(3/2)) = 0.22004 (Richardson-extrapolated to 6e-6 from n = 40, 80); 17 + 12*sqrt(2) = (1 + sqrt(2))**4 = 33.9706` |
| 423 | `240a8cdc` | `Row` | `Apery numbers for zeta(2): a_n = sum_k binom(n, k)**2*binom(n+k, k)` | `a_(n+1)/a_n = phi**5*(1 - 1/n + O(1/n**2)) with phi**5 = 11.0902, hence a_n ~ C*phi**(5n)/n (measured (a_(n+1)/(phi**5*a_n) - 1)*n = -0.9936 at n = 198)` |
| 424 | `49454405` | `Row` | `Apery approximations a_n/b_n to zeta(3)` | `the error is about 10**0.5*(17 + 12*sqrt(2))**(-2n) (measured error digits 14.80 at n = 5 and 30.09 at n = 10 against 2n*log10(33.9706) = 15.31 and 30.62), giving the irrationality measure argument` |
| 425 | `9bb3213c` | `Row` | `Central Delannoy numbers` | `(3 + 2*sqrt(2))**n = (1 + sqrt(2))**(2n) = 5.8284**n` |
| 426 | `ced23951` | `Row` | `Catalan numbers` | `4**n (with the polynomial factor n**(-3/2))` |


### Part P11 — PROBABILISTIC DISCRETE ASYMPTOTICS: LARGE DEVIATIONS, LOCAL LIMITS, OCCUPANCY AND RANDOM STRUCTURES  (leaves 427..462)


#### P11.C01 Large Deviations and Normal Approximation for Binomial Sums  (leaves 427..439, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 427 | `3e0681d3` | `Rule` | `Chernoff-Cramer Bound` | `P(Bin(n, p) >= n*a) <= exp(-n*D(a\|\|p)) for a > p with the Kullback-Leibler divergence D(a\|\|p) = a*ln(a/p) + (1-a)*ln((1-a)/(1-p)) (machine-checked for n = 1000, p = 0.3 and k = 350, 400, 500: the exact tails 3.7e-4, 1.1e-11, 6.1e-40 lie below the bounds 3.1e-3, 1.6e-10, 1.4e-38)` |
| 428 | `913aa9a8` | `Rule` | `Hoeffding Inequality` | `P(S_n - E S_n >= t) <= exp(-2*t**2/n) for a sum of n independent variables with values in [0, 1] (checked for the symmetric binomial n = 200, t = 10, 20, 30)` |
| 429 | `435e6dd0` | `Rule` | `Lattice Tail Asymptotics for the Binomial` | `for k > n*p, P(Bin(n, p) >= k) ~ P(Bin = k)/(1 - r) with r = p*(n - k)/((1 - p)*k) < 1 (geometric tail ratio); the relative error is O(1/(n*(1 - r)**2)) (6.8 percent, 1.7 percent and 0.4 percent for k = 350, 400, 500 at n = 1000, p = 0.3)` |
| 430 | `df671203` | `Rule` | `Bahadur-Rao Lattice Form` | `P(Bin(n, p) >= n*a) ~ exp(-n*D(a\|\|p))/(sqrt(2*pi*n*a*(1-a))*(1 - r)) with r = p*(1-a)/((1-p)*a) (the exact exponential rate of Cramer's theorem with the polynomial prefactor; checked to 7 percent at the same three points)` |
| 431 | `f81ef276` | `Rule` | `Cramer Theorem (rate function)` | `for i.i.d. variables with finite moment generating function, lim (1/n)*ln P(S_n >= n*a) = -I(a) with I(a) = sup_t (t*a - ln E e**(t*X)) for a above the mean; the binomial rate function is D(a\|\|p)` |
| 432 | `c28df0f3` | `Rule` | `Berry-Esseen Theorem` | `for i.i.d. summands with third absolute moment rho and variance sigma**2, sup_x abs(F_n(x) - Phi(x)) <= C*rho/(sigma**3*sqrt(n)) with C <= 0.4748 (Shevtsova); for Bin(100, 1/2) the actual distance is 0.0398 against the bound 0.0475` |
| 433 | `c93edfc4` | `Rule` | `Lattice Lower Bound for the Kolmogorov Distance` | `for integer-valued sums sup_x abs(F_n(x) - Phi(x)) >= (1/2)*max_k P(S_n = k) ~ 1/(2*sqrt(2*pi*n*p*q)) because the distribution function has jumps of that size (equality to 1e-15 for Bin(100, 1/2): both 0.039795), so the Berry-Esseen rate n**(-1/2) cannot be improved for lattice laws without continuity correction` |
| 434 | `fa497545` | `Rule` | `Local Limit Theorem (Gnedenko): if the summands are integer valued with span 1 then sup_k abs(sqrt(n)*sigma*P(S_n = k) - (1/sqrt(2*pi))*exp(-(k - n*mu)**2/(2*n*sigma**2)))` | `0; with finite third moment the rate is O(1/sqrt(n))` |
| 435 | `ff127bcb` | `Rule` | `Edgeworth-Type Correction` | `P(S_n = k) = (1/(sigma*sqrt(n)))*phi(x)*(1 + (gamma_1/(6*sqrt(n)))*(x**3 - 3*x) + O(1/n)) with x = (k - n*mu)/(sigma*sqrt(n)) and gamma_1 the skewness; for Bin(4000, 0.3) the correction factor is 0.929 at k = 1100 (x = -3.45) and 1.006 at k = 1260 (x = 2.07), matching the measured ratios 0.9286 and 1.0061 of the exact probability to the plain Gaussian` |
| 436 | `70b339ce` | `Rule` | `Poisson Approximation Rates` | `total variation distance between Bin(n, p) and Poisson(n*p) is at most min(1, 1/(n*p))*n*p**2 (Barbour-Hall; Le Cam gives n*p**2); for sums of independent indicators with probabilities p_i the Poisson law has error at most sum p_i**2` |
| 437 | `c3508839` | `Rule` | `Random Walk Return and Arcsine Law` | `the simple random walk satisfies P(S_(2n) = 0) = binom(2n, n)/4**n ~ 1/sqrt(pi*n); the last zero before time 2n occurs at 2k with probability u_(2k)*u_(2n-2k) ~ 1/(pi*sqrt(k*(n-k))) (arcsine law; machine-checked normalisation to 1e-12 and the asymptotic to 1 percent at n = 200, k = 100)` |
| 438 | `cc790192` | `Rule` | `Expected Absolute Position and Maximum` | `E abs(S_(2m)) = 2m*binom(2m, m)/4**m ~ sqrt(2n/pi) with n = 2m (exact, machine-checked for m <= 5) and the expected maximum satisfies E max_(k<=n) S_k = E abs(S_n) - P(S_n > 0) (reflection principle, verified at n = 400: 15.4677 against sqrt(2n/pi) = 15.9577)` |
| 439 | `db7f6d11` | `Rule` | `Markov Chain Convergence Rate: for an irreducible aperiodic finite chain the transition matrix satisfies P**n` | `1*pi (stationary distribution) with error O(n**(m-1)*abs(lambda_2)**n) where lambda_2 is the second largest eigenvalue in modulus and m the size of its largest Jordan block; for the two-state chain with switching probabilities a, b the exact error is (a/(a+b))*(1 - a - b)**n in the first entry (machine-checked at n = 30)` |


#### P11.C02 Occupancy, Collisions and Coupon Collection  (leaves 440..445, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 440 | `be58bf70` | `Rule` | `Coupon Collector Expectation` | `the number T of uniform draws needed to see all n coupons has E T = n*H_n = n*ln n + gamma*n + 1/2 + O(1/n) and variance sigma**2 = n**2*H_n^(2) - n*H_n ~ (pi**2/6)*n**2` |
| 441 | `dc268ee9` | `Rule` | `Coupon Collector Limit Law (Erdos-Renyi): P(T <= n*ln n + c*n)` | `exp(-exp(-c)) (Gumbel law) as n -> inf; exactly P(T <= t) = sum_j (-1)**j*binom(n, j)*(1 - j/n)**t (machine-checked in exact rationals for n = 100, t = 460: 0.3641 against exp(-1) = 0.3679)` |
| 442 | `ee118cb7` | `Rule` | `Birthday Problem Asymptotics` | `the expected number of draws until the first repeat among n equally likely values is 1 + Q(n) = sqrt(pi*n/2) + 2/3 + O(1/sqrt(n)); the probability of no repeat after k draws is exp(-k*(k-1)/(2n))*(1 + O(k**3/n**2)), so the median is about sqrt(2*n*ln 2) (23 draws for n = 365)` |
| 443 | `685f43fa` | `Rule` | `Empty Bins Expectation` | `when n balls are thrown into n bins the expected number of empty bins is n*(1 - 1/n)**n = n/e - 1/(2*e) + O(1/n) (exact formula, checked at n = 50)` |
| 444 | `f762d35d` | `Rule` | `Maximum Load` | `when n balls are thrown into n bins the expected maximum load is (1 + o(1))*ln n/ln ln n (Gonnet: Gamma**(-1)(n) up to constants), while the power of two choices reduces it to ln ln n/ln 2 + O(1) (Azar-Broder-Karlin-Upfal); standard results, not machine-checked here` |
| 445 | `406830e6` | `Rule` | `Longest Run of Heads` | `for n fair coin tosses the expected longest run is E L_n = log2(n) + gamma/ln 2 - 3/2 + r(n) + o(1) with a periodic term r(n) of very small size (below 1e-4; Schilling, Erdos-Renyi); machine-checked by dynamic programming: 7.3387 (n = 256) and 9.3342 (n = 1024) against 7.3327 and 9.3327` |


#### P11.C03 Random Permutations and Random Mappings  (leaves 446..451, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 446 | `424534b8` | `Rule` | `Records and Cycles in Random Permutations` | `the expected number of left-to-right maxima and of cycles are both H_n (exact; machine-checked for n = 6) with variance H_n - H_n^(2), asymptotically normal with mean ln n and variance ln n` |
| 447 | `6a2645c6` | `Rule` | `Fixed Points of Random Permutations: P(exactly k fixed points) = binom(n, k)*D_(n-k)/n!` | `e**(-1)/k! (Poisson(1) limit; the rencontres numbers D_n verified for n = 7, k = 0..3); the expected number of fixed points is 1 for every n` |
| 448 | `1d60cfdf` | `Rule` | `Golomb-Dickman Constant` | `the expected length of the longest cycle of a random permutation of n is lambda*n + O(1) with lambda = integral(0..inf) exp(-x - E_1(x)) dx = 0.6243299885 (machine-checked by exact dynamic programming: 0.6346 at n = 30 and 0.6295 at n = 60 for E L/n)` |
| 449 | `ebf8b079` | `Rule` | `Random Mapping Cyclic Nodes: for a uniformly random function f: {1..n}` | `{1..n} the expected number of cyclic nodes is Q(n) = sum_(k=1..n) n!/((n-k)!*n**k) ~ sqrt(pi*n/2) (machine-checked by exhaustive enumeration for n = 5), and the expected tail length and cycle length of the trajectory from a random start are both ~ sqrt(pi*n/8) (total rho length ~ sqrt(pi*n/2), the cost of Pollard rho collision search)` |
| 450 | `00a61518` | `Rule` | `Random Mapping Component Structure` | `the number of connected components has mean (1/2)*ln n + O(1) and the largest tree has size about 0.48*n (Kolchin; standard results, not machine-checked here)` |
| 451 | `498a2437` | `Rule` | `Expected Inversions and Descents` | `the number of inversions of a random permutation has mean n*(n-1)/4 and variance n*(n-1)*(2n+5)/72 (exact for n = 6 by enumeration) and the number of descents has mean (n-1)/2 and variance (n+1)/12 (both asymptotically normal)` |


#### P11.C04 Sums, Products and Special Constants of Discrete Limits  (leaves 452..462, 11 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Products** | |
| 452 | `b30ad936` | `Row` | `prod_(k=1..n) (1 + 1/k)**k` | `(n+1)**n/n! ~ e**(n+1)/sqrt(2*pi*n) (machine-checked: ln product = n*ln(n+1) - ln n!)` |
| 453 | `be883ff7` | `Row` | `prod_(k=1..n) (1 + 1/k**2)` | `-> sinh(pi)/pi = 3.6760779 (error ~ 1/n)` |
| 454 | `cf18f08c` | `Row` | `prod_(k=1..n) (1 - 1/(k+1)**2)` | `(n + 2)/(2*(n + 1)) exactly (telescoping), -> 1/2` |
| 455 | `bdd2a130` | `Row` | `prod_(k=1..n) (1 - 1/(4*k**2))` | `(2n-1)!!*(2n+1)!!/((2n)!!)**2 -> 2/pi (Wallis), equal to (2/pi)*(1 + 1/(4n) + O(1/n**2))` |
| 456 | `d80a7710` | `Row` | `prod_(k=1..n) k**(1/k)` | `exp(ln(n)**2/2 + gamma_1 + ln(n)/(2n) - ...) with the Stieltjes constant gamma_1 = -0.0728158455 (machine-checked at n = 10**5: sum ln(k)/k = ln(n)**2/2 + gamma_1 + ln(n)/(2n) + O(1/n))` |
| | | | **Constants From Sums and Limits** | |
| 457 | `5724c6bc` | `Row` | `gamma = lim (H_n - ln n)` | `0.5772156649015329 (approached from above with error 1/(2n))` |
| 458 | `5c4e8301` | `Row` | `M = lim (sum_(p<=n) 1/p - ln ln n)` | `0.2614972128476428 (Meissel-Mertens)` |
| 459 | `7332f61e` | `Row` | `A = lim of hyperfactorial ratio` | `1.2824271291006226 (Glaisher-Kinkelin)` |
| 460 | `54fcdb4a` | `Row` | `e = lim (1 + 1/n)**n` | `2.718281828...; (1 + 1/n)**n = e*(1 - 1/(2n) + 11/(24*n**2) - ...)` |
| 461 | `fb3cf1f7` | `Row` | `P(2) = sum_p 1/p**2` | `0.4522474200410654 (prime zeta function, machine-checked to 1e-6 on primes below 2*10**6)` |
| 462 | `1cce4a84` | `Row` | `prod_p (1 - 1/p**2)` | `6/pi**2 = 0.6079271019 = 1/zeta(2)` |


### Part P12 — ORDER RELATIONS BETWEEN STANDARD SEQUENCES, EXTREME ORDERS AND AVERAGE ORDERS  (leaves 463..545)


#### P12.C01 Order Relations Between Standard Sequences (n -> inf, constants fixed; each row is a proved comparison)  (leaves 463..494, 32 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Polynomial, Logarithmic and Exponential Scales** | |
| 463 | `5a56a869` | `Row` | `ln n versus n**eps` | `ln n = o(n**eps) for every eps > 0 (indeed ln n <= n**eps/(e*eps)); the scale chain ln n << n**eps << n**a for 0 < eps < a` |
| 464 | `9984c7d6` | `Row` | `n**a versus n**b` | `n**a = o(n**b) for a < b; n**a = Theta(n**b) iff a = b` |
| 465 | `cee97de5` | `Row` | `n**k versus c**n` | `n**k = o(c**n) for every k and every c > 1` |
| 466 | `6cedffc0` | `Row` | `c**n versus d**n` | `c**n = o(d**n) for 1 < c < d` |
| 467 | `46d19550` | `Row` | `c**(n+1) versus c**n` | `Theta but not equivalent: the ratio is c` |
| 468 | `1c38739c` | `Row` | `n**(ln n)` | `n**k = o(n**(ln n)) for every k and n**(ln n) = o(c**n) for every c > 1` |
| 469 | `d62d18b4` | `Row` | `ln(n**2 + 1)` | `~ 2*ln n` |
| 470 | `164902f9` | `Row` | `sqrt(n**2 + n) and sqrt(n**2 + n) - n` | `sqrt(n**2 + n) ~ n while sqrt(n**2 + n) - n -> 1/2 (equivalent but not asymptotically equal)` |
| 471 | `d2f3c785` | `Row` | `ln(n + 1) - ln n` | `~ 1/n` |
| 472 | `60f2b90c` | `Row` | `n**(1/n) - 1` | `~ ln(n)/n` |
| | | | **Exponential Limits With Corrections** | |
| 473 | `d1635ae0` | `Row` | `(1 + 1/n)**n` | `-> e with (1 + 1/n)**n = e*(1 - 1/(2n) + 11/(24*n**2) - 7/(16*n**3) + ...)` |
| 474 | `2e0013ca` | `Row` | `(1 + 1/n)**(n**2)*e**(-n)` | `-> e**(-1/2) (from ln = n**2*ln(1 + 1/n) = n - 1/2 + 1/(3n) - ...)` |
| 475 | `bdf742dc` | `Row` | `(1 - 1/n)**(n**2)*e**n` | `-> e**(-1/2) (from ln = -n - 1/2 - 1/(3n) - ...)` |
| 476 | `ca72eff9` | `Row` | `(n + 1)**n/n**n` | `-> e` |
| 477 | `809f661b` | `Row` | `(1 + x/n)**n` | `-> e**x for every real x with (1 + x/n)**n = e**x*(1 - x**2/(2n) + ...)` |
| | | | **Factorials, Binomials and Combinatorial Sequences** | |
| 478 | `4103fa6e` | `Row` | `n! versus n**n and (n/e)**n` | `n! = o(n**n); (n/e)**n = o(n!) (ratio ~ 1/sqrt(2*pi*n)); sqrt(2*pi*n)*(n/e)**n ~ n!` |
| 479 | `38816636` | `Row` | `(n!)**(1/n)` | `~ n/e` |
| 480 | `6dc9af46` | `Row` | `ln n!` | `~ n*ln n; ln n!/n - ln n -> -1` |
| 481 | `7ae732b0` | `Row` | `n! versus c**(n**2) and c**n` | `c**n = o(n!) and n! = o(c**(n**2)) for every c > 1` |
| 482 | `0b7e33b1` | `Row` | `2**(2**n) versus n!` | `n! = o(2**(2**n))` |
| 483 | `5e74f1e7` | `Row` | `binom(n, floor(n/2))` | `~ 2**n*sqrt(2/(pi*n)) = Theta(2**n/sqrt(n))` |
| 484 | `4532bf2b` | `Row` | `binom(2n, n)` | `~ 4**n/sqrt(pi*n)` |
| 485 | `6ccc5724` | `Row` | `binom(n, k) for fixed k` | `~ n**k/k!` |
| 486 | `7feae30a` | `Row` | `Fibonacci F_n` | `~ phi**n/sqrt(5) and F_n = o(2**n)` |
| 487 | `7fc8daa3` | `Row` | `Catalan C_n` | `Theta(4**n*n**(-3/2))` |
| 488 | `3b28ad20` | `Row` | `Partition function p(n)` | `exp(pi*sqrt(2n/3))/(4*n*sqrt(3)); n**k = o(p(n)) and p(n) = o(c**n) for every k and every c > 1` |
| 489 | `282848ac` | `Row` | `Bell number B_n` | `B_n = o(n!) and c**n = o(B_n) for every c; ln B_n ~ n*ln n` |
| 490 | `409cd70f` | `Row` | `number of labelled graphs 2**binom(n, 2)` | `2**(n**2/2 - n/2) = exp(Theta(n**2))` |
| 491 | `40bba54c` | `Row` | `unlabelled graphs g_n` | `~ 2**binom(n, 2)/n! (Polya-Redfield; nearly all graphs have trivial automorphism group); standard result, not machine-checked here` |
| | | | **Number-Theoretic Orders** | |
| 492 | `f1bb50fa` | `Row` | `pi(n), p_n` | `pi(n) ~ n/ln n and p_n ~ n*ln n` |
| 493 | `0d51212b` | `Row` | `lcm(1, ..., n)` | `= exp(n*(1 + o(1))) = exp(psi(n))` |
| 494 | `8033a657` | `Row` | `primorial p#` | `= exp(p*(1 + o(1))) = exp(theta(p))` |


#### P12.C02 Extreme Orders of Arithmetic Functions  (leaves 495..500, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 495 | `2e070945` | `Rule` | `Gronwall Theorem for sigma` | `limsup_(n->inf) sigma(n)/(n*ln ln n) = e**gamma = 1.7810724180; the limsup is attained along the sequence of highly composite (superabundant) numbers; sigma(n)/n is unbounded` |
| 496 | `125889d7` | `Rule` | `Extreme Order of phi` | `liminf phi(n)*ln ln n/n = e**(-gamma) = 0.5614594836, so phi(n)/n falls to about e**(-gamma)/ln ln n infinitely often, and phi(n) >= n/(e**gamma*ln ln n + 2.50637/ln ln n) for n >= 3 (Rosser-Schoenfeld, checked for n <= 2*10**6)` |
| 497 | `76b21728` | `Rule` | `Extreme Order of d` | `limsup ln d(n)*ln ln n/ln n = ln 2 (Wigert), so d(n) = n**(o(1)) but d(n) is not O((ln n)**k) for any k; liminf d(n) = 2 along primes` |
| 498 | `def32a5f` | `Rule` | `Extreme Order of omega` | `limsup omega(n)*ln ln n/ln n = 1 (attained at primorials), while the normal order of omega(n) is ln ln n` |
| 499 | `a5449cc5` | `Rule` | `Prime Gaps` | `limsup (p_(n+1) - p_n)/ln p_n = inf (Westzynthius 1931, improved by Erdos and Rankin), liminf (p_(n+1) - p_n) <= 246 (Maynard-Tao and Polymath8b), while the average gap is ln p_n; standard results, not machine-checked here` |
| 500 | `b5e25402` | `Rule` | `Order of Chebyshev Functions` | `theta(x) = x + O(x*exp(-c*sqrt(ln x))) and psi(x) = x + O(x*exp(-c*sqrt(ln x))); Littlewood (1914): psi(x) - x = Omega_+-(sqrt(x)*ln ln ln x) and pi(x) - li(x) = Omega_+-(sqrt(x)*ln ln ln x/ln x), so pi(x) - li(x) changes sign infinitely often (the first sign change is known to occur below about 1.4*10**316, and none is known below about 10**19)` |


#### P12.C03 Average Orders and Counting Functions of Arithmetic Sets  (leaves 501..513, 13 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Sums of Multiplicative Functions** | |
| 501 | `77de8fae` | `Row` | `sum_(n<=x) 2**omega(n) (number of squarefree divisors)` | `~ (6/pi**2)*x*ln x (ratio 1.089 at x = 2*10**6, error term O(x))` |
| 502 | `2c833eac` | `Row` | `sum_(n<=x) n/phi(n)` | `~ (zeta(2)*zeta(3)/zeta(6))*x = 1.9435964368*x (machine-checked at x = 2*10**6 to 0.1 percent)` |
| 503 | `e866ff0f` | `Row` | `sum_(p<=x) p` | `~ x**2/(2*ln x) ~ li(x**2) (ratio to li(x**2) is 0.99963 at x = 2*10**6, machine-checked)` |
| | | | **Counting Integers With Prescribed Structure** | |
| 504 | `9b8d2161` | `Row` | `k-free numbers up to x` | `~ x/zeta(k) for k >= 2; squarefree 6/pi**2 = 0.6079, cube-free 1/zeta(3) = 0.8319 (machine-checked to 0.1 percent at x = 2*10**6)` |
| 505 | `e0e603ad` | `Row` | `squarefull numbers up to x` | `(zeta(3/2)/zeta(3))*sqrt(x) + (zeta(2/3)/zeta(2))*x**(1/3) + o(x**(1/6)) with zeta(3/2)/zeta(3) = 2.1732 and zeta(2/3)/zeta(2) = -1.4880 (Bateman-Grosswald; machine-checked: 2888 against 2886 + O(3) at x = 2*10**6)` |
| 506 | `d5410d4b` | `Row` | `perfect powers up to x (exponent >= 2, excluding 1)` | `sum_(k>=2) -mu(k)*(floor(x**(1/k)) - 1) = sqrt(x) + x**(1/3) + x**(1/5) - x**(1/6) + ... (machine-checked against brute force at x = 10**5: 366)` |
| 507 | `8df9997b` | `Row` | `coprime pairs (a, b) with a, b <= x` | `~ 6*x**2/pi**2 (machine-checked to 0.2 percent at x = 2000)` |
| 508 | `2a7c3d1e` | `Row` | `integers with k distinct prime factors` | `~ x*(ln ln x)**(k-1)/((k-1)!*ln x) for fixed k (Landau)` |
| 509 | `91f01400` | `Row` | `integers free of prime factors below y (rough numbers)` | `~ x*prod_(p<y) (1 - 1/p) ~ x*e**(-gamma)/ln y for y small relative to x (fundamental lemma of sieve theory); Buchstab function for y = x**(1/u)` |
| 510 | `46812892` | `Row` | `prime values of a quadratic polynomial` | `conjecturally ~ C*x/ln x (Bateman-Horn); no polynomial of degree >= 2 is known to take infinitely many prime values` |
| | | | **Reciprocal Sums and Densities** | |
| 511 | `af063a85` | `Row` | `density of integers with gcd(n, m) = 1` | `phi(m)/m` |
| 512 | `a7c8eda8` | `Row` | `sum_(n<=x, n squarefree) 1/n` | `~ (6/pi**2)*ln x` |
| 513 | `8d9d6bc1` | `Row` | `sum_(n<=x) mu(n)**2/n` | `(6/pi**2)*(ln x + gamma - 2*zeta'(2)/zeta(2)) + O(x**(-1/2))` |


#### P12.C04 Bounds and Inequalities for Discrete Quantities (all machine-checked in the stated ranges)  (leaves 514..521, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 514 | `22a546c9` | `Rule` | `Factorial Bounds` | `e*(n/e)**n <= n! <= e*n*(n/e)**n and sqrt(2*pi*n)*(n/e)**n <= n! <= e*sqrt(n)*(n/e)**n for every n >= 1 (checked for n < 200); the equivalent bounds on ln n! are n*ln n - n + 1 <= ln n! <= n*ln n - n + 1 + ln n` |
| 515 | `d2f2553e` | `Rule` | `Harmonic Number Bounds` | `ln(n + 1) < H_n <= 1 + ln n for n >= 1 (strict for n >= 2) and 1/(2n + 2) < H_n - ln n - gamma < 1/(2n) (checked for n < 200); the sequence H_n - ln n decreases to gamma` |
| 516 | `835463fa` | `Rule` | `Central Binomial Bounds` | `4**n/(2*sqrt(n)) <= binom(2n, n) <= 4**n/sqrt(3n + 1) and 4**n/sqrt(pi*(n + 1/2)) < binom(2n, n) < 4**n/sqrt(pi*(n + 1/4)) (Wallis-type, checked for n < 300); binom(2n, n) >= 4**n/(2n + 1)` |
| 517 | `c861d5ee` | `Rule` | `Middle Binomial Lower Bound` | `binom(n, floor(n/2)) >= 2**n/(n + 1) (the largest of n + 1 terms summing to 2**n) and binom(n, k) <= n**k/k!` |
| 518 | `a5131a23` | `Rule` | `Exponential Inequalities` | `(1 + 1/n)**n < e < (1 + 1/n)**(n+1) (checked for n < 200), 1 + x <= e**x for all real x, and n**n/n! <= e**n (from e**n = sum n**k/k!)` |
| 519 | `74a68d0e` | `Rule` | `Basel-Type Partial Sum Bounds` | `sum_(k<=n) 1/k**2 <= 2 - 1/n and sum_(k<=n) 1/sqrt(k) >= 2*(sqrt(n + 1) - 1); the tail sum_(k>n) 1/k**2 lies between 1/(n + 1) and 1/n` |
| 520 | `10e0ee4f` | `Rule` | `Mean Inequalities` | `for positive a_k the arithmetic, geometric and harmonic means satisfy H <= G <= A and the power means M_p increase in p, so the limits of the three Cesaro-type means coincide for a convergent positive sequence with a positive limit` |
| 521 | `c64a3b84` | `Rule` | `Bernoulli Inequality` | `(1 + x)**n >= 1 + n*x for x >= -1 and integer n >= 0; combined with the AM-GM inequality it proves the monotonicity of (1 + 1/n)**n and (1 + 1/n)**(n+1)` |


#### P12.C05 Continued Fractions, Euclid and Diophantine Limits  (leaves 522..530, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 522 | `d0a61e06` | `Rule` | `Convergents and Error Bound` | `for the continued fraction [a_0; a_1, a_2, ...] the convergents satisfy p_n = a_n*p_(n-1) + p_(n-2), q_n = a_n*q_(n-1) + q_(n-2) and abs(x - p_n/q_n) < 1/(q_n*q_(n+1)) < 1/q_n**2 (machine-checked for the first ten convergents of pi, whose expansion is [3; 7, 15, 1, 292, 1, 1, 1, 2, 1, 3, 1, ...])` |
| 523 | `9b20eb83` | `Rule` | `Best Approximation Property` | `each convergent is a best rational approximation of the second kind (abs(q*x - p) is minimal among denominators at most q_n), and every rational p/q with abs(x - p/q) < 1/(2*q**2) is a convergent (Lagrange, Legendre)` |
| 524 | `1e4f8896` | `Rule` | `Hurwitz Theorem` | `every irrational x has infinitely many p/q with abs(x - p/q) < 1/(sqrt(5)*q**2) and the constant sqrt(5) cannot be improved (the golden ratio phi has abs(phi - F_(n+1)/F_n) ~ 1/(sqrt(5)*F_n**2), machine-checked at n = 20)` |
| 525 | `c0eef21d` | `Rule` | `Khinchin Constant` | `for almost every real x the geometric mean (a_1*...*a_n)**(1/n) of the partial quotients tends to K = 2.6854520010 (the first 449 partial quotients of pi give 2.636)` |
| 526 | `8308d80c` | `Rule` | `Levy Constant: for almost every real x, q_n**(1/n)` | `exp(pi**2/(12*ln 2)) = 3.2758229187, equivalently ln(q_n)/n -> pi**2/(12*ln 2) = 1.1865691 (the first 449 convergents of pi give 3.232)` |
| 527 | `67f4f0cb` | `Rule` | `Gauss-Kuzmin Distribution: the Gauss map x` | `frac(1/x) has the invariant density 1/((1 + x)*ln 2) and for almost every x the frequency of the partial quotient k tends to log2(1 + 1/(k*(k + 2))), for example 0.4150 for k = 1, 0.1699 for k = 2 and 0.0931 for k = 3 (the first 449 quotients of pi give 0.439, 0.154, 0.085)` |
| 528 | `1b80f5a5` | `Rule` | `Euclid Algorithm Worst Case (Lame)` | `if the Euclid algorithm on a > b >= 1 takes n division steps then a >= F_(n+2) and b >= F_(n+1), so the number of steps is at most about log_phi(b) (machine-checked: the pair (F_(k+2), F_(k+1)) takes exactly k steps for 1 <= k < 35); the worst case needs about 4.785*log10(b) steps` |
| 529 | `bc79eaad` | `Rule` | `Euclid Algorithm Average Case` | `for prime n the average over 1 <= m < n of the number of division steps in gcd(n, m) is (12*ln 2/pi**2)*ln n + C - 1 with C = 1.4670780794 (Porter's constant; counting conventions shift the additive constant by one) when every modulo operation is counted; machine-checked: the measured averages 7.633 (n = 4999) and 8.817 (n = 20011) match 0.8428*ln n + 0.467, where 0.8428 = 12*ln 2/pi**2` |
| 530 | `cb3b8e15` | `Rule` | `Quadratic Irrationals and Periodic Expansions` | `x is a quadratic irrational iff its continued fraction is eventually periodic (Lagrange), and then the partial quotients are bounded so q_n grows geometrically (golden ratio [1; 1, 1, ...] with q_n = F_n); the continued fraction of e is [2; 1, 2, 1, 1, 4, 1, 1, 6, ...] with partial quotients growing linearly` |


#### P12.C06 Special Functions of Integer Index (asymptotics as the index n -> inf)  (leaves 531..540, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 531 | `8ce64940` | `Rule` | `Legendre Polynomials Oscillatory Region (Laplace-Heine)` | `P_n(cos(theta)) = sqrt(2/(pi*n*sin(theta)))*cos((n + 1/2)*theta - pi/4) + O(n**(-3/2)) uniformly for theta in [eps, pi - eps] (machine-checked: absolute error below 2/n at theta = 1, n = 200, 2000)` |
| 532 | `42f72a0f` | `Rule` | `Legendre Polynomials Outside the Interval` | `for real x > 1, P_n(x) ~ (x + sqrt(x**2 - 1))**(n + 1/2)/(sqrt(2*pi*n)*(x**2 - 1)**(1/4)) (machine-checked to 1 percent at x = 1.5, n = 200)` |
| 533 | `54d1db93` | `Rule` | `Chebyshev Polynomials` | `T_n(cos(theta)) = cos(n*theta) exactly and T_n(x) = cosh(n*arccosh x) ~ (x + sqrt(x**2 - 1))**n/2 for x > 1` |
| 534 | `f37ec6e7` | `Rule` | `Hermite Polynomials at Fixed x` | `e**(-x**2/2)*H_n(x) = (2**n/sqrt(pi))*Gamma((n + 1)/2)*(cos(x*sqrt(2n) - n*pi/2) + O(n**(-1/2))) (Szego 8.22.8; machine-checked at x = 0.5, n = 200, 400 to within 5 percent of the amplitude)` |
| 535 | `7ac6fae2` | `Rule` | `Laguerre Polynomials at Fixed x > 0` | `L_n(x) = (e**(x/2)/(sqrt(pi)*(n*x)**(1/4)))*cos(2*sqrt(n*x) - pi/4) + O(n**(-3/4)) (Fejer-Perron; machine-checked at x = 1, n = 400, 1600 to within 10 percent of the amplitude)` |
| 536 | `b48f39b4` | `Rule` | `Bessel Functions of Large Order at Fixed Argument: J_n(x) ~ (x/2)**n/n! as n` | `inf with relative error (x/2)**2/(n + 1) (machine-checked at x = 2, n = 10, 30), and I_n(x) ~ (x/2)**n/n! similarly` |
| 537 | `c035102b` | `Rule` | `Bernoulli Polynomials of High Degree` | `B_(2n)(x) = (-1)**(n+1)*2*(2n)!*cos(2*pi*x)/(2*pi)**(2n)*(1 + O(2**(-2n))) for fixed 0 <= x <= 1 (leading Fourier term; machine-checked at x = 1/3, n = 10, 15 to 1e-8 relative)` |
| 538 | `a0e3856f` | `Rule` | `Binomial Series Coefficients` | `binom(alpha, n) ~ (-1)**n*n**(-alpha-1)/Gamma(-alpha) for fixed alpha not a nonnegative integer (the coefficients of (1 + z)**alpha; machine-checked for alpha = 1/2, n = 2000)` |
| 539 | `93bcaa01` | `Rule` | `Hypergeometric Terms` | `t_n = (a)_n*(b)_n/((c)_n*n!) ~ Gamma(c)/(Gamma(a)*Gamma(b))*n**(a + b - c - 1) (machine-checked for a = 1/2, b = 3/2, c = 5/2 at n = 1000, 10**5); hence 2F1(a, b; c; 1) converges iff Re(c - a - b) > 0 and the tail after N terms is O(N**(a + b - c))` |
| 540 | `504be36e` | `Rule` | `Gamma Ratios at Integer Shifts` | `Gamma(n + 1/2)/Gamma(n) ~ sqrt(n)*(1 - 1/(8n) + ...) and Gamma(n + a)/Gamma(n) ~ n**a, so ratios of Gamma values at shifted integers reduce to the Gamma ratio expansion of the Stirling chapter` |


#### P12.C07 Finite Field and Matrix Counting Limits  (leaves 541..545, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 541 | `00fa0b85` | `Rule` | `Invertible Matrices Over Finite Fields` | `order(GL_n(F_q))/q**(n**2) = prod_(i=1..n) (1 - q**(-i)) decreases to prod_(i>=1) (1 - q**(-i)): for q = 2 the limit is 0.2887880951 (machine-checked, so the probability that a random binary square matrix is singular tends to 0.7112119049) and for q = 3 it is 0.5601260779` |
| 542 | `0071b82b` | `Rule` | `Gaussian Binomial Coefficients: for q > 1 fixed and fixed k, [n choose k]_q ~ q**(k*(n - k))/prod_(i=1..k) (1 - q**(-i)) as n` | `inf, relative error O(q**(-n)) (machine-checked for q = 2, n = 40, k = 5 to 1e-9); the number of k-dimensional subspaces of F_q**n is [n choose k]_q` |
| 543 | `fe233180` | `Rule` | `Irreducible Polynomials Over F_q` | `the number of monic irreducible polynomials of degree n is (1/n)*sum_(d divides n) mu(d)*q**(n/d) ~ q**n/n (machine-checked: 2, 1, 2, 3, 6, 9, 18, 30 for q = 2, n = 1..8), the finite-field prime number theorem` |
| 544 | `dbd9ead5` | `Rule` | `Squarefree Polynomials Over F_q` | `the number of monic squarefree polynomials of degree n >= 2 is q**n - q**(n-1) (machine-checked for q = 2, n = 6: 32), so the density is 1 - 1/q` |
| 545 | `c7c7ebd5` | `Rule` | `Number of Primitive Polynomials` | `the number of monic primitive polynomials of degree n over F_q is phi(q**n - 1)/n (phi the Euler function), so the proportion of primitive polynomials among the irreducible ones of degree n is phi(q**n - 1)/(q**n - 1), at least about e**(-gamma)/ln(n*ln q) by the extreme order of phi` |


### Part P13 — RAPIDLY AND SLOWLY CONVERGENT SEQUENCES FOR CONSTANTS, COUNTING LIMITS OF LATTICE MODELS AND RIEMANN SUMS  (leaves 546..577)


#### P13.C01 Convergence Rates of Classical Sequences for Constants (digits measured in exact Decimal arithmetic)  (leaves 546..559, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 546 | `9245ec94` | `Rule` | `Heron-Newton Iteration for sqrt(2)` | `x_(n+1) = (x_n + 2/x_n)/2 has e_(n+1) = e_n**2/(2*x_n) (quadratic) and from x_0 = 1 the correct digits are 1.1, 2.6, 5.7, 11.8, 24.0, 48.5, 97.5, 195.5, roughly doubling each step (machine-checked)` |
| 547 | `08ba2da4` | `Rule` | `Arithmetic-Geometric Mean` | `a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n) converges quadratically (the gap a_n - b_n has 1.7, 4.5, 9.9, 20.8, 42.7, 86.3, 173.7 digits for a_0 = 1, b_0 = sqrt(2)); AGM(1, sqrt(2)) = 1.1981402347355922 and Gauss constant 1/AGM(1, sqrt(2)) = 0.8346268416740731 (machine-checked)` |
| 548 | `6e8221d8` | `Rule` | `Gauss-Legendre (Brent-Salamin) Algorithm for pi` | `a_0 = 1, b_0 = 1/sqrt(2), t_0 = 1/4, p_0 = 1, then a, b by AGM, t = t - p*(a - a_new)**2, p = 2p, pi ~ (a + b)**2/(4t); the correct digits after 1..6 steps are 3.0, 8.1, 18.7, 40.3, 83.6, 170.6 (quadratic: doubling)` |
| 549 | `7325cd98` | `Rule` | `Borwein Quartic Algorithm for pi: y_0 = sqrt(2) - 1, a_0 = 6 - 4*sqrt(2), y_(k+1) = (1 - (1 - y_k**4)**(1/4))/(1 + (1 - y_k**4)**(1/4)), a_(k+1) = a_k*(1 + y_(k+1))**4 - 2**(2k+3)*y_(k+1)*(1 + y_(k+1) + y_(k+1)**2); 1/a_k` | `pi with correct digits 8.1, 40.3, 170.6 after 1, 2, 3 steps (quartic: quadruples; machine-checked)` |
| 550 | `a0f22ba6` | `Rule` | `Chudnovsky Series` | `1/pi = 12*sum_(k>=0) (-1)**k*(6k)!*(13591409 + 545140134*k)/((3k)!*(k!)**3*640320**(3k + 3/2)) gives 14.18 digits per term (measured 13.2, 27.5, 41.8, 56.0, 70.2 digits after 1..5 terms; linear convergence with error ratio about 10**(-14.18))` |
| 551 | `94aa10cb` | `Rule` | `Ramanujan Series for 1/pi` | `1/pi = (2*sqrt(2)/9801)*sum_(k>=0) (4k)!*(1103 + 26390*k)/((k!)**4*396**(4k)) gives about 8 digits per term (measured 7.1, 15.2, 23.2, 31.3 digits after 1..4 terms)` |
| 552 | `fda5da38` | `Rule` | `Machin-Type Formula` | `pi/4 = 4*arctan(1/5) - arctan(1/239) converges linearly at 1.40 digits per term of the arctan(1/5) series (ratio 1/25) and 4.76 digits per term for arctan(1/239); the sum of both series needs about 0.7 terms per digit` |
| 553 | `617a4a4d` | `Rule` | `Archimedes Polygon Sequence` | `the perimeter of the inscribed regular 6*2**k-gon of the unit circle has error ratio 4 per doubling, i.e. 0.602 digits per doubling (measured 1.45, 2.05, 2.65, ... , 7.47 digits for k = 1..11); the error expansion in h = 1/(6*2**k) has only even powers, so Richardson extrapolation with factors 4**m removes them (the Romberg-type gain)` |
| 554 | `6a625e13` | `Rule` | `Leibniz Series Error` | `pi/4 - sum_(k<n) (-1)**k/(2k + 1) = (-1)**n/(4n) + O(n**(-3)) (machine-checked: 4n times the error is 0.9999999975 at n = 10**4), so 10**4 terms give only 4 digits; the Euler-Maclaurin form of the tail explains the odd powers 1/n, 1/n**3` |
| 555 | `2338d59a` | `Rule` | `Wallis Product Error` | `the partial product prod_(k<=n) 4k**2/(4k**2 - 1) = (pi/2)*(1 - 1/(4n) + O(1/n**2)) (machine-checked at n = 5000: (pi/2)/product = 1.0000499963 against 1 + 1/(4n) = 1.00005)` |
| 556 | `be6c5a1a` | `Rule` | `Fixed-Point Sequence x = cos(x)` | `x_(n+1) = cos(x_n) converges linearly to 0.7390851332 with asymptotic ratio abs(sin(0.7390851332)) = 0.6736120292 (measured 0.6736120292 after 60 iterations), about 0.172 digits per step; Steffensen acceleration gives quadratic convergence` |
| 557 | `8e866d3e` | `Rule` | `Sylvester Sequence: a_0 = 2, a_(n+1) = a_n**2 - a_n + 1 gives 2, 3, 7, 43, 1807, ...; sum_(k<=N) 1/a_k = 1 - 1/(a_(N+1) - 1) exactly (machine-checked), a_n = round(c**(2**(n+1))) with c = 1.2640847353 (ln a_n/2**(n+1)` | `0.2343483309, doubly exponential growth)` |
| 558 | `aa7e1af7` | `Rule` | `Reciprocal Fibonacci Constant` | `sum_(k>=1) 1/F_k = 3.3598856662431775 (the series converges geometrically at 0.209 digits per term with ratio 1/phi; machine-checked to 1e-12)` |
| 559 | `559e7b31` | `Rule` | `Terms Needed by Series Rate Class` | `the series sum 1/n**2 converges like 1/N, sum 1/n**s like N**(1-s), sum e**(-n) like e**(-N) and sum 1/n! like 1/N!, so the number of terms for d digits is about 10**d, 10**(d/(s-1)), 2.3*d and (from Stirling) about d*ln(10)/ln(d) respectively` |


#### P13.C02 Constants Defined by Discrete Limits and Sums (all machine-checked numerically)  (leaves 560..570, 11 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Sum and Product Constants** | |
| 560 | `ca359107` | `Row` | `lim (sum_(k=2..n) 1/(k ln k) - ln ln n)` | `0.7946786453 (Bertrand-type constant; checked to 1e-8 at n = 3*10**6)` |
| 561 | `97957950` | `Row` | `sum_(k>=2) 1/(k (ln k)**2)` | `2.1097428012 (convergent with tail 1/ln n; checked to 1e-3 with the tail correction)` |
| 562 | `8ee45ad0` | `Row` | `sum_(k>=1) 1/F_k (reciprocal Fibonacci)` | `3.3598856662431775` |
| 563 | `1f7d9d8f` | `Row` | `prod_p (1 - 1/(p*(p-1))) (Artin constant)` | `0.3739558136; the density of primes p with 2 as a primitive root is conjecturally this constant (measured 0.3732 for p < 3*10**5; proven under the generalised Riemann hypothesis)` |
| 564 | `43397384` | `Row` | `prod_(p>=3) (1 - 1/(p - 1)**2) (twin prime constant C_2)` | `0.6601618158; the Hardy-Littlewood count of twin primes is 2*C_2*integral dt/(ln t)**2` |
| 565 | `958660ff` | `Row` | `prod_(k>=1) (1 - 2**(-k))` | `0.2887880951 (probability that a random large binary matrix is invertible)` |
| 566 | `eac0d1f1` | `Row` | `gamma_1 = lim (sum_(k<=n) ln k/k - (ln n)**2/2)` | `-0.0728158455 (Stieltjes constant)` |
| | | | **Counting Limits of Lattice Models** | |
| 567 | `2d4465c4` | `Row` | `Alternating sign matrices A_n = prod_(k=0..n-1) (3k+1)!/(n+k)!` | `1, 2, 7, 42, 429, 7436, 218348, ... (machine-checked); ln(A_n)/n**2 -> ln(3*sqrt(3)/4) = 0.26162 (measured 0.2599 at n = 20, 0.2611 at n = 40)` |
| 568 | `762e5f79` | `Row` | `Domino tilings of the m x m square (Kasteleyn)` | `T(m, m) = prod_(j=1..m/2) prod_(k=1..m/2) (4*cos(pi*j/(m+1))**2 + 4*cos(pi*k/(m+1))**2) for even m, T(8, 8) = 12988816 (machine-checked) and ln T(m, m)/m**2 -> G/pi = 0.29156 with G = 0.9159655942 Catalan's constant (0.2769, 0.2842, 0.2878 at m = 20, 40, 80, error halving with m)` |
| 569 | `829b4af4` | `Row` | `Spanning trees of the m x m grid` | `tau = (1/m**2)*prod over nonzero eigenvalues of the Laplacian; ln tau/m**2 -> 4*G/pi = 1.16624 (measured 1.0759, 1.1214, 1.1440 at m = 20, 40, 80, error halving with m); the same constant governs the dimer entropy` |
| 570 | `62359240` | `Row` | `Temperley correspondence` | `spanning trees of an m x m grid correspond to domino tilings of a (2m+1) x (2m+1) square with one corner removed, so the exponent 4*G/pi per tree site is four times the dimer entropy G/pi per site because the tiling square has four times the area` |


#### P13.C03 Riemann Sums as Discrete Limits (rate by Euler-Maclaurin)  (leaves 571..577, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 571 | `b4cb8a59` | `Rule` | `Left and Right Riemann Sums` | `(1/n)*sum_(k=1..n) f(k/n) = integral(0..1) f + (f(1) - f(0))/(2n) + (f'(1) - f'(0))/(12*n**2) - (f'''(1) - f'''(0))/(720*n**4) + ... for smooth f (Euler-Maclaurin); the error of the left-endpoint sum is -(f(1) - f(0))/(2n) + ..., O(1/n) unless f(0) = f(1) (machine-checked for f = e**x, n = 50, 200 to the stated order)` |
| 572 | `fa164f1d` | `Rule` | `Trapezoid Rule as a Riemann Sum` | `T_n = (1/n)*(f(0)/2 + sum_(k=1..n-1) f(k/n) + f(1)/2) = integral + (f'(1) - f'(0))/(12*n**2) - (f'''(1) - f'''(0))/(720*n**4) + ...; for 1-periodic analytic integrands T_n has error O(exp(-2*pi*a*n)) on the strip abs(Im z) < a` |
| 573 | `af06cda7` | `Rule` | `Midpoint Rule as a Riemann Sum` | `M_n = (1/n)*sum_(k=1..n) f((k - 1/2)/n) = integral - (f'(1) - f'(0))/(24*n**2) + 7*(f'''(1) - f'''(0))/(5760*n**4) - ...; the leading error is minus one half of the trapezoid error` |
| 574 | `0feaafac` | `Rule` | `Simpson as Richardson of Trapezoid` | `S_(2n) = (4*T_(2n) - T_n)/3 removes the n**(-2) term and has error (f'''(1) - f'''(0))/(180*(2n)**4)-type of order n**(-4)` |
| 575 | `ae0bf6d4` | `Rule` | `Riemann Sum Limit Examples` | `lim (1/n)*sum_(k=1..n) sin(k*pi/n) = 2/pi; lim sum_(k=1..n) n/(n**2 + k**2) = pi/4; lim (1/n)*sum_(k=1..n) ln(1 + k/n) = 2*ln 2 - 1; lim n!**(1/n)/n = 1/e (Riemann sum of ln x); lim sum_(k=1..n) 1/(n + k) = ln 2` |
| 576 | `f9daca7c` | `Rule` | `Riemann Sums of Discontinuous Functions` | `for f of bounded variation the error of the Riemann sum on the equispaced grid is O(V(f)/n) (Koksma with star discrepancy 1/n), and a jump of size J produces an error of order J/n` |
| 577 | `d32803a0` | `Rule` | `Quasi-Random and Equidistributed Sums` | `for a Riemann integrable f and the points frac(n*alpha) with alpha irrational the means converge to the integral (Weyl), with error at most V(f)*D_N* by Koksma; D_N* = O(ln N/N) for badly approximable alpha such as the golden ratio, which is the best possible order for any infinite sequence (Schmidt: D_N* >= c*ln N/N for infinitely many N)` |


### Part P14 — FURTHER COEFFICIENT ASYMPTOTICS: ESSENTIAL SINGULARITIES, PERMUTATION CLASSES, TRIGONOMETRIC AND ROGERS-RAMANUJAN COUNTS  (leaves 578..589)


#### P14.C01 Coefficients of Functions With Essential Singularities and Permutation Classes  (leaves 578..585, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 578 | `213ff396` | `Rule` | `Perron Asymptotics for exp(z/(1 - z))` | `the Lah-type sequence a_n = n!*[z**n] exp(z/(1 - z)) (1, 1, 3, 13, 73, 501, ... with a_n = (2n - 1)*a_(n-1) - (n - 1)*(n - 2)*a_(n-2)) satisfies a_n/n! ~ exp(2*sqrt(n) - 1/2)/(2*sqrt(pi)*n**(3/4)) with relative error O(n**(-1/2)) (machine-checked: ratio 0.9885 at n = 100, 0.9945 at n = 399); the essential singularity at z = 1 gives a saddle at 1 - z of order n**(-1/2)` |
| 579 | `caedb39c` | `Rule` | `Permutations With No Short Cycles` | `the probability that a random permutation of n has no cycle of length at most k tends to exp(-H_k) because the generating function exp(-sum_(j<=k) z**j/j)/(1 - z) has coefficient sum tending to the value of the numerator at 1; k = 1 gives 1/e (derangements), k = 2 gives e**(-3/2) = 0.2231, k = 3 gives e**(-11/6) = 0.1599 (machine-checked in exact rationals at n = 60)` |
| 580 | `11b04d55` | `Rule` | `Simple Pole With Analytic Numerator` | `if g is analytic in abs(z) < 1 + eps then [z**n] g(z)/(1 - z) = g(1) + O((1 + eps/2)**(-n)); this is the mechanism behind every limit probability of the previous entry and behind the convergence of partial sums of power series at the boundary` |
| 581 | `4eec4ae3` | `Rule` | `Tangent and Secant Coefficients` | `tan(x) = sum T_(2n+1)*x**(2n+1)/(2n+1)! and sec(x) = sum S_(2n)*x**(2n)/(2n)! with the tangent numbers T_1, T_3, ... = 1, 2, 16, 272, ... and secant numbers 1, 1, 5, 61, 1385, ...; both equal Euler zigzag numbers A_n with A_n ~ 2*n!*(2/pi)**(n+1) from the poles at x = +-pi/2 (so [x**n] sec(x) + tan(x) ~ 2*(2/pi)**(n+1) in absolute value)` |
| 582 | `98667abb` | `Rule` | `Bernoulli-Number Generating Function` | `x/(e**x - 1) = sum B_n*x**n/n! has poles at x = 2*pi*i*k so abs(B_(2n))/(2n)! ~ 2/(2*pi)**(2n) (Darboux with two conjugate poles), consistent with abs(B_(2n)) ~ 4*sqrt(pi*n)*(n/(pi*e))**(2n)` |
| 583 | `3eab4be6` | `Rule` | `Lambert W and Tree Function Coefficients` | `W(z) = sum (-n)**(n-1)*z**n/n! has radius 1/e and abs([z**n] W) = n**(n-1)/n! ~ e**n/(sqrt(2*pi)*n**(3/2)) (square-root singularity at z = -1/e)` |
| 584 | `a6b76c42` | `Rule` | `Zeta Tail Expansion` | `sum_(k>n) k**(-s) = n**(1-s)/(s - 1) - n**(-s)/2 + s*n**(-s-1)/12 - s*(s+1)*(s+2)*n**(-s-3)/720 + ... for s > 1 (machine-checked for s = 3, n = 50, 200 to the next term)` |
| 585 | `2e391a93` | `Rule` | `Beta Function Ratios` | `B(n, 1/2) = Gamma(n)*Gamma(1/2)/Gamma(n + 1/2) = 4**n/(n*binom(2n, n)) exactly (machine-checked for n < 30) and ~ sqrt(pi/n)*(1 + 1/(8n) + ...), so the central binomial coefficient and the Wallis ratios are Beta functions at half-integers` |


#### P14.C02 Rogers-Ramanujan and Congruence-Restricted Partitions (Meinardus applications)  (leaves 586..589, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 586 | `4cc06465` | `Rule` | `Rogers-Ramanujan Identities` | `the number of partitions of n into parts congruent to 1 or 4 modulo 5 equals the number of partitions of n into parts with pairwise difference at least 2 (machine-checked by enumeration for n = 5, 10, 15, 20); the generating function is prod_(k>=0) 1/((1 - q**(5k+1))*(1 - q**(5k+4))) = sum q**(k**2)/((1-q)*...*(1-q**k))` |
| 587 | `77f98986` | `Rule` | `Meinardus for Rogers-Ramanujan Counts` | `a_n = 1 for n congruent to +-1 mod 5, D(s) = 5**(-s)*(zeta(s, 1/5) + zeta(s, 4/5)), alpha = 1, A = 2/5, D(0) = 0, D'(0) = -ln(2*sin(pi/5)) give kappa = -3/4, exponent 2*pi*sqrt(n/15) and C = (1/(2*sin(pi/5)))*(4*pi)**(-1/2)*(pi**2/15)**(1/4) = 0.21612, so r(n) ~ 0.21612*n**(-3/4)*exp(2*pi*sqrt(n/15)) (machine-checked: ratio 0.9922 at n = 1000, 0.9961 at n = 4000, error about 0.25/sqrt(n))` |
| 588 | `3bfdb918` | `Rule` | `Meinardus Exponent for One Residue Class` | `for parts congruent to r mod m (1 <= r <= m, a_n = 1 exactly for those n) D(0) = 1/2 - r/m so kappa = (D(0) - 3/2)/2 = -(1 + r/m)/2, the exponent is pi*sqrt(2n/(3m)) and the odd parts case (m = 2, r = 1) gives kappa = -3/4 as for distinct parts, the case m = 1 gives kappa = -1 as for all partitions` |
| 589 | `325bfd76` | `Rule` | `Ramanujan Partition Congruences` | `p(5n + 4) is divisible by 5, p(7n + 5) by 7, p(11n + 6) by 11 (exact statements, machine-checked below n = 300), which show that p(n) is not equidistributed modulo these primes although p(n) grows exponentially` |


### Part P15 — SIZES, DIGIT COUNTS, INFORMATION BOUNDS, UNIMODALITY AND GROWTH OF COUNTING SEQUENCES  (leaves 590..604)


#### P15.C01 Digit Counts, Information Bounds and Entropy  (leaves 590..598, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 590 | `3a3c1a11` | `Rule` | `Binary Logarithm of Factorial` | `log2(n!) = n*log2(n) - n*log2(e) + (1/2)*log2(2*pi*n) + 1/(12*n*ln 2) + O(n**(-3)) with log2(e) = 1.442695041; the comparison-sorting lower bound ceil(log2(n!)) is therefore n*log2(n) - 1.4427*n + O(log n) (machine-checked: remainder below the next Stirling term for n = 100, 1000)` |
| 591 | `c397741b` | `Rule` | `Number of Digits of n!` | `the decimal length of n! is floor(n*log10(n/e) + (1/2)*log10(2*pi*n)) + 1 (Kamenetsky; machine-checked exact for every 2 <= n < 2000, 1000! has 2568 digits)` |
| 592 | `eb7b65d1` | `Rule` | `Number of Digits of Fibonacci and Central Binomial Numbers` | `F_n has floor(n*log10(phi) - log10(sqrt(5))) + 1 digits for n >= 2 (F_1000 has 209, machine-checked) and binom(2n, n) has about 2n*log10(2) - (1/2)*log10(pi*n) + 1 digits (binom(2000, 1000) has 601 digits)` |
| 593 | `6b1cdc14` | `Rule` | `Trailing Zeros of n!` | `the number of trailing decimal zeros is sum_(k>=1) floor(n/5**k) = (n - s_5(n))/4 ~ n/4 (machine-checked for n < 3000)` |
| 594 | `45f093c5` | `Rule` | `Entropy of the Binomial Distribution` | `H(Bin(n, p)) = (1/2)*ln(2*pi*e*n*p*q) + O(1/n) nats (machine-checked: 3.37495 against 3.37495 at n = 200, p = 1/2 and 4.09243 against 4.09249 at n = 1000, p = 0.3)` |
| 595 | `efaa4e07` | `Rule` | `Expected Distinct Values` | `when n values are drawn uniformly with replacement from n possibilities the expected number of distinct values is n*(1 - (1 - 1/n)**n) = n*(1 - 1/e) + 1/(2*e) + O(1/n) (complement of the empty bins formula; machine-checked at n = 60)` |
| 596 | `ba68f14a` | `Rule` | `Ramsey Number Bounds` | `R(k, k) <= binom(2k - 2, k - 1) ~ 4**(k-1)/sqrt(pi*k) (Erdos-Szekeres), R(k, k) > (1 + o(1))*k*2**(k/2)/(e*sqrt(2)) (Erdos probabilistic method), and the exponent base 4 of the upper bound was improved to 4 - eps (Campos-Griffiths-Morris-Sahasrabudhe 2023); standard results, the first inequality checked at k = 3, 4 (6 and 20)` |
| 597 | `6d9954fb` | `Rule` | `Walk Counts and Perron-Frobenius Growth: for a connected graph with adjacency matrix A the number of walks of length n is Theta(lambda_max**n); for aperiodic graphs the ratio of consecutive counts tends to lambda_max, for bipartite graphs only tot(n + 2)/tot(n)` | `lambda_max**2; for the path on w vertices lambda_max = 2*cos(pi/(w + 1)) (machine-checked for w = 5: tot(n + 2)/tot(n) -> 3)` |
| 598 | `25ae5f02` | `Rule` | `Fibonacci-Type Transfer Counts: the number of binary strings of length n with no two consecutive ones is F_(n+2) ~ phi**(n+2)/sqrt(5); with no k consecutive ones it grows like the k-bonacci constant r_k (r_2 = phi, r_3 = 1.8393, r_4 = 1.9276, r_k` | `2)` |


#### P15.C02 Unimodality, Log-Concavity and Modes of Counting Sequences  (leaves 599..604, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 599 | `01266ea8` | `Rule` | `Log-Concavity of Combinatorial Rows` | `the rows of binomial coefficients, Stirling numbers of the first and second kinds, and Eulerian numbers are log-concave in k, hence unimodal with the mode within one step of the mean (machine-checked for Pascal rows n < 150 and for both kinds of Stirling rows n < 120)` |
| 600 | `b6c7fb1f` | `Rule` | `Mode of Stirling Numbers of the Second Kind` | `the maximising k of S(n, k) lies within 1 of n/W(n) - 1 where W(n) = r solves r*e**r = n (machine-checked: mode 28 at n = 100 against 28.54, mode 69 at n = 300 against 69.50), asymptotically n/ln n; the distribution in k is asymptotically normal (Harper)` |
| 601 | `238359fb` | `Rule` | `Mode of Stirling Numbers of the First Kind` | `the maximising k of c(n, k) is within 1.6 of H_n (machine-checked: mode 5 at n = 100 against H_100 = 5.187 and mode 6 at n = 300 against 6.283), i.e. about ln n + gamma` |
| 602 | `e5f8a046` | `Rule` | `Log-Convexity of Sequences` | `the Bell numbers and the Catalan numbers satisfy a_n**2 <= a_(n-1)*a_(n+1) (log-convex; machine-checked for n < 300 and n < 200 respectively), so their ratios a_(n+1)/a_n increase` |
| 603 | `5050cf13` | `Rule` | `Newton Inequalities and Real-Rootedness` | `if a polynomial with coefficients a_k has only real roots then the sequence a_k/binom(n, k) is log-concave (Newton), which is the source of the log-concavity of Eulerian, Stirling and binomial rows; real-rootedness implies asymptotic normality of the coefficients (Harper method)` |
| 604 | `a30d7452` | `Rule` | `Ultra-Log-Concave and Poisson-Binomial Sequences` | `the distribution of a sum of independent indicators has real-rooted generating polynomial and hence log-concave probabilities with variance at most the mean; its mode is floor or ceil of the mean up to 1 (Darroch)` |


### Part P16 — FALLBACK AND APPROXIMATION METHODS: DISCRETE LIMITS AND ASYMPTOTICS  (leaves 605..682)


#### P16.C01 Fallback Diagnosis: Choosing a Method When No Catalog Asymptotic Applies  (leaves 605..612, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 605 | `62eb3f87` | `Rule` | `Diagnosis Step 1 Classify the Object` | `decide whether the target is a sequence a_n given by a formula, a recurrence, a generating function, a sum, or a counting problem; recurrences go to Poincare-Perron/Birkhoff-Adams (difference-equations catalog) or to generating functions, sums to Euler-Maclaurin/Laplace/Mellin, coefficients of analytic functions to singularity analysis or saddle point, numerical sequences with unknown limit to extrapolation` |
| 606 | `fd336b63` | `Rule` | `Diagnosis Step 2 Probe the Growth Law: compute a_n at n = 2**k and form r_n = a_(n+1)/a_n and s_n = ln(a_(2n)/a_n)/ln 2; r_n` | `const means exponential growth, s_n -> const polynomial growth, s_n growing like ln n quasi-polynomial, and r_n*(1 - 1/n) constant behaviour reveals n**alpha prefactors (Domb-Sykes slope -(alpha + 1) in r_n/r_inf = 1 - (alpha + 1)/n)` |
| 607 | `0bad44f5` | `Rule` | `Diagnosis Step 3 Probe the Convergence Type: from three iterates estimate p = ln(d_(n+1)/d_n)/ln(d_n/d_(n-1)) (d_n = abs(a_(n+1) - a_n)); p ~ 1 with ratio d_(n+1)/d_n` | `r < 1 is linear (Aitken, Wynn epsilon), ratio -> 1 is logarithmic (Richardson in 1/n, rho, theta, Levin u/v), ratio -> -r with alternating signs is alternating (Euler transform, Cohen-Villegas-Zagier, Levin t), p > 1 is superlinear and needs no acceleration` |
| 608 | `b431f567` | `Rule` | `Diagnosis Step 4 Locate the Dominant Singularity: for coefficients with a_n/a_(n-1)` | `1/rho the singularity is at rho; the slope of the Domb-Sykes plot gives the exponent alpha (rational alpha suggests an algebraic singularity, log factors suggest alpha an integer with a logarithm); Pade or differential approximants of the series refine rho and alpha (see the singularity chapter below)` |
| 609 | `0148bc72` | `Rule` | `Diagnosis Step 5 Test for Divergent Asymptotics` | `if the coefficients c_k of an asymptotic series satisfy abs(c_(k+1)/c_k) ~ k/A the series is Gevrey-1 and is Borel-Pade resummed with optimal truncation error about exp(-A*n); Stirling and Euler series are the model cases (ratio of Stirling coefficients 2k/(2*pi)**2)` |
| 610 | `4b669315` | `Rule` | `Diagnosis Step 6 Choose Cost Versus Accuracy` | `exact recurrence with big integers costs O(n**2) bit operations per term for holonomic sequences or O(M(n) ln n) by binary splitting for single terms; saddle-point asymptotics give relative accuracy 1/n per extra term in O(1) work; Cauchy-FFT coefficient extraction gives machine precision for n up to 10**6 in O(M ln M); pick the cheapest meeting the required error` |
| 611 | `9c696a71` | `Rule` | `Diagnosis Step 7 Always Cross-Check` | `stamp every asymptotic by an independent method (an exact value for moderate n, a second extrapolation family, or Richardson with a different step ratio); agreement to the claimed number of digits is the acceptance test, disagreement signals a wrong model class` |
| 612 | `e75fea7a` | `Rule` | `Method Selection Table by Sequence Class: linear convergence` | `Aitken, iterated Aitken, epsilon; logarithmic -> rho, theta, Levin u/v, Richardson-Salzer with high precision; alternating -> Cohen-Villegas-Zagier, Levin t/v, Euler-van Wijngaarden; oscillatory with unknown frequencies -> E-algorithm with fitted auxiliary sequences or Sidi-type d-transformations; factorially divergent -> Borel-Pade or optimal truncation; coefficient asymptotics -> singularity analysis or saddle point` |


#### P16.C02 Exact Extensions That Stay Symbolic  (leaves 613..620, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 613 | `2729939f` | `Rule` | `Guess a Recurrence First` | `fit a P-recursive recurrence sum_(i<=r) p_i(n)*a_(n+i) = 0 of order r and degree d to 2*(r+1)*(d+2) exact terms by linear algebra over the rationals (or modulo primes); if found it is certified by a proof of the creative telescoping type and its Poincare-Perron/Birkhoff-Trjitzinsky analysis gives the exponential rate and polynomial exponent` |
| 614 | `ac8b566c` | `Rule` | `Holonomic Singularity Exponents` | `for a D-finite generating function read the exponents alpha_j from the indicial equation at each singular point of the ODE and transfer termwise; the growth rate is the radius of the dominant singularity and the leading exponent is -alpha - 1 (algebraic-logarithmic) unless an irregular singular point produces exp(c*n**beta) stretched exponentials` |
| 615 | `4438f5e9` | `Rule` | `Rice-Norlund Integrals for Alternating Binomial Sums` | `sum_(k=m..n) binom(n, k)*(-1)**k*f(k) = ((-1)**n/(2*pi*i))*integral over a contour around [m, n] of f(s)*n!/(s*(s - 1)*...*(s - n)) ds; expanding the contour to the left picks up residues of f(s)*Gamma(n+1)*Gamma(-s)/Gamma(n+1-s) at the singularities of f and gives asymptotic expansions in n with exponentially small remainders` |
| 616 | `dbd80b01` | `Rule` | `Mellin Asymptotics of Harmonic Sums: sums like sum_n f(n*x) are expanded as x` | `0 by residues of f*(s)*zeta-type Dirichlet series (Flajolet-Gonnet-Puech-Robson); each pole contributes a term x**(-s_0)*(ln x)**(m-1) and exponentially small terms are invisible (see the Mellin chapter)` |
| 617 | `c9cbd1cf` | `Rule` | `Meinardus and Tauberian Fallback for Partitions` | `when the generating function is an infinite product prod (1 - z**n)**(-a_n) with Dirichlet series D(s) = sum a_n*n**(-s), compute alpha, A, D(0), D'(0) and apply the Meinardus formula (verified for ordinary, distinct, plane, square and Rogers-Ramanujan partitions); if the hypotheses fail use Ingham/Roth-Szekeres logarithmic asymptotics` |
| 618 | `e0eb43c2` | `Rule` | `Hardy-Ramanujan Circle Method Fallback` | `split the circle abs(z) = e**(-1/N) into Farey arcs, use the modular transformation of the generating function on each major arc and bound the minor arcs; the main terms are Kloosterman-type sums times Bessel-type factors (the Rademacher series for p(n) is the model, convergent with error bound given above)` |
| 619 | `23598247` | `Rule` | `Symbolic Resummation to a Table Case` | `transform the sum by Kummer (subtract a known comparison series), Abel summation by parts, or a change of summation variable until the summand has an Euler-Maclaurin or hypergeometric closed form; the acceleration of zeta(2) by Kummer reduced the error from 1/N to 1/(2*N**2)` |
| 620 | `08edb9d4` | `Rule` | `Asymptotic Series via Differential Equation` | `if a_n or the generating function satisfies a linear ODE or recurrence, solve for a formal series a_n ~ rho**(-n)*n**alpha*sum c_k*n**(-k) by substitution; the c_k are determined by a linear recursion and the first few are exact rationals (inverse Stirling series 1, -1/12, 1/288, 139/51840 is the model)` |


#### P16.C03 Borel-Pade Resummation, Optimal Truncation and Hyperasymptotics  (leaves 621..631, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 621 | `11abd32c` | `Rule` | `Optimal Truncation Rule` | `for a Gevrey-1 series sum c_k*x**k with c_k ~ k!/A**k stop at the smallest term k* ~ A/x; the error is of the order of that term, about sqrt(2*pi*k*)*exp(-A/x) times the size of the prefactor, and cannot be improved without resummation (Euler series at x = 0.1: smallest term 3.6288e-4 at k = 9 and 10, the actual error between 0.1 and 2 times that, machine-checked against the integral 0.9156...)` |
| 622 | `8ff7eede` | `Rule` | `Borel Transform and Laplace Resummation` | `for sum a_k*x**k define B(t) = sum a_k*t**k/k! and S(x) = integral(0..inf) exp(-t)*B(x*t) dt when B continues analytically along the positive axis with at most exponential growth; for the Euler series B(t) = 1/(1 + t) and S(x) = integral exp(-t)/(1 + x*t) dt` |
| 623 | `25fcad4e` | `Rule` | `Watson Theorem and Nevanlinna-Sokal Criterion` | `if f(z) is analytic in the disc Re(1/z) > 1/R with f(z) = sum_(k<N) a_k*z**k + R_N(z) and abs(R_N(z)) <= C*sigma**N*N!*abs(z)**N uniformly then the Borel sum exists, is unique and represents f; the bound with N! is the checkable certificate that the asymptotic series determines the function` |
| 624 | `2ed89005` | `Rule` | `Borel-Pade Procedure` | `build the Pade approximant [L/M] of B(t) from the first L + M + 1 coefficients (poles of the approximant mimic the Borel singularities) and evaluate the Laplace integral numerically along a ray avoiding poles; typical choice L = M ~ N/2; cost O(N**2) for the Pade table and one quadrature` |
| 625 | `15e85453` | `Rule` | `Pade Convergence for Stieltjes Series` | `if the coefficients are the moments of a positive measure (Euler series sum (-1)**k*k!*x**k, moments of exp(-t)) the diagonal Pade approximants [N/N] converge for all x > 0 to the Stieltjes function and bracket it with [N-1/N] and [N/N-1]; at x = 1 the values [N/N] for N = 1..8 are 0.66667, 0.61538, 0.60274, 0.59880, 0.59738, 0.59682, 0.59657, 0.59646 against the Borel integral 0.5963474 (machine-checked in exact rationals)` |
| 626 | `f772aa8a` | `Rule` | `Conformal Mapping of the Borel Plane` | `when B has singularities only at the negative real axis and on a ray of finite distance, map the cut plane onto the unit disc (for instance u = (sqrt(1 + t) - 1)/(sqrt(1 + t) + 1)) and re-expand B in u; the conformal series converges in the whole cut plane and extends the Borel sum when only a few terms are known` |
| 627 | `26b420c7` | `Rule` | `Singularities of the Borel Transform and Stokes Phenomenon` | `a Borel singularity at t = A > 0 on the positive axis makes the series non-Borel-summable; lateral Borel sums differ by about 2*pi*i*S*exp(-A/x) (Stokes constant S) and the median resummation (average of the lateral sums) is real; the Stirling series has Borel singularities at +-2*pi*i*m, giving the large-order behaviour c_k ~ (-1)**(k+1)*2*(2k-2)!/(2*pi)**(2k) (machine-checked for k = 10, 20, 30)` |
| 628 | `842545ca` | `Rule` | `Resurgent Large-Order Relation` | `a_n ~ (S/(2*pi*i))*sum_(m>=0) Gamma(n - beta - m)*a'_m/A**(n - beta - m) links the late coefficients of a series to the early coefficients a'_m of the series at the neighbouring Borel singularity A (Dingle, Berry-Howls, Ecalle); it predicts the exponentially small corrections and allows checking numerically computed coefficients` |
| 629 | `319ca716` | `Rule` | `Hyperasymptotics (Berry-Howls, Olver)` | `after optimal truncation at k* the remainder R = S - T_(k*) is re-expanded by the Borel-Laplace integral with Dingle terminants; a second truncation reduces the error from exp(-A/x) to about exp(-2*A/x) and k levels give exp(-k*A/x), i.e. super-accuracy for fixed x at the cost of computing the late coefficients` |
| 630 | `6096a975` | `Rule` | `Shanks and Epsilon Algorithm for Divergent Series` | `the epsilon algorithm applied to the partial sums of a Stieltjes series reproduces the diagonal Pade sequence and converges where the series diverges; the partial sums of a non-Stieltjes divergent series with complex Borel singularities converge only in the sense of lateral Borel sums` |
| 631 | `c175b448` | `Rule` | `Euler Transformation and Stable Resummation of Alternating Divergent Series` | `for sum (-1)**k*a_k with a_k = moment sequence the Euler or Cohen-Villegas-Zagier transforms converge even when a_k grows slowly; for factorially divergent a_k use Borel-Pade instead because these linear transforms only reach geometric rate` |


#### P16.C04 Cauchy-FFT Coefficient Extraction and Numerical Saddle-Point Methods  (leaves 632..640, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 632 | `6ba42fed` | `Rule` | `Cauchy Trapezoid Rule for Coefficients` | `a_n ~ (1/(M*r**n))*sum_(j=0..M-1) f(r*e**(2*pi*i*j/M))*e**(-2*pi*i*n*j/M) is exact up to aliasing: the computed value equals a_n + a_(n+M)*r**M + a_(n+2M)*r**(2M) + ... (plus negative-index terms that vanish for power series); M points give all n < M at once by one FFT in O(M ln M)` |
| 633 | `05d662f1` | `Rule` | `Aliasing Error Law and Radius Choice` | `choose r at the saddle point (minimiser of f(r)/r**n for positive coefficients) so that the aliasing term a_(n+M)*r**M is smallest; for the Bell numbers at n = 30 (r = 2.0) the relative error is 1.9e-2, 5.3e-6 and 3.3e-16 for M = 32, 64, 128 (machine-checked, error decreasing superexponentially in M); M about 4*sqrt(n) to 8*sqrt(n) points suffice for entire functions with a single saddle` |
| 634 | `9ece2b09` | `Rule` | `Conditioning of Cauchy-FFT` | `the absolute rounding error is about eps_machine*max abs(f)/(r**n) so extraction of a_n for tiny coefficients on a circle where abs(f) is dominated by another size loses digits; always take the saddle radius for the target index and use r*e**(i*theta) with a rotation or shift for ill-balanced coefficients` |
| 635 | `f3331914` | `Rule` | `Multiple Dominant Singularities and Periodicity` | `the circle may touch several singularities; the trapezoid rule still gives the exact coefficient but the number of points M must resolve oscillation (M > n + 1 resolves all lower indices); for periodic coefficients use r slightly inside the radius and extract by residue classes` |
| 636 | `2d453786` | `Rule` | `Numerical Steepest Descent` | `for [z**n] f = (1/(2*pi*i))*integral exp(h(z)) dz deform the contour through the saddles z_s (h'(z_s) = 0) along paths where Im h is constant, parametrise by h(z) = h(z_s) - t**2 and integrate in t with Gauss-Hermite quadrature of low order; cost per saddle O(1), error exponentially small in the number of Gauss nodes for the Gaussian part and series in 1/n beyond` |
| 637 | `c975db18` | `Rule` | `Coalescing Saddles and Uniform Expansions: when two saddle points merge (n tends to a critical parameter, an Airy-type transition) the single-saddle Gaussian formula fails by an unbounded factor; use the Chester-Friedman-Ursell cubic map h(z)` | `t**3/3 - zeta*t + A giving Airy functions, or two-saddle summation with a switching on Stokes lines` |
| 638 | `f03044aa` | `Rule` | `Saddle Point With a Lattice of Saddles` | `for functions with several saddles on the circle (periodicity d) sum their contributions with the phases zeta_j**(-n); the missing terms produce factor-d errors if omitted (the coefficients of 1/(1 - z**2) alternate between 1 and 0 and one saddle-point term gives 1/2 on average)` |
| 639 | `fdf1d9db` | `Rule` | `Contour Choice for Meromorphic Functions` | `for f with poles use a circle of radius R between poles, so that the residues of poles inside give the exact polynomial-exponential part and the remaining integral gives O(R**(-n)); evaluating the circle by the trapezoid rule has aliasing proportional to R**M` |
| 640 | `be2933f4` | `Rule` | `Laplace-Method Remainder Bounds (Olver)` | `for I(n) = integral g(t)*exp(-n*phi(t)) dt with phi'' > 0 at the minimum the error after m terms is bounded by the first omitted term times a explicit constant involving the total variation of the remainder function (DLMF 2.3(iii)); one can therefore certify an asymptotic expansion for a stated n` |


#### P16.C05 Extrapolation Selection and Conditioning (measured digits, exact Decimal arithmetic unless stated)  (leaves 641..651, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 641 | `5cab2a4a` | `Rule` | `Linear Convergence Choice` | `for a_n = L + c*r**n use Aitken or iterated Aitken (20.2 digits from 40 Leibniz partial sums after 6 passes) or the epsilon algorithm (19.0 digits with 25 terms); Steffensen (22.7 digits after 5 steps for cos) when the sequence comes from a fixed-point map, since it restarts the iteration instead of post-processing` |
| 642 | `1f0d3796` | `Rule` | `Logarithmic Convergence Choice` | `for a_n - L ~ c*n**(-p) the epsilon algorithm and Aitken gain nothing in the order (Aitken error ratio 1/(p+1)); use the rho algorithm (16.98 digits with 20 terms for zeta(2)), the theta algorithm (15.57 digits with 30 terms), Levin u or v (10.2 digits at k = 10) or Richardson-Salzer with a cost in conditioning (see next entries)` |
| 643 | `bc12c890` | `Rule` | `Alternating Convergence Choice` | `use the Cohen-Villegas-Zagier algorithm (9.47, 17.74, 25.74 digits at n = 10, 20, 30, costs n terms and O(n) operations), Levin v (15.14 digits at k = 10 on Leibniz) or the epsilon algorithm (19 digits with 25 terms); Euler transformation alone gains 0.32 digits per term` |
| 644 | `a41d9cdc` | `Rule` | `Richardson Step Selection` | `geometric steps (ratio 2) give bounded weights (sum of absolute weights 8.26) and lose at most one digit; equispaced Salzer weights have sum of absolute values 243, 1.4e4, 1.2e7 and 1.3e12 for m = 2, 4, 8, 16 at n = 10 so the working precision must exceed the target by log10 of that amplification` |
| 645 | `03885195` | `Rule` | `Levin Transformation Conditioning` | `the weights are alternating binomials times powers, size up to 2**k*((n + k)/n)**k, so k = 10 loses 3 to 4 digits in the worst case; use k between 6 and 12 with precision of at least 2 times the target digits, and choose the variant by sequence class (t alternating, u logarithmic, v either)` |
| 646 | `e84bea4c` | `Rule` | `Epsilon Algorithm in Double Precision` | `on the Leibniz series the table peaks at 17.0 digits at eps_20 and then degrades to 16.0 and 15.1 at eps_24 and eps_28 in 16-digit arithmetic; stop at the first column where the differences of adjacent entries stop decreasing (typically one third of the table)` |
| 647 | `6d0343aa` | `Rule` | `Working Precision Rule` | `with acceleration weights of absolute sum W the usable digits are min(model digits, working digits - log10(W)); doubling the working precision is the cheap fix when W is large, and arbitrary-precision decimal or rational arithmetic is mandatory for Salzer with m >= 8` |
| 648 | `1f6c0e22` | `Rule` | `Model Verification by Two Families` | `run Richardson with exponents (1, 2, 3, ...) and with (1, 3/2, 2, ...) or Levin u and Aitken; agreement of leading digits certifies the model, disagreement beyond the stated number of digits means the exponent set is wrong` |
| 649 | `612d6338` | `Rule` | `Sidi and Generalised Richardson (GREP) Fallback` | `when the error model is a_n = L + n**gamma*sum c_i*n**(-i) with unknown gamma or an oscillatory tail, apply Sidi's d-transformation or the W-transformation (linear systems solved by the W-algorithm in O(k**2)); these remain stable for infinitely oscillatory integrals and slowly convergent series where Levin is unstable` |
| 650 | `a9380f06` | `Rule` | `Vector and Matrix Sequence Acceleration: for vector sequences x_n` | `x* use minimal polynomial extrapolation (MPE) or reduced rank extrapolation (RRE) or Anderson mixing; they are the Shanks transformation applied to vectors and are exact for linear iterations x_(n+1) = A*x_n + b after rank(A) steps in exact arithmetic` |
| 651 | `4bc9f435` | `Rule` | `Epsilon Table Breakdown Rules` | `if eps_k^(n+1) = eps_k^(n) set the entry to infinity and apply the singular rule of Wynn (cross rule with the adjacent entries), the Brezinski-Redivo Zaglia particular rules, or restart with a perturbed start n; the breakdown is exact when the sequence lies in the kernel (then the previous column already equals the limit)` |


#### P16.C06 Coefficient Singularity Detection and Series Analysis  (leaves 652..656, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 652 | `8ce4ed62` | `Rule` | `Ratio Method With Corrections` | `fit r_n = a_n/a_(n-1) = r_inf*(1 + g/n + c_2/n**2) by Richardson in 1/n to estimate 1/rho = r_inf and alpha + 1 = -g; with Neville extrapolation of order 3 to 5 the singularity location is obtained to 4 to 6 digits from 100 to 200 coefficients when the next singularity is at least 1.5 times farther` |
| 653 | `b412b75f` | `Rule` | `Pade Singularity Detection` | `the poles of [N/N] Pade approximants of sum a_n*z**n converge to singularities of f nearest the origin (de Montessus de Ballore for meromorphic f); the nearest pole gives rho and a branch cut shows as a line of poles accumulating on its support (Stahl theorem for the cut of minimal capacity)` |
| 654 | `b565c348` | `Rule` | `Differential Approximants` | `fit an ODE P_0(z)*f + P_1(z)*f' + ... = Q(z) of a chosen order with polynomial coefficients to the series (linear algebra on the coefficients); the roots of P_k give singular points and the indicial exponents give alpha; this extends Pade (exponent 0 integer) to algebraic and logarithmic singularities and is the standard tool of series analysis in lattice statistics (Guttmann)` |
| 655 | `92c0de4e` | `Rule` | `Neville Analysis of Alternating and Complex Singularities` | `if the nearest singularities are a complex-conjugate pair rho*e**(+-i*theta) the ratios oscillate with period 2*pi/theta; fit a_n = 2*abs(C)*rho**(-n)*n**(-alpha-1)*cos(n*theta + phi) by three-term linear recurrence fitting (Prony) rather than the ratio method` |
| 656 | `41f75226` | `Rule` | `Prony and Recurrence Identification` | `from 2m successive terms of a_n = sum_(j<=m) c_j*lambda_j**n solve the Hankel system for the recurrence of order m and take the roots lambda_j; this is the Shanks/epsilon structure in another guise and fails when the lambda_j are not simple or when noise exceeds the smallest Hankel singular value` |


#### P16.C07 Rigorous Error Bounds and Certification  (leaves 657..664, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 657 | `8f80130c` | `Rule` | `Stirling Remainder Bound` | `for real n > 0 the remainder after m terms of the Stirling series has the sign of, and is smaller than, the first omitted term; Robbins gives e**(1/(12n+1)) < n!/(sqrt(2*pi*n)*(n/e)**n) < e**(1/(12n)) for integer n >= 1, enough to certify factorial asymptotics with explicit constants (both machine-checked)` |
| 658 | `e794621f` | `Rule` | `Euler-Maclaurin Certified Remainder` | `abs(R_m) <= (2*zeta(2m)/(2*pi)**(2m))*integral abs(f**(2m)) dx gives a rigorous tail bound for sums with computable derivatives; choose m near the minimiser of the bound (about m ~ pi*n for f(x) = 1/x**s at the cut point n) and verify with interval arithmetic` |
| 659 | `82f1c06a` | `Rule` | `Rigorous Singularity Analysis` | `effective versions of the transfer theorems give explicit constants in O-bounds from explicit Delta-domain bounds on f (Flajolet-Odlyzko with constants; Melczer for multivariate); the bound is O(rho**(-n)*n**(-alpha-1)) with a computable C and an n_0 and is verified by interval evaluation of f on the boundary of the domain` |
| 660 | `972b8e55` | `Rule` | `Interval Evaluation of Coefficients` | `compute a_n exactly with big rationals or intervals (ball arithmetic) and compare with the asymptotic formula; for P-recursive sequences use the recurrence in ball arithmetic with error propagation controlled by the Poincare-Perron stability (forward unstable for minimal solutions, use Miller backward)` |
| 661 | `3106775f` | `Rule` | `Backward and Residual Checks` | `for a computed limit L verify the defining equation (a_(n+1) = f(a_n) residual abs(f(L) - L), or the sum identity) and the Richardson residual (difference between two extrapolations with different ratios); a limit whose residual is below the claimed tolerance and whose two extrapolations agree is accepted` |
| 662 | `37fec729` | `Rule` | `Two-Method Comparison Standard` | `report an asymptotic value only when two independent methods agree to the claimed digits (for instance saddle point and Cauchy-FFT for coefficients, Euler-Maclaurin and epsilon for sums, Rademacher and the pentagonal recurrence for p(n)), and report the observed disagreement as the error estimate` |
| 663 | `df9c8d62` | `Rule` | `Exact Verification of Exponential Rates by Transfer Matrices: for walk-count and tiling sequences confirm the growth constant by computing the Perron eigenvalue of the transfer matrix in exact arithmetic or high precision (path graph on 5 vertices: sqrt(3) with tot(n + 2)/tot(n)` | `3, machine-checked) and compare with the numerical ratio limit` |
| 664 | `13eb6408` | `Rule` | `Machine-Checked Remainder Behaviour` | `record the measured relative error of each expansion (Stirling 1/(12n), Moser-Wyman 0.1/n, Hayman involutions 0.0016 at n = 100, Meinardus squares 0.43*n**(-1/3)) as an empirical rate; a deviation from the predicted power of n is the first sign of an error in the formula` |


#### P16.C08 Fast Evaluation of Counting Sequences and Asymptotic Constants  (leaves 665..672, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 665 | `519490b3` | `Rule` | `Binary Splitting for Holonomic Sequences` | `for a_n = prod_(k<=n) (p(k)/q(k)) or P-recursive terms with polynomial coefficients, split the product into halves recursively; the cost is O(M(n)*ln n) bit operations for a single term with M(n) the multiplication cost (Chudnovsky: 14.18 digits per term, binary splitting reaches 10**9 digits)` |
| 666 | `7d588001` | `Rule` | `Newton Iteration for Power Series Functions` | `exp, log, power and reciprocal of a power series truncated at degree N cost O(M(N)) by Newton iteration (each step doubles the correct coefficients), which gives all coefficients of exp(f), 1/f and similar generating functions in quasi-linear time` |
| 667 | `802046eb` | `Rule` | `Fast Partition Numbers` | `p(n) by the pentagonal recurrence costs O(n**(3/2)) additions for all values up to n (p(10000) has 107 digits, machine-checked), by the Rademacher series with O(sqrt(n)) terms and ball arithmetic costs n**(1/2 + eps) for one value (Johansson)` |
| 668 | `b160f447` | `Rule` | `Euler-Maclaurin for High-Precision Sums` | `sum_(k<=N) f(k) with N around the precision in digits and 8 to 16 Bernoulli terms yields the tail to full precision (zeta(2) with N = 20 and five Bernoulli terms gives 17.5 digits); precompute Bernoulli numbers once by the recurrence with exact fractions and cache` |
| 669 | `e05a42d8` | `Rule` | `Zeta and Constants via Borwein-Type Acceleration` | `alternating-sum transformations (Cohen-Villegas-Zagier with Chebyshev weights) give eta(s) and zeta(s) to d digits with about 1.31*d terms, cheaper than Euler-Maclaurin when s is complex of small imaginary part` |
| 670 | `e44f246c` | `Rule` | `Algorithms for Large Primes Sums and Divisor Sums` | `D(x) by the hyperbola method in O(sqrt(x)) (machine-checked identity), Mertens function and phi sums by Dirichlet-hyperbola with the Du Jiao sieve in O(x**(2/3)) time and O(x**(1/3)) memory; pi(x) by Meissel-Lehmer in O(x**(2/3)) or Lagarias-Miller-Odlyzko O(x**(2/3)) and Lucy-Hedgehog O(x**(3/4))` |
| 671 | `2d4e88e8` | `Rule` | `Monte Carlo Estimation of Huge Counts` | `estimate a_n = sum over structures by sequential importance sampling (Knuth estimator) with relative standard error O(1/sqrt(samples)) times the variance of the weights; Boltzmann samplers for combinatorial classes give structures of target size with probability inverse polynomial in n and make rejection feasible` |
| 672 | `6365e242` | `Rule` | `Certified Computation of Asymptotic Constants` | `constants such as Glaisher, Stieltjes and Meissel-Mertens are obtained by Euler-Maclaurin with explicit remainder (Glaisher via sum k ln k at n = 50 to 1e-3, higher precision by 20 Bernoulli terms) and verified against the Barnes G relation A = exp(1/12 - zeta'(-1))` |


#### P16.C09 Failure Cases and Counterexamples of Each Fallback Method  (leaves 673..682, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 673 | `cfd128f3` | `Rule` | `Aitken Failure on Logarithmic Sequences` | `gains only the factor 1/(p + 1) (0.485 measured for zeta(2)) and can be worse after iterating because the error model is wrong (denominator Delta**2 a_n cancellation)` |
| 674 | `978f3dc0` | `Rule` | `Epsilon Algorithm Failure` | `kernel exactness produces exact zeros in differences and a breakdown (Fraction division by zero after eps_4 on a two-exponential sequence); in floating point the tail columns amplify rounding noise (15.1 digits at eps_28 against 17.0 at eps_20)` |
| 675 | `48db2cd1` | `Rule` | `Richardson Failure With Wrong Exponents` | `if the true error contains n**(-1/2) terms but the model assumes powers of 1/n, extrapolation converges to a wrong limit with error of order n**(-1/2); check by comparing two exponent sets` |
| 676 | `87d57281` | `Rule` | `Levin Failure on Factorially Divergent Series` | `Levin u still converges for Euler-type alternating divergent series but breaks for non-alternating factorial divergence where the Borel transform has a positive-axis singularity; the transformed values then wander at the size of the smallest term` |
| 677 | `993d1028` | `Rule` | `Optimal Truncation Failure` | `it is invalid if the terms do not first decrease (small n), for series with exponentially small terms of different sizes (several competing exponentials), or if the Stokes line is crossed (the optimum then depends on the phase of x)` |
| 678 | `be63a822` | `Rule` | `Saddle Point Failure` | `the Gaussian formula is wrong by a constant factor when the saddle is not unique, when abs(f) on the circle has a competing maximum (periodicity), or when the function is not admissible; always test on a case with known coefficients (e**z, Bell, involutions)` |
| 679 | `815106a9` | `Rule` | `Ratio Method Failure` | `oscillating ratios from complex or equal-modulus singularities, and logarithmic corrections that mimic changes in alpha (ratio plateaus at wrong slope when a (ln n)**beta factor is present: fitted alpha error about beta/ln n)` |
| 680 | `65c8040b` | `Rule` | `Cauchy-FFT Failure` | `a radius away from the saddle gives catastrophic cancellation for small coefficients (error eps_machine*abs(f)/r**n larger than a_n) and too few points M alias coefficients a_(n+M); both are detected by repeating with M doubled` |
| 681 | `30651b90` | `Rule` | `Tauberian Failure` | `Abel or Cesaro asymptotics do not give coefficient asymptotics without a Tauberian condition (monotonicity, positivity, slow oscillation); the sequence a_n = 1 + (-1)**n has Cesaro mean 1 but no limit, and the Abelian relation says nothing about individual terms` |
| 682 | `62749753` | `Rule` | `Method Cost Summary` | `Aitken O(n) per sequence element; epsilon O(N**2) for N terms; Levin O(k) per element; Richardson O(K**2) tableau; Cohen-Villegas-Zagier O(n); Borel-Pade O(N**2) plus quadrature; Cauchy-FFT O(M ln M) for M coefficients; binary splitting O(M(n) ln n); each with accuracy as given in the entries above` |


# 17. REGENERATION
Rebuild `.vdasym` from `discrete-limits-and-asymptotics.md` whenever the embedded SHA-256 (§16.3) changes.
