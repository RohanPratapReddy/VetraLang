# SOLVE TREE CONTAINER — `SolveTree` (`$std::tree::solve`) : A FROZEN, ASYNC-ACCESSIBLE ROOT-FINDING & EQUATION-SOLVING TREE OVER `solve.md`

- **NOTE**: New **sub-namespace member** `$std::tree::solve` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc` tree suite.
- **NOTE**: Its leaves are **exactly the 1544 entries** of [`solve.md`](./solve.md) (1360 table rows + 184 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a scalar equation, polynomial, transcendental relation, or nonlinear system `F(x) = 0`, what are its real/complex/certified roots, multiplicity, and exact or iterative solver?"*

```mermaid
flowchart LR
    CAT["solve.md<br/>(1544 entries)"] --> BLD["SolveTreeBuilder"] --> BIN[".vsol (mmap, CRC32C)"] --> TREE["SolveTree"] --> EMIT["RootSolver / AlgebraicEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **8 Parts**, **41 Chapters**, **87 Groups**, **1544 Leaves** (184 rules + 1360 rows), **137 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **25612 B (~25.0 KiB)**; Cold (Tier 4) = 16N: 24704 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: SolveKind : u8 { PolynomialRadical = 0, NumericBracket = 1, NewtonHouseholder = 2, TranscendentalW = 3, SystemNewtonGroebner = 4, ComplexSimultaneous = 5, IntervalCertified = 6, AsymptoticPuiseux = 7 }
$struct: SolveLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: SolveBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: SolveLeafCold { u32 lhs_str_off; u32 rhs_str_off; u32 source_line; u16 flags; u8 domain_tag; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, EMISSION & `.vsol` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`SolveEpochGuard`); `.vsol` magic `"VSOL"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8271..E8278`)
```vetra
$struct: $state_solvetree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_solvetree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_solvetree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_solvetree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_solvetree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_solvetree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_solvetree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "solve_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_solvetree_empty;
    $transition: ($from <- &$state_solvetree_empty,          $to <- &$state_solvetree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_solvetree_ingesting; }
    $transition: ($from <- &$state_solvetree_ingesting,      $to <- &$state_solvetree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_solvetree_canonicalizing; }
    $transition: ($from <- &$state_solvetree_canonicalizing, $to <- &$state_solvetree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_solvetree_phf_building; }
    $transition: ($from <- &$state_solvetree_phf_building,   $to <- &$state_solvetree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_solvetree_frozen_ready; }
    $transition: ($from <- &$state_solvetree_empty,          $to <- &$state_solvetree_mmap_readonly,  $guard <- (bin_opened == true))             { $current_state <- &$state_solvetree_mmap_readonly; }
    $transition: ($from <- &$state_solvetree_mmap_readonly,  $to <- &$state_solvetree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_solvetree_corrupted; }
}
$struct: SolveRuleNotFound        { u32 code <- 8271u; str error_id <- "E8271"; str head; str message; }
$struct: SolveDomainViolation     { u32 code <- 8272u; str error_id <- "E8272"; u32 leaf; str detail; str message; }
$struct: SolveCatalogCorruptError { u32 code <- 8278u; str error_id <- "E8278"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, SolveKind },
    $struct: { SolveLeafHot, SolveBranchRecord, SolveLeafCold,
               $state_solvetree_empty, $state_solvetree_ingesting, $state_solvetree_canonicalizing, $state_solvetree_phf_building, $state_solvetree_frozen_ready, $state_solvetree_mmap_readonly, $state_solvetree_corrupted,
               SolveRuleNotFound, SolveDomainViolation, SolveCatalogCorruptError },
    $stmac:  { solve_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`partial-fractions.md`](../../partial-fractions/partial-fractions.md), [`factor-expand.md`](../factor-expand/factor-expand.md), [`solve.md`](./solve.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Polynomial Radicals, Bracketing, Newton/Halley, Transcendental & Systems)** | 0 | 30 | 30 |
| P01.C01 | Core Root-Finding Theorems & Iterative Laws | 0 | 12 | 12 |
| P01.C02 | Solve & Roots Table | 12 | 30 | 18 |
| **P02** | **CERTIFIED INTERVAL, COMPLEX SIMULTANEOUS, SYMBOLIC & ASYMPTOTIC ROOT-FINDING** | 30 | 42 | 12 |
| P02.C01 | Advanced Root-Finding Theorems | 30 | 35 | 5 |
| P02.C02 | Advanced Solve Table | 35 | 42 | 7 |
| **P03** | **LINEAR SYSTEMS, LEAST SQUARES, QUADRATIC TO QUINTIC EQUATIONS, ROOT BOUNDS, ROOT-FINDING TOOLS & STABILITY CRITERIA** | 42 | 235 | 193 |
| P03.C01 | Core Rules | 42 | 86 | 44 |
| P03.C02 | Linear Systems & Least Squares Table | 86 | 128 | 42 |
| P03.C03 | Polynomial Equations Table | 128 | 190 | 62 |
| P03.C04 | Root Counting, Root Bounds & Root-Finding Algorithm Table | 190 | 235 | 45 |
| **P04** | **RATIONAL, RADICAL & ABSOLUTE-VALUE EQUATIONS, INEQUALITIES, EXPONENTIAL/LOGARITHMIC/LAMBERT W, TRIGONOMETRIC AND HYPERBOLIC EQUATIONS** | 235 | 514 | 279 |
| P04.C01 | Core Rules | 235 | 249 | 14 |
| P04.C02 | Rational, Radical & Absolute-Value Equation Table | 249 | 303 | 54 |
| P04.C03 | Exponential, Logarithmic & Lambert W Equation Table | 303 | 367 | 64 |
| P04.C04 | Numerical Solutions of Standard Transcendental Equations | 367 | 413 | 46 |
| P04.C05 | Trigonometric Equation Solution Table | 413 | 493 | 80 |
| P04.C06 | Hyperbolic & Mixed Trigonometric-Exponential Equation Table | 493 | 514 | 21 |
| **P05** | **NONLINEAR SYSTEMS, POLYNOMIAL SYSTEMS, SCALAR ROOT-FINDING METHODS WITH CONVERGENCE ORDERS, FIXED POINTS AND CONDITIONING** | 514 | 614 | 100 |
| P05.C01 | Core Rules | 514 | 542 | 28 |
| P05.C02 | Systems of Nonlinear Equations Table | 542 | 574 | 32 |
| P05.C03 | Scalar Root-Finding Methods and Convergence Orders Table | 574 | 614 | 40 |
| **P06** | **DIOPHANTINE & NUMBER-THEORETIC EQUATIONS, CONGRUENCES, PELL EQUATIONS, QUADRATIC RESIDUES, DISCRETE LOGARITHMS & FUNCTIONAL EQUATIONS** | 614 | 1003 | 389 |
| P06.C01 | Core Rules | 614 | 646 | 32 |
| P06.C02 | Linear Diophantine Equations & Congruences Table | 646 | 706 | 60 |
| P06.C03 | Quadratic Residues, Primitive Roots & Discrete Logarithm Table | 706 | 788 | 82 |
| P06.C04 | Special Diophantine Equations Table | 788 | 941 | 153 |
| P06.C05 | Functional Equation Solutions Table | 941 | 986 | 45 |
| P06.C06 | Recurrence Relations Solving Table | 986 | 1003 | 17 |
| **P07** | **INEQUALITY SOLVING TECHNIQUES & OPTIMIZATION AS EQUATION SOLVING** | 1003 | 1120 | 117 |
| P07.C01 | Core Rules | 1003 | 1024 | 21 |
| P07.C02 | Inequality Solving Techniques Table | 1024 | 1075 | 51 |
| P07.C03 | Optimization as Equation Solving Table | 1075 | 1120 | 45 |
| **P08** | **INTEGRAL, MATRIX AND DIFFERENTIAL EQUATIONS, BOOLEAN/SAT SOLVING, SYMBOLIC SOLVING ALGORITHMS & ML/ENGINEERING SOLVERS** | 1120 | 1544 | 424 |
| P08.C01 | Core Rules | 1120 | 1147 | 27 |
| P08.C02 | Integral Equations Table | 1147 | 1170 | 23 |
| P08.C03 | Matrix, Boolean & Differential Equation Table | 1170 | 1227 | 57 |
| P08.C04 | Symbolic Solving Algorithms and ML/Engineering Solvers Table | 1227 | 1271 | 44 |
| P08.C05 | Fallback Diagnosis - Which Solver Fills Which Gap (spot-checked in pure Python) | 1271 | 1295 | 24 |
| P08.C06 | Scalar Root Finding - Bracketing Methods That Beat Bisection | 1295 | 1312 | 17 |
| P08.C07 | Scalar Root Finding - Open and High-Order Methods | 1312 | 1337 | 25 |
| P08.C08 | Polynomial Roots - Simultaneous Iterations, Eigenvalue and Certified Isolation | 1337 | 1369 | 32 |
| P08.C09 | Nonlinear Systems - Newton Family, Quasi-Newton and Globalization | 1369 | 1401 | 32 |
| P08.C10 | Linear Systems - Direct, Iterative, Preconditioned and Mixed-Precision Fallbacks | 1401 | 1447 | 46 |
| P08.C11 | Polynomial Systems - Algebraic and Certified Methods | 1447 | 1466 | 19 |
| P08.C12 | Transcendental Equations - Special Function and Series Fallbacks | 1466 | 1487 | 21 |
| P08.C13 | Diophantine, Modular and Lattice Methods | 1487 | 1504 | 17 |
| P08.C14 | Inequalities, Optimization-Based Solving and Embedded Solving | 1504 | 1524 | 20 |
| P08.C15 | Stopping Criteria, Orders, Costs and Failure Diagnostics | 1524 | 1544 | 20 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `solve.md`, 1813 lines, SHA-256 `5c4cd0050d3ab9a51c9725886d417c618512b1e71c90b09d477834ff13e04699` |
| Table rows parsed | 1360 |
| Rule lines parsed | 184 |
| **Leaves emitted below** | **1544** |
| Source pipe-lines accounted for | 1502 = 1360 rows + 184 rule rows + 33 header rows + 33 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1544 of 1544 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Polynomial Radicals, Bracketing, Newton/Halley, Transcendental & Systems)  (leaves 0..29)


#### P01.C01 Core Root-Finding Theorems & Iterative Laws  (leaves 0..11, 12 leaves)

> Scope: Exhaustive catalog of equation solving and root-finding: linear systems (Gauss, LU, Cramer, Rouche-Capelli, least squares, pseudoinverse, iterative methods), algebraic polynomials (quadratic, cubic, quartic radicals, Abel-Ruffini unsolvability, Galois criteria, Tschirnhaus/Bring-Jerrard, elliptic and hypergeometric quintic solutions), real root isolation and counting (IVT, Rational Root, Descartes, Budan-Fourier, Sturm), root bounds (Cauchy, Fujiwara, Lagrange, Kojima, Gershgorin, Mahler measure), stability criteria (Routh-Hurwitz, Schur-Cohn, Jury), rational/radical/absolute-value equations and inequalities, exponential/logarithmic/Lambert W equations, trigonometric, inverse-trigonometric and hyperbolic equations, iterative scalar solvers with convergence orders (bisection, secant, Brent, Newton, Halley, Householder, Muller, Steffensen, fixed-point, Aitken), transcendental equations, nonlinear and polynomial systems (Newton, Broyden, Groebner/resultants, homotopy, BKK, Krawczyk), complex simultaneous solvers (Durand-Kerner, Aberth-Ehrlich, Jenkins-Traub, companion QR), Diophantine and number-theoretic equations (linear Diophantine, Pell, Pythagorean, sums of squares, Frobenius, CRT, quadratic residues, discrete logarithms, Egyptian fractions), functional equations (Cauchy, Jensen, d'Alembert, Gamma, Schroder/Abel/Boettcher), recurrences, inequality-solving techniques (AM-GM, Cauchy-Schwarz, Jensen, Schur, Muirhead, SOS), optimization-as-solving (KKT, Lagrange, LCP, proximal operators, ADMM), integral/matrix/differential equation solving (Volterra, Fredholm, Abel, Wiener-Hopf, Sylvester, Lyapunov, Riccati), Boolean/XOR/SAT algebraic solving, symbolic solving algorithms (CAD, quantifier elimination, Risch, solvability by radicals) and ML/engineering solvers (implicit layers, deep equilibrium models, Newton-Krylov, calibration, ridge/ADMM subproblems).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `bf4ac1b3` | `Rule` | `Fundamental Theorem of Algebra` | `every non-constant degree-n polynomial in C[x] has exactly n roots in C counted with multiplicity` |
| 1 | `5e430d01` | `Rule` | `Intermediate Value Theorem (IVT)` | `f continuous on [a,b] with f(a)*f(b) < 0 => exists root c in (a, b)` |
| 2 | `f783d1c1` | `Rule` | `Rational Root Theorem` | `integer polynomial sum a_k*x**k = 0 => any rational root p/q (gcd=1) satisfies p \| a_0 and q \| a_n` |
| 3 | `20757ddd` | `Rule` | `Descartes' Rule of Signs` | `number of positive real roots <= sign changes of coefficients (difference is even)` |
| 4 | `47978f85` | `Rule` | `Vieta's Formulas` | `for monic prod(x - r_i) = sum (-1)**k * e_k * x**(n-k), elementary symmetric e_k = (-1)**k * a_(n-k)/a_n` |
| 5 | `28319d66` | `Rule` | `Sturm's Theorem` | `sign-variation difference V(a) - V(b) of Sturm chain gives exact count of distinct real roots in (a, b]` |
| 6 | `3d94d9f9` | `Rule` | `Banach Fixed-Point Theorem` | `x_(k+1) = g(x_k) converges linearly to unique root if abs(g'(x)) <= L < 1 on closed interval` |
| 7 | `cd121092` | `Rule` | `Bisection Method` | `halves bracket [a,b] with f(a)*f(b)<0; guaranteed linear convergence, error <= (b-a)/2**(k+1)` |
| 8 | `9dec97d1` | `Rule` | `Newton-Raphson Method` | `x_(k+1) = x_k - f(x_k)/f'(x_k); quadratic convergence for simple roots, linear for multiplicity m (modify: - m*f/f')` |
| 9 | `683f91ab` | `Rule` | `Secant & Brent's Method` | `secant order phi = (1+sqrt(5))/2; Brent combines bisection, secant & inverse quadratic interpolation (guaranteed + superlinear)` |
| 10 | `8fe52652` | `Rule` | `Halley's & Householder's Methods` | `Halley (cubic): x_(k+1) = x_k - 2*f*f'/(2*(f')**2 - f*f''); Householder order d+1 via (1/f)**(d)` |
| 11 | `90c6eb4e` | `Rule` | `Argument Principle & Rouche's Theorem` | `(1/(2*pi*i)) * oint (f'/f) dz = N - P; abs(g) < abs(f) on dD => f and f+g have same root count in D` |


#### P01.C02 Solve & Roots Table  (leaves 12..29, 18 leaves)

| ord | key | kind | expression | roots / solver method |
|---:|:---|:---|:---|:---|
| | | | **Polynomial Equations (Exact Radicals & Beyond)** | |
| 12 | `db4f6c53` | `Row` | `Linear a*x + b = 0 (a != 0)` | `x = -b / a` |
| 13 | `850a5e30` | `Row` | `Quadratic a*x**2 + b*x + c = 0` | `x = (-b +- sqrt(b**2 - 4*a*c)) / (2*a); stable Citardauq: 2*c / (-b -+ sgn(b)*sqrt(D))` |
| 14 | `4e8dc678` | `Row` | `Depressed cubic t**3 + p*t + q = 0 (Cardano)` | `t = cbrt(-q/2 + sqrt((q/2)**2 + (p/3)**3)) + cbrt(-q/2 - sqrt((q/2)**2 + (p/3)**3))` |
| 15 | `307fab5d` | `Row` | `Cubic casus irreducibilis (4*p**3 + 27*q**2 < 0)` | `3 real roots: t_k = 2*sqrt(-p/3)*cos((1/3)*acos((3*q/(2*p))*sqrt(-3/p)) - 2*pi*k/3), k=0,1,2` |
| 16 | `6c34325f` | `Row` | `Quartic a*x**4 + b*x**3 + c*x**2 + d*x + e = 0 (Ferrari)` | `depress via x = t - b/(4*a), solve resolvent cubic for y, factor into two quadratics` |
| 17 | `5803314a` | `Row` | `Quintic & higher degree n >= 5 (Abel-Ruffini)` | `no general radical formula (S_n unsolvable); Bring-Jerrard x**5 + x + a = 0 via Bring radicals / hypergeometric` |
| 18 | `167b3820` | `Row` | `Cyclotomic x**n - 1 = 0` | `x_k = e**(2*pi*i*k/n) for k = 0..n-1` |
| 19 | `a523ea07` | `Row` | `Palindromic / reciprocal polynomial a_k = a_(n-k)` | `substitute u = x + 1/x to halve degree` |
| | | | **Transcendental & Special Equations** | |
| 20 | `2c4eb490` | `Row` | `Lambert W equation x * e**x = y` | `x = W_k(y) (principal branch W_0 for y >= -1/e; W_(-1) for -1/e <= y < 0)` |
| 21 | `28ea5fa0` | `Row` | `Exponential-linear a**x = b*x + c` | `reduce via substitution to Lambert W_k` |
| 22 | `34fd150b` | `Row` | `Trigonometric sin(x) = a (abs(a) <= 1)` | `x = (-1)**k * asin(a) + pi*k (k in Z)` |
| 23 | `47210d52` | `Row` | `Trigonometric cos(x) = a (abs(a) <= 1)` | `x = +- acos(a) + 2*pi*k (k in Z)` |
| 24 | `65fc70e1` | `Row` | `Fixed-point cos(x) = x` | `unique real root Dottie number ~ 0.7390851332...` |
| 25 | `9730bbd4` | `Row` | `Bessel / waveguide tan(x) = x` | `transcendental roots via Newton with asymptotic seed (n + 1/2)*pi - 1/((n+1/2)*pi)` |
| | | | **Systems of Equations** | |
| 26 | `4cbba9bf` | `Row` | `Linear system A*x = b (square invertible)` | `x = A**(-1)*b via LU with partial pivoting (or QR / SVD if ill-conditioned)` |
| 27 | `b7b5b04e` | `Row` | `Nonlinear system F(x) = 0 (F: R**n -> R**n)` | `Newton: J_F(x_k)*dx = -F(x_k), x_(k+1) = x_k + alpha*dx (line search / trust region)` |
| 28 | `99eb29b8` | `Row` | `Quasi-Newton Broyden method` | `rank-1 secant update B_(k+1) = B_k + ((dF - B_k*dx)*dx^T)/(dx^T*dx)` |
| 29 | `ac18b4e8` | `Row` | `Polynomial system f_1(x)=0, ..., f_m(x)=0` | `Groebner basis (Buchberger) triangularizes system; Bezout bound <= prod deg(f_i)` |


### Part P02 — CERTIFIED INTERVAL, COMPLEX SIMULTANEOUS, SYMBOLIC & ASYMPTOTIC ROOT-FINDING  (leaves 30..41)


#### P02.C01 Advanced Root-Finding Theorems  (leaves 30..34, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 30 | `8ca1cec7` | `Rule` | `Companion Matrix Eigenvalue Equivalence` | `roots of monic p(x) equal eigenvalues of its n x n Frobenius companion matrix C(p)` |
| 31 | `0cb64ad1` | `Rule` | `Resultant Elimination Criterion` | `f(x)=0 and g(x)=0 share a common root <=> Res(f, g) = det(Sylvester(f, g)) = 0` |
| 32 | `9fa8c2e8` | `Rule` | `Krawczyk / Interval Newton Operator` | `N(X) = m(X) - f(m(X))/F'(X); N(X) subset int(X) certifies unique root in interval X` |
| 33 | `2c4c464f` | `Rule` | `Homotopy Continuation Principle` | `track roots of H(x,t) = (1-t)*G(x) + t*F(x) = 0 from known start system G(x)=0 as t: 0->1` |
| 34 | `e46fdd18` | `Rule` | `Newton-Puiseux Theorem` | `roots y(x) of F(x, y) = 0 near singular point admit fractional power series sum c_k * x**(k/m)` |


#### P02.C02 Advanced Solve Table  (leaves 35..41, 7 leaves)

| ord | key | kind | expression | method / guarantee |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 35 | `d2e208cf` | `Row` | `All complex roots of p(z) simultaneously` | `Aberth-Ehrlich (cubic) or Weierstrass-Durand-Kerner iteration` |
| 36 | `4792a8e3` | `Row` | `Real quadratic factors without complex arithmetic` | `Bairstow's method extracts (x**2 + u*x + v) iteratively` |
| 37 | `3978fcf9` | `Row` | `Certified root enclosure in R**n` | `Interval Newton / Krawczyk fixed-point verification` |
| 38 | `8463e70c` | `Row` | `Wilkinson ill-conditioned polynomial prod_(k=1..20) (x - k)` | `condition number blows up in monomial basis; use Chebyshev/orthogonal basis or extended precision` |
| 39 | `e73f2a03` | `Row` | `Large-scale sparse nonlinear F(x) = 0` | `Newton-Krylov (GMRES with Jacobian-vector products J*v)` |
| 40 | `020fb43d` | `Row` | `Derivative-free noisy scalar root` | `Nelder-Mead / Golden-section on abs(f) or Steffensen's Aitken-accelerated fixed point` |
| 41 | `33058af5` | `Row` | `Singularly perturbed eps*x**3 + x - 1 = 0` | `regular root x ~ 1 + O(eps); singular roots x ~ +- i*eps**(-1/2) (Newton polygon)` |


### Part P03 — LINEAR SYSTEMS, LEAST SQUARES, QUADRATIC TO QUINTIC EQUATIONS, ROOT BOUNDS, ROOT-FINDING TOOLS & STABILITY CRITERIA  (leaves 42..234)


#### P03.C01 Core Rules  (leaves 42..85, 44 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 42 | `e43a30e7` | `Rule` | `Gaussian Elimination` | `reduce [A \| b] to row echelon form by row operations in about (2/3)*n**3 flops for an n x n system, then back-substitute in n**2 flops; partial pivoting makes it backward stable in practice (growth factor at most 2**(n-1))` |
| 43 | `6ce3c450` | `Rule` | `Gauss-Jordan Elimination` | `reduce [A \| b] to reduced row echelon form; inverts A by reducing [A \| I] to [I \| A**(-1)] in about n**3 flops` |
| 44 | `ce02b089` | `Rule` | `Cramer's Rule` | `if det(A) != 0 then x_i = det(A_i)/det(A), where A_i is A with column i replaced by b; useful symbolically for n <= 3, O(n * n!) naively and never used numerically for large n` |
| 45 | `bf244b93` | `Rule` | `LU Factorization` | `P*A = L*U with L unit lower triangular, U upper triangular, P a permutation (partial pivoting); then solve L*y = P*b and U*x = y in 2*n**2 flops per right-hand side` |
| 46 | `5186b5ba` | `Rule` | `Rouche-Capelli (Kronecker-Capelli) Theorem` | `A*x = b is consistent iff rank(A) = rank([A \| b]); the solution is unique iff this common rank equals the number of unknowns n, otherwise the solution set is an affine space of dimension n - rank(A)` |
| 47 | `95895674` | `Rule` | `Homogeneous Systems` | `A*x = 0 always has x = 0; it has nontrivial solutions iff rank(A) < n (for square A iff det(A) = 0), and the solutions form a subspace of dimension n - rank(A) (rank-nullity)` |
| 48 | `9065b539` | `Rule` | `Normal Equations` | `a least-squares minimizer of norm(A*x - b)_2 satisfies A^T*A*x = A^T*b (always consistent); unique iff A has full column rank, with x = (A^T*A)**(-1)*A^T*b; conditioning is kappa(A)**2, so QR or SVD is preferred numerically` |
| 49 | `2064ed2a` | `Rule` | `Pseudoinverse Solution` | `for any A, x = A^+ * b (Moore-Penrose) is the minimum-norm least-squares solution; with SVD A = U*S*V^T, A^+ = V*S^+*U^T; for full row rank (underdetermined) A^+ = A^T*(A*A^T)**(-1)` |
| 50 | `79849f56` | `Rule` | `Parametric Linear Families` | `for A(t)*x = b(t), solvability and uniqueness change exactly at parameter values where rank A(t) or rank [A(t) \| b(t)] drops, i.e. at roots of the relevant minors; always discuss those parameter values separately` |
| 51 | `9103e399` | `Rule` | `Quadratic Formula` | `a*x**2 + b*x + c = 0 (a != 0) has roots (-b +- sqrt(b**2 - 4*a*c))/(2*a); Vieta: x_1 + x_2 = -b/a, x_1*x_2 = c/a; two distinct real roots iff b**2 - 4*a*c > 0 (real coefficients)` |
| 52 | `5edce68a` | `Rule` | `Numerically Stable Quadratic Roots` | `q = -(b + sgn(b)*sqrt(b**2 - 4*a*c))/2; x_1 = q/a, x_2 = c/q (avoids cancellation when b**2 >> 4*a*c; sgn(0) = 1)` |
| 53 | `9bb9db2b` | `Rule` | `Cardano's Formula` | `the depressed cubic t**3 + p*t + q = 0 has roots t = u + v with u = cbrt(-q/2 + sqrt(D)), v = cbrt(-q/2 - sqrt(D)) chosen with u*v = -p/3, D = (q/2)**2 + (p/3)**3; the other roots are w*u + w**2*v and w**2*u + w*v, w = e**(2*pi*i/3)` |
| 54 | `e1da4731` | `Rule` | `Cubic Discriminant Cases` | `for real p, q: -4*p**3 - 27*q**2 > 0 gives three distinct real roots (casus irreducibilis), = 0 gives a repeated root, < 0 gives one real root and a complex-conjugate pair; the general cubic reduces by x = t - b/(3*a)` |
| 55 | `a41ebb99` | `Rule` | `Ferrari's Method` | `the quartic t**4 + p*t**2 + q*t + r = 0 is solved via a root m of the resolvent cubic 8*m**3 + 8*p*m**2 + (2*p**2 - 8*r)*m - q**2 = 0 followed by two quadratics; the general quartic reduces by x = t - b/(4*a)` |
| 56 | `ee63b299` | `Rule` | `Abel-Ruffini Theorem` | `the general polynomial equation of degree n >= 5 is not solvable by radicals (there is no formula with +, -, *, /, n-th roots in the coefficients); specific equations can be, e.g. x**5 - 2 = 0` |
| 57 | `287df7f3` | `Rule` | `Galois Criterion` | `an irreducible f over Q is solvable by radicals iff its Galois group is solvable; for irreducible f of prime degree p, solvable iff the splitting field is generated by any two roots; S_n is not solvable for n >= 5` |
| 58 | `7d3670ce` | `Rule` | `Prime-Degree Quintic Test` | `an irreducible quintic over Q with exactly 3 real roots has Galois group S_5 (a transposition from complex conjugation plus a 5-cycle), hence is not solvable by radicals (e.g. x**5 - 4*x + 2, x**5 - 6*x + 3)` |
| 59 | `1d303fc5` | `Rule` | `Bring-Jerrard Normal Form` | `every quintic reduces by a Tschirnhaus transformation (using only radicals) to y**5 + p*y + q = 0, and by scaling to y**5 + y = a (or y**5 - y = a); the real root of y**5 + y = a defines the Bring radical BR(a)` |
| 60 | `0d94ce47` | `Rule` | `Hermite-Kronecker-Brioschi Solution` | `every quintic reduces by a Tschirnhaus transformation to the Brioschi form y**5 - 10*C*y**3 + 45*C**2*y - C**2 = 0, which is solved by elliptic modular functions (theta constants and Jacobi's modular equation of degree 5); Klein derived the solution from the icosahedral invariants` |
| 61 | `ff758fd9` | `Rule` | `Trinomial Series Solution (Lagrange Inversion)` | `the root of y + y**n = s that tends to 0 with s is y = sum_(k>=0) (-1)**k * C(n*k, k)/((n - 1)*k + 1) * s**((n-1)*k + 1) for abs(s) < (n - 1)*n**(-n/(n-1)); for n = 5 this is the Bring radical series, a generalized hypergeometric series of type 4F3 in the variable -5**5*s**4/4**4` |
| 62 | `a8f7712d` | `Rule` | `Descartes' Rule of Signs (Multiplicity Form)` | `the number of positive roots of P (with multiplicity) equals the number of sign changes in its coefficient sequence minus an even nonnegative integer; apply to P(-x) for negative roots` |
| 63 | `c78baba6` | `Rule` | `Budan-Fourier Theorem` | `the number of roots of P in (a, b] is at most V(a) - V(b) (V = sign variations of P, P', P'', ...), and the difference is even; generalizes Descartes (a = 0, b = inf)` |
| 64 | `dcc681cc` | `Rule` | `Sturm's Theorem (Chain Form)` | `for squarefree P with Sturm chain P_0 = P, P_1 = P', P_(i+1) = -rem(P_(i-1), P_i), the number of distinct real roots in (a, b] equals V(a) - V(b), where V counts sign changes of the chain evaluated at the endpoint` |
| 65 | `23b9aa26` | `Rule` | `Cauchy Root Bound` | `every complex root z of a_n*z**n + ... + a_0 satisfies abs(z) <= 1 + max_(k<n) abs(a_k/a_n); also abs(z) >= abs(a_0)/(abs(a_0) + max_(k>0) abs(a_k))` |
| 66 | `fcc92be8` | `Rule` | `Fujiwara Root Bound` | `abs(z) <= 2*max(abs(a_(n-1)/a_n), abs(a_(n-2)/a_n)**(1/2), ..., abs(a_1/a_n)**(1/(n-1)), abs(a_0/(2*a_n))**(1/n)), sharper than Cauchy when the coefficients vary widely` |
| 67 | `b0fccbc0` | `Rule` | `Lagrange Root Bound` | `abs(z) <= max(1, sum_(k<n) abs(a_k/a_n)); and Kojima: abs(z) <= q_1 + q_2 where q_k = abs(a_(n-k)/a_n)**(1/k) and q_1 >= q_2 are the two largest of them (k = 1..n)` |
| 68 | `fa510392` | `Rule` | `Gershgorin on the Companion Matrix` | `all eigenvalues of C(p) lie in the union of Gershgorin discs; row and column sums of the Frobenius companion matrix reproduce the bounds max(1, sum abs(a_k/a_n)) and 1 + max abs(a_k/a_n)` |
| 69 | `fd58e9f9` | `Rule` | `Rouche's Theorem` | `if abs(g) < abs(f) on a simple closed contour then f and f + g have the same number of zeros inside; used to prove a polynomial has exactly k roots in a disc (e.g. z**5 + 3*z**2 + 1 has 2 roots in abs(z) < 1)` |
| 70 | `6598316e` | `Rule` | `Newton Sums for Roots` | `with power sums p_k = sum r_i**k of the roots of a monic polynomial with coefficients c_(n-j) (x**n + c_(n-1)*x**(n-1) + ...), p_1 + c_(n-1) = 0 and p_k + c_(n-1)*p_(k-1) + ... + c_(n-k+1)*p_1 + k*c_(n-k) = 0 for k <= n` |
| 71 | `8de3c239` | `Rule` | `Companion-Matrix Eigenvalue Method` | `the roots of a monic polynomial are the eigenvalues of its companion matrix, computed by the QR algorithm in O(n**3) (MATLAB roots, numpy.roots); balancing is advisable for badly scaled coefficients` |
| 72 | `9e2aa09c` | `Rule` | `Mahler Measure` | `M(p) = abs(a_n)*prod_i max(1, abs(r_i)) = exp(integral(0..1) ln abs(p(e**(2*pi*i*t))) dt) (Jensen); M(p) <= norm_2(p); Kronecker: a monic integer polynomial has M(p) = 1 iff all its roots are roots of unity or 0; Lehmer's conjecture: the smallest M(p) > 1 is 1.17628081826... (Lehmer's polynomial of degree 10)` |
| 73 | `59364ea5` | `Rule` | `Durand-Kerner (Weierstrass) Iteration` | `z_i <- z_i - p(z_i)/(a_n*prod_(j != i) (z_i - z_j)) simultaneously for all i from distinct starting points (e.g. (0.4 + 0.9*i)**k); quadratic convergence at simple roots` |
| 74 | `31bcf060` | `Rule` | `Aberth-Ehrlich Iteration` | `z_i <- z_i - w_i with w_i = (p(z_i)/p'(z_i)) / (1 - (p(z_i)/p'(z_i))*sum_(j != i) 1/(z_i - z_j)); cubic convergence, the basis of MPSolve` |
| 75 | `64bef057` | `Rule` | `Laguerre's Method` | `x_(k+1) = x_k - n*p/(p' +- sgn(p')*sqrt((n-1)*((n-1)*p'**2 - n*p*p''))); cubic convergence for simple roots and, for a polynomial with only real roots, convergence from any real starting point` |
| 76 | `3e974783` | `Rule` | `Jenkins-Traub Algorithm` | `three-stage (no-shift, fixed-shift, variable-shift) iteration on the H-polynomials that finds roots one at a time in increasing modulus order with deflation; the standard robust polynomial solver (RPOLY/CPOLY)` |
| 77 | `8ef00871` | `Rule` | `Bairstow's Method` | `Newton's method on the pair (u, v) of coefficients of a quadratic factor x**2 + u*x + v with remainder coefficients (b_1, b_0) set to zero; finds complex-conjugate pairs using real arithmetic only; quadratic convergence` |
| 78 | `8bc602cb` | `Rule` | `Muller's Method` | `fits a parabola through the last three iterates (x_(k-2), x_(k-1), x_k) and moves to its nearest root; convergence order about 1.839 (the tribonacci constant), can leave the real axis` |
| 79 | `ab7a920a` | `Rule` | `Graeffe's Root-Squaring` | `p(x)*p(-x) = (-1)**n * q(x**2) where q has roots r_i**2; repeated m times the roots separate in modulus, giving root magnitudes from successive coefficient ratios` |
| 80 | `132ca4aa` | `Rule` | `Resultant Elimination` | `the common roots of f(x, y) and g(x, y) in x are the roots of Res_x(f, g)(y) = 0 (up to leading-coefficient degeneracies); root counts: Bezout bound deg f * deg g` |
| 81 | `260c888a` | `Rule` | `Hermite (Bezoutian) Matrix` | `the number of distinct real roots of p equals the signature of the Hermite quadratic form H = (p_(i+j))_(i,j=0..n-1) where p_k are the Newton sums; positive-definite iff all roots are real and distinct` |
| 82 | `5b7817d0` | `Rule` | `Routh-Hurwitz Criterion` | `a real polynomial a_0*s**n + a_1*s**(n-1) + ... + a_n (a_0 > 0) has all roots in the open left half plane iff all leading principal minors of the Hurwitz matrix are positive (equivalently the first column of the Routh array has no sign change)` |
| 83 | `747fea83` | `Rule` | `Schur-Cohn and Jury Criteria` | `all roots of a polynomial lie inside the open unit disc iff the Schur-Cohn determinants have the prescribed signs, equivalently iff the Jury table conditions hold (discrete-time stability)` |
| 84 | `93277c92` | `Rule` | `Root Conditioning` | `a root r of p moves by delta_r ~ -delta_p(r)/p'(r) when p is perturbed; for a coefficient perturbation delta_a_k, delta_r ~ -delta_a_k*r**k/p'(r); a multiple root of multiplicity m is perturbed by O(eps**(1/m))` |
| 85 | `817c50f8` | `Rule` | `Newton-Puiseux for Roots` | `near a root of multiplicity m the perturbed roots of p(x) = eps expand as r + c*eps**(1/m) + ...; near infinity the roots of eps*x**n + lower terms scale as eps**(-1/k) with k given by the Newton polygon` |


#### P03.C02 Linear Systems & Least Squares Table  (leaves 86..127, 42 leaves)

| ord | key | kind | expression | solution formula or criterion |
|---:|:---|:---|:---|:---|
| | | | **Square and rectangular systems** | |
| 86 | `055b0f2b` | `Row` | `Square invertible system A*x = b` | `x = A**(-1)*b via PA = LU: forward-solve L*y = P*b then back-solve U*x = y; 2*n**3/3 flops for the factorization` |
| 87 | `740895bc` | `Row` | `Cramer's rule for a 3 x 3 system, first unknown` | `x_1 = det([b, A_2, A_3])/det(A)` |
| 88 | `fe781887` | `Row` | `2 x 2 system a*x + b*y = e, c*x + d*y = f` | `x = (e*d - b*f)/(a*d - b*c), y = (a*f - e*c)/(a*d - b*c) when a*d - b*c != 0` |
| 89 | `c6f26f62` | `Row` | `2 x 2 system classification` | `unique solution iff a*d - b*c != 0; if a*d - b*c = 0 the system is consistent iff e*d - b*f = 0 and a*f - e*c = 0 (then a line of solutions, or a plane if all coefficients vanish), otherwise inconsistent` |
| 90 | `764c3df0` | `Row` | `Inverse of a 2 x 2 matrix [[a, b], [c, d]]` | `(1/(a*d - b*c))*[[d, -b], [-c, a]]` |
| 91 | `d2dd9550` | `Row` | `Adjugate formula` | `A**(-1) = adj(A)/det(A), adj(A)_(ij) = (-1)**(i+j)*M_(ji) (cofactor transpose)` |
| 92 | `4e2bf4bd` | `Row` | `Gauss-Jordan inverse` | `[A \| I] -> [I \| A**(-1)] by row operations; singular iff a zero pivot row appears` |
| 93 | `be54ed89` | `Row` | `Block elimination (Schur complement)` | `[[A, B], [C, D]]*[x; y] = [f; g] has y = (D - C*A**(-1)*B)**(-1)*(g - C*A**(-1)*f), x = A**(-1)*(f - B*y)` |
| 94 | `4643c548` | `Row` | `Tridiagonal system (Thomas algorithm)` | `forward sweep c'_i = c_i/(b_i - a_i*c'_(i-1)), d'_i = (d_i - a_i*d'_(i-1))/(b_i - a_i*c'_(i-1)), back substitution x_i = d'_i - c'_i*x_(i+1); O(n) operations, stable for diagonally dominant systems` |
| 95 | `2eb17dad` | `Row` | `Vandermonde system V*c = y (polynomial interpolation)` | `unique solution iff the nodes are distinct, det V = prod_(i<j) (x_j - x_i); solved in O(n**2) by Newton divided differences (Bjorck-Pereyra)` |
| 96 | `5145bd1a` | `Row` | `Cauchy-like / Hilbert system` | `the Hilbert matrix H_(ij) = 1/(i + j - 1) is invertible with integer inverse entries, but kappa_2(H_n) grows like (1 + sqrt(2))**(4n)/sqrt(n); do not solve in floating point beyond n ~ 12 without extended precision` |
| 97 | `41fea1c5` | `Row` | `Diagonally dominant systems` | `strict row diagonal dominance implies A is invertible (Levy-Desplanques) and Jacobi and Gauss-Seidel iterations converge` |
| 98 | `43db2244` | `Row` | `Positive definite systems` | `A symmetric positive definite: A = L*L^T (Cholesky), n**3/3 flops, no pivoting needed; solve L*y = b, L^T*x = y` |
| 99 | `6cb76a58` | `Row` | `Rank test by echelon form` | `rank(A) = number of pivots; free variables = n - rank(A); each free variable is a parameter in the general solution` |
| 100 | `47555d6f` | `Row` | `Consistency check by Rouche-Capelli` | `x + y = 1, x + y = 2 has rank(A) = 1 < rank([A \| b]) = 2: inconsistent; x + y = 1, 2*x + 2*y = 2 has equal ranks 1 < 2 unknowns: a one-parameter family x = 1 - t, y = t` |
| 101 | `1ce6a811` | `Row` | `Parametric family example (a - 1)*x + y = 1, x + (a - 1)*y = 1` | `determinant a*(a - 2); for a != 0, 2 the unique solution is x = y = 1/a; for a = 2 both equations read x + y = 1 (a line of solutions); for a = 0 the equations -x + y = 1 and x - y = 1 are inconsistent` |
| 102 | `a38ef6a5` | `Row` | `Homogeneous 3 x 3 nontrivial solution` | `det(A) = 0 iff the rows are dependent; the solution is then along a cross product of two independent rows` |
| 103 | `ef253a05` | `Row` | `Linear dependence test` | `vectors v_1..v_k in K**n are independent iff the matrix [v_1 ... v_k] has rank k, i.e. A*c = 0 only for c = 0` |
| 104 | `45451f3c` | `Row` | `Solving by block diagonalization` | `A = X*Lambda*X**(-1) gives x = X*Lambda**(-1)*X**(-1)*b when all eigenvalues are nonzero` |
| 105 | `21256167` | `Row` | `Cayley-Hamilton inverse` | `for n x n A with characteristic polynomial x**n + c_(n-1)*x**(n-1) + ... + c_0 and c_0 != 0, A**(-1) = -(A**(n-1) + c_(n-1)*A**(n-2) + ... + c_1*I)/c_0` |
| 106 | `6ffe8611` | `Row` | `Faddeev-LeVerrier inverse` | `A**(-1) = -M_n/c_0 using the matrices M_k from the recurrence M_k = A*M_(k-1) + c_(n-k+1)*I` |
| 107 | `a02d1781` | `Row` | `Iterative refinement` | `r = b - A*x_k, solve A*d = r, x_(k+1) = x_k + d; improves a solution computed with LU when the residual is evaluated in higher precision` |
| 108 | `236c3af9` | `Row` | `Condition number of a linear system` | `relative error in x <= kappa(A)*(relative perturbation in A and b) with kappa(A) = norm(A)*norm(A**(-1)); kappa_2(A) = sigma_max/sigma_min` |
| | | | **Over- and under-determined systems, least squares** | |
| 109 | `b6445e93` | `Row` | `Overdetermined least squares minimizer` | `x = (A^T*A)**(-1)*A^T*b for full column rank; residual r = b - A*x is orthogonal to the range of A` |
| 110 | `4aa87b45` | `Row` | `QR least squares` | `A = Q*R (thin QR): x = R**(-1)*Q^T*b, stable for kappa(A) up to about 1/eps; Householder QR costs 2*m*n**2 - 2*n**3/3 flops` |
| 111 | `079f0ddb` | `Row` | `SVD least squares` | `x = sum_(i: sigma_i > tol) (u_i^T*b/sigma_i)*v_i (truncated SVD); minimum-norm among all minimizers` |
| 112 | `61050045` | `Row` | `Minimum-norm solution of an underdetermined system A*x = b (full row rank)` | `x = A^T*(A*A^T)**(-1)*b` |
| 113 | `aa2a0c4c` | `Row` | `General solution of a consistent underdetermined system` | `x = x_p + N*t, where x_p is any particular solution (e.g. A^+ b) and the columns of N span the nullspace of A` |
| 114 | `3f7d3353` | `Row` | `Weighted least squares` | `minimize (A*x - b)^T*W*(A*x - b): normal equations A^T*W*A*x = A^T*W*b; with W = Sigma**(-1) this is the Gauss-Markov / BLUE estimator` |
| 115 | `e126f50a` | `Row` | `Total least squares` | `minimize the Frobenius norm of [E \| f] subject to (A + E)*x = b + f; x = -v_(1:n)/v_(n+1) from the smallest right singular vector v of [A \| b]` |
| 116 | `daba909b` | `Row` | `Constrained least squares (equality constraints)` | `minimize norm(A*x - b) s.t. C*x = d: KKT system [[A^T*A, C^T], [C, 0]]*[x; lambda] = [A^T*b; d]` |
| 117 | `afa17816` | `Row` | `Tikhonov (ridge) least squares` | `minimize norm(A*x - b)**2 + lambda*norm(x)**2: x = (A^T*A + lambda*I)**(-1)*A^T*b; gradient condition A^T*(A*x - b) + lambda*x = 0` |
| 118 | `2bc76279` | `Row` | `Ridge in the SVD basis` | `x_lambda = sum_i (sigma_i/(sigma_i**2 + lambda))*(u_i^T*b)*v_i (filter factors sigma_i**2/(sigma_i**2 + lambda))` |
| 119 | `ee3d1ca7` | `Row` | `Pseudoinverse identities` | `A^+ = (A^T*A)**(-1)*A^T for full column rank; A^+ = A^T*(A*A^T)**(-1) for full row rank; A*A^+*A = A, A^+*A*A^+ = A^+` |
| 120 | `846679bc` | `Row` | `Recursive least squares` | `update x_k = x_(k-1) + K_k*(b_k - a_k^T*x_(k-1)), K_k = P_(k-1)*a_k/(1 + a_k^T*P_(k-1)*a_k), P_k = P_(k-1) - K_k*a_k^T*P_(k-1) (Sherman-Morrison)` |
| 121 | `397cce29` | `Row` | `Linear regression normal equations` | `for y = b_0 + b_1*x: b_1 = sum (x_i - xbar)*(y_i - ybar)/sum (x_i - xbar)**2, b_0 = ybar - b_1*xbar` |
| 122 | `d0d7fad8` | `Row` | `Solving by iteration (Jacobi)` | `x_(k+1) = D**(-1)*(b - (L + U)*x_k); converges iff spectral radius of -D**(-1)*(L + U) < 1` |
| 123 | `88418702` | `Row` | `Solving by iteration (Gauss-Seidel)` | `x_(k+1) = (D + L)**(-1)*(b - U*x_k); converges for symmetric positive definite A and for strictly diagonally dominant A` |
| 124 | `b4b8adc3` | `Row` | `Successive over-relaxation (SOR)` | `x_(k+1) = (D + omega*L)**(-1)*(omega*b - (omega*U + (omega - 1)*D)*x_k); converges only for 0 < omega < 2; optimal omega = 2/(1 + sqrt(1 - rho_J**2)) for consistently ordered matrices` |
| 125 | `f383ece5` | `Row` | `Conjugate gradient (A symmetric positive definite)` | `alpha_k = r_k^T*r_k/(p_k^T*A*p_k), x_(k+1) = x_k + alpha_k*p_k, r_(k+1) = r_k - alpha_k*A*p_k, beta_k = r_(k+1)^T*r_(k+1)/r_k^T*r_k, p_(k+1) = r_(k+1) + beta_k*p_k; exact in at most n steps in exact arithmetic; error bound 2*((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k` |
| 126 | `263cf124` | `Row` | `GMRES and MINRES` | `GMRES minimizes norm(b - A*x) over x_0 + K_k(A, r_0) for general A; MINRES does the same for symmetric indefinite A with short recurrences` |
| 127 | `c9503e99` | `Row` | `Steepest descent for A*x = b` | `x_(k+1) = x_k + (r_k^T*r_k/(r_k^T*A*r_k))*r_k; error contracts by ((kappa - 1)/(kappa + 1)) per step in the A-norm` |


#### P03.C03 Polynomial Equations Table  (leaves 128..189, 62 leaves)

| ord | key | kind | expression | roots, count or solution method |
|---:|:---|:---|:---|:---|
| | | | **Quadratic equations** | |
| 128 | `a2757b3e` | `Row` | `Quadratic root check a*x**2 + b*x + c = 0` | `x = (-b +- sqrt(b**2 - 4*a*c))/(2*a)` |
| 129 | `40a693a7` | `Row` | `Quadratic with even middle coefficient a*x**2 + 2*k*x + c = 0` | `x = (-k +- sqrt(k**2 - a*c))/a` |
| 130 | `d0974d63` | `Row` | `Quadratic via completing the square x**2 + p*x + q = 0` | `(x + p/2)**2 = p**2/4 - q, so x = -p/2 +- sqrt(p**2/4 - q)` |
| 131 | `31f37e08` | `Row` | `Citardauq (reciprocal) form` | `x = 2*c/(-b -+ sqrt(b**2 - 4*a*c)), equivalent to the quadratic formula by rationalizing the numerator` |
| 132 | `062747f0` | `Row` | `Vieta consistency for quadratics` | `x_1 + x_2 = -b/a and x_1*x_2 = c/a` |
| 133 | `53b44f4c` | `Row` | `Discriminant sign (real coefficients)` | `b**2 - 4*a*c > 0: two real roots; = 0: one real double root x = -b/(2*a); < 0: two complex-conjugate roots (-b +- i*sqrt(4*a*c - b**2))/(2*a)` |
| 134 | `8b76705b` | `Row` | `Quadratic with parameter x**2 - 2*m*x + m**2 - 1 = 0` | `x = m +- 1 for all m` |
| 135 | `73ef415a` | `Row` | `Quadratic in a function a*f(x)**2 + b*f(x) + c = 0` | `solve u = f(x) from the quadratic, then solve f(x) = u_1 and f(x) = u_2 (check domains: u in the range of f)` |
| 136 | `e6b3194f` | `Row` | `Biquadratic a*x**4 + b*x**2 + c = 0` | `x**2 = (-b +- sqrt(b**2 - 4*a*c))/(2*a); up to four roots x = +-sqrt(u_1), +-sqrt(u_2)` |
| 137 | `276b581f` | `Row` | `Reciprocal quartic a*x**4 + b*x**3 + c*x**2 + b*x + a = 0` | `u = x + 1/x gives a*u**2 + b*u + (c - 2*a) = 0, then x**2 - u*x + 1 = 0 for each u` |
| 138 | `c66257fb` | `Row` | `Antireciprocal quartic a*x**4 + b*x**3 - b*x - a = 0` | `factor (x**2 - 1)*(a*x**2 + b*x + a); roots +-1 and the roots of a*x**2 + b*x + a = 0` |
| 139 | `243396a3` | `Row` | `Homogeneous quadratic a*x**2 + b*x*y + c*y**2 = 0` | `(x/y) = (-b +- sqrt(b**2 - 4*a*c))/(2*a) (set t = x/y) or y = 0 when a = 0` |
| 140 | `2f8fe5a3` | `Row` | `Quadratic in two variables as conic` | `a*x**2 + b*x*y + c*y**2 + d*x + e*y + f = 0 is an ellipse if b**2 - 4*a*c < 0, parabola if = 0, hyperbola if > 0 (nondegenerate)` |
| 141 | `efaa1b99` | `Row` | `Roots of a quadratic with real coefficients as conjugates` | `if the discriminant is negative the roots are conj(z), z with \|z\|**2 = c/a and Re(z) = -b/(2*a)` |
| 142 | `adf1c4b4` | `Row` | `Radical equation sqrt(f(x)) = g(x)` | `equivalent to f(x) = g(x)**2 together with g(x) >= 0 (and f(x) >= 0 automatically); reject roots with g(x) < 0 (extraneous)` |
| | | | **Cubic equations** | |
| 143 | `755ee5c6` | `Row` | `Cardano depressed cubic, D = (q/2)**2 + (p/3)**3 >= 0` | `t = cbrt(-q/2 + sqrt(D)) + cbrt(-q/2 - sqrt(D)) (real cube roots)` |
| 144 | `41f09483` | `Row` | `Reduction to depressed cubic a*x**3 + b*x**2 + c*x + d = 0` | `x = t - b/(3*a): t**3 + p*t + q = 0 with p = (3*a*c - b**2)/(3*a**2), q = (2*b**3 - 9*a*b*c + 27*a**2*d)/(27*a**3)` |
| 145 | `37123ef9` | `Row` | `Trigonometric form (three real roots, 4*p**3 + 27*q**2 < 0)` | `t_k = 2*sqrt(-p/3)*cos((1/3)*acos((3*q/(2*p))*sqrt(-3/p)) - 2*pi*k/3), k = 0, 1, 2` |
| 146 | `2a00a5d2` | `Row` | `Hyperbolic form one real root, p < 0, 4*p**3 + 27*q**2 > 0` | `t = -2*sgn(q)*sqrt(-p/3)*cosh((1/3)*acosh((-3*abs(q)/(2*p))*sqrt(-3/p)))` |
| 147 | `5ff47e8a` | `Row` | `Hyperbolic form one real root, p > 0` | `t = -2*sqrt(p/3)*sinh((1/3)*asinh((3*q/(2*p))*sqrt(3/p)))` |
| 148 | `9efb12d2` | `Row` | `Viete's substitution t = s - p/(3*s)` | `t**3 + p*t + q = 0 becomes s**6 + q*s**3 - p**3/27 = 0, a quadratic in s**3` |
| 149 | `b53bd5e6` | `Row` | `Cubic with a rational root` | `test candidates p/q of the Rational Root Theorem, divide out (x - r) by synthetic division and solve the remaining quadratic` |
| 150 | `08ea1169` | `Row` | `Cubic discriminant tests` | `Disc = 18*a*b*c*d - 4*b**3*d + b**2*c**2 - 4*a*c**3 - 27*a**2*d**2; Disc > 0: three distinct real roots; Disc = 0: multiple root; Disc < 0: one real, two complex` |
| 151 | `48c94704` | `Row` | `Three real roots always exist when` | `Disc > 0, e.g. x**3 - 3*x + 1 = 0 (Disc = 81) has roots 2*cos(2*pi/9), 2*cos(4*pi/9), 2*cos(8*pi/9) (conjugate under the cyclic Galois group Z/3)` |
| 152 | `2050dde5` | `Row` | `Cubic with a double root` | `x**3 - 3*x + 2 = (x - 1)**2*(x + 2); roots 1 (double), -2 (Disc = 0)` |
| 153 | `a90a73a8` | `Row` | `Cubic with a complex pair` | `x**3 + x + 1 = 0 has one real root -0.6823278038 and complex roots 0.3411639019 +- 1.1615413910*i (Disc = -31)` |
| 154 | `10b06b99` | `Row` | `Cubic in exponentials u**3 - 3*u + 1 = 0 with u = e**x` | `solutions require u > 0; only the positive roots u of the cubic give real x = ln(u)` |
| 155 | `a4586fd7` | `Row` | `Cubic Galois group` | `irreducible cubic over Q: Galois group A_3 = Z/3 iff the discriminant is a rational square, otherwise S_3` |
| 156 | `050541a0` | `Row` | `Trigonometric cubic 4*cos(x)**3 - 3*cos(x) = c` | `cos(3*x) = c, so x = (+-acos(c) + 2*pi*k)/3 for abs(c) <= 1` |
| 157 | `75415c65` | `Row` | `Newton's cubic x**3 - 2*x - 5 = 0` | `real root 2.0945514815 (Wallis's example); Newton iteration x_(k+1) = x_k - (x_k**3 - 2*x_k - 5)/(3*x_k**2 - 2) from x_0 = 2 gives 2.1, 2.0946, 2.0945515` |
| | | | **Quartic equations** | |
| 158 | `a43e6e81` | `Row` | `Ferrari resolvent cubic (depressed quartic t**4 + p*t**2 + q*t + r)` | `8*m**3 + 8*p*m**2 + (2*p**2 - 8*r)*m - q**2 = 0 (any root m != 0 gives the factorization; equivalently m**2 + m*p + p**2/4 - r = q**2/(8*m))` |
| 159 | `6ca8fa3f` | `Row` | `Ferrari factorization` | `t**4 + p*t**2 + q*t + r = (t**2 + sqrt(2*m)*t + p/2 + m - q/(2*sqrt(2*m)))*(t**2 - sqrt(2*m)*t + p/2 + m + q/(2*sqrt(2*m))); solve the two quadratics` |
| 160 | `45e7e324` | `Row` | `Descartes' quartic method` | `t**4 + p*t**2 + q*t + r = (t**2 + u*t + v)*(t**2 - u*t + w) with z = u**2 a root of z**3 + 2*p*z**2 + (p**2 - 4*r)*z - q**2 = 0, v, w = (p + z -+ q/u)/2` |
| 161 | `990d71c9` | `Row` | `Quartic depression a*x**4 + b*x**3 + c*x**2 + d*x + e = 0` | `x = t - b/(4*a): t**4 + p*t**2 + q*t + r with p = (8*a*c - 3*b**2)/(8*a**2), q = (b**3 - 4*a*b*c + 8*a**2*d)/(8*a**3), r = (-3*b**4 + 256*a**3*e - 64*a**2*b*d + 16*a*b**2*c)/(256*a**4)` |
| 162 | `1ced6226` | `Row` | `Euler's quartic method` | `for t**4 + p*t**2 + q*t + r, z_1, z_2, z_3 the roots of z**3 + 2*p*z**2 + (p**2 - 4*r)*z - q**2 and square roots chosen with sqrt(z_1)*sqrt(z_2)*sqrt(z_3) = -q: t_1 = (sqrt(z_1) + sqrt(z_2) + sqrt(z_3))/2 and the other roots by flipping the signs of two of the radicals` |
| 163 | `575015f4` | `Row` | `Quartic with symmetric roots (biquadratic)` | `x**4 - 5*x**2 + 4 = 0 has roots +-1, +-2` |
| 164 | `878fe146` | `Row` | `Quartic discriminant nature (distinct roots)` | `Disc > 0 with P < 0 and D < 0 (P = 8*a*c - 3*b**2, D = 64*a**3*e - 16*a**2*c**2 + 16*a*b**2*c - 16*a**2*b*d - 3*b**4): four real roots; Disc > 0 otherwise: two complex pairs; Disc < 0: two real, one complex pair` |
| 165 | `bc6b5cfd` | `Row` | `Quartic Galois groups` | `S_4, A_4, D_4, V_4 or C_4 as read from the resolvent cubic and the discriminant (see the Kappe-Warren criterion in the factor-expand catalog)` |
| 166 | `863c7ebd` | `Row` | `Quartic from two quadratics` | `if the roots are paired as (x_1, x_2), (x_3, x_4) then the quartic is (x**2 - s_1*x + p_1)*(x**2 - s_2*x + p_2); the pairings correspond to the three roots of the resolvent cubic` |
| 167 | `4a43dcc7` | `Row` | `Quartic with a real root test` | `x**4 + a*x**3 + b*x**2 + c*x + d with d < 0 has at least one positive and one negative real root (P(0) < 0 and P(+-inf) = +inf)` |
| | | | **Quintic and higher degree** | |
| 168 | `a2224958` | `Row` | `Abel-Ruffini consequence` | `no formula in radicals exists for the general quintic; but x**5 - 2 = 0 has roots 2**(1/5)*e**(2*pi*i*k/5), k = 0..4 (cyclic Galois-type, solvable group F_20)` |
| 169 | `0dccaa7a` | `Row` | `Quintic with 3 real roots (Galois group S_5) x**5 - 4*x + 2 = 0` | `Eisenstein at p = 2, three real roots (sign changes on [-2, -1], [0, 1], [1, 2]), hence Galois group S_5, not solvable in radicals` |
| 170 | `258e1c35` | `Row` | `Quintic x**5 - 6*x + 3 = 0` | `Eisenstein at p = 3, three real roots, Galois group S_5, not solvable in radicals` |
| 171 | `57099621` | `Row` | `Quintic x**5 - x - 1 = 0` | `irreducible, discriminant 2869 = 19*151, Galois group S_5, not solvable in radicals; real root 1.1673039783` |
| 172 | `2b7cab71` | `Row` | `Radical equation sqrt(x + a) + sqrt(x + b) = c` | `x = ((c**2 + b - a)/(2*c))**2 - b, valid iff c > 0, c**2 + b - a >= 0 and c**2 + a - b >= 0 (otherwise no real solution)` |
| 173 | `8f6cf055` | `Row` | `Quintic solvability test (Dummit/Kobayashi-Nakagawa)` | `an irreducible quintic over Q is solvable by radicals iff Cayley's resolvent sextic has a rational root` |
| 174 | `68523fe9` | `Row` | `Reduction of the quintic to Bring-Jerrard form` | `x**5 + a*x**4 + ... -> y**5 + p*y + q by a Tschirnhaus transformation y = x**4 + c_3*x**3 + ... (needs square roots only; Jerrard showed the quartic substitution can be avoided with cubic roots as well); scaled to y**5 + y = s` |
| 175 | `8a1b2275` | `Row` | `Bring radical series (abs(s) < 0.53) y + y**5 = s` | `y = sum_(k>=0) (-1)**k * C(5k, k)/(4k + 1) * s**(4k+1) = s - s**5 + 5*s**9 - 35*s**13 + 285*s**17 - ...` |
| 176 | `b8e51017` | `Row` | `Quintic with a solvable group x**5 - 2 = 0` | `roots 2**(1/5)*e**(2*pi*i*k/5), k = 0..4; Galois group F_20 (Frobenius group of order 20), solvable` |
| 177 | `d7a84135` | `Row` | `Cyclotomic quintic x**4 + x**3 + x**2 + x + 1 = 0` | `roots e**(2*pi*i*k/5), k = 1..4, with cos(2*pi/5) = (sqrt(5) - 1)/4; Galois group Z/4` |
| 178 | `41c84e2b` | `Row` | `Higher degree: radical solutions only for special structure` | `binomial x**n = a, reciprocal/palindromic (degree halving), compositions f(g(x)) with solvable pieces, and cyclotomic/Gauss-period polynomials` |
| 179 | `5774fd36` | `Row` | `Binomial equation x**n = a` | `x = abs(a)**(1/n)*e**(i*(arg(a) + 2*pi*k)/n), k = 0..n-1 (n distinct roots for a != 0)` |
| 180 | `348fa549` | `Row` | `x**n = 1` | `n-th roots of unity e**(2*pi*i*k/n), k = 0..n-1; the primitive ones are those with gcd(k, n) = 1 (phi(n) of them)` |
| 181 | `2aa213b2` | `Row` | `Even-degree palindromic equation of degree 2m` | `divide by x**m and substitute u = x + 1/x to obtain a polynomial of degree m in u; each root u gives x**2 - u*x + 1 = 0` |
| 182 | `6c1fddae` | `Row` | `Composite polynomial f(g(x)) = 0` | `solve f(u) = 0, then g(x) = u_j for each root u_j (e.g. (x**2 - 3*x)**2 - 2*(x**2 - 3*x) - 8 = 0 gives x**2 - 3*x = 4 or -2)` |
| 183 | `95f478ef` | `Row` | `Polynomial in x**k a*x**(2k) + b*x**k + c = 0` | `x**k = (-b +- sqrt(b**2 - 4*a*c))/(2*a), then k-th roots (x**6 - 7*x**3 - 8 = 0: x**3 = 8 or -1)` |
| 184 | `4898f990` | `Row` | `Polynomial with a repeated root` | `gcd(P, P') != 1 reveals multiple roots; solve gcd and the quotient P/gcd separately (squarefree decomposition)` |
| 185 | `f4d4f94a` | `Row` | `Fundamental theorem of algebra for solving` | `every degree-n polynomial has exactly n complex roots with multiplicity; deflate each found root and continue (deflation is stable in order of increasing modulus)` |
| 186 | `601ffb78` | `Row` | `Conjugate pairs for real polynomials` | `nonreal roots come in pairs z, conj(z); the real quadratic factor is x**2 - 2*Re(z)*x + abs(z)**2` |
| 187 | `ed0b2009` | `Row` | `Vieta jumping (integer solutions)` | `if positive integers a, b satisfy (a**2 + b**2)/(a*b + 1) = k, then k is a perfect square (IMO 1988); the jump (a, b) -> (k*b - a, b) produces smaller solutions down to a = 0` |
| 188 | `ddd29c81` | `Row` | `Rational root theorem example 6*x**3 - 11*x**2 - 3*x + 2 = 0` | `candidates +-{1, 2}/{1, 2, 3, 6}; roots x = 2, 1/3, -1/2 (6*x**3 - 11*x**2 - 3*x + 2 = (x - 2)*(3*x - 1)*(2*x + 1))` |
| 189 | `70e63885` | `Row` | `Integer root test` | `an integer root of a monic integer polynomial divides the constant term; check with P(+-d) = 0 for divisors d of a_0` |


#### P03.C04 Root Counting, Root Bounds & Root-Finding Algorithm Table  (leaves 190..234, 45 leaves)

| ord | key | kind | expression | statement, bound or iteration |
|---:|:---|:---|:---|:---|
| | | | **Counting and isolating real roots** | |
| 190 | `7f06fd16` | `Row` | `Descartes example x**3 - 3*x + 1` | `coefficient signs + - + give 2 sign changes, so 2 or 0 positive roots (actually 2: 0.3473, 1.5321); P(-x) = -x**3 + 3*x + 1 has 1 sign change, so exactly 1 negative root (-1.8794)` |
| 191 | `a9d4be9c` | `Row` | `Descartes example x**4 + x**2 + 1` | `no sign change, so no positive roots; P(-x) = P(x) has none either: no real roots` |
| 192 | `ce821c81` | `Row` | `Descartes example x**5 - x - 1` | `one sign change: exactly 1 positive root; P(-x) = -x**5 + x - 1 has 2 sign changes: 0 or 2 negative roots (actually 0)` |
| 193 | `4485279f` | `Row` | `Sturm chain for x**3 - 3*x + 1` | `P_0 = x**3 - 3*x + 1, P_1 = 3*x**2 - 3, P_2 = 2*x - 1, P_3 = 9/4; variations: 3 at -inf, 0 at +inf, so 3 distinct real roots` |
| 194 | `b776ce82` | `Row` | `Sturm count in an interval` | `roots in (a, b] = V(a) - V(b); for the chain above V(0) = 2 (signs +, -, -, +), V(1) = 1 (signs -, 0, +, + with the zero dropped) and V(2) = 0: one root in (0, 1], namely 0.3473, and one in (1, 2], namely 1.5321` |
| 195 | `a7ce3554` | `Row` | `Budan-Fourier example` | `for x**3 - 3*x + 1 on (0, 1]: derivative sequence at 0: (1, -3, 0, 6) has 2 variations, at 1: (-1, 0, 6, 6) has 1 variation, so at most 1 root, and by parity exactly 1` |
| 196 | `6d4f2349` | `Row` | `Rational root candidates` | `for a_n*x**n + ... + a_0 with a_0, a_n != 0: candidates p/q with p \| a_0 and q \| a_n; reduce by P(1) and P(-1) divisibility: (p - q) divides P(1), (p + q) divides P(-1)` |
| 197 | `4ed2898b` | `Row` | `Intermediate value theorem bracketing` | `f continuous with f(a)*f(b) < 0 has a root in (a, b); bracket from sign tables or from the Cauchy bound [-R, R]` |
| 198 | `19a6bc78` | `Row` | `Number of real roots from the discriminant` | `real cubic: Disc > 0 gives 3 real roots; real quartic: see the quartic discriminant criteria; for general degree use Sturm or the signature of the Hermite matrix` |
| 199 | `f4eaba2c` | `Row` | `Rolle's theorem for root separation` | `between two consecutive real roots of P lies a root of P'; so a polynomial of degree n has at most (number of real roots of P') + 1 real roots` |
| 200 | `0431dcc2` | `Row` | `Newton polygon root sizes` | `the p-adic (or the archimedean, for large/small roots) absolute values of the roots of sum a_k*x**k are given by the slopes of the lower (upper) convex hull of the points (k, v(a_k)) (resp. (k, -log abs(a_k)))` |
| | | | **Root bounds with a worked example (x**3 - 6*x**2 + 11*x - 6, roots 1, 2, 3)** | |
| 201 | `e52bca9a` | `Row` | `Cauchy bound` | `abs(z) <= 1 + max(6, 11, 6) = 12 (valid, loose); lower bound abs(z) >= 6/(6 + 11) = 0.353` |
| 202 | `302dcb20` | `Row` | `Fujiwara bound` | `2*max(6, sqrt(11), (6/2)**(1/3)) = 12` |
| 203 | `fdc1b678` | `Row` | `Lagrange bound` | `max(1, 6 + 11 + 6) = 23` |
| 204 | `5da2d664` | `Row` | `Kojima bound` | `q_1 + q_2 = 6 + sqrt(11) = 9.317 (q_k = abs(a_(n-k))**(1/k) = 6, 3.317, 1.817)` |
| 205 | `3c1ba7d2` | `Row` | `Gershgorin on the companion matrix` | `C = [[0, 0, 6], [1, 0, -11], [0, 1, 6]]: row discs have radius max(6, 12, 7) = 12 (so abs(z) <= 12), column discs give max(1, 1, 23) = 23` |
| 206 | `6e635561` | `Row` | `Mahler measure example M(x**2 - x - 1)` | `(1 + sqrt(5))/2 = 1.618... (golden ratio, a Pisot number)` |
| 207 | `54d89bf2` | `Row` | `Lehmer's polynomial` | `x**10 + x**9 - x**7 - x**6 - x**5 - x**4 - x**3 + x + 1 has Mahler measure 1.17628081826..., conjecturally the smallest value above 1 (verified for degrees up to 44 and for many families)` |
| 208 | `521e8f55` | `Row` | `Jensen's formula for the Mahler measure` | `integral(0..1) ln abs(p(e**(2*pi*i*t))) dt = ln abs(a_n) + sum_i ln max(1, abs(r_i))` |
| 209 | `d46934ac` | `Row` | `Landau/Mignotte bound` | `M(p) <= norm_2(p) <= sqrt(n + 1)*max abs(a_k); for a factor g \| p in Z[x]: norm_1(g) <= 2**deg(g) * norm_2(p)` |
| 210 | `903258aa` | `Row` | `Newton's sums example` | `x**3 - 6*x**2 + 11*x - 6: p_1 = 6, p_2 = 6*6 - 2*11 = 14, p_3 = 6*14 - 11*6 + 3*6 = 36 (equals 1 + 8 + 27)` |
| 211 | `7c9f87dc` | `Row` | `Wilkinson polynomial prod_(k=1..20) (x - k)` | `coefficient of x**19 is -210; root k responds to a relative perturbation of the x**19 coefficient with sensitivity k**19/((k-1)!*(20-k)!), about 2.1*10**9 for k = 15, so a change of 2**(-23) in that coefficient moves roots by O(1)` |
| 212 | `22b310b6` | `Row` | `Root sensitivity formula` | `d r_k/d a_j = -r_k**j/P'(r_k) for P(x) = sum a_j*x**j; condition number of the root (relative) = sum_j abs(a_j)*abs(r_k)**j/(abs(r_k)*abs(P'(r_k)))` |
| 213 | `08b0179d` | `Row` | `Backward error of a computed root` | `for a computed approximation z, the smallest relative coefficient perturbation making z an exact root is abs(P(z))/sum_j abs(a_j)*abs(z)**j` |
| | | | **Iterative root-finding for polynomials** | |
| 214 | `ed3a58ed` | `Row` | `Newton's method for a polynomial root` | `x_(k+1) = x_k - P(x_k)/P'(x_k) with P, P' evaluated by Horner in 2*n multiplications; quadratic convergence at simple roots, linear (ratio (m - 1)/m) at roots of multiplicity m` |
| 215 | `6cd208fd` | `Row` | `Newton with multiplicity correction` | `x_(k+1) = x_k - m*P(x_k)/P'(x_k) restores quadratic convergence at a root of known multiplicity m; or apply Newton to P/P' (all roots simple)` |
| 216 | `4050ffc3` | `Row` | `Newton basin and starting points` | `Newton for z**3 - 1 = 0 has fractal basin boundaries; starting at x_0 on the Cauchy circle or using x_0 = -a_(n-1)/(n*a_n) +- R is safer` |
| 217 | `cadc2bd2` | `Row` | `Halley for polynomials` | `x_(k+1) = x_k - 2*P*P'/(2*P'**2 - P*P''); cubic convergence at simple roots` |
| 218 | `89d51bcd` | `Row` | `Deflation` | `after finding a root r divide P by (x - r) with synthetic division; to limit error growth find roots in increasing modulus (forward deflation) and polish with Newton on the original P` |
| 219 | `142893a9` | `Row` | `Durand-Kerner step for x**2 - 3*x + 2` | `from z_1 = 0.4 + 0.9*i, z_2 = (0.4 + 0.9*i)**2: iterate z_i <- z_i - P(z_i)/(z_i - z_j) simultaneously; the iterates converge to the roots 1 and 2` |
| 220 | `3ea83d02` | `Row` | `Companion eigenvalue example` | `x**2 - 3*x + 2: C = [[0, -2], [1, 3]] has eigenvalues 1 and 2 (characteristic polynomial lambda**2 - 3*lambda + 2)` |
| 221 | `197a1cc4` | `Row` | `Eigenvalues of the companion matrix for the x**3 - 6*x**2 + 11*x - 6` | `lambda**3 - 6*lambda**2 + 11*lambda - 6 = (lambda - 1)*(lambda - 2)*(lambda - 3), spectrum {1, 2, 3}` |
| 222 | `48deeb64` | `Row` | `Resultant elimination example` | `common solutions of x**2 + y**2 = 1 and x*y = 1/4: substituting y = 1/(4*x) (equivalently Res_y(y**2 + x**2 - 1, 4*x*y - 1) up to a factor) gives 16*x**4 - 16*x**2 + 1 = 0, so x**2 = (2 +- sqrt(3))/4` |
| 223 | `bde878ad` | `Row` | `Hermite signature example` | `x**2 + 1: Newton sums p_0 = 2, p_1 = 0, p_2 = -2; H = [[2, 0], [0, -2]] has signature 0: no real roots; x**2 - 1: p_2 = 2, H = [[2, 0], [0, 2]] positive definite: two real roots` |
| 224 | `8c3e38cf` | `Row` | `Routh-Hurwitz for cubics` | `a_0*s**3 + a_1*s**2 + a_2*s + a_3 (a_0 > 0) is Hurwitz stable iff a_1 > 0, a_3 > 0 and a_1*a_2 > a_0*a_3` |
| 225 | `f86c0320` | `Row` | `Routh-Hurwitz for quartics` | `a_0*s**4 + a_1*s**3 + a_2*s**2 + a_3*s + a_4 (a_0 > 0) is stable iff a_1, a_3, a_4 > 0 and a_1*a_2*a_3 > a_0*a_3**2 + a_1**2*a_4` |
| 226 | `55c26377` | `Row` | `Routh-Hurwitz for quadratics` | `a_0*s**2 + a_1*s + a_2 (a_0 > 0) is stable iff a_1 > 0 and a_2 > 0` |
| 227 | `437281ed` | `Row` | `Jury criterion for quadratics (discrete time)` | `z**2 + a_1*z + a_2 has both roots in the open unit disc iff abs(a_2) < 1 and abs(a_1) < 1 + a_2` |
| 228 | `9c1ea63b` | `Row` | `Schur-Cohn for quadratics` | `the same condition abs(a_2) < 1, abs(a_1) < 1 + a_2 is the triangle of stability in the (a_1, a_2) plane` |
| 229 | `c4a976e3` | `Row` | `Lienard-Chipart criterion` | `stability needs only half of the Hurwitz minors together with positivity of every second coefficient, reducing the test cost` |
| 230 | `2bf2ab22` | `Row` | `Kharitonov's theorem` | `an interval polynomial family is Hurwitz stable iff its four Kharitonov polynomials are stable` |
| 231 | `09c182c5` | `Row` | `Gauss-Lucas theorem` | `the roots of P' lie in the convex hull of the roots of P` |
| 232 | `f030ecbb` | `Row` | `Eneström-Kakeya theorem` | `if 0 < a_0 <= a_1 <= ... <= a_n then all roots of sum a_k*x**k lie in abs(z) <= 1; in general roots lie in the annulus min(a_k/a_(k+1)) <= abs(z) <= max(a_k/a_(k+1))` |
| 233 | `920909b7` | `Row` | `Cohn's and Schur-Cohn root-in-disc criteria` | `the number of roots inside the unit disc is determined from the Schur-Cohn sequence of the reversed-and-conjugated polynomial` |
| 234 | `9adce52e` | `Row` | `Jenkins-Traub stage example` | `stage one: H^(0) = P', H^(lambda+1)(z) = (H^(lambda)(z) - (H^(lambda)(0)/P(0))*P(z))/z (no-shift); stage 2/3 replace 0 by shifts s and iterate z <- s - P(s)/H-bar(s)` |


### Part P04 — RATIONAL, RADICAL & ABSOLUTE-VALUE EQUATIONS, INEQUALITIES, EXPONENTIAL/LOGARITHMIC/LAMBERT W, TRIGONOMETRIC AND HYPERBOLIC EQUATIONS  (leaves 235..513)


#### P04.C01 Core Rules  (leaves 235..248, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 235 | `f577c5ea` | `Rule` | `Rational Equation Procedure` | `write P(x)/Q(x) = 0 as P(x) = 0 with Q(x) != 0; for sums of fractions multiply by the LCD, solve the resulting polynomial equation, and discard every root at which any original denominator vanishes` |
| 236 | `eae9ab90` | `Rule` | `Radical Equation Procedure` | `isolate one radical, raise both sides to the power n, repeat; each squaring can introduce extraneous roots, so substitute every candidate into the original equation (for even n require the isolated side to be nonnegative)` |
| 237 | `7626a2f9` | `Rule` | `Absolute-Value Equation Rules` | `abs(f) = a (a >= 0) iff f = a or f = -a; abs(f) = abs(g) iff f = g or f = -g; abs(f) = g iff g >= 0 and f = +-g; no solution when a < 0` |
| 238 | `e18f5252` | `Rule` | `Absolute-Value Inequality Rules` | `abs(f) < a iff -a < f < a (a > 0); abs(f) > a iff f < -a or f > a; abs(f) <= a iff -a <= f <= a; abs(f) < g iff -g < f < g (g > 0); abs(f) < abs(g) iff f**2 < g**2` |
| 239 | `60e16b80` | `Rule` | `Sign-Chart Method` | `solve P(x)/Q(x) > 0 or < 0 by listing the real zeros of P (closed endpoints for >= or <=) and of Q (always open), testing the sign on each interval; the sign changes at a zero of odd multiplicity and does not change at even multiplicity` |
| 240 | `529e3e28` | `Rule` | `Quadratic Inequality Solution Sets` | `for a > 0 and real roots r_1 < r_2, a*x**2 + b*x + c < 0 iff r_1 < x < r_2 and > 0 iff x < r_1 or x > r_2; when b**2 < 4*a*c, a*x**2 + b*x + c > 0 for all real x; reverse the signs for a < 0` |
| 241 | `075d5f89` | `Rule` | `Monotone Function Inequalities` | `a**x < a**y iff x < y for a > 1 and iff x > y for 0 < a < 1; log_a x < b iff 0 < x < a**b for a > 1 and iff x > a**b for 0 < a < 1; always intersect with the domain x > 0 for logarithms` |
| 242 | `2bbcd3cb` | `Rule` | `Extraneous-Root Rules` | `squaring, multiplying by an expression containing x, taking logarithms of a sum, and clearing denominators can add solutions; only equivalences (iff steps) preserve the solution set, so always check candidates in the original equation and domain` |
| 243 | `debbad8f` | `Rule` | `Exponential Equation Strategies` | `write both sides with the same base and equate exponents; take logarithms; use substitution u = a**x for equations that are polynomial in a**x (u > 0); mixed equations such as a**x = b*x + c are solved by the Lambert W function` |
| 244 | `fec8509b` | `Rule` | `Logarithmic Equation Strategies` | `combine logarithms with product/quotient/power laws (valid only for positive arguments), convert log_a f = b to f = a**b, and reject solutions that make any logarithm argument nonpositive` |
| 245 | `12b850ad` | `Rule` | `Lambert W Function: W is the inverse of w` | `w*e**w; real branches W_0 on [-1/e, inf) (W_0 >= -1) and W_(-1) on [-1/e, 0) (W_(-1) <= -1), with W_0(-1/e) = W_(-1)(-1/e) = -1; complex branches W_k for integers k; W'(x) = W(x)/(x*(1 + W(x))) for x != 0, -1/e` |
| 246 | `85184e7c` | `Rule` | `Trigonometric Equation Strategy` | `reduce to one function of one argument using identities (Pythagorean, double angle, sum-to-product), substitute t = sin x, cos x, tan x or t = tan(x/2) (Weierstrass), solve the algebraic equation, then write all x with the periodic general solution and check restrictions (denominators, domains, squaring)` |
| 247 | `c2110e81` | `Rule` | `Periodicity of General Solutions` | `sin and cos have period 2*pi; tan and cot have period pi; equations f(k*x) = c have period 2*pi/k (or pi/k); intersect solution families carefully, because the union of arithmetic progressions may simplify (x = k*pi and x = pi/2 + k*pi give x = k*pi/2)` |
| 248 | `518722b3` | `Rule` | `Principal-Value Conventions` | `arcsin takes values in [-pi/2, pi/2], arccos in [0, pi], arctan in (-pi/2, pi/2), arccot in (0, pi) (one convention); arcsin(sin x) = x only for x in [-pi/2, pi/2], arccos(cos x) = abs(x) for x in [-pi, pi], arctan(tan x) = x for x in (-pi/2, pi/2)` |


#### P04.C02 Rational, Radical & Absolute-Value Equation Table  (leaves 249..302, 54 leaves)

| ord | key | kind | expression | solution set |
|---:|:---|:---|:---|:---|
| | | | **Rational equations** | |
| 249 | `5136b72c` | `Row` | `1/x + 1/(x + 1) = 5/6` | `5*x**2 - 7*x - 6 = 0, x = 2 or x = -3/5 (both valid)` |
| 250 | `9f367ccc` | `Row` | `x/(x - 1) = 1/(x - 1) + 2` | `clearing denominators gives x = 1 + 2*(x - 1), x = 1, which makes a denominator vanish: no solution (extraneous root)` |
| 251 | `229dc7c3` | `Row` | `1/a + 1/b = 1/t (work problems, parallel resistors)` | `t = a*b/(a + b); combined rate adds: 1/t = 1/a + 1/b` |
| 252 | `ebc90b37` | `Row` | `a/b = c/d (proportion)` | `a*d = b*c for b, d != 0 (cross multiplication)` |
| 253 | `fcb8d91f` | `Row` | `(x**2 - 1)/(x - 1) = 2` | `x + 1 = 2 for x != 1, so x = 1 is excluded: no solution` |
| 254 | `70c651c4` | `Row` | `x + 1/x = c` | `x**2 - c*x + 1 = 0, x = (c +- sqrt(c**2 - 4))/2; real iff abs(c) >= 2; roots are reciprocals` |
| 255 | `5272ba73` | `Row` | `1/(x - a) + 1/(x - b) = 1/c` | `c*(2*x - a - b) = (x - a)*(x - b), a quadratic; roots x = ((a + b + 2*c) +- sqrt((a - b)**2 + 4*c**2))/2` |
| 256 | `49452259` | `Row` | `Rational inequality (x - 1)/(x + 2) >= 0` | `x < -2 or x >= 1 (zero at 1 included, pole at -2 excluded)` |
| 257 | `bfc79557` | `Row` | `Rational inequality 1/x < 1` | `x < 0 or x > 1` |
| 258 | `460efbd2` | `Row` | `Rational inequality (x + 1)/(x - 3) <= 2` | `(x + 1 - 2*(x - 3))/(x - 3) = (7 - x)/(x - 3) <= 0: x < 3 or x >= 7` |
| 259 | `f79a408a` | `Row` | `Polynomial inequality (x - 1)*(x + 2)**2*(x - 3) < 0` | `1 < x < 3 with x != -2 (the factor (x + 2)**2 does not change sign; -2 is a zero so it is excluded for strict <)` |
| 260 | `f07513e9` | `Row` | `Polynomial inequality x**3 - 3*x + 1 > 0` | `x in (-1.8794, 0.3473) or x > 1.5321 (roots 2*cos(8*pi/9), 2*cos(4*pi/9), 2*cos(2*pi/9))` |
| 261 | `3e65dfd9` | `Row` | `Quadratic inequality x**2 - 5*x + 6 < 0` | `2 < x < 3` |
| 262 | `c8f20771` | `Row` | `Quadratic inequality x**2 + x + 1 > 0` | `all real x (discriminant -3 < 0)` |
| 263 | `9fb1f88d` | `Row` | `Quartic inequality x**4 - 5*x**2 + 4 <= 0` | `-2 <= x <= -1 or 1 <= x <= 2` |
| | | | **Radical equations** | |
| 264 | `161683b4` | `Row` | `sqrt(x + 2) = x` | `squaring: x**2 - x - 2 = 0, x = 2 or -1; x = -1 gives sqrt(1) = 1 != -1 (extraneous): x = 2` |
| 265 | `d16fb701` | `Row` | `sqrt(2*x + 3) = x` | `x**2 - 2*x - 3 = 0, x = 3 or -1; only x = 3 is valid` |
| 266 | `ec16b3bb` | `Row` | `sqrt(x + a) + sqrt(x + b) = c` | `x = ((c**2 + b - a)/(2*c))**2 - b, valid iff c > 0, c**2 + b - a >= 0 and c**2 + a - b >= 0` |
| 267 | `2dd9316e` | `Row` | `sqrt(x) + sqrt(x + 7) = 7` | `x = 9 (3 + 4 = 7)` |
| 268 | `4f0db199` | `Row` | `sqrt(x + 5) - sqrt(x - 3) = 2` | `x = 4 (3 - 1 = 2); the squared forms give a single valid root` |
| 269 | `53c7bfb0` | `Row` | `Cube-root equation x**(2/3) - 3*x**(1/3) + 2 = 0` | `u = x**(1/3) = 1 or 2, so x = 1 or x = 8 (valid for real cube roots of any sign)` |
| 270 | `f2effcb7` | `Row` | `x**(1/2) = x**(1/3)` | `x = 0 or x = 1 (x >= 0 required)` |
| 271 | `65c557f0` | `Row` | `Equation with two radicals sqrt(3*x + 1) = sqrt(x + 5)` | `3*x + 1 = x + 5, x = 2 (check: both sides sqrt 7)` |
| 272 | `d5a0912c` | `Row` | `Equation sqrt(x**2 - 4) = x - 1` | `x**2 - 4 = x**2 - 2*x + 1, so x = 5/2; check: sqrt(9/4) = 3/2 = x - 1 valid` |
| 273 | `266d0437` | `Row` | `Radical inequality sqrt(x) < x` | `x > 1 (and x = 0 gives equality); sqrt(x) < 2 gives 0 <= x < 4` |
| 274 | `ba6ac096` | `Row` | `Radical inequality sqrt(x + 2) > x` | `-2 <= x < 2 (for x >= 0 square: x + 2 > x**2 gives x < 2; every x in [-2, 0) holds since the root is nonnegative)` |
| 275 | `e2b1f7c6` | `Row` | `Equation with nested radical sqrt(x + sqrt(x)) = 2` | `square: x + sqrt(x) = 4, u = sqrt(x): u**2 + u - 4 = 0, u = (-1 + sqrt(17))/2, x = (9 - sqrt(17))/2 = 2.4384` |
| 276 | `9732f3a7` | `Row` | `Equation with fractional powers x**(5/2) = 32` | `x = 32**(2/5) = 4 (x >= 0)` |
| 277 | `81ecb5dd` | `Row` | `Reciprocal radical equation 1/sqrt(x) + sqrt(x) = 5/2` | `u = sqrt(x): u**2 - 5*u/2 + 1 = 0, u = 2 or 1/2, x = 4 or 1/4` |
| 278 | `b842a7d7` | `Row` | `Equation (x - 1)**(1/3) = 2` | `x = 9 (cube both sides, no extraneous roots for odd powers)` |
| 279 | `6bec8b96` | `Row` | `Equation of the form sqrt(f) + sqrt(g) = h` | `isolate, square to get 2*sqrt(f*g) = h**2 - f - g, require the right side >= 0, square again and check` |
| | | | **Absolute-value equations and inequalities** | |
| 280 | `5342f676` | `Row` | `abs(x) = a, a >= 0` | `x = a or x = -a (x = 0 when a = 0; no solution when a < 0)` |
| 281 | `f8365c48` | `Row` | `abs(x - a) = b, b >= 0` | `x = a + b or x = a - b` |
| 282 | `dbdd68b4` | `Row` | `abs(2*x - 3) = 5` | `x = 4 or x = -1` |
| 283 | `ed8bd1f2` | `Row` | `abs(x - 1) = abs(x + 3)` | `x - 1 = -(x + 3), x = -1 (the other branch gives 1 = -3: impossible)` |
| 284 | `b386f35d` | `Row` | `abs(f(x)) = abs(g(x))` | `f = g or f = -g` |
| 285 | `d2f3cf91` | `Row` | `abs(x**2 - 1) = x + 1` | `cases: x**2 - 1 = x + 1 gives x = 2 or -1; x**2 - 1 = -(x + 1) gives x = 0 or -1; with x + 1 >= 0 all of x = -1, 0, 2 are valid` |
| 286 | `3be627fd` | `Row` | `abs(x - a) + abs(x - b) = c (a < b)` | `no solution if c < b - a; the whole segment [a, b] if c = b - a; otherwise two solutions x = (a + b - c)/2 and x = (a + b + c)/2` |
| 287 | `9b871fa3` | `Row` | `abs(x - a) < abs(x - b), a < b` | `x < (a + b)/2 (points nearer to a than to b)` |
| 288 | `38cb34e5` | `Row` | `abs(x) < a` | `-a < x < a (a > 0); empty if a <= 0` |
| 289 | `2cc6a4d3` | `Row` | `abs(x) > a` | `x < -a or x > a (a >= 0); all real x if a < 0` |
| 290 | `aa7e4329` | `Row` | `abs(x - 2) <= 3` | `-1 <= x <= 5` |
| 291 | `7a3fb86f` | `Row` | `abs(2*x + 1) > 5` | `x < -3 or x > 2` |
| 292 | `377a27d2` | `Row` | `abs(x - 1) + abs(x + 1) < 4` | `-2 < x < 2` |
| 293 | `799a0859` | `Row` | `abs(x + 1) - abs(x - 2) >= 1` | `x >= 1 (piecewise: x <= -1 gives -3 >= 1 false; -1 < x < 2 gives 2*x - 1 >= 1 so x >= 1; x >= 2 gives 3 >= 1 true)` |
| 294 | `d2224072` | `Row` | `Triangle inequality` | `abs(a + b) <= abs(a) + abs(b); abs(abs(a) - abs(b)) <= abs(a - b); equality iff a*b >= 0 (resp. a*b <= 0 for the difference form)` |
| 295 | `2db7b5ee` | `Row` | `Piecewise-linear equation f(x) = abs(x) + abs(x - 1) = c` | `no solution for c < 1; the segment [0, 1] for c = 1; x = (1 - c)/2 and x = (1 + c)/2 for c > 1` |
| 296 | `c4d2e28c` | `Row` | `abs(abs(x) - 1) = 1/2` | `abs(x) = 3/2 or 1/2, so x = +-3/2, +-1/2` |
| 297 | `f65ff043` | `Row` | `abs(x) = x**2` | `x = 0, 1, -1 (abs(x)*(abs(x) - 1) = 0)` |
| 298 | `0c7c8a59` | `Row` | `Floor equation floor(x) = n` | `n <= x < n + 1 (n an integer); ceil(x) = n iff n - 1 < x <= n` |
| 299 | `6863dbfe` | `Row` | `Fractional part equation {x} = 1/2` | `x = n + 1/2, n in Z; x = floor(x) + {x} with 0 <= {x} < 1` |
| 300 | `1f456fa0` | `Row` | `Sign function equation sgn(x) = x` | `x in {-1, 0, 1}` |
| 301 | `41f870c8` | `Row` | `Max/min equation max(x, 2*x - 3) = 4` | `x = 7/2 (for x <= 3 the maximum is x and cannot equal 4; for x >= 3 it is 2*x - 3 = 4)` |
| 302 | `db8da287` | `Row` | `Floor equation floor(2*x) = x` | `x = 0 only (the equation forces x to be an integer, and then floor(2*x) = 2*x = x gives x = 0)` |


#### P04.C03 Exponential, Logarithmic & Lambert W Equation Table  (leaves 303..366, 64 leaves)

| ord | key | kind | expression | solution |
|---:|:---|:---|:---|:---|
| | | | **Exponential equations** | |
| 303 | `d3368e7d` | `Row` | `a**x = b (a > 0, a != 1, b > 0)` | `x = ln(b)/ln(a) = log_a(b); no real solution for b <= 0` |
| 304 | `288ce6e5` | `Row` | `a**f(x) = a**g(x) (a > 0, a != 1)` | `f(x) = g(x)` |
| 305 | `b488d98e` | `Row` | `a**f(x) = b**g(x)` | `f(x)*ln(a) = g(x)*ln(b) (take logarithms)` |
| 306 | `b651ab6e` | `Row` | `a*b**x = c*d**x` | `x = ln(c/a)/ln(b/d) for b != d and c/a > 0` |
| 307 | `572dbe0e` | `Row` | `e**(2*x) - 3*e**x + 2 = 0` | `u = e**x: u = 1 or 2, so x = 0 or x = ln(2)` |
| 308 | `27112814` | `Row` | `2**(2*x) - 5*2**x + 4 = 0` | `u = 2**x: u = 1 or 4, so x = 0 or x = 2` |
| 309 | `081a9493` | `Row` | `4**x - 3*2**x - 4 = 0` | `u = 2**x: u = 4 or -1; only u = 4 is positive, x = 2` |
| 310 | `5bd2ef34` | `Row` | `a**x + a**(-x) = c` | `real solutions iff c >= 2: x = +-ln((c + sqrt(c**2 - 4))/2)/ln(a), i.e. x = +-acosh(c/2)/ln(a)` |
| 311 | `07a68182` | `Row` | `a**x - a**(-x) = c` | `x = asinh(c/2)/ln(a) = ln((c + sqrt(c**2 + 4))/2)/ln(a)` |
| 312 | `5ab84bb6` | `Row` | `Sum of exponentials with different bases 2**x + 3**x = 5` | `x = 1 (the left side is strictly increasing, hence the root is unique)` |
| 313 | `64108561` | `Row` | `Exponential-polynomial e**x = 1 + x` | `only x = 0 (convexity: e**x >= 1 + x with equality at 0)` |
| 314 | `b35f72c1` | `Row` | `Exponential vs linear e**x = c*x` | `no real root for c < e, one double root x = 1 for c = e, two roots -W_0(-1/c) and -W_(-1)(-1/c) for c > e` |
| 315 | `ac4865a3` | `Row` | `Exponent with base x x**x = a` | `x = ln(a)/W(ln a) for a >= 1 (principal branch; for 1/e**(1/e) <= a < 1 there is also a second root with W_(-1))` |
| 316 | `8bb00913` | `Row` | `x**x = 1` | `x = 1 (for x > 0); with negative integers x = -1 also satisfies (-1)**(-1) = -1 != 1: only x = 1` |
| 317 | `ad50e58b` | `Row` | `x**y = y**x with y = (1 + 1/t)*x` | `x = (1 + 1/t)**t, y = (1 + 1/t)**(t + 1) for t > 0 parametrize the positive solutions besides x = y; the integer pair is (2, 4)` |
| 318 | `cfda0c58` | `Row` | `Equation with variable base and exponent x**(x**2) = x**4` | `x = 1 or x**2 = 4: x = 2 (x = -1 gives (-1)**1 = -1 vs 1: no); x > 0 only` |
| 319 | `5a462296` | `Row` | `Compound interest solve for time A = P*(1 + r)**t` | `t = ln(A/P)/ln(1 + r); continuous: t = ln(A/P)/r; doubling time ln(2)/ln(1 + r) ~ 0.693/r` |
| 320 | `574615ba` | `Row` | `Half-life equation N = N_0*(1/2)**(t/T)` | `t = T*ln(N_0/N)/ln(2)` |
| 321 | `d56191c9` | `Row` | `Exponential growth/decay y = y_0*e**(k*t)` | `k = ln(y_1/y_0)/t_1; time to reach y: t = ln(y/y_0)/k` |
| 322 | `8c254555` | `Row` | `Logistic equation solve y = L/(1 + e**(-k*(t - t_0)))` | `t = t_0 - (1/k)*ln(L/y - 1) for 0 < y < L` |
| 323 | `7bc4c15f` | `Row` | `Exponential inequality a**x < b (b > 0)` | `x < log_a(b) for a > 1 and x > log_a(b) for 0 < a < 1; for b <= 0 there is no solution since a**x > 0` |
| 324 | `948ec015` | `Row` | `Exponential inequalities 2**x > 8 and (1/2)**x > 8` | `x > 3 for the first, x < -3 for the second` |
| 325 | `1c69ad61` | `Row` | `Exponential inequality e**(2*x) - 3*e**x + 2 < 0` | `(e**x - 1)*(e**x - 2) < 0: 0 < x < ln(2)` |
| | | | **Logarithmic equations** | |
| 326 | `5c876bf1` | `Row` | `log_a(x) = b (a > 0, a != 1)` | `x = a**b (x > 0 automatically)` |
| 327 | `76ca1437` | `Row` | `log_a(f) = log_a(g)` | `f = g with f > 0, g > 0` |
| 328 | `01457b7c` | `Row` | `ln(x) + ln(x - 1) = ln(2)` | `x*(x - 1) = 2, x = 2 or -1; domain x > 1: x = 2 only` |
| 329 | `eec2683f` | `Row` | `log_2(x) + log_2(x - 2) = 3` | `x*(x - 2) = 8, x = 4 or -2; x > 2: x = 4` |
| 330 | `8830ee92` | `Row` | `log(x**2) = 2*log(x)` | `true only for x > 0; in general log(x**2) = 2*log(abs(x)) for x != 0` |
| 331 | `275ef6e9` | `Row` | `log_x(8) = 3` | `x**3 = 8, x = 2 (base x > 0, x != 1)` |
| 332 | `b31838d5` | `Row` | `log_x(2) + log_2(x) = 5/2` | `t = log_2(x): t + 1/t = 5/2, t = 2 or 1/2, x = 4 or sqrt(2)` |
| 333 | `062bf6c0` | `Row` | `x**(log(x)) = 100*x (log base 10)` | `(log x)**2 = 2 + log x, log x = 2 or -1, x = 100 or 1/10` |
| 334 | `808f6cff` | `Row` | `log(x - 1) + log(x + 1) = log(3)` | `x**2 - 1 = 3, x = 2 (x = -2 violates x > 1)` |
| 335 | `f1b34515` | `Row` | `log_a(x) = log_b(x)` | `x = 1 when a != b (both vanish)` |
| 336 | `52d68587` | `Row` | `ln(ln(x)) = 1` | `x = e**e = 15.154` |
| 337 | `ec45a4b4` | `Row` | `e**(ln x) = x vs ln(e**x) = x` | `identities for x > 0 and all real x respectively` |
| 338 | `69226d08` | `Row` | `Logarithmic inequality log_2(x) < 3` | `0 < x < 8` |
| 339 | `42266535` | `Row` | `Logarithmic inequality log_(1/2)(x) < 3` | `x > 1/8` |
| 340 | `8768831a` | `Row` | `Logarithmic inequality log(x - 1) + log(x + 1) < log(3)` | `1 < x < 2` |
| 341 | `0c9ba057` | `Row` | `Logarithm of absolute value ln abs(x - 1) = 0` | `x = 0 or x = 2` |
| 342 | `5d729ce2` | `Row` | `Logarithmic equation with quadratic ln(x)**2 - 3*ln(x) + 2 = 0` | `ln x = 1 or 2, x = e or e**2` |
| 343 | `93b71ed0` | `Row` | `Equation a**x = x (a > 1)` | `no real root for a > e**(1/e), one root at a = e**(1/e) (x = e), two roots otherwise: x = -W_0(-ln a)/ln a and x = -W_(-1)(-ln a)/ln a` |
| 344 | `48d9b4f3` | `Row` | `Equation x = a**x with 0 < a < 1` | `exactly one real root x = -W_0(-ln a)/ln a (the fixed point of the decreasing map x -> a**x)` |
| | | | **Lambert W equations** | |
| 345 | `a5c07340` | `Row` | `x*e**x = a` | `x = W(a): a >= -1/e real solution(s) W_0(a), and W_(-1)(a) also when -1/e <= a < 0` |
| 346 | `d0b60970` | `Row` | `x*e**(-x) = a` | `x = -W(-a) (principal real solutions for -a >= -1/e, i.e. a <= 1/e)` |
| 347 | `e782e178` | `Row` | `(x + c)*e**x = d` | `x = W(d*e**c) - c` |
| 348 | `fbceaca4` | `Row` | `x**2*e**x = a (a > 0)` | `x*e**(x/2) = +-sqrt(a), x = 2*W(+-sqrt(a)/2)` |
| 349 | `27876d52` | `Row` | `e**x = c*x` | `x = -W(-1/c) (see above), c >= e for real roots` |
| 350 | `84fc89ff` | `Row` | `x**a = b*e**x type, general trinomial of exp and linear: a**x = b*x + c` | `x = -c/b - W(-(ln(a)/b)*a**(-c/b))/ln(a), real iff the argument of W is >= -1/e` |
| 351 | `e9da4a04` | `Row` | `e**x = x + 2` | `x = -2 - W_0(-e**(-2)) = -1.8414 and x = -2 - W_(-1)(-e**(-2)) = 1.1462` |
| 352 | `775a2a5e` | `Row` | `x*ln(x) = a` | `x = e**(W(a)) = a/W(a) for a >= -1/e (x > 0)` |
| 353 | `c23732da` | `Row` | `x**x = a via W` | `x = e**(W(ln a)) = ln(a)/W(ln a) for ln a >= -1/e` |
| 354 | `cd45464c` | `Row` | `x + e**x = 0` | `x = -W(1) = -0.5671432904` |
| 355 | `b2e33a44` | `Row` | `ln(x) = x - 2` | `x = -W_0(-e**(-2)) = 0.1586 and x = -W_(-1)(-e**(-2)) = 3.1462` |
| 356 | `5134a4a1` | `Row` | `2**x = x**2 via W` | `x = 2, 4 (W_0 and W_(-1) at -ln(2)/2) and x = -(2/ln 2)*W_0(ln(2)/2) = -0.7667` |
| 357 | `2de76985` | `Row` | `Lambert W identities` | `W(x)*e**W(x) = x; e**W(x) = x/W(x); W(x*e**x) = x for x >= -1 (W_0); W(x*ln(x)) = ln(x) for x >= 1/e (W_0)` |
| 358 | `0f23d38e` | `Row` | `Lambert W derivative` | `W'(x) = W(x)/(x*(1 + W(x))) = 1/(x + e**W(x))` |
| 359 | `ba4b7b5b` | `Row` | `Lambert W integral` | `integral W(x) dx = x*(W(x) - 1 + 1/W(x)) + C` |
| 360 | `a687fb9b` | `Row` | `Lambert W asymptotics` | `W_0(x) ~ ln(x) - ln(ln(x)) + ln(ln(x))/ln(x) as x -> inf; W_0(x) = x - x**2 + 3*x**3/2 - 8*x**4/3 + ... near 0` |
| 361 | `2a3e92b5` | `Row` | `Lambert W power series` | `W_0(x) = sum_(n>=1) (-n)**(n-1)*x**n/n! for abs(x) < 1/e` |
| 362 | `f03b164c` | `Row` | `Lambert W special values` | `W_0(0) = 0; W_0(e) = 1; W_0(-1/e) = -1; W_0(1) = 0.5671432904 (omega constant); W_0(-ln(2)/2) = -ln(2); W_(-1)(-ln(2)/2) = -2*ln(2)` |
| 363 | `c0b7cf5f` | `Row` | `Complex branches of W` | `W_k(x) for integers k are the solutions w = log(x) + 2*pi*i*k - log(w); the branch points are x = 0 (all branches except W_0) and x = -1/e (W_0, W_1, W_(-1))` |
| 364 | `2b0e98bf` | `Row` | `Wright omega function` | `omega(z) = W_(K(z))(e**z) solves w + ln(w) = z with a single-valued continuation; omega(x) for real x is the unique positive solution of w + ln(w) = x` |
| 365 | `964fe6db` | `Row` | `Delay differential/steady-state use` | `the characteristic equation s + a = b*e**(-s*tau) has roots s = -a + W_k(b*tau*e**(a*tau))/tau for each branch k` |
| 366 | `82bdaab9` | `Row` | `Planck/Wien displacement equation (5 - x)*e**x = 5` | `x = 5 + W_0(-5*e**(-5)) = 4.965114231744276 (Wien's constant b = h*c/(k*x*T))` |


#### P04.C04 Numerical Solutions of Standard Transcendental Equations  (leaves 367..412, 46 leaves)

| ord | key | kind | expression | numerical solution (Newton, verified by residual) |
|---:|:---|:---|:---|:---|
| | | | **Standard transcendental equations** | |
| 367 | `5d93e19a` | `Row` | `cos(x) = x` | `x = 0.739085133215 (Dottie number, unique real root (fixed point of cos, contraction on [0, 1]))` |
| 368 | `77d0b5c5` | `Row` | `e**(-x) = x` | `x = 0.567143290410 (x = W_0(1) = Omega)` |
| 369 | `a95da739` | `Row` | `x = 2*sin(x), x > 0` | `x = 1.895494267034 (unique positive root)` |
| 370 | `450af20a` | `Row` | `tan(x) = x, root near 4.4` | `x = 4.493409457909 (n-th positive root near (n + 1/2)*pi - 1/((n + 1/2)*pi))` |
| 371 | `fa97f176` | `Row` | `tan(x) = x, root near 7.7` | `x = 7.725251836938 (n-th positive root near (n + 1/2)*pi - 1/((n + 1/2)*pi))` |
| 372 | `95971580` | `Row` | `tan(x) = x, root near 10.9` | `x = 10.904121659429 (n-th positive root near (n + 1/2)*pi - 1/((n + 1/2)*pi))` |
| 373 | `73383517` | `Row` | `tan(x) = x, root near 14.0` | `x = 14.066193912831 (n-th positive root near (n + 1/2)*pi - 1/((n + 1/2)*pi))` |
| 374 | `4759dece` | `Row` | `x*ln(x) = 1` | `x = 1.763222834352 (x = e**(W_0(1)) = 1/W_0(1))` |
| 375 | `8cb00aa6` | `Row` | `x**x = 2` | `x = 1.559610469462 (x = ln(2)/W_0(ln 2))` |
| 376 | `cdc40046` | `Row` | `x**3 - 2*x - 5 = 0` | `x = 2.094551481542 (Wallis's classic cubic (Newton's example); only real root)` |
| 377 | `e743f9d2` | `Row` | `x**3 - x - 1 = 0` | `x = 1.324717957245 (plastic number, only real root, a Pisot number)` |
| 378 | `ad3bb6e4` | `Row` | `x**5 - x - 1 = 0` | `x = 1.167303978261 (only real root; Galois group S_5 (not solvable by radicals))` |
| 379 | `b29b5bd8` | `Row` | `x**3 - x**2 + 1 = 0` | `x = -0.754877666247 (only real root; x**5 + x + 1 = (x**2 + x + 1)*(x**3 - x**2 + 1))` |
| 380 | `a68a275e` | `Row` | `x**5 + x - 1 = 0` | `x = 0.754877666247 (unique real root since f' = 5*x**4 + 1 > 0; here x**5 + x - 1 = (x**2 - x + 1)*(x**3 + x**2 - 1), so the root is also the root of x**3 + x**2 - 1)` |
| 381 | `8c2cb046` | `Row` | `e**x = 3*x, smaller root` | `x = 0.619061286736 (x = -W_0(-1/3))` |
| 382 | `8e1dc485` | `Row` | `e**x = 3*x, larger root` | `x = 1.512134551658 (x = -W_(-1)(-1/3))` |
| 383 | `4128f6c7` | `Row` | `e**x = x + 2, positive root` | `x = 1.146193220621 (x = -2 - W_(-1)(-e**(-2)))` |
| 384 | `fd90ce4b` | `Row` | `e**x = x + 2, negative root` | `x = -1.841405660437 (x = -2 - W_0(-e**(-2)))` |
| 385 | `73f976da` | `Row` | `sin(x) = x/2, x > 0` | `x = 1.895494267034 (same as x = 2*sin(x))` |
| 386 | `a3aa3bc8` | `Row` | `cosh(x)*cos(x) = -1 (clamped-free beam), first positive root` | `x = 1.875104068712 (beam frequency equation, roots near (n + 1/2)*pi)` |
| 387 | `7c8d51ca` | `Row` | `cosh(x)*cos(x) = 1, first positive root` | `x = 4.730040744863 (free-free / clamped-clamped beam equation, roots near (n + 1/2)*pi)` |
| 388 | `3f304f89` | `Row` | `e**x = x**2` | `one real root x = -0.703467422498 (x = -2*W_0(1/2) = -0.7034674225, since x**2 = e**x gives x = -e**(x/2))` |
| 389 | `42c729ac` | `Row` | `2**x = x**2` | `real roots x = -0.766664695962, 2 and 4 (x = -(2/ln 2)*W_0(ln(2)/2) = -0.7666646960; x = 2, 4 from W_0 and W_(-1) of -ln(2)/2)` |
| 390 | `1f980b03` | `Row` | `tanh(x) = x/2` | `x = 0 and x = +-1.915008048155 (nonzero roots exist because the slope of tanh at 0 exceeds 1/2)` |
| 391 | `78c02c69` | `Row` | `x*e**x = 2` | `x = W_0(2) = 0.852605502014` |
| 392 | `4855c6a3` | `Row` | `ln(x) = 1/x` | `x = 1.763222834352 (x = e**(W_0(1)) = 1.7632... since x*ln(x) = 1)` |
| 393 | `63d3d888` | `Row` | `tan(x) = 1/x, smallest positive root` | `x = 0.860333589019` |
| 394 | `9fa98c34` | `Row` | `cos(x) = x**2` | `x = +-0.824132312303` |
| 395 | `08606b40` | `Row` | `e**(-x) = sin(x), smallest positive root` | `x = 0.588532743982` |
| 396 | `8db00c39` | `Row` | `x**x = 3` | `x = 1.825455022925 (x = ln(3)/W_0(ln 3))` |
| 397 | `af9cdd94` | `Row` | `J_0(x) = 0, zeros j_(0,1..4)` | `2.404825558, 5.520078110, 8.653727913, 11.791534439 (Newton with the power series; zeros ~ (k - 1/4)*pi + 1/(8*(k - 1/4)*pi))` |
| 398 | `dec33ea5` | `Row` | `W_0(1)` | `0.567143290410 (satisfies w*e**w = 1)` |
| 399 | `5743b739` | `Row` | `W_0(e)` | `1.000000000000 (satisfies w*e**w = e)` |
| 400 | `d594c489` | `Row` | `W_0(10)` | `1.745528002741 (satisfies w*e**w = 10)` |
| 401 | `851b3d55` | `Row` | `W_0(100)` | `3.385630140290 (satisfies w*e**w = 100)` |
| 402 | `e6cdfca6` | `Row` | `W_0(-0.1)` | `-0.111832559159 (satisfies w*e**w = -0.1)` |
| 403 | `0ed07a35` | `Row` | `W_0(-0.2)` | `-0.259171101819 (satisfies w*e**w = -0.2)` |
| 404 | `82d36f68` | `Row` | `W_0(-0.3)` | `-0.489402227180 (satisfies w*e**w = -0.3)` |
| 405 | `ef12aaa1` | `Row` | `W_(-1)(-0.1)` | `-3.577152063957 (satisfies w*e**w = -0.1)` |
| 406 | `770faf22` | `Row` | `W_(-1)(-0.2)` | `-2.542641357774 (satisfies w*e**w = -0.2)` |
| 407 | `530d37df` | `Row` | `W_(-1)(-0.3)` | `-1.781337023422 (satisfies w*e**w = -0.3)` |
| 408 | `9fc07a43` | `Row` | `W_0(0.5)` | `0.351733711249 (satisfies w*e**w = 0.5)` |
| 409 | `76c05c56` | `Row` | `W_0(2)` | `0.852605502014 (satisfies w*e**w = 2)` |
| 410 | `61cb01b9` | `Row` | `W_0(1000)` | `5.249602852402 (satisfies w*e**w = 1000)` |
| 411 | `7d4056c5` | `Row` | `W_0(-1/e) = W_(-1)(-1/e)` | `-1 (branch point, derivative infinite)` |
| 412 | `d2c56a58` | `Row` | `W_0(0)` | `0; W_0(e) = 1; W_0(1) = Omega = 0.567143290409 (the omega constant, Omega*e**Omega = 1)` |


#### P04.C05 Trigonometric Equation Solution Table  (leaves 413..492, 80 leaves)

| ord | key | kind | expression | general solution (k integer) |
|---:|:---|:---|:---|:---|
| | | | **Basic equations** | |
| 413 | `639f271d` | `Row` | `sin(x) = c (abs(c) <= 1)` | `x = (-1)**k*asin(c) + k*pi, equivalently x = asin(c) + 2*k*pi or x = pi - asin(c) + 2*k*pi` |
| 414 | `1cd321f0` | `Row` | `cos(x) = c (abs(c) <= 1)` | `x = +-acos(c) + 2*k*pi` |
| 415 | `ecfc8595` | `Row` | `tan(x) = c (any real c)` | `x = atan(c) + k*pi` |
| 416 | `20a58a6a` | `Row` | `cot(x) = c (any real c)` | `x = acot(c) + k*pi = atan(1/c) + k*pi for c != 0, x = pi/2 + k*pi for c = 0` |
| 417 | `3c574e94` | `Row` | `sec(x) = c (abs(c) >= 1)` | `x = +-acos(1/c) + 2*k*pi` |
| 418 | `c6f3b33e` | `Row` | `csc(x) = c (abs(c) >= 1)` | `x = (-1)**k*asin(1/c) + k*pi` |
| 419 | `15401a91` | `Row` | `sin(x) = 0` | `x = k*pi` |
| 420 | `144018fe` | `Row` | `sin(x) = 1` | `x = pi/2 + 2*k*pi` |
| 421 | `9804fd29` | `Row` | `sin(x) = -1` | `x = -pi/2 + 2*k*pi = 3*pi/2 + 2*k*pi` |
| 422 | `3fc01023` | `Row` | `sin(x) = 1/2` | `x = pi/6 + 2*k*pi or 5*pi/6 + 2*k*pi` |
| 423 | `66ac54c0` | `Row` | `sin(x) = -1/2` | `x = -pi/6 + 2*k*pi or 7*pi/6 + 2*k*pi` |
| 424 | `cbd90e77` | `Row` | `sin(x) = sqrt(2)/2` | `x = pi/4 + 2*k*pi or 3*pi/4 + 2*k*pi` |
| 425 | `9b35ed7e` | `Row` | `sin(x) = sqrt(3)/2` | `x = pi/3 + 2*k*pi or 2*pi/3 + 2*k*pi` |
| 426 | `959439c2` | `Row` | `cos(x) = 0` | `x = pi/2 + k*pi` |
| 427 | `96943b55` | `Row` | `cos(x) = 1` | `x = 2*k*pi` |
| 428 | `673b5cc0` | `Row` | `cos(x) = -1` | `x = pi + 2*k*pi` |
| 429 | `2818d174` | `Row` | `cos(x) = 1/2` | `x = +-pi/3 + 2*k*pi` |
| 430 | `a780bb9d` | `Row` | `cos(x) = -1/2` | `x = +-2*pi/3 + 2*k*pi` |
| 431 | `e633aa18` | `Row` | `cos(x) = sqrt(2)/2` | `x = +-pi/4 + 2*k*pi` |
| 432 | `38844189` | `Row` | `cos(x) = sqrt(3)/2` | `x = +-pi/6 + 2*k*pi` |
| 433 | `6b5c9ede` | `Row` | `tan(x) = 0` | `x = k*pi` |
| 434 | `6c5ca071` | `Row` | `tan(x) = 1` | `x = pi/4 + k*pi` |
| 435 | `ddee666c` | `Row` | `tan(x) = -1` | `x = -pi/4 + k*pi = 3*pi/4 + k*pi` |
| 436 | `9c3f2868` | `Row` | `tan(x) = sqrt(3)` | `x = pi/3 + k*pi` |
| 437 | `b7cc3f08` | `Row` | `tan(x) = 1/sqrt(3)` | `x = pi/6 + k*pi` |
| 438 | `77068a6d` | `Row` | `cot(x) = 0` | `x = pi/2 + k*pi` |
| 439 | `044a6c29` | `Row` | `sin(x) = c with abs(c) > 1` | `no real solution; complex solutions x = pi/2 + 2*k*pi +- i*acosh(c) for c > 1 (e.g. sin(z) = 2 has z = pi/2 + 2*k*pi +- i*ln(2 + sqrt(3)))` |
| 440 | `a2d25fda` | `Row` | `cos(x) = c with abs(c) > 1` | `no real solution; complex solutions x = 2*k*pi +- i*acosh(c) for c > 1 (cos(z) = 2 has z = 2*k*pi +- i*ln(2 + sqrt(3)))` |
| | | | **Equal-function equations** | |
| 441 | `e6df2ed7` | `Row` | `sin(x) = sin(a)` | `x = a + 2*k*pi or x = pi - a + 2*k*pi` |
| 442 | `eb2eb5fd` | `Row` | `cos(x) = cos(a)` | `x = +-a + 2*k*pi` |
| 443 | `2dbac249` | `Row` | `tan(x) = tan(a)` | `x = a + k*pi (cos x != 0, cos a != 0)` |
| 444 | `eb22732c` | `Row` | `sin(x) = cos(a)` | `x = pi/2 - a + 2*k*pi or x = pi/2 + a + 2*k*pi` |
| 445 | `537bed3d` | `Row` | `sin(x)**2 = sin(a)**2` | `x = +-a + k*pi` |
| 446 | `10513185` | `Row` | `cos(x)**2 = cos(a)**2` | `x = +-a + k*pi` |
| 447 | `df028451` | `Row` | `tan(x)**2 = tan(a)**2` | `x = +-a + k*pi` |
| 448 | `676815f7` | `Row` | `sin(m*x) = sin(n*x)` | `x = 2*k*pi/(m - n) or x = (pi + 2*k*pi)/(m + n) (m != +-n)` |
| 449 | `9f7c214d` | `Row` | `cos(m*x) = cos(n*x)` | `x = 2*k*pi/(m + n) or x = 2*k*pi/(m - n) (m != +-n)` |
| 450 | `f118ae55` | `Row` | `tan(m*x) = tan(n*x)` | `(m - n)*x = k*pi, x = k*pi/(m - n) with cos(m*x), cos(n*x) != 0` |
| 451 | `a2479219` | `Row` | `sin(3*x) = sin(x)` | `x = k*pi or x = pi/4 + k*pi/2` |
| 452 | `be99571f` | `Row` | `cos(3*x) = cos(x)` | `x = k*pi/2` |
| 453 | `48cb1c28` | `Row` | `tan(2*x) = tan(x)` | `x = k*pi (from 2*x = x + k*pi; the values x = pi/2 + k*pi are excluded because tan is undefined there)` |
| 454 | `d38ecea6` | `Row` | `sin(x) = -sin(a)` | `x = -a + 2*k*pi or x = pi + a + 2*k*pi` |
| 455 | `0c83d344` | `Row` | `sin(x) + sin(y) = 0` | `x = -y + 2*k*pi or x = pi + y + 2*k*pi` |
| 456 | `06e43681` | `Row` | `sin(x) = cos(x)` | `x = pi/4 + k*pi (tan x = 1)` |
| 457 | `6003bbfc` | `Row` | `sin(x) = -cos(x)` | `x = -pi/4 + k*pi (tan x = -1)` |
| | | | **Linear combinations and quadratic forms** | |
| 458 | `15756d1a` | `Row` | `a*sin(x) + b*cos(x) = c` | `solvable iff abs(c) <= R = sqrt(a**2 + b**2); x = (-1)**k*asin(c/R) - phi + k*pi with phi = atan2(b, a)` |
| 459 | `ebe24586` | `Row` | `a*sin(x) + b*cos(x) = c via Weierstrass` | `with t = tan(x/2): (c + b)*t**2 - 2*a*t + (c - b) = 0 (check separately the excluded case x = pi + 2*k*pi, i.e. cos x = -1: then -b = c)` |
| 460 | `1518793d` | `Row` | `sin(x) + cos(x) = 1` | `x = 2*k*pi or x = pi/2 + 2*k*pi` |
| 461 | `7b45bf99` | `Row` | `sin(x) + cos(x) = sqrt(2)` | `x = pi/4 + 2*k*pi (the maximum value R = sqrt(2))` |
| 462 | `21446db9` | `Row` | `sqrt(3)*sin(x) + cos(x) = 1` | `R = 2, phi = pi/6: sin(x + pi/6) = 1/2, x = 2*k*pi or x = 2*pi/3 + 2*k*pi` |
| 463 | `18f2dadc` | `Row` | `sin(x) - cos(x) = 0` | `x = pi/4 + k*pi` |
| 464 | `8b851b1d` | `Row` | `2*sin(x)**2 + sin(x) - 1 = 0` | `sin x = 1/2 or sin x = -1: x = pi/6 + 2*k*pi, 5*pi/6 + 2*k*pi, -pi/2 + 2*k*pi` |
| 465 | `e4c203e4` | `Row` | `2*cos(x)**2 - 3*cos(x) + 1 = 0` | `cos x = 1 or cos x = 1/2: x = 2*k*pi or x = +-pi/3 + 2*k*pi` |
| 466 | `74b7c1e1` | `Row` | `2*sin(x)**2 + 3*cos(x) = 0` | `2 - 2*cos(x)**2 + 3*cos(x) = 0: cos x = 2 (impossible) or cos x = -1/2: x = +-2*pi/3 + 2*k*pi` |
| 467 | `116ec046` | `Row` | `tan(x)**2 - tan(x) - 2 = 0` | `tan x = 2 or -1: x = atan(2) + k*pi or x = -pi/4 + k*pi` |
| 468 | `2c4d3a28` | `Row` | `sin(x)*cos(x) = c` | `sin(2*x) = 2*c (abs(c) <= 1/2): x = (-1)**k*asin(2*c)/2 + k*pi/2` |
| 469 | `253150db` | `Row` | `sin(x)**2 - cos(x)**2 = c` | `-cos(2*x) = c: x = +-acos(-c)/2 + k*pi` |
| 470 | `effd70a4` | `Row` | `sin(x)**4 + cos(x)**4 = 5/8` | `1 - sin(2*x)**2/2 = 5/8, sin(2*x) = +-sqrt(3)/2, x = +-pi/6 + k*pi/2 (equivalently cos(4*x) = -1/2)` |
| 471 | `ecbf4a08` | `Row` | `sin(x) + sin(2*x) + sin(3*x) = 0` | `sin(2*x)*(1 + 2*cos(x)) = 0: x = k*pi/2 or x = +-2*pi/3 + 2*k*pi` |
| 472 | `28057b56` | `Row` | `cos(x) + cos(3*x) = 0` | `2*cos(2*x)*cos(x) = 0: x = pi/4 + k*pi/2 or x = pi/2 + k*pi` |
| 473 | `c95cff28` | `Row` | `sin(x) + sin(3*x) = 0` | `2*sin(2*x)*cos(x) = 0: x = k*pi/2` |
| 474 | `d3ff10e5` | `Row` | `cos(x) - cos(2*x) = 0` | `cos 2x = cos x: x = 2*k*pi/3` |
| | | | **Inverse-trigonometric equations (state the domain first)** | |
| 475 | `6d2b347c` | `Row` | `arcsin(x) = c, -pi/2 <= c <= pi/2` | `x = sin(c); no solution if c is outside [-pi/2, pi/2]` |
| 476 | `a27c48df` | `Row` | `arccos(x) = c, 0 <= c <= pi` | `x = cos(c); no solution if c is outside [0, pi]` |
| 477 | `ae9efccf` | `Row` | `arctan(x) = c, abs(c) < pi/2` | `x = tan(c)` |
| 478 | `b73c8709` | `Row` | `arcsin(x) = arccos(x)` | `x = sqrt(2)/2 (take sin: x = sqrt(1 - x**2) with x >= 0)` |
| 479 | `589acaf1` | `Row` | `arcsin(2*x) = arccos(x)` | `2*x = sqrt(1 - x**2) with x >= 0, so x = 1/sqrt(5) (x = -1/sqrt(5) is extraneous)` |
| 480 | `839f958f` | `Row` | `arctan(x) + arctan(2*x) = pi/4` | `(3*x)/(1 - 2*x**2) = 1 with 2*x**2 < 1: x = (-3 + sqrt(17))/4 = 0.2808 (the root (-3 - sqrt(17))/4 has 2*x**2 > 1 and gives the sum -3*pi/4)` |
| 481 | `37450279` | `Row` | `arctan(x) + arctan(1/x) = pi/2` | `true for all x > 0 (equals -pi/2 for x < 0)` |
| 482 | `3950f03a` | `Row` | `arcsin(x) + arcsin(sqrt(1 - x**2)) = pi/2` | `true for 0 <= x <= 1` |
| 483 | `ae7dd277` | `Row` | `arcsin(sin x) = x` | `only for -pi/2 <= x <= pi/2; for other x use arcsin(sin x) = (-1)**k*(x - k*pi) with k the nearest integer to x/pi` |
| 484 | `e828fa6a` | `Row` | `arccos(cos x) = abs(x)` | `for -pi <= x <= pi; periodic extension with period 2*pi` |
| 485 | `20992197` | `Row` | `arctan(tan x) = x` | `for -pi/2 < x < pi/2; in general x - pi*round(x/pi)` |
| 486 | `f5d6395d` | `Row` | `2*arcsin(x) = arccos(1 - 2*x**2)` | `true for 0 <= x <= 1 (and equals -arccos(...) for -1 <= x < 0)` |
| 487 | `fe25c5d7` | `Row` | `arctan(x) = arcsin(x/sqrt(1 + x**2))` | `for all real x` |
| 488 | `2bd8ca72` | `Row` | `arccos(x) = arctan(sqrt(1 - x**2)/x)` | `for 0 < x <= 1 (add pi for -1 <= x < 0)` |
| 489 | `b0a0efde` | `Row` | `Solving sin(arctan x) = 1/2` | `x/sqrt(1 + x**2) = 1/2, x = 1/sqrt(3)` |
| 490 | `1df10734` | `Row` | `Solving cos(2*arcsin x) = 1/2` | `1 - 2*x**2 = 1/2, x = +-1/2` |
| 491 | `c060bb07` | `Row` | `Solving arccos(x) = 2*arcsin(x)` | `arccos x = pi/2 - arcsin x, so 3*arcsin x = pi/2: x = 1/2` |
| 492 | `8221fe8b` | `Row` | `Solving arcsin(x) + arcsin(x*sqrt(3)) = pi/2` | `with A + B = pi/2 we get sin(B) = cos(A): sqrt(3)*x = sqrt(1 - x**2), so x = 1/2` |


#### P04.C06 Hyperbolic & Mixed Trigonometric-Exponential Equation Table  (leaves 493..513, 21 leaves)

| ord | key | kind | expression | solution |
|---:|:---|:---|:---|:---|
| | | | **Hyperbolic equations** | |
| 493 | `7b3a175c` | `Row` | `sinh(x) = c (any real c)` | `x = asinh(c) = ln(c + sqrt(c**2 + 1))` |
| 494 | `064f4365` | `Row` | `cosh(x) = c (c >= 1)` | `x = +-acosh(c) = +-ln(c + sqrt(c**2 - 1)); no real solution for c < 1` |
| 495 | `112d5c41` | `Row` | `tanh(x) = c (abs(c) < 1)` | `x = atanh(c) = (1/2)*ln((1 + c)/(1 - c))` |
| 496 | `5f65312e` | `Row` | `coth(x) = c (abs(c) > 1)` | `x = (1/2)*ln((c + 1)/(c - 1))` |
| 497 | `a0a6b5c1` | `Row` | `sech(x) = c (0 < c <= 1)` | `x = +-ln((1 + sqrt(1 - c**2))/c)` |
| 498 | `fe4f063b` | `Row` | `csch(x) = c (c != 0)` | `x = ln(1/c + sqrt(1/c**2 + 1)) for c > 0; x = asinh(1/c) in general` |
| 499 | `4cef8360` | `Row` | `a*cosh(x) + b*sinh(x) = c` | `with u = e**x > 0: ((a + b)/2)*u**2 - c*u + (a - b)/2 = 0; solutions x = ln(u) for positive roots` |
| 500 | `6b74e873` | `Row` | `cosh(x) = 2*sinh(x)` | `e**x + e**(-x) = 2*e**x - 2*e**(-x), so e**(2*x) = 3 and x = ln(3)/2` |
| 501 | `2cc93bc7` | `Row` | `sinh(x) = x` | `only x = 0 (sinh x > x for x > 0 and < x for x < 0)` |
| 502 | `d285475e` | `Row` | `tanh(x) = x` | `only x = 0 (abs(tanh x) < abs(x) for x != 0)` |
| 503 | `a90d86d5` | `Row` | `cosh(x) = c*x` | `two positive real roots iff c > 1.5088795 (the minimum of cosh(x)/x is attained at the solution x = 1.1996786 of x*tanh(x) = 1); one double root at equality; none below (c > 0)` |
| 504 | `d8bb0f20` | `Row` | `Catenary parameter equation sinh(u)/u = k (k > 1)` | `unique positive u solving sinh(u) = k*u (convex growth: sinh u/u increases from 1 to infinity); for a hanging chain of length S between supports of span L, u = L/(2*a) and sinh(u)/u = S/L` |
| 505 | `38f33781` | `Row` | `Hyperbolic quadratic 2*cosh(x)**2 - 3*cosh(x) + 1 = 0` | `cosh x = 1 or cosh x = 1/2 (rejected since cosh x >= 1): x = 0` |
| 506 | `f14e6fdc` | `Row` | `Hyperbolic equation sinh(x) + cosh(x) = c (c > 0)` | `e**x = c, so x = ln(c)` |
| 507 | `2dfd0efb` | `Row` | `Complex exponential equation e**(i*z) = c (c != 0)` | `z = -i*ln(c) + 2*k*pi = arg(c) - i*ln(abs(c)) + 2*k*pi` |
| 508 | `0c8d9ad9` | `Row` | `Complex equation z**n = w` | `z = abs(w)**(1/n)*e**(i*(arg(w) + 2*k*pi)/n), k = 0..n-1` |
| 509 | `c49dd12a` | `Row` | `Complex equation e**z = w (w != 0)` | `z = ln(abs(w)) + i*(arg(w) + 2*k*pi)` |
| 510 | `2660ab28` | `Row` | `Complex equation sinh(z) = c` | `z = asinh(c) + 2*k*pi*i or z = i*pi - asinh(c) + 2*k*pi*i` |
| 511 | `35b3c0fd` | `Row` | `Complex equation cosh(z) = c` | `z = +-acosh(c) + 2*k*pi*i` |
| 512 | `a4acb070` | `Row` | `Complex equation tan(z) = c (c != +-i)` | `z = atan(c) + k*pi = (1/(2*i))*ln((1 + i*c)/(1 - i*c)) + k*pi; tan(z) = +-i has no solution` |
| 513 | `4ee3dcaa` | `Row` | `Equation x = cos(x) via fixed point` | `unique real root 0.7390851332 (see the numerical table); equation x = tan(x) has infinitely many roots, one in each interval (k*pi, k*pi + pi/2) for k >= 1` |


### Part P05 — NONLINEAR SYSTEMS, POLYNOMIAL SYSTEMS, SCALAR ROOT-FINDING METHODS WITH CONVERGENCE ORDERS, FIXED POINTS AND CONDITIONING  (leaves 514..613)


#### P05.C01 Core Rules  (leaves 514..541, 28 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 514 | `6bae62b0` | `Rule` | `Multivariate Newton Method` | `x_(k+1) = x_k - J_F(x_k)**(-1)*F(x_k), solved as J_F(x_k)*d_k = -F(x_k); local quadratic convergence if J_F(x*) is nonsingular and J_F is Lipschitz near x*; cost one Jacobian and one linear solve per step` |
| 515 | `d2414cf3` | `Rule` | `Newton-Kantorovich Theorem` | `if J(x_0) is invertible with norm(J(x_0)**(-1)) <= beta, norm(J(x_0)**(-1)*F(x_0)) <= eta and J is Lipschitz with constant L on a ball around x_0, and h = beta*eta*L <= 1/2, then Newton's iteration converges to a root in that ball and the root is unique there` |
| 516 | `54f45144` | `Rule` | `Damped Newton and Line Search` | `x_(k+1) = x_k + alpha_k*d_k with alpha_k chosen so that norm(F)**2 decreases (Armijo condition norm(F(x + alpha*d)) <= (1 - c*alpha)*norm(F(x))); globalizes Newton's method; Levenberg-Marquardt replaces J by J + mu*I (trust region)` |
| 517 | `7de00cb7` | `Rule` | `Broyden's Method (good)` | `B_(k+1) = B_k + ((y_k - B_k*s_k)*s_k^T)/(s_k^T*s_k) with s_k = x_(k+1) - x_k, y_k = F(x_(k+1)) - F(x_k); the secant condition B_(k+1)*s_k = y_k; q-superlinear convergence using only function values; the inverse form H_(k+1) = H_k + ((s_k - H_k*y_k)*s_k^T*H_k)/(s_k^T*H_k*y_k)` |
| 518 | `6b7c1b0a` | `Rule` | `Smale's alpha Theory` | `with beta(f, x) = norm(Df(x)**(-1)*f(x)) and gamma(f, x) = sup_(k>=2) norm(Df(x)**(-1)*D**k f(x)/k!)**(1/(k-1)), if alpha = beta*gamma < (13 - 3*sqrt(17))/4 = 0.1577 then Newton's method started at x converges quadratically to a root; this certifies approximate zeros` |
| 519 | `da4b95c8` | `Rule` | `Homotopy Continuation Principle (Gamma Trick)` | `track roots of H(x, t) = (1 - t)*gamma*G(x) + t*F(x) from the known solutions of a start system G(x) = 0 (e.g. G_i = x_i**(d_i) - 1, total-degree homotopy with prod d_i paths) as t goes from 0 to 1; a random complex gamma makes all paths regular with probability one (gamma trick)` |
| 520 | `06e071a2` | `Rule` | `Bezout Bound` | `n polynomials in n variables of total degrees d_1..d_n have at most d_1*...*d_n isolated solutions in C**n (exactly that many counted in projective space with multiplicity if finite); two conics meet in at most 4 points, a line and a conic in at most 2` |
| 521 | `02484666` | `Rule` | `Bernstein-Kushnirenko-Khovanskii Theorem (BKK)` | `a generic system of n polynomials in n variables with Newton polytopes P_1..P_n has exactly the mixed volume MV(P_1, ..., P_n) isolated solutions in (C minus 0)**n; polyhedral homotopy tracks exactly that many paths, often far fewer than the Bezout number` |
| 522 | `7f02825a` | `Rule` | `Resultant Elimination of a Variable` | `the resultant Res_x(f, g) in y vanishes at the y-coordinates of common solutions of f(x, y) = g(x, y) = 0 (leading coefficient caveats); iterate for more variables; Macaulay and sparse resultants generalize to several variables` |
| 523 | `078a5139` | `Rule` | `Groebner Basis Solving` | `for a zero-dimensional ideal, a lexicographic Groebner basis contains a univariate polynomial in the last variable and is triangular (shape lemma), reducing the system to successive univariate solves; FGLM converts from degree orders` |
| 524 | `813fb0bd` | `Rule` | `Krawczyk Operator` | `K(X) = m - C*F(m) + (I - C*F'(X))*(X - m) with m the midpoint of the box X and C approximately J(m)**(-1); if K(X) lies in the interior of X then X contains exactly one root; if K(X) and X are disjoint there is none` |
| 525 | `2ca1161f` | `Rule` | `Interval Newton Operator` | `N(X) = m - F'(X)**(-1)*F(m) (via interval Gauss elimination); roots in X lie in N(X) intersect X; if N(X) is contained in the interior of X there is a unique root` |
| 526 | `17b35d9d` | `Rule` | `Banach Fixed-Point Theorem (Error Bounds)` | `if g maps a closed set into itself and abs(g(x) - g(y)) <= L*abs(x - y) with L < 1, then g has a unique fixed point x*, the iteration x_(k+1) = g(x_k) converges for every start, with a priori error abs(x_k - x*) <= L**k*abs(x_1 - x_0)/(1 - L) and a posteriori error abs(x_k - x*) <= L*abs(x_k - x_(k-1))/(1 - L)` |
| 527 | `b3dea84c` | `Rule` | `Ostrowski Order Theorem` | `if g(x*) = x* and g'(x*) = ... = g^(p-1)(x*) = 0 with g^(p)(x*) != 0 then x_(k+1) = g(x_k) converges with order exactly p and asymptotic constant abs(g^(p)(x*))/p!; if 0 < abs(g'(x*)) < 1 the convergence is linear with rate abs(g'(x*))` |
| 528 | `70d54fb5` | `Rule` | `Aitken Delta-Squared Acceleration` | `x^_k = x_k - (x_(k+1) - x_k)**2/(x_(k+2) - 2*x_(k+1) + x_k); applied inside the iteration (every third step) it gives Steffensen's method, which is quadratic and needs no derivative` |
| 529 | `c6911ba3` | `Rule` | `Steffensen's Method` | `x_(k+1) = x_k - f(x_k)**2/(f(x_k + f(x_k)) - f(x_k)); quadratic convergence for simple roots at the cost of two evaluations of f per step, no derivative` |
| 530 | `96b100db` | `Rule` | `Newton's Method for Scalar Equations` | `x_(k+1) = x_k - f(x_k)/f'(x_k); e_(k+1) ~ (f''(x*)/(2*f'(x*)))*e_k**2 for simple roots; for a root of multiplicity m the convergence is linear with ratio (m - 1)/m, restored to quadratic by x_(k+1) = x_k - m*f/f' (known m) or x_(k+1) = x_k - f*f'/(f'**2 - f*f'') (unknown m)` |
| 531 | `d8aa8772` | `Rule` | `Secant Method` | `x_(k+1) = x_k - f(x_k)*(x_k - x_(k-1))/(f(x_k) - f(x_(k-1))); order (1 + sqrt(5))/2 = 1.618, e_(k+1) ~ abs(f''/(2*f'))**0.618*abs(e_k)**1.618; one function evaluation per step gives efficiency index 1.618 > Newton's sqrt(2)` |
| 532 | `95e55579` | `Rule` | `Halley's and Householder's Methods` | `Halley x_(k+1) = x_k - 2*f*f'/(2*f'**2 - f*f'') has order 3; Householder of order d + 1 uses x_(k+1) = x_k + d*(1/f)**(d-1)/(1/f)**(d) (derivatives of 1/f); Chebyshev's method x - f/f' - f**2*f''/(2*f'**3) is also cubic` |
| 533 | `f2143604` | `Rule` | `Muller's Method and Inverse Quadratic Interpolation` | `parabola through three points (in x, or in y for IQI); order 1.839 (root of t**3 = t**2 + t + 1); Muller can produce complex iterates from real data` |
| 534 | `683b1d05` | `Rule` | `Brent's Method` | `combines bisection, secant and inverse quadratic interpolation with a bracket maintained at every step; never slower than bisection (at most about (log2((b - a)/tol))**2 evaluations) and superlinear in practice; standard in scipy.optimize.brentq and MATLAB fzero` |
| 535 | `c176b8d9` | `Rule` | `Dekker's, Ridders' and Illinois Methods` | `Dekker alternates secant and bisection; Ridders uses an exponential factor to get order sqrt(2) per evaluation (order 2 per two-evaluation step); the Illinois modification of regula falsi halves the stale endpoint's function value giving order 3**(1/3) = 1.442` |
| 536 | `a0d26129` | `Rule` | `Safeguarded Newton (rtsafe)` | `keep a bracket [a, b] with f(a)*f(b) < 0; take the Newton step if it stays inside the bracket and decreases abs(f) fast enough, otherwise bisect; globally convergent with Newton's local speed` |
| 537 | `4796d240` | `Rule` | `Stopping Criteria` | `stop when the bracket is shorter than tol (abs(b - a) <= 2*tol*(abs(x) + eps)), or abs(x_(k+1) - x_k) <= tol_x*(1 + abs(x_k)), or abs(f(x_k)) <= tol_f; for a simple root abs(x_k - x*) ~ abs(f(x_k))/abs(f'(x*)), so a small residual does not imply a small error when f' is small` |
| 538 | `0c0c6fd4` | `Rule` | `Efficiency Index` | `the efficiency index of a method of order p using theta function evaluations (including derivatives) per step is p**(1/theta): Newton sqrt(2) = 1.414, Halley 3**(1/3) = 1.442, secant 1.618, Steffensen sqrt(2), Ostrowski (order 4, three evaluations) 4**(1/3) = 1.587` |
| 539 | `ebf0b7d5` | `Rule` | `Kung-Traub Conjecture` | `an iteration without memory using theta evaluations per step has order at most 2**(theta - 1) (attained by optimal methods such as Newton for theta = 2, Ostrowski/Jarratt for theta = 3)` |
| 540 | `29dcd3bc` | `Rule` | `Conditioning of a Simple Root` | `a perturbation delta_f of the function values moves the root by delta_x ~ -delta_f(x*)/f'(x*); the absolute condition number is 1/abs(f'(x*)); for a root of multiplicity m the attainable accuracy is only about eps**(1/m)` |
| 541 | `8b7effd6` | `Rule` | `Newton-Krylov (Jacobian-Free Newton-Krylov): solve J(x_k)*d = -F(x_k) approximately with GMRES, using Jacobian-vector products J*v ~ (F(x_k + h*v) - F(x_k))/h with h ~ sqrt(eps)*(1 + norm(x))/norm(v); inexact Newton converges superlinearly when the forcing term eta_k` | `0` |


#### P05.C02 Systems of Nonlinear Equations Table  (leaves 542..573, 32 leaves)

| ord | key | kind | expression | solution method or count |
|---:|:---|:---|:---|:---|
| | | | **Algebraic elimination and symmetric systems** | |
| 542 | `6185bfcb` | `Row` | `x + y = s, x*y = p` | `x, y are the two roots of t**2 - s*t + p = 0, real iff s**2 >= 4*p; e.g. x + y = 5, x*y = 6 gives (2, 3) and (3, 2)` |
| 543 | `cf8f0d1e` | `Row` | `x**2 + y**2 = a, x + y = b` | `x*y = (b**2 - a)/2, so x, y are the roots of t**2 - b*t + (b**2 - a)/2 = 0, real iff 2*a >= b**2` |
| 544 | `60ec351d` | `Row` | `x**2 + y**2 = a, x*y = p` | `(x + y)**2 = a + 2*p and (x - y)**2 = a - 2*p: x, y = (+-sqrt(a + 2*p) +- sqrt(a - 2*p))/2 (a >= 2*abs(p))` |
| 545 | `62c6a0f9` | `Row` | `x + y = s, x**2 + y**2 = q` | `x*y = (s**2 - q)/2, then the quadratic t**2 - s*t + x*y` |
| 546 | `e6e23bb0` | `Row` | `x**3 + y**3 = a, x + y = b` | `x*y = (b**3 - a)/(3*b) (b != 0), then the quadratic t**2 - b*t + x*y` |
| 547 | `6675c5e8` | `Row` | `x - y = d, x*y = p` | `(x + y)**2 = d**2 + 4*p: x = (d +- sqrt(d**2 + 4*p))/2, y = x - d` |
| 548 | `7ec3e06e` | `Row` | `Circle and hyperbola x**2 + y**2 = 4, x*y = 1` | `eliminate y = 1/x: x**4 - 4*x**2 + 1 = 0, x**2 = 2 +- sqrt(3), x = +-(sqrt(6) +- sqrt(2))/2: four real points` |
| 549 | `99999b5a` | `Row` | `Two circles` | `subtracting the equations gives the radical axis, a line; substitute it into one circle: at most 2 intersection points` |
| 550 | `8f1ecaec` | `Row` | `Line and conic` | `substitute the linear equation into the conic: a quadratic with at most 2 solutions` |
| 551 | `0c5cde1b` | `Row` | `Two conics (pencil method)` | `det(A + lambda*B) = 0 is a cubic in lambda; a degenerate conic in the pencil splits into two lines, each meeting the other conic in at most 2 points: at most 4 intersections in total` |
| 552 | `bc15eddf` | `Row` | `Ellipse and parabola, general position` | `eliminate one variable via the resultant: a quartic in the other variable, at most 4 real intersection points` |
| 553 | `f4daf925` | `Row` | `Homogeneous system a_1*x**2 + b_1*x*y + c_1*y**2 = d_1, a_2*x**2 + b_2*x*y + c_2*y**2 = d_2` | `divide to get d_2*(a_1*t**2 + b_1*t + c_1) = d_1*(a_2*t**2 + b_2*t + c_2) for t = x/y, then back-substitute` |
| 554 | `c897f4ce` | `Row` | `Substitution y = m*x for symmetric/homogeneous forms` | `reduces two equations in x, y to one equation in m and one scaling equation` |
| 555 | `df0d7106` | `Row` | `Linear in one variable (solve and substitute)` | `if one equation is linear in y, y = g(x), substitute into the other to obtain a single equation in x` |
| 556 | `6c4bd890` | `Row` | `Exponential-polynomial system x + y = 3, 2**x*2**y = 8` | `2**(x + y) = 8 is the same equation as x + y = 3: a one-parameter family (x, 3 - x); check dependence before counting solutions` |
| 557 | `23c1a81e` | `Row` | `Exponential system 2**x + 2**y = 6, x + y = 3` | `with u = 2**x: u + 8/u = 6, u**2 - 6*u + 8 = 0, u = 2 or 4, so (x, y) = (1, 2) or (2, 1)` |
| 558 | `61116a6e` | `Row` | `Logarithmic system log(x) + log(y) = 2, x - y = 15 (base 10)` | `x*y = 100, x - y = 15: y = (-15 + sqrt(225 + 400))/2 = 5, x = 20` |
| 559 | `0bf70ad7` | `Row` | `Trigonometric system sin(x) + sin(y) = 1, x + y = pi/2` | `sin(x) + cos(x) = 1, so x = 0 or pi/2 (mod 2*pi), (x, y) = (0, pi/2) or (pi/2, 0)` |
| 560 | `98f2a365` | `Row` | `Newton for a 2 x 2 system F(x, y) = (x**2 + y**2 - 4, x*y - 1)` | `J = [[2*x, 2*y], [y, x]], det J = 2*(x**2 - y**2); from (2, 0.5): (x, y) -> (x, y) - J**(-1)*F converges quadratically to (1.93185, 0.51764) = ((sqrt(6) + sqrt(2))/2, (sqrt(6) - sqrt(2))/2)` |
| 561 | `ba5706d2` | `Row` | `Newton iteration for a system, Jacobian singularity` | `det J = 0 (here x = +-y) makes the Newton step undefined; convergence at such a root degrades to linear` |
| 562 | `fcbf7638` | `Row` | `Nonlinear Gauss-Seidel / Jacobi` | `solve the i-th equation for x_i holding the others fixed; converges if the iteration map is a contraction (spectral radius of the Jacobian of the map < 1)` |
| 563 | `6a5e1c7b` | `Row` | `Fixed-point formulation F(x) = 0 -> x = x - M*F(x)` | `Picard iteration with a constant preconditioner M ~ J**(-1); contraction when spectral radius of I - M*J < 1` |
| 564 | `3101544b` | `Row` | `Anderson acceleration` | `x_(k+1) = sum_(i=0..m) alpha_i*g(x_(k-i)) with alpha minimizing the norm of the combined residual; accelerates fixed-point iterations at the cost of a small least-squares problem (equivalent to a multisecant Broyden method)` |
| 565 | `724d37c7` | `Row` | `Polynomial system count (Bezout)` | `two bivariate polynomials of degrees d and e meet in at most d*e points; a system of n quadrics has at most 2**n solutions` |
| 566 | `52cecfa7` | `Row` | `Mixed-volume count (BKK) example` | `the system a_1 + a_2*x*y + a_3*x**2*y = 0, b_1 + b_2*x*y**2 + b_3*x**2 = 0 has exactly 5 solutions in (C minus 0)**2 for generic coefficients (the mixed volume of the two Newton polygons conv{(0,0),(1,1),(2,1)} and conv{(0,0),(1,2),(2,0)}), fewer than the Bezout bound 3*3 = 9` |
| 567 | `9e5884af` | `Row` | `Eigenvalue formulation of polynomial systems` | `in the quotient ring K[x]/I of a zero-dimensional ideal, multiplication by x_i is a matrix M_i; the simultaneous eigenvalues of (M_1..M_n) are the coordinates of the solutions (Stickelberger)` |
| 568 | `ac49aac1` | `Row` | `Numerical solution of polynomial systems` | `homotopy continuation (Bertini, PHCpack, HomotopyContinuation.jl), Groebner bases with eigen-solves (Msolve, Singular, Maple), subdivision with interval arithmetic (Krawczyk)` |
| 569 | `63458f58` | `Row` | `Newton's method for the roots of unity z**n = 1` | `z_(k+1) = z_k - (z_k**n - 1)/(n*z_k**(n-1)) = ((n - 1)*z_k + z_k**(1-n))/n; basins of attraction are n sectors with a fractal boundary` |
| 570 | `dc7808bd` | `Row` | `Newton fractal and cycling` | `Newton's method for f(x) = x**3 - 2*x + 2 started at 0 has the 2-cycle 0 -> 1 -> 0 (no root is found), showing that local convergence needs a good start` |
| 571 | `a472c005` | `Row` | `Solving f(x, y) = 0, g(x, y) = 0 by continuation in a parameter` | `differentiate along the path: d(x, y)/dt = -J**(-1)*dF/dt, predictor-corrector with Newton correction` |
| 572 | `85497f81` | `Row` | `Systems from equilibrium conditions` | `stationary points grad f(x) = 0 are the roots of F = grad f; Newton's method for F is Newton's method for optimization (Hessian = Jacobian)` |
| 573 | `36003422` | `Row` | `Underdetermined and overdetermined nonlinear systems` | `solve F(x) = 0 with m < n unknown count by the minimum-norm Gauss-Newton step d = -J^+*F; for m > n minimize norm(F)**2 with Gauss-Newton or Levenberg-Marquardt` |


#### P05.C03 Scalar Root-Finding Methods and Convergence Orders Table  (leaves 574..613, 40 leaves)

| ord | key | kind | expression | order, cost and behavior |
|---:|:---|:---|:---|:---|
| | | | **Methods and orders** | |
| 574 | `aa9b3923` | `Row` | `Bisection` | `linear, error halves per step: e_k <= (b - a)/2**k; always converges for a continuous sign-changing f on a bracket; one evaluation per step; steps n = ceil(log2((b - a)/tol))` |
| 575 | `12736349` | `Row` | `Regula falsi (false position)` | `linear in general because one endpoint stays fixed; guaranteed bracketing` |
| 576 | `22b6db29` | `Row` | `Illinois algorithm` | `superlinear, order 3**(1/3) = 1.442 per evaluation; keeps a bracket` |
| 577 | `45025e28` | `Row` | `Pegasus and Anderson-Bjorck methods` | `modified false position with orders roughly between 1.6 and 1.7 per evaluation, bracket maintained` |
| 578 | `c11854b8` | `Row` | `Ridders' method` | `order 2 per iteration (two evaluations) so sqrt(2) = 1.414 per evaluation; bracket maintained; uses the exponential-factor correction` |
| 579 | `eb4f4a52` | `Row` | `Secant method` | `order (1 + sqrt(5))/2 = 1.618 (golden ratio); no bracket guarantee; one evaluation per step` |
| 580 | `45b0f5ab` | `Row` | `Muller's method` | `order 1.839 (largest real root of t**3 = t**2 + t + 1); three-point parabola; complex arithmetic possible` |
| 581 | `3e2f77eb` | `Row` | `Inverse quadratic interpolation` | `order 1.839; fits x as a quadratic in y through three points; used inside Brent's method` |
| 582 | `f36e28e5` | `Row` | `Brent's method` | `bracketing; superlinear (IQI/secant) typically about 1.6-1.8; worst case no more than about the square of bisection's step count` |
| 583 | `0eefddd5` | `Row` | `Newton's method` | `quadratic (order 2) for simple roots; two evaluations (f, f') per step: efficiency index sqrt(2) = 1.414; linear with ratio (m - 1)/m at multiplicity m` |
| 584 | `7e033883` | `Row` | `Steffensen's method` | `order 2 without derivative, two evaluations per step; efficiency index sqrt(2)` |
| 585 | `9b93a5b3` | `Row` | `Halley's method` | `order 3 with f, f', f'' per step: efficiency index 3**(1/3) = 1.442` |
| 586 | `8cef7577` | `Row` | `Householder's methods` | `order d + 1, uses derivatives up to order d` |
| 587 | `460b6c33` | `Row` | `Ostrowski's method` | `order 4 with three evaluations (two f, one f'): efficiency index 4**(1/3) = 1.587; Jarratt's method also order 4` |
| 588 | `337e58cb` | `Row` | `Chebyshev's method` | `order 3 using f, f', f''; x_(k+1) = x_k - (f/f')*(1 + f*f''/(2*f'**2))` |
| 589 | `989c5c5a` | `Row` | `Fixed-point iteration x = g(x)` | `linear with rate abs(g'(x*)) < 1; order p if the first p - 1 derivatives of g vanish at x*` |
| 590 | `88d89dfb` | `Row` | `Newton for the reciprocal 1/a` | `x_(k+1) = x_k*(2 - a*x_k), division-free, quadratic; converges iff 0 < x_0 < 2/a` |
| 591 | `2d3e5e64` | `Row` | `Newton for the square root (Heron/Babylonian)` | `x_(k+1) = (x_k + a/x_k)/2, quadratic; for x_0 > 0 converges monotonically from above after the first step` |
| 592 | `4a0e3328` | `Row` | `Newton for the k-th root` | `x_(k+1) = ((k - 1)*x_k + a/x_k**(k-1))/k, order 2` |
| 593 | `fe93589f` | `Row` | `Newton for the inverse square root` | `x_(k+1) = x_k*(3 - a*x_k**2)/2, division-free, converges for 0 < x_0 < sqrt(3/a)` |
| 594 | `64cc73cd` | `Row` | `Halley for the square root` | `x_(k+1) = x_k*(x_k**2 + 3*a)/(3*x_k**2 + a), cubic convergence` |
| 595 | `73c12dd1` | `Row` | `Newton for logarithm/exponential inversion` | `solve e**y = x: y_(k+1) = y_k + 2*(x - e**(y_k))/(x + e**(y_k)) (Halley), cubic` |
| 596 | `ebff5d73` | `Row` | `Newton for Lambert W` | `w_(k+1) = w_k - (w_k*e**(w_k) - x)/(e**(w_k)*(w_k + 1)) (with Halley: divide by w + 1 - (w + 2)*(w*e**w - x)/(2*w + 2)); cubic with Halley, start from ln(1 + x) for x > 0` |
| 597 | `01c78c1f` | `Row` | `Newton for x**x = a` | `iterate on ln: g(x) = x*ln(x) - ln(a), x_(k+1) = x_k - (x_k*ln(x_k) - ln a)/(ln(x_k) + 1)` |
| 598 | `51f7eccc` | `Row` | `Newton on the Kepler equation M = E - e*sin(E)` | `E_(k+1) = E_k - (E_k - e*sin(E_k) - M)/(1 - e*cos(E_k)); converges quadratically from E_0 = M + e*sin(M) for 0 <= e < 1` |
| 599 | `9f4ab350` | `Row` | `Continued fraction/Padé start for Newton` | `rational approximants of f^(-1) provide starting guesses within the Newton convergence basin` |
| | | | **Error analysis, stopping and conditioning** | |
| 600 | `ae5e7743` | `Row` | `Error constant of Newton` | `lim e_(k+1)/e_k**2 = f''(x*)/(2*f'(x*)); for f(x) = x**2 - 2 at x* = sqrt(2) this is 1/(2*sqrt(2)) = 0.3536` |
| 601 | `5bf79bcd` | `Row` | `Error constant of Halley` | `lim e_(k+1)/e_k**3 = -((f''/(2*f'))**2 - f'''/(6*f')) (e_k = x_k - x*), cubic convergence` |
| 602 | `79b69a03` | `Row` | `Newton iteration count for a to d digits` | `about log2(d) iterations once within the quadratic basin (digits double each step)` |
| 603 | `5b14c329` | `Row` | `Digits of precision from the order p` | `the number of correct digits multiplies by p each step asymptotically (p = 2: doubling, p = 3: tripling, p = 1.618: factor 1.618)` |
| 604 | `19e4e22f` | `Row` | `Bisection versus Newton cost` | `53 bisection steps for double precision from a unit bracket versus 5-6 Newton steps from a good start` |
| 605 | `b981cfa5` | `Row` | `Stopping tolerance in floating point` | `do not demand abs(x_(k+1) - x_k) below about eps*abs(x_k); for a root of multiplicity m the limiting accuracy is eps**(1/m)` |
| 606 | `9b88cebe` | `Row` | `Residual versus error` | `abs(x_k - x*) <= abs(f(x_k))/min over the bracket of abs(f') (mean value theorem); small residual with small slope does not guarantee a small error` |
| 607 | `14705675` | `Row` | `Wilkinson-type ill-conditioning of roots` | `the root of a polynomial near a cluster of roots has a huge condition number (see the Wilkinson polynomial rows); use the Chebyshev basis, the barycentric form, or higher precision` |
| 608 | `9ae3a079` | `Row` | `Finding all real roots of a function on an interval` | `subdivide, bracket sign changes, apply Brent; certify with interval Newton or Chebyshev proxy (colleague matrix) methods (chebfun roots)` |
| 609 | `fc11bb73` | `Row` | `Colleague-matrix method` | `expand f in Chebyshev polynomials of the first kind and compute the roots as eigenvalues of the colleague matrix (the Chebyshev analogue of the companion matrix); O(n**3) and stable on [-1, 1]` |
| 610 | `088385b4` | `Row` | `Derivative-free minimization as root finding for noisy functions` | `golden-section search on abs(f) or stochastic approximation (Robbins-Monro): x_(k+1) = x_k - a_k*f_noisy(x_k) with sum a_k = inf, sum a_k**2 < inf` |
| 611 | `24ab5061` | `Row` | `Number of Newton steps to isolate roots (Smale's 17th problem context)` | `approximate zeros exist after O(n**c) steps on average for random polynomials (Shub-Smale, Smale)` |
| 612 | `77b539f8` | `Row` | `Newton's method for multiple roots, example f(x) = (x - 1)**2` | `the iteration x_(k+1) = x_k - (x_k - 1)/2 halves the error each step (linear, ratio 1/2); with m = 2 the modified step x_k - 2*f/f' lands on the root exactly` |
| 613 | `c07bdd59` | `Row` | `Cycling and divergence` | `Newton for f(x) = x**(1/3) diverges for every x_0 != 0 since x_(k+1) = -2*x_k; Newton for arctan(x) diverges if abs(x_0) exceeds about 1.3917` |


### Part P06 — DIOPHANTINE & NUMBER-THEORETIC EQUATIONS, CONGRUENCES, PELL EQUATIONS, QUADRATIC RESIDUES, DISCRETE LOGARITHMS & FUNCTIONAL EQUATIONS  (leaves 614..1002)


#### P06.C01 Core Rules  (leaves 614..645, 32 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 614 | `1f2cb993` | `Rule` | `Linear Diophantine Equation` | `a*x + b*y = c has integer solutions iff gcd(a, b) divides c; if (x_0, y_0) is one solution then all solutions are x = x_0 + (b/g)*t, y = y_0 - (a/g)*t with g = gcd(a, b), t in Z; (x_0, y_0) comes from the extended Euclidean algorithm` |
| 615 | `19280c8e` | `Rule` | `Bezout's Identity` | `for integers a, b not both zero there are integers x, y with a*x + b*y = gcd(a, b); extended Euclid computes them in O(log(min(a, b))) steps` |
| 616 | `2d2d3b6d` | `Rule` | `Frobenius (Coin) Problem` | `for coprime a, b the largest integer not of the form a*x + b*y with x, y >= 0 is a*b - a - b (Sylvester), and exactly (a - 1)*(b - 1)/2 positive integers are not representable; for three or more coins no closed formula exists in general` |
| 617 | `225065e3` | `Rule` | `Linear Congruence` | `a*x = b (mod m) is solvable iff g = gcd(a, m) divides b, and then has exactly g solutions modulo m, namely x = x_0 + (m/g)*t (t = 0..g-1) with x_0 = (b/g)*(a/g)**(-1) mod (m/g)` |
| 618 | `fb620499` | `Rule` | `Chinese Remainder Theorem` | `for pairwise coprime moduli m_i the system x = a_i (mod m_i) has a unique solution mod M = m_1*...*m_k, namely x = sum a_i*M_i*(M_i**(-1) mod m_i), M_i = M/m_i; for non-coprime moduli it is solvable iff a_i = a_j (mod gcd(m_i, m_j))` |
| 619 | `d52f3992` | `Rule` | `Hensel's Lemma` | `if f(a) = 0 (mod p) and f'(a) != 0 (mod p) then there is a unique lift to a root mod p**k for every k, computed by a_(j+1) = a_j - f(a_j)/f'(a_j) mod p**(j+1) (Newton's iteration in Z_p)` |
| 620 | `ee44a243` | `Rule` | `Euler's Criterion & Legendre Symbol` | `for an odd prime p and p not dividing a, (a/p) = a**((p-1)/2) mod p equals +1 if a is a quadratic residue mod p and -1 otherwise; x**2 = a (mod p) has 1 + (a/p) solutions` |
| 621 | `9c7b5970` | `Rule` | `Quadratic Reciprocity` | `for distinct odd primes p, q: (p/q)*(q/p) = (-1)**((p-1)/2*(q-1)/2); supplements (-1/p) = (-1)**((p-1)/2) and (2/p) = (-1)**((p**2-1)/8); the Jacobi and Kronecker symbols extend these to composite and even moduli` |
| 622 | `67423606` | `Rule` | `Tonelli-Shanks Algorithm` | `computes x with x**2 = a (mod p) for a quadratic residue a and an odd prime p, in O(log**2 p) time (deterministic given a non-residue); if p = 3 (mod 4) simply x = a**((p+1)/4); Cipolla's algorithm is an alternative` |
| 623 | `7b9c96a3` | `Rule` | `Primitive Roots` | `the multiplicative group (Z/nZ)* is cyclic iff n = 1, 2, 4, p**k or 2*p**k (p odd prime), with phi(phi(n)) generators; g is a primitive root mod a prime p iff g**((p-1)/q) != 1 (mod p) for every prime q dividing p - 1` |
| 624 | `d9cd7c63` | `Rule` | `Discrete Logarithm Algorithms` | `baby-step giant-step finds x with g**x = h in a group of order n in O(sqrt(n)) time and space; Pohlig-Hellman reduces to prime-power order subgroups in O(sum e_i*(log n + sqrt(p_i))); Pollard rho uses O(sqrt(n)) time and O(1) space; index calculus is subexponential in Z/pZ*` |
| 625 | `ccc5d54e` | `Rule` | `Pell's Equation` | `x**2 - D*y**2 = 1 (D positive non-square) has infinitely many integer solutions, all of the form (x_k, y_k) with x_k + y_k*sqrt(D) = (x_1 + y_1*sqrt(D))**k; (x_1, y_1) is the fundamental solution, found from the continued fraction of sqrt(D): the convergent p_(l-1)/q_(l-1) at the end of the first period l (if l is even), or at the end of the second period (if l is odd)` |
| 626 | `e2b774d4` | `Rule` | `Generalized Pell Equation` | `x**2 - D*y**2 = N has finitely many solution classes, found by the Lagrange-Matthews-Mollin (LMM) algorithm or by continued fractions; every primitive solution with abs(N) < sqrt(D) has x/y equal to a convergent of sqrt(D); x**2 - D*y**2 = -1 is solvable only when the period of sqrt(D) is odd` |
| 627 | `66daf8d2` | `Rule` | `Pythagorean Triples` | `all primitive solutions of a**2 + b**2 = c**2 with b even are a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 with m > n > 0, gcd(m, n) = 1 and m - n odd; the full set is d times a primitive triple` |
| 628 | `0be0505a` | `Rule` | `Sums of Two Squares` | `n is a sum of two integer squares iff every prime p = 3 (mod 4) occurs to an even power in n; the number of representations is r_2(n) = 4*(d_1(n) - d_3(n)); a prime p = a**2 + b**2 iff p = 2 or p = 1 (mod 4), uniquely` |
| 629 | `eb29176a` | `Rule` | `Lagrange's Four-Square Theorem` | `every nonnegative integer is a sum of four integer squares; Jacobi: r_4(n) = 8*(sum of divisors d of n with 4 not dividing d); Legendre: n is a sum of three squares iff n is not of the form 4**a*(8*b + 7)` |
| 630 | `a5866107` | `Rule` | `Fermat's Last Theorem Cases` | `x**n + y**n = z**n has no solution in positive integers for n >= 3 (Wiles, 1995); the cases n = 4 (Fermat, infinite descent) and n = 3 (Euler) are elementary; x**4 + y**4 = z**2 has no solution in positive integers` |
| 631 | `272817f8` | `Rule` | `Catalan-Mihailescu Theorem` | `the only solution of x**a - y**b = 1 in integers x, y > 0 and a, b > 1 is 3**2 - 2**3 = 1` |
| 632 | `19bf905e` | `Rule` | `Thue, Siegel and Mordell` | `a Thue equation F(x, y) = m with F irreducible of degree at least 3 has finitely many integer solutions; y**2 = x**3 + k has finitely many integer solutions for each k != 0 (Mordell; Baker gives effective bounds); an elliptic curve has finitely many integral points (Siegel)` |
| 633 | `5b6419b3` | `Rule` | `Egyptian Fractions` | `every positive rational is a finite sum of distinct unit fractions; the greedy (Fibonacci-Sylvester) algorithm takes the largest unit fraction below the remainder and terminates; the Erdos-Straus conjecture asks whether 4/n = 1/x + 1/y + 1/z is always solvable in positive integers` |
| 634 | `366ae365` | `Rule` | `Hilbert's Tenth Problem` | `there is no algorithm deciding whether a Diophantine equation has an integer solution (Matiyasevich-Davis-Putnam-Robinson, 1970); the problem over Q is open, over C and R it is decidable` |
| 635 | `8c69b05d` | `Rule` | `Hasse Principle and Local Solvability` | `a quadratic form equation has a rational solution iff it has real and p-adic solutions for all p (Hasse-Minkowski); the principle fails for cubic curves (Selmer's 3*x**3 + 4*y**3 + 5*z**3 = 0)` |
| 636 | `9bb06c58` | `Rule` | `Wilson's Theorem & Fermat-Euler` | `(p - 1)! = -1 (mod p) iff p is prime; a**(p-1) = 1 (mod p) for p not dividing a; a**phi(n) = 1 (mod n) for gcd(a, n) = 1` |
| 637 | `51bc31a7` | `Rule` | `Lagrange's Theorem on Polynomial Congruences` | `a nonzero polynomial of degree d over F_p has at most d roots modulo a prime p; modulo composite m the number of roots is multiplicative over prime-power factors (CRT)` |
| 638 | `ad9c2db9` | `Rule` | `Hull-Dobell Theorem (Linear Congruential Generator)` | `x_(n+1) = a*x_n + c (mod m) has full period m iff gcd(c, m) = 1, a - 1 is divisible by every prime factor of m, and a - 1 is divisible by 4 whenever m is divisible by 4` |
| 639 | `b7363b31` | `Rule` | `Cauchy Functional Equation` | `f(x + y) = f(x) + f(y) on the reals has the solutions f(x) = c*x if f is continuous at a point, monotone, or measurable or bounded on an interval; without regularity there are wild solutions from a Hamel basis (graph dense in the plane)` |
| 640 | `ba09b71a` | `Rule` | `Related Cauchy Equations` | `f(x + y) = f(x)*f(y) gives f = e**(c*x) (or f = 0) under regularity; f(x*y) = f(x) + f(y) gives f = c*ln(x); f(x*y) = f(x)*f(y) gives f = x**c (or sgn/abs variants, or 0, 1) for x > 0` |
| 641 | `309dc295` | `Rule` | `Jensen's Functional Equation` | `f((x + y)/2) = (f(x) + f(y))/2 has the solutions f(x) = a*x + b under regularity (affine); convex-and-midpoint-affine implies affine` |
| 642 | `765342bd` | `Rule` | `d'Alembert's Functional Equation` | `f(x + y) + f(x - y) = 2*f(x)*f(y) has the continuous solutions f = 0, f = 1, f = cos(c*x) and f = cosh(c*x); the sine addition law g(x + y) = g(x)*f(y) + g(y)*f(x) gives g = sin(c*x), sinh(c*x), x or 0 paired with the corresponding f` |
| 643 | `15e6d821` | `Rule` | `Gamma Functional Equation` | `f(x + 1) = x*f(x) with f(1) = 1 and log-convexity on (0, inf) has the unique solution Gamma(x) (Bohr-Mollerup); without convexity other solutions exist (multiply by any period-1 function)` |
| 644 | `0f242bbb` | `Rule` | `Schroder, Abel and Boettcher Equations` | `for an analytic map f with f(0) = 0, f'(0) = s, 0 < abs(s) < 1, Schroder's equation psi(f(x)) = s*psi(x) has an analytic solution (Koenigs); Abel's equation alpha(f(x)) = alpha(x) + 1 linearizes iteration; Boettcher's phi(f(x)) = phi(x)**d handles superattracting points f(x) = x**d + ...; they give fractional iterates f^t(x) = psi**(-1)(s**t*psi(x))` |
| 645 | `eaf33a61` | `Rule` | `Iterative Roots` | `f(f(x)) = g(x) asks for a functional square root; e.g. f(f(x)) = x + 1 has the solution f(x) = x + 1/2 (and many others), while f(f(x)) = -x has f(x) = i*x over C but no continuous real solution (a continuous f would be injective, hence monotone, so f(f(x)) would be increasing)` |


#### P06.C02 Linear Diophantine Equations & Congruences Table  (leaves 646..705, 60 leaves)

| ord | key | kind | expression | solution |
|---:|:---|:---|:---|:---|
| | | | **Linear Diophantine equations** | |
| 646 | `2a7a85f6` | `Row` | `a*x + b*y = c, gcd(a, b) = 1` | `x = x_0 + b*t, y = y_0 - a*t for all t in Z, with a*x_0 + b*y_0 = c from the extended Euclidean algorithm` |
| 647 | `9ff7cf4f` | `Row` | `3*x + 5*y = 1` | `(x, y) = (2, -1) + t*(5, -3), t in Z` |
| 648 | `9803e34d` | `Row` | `12*x + 18*y = 7` | `no integer solution (gcd 6 does not divide 7)` |
| 649 | `33153423` | `Row` | `12*x + 18*y = 30` | `divide by 6: 2*x + 3*y = 5, (x, y) = (1, 1) + t*(3, -2)` |
| 650 | `a5240d83` | `Row` | `17*x + 31*y = 1` | `(x, y) = (11, -6) + t*(31, -17) (extended Euclid: 31 = 1*17 + 14, 17 = 1*14 + 3, 14 = 4*3 + 2, 3 = 1*2 + 1, back-substitute)` |
| 651 | `7ecb743c` | `Row` | `a*x + b*y = c with general (x_0, y_0)` | `if g = gcd(a, b) divides c: x = x_0 + (b/g)*t, y = y_0 - (a/g)*t; the number of solutions with x, y >= 0 is floor or floor + 1 of c/lcm(a, b)` |
| 652 | `f99bd35c` | `Row` | `Positive solutions of a*x + b*y = c` | `x >= 1, y >= 1 requires c >= a + b; the count is about c/(a*b) for coprime a, b` |
| 653 | `f1e59425` | `Row` | `a*x + b*y + c*z = d` | `solvable iff gcd(a, b, c) divides d; reduce to two variables: set g = gcd(a, b), solve (a/g)*x + (b/g)*y = t, then g*t + c*z = d` |
| 654 | `df6336e7` | `Row` | `Number of nonnegative solutions of x + 2*y + 5*z = n` | `coefficient of q**n in 1/((1 - q)*(1 - q**2)*(1 - q**5)) (a restricted partition count)` |
| 655 | `6072ed03` | `Row` | `Systems of linear Diophantine equations A*x = b over Z` | `solvable iff the Smith normal form invariants d_i divide the transformed right-hand side; the general solution is x_p + (integer kernel basis)*t (Hermite/Smith normal form)` |
| 656 | `60b106af` | `Row` | `Linear equation in many variables a_1*x_1 + ... + a_n*x_n = c` | `solvable iff gcd(a_1..a_n) divides c, solved by repeated extended Euclid or LLL-based integer relation algorithms` |
| 657 | `be1d36ae` | `Row` | `Coin problem for two coins` | `g(a, b) = a*b - a - b for coprime a, b, e.g. g(3, 5) = 7, g(6, 35) = 199` |
| 658 | `e48d4d40` | `Row` | `Frobenius number for three coins (6, 9, 20)` | `43 (the largest number of McNuggets that cannot be bought)` |
| | | | **Frobenius numbers and unit-fraction decompositions** | |
| 659 | `9c1d80d9` | `Row` | `Frobenius number g(3, 5)` | `3*5 - 3 - 5 = 7 (largest integer not of the form 3*x + 5*y with x, y >= 0)` |
| 660 | `88131030` | `Row` | `Frobenius number g(4, 7)` | `4*7 - 4 - 7 = 17 (largest integer not of the form 4*x + 7*y with x, y >= 0)` |
| 661 | `951fbde2` | `Row` | `Frobenius number g(5, 8)` | `5*8 - 5 - 8 = 27 (largest integer not of the form 5*x + 8*y with x, y >= 0)` |
| 662 | `7b134358` | `Row` | `Frobenius number g(7, 11)` | `7*11 - 7 - 11 = 59 (largest integer not of the form 7*x + 11*y with x, y >= 0)` |
| 663 | `64e7886d` | `Row` | `Frobenius number g(6, 35)` | `6*35 - 6 - 35 = 169 (largest integer not of the form 6*x + 35*y with x, y >= 0)` |
| 664 | `84d56218` | `Row` | `Frobenius number g(6, 9, 20)` | `43 (largest non-representable total, brute-force verified)` |
| 665 | `b5163222` | `Row` | `Frobenius number g(3, 5, 7)` | `4 (largest non-representable total, brute-force verified)` |
| 666 | `03eb5044` | `Row` | `Frobenius number g(4, 6, 9)` | `11 (largest non-representable total, brute-force verified)` |
| 667 | `2cbc081c` | `Row` | `Frobenius number g(5, 7, 9)` | `13 (largest non-representable total, brute-force verified)` |
| 668 | `345c088b` | `Row` | `2/5 (greedy Egyptian fraction)` | `1/3 + 1/15` |
| 669 | `2b088439` | `Row` | `2/7 (greedy Egyptian fraction)` | `1/4 + 1/28` |
| 670 | `d9ee5f7f` | `Row` | `2/9 (greedy Egyptian fraction)` | `1/5 + 1/45` |
| 671 | `0cd49d0a` | `Row` | `2/11 (greedy Egyptian fraction)` | `1/6 + 1/66` |
| 672 | `5af72f7c` | `Row` | `2/13 (greedy Egyptian fraction)` | `1/7 + 1/91` |
| 673 | `ca27944e` | `Row` | `2/15 (greedy Egyptian fraction)` | `1/8 + 1/120` |
| 674 | `bdba7010` | `Row` | `2/17 (greedy Egyptian fraction)` | `1/9 + 1/153` |
| 675 | `6824a5a2` | `Row` | `2/19 (greedy Egyptian fraction)` | `1/10 + 1/190` |
| 676 | `705e340f` | `Row` | `2/23 (greedy Egyptian fraction)` | `1/12 + 1/276` |
| 677 | `fae5bbaa` | `Row` | `4/13 (greedy Egyptian fraction)` | `1/4 + 1/18 + 1/468` |
| 678 | `cb5069f3` | `Row` | `5/121 (greedy Egyptian fraction)` | `1/25 + 1/757 + 1/763309 + 1/873960180913 + 1/1527612795642093418846225` |
| 679 | `3a8d4136` | `Row` | `3/7 (greedy Egyptian fraction)` | `1/3 + 1/11 + 1/231` |
| 680 | `7cd16eab` | `Row` | `5/6 (greedy Egyptian fraction)` | `1/2 + 1/3` |
| 681 | `a1e6550d` | `Row` | `6/7 (greedy Egyptian fraction)` | `1/2 + 1/3 + 1/42` |
| | | | **Linear congruences a*x = b (mod m)** | |
| 682 | `09e1f9ef` | `Row` | `3*x = 2 (mod 7)` | `1 solution(s): x = 3 (mod 7)` |
| 683 | `84ff961e` | `Row` | `6*x = 4 (mod 10)` | `2 solution(s): x = 4, 9 (mod 10)` |
| 684 | `3fda8989` | `Row` | `6*x = 3 (mod 9)` | `3 solution(s): x = 2, 5, 8 (mod 9)` |
| 685 | `fe2b57b4` | `Row` | `14*x = 30 (mod 100)` | `2 solution(s): x = 45, 95 (mod 100)` |
| 686 | `3c5f0c02` | `Row` | `17*x = 1 (mod 3120)` | `1 solution(s): x = 2753 (mod 3120)` |
| 687 | `cd08a7e4` | `Row` | `5*x = 7 (mod 12)` | `1 solution(s): x = 11 (mod 12)` |
| 688 | `626f8592` | `Row` | `4*x = 6 (mod 10)` | `2 solution(s): x = 4, 9 (mod 10)` |
| 689 | `75e028e2` | `Row` | `12*x = 8 (mod 20)` | `4 solution(s): x = 4, 9, 14, 19 (mod 20)` |
| | | | **Chinese remainder theorem examples** | |
| 690 | `eca4f81c` | `Row` | `x = 2 mod 3, 3 mod 5, 2 mod 7 (simultaneous)` | `x = 23 (mod 105) (Chinese remainder theorem)` |
| 691 | `2052a582` | `Row` | `x = 1 mod 5, 2 mod 7, 3 mod 11 (simultaneous)` | `x = 366 (mod 385) (Chinese remainder theorem)` |
| 692 | `5d9bb0e1` | `Row` | `x = 3 mod 7, 4 mod 9 (simultaneous)` | `x = 31 (mod 63) (Chinese remainder theorem)` |
| 693 | `059b2687` | `Row` | `x = 0 mod 4, 3 mod 9, 4 mod 5 (simultaneous)` | `x = 84 (mod 180) (Chinese remainder theorem)` |
| 694 | `9e6ea065` | `Row` | `x = 10 mod 11, 4 mod 13 (simultaneous)` | `x = 43 (mod 143) (Chinese remainder theorem)` |
| 695 | `2f795188` | `Row` | `x = 1 mod 8, 5 mod 15 (simultaneous)` | `x = 65 (mod 120) (Chinese remainder theorem)` |
| 696 | `9412315e` | `Row` | `Garner's algorithm (mixed radix CRT)` | `x = v_1 + v_2*m_1 + v_3*m_1*m_2 + ... with v_i computed by modular inverses; avoids big-number intermediates` |
| 697 | `b7a1a303` | `Row` | `Non-coprime CRT x = 2 (mod 6), x = 5 (mod 9)` | `no solution since 2 != 5 (mod gcd(6, 9) = 3); x = 2 (mod 6), x = 8 (mod 9) has the solution x = 8 (mod 18)` |
| 698 | `96aa2602` | `Row` | `Hensel lifting example x**2 = 2 (mod 7)` | `roots 3, 4 mod 7 lift to 10, 39 mod 49 and then to 108, 235 mod 343 (x**2 = 2 mod 7**k has exactly two solutions for every k)` |
| 699 | `49b66e18` | `Row` | `Modular inverse a**(-1) mod m` | `exists iff gcd(a, m) = 1; computed by extended Euclid, or a**(phi(m) - 1) mod m (Euler), or a**(p - 2) mod p (Fermat) for prime p; e.g. 3**(-1) = 5 mod 7, 7**(-1) = 13 mod 30` |
| 700 | `3cbd63ac` | `Row` | `Powers modulo m` | `binary exponentiation computes a**e mod m in O(log e) multiplications; period of a**k mod m divides lambda(m) (Carmichael function)` |
| 701 | `c66e42ae` | `Row` | `Wilson's theorem examples` | `4! = 24 = -1 (mod 5), 6! = 720 = -1 (mod 7); 5! = 120 = 0 (mod 6) so 6 is not prime` |
| 702 | `2a4a3ad5` | `Row` | `Fermat's little theorem examples` | `2**6 = 64 = 1 (mod 7); 3**10 = 59049 = 1 (mod 11); 2**340 = 1 (mod 341) although 341 = 11*31 is composite (a Fermat pseudoprime)` |
| 703 | `4daeb1ab` | `Row` | `Euler's theorem examples` | `phi(10) = 4: 3**4 = 81 = 1 (mod 10); phi(12) = 4: 5**4 = 625 = 1 (mod 12)` |
| 704 | `0a505432` | `Row` | `Carmichael function` | `lambda(n) = lcm of lambda(p**k): lambda(2**k) = 2**(k-2) for k >= 3, lambda(p**k) = p**(k-1)*(p - 1) for odd p; a**lambda(n) = 1 (mod n) for gcd(a, n) = 1; lambda(561) = 80` |
| 705 | `eb25c94f` | `Row` | `Quadratic congruence a*x**2 + b*x + c = 0 (mod p), p odd, p not dividing a` | `x = (-b +- s)*(2*a)**(-1) (mod p) where s**2 = b**2 - 4*a*c (mod p); solvable iff the discriminant is a residue or zero; e.g. 2*x**2 + 3*x + 1 = 0 (mod 7): discriminant 1, x = 3 or 6` |


#### P06.C03 Quadratic Residues, Primitive Roots & Discrete Logarithm Table  (leaves 706..787, 82 leaves)

| ord | key | kind | expression | solution |
|---:|:---|:---|:---|:---|
| | | | **Quadratic congruences and Legendre/Jacobi symbols** | |
| 706 | `b2631402` | `Row` | `Quadratic residues modulo 7` | `1, 2, 4 (3 residues; the other 3 nonzero classes are non-residues; Legendre symbol +1 exactly on this list)` |
| 707 | `00e9bb73` | `Row` | `Quadratic residues modulo 11` | `1, 3, 4, 5, 9 (5 residues; the other 5 nonzero classes are non-residues; Legendre symbol +1 exactly on this list)` |
| 708 | `02e9be99` | `Row` | `Quadratic residues modulo 13` | `1, 3, 4, 9, 10, 12 (6 residues; the other 6 nonzero classes are non-residues; Legendre symbol +1 exactly on this list)` |
| 709 | `06e9c4e5` | `Row` | `Quadratic residues modulo 17` | `1, 2, 4, 8, 9, 13, 15, 16 (8 residues; the other 8 nonzero classes are non-residues; Legendre symbol +1 exactly on this list)` |
| 710 | `08e9c80b` | `Row` | `Quadratic residues modulo 19` | `1, 4, 5, 6, 7, 9, 11, 16, 17 (9 residues; the other 9 nonzero classes are non-residues; Legendre symbol +1 exactly on this list)` |
| 711 | `92f15d0e` | `Row` | `Quadratic residues modulo 23` | `1, 2, 3, 4, 6, 8, 9, 12, 13, 16, 18 (11 residues; the other 11 nonzero classes are non-residues; Legendre symbol +1 exactly on this list)` |
| 712 | `88f14d50` | `Row` | `Quadratic residues modulo 29` | `1, 4, 5, 6, 7, 9, 13, 16, 20, 22, 23, 24, 25, 28 (14 residues; the other 14 nonzero classes are non-residues; Legendre symbol +1 exactly on this list)` |
| 713 | `0cee4b85` | `Row` | `Quadratic residues modulo 31` | `1, 2, 4, 5, 7, 8, 9, 10, 14, 16, 18, 19, 20, 25, 28 (15 residues; the other 15 nonzero classes are non-residues; Legendre symbol +1 exactly on this list)` |
| 714 | `43f2d3a4` | `Row` | `x**2 = 2 (mod 7)` | `x = 3, 4 (mod 7) (Tonelli-Shanks; 2 is a quadratic residue)` |
| 715 | `f6a499bf` | `Row` | `x**2 = 2 (mod 17)` | `x = 6, 11 (mod 17) (Tonelli-Shanks; 2 is a quadratic residue)` |
| 716 | `e422e5e2` | `Row` | `x**2 = 10 (mod 13)` | `x = 6, 7 (mod 13) (Tonelli-Shanks; 10 is a quadratic residue)` |
| 717 | `8cc75c2e` | `Row` | `x**2 = 5 (mod 11)` | `x = 4, 7 (mod 11) (Tonelli-Shanks; 5 is a quadratic residue)` |
| 718 | `9df02f32` | `Row` | `x**2 = 3 (mod 13)` | `x = 4, 9 (mod 13) (Tonelli-Shanks; 3 is a quadratic residue)` |
| 719 | `c8a97a69` | `Row` | `x**2 = 13 (mod 17)` | `x = 8, 9 (mod 17) (Tonelli-Shanks; 13 is a quadratic residue)` |
| 720 | `1d2857b8` | `Row` | `x**2 = 8 (mod 41)` | `x = 7, 34 (mod 41) (Tonelli-Shanks; 8 is a quadratic residue)` |
| 721 | `125f4869` | `Row` | `x**2 = 6 (mod 19)` | `x = 5, 14 (mod 19) (Tonelli-Shanks; 6 is a quadratic residue)` |
| 722 | `fc3c1e16` | `Row` | `x**2 = 15 (mod 23)` | `no solution (15 is a quadratic non-residue, Legendre symbol -1)` |
| 723 | `ab2e4649` | `Row` | `x**2 = 7 (mod 29)` | `x = 6, 23 (mod 29) (Tonelli-Shanks; 7 is a quadratic residue)` |
| 724 | `c9f68d44` | `Row` | `x**2 = 5 (mod 31)` | `x = 6, 25 (mod 31) (Tonelli-Shanks; 5 is a quadratic residue)` |
| 725 | `0bfc88b3` | `Row` | `Jacobi symbol (2/15)` | `1 = prod of Legendre symbols over the prime factors 3*5; but 2 is not a square mod 15 (Jacobi symbol +1 does not imply a quadratic residue)` |
| 726 | `7f0002c8` | `Row` | `Jacobi symbol (7/15)` | `-1 = prod of Legendre symbols over the prime factors 3*5; hence 7 is a non-residue mod 15` |
| 727 | `ad0621e7` | `Row` | `Jacobi symbol (5/21)` | `1 = prod of Legendre symbols over the prime factors 3*7; but 5 is not a square mod 21 (Jacobi symbol +1 does not imply a quadratic residue)` |
| 728 | `ccc76d69` | `Row` | `Jacobi symbol (8/15)` | `1 = prod of Legendre symbols over the prime factors 3*5; but 8 is not a square mod 15 (Jacobi symbol +1 does not imply a quadratic residue)` |
| 729 | `17f27676` | `Row` | `Jacobi symbol (3/35)` | `1 = prod of Legendre symbols over the prime factors 5*7; but 3 is not a square mod 35 (Jacobi symbol +1 does not imply a quadratic residue)` |
| 730 | `a6d732e3` | `Row` | `Jacobi symbol (10/21)` | `-1 = prod of Legendre symbols over the prime factors 3*7; hence 10 is a non-residue mod 21` |
| 731 | `0129edef` | `Row` | `Jacobi symbol (11/35)` | `1 = prod of Legendre symbols over the prime factors 5*7; 11 is a square mod 35` |
| 732 | `6c1e4898` | `Row` | `Jacobi symbol (2/45)` | `-1 = prod of Legendre symbols over the prime factors 3*3*5; hence 2 is a non-residue mod 45` |
| 733 | `4afa81e8` | `Row` | `Jacobi symbol (14/39)` | `-1 = prod of Legendre symbols over the prime factors 3*13; hence 14 is a non-residue mod 39` |
| 734 | `408c9fd3` | `Row` | `x**2 = -1 (mod p), p odd prime` | `solvable iff p = 1 (mod 4); solutions x = +-((p-1)/2)! (Wilson)` |
| 735 | `31b00ed7` | `Row` | `x**2 = 2 (mod p), p odd prime` | `solvable iff p = +-1 (mod 8)` |
| 736 | `51692bda` | `Row` | `x**2 = -2 (mod p), p odd prime` | `solvable iff p = 1 or 3 (mod 8)` |
| 737 | `1aecef72` | `Row` | `x**2 = 3 (mod p), p > 3 prime` | `solvable iff p = +-1 (mod 12)` |
| 738 | `192b3abd` | `Row` | `x**2 = -3 (mod p), p > 3 prime` | `solvable iff p = 1 (mod 3)` |
| 739 | `9938f936` | `Row` | `x**2 = 5 (mod p), p != 5 prime` | `solvable iff p = +-1 (mod 5)` |
| 740 | `581f98b2` | `Row` | `x**2 = a (mod p**k), p odd, p not dividing a` | `solvable iff a is a residue mod p, then exactly 2 solutions (Hensel)` |
| 741 | `6cec6979` | `Row` | `x**2 = a (mod 2**k)` | `for k = 1: 1 solution; k = 2: solvable iff a = 1 (mod 4); k >= 3: solvable (a odd) iff a = 1 (mod 8), and then exactly 4 solutions` |
| 742 | `c640fc89` | `Row` | `x**2 = 1 (mod 2**k)` | `k = 1: x = 1; k = 2: x = 1, 3; k >= 3: x = +-1, 2**(k-1) +- 1 (four solutions)` |
| 743 | `f7f7ed01` | `Row` | `Number of solutions of x**2 = a (mod n), gcd(a, n) = 1` | `multiplicative over prime-power factors of n (Chinese remainder theorem)` |
| 744 | `5a8bfbbc` | `Row` | `Legendre symbol multiplicativity` | `(a*b/p) = (a/p)*(b/p); (a**2/p) = 1 for p not dividing a; (a/p) depends only on a mod p` |
| 745 | `4adcc270` | `Row` | `Quadratic reciprocity example (3/7)` | `(3/7) = -(7/3) = -(1/3) = -1 since both primes are 3 mod 4; so 3 is a non-residue mod 7 (the residues mod 7 are 1, 2, 4)` |
| 746 | `1d2c4ad9` | `Row` | `Quadratic reciprocity example (5/13)` | `(5/13) = (13/5) = (3/5) = -1 (13 = 1 mod 4); 5 is not a residue mod 13` |
| 747 | `f0bf91cc` | `Row` | `Jacobi symbol algorithm` | `(a/n) via reduction a mod n, pull out factors of 2 with (2/n) = (-1)**((n**2 - 1)/8), then reciprocity (a/n)*(n/a) = (-1)**((a-1)/2*(n-1)/2) for odd coprime a, n; O(log**2 n) like the Euclidean algorithm` |
| 748 | `4895cbb1` | `Row` | `Kronecker symbol` | `extends the Jacobi symbol to all integers n with (a/2) = 0 for even a, +1 for a = +-1 (mod 8), -1 for a = +-3 (mod 8); (a/-1) = sgn(a)` |
| 749 | `757635c9` | `Row` | `Euler pseudoprime test (Solovay-Strassen)` | `n passes base a if (a/n) = a**((n-1)/2) (mod n) (Jacobi symbol); a composite n fails for at least half of the bases` |
| 750 | `0d8ac4e7` | `Row` | `Cipolla's algorithm for sqrt(a) mod p` | `find t with t**2 - a a non-residue, then x = (t + sqrt(t**2 - a))**((p+1)/2) in F_(p**2) is in F_p and x**2 = a` |
| 751 | `426b52e9` | `Row` | `Square root mod p = 3 (mod 4)` | `x = a**((p+1)/4) mod p; e.g. sqrt(2) mod 7 = 2**2 = 4 (4**2 = 16 = 2 mod 7)` |
| 752 | `160eb741` | `Row` | `Square root mod p = 5 (mod 8) (Atkin)` | `for a quadratic residue a: v = (2*a)**((p-5)/8), i = 2*a*v**2 (a square root of -1), x = a*v*(i - 1) mod p; e.g. p = 13, a = 10 gives x = 7 (7**2 = 49 = 10 mod 13; the other root is 6)` |
| 753 | `72fcefe9` | `Row` | `Sum of two squares via Cornacchia's algorithm` | `solve x**2 + d*y**2 = m by reducing sqrt(-d) mod m with Euclid; for d = 1 and prime p = 1 (mod 4) it yields p = a**2 + b**2` |
| | | | **Primitive roots and discrete logarithms** | |
| 754 | `24c1cc3c` | `Row` | `Smallest primitive root modulo 3` | `2 (phi(3) = 2 = number of generators of the cyclic group (Z/3Z)* is phi(2) = 1)` |
| 755 | `22c1c916` | `Row` | `Smallest primitive root modulo 5` | `2 (phi(5) = 4 = number of generators of the cyclic group (Z/5Z)* is phi(4) = 2)` |
| 756 | `20c1c5f0` | `Row` | `Smallest primitive root modulo 7` | `3 (phi(7) = 6 = number of generators of the cyclic group (Z/7Z)* is phi(6) = 2)` |
| 757 | `56195fa9` | `Row` | `Smallest primitive root modulo 11` | `2 (phi(11) = 10 = number of generators of the cyclic group (Z/11Z)* is phi(10) = 4)` |
| 758 | `54195c83` | `Row` | `Smallest primitive root modulo 13` | `2 (phi(13) = 12 = number of generators of the cyclic group (Z/13Z)* is phi(12) = 4)` |
| 759 | `581962cf` | `Row` | `Smallest primitive root modulo 17` | `3 (phi(17) = 16 = number of generators of the cyclic group (Z/17Z)* is phi(16) = 8)` |
| 760 | `5e196c41` | `Row` | `Smallest primitive root modulo 19` | `2 (phi(19) = 18 = number of generators of the cyclic group (Z/19Z)* is phi(18) = 6)` |
| 761 | `6c1743b4` | `Row` | `Smallest primitive root modulo 23` | `5 (phi(23) = 22 = number of generators of the cyclic group (Z/23Z)* is phi(22) = 10)` |
| 762 | `66173a42` | `Row` | `Smallest primitive root modulo 29` | `2 (phi(29) = 28 = number of generators of the cyclic group (Z/29Z)* is phi(28) = 12)` |
| 763 | `ea143877` | `Row` | `Smallest primitive root modulo 31` | `3 (phi(31) = 30 = number of generators of the cyclic group (Z/31Z)* is phi(30) = 8)` |
| 764 | `e8143551` | `Row` | `Smallest primitive root modulo 37` | `2 (phi(37) = 36 = number of generators of the cyclic group (Z/37Z)* is phi(36) = 12)` |
| 765 | `e211ed48` | `Row` | `Smallest primitive root modulo 41` | `6 (phi(41) = 40 = number of generators of the cyclic group (Z/41Z)* is phi(40) = 16)` |
| 766 | `e411f06e` | `Row` | `Smallest primitive root modulo 43` | `3 (phi(43) = 42 = number of generators of the cyclic group (Z/43Z)* is phi(42) = 12)` |
| 767 | `e811f6ba` | `Row` | `Smallest primitive root modulo 47` | `5 (phi(47) = 46 = number of generators of the cyclic group (Z/47Z)* is phi(46) = 22)` |
| 768 | `dc0fa53f` | `Row` | `Smallest primitive root modulo 53` | `2 (phi(53) = 52 = number of generators of the cyclic group (Z/53Z)* is phi(52) = 24)` |
| 769 | `e60fb4fd` | `Row` | `Smallest primitive root modulo 59` | `2 (phi(59) = 58 = number of generators of the cyclic group (Z/59Z)* is phi(58) = 28)` |
| 770 | `9ccc47d0` | `Row` | `3**x = 13 (mod 17)` | `x = 4 (mod 16) (order of 3 is 16)` |
| 771 | `ce29a81a` | `Row` | `2**x = 9 (mod 11)` | `x = 6 (mod 10) (order of 2 is 10)` |
| 772 | `4b224948` | `Row` | `2**x = 5 (mod 13)` | `x = 9 (mod 12) (order of 2 is 12)` |
| 773 | `bca5602d` | `Row` | `5**x = 8 (mod 23)` | `x = 6 (mod 22) (order of 5 is 22)` |
| 774 | `deb729dd` | `Row` | `3**x = 2 (mod 7)` | `x = 2 (mod 6) (order of 3 is 6)` |
| 775 | `85a468f5` | `Row` | `7**x = 3 (mod 17)` | `x = 3 (mod 16) (order of 7 is 16)` |
| 776 | `254fae34` | `Row` | `2**x = 3 (mod 19)` | `x = 13 (mod 18) (order of 2 is 18)` |
| 777 | `9b6db350` | `Row` | `3**x = 5 (mod 29)` | `x = 10 (mod 28) (order of 3 is 28)` |
| 778 | `cf227910` | `Row` | `Primitive roots exist modulo` | `n = 1, 2, 4, p**k, 2*p**k (p odd prime); not for 8, 12, 15, 21 (the group is not cyclic)` |
| 779 | `992c296f` | `Row` | `Number of primitive roots modulo a prime` | `phi(p - 1); mod 7: 2 (3 and 5), mod 11: 4 (2, 6, 7, 8), mod 13: 4 (2, 6, 7, 11)` |
| 780 | `52c5cc1f` | `Row` | `Order of an element` | `ord_m(a) divides phi(m) (and lambda(m)); ord_p(a**k) = ord_p(a)/gcd(ord_p(a), k); ord_7(2) = 3, ord_7(3) = 6, ord_13(5) = 4` |
| 781 | `475c864b` | `Row` | `Artin's conjecture` | `every integer a not equal to -1 and not a perfect square is a primitive root for infinitely many primes (proved under GRH; density about 0.3739558 for a = 2)` |
| 782 | `d9c4ccbb` | `Row` | `Index (discrete log) arithmetic` | `with primitive root g, ind_g(a*b) = ind_g(a) + ind_g(b) (mod p - 1), so a*x = b becomes ind(x) = ind(b) - ind(a); x**k = a iff gcd(k, p-1) divides ind(a)` |
| 783 | `9e6ddddf` | `Row` | `Discrete logarithm hardness` | `no polynomial-time classical algorithm is known in Z/pZ* (index calculus is L_p[1/3, c] with the number field sieve); elliptic-curve discrete logs have only generic O(sqrt(n)) attacks` |
| 784 | `6fda2f74` | `Row` | `Baby-step giant-step` | `write x = i*m + j with m = ceil(sqrt(n)): store g**j (baby steps), then test h*(g**(-m))**i (giant steps) for a match; O(sqrt(n)) time and memory` |
| 785 | `0afe4fcc` | `Row` | `Pohlig-Hellman` | `if n = prod p_i**(e_i) is the group order, solve x mod p_i**(e_i) in the order-p_i**(e_i) subgroups and combine by CRT; efficient when all p_i are small` |
| 786 | `7e5a18eb` | `Row` | `Pollard rho for discrete logs` | `random walk with collisions a_i*g + b_i*h gives x = (a_i - a_j)*(b_j - b_i)**(-1) (mod n); O(sqrt(n)) time, O(1) memory` |
| 787 | `dcdb8a91` | `Row` | `Diffie-Hellman and ElGamal as equations` | `shared secret g**(a*b) (mod p) from g**a and g**b; breaking it is the computational Diffie-Hellman problem, no easier than discrete log in practice` |


#### P06.C04 Special Diophantine Equations Table  (leaves 788..940, 153 leaves)

| ord | key | kind | expression | solutions and theorems |
|---:|:---|:---|:---|:---|
| | | | **Pell and generalized Pell equations** | |
| 788 | `f3e31857` | `Row` | `x**2 - 2*y**2 = 1` | `fundamental solution (x, y) = (3, 2); sqrt(2) has continued-fraction period 1` |
| 789 | `d95b32e6` | `Row` | `x**2 - 3*y**2 = 1` | `fundamental solution (x, y) = (2, 1); sqrt(3) has continued-fraction period 2` |
| 790 | `c1e1aacc` | `Row` | `x**2 - 5*y**2 = 1` | `fundamental solution (x, y) = (9, 4); sqrt(5) has continued-fraction period 1` |
| 791 | `9246e78b` | `Row` | `x**2 - 6*y**2 = 1` | `fundamental solution (x, y) = (5, 2); sqrt(6) has continued-fraction period 2` |
| 792 | `33cfac6a` | `Row` | `x**2 - 7*y**2 = 1` | `fundamental solution (x, y) = (8, 3); sqrt(7) has continued-fraction period 4` |
| 793 | `d156bf29` | `Row` | `x**2 - 8*y**2 = 1` | `fundamental solution (x, y) = (3, 1); sqrt(8) has continued-fraction period 2` |
| 794 | `802c0656` | `Row` | `x**2 - 10*y**2 = 1` | `fundamental solution (x, y) = (19, 6); sqrt(10) has continued-fraction period 1` |
| 795 | `3b07c607` | `Row` | `x**2 - 11*y**2 = 1` | `fundamental solution (x, y) = (10, 3); sqrt(11) has continued-fraction period 2` |
| 796 | `0fbf3148` | `Row` | `x**2 - 12*y**2 = 1` | `fundamental solution (x, y) = (7, 2); sqrt(12) has continued-fraction period 2` |
| 797 | `ceeafc61` | `Row` | `x**2 - 13*y**2 = 1` | `fundamental solution (x, y) = (649, 180); sqrt(13) has continued-fraction period 5` |
| 798 | `42ea611a` | `Row` | `x**2 - 14*y**2 = 1` | `fundamental solution (x, y) = (15, 4); sqrt(14) has continued-fraction period 4` |
| 799 | `ecc49bbb` | `Row` | `x**2 - 15*y**2 = 1` | `fundamental solution (x, y) = (4, 1); sqrt(15) has continued-fraction period 2` |
| 800 | `54ea62c5` | `Row` | `x**2 - 17*y**2 = 1` | `fundamental solution (x, y) = (33, 8); sqrt(17) has continued-fraction period 1` |
| 801 | `7f87eb8e` | `Row` | `x**2 - 18*y**2 = 1` | `fundamental solution (x, y) = (17, 4); sqrt(18) has continued-fraction period 2` |
| 802 | `c40853ff` | `Row` | `x**2 - 19*y**2 = 1` | `fundamental solution (x, y) = (170, 39); sqrt(19) has continued-fraction period 6` |
| 803 | `fd8073bf` | `Row` | `x**2 - 20*y**2 = 1` | `fundamental solution (x, y) = (9, 2); sqrt(20) has continued-fraction period 2` |
| 804 | `b9000b4e` | `Row` | `x**2 - 21*y**2 = 1` | `fundamental solution (x, y) = (55, 12); sqrt(21) has continued-fraction period 6` |
| 805 | `ae16c699` | `Row` | `x**2 - 22*y**2 = 1` | `fundamental solution (x, y) = (197, 42); sqrt(22) has continued-fraction period 6` |
| 806 | `74f42120` | `Row` | `x**2 - 23*y**2 = 1` | `fundamental solution (x, y) = (24, 5); sqrt(23) has continued-fraction period 4` |
| 807 | `8b9d2ab3` | `Row` | `x**2 - 24*y**2 = 1` | `fundamental solution (x, y) = (5, 1); sqrt(24) has continued-fraction period 2` |
| 808 | `dd41d83d` | `Row` | `x**2 - 26*y**2 = 1` | `fundamental solution (x, y) = (51, 10); sqrt(26) has continued-fraction period 1` |
| 809 | `ae663694` | `Row` | `x**2 - 27*y**2 = 1` | `fundamental solution (x, y) = (26, 5); sqrt(27) has continued-fraction period 2` |
| 810 | `1e87ecc7` | `Row` | `x**2 - 28*y**2 = 1` | `fundamental solution (x, y) = (127, 24); sqrt(28) has continued-fraction period 4` |
| 811 | `63ac2d16` | `Row` | `x**2 - 29*y**2 = 1` | `fundamental solution (x, y) = (9801, 1820); sqrt(29) has continued-fraction period 5` |
| 812 | `c2fa8090` | `Row` | `x**2 - 30*y**2 = 1` | `fundamental solution (x, y) = (11, 2); sqrt(30) has continued-fraction period 2` |
| 813 | `03a3fe89` | `Row` | `x**2 - 31*y**2 = 1` | `fundamental solution (x, y) = (1520, 273); sqrt(31) has continued-fraction period 8` |
| 814 | `83f7803e` | `Row` | `x**2 - 32*y**2 = 1` | `fundamental solution (x, y) = (17, 3); sqrt(32) has continued-fraction period 4` |
| 815 | `d4da582f` | `Row` | `x**2 - 33*y**2 = 1` | `fundamental solution (x, y) = (23, 4); sqrt(33) has continued-fraction period 4` |
| 816 | `fb2f6184` | `Row` | `x**2 - 34*y**2 = 1` | `fundamental solution (x, y) = (35, 6); sqrt(34) has continued-fraction period 4` |
| 817 | `1d2a526d` | `Row` | `x**2 - 35*y**2 = 1` | `fundamental solution (x, y) = (6, 1); sqrt(35) has continued-fraction period 2` |
| 818 | `ea8227a3` | `Row` | `x**2 - 37*y**2 = 1` | `fundamental solution (x, y) = (73, 12); sqrt(37) has continued-fraction period 1` |
| 819 | `e9e2d3f8` | `Row` | `x**2 - 38*y**2 = 1` | `fundamental solution (x, y) = (37, 6); sqrt(38) has continued-fraction period 2` |
| 820 | `1c24c491` | `Row` | `x**2 - 39*y**2 = 1` | `fundamental solution (x, y) = (25, 4); sqrt(39) has continued-fraction period 2` |
| 821 | `5f21f901` | `Row` | `x**2 - 40*y**2 = 1` | `fundamental solution (x, y) = (19, 3); sqrt(40) has continued-fraction period 2` |
| 822 | `54d6ae68` | `Row` | `x**2 - 41*y**2 = 1` | `fundamental solution (x, y) = (2049, 320); sqrt(41) has continued-fraction period 3` |
| 823 | `fdca6227` | `Row` | `x**2 - 42*y**2 = 1` | `fundamental solution (x, y) = (13, 2); sqrt(42) has continued-fraction period 2` |
| 824 | `c1b23776` | `Row` | `x**2 - 43*y**2 = 1` | `fundamental solution (x, y) = (3482, 531); sqrt(43) has continued-fraction period 10` |
| 825 | `2d3692e5` | `Row` | `x**2 - 44*y**2 = 1` | `fundamental solution (x, y) = (199, 30); sqrt(44) has continued-fraction period 8` |
| 826 | `8c1cf95c` | `Row` | `x**2 - 45*y**2 = 1` | `fundamental solution (x, y) = (161, 24); sqrt(45) has continued-fraction period 6` |
| 827 | `3c2d925b` | `Row` | `x**2 - 46*y**2 = 1` | `fundamental solution (x, y) = (24335, 3588); sqrt(46) has continued-fraction period 12` |
| 828 | `a872e03a` | `Row` | `x**2 - 47*y**2 = 1` | `fundamental solution (x, y) = (48, 7); sqrt(47) has continued-fraction period 4` |
| 829 | `4e97ae79` | `Row` | `x**2 - 48*y**2 = 1` | `fundamental solution (x, y) = (7, 1); sqrt(48) has continued-fraction period 2` |
| 830 | `cb699c62` | `Row` | `x**2 - 50*y**2 = 1` | `fundamental solution (x, y) = (99, 14); sqrt(50) has continued-fraction period 1` |
| 831 | `92e58b83` | `Row` | `x**2 - 51*y**2 = 1` | `fundamental solution (x, y) = (50, 7); sqrt(51) has continued-fraction period 2` |
| 832 | `fe78cae4` | `Row` | `x**2 - 52*y**2 = 1` | `fundamental solution (x, y) = (649, 90); sqrt(52) has continued-fraction period 6` |
| 833 | `99a2044d` | `Row` | `x**2 - 53*y**2 = 1` | `fundamental solution (x, y) = (66249, 9100); sqrt(53) has continued-fraction period 5` |
| 834 | `bdf4549e` | `Row` | `x**2 - 54*y**2 = 1` | `fundamental solution (x, y) = (485, 66); sqrt(54) has continued-fraction period 6` |
| 835 | `42fe0e8f` | `Row` | `x**2 - 55*y**2 = 1` | `fundamental solution (x, y) = (89, 12); sqrt(55) has continued-fraction period 4` |
| 836 | `dc637270` | `Row` | `x**2 - 56*y**2 = 1` | `fundamental solution (x, y) = (15, 2); sqrt(56) has continued-fraction period 2` |
| 837 | `2a23b769` | `Row` | `x**2 - 57*y**2 = 1` | `fundamental solution (x, y) = (151, 20); sqrt(57) has continued-fraction period 6` |
| 838 | `e2949daa` | `Row` | `x**2 - 58*y**2 = 1` | `fundamental solution (x, y) = (19603, 2574); sqrt(58) has continued-fraction period 7` |
| 839 | `410bd8cb` | `Row` | `x**2 - 59*y**2 = 1` | `fundamental solution (x, y) = (530, 69); sqrt(59) has continued-fraction period 6` |
| 840 | `d6ae30bb` | `Row` | `x**2 - 60*y**2 = 1` | `fundamental solution (x, y) = (31, 4); sqrt(60) has continued-fraction period 4` |
| 841 | `cc891fd6` | `Row` | `x**2 - 2*y**2 = -1` | `solvable, smallest solution (x, y) = (1, 1)` |
| 842 | `2b71bc7b` | `Row` | `x**2 - 5*y**2 = -1` | `solvable, smallest solution (x, y) = (2, 1)` |
| 843 | `b4445ce1` | `Row` | `x**2 - 10*y**2 = -1` | `solvable, smallest solution (x, y) = (3, 1)` |
| 844 | `13b9a1bc` | `Row` | `x**2 - 13*y**2 = -1` | `solvable, smallest solution (x, y) = (18, 5)` |
| 845 | `992b5650` | `Row` | `x**2 - 17*y**2 = -1` | `solvable, smallest solution (x, y) = (4, 1)` |
| 846 | `52b19ba8` | `Row` | `x**2 - 26*y**2 = -1` | `solvable, smallest solution (x, y) = (5, 1)` |
| 847 | `97015d21` | `Row` | `x**2 - 29*y**2 = -1` | `solvable, smallest solution (x, y) = (70, 13)` |
| 848 | `44da9392` | `Row` | `x**2 - 37*y**2 = -1` | `solvable, smallest solution (x, y) = (6, 1)` |
| 849 | `eec2e5e7` | `Row` | `x**2 - 41*y**2 = -1` | `solvable, smallest solution (x, y) = (32, 5)` |
| 850 | `a223275d` | `Row` | `x**2 - 50*y**2 = -1` | `solvable, smallest solution (x, y) = (7, 1)` |
| 851 | `cdc71498` | `Row` | `x**2 - 53*y**2 = -1` | `solvable, smallest solution (x, y) = (182, 25)` |
| 852 | `c2fdd245` | `Row` | `x**2 - 58*y**2 = -1` | `solvable, smallest solution (x, y) = (99, 13)` |
| 853 | `b4675495` | `Row` | `x**2 - 61*y**2 = -1` | `solvable, smallest solution (x, y) = (29718, 3805)` |
| 854 | `eef9ebe1` | `Row` | `x**2 - 65*y**2 = -1` | `solvable, smallest solution (x, y) = (8, 1)` |
| 855 | `ae12a51a` | `Row` | `x**2 - 73*y**2 = -1` | `solvable, smallest solution (x, y) = (1068, 125)` |
| 856 | `03cd1ad7` | `Row` | `x**2 - 74*y**2 = -1` | `solvable, smallest solution (x, y) = (43, 5)` |
| 857 | `b53d5602` | `Row` | `x**2 - 82*y**2 = -1` | `solvable, smallest solution (x, y) = (9, 1)` |
| 858 | `1822af9f` | `Row` | `x**2 - 85*y**2 = -1` | `solvable, smallest solution (x, y) = (378, 41)` |
| 859 | `1f8bced9` | `Row` | `x**2 - D*y**2 = -1, D < 40 non-square` | `no integer solution for D = 3, 6, 7, 8, 11, 12, 14, 15, 18, 19, 20, 21, 22, 23, 24, 27, 28, 30, 31, 32, 33, 34, 35, 38, 39 (the period of sqrt(D) is even; this always happens when D has a prime factor 3 mod 4)` |
| 860 | `1b3120c2` | `Row` | `Pell recurrence for the solutions` | `x_(k+1) = x_1*x_k + D*y_1*y_k, y_(k+1) = x_1*y_k + y_1*x_k; for D = 2: (3, 2), (17, 12), (99, 70), (577, 408)` |
| 861 | `305d7425` | `Row` | `Pell with D = 2 and N = -1` | `x**2 - 2*y**2 = -1: (1, 1), (7, 5), (41, 29), (239, 169); every solution of N = 1 is the square of a solution of N = -1` |
| 862 | `22953edb` | `Row` | `Brahmagupta composition (generalized Pell)` | `(x_1**2 - D*y_1**2)*(x_2**2 - D*y_2**2) = (x_1*x_2 + D*y_1*y_2)**2 - D*(x_1*y_2 + x_2*y_1)**2, composing solution classes` |
| 863 | `9c0f6cbd` | `Row` | `Pell equation x**2 - D*y**2 = 1 growth` | `solution sizes grow like (x_1 + y_1*sqrt(D))**k; the fundamental solution can have about sqrt(D) digits (D = 61: (1766319049, 226153980); D = 109: (158070671986249, 15140424455100))` |
| 864 | `9dd229e4` | `Row` | `Solution of x**2 - 61*y**2 = 1` | `fundamental (x, y) = (1766319049, 226153980), the famous hard case solved by Brahmagupta/Bhaskara and Fermat's challenge (verified by exact arithmetic)` |
| 865 | `789f12c3` | `Row` | `Pell equation and rational approximations` | `x/y - sqrt(D) = 1/(y**2*(x/y + sqrt(D))) < 1/(2*sqrt(D)*y**2): the solutions are convergents of sqrt(D)` |
| 866 | `8f67f1fc` | `Row` | `Pell-type x**2 - D*y**2 = N, abs(N) < sqrt(D)` | `every primitive solution is a convergent p_k/q_k of sqrt(D), with N = (-1)**(k+1)*Q_(k+1) in the continued-fraction recurrence` |
| 867 | `0d3692a3` | `Row` | `Square triangular numbers` | `m*(m + 1)/2 = n**2 iff (2*m + 1)**2 - 8*n**2 = 1 (Pell with D = 8): (2*m + 1, n) = (3, 1), (17, 6), (99, 35), (577, 204) giving the square triangular numbers 1, 36, 1225, 41616` |
| | | | **Pythagorean triples and sums of squares** | |
| 868 | `3b913cdd` | `Row` | `a**2 + b**2 = c**2 with c = 5, a = 3` | `primitive triple (3, 4, 5) from (m, n) = (2, 1): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 869 | `64065776` | `Row` | `a**2 + b**2 = c**2 with c = 13, a = 5` | `primitive triple (5, 12, 13) from (m, n) = (3, 2): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 870 | `9171d041` | `Row` | `a**2 + b**2 = c**2 with c = 17, a = 8` | `primitive triple (8, 15, 17) from (m, n) = (4, 1): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 871 | `64d270c1` | `Row` | `a**2 + b**2 = c**2 with c = 25, a = 7` | `primitive triple (7, 24, 25) from (m, n) = (4, 3): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 872 | `994aced2` | `Row` | `a**2 + b**2 = c**2 with c = 29, a = 20` | `primitive triple (20, 21, 29) from (m, n) = (5, 2): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 873 | `c9164a86` | `Row` | `a**2 + b**2 = c**2 with c = 37, a = 12` | `primitive triple (12, 35, 37) from (m, n) = (6, 1): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 874 | `9531afd1` | `Row` | `a**2 + b**2 = c**2 with c = 41, a = 9` | `primitive triple (9, 40, 41) from (m, n) = (5, 4): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 875 | `8f0a1ef1` | `Row` | `a**2 + b**2 = c**2 with c = 53, a = 28` | `primitive triple (28, 45, 53) from (m, n) = (7, 2): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 876 | `24e3510a` | `Row` | `a**2 + b**2 = c**2 with c = 61, a = 11` | `primitive triple (11, 60, 61) from (m, n) = (6, 5): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 877 | `c4f2aabf` | `Row` | `a**2 + b**2 = c**2 with c = 65, a = 16` | `primitive triple (16, 63, 65) from (m, n) = (8, 1): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 878 | `cff7393e` | `Row` | `a**2 + b**2 = c**2 with c = 65, a = 33` | `primitive triple (33, 56, 65) from (m, n) = (7, 4): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 879 | `e8c7c44d` | `Row` | `a**2 + b**2 = c**2 with c = 73, a = 48` | `primitive triple (48, 55, 73) from (m, n) = (8, 3): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 880 | `fb07295e` | `Row` | `a**2 + b**2 = c**2 with c = 85, a = 13` | `primitive triple (13, 84, 85) from (m, n) = (7, 6): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 881 | `7001d15f` | `Row` | `a**2 + b**2 = c**2 with c = 85, a = 36` | `primitive triple (36, 77, 85) from (m, n) = (9, 2): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 882 | `057c52e2` | `Row` | `a**2 + b**2 = c**2 with c = 89, a = 39` | `primitive triple (39, 80, 89) from (m, n) = (8, 5): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 883 | `5fe9bed6` | `Row` | `a**2 + b**2 = c**2 with c = 97, a = 65` | `primitive triple (65, 72, 97) from (m, n) = (9, 4): a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2` |
| 884 | `74bd1c37` | `Row` | `Pythagorean parametrization identity` | `(m**2 - n**2)**2 + (2*m*n)**2 = (m**2 + n**2)**2 for all m, n` |
| 885 | `0d4bda7e` | `Row` | `Pythagorean triples with a given leg a = 2*k + 1 odd` | `(a, (a**2 - 1)/2, (a**2 + 1)/2); for even a = 2*k: (a, k**2 - 1, k**2 + 1)` |
| 886 | `07449496` | `Row` | `Rational points on the unit circle` | `x = (1 - t**2)/(1 + t**2), y = 2*t/(1 + t**2) for rational t gives all rational solutions of x**2 + y**2 = 1 (except (-1, 0))` |
| 887 | `f9031a5c` | `Row` | `Pythagorean quadruples a**2 + b**2 + c**2 = d**2` | `(m**2 + n**2 - p**2 - q**2, 2*(m*q + n*p), 2*(n*q - m*p), m**2 + n**2 + p**2 + q**2)` |
| 888 | `e21bb1d2` | `Row` | `Number of Pythagorean triples with hypotenuse at most N` | `about N*ln(N)/(2*pi) triples and N/(2*pi) primitive ones (Lehmer)` |
| 889 | `a7c0e201` | `Row` | `Primitive triples among the first 16` | `(3, 4, 5), (5, 12, 13), (8, 15, 17), (7, 24, 25), (20, 21, 29), (12, 35, 37), (9, 40, 41), (28, 45, 53), (11, 60, 61), (16, 63, 65), (33, 56, 65), (48, 55, 73), (13, 84, 85), (36, 77, 85), (39, 80, 89), (65, 72, 97)` |
| 890 | `1afdf999` | `Row` | `p = 5` | `5 = 1**2 + 2**2 (unique up to order and signs; p = 1 mod 4)` |
| 891 | `9fd9bde2` | `Row` | `p = 13` | `13 = 2**2 + 3**2 (unique up to order and signs; p = 1 mod 4)` |
| 892 | `9bd9b796` | `Row` | `p = 17` | `17 = 1**2 + 4**2 (unique up to order and signs; p = 1 mod 4)` |
| 893 | `25d2420f` | `Row` | `p = 29` | `29 = 2**2 + 5**2 (unique up to order and signs; p = 1 mod 4)` |
| 894 | `2bd48a18` | `Row` | `p = 37` | `37 = 1**2 + 6**2 (unique up to order and signs; p = 1 mod 4)` |
| 895 | `21cdbe95` | `Row` | `p = 41` | `41 = 4**2 + 5**2 (unique up to order and signs; p = 1 mod 4)` |
| 896 | `27d0069e` | `Row` | `p = 53` | `53 = 2**2 + 7**2 (unique up to order and signs; p = 1 mod 4)` |
| 897 | `95c86503` | `Row` | `p = 61` | `61 = 5**2 + 6**2 (unique up to order and signs; p = 1 mod 4)` |
| 898 | `97caa6c0` | `Row` | `p = 73` | `73 = 3**2 + 8**2 (unique up to order and signs; p = 1 mod 4)` |
| 899 | `a1eb0a29` | `Row` | `p = 89` | `89 = 5**2 + 8**2 (unique up to order and signs; p = 1 mod 4)` |
| 900 | `abed587e` | `Row` | `p = 97` | `97 = 4**2 + 9**2 (unique up to order and signs; p = 1 mod 4)` |
| 901 | `8ec3ba5a` | `Row` | `p = 101` | `101 = 1**2 + 10**2 (unique up to order and signs; p = 1 mod 4)` |
| 902 | `86c3adc2` | `Row` | `p = 109` | `109 = 3**2 + 10**2 (unique up to order and signs; p = 1 mod 4)` |
| 903 | `0cc0af1d` | `Row` | `p = 113` | `113 = 7**2 + 8**2 (unique up to order and signs; p = 1 mod 4)` |
| 904 | `d4c3d839` | `Row` | `Sums of two squares n = a**2 + b**2` | `n has such a representation iff each prime p = 3 (mod 4) divides n to an even power; e.g. 25 = 3**2 + 4**2 = 0**2 + 5**2, 50 = 1 + 49 = 25 + 25, 65 = 1 + 64 = 16 + 49` |
| 905 | `55fac77b` | `Row` | `Number of representations as two squares` | `r_2(n) = 4*(d_1(n) - d_3(n)); r_2(5) = 8, r_2(25) = 12, r_2(65) = 16` |
| 906 | `4eb7695f` | `Row` | `Number of representations as four squares` | `r_4(n) = 8*sum of divisors d of n with 4 not dividing d; r_4(1) = 8, r_4(2) = 24, r_4(3) = 32, r_4(4) = 24` |
| 907 | `584c702a` | `Row` | `Numbers that are not sums of three squares` | `exactly n = 4**a*(8*b + 7): 7, 15, 23, 28, 31, 39, 47, 55, 60, 63` |
| 908 | `1f4f4a83` | `Row` | `Brahmagupta-Fibonacci product` | `(a**2 + b**2)*(c**2 + d**2) = (a*c - b*d)**2 + (a*d + b*c)**2, so sums of two squares are closed under multiplication` |
| 909 | `e685fa8b` | `Row` | `Waring's problem g(k)` | `g(2) = 4, g(3) = 9, g(4) = 19, g(5) = 37, g(6) = 73 (the minimal number of k-th powers sufficing for all positive integers); G(k) (all sufficiently large integers) is G(2) = 4, G(4) = 16` |
| 910 | `097667a0` | `Row` | `Fermat's theorem on x**4 + y**4 = z**2` | `no solutions in positive integers (infinite descent), hence none for x**4 + y**4 = z**4; x**4 - y**4 = z**2 also has none` |
| 911 | `f26b6232` | `Row` | `Euler's n = 3 case` | `x**3 + y**3 = z**3 has no solutions in positive integers (descent in Z[omega])` |
| 912 | `c665f231` | `Row` | `Sum of two cubes` | `n = x**3 + y**3 with integers: 1729 = 1**3 + 12**3 = 9**3 + 10**3; the equation x**3 + y**3 = n relates to the elliptic curve u**2 = v**3 - 432*n**2` |
| 913 | `f050b7df` | `Row` | `x**2 + y**2 = 3*z**2` | `only the trivial solution (0, 0, 0): reduce mod 3, then descent` |
| 914 | `f2e316c4` | `Row` | `x**2 - 2*y**2 = 0` | `only (0, 0): the irrationality of sqrt(2)` |
| 915 | `257b4c1e` | `Row` | `x**2 + y**2 + z**2 = 7 (mod 8) impossible` | `squares mod 8 are 0, 1, 4, so a sum of three squares never equals 7 mod 8` |
| 916 | `87b8ec71` | `Row` | `x**2 + y**2 = 4*z + 3 impossible` | `squares are 0, 1 mod 4, so x**2 + y**2 is never 3 mod 4` |
| 917 | `4a9067ed` | `Row` | `x**3 + y**3 + z**3 = 3` | `(1, 1, 1), (4, 4, -5), and (569936821221962380720, -569936821113563493509, -472715493453327032) (Booker-Sutherland 2019); verified by exact integer arithmetic` |
| 918 | `3f53827a` | `Row` | `x**3 + y**3 + z**3 = 33` | `(8866128975287528, -8778405442862239, -2736111468807040) (Booker 2019); verified exactly` |
| 919 | `36422b2e` | `Row` | `x**3 + y**3 + z**3 = 42` | `(-80538738812075974, 80435758145817515, 12602123297335631) (Booker-Sutherland 2019); verified exactly` |
| 920 | `f28fdd65` | `Row` | `x**3 + y**3 + z**3 = k` | `no solution when k = 4 or 5 (mod 9) because cubes are 0, +-1 mod 9; for all other k < 1000 solutions are known (as of 2019)` |
| 921 | `8027644f` | `Row` | `Taxicab number 1729 = 1**3 + 12**3` | `= 9**3 + 10**3, the smallest integer that is a sum of two positive cubes in two ways (verified exactly)` |
| 922 | `7110a7db` | `Row` | `Mordell equation y**2 = x**3 + 1` | `integer points (-1, 0), (0, +-1), (2, +-3) only (five points)` |
| 923 | `721fb3f8` | `Row` | `Mordell equation y**2 = x**3 - 2` | `the only integer solutions are (3, +-5) (Fermat/Euler)` |
| 924 | `7710b14d` | `Row` | `Mordell equation y**2 = x**3 + 7` | `no integer solutions (mod 8 argument)` |
| 925 | `751fb8b1` | `Row` | `Mordell equation y**2 = x**3 - 1` | `the only integer solution is (1, 0)` |
| 926 | `4e8bff68` | `Row` | `Catalan-Mihailescu` | `x**a - y**b = 1 with x, y, a, b > 1 has only 3**2 - 2**3 = 1 (Mihailescu 2002)` |
| 927 | `ea487382` | `Row` | `Pillai's conjecture` | `for every fixed k > 0 the equation x**a - y**b = k has finitely many solutions in integers x, y > 0, a, b > 1 (open in general; k = 1 is Mihailescu's theorem)` |
| 928 | `631d3361` | `Row` | `Thue equation example x**3 - 2*y**3 = 1` | `integer solutions (1, 0) and (-1, -1) only (Delone-Nagell; Baker's method gives effective bounds)` |
| 929 | `65f4cd33` | `Row` | `Bachet-type equation y**2 = x**3 + k and abc` | `Hall's conjecture bounds abs(x**3 - y**2) from below by about x**(1/2); the abc conjecture would imply it up to epsilon` |
| 930 | `6acba87e` | `Row` | `Erdos-Straus 4/n = 1/x + 1/y + 1/z` | `verified for all n up to 10**17; each prime n has the identity families for n = 2 (mod 3), n = 3 (mod 4) etc.; open in general` |
| 931 | `c17d2be5` | `Row` | `Hilbert's tenth problem` | `undecidable over Z (Matiyasevich); an explicit universal Diophantine equation with 9 unknowns exists (Matiyasevich-Julia Robinson)` |
| 932 | `3cb7fe54` | `Row` | `Fermat's Last Theorem for polynomials` | `x**n + y**n = z**n has no nonconstant coprime polynomial solutions for n >= 3 (Mason-Stothers abc for polynomials)` |
| 933 | `de19a809` | `Row` | `Euler's conjecture counterexamples (sums of equal powers)` | `27**5 + 84**5 + 110**5 + 133**5 = 144**5 (Lander-Parkin 1966) and 95800**4 + 217519**4 + 414560**4 = 422481**4 (Elkies 1988)` |
| 934 | `71dfb9a9` | `Row` | `Markov equation x**2 + y**2 + z**2 = 3*x*y*z` | `all positive solutions arise from (1, 1, 1) by Vieta jumping (x, y, z) -> (x, y, 3*x*y - z): (1, 1, 2), (1, 2, 5), (1, 5, 13), (2, 5, 29)` |
| 935 | `92207413` | `Row` | `Vieta jumping on a**2 + b**2 = k*(a*b + 1)` | `minimal solutions have a = 0 and then b**2 = k, so k is a square (IMO 1988)` |
| 936 | `c5298421` | `Row` | `Egyptian fraction identity 1/n = 1/(n + 1) + 1/(n*(n + 1))` | `splits any unit fraction into two; 2/(2*k + 1) = 1/(k + 1) + 1/((k + 1)*(2*k + 1))` |
| 937 | `d54004b3` | `Row` | `Sylvester's sequence and unit fractions` | `s_(n+1) = s_n**2 - s_n + 1 (2, 3, 7, 43, 1807, ...) with sum 1/s_n = 1 - 1/(s_(n+1) - 1)` |
| 938 | `c30eb0f8` | `Row` | `Perfect numbers` | `even perfect numbers are exactly 2**(p-1)*(2**p - 1) with 2**p - 1 prime (Euclid-Euler); 6, 28, 496, 8128, 33550336; no odd perfect number is known` |
| 939 | `ab5c3468` | `Row` | `Amicable and sociable numbers` | `(220, 284) and (1184, 1210): sigma(n) - n of one is the other; Thabit ibn Qurra's rule produces some pairs` |
| 940 | `5fe582f6` | `Row` | `Fermat numbers` | `F_n = 2**(2**n) + 1 prime for n = 0..4 (3, 5, 17, 257, 65537), composite for n = 5..32; F_5 = 641*6700417` |


#### P06.C05 Functional Equation Solutions Table  (leaves 941..985, 45 leaves)

| ord | key | kind | expression | solutions (regularity assumptions stated) |
|---:|:---|:---|:---|:---|
| | | | **Cauchy-type equations** | |
| 941 | `a01f7dcf` | `Row` | `f(x + y) = f(x) + f(y)` | `f(x) = c*x if f is continuous at one point, monotone, or bounded on an interval; f(q) = q*f(1) for every rational q in general; wild (Hamel basis) solutions otherwise` |
| 942 | `68da08fc` | `Row` | `f(x + y) = f(x)*f(y)` | `f(x) = e**(c*x), or f = 0 (continuous or measurable); f = 0 or f never zero with f = e**(g), g additive` |
| 943 | `b33af765` | `Row` | `f(x*y) = f(x) + f(y), x, y > 0` | `f(x) = c*ln(x) (continuity or monotonicity)` |
| 944 | `c0b1fb1e` | `Row` | `f(x*y) = f(x)*f(y), x, y > 0` | `f(x) = x**c (continuous, f not identically 0), or f = 0` |
| 945 | `5f56e1cb` | `Row` | `f(x*y) = f(x)*f(y) on R, continuous` | `f = 0, f = 1, f(x) = abs(x)**c, f(x) = sgn(x)*abs(x)**c (c > 0 or c = 0 variants)` |
| 946 | `25f09f0b` | `Row` | `f(x + y) = f(x) + f(y) and f(x*y) = f(x)*f(y) on R` | `f = 0, f = identity (the only ring endomorphisms of R)` |
| 947 | `c0ebe8dd` | `Row` | `f(x + y) = f(x) + f(y) + 2*x*y` | `f(x) = x**2 + c*x (f - x**2 is additive)` |
| 948 | `14014039` | `Row` | `Pexider equation f(x + y) = g(x) + h(y)` | `f(x) = A*x + B + C, g(x) = A*x + B, h(x) = A*x + C` |
| 949 | `256f6422` | `Row` | `Jensen's equation f((x + y)/2) = (f(x) + f(y))/2` | `f(x) = a*x + b (continuity), or an additive function plus constant in general` |
| 950 | `11705eab` | `Row` | `Quadratic equation f(x + y) + f(x - y) = 2*f(x) + 2*f(y)` | `f(x) = c*x**2 (continuity); in general f(x) = B(x, x) for a symmetric biadditive B` |
| 951 | `0f5fd9b1` | `Row` | `d'Alembert's equation f(x + y) + f(x - y) = 2*f(x)*f(y)` | `continuous solutions f = 0, f = 1, f(x) = cos(c*x), f(x) = cosh(c*x)` |
| 952 | `db33ee7a` | `Row` | `Sine addition equation g(x + y) = g(x)*f(y) + g(y)*f(x)` | `solutions (g, f) = (sin(c*x), cos(c*x)), (sinh(c*x), cosh(c*x)), (c*x, 1), (0, anything compatible)` |
| 953 | `bb6b1382` | `Row` | `Cosine subtraction/addition f(x + y) = f(x)*f(y) - g(x)*g(y), g(x + y) = f(x)*g(y) + f(y)*g(x)` | `(f, g) = (e**(a*x)*cos(b*x), e**(a*x)*sin(b*x)), i.e. f + i*g is exponential` |
| 954 | `d7e3699f` | `Row` | `Wilson's equation f(x + y) + f(x - y) = 2*f(x)*g(y)` | `solutions f = g = cos or cosh, or f(x) = x, g = 1, or f = 0` |
| 955 | `0f623e8f` | `Row` | `Mean-value functional equation f(x) - f(y) = (x - y)*f'((x + y)/2)` | `f is a polynomial of degree at most 2` |
| 956 | `47f0dfd7` | `Row` | `Triangle-type equation f(x + y)*f(x - y) = f(x)**2 - f(y)**2` | `f(x) = c*x, c*sin(a*x), c*sinh(a*x) (sine functional equation)` |
| 957 | `aa79761f` | `Row` | `Logarithm-type equation f(x*y) = x*f(y) + y*f(x)` | `f(x) = c*x*ln(x) (x > 0)` |
| 958 | `9829f69b` | `Row` | `Homogeneity f(t*x) = t**k*f(x) for all t > 0` | `f(x) = x**k*f(1) on the positive axis; on R f(x) = abs(x)**k*(a + b*sgn(x))` |
| | | | **Compositional and iterative equations** | |
| 959 | `61c6addc` | `Row` | `f(f(x)) = x (involution)` | `f(x) = c - x; f(x) = c/x; f(x) = (a*x + b)/(c*x - a) (Mobius involutions); any f that pairs up points` |
| 960 | `907101e1` | `Row` | `f(g(x)) = g(f(x)) (commuting functions)` | `Chebyshev polynomials T_m, T_n commute: T_m(T_n(x)) = T_(m*n)(x) = T_n(T_m(x)); power maps x**m, x**n commute` |
| 961 | `22fb418a` | `Row` | `Fractional iteration f**t(x)` | `if psi is a Schroder function (psi(f(x)) = s*psi(x)) then f**t(x) = psi**(-1)(s**t*psi(x)); e.g. f(x) = 2*x gives f**t(x) = 2**t*x; f(x) = x/(1 + x) gives f**t(x) = x/(1 + t*x)` |
| 962 | `fdbcd3f4` | `Row` | `Schroder's equation psi(f(x)) = s*psi(x)` | `solved by psi(x) = lim_(n->inf) f**n(x)/s**n for 0 < abs(s) < 1 at an attracting fixed point 0 (Koenigs linearization)` |
| 963 | `d634e027` | `Row` | `Abel's equation alpha(f(x)) = alpha(x) + 1` | `alpha(x) = log_s(psi(x)) up to a constant (with s = f'(0)); linearizes the iteration: f**t(x) = alpha**(-1)(alpha(x) + t); for f(x) = 2*x, alpha(x) = log_2(x)` |
| 964 | `b5304c1b` | `Row` | `Boettcher's equation phi(f(x)) = phi(x)**d` | `for f(x) = x**d + O(x**(d+1)) near the superattracting fixed point 0, phi(x) = lim f**n(x)**(1/d**n) (Boettcher coordinates; used for Julia sets)` |
| 965 | `6e71b34c` | `Row` | `Functional square root of the exponential` | `exp has a real analytic half-iterate h(h(x)) = e**x (Kneser 1949), unique under natural conditions; no closed form is known` |
| 966 | `dec9bf7f` | `Row` | `Square root of f(x) = x + 1` | `h(x) = x + 1/2; of f(x) = 2*x: h(x) = sqrt(2)*x; of f(x) = x**2: h(x) = x**sqrt(2) for x > 1 (using conjugation by ln ln)` |
| 967 | `28559c41` | `Row` | `f(f(x)) = -x` | `no continuous real solution (a continuous solution would be injective, hence monotone, and f(f(x)) would be increasing); over C f(z) = i*z works` |
| 968 | `1e1b3a8f` | `Row` | `Conjugacy equation g = phi**(-1)*f*phi` | `classifies dynamics: an analytic map with an attracting fixed point of multiplier s (0 < abs(s) < 1) is locally analytically conjugate to x -> s*x (Koenigs)` |
| 969 | `cbd9a11a` | `Row` | `Equation f(x)**2 = f(x**2)` | `polynomial solutions f(x) = x**n and f = 0, 1 (for real polynomials)` |
| 970 | `197437d7` | `Row` | `Equation f(x)*f(1/x) = 1` | `f(x) = e**(g(ln x)) with g odd for x > 0, e.g. f(x) = x**c; the polynomial solutions are f = x**n and f = -x**n` |
| | | | **Special-function functional equations** | |
| 971 | `e811472b` | `Row` | `Gamma: f(x + 1) = x*f(x), f(1) = 1, f log-convex` | `f = Gamma (Bohr-Mollerup); Gamma(x + 1) = x*Gamma(x)` |
| 972 | `ec7eca5b` | `Row` | `Gamma reflection` | `Gamma(x)*Gamma(1 - x) = pi/sin(pi*x)` |
| 973 | `4db10b9a` | `Row` | `Gamma duplication` | `Gamma(x)*Gamma(x + 1/2) = 2**(1 - 2*x)*sqrt(pi)*Gamma(2*x)` |
| 974 | `b50e3ef4` | `Row` | `Riemann zeta functional equation` | `zeta(s) = 2**s*pi**(s-1)*sin(pi*s/2)*Gamma(1 - s)*zeta(1 - s); xi(s) = xi(1 - s) with xi(s) = (1/2)*s*(s - 1)*pi**(-s/2)*Gamma(s/2)*zeta(s)` |
| 975 | `4a0017b4` | `Row` | `Jacobi theta transformation` | `theta(-1/tau) = sqrt(-i*tau)*theta(tau) for theta(tau) = sum_(n in Z) e**(i*pi*n**2*tau), Im tau > 0 (Poisson summation)` |
| 976 | `bdc472a9` | `Row` | `Dirichlet L-function functional equation` | `Lambda(s, chi) = (q/pi)**((s+a)/2)*Gamma((s + a)/2)*L(s, chi) = epsilon(chi)*Lambda(1 - s, conj(chi)) for primitive chi mod q (a = 0 or 1)` |
| 977 | `872ad89d` | `Row` | `Weierstrass elliptic function addition` | `P(u + v) = (1/4)*((P'(u) - P'(v))/(P(u) - P(v)))**2 - P(u) - P(v)` |
| 978 | `63f21340` | `Row` | `Exponential generating identity E(s + t) = E(s)*E(t), E(0) = 1` | `E(t) = e**(c*t) (one-parameter semigroups; matrix: E(t) = e**(t*A))` |
| 979 | `941068d2` | `Row` | `Semigroup property T(s + t) = T(s)*T(t)` | `strongly continuous solutions T(t) = e**(t*A) with generator A (Hille-Yosida for unbounded A)` |
| 980 | `47555082` | `Row` | `Tschebyshev functional equation f(x + y) + f(x - y) = 2*f(x)*f(y) with f(0) = 1` | `same as d'Alembert: cosine, cosh, constant 1` |
| 981 | `419aee28` | `Row` | `Logistic map conjugacy` | `x -> 4*x*(1 - x) is conjugate to the tent map by phi(x) = (2/pi)*asin(sqrt(x))` |
| 982 | `8dfe2309` | `Row` | `Euler's reflection for the Beta function` | `B(x, 1 - x) = pi/sin(pi*x) for 0 < x < 1` |
| 983 | `74d29112` | `Row` | `Hurwitz and Dirichlet eta relations` | `eta(s) = (1 - 2**(1-s))*zeta(s) (alternating zeta) and zeta(s) = sum 1/n**s with the functional equation relating s and 1 - s` |
| 984 | `95ae1b83` | `Row` | `Bernoulli polynomial functional equations` | `B_n(x + 1) - B_n(x) = n*x**(n-1), B_n(1 - x) = (-1)**n*B_n(x), B_n'(x) = n*B_(n-1)(x)` |
| 985 | `389395e5` | `Row` | `Multiplication theorem` | `B_n(m*x) = m**(n-1)*sum_(k=0..m-1) B_n(x + k/m)` |


#### P06.C06 Recurrence Relations Solving Table  (leaves 986..1002, 17 leaves)

| ord | key | kind | expression | closed form or method (see the sequences catalog for terms and generating functions) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 986 | `9bfdce75` | `Row` | `First-order linear a_n = r*a_(n-1) + s` | `a_n = r**n*a_0 + s*(r**n - 1)/(r - 1) for r != 1; a_n = a_0 + n*s for r = 1` |
| 987 | `62ff11de` | `Row` | `Second-order linear homogeneous a_n = p*a_(n-1) + q*a_(n-2)` | `roots r_1, r_2 of t**2 - p*t - q = 0: a_n = A*r_1**n + B*r_2**n (distinct); a_n = (A + B*n)*r**n (double root); complex roots r*e**(+-i*theta): a_n = r**n*(A*cos(n*theta) + B*sin(n*theta))` |
| 988 | `9dac223b` | `Row` | `Fibonacci F_n = F_(n-1) + F_(n-2)` | `F_n = (phi**n - psi**n)/sqrt(5) (Binet), phi, psi = (1 +- sqrt(5))/2; F_n = round(phi**n/sqrt(5)); fast doubling F_(2n) = F_n*(2*F_(n+1) - F_n), F_(2n+1) = F_n**2 + F_(n+1)**2` |
| 989 | `de549b80` | `Row` | `Matrix power method` | `the vector (a_n, a_(n-1), ..., a_(n-k+1)) = C**n*(initial vector) for the companion matrix C; a_n in O(k**3*log n) time, or O(k*log k*log n) with polynomial arithmetic (Kitamasa)` |
| 990 | `4c5bf60a` | `Row` | `Constant-coefficient linear recurrence of order k` | `a_n = sum_i c_i*a_(n-i): characteristic polynomial x**k - c_1*x**(k-1) - ... - c_k; a_n = sum over roots r_j of P_j(n)*r_j**n with deg P_j = multiplicity - 1` |
| 991 | `9161e823` | `Row` | `Non-homogeneous linear recurrence` | `a_n = homogeneous solution + particular solution; for forcing term of the form c*s**n try A*s**n (times n**m if s is a characteristic root of multiplicity m); polynomial forcing: polynomial of the same degree` |
| 992 | `f4ccf611` | `Row` | `Generating-function method` | `A(x) = sum a_n*x**n satisfies Q(x)*A(x) = P(x) with Q the reversed characteristic polynomial; partial fractions of P/Q give the closed form` |
| 993 | `7d801e45` | `Row` | `Z-transform method` | `Y(z) = (initial-condition polynomial)/(z**k - c_1*z**(k-1) - ... - c_k); inverse transform by residues` |
| 994 | `3b7242ed` | `Row` | `First-order nonlinear x_(n+1) = f(x_n)` | `fixed points x* = f(x*), stable iff abs(f'(x*)) < 1; logistic r*x*(1 - x) has stable fixed point 1 - 1/r for 1 < r < 3 and a period-doubling cascade beyond` |
| 995 | `23fb4a95` | `Row` | `Riccati-type recurrence x_(n+1) = (a*x_n + b)/(c*x_n + d)` | `linearize by x_n = u_n/v_n with (u, v) updated by the matrix [[a, b], [c, d]]; closed form via eigenvalues of that matrix` |
| 996 | `69343662` | `Row` | `Divide-and-conquer recurrences T(n) = a*T(n/b) + f(n)` | `Master theorem: T = Theta(n**(log_b a)) if f = O(n**(log_b a - eps)); Theta(n**(log_b a)*log n) if f = Theta(n**(log_b a)); Theta(f) if f = Omega(n**(log_b a + eps)) with regularity` |
| 997 | `07dcc91b` | `Row` | `Akra-Bazzi recurrence T(x) = sum a_i*T(b_i*x) + g(x)` | `T(x) = Theta(x**p*(1 + integral(1..x) g(u)/u**(p+1) du)) where sum a_i*b_i**p = 1` |
| 998 | `9193eb02` | `Row` | `Catalan recurrence C_(n+1) = sum_(k=0..n) C_k*C_(n-k)` | `C_n = C(2n, n)/(n + 1) (generating function C(x) = 1 + x*C(x)**2)` |
| 999 | `ed647f4a` | `Row` | `Linear recurrence with polynomial coefficients (P-recursive)` | `holonomic sequences satisfy sum_i p_i(n)*a_(n+i) = 0; solved by hypergeometric ansatz (Petkovsek's Hyper), Zeilberger's creative telescoping for sums` |
| 1000 | `d063306d` | `Row` | `Linear recurrence in Z/mZ` | `sequences are eventually periodic; the Pisano period pi(m) of the Fibonacci recurrence mod m satisfies pi(m) <= 6*m, e.g. pi(2) = 3, pi(5) = 20, pi(10) = 60` |
| 1001 | `090af3f6` | `Row` | `Lucas sequences U_n(P, Q), V_n(P, Q)` | `U_n = (alpha**n - beta**n)/(alpha - beta), V_n = alpha**n + beta**n for roots of x**2 - P*x + Q; used in primality (Lucas-Lehmer, Baillie-PSW) and factoring (Williams p + 1)` |
| 1002 | `4af5fc4a` | `Row` | `Difference equations vs differential equations` | `linear constant-coefficient difference equations correspond to characteristic polynomial roots r_j giving r_j**n; ODEs give e**(lambda*t) with lambda from the characteristic polynomial` |


### Part P07 — INEQUALITY SOLVING TECHNIQUES & OPTIMIZATION AS EQUATION SOLVING  (leaves 1003..1119)


#### P07.C01 Core Rules  (leaves 1003..1023, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1003 | `0817a5ad` | `Rule` | `AM-GM Inequality` | `for nonnegative a_i, (a_1 + ... + a_n)/n >= (a_1*...*a_n)**(1/n), equality iff all a_i are equal; weighted form sum w_i*a_i >= prod a_i**w_i for weights w_i >= 0 with sum 1; chain QM >= AM >= GM >= HM` |
| 1004 | `582f024c` | `Rule` | `Power Mean Inequality` | `M_p(a) = (sum a_i**p/n)**(1/p) is nondecreasing in p (M_0 = geometric mean, M_(-1) = harmonic, M_1 = arithmetic, M_2 = quadratic, M_inf = max, M_(-inf) = min)` |
| 1005 | `f4bdca26` | `Rule` | `Cauchy-Schwarz Inequality` | `(sum a_i*b_i)**2 <= (sum a_i**2)*(sum b_i**2), equality iff the vectors are proportional; Engel/Titu form sum a_i**2/b_i >= (sum a_i)**2/(sum b_i) for b_i > 0` |
| 1006 | `03c42a36` | `Rule` | `Holder's Inequality` | `sum abs(a_i*b_i) <= (sum abs(a_i)**p)**(1/p)*(sum abs(b_i)**q)**(1/q) for p, q > 1 with 1/p + 1/q = 1; Cauchy-Schwarz is p = q = 2; the integral form holds for functions in L**p, L**q` |
| 1007 | `22f0452a` | `Rule` | `Minkowski's Inequality` | `(sum abs(a_i + b_i)**p)**(1/p) <= (sum abs(a_i)**p)**(1/p) + (sum abs(b_i)**p)**(1/p) for p >= 1 (the triangle inequality in l**p); reversed for 0 < p < 1` |
| 1008 | `ad4b1dbf` | `Rule` | `Rearrangement Inequality` | `for sequences a_1 <= ... <= a_n and b_1 <= ... <= b_n, sum a_i*b_i >= sum a_i*b_(sigma(i)) >= sum a_i*b_(n+1-i) for every permutation sigma (similarly ordered sums are largest)` |
| 1009 | `b41e9e0e` | `Rule` | `Chebyshev's Sum Inequality` | `if a_1 <= ... <= a_n and b_1 <= ... <= b_n then (1/n)*sum a_i*b_i >= ((1/n)*sum a_i)*((1/n)*sum b_i); reversed if one sequence is decreasing` |
| 1010 | `fa3dec2d` | `Rule` | `Jensen's Inequality` | `for convex f, f(sum w_i*x_i) <= sum w_i*f(x_i) (weights w_i >= 0, sum 1), equality iff f is affine on the hull or all x_i coincide; reversed for concave f; the integral form f(E[X]) <= E[f(X)]` |
| 1011 | `136b57b2` | `Rule` | `Karamata's (Majorization) Inequality` | `if x majorizes y (same sum, partial sums of the decreasingly sorted x dominate) then sum f(x_i) >= sum f(y_i) for every convex f` |
| 1012 | `4af62b7f` | `Rule` | `Schur's Inequality` | `for x, y, z >= 0 and t > 0, sum x**t*(x - y)*(x - z) >= 0; for t = 1 it reads x**3 + y**3 + z**3 + 3*x*y*z >= sum_sym x**2*y` |
| 1013 | `2d3ebc7f` | `Rule` | `Muirhead's Inequality` | `if the exponent vector alpha majorizes beta then sum_sym x_1**(alpha_1)*...*x_n**(alpha_n) >= sum_sym x_1**(beta_1)*...*x_n**(beta_n) for positive x_i` |
| 1014 | `db13380a` | `Rule` | `Young's Inequality` | `a*b <= a**p/p + b**q/q for a, b >= 0, p, q > 1 with 1/p + 1/q = 1 (equality iff a**p = b**q); the source of Holder's inequality` |
| 1015 | `a63b94ba` | `Rule` | `Bernoulli's Inequality` | `(1 + x)**n >= 1 + n*x for integers n >= 0 and x >= -1 (and for real n >= 1 or n <= 0, x > -1); the reverse holds for 0 <= n <= 1` |
| 1016 | `4ffd5176` | `Rule` | `Tangent-Line Trick` | `to prove sum f(x_i) >= n*f(m) given sum x_i = n*m, find the tangent line f(x) >= f(m) + f'(m)*(x - m) valid on the whole domain and sum these inequalities (the sum of the linear terms vanishes)` |
| 1017 | `6dbb5b8e` | `Rule` | `Sum-of-Squares (SOS) Method` | `to show P >= 0 write P as sum of squares or as sum_(i<j) S_(ij)*(x_i - x_j)**2 with S_(ij) >= 0; polynomial SOS certificates are found by semidefinite programming (Parrilo, Lasserre hierarchy)` |
| 1018 | `f35aa8af` | `Rule` | `Fourier-Motzkin Elimination` | `eliminate a variable x from a system of linear inequalities by pairing every inequality with a lower bound and one with an upper bound on x; terminates with a feasibility test (doubly exponential in the worst case)` |
| 1019 | `e28ccbd8` | `Rule` | `Farkas' Lemma` | `exactly one of the following holds: A*x = b with x >= 0 is solvable, or there is y with A^T*y >= 0 and b^T*y < 0; the basis of LP duality and infeasibility certificates` |
| 1020 | `e5af3297` | `Rule` | `KKT Conditions` | `for min f(x) s.t. g_i(x) <= 0, h_j(x) = 0, a local minimizer x* (under a constraint qualification such as LICQ or Slater) has multipliers mu_i >= 0, lambda_j with grad f + sum mu_i*grad g_i + sum lambda_j*grad h_j = 0, mu_i*g_i = 0 (complementary slackness) and primal feasibility; sufficient for global optimality in the convex case` |
| 1021 | `9775c2fc` | `Rule` | `Lagrange Multipliers` | `at a constrained extremum of f subject to h(x) = 0 (with independent gradients), grad f = sum lambda_j*grad h_j; solve the (n + m) equations in (x, lambda); second-order test on the tangent space of the Hessian of the Lagrangian` |
| 1022 | `9b65a108` | `Rule` | `LP and QP as Linear Systems` | `equality-constrained QP min (1/2)*x^T*Q*x + c^T*x s.t. A*x = b has the KKT linear system [[Q, A^T], [A, 0]]*[x; lambda] = [-c; b], uniquely solvable iff Q is positive definite on the null space of A and A has full row rank` |
| 1023 | `f9154476` | `Rule` | `Linear Complementarity Problem (LCP)` | `find z >= 0 with w = M*z + q >= 0 and z^T*w = 0; KKT conditions of QPs and Nash equilibria of bimatrix games are LCPs; solved by Lemke's pivoting or interior-point methods; unique solution for every q iff M is a P-matrix` |


#### P07.C02 Inequality Solving Techniques Table  (leaves 1024..1074, 51 leaves)

| ord | key | kind | expression | result and equality case |
|---:|:---|:---|:---|:---|
| | | | **Classical inequalities with checkable instances** | |
| 1024 | `3d5a5638` | `Row` | `Two-variable AM-GM a + b >= 2*sqrt(a*b)` | `equality iff a = b (a, b >= 0); equivalent to (sqrt(a) - sqrt(b))**2 >= 0` |
| 1025 | `4621d677` | `Row` | `a + 1/a >= 2 (a > 0)` | `equality iff a = 1; for a < 0 the sum is <= -2` |
| 1026 | `2bdc447a` | `Row` | `(a + b)*(1/a + 1/b) >= 4 (a, b > 0)` | `equality iff a = b` |
| 1027 | `fa1d137d` | `Row` | `a**2 + b**2 >= 2*a*b` | `equality iff a = b (real a, b)` |
| 1028 | `87473a6c` | `Row` | `a*b <= ((a + b)/2)**2` | `the largest product at a fixed sum occurs at a = b` |
| 1029 | `907d88b3` | `Row` | `(a + b + c)**2 >= 3*(a*b + b*c + c*a)` | `equality iff a = b = c (real)` |
| 1030 | `04d799fa` | `Row` | `a**2 + b**2 + c**2 >= a*b + b*c + c*a` | `equality iff a = b = c` |
| 1031 | `b08bd33e` | `Row` | `a**3 + b**3 + c**3 >= 3*a*b*c (a, b, c >= 0)` | `equality iff a = b = c (AM-GM for three variables)` |
| 1032 | `3f65cac9` | `Row` | `(a + b + c)*(1/a + 1/b + 1/c) >= 9 (positive)` | `equality iff a = b = c` |
| 1033 | `fd4a5abe` | `Row` | `Nesbitt a/(b + c) + b/(c + a) + c/(a + b) >= 3/2 (positive)` | `equality iff a = b = c` |
| 1034 | `71aef7a9` | `Row` | `Harmonic-geometric-arithmetic chain for two numbers` | `2*a*b/(a + b) <= sqrt(a*b) <= (a + b)/2 <= sqrt((a**2 + b**2)/2) (positive a, b)` |
| 1035 | `40b810d3` | `Row` | `Cauchy-Schwarz for two vectors (a_1*b_1 + a_2*b_2)**2 <= (a_1**2 + a_2**2)*(b_1**2 + b_2**2)` | `equality iff a_1*b_2 = a_2*b_1 (Lagrange identity gives the defect (a_1*b_2 - a_2*b_1)**2)` |
| 1036 | `c273a40a` | `Row` | `Titu/Engel form a**2/x + b**2/y >= (a + b)**2/(x + y) (x, y > 0)` | `equality iff a/x = b/y` |
| 1037 | `3245a13b` | `Row` | `Weighted AM-GM with weights 1/3, 2/3` | `a/3 + 2*b/3 >= a**(1/3)*b**(2/3) (a, b >= 0)` |
| 1038 | `fa597e7c` | `Row` | `Young's inequality with p = 3, q = 3/2` | `a*b <= a**3/3 + (2/3)*b**(3/2) (a, b >= 0)` |
| 1039 | `9d938a9e` | `Row` | `Bernoulli (1 + x)**n >= 1 + n*x (x >= -1, integer n >= 0)` | `equality iff x = 0 or n in {0, 1}` |
| 1040 | `c444747f` | `Row` | `e**x >= 1 + x (all real x)` | `equality iff x = 0; follows from convexity (tangent at 0)` |
| 1041 | `afbe2746` | `Row` | `ln(x) <= x - 1 (x > 0)` | `equality iff x = 1; and ln(x) >= 1 - 1/x` |
| 1042 | `f1bf8139` | `Row` | `sin(x) <= x for x >= 0 and sin(x) >= (2/pi)*x for 0 <= x <= pi/2 (Jordan)` | `equality only at x = 0 (and x = pi/2 for Jordan's lower bound)` |
| 1043 | `350bbdad` | `Row` | `Bounds for the arctangent x/(1 + x**2) <= arctan(x) <= x for x >= 0` | `equality only at x = 0` |
| 1044 | `becf76c3` | `Row` | `Cosine lower bound cos(x) >= 1 - x**2/2` | `for all real x, equality only at x = 0` |
| 1045 | `42fec9df` | `Row` | `(1 + 1/n)**n < e < (1 + 1/n)**(n + 1)` | `n positive integer; both sequences converge to e (increasing from below, decreasing from above)` |
| 1046 | `85c19c90` | `Row` | `Factorial bounds e*(n/e)**n <= n! <= e*n*(n/e)**n` | `for integers n >= 1; Stirling n! ~ sqrt(2*pi*n)*(n/e)**n, and AM-GM gives n! <= ((n + 1)/2)**n` |
| 1047 | `6e54d1a8` | `Row` | `Harmonic sum bounds ln(n + 1) <= 1 + 1/2 + ... + 1/n <= 1 + ln(n)` | `(1 if log(n+1)<=sum(1/k for k in range(1,n+1))<=1+log(n) else 0) ## 1` |
| 1048 | `4a6d7b87` | `Row` | `Chebyshev sum example` | `for a = (1, 2, 3), b = (4, 5, 6): (1*4 + 2*5 + 3*6)/3 = 32/3 >= 2*5 = 10 (the mean of the products exceeds the product of the means)` |
| 1049 | `ca619fa2` | `Row` | `Rearrangement example` | `for a = (1, 2, 3), b = (4, 5, 6): sorted pairing 4 + 10 + 18 = 32 is the maximum, reversed pairing 6 + 10 + 12 = 28 the minimum` |
| 1050 | `f02f5472` | `Row` | `Jensen with the exponential` | `e**((x + y)/2) <= (e**x + e**y)/2, equivalently (e**x + e**y)/2 >= e**((x + y)/2) (convexity)` |
| 1051 | `7919485e` | `Row` | `Jensen with the logarithm` | `(ln(x) + ln(y))/2 <= ln((x + y)/2) (concavity; this is AM-GM)` |
| 1052 | `c45d19cf` | `Row` | `Jensen with the square root, constrained sum` | `for positive x_i with sum 3: sqrt(x_1) + sqrt(x_2) + sqrt(x_3) <= 3` |
| 1053 | `9932f495` | `Row` | `Hoelder example (p = q = 2 is Cauchy-Schwarz; p = 3, q = 3/2)` | `(a*c + b*d) <= (a**3 + b**3)**(1/3)*(c**1.5 + d**1.5)**(2/3) (positive)` |
| 1054 | `da3b70f3` | `Row` | `Minkowski example (p = 2)` | `sqrt((a + c)**2 + (b + d)**2) <= sqrt(a**2 + b**2) + sqrt(c**2 + d**2) (the planar triangle inequality)` |
| 1055 | `45a91546` | `Row` | `Muirhead example (3, 0) majorizes (2, 1)` | `a**3 + b**3 >= a**2*b + a*b**2 (a, b >= 0)` |
| 1056 | `d65381f0` | `Row` | `Muirhead example (4, 0, 0) majorizes (2, 1, 1)` | `a**4 + b**4 + c**4 >= a*b*c*(a + b + c)` |
| 1057 | `5bd2bd27` | `Row` | `Schur t = 1 instance` | `a**3 + b**3 + c**3 + 3*a*b*c >= a**2*b + a**2*c + b**2*a + b**2*c + c**2*a + c**2*b` |
| 1058 | `46f835c2` | `Row` | `SOS example` | `a**2 + b**2 + c**2 - a*b - b*c - c*a = ((a - b)**2 + (b - c)**2 + (c - a)**2)/2 >= 0` |
| 1059 | `2038a4be` | `Row` | `SOS certificate for a**4 + b**4 + c**4 >= a*b*c*(a + b + c)` | `a**4 + b**4 + c**4 - a*b*c*(a + b + c) = (1/2)*((a**2 - b**2)**2 + (b**2 - c**2)**2 + (c**2 - a**2)**2) + (1/2)*((a*b - b*c)**2 + (b*c - c*a)**2 + (c*a - a*b)**2)` |
| 1060 | `9c386e74` | `Row` | `Tangent-line trick example (sum x_i = 3)` | `x_i**2 >= 2*x_i - 1 gives x_1**2 + x_2**2 + x_3**2 >= 2*3 - 3 = 3` |
| 1061 | `64f6021e` | `Row` | `Tangent-line trick example 2` | `ln(x) <= x - 1 for the positive x_i gives ln(x_1*x_2*x_3) <= x_1 + x_2 + x_3 - 3` |
| 1062 | `79513032` | `Row` | `x*ln(x) >= x - 1 (x > 0)` | `equality iff x = 1; from ln x >= 1 - 1/x` |
| 1063 | `3d09bae2` | `Row` | `Entropy bound` | `for a probability vector p with n entries, -sum p_i*ln(p_i) <= ln(n) (Jensen), equality iff p is uniform` |
| 1064 | `5fca2c7f` | `Row` | `Hardy-Littlewood-Polya example` | `if (x_i) majorizes (y_i) then sum x_i**2 >= sum y_i**2; (3, 0, 0) majorizes (1, 1, 1): 9 >= 3` |
| 1065 | `eb8ec5cb` | `Row` | `Triangle inequalities for sides` | `a < b + c, b < c + a, c < a + b; Ravi substitution a = y + z, b = z + x, c = x + y with x, y, z > 0 turns them into positivity` |
| 1066 | `94cee4fd` | `Row` | `Isoperimetric-type inequality for rectangles` | `perimeter 2*(a + b) = P fixed: area a*b <= P**2/16 with equality iff a = b (square)` |
| 1067 | `48c8727b` | `Row` | `Bernoulli-type for exponents` | `for 0 <= n <= 1, (1 + x)**n <= 1 + n*x (x >= -1)` |
| 1068 | `0cdc0c90` | `Row` | `Fourier-Motzkin example` | `{y >= x, y <= 2*x + 1}: pair the lower bound x with the upper bound 2*x + 1 and eliminate y to get x <= 2*x + 1, i.e. x >= -1` |
| 1069 | `0f7a3f74` | `Row` | `Farkas certificate example` | `A = [[1, 1]], b = -1: A*x = b with x >= 0 has no solution; certificate y = 1 satisfies A^T*y = (1, 1) >= 0 and b^T*y = -1 < 0` |
| 1070 | `e1ad293f` | `Row` | `Diamond region abs(x) + abs(y) <= 1` | `the square with vertices (+-1, 0), (0, +-1), area 2; the system x + y <= 1, x - y <= 1, -x + y <= 1, -x - y <= 1` |
| 1071 | `86685cf5` | `Row` | `Linear program feasibility` | `A*x <= b, x >= 0 is feasible iff there is no y >= 0 with A^T*y >= 0 and b^T*y < 0 (Farkas variant); detected by phase one of the simplex method` |
| 1072 | `13631b7c` | `Row` | `Polynomial inequality by interval root isolation` | `P(x) >= 0 on [a, b] holds iff P has no sign change in the interior or the isolating intervals show nonnegative values (Sturm sequences)` |
| 1073 | `70e13cb8` | `Row` | `Positivstellensatz (Krivine-Stengle)` | `the semialgebraic system f_i >= 0, h_j = 0 has no real solution iff -1 = sigma + sum q_j*h_j with sigma in the preordering generated by the f_i (sums of squares times products of the f_i) and q_j polynomials (a certificate of infeasibility, degree bound unknown)` |
| 1074 | `ec0590f5` | `Row` | `Polya's theorem on positive forms` | `if F is a form positive on the simplex then (x_1 + ... + x_n)**N * F has all positive coefficients for N large enough` |


#### P07.C03 Optimization as Equation Solving Table  (leaves 1075..1119, 45 leaves)

| ord | key | kind | expression | stationarity/KKT system and solution |
|---:|:---|:---|:---|:---|
| | | | **Unconstrained and equality-constrained problems** | |
| 1075 | `52112b7c` | `Row` | `Unconstrained minimization` | `stationarity grad f(x) = 0 (n equations), second-order sufficient condition Hessian positive definite; Newton for grad f = 0 gives x_(k+1) = x_k - H(x_k)**(-1)*grad f(x_k)` |
| 1076 | `c1736e1e` | `Row` | `Quadratic minimization min (1/2)*x^T*Q*x - b^T*x` | `x = Q**(-1)*b for positive definite Q (Q*x = b); minimum value -(1/2)*b^T*Q**(-1)*b` |
| 1077 | `ff8df4ac` | `Row` | `Exact line search for a quadratic along direction d` | `alpha = -g^T*d/(d^T*Q*d) with g = Q*x - b; for steepest descent alpha = g^T*g/(g^T*Q*g)` |
| 1078 | `0801f850` | `Row` | `min x**2 + y**2 subject to x + y = 1` | `grad f = lambda*grad h: 2*x = 2*y = lambda, so x = y = 1/2, lambda = 1, minimum 1/2` |
| 1079 | `b3b9e7ad` | `Row` | `max x*y subject to x + y = s` | `y = lambda = x: x = y = s/2, maximum s**2/4 (AM-GM)` |
| 1080 | `fb63e99b` | `Row` | `Distance from the origin to the hyperplane a^T*x = b` | `x* = b*a/norm(a)**2 and distance abs(b)/norm(a)` |
| 1081 | `997c6bb0` | `Row` | `Projection onto an affine subspace {A*x = b}` | `P(x_0) = x_0 - A^T*(A*A^T)**(-1)*(A*x_0 - b)` |
| 1082 | `eef2cebc` | `Row` | `Minimum-variance portfolio min (1/2)*w^T*S*w subject to 1^T*w = 1` | `S*w = lambda*1, w = S**(-1)*1/(1^T*S**(-1)*1), minimum variance 1/(1^T*S**(-1)*1)` |
| 1083 | `711b4fde` | `Row` | `Maximum of a quadratic form on the sphere` | `max x^T*A*x subject to norm(x) = 1 is the largest eigenvalue lambda_max (Rayleigh quotient), attained at the corresponding eigenvector: A*x = lambda*x` |
| 1084 | `6e5b8f5f` | `Row` | `Lagrange multiplier for the ellipse max x + y s.t. x**2/4 + y**2 = 1` | `(1, 1) = lambda*(x/2, 2*y): x = 4*y, y = +-1/sqrt(5), maximum 5/sqrt(5) = sqrt(5) at (4/sqrt(5), 1/sqrt(5))` |
| 1085 | `b2f05ee6` | `Row` | `Lagrange duality` | `the dual function g(lambda, mu) = inf_x L(x, lambda, mu) is concave and lower-bounds the primal optimum (weak duality); strong duality holds for convex problems under Slater's condition` |
| 1086 | `8779566b` | `Row` | `KKT for min (x - 2)**2 subject to x <= 1` | `grad: 2*(x - 2) + mu = 0, mu*(x - 1) = 0, mu >= 0: x = 1, mu = 2 (the constraint is active)` |
| 1087 | `0d319c17` | `Row` | `KKT for LP min c^T*x s.t. A*x = b, x >= 0` | `A^T*y + s = c, x >= 0, s >= 0, x_i*s_i = 0 (primal feasibility, dual feasibility, complementary slackness); strong duality c^T*x = b^T*y` |
| 1088 | `f540d5af` | `Row` | `KKT for QP min (1/2)*x^T*Q*x + c^T*x s.t. A*x = b, x >= 0` | `Q*x + c - A^T*y - s = 0, A*x = b, x >= 0, s >= 0, x_i*s_i = 0: an LCP` |
| 1089 | `e492f206` | `Row` | `LCP from a convex QP with only nonnegativity` | `min (1/2)*x^T*Q*x + c^T*x s.t. x >= 0 gives w = Q*x + c >= 0, x >= 0, x^T*w = 0` |
| 1090 | `fbdd966c` | `Row` | `Normal equations as stationarity` | `min norm(A*x - b)**2 has gradient 2*A^T*(A*x - b) = 0, i.e. A^T*A*x = A^T*b` |
| 1091 | `dc62adfc` | `Row` | `Gauss-Newton step` | `minimizing (1/2)*norm(r(x))**2: solve (J^T*J)*d = -J^T*r; Levenberg-Marquardt solves (J^T*J + mu*D)*d = -J^T*r, interpolating between Gauss-Newton and gradient descent` |
| 1092 | `5401b6f5` | `Row` | `Trust-region subproblem` | `min g^T*d + (1/2)*d^T*H*d s.t. norm(d) <= Delta is solved by d = -(H + lambda*I)**(-1)*g with lambda >= max(0, -lambda_min(H)) and lambda*(norm(d) - Delta) = 0; solve norm(d(lambda)) = Delta by Newton on 1/norm(d) (More-Sorensen)` |
| 1093 | `3aa3174a` | `Row` | `Armijo backtracking condition` | `f(x + alpha*d) <= f(x) + c_1*alpha*grad f(x)^T*d (c_1 about 1e-4), with curvature (Wolfe) condition grad f(x + alpha*d)^T*d >= c_2*grad f(x)^T*d (c_1 < c_2 < 1)` |
| 1094 | `fedeab63` | `Row` | `Secant (BFGS) update` | `B_(k+1) = B_k - (B_k*s*s^T*B_k)/(s^T*B_k*s) + (y*y^T)/(y^T*s), satisfying B_(k+1)*s = y; maintains positive definiteness when y^T*s > 0` |
| 1095 | `affc339c` | `Row` | `Karush-Kuhn-Tucker system for interior points` | `perturbed complementarity x_i*s_i = tau, Newton step on the KKT residual; central path as tau -> 0` |
| 1096 | `b06a0586` | `Row` | `Variational inequalities and complementarity` | `find x in K with F(x)^T*(y - x) >= 0 for all y in K; for K = R_+**n it is the NCP: x >= 0, F(x) >= 0, x^T*F(x) = 0` |
| 1097 | `d99dc78d` | `Row` | `Nash equilibrium of a bimatrix game` | `supports solved by linear equalities (indifference conditions) and checked by inequalities; an LCP (Lemke-Howson)` |
| 1098 | `8d93737c` | `Row` | `Optimal transport as equations (Sinkhorn)` | `the entropic plan P = diag(u)*K*diag(v) with K = e**(-C/eps) satisfies P*1 = a, P^T*1 = b; alternate u = a/(K*v), v = b/(K^T*u) (a fixed-point iteration)` |
| 1099 | `af6e5430` | `Row` | `Fixed points for equilibria` | `an equilibrium x* = T(x*); for a contraction T the Banach iteration converges; Bellman equation V = max_a (r + gamma*P_a*V) is a gamma-contraction in the sup norm` |
| | | | **Proximal operators and closed-form subproblems (used in ADMM, proximal gradient)** | |
| 1100 | `504dc78d` | `Row` | `prox of the l1 norm` | `prox_(lambda*norm_1)(v)_i = sgn(v_i)*max(abs(v_i) - lambda, 0) (soft thresholding), the solution of min_x lambda*abs(x) + (x - v)**2/2` |
| 1101 | `9cb17a3d` | `Row` | `prox of the squared l2 norm` | `prox_(lambda*norm(.)**2/2)(v) = v/(1 + lambda)` |
| 1102 | `785b30f6` | `Row` | `prox of the l2 norm (group lasso)` | `prox_(lambda*norm(.))(v) = max(1 - lambda/norm(v), 0)*v (block soft thresholding)` |
| 1103 | `801f40af` | `Row` | `prox of an indicator` | `prox_(I_C)(v) = projection of v onto the closed convex set C` |
| 1104 | `fdfec46e` | `Row` | `Projection onto the Euclidean unit ball` | `v/max(1, norm(v)); onto a box [l, u]: clip(v, l, u); onto a hyperplane a^T*x = b: v - ((a^T*v - b)/norm(a)**2)*a` |
| 1105 | `131e8334` | `Row` | `Projection onto the probability simplex` | `x_i = max(v_i - tau, 0) with tau chosen so that sum x_i = 1, computed by sorting in O(n log n) (Held-Wolfe-Crowder, Duchi et al.)` |
| 1106 | `204ee2f9` | `Row` | `Projection onto the l1 ball` | `soft threshold with the tau that makes the l1 norm equal the radius (simplex projection of abs(v))` |
| 1107 | `10c31c8e` | `Row` | `prox of the logarithmic barrier` | `prox_(-lambda*ln)(v) = (v + sqrt(v**2 + 4*lambda))/2 (solves x**2 - v*x - lambda = 0 with x > 0)` |
| 1108 | `ea4060ac` | `Row` | `prox of the Huber function` | `prox_(lambda*rho_delta)(v) = v/(1 + lambda) if abs(v) <= delta*(1 + lambda), and v - lambda*delta*sgn(v) otherwise` |
| 1109 | `534b04ea` | `Row` | `prox of the nuclear norm (singular value thresholding)` | `U*max(S - lambda, 0)*V^T for the SVD A = U*S*V^T` |
| 1110 | `3f6d55f8` | `Row` | `prox of the hinge loss max(0, 1 - y*x)` | `piecewise: x = v if y*v >= 1, x = v + lambda*y if y*v <= 1 - lambda, otherwise x = y (for the scalar problem with label y = +-1)` |
| 1111 | `fe894fb9` | `Row` | `Moreau decomposition` | `v = prox_f(v) + prox_(f*)(v) for a closed convex f; for f = lambda*norm_1, f* is the indicator of the l_inf ball of radius lambda` |
| 1112 | `a0fd6a78` | `Row` | `Lasso optimality (KKT)` | `A^T*(A*x - b) + lambda*s = 0 with s_i = sgn(x_i) if x_i != 0 and abs(s_i) <= 1 if x_i = 0; lambda_max = norm(A^T*b)_inf is the smallest lambda giving x = 0` |
| 1113 | `d1961047` | `Row` | `Elastic net proximal step` | `prox of lambda_1*norm_1 + (lambda_2/2)*norm_2**2 is soft_threshold(v, lambda_1)/(1 + lambda_2)` |
| 1114 | `2b762d67` | `Row` | `Ridge regression closed form` | `x = (A^T*A + lambda*I)**(-1)*A^T*b (stationarity); via the SVD x = sum sigma_i*(u_i^T*b)/(sigma_i**2 + lambda)*v_i` |
| 1115 | `a2d22ad2` | `Row` | `ADMM for lasso min (1/2)*norm(A*x - b)**2 + lambda*norm_1(z) s.t. x = z` | `x-update (A^T*A + rho*I)*x = A^T*b + rho*(z - u); z-update z = soft_threshold(x + u, lambda/rho); dual update u <- u + x - z` |
| 1116 | `26e5fed8` | `Row` | `ADMM general form` | `min f(x) + g(z) s.t. A*x + B*z = c: x <- argmin f + (rho/2)*norm(A*x + B*z - c + u)**2, z <- argmin g + (rho/2)*norm(A*x + B*z - c + u)**2, u <- u + A*x + B*z - c; converges for closed proper convex f, g` |
| 1117 | `02a3cad9` | `Row` | `Proximal gradient (ISTA)` | `x_(k+1) = prox_(t*g)(x_k - t*grad f(x_k)) for min f + g with L-Lipschitz grad f and t <= 1/L; accelerated version (FISTA) has rate O(1/k**2)` |
| 1118 | `51bf2d14` | `Row` | `Douglas-Rachford splitting` | `finds a zero of A + B (maximally monotone) via z <- z + prox_(t*g)(2*prox_(t*f)(z) - z) - prox_(t*f)(z); ADMM is DR applied to the dual` |
| 1119 | `e74de1f5` | `Row` | `Newton-Schulz for the matrix inverse and sign` | `X_(k+1) = X_k*(2*I - A*X_k) converges quadratically to A**(-1) when norm(I - A*X_0) < 1; sign(A): X_(k+1) = X_k*(3*I - X_k**2)/2` |


### Part P08 — INTEGRAL, MATRIX AND DIFFERENTIAL EQUATIONS, BOOLEAN/SAT SOLVING, SYMBOLIC SOLVING ALGORITHMS & ML/ENGINEERING SOLVERS  (leaves 1120..1543)


#### P08.C01 Core Rules  (leaves 1120..1146, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1120 | `4261642b` | `Rule` | `Volterra Integral Equation (Second Kind)` | `y(x) = f(x) + lambda*integral(a..x) K(x, t)*y(t) dt with continuous f, K has a unique continuous solution for every lambda, given by the Neumann series y = sum_(n>=0) lambda**n*(K**n f) (converges for all lambda); resolvent kernel R(x, t; lambda) = sum lambda**(n-1)*K_n(x, t)` |
| 1121 | `5598e536` | `Rule` | `Volterra Equation of the First Kind` | `integral(a..x) K(x, t)*y(t) dt = f(x) with K(x, x) != 0 and f(a) = 0 differentiates to the second-kind equation K(x, x)*y(x) + integral(a..x) (dK/dx)(x, t)*y(t) dt = f'(x)` |
| 1122 | `8225c953` | `Rule` | `Convolution Volterra Equations` | `y(x) = f(x) + lambda*integral(0..x) k(x - t)*y(t) dt has the Laplace-transform solution Y(s) = F(s)/(1 - lambda*K(s)); the renewal equation m = F + m*dF solves the same way` |
| 1123 | `5016e845` | `Rule` | `Abel Integral Equation` | `integral(0..x) y(t)/(x - t)**alpha dt = f(x), 0 < alpha < 1, f(0) = 0, has the unique solution y(x) = (sin(pi*alpha)/pi)*d/dx integral(0..x) f(t)/(x - t)**(1 - alpha) dt; alpha = 1/2: y(x) = (1/pi)*d/dx integral(0..x) f(t)/sqrt(x - t) dt` |
| 1124 | `8d4d9f85` | `Rule` | `Fredholm Integral Equation (Second Kind)` | `y(x) = f(x) + lambda*integral(a..b) K(x, t)*y(t) dt has a unique solution iff 1/lambda is not an eigenvalue of the integral operator (Fredholm alternative); the Neumann series converges for abs(lambda)*norm(K) < 1; for each characteristic value lambda_n the homogeneous equation has a finite-dimensional solution space` |
| 1125 | `6ea8b335` | `Rule` | `Degenerate (Separable) Kernel Method` | `for K(x, t) = sum_(i=1..m) a_i(x)*b_i(t) the equation reduces to the m x m linear system (I - lambda*G)*c = F with G_(ij) = integral(a..b) b_i(t)*a_j(t) dt, F_i = integral(a..b) b_i(t)*f(t) dt, and y(x) = f(x) + lambda*sum c_i*a_i(x)` |
| 1126 | `42adc1f9` | `Rule` | `Fredholm Equation of the First Kind is Ill-Posed` | `integral(a..b) K(x, t)*y(t) dt = f(x) with smooth K has a solution iff the Picard condition sum (u_n^T f/sigma_n)**2 < inf holds; solutions are unstable under perturbations of f; regularize by truncated SVD or Tikhonov (minimize norm(K*y - f)**2 + alpha*norm(y)**2)` |
| 1127 | `d1465ff2` | `Rule` | `Wiener-Hopf Method` | `integral(0..inf) k(x - t)*y(t) dt = f(x) for x > 0 is solved by Fourier transforming, factoring the symbol 1 - K^(w) = G_+(w)*G_-(w) into functions analytic in the upper and lower half-planes (a Riemann-Hilbert problem), and separating terms by Liouville's theorem` |
| 1128 | `793c376b` | `Rule` | `Singular Integral Equations` | `the Cauchy-type equation a*y(x) + (b/(pi*i))*PV integral y(t)/(t - x) dt = f(x) is solved by the Carleman-Muskhelishvili method (Riemann-Hilbert problem); the finite Hilbert transform has an explicit inversion on an interval` |
| 1129 | `be0ef67c` | `Rule` | `Sylvester Equation` | `A*X + X*B = C has a unique solution X iff A and -B have no common eigenvalue, equivalently (I (x) A + B^T (x) I)*vec(X) = vec(C) is nonsingular; the Bartels-Stewart algorithm solves it in O(n**3) via Schur forms` |
| 1130 | `fd879fba` | `Rule` | `Lyapunov and Stein Equations` | `A*X + X*A^T = -Q has the unique solution X = integral(0..inf) e**(A*t)*Q*e**(A^T*t) dt when A is Hurwitz stable (and X is positive definite for Q positive definite); the discrete Stein equation X - A*X*A^T = Q has X = sum_(k>=0) A**k*Q*(A^T)**k when the spectral radius of A is below 1` |
| 1131 | `d4d575e7` | `Rule` | `Algebraic Riccati Equations` | `the continuous equation A^T*X + X*A - X*B*R**(-1)*B^T*X + Q = 0 has a unique stabilizing solution X = U_2*U_1**(-1) from the stable invariant subspace of the Hamiltonian matrix [[A, -B*R**(-1)*B^T], [-Q, -A^T]] (under stabilizability/detectability); the discrete equation is solved via the symplectic pencil` |
| 1132 | `d098502f` | `Rule` | `Quadratic Eigenvalue Problem` | `(lambda**2*M + lambda*C + K)*x = 0 is linearized as the 2n x 2n generalized eigenproblem [[0, I], [-K, -C]]*[x; lambda*x] = lambda*[[I, 0], [0, M]]*[x; lambda*x], solved by the QZ algorithm; matrix polynomial roots (solvents) satisfy X**2 + A_1*X + A_0 = 0 style equations` |
| 1133 | `87a97800` | `Rule` | `Boolean Algebra and Zhegalkin Polynomials` | `every Boolean function is uniquely a polynomial over F_2 in the variables modulo x**2 = x (algebraic normal form); not x = x + 1, x and y = x*y, x or y = x + y + x*y, x implies y = 1 + x + x*y` |
| 1134 | `c07e001a` | `Rule` | `Linear Systems over F_2 (XOR-SAT)` | `A*x = b over F_2 is solved by Gaussian elimination in O(n**3/64) with bit packing; it has 0 or 2**(n - rank(A)) solutions; XOR constraints are polynomial-time solvable (Schaefer's dichotomy: affine, bijunctive, Horn, dual-Horn, 0-valid and 1-valid SAT are in P, all other Boolean constraint languages are NP-complete)` |
| 1135 | `3b9c3244` | `Rule` | `SAT Complexity Landmarks` | `SAT and 3-SAT are NP-complete (Cook-Levin); 2-SAT is solved in linear time by strongly connected components of the implication graph; Horn-SAT is linear by unit propagation; DPLL and CDCL (conflict-driven clause learning) solve industrial instances with millions of variables; random 3-SAT has a satisfiability threshold near clause density 4.267` |
| 1136 | `bf414834` | `Rule` | `Cylindrical Algebraic Decomposition` | `Collins' CAD partitions R**n into cells on which a given family of polynomials has constant signs, giving quantifier elimination over the reals; complexity is doubly exponential in the number of variables (Davenport-Heintz), with lower bounds showing this is inherent for QE` |
| 1137 | `5a0b5950` | `Rule` | `Tarski-Seidenberg Theorem` | `the projection of a semialgebraic set is semialgebraic, hence every first-order formula over the ordered field of reals is equivalent to a quantifier-free formula (real closed field theory is decidable); the existential theory of the reals is in PSPACE (Canny) and solvable in (s*d)**O(n) time (Basu-Pollack-Roy)` |
| 1138 | `e573aadb` | `Rule` | `Risch Algorithm` | `decides whether an elementary function has an elementary antiderivative and computes it (structure theorem: Liouville's theorem and Risch's differential equation); implemented as a decision procedure for indefinite integration; Hermite reduction and the Rothstein-Trager/Lazard-Rioboo-Trager step handle rational functions` |
| 1139 | `683d5ddf` | `Rule` | `Solvability by Radicals as a Decision Problem` | `given f in Q[x], deciding whether the equation f = 0 is solvable by radicals is possible in polynomial time (Landau-Miller 1985) by testing whether the Galois group is solvable; actual radical expressions can be constructed by Galois-theoretic resolvents` |
| 1140 | `ba5ae8fa` | `Rule` | `Kovacic's Algorithm` | `decides whether a second-order homogeneous linear ODE y'' + p*y' + q*y = 0 with rational coefficients has Liouvillian solutions and finds them; Petkovsek's Hyper finds hypergeometric-term solutions of linear recurrences` |
| 1141 | `081dee4f` | `Rule` | `Implicit Layers and Deep Equilibrium Models` | `an implicit layer defines its output z* as the solution of z = f_theta(z, x); the forward pass uses a root finder (fixed-point iteration, Anderson acceleration, Broyden's method on g(z) = z - f(z)); the backward pass solves a linear system with the Jacobian: dz*/dtheta = (I - df/dz)**(-1)*(df/dtheta), so dL/dtheta = (dL/dz*)*(I - df/dz)**(-1)*df/dtheta without storing the forward iterations` |
| 1142 | `e6e14624` | `Rule` | `Well-Posedness of Implicit Layers` | `the equation z = f(z, x) has a unique solution and the fixed-point iteration converges if f is a contraction in z (Lipschitz constant < 1); monotone operator DEQs (Winston-Kolter) guarantee uniqueness when I - df/dz is positive definite in the symmetric part` |
| 1143 | `c53cc2b1` | `Rule` | `Implicit Time Stepping` | `backward Euler y_(n+1) = y_n + h*f(t_(n+1), y_(n+1)) requires solving G(y) = y - y_n - h*f(t_(n+1), y) = 0 by Newton: (I - h*J_f)*d = -G, then y <- y + d; BDF, Radau and SDIRK methods have the same structure; Newton-Krylov is used when J_f is large and sparse` |
| 1144 | `8f996e3b` | `Rule` | `Shooting Method for Boundary Value Problems` | `solve y'' = f(x, y, y'), y(a) = alpha, y(b) = beta by finding the initial slope s with F(s) = y(b; s) - beta = 0 (a scalar root-finding problem solved by secant or Newton with variational equations); multiple shooting improves stability` |
| 1145 | `019035d9` | `Rule` | `Self-Consistent Field Iteration` | `Hartree-Fock and Kohn-Sham equations F(P)*C = S*C*eps with P built from C are fixed-point problems P = G(P), accelerated by DIIS/Pulay mixing (Anderson acceleration) and solved with Newton or trust-region methods for robustness` |
| 1146 | `a9babeed` | `Rule` | `Monotone Calibration by Bisection` | `when a model output m(theta) is strictly monotone in a scalar parameter (implied volatility from an option price, internal rate of return from cash flows, yield to maturity), solve m(theta) = target by bisection or Brent on a bracket, using Newton only inside the bracket (safeguarded); the implied volatility function has vega > 0 so the root is unique` |


#### P08.C02 Integral Equations Table  (leaves 1147..1169, 23 leaves)

| ord | key | kind | expression | solution |
|---:|:---|:---|:---|:---|
| | | | **Volterra and Abel equations** | |
| 1147 | `8513e807` | `Row` | `y(x) = 1 + integral(0..x) y(t) dt` | `y(x) = e**x (differentiate: y' = y, y(0) = 1); Neumann series 1 + x + x**2/2 + ...` |
| 1148 | `437be564` | `Row` | `y(x) = x + integral(0..x) (x - t)*y(t) dt` | `y'' = y, y(0) = 0, y'(0) = 1, so y(x) = sinh(x)` |
| 1149 | `c9e59016` | `Row` | `y(x) = f(x) + lambda*integral(0..x) y(t) dt` | `y(x) = f(x) + lambda*integral(0..x) e**(lambda*(x - t))*f(t) dt (resolvent kernel e**(lambda*(x - t)))` |
| 1150 | `fdbdbc48` | `Row` | `y(x) = f(x) + integral(0..x) k(x - t)*y(t) dt` | `Y(s) = F(s)/(1 - K(s)); y = f + r*f with the resolvent r = L**(-1)(K/(1 - K))` |
| 1151 | `ff1c9556` | `Row` | `y(x) = cos(x) - integral(0..x) sin(x - t)*y(t) dt` | `Laplace: Y = s/(s**2 + 1) - Y/(s**2 + 1), so Y = s/(s**2 + 2), y(x) = cos(sqrt(2)*x)` |
| 1152 | `9f20ef2b` | `Row` | `Volterra of the first kind integral(0..x) e**(x - t)*y(t) dt = x` | `differentiate: y(x) + integral(0..x) e**(x - t)*y(t) dt = 1, so y(x) + x = 1, y(x) = 1 - x` |
| 1153 | `69811975` | `Row` | `Abel equation with alpha = 1/2 integral(0..x) y(t)/sqrt(x - t) dt = x` | `y(x) = (2/pi)*sqrt(x) (since integral(0..x) sqrt(t)/sqrt(x - t) dt = x*B(3/2, 1/2) = pi*x/2)` |
| 1154 | `71e002a5` | `Row` | `Abel equation general power integral(0..x) y(t)/(x - t)**alpha dt = x**beta` | `y(x) = Gamma(beta + 1)/(Gamma(beta + alpha)*Gamma(1 - alpha))*x**(beta + alpha - 1) (trial y = C*t**gamma and the Beta integral); alpha = 1/2, beta = 1 gives (2/pi)*sqrt(x)` |
| 1155 | `b23c036e` | `Row` | `Riemann-Liouville fractional integral` | `I**alpha f(x) = (1/Gamma(alpha))*integral(0..x) (x - t)**(alpha - 1)*f(t) dt, with the semigroup law I**alpha*I**beta = I**(alpha + beta) and I**alpha x**beta = Gamma(beta + 1)/Gamma(beta + alpha + 1)*x**(beta + alpha); the Abel equation reads Gamma(1 - alpha)*I**(1 - alpha) y = f` |
| 1156 | `55a18f7d` | `Row` | `Renewal equation m(t) = F(t) + integral(0..t) m(t - s) dF(s)` | `Laplace-Stieltjes: M(s) = F(s)/(1 - f(s)); for exponential interarrival times with rate r, m(t) = r*t` |
| | | | **Fredholm equations and kernels** | |
| 1157 | `f29a1b9a` | `Row` | `y(x) = x + lambda*integral(0..1) x*t*y(t) dt` | `separable kernel x*t: y(x) = 3*x/(3 - lambda) for lambda != 3 (lambda = 3 is the characteristic value; then the equation is solvable only when the right side is orthogonal to t, which fails for f = x)` |
| 1158 | `33aa5c1d` | `Row` | `Kernel min(x, t) on [0, 1]` | `y(x) = lambda*integral(0..1) min(x, t)*y(t) dt is equivalent to -y'' = lambda*y with y(0) = 0, y'(1) = 0; characteristic values lambda_n = ((n - 1/2)*pi)**2, eigenfunctions sin((n - 1/2)*pi*x)` |
| 1159 | `c167a2c9` | `Row` | `Green's function reformulation` | `the boundary value problem -(p*y')' + q*y = f with homogeneous boundary conditions is y(x) = integral G(x, t)*f(t) dt with a symmetric Green's kernel G; eigenproblems become Fredholm eigenproblems with real characteristic values` |
| 1160 | `99b8587c` | `Row` | `Resolvent kernel for a separable kernel` | `R(x, t; lambda) = sum a_i(x)*(I - lambda*G)**(-1)_(ij)*b_j(t) (exists for lambda not a characteristic value)` |
| 1161 | `2e8e734d` | `Row` | `Fredholm alternative` | `either (I - lambda*K)*y = f has a unique solution for every f, or (I - lambda*K)*y = 0 has nontrivial solutions and (I - lambda*K)*y = f is solvable iff f is orthogonal to the nullspace of the adjoint` |
| 1162 | `d6d2a6f0` | `Row` | `Hilbert-Schmidt theorem` | `for symmetric square-integrable K, every function of the form integral K(x, t)*g(t) dt expands in the eigenfunctions of K, and the characteristic values are real with finite multiplicity` |
| 1163 | `03e06755` | `Row` | `Fredholm determinant` | `D(lambda) = exp(-sum_(n>=1) lambda**n*tr(K**n)/n) is entire in lambda for trace-class K and its zeros are the characteristic values; resolvent = Fredholm minor/determinant` |
| 1164 | `1825dbf6` | `Row` | `Nystrom method` | `discretize the integral by a quadrature rule with nodes t_j and weights w_j: y_i = f(x_i) + lambda*sum_j w_j*K(x_i, t_j)*y_j, an n x n linear system; convergence is as fast as the quadrature (spectral for smooth K on Gauss-Legendre)` |
| 1165 | `85370602` | `Row` | `Galerkin and collocation methods` | `expand y in a basis and impose orthogonality (Galerkin) or equality at points (collocation) to turn integral equations into linear systems` |
| 1166 | `4434991c` | `Row` | `Picard iteration for nonlinear Volterra equations` | `y_(n+1)(x) = f(x) + integral(a..x) K(x, t, y_n(t)) dt converges for Lipschitz K on short enough intervals (globally for Volterra, with factorial convergence)` |
| 1167 | `2fcd0e5d` | `Row` | `Hammerstein equation y(x) = f(x) + integral K(x, t)*g(t, y(t)) dt` | `solved by fixed-point (Banach) iteration when the Lipschitz constant of g times norm(K) is below 1, or by Newton and Nystrom discretization` |
| 1168 | `f2ece79a` | `Row` | `Lippmann-Schwinger equation psi = phi + G_0*V*psi` | `a Fredholm equation of the second kind for scattering; solved by Born series psi = sum (G_0*V)**n*phi when norm(G_0*V) < 1` |
| 1169 | `adf30daa` | `Row` | `Integral equation for the heat kernel` | `u(x, t) = integral G(x - y, t)*u_0(y) dy with G(x, t) = e**(-x**2/(4*k*t))/sqrt(4*pi*k*t) (convolution solution of u_t = k*u_xx)` |


#### P08.C03 Matrix, Boolean & Differential Equation Table  (leaves 1170..1226, 57 leaves)

| ord | key | kind | expression | solution and condition |
|---:|:---|:---|:---|:---|
| | | | **Matrix equations** | |
| 1170 | `07fa9fe1` | `Row` | `A*X = B` | `X = A**(-1)*B for invertible A; in general X = A^+*B + (I - A^+*A)*W when consistent (A*A^+*B = B)` |
| 1171 | `51294092` | `Row` | `A*X*B = C` | `X = A**(-1)*C*B**(-1) for invertible A, B; general solution A^+*C*B^+ + W - A^+*A*W*B*B^+ when consistent` |
| 1172 | `40e446bb` | `Row` | `A*X + X*B = C (Sylvester)` | `unique iff spec(A) and spec(-B) are disjoint; vec(X) = (I (x) A + B^T (x) I)**(-1)*vec(C); Bartels-Stewart O(n**3)` |
| 1173 | `d5304143` | `Row` | `A*X - X*A = B (commutator equation)` | `solvable only if tr(B) = 0 (take the trace); for diagonalizable A solvable iff B has zero diagonal in an eigenbasis of A` |
| 1174 | `4356dc10` | `Row` | `A*X + X*A^T = -Q (Lyapunov)` | `X = integral(0..inf) e**(A*t)*Q*e**(A^T*t) dt for stable A; X symmetric positive definite iff Q is (Lyapunov stability theorem)` |
| 1175 | `d34bb551` | `Row` | `Stein equation X - A*X*A^T = Q` | `X = sum_(k>=0) A**k*Q*(A^T)**k for spectral radius of A below 1` |
| 1176 | `40af638f` | `Row` | `Continuous algebraic Riccati equation A^T*X + X*A - X*B*R**(-1)*B^T*X + Q = 0` | `stabilizing solution X = U_2*U_1**(-1) from the stable invariant subspace [U_1; U_2] of the Hamiltonian [[A, -B*R**(-1)*B^T], [-Q, -A^T]]; gives the LQR gain K = R**(-1)*B^T*X` |
| 1177 | `f9a0015b` | `Row` | `Scalar Riccati a*x**2 + 2*b*x + c = 0` | `the 1 x 1 case of the algebraic Riccati equation is a quadratic with roots (-b +- sqrt(b**2 - a*c))/a` |
| 1178 | `e2c05b99` | `Row` | `Discrete algebraic Riccati equation` | `X = A^T*X*A - A^T*X*B*(R + B^T*X*B)**(-1)*B^T*X*A + Q, solved by the symplectic eigenproblem or the doubling algorithm (SDA); gives the discrete LQR gain` |
| 1179 | `9ac7d393` | `Row` | `Matrix square root X**2 = A` | `principal root exists iff A has no eigenvalues on the closed negative real axis (except semisimple zero); Newton/Denman-Beavers iteration X_(k+1) = (X_k + A*X_k**(-1))/2 converges quadratically to it` |
| 1180 | `b64f33b1` | `Row` | `Matrix sign function` | `sign(A) = A*(A**2)**(-1/2); Newton iteration X_(k+1) = (X_k + X_k**(-1))/2 converges quadratically; used to solve Sylvester, Lyapunov and Riccati equations and for spectral projectors (I + sign(A))/2` |
| 1181 | `bc3cd5e2` | `Row` | `Matrix exponential equation e**X = A` | `X = log(A) (principal) for A with no eigenvalues on the closed negative axis; inverse scaling and squaring computes it; for X skew-symmetric, e**X is orthogonal` |
| 1182 | `2d5ab4c6` | `Row` | `Cayley transform` | `Q = (I - S)*(I + S)**(-1) is orthogonal for every skew-symmetric S (I + S is always invertible)` |
| 1183 | `9b01644f` | `Row` | `Orthogonal Procrustes problem` | `min over orthogonal Omega of norm(A*Omega - B)_F is attained at Omega = U*V^T where B^T*A = U*S*V^T is the SVD` |
| 1184 | `dac26c27` | `Row` | `Polar decomposition equation A = Q*P` | `P = (A^T*A)**(1/2), Q = A*P**(-1) orthogonal; Q = U*V^T from the SVD A = U*S*V^T` |
| 1185 | `b082a54f` | `Row` | `Generalized eigenproblem A*x = lambda*B*x` | `roots of det(A - lambda*B) = 0; QZ algorithm; reduces to a standard problem B**(-1)*A when B is invertible; symmetric-definite case via Cholesky of B` |
| 1186 | `b2a70f90` | `Row` | `Quadratic eigenvalue problem (lambda**2*M + lambda*C + K)*x = 0` | `2n eigenvalues via the companion linearization; with M, C, K symmetric and M positive definite the eigenvalues come in complex-conjugate pairs` |
| 1187 | `7a0ae904` | `Row` | `Nonlinear matrix equation X + A^T*X**(-1)*A = Q` | `has a unique positive definite solution for Q > 0 under mild conditions on A; solved by the fixed-point iteration X_(k+1) = Q - A^T*X_k**(-1)*A` |
| 1188 | `f15b216e` | `Row` | `Matrix polynomial equation X**2 + A_1*X + A_0 = 0 (quadratic matrix equation)` | `solvents correspond to invariant subspaces of the block companion pencil; the dominant solvent is found by Newton or Bernoulli iteration; QBD Markov chains use the minimal nonnegative solution` |
| 1189 | `73913316` | `Row` | `Linear matrix inequalities` | `find X >= 0 with A*X + X*A^T < 0 (Lyapunov LMI) or S = [[A, B], [B^T, C]] >= 0; solved by semidefinite programming (interior point), Schur complement turns C - B^T*A**(-1)*B >= 0 into a linear condition` |
| 1190 | `5a4bb95c` | `Row` | `Idempotent and involutory matrices` | `P**2 = P: eigenvalues 0, 1, rank(P) = tr(P); Q**2 = I: eigenvalues +-1; the reflection I - 2*u*u^T (norm(u) = 1) is orthogonal and involutory` |
| 1191 | `0c2d2420` | `Row` | `Nilpotent and unipotent equations` | `N**k = 0 implies (I - N)**(-1) = I + N + ... + N**(k-1); log(I + N) = N - N**2/2 + ... terminates` |
| 1192 | `64a41546` | `Row` | `Normal equations in matrix form for multivariate regression` | `minimize norm(X*B - Y)_F**2: B = (X^T*X)**(-1)*X^T*Y; ridge B = (X^T*X + lambda*I)**(-1)*X^T*Y; kernel ridge A = (K + lambda*I)**(-1)*Y` |
| | | | **Boolean algebra, XOR systems and SAT-style solving** | |
| 1193 | `a64ee3fd` | `Row` | `De Morgan's laws` | `not(a and b) = (not a) or (not b); not(a or b) = (not a) and (not b); distributivity a and (b or c) = (a and b) or (a and c), a or (b and c) = (a or b) and (a or c)` |
| 1194 | `faa75ab0` | `Row` | `Absorption and consensus` | `a or (a and b) = a; a and (a or b) = a; (a and b) or (not a and c) or (b and c) = (a and b) or (not a and c)` |
| 1195 | `e0f062ca` | `Row` | `Zhegalkin form of or` | `x or y = x + y + x*y over F_2` |
| 1196 | `8e1cf196` | `Row` | `Zhegalkin form of implication` | `x implies y = 1 + x + x*y over F_2` |
| 1197 | `01075fc1` | `Row` | `Zhegalkin form of the majority function` | `maj(x, y, z) = x*y + y*z + z*x over F_2` |
| 1198 | `1963c0b7` | `Row` | `Clauses as polynomial equations over F_2` | `(a or b) = 0 means (1 + a)*(1 + b) = 0 for the negation; the clause (a or not b or c) is satisfied iff (1 + a)*b*(1 + c) = 0 is false, i.e. 1 + (1 + a)*b*(1 + c) = 1; a Boolean SAT instance is a system of polynomial equations over F_2 with x_i**2 + x_i = 0` |
| 1199 | `055b7ffa` | `Row` | `Field equations` | `over F_2 the ideal <x**2 + x> forces x in {0, 1}; adding the field equations to a polynomial system turns Groebner/Nullstellensatz solving into Boolean satisfiability` |
| 1200 | `e7da88e8` | `Row` | `XOR system example x + y = 1, y + z = 0, x + z = 1 over F_2` | `rank 2 (the third equation is the sum of the first two plus 0 = 0), so 2**(3 - 2) = 2 solutions: (1, 0, 0) and (0, 1, 1)` |
| 1201 | `48eea3d8` | `Row` | `Inconsistent XOR system x + y = 1, y + z = 1, x + z = 1 over F_2` | `summing all three gives 0 = 1: no solution (rank of A is 2 but rank of [A \| b] is 3)` |
| 1202 | `7009504d` | `Row` | `XOR-SAT with Gaussian elimination` | `eliminate over F_2 with bit rows; parity constraints with n variables in O(n**3/64); counting solutions 2**(n - rank) if consistent` |
| 1203 | `84b9b95d` | `Row` | `Cryptanalysis by linearization (XL algorithm)` | `multiply quadratic equations by monomials to obtain more linear equations than monomials, then solve linearly over F_2; Groebner bases (F4/F5) solve the multivariate quadratic problem when the system is overdetermined` |
| 1204 | `3e01e256` | `Row` | `Boolean Groebner basis example over F_2` | `the system x*y = 1, x + y = 0 gives (with x = y) x**2 = 1 so x = 1: solution x = y = 1` |
| 1205 | `0bac6a9c` | `Row` | `SAT as an integer or pseudo-Boolean program` | `clause (l_1 or ... or l_k) becomes sum of literals >= 1 with literal x or 1 - x; LP relaxations and cutting planes give bounds` |
| 1206 | `c5ccc5e4` | `Row` | `Resolution and DPLL` | `resolving (A or x) and (B or not x) gives (A or B); DPLL branches on a variable with unit propagation and pure-literal elimination; CDCL adds clause learning from conflicts` |
| 1207 | `0911ac48` | `Row` | `2-SAT by implication graph` | `clause (a or b) gives edges not a -> b and not b -> a; satisfiable iff no variable lies in the same strongly connected component as its negation; linear time (Aspvall-Plass-Tarjan)` |
| 1208 | `fca95584` | `Row` | `Horn-SAT by unit propagation` | `start with all variables false, repeatedly set forced variables true; unsatisfiable iff a clause with only negative literals is violated; linear time` |
| 1209 | `1aecd706` | `Row` | `Counting solutions (#SAT) and Boolean quantifiers` | `#SAT is #P-complete; QBF (quantified Boolean formulas) is PSPACE-complete` |
| | | | **ODE and PDE solving pointers** | |
| 1210 | `4937b5ed` | `Row` | `First-order linear ODE y' + p(x)*y = q(x)` | `y = e**(-P(x))*(integral q(x)*e**(P(x)) dx + C) with P = integral p dx` |
| 1211 | `0a5ff6e3` | `Row` | `Separable ODE y' = f(x)*g(y)` | `integral dy/g(y) = integral f(x) dx + C (plus constant solutions g(y) = 0)` |
| 1212 | `85979820` | `Row` | `Bernoulli ODE y' + p*y = q*y**n` | `u = y**(1 - n) gives the linear equation u' + (1 - n)*p*u = (1 - n)*q` |
| 1213 | `1ebf59c6` | `Row` | `Riccati ODE y' = q_0 + q_1*y + q_2*y**2` | `substitution y = -u'/(q_2*u) gives the linear second-order equation q_2*u'' - (q_2' + q_1*q_2)*u' + q_2**2*q_0*u = 0; with one known solution y_1 the substitution y = y_1 + 1/v gives a linear first-order equation` |
| 1214 | `e0d43d58` | `Row` | `Exact equation M*dx + N*dy = 0` | `solvable by a potential F with F_x = M, F_y = N iff M_y = N_x; integrating factor mu(x) = exp(integral (M_y - N_x)/N dx) when that expression depends only on x` |
| 1215 | `cc641384` | `Row` | `Constant-coefficient linear ODE a_n*y**(n) + ... + a_0*y = 0` | `solutions e**(r*x) for characteristic roots r (with x**k*e**(r*x), k < multiplicity, for repeated roots); complex roots a +- i*b give e**(a*x)*cos(b*x), e**(a*x)*sin(b*x)` |
| 1216 | `b2055e4e` | `Row` | `Euler-Cauchy equation x**2*y'' + a*x*y' + b*y = 0` | `y = x**r with the indicial equation r*(r - 1) + a*r + b = 0; repeated root gives x**r*ln(x); complex roots a +- i*b give x**a*cos(b*ln x), x**a*sin(b*ln x)` |
| 1217 | `802798da` | `Row` | `Variation of parameters y'' + p*y' + q*y = g` | `y_p = -y_1*integral(y_2*g/W) dx + y_2*integral(y_1*g/W) dx with Wronskian W = y_1*y_2' - y_1'*y_2` |
| 1218 | `28d4f7b3` | `Row` | `Undetermined coefficients` | `for forcing g = P(x)*e**(a*x)*cos(b*x) (or sin) try x**s*Q(x)*e**(a*x)*(cos, sin) with s the multiplicity of a + i*b as a characteristic root` |
| 1219 | `275c8927` | `Row` | `Laplace-transform method for ODEs` | `transform, solve the algebraic equation Y(s) = (initial-condition polynomial + G(s))/P(s), invert with partial fractions (see the Laplace and partial-fraction catalogs)` |
| 1220 | `f9ba1313` | `Row` | `Series solution at an ordinary point` | `y = sum a_n*(x - x_0)**n gives a recurrence for a_n from the ODE; at a regular singular point use Frobenius y = x**r*sum a_n*x**n with indicial equation` |
| 1221 | `e4698f29` | `Row` | `Systems of linear ODEs y' = A*y` | `y(t) = e**(A*t)*y(0) = sum c_i*e**(lambda_i*t)*v_i for diagonalizable A; Jordan blocks add polynomial factors` |
| 1222 | `75d9d656` | `Row` | `Wave equation (d'Alembert) u_tt = c**2*u_xx` | `u(x, t) = f(x - c*t) + g(x + c*t); with initial data u(x, 0) = phi, u_t(x, 0) = psi: u = (phi(x - c*t) + phi(x + c*t))/2 + (1/(2*c))*integral(x - c*t..x + c*t) psi` |
| 1223 | `1c17021f` | `Row` | `Heat equation u_t = k*u_xx on the line` | `u(x, t) = integral e**(-(x - y)**2/(4*k*t))/sqrt(4*pi*k*t)*u_0(y) dy; on [0, L] with Dirichlet data u = sum b_n*e**(-k*(n*pi/L)**2*t)*sin(n*pi*x/L)` |
| 1224 | `0b65dcf3` | `Row` | `Laplace/Poisson equation` | `Delta u = f solved by Green's function G (u = G * f), separation of variables in rectangles/discs, or FFT/multigrid/CG numerically` |
| 1225 | `de5e0e06` | `Row` | `Method of characteristics for first-order PDEs F(x, y, u, p, q) = 0` | `solve the characteristic ODEs dx/ds = F_p, dy/ds = F_q, du/ds = p*F_p + q*F_q, dp/ds = -F_x - p*F_u, dq/ds = -F_y - q*F_u` |
| 1226 | `d230aae8` | `Row` | `Method of lines` | `discretize space, giving an ODE system y' = F(y); stiff problems use implicit solvers where each step solves a nonlinear equation by Newton-Krylov` |


#### P08.C04 Symbolic Solving Algorithms and ML/Engineering Solvers Table  (leaves 1227..1270, 44 leaves)

| ord | key | kind | expression | method, guarantee or complexity |
|---:|:---|:---|:---|:---|
| | | | **Symbolic and decision procedures** | |
| 1227 | `cb31fb4b` | `Row` | `Real root isolation for integer polynomials` | `Descartes/Vincent-Collins-Akritas bisection or continued-fraction methods and Sturm sequences isolate all real roots; near-optimal bit complexity O~(n**3 + n**2*tau) for degree n and coefficient bitsize tau (Sagraloff-Mehlhorn)` |
| 1228 | `1ef06aa8` | `Row` | `Quantifier elimination example` | `exists x: a*x**2 + b*x + c = 0 is equivalent to the quantifier-free formula b**2 - 4*a*c >= 0 (for a != 0) or (a = 0 and (b != 0 or c = 0)) over R` |
| 1229 | `3e022137` | `Row` | `CAD for projection` | `project polynomials by discriminants, resultants and leading coefficients (Collins-McCallum-Brown projection), lift cell by cell; the number of cells grows doubly exponentially in the number of variables` |
| 1230 | `6fe25e4c` | `Row` | `Grigoriev's bound for the existential theory` | `deciding exists x in R**n with s polynomials of degree at most d satisfying sign conditions takes (s*d)**O(n) time (Basu-Pollack-Roy), compared with doubly exponential for CAD` |
| 1231 | `7265306e` | `Row` | `Real closed field facts` | `Tarski: the first-order theory of (R, +, *, <, 0, 1) is decidable and admits quantifier elimination; the theory of (Z, +, *) is undecidable (Goedel), of (Z, +, <) decidable (Presburger)` |
| 1232 | `d86c503a` | `Row` | `Risch decision example` | `integral e**(x**2) dx and integral sin(x)/x dx are not elementary (Liouville/Risch), while integral x*e**(x**2) dx = e**(x**2)/2 is` |
| 1233 | `3c2b231d` | `Row` | `Solvable-by-radicals decision example` | `x**5 - 4*x + 2 has Galois group S_5: not solvable; x**5 - 2 has Galois group F_20: solvable; x**4 - 4*x**3 + ... classification via the resolvent cubic` |
| 1234 | `2dac12e4` | `Row` | `Computing Galois groups` | `Stauduhar's method with resolvents, Dedekind's theorem on factorization patterns mod primes (cycle types), and p-adic/numerical root methods; degrees in the dozens are handled in practice` |
| 1235 | `1b0d9dd5` | `Row` | `Integer linear programming` | `integer programming is NP-complete; Lenstra's algorithm is polynomial for fixed dimension; lattice methods (LLL, Hermite/Smith normal forms) solve integer linear systems` |
| 1236 | `ea3a632f` | `Row` | `Wu's characteristic set method` | `transforms a polynomial system into triangular form (Ritt-Wu), used for automatic geometry theorem proving; complements Groebner bases` |
| 1237 | `6e9dbeca` | `Row` | `Hilbert's tenth problem over other rings` | `undecidable over Z (and over the rings of integers of many number fields), decidable over C and R, open over Q` |
| 1238 | `72334c74` | `Row` | `Decision for linear ODEs/recurrences` | `Kovacic (Liouvillian solutions of second-order ODEs), Petkovsek (hypergeometric solutions of recurrences), Abramov (rational solutions), Zeilberger (creative telescoping for definite sums)` |
| 1239 | `bd253441` | `Row` | `Polynomial identity proving by Groebner bases` | `f vanishes on V(I) iff 1 is in the ideal <I, 1 - t*f> (Rabinowitsch), decided by a Groebner basis computation` |
| | | | **Machine-learning and engineering solvers** | |
| 1240 | `429c2cf2` | `Row` | `Deep equilibrium model forward pass` | `find z* with z* = f_theta(z*, x) by Anderson-accelerated fixed-point iteration or Broyden's method on g(z) = z - f_theta(z, x); stop when the relative residual norm(g)/norm(z) is below tolerance` |
| 1241 | `f88da605` | `Row` | `Deep equilibrium backward pass` | `u^T = (dL/dz*)*(I - df/dz)**(-1) solved by a second fixed-point/Krylov iteration u = u*(df/dz) + dL/dz* using vector-Jacobian products; then dL/dtheta = u*(df/dtheta)` |
| 1242 | `68899ef0` | `Row` | `Implicit function theorem for implicit layers` | `if G(z, theta) = 0 defines z*(theta) and dG/dz is invertible then dz*/dtheta = -(dG/dz)**(-1)*(dG/dtheta); applies to optimization layers (differentiating KKT conditions) and ODE-solver layers` |
| 1243 | `690f3485` | `Row` | `Optimization layers (OptNet)` | `differentiate the solution of a QP by solving the linear KKT system with the right-hand side perturbations; cost one factorization shared between forward and backward` |
| 1244 | `38c5849f` | `Row` | `Neural ODE adjoint` | `the adjoint state a(t) = dL/dz(t) solves a' = -a^T*df/dz backward in time, so gradients need constant memory in depth at the cost of a second ODE solve` |
| 1245 | `f8b8acd4` | `Row` | `Newton's method for implicit time stepping` | `per step solve (I - h*J_f)*d = -(y - y_n - h*f(y)); reuse the Jacobian (simplified Newton) or use matrix-free Newton-Krylov with preconditioning` |
| 1246 | `1b1594d4` | `Row` | `Newton-Krylov in physics solvers` | `inexact Newton with GMRES and Jacobian-free products; typical tolerances eta_k = 0.1 (Eisenstat-Walker forcing) giving superlinear convergence` |
| 1247 | `08e184c8` | `Row` | `Implied volatility by Newton with safeguard` | `Newton with vega: sigma_(k+1) = sigma_k - (C(sigma_k) - C_mkt)/vega(sigma_k), clamped to a bracket; fallback to bisection/Brent when vega is tiny; initial guess sigma ~ sqrt(2*pi/T)*C/S (Brenner-Subrahmanyam for at-the-money options)` |
| 1248 | `72fbdee1` | `Row` | `Internal rate of return` | `NPV(r) = sum CF_t/(1 + r)**t = 0 is a polynomial in 1/(1 + r); by Descartes' rule it has a unique positive root when the cash flows change sign once; solved by bracketing and Brent/Newton` |
| 1249 | `1a8f0c51` | `Row` | `Yield to maturity of a bond` | `price = sum c/(1 + y)**t + F/(1 + y)**T is strictly decreasing in y, so the root is unique; Newton from the coupon-rate guess converges in a few steps` |
| 1250 | `359ae07a` | `Row` | `Kepler's equation` | `M = E - e*sin(E) is strictly monotone in E for 0 <= e < 1; solve by Newton from E_0 = M + e*sin(M) (or by a series in e, or Halley)` |
| 1251 | `47456eda` | `Row` | `Diode circuit and Lambert W` | `the series diode-resistor circuit I = I_s*(e**(V_d/V_T) - 1) with V_s = V_d + I*R has the closed form via the Lambert W function: V_d = V_s + I_s*R - V_T*W((I_s*R/V_T)*e**((V_s + I_s*R)/V_T))` |
| 1252 | `24a45b4c` | `Row` | `Power-flow equations` | `nonlinear balance equations P_i = sum V_i*V_j*(G_ij*cos(theta_ij) + B_ij*sin(theta_ij)) solved by Newton-Raphson (or fast decoupled) with sparse LU` |
| 1253 | `686cde63` | `Row` | `Self-consistent field (Hartree-Fock/DFT)` | `fixed-point iteration on the density matrix with DIIS (Pulay) acceleration, equivalent to Anderson acceleration; Newton and trust-region (second-order SCF) for hard cases` |
| 1254 | `72c576fa` | `Row` | `Kernel ridge regression` | `alpha = (K + lambda*I)**(-1)*y by Cholesky or conjugate gradient; prediction f(x) = k(x)^T*alpha` |
| 1255 | `d11e5b2b` | `Row` | `Logistic regression by Newton/IRLS` | `w <- w - (X^T*W*X + lambda*I)**(-1)*(X^T*(p - y) + lambda*w) with W = diag(p*(1 - p)), the iteratively reweighted least squares step; converges quadratically for regularized problems` |
| 1256 | `c22ed484` | `Row` | `Gaussian process posterior` | `mean m = K_*^T*(K + sigma**2*I)**(-1)*y and covariance K_** - K_*^T*(K + sigma**2*I)**(-1)*K_* via a Cholesky factorization of K + sigma**2*I` |
| 1257 | `976f007f` | `Row` | `PageRank as a linear system` | `x = alpha*P*x + (1 - alpha)*v, i.e. (I - alpha*P)*x = (1 - alpha)*v, solved by power iteration with contraction rate alpha, or by Gauss-Seidel/Krylov` |
| 1258 | `02a35258` | `Row` | `Stationary distribution of a Markov chain` | `pi*P = pi with sum pi_i = 1: solve (P^T - I)*pi = 0 augmented with the normalization row, or use the fundamental matrix Z = (I - P + 1*pi)**(-1); convergence rate of power iteration is the second eigenvalue modulus` |
| 1259 | `bd589a48` | `Row` | `Bellman fixed point` | `V = T(V) with (T V)(s) = max_a (r(s, a) + gamma*sum_s' P(s'\|s, a)*V(s')) is a gamma-contraction in the sup norm: value iteration converges geometrically, policy iteration is Newton's method on the Bellman equation` |
| 1260 | `0a5ce9cd` | `Row` | `Temperature calibration of a softmax` | `find T with entropy(softmax(z/T)) = H* (monotone in T): bisection or Newton on log T; the same pattern calibrates a temperature to match a target probability` |
| 1261 | `ed9e993b` | `Row` | `Sinkhorn fixed point` | `u = a/(K*v), v = b/(K^T*u) converge linearly (Hilbert-metric contraction) to the scaling vectors of entropic optimal transport` |
| 1262 | `ce11baaf` | `Row` | `Expectation-maximization as a fixed-point iteration` | `theta_(k+1) = M(theta_k) with M the EM map; converges linearly with rate given by the fraction of missing information; accelerated by Aitken or SQUAREM` |
| 1263 | `6924696e` | `Row` | `Kalman filter steady state` | `the stationary covariance P solves the discrete algebraic Riccati equation P = A*P*A^T - A*P*C^T*(C*P*C^T + R)**(-1)*C*P*A^T + Q` |
| 1264 | `ac86f8c7` | `Row` | `Bisection for monotone calibration` | `if m(theta) is monotone and continuous the root of m(theta) = target is found to tolerance eps in ceil(log2((theta_hi - theta_lo)/eps)) evaluations, independent of smoothness; combine with Newton for speed` |
| 1265 | `cda5f56d` | `Row` | `Poisson equation by FFT` | `for periodic boundary conditions, Delta u = f becomes -k**2*u^(k) = f^(k), solved by one FFT, a division, and an inverse FFT in O(n log n)` |
| 1266 | `542e3345` | `Row` | `Multigrid for A*x = b` | `smoothing (Gauss-Seidel/Jacobi) plus coarse-grid correction: V-cycle reduces the error by a constant factor per cycle independent of the mesh size, total cost O(n)` |
| 1267 | `126b31e7` | `Row` | `Solving normal equations by Cholesky versus QR` | `Cholesky of A^T*A costs n**3/3 + m*n**2 flops but squares the condition number; Householder QR costs 2*m*n**2 - 2*n**3/3 and is backward stable; SVD is the most robust` |
| 1268 | `d3b82b8e` | `Row` | `Regularized least squares via augmentation` | `min norm(A*x - b)**2 + lambda*norm(x)**2 equals the least-squares problem with the stacked matrix [A; sqrt(lambda)*I] and right-hand side [b; 0]` |
| 1269 | `da027026` | `Row` | `Proximal and ADMM subproblem solutions` | `each ADMM step is a linear solve (quadratic term), a proximal map (soft-threshold, projection, SVT), and a dual update; factor A^T*A + rho*I once and reuse the Cholesky factor` |
| | | | **Rules** | |
| 1270 | `da2787ef` | `Rule` | `==== FALLBACK AND APPROXIMATION METHODS` | `SOLVE ====` |


#### P08.C05 Fallback Diagnosis - Which Solver Fills Which Gap (spot-checked in pure Python)  (leaves 1271..1294, 24 leaves)

| ord | key | kind | expression | fallback |
|---:|:---|:---|:---|:---|
| | | | **Classify the equation first** | |
| 1271 | `4b53cd28` | `Row` | `Scalar f(x)=0, f continuous, sign change known` | `bracketing hybrid (Brent, Chandrupatla, TOMS 748, ITP): never fails to converge, superlinear on smooth f; use when derivatives are unavailable or f is noisy` |
| 1272 | `eb43727a` | `Row` | `Scalar f smooth, f' cheap, good start` | `Newton, Halley or Householder with a safeguard bracket (rtsafe pattern): quadratic or cubic order, falls back to bisection when a step leaves the bracket` |
| 1273 | `3db43109` | `Row` | `Scalar, need ALL roots in an interval with a proof` | `interval Newton with Moore-Skelboe bisection or Chebyshev proxy rootfinding: returns disjoint boxes each containing exactly one root or none` |
| 1274 | `b3fa9065` | `Row` | `Polynomial of degree n, floating-point roots wanted` | `n <= 3: closed form with Citardauq form; 4 <= n <= 50: companion eigenvalues plus Newton polishing; n large or clustered: Aberth-Ehrlich or MPSolve with a priori inclusion discs` |
| 1275 | `34ed0d9a` | `Row` | `Polynomial with integer coefficients, real roots only` | `Descartes/VCA or Sturm isolation with exact rationals, then refine each isolating interval by Newton-bisection hybrid` |
| 1276 | `5f352a3c` | `Row` | `Square nonlinear system F(x)=0, n unknowns` | `Newton with line search or trust region; Jacobian expensive: Broyden or JFNK; start far from root: homotopy continuation` |
| 1277 | `42480255` | `Row` | `Overdetermined or noisy F(x)=0` | `Gauss-Newton or Levenberg-Marquardt on 0.5*norm(F)**2, report the residual: a nonzero minimum means no solution exists` |
| 1278 | `928a4daa` | `Row` | `Polynomial system` | `n small and total degree <= 10: homotopy continuation (total-degree or polyhedral); exact answer needed: Groebner (F4 or F5 with modular lifting) or resultants; real solutions in a box: subdivision with Krawczyk` |
| 1279 | `a65a9f22` | `Row` | `Linear A*x=b, dense, n <= 2000` | `LU with partial pivoting, condition estimate; SPD: Cholesky; rank-deficient: column-pivoted QR or SVD` |
| 1280 | `b1ba35cc` | `Row` | `Linear, sparse and large` | `SPD: CG with IC or AMG; general: GMRES(m) or BiCGSTAB with ILU or AMG; symmetric indefinite: MINRES or SYMMLQ` |
| 1281 | `64453198` | `Row` | `Linear, ill-conditioned or noisy right side` | `regularize (Tikhonov, TSVD, LSQR early stopping); never trust a solve whose cond*u > 1` |
| 1282 | `fed0c5f8` | `Row` | `Transcendental scalar with a closed form via a special function` | `Lambert W, Kepler series, Bring radical, elliptic or hypergeometric representation, then refine by Newton on the original equation` |
| 1283 | `a8d68897` | `Row` | `Equation holds only over integers or residues` | `LLL lattice reduction, Hensel lifting, CRT recombination, p-adic Newton` |
| 1284 | `87698858` | `Row` | `Quantities the exact solver must still return` | `residual, backward error, forward error bound cond*backward, certificate (interval, Sturm count, Smale alpha)` |
| | | | **Measured order checks (200-digit decimal, f = x**3 - 2*x - 5, root 2.0945514815...)** | |
| 1285 | `a76f9e72` | `Row` | `Newton order check` | `error exponents log(e_(k+1))/log(e_k) = 2.21, 2.11, 2.05, 2.03 -> 2` |
| 1286 | `f90b2794` | `Row` | `Halley order check` | `3.59, 3.18, 3.06 -> 3` |
| 1287 | `996ec567` | `Row` | `Secant order check` | `1.56, 1.71, 1.62, 1.64, 1.62 -> phi = 1.618` |
| 1288 | `b56cb55d` | `Row` | `Newton at double root (x-1)**2*(x+2)` | `error ratio 0.52, 0.511, 0.506, 0.503 -> 1/2 (linear); with multiplicity factor 2*f/f' the exponents 2.53, 2.21, 2.09 -> 2` |
| 1289 | `3a64d13c` | `Row` | `Steffensen check` | `exponents 0.95, 1.34, 1.43 on the first steps from 2.0 and rising toward 2: the derivative-free quadratic order is only asymptotic and needs a start with abs(f') * abs(e0) small` |
| 1290 | `339898f6` | `Row` | `Aberth check on x**10 - 1, start on a circle radius 0.9` | `max residual 7.8e-1, 8.1e-3, 8.3e-9, 7.2e-16, 4.5e-16: cubic order (each step squares then cubes the residual) until the rounding floor` |
| 1291 | `a6f35634` | `Row` | `Broyden check on x**2+y**2=4, x*y=1 from (2,0.4)` | `residual norm 2e-2, 1e-3, 6e-6, 7e-8, 1e-9, 5e-14, 2e-16: superlinear (ratio of consecutive log residuals rising) with ONE Jacobian evaluation in total` |
| 1292 | `0a203040` | `Row` | `Wilkinson polynomial prod(x-k), k=1..20` | `condition number of the root 15 is 5.0e13 (sum abs(a_i)*15**i / (15*abs(p'(15)))); a perturbation 2**-23 of the x**19 coefficient moves root 15 off the real axis; coefficients are the ill-conditioned representation, not the roots` |
| 1293 | `44f3f34d` | `Row` | `Mixed-precision refinement check, Hilbert 4 with 24-bit LU` | `error 4.4e-4, 3.9e-8, 3.7e-12, then stalls near 3e-13 (the double-precision residual floor): gain per step about 1/(cond*u_low) as theory states` |
| 1294 | `f527d2b3` | `Row` | `Mixed-precision refinement failure, Hilbert 8 with 24-bit LU` | `error 5.2, 4.9, 5.2, 5.4, 5.7, 6.0: cond*u_low > 1 so the iteration diverges; switch to a higher-precision factorization or GMRES-IR` |


#### P08.C06 Scalar Root Finding - Bracketing Methods That Beat Bisection  (leaves 1295..1311, 17 leaves)

| ord | key | kind | expression | algorithm, order, cost, failure |
|---:|:---|:---|:---|:---|
| | | | **Dekker-Brent family** | |
| 1295 | `b49fc8de` | `Row` | `Dekker method` | `keep bracket [a,b] with b the best iterate; try secant from (b, previous b), accept it only if between b and the midpoint, else bisect; order 1.618 when it works but can need O(n**2) steps when the secant step is tiny and repeated (n = bisection step count); Brent repairs this` |
| 1296 | `6f79b67a` | `Row` | `Brent method (zeroin/fzero)` | `Dekker plus inverse quadratic interpolation through three points and a rule: accept the interpolation only if the step shrinks below half of the step before last, otherwise bisect; worst case (n+1)**2 evaluations with n = bisection count, typical order about 1.84 (IQI) and 1.62 (secant); one evaluation per step; tolerance 2*eps*abs(b) + 0.5*tol` |
| 1297 | `9fe28972` | `Row` | `Brent minimization companion` | `same safeguarding with parabolic steps for argmin; use only when the equation is a stationarity condition of an available objective` |
| 1298 | `c443760b` | `Row` | `Bus-Dekker no-stall guard` | `after k=5 consecutive steps that fail to halve the bracket, force one bisection; guarantees at most about 2*log2((b-a)/tol) steps overall` |
| | | | **Modern bracketing hybrids** | |
| 1299 | `c29d5a89` | `Row` | `Chandrupatla method` | `at each step compute xi=(b-a)/(c-b), phi=(fa-fb)/(fc-fb) and use IQI only if phi**2 < xi and (1-phi)**2 < 1-xi, else bisection; fewer evaluations than Brent on flat or multiple roots; same one evaluation per step; used in modern vectorized libraries` |
| 1300 | `67059727` | `Row` | `TOMS 748 (Alefeld-Potra-Shi)` | `cubic and quadratic inverse interpolation plus double-length secant steps, asymptotic efficiency index 1.6686 per evaluation (Brent about 1.62); bracket always shrinks by factor at least 1/2 every 2 evaluations at worst; best default when f is smooth and expensive` |
| 1301 | `63c7ef55` | `Row` | `ITP (interpolate, truncate, project)` | `regula falsi step x_f, truncate toward the midpoint by delta = k1*(b-a)**k2, project into the minmax interval of radius r_k = eps*2**(n_half + n0 - k) - (b-a)/2; worst case n_half + n0 evaluations (bisection optimum plus n0 = 0 or 1), average case superlinear order up to 1.618 on smooth f; defaults k1 = 0.2/(b-a), k2 = 2, n0 = 1` |
| 1302 | `03a095a0` | `Row` | `Illinois algorithm (fallback)` | `regula falsi that halves the retained endpoint value when the same side is kept twice; order 3**(1/3) = 1.442 per evaluation (textbook; the measured per-step exponents are noisy at 1.0 to 1.9 over 14 steps in 200-digit arithmetic); never gets one-sided stuck` |
| 1303 | `fd33d8b6` | `Row` | `Pegasus method` | `like Illinois but scales the retained value by f_b/(f_b + f_c); order about 1.642 per evaluation; Anderson-Bjorck scales by 1 - f_c/f_b (or 1/2 if not positive) with order about 1.7` |
| 1304 | `742387f9` | `Row` | `Ridders method` | `evaluate midpoint, fit exponential factor e**(Q*x) to make the points linear, x_new = x_m + (x_m - x_a)*sign(f_a - f_b)*f_m / sqrt(f_m**2 - f_a*f_b); order sqrt(2) = 1.414 per evaluation, 2 evaluations per step, bracket maintained` |
| 1305 | `066f6d89` | `Row` | `Regula falsi stall diagnosis` | `one endpoint never moves and the error decays like a geometric sequence with ratio f'(r)*(b-r)/(...); the fix is Illinois, Pegasus or ITP; detect by two consecutive same-side updates` |
| 1306 | `8a912545` | `Row` | `Inverse quadratic interpolation (IQI)` | `x = a*fb*fc/((fa-fb)*(fa-fc)) + b*fa*fc/((fb-fa)*(fb-fc)) + c*fa*fb/((fc-fa)*(fc-fb)); order 1.839 (root of t**3 = t**2 + t + 1); fails when two f values coincide (division by zero) so Brent guards it` |
| 1307 | `474d8a45` | `Row` | `Muller method` | `quadratic through three points, pick the root nearer the newest iterate, order 1.839 (same polynomial), complex arithmetic gives complex roots from real starts; good for polynomial roots near the real axis with no derivatives` |
| 1308 | `44e7eab6` | `Row` | `Sidi generalized secant` | `uses k+1 previous points and the derivative of the interpolating polynomial; order the positive root of t**(k+1) = t**k + ... + 1, tends to 2 as k grows; k = 2 gives order 1.839` |
| 1309 | `beda1341` | `Row` | `Bracket expansion by geometric growth` | `if no sign change is known, step out by factor 1.6 from a start until sign flips (Numerical Recipes zbrac); fails on even-multiplicity roots (no sign change), then minimize f**2 or use derivatives` |
| 1310 | `cd40952b` | `Row` | `Stopping rules for bracketing` | `stop when b - a <= 2*eps*abs(x) + tol and report the bracket not the point; never use abs(f) < tol alone on badly scaled f; for multiple roots of multiplicity m the achievable accuracy is about eps**(1/m)` |
| 1311 | `a0d26129` | `Row` | `Safeguarded Newton (rtsafe)` | `take the Newton step if it stays inside the bracket and shrinks at least half the previous step, else bisect; keeps quadratic order near simple roots and the bisection guarantee` |


#### P08.C07 Scalar Root Finding - Open and High-Order Methods  (leaves 1312..1336, 25 leaves)

| ord | key | kind | expression | algorithm, order, cost, failure |
|---:|:---|:---|:---|:---|
| | | | **Derivative-based** | |
| 1312 | `3caeee0d` | `Row` | `Halley rational iteration` | `x - 2*f*f'/(2*f'**2 - f*f''); cubic, efficiency index 3**(1/3) = 1.442 per evaluation of (f,f',f''), better than Newton 2**(1/2) = 1.414 only when f'' is cheap; breaks when 2*f'**2 = f*f''` |
| 1313 | `72297011` | `Row` | `Householder family` | `x_(k+1) = x_k + d*(1/f)**(d-1) / (1/f)**(d) (derivatives of the reciprocal) has order d+1; d=1 Newton, d=2 Halley, d=3 quartic; cost grows with d derivatives so d = 2 or 3 is the practical limit in double precision because the Taylor derivatives lose digits` |
| 1314 | `4e84b8e5` | `Row` | `Chebyshev method` | `x - (f/f')*(1 + 0.5*f*f''/f'**2); cubic, needs f'' but no division by the Halley denominator; useful when 2*f'**2 - f*f'' may vanish` |
| 1315 | `457dadae` | `Row` | `Super-Halley and Ostrowski-King` | `Ostrowski: y = x - f/f', x_new = y - f(y)/f'(x) * f(x)/(f(x) - 2*f(y)); fourth order with 3 evaluations (f(x), f'(x), f(y)): efficiency 4**(1/3) = 1.587 per evaluation, the Kung-Traub optimal bound for 3 evaluations` |
| 1316 | `aba4d9c7` | `Row` | `Kung-Traub optimality conjecture` | `any multipoint method using n evaluations per step without memory has order at most 2**(n-1); Ostrowski (n=3) and Jarratt (n=3) reach 4, King's family reaches 8 with 4 evaluations` |
| 1317 | `913aa589` | `Row` | `Newton with multiplicity` | `x - m*f/f' restores order 2 when m known; unknown m: apply Newton to u = f/f' (simple root) or estimate m from m ~ 1/(1 - e_(k+1)/e_k); measured ratio 0.5 at a double root, order 2.1 after the factor` |
| 1318 | `8b6eef5c` | `Row` | `Schroder iteration` | `x - f*f'/(f'**2 - f*f''): Newton on f/f', quadratic order at roots of unknown multiplicity` |
| 1319 | `8bb23b40` | `Row` | `Newton basin diagnosis` | `the basin is fractal for polynomials of degree >= 3 (cubic z**3 - 1 has three interlaced basins); starts near a critical point of f give huge steps; use damped Newton x - t*f/f' with t halving until abs(f) decreases` |
| 1320 | `01aa9b9c` | `Row` | `Newton in extended precision` | `when the root is a cluster or abs(f') ~ eps, perform evaluation and division in double-double: error then limited by the extended precision not cond*eps` |
| | | | **Derivative-free** | |
| 1321 | `9a77b4fd` | `Row` | `Steffensen method` | `x - f**2/(f(x+f) - f) (Aitken delta-squared on the Picard map x - f); quadratic order with 2 evaluations (efficiency 1.414); needs abs(f(x))*abs(f'(x)) small relative to 1, otherwise diverges: measured exponent only 0.95 on the first steps from 2.0` |
| 1322 | `d0e25a58` | `Row` | `Traub-Steffensen with parameter` | `x - f/f[x, x + beta*f]; keeps order 2 and widens the convergence set; the parameter beta ~ -1/f' removes the divergence of the classic form` |
| 1323 | `8590b044` | `Row` | `Secant with memory` | `x_(k+1) = x_k - f_k*(x_k - x_(k-1))/(f_k - f_(k-1)); order 1.618, efficiency 1.618 > Newton 1.414 per evaluation when f' costs as much as f; breakdown when f_k = f_(k-1) (flat) or catastrophic cancellation near convergence: stop when abs(x_k - x_(k-1)) < sqrt(eps)*abs(x_k) and polish` |
| 1324 | `e7e19c2a` | `Row` | `Newton with finite-difference slope` | `h = sqrt(eps)*max(1, abs(x)) gives about 8 digits of f' and order about 1.5 to 2; h too small gives cancellation, too large gives linear convergence` |
| 1325 | `a5ecd2e3` | `Row` | `Complex-step Newton` | `f'(x) = Im f(x + i*h)/h with h = 1e-30 has no cancellation; works when f is analytic and implemented without abs, comparisons or conjugates; gives true quadratic order without hand derivatives` |
| 1326 | `767691e9` | `Row` | `Fixed-point acceleration (Aitken, Wynn epsilon, Anderson depth 1)` | `for x = g(x) with abs(g') < 1 the delta-squared step x - (dx)**2/(d2x) turns linear order into quadratic; fails when g' near 1 (log-type convergence)` |
| 1327 | `3d1d076b` | `Row` | `Convergence-order estimator` | `p ~ log(abs(e_(k+1)/e_k))/log(abs(e_k/e_(k-1))) from iterates, using the last iterate as the proxy for the root; reliable only above the noise floor sqrt(eps) in e` |
| 1328 | `ba369934` | `Row` | `Efficiency index law` | `EI = p**(1/c) with c evaluations per step: Newton 1.414 (f,f'), secant 1.618, Halley 1.442, Ostrowski 1.587, Brent about 1.62, TOMS 748 1.6686; choose by EI when evaluation cost dominates` |
| | | | **Global and certified scalar solving** | |
| 1329 | `32cfbdff` | `Row` | `Interval Newton operator` | `N(X) = m - f(m)/F'(X) with extended interval division; if N(X) subset interior(X) there is a unique root, if N(X) intersect X is empty there is none, otherwise bisect; quadratic convergence of the enclosure once contraction starts` |
| 1330 | `d3836add` | `Row` | `Krawczyk operator` | `K(X) = m - Y*f(m) + (I - Y*F'(X))*(X - m) with Y ~ f'(m)**(-1); avoids interval division and works for n >= 1; K(X) in interior(X) proves existence and uniqueness; slower than interval Newton by a constant but never divides by an interval containing zero` |
| 1331 | `53fb2e42` | `Row` | `Hansen-Sengupta Gauss-Seidel interval Newton` | `solves the interval linear system componentwise by Gauss-Seidel with extended division; tighter than Krawczyk on diagonally dominant Jacobians; produces up to two sub-boxes per component` |
| 1332 | `f8b94ab6` | `Row` | `Moore-Skelboe branch and bound` | `keep a list of boxes, discard boxes where the interval extension excludes zero (0 not in F(X)), split the widest box; terminates with all roots enclosed in boxes of width <= tol; cost exponential in n and mitigated by interval Newton contraction` |
| 1333 | `f97ea079` | `Row` | `Chebyshev proxy rootfinding` | `approximate f on [a,b] by a degree-N Chebyshev interpolant (N chosen by coefficient decay below eps), roots from the eigenvalues of the colleague matrix; cost O(N**3) or O(N**2) with recursive subdivision, gives all roots at once to near machine precision; fails for non-analytic f` |
| 1334 | `b3fde148` | `Row` | `Smale alpha-theory certificate` | `with alpha = beta*gamma, beta = abs(f/f'), gamma = sup over k of abs(f**(k)/(k!*f'))**(1/(k-1)); alpha < 0.157671 (approximately (13 - 3*sqrt(17))/4) guarantees Newton converges quadratically and the approximate zero is certified` |
| 1335 | `ce4188e3` | `Row` | `Kantorovich theorem` | `if abs(f'(x0)**(-1)) <= B, abs(f'(x0)**(-1)*f(x0)) <= eta and Lipschitz constant L of f' satisfy h = B*eta*L <= 1/2 then a root exists in the ball of radius (1 - sqrt(1-2h))/h*eta and Newton converges quadratically (for systems too)` |
| 1336 | `57518c08` | `Row` | `Homotopy for a scalar` | `H(x,t) = (1-t)*(x**n - c) + t*f(x), track the real branch by predictor-corrector with arclength; turns around fold points that Newton cannot cross` |


#### P08.C08 Polynomial Roots - Simultaneous Iterations, Eigenvalue and Certified Isolation  (leaves 1337..1368, 32 leaves)

| ord | key | kind | expression | algorithm, order, cost, failure |
|---:|:---|:---|:---|:---|
| | | | **Simultaneous iteration and global solvers** | |
| 1337 | `d25b29d6` | `Row` | `Durand-Kerner (Weierstrass)` | `z_i <- z_i - p(z_i)/(a_n*prod over j!=i of (z_i - z_j)); quadratic order for simple roots, linear for multiple roots; O(n**2) per sweep; start on a circle of radius from a Cauchy or Fujiwara bound with irrational angular offset` |
| 1338 | `0d066200` | `Row` | `Aberth-Ehrlich iteration` | `z_i <- z_i - w_i/(1 - w_i*sum over j!=i of 1/(z_i - z_j)) with w_i = p/p'; cubic order for simple roots; measured residual 7.8e-1, 8.1e-3, 8.3e-9, 7.2e-16 on x**10 - 1; cost O(n**2) per sweep, O(n log n) with fast multipole summation of the 1/(z_i - z_j) terms` |
| 1339 | `87f097a1` | `Row` | `Aberth starting points (Bini)` | `place n points on circles from the vertices of the upper convex hull of (k, log abs(a_k)) (Newton polygon): radius r = abs(a_i/a_j)**(1/(j-i)) per hull edge; removes the slow initial phase on polynomials with widely varying root moduli` |
| 1340 | `4e1e153b` | `Row` | `MPSolve` | `Aberth with multiprecision, a priori Newton-polygon starts, a posteriori inclusion discs from Gershgorin on the iteration or Rouche/Newton radius n*abs(p/p'), and precision doubling when discs overlap; certified isolating discs of any prescribed width, handles degree 10**4 and Mandelbrot-like clustered cases` |
| 1341 | `8b6b300b` | `Row` | `Jenkins-Traub RPOLY (three stage)` | `stage 1 no-shift H polynomial iterations, stage 2 fixed shift, stage 3 variable shift s_(k+1) = s_k - p(s_k)/Hbar(s_k); global convergence in practice, order 2.618 for stage 3, deflation forward by smallest modulus first; cost about 10*n**2 flops; backward stable for deflation in the order of increasing modulus` |
| 1342 | `5addb26b` | `Row` | `Deflation instability law` | `deflating a root known to relative error d from a polynomial amplifies coefficient error by up to cond; deflate smallest roots first with forward deflation, largest first with backward deflation, then polish each root against the ORIGINAL polynomial` |
| 1343 | `a7038a5c` | `Row` | `Newton polishing against the original` | `one or two Newton steps on the undeflated p fix deflation damage; for clustered roots instead polish on the p/gcd(p,p') square-free part` |
| 1344 | `37ef1419` | `Row` | `Laguerre method` | `z - n*p/(p' +- sqrt((n-1)*((n-1)*p'**2 - n*p*p''))); cubic for simple roots, linear for multiple, converges from any start for polynomials with only real roots; complex square root makes it reach complex roots` |
| 1345 | `1046701b` | `Row` | `Bairstow method` | `quadratic factor x**2 + u*x + v by 2D Newton on the remainders of division; real arithmetic for complex pairs; order 2 but fragile near clusters; replace by Aberth in modern code` |
| 1346 | `0c4cbc17` | `Row` | `Graeffe root squaring (Dandelin-Lobachevsky)` | `p(x)*p(-x) = q(x**2) iterated k times gives roots r_i**(2**k) and moduli from successive coefficient ratios; numerically unstable beyond a few steps (coefficient range explodes) unless done with scaling; useful for the Newton polygon` |
| | | | **Eigenvalue formulation** | |
| 1347 | `bf06bc3a` | `Row` | `Companion matrix eigenvalues` | `roots = eig(C) with Hessenberg QR, cost O(n**3) naive, O(n**2) with structured (unitary plus rank-one) QR of Aurentz-Mach-Vandebril-Watkins; backward stable with balancing only when coefficients are scaled; unscaled can lose 10 or more digits` |
| 1348 | `34a4b649` | `Row` | `Fiedler and other linearizations` | `pentadiagonal Fiedler companion matrices have the same eigenvalues with different conditioning; Chebyshev colleague matrix for p in Chebyshev basis avoids monomial conditioning` |
| 1349 | `1ee72efc` | `Row` | `Companion balancing law` | `scale x -> s*x so that the monic coefficients a_k*s**(n-k) are balanced (geometric mean of the Newton polygon slopes); reduces the QR backward error from norm(a) to about the Newton-polygon-weighted coefficients` |
| 1350 | `9e685bfe` | `Row` | `Bernstein and Chebyshev basis roots` | `poly in Bernstein form on [0,1]: roots by subdivision (de Casteljau) with variation-diminishing bound or by generalized companion (Winkler); condition number is lower than monomial form for real roots in the interval` |
| 1351 | `34d28fcb` | `Row` | `Arnoldi/Lanczos for dominant roots` | `apply shift-invert or the Hessenberg companion with the Arnoldi method to find roots in a region; cost O(k*n) per matvec on the companion; supports huge sparse recurrences, e.g. roots of orthogonal-polynomial-like recurrences` |
| 1352 | `a697bc55` | `Row` | `Polynomial eigenvalue problem` | `(A0 + A1*z + ... + Ad*z**d)*v = 0 by linearization to a pencil of size n*d, solve with QZ; scale and balance and choose the linearization with eigenvalue condition near the original (Higham-Mackey-Tisseur)` |
| | | | **Isolation and counting** | |
| 1353 | `182b7cb6` | `Row` | `Sturm sequence with subresultants` | `count real roots in (a,b] by sign variations of p, p', -rem(p,p'), ...; use the subresultant PRS to keep integer coefficient growth polynomial (naive Euclid on rationals blows up like 2**n digits); cost O(n**4) bit ops classical` |
| 1354 | `950a4085` | `Row` | `Descartes bound and Budan-Fourier` | `variations V(p) bound the positive roots; Budan-Fourier gives V(a) - V(b) for (a,b] with derivative sequence; the bounds are exact when the interval is small enough (Vincent-Collins-Akritas)` |
| 1355 | `dbffad0f` | `Row` | `Vincent-Collins-Akritas (VCA) and Uspensky` | `transform p(x) -> (1+x)**n*p(1/(1+x)) to map (0,inf) to (0,1)-type tests; if variation count is 0 or 1 then 0 or 1 root, else split x -> x+1 or x -> x/2; terminates by Vincent theorem, cost O(n**4 L**2) with continued-fraction (VCF) or O~(n**3 L) with Bernstein/de Casteljau; fastest in practice for sparse high-degree integers` |
| 1356 | `87b4d5f5` | `Row` | `Bernstein-subdivision isolation (Lane-Riesenfeld, Mourrain)` | `convert to Bernstein basis on [0,1]; if control polygon has no sign change then no roots, one change then one root, else de Casteljau split at 1/2; the count is exact once intervals are narrow enough` |
| 1357 | `389b3f5d` | `Row` | `Real root isolation with Newton-like acceleration (ANewDsc, Sagraloff-Mehlhorn)` | `Descartes with interval Newton and quadratic interval refinement reaching O~(n**3 + n**2 L) bit complexity near optimal; used in CGAL and MPFI-based tools` |
| 1358 | `60a119e8` | `Row` | `Root bounds (Cauchy, Fujiwara, Lagrange-Kojima)` | `Cauchy: abs(z) <= 1 + max abs(a_k/a_n); Fujiwara: 2*max abs(a_(n-k)/a_n)**(1/k) (with a_0/2 term); Lagrange-Kojima: tightest of the three with Newton polygon tightness within factor n; use as starting radius and as isolation bound` |
| 1359 | `be2c379b` | `Row` | `Separation bound (Mahler-Mignotte)` | `for integer p of degree n, norm 2 length M and no multiple roots, distinct roots satisfy abs(z_i - z_j) > sqrt(3)*n**(-(n+2)/2)*M**(1-n); sets the precision needed for isolation: about n*log2(n*M) bits` |
| 1360 | `6bb82110` | `Row` | `Square-free reduction` | `p/gcd(p,p') (Yun algorithm gives the full square-free factorization in O(M(n) log n)); multiple roots destroy convergence order, so isolate on the square-free part and recover multiplicities by gcd chain` |
| 1361 | `47649158` | `Row` | `Cluster and multiplicity handling` | `a cluster of k roots of radius rho looks like a root of multiplicity k at distance rho; Newton converges linearly with ratio (k-1)/k; test with the numerical gcd of p and p' (Zeng) or with the Schroder or Rouche cluster test: number of roots in disc D(c,r) is k if abs(p(z)) on the circle exceeds the Taylor tail bound` |
| 1362 | `c640f490` | `Row` | `Rouche cluster certificate` | `count of roots in D(c,r) equals k if sum over j != k of abs(p**(j)(c)/j!)*r**j < abs(p**(k)(c)/k!)*r**k for the lowest chosen k` |
| 1363 | `e5b19302` | `Row` | `Pellet theorem (Graeffe iteration variant)` | `on the circle abs(z) = r where the k-th Taylor coefficient dominates the sum of the others there are exactly k roots inside; basis for Schonhage's splitting circle and the Pan near-optimal algorithms` |
| 1364 | `4650392b` | `Row` | `Pan-Schonhage splitting circle` | `split p into two factors by a circle with a gap annulus, near-optimal bit complexity O~(n**2*(n + L)) for isolating all roots; of theoretical interest, not in everyday libraries` |
| 1365 | `376c3e39` | `Row` | `Conditioning of roots (Wilkinson)` | `relative condition of a simple root r under perturbation of coefficient a_k is abs(a_k*r**(k-1)/p'(r)); Wilkinson prod(x-k), k=1..20: root 15 has condition 5.0e13, perturbation 2**-23 of x**19 coefficient turns pairs complex; multiple root of multiplicity m has condition about eps**(1/m)/eps` |
| 1366 | `5db7135f` | `Row` | `Multiple-root accuracy law` | `accuracy of a computed root of a polynomial with data error d is about d**(1/m)/m! for multiplicity m; if the problem is given by coefficients that are exact floating-point numbers still evaluate p with compensated Horner (Graillat-Langlois-Louvet), error about u + cond*u**2` |
| 1367 | `abff3833` | `Row` | `Compensated Horner scheme` | `error-free transformations (TwoSum, TwoProduct) track the rounding error polynomial and add it back; result accurate as if computed in twice the working precision for cond(p,x)*u**2 << 1 with cost 11 flops per coefficient vs 2` |
| 1368 | `f28d9822` | `Row` | `Polynomial evaluation near a root` | `use Horner on the original coefficients (backward stable) not on the factored form; for abs(x) > 1 evaluate the reversed polynomial; residual abs(p(x)) < eps*sum abs(a_k)*abs(x)**k is the termination floor` |


#### P08.C09 Nonlinear Systems - Newton Family, Quasi-Newton and Globalization  (leaves 1369..1400, 32 leaves)

| ord | key | kind | expression | algorithm, order, cost, failure |
|---:|:---|:---|:---|:---|
| | | | **Newton variants** | |
| 1369 | `4ac2ea3e` | `Row` | `Newton with backtracking line search` | `solve J*s = -F, then x + t*s with t halving until norm(F)**2 decreases by the Armijo factor c*t*grad; global convergence to a stationary point of 0.5*norm(F)**2 which can be a non-root where J is singular; check norm(J**T F) small but norm(F) not` |
| 1370 | `9258176b` | `Row` | `Damped Newton with affine invariance (NLEQ-ERR)` | `step control from the contraction factor Theta = norm(Delta_x_bar)/norm(Delta_x) with the simplified Newton correction; lambda_new = min(1, mu) where mu = 0.5*norm(Delta_x)*lambda/(norm(Delta_x_bar - (1-lambda)*Delta_x)); affine-invariant, strong for nonlinear PDE discretizations` |
| 1371 | `e7f93f14` | `Row` | `Inexact Newton (Eisenstat-Walker)` | `solve J*s = -F only to norm(J*s + F) <= eta_k*norm(F); eta_k = gamma*(norm(F_k)/norm(F_(k-1)))**alpha with alpha=(1+sqrt(5))/2, gamma = 0.9 gives order alpha without oversolving; cap eta_k by the previous eta**((1+sqrt5)/2) when it is above 0.1` |
| 1372 | `c0fdab6f` | `Row` | `Simplified (chord) Newton` | `factor J(x0) once, reuse; linear order with rate norm(I - J0**(-1)*J(x)); cost per step one back-substitution O(n**2) after one O(n**3) factorization; refactor when the contraction exceeds 0.5` |
| 1373 | `cb08bfce` | `Row` | `Shamanskii method` | `refactor Jacobian every m steps; order m+1 per Jacobian evaluation cycle and about equal cost to Newton when factorization dominates` |
| 1374 | `742797ae` | `Row` | `Gauss-Newton` | `s = -(J**T J)**(-1)*J**T F by QR of J (never normal equations: squares the condition number); converges quadratically for zero-residual problems and linearly with rate about norm(residual)*curvature otherwise` |
| 1375 | `3497ec08` | `Row` | `Levenberg-Marquardt with Nielsen update` | `(J**T J + mu*diag or I)*s = -J**T F; update mu by gain ratio rho: if rho > 0 accept and mu *= max(1/3, 1 - (2*rho - 1)**3), nu = 2, else mu *= nu, nu *= 2; Fletcher scaling mu*diag(J**T J) is scale invariant; global convergence to stationary points` |
| 1376 | `743f73da` | `Row` | `Trust-region dogleg (Powell)` | `step p = pU + tau*(pB - pU) with Cauchy point pU = -(g.g)/(g.B.g)*g and Newton point pB; radius update by actual/predicted ratio; ratio < 0.25 shrink to 0.25*norm(p), > 0.75 and on boundary double; cost one Jacobian factorization per outer step` |
| 1377 | `de4d545b` | `Row` | `Powell hybrid (MINPACK hybrd/hybrj)` | `dogleg trust region with Broyden rank-one Jacobian updates and finite-difference Jacobian restarts; scaling of unknowns by column norms; 4 or fewer function evaluations per step after the initial n for the Jacobian` |
| 1378 | `922a085c` | `Row` | `Steihaug-Toint truncated CG` | `solve the trust-region subproblem by CG on B*p = -g, stop at negative curvature or boundary crossing; no factorization needed, suited for large sparse problems` |
| 1379 | `5ff9c332` | `Row` | `More-Sorensen subproblem solver` | `solve (B + lambda*I)*p = -g with lambda >= max(0, -lambda_min(B)) and norm(p) = Delta by safeguarded Newton on 1/Delta - 1/norm(p(lambda)); converges in 2 to 3 Cholesky factorizations` |
| 1380 | `1416abd8` | `Row` | `Cubic regularization (ARC)` | `minimize m(s) = f + g.s + 0.5*s.B.s + sigma/3*norm(s)**3, sigma adapted by ratio; worst-case iteration bound O(eps**(-3/2)) for first-order stationarity, better than gradient descent O(eps**(-2))` |
| 1381 | `6be904de` | `Row` | `Newton on the residual of a fixed-point map` | `root of x - G(x) with G a nonlinear solver of a subproblem (implicit differentiation for the Jacobian I - G'(x)): use when F comes from a PDE or ODE solve (shooting, equilibrium)` |
| | | | **Quasi-Newton and low-cost Jacobian** | |
| 1382 | `eb6ea5ac` | `Row` | `Broyden good method` | `B_(k+1) = B_k + (y - B*s)*s**T/(s.s); superlinear local order (ratio of residual logs rising), n-step quadratic; measured residuals 2e-2, 1e-3, 6e-6, 7e-8, 1e-9, 5e-14, 2e-16 on x**2+y**2=4, x*y=1 with one Jacobian evaluation; store H = B**(-1) via Sherman-Morrison: O(n**2) per step` |
| 1383 | `0448faae` | `Row` | `Broyden bad method` | `H_(k+1) = H + (s - H*y)*y**T/(y.y); same superlinear order but less robust; better when the Jacobian is nearly singular in the Newton direction` |
| 1384 | `05af7537` | `Row` | `Limited-memory Broyden (inverse form)` | `store m pairs (s_i, y_i), Jacobian-vector product through the Sherman-Morrison chain; memory O(m*n), cost O(m*n) per step; m = 10 to 30 for implicit layers; compact form uses a small m x m solve` |
| 1385 | `70e7a6fa` | `Row` | `Anderson acceleration (fallback)` | `x_(k+1) = sum alpha_i*(x_(k-m+i) + beta*F_(k-m+i)) with alpha minimizing norm(sum alpha_i*F_i) under sum alpha_i = 1 (least squares of size m); equivalent to a multisecant Broyden (Fang-Saad) with m = 5 to 10; typical cut of iterations by 3 to 10 over plain Picard; fails if the residual matrix becomes rank deficient: regularize by Tikhonov 1e-10*norm or restart` |
| 1386 | `2907254c` | `Row` | `DIIS (Pulay) and GCROT` | `DIIS = Anderson for SCF chemistry with error vectors; Krylov (GMRES-based) accelerators for fixed points equivalent to Newton-GMRES with matrix-free Jacobian from differences` |
| 1387 | `f8ac95ce` | `Row` | `Newton-Krylov (JFNK)` | `J*v ~ (F(x + eps*v) - F(x))/eps with eps = sqrt(1 + norm(x))*sqrt(machine eps)/norm(v); GMRES with restarts and right preconditioning; superlinear with Eisenstat-Walker forcing; cost per outer iteration = GMRES iterations times one F evaluation; failure when F is not smooth at the differencing scale (noisy F) or the preconditioner is missing` |
| 1388 | `dd33affd` | `Row` | `Preconditioned JFNK with physics-based preconditioner` | `use a cheap approximate Jacobian (lagged, split operators, multigrid) as right preconditioner; iteration counts become independent of mesh size when preconditioner spectrally equivalent` |
| 1389 | `33d5c044` | `Row` | `Secant-free least-change update (Schubert)` | `sparse Broyden: update only the structural nonzeros per row; keeps sparsity; local superlinear` |
| 1390 | `b4063184` | `Row` | `Finite-difference Jacobian by colouring (Curtis-Powell-Reid)` | `group columns with disjoint row structure; cost = number of colours (about 3 to 20 for PDEs) function evaluations rather than n; add compressed forward and reverse AD for exact derivatives` |
| 1391 | `7cf1b2ad` | `Row` | `Automatic differentiation Jacobian (forward or reverse, jets)` | `forward mode costs n function-evaluation equivalents for dense, reverse costs m for m outputs; use implicit-function adjoint when F is an inner solve; complex-step as a low-effort alternative` |
| | | | **Continuation and homotopy** | |
| 1392 | `ad18469e` | `Row` | `Natural parameter continuation` | `solve F(x,lambda)=0 stepping lambda with Newton corrector from the previous solution; fails at fold (turning) points where J_x is singular` |
| 1393 | `947b806b` | `Row` | `Pseudo-arclength continuation (Keller)` | `augment with the tangent condition t.(x - x_p) + t_lambda*(lambda - lambda_p) = ds, solve the bordered system; passes folds; step adaptation by corrector iteration count (aim 3 to 5); detect bifurcations by sign change of det(J_x)` |
| 1394 | `8e8a5d40` | `Row` | `Predictor-corrector homotopy (Davidenko)` | `H(x,t) = (1-t)*G(x) + t*F(x) with gamma trick H = (1-t)*gamma*G + t*F, random complex gamma gives a regular path with probability 1; track t from 0 to 1 by tangent (Euler) prediction plus Newton correction, adaptive step controlled by corrector contraction` |
| 1395 | `4bf6d6af` | `Row` | `Total-degree homotopy` | `start system x_i**d_i - 1, number of paths = prod d_i (Bezout bound); finds all isolated complex solutions; paths diverging to infinity are discarded after the endgame` |
| 1396 | `681a8559` | `Row` | `Polyhedral (BKK) homotopy` | `number of paths = mixed volume of the Newton polytopes, much smaller than Bezout for sparse systems (cyclic-n and Katsura benchmark systems); cost of computing mixed cells via lifting; use in PHCpack, HOM4PS` |
| 1397 | `9570fde5` | `Row` | `Cauchy endgame and winding number` | `near t = 1 for singular solutions use Cauchy integral on a circle around t = 1 with winding number w, path closes after w loops: x(1) = (1/(2*pi*i))*oint x(t)/(t - 1) dt, restoring quadratic accuracy at singular endpoints` |
| 1398 | `0c674349` | `Row` | `Monodromy solving` | `start with one solution of a parametrized system, move parameters around loops and collect new solutions until a stopping trace test (trace test of Leykin-Rodriguez-Sottile) confirms completeness; cost dominated by path tracking, good when generic solution count is large and a witness is known` |
| 1399 | `63000c22` | `Row` | `Deflation for singular roots (Ojika, Leykin-Verschelde-Zhao)` | `add equations from the null space of J (determinant minors) to turn a multiplicity-m root into a regular isolated root of an augmented system; applied recursively` |
| 1400 | `edcdf342` | `Row` | `Smale alpha for systems` | `alpha(F,x) = beta*gamma with beta = norm(J**(-1)*F), gamma = sup over k of norm(J**(-1)*F**(k)/k!)**(1/(k-1)); alpha < 0.157 certifies Newton quadratic convergence (alpha-certified solutions in alphaCertified, NumericalCertification)` |


#### P08.C10 Linear Systems - Direct, Iterative, Preconditioned and Mixed-Precision Fallbacks  (leaves 1401..1446, 46 leaves)

| ord | key | kind | expression | algorithm, order, cost, failure |
|---:|:---|:---|:---|:---|
| | | | **Direct solves and diagnostics** | |
| 1401 | `9fc9f9fb` | `Row` | `LU with partial pivoting` | `PA = LU, 2n**3/3 flops, backward error norm(dA) <= c*n*rho*u*norm(A) with growth factor rho <= 2**(n-1) (practically below 10); complete or rook pivoting when rho is suspect; check by the residual and condition estimate` |
| 1402 | `f43e6ba8` | `Row` | `Cholesky and LDL**T with Bunch-Kaufman` | `SPD: n**3/3 flops, unconditionally backward stable; indefinite symmetric: 1x1 and 2x2 pivots with threshold alpha = (1+sqrt(17))/8 = 0.640 bounds growth` |
| 1403 | `f0c37297` | `Row` | `Column-pivoted and rank-revealing QR` | `Householder QR with column norm pivoting (Businger-Golub), 4*m*n**2/3 flops minus; numerical rank by abs(R_kk) < tol; strong RRQR (Gu-Eisenstat) bounds sigma ratios by sqrt(1 + f**2*k*(n-k))` |
| 1404 | `6e135619` | `Row` | `SVD and truncated pseudoinverse` | `x = sum over sigma_i > tol of (u_i.b/sigma_i)*v_i; tol = max(m,n)*eps*sigma_1 default; use when A is rank deficient or minimum-norm solution is required; cost O(m*n**2) with a bidiagonal QR or divide-and-conquer` |
| 1405 | `c0ad1f81` | `Row` | `Condition estimator (Hager-Higham, LAPACK xGECON)` | `estimate norm(A**(-1))_1 in about 4 solves with the factorization (no inverse formation), estimate within factor 3 in practice; diagnostic: forward error <= cond*backward error` |
| 1406 | `60a83946` | `Row` | `Backward error and Oettli-Prager` | `componentwise backward error omega = max_i abs(r_i)/(E*abs(x) + f)_i is the smallest relative perturbation making x exact; below 1e-15 means the solve is as good as the data; use before trusting x` |
| 1407 | `1f9eca5a` | `Row` | `Skeel condition number and equilibration` | `cond_Skeel = norm(abs(A**(-1))*abs(A)) is invariant under row scaling; row-column equilibration (Ruiz iteration, Bunch) reduces cond before factoring and often rescues badly scaled but well-posed systems` |
| 1408 | `d64a55e8` | `Row` | `Wilkinson growth counterexample` | `the matrix with 1 on the diagonal, -1 below and 1 in the last column has growth 2**(n-1) under partial pivoting: n = 60 produces rho = 5.8e17 so LU fails; extremely rare on random data` |
| 1409 | `9d80190d` | `Row` | `Sparse direct with fill-reducing ordering` | `approximate minimum degree, nested dissection (2D grid: O(n**1.5) flops, O(n log n) fill; 3D: O(n**2) flops), supernodal and multifrontal assembly; use as an exact reference and as preconditioner factor` |
| 1410 | `f45cd6d6` | `Row` | `Structured solvers` | `Toeplitz (Levinson O(n**2), superfast O(n log**2 n)), banded O(n*b**2), Cauchy-like by displacement rank, hierarchical (HODLR, HSS) O(n log**2 n) for kernel matrices` |
| | | | **Krylov methods** | |
| 1411 | `3408e62d` | `Row` | `Conjugate gradient` | `SPD A, error in A-norm obeys e_k <= 2*((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k*e_0 so iteration count about 0.5*sqrt(kappa)*ln(2/tol); superlinear when eigenvalues cluster; loss of orthogonality in finite precision delays but rarely prevents convergence` |
| 1412 | `f834ce2f` | `Row` | `CG with residual replacement and pipelined variants` | `recompute r = b - A*x every sqrt(n)-ish or when the true and recursed residuals drift (Van der Vorst-Ye criterion); pipelined CG overlaps reductions with matvec for exascale: one allreduce hidden, stability loss controlled by replacement` |
| 1413 | `a852acf5` | `Row` | `MINRES and SYMMLQ` | `symmetric indefinite A, three-term Lanczos recurrence, residual minimizing in MINRES; convergence governed by intervals on both sides of zero: rate sqrt(abs(ab)/abs(cd)) for eigenvalues in [-a,-b] and [c,d]` |
| 1414 | `63732aa5` | `Row` | `GMRES(m)` | `minimize norm of the residual over the Krylov space by Arnoldi plus Givens QR; cost O(k**2 n) and memory k*n, restart m = 20 to 50 trades memory for stagnation; restarted GMRES can stagnate for non-normal A (cyclic examples), check with GMRES(m) vs full` |
| 1415 | `03409c61` | `Row` | `GMRES with deflated restarting (GMRES-DR, GCRO-DR)` | `keep approximate invariant subspace of smallest eigenvalues across restarts (harmonic Ritz vectors); removes stagnation due to a few small eigenvalues; recycled across multiple right-hand sides` |
| 1416 | `b62198ff` | `Row` | `Flexible GMRES (FGMRES)` | `right-preconditioned with a different operator per iteration (e.g. inner GMRES, nonlinear smoother) by storing Z_k = M_k**(-1)*V_k; needs 2x memory; required whenever the preconditioner is itself iterative` |
| 1417 | `a01e26c6` | `Row` | `BiCGSTAB` | `smoothed CGS with local minimization of the residual, two matvecs and no transpose per step, short recurrences O(n) memory; breakdowns when rho or omega nearly zero; BiCGSTAB(l) with l = 2 stabilizes complex eigenvalues` |
| 1418 | `4f7508e6` | `Row` | `IDR(s)` | `induced dimension reduction with s shadow vectors, short recurrences, finite termination in n + n/s steps in exact arithmetic; competitive with BiCGSTAB with fewer matvecs at s = 4` |
| 1419 | `935ad42d` | `Row` | `QMR, TFQMR` | `quasi-minimal residual from non-symmetric Lanczos with look-ahead to avoid breakdown; smooth residual but no minimization guarantee` |
| 1420 | `66f74bea` | `Row` | `LSQR and LSMR` | `Golub-Kahan bidiagonalization for least squares; LSMR minimizes norm(A**T r) giving monotone normal-equation residual and a safer early stop; cost 1 matvec with A and 1 with A**T per iteration` |
| 1421 | `74c0937d` | `Row` | `CGNE / CGNR` | `CG on A**T A or A A**T squares cond so only when A well-conditioned or preconditioned by R from a QR of a sketch` |
| | | | **Preconditioners** | |
| 1422 | `3abec58b` | `Row` | `Incomplete LU ILU(k) and ILUT` | `keep fill up to level k or entries above threshold tau with at most p per row (ILUT(p,tau), typically p = 20 to 50, tau = 1e-3 to 1e-4); fails by zero pivots or unstable triangular solves: compensate by shifts, MILU, or reordering (RCM, nested dissection)` |
| 1423 | `6635db53` | `Row` | `Incomplete Cholesky with shift` | `factor A + alpha*diag(A) with alpha chosen as the smallest value making all pivots positive (Manteuffel); preconditioned CG iteration count drops from sqrt(kappa) to about kappa**(1/4) with modified IC on Poisson problems` |
| 1424 | `0322502e` | `Row` | `Algebraic multigrid (classical Ruge-Stuben, smoothed aggregation)` | `strength-of-connection coarsening, interpolation by direct or smoothed prolongation, Galerkin coarse operator P**T A P, V-cycle with Gauss-Seidel smoothing; O(n) work and mesh-independent CG iteration counts for elliptic problems; fails for strongly anisotropic, indefinite Helmholtz and highly non-symmetric advection without special variants` |
| 1425 | `d3ad9c81` | `Row` | `Sparse approximate inverse (SPAI, AINV)` | `minimize norm(I - A*M)_F column-wise within a sparsity pattern (parallel, no triangular solves); fits GPU; weaker than ILU per nonzero but no recurrence` |
| 1426 | `2f73f906` | `Row` | `Domain decomposition (additive Schwarz, FETI, BDDC)` | `overlapping subdomains with coarse space correction give condition number O(1 + H/delta) independent of mesh; GenEO coarse spaces handle heterogeneous coefficients; use as preconditioner for GMRES or CG` |
| 1427 | `d687b05b` | `Row` | `Block, Schur complement and constraint preconditioners` | `for saddle point K = [A B**T; B 0] use block diagonal diag(A, B*A**(-1)*B**T) with MINRES (three eigenvalue clusters, 3 iterations in exact arithmetic) or block triangular with GMRES (two clusters)` |
| 1428 | `6208a1c4` | `Row` | `Polynomial and Chebyshev preconditioning, Neumann series` | `M**(-1) = p_k(A), p_k a Chebyshev polynomial on the eigenvalue interval [lmin,lmax] (needs bounds from a few Lanczos steps); no inner products, ideal for GPUs, convergence rate ((sqrt(kappa)-1)/(sqrt(kappa)+1))**k as in CG` |
| 1429 | `9b06d48f` | `Row` | `Deflation and coarse-space deflated CG` | `project out the span of approximate small eigenvectors W: x = W*(W**T A W)**(-1)*W**T b + CG on the projected system; effective condition number becomes lambda_(k+1)/lambda_max` |
| | | | **Mixed precision and iterative refinement** | |
| 1430 | `3a8aa8b0` | `Row` | `Classical iterative refinement` | `x <- x + solve(LU_low, b - A*x computed in high precision); converges when cond(A)*u_low < 1 with contraction about cond*u_low per step, limiting backward error about u_high and forward error about cond*u_residual + u_high; measured Hilbert 4 24-bit LU: 4.4e-4, 3.9e-8, 3.7e-12` |
| 1431 | `2ff13fd0` | `Row` | `Iterative refinement failure criterion` | `cond*u_low >= 1 gives non-convergence: Hilbert 8 with 24-bit LU diverged (error 5.2 then 6.0); remedy is GMRES-IR` |
| 1432 | `0f8b3bb7` | `Row` | `GMRES-IR (Carson-Higham)` | `three precisions (factorization u_f, working u, residual u_r): solve the correction by GMRES preconditioned with the low-precision LU; the preconditioned operator has condition about 1 + (cond*u_f)**2, so GMRES converges in a few iterations even where classical refinement (needing cond*u_f < 1) is on the edge; the LU can be computed in half or single precision with a double-precision target` |
| 1433 | `dbbf1be6` | `Row` | `Three-precision refinement accuracy law` | `limiting forward error about u_r*cond(A,x) + u; residual precision more than the working precision is what buys accuracy (extra precision residual, Wilkinson)` |
| 1434 | `93f0232b` | `Row` | `Fixed-point residual in extended arithmetic` | `compute r = b - A*x with FMA-compensated dot products or double-double so the residual is exact enough; essential to reduce error below cond*u` |
| | | | **Randomized least squares and sketching** | |
| 1435 | `2c066da9` | `Row` | `Blendenpik` | `sketch S*A with a fast transform (randomized Hadamard or DCT with sampling) of size about 4n x n, QR of the sketch gives R with cond(A*R**(-1)) = O(1), then LSQR in about 20 to 30 iterations; cost O(m*n*log m + n**3), beats LAPACK QR by factor 3 to 4 for m >> n; fails if A highly coherent without the randomized mixing` |
| 1436 | `4a28a100` | `Row` | `LSRN` | `Gaussian sketch of 1.5*n to 2*n rows, SVD of the sketch gives preconditioner N = V*Sigma**(-1), iteration count independent of cond (about 100 iterations for 1e-14 with Chebyshev semi-iteration needing no inner products); suits distributed memory and sparse or rank-deficient A` |
| 1437 | `33ebdbc0` | `Row` | `Sketch-and-solve with subspace embedding` | `solve min norm(S*(A*x - b)) with S an epsilon-subspace embedding (CountSketch O(nnz(A)) with s = O(n**2/eps**2) rows, SRHT O(m*n*log s) with s = O(n*log n/eps**2)); returns (1+eps)-approximate residual norm; use as a start for iterative refinement` |
| 1438 | `0ffaebf3` | `Row` | `Iterative Hessian sketch` | `for min over constrained x, update x with Hessian sketch (S*A)**T(S*A) and exact gradient; linear convergence with ratio about eps and logarithmic number of iterations` |
| 1439 | `392d1de5` | `Row` | `Sketched preconditioning for CG on kernels (Nystrom PCG)` | `randomized Nystrom approximation of the kernel matrix as preconditioner for (K + mu*I) (Frangella-Tropp-Udell); iteration count depends on effective dimension not size` |
| 1440 | `c8e86204` | `Row` | `Randomized Kaczmarz and coordinate descent` | `x <- x + (b_i - a_i.x)/norm(a_i)**2*a_i with row i sampled proportional to norm(a_i)**2 (Strohmer-Vershynin): expected error contraction 1 - 1/(cond_F**2) per step with cond_F = norm(A)_F*norm(A**(-1)); acceleration with momentum and block versions; suited for huge consistent systems` |
| | | | **Regularization of ill-posed solves** | |
| 1441 | `41baf8c1` | `Row` | `Tikhonov` | `min norm(A*x - b)**2 + lambda**2*norm(x)**2 solved by SVD filter f_i = sigma_i**2/(sigma_i**2 + lambda**2); lambda by L-curve corner, GCV minimum, or discrepancy principle norm(A*x_lambda - b) = tau*delta with tau about 1.1` |
| 1442 | `d2399104` | `Row` | `Truncated SVD` | `keep k = number of sigma_i above the noise-induced threshold; bias-variance law: error <= sigma_(k+1) component plus delta/sigma_k; k from discrete Picard plot (abs(u_i.b) vs sigma_i crossing noise plateau)` |
| 1443 | `7b703484` | `Row` | `Landweber iteration` | `x_(k+1) = x_k + omega*A**T*(b - A*x_k), omega < 2/sigma_1**2; semiconvergence: stop by discrepancy; slow (needs about 1/sigma_k**2 steps) so use for huge operators and with Nesterov or Chebyshev acceleration (nu-methods order sqrt)` |
| 1444 | `fdff35ac` | `Row` | `Early-stopped LSQR / CGLS` | `regularization by iteration number acts like TSVD with smoother filter; stop at discrepancy principle or when GCV/ L-curve of the Krylov iterates turns; Hybrid methods (Bjorck) apply Tikhonov to the projected bidiagonal problem` |
| 1445 | `b6850064` | `Row` | `Total variation and sparsity regularization` | `min norm(A*x - b)**2/2 + lambda*TV(x) or lambda*norm(x)_1 by ADMM, Chambolle-Pock or FISTA (O(1/k**2)); fallback when the solution is piecewise smooth or sparse and Tikhonov blurs` |
| 1446 | `571c2324` | `Row` | `Discrepancy and GCV parameter selection` | `GCV: minimize n*norm((I - A_lambda)*b)**2/trace(I - A_lambda)**2; can fail with correlated noise and has a flat minimum; L-curve can fail for smooth exact solutions` |


#### P08.C11 Polynomial Systems - Algebraic and Certified Methods  (leaves 1447..1465, 19 leaves)

| ord | key | kind | expression | algorithm, order, cost, failure |
|---:|:---|:---|:---|:---|
| | | | **Elimination** | |
| 1447 | `b207a2d3` | `Row` | `Groebner basis F4 and F5` | `Buchberger replaced by linear algebra on Macaulay-type matrices (F4: symbolic preprocessing then sparse row reduction; F5: signatures avoid all zero reductions for regular sequences); degree of regularity d_reg governs cost: complexity about C(n + d_reg, n)**omega; generic zero-dimensional systems reach degree at most sum(d_i - 1) + 1` |
| 1448 | `f18fe951` | `Row` | `Groebner by FGLM change of order` | `compute degrevlex basis (cheap) then convert to lex or shape position by linear algebra on the quotient of dimension D: O(n*D**3) (Faugere-Gianni-Lazard-Mora), Sparse-FGLM improves to O(D*(nnz))` |
| 1449 | `c8ea842f` | `Row` | `Modular and probabilistic Groebner` | `compute modulo several primes with the same leading-term set, CRT and rational reconstruction; verify by certificate or one prime check; avoids coefficient swell (intermediate coefficient size can reach thousands of digits)` |
| 1450 | `334f7178` | `Row` | `Rational univariate representation (RUR)` | `x_1..x_n as rational functions of one variable t through a single separating element: roots of f(t) = 0 gives all solutions; Rouillier algorithm, certified; the standard bridge from Groebner to numerical or isolating solutions` |
| 1451 | `31c36752` | `Row` | `Resultants (Sylvester, Bezout, Macaulay)` | `Res(f,g) in x vanishes iff common root (or leading coefficients both vanish); degree of the univariate eliminant up to the product of degrees; extraneous roots from leading-coefficient vanishing; Sylvester matrix size deg f + deg g; use subresultant PRS for exactness` |
| 1452 | `e2132787` | `Row` | `Sparse (u-) resultant and hidden variable` | `treat n-1 variables as parameters, matrix of size equal to the mixed volume; eigenvalue problem gives all roots at once; hidden-variable form turns a bivariate system into a polynomial eigenvalue problem solved by QZ` |
| 1453 | `8cd8b896` | `Row` | `Macaulay matrix eigenvalue method (Stetter, Mourrain, Dreesen)` | `build the Macaulay matrix up to degree d, null space gives the quotient ring basis, multiplication matrices M_x_i commute and their joint eigenvectors give the solutions; cost O(D**3) with D the number of solutions; numerical rank decision at degree d is the fragile step` |
| 1454 | `c0c17aba` | `Row` | `Border basis and normal-form methods` | `stable replacement for Groebner bases under perturbation: choose an order ideal of monomials by pivoting QR, multiplication tables from border prefixes; avoids leading-term instability` |
| 1455 | `0742afe4` | `Row` | `Triangular decomposition (Wu, Lazard, regular chains)` | `decompose V(F) into triangular sets with saturation (Kalkbrener, Moreno Maza); gives geometric dimension information and equidimensional components of positive dimension` |
| 1456 | `fb9e1d80` | `Row` | `Numerical algebraic geometry (witness sets)` | `represent each irreducible component by a generic linear slice and its points; compute by homotopy, decompose by monodromy and trace test; the only practical method for positive-dimensional components of large systems` |
| | | | **Certified and real solving** | |
| 1457 | `d9788726` | `Row` | `Interval Krawczyk subdivision for systems` | `evaluate K(X) on boxes, discard if K(X) disjoint from X, report if K(X) in interior(X) (unique solution), else bisect widest component; exponential cost in dimension but with preconditioner Y = J(m)**(-1) quadratic convergence of enclosures; certified` |
| 1458 | `51e7f1c8` | `Row` | `Rump verifylss / Newton-Kantorovich verification` | `given approximate solution x_a and approximate inverse R, compute rigorous bounds: if norm(I - R*A) < 1 in a verified sense then solution exists within norm(R*r)/(1 - norm(I - R*A)); verified solve costs about 3 to 5 times a plain solve` |
| 1459 | `5f3ea700` | `Row` | `Certified path tracking (Beltran-Leykin, Duff-Hill-Jensen-Lee-Leykin-Sommars)` | `track solution paths with step size from Smale alpha-theory or Krawczyk so that the path is provably not crossed or lost; costs a factor 2 to 10 over uncertified tracking` |
| 1460 | `a311b466` | `Row` | `Real root counting via signature` | `number of real solutions of a zero-dimensional ideal equals signature of the trace form (Hermite quadratic form); the rank gives distinct complex solutions; computed from the quotient algebra multiplication matrices` |
| 1461 | `6069772f` | `Row` | `Cylindrical algebraic decomposition (Collins; Brown projection)` | `project with discriminants, resultants and leading coefficients, lift cell by cell; doubly exponential 2**(2**n) worst case; use for n <= 4 with small degrees; alternatives: virtual term substitution, quantifier elimination by real roots (Weispfenning), cylindrical algebraic coverings` |
| 1462 | `d3f1d52e` | `Row` | `Positivstellensatz and SOS relaxations` | `certify no real solution or find one by solving a semidefinite program on the moment matrix (Lasserre hierarchy), extract points by flat-extension and Henrion-Lasserre; practical to about 10 variables of low degree` |
| 1463 | `a0b01c10` | `Row` | `Real solving by critical points` | `solve min norm(F)**2 via critical points of generic projections or distance functions (Safey El Din-Schost), probabilistic algorithms of complexity polynomial in D**n; used when the complex solution count explodes but real are few` |
| 1464 | `54b9100c` | `Row` | `Bezout and BKK bounds` | `total number of isolated complex solutions <= prod d_i (Bezout), <= mixed volume of Newton polytopes (Bernstein-Kushnirenko-Khovanskii), for generic coefficients exact; nonzero solutions count in (C*)**n` |
| 1465 | `dd4a2551` | `Row` | `Trace test for completeness` | `sum of the solutions of a pencil of generic parallel slices is linear in the offset; deviation from linearity measures a missing solution; certifies that a monodromy-found set of witness points is complete` |


#### P08.C12 Transcendental Equations - Special Function and Series Fallbacks  (leaves 1466..1486, 21 leaves)

| ord | key | kind | expression | algorithm, order, cost, failure |
|---:|:---|:---|:---|:---|
| | | | **Closed-form via special functions** | |
| 1466 | `fd9883be` | `Row` | `Lambert W by Halley with asymptotic start` | `solve w*e**w = x: w ~ ln x - ln ln x + ln ln x/ln x (large x), branch point series w = -1 + p - p**2/3 + 11*p**3/72 - 43*p**4/540 with p = sqrt(2*(e*x + 1)) near x = -1/e; Halley iteration w - (w*e**w - x)/(e**w*(w+1) - (w+2)*(w*e**w - x)/(2*w + 2)) cubic, 2 to 3 steps to double precision (Corless et al.; Fritsch iteration is the same)` |
| 1467 | `67c0d921` | `Row` | `Lambert W k = -1 branch` | `x in [-1/e, 0): start from branch point series with p = -sqrt(2*(e*x+1)) or from ln(-x) - ln(-ln(-x)); conditioning blows up at x = -1/e (condition number about 1/sqrt(1 + e*x)), so two nearby real roots exist and accuracy is limited to sqrt(eps) in x near the branch point` |
| 1468 | `6350626a` | `Row` | `Equations a*x + b = c*e**(d*x)` | `solution x = -b/a - (1/d)*W(-(d*c/a)*e**(-d*b/a)); complex-valued W branches give all roots; the real condition is the argument above -1/e` |
| 1469 | `b40625fb` | `Row` | `Generalized Lambert W (r-Lambert, Mezo-Baricz)` | `solve e**(-c*x) = a_0*(x - r_1)*(x - r_2) type via the 2-parameter generalization; no elementary closed form, use Newton from the asymptotic start` |
| 1470 | `8a68cc92` | `Row` | `Kepler equation E - e*sin E = M` | `start E_0 = M + e*sin M (or the Danby cubic start M + 0.85*e), then Danby-Burkardt order-4 or order-5 Halley-type iteration; near parabolic limit (e -> 1, M -> 0) use the Mikkola cubic substitution or a series in M**(1/3); 2 to 3 iterations to 1e-15 for all e < 1; fixed-point E = M + e*sin E converges only linearly with factor e` |
| 1471 | `37b7f9d3` | `Row` | `Hyperbolic Kepler e*sinh H - H = M` | `start H_0 = asinh(M/e) for large M, ln(2*M/e + 1.8) for very large; Halley cubic; same near-parabolic care` |
| 1472 | `67d86e32` | `Row` | `Kepler series reversion (Lagrange)` | `E = M + sum_(n>=1) (2/n)*J_n(n*e)*sin(n*M) (Bessel series of Kepler); converges for e < 0.6627434 (Laplace limit)` |
| 1473 | `307d8334` | `Row` | `Series reversion (Lagrange inversion)` | `for y = f(x) = a_1*x + a_2*x**2 + ... with a_1 != 0 the inverse has coefficient [y**n] x = (1/n)*[x**(n-1)]*(x/f(x))**n; computed in O(n**2) with the Brent-Kung O(n log n) variants; radius of convergence is limited by the nearest critical value of f` |
| 1474 | `10bfd66d` | `Row` | `Newton on a Pade approximant` | `replace f by its [m/m] Pade p/q around x0 and solve p(x) = 0 (rational function roots), cubic or higher order; Halley is the [1/1] case; Pade root iteration of order 2m+1 when each step re-expands` |
| 1475 | `674ba52e` | `Row` | `Inverse function by Newton or series in complex arithmetic` | `for the inverse of an analytic f, run the Taylor-based iteration x_(k+1) = x_k + sum of the Taylor coefficients of f**(-1) at f(x_k) of order d; Taylor-mode AD gives order d+1 with cost O(d**2)` |
| 1476 | `267520bd` | `Row` | `Fixed-point form conversions` | `rewrite f(x) = 0 as x = g(x) with abs(g') < 1 by solving the dominating term (e.g. x = ln(c/x) vs x = c*e**(-x)): choose the form whose derivative modulus is smaller at the root; the speed is determined by abs(g'(r))` |
| 1477 | `a0b569bc` | `Row` | `Contour-integral root finding (Delves-Lyness, Kravanja-Van Barel)` | `count zeros in a region by (1/(2*pi*i))*oint f'/f dz (argument principle by trapezoid rule, exponential convergence on analytic contours) and recover zeros from formal orthogonal polynomials built on the moments s_k = (1/(2*pi*i))*oint z**k*f'/f dz; cost N evaluations of f and f' per contour, handles analytic functions like zeta zeros` |
| 1478 | `6ff35b98` | `Row` | `Argument principle winding check` | `integrate arg f along the boundary with step control so each step changes arg by under pi/2; total change divided by 2*pi equals number of zeros minus poles inside; fails if f has a zero on the contour or the step misses a fast winding` |
| 1479 | `b8230972` | `Row` | `Chebyshev approximation and eigenvalue roots` | `for analytic f on an interval, degree N Chebyshev expansion with N from coefficient decay, roots by colleague matrix eigenvalues (stable O(N**3)); accuracy about eps*norm(f) in the absolute sense, relative loses digits when f has huge dynamic range` |
| 1480 | `91f72dac` | `Row` | `Roots of zeta and L-functions (Riemann-Siegel with Newton)` | `Z(t) real on the critical line, sign changes of Z give the zeros; refine by Brent then Newton with Riemann-Siegel evaluation, cost O(sqrt(t)) per value; Odlyzko-Schonhage evaluates many values at once by FFT-based multipoint summation` |
| 1481 | `5a42880e` | `Row` | `Eigenvalue-based transcendental solving (Newton in nonlinear eigenproblem)` | `T(lambda)*v = 0 by Newton on the augmented system [T(lambda)*v; u.v - 1] or by contour integral methods (Beyn) with probing matrix; rational interpolation AAA/NLEIGS for entire problems` |
| | | | **Asymptotic starts** | |
| 1482 | `6aec94e9` | `Row` | `Large-argument starts for transcendental roots` | `roots of tan x = x: x_n ~ (n + 1/2)*pi - 1/((n + 1/2)*pi) - ...; roots of J_0: McMahon expansion j_(0,n) ~ beta + 1/(8*beta) - 31/(384*beta**3), beta = (n - 1/4)*pi; Newton from these starts reaches double precision in 1 to 2 steps` |
| 1483 | `8e2e7d46` | `Row` | `Interlacing and spacing starts` | `zeros of Sturm-Liouville eigenfunctions interlace and are asymptotically equispaced; use the Prufer angle theta' = ... integration to count zeros to a given x (Prufer transformation) and bracket the n-th by theta = n*pi` |
| 1484 | `b2b868d9` | `Row` | `Equations x*ln x = c and x**x = c` | `x*ln x = c gives x = c/W(c); x**x = c gives x = ln c / W(ln c); for c < e**(-1/e) there is no real root, between exp(-1/e) and 1 two real roots (branches W_0 and W_-1)` |
| 1485 | `b7a0fc8c` | `Row` | `Trigonometric polynomial equations` | `write z = e**(i*x) to get a polynomial of degree 2n in z, roots on the unit circle are real solutions; use companion eigenvalues, accuracy loss near coincident roots (double roots at tangent points)` |
| 1486 | `f7567811` | `Row` | `Equations with dominant-balance asymptotics` | `for a*x**n = c*e**x style balances apply iterative substitution x_(k+1) = ln(a*x_k**n/c), which converges like log iterates and gives a few digits; follow with Newton` |


#### P08.C13 Diophantine, Modular and Lattice Methods  (leaves 1487..1503, 17 leaves)

| ord | key | kind | expression | algorithm, order, cost, failure |
|---:|:---|:---|:---|:---|
| | | | **Lattice reduction** | |
| 1487 | `d94e81e8` | `Row` | `LLL algorithm` | `basis b_i with Gram-Schmidt mu_ij and delta = 0.99: size-reduce abs(mu) <= 1/2, swap when delta*norm(b_k*)**2 > norm(b_(k+1)* + mu*b_k*)**2; terminates in O(n**2 log B) swaps, first vector within 2**((n-1)/2) of the shortest; practice gives about 1.02**n` |
| 1488 | `46aedbb7` | `Row` | `BKZ and progressive BKZ` | `block size beta enumerations or sieves inside blocks, approximation factor about gamma_beta**(n/(2*(beta-1))), root Hermite factor about 1.011 at beta = 60 and 1.009 at beta = 100; cost 2**(0.292*beta) with sieving` |
| 1489 | `4933b302` | `Row` | `Fincke-Pohst and Schnorr-Euchner enumeration` | `closest vector or shortest vector exact by depth-first enumeration with pruning (extreme pruning by Gama-Nguyen-Regev), cost 2**(O(n log n)) worst case but fast for n <= 60` |
| 1490 | `eb896736` | `Row` | `Integer relation PSLQ and LLL-based` | `find integer vector m with m.x = 0 for real vector x (PSLQ of Ferguson-Bailey); needs precision about n*log10(max abs m) digits, otherwise reports a false relation; use to guess algebraic numbers and closed forms` |
| 1491 | `8420337b` | `Row` | `Knapsack and subset-sum by lattice (Lagarias-Odlyzko)` | `encode a_1..a_n, S in a lattice, LLL finds the 0/1 solution when density d = n/log2(max a) < 0.9408 (CJLOSS); fails at higher density` |
| 1492 | `0a376ac7` | `Row` | `Linear Diophantine systems by Hermite or Smith normal form` | `A*x = b over Z solvable iff the Smith invariants divide the transformed b; HNF by modular determinant methods (Domich-Kannan-Trotter) in polynomial time; solution lattice basis by LLL to keep entries small` |
| 1493 | `ef5693c3` | `Row` | `Coppersmith small roots` | `find all x_0 < N**(1/d) with f(x_0) = 0 mod N for monic degree d by an LLL on shifts x**i*f**j*N**(m-j); bound improved to N**(beta**2/d) for roots modulo a divisor of size N**beta; used for partial knowledge attacks` |
| 1494 | `a0d7a016` | `Row` | `Pell equation x**2 - D*y**2 = 1` | `continued fraction of sqrt(D) gives the fundamental solution as the convergent at the period end (or twice that when period odd); solution size can be exp(sqrt(D)), so output as the regulator or in compact (product) form; Buchmann subexponential algorithm with the answer in compact representation` |
| 1495 | `66ec5e84` | `Row` | `Index calculus and sieving for discrete logs` | `subexponential L_p[1/3, c] with the number field sieve for prime fields; Pohlig-Hellman splits by prime factors of group order cost O(sum e_i*(log n + sqrt(p_i))); Pollard rho O(sqrt(q)) with negligible memory` |
| | | | **Hensel and p-adic** | |
| 1496 | `a7840250` | `Row` | `Hensel lifting (linear and quadratic)` | `lift a simple root of f mod p to mod p**(2**k) by x <- x - f(x)*(f'(x))**(-1) mod p**(2**(k+1)); order 2 in the p-adic sense; for factor lifting of polynomials use quadratic Hensel with Bezout cofactors; needs f'(x_0) invertible mod p (else use Newton polygon branching and Hensel-Gauss)` |
| 1497 | `6c3c2810` | `Row` | `Zassenhaus factorization and van Hoeij` | `factor mod p, lift to p**k beyond the Mignotte bound, recombine factor subsets; Zassenhaus exponential in the number of modular factors, van Hoeij LLL-based recombination polynomial` |
| 1498 | `fa0bd558` | `Row` | `p-adic linear solving (Dixon lifting)` | `solve A*x = b over Q by x = x_0 + p*x_1 + ... with A**(-1) mod p computed once and rational reconstruction at the end; cost O(n**3) for the single inverse mod p plus O(n**2) per lifted digit, with intermediate sizes bounded by the answer rather than by fraction-free elimination growth` |
| 1499 | `6f756afe` | `Row` | `Chinese remaindering (CRT) with early termination` | `combine modular images by Garner mixed radix; stop when the reconstructed value stabilises under additional primes (probabilistic, error chance about 1/p per extra prime)` |
| 1500 | `92f8b126` | `Row` | `Rational reconstruction (Wang, extended Euclid)` | `from r mod m find a/b with abs(a) <= N, 0 < b <= D, 2*N*D < m: stop the Euclid remainder sequence when remainder < N; unique, and used at the end of every modular algorithm` |
| 1501 | `f94058d4` | `Row` | `Newton polygon of a p-adic polynomial` | `the valuations of the roots are the negatives of the slopes of the lower convex hull of (k, v_p(a_k)); gives the number of roots in Q_p of each valuation and the starting data for Hensel` |
| 1502 | `80bcf00c` | `Row` | `Quadratic and cubic congruences (Tonelli-Shanks, Cipolla, Hensel)` | `sqrt mod prime p: p mod 4 = 3 gives a**((p+1)/4); general Tonelli-Shanks O(log**2 p) with a non-residue; modulo prime powers lift by Hensel; composite moduli via CRT with factoring cost` |
| 1503 | `e1cc7e3e` | `Row` | `Frobenius coin problem` | `for coprime a_1..a_k the largest non-representable number found by the Dijkstra on residues mod a_1 (round-robin algorithm of Bocker-Liptak) in O(k*a_1); k = 2 gives a*b - a - b` |


#### P08.C14 Inequalities, Optimization-Based Solving and Embedded Solving  (leaves 1504..1523, 20 leaves)

| ord | key | kind | expression | algorithm, order, cost, failure |
|---:|:---|:---|:---|:---|
| | | | **Inequalities and feasibility** | |
| 1504 | `bb0ebc34` | `Row` | `Polynomial inequality by sign-chart on isolated roots` | `isolate real roots of p (VCA or Sturm), evaluate sign of p at rational points between consecutive roots, report intervals; exact output uses algebraic-number endpoints with isolating intervals` |
| 1505 | `dab20fc2` | `Row` | `Linear inequality systems by Fourier-Motzkin and simplex` | `Fourier-Motzkin eliminates a variable at doubly exponential worst-case growth of constraints; use dual simplex or interior point (O(sqrt(n)*log(1/eps)) Newton steps) to decide feasibility and return a Farkas certificate on infeasibility` |
| 1506 | `87faa135` | `Row` | `Nonlinear inequalities by interval constraint propagation` | `contract the box by HC4-revise forward-backward evaluation, bisect, classify boxes as inside (all constraints certainly satisfied), outside (one certainly violated) or boundary; yields inner and outer paving with volume bounds` |
| 1507 | `4a518c8f` | `Row` | `Sum-of-squares certificates for polynomial inequalities` | `p >= 0 on R**n if p = sum q_i**2, found by an SDP with Gram matrix in the monomial basis of half degree; not all nonnegative p are SOS (Motzkin polynomial x**4*y**2 + x**2*y**4 - 3*x**2*y**2 + 1 is the standard counterexample); on semialgebraic sets use Putinar certificates with multiplier SOS` |
| 1508 | `0dc5a568` | `Row` | `Equation solving as least squares or merit function` | `minimize norm(F)**2 with trust region or L-BFGS; a nonzero minimum certifies local infeasibility; combine with multistart (Latin hypercube, 20 to 200 starts) for global search` |
| 1509 | `4d056299` | `Row` | `Complementarity (LCP) by Lemke and semismooth Newton` | `w = M*z + q, w,z >= 0, w.z = 0: Lemke pivoting terminates for copositive-plus M; Fischer-Burmeister smoothing phi(a,b) = sqrt(a**2+b**2) - a - b with Newton gives locally quadratic convergence` |
| 1510 | `5ce3d66c` | `Row` | `KKT systems by active-set, interior point or SQP` | `active set guesses with working-set updates (finite for convex QP), primal-dual interior point with Mehrotra predictor-corrector (typical 10 to 40 iterations independent of size), SQP with BFGS and filter line search; failure: degenerate constraints, linear dependence of gradients (LICQ fails), nonconvexity` |
| 1511 | `60365452` | `Row` | `Proximal methods for nonsmooth equations` | `root of 0 in A(x) + B(x) (monotone operators) by Douglas-Rachford, forward-backward, ADMM; O(1/k) in general, linear with strong monotonicity and Lipschitz, accelerated O(1/k**2) for smooth parts (FISTA, Nesterov)` |
| 1512 | `567d0351` | `Row` | `Global optimization to certify no root` | `branch and bound with McCormick or alpha-BB convex underestimators of norm(F)**2; if the global lower bound exceeds tol then no root in the box; complete solvers: BARON, Couenne, interval GlobSol` |
| | | | **ODE and DAE embedded solving** | |
| 1513 | `afdc4fe8` | `Row` | `Boundary value problems by shooting` | `solve the algebraic equation of the end residual R(s) = g(y(b; s)) = 0 with Newton using the variational sensitivities (state augmentation); unstable for growing modes: use multiple shooting with continuity conditions; condition grows like exp(lambda*(b-a)) for single shooting` |
| 1514 | `b2fe5c13` | `Row` | `Collocation and finite-difference BVP with continuation` | `Gauss-Legendre or Lobatto collocation on an adaptive mesh, damped Newton with banded Jacobian; stiff singular perturbations require continuation in epsilon and mesh adaptation` |
| 1515 | `eff405c5` | `Row` | `Steady states by pseudo-transient continuation (Kelley-Keyes)` | `solve F(u) = 0 by implicit Euler on du/dt = -F(u) with timestep dt_k = dt_0*norm(F_0)/norm(F_k) (switched evolution relaxation), which converges to Newton at the end; globalization for stiff PDE steady states` |
| 1516 | `db529ff9` | `Row` | `DAE index reduction and consistent initialization` | `differentiate constraints until an ODE results (Pantelides algorithm for structural index reduction, dummy derivatives); initial values solved from the algebraic equations by Newton to consistent states before integrating` |
| 1517 | `f88a6467` | `Row` | `Implicit solve inside integrators (Radau, BDF)` | `stage equations by simplified Newton with the same Jacobian for all stages (decoupled by the eigendecomposition of A for Radau IIA 3 stages), iteration count monitored by the contraction rate theta < 0.5 test; failure to converge triggers step reduction` |
| 1518 | `0131923d` | `Row` | `Newton on implicit layers and deep equilibrium models` | `z* = f(z*, x) found by Anderson or Broyden with m = 5 to 30, backward by the implicit function theorem solve (I - df/dz).T*v = grad (no unrolling), memory O(1) in depth; failure when the Jacobian spectral radius is near or above 1 (non-contractive)` |
| 1519 | `aaee8987` | `Row` | `Eigenvalue-embedded solving` | `polynomial or rational equations as eigenvalue problems (companion, Macaulay, colleague, Bezout-matrix pencils) so that a dense or Krylov eigen-solver is the only primitive; mix with deflation and balancing` |
| 1520 | `8eeb8cd1` | `Row` | `Method of lines for functional equations` | `Volterra and Fredholm integral equations discretized by Nystrom (Gauss-Legendre of order p gives error O(h**(2p)) for smooth kernels) and then solved with the linear system tools above; Abel and weakly singular kernels use product integration or Galerkin with graded meshes` |
| 1521 | `85ec5f43` | `Row` | `Matrix equations by Krylov and low-rank methods` | `Sylvester and Lyapunov A*X + X*B = C: Bartels-Stewart O(n**3) (Schur form), large sparse with low-rank C: ADI iteration with optimal Wachspress shifts (linear rate with log(kappa)**2 iterations) or rational Krylov; Riccati by Newton (Kleinman) with a Lyapunov solve per step, order 2` |
| 1522 | `2ae26d0f` | `Row` | `Stochastic and sample-based solving` | `randomized restarts, simulated annealing or CMA-ES for non-smooth residuals; standard error 1/sqrt(N) is not a root certificate; always finish with a deterministic local solver and a check of the residual` |
| 1523 | `477ce7d2` | `Row` | `Differentiable root solving (implicit differentiation)` | `for x*(p) with F(x*, p) = 0: dx*/dp = -F_x**(-1)*F_p, one extra linear solve at the converged point; reuse the factorization from the last Newton step; failure when F_x is singular (bifurcation)` |


#### P08.C15 Stopping Criteria, Orders, Costs and Failure Diagnostics  (leaves 1524..1543, 20 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Stopping and error control** | |
| 1524 | `d5d34648` | `Row` | `Mixed absolute-relative stopping` | `stop when abs(x_(k+1) - x_k) <= atol + rtol*abs(x_(k+1)) and the residual satisfies abs(f) <= ftol*(scale of f); with atol = 0 never stop at the root 0; combine with a maximum evaluation count` |
| 1525 | `9015e864` | `Row` | `Error estimate from the last step` | `for order p convergence the error after step k is about abs(x_(k+1) - x_k) when p >= 2 (quadratically convergent, next error is the square), and abs(x_(k+1) - x_k)*q/(1 - q) for linear rate q; estimate q from three iterates` |
| 1526 | `d17cd816` | `Row` | `Achievable accuracy floor` | `the computed root of f with evaluation error delta_f and slope f' has error about delta_f/abs(f'(r)) (relative cond), for a root of multiplicity m about (delta_f/abs(f**(m)/m!))**(1/m): double root with 1e-16 residual noise only gives about 1e-8` |
| 1527 | `4802224b` | `Row` | `Residual versus error (fallback)` | `small residual does not imply small error when abs(f') is small or the system is ill-conditioned: forward error <= cond*backward error; always report cond estimate with the solution` |
| 1528 | `6683380e` | `Row` | `Newton step-size test` | `declare convergence only if norm(dx_k) <= tol and the previous step satisfied norm(dx_(k-1)) <= sqrt(tol)*scale, so that the quadratic regime is confirmed and the next error is below tol` |
| 1529 | `5bee3187` | `Row` | `Divergence and stagnation detectors` | `abort when norm(F) rises for 3 consecutive accepted steps, when the step norm exceeds 1e3 times the initial bracket, when two iterates repeat (cycle) or when the line-search factor falls below 2**-30` |
| 1530 | `90e6f0c7` | `Row` | `Singular Jacobian detector` | `rcond(J) < 10*n*eps from the factorization or smallest pivot ratio; respond by Levenberg-Marquardt regularization, deflation (root of multiplicity) or pseudo-arclength continuation (fold)` |
| 1531 | `77dd00de` | `Row` | `Order laws summary` | `bisection 1 (factor 1/2), regula falsi 1 (one-sided), Illinois 1.442, secant 1.618, Brent and IQI up to 1.839, TOMS 748 efficiency 1.6686, Newton 2, Halley 3, Householder d+1, Aberth 3, Jenkins-Traub 2.618, Ostrowski 4, Broyden superlinear, Anderson multisecant superlinear, Picard linear with ratio abs(g')` |
| 1532 | `087a0bea` | `Row` | `Cost per iteration summary` | `Newton dense system O(n**3) factor plus O(n**2) solve, Broyden O(n**2), limited-memory Broyden O(m*n), JFNK O(k_GMRES*cost(F)), Aberth O(n**2) (O(n log n) with fast summation), companion QR O(n**2) to O(n**3), Groebner F5 exponential in d_reg` |
| 1533 | `10ad7d53` | `Row` | `Failure atlas of scalar solvers` | `Newton: flat start, oscillating cycle (x**3 - 2*x + 2 from 0 cycles between 0 and 1), cusp; secant: f_k = f_(k-1); regula falsi: one-sided stall; Brent: slow only through bisection steps but terminates; interval Newton: extended division by an interval holding zero; Halley: 2*f'**2 = f*f''; Steffensen: large abs(f)` |
| 1534 | `249a35fa` | `Row` | `Newton cycle example` | `f(x) = x**3 - 2*x + 2 with x_0 = 0 gives x_1 = 1, x_2 = 0, ... a period-2 cycle (exact in rational arithmetic); the damped or bracketed version converges to the root -1.7693` |
| 1535 | `24bf24eb` | `Row` | `Failure atlas of systems solvers` | `Newton: singular J at the solution (linear convergence) or at an intermediate iterate (huge step); Broyden: loss of rank in the update (restart); Anderson: rank-deficient residual history; LM: mu stuck high at saddle; homotopy: path to infinity or singular endpoint (use endgame), JFNK: nonsmooth F, missing preconditioner` |
| 1536 | `7458b36c` | `Row` | `Failure atlas of linear solvers` | `LU: large growth factor, zero pivot at singularity (rcond check); CG: indefinite or non-symmetric A; GMRES(m): stagnation for non-normal matrices, restart length too small; BiCGSTAB: breakdown when omega near 0; ILU: unstable triangular solves, negative pivots; AMG: anisotropy, indefiniteness; refinement: cond*u_low >= 1` |
| 1537 | `e7984802` | `Row` | `Test-set protocol for a solver choice` | `run the candidate solvers on (a) the problem with the data perturbed by 1e-10 relative, (b) a different start or shifted bracket, (c) in higher precision; if the answers agree to the claimed digits adopt the result, else report the conditioning` |
| 1538 | `24aef2de` | `Row` | `Two-method verification` | `compare a root from Newton with an independent bracketing or interval enclosure; for polynomials compare Aberth roots with companion eigenvalues, and check sum and product of roots (Vieta) against the coefficients to within n*eps` |
| 1539 | `29cd7c0a` | `Row` | `Interval-certified results` | `return [lo,hi] with a proof (interval Newton contraction, Krawczyk, Rump verification, Sturm count equal to the number of isolating intervals); width reaches about 2*eps*abs(root) for well-conditioned simple roots and eps**(1/m) for multiplicity m` |
| 1540 | `ae02761e` | `Row` | `Floating-point guard digits for solvers` | `evaluate the residual in double-double or compensated arithmetic (u**2) while iterating in double; the converged root then has error about cond*u**2 + u not cond*u; costs about 11 to 20 times a plain evaluation only for the residual` |
| 1541 | `e274b254` | `Row` | `Termination on the backward error for linear systems` | `stop an iterative solver when norm(r) <= tol*(norm(A)*norm(x) + norm(b)) (normwise backward error) rather than relative residual norm(r)/norm(b), which can be too strict or too weak when norm(A)*norm(x) >> norm(b)` |
| 1542 | `610f96f1` | `Row` | `Preconditioner selection diagnostic` | `SPD: try IC(0) or AMG, observe CG iterations about sqrt(kappa); non-symmetric: ILUT(p=30, tau=1e-4) plus GMRES(30); if iterations exceed 3*sqrt(n) escalate to multigrid or a direct factor; if the setup memory exceeds 20 times nnz(A) use a sparse approximate inverse or polynomial preconditioner` |
| 1543 | `38a104bb` | `Row` | `Precision-escalation ladder` | `single, double, double-double (u about 1e-32), quad-double (1e-64), arbitrary precision with interval tracking; escalate when the condition estimate says cond*u > 0.1 or when two precisions disagree in the leading digits` |


# 17. REGENERATION
Rebuild `.vsol` from `solve.md` whenever the embedded SHA-256 (§16.3) changes.
