# RECURRENCE RELATIONS AND GENERATING FUNCTIONS TREE CONTAINER — `RecgfTree` (`$std::tree::recgf`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `recurrence-relations-generating-functions.md`

- **NOTE**: New **sub-namespace member** `$std::tree::recgf` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 938 entries** of [`recurrence-relations-generating-functions.md`](./recurrence-relations-generating-functions.md) (550 table rows + 388 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16501..E16508` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"recurrences and generating functions: solution methods, GF algebra, symbolic method, holonomic theory and fallbacks"*

```mermaid
flowchart LR
    CAT["recurrence-relations-generating-functions.md<br/>(938 entries)"] --> BLD["RecgfTreeBuilder"] --> V[".vrecgf (mmap, CRC32C)"] --> TREE["RecgfTree"] --> EMIT["RecgfEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **23 Parts**, **59 Chapters**, **92 Groups**, **938 Leaves** (388 rules + 550 rows), **175 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **17032 B (~16.6 KiB)**; Cold (Tier 4) = 16N: 15008 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: RecgfLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: RecgfBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: RecgfLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vrecgf` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`RecgfEpochGuard`); `.vrecgf` magic `"VRECGF"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16501..E16508`)
```vetra
$struct: $state_recgftree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_recgftree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_recgftree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_recgftree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_recgftree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_recgftree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_recgftree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "recgf_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_recgftree_empty;
    $transition: ($from <- &$state_recgftree_empty,          $to <- &$state_recgftree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_recgftree_ingesting; }
    $transition: ($from <- &$state_recgftree_ingesting,      $to <- &$state_recgftree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_recgftree_canonicalizing; }
    $transition: ($from <- &$state_recgftree_canonicalizing, $to <- &$state_recgftree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_recgftree_phf_building; }
    $transition: ($from <- &$state_recgftree_phf_building,   $to <- &$state_recgftree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_recgftree_frozen_ready; }
    $transition: ($from <- &$state_recgftree_empty,          $to <- &$state_recgftree_mmap_readonly,  $guard <- (vrecgf_opened == true))            { $current_state <- &$state_recgftree_mmap_readonly; }
    $transition: ($from <- &$state_recgftree_mmap_readonly,  $to <- &$state_recgftree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_recgftree_corrupted; }
}
$struct: RecgfRuleNotFound        { u32 code <- 16501u; str error_id <- "E16501"; str head; str message; }
$struct: RecgfOutsideValidity     { u32 code <- 16502u; str error_id <- "E16502"; u32 leaf; str validity_note; str message; }
$struct: RecgfCatalogCorruptError { u32 code <- 16508u; str error_id <- "E16508"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { RecgfLeafHot, RecgfBranchRecord, RecgfLeafCold,
               $state_recgftree_empty, $state_recgftree_ingesting, $state_recgftree_canonicalizing, $state_recgftree_phf_building, $state_recgftree_frozen_ready, $state_recgftree_mmap_readonly, $state_recgftree_corrupted,
               RecgfRuleNotFound, RecgfOutsideValidity, RecgfCatalogCorruptError },
    $stmac:  { recgf_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`recurrence-relations-generating-functions.md`](./recurrence-relations-generating-functions.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **GENERATING FUNCTION FOUNDATIONS, OPERATION TABLES AND TRANSFORMS OF SEQUENCES** | 0 | 96 | 96 |
| P01.C01 | Formal power series: ring structure, topology and composition | 0 | 16 | 16 |
| P01.C02 | Operations on ordinary generating functions (a_n <-> A(x), b_n <-> B(x)) | 16 | 57 | 41 |
| P01.C03 | Dirichlet, Lambert and Bell generating functions | 57 | 87 | 30 |
| P01.C04 | Other generating-function types and conversions | 87 | 96 | 9 |
| **P02** | **SEQUENCE TRANSFORMS AND RIORDAN ARRAYS** | 96 | 113 | 17 |
| P02.C01 | Sequence transforms: binomial, Euler, Stirling and boustrophedon | 96 | 107 | 11 |
| P02.C02 | Riordan arrays and the Riordan group | 107 | 113 | 6 |
| **P03** | **GENERATING FUNCTION TABLES OF STANDARD SEQUENCES** | 113 | 195 | 82 |
| P03.C01 | Generating functions of polynomial, linear-recurrent and rational type | 113 | 142 | 29 |
| P03.C02 | Algebraic generating functions of standard sequences | 142 | 154 | 12 |
| P03.C03 | Partition and q-product generating functions | 154 | 163 | 9 |
| P03.C04 | Exponential generating functions of standard sequences | 163 | 195 | 32 |
| **P04** | **RECURRENCE SOLUTION METHODS: CONSTANT COEFFICIENTS, CLOSURE AND SPECIAL EQUATIONS** | 195 | 224 | 29 |
| P04.C01 | Solving constant-coefficient recurrences by generating functions | 195 | 217 | 22 |
| P04.C02 | Nonlinear and special recurrences with exact solution | 217 | 224 | 7 |
| **P05** | **DIVIDE-AND-CONQUER RECURRENCES: MASTER THEOREM AND AKRA-BAZZI** | 224 | 258 | 34 |
| P05.C01 | Master theorem: full statement, edge cases and extensions beyond the standard three cases | 224 | 236 | 12 |
| P05.C02 | Akra-Bazzi method: statement, constants and checked examples | 236 | 245 | 9 |
| P05.C03 | Exact solutions of binary-digit divide-and-conquer recurrences | 245 | 253 | 8 |
| P05.C04 | Master theorem: gap region, subtractive and rounding facts | 253 | 258 | 5 |
| **P06** | **SYMBOLIC METHOD OF FLAJOLET-SEDGEWICK: UNLABELLED AND LABELLED CONSTRUCTIONS** | 258 | 307 | 49 |
| P06.C01 | Constructions on unlabelled classes: ordinary generating function rules | 258 | 270 | 12 |
| P06.C02 | Unlabelled specifications: standard classes | 270 | 282 | 12 |
| P06.C03 | Constructions on labelled classes: exponential generating function rules | 282 | 293 | 11 |
| P06.C04 | Labelled specifications: standard classes | 293 | 307 | 14 |
| **P07** | **LAGRANGE INVERSION AND ALGEBRAIC GENERATING FUNCTIONS** | 307 | 335 | 28 |
| P07.C01 | Lagrange inversion: all standard forms with checked examples | 307 | 323 | 16 |
| P07.C02 | Algebraic generating functions: definitions, minimal polynomials and structure | 323 | 335 | 12 |
| **P08** | **HOLONOMIC FUNCTIONS AND P-RECURSIVE SEQUENCES** | 335 | 376 | 41 |
| P08.C01 | Holonomic (D-finite) functions and P-recursive sequences: definitions and closure | 335 | 352 | 17 |
| P08.C02 | Recurrences and differential equations found by exact guessing | 352 | 376 | 24 |
| **P09** | **HOLONOMIC ALGORITHMS** | 376 | 394 | 18 |
| P09.C01 | Algorithms for holonomic sequences and functions | 376 | 394 | 18 |
| **P10** | **HANKEL DETERMINANTS, PADE APPROXIMANTS AND CONTINUED FRACTIONS** | 394 | 445 | 51 |
| P10.C01 | Hankel determinants and moment sequences | 394 | 421 | 27 |
| P10.C02 | Pade approximants, the Pade table and rational approximation | 421 | 432 | 11 |
| P10.C03 | Berlekamp-Massey, linear complexity and rational reconstruction | 432 | 438 | 6 |
| P10.C04 | Continued fractions of power series and orthogonal polynomials | 438 | 445 | 7 |
| **P11** | **LINEAR RECURRENCES OVER RINGS AND FINITE FIELDS** | 445 | 468 | 23 |
| P11.C01 | Linear recurring sequences over finite fields: minimal polynomial, period and complexity | 445 | 461 | 16 |
| P11.C02 | Computing the N-th term of a C-finite sequence: algorithms and costs | 461 | 468 | 7 |
| **P12** | **COMBINATORIAL SPECIES** | 468 | 487 | 19 |
| P12.C01 | Combinatorial species: definitions and operations | 468 | 487 | 19 |
| **P13** | **Q-SERIES, PARTITION GENERATING FUNCTIONS AND MODULAR GENERATING FUNCTIONS** | 487 | 512 | 25 |
| P13.C01 | q-Pochhammer symbols and basic identities | 487 | 496 | 9 |
| P13.C02 | Partition generating functions and classical identities | 496 | 508 | 12 |
| P13.C03 | Modular and theta series generating functions | 508 | 512 | 4 |
| **P14** | **ASYMPTOTIC TRANSFER AND COEFFICIENT-ASYMPTOTIC POINTERS FOR GENERATING FUNCTIONS** | 512 | 520 | 8 |
| P14.C01 | Transfer rules from singularity type to coefficient growth | 512 | 520 | 8 |
| **P15** | **GENERATING FUNCTION TABLES OF NAMED SEQUENCES: SECOND SERIES** | 520 | 588 | 68 |
| P15.C01 | Further linear-recurrent, figurate and Fibonacci-derived generating functions | 520 | 588 | 68 |
| **P16** | **WORKED SEQUENCE TRANSFORMS, LAMBERT AND DIRICHLET SERIES, BIVARIATE GENERATING FUNCTIONS AND RIORDAN ARRAY MATRICES** | 588 | 659 | 71 |
| P16.C01 | Worked sequence transforms with computed outputs | 588 | 659 | 71 |
| **P17** | **SYMBOLIC METHOD COUNTED CLASSES, NECKLACES, TREES AND WORD ENUMERATION** | 659 | 702 | 43 |
| P17.C01 | Symbolic method: further constructions and counted classes with brute-force or exact checks | 659 | 702 | 43 |
| **P18** | **DIVIDE-AND-CONQUER RECURRENCES: EXACT SOLUTIONS AND NAMED ALGORITHMS** | 702 | 738 | 36 |
| P18.C01 | Exact divide-and-conquer recurrence solutions with floors, ceilings and named algorithms | 702 | 738 | 36 |
| **P19** | **HOLONOMIC SEQUENCE TABLES AND LAGRANGE INVERSION WORKED CASES** | 738 | 772 | 34 |
| P19.C01 | Named holonomic sequences with checked recurrences (polynomial coefficients, orders and degrees) | 738 | 761 | 23 |
| P19.C02 | Lagrange inversion and algebraic coefficient cases with exact series checks | 761 | 772 | 11 |
| **P20** | **HANKEL VALUES, CONTINUED FRACTIONS, PADE VALUES AND PERIOD TABLES** | 772 | 812 | 40 |
| P20.C01 | Hankel determinant values and continued-fraction coefficients for further named sequences | 772 | 787 | 15 |
| P20.C02 | Stieltjes continued fractions, Pade approximants and orders of known tables | 787 | 799 | 12 |
| P20.C03 | Pisano and related periods with computed tables | 799 | 812 | 13 |
| **P21** | **TRANSFER-MATRIX, TILING AND FORBIDDEN-PATTERN TABLES** | 812 | 840 | 28 |
| P21.C01 | Transfer-matrix and tiling tables with brute-force and recurrence checks | 812 | 840 | 28 |
| **P22** | **WORKED RECURRENCES AND IDENTITY TABLES WITH VERIFIED CLOSED FORMS** | 840 | 861 | 21 |
| P22.C01 | Named recurrences with closed forms (each closed form checked against the recurrence for n < 40) | 840 | 861 | 21 |
| **P23** | **FALLBACK AND APPROXIMATION METHODS: RECURRENCES AND GENERATING FUNCTIONS** | 861 | 938 | 77 |
| P23.C01 | Diagnosis: choosing a method when no catalog formula applies | 861 | 865 | 4 |
| P23.C02 | Numerical coefficient extraction: Cauchy integral, FFT and saddle point | 865 | 871 | 6 |
| P23.C03 | Newton iteration and power series arithmetic | 871 | 877 | 6 |
| P23.C04 | Recurrence guessing, fast linear algebra and verification | 877 | 883 | 6 |
| P23.C05 | Rigorous error bounds for series, coefficients and tails | 883 | 889 | 6 |
| P23.C06 | Borel, Pade and other resummation of divergent or slowly convergent series | 889 | 897 | 8 |
| P23.C07 | Fast evaluation of P-recursive sequences: binary splitting and baby-step giant-step | 897 | 905 | 8 |
| P23.C08 | Series methods: when exact methods fail | 905 | 910 | 5 |
| P23.C09 | Stochastic and generating-function sampling methods | 910 | 913 | 3 |
| P23.C10 | Approximation by simpler functions and cross-references | 913 | 919 | 6 |
| P23.C11 | Certification, failure modes and diagnostics | 919 | 923 | 4 |
| P23.C12 | Further fallback methods for coefficients, composition and unknown generating functions | 923 | 938 | 15 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `recurrence-relations-generating-functions.md`, 1288 lines, SHA-256 `096ee78fef5e1e3d71d37d87d78a560810eb5981e2b8e1bc9546961fe7db1ea4` |
| Table rows parsed | 550 |
| Rule lines parsed | 388 |
| **Leaves emitted below** | **938** |
| Source pipe-lines accounted for | 643 = 550 rows + 388 rule rows + 24 header rows + 24 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 938 of 938 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — GENERATING FUNCTION FOUNDATIONS, OPERATION TABLES AND TRANSFORMS OF SEQUENCES  (leaves 0..95)


#### P01.C01 Formal power series: ring structure, topology and composition  (leaves 0..15, 16 leaves)

> Scope: Recurrence relations and generating functions: formal and analytic generating functions (ordinary, exponential, Poisson, Dirichlet, Lambert, Bell, bivariate), operation and transform tables, Riordan arrays, GF tables of standard sequences, solution methods for recurrences (characteristic, generating-function, transfer-matrix, summation-factor, iteration), C-finite closure properties, divide-and-conquer recurrences (master theorem, Akra-Bazzi, exact digit-sum solutions), the Flajolet-Sedgewick symbolic method (labelled and unlabelled constructions, exp-log and implicit schemas), algebraic generating functions and Lagrange inversion in all its forms, holonomic (D-finite, P-recursive) sequences with closure properties and algorithms, Hankel determinants, Pade approximants and continued fractions, linear recurrences over rings and finite fields (periods, Berlekamp-Massey, fast N-th term, Skolem-Mahler-Lech), combinatorial species, q-series and partition identities, asymptotic transfer pointers, and a fallback part on numerical coefficient extraction, power-series Newton iteration, recurrence guessing, rigorous bounds, Pade/Borel resummation and fast P-recursive evaluation.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `3dae6c58` | `Rule` | `Formal Power Series Ring` | `K[[x]] of sequences (a_n) with the Cauchy product (a*b)_n = sum_(k=0..n) a_k*b_(n-k) is a commutative ring with unit for any commutative ring K; it is an integral domain iff K is; the sequence-to-series map is a bijection, so a formal GF determines the sequence and conversely` |
| 1 | `e5a54696` | `Rule` | `Units of K[[x]]` | `A = sum a_n*x**n is invertible in K[[x]] iff a_0 is a unit of K; the inverse B satisfies b_0 = 1/a_0 and b_n = -(1/a_0)*sum_(k=1..n) a_k*b_(n-k) (n >= 1); over a field the non-units are exactly the multiples of x` |
| 2 | `2684d98f` | `Rule` | `x-adic Valuation and Metric` | `val(A) = min{n : a_n != 0} (val(0) = inf) satisfies val(A*B) = val(A) + val(B) over a domain and val(A+B) >= min(val(A), val(B)); d(A,B) = 2**(-val(A-B)) makes K[[x]] a complete ultrametric space` |
| 3 | `14293b72` | `Rule` | `Convergence of Infinite Sums and Products: sum_k A_k exists in K[[x]] iff val(A_k)` | `inf; prod_k (1 + A_k) exists iff val(A_k) -> inf (A_k with A_k(0) = 0); e.g. prod_(n>=1) (1 - x**n) and sum_(n>=0) x**n/(1-x)**(n+1) are well defined` |
| 4 | `8c1ef95a` | `Rule` | `Composition Condition` | `A(B(x)) is defined in K[[x]] iff b_0 = 0 or A is a polynomial; then [x**n] A(B) involves only a_0..a_n; (A o B) o C = A o (B o C) and A o B has valuation val(A)*val(B)` |
| 5 | `1106e06f` | `Rule` | `Formal Derivative` | `D A = sum_(n>=1) n*a_n*x**(n-1) is a derivation (Leibniz and chain rule hold); ker D = K in characteristic 0 but ker D contains x**p in characteristic p, and formal integration needs division by n, so it is unavailable over Z or GF(p)` |
| 6 | `21309d52` | `Rule` | `Power Series Exponential and Logarithm` | `For K containing Q: exp(A) = sum A**k/k! exists iff a_0 = 0, log(1+A) = sum_(k>=1) (-1)**(k-1)*A**k/k exists iff a_0 = 0, exp(log(1+A)) = 1 + A, log(exp A) = A, exp(A+B) = exp(A)*exp(B), and D exp(A) = (D A)*exp(A)` |
| 7 | `1c5b9056` | `Rule` | `Exponential Recurrence` | `If E = exp(A) with a_0 = 0 then n*e_n = sum_(k=1..n) k*a_k*e_(n-k), e_0 = 1 (machine-checked on a random integer series); log(F) with f_0 = 1 has n*l_n = n*f_n - sum_(k=1..n-1) k*l_k*f_(n-k)` |
| 8 | `70d40ddb` | `Rule` | `Miller Power Recurrence` | `For F with f_0 = 1 and any exponent alpha in K (Q in K): c = F**alpha has c_0 = 1 and n*c_n = sum_(k=1..n) (alpha*k - (n-k))*f_k*c_(n-k), an O(n**2) algorithm giving all coefficients of F**alpha (J. C. P. Miller; machine-checked for alpha = 3, 1/2, -2/3)` |
| 9 | `f86b054f` | `Rule` | `Square Root of a Series` | `S = sqrt(F) with f_0 = 1 is the unique series with S**2 = F and s_0 = 1: s_n = (f_n - sum_(k=1..n-1) s_k*s_(n-k))/2; for f_0 not a square the square root does not exist in K[[x]]` |
| 10 | `4cd3fdd6` | `Rule` | `Newton Iteration for Reciprocal and Square Root` | `G_(2m) = G_m*(2 - F*G_m) mod x**(2m) doubles the correct coefficients of 1/F; H_(2m) = (H_m + F/H_m)/2 mod x**(2m) does the same for sqrt(F); total cost O(M(n)) with M(n) the cost of multiplying length-n series (about 3M(n) for reciprocal, 2.33M(n) to 4M(n) for sqrt)` |
| 11 | `01954f03` | `Rule` | `Coefficient Extraction Operator` | `[x**n] A(x) = a_n; [x**n] x**k*A = [x**(n-k)] A; [x**n] A(x)/(1-x) = sum_(k<=n) a_k; [x**n] A(c*x) = c**n*a_n; analytically [x**n] A = (1/(2*pi*i))*contour_integral A(z)/z**(n+1) dz around 0 inside the disc of convergence` |
| 12 | `57d5f923` | `Rule` | `Radius of Convergence` | `The OGF of (a_n) over C converges for abs(x) < 1/limsup abs(a_n)**(1/n) (Cauchy-Hadamard) and the radius equals the distance to the nearest singularity of the analytic continuation of A, so a_n = rho**(-n) times subexponential factors with rho the radius` |
| 13 | `a82efe15` | `Rule` | `Pringsheim Theorem` | `If all a_n >= 0 and the radius of convergence is rho < inf, then x = rho is a singularity of A (not analytically continuable to a neighbourhood of rho); hence the dominant singularity of a counting GF lies on the positive real axis` |
| 14 | `2316eb4d` | `Rule` | `Analytic versus Formal Identities` | `An identity between formal series that holds coefficientwise holds as an identity of analytic functions on the common disc of convergence; conversely an identity of analytic functions near 0 gives an identity of formal series (identity theorem); divergent series such as sum n!*x**n are legitimate formal GFs` |
| 15 | `b7847e51` | `Rule` | `Reversion of a Series` | `If F has f_0 = 0 and f_1 invertible there is a unique G with F(G(x)) = G(F(x)) = x (compositional inverse); the first coefficients are g_1 = 1/f_1, g_2 = -f_2/f_1**3, g_3 = (2*f_2**2 - f_1*f_3)/f_1**5 (machine-checked); coefficients in closed form follow from Lagrange inversion` |


#### P01.C02 Operations on ordinary generating functions (a_n <-> A(x), b_n <-> B(x))  (leaves 16..56, 41 leaves)

| ord | key | kind | expression | Effect on the OGF A(x) = sum a_n*x**n (each row machine-checked on random integer sequences) |
|---:|:---|:---|:---|:---|
| | | | **Index and weight operations** | |
| 16 | `b640dce0` | `Row` | `a_(n+1) (left shift)` | `(A(x) - a_0)/x` |
| 17 | `39237035` | `Row` | `a_(n+k) (k-fold left shift)` | `(A(x) - a_0 - a_1*x - ... - a_(k-1)*x**(k-1))/x**k` |
| 18 | `06f49a53` | `Row` | `a_(n-k), zero for n < k (right shift)` | `x**k*A(x)` |
| 19 | `09cd69b9` | `Row` | `n*a_n` | `x*A'(x)` |
| 20 | `792c98b1` | `Row` | `n**2*a_n` | `x*A'(x) + x**2*A''(x)` |
| 21 | `80b8bd36` | `Row` | `n(n-1)...(n-k+1)*a_n (falling factorial weight)` | `x**k*A**(k)(x)` |
| 22 | `091a64b8` | `Row` | `n**k*a_n via Stirling numbers` | `sum_(j=0..k) S(k,j)*x**j*A**(j)(x) (S = Stirling numbers of the second kind; equivalently (x*D)**k A)` |
| 23 | `5624db97` | `Row` | `a_n/(n+1)` | `(1/x)*integral(0..x) A(t) dt` |
| 24 | `9c835c16` | `Row` | `a_(n-1)/n for n >= 1` | `integral(0..x) A(t) dt` |
| 25 | `1b15b9d0` | `Row` | `c**n*a_n` | `A(c*x)` |
| 26 | `0a64b556` | `Row` | `(-1)**n*a_n` | `A(-x)` |
| | | | **Summation and convolution operations** | |
| 27 | `469bb78d` | `Row` | `partial sums s_n = sum_(k=0..n) a_k` | `A(x)/(1-x)` |
| 28 | `a0a485ff` | `Row` | `backward differences a_n - a_(n-1) (a_(-1) = 0)` | `(1 - x)*A(x)` |
| 29 | `29f38e73` | `Row` | `k-th backward difference` | `(1 - x)**k*A(x)` |
| 30 | `0f6080ed` | `Row` | `alternating partial sums sum_k (-1)**(n-k)*a_k` | `A(x)/(1 + x)` |
| 31 | `f1ebd5b9` | `Row` | `geometric smoothing sum_k r**(n-k)*a_k` | `A(x)/(1 - r*x)` |
| 32 | `e296bbeb` | `Row` | `weighted sums sum_(k<=n) k*a_k` | `x*A'(x)/(1-x)` |
| 33 | `155dc22e` | `Row` | `convolution c_n = sum_(k=0..n) a_k*b_(n-k)` | `A(x)*B(x)` |
| 34 | `422693d2` | `Row` | `convolution power (a*a*...*a)_n with k factors` | `A(x)**k` |
| 35 | `bcbf0be3` | `Row` | `even part a_n for n even, 0 for n odd` | `(A(x) + A(-x))/2` |
| 36 | `38fe79d3` | `Row` | `a_(n/k) for k \| n, else 0 (stretching)` | `A(x**k)` |
| | | | **Subsequence and substitution operations** | |
| 37 | `af32f35a` | `Row` | `multisection a_(k*n+r) (here k=3, r=1)` | `(1/k)*sum_(j=0..k-1) w**(-j*r)*A(w**j*x**(1/k))/x**(r/k) with w = e**(2*pi*i/k), then x**(1/k) -> x` |
| 38 | `1018d879` | `Row` | `binomial transform b_n = sum_k C(n,k)*a_k` | `A(x/(1-x))/(1-x)` |
| 39 | `d5c806b4` | `Row` | `alternating binomial transform sum_k (-1)**k*C(n,k)*a_k` | `A(-x/(1-x))/(1-x)` |
| 40 | `e6397d45` | `Row` | `shifted binomial sums sum_k C(n+m,k+m)*a_k (m=2)` | `A(x/(1-x))/(1-x)**(m+1)` |
| | | | **Shifts, products and binomial-type transforms** | |
| 41 | `b640dce0` | `Row` | `a_(n+1) (left shift)` | `A'(x)` |
| 42 | `09cd69b9` | `Row` | `n*a_n` | `x*A'(x)` |
| 43 | `e0ccdafa` | `Row` | `binomial convolution c_n = sum_k C(n,k)*a_k*b_(n-k)` | `A(x)*B(x)` |
| 44 | `c8da97f3` | `Row` | `binomial transform sum_k C(n,k)*a_k` | `e**x*A(x)` |
| 45 | `7ce9dc01` | `Row` | `inverse binomial transform sum_k (-1)**(n-k)*C(n,k)*a_k` | `e**(-x)*A(x)` |
| 46 | `9c4ae33a` | `Row` | `Stirling transform of the second kind sum_k S(n,k)*a_k` | `A(e**x - 1)` |
| | | | **Stirling, Lah and Faa di Bruno operations** | |
| 47 | `2d057623` | `Row` | `Stirling transform of the first kind (signed) sum_k s(n,k)*a_k` | `A(log(1+x))` |
| 48 | `bb779ef1` | `Row` | `unsigned Stirling transform of the first kind sum_k c(n,k)*a_k` | `A(-log(1-x))` |
| 49 | `c86bda76` | `Row` | `Lah transform sum_k L(n,k)*a_k with L(n,k) = C(n-1,k-1)*n!/k!` | `A(x/(1-x))` |
| 50 | `c956f53c` | `Row` | `exponential of an EGF E = exp(A), a_0 = 0 (e_(n+1) = sum_k C(n,k)*a_(k+1)*e_(n-k))` | `set partitions with block weights: e_n = sum over partitions of [n] of prod a_(block size); E' = A'*E` |
| 51 | `1df11da9` | `Row` | `reciprocal 1/A with a_0 = 1: sum_k C(n,k)*a_k*r_(n-k) = 0 for n >= 1` | `r_n = -sum_(k=1..n) C(n,k)*a_k*r_(n-k)` |
| | | | **Borel and Poisson relations** | |
| 52 | `8f31bff4` | `Row` | `composition A(B(x)) with b_0 = 0 (Faa di Bruno)` | `n-th coefficient sum_k a_k*B_(n,k)(b_1,b_2,...) with partial Bell polynomials B_(n,k); e.g. [x**4/4!] = a_1*b_4 + a_2*(4*b_1*b_3 + 3*b_2**2) + 6*a_3*b_1**2*b_2 + a_4*b_1**4` |
| 53 | `9e260477` | `Row` | `Borel-Laplace relation between OGF and EGF` | `sum a_n*x**n = integral(0..inf) e**(-t)*A_egf(x*t) dt as formal series (termwise integral(0..inf) t**n*e**(-t) dt = n!); the EGF is the Borel transform of the OGF` |
| 54 | `888634a5` | `Row` | `Poisson transform e**(-x)*A(x)` | `sum_n a_n*x**n*e**(-x)/n! generates the inverse binomial transform; the Poisson GF of (a_n) is the EGF of (sum_k (-1)**(n-k)*C(n,k)*a_k)` |
| 55 | `07ec435d` | `Row` | `EGF product of the labelled product of classes` | `number of ways to split [n] into an ordered pair (S, [n]-S) with structure of type A on S and B on the complement is sum_k C(n,k)*a_k*b_(n-k)` |
| 56 | `c6df1f1e` | `Row` | `Sequences c_n = sum over k of multinomial(n; k_1..k_m)*a_(k_1)*...*a_(k_m)` | `EGF A(x)**m (m-fold labelled product); the number of surjections-type counts: A = e**x - 1 gives m!*S(n,m)` |


#### P01.C03 Dirichlet, Lambert and Bell generating functions  (leaves 57..86, 30 leaves)

| ord | key | kind | expression | Dirichlet series DG(a;s) (Re(s) > abscissa of absolute convergence; each identity machine-checked as a Dirichlet convolution identity for n < 120) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 57 | `6906dda4` | `Rule` | `Dirichlet Series Generating Function` | `DG(a;s) = sum_(n>=1) a_n/n**s; DG(a)*DG(b) = DG(a*b) with Dirichlet convolution (a*b)_n = sum_(d\|n) a_d*b_(n/d); a_n*n**k <-> DG(a; s-k); a_n*log n <-> -DG'(a;s); uniqueness: equal Dirichlet series on a half plane have equal coefficients` |
| 58 | `78d94d49` | `Rule` | `Abscissae of Dirichlet Series` | `A Dirichlet series has abscissa of convergence sigma_c and of absolute convergence sigma_a with sigma_c <= sigma_a <= sigma_c + 1 (both are bounds for the half plane Re(s) > sigma); sigma_a = limsup log(sum_(n<=x) abs(a_n))/log x when the series diverges at s = 0` |
| 59 | `6f8fad2b` | `Rule` | `Perron Formula` | `For x > 0 not an integer and c > sigma_a: sum_(n<=x) a_n = (1/(2*pi*i))*integral(c-i*inf..c+i*inf) DG(a;s)*x**s/s ds (conditionally, as a limit of truncated integrals); with the half weight at an integer jump; the standard route from a Dirichlet GF to summatory function asymptotics` |
| 60 | `032df560` | `Rule` | `Euler Product for Multiplicative Coefficients` | `If a is multiplicative then DG(a;s) = prod_p sum_(k>=0) a_(p**k)*p**(-k*s) for Re(s) > sigma_a; completely multiplicative a gives prod_p 1/(1 - a_p*p**(-s)); the local factor in the variable x = p**(-s) is the Bell series BG_p(a;x) = sum_k a_(p**k)*x**k` |
| 61 | `faf85183` | `Rule` | `Lambert Series` | `LG(a;x) = sum_(n>=1) a_n*x**n/(1-x**n) = sum_(m>=1) b_m*x**m with b_m = sum_(d\|m) a_d (so a_m = sum_(d\|m) mu(m/d)*b_d by Mobius inversion); converges for abs(x) < 1 when sum a_n*x**n has radius >= 1 (e.g. a_n bounded)` |
| 62 | `1828c3d5` | `Rule` | `Lambert Series Divisor Identities` | `sum_(n>=1) x**n/(1-x**n) = sum d(m)*x**m, sum_(n>=1) n*x**n/(1-x**n) = sum sigma(m)*x**m, sum_(n>=1) phi(n)*x**n/(1-x**n) = x/(1-x)**2, sum_(n>=1) mu(n)*x**n/(1-x**n) = x (all coefficient identities machine-checked to index 100)` |
| 63 | `86d3aead` | `Rule` | `Sum of Two Squares Lambert Series` | `sum_(n>=1) chi_4(n)*x**n/(1-x**n) with chi_4 the non-principal character mod 4 has coefficients sum_(d\|m) chi_4(d) = r_2(m)/4 (Jacobi), where r_2(m) is the number of representations of m as an ordered sum of two integer squares (machine-checked for m < 100); hence theta_3(x)**2 = 1 + 4*sum chi_4(n)*x**n/(1-x**n)` |
| 64 | `74c7c8e5` | `Rule` | `Bell Series` | `BG_p(a;x) = sum_(k>=0) a_(p**k)*x**k for a prime p: for a = 1 it is 1/(1-x), for mu it is 1 - x, for phi it is (1-x)/(1-p*x), for sigma_k it is 1/((1-x)*(1-p**k*x)), for the identity n it is 1/(1-p*x), for Liouville lambda it is 1/(1+x), for the squarefree indicator it is 1 + x` |
| 65 | `0abc21ee` | `Rule` | `Dirichlet Convolution and Bell Series` | `For multiplicative f, g: BG_p(f*g;x) = BG_p(f;x)*BG_p(g;x) for every prime p; two multiplicative functions are equal iff their Bell series agree at every prime, which proves identities such as sigma_k = 1*id**k and phi = mu*id` |
| 66 | `c0ce8cd7` | `Rule` | `Dirichlet GF of Convolution Powers` | `DG(a;s)**m has coefficients (a*...*a)_n; for a = 1 it generates the m-fold divisor function d_m(n) = number of ordered factorisations n = n_1*...*n_m, with d_m(n) = prod_p C(e_p + m - 1, m - 1) for n = prod p**e_p` |
| | | | **Basic functions** | |
| 67 | `e2210143` | `Row` | `1 (constant)` | `zeta(s), Re(s) > 1` |
| 68 | `24ac7aae` | `Row` | `n**k` | `zeta(s-k), Re(s) > k+1` |
| 69 | `c523aaf9` | `Row` | `mu(n) Mobius` | `1/zeta(s), Re(s) > 1` |
| 70 | `131660cb` | `Row` | `abs(mu(n)) squarefree indicator` | `zeta(s)/zeta(2*s), Re(s) > 1` |
| 71 | `1fe0c488` | `Row` | `lambda(n) Liouville` | `zeta(2*s)/zeta(s), Re(s) > 1` |
| 72 | `994b07e1` | `Row` | `indicator of squares` | `zeta(2*s), Re(s) > 1/2` |
| 73 | `c1ef0ee9` | `Row` | `2**omega(n), omega = number of distinct primes` | `zeta(s)**2/zeta(2*s), Re(s) > 1` |
| | | | **Divisor-type and totient functions** | |
| 74 | `a0c19ea7` | `Row` | `d(n) = tau(n) number of divisors` | `zeta(s)**2, Re(s) > 1` |
| 75 | `691f9e52` | `Row` | `sigma_k(n) = sum_(d\\|n) d**k` | `zeta(s)*zeta(s-k), Re(s) > max(1, k+1)` |
| 76 | `73fe52a5` | `Row` | `phi(n) Euler totient` | `zeta(s-1)/zeta(s), Re(s) > 2` |
| 77 | `40da4611` | `Row` | `J_k(n) Jordan totient` | `zeta(s-k)/zeta(s), Re(s) > k+1` |
| 78 | `f40b0380` | `Row` | `sum_(d\\|n) mu(d)**2 f(n/d) (squarefree-weighted divisor sum)` | `zeta(s)*DG(f;s)/zeta(2*s)` |
| 79 | `ce273e7d` | `Row` | `d_m(n) m-fold divisor function` | `zeta(s)**m, Re(s) > 1` |
| 80 | `625f88ff` | `Row` | `sum_(d\\|n) f(d)` | `zeta(s)*DG(f;s)` |
| | | | **Logarithmic derivatives and characters** | |
| 81 | `cd10a330` | `Row` | `Lambda(n) von Mangoldt` | `-zeta'(s)/zeta(s), Re(s) > 1` |
| 82 | `ec02e62d` | `Row` | `log n` | `-zeta'(s), Re(s) > 1` |
| 83 | `21ad3d54` | `Row` | `chi(n) Dirichlet character mod q` | `L(s,chi), Re(s) > 1 (entire if chi is non-principal)` |
| 84 | `8abeb843` | `Row` | `chi(n)*mu(n)` | `1/L(s,chi)` |
| 85 | `5aa9efd2` | `Row` | `a_n = 1 for n odd, 0 for n even` | `(1 - 2**(-s))*zeta(s)` |
| 86 | `fe3c43a0` | `Row` | `eta alternating (-1)**(n-1)` | `(1 - 2**(1-s))*zeta(s), Re(s) > 0` |


#### P01.C04 Other generating-function types and conversions  (leaves 87..95, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 87 | `35626af7` | `Rule` | `Ordinary versus Exponential Choice` | `Use OGF when the structure is unlabelled or the recurrence is C-finite or the coefficients grow at most exponentially; use EGF for labelled structures (products are binomial convolutions) and when a_n ~ n!*rho**(-n); a sequence with a_n ~ (n!)**2 has no useful OGF or EGF and is treated by q-series or Borel-type methods` |
| 88 | `47bb1e19` | `Rule` | `Poisson and Borel Generating Functions: Poisson GF PG(a;x) = e**(-x)*sum a_n*x**n/n!; ordinary and exponential GFs relate by the Borel transform B(OGF)(x) = sum a_n*x**n/n! and the Laplace-Borel integral; the binomial-weighted GF sum a_n*x**n/(1-x)**(n+1) transforms a_n` | `sum C(n,k)*a_k` |
| 89 | `25be36b3` | `Rule` | `Generating Function of Orthogonal Type` | `sum_n a_n*P_n(t)*x**n with P_n an orthogonal polynomial family (Legendre, Chebyshev, Hermite) is the generating function of a_n against that family; basic cases: sum P_n(t)*x**n = 1/sqrt(1 - 2*t*x + x**2) (Legendre), sum T_n(t)*x**n = (1 - t*x)/(1 - 2*t*x + x**2), sum H_n(t)*x**n/n! = e**(2*t*x - x**2)` |
| 90 | `86591074` | `Rule` | `Bivariate Generating Function` | `F(x,y) = sum_(n,k) f(n,k)*x**n*y**k; marginal coefficient extraction [x**n] F(x,1) = sum_k f(n,k); moments of a statistic: dF/dy at y = 1 gives sum_k k*f(n,k); mean = [x**n] F_y(x,1)/[x**n] F(x,1) and variance from F_yy` |
| 91 | `263f34f4` | `Rule` | `Probability Generating Function` | `p_X(z) = E[z**X] = sum P(X=n) z**n has p_X(1) = 1, mean p_X'(1), variance p_X''(1) + p_X'(1) - p_X'(1)**2, factorial moments p_X^(k)(1); the PGF of an independent sum is the product; of a random sum S_N = X_1 + ... + X_N is p_N(p_X(z))` |
| 92 | `7b0a7935` | `Rule` | `Moment and Cumulant Generating Function` | `M_X(t) = E[e**(t*X)] is the EGF of the moments E[X**n]; K_X(t) = log M_X(t) is the EGF of the cumulants, so moment-cumulant relations are the exponential formula m_n = sum over set partitions of [n] of prod kappa_(block sizes)` |
| 93 | `a5cc8d7c` | `Rule` | `Diagonal of a Rational Function` | `For rational F(x,y) = P/Q in two variables the diagonal sum_n f(n,n)*x**n is algebraic (Furstenberg); for rational functions in three or more variables the diagonal is D-finite but in general not algebraic (Lipshitz); example: diagonal of 1/(1-x-y) is 1/sqrt(1-4*x)` |
| 94 | `6d8f6b05` | `Rule` | `Hadamard Product Closure` | `The Hadamard product sum a_n*b_n*x**n of two rational GFs is rational (of order at most the product of the orders), of a rational and an algebraic GF is algebraic, of two algebraic GFs is D-finite but in general not algebraic (example: 1/sqrt(1-4x) with itself gives sum C(2n,n)**2 x**n, a D-finite non-algebraic series)` |
| 95 | `a95bdf22` | `Rule` | `q-Exponential Generating Functions: sum_n a_n*q**(n*(n-1)/2)*x**n/(q;q)_n are q-exponential generating functions (see q-series part); at q` | `1 they become ordinary EGFs sum a_n*x**n/n!` |


### Part P02 — SEQUENCE TRANSFORMS AND RIORDAN ARRAYS  (leaves 96..112)


#### P02.C01 Sequence transforms: binomial, Euler, Stirling and boustrophedon  (leaves 96..106, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 96 | `e9b6b9cd` | `Rule` | `Binomial Transform: b_n = sum_(k=0..n) C(n,k)*a_k has OGF A(x/(1-x))/(1-x) and EGF e**x*A(x); it is an involution up to sign: a_n = sum (-1)**(n-k)*C(n,k)*b_k; examples checked: F_n` | `F_(2n), 2**n -> 3**n, 1 -> 2**n, n -> n*2**(n-1)` |
| 97 | `0dd04491` | `Rule` | `Binomial Transform Invariants` | `The binomial transform fixes the Hankel determinants det(a_(i+j))_(0<=i,j<n) and the Hankel determinants of the shifted sequence, and maps the Fibonacci numbers to F_(2n), the Lucas numbers to L_(2n) and the Catalan-like sequences to their binomial companions (Sloane and Wilf; Hankel invariance machine-checked in the Hankel part)` |
| 98 | `f50aa09f` | `Rule` | `INVERT Transform: b` | `c with 1 + C(x) = 1/(1 - B(x)) where B(x) = sum_(n>=1) b_n*x**n; c_n counts ordered sequences of blocks of sizes with b-weights (compositions weighted by b); b = (1,1,1,...) gives 1,2,4,8,...; b = (1,1,0,0,...) gives the Fibonacci numbers 1,1,2,3,5,8 (machine-checked)` |
| 99 | `969b5fc6` | `Rule` | `Euler Transform: b` | `c with sum c_n*x**n = prod_(n>=1) (1 - x**n)**(-b_n) = exp(sum_(k>=1) B(x**k)/k); counts multisets of connected structures (b_n = number of connected structures of size n); b = 1,1,1,... gives partitions 1,1,2,3,5,7,11,15,22,30,42; b = rooted trees 1,1,2,4,9,20,48,115 gives A000081 (machine-checked)` |
| 100 | `0d6a054b` | `Rule` | `Weigh and Inverse Euler Transform` | `The inverse Euler transform recovers b_n from c: with L = x*C'/C = sum l_n*x**n, l_n = sum_(d\|n) d*b_d, hence b_n = (1/n)*sum_(d\|n) mu(n/d)*l_d; used to get the number of connected objects from the number of all objects` |
| 101 | `3415148c` | `Rule` | `Mobius Transform` | `b_n = sum_(d\|n) a_d (a = Dirichlet convolution of a with 1), equivalently the Lambert-series coefficient relation; inverse a_n = sum_(d\|n) mu(n/d)*b_d; the Dirichlet GF multiplies by zeta(s)` |
| 102 | `fc029897` | `Rule` | `Stirling Transforms: b_n = sum_k S(n,k)*a_k has EGF A(e**x - 1) (Stirling of the second kind) and inverse b_n` | `a_n = sum_k s(n,k)*b_k with signed Stirling numbers of the first kind, EGF A(log(1+x)); a = 1,1,1,... gives the Bell numbers 1,1,2,5,15,52,203,877 (machine-checked)` |
| 103 | `7012adea` | `Rule` | `Lah Transform` | `b_n = sum_k L(n,k)*a_k with L(n,k) = C(n-1,k-1)*n!/k! has EGF A(x/(1-x)); the transform of all ones gives 1,1,3,13,73,501,4051 (A000262, sets of lists; machine-checked); L is its own inverse up to the sign (-1)**(n-k)` |
| 104 | `db17b19f` | `Rule` | `Boustrophedon Transform` | `b_n = sum over the zigzag triangle: T(n,0) = a_n, T(n,k) = T(n,k-1) + T(n-1,n-k), b_n = T(n,n); EGF B(x) = (sec x + tan x)*A(x); a = 1,0,0,... gives the Euler zigzag numbers 1,1,1,2,5,16,61,272,1385,7936 (machine-checked)` |
| 105 | `c41f3fa8` | `Rule` | `Catalan and Ballot Transform` | `The Riordan array (C(x), x*C(x)) with C = (1 - sqrt(1-4x))/(2x) has entries (k+1)/(n+1)*C(2n-k,n) (Catalan triangle, machine-checked for n < 10) and row sums C(x)**2 coefficients, i.e. Catalan numbers C_(n+1)` |
| 106 | `6c58df93` | `Rule` | `Compositions with Prescribed Parts` | `Number of compositions of n into parts from a set S has OGF 1/(1 - sum_(s in S) x**s); S = {1,2} gives Fibonacci 1,1,2,3,5,8,...; S = {1,3} gives 1,1,1,2,3,4,6,9,13,19 (machine-checked); S = all positive integers gives 2**(n-1)` |


#### P02.C02 Riordan arrays and the Riordan group  (leaves 107..112, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 107 | `6a428f5c` | `Rule` | `Riordan Array Definition` | `R = (g(x), f(x)) with g(0) = 1, f(0) = 0, f'(0) != 0 is the infinite lower triangular matrix whose k-th column has OGF g(x)*f(x)**k; the Pascal triangle is (1/(1-x), x/(1-x)) and the Catalan triangle (C(x), x*C(x)) (machine-checked entries)` |
| 108 | `0572be3a` | `Rule` | `Fundamental Theorem of Riordan Arrays` | `Applying R = (g, f) to the sequence (a_k): sum_k R(n,k)*a_k = [x**n] g(x)*A(f(x)); hence row sums are g/(1-f), alternating row sums g/(1+f), and the sequence of row-polynomial values at t is g/(1 - t*f) (machine-checked on a random array)` |
| 109 | `945e4159` | `Rule` | `Riordan Group Product and Inverse` | `(g,f)*(h,l) = (g*(h o f), l o f) is the matrix product (machine-checked on random arrays); the identity is (1,x); the inverse of (g,f) is (1/(g o fbar), fbar) with fbar the compositional inverse of f (machine-checked); the set of Riordan arrays is a group isomorphic to a semidirect product` |
| 110 | `62d1448e` | `Rule` | `Appell, Lagrange and Bell Subgroups` | `Appell arrays (g, x) are Toeplitz and form an abelian subgroup; Lagrange arrays (1, f) (or (f'/..) variants) are the substitution subgroup; Bell arrays (g, x*g) form a subgroup whose elements are determined by the A-sequence and Z-sequence characterisation below; checked: a Bell array has R(n,k) = [x**(n-k)] g(x)**(k+1)` |
| 111 | `e7ec366b` | `Rule` | `A-sequence and Z-sequence` | `A proper Riordan array (g,f) has A(x) with f = x*A(f) (A = x/fbar) and Z(x) with g = 1/(1 - x*Z(f)); then R(n+1,k+1) = sum_(j>=0) A_j*R(n,k+j) and R(n+1,0) = sum_j Z_j*R(n,j), which determine every entry from the sequences A and Z (Rogers)` |
| 112 | `51705d87` | `Rule` | `Stirling Arrays as Exponential Riordan Arrays` | `In the exponential variant the matrix [n!/k! * ...] is replaced by n!*[x**n] g(x)*f(x)**k/k!; the Stirling numbers of the second kind are (1, e**x - 1) and the unsigned first kind (1, -log(1-x)), Lah numbers (1, x/(1-x)), the Pascal triangle (e**x, x)` |


### Part P03 — GENERATING FUNCTION TABLES OF STANDARD SEQUENCES  (leaves 113..194)


#### P03.C01 Generating functions of polynomial, linear-recurrent and rational type  (leaves 113..141, 29 leaves)

| ord | key | kind | expression | Generating function and first terms (OGF; every row machine-checked against the defining formula) |
|---:|:---|:---|:---|:---|
| | | | **Polynomial and geometric sequences** | |
| 113 | `7851999b` | `Row` | `Constant sequence 1` | `1/(1-x); terms 1, 1, 1, 1, 1, 1, 1, 1, 1, 1` |
| 114 | `4c38e136` | `Row` | `Natural numbers n+1` | `1/(1-x)**2; terms 1, 2, 3, 4, 5, 6, 7, 8, 9, 10` |
| 115 | `ff3d0778` | `Row` | `Binomial coefficients C(n+k,k) (k = 3 shown)` | `1/(1-x)**(k+1); terms 1, 4, 10, 20, 35, 56, 84, 120, 165, 220` |
| 116 | `88226a98` | `Row` | `Triangular numbers n(n+1)/2` | `x/(1-x)**3; terms 0, 1, 3, 6, 10, 15, 21, 28, 36, 45` |
| 117 | `8a06ed83` | `Row` | `Squares n**2` | `x*(1+x)/(1-x)**3; terms 0, 1, 4, 9, 16, 25, 36, 49, 64, 81` |
| 118 | `7f181e92` | `Row` | `Cubes n**3` | `x*(1+4*x+x**2)/(1-x)**4; terms 0, 1, 8, 27, 64, 125, 216, 343, 512, 729` |
| 119 | `b50c3d89` | `Row` | `Fourth powers n**4` | `x*(1+11*x+11*x**2+x**3)/(1-x)**5; terms 0, 1, 16, 81, 256, 625, 1296, 2401, 4096, 6561` |
| 120 | `5973bdfb` | `Row` | `Eulerian-polynomial form of n**k` | `sum_n n**k*x**n = x*A_k(x)/(1-x)**(k+1) with A_k the Eulerian polynomial (k = 4 here: 1+11x+11x**2+x**3); terms 0, 1, 16, 81, 256, 625, 1296, 2401, 4096, 6561` |
| 121 | `41e3da91` | `Row` | `Tetrahedral numbers C(n+2,3)` | `x/(1-x)**4; terms 0, 1, 4, 10, 20, 35, 56, 84, 120, 165` |
| 122 | `96701a67` | `Row` | `Pentagonal numbers n(3n-1)/2` | `x*(1+2*x)/(1-x)**3; terms 0, 1, 5, 12, 22, 35, 51, 70, 92, 117` |
| 123 | `e3f446c6` | `Row` | `Geometric sequence a**n (a = 3)` | `1/(1-a*x); terms 1, 3, 9, 27, 81, 243, 729, 2187, 6561, 19683` |
| 124 | `cbeb5a61` | `Row` | `n*a**n (a = 2)` | `a*x/(1-a*x)**2; terms 0, 2, 8, 24, 64, 160, 384, 896, 2048, 4608` |
| 125 | `686c5a6b` | `Row` | `Period-4 sequence 1,0,-1,0` | `1/(1+x**2); terms 1, 0, -1, 0, 1, 0, -1, 0, 1, 0` |
| 126 | `8f396493` | `Row` | `Period-3 block 1,2,3` | `(1+2*x+3*x**2)/(1-x**3); terms 1, 2, 3, 1, 2, 3, 1, 2, 3, 1` |
| 127 | `67e01641` | `Row` | `Harmonic numbers H_n` | `-log(1-x)/(1-x); terms 0, 1, 3/2, 11/6, 25/12, 137/60, 49/20, 363/140, 761/280, 7129/2520` |
| 128 | `f72e965e` | `Row` | `Sums of harmonic numbers sum_(k<=n) H_k = (n+1)*H_n - n` | `-log(1-x)/(1-x)**2; terms 0, 1, 5/2, 13/3, 77/12, 87/10, 223/20, 481/35, 4609/280, 4861/252` |
| | | | **Linear recurrent (C-finite) sequences** | |
| 129 | `7feae30a` | `Row` | `Fibonacci F_n` | `x/(1-x-x**2); terms 0, 1, 1, 2, 3, 5, 8, 13, 21, 34` |
| 130 | `b8dbd52c` | `Row` | `Lucas L_n` | `(2-x)/(1-x-x**2); terms 2, 1, 3, 4, 7, 11, 18, 29, 47, 76` |
| 131 | `2575d5a3` | `Row` | `Pell P_n` | `x/(1-2*x-x**2); terms 0, 1, 2, 5, 12, 29, 70, 169, 408, 985` |
| 132 | `c7e52933` | `Row` | `Jacobsthal J_n = (2**n - (-1)**n)/3` | `x/((1+x)*(1-2*x)); terms 0, 1, 1, 3, 5, 11, 21, 43, 85, 171` |
| 133 | `3fdc1335` | `Row` | `Tribonacci (0,0,1)` | `x**2/(1-x-x**2-x**3); terms 0, 0, 1, 1, 2, 4, 7, 13, 24, 44` |
| 134 | `035e9bc9` | `Row` | `Padovan (1,1,1; p_n = p_(n-2) + p_(n-3))` | `(1+x)/(1-x**2-x**3); terms 1, 1, 1, 2, 2, 3, 4, 5, 7, 9` |
| 135 | `d9b7ea02` | `Row` | `Perrin (3,0,2; p_n = p_(n-2) + p_(n-3))` | `(3-x**2)/(1-x**2-x**3); terms 3, 0, 2, 3, 2, 5, 5, 7, 10, 12` |
| 136 | `6d4dc2e2` | `Row` | `Mersenne numbers 2**n - 1` | `x/((1-x)*(1-2*x)); terms 0, 1, 3, 7, 15, 31, 63, 127, 255, 511` |
| 137 | `7ae1d6f2` | `Row` | `Compositions of n into positive parts (1 for n = 0, else 2**(n-1))` | `(1-x)/(1-2*x); terms 1, 1, 2, 4, 8, 16, 32, 64, 128, 256` |
| 138 | `877a353f` | `Row` | `Binary words of length n with no two adjacent 1s (F_(n+2))` | `(1+x)/(1-x-x**2); terms 1, 2, 3, 5, 8, 13, 21, 34, 55, 89` |
| 139 | `5092a9de` | `Row` | `Tilings of a 2 x n strip by dominoes` | `1/(1-x-x**2); terms 1, 1, 2, 3, 5, 8, 13, 21, 34, 55` |
| 140 | `6845dace` | `Row` | `Tilings of a 3 x 2n strip by dominoes (1,3,11,41,153,...)` | `1/(1-4*x+x**2); terms 1, 4, 15, 56, 209, 780, 2911, 10864, 40545, 151316` |
| 141 | `2b0e3dea` | `Row` | `Number of compositions of n into parts 1 and 2 with part 2 allowed in 2 colours` | `1/(1-x-2*x**2); terms 1, 1, 3, 5, 11, 21, 43, 85, 171, 341` |


#### P03.C02 Algebraic generating functions of standard sequences  (leaves 142..153, 12 leaves)

| ord | key | kind | expression | Generating function and first terms (OGF; every row machine-checked against the defining formula or recurrence) |
|---:|:---|:---|:---|:---|
| | | | **Square-root and Catalan-family GFs** | |
| 142 | `b53a0f1f` | `Row` | `Central binomial coefficients C(2n,n)` | `1/sqrt(1-4*x); terms 1, 2, 6, 20, 70, 252, 924, 3432, 12870, 48620` |
| 143 | `81054b10` | `Row` | `Odd central values (2n+1)*C(2n,n)` | `(1-4*x)**(-3/2); terms 1, 6, 30, 140, 630, 2772, 12012, 51480, 218790, 923780` |
| 144 | `e2eba59f` | `Row` | `Catalan numbers C_n` | `C(x) = (1 - sqrt(1-4*x))/(2*x), C = 1 + x*C**2; terms 1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862` |
| 145 | `9fb4bf10` | `Row` | `Powers of the Catalan GF, [x**n] C**k = k/(2n+k)*C(2n+k,n) (k = 3)` | `C(x)**k; terms 1, 3, 9, 28, 90, 297, 1001, 3432, 11934, 41990` |
| 146 | `e537e029` | `Row` | `Binomial middle coefficients C(n,floor(n/2))` | `C(x**2)/(1 - x*C(x**2)) (+-1 paths staying nonnegative, any endpoint); terms 1, 1, 2, 3, 6, 10, 20, 35, 70, 126` |
| 147 | `2afc8c4a` | `Row` | `Ternary trees C(3n,n)/(2n+1)` | `T = 1 + x*T**3; terms 1, 1, 3, 12, 55, 273, 1428, 7752, 43263, 246675` |
| 148 | `9f4ae657` | `Row` | `Fuss-Catalan numbers C(pn,n)/((p-1)n+1) (p = 4 shown)` | `B_p = 1 + x*B_p**p; terms 1, 1, 4, 22, 140, 969, 7084, 53820, 420732, 3362260` |
| 149 | `b3a78c77` | `Row` | `Motzkin numbers` | `M = 1 + x*M + x**2*M**2, M = (1 - x - sqrt(1-2*x-3*x**2))/(2*x**2); terms 1, 1, 2, 4, 9, 21, 51, 127, 323, 835` |
| 150 | `bcd0ae67` | `Row` | `Large Schroeder numbers` | `S = 1 + x*S + x*S**2, S = (1 - x - sqrt(1-6*x+x**2))/(2*x); terms 1, 2, 6, 22, 90, 394, 1806, 8558, 41586, 206098` |
| 151 | `3e78bc4d` | `Row` | `Central Delannoy numbers sum_k C(n,k)*C(n+k,k)` | `1/sqrt(1-6*x+x**2); terms 1, 3, 13, 63, 321, 1683, 8989, 48639, 265729, 1462563` |
| 152 | `1c0c76b1` | `Row` | `Central trinomial coefficients` | `1/sqrt(1-2*x-3*x**2); terms 1, 1, 3, 7, 19, 51, 141, 393, 1107, 3139` |
| 153 | `fa7dbaaa` | `Row` | `Fine numbers 1,0,1,2,6,18,57,186,622,2120` | `Fine(x) = 2/(1 + 2*x + sqrt(1-4*x)) = 1/(1 - x**2*C(x)**2); terms 1, 0, 1, 2, 6, 18, 57, 186, 622, 2120` |


#### P03.C03 Partition and q-product generating functions  (leaves 154..162, 9 leaves)

| ord | key | kind | expression | Generating function and first terms (every row machine-checked) |
|---:|:---|:---|:---|:---|
| | | | **Partition product GFs** | |
| 154 | `11330e53` | `Row` | `Partitions p(n)` | `prod_(k>=1) 1/(1-x**k); terms 1, 1, 2, 3, 5, 7, 11, 15, 22, 30` |
| 155 | `a369d9b2` | `Row` | `Partitions into at most m parts (= parts of size at most m), m = 4` | `1/((1-x)*(1-x**2)*...*(1-x**m)); terms 1, 1, 2, 3, 5, 6, 9, 11, 15, 18` |
| 156 | `6f59813a` | `Row` | `Partitions into distinct parts q(n)` | `prod_(k>=1) (1+x**k) = prod 1/(1-x**(2k-1)); terms 1, 1, 1, 2, 2, 3, 4, 5, 6, 8` |
| 157 | `14f96d18` | `Row` | `Partitions into odd parts (equals distinct parts, Euler)` | `prod_(k>=1) 1/(1-x**(2k-1)); terms 1, 1, 1, 2, 2, 3, 4, 5, 6, 8` |
| 158 | `863b223a` | `Row` | `Partitions with parts in {1,2,5,10} (coin change, 4 denominations)` | `1/((1-x)(1-x**2)(1-x**5)(1-x**10)); terms 1, 1, 2, 2, 3, 4, 5, 6, 7, 8` |
| 159 | `a2def736` | `Row` | `Partitions with each part at most twice (3-regular = parts not divisible by 3)` | `prod (1-x**(3k))/(1-x**k) = prod_(k not div by 3) 1/(1-x**k); terms 1, 1, 2, 2, 4, 5, 7, 9, 13, 16` |
| 160 | `57dc3eae` | `Row` | `Partitions into parts of size at least 2` | `(1-x)*prod 1/(1-x**k); terms 1, 0, 1, 1, 2, 2, 4, 4, 7, 8` |
| 161 | `3d4dca77` | `Row` | `Plane partitions (MacMahon)` | `prod_(k>=1) (1-x**k)**(-k); terms 1, 1, 3, 6, 13, 24, 48, 86, 160, 282` |
| 162 | `7a383bed` | `Row` | `Self-conjugate partitions equal partitions into distinct odd parts` | `prod_(k>=1) (1 + x**(2k-1)); terms 1, 1, 0, 1, 1, 1, 1, 1, 2, 2` |


#### P03.C04 Exponential generating functions of standard sequences  (leaves 163..194, 32 leaves)

| ord | key | kind | expression | Exponential generating function and first terms (every row machine-checked: series of the EGF expression compared with the counting formula or published value) |
|---:|:---|:---|:---|:---|
| | | | **Permutations, set partitions, trees and mappings** | |
| 163 | `4092f594` | `Row` | `Factorials n!` | `1/(1-x); terms 1, 1, 2, 6, 24, 120, 720, 5040, 40320, 362880` |
| 164 | `f2fce1b4` | `Row` | `Cycles (n-1)!` | `-log(1-x) (n >= 1); terms 0, 1, 1, 2, 6, 24, 120, 720, 5040, 40320` |
| 165 | `3d2f4205` | `Row` | `Derangements D_n` | `e**(-x)/(1-x); terms 1, 0, 1, 2, 9, 44, 265, 1854, 14833, 133496` |
| 166 | `d777494c` | `Row` | `Involutions (permutations with sigma**2 = id)` | `e**(x + x**2/2); terms 1, 1, 2, 4, 10, 26, 76, 232, 764, 2620` |
| 167 | `42dcbe15` | `Row` | `Bell numbers B_n (set partitions)` | `exp(e**x - 1); terms 1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147` |
| 168 | `93425275` | `Row` | `Fubini numbers (ordered set partitions)` | `1/(2 - e**x); terms 1, 1, 3, 13, 75, 541, 4683, 47293, 545835, 7087261` |
| 169 | `29367774` | `Row` | `Set partitions into blocks of size at least 2` | `exp(e**x - 1 - x); terms 1, 0, 1, 1, 4, 11, 41, 162, 715, 3425` |
| 170 | `de1bdbd3` | `Row` | `Rooted labelled trees n**(n-1) (Cayley)` | `T(x) = x*e**T(x), T = -W(-x); terms 0, 1, 2, 9, 64, 625, 7776, 117649, 2097152, 43046721` |
| 171 | `307fcfc1` | `Row` | `Unrooted labelled trees n**(n-2) (Cayley)` | `T - T**2/2; terms 0, 1, 1, 3, 16, 125, 1296, 16807, 262144, 4782969` |
| 172 | `414f5eaf` | `Row` | `Labelled forests of rooted trees (rooted forests) (n+1)**(n-1)` | `e**T(x) = T(x)/x; terms 1, 1, 3, 16, 125, 1296, 16807, 262144, 4782969, 100000000` |
| 173 | `4d4f1b19` | `Row` | `Idempotent mappings sum_k C(n,k)*k**(n-k)` | `exp(x*e**x); terms 1, 1, 3, 10, 41, 196, 1057, 6322, 41393, 293608` |
| 174 | `9d51c92e` | `Row` | `Sets of lists, Lah numbers sum_k L(n,k) (A000262)` | `exp(x/(1-x)); terms 1, 1, 3, 13, 73, 501, 4051, 37633, 394353, 4596553` |
| 175 | `4ed78f16` | `Row` | `Permutations with all cycles of odd length` | `sqrt((1+x)/(1-x)); terms 1, 1, 1, 3, 9, 45, 225, 1575, 11025, 99225` |
| 176 | `fc3512e5` | `Row` | `Permutations with all cycles of even length` | `1/sqrt(1-x**2); terms 1, 0, 1, 0, 9, 0, 225, 0, 11025, 0` |
| 177 | `160d7092` | `Row` | `Permutations with sigma**3 = id` | `exp(x + x**3/3); terms 1, 1, 1, 3, 9, 21, 81, 351, 1233, 5769` |
| | | | **Zigzag, Bernoulli and related number EGFs** | |
| 178 | `b8c61dee` | `Row` | `Alternating permutations, Euler zigzag numbers E_n` | `sec(x) + tan(x) = (1 + sin x)/cos x; terms 1, 1, 1, 2, 5, 16, 61, 272, 1385, 7936` |
| 179 | `f0dec850` | `Row` | `Secant numbers (even-index Euler numbers)` | `sec(x) = 1/cos(x); terms 1, 0, 1, 0, 5, 0, 61, 0, 1385, 0` |
| 180 | `a8ac6e54` | `Row` | `Tangent numbers` | `tan(x) = sin(x)/cos(x); terms 0, 1, 0, 2, 0, 16, 0, 272, 0, 7936` |
| 181 | `ffc232cb` | `Row` | `Bernoulli numbers B_n (B_1 = -1/2)` | `x/(e**x - 1); terms 1, -1/2, 1/6, 0, -1/30, 0, 1/42, 0, -1/30, 0` |
| 182 | `d52307ba` | `Row` | `Euler numbers (cosh type) 1,0,-1,0,5,0,-61` | `1/cosh(x) = 2/(e**x + e**(-x)); terms 1, 0, -1, 0, 5, 0, -61, 0, 1385, 0` |
| 183 | `c6a9a9e4` | `Row` | `Genocchi numbers G_n: 2x/(e**x+1)` | `2*x/(e**x + 1); terms 0, 1, -1, 0, 1, 0, -3, 0, 17, 0` |
| 184 | `8f2bd06a` | `Row` | `Number of surjections from [n] onto [k] (fixed k = 3): 3!*S(n,3)` | `(e**x - 1)**k; terms 0, 0, 0, 6, 36, 150, 540, 1806, 5796, 18150` |
| 185 | `75e9670e` | `Row` | `Labelled 2-regular graphs (disjoint unions of cycles of length >= 3)` | `exp(-x/2 - x**2/4)/sqrt(1-x); terms 1, 0, 0, 1, 3, 12, 70, 465, 3507, 30016` |
| 186 | `8db737f7` | `Row` | `Number of mappings [n] -> [n]: n**n` | `1/(1-T(x)); terms 1, 1, 4, 27, 256, 3125, 46656, 823543, 16777216, 387420489` |
| | | | **Stirling, Eulerian, Lah and fixed-point triangles in one variable** | |
| 187 | `25aa8fe0` | `Row` | `Stirling numbers S(n,k), fixed k (k = 3), OGF in n` | `x**k/((1-x)*(1-2*x)*...*(1-k*x)); terms 0, 0, 0, 1, 6, 25, 90, 301, 966, 3025` |
| 188 | `b466ffba` | `Row` | `Stirling numbers S(n,k), fixed k (k = 3), EGF in n` | `(e**x - 1)**k/k!; terms 0, 0, 0, 1, 6, 25, 90, 301, 966, 3025` |
| 189 | `41d4460f` | `Row` | `Unsigned Stirling first kind c(n,k), fixed k (k = 3), EGF in n` | `(-log(1-x))**k/k!; terms 0, 0, 0, 1, 6, 35, 225, 1624, 13132, 118124` |
| 190 | `74c3880e` | `Row` | `Row GF of unsigned Stirling numbers of the first kind` | `sum_k c(n,k)*y**k = y*(y+1)*...*(y+n-1) (rising factorial); n = 3: y**3 + 3*y**2 + 2*y (machine-checked)` |
| 191 | `3c549c27` | `Row` | `Eulerian numbers A(n,k) (permutations with k descents), EGF in n for k = 1: A(n,1) = 2**n - n - 1` | `(e**(2x) - ... ) form: e**x*(e**x - 1 - x); terms 0, 0, 1, 4, 11, 26, 57, 120, 247, 502` |
| 192 | `58bf62d3` | `Row` | `Lah numbers L(n,k), fixed k (k = 2), EGF in n` | `(x/(1-x))**k/k!; terms 0, 0, 1, 6, 36, 240, 1800, 15120, 141120, 1451520` |
| 193 | `319e6550` | `Row` | `Number of permutations of [n] with exactly k fixed points, fixed k (k = 2), EGF in n` | `x**k/k!*e**(-x)/(1-x); terms 0, 0, 1, 0, 6, 20, 135, 924, 7420, 66744` |
| 194 | `f408f0a2` | `Row` | `Bell numbers shifted B_(n+1) = sum_k C(n,k)*B_k` | `B'(x) = e**x*B(x); terms 1, 2, 5, 15, 52, 203, 877, 4140, 21147, 115975` |


### Part P04 — RECURRENCE SOLUTION METHODS: CONSTANT COEFFICIENTS, CLOSURE AND SPECIAL EQUATIONS  (leaves 195..223)


#### P04.C01 Solving constant-coefficient recurrences by generating functions  (leaves 195..216, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 195 | `570ac27c` | `Rule` | `Rational GF of a C-finite Sequence` | `s_n = c_1*s_(n-1) + ... + c_d*s_(n-d) (n >= d) holds iff S(x) = P(x)/Q(x) with Q(x) = 1 - c_1*x - ... - c_d*x**d and deg P < d; P = (S*Q) mod x**d is read off the initial values (machine-checked on an order 3 example)` |
| 196 | `6c0d3907` | `Rule` | `Order and Hankel Rank` | `The minimal order of a recurrence satisfied by (s_n) equals the rank of the infinite Hankel matrix (s_(i+j)) and equals max(deg numerator + 1, deg reduced denominator) of the reduced rational GF; for Fibonacci det(F_(i+j))_(3x3) = 0 and det(F_(i+j))_(2x2) = -1 (machine-checked)` |
| 197 | `ec826c3f` | `Rule` | `Partial Fraction Solution` | `If Q(x) = prod (1 - r_i*x)**m_i with distinct reciprocal roots r_i then s_n = sum_i p_i(n)*r_i**n with polynomials p_i of degree m_i - 1 (valid for n > deg P - deg Q, all n >= 0 when deg P < deg Q); each coefficient is found from the residue of P/Q at x = 1/r_i` |
| 198 | `814ab25f` | `Rule` | `Repeated Root Example` | `s_n = 6*s_(n-1) - 9*s_(n-2), s_0 = 2, s_1 = 9 gives (1 - 3x)**2 in the denominator and s_n = (2 + n)*3**n (machine-checked to n = 39)` |
| 199 | `fc8bdae7` | `Rule` | `Inhomogeneous Constant-Coefficient Case` | `s_n = c*s_(n-1) + g_n has GF (s_0 + G(x))/(1 - c*x) with G the GF of g_(n>=1): s_n = c**n*s_0 + sum_(k=1..n) c**(n-k)*g_k; example s_n = 2*s_(n-1) + n, s_0 = 1 gives s_n = 3*2**n - n - 2 (machine-checked)` |
| 200 | `96f99ead` | `Rule` | `Method of Annihilators` | `A shift-operator polynomial kills terms: (E - r)**m annihilates p(n)*r**n with deg p < m; apply the annihilator of the forcing to both sides to obtain a homogeneous recurrence, then fit the extra constants; example (E-1)*(E-2)**2 kills (a+b*n)*2**n + c (machine-checked for n*2**n + 3)` |
| 201 | `477a9e05` | `Rule` | `Undetermined Coefficients for Forcing Terms` | `For s_n - sum c_i s_(n-i) = p(n)*r**n try a particular solution n**m*q(n)*r**n with deg q = deg p and m = multiplicity of r as a characteristic root (m = 0 if r is not a root); trigonometric forcing is handled by r = e**(+-i*theta); resonance multiplies by n**m` |
| 202 | `0cc64a26` | `Rule` | `Summation Factor Method` | `For s_n = a_n*s_(n-1) + g_n divide by pi_n = prod_(k<=n) a_k: s_n/pi_n = s_0 + sum_(k=1..n) g_k/pi_k; example s_n = n*s_(n-1) + n!, s_0 = 1 gives s_n = (n+1)*n! (machine-checked)` |
| 203 | `441d0fb2` | `Rule` | `Closure of C-finite Sequences` | `C-finite sequences over a field form a ring under termwise sum, Cauchy product and Hadamard (termwise) product, closed under shift, dilation s_(k*n+r), partial sums, reversal of the index set where defined and under the Cauchy inverse of a unit; they are not closed under termwise division` |
| 204 | `bd04529d` | `Rule` | `Order of Sum and Product` | `If (s_n) has order d_1 and (t_n) order d_2 then the termwise sum has order <= d_1 + d_2 (roots are the union), the Cauchy product has order <= d_1 + d_2 (denominators multiply), and the Hadamard product has order <= d_1*d_2 (roots are products r_i*q_j); examples: F_n*2**n has roots 2*phi, 2*psi (machine-checked: s_n = 2*s_(n-1) + 4*s_(n-2)), F_n**2 has roots phi**2, psi**2, -1 (s_n = 2s_(n-1) + 2s_(n-2) - s_(n-3), checked)` |
| 205 | `b0a3759b` | `Rule` | `Fibonacci Convolution` | `The Cauchy square of F_n has denominator (1 - x - x**2)**2, hence the order 4 recurrence u_n = 2u_(n-1) + u_(n-2) - 2u_(n-3) - u_(n-4) (machine-checked) and u_n = (n*L_n - F_n)/5 for the coefficients of x**2/(1-x-x**2)**2` |
| 206 | `f7e4cfee` | `Rule` | `Sum of C-finite Sequences Example` | `F_n + 2**n has characteristic polynomial (x**2 - x - 1)*(x - 2) = x**3 - 3*x**2 + x + 2 and satisfies s_n = 3*s_(n-1) - s_(n-2) - 2*s_(n-3) (machine-checked)` |
| 207 | `367b50a8` | `Rule` | `Partial Sums of a C-finite Sequence` | `S_n = sum_(k<=n) s_k has GF S/(1-x), a recurrence of order d+1 with the extra root 1; for Fibonacci sum_(k<=n) F_k = F_(n+2) - 1 (machine-checked)` |
| 208 | `0879e41b` | `Rule` | `Dilation and Interleaving: If s has characteristic roots r_i then n` | `s_(m*n) has roots r_i**m and the multisection s_(m*n+r) obeys a recurrence of order <= d with those roots; interleaving two C-finite sequences by u_(2n) = a_n, u_(2n+1) = b_n gives GF A(x**2) + x*B(x**2) and roots sqrt(r)` |
| 209 | `29932512` | `Rule` | `Transfer Matrix Method` | `For a count of walks of length n in a finite digraph with adjacency matrix T, the vector of counts is T**n times the start vector, the GF is u*(I - x*T)**(-1)*v (rational with denominator det(I - x*T)), and the counts satisfy the characteristic recurrence of T by Cayley-Hamilton; words over {a,b,c} avoiding aa satisfy t_n = 2*t_(n-1) + 2*t_(n-2) with t_0 = 1, t_1 = 3 (verified by enumeration)` |
| 210 | `7584990b` | `Rule` | `Guibas-Odlyzko Forbidden Word Count` | `Words over a q-letter alphabet avoiding a fixed word w of length k have GF c(x)/(x**k + (1 - q*x)*c(x)) where c(x) = sum_(i=0..k-1) c_i*x**i with c_i = 1 iff the prefix and the suffix of w of length k-i coincide (autocorrelation, c_0 = 1); machine-checked for w = aab, aba, aa over a 2-letter alphabet` |
| 211 | `99bdb1e6` | `Rule` | `Perron-Frobenius Growth of Transfer Matrices` | `If T is nonnegative irreducible and primitive the count of walks satisfies t_n ~ c*rho**n with rho the Perron root; if irreducible with period p the leading behaviour oscillates with period p; if reducible the growth can be polynomial times exponential with the largest Jordan block among classes of maximal radius` |
| 212 | `f3caafc5` | `Rule` | `Dominant Root and Ratio Limit: If the characteristic polynomial has a unique root of maximum modulus (simple) then s_(n+1)/s_n` | `that root for generic initial data; if several roots share maximum modulus the sequence has no ratio limit in general; Fibonacci ratios tend to the golden ratio (machine-checked at n = 39 to 1e-12)` |
| 213 | `f2e49537` | `Rule` | `Negative Index Extension` | `A C-finite sequence with c_d != 0 extends uniquely to all integers by running the recurrence backwards: F_(-n) = (-1)**(n+1)*F_n and L_(-n) = (-1)**n*L_n; the extension is the sequence r**n-sum with the same coefficients` |
| 214 | `1a068e30` | `Rule` | `Fatou Lemma` | `If A in Z[[x]] is rational over Q then A = P/Q with P, Q in Z[x] and Q(0) = 1; hence the characteristic polynomial of an integer C-finite sequence can be taken monic with integer coefficients and the reciprocal roots are algebraic integers` |
| 215 | `f2658d70` | `Rule` | `Kronecker Rationality Criterion` | `A series sum s_n*x**n over a field is rational iff the Hankel matrices H_N = (s_(i+j))_(0<=i,j<N) have bounded rank, and then the rank equals the order of the minimal recurrence (Kronecker); a series is rational iff all Hankel determinants of size > r vanish for some r` |
| 216 | `92ffcda9` | `Rule` | `Pisot and Salem Remark` | `A real C-finite sequence with an integer recurrence whose dominant root is a Pisot number theta (all conjugates inside the unit disc) has s_n = c*theta**n + o(1) so the fractional part of c*theta**n tends to 0 modulo 1; Fibonacci F_n = round(phi**n/sqrt(5))` |


#### P04.C02 Nonlinear and special recurrences with exact solution  (leaves 217..223, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 217 | `71582fec` | `Rule` | `Linear Recurrence with Polynomial Coefficient of Degree One` | `s_n = (a*n + b)*s_(n-1) + (c*n + d)*s_(n-2) is P-recursive of order 2 and degree 1; see the holonomic part; its GF satisfies a first-order or second-order differential equation with polynomial coefficients` |
| 218 | `648f8a73` | `Rule` | `Quadratic Convolution Recurrence` | `s_(n+1) = sum_(k=0..n) s_k*s_(n-k) with s_0 = 1 gives S = 1 + x*S**2, hence S = (1 - sqrt(1-4x))/(2x) and s_n = C(2n,n)/(n+1) (Catalan); with an added forcing g_n the equation is S = 1 + G + x*S**2 and S = (1 - sqrt(1 - 4*x*(1+G)))/(2*x)` |
| 219 | `32541547` | `Rule` | `Full-History Recurrence` | `s_n = a_n + sum_(k<n) w_(n,k)*s_k is solved by differencing: subtract the relation for n-1 to obtain a first-order recurrence with variable coefficient when w_(n,k) = w_k, or by a GF differential equation when w_(n,k) depends on n and k through polynomial factors; average quicksort C_n = n - 1 + (2/n)*sum_(k<n) C_k has C_n = 2(n+1)H_n - 4n (see Akra-Bazzi part and the discrete asymptotics catalog)` |
| 220 | `12f791d8` | `Rule` | `Euler Triangle Recurrence` | `Triangular arrays T(n,k) = a*T(n-1,k-1) + (b*n + c*k + d)*T(n-1,k) have bivariate GF satisfying a first-order PDE; Stirling numbers (a = 1, b = 0, c = k) and Eulerian numbers (T(n,k) = (k+1)T(n-1,k) + (n-k)T(n-1,k-1)) are the standard cases` |
| 221 | `5c0b66d3` | `Rule` | `Kernel Method for Linear Functional Equations` | `A functional equation K(x,y)*F(x,y) = R(x,y) + ... with a kernel K(x,y) = 1 - x*S(y) can be solved by substituting a root y = Y(x) of K = 0 that is a power series in x, which kills the left side and determines the unknown boundary function; used for lattice paths with a boundary (ballot problems) and quarter plane walks` |
| 222 | `71053996` | `Rule` | `Quadratic Method (Brown-Tutte)` | `For F(x,y) with a quadratic functional equation K(x,y,F(x,y),F(x,0)) = 0 the discriminant (in F) must have a double root y = Y(x), giving two equations D(x,Y) = 0, dD/dy(x,Y) = 0 that determine F(x,0); this solves the planar map enumeration of Tutte and Brown` |
| 223 | `35480a29` | `Rule` | `Cycle Lemma Recurrence` | `The number of sequences of n steps in {-1,0,1,...} with sum -1 that stay >= 0 before the end is (1/n) times the number of all sequences with sum -1 (Dvoretzky-Motzkin cycle lemma); it yields the Lagrange-Burmann coefficients [x**n] of the solutions of y = x*phi(y)` |


### Part P05 — DIVIDE-AND-CONQUER RECURRENCES: MASTER THEOREM AND AKRA-BAZZI  (leaves 224..257)


#### P05.C01 Master theorem: full statement, edge cases and extensions beyond the standard three cases  (leaves 224..235, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 224 | `99e1d49b` | `Rule` | `Master Recurrence Setting` | `T(n) = a*T(n/b) + f(n) for n >= n_0, a > 0, b > 1, T(n) = Theta(1) for n < n_0, with n/b read as floor or ceiling (the Theta class is unchanged by rounding when f is polynomially bounded, see the Akra-Bazzi perturbation entry); critical exponent c = log_b(a) and watershed function n**c` |
| 225 | `72bd8137` | `Rule` | `Master Theorem Case 1 Leaf Dominated` | `If f(n) = O(n**(c-eps)) for some eps > 0 then T(n) = Theta(n**c): the sum of level costs is geometric with increasing terms, dominated by the leaves (a**(log_b n) = n**c leaves); examples T = 8T(n/2) + n**2 gives n**3, T = 9T(n/3) + n gives n**2` |
| 226 | `ef4067bf` | `Rule` | `Master Theorem Case 2 Balanced with Logarithmic Factor` | `If f(n) = Theta(n**c*(log n)**k) with k >= 0 then T(n) = Theta(n**c*(log n)**(k+1)); examples T = 2T(n/2) + n (merge sort) gives n log n, T = 4T(n/2) + n**2 log n gives n**2 (log n)**2` |
| 227 | `9607d2a1` | `Rule` | `Master Theorem Case 2 Extended to All Real k` | `For f(n) = Theta(n**c*(log n)**k): k > -1 gives Theta(n**c*(log n)**(k+1)); k = -1 gives Theta(n**c*log log n); k < -1 gives Theta(n**c) (the level costs form a convergent series); machine-checked: T(2**m) = 2*T(2**(m-1)) + 2**m/m gives T(2**m)/2**m = H_m = ln m + gamma + o(1)` |
| 228 | `4bc7741d` | `Rule` | `Master Theorem Case 3 Root Dominated` | `If f(n) = Omega(n**(c+eps)) and the regularity condition a*f(n/b) <= delta*f(n) holds for some delta < 1 and all large n then T(n) = Theta(f(n)); regularity is automatic for f(n) = n**d*(log n)**k with d > c; example T = 2T(n/2) + n**2 gives n**2` |
| 229 | `0ab5eb69` | `Rule` | `Exact Solution on Powers of the Base` | `On n = b**k the recurrence unrolls to T(b**k) = a**k*T(1) + sum_(j=0..k-1) a**j*f(b**(k-j)); with f(n) = n**d: T(b**k) = a**k*T(1) + b**(k*d)*(1 - (a/b**d)**k)/(1 - a/b**d) (if a != b**d) and = b**(k*d)*(T(1) + k) when a = b**d` |
| 230 | `1b7ad7f3` | `Rule` | `Karatsuba Exact Solution` | `T(n) = 3*T(n/2) + n with T(1) = 1 gives T(2**k) = 3**(k+1) - 2**(k+1) (machine-checked), so T(n) = Theta(n**log2(3)) = Theta(n**1.58496)` |
| 231 | `c1305d22` | `Rule` | `Strassen Exact Solution` | `T(n) = 7*T(n/2) + 18*(n/2)**2 with T(1) = 1 has T(2**k) = 7**(k+1) - 6*4**k (machine-checked for k < 10), giving Theta(n**log2(7)) = Theta(n**2.80735)` |
| 232 | `29609b16` | `Rule` | `Toom-Cook Exponents: Toom-Cook-r splits operands into r pieces and uses 2r - 1 recursive products: T(n) = (2r-1)*T(n/r) + O(n) = Theta(n**(log(2r-1)/log r)): r = 2 gives 1.58496 (Karatsuba), r = 3 gives 1.46497, r = 4 gives 1.40368, r = 5 gives 1.36521; the exponent tends to 1 as r` | `inf (machine-checked via the Akra-Bazzi root)` |
| 233 | `02c37bdb` | `Rule` | `Master Theorem Dictionary of Classical Algorithms` | `Binary search T = T(n/2) + 1: Theta(log n); merge sort T = 2T(n/2) + n: Theta(n log n); Karatsuba 3T(n/2) + n: n**1.585; Strassen 7T(n/2) + n**2: n**2.807; median of medians T = T(n/5) + T(7n/10) + n: Theta(n) (Akra-Bazzi p = 0.8397 < 1); heap-free selection Theta(n); closest pair 2T(n/2) + n: n log n; FFT 2T(n/2) + n: n log n; matrix-chain splitting is not of this form` |
| 234 | `07bca09a` | `Rule` | `Master Theorem Applicability List` | `Applies: equal-size subproblems, constant a and b, nonnegative f; does not apply: unequal sizes (T(n/3) + T(2n/3)), non-constant a (a = a(n)), subproblem sizes n - 1, f negative or non-monotone without regularity, size reduced by sqrt (T(sqrt n)), or non-integer recursion depth issues; use Akra-Bazzi, substitution n = 2**m, or generating functions instead` |
| 235 | `24c0bd69` | `Rule` | `Square Root Recurrences` | `T(n) = a*T(sqrt n) + f(n): substitute n = 2**m, S(m) = T(2**m) to get S(m) = a*S(m/2) + f(2**m); T(n) = 2*T(sqrt n) + log n gives S(m) = 2*S(m/2) + m = Theta(m log m), i.e. T(n) = Theta(log n * log log n); T(n) = T(sqrt n) + 1 gives log log n + O(1)` |


#### P05.C02 Akra-Bazzi method: statement, constants and checked examples  (leaves 236..244, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 236 | `0db258bb` | `Rule` | `Akra-Bazzi Hypotheses` | `T(x) = g(x) + sum_(i=1..k) a_i*T(b_i*x + h_i(x)) for x >= x_0 with a_i > 0, 0 < b_i < 1, abs(h_i(x)) = O(x/(log x)**2), g continuous and polynomially bounded with abs(g'(x)) = O(x**c) (or the weaker growth condition of Leighton), and bounded T on [x_1, x_0]; the Theta statement holds for T the solution with arbitrary bounded initial data` |
| 237 | `6175d078` | `Rule` | `Akra-Bazzi Exponent Equation` | `The unique real p with sum_(i=1..k) a_i*b_i**p = 1 exists because the left side is strictly decreasing in p (from sum a_i at -inf to 0 at +inf) when 0 < b_i < 1; p is computed by bisection or Newton; machine-checked values: p = 1 for a = 2, b = 1/2; p = 0.78788 for (1,1/2),(1,1/3); p = 2 for (7/4,1/2),(1,3/4); p = ln5/ln3 = 1.46497 for (5,1/3)` |
| 238 | `3352b881` | `Rule` | `Akra-Bazzi Integral Formula` | `T(x) = Theta(x**p*(1 + integral(1..x) g(u)/u**(p+1) du)): for g = x**d: d < p gives x**p, d = p gives x**p*log x, d > p gives x**d; for g = x**p/(log x)**s: s > 1 gives x**p, s = 1 gives x**p*log log x, s < 1 gives x**p*(log x)**(1-s); this reproduces all master-theorem cases` |
| 239 | `3932544f` | `Rule` | `Akra-Bazzi with Floors and Ceilings` | `Replacing n/b_i by floor(b_i*n) or ceil(b_i*n) changes the argument by h_i(n) with abs(h_i) <= 1 = O(n/(log n)**2), so the Theta result is unchanged; a perturbation h(n) = n/log n is not O(n/(log n)**2) and is outside the theorem` |
| 240 | `46bb4c43` | `Rule` | `Akra-Bazzi Selection Recurrence` | `T(n) = T(n/5) + T(7n/10) + n has p solving 5**(-p) + (7/10)**p = 1 with p = 0.83978 < 1, so T(n) = Theta(n); the BFPRT median-of-medians recurrence is T(n) <= T(ceil(n/5)) + T(7n/10 + 6) + a*n and also gives Theta(n) (p numerically checked)` |
| 241 | `c4901d30` | `Rule` | `Akra-Bazzi Quicksort-Like Split` | `T(n) = T(n/5) + T(4n/5) + n has p = 1 so T(n) = Theta(n log n); machine-checked: T(n)/(n ln n) with floor splits stays in a band over n = 1e3..1e6 and tends toward the entropy constant 1/(-0.2 ln 0.2 - 0.8 ln 0.8) = 1.9984 (machine-checked to within 0.15 at n = 1e6)` |
| 242 | `5fd9178c` | `Rule` | `Akra-Bazzi Unequal Split Example` | `T(n) = T(n/2) + T(n/3) + n has p = 0.78788 < 1, integral term dominates and T(n) = Theta(n); with floors T(n)/n increases from 4.66 (n = 1e3) to 5.70 (n = 1e6) toward the limit 1/(1 - 1/2 - 1/3) = 6 (machine-checked)` |
| 243 | `7597ec3c` | `Rule` | `Akra-Bazzi Constants versus Theta` | `Akra-Bazzi gives only Theta(.): the leading constant and periodic fluctuations require the Mellin or Dirichlet series approach; e.g. merge sort worst case W(n) = n*ceil(log2 n) - 2**ceil(log2 n) + 1 = n log2 n + n*theta(log2 n) with theta periodic of period 1 in log2 n (machine-checked for 2 <= n < 600)` |
| 244 | `36518992` | `Rule` | `Drmota-Szpankowski Fluctuations` | `For T(n) = a_1*T(floor(b_1*n)) + a_2*T(ceil(b_2*n)) + g(n) the asymptotics are n**p*P(log n) + lower terms with P periodic when log b_1/log b_2 is rational, and with a constant leading factor (no oscillation) when log b_1/log b_2 is irrational (Drmota-Szpankowski, Mellin transform of the Dirichlet generating function); merge sort has the rational case with ratio 1 and shows the periodic term` |


#### P05.C03 Exact solutions of binary-digit divide-and-conquer recurrences  (leaves 245..252, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 245 | `5e6ba2f4` | `Rule` | `Josephus Recurrence` | `J(1) = 1, J(2n) = 2*J(n) - 1, J(2n+1) = 2*J(n) + 1 has J(n) = 2*(n - 2**floor(log2 n)) + 1 = binary cyclic left shift of n (machine-checked for n < 300)` |
| 246 | `16899fa2` | `Rule` | `Stern Diatomic Sequence` | `s(0) = 0, s(1) = 1, s(2n) = s(n), s(2n+1) = s(n) + s(n+1): terms 0,1,1,2,1,3,2,3,1,4,3,5,2,5,3,4; GF sum s(n)*x**n = x*prod_(k>=0) (1 + x**(2**k) + x**(2**(k+1))) (functional equation F(x) = (1 + x + x**2)*F(x**2)); the maximum on [2**k, 2**(k+1)] is F_(k+2) (machine-checked k <= 10); s(n)/s(n+1) enumerates the positive rationals (Calkin-Wilf)` |
| 247 | `26fdd372` | `Rule` | `Binary Digit Sum Recurrence` | `A(n) = A(floor(n/2)) + A(ceil(n/2)) + floor(n/2) with A(1) = 0 satisfies A(n) = sum_(k<n) s_2(k) (total number of 1 bits below n), with A(2**m) = m*2**(m-1) (machine-checked); asymptotically A(n) = (n/2)*log2 n + n*Delta(log2 n), with Delta continuous periodic and nowhere differentiable (Trollope-Delange)` |
| 248 | `184b6ade` | `Rule` | `Binary Search Recurrence` | `B(1) = 1, B(n) = B(floor(n/2)) + 1 gives B(n) = floor(log2 n) + 1 = number of bits of n (machine-checked)` |
| 249 | `836644ca` | `Rule` | `Leaf Count Recurrence` | `T(1) = 1, T(n) = T(floor(n/2)) + T(ceil(n/2)) + 1 gives T(n) = 2n - 1 (machine-checked), the number of nodes of a balanced binary recursion tree` |
| 250 | `06eac560` | `Rule` | `Tower of Hanoi Recurrence` | `H(0) = 0, H(n) = 2*H(n-1) + 1 gives H(n) = 2**n - 1 (machine-checked)` |
| 251 | `29dbc5d3` | `Rule` | `n log n Forcing` | `T(n) = 2*T(n/2) + n*log2 n, T(1) = 0 has T(2**k) = 2**k*k*(k+1)/2 (machine-checked), so T(n) = (n/2)*(log2 n)**2 + (n/2)*log2 n: the master theorem Case 2 with k = 1` |
| 252 | `7e838050` | `Rule` | `Mellin Transform Method for Digit Recurrences` | `For a(n) with a(2n) and a(2n+1) expressed through a(n), the Dirichlet series sum a(n)/n**s satisfies a functional equation with poles at s = 1 + 2*pi*i*k/log 2; their residues give the Fourier coefficients of the periodic term in the asymptotic expansion (Flajolet, Grabner, Kirschenhofer, Prodinger, Tichy)` |


#### P05.C04 Master theorem: gap region, subtractive and rounding facts  (leaves 253..257, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 253 | `1e906847` | `Rule` | `Master Theorem Gap Region` | `Case 2 as stated needs f = Theta(n**c*(log n)**k); functions strictly between polynomial regimes without such form (for example f(n) = n**c*2**sqrt(log n), which is Omega(n**c*(log n)**k) for every k but o(n**(c+eps))) are not covered by the three cases or by the extended Case 2; use the level sum T(n) = sum_(j<=log_b n) a**j*f(n/b**j) directly or Akra-Bazzi's integral` |
| 254 | `16d48018` | `Rule` | `Regularity Condition Failure` | `Case 3 needs a*f(n/b) <= delta*f(n) (delta < 1) for large n; it holds for polynomial f with exponent above c but can fail for f with violent oscillation between scales, in which case T(n) = Theta(f(n)) may be false and the level sum must be evaluated exactly (the Akra-Bazzi integral formula needs only polynomial growth of g and no regularity)` |
| 255 | `36adbbdc` | `Rule` | `Subtractive Recurrences` | `T(n) = a*T(n-1) + f(n): a = 1 and f = Theta(n**d) give Theta(n**(d+1)); a > 1 gives Theta(a**n) when f is polynomial; a < 1 gives Theta(f(n)); machine-checked: T(n) = T(n-1) + 1 gives n+1 and T(n) = 2*T(n-1) + 1 gives 2**(n+1) - 1 with T(0) = 1` |
| 256 | `76afd628` | `Rule` | `Rounding Changes Constants not Classes` | `T(n) = 2*T(floor(n/2)) + n with T(1) = 1 has the exact form T(n) = sum_(j=0..L-1) 2**j*floor(n/2**j) + 2**L with L = floor(log2 n) (machine-checked for n < 400), while the ceiling version has a different Theta(n) term; both are Theta(n log n)` |
| 257 | `81600bce` | `Rule` | `Failure of Akra-Bazzi Hypotheses` | `Not covered: a_i <= 0 (cancellation between branches), b_i >= 1 (no size reduction), perturbations h_i not O(x/(log x)**2), g not polynomially bounded, and coefficients a_i depending on n; in these cases use substitution to a C-finite or P-recursive recurrence, generating functions or Mellin analysis` |


### Part P06 — SYMBOLIC METHOD OF FLAJOLET-SEDGEWICK: UNLABELLED AND LABELLED CONSTRUCTIONS  (leaves 258..306)


#### P06.C01 Constructions on unlabelled classes: ordinary generating function rules  (leaves 258..269, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 258 | `f246be88` | `Rule` | `Combinatorial Class: A class A is a set of objects with a size function \|.\|: A` | `N such that each A_n = {a : \|a\| = n} is finite; its OGF is A(z) = sum_(a in A) z**\|a\| = sum_n a_n*z**n; the neutral class E has one object of size 0 (OGF 1) and the atomic class Z one object of size 1 (OGF z)` |
| 259 | `4f68bd3d` | `Rule` | `Admissible Construction` | `A construction Phi is admissible if the counting sequence of Phi(B, C, ...) depends only on the counting sequences of B, C, ...; admissibility lets the OGF of the result be computed by a series operator Phi_OGF and is the foundation of the symbolic method (Flajolet-Sedgewick Theorem I.1)` |
| 260 | `ddc2176e` | `Rule` | `Disjoint Union Rule` | `A = B + C (disjoint union) gives A(z) = B(z) + C(z); the union of overlapping classes is made disjoint by coloring or by the inclusion-exclusion A = B + C - (B and C) at the level of counts` |
| 261 | `e5e8c59a` | `Rule` | `Cartesian Product Rule` | `A = B x C with \|(b,c)\| = \|b\| + \|c\| gives A(z) = B(z)*C(z); the k-fold product B**k has OGF B(z)**k` |
| 262 | `f6433f36` | `Rule` | `Sequence Rule` | `A = SEQ(B) = E + B + B x B + ... (requires B_0 = 0) gives A(z) = 1/(1 - B(z)); SEQ_k(B) has OGF B(z)**k, SEQ_(>=1)(B) has B/(1-B), SEQ_(<=k)(B) has (1 - B**(k+1))/(1 - B)` |
| 263 | `f40cf964` | `Rule` | `Multiset Rule` | `A = MSET(B) (unordered selections with repetition, B_0 = 0) gives A(z) = prod_(n>=1) (1 - z**n)**(-b_n) = exp(sum_(k>=1) B(z**k)/k) (the Euler transform of b); MSET of the atoms with sizes: MSET(SEQ_(>=1)(Z)) is the class of integer partitions with 1,1,2,3,5,7,11,15,22,30,42 (machine-checked)` |
| 264 | `0e511f08` | `Rule` | `Powerset Rule` | `A = PSET(B) (subsets, no repetition, B_0 = 0) gives A(z) = prod_(n>=1) (1 + z**n)**(b_n) = exp(sum_(k>=1) (-1)**(k-1)*B(z**k)/k); PSET(SEQ_(>=1)(Z)) counts partitions into distinct parts 1,1,1,2,2,3,4,5,6,8,10 (machine-checked)` |
| 265 | `c90b1947` | `Rule` | `Cycle Rule` | `A = CYC(B) (cyclic arrangements up to rotation, B_0 = 0) gives A(z) = sum_(k>=1) (phi(k)/k)*log(1/(1 - B(z**k))); CYC(Z + Z) counts binary necklaces 2,3,4,6,8,14,20,36,60 (machine-checked and equal to (1/n)*sum_(d\|n) phi(d)*2**(n/d))` |
| 266 | `0c911b4b` | `Rule` | `Restricted Constructions by Number of Components` | `SEQ_k(B) = B**k; MSET_k(B) = [u**k] exp(sum_(j>=1) u**j*B(z**j)/j) = cycle index Z(S_k)(B(z), B(z**2), ..., B(z**k)); PSET_k(B) = [u**k] exp(sum_(j>=1) (-1)**(j-1)*u**j*B(z**j)/j); CYC_k(B) = Z(C_k)(B(z), ..., B(z**k)) with C_k the cyclic group` |
| 267 | `7580e287` | `Rule` | `Pointing and Marking` | `Pointing Theta A (choose one atom as a mark) has OGF Theta A(z) = z*A'(z) (count n*a_n); rooted plane trees pointed in a node: z*P'(z) with coefficients n*C_(n-1) = 1, 2, 6, 20, 70 (machine-checked)` |
| 268 | `1e60e74e` | `Rule` | `Substitution Rule` | `A = B o C (replace each atom of B by an element of C) gives A(z) = B(C(z)) when C_0 = 0; SEQ(Z + Z**2) = SEQ(B) with B = z + z**2 counts compositions into parts 1 and 2: Fibonacci 1,1,2,3,5,8,13,21 (machine-checked)` |
| 269 | `af6d7a64` | `Rule` | `Implicit Specifications Theorem` | `A class defined by A = Phi(Z, A) with Phi in {+, x, SEQ, MSET, PSET, CYC} and well-founded (A_0 = 0 or Phi_A(0,0) = 0) has a unique solution; its OGF solves the corresponding equation order by order, so counting sequences are computed by iteration A <- Phi(z, A) in M iterations to precision M (machine-checked by fixed-point iteration for each tree class below)` |


#### P06.C02 Unlabelled specifications: standard classes  (leaves 270..281, 12 leaves)

| ord | key | kind | expression | OGF equation and counting sequence (each machine-checked by fixed-point iteration or direct count) |
|---:|:---|:---|:---|:---|
| | | | **Trees and tree-like classes** | |
| 270 | `23b93fec` | `Row` | `Rooted plane (ordered) trees by nodes: P = Z x SEQ(P)` | `P = z/(1 - P) => P = z*C(z); counts 1,1,2,5,14,42,132 (Catalan C_(n-1))` |
| 271 | `4868579d` | `Row` | `Binary trees by internal nodes: B = E + Z x B x B` | `B = 1 + z*B**2; counts 1,1,2,5,14,42,132` |
| 272 | `b7c65373` | `Row` | `Unary-binary (Motzkin) trees: U = Z x (E + U + U x U)` | `U = z*(1 + U + U**2); counts 1,1,2,4,9,21,51,127` |
| 273 | `652260a8` | `Row` | `Rooted unlabelled non-plane trees: T = Z x MSET(T)` | `T = z*exp(sum_(k>=1) T(z**k)/k); counts 1,1,2,4,9,20,48,115,286,719,1842 (A000081, Polya-Otter)` |
| 274 | `d23092bf` | `Row` | `Ternary plane trees: T = E + Z x T**3` | `T = 1 + z*T**3; counts 1,1,3,12,55,273 (C(3n,n)/(2n+1))` |
| | | | **Words, compositions and partitions** | |
| 275 | `096ac339` | `Row` | `Compositions of n: SEQ(SEQ_(>=1)(Z))` | `(1-z)/(1-2*z); counts 1,1,2,4,8,...` |
| 276 | `aeadd1d3` | `Row` | `Compositions with parts in {1,2}: SEQ(Z + Z**2)` | `1/(1-z-z**2); 1,1,2,3,5,8,13,21` |
| 277 | `a24447c4` | `Row` | `Words over a 3-letter alphabet with no aa (a, b, c)` | `(1+z)/(1-2*z); 1,3,6,12,24,48,96` |
| 278 | `283d109a` | `Row` | `Partitions: MSET(SEQ_(>=1)(Z))` | `prod 1/(1-z**n); 1,1,2,3,5,7,11,15,22,30,42` |
| 279 | `746df207` | `Row` | `Partitions into distinct parts: PSET(SEQ_(>=1)(Z))` | `prod (1+z**n); 1,1,1,2,2,3,4,5,6,8,10` |
| 280 | `c5060ba8` | `Row` | `Binary necklaces: CYC(Z + Z)` | `sum_k (phi(k)/k)*log(1/(1-2*z**k)); 0,2,3,4,6,8,14,20,36,60 (n >= 0)` |
| 281 | `987607c9` | `Row` | `Cycles of atoms CYC(Z)` | `sum_k (phi(k)/k)*log(1/(1 - z**k)); one cycle of each size, 0,1,1,1,1,1` |


#### P06.C03 Constructions on labelled classes: exponential generating function rules  (leaves 282..292, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 282 | `c0ea5ce1` | `Rule` | `Labelled Product` | `A = B * C (partitional product: the label set is split between the two components in all ways) gives the EGF A(z) = B(z)*C(z), i.e. a_n = sum_k C(n,k)*b_k*c_(n-k)` |
| 283 | `2a80068a` | `Rule` | `Labelled Sequence, Set and Cycle` | `SEQ(B) has EGF 1/(1-B(z)); SET(B) has EGF e**B(z); CYC(B) has EGF log(1/(1-B(z))); each requires B_0 = 0; with k components: SEQ_k = B**k, SET_k = B**k/k!, CYC_k = B**k/k` |
| 284 | `61d5065b` | `Rule` | `Permutations as Sets of Cycles` | `SET(CYC(Z)) has EGF exp(log(1/(1-z))) = 1/(1-z), counts n!; with cycles of length >= 2: SET(CYC_(>=2)(Z)) has EGF e**(-z)/(1-z), counts derangements 1,0,1,2,9,44,265,1854 (machine-checked)` |
| 285 | `f8e62541` | `Rule` | `Set Partitions as Sets of Sets` | `SET(SET_(>=1)(Z)) has EGF exp(e**z - 1), counts Bell numbers 1,1,2,5,15,52,203,877,4140,21147 (machine-checked); SEQ(SET_(>=1)(Z)) has EGF 1/(2 - e**z), counts Fubini numbers 1,1,3,13,75,541,4683,47293 (machine-checked)` |
| 286 | `132b1425` | `Rule` | `Cayley Rooted Labelled Trees` | `T = Z * SET(T) gives T(z) = z*e**T(z), t_n = n**(n-1); machine-checked 1,2,9,64,625,7776,117649; unrooted labelled trees have EGF T - T**2/2 with counts n**(n-2)` |
| 287 | `6f6f1a35` | `Rule` | `Labelled Boxed Product` | `The boxed product A = B**box x C (the minimal label is forced into the B component) has EGF A(z) = integral_0^z B'(t)*C(t) dt, equivalently A'(z) = B'(z)*C(z); it translates recursive definitions of increasing structures (increasing trees, alternating permutations) into differential equations; B = Z gives integral of C, used for the Euler zigzag specification` |
| 288 | `079f73d0` | `Rule` | `Labelled Pointing and Substitution` | `Pointing Theta A has EGF z*A'(z) (counts n*a_n); substitution B o C has EGF B(C(z)) with C_0 = 0; example: sets of lists SET(SEQ_(>=1)(Z)) = exp(z/(1-z)) with counts 1,1,3,13,73,501 (Lah sums)` |
| 289 | `38952715` | `Rule` | `Multiset Absent in Labelled World` | `Labels make all atoms distinct, so there are no repeated elements: MSET and PSET coincide with SET (EGF e**B(z)) and the cycle-index rule reduces to dividing by the group order, e.g. SET_k(B) = B(z)**k/k!` |
| 290 | `75524635` | `Rule` | `Fundamental Theorem of the Symbolic Method` | `Any class built from Z and E by + , x, SEQ, SET, MSET, PSET, CYC, pointing and substitution has its OGF (unlabelled) or EGF (labelled) obtained by the same expression with these operators replaced by the OGF/EGF operators of the Theorem I.1 and I.2 of Flajolet-Sedgewick (Sections I.1-I.6), valid coefficientwise as formal series` |
| 291 | `f071295e` | `Rule` | `Cycle Index Translation` | `For a class built by distributing atoms of a class B in the slots of a structure with symmetry group G, the unlabelled OGF is the cycle index Z(G) evaluated at (B(z), B(z**2), ..., B(z**n)); e.g. unordered pairs MSET_2(B) = (B(z)**2 + B(z**2))/2 and PSET_2(B) = (B(z)**2 - B(z**2))/2` |
| 292 | `4ce0dde4` | `Rule` | `Polya Enumeration as Symbolic Method` | `Polya's enumeration theorem (weighted Burnside) is the substitution of the weight-GF b(z), b(z**2), ... into the cycle index of the group; for the cyclic group C_n it recovers the necklace counts (1/n)*sum_(d\|n) phi(d)*k**(n/d) (machine-checked for k = 2 against CYC(Z+Z))` |


#### P06.C04 Labelled specifications: standard classes  (leaves 293..306, 14 leaves)

| ord | key | kind | expression | EGF equation and counting sequence (each machine-checked by series computation) |
|---:|:---|:---|:---|:---|
| | | | **Permutations and mappings** | |
| 293 | `05accb97` | `Row` | `Permutations: SET(CYC(Z))` | `1/(1-z); n!` |
| 294 | `94006878` | `Row` | `Derangements: SET(CYC_(>=2)(Z))` | `e**(-z)/(1-z); 1,0,1,2,9,44,265,1854` |
| 295 | `2311ff17` | `Row` | `Permutations with exactly k cycles: SET_k(CYC(Z))` | `(log(1/(1-z)))**k/k!; Stirling numbers c(n,k): k = 2 gives 0,0,1,3,11,50,274` |
| 296 | `a694df53` | `Row` | `Involutions: SET(CYC_(<=2)(Z))` | `e**(z + z**2/2); 1,1,2,4,10,26,76,232` |
| 297 | `2912a5dc` | `Row` | `Mappings (functional graphs): SET(CYC(T)) with T = Z SET(T)` | `1/(1-T(z)); n**n` |
| | | | **Set partitions and surjections** | |
| 298 | `3270cbb6` | `Row` | `Set partitions: SET(SET_(>=1)(Z))` | `exp(e**z - 1); Bell numbers` |
| 299 | `a1b6f080` | `Row` | `Ordered set partitions / surjections: SEQ(SET_(>=1)(Z))` | `1/(2 - e**z); Fubini numbers 1,1,3,13,75,541,4683,47293` |
| 300 | `7e9944a5` | `Row` | `Set partitions into k blocks: SET_k(SET_(>=1)(Z))` | `(e**z - 1)**k/k!; S(n,k)` |
| 301 | `aca54c53` | `Row` | `Set partitions with blocks of size >= 2` | `exp(e**z - 1 - z); 1,0,1,1,4,11,41,162,715` |
| 302 | `4d5d7e9d` | `Row` | `Surjections onto exactly k labels: SEQ_k(SET_(>=1)(Z))` | `(e**z - 1)**k; k!*S(n,k)` |
| | | | **Trees** | |
| 303 | `d98afee2` | `Row` | `Rooted labelled trees: T = Z * SET(T)` | `T = z*e**T; n**(n-1)` |
| 304 | `e5bc55ef` | `Row` | `Rooted forests: SET(T)` | `e**T(z) = T(z)/z; (n+1)**(n-1)` |
| 305 | `b41a9d69` | `Row` | `Unrooted labelled trees` | `T - T**2/2; n**(n-2)` |
| 306 | `6de1a096` | `Row` | `Increasing binary trees (boxed product): B = 1 + Z**box * B * B` | `B' = B**2 so B = 1/(1-z); n! trees (machine-checked: integral of B**2 reproduces 1/(1-z))` |


### Part P07 — LAGRANGE INVERSION AND ALGEBRAIC GENERATING FUNCTIONS  (leaves 307..334)


#### P07.C01 Lagrange inversion: all standard forms with checked examples  (leaves 307..322, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 307 | `d255bf76` | `Rule` | `Lagrange-Burmann Basic Form` | `If y = x*phi(y) with phi(0) != 0 then [x**n] y = (1/n)*[w**(n-1)] phi(w)**n (n >= 1); more generally [x**n] y**k = (k/n)*[w**(n-k)] phi(w)**n (machine-checked for phi in {(1+w)**2, e**w, 1/(1-w), 1+w+w**2, (1+w)**3}, k = 1,2,3, n <= 13)` |
| 308 | `22cf0956` | `Rule` | `Lagrange-Burmann Composition Form` | `For any series H: [x**n] H(y(x)) = (1/n)*[w**(n-1)] H'(w)*phi(w)**n (n >= 1); the form without derivative of H is [x**n] H(y) = [w**n] H(w)*phi(w)**(n-1)*(phi(w) - w*phi'(w)) (both machine-checked with H = e**w)` |
| 309 | `47043e66` | `Rule` | `Lagrange Second Form with Denominator` | `[x**n] F(y(x))/(1 - x*phi'(y(x))) = [w**n] F(w)*phi(w)**n for n >= 0 (machine-checked); this form includes n = 0, avoids derivatives of F, and the factor 1/(1 - x*phi'(y)) is the Jacobian of the substitution` |
| 310 | `10c39df4` | `Rule` | `Lagrange Inversion for an Analytic Inverse` | `If z = f(w) with f(0) = 0, f'(0) != 0 and w = g(z) is its inverse then [z**n] g = (1/n)*[w**(n-1)] (w/f(w))**n; [z**n] g**k = (k/n)*[w**(n-k)] (w/f(w))**n, which is the phi = w/f case of the basic form` |
| 311 | `fe9438e7` | `Rule` | `Inversion Coefficient Formula via Bell Polynomials` | `With f(w) = sum f_k*w**k/k!, f_0 = 0, f_1 != 0 the inverse has g_n = (1/f_1**n)*sum_(k=1..n-1) (-1)**k*n**(k rising)*B_(n-1,k)(f^_1,...,f^_(n-k)) with f^_k = f_(k+1)/((k+1)*f_1), n >= 2` |
| 312 | `81916f35` | `Rule` | `Raney Numbers and Fuss-Catalan Powers` | `If B_p = 1 + x*B_p**p then [x**n] B_p**r = r/(p*n + r)*C(p*n + r, n) for all real r (Raney, Graham-Knuth-Patashnik 5.60); r = 1 gives Fuss-Catalan C(pn,n)/((p-1)n+1), p = 2, r = 1 gives Catalan (machine-checked for p = 2..5, r = 1..3, n <= 8)` |
| 313 | `7b9a7022` | `Rule` | `Tree Function Exponential Powers` | `With T = x*e**T, [x**n] e**(alpha*T) = alpha*(alpha+n)**(n-1)/n! for all alpha (machine-checked for alpha = 1, 2, -1, 3 and n <= 11); alpha = 1 gives (n+1)**(n-1)/n!, alpha = 0 gives the constant 1; sum_k C(n,k)*alpha*(alpha+k)**(k-1)*beta*(beta+n-k)**(n-k-1) = (alpha+beta)*(alpha+beta+n)**(n-1) (Abel binomial identity)` |
| 314 | `000e9c8e` | `Rule` | `Lambert W Series` | `W(x) = sum_(n>=1) (-n)**(n-1)*x**n/n! = x - x**2 + 3x**3/2 - 8x**4/3 + 125x**5/24 - ..., radius 1/e, obtained by reverting w*e**w (machine-checked); W(x) = -T(-x) with T the Cayley tree function` |
| 315 | `3db72bab` | `Rule` | `Series Solution of x**p - x + z = 0` | `x = sum_(k>=0) C(p*k,k)*z**((p-1)*k+1)/((p-1)*k+1), convergent for abs(z) <= (p-1)*p**(-p/(p-1)); p = 3 verified to degree 12 as a formal root of x**3 - x + z (machine-checked)` |
| 316 | `79b4aade` | `Rule` | `Reversions of Standard Functions` | `arcsin x = sum (2n)!/(4**n*(n!)**2*(2n+1))*x**(2n+1) from sin x, arctan x inverse gives tan x with Euler tangent numbers 1,2,16,272 (x**(2n+1)/(2n+1)! scaling), and revert(x*e**x) = W(x), revert(x - x**2) = x*C(x) (all machine-checked to order 11-19)` |
| 317 | `dd823c7e` | `Rule` | `Catalan via Lagrange` | `y = x*(1+y)**2 gives [x**n] y = (1/n)*[w**(n-1)] (1+w)**(2n) = (1/n)*C(2n,n-1) = C(2n,n)/(n+1) = C_n; also B = 1 + x*B**2 is y/x + 1` |
| 318 | `99c4c21b` | `Rule` | `Cayley via Lagrange` | `T = x*e**T has phi = e**w and [x**n] T = (1/n)*[w**(n-1)] e**(n*w) = n**(n-1)/n! giving n**(n-1) rooted labelled trees; the EGF identity T - T**2/2 gives n**(n-2) unrooted trees` |
| 319 | `0aec25e2` | `Rule` | `Lagrange-Good Multivariate Inversion` | `For y_i = x_i*phi_i(y_1..y_m), [x**n] H(y) = [w**n] H(w)*prod_i phi_i(w)**(n_i)*det(delta_ij - (w_j/phi_i)*d phi_i/d w_j) (Good, 1960); the Jacobian determinant is the multivariate analogue of 1 - w*phi'/phi; used for multitype trees and multivariate Lagrangean systems` |
| 320 | `a76163bc` | `Rule` | `Lagrange Reversion for Implicit Equations` | `If y = a + t*G(y) (Lagrange's original form) then H(y) = H(a) + sum_(n>=1) (t**n/n!)*D**(n-1)[H'(a)*G(a)**n] (derivative form, D = d/da); it is the same theorem as the coefficient form with x = t, phi = G(a + .) via translation` |
| 321 | `ce6880f0` | `Rule` | `Cycle Lemma Proof of Lagrange Inversion` | `For phi with nonnegative coefficients, (1/n)*[w**(n-1)] phi**n counts, by Dvoretzky-Motzkin's cycle lemma, the sequences (s_1..s_n) with weights in phi whose partial sums first reach -1 at step n: among the n cyclic rotations of any sequence with total -1 exactly one has that property` |
| 322 | `2367bda9` | `Rule` | `Lagrange Inversion for Formal Laurent Series` | `If f(w) = w*u(w) with u(0) != 0 and g is its compositional inverse then for every integer k != 0 and every Laurent series H: k*[z**k] H(g(z)) = [w**(-1)] H'(w)*f(w)**(-k) (residue form); it is the starting point of the proofs by residues` |


#### P07.C02 Algebraic generating functions: definitions, minimal polynomials and structure  (leaves 323..334, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 323 | `7e7d4e89` | `Rule` | `Algebraic Power Series` | `F(x) in K[[x]] is algebraic if P(x, F(x)) = 0 for some nonzero P in K[x,y]; the algebraic series form a subfield of K((x)) closed under + , x, 1/, composition with algebraic, and differentiation and integration only up to adding logarithms (integral of algebraic is not algebraic in general); coefficient sequences of algebraic series are P-recursive` |
| 324 | `7c1b8404` | `Rule` | `Minimal Polynomials of Standard Generating Functions` | `Catalan C: x*C**2 - C + 1 = 0; Motzkin M: x**2*M**2 + (x-1)*M + 1 = 0; large Schroeder S: x*S**2 + (x-1)*S + 1 = 0; central binomial B: (1-4x)*B**2 = 1; central Delannoy: (1-6x+x**2)*D**2 = 1; central trinomial: (1-2x-3x**2)*U**2 = 1 (all machine-checked as formal identities to degree 19)` |
| 325 | `ca404c20` | `Rule` | `Algebraic Equation from Combinatorial Specification` | `A specification by + , x, SEQ and recursion without MSET/CYC translates into polynomial equations: y = x*phi(y) with phi polynomial or rational gives algebraic y; the resultant of the system with respect to auxiliary variables eliminates them to the minimal polynomial (Groebner basis or resultant)` |
| 326 | `e100a8dd` | `Rule` | `Chomsky-Schutzenberger Theorem` | `The generating function of an unambiguous context-free language, counted by word length, is algebraic over Q(x) (Chomsky-Schutzenberger 1963); hence a language with transcendental GF is inherently ambiguous (Flajolet's criterion); regular languages give rational GFs` |
| 327 | `5b54cbe1` | `Rule` | `Newton-Puiseux Expansions at a Singularity` | `Near a singular point rho, an algebraic function has a convergent Puiseux expansion F(x) = sum_(k>=k_0) c_k*(1 - x/rho)**(k/m) for some integer m (ramification index); the first non-analytic exponent alpha = j/m gives coefficients [x**n] F ~ c*rho**(-n)*n**(-alpha-1)/Gamma(-alpha); typical exponents are 1/2 (n**(-3/2)) and -1/2 (n**(-1/2))` |
| 328 | `22a08547` | `Rule` | `Algebraic Singularity Types` | `A square-root singularity (alpha = 1/2) occurs for tree-like classes via Theorem VII.3 (smooth implicit-function schema): y(z) = tau - gamma*sqrt(1 - z/rho) + O(1 - z/rho), coefficients gamma*rho**(-n)/(2*sqrt(pi)*n**(3/2)); the exponent -1/2 occurs for 1/sqrt(1-4x)-type functions (central binomial: 4**n/sqrt(pi*n))` |
| 329 | `0b8a66fe` | `Rule` | `Smooth Implicit-Function Schema (Flajolet-Sedgewick Theorem VII.3)` | `If y = G(z, y) with G analytic, nonnegative coefficients, G(0,0) = 0, G_y(0,0) = 0, G nonlinear in y and a positive solution (r, s) of the characteristic system G(r,s) = s, G_y(r,s) = 1 inside the analyticity domain, then y has a square-root singularity y = s - gamma*sqrt(1-z/r) + O(1-z/r) with gamma = sqrt(2*r*G_z(r,s)/G_yy(r,s)), and if aperiodic [z**n] y = gamma/(2*sqrt(pi*n**3))*r**(-n)*(1 + O(1/n))` |
| 330 | `f04ea6d1` | `Rule` | `Simple Variety of Trees Asymptotics` | `For y = z*phi(y) with phi analytic, phi(0) != 0, nonnegative coefficients, and tau in (0, R) solving tau*phi'(tau) = phi(tau): rho = tau/phi(tau) and [z**n] y ~ sqrt(phi(tau)/(2*pi*phi''(tau)))*rho**(-n)*n**(-3/2) (aperiodic case; periodic case gives a factor equal to the span); machine-checked ratios for Catalan (1/sqrt(pi), n = 2000) and Cayley (1/sqrt(2*pi), n = 400)` |
| 331 | `61e0e98f` | `Rule` | `Drmota-Lalley-Woods Theorem` | `A positive, strongly connected, nonlinear polynomial system y = Phi(z, y) (of algebraic functions) has all components with a common square-root dominant singularity at rho and coefficients [z**n] y_j ~ c_j*rho**(-n)*n**(-3/2) in the aperiodic case (Drmota 1997, Lalley 1993, Woods 1997; Flajolet-Sedgewick Theorem VII.6); it governs context-free-like enumeration problems` |
| 332 | `2b31c9d0` | `Rule` | `Exp-Log Schema` | `For F = exp(G) type classes (sets of components, G with algebraic-logarithmic singularity of exponent kappa: G(z) ~ kappa*log(1/(1 - z/rho)) + lambda) the counts satisfy [z**n] F = e**(lambda + r_0)*n**(kappa-1)*rho**(-n)/Gamma(kappa)*(1 + O((log n)**(-2))) and the number of components has mean kappa*(log n - psi(kappa)) + lambda + r_1 and variance O(log n) (Flajolet-Sedgewick Theorem VII.1); covers permutations (kappa = 1), polynomials over finite fields, 2-regular graphs` |
| 333 | `7eea0314` | `Rule` | `Inverse Function Schema` | `If y = z*phi(y)-type inverse with a branching singularity then [z**n] y ~ C*n**(-3/2)*rho**(-n); the first-order relation between phi and the characteristic equation tau*phi'(tau) = phi(tau) is the saddle (branch point) condition, independent of whether phi is polynomial or entire` |
| 334 | `f3a5b28d` | `Rule` | `Bernoulli and Pointing in Algebraic Classes` | `For classes with implicit equation y = z*phi(y) the pointed class has OGF z*y'(z) = y/(1 - z*phi'(y)) which has a pole (1/sqrt singularity) at rho: coefficients n*y_n ~ c*rho**(-n)*n**(-1/2)` |


### Part P08 — HOLONOMIC FUNCTIONS AND P-RECURSIVE SEQUENCES  (leaves 335..375)


#### P08.C01 Holonomic (D-finite) functions and P-recursive sequences: definitions and closure  (leaves 335..351, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 335 | `c47ccbed` | `Rule` | `D-finite Function` | `F in K[[x]] (K of characteristic 0) is D-finite (holonomic in one variable) if a_r(x)*F**(r) + ... + a_1(x)*F' + a_0(x)*F = 0 for polynomials a_i(x) in K[x], a_r != 0; the minimal r is its order; equivalently the derivatives of F span a finite-dimensional space over K(x)` |
| 336 | `525de81b` | `Rule` | `P-recursive Sequence` | `(s_n) is P-recursive if P_r(n)*s_(n+r) + ... + P_0(n)*s_n = 0 for all n >= 0 with polynomials P_i in K[n], P_r != 0; the integer r is the order and max deg P_i the degree; leading coefficient zeros (singularities) are the integers n where P_r(n) = 0 and may force extra initial values` |
| 337 | `f79d28f7` | `Rule` | `Stanley Theorem` | `A power series is D-finite iff its coefficient sequence is P-recursive (Stanley 1980); the orders correspond up to the degrees: an ODE of order r and polynomial degree d gives a recurrence of order at most d + (shift range) and a recurrence of order r' and degree d' gives an ODE of order at most d' + 1` |
| 338 | `1d8c86b1` | `Rule` | `Order-Degree Translation` | `If sum_(i<=r) a_i(x)*F**(i) = 0 with max deg a_i = d then the coefficient recurrence has order at most d + max_i (i - ord_0 a_i) and polynomial degree at most r; conversely a recurrence of order r and degree d corresponds to an ODE of order at most d (via multiplication by x**k) and degree at most r + something; machine-found ODE orders below match the recurrences` |
| 339 | `cb099b9f` | `Rule` | `Closure Under Sum and Product` | `D-finite series form a ring: if F has order r and G order s then F + G has order <= r + s and F*G has order <= r*s (the algebra generated by F, F', ... over K(x) has dimension <= r*s over K(x)); the same orders hold for P-recursive sequences under sum and Cauchy product` |
| 340 | `45edc423` | `Rule` | `Closure Under Hadamard Product` | `The Hadamard product sum a_n*b_n*x**n of D-finite series is D-finite of order <= r*s (Stanley), as is the termwise product of P-recursive sequences; C(2n,n)*C_n is hypergeometric (order 1) with ratio (2*(2n+1)/(n+1))*(2*(2n+1)/(n+2)) (machine-found order 1)` |
| 341 | `847adc3c` | `Rule` | `Closure Under Substitution and Composition` | `If F is D-finite and A is algebraic with A(0) = 0 then F(A(x)) is D-finite; if F is D-finite and G is D-finite, F(G(x)) is D-finite iff e.g. G is algebraic or F is a polynomial in general (F = exp, G = exp gives e**(e**x - 1), the Bell EGF, which is not D-finite)` |
| 342 | `93e72176` | `Rule` | `Closure Under Integration, Differentiation, Partial Sums` | `D-finite series are closed under derivative, integral, F/(1-x), multiplication by rational functions, algebraic substitutions and partial sums sum_(k<=n) s_k; the sequence of partial sums of a P-recursive sequence is P-recursive of order at most r + 1` |
| 343 | `819d5fd3` | `Rule` | `Non-closure under Reciprocal and Composition` | `1/F is D-finite iff F'/F is algebraic (F = exp-algebraic type); 1/cos x = sec x is not D-finite; F(G(x)) with F, G both transcendental D-finite is usually not D-finite; the exponential of a D-finite series is D-finite iff its derivative is algebraic-logarithmic` |
| 344 | `64e32acc` | `Rule` | `Algebraic Implies D-finite` | `Every algebraic power series is D-finite (Abel-Cockle-Harley-Comtet) with an ODE of order at most deg_y of the minimal polynomial; Catalan GF has order 2 degree 2 ODE (machine-found); the converse fails: e**x, log(1+x), Bessel functions are D-finite and not algebraic` |
| 345 | `feb550a7` | `Rule` | `Rational and Hypergeometric Special Cases` | `Rational F gives order-1 ODE with polynomial coefficients of the form P*F' - P'*F... and a C-finite sequence (P_i constant); hypergeometric terms (s_(n+1)/s_n rational in n) are P-recursive of order 1; the sequence 1/(n**2+1) is hypergeometric (machine-found order 1)` |
| 346 | `a4b9cc23` | `Rule` | `Generalized Hypergeometric Functions are D-finite` | `pFq(a;b;x) with fixed parameters satisfies a linear ODE of order max(p, q+1) with polynomial coefficients (the hypergeometric equation), and its Taylor coefficients (a)_n/(b)_n/n! are hypergeometric terms; Bessel, Airy, erf, Legendre, Chebyshev and Heun functions are D-finite` |
| 347 | `1a11e3f2` | `Rule` | `Parametric Holonomy` | `Classical orthogonal polynomials, Bessel functions and hypergeometric functions are holonomic in the index n as well: Legendre (n+1)*P_(n+1) = (2n+1)*x*P_n - n*P_(n-1) (machine-checked at x = 1/3, n <= 24), Bessel x*(J_(n+1) + J_(n-1)) = 2n*J_n; the sequences are P-recursive in n with coefficients polynomial in n and x` |
| 348 | `c25b36e5` | `Rule` | `Harmonic Number Recurrence` | `H_n = sum_(k<=n) 1/k satisfies (n+2)*H_(n+2) - (2n+3)*H_(n+1) + (n+1)*H_n = 0 (order 2; machine-checked for n < 37), equivalent to H_(n+1) - H_n = 1/(n+1); generalised harmonic H_n^(m) are P-recursive of order 2` |
| 349 | `9b7d6295` | `Rule` | `Alternating Sign Matrices Are Not P-recursive` | `The ASM numbers A_n = prod_(k=0..n-1) (3k+1)!/(n+k)! (1,1,2,7,42,429,7436) have ratio A_(n+1)/A_n = (3n+1)!*n!/((2n)!*(2n+1)!) (machine-checked for n < 12), a ratio of factorials of different multiples of n and not a rational function; since A_n grows like (3*sqrt(3)/4)**(n**2) (faster than any (n!)**c*d**n) the sequence is not P-recursive; machine evidence: no recurrence of order <= 4 and degree <= 6 fits 70 terms` |
| 350 | `cc493321` | `Rule` | `Non-Holonomic Sequences and Functions` | `Not D-finite: Bernoulli numbers (as sequence), partition numbers p(n), Bell numbers, tan x and sec x (so Euler zigzag numbers), 1/cos, the prime sequence p_n, log n and n**alpha for alpha not in Z, sequences with a_n ~ (n!)**2 growth type mismatch; machine evidence: no recurrence of order <= 4 and degree <= 6 fits 70 terms of Bell numbers or of p(n)` |
| 351 | `5ff4db00` | `Rule` | `Growth Test for Holonomy` | `A P-recursive sequence has at most factorial-exponential growth a_n = (n!)**(p/q)*c**n*n**gamma*(1 + o(1)) in the generic (Birkhoff-Trjitzinsky) case with rational exponent p/q; sequences with growth n**(n**(1/2)) type or e**(sqrt n) (partitions) are not P-recursive; a D-finite series has only finitely many singularities (the zeros of a_r(x)) so x/(e**x - 1) (infinitely many poles) is not D-finite` |


#### P08.C02 Recurrences and differential equations found by exact guessing  (leaves 352..375, 24 leaves)

| ord | key | kind | expression | Recurrence P_r(n)*s_(n+r) + ... + P_0(n)*s_n = 0 (smallest order+degree found; machine-found and verified on the shown number of terms) |
|---:|:---|:---|:---|:---|
| | | | **Combinatorial and binomial-sum sequences** | |
| 352 | `7fc8daa3` | `Row` | `Catalan C_n` | `order 1, degree 1: (2 + 4*n)*s_n + (-2 - n)*s_(n+1) = 0 (machine-found by exact nullspace guessing; verified on 69 consecutive equations)` |
| 353 | `7fd83441` | `Row` | `Central binomial C(2n,n)` | `order 1, degree 1: (2 + 4*n)*s_n + (-1 - n)*s_(n+1) = 0 (machine-found by exact nullspace guessing; verified on 69 consecutive equations)` |
| 354 | `81f17111` | `Row` | `Squares of central binomials C(2n,n)**2` | `order 1, degree 2: (4 + 16*n + 16*n**2)*s_n + (-1 - 2*n - n**2)*s_(n+1) = 0 (machine-found by exact nullspace guessing; verified on 69 consecutive equations)` |
| 355 | `b3a78c77` | `Row` | `Motzkin numbers` | `order 2, degree 1: (3 + 3*n)*s_n + (5 + 2*n)*s_(n+1) + (-4 - n)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 356 | `9bb3213c` | `Row` | `Central Delannoy numbers` | `order 2, degree 1: (1 + n)*s_n + (-9 - 6*n)*s_(n+1) + (2 + n)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 357 | `1c0c76b1` | `Row` | `Central trinomial coefficients` | `order 2, degree 1: (3 + 3*n)*s_n + (3 + 2*n)*s_(n+1) + (-2 - n)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 358 | `12abe772` | `Row` | `Franel numbers sum_k C(n,k)**3` | `order 2, degree 2: (8 + 16*n + 8*n**2)*s_n + (16 + 21*n + 7*n**2)*s_(n+1) + (-4 - 4*n - n**2)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 359 | `ea2a74f7` | `Row` | `Apery numbers for zeta(2): sum_k C(n,k)**2*C(n+k,k)` | `order 2, degree 2: (1 + 2*n + n**2)*s_n + (25 + 33*n + 11*n**2)*s_(n+1) + (-4 - 4*n - n**2)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 360 | `5adccd80` | `Row` | `Apery numbers for zeta(3): sum_k C(n,k)**2*C(n+k,k)**2` | `order 2, degree 3: (1 + 3*n + 3*n**2 + n**3)*s_n + (-117 - 231*n - 153*n**2 - 34*n**3)*s_(n+1) + (8 + 12*n + 6*n**2 + n**3)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 361 | `3d2f4205` | `Row` | `Derangements D_n` | `order 2, degree 1: (1 + n)*s_n + (1 + n)*s_(n+1) + (-1)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 362 | `ed4a4485` | `Row` | `Involutions` | `order 2, degree 1: (1 + n)*s_n + (1)*s_(n+1) + (-1)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 363 | `25f0a700` | `Row` | `Fourth-power binomial sums sum_k C(n,k)**4` | `order 2, degree 3: (60 + 188*n + 192*n**2 + 64*n**3)*s_n + (42 + 82*n + 54*n**2 + 12*n**3)*s_(n+1) + (-8 - 12*n - 6*n**2 - n**3)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| | | | **Hypergeometric-type products and derangement-type sequences** | |
| 364 | `9f679d6a` | `Row` | `Binomial-central sums sum_k C(n,k)*C(2k,k)` | `order 2, degree 1: (5 + 5*n)*s_n + (-9 - 6*n)*s_(n+1) + (2 + n)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 365 | `bcd0ae67` | `Row` | `Large Schroeder numbers` | `order 2, degree 1: (n)*s_n + (-9 - 6*n)*s_(n+1) + (3 + n)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 366 | `92ba8805` | `Row` | `Arrangements sum_k n!/(n-k)!` | `order 2, degree 1: (1 + n)*s_n + (-3 - n)*s_(n+1) + (1)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| 367 | `3b9cc0a9` | `Row` | `Ternary tree numbers C(3n,n)/(2n+1)` | `order 1, degree 2: (6 + 27*n + 27*n**2)*s_n + (-6 - 10*n - 4*n**2)*s_(n+1) = 0 (machine-found by exact nullspace guessing; verified on 69 consecutive equations)` |
| 368 | `5f9d465b` | `Row` | `Double factorials (2n-1)!!` | `order 1, degree 1: (1 + 2*n)*s_n + (-1)*s_(n+1) = 0 (machine-found by exact nullspace guessing; verified on 69 consecutive equations)` |
| 369 | `ef98c6ab` | `Row` | `Alternating binomial-central sums sum_k (-1)**k*C(n,k)*C(2k,k)` | `order 2, degree 1: (3 + 3*n)*s_n + (-3 - 2*n)*s_(n+1) + (-2 - n)*s_(n+2) = 0 (machine-found by exact nullspace guessing; verified on 68 consecutive equations)` |
| | | | **Generating functions** | |
| 370 | `f8b96d60` | `Row` | `Catalan GF C(x)` | `(2)*f + (-2 + 10*x)*f' + (-x + 4*x**2)*f'' = 0 (order 2, degree 2; exact guess, verified on 65 coefficient equations)` |
| 371 | `f0d8fe8a` | `Row` | `Central binomial GF` | `(2)*f + (-1 + 4*x)*f' = 0 (order 1, degree 1; exact guess, verified on 67 coefficient equations)` |
| 372 | `d4ed012a` | `Row` | `Motzkin GF` | `(3 + 6*x)*f + (-3 + 7*x + 12*x**2)*f' + (-x + 2*x**2 + 3*x**3)*f'' = 0 (order 2, degree 3; exact guess, verified on 64 coefficient equations)` |
| 373 | `4beaff33` | `Row` | `Central Delannoy GF` | `(3 - x)*f + (-1 + 6*x - x**2)*f' = 0 (order 2, degree 2; exact guess, verified on 65 coefficient equations)` |
| 374 | `3369b282` | `Row` | `Squares of central binomials GF` | `(4)*f + (-1 + 32*x)*f' + (-x + 16*x**2)*f'' = 0 (order 2, degree 2; exact guess, verified on 65 coefficient equations)` |
| 375 | `0630b85c` | `Row` | `Apery zeta(2) GF` | `(3 + x)*f + (-1 + 22*x + 3*x**2)*f' + (-x + 11*x**2 + x**3)*f'' = 0 (order 2, degree 3; exact guess, verified on 64 coefficient equations)` |


### Part P09 — HOLONOMIC ALGORITHMS  (leaves 376..393)


#### P09.C01 Algorithms for holonomic sequences and functions  (leaves 376..393, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 376 | `591347e7` | `Rule` | `Guessing a Recurrence` | `Given terms s_0..s_(N-1) and bounds (r, d), solve the (N-r) x (r+1)*(d+1) linear system sum_(i<=r) sum_(j<=d) c_(ij)*n**j*s_(n+i) = 0 over Q (or modulo a prime and reconstruct); a solution is accepted when N >= (r+1)*(d+1) + safety terms (here r+d+3 more equations); exact Fraction nullspace guessing found all recurrences in the tables of this part` |
| 377 | `6d31a98e` | `Rule` | `Guessing Cost and Termination` | `Naive dense Gaussian elimination costs O(((r+1)*(d+1))**3 + N*((r+1)*(d+1))**2) rational operations; modular and evaluation-interpolation (Kauers; Bostan-Salvy-Schost) reduce coefficient swell; order-degree trade-off: smallest total r + d first, since a recurrence of order r and degree d can be traded for order r+1 and smaller degree (Kauers: Guessing Handbook)` |
| 378 | `1f2af983` | `Rule` | `Order Degree Trade-off` | `A holonomic sequence usually has a family of annihilators: lowering the order raises the degree and vice versa (Chyzak-Kauers-Salvy; Bostan-Chyzak-Lecerf-Salvy-Schost); the minimal-order operator has typically larger degree and larger integer coefficients; certificates are checked by recomputing a longer prefix` |
| 379 | `6c8f3d42` | `Rule` | `Gosper Algorithm Decision` | `For a hypergeometric term t_k (t_(k+1)/t_k rational) Gosper's algorithm decides whether sum t_k is hypergeometric: sum_(k<n) t_k = z_n with z_(k+1) - z_k = t_k and z_k/t_k rational; yes for k*k! (sum = n! - 1) and C(k,3) (sum = C(n,4)) and 1/(k(k+1)) (sum = 1 - 1/n), no for 1/k and for C(n,k) summed over k (machine-checked identities for the yes cases)` |
| 380 | `b2f8280c` | `Rule` | `Zeilberger Creative Telescoping` | `For F(n,k) proper hypergeometric, Zeilberger's algorithm finds polynomials a_0(n),...,a_r(n) and a rational G(n,k) with sum_i a_i(n)*F(n+i,k) = G(n,k+1) - G(n,k); summing over all k yields a P-recursive recurrence for s_n = sum_k F(n,k) of the order r found; the recurrences for Franel, Apery and central Delannoy numbers in this part are exactly of that type (machine-found by guessing, orders 2)` |
| 381 | `414f57c2` | `Rule` | `WZ Pairs and Certificates` | `A Wilf-Zeilberger pair (F,G) satisfies F(n+1,k) - F(n,k) = G(n,k+1) - G(n,k); then sum_k F(n,k) is independent of n and an identity is proved by checking one value; the certificate R(n,k) = G/F is rational and checking the pair is a finite rational-function identity` |
| 382 | `c5f1d7d4` | `Rule` | `Petkovsek Hyper Algorithm` | `Hyper finds all hypergeometric solutions (solutions s_(n+1)/s_n in Q(n)) of a linear recurrence with polynomial coefficients by Gosper-Petkovsek normal forms of the ratio and polynomial solutions of auxiliary recurrences; decides existence of a closed form made of hypergeometric terms (Petkovsek 1992); example: recurrence for n! and 2**n combination` |
| 383 | `93818f04` | `Rule` | `Abramov Rational and Polynomial Solutions` | `Abramov's algorithm finds all rational-function solutions of a linear recurrence with polynomial coefficients through a universal denominator bound computed from the leading and trailing coefficient shifts; polynomial solutions have degree bounded by the Newton polygon / indicial polynomial at infinity (Abramov-Petkovsek)` |
| 384 | `9b580177` | `Rule` | `D'Alembertian and Liouvillian Solutions` | `A d'Alembertian sequence is an iterated sum of hypergeometric terms h_1*sum h_2*sum ... ; Abramov-Petkovsek find all of them (1994); the solutions of a recurrence with coefficients in a field that are Liouvillian (built from hypergeometric terms by sums and interlacing) are found by Hendriks-Singer in the order 2 case` |
| 385 | `9f10f74d` | `Rule` | `Closure Algorithms with Operators` | `Given annihilating operators A (for F) and B (for G) in the Ore algebra K(x)<D>, the operators for F + G (least common left multiple), F*G (symmetric product via the module F^(i)*G^(j)), and F o algebraic are computed by linear algebra over K(x); for recurrence operators in K(n)<S> the same constructions give sum, Cauchy product and Hadamard product (gfun and the Maple/Mathematica packages implement them)` |
| 386 | `7b85d05a` | `Rule` | `Holonomic Ansatz in Several Variables` | `A function F(x_1..x_m) is holonomic if its annihilator ideal in the Weyl algebra has dimension m (Bernstein); multivariate sequences are holonomic (Zeilberger) if the module of shifts has dimension m; sums, definite integrals and diagonals of holonomic functions are holonomic (Zeilberger 1990, Lipshitz 1988, Lipshitz 1989)` |
| 387 | `e5398c26` | `Rule` | `Differentially Algebraic Functions` | `F is differentially algebraic if P(x, F, F', ..., F^(r)) = 0 for a nonzero polynomial P; D-finite functions are the linear case; e**(e**x - 1) is D-algebraic (F*F'' = F*F' + F'**2, machine-checked) but not D-finite; the Gamma function and the Riemann zeta function are not D-algebraic (Holder 1887, Hilbert)` |
| 388 | `9e97cb68` | `Rule` | `Singularities of D-finite Equations` | `The singularities of F satisfying a_r(x)*F**(r) + ... = 0 are contained in the zeros of a_r(x); the exponent at a regular singular point is a root of the indicial polynomial; coefficient asymptotics follow from Frobenius exponents: [x**n] F ~ rho**(-n)*n**(-alpha-1)*(log n)**k/Gamma(-alpha) for alpha a non-integer exponent at the dominant singularity (Fuchs-Frobenius transfer)` |
| 389 | `af99237a` | `Rule` | `Irregular Singular Points and Growth` | `A D-finite function with an irregular singular point at infinity (entire functions of exponential type such as e**x, Bessel) has coefficients decaying like 1/n!**(1/q); a finite irregular singularity at rho produces stretched exponentials s_n ~ rho**(-n)*e**(c*n**(1/q))*n**gamma (Birkhoff-Trjitzinsky, formal solutions of the recurrence)` |
| 390 | `14f70e13` | `Rule` | `Poincare-Perron Growth for Holonomic Sequences: If the recurrence P_r(n)*s_(n+r) + ... + P_0(n)*s_n = 0 has deg P_i = d (all i) with characteristic polynomial sum lim P_i(n)/n**d*z**i having roots of distinct modulus then each solution satisfies s_(n+1)/s_n` | `a characteristic root (Poincare-Perron); Birkhoff-Adams refines this to s_n ~ lambda**n*n**alpha*(1 + O(1/n)); see the difference equations catalog for the statements` |
| 391 | `82f84c71` | `Rule` | `Binary Splitting and Fast Evaluation` | `The N-th term (or the first N terms) of a P-recursive sequence of fixed order is computed by the matrix product M(N-1)*...*M(0) in a balanced product tree: O(M_int(N log N) log N) bit operations versus O(N**2 log N) naive for integer sequences; see the fallback part for baby-step giant-step and constants` |
| 392 | `71fdb730` | `Rule` | `Positivity and Sign Patterns` | `No general decision procedure for positivity of a P-recursive sequence is known (already for C-finite sequences it is tied to the Skolem-type problems); specific inequalities are proved by induction on the recurrence combined with cylindrical algebraic decomposition (Gerhold-Kauers, Kauers-Zeilberger), e.g. Turan-type inequalities for Legendre polynomials` |
| 393 | `21ef3569` | `Rule` | `Equality Testing of Holonomic Functions` | `Two D-finite series are equal iff the difference satisfies its annihilator and the first r + (largest singular index) coefficients vanish (initial values within the bound given by the order and the largest integer root of the leading polynomial); thus identities among special functions are proved by comparing finite initial data and an annihilator (the Holonomic Systems Approach)` |


### Part P10 — HANKEL DETERMINANTS, PADE APPROXIMANTS AND CONTINUED FRACTIONS  (leaves 394..444)


#### P10.C01 Hankel determinants and moment sequences  (leaves 394..420, 27 leaves)

| ord | key | kind | expression | Hankel determinants h_n = det(s_(i+j))_(0<=i,j<n) for n = 1..8 and the shifted variants (all machine-checked by exact integer determinant computation) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 394 | `894ccdf7` | `Rule` | `Hankel Matrix and Determinant: For a sequence s the Hankel matrix H_n^(k) = (s_(i+j+k))_(0<=i,j<n) has determinant h_n^(k) = det H_n^(k); the Hankel transform of s is (h_n^(0))_(n>=0) with h_0 = 1; Hankel determinants are invariant under the binomial transform s_n` | `sum_k C(n,k)*s_k (machine-checked for Bell numbers to n = 8)` |
| 395 | `5180854a` | `Rule` | `Hankel Determinants and Rational Series` | `A formal series is rational iff its Hankel matrices have bounded rank (Kronecker); the rank equals the order of the minimal recurrence; for Fibonacci h_1 = 0, h_2 = -1 and h_n = 0 for n >= 3 (machine-checked)` |
| 396 | `c307c7c8` | `Rule` | `Hankel Determinants from J-fractions` | `If sum s_n*x**n = s_0/(1 - b_0*x - lambda_1*x**2/(1 - b_1*x - lambda_2*x**2/(1 - ...))) then det(s_(i+j))_(0<=i,j<n) = s_0**n*lambda_1**(n-1)*lambda_2**(n-2)*...*lambda_(n-1) (Heilermann/Stieltjes), and the b_n, lambda_n are the coefficients of the three-term recurrence of the monic orthogonal polynomials of the moment functional (machine-checked on six sequences)` |
| 397 | `51975ba0` | `Rule` | `Stieltjes S-fraction` | `A series of the form 1/(1 - a_1*x/(1 - a_2*x/(1 - a_3*x/...))) (S-fraction) has Hankel determinants of s_n and s_(n+1) as products of the a_k; the J-fraction with b_0 = a_1, b_k = a_(2k) + a_(2k+1), lambda_k = a_(2k-1)*a_(2k) is its even contraction; Catalan numbers have all a_k = 1 (machine-checked: S-fraction reproduces C_n for n < 12)` |
| 398 | `e21b7bee` | `Rule` | `Positive Definiteness and Moment Problems` | `A sequence s is a Hamburger moment sequence s_n = integral x**n dmu(x) for a positive measure on R iff all Hankel matrices (s_(i+j))_(0<=i,j<n) are positive semidefinite; Stieltjes (measure on [0,inf)) iff also (s_(i+j+1)) are PSD; Hausdorff (measure on [0,1]) iff the sequence is completely monotone; Catalan numbers are moments of the semicircle-type measure sqrt(x*(4-x))/(2*pi*x) on [0,4]` |
| 399 | `785da9da` | `Rule` | `Catalan Hankel Evaluation Reason` | `det(C_(i+j)) = 1 because the J-fraction of the Catalan GF has lambda_k = 1 (orthogonal polynomials: Chebyshev-type for the semicircle law, shifted); det(C_(i+j+1)) = 1 and det(C_(i+j+2)) = n + 1 (machine-checked); these are the standard first examples of Hankel determinant evaluation (Krattenthaler, Advanced determinant calculus)` |
| 400 | `80a193a8` | `Rule` | `Bell Hankel Determinant` | `det(B_(i+j))_(0<=i,j<n) = prod_(k=0..n-1) k! (machine-checked n <= 8) because the Bell numbers are the moments of the Charlier polynomials with b_k = k + 1, lambda_k = k (Poisson distribution with mean 1)` |
| 401 | `f09111b8` | `Rule` | `Dodgson Condensation for Hankel Determinants` | `h_n^(k)*h_(n-2)^(k+2) = h_(n-1)^(k)*h_(n-1)^(k+2) - (h_(n-1)^(k+1))**2 (Desnanot-Jacobi) gives a division-based recurrence for all Hankel determinants of a sequence (the qd or Rutishauser relation); numerically unstable for Hankel matrices of large n because of ill conditioning; use exact rationals or modular arithmetic` |
| 402 | `2a644a09` | `Rule` | `Sequence Reconstruction from Hankel Determinants` | `The sequence s is determined by its two Hankel transforms (h_n^(0)) and (h_n^(1)) up to the normalisation s_0 (the pair determines b_n and lambda_n via b_n = h'_(n+1)/h_(n+1) - h'_n/h_n, lambda_n = h_(n+1)*h_(n-1)/h_n**2, with h' the determinant with the last column shifted); verified as the algorithm used in this part` |
| 403 | `8531de67` | `Rule` | `Hankel Determinants of Reciprocal and Binomial Transforms: The Hankel determinants are unchanged by every transform s_n` | `sum_k C(n,k)*a**(n-k)*s_k with any constant a (the substitution x -> x/(1 - a*x) with factor 1/(1 - a*x)); machine-checked for a = 1 and a = 2 on Bell numbers to n = 8` |
| 404 | `8bc8dc82` | `Rule` | `Hankel Determinant Vanishing Pattern` | `If s satisfies a recurrence of order r (C-finite) then h_n = 0 for all n > r; if the first r-1 determinants are non-zero and the series is rational of exact order r then h_r != 0; for the sequence of period-2 repeating pattern 1,0,1,0,... h_n = 0 for n > 2` |
| | | | **Catalan and central binomial families** | |
| 405 | `7fc8daa3` | `Row` | `Catalan C_n` | `1,1,1,1,1,1,1,1 (all equal to 1)` |
| 406 | `c289abb7` | `Row` | `Shifted Catalan C_(n+1)` | `1,1,1,1,1,1,1,1` |
| 407 | `f1e737d2` | `Row` | `Twice shifted Catalan C_(n+2)` | `n+1: 2,3,4,5,6,7,8,9 for n = 1..8` |
| 408 | `7fd83441` | `Row` | `Central binomial C(2n,n)` | `2**(n-1): 1,2,4,8,16,32,64,128` |
| 409 | `bcd0ae67` | `Row` | `Large Schroeder numbers` | `2**(n(n-1)/2): 1,2,8,64,1024,32768,2097152,268435456` |
| | | | **Motzkin, Bell, factorial and Fibonacci sequences** | |
| 410 | `e9814fbf` | `Row` | `Motzkin M_n` | `1,1,1,1,1,1,1,1` |
| 411 | `4d92dd2f` | `Row` | `Shifted Motzkin M_(n+1)` | `1,0,-1,-1,0,1,1,0 (period 6)` |
| 412 | `97a6bbdd` | `Row` | `Bell numbers B_n` | `prod_(k<n) k!: 1,1,2,12,288,34560,24883200,125411328000` |
| 413 | `4092f594` | `Row` | `Factorials n!` | `prod_(k<n) (k!)**2: 1,1,4,144,82944,1194393600,...` |
| 414 | `7feae30a` | `Row` | `Fibonacci F_n` | `0,-1,0,0,0,0,0,0 (rank 2)` |
| | | | **J-fraction tables** | |
| 415 | `7fc8daa3` | `Row` | `Catalan C_n` | `b_0 = 1, b_k = 2 (k >= 1), lambda_k = 1` |
| 416 | `7fd83441` | `Row` | `Central binomial C(2n,n)` | `b_k = 2, lambda_1 = 2, lambda_k = 1 (k >= 2)` |
| 417 | `e9814fbf` | `Row` | `Motzkin M_n` | `b_k = 1, lambda_k = 1` |
| 418 | `968ffbb7` | `Row` | `Bell B_n` | `b_k = k + 1, lambda_k = k` |
| 419 | `4092f594` | `Row` | `Factorials n!` | `b_k = 2k + 1, lambda_k = k**2` |
| 420 | `acbabc2f` | `Row` | `Large Schroeder` | `b_0 = 2, b_k = 3 (k >= 1), lambda_k = 2` |


#### P10.C02 Pade approximants, the Pade table and rational approximation  (leaves 421..431, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 421 | `9b9b18dd` | `Rule` | `Pade Approximant Definition` | `[m/n]_f = P/Q with deg P <= m, deg Q <= n, Q(0) = 1 and Q*f - P = O(x**(m+n+1)); the Q coefficients solve the linear system sum_(j=0..n) q_j*c_(k-j) = 0 for k = m+1..m+n (Toeplitz system in the coefficients c of f); [m/n] exists and is unique as a rational function whenever the system has a solution, but P/Q may need a common factor removed (degeneracy)` |
| 422 | `20ef0cf6` | `Rule` | `Pade Existence and Block Structure` | `The Pade table [m/n] is partitioned into square blocks of identical entries: if [m/n] has a numerator-denominator pair with exact degrees (m_0, n_0) and defect k then [m'/n'] equals it for m_0 <= m' <= m_0 + k, n_0 <= n' <= n_0 + k (Frobenius-Pade block theorem); the non-normal blocks occur exactly when the Hankel/Toeplitz determinants of the coefficients vanish` |
| 423 | `abda44f1` | `Rule` | `Pade Table of Exponential` | `[m/n]_exp = sum_(j=0..m) C(m,j)*(m+n-j)!/(m+n)!*x**j / sum_(j=0..n) C(n,j)*(m+n-j)!/(m+n)!*(-x)**j and exp(x) - [m/n](x) = (-1)**n*m!*n!/((m+n)!*(m+n+1)!)*x**(m+n+1) + O(x**(m+n+2)); machine-checked [1/1] = (1+x/2)/(1-x/2), [2/2] = (1+x/2+x**2/12)/(1-x/2+x**2/12), [3/3] numerator 1,1/2,1/10,1/120, [5/5] numerator 1,1/2,1/9,...,1/30240 and the error constant for (m,n) = (1,1),(2,2),(3,2),(2,3)` |
| 424 | `7fb260cf` | `Rule` | `Pade Approximants of Logarithm and Square Root` | `[2/2]_(ln(1+x)) = (x + x**2/2)/(1 + x + x**2/6) (machine-checked) and [1/1]_(sqrt(1+x)) = (1 + 3x/4)/(1 + x/4) (machine-checked) which gives sqrt(2) ~ 1.4 at x = 1` |
| 425 | `e1e23c6a` | `Rule` | `Pade Approximant of a Rational Function` | `If f = P_0/Q_0 with deg P_0 <= m and deg Q_0 <= n then [m/n]_f = f exactly (uniqueness); machine-checked for f = (1+2x)/(1-3x+x**2), [1/2] = f` |
| 426 | `1aa239fc` | `Rule` | `Pade and Continued Fractions` | `The diagonal and sub-diagonal Pade approximants [n/n], [n-1/n] of a series with an S-fraction or J-fraction are the convergents of that fraction (Euler-Wallis recurrences); for Stieltjes series they converge to the Stieltjes function in C minus the cut (Stieltjes-Vitali), with two-sided error bounds from consecutive approximants [n-1/n] <= f <= [n/n]` |
| 427 | `cfa68663` | `Rule` | `Pade Convergence Theorems` | `Nuttall-Pommerenke: for meromorphic functions in a disc the row (m fixed or n fixed) convergence is uniform (de Montessus de Ballore: [m/n] with n fixed converges to a function with exactly n poles in the disc); for general functions with branch cuts convergence in capacity holds along diagonal sequences (Nuttall, Pommerenke, Stahl theorem: for functions analytic outside a compact set of minimal capacity the diagonal approximants converge in capacity)` |
| 428 | `3667245c` | `Rule` | `Pade Spurious Poles and Froissart Doublets` | `Pade approximants of noisy or inexact series acquire pole-zero pairs close together (Froissart doublets) that do not correspond to singularities of f; they are detected by small residues and removed by filtering pole-zero pairs with distance < tol (see the fallback part for Pade-Hermite and robust Pade)` |
| 429 | `276b6757` | `Rule` | `Pade via the Euclidean Algorithm` | `Applying the extended Euclid algorithm to (x**(m+n+1), T_(m+n)(x)) (the truncated series) and stopping when the Bezout cofactor has degree <= n gives [m/n] with denominator degree n; the full run yields an anti-diagonal of the Pade table in O(N**2) operations or O(M(N) log N) by the half-gcd algorithm (Brent-Gustavson-Yun)` |
| 430 | `02c8749b` | `Rule` | `Pade Table Normality Criterion` | `The table is normal (every entry distinct) iff all Toeplitz determinants of the coefficients c_(m+i-j+1) do not vanish; for f = exp the table is normal (all entries distinct, Pade)` |
| 431 | `5804a348` | `Rule` | `Pade-Type and Multipoint Pade` | `Pade-type approximants fix the denominator in advance and fit the numerator to match the first m coefficients; multipoint (Newton-Pade) approximants interpolate at several points with total conditions m + n + 1 (Thiele continued fractions are the case of distinct interpolation points); two-point Pade matches expansions at 0 and at infinity` |


#### P10.C03 Berlekamp-Massey, linear complexity and rational reconstruction  (leaves 432..437, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 432 | `52937a3e` | `Rule` | `Berlekamp-Massey Algorithm` | `Given 2L terms of a sequence with minimal LFSR/recurrence of length L over a field, Berlekamp-Massey computes the connection polynomial C(x) = 1 + C_1*x + ... + C_L*x**L with s_n + C_1*s_(n-1) + ... + C_L*s_(n-L) = 0 in O(L**2) operations (iterative discrepancy update C <- C - (d/b)*x**m*B); machine-checked: Fibonacci mod 1000003 gives length 2 and C = 1 - x - x**2; x**4 + x + 1 over GF(2) gives length 4 and C = 1 + x**3 + x**4` |
| 433 | `d17bdd6d` | `Rule` | `Linear Complexity Profile` | `The linear complexity L_N of the first N terms is nondecreasing, increases only by L <- N - L and satisfies L_N >= N/2 for 'random' sequences with E[L_N] ~ N/2 + (4 + (N mod 2))/18; a sequence of length N is 'predictable' if L_N < N/2; a sequence with L_N = N/2 for all N is called perfect-profile (Rueppel)` |
| 434 | `7888653f` | `Rule` | `Uniqueness of Recurrence from 2L Terms` | `If a sequence satisfies a recurrence of order L then the minimal one is unique and 2L terms suffice to determine it (Massey); with fewer terms there are multiple recurrences of length <= L; machine-checked: a random order 5 recurrence mod 1000003 is recovered from 10 terms, while with 9 terms the length returned is <= 5` |
| 435 | `27133602` | `Rule` | `Berlekamp-Massey and Pade Equivalence` | `The connection polynomial of the first N terms is the denominator of the [L-1/L] Pade approximant of the GF (up to the reversal of coefficients), so BM computes Pade approximants and the Hankel rank profile at once; the cost O(L**2) improves over solving the L x L Hankel system O(L**3); fast version via half-gcd O(M(L) log L)` |
| 436 | `6daa6908` | `Rule` | `Rational Reconstruction of Series (Kronecker)` | `Given the first 2d terms of a rational series with numerator degree < d and denominator degree <= d, the extended Euclidean algorithm on (x**(2d), S(x)) recovers P/Q uniquely with Q(0) = 1 and gcd(P,Q) = 1 (same as Pade [d-1/d]); modular variants compute over several primes and reconstruct rationals by CRT` |
| 437 | `8c29c814` | `Rule` | `Sakata and Multidimensional BM` | `Sakata's algorithm extends BM to two- and multi-dimensional arrays, finding a Groebner basis of the ideal of linear recurrences of a bivariate sequence; the number of terms needed is governed by the footprint (delta-set) size; used in decoding algebraic geometry codes and in bivariate recurrence guessing` |


#### P10.C04 Continued fractions of power series and orthogonal polynomials  (leaves 438..444, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 438 | `8dc89feb` | `Rule` | `Regular and Generalised Continued Fractions of Series` | `Any formal Laurent series has a regular continued fraction with polynomial partial quotients obtained by the polynomial Euclidean algorithm; the convergent denominators have degrees increasing with the partial-quotient degrees, and the series is rational iff the expansion terminates; for f = (1 - sqrt(1-4x))/(2x) the expansion is 1/(1 - x*C), the generalised (Stieltjes) one with all a_k = 1` |
| 439 | `608689e3` | `Rule` | `Three-Term Recurrence and Favard Theorem` | `Monic polynomials p_(n+1)(x) = (x - b_n)*p_n(x) - lambda_n*p_(n-1)(x) with real b_n and lambda_n > 0 are orthogonal for a positive measure (Favard); the associated J-fraction has the moments as coefficients; the numerator polynomials of the convergents are the associated (second kind) polynomials` |
| 440 | `35a20aa6` | `Rule` | `Catalan Numbers as Moments` | `C_n = (1/(2*pi))*integral_0^4 x**(n-1)*sqrt(x*(4-x)) dx = moments of the Marchenko-Pastur law with ratio 1, with orthogonal polynomials the shifted Chebyshev polynomials of the second kind (b_0 = 1, b_k = 2, lambda_k = 1 machine-checked via the Hankel determinants) and central binomial coefficients moments of the arcsine law 1/(pi*sqrt(x*(4-x)))` |
| 441 | `4705544a` | `Rule` | `Bell Numbers as Poisson Moments` | `B_n = e**(-1)*sum_k k**n/k! are the moments of Poisson(1) (Dobinski), the orthogonal polynomials are the Charlier polynomials with b_k = k + 1, lambda_k = k (machine-checked), and sum B_n*x**n = 1/(1 - x - 1*x**2/(1 - 2x - 2*x**2/(1 - 3x - ...)))` |
| 442 | `7b66b159` | `Rule` | `Factorials as Laguerre Moments` | `n! = integral_0^inf x**n*e**(-x) dx are moments of the exponential law, with Laguerre polynomials b_k = 2k + 1, lambda_k = k**2 (machine-checked); the divergent series sum n!*x**n has the J-fraction 1/(1 - x - x**2/(1 - 3x - 4x**2/(1 - 5x - 9x**2/(1 - ...)))) and Pade approximants that converge to the Laplace-Borel sum e**(1/x)*E_1(1/x)/x (Stieltjes function)` |
| 443 | `851d6c87` | `Rule` | `Euler Continued Fraction for Series` | `Euler's conversion of the series sum a_n into the continued fraction a_0 + a_1/(1 - (a_2/a_1)/(1 + a_2/a_1 - (a_3/a_2)/(1 + a_3/a_2 - ...))) turns series into the corresponding continued fraction with the same convergents as partial sums; e.g. arctan x, log(1+x) and exp(x) have Gauss/Euler continued fractions with the approximants [n/n] being Pade approximants` |
| 444 | `0bf630c2` | `Rule` | `Gauss Continued Fraction for Ratio of Hypergeometric Series` | `2F1(a,b+1;c+1;z)/2F1(a,b;c;z) = 1/(1 - k_1*z/(1 - k_2*z/(1 - ...))) with k_(2j+1) = (a+j)(c-b+j)/((c+2j)(c+2j+1)) and k_(2j) = (b+j)(c-a+j)/((c+2j-1)(c+2j)) (Gauss); special cases give tan, log((1+z)/(1-z)) and the Legendre functions; its convergents are rational (Pade-type) approximations of the ratio of the two hypergeometric series` |


### Part P11 — LINEAR RECURRENCES OVER RINGS AND FINITE FIELDS  (leaves 445..467)


#### P11.C01 Linear recurring sequences over finite fields: minimal polynomial, period and complexity  (leaves 445..460, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 445 | `173fdf80` | `Rule` | `Characteristic and Minimal Polynomial of a Recurring Sequence` | `A sequence over a field K with s_(n+d) = c_(d-1)*s_(n+d-1) + ... + c_0*s_n has characteristic polynomial f(x) = x**d - c_(d-1)*x**(d-1) - ... - c_0 (the reciprocal of the denominator Q); the set of polynomials annihilating the shift operator on s is an ideal (m_s) generated by the minimal polynomial m_s, of degree equal to the linear complexity of s` |
| 446 | `8623cca2` | `Rule` | `Period and Order of the Minimal Polynomial` | `For c_0 != 0 over GF(q) the sequence is purely periodic and its least period is the order ord(m_s) of the minimal polynomial: the least e with m_s \| x**e - 1 (machine-checked: order of x modulo x**4+x+1 over GF(2) is 15, modulo x**4+x**3+x**2+x+1 is 5)` |
| 447 | `9d7435e2` | `Rule` | `Period of Irreducible and Primitive Polynomials` | `If m_s is irreducible of degree d over GF(q) with root alpha then ord(m_s) = ord(alpha) divides q**d - 1, and the period is q**d - 1 iff m_s is primitive (alpha generates GF(q**d)*); there are phi(q**d - 1)/d primitive polynomials of degree d; m-sequences have period 2**d - 1 (machine-checked LFSR periods 15, 7, 31, 63 for degrees 4, 3, 5, 6 with taps x**4+x+1, x**3+x+1, x**5+x**2+1, x**6+x+1)` |
| 448 | `1812cebf` | `Rule` | `Period of Reducible and Repeated Factor Polynomials` | `For m_s = prod f_i**e_i with ord(f_i) = n_i the period is lcm(n_i)*p**t where p**t is the least power of the characteristic p >= max e_i; x**4+x**2+1 = (x**2+x+1)**2 over GF(2) has period 6 not 15 (machine-checked: the LFSR with taps (4,2) does not have period 15)` |
| 449 | `0b6f6994` | `Rule` | `Trace Representation of Linear Recurring Sequences` | `If m_s is irreducible of degree d over GF(q) with root alpha in GF(q**d) then s_n = Tr_(GF(q**d)/GF(q))(theta*alpha**n) for a unique theta in GF(q**d); the m-sequence is the trace of the powers of a primitive element; sequences with the same minimal polynomial are cyclic shifts iff theta ratios are powers of alpha` |
| 450 | `3e2f29f2` | `Rule` | `Linear Complexity of Periodic Sequences` | `For a periodic sequence with period N and generating polynomial S_N(x) = s_0 + ... + s_(N-1)*x**(N-1) the linear complexity is N - deg gcd(x**N - 1, S_N(x)); an m-sequence of degree d has linear complexity d, and the linear complexity of a random sequence is about N/2 (see the Berlekamp-Massey entries)` |
| 451 | `a4467010` | `Rule` | `Cycle Structure of the State Map: The state map (s_n..s_(n+d-1))` | `(s_(n+1)..s_(n+d)) is the linear map of the companion matrix of f; its cycle structure over GF(q) is determined by the factorisation of f: an irreducible factor of degree k and order e produces (q**k - 1)/e cycles of length e, and the zero state is a fixed point; for the m-sequence there is one non-trivial cycle of length q**d - 1` |
| 452 | `1f831958` | `Rule` | `Lucas Theorem Implications for Sequences Modulo p` | `C(n,k) mod p = prod C(n_i,k_i) mod p (digits in base p), so sequences of binomial type are automatic (p-automatic) sequences modulo p; the Catalan number C_n is odd iff n = 2**k - 1 (machine-checked n < 130) and C(2n,n) is even for all n >= 1 (machine-checked), (1+t)**n + t**n + 1 over GF(2) vanishes iff n is a power of 2 for 1 <= n < 130` |
| 453 | `736ae399` | `Rule` | `Skolem-Mahler-Lech Theorem` | `For a constant-recursive sequence over a field of characteristic 0, the zero set {n : s_n = 0} is the union of a finite set and finitely many full arithmetic progressions (Skolem 1934 for Q, Mahler 1935 for algebraic numbers, Lech 1953 in general); example: F(i) = F(i-2) + F(i-4) with F(1)=F(2)=F(4)=0, F(3)=1 vanishes exactly at i = 1 and at all even i (machine-checked)` |
| 454 | `7af8cbd5` | `Rule` | `Skolem-Mahler-Lech Fails in Positive Characteristic` | `Over GF(p)(t) the zero set can be infinite and not eventually periodic: s_n = (1+t)**n - t**n - 1 over GF(p) satisfies a linear recurrence with coefficients in GF(p)(t) (order 3, roots 1+t, t, 1) and vanishes iff n is a power of p (machine-checked for p = 2, n < 130); this is why the characteristic 0 hypothesis is essential and the p-adic proof (Skolem-Mahler-Lech method) breaks down` |
| 455 | `d4acdb97` | `Rule` | `Skolem Problem and Decidability` | `The Skolem problem asks whether a given C-finite sequence over Z has a zero; decidable for order <= 4 (Mignotte-Shorey-Tijdeman 1984, Vereshchagin 1985), open in general; whether infinitely many zeros exist is decidable (Berstel-Mignotte 1976); the Positivity problem (is s_n >= 0 for all n?) is decidable up to order 5 (Ouaknine-Worrell) and open in general` |
| 456 | `b4316e10` | `Rule` | `Pisano Period of Fibonacci Modulo m` | `The Fibonacci sequence mod m is purely periodic with Pisano period pi(m); machine-checked values pi(2..13) = 3,8,6,20,24,16,12,24,60,10,24,28 (m = 2,...,13), pi(5) = 20, pi(10) = 60; pi(lcm(a,b)) = lcm(pi(a),pi(b)), and for prime p != 2, 5: pi(p) divides p-1 if p = +-1 (mod 5) and divides 2(p+1) if p = +-2 (mod 5) (machine-checked for all primes < 200)` |
| 457 | `bf19250e` | `Rule` | `Pisano Period of Prime Powers` | `pi(p**k) divides p**(k-1)*pi(p) with equality unless p is a Wall-Sun-Sun prime (none is known; searches reach far beyond 10**15); machine-checked pi(p**k) = p**(k-1)*pi(p) for (p,k) in {(2,3),(3,3),(7,2),(11,2),(13,2)}; lcm rule machine-checked for coprime pairs (3,5),(7,11),(4,9),(8,5) and for (6,7)` |
| 458 | `b8f6b9d3` | `Rule` | `Lucas Sequences Modulo p` | `For U_n(P,Q), V_n(P,Q) modulo an odd prime p not dividing Q with discriminant D = P**2 - 4Q: U_(p-(D/p)) = 0 (mod p), V_p = P (mod p), U_p = (D/p) (mod p) (Legendre symbol); these identities give the Lucas and Baillie-PSW primality tests; the Fibonacci numbers mod 10 have period 60 and the Lucas numbers mod 10 have period 12 (machine-checked)` |
| 459 | `0b58ea83` | `Rule` | `Linear Congruential Generators` | `x_(n+1) = (a*x_n + c) mod m is a first-order recurrence over Z/m; it has full period m iff gcd(c,m) = 1, a - 1 is divisible by every prime factor of m, and by 4 if 4 divides m (Hull-Dobell); machine-checked: (a,c,m) = (5,3,16) has full period 16 and (5,2,16) does not` |
| 460 | `e0aed041` | `Rule` | `Matrix Recurrences and Trace Sequences` | `If A is a d x d matrix over a commutative ring with characteristic polynomial chi_A then every entry of A**n and tr(A**n) satisfies the recurrence with characteristic polynomial chi_A (Cayley-Hamilton), e.g. the cyclic adjacency matrix of the 3-cycle with loops has chi = (x-2)*(x-1)*(x+1) = x**3 - 2x**2 - x + 2 and tr(A**n) = 2*tr(A**(n-1)) + tr(A**(n-2)) - 2*tr(A**(n-3)) (machine-checked to n = 29)` |


#### P11.C02 Computing the N-th term of a C-finite sequence: algorithms and costs  (leaves 461..467, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 461 | `c70fb60c` | `Rule` | `Binary Powering of the Companion Matrix` | `u_N is a coordinate of M**N*v_0 for the d x d companion matrix; binary powering needs O(d**omega*log N) operations (omega <= 3 the matrix multiplication exponent; Miller-Spencer Brown 1966); Fiduccia 1985 improves to O(M(d)*log N) via x**N mod f(x) with M(d) the cost of multiplying degree-d polynomials` |
| 462 | `7354da58` | `Rule` | `Fiduccia Algorithm` | `Compute x**N mod f(x) by repeated squaring with reduction modulo the characteristic polynomial f, then u_N = sum_i r_i*u_i with r_i the coefficients of the remainder; cost about 3*M(d)*floor(log2 N) + O(d log N) operations (Bostan-Mori's account); machine-checked on an order 3 recurrence for N = 5, 57, 399 against direct iteration` |
| 463 | `2db8b929` | `Rule` | `Bostan-Mori Algorithm` | `To find [x**N] P(x)/Q(x) with deg P < d = deg Q: while N > 0 set U = P(x)*Q(-x), V = Q(x)*Q(-x) (even), P <- odd or even part of U according to N mod 2, Q <- V(x**(1/2)) (V is even), N <- floor(N/2); finally [x**N] = P(0)/Q(0); cost 2*M(d)*ceil(log2(N+1)) + M(d), a factor 1.5 less than Fiduccia, and with FFT-based multiplication about (2/3)*M(d)*log2 N after reusing transforms (Bostan-Mori 2021); machine-checked: the number of multiplications equals 2*bit_length(N) and the values agree with direct iteration for N up to 399` |
| 464 | `e384f2c5` | `Rule` | `Kitamasa Method` | `The same polynomial-remainder idea as Fiduccia (Kitamasa 2000s competitive programming name): represent the shift by x**N mod f and combine: if x**a = sum p_i x**i and x**b = sum q_j x**j mod f then x**(a+b) = (p*q) mod f; complexity O(d**2 log N) with schoolbook multiplication, O(d log d log N) with FFT/NTT` |
| 465 | `8830c922` | `Rule` | `Dependence on the Ring` | `Over Z the sequence value has Theta(N) bits (growth rho**N for the dominant root rho), so the bit complexity of binary powering is M_int(N*log rho)*log N-ish dominated by the last squarings; modulo a prime p or a word-size modulus the cost is the arithmetic cost; for u_N mod m with huge N only O(log N) multiplications modulo (f, m) are needed` |
| 466 | `51e5b479` | `Rule` | `Computing Many Consecutive Terms Fast` | `The first n terms of P/Q are obtained by Newton inversion of Q mod x**n in O(M(n)) (3M(n) leading), not by the O(d*n) recurrence when d is large; windows u_N..u_(N+d-1) are obtained by the Bostan-Mori variant with the same O(M(d) log N) cost (Bostan-Mori algorithm 2)` |
| 467 | `496782ef` | `Rule` | `Recovering the Recurrence from the Sequence over a Ring` | `Over Z/m (m composite) minimal polynomials need not be unique and Berlekamp-Massey may fail; the Reeds-Sloane algorithm computes the shortest LFSR for a sequence over Z/m (m prime power) in O(N**2) operations, and the CRT combines prime power factors` |


### Part P12 — COMBINATORIAL SPECIES  (leaves 468..486)


#### P12.C01 Combinatorial species: definitions and operations  (leaves 468..486, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 468 | `27fb5340` | `Rule` | `Species Definition: A species F is a functor from the category of finite sets and bijections to itself: F[A] is the finite set of F-structures on A, and each bijection sigma: A` | `B transports structures F[sigma]: F[A] -> F[B] (functorially); two species are isomorphic if there is a natural bijection F[A] -> G[A] (Joyal 1981)` |
| 469 | `58ed805d` | `Rule` | `Cardinality and Generating Series` | `The exponential (labelled) generating series F(x) = sum_n \|F[n]\|*x**n/n! counts structures on [n]; the type (unlabelled) series F~(x) = sum_n \|F[n]/S_n\|*x**n counts isomorphism classes; the cycle index series Z_F(p_1,p_2,...) = sum_n (1/n!)*sum_(sigma in S_n) fix F[sigma]*p_1**c_1(sigma)*p_2**c_2(sigma)*... refines both: F(x) = Z_F(x,0,0,...), F~(x) = Z_F(x,x**2,x**3,...)` |
| 470 | `c446c17f` | `Rule` | `Basic Species and Their Series` | `0 (empty), 1 (empty set only), X (singletons), E (sets), E_n (n-element sets), C (cyclic orders), S (permutations), L (linear orders), P (subsets), Par (set partitions); EGFs 0, 1, x, e**x, x**n/n!, log(1/(1-x)), 1/(1-x), 1/(1-x), e**(2x), exp(e**x - 1); type series of E is 1/(1-x) and of C, L, S as in the cycle index entries` |
| 471 | `a08f960d` | `Rule` | `Sum and Product of Species` | `(F + G)[A] = F[A] + G[A] (disjoint union), (F*G)[A] = sum over decompositions A = B + C of F[B] x G[C]; EGF: (F+G)(x) = F(x) + G(x), (F*G)(x) = F(x)*G(x); cycle index: Z_(F+G) = Z_F + Z_G, Z_(F*G) = Z_F*Z_G; unlabelled series add and multiply the same way` |
| 472 | `4b25afe2` | `Rule` | `Composition of Species` | `(F o G)[A] = sum over partitions pi of A of F[pi] x prod_(B in pi) G[B] (requires G[0] = empty); EGF (F o G)(x) = F(G(x)), type series F~ o G has Z_(F o G) = Z_F o Z_G (plethysm: Z_F(p_k replaced by Z_G(p_k, p_2k, p_3k, ...)), so unlabelled composition is not F~(G~(x)) in general` |
| 473 | `88c200ae` | `Rule` | `Derivative of a Species` | `F'[A] = F[A + {*}] (structures with a distinguished extra point); EGF of F' is the derivative F'(x); Z_(F') = d Z_F/d p_1; basic: E' = E, L' = L**2, C' = L, (F o G)' = (F' o G)*G', X' = 1 (machine-checked: (1/(1-x))' = (1/(1-x))**2)` |
| 474 | `2c7ca473` | `Rule` | `Pointing Species` | `F^bullet = X * F' (structures with a distinguished element), EGF x*F'(x), counts n*f_n; the species of rooted trees A satisfies A = X * E(A), and pointing of unrooted trees gives A^bullet = A_root` |
| 475 | `b7145489` | `Rule` | `Cartesian Product of Species` | `(F x G)[A] = F[A] x G[A] (two structures on the same set) has labelled counts f_n*g_n, so its EGF is sum f_n*g_n*x**n/n! (a Hadamard-type product of the counting sequences), which differs from the partitional product F*G whose EGF is F(x)*G(x)` |
| 476 | `7aca3090` | `Rule` | `Species Functorial Composition` | `F[G](A) = F[G[A]] (functorial composition: structures F built on the set of G-structures) has EGF with the n-th coefficient \|F[G[n]]\|, no simple GF law; Graph = P_2[G]-style: simple graphs on A are subsets of the 2-subsets of A: Gr = P o E_2 with Gr[n] = 2**C(n,2) (machine-checked unlabelled counts 4, 11, 34 for n = 3, 4, 5 via cycle index)` |
| 477 | `e2eee23b` | `Rule` | `Dissymmetry Theorem for Trees` | `With R = X*E(R) the rooted trees and A the free trees: A + R**2 = R + E_2(R) (oriented-edge-rooted plus free equals vertex-rooted plus edge-rooted); EGF: A(x) = T(x) - T(x)**2/2, giving n**(n-2) labelled free trees (machine-checked: T + T**2/2 = A + T**2 as series and counts n**(n-2) for n = 2..7)` |
| 478 | `7d2d61c0` | `Rule` | `Joyal Bijection Count for Endofunctions` | `Endofunctions End = E o (C o R) where R is rooted trees (cycles of rooted trees): EGF 1/(1 - T(x)) with n**n structures on [n] (machine-checked); permutations of [n] are E o C with n! labelled structures and p(n) unlabelled isomorphism types (machine-checked for n = 3,4,5 by summing the cycle index coefficients)` |
| 479 | `f7c918de` | `Rule` | `Cycle Index of Basic Species` | `Z_E = exp(sum_(k>=1) p_k/k), Z_(E_n) = h_n(p) the complete homogeneous symmetric function in terms of power sums, Z_C = sum_(k>=1) (phi(k)/k)*log(1/(1-p_k)), Z_L = 1/(1 - p_1), Z_S = Z_E o Z_C = prod_(k>=1) 1/(1-p_k); machine-checked: the cyclic-order species C_n has exactly one isomorphism type and (n-1)! labelled structures for n = 3,4,5, and the species of permutations has p(n) types` |
| 480 | `b46421fd` | `Rule` | `Cycle Index of Simple Graphs` | `Z_Gr(p_1,p_2,...) is obtained by Polya-type summation over S_n of 2**(number of orbits of sigma on 2-subsets); the type counts 1,1,2,4,11,34,156,1044 of unlabelled simple graphs follow (machine-checked n = 3,4,5 as 4, 11, 34); Harary-Palmer: the formula for orbits of unordered pairs of cycle types` |
| 481 | `9dbde883` | `Rule` | `Species and Symbolic Method Dictionary` | `The labelled constructions SEQ, SET, CYC correspond to the species L, E, C composed with F; the unlabelled MSET, PSET, CYC constructions are the plethystic compositions E o F, E_2-type constraints on Z_E o Z_F; the symbolic method of Flajolet-Sedgewick is the shadow of the species calculus on counting series` |
| 482 | `39dde8f3` | `Rule` | `Species Isomorphism versus Equipotence` | `Two species with equal EGF are equipotent (same number of structures on [n]) but need not be isomorphic: E_+ * L and ... have different type series; isomorphism of species implies equality of cycle index series, and the cycle index series determines the species up to isomorphism for many families (it determines the equivariant structure) while equal EGF only gives equal labelled counts` |
| 483 | `74488a52` | `Rule` | `Weighted Species and Multisort Species` | `A weighted species carries a weight w(s) in a commutative ring on each structure; its series replace \|F[n]\| by sum of weights; a k-sort species is a functor on k-tuples of finite sets, with generating series F(x_1..x_k); Bell numbers by blocks, bicoloured graphs and bivariate tree counts arise as 2-sort species` |
| 484 | `ce55c38f` | `Rule` | `Species Implicit Equations and Lagrange` | `A species satisfying A = X*Phi(A) has a unique solution; the species-level equation translates to the EGF equation a = x*Phi(a) and its coefficients are given by Lagrange inversion [x**n] a = (1/n)*[w**(n-1)] Phi(w)**n; the number of labelled structures on [n] is then n!/n times that (Cayley: Phi = e**w gives n**(n-1))` |
| 485 | `7e294039` | `Rule` | `Joyal Species and Tree Classes` | `Species of plane trees A = X*L(A) (Catalan), binary trees B = 1 + X*B**2, rooted trees A = X*E(A), increasing trees and series-parallel networks are the standard recursive species; each has a Lagrangean or algebraic EGF whose coefficients are the labelled counts n!*[x**n]` |
| 486 | `a6c3318f` | `Rule` | `Unlabelled Composition Needs the Cycle Index` | `The unlabelled series of F o G is not F~(G~(x)): for E o E_+ (sets of nonempty sets) substitution of the type series gives 1/(1 - x/(1-x)) = (1-x)/(1-2x) (2**(n-1)) while the true unlabelled count is the number of integer partitions p(n); the plethystic composition Z_E(Z_(E_+)(p_1,p_2,...), Z_(E_+)(p_2,p_4,...), ...) is required (machine-checked: MSET of the types of E_+ gives 1,1,2,3,5,7,11,15)` |


### Part P13 — Q-SERIES, PARTITION GENERATING FUNCTIONS AND MODULAR GENERATING FUNCTIONS  (leaves 487..511)


#### P13.C01 q-Pochhammer symbols and basic identities  (leaves 487..495, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 487 | `09a8e09b` | `Rule` | `q-Pochhammer Symbol` | `(a;q)_n = prod_(k=0..n-1) (1 - a*q**k), (a;q)_inf = prod_(k>=0) (1 - a*q**k) for abs(q) < 1; (q;q)_inf = prod (1-q**k) = Euler function phi(q); (a;q)_(-n) = 1/(a*q**(-n);q)_n; (a;q)_inf = (a;q)_n*(a*q**n;q)_inf` |
| 488 | `b0161153` | `Rule` | `Euler q-Exponentials: e_q(x) = sum x**n/(q;q)_n = 1/(x;q)_inf and E_q(x) = sum q**(n(n-1)/2)*x**n/(q;q)_n = (-x;q)_inf for abs(q), abs(x) < 1; e_q(x)*E_q(-x) = 1 (machine-checked at x = q**2 to degree 22); both tend to e**x as q` | `1 with x -> (1-q)*x` |
| 489 | `fb15fe93` | `Rule` | `Cauchy q-Binomial Theorem` | `sum_(n>=0) (a;q)_n/(q;q)_n*x**n = (a*x;q)_inf/(x;q)_inf for abs(x) < 1, abs(q) < 1; a = q**k gives 1/(x;q)_k-type expansions and a = 0 gives Euler's e_q` |
| 490 | `1923afe7` | `Rule` | `Finite q-Binomial Theorem` | `(z;q)_n = sum_(k=0..n) [n,k]_q*(-z)**k*q**(k(k-1)/2) (machine-checked at z = 2, n = 5) and 1/(z;q)_(n+1) = sum_(k>=0) [n+k,k]_q*z**k` |
| 491 | `1982c414` | `Rule` | `Gaussian Binomial Coefficient` | `[n,k]_q = (q;q)_n/((q;q)_k*(q;q)_(n-k)) is a polynomial of degree k*(n-k) with nonnegative integer coefficients counting partitions in a k x (n-k) box; symmetry [n,k] = [n,n-k]; value [n,k]_1 = C(n,k) (machine-checked [6,3] sum 20; [4,2] = 1+q+2q**2+q**3+q**4)` |
| 492 | `bd78765a` | `Rule` | `q-Pascal Recurrences` | `[n,k] = [n-1,k-1] + q**k*[n-1,k] = [n-1,k] + q**(n-k)*[n-1,k-1] (machine-checked n <= 7, all k)` |
| 493 | `895e0166` | `Rule` | `q-Vandermonde Identity` | `[m+n,k] = sum_(j=0..k) [m,j]*[n,k-j]*q**((m-j)*(k-j)) (machine-checked m = 4, n = 5, k = 4); the q-Chu-Vandermonde sum 2phi1(q**(-n),b;c;q,q) = (c/b;q)_n/(c;q)_n*b**n is the basic hypergeometric form` |
| 494 | `fb0f3402` | `Rule` | `Mahonian Numbers` | `sum over permutations of S_n of q**inv(sigma) = [n]_q! = prod_(i=1..n) (1 + q + ... + q**(i-1)) (machine-checked for n = 5 against brute force enumeration), and the major index has the same distribution (MacMahon)` |
| 495 | `a937cbd7` | `Rule` | `q-Catalan Numbers of Carlitz-Riordan` | `C_(n+1)(q) = sum_(k=0..n) q**((k+1)*(n-k))*C_k(q)*C_(n-k)(q), C_0 = 1 (area statistic of Dyck paths); C_n(1) = Catalan (machine-checked n <= 7)` |


#### P13.C02 Partition generating functions and classical identities  (leaves 496..507, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 496 | `3cd4c2e0` | `Rule` | `Euler Partition Generating Function` | `sum p(n)*q**n = 1/(q;q)_inf; partitions into parts <= m: 1/((1-q)...(1-q**m)); into distinct parts: (-q;q)_inf = 1/(q;q**2)_inf (Euler, machine-checked to degree 60); with parts in a set S: prod_(s in S) 1/(1-q**s); p(n) = 1,1,2,3,5,7,11,15,22,30,42,56` |
| 497 | `897afdbe` | `Rule` | `Euler Pentagonal Number Theorem` | `(q;q)_inf = sum_(k in Z) (-1)**k*q**(k(3k-1)/2) = 1 - q - q**2 + q**5 + q**7 - q**12 - q**15 + ...; hence p(n) = sum_(k>=1) (-1)**(k+1)*(p(n - k(3k-1)/2) + p(n - k(3k+1)/2)), an O(n**1.5) recurrence for p(n) (machine-checked to n = 59)` |
| 498 | `7b500e82` | `Rule` | `Jacobi Triple Product` | `sum_(n in Z) z**n*q**(n**2) = prod_(m>=1) (1 - q**(2m))*(1 + z*q**(2m-1))*(1 + q**(2m-1)/z) for z != 0, abs(q) < 1 (machine-checked at z = 3 to degree 69); z = 1 gives theta_3(q) = prod (1-q**(2m))*(1+q**(2m-1))**2 (checked)` |
| 499 | `b1d38440` | `Rule` | `Gauss Triangular Number Identity` | `sum_(n>=0) q**(n(n+1)/2) = prod_(n>=1) (1 - q**(2n))/(1 - q**(2n-1)) (machine-checked to degree 69)` |
| 500 | `6ca1e480` | `Rule` | `Jacobi Cube Identity` | `prod (1-q**n)**3 = sum_(n>=0) (-1)**n*(2n+1)*q**(n(n+1)/2) (machine-checked to degree 69)` |
| 501 | `4cc06465` | `Rule` | `Rogers-Ramanujan Identities` | `sum_(n>=0) q**(n**2)/(q;q)_n = prod_(m>=0) 1/((1-q**(5m+1))*(1-q**(5m+4))) and sum_(n>=0) q**(n**2+n)/(q;q)_n = prod_(m>=0) 1/((1-q**(5m+2))*(1-q**(5m+3))) (machine-checked to degree 69); combinatorially, partitions with parts differing by at least 2 equal partitions with parts congruent to +-1 (resp. +-2) mod 5` |
| 502 | `078943e1` | `Rule` | `Durfee Square Identity` | `1/(q;q)_inf = sum_(k>=0) q**(k**2)/(q;q)_k**2 (machine-checked to degree 69); the k-th term counts partitions with Durfee square of side k` |
| 503 | `ff5da238` | `Rule` | `Partitions by Largest Part and Distinct Parts Series` | `1/(q;q)_inf = sum q**n/(q;q)_n (largest part n, checked to degree 30) and (-q;q)_inf = sum q**(n(n+1)/2)/(q;q)_n (n distinct parts, checked to degree 59)` |
| 504 | `330d8657` | `Rule` | `Partitions into at most 3 Parts` | `The coefficient of q**n in 1/((1-q)(1-q**2)(1-q**3)) is the nearest integer to (n+3)**2/12 (machine-checked n < 60)` |
| 505 | `c74f53aa` | `Rule` | `k-colored Partitions and Overpartitions` | `prod (1-q**n)**(-k) counts partitions with k colours: k = 2 gives 1,2,5,10,20,36,65,110; overpartitions have GF (-q;q)_inf/(q;q)_inf = 1,2,4,8,14,24,40,64 (both machine-checked)` |
| 506 | `b46cf204` | `Rule` | `Ramanujan Congruences` | `p(5n+4) = 0 (mod 5), p(7n+5) = 0 (mod 7), p(11n+6) = 0 (mod 11) (machine-checked n <= 11, 8, 5); Ramanujan's identity sum p(5n+4)*q**n = 5*(q**5;q**5)_inf**5/(q;q)_inf**6; Ahlgren-Ono: congruences modulo every prime power coprime to 6 exist` |
| 507 | `d7504466` | `Rule` | `Hardy-Ramanujan-Rademacher Formula` | `p(n) = (1/(pi*sqrt 2))*sum_(k>=1) A_k(n)*sqrt(k)*d/dn[sinh((pi/k)*sqrt(2/3*(n - 1/24)))/sqrt(n - 1/24)] (convergent exact formula, Rademacher 1937) with leading term e**(pi*sqrt(2n/3))/(4*n*sqrt 3); machine-checked p(1000) = 24061467864032622473692149727991 and the leading-term ratio 0.986` |


#### P13.C03 Modular and theta series generating functions  (leaves 508..511, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 508 | `66356a87` | `Rule` | `Ramanujan Delta and Eisenstein Series` | `Delta(q) = q*(q;q)_inf**24 = (E_4**3 - E_6**2)/1728 with E_4 = 1 + 240*sum sigma_3(n)*q**n and E_6 = 1 - 504*sum sigma_5(n)*q**n (machine-checked to degree 69); tau(n): 1,-24,252,-1472,4830,-6048,-16744,84480 and tau(2)*tau(3) = tau(6)` |
| 509 | `66323913` | `Rule` | `Sum of Four Squares` | `theta_3(q)**4 = 1 + 8*sum_(n>=1) (sum_(d\|n, 4 not dividing d) d)*q**n, so r_4(n) = 8*sum_(d\|n, 4 not div d) d (Jacobi, machine-checked n < 60); two squares: r_2(n) = 4*sum_(d\|n) chi_4(d) (see Lambert series entry)` |
| 510 | `7506149d` | `Rule` | `Dedekind Eta Function` | `eta(tau) = q**(1/24)*(q;q)_inf with q = e**(2*pi*i*tau) is a weight 1/2 modular form with a multiplier system; eta(tau)**24 = Delta(tau), and many partition functions are coefficients of eta quotients (the generating function of p(n) is q**(1/24)/eta)` |
| 511 | `e8cc5d32` | `Rule` | `Lambert Series for Eisenstein Series` | `sum_(n>=1) sigma_(k-1)(n)*q**n = sum_(m>=1) m**(k-1)*q**m/(1-q**m), giving E_k(q) = 1 - (2k/B_k)*sum sigma_(k-1)(n)*q**n for even k >= 4 (E_4 with B_4 = -1/30 gives 240)` |


### Part P14 — ASYMPTOTIC TRANSFER AND COEFFICIENT-ASYMPTOTIC POINTERS FOR GENERATING FUNCTIONS  (leaves 512..519)


#### P14.C01 Transfer rules from singularity type to coefficient growth  (leaves 512..519, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 512 | `f37af7aa` | `Rule` | `Singularity-to-Coefficient Dictionary` | `Dominant singularity rho with local form (1 - z/rho)**(-alpha) gives [z**n] ~ rho**(-n)*n**(alpha-1)/Gamma(alpha) (alpha not in {0,-1,-2,...}); log factors multiply by (log n)**k; poles are the integer alpha case; full statement and proofs are in the discrete asymptotics catalog (Flajolet-Odlyzko transfer theorems, Darboux)` |
| 513 | `ee27bfa4` | `Rule` | `Delta-Analyticity Requirement: Transfer needs analyticity in a Delta-domain (disc of radius rho + eta minus a sector at rho) and the local expansion as z` | `rho inside it; entire or meromorphic GFs need saddle-point or residue methods instead (see discrete asymptotics catalog)` |
| 514 | `797eb998` | `Rule` | `Rational GF Coefficients` | `For rational P/Q with unique dominant pole of multiplicity m at rho: [z**n] ~ c*n**(m-1)*rho**(-n); several poles on the circle of convergence give periodic oscillating factors; the growth rate of a C-finite sequence is the modulus of its dominant characteristic root` |
| 515 | `5f3bf942` | `Rule` | `Square-Root Singularities and Trees` | `Tree-like specifications y = z*phi(y) have a square-root dominant singularity and [z**n] y ~ c*rho**(-n)*n**(-3/2) (Catalan: 4**n/(sqrt(pi)*n**(3/2)), machine-checked ratio at n = 2000 within 1e-3; Cayley: e**n/(sqrt(2*pi)*n**(3/2)) for n**(n-1)/n!)` |
| 516 | `782a3c41` | `Rule` | `Entire Functions and Saddle Point` | `For exp(e**z - 1) (Bell) the saddle-point equation r*e**r = n gives B_n/n! ~ exp(e**r - 1 - n*log r)/sqrt(2*pi*n*(1+r)...) i.e. B_n = (n/W(n))**n-type growth; the same method applies to involutions exp(z + z**2/2)` |
| 517 | `5cfafd73` | `Rule` | `Hayman Admissible Functions: An entire function f with positive coefficients is Hayman-admissible if a(r) = r f'/f, b(r) = r a'(r) satisfy b(r)` | `inf and the circle-method tail conditions; then [z**n] f ~ f(r_n)/(r_n**n*sqrt(2*pi*b(r_n))) with a(r_n) = n; exp(z), exp(z + z**2/2), exp(e**z - 1) are admissible, and products and exponentials of admissible functions are admissible` |
| 518 | `ef650084` | `Rule` | `Meinardus-Type Partition Asymptotics` | `For GFs prod (1-q**n)**(-a_n) with Dirichlet series D(s) = sum a_n/n**s having a simple pole at s = alpha, the coefficients grow like exp(c*n**(alpha/(alpha+1)))*power factors (Meinardus 1954); p(n) is the case a_n = 1, alpha = 1` |
| 519 | `d5b292c0` | `Rule` | `Tauberian Route for Divergent Series Coefficients: If the GF behaves like (1-x)**(-alpha)*L(1/(1-x)) as x` | `1- with monotone coefficients then sum_(k<=n) a_k ~ n**alpha*L(n)/Gamma(alpha+1) (Hardy-Littlewood-Karamata); monotonicity or one-sided bounds are needed to pass from sums to individual coefficients` |


### Part P15 — GENERATING FUNCTION TABLES OF NAMED SEQUENCES: SECOND SERIES  (leaves 520..587)


#### P15.C01 Further linear-recurrent, figurate and Fibonacci-derived generating functions  (leaves 520..587, 68 leaves)

| ord | key | kind | expression | Generating function and first terms (OGF unless marked EGF; each row verified by exact Fraction series expansion against the direct definition) |
|---:|:---|:---|:---|:---|
| | | | **Lucas-type, Pell-type and Fibonacci-derived sequences** | |
| 520 | `41596000` | `Row` | `Pell-Lucas numbers Q_n = 2,2,6,14,34` | `(2-2*x)/(1-2*x-x**2); terms 2, 2, 6, 14, 34, 82, 198, 478, 1154, 2786` |
| 521 | `9f1d4ccd` | `Row` | `Jacobsthal-Lucas numbers j_n = 2**n + (-1)**n` | `(2-x)/(1-x-2*x**2); terms 2, 1, 5, 7, 17, 31, 65, 127, 257, 511` |
| 522 | `d65d18d9` | `Row` | `Narayana's cows sequence a_n = a_(n-1) + a_(n-3)` | `1/(1-x-x**3); terms 1, 1, 1, 2, 3, 4, 6, 9, 13, 19` |
| 523 | `5aaefdb9` | `Row` | `Tribonacci with initial values 1,1,2` | `1/(1-x-x**2-x**3); terms 1, 1, 2, 4, 7, 13, 24, 44, 81, 149` |
| 524 | `07ba8fcf` | `Row` | `Tetranacci (0,0,0,1)` | `x**3/(1-x-x**2-x**3-x**4); terms 0, 0, 0, 1, 1, 2, 4, 8, 15, 29` |
| 525 | `e54724fc` | `Row` | `Even-index Fibonacci F_(2n)` | `x/(1-3*x+x**2); terms 0, 1, 3, 8, 21, 55, 144, 377, 987, 2584` |
| 526 | `40755115` | `Row` | `Odd-index Fibonacci F_(2n+1)` | `(1-x)/(1-3*x+x**2); terms 1, 2, 5, 13, 34, 89, 233, 610, 1597, 4181` |
| 527 | `dce708ec` | `Row` | `Fibonacci F_(3n)` | `2*x/(1-4*x-x**2); terms 0, 2, 8, 34, 144, 610, 2584, 10946, 46368, 196418` |
| 528 | `6f95bad5` | `Row` | `Fibonacci F_(4n)` | `3*x/(1-7*x+x**2); terms 0, 3, 21, 144, 987, 6765, 46368, 317811, 2178309, 14930352` |
| 529 | `70898b2e` | `Row` | `Fibonacci squares F_n**2` | `x*(1-x)/((1+x)*(1-3*x+x**2)); terms 0, 1, 1, 4, 9, 25, 64, 169, 441, 1156` |
| 530 | `3fd2b1bc` | `Row` | `Fibonacci products F_n*F_(n+1)` | `x/((1+x)*(1-3*x+x**2)); terms 0, 1, 2, 6, 15, 40, 104, 273, 714, 1870` |
| 531 | `b3826ded` | `Row` | `Fibonacci partial sums sum_(k<=n) F_k = F_(n+2) - 1` | `x/((1-x)*(1-x-x**2)); terms 0, 1, 2, 4, 7, 12, 20, 33, 54, 88` |
| 532 | `c5809a34` | `Row` | `Lucas squares L_n**2` | `(4-7*x-x**2)/((1+x)*(1-3*x+x**2)); terms 4, 1, 9, 16, 49, 121, 324, 841, 2209, 5776` |
| 533 | `48eea277` | `Row` | `Weighted Fibonacci n*F_n` | `x*(1+x**2)/(1-x-x**2)**2; terms 0, 1, 2, 6, 12, 25, 48, 91, 168, 306` |
| 534 | `98b5e317` | `Row` | `Fibonacci with alternating sign (-1)**n*F_n` | `-x/(1+x-x**2); terms 0, -1, 1, -2, 3, -5, 8, -13, 21, -34` |
| 535 | `af2cac60` | `Row` | `Fibonacci F_(n+1) shifted-Pell mix a_n = 3*a_(n-1) + a_(n-2)` | `(1)/(1-3*x-x**2) with a_0 = 1,a_1 = 3; terms 1, 3, 10, 33, 109, 360, 1189, 3927, 12970, 42837` |
| | | | **Figurate numbers** | |
| 536 | `0015c523` | `Row` | `Pronic numbers n(n+1)` | `2*x/(1-x)**3; terms 0, 2, 6, 12, 20, 30, 42, 56, 72, 90` |
| 537 | `eaf1bf7b` | `Row` | `Hexagonal numbers n(2n-1)` | `x*(1+3*x)/(1-x)**3; terms 0, 1, 6, 15, 28, 45, 66, 91, 120, 153` |
| 538 | `e97da5f6` | `Row` | `Square pyramidal numbers n(n+1)(2n+1)/6` | `x*(1+x)/(1-x)**4; terms 0, 1, 5, 14, 30, 55, 91, 140, 204, 285` |
| 539 | `f8f36c93` | `Row` | `Octahedral numbers n(2n**2+1)/3` | `x*(1+x)**2/(1-x)**4; terms 0, 1, 6, 19, 44, 85, 146, 231, 344, 489` |
| 540 | `c06fc519` | `Row` | `Centered square numbers 2n(n+1)+1` | `(1+x)**2/(1-x)**3; terms 1, 5, 13, 25, 41, 61, 85, 113, 145, 181` |
| 541 | `49b422fa` | `Row` | `Centered hexagonal numbers 3n(n+1)+1` | `(1+4*x+x**2)/(1-x)**3; terms 1, 7, 19, 37, 61, 91, 127, 169, 217, 271` |
| 542 | `7e537373` | `Row` | `Star numbers 6n(n-1)+1 for n >= 1 (a_0 = 0)` | `x*(1+10*x+x**2)/(1-x)**3; terms 0, 1, 13, 37, 73, 121, 181, 253, 337, 433` |
| 543 | `892a7db5` | `Row` | `Pentatope numbers C(n+3,4)` | `x/(1-x)**5; terms 0, 1, 5, 15, 35, 70, 126, 210, 330, 495` |
| 544 | `4a8bc438` | `Row` | `Sums of consecutive cubes (sum k**3)` | `x*(1+4*x+x**2)/(1-x)**5; terms 0, 1, 9, 36, 100, 225, 441, 784, 1296, 2025` |
| 545 | `d412cda3` | `Row` | `Squares times 2**n: n**2*2**n` | `2*x*(1+2*x)/(1-2*x)**3; terms 0, 2, 16, 72, 256, 800, 2304, 6272, 16384, 41472` |
| 546 | `c59d7076` | `Row` | `Binomial-weighted sequence n*C(n,2)... n*3**n` | `3*x/(1-3*x)**2; terms 0, 3, 18, 81, 324, 1215, 4374, 15309, 52488, 177147` |
| 547 | `1cd2c087` | `Row` | `Alternating-sign geometric (-2)**n` | `1/(1+2*x); terms 1, -2, 4, -8, 16, -32, 64, -128, 256, -512` |
| 548 | `623877e9` | `Row` | `Odd squares (2n+1)**2` | `(1+6*x+x**2)/(1-x)**3; terms 1, 9, 25, 49, 81, 121, 169, 225, 289, 361` |
| 549 | `b0396b67` | `Row` | `Floor of n/2` | `x**2/((1-x)*(1-x**2)); terms 0, 0, 1, 1, 2, 2, 3, 3, 4, 4` |
| 550 | `82cd6506` | `Row` | `Floor of n/3 (also ceil((n-2)/3))` | `x**3/((1-x)*(1-x**3)); terms 0, 0, 0, 1, 1, 1, 2, 2, 2, 3` |
| 551 | `022fd24e` | `Row` | `Characteristic of multiples of 3 plus linear term n mod 3` | `(x+2*x**2)/(1-x**3); terms 0, 1, 2, 0, 1, 2, 0, 1, 2, 0` |
| 552 | `b89152a3` | `Row` | `Parity sequence n mod 2` | `x/(1-x**2); terms 0, 1, 0, 1, 0, 1, 0, 1, 0, 1` |
| | | | **Catalan-type families not in the preceding table** | |
| 553 | `ee8da43e` | `Row` | `Riordan numbers (Motzkin paths without level steps at height 0)` | `(1+x-sqrt(1-2*x-3*x**2))/(2*x*(1+x)); satisfies M_n = R_n + R_(n+1) (checked n < 13); terms 1, 0, 1, 1, 3, 6, 15, 36, 91, 232` |
| 554 | `e7ef1068` | `Row` | `Little Schroeder (super-Catalan) numbers s_n = S_n/2 (n >= 1)` | `(1+x-sqrt(1-6*x+x**2))/(4*x); recurrence (n+1)*S_n = 3*(2*n-1)*S_(n-1) - (n-2)*S_(n-2) checked n < 14; terms 1, 1, 3, 11, 45, 197, 903, 4279, 20793, 103049` |
| 555 | `3595512b` | `Row` | `Partial sums of Catalan numbers sum_(k<=n) C_k` | `C(x)/(1-x); terms 1, 2, 4, 9, 23, 65, 197, 626, 2056, 6918` |
| 556 | `49788af1` | `Row` | `Ballot (Catalan triangle) numbers B(n,k) = (n-k+1)/(n+1)*C(n+k,k)` | `column GF x**k*C(x)**(k+1)... row n >= k: sum over k of row n equals C_(n+1); row 4 = 1, 4, 9, 14, 14 (checked)` |
| | | | **Partition families beyond the preceding table** | |
| 557 | `16c24902` | `Row` | `Overpartitions (first occurrence of each part size may be overlined)` | `prod_(k>=1) (1+x**k)/(1-x**k); terms 1, 2, 4, 8, 14, 24, 40, 64, 100, 154` |
| 558 | `de1fe719` | `Row` | `Bipartitions (2-coloured partitions)` | `prod_(k>=1) 1/(1-x**k)**2; terms 1, 2, 5, 10, 20, 36, 65, 110, 185, 300` |
| 559 | `9a0328a0` | `Row` | `Tripartitions (3-coloured partitions)` | `prod_(k>=1) 1/(1-x**k)**3; terms 1, 3, 9, 22, 51, 108, 221, 429, 810, 1479` |
| 560 | `0ff77fa4` | `Row` | `Partitions into primes` | `prod_(p prime) 1/(1-x**p); terms 1, 0, 1, 1, 1, 2, 2, 3, 3, 4` |
| 561 | `04d53af4` | `Row` | `Partitions into squares` | `prod_(k>=1) 1/(1-x**(k**2)); terms 1, 1, 1, 1, 2, 2, 2, 2, 3, 4` |
| 562 | `11f5184e` | `Row` | `Partitions into powers of 2 (binary partitions)` | `prod_(j>=0) 1/(1-x**(2**j)); terms 1, 1, 2, 2, 4, 4, 6, 6, 10, 10` |
| 563 | `cc715ce5` | `Row` | `Partitions with all parts at most 4` | `1/((1-x)*(1-x**2)*(1-x**3)*(1-x**4)); terms 1, 1, 2, 3, 5, 6, 9, 11, 15, 18` |
| 564 | `45acbbc8` | `Row` | `Partitions with parts congruent to 1 or 4 mod 5 (Rogers-Ramanujan)` | `prod_(k>=0) 1/((1-x**(5*k+1))*(1-x**(5*k+4))); terms 1, 1, 1, 1, 2, 2, 3, 3, 4, 5` |
| 565 | `5f13b0e3` | `Row` | `Partitions with parts congruent to 2 or 3 mod 5` | `prod_(k>=0) 1/((1-x**(5*k+2))*(1-x**(5*k+3))); terms 1, 0, 1, 1, 1, 1, 2, 2, 3, 3` |
| 566 | `8251427d` | `Row` | `Partitions into distinct odd parts` | `prod_(k>=1) (1+x**(2*k-1)); terms 1, 1, 0, 1, 1, 1, 1, 1, 2, 2` |
| 567 | `1a4e9d43` | `Row` | `Partitions into parts not divisible by 3 (equals 2-regular-free count: each part at most twice)` | `prod_(k>=1) (1-x**(3*k))/(1-x**k); terms 1, 1, 2, 2, 4, 5, 7, 9, 13, 16` |
| 568 | `d61d961e` | `Row` | `Euler pentagonal product (series with signs)` | `prod_(k>=1) (1-x**k) = sum_(m in Z) (-1)**m*x**(m*(3*m-1)/2); terms 1, -1, -1, 0, 0, 1, 0, 1, 0, 0` |
| 569 | `d0f22ee3` | `Row` | `Partitions into distinct parts, each part at most 5` | `prod_(k=1..5) (1+x**k); terms 1, 1, 1, 2, 2, 3, 3, 3, 3, 3` |
| 570 | `bd561972` | `Row` | `Partitions of n with at most 2 parts (floor(n/2)+1)` | `1/((1-x)*(1-x**2)); terms 1, 1, 2, 2, 3, 3, 4, 4, 5, 5` |
| 571 | `7483ca24` | `Row` | `Compositions of n into parts at least 2 (Fibonacci F_(n-1))` | `(1-x)/(1-x-x**2); terms 1, 0, 1, 1, 2, 3, 5, 8, 13, 21` |
| 572 | `7ab78d6e` | `Row` | `Compositions of n into odd parts (F_n)` | `(x/(1-x**2))/(1-x/(1-x**2)) = x/(1-x-x**2); terms 0, 1, 1, 2, 3, 5, 8, 13, 21, 34` |
| 573 | `d99ec27b` | `Row` | `Compositions of n into parts of size at most 3 (tribonacci)` | `1/(1-x-x**2-x**3); terms 1, 1, 2, 4, 7, 13, 24, 44, 81, 149` |
| 574 | `b7362bb7` | `Row` | `Compositions of n into parts from {1,3}` | `1/(1-x-x**3); terms 1, 1, 1, 2, 3, 4, 6, 9, 13, 19` |
| 575 | `43f7fb4b` | `Row` | `Compositions of n with no part equal to 1 and parts at most 3` | `1/(1-x**2-x**3); terms 1, 0, 1, 1, 1, 2, 2, 3, 4, 5` |
| | | | **Exponential generating functions of restricted permutations and set partitions** | |
| 576 | `19d8cdfc` | `Row` | `Set partitions with all blocks of size at most 3` | `EGF exp(x+x**2/2+x**3/6); terms 1, 1, 2, 5, 14, 46, 166, 652, 2780, 12644` |
| 577 | `dd6e4310` | `Row` | `Set partitions with all blocks of size exactly 3` | `EGF exp(x**3/6); terms 1, 0, 0, 1, 0, 0, 10, 0, 0, 280` |
| 578 | `06a5a7c6` | `Row` | `Set partitions with all blocks of size 1 or 3` | `EGF exp(x+x**3/6); terms 1, 1, 1, 2, 5, 11, 31, 106, 337, 1205` |
| 579 | `1729e6d8` | `Row` | `Set partitions with all blocks of odd size` | `EGF exp(sinh(x)); terms 1, 1, 1, 2, 5, 12, 37, 128, 457, 1872` |
| 580 | `14630a99` | `Row` | `Set partitions with all blocks of even size` | `EGF exp(cosh(x)-1); terms 1, 0, 1, 0, 4, 0, 31, 0, 379, 0` |
| 581 | `1161f41d` | `Row` | `Set partitions with blocks of size 2 or more and at most 4` | `EGF exp(x**2/2+x**3/6+x**4/24); terms 1, 0, 1, 1, 4, 10, 40, 140, 630, 2800` |
| 582 | `3e294960` | `Row` | `Permutations with all cycles of length at most 3` | `EGF exp(x+x**2/2+x**3/3); terms 1, 1, 2, 6, 18, 66, 276, 1212, 5916, 31068` |
| 583 | `bd597f2a` | `Row` | `Permutations with all cycle lengths dividing 4 (sigma**4 = id)` | `EGF exp(x+x**2/2+x**4/4); terms 1, 1, 2, 4, 16, 56, 256, 1072, 6224, 33616` |
| 584 | `e288b64a` | `Row` | `Permutations with all cycle lengths dividing 6 (sigma**6 = id)` | `EGF exp(x+x**2/2+x**3/3+x**6/6); terms 1, 1, 2, 6, 18, 66, 396, 2052, 12636, 91548` |
| 585 | `5a7b906e` | `Row` | `Permutations without 2-cycles` | `EGF exp(-x**2/2)/(1-x); terms 1, 1, 1, 3, 15, 75, 435, 3045, 24465, 220185` |
| 586 | `a556fedc` | `Row` | `Permutations without fixed points and without 2-cycles` | `EGF exp(-x-x**2/2)/(1-x); terms 1, 0, 0, 2, 6, 24, 160, 1140, 8988, 80864` |
| 587 | `dc9acf03` | `Row` | `Permutations with all cycles of length at least 3 and at most 4` | `EGF exp(x**3/3+x**4/4); terms 1, 0, 0, 2, 6, 0, 40, 420, 1260, 2240` |


### Part P16 — WORKED SEQUENCE TRANSFORMS, LAMBERT AND DIRICHLET SERIES, BIVARIATE GENERATING FUNCTIONS AND RIORDAN ARRAY MATRICES  (leaves 588..658)


#### P16.C01 Worked sequence transforms with computed outputs  (leaves 588..658, 71 leaves)

| ord | key | kind | expression | Output sequence and generating-function statement (each output recomputed from the definition; binomial rows also checked against the GF rule) |
|---:|:---|:---|:---|:---|
| | | | **Binomial transform b_n = sum_k C(n,k)*a_k** | |
| 588 | `8e5bf8fb` | `Row` | `a_n = 1` | `binomial transform b_n = 2**n; terms 1, 2, 4, 8, 16, 32, 64, 128, 256, 512` |
| 589 | `3b5b7652` | `Row` | `a_n = n` | `binomial transform b_n = n*2**(n-1); terms 0, 1, 4, 12, 32, 80, 192, 448, 1024, 2304` |
| 590 | `3d2c6714` | `Row` | `a_n = 2**n` | `binomial transform b_n = 3**n; terms 1, 3, 9, 27, 81, 243, 729, 2187, 6561, 19683` |
| 591 | `def408bd` | `Row` | `a_n = (-1)**n` | `binomial transform b_n = 0**n (1,0,0,...); terms 1, 0, 0, 0, 0, 0, 0, 0, 0, 0` |
| 592 | `307512c2` | `Row` | `a_n = F_n (Fibonacci)` | `binomial transform b_n = F_(2n); terms 0, 1, 3, 8, 21, 55, 144, 377, 987, 2584` |
| 593 | `49674194` | `Row` | `a_n = L_n (Lucas)` | `binomial transform b_n = L_(2n); terms 2, 3, 7, 18, 47, 123, 322, 843, 2207, 5778` |
| 594 | `86764ff6` | `Row` | `a_n = Catalan C_n` | `binomial transform b_n = 1, 2, 5, 15, 51, 188 (A007317); GF C(x/(1-x))/(1-x); terms 1, 2, 5, 15, 51, 188, 731, 2950, 12235, 51822` |
| 595 | `ec68cc64` | `Row` | `a_n = C(2n,n)` | `binomial transform binomial transform has GF 1/sqrt((1-x)*(1-5*x)) = 1/sqrt(1-6*x+5*x**2); terms 1, 3, 11, 45, 195, 873, 3989, 18483, 86515, 408105` |
| | | | **Inverse binomial transform a_n = sum_k (-1)**(n-k)*C(n,k)*b_k** | |
| 596 | `64fe91ab` | `Row` | `b_n = n**2` | `a_n = 0, 1, 2, 0, 0, ... (finite differences of n**2 vanish beyond order 2); terms 0, 1, 2, 0, 0, 0, 0, 0, 0, 0` |
| 597 | `dc500ca8` | `Row` | `b_n = Bell numbers` | `a_n = Bell numbers shifted: 1,0,1,1,4,11,41,162,715,3425 (A000296, set partitions without singletons); terms 1, 0, 1, 1, 4, 11, 41, 162, 715, 3425` |
| 598 | `ecf22142` | `Row` | `b_n = 3**n` | `a_n = 2**n; terms 1, 2, 4, 8, 16, 32, 64, 128, 256, 512` |
| 599 | `cf085b64` | `Row` | `b_n = Fubini numbers` | `a_n = 1, 0, 2, 6, 38, 270, 2342, 23646, 272918, 3543630 (computed); terms 1, 0, 2, 6, 38, 270, 2342, 23646, 272918, 3543630` |
| | | | **Euler transform, INVERT and Stirling transforms** | |
| 600 | `9831902d` | `Row` | `Euler transform of a_k = 1 (all k >= 1)` | `Euler transform = partition numbers p(n); terms 1, 1, 2, 3, 5, 7, 11, 15, 22, 30` |
| 601 | `371dda2f` | `Row` | `Euler transform of a_k = 1 for k odd, 0 for k even` | `partitions into odd parts (distinct parts count); terms 1, 1, 1, 2, 2, 3, 4, 5, 6, 8` |
| 602 | `e78dfe4c` | `Row` | `Euler transform of a_k = k` | `plane partitions of n (MacMahon); terms 1, 1, 3, 6, 13, 24, 48, 86, 160, 282` |
| 603 | `408e8a67` | `Row` | `Euler transform of a_k = 2` | `2-coloured partitions; terms 1, 2, 5, 10, 20, 36, 65, 110, 185, 300` |
| 604 | `36740c2f` | `Row` | `Euler transform of a_k = rooted trees A000081 (1,1,2,4,9,20,48,115,286,719,1842,4766,12486 shifted)` | `Euler transform = 1,1,2,4,9,20,48,115,... shifted by one: unlabelled rooted forests count; identity b_(n+1) = a_(n+1) at n >= 1 checked; terms 1, 1, 2, 4, 9, 20, 48, 115, 286, 719` |
| 605 | `f86f0cc2` | `Row` | `INVERT transform 1/(1-A(x)) of a_n = 1 (n >= 1)` | `sequence of compositions weighted by parts; terms 1, 1, 2, 4, 8, 16, 32, 64, 128, 256` |
| 606 | `cfc340f2` | `Row` | `INVERT transform 1/(1-A(x)) of a_n = n` | `sequence of compositions weighted by parts; terms 1, 1, 3, 8, 21, 55, 144, 377, 987, 2584` |
| 607 | `3974f613` | `Row` | `INVERT transform 1/(1-A(x)) of a_n = F_n` | `sequence of compositions weighted by parts; terms 1, 1, 2, 5, 12, 29, 70, 169, 408, 985` |
| 608 | `dcca38b8` | `Row` | `INVERT transform 1/(1-A(x)) of a_n = 2**(n-1) (n >= 1)` | `sequence of compositions weighted by parts; terms 1, 1, 3, 9, 27, 81, 243, 729, 2187, 6561` |
| 609 | `443a306a` | `Row` | `INVERT transform 1/(1-A(x)) of a_n = C_(n-1) (Catalan, n >= 1)` | `sequence of compositions weighted by parts; terms 1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862` |
| 610 | `aa878b2c` | `Row` | `Stirling transform b_n = sum_k S(n,k)*a_k of a_k = 1` | `Bell numbers: EGF exp(e**x-1); terms 1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147` |
| 611 | `040088eb` | `Row` | `Stirling transform of a_k = k` | `b_n = sum_k k*S(n,k); terms 0, 1, 3, 10, 37, 151, 674, 3263, 17007, 94828 (A005493 type: B_(n+1) - B_n, checked)` |
| 612 | `55f174a5` | `Row` | `Stirling transform of a_k = 2**k` | `Touchard polynomial T_n(2); EGF exp(2*(e**x-1)); terms 1, 2, 6, 22, 94, 454, 2430, 14214, 89918, 610182` |
| 613 | `80942698` | `Row` | `Inverse Stirling transform with unsigned Stirling numbers of the first kind sign (-1)**(n-k)*c(n,k)` | `inverts b_n = sum_k S(n,k)*a_k; applied to the Bell numbers returns 1,1,1,... (checked n < 14)` |
| 614 | `adac832f` | `Row` | `Boustrophedon transform of 1,0,0,0,...` | `Euler zigzag numbers, EGF sec(x)+tan(x); terms 1, 1, 1, 2, 5, 16, 61, 272, 1385, 7936` |
| 615 | `37417ae3` | `Row` | `Boustrophedon transform of the all-ones sequence` | `EGF (sec(x)+tan(x))*e**x; terms 1, 2, 4, 9, 24, 77, 294, 1309, 6664, 38177` |
| 616 | `7acc46df` | `Row` | `Boustrophedon transform of a_n = n` | `terms 0, 1, 4, 12, 36, 120, 462, 2058, 10472, 59976 (computed from the definition)` |
| | | | **Hadamard products and Lambert series** | |
| 617 | `91fb4654` | `Row` | `Hadamard product of 1/(1-x) and 1/(1-2*x)` | `1/(1-2*x) (a_n*b_n = 2**n); Hadamard product with a geometric series 1/(1-c*x) rescales: A(x) -> A(c*x)` |
| 618 | `47a318a4` | `Row` | `Hadamard product of Fibonacci and 2**n` | `F_n*2**n has GF 2*x/(1-2*x-4*x**2); terms 0, 2, 4, 16, 48, 160, 512, 1664, 5376, 17408` |
| 619 | `34a3c397` | `Row` | `Hadamard square of the Fibonacci GF` | `F_n**2 has GF x*(1-x)/((1+x)*(1-3*x+x**2)); terms 0, 1, 1, 4, 9, 25, 64, 169, 441, 1156` |
| 620 | `db1bbb21` | `Row` | `Hadamard product of x**2/(1-x)**3 with itself` | `C(n,2)**2 computed terms 0, 0, 1, 9, 36, 100, 225, 441, 784, 1296 (rational GF with denominator (1-x)**5)` |
| 621 | `2e3e12af` | `Row` | `Lambert series sum_(k>=1) x**k/(1-x**k)` | `= sum_(n>=1) d(n)*x**n (divisor-count d); terms 0, 1, 2, 2, 3, 2, 4, 2, 4, 3` |
| 622 | `300991d4` | `Row` | `Lambert series sum_(k>=1) k*x**k/(1-x**k)` | `= sum sigma(n)*x**n; terms 0, 1, 3, 4, 7, 6, 12, 8, 15, 13` |
| 623 | `eac3236e` | `Row` | `Lambert series sum_(k>=1) phi(k)*x**k/(1-x**k)` | `= x/(1-x)**2 (sum_(d\|n) phi(d) = n; Gauss), terms 0, 1, 2, 3, 4, 5, 6, 7, 8, 9` |
| 624 | `4e9b56b3` | `Row` | `Lambert series sum_(k>=1) mu(k)*x**k/(1-x**k)` | `= x (sum_(d\|n) mu(d) = [n = 1])` |
| 625 | `287ce4cc` | `Row` | `Lambert series sum_(k>=1) (-1)**(k-1)*x**k/(1-x**k)` | `coefficient = number of odd divisors minus number of even divisors of n; terms 0, 1, 0, 2, -1, 2, 0, 2, -2, 3` |
| 626 | `8a4ccc12` | `Row` | `Lambert series for sum_(k>=1) x**k/(1+x**k)` | `has coefficient = number of divisors d of n with n/d odd; terms 0, 1, 1, 2, 1, 2, 2, 2, 1, 3` |
| 627 | `9d5c76b1` | `Row` | `Jacobi sum of two squares via Lambert series` | `theta3(x)**2 = 1 + 4*sum_(k>=0) (-1)**k*x**(2*k+1)/(1-x**(2*k+1)); r_2(n) terms 1, 4, 4, 0, 4, 8, 0, 0, 4, 4 (checked by direct count of lattice points)` |
| 628 | `cb6d6623` | `Row` | `Lambert-type four-square generating function` | `theta3(x)**4 with Jacobi's formula r_4(n) = 8*sum_(d\|n, 4 not\|d) d; checked n = 1..7: 8, 24, 32, 24, 48, 96, 64` |
| | | | **Dirichlet series and Dirichlet convolution of sequences** | |
| 629 | `4b180df3` | `Row` | `Dirichlet generating function of 1` | `zeta(s) = sum_(n>=1) n**(-s) for Re(s) > 1; Dirichlet convolution (f*g)(n) = sum_(d\|n) f(d)*g(n/d) corresponds to the product of series` |
| 630 | `a6f83e9e` | `Row` | `Dirichlet series of the divisor function` | `sum d(n)*n**(-s) = zeta(s)**2 (d = 1*1); sigma: zeta(s)*zeta(s-1); phi: zeta(s-1)/zeta(s); mu: 1/zeta(s); Jordan J_k: zeta(s-k)/zeta(s)` |
| 631 | `0a6951f7` | `Row` | `Dirichlet convolution identities` | `1*1 = d, 1*id = sigma, mu*id = phi, mu*1 = epsilon (epsilon(n) = [n = 1]), phi*1 = id (checked n < 60)` |
| 632 | `b76f2ca1` | `Row` | `Dirichlet series of Liouville and square indicator` | `sum lambda(n)*n**(-s) = zeta(2*s)/zeta(s); sum [n square]*n**(-s) = zeta(2*s); sum abs(mu(n))*n**(-s) = zeta(s)/zeta(2*s)` |
| 633 | `2ce40d41` | `Row` | `Euler product for a multiplicative function` | `sum f(n)*n**(-s) = prod_p sum_(k>=0) f(p**k)*p**(-k*s) when f is multiplicative and the series converges absolutely; e.g. zeta(s) = prod_p 1/(1-p**(-s))` |
| 634 | `60e07ed4` | `Row` | `Perron inversion formula for Dirichlet series sums` | `sum_(n<=x) a_n = (1/(2*pi*i))*integral_(c-i*T..c+i*T) A(s)*x**s/s ds + error, c > abscissa of absolute convergence; the discrete summation counterpart of Mellin inversion` |
| 635 | `ae3b5e7a` | `Row` | `Abscissa of convergence` | `sigma_c = limsup log\|a_1+...+a_n\|/log n for divergent partial sums (sigma_c <= sigma_a <= sigma_c + 1); for a_n = (-1)**(n-1) (the eta function) sigma_c = 0 and sigma_a = 1` |
| | | | **Poisson, exponential and bivariate generating functions** | |
| 636 | `2ee012e1` | `Row` | `Poisson generating function of a sequence` | `P(z) = e**(-z)*sum_n a_n*z**n/n! = e**(-z)*EGF(z); a_n = n! [z**n] e**z*P(z) is the Poisson transform inverse; Poissonization of a fixed-n quantity` |
| 637 | `37ed99d6` | `Row` | `Poisson generating function of the all-ones sequence` | `P(z) = 1 (the Poisson mean of a constant); of a_n = n: z; of a_n = n**2: z + z**2; of a_n = n*(n-1)*...*(n-k+1): z**k (factorial moments)` |
| 638 | `33899805` | `Row` | `Dobinski formula via Poisson transform` | `Bell numbers B_n = E[X**n] for X Poisson(1): B_n = e**(-1)*sum_(k>=0) k**n/k! (checked numerically for n <= 8 with 60 terms)` |
| 639 | `cad68b25` | `Row` | `Pascal triangle bivariate GF` | `sum_(n,k) C(n,k)*x**n*y**k = 1/(1-x*(1+y)); row sums 2**n, alternating row sums 0**n; column k GF x**k/(1-x)**(k+1)` |
| 640 | `09256982` | `Row` | `Stirling numbers of the second kind bivariate EGF` | `sum S(n,k)*y**k*x**n/n! = exp(y*(e**x-1)); ordinary row form sum_n S(n,k)*x**n = x**k/((1-x)*(1-2*x)*...*(1-k*x))` |
| 641 | `fdcd5613` | `Row` | `Unsigned Stirling numbers of the first kind bivariate EGF` | `sum c(n,k)*y**k*x**n/n! = (1-x)**(-y); row polynomial y*(y+1)*...*(y+n-1)` |
| 642 | `7dc2fbd3` | `Row` | `Eulerian numbers bivariate EGF` | `sum_n A_n(y)*x**n/n! = (y-1)/(y - e**((y-1)*x)) with A_n(y) = sum_k A(n,k)*y**k, n >= 1 (A_n(1) = n!); row 4 = 1, 11, 11, 1 (checked)` |
| 643 | `f278027a` | `Row` | `Narayana numbers bivariate GF` | `N(x,y) = sum_(n>=1,k) (1/n)*C(n,k)*C(n,k-1)*x**n*y**k satisfies N = x*(1+N)*(y+N) (so row sums are Catalan); row 4 = 1, 6, 6, 1 (checked)` |
| 644 | `a53a9a5d` | `Row` | `Delannoy numbers bivariate GF` | `sum D(m,n)*x**m*y**n = 1/(1-x-y-x*y), D(m,n) = D(m-1,n)+D(m,n-1)+D(m-1,n-1); diagonal D(n,n) = 1, 3, 13, 63, 321` |
| 645 | `281ff0f2` | `Row` | `Multivariate GF of words by letter counts` | `sum over words w in {a1..ak}* of x1**(#a1)*...*xk**(#ak) = 1/(1-x1-...-xk); set all x_i = x for the length GF 1/(1-k*x)` |
| 646 | `85f8e3e9` | `Row` | `Lattice path GF with catalytic variable` | `paths with steps +1, -1 staying nonnegative by length and height: F(x,u) = 1 + x*u*F + x*(F - F(x,0))/u; kernel method u -> root of u = x*(1+u**2) gives F(x,0) = Catalan GF in x**2` |
| | | | **Riordan arrays with example matrices (column k has GF g(x)*f(x)**k)** | |
| 647 | `96ae966c` | `Row` | `Pascal array (1/(1-x), x/(1-x))` | `rows 0..5: 1; 1, 1; 1, 2, 1; 1, 3, 3, 1; 1, 4, 6, 4, 1; 1, 5, 10, 10, 5, 1; rows are binomial coefficients C(n,k); row sums 2**n` |
| 648 | `503ae46f` | `Row` | `Row sums of Pascal array` | `GF g(x)/(1-f(x)) = 1, 2, 4, 8, 16, 32 (checked)` |
| 649 | `a5f56e3a` | `Row` | `Inverse Pascal array (1/(1+x), x/(1+x))` | `rows 0..5: 1; -1, 1; 1, -2, 1; -1, 3, -3, 1; 1, -4, 6, -4, 1; -1, 5, -10, 10, -5, 1; entries (-1)**(n-k)*C(n,k); inverse of the Pascal array` |
| 650 | `79b47137` | `Row` | `Row sums of Inverse Pascal array` | `GF g(x)/(1-f(x)) = 1, 0, 0, 0, 0, 0 (checked)` |
| 651 | `c3a133a6` | `Row` | `Catalan Bell array (C(x), x*C(x))` | `rows 0..5: 1; 1, 1; 2, 2, 1; 5, 5, 3, 1; 14, 14, 9, 4, 1; 42, 42, 28, 14, 5, 1; ballot-type numbers; first column is the Catalan numbers` |
| 652 | `21b8de1a` | `Row` | `Row sums of Catalan Bell array` | `GF g(x)/(1-f(x)) = 1, 2, 5, 14, 42, 132 (checked)` |
| 653 | `52ffadd7` | `Row` | `Fibonacci-type array (1/(1-x), x/(1-x**2))` | `rows 0..5: 1; 1, 1; 1, 1, 1; 1, 2, 1, 1; 1, 2, 3, 1, 1; 1, 3, 3, 4, 1, 1; entry C((n+k)/2,k) for n+k even; row sums are Fibonacci-type` |
| 654 | `159cc216` | `Row` | `Row sums of Fibonacci-type array` | `GF g(x)/(1-f(x)) = 1, 2, 3, 5, 8, 13 (checked)` |
| 655 | `f5c52d36` | `Row` | `Delannoy-type array (1/(1-x), x*(1+x)/(1-x))` | `rows 0..5: 1; 1, 1; 1, 3, 1; 1, 5, 5, 1; 1, 7, 13, 7, 1; 1, 9, 25, 25, 9, 1; row sums 1, 2, 5, 12, 29, 70 (Pell numbers P_(n+1))` |
| 656 | `3ebb1abe` | `Row` | `Row sums of Delannoy-type array` | `GF g(x)/(1-f(x)) = 1, 2, 5, 12, 29, 70 (checked)` |
| 657 | `860c593a` | `Row` | `Lah-type ordinary array (1/(1-x), x/(1-x)**2)` | `rows 0..5: 1; 1, 1; 1, 3, 1; 1, 6, 5, 1; 1, 10, 15, 7, 1; 1, 15, 35, 28, 9, 1; entries C(n+k,2*k); row sums are Fibonacci numbers F_(2n+2)` |
| 658 | `ea62bd5d` | `Row` | `Row sums of Lah-type ordinary array` | `GF g(x)/(1-f(x)) = 1, 2, 5, 13, 34, 89 (checked)` |


### Part P17 — SYMBOLIC METHOD COUNTED CLASSES, NECKLACES, TREES AND WORD ENUMERATION  (leaves 659..701)


#### P17.C01 Symbolic method: further constructions and counted classes with brute-force or exact checks  (leaves 659..701, 43 leaves)

| ord | key | kind | expression | Generating function, counting formula and first counts (each recomputed from the specification by exact series arithmetic or brute force) |
|---:|:---|:---|:---|:---|
| | | | **Unlabelled MSET, PSET and CYC on the atom class Z (one object per size)** | |
| 659 | `39da3955` | `Row` | `MSET(Z)` | `prod 1/(1-x**k); integer partitions: terms 1, 1, 2, 3, 5, 7, 11, 15, 22, 30` |
| 660 | `1cd691aa` | `Row` | `PSET(Z)` | `prod (1+x**k); partitions into distinct parts: terms 1, 1, 1, 2, 2, 3, 4, 5, 6, 8` |
| 661 | `f4ee967d` | `Row` | `MSET_(>=1)(Z)` | `prod 1/(1-x**k) - 1: non-empty multisets, equals p(n) for n >= 1` |
| 662 | `55e8662b` | `Row` | `MSET(Z) x MSET(Z)` | `prod 1/(1-x**k)**2; pairs of partitions (bipartitions) 1, 2, 5, 10, 20, 36, 65, 110, 185, 300` |
| 663 | `ad5ad64c` | `Row` | `CYC_(= n)(Z-coloured with k colours) (necklaces)` | `N_k(n) = (1/n)*sum_(d\|n) phi(d)*k**(n/d); k = 2: 2, 3, 4, 6, 8, 14, 20, 36, 60, 108; k = 3: 3, 6, 11, 24, 51, 130, 315, 834, 2195, 5934 (verified against brute-force orbit enumeration for n <= 8)` |
| 664 | `ba2ed846` | `Row` | `Lyndon words over k letters` | `L_k(n) = (1/n)*sum_(d\|n) mu(d)*k**(n/d); k = 2: 2, 1, 2, 3, 6, 9, 18, 30, 56, 99 (checked against brute-force enumeration n <= 7); factorization of words: SEQ(A) = MSET(Lyndon words)` |
| 665 | `bd201cc3` | `Row` | `Bracelets (necklaces up to reflection), k = 2` | `B(n) = (N(n) + R(n))/2 with R(n) = 2**((n+1)/2) for n odd, 3*2**(n/2-1) for n even; terms n = 1..10: 2, 3, 4, 6, 8, 13, 18, 30, 46, 78 (checked n <= 9)` |
| | | | **Rooted unlabelled trees and tree-like classes** | |
| 666 | `4b4a0408` | `Row` | `Rooted unlabelled (Polya) trees T = Z x MSET(T)` | `T(x) = x*exp(sum_(k>=1) T(x**k)/k); counts 1, 1, 2, 4, 9, 20, 48, 115, 286, 719 (checked by the functional equation to n = 13); growth c*rho**(-n)*n**(-3/2), rho = 0.33832` |
| 667 | `a7d48baa` | `Row` | `Unlabelled non-plane binary rooted trees (Wedderburn-Etherington) W = Z + MSET_2(W)` | `W(x) = x + (W(x)**2 + W(x**2))/2; counts by leaves 1, 1, 1, 2, 3, 6, 11, 23, 46, 98 (checked)` |
| 668 | `d7e9b6d6` | `Row` | `Free trees by Otter's dissimilarity formula (corrected counts)` | `F(x) = T(x) - (T(x)**2 - T(x**2))/2 gives counts for n = 1..10: 1, 1, 1, 2, 3, 6, 11, 23, 47, 106 (checked from the rooted-tree counts)` |
| 669 | `962f6bfc` | `Row` | `Plane (ordered) rooted trees with n nodes` | `P = Z x SEQ(P); P(x) = x/(1-P(x)) = x*C(x); counts C_(n-1) = 1, 1, 2, 5, 14, 42` |
| 670 | `4fd9ff4c` | `Row` | `Plane trees with node degrees in a set Omega` | `T = Z x SEQ_(in Omega)(T); Lagrange: [x**n] T = (1/n)*[u**(n-1)] phi(u)**n with phi(u) = sum_(k in Omega) u**k; Omega = {0,2}: Catalan C_((n-1)/2) for n odd` |
| | | | **Labelled constructions with exact checks** | |
| 671 | `20513144` | `Row` | `Labelled rooted trees T = Z * SET(T)` | `T(x) = x*e**T(x) = -W(-x) (Lambert W); T_n = n**(n-1) (checked: T = x*exp(T) to n = 12)` |
| 672 | `1ddee783` | `Row` | `Labelled forests of exactly 2 rooted trees SET_2(T)` | `T(x)**2/2!; counts 0, 0, 1, 6, 48, 500, 6480, 100842, 1835008, 38263752; formula C(n,2)*2*n**(n-2-1) (checked n <= 12)` |
| 673 | `6fa43d1b` | `Row` | `Labelled forests of exactly 3 rooted trees SET_3(T)` | `T(x)**3/3!; counts 0, 0, 0, 1, 12, 150, 2160, 36015, 688128, 14880348; formula C(n,3)*3*n**(n-3-1) (checked n <= 12)` |
| 674 | `a9fcc26a` | `Row` | `Mappings (functional graphs) M = SET(CYC(T))` | `M(x) = 1/(1-T(x)); n**n = 1, 1, 4, 27, 256, 3125 (checked via 1/(1-T) to n = 12)` |
| 675 | `ff7f6717` | `Row` | `Connected components of a random mapping` | `CYC(T) = log 1/(1-T(x)); expected number of components ~ (1/2)*log n; expected cyclic points ~ sqrt(pi*n/2)` |
| 676 | `8d75a0f7` | `Row` | `Unrooted labelled trees via dissymmetry` | `U = T - T**2/2 (dissymmetry theorem for trees; checked, gives n**(n-2))` |
| 677 | `bbc99229` | `Row` | `Labelled set partitions with blocks as sets (SET(SET_(>=1)(Z)))` | `exp(e**x-1); Bell numbers 1, 1, 2, 5, 15, 52, 203; Stirling distribution of block count by exp(y*(e**x-1))` |
| 678 | `1e8cc41c` | `Row` | `Surjections onto k blocks SEQ_k(SET_(>=1)(Z))` | `(e**x-1)**k, count k!*S(n,k) = sum_j (-1)**j*C(k,j)*(k-j)**n; k = 3: 0, 0, 0, 6, 36, 150, 540, 1806, 5796, 18150` |
| 679 | `9b1b0957` | `Row` | `Ordered Bell numbers with blocks of size at least 2 SEQ(SET_(>=2)(Z))` | `1/(1-(e**x-1-x)) = 1/(2+x-e**x); counts 1, 0, 1, 1, 7, 21, 141, 743, 5699, 42241 (computed)` |
| 680 | `ef2dbe98` | `Row` | `Cyclic arrangements of labelled objects CYC_(>=2)(Z)` | `log(1/(1-x)) - x; (n-1)! cycles for n >= 2: 0, 0, 1, 2, 6, 24` |
| 681 | `68cc4c34` | `Row` | `Permutations as sets of cycles SET(CYC(Z))` | `exp(log(1/(1-x))) = 1/(1-x), n! (the fundamental bijection); marking cycles by u gives (1-x)**(-u), Stirling numbers of the first kind` |
| 682 | `4fd0ea5f` | `Row` | `Permutations with no cycle of length k (k fixed)` | `exp(-x**k/k)/(1-x); counts: k = 1 derangements 1,0,1,2,9,44; k = 2: 1, 1, 1, 3, 15, 75, 435 (checked by brute-force enumeration of permutations n <= 6, and k = 1 to n <= 6)` |
| 683 | `9ac2d0d2` | `Row` | `Boxed product (minimum label in the first component)` | `(A box_x B)(x) = integral_0^x A'(t)*B(t) dt; counts increasing structures` |
| 684 | `bbf25e86` | `Row` | `Increasing binary (plane) trees by boxed product I = Z^box x (1 + I)**2` | `I' = (1+I)**2, I(0) = 0, so I = x/(1-x) and the count of size n is n! (permutations by decreasing tree encoding)` |
| 685 | `54323756` | `Row` | `Alternating permutations via boxed product` | `up-down permutations: E' = 1 + E**2 (E = tan x + sec x relation 2*E' = 1+E**2 with E = sec + tan), counts 1, 1, 1, 2, 5, 16, 61, 272 (checked by boustrophedon)` |
| 686 | `bc6be901` | `Row` | `Increasing Cayley trees (recursive trees) I = Z^box x SET(I)` | `I' = e**I so I = log(1/(1-x)); count (n-1)! recursive trees on n nodes` |
| 687 | `659da132` | `Row` | `Increasing unary-binary plane trees I' = 1 + I + I**2` | `EGF coefficients a_(n+1) = [n = 0] + a_n + sum_k C(n,k)*a_k*a_(n-k), a_0 = 0: 0, 1, 1, 3, 9, 39, 189, 1107, 7281, 54351 (computed from the ODE)` |
| | | | **Word and composition classes** | |
| 688 | `f3395f56` | `Row` | `Binary words avoiding 000` | `(1+x+x**2)/(1-x-x**2-x**3); counts 1, 2, 4, 7, 13, 24, 44, 81 (checked by enumeration n <= 12)` |
| 689 | `7afdc33f` | `Row` | `Binary words avoiding 010 (Guibas-Odlyzko, autocorrelation polynomial c(x))` | `c(x)/(x**3 + (1-2*x)*c(x)); counts 1, 2, 4, 7, 12, 21, 37, 65, 114, 200 (checked by enumeration n <= 10)` |
| 690 | `bdd93ae9` | `Row` | `Binary words avoiding 001 (Guibas-Odlyzko, autocorrelation polynomial c(x))` | `c(x)/(x**3 + (1-2*x)*c(x)); counts 1, 2, 4, 7, 12, 20, 33, 54, 88, 143 (checked by enumeration n <= 10)` |
| 691 | `add42674` | `Row` | `Binary words avoiding 0110 (Guibas-Odlyzko, autocorrelation polynomial c(x))` | `c(x)/(x**4 + (1-2*x)*c(x)); counts 1, 2, 4, 8, 15, 28, 52, 97, 181, 338 (checked by enumeration n <= 10)` |
| 692 | `01eda17a` | `Row` | `Binary words avoiding 0000 (Guibas-Odlyzko, autocorrelation polynomial c(x))` | `c(x)/(x**4 + (1-2*x)*c(x)); counts 1, 2, 4, 8, 15, 29, 56, 108, 208, 401 (checked by enumeration n <= 10)` |
| 693 | `6ba896b2` | `Row` | `Binary words avoiding 0101 (Guibas-Odlyzko, autocorrelation polynomial c(x))` | `c(x)/(x**4 + (1-2*x)*c(x)); counts 1, 2, 4, 8, 15, 28, 53, 100, 188, 354 (checked by enumeration n <= 10)` |
| 694 | `3cb4be69` | `Row` | `Ternary words avoiding the factor 01` | `c(x)/(x**2+(1-3*x)*c(x)) with c = 1, i.e. 1/(1-3*x+x**2); counts 1, 3, 8, 21, 55, 144, 377, 987 (checked n <= 7)` |
| 695 | `4edf6e5d` | `Row` | `Smirnov words (no two equal adjacent letters) over k letters` | `GF (1+x)/(1-(k-1)*x) , count k*(k-1)**(n-1) for n >= 1; k = 3: 1, 3, 6, 12, 24, 48 (checked n <= 8)` |
| 696 | `06f883de` | `Row` | `Carlitz compositions (adjacent parts differ)` | `1/(1 - sum_(k>=1) x**k/(1+x**k)); counts 1, 1, 1, 3, 3, 7, 9, 19, 25, 45 (checked by enumeration n <= 9)` |
| 697 | `960bf04a` | `Row` | `Carlitz compositions (adjacent parts differ) counts` | `1, 1, 1, 3, 4, 7, 14, 23, 39, 71; GF 1/(1 - sum_(k>=1) x**k/(1+x**k)) (checked by enumeration n <= 9)` |
| 698 | `baa452c4` | `Row` | `Compositions of n with exactly k parts` | `C(n-1,k-1); GF x**k/(1-x)**k; the sum over k gives 2**(n-1); the bivariate GF is u*x/(1-x*(1+u))` |
| 699 | `0fe2f885` | `Row` | `Compositions with parts at most m` | `1/(1 - x*(1-x**m)/(1-x)); m = 2 Fibonacci, m = 3 tribonacci, m = 4 tetranacci; as m -> infinity the growth rate tends to 2` |
| 700 | `94650c88` | `Row` | `Palindromic compositions of n (n >= 1)` | `count 2**floor(n/2) (checked n <= 10 by enumeration)` |
| 701 | `807474b1` | `Row` | `Compositions of n into distinct parts` | `prod (1+x**k) counted with orderings: sum_k k!*[u**k] prod (1+u*x**j); counts 1, 1, 1, 3, 3, 5, 11, 13, 19, 27 (checked by enumeration n <= 9)` |


### Part P18 — DIVIDE-AND-CONQUER RECURRENCES: EXACT SOLUTIONS AND NAMED ALGORITHMS  (leaves 702..737)


#### P18.C01 Exact divide-and-conquer recurrence solutions with floors, ceilings and named algorithms  (leaves 702..737, 36 leaves)

| ord | key | kind | expression | Exact solution (each closed form compared with the recurrence for all n <= 300) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 702 | `2fa47dad` | `Row` | `T(n) = T(floor(n/2)) + 1, T(1) = 1 (binary search worst case, successful or not)` | `T(n) = floor(lg n) + 1 = number of binary digits of n` |
| 703 | `addb252e` | `Row` | `T(n) = T(ceil(n/2)) + 1, T(1) = 0` | `T(n) = ceil(lg n)` |
| 704 | `08a1dd3a` | `Row` | `T(n) = 2*T(floor(n/2)) + 1, T(1) = 1` | `T(n) = 2**(floor(lg n)+1) - 1 (largest all-ones binary number not exceeding 2n)` |
| 705 | `05e72288` | `Row` | `T(n) = T(floor(n/2)) + T(ceil(n/2)) + n - 1, T(1) = 0 (mergesort worst-case comparisons)` | `T(n) = n*ceil(lg n) - 2**ceil(lg n) + 1; equals sum_(k=1..n) ceil(lg k) (binary insertion sort worst case)` |
| 706 | `70cb5239` | `Row` | `T(n) = T(floor(n/2)) + T(ceil(n/2)) + n, T(1) = 0` | `T(n) = n*ceil(lg n) - 2**ceil(lg n) + n` |
| 707 | `012fb7dd` | `Row` | `T(n) = 2*T(floor(n/2)) + n, T(1) = 1` | `T(n) = sum_(j=0..floor(lg n)) 2**j*floor(n/2**j); for n = 2**k: (k+1)*2**k` |
| 708 | `a371abde` | `Row` | `T(n) = T(floor(n/2)) + floor(n/2), T(1) = 0` | `T(n) = n - popcount(n) = exponent of 2 in n! (Legendre)` |
| 709 | `c255542b` | `Row` | `T(n) = T(floor(n/2)) + T(ceil(n/2)) + floor(n/2), T(1) = 0` | `T(n) = sum_(k=0..n-1) popcount(k) (total binary digit sum); T(2**k) = k*2**(k-1) (best-case mergesort comparisons)` |
| 710 | `ea37c01c` | `Row` | `T(n) = T(floor(n/2)) + T(ceil(n/2)) + 2, T(1) = 0, T(2) = 1 (simultaneous maximum and minimum by pairing)` | `T(2**k) = 3*2**(k-1) - 2 comparisons; for general n the pairing algorithm achieves ceil(3*n/2) - 2 (the recurrence itself gives a larger value, e.g. 8 for n = 6)` |
| 711 | `11578968` | `Row` | `Josephus J(1) = 1, J(2n) = 2*J(n) - 1, J(2n+1) = 2*J(n) + 1` | `J(n) = 2*L + 1 for n = 2**m + L, 0 <= L < 2**m (left cyclic shift of the binary representation of n)` |
| 712 | `63d2e39e` | `Row` | `Towers of Hanoi T(n) = 2*T(n-1) + 1, T(0) = 0` | `T(n) = 2**n - 1 moves; the Frame-Stewart four-peg numbers satisfy T(n) = min_k 2*T_4(k) + 2**(n-k) - 1 with increments 1, 2, 2, 3, 3, 3, 4, 4, 4, 4` |
| 713 | `9f00f047` | `Row` | `Frame-Stewart numbers for four pegs (T_4(n), n = 1..10)` | `1, 3, 5, 9, 13, 17, 25, 33, 41, 49 (computed from the minimization; optimality of the strategy is the open Frame-Stewart conjecture for four pegs, proved only for three pegs)` |
| 714 | `b71b3278` | `Row` | `K(n) = 3*K(n/2) + n, K(1) = 1, n = 2**k (Karatsuba multiplication of n-digit numbers)` | `K(n) = 3**(k+1) - 2**(k+1) = 3*n**(lg 3) - 2*n` |
| 715 | `66c66c71` | `Row` | `S(n) = 7*S(n/2) + (9/2)*n**2, S(1) = 1, n = 2**k (Strassen multiplication with 18 additions of (n/2)-blocks)` | `S(n) = 7**(k+1) - 6*4**k = 7*n**(lg 7) - 6*n**2; exponent lg 7 = 2.80735` |
| 716 | `8ef9af8a` | `Row` | `W(n) = 7*W(n/2) + (15/4)*n**2, W(1) = 1 (Strassen-Winograd with 15 block additions)` | `W(n) = 6*7**k - 5*4**k = 6*n**(lg 7) - 5*n**2 for n = 2**k` |
| 717 | `30b60076` | `Row` | `Stooge sort T(n) = 3*T(ceil(2*n/3)) + 1` | `T(n) = Theta(n**(ln 3/ln 1.5)) = Theta(n**2.7095)` |
| 718 | `cad9a9a0` | `Row` | `Odd-even merge: M(2) = 1, M(n) = 2*M(n/2) + n/2 - 1 (Batcher comparators)` | `M(2**k) = (k-1)*2**(k-1) + 1` |
| 719 | `eb5a6f4c` | `Row` | `Odd-even mergesort network C(2) = 1, C(n) = 2*C(n/2) + M(n)` | `C(2**k) = (k**2 - k + 4)*2**(k-2) - 1 comparators; k = 1..6: 1, 5, 19, 63, 191, 543` |
| 720 | `f4062f5c` | `Row` | `Bitonic sorting network B(2) = 1, B(n) = 2*B(n/2) + n*lg(n)/2` | `B(2**k) = k*(k+1)*2**(k-2) comparators; k = 1..6: 1, 6, 24, 80, 240, 672` |
| 721 | `8c41f559` | `Row` | `Successful binary search average (n = 2**k - 1 keys, uniform key)` | `average probes ((k-1)*2**k + 1)/(2**k - 1) = sum_(i=1..k) i*2**(i-1)/(2**k-1)` |
| 722 | `73abd802` | `Row` | `Karatsuba on arbitrary n: K(n) = K(floor(n/2)) + 2*K(ceil(n/2)) + n` | `K(n) = Theta(n**(lg 3)); exact for n = 2**k: 3**(k+1) - 2**(k+1)` |
| 723 | `871e24fb` | `Row` | `Akra-Bazzi T(n) = T(n/3) + T(2*n/3) + n` | `p = 1 (since 1/3 + 2/3 = 1), T = Theta(n*log n)` |
| 724 | `54ef0166` | `Row` | `Akra-Bazzi T(n) = T(n/5) + T(7*n/10) + n` | `p solves (1/5)**p + (7/10)**p = 1, p = 0.8398 < 1, integral term dominates: T = Theta(n)` |
| 725 | `197f3429` | `Row` | `Akra-Bazzi T(n) = T(n/2) + T(n/3) + T(n/6) + n` | `p = 1 (1/2 + 1/3 + 1/6 = 1): T = Theta(n*log n)` |
| 726 | `365776fd` | `Row` | `Akra-Bazzi T(n) = 7*T(n/2) + n**2` | `p = lg 7 = 2.80735 > 2: T = Theta(n**(lg 7))` |
| 727 | `f0f81857` | `Row` | `Akra-Bazzi T(n) = 3*T(n/4) + n*lg(n)` | `p = log_4 3 = 0.79248 < 1: T = Theta(n*log n)` |
| 728 | `274b3561` | `Row` | `Akra-Bazzi T(n) = 4*T(n/2) + n**2/lg(n)` | `p = 2 and the integral of u/(u**3*lg u) diverges like log log n: T = Theta(n**2*log log n)` |
| 729 | `dd232b03` | `Row` | `Square-root recurrence T(n) = T(sqrt(n)) + 1` | `T(n) = Theta(log log n); set n = 2**m: S(m) = S(m/2) + 1` |
| 730 | `c7006302` | `Row` | `Square-root recurrence T(n) = 2*T(sqrt(n)) + lg(n)` | `T(n) = Theta(lg n*lg lg n): S(m) = 2*S(m/2) + m with m = lg n` |
| 731 | `de60db40` | `Row` | `Van Emde Boas recurrence T(u) = T(sqrt(u)) + O(1)` | `operations O(lg lg u) per predecessor query for universe size u` |
| 732 | `58d86db4` | `Row` | `Median of medians selection T(n) <= T(ceil(n/5)) + T(7*n/10 + 6) + a*n` | `T(n) = O(n) since 1/5 + 7/10 < 1 (Akra-Bazzi p < 1)` |
| 733 | `9a649d30` | `Row` | `Closest pair / maximum subarray T(n) = 2*T(n/2) + Theta(n)` | `T(n) = Theta(n*log n) (master theorem case 2)` |
| 734 | `55109516` | `Row` | `Fast Fourier transform radix 2 T(N) = 2*T(N/2) + N/2 butterflies` | `(N/2)*lg N butterflies, N = 2**k; complex additions N*lg N` |
| 735 | `a28f877b` | `Row` | `Split-radix FFT flop recurrence` | `adds the 4*N*lg(N) - 6*N + 8 real-operation count of the classical split-radix algorithm (standard; unchecked here)` |
| 736 | `61bee14d` | `Row` | `Binary exponentiation T(n) = T(floor(n/2)) + 2` | `T(n) <= 2*floor(lg n) + 1 multiplications, exactly floor(lg n) + popcount(n) - 1` |
| 737 | `2c5eb0f6` | `Row` | `Euclid gcd with Fibonacci inputs T(F_(k+1), F_k) = k - 1 division steps` | `worst-case input of Lame's theorem: steps <= log_phi(sqrt(5)*(min+1/2)) - 2` |


### Part P19 — HOLONOMIC SEQUENCE TABLES AND LAGRANGE INVERSION WORKED CASES  (leaves 738..771)


#### P19.C01 Named holonomic sequences with checked recurrences (polynomial coefficients, orders and degrees)  (leaves 738..760, 23 leaves)

| ord | key | kind | expression | P-recursive recurrence (checked on the first 40 terms by exact integer or Fraction arithmetic) and notes |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 738 | `9cec801a` | `Row` | `Central binomial a_n = C(2n,n)` | `(n+1)*a_(n+1) = 2*(2*n+1)*a_n; order 1 degree 1 (hypergeometric term); ratio a_(n+1)/a_n -> 4` |
| 739 | `9ab45553` | `Row` | `Catalan numbers C_n as a hypergeometric term` | `(n+2)*C_(n+1) = 2*(2*n+1)*C_n; order 1, degree 1` |
| 740 | `806c7cd1` | `Row` | `Motzkin M_n = sum_k C(n,2k)*C_k` | `(n+2)*M_n = (2*n+1)*M_(n-1) + 3*(n-1)*M_(n-2); order 2, degree 1 (checked against the binomial-sum definition)` |
| 741 | `e5b252c3` | `Row` | `Central trinomial T_n = sum_k C(n,2k)*C(2k,k)` | `n*T_n = (2*n-1)*T_(n-1) + 3*(n-1)*T_(n-2); order 2, degree 1; growth 3**n*sqrt(3/(4*pi*n))` |
| 742 | `85bc0fb3` | `Row` | `Central Delannoy D_n = sum_k C(n,k)*C(n+k,k)` | `n*D_n = 3*(2*n-1)*D_(n-1) - (n-1)*D_(n-2); order 2, degree 1; growth (3+2*sqrt(2))**n` |
| 743 | `1e548dfa` | `Row` | `Large Schroeder S_n = sum_k C(n,k)*C(n+k,k)/(k+1)` | `(n+1)*S_n = 3*(2*n-1)*S_(n-1) - (n-2)*S_(n-2); order 2, degree 1` |
| 744 | `5a527719` | `Row` | `Riordan numbers R_n` | `(n+1)*R_n = (n-1)*(2*R_(n-1) + 3*R_(n-2)); order 2, degree 1` |
| 745 | `f5d41bd8` | `Row` | `Franel numbers f_n = sum_k C(n,k)**3` | `(n+1)**2*f_(n+1) = (7*n**2 + 7*n + 2)*f_n + 8*n**2*f_(n-1); order 2, degree 2; terms 1, 2, 10, 56, 346, 2252` |
| 746 | `5366b176` | `Row` | `Apery numbers for zeta(3): b_n = sum_k C(n,k)**2*C(n+k,k)**2` | `(n+1)**3*b_(n+1) = (34*n**3 + 51*n**2 + 27*n + 5)*b_n - n**3*b_(n-1); order 2, degree 3; terms 1, 5, 73, 1445, 33001; the ratio b_n/a_n of the two solutions converges to zeta(3)` |
| 747 | `da82e928` | `Row` | `Apery numbers for zeta(2): a_n = sum_k C(n,k)**2*C(n+k,k)` | `(n+1)**2*a_(n+1) = (11*n**2 + 11*n + 3)*a_n + n**2*a_(n-1); terms 1, 3, 19, 147, 1251` |
| 748 | `89ad85f5` | `Row` | `Domb numbers D_n = sum_k C(n,k)**2*C(2k,k)*C(2n-2k,n-k)` | `(n+1)**3*D_(n+1) = 2*(2*n+1)*(5*n**2 + 5*n + 2)*D_n - 64*n**3*D_(n-1); terms 1, 4, 28, 256, 2716 (growth 16**n)` |
| 749 | `c6e4b562` | `Row` | `Involution numbers I_n recurrence` | `I_n = I_(n-1) + (n-1)*I_(n-2); order 2 degree 1; EGF exp(x + x**2/2) satisfies f' = (1+x)*f; terms 1, 1, 2, 4, 10, 26, 76, 232, 764, 2620` |
| 750 | `aebf3727` | `Row` | `Derangement numbers D_n recurrences` | `D_n = (n-1)*(D_(n-1) + D_(n-2)) and D_n = n*D_(n-1) + (-1)**n; EGF e**(-x)/(1-x) satisfies (1-x)*f' = x*f` |
| 751 | `1ec64734` | `Row` | `Harmonic numbers H_n as a P-recursive sequence` | `(n+2)*H_(n+2) - (2*n+3)*H_(n+1) + (n+1)*H_n = 0; order 2 degree 1 homogeneous (the inhomogeneous order-1 form is (n+1)*(H_(n+1) - H_n) = 1)` |
| 752 | `330cbe84` | `Row` | `Ternary tree numbers as a hypergeometric term` | `(2*n+2)*(2*n+3)*a_(n+1) = 3*(3*n+1)*(3*n+2)*a_n; hypergeometric 3F2-type ratio, growth (27/4)**n` |
| 753 | `41cb6dd0` | `Row` | `Hypergeometric term closure: ratio test` | `t_n is hypergeometric iff t_(n+1)/t_n is a rational function of n; Gosper's algorithm decides whether sum_n t_n is hypergeometric; Zeilberger's creative telescoping gives a recurrence for sum_k F(n,k) (e.g. the Franel and Apery numbers above)` |
| 754 | `b3eed598` | `Row` | `Legendre polynomials P_n(x)` | `(n+1)*P_(n+1) = (2*n+1)*x*P_n - n*P_(n-1), P_0 = 1, P_1 = x (checked at x = 1/3 against the explicit sum); EGF-free generating function 1/sqrt(1-2*x*t+t**2)` |
| 755 | `669fa2f0` | `Row` | `Probabilists' Hermite polynomials He_n(x)` | `He_(n+1) = x*He_n - n*He_(n-1), generating function exp(x*t - t**2/2) (EGF in t); checked at x = 1/3 against the explicit sum` |
| 756 | `b3b8fabf` | `Row` | `Laguerre polynomials L_n(x)` | `(n+1)*L_(n+1) = (2*n+1-x)*L_n - n*L_(n-1), generating function exp(-x*t/(1-t))/(1-t) (checked at x = 1/3)` |
| 757 | `87fdb288` | `Row` | `Chebyshev polynomials T_n(x), U_n(x)` | `T_(n+1) = 2*x*T_n - T_(n-1), U_(n+1) = 2*x*U_n - U_(n-1) (C-finite in n for fixed x); OGF sum T_n*t**n = (1-x*t)/(1-2*x*t+t**2), sum U_n*t**n = 1/(1-2*x*t+t**2)` |
| 758 | `bab84df5` | `Row` | `Bell numbers are not holonomic` | `Klazar (2003): the OGF of the Bell numbers satisfies no linear ODE with polynomial coefficients; consequently B_n satisfies no P-recursive recurrence; by contrast n! is P-recursive (a_(n+1) = (n+1)*a_n) and its divergent OGF is a formal D-finite series` |
| 759 | `bd603fe0` | `Row` | `Partition numbers are not holonomic` | `the OGF prod 1/(1-x**k) has the unit circle as natural boundary, so it is not D-finite (a D-finite GF has finitely many singularities); the same holds for the Euler product and theta functions` |
| 760 | `01ad774e` | `Row` | `Natural-boundary criterion for non-holonomy` | `a power series with infinitely many singularities (e.g. a lacunary series sum x**(2**k), natural boundary on the unit circle) cannot satisfy a linear ODE with polynomial coefficients; Polya-Carlson: a series with integer coefficients and radius 1 is rational or has the unit circle as natural boundary` |


#### P19.C02 Lagrange inversion and algebraic coefficient cases with exact series checks  (leaves 761..771, 11 leaves)

| ord | key | kind | expression | Formula and checked cases (series computed to order 13 in exact Fractions) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 761 | `72869656` | `Row` | `Tree function T = x*exp(T)` | `[x**n] T = n**(n-1)/n!; Lambert W(x) = -T(-x); [x**n] exp(a*T) = a*(a+n)**(n-1)/n! (Abel; checked)` |
| 762 | `87efbf08` | `Row` | `Abel identity from Lagrange` | `sum_k C(n,k)*a*(a+k)**(k-1)*b*(b+n-k)**(n-k-1) = (a+b)*(a+b+n)**(n-1) (checked n <= 8 for a = 2, b = 3)` |
| 763 | `5ca42c0f` | `Row` | `Reversion of sin: arcsin` | `[x**n] arcsin x = (1/n)*[u**(n-1)] (u/sin u)**n gives 1, 0, 1/6, 0, 3/40, 0, 5/112 (checked)` |
| 764 | `029b027d` | `Row` | `Reversion of tan: arctan` | `[x**n] arctan x = (1/n)*[u**(n-1)] (u/tan u)**n gives 1, 0, -1/3, 0, 1/5, 0, -1/7 (checked)` |
| 765 | `1a969fec` | `Row` | `Catalan from reversion of x - x**2` | `y = x - x**2 has inverse (1 - sqrt(1-4*x))/2 = x*C(x), so [x**n] = C_(n-1) (Lagrange with phi(u) = 1/(1-u): (1/n)*C(2n-2,n-1) = C_(n-1))` |
| 766 | `0d80b539` | `Row` | `Fuss-Catalan by Lagrange` | `B = 1 + x*B**t: [x**n] B**r = r/(t*n + r)*C(t*n + r, n); t = 3, r = 1: 1, 1, 3, 12, 55, 273; t = 2: Catalan; checked` |
| 767 | `d341da05` | `Row` | `Number of ordered rooted trees with outdegrees in Omega` | `[x**n] T = (1/n)*[u**(n-1)] phi(u)**n with phi(u) = sum_(k in Omega) u**k; Omega = {0,3}: ternary trees by leaves; Omega = all k: Catalan; Omega = {0,1,2}: Motzkin M_(n-1)` |
| 768 | `3b5e9114` | `Row` | `Lagrange-Burmann formula (composite form)` | `[x**n] H(T(x)) = (1/n)*[u**(n-1)] H'(u)*phi(u)**n = [u**n] H(u)*phi(u)**(n-1)*(phi(u) - u*phi'(u)); with H = log(1+u): counts of marked structures` |
| 769 | `d30b50cb` | `Row` | `Multivariate Lagrange-Good` | `for T_i = x_i*phi_i(T_1..T_m): [x**n] H(T) = [u**n] H(u)*phi(u)**n*det(delta_ij - (u_j/phi_i)*d phi_i/d u_j) (Good, 1960); applied to bivariate tree counts` |
| 770 | `f6e99479` | `Row` | `Quadratic method for algebraic GFs` | `Brown-Tutte quadratic method: for a functional equation with one catalytic variable of the form P(F(u),F(0),u,x) = 0 that is quadratic in F(u), the discriminant in F must have a double root in u, giving a polynomial system for F(0) (used by Tutte for planar maps; standard statement)` |
| 771 | `394627cc` | `Row` | `Rooted planar maps (Tutte)` | `M_n = 2*3**n*(2*n)!/(n!*(n+2)!): 2, 9, 54, 378, 2916 for n = 1..5 (computed); GF algebraic of degree 2 in 3*x-related parameter; asymptotic growth 12**n*n**(-5/2)` |


### Part P20 — HANKEL VALUES, CONTINUED FRACTIONS, PADE VALUES AND PERIOD TABLES  (leaves 772..811)


#### P20.C01 Hankel determinant values and continued-fraction coefficients for further named sequences  (leaves 772..786, 15 leaves)

| ord | key | kind | expression | Hankel determinants H_k = det(a_(i+j))_(0<=i,j<k) for k = 1..6 (exact Fraction elimination) and pattern |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 772 | `4efe62bd` | `Row` | `Catalan numbers shifted by two C_(n+2)` | `H_k = 2, 3, 4, 5, 6, 7; H_k = k+1` |
| 773 | `2cb70378` | `Row` | `Catalan numbers shifted by one C_(n+1)` | `H_k = 1, 1, 1, 1, 1, 1; H_k = 1` |
| 774 | `715e4857` | `Row` | `Hankel values of central binomial coefficients` | `H_k = 1, 2, 4, 8, 16, 32; H_k = 2**(k-1)` |
| 775 | `ea96164c` | `Row` | `Central binomial coefficients shifted by one C(2n+2,n+1)` | `H_k = 2, 4, 8, 16, 32, 64; H_k = 2**k` |
| 776 | `3ccd05f5` | `Row` | `Large Schroeder numbers S_n` | `H_k = 1, 2, 8, 64, 1024, 32768; H_k = 2**(k*(k-1)/2)` |
| 777 | `ea7abb6b` | `Row` | `Little Schroeder numbers (1, 1, 3, 11, 45, ...)` | `H_k = 1, 2, 8, 64, 1024, 32768; H_k = 2**(k*(k-1)/2) (same as the large numbers)` |
| 778 | `c23f52be` | `Row` | `Large Schroeder numbers shifted by one S_(n+1)` | `H_k = 2, 8, 64, 1024, 32768, 2097152; H_k = 2**(k*(k+1)/2)` |
| 779 | `58b884ab` | `Row` | `Hankel values of central trinomial coefficients` | `H_k = 1, 2, 4, 8, 16, 32; H_k = 2**(k-1) (checked k <= 6)` |
| 780 | `0306d112` | `Row` | `Hankel values of central Delannoy numbers` | `H_k = 1, 4, 32, 512, 16384, 1048576; H_k = 2**(k*(k+1)/2 - 1)` |
| 781 | `b0d9868e` | `Row` | `Hankel values of involution numbers I_n` | `H_k = 1, 1, 2, 12, 288, 34560; H_k = prod_(j<k) j!` |
| 782 | `a501f630` | `Row` | `Derangement numbers D_n` | `H_k = 1, 1, 4, 144, 82944, 1194393600; H_k = (prod_(j<k) j!)**2` |
| 783 | `dbfe39a3` | `Row` | `Fubini (ordered Bell) numbers` | `H_k = 1, 2, 32, 9216, 84934656, 39137889484800; H_k = 2**(k*(k-1)/2)*(prod_(j<k) j!)**2` |
| 784 | `71b3aeb1` | `Row` | `Pell numbers P_n` | `H_k = 0, -1, 0, 0, 0, 0; rank 2: H_k = 0 for k >= 3 (order-2 C-finite sequence; H_2 = -1 for the Fibonacci-type det P_0*P_2 - P_1**2)` |
| 785 | `39173f4c` | `Row` | `Powers of two 2**n` | `H_k = 1, 0, 0, 0, 0, 0; rank 1: H_k = 0 for k >= 2` |
| 786 | `a2e0fde5` | `Row` | `Hankel determinant of a rank-r sequence` | `a_n C-finite of order r (rational GF of degree r) iff H_k = 0 for all k > r while H_r != 0 (Kronecker); the numbers above for Pell and 2**n illustrate r = 2, 1` |


#### P20.C02 Stieltjes continued fractions, Pade approximants and orders of known tables  (leaves 787..798, 12 leaves)

| ord | key | kind | expression | Continued-fraction coefficients and Pade values (algorithms exact in Fractions; checked) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 787 | `100aab3e` | `Row` | `Catalan GF S-fraction` | `C(x) = 1/(1 - x/(1 - x/(1 - x/...))): all Stieltjes coefficients a_k = 1 (computed)` |
| 788 | `a851ddb8` | `Row` | `Central binomial GF S-fraction` | `1/sqrt(1-4*x) = 1/(1 - 2*x/(1 - x/(1 - x/(1 - x/...)))): coefficients computed: 2, 1, 1, 1, 1, 1, 1, 1` |
| 789 | `66de4968` | `Row` | `Large Schroeder GF S-fraction` | `coefficients a_k: 2, 1, 2, 1, 2, 1, 2, 1 (computed)` |
| 790 | `2a69305b` | `Row` | `Factorial series S-fraction` | `sum n!*x**n = 1/(1 - x/(1 - x/(1 - 2*x/(1 - 2*x/(1 - 3*x/(1 - 3*x/...)))))): a_k = ceil(k/2) (Euler's continued fraction; computed to k = 8)` |
| 791 | `742e0bc4` | `Row` | `Bell numbers S-fraction` | `Stieltjes coefficients 1, 1, 1, 2, 1, 3, 1, 4 (computed); J-fraction b_k = k+1, lambda_k = k (Flajolet), consistent with H_k = prod_(j<k) j! for Bell` |
| 792 | `d98d694e` | `Row` | `Hankel determinants of Bell numbers` | `H_k = prod_(j=0..k-1) j! = 1, 1, 2, 12, 288, 34560 (checked); orthogonal polynomials are the Charlier polynomials with parameter 1` |
| 793 | `6ec804e7` | `Row` | `Pade [2/2] of exp(x)` | `(1 + x/2 + x**2/12)/(1 - x/2 + x**2/12); error exp(x) - [2/2] = x**5/720 + O(x**6) (checked)` |
| 794 | `02c83d7f` | `Row` | `Pade [3/3] of exp(x)` | `(1 + x/2 + x**2/10 + x**3/120)/(1 - x/2 + x**2/10 - x**3/120) (checked); diagonal Pade of exp is the Cayley-type A-stable Pade/Gauss-Legendre stability function` |
| 795 | `70e14a38` | `Row` | `Pade [2/2] of log(1+x)` | `(x+x**2/2)/(1+x+x**2/6) : numerator ['0', '1', '1/2'], denominator ['1', '1', '1/6'] (computed; = x*(6+3*x)/(6+6*x+x**2))` |
| 796 | `d756e122` | `Row` | `Pade [1/1] of sqrt(1+x)` | `(1 + 3*x/4)/(1 + x/4) (checked); Newton/Heron-type iterations are the Pade table of the square root` |
| 797 | `85ecf7e0` | `Row` | `Pade table of exp(x): closed form` | `[L/M] numerator sum_(j=0..L) (L+M-j)!*L!/((L+M)!*j!*(L-j)!)*x**j, denominator the same with M and -x; [L/M] error constant (-1)**M*L!*M!/((L+M)!*(L+M+1)!)*x**(L+M+1) (Pade 1892; [2/2] case checked)` |
| 798 | `796cdb97` | `Row` | `Nuttall-Pommerenke convergence in measure` | `a Pade sequence of an analytic function with single-valued continuation off a set of zero logarithmic capacity converges in capacity; Stahl's theorem identifies the limit set for algebraic functions (statement, unchecked)` |


#### P20.C03 Pisano and related periods with computed tables  (leaves 799..811, 13 leaves)

| ord | key | kind | expression | Computed values and verified relations |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 799 | `df200356` | `Row` | `Pisano periods pi(m) for m = 2..12` | `2:3, 3:8, 4:6, 5:20, 6:24, 7:16, 8:12, 9:24, 10:60, 11:10, 12:24 (computed)` |
| 800 | `c80b6e2e` | `Row` | `Pisano periods at primes p = 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37` | `2:3, 3:8, 5:20, 7:16, 11:10, 13:28, 17:36, 19:18, 23:48, 29:14, 31:30, 37:76 (computed)` |
| 801 | `39d874b6` | `Row` | `Pisano period divisibility by Fibonacci root type` | `for primes p != 2, 5: p = +-1 mod 5 gives pi(p) \| p-1; p = +-2 mod 5 gives pi(p) \| 2*(p+1) (checked for all primes < 200)` |
| 802 | `6f1033d9` | `Row` | `Pisano period of prime powers (Wall)` | `pi(p**k) divides p**(k-1)*pi(p); equality holds for every prime power tested (no Wall-Sun-Sun prime is known): checked pi(5**k) = 4*5**k for k = 1..4, pi(2**k) = 3*2**(k-1), pi(3**k) = 8*3**(k-1) for k <= 4` |
| 803 | `3aa4374e` | `Row` | `Pisano periods of powers of ten` | `pi(10**k) = 15*10**(k-1) for k >= 3: pi(10) = 60, pi(100) = 300, pi(1000) = 1500, pi(10000) = 15000 (computed)` |
| 804 | `c5b09033` | `Row` | `Pisano period of a product` | `pi(lcm(m,n)) = lcm(pi(m),pi(n)) (CRT on the state vector; checked for all coprime m,n <= 30)` |
| 805 | `078e80c2` | `Row` | `Fibonacci entry point (rank of apparition) alpha(m)` | `smallest n >= 1 with m \| F_n; alpha(p) for p = 2, 3, 5, 7, 11, 13, 17, 19: 3, 4, 5, 8, 10, 7, 9, 18; F_k divisible by m iff alpha(m) \| k (checked)` |
| 806 | `65077e2a` | `Row` | `Ratio pi(m)/alpha(m)` | `always 1, 2 or 4 (Wall); checked for all 2 <= m < 200; alpha(m) divides pi(m)` |
| 807 | `b694b6a9` | `Row` | `Lucas number periods modulo m = 2..12` | `2:3, 3:8, 4:6, 5:4, 6:24, 7:16, 8:12, 9:24, 10:12, 11:10, 12:24 (computed); the Lucas period divides pi(m) (checked m < 100) and equals it for m = 2..12 except m = 5 (4 versus 20) and m = 10 (12 versus 60)` |
| 808 | `4d0eec40` | `Row` | `Pell number periods modulo m = 2..12` | `2:2, 3:8, 4:4, 5:12, 6:8, 7:6, 8:8, 9:24, 10:12, 11:24, 12:8 (computed)` |
| 809 | `5f9cb34a` | `Row` | `Tribonacci periods modulo m = 2..12` | `2:4, 3:13, 4:8, 5:31, 6:52, 7:48, 8:16, 9:39, 10:124, 11:110, 12:104 (computed); period at p = 2 is 4, at 3 is 13` |
| 810 | `b4be51c2` | `Row` | `Period of C-finite sequences over GF(p)` | `order-r sequence with characteristic polynomial f irreducible of degree r: period divides p**r - 1 and equals the order of a root of f (equal to p**r - 1 exactly when f is primitive); repeated or reducible f: period lcm of component periods times a power of p` |
| 811 | `cbb6b791` | `Row` | `Pisano period parity` | `pi(m) is even for every m > 2 (checked m <= 200) and pi(m) <= 6*m with equality iff m = 2*5**k (Freyd-Brown); the maximal ratio 6 is attained at m = 10: pi(10) = 60` |


### Part P21 — TRANSFER-MATRIX, TILING AND FORBIDDEN-PATTERN TABLES  (leaves 812..839)


#### P21.C01 Transfer-matrix and tiling tables with brute-force and recurrence checks  (leaves 812..839, 28 leaves)

| ord | key | kind | expression | Counts, recurrence and transfer-matrix facts (each count list recomputed by an independent method) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 812 | `eab0fcab` | `Row` | `Domino tilings of a 2 x n strip` | `1, 1, 2, 3, 5, 8, 13, 21, 34, 55 (Fibonacci F_(n+1)); transfer matrix [[1,1],[1,0]]; GF 1/(1-x-x**2) (brute-force checked n <= 10)` |
| 813 | `c87a123e` | `Row` | `Domino tilings of a 3 x n strip` | `1, 0, 3, 0, 11, 0, 41, 0, 153, 0, 571; a_(2m) = 4*a_(2m-2) - a_(2m-4); with y = x**2 the even terms satisfy sum a_(2m)*y**m = (1-y)/(1-4*y+y**2) (brute-force checked n <= 10)` |
| 814 | `5632eb21` | `Row` | `Domino tilings of a 4 x n strip` | `1, 1, 5, 11, 36, 95, 281, 781, 2245, 6336; recurrence a_n = a_(n-1) + 5*a_(n-2) + a_(n-3) - a_(n-4); transfer matrix of size 16 reduced to 5 by symmetry (checked, recurrence verified to n = 9)` |
| 815 | `9e2cd7b4` | `Row` | `Domino tilings of a 5 x n strip` | `1, 0, 8, 0, 95, 0, 1183, 0, 14824 (zero for odd n since 5n is odd; brute-force checked)` |
| 816 | `0e5858a6` | `Row` | `Domino tilings of the m x n rectangle (square boards)` | `2 x 2: 2, 4 x 4: 36, 6 x 6: 6728 (computed); Kasteleyn-Temperley-Fisher product formula 2**(m*n/2)*prod_(j=1..m/2) prod_(k=1..n/2) (cos**2(pi*j/(m+1)) + cos**2(pi*k/(n+1))) for even m*n; 8 x 8: 12988816 (standard value)` |
| 817 | `d987d69f` | `Row` | `Kasteleyn product (numerical check of the formula)` | `prod_(j=1..ceil(m/2)) prod_(k=1..ceil(n/2)) 4*(cos(pi*j/(m+1))**2 + cos(pi*k/(n+1))**2) equals the tiling count for (m,n) = (2,2), (4,4), (4,5), (6,6), (2,7), (3,4) (checked to relative 1e-6); entropy per site tends to G/pi = 0.29156 (G Catalan's constant; standard)` |
| 818 | `29269c4f` | `Row` | `Tilings of a 2 x n strip by dominoes and 2 x 2 squares` | `1, 1, 3, 5, 11, 21, 43, 85, 171, 341 (Jacobsthal J_(n+1)); a_n = a_(n-1) + 2*a_(n-2) (brute-force checked)` |
| 819 | `1dc3edd8` | `Row` | `Tilings of a 1 x n strip by squares and dominoes` | `Fibonacci F_(n+1); with tiles of lengths in a set L the GF is 1/(1 - sum_(l in L) x**l)` |
| 820 | `7dae6611` | `Row` | `Tilings of a 3 x n board by 1 x 3 trominoes` | `1, 1, 1, 2, 3, 4, 6, 9, 13, 19 (brute-force computed); a_n = a_(n-1) + a_(n-3) (verified n <= 9)` |
| 821 | `52648410` | `Row` | `Independent sets of the path P_n` | `F_(n+2): 2, 3, 5, 8, 13, 21 (n = 1..6); transfer matrix [[1,1],[1,0]]; of the cycle C_n: trace of the n-th power = Lucas number L_n` |
| 822 | `fab48d31` | `Row` | `Independent sets of the cycle C_n (n >= 3)` | `Lucas numbers L_n = 4, 7, 11, 18, 29, 47, 76 (n = 3..9); checked by enumeration n <= 11` |
| 823 | `06e88d5b` | `Row` | `Matchings of the path P_n` | `F_(n+1) (matchings = independent edge sets = independent sets of the line graph, a path with n-1 vertices); Hosoya index` |
| 824 | `595aa270` | `Row` | `Independent sets of the ladder 2 x n` | `1, 3, 7, 17, 41, 99, 239 (n = 0..6; a_n = 2*a_(n-1) + a_(n-2), Pell-type; transfer matrix [[1,1],[1,0]] extended to states {empty, top, bottom} with matrix [[1,1,1],[1,0,1],[1,1,0]]; brute-force checked)` |
| 825 | `10c417ad` | `Row` | `Independent sets (hard squares) of the 3 x n grid` | `1, 5, 17, 63, 227, 827 (n = 0..5, brute force); transfer matrix on 5 admissible columns (000, 100, 010, 001, 101); growth rate per column tends to the hard-square entropy exp(kappa) (hard-square constant kappa = 1.50304808..., standard, unchecked)` |
| 826 | `cf4d80a1` | `Row` | `Proper k-colourings of the path P_n and cycle C_n` | `k*(k-1)**(n-1) and (k-1)**n + (-1)**n*(k-1) (chromatic polynomial; trace of the transfer matrix J - I); k = 3, n = 3..8: 6, 18, 30, 66, 126, 258 (cycle formula checked by enumeration n <= 7)` |
| 827 | `7ca9c866` | `Row` | `Proper 3-colourings of the ladder 2 x n` | `6*3**(n-1) (chromatic polynomial of the ladder k*(k-1)*(k**2-3*k+3)**(n-1) at k = 3; brute-force checked n <= 5)` |
| 828 | `cd0ed803` | `Row` | `Binary words with no run of three equal letters` | `2*F_(n+1): 2, 4, 6, 10, 16, 26, 42, 68 (n = 1..8; GF 2*x*(1+x)/(1-x-x**2)); brute-force checked n <= 9` |
| 829 | `29234973` | `Row` | `Binary words with no run of four equal letters` | `2, 4, 8, 14, 26, 48, 88, 162 (n = 1..8; tribonacci-type a_n = a_(n-1) + a_(n-2) + a_(n-3), n >= 5; brute-force checked n <= 8)` |
| 830 | `aa0a6020` | `Row` | `Binary words avoiding both 00 and 11` | `2 (alternating words only) for every n >= 1; transfer matrix with zero diagonal [[0,1],[1,0]], eigenvalues +-1` |
| 831 | `73d57788` | `Row` | `Goulden-Jackson cluster method` | `words over k letters avoiding the factor set B: 1/(1 - k*x - Cl(x)) with the cluster GF Cl(x) = sum over clusters of (-1)**(number of marked factors)*x**length; for a single factor it reduces to the Guibas-Odlyzko form c(x)/(x**m + (1-k*x)*c(x)) used above (checked for 010, 001, 0110, 0000, 0101)` |
| 832 | `fce8eecd` | `Row` | `Permutations avoiding 123 (equivalently any pattern of length 3)` | `Catalan numbers 1, 2, 5, 14, 42, 132, 429 (Knuth; brute-force checked n <= 7); avoiding two patterns of length 3 gives Fibonacci or 2**(n-1) or C(n,2)+1 families (Simion-Schmidt)` |
| 833 | `3dd2eb7f` | `Row` | `Permutations avoiding both 123 and 321` | `1, 2, 4, 4, 0, 0, ... by the Erdos-Szekeres theorem every permutation of length >= 5 contains a monotone subsequence of length 3 (checked n <= 6)` |
| 834 | `682e56e1` | `Row` | `Permutations avoiding 1324` | `counts 1, 2, 6, 23, 103, 513, 2762 (A061552); no closed formula, algebraic or D-finite GF is known and the exact growth rate is unknown (counts checked n <= 7)` |
| 835 | `e22906c1` | `Row` | `Permutations avoiding 1342` | `Bona: counts 1, 2, 6, 23, 103, 512, 2740 with algebraic GF (A022558); growth rate 8 (checked n <= 7)` |
| 836 | `67a2f003` | `Row` | `Permutations avoiding 1234` | `1, 2, 6, 23, 103, 513, 2761 (checked n <= 7); the GF is D-finite (Gessel 1990; statement from the literature, unchecked)` |
| 837 | `44960a48` | `Row` | `Transfer-matrix principle for strips` | `for a strip of width m and local rules, the count of length-n configurations is u**T*A**n*v with A of size <= (number of states) and GF a rational function of degree <= number of states (Cayley-Hamilton); the growth rate is the Perron root when A is irreducible and primitive` |
| 838 | `ef976be9` | `Row` | `Perron-Frobenius for transfer matrices` | `for a nonnegative irreducible aperiodic matrix A the spectral radius lambda is a simple eigenvalue with positive eigenvector and a_n = c*lambda**n*(1 + O(abs(mu/lambda)**n)); periodic (imprimitive) case: several eigenvalues of modulus lambda, counts oscillate (e.g. 3 x n dominoes with zeros for odd n)` |
| 839 | `a6ef2083` | `Row` | `Closed walks and cyclic structures` | `number of cyclic configurations of length n = trace(A**n) = sum of n-th powers of eigenvalues; necklaces then follow by Burnside: (1/n)*sum_(d\|n) phi(d)*trace(A**(n/d))` |


### Part P22 — WORKED RECURRENCES AND IDENTITY TABLES WITH VERIFIED CLOSED FORMS  (leaves 840..860)


#### P22.C01 Named recurrences with closed forms (each closed form checked against the recurrence for n < 40)  (leaves 840..860, 21 leaves)

| ord | key | kind | expression | Closed form (machine-checked by iterating the recurrence and comparing; the last three rows verified in exact rationals or integers) |
|---:|:---|:---|:---|:---|
| | | | **Linear recurrences with explicit solution** | |
| 840 | `4238c041` | `Row` | `s_n = s_(n-1) + n, s_0 = 0` | `closed form n(n+1)/2` |
| 841 | `e1db1253` | `Row` | `s_n = s_(n-1) + n**2, s_0 = 0` | `closed form n(n+1)(2n+1)/6` |
| 842 | `eab0cd24` | `Row` | `s_n = s_(n-1) + n**3, s_0 = 0` | `closed form (n(n+1)/2)**2` |
| 843 | `5865495c` | `Row` | `s_n = 2*s_(n-1) + 1, s_0 = 0` | `closed form 2**n - 1` |
| 844 | `0fa62bea` | `Row` | `s_n = 2*s_(n-1) + n, s_0 = 1` | `closed form 3*2**n - n - 2` |
| 845 | `eb1493bf` | `Row` | `s_n = 3*s_(n-1) - 2*s_(n-2), s_0 = 0, s_1 = 1` | `closed form 2**n - 1` |
| 846 | `b03528bc` | `Row` | `s_n = 4*s_(n-1) - 4*s_(n-2), s_0 = 1, s_1 = 4` | `closed form (n+1)*2**n` |
| 847 | `accb7d59` | `Row` | `s_n = 2*s_(n-1) - 2*s_(n-2), s_0 = 1, s_1 = 1 (complex roots 1+-i)` | `closed form 2**(n/2)*cos(n*pi/4)` |
| 848 | `f91fbe96` | `Row` | `s_n = s_(n-1) + 2*s_(n-2), s_0 = 0, s_1 = 1 (Jacobsthal)` | `closed form (2**n - (-1)**n)/3` |
| 849 | `5a89924b` | `Row` | `s_n = 5*s_(n-1) - 6*s_(n-2), s_0 = 2, s_1 = 5` | `closed form 2**n + 3**n` |
| 850 | `7f8ffa77` | `Row` | `s_n = s_(n-2) + 1 (period-2 drift), s_0 = s_1 = 0` | `closed form floor(n/2)` |
| 851 | `bba430f1` | `Row` | `s_n = s_(n-1) + s_(n-2) + 1, s_0 = 0, s_1 = 0` | `closed form F_(n+1) - 1` |
| 852 | `37f6b72b` | `Row` | `s_n = n*s_(n-1), s_0 = 1` | `closed form n!` |
| 853 | `4bd5a58c` | `Row` | `s_n = (2n-1)*s_(n-1), s_0 = 1` | `closed form (2n-1)!!` |
| 854 | `a4688a38` | `Row` | `s_n = s_(n-1) + C(n,2), s_1 = 0` | `closed form C(n+1,3)` |
| | | | **Combinatorial and averaging recurrences** | |
| 855 | `93224fe8` | `Row` | `D_n = n*D_(n-1) + (-1)**n, D_0 = 1 (derangements)` | `closed form round(n!/e), D_n = n!*sum (-1)**k/k!` |
| 856 | `e7cc2422` | `Row` | `T_n = T_(n-1) + T_(n-2) + T_(n-3), 0,0,1 (Tribonacci)` | `closed form dominant root 1.8393` |
| 857 | `f4c501a4` | `Row` | `s_n = 2*s_(n-1) + 3*s_(n-2), s_0 = 1, s_1 = 3` | `closed form 3**n` |
| 858 | `632dc156` | `Row` | `Catalan C_(n+1) = sum_(k<=n) C_k*C_(n-k), C_0 = 1` | `closed form C(2n,n)/(n+1)` |
| 859 | `4329dae4` | `Row` | `Bell B_(n+1) = sum_k C(n,k)*B_k, B_0 = 1` | `closed form Dobinski: e**(-1)*sum k**n/k!` |
| 860 | `000c9feb` | `Row` | `Quicksort average C_n = n - 1 + (2/n)*sum_(k<n) C_k, C_0 = 0` | `closed form 2(n+1)H_n - 4n` |


### Part P23 — FALLBACK AND APPROXIMATION METHODS: RECURRENCES AND GENERATING FUNCTIONS  (leaves 861..937)


#### P23.C01 Diagnosis: choosing a method when no catalog formula applies  (leaves 861..864, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 861 | `a7bb2001` | `Rule` | `Fallback Decision Tree for a Recurrence` | `Test in this order: (1) C-finite? check Hankel rank of the first 2d+4 terms or run Berlekamp-Massey (O(L**2)); (2) P-recursive? exact nullspace guessing with (r,d) increasing in r+d; (3) algebraic GF? guess a polynomial P(x,y) of bounded degrees; (4) D-algebraic? guess an algebraic ODE; (5) none of these: numerics (below) with rigorous error control; always verify any guess on at least 10 unused terms` |
| 862 | `db621e9d` | `Rule` | `Needed Number of Terms for Guessing` | `A recurrence of order r and degree d has (r+1)*(d+1) unknowns; require at least (r+1)*(d+1) + r + 5 terms for a reliable guess; for an algebraic series of x-degree a and y-degree b about (a+1)*(b+1) + 10 terms; for an ODE of order r and degree d about (r+1)*(d+1) + r + d + 5 terms; fewer terms produce spurious annihilators` |
| 863 | `83975dbe` | `Rule` | `Classification by Growth: Coefficient growth a_n ~ C*rho**(-n)*n**alpha with rational alpha indicates algebraic or D-finite; factorial growth (n!)**k and rational ratio s_(n+1)/s_n` | `n**k indicates P-recursive with irregular singularity; growth exp(c*sqrt n) (partitions) or exp(c*n**(2/3)) indicates a q-series or non-holonomic object; log-ratio tests: estimate rho from s_(n+1)/s_n with Richardson extrapolation in 1/n` |
| 864 | `91d66cbd` | `Rule` | `Ratio Test for Dominant Singularity with Error Model` | `For a_(n+1)/a_n = rho**(-1)*(1 + alpha/n + c/n**2 + ...) (typical of algebraic singularities) the sequence r_n = n*(a_(n+1)/a_n * rho - 1) tends to alpha; fitting with Richardson or Neville extrapolation in 1/n gives rho and alpha with error O(1/n**k) after k extrapolation steps (Domb-Sykes plot)` |


#### P23.C02 Numerical coefficient extraction: Cauchy integral, FFT and saddle point  (leaves 865..870, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 865 | `2c584c46` | `Rule` | `Cauchy Integral by FFT (Trapezoid on a Circle)` | `[z**n] f is approximated by (1/(N*r**n))*sum_(k=0..N-1) f(r*w**k)*w**(-k*n), w = e**(2*pi*i/N), which equals sum_(m>=0) a_(n+m*N)*r**(m*N): the aliasing error is dominated by a_(n+N)*r**N and decays like (r/rho)**N for r < rho (all N coefficients at cost O(N log N) with one FFT); machine-checked for f = z/(1-z-z**2) (rho = 0.618): relative error 1.3e-6 (r = 0.5, N = 64), 1.6e-14 (r = 0.5, N = 256), 5e-4 (r = 0.6, N = 256) as predicted by (r/rho)**N` |
| 866 | `f39de9b2` | `Rule` | `Radius Choice and Round-off in Cauchy Extraction` | `Round-off error is about eps*max_circle abs(f)/r**n relative to a_n while aliasing needs r small relative to rho: optimal r minimises max(eps*M(r)/r**n, (r/rho)**N*...) which for n-th coefficients of functions with polynomial growth is r ~ n/(n + N) times rho scale or the saddle point radius r_n with r*f'(r)/f(r) = n; for n >> 1 pick r from the saddle equation; for coefficients decaying rapidly (entire f) use r = r_n with N = O(sqrt n) points (Bornemann)` |
| 867 | `dd7ca059` | `Rule` | `Lyness-Moler and Bornemann Extraction` | `Bornemann's analysis: with r chosen such that the integrand is of moderate size the error of the trapezoid rule for analytic periodic integrands decays geometrically in N, giving 16 digits with N around 32-128 for functions analytic in a disc of radius > r by a constant factor; use complex arithmetic and f computed to full relative accuracy on the circle` |
| 868 | `1c0e77a6` | `Rule` | `Saddle-Point Evaluation of a Coefficient` | `For f entire with positive coefficients, [z**n] f ~ f(r)/(r**n*sqrt(2*pi*b(r))) with r the solution of r*f'(r)/f(r) = n and b(r) = r*a'(r), accurate with relative error O(1/n) and refinable by Gaussian-integral corrections of orders 1/n, 1/n**2 (Good's expansion); use when f is entire or the circle radius would be too small to resolve the coefficient size` |
| 869 | `ae5e292c` | `Rule` | `Large-Deviation and Tail Pitfalls in FFT Extraction` | `FFT extraction of a_n for n near N/2 is unreliable if the magnitude of the dynamic range a_0/a_n exceeds 1/eps because small coefficients are swamped by round-off of the large ones: use the circle radius r with r**n*a_n comparable to r**k*a_k for k near n (saddle radius), or extract with several radii and compare; failure diagnostic: coefficients change erratically when r changes` |
| 870 | `9813a267` | `Rule` | `Exact Integer Coefficients by Modular FFT and CRT` | `For f with integer coefficients and a recurrence or an explicit polynomial P/Q, compute [z**n] by Newton inversion of Q modulo several NTT-friendly primes and combine by CRT; cost O(M(n)) per prime and bit size known from growth rho**n (about n*log2(1/rho) bits)` |


#### P23.C03 Newton iteration and power series arithmetic  (leaves 871..876, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 871 | `f892d754` | `Rule` | `Newton Iteration for Power Series Reciprocal` | `G <- G*(2 - F*G) mod x**(2m): doubles the number of correct terms each step; total cost about 3*M(n) (K Brent-Kung: 2*M(n) using transforms reuse); with M(n) = O(n log n) via FFT this is O(n log n) for n terms; start with G = 1/f_0 (machine-checked doubling on a random integer series to 30 terms)` |
| 872 | `78ec455a` | `Rule` | `Newton Iteration for Implicit Series` | `To solve P(x,y) = 0 for y(x) with P_y(0,y_0) != 0 iterate y <- y - P(x,y)/P_y(x,y) mod x**(2m): quadratic convergence in the x-adic sense; computes algebraic GFs (Catalan, Motzkin) and D-finite series via Hensel lifting in O(M(n)) per iteration times the cost of evaluating P; for exp: g <- g*(1 + f - log g) costs about 4*M(n)-5*M(n) for n terms` |
| 873 | `57dae3c8` | `Rule` | `Series Composition and Reversion Algorithms` | `Brent-Kung composition F(G(x)) in O((n log n)**1.5)-ish via baby-step giant-step on powers of G (O(sqrt(n)*M(n)) ), improved to O(M(n)*log n) for G = exp, rational G or algebraic G; Kinoshita-Li (2024) compositional inverse and composition in O(M(n) log n) for arbitrary G in 2024; series reversion by Newton iteration needs O(M(n) log n) with the Kinoshita-Li composition or O(n**2) by Lagrange inversion on [w**(n-1)] phi**n` |
| 874 | `cfba0140` | `Rule` | `Power Series Exponential and Logarithm Costs` | `exp and log of a series with n terms in O(M(n)) (about 2M(n) to 4M(n) with Newton and the Bernstein/Bostan-Schost variants), power f**alpha via exp(alpha*log f); Miller's O(n**2) recurrence is faster for n below about 50-100 and is exact for rational alpha; machine-checked recurrences for alpha = 3, 1/2, -2/3` |
| 875 | `207759fc` | `Rule` | `Algebraic Series via Newton-Puiseux and Hensel Lifting` | `To expand an algebraic GF at a singular point apply the Newton polygon to find the leading exponent and coefficients, then Hensel-lift each branch; precision n costs O(n log n) operations after the first terms; the Kung-Traub-type lift works for quadratic and cubic equations with O(M(n)) cost` |
| 876 | `b7f7ad3e` | `Rule` | `Holonomic Series Expansion in O(n) Operations` | `The first n coefficients of a D-finite series with a recurrence of order r are computed in O(r*n) operations from the recurrence, exactly in rationals with growth in bit length; for ODE input convert to the recurrence first (the Stanley translation) and handle the leading coefficient zeros` |


#### P23.C04 Recurrence guessing, fast linear algebra and verification  (leaves 877..882, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 877 | `93221816` | `Rule` | `Fraction-Free and Modular Guessing` | `Exact nullspace computation over Q suffers coefficient explosion; use modular guessing: compute the nullspace modulo several word-size primes, reconstruct rationals by rational function/number reconstruction (half-gcd) and CRT, verify over Q on extra terms; cost O(N*U**2) per prime with U = (r+1)*(d+1) unknowns (machine-checked: all tables in this part were found by exact guessing with U <= 28)` |
| 878 | `a3e0f6d1` | `Rule` | `Guessing with Structured Matrices` | `The matrix of the guessing system has a block-Hankel/Toeplitz-like displacement structure for fixed (r,d): Beckermann-Labahn fraction-free solvers and Hermite-Pade approximants give O(U**2) or O(U**omega) cost; guess algebraic series by Hermite-Pade approximation of (1, y, y**2, ...)` |
| 879 | `b5302ac1` | `Rule` | `Order-Degree Trade-off Search Strategy` | `Search (r,d) by increasing r + d; for each pair solve the nullspace and stop at the first nonzero solution; when the nullspace dimension exceeds 1 several annihilators exist (their common right factor gives a lower-order operator); report the lowest-order operator among those found` |
| 880 | `0db60fd9` | `Rule` | `Verification of a Guessed Annihilator` | `A guess supported by (r+1)*(d+1) + k terms is correct with probability bounded by the absence of coincidences, not proven: prove it by deriving the recurrence from a certificate (creative telescoping, WZ), or by showing the series and the operator solution agree on r + (largest integer root of the leading polynomial) terms and that both are annihilated by the same operator` |
| 881 | `c963d645` | `Rule` | `False Guess Signature` | `Symptoms of spurious guesses: very large coefficients relative to the data, leading polynomial with many integer roots in the range of the data, solutions that change with N; mitigations: add terms, reduce (r,d), look for factorisation of the operator, check mod several primes` |
| 882 | `360ef033` | `Rule` | `Linear Complexity Test of Sequences over Z` | `Reduce modulo a large prime p and run Berlekamp-Massey on 2L+10 terms: a recurrence of order L over Z implies L_p <= L and generic equality; L_p < N/2 - 5 is strong evidence for a C-finite sequence (probability of coincidence about p**(-5)); reconstruct integer coefficients by lifting or CRT` |


#### P23.C05 Rigorous error bounds for series, coefficients and tails  (leaves 883..888, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 883 | `37e106a4` | `Rule` | `Cauchy Bounds for Coefficients and Tails` | `If f is analytic in abs(z) < R and max_(abs z = r) abs(f) = M(r) for r < R then abs(a_n) <= M(r)/r**n (Cauchy); the tail of a power series at x with abs(x) = t < r is bounded by M(r)*(t/r)**N/(1 - t/r); gives certified truncation orders N for sum a_n x**n` |
| 884 | `824e6a16` | `Rule` | `Majorant Series for Recurrence Tails` | `For a P-recursive sequence with a rigorous bound abs(s_n) <= A*rho**(-n)*n**beta (Mezzarobba-Salvy majorant series from the recurrence) the tail of the series at a point is bounded explicitly; Mezzarobba's NumGfun and the SageMath ore_algebra package compute such bounds and guarantee error enclosures for D-finite functions (arXiv 1607.01967)` |
| 885 | `d9649e6f` | `Rule` | `Rigorous Evaluation of D-finite Functions` | `Analytic continuation by the Chudnovsky-van der Hoeven method: expand at ordinary points along a path, bound the remainder by a majorant, propagate interval Taylor coefficients (transition matrices) through the ODE, and handle regular singular points by Frobenius expansions with bounds; cost O(M(n)*log n*...) bit operations for n digits per path step with n log n steps` |
| 886 | `5dd73ad3` | `Rule` | `Rigorous Bounds from Pade and Stieltjes Structure` | `If the series is a Stieltjes series then consecutive Pade approximants bracket the function: [n-1/n](x) <= f(x) <= [n/n](x) for x > 0 (or the reverse signs), giving rigorous two-sided error bounds without a priori derivatives; verify Stieltjes property by positivity of the Hankel determinants of both s_n and s_(n+1)` |
| 887 | `2c0f27b7` | `Rule` | `Interval Arithmetic for Recurrence Evaluation` | `Forward evaluation of P-recursive recurrences can be unstable (dominant solution contamination); rigorous interval enclosures need a stable direction: use backward (Miller) recurrence for minimal solutions and certify with the continued fraction/Perron-Pincherle theorem (see the difference equations fallback chapter on minimal solutions)` |
| 888 | `e83bee51` | `Rule` | `Certified Counting with Exact Integers` | `When an integer coefficient is required, prefer exact arithmetic: big-integer recurrence O(n) steps with bit length O(n), or modular CRT of small primes (p_i about 2**62) with total bits predicted from rho: n*log2(1/rho) + small safety margin; reject results unless two disjoint prime sets agree` |


#### P23.C06 Borel, Pade and other resummation of divergent or slowly convergent series  (leaves 889..896, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 889 | `006bf7ea` | `Rule` | `Borel Summation of Factorially Divergent Series` | `sum a_n x**n with a_n ~ n!*A**(-n) is Borel-summed as integral_0^inf e**(-t)*B(x*t) dt with B(t) = sum a_n*t**n/n!; valid when B has an analytic continuation to a neighbourhood of the positive real axis (no singularities on the Borel integration path); singularities of B at t_0 = A (Stokes lines) give non-perturbative ambiguities of size e**(-A/x)` |
| 890 | `1a46ff6e` | `Rule` | `Pade-Borel Resummation` | `Replace B(t) by a diagonal Pade approximant [N/N] of its Taylor series and integrate: sum_n n! x**n (Euler series) resums to e**(1/x)*E_1(1/x)/x with error decreasing geometrically in N for x > 0 because the series is Stieltjes; generically accuracy about e**(-c*N**(1/2)) (or better) from N coefficients; failure modes: Froissart doublets near the integration path, singularities on the positive axis, Stokes phenomena for x < 0` |
| 891 | `f9872e64` | `Rule` | `Shanks Transformation and Wynn Epsilon Algorithm` | `Shanks e_k(A_n) = det of Hankel-type ratio computed recursively by epsilon_(k+1)^(n) = epsilon_(k-1)^(n+1) + 1/(epsilon_k^(n+1) - epsilon_k^(n)); for partial sums of a power series it computes Pade approximants (epsilon_(2k)^(n) = [n+k/k]); costs O(N**2) and is unstable when differences nearly vanish (guard by a threshold and use high precision)` |
| 892 | `b5214425` | `Rule` | `Levin and Weniger Transformations` | `Levin u-transformation L_k^(n) = sum_j (-1)**j*C(k,j)*((n+j+b)**(k-1)/(n+k+b)**(k-1))*S_(n+j)/(omega_(n+j)) / (same with 1/omega) with remainder estimate omega_n = (n+b)*a_n (u-variant); sums logarithmically convergent series (zeta values) and factorially divergent series (Euler series with t-transform omega_n = a_n) to full precision; sensitive to round-off: loss of digits ~ the transform amplification (use 2-3x extended precision)` |
| 893 | `8a367099` | `Rule` | `Richardson Extrapolation on Series with Asymptotic Powers` | `If s_n = s + c_1/n + c_2/n**2 + ... then the k-th Richardson (Neville) tableau T_(k)(n) = sum_j (-1)**(k-j)*(n+j)**k*s_(n+j)/(j!*(k-j)!) has error O(n**(-k-1)); for s_n depending on factors 2**(-j) use Romberg-like weights; breaks down with log terms (use Bulirsch-Stoer rational extrapolation or Gauss-Pade variants)` |
| 894 | `c353262a` | `Rule` | `Euler Transformation for Alternating Series` | `sum (-1)**n a_n = sum_(k>=0) (-1)**k*Delta**k a_0/2**(k+1) converges geometrically when a_n is completely monotone; van Wijngaarden/Cohen-Villegas-Zagier acceleration achieves error about (3+sqrt 8)**(-n) = 5.828**(-n) for completely monotone a_n using Chebyshev polynomial weights (Cohen, Rodriguez Villegas, Zagier 2000)` |
| 895 | `c9a8f5fe` | `Rule` | `Pade Approximants from a Few Terms - Practical Rules` | `Use diagonal or near-diagonal [n/n], [n-1/n] from 2n terms; compute by solving the Toeplitz system with Levinson/Trench or via Berlekamp-Massey in O(n**2); remove spurious pole-zero pairs of residue below 10**(-8) times scale (Froissart doublets); use two neighbouring approximants to estimate error \|[n/n]-[n-1/n]\|; high-order Pade requires extended precision since the condition number grows exponentially in n` |
| 896 | `2823a1aa` | `Rule` | `Singularity Location by Pade and Differential Approximants` | `Poles of [n/n] converge to the nearest singularities; poles accumulate on branch cuts (Nuttall-Stahl); for algebraic singularities (1 - z/rho)**alpha fit with a first-order differential approximant (P_0*f' + P_1*f + P_2 = 0 solved from the coefficients) which gives rho and alpha with higher accuracy than ratio tests (Guttmann); the Dlog Pade method locates critical points of f from poles of f'/f` |


#### P23.C07 Fast evaluation of P-recursive sequences: binary splitting and baby-step giant-step  (leaves 897..904, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 897 | `e8de51f6` | `Rule` | `Binary Splitting for P-recursive Sequences` | `For s_(n+1) = (a(n)/b(n))*s_n with polynomial a, b of degree d: s_N = prod a(k)/prod b(k) computed by splitting [0,N) in halves, returning (P,Q) products: total cost O(M_int(N d log(N)) log N) bit operations, quasi-linear in the output size N d log N bits; an order-r recurrence uses r x r polynomial matrix products with extra factor r**omega` |
| 898 | `e482efaf` | `Rule` | `Binary Splitting Series Evaluation at Rational Points` | `sum_(n<N) s_n*x**n with s_n hypergeometric and x = p/q rational is computed to relative error 2**(-t) by binary splitting with O(M(t)*log**2 t) bit cost (Brent): the algorithm for e, pi (Chudnovsky: 14.18 digits per term) and zeta(3) (Apery) with N about t/(d*log t) terms; stop when the tail bound from ratio estimate < 2**(-t)` |
| 899 | `9be3b74b` | `Rule` | `Baby-Step Giant-Step for P-recursive N-th Term` | `To get the N-th term (or N! mod p) of a P-recursive sequence of order r mod a prime: with m = ceil(sqrt N) compute the matrix M(x) = product of m consecutive companion polynomial matrices as a polynomial in the shift variable, evaluate it at m points x = 0, m, 2m, ... by fast multipoint evaluation or Chudnovsky's shifted-evaluation trick, then multiply: O(sqrt(N)*M(...)) with cost O~(sqrt N) operations versus O(N) naive (Chudnovsky-Chudnovsky 1988; Bostan-Gaudry-Schost 2007 gave O(sqrt N log N) for N! mod p; Costa-Gerbicz-Harvey 2014 improved constant for factorial)` |
| 900 | `e9b005ec` | `Rule` | `Fast Factorial Modulo p` | `N! mod p for prime p is computed in O(sqrt(p)*log p) operations by evaluating the polynomial f(x) = (x+1)(x+2)...(x+m) at x = 0, m, 2m, ... (Strassen/BGS with Lagrange-basis shift of points, Costa-Gerbicz-Harvey 2014: O(sqrt(p)*log p) with a good constant), versus O(p) naive; Wilson's theorem makes (p-1)! = -1 a check` |
| 901 | `82306eab` | `Rule` | `P-recursive Evaluation Stability` | `For floating-point evaluation of s_N the forward recurrence loses accuracy when the wanted solution is the minimal one: the error grows like the ratio of dominant to wanted solution (e.g. Bessel J_n(x) upward for n > x); use backward recurrence (Miller), Olver's algorithm for exact normalisation, or exact rational arithmetic with truncation by binary splitting` |
| 902 | `263a3304` | `Rule` | `Bit Size Predictions for Integer Sequences` | `A C-finite integer sequence has bit size about N*log2(rho) for the dominant root rho; P-recursive hypergeometric sequences have log2 s_N ~ N*log2(N) type growth for factorial-like terms; use the prediction to choose the number and size of CRT primes or the working precision and to detect overflow (guard digits log2 N + 20)` |
| 903 | `ed87ab2c` | `Rule` | `Comparison of Costs for the N-th Term` | `Naive loop: O(N) ring operations; matrix binary powering for C-finite order d: O(d**omega log N); Fiduccia/Bostan-Mori: O(M(d) log N); P-recursive order r degree d at fixed precision: O(N) (naive), O~(sqrt(N)) (BSGS), O(M_int(N log N) log N) bit operations for exact integers (binary splitting); dense Taylor expansion of a D-finite function to n digits at a rational: O(M(n) log**2 n)` |
| 904 | `9394772e` | `Rule` | `Modular Reduction of P-recursive Sequences` | `s_N mod p for p much smaller than N: if the leading coefficient vanishes mod p the sequence may become periodic-like; use the P-recursive-to-automatic correspondence (Christol: algebraic series mod p are p-automatic) and the Lucas-type congruences; for factorials and binomials use Granville's generalisation of Lucas theorem to prime powers` |


#### P23.C08 Series methods: when exact methods fail  (leaves 905..909, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 905 | `caaa658f` | `Rule` | `Differentiable Approximation by Recurrences of Fixed Order` | `Fit an unknown sequence by a P-recursive model of small order and degree with least squares (noisy data): regularised nullspace (smallest singular vector of the guessing matrix); accept when the smallest singular value is below tolerance times the scaled data norm; verify out-of-sample prediction error; in noise the number of terms needed grows with the condition number of the Hankel-type matrix` |
| 906 | `32260c94` | `Rule` | `Prony and Matrix Pencil Methods for Noisy C-finite Data` | `For s_n = sum c_k*lambda_k**n + noise estimate the roots lambda_k as eigenvalues of the matrix pencil H_1 - lambda*H_0 built from Hankel matrices (H_0 = (s_(i+j)), H_1 = (s_(i+j+1))) of size L x L with L above the model order; use SVD truncation to the signal subspace (Kung, Hua-Sarkar, ESPRIT); condition number grows exponentially with the model order so use L between N/3 and N/2 and double precision for orders below 15` |
| 907 | `c09190bb` | `Rule` | `Asymptotic Fit by Richardson of Coefficient Ratios` | `To get the dominant behaviour of coefficients from n terms: estimate rho by Neville extrapolation of a_n/a_(n-1) in 1/n, then alpha from n*(rho*a_n/a_(n-1) - 1) and finally c by extrapolating a_n*rho**n*n**(-alpha); typical accuracy with 100 terms and rank-8 extrapolation is 6-10 digits; oscillating sign patterns require splitting the sequence by residue classes` |
| 908 | `11ed3b33` | `Rule` | `Asymptotic Expansion from the Differential Equation` | `For a D-finite F obtain the full asymptotic expansion of its coefficients from local solutions at the dominant singular points (Frobenius series) and transfer term by term (Flajolet-Odlyzko with local expansions): c_k*(1-z/rho)**(alpha+k) gives a relative correction of order n**(-k); the constants c_k beyond the leading come from the connection problem solved numerically by analytic continuation of the ODE (Mezzarobba)` |
| 909 | `b0d1ca15` | `Rule` | `Hybrid Exact-Numerical Coefficient Computation` | `Compute a few exact initial coefficients, bound the tail rigorously (Cauchy or majorant), then switch to the asymptotic expansion with explicit error bounds when n exceeds the crossover where the bound error < half the required digits; this is the standard certified method for large-index terms of combinatorial sequences` |


#### P23.C09 Stochastic and generating-function sampling methods  (leaves 910..912, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 910 | `10523bff` | `Rule` | `Boltzmann Samplers` | `A random combinatorial structure of approximate size n is generated by the Boltzmann sampler of its specification at parameter x < rho: sample component sizes from the GF-derived distributions (Poisson for SET, geometric for SEQ, logarithmic for CYC); expected size x*F'(x)/F(x) tuned to n by choosing x with x*F'/F = n, cost linear in size, and exact-size rejection costs a factor sqrt(n) for tree-like classes (Duchon-Flajolet-Louchard-Schaeffer)` |
| 911 | `2162ddd1` | `Rule` | `Recursive Method for Exact Uniform Sampling` | `Uniform generation of a structure of size n by the recursive method of Nijenhuis-Wilf and Flajolet-Zimmermann-Van Cutsem needs the counts a_k for k <= n (O(n**2) precomputation of coefficient tables) and then O(n log n) per sample; counts are computed exactly with big integers or with floating point with relative error kept below 1/n via a scaled GF at x = rho` |
| 912 | `e0ede14c` | `Rule` | `Monte Carlo Estimation of Coefficient Sums` | `When the counting sequence is available only through a sampler, estimate the ratio a_(n+1)/a_n by simple sampling or by multiple-histogram methods (Rosenbluth, PERM) with variance growing exponentially in n for self-avoiding structures; diagnostics: effective sample size and coefficient of variation of the weights` |


#### P23.C10 Approximation by simpler functions and cross-references  (leaves 913..918, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 913 | `ebbb33c5` | `Rule` | `Approximation by Rational Functions of GFs` | `When the GF has an essential or isolated structure that is not rational/algebraic/D-finite, approximate by a Pade or minimax rational function with the same dominant singularity; coefficients of the approximant are C-finite and match the true coefficients up to relative error controlled by the Pade remainder; see the functional approximation catalog for rational/minimax entries (cross-reference by name: Pade approximant, rational minimax)` |
| 914 | `adddf38d` | `Rule` | `Approximation by Truncated Series with Remainder Bounds: Truncate the GF at degree N and bound the tail by M(r)*(t/r)**N/(1 - t/r) from Cauchy; the cheapest rigorous method for entire or large-radius GFs; for singular GFs combine with analytic continuation maps (conformal mapping z` | `w to enlarge the effective radius of convergence, Euler or Moebius transformation of the variable)` |
| 915 | `4bfe292a` | `Rule` | `Conformal Mapping and Variable Transformation of Series` | `A series with a finite radius rho and a singularity on the positive axis only converges for x < rho; the map x = 4*y/(1+y)**2-type (Euler/Moebius) re-expands about 0 with a domain that includes the cut plane R minus [rho, inf): the transformed series converges for all x in the cut plane at geometric rate (3 - 2*sqrt 2)**n ~ 0.1716**n for Stieltjes functions at fixed x` |
| 916 | `9e372e62` | `Rule` | `Hypergeometric Transformations and Connection Formulas` | `Use Kummer, Pfaff and Euler transformations to move the argument into the convergence disc, and the connection formulas between the local solutions at 0, 1, inf of the hypergeometric ODE; for D-finite functions compute connection coefficients numerically by continuation along paths with certified error (NumGfun, ore_algebra)` |
| 917 | `94ebd4e7` | `Rule` | `q-Series Evaluation by Products and Truncation: Evaluate (q;q)_inf, theta and Eisenstein series for abs(q) < 1 by truncating products at the index where q**k < eps (cost O(log(1/eps)/log(1/abs(q))) multiplications); as abs(q)` | `1 use the modular transformation (Poisson summation: theta(e**(-pi*t)) = t**(-1/2)*theta(e**(-pi/t))) to map to abs(q') small; cost then O(1/sqrt eps)-free` |
| 918 | `39940f06` | `Rule` | `Partition Function Exact Evaluation` | `p(n) for huge n by the Hardy-Ramanujan-Rademacher series with O(sqrt n) terms evaluated with O(n**(1/2)) bits precision (Johansson 2012: p(10**20) computed in a few minutes), or by the Euler pentagonal recurrence in O(n**1.5) additions for all p(0..n); compare the exact first terms to certify the floating-point rounding (rounding to nearest integer is valid once error < 1/2)` |


#### P23.C11 Certification, failure modes and diagnostics  (leaves 919..922, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 919 | `1fe8a92b` | `Rule` | `Diagnostics for Divergent Series Resummation` | `Signs of failure: Pade poles on the positive real axis (Stieltjes violation), Hankel determinants of the Borel coefficients changing sign, resummed values depending on N beyond the claimed error; the genuine Borel sum exists only if the Borel transform has no singularity on the integration ray, otherwise take lateral sums and an average (median summation)` |
| 920 | `e6b897c1` | `Rule` | `Condition Numbers of Hankel and Pade Systems` | `The Hankel matrix of moments s_n of a measure on an interval has condition number growing like exp(c*n) (Hilbert matrix: about 3.5**(n)*...), so solving for Pade or orthogonal polynomial coefficients from moments loses n*log10(3.5)-ish digits (Gautschi); use modified moments (Chebyshev moments), Stieltjes/Lanczos procedures or exact rational arithmetic` |
| 921 | `ea21d2e2` | `Rule` | `Backward Stability of Berlekamp-Massey over R` | `BM over the reals is numerically unstable because it makes exact zero-tests on discrepancies; use thresholds relative to the data scale, or use a Hankel SVD / Prony method; over finite fields and Q exact arithmetic BM has no stability issue and only the cost O(L**2) matters` |
| 922 | `29f0f063` | `Rule` | `Unified Failure Checklist` | `Before trusting a recurrence/GF result: (1) verify on unused terms; (2) cross-check by a second method (e.g. Cauchy FFT against recurrence at one index); (3) check growth rate rho against the nearest singularity; (4) check the sign of coefficients when positivity is expected; (5) for floating point, compare working precision and doubled precision; (6) for rigorous results use interval or exact arithmetic` |


#### P23.C12 Further fallback methods for coefficients, composition and unknown generating functions  (leaves 923..937, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 923 | `7230c7c7` | `Rule` | `Cauchy Radius Selection and Aliasing` | `extracting [z**n] f by N equispaced samples on \|z\| = r returns sum_(k>=0) a_(n+k*N)*r**(k*N); choose r near the saddle radius minimising M(r)/r**n (M(r) = max \|f\| on the circle) and N > n + log(1/eps)/log(rho/r) with rho the radius of convergence, so the aliasing error is below eps relative to a_n*r**n; cancellation costs a factor M(r)/(abs(a_n)*r**n) of precision (statement standard, unchecked here)` |
| 924 | `d42dc58c` | `Rule` | `Bostan-Mori Coefficient Halving` | `[x**N] P(x)/Q(x) of degree d by repeated Q(x)*Q(-x) = V(x**2) halving N; cost O(M(d)*log N) operations (O(d*log d*log N) with FFT), constants about half of the Fiduccia matrix-power method; works over any ring and gives N-th terms of C-finite sequences mod m with N of thousands of digits` |
| 925 | `c8bcb058` | `Rule` | `Kitamasa and Fiduccia Polynomial Method` | `x**N mod the characteristic polynomial computed by square-and-reduce costs O(M(d)*log N) with fast reduction; for small d (d <= 20) plain d**2*log N is faster than any FFT variant` |
| 926 | `a23969d0` | `Rule` | `Brent-Kung Composition` | `A(B(x)) mod x**n by baby-step giant-step on powers of B costs about sqrt(n) multiplications of length-n series plus one sqrt(n) x sqrt(n) matrix product (Brent-Kung 1978); practical default for composition below n of about 10**4` |
| 927 | `9b966781` | `Rule` | `Near-Linear Power Series Composition` | `Kinoshita-Li (2024) compute A(B(x)) mod x**n in O(M(n)*log n) operations by power projection; with it reversion and Lagrange inversion also cost O(M(n)*log n) (statement from the literature, not implemented or checked here)` |
| 928 | `66e0a7bc` | `Rule` | `Lagrange Inversion by Power Projection` | `[x**n] H(f**(-1)) = (1/n)*[x**(n-1)] H'(x)*(x/f(x))**n evaluated for a single n costs one series power (O(M(n)) through log/exp) instead of a full reversion; use it when only one coefficient is needed` |
| 929 | `b03f68bb` | `Rule` | `Newton-Hensel Lifting for Algebraic Series` | `for P(x,y) = 0 with P_y(0,y0) != 0 the iteration y <- y - P(x,y)/P_y(x,y) mod x**(2m) doubles the correct terms; cost O(M(n)*d) with d the degree of P in y, and the first n coefficients of an algebraic series are obtained without the closed form` |
| 930 | `11d1e41a` | `Rule` | `Hermite-Pade Guessing of Algebraic and D-Finite Series` | `find polynomials p_0..p_d of degree <= e with sum p_i(x)*f(x)**i = O(x**N) (algebraic) or sum p_i(x)*f**(i)(x) = O(x**N) (D-finite) by a nullspace of size (d+1)*(e+1); need N > (d+1)*(e+1) + margin extra terms to certify, otherwise the relation is spurious` |
| 931 | `85f5c512` | `Rule` | `Domb-Sykes and Richardson Extrapolation of Coefficients` | `for a_n ~ c*rho**(-n)*n**(alpha-1)*(1 + c1/n + ...) the ratios r_n = a_(n+1)/a_n = (1/rho)*(1 + (alpha-1)/n + O(1/n**2)); plot r_n against 1/n (Domb-Sykes) and apply Richardson (Bender-Richmond-Wormald) to read rho and alpha; fails when two singularities of equal modulus oscillate the ratios` |
| 932 | `0d459f11` | `Rule` | `Differential Approximants for Singular Behaviour` | `fit f from many terms by a first-order ODE with polynomial coefficients P(x)*f' = Q(x)*f + R(x); the singularity position and exponent are read from the zeros of P and the residue Q/P', robust for non-algebraic singularities such as logarithms (Guttmann-Joyce)` |
| 933 | `20afb01d` | `Rule` | `Lindstrom-Gessel-Viennot Lemma` | `the number of families of vertex-disjoint paths from sources a_i to sinks b_j in an acyclic graph equals det(e(a_i,b_j)) with e the path counts; reduces many counting problems with non-intersection conditions (plane partitions, tilings, tableaux) to a Hankel or binomial determinant` |
| 934 | `ffda056e` | `Rule` | `Corner Transfer Matrix and DMRG for Wide Strips` | `when the strip width makes the transfer matrix too large (more than about 10**6 states) compute the dominant eigenpair by Lanczos or Arnoldi on the sparse matrix, or use Baxter's corner transfer matrix recursion; finite-size scaling in the width then extrapolates the entropy per site (method statement, unchecked)` |
| 935 | `3314276a` | `Rule` | `Interval and Ball Arithmetic for Series` | `carry each coefficient as a ball [mid +- rad] (Arb) with a majorant tail bound sum_(k>N) abs(a_k)*r**k <= M*(r/R)**(N+1)/(1 - r/R); P-recursive tails use Mezzarobba majorant series so the enclosure of a_n and of f(x) is rigorous (statement from the literature)` |
| 936 | `39443889` | `Rule` | `Kronecker Substitution for Bivariate Series: a bivariate truncated product in x (degree < n) and y (degree < m) is one univariate product after x` | `x, y -> x**(2*n-1); costs O(M(n*m)) with FFT and avoids dense 2D transforms, but doubles the length so memory is 2*n*m coefficients` |
| 937 | `b72b9d90` | `Rule` | `Determinant and Pfaffian Fallback for Matching Problems` | `when a transfer matrix is infeasible, the number of perfect matchings of a planar graph is the Pfaffian of a Kasteleyn-oriented skew matrix (cost O(n**3) or O(n**1.5) by nested dissection for planar graphs); non-planar graphs need the permanent (#P-hard) and use Ryser O(2**n*n) or sampling` |


# 17. REGENERATION
Rebuild `.vrecgf` from `recurrence-relations-generating-functions.md` whenever the embedded SHA-256 (§16.3) changes.
