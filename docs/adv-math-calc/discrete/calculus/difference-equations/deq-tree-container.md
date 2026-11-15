# DIFFERENCE EQUATIONS TREE CONTAINER — `DeqTree` (`$std::tree::deq`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `difference-equations.md`

- **NOTE**: New **sub-namespace member** `$std::tree::deq` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1161 entries** of [`difference-equations.md`](./difference-equations.md) (661 table rows + 500 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16361..E16368` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"difference equations: solution methods, stability, nonlinear maps and fallbacks"*

```mermaid
flowchart LR
    CAT["difference-equations.md<br/>(1161 entries)"] --> BLD["DeqTreeBuilder"] --> V[".vdeq (mmap, CRC32C)"] --> TREE["DeqTree"] --> EMIT["DeqEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **23 Parts**, **88 Chapters**, **156 Groups**, **1161 Leaves** (500 rules + 661 rows), **268 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **21898 B (~21.4 KiB)**; Cold (Tier 4) = 16N: 18576 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DeqLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DeqBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DeqLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdeq` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DeqEpochGuard`); `.vdeq` magic `"VDEQ"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16361..E16368`)
```vetra
$struct: $state_deqtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_deqtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_deqtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_deqtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_deqtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_deqtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_deqtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "deq_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_deqtree_empty;
    $transition: ($from <- &$state_deqtree_empty,          $to <- &$state_deqtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_deqtree_ingesting; }
    $transition: ($from <- &$state_deqtree_ingesting,      $to <- &$state_deqtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_deqtree_canonicalizing; }
    $transition: ($from <- &$state_deqtree_canonicalizing, $to <- &$state_deqtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_deqtree_phf_building; }
    $transition: ($from <- &$state_deqtree_phf_building,   $to <- &$state_deqtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_deqtree_frozen_ready; }
    $transition: ($from <- &$state_deqtree_empty,          $to <- &$state_deqtree_mmap_readonly,  $guard <- (vdeq_opened == true))            { $current_state <- &$state_deqtree_mmap_readonly; }
    $transition: ($from <- &$state_deqtree_mmap_readonly,  $to <- &$state_deqtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_deqtree_corrupted; }
}
$struct: DeqRuleNotFound        { u32 code <- 16361u; str error_id <- "E16361"; str head; str message; }
$struct: DeqOutsideValidity     { u32 code <- 16362u; str error_id <- "E16362"; u32 leaf; str validity_note; str message; }
$struct: DeqCatalogCorruptError { u32 code <- 16368u; str error_id <- "E16368"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DeqLeafHot, DeqBranchRecord, DeqLeafCold,
               $state_deqtree_empty, $state_deqtree_ingesting, $state_deqtree_canonicalizing, $state_deqtree_phf_building, $state_deqtree_frozen_ready, $state_deqtree_mmap_readonly, $state_deqtree_corrupted,
               DeqRuleNotFound, DeqOutsideValidity, DeqCatalogCorruptError },
    $stmac:  { deq_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`difference-equations.md`](./difference-equations.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **FIRST-ORDER DIFFERENCE EQUATIONS** | 0 | 58 | 58 |
| P01.C01 | First-order linear equations (exact solutions) | 0 | 31 | 31 |
| P01.C02 | Moebius and Riccati-type first-order equations | 31 | 52 | 21 |
| P01.C03 | Exactly solvable chaos and sequences with explicit orbits | 52 | 58 | 6 |
| **P02** | **LINEAR EQUATIONS OF ORDER K WITH CONSTANT COEFFICIENTS** | 58 | 157 | 99 |
| P02.C01 | Characteristic equation and general solution | 58 | 84 | 26 |
| P02.C02 | Named linear recurrences with closed forms | 84 | 107 | 23 |
| P02.C03 | Fibonacci and Lucas identities (solutions of the recurrence) | 107 | 120 | 13 |
| P02.C04 | Particular solutions: undetermined coefficients, annihilators, variation of parameters | 120 | 143 | 23 |
| P02.C05 | Casoratian, Abel identity and Liouville formula | 143 | 150 | 7 |
| P02.C06 | Periodic coefficients and Floquet theory | 150 | 157 | 7 |
| **P03** | **VARIABLE-COEFFICIENT LINEAR EQUATIONS AND ASYMPTOTICS** | 157 | 206 | 49 |
| P03.C01 | Operator factorisation, reduction of order and special classes | 157 | 166 | 9 |
| P03.C02 | Hypergeometric-type solutions, P-recursive sequences and decision procedures | 166 | 190 | 24 |
| P03.C03 | Poincare-Perron theory (limit-periodic coefficients) | 190 | 195 | 5 |
| P03.C04 | Birkhoff-Adams and Birkhoff-Trjitzinsky asymptotics | 195 | 206 | 11 |
| **P04** | **SYSTEMS OF DIFFERENCE EQUATIONS AND MATRIX FORM** | 206 | 241 | 35 |
| P04.C01 | Linear systems x_(n+1) = A*x_n + b_n | 206 | 241 | 35 |
| **P05** | **STABILITY THEORY: SCHUR-COHN, JURY, LYAPUNOV, LINEARISATION** | 241 | 291 | 50 |
| P05.C01 | Schur stability of polynomials (all roots in the open unit disc) | 241 | 254 | 13 |
| P05.C02 | Jury inequalities for low degrees (polynomial z**n + a_1*z**(n-1) + ... + a_n, monic) | 254 | 263 | 9 |
| P05.C03 | Stability regions of low-degree systems and conic sections | 263 | 267 | 4 |
| P05.C04 | Lyapunov functions, linearisation and invariance | 267 | 291 | 24 |
| **P06** | **NONLINEAR MAPS AND DISCRETE DYNAMICAL SYSTEMS** | 291 | 408 | 117 |
| P06.C01 | Orbits, fixed points, cycles and counting | 291 | 307 | 16 |
| P06.C02 | Logistic map f_r(x) = r*x*(1-x) and the quadratic family | 307 | 332 | 25 |
| P06.C03 | Feigenbaum universality, period doubling and renormalisation | 332 | 341 | 9 |
| P06.C04 | Lyapunov exponents, invariant measures and Frobenius-Perron operators | 341 | 363 | 22 |
| P06.C05 | Named maps of the plane and of the circle | 363 | 391 | 28 |
| P06.C06 | Conjugacies with exact examples and invariants | 391 | 408 | 17 |
| **P07** | **BOUNDARY VALUE PROBLEMS, DISCRETE GREEN FUNCTIONS, STURM-LIOUVILLE AND JACOBI MATRICES** | 408 | 465 | 57 |
| P07.C01 | General linear boundary value problems | 408 | 416 | 8 |
| P07.C02 | Constant-coefficient problems and exact Green functions | 416 | 428 | 12 |
| P07.C03 | Sturm-Liouville difference operators and discrete Sturm theory | 428 | 443 | 15 |
| P07.C04 | Jacobi matrices, orthogonal polynomials and the three-term recurrence | 443 | 465 | 22 |
| **P08** | **DISCRETE RICCATI, LYAPUNOV AND SYLVESTER EQUATIONS (CONTROL)** | 465 | 486 | 21 |
| P08.C01 | Discrete algebraic Riccati equation (DARE) and LQR | 465 | 486 | 21 |
| **P09** | **DELAY, VOLTERRA AND FRACTIONAL DIFFERENCE EQUATIONS** | 486 | 517 | 31 |
| P09.C01 | Delay difference equations | 486 | 495 | 9 |
| P09.C02 | Volterra difference equations and resolvents | 495 | 506 | 11 |
| P09.C03 | Fractional difference equations (definitions and identities) | 506 | 517 | 11 |
| **P10** | **LINEAR RECURRENCES OVER RINGS AND FINITE FIELDS** | 517 | 556 | 39 |
| P10.C01 | Linear recurring sequences over a field and polynomial order | 517 | 541 | 24 |
| P10.C02 | Periods modulo m (Pisano, linear congruential and matrix recurrences) | 541 | 556 | 15 |
| **P11** | **DIFFERENCE EQUATIONS FROM DISCRETISATIONS OF ODES** | 556 | 623 | 67 |
| P11.C01 | One-step methods on the Dahlquist test equation y' = lambda*y (z = h*lambda) | 556 | 571 | 15 |
| P11.C02 | Pade approximants of the exponential and A-stability | 571 | 582 | 11 |
| P11.C03 | Linear multistep methods as difference equations | 582 | 612 | 30 |
| P11.C04 | Behaviour of discretisations of nonlinear ODEs and exact schemes | 612 | 623 | 11 |
| **P12** | **DISCRETE ANALOGUES OF SPECIAL FUNCTIONS AND RECURRENCE STABILITY** | 623 | 655 | 32 |
| P12.C01 | Discrete exponential, trigonometric and hyperbolic functions (forward difference) | 623 | 628 | 5 |
| P12.C02 | Three-term recurrences of special functions | 628 | 641 | 13 |
| P12.C03 | Minimal solutions, Miller's algorithm and the stability of forward and backward recurrence | 641 | 655 | 14 |
| **P13** | **MATRIX POWERS, NONLINEAR AND FULL-HISTORY RECURRENCES, CONTINUED FRACTIONS** | 655 | 707 | 52 |
| P13.C01 | Closed forms of matrix powers (solutions of X_(n+1) = A*X_n) | 655 | 676 | 21 |
| P13.C02 | Nonlinear recurrences with closed forms, integrality and constants | 676 | 691 | 15 |
| P13.C03 | Continued fractions, Pell equations and algorithmic recurrences | 691 | 707 | 16 |
| **P14** | **DISCRETE MODELS: POPULATION, ECONOMICS, SIGNALS AND ITERATION ERROR** | 707 | 735 | 28 |
| P14.C01 | Population and ecological maps | 707 | 715 | 8 |
| P14.C02 | Economic and financial models | 715 | 724 | 9 |
| P14.C03 | Error recurrences of iterative methods (difference equations on log-errors) | 724 | 735 | 11 |
| **P15** | **MORE MAPS, JULIA SETS, DIMENSIONS AND TRANSITION SCALINGS** | 735 | 762 | 27 |
| P15.C01 | Further named maps and exact facts | 735 | 746 | 11 |
| P15.C02 | Transitions: intermittency, crises and universal scalings | 746 | 752 | 6 |
| P15.C03 | Julia and Mandelbrot special parameters | 752 | 762 | 10 |
| **P16** | **ADDITIONAL BOUNDARY VALUE, GREEN FUNCTION AND ORTHOGONAL POLYNOMIAL FACTS** | 762 | 785 | 23 |
| P16.C01 | Explicit inverses, boundary-condition spectra and Green functions | 762 | 773 | 11 |
| P16.C02 | Orthogonal polynomial extras and special Jacobi matrices | 773 | 785 | 12 |
| **P17** | **TABLES: FINITE-FIELD SEQUENCES, GENERATORS AND PERIODS** | 785 | 802 | 17 |
| P17.C01 | Core Rules | 785 | 802 | 17 |
| **P18** | **MORE EXACT SOLUTIONS: P-RECURSIVE SEQUENCES, LINEAR RECURRENCES AND WORKED EXAMPLES** | 802 | 845 | 43 |
| P18.C01 | P-recursive sequences with sum formulas | 802 | 813 | 11 |
| P18.C02 | Linear recurrences: Horadam family, polynomial families and operations | 813 | 828 | 15 |
| P18.C03 | Worked examples with exact solutions | 828 | 845 | 17 |
| **P19** | **COMPUTED DATA: LOGISTIC WINDOWS, PERIODIC POINTS, ITERATION MATRICES AND FURTHER METHOD CONSTANTS** | 845 | 900 | 55 |
| P19.C01 | Logistic-map windows and explicit periodic orbits | 845 | 863 | 18 |
| P19.C02 | Iteration matrices of linear solvers (difference systems x_(k+1) = M*x_k + c) | 863 | 871 | 8 |
| P19.C03 | Further method constants and amplification factors | 871 | 890 | 19 |
| P19.C04 | Difference equations that define special functions | 890 | 900 | 10 |
| **P20** | **SLOW CONVERGENCE, UNSTABLE RECURRENCES, CHAINS, CYCLOTOMIC PERIODS AND WORKED STABILITY CASES** | 900 | 940 | 40 |
| P20.C01 | Parabolic fixed points and slow asymptotics | 900 | 908 | 8 |
| P20.C02 | Unstable recurrences in floating point (forward direction fails) | 908 | 912 | 4 |
| P20.C03 | Markov chain and random walk recurrences | 912 | 917 | 5 |
| P20.C04 | Cyclotomic factorisation and periods | 917 | 925 | 8 |
| P20.C05 | Worked stability cases (monic polynomial, spectral radius computed from the roots) | 925 | 934 | 9 |
| P20.C06 | Further particular solutions with polynomial forcing | 934 | 940 | 6 |
| **P21** | **EXACT ITERATIONS, Z-DOMAIN FORM, FIBONACCI IDENTITIES AND SEQUENCE TABLES** | 940 | 989 | 49 |
| P21.C01 | Exactly solvable iterations and classical fixed-point iterations | 940 | 951 | 11 |
| P21.C02 | Z-domain form of difference equations (pointers to the Z-transform catalogs) | 951 | 960 | 9 |
| P21.C03 | More Jury table rows (explicit definitions for degrees 4 and 5, a_0 = 1 monic) | 960 | 964 | 4 |
| P21.C04 | More Fibonacci and Lucas identities and sums | 964 | 978 | 14 |
| P21.C05 | First terms of named sequences (starting at index 0 unless noted) | 978 | 989 | 11 |
| **P22** | **FOUNDATIONS: EXISTENCE, CONTINUITY, EQUIVALENT FORMS, RATIO RECURRENCES AND VALUE TABLES** | 989 | 1034 | 45 |
| P22.C01 | Foundations of difference equations | 989 | 1004 | 15 |
| P22.C02 | Ratio recurrences (hypergeometric terms) of probability distributions | 1004 | 1011 | 7 |
| P22.C03 | Values of classical polynomial families at special points | 1011 | 1016 | 5 |
| P22.C04 | First terms of further sequences (index starting at 0 unless noted) | 1016 | 1024 | 8 |
| P22.C05 | Special cases of the Lucas sequences U_n(P,Q) and V_n(P,Q) | 1024 | 1034 | 10 |
| **P23** | **FALLBACK AND APPROXIMATION METHODS: DIFFERENCE EQUATIONS** | 1034 | 1161 | 127 |
| P23.C01 | Diagnosis: choosing a method when no catalog formula applies | 1034 | 1043 | 9 |
| P23.C02 | Minimal solutions, Miller, Olver and continued fractions | 1043 | 1054 | 11 |
| P23.C03 | Fast evaluation of C-finite and P-recursive sequences | 1054 | 1068 | 14 |
| P23.C04 | Asymptotic and extrapolation methods for recurrences | 1068 | 1077 | 9 |
| P23.C05 | Recurrence identification and parameter recovery | 1077 | 1086 | 9 |
| P23.C06 | Structured solvers for banded, Toeplitz and cyclic systems from difference equations | 1086 | 1099 | 13 |
| P23.C07 | Long-time simulation of maps with error control | 1099 | 1113 | 14 |
| P23.C08 | Invariant measures, transfer operators and Ulam-type methods | 1113 | 1122 | 9 |
| P23.C09 | Periodic orbits, continuation and bifurcation computation for maps | 1122 | 1134 | 12 |
| P23.C10 | Stability-preserving discretisation and the recurrences of ODE solvers | 1134 | 1144 | 10 |
| P23.C11 | Certification, error control and software-independent routines | 1144 | 1150 | 6 |
| P23.C12 | Counterexamples and failure cases | 1150 | 1161 | 11 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `difference-equations.md`, 1709 lines, SHA-256 `d61b6d9b5be1356767e2f5ab42070d3909e7718c8cd2195a7d8a8e650e7b4e92` |
| Table rows parsed | 661 |
| Rule lines parsed | 500 |
| **Leaves emitted below** | **1161** |
| Source pipe-lines accounted for | 863 = 661 rows + 500 rule rows + 53 header rows + 53 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1161 of 1161 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — FIRST-ORDER DIFFERENCE EQUATIONS  (leaves 0..57)


#### P01.C01 First-order linear equations (exact solutions)  (leaves 0..30, 31 leaves)

> Scope: Difference equations, the discrete analogue of ODEs (sequence equations x_(n+1) = F(n, x_n), recurrences and maps): first-order linear, Bernoulli-type, Moebius/Riccati, logistic and exactly solvable nonlinear equations; linear equations of order k with constant coefficients (characteristic roots in all cases, undetermined coefficients with resonance, variation of parameters, annihilators, Cauchy function, Casoratian and Abel identity, periodic coefficients and Floquet); variable-coefficient linear equations (reduction of order, operator factorisation, hypergeometric solutions, Petkovsek/Hyper, Poincare-Perron, Birkhoff-Adams); systems and matrix form (Jordan solutions, spectral radius, discrete Lyapunov equation); stability theory (Schur-Cohn and Jury tables for degrees 1-5, Lyapunov functions, linearisation, Hartman-Grobman, LaSalle); nonlinear maps and discrete dynamical systems (logistic, tent, Henon, Chirikov standard map, Ricker, Gauss, quadratic family, Sharkovskii, Feigenbaum, bifurcations with exact parameter values, Lyapunov exponents, invariant measures, Li-Yorke chaos, conjugacies); boundary value problems and discrete Green functions, Sturm-Liouville difference operators and discrete Sturm theory, Jacobi matrices and orthogonal polynomials; discrete Riccati (DARE), Lyapunov and Sylvester equations; delay and Volterra difference equations; fractional difference equations; linear recurrences over rings and finite fields (LFSR, Berlekamp-Massey, Pisano periods); difference equations from discretisation (Euler, Runge-Kutta, linear multistep with root condition, A-stability, Mickens exact schemes); discrete analogues of special functions and recurrence stability (Miller, Olver, Gautschi); and a closing part of fallback and approximation methods (numerical solution of recurrences, minimal solutions, binary splitting, WKB, validated orbits, Ulam, continuation, structured solvers). Notation: x_n sequences, E shift, Delta forward difference, rho spectral radius, ** powers.

| ord | key | kind | expression | Solution and conditions |
|---:|:---|:---|:---|:---|
| | | | **Homogeneous** | |
| 0 | `86c8c285` | `Row` | `x_(n+1) = a_n*x_n` | `x_n = x_0*prod_(k=0..n-1) a_k (empty product 1); one free constant x_0` |
| 1 | `53a00434` | `Row` | `x_(n+1) = a*x_n` | `x_n = a**n*x_0; tends to 0 iff abs(a) < 1, bounded iff abs(a) <= 1, alternates sign iff a < 0` |
| 2 | `788353ca` | `Row` | `x_(n+1) = (n+1)*x_n` | `x_n = n!*x_0` |
| 3 | `cde326f7` | `Row` | `x_(n+1) = (n+a)/(n+b)*x_n` | `x_n = x_0*(a)_n/(b)_n with Pochhammer symbols (a)_n = a*(a+1)*...*(a+n-1); equals x_0*Gamma(n+a)*Gamma(b)/(Gamma(a)*Gamma(n+b)) when a,b are not nonpositive integers; requires b not in {0,-1,-2,...}` |
| 4 | `a38024aa` | `Row` | `x_(n+1) = (-1)**n*x_n` | `x_n = x_0*(-1)**(n*(n-1)/2)` |
| | | | **Nonhomogeneous** | |
| 5 | `fd496d31` | `Row` | `x_(n+1) = a_n*x_n + b_n` | `x_n = x_0*prod_(k=0..n-1) a_k + sum_(k=0..n-1) b_k*prod_(j=k+1..n-1) a_j (variation of constants; empty product 1)` |
| 6 | `91df637b` | `Row` | `x_(n+1) = a*x_n + b, a != 1` | `x_n = a**n*(x_0 - b/(1-a)) + b/(1-a); fixed point b/(1-a), globally stable iff abs(a) < 1` |
| 7 | `3ebc96b4` | `Row` | `x_(n+1) = x_n + b` | `x_n = x_0 + n*b (arithmetic progression, the case a = 1)` |
| 8 | `d40dfb38` | `Row` | `x_(n+1) = a*x_n + b_n` | `x_n = a**n*x_0 + sum_(k=0..n-1) a**(n-1-k)*b_k (discrete convolution of a**m with b)` |
| 9 | `48c67f95` | `Row` | `x_(n+1) = a*x_n + c*n + d` | `particular solution p*n + q with p = c/(1-a), q = (d - p)/(1-a) (a != 1); for a = 1 the particular solution is c*n*(n-1)/2 + d*n` |
| 10 | `9be68f0b` | `Row` | `x_(n+1) = a*x_n + c*r**n, r != a` | `particular solution c*r**n/(r - a); for r = a it is c*n*a**(n-1) (resonance)` |
| 11 | `3b3e6d97` | `Row` | `x_(n+1) = a*x_n + c*cos(n*phi)` | `particular solution Re(c*e**(i*n*phi)/(e**(i*phi) - a)) (a != e**(i*phi), real a)` |
| 12 | `10b5821d` | `Row` | `x_(n+1) = a*x_n + n*r**n` | `particular solution r**n*(p*n + q) with p = 1/(r-a), q = -r/(r-a)**2 (r != a)` |
| 13 | `591b634d` | `Row` | `x_(n+1) = x_n + b_n` | `x_n = x_0 + sum_(k=0..n-1) b_k (indefinite summation; see the discrete summation catalog C02)` |
| 14 | `f09092cd` | `Row` | `x_(n+1) = n*x_n + b_n` | `x_n = (n-1)!*x_1 + sum_(k=1..n-1) b_k*(n-1)!/k! for n >= 1, x_1 = 0*x_0 + b_0` |
| 15 | `c0c72c33` | `Row` | `x_(n+1) = (n+1)*x_n + (n+1)!` | `x_n = n!*(x_0 + n)` |
| | | | **Rules** | |
| 16 | `08142b8d` | `Rule` | `Summation-factor method` | `multiply x_(n+1) = a_n*x_n + b_n by s_(n+1) = 1/prod_(k=0..n) a_k (all a_k != 0) to get Delta(s_n*x_n) = s_(n+1)*b_n, so x_n = (1/s_n)*(s_0*x_0 + sum_(k=0..n-1) s_(k+1)*b_k)` |
| 17 | `7e32bccb` | `Rule` | `Integrating-factor analogue` | `the product P_n = prod_(k<n) a_k plays the role of e**(integral a); the discrete analogue of the ODE general solution formula is x_n = P_n*(x_0 + sum_(k<n) b_k/P_(k+1))` |
| 18 | `8ec4e133` | `Rule` | `Linear first-order uniqueness` | `for x_(n+1) = a_n*x_n + b_n the initial value x_0 determines the whole forward solution; backward solution exists uniquely iff all a_n != 0` |
| 19 | `4cbc2237` | `Rule` | `Affine map composition: iterating x` | `a*x + b n times gives x -> a**n*x + b*(a**n - 1)/(a - 1) (a != 1) and x -> x + n*b (a = 1)` |
| 20 | `de1400ca` | `Rule` | `Fixed-point shift` | `with y_n = x_n - x* (x* = b/(1-a)), x_(n+1) = a*x_n + b becomes y_(n+1) = a*y_n (homogeneous), the discrete analogue of translating an equilibrium to the origin` |
| 21 | `e5a6f5cc` | `Rule` | `Convergence rate` | `for x_(n+1) = a*x_n + b with abs(a) < 1, abs(x_n - x*) = abs(a)**n*abs(x_0 - x*); the number of steps to reach tolerance eps is ceil(ln(abs(x_0 - x*)/eps)/ln(1/abs(a)))` |
| 22 | `63ce9403` | `Rule` | `Oscillation criterion` | `for real a < 0 the solution of x_(n+1) = a*x_n + b alternates around x*; for a > 0 it is monotone` |
| 23 | `108a576c` | `Rule` | `Cobweb model (supply-demand)` | `demand a_d - b_d*p_n = supply a_s + b_s*p_(n-1) (producers react to the previous price) gives p_n = (a_d - a_s)/b_d - (b_s/b_d)*p_(n-1) (b_d > 0, b_s > 0); converges to the equilibrium price iff b_s < b_d, is a 2-cycle iff b_s = b_d, diverges iff b_s > b_d` |
| 24 | `9c206a35` | `Rule` | `Compound interest with deposits: B_(n+1) = (1+r)*B_n + d` | `B_n = (1+r)**n*B_0 + d*((1+r)**n - 1)/r (r != 0)` |
| 25 | `747bca91` | `Rule` | `Loan amortisation` | `balance B_(n+1) = (1+r)*B_n - P with B_0 = L is repaid in N payments iff P = r*L/(1 - (1+r)**(-N)); balance B_n = L*(1+r)**n - P*((1+r)**n - 1)/r` |
| 26 | `5d1dd6f8` | `Rule` | `Newton sequence for a root of f(x) = x**2 - A` | `x_(n+1) = (x_n + A/x_n)/2 has closed form (x_n - sqrt(A))/(x_n + sqrt(A)) = ((x_0 - sqrt(A))/(x_0 + sqrt(A)))**(2**n) (A > 0, x_0 != -sqrt(A)), so the error is quadratically convergent` |
| 27 | `12c9c9ac` | `Rule` | `Newton for the reciprocal` | `x_(n+1) = x_n*(2 - A*x_n) has 1 - A*x_n = (1 - A*x_0)**(2**n); converges to 1/A iff abs(1 - A*x_0) < 1` |
| 28 | `265ff3e5` | `Rule` | `Heron cube-root analogue` | `Newton for x**3 = A is x_(n+1) = (2*x_n + A/x_n**2)/3, not Moebius (no closed form), but converges quadratically near cbrt(A)` |
| 29 | `4df76fe4` | `Rule` | `Halley iteration for sqrt` | `x_(n+1) = x_n*(x_n**2 + 3*A)/(3*x_n**2 + A) has (x_n - sqrt(A))/(x_n + sqrt(A)) = ((x_0 - sqrt(A))/(x_0 + sqrt(A)))**(3**n)` |
| 30 | `e2548b64` | `Rule` | `Arithmetic-geometric mean` | `the pair a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n) (a_0 >= b_0 > 0) is a nonlinear two-dimensional system with common limit M(a_0,b_0); exactly a_(n+1) - b_(n+1) = (a_n - b_n)**2/(2*(sqrt(a_n) + sqrt(b_n))**2), hence quadratic convergence` |


#### P01.C02 Moebius and Riccati-type first-order equations  (leaves 31..51, 21 leaves)

| ord | key | kind | expression | Solution and conditions |
|---:|:---|:---|:---|:---|
| | | | **Moebius (linear fractional) recurrence** | |
| 31 | `73a0a618` | `Row` | `x_(n+1) = (a*x_n + b)/(c*x_n + d), a*d - b*c != 0` | `with x_n = u_n/v_n and (u_(n+1), v_(n+1)) = M*(u_n, v_n), M = [[a,b],[c,d]], so x_n = (M**n applied to x_0) as a projective action; solution of a linear second-order system` |
| 32 | `da22aced` | `Row` | `fixed points p,q of the Moebius map (c != 0, discriminant (a-d)**2 + 4*b*c != 0)` | `p,q = ((a-d) +- sqrt((a-d)**2 + 4*b*c))/(2*c); (x_n - p)/(x_n - q) = k**n*(x_0 - p)/(x_0 - q) with multiplier k = (a - c*p)/(a - c*q) (= ratio of the eigenvalues of M)` |
| 33 | `4a19dde8` | `Row` | `double fixed point p ((a-d)**2 + 4*b*c = 0, c != 0)` | `1/(x_n - p) = 1/(x_0 - p) + n*c/(a - c*p) (parabolic case, sublinear convergence like 1/n)` |
| 34 | `beb21a01` | `Row` | `c = 0 (affine case)` | `x_(n+1) = (a*x_n + b)/d reduces to the first-order affine equation with multiplier a/d` |
| 35 | `425e2dd4` | `Row` | `x_(n+1) = 1/(1 + x_n)` | `for x_0 = 1, x_n = F_(n+1)/F_(n+2) (Fibonacci ratios); fixed points (sqrt(5) - 1)/2 (attracting, multiplier -phi**-2) and -phi (repelling, multiplier -phi**2); converges to 1/phi = 0.6180339887 for every x_0 >= 0` |
| 36 | `4fde73f5` | `Row` | `x_(n+1) = 1 + 1/x_n` | `for x_0 = 1, x_n = F_(n+2)/F_(n+1); converges to phi = (1+sqrt(5))/2 for every x_0 > 0 (multiplier at phi is -phi**-2)` |
| 37 | `1157d67e` | `Row` | `x_(n+1) = x_n/(1 + b*x_n)` | `1/x_n = 1/x_0 + n*b, so x_n = x_0/(1 + n*b*x_0) (b != 0, x_0 != -1/(n*b) for all n; the discrete analogue of x' = -b*x**2)` |
| 38 | `a6ea6a87` | `Row` | `Beverton-Holt: x_(n+1) = R*x_n/(1 + (R-1)*x_n/K) (R > 0, K > 0, x_0 > 0)` | `x_n = K*x_0*R**n/(K + (R**n - 1)*x_0); converges to K if R > 1 and to 0 if R < 1; monotone (discrete logistic with no oscillation)` |
| 39 | `ec829171` | `Row` | `Discrete Riccati x_(n+1) = (a_n*x_n + b_n)/(c_n*x_n + d_n)` | `substitute x_n = u_n/v_n: u_(n+1) = a_n*u_n + b_n*v_n, v_(n+1) = c_n*u_n + d_n*v_n (linear system, solution by products of 2x2 matrices)` |
| 40 | `0a678b21` | `Row` | `General scalar Riccati x_(n+1)*x_n + a_n*x_(n+1) + b_n*x_n + c_n = 0` | `solved for x_(n+1) = -(b_n*x_n + c_n)/(x_n + a_n): Moebius form with matrix [[-b_n,-c_n],[1,a_n]], hence reduces to the linear system above` |
| | | | **Bernoulli-type and power equations** | |
| 41 | `1cebf768` | `Row` | `x_(n+1) = a*x_n**k (a > 0, x_0 > 0, k != 1)` | `ln x_n = k**n*ln x_0 + ln(a)*(k**n - 1)/(k - 1); x_n = a**((k**n-1)/(k-1))*x_0**(k**n)` |
| 42 | `2cccb1ba` | `Row` | `x_(n+1) = a_n*x_n**k` | `y_n = ln x_n satisfies the linear equation y_(n+1) = k*y_n + ln a_n (x_n > 0, a_n > 0)` |
| 43 | `0c4c5076` | `Row` | `x_(n+1) = a*x_n + b*x_n**k (k != 0,1)` | `no closed form in general (the discrete Bernoulli equation is not reducible as in the ODE case); only special parameter families (logistic r = 4, r = -2 type) are exactly solvable` |
| 44 | `aea8c7c9` | `Row` | `x_(n+1) = x_n**2` | `x_n = x_0**(2**n): to 0 if abs(x_0) < 1, to infinity if abs(x_0) > 1, fixed at 1 if abs(x_0) = 1` |
| 45 | `959332ca` | `Row` | `x_(n+1) = x_n**2 + c, c = -2` | `x_n = z**(2**n) + z**(-2**n) when x_0 = z + 1/z (z complex nonzero); for x_0 = 2*cos(t) gives x_n = 2*cos(2**n*t)` |
| 46 | `687f1c83` | `Row` | `x_(n+1) = 2*x_n**2 - 1` | `x_n = cos(2**n*arccos(x_0)) = T_(2**n)(x_0) for abs(x_0) <= 1, and cosh(2**n*arccosh(x_0)) for x_0 >= 1 (Chebyshev doubling)` |
| 47 | `f7dabb17` | `Row` | `x_(n+1) = 4*x_n*(1 - x_n) (logistic, r = 4)` | `x_n = sin(2**n*theta)**2 where x_0 = sin(theta)**2 (theta = arcsin(sqrt(x_0)) real for x_0 in [0,1]); also x_n = (1 - cos(2**n*arccos(1 - 2*x_0)))/2` |
| 48 | `f4ef30fd` | `Row` | `x_(n+1) = x_n**3 - 3*x_n` | `x_n = z**(3**n) + z**(-3**n) when x_0 = z + 1/z (Chebyshev-type tripling, D_3 = Dickson polynomial)` |
| 49 | `93b44af2` | `Row` | `x_(n+1) = 2*T_k(x_n/2) (Dickson polynomial D_k(x,1) of degree k >= 2)` | `x_n = z**(k**n) + z**(-k**n) when x_0 = z + 1/z (generalises the cases k = 2, 3 above; D_k(z + 1/z, 1) = z**k + z**(-k))` |
| 50 | `6e55a0e5` | `Row` | `Lucas-Lehmer: s_(n+1) = s_n**2 - 2, s_0 = 4` | `s_n = w**(2**n) + w**(-2**n) with w = 2 + sqrt(3); M_p = 2**p - 1 is prime iff s_(p-2) is divisible by M_p (p odd prime)` |
| 51 | `c27eb2fd` | `Row` | `Logistic change of variable (Euler to logistic map)` | `x_(n+1) = x_n + r*x_n*(1 - x_n/K) becomes u_(n+1) = (1+r)*u_n*(1 - u_n) under u = r*x/((1+r)*K) (r > 0 fixed)` |


#### P01.C03 Exactly solvable chaos and sequences with explicit orbits  (leaves 52..57, 6 leaves)

| ord | key | kind | expression | Explicit orbit and property |
|---:|:---|:---|:---|:---|
| | | | **Closed-form chaotic orbits** | |
| 52 | `f3e85cbf` | `Row` | `Tent map T(y) = 1 - abs(2*y - 1) on [0,1]` | `conjugate to the logistic map r = 4 through x = sin(pi*y/2)**2 (y -> T(y) corresponds to x -> 4*x*(1-x)); orbit y_n = (2/pi)*arcsin(abs(sin(2**n*theta))) with y_0 = 2*theta/pi, theta in [0,pi/2]` |
| 53 | `26071721` | `Row` | `Doubling map x -> 2*x mod 1` | `x_n = frac(2**n*x_0); the binary shift on digits; rational x_0 = p/q are eventually periodic, irrationals never` |
| 54 | `6726990a` | `Row` | `Gauss map x -> frac(1/x)` | `x_n = [0; a_(n+1), a_(n+2),...] continued-fraction shift; eventually periodic iff x_0 is a quadratic irrational (Lagrange)` |
| 55 | `ec567fdb` | `Row` | `Beta map x -> beta*x mod 1 (beta > 1)` | `x_n = frac(beta*x_(n-1)); invariant density is the Parry density; entropy ln(beta)` |
| 56 | `1dea7836` | `Row` | `Mandelbrot c = -2 on [-2,2]` | `z -> z**2 - 2 conjugate to the doubling map via z = 2*cos(2*pi*t)` |
| 57 | `85a65a30` | `Row` | `Arnold cat map (x,y) -> (2*x + y, x + y) mod 1` | `all rational points are periodic; on the grid (Z_N)**2 the period is Pi(N)/2 for N > 2 where Pi(N) is the Pisano period (the matrix is the square of [[1,1],[1,0]]); eigenvalues phi**2 and phi**-2, topological entropy 2*ln(phi)` |


### Part P02 — LINEAR EQUATIONS OF ORDER K WITH CONSTANT COEFFICIENTS  (leaves 58..156)


#### P02.C01 Characteristic equation and general solution  (leaves 58..83, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 58 | `889f754b` | `Rule` | `Setting` | `the equation x_(n+k) + c_(k-1)*x_(n+k-1) + ... + c_0*x_n = f_n (c_0 != 0 so the recurrence runs both ways) has solution set an affine space over the k-dimensional space of solutions of the homogeneous equation; the characteristic polynomial is p(lambda) = lambda**k + c_(k-1)*lambda**(k-1) + ... + c_0` |
| 59 | `d4df785c` | `Rule` | `Existence and uniqueness` | `for given f_n and any initial values x_0,...,x_(k-1) there is exactly one sequence solving the equation for n >= 0 (and for all n in Z when c_0 != 0)` |
| 60 | `015cd23a` | `Rule` | `Distinct roots` | `if p has distinct roots lambda_1,...,lambda_k then the general homogeneous solution is x_n = sum_(j=1..k) C_j*lambda_j**n (C_j complex constants fixed by x_0..x_(k-1) through a Vandermonde system with determinant prod_(i<j)(lambda_j - lambda_i) != 0)` |
| 61 | `280c178c` | `Rule` | `Repeated roots` | `a root lambda of multiplicity m != 0 contributes the m solutions n**j*lambda**n, j = 0..m-1 (equivalently binomial(n,j)*lambda**(n-j)), so x_n = sum over roots of lambda**n*(polynomial of degree m-1 in n)` |
| 62 | `59efae24` | `Rule` | `Zero roots` | `if lambda = 0 is a root of multiplicity m (c_0 = ... = c_(m-1) = 0) its solutions are the m finitely supported sequences delta_(n,j) (j < m); every solution agrees for n >= m with a solution of the equation of order k - m obtained by dividing p by lambda**m` |
| 63 | `1e711f40` | `Rule` | `Complex conjugate roots` | `for real coefficients and roots r*e**(+-i*theta) (r > 0) the real solutions are r**n*cos(n*theta) and r**n*sin(n*theta); with multiplicity m they are n**j*r**n*cos(n*theta), n**j*r**n*sin(n*theta), j = 0..m-1` |
| 64 | `df571c96` | `Rule` | `Amplitude-phase form` | `r**n*(A*cos(n*theta) + B*sin(n*theta)) = R*r**n*cos(n*theta - phi) with R = sqrt(A**2 + B**2), tan(phi) = B/A` |
| 65 | `7b287d51` | `Rule` | `Second-order real case x_(n+2) + a*x_(n+1) + b*x_n = 0 (b != 0)` | `discriminant D = a**2 - 4*b; D > 0: C_1*l_1**n + C_2*l_2**n with l = (-a +- sqrt(D))/2; D = 0: (C_1 + C_2*n)*(-a/2)**n; D < 0: (sqrt(b))**n*(C_1*cos(n*theta) + C_2*sin(n*theta)) with cos(theta) = -a/(2*sqrt(b))` |
| 66 | `818b876e` | `Rule` | `Second-order initial value solution` | `for distinct roots l_1,l_2, x_n = ((x_1 - l_2*x_0)*l_1**n + (l_1*x_0 - x_1)*l_2**n)/(l_1 - l_2); for a double root l, x_n = l**n*x_0 + n*l**(n-1)*(x_1 - l*x_0)` |
| 67 | `aa817633` | `Rule` | `Impulse response` | `G_n = sum_(j=1..k) lambda_j**n/p'(lambda_j) (distinct roots) is the unique solution with G_0 = ... = G_(k-2) = 0, G_(k-1) = 1; in general G_n = h_(n-k+1)(lambda_1,...,lambda_k), the complete homogeneous symmetric polynomial of degree n-k+1 in the roots` |
| 68 | `36d3f332` | `Rule` | `Lagrange identity` | `sum_(j=1..k) lambda_j**m/p'(lambda_j) = 0 for m = 0..k-2 and = 1 for m = k-1 (distinct roots), which proves the impulse-response initial values` |
| 69 | `b599c3a6` | `Rule` | `Complete symmetric functions` | `h_m(lambda_1..lambda_k) satisfies the homogeneous recurrence in m with h_0 = 1, h_(-1) = ... = h_(-k+1) = 0 and generating function sum_m h_m*z**m = 1/prod_j (1 - lambda_j*z) = 1/(1 + c_(k-1)*z + ... + c_0*z**k)` |
| 70 | `1b7ef51e` | `Rule` | `Power sums` | `p_n = sum_j lambda_j**n (roots with multiplicity) satisfies the same recurrence for n >= 0 with p_0 = k and p_1..p_(k-1) from the Newton-Girard identities; examples are the Lucas numbers for lambda**2 - lambda - 1` |
| 71 | `708f3d5c` | `Rule` | `Newton-Girard identities` | `p_m + c_(k-1)*p_(m-1) + ... + c_(k-m+1)*p_1 + m*c_(k-m) = 0 for 1 <= m <= k (with c_k = 1)` |
| 72 | `c3ac3a7c` | `Rule` | `Companion matrix` | `the state vector X_n = (x_n,...,x_(n+k-1)) obeys X_(n+1) = C*X_n with C the companion matrix of p, whose characteristic polynomial is p(lambda) and minimal polynomial is also p; hence x_n = e_1**T*C**n*X_0 and p(C) = 0 (Cayley-Hamilton)` |
| 73 | `dd929bf2` | `Rule` | `Order of the minimal recurrence` | `a sequence satisfies some linear recurrence of order at most k iff the infinite Hankel matrix (x_(i+j)) has rank at most k (Kronecker); the minimal order equals the rank` |
| 74 | `11b217f6` | `Rule` | `Generating-function form` | `sum_(n>=0) x_n*z**n = N(z)/Q(z) with Q(z) = 1 + c_(k-1)*z + ... + c_0*z**k = z**k*p(1/z) and deg N < k (homogeneous case); the roots of Q are 1/lambda_j (solving by the Z-transform: see the Z-transform and inverse Z-transform catalogs)` |
| 75 | `50fd56f5` | `Rule` | `Dominant-root asymptotics: if lambda_1 is a simple root of strictly largest modulus and its coefficient is nonzero then x_n ~ C_1*lambda_1**n and x_(n+1)/x_n` | `lambda_1; for a root of multiplicity m and largest modulus x_n ~ C*n**(m-1)*lambda_1**n` |
| 76 | `ab61bc21` | `Rule` | `Boundedness` | `all solutions of the homogeneous equation are bounded for n >= 0 iff every root satisfies abs(lambda) <= 1 and roots with abs(lambda) = 1 are simple; they all tend to 0 iff every root has abs(lambda) < 1` |
| 77 | `f5276fc8` | `Rule` | `Periodic solutions` | `a nonzero solution is periodic with period N iff it is a combination of simple roots that are N-th roots of unity; the equation has a nonconstant periodic solution iff p has a root of unity as a simple root` |
| 78 | `dd685341` | `Rule` | `Reflection symmetry: if p is self-reciprocal (palindromic up to sign) the equation is invariant under n` | `-n, and its roots come in pairs lambda, 1/lambda (e.g. Chebyshev recurrence)` |
| 79 | `b7061b39` | `Rule` | `Skolem-Mahler-Lech theorem` | `for a linear recurrence sequence over a field of characteristic 0 the set of n with x_n = 0 is a finite union of arithmetic progressions together with a finite set` |
| 80 | `2f4cc75d` | `Rule` | `Skolem problem` | `deciding whether a given rational linear recurrence has a zero term is decidable for order at most 4 and open in general` |
| 81 | `94c56368` | `Rule` | `Minimal polynomial identification` | `given 2k terms of a sequence, solving the k x k Hankel system with rank k gives the unique minimal recurrence (algorithmic form: Berlekamp-Massey, see the finite-field part)` |
| 82 | `7e90275d` | `Rule` | `Binomial basis for the case lambda = 1` | `the solutions of (E - 1)**k x = 0 are exactly the polynomial sequences of degree at most k-1, with x_n = sum_(j=0..k-1) binomial(n,j)*Delta**j x_0 (Newton forward formula)` |
| 83 | `a7eff47c` | `Rule` | `Constant coefficient equation as polynomial in the shift` | `p(E)x = f with Ex_n = x_(n+1); p(E) = prod_j (E - lambda_j) and the factors commute, so ker p(E) is the direct sum of the kernels of the coprime factors (E - lambda_j)**m_j` |


#### P02.C02 Named linear recurrences with closed forms  (leaves 84..106, 23 leaves)

| ord | key | kind | expression | Characteristic polynomial, closed form, constants |
|---:|:---|:---|:---|:---|
| | | | **Fibonacci and Lucas family** | |
| 84 | `35b67ee3` | `Row` | `Fibonacci F_(n+2) = F_(n+1) + F_n, F_0 = 0, F_1 = 1` | `lambda**2 - lambda - 1; F_n = (phi**n - psi**n)/sqrt(5), phi = (1+sqrt(5))/2 = 1.6180339887, psi = (1-sqrt(5))/2 = -0.6180339887; F_n = round(phi**n/sqrt(5)) for n >= 0` |
| 85 | `4d74ccab` | `Row` | `Lucas L_(n+2) = L_(n+1) + L_n, L_0 = 2, L_1 = 1` | `same polynomial; L_n = phi**n + psi**n = F_(n-1) + F_(n+1); L_n = round(phi**n) for n >= 2` |
| 86 | `be1305f2` | `Row` | `Pell P_(n+2) = 2*P_(n+1) + P_n, P_0 = 0, P_1 = 1` | `lambda**2 - 2*lambda - 1; P_n = ((1+sqrt(2))**n - (1-sqrt(2))**n)/(2*sqrt(2)); dominant root 1 + sqrt(2) = 2.4142135624` |
| 87 | `fd22e1e7` | `Row` | `Pell-Lucas (companion Pell) Q_(n+2) = 2*Q_(n+1) + Q_n, Q_0 = 2, Q_1 = 2` | `Q_n = (1+sqrt(2))**n + (1-sqrt(2))**n; satisfies Q_n**2 - 8*P_n**2 = 4*(-1)**n` |
| 88 | `e7dd915a` | `Row` | `Jacobsthal J_(n+2) = J_(n+1) + 2*J_n, J_0 = 0, J_1 = 1` | `lambda**2 - lambda - 2 = (lambda-2)*(lambda+1); J_n = (2**n - (-1)**n)/3` |
| 89 | `ee99cc9c` | `Row` | `Mersenne-type M_(n+1) = 3*M_n - 2*M_(n-1), M_0 = 0, M_1 = 1` | `lambda**2 - 3*lambda + 2; M_n = 2**n - 1` |
| | | | **Order three and four** | |
| 90 | `97ea6d95` | `Row` | `Padovan p_(n+3) = p_(n+1) + p_n, p_0 = p_1 = p_2 = 1` | `lambda**3 - lambda - 1; dominant real root the plastic number 1.3247179572 and two complex roots of modulus 0.8688369` |
| 91 | `6c424c46` | `Row` | `Perrin a_(n+3) = a_(n+1) + a_n, a_0 = 3, a_1 = 0, a_2 = 2` | `a_n = sum of the n-th powers of the three roots of lambda**3 - lambda - 1 (power sums); if n is prime then n divides a_n` |
| 92 | `482b61ad` | `Row` | `Narayana cows c_(n+3) = c_(n+2) + c_n` | `lambda**3 - lambda**2 - 1; dominant root 1.4655712319` |
| 93 | `ffc58d74` | `Row` | `Tribonacci T_(n+3) = T_(n+2) + T_(n+1) + T_n` | `lambda**3 - lambda**2 - lambda - 1; dominant root 1.8392867552 (the tribonacci constant)` |
| 94 | `2b505d6a` | `Row` | `Tetranacci t_(n+4) = t_(n+3) + t_(n+2) + t_(n+1) + t_n` | `lambda**4 - lambda**3 - lambda**2 - lambda - 1; dominant root 1.9275619755` |
| 95 | `d80c68d9` | `Row` | `k-step Fibonacci` | `lambda**k - lambda**(k-1) - ... - 1 = 0; the dominant root is the unique positive root, lies in (2 - 2**(1-k), 2) and tends to 2 as k grows` |
| | | | **Chebyshev and Lucas sequences** | |
| 96 | `702a2551` | `Row` | `Chebyshev first kind T_(n+1) = 2*x*T_n - T_(n-1), T_0 = 1, T_1 = x` | `lambda**2 - 2*x*lambda + 1; roots x +- sqrt(x**2 - 1); T_n(cos t) = cos(n*t)` |
| 97 | `83fb88ec` | `Row` | `Chebyshev second kind U_(n+1) = 2*x*U_n - U_(n-1), U_0 = 1, U_1 = 2*x` | `same polynomial; U_n(cos t) = sin((n+1)*t)/sin(t)` |
| 98 | `ff650b3a` | `Row` | `Lucas sequence U_n(P,Q): U_(n+2) = P*U_(n+1) - Q*U_n, U_0 = 0, U_1 = 1` | `roots alpha,beta = (P +- sqrt(D))/2, D = P**2 - 4*Q; U_n = (alpha**n - beta**n)/(alpha - beta) for D != 0 and U_n = n*(P/2)**(n-1) for D = 0` |
| 99 | `78e47251` | `Row` | `Lucas sequence V_n(P,Q): V_(n+2) = P*V_(n+1) - Q*V_n, V_0 = 2, V_1 = P` | `V_n = alpha**n + beta**n; identities V_n**2 - D*U_n**2 = 4*Q**n, U_(2n) = U_n*V_n, V_(2n) = V_n**2 - 2*Q**n` |
| 100 | `99caf885` | `Row` | `Lucas sequence divisibility` | `U_m divides U_n whenever m divides n; gcd(U_m,U_n) = U_(gcd(m,n)) when gcd(P,Q) = 1` |
| | | | **Polynomial and periodic sequences** | |
| 101 | `c04aead0` | `Row` | `Polynomial sequences of degree <= k-1` | `exactly the solutions of Delta**k x = 0, i.e. characteristic polynomial (lambda-1)**k` |
| 102 | `e31f252e` | `Row` | `x_(n+2) = x_n` | `lambda**2 - 1; x_n = A + B*(-1)**n (period 2)` |
| 103 | `c21853d7` | `Row` | `x_(n+3) = x_n` | `lambda**3 - 1; x_n = A + B*cos(2*pi*n/3) + C*sin(2*pi*n/3), period 3` |
| 104 | `46604722` | `Row` | `x_(n+N) = x_n` | `lambda**N - 1; solution space = N-periodic sequences, basis e**(2*pi*i*j*n/N), j = 0..N-1 (the DFT basis)` |
| 105 | `b61bfad5` | `Row` | `x_(n+2) = -x_n` | `lambda**2 + 1; x_n = A*cos(n*pi/2) + B*sin(n*pi/2), period 4` |
| 106 | `f851d164` | `Row` | `x_(n+1) = x_n + x_(n-1) with x_(-1) arbitrary` | `the Fibonacci recurrence extended backwards: F_(-n) = (-1)**(n+1)*F_n` |


#### P02.C03 Fibonacci and Lucas identities (solutions of the recurrence)  (leaves 107..119, 13 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Fibonacci identities** | |
| 107 | `9f69c79f` | `Row` | `Cassini` | `F_(n+1)*F_(n-1) - F_n**2 = (-1)**n` |
| 108 | `9faffb3d` | `Row` | `Catalan` | `F_n**2 - F_(n+r)*F_(n-r) = (-1)**(n-r)*F_r**2` |
| 109 | `5a6a934f` | `Row` | `d'Ocagne` | `F_m*F_(n+1) - F_(m+1)*F_n = (-1)**n*F_(m-n)` |
| 110 | `ceaeb009` | `Row` | `Addition` | `F_(m+n) = F_m*F_(n+1) + F_(m-1)*F_n` |
| 111 | `466d9483` | `Row` | `Doubling` | `F_(2n) = F_n*L_n and F_(2n+1) = F_n**2 + F_(n+1)**2` |
| 112 | `2d245520` | `Row` | `Sum of terms` | `sum_(i=0..n) F_i = F_(n+2) - 1; sum_(i=0..n) F_i**2 = F_n*F_(n+1)` |
| 113 | `a186180a` | `Row` | `Odd-index sum` | `sum_(i=1..n) F_(2i-1) = F_(2n); even-index sum sum_(i=1..n) F_(2i) = F_(2n+1) - 1` |
| 114 | `e3580d6a` | `Row` | `Binet-Lucas link` | `L_n**2 - 5*F_n**2 = 4*(-1)**n and L_n = F_(n-1) + F_(n+1)` |
| 115 | `0a72fe7f` | `Row` | `Binomial sum` | `F_n = sum_(k=0..floor((n-1)/2)) binomial(n-1-k,k) (shallow diagonals of Pascal's triangle)` |
| 116 | `a4dfd12a` | `Row` | `Matrix form` | `[[1,1],[1,0]]**n = [[F_(n+1),F_n],[F_n,F_(n-1)]] (n >= 1), giving fast doubling F_(2n) = F_n*(2*F_(n+1) - F_n)` |
| 117 | `a0bd68bc` | `Row` | `GCD property` | `gcd(F_m,F_n) = F_(gcd(m,n))` |
| 118 | `43f3b184` | `Row` | `Zeckendorf` | `every positive integer is uniquely a sum of non-consecutive Fibonacci numbers F_k, k >= 2` |
| 119 | `86971c45` | `Row` | `Pythagorean` | `(F_n*F_(n+3))**2 + (2*F_(n+1)*F_(n+2))**2 = (F_(2n+3))**2` |


#### P02.C04 Particular solutions: undetermined coefficients, annihilators, variation of parameters  (leaves 120..142, 23 leaves)

| ord | key | kind | expression | Trial particular solution of p(E)x = f |
|---:|:---|:---|:---|:---|
| | | | **Undetermined coefficients (m = multiplicity of the relevant characteristic root, 0 if it is not a root)** | |
| 120 | `01ed8fe6` | `Row` | `polynomial of degree d` | `n**m*(a_d*n**d + ... + a_0) with m the multiplicity of lambda = 1` |
| 121 | `19fcaa4f` | `Row` | `c*a**n` | `C*n**m*a**n with m the multiplicity of a (a != 0)` |
| 122 | `ec83d95c` | `Row` | `a**n*(polynomial of degree d)` | `n**m*a**n*(polynomial of degree d) with m the multiplicity of a` |
| 123 | `cc893df6` | `Row` | `c*cos(n*phi) or c*sin(n*phi) (real coefficients)` | `n**m*(A*cos(n*phi) + B*sin(n*phi)) with m the multiplicity of e**(i*phi) as characteristic root` |
| 124 | `2f1a497c` | `Row` | `r**n*cos(n*phi), r**n*sin(n*phi)` | `n**m*r**n*(A*cos(n*phi) + B*sin(n*phi)) with m the multiplicity of r*e**(i*phi)` |
| 125 | `c8c8965d` | `Row` | `c*(-1)**n` | `C*n**m*(-1)**n with m the multiplicity of the root -1` |
| 126 | `760ca36e` | `Row` | `sum of the above types` | `the sum of the corresponding particular solutions (superposition)` |
| 127 | `fd99a6c7` | `Row` | `f_n itself a homogeneous solution (resonance)` | `multiply the trial by n**m to raise the power of n by the multiplicity` |
| | | | **Worked examples (exact)** | |
| 128 | `35368696` | `Row` | `x_(n+2) - 3*x_(n+1) + 2*x_n = 1` | `particular solution -n; general solution C_1 + C_2*2**n - n` |
| 129 | `f5665549` | `Row` | `x_(n+2) - 5*x_(n+1) + 6*x_n = 2**n` | `particular solution -n*2**(n-1); general solution C_1*2**n + C_2*3**n - n*2**(n-1)` |
| 130 | `97948486` | `Row` | `x_(n+2) - 2*x_(n+1) + x_n = n**2` | `particular solution n*(n-1)*(n-2)*(n-3)/12 + n*(n-1)*(n-2)/6 (via falling factorials)` |
| 131 | `21cdcdf6` | `Row` | `x_(n+2) - 2*x_(n+1) + x_n = 2**n` | `particular solution 2**n (since p(2) = 1)` |
| 132 | `5639a6f7` | `Row` | `x_(n+2) + x_n = cos(n*pi/2)` | `resonance with the roots +-i: particular solution -(n/2)*cos(n*pi/2); general solution C_1*cos(n*pi/2) + C_2*sin(n*pi/2) - (n/2)*cos(n*pi/2)` |
| 133 | `2e418dcb` | `Row` | `x_(n+2) - x_(n+1) - x_n = 1` | `particular solution -1; general solution C_1*phi**n + C_2*psi**n - 1` |
| 134 | `fb413d82` | `Row` | `x_(n+2) - x_(n+1) - x_n = n` | `particular solution -n - 1` |
| | | | **Rules** | |
| 135 | `bebf780e` | `Rule` | `Annihilator rule` | `(E - a)**(d+1) annihilates n**j*a**n for j <= d, and E**2 - 2*r*cos(phi)*E + r**2 annihilates r**n*cos(n*phi) and r**n*sin(n*phi); applying the annihilator of f_n to p(E)x = f_n gives a homogeneous equation whose characteristic roots determine the form of every solution` |
| 136 | `a589120e` | `Rule` | `Annihilator for polynomials` | `(E - 1)**(d+1) = Delta**(d+1) annihilates every polynomial sequence of degree at most d, so a polynomial right-hand side of degree d is annihilated after d+1 differences` |
| 137 | `97e316a2` | `Rule` | `Annihilator composition` | `if A(E) annihilates f_n then every solution of p(E)x = f_n solves A(E)p(E)x = 0; the particular solution is found among the roots of A(E)p(E) that are not roots of p` |
| 138 | `d41eeb3b` | `Rule` | `Variation of parameters, order two` | `for x_(n+2) + p_n*x_(n+1) + q_n*x_n = f_n with fundamental solutions u,v and Casoratian W_n = u_n*v_(n+1) - u_(n+1)*v_n, the solution with x_0 = x_1 = 0 is x_n = sum_(j=0..n-1) K(n,j)*f_j with Cauchy function K(n,j) = (u_(j+1)*v_n - v_(j+1)*u_n)/W_(j+1)` |
| 139 | `887b60ef` | `Rule` | `Variation of parameters (constants as sequences)` | `x_n = c_1(n)*u_n + c_2(n)*v_n with Delta c_1(n) = -v_(n+1)*f_n/W_(n+1) and Delta c_2(n) = u_(n+1)*f_n/W_(n+1)` |
| 140 | `ecc643f3` | `Rule` | `Constant-coefficient variation of parameters` | `the solution with zero initial values of x_(n+k) + c_(k-1)*x_(n+k-1) + ... + c_0*x_n = f_n is x_n = sum_(j=0..n-k) G_(n-1-j)*f_j for n >= k (G the impulse response; discrete convolution of G with f)` |
| 141 | `11fe5124` | `Rule` | `General solution` | `x_n = (homogeneous solution fixed by the initial data) + (zero-initial solution of the forced equation), and the forced response is the convolution of the impulse response with the forcing` |
| 142 | `e0c92875` | `Rule` | `Forced response for geometric forcing` | `for f_n = a**n and a not a root of p the particular solution is a**n/p(a); if p(lambda) = (lambda - a)**m*q(lambda) with q(a) != 0 it is binomial(n,m)*a**(n-m)/q(a)` |


#### P02.C05 Casoratian, Abel identity and Liouville formula  (leaves 143..149, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 143 | `a2aa9d07` | `Rule` | `Casoratian definition` | `for k sequences x^1,...,x^k the Casoratian (discrete Wronskian) is C_n = det[x^i_(n+j-1)]_(i,j=1..k)` |
| 144 | `1c0874df` | `Rule` | `Abel-Liouville formula` | `if x^1..x^k solve x_(n+k) + p_1(n)*x_(n+k-1) + ... + p_k(n)*x_n = 0 then C_(n+1) = (-1)**k*p_k(n)*C_n, so C_n = C_0*prod_(j=0..n-1) (-1)**k*p_k(j)` |
| 145 | `12427fb9` | `Rule` | `Abel identity, order two` | `for x_(n+2) + p_n*x_(n+1) + q_n*x_n = 0 the Casoratian W_n = u_n*v_(n+1) - u_(n+1)*v_n satisfies W_(n+1) = q_n*W_n` |
| 146 | `e8353ed2` | `Rule` | `Independence criterion` | `k solutions are linearly independent iff C_n != 0 for one n; if p_k(n) != 0 for all n then C_n is either nonzero for all n or zero for all n` |
| 147 | `00ba6e75` | `Rule` | `Matrix Liouville formula` | `for X_(n+1) = A_n*X_n the determinant of a fundamental matrix satisfies det Phi_(n+1) = det(A_n)*det Phi_n, so det Phi_n = prod_(j<n) det A_j * det Phi_0` |
| 148 | `fdce14f3` | `Rule` | `Constant coefficients` | `for solutions lambda_j**n of the distinct-root equation C_n = (prod_j lambda_j)**n*prod_(i<j)(lambda_j - lambda_i) = ((-1)**k*c_0)**n*Vandermonde(lambda)` |
| 149 | `4614a15c` | `Rule` | `Reduction of order (order two)` | `if u is a nonvanishing solution of x_(n+2) + p_n*x_(n+1) + q_n*x_n = 0 then a second solution is v_n = u_n*sum_(j=0..n-1) W_j/(u_j*u_(j+1)) with W_(j+1) = q_j*W_j, W_0 = 1 (sequence quotient v_n/u_n satisfies Delta(v_n/u_n) = W_n/(u_n*u_(n+1)))` |


#### P02.C06 Periodic coefficients and Floquet theory  (leaves 150..156, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 150 | `e269d421` | `Rule` | `Periodic first-order equation: x_(n+1) = a_n*x_n with a_(n+N) = a_n has x_(n+N) = M*x_n, M = prod_(j=0..N-1) a_j (monodromy); x_n` | `0 iff abs(M) < 1` |
| 151 | `08fa6a36` | `Rule` | `Monodromy matrix` | `for X_(n+1) = A_n*X_n with A_(n+N) = A_n the fundamental matrix satisfies Phi_(n+N) = Phi_n*M with M = A_(N-1)*...*A_1*A_0` |
| 152 | `cab341b1` | `Rule` | `Floquet multipliers` | `the eigenvalues of M; the periodic system is asymptotically stable iff all multipliers have modulus < 1, stable iff modulus <= 1 and multipliers on the unit circle are semisimple` |
| 153 | `b45f7cf2` | `Rule` | `Floquet decomposition` | `if M is invertible there is an N-periodic matrix P_n and a matrix B with M = B**N such that Phi_n = P_n*B**n (every solution is a periodic matrix times a constant-coefficient power)` |
| 154 | `7f1326ee` | `Rule` | `Hill/Jacobi periodic equation` | `x_(n+1) + x_(n-1) = (E - V_n)*x_n with V_(n+N) = V_n has monodromy M of determinant 1; solutions are bounded iff abs(tr M(E)) <= 2 and the spectrum is a union of at most N bands` |
| 155 | `d317bc37` | `Rule` | `Discriminant of the periodic Jacobi operator` | `tr M(E) is a polynomial of degree N in E with leading coefficient 1 (for off-diagonal coefficients 1); the band edges are the solutions of tr M(E) = +-2` |
| 156 | `de1d4269` | `Rule` | `Product of Floquet multipliers` | `for a scalar equation of order k with N-periodic coefficients the product of all multipliers equals (-1)**(k*N)*prod_(j=0..N-1) p_k(j)` |


### Part P03 — VARIABLE-COEFFICIENT LINEAR EQUATIONS AND ASYMPTOTICS  (leaves 157..205)


#### P03.C01 Operator factorisation, reduction of order and special classes  (leaves 157..165, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 157 | `742bc94e` | `Rule` | `Noncommutative shift algebra` | `with E x_n = x_(n+1) and multiplication operators a, the commutation rule is E*a(n) = a(n+1)*E; the ring of linear difference operators with polynomial coefficients is the Ore algebra Q[n]<E>` |
| 158 | `ca87fed0` | `Rule` | `Factorisation of an order-two operator` | `(E - a_n)*(E - b_n) x_n = x_(n+2) - (a_n + b_(n+1))*x_(n+1) + a_n*b_n*x_n, so x_(n+2) + p_n*x_(n+1) + q_n*x_n = 0 factors iff there are sequences a_n, b_n with a_n*b_n = q_n and a_n + b_(n+1) = -p_n` |
| 159 | `91a4ea86` | `Rule` | `Solving a factored equation` | `if the operator is (E - a_n)(E - b_n) then y_n = x_(n+1) - b_n*x_n solves the first-order equation y_(n+1) = a_n*y_n, after which x solves the first-order inhomogeneous equation x_(n+1) = b_n*x_n + y_n` |
| 160 | `27e82284` | `Rule` | `Right factor means a solution` | `a first-order right factor (E - b_n) of L corresponds to a hypergeometric solution x_(n+1) = b_n*x_n of L x = 0; so factorisation and hypergeometric solutions are equivalent for the first-order right factors` |
| 161 | `0717ba55` | `Rule` | `Reduction of order` | `knowing one nonvanishing solution u of an order-k equation reduces it to an order k-1 equation for Delta(x_n/u_n) (discrete D'Alembert); in order two v_n = u_n*sum_(j<n) W_j/(u_j*u_(j+1)) with W_(j+1) = q_j*W_j` |
| 162 | `79ea2ea4` | `Rule` | `Adjoint operator` | `the formal adjoint of L = sum_i p_i(n)*E**i is L* = sum_i E**(-i)*p_i(n); L is self-adjoint iff L = L*; the Lagrange identity gives summation by parts for sums y_n*(L x)_n - x_n*(L* y)_n` |
| 163 | `b15e4538` | `Rule` | `Constant-coefficient limit` | `if a_i(n) = a_i + o(1) the equation is a perturbation of the constant-coefficient one and the Poincare-Perron theorems below describe the growth rates` |
| 164 | `534b5b83` | `Rule` | `Gamma-function solutions` | `x_(n+1) = a_n*x_n with a_n = z*prod_i (n - r_i)/prod_j (n - s_j) rational has the solution x_n = c*z**n*prod_i Gamma(n - r_i)/prod_j Gamma(n - s_j) (n large enough to avoid poles)` |
| 165 | `0208b971` | `Rule` | `Bessel recurrence` | `x_(n+1) = (2*n/x)*x_n - x_(n-1) is satisfied by J_n(x) and Y_n(x) (sign changes for the modified Bessel functions I_n, K_n: see the special-function part)` |


#### P03.C02 Hypergeometric-type solutions, P-recursive sequences and decision procedures  (leaves 166..189, 24 leaves)

| ord | key | kind | expression | Linear recurrence with polynomial coefficients |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 166 | `ddd153c8` | `Rule` | `Hypergeometric term` | `a nonzero sequence t_n is hypergeometric if t_(n+1)/t_n is a rational function of n (for example n!, binomial(2n,n), c**n*Gamma(n+a))` |
| 167 | `b628b9be` | `Rule` | `P-recursive (holonomic) sequence` | `a sequence satisfying sum_(i=0..r) p_i(n)*x_(n+i) = 0 with polynomial coefficients p_i, p_0 and p_r nonzero; equivalent to its ordinary generating function being D-finite (satisfying a linear ODE with polynomial coefficients)` |
| 168 | `6b73e102` | `Rule` | `Closure of P-recursive sequences` | `sums (order <= r_1 + r_2), termwise products (order <= r_1*r_2), Cauchy products, Hadamard-type convolutions with binomial kernels, interlacing, and indefinite sums are P-recursive; algebraic generating functions give P-recursive coefficients; the reciprocal 1/x_n is in general not P-recursive` |
| 169 | `46b29eba` | `Rule` | `Petkovsek algorithm Hyper` | `finds all hypergeometric solutions of sum_(i=0..r) p_i(n)*x_(n+i) = 0 (polynomial p_i over Q or an algebraic extension): every such solution has x_(n+1)/x_n = z*(A(n)/B(n))*(C(n+1)/C(n)) with A dividing p_0(n), B dividing p_r(n-r+1), C a polynomial and z a constant; the finite search over (A,B,z) and a polynomial solution for C is complete (Petkovsek 1992)` |
| 170 | `60f4cee0` | `Rule` | `Abramov algorithm` | `all rational-function solutions of a linear recurrence with polynomial coefficients are found by bounding the denominator with a universal denominator computed from the dispersion of the leading and trailing coefficients, then solving a linear system for the numerator (Abramov 1989)` |
| 171 | `e183f64f` | `Rule` | `Liouvillian solutions` | `Hendriks and Singer (1999) give an algorithm deciding whether an order-two recurrence has a Liouvillian solution (a sequence built from hypergeometric terms by interlacing, indefinite summation and algebraic operations) and computing it` |
| 172 | `4877bf63` | `Rule` | `van Hoeij improvement` | `finite-singularity (local) analysis at the roots of the leading coefficient produces hypergeometric solutions with fewer candidate computations than the original Petkovsek search (van Hoeij 1999)` |
| 173 | `9f180e15` | `Rule` | `Gosper's algorithm is the order-one special case` | `indefinite sum of a hypergeometric term is hypergeometric iff Gosper's equation has a polynomial solution; Zeilberger's algorithm produces a recurrence satisfied by a definite hypergeometric sum (see the discrete summation catalog C02)` |
| 174 | `1bb8fed1` | `Rule` | `Apery-like recurrences` | `the numbers satisfy (n+1)**3*u_(n+1) = (34*n**3 + 51*n**2 + 27*n + 5)*u_n - n**3*u_(n-1) (Apery numbers for zeta(3)) and (n+1)**2*v_(n+1) = (11*n**2 + 11*n + 3)*v_n + n**2*v_(n-1) (for zeta(2)); both are solved by the Apery numbers only with specific initial values` |
| | | | **Combinatorial P-recursive sequences** | |
| 175 | `bef29e24` | `Row` | `Central binomial c_n = binomial(2n,n)` | `(n+1)*c_(n+1) = 2*(2*n+1)*c_n` |
| 176 | `06060808` | `Row` | `Catalan C_n = binomial(2n,n)/(n+1)` | `(n+2)*C_(n+1) = 2*(2*n+1)*C_n` |
| 177 | `e9814fbf` | `Row` | `Motzkin M_n` | `(n+3)*M_(n+1) = (2*n+3)*M_n + 3*n*M_(n-1)` |
| 178 | `4cb09743` | `Row` | `Central Delannoy D_n` | `n*D_n = 3*(2*n-1)*D_(n-1) - (n-1)*D_(n-2)` |
| 179 | `646fb7cd` | `Row` | `Large Schroeder S_n` | `(n+1)*S_n = 3*(2*n-1)*S_(n-1) - (n-2)*S_(n-2)` |
| 180 | `c2fcaddd` | `Row` | `Involutions I_n` | `I_n = I_(n-1) + (n-1)*I_(n-2)` |
| 181 | `3d2f4205` | `Row` | `Derangements D_n` | `D_n = n*D_(n-1) + (-1)**n and D_n = (n-1)*(D_(n-1) + D_(n-2))` |
| 182 | `4db77bc9` | `Row` | `Apery zeta(3) numbers b_n = sum_k binomial(n,k)**2*binomial(n+k,k)**2` | `(n+1)**3*b_(n+1) = (34*n**3 + 51*n**2 + 27*n + 5)*b_n - n**3*b_(n-1)` |
| 183 | `3ccf8735` | `Row` | `Apery zeta(2) numbers a_n = sum_k binomial(n,k)**2*binomial(n+k,k)` | `(n+1)**2*a_(n+1) = (11*n**2 + 11*n + 3)*a_n + n**2*a_(n-1)` |
| | | | **Orthogonal polynomials (three-term recurrences in n)** | |
| 184 | `d3abf199` | `Row` | `Legendre P_n(x)` | `(n+1)*P_(n+1) = (2*n+1)*x*P_n - n*P_(n-1)` |
| 185 | `e56cd451` | `Row` | `Hermite (physicists) H_n(x)` | `H_(n+1) = 2*x*H_n - 2*n*H_(n-1)` |
| 186 | `d85bdf1c` | `Row` | `Laguerre L_n(x)` | `(n+1)*L_(n+1) = (2*n+1-x)*L_n - n*L_(n-1)` |
| | | | **Gamma-type products** | |
| 187 | `1435f530` | `Row` | `n!` | `x_(n+1) = (n+1)*x_n` |
| 188 | `bb0d4fe4` | `Row` | `(a)_n Pochhammer` | `x_(n+1) = (n+a)*x_n` |
| 189 | `6677bd94` | `Row` | `Double factorial (2n-1)!!` | `x_(n+1) = (2*n+1)*x_n` |


#### P03.C03 Poincare-Perron theory (limit-periodic coefficients)  (leaves 190..194, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 190 | `d59b09d8` | `Rule` | `Poincare theorem: if x_(n+k) + a_1(n)*x_(n+k-1) + ... + a_k(n)*x_n = 0 with a_i(n)` | `a_i and the characteristic roots of lambda**k + a_1*lambda**(k-1) + ... + a_k have distinct moduli, then every nonzero solution satisfies x_(n+1)/x_n -> lambda_j for one root lambda_j` |
| 191 | `6947620d` | `Rule` | `Perron theorem` | `if in addition a_k(n) != 0 for all n (no restriction on the moduli of the roots), there is a fundamental system of k solutions with lim x_(n+1)/x_n = lambda_j for each of the characteristic roots lambda_j (a root repeated m times has m solutions with the same ratio limit)` |
| 192 | `140a068f` | `Rule` | `Poincare corollary (growth rate)` | `lim sup abs(x_n)**(1/n) equals the largest modulus of a characteristic root for a generic solution; a solution with the minimal modulus is called the minimal (subdominant) solution` |
| 193 | `b45b03eb` | `Rule` | `Levinson-Benzaid-Lutz theorem` | `if x_(n+1) = (A + R_n)*x_n with A having distinct eigenvalues mu_j and sum_n norm(R_n) < infinity then there are solutions x_n ~ mu_j**n*v_j (v_j eigenvectors), the discrete analogue of Levinson's theorem for ODEs` |
| 194 | `01a48204` | `Rule` | `Weighted limit: if a_(n+1)/a_n` | `1 slowly (a_n = n**s) the ratio is x_(n+1)/x_n = lambda*(1 + alpha/n + O(1/n**2)), the Birkhoff-Adams regime treated next` |


#### P03.C04 Birkhoff-Adams and Birkhoff-Trjitzinsky asymptotics  (leaves 195..205, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 195 | `f433c5f5` | `Rule` | `Adams-Birkhoff theory (Adams 1928, Birkhoff 1930)` | `for x_(n+k) + a_1(n)*x_(n+k-1) + ... + a_k(n)*x_n = 0 with a_i(n) ~ n**(d_i)*(a_(i,0) + a_(i,1)/n + ...) analytic at infinity and a distinct-root characteristic equation, there are k solutions x_n ~ lambda_j**n*n**(alpha_j)*(1 + c_1/n + c_2/n**2 + ...)` |
| 196 | `e09e3065` | `Rule` | `Exponent rule for order two` | `for x_(n+2) + (p + p'/n)*x_(n+1) + (q + q'/n)*x_n = 0 with distinct characteristic roots lambda_j (lambda**2 + p*lambda + q = 0) the solutions behave like lambda_j**n*n**(alpha_j) with alpha_j = -(p'*lambda_j + q')/(lambda_j*(2*lambda_j + p))` |
| 197 | `c0ca7914` | `Rule` | `Birkhoff-Trjitzinsky theorem` | `in the general case (repeated characteristic roots, polynomial coefficients of different degrees) there is a formal fundamental system x_n ~ (n!)**r*mu**n*exp(sum_(j=1..p-1) gamma_j*n**(j/p))*n**alpha*(1 + c_1/n**(1/p) + ...) with p a positive integer and r rational (Birkhoff and Trjitzinsky 1933; the original proof is regarded as incomplete and was supplemented later, Wimp and Zeilberger 1985 give an algorithmic version)` |
| 198 | `13d86c5c` | `Rule` | `Newton polygon` | `for sum_i p_i(n)*x_(n+i) = 0 with deg p_i = d_i, an edge of the upper convex hull of the points (i,d_i) from (i_1,d_(i_1)) to (i_2,d_(i_2)) with slope s gives i_2 - i_1 formal solutions growing like (n!)**(-s) times exponential and algebraic factors (slope zero edges give exponential-type behaviour; negative slopes give factorial growth)` |
| 199 | `af4ff114` | `Rule` | `Legendre recurrence asymptotics: for x > 1, P_n(x) ~ (x + sqrt(x**2 - 1))**(n+1/2)/(sqrt(2*pi*n)*(x**2 - 1)**(1/4)) as n` | `infinity` |
| 200 | `c463b30e` | `Rule` | `Gamma ratio expansion` | `Gamma(n+a)/Gamma(n+b) ~ n**(a-b)*(1 + (a-b)*(a+b-1)/(2*n) + ...) is the Birkhoff-Adams exponent structure for x_(n+1) = ((n+a)/(n+b))*x_n` |
| 201 | `61ce96d5` | `Rule` | `Apery growth` | `the numbers b_n of the zeta(3) recurrence grow like (1 + sqrt(2))**(4*n) = (17 + 12*sqrt(2))**n = 33.970562748**n since the characteristic polynomial is lambda**2 - 34*lambda + 1` |
| 202 | `ac2d4436` | `Rule` | `Zeta(2) Apery growth` | `the numbers a_n grow like ((11 + 5*sqrt(5))/2)**n = phi**(5*n) = 11.0901699437**n` |
| 203 | `478bbd81` | `Rule` | `Wimp-Zeilberger resurrection` | `the formal Birkhoff-Trjitzinsky solutions of a linear recurrence with polynomial coefficients can be computed algorithmically to any order; the result gives asymptotic expansions of P-recursive sequences (for instance binomial sums) once the correct linear combination is fixed by initial values or a connection argument` |
| 204 | `fb39e15c` | `Rule` | `Dominant solution identification` | `the coefficient of a dominant formal solution in a given actual solution is a connection problem, solved in closed form for hypergeometric cases (Gamma functions) and by numerical high-precision extrapolation in general` |
| 205 | `e87c6779` | `Rule` | `Fast asymptotic ratio test` | `for P-recursive x_n the ratio x_(n+1)/x_n tends to the largest-modulus characteristic root of the leading terms lambda**r*p_r + ... when that root is simple (Poincare), giving radius of convergence of the generating function as 1/abs(lambda)` |


### Part P04 — SYSTEMS OF DIFFERENCE EQUATIONS AND MATRIX FORM  (leaves 206..240)


#### P04.C01 Linear systems x_(n+1) = A*x_n + b_n  (leaves 206..240, 35 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 206 | `6d6d4790` | `Rule` | `Solution formula` | `x_(n+1) = A_n*x_n + b_n has x_n = Phi_n*x_0 + sum_(k=0..n-1) Phi_n*Phi_(k+1)**(-1)*b_k with Phi_n = A_(n-1)*...*A_0 (invertible A_k); for constant A, x_n = A**n*x_0 + sum_(k=0..n-1) A**(n-1-k)*b_k` |
| 207 | `a3531cd3` | `Rule` | `Equilibrium of the affine system` | `x_(n+1) = A*x_n + b has the fixed point x* = (I - A)**(-1)*b when 1 is not an eigenvalue of A; y_n = x_n - x* satisfies y_(n+1) = A*y_n` |
| 208 | `87a53619` | `Rule` | `Order-k scalar equation as a system` | `X_n = (x_n,...,x_(n+k-1))**T, X_(n+1) = C*X_n with companion matrix C (last row -c_0,...,-c_(k-1)); det(lambda*I - C) = lambda**k + c_(k-1)*lambda**(k-1) + ... + c_0` |
| 209 | `13329b94` | `Rule` | `Matrix power by Jordan form` | `A = P*J*P**(-1) gives A**n = P*J**n*P**(-1) with J**n block diagonal; a Jordan block J_m(lambda) = lambda*I + N has J_m(lambda)**n = sum_(j=0..m-1) binomial(n,j)*lambda**(n-j)*N**j` |
| 210 | `3813c329` | `Rule` | `Entries of a Jordan block power` | `(J_m(lambda)**n)_(i,i+j) = binomial(n,j)*lambda**(n-j) for 0 <= j < m and 0 below the diagonal` |
| 211 | `fbeb7f74` | `Rule` | `Cayley-Hamilton method` | `A**n = sum_(j=0..k-1) r_j(n)*A**j where the sequences r_j solve the scalar recurrence with the characteristic polynomial of A and initial values r_j(i) = delta_(ij) for 0 <= i < k` |
| 212 | `0b5d6e07` | `Rule` | `Putzer algorithm (Elaydi)` | `A**n = sum_(j=0..k-1) u_(j+1)(n)*M_j with M_0 = I, M_j = prod_(i=1..j)(A - lambda_i*I), u_1(n+1) = lambda_1*u_1(n), u_(j+1)(n+1) = lambda_(j+1)*u_(j+1)(n) + u_j(n), u_1(0) = 1, u_j(0) = 0 for j >= 2` |
| 213 | `777ef470` | `Rule` | `Two by two powers` | `for A with trace t and determinant d, A**n = U_n(t,d)*A - d*U_(n-1)(t,d)*I where U_n(t,d) is the Lucas sequence U_(n+1) = t*U_n - d*U_(n-1), U_0 = 0, U_1 = 1` |
| 214 | `479f149e` | `Rule` | `Two by two classification` | `eigenvalues lambda = (t +- sqrt(t**2 - 4*d))/2; t**2 > 4*d real distinct (node if d > 0, saddle if d < 0 and the eigenvalues have opposite signs), t**2 = 4*d repeated, t**2 < 4*d complex pair (spiral with radius sqrt(d), rotation angle arccos(t/(2*sqrt(d))))` |
| 215 | `78b6c47a` | `Rule` | `Stability of the two by two system` | `x_(n+1) = A*x_n is asymptotically stable iff abs(d) < 1 and abs(t) < 1 + d (the interior of the triangle with vertices (t,d) = (-2,1), (2,1), (0,-1))` |
| 216 | `7291091f` | `Rule` | `Triangle boundaries` | `d = 1 (Neimark-Sacker, complex pair on the unit circle, t**2 < 4), d = t - 1 (eigenvalue +1, fold or transcritical), d = -t - 1 (eigenvalue -1, flip); the corners (2,1), (-2,1) and (0,-1) are the double eigenvalue +1, double -1 and the pair +1,-1` |
| 217 | `612a7f38` | `Rule` | `Matrix geometric series` | `if rho(A) < 1 then sum_(k>=0) A**k = (I - A)**(-1) (Neumann series), with partial sums (I - A**n)*(I - A)**(-1)` |
| 218 | `df8e9772` | `Rule` | `Variation of constants for periodic forcing` | `for stable A and N-periodic b the unique periodic solution is x_0 = (I - A**N)**(-1)*sum_(k=0..N-1) A**(N-1-k)*b_k` |
| 219 | `97ef5a42` | `Rule` | `Linear system with a nilpotent matrix` | `if A**m = 0 then every solution vanishes identically for n >= m (finite-time or deadbeat behaviour, all eigenvalues 0)` |
| 220 | `934813f4` | `Rule` | `Commuting matrices` | `if A and B commute then (A + B)**n = sum_k binomial(n,k)*A**k*B**(n-k); for noncommuting matrices there is no closed form and one uses the Magnus-type or product formulas` |
| 221 | `2ef47c2c` | `Rule` | `Hermitian powers` | `for a normal matrix A, norm(A**n)_2 = rho(A)**n for all n; for nonnormal matrices norm(A**n) may grow transiently before decaying even if rho(A) < 1` |
| 222 | `fa363d56` | `Rule` | `Transient growth bound` | `sup_n norm(A**n) >= the Kreiss constant K(A) = sup_(abs(z) > 1) (abs(z) - 1)*norm((z*I - A)**(-1)), and sup_n norm(A**n) <= e*k*K(A) for A of size k (Kreiss matrix theorem)` |
| 223 | `4f9f6586` | `Rule` | `Gelfand formula` | `rho(A) = lim_(n->inf) norm(A**n)**(1/n) for any matrix norm` |
| 224 | `9805a3b6` | `Rule` | `Power-boundedness: sup_n norm(A**n) < infinity iff rho(A) <= 1 and every eigenvalue of modulus 1 is semisimple; A**n` | `0 iff rho(A) < 1; A**n converges iff rho(A) < 1, or rho(A) = 1 with the only unit-modulus eigenvalue equal to 1 and semisimple` |
| 225 | `cd23c2ab` | `Rule` | `Positive systems: if A has nonnegative entries and is irreducible and primitive then A**n/rho(A)**n` | `r*l**T/(l**T*r) (Perron-Frobenius, r and l right and left Perron vectors); if A is column stochastic then rho = 1 and the limit is the stationary distribution` |
| 226 | `84eb5df6` | `Rule` | `Leslie matrix population model` | `x_(n+1) = L*x_n with fertilities in the first row and survival probabilities on the subdiagonal; growth rate is the Perron root of L, the solution of the Euler-Lotka equation sum_k f_k*s_1...s_(k-1)*lambda**(-k) = 1` |
| 227 | `fd76a6d9` | `Rule` | `Markov chain as a linear system` | `row vector pi_(n+1) = pi_n*P with P row stochastic; the characteristic roots have modulus <= 1, the second largest modulus governs the convergence rate to the stationary distribution` |
| 228 | `d68c6f35` | `Rule` | `Joint spectral radius` | `rho(Sigma) = lim_(k->inf) max over products of length k of norm(A_(i_k)*...*A_(i_1))**(1/k); the switched system x_(n+1) = A_(sigma_n)*x_n is stable under arbitrary switching iff rho(Sigma) < 1` |
| 229 | `aa591c79` | `Rule` | `Joint spectral radius complexity` | `deciding rho(Sigma) <= 1 for a finite set of matrices is undecidable in general (Blondel-Tsitsiklis), whereas it is computable for sets with extra structure (positive, commuting, or with an extremal norm known)` |
| 230 | `b1b7b2bf` | `Rule` | `Controllability (Kalman)` | `x_(n+1) = A*x_n + B*u_n on R**k is controllable (reachable from 0 in at most k steps) iff rank [B, A*B, ..., A**(k-1)*B] = k` |
| 231 | `8c030117` | `Rule` | `Reachability Gramian` | `W_n = sum_(j=0..n-1) A**j*B*B**T*(A**T)**j satisfies W_(n+1) = A*W_n*A**T + B*B**T; for stable A the limit W solves the Stein equation A*W*A**T - W = -B*B**T` |
| 232 | `eebbad26` | `Rule` | `Observability` | `the pair (C,A) of y_n = C*x_n is observable iff rank [C; C*A; ...; C*A**(k-1)] = k; the observability Gramian solves A**T*Q*A - Q = -C**T*C` |
| 233 | `4cdb292d` | `Rule` | `Pole placement (Ackermann)` | `for a controllable single-input pair the feedback u_n = -K*x_n with K = e_k**T*[B,...,A**(k-1)*B]**(-1)*q(A) places the closed-loop eigenvalues at the roots of q; placing all at 0 gives deadbeat control (state reaches 0 in at most k steps)` |
| 234 | `5ffba96c` | `Rule` | `Discrete Lyapunov equation` | `A**T*P*A - P = -Q has the unique solution P = sum_(n>=0) (A**T)**n*Q*A**n iff rho(A) < 1 (for any symmetric Q); then P > 0 for Q > 0 and conversely if some Q > 0 gives P > 0 then rho(A) < 1` |
| 235 | `e2ae481b` | `Rule` | `Vectorised Lyapunov (Stein) equation` | `(I - A**T tensor A**T)*vec(P) = vec(Q); uniquely solvable iff lambda_i*lambda_j != 1 for all pairs of eigenvalues of A; the Kronecker form costs O(k**6) while Bartels-Stewart (Schur) form costs O(k**3)` |
| 236 | `71d482ac` | `Rule` | `Stein equation X - A*X*B = C` | `has a unique solution iff lambda_i(A)*mu_j(B) != 1 for all eigenvalues; for rho(A)*rho(B) < 1 the solution is X = sum_(n>=0) A**n*C*B**n` |
| 237 | `b103a0f7` | `Rule` | `Discrete Sylvester equation A*X*B - X = C` | `unique solution iff lambda_i(A)*mu_j(B) != 1 for all eigenvalues of A and B` |
| 238 | `e303272e` | `Rule` | `Lyapunov equation and spectral radius` | `with Q = I the solution P satisfies lambda_max(P) >= 1/(1 - rho(A)**2) and the decay bound norm(x_n)**2 <= cond(P)*rho_P**n*norm(x_0)**2 with rho_P = 1 - lambda_min(Q)/lambda_max(P)` |
| 239 | `93c645c7` | `Rule` | `Nonautonomous stability` | `a time-varying system x_(n+1) = A_n*x_n with sup norm(A_n) < 1 is uniformly asymptotically stable, while norm(A_n) < 1 for each n alone does not imply decay (the product may fail to tend to 0 when the norms approach 1 quickly)` |
| 240 | `7bfbafd3` | `Rule` | `Stability of a system of linear recurrences with all eigenvalues inside` | `if rho(A) < 1 then there is a norm in which norm(A) < rho(A) + eps (extremal norm), the basis of Lyapunov-function proofs for linearisation` |


### Part P05 — STABILITY THEORY: SCHUR-COHN, JURY, LYAPUNOV, LINEARISATION  (leaves 241..290)


#### P05.C01 Schur stability of polynomials (all roots in the open unit disc)  (leaves 241..253, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 241 | `cbeede3b` | `Rule` | `Schur stable polynomial` | `p(z) = a_0*z**n + a_1*z**(n-1) + ... + a_n (real a_i, a_0 > 0) is Schur stable if all roots satisfy abs(z) < 1; equivalent to asymptotic stability of x_(n+k) + ... = 0 and of x_(n+1) = C*x_n for the companion matrix` |
| 242 | `242f72a1` | `Rule` | `Jury table rule` | `row 1 is a_0,...,a_n; row 2 the reverse a_n,...,a_0; row 3 is b_k = a_0*a_k - a_n*a_(n-k) (k = 0..n-1); row 4 is its reverse; row 5 is c_k = b_0*b_k - b_(n-1)*b_(n-1-k) (k = 0..n-2); row 7 is d_k = c_0*c_k - c_(n-2)*c_(n-2-k) (k = 0..n-3); and so on until three entries remain` |
| 243 | `be20fb19` | `Rule` | `Jury criterion (a_0 > 0)` | `p is Schur stable iff p(1) > 0, (-1)**n*p(-1) > 0, abs(a_n) < a_0, abs(b_0) > abs(b_(n-1)), abs(c_0) > abs(c_(n-2)), abs(d_0) > abs(d_(n-3)), ... (n + 1 inequalities in all: three boundary conditions and n - 2 table conditions)` |
| 244 | `62aeb53b` | `Rule` | `Jury necessary conditions (a_0 > 0)` | `the first three inequalities p(1) > 0, (-1)**n*p(-1) > 0, abs(a_n) < a_0 are necessary; they are also sufficient for n = 1 and n = 2` |
| 245 | `8c51ab60` | `Rule` | `Schur-Cohn step-down (reflection coefficients)` | `with p_n = p and gamma_k = (last coefficient)/(first coefficient) of p_k, set p_(k-1)(z) = (p_k(z) - gamma_k*p_k**R(z))/(z*(1 - gamma_k**2)) where p_k**R is the coefficient-reversed polynomial; p is Schur stable iff abs(gamma_k) < 1 for k = n,...,1 (the Levinson-Durbin recursion in reverse; the same gamma_k are the lattice-filter reflection coefficients)` |
| 246 | `d3d4abc8` | `Rule` | `Schur-Cohn root count` | `when no gamma_k has modulus 1, the number N_k of roots of p_k inside the open unit disc satisfies N_k = N_(k-1) + 1 if abs(gamma_k) < 1 and N_k = (k - 1) - N_(k-1) if abs(gamma_k) > 1 (with N_0 = 0); p is Schur stable iff N_n = n` |
| 247 | `938da6e2` | `Rule` | `Hurwitz transform equivalence` | `p is Schur stable iff q(w) = (1 - w)**n*p((1 + w)/(1 - w)) is Hurwitz stable (all roots with Re(w) < 0); then the Routh-Hurwitz tests apply to q (w = (z - 1)/(z + 1) maps the unit disc onto the left half plane)` |
| 248 | `08edc4d5` | `Rule` | `Sufficient condition (Rouche)` | `if abs(a_0) > sum_(i=1..n) abs(a_i) then all roots of a_0*z**n + ... + a_n lie in abs(z) < 1; the converse fails` |
| 249 | `109efba7` | `Rule` | `Cauchy and Fujiwara bounds` | `every root satisfies abs(z) <= 1 + max_i abs(a_i/a_0) (Cauchy) and abs(z) <= 2*max(abs(a_1/a_0), abs(a_2/a_0)**(1/2), ..., abs(a_n/(2*a_0))**(1/n)) (Fujiwara)` |
| 250 | `616c6270` | `Rule` | `Enestroem-Kakeya theorem` | `for q(z) = sum_(k=0..n) c_k*z**k with all c_k > 0 every root satisfies min_k c_k/c_(k+1) <= abs(z) <= max_k c_k/c_(k+1); if c_0 <= c_1 <= ... <= c_n all roots lie in abs(z) <= 1` |
| 251 | `93dfbb52` | `Rule` | `Edge theorem (Bartlett-Hollot-Lin)` | `a polytope of polynomials (convex combinations of fixed polynomials of the same degree) is Schur stable iff every edge of the polytope is Schur stable` |
| 252 | `b9fe080a` | `Rule` | `Schur stability of a matrix` | `rho(A) < 1 iff the characteristic polynomial passes the Jury test, iff the discrete Lyapunov equation A**T*P*A - P = -Q has a solution P > 0 for some (all) Q > 0` |
| 253 | `a78d107e` | `Rule` | `Stability radius` | `the distance in spectral norm from a Schur stable complex matrix A to the set of matrices with an eigenvalue on the unit circle is min over abs(z) = 1 of the smallest singular value of z*I - A, i.e. 1/max_(abs(z)=1) norm((z*I - A)**(-1))_2 (the real-perturbation radius is given by a different formula and is larger or equal)` |


#### P05.C02 Jury inequalities for low degrees (polynomial z**n + a_1*z**(n-1) + ... + a_n, monic)  (leaves 254..262, 9 leaves)

| ord | key | kind | expression | Exact Schur stability conditions |
|---:|:---|:---|:---|:---|
| | | | **Degrees 1 to 3** | |
| 254 | `1b46bfeb` | `Row` | `n = 1: z + a_1` | `abs(a_1) < 1` |
| 255 | `81380605` | `Row` | `n = 2: z**2 + a_1*z + a_2` | `abs(a_2) < 1, 1 + a_1 + a_2 > 0, 1 - a_1 + a_2 > 0 (the open triangle with vertices (a_1,a_2) = (-2,1), (2,1), (0,-1))` |
| 256 | `27b58a67` | `Row` | `n = 3: z**3 + a_1*z**2 + a_2*z + a_3` | `abs(a_3) < 1, 1 + a_1 + a_2 + a_3 > 0, 1 - a_1 + a_2 - a_3 > 0, abs(a_2 - a_1*a_3) < 1 - a_3**2` |
| 257 | `b3490447` | `Row` | `n = 3 equivalent form` | `abs(a_3) < 1, p(1) > 0, p(-1) < 0, a_2 - a_1*a_3 < 1 - a_3**2 and a_1*a_3 - a_2 < 1 - a_3**2` |
| | | | **Degrees 4 and 5 (in terms of the Jury rows)** | |
| 258 | `1ab67aa7` | `Row` | `n = 4: z**4 + a_1*z**3 + a_2*z**2 + a_3*z + a_4` | `abs(a_4) < 1, p(1) > 0, p(-1) > 0, abs(b_0) > abs(b_3), abs(c_0) > abs(c_2) with b_k = a_k - a_4*a_(4-k) (a_0 = 1), c_0 = b_0**2 - b_3**2, c_2 = b_0*b_2 - b_3*b_1` |
| 259 | `5c752001` | `Row` | `n = 4 explicit rows` | `b_0 = 1 - a_4**2, b_1 = a_1 - a_3*a_4, b_2 = a_2*(1 - a_4), b_3 = a_3 - a_1*a_4` |
| 260 | `a26edf33` | `Row` | `n = 5: z**5 + a_1*z**4 + ... + a_5` | `abs(a_5) < 1, p(1) > 0, p(-1) < 0, abs(b_0) > abs(b_4), abs(c_0) > abs(c_3), abs(d_0) > abs(d_2) with b_k = a_k - a_5*a_(5-k), c_k = b_0*b_k - b_4*b_(4-k), d_k = c_0*c_k - c_3*c_(3-k)` |
| 261 | `57130da6` | `Row` | `n = 5 explicit rows` | `b_0 = 1 - a_5**2, b_1 = a_1 - a_4*a_5, b_2 = a_2 - a_3*a_5, b_3 = a_3 - a_2*a_5, b_4 = a_4 - a_1*a_5` |
| | | | **Number of conditions** | |
| 262 | `e0583eab` | `Row` | `degree n general` | `n + 1 inequalities in all (p(1) > 0, (-1)**n*p(-1) > 0, abs(a_n) < a_0 and n - 2 table inequalities for n >= 2); for n = 1 the single condition abs(a_1) < a_0 suffices` |


#### P05.C03 Stability regions of low-degree systems and conic sections  (leaves 263..266, 4 leaves)

| ord | key | kind | expression | Stability region and boundary facts |
|---:|:---|:---|:---|:---|
| | | | **Quadratic and cubic regions** | |
| 263 | `8dffb42c` | `Row` | `z**2 + a*z + b` | `triangle abs(b) < 1, abs(a) < 1 + b; boundary b = 1 (complex roots on the circle, a in (-2,2)), a = 1 + b (root -1), a = -(1 + b) (root +1)` |
| 264 | `0ce5bce7` | `Row` | `z**2 - 2*r*cos(theta)*z + r**2` | `roots r*e**(+-i*theta); stable iff 0 <= r < 1` |
| 265 | `efe29e14` | `Row` | `z**2 - s*z + p with s = lambda_1 + lambda_2, p = lambda_1*lambda_2` | `stable iff abs(p) < 1 and abs(s) < 1 + p (the same triangle in the sum-product plane)` |
| 266 | `13761927` | `Row` | `z**3 + a_1*z**2 + a_2*z + a_3 on the plane a_3 = 0` | `reduces to z*(z**2 + a_1*z + a_2): the triangle of degree two (a zero root is always stable)` |


#### P05.C04 Lyapunov functions, linearisation and invariance  (leaves 267..290, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 267 | `d4d62480` | `Rule` | `Lyapunov stability of a fixed point: x* of x_(n+1) = f(x_n) is stable if for every eps there is delta with norm(x_0 - x*) < delta implying norm(x_n - x*) < eps for all n; asymptotically stable if additionally x_n` | `x*; exponentially stable if norm(x_n - x*) <= C*q**n*norm(x_0 - x*) with q < 1` |
| 268 | `20d3bec5` | `Rule` | `Lyapunov theorem for maps` | `if V is continuous, V(x*) = 0, V > 0 on a punctured neighbourhood and Delta V(x) = V(f(x)) - V(x) <= 0 there then x* is stable; if Delta V < 0 on the punctured neighbourhood then x* is asymptotically stable` |
| 269 | `b2bd1019` | `Rule` | `Quadratic Lyapunov function` | `V(x) = x**T*P*x with P solving A**T*P*A - P = -Q gives Delta V = -x**T*Q*x along x_(n+1) = A*x_n` |
| 270 | `63d930b4` | `Rule` | `Instability theorem (Chetaev type)` | `if V has points arbitrarily close to x* with V > 0 and Delta V > 0 wherever V > 0 near x*, the fixed point is unstable` |
| 271 | `8c69b110` | `Rule` | `Converse Lyapunov theorem` | `if f is locally Lipschitz and the origin is exponentially stable then V(x) = sum_(k>=0) norm(f**k(x))**2 satisfies c_1*norm(x)**2 <= V <= c_2*norm(x)**2 and Delta V <= -norm(x)**2 near the origin` |
| 272 | `35a421e1` | `Rule` | `LaSalle invariance principle for maps` | `if G is compact and positively invariant for f and V is continuous with Delta V <= 0 on G then every orbit starting in G converges to the largest invariant set contained in {x in G: Delta V(x) = 0}` |
| 273 | `e7c6111d` | `Rule` | `Linearisation principle (Perron-Lyapunov)` | `if f is C**1 near a fixed point x* and rho(Df(x*)) < 1 the fixed point is exponentially stable; if rho(Df(x*)) > 1 it is unstable; if the spectral radius is 1 the linearisation is inconclusive` |
| 274 | `d58535eb` | `Rule` | `Inconclusive cases (one dimension): x` | `x - x**3 has the stable fixed point 0 (multiplier 1), x -> x + x**3 is unstable at 0 (multiplier 1), x -> x + x**2 is semistable (attracting from the left, repelling from the right)` |
| 275 | `11d148f1` | `Rule` | `Hartman-Grobman theorem for maps` | `if f is a C**1 diffeomorphism and x* is a hyperbolic fixed point (no eigenvalue of Df(x*) on the unit circle) there is a homeomorphism h between neighbourhoods with h*f = Df(x*)*h; h is only Holder-continuous in general` |
| 276 | `e3e7285d` | `Rule` | `Hartman smoothness` | `for C**2 diffeomorphisms in dimension one and two the linearising conjugacy can be taken C**1; in higher dimensions C**1 linearisation can fail without nonresonance conditions` |
| 277 | `e3500617` | `Rule` | `Sternberg linearisation` | `if the eigenvalues lambda_i of the C**infinity contraction f satisfy no resonance lambda_i = prod_j lambda_j**(m_j) with nonnegative integers m_j, sum m_j >= 2, then f is C**infinity conjugate to its linear part near the fixed point` |
| 278 | `a735ca32` | `Rule` | `Stable manifold theorem for maps` | `at a hyperbolic fixed point there are local stable and unstable manifolds tangent to the generalised eigenspaces of the eigenvalues inside and outside the unit circle, with dimensions equal to the number of those eigenvalues (counted with multiplicity), and points on them converge to x* in forward or backward time at an exponential rate` |
| 279 | `a8f5832a` | `Rule` | `Center manifold theorem and reduction principle` | `eigenvalues on the unit circle give a locally invariant C**r center manifold; the dynamics near x* is topologically that of the dynamics on the center manifold times a hyperbolic linear part` |
| 280 | `1cdc7478` | `Rule` | `Banach contraction principle for iteration: if f maps a complete metric space into itself with Lipschitz constant L < 1 then x_n` | `x*, d(x_n,x*) <= L**n/(1-L)*d(x_1,x_0) (a priori) and d(x_n,x*) <= L/(1-L)*d(x_n,x_(n-1)) (a posteriori)` |
| 281 | `c4f9394b` | `Rule` | `Mean value contraction test` | `if f is C**1 on an interval I with f(I) contained in I and sup_I abs(f') = L < 1 then f is a contraction with unique fixed point attracting I` |
| 282 | `bff17c49` | `Rule` | `Global attraction criterion in one dimension` | `a continuous f on a compact interval with a unique fixed point and no period-2 orbit has every orbit converging to the fixed point (by the Sharkovskii order the absence of period 2 forbids all periods except 1)` |
| 283 | `91b4149e` | `Rule` | `Monotone maps in one dimension` | `if f is continuous and nondecreasing then every orbit is monotone and converges to a fixed point (no period 2); if f is nonincreasing every orbit converges to a fixed point or to a 2-cycle (f composed with itself is nondecreasing)` |
| 284 | `a9dde1d6` | `Rule` | `Schwarzian derivative` | `S f = f'''/f' - (3/2)*(f''/f')**2; S(g composed with f) = (S g composed with f)*(f')**2 + S f, so negative Schwarzian is preserved by composition and iteration` |
| 285 | `e649abe7` | `Rule` | `Singer theorem` | `if f is a C**3 interval map with S f < 0 then every attracting periodic orbit attracts a critical point of f or an endpoint of the interval, so f has at most (number of critical points) + 2 attracting cycles; for the logistic family there is at most one attracting cycle` |
| 286 | `ba3b9aa5` | `Rule` | `Flip direction rule` | `at a fixed point with f' = -1 the 2-cycle born in the flip bifurcation is stable (supercritical) iff 2*f''' + 3*f''**2 > 0, i.e. iff S f < 0 at the fixed point` |
| 287 | `759a082d` | `Rule` | `Fold, transcritical, pitchfork and flip normal forms: x` | `mu + x - x**2 (fold, fixed points x = +-sqrt(mu) for mu > 0), x -> (1+mu)*x - x**2 (transcritical), x -> (1+mu)*x - x**3 (supercritical pitchfork), x -> -(1+mu)*x + c*x**3 (flip; supercritical, stable 2-cycle for mu > 0, iff c > 0)` |
| 288 | `f0651a84` | `Rule` | `Neimark-Sacker bifurcation` | `a pair of eigenvalues crossing the unit circle at e**(+-i*theta_0) with e**(i*k*theta_0) != 1 for k = 1,2,3,4 (no strong resonance) and a nonzero first Lyapunov coefficient creates an invariant closed curve, attracting when the coefficient is negative` |
| 289 | `f0d553c7` | `Rule` | `Strong resonances` | `for the Neimark-Sacker case the resonances 1:1 (theta_0 = 0), 1:2 (theta_0 = pi), 1:3 (theta_0 = 2*pi/3) and 1:4 (theta_0 = pi/2) need separate unfoldings` |
| 290 | `07d917a5` | `Rule` | `Bifurcation codimension for maps` | `fold, flip and Neimark-Sacker are the three generic codimension-one bifurcations of fixed points; transcritical and pitchfork need a symmetry or an invariant point` |


### Part P06 — NONLINEAR MAPS AND DISCRETE DYNAMICAL SYSTEMS  (leaves 291..407)


#### P06.C01 Orbits, fixed points, cycles and counting  (leaves 291..306, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 291 | `0dea58cd` | `Rule` | `Orbit notation` | `x_(n+1) = f(x_n); f**n is the n-fold composition; a point is periodic of exact period n if f**n(x) = x and f**k(x) != x for 0 < k < n; its multiplier is (f**n)'(x) = prod_(k<n) f'(f**k(x))` |
| 292 | `4f09fe5a` | `Rule` | `Multiplier invariance` | `all points of one periodic orbit share the same multiplier, which is invariant under smooth conjugacy; the orbit is attracting if abs(multiplier) < 1, repelling if > 1, superstable if the multiplier is 0 (the orbit contains a critical point)` |
| 293 | `54edcb19` | `Rule` | `Cycle counting by Mobius inversion` | `if f**n(x) = x has N_n solutions (with multiplicity) then the number of points of exact period n is sum_(d divides n) mu(n/d)*N_d; for a polynomial map of degree D over C, N_n = D**n and the number of exact n-cycles is (1/n)*sum_(e divides n) mu(n/e)*D**e` |
| 294 | `a725f176` | `Rule` | `Exact period-n points of the logistic map r = 4 (equivalently tent map slope 2 and z**2 - 2)` | `sum_(d divides n) mu(n/d)*2**d = 2, 2, 6, 12, 30, 54, 126, 240 for n = 1..8, giving 2, 1, 2, 3, 6, 9, 18, 30 cycles (OEIS A001037 for the cycle counts)` |
| 295 | `544ef7ac` | `Rule` | `Cycles of z**2 + c over C` | `2**n points satisfy f**n(z) = z for each n; the number of exact n-cycles (counted with multiplicity as polynomial roots in z for fixed generic c) is the same sequence 2, 1, 2, 3, 6, 9, 18, 30` |
| 296 | `6f646e10` | `Rule` | `Hyperbolic components of the Mandelbrot set` | `the number of period-n components (parameters c for which 0 has exact period n) is (1/2)*sum_(d divides n) mu(n/d)*2**d = 1, 1, 3, 6, 15, 27, 63, 120, 252, 495 for n = 1..10 (degrees of the Gleason polynomials divided by lower periods)` |
| 297 | `97f80d31` | `Rule` | `Real superstable parameters of the quadratic family` | `the number of real c with 0 of exact period n is 1, 1, 1, 2, 3, 5, 9 for n = 1..7 (the real parameters at which the critical point is periodic: counted by Sturm sequences)` |
| 298 | `aee83a45` | `Rule` | `Sharkovskii order` | `3 > 5 > 7 > ... > 2*3 > 2*5 > ... > 4*3 > 4*5 > ... > 8 > 4 > 2 > 1 (all odd numbers greater than one, then 2 times the odds, then 4 times the odds, and so on, then powers of two decreasing)` |
| 299 | `fd7cb415` | `Rule` | `Sharkovskii theorem` | `if f is a continuous map of an interval into itself with a periodic point of exact period m and m precedes n in the Sharkovskii order, then f has a periodic point of exact period n (Sharkovskii 1964)` |
| 300 | `94c87a16` | `Rule` | `Sharkovskii converse` | `for every m in the Sharkovskii order there is a continuous interval map whose set of periods is exactly {m} together with all n that follow m in the order; there is also a map whose set of periods is exactly {1,2,4,...} (all powers of two)` |
| 301 | `11b9caeb` | `Rule` | `Li-Yorke theorem` | `a continuous interval map with a point of period 3 has periodic points of all periods and an uncountable scrambled set (x,y with lim sup abs(f**n(x) - f**n(y)) > 0 and lim inf = 0); "period three implies chaos" (Li and Yorke 1975)` |
| 302 | `c5bbbf2a` | `Rule` | `Entropy and period` | `a continuous interval map has positive topological entropy iff it has a periodic point whose period is not a power of two (iff some power has a horseshoe); maps with only periods 2**k have zero entropy` |
| 303 | `49ef412a` | `Rule` | `Misiurewicz-Szlenk formula` | `for a piecewise monotone interval map the topological entropy is h(f) = lim_(n->inf) (1/n)*ln(number of laps of f**n)` |
| 304 | `63bec17a` | `Rule` | `Li-Yorke chaos definition` | `a map is chaotic in the sense of Li and Yorke if it has an uncountable scrambled set; positive topological entropy implies Li-Yorke chaos, the converse is false (there are zero-entropy Li-Yorke maps)` |
| 305 | `0a40fc43` | `Rule` | `Devaney chaos` | `f on a metric space X is chaotic if it is topologically transitive and has dense periodic points (and then, for infinite X, sensitive dependence on initial conditions follows: Banks, Brooks, Cairns, Davis and Stacey 1992)` |
| 306 | `8a1040e7` | `Rule` | `Topological transitivity on an interval` | `continuous interval map f is transitive iff f is either mixing or its square splits into two transitive maps on subintervals; transitive interval maps have dense periodic points and positive entropy at least ln(2)/2 (Blokh)` |


#### P06.C02 Logistic map f_r(x) = r*x*(1-x) and the quadratic family  (leaves 307..331, 25 leaves)

| ord | key | kind | expression | Exact value or statement |
|---:|:---|:---|:---|:---|
| | | | **Fixed points and first bifurcations** | |
| 307 | `4cedde92` | `Row` | `fixed points` | `x = 0 (multiplier r) and x = 1 - 1/r (multiplier 2 - r, exists in [0,1] for r >= 1)` |
| 308 | `5e63ca48` | `Row` | `stability intervals of fixed points` | `0 attracting for abs(r) < 1; 1 - 1/r attracting for 1 < r < 3 (monotone approach for 1 < r < 2, oscillating for 2 < r < 3); transcritical bifurcation at r = 1; superstable at r = 2` |
| 309 | `06f971f6` | `Row` | `2-cycle` | `x = (r + 1 +- sqrt((r-3)*(r+1)))/(2*r) (real for r > 3 or r < -1) with multiplier 4 + 2*r - r**2` |
| 310 | `c7e0368d` | `Row` | `stability of the 2-cycle` | `attracting for 3 < r < 1 + sqrt(6) = 3.4494897428; superstable at r = 1 + sqrt(5) = 3.2360679775` |
| 311 | `e1cb183e` | `Row` | `invariant interval` | `[0,1] is invariant for 0 <= r <= 4 and the map is full (onto) at r = 4` |
| | | | **Period doubling bifurcation values** | |
| 312 | `9ad50622` | `Row` | `first flip` | `r_1 = 3 (period 1 to 2)` |
| 313 | `dd74db7e` | `Row` | `second flip` | `r_2 = 1 + sqrt(6) = 3.4494897428 (period 2 to 4)` |
| 314 | `9da369fd` | `Row` | `third flip` | `r_3 = 3.5440903596 (period 4 to 8), the root of a polynomial of degree 12` |
| 315 | `8c50da72` | `Row` | `fourth flip` | `r_4 = 3.5644072661 (period 8 to 16)` |
| 316 | `e5368424` | `Row` | `accumulation point` | `r_infinity = 3.5699456718 (Feigenbaum point), corresponding to c = -1.4011551890 of z**2 + c` |
| 317 | `8c70e342` | `Row` | `superstable parameters R_k of period 2**k` | `R_0 = 2, R_1 = 1 + sqrt(5) = 3.2360679775, R_2 = 3.4985616993, R_3 = 3.5546408628, R_4 = 3.5666673799, R_5 = 3.5692435316` |
| | | | **Windows and chaos** | |
| 318 | `00025b8b` | `Row` | `period-3 window onset` | `tangent (saddle-node) bifurcation at r = 1 + sqrt(8) = 3.8284271247` |
| 319 | `6c525c9f` | `Row` | `period-5 windows` | `saddle-node bifurcations at r = 3.73817, 3.90557 and 3.99026 (three period-5 windows)` |
| 320 | `007a83f4` | `Row` | `full chaos` | `r = 4: invariant density 1/(pi*sqrt(x*(1-x))), Lyapunov exponent ln 2, topological entropy ln 2` |
| 321 | `6cd47be8` | `Row` | `boundary escape` | `for r > 4 almost all orbits leave [0,1]; the surviving set is a Cantor set of Hausdorff dimension in (0,1) tending to 0 as r -> infinity` |
| | | | **Quadratic family z -> z squared plus c** | |
| 322 | `4cedde92` | `Row` | `fixed points` | `z = (1 +- sqrt(1 - 4*c))/2 with multipliers 1 +- sqrt(1 - 4*c)` |
| 323 | `06f971f6` | `Row` | `2-cycle` | `z = (-1 +- sqrt(-3 - 4*c))/2 with multiplier 4*(c+1); attracting for -5/4 < c < -3/4` |
| 324 | `4ce8b2c2` | `Row` | `flip and fold values` | `fixed point flip at c = -3/4 (multiplier -1), fold (saddle-node) at c = 1/4 (multiplier +1), second flip at c = -5/4` |
| 325 | `488305af` | `Row` | `conjugacy with the logistic map` | `z = r*(1/2 - x) conjugates x -> r*x*(1-x) to z -> z**2 + c with c = r/2 - r**2/4 (so r = 1 + sqrt(1 - 4*c)); r = 3 <-> c = -3/4, r = 4 <-> c = -2` |
| 326 | `00e7801d` | `Row` | `real parameter range` | `the real interval of c for which the critical orbit is bounded is [-2, 1/4] (the Mandelbrot set meets R in [-2, 1/4])` |
| 327 | `dd39b954` | `Row` | `period-3 window` | `saddle-node at c = -7/4 (the real superstable period 3 parameter is c = -1.7548776662)` |
| 328 | `65639dc0` | `Row` | `main cardioid and bulbs` | `main cardioid c = mu/2 - mu**2/4 with abs(mu) < 1 (attracting fixed point of multiplier mu); the p/q bulb (attracting cycle of period q) is attached to the cardioid at mu = e**(2*pi*i*p/q); the period-2 bulb is the disc abs(c + 1) < 1/4` |
| 329 | `e86e6ca5` | `Row` | `escape criterion` | `if abs(c) <= 2 and abs(z_n) > 2 for some n then the orbit escapes to infinity; the Mandelbrot set is contained in abs(c) <= 2` |
| 330 | `990f581c` | `Row` | `Mandelbrot set facts` | `connected (Douady-Hubbard), boundary of Hausdorff dimension 2 (Shishikura), area approximately 1.50659` |
| 331 | `4f2dfebc` | `Row` | `Julia set dichotomy` | `the Julia set of z**2 + c is connected iff the critical orbit is bounded (c in the Mandelbrot set) and a Cantor set otherwise` |


#### P06.C03 Feigenbaum universality, period doubling and renormalisation  (leaves 332..340, 9 leaves)

| ord | key | kind | expression | Value and statement |
|---:|:---|:---|:---|:---|
| | | | **Feigenbaum constants** | |
| 332 | `1d59bc99` | `Row` | `first constant` | `delta = lim (r_k - r_(k-1))/(r_(k+1) - r_k) = 4.669201609102990671853203821578 (same for superstable and flip parameter sequences)` |
| 333 | `04a8a7cd` | `Row` | `second constant` | `alpha = 2.502907875095892822283902873218 (ratio of successive widths of the cycle-element nearest the critical point, with sign alternating)` |
| 334 | `a0011b3a` | `Row` | `universality class` | `holds for unimodal maps with a nondegenerate quadratic maximum; the dissipative Henon map and many higher-dimensional dissipative systems share the same delta` |
| 335 | `2e8a6dfd` | `Row` | `order of the maximum` | `for a maximum of order z (f(x) ~ 1 - abs(x)**z) the constants change: delta = 4.6692 for z = 2 and 7.2847 for z = 4 (different universality classes)` |
| 336 | `c5289687` | `Row` | `area-preserving maps` | `the period-doubling cascade of area-preserving maps (Henon area-preserving) has delta = 8.7210972` |
| 337 | `56cc9e9d` | `Row` | `accumulation estimates` | `r_k approx r_infinity - C*delta**(-k) with C a family-dependent constant; delta can be estimated to 3-4 digits from the first four superstable parameters (4.709, 4.681, 4.663, 4.668 from R_0..R_5)` |
| | | | **Renormalisation group** | |
| 338 | `93edec7b` | `Row` | `Feigenbaum-Cvitanovic equation` | `g(x) = -alpha*g(g(-x/alpha)), g(0) = 1, g even with a quadratic maximum; alpha = -1/g(1) is determined by the solution` |
| 339 | `979b09c3` | `Row` | `doubling operator` | `T f(x) = -alpha*f(f(-x/alpha)); g is its fixed point with a one-dimensional unstable manifold whose eigenvalue is delta` |
| 340 | `9215535f` | `Row` | `power series of g` | `g(x) = 1 - 1.5276330*x**2 + 0.1048152*x**4 + 0.0267057*x**6 - 0.0035274*x**8 + ... (even series, accurate coefficients from the fixed point equation)` |


#### P06.C04 Lyapunov exponents, invariant measures and Frobenius-Perron operators  (leaves 341..362, 22 leaves)

| ord | key | kind | expression | Lyapunov exponent, invariant density, entropy |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 341 | `7093eaf0` | `Rule` | `Lyapunov exponent of an orbit` | `lambda(x) = lim_(n->inf) (1/n)*sum_(k<n) ln abs(f'(x_k)); for periodic orbits it equals ln abs(multiplier)/period` |
| 342 | `d963bffb` | `Rule` | `Oseledets and Birkhoff` | `for an invariant ergodic measure mu the exponent exists mu-almost everywhere and equals integral(ln abs(f') dmu); for the numerical estimate use a long orbit and the convergence rate O(n**(-1/2))` |
| 343 | `657a5ac6` | `Rule` | `Pesin formula` | `for a C**2 map with an absolutely continuous invariant measure (SRB measure) the metric entropy equals the sum of the positive Lyapunov exponents; in general Ruelle inequality gives h_mu <= sum of positive exponents` |
| 344 | `a17edfd7` | `Rule` | `Frobenius-Perron operator` | `(P rho)(x) = sum_(y: f(y) = x) rho(y)/abs(f'(y)); invariant densities are the solutions of P rho = rho; the operator is a Markov operator on L**1` |
| 345 | `c43bd260` | `Rule` | `Lasota-Yorke theorem` | `a piecewise C**2 interval map with inf abs(f') > 1 has an absolutely continuous invariant probability measure with density of bounded variation; the number of ergodic components is at most the number of monotone pieces` |
| 346 | `dd442f36` | `Rule` | `Ulam conjecture and method` | `the Ulam projection of P onto piecewise-constant functions on n intervals is the stochastic matrix P_ij = m(I_i intersect f**(-1)(I_j))/m(I_i); its stationary vectors converge to the invariant density for piecewise expanding maps (Li 1976)` |
| 347 | `f7d828c8` | `Rule` | `Jakobson theorem` | `for a set of parameters of positive Lebesgue measure the logistic map has an absolutely continuous invariant measure with positive Lyapunov exponent (Jakobson 1981); Lyubich: almost every parameter is either regular (an attracting cycle) or stochastic (an acim)` |
| 348 | `f7a1adb5` | `Rule` | `Collet-Eckmann condition` | `lambda(f(c)) > 0 for the critical value c (exponential growth of the critical orbit derivative) implies an acim and exponential decay of correlations for quadratic maps` |
| 349 | `0cab3181` | `Rule` | `Birkhoff ergodic estimator` | `for r = 4 the time average of g along typical orbits converges to integral g(x)/(pi*sqrt(x*(1-x))) dx = (1/pi)*integral(0..pi) g(sin**2(t/2)) dt` |
| | | | **Closed forms** | |
| 350 | `5c2b8d8a` | `Row` | `logistic r = 4` | `invariant density 1/(pi*sqrt(x*(1-x))) (arcsine law); lambda = h = ln 2; no other acim` |
| 351 | `f9db22cb` | `Row` | `tent map T(x) = mu*min(x,1-x), 1 < mu <= 2` | `lambda = h = ln(mu) on the support of the acim; for mu = 2 the Lebesgue measure is invariant; for other mu the density is piecewise constant with jumps on the forward orbit of the critical value` |
| 352 | `8e462581` | `Row` | `doubling map x -> 2*x mod 1` | `Lebesgue measure invariant and ergodic; lambda = h = ln 2; mixing; correlations decay as 2**(-n)` |
| 353 | `6726990a` | `Row` | `Gauss map x -> frac(1/x)` | `invariant density 1/(ln(2)*(1+x)); lambda = pi**2/(6*ln 2) = 2.3731384; entropy pi**2/(6*ln 2); Khinchin and Levy constants follow` |
| 354 | `610da39d` | `Row` | `beta map x -> beta*x mod 1` | `Parry density, entropy ln(beta)` |
| 355 | `9f34a73f` | `Row` | `Chebyshev map T_k(x) = cos(k*arccos(x)), k >= 2` | `invariant density 1/(pi*sqrt(1-x**2)) on [-1,1]; lambda = h = ln(k)` |
| 356 | `1e2a6734` | `Row` | `z -> z**2 on the unit circle` | `Lebesgue (arc length) measure invariant; lambda = ln 2` |
| 357 | `bf7b3d0b` | `Row` | `Anosov cat map` | `Lebesgue measure; exponents +-ln((3+sqrt(5))/2) = +-0.9624236501; h = ln((3+sqrt(5))/2) = 2*ln(phi)` |
| 358 | `29d049c6` | `Row` | `baker's map` | `Lebesgue measure; exponents +-ln 2; h = ln 2` |
| | | | **Counting facts** | |
| 359 | `0b7ac76c` | `Row` | `number of fixed points of a hyperbolic toral automorphism A` | `abs(det(A - I)); for the cat map [[2,1],[1,1]]**n it is L_(2n) - 2 (Lucas numbers): 1, 5, 16, 45, 121` |
| 360 | `b75a8fe9` | `Row` | `golden mean shift (no two consecutive 1s)` | `number of points of period n is the Lucas number L_n = 1, 3, 4, 7, 11, 18, ...; entropy ln(phi)` |
| 361 | `13433eea` | `Row` | `subshift of finite type with transition matrix A` | `number of points with f**n(x) = x is trace(A**n); entropy ln(rho(A))` |
| 362 | `9dfcf26e` | `Row` | `full shift on N symbols` | `N**n points of period n; entropy ln N; Bernoulli measures are invariant` |


#### P06.C05 Named maps of the plane and of the circle  (leaves 363..390, 28 leaves)

| ord | key | kind | expression | Exact facts |
|---:|:---|:---|:---|:---|
| | | | **Henon map** | |
| 363 | `84145ca0` | `Row` | `definition` | `x' = 1 - a*x**2 + y, y' = b*x with real parameters a, b` |
| 364 | `bd0b9643` | `Row` | `Jacobian and inverse` | `det J = -b, so area contracts by abs(b); for b != 0 it is a diffeomorphism with inverse (x,y) -> (y/b, x - 1 + a*(y/b)**2); b = 0 gives the logistic-type map x' = 1 - a*x**2` |
| 365 | `4cedde92` | `Row` | `fixed points` | `x = (-(1-b) +- sqrt((1-b)**2 + 4*a))/(2*a), y = b*x; exist iff a >= -(1-b)**2/4 (fold at a = -(1-b)**2/4)` |
| 366 | `b8e58311` | `Row` | `multipliers at a fixed point` | `roots of lambda**2 + 2*a*x*lambda - b = 0, so lambda_1*lambda_2 = -b and lambda_1 + lambda_2 = -2*a*x` |
| 367 | `9ad50622` | `Row` | `first flip` | `a = 3*(1-b)**2/4 (eigenvalue -1 at x = (1-b)/(2*a)); for b = 0.3 this is a = 0.3675` |
| 368 | `290732cd` | `Row` | `classical parameters a = 1.4, b = 0.3` | `fixed points (0.6314, 0.1894) saddle and (-1.1314, -0.3394) repeller; Lyapunov exponents about 0.42 and -1.62 (sum = ln 0.3 = -1.204); attractor of fractal (box-counting) dimension about 1.26` |
| 369 | `2c154657` | `Row` | `strange attractor existence` | `Benedicks-Carleson (1991): for b small and a in a positive-measure set near a = 2 the Henon map has a strange attractor with a positive Lyapunov exponent` |
| 370 | `48cbf0fe` | `Row` | `area-preserving form` | `b = -1 gives x' = 1 - a*x**2 + y, y' = -x with det J = 1; its period-doubling cascade has delta = 8.7210972` |
| | | | **Lozi map x' = 1 - a*abs(x) + y, y' = b*x** | |
| 371 | `56755198` | `Row` | `definition and result` | `piecewise-linear analogue of Henon; for a = 1.7, b = 0.5 it has a robust strange attractor (Misiurewicz 1980); det J = -b` |
| | | | **Duffing map** | |
| 372 | `5082fc1e` | `Row` | `definition and fixed points` | `x' = y, y' = -b*x + a*y - y**3; fixed points (0,0) and (x,x) with x**2 = a - b - 1 (exist iff a > b + 1); det J = b` |
| | | | **Delayed logistic map x_(n+1) = r*x_n*(1 - x_(n-1))** | |
| 373 | `c7d12aba` | `Row` | `Neimark-Sacker at r = 2` | `fixed point 1 - 1/r has characteristic equation lambda**2 - lambda + (r-1) = 0; stable for 1 < r < 2, crossing the unit circle at r = 2 with arg(lambda) = pi/3 (so the bifurcation is a 1:6 rotation)` |
| | | | **Standard (Chirikov) map p' = p + K*sin(theta), theta' = theta + p'** | |
| 374 | `a0622294` | `Row` | `basic properties` | `area and orientation preserving (det J = 1), Jacobian [[1, K*cos(theta)],[1, 1 + K*cos(theta)]]; periodic in theta and p with period 2*pi, so it lives on the torus` |
| 375 | `4cedde92` | `Row` | `fixed points` | `(p,theta) = (0,0) hyperbolic with trace 2 + K for K > 0; (0,pi) elliptic with trace 2 - K for 0 < K < 4 and flip at K = 4` |
| 376 | `3533fdbf` | `Row` | `critical coupling` | `the last KAM curve (golden mean rotation number) breaks at K_c = 0.9716354 (Greene, MacKay); no invariant circle exists for K > 63/64 = 0.984375 (Mackay-Percival) and none for K > 4/3 (Mather's earlier bound)` |
| 377 | `63f6024a` | `Row` | `resonance overlap` | `Chirikov's estimate for global chaos is K approx pi**2/4 = 2.47 (overlap of the half-widths 2*sqrt(K) of neighbouring resonances against the spacing 2*pi), refined numerically to K_c = 0.9716` |
| 378 | `9d3b07ec` | `Row` | `accelerator modes` | `period-one orbits with p = 2*pi*m exist for K >= 2*pi*abs(m) and are linearly stable for 2*pi*abs(m) < K < sqrt(16 + (2*pi*m)**2) (for m = 1: 6.2832 < K < 7.4484)` |
| 379 | `fe4f0b5a` | `Row` | `quasilinear diffusion` | `for K much larger than 1 the momentum variance grows as K**2*n/2 (random phase approximation), corrected by Bessel-function oscillations in K` |
| | | | **Circle map x' = x + Omega - (K/(2*pi))*sin(2*pi*x) mod 1** | |
| 380 | `f3d316d5` | `Row` | `invertibility and rotation number` | `a homeomorphism iff abs(K) < 1 (K = 1 critical); rotation number rho(Omega) = lim (F**n(x) - x)/n exists, is continuous and nondecreasing in Omega, rational iff there are periodic orbits` |
| 381 | `78fd21be` | `Row` | `Arnold tongues` | `for rho = p/q the mode-locking interval has positive width for K > 0 (the 0/1 tongue is abs(Omega) <= K/(2*pi)); at K = 1 the union of all tongues has full Lebesgue measure (devil's staircase)` |
| 382 | `540ee81e` | `Row` | `Denjoy theorem` | `an orientation-preserving C**1 circle diffeomorphism with irrational rotation number and derivative of bounded variation is topologically conjugate to the rotation by that number; C**1 alone is not enough (Denjoy counterexample)` |
| 383 | `65bb1bb4` | `Row` | `Herman-Yoccoz theorem` | `a smooth (C**infinity or analytic) circle diffeomorphism whose rotation number is Diophantine is smoothly (respectively analytically) conjugate to the rotation` |
| | | | **Ricker map** | |
| 384 | `dfc6de15` | `Row` | `definition, fixed points and multiplier` | `x' = x*e**(r*(1 - x/K)); fixed points x = 0 (multiplier e**r) and x = K (multiplier 1 - r); stable for 0 < r < 2` |
| 385 | `febfd50c` | `Row` | `bifurcations` | `flip at r = 2, period-4 flip at r = 2.5265, accumulation (onset of chaos) at r approximately 2.692; the map is unimodal with maximum at x = K/r` |
| | | | **Gauss (exponential) map** | |
| 386 | `5313a13a` | `Row` | `definition and structure` | `x' = e**(-alpha*x**2) + beta, f'(x) = -2*alpha*x*e**(-alpha*x**2); the fixed point is stable iff abs(f') < 1 there; the standard bifurcation diagram is drawn for alpha = 6.2, beta in [-1,1]` |
| | | | **Ikeda map** | |
| 387 | `3a81397a` | `Row` | `optical-cavity map` | `z' = 1 + u*z*e**(i*(0.4 - 6/(1 + abs(z)**2))); for u = 0.9 a strange attractor appears; u < 0.6 gives a stable fixed point; the Jacobian determinant is u**2 (area contraction rate u**2)` |
| | | | **Newton maps and rational maps** | |
| 388 | `48fed2e3` | `Row` | `Newton map N(z) = z - p(z)/p'(z)` | `simple roots are superattracting fixed points; for z**2 - 1 the Moebius change w = (z-1)/(z+1) conjugates N to w -> w**2 exactly; for z**3 - 1 the basin boundaries are fractal and equal for the three roots` |
| 389 | `6dcba92e` | `Row` | `Newton map with a stable cycle` | `for p(z) = z**3 - 2*z + 2 the points 0 and 1 form an attracting 2-cycle of Newton's method (N(0) = 1, N(1) = 0) with multiplier 0 (superattracting)` |
| 390 | `74222e79` | `Row` | `Moebius map classification` | `z -> (a*z+b)/(c*z+d) with trace t and determinant D: parabolic iff t**2 = 4*D, elliptic iff t**2/D in [0,4), hyperbolic iff t**2/D > 4, loxodromic otherwise; the classification by t**2/D is the conjugacy class in PSL(2,C)` |


#### P06.C06 Conjugacies with exact examples and invariants  (leaves 391..407, 17 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Exact conjugacies** | |
| 391 | `6bf9b211` | `Row` | `logistic r = 4 to tent T(y) = 1 - abs(2*y - 1)` | `x = sin(pi*y/2)**2 conjugates y -> T(y) to x -> 4*x*(1-x) (homeomorphism of [0,1])` |
| 392 | `17de43c7` | `Row` | `logistic r = 4 to Chebyshev T_2` | `x = (1 - y)/2 conjugates y -> 2*y**2 - 1 to x -> 4*x*(1-x)` |
| 393 | `f531dffb` | `Row` | `z**2 - 2 to Chebyshev T_2` | `z = 2*y conjugates y -> 2*y**2 - 1 to z -> z**2 - 2 on [-2,2]` |
| 394 | `3fa7b882` | `Row` | `tent map as a factor of the doubling map` | `with folding map pi(x) = 1 - abs(2*x - 1), pi(2*x mod 1) = T(pi(x)): the tent map T(y) = 1 - abs(2*y-1) is a 2-to-1 factor of x -> 2*x mod 1 (semiconjugacy, not a conjugacy)` |
| 395 | `c20474c3` | `Row` | `doubling map to angle doubling` | `x -> 2*x on R/Z is conjugate to z -> z**2 on the unit circle through z = e**(2*pi*i*x)` |
| 396 | `b697ed29` | `Row` | `affine maps` | `x -> a*x + b with a != 1 is conjugate to x -> a*x by a translation; x -> x + b with b != 0 is conjugate to x -> x + 1 by scaling` |
| 397 | `356d628a` | `Row` | `quadratic maps` | `every quadratic polynomial z -> alpha*z**2 + beta*z + gamma with alpha != 0 is affinely conjugate to a unique z -> z**2 + c` |
| 398 | `04636f04` | `Row` | `logistic family to z**2 + c` | `x -> r*x*(1-x) is conjugate by z = r*(1/2 - x) to z -> z**2 + (r/2 - r**2/4)` |
| 399 | `cdc0e441` | `Row` | `Newton z**2 - 1 to squaring` | `w = (z-1)/(z+1) conjugates Newton's iteration to w -> w**2, so convergence of Newton's method from z is decided by abs(w)` |
| | | | **Invariants and classification** | |
| 400 | `af9fcd75` | `Row` | `smooth conjugacy invariants` | `periods of periodic orbits and their multipliers are invariants of C**1 conjugacy (Poincare); Lyapunov exponents of periodic orbits are invariants; of C**0 conjugacy the orbit structure, topological entropy and the periods are invariants but not the multipliers` |
| 401 | `33cdcf24` | `Row` | `hyperbolic linear maps (Kuiper-Robbin)` | `two hyperbolic linear automorphisms of R**n are topologically conjugate iff they have the same number of eigenvalues inside the unit circle and the same orientation behaviour on the stable and unstable subspaces` |
| 402 | `5108615e` | `Row` | `rotation number` | `the rotation number is a topological conjugacy invariant of circle homeomorphisms (up to sign for orientation reversing conjugacy); homeomorphisms with equal irrational rotation number and no wandering intervals are conjugate` |
| 403 | `04515d9b` | `Row` | `symbolic dynamics` | `the logistic map at r = 4 is semiconjugate to the full 2-shift by the itinerary map (x -> sequence of left/right symbols), injective except on a countable set` |
| 404 | `eb4f9dd6` | `Row` | `topological entropy as an invariant` | `entropy is invariant under conjugacy and, for expansive maps, upper semicontinuous; two shifts of finite type with different entropy are not conjugate (entropy ln rho(A))` |
| 405 | `da5ff06b` | `Row` | `Smale horseshoe` | `a transverse homoclinic point implies a horseshoe, a hyperbolic invariant Cantor set on which the map is conjugate to the full 2-shift (Birkhoff-Smale theorem); entropy at least ln 2` |
| 406 | `0ef8ae69` | `Row` | `shadowing lemma` | `near a hyperbolic set every pseudo-orbit with sufficiently small jumps is shadowed by a true orbit (Anosov, Bowen); pseudo-orbit error delta gives shadowing distance O(delta)` |
| 407 | `43befa0f` | `Row` | `KAM and twist maps` | `area-preserving twist maps with Diophantine rotation number have invariant circles persisting under small smooth perturbation (Moser twist theorem); Poincare-Birkhoff gives at least two periodic orbits of each rational rotation number between persisting circles` |


### Part P07 — BOUNDARY VALUE PROBLEMS, DISCRETE GREEN FUNCTIONS, STURM-LIOUVILLE AND JACOBI MATRICES  (leaves 408..464)


#### P07.C01 General linear boundary value problems  (leaves 408..415, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 408 | `be6507dd` | `Rule` | `Linear BVP statement` | `x_(n+1) = A_n*x_n + f_n for 0 <= n < T with the boundary condition M*x_0 + N*x_T = gamma; with Phi_n the fundamental matrix, Phi_0 = I, the problem has a unique solution for every f and gamma iff det(M + N*Phi_T) != 0` |
| 409 | `36f21a5e` | `Rule` | `BVP solution formula` | `x_n = Phi_n*(M + N*Phi_T)**(-1)*(gamma - N*sum_(m=0..T-1) Phi_T*Phi_(m+1)**(-1)*f_m) + sum_(m=0..n-1) Phi_n*Phi_(m+1)**(-1)*f_m (invertible A_m)` |
| 410 | `fd6b4dd3` | `Rule` | `Green's matrix` | `G(n,m) = Phi_n*(M + N*Phi_T)**(-1)*(-N*Phi_T*Phi_(m+1)**(-1)) + (Phi_n*Phi_(m+1)**(-1) if m < n else 0), so that x_n = sum_(m=0..T-1) G(n,m)*f_m for gamma = 0` |
| 411 | `a19573c1` | `Rule` | `Fredholm alternative for BVPs` | `either the homogeneous problem has only the trivial solution (and then the inhomogeneous problem is uniquely solvable) or it has a nontrivial solution and the inhomogeneous problem is solvable iff f is orthogonal to all solutions of the adjoint homogeneous problem` |
| 412 | `c3a2c95b` | `Rule` | `Periodic problem` | `x_(n+1) = A_n*x_n + f_n, x_0 = x_T has a unique T-periodic solution iff 1 is not an eigenvalue of the monodromy matrix Phi_T (Floquet multiplier 1 is the resonance)` |
| 413 | `ab1050e3` | `Rule` | `Scalar periodic problem` | `x_(n+1) = a*x_n + f_n with x_N = x_0 has the unique solution x_0 = (sum_(k=0..N-1) a**(N-1-k)*f_k)/(1 - a**N) when a**N != 1` |
| 414 | `a08eda95` | `Rule` | `Two-point second-order BVP` | `x_(n+1) - 2*c*x_n + x_(n-1) = 0, x_0 = A, x_N = B has a unique solution iff U_(N-1)(c) != 0 (c != cos(k*pi/N), k = 1..N-1); for c = cosh(kappa) it is x_j = (A*sinh(kappa*(N-j)) + B*sinh(kappa*j))/sinh(kappa*N)` |
| 415 | `becd8024` | `Rule` | `Determinant of the tridiagonal Toeplitz matrix with diagonal 2*c and off-diagonals -1 of order n` | `D_n = U_n(c) (Chebyshev of the second kind), D_n = 2*c*D_(n-1) - D_(n-2), D_0 = 1, D_1 = 2*c; for c = 1 this equals n + 1` |


#### P07.C02 Constant-coefficient problems and exact Green functions  (leaves 416..427, 12 leaves)

| ord | key | kind | expression | Exact formula |
|---:|:---|:---|:---|:---|
| | | | **Dirichlet problem -(u_(j+1) - 2*u_j + u_(j-1)) = f_j, u_0 = u_N = 0** | |
| 416 | `6b126d64` | `Row` | `Green function` | `u_j = sum_(k=1..N-1) G(j,k)*f_k with G(j,k) = min(j,k)*(N - max(j,k))/N (symmetric, positive)` |
| 417 | `1414b35b` | `Row` | `matrix and inverse` | `the tridiagonal matrix tridiag(-1,2,-1) of order N-1 has determinant N and inverse G` |
| 418 | `6b54093c` | `Row` | `eigenpairs` | `lambda_m = 2 - 2*cos(m*pi/N) = 4*sin(m*pi/(2*N))**2, eigenvectors phi_m(j) = sqrt(2/N)*sin(j*m*pi/N), m = 1..N-1 (orthonormal)` |
| 419 | `435e967e` | `Row` | `spectral expansion` | `G(j,k) = sum_(m=1..N-1) phi_m(j)*phi_m(k)/lambda_m = min(j,k)*(N - max(j,k))/N` |
| | | | **Dirichlet problem with mass term** | |
| 420 | `fd8e4faa` | `Row` | `Green function (cosh(kappa) = 1 + m**2/2, operator -Delta2 u + m**2*u)` | `G(j,k) = sinh(kappa*min(j,k))*sinh(kappa*(N - max(j,k)))/(sinh(kappa)*sinh(kappa*N))` |
| 421 | `d679c03f` | `Row` | `infinite line` | `G(j) = e**(-kappa*abs(j))/(2*sinh(kappa)) for -u_(j+1) + (2 + m**2)*u_j - u_(j-1) = delta_(j,0)` |
| 422 | `56a18b89` | `Row` | `periodic ring of N sites` | `G(j) = cosh(kappa*(N/2 - j))/(2*sinh(kappa)*sinh(kappa*N/2)) for 0 <= j <= N, from summing the image charges over the infinite line` |
| | | | **Neumann problems** | |
| 423 | `55a2275f` | `Row` | `Neumann with ghost points u_(-1) = u_1, u_(N+1) = u_(N-1)` | `eigenvalues 2 - 2*cos(m*pi/N), m = 0..N, eigenvectors cos(m*j*pi/N) (the DCT-I basis); zero eigenvalue with constant eigenvector, so the problem is solvable iff the weighted sum of f vanishes` |
| 424 | `00d45c4f` | `Row` | `Neumann with half-sample symmetry u_(-1) = u_0, u_N = u_(N-1) on j = 0..N-1` | `eigenvalues 2 - 2*cos(m*pi/N), m = 0..N-1, eigenvectors cos(m*(j + 1/2)*pi/N) (the DCT-II basis)` |
| | | | **Periodic and Robin problems** | |
| 425 | `ede0adbd` | `Row` | `periodic ring Z_N` | `eigenvalues 2 - 2*cos(2*pi*m/N), eigenvectors e**(2*pi*i*j*m/N)/sqrt(N), m = 0..N-1 (DFT basis); singular (zero mode) so solvable iff sum_j f_j = 0, solution unique up to a constant` |
| 426 | `5dbc72bc` | `Row` | `periodic with mass` | `resolvent (m**2 - Delta2)**(-1) has circulant symbol 1/(m**2 + 2 - 2*cos(2*pi*m'/N)) (use the DFT: u = IDFT(DFT(f)/symbol))` |
| 427 | `78b0b7f6` | `Row` | `Toeplitz tridiagonal general` | `the matrix tridiag(b, a, c) of order n has eigenvalues a + 2*sqrt(b*c)*cos(k*pi/(n+1)), k = 1..n, with eigenvectors ((b/c)**(j/2)*sin(j*k*pi/(n+1)))_j (bc > 0 for real spectrum)` |


#### P07.C03 Sturm-Liouville difference operators and discrete Sturm theory  (leaves 428..442, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 428 | `b30e8964` | `Rule` | `Discrete Sturm-Liouville problem` | `Delta(p_(n-1)*Delta x_(n-1)) + q_n*x_n + lambda*w_n*x_n = 0 for n = 1..N-1 with p_n > 0, w_n > 0 and Dirichlet data x_0 = x_N = 0 (equivalent to a Jacobi matrix eigenproblem for a symmetric tridiagonal matrix)` |
| 429 | `f0783204` | `Rule` | `Spectral theory` | `the eigenvalues are real and simple, lambda_1 < ... < lambda_(N-1), the eigenvectors are orthogonal in the weight w, and the eigenvector for lambda_m has exactly m-1 sign changes (generalised zeros) (discrete Sturm oscillation theorem)` |
| 430 | `774e2b79` | `Rule` | `Cauchy interlacing for Jacobi matrices` | `the eigenvalues of the leading principal submatrix J_(n-1) strictly interlace the eigenvalues of J_n when all off-diagonal entries are nonzero` |
| 431 | `0117f565` | `Rule` | `Sturm sequence` | `for a Jacobi matrix with monic characteristic polynomials p_k(lambda) = det(lambda*I - J_k), p_0 = 1, p_(k+1) = (lambda - a_k)*p_k - b_k**2*p_(k-1), the number of eigenvalues of J_n greater than lambda equals the number of sign changes in p_0(lambda),...,p_n(lambda) (bisection counts eigenvalues in O(n) operations per lambda)` |
| 432 | `4bf48a2c` | `Rule` | `Sturm separation theorem` | `between two consecutive generalised zeros of a nontrivial solution of the second-order equation there is exactly one generalised zero of any linearly independent solution` |
| 433 | `a5a4f5e8` | `Rule` | `Discrete Sturm comparison theorem` | `for (1) Delta(p_n*Delta x_n) + q_n*x_(n+1) = 0 and (2) Delta(P_n*Delta y_n) + Q_n*y_(n+1) = 0 with 0 < P_n <= p_n and Q_n >= q_n, between two generalised zeros of a nontrivial solution of (1) every solution of (2) has a generalised zero` |
| 434 | `21f599ac` | `Rule` | `Generalised zero` | `a sequence x has a generalised zero in the interval (n, n+1] if x_n*x_(n+1) < 0 or x_(n+1) = 0; sign changes between consecutive indices therefore count as zeros` |
| 435 | `f704b31d` | `Rule` | `Nonoscillation and quadratic forms` | `Delta(p_n*Delta x_n) + q_n*x_(n+1) = 0 with p_n > 0 is disconjugate on [N, infinity) iff the form sum_(n>=N) (p_n*(Delta y_n)**2 - q_n*y_(n+1)**2) is positive definite on finitely supported sequences with y_N = 0 (Jacobi condition); equivalently the Riccati equation for z_n = p_n*Delta x_n/x_n has a solution on [N, infinity)` |
| 436 | `e541adb7` | `Rule` | `Discrete Euler (Kneser-type) equation` | `x_(n+1) - 2*x_n + x_(n-1) + (gamma/n**2)*x_n = 0 is oscillatory for gamma > 1/4 and nonoscillatory for gamma < 1/4 (the discrete analogue of t**2*x'' + gamma*x = 0, whose solutions behave like n**(1/2)*cos(sqrt(gamma - 1/4)*ln n))` |
| 437 | `c92438e5` | `Rule` | `Leighton-type criterion` | `if q_n >= 0 and sum_n q_n = infinity then Delta**2 x_n + q_n*x_(n+1) = 0 is oscillatory (discrete analogue of the Leighton-Wintner theorem for x'' + q*x = 0)` |
| 438 | `e9e27f96` | `Rule` | `Discrete Wirtinger-Poincare inequality` | `for u with u_0 = u_N = 0, sum_(j=0..N-1) (u_(j+1) - u_j)**2 >= 4*sin(pi/(2*N))**2*sum_(j=1..N-1) u_j**2, with equality for u_j = sin(pi*j/N); in particular the constant is at least 4/N**2` |
| 439 | `104a5660` | `Rule` | `Discrete maximum principle` | `if -Delta2 u_j + q_j*u_j >= 0 with q_j >= 0 in the interior and u_0, u_N >= 0 then u_j >= 0 for all j (the matrix is an M-matrix with nonnegative inverse, the Green function is nonnegative)` |
| 440 | `bdfd74d4` | `Rule` | `Prufer transformation (discrete)` | `writing x_n = r_n*sin(theta_n), p_n*Delta x_n = r_n*cos(theta_n) converts the Sturm-Liouville equation to a first-order system for the angle theta_n, whose total rotation counts the generalised zeros` |
| 441 | `d5d019f2` | `Rule` | `Self-adjointness` | `the operator L x = -Delta(p_(n-1)*Delta x_(n-1)) + q_n*x_n with Dirichlet conditions is symmetric on l**2 with the Green (Lagrange) identity sum_n (y_n*(L x)_n - x_n*(L y)_n) = [p_n*(x_(n+1)*y_n - x_n*y_(n+1))] boundary terms` |
| 442 | `5d6cb8c6` | `Rule` | `Limit-point criteria` | `the half-line Jacobi operator with bounded a_n, b_n is essentially self-adjoint (limit-point case); Carleman's condition sum_n 1/b_n = infinity also implies essential self-adjointness and determinacy of the moment problem` |


#### P07.C04 Jacobi matrices, orthogonal polynomials and the three-term recurrence  (leaves 443..464, 22 leaves)

| ord | key | kind | expression | Recurrence coefficients (monic: a_n, b_n**2) and weight |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 443 | `7fa43bde` | `Rule` | `Three-term recurrence` | `monic orthogonal polynomials satisfy P_(n+1)(x) = (x - a_n)*P_n(x) - b_n**2*P_(n-1)(x), P_(-1) = 0, P_0 = 1, with a_n real and b_n > 0; P_n(x) = det(x*I - J_n) for the Jacobi matrix J_n = tridiag(b, a, b) of order n` |
| 444 | `9f1442a9` | `Rule` | `Favard theorem` | `any sequence defined by the recurrence with real a_n and b_n > 0 is a sequence of monic polynomials orthogonal with respect to some positive Borel measure on R (Favard 1935)` |
| 445 | `e71078b9` | `Rule` | `Zeros of orthogonal polynomials` | `all n zeros of P_n are real, simple, lie in the convex hull of the support, and the zeros of P_n and P_(n+1) interlace strictly (consequence of the Sturm and Cauchy interlacing)` |
| 446 | `48109162` | `Rule` | `Christoffel-Darboux formula` | `sum_(k=0..n) p_k(x)*p_k(y) = (b_(n+1)*(p_(n+1)(x)*p_n(y) - p_n(x)*p_(n+1)(y)))/(x - y) for orthonormal p_k with recurrence coefficients a_n, b_n` |
| 447 | `699c2478` | `Rule` | `Golub-Welsch algorithm` | `the n-point Gauss quadrature rule for the measure mu has nodes equal to the eigenvalues of J_n and weights w_i = mu_0*(first component of the i-th normalised eigenvector)**2; cost O(n**2) with the implicit QL algorithm` |
| 448 | `94a82c5c` | `Rule` | `Stieltjes procedure and Chebyshev algorithm` | `recurrence coefficients are computed from discrete inner products (Stieltjes, stable) or from moments (Chebyshev modified moments, ill-conditioned for ordinary moments with condition number growing exponentially in n)` |
| 449 | `53bc2d32` | `Rule` | `Weyl function and continued fraction` | `m(z) = integral(d mu(x)/(x - z)) = 1/(a_0 - z - b_1**2/(a_1 - z - b_2**2/(a_2 - z - ...))) (Jacobi continued fraction, convergents are ratios of consecutive associated polynomials)` |
| 450 | `6d724c25` | `Rule` | `Free Jacobi operator` | `the doubly infinite matrix with a_n = 0, b_n = 1 has purely absolutely continuous spectrum [-2,2] and resolvent (H - z)**(-1)(n,m) = zeta**abs(n-m)/(zeta - 1/zeta) with z = zeta + 1/zeta, abs(zeta) < 1` |
| 451 | `e8656113` | `Rule` | `Spectral measure of the free half-line operator` | `d mu(x) = sqrt(4 - x**2)/(2*pi) dx on [-2,2] (Wigner semicircle) for the unit-offdiagonal half-line matrix, whose orthogonal polynomials are U_n(x/2)` |
| 452 | `4000fd50` | `Rule` | `Path graph adjacency` | `the matrix tridiag(1,0,1) of order n has characteristic polynomial U_n(x/2) and eigenvalues 2*cos(k*pi/(n+1)), k = 1..n` |
| | | | **Classical continuous families** | |
| 453 | `36e9cd34` | `Row` | `Legendre on [-1,1], weight 1` | `a_n = 0, b_n**2 = n**2/(4*n**2 - 1)` |
| 454 | `ebc5bea1` | `Row` | `Chebyshev first kind, weight 1/sqrt(1-x**2)` | `a_n = 0, b_1**2 = 1/2, b_n**2 = 1/4 for n >= 2` |
| 455 | `b05452db` | `Row` | `Chebyshev second kind, weight sqrt(1-x**2)` | `a_n = 0, b_n**2 = 1/4` |
| 456 | `06c529b4` | `Row` | `Hermite (probabilists), weight e**(-x**2/2)` | `a_n = 0, b_n**2 = n` |
| 457 | `f86d8156` | `Row` | `Hermite (physicists), weight e**(-x**2)` | `a_n = 0, b_n**2 = n/2` |
| 458 | `60318d9f` | `Row` | `Laguerre generalised, weight x**alpha*e**(-x) on (0,inf)` | `a_n = 2*n + 1 + alpha, b_n**2 = n*(n + alpha)` |
| 459 | `97074847` | `Row` | `Jacobi weight (1-x)**alpha*(1+x)**beta` | `a_n = (beta**2 - alpha**2)/((2*n + alpha + beta)*(2*n + alpha + beta + 2)), b_n**2 = 4*n*(n+alpha)*(n+beta)*(n+alpha+beta)/((2*n+alpha+beta)**2*(2*n+alpha+beta+1)*(2*n+alpha+beta-1))` |
| | | | **Discrete orthogonal polynomials (difference equations in x)** | |
| 460 | `4a456225` | `Row` | `Charlier C_n(x;a), weight a**x/x! on x = 0,1,2,..., a > 0` | `recurrence -x*C_n = a*C_(n+1) - (n+a)*C_n + n*C_(n-1); difference equation in x: -n*C_n(x) = a*C_n(x+1) - (x+a)*C_n(x) + x*C_n(x-1); C_n(x;a) = 2F0(-n,-x;;-1/a)` |
| 461 | `88787ef4` | `Row` | `Krawtchouk K_n(x;p,N), weight binomial(N,x)*p**x*(1-p)**(N-x), x = 0..N` | `recurrence -x*K_n = p*(N-n)*K_(n+1) - (p*(N-n) + n*(1-p))*K_n + n*(1-p)*K_(n-1); K_n(x;p,N) = 2F1(-n,-x;-N;1/p)` |
| 462 | `78b27f62` | `Row` | `Meixner M_n(x;beta,c), weight (beta)_x*c**x/x! on x = 0,1,..., beta > 0, 0 < c < 1` | `recurrence (c-1)*x*M_n = c*(n+beta)*M_(n+1) - (n + (n+beta)*c)*M_n + n*M_(n-1); M_n(x;beta,c) = 2F1(-n,-x;beta;1 - 1/c)` |
| 463 | `cfaa631a` | `Row` | `Hahn Q_n(x;alpha,beta,N)` | `weight binomial(alpha+x,x)*binomial(beta+N-x,N-x) on x = 0..N; the discrete analogue of the Jacobi polynomials` |
| 464 | `cdc6f932` | `Row` | `Askey scheme bispectrality` | `classical discrete orthogonal polynomials satisfy both a three-term recurrence in n and a second-order difference equation in the lattice variable x; Leonard (1982) classified the orthogonal polynomial systems with this dual property (the Askey-Wilson and q-Racah polynomials at the top of the scheme)` |


### Part P08 — DISCRETE RICCATI, LYAPUNOV AND SYLVESTER EQUATIONS (CONTROL)  (leaves 465..485)


#### P08.C01 Discrete algebraic Riccati equation (DARE) and LQR  (leaves 465..485, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 465 | `5c17a6b3` | `Rule` | `LQR problem` | `minimise J = sum_(k>=0) (x_k**T*Q*x_k + u_k**T*R*u_k) subject to x_(k+1) = A*x_k + B*u_k with Q >= 0 (symmetric), R > 0; the optimal control is the linear feedback u_k = -K*x_k and the optimal cost is x_0**T*P*x_0` |
| 466 | `8c0db2eb` | `Rule` | `DARE` | `P = A**T*P*A - A**T*P*B*(R + B**T*P*B)**(-1)*B**T*P*A + Q; equivalent form P = A**T*P*(I + B*R**(-1)*B**T*P)**(-1)*A + Q when A is invertible or P is nonsingular` |
| 467 | `0b4305ca` | `Rule` | `Optimal gain` | `K = (R + B**T*P*B)**(-1)*B**T*P*A and the closed-loop matrix A - B*K is Schur stable for the stabilising solution` |
| 468 | `5d3e4b4d` | `Rule` | `LQR existence and uniqueness` | `if (A,B) is stabilisable and (C,A) is detectable with Q = C**T*C, the DARE has a unique positive semidefinite solution P and it is the stabilising solution (spectral radius of A - B*K < 1); if (C,A) is observable then P > 0` |
| 469 | `34fae8d7` | `Rule` | `Riccati difference equation` | `the finite-horizon solution is P_k = Q + A**T*P_(k+1)*A - A**T*P_(k+1)*B*(R + B**T*P_(k+1)*B)**(-1)*B**T*P_(k+1)*A with terminal value P_N = Q_f, run backward; the minimal cost is x_0**T*P_0*x_0` |
| 470 | `1e746df7` | `Rule` | `Monotone convergence` | `with P_N = 0 the backward iterates increase monotonically (in the Loewner order) to the minimal positive semidefinite solution of the DARE; under stabilisability and detectability they converge to the stabilising solution for any P_N >= 0` |
| 471 | `e839d92d` | `Rule` | `Scalar DARE closed form` | `for scalars a, b, q > 0, r > 0, b != 0 the stabilising solution is p = ((q*b**2 - r*(1 - a**2)) + sqrt((q*b**2 - r*(1 - a**2))**2 + 4*b**2*q*r))/(2*b**2), the positive root of b**2*p**2 + (r*(1 - a**2) - q*b**2)*p - q*r = 0` |
| 472 | `697b24c1` | `Rule` | `Scalar gain and closed loop` | `k = a*b*p/(r + b**2*p) and the closed-loop pole a - b*k = a*r/(r + b**2*p) has modulus < 1` |
| 473 | `422d562f` | `Rule` | `Radon lemma` | `the Riccati difference equation is linearised by P_k = Y_k*X_k**(-1) where the pair (X_k,Y_k) obeys a linear recursion whose matrix is the symplectic matrix S below (the matrix analogue of the scalar Moebius case of the first-order part)` |
| 474 | `949200d1` | `Rule` | `Symplectic matrix` | `for invertible A the matrix S = [[A + G*A**(-T)*Q, -G*A**(-T)],[-A**(-T)*Q, A**(-T)]] with G = B*R**(-1)*B**T satisfies S**T*J*S = J, has eigenvalues in pairs (lambda, 1/lambda), and S*[I;P] = [I;P]*(A + G*A**(-T)*(Q - P)) with the closed-loop eigenvalues inside the unit disc; the stabilising solution is P = Y*X**(-1) for a basis [X;Y] of the stable invariant subspace of S` |
| 475 | `8f4f41d7` | `Rule` | `Newton-Kleinman (Hewer) iteration` | `given a stabilising K_0, solve the Stein equation (A - B*K_j)**T*P_j*(A - B*K_j) - P_j + Q + K_j**T*R*K_j = 0 and set K_(j+1) = (R + B**T*P_j*B)**(-1)*B**T*P_j*A; converges quadratically to the stabilising solution with P_0 >= P_1 >= ... >= P and each iterate stabilising` |
| 476 | `7b4ecd9e` | `Rule` | `Structure-preserving doubling algorithm (SDA): A_0 = A, G_0 = B*R**(-1)*B**T, H_0 = Q; A_(k+1) = A_k*(I + G_k*H_k)**(-1)*A_k, G_(k+1) = G_k + A_k*(I + G_k*H_k)**(-1)*G_k*A_k**T, H_(k+1) = H_k + A_k**T*H_k*(I + G_k*H_k)**(-1)*A_k; H_k` | `P and A_k -> 0 quadratically when the stabilising solution exists and the spectral radius of the closed loop is less than 1` |
| 477 | `57e1fc1b` | `Rule` | `Kalman filter duality` | `the filter error covariance obeys P_(k+1) = A*P_k*A**T - A*P_k*C**T*(C*P_k*C**T + V)**(-1)*C*P_k*A**T + W, the DARE for the dual pair (A**T, C**T) with Q = W, R = V; the steady-state Kalman gain is L = A*P*C**T*(C*P*C**T + V)**(-1) and the filter A - L*C is Schur stable for the stabilising solution` |
| 478 | `4994f84b` | `Rule` | `LQG separation` | `optimal output-feedback regulation combines the LQR gain K and the Kalman gain L independently (separation principle); the closed-loop spectrum is spec(A - B*K) union spec(A - L*C)` |
| 479 | `9ff2f981` | `Rule` | `Discrete bounded real lemma` | `for the stable system G(z) = C*(z*I - A)**(-1)*B + D, the H-infinity norm satisfies norm(G)_inf < 1 iff there is P > 0 with [[A**T*P*A - P, A**T*P*B, C**T],[B**T*P*A, B**T*P*B - I, D**T],[C, D, -I]] < 0` |
| 480 | `ab78b82a` | `Rule` | `Discrete KYP lemma` | `for stable (A,B), the frequency-domain inequality [(e**(i*w)*I - A)**(-1)*B; I]**H*M*[(e**(i*w)*I - A)**(-1)*B; I] <= 0 for all w holds iff there exists a symmetric P with M + [[A**T*P*A - P, A**T*P*B],[B**T*P*A, B**T*P*B]] <= 0 (a linear matrix inequality)` |
| 481 | `660184dd` | `Rule` | `H2 norm` | `for stable G(z) = C*(z*I - A)**(-1)*B, norm(G)_2**2 = trace(C*W*C**T) = trace(B**T*Q_o*B) where W and Q_o are the reachability and observability Gramians solving A*W*A**T - W + B*B**T = 0 and A**T*Q_o*A - Q_o + C**T*C = 0` |
| 482 | `f525dbdf` | `Rule` | `Hankel singular values` | `the square roots of the eigenvalues of W*Q_o are input-output invariants; balanced truncation to order r satisfies norm(G - G_r)_inf <= 2*sum_(i>r) sigma_i (also valid in discrete time, Al-Saggaf and Franklin)` |
| 483 | `be91d12f` | `Rule` | `Discrete Lyapunov and Stein solution by doubling (Smith's method)` | `X_(k+1) = X_k + A_k*X_k*A_k**T, A_(k+1) = A_k**2, X_0 = Q, converges quadratically to the solution of X - A*X*A**T = Q for rho(A) < 1, with X_k = sum_(j<2**k) A**j*Q*(A**T)**j` |
| 484 | `159eeef4` | `Rule` | `Bartels-Stewart (Schur) algorithm` | `for A*X*A**T - X = -Q reduce A to real Schur form A = U*T*U**T and solve the quasi-triangular Stein equation block by block in O(n**3) flops; the Hammarling variant solves directly for the Cholesky factor of X from a factor of Q` |
| 485 | `1fb32d7f` | `Rule` | `Lyapunov inequality (LMI)` | `the matrix A is Schur stable iff there is P > 0 with A**T*P*A - P < 0; for robust stability of a polytope co{A_1,...,A_m} a common P is a sufficient (quadratic stability) condition that is not necessary` |


### Part P09 — DELAY, VOLTERRA AND FRACTIONAL DIFFERENCE EQUATIONS  (leaves 486..516)


#### P09.C01 Delay difference equations  (leaves 486..494, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 486 | `252783fa` | `Rule` | `Delay equation and lift` | `x_(n+1) = a_0*x_n + a_1*x_(n-1) + ... + a_k*x_(n-k) is a linear recurrence of order k+1 with characteristic polynomial lambda**(k+1) - a_0*lambda**k - ... - a_k; the lifted state (x_n,...,x_(n-k)) obeys a companion-matrix system` |
| 487 | `5bddf4b6` | `Rule` | `Delay-independent sufficient stability` | `if sum_j abs(a_j) < 1 then all roots of the characteristic polynomial satisfy abs(lambda) < 1 (Rouche), for every delay structure` |
| 488 | `2e2d304e` | `Rule` | `Positive-coefficient case` | `for a_j >= 0 the characteristic polynomial has a unique positive root lambda_1 that dominates all roots in modulus (Perron-Frobenius) and lambda_1 < 1 iff sum_j a_j < 1, lambda_1 = 1 iff sum_j a_j = 1` |
| 489 | `8ee981d3` | `Rule` | `Single-delay stability of the second-order case` | `x_(n+1) = a*x_n + b*x_(n-1) is asymptotically stable iff abs(b) < 1 and abs(a) < 1 - b (the triangle region of the degree-two Jury test)` |
| 490 | `b50d8139` | `Rule` | `Levin-May theorem` | `x_(n+1) = x_n - p*x_(n-k) (p > 0, integer k >= 1) is asymptotically stable iff 0 < p < 2*cos(k*pi/(2*k+1)); the bound is 1 for k = 1, 2*cos(2*pi/5) = 0.6180 for k = 2, 2*cos(3*pi/7) = 0.4450 for k = 3, and it decreases to 0 as k grows` |
| 491 | `21ece32b` | `Rule` | `Boundary of the Levin-May region` | `at p = 2*cos(k*pi/(2*k+1)) the equation lambda**(k+1) - lambda**k + p = 0 has the conjugate pair e**(+-i*pi/(2*k+1)) on the unit circle (a Neimark-Sacker type bifurcation of the delay equation) and all other roots inside` |
| 492 | `9bfe9a0f` | `Rule` | `Delayed logistic family` | `x_(n+1) = r*x_n*(1 - x_(n-k)) linearises at x = 1 - 1/r to y_(n+1) = y_n - (r-1)*y_(n-k), so the fixed point is stable iff 1 < r < 1 + 2*cos(k*pi/(2*k+1)) (k = 1: r < 2)` |
| 493 | `289e3f15` | `Rule` | `Hutchinson-Wright discrete equation` | `x_(n+1) = x_n*e**(r*(1 - x_(n-k))) linearises to y_(n+1) = y_n - r*y_(n-k) at x = 1, so stability needs 0 < r < 2*cos(k*pi/(2*k+1)) (k = 0 gives r < 2, the Ricker flip)` |
| 494 | `a59fce7b` | `Rule` | `Scalar equation with delay and a stabilising term` | `x_(n+1) = a*x_n + b*x_(n-k) has the delay-independent stability condition abs(a) + abs(b) < 1, and for abs(a) + abs(b) >= 1 the stability region depends on k (Kuruklis 1994 gives the exact region)` |


#### P09.C02 Volterra difference equations and resolvents  (leaves 495..505, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 495 | `55c2aba5` | `Rule` | `Volterra equation of the second kind (convolution type)` | `x_n = f_n + sum_(j=0..n-1) k_(n-j)*x_j (n >= 0); its unique solution is x_n = f_n + sum_(j=0..n-1) r_(n-j)*f_j with resolvent r_n = k_n + sum_(j=1..n-1) k_j*r_(n-j) (r_1 = k_1)` |
| 496 | `6accb3f5` | `Rule` | `Resolvent generating function` | `if K(z) = sum_(n>=1) k_n*z**n and R(z) = sum_(n>=1) r_n*z**n then R(z) = K(z)/(1 - K(z)), equivalently 1 + R(z) = 1/(1 - K(z)) (solution by generating functions or the Z-transform: see the Z-transform catalogs)` |
| 497 | `192954d6` | `Rule` | `Volterra equation of the first kind` | `sum_(j=0..n) k_(n-j)*x_j = f_n with k_0 != 0 has the unique solution x_n = (f_n - sum_(j=0..n-1) k_(n-j)*x_j)/k_0 (triangular), or in generating functions X(z) = F(z)/K(z); if k_0 = 0 the equation is ill-posed unless f_0 = 0 and the problem reduces to one of the equation with kernel shifted by one index` |
| 498 | `d85fd3b1` | `Rule` | `Volterra-type difference equation x_(n+1) = a*x_n + sum_(j=0..n) k_(n-j)*x_j + f_n` | `with unilateral Z-transform X(z)*(z - a - K(z)) = z*x_0 + F(z) where K(z) = sum_(m>=0) k_m*z**(-m), so the characteristic equation is z = a + K(z)` |
| 499 | `484ee6a3` | `Rule` | `Paley-Wiener theorem (difference version)` | `if sum_n abs(k_n) < infinity then the resolvent r belongs to l**1 iff 1 - K(z) != 0 for all abs(z) <= 1 (equivalently the solution map is bounded on l**1 and on l**infinity)` |
| 500 | `8538251a` | `Rule` | `Perron-type l**1 stability for Volterra equations: x_(n+1) = a*x_n + sum_(j<=n) k_(n-j)*x_j with a + sum abs(k_j) < 1 gives x_n` | `0 for every initial value (a sufficient condition from the weighted sum)` |
| 501 | `248bb4d1` | `Rule` | `Renewal equation: u_n = f_n + sum_(j=1..n) k_j*u_(n-j) with k_j >= 0, sum_j k_j = 1, mu = sum_j j*k_j < infinity and aperiodic kernel has u_n` | `(sum_n f_n)/mu (Erdos-Feller-Pollard renewal theorem); for the delta-forcing f = delta_0 this is the renewal sequence of a recurrent event with mean recurrence time mu` |
| 502 | `3054db89` | `Rule` | `Discrete Gronwall inequality` | `if u_n <= a_n + sum_(k<n) b_k*u_k with b_k >= 0 then u_n <= a_n + sum_(k<n) a_k*b_k*prod_(j=k+1..n-1) (1 + b_j); for nondecreasing a_n this gives u_n <= a_n*prod_(k<n)(1 + b_k) <= a_n*exp(sum_(k<n) b_k)` |
| 503 | `edd4105d` | `Rule` | `Discrete Bellman-Gronwall in convolution form` | `if u_n <= c + sum_(k<n) b*u_k then u_n <= c*(1 + b)**n, which is attained by the equation u_n = c*(1+b)**n (first-order linear equation u_(n+1) = (1+b)*u_n)` |
| 504 | `7b4ed46a` | `Rule` | `Exponential kernel reduction` | `x_(n+1) = a*x_n + sum_(j=0..n) b**(n-j)*x_j is equivalent to the order-two recurrence x_(n+2) = (a + b + 1)*x_(n+1) - a*b*x_n with x_1 = (a + 1)*x_0 (the kernel b**m is annihilated by E - b)` |
| 505 | `7fad138b` | `Rule` | `Rational kernels` | `if K(z) is a rational function then the Volterra equation is equivalent to a linear recurrence of finite order whose characteristic polynomial is the numerator of z - a - K(z); exponential kernels k_m = c*b**m are the simplest case` |


#### P09.C03 Fractional difference equations (definitions and identities)  (leaves 506..516, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 506 | `14f75e36` | `Rule` | `Falling factorial of real order` | `t**(nu) (falling) = Gamma(t + 1)/Gamma(t + 1 - nu); it satisfies Delta t**(nu) = nu*t**(nu - 1) (Delta the forward difference in t)` |
| 507 | `bc14d22d` | `Rule` | `Fractional sum (Miller-Ross, Atici-Eloe)` | `for nu > 0, (Delta_a**(-nu) f)(t) = (1/Gamma(nu))*sum_(s=a..t-nu) (t - s - 1)**(nu - 1) (falling)*f(s), defined for t in {a + nu, a + nu + 1, ...}` |
| 508 | `24ab7d82` | `Rule` | `Fractional difference (Riemann-Liouville type)` | `for m - 1 < nu <= m, Delta_a**nu f(t) = Delta**m Delta_a**(-(m - nu)) f(t); the Caputo-type version applies Delta**m first to f and then the fractional sum` |
| 509 | `7a07ee71` | `Rule` | `Fractional power rule` | `for mu > -1, nu > 0 and t in {a + mu + nu, a + mu + nu + 1, ...}, (1/Gamma(nu))*sum_(s=a+mu..t-nu) (t - s - 1)**(nu - 1) (falling)*(s - a)**(mu) (falling) = (Gamma(mu + 1)/Gamma(mu + nu + 1))*(t - a)**(mu + nu) (falling), the analogue of the Riemann-Liouville integral of a power (the sum starts at a + mu; for mu = 0, nu = 1 it gives t - a)` |
| 510 | `445ecde1` | `Rule` | `Index law` | `Delta**(-mu) Delta**(-nu) f = Delta**(-mu - nu) f for mu, nu > 0 (semigroup property of the fractional sum); fractional differences satisfy this law only with additional initial-condition terms` |
| 511 | `c0a5ab80` | `Rule` | `Gruenwald-Letnikov difference` | `(Delta_h**alpha f)(t) = h**(-alpha)*sum_(k=0..n) w_k**(alpha)*f(t - k*h) with w_k**(alpha) = (-1)**k*binomial(alpha,k), generating function sum_k w_k**(alpha)*z**k = (1 - z)**alpha` |
| 512 | `b1ed7913` | `Rule` | `Gruenwald weights recursion` | `w_0 = 1, w_k = w_(k-1)*(1 - (alpha + 1)/k); for 0 < alpha < 1 all w_k (k >= 1) are negative and sum_(k>=0) w_k = 0; asymptotically w_k ~ k**(-alpha-1)/Gamma(-alpha) (algebraic memory)` |
| 513 | `d9d84fb2` | `Rule` | `Fractional summation weights` | `the coefficients of (1 - z)**(-nu) are Gamma(n + nu)/(Gamma(nu)*n!) = binomial(n + nu - 1, n), which behave like n**(nu-1)/Gamma(nu) and sum to the fractional integral of the constant` |
| 514 | `bdb8f158` | `Rule` | `Composition of Gruenwald operators` | `(1 - z)**alpha*(1 - z)**beta = (1 - z)**(alpha + beta), so the weights satisfy sum_(k=0..n) w_k**(alpha)*w_(n-k)**(beta) = w_n**(alpha + beta) (Vandermonde-type convolution identity)` |
| 515 | `590f1cfd` | `Rule` | `Fractional differencing in time series` | `the ARFIMA operator (1 - B)**d with backshift B uses the weights w_k**(d); the process is stationary iff d < 1/2 and invertible iff d > -1/2, with autocovariances decaying like n**(2*d - 1)` |
| 516 | `65f783fe` | `Rule` | `Fractional linear difference equation` | `sum_(k=0..n) w_k**(alpha)*y_(n-k) = lambda*y_(n-1) + g_n is a Volterra equation of the second kind in y, solved by generating functions Y(z) = G(z)/((1 - z)**alpha - lambda*z) (with y_(-1) = 0)` |


### Part P10 — LINEAR RECURRENCES OVER RINGS AND FINITE FIELDS  (leaves 517..555)


#### P10.C01 Linear recurring sequences over a field and polynomial order  (leaves 517..540, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 517 | `c10da362` | `Rule` | `Setting over GF(q)` | `a sequence s with s_(n+L) = c_1*s_(n+L-1) + ... + c_L*s_n (c_L != 0) has characteristic polynomial f(x) = x**L - c_1*x**(L-1) - ... - c_L and connection (feedback) polynomial C(x) = 1 - c_1*x - ... - c_L*x**L = x**L*f(1/x); there are q**L such sequences (one per initial state) and they form a vector space isomorphic to GF(q)[x]/(f)` |
| 518 | `51431cb2` | `Rule` | `Shift and multiplication` | `identifying a sequence with an element of GF(q)[x]/(f), the shift operator is multiplication by x; hence the period of the sequence generated by a nonzero state is a divisor of the order ord(f), the least e >= 1 with f dividing x**e - 1 (f(0) != 0)` |
| 519 | `48a1808b` | `Rule` | `Minimal polynomial of a sequence` | `the monic polynomial g of least degree annihilating s (g(E)s = 0) divides every characteristic polynomial of s; the least period of s equals ord(g) (g(0) != 0)` |
| 520 | `697ebdc8` | `Rule` | `Order of a polynomial (Lidl-Niederreiter)` | `if f = f_1**(e_1)*...*f_r**(e_r) with distinct irreducible f_i and f(0) != 0, then ord(f) = p**t*lcm(ord(f_1),...,ord(f_r)) where p is the characteristic and t is the least integer with p**t >= max(e_i)` |
| 521 | `0babeeeb` | `Rule` | `Order of an irreducible polynomial` | `for f irreducible of degree L over GF(q) with f(0) != 0, ord(f) divides q**L - 1 and equals the multiplicative order of any root in GF(q**L); f is primitive iff ord(f) = q**L - 1` |
| 522 | `2f11e515` | `Rule` | `Number of primitive polynomials` | `the number of monic primitive polynomials of degree L over GF(q) is phi(q**L - 1)/L; over GF(2) it is 1, 1, 2, 2, 6, 6, 18, 16, 48, 60 for L = 1..10` |
| 523 | `b47fbef8` | `Rule` | `Number of monic irreducible polynomials` | `(1/L)*sum_(d divides L) mu(L/d)*q**d; over GF(2) 2, 1, 2, 3, 6, 9, 18, 30, 56, 99 for L = 1..10` |
| 524 | `112e8cc2` | `Rule` | `Maximal-length sequence (m-sequence)` | `a nonzero sequence from a primitive characteristic polynomial of degree L over GF(q) has the maximal period q**L - 1 and visits every nonzero state exactly once per period` |
| 525 | `15576b93` | `Rule` | `Trace representation` | `if f is irreducible of degree L with a root alpha in GF(q**L), every sequence with characteristic polynomial f has the form s_n = Tr_(GF(q**L)/GF(q))(beta*alpha**n) for a unique beta in GF(q**L) (all q**L sequences correspond to beta)` |
| 526 | `208c8cc2` | `Rule` | `Decimation` | `for an m-sequence s of period N = 2**L - 1 and gcd(d,N) = 1 the decimated sequence s_(d*n) is again an m-sequence (with the primitive polynomial whose roots are alpha**d); gcd(d,N) > 1 gives a shorter period N/gcd(d,N)` |
| 527 | `d2f89865` | `Rule` | `Golomb randomness postulates for binary m-sequences` | `in one period there are 2**(L-1) ones and 2**(L-1) - 1 zeros (balance); half of the runs have length 1, a quarter have length 2, and so on (run property); the autocorrelation of the sequence mapped to plus or minus one is N at shift 0 and -1 at all other shifts (two-level)` |
| 528 | `a0331a80` | `Rule` | `Shift-and-add property` | `the sum (over GF(2)) of an m-sequence and any nonzero cyclic shift of itself is another cyclic shift of the same sequence` |
| 529 | `6f8cf103` | `Rule` | `State graph of an LFSR` | `the map on states (s_n,...,s_(n+L-1)) is a bijection, so the state graph is a disjoint union of cycles; the zero state is a fixed point and for primitive f all other states lie on one cycle of length q**L - 1` |
| 530 | `e8ebc80c` | `Rule` | `Galois versus Fibonacci configuration` | `the Galois LFSR (multiplication by x modulo f) and the Fibonacci LFSR (feedback from taps) generate the same set of output sequences with the same characteristic polynomial; the Galois form has shorter critical path in hardware` |
| 531 | `be57794a` | `Rule` | `De Bruijn sequences` | `adding the all-zero state to a binary m-sequence (inserting one zero in the longest zero run) gives a cyclic sequence of length 2**L in which every L-bit word appears once; the number of binary de Bruijn sequences of order n is 2**(2**(n-1) - n) (BEST theorem)` |
| 532 | `9c64bed4` | `Rule` | `Linear complexity of a periodic sequence` | `for period N and S(x) = s_0 + s_1*x + ... + s_(N-1)*x**(N-1), L(s) = N - deg gcd(x**N - 1, S(x)); for q = 2 and N = 2**n the Games-Chan algorithm computes L(s) in O(N) operations` |
| 533 | `69c24f6d` | `Rule` | `Linear complexity profile` | `for a sequence s_0..s_(n-1) the linear complexity L_n is nondecreasing, and when L_(n+1) > L_n then L_(n+1) = n + 1 - L_n` |
| 534 | `a5bf0548` | `Rule` | `Counting by linear complexity (binary)` | `the number of binary sequences of length n with linear complexity L is 1 for L = 0, 2**(2*L - 1) for 1 <= L <= n/2 and 2**(2*(n - L)) for n/2 < L <= n (Gustavson); the expected linear complexity of a random length-n binary sequence is n/2 + (4 + r(n))/18 - (n/3 + 2/9)/2**n with r(n) = n mod 2 (Rueppel)` |
| 535 | `667c91de` | `Rule` | `Berlekamp-Massey algorithm` | `given s_0..s_(n-1) over a field it computes the connection polynomial C(x) of the shortest LFSR generating the sequence in O(n**2) field operations; if 2*L <= n the shortest LFSR is unique, so 2*L terms of an order-L recurrence determine it; the same output as the extended Euclidean algorithm applied to x**(2L) and S(x)` |
| 536 | `248f1028` | `Rule` | `Berlekamp-Massey invariants` | `maintain (C, B, L, m, b) with discrepancy d = s_n + sum_(i=1..L) c_i*s_(n-i); if d = 0 then m = m + 1; else if 2*L <= n then T = C, C = C - (d/b)*x**m*B, L = n + 1 - L, B = T, b = d, m = 1; else C = C - (d/b)*x**m*B, m = m + 1` |
| 537 | `c5320b43` | `Rule` | `Berlekamp-Massey equivalence` | `BM is equivalent to computing the continued fraction expansion of S(x)/x**n (Pade approximation) and to solving the Hankel system H*c = -h; over the rationals it recovers the recurrence of Fibonacci-type sequences from 2k terms exactly with Fractions` |
| 538 | `b9fd95c4` | `Rule` | `Reeds-Sloane algorithm` | `shortest linear recurrence over Z_m (rings) for sequences of length n in O(n**2) operations, generalising Berlekamp-Massey to ring coefficients; for prime-power moduli the recurrence need not be unique` |
| 539 | `f5544da3` | `Rule` | `Rational reconstruction link` | `a sequence satisfies a linear recurrence of order L iff the generating function is a rational function P(x)/C(x) with deg C <= L and deg P < L; the Hankel matrix (s_(i+j)) has rank equal to the minimal order` |
| 540 | `809dc11e` | `Rule` | `Wiedemann algorithm` | `solves a sparse linear system A*x = b over a finite field by computing the minimal polynomial of the Krylov sequence u**T*A**i*v with Berlekamp-Massey in O(n) matrix-vector products plus O(n**2) field operations` |


#### P10.C02 Periods modulo m (Pisano, linear congruential and matrix recurrences)  (leaves 541..555, 15 leaves)

| ord | key | kind | expression | Value or theorem |
|---:|:---|:---|:---|:---|
| | | | **Pisano periods pi(m) of the Fibonacci numbers** | |
| 541 | `e346c6e7` | `Row` | `first values` | `pi(2) = 3, pi(3) = 8, pi(4) = 6, pi(5) = 20, pi(6) = 24, pi(7) = 16, pi(8) = 12, pi(9) = 24, pi(10) = 60, pi(11) = 10, pi(12) = 24` |
| 542 | `e7dd9b00` | `Row` | `multiplicativity` | `pi(lcm(m,n)) = lcm(pi(m),pi(n)); in particular pi(m) = lcm over prime powers p**k dividing m of pi(p**k)` |
| 543 | `6fd6739e` | `Row` | `prime powers` | `pi(2**k) = 3*2**(k-1), pi(5**k) = 4*5**k, pi(p**k) divides p**(k-1)*pi(p) for every prime p (equality for all primes tested; the equality for all p is Wall's open conjecture)` |
| 544 | `89648c26` | `Row` | `decimal digits` | `pi(10**k) = 15*10**(k-1) for k >= 3 (pi(10) = 60, pi(100) = 300, pi(1000) = 1500)` |
| 545 | `57a2bc86` | `Row` | `primes p != 2, 5` | `pi(p) divides p - 1 if p = 1 or 4 (mod 5) and divides 2*(p + 1) if p = 2 or 3 (mod 5); pi(p) is even for p > 2` |
| 546 | `ae9996c5` | `Row` | `upper bound` | `pi(n) <= 6*n with equality iff n = 2*5**k with k >= 1` |
| 547 | `91a3b627` | `Row` | `rank of apparition` | `alpha(m) = least n >= 1 with m dividing F_n; pi(m) = alpha(m)*t with t in {1,2,4} (the order of F_(alpha+1) modulo m); for primes p != 2, 5 alpha(p) divides p - (5/p) with (5/p) the Legendre symbol` |
| 548 | `3e4ad995` | `Row` | `no Wall-Sun-Sun primes known` | `a prime p with p**2 dividing F_(p - (5/p)) would be a Wall-Sun-Sun prime; none is known` |
| | | | **Lucas sequences mod p** | |
| 549 | `6e5bace2` | `Row` | `rank of apparition of U_n(P,Q) mod p` | `for a prime p not dividing 2*Q*D (D = P**2 - 4*Q) the least n >= 1 with p dividing U_n divides p - (D/p) with (D/p) the Legendre symbol; the period of the sequence mod p is this rank times the multiplicative order of U_(rank+1) modulo p` |
| | | | **Linear congruential generators x_(n+1) = a*x_n + c mod m** | |
| 550 | `e7780407` | `Row` | `Hull-Dobell theorem` | `the period is m (for every seed) iff gcd(c,m) = 1, a - 1 is divisible by every prime factor of m, and a - 1 is divisible by 4 whenever 4 divides m` |
| 551 | `fa9c3f01` | `Row` | `multiplicative generator c = 0, m = p prime` | `the period for seed != 0 is the multiplicative order of a modulo p, at most p - 1 with equality iff a is a primitive root` |
| 552 | `62055dc6` | `Row` | `affine map mod a prime p` | `x_(n+1) = a*x_n + b with a != 1 has period ord_p(a) from every seed except the fixed point b/(1-a); for a = 1, b != 0 the period is p` |
| 553 | `53f5d055` | `Row` | `matrix recurrences over Z_m` | `the sequence X_(n+1) = A*X_n has period dividing the order of A in GL_k(Z_m); the order of GL_k(GF(q)) is prod_(i=0..k-1) (q**k - q**i) bounds the order of A in GL_k(GF(q)) as a divisor of it` |
| | | | **Chinese remainder for sequences** | |
| 554 | `e1d5f8cd` | `Row` | `composite modulus` | `for m = m_1*m_2 with gcd(m_1,m_2) = 1 the recurrence mod m is isomorphic to the pair of recurrences mod m_1 and mod m_2, and the period is the lcm of the two periods` |
| 555 | `ece3c27e` | `Row` | `pure periodicity` | `a linear recurrence mod m whose last coefficient c_0 is invertible mod m is purely periodic (the step map is a bijection on states); if c_0 is not invertible it is eventually periodic with a nonempty preperiod in general` |


### Part P11 — DIFFERENCE EQUATIONS FROM DISCRETISATIONS OF ODES  (leaves 556..622)


#### P11.C01 One-step methods on the Dahlquist test equation y' = lambda*y (z = h*lambda)  (leaves 556..570, 15 leaves)

| ord | key | kind | expression | Stability function R(z) (y_(n+1) = R(z)*y_n) and properties |
|---:|:---|:---|:---|:---|
| | | | **Basic methods** | |
| 556 | `e892dcfb` | `Row` | `forward Euler` | `R = 1 + z; order 1; absolute stability region the disc abs(1 + z) < 1; stable on the real axis for -2 < z < 0` |
| 557 | `f199660d` | `Row` | `backward Euler` | `R = 1/(1 - z); order 1; A-stable and L-stable (R(infinity) = 0); stable outside the disc abs(1 - z) <= 1` |
| 558 | `5bbaf805` | `Row` | `trapezoid rule and implicit midpoint` | `R = (1 + z/2)/(1 - z/2); order 2; A-stable, abs(R(i*y)) = 1 (exactly conservative on the imaginary axis), R(infinity) = -1 so not L-stable` |
| 559 | `27b69aba` | `Row` | `theta method` | `R = (1 + (1 - theta)*z)/(1 - theta*z); order 2 iff theta = 1/2, else 1; A-stable iff theta >= 1/2; L-stable iff theta = 1` |
| | | | **Explicit Runge-Kutta stability polynomials (s stages, order s for s <= 4)** | |
| 560 | `3ba71a9d` | `Row` | `order 2 (Heun, midpoint, Ralston)` | `R = 1 + z + z**2/2; real stability limit -2 (z in (-2,0)); no stability on the imaginary axis except the origin` |
| 561 | `1b1b2afd` | `Row` | `order 3 (Kutta, Heun third order)` | `R = 1 + z + z**2/2 + z**3/6; real limit -2.5127; imaginary axis limit sqrt(3) = 1.7321` |
| 562 | `e7a17ed0` | `Row` | `order 4 (classical RK4)` | `R = 1 + z + z**2/2 + z**3/6 + z**4/24; real limit -2.7853; imaginary limit 2*sqrt(2) = 2.8284; e**z - R(z) = z**5/120 + O(z**6)` |
| 563 | `b4bdfc62` | `Row` | `explicit RK with s > p stages` | `R(z) = sum_(k<=p) z**k/k! + sum_(p<k<=s) gamma_k*z**k with free gamma_k used to enlarge the stability region (e.g. Chebyshev and optimised stability polynomials)` |
| | | | **Implicit Runge-Kutta stability functions** | |
| 564 | `dcdb5e86` | `Row` | `Gauss-Legendre s = 1 (implicit midpoint)` | `R = (1 + z/2)/(1 - z/2), order 2` |
| 565 | `def82719` | `Row` | `Gauss-Legendre s = 2` | `R = (1 + z/2 + z**2/12)/(1 - z/2 + z**2/12), order 4, A-stable and symmetric (abs(R(i*y)) = 1)` |
| 566 | `0f80790c` | `Row` | `Gauss-Legendre general s` | `R is the diagonal (s,s) Pade approximant of e**z, order 2*s, A-stable, abs(R(i*y)) = 1, R(infinity) = (-1)**s` |
| 567 | `6ec0991b` | `Row` | `Radau IIA s = 1 (backward Euler)` | `R = 1/(1 - z), order 1` |
| 568 | `6cdc1daf` | `Row` | `Radau IIA s = 2` | `R = (1 + z/3)/(1 - 2*z/3 + z**2/6), order 3, L-stable` |
| 569 | `1fac64ce` | `Row` | `Radau IIA general s` | `R is the (s-1,s) Pade approximant of e**z, order 2*s - 1, L-stable, algebraically stable` |
| 570 | `8706cf98` | `Row` | `Lobatto IIIC` | `R is the (s-2,s) Pade approximant, order 2*s - 2, L-stable` |


#### P11.C02 Pade approximants of the exponential and A-stability  (leaves 571..581, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 571 | `baed24b2` | `Rule` | `Pade approximant of e**z` | `R_(k,j)(z) = P_k(z)/Q_j(z) with P_k(z) = sum_(i=0..k) ((k+j-i)!*k!)/((k+j)!*i!*(k-i)!)*z**i and Q_j(z) = P_j(-z); order k + j with e**z - R_(k,j)(z) = (-1)**j*k!*j!/((k+j)!*(k+j+1)!)*z**(k+j+1) + O(z**(k+j+2))` |
| 572 | `380b74c1` | `Rule` | `A-stability of Pade approximants (Ehle's conjecture, proved by Wanner-Hairer-Norsett 1978)` | `R_(k,j) is A-stable iff j - 2 <= k <= j; it is L-stable iff k = j - 1 or k = j - 2` |
| 573 | `5e4ece3a` | `Rule` | `Order stars (Wanner-Hairer-Norsett)` | `the order star of a rational approximation R of e**z is the set where abs(R(z)) > abs(e**z); it has p + 1 sectors of angle pi/(p+1) at the origin and its geometry proves Ehle's conjecture and the Dahlquist second barrier` |
| 574 | `ba771b39` | `Rule` | `Order barriers for Runge-Kutta` | `an explicit RK method with s stages has order at most s, and order p <= s only for s <= 4; the minimal numbers of stages for orders 1,...,8 are 1, 2, 3, 4, 6, 7, 9, 11 (order 8 needs 11 stages)` |
| 575 | `d2d93085` | `Rule` | `Number of order conditions` | `the number of rooted trees with at most p vertices gives the number of RK order conditions, 1, 2, 4, 8, 17, 37, 85, 200, 486, 1205 for p = 1..10 (Butcher)` |
| 576 | `7929e9de` | `Rule` | `Butcher order conditions to order 4 (A = (a_ij), b, c with c_i = sum_j a_ij)` | `sum_i b_i = 1; sum_i b_i*c_i = 1/2; sum_i b_i*c_i**2 = 1/3; sum_(i,j) b_i*a_ij*c_j = 1/6; sum_i b_i*c_i**3 = 1/4; sum_(i,j) b_i*c_i*a_ij*c_j = 1/8; sum_(i,j) b_i*a_ij*c_j**2 = 1/12; sum_(i,j,k) b_i*a_ij*a_jk*c_k = 1/24` |
| 577 | `8bbcedac` | `Rule` | `Collocation methods` | `an s-stage collocation RK method with nodes c_i has order at least s; with Gauss nodes order 2*s; with Radau nodes (including c = 1) order 2*s - 1; with Lobatto nodes order 2*s - 2` |
| 578 | `01094f79` | `Rule` | `Algebraic stability and B-stability` | `an RK method is B-stable (contractive for dissipative problems) if b_i >= 0 and the matrix M = B*A + A**T*B - b*b**T is positive semidefinite (B = diag(b)); Gauss, Radau IIA and Lobatto IIIC methods are algebraically stable` |
| 579 | `58f010b3` | `Rule` | `Classical RK4 tableau` | `c = (0, 1/2, 1/2, 1), b = (1/6, 1/3, 1/3, 1/6), a_21 = a_32 = 1/2, a_43 = 1; satisfies all eight conditions above (order exactly 4)` |
| 580 | `b588d5bc` | `Rule` | `Gauss-Legendre two-stage tableau` | `c = (1/2 - sqrt(3)/6, 1/2 + sqrt(3)/6), b = (1/2, 1/2), A = [[1/4, 1/4 - sqrt(3)/6],[1/4 + sqrt(3)/6, 1/4]]; order 4` |
| 581 | `25213938` | `Rule` | `Global error` | `for a method of order p and f Lipschitz with constant L the global error satisfies abs(e_n) <= (e**(L*t_n) - 1)/L*C*h**p (the discrete Gronwall argument applied to the error recurrence e_(n+1) = e_n + h*(increment difference) + local error)` |


#### P11.C03 Linear multistep methods as difference equations  (leaves 582..611, 30 leaves)

| ord | key | kind | expression | Coefficients, order, error constant and stability |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 582 | `5f526496` | `Rule` | `Linear multistep method` | `sum_(j=0..k) alpha_j*y_(n+j) = h*sum_(j=0..k) beta_j*f_(n+j) with alpha_k = 1; characteristic polynomials rho(xi) = sum alpha_j*xi**j and sigma(xi) = sum beta_j*xi**j; for y' = lambda*y it is the linear recurrence with stability polynomial rho(xi) - z*sigma(xi)` |
| 583 | `78db9e59` | `Rule` | `Order conditions` | `the method has order p iff C_q = sum_j (alpha_j*j**q/q! - beta_j*j**(q-1)/(q-1)!) = 0 for q = 0,1,...,p (with the beta term absent for q = 0) and the error constant is C_(p+1); consistency means p >= 1, i.e. rho(1) = 0 and rho'(1) = sigma(1)` |
| 584 | `0c08cd9b` | `Rule` | `Zero-stability (root condition): all roots of rho have modulus <= 1 and those of modulus 1 are simple; the characteristic equation of the recurrence for h` | `0` |
| 585 | `fac84398` | `Rule` | `Dahlquist equivalence theorem` | `a linear multistep method is convergent iff it is consistent and zero-stable; the global error is then O(h**p) for starting values of order p` |
| 586 | `7c12a02d` | `Rule` | `Dahlquist first barrier` | `a zero-stable k-step method has order at most k + 1 if k is odd and k + 2 if k is even; order k + 2 for even k is attained only if all roots of rho lie on the unit circle (weakly stable methods such as Simpson's rule)` |
| 587 | `869ebf67` | `Rule` | `Dahlquist second barrier` | `an A-stable linear multistep method is implicit and has order at most 2; among A-stable second-order methods the trapezoid rule has the smallest error constant -1/12` |
| 588 | `767b7408` | `Rule` | `Region of absolute stability` | `the set of z = h*lambda for which all roots of rho(xi) - z*sigma(xi) have modulus <= 1 (simple on the circle); its boundary is the root-locus curve z(theta) = rho(e**(i*theta))/sigma(e**(i*theta)), 0 <= theta < 2*pi` |
| 589 | `c641103a` | `Rule` | `Weak stability and parasitic roots` | `a method with extra roots of rho of modulus 1 other than 1 (leapfrog, Simpson, Milne-Simpson) has parasitic solutions that are not damped and become unstable for hlambda < 0, giving oscillations that grow like (-1)**n*e**(c*n*h)` |
| | | | **Adams-Bashforth (explicit, y_(n+1) = y_n + h*sum_i b_i*f_(n-i))** | |
| 590 | `53fd92c8` | `Row` | `AB1 (forward Euler)` | `b = (1); order 1, C_2 = 1/2; real stability interval (-2,0)` |
| 591 | `4b8414a8` | `Row` | `AB2` | `b = (3/2, -1/2); order 2, C_3 = 5/12; real interval (-1,0)` |
| 592 | `4c84163b` | `Row` | `AB3` | `b = (23/12, -16/12, 5/12); order 3, C_4 = 3/8; real interval (-6/11,0) = (-0.5455,0)` |
| 593 | `51841e1a` | `Row` | `AB4` | `b = (55/24, -59/24, 37/24, -9/24); order 4, C_5 = 251/720; real interval (-3/10,0)` |
| 594 | `52841fad` | `Row` | `AB5` | `b = (1901, -2774, 2616, -1274, 251)/720; order 5, C_6 = 95/288` |
| | | | **Adams-Moulton (implicit, y_(n+1) = y_n + h*sum_i b_i*f_(n+1-i))** | |
| 595 | `303e09e7` | `Row` | `AM1 (backward Euler)` | `b = (1); order 1, C_2 = -1/2; A-stable` |
| 596 | `c188aff2` | `Row` | `AM2 (trapezoid)` | `b = (1/2, 1/2); order 2, C_3 = -1/12; A-stable` |
| 597 | `3c63a960` | `Row` | `AM3` | `b = (5/12, 8/12, -1/12); order 3, C_4 = -1/24; real interval (-6,0)` |
| 598 | `4363b465` | `Row` | `AM4` | `b = (9/24, 19/24, -5/24, 1/24); order 4, C_5 = -19/720; real interval (-3,0)` |
| 599 | `4263b2d2` | `Row` | `AM5` | `b = (251, 646, -264, 106, -19)/720; order 5, C_6 = -3/160` |
| | | | **Backward differentiation formulas (sum_(j=0..k) alpha_j*y_(n+k-j) = h*f_(n+k))** | |
| 600 | `9957591a` | `Row` | `BDF1` | `alpha = (1, -1) (backward Euler); order 1, C_2 = -1/2; A-stable` |
| 601 | `98575787` | `Row` | `BDF2` | `alpha = (3/2, -2, 1/2); order 2, C_3 = -1/3; A-stable` |
| 602 | `975755f4` | `Row` | `BDF3` | `alpha = (11/6, -3, 3/2, -1/3); order 3, C_4 = -1/4; A(alpha)-stable with alpha = 86.03 degrees` |
| 603 | `96575461` | `Row` | `BDF4` | `alpha = (25/12, -4, 3, -4/3, 1/4); order 4, C_5 = -1/5; A(alpha)-stable with alpha = 73.35 degrees` |
| 604 | `955752ce` | `Row` | `BDF5` | `alpha = (137/60, -5, 5, -10/3, 5/4, -1/5); order 5, C_6 = -1/6; A(alpha)-stable with alpha = 51.84 degrees` |
| 605 | `9457513b` | `Row` | `BDF6` | `alpha = (147/60, -6, 15/2, -20/3, 15/4, -6/5, 1/6); order 6, C_7 = -1/7; A(alpha)-stable with alpha = 17.84 degrees` |
| 606 | `4c881ada` | `Row` | `BDF7 and higher` | `zero-unstable (a root of rho of modulus 1.0222 for k = 7), hence not convergent; BDF methods exist as convergent methods only for k <= 6` |
| | | | **Two-step and symmetric methods** | |
| 607 | `270e6f6b` | `Row` | `leapfrog (midpoint) y_(n+1) = y_(n-1) + 2*h*f_n` | `order 2; for y' = lambda*y the roots of xi**2 - 2*z*xi - 1 = 0; stable only on the open imaginary segment z = i*y, abs(y) < 1 (weakly stable, parasitic root near -1)` |
| 608 | `42878b6d` | `Row` | `Simpson (Milne-Simpson) y_(n+2) - y_n = h*(f_(n+2) + 4*f_(n+1) + f_n)/3` | `order 4 (the maximal k + 2 for k = 2), C_5 = -1/90; weakly stable, the parasitic root near -1 makes it unstable for lambda < 0` |
| 609 | `e50bd984` | `Row` | `Milne predictor y_(n+4) = y_n + 4*h*(2*f_(n+3) - f_(n+2) + 2*f_(n+1))/3` | `explicit four-step method of order 4 with rho(xi) = xi**4 - 1 (roots +-1, +-i on the unit circle, weakly stable), error constant 14/45` |
| 610 | `270bd889` | `Row` | `second-difference (Stoermer) y_(n+1) - 2*y_n + y_(n-1) = h**2*f(y_n)` | `order 2 for y'' = f(y); for y'' = -omega**2*y stable iff h*omega < 2, numerical phase theta with cos(theta) = 1 - (h*omega)**2/2` |
| 611 | `b26501f0` | `Row` | `Numerov y_(n+1) - 2*y_n + y_(n-1) = (h**2/12)*(f_(n+1) + 10*f_n + f_(n-1))` | `order 4 for y'' = f(t,y); local error h**6*y**(6)/240 in magnitude` |


#### P11.C04 Behaviour of discretisations of nonlinear ODEs and exact schemes  (leaves 612..622, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 612 | `46be6aa2` | `Rule` | `Euler discretisation of the logistic ODE: forward Euler for y' = y*(1 - y) with step h is the logistic map u` | `(1 + h)*u*(1 - u) after scaling, so the fixed point is stable for h < 2, period-doubles at h = 2, the 2-cycle is stable for 2 < h < sqrt(6) = 2.4495 and chaos appears for h > 2.5699 (spurious dynamics absent in the ODE)` |
| 613 | `3a797d2c` | `Rule` | `Numerical chaos and spurious solutions` | `for stiff or nonlinear problems the discretisation can have fixed points, periodic orbits or chaos that are not present in the ODE; these appear above a step-size threshold related to the stability region of the method` |
| 614 | `3958b1b6` | `Rule` | `Symmetric methods` | `a one-step method is symmetric if y_1 = Phi_h(y_0) implies y_0 = Phi_(-h)(y_1); symmetric methods have even order, and the trapezoid rule, implicit midpoint and Gauss methods are symmetric (their stability functions satisfy R(z)*R(-z) = 1)` |
| 615 | `023995e3` | `Rule` | `Mickens nonstandard scheme rules` | `replace the step h by a denominator function phi(h) = h + O(h**2), use nonlocal approximations of nonlinear terms, preserve positivity, equilibria and stability of the ODE, and let the discrete equation have the same particular solutions (exact scheme if possible)` |
| 616 | `2719d3c7` | `Rule` | `Exact scheme for y' = lambda*y` | `y_(n+1) = e**(lambda*h)*y_n; equivalent to (y_(n+1) - y_n)/phi = lambda*y_n with phi = (e**(lambda*h) - 1)/lambda` |
| 617 | `771534b7` | `Rule` | `Exact scheme for the logistic ODE y' = y*(1 - y)` | `y_(n+1) = e**h*y_n/(1 + (e**h - 1)*y_n), reproducing y(t) = y_0*e**t/(1 - y_0 + y_0*e**t) at t = n*h for every h` |
| 618 | `0ac3bf91` | `Rule` | `Exact scheme for the harmonic oscillator x'' = -omega**2*x` | `(x_(n+1) - 2*x_n + x_(n-1))/(4*sin(omega*h/2)**2/omega**2) = -omega**2*x_n, equivalently x_(n+1) = 2*cos(omega*h)*x_n - x_(n-1), exact on the grid for every step size` |
| 619 | `550a2b90` | `Rule` | `Exponential Euler (ETD1)` | `for y' = lambda*y + N(y) the scheme y_(n+1) = e**(lambda*h)*y_n + ((e**(lambda*h) - 1)/lambda)*N(y_n) is exact when N is constant; the linear part is propagated exactly, so stiffness in lambda does not limit the step` |
| 620 | `b5d27b67` | `Rule` | `Exact scheme for linear systems` | `y' = A*y has the exact discrete evolution y_(n+1) = e**(h*A)*y_n, a linear difference equation with matrix e**(h*A) whose eigenvalues e**(h*lambda_i) lie inside the unit disc iff Re(lambda_i) < 0` |
| 621 | `7828adc7` | `Rule` | `Energy and phase errors of Stoermer-Verlet on the oscillator` | `numerical frequency omega_h = (2/h)*arcsin(h*omega/2) (relative phase error approximately (h*omega)**2/24), and the quadratic form x_n**2 + x_(n+1)**2 - (2 - (h*omega)**2)*x_n*x_(n+1) is conserved exactly` |
| 622 | `79093241` | `Rule` | `Local versus global error` | `for a consistent zero-stable multistep method of order p the global error is O(h**p) provided the starting values have error O(h**p); round-off errors accumulate like O(u/h) with u the unit round-off` |


### Part P12 — DISCRETE ANALOGUES OF SPECIAL FUNCTIONS AND RECURRENCE STABILITY  (leaves 623..654)


#### P12.C01 Discrete exponential, trigonometric and hyperbolic functions (forward difference)  (leaves 623..627, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 623 | `029a2301` | `Rule` | `Discrete exponential` | `the solution of Delta y_n = a*y_n, y_0 = 1 is e_a(n) = (1 + a)**n (a != -1); e_a(n)*e_b(n) = e_(a+b+a*b)(n) and 1/e_a(n) = e_(-a/(1+a))(n)` |
| 624 | `fd886d87` | `Rule` | `Discrete trigonometric functions` | `cos_a(n) = ((1 + i*a)**n + (1 - i*a)**n)/2 and sin_a(n) = ((1 + i*a)**n - (1 - i*a)**n)/(2*i) satisfy Delta cos_a = -a*sin_a, Delta sin_a = a*cos_a and cos_a(n)**2 + sin_a(n)**2 = (1 + a**2)**n` |
| 625 | `c32ffd6a` | `Rule` | `Discrete hyperbolic functions` | `cosh_a(n) = ((1 + a)**n + (1 - a)**n)/2 and sinh_a(n) = ((1 + a)**n - (1 - a)**n)/2 satisfy Delta cosh_a(n) = a*sinh_a(n) and Delta sinh_a(n) = a*cosh_a(n) exactly, and cosh_a(n)**2 - sinh_a(n)**2 = (1 - a**2)**n` |
| 626 | `e3944c1d` | `Rule` | `Sampled exponentials` | `the exact sampling of e**(lambda*t) at t_n = n*h gives the geometric sequence (e**(lambda*h))**n, i.e. the solution of the first-order recurrence with multiplier e**(lambda*h), not (1 + lambda*h)**n (the Euler value)` |
| 627 | `293a6dbb` | `Rule` | `Chebyshev as discrete trigonometric solutions` | `T_n(cos t) = cos(n*t) and U_(n-1)(cos t) = sin(n*t)/sin t solve x_(n+1) = 2*cos(t)*x_n - x_(n-1), the second-order recurrence with characteristic roots e**(+-i*t)` |


#### P12.C02 Three-term recurrences of special functions  (leaves 628..640, 13 leaves)

| ord | key | kind | expression | Recurrence in the order (or degree) n |
|---:|:---|:---|:---|:---|
| | | | **Bessel family** | |
| 628 | `5e51a0bc` | `Row` | `J_n(x), Y_n(x) (and Hankel H_n)` | `f_(n+1) = (2*n/x)*f_n - f_(n-1)` |
| 629 | `a318377f` | `Row` | `modified I_n(x)` | `I_(n+1) = I_(n-1) - (2*n/x)*I_n` |
| 630 | `e818ffad` | `Row` | `modified K_n(x)` | `K_(n+1) = K_(n-1) + (2*n/x)*K_n` |
| 631 | `01518237` | `Row` | `spherical Bessel j_n, y_n` | `f_(n+1) = ((2*n+1)/x)*f_n - f_(n-1)` |
| 632 | `995ff179` | `Row` | `Lommel polynomials R_(m,nu)(x)` | `R_(m+1,nu) = (2*(nu+m)/x)*R_(m,nu) - R_(m-1,nu), R_(-1,nu) = 0, R_(0,nu) = 1, with J_(nu+m)(x) = R_(m,nu)(x)*J_nu(x) - R_(m-1,nu+1)(x)*J_(nu-1)(x)` |
| 633 | `3835e702` | `Row` | `Bessel normalisations` | `J_0(x) + 2*sum_(m>=1) J_(2*m)(x) = 1; J_0(x)**2 + 2*sum_(n>=1) J_n(x)**2 = 1; I_0(x) + 2*sum_(m>=1) (-1)**m*I_(2*m)(x) = 1; I_0(x) + 2*sum_(n>=1) I_n(x) = e**x` |
| 634 | `1e871cf3` | `Row` | `Wronskian (Casoratian)` | `C_n = J_(n+1)(x)*Y_n(x) - J_n(x)*Y_(n+1)(x) = 2/(pi*x) for all n (DLMF 10.5.2); it is independent of n because the coefficient of f_(n-1) in the recurrence is 1 (Abel factor 1)` |
| | | | **Other functions** | |
| 635 | `db963c46` | `Row` | `Legendre P_n(x), Q_n(x)` | `(n+1)*f_(n+1) = (2*n+1)*x*f_n - n*f_(n-1)` |
| 636 | `65f3bc0f` | `Row` | `Chebyshev T_n, U_n` | `f_(n+1) = 2*x*f_n - f_(n-1)` |
| 637 | `5f370e5e` | `Row` | `Gamma function` | `Gamma(x+1) = x*Gamma(x); psi(x+1) = psi(x) + 1/x; ln Gamma(x+1) = ln x + ln Gamma(x)` |
| 638 | `58c5e0ea` | `Row` | `incomplete gamma` | `Gamma(a+1,x) = a*Gamma(a,x) + x**a*e**(-x) and gamma(a+1,x) = a*gamma(a,x) - x**a*e**(-x)` |
| 639 | `0b03a3c8` | `Row` | `Gauss contiguous relation for 2F1` | `(c - a)*F(a-1,b;c;z) + (2*a - c + (b - a)*z)*F(a,b;c;z) + a*(z - 1)*F(a+1,b;c;z) = 0` |
| 640 | `c7410ee6` | `Row` | `general contiguity (Gauss)` | `any three of the functions F(a+k,b+l;c+m;z) with integer shifts satisfy a linear relation with coefficients rational in a, b, c, z` |


#### P12.C03 Minimal solutions, Miller's algorithm and the stability of forward and backward recurrence  (leaves 641..654, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 641 | `1692b224` | `Rule` | `Dominant and minimal solutions: for y_(n+1) + a_n*y_n + b_n*y_(n-1) = 0 a solution f is minimal (recessive) if f_n/g_n` | `0 for every solution g independent of f; if it exists it is unique up to a constant and the other solutions are dominant (Gautschi 1967)` |
| 642 | `7aa939a1` | `Rule` | `Pincherle theorem` | `a three-term recurrence has a minimal solution iff its associated continued fraction converges, and then the continued fraction equals the ratio of consecutive values of the minimal solution; for Bessel functions J_(nu+1)(x)/J_nu(x) = 1/(2*(nu+1)/x - 1/(2*(nu+2)/x - 1/(2*(nu+3)/x - ...)))` |
| 643 | `e4b49f7e` | `Rule` | `Forward recurrence instability` | `computing a minimal solution f_n by forward recurrence from accurate f_0, f_1 amplifies the rounding error by the ratio g_n/f_n of dominant to minimal solutions, so the relative error at step n is about u*g_n/f_n (u the unit round-off); for Bessel functions with n > x, Y_n/J_n ~ -n!*(n-1)!*(2/x)**(2*n)/pi` |
| 644 | `1b449d78` | `Rule` | `Observed forward-recurrence loss for J_n(1)` | `starting from double-precision J_0(1), J_1(1) the relative error of the forward recurrence is 6e-11 at n = 5, 27 (no correct digit) at n = 10, 6e6 at n = 12 and 2e15 at n = 15` |
| 645 | `ff37bff5` | `Rule` | `Stable directions (DLMF 3.6, 10.74)` | `for x > 0 the sequences J_n(x), Y_n(x) can be generated by forward or backward recurrence in n while n < x, but for n > x the function J_n(x) must be generated by backward recurrence (Miller) and Y_n(x) by forward recurrence; K_n by forward and I_n by backward recurrence` |
| 646 | `80a41c1d` | `Rule` | `Miller's backward recurrence (1952): set y_(N+1) = 0, y_N = 1 (any nonzero start), recur downward to y_0 and normalise with an identity such as J_0 + 2*sum J_(2m) = 1; the result converges to the minimal solution as N` | `infinity` |
| 647 | `762553ed` | `Rule` | `Exact error formula for the backward recurrence` | `if f is minimal and g independent, the downward solution with y_(N+1) = 0 is y_n = (f_n*g_(N+1) - g_n*f_(N+1))/(f_N*g_(N+1) - g_N*f_(N+1)), so after normalisation it differs from f_n by the relative factor (f_(N+1)/g_(N+1))*(g_n/f_n - g_0/f_0)` |
| 648 | `3a80a017` | `Rule` | `Starting-index rule (checked numerically)` | `to compute J_0(x),...,J_m(x) with m = floor(x) + 5 to a relative accuracy 1e-15 Miller's algorithm needs an even start N of at least 14, 24, 34, 50, 90, 150 for x = 1, 5, 10, 20, 50, 100 respectively (N - m = 8, 14, 19, 25, 35, 45)` |
| 649 | `e6781669` | `Rule` | `Starting-index estimate: the truncation factor of Miller's algorithm for Bessel J is f_(N+1)/g_(N+1) = J_(N+1)(x)/Y_(N+1)(x) ~ -pi*(x/2)**(2*N+2)/(N!*(N+1)!) as N` | `infinity, which decays superexponentially once N exceeds x` |
| 650 | `40db2445` | `Rule` | `Olver's algorithm (1967), idea` | `treat the recurrence truncated at an index N as a tridiagonal linear system and solve it by Gaussian elimination in which forward elimination and the choice of N proceed together and the truncation is increased adaptively until an a posteriori test is satisfied; it computes the recessive solution of a homogeneous equation or any solution of an inhomogeneous equation for which the stated conditions hold, needs no starting-index guess, and returns an error indicator for the result` |
| 651 | `5cac01db` | `Rule` | `Backward stability of the minimal-solution computation` | `the normalised backward recurrence is stable because errors at step k are multiplied by the ratio of the minimal to dominant solution between k and n, which is less than one` |
| 652 | `c61e1b6e` | `Rule` | `Legendre functions` | `for x > 1 the solution P_n(x) is dominant and Q_n(x) minimal, so P_n by forward recurrence and Q_n by backward (Miller) recurrence normalised through a known value such as Q_0(x) = (1/2)*ln((x+1)/(x-1)); on -1 < x < 1 both solutions are of the same order n**(-1/2) and the forward recurrence is stable in both` |
| 653 | `2285ebe1` | `Rule` | `Incomplete gamma recurrences` | `the upward recurrence for Gamma(a,x) has only positive terms and is stable; the lower incomplete gamma gamma(a,x) obeys the downward-stable form gamma(a,x) = (gamma(a+1,x) + x**a*e**(-x))/a` |
| 654 | `b729a424` | `Rule` | `Gamma function evaluation` | `shift an argument below a threshold up by the recurrence Gamma(x) = Gamma(x+N)/(x*(x+1)*...*(x+N-1)) (product accumulated in one pass, no cancellation) before applying Stirling's series; the digamma shift psi(x) = psi(x+N) - sum_(k<N) 1/(x+k)` |


### Part P13 — MATRIX POWERS, NONLINEAR AND FULL-HISTORY RECURRENCES, CONTINUED FRACTIONS  (leaves 655..706)


#### P13.C01 Closed forms of matrix powers (solutions of X_(n+1) = A*X_n)  (leaves 655..675, 21 leaves)

| ord | key | kind | expression | Closed form of A**n (n >= 0) |
|---:|:---|:---|:---|:---|
| | | | **Triangular and Jordan-type** | |
| 655 | `501d59ce` | `Row` | `[[1,1],[0,1]]` | `[[1,n],[0,1]]` |
| 656 | `225c616e` | `Row` | `[[a,1],[0,a]]` | `[[a**n, n*a**(n-1)],[0, a**n]] (n >= 1)` |
| 657 | `0caf7ca7` | `Row` | `[[a,b],[0,d]], a != d` | `[[a**n, b*(a**n - d**n)/(a - d)],[0, d**n]]` |
| 658 | `d24e6c00` | `Row` | `3 x 3 Jordan block J_3(a)` | `[[a**n, n*a**(n-1), binomial(n,2)*a**(n-2)],[0, a**n, n*a**(n-1)],[0,0,a**n]]` |
| 659 | `c271b348` | `Row` | `shift matrix S (ones on the superdiagonal) of size k` | `S**n has ones on the n-th superdiagonal and S**n = 0 for n >= k` |
| 660 | `963a1e62` | `Row` | `lower Pascal matrix P_(ij) = binomial(i,j)` | `P**n has entries n**(i-j)*binomial(i,j) (n any integer, so the inverse has entries (-1)**(i-j)*binomial(i,j))` |
| | | | **Rotations, reflections and low-rank** | |
| 661 | `a31facaa` | `Row` | `rotation [[cos t, -sin t],[sin t, cos t]]` | `the rotation by n*t (periodic with period q iff t = 2*pi*p/q)` |
| 662 | `40224b49` | `Row` | `reflection [[cos t, sin t],[sin t, -cos t]]` | `the identity for even n and the reflection itself for odd n` |
| 663 | `5f003068` | `Row` | `all-ones matrix E = 1*1**T of size k` | `E**n = k**(n-1)*E (n >= 1)` |
| 664 | `ec65d1ee` | `Row` | `a*I + b*E of size k` | `a**n*I + ((a + k*b)**n - a**n)/k*E (a != 0, k != 0)` |
| 665 | `d87765fd` | `Row` | `rank-one update I + u*v**T with v**T*u = s != 0` | `I + ((1 + s)**n - 1)/s*u*v**T` |
| 666 | `91a45040` | `Row` | `idempotent P (P**2 = P)` | `P**n = P for n >= 1` |
| 667 | `bab58463` | `Row` | `involution R (R**2 = I)` | `R**n = I (n even), R (n odd)` |
| | | | **Fibonacci-type and Markov** | |
| 668 | `17389630` | `Row` | `[[2,1],[1,1]]` | `[[F_(2n+1), F_(2n)],[F_(2n), F_(2n-1)]]` |
| 669 | `01cc4782` | `Row` | `[[0,1],[1,1]]` | `[[F_(n-1), F_n],[F_n, F_(n+1)]]` |
| 670 | `588c12ff` | `Row` | `[[1,1],[1,0]]**n determinant` | `det = (-1)**n (Cassini identity)` |
| 671 | `7ef28e21` | `Row` | `two-state Markov [[1-a, a],[b, 1-b]]` | `(1/(a+b))*[[b, a],[b, a]] + ((1 - a - b)**n/(a+b))*[[a, -a],[-b, b]] for a + b != 0; stationary distribution (b, a)/(a+b)` |
| 672 | `aac8e2b4` | `Row` | `symmetric two-state [[1-p, p],[p, 1-p]]` | `(1/2)*[[1 + (1-2p)**n, 1 - (1-2p)**n],[1 - (1-2p)**n, 1 + (1-2p)**n]]` |
| 673 | `87f4118c` | `Row` | `Kronecker product` | `(A tensor B)**n = A**n tensor B**n; spectrum of A tensor B is the set of products lambda_i*mu_j` |
| 674 | `2e045e85` | `Row` | `circulant with first row (c_0,...,c_(k-1))` | `C**n is the circulant with symbol (c_0 + c_1*w + ...)**n modulo w**k = 1, diagonalised by the DFT: eigenvalues sum_j c_j*e**(2*pi*i*j*m/k)` |
| 675 | `5dce8d7a` | `Row` | `Hadamard matrix H of order N (H*H**T = N*I, symmetric Sylvester)` | `H**2 = N*I so H**(2n) = N**n*I` |


#### P13.C02 Nonlinear recurrences with closed forms, integrality and constants  (leaves 676..690, 15 leaves)

| ord | key | kind | expression | Facts |
|---:|:---|:---|:---|:---|
| | | | **Double-exponential growth** | |
| 676 | `47a4be9a` | `Row` | `Sylvester s_(n+1) = s_n**2 - s_n + 1, s_0 = 2` | `2, 3, 7, 43, 1807, 3263443; s_n - 1 = prod_(k<n) s_k, sum_(k>=0) 1/s_k = 1 and s_n = round(c**(2**(n+1)) + 1/2) with c = 1.2640847353` |
| 677 | `aca92c84` | `Row` | `Fermat numbers F_(n+1) = F_n**2 - 2*F_n + 2, F_0 = 3` | `F_n = 2**(2**n) + 1; prod_(k<n) F_k = F_n - 2, so the F_n are pairwise coprime` |
| | | | **Somos sequences (Laurent phenomenon)** | |
| 678 | `402e7f0f` | `Row` | `Somos-4: s_(n+4)*s_n = s_(n+3)*s_(n+1) + s_(n+2)**2, all initial values 1` | `1, 1, 1, 1, 2, 3, 7, 23, 59, 314, 1529, 8209: every term is an integer (Laurent phenomenon of Fomin and Zelevinsky)` |
| 679 | `3f10ec98` | `Row` | `Somos-5: s_(n+5)*s_n = s_(n+4)*s_(n+1) + s_(n+3)*s_(n+2), initial values 1` | `1, 1, 1, 1, 1, 2, 3, 5, 11, 37, 83, 274: integer terms` |
| 680 | `271f3806` | `Row` | `Somos-6 and Somos-7 with initial values 1` | `all terms are integers; Somos-8 is the first Somos sequence that fails (s_17, counting from s_0, is not an integer)` |
| | | | **Self-referential recurrences** | |
| 681 | `1f9615b7` | `Row` | `Hofstadter Q: Q(n) = Q(n - Q(n-1)) + Q(n - Q(n-2)), Q(1) = Q(2) = 1` | `1, 1, 2, 3, 3, 4, 5, 5, 6, 6, 6, 8, 8, 8, 10, 9 (chaotic behaviour; whether Q(n) is defined for all n is open)` |
| 682 | `f9c22f39` | `Row` | `Golomb's sequence a(n) = 1 + a(n - a(a(n-1))), a(1) = 1` | `1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 6; a(n) is the nondecreasing sequence in which n occurs a(n) times` |
| 683 | `d25e7404` | `Row` | `Conway's sequence a(n) = a(a(n-1)) + a(n - a(n-1)), a(1) = a(2) = 1` | `a(n)/n -> 1/2 and a(2**k) = 2**(k-1)` |
| 684 | `b2795b8d` | `Row` | `Recaman: a(n) = a(n-1) - n if positive and new, else a(n-1) + n` | `0, 1, 3, 6, 2, 7, 13, 20, 12, 21, 11, 22, 10, 23, 9, 24` |
| 685 | `e7387dc9` | `Row` | `Look-and-say length L_n` | `1, 2, 2, 4, 6, 6, 8, 10, 14, 20; L_(n+1)/L_n -> Conway's constant 1.3035772690 (the unique positive root of a polynomial of degree 71)` |
| | | | **Full-history (convolution) recurrences** | |
| 686 | `48f5a828` | `Row` | `Catalan C_(n+1) = sum_(k=0..n) C_k*C_(n-k), C_0 = 1` | `1, 1, 2, 5, 14, 42, 132; C_n = binomial(2n,n)/(n+1)` |
| 687 | `5d49423e` | `Row` | `Bell B_(n+1) = sum_(k=0..n) binomial(n,k)*B_k, B_0 = 1` | `1, 1, 2, 5, 15, 52, 203, 877, 4140 (not P-recursive)` |
| 688 | `53222368` | `Row` | `Bernoulli sum_(k=0..m) binomial(m+1,k)*B_k = 0, m >= 1, B_0 = 1` | `B_1 = -1/2, B_2 = 1/6, B_4 = -1/30, B_6 = 1/42, odd B_k = 0 for k >= 3` |
| 689 | `14827251` | `Row` | `Euler zigzag 2*E_(n+1) = sum_(k=0..n) binomial(n,k)*E_k*E_(n-k) for n >= 1, E_0 = E_1 = 1` | `E_n = 1, 1, 1, 2, 5, 16, 61, 272, 1385, 7936 (secant-tangent numbers)` |
| 690 | `a638756a` | `Row` | `partition numbers (Euler pentagonal recurrence)` | `p(n) = sum_(k>=1) (-1)**(k+1)*(p(n - k*(3*k-1)/2) + p(n - k*(3*k+1)/2)), p(0) = 1: 1, 1, 2, 3, 5, 7, 11, 15, 22, 30` |


#### P13.C03 Continued fractions, Pell equations and algorithmic recurrences  (leaves 691..706, 16 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Convergent recurrences** | |
| 691 | `91b783ac` | `Row` | `convergents of [a_0; a_1, a_2, ...]` | `p_n = a_n*p_(n-1) + p_(n-2), q_n = a_n*q_(n-1) + q_(n-2) with p_(-1) = 1, p_0 = a_0, q_(-1) = 0, q_0 = 1` |
| 692 | `f2118702` | `Row` | `determinant identity` | `p_n*q_(n-1) - p_(n-1)*q_n = (-1)**(n-1); hence consecutive convergents are in lowest terms and p_n/q_n - p_(n-1)/q_(n-1) = (-1)**(n-1)/(q_n*q_(n-1))` |
| 693 | `82c0c2dd` | `Row` | `golden ratio [1;1,1,...]` | `p_n/q_n = F_(n+2)/F_(n+1)` |
| 694 | `ce78b603` | `Row` | `sqrt(2) = [1;2,2,2,...]` | `convergents 1, 3/2, 7/5, 17/12, 41/29, 99/70 (Pell numbers p_n = 2*p_(n-1) + p_(n-2))` |
| 695 | `2175a67f` | `Row` | `e = [2;1,2,1,1,4,1,1,6,...]` | `convergents 2, 3, 8/3, 11/4, 19/7, 87/32, 106/39, 193/71` |
| 696 | `b34bd5ab` | `Row` | `pi = [3;7,15,1,292,1,1,1,2,...]` | `convergents 3, 22/7, 333/106, 355/113, 103993/33102` |
| 697 | `64fb0d76` | `Row` | `Pell equation x**2 - d*y**2 = 1` | `solutions (x_n + y_n*sqrt(d)) = (x_1 + y_1*sqrt(d))**n, so x_(n+1) = x_1*x_n + d*y_1*y_n and y_(n+1) = x_1*y_n + y_1*x_n; fundamental solutions (3,2) for d = 2, (2,1) for d = 3, (9,4) for d = 5, (5,2) for d = 6, (8,3) for d = 7` |
| | | | **Algorithmic recurrences with closed forms** | |
| 698 | `23129028` | `Row` | `Tower of Hanoi T_n = 2*T_(n-1) + 1, T_0 = 0` | `T_n = 2**n - 1` |
| 699 | `18c23a80` | `Row` | `Josephus J(2n) = 2*J(n) - 1, J(2n+1) = 2*J(n) + 1, J(1) = 1` | `J(2**m + l) = 2*l + 1 for 0 <= l < 2**m (rotate the binary expansion of n left by one)` |
| 700 | `13df04d4` | `Row` | `mergesort worst case M(n) = M(ceil(n/2)) + M(floor(n/2)) + n - 1` | `M(n) = n*ceil(lg n) - 2**ceil(lg n) + 1` |
| 701 | `671ac0ec` | `Row` | `Wallis recurrence I_n = integral(0..pi/2) sin(t)**n dt` | `I_n = ((n-1)/n)*I_(n-2), I_0 = pi/2, I_1 = 1; I_(2m) = (pi/2)*(2m-1)!!/(2m)!!` |
| 702 | `b0b7ec4e` | `Row` | `Euclid algorithm length` | `the number of division steps for (F_(n+1), F_n) is n - 1 (worst case, Lame)` |
| 703 | `daad9ba8` | `Row` | `Gambler's ruin (win probability p, q = 1 - p, absorbing at 0 and N)` | `ruin probability r_i = ((q/p)**i - (q/p)**N)/(1 - (q/p)**N) for p != q and 1 - i/N for p = q, the solution of r_i = p*r_(i+1) + q*r_(i-1), r_0 = 1, r_N = 0` |
| 704 | `5f0b8c25` | `Row` | `gambler's ruin duration` | `D_i = i/(q - p) - (N/(q - p))*(1 - (q/p)**i)/(1 - (q/p)**N) for p != q, and D_i = i*(N - i) for p = q (from D_i = 1 + p*D_(i+1) + q*D_(i-1))` |
| 705 | `7fa15f31` | `Row` | `M/M/1 queue balance` | `stationary probabilities pi_(n+1) = rho*pi_n, so pi_n = (1 - rho)*rho**n for rho = lambda/mu < 1` |
| 706 | `35162306` | `Row` | `birth-death chain detailed balance` | `pi_(n+1) = pi_n*lambda_n/mu_(n+1) so pi_n = pi_0*prod_(k<n) lambda_k/mu_(k+1)` |


### Part P14 — DISCRETE MODELS: POPULATION, ECONOMICS, SIGNALS AND ITERATION ERROR  (leaves 707..734)


#### P14.C01 Population and ecological maps  (leaves 707..714, 8 leaves)

| ord | key | kind | expression | Equilibrium, multiplier and stability facts |
|---:|:---|:---|:---|:---|
| | | | **Single-species maps** | |
| 707 | `9671179b` | `Row` | `Hassell x' = lambda*x/(1 + a*x)**b` | `positive fixed point x* = (lambda**(1/b) - 1)/a, multiplier 1 - b*(1 - lambda**(-1/b)); stable iff b*(1 - lambda**(-1/b)) < 2, flip at equality; b = 1 is the Beverton-Holt map (never oscillating)` |
| 708 | `3ad31196` | `Row` | `Maynard Smith-Slatkin x' = lambda*x/(1 + (a*x)**b)` | `fixed point x* = (lambda - 1)**(1/b)/a, multiplier 1 - b*(lambda - 1)/lambda; stable iff b*(lambda - 1)/lambda < 2` |
| 709 | `66630586` | `Row` | `Ricker x' = x*e**(r*(1 - x/K))` | `fixed point K with multiplier 1 - r (stable for 0 < r < 2); overcompensatory and chaotic for large r` |
| 710 | `183c690e` | `Row` | `logistic map with harvesting x' = r*x*(1 - x) - h` | `fixed points x = ((r - 1) +- sqrt((r - 1)**2 - 4*r*h))/(2*r), real iff h <= (r - 1)**2/(4*r) (fold at equality)` |
| 711 | `36f96ac6` | `Row` | `Leslie matrix (age-structured)` | `long-run growth factor is the Perron root of L, solution of the Euler-Lotka equation sum_k f_k*l_k*lambda**(-k) = 1 (l_k survival to age k)` |
| | | | **Host-parasitoid and two-species maps** | |
| 712 | `9461217a` | `Row` | `Nicholson-Bailey N' = lambda*N*e**(-a*P), P' = c*N*(1 - e**(-a*P))` | `equilibrium P* = ln(lambda)/a, N* = lambda*ln(lambda)/(a*c*(lambda - 1)); Jacobian trace 1 + ln(lambda)/(lambda - 1) and determinant lambda*ln(lambda)/(lambda - 1) > 1, eigenvalues complex with modulus sqrt(lambda*ln(lambda)/(lambda - 1)) > 1: the equilibrium is unstable for every lambda > 1` |
| 713 | `526b4a35` | `Row` | `Euler-discretised Lotka-Volterra` | `the interior equilibrium has multipliers 1 +- i*h*sqrt(a*c) of modulus sqrt(1 + h**2*a*c) > 1, so the neutral centre of the ODE becomes an unstable spiral for every step h > 0` |
| 714 | `3fb3a2bb` | `Row` | `delayed logistic (Pielou) x_(n+1) = r*x_n*(1 - x_(n-1))` | `stable for 1 < r < 2, Neimark-Sacker at r = 2 (see the maps part)` |


#### P14.C02 Economic and financial models  (leaves 715..723, 9 leaves)

| ord | key | kind | expression | Exact statement |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 715 | `65243f75` | `Row` | `Samuelson multiplier-accelerator Y_(t+2) - alpha*(1 + beta)*Y_(t+1) + alpha*beta*Y_t = G` | `equilibrium Y* = G/(1 - alpha); stable iff alpha < 1 and alpha*beta < 1; oscillatory (complex roots) iff alpha < 4*beta/(1 + beta)**2; amplitude growth sqrt(alpha*beta)` |
| 716 | `360c1bda` | `Row` | `Solow growth (discrete) k_(t+1) = (s*k_t**alpha + (1 - delta)*k_t)/(1 + n)` | `steady state k* = (s/(n + delta))**(1/(1 - alpha)), multiplier (alpha*(n + delta) + 1 - delta)/(1 + n) in (0,1): globally stable for k_0 > 0` |
| 717 | `55b40d09` | `Row` | `annuity present value` | `PV = P*(1 - (1 + r)**(-n))/r for n payments P, perpetuity P/r; future value P*((1 + r)**n - 1)/r; sinking-fund payment F*r/((1 + r)**n - 1)` |
| 718 | `34306a39` | `Row` | `AR(1) process x_t = phi*x_(t-1) + e_t` | `stationary iff abs(phi) < 1, autocorrelation rho_k = phi**k, variance sigma**2/(1 - phi**2)` |
| 719 | `ed61c014` | `Row` | `AR(2) process x_t = phi_1*x_(t-1) + phi_2*x_(t-2) + e_t` | `stationary iff phi_2 + phi_1 < 1, phi_2 - phi_1 < 1, abs(phi_2) < 1 (the Jury triangle); Yule-Walker recursion rho_k = phi_1*rho_(k-1) + phi_2*rho_(k-2), rho_1 = phi_1/(1 - phi_2)` |
| 720 | `0cb982e3` | `Row` | `GARCH(1,1) sigma_t**2 = omega + alpha*e_(t-1)**2 + beta*sigma_(t-1)**2` | `covariance stationary iff alpha + beta < 1, unconditional variance omega/(1 - alpha - beta) (a first-order linear recurrence for the expected variance)` |
| 721 | `d19a9cb5` | `Row` | `exponential smoothing s_t = a*x_t + (1 - a)*s_(t-1)` | `stable for 0 < a < 2, equals a*sum_(k>=0) (1 - a)**k*x_(t-k); effective memory length about (2 - a)/a` |
| 722 | `903fb0cf` | `Row` | `digital resonator y_n = 2*r*cos(theta)*y_(n-1) - r**2*y_(n-2) + x_n` | `poles r*e**(+-i*theta), stable iff r < 1; impulse response r**n*sin((n+1)*theta)/sin(theta)` |
| 723 | `49f8de8e` | `Row` | `cobweb with adaptive expectations` | `p_(t+1)^e = p_t^e + w*(p_t - p_t^e) turns the cobweb into a second-order linear difference system whose stability is governed by the Jury conditions on the characteristic polynomial` |


#### P14.C03 Error recurrences of iterative methods (difference equations on log-errors)  (leaves 724..734, 11 leaves)

| ord | key | kind | expression | Error recurrence and order |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 724 | `4073197c` | `Row` | `Newton's method (simple root)` | `e_(n+1) approx (f''/(2*f'))*e_n**2; order 2` |
| 725 | `cbf83687` | `Row` | `Newton's method (root of multiplicity m)` | `e_(n+1) approx ((m-1)/m)*e_n; linear convergence ratio (m-1)/m; the modified step x - m*f/f' restores order 2` |
| 726 | `00daac32` | `Row` | `secant method` | `e_(n+1) approx (f''/(2*f'))*e_n*e_(n-1); the log-errors satisfy the Fibonacci recurrence so the order is the golden ratio 1.6180` |
| 727 | `5e86bc04` | `Row` | `Muller's method and inverse quadratic interpolation` | `e_(n+1) approx C*e_n*e_(n-1)*e_(n-2); the exponents satisfy the tribonacci recurrence, order 1.8393 (the tribonacci constant)` |
| 728 | `9b93a5b3` | `Row` | `Halley's method` | `e_(n+1) approx C*e_n**3; order 3` |
| 729 | `a48920a9` | `Row` | `Householder method of order d + 1` | `e_(n+1) approx C*e_n**(d+1)` |
| 730 | `7e033883` | `Row` | `Steffensen's method` | `order 2 without derivatives (two function evaluations per step)` |
| 731 | `6b5bdcbe` | `Row` | `regula falsi and Illinois` | `regula falsi has linear order 1 with one endpoint stagnating; the Illinois modification has order 3**(1/3) = 1.4422` |
| 732 | `fbcaf383` | `Row` | `bisection` | `e_(n+1) = e_n/2 (linear, order 1, rate 1/2)` |
| 733 | `a7732fd4` | `Row` | `efficiency index` | `order**(1/cost): Newton 2**(1/2) = 1.4142, secant 1.6180, Halley 3**(1/3) = 1.4422 (with f, f', f'' evaluations counted)` |
| 734 | `d55abc15` | `Row` | `Aitken delta-squared acceleration` | `for e_(n+1) = rho*e_n + O(e_n**2) the accelerated sequence x_n - (x_(n+1) - x_n)**2/(x_(n+2) - 2*x_(n+1) + x_n) has error o(e_n) (quadratic for fixed-point iteration when applied as Steffensen)` |


### Part P15 — MORE MAPS, JULIA SETS, DIMENSIONS AND TRANSITION SCALINGS  (leaves 735..761)


#### P15.C01 Further named maps and exact facts  (leaves 735..745, 11 leaves)

| ord | key | kind | expression | Exact statement |
|---:|:---|:---|:---|:---|
| | | | **One-dimensional families** | |
| 735 | `aaa94301` | `Row` | `skew tent map T_a(x) = x/a for x < a, (1 - x)/(1 - a) for x >= a` | `Lebesgue measure is invariant for every a in (0,1); Lyapunov exponent and entropy equal -a*ln(a) - (1 - a)*ln(1 - a) (maximal ln 2 at a = 1/2)` |
| 736 | `5fba8989` | `Row` | `cubic map x' = r*x - x**3` | `fixed points 0 and +-sqrt(r - 1), pitchfork at r = 1, flip of the nonzero fixed points at r = 2 (multiplier 3 - 2*r equals -1)` |
| | | | **Two-dimensional maps** | |
| 737 | `7d503866` | `Row` | `Kaplan-Yorke map (x,y) -> (2*x mod 1, lambda*y + cos(4*pi*x))` | `Lyapunov exponents ln 2 and ln(lambda); for 0 < lambda < 1/2 the Kaplan-Yorke dimension is 1 + ln 2/ln(1/lambda)` |
| 738 | `cf0a2e19` | `Row` | `Gingerbreadman map x' = 1 - y + abs(x), y' = x` | `area preserving, piecewise linear; the fixed point (1,1) has linearisation [[1,-1],[1,0]] (trace 1, determinant 1, rotation by pi/3, A**6 = I), so every point whose six-step orbit stays in x > 0 (for example (1.5,1)) lies on an exact orbit of period six` |
| 739 | `66f340f3` | `Row` | `Arnold cat map` | `area preserving Anosov automorphism of the torus with entropy ln((3 + sqrt(5))/2) (see the invariants chapter)` |
| 740 | `5a18fcfc` | `Row` | `Baker's map (x,y) -> (2*x mod 1, (y + floor(2*x))/2)` | `area preserving, Lyapunov exponents +-ln 2, Bernoulli` |
| 741 | `983687ef` | `Row` | `Tinkerbell map x' = x**2 - y**2 + a*x + b*y, y' = 2*x*y + c*x + d*y` | `typical chaotic parameters a = 0.9, b = -0.6013, c = 2, d = 0.5` |
| 742 | `84d4e1ef` | `Row` | `Lozi and Henon maps` | `see the planar maps table; both have constant Jacobian determinant -b` |
| | | | **Dimensions of attractors** | |
| 743 | `0e3fb502` | `Row` | `Lyapunov (Kaplan-Yorke) dimension` | `D_KY = j + (lambda_1 + ... + lambda_j)/abs(lambda_(j+1)) with j the largest index for which the partial sum is nonnegative; for the Henon map (0.419, -1.623) it gives 1.258` |
| 744 | `97faf925` | `Row` | `Young's formula` | `for an ergodic measure with entropy h of a C**2 surface diffeomorphism with exponents lambda_1 > 0 > lambda_2 the dimension is h*(1/lambda_1 - 1/abs(lambda_2)); for an SRB measure (h = lambda_1) this equals the Kaplan-Yorke value 1 + lambda_1/abs(lambda_2)` |
| 745 | `864d8924` | `Row` | `Julia set dimension (Ruelle)` | `dim_H J(z**2 + c) = 1 + abs(c)**2/(4*ln 2) + O(abs(c)**3) as c -> 0` |


#### P15.C02 Transitions: intermittency, crises and universal scalings  (leaves 746..751, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 746 | `ec099d1c` | `Rule` | `Type-I intermittency (Pomeau-Manneville)` | `near a tangent bifurcation x' = x + epsilon + x**2 the mean laminar phase length scales like pi/sqrt(epsilon), i.e. epsilon**(-1/2), where epsilon is the distance from the bifurcation value; the logistic map just below r = 1 + sqrt(8) is the standard example` |
| 747 | `59978e5e` | `Rule` | `Type-II and type-III intermittency` | `the mean laminar length scales like epsilon**(-1) (type II: Neimark-Sacker, type III: subcritical flip with cubic nonlinearity)` |
| 748 | `b8cfa313` | `Rule` | `Boundary crisis scaling` | `for the logistic map with r = 4 + delta the escape probability per iterate is about (2/pi)*sqrt(delta/4), so the mean transient length scales like delta**(-1/2) (critical exponent 1/2 for a quadratic critical point)` |
| 749 | `c75e6cf8` | `Rule` | `Interior crisis` | `a chaotic attractor suddenly widens when the attractor collides with an unstable periodic orbit; the logistic map has such crises at the ends of its periodic windows (period-three window at r = 3.8568)` |
| 750 | `76c35c71` | `Rule` | `Universal sequence (MSS)` | `in the family of unimodal maps the order of appearance of the superstable cycles (kneading words) is the same for all families; the number of real parameters with exact period n of the critical point is 1, 1, 1, 2, 3, 5, 9 for n = 1..7` |
| 751 | `0cd508ca` | `Rule` | `Period-adding and Farey ordering in the circle map` | `the Arnold tongues of rotation number p/q are ordered like the Farey fractions (the mediant of p/q and p'/q' lies between them) with widths of order K**q` |


#### P15.C03 Julia and Mandelbrot special parameters  (leaves 752..761, 10 leaves)

| ord | key | kind | expression | Julia set and critical orbit |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 752 | `cb08d3f7` | `Row` | `c = 0` | `Julia set is the unit circle, dimension 1; the critical point 0 is a superattracting fixed point` |
| 753 | `13beba42` | `Row` | `c = -1 (basilica)` | `0 -> -1 -> 0 superattracting cycle of period two; the Julia set is the basilica (locally connected)` |
| 754 | `d9ecd4a6` | `Row` | `c = -2` | `Julia set is the interval [-2,2]; the critical orbit is 0, -2, 2, 2, ... (preperiod 2, a Misiurewicz point)` |
| 755 | `120943bc` | `Row` | `c = i` | `dendrite: the critical orbit i, -1+i, -i, -1+i, ... is eventually periodic with preperiod 2 and period 2 (Misiurewicz point)` |
| 756 | `768994c9` | `Row` | `c = -0.122561 + 0.744862i (Douady rabbit)` | `complex root of c**3 + 2*c**2 + c + 1 = 0: the critical point lies on a superattracting 3-cycle` |
| 757 | `785ad9c1` | `Row` | `c = -1.754878 (airplane)` | `the real root of c**3 + 2*c**2 + c + 1 = 0: superattracting 3-cycle on the real axis` |
| 758 | `252514a8` | `Row` | `c = -0.390541 - 0.586788i` | `the fixed point has multiplier e**(2*pi*i*g) with g = (sqrt(5) - 1)/2 (golden mean), Siegel disc; c = mu/2 - mu**2/4 with mu = e**(2*pi*i*g)` |
| 759 | `8d563822` | `Row` | `c = -3/4` | `cusp of the period-2 bulb: fixed point of multiplier -1 at z = -1/2` |
| 760 | `ec6c1e3f` | `Row` | `c = 1/4` | `cusp of the cardioid: fixed point of multiplier 1 at z = 1/2` |
| 761 | `82636d65` | `Row` | `c = 1/4 + epsilon real positive` | `no real fixed point, orbits of real z escape slowly (bottleneck of length pi/sqrt(epsilon), type-I intermittency)` |


### Part P16 — ADDITIONAL BOUNDARY VALUE, GREEN FUNCTION AND ORTHOGONAL POLYNOMIAL FACTS  (leaves 762..784)


#### P16.C01 Explicit inverses, boundary-condition spectra and Green functions  (leaves 762..772, 11 leaves)

| ord | key | kind | expression | Exact statement |
|---:|:---|:---|:---|:---|
| | | | **Inverses and conditioning** | |
| 762 | `a74acb11` | `Row` | `inverse of the tridiagonal Toeplitz matrix T = tridiag(-1,2*c,-1) of order n` | `(T**(-1))_(ij) = U_(i-1)(c)*U_(n-j)(c)/U_n(c) for i <= j (symmetric, with U the Chebyshev polynomials of the second kind); for c = 1 it equals i*(n+1-j)/(n+1)` |
| 763 | `654f82d4` | `Row` | `Dirichlet Green function in Chebyshev form` | `for the interior points 1..N-1 the Green function of -u_(j+1) + 2*c*u_j - u_(j-1) is G(j,k) = U_(j-1)(c)*U_(N-1-k)(c)/U_(N-1)(c) for j <= k` |
| 764 | `d0c22e87` | `Row` | `condition number of the Dirichlet second-difference matrix of order N-1` | `lambda_max/lambda_min = cot(pi/(2*N))**2 which is about 4*N**2/pi**2` |
| 765 | `d11e4994` | `Row` | `first-order periodic Green function` | `for x_(n+1) - a*x_n = f_n with x_(n+N) = x_n the solution is x_n = sum_(m=0..N-1) G(n,m)*f_m with G(n,m) = a**((n - m - 1) mod N)/(1 - a**N) (a**N != 1)` |
| | | | **Spectra of the second-difference matrix (tridiag(-1,2,-1) modified at the ends, size N)** | |
| 766 | `6e76943a` | `Row` | `Dirichlet-Dirichlet (u_0 = u_(N+1) = 0)` | `lambda_m = 2 - 2*cos(m*pi/(N+1)), m = 1..N, eigenvectors sin(j*m*pi/(N+1)) (DST-I)` |
| 767 | `7338cc97` | `Row` | `Neumann-Neumann half-sample (u_0 = u_1, u_(N+1) = u_N)` | `lambda_m = 2 - 2*cos((m-1)*pi/N), m = 1..N, eigenvectors cos((m-1)*(j - 1/2)*pi/N) (DCT-II); lambda = 0 with constant eigenvector` |
| 768 | `e169560b` | `Row` | `Dirichlet at left (u_0 = 0), Neumann at right (u_(N+1) = u_N)` | `lambda_m = 2 - 2*cos((2*m-1)*pi/(2*N+1)), m = 1..N, eigenvectors sin((2*m-1)*j*pi/(2*N+1))` |
| 769 | `bf49c333` | `Row` | `periodic (u_(N+1) = u_1, u_0 = u_N)` | `lambda_m = 2 - 2*cos(2*pi*m/N), m = 0..N-1, eigenvectors e**(2*pi*i*j*m/N)` |
| 770 | `4efe4f79` | `Row` | `antiperiodic (u_(N+1) = -u_1, u_0 = -u_N)` | `lambda_m = 2 - 2*cos((2*m-1)*pi/N), m = 1..N, eigenvectors e**(i*(2*m-1)*pi*j/N)` |
| 771 | `06a9deff` | `Row` | `infinite line Z` | `the operator -Delta2 has purely continuous spectrum [0,4] with generalised eigenfunctions e**(i*theta*j), eigenvalue 2 - 2*cos(theta); the Green function of -Delta2 (zero mass) is -abs(j)/2 up to an additive constant (recurrent lattice)` |
| 772 | `c6886bb3` | `Row` | `second-order operators with constant coefficients` | `the equation a*x_(j+1) + b*x_j + a*x_(j-1) = lambda*x_j has the dispersion relation lambda = b + 2*a*cos(theta) with Bloch waves e**(i*theta*j)` |


#### P16.C02 Orthogonal polynomial extras and special Jacobi matrices  (leaves 773..784, 12 leaves)

| ord | key | kind | expression | Recurrence coefficients and consequences |
|---:|:---|:---|:---|:---|
| | | | **More three-term families (monic coefficients)** | |
| 773 | `c7dc152c` | `Row` | `Gegenbauer (ultraspherical) C_n**(lambda) on [-1,1] with weight (1-x**2)**(lambda - 1/2)` | `a_n = 0, b_n**2 = n*(n + 2*lambda - 1)/(4*(n + lambda)*(n + lambda - 1)); recurrence (n+1)*C_(n+1) = 2*(n+lambda)*x*C_n - (n+2*lambda-1)*C_(n-1)` |
| 774 | `54386018` | `Row` | `Chebyshev third kind V_n(x) = cos((n+1/2)*t)/cos(t/2), weight sqrt((1+x)/(1-x))` | `f_(n+1) = 2*x*f_n - f_(n-1) with V_0 = 1, V_1 = 2*x - 1; monic a_0 = 1/2, a_n = 0 (n >= 1), b_n**2 = 1/4` |
| 775 | `e536dfd2` | `Row` | `Chebyshev fourth kind W_n(x) = sin((n+1/2)*t)/sin(t/2), weight sqrt((1-x)/(1+x))` | `same recurrence with W_1 = 2*x + 1; monic a_0 = -1/2, a_n = 0 (n >= 1), b_n**2 = 1/4` |
| 776 | `ef9e5593` | `Row` | `Bessel polynomials y_n(x)` | `y_(n+1) = (2*n+1)*x*y_n + y_(n-1), y_0 = 1, y_1 = 1 + x (orthogonal on the unit circle, not on the real line)` |
| 777 | `623f10ab` | `Row` | `discrete Chebyshev (Gram) polynomials on the N points 0..N-1` | `a_n = (N-1)/2, b_n**2 = n**2*(N**2 - n**2)/(4*(4*n**2 - 1))` |
| | | | **Special tridiagonal matrices with closed-form spectra** | |
| 778 | `e4dace2e` | `Row` | `Sylvester-Kac matrix of order N+1 (superdiagonal entries N, N-1, ..., 1 and subdiagonal 1, 2, ..., N, zero diagonal)` | `eigenvalues -N, -N+2, ..., N-2, N (simple); the eigenvectors are the Krawtchouk polynomials at p = 1/2` |
| 779 | `d7de0e6b` | `Row` | `tridiag(1,0,1) of order n (path graph adjacency)` | `eigenvalues 2*cos(k*pi/(n+1)), k = 1..n` |
| 780 | `52c242e1` | `Row` | `tridiag(-1,2,-1) of order n` | `eigenvalues 2 - 2*cos(k*pi/(n+1)) = 4*sin(k*pi/(2*(n+1)))**2` |
| 781 | `e266273f` | `Row` | `Gauss-Legendre quadrature from the Jacobi matrix` | `n = 3: nodes 0, +-sqrt(3/5), weights 8/9, 5/9, 5/9 (eigenvalues of the matrix with b_1**2 = 1/3, b_2**2 = 4/15, total mass 2)` |
| 782 | `76858734` | `Row` | `zeros of Hermite polynomials from the Jacobi matrix` | `He_3 has zeros 0, +-sqrt(3) (eigenvalues of the matrix with b_1**2 = 1, b_2**2 = 2)` |
| 783 | `18c4641a` | `Row` | `associated polynomials` | `shifting the recurrence index n -> n + k gives polynomials with the coefficients (a_(n+k), b_(n+k)); their Weyl function is the tail of the Jacobi continued fraction` |
| 784 | `2fe581f4` | `Row` | `Christoffel and Geronimus transformations` | `multiplying the weight by (x - a) (Christoffel) or dividing by (x - a) (Geronimus) corresponds to an LU (respectively UL) step on the Jacobi matrix J - a*I followed by multiplication in reverse order` |


### Part P17 — TABLES: FINITE-FIELD SEQUENCES, GENERATORS AND PERIODS  (leaves 785..801)


#### P17.C01 Core Rules  (leaves 785..801, 17 leaves)

| ord | key | kind | expression | Table or exact value |
|---:|:---|:---|:---|:---|
| | | | **Counting over GF(2) (degree L = 1..16)** | |
| 785 | `b7dceaf0` | `Row` | `irreducible polynomials` | `2, 1, 2, 3, 6, 9, 18, 30, 56, 99, 186, 335, 630, 1161, 2182, 4080 (OEIS A001037)` |
| 786 | `deb538a4` | `Row` | `primitive polynomials phi(2**L - 1)/L` | `1, 1, 2, 2, 6, 6, 18, 16, 48, 60, 176, 144, 630, 756, 1800, 2048` |
| 787 | `c2df259f` | `Row` | `exponents with 2**L - 1 prime (every irreducible polynomial is primitive)` | `L = 2, 3, 5, 7, 13, 17, 19, 31 (Mersenne exponents up to 31)` |
| | | | **Primitive polynomials over GF(2) (one per degree, exponents of the nonleading terms)** | |
| 788 | `d9377abf` | `Row` | `degrees 2 to 8` | `x**2 + x + 1; x**3 + x + 1; x**4 + x + 1; x**5 + x**2 + 1; x**6 + x + 1; x**7 + x + 1; x**8 + x**4 + x**3 + x**2 + 1` |
| 789 | `dc181d97` | `Row` | `degrees 9 to 12` | `x**9 + x**4 + 1; x**10 + x**3 + 1; x**11 + x**2 + 1; x**12 + x**6 + x**4 + x + 1` |
| 790 | `3088a0d4` | `Row` | `degrees 13 to 16` | `x**13 + x**4 + x**3 + x + 1; x**14 + x**10 + x**6 + x + 1; x**15 + x + 1; x**16 + x**5 + x**3 + x**2 + 1` |
| 791 | `a82cb4a7` | `Row` | `degrees 16 and 32 (common maximal-length tap sets)` | `x**16 + x**15 + x**13 + x**4 + 1 and x**32 + x**22 + x**2 + x + 1 are primitive, giving periods 65535 and 4294967295` |
| 792 | `2e6a82ed` | `Row` | `primitive trinomials x**L + x**k + 1 (smallest k)` | `(L,k) = (2,1), (3,1), (4,1), (5,2), (6,1), (7,1), (9,4), (10,3), (11,2), (15,1), (17,3), (18,7), (20,3), (21,2), (22,1), (23,5), (25,3), (28,3), (29,2), (31,3)` |
| 793 | `3a05f2e0` | `Row` | `no primitive trinomial` | `degrees 8, 12, 13, 14, 16, 19, 24, 26, 27 have no primitive trinomial over GF(2) (pentanomials are used)` |
| | | | **Field GF(256) as used in AES** | |
| 794 | `5850d657` | `Row` | `AES reduction polynomial` | `x**8 + x**4 + x**3 + x + 1 is irreducible but not primitive: x has multiplicative order 51; the element 0x03 = x + 1 is a generator of order 255` |
| | | | **Pisano periods and ranks of apparition** | |
| 795 | `60e2bf22` | `Row` | `pi(m) for m = 13..30` | `28, 48, 40, 24, 36, 24, 18, 60, 16, 30, 48, 24, 100, 84, 72, 48, 14, 120` |
| 796 | `00bababb` | `Row` | `alpha(m), the least n >= 1 with m dividing F_n, for m = 1..20` | `1, 3, 4, 6, 5, 12, 8, 6, 12, 15, 10, 12, 7, 24, 20, 12, 9, 12, 18, 30` |
| 797 | `68f10a47` | `Row` | `Fibonacci modulo 2 and 3` | `modulo 2 the pattern 0, 1, 1 repeats (period 3); modulo 3 the pattern 0, 1, 1, 2, 0, 2, 2, 1 repeats (period 8)` |
| | | | **Linear congruential generators** | |
| 798 | `43eba54d` | `Row` | `Park-Miller MINSTD x' = 16807*x mod (2**31 - 1)` | `16807 = 7**5 is a primitive root of the prime 2**31 - 1, so the period is 2**31 - 2 for every nonzero seed; the revised multiplier 48271 is also a primitive root` |
| 799 | `d38e9c1d` | `Row` | `Knuth MMIX x' = 6364136223846793005*x + 1442695040888963407 mod 2**64` | `satisfies the Hull-Dobell conditions (c odd, a - 1 divisible by 4), full period 2**64` |
| 800 | `8db4f729` | `Row` | `RANDU x' = 65539*x mod 2**31` | `the multiplier satisfies a**2 = 6*a - 9 (mod 2**31), so x_(n+2) = 6*x_(n+1) - 9*x_n (mod 2**31): successive triples lie on 15 planes; the period for odd seeds is 2**29` |
| | | | **Xorshift registers** | |
| 801 | `ad6b5e49` | `Row` | `Marsaglia xorshift32 (x ^= x << 13; x ^= x >> 17; x ^= x << 5)` | `the 32 by 32 matrix over GF(2) has multiplicative order 2**32 - 1, so every nonzero state lies on a single cycle of length 4294967295` |


### Part P18 — MORE EXACT SOLUTIONS: P-RECURSIVE SEQUENCES, LINEAR RECURRENCES AND WORKED EXAMPLES  (leaves 802..844)


#### P18.C01 P-recursive sequences with sum formulas  (leaves 802..812, 11 leaves)

| ord | key | kind | expression | Recurrence and first terms |
|---:|:---|:---|:---|:---|
| | | | **Apery-like families with u_0 = 1 and u_1 = B** | |
| 802 | `d2135571` | `Row` | `(A,B,lambda) = (7,2,-8) Franel numbers sum_k binomial(n,k)**3` | `1, 2, 10, 56, 346, 2252, 15184, 104960` |
| 803 | `7528d70d` | `Row` | `(A,B,lambda) = (9,3,27)` | `1, 3, 9, 21, 9, -297, -2421, -12933 (integer valued, changes sign)` |
| 804 | `4645850a` | `Row` | `(A,B,lambda) = (10,3,9), u_n = sum_k binomial(n,k)**2*binomial(2*k,k)` | `1, 3, 15, 93, 639, 4653, 35169, 272835` |
| 805 | `923dc9f8` | `Row` | `(A,B,lambda) = (11,3,-1), u_n = sum_k binomial(n,k)**2*binomial(n+k,k) (Apery zeta(2) numbers)` | `1, 3, 19, 147, 1251, 11253, 104959, 1004307` |
| 806 | `bc5572bc` | `Row` | `(A,B,lambda) = (12,4,32)` | `1, 4, 20, 112, 676, 4304, 28496, 194240` |
| 807 | `86f8f091` | `Row` | `(A,B,lambda) = (17,6,72)` | `1, 6, 42, 312, 2394, 18756, 149136, 1199232` |
| 808 | `c5fa8c55` | `Row` | `Zagier's list` | `these six are the integer-valued sporadic solutions of this form of recurrence found by Zagier (together with the Apery numbers of the zeta(3) recurrence of order two with cubic coefficients)` |
| | | | **Other classical P-recursive sequences** | |
| 809 | `4c1d8138` | `Row` | `Domb numbers d_n` | `(n+1)**3*d_(n+1) = 2*(2*n+1)*(5*n**2 + 5*n + 2)*d_n - 64*n**3*d_(n-1): 1, 4, 28, 256, 2716, 31504` |
| 810 | `f353e950` | `Row` | `central trinomial coefficients T_n (coefficient of x**n in (1 + x + x**2)**n)` | `(n+1)*T_(n+1) = (2*n+1)*T_n + 3*n*T_(n-1): 1, 1, 3, 7, 19, 51, 141, 393` |
| 811 | `5a527719` | `Row` | `Riordan numbers R_n` | `(n+1)*R_n = (n-1)*(2*R_(n-1) + 3*R_(n-2)): 1, 0, 1, 1, 3, 6, 15, 36, 91` |
| 812 | `74cd099f` | `Row` | `small Schroeder numbers` | `s_n = (1/2)*S_n for n >= 1 with S_n the large Schroeder numbers: 1, 1, 3, 11, 45, 197, 903` |


#### P18.C02 Linear recurrences: Horadam family, polynomial families and operations  (leaves 813..827, 15 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Horadam and related sequences** | |
| 813 | `6bcad8d1` | `Row` | `Horadam W_n(a,b;p,q): W_(n+2) = p*W_(n+1) - q*W_n, W_0 = a, W_1 = b` | `W_n = (A*alpha**n + B*beta**n) with A = (b - a*beta)/(alpha - beta), B = (a*alpha - b)/(alpha - beta) (alpha != beta roots of x**2 - p*x + q)` |
| 814 | `f9e42acb` | `Row` | `Jacobsthal-Lucas j_(n+2) = j_(n+1) + 2*j_n, j_0 = 2, j_1 = 1` | `j_n = 2**n + (-1)**n` |
| 815 | `9d1c7a24` | `Row` | `Fibonacci polynomials F_(n+1)(x) = x*F_n(x) + F_(n-1)(x), F_0 = 0, F_1 = 1` | `roots of the characteristic polynomial t**2 - x*t - 1; F_n(1) = Fibonacci, F_n(2) = Pell numbers` |
| 816 | `8cf2940b` | `Row` | `Lucas polynomials L_(n+1)(x) = x*L_n(x) + L_(n-1)(x), L_0 = 2, L_1 = x` | `L_n(1) = Lucas numbers, L_n(2) = Pell-Lucas numbers` |
| 817 | `0985af44` | `Row` | `Morgan-Voyce polynomials B_(n+1)(x) = (x + 2)*B_n(x) - B_(n-1)(x), B_0 = 1, B_1 = x + 2` | `B_n(x) = U_n((x+2)/2) (Chebyshev second kind), the characteristic polynomials of the tridiagonal matrices tridiag(-1,2+x,-1)` |
| 818 | `184efad9` | `Row` | `tribonacci Binet form` | `T_n = round(3*b*c**n/(b**2 - 2*b + 4)) with T_0 = 0, T_1 = T_2 = 1, c = (1 + a_+ + a_-)/3 = 1.8392867552, a_+- = (19 +- 3*sqrt(33))**(1/3) and b = (586 + 102*sqrt(33))**(1/3)` |
| | | | **Operations on linear recurrences** | |
| 819 | `760b4b16` | `Row` | `sum of two LRS with minimal orders k_1, k_2 and no common root` | `a linear recurrence of order k_1 + k_2 whose characteristic polynomial is the product of the two` |
| 820 | `480b97f4` | `Row` | `product of two LRS` | `a linear recurrence of order at most k_1*k_2 whose characteristic roots are the products lambda_i*mu_j` |
| 821 | `d8a34fd2` | `Row` | `partial sums` | `the sequence of partial sums of an LRS of order k with characteristic polynomial p satisfies a recurrence of order k + 1 with characteristic polynomial (x - 1)*p(x)` |
| 822 | `f75d0eed` | `Row` | `interlacing and decimation` | `s_(2n) and s_(2n+1) of an LRS are LRS with roots lambda_i**2; s_(m*n) has roots lambda_i**m` |
| 823 | `e6b071f5` | `Row` | `reciprocal` | `1/s_n is in general not a linear recurrence (for example 1/F_n); a rational function of n times an exponential is a recurrence only when the rational part is a polynomial` |
| 824 | `6ecffe1f` | `Row` | `Kronecker-Hankel rank` | `the infinite Hankel matrix of an LRS of minimal order k has rank k, and the minimal polynomial is read from the kernel of the leading (k+1) x (k+1) Hankel block` |
| 825 | `e78c8ed2` | `Row` | `shift to a negative index` | `an LRS with c_0 != 0 extends uniquely to all n in Z; the Fibonacci extension satisfies F_(-n) = (-1)**(n+1)*F_n` |
| 826 | `a3e7e62a` | `Row` | `Chebyshev product rules` | `T_m*T_n = (T_(m+n) + T_(abs(m-n)))/2 and T_m(T_n(x)) = T_(m*n)(x); U_(m+n) = U_m*U_n - U_(m-1)*U_(n-1)` |
| 827 | `2f90aecf` | `Row` | `Chebyshev explicit forms` | `T_n(x) = ((x + sqrt(x**2 - 1))**n + (x - sqrt(x**2 - 1))**n)/2 and U_n(x) = ((x + sqrt(x**2 - 1))**(n+1) - (x - sqrt(x**2 - 1))**(n+1))/(2*sqrt(x**2 - 1))` |


#### P18.C03 Worked examples with exact solutions  (leaves 828..844, 17 leaves)

| ord | key | kind | expression | Exact solution |
|---:|:---|:---|:---|:---|
| | | | **First order** | |
| 828 | `8e648dad` | `Row` | `x_(n+1) = 2*x_n + n, x_0 = 1` | `x_n = 2**(n+1) - n - 1` |
| 829 | `d71e7134` | `Row` | `x_(n+1) = x_n + 2**n, x_0 = 0` | `x_n = 2**n - 1` |
| 830 | `31095aba` | `Row` | `x_(n+1) = 3*x_n + 2**n, x_0 = 1` | `x_n = 2*3**n - 2**n` |
| 831 | `977926b3` | `Row` | `x_(n+1) = -x_n + n, x_0 = 0` | `x_n = (2*n - 1 + (-1)**n)/4` |
| 832 | `a81b898e` | `Row` | `x_(n+1) = (n+2)*x_n/(n+1) + 1, x_0 = 1` | `x_n = (n+1)*H_(n+1) with H_m the harmonic numbers (set y_n = x_n/(n+1), then y_(n+1) = y_n + 1/(n+2))` |
| | | | **Second order** | |
| 833 | `70f51158` | `Row` | `x_(n+2) = 5*x_(n+1) - 6*x_n, x_0 = 0, x_1 = 1` | `x_n = 3**n - 2**n` |
| 834 | `c72d678d` | `Row` | `x_(n+2) = 4*x_(n+1) - 4*x_n, x_0 = 1, x_1 = 0` | `x_n = (1 - n)*2**n` |
| 835 | `934ecca5` | `Row` | `x_(n+2) = 2*x_(n+1) - 2*x_n, x_0 = 0, x_1 = 1` | `x_n = (sqrt(2))**n*sin(n*pi/4)` |
| 836 | `6acecfc5` | `Row` | `x_(n+2) = x_n, x_0 = 3, x_1 = 7` | `x_n = 5 - 2*(-1)**n` |
| 837 | `42faf492` | `Row` | `x_(n+2) = -x_n, x_0 = 1, x_1 = 1` | `x_n = sqrt(2)*cos(n*pi/2 - pi/4) = cos(n*pi/2) + sin(n*pi/2)` |
| 838 | `142c6b5a` | `Row` | `x_(n+2) - 4*x_(n+1) + 3*x_n = 2*n, x_0 = 0, x_1 = 0` | `x_n = (3**n - 1)/4 - n**2/2` |
| 839 | `6072fa64` | `Row` | `x_(n+2) - 3*x_(n+1) + 2*x_n = n, x_0 = x_1 = 0` | `x_n = 2**n - 1 - n*(n + 1)/2` |
| 840 | `120eae1f` | `Row` | `x_(n+2) - 2*x_(n+1) + x_n = 6, x_0 = x_1 = 0` | `x_n = 3*n*(n - 1)` |
| 841 | `f046f309` | `Row` | `x_(n+2) - x_(n+1) - 2*x_n = 3*2**n` | `particular solution n*2**(n-1), general solution C_1*2**n + C_2*(-1)**n + n*2**(n-1)` |
| | | | **Third order** | |
| 842 | `681f7dc5` | `Row` | `x_(n+3) = 6*x_(n+2) - 11*x_(n+1) + 6*x_n, x_0 = 0, x_1 = 1, x_2 = 5` | `x_n = 3**n - 2**n` |
| 843 | `22401d4a` | `Row` | `x_(n+3) = 3*x_(n+2) - 3*x_(n+1) + x_n, x_0 = 0, x_1 = 1, x_2 = 4` | `x_n = n**2` |
| 844 | `bfe73877` | `Row` | `x_(n+3) = x_n, x_0 = 1, x_1 = 0, x_2 = 0` | `x_n = (1 + 2*cos(2*pi*n/3))/3 (indicator of n divisible by 3)` |


### Part P19 — COMPUTED DATA: LOGISTIC WINDOWS, PERIODIC POINTS, ITERATION MATRICES AND FURTHER METHOD CONSTANTS  (leaves 845..899)


#### P19.C01 Logistic-map windows and explicit periodic orbits  (leaves 845..862, 18 leaves)

| ord | key | kind | expression | Value (verified numerically) |
|---:|:---|:---|:---|:---|
| | | | **Saddle-node (tangent) bifurcations creating windows** | |
| 845 | `4edb1b95` | `Row` | `period 3` | `r = 1 + sqrt(8) = 3.8284271247 (period-3 cycle at onset: points 0.15993, 0.51436, 0.95632)` |
| 846 | `47db1090` | `Row` | `period 4` | `r = 3.9601018827` |
| 847 | `48db1223` | `Row` | `period 5` | `r = 3.7381723753, 3.9055718702 and 3.9902573074` |
| 848 | `cdfe744f` | `Row` | `period 6 (first window)` | `r = 3.6265531617` |
| 849 | `f9af82c3` | `Row` | `flip of the period-3 cycle` | `r = 3.8414990075 (multiplier -1), the start of the period-doubling cascade 3, 6, 12, ... inside the window` |
| | | | **Lyapunov exponents (long-orbit averages, accuracy about three digits)** | |
| 850 | `d917eb48` | `Row` | `r = 3.5` | `-0.873 (attracting 4-cycle)` |
| 851 | `db17ee6e` | `Row` | `r = 3.7` | `0.355` |
| 852 | `d617e68f` | `Row` | `r = 3.8` | `0.432` |
| 853 | `d517e4fc` | `Row` | `r = 3.9` | `0.495` |
| 854 | `399d221f` | `Row` | `r = 3.99` | `0.639` |
| 855 | `8041fa24` | `Row` | `r = 4` | `ln 2 = 0.6931` |
| 856 | `e59b16f0` | `Row` | `sine map x' = r*sin(pi*x)` | `the nonzero fixed point loses stability (multiplier -1) at r = 0.71996` |
| | | | **Explicit periodic points of the logistic map at r = 4** | |
| 857 | `8cfdb01b` | `Row` | `general formula` | `the points of period dividing n are x = sin(k*pi/(2**n - 1))**2 and x = sin(k*pi/(2**n + 1))**2 for integers k` |
| 858 | `06f971f6` | `Row` | `2-cycle` | `{(5 - sqrt(5))/8, (5 + sqrt(5))/8} = {sin(pi/5)**2, sin(2*pi/5)**2} = {0.3455, 0.9045}` |
| 859 | `fb9d817e` | `Row` | `3-cycles` | `{sin(pi/7)**2, sin(2*pi/7)**2, sin(4*pi/7)**2} and {sin(pi/9)**2, sin(2*pi/9)**2, sin(4*pi/9)**2} (the two 3-cycles)` |
| 860 | `4cedde92` | `Row` | `fixed points` | `0 and 3/4 = sin(pi/3)**2` |
| 861 | `b039a9db` | `Row` | `Chebyshev T_k fixed points` | `cos(2*pi*j/(k - 1)) and cos(2*pi*j/(k + 1))` |
| 862 | `77888a93` | `Row` | `doubling map` | `the points of period dividing n are k/(2**n - 1), k = 0..2**n - 2` |


#### P19.C02 Iteration matrices of linear solvers (difference systems x_(k+1) = M*x_k + c)  (leaves 863..870, 8 leaves)

| ord | key | kind | expression | Exact spectral radius and facts |
|---:|:---|:---|:---|:---|
| | | | **One-dimensional Poisson matrix tridiag(-1,2,-1) of order N-1** | |
| 863 | `e9ad1326` | `Row` | `Jacobi iteration` | `iteration matrix tridiag(1/2,0,1/2), eigenvalues cos(k*pi/N) (k = 1..N-1), spectral radius cos(pi/N)` |
| 864 | `647d92a4` | `Row` | `Gauss-Seidel iteration` | `spectral radius cos(pi/N)**2 (twice as fast as Jacobi for consistently ordered matrices: rho_GS = rho_J**2)` |
| 865 | `7cb8870a` | `Row` | `SOR with optimal parameter` | `omega_opt = 2/(1 + sin(pi/N)) = 2/(1 + sqrt(1 - rho_J**2)) and rho_SOR = omega_opt - 1 (Young)` |
| 866 | `5924268c` | `Row` | `Richardson iteration x_(k+1) = x_k + omega*(b - A*x_k)` | `optimal omega = 2/(lambda_max + lambda_min), rate (kappa - 1)/(kappa + 1) with kappa the condition number of the symmetric positive definite A` |
| 867 | `b57be8c4` | `Row` | `Chebyshev semi-iteration` | `the three-term recurrence of the shifted Chebyshev polynomial gives the rate (sqrt(kappa) - 1)/(sqrt(kappa) + 1) per step` |
| 868 | `9834958d` | `Row` | `conjugate gradient` | `the residual polynomials satisfy a three-term recurrence (Lanczos) and the A-norm error obeys 2*((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k` |
| 869 | `70a657e0` | `Row` | `PageRank power iteration` | `the Google matrix alpha*P + (1 - alpha)*(1/n)*E has second eigenvalue of modulus at most alpha, so the error contracts at rate alpha per step (alpha = 0.85 in practice)` |
| 870 | `a426e8ab` | `Row` | `power method` | `the error decays like (abs(lambda_2)/abs(lambda_1))**k` |


#### P19.C03 Further method constants and amplification factors  (leaves 871..889, 19 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Linear multistep and Runge-Kutta data** | |
| 871 | `52841fad` | `Row` | `AB5` | `b = (1901, -2774, 2616, -1274, 251)/720, C_6 = 95/288, real stability interval (-0.164, 0)` |
| 872 | `4f841af4` | `Row` | `AB6` | `b = (4277, -7923, 9982, -7298, 2877, -475)/1440, C_7 = 19087/60480, real interval about (-0.088, 0)` |
| 873 | `4263b2d2` | `Row` | `AM5` | `b = (251, 646, -264, 106, -19)/720 (four-step), C_6 = -3/160, real interval about (-1.84, 0)` |
| 874 | `4163b13f` | `Row` | `AM6` | `b = (475, 1427, -798, 482, -173, 27)/1440 (five-step), C_7 = -863/60480, real interval about (-1.19, 0)` |
| 875 | `891c4afa` | `Row` | `Dormand-Prince 5(4)` | `stability function R(z) = 1 + z + z**2/2 + z**3/6 + z**4/24 + z**5/120 + z**6/600, real stability limit 3.3066` |
| 876 | `b5753a1d` | `Row` | `SDIRK2 with gamma = 1 - 1/sqrt(2)` | `R(z) = (1 + (1 - 2*gamma)*z)/(1 - gamma*z)**2, order 2, A-stable and L-stable (R(infinity) = 0)` |
| 877 | `3402c1c5` | `Row` | `Lobatto IIIC two-stage` | `R(z) = 1/(1 - z + z**2/2), order 2, L-stable` |
| 878 | `deeb07d6` | `Row` | `Lobatto IIIA and IIIB` | `stability function is the (s-1,s-1) Pade approximant (A-stable, not L-stable); the s = 3 methods have order 4` |
| | | | **Newmark family for the undamped oscillator (h = step, omega = frequency)** | |
| 879 | `4c693c90` | `Row` | `average acceleration (beta = 1/4, gamma = 1/2)` | `unconditionally stable and non-dissipative: the two principal eigenvalues have modulus 1 for every h*omega` |
| 880 | `e45b6746` | `Row` | `linear acceleration (beta = 1/6, gamma = 1/2)` | `conditionally stable: h*omega <= 2*sqrt(3) = 3.4641` |
| 881 | `e6d98b0d` | `Row` | `central difference (beta = 0, gamma = 1/2)` | `conditionally stable: h*omega <= 2 (the Stoermer-Verlet recurrence)` |
| | | | **von Neumann amplification factors (theta = wavenumber times grid spacing)** | |
| 882 | `60968dea` | `Row` | `advection, Courant number c = a*dt/dx: upwind` | `G = 1 - c*(1 - e**(-i*theta)), stable iff 0 <= c <= 1` |
| 883 | `b4193397` | `Row` | `advection: Lax-Friedrichs` | `G = cos(theta) - i*c*sin(theta), stable iff abs(c) <= 1` |
| 884 | `d05c6b9f` | `Row` | `advection: Lax-Wendroff` | `G = 1 - i*c*sin(theta) - c**2*(1 - cos(theta)), stable iff abs(c) <= 1` |
| 885 | `6c313423` | `Row` | `advection: forward-time centred-space` | `G = 1 - i*c*sin(theta), abs(G) > 1 for every c != 0 (unconditionally unstable)` |
| 886 | `ff84849a` | `Row` | `advection: leapfrog` | `G**2 - 2*i*c*sin(theta)*G - 1 = 0, abs(G) = 1 for abs(c) <= 1 (neutral)` |
| 887 | `fe8d9b14` | `Row` | `diffusion, r = D*dt/dx**2: FTCS` | `G = 1 - 4*r*sin(theta/2)**2, stable iff r <= 1/2` |
| 888 | `dc2961cc` | `Row` | `diffusion: backward time-centred space` | `G = 1/(1 + 4*r*sin(theta/2)**2), unconditionally stable and damping` |
| 889 | `61870e4f` | `Row` | `diffusion: Crank-Nicolson` | `G = (1 - 2*r*sin(theta/2)**2)/(1 + 2*r*sin(theta/2)**2), unconditionally stable, G -> -1 as r -> infinity` |


#### P19.C04 Difference equations that define special functions  (leaves 890..899, 10 leaves)

| ord | key | kind | expression | Defining difference equation |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 890 | `5f370e5e` | `Row` | `Gamma function` | `Gamma(x + 1) = x*Gamma(x), Gamma(1) = 1; the unique logarithmically convex solution on x > 0 (Bohr-Mollerup), and the unique solution bounded on the strip 1 <= Re(x) <= 2 (Wielandt); Gamma(n + 1/2) = (2*n)!*sqrt(pi)/(4**n*n!)` |
| 891 | `6a392817` | `Row` | `digamma function` | `psi(x + 1) - psi(x) = 1/x, so psi(n) = -gamma + H_(n-1) with the harmonic numbers H and gamma = 0.5772156649` |
| 892 | `a65ec948` | `Row` | `Hurwitz zeta function` | `zeta(s,x) - zeta(s,x + 1) = x**(-s)` |
| 893 | `14e21d5a` | `Row` | `Bernoulli polynomials` | `B_n(x + 1) - B_n(x) = n*x**(n-1) with the integral normalisation; hence sum_(k=0..m-1) k**p = (B_(p+1)(m) - B_(p+1)(0))/(p + 1) (Faulhaber)` |
| 894 | `eda2ac7d` | `Row` | `Euler polynomials` | `E_n(x + 1) + E_n(x) = 2*x**n` |
| 895 | `2a467cc8` | `Row` | `Barnes G-function` | `G(x + 1) = Gamma(x)*G(x), G(1) = 1` |
| 896 | `f9b75330` | `Row` | `harmonic numbers` | `H_n - H_(n-1) = 1/n, H_0 = 0` |
| 897 | `8c59398d` | `Row` | `fractional-order check` | `Gruenwald weights of order 1/2 are 1, -1/2, -1/8, -1/16, -5/128, -7/256; of order 1: 1, -1, 0, ...; of order 2: 1, -2, 1, 0, ...; of order -1: all ones; of order -2: 1, 2, 3, 4, ...` |
| 898 | `edc2f7d4` | `Row` | `Abel summation equation inverse` | `sum_(j=0..n) binomial(n - j + nu - 1, n - j)*x_j = f_n is solved by x_n = sum_(k=0..min(nu,n)) (-1)**k*binomial(nu,k)*f_(n-k) for integer nu >= 1 (the fractional sum is inverted by the fractional difference)` |
| 899 | `8afbcc5c` | `Row` | `scalar Stein equation` | `p - a**2*p = q has the solution p = q/(1 - a**2) for abs(a) < 1, the scalar discrete Lyapunov equation` |


### Part P20 — SLOW CONVERGENCE, UNSTABLE RECURRENCES, CHAINS, CYCLOTOMIC PERIODS AND WORKED STABILITY CASES  (leaves 900..939)


#### P20.C01 Parabolic fixed points and slow asymptotics  (leaves 900..907, 8 leaves)

| ord | key | kind | expression | Asymptotics of the orbit (x_0 > 0 small) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 900 | `bba1c049` | `Row` | `general rule x_(n+1) = x_n - a*x_n**(p+1) + o(x_n**(p+1)), a > 0, p >= 1` | `x_n ~ (a*p*n)**(-1/p) (the discrete analogue of the Leau-Fatou petal asymptotics)` |
| 901 | `e57207d2` | `Row` | `x_(n+1) = x_n/(1 + x_n)` | `exactly x_n = x_0/(1 + n*x_0), so n*x_n -> 1` |
| 902 | `5e7172f3` | `Row` | `x_(n+1) = x_n*e**(-x_n)` | `x_n ~ 1/n` |
| 903 | `01c1c51e` | `Row` | `x_(n+1) = ln(1 + x_n)` | `x_n ~ 2/n` |
| 904 | `fa03b65e` | `Row` | `x_(n+1) = sin(x_n)` | `x_n ~ sqrt(3/n)` |
| 905 | `efc04daa` | `Row` | `x_(n+1) = x_n - x_n**3` | `x_n ~ 1/sqrt(2*n)` |
| 906 | `25dd51f7` | `Row` | `x_(n+1) = x_n + c*x_n**(-k), c > 0, k > 0` | `x_n ~ ((k+1)*c*n)**(1/(k+1)); for k = 1, c = 1 this is x_n ~ sqrt(2*n)` |
| 907 | `4b86c04a` | `Row` | `x_(n+1) = x_n + e**(-x_n)` | `x_n ~ ln(n)` |


#### P20.C02 Unstable recurrences in floating point (forward direction fails)  (leaves 908..911, 4 leaves)

| ord | key | kind | expression | Behaviour in double precision |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 908 | `ee945214` | `Row` | `y_n = integral(0..1) x**n*e**(x - 1) dx via y_n = 1 - n*y_(n-1), y_0 = 1 - 1/e` | `the error is multiplied by n! (factor n at each step); the computed y_15 is 0.05903 against the true 0.05902, the computed y_18 is negative (-0.0295 instead of 0.0501) and y_20 = -30.2; the backward form y_(n-1) = (1 - y_n)/n is stable` |
| 909 | `fb45c54d` | `Row` | `x_n = 3**(-n) via x_(n+1) = (10/3)*x_n - x_(n-1)` | `roots 3 and 1/3: the relative error grows like 9**n (3e-8 at n = 10, 105 at n = 20)` |
| 910 | `d0e4d10d` | `Row` | `x_n = phi**(-n) via x_(n+1) = x_(n-1) - x_n` | `roots 1/phi (wanted) and -phi: the relative error grows like phi**(2*n) (4e-13 at n = 10, 1e-4 at n = 30, 1.3 at n = 40)` |
| 911 | `981209dd` | `Row` | `general principle` | `a recurrence solution that is minimal (decaying faster than another solution) must be computed in the direction in which it is dominant: backward in n; forward computation amplifies rounding error by the ratio of the dominant to the minimal solution` |


#### P20.C03 Markov chain and random walk recurrences  (leaves 912..916, 5 leaves)

| ord | key | kind | expression | Exact facts |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 912 | `08d9cdb2` | `Row` | `Ehrenfest urn with N balls` | `transition matrix on 0..N has eigenvalues 1 - 2*k/N, k = 0..N, with Krawtchouk eigenfunctions; relaxation rate 2/N per step` |
| 913 | `dd75b0c1` | `Row` | `symmetric random walk on the cycle Z_N (probability 1/2 each way)` | `eigenvalues cos(2*pi*k/N), k = 0..N-1 (periodic for N even: eigenvalue -1)` |
| 914 | `4b726ac1` | `Row` | `symmetric walk on the path with reflecting ends` | `eigenvalues cos(k*pi/N), k = 0..N` |
| 915 | `3d68129f` | `Row` | `coupon collector with N coupons` | `expected time E_k to finish from k missing satisfies E_k = 1 + (k/N)*E_k + ((N-k)/N)*E_(k-1), giving E = N*H_N (harmonic number)` |
| 916 | `4a6afc5b` | `Row` | `transient chain with substochastic matrix Q` | `expected visits N = (I - Q)**(-1) = sum_(k>=0) Q**k, a Neumann-series solution of the first-order system` |


#### P20.C04 Cyclotomic factorisation and periods  (leaves 917..924, 8 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 917 | `0a0994ab` | `Row` | `number of factors` | `for gcd(n,q) = 1, x**n - 1 factors over GF(q) into sum_(d divides n) phi(d)/ord_d(q) irreducible polynomials, those of the cyclotomic factor Phi_d having degree ord_d(q)` |
| 918 | `5aa05f70` | `Row` | `periods of linear recurrences` | `a sequence whose characteristic polynomial divides x**n - 1 has period dividing n (gcd(n,q) = 1)` |
| 919 | `9e48c6d3` | `Row` | `GF(2), n = 7` | `x**7 - 1 = (x + 1)*(x**3 + x + 1)*(x**3 + x**2 + 1)` |
| 920 | `ac48dcdd` | `Row` | `GF(2), n = 9` | `x**9 - 1 = (x + 1)*(x**2 + x + 1)*(x**6 + x**3 + 1)` |
| 921 | `0ea02050` | `Row` | `GF(2), n = 15` | `x**15 - 1 = (x + 1)*(x**2 + x + 1)*(x**4 + x + 1)*(x**4 + x**3 + 1)*(x**4 + x**3 + x**2 + x + 1) (degrees 1, 2, 4, 4, 4)` |
| 922 | `a298ba87` | `Row` | `GF(2), n = 21` | `six irreducible factors of degrees 1, 2, 3, 3, 6, 6` |
| 923 | `a69aff6a` | `Row` | `GF(2), n = 31` | `seven irreducible factors: x + 1 and six of degree 5 (all primitive, since 31 is a Mersenne prime)` |
| 924 | `762afc3b` | `Row` | `GF(3), n = 8` | `x**8 - 1 = (x - 1)*(x + 1)*(x**2 + 1)*(x**2 + x + 2)*(x**2 + 2*x + 2)` |


#### P20.C05 Worked stability cases (monic polynomial, spectral radius computed from the roots)  (leaves 925..933, 9 leaves)

| ord | key | kind | expression | Schur stable? and spectral radius |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 925 | `7860eba6` | `Row` | `z**2 - 1.5*z + 0.7` | `stable, rho = sqrt(0.7) = 0.8367 (complex pair)` |
| 926 | `513c28fa` | `Row` | `z**2 - z + 1` | `marginal, rho = 1 (roots e**(+-i*pi/3), not asymptotically stable)` |
| 927 | `70c3bbd2` | `Row` | `z**2 - 2.1*z + 1.1` | `unstable, roots 1 and 1.1` |
| 928 | `2e6a2039` | `Row` | `z**3 - 0.9*z**2 + 0.4*z - 0.1` | `stable, rho = 0.5 (roots 0.5 and 0.2 +- 0.4i)` |
| 929 | `8deee234` | `Row` | `z**3 - 1.2*z**2 + 0.5*z - 0.1` | `stable, rho = 0.6817` |
| 930 | `f2337e30` | `Row` | `z**4 + 0.5*z**3 + 0.5` | `stable, rho = 0.9324` |
| 931 | `08cd817f` | `Row` | `z**4 - 1.8*z**3 + 1.2*z**2 - 0.3*z + 0.04` | `stable, rho = 0.8207` |
| 932 | `f01c8eb1` | `Row` | `z**4 - 0.3` | `stable, rho = 0.3**(1/4) = 0.7401` |
| 933 | `68617f8b` | `Row` | `z**4 - 2.5*z**3 + 2.4*z**2 - 0.9*z + 0.1` | `unstable, rho = 1.0284` |


#### P20.C06 Further particular solutions with polynomial forcing  (leaves 934..939, 6 leaves)

| ord | key | kind | expression | Particular solution |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 934 | `8fb3d968` | `Row` | `x_(n+1) = a*x_n + c*n**2, a != 1` | `alpha*n**2 + beta*n + gamma with alpha = c/(1-a), beta = -2*alpha/(1-a), gamma = -(alpha + beta)/(1-a)` |
| 935 | `497e843b` | `Row` | `x_(n+1) = x_n + c*n**2` | `c*(n-1)*n*(2*n-1)/6` |
| 936 | `f6120aa3` | `Row` | `x_(n+2) + p*x_(n+1) + q*x_n = n**2 with s = 1 + p + q != 0` | `alpha*n**2 + beta*n + gamma with alpha = 1/s, beta = -2*(2 + p)/s**2, gamma = -(4*alpha + 2*beta + p*(alpha + beta))/s` |
| 937 | `b3a6e9ab` | `Row` | `effective annual rate and doubling time` | `(1 + r/m)**m - 1 for nominal r compounded m times, tending to e**r - 1 as m -> infinity; doubling time ln 2/ln(1 + r), about 72 divided by the percentage rate near 8 percent` |
| 938 | `aa0325f5` | `Row` | `amortisation split` | `with payment P, balance B_(k-1) and rate r the interest in payment k is r*B_(k-1) and the principal repaid is (P - r*L)*(1 + r)**(k-1)` |
| 939 | `4ab8f4d4` | `Row` | `growing annuity` | `present value of n payments P, P*(1+g), ... at rate r != g is (P/(r - g))*(1 - ((1+g)/(1+r))**n); growing perpetuity P/(r - g) for g < r` |


### Part P21 — EXACT ITERATIONS, Z-DOMAIN FORM, FIBONACCI IDENTITIES AND SEQUENCE TABLES  (leaves 940..988)


#### P21.C01 Exactly solvable iterations and classical fixed-point iterations  (leaves 940..950, 11 leaves)

| ord | key | kind | expression | Exact solution or limit |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 940 | `121e926c` | `Row` | `x_(n+1) = 2*x_n/(1 - x_n**2)` | `x_n = tan(2**n*theta) when x_0 = tan(theta) (chaotic: conjugate to the doubling map)` |
| 941 | `27bcb841` | `Row` | `x_(n+1) = (x_n**2 - 1)/(2*x_n)` | `x_n = cot(2**n*theta) when x_0 = cot(theta) (the Cauchy-type chaotic map)` |
| 942 | `6b529c77` | `Row` | `x_(n+1) = (x_n**2 + 1)/(2*x_n)` | `x_n = coth(2**n*t) when x_0 = coth(t) > 1; converges to 1 quadratically (Newton for x**2 = 1)` |
| 943 | `4c685e2a` | `Row` | `x_(n+1) = x_n*(2 - x_n)` | `1 - x_n = (1 - x_0)**(2**n) (Newton for the reciprocal of 1)` |
| 944 | `9dbb449b` | `Row` | `x_(n+1) = sqrt(2 + x_n), x_0 = 0` | `x_n = 2*cos(pi/2**(n+1)) (Viete's nested radical), limit 2` |
| 945 | `48307c53` | `Row` | `x_(n+1) = sqrt(a + x_n), a > 0` | `converges for every x_0 >= 0 to (1 + sqrt(1 + 4*a))/2` |
| 946 | `8e2fb427` | `Row` | `power tower x_(n+1) = a**(x_n)` | `converges iff e**(-e) <= a <= e**(1/e) = 1.4446678610; for a = sqrt(2) the limit is 2 and for a = e**(1/e) the limit is e` |
| 947 | `f647beb5` | `Row` | `Dottie iteration x_(n+1) = cos(x_n)` | `converges for every real x_0 to 0.7390851332 with multiplier -sin(0.7390851332) = -0.6736 (alternating, linear convergence)` |
| 948 | `972aa3a1` | `Row` | `Lozi map fixed points (a = 1.7, b = 0.5)` | `x = 1/(1 + a - b) = 0.4545 (for x > 0) with multipliers 0.2557 and -1.9557 (saddle), and x = 1/(1 - a - b) = -0.8333 (for x < 0) with multipliers 1.9557 and -0.2557 (saddle)` |
| 949 | `9a51339e` | `Row` | `beta map T(x) = phi*x mod 1 (phi = golden mean)` | `invariant density phi**3/(phi**2 + 1) = 1.1708 on [0, 1/phi) and phi**2/(phi**2 + 1) = 0.7236 on [1/phi, 1] (Parry density), entropy and Lyapunov exponent ln(phi)` |
| 950 | `2fbfa2a6` | `Row` | `Pomeau-Manneville map x -> x + x**(1+z) mod 1` | `has a finite absolutely continuous invariant measure for z < 1 and an infinite one for z >= 1 (the neutral fixed point 0 attracts almost all time)` |


#### P21.C02 Z-domain form of difference equations (pointers to the Z-transform catalogs)  (leaves 951..959, 9 leaves)

| ord | key | kind | expression | Formula |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 951 | `a75af0e4` | `Row` | `unilateral transform of a shifted sequence` | `Z_+{x_(n+k)}(z) = z**k*X(z) - sum_(m=0..k-1) x_m*z**(k-m)` |
| 952 | `b55b5b18` | `Row` | `transformed recurrence` | `for x_(n+k) + c_(k-1)*x_(n+k-1) + ... + c_0*x_n = f_n: p(z)*X(z) = F(z) + sum_(j=1..k) c_j*sum_(m=0..j-1) x_m*z**(j-m) (c_k = 1), so the poles of X are the characteristic roots` |
| 953 | `76df9ca3` | `Row` | `Fibonacci example` | `X(z) = z/(z**2 - z - 1) for x_0 = 0, x_1 = 1, with Laurent expansion z**(-1) + z**(-2) + 2*z**(-3) + 3*z**(-4) + 5*z**(-5) + ...` |
| 954 | `91a903fa` | `Row` | `transfer function` | `with zero initial values Y(z) = F(z)/p(z), so H(z) = 1/p(z) and the impulse response is G_(n-1) (the shifted impulse response of the first part); Z{G_n} = z/p(z)` |
| 955 | `154211dc` | `Row` | `final value theorem` | `if all poles of (z - 1)*X(z) lie inside the unit disc, lim_(n->inf) x_n = lim_(z->1) (z - 1)*X(z); example x_(n+1) = x_n/2 + 1 has limit 2` |
| 956 | `eee78750` | `Row` | `initial value theorem` | `x_0 = lim_(z->inf) X(z) for the unilateral transform` |
| 957 | `954937f3` | `Row` | `DC gain` | `for a stable recurrence driven by a constant f the steady state is f/p(1)` |
| 958 | `8eab990a` | `Row` | `frequency response` | `H(e**(i*omega)) = 1/p(e**(i*omega)); for the resonator z**2 - 2*r*cos(theta)*z + r**2 the peak magnitude near omega = theta is about 1/((1 - r)*sin(theta)*2) for r near 1` |
| 959 | `a7355f56` | `Row` | `generating-function form` | `sum_(n>=0) x_n*t**n = N(t)/q(t) with q(t) = t**k*p(1/t); the radius of convergence is 1/rho for the largest root modulus rho` |


#### P21.C03 More Jury table rows (explicit definitions for degrees 4 and 5, a_0 = 1 monic)  (leaves 960..963, 4 leaves)

| ord | key | kind | expression | Formula |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 960 | `f5525422` | `Row` | `degree 4: row c` | `c_0 = b_0**2 - b_3**2, c_1 = b_0*b_1 - b_3*b_2, c_2 = b_0*b_2 - b_3*b_1; the last condition is abs(c_0) > abs(c_2)` |
| 961 | `b1282d2f` | `Row` | `degree 5: row c` | `c_k = b_0*b_k - b_4*b_(4-k) for k = 0..3: c_0 = b_0**2 - b_4**2, c_1 = b_0*b_1 - b_4*b_3, c_2 = b_0*b_2 - b_4*b_2, c_3 = b_0*b_3 - b_4*b_1` |
| 962 | `ae282876` | `Row` | `degree 5: row d` | `d_0 = c_0**2 - c_3**2, d_1 = c_0*c_1 - c_3*c_2, d_2 = c_0*c_2 - c_3*c_1; the last condition is abs(d_0) > abs(d_2)` |
| 963 | `5829c820` | `Row` | `size of the Jury table` | `2*n - 3 rows for a polynomial of degree n >= 2 (n = 4: five rows, n = 5: seven rows)` |


#### P21.C04 More Fibonacci and Lucas identities and sums  (leaves 964..977, 14 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 964 | `af9ea96f` | `Row` | `squares` | `F_(n+1)**2 - F_(n-1)**2 = F_(2n)` |
| 965 | `58373a4a` | `Row` | `sum of two indices` | `F_(n+m) + (-1)**m*F_(n-m) = F_n*L_m` |
| 966 | `4ed2b7f6` | `Row` | `Lucas product` | `L_m*L_n = L_(m+n) + (-1)**n*L_(m-n)` |
| 967 | `4b79d99d` | `Row` | `Lucas Cassini` | `L_(n+1)*L_(n-1) - L_n**2 = 5*(-1)**(n+1)` |
| 968 | `b8365a5d` | `Row` | `Lucas doubling` | `L_(2n) = L_n**2 - 2*(-1)**n = 5*F_n**2 + 2*(-1)**n` |
| 969 | `bf373e2e` | `Row` | `tripling` | `F_(3n) = F_(n+1)**3 + F_n**3 - F_(n-1)**3` |
| 970 | `150f998b` | `Row` | `weighted sum` | `sum_(k=1..n) k*F_k = n*F_(n+2) - F_(n+3) + 2` |
| 971 | `99abb4d8` | `Row` | `binomial transform` | `sum_(k=0..n) binomial(n,k)*F_k = F_(2n) and sum_(k=0..n) binomial(n,k)*L_k = L_(2n)` |
| 972 | `ca828535` | `Row` | `products of consecutive terms` | `sum_(k=1..n) F_k*F_(k+1) = F_(n+1)**2 - (1 + (-1)**n)/2` |
| 973 | `6c2a0119` | `Row` | `generating function` | `sum_(n>=0) F_n*x**n = x/(1 - x - x**2) for abs(x) < 1/phi = 0.618` |
| 974 | `11752aad` | `Row` | `Millin series` | `sum_(k>=0) 1/F_(2**k) = (7 - sqrt(5))/2 (with F_1 = 1 counted once for k = 0 and F_2 = 1 for k = 1)` |
| 975 | `0f1bd1f7` | `Row` | `reciprocal Fibonacci constant` | `sum_(k>=1) 1/F_k = 3.3598856662 (irrational, Andre-Jeannin)` |
| 976 | `7c9bd4f9` | `Row` | `geometric sum` | `sum_(k>=1) F_k/2**k = 2` |
| 977 | `dda165f4` | `Row` | `telescoping` | `sum_(n>=1) 1/(F_n*F_(n+2)) = 1` |


#### P21.C05 First terms of named sequences (starting at index 0 unless noted)  (leaves 978..988, 11 leaves)

| ord | key | kind | expression | Terms |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 978 | `7feae30a` | `Row` | `Fibonacci F_n` | `0, 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233` |
| 979 | `b8dbd52c` | `Row` | `Lucas L_n` | `2, 1, 3, 4, 7, 11, 18, 29, 47, 76, 123, 199` |
| 980 | `2575d5a3` | `Row` | `Pell P_n` | `0, 1, 2, 5, 12, 29, 70, 169, 408, 985, 2378` |
| 981 | `76073933` | `Row` | `Jacobsthal J_n` | `0, 1, 1, 3, 5, 11, 21, 43, 85, 171, 341` |
| 982 | `4fa4f42a` | `Row` | `Tribonacci T_n` | `0, 0, 1, 1, 2, 4, 7, 13, 24, 44, 81, 149` |
| 983 | `ea1cd833` | `Row` | `Padovan (p_0 = p_1 = p_2 = 1)` | `1, 1, 1, 2, 2, 3, 4, 5, 7, 9, 12, 16, 21, 28` |
| 984 | `78911fcd` | `Row` | `Perrin` | `3, 0, 2, 3, 2, 5, 5, 7, 10, 12, 17, 22, 29` |
| 985 | `52b2f642` | `Row` | `Narayana cows (c_0 = c_1 = c_2 = 1)` | `1, 1, 1, 2, 3, 4, 6, 9, 13, 19, 28, 41` |
| 986 | `0673b38f` | `Row` | `Chebyshev T_n(x), n = 0..6` | `1; x; 2*x**2 - 1; 4*x**3 - 3*x; 8*x**4 - 8*x**2 + 1; 16*x**5 - 20*x**3 + 5*x; 32*x**6 - 48*x**4 + 18*x**2 - 1` |
| 987 | `67026779` | `Row` | `Chebyshev U_n(x), n = 0..5` | `1; 2*x; 4*x**2 - 1; 8*x**3 - 4*x; 16*x**4 - 12*x**2 + 1; 32*x**5 - 32*x**3 + 6*x` |
| 988 | `bb298dd2` | `Row` | `Fibonacci polynomials F_n(x), n = 1..6` | `1; x; x**2 + 1; x**3 + 2*x; x**4 + 3*x**2 + 1; x**5 + 4*x**3 + 3*x` |


### Part P22 — FOUNDATIONS: EXISTENCE, CONTINUITY, EQUIVALENT FORMS, RATIO RECURRENCES AND VALUE TABLES  (leaves 989..1033)


#### P22.C01 Foundations of difference equations  (leaves 989..1003, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 989 | `866c28af` | `Rule` | `Existence and uniqueness of solutions` | `x_(n+1) = f(n,x_n) with x_0 given has exactly one solution for n >= 0 for any function f (no Lipschitz condition is needed, unlike ODEs); the solution exists for negative n iff f(n,.) is invertible (onto) at each step` |
| 990 | `88f24050` | `Rule` | `Implicit difference equations` | `F(n,x_n,x_(n+1)) = 0 defines x_(n+1) locally as a function of x_n when the partial derivative with respect to x_(n+1) is nonzero (implicit function theorem); where it vanishes the equation can branch (several next values)` |
| 991 | `103eb003` | `Rule` | `Continuous dependence` | `if f(n,.) is Lipschitz with constant L_n then abs(x_n - y_n) <= (prod_(k<n) L_k)*abs(x_0 - y_0) for two solutions, so the dependence on the initial value is continuous for every finite horizon but is exponentially sensitive when the product grows (chaos)` |
| 992 | `a52c59cb` | `Rule` | `Order of an equation` | `the order is the difference between the largest and smallest shift appearing (x_(n+k) and x_n gives order k); a k-th order equation x_(n+k) = F(n,x_n,...,x_(n+k-1)) is equivalent to the first-order system for X_n = (x_n,...,x_(n+k-1)) in R**k` |
| 993 | `6f1cef07` | `Rule` | `Superposition` | `the solutions of a linear homogeneous equation form a vector space of dimension k and the solutions of the inhomogeneous equation form an affine space; this fails for nonlinear equations` |
| 994 | `47f3c0ae` | `Rule` | `Cyclic vector reduction` | `a first-order system X_(n+1) = A*X_n in R**k with an observed scalar y_n = c**T*X_n satisfies the scalar recurrence given by the characteristic polynomial of A (Cayley-Hamilton), of order at most k (equal to k when (c,A) is observable)` |
| 995 | `7f8335c2` | `Rule` | `Periodic orbits as fixed points` | `a point of exact period p of x_(n+1) = f(x_n) is a fixed point of the p-th iterate f**p and not of f**k for k < p; the orbit has p points sharing one multiplier` |
| 996 | `983d381d` | `Rule` | `Intermediate value fixed point` | `a continuous f mapping a compact interval [a,b] into itself has a fixed point (apply the intermediate value theorem to f(x) - x); this is Brouwer's theorem in dimension one` |
| 997 | `fc60ace1` | `Rule` | `Monotone iteration` | `if f is continuous and nondecreasing then every orbit is monotone, and bounded orbits converge to a fixed point; if f is nonincreasing then the odd and even subsequences are monotone and orbits converge to a fixed point or a 2-cycle` |
| 998 | `3a187a53` | `Rule` | `Cobweb diagram rules` | `for increasing f the staircase between the graph of f and the diagonal is monotone; for decreasing f it is a spiral; a fixed point is attracting iff the staircase moves toward it (abs(f') < 1)` |
| 999 | `1e294bbd` | `Rule` | `Limit sets` | `the omega-limit set of a bounded orbit of a continuous map is nonempty, compact and invariant (f maps it onto itself), and the orbit approaches it` |
| 1000 | `67d41f05` | `Rule` | `Equilibrium versus fixed point` | `for the autonomous equation x_(n+1) = f(x_n) equilibria are the fixed points of f; for a non-autonomous equation x_(n+1) = f(n,x_n) equilibria are the constant solutions with f(n,x*) = x* for every n` |
| 1001 | `78472673` | `Rule` | `Spectral mapping for linear maps: the eigenvalues of A**k are lambda**k and those of p(A) are p(lambda); the matrix A**n` | `0 iff the spectral radius is less than one, whatever the transient growth` |
| 1002 | `8f6b0849` | `Rule` | `Nilpotent part` | `the Jordan blocks of the eigenvalue 0 make A**n vanish for n >= the size of the largest such block, so the recurrence has solutions that are zero after a finite time (deadbeat modes)` |
| 1003 | `c9e87de9` | `Rule` | `Invariant subspaces and decoupling` | `if A = P*diag(B_1,...,B_m)*P**(-1) the system splits into independent subsystems whose solutions are A**n = P*diag(B_1**n,...,B_m**n)*P**(-1)` |


#### P22.C02 Ratio recurrences (hypergeometric terms) of probability distributions  (leaves 1004..1010, 7 leaves)

| ord | key | kind | expression | Recurrence of the probability mass function |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1004 | `e9679b01` | `Row` | `Poisson(mu)` | `p_(k+1) = mu/(k + 1)*p_k, p_0 = e**(-mu)` |
| 1005 | `69fda639` | `Row` | `binomial(n,p)` | `p_(k+1) = ((n - k)*p)/((k + 1)*(1 - p))*p_k, p_0 = (1 - p)**n` |
| 1006 | `4646c49f` | `Row` | `geometric (success probability p)` | `p_(k+1) = (1 - p)*p_k, p_0 = p` |
| 1007 | `24612554` | `Row` | `negative binomial NB(r,p) (failures before r successes)` | `p_(k+1) = ((k + r)*(1 - p))/(k + 1)*p_k, p_0 = p**r` |
| 1008 | `cec776ea` | `Row` | `hypergeometric (N, K, n)` | `p_(k+1) = ((K - k)*(n - k))/((k + 1)*(N - K - n + k + 1))*p_k` |
| 1009 | `7a6fc050` | `Row` | `logarithmic series (parameter q)` | `p_(k+1) = (k*q)/(k + 1)*p_k` |
| 1010 | `538de00d` | `Row` | `Panjer class (a, b)` | `p_(k+1) = (a + b/(k+1))*p_k covers Poisson (a = 0), binomial (a < 0) and negative binomial (0 < a < 1)` |


#### P22.C03 Values of classical polynomial families at special points  (leaves 1011..1015, 5 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1011 | `1ee92765` | `Row` | `Legendre` | `P_n(1) = 1 and P_n(-1) = (-1)**n` |
| 1012 | `37bc940c` | `Row` | `Chebyshev` | `T_n(1) = 1, T_n(-1) = (-1)**n, T_n(0) = cos(n*pi/2), U_n(1) = n + 1` |
| 1013 | `9939c715` | `Row` | `Hermite (physicists)` | `H_(2m)(0) = (-1)**m*(2m)!/m! and H_(2m+1)(0) = 0` |
| 1014 | `436a59a8` | `Row` | `Laguerre` | `L_n**(alpha)(0) = binomial(n + alpha, n)` |
| 1015 | `a4f167e4` | `Row` | `Gegenbauer` | `C_n**(lambda)(1) = (2*lambda)_n/n! (Pochhammer symbol)` |


#### P22.C04 First terms of further sequences (index starting at 0 unless noted)  (leaves 1016..1023, 8 leaves)

| ord | key | kind | expression | Terms |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1016 | `9faffb3d` | `Row` | `Catalan` | `1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862` |
| 1017 | `fe21ec7f` | `Row` | `Motzkin` | `1, 1, 2, 4, 9, 21, 51, 127, 323, 835` |
| 1018 | `08476cfa` | `Row` | `central Delannoy` | `1, 3, 13, 63, 321, 1683, 8989` |
| 1019 | `239bcecf` | `Row` | `large Schroeder` | `1, 2, 6, 22, 90, 394, 1806` |
| 1020 | `e94dad58` | `Row` | `Bell` | `1, 1, 2, 5, 15, 52, 203, 877, 4140` |
| 1021 | `35b9169d` | `Row` | `derangements (subfactorials)` | `1, 0, 1, 2, 9, 44, 265, 1854, 14833` |
| 1022 | `ed3e26e5` | `Row` | `involutions` | `1, 1, 2, 4, 10, 26, 76, 232, 764` |
| 1023 | `daa8bcbf` | `Row` | `central binomial` | `1, 2, 6, 20, 70, 252, 924, 3432` |


#### P22.C05 Special cases of the Lucas sequences U_n(P,Q) and V_n(P,Q)  (leaves 1024..1033, 10 leaves)

| ord | key | kind | expression | U_n and V_n |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1024 | `0b95901f` | `Row` | `(1,-1)` | `U_n = Fibonacci numbers 0, 1, 1, 2, 3, 5, 8; V_n = Lucas numbers 2, 1, 3, 4, 7, 11` |
| 1025 | `58931dea` | `Row` | `(2,-1)` | `U_n = Pell numbers 0, 1, 2, 5, 12, 29; V_n = Pell-Lucas numbers 2, 2, 6, 14, 34, 82` |
| 1026 | `8b9d1564` | `Row` | `(1,-2)` | `U_n = Jacobsthal numbers (2**n - (-1)**n)/3 = 0, 1, 1, 3, 5, 11; V_n = 2**n + (-1)**n = 2, 1, 5, 7, 17` |
| 1027 | `b4482dcd` | `Row` | `(3,2)` | `U_n = 2**n - 1 = 0, 1, 3, 7, 15, 31; V_n = 2**n + 1 = 2, 3, 5, 9, 17` |
| 1028 | `1653c247` | `Row` | `(4,3)` | `U_n = (3**n - 1)/2 = 0, 1, 4, 13, 40, 121; V_n = 3**n + 1` |
| 1029 | `8c45b03e` | `Row` | `(3,1)` | `U_n = F_(2n) = 0, 1, 3, 8, 21, 55; V_n = L_(2n) = 2, 3, 7, 18, 47` |
| 1030 | `a19773f1` | `Row` | `(2,1) (D = 0)` | `U_n = n; V_n = 2 for all n` |
| 1031 | `75161276` | `Row` | `(1,1) (D = -3)` | `U_n = 0, 1, 1, 0, -1, -1, 0, ... periodic with period 6; V_n = 2, 1, -1, -2, -1, 1, ...` |
| 1032 | `fbd6c6d9` | `Row` | `(2,2) (D = -4)` | `U_n = 0, 1, 2, 2, 0, -4, -8, -8, 0, 16 (imaginary part of (1 + i)**n); V_n = 2*Re((1 + i)**n)` |
| 1033 | `57b73930` | `Row` | `(0,-1)` | `U_n = 0, 1, 0, 1, 0, ...; V_n = 2, 0, 2, 0, ... (roots +-1)` |


### Part P23 — FALLBACK AND APPROXIMATION METHODS: DIFFERENCE EQUATIONS  (leaves 1034..1160)


#### P23.C01 Diagnosis: choosing a method when no catalog formula applies  (leaves 1034..1042, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1034 | `b6e81cc1` | `Rule` | `Classification flow` | `constant coefficients (C-finite) go to characteristic roots or the Bostan-Mori coefficient extraction; polynomial coefficients (P-recursive) go to Petkovsek Hyper, Abramov rational solutions, then Poincare-Perron and Birkhoff-Trjitzinsky asymptotics or exact binary splitting; nonlinear maps go to fixed-point, bifurcation and invariant-measure analysis, with validated simulation as the last resort` |
| 1035 | `fd2629a2` | `Rule` | `Is the sequence C-finite` | `run Berlekamp-Massey over a large prime field (or over Q with Fractions) on 2*L + 10 terms; a recurrence of order L that persists for at least 10 extra terms is accepted as a certificate with failure probability about L/p for a random prime p, and is confirmed exactly by checking against further terms or by a proof (Cayley-Hamilton on the companion matrix)` |
| 1036 | `f840c5ce` | `Rule` | `Is the sequence P-recursive` | `guess a recurrence with unknown polynomial coefficients of order r and degree d, which is a linear system with (r+1)*(d+1) unknowns; for the Apery numbers (r = 2, d = 3, 12 unknowns) the nullspace has dimension 2 with 12 terms and dimension 1 (the true recurrence) from 14 terms on, orders 1 with degree 3 and order 2 with degree 2 have no solution; use at least (r+1)*(d+1) + r + 2 terms to avoid spurious solutions` |
| 1037 | `81f363eb` | `Rule` | `Direction test for evaluation` | `if the wanted solution is minimal (decays relative to another solution of the same recurrence) compute it by the backward Miller or Olver method; the amplification factor of a forward sweep is the ratio of the dominant to the wanted solution, which can be estimated by running the recurrence from two different initial pairs and comparing the growth of their difference` |
| 1038 | `eefc005c` | `Rule` | `Precision law for chaotic recurrences` | `an orbit of a map with Lyapunov exponent lambda needs about n*lambda/ln(2) extra bits to remain correct for n steps; for the logistic map at r = 4 (lambda = ln 2) double precision is correct for only about 43 steps (first digit lost) and a Decimal run with p digits agrees with a 300-digit reference for about p/log10(2) - 8 steps (158 steps for p = 50, 325 for p = 100)` |
| 1039 | `8a1047c8` | `Rule` | `0-1 test for chaos` | `from a time series phi_j form p_n = sum_(j<=n) phi_j*cos(j*c) and q_n = sum_(j<=n) phi_j*sin(j*c) for a random c, then the growth rate K of the mean-square displacement of (p,q) tends to 0 for regular dynamics and to 1 for chaotic dynamics (Gottwald-Melbourne), without reconstructing the phase space` |
| 1040 | `6fc82eee` | `Rule` | `Stiffness test for recurrences from ODE solvers` | `compare h*rho(J) (rho the spectral radius of the Jacobian) with the real stability limit of the method (about 2 for forward Euler and 2.7853 for RK4); if h*rho(J) exceeds it the explicit recurrence has a growing parasitic root and an implicit or exponential method is needed` |
| 1041 | `b2628e60` | `Rule` | `Order selection for linear solvers of banded systems` | `use Thomas elimination (8n - 7 flops) for strictly diagonally dominant or symmetric positive definite tridiagonal systems, partial pivoting otherwise, and cyclic reduction only when parallel depth log2(n) matters` |
| 1042 | `104509de` | `Rule` | `Residual test` | `after computing x_n by any method, substitute into the recurrence and report the relative residual max_n abs(residual_n)/(abs(x_(n+k)) + sum abs(c_j*x_(n+j)) + abs(f_n)); a small residual certifies only backward error, the forward error is the residual times the condition number given by the impulse response norm sum abs(G_n)` |


#### P23.C02 Minimal solutions, Miller, Olver and continued fractions  (leaves 1043..1053, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1043 | `3741657d` | `Rule` | `Miller backward recurrence with start search` | `start at an index N0 above the largest wanted index, recur downward with y_(N+1) = 0, y_N = 1, normalise; repeat with N = 1.5*N0 and accept when the two results agree to the tolerance; for J_0(x)..J_m(x) with m = floor(x) + 5 and 1e-15 relative accuracy the verified minimal even start indices are 14, 24, 34, 50, 90, 150 for x = 1, 5, 10, 20, 50, 100, while the starts N - 2 give errors above 1e-15` |
| 1044 | `099ce34a` | `Rule` | `Normalisation choice for Miller` | `use a sum of positive terms (I_0 + 2*sum I_n = e**x, or the Neumann series for J_0 + 2*sum J_(2m) = 1 which has no cancellation when x is small to moderate) or a single accurately known value (J_0 or Q_0 for Legendre functions) to avoid cancellation; for large x the alternating sums lose digits and a value-based normalisation is preferred` |
| 1045 | `f3cb3692` | `Rule` | `Olver algorithm in detail (DLMF 3.6(v))` | `for a_n*w_(n+1) - b_n*w_n + c_n*w_(n-1) = d_n with w_0 given, compute by forward recurrence the homogeneous solution p_n (p_0 = 0, p_1 = 1) together with e_n defined by a_n*e_n = c_n*e_(n-1) - d_n*p_n, e_0 = w_0 (this is forward elimination), stop at the first N >= M with abs(e_N/(p_N*p_(N+1))) <= eps*min over 1 <= n <= M of abs(e_n/(p_n*p_(n+1))), then recover w_n by the back substitution p_(n+1)*w_n = p_n*w_(n+1) + e_n starting from w_N = 0; cost O(N) and no start-index estimate is needed (Olver 1967, Olver and Sookne 1972); for J_n(1), M = 10 and eps = 1e-15 the test stops at N = 16 and the computed J_0..J_10 have maximum relative error 1.3e-16` |
| 1046 | `3a0be07e` | `Rule` | `Modified Lentz continued fraction evaluation` | `f_0 = b_0 (or a tiny number if zero), C_0 = f_0, D_0 = 0; for j >= 1: D_j = 1/(b_j + a_j*D_(j-1)), C_j = b_j + a_j/C_(j-1), delta_j = C_j*D_j, f_j = f_(j-1)*delta_j; stop when abs(delta_j - 1) < eps; for the Bessel ratio J_1(x)/J_0(x) = 1/(2/x - 1/(4/x - ...)) it needs 10, 26, 76, 133 iterations for x = 1, 10, 50, 100 at eps = 1e-15 (measured), consistent with about x + O(x**(1/3)) terms` |
| 1047 | `31282f9f` | `Rule` | `Euler-Wallis forward evaluation of continued fractions` | `A_n = b_n*A_(n-1) + a_n*A_(n-2) and B_n likewise computes all convergents A_n/B_n but overflows or underflows and must be rescaled; the backward tail evaluation stops at a fixed depth chosen in advance, whereas Lentz or Steed evaluates forward with error control and without rescaling` |
| 1048 | `1bcd0705` | `Rule` | `Steed and Thompson-Barnett method` | `evaluates the pair of solutions J and Y (or Coulomb functions) by computing the minimal solution's ratio from a continued fraction (CF1, Lentz) and the dominant solution's ratio from a second continued fraction (CF2, complex, convergent for x larger than a threshold), fixing the normalisation by the Wronskian J_(n+1)*Y_n - J_n*Y_(n+1) = 2/(pi*x)` |
| 1049 | `e89d5d9e` | `Rule` | `Gautschi minimal-solution computation for general three-term recurrences` | `the minimal solution exists iff Pincherle's continued fraction converges; the ratio f_n/f_(n-1) is the tail continued fraction and computing it by backward recursion with N terms has truncation error governed by f_(N+1)/g_(N+1) (exact formula y_n = (f_n*g_(N+1) - g_n*f_(N+1))/(f_N*g_(N+1) - g_N*f_(N+1)))` |
| 1050 | `216262f6` | `Rule` | `Clenshaw summation (Chebyshev series)` | `sum_(k=0..n) c_k*T_k(x) is evaluated by the backward recurrence b_(n+1) = b_(n+2) = 0, b_k = c_k + 2*x*b_(k+1) - b_(k+2) and the result c_0 + x*b_1 - b_2, in O(n) operations; the same backward pattern sums any three-term family (Clenshaw 1955) and is backward stable for abs(x) <= 1 (Smith 1965); it agrees with direct cosine summation to 2e-14 for 60 random coefficients` |
| 1051 | `b8ef148d` | `Rule` | `Gauss quadrature nodes from Jacobi matrices` | `Golub-Welsch computes all n nodes and weights in O(n**2) from the eigenproblem of the n x n Jacobi matrix; the Glaser-Liu-Rokhlin and Bogaert asymptotic algorithms give Gauss-Legendre nodes and weights in O(n) operations independent of the other nodes` |
| 1052 | `bca3f28a` | `Rule` | `Sturm bisection for Jacobi matrix eigenvalues` | `the number of eigenvalues above lambda equals the number of sign changes of p_0(lambda),...,p_n(lambda); each count costs O(n), and k bisection steps give k correct bits of any chosen eigenvalue, with the ratio form q_k = p_k/p_(k-1) = lambda - a_k - b_k**2/q_(k-1) avoiding overflow` |
| 1053 | `4923d426` | `Rule` | `Reverse Clenshaw for Chebyshev coefficients` | `the coefficients of a function with a recurrence in the index (Bessel, Airy, exponential integrals) satisfy a three-term recurrence with a minimal solution; compute them by Miller backward recurrence (Clenshaw-Olver) rather than by quadrature` |


#### P23.C03 Fast evaluation of C-finite and P-recursive sequences  (leaves 1054..1067, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1054 | `349d4d12` | `Rule` | `Fast doubling for Fibonacci-type recurrences` | `F_(2n) = F_n*(2*F_(n+1) - F_n) and F_(2n+1) = F_n**2 + F_(n+1)**2 compute F_N with 3 big multiplications per bit of N (51 multiplications for N = 10**5, verified equal to the iterated sum), against the 2 x 2 matrix power which needs 8 multiplications per squaring` |
| 1055 | `d5b918a5` | `Rule` | `Companion matrix power` | `x_N from X_0 by squaring the k x k companion matrix costs O(k**3 log N) coefficient operations (k**3 per squaring); useful only for very small k` |
| 1056 | `d0822378` | `Rule` | `Kitamasa-Fiduccia method` | `compute x**N mod the characteristic polynomial p(x) by square-and-multiply with polynomial reduction; the coefficients of the residue give x_N as a linear combination of x_0..x_(k-1); O(k**2 log N) coefficient operations with schoolbook products and O(M(k) log N) with FFT (M(k) the cost of a degree-k product)` |
| 1057 | `7cdfc814` | `Rule` | `Bostan-Mori coefficient extraction: [x**N] P(x)/Q(x) is obtained by repeating (P, Q, N)` | `(even or odd part of P(x)*Q(-x), even part of Q(x)*Q(-x), floor(N/2)) until N = 0 and returning P(0)/Q(0); O(M(k) log N) operations; for the tribonacci generating function (k = 3) the term N = 10**6 modulo 10**9 + 7 costs 556 schoolbook coefficient multiplications, verified against matrix powers for N = 10, 50, 1000 and 10**6` |
| 1058 | `53f04088` | `Rule` | `Modular C-finite evaluation` | `x_N modulo a word-size prime by Bostan-Mori in O(k**2 log N) word operations, and the exact value of x_N for huge N by the Chinese remainder theorem over many primes (the size of x_N is about N*log2(rho) bits, so about N*log2(rho)/63 primes are needed)` |
| 1059 | `3ce021d3` | `Rule` | `Binary splitting for hypergeometric-type sums` | `sum_(k<N) t_k with t_(k+1)/t_k = p(k)/q(k) is evaluated as a ratio T/Q of integers by recursive halving, P(a,b) = P(a,m)*P(m,b), Q(a,b) = Q(a,m)*Q(m,b), T(a,b) = T(a,m)*Q(m,b) + P(a,m)*T(m,b); the product tree has N - 1 internal nodes (3*(N - 1) big multiplications for e = sum 1/k!, verified for N = 2000) and total bit cost O(M(n)*log n) for n result digits` |
| 1060 | `82c8a23e` | `Rule` | `Chudnovsky series by binary splitting` | `1/pi = 12*sum_(k>=0) (-1)**k*(6k)!*(13591409 + 545140134*k)/((3k)!*(k!)**3*640320**(3k + 3/2)) gains log10(151931373056000) = 14.18164746 digits per term; binary splitting with the recurrences P(a,b), Q(a,b), T(a,b) reproduces the first 200 known digits of pi from 72 terms for 1000 digits, with total cost O(M(n)*log**2 n)` |
| 1061 | `d14b319e` | `Rule` | `Evaluation of the N-th term of a P-recursive sequence exactly` | `write (x_(N+r-1),...,x_N)**T = M(N-1)*...*M(0)*(x_(r-1),...,x_0)**T with M a polynomial companion matrix and multiply by a product tree; bit cost O(M(N*log N)*log N) when the coefficients have bounded degree (Chudnovsky and Chudnovsky 1988), against O(N**2) bit operations for the naive loop since the terms have O(N) bits` |
| 1062 | `69431ebc` | `Rule` | `Sublinear evaluation modulo a prime (baby-step giant-step)` | `the matrix product M(N-1)*...*M(0) modulo p is computed in O(sqrt(N)*log N) arithmetic operations by evaluating the polynomial matrix M_s(x) = M(x + s - 1)*...*M(x) (s = ceil(sqrt(N))) at the points 0, s, 2s, ... with fast multipoint evaluation (Chudnovsky 1988, Bostan-Gaudry-Schost 2007); for N! mod p this is the Pollard-Strassen algorithm with O(sqrt(N)*log N) operations, which gives integer factoring in O(n**(1/4)) time` |
| 1063 | `5ece5697` | `Rule` | `Many terms versus one term` | `computing all x_0..x_N exactly costs O(N**2) bit operations and is optimal in output size (the output has O(N**2) bits); computing only x_N uses the product tree; computing x_N modulo p for many values of N uses the sublinear method` |
| 1064 | `e3c47b12` | `Rule` | `Series and generating-function operations` | `the first N coefficients of P(x)/Q(x) cost O(M(N)) by Newton inversion of Q, and algebraic generating functions (Catalan, Motzkin, Schroeder) cost O(M(N)) by Newton iteration on the defining equation; P-recursive coefficients from a D-finite differential equation cost O(N) operations by the recurrence itself` |
| 1065 | `0592b3db` | `Rule` | `Rigorous numerical evaluation of D-finite and P-recursive tails` | `bound the tail of sum x_n*z**n by a majorant series built from the singularities of the leading coefficient (Mezzarobba's method) and evaluate the partial sum with ball arithmetic; the error bound is rigorous, and reaching an absolute error 2**(-P) needs a number of terms proportional to P/log2(R/abs(z)) with R the distance to the nearest singularity` |
| 1066 | `018456ff` | `Rule` | `Parallel prefix evaluation of linear recurrences` | `x_(n+1) = a_n*x_n + b_n is the prefix composition of the affine maps (a_n, b_n) with (a,b) o (a',b') = (a*a', a*b' + b); a Hillis-Steele scan computes all x_n in O(log n) parallel steps and O(n log n) work (Blelloch's work-efficient scan uses O(n) work), verified exactly with Fractions; for order k the elements are k x k companion matrices and the cost per combine is O(k**3)` |
| 1067 | `96487826` | `Rule` | `Numerical caveat for scans` | `the prefix products of the a_n amplify rounding errors by the same factor as the sequential recurrence (prod abs(a_n) when abs(a_n) > 1), so a scan is as stable as the recurrence but not more; for abs(a_n) < 1 it is stable and the partial products underflow harmlessly` |


#### P23.C04 Asymptotic and extrapolation methods for recurrences  (leaves 1068..1076, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1068 | `22c9f89a` | `Rule` | `Poincare ratio plus Richardson extrapolation` | `for an equation of Birkhoff-Adams type x_(n+1)/x_n = lambda*(1 + alpha/n + c_2/n**2 + ...), polynomial (Neville) extrapolation of the ratios in 1/n removes the algebraic corrections; for the Apery numbers b_n the raw ratio b_(n+1)/b_n at n = 159 is off by about 0.3 from the limit 17 + 12*sqrt(2) = 33.9705627485 (the 1/n correction), and Neville extrapolation with nodes n, n - 20, ..., of orders p = 1..6 gives errors 3.5e-3, 4.1e-5, 5.4e-7, 8.7e-9, 1.8e-10, 5.5e-12` |
| 1069 | `7860cf71` | `Rule` | `Failure of Richardson on the wrong expansion basis` | `if the true expansion contains n**(-1/2) or log(n)/n terms (repeated roots, factorial-type growth, irregular singular points) polynomial extrapolation in 1/n stalls at the error of the first neglected term; use the Birkhoff-Trjitzinsky basis or Levin-type nonlinear transformations instead` |
| 1070 | `d171a833` | `Rule` | `Wynn epsilon and Levin transformations on recurrence ratios` | `the epsilon algorithm accelerates a sequence with geometric error structure (the ratio of consecutive terms of a minimal solution), exactly summing sequences that are linear combinations of k exponentials with 2k + 1 terms (the same Hankel structure as Berlekamp-Massey)` |
| 1071 | `5bac77bc` | `Rule` | `Discrete WKB (Liouville-Green) for y_(n+1) + y_(n-1) = 2*cos(theta_n)*y_n with slowly varying theta` | `y_n is approximately A*cos(sum_(k<n) theta_k + phi)/sqrt(sin(theta_n)), and the quantity (y_n**2 + y_(n-1)**2 - 2*cos(theta_n)*y_n*y_(n-1))/sin(theta_n) is an adiabatic invariant; for theta_n = 0.6 + 0.002*n over 400 steps this invariant stays between 0.5630 and 0.5661` |
| 1072 | `7379462a` | `Rule` | `Darboux-type asymptotics from the recurrence` | `Legendre polynomials satisfy P_n(cos t) = sqrt(2/(pi*n*sin t))*cos((n + 1/2)*t - pi/4) + O(n**(-3/2)); the measured relative error (normalised by the amplitude) is 5.1e-3, 6.7e-4, 1.5e-4 for n = 50, 200, 800 at t = 1, consistent with O(1/n)` |
| 1073 | `573bb9dc` | `Rule` | `Turning-point behaviour` | `where abs(2*cos(theta_n)) crosses 2 (the characteristic roots coalesce) the discrete WKB form fails and an Airy-type uniform expansion is needed; away from it the oscillatory and exponential WKB solutions are accurate to O(1/n)` |
| 1074 | `3a30d7fa` | `Rule` | `Singularity analysis and saddle point for generating functions` | `when only the generating function is known, the dominant singularity gives x_n ~ C*rho**n*n**(alpha - 1) (see the discrete limits and asymptotics catalog C08); the recurrence gives the same data from the characteristic roots and the Birkhoff-Adams exponent` |
| 1075 | `187a95f6` | `Rule` | `Connection constants` | `the coefficient of the dominant formal solution in an actual solution is computed by exact evaluation of x_N for N of order 10**3 to 10**4 by binary splitting followed by Richardson extrapolation of x_N/(rho**N*N**alpha), giving 10 or more digits; closed forms follow by integer-relation algorithms (PSLQ, LLL)` |
| 1076 | `63013e84` | `Rule` | `Exactness through congruences` | `before extrapolating, verify the recurrence modulo a few primes against the data; a mismatch means the guessed order or degree is too small, which Richardson would hide as a slowly decaying correction` |


#### P23.C05 Recurrence identification and parameter recovery  (leaves 1077..1085, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1077 | `b88c0a9c` | `Rule` | `Berlekamp-Massey and half-gcd` | `Berlekamp-Massey finds the shortest recurrence from 2L terms in O(L**2) operations; the equivalent extended-Euclid / half-gcd formulation of Brent-Gustavson-Yun runs in O(M(L) log L), which matters for L above about 10**4 (Wiedemann, block Wiedemann and sparse interpolation use it on Krylov sequences)` |
| 1078 | `1f83157f` | `Rule` | `Prony recovery of exponentials` | `from x_n = sum_(j=1..k) C_j*lambda_j**n sampled at n = 0..2k-1 solve the Hankel system for the recurrence coefficients, take the roots lambda_j of the characteristic polynomial and then the C_j from a Vandermonde system; exact in exact arithmetic, but in floating point with k = 4 (roots 0.9, 0.8*e**(+-0.5i), 0.5) the root error is 3.5e-13 without noise and 8e-8, 9e-6, 1.3e-3 for noise of size 1e-10, 1e-8, 1e-6 (amplification about 1e3 to 1e4)` |
| 1079 | `45c0bb29` | `Rule` | `Conditioning of the Hankel step` | `the Hankel matrix of samples of exponentials with real nodes 0.95**j (j = 1..k) has condition number 6.6e3, 1.7e7, 1.6e10, 8.8e12, 3.0e15 for k = 2..6, growing roughly 1e3 per extra exponential; the instability is intrinsic to the exponential-fitting problem and not to the elimination` |
| 1080 | `d40f2931` | `Rule` | `Matrix pencil and ESPRIT` | `form Hankel matrices H_0 = (x_(i+j)) and H_1 = (x_(i+j+1)) from more than 2k samples, truncate H_0 to rank k with the SVD, and take the eigenvalues of the pencil (H_1, H_0): the lambda_j; this is stable (error proportional to noise times the condition number of the Vandermonde matrix of the nodes) and uses the redundancy of oversampled data (Hua-Sarkar)` |
| 1081 | `374f4767` | `Rule` | `Cadzow denoising` | `alternate projection onto rank-k matrices (SVD truncation) and onto Hankel matrices (averaging antidiagonals) to denoise a sequence that is known to satisfy an order-k recurrence before applying Prony or the matrix pencil` |
| 1082 | `2151212f` | `Rule` | `Sparse polynomial interpolation as a recurrence problem` | `a t-sparse polynomial f = sum c_j*x**(e_j) evaluated at the geometric points omega**i gives the C-finite sequence f(omega**i) = sum c_j*(omega**(e_j))**i, so Berlekamp-Massey on 2t evaluations recovers the exponents (Ben-Or and Tiwari); the number of evaluations 2t is optimal` |
| 1083 | `a7f926f9` | `Rule` | `Exactness of guessing` | `a candidate recurrence found from N terms is proved by checking it against a further block of terms and, for P-recursive guesses, by deriving it with creative telescoping (Zeilberger) or by showing that both sides satisfy the same recurrence and agree on enough initial terms` |
| 1084 | `6b579b7c` | `Rule` | `Pade and rational reconstruction` | `the first 2L coefficients of a rational generating function P/Q with deg P < L, deg Q <= L determine P and Q by the Pade system, equivalent to Berlekamp-Massey; the continued-fraction (Euclid) form gives all convergents at once and the denominators' degrees give the linear complexity profile` |
| 1085 | `9c7d2dd9` | `Rule` | `Hankel determinant order test` | `the minimal order L of a C-finite sequence is the largest L with det(x_(i+j))_(i,j<L) != 0; over the rationals the determinants are computed fraction-free (Bareiss) or modulo primes, since floating point rank decisions are unreliable for L above about 6` |


#### P23.C06 Structured solvers for banded, Toeplitz and cyclic systems from difference equations  (leaves 1086..1098, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1086 | `552efbbc` | `Rule` | `Thomas algorithm in detail` | `forward sweep c'_1 = c_1/b_1, d'_1 = d_1/b_1, m_i = b_i - a_i*c'_(i-1), c'_i = c_i/m_i, d'_i = (d_i - a_i*d'_(i-1))/m_i, back substitution x_n = d'_n, x_i = d'_i - c'_i*x_(i+1); instrumented operation count 8n - 7 (33, 73, 793 for n = 5, 10, 100); stable without pivoting if the matrix is strictly diagonally dominant (then abs(c'_i) < 1, verified on random examples) or symmetric positive definite` |
| 1087 | `cd538e71` | `Rule` | `Pivoted tridiagonal elimination` | `Gaussian elimination with partial pivoting on a tridiagonal matrix is backward stable with growth factor at most 2 (Higham) at the cost of one extra superdiagonal (bandwidth 2); LAPACK gtsv uses it; unpivoted elimination can fail even for nonsingular matrices (for [[eps,1],[1,1]] the growth is 1/eps and for [[0,1],[1,0]] it breaks down)` |
| 1088 | `018ba9ca` | `Rule` | `Cyclic reduction for tridiagonal systems` | `eliminate every second unknown, giving a tridiagonal system of half size, recurse until one unknown remains, then back-substitute; the depth is log2(n + 1) and each level is fully parallel; the instrumented count is about 16 operations per unknown (9.6, 13.6, 15.5, 15.9 for n = 7, 31, 255, 1023, residual 1e-11 at n = 1023), twice the Thomas count, so it pays only with at least two processors` |
| 1089 | `14ae7baa` | `Rule` | `Periodic (cyclic) tridiagonal systems` | `write the matrix as a tridiagonal matrix plus a rank-one correction u*v**T and use Sherman-Morrison with two Thomas solves, residual 8e-16 for n = 12 in the verified example; cost about 2*(8n) flops` |
| 1090 | `3dc59b7d` | `Rule` | `Buneman stabilisation of block cyclic reduction` | `plain block cyclic reduction for the block-tridiagonal system of the 2D Poisson equation loses accuracy (the Schur-complement blocks become ill-conditioned) and Buneman's variant propagates differences of right-hand sides instead of the right-hand sides themselves, giving stability at the same O(N**2 log N) cost` |
| 1091 | `4fe189e4` | `Rule` | `Levinson-Durbin for Toeplitz systems` | `solves T*x = b for a symmetric positive definite Toeplitz matrix in O(n**2) operations through the reflection coefficients; the instrumented count is 2*n**2 + 3*n - 4 (1886 for n = 30, residual 3e-16); numerically stable for positive definite T (Cybenko), breaks down when a leading principal minor vanishes` |
| 1092 | `ad6210b2` | `Rule` | `Fast Toeplitz solvers` | `Schur-type superfast algorithms (Bitmead-Anderson, Ammar-Gragg, Brent-Gustavson-Yun) solve Toeplitz systems in O(n log**2 n); the Gohberg-Semencul formula expresses T**(-1) through its first and last columns so that products with T**(-1) cost O(n log n) with FFT` |
| 1093 | `2c29493b` | `Rule` | `Circulant-preconditioned conjugate gradients` | `for Toeplitz matrices generated by a positive function in the Wiener class the Strang and T. Chan circulant preconditioners cluster the spectrum at 1 and give superlinear convergence in O(n log n) per iteration` |
| 1094 | `7b81cba5` | `Rule` | `Exact solution for constant tridiagonal Toeplitz` | `eigenpairs of tridiag(b,a,c) are explicit (a + 2*sqrt(b*c)*cos(k*pi/(n+1))), so T*x = f is solved exactly by a DST pair in O(n log n); for the boundary types listed earlier the corresponding DCT or DST of types I to IV applies` |
| 1095 | `dbc0e099` | `Rule` | `Banded Gaussian elimination` | `LU of a matrix with bandwidth b costs O(n*b**2) and stores O(n*b) numbers; partial pivoting widens the upper band to l + u, and the factors of an M-matrix (diagonally dominant with nonpositive off-diagonals) need no pivoting` |
| 1096 | `6c041147` | `Rule` | `Riccati and invariant imbedding sweeps` | `a two-point boundary value problem for a linear difference system is solved stably by a backward sweep for the Riccati (Moebius) variable followed by a forward sweep, avoiding the exponential growth of shooting; the cost is O(n*k**3) for k-dimensional states` |
| 1097 | `c3a925ab` | `Rule` | `Shooting versus multiple shooting` | `single shooting amplifies perturbations by the product of the one-step transition matrices (growth factor up to e**(lambda*T)); multiple shooting with m segments reduces the amplification to e**(lambda*T/m) per segment at the price of a block-cyclic Newton system, and is the standard remedy for unstable forward sweeps` |
| 1098 | `05ca126f` | `Rule` | `Recursive doubling and partitioned solvers` | `Stone's recursive doubling solves a tridiagonal system in O(n log n) work and log n depth; Wang's partition method and SPIKE split the matrix into blocks solved independently with a small reduced system for the interfaces, with O(n) total work` |


#### P23.C07 Long-time simulation of maps with error control  (leaves 1099..1112, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1099 | `aad0639f` | `Rule` | `Floating-point orbits as pseudo-orbits` | `each computed iterate x_(n+1) = fl(f(x_n)) satisfies abs(x_(n+1) - f(x_n)) <= delta with delta of the order of the unit round-off, so the computed orbit is a delta-pseudo-orbit; on a uniformly hyperbolic set the shadowing lemma gives a true orbit within C*delta, which is why statistics (invariant measure, exponents) of floating-point orbits are reliable while individual orbits are not` |
| 1100 | `07ca8ef6` | `Rule` | `Digits lost per step` | `the distance between a floating-point orbit and the true orbit grows like e**(lambda*n); for the logistic map at r = 4 the double-precision orbit from 0.1234567890123456789... first differs from the 300-digit reference in the first digit at step 43 and (with a Decimal precision p) agreement lasts about p/log10(2) - 8 steps (158 steps for p = 50, 325 for p = 100)` |
| 1101 | `bc88c407` | `Rule` | `Finite-state degeneration` | `a floating-point orbit lives on a finite set and is eventually periodic; in an emulated single-precision logistic map at r = 4 ten random starts gave cycle lengths 4344 (eight times) and 836 with preperiods between 24 and 2000, far shorter than the infinite-precision orbit's behaviour, so long single-orbit simulations should use extended precision or a stochastic perturbation per step` |
| 1102 | `102532d5` | `Rule` | `Naive interval enclosure of orbits` | `evaluating 4*x*(1 - x) with interval arithmetic treats the two occurrences of x as independent (the dependency problem) and widens an interval by a factor about 4 per step instead of the true 2: an initial width 2e-16 exceeds 0.5 after 26 steps, against 51 steps when the exact image of the interval is used through the monotone branches of f` |
| 1103 | `6f568ec6` | `Rule` | `Remedies for the wrapping effect` | `Lohner QR enclosures for higher-dimensional maps, affine arithmetic, and Taylor models (Berz-Makino) with shrink wrapping; for expanding maps no method avoids the e**(lambda*n) growth of the true set, so validated orbit tracking needs about n*lambda/ln(2) + 53 bits of working precision` |
| 1104 | `c0c630f6` | `Rule` | `Validated periodic orbits (interval Newton, Krawczyk)` | `given an approximate periodic point x* of f**p and an interval X around it, the Krawczyk operator K(X) = x* - Y*F(x*) + (I - Y*DF(X))*(X - x*) with Y approximating the inverse of DF(x*) satisfies K(X) inside X exactly when X contains a unique zero; the same test proves existence and hyperbolicity of periodic orbits of the Henon map` |
| 1105 | `36fbb231` | `Rule` | `Computer-assisted proofs of chaos` | `covering relations (Zgliczynski) or horseshoe verification with interval arithmetic prove positive topological entropy for explicit maps, including the Henon map near the classical parameters, by checking finitely many images of boxes` |
| 1106 | `af0909fc` | `Rule` | `Lyapunov exponents with Benettin's QR method` | `propagate an orthonormal frame with the Jacobians, re-orthonormalise (Gram-Schmidt or Householder QR) every step or every few steps, and average the logarithms of the diagonal of R; for the Henon map (a = 1.4, b = 0.3) 4e5 steps give 0.41993 and -1.62391, whose sum equals ln(0.3) = -1.20397 to 1e-8 (an exact identity of the method since the product of the diagonals is the determinant), while the individual values carry a statistical error of order 1e-3` |
| 1107 | `01d57b52` | `Rule` | `Statistical error of exponents and averages` | `Birkhoff averages of a Holder observable over n steps of a map with exponential mixing have a Gaussian error of size sigma/sqrt(n) (central limit theorem), so 1e-3 accuracy needs about 1e6 steps; the finite-time Lyapunov exponent has the same rate, and at maps with a neutral fixed point (Pomeau-Manneville) convergence is slower than 1/sqrt(n)` |
| 1108 | `2c0dc596` | `Rule` | `Dimension estimates` | `box counting and Grassberger-Procaccia correlation integrals need exponentially many points in the dimension (about 10**(D/2) points for D dimensions); the Kaplan-Yorke formula from computed exponents (0.4199, -1.6239) gives 1.2586 for the Henon attractor with no extra data` |
| 1109 | `c086c35e` | `Rule` | `Efficient bifurcation diagrams` | `sweep the parameter in small steps using the previous attracting orbit as the starting point (warm start), discard a transient of fixed length, and plot the next m iterates; near a flip bifurcation the transient needs about 1/abs(log abs(multiplier)) steps which diverges like 1/(r - r_c) (critical slowing down), so use fixed-point and cycle continuation near bifurcation values` |
| 1110 | `edf82db5` | `Rule` | `All periodic points of polynomial maps by algebra` | `the points of exact period p of a quadratic map solve the Gleason-type polynomial of degree 2**p minus lower periods; for the parameter polynomials (0 of exact period n) the degrees are 1, 1, 3, 6, 15, 27, 63 and Sturm counts give the real roots, 1, 1, 1, 2, 3, 5, 9, so the parameter values of all superstable windows are isolated with certified intervals` |
| 1111 | `e5a3a42e` | `Rule` | `Topological entropy from Markov partitions` | `for a piecewise monotone map with a finite Markov partition the entropy is ln of the spectral radius of the 0-1 transition matrix; for maps without a finite partition use the lap-number growth (the number of laps of f**n, Misiurewicz-Szlenk) computed exactly, for the full logistic map 2**n laps and entropy ln 2` |
| 1112 | `d3262e83` | `Rule` | `Basin boundaries by straddling` | `bisect between two initial conditions that go to different attractors (saddle-straddle, Nusse-Yorke), keeping the pair straddling; the limiting points lie on the chaotic saddle of the basin boundary, and the method works without any knowledge of the boundary` |


#### P23.C08 Invariant measures, transfer operators and Ulam-type methods  (leaves 1113..1121, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1113 | `aa0b3de1` | `Rule` | `Ulam's method` | `partition the phase space into cells I_1..I_n and set P_ij = m(I_i intersect f**(-1)(I_j))/m(I_i); the stationary vector of the stochastic matrix P approximates the invariant density in cell masses; for piecewise C**2 expanding interval maps the approximations converge to the acim (Li 1976) with L**1 error O(log n/n) (Murray)` |
| 1114 | `9c634cd6` | `Rule` | `Ulam error for the logistic map at r = 4` | `the density 1/(pi*sqrt(x*(1 - x))) is unbounded and the L**1 error of the cell masses decays slowly (measured 0.174, 0.141, 0.100, 0.080 for n = 25, 50, 100, 200 cells), roughly n**(-1/2), so non-uniform cells (equal arcsine mass) or a change of variables to the tent map are advisable` |
| 1115 | `027e3fe2` | `Rule` | `Computing the Ulam matrix exactly` | `for a piecewise monotone map the entries are lengths of intervals obtained from the inverse branches (for the logistic map x = (1 -+ sqrt(1 - y))/2), so no sampling error arises; for general maps use many sample points per cell (Monte Carlo) with error O(1/sqrt(samples per cell))` |
| 1116 | `e07ad227` | `Rule` | `Higher-order Galerkin and collocation for transfer operators` | `for analytic expanding maps the transfer operator is nuclear on analytic functions and Fourier or Chebyshev collocation converges exponentially in the number of basis functions (Baladi; Bandtlow-Jenkinson), with eigenvalue bounds that are rigorous when computed with interval arithmetic` |
| 1117 | `b00b0e4f` | `Rule` | `Set-oriented methods (GAIO, Dellnitz-Junge)` | `subdivision algorithms enclose attractors and invariant manifolds by boxes; the second eigenvector of the transition matrix identifies almost invariant sets; the discretisation is equivalent to adding noise of the cell size` |
| 1118 | `70722cfd` | `Rule` | `Extended dynamic mode decomposition` | `fit the Koopman operator on a dictionary of observables by least squares from data pairs (x_k, f(x_k)); in the limit of infinite data and a complete dictionary the approximation converges to the Galerkin projection of the Koopman (adjoint of the transfer) operator (Korda-Mezic), and its eigenvalues estimate the Ruelle-Pollicott resonances` |
| 1119 | `895c27a4` | `Rule` | `Spectral gap and mixing rate` | `the second eigenvalue of the (rigorously discretised) transfer operator gives the exponential decay rate of correlations; for the doubling map the nontrivial spectrum on bounded variation functions is 1/2**k, and the Ulam matrix of 2**m cells has eigenvalue 1 and 0 only (the Ulam discretisation destroys the decay-rate information), so compare with finer cells or higher-order methods` |
| 1120 | `2009b306` | `Rule` | `Keller-Liverani perturbation` | `if the transfer operator has a spectral gap on a Banach space of bounded variation or Lipschitz functions, small perturbations (Ulam discretisation, noise, rounding) change the invariant density by an amount controlled by the perturbation size measured in a weak norm; this justifies computed invariant densities and gives rigorous error bounds when the gap is quantified` |
| 1121 | `5c764869` | `Rule` | `Noise-regularised computation: replacing the map by a Markov chain x` | `f(x) + epsilon*xi converts the deterministic transfer operator into a compact integral operator whose eigenvectors are smooth; discretising it (Nystrom or Galerkin) gives an invariant density whose error decomposes into the noise bias (order epsilon in weak norms) plus the discretisation error` |


#### P23.C09 Periodic orbits, continuation and bifurcation computation for maps  (leaves 1122..1133, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1122 | `4f42ba62` | `Rule` | `Bifurcation points by augmented Newton` | `a flip of a p-cycle of a one-dimensional map is the solution (x,r) of f_r**p(x) - x = 0 and (f_r**p)'(x) + 1 = 0, solved by Newton in two variables (Jacobian by differentiation or central differences); for the logistic map the flips r = 1 + sqrt(6) = 3.4494897428, 3.5440903596, 3.5644072661 (periods 2, 4, 8) are obtained to 1e-12 from the starting guesses 3.4495, 3.5441, 3.5644, and the saddle-nodes use (f**p)' = 1 (r = 1 + sqrt(8), 3.9601018827, 3.7381723753)` |
| 1123 | `d049c8a4` | `Rule` | `Test functions for fixed points in n dimensions` | `fold when det(I - A) changes sign, flip when det(I + A) changes sign, Neimark-Sacker when the bialternate product prod_(i<j)(lambda_i*lambda_j - 1) changes sign with a complex pair on the unit circle; a sign change is localised by secant or bisection and the type is confirmed by the eigenvalues` |
| 1124 | `dcd616b5` | `Rule` | `Pseudo-arclength continuation of fixed points` | `follow F(x,mu) = f(x,mu) - x = 0 in the (x,mu) plane with a tangent predictor of length s and a Newton corrector constrained orthogonally to the tangent; the method passes through folds (where natural continuation in mu fails) at cost O(n**3) per step for dense Jacobians` |
| 1125 | `409fee62` | `Rule` | `Branch switching at a flip` | `start the continuation of the doubled cycle from f**2(x) = x with the initial guess x* + epsilon*v, v the eigenvector for the multiplier -1, then follow the new branch; the criticality is read from the sign of 2*f''' + 3*f''**2 at x* in one dimension (positive means a stable 2-cycle for r beyond the flip)` |
| 1126 | `64021929` | `Rule` | `Feigenbaum extrapolation of the accumulation point` | `from superstable parameters R_k the estimate R_k + (R_k - R_(k-1))/(delta - 1) with delta = 4.6692016091 gives r_infinity = 3.5699456719 with errors 2.1e-5, 6.0e-7, 3.9e-8 for k = 3, 4, 5, i.e. about one digit gained per doubling; for a different order of the maximum use the corresponding delta` |
| 1127 | `1f795f11` | `Rule` | `Superstable parameters by Newton` | `R_k solves f_R**(2**k)(c) = c at the critical point c = 1/2; with Decimal arithmetic the values 3.2360679775 (k = 1), 3.4985616993, 3.5546408628, 3.5666673799, 3.5692435316 are obtained and the ratios (R_k - R_(k-1))/(R_(k+1) - R_k) = 4.709, 4.681, 4.663, 4.668 converge to delta` |
| 1128 | `06cbc409` | `Rule` | `Window detection with kneading order` | `the superstable parameters of periodic windows appear in the order of their kneading sequences (Metropolis-Stein-Stein universal sequence), so bisection on the sign of f_r**p(c) - c between two known superstable parameters isolates every window of period p; the real roots of the parameter polynomial of degree 2**(p-1) are counted by Sturm sequences` |
| 1129 | `636a6746` | `Rule` | `Stabilising transformations for unstable cycles: the iteration x` | `x + beta*C*(f**p(x) - x) with a fixed orthogonal matrix C and a small step beta converges to a periodic point of f**p whatever the stability type (Schmelcher-Diakonos, Davidchack-Lai); this finds all low-period orbits of a chaotic map without Jacobians` |
| 1130 | `ab6819ed` | `Rule` | `Multiple shooting for long periods` | `treat all p points z_0..z_(p-1) as unknowns with the equations f(z_i) = z_(i+1) (cyclic), which gives a Newton matrix whose diagonal blocks are Df(z_i) and whose conditioning does not grow like the product of the multipliers; use it when abs((f**p)') is huge, where a single-shooting Newton step suffers cancellation of relative size u*abs((f**p)')` |
| 1131 | `9fbf6a60` | `Rule` | `Invariant circles at Neimark-Sacker` | `parametrise the circle by Fourier series x(theta) with the rotation number as an unknown and solve f(x(theta)) = x(theta + rotation) by Newton in the Fourier coefficients (or by torus continuation); the method follows the circle through mode locking in the Arnold tongues, where it is replaced by the periodic orbit` |
| 1132 | `43dc81cf` | `Rule` | `Distance estimation for the Mandelbrot set` | `iterate z_(n+1) = z_n**2 + c with the derivative z_n' = 2*z_n*z_(n-1)' + 1 until abs(z_n) > 2 (escape radius for abs(c) <= 2), then the distance from c to the set is bracketed by abs(z_n)*ln(abs(z_n))/(2*abs(z_n')) and 2 times it (Koebe one-quarter theorem), which resolves thin filaments that pixel escape counts miss` |
| 1133 | `93195cc8` | `Rule` | `Hyperbolic components by Newton` | `the centre of a period-n component is the root of the Gleason polynomial (z_n(c) = 0), found by Newton's method on c with the derivative recursion and the roots of lower period deflated; the number of centres is 1, 1, 3, 6, 15, 27, 63, 120, 252, 495 for n = 1..10` |


#### P23.C10 Stability-preserving discretisation and the recurrences of ODE solvers  (leaves 1134..1143, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1134 | `eb960857` | `Rule` | `Strong-stability-preserving Runge-Kutta` | `SSPRK(3,3) of Shu and Osher is u1 = u + h*L(u), u2 = (3/4)*u + (1/4)*(u1 + h*L(u1)), u_new = (1/3)*u + (2/3)*(u2 + h*L(u2)); every stage is a convex combination of forward Euler steps, so any norm bounded by forward Euler under h <= h_FE is bounded under the same step (CFL coefficient 1); its stability function equals 1 + z + z**2/2 + z**3/6 (checked)` |
| 1135 | `4825020b` | `Rule` | `Optimal SSP coefficients` | `explicit methods with s stages of order 2 have SSP coefficient s - 1 (Heun for s = 2: 1), of order 3 with n**2 stages n**2 - n (Ketcheson), order 4 with 5 stages 1.508 (Spiteri-Ruuth) and with 10 stages 6; no explicit SSP Runge-Kutta method of order above 4 with positive coefficients exists (Ruuth-Spiteri)` |
| 1136 | `f24e5a9d` | `Rule` | `Preservation of quadratic invariants` | `a Runge-Kutta method preserves all quadratic invariants of an ODE iff the matrix M = diag(b)*A + A**T*diag(b) - b*b**T vanishes (Cooper); the Gauss-Legendre methods satisfy M = 0 (checked for the two-stage method), the implicit midpoint and Stoermer-Verlet recurrences preserve x_n**2 + x_(n+1)**2 - (2 - (h*omega)**2)*x_n*x_(n+1) exactly` |
| 1137 | `b2d6e7ba` | `Rule` | `Algebraic stability and G-stability` | `algebraically stable Runge-Kutta methods (b_i >= 0, M positive semidefinite: Gauss, Radau IIA, Lobatto IIIC) give contractivity for dissipative problems for every step size; the multistep analogue is G-stability (Dahlquist), satisfied by BDF2, whose G matrix on (y_n, y_(n+1)) is [[1/4, -1/2],[-1/2, 5/4]] (the defect is exactly (y_(n+2) - 2*y_(n+1) + y_n)**2/4, a rank-one positive semidefinite form), and equivalent to A-stability for one-leg methods` |
| 1138 | `8c861496` | `Rule` | `Positivity preserving schemes` | `the modified Patankar-Runge-Kutta methods (Burchard-Deleersnijder-Meister, Kopecz-Meister) keep production-destruction systems positive and conservative for every step size, of order 2 and 3, at the price of solving a linear system per stage; explicit Euler preserves positivity only for h*L <= 1` |
| 1139 | `45fe0906` | `Rule` | `Exponential integrators` | `for y' = lambda*y + N(y) the exponential Euler step y_(n+1) = e**(h*lambda)*y_n + h*phi_1(h*lambda)*N(y_n) is exact when N is constant and unconditionally stable for the linear part; the Cox-Matthews ETD-RK4 formulas suffer cancellation in phi_k(z) for small abs(z) and are stabilised by evaluating the phi functions by contour integrals (Kassam-Trefethen) or by Pade approximants with scaling and squaring` |
| 1140 | `c4751484` | `Rule` | `Nonstandard exact schemes` | `choose the denominator function phi(h) = (e**(lambda*h) - 1)/lambda for linear terms and nonlocal discretisations of nonlinear terms so that equilibria, their stability and positivity are preserved for every h (Mickens); the logistic ODE scheme y_(n+1) = e**h*y_n/(1 + (e**h - 1)*y_n) is exact at the grid points` |
| 1141 | `f24439e8` | `Rule` | `Step-size restrictions as bifurcation thresholds` | `for forward Euler on y' = y*(1 - y) the thresholds h = 2 (flip), sqrt(6) = 2.4495 (second flip) and about 2.5699 (chaos onset) follow from the logistic-map values r - 1 = h; an adaptive step controller must keep h below the first flip even if the local error estimate is small, since a stable 2-cycle has tiny local error` |
| 1142 | `823fd393` | `Rule` | `Dahlquist barrier consequences in practice` | `an A-stable multistep method has order at most 2, so stiff high-order integration uses A(alpha)-stable BDF up to order 5 (alpha = 51.84 degrees), L-stable implicit Runge-Kutta (Radau IIA of order 2s - 1) or Rosenbrock/W methods; the step size is limited by the angle alpha when the Jacobian has eigenvalues near the imaginary axis` |
| 1143 | `3c88d94b` | `Rule` | `Symplectic and variational integrators` | `use the discrete variational catalog C07 for long-time Hamiltonian maps; their recurrences conserve a nearby Hamiltonian over times exponentially long in 1/h (backward error analysis), which no non-symplectic recurrence of the same order does` |


#### P23.C11 Certification, error control and software-independent routines  (leaves 1144..1149, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1144 | `ef3b2df9` | `Rule` | `Two-precision comparison` | `compute the recurrence with p and 2p bits (or digits) and report the number of agreeing digits; for the logistic map at r = 4 the agreement length is p/log10(2) - 8 steps, so a mismatch before this length indicates a bug and a match beyond it is impossible` |
| 1145 | `db34ff0a` | `Rule` | `Ball and interval arithmetic for recurrences` | `run the recurrence in ball arithmetic so that the radius growth reports instability automatically (for the forward recurrence of J_n(1) the radius exceeds the value by n = 10, matching the observed loss of all digits), and use it to certify a Miller or Olver computation` |
| 1146 | `038a32d4` | `Rule` | `Modular spot checks for exact sequences` | `verify an exact value x_N computed by binary splitting by recomputing it modulo several 61-bit primes with Bostan-Mori or the sublinear method and comparing residues; probability of an undetected error about 2**(-61*number of primes)` |
| 1147 | `b1fd1c66` | `Rule` | `Invariant checks` | `the Casoratian of a computed pair of solutions must follow the Abel formula (constant 2/(pi*x) for J and Y), normalisation sums such as J_0 + 2*sum J_(2m) = 1 must hold to the tolerance, and for linear recurrences with constant coefficients the power sums p_n and the Newton-Girard identities provide independent checks` |
| 1148 | `e8b8f098` | `Rule` | `Condition number of the solution map` | `the solution of a linear recurrence with forcing is x = G * f (convolution with the impulse response), so the absolute condition number in the maximum norm is sum_(n) abs(G_n) over the horizon; it equals 1/(1 - rho) for a stable scalar recurrence with root rho and grows like rho**N for an unstable one` |
| 1149 | `bbda2a32` | `Rule` | `Software-independent routines` | `tridiagonal elimination with partial pivoting (LAPACK gtsv), Levinson-Durbin recursions for Toeplitz systems, Miller or Olver backward recurrences for Bessel-type function tables (as in Cody's and Amos's packages), Clenshaw summation for orthogonal-polynomial series, Golub-Welsch for quadrature nodes and Bostan-Mori for huge C-finite indices are the standard kernels; every fast path is paired with a residual check of the original recurrence` |


#### P23.C12 Counterexamples and failure cases  (leaves 1150..1160, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1150 | `75fc9b1c` | `Rule` | `Forward recurrence of a minimal solution` | `J_n(1) from double-precision J_0(1), J_1(1) by J_(n+1) = 2*n*J_n - J_(n-1) has relative error 6e-11 at n = 5, 27 (no correct digit) at n = 10 and 6e6 at n = 12; the integral y_n = integral x**n*e**(x - 1) dx by y_n = 1 - n*y_(n-1) gives -0.0295 instead of 0.0501 at n = 18; 3**(-n) by x_(n+1) = (10/3)*x_n - x_(n-1) has relative error 105 at n = 20` |
| 1151 | `a3ea3f0f` | `Rule` | `Miller with a start index that is too small` | `N - 2 below the verified minimal starts (12, 22, 32, 48, 88, 148 for x = 1, 5, 10, 20, 50, 100) leaves errors above 1e-15` |
| 1152 | `fd5c9461` | `Rule` | `Prony with noise` | `the Hankel conditioning 1.6e10 at k = 4 (clustered real roots) and 3.0e15 at k = 6 means that double precision cannot separate more than about 5 clustered exponentials; use the matrix pencil with truncated SVD and oversampling, or exact arithmetic` |
| 1153 | `7a64295b` | `Rule` | `Interval arithmetic on chaotic orbits` | `factor 4 per step growth of naive enclosures (width 1 after 26 steps for the logistic map), so naive interval tracking certifies only about 26 steps while the exact image certifies 51 and a double precision orbit is itself correct for only 43` |
| 1154 | `0b7e95f4` | `Rule` | `Ulam's method outside its hypotheses` | `for maps with a neutral fixed point (Pomeau-Manneville with z >= 1) there is no finite invariant density and Ulam vectors concentrate at the fixed point as the mesh is refined; for the logistic map the unbounded density gives only slow convergence (about n**(-1/2))` |
| 1155 | `6b4b2aec` | `Rule` | `Single-precision pseudo-periodicity` | `emulated float32 orbits of the logistic map at r = 4 are periodic with period 4344 or 836, a purely computational artefact (the true system has no periodic attractor), which corrupts long-time averages computed from a single orbit` |
| 1156 | `09b5af72` | `Rule` | `Tridiagonal elimination without pivoting` | `breaks down for [[0,1],[1,0]] and loses 1/eps in growth for [[eps,1],[1,1]]; the Levinson recursion likewise breaks down at a singular leading minor of a non-positive-definite Toeplitz matrix (needs look-ahead)` |
| 1157 | `d5014223` | `Rule` | `Richardson extrapolation on a wrong basis` | `extrapolating ratios in powers of 1/n when the true correction contains n**(-1/2) terms stalls at the neglected term's size, the 5.5e-12 level obtained for Apery ratios would not be reached for a sequence with a half-integer exponent expansion` |
| 1158 | `8d46bf35` | `Rule` | `Berlekamp-Massey over floating point` | `rank decisions on Hankel matrices of floating point data are unreliable beyond order about 6 (condition numbers 1e15), so linear complexity must be computed exactly over Q or modulo a prime` |
| 1159 | `2f78c878` | `Rule` | `Continuation at degenerate points` | `pseudo-arclength continuation follows a fold smoothly but fails at cusp, Bogdanov-Takens or strong-resonance points (1:1, 1:2, 1:3, 1:4 of Neimark-Sacker) where the test functions vanish simultaneously and the branching is not generic` |
| 1160 | `51c984df` | `Rule` | `Binary splitting memory blow-up` | `the product tree stores integers of total size O(n log n) bits and the top-level multiplications dominate; unbalanced splitting or non-reduced fractions (common factors of P and Q) increase the cost, and truncation to the working precision at the top levels (Brent-Zimmermann) is needed for sums that converge geometrically` |


# 17. REGENERATION
Rebuild `.vdeq` from `difference-equations.md` whenever the embedded SHA-256 (§16.3) changes.
