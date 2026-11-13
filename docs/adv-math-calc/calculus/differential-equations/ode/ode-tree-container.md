# ODE TREE CONTAINER — `ODETree` (`$std::tree::ode`) : A FROZEN, ASYNC-ACCESSIBLE ORDINARY DIFFERENTIAL EQUATION & SOLUTION TREE OVER `ode.md`

- **NOTE**: New **sub-namespace member** `$std::tree::ode` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc/calculus/differential-equations` tree suite.
- **NOTE**: Its leaves are **exactly the 1149 entries** of [`ode.md`](./ode.md) (585 table rows + 564 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given an ordinary differential equation (1st-order, linear n-th order, Frobenius/special-function, system, nonlinear/chaotic, WKBJ, SDE, or fractional), what are its general, particular, and singular solutions, and which existence/stability theorem governs it?"*

```mermaid
flowchart LR
    CAT["ode.md<br/>(1149 entries)"] --> BLD["ODETreeBuilder"] --> VODE[".vode (mmap, CRC32C)"] --> TREE["ODETree"] --> EMIT["ODESolver / FrobeniusEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **13 Parts**, **25 Chapters**, **52 Groups**, **1149 Leaves** (564 rules + 585 rows), **91 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **18886 B (~18.4 KiB)**; Cold (Tier 4) = 16N: 18384 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: ODEKind : u8 { FirstOrder = 0, LinearHigherOrder = 1, SpecialFunctionSL = 2, LinearSystemFloquet = 3, NonlinearChaotic = 4, PainleveIntegrable = 5, AsymptoticWKBJ = 6, StochasticIto = 7, FractionalCaputo = 8 }
$struct: ODELeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: ODEBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: ODELeafCold { u32 eqn_str_off; u32 sol_str_off; u32 source_line; u16 flags; u8 order; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, FROBENIUS/SOLVER EMISSION & `.vode` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`ODEEpochGuard`); `.vode` magic `"VODE"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8251..E8258`)
```vetra
$struct: $state_odetree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_odetree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_odetree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_odetree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_odetree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_odetree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_odetree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "ode_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_odetree_empty;
    $transition: ($from <- &$state_odetree_empty,          $to <- &$state_odetree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_odetree_ingesting; }
    $transition: ($from <- &$state_odetree_ingesting,      $to <- &$state_odetree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_odetree_canonicalizing; }
    $transition: ($from <- &$state_odetree_canonicalizing, $to <- &$state_odetree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_odetree_phf_building; }
    $transition: ($from <- &$state_odetree_phf_building,   $to <- &$state_odetree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_odetree_frozen_ready; }
    $transition: ($from <- &$state_odetree_empty,          $to <- &$state_odetree_mmap_readonly,  $guard <- (vode_opened == true))            { $current_state <- &$state_odetree_mmap_readonly; }
    $transition: ($from <- &$state_odetree_mmap_readonly,  $to <- &$state_odetree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_odetree_corrupted; }
}
$struct: ODERuleNotFound        { u32 code <- 8251u; str error_id <- "E8251"; str head; str message; }
$struct: ODENonUniqueOrSingular { u32 code <- 8252u; str error_id <- "E8252"; u32 leaf; str detail; str message; }
$struct: ODECatalogCorruptError { u32 code <- 8258u; str error_id <- "E8258"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, ODEKind },
    $struct: { ODELeafHot, ODEBranchRecord, ODELeafCold,
               $state_odetree_empty, $state_odetree_ingesting, $state_odetree_canonicalizing, $state_odetree_phf_building, $state_odetree_frozen_ready, $state_odetree_mmap_readonly, $state_odetree_corrupted,
               ODERuleNotFound, ODENonUniqueOrSingular, ODECatalogCorruptError },
    $stmac:  { ode_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`derivatives.md`](../../../grad/derivatives.md), [`integrals.md`](../../../integral/integrals.md), [`laplace-transforms.md`](../../../laplacian/laplace-transforms.md), [`pde.md`](../pde/pde.md), [`ode.md`](./ode.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (1st-Order, Higher-Order Linear, Special Functions, Systems)** | 0 | 41 | 41 |
| P01.C01 | Core ODE Theory, Existence/Uniqueness & Solution Methods | 0 | 12 | 12 |
| P01.C02 | ODE Table | 12 | 41 | 29 |
| **P02** | **NONLINEAR, INTEGRABLE, SINGULAR-PERTURBATION, STOCHASTIC, AND FRACTIONAL ODES** | 41 | 60 | 19 |
| P02.C01 | Advanced ODE Theorems | 41 | 49 | 8 |
| P02.C02 | Advanced ODE Table | 49 | 60 | 11 |
| **P03** | **EXISTENCE, UNIQUENESS, CONTINUATION AND PARAMETER DEPENDENCE** | 60 | 205 | 145 |
| P03.C01 | Existence and Uniqueness Rules | 60 | 89 | 29 |
| P03.C02 | First-Order ODE Extended Table | 89 | 205 | 116 |
| **P04** | **SECOND-ORDER AND HIGHER-ORDER LINEAR THEORY** | 205 | 312 | 107 |
| P04.C01 | Linear ODE Rules | 205 | 244 | 39 |
| P04.C02 | Second-Order Linear Table | 244 | 312 | 68 |
| **P05** | **LINEAR SYSTEMS, MATRIX EXPONENTIAL, FLOQUET AND PHASE PORTRAITS** | 312 | 396 | 84 |
| P05.C01 | Linear System Rules | 312 | 348 | 36 |
| P05.C02 | Phase Portrait and Linear Systems Table | 348 | 396 | 48 |
| **P06** | **SPECIAL-FUNCTION ODES, SERIES AND ASYMPTOTIC METHODS** | 396 | 545 | 149 |
| P06.C01 | Series and Asymptotic Method Rules | 396 | 430 | 34 |
| P06.C02 | Classical Special-Function ODE Table | 430 | 545 | 115 |
| **P07** | **LAPLACE-TRANSFORM METHOD AND STURM-LIOUVILLE THEORY** | 545 | 653 | 108 |
| P07.C01 | Laplace Method for ODE Rules | 545 | 559 | 14 |
| P07.C02 | Laplace Method Table (ODE IVPs) | 559 | 587 | 28 |
| P07.C03 | Sturm-Liouville Rules | 587 | 618 | 31 |
| P07.C04 | Standard Sturm-Liouville Eigenproblem Table | 618 | 653 | 35 |
| **P08** | **NONLINEAR SPECIAL ODES: PAINLEVE, EMDEN-FOWLER, LIENARD AND ELLIPTIC-FUNCTION EQUATIONS** | 653 | 736 | 83 |
| P08.C01 | Nonlinear Special ODE Rules | 653 | 697 | 44 |
| P08.C02 | Special Nonlinear ODE Table | 697 | 736 | 39 |
| **P09** | **STABILITY, BIFURCATION, CHAOS AND NAMED DYNAMICAL MODELS** | 736 | 826 | 90 |
| P09.C01 | Stability and Dynamics Rules | 736 | 779 | 43 |
| P09.C02 | Named Dynamical System Table | 779 | 826 | 47 |
| **P10** | **PHYSICAL AND BIOLOGICAL MODELS WITH CLOSED-FORM SOLUTIONS** | 826 | 893 | 67 |
| P10.C01 | Physical Model Rules | 826 | 893 | 67 |
| **P11** | **DELAY, FRACTIONAL, IMPULSIVE, STOCHASTIC, DAE AND LIE-SYMMETRY METHODS** | 893 | 959 | 66 |
| P11.C01 | Generalized ODE Rules | 893 | 959 | 66 |
| **P12** | **NUMERICAL METHODS FOR ODES** | 959 | 1089 | 130 |
| P12.C01 | Numerical ODE Rules | 959 | 1040 | 81 |
| P12.C02 | Numerical Method Table (Butcher Tableaus and Stability Functions) | 1040 | 1089 | 49 |
| **P13** | **ODES IN MACHINE LEARNING, CONTROL AND ENGINEERING** | 1089 | 1149 | 60 |
| P13.C01 | ML and Control Rules | 1089 | 1149 | 60 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `ode.md`, 1308 lines, SHA-256 `701d13659260b552ab0a2ec0bda8767595be41a3e6746e18bbdd95a0858dc6dd` |
| Table rows parsed | 585 |
| Rule lines parsed | 564 |
| **Leaves emitted below** | **1149** |
| Source pipe-lines accounted for | 644 = 585 rows + 37 group rows + 11 header rows + 11 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1149 of 1149 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (1st-Order, Higher-Order Linear, Special Functions, Systems)  (leaves 0..40)


#### P01.C01 Core ODE Theory, Existence/Uniqueness & Solution Methods  (leaves 0..11, 12 leaves)

> Scope: Exhaustive catalog of ordinary differential equations (ODEs) and their general, particular, and singular solutions: existence/uniqueness (Picard-Lindelof, Peano), first-order (separable, linear, homogeneous, Bernoulli, Riccati, exact, Clairaut, Lagrange, Abel), second/higher-order linear, special-function/Sturm-Liouville ODEs (Bessel, Legendre, Hermite, Laguerre, Chebyshev, Airy, hypergeometric, Mathieu), linear/Floquet systems, nonlinear/chaotic/integrable (Duffing, Van der Pol, Lotka-Volterra, Lorenz, Painleve), singular perturbations (WKBJ, matched asymptotics), stochastic (SDEs), and fractional ODEs.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `cdc72c62` | `Rule` | `General vs Particular vs Singular Solution` | `n-th order ODE general solution has n independent constants C_1..C_n; IVP/BVP fixes particular solution; singular solution is an envelope not in the C-family` |
| 1 | `ca51d293` | `Rule` | `Picard-Lindelof (Cauchy-Lipschitz) Theorem` | `y' = f(x, y) continuous & Lipschitz in y near (x_0, y_0) => unique local solution` |
| 2 | `28c8b1be` | `Rule` | `Peano Existence Theorem` | `f(x, y) continuous near (x_0, y_0) => at least one local solution (uniqueness may fail without Lipschitz)` |
| 3 | `b492bdcb` | `Rule` | `Superposition Principle (Linear ODE)` | `L(y) = 0 homogeneous => sum c_i*y_i solves L(y)=0; L(y) = g(x) => y = y_h + y_p` |
| 4 | `e3b849a3` | `Rule` | `Wronskian & Abel's Identity` | `W(y_1..y_n)(x) = W(x_0) * exp(-int_(x_0..x) p_1(s) ds); W != 0 <=> linear independence` |
| 5 | `af4d94f5` | `Rule` | `Reduction of Order` | `given y_1 of y'' + p(x)*y' + q(x)*y = 0, second solution y_2 = y_1 * int (exp(-int p dx) / y_1**2) dx` |
| 6 | `85158512` | `Rule` | `Exactness & Integrating Factor` | `M(x,y)dx + N(x,y)dy = 0 exact <=> dM/dy = dN/dx; else multiply by mu(x) = exp(int (M_y - N_x)/N dx)` |
| 7 | `75bea283` | `Rule` | `Variation of Parameters (Lagrange)` | `y_p = sum u_i(x)*y_i(x) where W*u' = (0, ..., 0, g(x))^T` |
| 8 | `e4901bd3` | `Rule` | `Undetermined Coefficients` | `for constant-coeff L(D)y = P_m(x)*e**(r*x)*cos(w*x), ansatz multiplies by x**k (k = multiplicity of r + i*w)` |
| 9 | `5b797092` | `Rule` | `Laplace Transform ODE Method` | `L(y^(n)) = s**n*Y(s) - sum_(j=0..n-1) s**(n-1-j)*y^(j)(0) reduces linear IVP to algebra` |
| 10 | `7c2a6eef` | `Rule` | `Power Series & Frobenius Method: ordinary point` | `sum a_n*(x - x_0)**n; regular singular -> x**r * sum a_n*x**n via indicial r(r-1) + p_0*r + q_0 = 0 (3 root-difference cases)` |
| 11 | `52c70736` | `Rule` | `Phase-Plane & Hartman-Grobman Linearization` | `x' = f(x) near hyperbolic equilibrium x_* behaves like x' = J_f(x_*)*(x - x_*)` |


#### P01.C02 ODE Table  (leaves 12..40, 29 leaves)

| ord | key | kind | expression | general, particular & singular solutions |
|---:|:---|:---|:---|:---|
| | | | **First-Order ODEs (General & Singular)** | |
| 12 | `be0c28f9` | `Row` | `Separable dy/dx = g(x)*h(y)` | `int dy/h(y) = int g(x) dx + C; plus singular/equilibrium roots h(y_*) = 0` |
| 13 | `c4f13ac1` | `Row` | `First-order linear y' + P(x)*y = Q(x)` | `y = (1/mu(x))*(int mu(x)*Q(x) dx + C), mu(x) = exp(int P(x) dx)` |
| 14 | `eeaddb8d` | `Row` | `Homogeneous (degree 0) y' = F(y / x)` | `sub u = y/x => int du / (F(u) - u) = ln abs(x) + C; plus rays y = u_* * x where F(u_*) = u_*` |
| 15 | `748d3e1a` | `Row` | `Bernoulli y' + P(x)*y = Q(x)*y**n (n != 0, 1)` | `sub u = y**(1-n) => u' + (1-n)*P(x)*u = (1-n)*Q(x) (linear); plus trivial y = 0 (n > 0)` |
| 16 | `77d47951` | `Row` | `Riccati y' = q_0(x) + q_1(x)*y + q_2(x)*y**2` | `given particular y_1: y = y_1 + 1/u (linear in u); or y = -u'/(q_2*u) => 2nd-order linear` |
| 17 | `12db254a` | `Row` | `Exact M(x,y)dx + N(x,y)dy = 0` | `implicit Psi(x, y) = C where dPsi/dx = M, dPsi/dy = N` |
| 18 | `f70cca66` | `Row` | `Clairaut y = x*y' + f(y')` | `general: y = C*x + f(C); singular envelope: x = -f'(p), y = f(p) - p*f'(p)` |
| 19 | `d3e63a68` | `Row` | `Lagrange / d'Alembert y = x*f(y') + g(y')` | `set p = y' => dx/dp + (f'(p)/(f(p) - p))*x = -g'(p)/(f(p) - p); singular rays f(p_*) = p_*` |
| 20 | `50f7bfad` | `Row` | `Non-Lipschitz Peano ODE y' = 3*y**(2/3), y(0) = 0` | `particular y = x**3, trivial y = 0, plus piecewise delayed branches y = 0 (x<=a), (x-a)**3 (x>a)` |
| 21 | `90333c14` | `Row` | `Abel ODE (1st kind) y' = f_3*y**3 + f_2*y**2 + f_1*y + f_0` | `reducible to canonical y' = y**3 + I(x) via Tschirnhaus/gauge transform; integrable for constant invariant` |
| | | | **Second-Order & Higher-Order Linear ODEs** | |
| 22 | `d7f4183d` | `Row` | `Constant-coeff a*y'' + b*y' + c*y = 0 (D = b**2 - 4*a*c)` | `D>0: C_1*e**(r_1*x) + C_2*e**(r_2*x); D=0: (C_1 + C_2*x)*e**(r*x); D<0: e**(alpha*x)*(C_1*cos(beta*x) + C_2*sin(beta*x))` |
| 23 | `38d6232c` | `Row` | `Driven oscillator y'' + 2*zeta*w_0*y' + w_0**2*y = F_0*cos(w*t)` | `y_h (under/critical/overdamped) + particular A*cos(w*t - phi); resonance at zeta=0, w=w_0 => (F_0/(2*w_0))*t*sin(w_0*t)` |
| 24 | `abe6abc8` | `Row` | `Cauchy-Euler x**2*y'' + a*x*y' + b*y = 0` | `r(r-1)+a*r+b=0: C_1*x**(r_1)+C_2*x**(r_2); repeated: (C_1+C_2*ln x)*x**r; complex: x**alpha*(C_1*cos(beta*ln x)+C_2*sin(beta*ln x))` |
| 25 | `ab042407` | `Row` | `Missing y: F(x, y', y'') = 0` | `sub p = y' => 1st-order F(x, p, p') = 0, then y = int p(x) dx + C_2` |
| 26 | `3c4065c7` | `Row` | `Autonomous missing x: F(y, y', y'') = 0` | `sub p = y', y'' = p*(dp/dy) => 1st-order in (y, p)` |
| 27 | `f997c623` | `Row` | `n-th order constant-coeff P(D)y = 0` | `sum_j (sum_(k=0..m_j-1) C_(j,k)*x**k) * e**(r_j*x) over roots r_j of multiplicity m_j` |
| | | | **Classical Special-Function & Sturm-Liouville ODEs** | |
| 28 | `3c8e6d13` | `Row` | `Bessel x**2*y'' + x*y' + (x**2 - nu**2)*y = 0` | `general: C_1*J_nu(x) + C_2*Y_nu(x) (or J_nu, J_(-nu) for non-integer nu)` |
| 29 | `7810a548` | `Row` | `Modified Bessel x**2*y'' + x*y' - (x**2 + nu**2)*y = 0` | `general: C_1*I_nu(x) + C_2*K_nu(x)` |
| 30 | `e1c4bbe0` | `Row` | `Legendre (1 - x**2)*y'' - 2*x*y' + n*(n + 1)*y = 0` | `general: C_1*P_n(x) + C_2*Q_n(x); bounded on [-1,1] for integer n>=0 => polynomial P_n(x)` |
| 31 | `69be50c2` | `Row` | `Hermite y'' - 2*x*y' + 2*n*y = 0` | `polynomial special solution H_n(x) = (-1)**n * e**(x**2) * d**n/dx**n (e**(-x**2))` |
| 32 | `dfef9e40` | `Row` | `Laguerre x*y'' + (1 - x)*y' + n*y = 0` | `polynomial special solution L_n(x) = (e**x / n!) * d**n/dx**n (x**n * e**(-x))` |
| 33 | `af773ef6` | `Row` | `Chebyshev (1 - x**2)*y'' - x*y' + n**2*y = 0` | `T_n(x) = cos(n*acos(x)), U_n(x) = sin((n+1)*acos(x))/sin(acos(x))` |
| 34 | `4727698e` | `Row` | `Airy y'' - x*y = 0` | `general: C_1*Ai(x) + C_2*Bi(x) (oscillatory for x < 0, exponential for x > 0)` |
| 35 | `2d8185fa` | `Row` | `Gauss Hypergeometric x*(1-x)*y'' + (c-(a+b+1)*x)*y' - a*b*y = 0` | `near x=0: C_1*_2F_1(a,b;c;x) + C_2*x**(1-c)*_2F_1(a-c+1,b-c+1;2-c;x)` |
| 36 | `cc828fa4` | `Row` | `Kummer Confluent Hypergeometric x*y'' + (c - x)*y' - a*y = 0` | `general: C_1*M(a, c, x) + C_2*U(a, c, x)` |
| 37 | `6c3bfea4` | `Row` | `Mathieu y'' + (a - 2*q*cos(2*x))*y = 0` | `Mathieu functions ce_n(x,q), se_n(x,q); Floquet stability tongues` |
| | | | **Linear & Periodic Systems** | |
| 38 | `ec4dba90` | `Row` | `Constant matrix system x' = A*x` | `x(t) = e**(A*t)*x_0 (Jordan blocks give t**k * e**(lambda*t) generalized eigenvectors)` |
| 39 | `09ffed18` | `Row` | `Nonhomogeneous linear system x' = A(t)*x + g(t)` | `x(t) = Phi(t)*c + Phi(t)*int_(t_0..t) Phi(s)**(-1)*g(s) ds (fundamental matrix Phi)` |
| 40 | `2edd1dd4` | `Row` | `Floquet periodic system x' = A(t)*x (A(t+T) = A(t))` | `Phi(t) = P(t)*e**(B*t), P(t+T) = P(t); characteristic multipliers = eig(e**(B*T))` |


### Part P02 — NONLINEAR, INTEGRABLE, SINGULAR-PERTURBATION, STOCHASTIC, AND FRACTIONAL ODES  (leaves 41..59)


#### P02.C01 Advanced ODE Theorems  (leaves 41..48, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 41 | `27d2eaab` | `Rule` | `Sturm-Liouville Spectral & Oscillation Theorem` | `-(p*y')' + q*y = lambda*w*y on [a,b] => real simple eigenvalues lambda_0 < lambda_1 < ..., orthogonal eigenfunctions with n zeros` |
| 42 | `8adf2b89` | `Rule` | `BVP Green's Function Construction` | `L y = f with homogeneous BCs => y(x) = int_(a..b) G(x, s)*f(s) ds; jump [dG/dx]_(x=s) = 1/p(s)` |
| 43 | `464e7d36` | `Rule` | `Painleve Property & Transcendents` | `movable singularities are at most poles => defines irreducible Painleve transcendents P_I..P_VI` |
| 44 | `52c17953` | `Rule` | `Poincare-Bendixson Theorem` | `bounded 2D autonomous orbit with no equilibria approaches a closed periodic limit cycle (no chaos in 2D)` |
| 45 | `4fc22e0a` | `Rule` | `Lyapunov Direct Stability Method` | `V(x_*) = 0, V(x) > 0 => V'(x) <= 0 implies stability; V'(x) < 0 implies asymptotic stability` |
| 46 | `be204f97` | `Rule` | `WKBJ (Liouville-Green) Asymptotics` | `eps**2 * y'' = Q(x)*y => y ~ Q(x)**(-1/4) * exp(+- (1/eps) * int sqrt(Q(s)) ds) away from turning points` |
| 47 | `c2efae30` | `Rule` | `Matched Asymptotic Expansions` | `singular perturbation eps*y'' + a(x)*y' + b(x)*y = 0 splits into outer solution + inner boundary layer (Prandtl matching)` |
| 48 | `6b96fc08` | `Rule` | `Ito Stochastic Differential Equation (SDE)` | `dX_t = mu(X_t,t)*dt + sigma(X_t,t)*dW_t; Ito's lemma df = (f_t + mu*f_x + (1/2)*sigma**2*f_xx)*dt + sigma*f_x*dW_t` |


#### P02.C02 Advanced ODE Table  (leaves 49..59, 11 leaves)

| ord | key | kind | expression | general, particular & special solutions |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 49 | `519a37b1` | `Row` | `Logistic (Verhulst) y' = r*y*(1 - y/K)` | `general: K / (1 + A*e**(-r*t)); special equilibria y = 0 (unstable), y = K (stable)` |
| 50 | `b2e96da6` | `Row` | `Exact nonlinear pendulum theta'' + (g/L)*sin(theta) = 0` | `Jacobi elliptic sn(w_0*t, k); separatrix homoclinic orbit theta = 4*atan(e**(w_0*t)) - pi` |
| 51 | `5285fd2e` | `Row` | `Duffing oscillator x'' + delta*x' + alpha*x + beta*x**3 = gamma*cos(w*t)` | `perturbation/harmonic balance; bistable hysteresis, period-doubling & chaos` |
| 52 | `4fe56bd1` | `Row` | `Van der Pol x'' - mu*(1 - x**2)*x' + x = 0` | `unique stable limit cycle (Lienard); relaxation oscillation for mu >> 1` |
| 53 | `e2a7cfba` | `Row` | `Lotka-Volterra x' = a*x - b*x*y, y' = d*x*y - c*y` | `conserved first integral H = d*x - c*ln x + b*y - a*ln y = C (closed periodic orbits)` |
| 54 | `12bdf23a` | `Row` | `Lorenz system x'=sigma*(y-x), y'=x*(rho-z)-y, z'=x*y-beta*z` | `pitchfork bifurcation; strange attractor with sensitive dependence (sigma=10, beta=8/3, rho=28)` |
| 55 | `990514d4` | `Row` | `Lane-Emden y'' + (2/x)*y' + y**n = 0, y(0)=1, y'(0)=0` | `exact special solutions: n=0 -> 1 - x**2/6; n=1 -> sin(x)/x; n=5 -> (1 + x**2/3)**(-1/2)` |
| 56 | `f5659ab8` | `Row` | `Painleve I & II: y'' = 6*y**2 + t; y'' = 2*y**3 + t*y + alpha` | `irreducible meromorphic Painleve transcendents P_I, P_II (special rational/Airy solutions for integer alpha)` |
| 57 | `10d99dcd` | `Row` | `Geometric Brownian Motion dS_t = mu*S_t dt + sigma*S_t dW_t` | `S_t = S_0 * exp((mu - sigma**2/2)*t + sigma*W_t) (log-normal)` |
| 58 | `efbe8543` | `Row` | `Ornstein-Uhlenbeck dX_t = -theta*(X_t - mu)*dt + sigma*dW_t` | `X_t = mu + (X_0 - mu)*e**(-theta*t) + sigma*int_(0..t) e**(-theta*(t-s)) dW_s` |
| 59 | `553a4365` | `Row` | `Fractional relaxation ^C D_t^alpha y + lambda*y = 0 (0<alpha<=1)` | `y(t) = y_0 * E_alpha(-lambda * t**alpha) (Mittag-Leffler function; recovers e**(-lambda*t) at alpha=1)` |


### Part P03 — EXISTENCE, UNIQUENESS, CONTINUATION AND PARAMETER DEPENDENCE  (leaves 60..204)


#### P03.C01 Existence and Uniqueness Rules  (leaves 60..88, 29 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 60 | `b36f2270` | `Rule` | `Gronwall Inequality (differential form)` | `u' <= beta(t)*u on [a,b] => u(t) <= u(a)*exp(int_(a..t) beta(s) ds)` |
| 61 | `25a3ec2b` | `Rule` | `Gronwall Inequality (integral form)` | `u(t) <= alpha(t) + int_(a..t) beta(s)*u(s) ds, beta >= 0, u continuous => u(t) <= alpha(t) + int_(a..t) alpha(s)*beta(s)*exp(int_(s..t) beta(r) dr) ds` |
| 62 | `ef3be0f5` | `Rule` | `Gronwall Inequality (constant alpha)` | `u(t) <= C + int_(a..t) beta(s)*u(s) ds with beta >= 0 => u(t) <= C*exp(int_(a..t) beta(s) ds)` |
| 63 | `125dfa9e` | `Rule` | `Gronwall Inequality (Lipschitz uniqueness use)` | `u(t) <= L*int_(a..t) u(s) ds, u >= 0 => u = 0 (uniqueness of IVP solutions under Lipschitz f)` |
| 64 | `383f6427` | `Rule` | `Picard Iteration` | `y_(k+1)(x) = y_0 + int_(x_0..x) f(s, y_k(s)) ds converges uniformly on abs(x - x_0) <= h = min(a, b/M) (M = max abs f on rectangle) to the unique solution` |
| 65 | `8f221906` | `Rule` | `Picard Error Bound` | `abs(y_k(x) - y(x)) <= (M/L)*(L*h)**(k+1)/(k+1)! * e**(L*h) (L = Lipschitz constant in y)` |
| 66 | `94b0001a` | `Rule` | `Banach Fixed Point Proof of Picard-Lindelof` | `the Picard operator is a contraction in the weighted norm sup e**(-2*L*abs(x - x_0))*abs(y(x)) on C[x_0 - h, x_0 + h]` |
| 67 | `25c5218f` | `Rule` | `Global Existence for Linear Growth` | `if abs(f(t, y)) <= a(t) + b(t)*abs(y) with a, b continuous on [t_0, T], solutions extend to all of [t_0, T]` |
| 68 | `f1996c25` | `Rule` | `Global Lipschitz Global Existence` | `f continuous and Lipschitz in y uniformly on [a,b] x R**n => unique solution exists on all of [a,b] for every initial value` |
| 69 | `b8893380` | `Rule` | `Continuation (Extension) Theorem: maximal solution of y' = f(t,y), f locally Lipschitz on open D, leaves every compact subset of D as t` | `t_max-` |
| 70 | `bc562950` | `Rule` | `Blow-up Alternative: maximal interval (alpha, omega) with omega < inf => abs(y(t))` | `inf as t -> omega- (when D = I x R**n)` |
| 71 | `468ecc25` | `Rule` | `Osgood Uniqueness Criterion` | `abs(f(t,y1) - f(t,y2)) <= omega(abs(y1 - y2)) with omega(0) = 0 and int_(0..eps) ds/omega(s) = inf => uniqueness of IVP` |
| 72 | `d0a0d3d8` | `Rule` | `Osgood Non-Lipschitz Example` | `y' = y*ln(1/y) (y > 0 small) satisfies Osgood condition, hence unique solution y(0)=0 is y = 0` |
| 73 | `e1862eb7` | `Rule` | `Nagumo Uniqueness Criterion` | `abs(f(t,y1) - f(t,y2)) <= k*abs(y1 - y2)/(t - t_0) for t > t_0 with 0 < k < 1 => uniqueness of y' = f(t,y), y(t_0) = y_0 (forward in t)` |
| 74 | `b03e6bbf` | `Rule` | `Dependence on Initial Data` | `f locally Lipschitz => flow phi(t; t_0, y_0) is continuous in (t, t_0, y_0), abs(phi(t;y_0) - phi(t;y_1)) <= abs(y_0 - y_1)*e**(L*abs(t - t_0))` |
| 75 | `a790ccae` | `Rule` | `Smooth Dependence on Initial Data and Parameters` | `f in C**k in (t, y, mu) => solution y(t; t_0, y_0, mu) is C**k in all arguments` |
| 76 | `bf8b1301` | `Rule` | `Variational Equation` | `z = d(phi)/d(y_0) solves z' = D_y f(t, phi(t))*z, z(t_0) = I` |
| 77 | `3eb12811` | `Rule` | `Parameter Sensitivity Equation` | `s = d(phi)/d(mu) solves s' = D_y f*s + D_mu f, s(t_0) = 0` |
| 78 | `f6b88b56` | `Rule` | `Liouville Formula for Flow Jacobian` | `det(d(phi_t)/d(y_0)) = exp(int_(t_0..t) div f(s, phi(s)) ds); divergence-free f gives volume-preserving flow` |
| 79 | `6dd8220e` | `Rule` | `Peano with Maximal Interval` | `for continuous f on open D, every IVP has a maximal solution; the set of solutions at a point is compact and connected (Kneser)` |
| 80 | `d1e401d1` | `Rule` | `Kneser Theorem` | `the set of values at time t of all solutions of an IVP with continuous f is a compact connected set (continuum)` |
| 81 | `5bb4e6fc` | `Rule` | `Comparison Theorem for ODEs` | `y' <= f(t, y), z' >= f(t, z), y(t_0) <= z(t_0), f Lipschitz in y => y(t) <= z(t) for t >= t_0` |
| 82 | `c0cad012` | `Rule` | `Maximal and Minimal Solutions` | `continuous f => IVP has a minimal and a maximal solution on a common interval; they bound all other solutions` |
| 83 | `6ef946a3` | `Rule` | `Lipschitz Continuity Test` | `f in C**1 in y on a convex set with abs(D_y f) <= L => f is Lipschitz in y with constant L (mean value inequality)` |
| 84 | `e3da18f1` | `Rule` | `Differential Inequality Escape Time` | `y' >= y**p (p > 1), y(0) = y_0 > 0 => blow-up at T <= y_0**(1-p)/(p - 1)` |
| 85 | `739535f3` | `Rule` | `Periodic Solution Uniqueness` | `autonomous y' = f(y) in R**1, f locally Lipschitz => every bounded solution is monotone and converges to an equilibrium (no periodic orbits)` |
| 86 | `74023f33` | `Rule` | `Autonomous Time Translation` | `if y(t) solves y' = f(y) then y(t + c) solves it too; trajectories in phase space never cross (uniqueness)` |
| 87 | `0f69a577` | `Rule` | `Non-Autonomous to Autonomous Reduction` | `y' = f(t, y) is equivalent to the autonomous system (y, tau)' = (f(tau, y), 1)` |
| 88 | `551545ba` | `Rule` | `Higher-Order to First-Order Reduction` | `y**(n) = F(t, y, ..., y**(n-1)) <=> Y' = (Y_2, ..., Y_n, F(t, Y_1..Y_n)) with Y_k = y**(k-1)` |


#### P03.C02 First-Order ODE Extended Table  (leaves 89..204, 116 leaves)

| ord | key | kind | expression | solution method and result |
|---:|:---|:---|:---|:---|
| | | | **Elementary Closed Forms** | |
| 89 | `4949b5c4` | `Row` | `y' = a*y (a constant)` | `y = C*e**(a*x); half-life/doubling time ln(2)/abs(a)` |
| 90 | `2ac8ccd5` | `Row` | `y' = a*y + b (a != 0)` | `y = C*e**(a*x) - b/a; equilibrium -b/a` |
| 91 | `009b7175` | `Row` | `y' = f(x)` | `y = int f(x) dx + C (quadrature)` |
| 92 | `b8edee0b` | `Row` | `y' = f(y) (autonomous)` | `x = int dy/f(y) + C; equilibria f(y_*) = 0; y monotone between equilibria` |
| 93 | `aa5d52f1` | `Row` | `y' = x*y` | `y = C*e**(x**2/2)` |
| 94 | `b7e36009` | `Row` | `y' = -x/y` | `y**2 + x**2 = C (circles)` |
| 95 | `11367597` | `Row` | `y' = y**2` | `y = -1/(x + C), plus y = 0; finite-time blow-up at x = -C` |
| 96 | `a7e9981f` | `Row` | `y' = y**2 + 1` | `y = tan(x + C), blow-up at x + C = pi/2 + k*pi` |
| 97 | `1b70af35` | `Row` | `y' = 1 - y**2` | `y = tanh(x + C) (abs(y)<1), coth(x + C) (abs(y)>1), y = +-1 equilibria` |
| 98 | `651148c5` | `Row` | `y' = y*(1 - y)` | `y = 1/(1 + C*e**(-x)); equilibria 0 (unstable) and 1 (stable)` |
| 99 | `3519fc3d` | `Row` | `y' = sqrt(y) (y >= 0)` | `y = (x + C)**2/4 for x + C >= 0; also y = 0; nonunique at y = 0` |
| 100 | `323b09f5` | `Row` | `y' = y**(1/3)` | `y = (2*(x + C)/3)**(3/2) for x + C >= 0; also y = 0; nonunique at y = 0` |
| 101 | `fac6196a` | `Row` | `y' = abs(y)` | `y = C*e**x (C > 0 branch y>0), y = C*e**(-x) (C < 0 branch y<0); y(0) = 0 gives only y = 0 (f Lipschitz)` |
| 102 | `db33f51e` | `Row` | `y' = e**(x + y)` | `-e**(-y) = e**x + C` |
| 103 | `8db9bd32` | `Row` | `y' = sin(x)*cos(y)` | `ln abs(sec(y) + tan(y)) = -cos(x) + C` |
| 104 | `0f10f78a` | `Row` | `y' = (1 + y**2)/(1 + x**2)` | `y = tan(atan(x) + C) = (x + c)/(1 - c*x)` |
| 105 | `e5e8db2f` | `Row` | `y' = (x + y)**2` | `sub v = x + y: y = -x + tan(x + C)` |
| 106 | `8bbd682f` | `Row` | `y' = (x + y + 1)**2` | `sub v = x + y + 1: y = -x - 1 + tan(x + C)` |
| 107 | `2a368f0c` | `Row` | `y' = f(a*x + b*y + c)` | `sub v = a*x + b*y + c => v' = a + b*f(v) (separable)` |
| 108 | `1c493a0d` | `Row` | `y' = (x - y + 1)/(x + y - 3)` | `linear-fractional: shift (x, y) = (1 + X, 2 + Y) reaches homogeneous (X - Y)/(X + Y)` |
| | | | **Linear and Reducible-to-Linear** | |
| 109 | `88e6cc4d` | `Row` | `y' + y/x = g(x)` | `(x*y)' = x*g(x) => y = (1/x)*(int x*g dx + C)` |
| 110 | `cc9520ea` | `Row` | `y' + 2*x*y = x` | `y = 1/2 + C*e**(-x**2)` |
| 111 | `c65b4770` | `Row` | `y' - y = e**(2*x)` | `y = e**(2*x) + C*e**x` |
| 112 | `7e578519` | `Row` | `y' + y = sin(x)` | `y = (sin(x) - cos(x))/2 + C*e**(-x)` |
| 113 | `d9d926b8` | `Row` | `y' + y = x` | `y = x - 1 + C*e**(-x)` |
| 114 | `986f9db9` | `Row` | `x*y' + y = x**2 (x != 0)` | `y = x**2/3 + C/x` |
| 115 | `ff5512cc` | `Row` | `y' + a*y = b*e**(c*x) (c != -a)` | `y = b*e**(c*x)/(a + c) + C*e**(-a*x)` |
| 116 | `28285b2d` | `Row` | `y' + a*y = b*e**(-a*x)` | `y = (b*x + C)*e**(-a*x) (resonance)` |
| 117 | `be2112c0` | `Row` | `y' + a*y = cos(w*x)` | `y = (a*cos(w*x) + w*sin(w*x))/(a**2 + w**2) + C*e**(-a*x)` |
| 118 | `8d7efc57` | `Row` | `y' + a*y = sin(w*x)` | `y = (a*sin(w*x) - w*cos(w*x))/(a**2 + w**2) + C*e**(-a*x)` |
| 119 | `7009ea81` | `Row` | `y' + P(x)*y = Q(x), y(x_0) = y_0` | `y = e**(-int_(x_0..x) P)*(y_0 + int_(x_0..x) Q(s)*e**(int_(x_0..s) P) ds)` |
| 120 | `052a9085` | `Row` | `Linear with delta forcing y' + a*y = delta(x - x_0)` | `y = e**(-a*(x - x_0))*H(x - x_0) (jump 1 at x_0)` |
| 121 | `10e454d1` | `Row` | `y' = y/(x + y**2)` | `treat x as unknown: dx/dy = x/y + y => x = y**2 + C*y` |
| 122 | `c8d923b0` | `Row` | `(y**2 - x)*y' = 1` | `x as unknown: dx/dy + x = y**2 => x = y**2 - 2*y + 2 + C*e**(-y)` |
| 123 | `a1178089` | `Row` | `y' = 1/(x*cos(y) + sin(2*y))` | `dx/dy = x*cos(y) + sin(2*y) linear in x: x = C*e**(sin y) - 2*(1 + sin(y))` |
| | | | **Bernoulli Instances** | |
| 124 | `ebc04ecb` | `Row` | `y' + y = y**2` | `y = 1/(1 + C*e**x), plus y = 0` |
| 125 | `88f721bb` | `Row` | `y' - y = x*y**2` | `u = 1/y: u' + u = -x => y = 1/(C*e**(-x) - x + 1)` |
| 126 | `8ad959e4` | `Row` | `y' + y/x = x*y**2` | `y = 1/(C*x - x**2) (u = 1/y: u' - u/x = -x), plus y = 0` |
| 127 | `64863a24` | `Row` | `y' = y + y**3` | `y**(-2) = C*e**(-2*x) - 1` |
| 128 | `e8749b74` | `Row` | `y' + y = y**(1/2)` | `u = sqrt(y): y = (1 + C*e**(-x/2))**2, plus y = 0` |
| 129 | `1db6077c` | `Row` | `y' = r*y - s*y**n` | `u = y**(1-n): y**(1-n) = s/r + C*e**((1-n)*r*x) (r != 0, n != 1)` |
| 130 | `7ec924eb` | `Row` | `Verhulst-Gompertz y' = r*y*ln(K/y)` | `y = K*exp(-C*e**(-r*t)); u = ln(y) linear` |
| 131 | `501c522d` | `Row` | `Theta-logistic y' = r*y*(1 - (y/K)**theta)` | `y = K*(1 + C*e**(-r*theta*t))**(-1/theta)` |
| 132 | `a6138783` | `Row` | `Monod-type y' = a*y - b*y**(3/2)` | `u = y**(-1/2): y**(-1/2) = (b/a) + C*e**(-a*t/2)` |
| | | | **Riccati Instances** | |
| 133 | `60ecb75c` | `Row` | `y' = y**2 - x**2 + 1` | `particular y = x; general y = x + 1/(u) with u' = -2*x*u - 1` |
| 134 | `b56312d2` | `Row` | `y' = y**2 - 2*x*y + x**2 + 1` | `particular y = x; general y = x + 1/(C - x)` |
| 135 | `b25ab568` | `Row` | `y' = y**2 + a*y + b (constant)` | `roots r_1, r_2 of r**2 + a*r + b: (y - r_1)/(y - r_2) = C*e**((r_1 - r_2)*x) when r_1 != r_2` |
| 136 | `cdf964b7` | `Row` | `x**2*y' + x*y + x**2*y**2 = 1` | `particular y = 1/x; general y = 1/x + 1/u (u linear first-order)` |
| 137 | `eda8eb8b` | `Row` | `Riccati with constant-ratio cross ratio` | `four solutions y_1..y_4 have constant cross-ratio (y_1 - y_3)(y_2 - y_4)/((y_1 - y_4)(y_2 - y_3))` |
| 138 | `2c807ac6` | `Row` | `y' + y**2 = q(x)` | `y = u'/u where u'' = q(x)*u (linearization)` |
| 139 | `9ffb2773` | `Row` | `y' = y**2 + 1/(4*x**2)` | `y = -u'/u with u'' + u/(4*x**2) = 0 => u = sqrt(x)*(C_1 + C_2*ln x) (x > 0)` |
| 140 | `8a6394bd` | `Row` | `Riccati to Schrodinger y' = -y**2 + (V(x) - E)` | `y = u'/u where -u'' + V*u = E*u` |
| 141 | `5c481bbb` | `Row` | `Riccati 2nd-order link y' = q_0 + q_1*y + q_2*y**2` | `y = -u'/(q_2*u), u'' - (q_1 + q_2'/q_2)*u' + q_0*q_2*u = 0` |
| | | | **Exact and Integrating Factors** | |
| 142 | `c21d083b` | `Row` | `(2*x*y + 3)dx + (x**2 - 1)dy = 0` | `exact: x**2*y + 3*x - y = C` |
| 143 | `ce1a828c` | `Row` | `(y*cos(x) + 2*x*e**y)dx + (sin(x) + x**2*e**y - 1)dy = 0` | `exact: y*sin(x) + x**2*e**y - y = C` |
| 144 | `d225a23b` | `Row` | `y dx - x dy = 0` | `mu = 1/x**2 gives -d(y/x) = 0 => y = C*x` |
| 145 | `663a92d8` | `Row` | `x dy - y dx: integrating factors` | `1/x**2 => d(y/x); 1/y**2 => -d(x/y); 1/(x*y) => d(ln(y/x)); 1/(x**2 + y**2) => d(atan(y/x))` |
| 146 | `94447144` | `Row` | `x dy + y dx` | `d(x*y); mu = 1/(x*y) => d(ln(x*y))` |
| 147 | `03de9fb4` | `Row` | `x dx + y dy` | `d((x**2 + y**2)/2); mu = 1/(x**2 + y**2) => d(ln(x**2 + y**2)/2)` |
| 148 | `16965e8c` | `Row` | `Integrating factor mu(y)` | `(N_x - M_y)/M a function of y alone only => mu = exp(int (N_x - M_y)/M dy)` |
| 149 | `e90cde06` | `Row` | `Integrating factor mu(x*y)` | `(N_x - M_y)/(x*M - y*N) function of z = x*y only => mu = exp(int that dz)` |
| 150 | `dd9eedc5` | `Row` | `Integrating factor mu(x + y)` | `(M_y - N_x)/(N - M) function of z = x + y only => mu = exp(int that dz)` |
| 151 | `30bf8275` | `Row` | `Integrating factor mu(x**2 + y**2)` | `(M_y - N_x)/(2*(x*N - y*M)) function of z = x**2 + y**2 only => mu = exp(int that dz)` |
| 152 | `ae5013f9` | `Row` | `Euler Homogeneity Integrating Factor` | `M dx + N dy = 0 with M, N homogeneous of equal degree, x*M + y*N != 0 => mu = 1/(x*M + y*N)` |
| 153 | `4b2504ff` | `Row` | `Separable Integrating Factor` | `M = y*f(x*y), N = x*g(x*y) with f != g => mu = 1/(x*M - y*N)` |
| 154 | `0f7ba4b5` | `Row` | `Exactness via potential` | `exact form Psi = int M dx + h(y), h' = N - d/dy int M dx` |
| 155 | `fb1755cd` | `Row` | `Existence of integrating factor` | `for C**1 coefficients M, N not both zero, M dx + N dy = 0 has an integrating factor locally (not necessarily elementary)` |
| 156 | `a6aa44d1` | `Row` | `(3*x**2*y + y**2)dx + (x**3 + 2*x*y)dy = 0` | `exact: x**3*y + x*y**2 = C` |
| 157 | `5e33560d` | `Row` | `(x**2 + y**2 + x)dx + x*y dy = 0` | `(M_y - N_x)/N = 1/x => mu = x; x**4/4 + x**2*y**2/2 + x**3/3 = C` |
| | | | **Homogeneous and Linear-Fractional** | |
| 158 | `fdcbd480` | `Row` | `y' = (x + y)/x` | `y = x*(ln abs(x) + C)` |
| 159 | `4c1855c4` | `Row` | `y' = (x**2 + y**2)/(x*y)` | `y**2 = x**2*(2*ln abs(x) + C)` |
| 160 | `8f5cf1b1` | `Row` | `y' = (x - y)/(x + y)` | `x**2 - 2*x*y - y**2 = C` |
| 161 | `de670751` | `Row` | `y' = (x + y)/(x - y)` | `ln(sqrt(x**2 + y**2)) = atan(y/x) + C (polar: r = C*e**theta)` |
| 162 | `87f16b7b` | `Row` | `y' = y/x + tan(y/x)` | `sin(y/x) = C*x` |
| 163 | `c8f95c32` | `Row` | `y' = y/x + (y/x)**2` | `y = -x/(ln abs(x) + C), plus y = 0` |
| 164 | `ddee5b47` | `Row` | `y' = (a_1*x + b_1*y + c_1)/(a_2*x + b_2*y + c_2), determinant != 0` | `translate to intersection point of the two lines, then homogeneous` |
| 165 | `8784d321` | `Row` | `same with a_1*b_2 - a_2*b_1 = 0` | `sub v = a_1*x + b_1*y => separable` |
| 166 | `7f39e0e5` | `Row` | `Isobaric (weighted homogeneous) y' = x**(k-1)*F(y/x**k)` | `sub y = x**k * u => separable` |
| 167 | `a77d3096` | `Row` | `Polar form of x dx + y dy = F*(x dy - y dx)` | `in r, theta: r' = F(theta)*r type separable equation` |
| | | | **Orthogonal Trajectories and Families** | |
| 168 | `2fb8ae61` | `Row` | `Orthogonal trajectory rule` | `F(x, y, y') = 0 family; orthogonal: replace y' by -1/y'` |
| 169 | `cc43fcee` | `Row` | `Family y = C*x` | `orthogonal: x**2 + y**2 = C` |
| 170 | `32e0bceb` | `Row` | `Family x**2 + y**2 = C` | `orthogonal: y = K*x` |
| 171 | `dc009e20` | `Row` | `Family y = C*x**2` | `orthogonal: x**2 + 2*y**2 = K` |
| 172 | `308302f6` | `Row` | `Family x*y = C` | `orthogonal: x**2 - y**2 = K` |
| 173 | `602698e2` | `Row` | `Family y**2 = 4*a*x (parabolas)` | `orthogonal: 2*x**2 + y**2 = K (ellipses)` |
| 174 | `977f7054` | `Row` | `Confocal conics x**2/(a**2 + C) + y**2/(b**2 + C) = 1` | `family (parameter C) is self-orthogonal: each orthogonal trajectory is again a confocal conic` |
| 175 | `9a40ff3e` | `Row` | `Isogonal trajectories at angle alpha` | `replace y' by (y' - tan(alpha))/(1 + y'*tan(alpha))` |
| 176 | `56988439` | `Row` | `Logarithmic spirals r = C*e**(k*theta)` | `cut radii at constant angle atan(1/k); orthogonal family r = K*e**(-k*theta)` |
| 177 | `9eac6a69` | `Row` | `Polar orthogonal trajectories` | `F(r, theta, dr/dtheta) = 0 => orthogonal: replace dr/dtheta by -r**2/(dr/dtheta)` |
| 178 | `bb7f1085` | `Row` | `Cardioid family r = a*(1 + cos(theta))` | `orthogonal family r = b*(1 - cos(theta))` |
| | | | **Clairaut, Lagrange, Implicit, Singular** | |
| 179 | `c0cdd935` | `Row` | `y = x*y' + (y')**2` | `general y = C*x + C**2; singular y = -x**2/4 (envelope)` |
| 180 | `20ad79ea` | `Row` | `y = x*y' + 1/y'` | `general y = C*x + 1/C; singular y**2 = 4*x` |
| 181 | `c23e66ed` | `Row` | `y = x*y' + sqrt(1 + y'**2)` | `general y = C*x + sqrt(1 + C**2); singular x**2 + y**2 = 1 (unit circle envelope)` |
| 182 | `7939516c` | `Row` | `y = x*y' - (y')**3` | `general y = C*x - C**3; singular 27*y**2 = 4*x**3` |
| 183 | `0ad464cb` | `Row` | `Clairaut y = x*y' + f(y') method` | `differentiate: (x + f'(p))*p' = 0; p' = 0 gives lines, x = -f'(p) gives singular envelope` |
| 184 | `cf92e0c9` | `Row` | `Clairaut singular solution (is envelope)` | `exists when f'' != 0; envelope is the Legendre transform of f` |
| 185 | `41b067fc` | `Row` | `Generalized Clairaut F(x*y' - y, y') = 0` | `y = C*x - phi(C) where F(phi(C), C) = 0` |
| 186 | `b97da1c4` | `Row` | `Lagrange y = 2*x*y' + (y')**2` | `p = y': dx/dp = -2*x/p - 2 => x = -2*p/3 + C/p**2, y = 2*x*p + p**2 (parametric)` |
| 187 | `7e1a9de7` | `Row` | `Lagrange y = x*(1 + y') + (y')**2` | `f(p) = 1 + p, f(p) - p = 1 never zero: no singular rays; parametric solution via dx/dp + x = -2*p` |
| 188 | `817a2305` | `Row` | `y = x*y' + f(y') extended (Legendre)` | `Legendre transform: general line family C*x + f(C), and its envelope f*(x)` |
| 189 | `5edcf22d` | `Row` | `(y')**2 - y**2 = 0` | `y = C*e**x or y = C*e**(-x) (factor into y' = +-y)` |
| 190 | `ef7797ac` | `Row` | `(y')**2 - 5*y' + 6 = 0` | `y' = 2 or 3: y = 2*x + C or y = 3*x + C` |
| 191 | `c4071c76` | `Row` | `(y')**2 = y` | `y = (x + C)**2/4, plus singular y = 0` |
| 192 | `4cea1bd2` | `Row` | `y'**2 = 4*y**3` | `y = 1/(x + C)**2, plus singular y = 0` |
| 193 | `cf8e394d` | `Row` | `y'**2 = 1 - y**2` | `y = sin(x + C), singular y = +-1 (not obtained from C)` |
| 194 | `cee54c4d` | `Row` | `y'**2 = y*(1 - y)` | `y = sin**2((x + C)/2); y = 0 and y = 1 singular` |
| 195 | `86fa3abb` | `Row` | `Discriminant curve test` | `for F(x,y,p) = 0 the p-discriminant {F = 0, F_p = 0} yields candidates; envelope must also satisfy the ODE` |
| 196 | `e0533bd2` | `Row` | `Singular vs envelope vs cusp/tac locus` | `p-discriminant locus may be envelope (singular solution), cusp locus, or tac locus; only the envelope is a solution` |
| 197 | `fff6d324` | `Row` | `Method of differentiation for y = f(x, y')` | `p = y' => p = f_x + f_p*p' reducing order in (x, p)` |
| 198 | `e3eff880` | `Row` | `Method of differentiation for x = f(y, y')` | `dx/dy = 1/p = f_y + f_p*dp/dy` |
| | | | **Phase Line and Autonomous Dynamics** | |
| 199 | `2ecefdc0` | `Row` | `Phase-line stability` | `y' = f(y): equilibrium y_* stable if f'(y_*) < 0, unstable if f'(y_*) > 0; semi-stable if f changes no sign` |
| 200 | `15b1bb04` | `Row` | `Saddle-node scalar y' = r + y**2` | `equilibria y = +-sqrt(-r) for r < 0, none for r > 0; blow-up solutions` |
| 201 | `50814f32` | `Row` | `Transcritical scalar y' = r*y - y**2` | `equilibria 0 and r, exchange stability at r = 0` |
| 202 | `f81e1186` | `Row` | `Pitchfork scalar y' = r*y - y**3` | `supercritical: equilibria 0 and +-sqrt(r) (r > 0)` |
| 203 | `988652ed` | `Row` | `Time to reach y from y_0` | `T = int_(y_0..y) ds/f(s) if f has no zero between y_0 and y; infinite if an equilibrium lies in between` |
| 204 | `9a3f5311` | `Row` | `Equilibria cannot be reached in finite time` | `f Lipschitz near y_* => solutions approach y_* only as t -> inf` |


### Part P04 — SECOND-ORDER AND HIGHER-ORDER LINEAR THEORY  (leaves 205..311)


#### P04.C01 Linear ODE Rules  (leaves 205..243, 39 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 205 | `38673c31` | `Rule` | `Linear Constant-Coefficient Root Cases` | `a*y'' + b*y' + c*y = 0 with r = (-b +- sqrt(b**2 - 4*a*c))/(2*a); distinct real, repeated real, complex pair give the three solution shapes` |
| 206 | `9233d822` | `Rule` | `Characteristic Polynomial` | `y = e**(r*x) solves P(D)y = 0 iff P(r) = 0, D = d/dx` |
| 207 | `267eaf71` | `Rule` | `Annihilator Method` | `if Q(D) annihilates g then Q(D)P(D)y = 0 contains the particular solution of P(D)y = g` |
| 208 | `a63b602c` | `Rule` | `Exponential Shift Theorem` | `P(D)(e**(a*x)*f(x)) = e**(a*x)*P(D + a)f(x)` |
| 209 | `1a101a9a` | `Rule` | `Operator Inverse on Exponentials` | `P(D)y = e**(a*x) with P(a) != 0 => y_p = e**(a*x)/P(a); if a is a root of multiplicity m, y_p = x**m*e**(a*x)/P**(m)(a)` |
| 210 | `7b36a8ab` | `Rule` | `Operator Inverse on Sines/Cosines` | `P(D)y = cos(w*x) => y_p = Re(e**(i*w*x)/P(i*w)) if P(i*w) != 0` |
| 211 | `3537f9f9` | `Rule` | `Operator Inverse on Polynomials` | `P(D)y = x**m with P(0) != 0 => y_p = (1/P(D)) x**m expanded as a power series in D truncated at D**m` |
| 212 | `d6450ce8` | `Rule` | `Wronskian Definition (n=2)` | `W(y_1, y_2) = y_1*y_2' - y_1'*y_2` |
| 213 | `655d83ed` | `Rule` | `Wronskian Dichotomy` | `solutions of the same linear homogeneous ODE with continuous coefficients have W identically zero or never zero` |
| 214 | `0b4f1164` | `Rule` | `Abel's Identity (2nd order)` | `y'' + p*y' + q*y = 0 => W(x) = W(x_0)*exp(-int_(x_0..x) p(s) ds)` |
| 215 | `db1c6b47` | `Rule` | `Abel's Identity (n-th order)` | `y**(n) + p_1*y**(n-1) + ... = 0 => W' = -p_1*W` |
| 216 | `637646fe` | `Rule` | `Wronskian of Functions Not Solving a Common ODE` | `W = 0 on an interval does not imply linear dependence (example y_1 = x**3, y_2 = abs(x)**3 on R)` |
| 217 | `46ea3ab8` | `Rule` | `Second Solution from Wronskian` | `y_2 = y_1*int W/y_1**2 dx with W = exp(-int p dx)` |
| 218 | `a8964810` | `Rule` | `Variation of Parameters (2nd order)` | `y_p = -y_1*int y_2*g/W dx + y_2*int y_1*g/W dx for y'' + p*y' + q*y = g` |
| 219 | `d4a26898` | `Rule` | `Variation of Parameters Green Form` | `y_p(x) = int_(x_0..x) [y_1(s)*y_2(x) - y_1(x)*y_2(s)]/W(s) * g(s) ds, satisfying y_p(x_0) = y_p'(x_0) = 0` |
| 220 | `daf36886` | `Rule` | `Initial-Value Green Function` | `G(x, s) = (y_1(s)*y_2(x) - y_1(x)*y_2(s))/W(s) for x >= s, zero otherwise (causal)` |
| 221 | `7d58d696` | `Rule` | `Reduction to Normal Form` | `y'' + p*y' + q*y = 0 with y = u*exp(-(1/2)*int p) gives u'' + (q - p'/2 - p**2/4)*u = 0` |
| 222 | `773e22bf` | `Rule` | `Liouville Transformation` | `(p*y')' + q*y = lambda*w*y with t = int sqrt(w/p) dx and y = (w*p)**(-1/4)*u gives u_tt + (lambda - Q(t))*u = 0` |
| 223 | `22ff1aec` | `Rule` | `Sturm Separation Theorem` | `zeros of two independent solutions of y'' + q*y = 0 interlace` |
| 224 | `baf60da7` | `Rule` | `Sturm Comparison Theorem` | `y'' + q_1*y = 0, z'' + q_2*z = 0, q_2 >= q_1, q_2 != q_1 => between two zeros of y there is a zero of z` |
| 225 | `9eccf47b` | `Rule` | `Sturm Oscillation by Constants` | `y'' + q*y = 0 with q >= m**2 > 0 => zeros separated by at most pi/m` |
| 226 | `853c0e66` | `Rule` | `Lyapunov Inequality` | `if y'' + q*y = 0 has a nontrivial solution with y(a) = y(b) = 0 then int_a^b abs(q) ds > 4/(b - a)` |
| 227 | `739c8d1d` | `Rule` | `Kneser Oscillation Criterion` | `y'' + q*y = 0 on [1, inf): limsup x**2*q(x) < 1/4 => nonoscillatory; liminf x**2*q(x) > 1/4 => oscillatory` |
| 228 | `9a48e132` | `Rule` | `Wintner Oscillation Criterion` | `lim_(t->inf) (1/t)*int_1^t int_1^s q(r) dr ds = +inf => y'' + q*y = 0 oscillatory (int_1^inf q = inf alone is not sufficient in general)` |
| 229 | `a6b340d2` | `Rule` | `Prufer Transformation` | `y = r*sin(theta), p*y' = r*cos(theta) for (p*y')' + q*y = 0 gives theta' = cos**2(theta)/p + q*sin**2(theta), counts zeros through theta` |
| 230 | `2391ce6a` | `Rule` | `Riccati Link of Oscillation` | `y'' + q*y = 0 with w = y'/y gives w' + w**2 + q = 0; blow-up of w corresponds to zeros of y` |
| 231 | `faa5afe0` | `Rule` | `Zeros Count for Airy-type` | `y'' + x*y = 0 has infinitely many positive zeros, spacing ~ pi/sqrt(x)` |
| 232 | `547ad3b0` | `Rule` | `Reduction of Order (general n)` | `known solution y_1 of a linear n-th order ODE; sub y = y_1*v, then v' satisfies a linear ODE of order n - 1` |
| 233 | `1f64ed71` | `Rule` | `Cauchy-Euler n-th order` | `x**n*y**(n) + ... + a_0*y = 0 under x = e**t becomes constant-coefficient ODE` |
| 234 | `64326fe1` | `Rule` | `Legendre Linear Substitution` | `(a*x + b)**2*y'' + A*(a*x + b)*y' + B*y = 0 reduces by a*x + b = e**t to constant coefficients` |
| 235 | `2c9ef0e2` | `Rule` | `Euler Operator` | `x*d/dx maps x**r to r*x**r, so x**n*D**n = theta*(theta - 1)...(theta - n + 1) with theta = x*d/dx` |
| 236 | `93c09b7f` | `Rule` | `Self-Adjoint Form` | `y'' + p*y' + q*y = 0 multiplied by mu = exp(int p) is (mu*y')' + mu*q*y = 0` |
| 237 | `13fd5452` | `Rule` | `Lagrange Identity` | `u*L[v] - v*L[u] = d/dx[p*(u*v' - u'*v)] for L = d/dx(p*d/dx) + q` |
| 238 | `675fed14` | `Rule` | `Green's Identity` | `int_a^b (u*L[v] - v*L[u]) dx = [p*(u*v' - u'*v)]_a^b` |
| 239 | `0ff785c2` | `Rule` | `Exact Linear Second-Order ODE` | `a_2*y'' + a_1*y' + a_0*y = 0 is exact iff a_2'' - a_1' + a_0 = 0, then (a_2*y' + (a_1 - a_2')*y)' = 0` |
| 240 | `2428556e` | `Rule` | `Adjoint ODE` | `L*[v] = (a_2*v)'' - (a_1*v)' + a_0*v; L is self-adjoint iff a_2' = a_1` |
| 241 | `3082de31` | `Rule` | `Integrating Factor of Linear Second-Order ODE` | `mu solves the adjoint equation L*[mu] = 0` |
| 242 | `04faca6d` | `Rule` | `Dimension of Solution Space` | `n-th order linear homogeneous ODE with continuous coefficients has solution space of dimension n` |
| 243 | `e7e32910` | `Rule` | `Existence on Whole Interval` | `linear ODE with continuous coefficients on interval I has unique solution on all of I for any IVP` |


#### P04.C02 Second-Order Linear Table  (leaves 244..311, 68 leaves)

| ord | key | kind | expression | general solution / key result |
|---:|:---|:---|:---|:---|
| | | | **Constant Coefficients** | |
| 244 | `e9384dab` | `Row` | `y'' + y = 0` | `C_1*cos(x) + C_2*sin(x)` |
| 245 | `e7df0961` | `Row` | `y'' - y = 0` | `C_1*e**x + C_2*e**(-x) = A*cosh(x) + B*sinh(x)` |
| 246 | `58c9cfae` | `Row` | `y'' + k**2*y = 0` | `C_1*cos(k*x) + C_2*sin(k*x)` |
| 247 | `c6d62a04` | `Row` | `y'' - k**2*y = 0` | `C_1*cosh(k*x) + C_2*sinh(k*x)` |
| 248 | `5c95ddbf` | `Row` | `y'' = 0` | `C_1 + C_2*x` |
| 249 | `e577501e` | `Row` | `y'' + 2*y' + y = 0` | `(C_1 + C_2*x)*e**(-x)` |
| 250 | `9d7051cd` | `Row` | `y'' - 2*y' + 5*y = 0` | `e**x*(C_1*cos(2*x) + C_2*sin(2*x))` |
| 251 | `0a3bba29` | `Row` | `y'' - 3*y' + 2*y = 0` | `C_1*e**x + C_2*e**(2*x)` |
| 252 | `52bd406d` | `Row` | `y'' + 2*a*y' + b*y = 0` | `e**(-a*x)*(C_1*e**(sqrt(a**2 - b)*x) + C_2*e**(-sqrt(a**2 - b)*x))` |
| 253 | `051cb898` | `Row` | `y''' - y = 0` | `C_1*e**x + e**(-x/2)*(C_2*cos(sqrt(3)*x/2) + C_3*sin(sqrt(3)*x/2))` |
| 254 | `7cbe950a` | `Row` | `y''' + y = 0` | `C_1*e**(-x) + e**(x/2)*(C_2*cos(sqrt(3)*x/2) + C_3*sin(sqrt(3)*x/2))` |
| 255 | `34aa774f` | `Row` | `y'''' - y = 0` | `C_1*e**x + C_2*e**(-x) + C_3*cos(x) + C_4*sin(x)` |
| 256 | `0e4e190d` | `Row` | `y'''' + y = 0` | `e**(x/sqrt(2))*(A*cos(x/sqrt(2)) + B*sin(x/sqrt(2))) + e**(-x/sqrt(2))*(C*cos(x/sqrt(2)) + D*sin(x/sqrt(2)))` |
| 257 | `08b47e57` | `Row` | `y'''' + 4*y = 0` | `e**x*(C_1*cos(x) + C_2*sin(x)) + e**(-x)*(C_3*cos(x) + C_4*sin(x))` |
| 258 | `e60a2528` | `Row` | `y**(4) + 2*y'' + y = 0` | `(C_1 + C_2*x)*cos(x) + (C_3 + C_4*x)*sin(x)` |
| 259 | `a37b46ec` | `Row` | `y**(n) = 0` | `polynomial of degree <= n - 1` |
| 260 | `7543043a` | `Row` | `y**(n) - y = 0` | `sum_(k=0..n-1) C_k*exp(w_k*x), w_k = e**(2*pi*i*k/n) (n-th roots of unity)` |
| 261 | `ac5d9675` | `Row` | `(D - a)**m y = 0` | `e**(a*x)*(C_0 + C_1*x + ... + C_(m-1)*x**(m-1))` |
| 262 | `1913833f` | `Row` | `y'' + 2*y' + 5*y = 0` | `e**(-x)*(C_1*cos(2*x) + C_2*sin(2*x)) (underdamped)` |
| 263 | `cf23b7d2` | `Row` | `y'' + 4*y' + 4*y = 0` | `(C_1 + C_2*x)*e**(-2*x) (critically damped)` |
| 264 | `c5e119b3` | `Row` | `y'' + 5*y' + 4*y = 0` | `C_1*e**(-x) + C_2*e**(-4*x) (overdamped)` |
| | | | **Undetermined Coefficients Table** | |
| 265 | `5c00ab48` | `Row` | `Forcing g = P_m(x) (polynomial degree m)` | `y_p = x**s*Q_m(x), s = multiplicity of root 0 of the characteristic polynomial` |
| 266 | `4b987377` | `Row` | `Forcing g = P_m(x)*e**(a*x)` | `y_p = x**s*Q_m(x)*e**(a*x), s = multiplicity of a as root` |
| 267 | `7729eed9` | `Row` | `Forcing g = e**(a*x)*(P(x)*cos(b*x) + R(x)*sin(b*x))` | `y_p = x**s*e**(a*x)*(Q_1(x)*cos(b*x) + Q_2(x)*sin(b*x)), deg Q_i = max(deg P, deg R), s = multiplicity of a + i*b` |
| 268 | `b4f3ee23` | `Row` | `y'' + y = x**2` | `y_p = x**2 - 2` |
| 269 | `f86c3f12` | `Row` | `y'' - y = e**x` | `y_p = (x/2)*e**x` |
| 270 | `95e2b7a0` | `Row` | `y'' + y = sin(x)` | `y_p = -(x/2)*cos(x)` |
| 271 | `7f9c14eb` | `Row` | `y'' + y = cos(x)` | `y_p = (x/2)*sin(x)` |
| 272 | `e196c5d2` | `Row` | `y'' + 4*y = sin(2*x)` | `y_p = -(x/4)*cos(2*x)` |
| 273 | `980808f0` | `Row` | `y'' + 3*y' + 2*y = e**(-x)` | `y_p = x*e**(-x)` |
| 274 | `36ca611d` | `Row` | `y'' - 2*y' + y = e**x` | `y_p = (x**2/2)*e**x` |
| 275 | `51086d5e` | `Row` | `y'' + y' = x` | `y_p = x**2/2 - x` |
| 276 | `c0976c19` | `Row` | `y'' - 4*y = x*e**(2*x)` | `y_p = e**(2*x)*(x**2/8 - x/16)` |
| 277 | `39e8122f` | `Row` | `y'' + 2*y' + 2*y = e**(-x)*cos(x)` | `y_p = (x/2)*e**(-x)*sin(x)` |
| 278 | `31611355` | `Row` | `y'' + w**2*y = cos(w*x)` | `y_p = (x/(2*w))*sin(w*x) (resonance)` |
| 279 | `9ecb6f61` | `Row` | `y'' + w_0**2*y = cos(w*x), w != w_0` | `y_p = cos(w*x)/(w_0**2 - w**2)` |
| 280 | `f55b6919` | `Row` | `y'' + w_0**2*y = cos(w*x), y(0) = y'(0) = 0 (beats)` | `y = (cos(w*x) - cos(w_0*x))/(w_0**2 - w**2) = (2/(w_0**2 - w**2))*sin((w_0 + w)*x/2)*sin((w_0 - w)*x/2)` |
| 281 | `51b10778` | `Row` | `y'' + y = sec(x) (variation of parameters)` | `y_p = cos(x)*ln(cos(x)) + x*sin(x), abs(x) < pi/2` |
| 282 | `ea1f2dc7` | `Row` | `y'' + y = tan(x)` | `y_p = -cos(x)*ln(sec(x) + tan(x)), abs(x) < pi/2` |
| 283 | `2c8e52cf` | `Row` | `y'' + y = csc(x)` | `y_p = -x*cos(x) + sin(x)*ln(sin(x)), 0 < x < pi` |
| 284 | `88fd9b11` | `Row` | `y'' - y = 1/x` | `y_p = (1/2)*(e**x*int e**(-s)/s ds - e**(-x)*int e**s/s ds), via exponential integrals` |
| 285 | `31b7d74a` | `Row` | `y'' - 2*y' + y = e**x/x` | `y_p = x*e**x*ln(x) - x*e**x (x > 0)` |
| 286 | `ce0a3136` | `Row` | `y'' + 2*y' + y = e**(-x)*ln(x)` | `y_p = e**(-x)*((x**2/2)*ln(x) - (3/4)*x**2) (x > 0)` |
| | | | **Euler-Cauchy and Reducible Equations** | |
| 287 | `33cd307f` | `Row` | `x**2*y'' - 2*y = 0` | `C_1*x**2 + C_2/x (x > 0)` |
| 288 | `7ee1dc4e` | `Row` | `x**2*y'' + x*y' + y = 0` | `C_1*cos(ln x) + C_2*sin(ln x)` |
| 289 | `976e0388` | `Row` | `x**2*y'' - x*y' + y = 0` | `(C_1 + C_2*ln x)*x` |
| 290 | `f0c5d4b2` | `Row` | `x**2*y'' + x*y' - n**2*y = 0` | `C_1*x**n + C_2*x**(-n) (n != 0); n = 0: C_1 + C_2*ln x` |
| 291 | `af0f1f63` | `Row` | `x**2*y'' + 3*x*y' + y = 0` | `(C_1 + C_2*ln x)/x` |
| 292 | `f4c0f8fd` | `Row` | `x**3*y''' + 3*x**2*y'' + x*y' = 0` | `C_1 + C_2*ln x + C_3*(ln x)**2` |
| 293 | `ad5cc269` | `Row` | `x**2*y'' + a*x*y' + b*y = x**m (non-resonant)` | `y_p = x**m/(m*(m-1) + a*m + b) if denominator != 0` |
| 294 | `61b1bcbf` | `Row` | `(a*x + b)**2*y'' + A*(a*x + b)*y' + B*y = 0` | `sub a*x + b = e**t, constant coefficients` |
| 295 | `61483291` | `Row` | `y'' = f(y) (conservative)` | `(1/2)*y'**2 - int f dy = E; x = int dy/sqrt(2*E + 2*F(y)), F' = f` |
| 296 | `88c194f0` | `Row` | `y'' = f(y') (missing x, y)` | `p = y': x = int dp/f(p) + C_1, y = int p dx` |
| 297 | `6ea90ce8` | `Row` | `y'' = f(x)` | `y = int int f + C_1*x + C_2` |
| 298 | `0533e061` | `Row` | `y'' = 2*y**3` | `first integral y'**2 = y**4 + C` |
| 299 | `a1952dcf` | `Row` | `y'' = e**y` | `first integral y'**2 = 2*e**y + C (quadrature x = int dy/sqrt(2*e**y + C))` |
| 300 | `43c384c6` | `Row` | `y'' + y'**2 = 0` | `y = ln(x + C_1) + C_2` |
| 301 | `d1bd4439` | `Row` | `y'' = y'**2/y` | `y = C_2*e**(C_1*x) (or y = const)` |
| 302 | `c67e50d7` | `Row` | `x*y'' = y'` | `y = C_1*x**2 + C_2` |
| 303 | `cfd60a30` | `Row` | `x*y'' + y' = 0` | `y = C_1*ln x + C_2` |
| 304 | `c332e618` | `Row` | `y*y'' = y'**2` | `y = C_2*e**(C_1*x) (or y = const)` |
| 305 | `7bb2c05f` | `Row` | `y*y'' + y'**2 = 0` | `y**2 = C_1*x + C_2` |
| 306 | `b6541b14` | `Row` | `y'' = (1 + y'**2)**(3/2)/R` | `constant curvature 1/R: circle (x - a)**2 + (y - b)**2 = R**2 (branch y'' > 0 lower arc of circle)` |
| 307 | `8fcc15fd` | `Row` | `Catenary y'' = (1/a)*sqrt(1 + y'**2)` | `y = a*cosh((x - c)/a) + b` |
| 308 | `fdc760ea` | `Row` | `Brachistochrone (1 + y'**2)*y = 2*R` | `cycloid x = R*(t - sin t), y = R*(1 - cos t)` |
| 309 | `22781dbc` | `Row` | `Homogeneous in y: F(x, y, y', y'') with F(x, k*y, k*y', k*y'') = k**m*F` | `sub y = exp(int u dx) gives a first-order equation (Riccati-type) for u` |
| 310 | `a462e70a` | `Row` | `Equidimensional in x: F(k*x, y, y'/k, y''/k**2) = F` | `sub x = e**t, then missing t` |
| 311 | `b9aa7b0d` | `Row` | `Scale-invariant (Emden-Fowler type) y'' = A*x**n*y**m` | `scaling group x -> a*x, y -> a**((n+2)/(1-m))*y: reduces order by Lie method` |


### Part P05 — LINEAR SYSTEMS, MATRIX EXPONENTIAL, FLOQUET AND PHASE PORTRAITS  (leaves 312..395)


#### P05.C01 Linear System Rules  (leaves 312..347, 36 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 312 | `349ac44e` | `Rule` | `Matrix Exponential Definition` | `e**(A*t) = sum_(k=0..inf) (A*t)**k/k!, converges for all square A; d/dt e**(A*t) = A*e**(A*t)` |
| 313 | `831802aa` | `Rule` | `Matrix Exponential Properties` | `e**(A+B) = e**A*e**B if A*B = B*A; (e**A)**(-1) = e**(-A); e**(P*A*P**(-1)) = P*e**A*P**(-1)` |
| 314 | `2995edf3` | `Rule` | `Determinant of Exponential (Liouville/Jacobi)` | `det(e**A) = e**(tr A)` |
| 315 | `5506e789` | `Rule` | `Spectral Mapping` | `eigenvalues of e**A are e**(lambda_i) with the same algebraic multiplicities` |
| 316 | `e445eace` | `Rule` | `Exponential Norm Bound` | `norm(e**(A*t)) <= e**(mu(A)*t), mu(A) = lambda_max((A + A**T)/2) (logarithmic norm), t >= 0` |
| 317 | `822be6db` | `Rule` | `Spectral Abscissa Growth` | `norm(e**(A*t)) <= C*(1 + t)**(m-1)*e**(alpha*t), alpha = max Re(lambda), m = largest Jordan block size on the axis alpha` |
| 318 | `9ffec4c7` | `Rule` | `Jordan Block Exponential` | `J = lambda*I + N (N nilpotent, size m) => e**(J*t) = e**(lambda*t)*sum_(k=0..m-1) N**k*t**k/k!` |
| 319 | `57b3fec7` | `Rule` | `Eigen-Method for x' = A*x` | `each eigenpair (lambda, v) gives solution e**(lambda*t)*v; n independent eigenvectors give a fundamental set` |
| 320 | `03c4a8eb` | `Rule` | `Complex Eigenpair Real Solutions` | `lambda = a + i*b, v = u + i*w => e**(a*t)*(u*cos(b*t) - w*sin(b*t)) and e**(a*t)*(u*sin(b*t) + w*cos(b*t))` |
| 321 | `75d9b4a0` | `Rule` | `Generalized Eigenvector Solutions` | `(A - lambda*I)v_2 = v_1 => solutions e**(lambda*t)*v_1 and e**(lambda*t)*(t*v_1 + v_2)` |
| 322 | `61dccb64` | `Rule` | `Cayley-Hamilton Exponential` | `e**(A*t) = sum_(k=0..n-1) c_k(t)*A**k with c_k solving the scalar ODE p(D)c = 0 (p = char. polynomial) and c_k**(j)(0) = delta_(jk)` |
| 323 | `71645628` | `Rule` | `Putzer Algorithm` | `e**(A*t) = sum_(k=0..n-1) r_(k+1)(t)*P_k with P_0 = I, P_k = prod_(j<=k)(A - lambda_j*I); r_1' = lambda_1*r_1, r_(k+1)' = lambda_(k+1)*r_(k+1) + r_k, r_1(0) = 1, r_k(0) = 0` |
| 324 | `18c3e612` | `Rule` | `Lagrange-Sylvester Interpolation` | `for diagonalizable A, e**(A*t) = sum_i e**(lambda_i*t)*prod_(j != i)(A - lambda_j*I)/(lambda_i - lambda_j)` |
| 325 | `cbb372b1` | `Rule` | `Resolvent Formula` | `e**(A*t) = (1/(2*pi*i)) contour_integral e**(z*t)*(z*I - A)**(-1) dz around the spectrum` |
| 326 | `a361ce65` | `Rule` | `Laplace Resolvent` | `L{e**(A*t)}(s) = (s*I - A)**(-1) for Re(s) > max Re(lambda)` |
| 327 | `b73576f9` | `Rule` | `Fundamental Matrix` | `Phi' = A(t)*Phi with det Phi != 0; any other fundamental matrix is Phi*C (C constant invertible)` |
| 328 | `9fc9d331` | `Rule` | `Liouville's Formula for Systems` | `det Phi(t) = det Phi(t_0)*exp(int_(t_0..t) tr A(s) ds)` |
| 329 | `522ec326` | `Rule` | `Transition Matrix Properties` | `Phi(t, s) = Phi(t)*Phi(s)**(-1); Phi(t, s)*Phi(s, r) = Phi(t, r); d/dt Phi(t, s) = A(t)*Phi(t, s)` |
| 330 | `7c2c4597` | `Rule` | `Peano-Baker Series` | `Phi(t, s) = I + int_s^t A(r_1) dr_1 + int_s^t A(r_1) int_s^(r_1) A(r_2) dr_2 dr_1 + ...` |
| 331 | `bae69577` | `Rule` | `Magnus Expansion` | `Phi(t) = exp(Omega(t)), Omega = int A + (1/2) int_0^t int_0^(s_1) [A(s_1), A(s_2)] ds_2 ds_1 + ...` |
| 332 | `e3d232dd` | `Rule` | `Commuting Coefficient Case` | `if A(t)*A(s) = A(s)*A(t) for all t, s then Phi(t) = exp(int_0^t A(s) ds)` |
| 333 | `df97a84d` | `Rule` | `Variation of Constants (Duhamel)` | `x' = A*x + g(t), x(t_0) = x_0 => x(t) = e**(A*(t - t_0))*x_0 + int_(t_0..t) e**(A*(t - s))*g(s) ds` |
| 334 | `6d7fabcd` | `Rule` | `Adjoint System` | `y' = -A(t)**T*y has fundamental matrix (Phi**T)**(-1); y**T*x is constant along solutions of both` |
| 335 | `44de7600` | `Rule` | `Reduction of Systems to Scalar ODE` | `x' = A*x with cyclic vector => x_1 solves the scalar ODE given by the characteristic polynomial of A` |
| 336 | `d3d6945c` | `Rule` | `Companion Matrix` | `y**(n) + a_(n-1)*y**(n-1) + ... + a_0*y = 0 <=> x' = C*x, characteristic polynomial of C is lambda**n + a_(n-1)*lambda**(n-1) + ... + a_0` |
| 337 | `b5548f95` | `Rule` | `Floquet Theorem` | `x' = A(t)*x, A(t + T) = A(t) => Phi(t + T) = Phi(t)*Monodromy, Monodromy = Phi(0)**(-1)*Phi(T); Phi(t) = P(t)*e**(B*t) with P T-periodic` |
| 338 | `9a782e9a` | `Rule` | `Floquet Multipliers and Exponents` | `multipliers mu_i = eig(Monodromy); exponents rho_i with mu_i = e**(rho_i*T) (rho_i defined mod 2*pi*i/T)` |
| 339 | `326c4d3a` | `Rule` | `Floquet Stability` | `zero solution asymptotically stable iff all abs(mu_i) < 1; stable iff abs(mu_i) <= 1 with semisimple unit-modulus multipliers` |
| 340 | `44792127` | `Rule` | `Floquet Multiplier Product` | `mu_1*...*mu_n = exp(int_0^T tr A(s) ds)` |
| 341 | `970a8b08` | `Rule` | `Floquet Real Square` | `real A(t) => Monodromy**2 = e**(2*T*B) with real B (period-doubling to get real Floquet form)` |
| 342 | `422489de` | `Rule` | `Hill's Equation y'' + q(t)*y = 0, q(t + T) = q(t)` | `multipliers satisfy mu**2 - Delta*mu + 1 = 0, Delta = tr Monodromy; stable if abs(Delta) < 2, unstable if abs(Delta) > 2` |
| 343 | `45dbb3f8` | `Rule` | `Lyapunov Floquet Reduction` | `x = P(t)*z turns x' = A(t)*x into constant-coefficient z' = B*z` |
| 344 | `935cb9d9` | `Rule` | `Lyapunov Equation (Continuous)` | `A**T*P + P*A = -Q has unique solution P = int_0^inf e**(A**T*t)*Q*e**(A*t) dt if A Hurwitz (Q > 0 gives P > 0)` |
| 345 | `eac09751` | `Rule` | `Stable Subspace Decomposition` | `R**n = E_s + E_c + E_u, spans of generalized eigenvectors with Re(lambda) <0, =0, >0; each invariant` |
| 346 | `30d89378` | `Rule` | `Hyperbolic Linear System: no eigenvalue on the imaginary axis; flow topologically conjugate to contraction x` | `-x on E_s and expansion on E_u` |
| 347 | `632736e2` | `Rule` | `Exponential Dichotomy` | `x' = A(t)*x splits as stable and unstable solutions with norm(Phi(t)*P*Phi(s)**(-1)) <= K*e**(-a*(t-s)), t >= s, and complementary estimate for t <= s` |


#### P05.C02 Phase Portrait and Linear Systems Table  (leaves 348..395, 48 leaves)

| ord | key | kind | expression | classification of the origin |
|---:|:---|:---|:---|:---|
| | | | **Classification by Trace and Determinant** | |
| 348 | `d6da7355` | `Row` | `Delta < 0` | `saddle (real eigenvalues of opposite sign), unstable` |
| 349 | `b16e51f8` | `Row` | `Delta > 0, tau**2 - 4*Delta > 0, tau < 0` | `stable node (both eigenvalues real negative), asymptotically stable` |
| 350 | `bd72e20a` | `Row` | `Delta > 0, tau**2 - 4*Delta > 0, tau > 0` | `unstable node (both real positive)` |
| 351 | `ead228b6` | `Row` | `Delta > 0, tau**2 - 4*Delta < 0, tau < 0` | `stable spiral (focus), eigenvalues a +- i*b, a < 0` |
| 352 | `7ecd0184` | `Row` | `Delta > 0, tau**2 - 4*Delta < 0, tau > 0` | `unstable spiral` |
| 353 | `1c1242b0` | `Row` | `Delta > 0, tau = 0` | `center (purely imaginary eigenvalues), closed orbits (ellipses), stable not asymptotically` |
| 354 | `a6b2d2c4` | `Row` | `Delta > 0, tau**2 = 4*Delta` | `degenerate node: star (A = lambda*I) or improper node (one Jordan block)` |
| 355 | `25fb0b98` | `Row` | `Delta = 0, tau != 0` | `line of equilibria along the null space of A; other orbits are parallel lines` |
| 356 | `532d8a62` | `Row` | `Delta = 0, tau = 0, A != 0` | `shear: nilpotent A, orbits are parallel lines, linear drift` |
| 357 | `c07909a9` | `Row` | `A = 0` | `every point is an equilibrium` |
| 358 | `c88f2aae` | `Row` | `Parabola tau**2 = 4*Delta` | `boundary between nodes and spirals in the (tau, Delta) plane` |
| 359 | `78cbcda1` | `Row` | `Positive Delta axis (tau = 0)` | `boundary between stable and unstable spirals (centers)` |
| | | | **Explicit Planar Matrix Exponentials** | |
| 360 | `e4d8c47a` | `Row` | `A = [[a, 0], [0, b]]` | `e**(A*t) = diag(e**(a*t), e**(b*t))` |
| 361 | `3e3a198c` | `Row` | `A = [[a, 1], [0, a]]` | `e**(A*t) = e**(a*t)*[[1, t], [0, 1]]` |
| 362 | `a38ebee4` | `Row` | `A = [[0, -b], [b, 0]]` | `e**(A*t) = [[cos(b*t), -sin(b*t)], [sin(b*t), cos(b*t)]] (rotation)` |
| 363 | `777c387a` | `Row` | `A = [[a, -b], [b, a]]` | `e**(A*t) = e**(a*t)*[[cos(b*t), -sin(b*t)], [sin(b*t), cos(b*t)]]` |
| 364 | `b623b26a` | `Row` | `A = [[0, 1], [-w**2, 0]]` | `e**(A*t) = [[cos(w*t), sin(w*t)/w], [-w*sin(w*t), cos(w*t)]]` |
| 365 | `15ede205` | `Row` | `A = [[0, 1], [w**2, 0]]` | `e**(A*t) = [[cosh(w*t), sinh(w*t)/w], [w*sinh(w*t), cosh(w*t)]]` |
| 366 | `1b8ced58` | `Row` | `A = [[0, 1], [0, 0]]` | `e**(A*t) = [[1, t], [0, 1]]` |
| 367 | `f0f660dd` | `Row` | `A = [[0, 1], [-1, -2]] (critically damped)` | `e**(A*t) = e**(-t)*[[1 + t, t], [-t, 1 - t]]` |
| 368 | `d74751bc` | `Row` | `General 2x2, A**2 = tau*A - Delta*I` | `e**(A*t) = e**(tau*t/2)*(cosh(d*t) I + (sinh(d*t)/d)*(A - (tau/2) I)), d = sqrt(tau**2/4 - Delta)` |
| 369 | `e75eb1eb` | `Row` | `2x2 with complex eigenvalues a +- i*b` | `e**(A*t) = e**(a*t)*(cos(b*t) I + (sin(b*t)/b)*(A - a*I))` |
| 370 | `2a92ba63` | `Row` | `2x2 with repeated eigenvalue lambda` | `e**(A*t) = e**(lambda*t)*(I + t*(A - lambda*I))` |
| 371 | `05ccc17f` | `Row` | `Projection form A = lambda_1*P_1 + lambda_2*P_2` | `e**(A*t) = e**(lambda_1*t)*P_1 + e**(lambda_2*t)*P_2` |
| 372 | `3de3260a` | `Row` | `Rank-one nilpotent N, N**2 = 0` | `e**(N*t) = I + N*t` |
| 373 | `1dc76400` | `Row` | `Skew-symmetric A` | `e**(A*t) orthogonal, det = 1 (rotation group SO(n))` |
| 374 | `e259cb53` | `Row` | `Symmetric A` | `e**(A*t) symmetric positive definite with eigenvalues e**(lambda_i*t)` |
| 375 | `322e3c8d` | `Row` | `Hamiltonian A (J A symmetric)` | `e**(A*t) symplectic` |
| 376 | `585ca4e2` | `Row` | `Traceless A` | `det e**(A*t) = 1 (volume preserving)` |
| 377 | `bbe58b3d` | `Row` | `Kronecker sum A (+) B` | `e**((A (+) B)*t) = e**(A*t) (x) e**(B*t) (Kronecker product)` |
| 378 | `9c28364f` | `Row` | `Block triangular [[A, C], [0, B]]` | `e**(t*M) = [[e**(A*t), int_0^t e**(A*(t-s))*C*e**(B*s) ds], [0, e**(B*t)]]` |
| 379 | `d7d747c8` | `Row` | `Augmented matrix for forcing [[A, b], [0, 0]]` | `e**(t*M) = [[e**(A*t), A**(-1)*(e**(A*t) - I)*b], [0, 1]] (A invertible), solves x' = A*x + b` |
| | | | **Worked Planar Systems** | |
| 380 | `73b5ae3f` | `Row` | `x' = [[1, 2], [3, 2]]*x` | `eigenvalues 4, -1: saddle; x = C_1*e**(4*t)*(1, 3/2) + C_2*e**(-t)*(1, -1)` |
| 381 | `b50c9e2c` | `Row` | `x' = [[-1, 0], [0, -2]]*x` | `stable node, x = (C_1*e**(-t), C_2*e**(-2*t))` |
| 382 | `0e59dc90` | `Row` | `x' = [[0, 1], [-1, 0]]*x` | `center; x = (cos t, -sin t)*C_1 + (sin t, cos t)*C_2, circles x**2 + y**2 = const` |
| 383 | `762efc72` | `Row` | `x' = [[-1, 1], [-1, -1]]*x` | `stable spiral, eigenvalues -1 +- i` |
| 384 | `1e426b56` | `Row` | `x' = [[2, 1], [0, 2]]*x` | `unstable improper node, x = e**(2*t)*(C_1 + C_2*t, C_2)` |
| 385 | `c773caad` | `Row` | `Damped oscillator as system x' = v, v' = -w_0**2 x - 2*zeta*w_0*v` | `eigenvalues -zeta*w_0 +- w_0*sqrt(zeta**2 - 1): spiral for zeta < 1, node for zeta > 1` |
| 386 | `90a50f8a` | `Row` | `Coupled tanks / compartment model x' = [[-a, b], [a, -b]]*x` | `eigenvalues 0 and -(a + b): conserved total x_1 + x_2, relaxation to equilibrium x_1/x_2 = b/a` |
| 387 | `99cf7f85` | `Row` | `Two coupled oscillators m x_1'' = -k x_1 - k_c (x_1 - x_2) (identical)` | `normal modes: in-phase w = sqrt(k/m), out-of-phase w = sqrt((k + 2*k_c)/m)` |
| 388 | `ccda69be` | `Row` | `Jordan form n = 3 single block` | `e**(J*t) = e**(lambda*t)*[[1, t, t**2/2], [0, 1, t], [0, 0, 1]]` |
| 389 | `085636ff` | `Row` | `Stability criterion (Routh-Hurwitz, n = 2)` | `lambda**2 + a_1*lambda + a_0: Hurwitz iff a_1 > 0 and a_0 > 0` |
| 390 | `587e93de` | `Row` | `Routh-Hurwitz (n = 3)` | `lambda**3 + a_2*lambda**2 + a_1*lambda + a_0: Hurwitz iff a_2, a_1, a_0 > 0 and a_2*a_1 > a_0` |
| 391 | `d88a9651` | `Row` | `Routh-Hurwitz (n = 4)` | `lambda**4 + a_3*lambda**3 + a_2*lambda**2 + a_1*lambda + a_0: Hurwitz iff all a_i > 0, a_3*a_2 > a_1, a_3*a_2*a_1 > a_1**2 + a_3**2*a_0` |
| 392 | `9515e00c` | `Row` | `Hurwitz polynomial necessary condition` | `all coefficients of a real Hurwitz polynomial are positive` |
| 393 | `c4a976e3` | `Row` | `Lienard-Chipart criterion` | `Hurwitz iff a_i > 0 and alternate Hurwitz determinants positive (half the determinants)` |
| 394 | `d2c0b680` | `Row` | `Cohn-Schur (discrete-time) criterion for z**2 + a_1*z + a_0` | `roots in unit disk iff abs(a_0) < 1 and abs(a_1) < 1 + a_0` |
| 395 | `b92a11eb` | `Row` | `Jury test (n = 2)` | `polynomial a*z**2 + b*z + c, a > 0, has roots in unit disk iff abs(c) < a and abs(b) < a + c` |


### Part P06 — SPECIAL-FUNCTION ODES, SERIES AND ASYMPTOTIC METHODS  (leaves 396..544)


#### P06.C01 Series and Asymptotic Method Rules  (leaves 396..429, 34 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 396 | `fbb8b5ed` | `Rule` | `Ordinary Point Theorem` | `y'' + p*y' + q*y = 0 with p, q analytic at x_0 => two independent power series solutions with radius of convergence at least the distance to the nearest singularity of p or q in the complex plane` |
| 397 | `26c614bc` | `Rule` | `Regular Singular Point` | `x_0 is regular singular if (x - x_0)*p and (x - x_0)**2*q are analytic at x_0; otherwise irregular singular` |
| 398 | `020cff12` | `Rule` | `Indicial Equation` | `r*(r - 1) + p_0*r + q_0 = 0 with p_0 = lim (x - x_0)p, q_0 = lim (x - x_0)**2 q` |
| 399 | `8a32e9c8` | `Rule` | `Frobenius Case 1 (r_1 - r_2 not an integer)` | `y_i = (x - x_0)**(r_i)*sum a_n*(x - x_0)**n, two series solutions` |
| 400 | `87621e0b` | `Rule` | `Frobenius Case 2 (r_1 = r_2)` | `y_1 = x**r*sum a_n*x**n, y_2 = y_1*ln x + x**r*sum b_n*x**n` |
| 401 | `d7348c4e` | `Rule` | `Frobenius Case 3 (r_1 - r_2 = N positive integer)` | `y_1 = x**(r_1)*sum a_n*x**n (always exists), y_2 = c*y_1*ln x + x**(r_2)*sum b_n*x**n (c may be 0)` |
| 402 | `1baf12d6` | `Rule` | `Frobenius Radius of Convergence` | `Frobenius series converge at least up to the nearest other singular point` |
| 403 | `ac9e07ee` | `Rule` | `Point at Infinity Classification: x = inf is regular singular for y'' + p*y' + q*y = 0 iff x*p(x) and x**2*q(x) have finite limits as x` | `inf (sub t = 1/x)` |
| 404 | `97f8d148` | `Rule` | `Fuchs Relation` | `Fuchsian ODE of second order with n finite singularities plus infinity: sum of all indicial exponents = n - 1 (for n + 1 singular points total, sum equals n - 1)` |
| 405 | `ff96cb82` | `Rule` | `Riemann P-Symbol` | `second-order Fuchsian ODE with exactly three regular singular points (0, 1, inf) is determined by exponents (a_1, a_2; b_1, b_2; c_1, c_2) with a_1 + a_2 + b_1 + b_2 + c_1 + c_2 = 1` |
| 406 | `cffeac3c` | `Rule` | `Fuchs Theorem` | `all solutions near a regular singular point have the form of Frobenius series (with logs); irregular points can have essential singular behavior` |
| 407 | `bea8a6a9` | `Rule` | `Irregular Singular Point Rank (Poincare rank)` | `y'' = x**k*y has an irregular singular point at infinity of rank (k + 2)/2` |
| 408 | `013fe1dc` | `Rule` | `Thome Normal Solution` | `formal solution at irregular point exp(Q(1/x))*x**rho*sum c_n*x**n, usually divergent asymptotic series` |
| 409 | `46e7a5cd` | `Rule` | `Stokes Phenomenon` | `asymptotic expansions of a solution change coefficients across Stokes lines (e.g. Airy functions at arg x = +-2*pi/3)` |
| 410 | `1db66cea` | `Rule` | `Liouville-Green (WKB) Approximation` | `y'' = (lambda**2*f + g)*y, y ~ f**(-1/4)*exp(+-lambda*int sqrt(f) dx) with error bound controlled by the variation of the error-control function` |
| 411 | `535f49fb` | `Rule` | `WKB Connection Formula (turning point)` | `y'' + (1/eps**2)*Q*y = 0 with Q simple zero at a: solutions connect via Airy functions, giving Bohr-Sommerfeld quantization` |
| 412 | `1229a9fc` | `Rule` | `Bohr-Sommerfeld Quantization` | `int_(x_1..x_2) sqrt(2*m*(E - V(x))) dx = (n + 1/2)*pi*hbar for smooth wells with two turning points` |
| 413 | `f92ac835` | `Rule` | `WKB Error Estimate` | `relative error O(eps) away from turning points for eps**2*y'' = Q*y` |
| 414 | `e608107b` | `Rule` | `Langer Uniform Transformation` | `improved WKB near regular singular points replaces l*(l + 1) by (l + 1/2)**2` |
| 415 | `76948815` | `Rule` | `Laplace Method for Integrals: int_a^b e**(lambda*phi(x)) g(x) dx ~ g(x_0)*sqrt(2*pi/(lambda*abs(phi''(x_0))))*e**(lambda*phi(x_0)) at interior maximum x_0 (lambda` | `inf)` |
| 416 | `b7bcb70a` | `Rule` | `Stationary Phase` | `int g(x)*e**(i*lambda*phi(x)) dx ~ g(x_0)*sqrt(2*pi/(lambda*abs(phi''(x_0))))*e**(i*lambda*phi(x_0) + i*(pi/4)*sgn(phi''(x_0))) at a nondegenerate stationary point` |
| 417 | `9d24aa2b` | `Rule` | `Steepest Descent Method` | `deform contour through saddle points of phi in the complex plane where Im(phi) is constant` |
| 418 | `bd224915` | `Rule` | `Laplace-Type Integral Solution of ODEs` | `y(x) = int_C e**(x*t)*v(t) dt solves a linear ODE with polynomial coefficients when v satisfies the transformed first-order ODE and boundary terms vanish` |
| 419 | `1e55278a` | `Rule` | `Boundary Layer Thickness` | `eps*y'' + a(x)*y' + b(x)*y = 0, a > 0 on [0,1], layer at x = 0 of width O(eps/a(0)) with inner variable xi = x/eps` |
| 420 | `3c0117ee` | `Rule` | `Outer-Inner Matching (Van Dyke): lim of inner solution as xi` | `inf equals lim of outer solution as x -> 0` |
| 421 | `57f2a88f` | `Rule` | `Multiple Scales Method` | `slowly varying amplitude for y'' + y + eps*h(y, y') = 0 via T = eps*t, solvability condition removes secular terms` |
| 422 | `62eb5f92` | `Rule` | `Averaging Method` | `x' = eps*f(t, x) with f T-periodic: x(t) = z(t) + O(eps) on t = O(1/eps), z' = eps*(1/T)*int_0^T f(s, z) ds` |
| 423 | `690e2873` | `Rule` | `Poincare-Lindstedt Method` | `y'' + y + eps*y**3 = 0 has frequency w = 1 + (3/8)*eps*A**2 - (21/256)*eps**2*A**4 + ... for amplitude A` |
| 424 | `e2e600db` | `Rule` | `Regular Perturbation Expansion` | `y = y_0 + eps*y_1 + ... with y_j solving the linearized problem about y_0 with forcing from lower orders` |
| 425 | `a6c2acbe` | `Rule` | `Secular Term` | `terms like t*sin(t) in naive expansions signal nonuniformity, repaired by multiple scales or Lindstedt` |
| 426 | `268a9c97` | `Rule` | `Singular Perturbation Tikhonov Theorem` | `eps*y' = f(x, y), x' = g(x, y), f_y < 0 along slow manifold f = 0 => solutions approach the slow manifold uniformly` |
| 427 | `a9bd5cf2` | `Rule` | `Fenichel Theory` | `normally hyperbolic slow manifolds persist as invariant slow manifolds for small eps > 0` |
| 428 | `4865073e` | `Rule` | `Asymptotic Expansion of Bessel at Large x` | `J_nu(x) ~ sqrt(2/(pi*x))*(cos(x - nu*pi/2 - pi/4) - ((4*nu**2 - 1)/(8*x))*sin(x - nu*pi/2 - pi/4) + ...)` |
| 429 | `de3e2c95` | `Rule` | `Newton Polygon Method` | `dominant balance of terms in the ODE at a singular point determines the leading exponents (formal solutions)` |


#### P06.C02 Classical Special-Function ODE Table  (leaves 430..544, 115 leaves)

| ord | key | kind | expression | solutions and key facts |
|---:|:---|:---|:---|:---|
| | | | **Bessel Family** | |
| 430 | `3c8e6d13` | `Row` | `Bessel x**2*y'' + x*y' + (x**2 - nu**2)*y = 0` | `J_nu(x) = sum_(k=0..inf) (-1)**k/(k!*Gamma(k + nu + 1))*(x/2)**(2*k + nu); Y_nu = (J_nu*cos(nu*pi) - J_(-nu))/sin(nu*pi)` |
| 431 | `889caa4b` | `Row` | `Bessel order 0` | `J_0(x) = sum (-1)**k*(x/2)**(2*k)/(k!)**2, J_0(0) = 1; Y_0(x) = (2/pi)*(ln(x/2) + gamma)*J_0(x) + ...` |
| 432 | `b85de18b` | `Row` | `Bessel half-integer nu = 1/2` | `J_(1/2)(x) = sqrt(2/(pi*x))*sin(x); J_(-1/2)(x) = sqrt(2/(pi*x))*cos(x)` |
| 433 | `8eba899f` | `Row` | `Bessel nu = 3/2` | `J_(3/2)(x) = sqrt(2/(pi*x))*(sin(x)/x - cos(x))` |
| 434 | `e85e47ab` | `Row` | `Bessel Wronskian` | `W(J_nu, Y_nu)(x) = 2/(pi*x); W(J_nu, J_(-nu)) = -2*sin(nu*pi)/(pi*x)` |
| 435 | `35bb3e26` | `Row` | `Bessel recurrences` | `J_(nu-1) + J_(nu+1) = (2*nu/x)*J_nu; J_(nu-1) - J_(nu+1) = 2*J_nu'; (x**nu*J_nu)' = x**nu*J_(nu-1); (x**(-nu)*J_nu)' = -x**(-nu)*J_(nu+1)` |
| 436 | `ef0e6cbf` | `Row` | `Bessel derivative at zero order` | `J_0' = -J_1; J_1' = J_0 - J_1/x` |
| 437 | `c0158bcd` | `Row` | `Bessel integral representation (integer n)` | `J_n(x) = (1/pi)*int_0^pi cos(n*tau - x*sin(tau)) d tau` |
| 438 | `efa4c59b` | `Row` | `Bessel generating function` | `e**((x/2)*(t - 1/t)) = sum_(n=-inf..inf) J_n(x)*t**n` |
| 439 | `1f1d1e0a` | `Row` | `Jacobi-Anger expansion` | `e**(i*x*sin(theta)) = sum_n J_n(x)*e**(i*n*theta); cos(x*sin theta) = J_0 + 2*sum J_(2k)*cos(2*k*theta)` |
| 440 | `d44a933d` | `Row` | `Bessel addition theorem` | `J_n(x + y) = sum_k J_k(x)*J_(n-k)(y)` |
| 441 | `4c1f25ce` | `Row` | `Bessel zeros` | `j_(nu,k) ~ (k + nu/2 - 1/4)*pi for large k (McMahon); first zeros of J_0: 2.4048, 5.5201, 8.6537` |
| 442 | `4e1da0b8` | `Row` | `Bessel orthogonality` | `int_0^1 x*J_nu(a*x)*J_nu(b*x) dx = 0 for distinct zeros a, b of J_nu; norm (1/2)*J_(nu+1)(a)**2` |
| 443 | `edd7e125` | `Row` | `Hankel functions` | `H_nu^(1) = J_nu + i*Y_nu, H_nu^(2) = J_nu - i*Y_nu; H_nu^(1)(x) ~ sqrt(2/(pi*x))*e**(i*(x - nu*pi/2 - pi/4))` |
| 444 | `b9c38cf5` | `Row` | `Modified Bessel I_nu` | `I_nu(x) = sum_k (x/2)**(2*k + nu)/(k!*Gamma(k + nu + 1)) = i**(-nu)*J_nu(i*x); I_nu(x) ~ e**x/sqrt(2*pi*x)` |
| 445 | `92af6517` | `Row` | `Modified Bessel K_nu` | `K_nu(x) = (pi/2)*(I_(-nu) - I_nu)/sin(nu*pi); K_nu(x) ~ sqrt(pi/(2*x))*e**(-x)` |
| 446 | `06959d4a` | `Row` | `Modified Bessel half-integer` | `K_(1/2)(x) = sqrt(pi/(2*x))*e**(-x); I_(1/2)(x) = sqrt(2/(pi*x))*sinh(x)` |
| 447 | `eac6e1ca` | `Row` | `Modified Bessel Wronskian` | `W(I_nu, K_nu)(x) = -1/x` |
| 448 | `a5d9bca2` | `Row` | `Spherical Bessel x**2*y'' + 2*x*y' + (x**2 - l*(l + 1))*y = 0` | `j_l(x) = sqrt(pi/(2*x))*J_(l+1/2)(x); j_0 = sin(x)/x; j_1 = sin(x)/x**2 - cos(x)/x; y_0 = -cos(x)/x` |
| 449 | `018a96c1` | `Row` | `Generalized Bessel x**2*y'' + (1 - 2*a)*x*y' + (b**2*c**2*x**(2*c) + a**2 - nu**2*c**2)*y = 0` | `y = x**a*Z_nu(b*x**c) (Z any cylinder function)` |
| 450 | `924000ba` | `Row` | `y'' + (a**2 - (nu**2 - 1/4)/x**2)*y = 0` | `y = sqrt(x)*Z_nu(a*x)` |
| 451 | `b9337d09` | `Row` | `y' = x**2 + y**2 (Riccati-Bessel)` | `y = -u'/u, u = sqrt(x)*(C_1*J_(1/4)(x**2/2) + C_2*J_(-1/4)(x**2/2))` |
| 452 | `b87e2134` | `Row` | `y'' + x**m*y = 0` | `y = sqrt(x)*Z_(1/(m+2))((2/(m+2))*x**((m+2)/2)) (m != -2)` |
| 453 | `8b8b168a` | `Row` | `Kelvin functions y'' + y'/x - i*y = 0` | `ber(x) + i*bei(x) = J_0(x*e**(3*i*pi/4))` |
| 454 | `b555b855` | `Row` | `Struve H_nu: x**2*y'' + x*y' + (x**2 - nu**2)*y = (4*(x/2)**(nu+1))/(sqrt(pi)*Gamma(nu + 1/2))` | `particular solution H_nu(x) = sum (-1)**k*(x/2)**(2*k+nu+1)/(Gamma(k + 3/2)*Gamma(k + nu + 3/2))` |
| | | | **Legendre Family** | |
| 455 | `e1c4bbe0` | `Row` | `Legendre (1 - x**2)*y'' - 2*x*y' + n*(n + 1)*y = 0` | `P_n(x) = (1/(2**n*n!))*d**n/dx**n (x**2 - 1)**n (Rodrigues); P_n(1) = 1, P_n(-x) = (-1)**n*P_n(x)` |
| 456 | `3fc05d70` | `Row` | `Legendre polynomials` | `P_0 = 1, P_1 = x, P_2 = (3*x**2 - 1)/2, P_3 = (5*x**3 - 3*x)/2, P_4 = (35*x**4 - 30*x**2 + 3)/8` |
| 457 | `bc60ef7f` | `Row` | `Legendre recurrence` | `(n + 1)*P_(n+1) = (2*n + 1)*x*P_n - n*P_(n-1)` |
| 458 | `5c5926a4` | `Row` | `Legendre derivative relation` | `(1 - x**2)*P_n' = n*(P_(n-1) - x*P_n); P_(n+1)' - P_(n-1)' = (2*n + 1)*P_n` |
| 459 | `39487ab9` | `Row` | `Legendre generating function` | `1/sqrt(1 - 2*x*t + t**2) = sum_n P_n(x)*t**n (abs(t) < 1)` |
| 460 | `b6383392` | `Row` | `Legendre orthogonality` | `int_(-1..1) P_m*P_n dx = 2*delta_(mn)/(2*n + 1)` |
| 461 | `d69c815b` | `Row` | `Legendre Q_n second kind` | `Q_n(x) = (1/2)*P_n(x)*ln((1 + x)/(1 - x)) - W_(n-1)(x); Q_0 = (1/2)*ln((1 + x)/(1 - x)) = atanh(x); Q_1 = x*atanh(x) - 1` |
| 462 | `7abb60f1` | `Row` | `Legendre Laplace integral` | `P_n(x) = (1/pi)*int_0^pi (x + sqrt(x**2 - 1)*cos(phi))**n d phi` |
| 463 | `da586c27` | `Row` | `Legendre addition theorem` | `P_l(cos gamma) = (4*pi/(2*l + 1))*sum_(m=-l..l) Y_l^m(theta,phi)*conj(Y_l^m(theta',phi'))` |
| 464 | `8389fa05` | `Row` | `Associated Legendre (1 - x**2)*y'' - 2*x*y' + (n*(n + 1) - m**2/(1 - x**2))*y = 0` | `P_n^m(x) = (-1)**m*(1 - x**2)**(m/2)*d**m/dx**m P_n(x) (Condon-Shortley phase)` |
| 465 | `2f33c6e0` | `Row` | `Associated Legendre orthogonality` | `int_(-1..1) P_l^m*P_k^m dx = (2/(2*l + 1))*((l + m)!/(l - m)!)*delta_(lk)` |
| 466 | `cf91ccf1` | `Row` | `Associated Legendre low order` | `P_1^1 = -sqrt(1 - x**2); P_2^1 = -3*x*sqrt(1 - x**2); P_2^2 = 3*(1 - x**2)` |
| 467 | `1211e9cc` | `Row` | `Spherical harmonics` | `Y_l^m(theta, phi) = sqrt((2*l + 1)/(4*pi)*(l - m)!/(l + m)!)*P_l^m(cos theta)*e**(i*m*phi), orthonormal on S**2` |
| 468 | `1edece86` | `Row` | `Legendre functions of nonintegral degree` | `singular at x = -1 unless nu integer; P_nu(x) = 2F1(-nu, nu + 1; 1; (1 - x)/2)` |
| | | | **Hermite, Laguerre, Chebyshev, Gegenbauer, Jacobi** | |
| 469 | `056b6b0a` | `Row` | `Hermite physicists' y'' - 2*x*y' + 2*n*y = 0` | `H_0 = 1, H_1 = 2*x, H_2 = 4*x**2 - 2, H_3 = 8*x**3 - 12*x, H_4 = 16*x**4 - 48*x**2 + 12` |
| 470 | `00d9fcc3` | `Row` | `Hermite recurrence` | `H_(n+1) = 2*x*H_n - 2*n*H_(n-1); H_n' = 2*n*H_(n-1)` |
| 471 | `2e3da796` | `Row` | `Hermite orthogonality` | `int_R H_m*H_n*e**(-x**2) dx = sqrt(pi)*2**n*n!*delta_(mn)` |
| 472 | `8cc6ec9d` | `Row` | `Hermite generating function` | `e**(2*x*t - t**2) = sum_n H_n(x)*t**n/n!` |
| 473 | `1ca5a35d` | `Row` | `Hermite probabilists' y'' - x*y' + n*y = 0` | `He_n(x) = 2**(-n/2)*H_n(x/sqrt(2)); He_2 = x**2 - 1, He_3 = x**3 - 3*x; weight e**(-x**2/2), norm sqrt(2*pi)*n!` |
| 474 | `1a07226f` | `Row` | `Hermite functions (oscillator)` | `psi_n(x) = (2**n*n!*sqrt(pi))**(-1/2)*H_n(x)*e**(-x**2/2) solves psi'' + (2*n + 1 - x**2)*psi = 0` |
| 475 | `41c26525` | `Row` | `Mehler kernel` | `sum_n (rho**n/(2**n*n!))*H_n(x)*H_n(y) = (1 - rho**2)**(-1/2)*exp((2*x*y*rho - (x**2 + y**2)*rho**2)/(1 - rho**2))` |
| 476 | `dfef9e40` | `Row` | `Laguerre x*y'' + (1 - x)*y' + n*y = 0` | `L_0 = 1, L_1 = 1 - x, L_2 = (x**2 - 4*x + 2)/2, L_3 = (-x**3 + 9*x**2 - 18*x + 6)/6` |
| 477 | `63d9f0c1` | `Row` | `Laguerre orthogonality` | `int_0^inf L_m*L_n*e**(-x) dx = delta_(mn)` |
| 478 | `ec2c18c8` | `Row` | `Laguerre generating function` | `e**(-x*t/(1 - t))/(1 - t) = sum_n L_n(x)*t**n` |
| 479 | `5aeb41d6` | `Row` | `Laguerre recurrence` | `(n + 1)*L_(n+1) = (2*n + 1 - x)*L_n - n*L_(n-1)` |
| 480 | `d7ca955d` | `Row` | `Associated Laguerre x*y'' + (alpha + 1 - x)*y' + n*y = 0` | `L_n^(alpha)(x) = sum_(k=0..n) (-1)**k*binomial(n + alpha, n - k)*x**k/k!; weight x**alpha*e**(-x), norm Gamma(n + alpha + 1)/n!` |
| 481 | `36173c6e` | `Row` | `Chebyshev first kind (1 - x**2)*y'' - x*y' + n**2*y = 0` | `T_n(cos theta) = cos(n*theta); T_0 = 1, T_1 = x, T_2 = 2*x**2 - 1, T_3 = 4*x**3 - 3*x, T_4 = 8*x**4 - 8*x**2 + 1` |
| 482 | `a2ffe3a2` | `Row` | `Chebyshev recurrence` | `T_(n+1) = 2*x*T_n - T_(n-1); U_(n+1) = 2*x*U_n - U_(n-1)` |
| 483 | `2009a4dd` | `Row` | `Chebyshev orthogonality` | `int_(-1..1) T_m*T_n/sqrt(1 - x**2) dx = pi (m=n=0), pi/2 (m=n>=1), 0 otherwise` |
| 484 | `fe5c56d7` | `Row` | `Chebyshev second kind (1 - x**2)*y'' - 3*x*y' + n*(n + 2)*y = 0` | `U_n(cos theta) = sin((n + 1)*theta)/sin(theta); weight sqrt(1 - x**2), norm pi/2` |
| 485 | `0e431e74` | `Row` | `Chebyshev zeros and extrema` | `T_n zeros cos((2*k - 1)*pi/(2*n)), k = 1..n; extrema cos(k*pi/n), where T_n = (-1)**k` |
| 486 | `36f54cea` | `Row` | `Chebyshev minimax property` | `monic T_n/2**(n-1) has smallest sup norm 2**(1-n) on [-1,1] among monic degree n polynomials` |
| 487 | `fcbfeba3` | `Row` | `Chebyshev product` | `T_m*T_n = (T_(m+n) + T_(abs(m-n)))/2; T_m(T_n(x)) = T_(m*n)(x)` |
| 488 | `a0cdeb03` | `Row` | `Gegenbauer (1 - x**2)*y'' - (2*lambda + 1)*x*y' + n*(n + 2*lambda)*y = 0` | `C_n^(lambda); generating function (1 - 2*x*t + t**2)**(-lambda) = sum C_n^(lambda)*t**n; weight (1 - x**2)**(lambda - 1/2)` |
| 489 | `8ec5ad38` | `Row` | `Gegenbauer special cases` | `C_n^(1/2) = P_n (Legendre); C_n^(1) = U_n; lim_(lambda->0) C_n^(lambda)/lambda = (2/n)*T_n` |
| 490 | `59f542cc` | `Row` | `Jacobi (1 - x**2)*y'' + (beta - alpha - (alpha + beta + 2)*x)*y' + n*(n + alpha + beta + 1)*y = 0` | `P_n^(alpha,beta)(x) = ((alpha + 1)_n/n!)*2F1(-n, n + alpha + beta + 1; alpha + 1; (1 - x)/2); weight (1 - x)**alpha*(1 + x)**beta` |
| 491 | `31c20eeb` | `Row` | `Jacobi special cases` | `P_n^(0,0) = P_n; P_n^(-1/2,-1/2) proportional to T_n; P_n^(1/2,1/2) proportional to U_n` |
| 492 | `5ddf2208` | `Row` | `Jacobi orthogonality` | `int_(-1..1) P_m^(alpha,beta)*P_n^(alpha,beta)*(1-x)**alpha*(1+x)**beta dx = 2**(alpha+beta+1)/(2*n+alpha+beta+1)*Gamma(n+alpha+1)*Gamma(n+beta+1)/(Gamma(n+alpha+beta+1)*n!)*delta_(mn)` |
| 493 | `ecf6c669` | `Row` | `Three-term recurrence (all classical OPs)` | `x*p_n = a_n*p_(n+1) + b_n*p_n + c_n*p_(n-1); roots are nodes of Gaussian quadrature` |
| 494 | `c29e3dcd` | `Row` | `Rodrigues formula (classical)` | `p_n(x) = (1/(K_n*w(x)))*d**n/dx**n (w(x)*sigma(x)**n), sigma polynomial of degree <= 2` |
| 495 | `04bcab21` | `Row` | `Pearson equation` | `(sigma*w)' = tau*w characterizes the weight of classical orthogonal polynomials; ODE sigma*y'' + tau*y' + lambda_n*y = 0` |
| | | | **Airy, Parabolic Cylinder, Mathieu, Lame, Whittaker** | |
| 496 | `4727698e` | `Row` | `Airy y'' - x*y = 0` | `Ai(x) = (1/pi)*int_0^inf cos(t**3/3 + x*t) dt; Ai(0) = 3**(-2/3)/Gamma(2/3) approx 0.35503; Ai'(0) = -3**(-1/3)/Gamma(1/3) approx -0.25882` |
| 497 | `3faa2e63` | `Row` | `Airy Bi` | `Bi(0) = 3**(-1/6)/Gamma(2/3) approx 0.61493; Bi'(0) = 3**(1/6)/Gamma(1/3) approx 0.44829` |
| 498 | `53b5cf20` | `Row` | `Airy Wronskian` | `W(Ai, Bi) = 1/pi` |
| 499 | `34c4b3ef` | `Row` | `Airy in terms of Bessel` | `Ai(x) = (1/pi)*sqrt(x/3)*K_(1/3)((2/3)*x**(3/2)) for x > 0; Ai(-x) = (sqrt(x)/3)*(J_(1/3) + J_(-1/3))((2/3)*x**(3/2))` |
| 500 | `562de9db` | `Row` | `Airy asymptotics x -> +inf` | `Ai(x) ~ e**(-zeta)/(2*sqrt(pi)*x**(1/4)), Bi(x) ~ e**(zeta)/(sqrt(pi)*x**(1/4)), zeta = (2/3)*x**(3/2)` |
| 501 | `ebd89901` | `Row` | `Airy asymptotics x -> -inf` | `Ai(-x) ~ sin(zeta + pi/4)/(sqrt(pi)*x**(1/4)), Bi(-x) ~ cos(zeta + pi/4)/(sqrt(pi)*x**(1/4))` |
| 502 | `9dfc4871` | `Row` | `Airy zeros` | `Ai zeros a_k ~ -(3*pi*(4*k - 1)/8)**(2/3): -2.3381, -4.0879, -5.5206` |
| 503 | `2e09fba5` | `Row` | `Airy integral of Ai` | `int_(-inf..inf) Ai(x) dx = 1; int_0^inf Ai(x) dx = 1/3` |
| 504 | `700f55f2` | `Row` | `Scorer function y'' - x*y = 1/pi` | `Gi and Hi (inhomogeneous Airy), Hi(x) = (1/pi)*int_0^inf exp(-t**3/3 + x*t) dt` |
| 505 | `f3325e45` | `Row` | `Weber (parabolic cylinder) y'' + (nu + 1/2 - x**2/4)*y = 0` | `D_nu(x); D_n(x) = 2**(-n/2)*e**(-x**2/4)*H_n(x/sqrt(2)) for integer n >= 0` |
| 506 | `af883a1b` | `Row` | `Parabolic cylinder alternative form y'' - (x**2/4 + a)*y = 0` | `U(a, x) = D_(-a-1/2)(x); V(a, x) second solution` |
| 507 | `64797d64` | `Row` | `Parabolic cylinder Wronskian` | `W(U(a,x), V(a,x)) = sqrt(2/pi)` |
| 508 | `6c3bfea4` | `Row` | `Mathieu y'' + (a - 2*q*cos(2*x))*y = 0` | `Floquet solution e**(mu*x)*p(x); stability boundaries a = a_n(q), b_n(q); a_0(q) = -q**2/2 + 7*q**4/128 + ...` |
| 509 | `04c5c792` | `Row` | `Mathieu small q` | `a_0 = -q**2/2 + 7*q**4/128, a_1 = 1 + q - q**2/8, b_1 = 1 - q - q**2/8, b_2 = 4 - q**2/12, a_2 = 4 + 5*q**2/12` |
| 510 | `068e1941` | `Row` | `Mathieu period` | `ce_n, se_n have period pi (n even) or 2*pi (n odd); ce_n(x, 0) = cos(n*x), se_n(x, 0) = sin(n*x)` |
| 511 | `ab60ae85` | `Row` | `Modified Mathieu y'' - (a - 2*q*cosh(2*x))*y = 0` | `Ce_n, Se_n (x -> i*x in Mathieu)` |
| 512 | `8a139f5e` | `Row` | `Hill (general periodic potential) y'' + (a + sum_k q_k*cos(2*k*x))*y = 0` | `generalizes Mathieu; gap structure of the Hill spectrum` |
| 513 | `032088a1` | `Row` | `Lame y'' + (h - n*(n + 1)*k**2*sn**2(x, k))*y = 0` | `finite-gap potentials, n integer: finitely many instability intervals (n of them in the spectrum)` |
| 514 | `917abdd7` | `Row` | `Whittaker W'' + (-1/4 + kappa/x + (1/4 - mu**2)/x**2)*W = 0` | `M_(kappa,mu)(x) = e**(-x/2)*x**(mu + 1/2)*M(mu - kappa + 1/2, 1 + 2*mu, x); W_(kappa,mu) = e**(-x/2)*x**(mu + 1/2)*U(mu - kappa + 1/2, 1 + 2*mu, x)` |
| 515 | `814f42fc` | `Row` | `Coulomb wave y'' + (1 - 2*eta/rho - L*(L + 1)/rho**2)*y = 0` | `F_L(eta, rho), G_L(eta, rho) regular/irregular Coulomb functions` |
| 516 | `c596aaab` | `Row` | `Spheroidal wave ((1 - x**2)*y')' + (lambda - c**2*x**2 - m**2/(1 - x**2))*y = 0` | `angular prolate/oblate functions S_(mn)(c, x); reduces to Legendre at c = 0` |
| 517 | `800d658e` | `Row` | `Heun equation y'' + (gamma/x + delta/(x - 1) + epsilon/(x - a))*y' + (alpha*beta*x - q)/(x*(x - 1)*(x - a))*y = 0` | `four regular singular points 0, 1, a, inf; Heun function Hl(a, q; alpha, beta, gamma, delta; x)` |
| | | | **Hypergeometric Family** | |
| 518 | `1890a75a` | `Row` | `Gauss hypergeometric x*(1 - x)*y'' + (c - (a + b + 1)*x)*y' - a*b*y = 0` | `2F1(a,b;c;x) = sum (a)_n*(b)_n/((c)_n*n!)*x**n, abs(x) < 1` |
| 519 | `095ed281` | `Row` | `Gauss summation` | `2F1(a,b;c;1) = Gamma(c)*Gamma(c - a - b)/(Gamma(c - a)*Gamma(c - b)), Re(c - a - b) > 0` |
| 520 | `adc7decb` | `Row` | `Euler transformation` | `2F1(a,b;c;x) = (1 - x)**(c - a - b)*2F1(c - a, c - b; c; x)` |
| 521 | `4ea0c2a3` | `Row` | `Pfaff transformation` | `2F1(a,b;c;x) = (1 - x)**(-a)*2F1(a, c - b; c; x/(x - 1))` |
| 522 | `59978382` | `Row` | `Euler integral` | `2F1(a,b;c;x) = Gamma(c)/(Gamma(b)*Gamma(c - b))*int_0^1 t**(b-1)*(1 - t)**(c-b-1)*(1 - x*t)**(-a) dt, Re(c) > Re(b) > 0` |
| 523 | `f5855649` | `Row` | `Hypergeometric special: 2F1(1,1;2;x)` | `-ln(1 - x)/x` |
| 524 | `b38e9e0a` | `Row` | `Hypergeometric special: 2F1(a,b;b;x)` | `(1 - x)**(-a)` |
| 525 | `86d211bd` | `Row` | `Hypergeometric special: 2F1(1/2,1/2;3/2;x**2)` | `asin(x)/x` |
| 526 | `01c60483` | `Row` | `Hypergeometric special: 2F1(1/2,1;3/2;-x**2)` | `atan(x)/x` |
| 527 | `dd1ef9aa` | `Row` | `Hypergeometric special: 2F1(-n, b; c; 1)` | `(c - b)_n/(c)_n (Chu-Vandermonde)` |
| 528 | `b51607fb` | `Row` | `Hypergeometric K and E` | `K(k) = (pi/2)*2F1(1/2,1/2;1;k**2); E(k) = (pi/2)*2F1(-1/2,1/2;1;k**2)` |
| 529 | `9eb0715a` | `Row` | `Hypergeometric Legendre` | `P_n(x) = 2F1(-n, n + 1; 1; (1 - x)/2)` |
| 530 | `5e9d61b9` | `Row` | `Hypergeometric Chebyshev` | `T_n(x) = 2F1(-n, n; 1/2; (1 - x)/2)` |
| 531 | `a56dac12` | `Row` | `Hypergeometric exponents` | `at 0: 0, 1 - c; at 1: 0, c - a - b; at infinity: a, b (Riemann scheme)` |
| 532 | `f2e7891c` | `Row` | `Kummer connection` | `2F1 solutions at x = 0, 1, inf are connected by 24 Kummer solutions via Gamma-function connection coefficients` |
| 533 | `6c53726b` | `Row` | `Kummer confluent x*y'' + (c - x)*y' - a*y = 0` | `M(a,c,x) = 1F1(a;c;x) = sum (a)_n/((c)_n*n!)*x**n; M(a,c,x) = e**x*M(c - a, c, -x)` |
| 534 | `acb5138e` | `Row` | `Kummer asymptotics` | `M(a,c,x) ~ Gamma(c)/Gamma(a)*e**x*x**(a - c) as x -> +inf; U(a,c,x) ~ x**(-a)` |
| 535 | `0b0620af` | `Row` | `Kummer special` | `M(a,a,x) = e**x; M(1,2,x) = (e**x - 1)/x; M(1/2,3/2,-x**2) = sqrt(pi)*erf(x)/(2*x)` |
| 536 | `bae9bd5d` | `Row` | `Kummer-Bessel link` | `M(nu + 1/2, 2*nu + 1, 2*i*x) = Gamma(1 + nu)*e**(i*x)*(x/2)**(-nu)*J_nu(x)` |
| 537 | `bb7abcfe` | `Row` | `Kummer-Hermite and Laguerre links` | `M(-n, 1/2, x**2) proportional to H_(2n)(x); M(-n, alpha + 1, x) = n!*L_n^(alpha)(x)/(alpha + 1)_n` |
| 538 | `b8011cad` | `Row` | `Tricomi U integral` | `U(a,c,x) = (1/Gamma(a))*int_0^inf e**(-x*t)*t**(a-1)*(1 + t)**(c-a-1) dt, Re(a) > 0, x > 0` |
| 539 | `db3efee8` | `Row` | `Error function y'' + 2*x*y' = 0` | `y = C_1 + C_2*erf(x)` |
| 540 | `fcee81ac` | `Row` | `Incomplete gamma ODE x*y'' + (1 - a + x)*y' = 0` | `y = C_1 + C_2*gamma(a, x) up to normalization (confluent hypergeometric special)` |
| 541 | `406954f3` | `Row` | `Generalized hypergeometric pFq` | `pFq(a_1..a_p; b_1..b_q; x) = sum prod(a_i)_n/prod(b_j)_n*x**n/n!; solves an ODE of order max(p, q + 1)` |
| 542 | `cd1087ab` | `Row` | `3F2 Saalschutz (balanced)` | `3F2(-n, a, b; c, 1 + a + b - c - n; 1) = (c - a)_n*(c - b)_n/((c)_n*(c - a - b)_n)` |
| 543 | `aba9b224` | `Row` | `Barnes integral` | `2F1(a,b;c;x) = (Gamma(c)/(Gamma(a)*Gamma(b)))*(1/(2*pi*i)) int Gamma(a+s)*Gamma(b+s)*Gamma(-s)/Gamma(c+s)*(-x)**s ds` |
| 544 | `ebbc9207` | `Row` | `Meijer G-function` | `G^(m,n)_(p,q) solves a linear ODE of order max(p,q); contains all classical special functions` |


### Part P07 — LAPLACE-TRANSFORM METHOD AND STURM-LIOUVILLE THEORY  (leaves 545..652)


#### P07.C01 Laplace Method for ODE Rules  (leaves 545..558, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 545 | `33e78800` | `Rule` | `Transform of Derivatives` | `L{y'} = s*Y - y(0), L{y''} = s**2*Y - s*y(0) - y'(0), L{y'''} = s**3*Y - s**2*y(0) - s*y'(0) - y''(0)` |
| 546 | `413ac427` | `Rule` | `Transform of t-Weighted Terms` | `L{t*y(t)} = -Y'(s); L{t**2*y} = Y''(s); converts linear ODEs with linear coefficients into first-order ODEs in s` |
| 547 | `59bd8cfa` | `Rule` | `Transfer Function` | `P(D)y = Q(D)u with zero initial data => Y(s) = (Q(s)/P(s))*U(s); poles are characteristic roots` |
| 548 | `e585070e` | `Rule` | `Convolution Solution` | `y = h*u where h = L**(-1){Q/P} is the impulse response; y(t) = int_0^t h(t - s)*u(s) ds` |
| 549 | `f27b9bfe` | `Rule` | `Impulse Response of 2nd Order` | `y'' + a*y' + b*y = delta(t) => h(t) = (e**(r_1*t) - e**(r_2*t))/(r_1 - r_2) H(t), roots r_1 != r_2` |
| 550 | `7e8ab6dc` | `Rule` | `Step Response` | `unit step input yields y = int_0^t h(s) ds; steady-state value Q(0)/P(0) if P Hurwitz` |
| 551 | `bae903fc` | `Rule` | `Final Value Theorem` | `lim_(t->inf) y(t) = lim_(s->0) s*Y(s) if all poles of s*Y(s) are in the open left half-plane` |
| 552 | `4374dd70` | `Rule` | `Initial Value Theorem` | `lim_(t->0+) y(t) = lim_(s->inf) s*Y(s)` |
| 553 | `a1707091` | `Rule` | `Shifting for Discontinuous Forcing` | `L{g(t - a) H(t - a)} = e**(-a*s)*G(s); piecewise forcing solved by superposing delayed responses` |
| 554 | `1d694164` | `Rule` | `Periodic Forcing Transform` | `g of period T => G(s) = (1/(1 - e**(-s*T)))*int_0^T e**(-s*t)*g(t) dt` |
| 555 | `ca316703` | `Rule` | `Laplace Solution of Systems` | `x' = A*x + g, x(0) = x_0 => X(s) = (s*I - A)**(-1)*(x_0 + G(s))` |
| 556 | `5bf4b64f` | `Rule` | `Bromwich Inversion` | `y(t) = (1/(2*pi*i))*int_(c - i*inf..c + i*inf) Y(s)*e**(s*t) ds, c right of all singularities` |
| 557 | `952a6a2c` | `Rule` | `Heaviside Expansion` | `simple poles s_k of Q/P: y(t) = sum_k Q(s_k)/P'(s_k)*e**(s_k*t)` |
| 558 | `08c28443` | `Rule` | `Heaviside Expansion Multiple Poles` | `pole of order m at s_0: residue of Y(s)*e**(s*t) = (1/(m-1)!)*d**(m-1)/ds**(m-1)[(s - s_0)**m*Y(s)*e**(s*t)] at s_0` |


#### P07.C02 Laplace Method Table (ODE IVPs)  (leaves 559..586, 28 leaves)

| ord | key | kind | expression | Laplace solution |
|---:|:---|:---|:---|:---|
| | | | **Constant-Coefficient IVPs** | |
| 559 | `5c281d30` | `Row` | `y' + a*y = 0, y(0) = y_0` | `Y = y_0/(s + a) => y = y_0*e**(-a*t)` |
| 560 | `2813e318` | `Row` | `y' - y = 1, y(0) = 0` | `Y = 1/(s*(s - 1)) => y = e**t - 1` |
| 561 | `2b20ac51` | `Row` | `y'' + y = 0, y(0) = a, y'(0) = b` | `Y = (a*s + b)/(s**2 + 1) => y = a*cos t + b*sin t` |
| 562 | `79f5cf2b` | `Row` | `y'' - y = 0, y(0) = a, y'(0) = b` | `y = a*cosh t + b*sinh t` |
| 563 | `04fce197` | `Row` | `y'' + 3*y' + 2*y = 0, y(0) = 1, y'(0) = 0` | `Y = (s + 3)/((s + 1)*(s + 2)) => y = 2*e**(-t) - e**(-2*t)` |
| 564 | `e88b7b64` | `Row` | `y'' + 2*y' + y = 0, y(0) = 0, y'(0) = 1` | `Y = 1/(s + 1)**2 => y = t*e**(-t)` |
| 565 | `5a821886` | `Row` | `y'' + 2*y' + 5*y = 0, y(0) = 0, y'(0) = 2` | `Y = 2/((s + 1)**2 + 4) => y = e**(-t)*sin(2*t)` |
| 566 | `076d4d7b` | `Row` | `y'' + 4*y = sin(2*t), y(0) = y'(0) = 0` | `Y = 2/(s**2 + 4)**2 => y = (sin(2*t) - 2*t*cos(2*t))/8` |
| 567 | `4f273e8d` | `Row` | `y'' + w**2*y = F_0*cos(w*t), y(0) = y'(0) = 0` | `Y = F_0*s/(s**2 + w**2)**2 => y = (F_0/(2*w))*t*sin(w*t)` |
| 568 | `66598321` | `Row` | `y'' + y = H(t - a), y(0) = y'(0) = 0` | `y = (1 - cos(t - a))*H(t - a)` |
| 569 | `37bb73ef` | `Row` | `y'' + y = delta(t - a), y(0) = y'(0) = 0` | `y = sin(t - a)*H(t - a)` |
| 570 | `83be9de9` | `Row` | `y'' + 3*y' + 2*y = e**(-t), y(0) = y'(0) = 0` | `Y = 1/((s + 1)**2*(s + 2)) => y = t*e**(-t) - e**(-t) + e**(-2*t)` |
| 571 | `3980a86d` | `Row` | `y' + y = sin t, y(0) = 0` | `Y = 1/((s + 1)*(s**2 + 1)) => y = (e**(-t) + sin t - cos t)/2` |
| 572 | `31c6dc28` | `Row` | `y' + 2*y = t*e**(-2*t), y(0) = 0` | `y = (t**2/2)*e**(-2*t)` |
| 573 | `7b549056` | `Row` | `y'' - 2*y' + y = e**t, y(0) = y'(0) = 0` | `Y = 1/(s - 1)**3 => y = (t**2/2)*e**t` |
| 574 | `51221696` | `Row` | `y''' = 6, y(0) = y'(0) = y''(0) = 0` | `y = t**3` |
| 575 | `ffcb1bcb` | `Row` | `y'''' = 24*t, y derivatives zero at 0` | `y = t**5/5` |
| 576 | `8d6b7ce2` | `Row` | `y' + y = f(t) with f periodic square wave` | `y = e**(-t)*y_0 + int_0^t e**(-(t-s))*f(s) ds; steady-state periodic response` |
| | | | **Variable-Coefficient via t-multiplication** | |
| 577 | `b3e39b9a` | `Row` | `t*y'' + y' + t*y = 0, y(0) = 1` | `Y' = -s*Y/(s**2 + 1) => Y = 1/sqrt(s**2 + 1) => y = J_0(t)` |
| 578 | `4d160c7f` | `Row` | `t*y'' + (1 - t)*y' + n*y = 0, y(0) = 1` | `polynomial solution y = L_n(t) (Laguerre), transform Y = (s - 1)**n/s**(n+1)` |
| 579 | `5fc54fd2` | `Row` | `t*y'' + 2*y' + t*y = 0, y(0) = 1` | `y = sin(t)/t` |
| 580 | `8fc0f004` | `Row` | `t*y' - y = 0` | `y = C*t; transform: -s*Y' - 2*Y = 0 gives Y = C/s**2` |
| 581 | `170b3760` | `Row` | `y'' + t*y' - y = 0, y(0) = 0, y'(0) = 1` | `y = t (polynomial solution, Laplace transform 1/s**2)` |
| 582 | `89724188` | `Row` | `Integral equation y(t) = f(t) + int_0^t k(t - s)*y(s) ds` | `Y = F/(1 - K); e.g. k = 1 gives y = f + int e**(t-s) f(s) ds` |
| 583 | `a7b239c9` | `Row` | `Abel integral equation int_0^t y(s)/sqrt(t - s) ds = f(t)` | `Y = F*sqrt(s)/sqrt(pi) => y(t) = (1/pi)*d/dt int_0^t f(s)/sqrt(t - s) ds` |
| 584 | `13eefc52` | `Row` | `Volterra equation y(t) = 1 + int_0^t (t - s)*y(s) ds` | `Y = s/(s**2 - 1) => y = cosh t` |
| 585 | `4e3cb2f1` | `Row` | `Delay equation y'(t) = -y(t - 1), y(t) = 1 for t in [-1, 0]` | `method of steps: y = 1 - t on [0,1]; characteristic s = -e**(-s)` |
| 586 | `4688c7eb` | `Row` | `Differential-integral equation y' = 1 - int_0^t y ds, y(0) = 0` | `Y = 1/(s**2 + 1) => y = sin t` |


#### P07.C03 Sturm-Liouville Rules  (leaves 587..617, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 587 | `f26621e3` | `Rule` | `Sturm-Liouville Problem` | `-(p*y')' + q*y = lambda*w*y on (a,b) with p, w > 0, plus self-adjoint boundary conditions (Dirichlet, Neumann, Robin, periodic, or singular-endpoint conditions)` |
| 588 | `1bf3a394` | `Rule` | `Lagrange-Green Identity for SL Operator` | `int_a^b (u*L[v] - v*L[u]) dx = [p*(u*v' - u'*v)]_a^b with L = -(p*y')' + q*y` |
| 589 | `316359d1` | `Rule` | `Self-Adjoint Boundary Conditions` | `separated alpha_1*y(a) + alpha_2*y'(a) = 0, beta_1*y(b) + beta_2*y'(b) = 0, or periodic y(a) = y(b), y'(a) = y'(b) (p(a) = p(b))` |
| 590 | `ef601b35` | `Rule` | `Real Eigenvalues` | `regular SL operator is self-adjoint in L**2(w dx) => all eigenvalues real` |
| 591 | `74ede712` | `Rule` | `Orthogonality` | `eigenfunctions of distinct eigenvalues satisfy int_a^b y_m*y_n*w dx = 0` |
| 592 | `81d57a78` | `Rule` | `Simple Spectrum (separated BC): each eigenvalue of a regular SL problem has multiplicity one; eigenvalues lambda_0 < lambda_1 < ...` | `+inf` |
| 593 | `6e8cfb04` | `Rule` | `Oscillation Theorem` | `eigenfunction y_n has exactly n zeros in (a,b) (regular SL, separated BC)` |
| 594 | `74fd65e9` | `Rule` | `Completeness` | `eigenfunctions form an orthonormal basis of L**2((a,b), w dx); expansion f = sum c_n*y_n, c_n = int f*y_n*w dx/int y_n**2*w dx` |
| 595 | `60a38f19` | `Rule` | `Eigenfunction Expansion Convergence` | `f in C**2 satisfying BC => uniform and absolute convergence; f piecewise smooth => pointwise convergence to mean of one-sided limits` |
| 596 | `2070c68d` | `Rule` | `Parseval Identity` | `int f**2 w dx = sum c_n**2*norm(y_n)**2` |
| 597 | `58a5edbd` | `Rule` | `Rayleigh Quotient` | `lambda = (int (p*y'**2 + q*y**2) dx + boundary terms)/int w*y**2 dx; lambda_0 = min over admissible y` |
| 598 | `442d3194` | `Rule` | `Min-Max Principle` | `lambda_n = min over (n+1)-dim subspaces of max Rayleigh quotient` |
| 599 | `ad1022c1` | `Rule` | `Eigenvalue Asymptotics (Weyl for SL): lambda_n ~ (n*pi/int_a^b sqrt(w/p) dx)**2 as n` | `inf` |
| 600 | `fa63a7cd` | `Rule` | `Eigenvalue Comparison` | `increasing q or p raises each eigenvalue; increasing w lowers each eigenvalue` |
| 601 | `cc67174e` | `Rule` | `Hadamard Variation of Eigenvalue` | `d(lambda)/d(eps) = int (delta_p*y'**2 + delta_q*y**2 - lambda*delta_w*y**2) dx/int w*y**2 dx for normalized perturbation` |
| 602 | `db001297` | `Rule` | `Green's Function Spectral Expansion` | `G(x,s) = sum_n y_n(x)*y_n(s)/(lambda_n - lambda) (normalized in L**2_w)` |
| 603 | `d806bb87` | `Rule` | `Green's Function Construction` | `G(x,s) = y_1(x_<)*y_2(x_>)/(p*W) with y_1 satisfying left BC, y_2 right BC, p*W constant, for L y = f` |
| 604 | `bb6cc427` | `Rule` | `Green's Function Jump Condition` | `G continuous at x = s, dG/dx jumps by -1/p(s) for L = -(p*y')' + q*y` |
| 605 | `76cdb348` | `Rule` | `Fredholm Alternative for BVP` | `L y = f with homogeneous self-adjoint BC has a solution iff f is orthogonal (L**2_w) to every solution of the homogeneous adjoint problem; solution then unique up to adding homogeneous solutions` |
| 606 | `dad46b4a` | `Rule` | `Generalized Green's Function` | `if lambda = 0 is an eigenvalue with eigenfunction y_0, solve L G = delta(x - s) - y_0(x)*y_0(s)/norm(y_0)**2 with int G*y_0 = 0` |
| 607 | `449743df` | `Rule` | `Singular SL` | `endpoints with p(a) = 0 or infinite interval; Friedrichs boundary condition (boundedness) picks discrete spectrum for Legendre, Bessel; continuous spectrum for Schrodinger on R with decaying potential` |
| 608 | `921c82db` | `Rule` | `Weyl Limit-Point/Limit-Circle` | `at a singular endpoint all solutions in L**2_w (limit circle: boundary condition needed) or only one (limit point: no BC)` |
| 609 | `705b7bca` | `Rule` | `Prufer Angle for SL` | `y = r*sin(theta), p*y' = r*cos(theta): theta' = cos**2/p + (lambda*w - q)*sin**2, eigenvalues correspond to theta(b) = theta(a) + n*pi (separated BC)` |
| 610 | `2290d7e9` | `Rule` | `Shooting Method` | `solve IVP y'' = f(x, y, y'), y(a) = A, y'(a) = s; adjust s so that y(b; s) = B (secant/Newton on s); needs unique solvability of the BVP` |
| 611 | `e3fb40fc` | `Rule` | `Multiple Shooting` | `split [a,b] into subintervals with unknown initial values and matching conditions; improves stability for stiff or unstable IVPs` |
| 612 | `b33f10ea` | `Rule` | `Finite-Difference BVP` | `y'' ~ (y_(i+1) - 2*y_i + y_(i-1))/h**2 gives tridiagonal system, O(h**2) accuracy` |
| 613 | `797ec99e` | `Rule` | `BVP Existence (Lipschitz)` | `y'' = f(x, y) with abs(f_y) <= L and L*(b - a)**2/8 < 1 has a unique solution for Dirichlet data y(a) = A, y(b) = B` |
| 614 | `00288e5a` | `Rule` | `Maximum Principle for BVP` | `-y'' + c*y = 0 with c >= 0 on (a,b), y(a) = A, y(b) = B => min(A, B, 0) <= y <= max(A, B, 0); hence uniqueness of the Dirichlet problem` |
| 615 | `730ecc4c` | `Rule` | `Sturm-Liouville Transformation to Schrodinger Form` | `Liouville transformation yields -u'' + Q*u = lambda*u (Q = q/w + ...)` |
| 616 | `466b4e95` | `Rule` | `Inverse Sturm-Liouville (Borg)` | `the spectra of two BC choices determine q uniquely; Gelfand-Levitan integral equation recovers q from spectral data` |
| 617 | `2a804ac2` | `Rule` | `Eigenvalue Counting (Dirichlet)` | `N(lambda) = #{lambda_n < lambda} ~ sqrt(lambda)*(b - a)/pi` |


#### P07.C04 Standard Sturm-Liouville Eigenproblem Table  (leaves 618..652, 35 leaves)

| ord | key | kind | expression | eigenvalues and eigenfunctions |
|---:|:---|:---|:---|:---|
| | | | **Interval Problems for y'' + lambda*y = 0 on [0, L]** | |
| 618 | `06d9ecb1` | `Row` | `Dirichlet y(0) = y(L) = 0` | `lambda_n = (n*pi/L)**2, y_n = sin(n*pi*x/L), n = 1, 2, ...; norm**2 = L/2` |
| 619 | `bb9b8a27` | `Row` | `Neumann y'(0) = y'(L) = 0` | `lambda_n = (n*pi/L)**2, y_n = cos(n*pi*x/L), n = 0, 1, ...; norm**2 = L/2 (n >= 1), L (n = 0)` |
| 620 | `44180149` | `Row` | `Mixed y(0) = 0, y'(L) = 0` | `lambda_n = ((n + 1/2)*pi/L)**2, y_n = sin((n + 1/2)*pi*x/L), n = 0, 1, ...` |
| 621 | `ff460a61` | `Row` | `Mixed y'(0) = 0, y(L) = 0` | `lambda_n = ((n + 1/2)*pi/L)**2, y_n = cos((n + 1/2)*pi*x/L), n = 0, 1, ...` |
| 622 | `932e423e` | `Row` | `Periodic y(0) = y(L), y'(0) = y'(L)` | `lambda_n = (2*n*pi/L)**2, eigenfunctions cos(2*n*pi*x/L), sin(2*n*pi*x/L) (double for n >= 1)` |
| 623 | `7bc19222` | `Row` | `Antiperiodic y(0) = -y(L), y'(0) = -y'(L)` | `lambda_n = ((2*n + 1)*pi/L)**2, cos and sin of (2*n + 1)*pi*x/L (double)` |
| 624 | `d0637eea` | `Row` | `Robin y(0) = 0, y'(L) + h*y(L) = 0 (h > 0)` | `lambda = k**2, k roots of tan(k*L) = -k/h, y = sin(k*x)` |
| 625 | `7dea290a` | `Row` | `Robin y'(0) - h*y(0) = 0, y'(L) + h*y(L) = 0 (h > 0)` | `k roots of tan(k*L) = 2*h*k/(k**2 - h**2), y = k*cos(k*x) + h*sin(k*x)` |
| 626 | `cb4215c1` | `Row` | `Dirichlet on [a, b]` | `lambda_n = (n*pi/(b - a))**2, y_n = sin(n*pi*(x - a)/(b - a))` |
| 627 | `0d2502aa` | `Row` | `Dirichlet with -y'' + c*y` | `lambda_n = (n*pi/L)**2 + c` |
| 628 | `d90531ad` | `Row` | `Dirichlet for y'' + lambda*y = 0 on [0, pi]` | `lambda_n = n**2, y = sin(n*x); Fourier sine series basis` |
| 629 | `8f6a8472` | `Row` | `Fourier series on [-pi, pi]` | `basis 1, cos(n*x), sin(n*x), eigenvalue n**2 under periodic BC` |
| | | | **Weighted and Euler-Type Problems** | |
| 630 | `9403d87a` | `Row` | `(x*y')' + (lambda/x)*y = 0 on [1, e], y(1) = y(e) = 0` | `lambda_n = (n*pi)**2, y_n = sin(n*pi*ln x), weight 1/x` |
| 631 | `fd6e31f5` | `Row` | `x**2*y'' + x*y' + lambda*y = 0 on [1, b], Dirichlet` | `lambda_n = (n*pi/ln b)**2, y_n = sin(n*pi*ln x/ln b)` |
| 632 | `0e7f6523` | `Row` | `x**2*y'' + 2*x*y' + lambda*y = 0, y(1) = y(e) = 0` | `lambda_n = 1/4 + (n*pi)**2, y_n = x**(-1/2)*sin(n*pi*ln x)` |
| 633 | `7348291d` | `Row` | `Cauchy-Euler eigenproblem on [1,2]` | `transform t = ln x gives constant coefficient problem` |
| | | | **Classical Singular Problems** | |
| 634 | `8cc3d922` | `Row` | `Legendre ((1 - x**2)*y')' + lambda*y = 0 on [-1, 1], y bounded` | `lambda_n = n*(n + 1), y_n = P_n(x), weight 1` |
| 635 | `2e92323f` | `Row` | `Associated Legendre` | `lambda_n = n*(n + 1), y = P_n^m, n >= abs(m)` |
| 636 | `12f8f70f` | `Row` | `Bessel (x*y')' + (lambda*x - nu**2/x)*y = 0 on [0, 1], y(1) = 0` | `lambda = j_(nu,k)**2, y = J_nu(j_(nu,k)*x), weight x` |
| 637 | `e3e8909e` | `Row` | `Bessel with Neumann y'(1) = 0` | `lambda = (j'_(nu,k))**2, zeros of J_nu'; for nu = 0 also lambda = 0 with y = 1` |
| 638 | `1132075e` | `Row` | `Bessel with Robin y'(1) + h*y(1) = 0` | `lambda = k**2 where k*J_nu'(k) + h*J_nu(k) = 0` |
| 639 | `1c1a454d` | `Row` | `Laguerre (x*e**(-x)*y')' + n*e**(-x)*y = 0` | `lambda_n = n, y = L_n(x), weight e**(-x) on [0, inf)` |
| 640 | `a09d8490` | `Row` | `Hermite (e**(-x**2)*y')' + 2*n*e**(-x**2)*y = 0` | `lambda_n = 2*n, y = H_n(x), weight e**(-x**2) on R` |
| 641 | `3e509fbe` | `Row` | `Chebyshev ((1 - x**2)**(1/2)*y')' + n**2*(1 - x**2)**(-1/2)*y = 0` | `lambda_n = n**2, y = T_n(x), weight (1 - x**2)**(-1/2)` |
| 642 | `67a817ba` | `Row` | `Quantum harmonic oscillator -psi'' + x**2*psi = E*psi on R` | `E_n = 2*n + 1, psi_n = H_n(x)*e**(-x**2/2)` |
| 643 | `22a1e4b6` | `Row` | `Radial hydrogen-like (Laguerre)` | `E_n = -1/(2*n**2) (atomic units), R_(nl) involves L_(n-l-1)^(2*l+1)` |
| 644 | `71f441c3` | `Row` | `Particle in a box -psi'' = E*psi, psi(0) = psi(L) = 0` | `E_n = (n*pi/L)**2 (units hbar = 2*m = 1), n = 1, 2, ...` |
| 645 | `01bc0328` | `Row` | `Finite square well V = -V_0 on abs(x) < a (hbar = 1, 2*m = 1)` | `k = sqrt(E + V_0), kappa = sqrt(-E): even states k*tan(k*a) = kappa, odd states -k*cot(k*a) = kappa; finitely many bound states, at least one` |
| 646 | `b0f0285f` | `Row` | `Delta potential -psi'' - g*delta(x)*psi = E*psi` | `single bound state psi = e**(-g*abs(x)/2), E = -g**2/4 (g > 0)` |
| 647 | `c0e32e30` | `Row` | `Poschl-Teller -psi'' - l*(l + 1)*sech**2(x)*psi = E*psi` | `bound states E = -(l - j)**2, j = 0..l-1; reflectionless for integer l` |
| 648 | `1c798eaf` | `Row` | `Morse potential V = D*(1 - e**(-a*x))**2` | `E_n = hbar*w*(n + 1/2) - (hbar*w*(n + 1/2))**2/(4*D), w = a*sqrt(2*D/m)` |
| 649 | `a995ff40` | `Row` | `Airy-type (linear potential) -psi'' + x*psi = E*psi on x > 0, psi(0) = 0` | `E_n = -a_n where a_n are zeros of Ai (negative) so E_n = abs(a_n)` |
| 650 | `87d68a42` | `Row` | `Dirichlet eigenvalue on unit disk` | `j_(m,k)**2 with eigenfunctions J_m(j_(m,k)*r)*e**(i*m*theta); lowest j_(0,1)**2 = 5.7832` |
| 651 | `b69fc16b` | `Row` | `Mathieu characteristic values` | `a_n(q), b_n(q) as eigenvalues for periodic/antiperiodic BC` |
| 652 | `4b425975` | `Row` | `Dirichlet on [0,1] with -y'' + q*y, q constant` | `lambda_n = (n*pi)**2 + q` |


### Part P08 — NONLINEAR SPECIAL ODES: PAINLEVE, EMDEN-FOWLER, LIENARD AND ELLIPTIC-FUNCTION EQUATIONS  (leaves 653..735)


#### P08.C01 Nonlinear Special ODE Rules  (leaves 653..696, 44 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 653 | `0251fbc7` | `Rule` | `Painleve Test` | `movable singularities of all solutions are poles (no movable branch points or essential singularities); necessary for integrability of many ODEs` |
| 654 | `0c85bc59` | `Rule` | `Painleve Classification (Painleve, Gambier)` | `second-order y'' = R(t, y, y') rational in y, y', analytic in t, with Painleve property reduces to Riccati/linear/elliptic types or to one of the six Painleve equations P_I..P_VI` |
| 655 | `cb63a573` | `Rule` | `Painleve Transcendents Irreducibility` | `for generic parameters P_I..P_VI solutions are not expressible via classical functions (Umemura, Nishioka)` |
| 656 | `2a73b612` | `Rule` | `Painleve Hamiltonian Structure` | `each P_J is the isomonodromic deformation equation of a linear ODE and has a polynomial Hamiltonian (Okamoto)` |
| 657 | `8ca7eff9` | `Rule` | `Painleve Backlund Transformations` | `P_II, P_III, P_IV, P_V, P_VI admit affine Weyl group symmetry generating rational and special-function solutions` |
| 658 | `219182e5` | `Rule` | `Abel Equation of the Second Kind` | `y*y' - y = R(x) is the canonical form of the second-kind Abel equation (first kind: y' = f_3*y**3 + f_2*y**2 + f_1*y + f_0)` |
| 659 | `a9fc6639` | `Rule` | `Weierstrass Equation` | `(y')**2 = 4*y**3 - g_2*y - g_3 => y = P(x + c; g_2, g_3)` |
| 660 | `8a99935a` | `Rule` | `Jacobi Elliptic Functions as Solutions` | `sn' = cn*dn, cn' = -sn*dn, dn' = -k**2*sn*cn; sn**2 + cn**2 = 1, dn**2 + k**2*sn**2 = 1` |
| 661 | `cc0a2a08` | `Rule` | `Elliptic ODE Quartic Form` | `(y')**2 = (1 - y**2)*(1 - k**2*y**2) => y = sn(x + c, k)` |
| 662 | `6b34a4ab` | `Rule` | `Duffing Conservative Energy` | `x'' + alpha*x + beta*x**3 = 0 has first integral E = x'**2/2 + alpha*x**2/2 + beta*x**4/4` |
| 663 | `d5d935aa` | `Rule` | `Lienard Theorem: x'' + f(x)*x' + g(x) = 0, f even, g odd, g(x)*x > 0 (x != 0), F(x) = int_0^x f odd with single positive zero a and F` | `inf monotone for x > a => unique stable limit cycle` |
| 664 | `810995a3` | `Rule` | `Lienard Transformation` | `x'' + f(x)*x' + g(x) = 0 <=> x' = y - F(x), y' = -g(x), F = int_0^x f` |
| 665 | `a3a031de` | `Rule` | `Van der Pol Relaxation Limit` | `mu >> 1: period T ~ (3 - 2*ln 2)*mu, slow manifold y = x**3/3 - x` |
| 666 | `c3e15ec5` | `Rule` | `Van der Pol Small mu` | `limit cycle amplitude 2 + O(mu**2), frequency 1 - mu**2/16 + O(mu**4)` |
| 667 | `426918dc` | `Rule` | `Bendixson-Dulac Criterion` | `if div(B*F) has one sign and is not identically zero on a simply connected region, the planar system x' = F has no closed orbit there` |
| 668 | `97e2f2dc` | `Rule` | `Emden-Fowler Equation: y'' = A*x**n*y**m has first integrals/reductions via the scaling group x` | `a*x, y -> a**((n+2)/(1-m))*y` |
| 669 | `339280e8` | `Rule` | `Emden-Chandrasekhar Equation` | `y'' + (2/x)*y' + y**n = 0 reduces to an autonomous 2D system via t = ln x, y = x**(-2/(n-1))*w, solvable for n = 0, 1, 5 in closed form` |
| 670 | `02978c12` | `Rule` | `Lane-Emden Radius (finite surface)` | `for 0 <= n < 5 the solution has a first zero xi_1 (n = 0: sqrt(6); n = 1: pi; n = 5: infinite)` |
| 671 | `01eb200f` | `Rule` | `Riccati-Schwarzian Relation` | `if y_1, y_2 solve y'' + q*y = 0 then w = y_2/y_1 satisfies the Schwarzian equation S(w) = 2*q with S(w) = w'''/w' - (3/2)*(w''/w')**2` |
| 672 | `f2a1cd5f` | `Rule` | `Schwarzian Invariance` | `S(M(w)) = S(w) for Mobius M(w) = (a*w + b)/(c*w + d), ad - bc != 0` |
| 673 | `76d939aa` | `Rule` | `Schwarzian Chain Rule` | `S(f o g) = (S(f) o g)*g'**2 + S(g)` |
| 674 | `18397c04` | `Rule` | `Ermakov-Pinney Equation` | `y'' + q(x)*y = c/y**3 has general solution y = sqrt(A*u**2 + 2*B*u*v + C*v**2) with u, v solving z'' + q*z = 0, A*C - B**2 = c/W**2` |
| 675 | `3f1a91dc` | `Rule` | `Ermakov Invariant` | `for rho'' + w**2*rho = 1/rho**3 and x'' + w**2*x = 0: I = (1/2)*((rho*x' - rho'*x)**2 + (x/rho)**2) is constant` |
| 676 | `e1c5ef8d` | `Rule` | `Hill-Type Parametric Resonance` | `x'' + w_0**2*(1 + h*cos(gamma*t))*x = 0 unstable near gamma = 2*w_0/n (primary tongue gamma = 2*w_0, growth rate h*w_0/4)` |
| 677 | `cafcf1de` | `Rule` | `Kapitza Effective Potential` | `x'' = -V'(x) + a*w*cos(w*t)*f(x) has averaged effective potential V + (a**2/(4*w**2))*f(x)**2 (fast vibration limit)` |
| 678 | `acaed355` | `Rule` | `Hamiltonian Systems Rule` | `q' = dH/dp, p' = -dH/dq; H conserved, flow symplectic and volume preserving (Liouville's theorem)` |
| 679 | `f691247c` | `Rule` | `Poincare Recurrence Theorem` | `volume-preserving flow on a bounded set returns arbitrarily close to initial points infinitely often (almost all)` |
| 680 | `16bfafb2` | `Rule` | `Noether Theorem (mechanics): continuous symmetry of L(q, q', t) gives a conserved quantity; time translation` | `energy, space translation -> momentum, rotation -> angular momentum` |
| 681 | `1957c14a` | `Rule` | `Lagrangian to Hamiltonian` | `H(q,p) = p*q' - L with p = dL/dq' (Legendre transform, L strictly convex in q')` |
| 682 | `2af9a29e` | `Rule` | `Euler-Lagrange Equation` | `d/dt(dL/dq') - dL/dq = 0` |
| 683 | `3b7f5e74` | `Rule` | `Euler Rigid Body Equations` | `I_1*w_1' = (I_2 - I_3)*w_2*w_3 and cyclic permutations; kinetic energy and squared angular momentum are conserved` |
| 684 | `91cd19eb` | `Rule` | `Liouville-Arnold Theorem` | `Hamiltonian system with n independent Poisson-commuting integrals on a compact connected level set is integrable by quadratures; motion is quasi-periodic on an n-torus (action-angle variables)` |
| 685 | `755befe4` | `Rule` | `KAM Theorem` | `for a nondegenerate integrable Hamiltonian H_0(I) + eps*H_1 with analytic perturbation, most (positive-measure) invariant tori with Diophantine frequencies persist, deformed, for small eps` |
| 686 | `4d6758af` | `Rule` | `Diophantine Condition` | `abs(k . w) >= gamma/abs(k)**tau for all nonzero integer k, tau >= n - 1` |
| 687 | `854fe46f` | `Rule` | `Birkhoff Normal Form` | `near an elliptic equilibrium, symplectic changes remove nonresonant terms to arbitrary finite order` |
| 688 | `5619ba0e` | `Rule` | `Poincare-Birkhoff Theorem` | `an area-preserving twist map of the annulus has at least two fixed points` |
| 689 | `20b4c3e8` | `Rule` | `Arnold Diffusion` | `in more than two degrees of freedom, KAM tori do not confine orbits; slow drift can occur along resonance webs (generic expectation, proven in classes)` |
| 690 | `d6814b0b` | `Rule` | `Smale Horseshoe` | `transversal homoclinic point of a planar diffeomorphism implies an invariant Cantor set conjugate to the full shift on two symbols` |
| 691 | `3768a829` | `Rule` | `Melnikov Method` | `M(t_0) = int_(-inf..inf) f(q_0(t)) ^ g(q_0(t), t + t_0) dt; simple zero => transversal homoclinic intersection => chaos for small perturbation` |
| 692 | `ef3423c2` | `Rule` | `Lyapunov Exponent` | `lambda = lim_(t->inf) (1/t)*ln(abs(delta(t))/abs(delta(0))); positive for chaotic orbits` |
| 693 | `f5297293` | `Rule` | `Kaplan-Yorke Dimension` | `D_KY = j + (lambda_1 + ... + lambda_j)/abs(lambda_(j+1)), j largest with nonnegative partial sum` |
| 694 | `0f2b045b` | `Rule` | `Sharkovskii Ordering` | `3 > 5 > 7 > ... > 2*3 > 2*5 > ... > 4*3 > ... > 8 > 4 > 2 > 1; period 3 implies all periods (continuous map of the interval)` |
| 695 | `b4d1de4b` | `Rule` | `Li-Yorke Theorem` | `continuous interval map with a period-3 point has chaotic orbits of all periods` |
| 696 | `83a72451` | `Rule` | `Feigenbaum Constants` | `period-doubling cascade ratio delta = 4.669201609... and scaling alpha = 2.502907875... (universal for unimodal maps)` |


#### P08.C02 Special Nonlinear ODE Table  (leaves 697..735, 39 leaves)

| ord | key | kind | expression | solution / key facts |
|---:|:---|:---|:---|:---|
| | | | **Painleve Equations** | |
| 697 | `885d5d6b` | `Row` | `P_I: y'' = 6*y**2 + t` | `no parameters; Boutroux tritronquee solutions with pole-free sectors; asymptotics y ~ +-sqrt(-t/6)` |
| 698 | `e4aae421` | `Row` | `P_II: y'' = 2*y**3 + t*y + alpha` | `alpha = 0: y = 0 is a solution; Airy-function solutions for alpha = n + 1/2; rational solutions for integer alpha` |
| 699 | `39282c18` | `Row` | `P_II rational solutions` | `alpha = 0: y = 0; alpha = 1: y = -1/t; alpha = 2: y = 1/t - 3*t**2/(t**3 + 4)` |
| 700 | `e35c0f95` | `Row` | `P_II Hastings-McLeod solution` | `alpha = 0: y ~ Ai(t) as t -> +inf, y ~ sqrt(-t/2) as t -> -inf (Tracy-Widom distribution connection)` |
| 701 | `aab5b8c1` | `Row` | `P_II Backlund transformation` | `y_(alpha+1) = -y_alpha - (alpha + 1/2)/(y_alpha' + y_alpha**2 + t/2)` |
| 702 | `6c25808d` | `Row` | `P_III: y'' = y'**2/y - y'/t + (alpha*y**2 + beta)/t + gamma*y**3 + delta/y` | `four parameters; special solutions via Bessel functions; reduces to D_6 normal form` |
| 703 | `ae698e47` | `Row` | `P_IV: y'' = y'**2/(2*y) + (3/2)*y**3 + 4*t*y**2 + 2*(t**2 - alpha)*y + beta/y` | `Hermite/parabolic cylinder special solutions; rational solutions on the Okamoto lattice` |
| 704 | `98794a93` | `Row` | `P_V: y'' = (1/(2*y) + 1/(y - 1))*y'**2 - y'/t + ((y - 1)**2/t**2)*(alpha*y + beta/y) + gamma*y/t + delta*y*(y + 1)/(y - 1)` | `Kummer/Whittaker special solutions; delta = 0 reduces to P_III` |
| 705 | `0825ef01` | `Row` | `P_VI` | `y'' = (1/2)*(1/y + 1/(y-1) + 1/(y-t))*y'**2 - (1/t + 1/(t-1) + 1/(y-t))*y' + y*(y-1)*(y-t)/(t**2*(t-1)**2)*(alpha + beta*t/y**2 + gamma*(t-1)/(y-1)**2 + delta*t*(t-1)/(y-t)**2); Gauss hypergeometric special solutions` |
| 706 | `e43dcee7` | `Row` | `KdV self-similar reduction` | `u = (3*t)**(-2/3)*U(z), z = x/(3*t)**(1/3), leads to P_II; stationary KdV traveling waves lead to Weierstrass elliptic functions` |
| 707 | `44496273` | `Row` | `Painleve and random matrices` | `Tracy-Widom F_2(s) = exp(-int_s^inf (x - s)*q(x)**2 dx), q = Hastings-McLeod solution of P_II` |
| | | | **Emden-Fowler and Related** | |
| 708 | `e47fa672` | `Row` | `Lane-Emden n = 0` | `y = 1 - x**2/6, first zero sqrt(6) approx 2.449` |
| 709 | `e57fa805` | `Row` | `Lane-Emden n = 1` | `y = sin(x)/x, first zero pi` |
| 710 | `e17fa1b9` | `Row` | `Lane-Emden n = 5` | `y = (1 + x**2/3)**(-1/2), infinite radius, finite mass` |
| 711 | `0a1e3ab1` | `Row` | `Lane-Emden n = 2, 3, 4` | `numerical: first zeros 4.3529, 6.8968, 14.9716` |
| 712 | `378156e4` | `Row` | `Lane-Emden n = 3 (Eddington)` | `xi_1 = 6.89685, -xi_1**2*theta'(xi_1) = 2.01824` |
| 713 | `e6a4d3b2` | `Row` | `Lane-Emden series` | `theta = 1 - x**2/6 + n*x**4/120 - n*(8*n - 5)*x**6/15120 + ...` |
| 714 | `95acd691` | `Row` | `Thomas-Fermi y'' = y**(3/2)/sqrt(x), y(0) = 1, y(inf) = 0` | `no closed form; y'(0) = -1.5880710...; Sommerfeld approximate y ~ 144/x**3 at large x (exact solution of the singular branch)` |
| 715 | `3cdce33e` | `Row` | `Gelfand-Bratu y'' + lambda*e**y = 0, y(0) = y(1) = 0` | `y = -2*ln(cosh((x - 1/2)*theta/2)/cosh(theta/4)) with theta = sqrt(2*lambda)*cosh(theta/4); two solutions for 0 < lambda < lambda_c = 3.5138, none for lambda > lambda_c` |
| | | | **Duffing, Van der Pol, Lienard** | |
| 716 | `a81e712e` | `Row` | `Undamped Duffing x'' + alpha*x + beta*x**3 = 0` | `x = A*cn(Omega*t, k) (beta > 0, alpha > 0): Omega**2 = alpha + beta*A**2, k**2 = beta*A**2/(2*(alpha + beta*A**2))` |
| 717 | `e9e55860` | `Row` | `Hardening Duffing frequency` | `w ~ sqrt(alpha)*(1 + 3*beta*A**2/(8*alpha)) (small amplitude)` |
| 718 | `9fedcca3` | `Row` | `Double-well Duffing x'' = x - x**3` | `equilibria 0 (saddle), +-1 (centers); homoclinic x = sqrt(2)*sech(t); energy E = x'**2/2 - x**2/2 + x**4/4` |
| 719 | `25a55f14` | `Row` | `Duffing forced harmonic balance` | `A**2*((alpha - w**2 + 3*beta*A**2/4)**2 + (delta*w)**2) = F**2 for x'' + delta*x' + alpha*x + beta*x**3 = F*cos(w*t)` |
| 720 | `16e1a673` | `Row` | `Duffing jump phenomenon` | `up to three amplitude branches (two stable, one unstable) for a frequency range, hysteresis` |
| 721 | `4fe56bd1` | `Row` | `Van der Pol x'' - mu*(1 - x**2)*x' + x = 0` | `origin unstable focus/node for mu > 0; unique stable limit cycle (Lienard); small mu amplitude 2` |
| 722 | `4875115c` | `Row` | `Rayleigh equation x'' + (x'**2/3 - 1)*x' + x = 0` | `differentiating and setting y = x' gives Van der Pol y'' + (y**2 - 1)*y' + y = 0 (mu = 1); unique limit cycle` |
| 723 | `4dc4fb5b` | `Row` | `Lienard equation x'' + f(x)*x' + x = 0 with f quadratic` | `at most one limit cycle (Lins-de Melo-Pugh)` |
| 724 | `7d3e1314` | `Row` | `Pendulum with torque and damping theta'' + delta*theta' + sin(theta) = I` | `for I < 1 two equilibria sin(theta) = I; for I > 1 only rotating motion; hysteresis between rotating and equilibrium states for small delta` |
| 725 | `16bcba5b` | `Row` | `Josephson junction (RCSJ)` | `same equation as damped driven pendulum; hysteretic I-V curve` |
| 726 | `e0b2f3a8` | `Row` | `Mathieu parametric oscillator` | `Floquet instability tongues around a = n**2, q = 0` |
| 727 | `bb1666f5` | `Row` | `Inverted pendulum with vibrating pivot (Kapitza)` | `stabilized when a**2*w**2 > 2*g*l (small a/l, large w)` |
| 728 | `e7b71ccb` | `Row` | `Rayleigh-Plesset (bubble) R*R'' + (3/2)*R'**2 = (p_B - p_inf)/rho` | `Rayleigh collapse time t_c = 0.915*R_0*sqrt(rho/Delta p)` |
| 729 | `cafd3b67` | `Row` | `Michaelis-Menten-Henri: s' = -V*s/(K + s)` | `implicit: K*ln(s_0/s) + (s_0 - s) = V*t; solution s = K*W((s_0/K)*e**((s_0 - V*t)/K)) with Lambert W` |
| 730 | `1b9b812f` | `Row` | `Lambert W solution of y' = -y/(1 + y) type` | `y*e**y = C*e**(-t): y = W(C*e**(-t))` |
| 731 | `e60c8a2a` | `Row` | `Clausius-Clapeyron/Antoine style` | `d ln p/dT = L/(R*T**2) => p = p_0*exp(-(L/R)*(1/T - 1/T_0))` |
| 732 | `856db89e` | `Row` | `Chemostat/Monod growth` | `S' = D*(S_0 - S) - mu_max*S*x/(Y*(K + S)); washout stability condition` |
| 733 | `88ebe373` | `Row` | `Chua circuit` | `3-D piecewise-linear system with double-scroll chaotic attractor` |
| 734 | `6e943757` | `Row` | `Moore-Spiegel, Chen, Lu and Sprott systems` | `named 3-D chaotic flows with quadratic nonlinearities and strange attractors` |
| 735 | `213951a9` | `Row` | `Lane-Emden critical exponent y'' + ((N - 1)/x)*y' + y**p = 0, y(0) = 1, N > 2` | `p = (N + 2)/(N - 2): y = (1 + x**2/(N*(N - 2)))**(-(N - 2)/2) (exact positive entire solution)` |


### Part P09 — STABILITY, BIFURCATION, CHAOS AND NAMED DYNAMICAL MODELS  (leaves 736..825)


#### P09.C01 Stability and Dynamics Rules  (leaves 736..778, 43 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 736 | `64239842` | `Rule` | `Lyapunov Stability Definitions: x_* stable if for each eps exists delta with abs(x(0) - x_*) < delta => abs(x(t) - x_*) < eps for t >= 0; asymptotically stable if also x(t)` | `x_*` |
| 737 | `d9505f31` | `Rule` | `Lyapunov Direct Method (stability)` | `V continuous, V(x_*) = 0, V > 0 elsewhere, V' <= 0 along orbits => x_* stable` |
| 738 | `440d0a25` | `Rule` | `Lyapunov Direct Method (asymptotic)` | `V' < 0 for x != x_* => asymptotically stable; if V radially unbounded => globally asymptotically stable` |
| 739 | `70ce83ab` | `Rule` | `LaSalle Invariance Principle` | `V' <= 0 on a compact positively invariant set => orbits tend to the largest invariant set inside {V' = 0}` |
| 740 | `79fc1d1f` | `Rule` | `Chetaev Instability Theorem` | `V > 0 in a region near x_*, V = 0 on its boundary there, V' > 0 in the region => x_* unstable` |
| 741 | `337c7db2` | `Rule` | `Lyapunov Indirect Method` | `x' = f(x), A = Df(x_*): all Re(lambda) < 0 => asymptotically stable; some Re(lambda) > 0 => unstable; Re = 0 undecided` |
| 742 | `1b7f8431` | `Rule` | `Lyapunov Function for Linear Systems` | `A Hurwitz => V = x**T*P*x with A**T*P + P*A = -Q (Q > 0) is a strict Lyapunov function` |
| 743 | `aeed2f1b` | `Rule` | `Hartman-Grobman Theorem` | `near a hyperbolic equilibrium the flow is topologically conjugate to the linearized flow (homeomorphism, in general not differentiable)` |
| 744 | `c461398a` | `Rule` | `Stable Manifold Theorem` | `hyperbolic equilibrium has local stable and unstable manifolds, tangent to E_s and E_u, as smooth as f` |
| 745 | `453e3d78` | `Rule` | `Center Manifold Theorem` | `eigenspace E_c of dimension k yields an invariant C**r manifold tangent to E_c; reduced dynamics y' = g(y, h(y)) decides stability` |
| 746 | `836b0faf` | `Rule` | `Center Manifold Approximation` | `for y' = B*y + f(y, z), z' = C*z + g(y, z) (B on the center space, C hyperbolic) the graph z = h(y) satisfies Dh(y)*(B*y + f(y, h)) = C*h + g(y, h), h(0) = Dh(0) = 0, solved order by order` |
| 747 | `52c17953` | `Rule` | `Poincare-Bendixson Theorem` | `bounded orbit of a planar C**1 flow with finitely many equilibria in its omega-limit set either tends to an equilibrium, is periodic, or the omega-limit set contains equilibria and connecting orbits (homoclinic/heteroclinic cycle)` |
| 748 | `2b976c16` | `Rule` | `Poincare-Bendixson Corollary` | `planar systems cannot be chaotic; every bounded omega-limit set with no equilibrium is a periodic orbit` |
| 749 | `3dad763e` | `Rule` | `Index Theory` | `Poincare index of a closed orbit is +1; a periodic orbit encloses equilibria with indices summing to +1 (saddle -1; node, focus, center +1)` |
| 750 | `76f2939d` | `Rule` | `Bendixson Negative Criterion` | `div f != 0 with constant sign on simply connected D => no periodic orbit in D` |
| 751 | `6012e3dd` | `Rule` | `Gradient Systems` | `x' = -grad V(x) have no periodic orbits; V strictly decreases except at equilibria` |
| 752 | `bc1996f7` | `Rule` | `Hamiltonian Planar Systems` | `x' = H_y, y' = -H_x: centers at strict local extrema of H, saddles at saddle points of H` |
| 753 | `8e874274` | `Rule` | `Reversible Systems` | `if R(x, y) = (-x, y) reverses time then orbits symmetric about x = 0 near a center persist as a center under perturbation` |
| 754 | `98f9d8ea` | `Rule` | `Normal Form Saddle-Node` | `x' = mu + x**2; equilibria x = +-sqrt(-mu) for mu < 0; none for mu > 0` |
| 755 | `2a5bb083` | `Rule` | `Normal Form Transcritical` | `x' = mu*x - x**2; equilibria 0 and mu exchanging stability` |
| 756 | `b01eb270` | `Rule` | `Normal Form Supercritical Pitchfork` | `x' = mu*x - x**3; equilibrium 0 stable for mu < 0, stable branches +-sqrt(mu) for mu > 0` |
| 757 | `a56a02d3` | `Rule` | `Normal Form Subcritical Pitchfork` | `x' = mu*x + x**3 - x**5; hysteresis loop; unstable branches +-sqrt(-mu) for mu < 0` |
| 758 | `e595e5fa` | `Rule` | `Normal Form Hopf (polar)` | `r' = mu*r - r**3, theta' = w; supercritical: stable limit cycle radius sqrt(mu) for mu > 0` |
| 759 | `b5ea24a3` | `Rule` | `Normal Form Hopf (subcritical)` | `r' = mu*r + r**3 - r**5; for -1/4 < mu < 0 unstable cycle r**2 = (1 - sqrt(1 + 4*mu))/2 and stable large cycle r**2 = (1 + sqrt(1 + 4*mu))/2 (hysteresis, jump to large cycle)` |
| 760 | `5ae415ea` | `Rule` | `Hopf Bifurcation Theorem` | `eigenvalues cross the imaginary axis at +-i*w transversally and first Lyapunov coefficient l_1 != 0 => periodic orbits of amplitude proportional to sqrt(abs(mu)); l_1 < 0 supercritical (stable cycle), l_1 > 0 subcritical (unstable cycle)` |
| 761 | `08d93e71` | `Rule` | `First Lyapunov Coefficient (planar x' = -w*y + f(x,y), y' = w*x + g(x,y))` | `l_1 = (1/16)*(f_xxx + f_xyy + g_xxy + g_yyy) + (1/(16*w))*(f_xy*(f_xx + f_yy) - g_xy*(g_xx + g_yy) - f_xx*g_xx + f_yy*g_yy), derivatives at the equilibrium (Guckenheimer-Holmes)` |
| 762 | `fa5e1702` | `Rule` | `Bogdanov-Takens Bifurcation` | `double-zero eigenvalue; unfolding x' = y, y' = mu_1 + mu_2*y + x**2 +- x*y includes saddle-node, Hopf and homoclinic curves` |
| 763 | `ecdec56a` | `Rule` | `Cusp Bifurcation` | `x' = mu_1 + mu_2*x - x**3 gives fold curves meeting at a cusp point; bistability region` |
| 764 | `f1903741` | `Rule` | `Period-Doubling (Flip) Bifurcation` | `Floquet multiplier crosses -1; period-2 cycle appears` |
| 765 | `200b8b24` | `Rule` | `Neimark-Sacker Bifurcation` | `discrete map with complex multiplier crossing the unit circle gives invariant closed curve` |
| 766 | `a7edace5` | `Rule` | `Homoclinic Bifurcation: saddle loop forms periodic orbit of period` | `inf as mu -> mu_c; Shilnikov: saddle-focus homoclinic with Re(lambda_s)/Re(lambda_u) conditions gives horseshoes` |
| 767 | `14de3b76` | `Rule` | `SNIC (Saddle-Node on Invariant Circle): period T ~ C/sqrt(mu) as mu` | `0+ (square-root divergence, zero-frequency onset)` |
| 768 | `621474c4` | `Rule` | `Fold Bifurcation of Cycles` | `two periodic orbits (stable and unstable) collide` |
| 769 | `3797c979` | `Rule` | `Lyapunov-Schmidt Reduction` | `reduces bifurcation problem F(x, mu) = 0 near a singular point to finite-dimensional bifurcation equation` |
| 770 | `9c1a9795` | `Rule` | `Normal Form Theory` | `x' = Ax + f(x) can be conjugated to remove nonresonant monomials; resonance condition lambda_j = sum m_i*lambda_i` |
| 771 | `fbbcf373` | `Rule` | `Logistic Map` | `x_(n+1) = r*x_n*(1 - x_n): fixed point 1 - 1/r stable for 1 < r < 3; period doubling at r = 3, 1 + sqrt(6) = 3.449, accumulation r_inf = 3.5699; chaos beyond; period-3 window at r = 1 + sqrt(8) = 3.8284` |
| 772 | `656dba7a` | `Rule` | `Logistic Map r = 4` | `x_n = sin**2(2**n*theta*pi) exact solution; invariant density 1/(pi*sqrt(x*(1-x))); Lyapunov exponent ln 2` |
| 773 | `a47f622d` | `Rule` | `Henon Map` | `x' = 1 - a*x**2 + y, y' = b*x; classical a = 1.4, b = 0.3 strange attractor, Lyapunov exponents approx 0.42 and -1.62; fixed points x = (-(1-b) +- sqrt((1-b)**2 + 4a))/(2a)` |
| 774 | `a597a2b4` | `Rule` | `Tent Map: x` | `mu*min(x, 1 - x), mu = 2 full tent chaos with Lyapunov exponent ln 2` |
| 775 | `c3d9253e` | `Rule` | `Standard Map` | `p' = p + K*sin(theta), theta' = theta + p'; area preserving; last KAM torus breaks near K approx 0.9716` |
| 776 | `bc99ec5e` | `Rule` | `Arnold Tongues` | `circle map theta' = theta + Omega - (K/(2*pi))*sin(2*pi*theta): mode-locking regions p/q widen with K, devil's staircase at K = 1` |
| 777 | `bab25bd6` | `Rule` | `Sensitive Dependence` | `nearby orbits separate like e**(lambda_max*t); predictability horizon ~ (1/lambda_max)*ln(Delta/delta_0)` |
| 778 | `7111938f` | `Rule` | `Strange Attractor Dimension` | `Lorenz attractor correlation/fractal dimension approx 2.06 (sigma=10, beta=8/3, rho=28)` |


#### P09.C02 Named Dynamical System Table  (leaves 779..825, 47 leaves)

| ord | key | kind | expression | equilibria, invariants and chaos facts |
|---:|:---|:---|:---|:---|
| | | | **Lorenz, Rossler and Related Chaotic Flows** | |
| 779 | `6316ee0d` | `Row` | `Lorenz x' = sigma*(y - x), y' = x*(rho - z) - y, z' = x*y - beta*z` | `equilibria origin and C_+- = (+-sqrt(beta*(rho-1)), +-sqrt(beta*(rho-1)), rho - 1) for rho > 1` |
| 780 | `efce93e3` | `Row` | `Lorenz divergence` | `div f = -(sigma + 1 + beta) < 0: phase volume shrinks as e**(-(sigma + 1 + beta)*t)` |
| 781 | `66994c12` | `Row` | `Lorenz origin stability` | `origin stable for rho < 1; pitchfork at rho = 1; C_+- stable for 1 < rho < rho_H` |
| 782 | `453c1b80` | `Row` | `Lorenz Hopf point` | `rho_H = sigma*(sigma + beta + 3)/(sigma - beta - 1) = 24.7368 (sigma = 10, beta = 8/3)` |
| 783 | `b0507b51` | `Row` | `Lorenz absorbing ellipsoid` | `trajectories enter bounded region: x**2 + y**2 + (z - sigma - rho)**2 <= C` |
| 784 | `505e5c6c` | `Row` | `Lorenz exponents (sigma=10, beta=8/3, rho=28)` | `lambda approx (0.906, 0, -14.572); Kaplan-Yorke D approx 2.062` |
| 785 | `de4c78d0` | `Row` | `Lorenz at rho = 28` | `equilibria C_+- = (+-6*sqrt(2), +-6*sqrt(2), 27) approx (+-8.485, +-8.485, 27)` |
| 786 | `829f0024` | `Row` | `Rossler x' = -y - z, y' = x + a*y, z' = b + z*(x - c)` | `classical a = 0.2, b = 0.2, c = 5.7: chaotic spiral attractor; period-doubling route as c increases` |
| 787 | `7449843e` | `Row` | `Rossler equilibria` | `x_+- = (c +- sqrt(c**2 - 4*a*b))/2, y = -x/a, z = x/a` |
| 788 | `b04e0609` | `Row` | `Chen system x' = a*(y - x), y' = (c - a)*x - x*z + c*y, z' = x*y - b*z` | `a = 35, b = 3, c = 28 chaotic` |
| 789 | `5f478852` | `Row` | `Lu system x' = a*(y - x), y' = -x*z + c*y, z' = x*y - b*z` | `a = 36, b = 3, c = 20 chaotic; bridges Lorenz and Chen` |
| 790 | `0d7a5e98` | `Row` | `Chua circuit x' = alpha*(y - x - f(x)), y' = x - y + z, z' = -beta*y` | `double scroll for alpha approx 15.6, beta approx 28, piecewise-linear f` |
| 791 | `76b34943` | `Row` | `Jerk equation x''' + 2.017*x'' - x'**2 + x = 0` | `one of Sprott's algebraically simple chaotic flows (A = 2.017)` |
| 792 | `44dd4122` | `Row` | `Double pendulum` | `4D Hamiltonian system; chaotic above energy threshold, regular for small oscillations; normal modes for small angles` |
| 793 | `b0dfe8ff` | `Row` | `Double pendulum small-angle modes (equal m, l)` | `w**2 = (g/l)*(2 +- sqrt(2))` |
| 794 | `efe43ea6` | `Row` | `Kicked rotor` | `standard map; chaos onset at K approx 1 (global); diffusion D approx K**2/2 for large K` |
| 795 | `cc3b2189` | `Row` | `Henon-Heiles x'' = -x - 2*x*y, y'' = -y - x**2 + y**2` | `H = (p_x**2 + p_y**2)/2 + (x**2 + y**2)/2 + x**2*y - y**3/3; regular for E < 1/12, chaotic mixed above up to escape energy 1/6` |
| 796 | `1a490e14` | `Row` | `Lotka-Volterra x' = x*(a - b*y), y' = y*(-c + d*x)` | `equilibria (0,0) saddle, (c/d, a/b) center; first integral d*x - c*ln x + b*y - a*ln y; period T ~ 2*pi/sqrt(a*c) small orbits` |
| 797 | `b9127b84` | `Row` | `Lotka-Volterra with logistic prey` | `x' = r*x*(1 - x/K) - b*x*y, y' = d*x*y - c*y: interior equilibrium x_* = c/d, stable focus/node (Lyapunov function exists)` |
| 798 | `073f122c` | `Row` | `Rosenzweig-MacArthur` | `x' = r*x*(1 - x/K) - a*x*y/(1 + a*h*x), y' = e*a*x*y/(1 + a*h*x) - m*y; paradox of enrichment (Hopf as K increases)` |
| 799 | `3eca9a13` | `Row` | `Competitive Lotka-Volterra x_i' = r_i*x_i*(1 - sum a_ij*x_j/K_i)` | `coexistence iff a_12 < K_1/K_2 and a_21 < K_2/K_1 (two species weak competition)` |
| 800 | `15b240b5` | `Row` | `May-Leonard (cyclic competition)` | `heteroclinic cycle; stability of interior point depends on alpha + beta versus 2` |
| 801 | `be1b27d7` | `Row` | `Kermack-McKendrick SIR S' = -beta*S*I/N, I' = beta*S*I/N - gamma*I, R' = gamma*I` | `R_0 = beta/gamma; epidemic grows iff R_0*S(0)/N > 1; final size (S(0) ~ N): ln(S_inf/N) = -R_0*(1 - S_inf/N)` |
| 802 | `31e1be08` | `Row` | `SIR invariants` | `S + I + R = N; dI/dS = -1 + N/(R_0*S); peak I_max = N*(1 - (1 + ln R_0)/R_0) for S(0) ~ N, I(0) ~ 0` |
| 803 | `a70184fd` | `Row` | `SIS model I' = beta*I*(1 - I/N) - gamma*I` | `logistic: I_* = N*(1 - 1/R_0) endemic if R_0 > 1` |
| 804 | `339a5f60` | `Row` | `SEIR S' = -beta*S*I, E' = beta*S*I - sigma*E, I' = sigma*E - gamma*I` | `R_0 = beta*S_0/gamma (N-scaled); next generation matrix eigenvalue` |
| 805 | `ed3c78a1` | `Row` | `SIR with vital dynamics (births = deaths = mu*N)` | `endemic equilibrium S_* = N/R_0 with R_0 = beta/(gamma + mu); damped oscillations of angular frequency approx sqrt(mu*(R_0 - 1)*(gamma + mu))` |
| 806 | `f43aede6` | `Row` | `Gompertz tumor growth N' = r*N*ln(K/N)` | `N = K*exp(ln(N_0/K)*e**(-r*t))` |
| 807 | `b8fa80bc` | `Row` | `Von Bertalanffy growth L' = k*(L_inf - L)` | `L = L_inf - (L_inf - L_0)*e**(-k*t)` |
| 808 | `5705be3d` | `Row` | `Allee effect N' = r*N*(N/A - 1)*(1 - N/K)` | `strong Allee: extinction threshold A (unstable), carrying capacity K stable` |
| 809 | `99bea51d` | `Row` | `Chemostat/Monod` | `mu(S) = mu_max*S/(K_s + S); washout equilibrium stable iff D > mu(S_0)` |
| 810 | `eb2f4514` | `Row` | `Hodgkin-Huxley C*V' = I - g_Na*m**3*h*(V - E_Na) - g_K*n**4*(V - E_K) - g_L*(V - E_L)` | `gating x' = alpha_x*(1 - x) - beta_x*x; resting V approx -65 mV; Hopf bifurcation at I approx 9.8 uA/cm**2` |
| 811 | `2bff0ed8` | `Row` | `FitzHugh-Nagumo v' = v - v**3/3 - w + I, w' = eps*(v + a - b*w)` | `equilibrium where v - v**3/3 - (v + a)/b + I = 0; Hopf when 1 - v_*^2 = eps*b (trace zero); relaxation oscillations small eps` |
| 812 | `29de2694` | `Row` | `Morris-Lecar and Hindmarsh-Rose` | `2D / 3D conductance-based reductions; bursting via slow-fast structure` |
| 813 | `690e6b3f` | `Row` | `Izhikevich neuron v' = 0.04*v**2 + 5*v + 140 - u + I, u' = a*(b*v - u)` | `reset v -> c, u -> u + d when v >= 30 mV; spiking/bursting repertoire` |
| 814 | `7113fe5f` | `Row` | `Brusselator x' = A + x**2*y - (B + 1)*x, y' = B*x - x**2*y` | `equilibrium (A, B/A); Hopf at B = 1 + A**2; stable limit cycle for B > 1 + A**2` |
| 815 | `dbb4d2a5` | `Row` | `Oregonator, Lotka chemical oscillator, Schnakenberg` | `Hopf-driven chemical oscillations; Schnakenberg u' = a - u + u**2*v, v' = b - u**2*v, equilibrium (a + b, b/(a + b)**2)` |
| 816 | `5cd0fdca` | `Row` | `Selkov glycolytic x' = -x + a*y + x**2*y, y' = b - a*y - x**2*y` | `equilibrium (b, b/(a + b**2)); Hopf when b**2 = (1 - 2*a ± sqrt(1 - 8*a))/2` |
| 817 | `0f1c7c19` | `Row` | `Gierer-Meinhardt / Turing kinetic conditions` | `kinetics stable (tr J < 0, det J > 0) but with diffusion unstable when d*f_u + g_v > 0 and (d*f_u + g_v)**2 > 4*d*det J` |
| 818 | `05ef43b4` | `Row` | `Goodwin oscillator` | `negative feedback loop with Hill function: oscillation requires Hill coefficient n > 8 for 3 stages` |
| 819 | `d659d87e` | `Row` | `Repressilator` | `3-gene ring with Hill repression; limit-cycle oscillations for sufficiently strong cooperativity` |
| 820 | `1e307c12` | `Row` | `Toggle switch u' = a/(1 + v**n) - u, v' = a/(1 + u**n) - v` | `bistable for n > 1 and a large; symmetric saddle plus two stable states` |
| 821 | `92d1cad3` | `Row` | `Kuramoto model theta_i' = w_i + (K/N)*sum sin(theta_j - theta_i)` | `order parameter r*e**(i*psi) = (1/N) sum e**(i*theta_j); K_c = 2/(pi*g(0)) for unimodal frequency density g` |
| 822 | `e57df01b` | `Row` | `Duffing-Holmes` | `x'' + delta*x' - x + x**3 = gamma*cos(w*t): Melnikov threshold gamma/delta > (4*cosh(pi*w/2))/(3*sqrt(2)*pi*w)` |
| 823 | `4e18a80e` | `Row` | `Pendulum nonlinear period` | `T = 4*K(sin(theta_0/2))/w_0 = 2*pi/w_0*(1 + theta_0**2/16 + 11*theta_0**4/3072 + ...)` |
| 824 | `5813d5f3` | `Row` | `Pendulum energy` | `E = theta'**2/2 - w_0**2*cos(theta); separatrix E = w_0**2` |
| 825 | `be7d0e77` | `Row` | `Pendulum small-angle damped` | `theta'' + 2*zeta*w_0*theta' + w_0**2*theta = 0` |


### Part P10 — PHYSICAL AND BIOLOGICAL MODELS WITH CLOSED-FORM SOLUTIONS  (leaves 826..892)


#### P10.C01 Physical Model Rules  (leaves 826..892, 67 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 826 | `993b42cc` | `Rule` | `Damped Oscillator Parameters` | `x'' + 2*zeta*w_0*x' + w_0**2*x = 0; zeta < 1 underdamped, zeta = 1 critical, zeta > 1 overdamped` |
| 827 | `98509358` | `Rule` | `Quality Factor and Decay` | `Q = 1/(2*zeta); amplitude envelope e**(-zeta*w_0*t); energy decays at rate 2*zeta*w_0` |
| 828 | `e304035d` | `Rule` | `Logarithmic Decrement` | `delta = ln(x_n/x_(n+1)) = 2*pi*zeta/sqrt(1 - zeta**2)` |
| 829 | `bd60404a` | `Rule` | `Steady-State Driven Response` | `x'' + 2*zeta*w_0*x' + w_0**2*x = (F/m)*cos(w*t) => amplitude A = (F/m)/sqrt((w_0**2 - w**2)**2 + (2*zeta*w_0*w)**2), phase tan(phi) = 2*zeta*w_0*w/(w_0**2 - w**2)` |
| 830 | `ddf43760` | `Rule` | `Resonance Peak` | `amplitude maximal at w_r = w_0*sqrt(1 - 2*zeta**2) (zeta < 1/sqrt(2)), A_max = (F/m)/(2*zeta*w_0**2*sqrt(1 - zeta**2))` |
| 831 | `a68a5366` | `Rule` | `Power Absorbed` | `mean power P = (F**2/(2*m))*(2*zeta*w_0*w**2)/((w_0**2 - w**2)**2 + (2*zeta*w_0*w)**2), maximum at w = w_0, bandwidth ~ 2*zeta*w_0` |
| 832 | `4fcdfb86` | `Rule` | `Conservation of Energy (Central Force)` | `E = m*v**2/2 + V(r) constant; angular momentum L = m*r**2*theta' constant` |
| 833 | `fba740e0` | `Rule` | `Kepler Orbit Equation` | `u = 1/r satisfies u'' + u = G*M/h**2 (h = r**2 theta') => r = (h**2/(G*M))/(1 + e*cos(theta - theta_0))` |
| 834 | `f0ec1491` | `Rule` | `Kepler Third Law` | `T**2 = 4*pi**2*a**3/(G*M) for elliptical orbit with semi-major axis a` |
| 835 | `ed394a7e` | `Rule` | `Vis-Viva Equation` | `v**2 = G*M*(2/r - 1/a)` |
| 836 | `ff1e445a` | `Rule` | `Kepler's Equation` | `M = E - e*sin(E) (mean anomaly M = n*t, eccentric anomaly E); r = a*(1 - e*cos E); tan(nu/2) = sqrt((1 + e)/(1 - e))*tan(E/2)` |
| 837 | `f0110c3b` | `Rule` | `Orbit Energy` | `specific energy eps = v**2/2 - G*M/r = -G*M/(2*a) (ellipse), 0 (parabola), > 0 (hyperbola); eccentricity e = sqrt(1 + 2*eps*h**2/(G*M)**2)` |
| 838 | `89ef4d74` | `Rule` | `Rocket Equation (Tsiolkovsky)` | `dv = -v_e*d(ln m) => Delta v = v_e*ln(m_0/m_f)` |
| 839 | `3f9a6b8d` | `Rule` | `Projectile with Linear Drag` | `m*v' = m*g - k*v => v(t) = v_t*(1 - e**(-k*t/m)) (falling, v_t = m*g/k)` |
| 840 | `7c408402` | `Rule` | `Projectile with Quadratic Drag` | `m*v' = m*g - c*v**2 => v(t) = v_t*tanh(g*t/v_t), v_t = sqrt(m*g/c); distance fallen x = (v_t**2/g)*ln(cosh(g*t/v_t))` |
| 841 | `cb847fa8` | `Rule` | `Rising Projectile with Quadratic Drag` | `m*v' = -m*g - c*v**2 => v = v_t*tan(atan(v_0/v_t) - g*t/v_t); max height (v_t**2/(2*g))*ln(1 + v_0**2/v_t**2)` |
| 842 | `692e3bef` | `Rule` | `Linear Drag Trajectory` | `x(t) = (m*v_x0/k)*(1 - e**(-k*t/m)), y(t) = -(m*g/k)*t + (m/k)*(v_y0 + m*g/k)*(1 - e**(-k*t/m))` |
| 843 | `97a8f1d4` | `Rule` | `Newton's Law of Cooling` | `T' = -k*(T - T_env) => T = T_env + (T_0 - T_env)*e**(-k*t)` |
| 844 | `3d5f245c` | `Rule` | `Radioactive Decay` | `N' = -lambda*N => N = N_0*e**(-lambda*t); half-life t_1/2 = ln(2)/lambda; mean life 1/lambda` |
| 845 | `d9107762` | `Rule` | `Bateman Equations (decay chain)` | `N_n(t) = N_1(0)*sum_(i=1..n) c_i*e**(-lambda_i*t), c_i = (prod_(j=1..n-1) lambda_j)/prod_(j != i)(lambda_j - lambda_i) for distinct lambda_j` |
| 846 | `79a77372` | `Rule` | `Secular Equilibrium: lambda_1 << lambda_2 => N_2/N_1` | `lambda_1/lambda_2 (activities equal)` |
| 847 | `9e90ad4d` | `Rule` | `Transient Equilibrium: lambda_1 < lambda_2 => N_2/N_1` | `lambda_1/(lambda_2 - lambda_1)` |
| 848 | `ac6cb92b` | `Rule` | `Two-Step Chain` | `N_1' = -lambda_1*N_1, N_2' = lambda_1*N_1 - lambda_2*N_2 => N_2 = N_1(0)*lambda_1/(lambda_2 - lambda_1)*(e**(-lambda_1*t) - e**(-lambda_2*t)), peak at t = ln(lambda_2/lambda_1)/(lambda_2 - lambda_1)` |
| 849 | `ddf7cd2d` | `Rule` | `RC Circuit` | `R*C*V_c' + V_c = V_s => V_c = V_s + (V_0 - V_s)*e**(-t/(R*C)); time constant tau = R*C` |
| 850 | `c7b9d102` | `Rule` | `RL Circuit` | `L*I' + R*I = V => I = (V/R)*(1 - e**(-R*t/L)); time constant L/R` |
| 851 | `fab53d36` | `Rule` | `Series RLC Circuit` | `L*q'' + R*q' + q/C = V(t); w_0 = 1/sqrt(L*C), zeta = (R/2)*sqrt(C/L); critical resistance R_c = 2*sqrt(L/C)` |
| 852 | `baa98ef8` | `Rule` | `RLC Impedance` | `Z = R + i*(w*L - 1/(w*C)); resonance at w_0 = 1/sqrt(L*C), Q = (1/R)*sqrt(L/C)` |
| 853 | `9959909d` | `Rule` | `Mass-Spring Frequency` | `m*x'' + k*x = 0 => w = sqrt(k/m), period 2*pi*sqrt(m/k); springs in parallel add k, in series add 1/k` |
| 854 | `554f352d` | `Rule` | `Pendulum Small Angle` | `theta'' + (g/L)*theta = 0 => period 2*pi*sqrt(L/g)` |
| 855 | `bc4eda8a` | `Rule` | `Physical Pendulum` | `I*theta'' + m*g*d*sin(theta) = 0, small-angle period 2*pi*sqrt(I/(m*g*d))` |
| 856 | `e634ede8` | `Rule` | `Torsional Pendulum` | `I*theta'' + kappa*theta = 0, period 2*pi*sqrt(I/kappa)` |
| 857 | `5c158b6e` | `Rule` | `Coupled Pendulums` | `x_1'' = -w_0**2*x_1 - kappa*(x_1 - x_2), x_2'' similar: modes w_0 (in phase) and sqrt(w_0**2 + 2*kappa) (anti-phase); beats at frequency difference` |
| 858 | `62a4691e` | `Rule` | `Brachistochrone and Tautochrone` | `cycloid x = R*(t - sin t), y = R*(1 - cos t); period of oscillation on an inverted cycloid is 4*pi*sqrt(R/g) independent of amplitude` |
| 859 | `c4481616` | `Rule` | `Catenary and Hanging Cable` | `y = a*cosh((x - c)/a) + b with a = T_H/(w) (horizontal tension over weight per length)` |
| 860 | `1011da62` | `Rule` | `Elastica / Euler Buckling` | `EI*y'''' + P*y'' = 0 on [0, L] pinned: critical load P_cr = pi**2*E*I/L**2; mode sin(pi*x/L)` |
| 861 | `89343dc8` | `Rule` | `Beam Equation` | `EI*y'''' = q(x); uniformly loaded simply supported beam y = q*x*(L**3 - 2*L*x**2 + x**3)/(24*E*I)` |
| 862 | `a080c992` | `Rule` | `Cantilever Beam Deflection` | `end load P: y(x) = P*x**2*(3*L - x)/(6*E*I), tip deflection P*L**3/(3*E*I)` |
| 863 | `10e95ed2` | `Rule` | `Euler-Bernoulli Beam Frequencies` | `simply supported w_n = (n*pi/L)**2*sqrt(E*I/(rho*A)); cantilever beta_n*L = 1.8751, 4.6941, 7.8548 (roots of cos(beta*L)*cosh(beta*L) = -1)` |
| 864 | `e848898b` | `Rule` | `Hanging Chain Small Oscillations` | `y_tt = g*(x*y_x)_x (x from free end) gives modes J_0(2*w*sqrt(x/g)); frequencies from J_0(2*w*sqrt(L/g)) = 0` |
| 865 | `8e682c2e` | `Rule` | `Free Fall in Gravitational Field` | `r'' = -G*M/r**2 radial: time to fall from rest at r_0: t = (pi/2)*sqrt(r_0**3/(2*G*M))` |
| 866 | `b2d98d55` | `Rule` | `Escape Velocity` | `v_esc = sqrt(2*G*M/r); circular velocity sqrt(G*M/r)` |
| 867 | `f78a4535` | `Rule` | `Hohmann Transfer` | `Delta v_1 = sqrt(mu/r_1)*(sqrt(2*r_2/(r_1 + r_2)) - 1), Delta v_2 = sqrt(mu/r_2)*(1 - sqrt(2*r_1/(r_1 + r_2)))` |
| 868 | `78249599` | `Rule` | `Two-Body Reduction` | `relative motion r'' = -mu*r/abs(r)**3 with mu = G*(m_1 + m_2) reduced mass problem` |
| 869 | `91ce660d` | `Rule` | `Euler Three-Body Collinear and Lagrange Equilateral Solutions` | `exact periodic solutions with masses at rigid configuration rotating uniformly` |
| 870 | `8d42332f` | `Rule` | `Lagrange Points of Restricted Three-Body Problem` | `L_1, L_2, L_3 collinear (unstable), L_4, L_5 equilateral stable iff mass ratio mu < (1 - sqrt(23/27))/2 = 0.03852 (Routh criterion)` |
| 871 | `5c7cc032` | `Rule` | `Chemical Kinetics Order Rules` | `rate = -d[A]/dt = k*[A]**n; half-life t_1/2 = ln 2/k (n = 1), 1/(k*[A]_0) (n = 2), [A]_0/(2*k) (n = 0)` |
| 872 | `8af0937e` | `Rule` | `Arrhenius Law` | `k = A*exp(-E_a/(R*T)); d ln k/dT = E_a/(R*T**2)` |
| 873 | `07fbd161` | `Rule` | `Michaelis-Menten Quasi-Steady State` | `v = V_max*[S]/(K_M + [S]), V_max = k_cat*[E]_T, K_M = (k_(-1) + k_cat)/k_1` |
| 874 | `438c663c` | `Rule` | `Lineweaver-Burk` | `1/v = (K_M/V_max)*(1/[S]) + 1/V_max (straight line)` |
| 875 | `f0b62518` | `Rule` | `Hill Equation` | `theta = [L]**n/(K**n + [L]**n); Hill coefficient n measures cooperativity` |
| 876 | `4e415847` | `Rule` | `Competitive Inhibition` | `v = V_max*[S]/(K_M*(1 + [I]/K_i) + [S])` |
| 877 | `f6499512` | `Rule` | `Drug Pharmacokinetics (one compartment, first order absorption)` | `C(t) = (F*D*k_a/(V*(k_a - k_e)))*(e**(-k_e*t) - e**(-k_a*t)); t_max = ln(k_a/k_e)/(k_a - k_e)` |
| 878 | `f72574ba` | `Rule` | `Intravenous Infusion` | `C(t) = (R/(k_e*V))*(1 - e**(-k_e*t)); steady state R/(k_e*V)` |
| 879 | `ad5c7c3e` | `Rule` | `Repeated Dosing Accumulation` | `accumulation factor 1/(1 - e**(-k_e*tau)) for dosing interval tau (first-order elimination)` |
| 880 | `e8de6579` | `Rule` | `Two-Compartment Model` | `bi-exponential C(t) = A*e**(-alpha*t) + B*e**(-beta*t), alpha, beta eigenvalues of the rate matrix` |
| 881 | `a3307530` | `Rule` | `Compound Interest ODE` | `M' = r*M + s => M = (M_0 + s/r)*e**(r*t) - s/r; loan payoff time ln(s/(s - r*M_0))/r` |
| 882 | `b8343091` | `Rule` | `Population with Harvesting` | `P' = r*P*(1 - P/K) - H: maximum sustainable yield H = r*K/4 at P = K/2; collapse for H > r*K/4` |
| 883 | `9e8bd73f` | `Rule` | `Tumor and Growth Laws` | `exponential, logistic, Gompertz, von Bertalanffy, Richards y' = r*y*(1 - (y/K)**nu) are standard growth models, all solvable by a power substitution` |
| 884 | `1d2e842e` | `Rule` | `Richards Growth` | `y = K/(1 + Q*e**(-r*nu*t))**(1/nu) solves y' = r*y*(1 - (y/K)**nu)` |
| 885 | `67b874a7` | `Rule` | `Cable Equation Steady State` | `lambda**2*V'' = V => V = V_0*e**(-x/lambda), lambda = sqrt(r_m/r_i)` |
| 886 | `5e1c2403` | `Rule` | `Hodgkin-Huxley Resting Equilibrium` | `V_rest solves sum_ion g_ion*(V - E_ion) = 0 at gating steady states` |
| 887 | `fb01b79a` | `Rule` | `Tank Mixing Problem` | `V*c' = c_in*r - c*r (constant volume) => c = c_in + (c_0 - c_in)*e**(-r*t/V)` |
| 888 | `4a256b90` | `Rule` | `Tank with Changing Volume` | `V(t) = V_0 + (r_in - r_out)*t; c' + (r_out/V)*c = c_in*r_in/V solved by integrating factor (V/V_0)**(r_out/(r_in - r_out))` |
| 889 | `9a26fec0` | `Rule` | `Torricelli Draining` | `A*h' = -a*sqrt(2*g*h) => sqrt(h) = sqrt(h_0) - (a/A)*sqrt(g/2)*t; empties at t = (A/a)*sqrt(2*h_0/g)` |
| 890 | `a3f16043` | `Rule` | `Hanging Mass on Spring with Gravity` | `x'' + w**2*x = g gives equilibrium shift x_eq = g/w**2` |
| 891 | `0de6aeec` | `Rule` | `Light Damped Pendulum Energy Decay` | `energy E ~ E_0*e**(-gamma*t) with gamma = b/m (viscous damping)` |
| 892 | `f623fda8` | `Rule` | `Skydiver with Both Drags` | `v' = g - a*v - b*v**2 => v_t = (-a + sqrt(a**2 + 4*b*g))/(2*b)` |


### Part P11 — DELAY, FRACTIONAL, IMPULSIVE, STOCHASTIC, DAE AND LIE-SYMMETRY METHODS  (leaves 893..958)


#### P11.C01 Generalized ODE Rules  (leaves 893..958, 66 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 893 | `1e88a6e7` | `Rule` | `Delay Differential Equation (DDE)` | `y'(t) = f(t, y(t), y(t - tau)) needs initial function on [-tau, 0]; solution space infinite-dimensional` |
| 894 | `f8000358` | `Rule` | `Method of Steps` | `solve successively on [0,tau], [tau,2*tau], ..., each an ODE; solutions are piecewise smoother (C**k on [k*tau, (k+1)*tau])` |
| 895 | `a495b8e9` | `Rule` | `Characteristic Equation of Linear DDE` | `y' = a*y + b*y(t - tau): lambda = a + b*e**(-lambda*tau); infinitely many roots, finitely many in each right half-plane` |
| 896 | `b443a1b0` | `Rule` | `Hayes Stability Theorem` | `y' = -b*y(t - tau) (b > 0) asymptotically stable iff 0 < b*tau < pi/2; Hopf at b*tau = pi/2 with frequency pi/(2*tau)` |
| 897 | `d2d31f90` | `Rule` | `Lambert W Solution` | `lambda = a + W_k(b*tau*e**(-a*tau))/tau gives the characteristic roots of y' = a*y + b*y(t - tau)` |
| 898 | `688015ac` | `Rule` | `Wright's Equation` | `y' = -alpha*y(t - 1)*(1 + y(t)): Hopf bifurcation at alpha = pi/2; Wright proved global attractivity of 0 for alpha <= 3/2, Wright's conjecture extends this to alpha < pi/2` |
| 899 | `70efbe71` | `Rule` | `Hutchinson (Delayed Logistic)` | `y' = r*y*(1 - y(t - tau)/K): equilibrium K stable iff r*tau < pi/2, periodic solutions beyond` |
| 900 | `43dc27a8` | `Rule` | `Mackey-Glass Equation` | `x' = beta*x(t - tau)/(1 + x(t - tau)**n) - gamma*x: chaotic for tau approx 17, n = 10, beta = 0.2, gamma = 0.1` |
| 901 | `3441fb4f` | `Rule` | `Neutral DDE` | `d/dt(y(t) - c*y(t - tau)) = f(t, y, y(t - tau)); stability requires abs(c) < 1 for the neutral part` |
| 902 | `f328d5e1` | `Rule` | `Distributed Delay` | `y' = -int_0^inf k(s)*y(t - s) ds with k an exponential kernel reduces to an ODE system (linear chain trick)` |
| 903 | `e24be2d3` | `Rule` | `State-Dependent Delay` | `tau = tau(y(t)); solution theory via C**1 semiflow on a solution manifold` |
| 904 | `33d30941` | `Rule` | `Impulsive ODE` | `x' = f(t, x) for t != t_k, x(t_k+) = x(t_k-) + I_k(x(t_k-)); piecewise continuous, left-continuous solutions` |
| 905 | `206cd46f` | `Rule` | `Impulsive Linear Solution` | `x' = A*x, x(t_k+) = (I + B_k)*x(t_k-) => for t_k < t <= t_(k+1): x(t) = e**(A*(t - t_k))*(I + B_k)*e**(A*(t_k - t_(k-1)))*...*(I + B_1)*e**(A*t_1)*x_0` |
| 906 | `662cae77` | `Rule` | `Periodic Impulses Stability` | `x' = A*x with impulse (I + B) every T: stable iff spectral radius of (I + B)*e**(A*T) < 1` |
| 907 | `bffb9d06` | `Rule` | `Pulsed Vaccination / Dosing` | `x' = -k*x, x(nT+) = x(nT-) + D: steady-state peak D/(1 - e**(-k*T)), trough D*e**(-k*T)/(1 - e**(-k*T))` |
| 908 | `d771937f` | `Rule` | `Hybrid (Switched) Systems` | `x' = A_sigma(t)*x; common quadratic Lyapunov function sufficient for stability under arbitrary switching; dwell time conditions otherwise` |
| 909 | `e6f85d2e` | `Rule` | `Filippov Solutions` | `discontinuous x' = f(x) replaced by differential inclusion x' in convex hull of limiting values; sliding mode on discontinuity surface` |
| 910 | `1f15a4ae` | `Rule` | `Riemann-Liouville Fractional Integral` | `I**alpha f(t) = (1/Gamma(alpha))*int_0^t (t - s)**(alpha - 1)*f(s) ds, alpha > 0` |
| 911 | `9b1d7a88` | `Rule` | `Riemann-Liouville Derivative` | `D**alpha f = d**n/dt**n I**(n - alpha) f, n = ceil(alpha)` |
| 912 | `4affbbc6` | `Rule` | `Caputo Derivative` | `^C D**alpha f = I**(n - alpha) f**(n), n = ceil(alpha); Caputo accepts classical initial conditions` |
| 913 | `09e214d4` | `Rule` | `Caputo-RL Relation` | `^C D**alpha f = D**alpha (f - sum_(k=0..n-1) f**(k)(0)*t**k/k!)` |
| 914 | `1e4fcaf1` | `Rule` | `Fractional Power Rule` | `D**alpha t**p = Gamma(p + 1)/Gamma(p + 1 - alpha) * t**(p - alpha) for p > -1; Caputo derivative of constant is 0` |
| 915 | `1c6e4515` | `Rule` | `Laplace Transform of Caputo Derivative` | `L{^C D**alpha f} = s**alpha*F(s) - sum_(k=0..n-1) s**(alpha - 1 - k)*f**(k)(0)` |
| 916 | `ae178db5` | `Rule` | `Laplace Transform of Riemann-Liouville Derivative` | `L{D**alpha f} = s**alpha*F(s) - sum_(k=0..n-1) s**k*(D**(alpha - 1 - k) f)(0)` |
| 917 | `45ace088` | `Rule` | `Mittag-Leffler Function` | `E_(alpha,beta)(z) = sum_(k=0..inf) z**k/Gamma(alpha*k + beta); E_(1,1)(z) = e**z; E_(2,1)(-z**2) = cos z; E_(1/2,1)(z) = e**(z**2)*erfc(-z)` |
| 918 | `f486875b` | `Rule` | `Laplace Transform of Mittag-Leffler` | `L{t**(beta - 1)*E_(alpha,beta)(-lambda*t**alpha)} = s**(alpha - beta)/(s**alpha + lambda), Re(s) > lambda**(1/alpha)` |
| 919 | `24fa35c3` | `Rule` | `Fractional Linear ODE` | `^C D**alpha y + lambda*y = f(t), 0 < alpha <= 1 => y = y_0*E_alpha(-lambda*t**alpha) + int_0^t (t - s)**(alpha - 1)*E_(alpha,alpha)(-lambda*(t - s)**alpha)*f(s) ds` |
| 920 | `0491076c` | `Rule` | `Fractional Oscillator` | `^C D**alpha y + w**2*y = 0, 1 < alpha <= 2, y(0) = 1, y'(0) = 0 => y = E_alpha(-w**2*t**alpha)` |
| 921 | `2812fe0f` | `Rule` | `Mittag-Leffler Decay: E_alpha(-t) ~ 1/(Gamma(1 - alpha)*t) as t` | `inf (0 < alpha < 1), algebraic (not exponential) relaxation` |
| 922 | `476d6be9` | `Rule` | `Fractional Stability (Matignon)` | `^C D**alpha x = A*x (0 < alpha < 1) asymptotically stable iff abs(arg(lambda_i)) > alpha*pi/2 for all eigenvalues` |
| 923 | `6de7cd3e` | `Rule` | `Fractional Existence` | `^C D**alpha y = f(t, y) with Lipschitz f has unique continuous solution (Banach fixed point for Volterra integral form)` |
| 924 | `d0a800a1` | `Rule` | `Abel-Volterra Form` | `^C D**alpha y = f(t, y) <=> y(t) = sum y_k t**k/k! + (1/Gamma(alpha))*int_0^t (t - s)**(alpha - 1)*f(s, y(s)) ds` |
| 925 | `805d88d8` | `Rule` | `Stochastic Differential Equation (Ito)` | `dX_t = mu(X_t, t) dt + sigma(X_t, t) dW_t; strong solution unique if mu, sigma Lipschitz with linear growth` |
| 926 | `89c75d05` | `Rule` | `Ito Isometry` | `E[(int_0^T f dW)**2] = E[int_0^T f**2 dt]` |
| 927 | `79598d43` | `Rule` | `Ito Lemma` | `df(X_t, t) = (f_t + mu*f_x + (1/2)*sigma**2*f_xx) dt + sigma*f_x dW_t` |
| 928 | `0c37f84a` | `Rule` | `Ito Product Rule` | `d(X*Y) = X dY + Y dX + d<X,Y>` |
| 929 | `8ba01d62` | `Rule` | `Quadratic Variation` | `(dW)**2 = dt, dW*dt = 0, dt**2 = 0` |
| 930 | `f98528a8` | `Rule` | `Stratonovich-Ito Conversion` | `dX = sigma(X) o dW <=> dX = (1/2)*sigma*sigma' dt + sigma dW (Ito form)` |
| 931 | `f17036de` | `Rule` | `Stratonovich Chain Rule` | `classical chain rule holds: d f(X) = f'(X) o dX` |
| 932 | `5071db31` | `Rule` | `Feynman-Kac` | `u(x, t) = E[g(X_T) e**(-int_t^T V(X_s) ds) \| X_t = x] solves u_t + L u - V u = 0, u(T) = g` |
| 933 | `af5630b7` | `Rule` | `Fokker-Planck from SDE` | `p_t = -(mu*p)_x + (1/2)*(sigma**2*p)_xx for dX = mu dt + sigma dW` |
| 934 | `1a3dd683` | `Rule` | `Stochastic Euler-Maruyama` | `X_(n+1) = X_n + mu*h + sigma*sqrt(h)*xi_n, xi ~ N(0,1); strong order 1/2, weak order 1` |
| 935 | `53b83dad` | `Rule` | `Milstein Scheme` | `adds (1/2)*sigma*sigma'*((dW)**2 - h): strong order 1` |
| 936 | `81d34c9b` | `Rule` | `Langevin Equation` | `m*v' = -gamma*v + sqrt(2*gamma*k_B*T)*xi(t) => OU velocity, stationary variance k_B*T/m, diffusion D = k_B*T/gamma (Einstein)` |
| 937 | `4b097ad0` | `Rule` | `Einstein Relation` | `D = mu_mobility*k_B*T; mean-square displacement 2*d*D*t in d dimensions` |
| 938 | `f3d9b06d` | `Rule` | `Kolmogorov Backward Equation` | `u(x, t) = E[g(X_T) \| X_t = x] satisfies u_t + mu*u_x + (1/2)*sigma**2*u_xx = 0` |
| 939 | `ef79ae00` | `Rule` | `Girsanov Theorem` | `dW_t' = dW_t + theta_t dt is Brownian under Q with dQ/dP = exp(-int theta dW - (1/2) int theta**2 dt) (Novikov condition)` |
| 940 | `2eed7b3b` | `Rule` | `Stochastic Stability` | `dX = a*X dt + b*X dW is almost surely stable iff a < b**2/2 (Lyapunov exponent a - b**2/2); mean-square stable iff 2*a + b**2 < 0` |
| 941 | `3857279c` | `Rule` | `Differential-Algebraic Equation (DAE)` | `F(t, x, x') = 0 with F_(x') singular; semi-explicit x' = f(x, z), 0 = g(x, z)` |
| 942 | `4949367f` | `Rule` | `DAE Index` | `differentiation index = minimal number of differentiations of F = 0 needed to get an ODE for x'; index-1 semi-explicit iff g_z invertible` |
| 943 | `62b8fe93` | `Rule` | `DAE Index 2 Hessenberg` | `x' = f(x, z), 0 = g(x) with g_x*f_z invertible; constraint hidden, requires index reduction` |
| 944 | `590a48db` | `Rule` | `Pendulum as DAE` | `x'' = -lambda*x, y'' = -lambda*y - g, x**2 + y**2 = L**2 (index 3); differentiate three times for lambda` |
| 945 | `8edfe7e7` | `Rule` | `Kronecker Canonical Form` | `linear constant pencil E*x' = A*x with det(s*E - A) not identically zero decomposes into ODE part and nilpotent part of index nu` |
| 946 | `fb815665` | `Rule` | `Regular Pencil Solution` | `E*x' = A*x + f; nilpotent block N*z' = z + g => z = -sum_(k=0..nu-1) N**k*g**(k): requires f differentiable nu - 1 times` |
| 947 | `59e5c415` | `Rule` | `Implicit ODE (Singular Perturbation Link): eps*z' = g(x, z) with eps` | `0 gives DAE 0 = g(x, z) (reduced problem)` |
| 948 | `4d16d931` | `Rule` | `Lie Symmetry of ODE: one-parameter group x` | `x + eps*xi(x, y), y -> y + eps*eta(x, y) mapping solutions to solutions; infinitesimal generator X = xi*d/dx + eta*d/dy` |
| 949 | `c4df0c0b` | `Rule` | `Lie Prolongation` | `X**(1) = X + (eta_x + (eta_y - xi_x)*y' - xi_y*y'**2)*d/dy'; symmetry iff X**(n)(F)\|_(F = 0) = 0` |
| 950 | `380bd468` | `Rule` | `Canonical Coordinates` | `for a symmetry with generator X find r, s with X r = 0, X s = 1; the ODE becomes ds/dr = G(r) (quadrature)` |
| 951 | `bd3e8c93` | `Rule` | `Order Reduction by Symmetry` | `n-th order ODE with one symmetry reduces to (n-1)-th order in invariants; n symmetries forming a solvable group give solution by quadratures (Lie)` |
| 952 | `e10584b2` | `Rule` | `Standard Symmetries` | `autonomous y'' = f(y, y') has X = d/dx; scale-invariant ODEs have X = x*d/dx + q*y*d/dy; homogeneous degree-0 ODEs y' = F(y/x) have X = x*d/dx + y*d/dy` |
| 953 | `4b11fde4` | `Rule` | `Symmetry Algebra of y'' = 0` | `eight-dimensional sl(3, R) generated by d/dx, d/dy, x d/dx, y d/dy, x d/dy, y d/dx, x**2 d/dx + x*y d/dy, x*y d/dx + y**2 d/dy` |
| 954 | `17ad270e` | `Rule` | `Maximum Symmetry Dimensions` | `n-th order scalar ODE (n >= 2) has at most n + 4 point symmetries (n >= 3), 8 for n = 2; maximum attained iff linearizable to y**(n) = 0` |
| 955 | `de2fdaab` | `Rule` | `Noether Correspondence for ODE` | `variational symmetries of the action yield first integrals I with dI/dt = 0 along solutions` |
| 956 | `9c120456` | `Rule` | `Integrating Factor from Symmetry` | `if X = xi*d/dx + eta*d/dy is a symmetry of M dx + N dy = 0 then mu = 1/(xi*M + eta*N) is an integrating factor (where the denominator is nonzero)` |
| 957 | `4249fec0` | `Rule` | `Linearization Criterion (Lie)` | `second-order ODE y'' = F(x, y, y') is linearizable by point transformation iff F is at most cubic in y' with two compatibility conditions on coefficients (Lie's criterion)` |
| 958 | `f20aaa24` | `Rule` | `Linear ODE Symmetry` | `n-th order linear homogeneous ODE has the scaling symmetry y d/dy and the superposition symmetries sum c_i y_i(x) d/dy` |


### Part P12 — NUMERICAL METHODS FOR ODES  (leaves 959..1088)


#### P12.C01 Numerical ODE Rules  (leaves 959..1039, 81 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 959 | `1d0ae2ae` | `Rule` | `Explicit Euler` | `y_(n+1) = y_n + h*f(t_n, y_n); order 1; stability function R(z) = 1 + z; region abs(1 + z) <= 1` |
| 960 | `72eb9f4b` | `Rule` | `Implicit (Backward) Euler` | `y_(n+1) = y_n + h*f(t_(n+1), y_(n+1)); order 1; R(z) = 1/(1 - z); A-stable and L-stable` |
| 961 | `5eb9ecbc` | `Rule` | `Trapezoidal Rule (Crank-Nicolson)` | `y_(n+1) = y_n + (h/2)*(f_n + f_(n+1)); order 2; R(z) = (1 + z/2)/(1 - z/2); A-stable, not L-stable` |
| 962 | `333032ec` | `Rule` | `Implicit Midpoint Rule` | `y_(n+1) = y_n + h*f(t_n + h/2, (y_n + y_(n+1))/2); order 2; symplectic; same R as trapezoidal rule` |
| 963 | `eb61b01d` | `Rule` | `Explicit Midpoint` | `y_(n+1) = y_n + h*f(t_n + h/2, y_n + (h/2)*f_n); order 2; R(z) = 1 + z + z**2/2` |
| 964 | `8db8cacb` | `Rule` | `Heun (Improved Euler)` | `y_(n+1) = y_n + (h/2)*(f_n + f(t_n + h, y_n + h*f_n)); order 2` |
| 965 | `4f0018e2` | `Rule` | `Ralston Method (order 2)` | `weights 1/4, 3/4, nodes 0, 2/3; minimizes the leading error constant for order 2` |
| 966 | `ab7cc13a` | `Rule` | `Classical Runge-Kutta RK4` | `y_(n+1) = y_n + (h/6)*(k_1 + 2*k_2 + 2*k_3 + k_4); order 4; R(z) = 1 + z + z**2/2 + z**3/6 + z**4/24` |
| 967 | `ce85b7e2` | `Rule` | `RK 3/8 Rule` | `order 4; k_2 = f(t + h/3, y + h*k_1/3), k_3 = f(t + 2*h/3, y - h*k_1/3 + h*k_2), k_4 = f(t + h, y + h*(k_1 - k_2 + k_3)); weights 1/8, 3/8, 3/8, 1/8` |
| 968 | `599b5137` | `Rule` | `Kutta Third Order` | `nodes 0, 1/2, 1; weights 1/6, 2/3, 1/6; order 3` |
| 969 | `3b78f54a` | `Rule` | `Butcher Tableau` | `c \| A over b**T; explicit iff A strictly lower triangular; consistency sum_j a_ij = c_i, sum b_i = 1` |
| 970 | `3e388790` | `Rule` | `Order Conditions (through 3)` | `order 1: sum b_i = 1; order 2: sum b_i c_i = 1/2; order 3: sum b_i c_i**2 = 1/3 and sum b_i a_ij c_j = 1/6` |
| 971 | `5e7a609e` | `Rule` | `Order Conditions (order 4)` | `sum b_i c_i**3 = 1/4, sum b_i c_i a_ij c_j = 1/8, sum b_i a_ij c_j**2 = 1/12, sum b_i a_ij a_jk c_k = 1/24` |
| 972 | `b22833b4` | `Rule` | `Butcher Order Barriers` | `explicit RK of s stages attains order p <= s; order p = s only for s <= 4; order 5 needs 6 stages; order 6 needs 7; order 7 needs 9; order 8 needs 11 stages` |
| 973 | `7ce5ee05` | `Rule` | `Number of Order Conditions` | `orders 1..8 need 1, 2, 4, 8, 17, 37, 85, 200 conditions (rooted trees count)` |
| 974 | `eb338c26` | `Rule` | `Gauss-Legendre Collocation` | `s-stage Gauss collocation has order 2*s; A-stable, symplectic; R(z) = Pade (s, s) approximant of e**z` |
| 975 | `e42956b3` | `Rule` | `Radau IIA` | `s-stage order 2*s - 1; L-stable, stiffly accurate; R(z) = Pade (s-1, s) approximant of e**z` |
| 976 | `fae45919` | `Rule` | `Lobatto IIIA/IIIB/IIIC` | `order 2*s - 2; IIIC L-stable; IIIA/IIIB pair symplectic when combined` |
| 977 | `bc65c94c` | `Rule` | `Collocation Methods` | `implicit RK based on polynomial of degree s through nodes c_i; order >= s, = 2*s for Gauss nodes` |
| 978 | `3cd45477` | `Rule` | `Diagonally Implicit RK (SDIRK)` | `lower triangular A with constant diagonal gamma; one LU per step` |
| 979 | `ba8c1ec9` | `Rule` | `SDIRK2 (L-stable, order 2)` | `gamma = 1 - 1/sqrt(2); stiffly accurate` |
| 980 | `a0056037` | `Rule` | `Rosenbrock Methods` | `linearly implicit RK using the Jacobian, (I - gamma*h*J)k_i = h*f(...) + ...; no nonlinear solves; orders 2 to 6 in common use` |
| 981 | `6ae3cc7d` | `Rule` | `Embedded Pairs and Local Error Estimation` | `two methods of orders p, p - 1 share stages; err = norm(y_hat - y)` |
| 982 | `8637000b` | `Rule` | `Step Size Control` | `h_new = h*min(f_max, max(f_min, 0.9*(tol/err)**(1/(p+1)))), p order of the lower method (or p + 1 convention)` |
| 983 | `f009e8d6` | `Rule` | `Local vs Global Error` | `local truncation error O(h**(p+1)), global error O(h**p) for a stable convergent order-p method on a bounded interval` |
| 984 | `b2b02714` | `Rule` | `Convergence Theorem (Dahlquist)` | `consistency + zero-stability <=> convergence for linear multistep methods` |
| 985 | `f10057ad` | `Rule` | `Dahlquist First Barrier` | `zero-stable k-step linear multistep method has order at most k + 2 (k even), k + 1 (k odd), and at most k for explicit methods` |
| 986 | `ee4f0067` | `Rule` | `Dahlquist Second Barrier` | `A-stable linear multistep methods have order at most 2; the trapezoidal rule has the smallest error constant (-1/12)` |
| 987 | `5abcbdab` | `Rule` | `Adams-Bashforth 2` | `y_(n+1) = y_n + (h/2)*(3*f_n - f_(n-1)); order 2` |
| 988 | `59bcbc18` | `Rule` | `Adams-Bashforth 3` | `y_(n+1) = y_n + (h/12)*(23*f_n - 16*f_(n-1) + 5*f_(n-2)); order 3` |
| 989 | `60bcc71d` | `Rule` | `Adams-Bashforth 4` | `y_(n+1) = y_n + (h/24)*(55*f_n - 59*f_(n-1) + 37*f_(n-2) - 9*f_(n-3)); order 4` |
| 990 | `a726765d` | `Rule` | `Adams-Moulton 2 (Trapezoid)` | `y_(n+1) = y_n + (h/2)*(f_(n+1) + f_n); order 2` |
| 991 | `117ba9e5` | `Rule` | `Adams-Moulton 3` | `y_(n+1) = y_n + (h/12)*(5*f_(n+1) + 8*f_n - f_(n-1)); order 3` |
| 992 | `0a7b9ee0` | `Rule` | `Adams-Moulton 4` | `y_(n+1) = y_n + (h/24)*(9*f_(n+1) + 19*f_n - 5*f_(n-1) + f_(n-2)); order 4` |
| 993 | `6c459dd3` | `Rule` | `Predictor-Corrector (PECE)` | `predict by Adams-Bashforth, correct by Adams-Moulton; local error estimated by difference` |
| 994 | `f457a775` | `Rule` | `Backward Differentiation Formulas (BDF)` | `BDF1 = backward Euler; BDF2: y_(n+1) - (4/3)*y_n + (1/3)*y_(n-1) = (2/3)*h*f_(n+1); order k for BDFk, k = 1..6 zero-stable, k = 1, 2 A-stable` |
| 995 | `975755f4` | `Rule` | `BDF3` | `y_(n+1) - (18/11)*y_n + (9/11)*y_(n-1) - (2/11)*y_(n-2) = (6/11)*h*f_(n+1); order 3` |
| 996 | `96575461` | `Rule` | `BDF4` | `y_(n+1) - (48/25)*y_n + (36/25)*y_(n-1) - (16/25)*y_(n-2) + (3/25)*y_(n-3) = (12/25)*h*f_(n+1); order 4` |
| 997 | `00fd0eaf` | `Rule` | `Milne-Simpson Method` | `y_(n+1) = y_(n-1) + (h/3)*(f_(n+1) + 4*f_n + f_(n-1)); order 4 but weakly unstable` |
| 998 | `392820eb` | `Rule` | `Leapfrog (Midpoint Two-Step)` | `y_(n+1) = y_(n-1) + 2*h*f_n; order 2; weakly stable, parasitic root -1` |
| 999 | `29363cbf` | `Rule` | `Nystrom Methods` | `explicit multistep based on y_(n+1) = y_(n-1) + int f; Nystrom 2-step equals leapfrog` |
| 1000 | `ece01cd0` | `Rule` | `Stormer-Verlet (Leapfrog for q'' = F(q))` | `q_(n+1) = 2*q_n - q_(n-1) + h**2*F(q_n); order 2, symplectic, time-reversible` |
| 1001 | `4fccd14c` | `Rule` | `Velocity Verlet` | `v_(n+1/2) = v_n + (h/2)*a_n, q_(n+1) = q_n + h*v_(n+1/2), v_(n+1) = v_(n+1/2) + (h/2)*a_(n+1); order 2, symplectic` |
| 1002 | `8ac5baa9` | `Rule` | `Symplectic Euler` | `p_(n+1) = p_n - h*H_q(p_(n+1), q_n), q_(n+1) = q_n + h*H_p(p_(n+1), q_n); order 1, symplectic` |
| 1003 | `d131d5eb` | `Rule` | `Yoshida Fourth-Order Composition` | `Verlet steps with substeps w_1 = 1/(2 - 2**(1/3)), w_0 = -2**(1/3)/(2 - 2**(1/3)) (triple jump) gives order 4` |
| 1004 | `58b5a3b0` | `Rule` | `Backward Error Analysis` | `a symplectic method of order p is the exact flow of a modified Hamiltonian H~ = H + h**p*H_p + ... (truncated asymptotic series)` |
| 1005 | `dbc5372a` | `Rule` | `Symplectic Energy Error` | `for analytic H the energy error of an order-p symplectic integrator stays O(h**p) over times of order e**(c/h) (no secular drift)` |
| 1006 | `7867b97c` | `Rule` | `Stability Region` | `S = {z in C: abs(R(z)) <= 1}; A-stable if left half-plane in S; L-stable if also R(inf) = 0` |
| 1007 | `4173bb4e` | `Rule` | `Stiffness` | `ratio of largest to smallest decay rates large; explicit methods need h < c/abs(lambda_max); implicit A-stable methods allow h set by accuracy` |
| 1008 | `781b0c33` | `Rule` | `Test Equation` | `y' = lambda*y, Re(lambda) < 0; numerical solution y_n = R(h*lambda)**n*y_0` |
| 1009 | `a0a4487c` | `Rule` | `Explicit Euler Stability Limit` | `real lambda: h <= 2/abs(lambda); RK4: real interval (-2.785, 0]` |
| 1010 | `6c8cf97f` | `Rule` | `Stability Interval of Explicit RK` | `s-stage order-s methods (s = 1..4): real stability limits 2, 2, 2.51, 2.785` |
| 1011 | `0be9b3a2` | `Rule` | `Dormand-Prince 5(4) (DOPRI5)` | `7 stages with FSAL; order 5 solution with embedded order 4; used in ode45` |
| 1012 | `bdcf986a` | `Rule` | `Fehlberg RKF45` | `6 stages; order 4 solution with order 5 estimate (local extrapolation optional)` |
| 1013 | `bb5cc735` | `Rule` | `Cash-Karp 5(4)` | `6-stage embedded pair of orders 5 and 4` |
| 1014 | `4b7f8b77` | `Rule` | `Bogacki-Shampine 3(2)` | `4 stages with FSAL; used in ode23` |
| 1015 | `71f7f101` | `Rule` | `FSAL Property (First Same As Last)` | `last stage of step n equals first stage of step n+1, saving one evaluation` |
| 1016 | `01b5d93d` | `Rule` | `Dense Output` | `continuous extension u(t_n + theta*h) of order p* via polynomial in theta using stage values` |
| 1017 | `4e7c4932` | `Rule` | `Richardson Extrapolation` | `for method of order p, y = (2**p*y_(h/2) - y_h)/(2**p - 1) has order p + 1; extrapolation methods (Bulirsch-Stoer) give high order` |
| 1018 | `f627fd9c` | `Rule` | `Gragg-Bulirsch-Stoer` | `modified midpoint with smoothing and h**2-extrapolation; error has expansion in even powers of h` |
| 1019 | `fe736049` | `Rule` | `Exponential Euler` | `y_(n+1) = e**(h*A)*y_n + h*phi_1(h*A)*g(y_n) for y' = A*y + g(y); phi_1(z) = (e**z - 1)/z` |
| 1020 | `956f856d` | `Rule` | `Phi Functions` | `phi_0(z) = e**z, phi_(k+1)(z) = (phi_k(z) - 1/k!)/z; phi_k(z) = int_0^1 e**((1 - s)*z)*s**(k-1)/(k-1)! ds` |
| 1021 | `b1cae105` | `Rule` | `Exponential Time Differencing ETD-RK4 (Cox-Matthews)` | `fourth-order exponential Runge-Kutta for stiff semilinear problems (coefficients with phi_1, phi_2, phi_3)` |
| 1022 | `60b6e30a` | `Rule` | `Integrating Factor Methods` | `y = e**(t*A)*w removes stiff linear part; apply explicit RK to w` |
| 1023 | `5befc8df` | `Rule` | `IMEX Euler` | `y_(n+1) = y_n + h*f_E(y_n) + h*f_I(y_(n+1)); first order for split problem y' = f_E + f_I` |
| 1024 | `e7ddbf93` | `Rule` | `IMEX-BDF2` | `(3*y_(n+1) - 4*y_n + y_(n-1))/(2*h) = f_I(y_(n+1)) + 2*f_E(y_n) - f_E(y_(n-1)); second order` |
| 1025 | `52190220` | `Rule` | `IMEX Runge-Kutta ARS(2,2,2)` | `second-order additive scheme with implicit L-stable part (gamma = 1 - 1/sqrt(2))` |
| 1026 | `0f39c8ac` | `Rule` | `Lie-Trotter Splitting` | `y' = (A + B)y: e**(h*B)*e**(h*A) order 1; Strang: e**(h*A/2)*e**(h*B)*e**(h*A/2) order 2` |
| 1027 | `ae86da9b` | `Rule` | `Operator Splitting Error` | `Lie splitting local error (h**2/2)*[A,B]; Strang local error O(h**3)` |
| 1028 | `2b9f5815` | `Rule` | `Boundary Value Collocation` | `Gauss collocation or finite differences for two-point BVPs; error O(h**(2*s)) at mesh points for collocation` |
| 1029 | `8875fc0c` | `Rule` | `Shooting vs Collocation` | `collocation preferred for stiff/unstable BVPs` |
| 1030 | `955053b6` | `Rule` | `Lipschitz Stability of RK` | `global error bound E <= (C*h**p/L)*(e**(L*(T - t_0)) - 1)` |
| 1031 | `524f1045` | `Rule` | `Error Constant of Euler` | `local error (h**2/2)*y''(xi); global error ~ h*(e**(L*t) - 1)*M/(2*L)` |
| 1032 | `da6777c2` | `Rule` | `Order of Taylor Series Methods` | `Taylor method of order p uses derivatives y**(k) via automatic differentiation; local error O(h**(p+1))` |
| 1033 | `25d5c22c` | `Rule` | `Nordsieck Representation` | `store scaled derivatives (y, h*y', h**2*y''/2, ...) for variable-order variable-step multistep implementations` |
| 1034 | `252bc012` | `Rule` | `Zero-Stability Root Condition` | `roots of first characteristic polynomial rho(xi) inside or on unit circle, roots on circle simple` |
| 1035 | `8cd0099a` | `Rule` | `Consistency Conditions (LMM)` | `rho(1) = 0, rho'(1) = sigma(1)` |
| 1036 | `a2ddf745` | `Rule` | `Absolute Stability Boundary Locus` | `z(theta) = rho(e**(i*theta))/sigma(e**(i*theta)) traces the boundary of the stability region of a linear multistep method` |
| 1037 | `859e7583` | `Rule` | `Contractivity and B-Stability` | `monotone f (one-sided Lipschitz nu <= 0) => B-stable methods satisfy norm(y_(n+1) - z_(n+1)) <= norm(y_n - z_n); algebraic stability (b_i >= 0, M = B*A + A**T*B - b*b**T >= 0) implies B-stability` |
| 1038 | `6ac58e54` | `Rule` | `Stiff Order Reduction` | `for stiff problems the effective order (stage order) can fall below classical order; stage order of Gauss = s, Radau IIA = s` |
| 1039 | `41b420a1` | `Rule` | `Newton Iteration in Implicit Methods` | `solve (I - h*gamma*J) delta = -residual; simplified Newton reuses J and LU factorization` |


#### P12.C02 Numerical Method Table (Butcher Tableaus and Stability Functions)  (leaves 1040..1088, 49 leaves)

| ord | key | kind | expression | tableau / coefficients / order and stability |
|---:|:---|:---|:---|:---|
| | | | **Explicit Runge-Kutta Tableaus** | |
| 1040 | `2c9679db` | `Row` | `Forward Euler` | `c = (0); A = (0); b = (1); order 1, s = 1` |
| 1041 | `e5349b3d` | `Row` | `Explicit midpoint` | `c = (0, 1/2); a_21 = 1/2; b = (0, 1); order 2` |
| 1042 | `7af792a5` | `Row` | `Heun 2` | `c = (0, 1); a_21 = 1; b = (1/2, 1/2); order 2` |
| 1043 | `2e517fe0` | `Row` | `Ralston 2` | `c = (0, 2/3); a_21 = 2/3; b = (1/4, 3/4); order 2` |
| 1044 | `215746e5` | `Row` | `Kutta 3` | `c = (0, 1/2, 1); a_21 = 1/2, a_31 = -1, a_32 = 2; b = (1/6, 2/3, 1/6); order 3` |
| 1045 | `79f79112` | `Row` | `Heun 3` | `c = (0, 1/3, 2/3); a_21 = 1/3, a_32 = 2/3; b = (1/4, 0, 3/4); order 3` |
| 1046 | `ccedf7bb` | `Row` | `Classical RK4` | `c = (0, 1/2, 1/2, 1); a_21 = 1/2, a_32 = 1/2, a_43 = 1; b = (1/6, 1/3, 1/3, 1/6); order 4` |
| 1047 | `8a6236bc` | `Row` | `RK 3/8` | `c = (0, 1/3, 2/3, 1); b = (1/8, 3/8, 3/8, 1/8); order 4` |
| 1048 | `7ee3b5d1` | `Row` | `Dormand-Prince nodes` | `c = (0, 1/5, 3/10, 4/5, 8/9, 1, 1); order 5(4)` |
| 1049 | `146363f8` | `Row` | `Dormand-Prince b (order 5)` | `b = (35/384, 0, 500/1113, 125/192, -2187/6784, 11/84, 0)` |
| 1050 | `2ec4cdad` | `Row` | `Dormand-Prince b-hat (order 4)` | `b_hat = (5179/57600, 0, 7571/16695, 393/640, -92097/339200, 187/2100, 1/40)` |
| 1051 | `c50a555d` | `Row` | `Fehlberg 4(5) nodes` | `c = (0, 1/4, 3/8, 12/13, 1, 1/2)` |
| 1052 | `2f19b540` | `Row` | `Cash-Karp nodes` | `c = (0, 1/5, 3/10, 3/5, 1, 7/8)` |
| 1053 | `2772bfe5` | `Row` | `Bogacki-Shampine` | `c = (0, 1/2, 3/4, 1); b = (2/9, 1/3, 4/9, 0), b_hat = (7/24, 1/4, 1/3, 1/8); order 3(2)` |
| | | | **Implicit Runge-Kutta Tableaus** | |
| 1054 | `6455556d` | `Row` | `Backward Euler` | `c = (1); A = (1); b = (1); order 1` |
| 1055 | `e6293051` | `Row` | `Implicit midpoint (Gauss 1)` | `c = (1/2); A = (1/2); b = (1); order 2` |
| 1056 | `7b01cfe6` | `Row` | `Trapezoidal (Lobatto IIIA 2)` | `c = (0, 1); A = ((0, 0), (1/2, 1/2)); b = (1/2, 1/2); order 2` |
| 1057 | `7f99b4c7` | `Row` | `Gauss 2-stage` | `c = (1/2 - sqrt(3)/6, 1/2 + sqrt(3)/6); b = (1/2, 1/2); A = ((1/4, 1/4 - sqrt(3)/6), (1/4 + sqrt(3)/6, 1/4)); order 4` |
| 1058 | `c672b9b8` | `Row` | `Radau IA 1 / IIA 1` | `both equal backward Euler (order 1)` |
| 1059 | `c5abfa14` | `Row` | `Radau IIA 2-stage` | `c = (1/3, 1); A = ((5/12, -1/12), (3/4, 1/4)); b = (3/4, 1/4); order 3` |
| 1060 | `7f353218` | `Row` | `Lobatto IIIA 3-stage` | `c = (0, 1/2, 1); b = (1/6, 2/3, 1/6); order 4 (Simpson collocation)` |
| 1061 | `0c439f64` | `Row` | `SDIRK2 (gamma = 1 - 1/sqrt(2))` | `A = ((gamma, 0), (1 - gamma, gamma)); b = (1 - gamma, gamma); order 2, L-stable` |
| 1062 | `6f9b2ea3` | `Row` | `Alexander SDIRK3` | `gamma = 0.4358665215 (root of gamma**3 - 3*gamma**2 + 3*gamma/2 - 1/6 = 0); order 3, L-stable` |
| 1063 | `64f50111` | `Row` | `Crouzeix 2-stage DIRK` | `gamma = (3 + sqrt(3))/6; order 3, A-stable` |
| | | | **Stability Functions R(z)** | |
| 1064 | `2c9679db` | `Row` | `Forward Euler` | `R(z) = 1 + z; disk center -1 radius 1` |
| 1065 | `cbfd32bc` | `Row` | `RK2 (any explicit 2-stage order 2)` | `R(z) = 1 + z + z**2/2; real interval (-2, 0]` |
| 1066 | `edc7da83` | `Row` | `RK3 (any 3-stage order 3)` | `R(z) = 1 + z + z**2/2 + z**3/6; real interval (-2.5127, 0]` |
| 1067 | `a3e05bcc` | `Row` | `RK4 (4-stage order 4)` | `R(z) = 1 + z + z**2/2 + z**3/6 + z**4/24; real interval (-2.7853, 0], imaginary interval up to 2*sqrt(2)` |
| 1068 | `6455556d` | `Row` | `Backward Euler` | `R(z) = 1/(1 - z); stable outside disk center 1 radius 1; L-stable` |
| 1069 | `d7517c54` | `Row` | `Trapezoidal / Implicit midpoint` | `R(z) = (1 + z/2)/(1 - z/2); abs(R) = 1 on the imaginary axis; A-stable, R(inf) = -1` |
| 1070 | `11715ce4` | `Row` | `Pade (1,1), (0,1), (1,0)` | `trapezoidal, backward Euler, forward Euler` |
| 1071 | `1c1d74c1` | `Row` | `Pade (2,2) (Gauss 2-stage)` | `R(z) = (1 + z/2 + z**2/12)/(1 - z/2 + z**2/12); A-stable, order 4` |
| 1072 | `c5abfa14` | `Row` | `Radau IIA 2-stage` | `R(z) = (1 + z/3)/(1 - 2*z/3 + z**2/6); L-stable, order 3` |
| 1073 | `22982a5c` | `Row` | `SDIRK2` | `R(z) = (1 + (1 - 2*gamma)*z)/(1 - gamma*z)**2; L-stable for gamma = 1 - 1/sqrt(2)` |
| 1074 | `9690e64e` | `Row` | `BDF2 stability` | `characteristic roots of (3/2 - z)*xi**2 - 2*xi + 1/2 = 0; A-stable` |
| 1075 | `fa07e892` | `Row` | `Adams-Bashforth 2 stability` | `real interval (-1, 0); not A-stable` |
| 1076 | `28e26d08` | `Row` | `Adams-Moulton 3 stability` | `real interval (-6, 0)` |
| 1077 | `b9bb880e` | `Row` | `Midpoint multistep (leapfrog) stability` | `stable only for purely imaginary z with abs(z) < 1` |
| 1078 | `ca2496c7` | `Row` | `Verlet on harmonic oscillator` | `stable iff h*w < 2; exact phase error (h*w)**2/24 per unit` |
| 1079 | `8e69dedb` | `Row` | `Exponential stability of Euler on y' = lambda*y` | `y_n -> 0 iff abs(1 + h*lambda) < 1` |
| | | | **Truncation Errors and Constants** | |
| 1080 | `18535612` | `Row` | `Euler` | `local error (h**2/2)*y''` |
| 1081 | `dff7f5fb` | `Row` | `Trapezoid` | `local error -(h**3/12)*y'''` |
| 1082 | `9ec046da` | `Row` | `Implicit midpoint` | `local error (h**3/24)*y'''` |
| 1083 | `e7f1c7aa` | `Row` | `RK4` | `local error O(h**5); global O(h**4); y_h(T) = y(T) + h**4*e_4(T) + ... (asymptotic expansion)` |
| 1084 | `5abcbdab` | `Row` | `Adams-Bashforth 2` | `error constant 5/12` |
| 1085 | `107ba852` | `Row` | `Adams-Moulton 2` | `error constant -1/12` |
| 1086 | `98575787` | `Row` | `BDF2` | `error constant -2/9` |
| 1087 | `c802cd6a` | `Row` | `Simpson's rule (Milne)` | `error constant -1/90` |
| 1088 | `a0631d81` | `Row` | `Gear/BDF coefficients table` | `order k: alpha_0 = 1, beta_0 = (sum_(j=1..k) 1/j)**(-1)` |


### Part P13 — ODES IN MACHINE LEARNING, CONTROL AND ENGINEERING  (leaves 1089..1148)


#### P13.C01 ML and Control Rules  (leaves 1089..1148, 60 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1089 | `db10d808` | `Rule` | `Neural ODE` | `dh/dt = f_theta(h(t), t), h(0) = x; output h(T); depth becomes continuous time; ResNet h_(k+1) = h_k + f(h_k) is forward Euler` |
| 1090 | `d48d587e` | `Rule` | `Adjoint Sensitivity Method` | `a(t) = dL/dh(t) solves da/dt = -a**T*df/dh with a(T) = dL/dh(T); dL/dtheta = -int_T^0 a**T*df/dtheta dt; memory O(1) in depth` |
| 1091 | `22606b79` | `Rule` | `Adjoint of Parameters` | `augmented state (h, a, dL/dtheta) integrated backward in time with a single ODE solve` |
| 1092 | `66419ff6` | `Rule` | `Continuous Normalizing Flow` | `dz/dt = f(z, t); log p(z(T)) = log p(z(0)) - int_0^T tr(df/dz) dt (instantaneous change of variables)` |
| 1093 | `6a2ed3d7` | `Rule` | `Hutchinson Trace Estimator for FFJORD` | `tr(A) = E[eps**T*A*eps], E[eps] = 0, Cov(eps) = I, gives unbiased divergence estimates` |
| 1094 | `2df291aa` | `Rule` | `Flow Matching` | `train v_theta(x, t) to match conditional vector field u_t(x \| x_1); ODE dx/dt = v_theta transports noise to data; linear path x_t = (1 - t)*x_0 + t*x_1 has u = x_1 - x_0` |
| 1095 | `e2c98fe2` | `Rule` | `Rectified Flow` | `dz/dt = v(z, t) with v minimizing E abs((x_1 - x_0) - v(x_t, t))**2; straight-line couplings reduce transport cost` |
| 1096 | `c181159e` | `Rule` | `Probability Flow ODE (Diffusion Models)` | `for dx = f dt + g dW the deterministic dx/dt = f - (1/2)*g**2*grad log p_t(x) has the same marginals p_t` |
| 1097 | `4b6bbb30` | `Rule` | `Score-Based SDE and Reverse SDE` | `reverse-time dx = (f - g**2*grad log p_t) dt + g d W_bar` |
| 1098 | `baaa6d62` | `Rule` | `DDIM Sampling` | `deterministic update x_(t-1) = sqrt(a_(t-1))*(x_t - sqrt(1 - a_t)*eps_theta)/sqrt(a_t) + sqrt(1 - a_(t-1))*eps_theta is Euler discretization of the probability-flow ODE` |
| 1099 | `75bb98b5` | `Rule` | `Gradient Flow` | `x' = -grad f(x); f decreases: d f/dt = -abs(grad f)**2; gradient descent is forward Euler with step size h` |
| 1100 | `83de699e` | `Rule` | `Gradient Flow Convergence` | `f mu-strongly convex => abs(x(t) - x_*) <= e**(-mu*t)*abs(x(0) - x_*); Polyak-Lojasiewicz f - f_* <= abs(grad f)**2/(2*mu) => f(x(t)) - f_* <= e**(-2*mu*t)*(f(x_0) - f_*)` |
| 1101 | `5d3f0d78` | `Rule` | `Gradient Descent Stability` | `x_(k+1) = x_k - h*grad f(x_k) stable on quadratic with curvature L iff h < 2/L; optimal h = 2/(L + mu)` |
| 1102 | `82ad385e` | `Rule` | `Heavy-Ball Momentum ODE` | `x'' + gamma*x' + grad f(x) = 0 (Polyak); critical damping gives accelerated rates for quadratics` |
| 1103 | `60e943a0` | `Rule` | `Nesterov ODE (Su-Boyd-Candes)` | `x'' + (3/t)*x' + grad f(x) = 0 yields f(x(t)) - f_* <= 2*abs(x_0 - x_*)**2/t**2 for convex f` |
| 1104 | `b36701c8` | `Rule` | `Mirror Descent Flow` | `d/dt grad psi(x) = -grad f(x); natural gradient flow x' = -G(x)**(-1)*grad f(x)` |
| 1105 | `055ee171` | `Rule` | `Wasserstein Gradient Flow` | `rho_t = div(rho*grad(delta F/delta rho)); heat equation is the Wasserstein gradient flow of entropy (JKO scheme)` |
| 1106 | `3a9d7c51` | `Rule` | `Stochastic Gradient Flow (SDE limit of SGD)` | `dx = -grad f dt + sqrt(h)*Sigma**(1/2) dW, h learning rate, Sigma gradient-noise covariance` |
| 1107 | `f1f9e4ec` | `Rule` | `Gradient Flow of Deep Linear Networks` | `conserved quantity W_(i+1)**T*W_(i+1) - W_i*W_i**T constant along gradient flow` |
| 1108 | `638f5270` | `Rule` | `Neural Tangent Kernel Dynamics` | `f' = -eta*K*(f - y) for wide networks; linear ODE with convergence along eigenvectors of K at rates eta*lambda_i` |
| 1109 | `6421df9c` | `Rule` | `State-Space Model (continuous)` | `x' = A*x + B*u, y = C*x + D*u; solution x(t) = e**(A*t)*x_0 + int_0^t e**(A*(t - s))*B*u(s) ds` |
| 1110 | `405430b6` | `Rule` | `S4/S5 Discretization (zero-order hold)` | `A_bar = e**(Delta*A), B_bar = A**(-1)*(e**(Delta*A) - I)*B; x_(k+1) = A_bar*x_k + B_bar*u_k` |
| 1111 | `a809479f` | `Rule` | `Bilinear (Tustin) Discretization` | `A_bar = (I - Delta*A/2)**(-1)*(I + Delta*A/2), B_bar = (I - Delta*A/2)**(-1)*Delta*B (used in S4)` |
| 1112 | `dc68e3f0` | `Rule` | `Mamba Selective SSM` | `parameters Delta, B, C depend on input; discretized with ZOH; recurrence parallelizable by associative scan` |
| 1113 | `ae2ed4a6` | `Rule` | `HiPPO-LegS Matrix` | `x'(t) = -(1/t)*A*x + (1/t)*B*u with A_nk = sqrt(2*n + 1)*sqrt(2*k + 1) (n > k), n + 1 (n = k), 0 (n < k); optimal online polynomial (Legendre) projection of the input history` |
| 1114 | `1343f231` | `Rule` | `Convolution View of LTI SSM` | `y = K * u with kernel K_k = C*A_bar**k*B_bar` |
| 1115 | `569fea5f` | `Rule` | `Liquid Time-Constant Network` | `x' = -(1/tau + f(x, u))*x + f(x, u)*A; time constant depends on input` |
| 1116 | `37617aac` | `Rule` | `Neural CDE` | `dz = f_theta(z) dX_t driven by a control path X; continuous-time RNN limit` |
| 1117 | `bc71df12` | `Rule` | `Universal ODE / SINDy` | `x' = Theta(x)*Xi with sparse regression over a library of functions identifies governing ODEs from data` |
| 1118 | `86e01b6d` | `Rule` | `Koopman Operator View` | `nonlinear ODE x' = F(x) acts on observables g by linear operator d/dt g = L g = F . grad g; DMD approximates its spectrum` |
| 1119 | `b8a82066` | `Rule` | `Hamiltonian / Symplectic Networks` | `learned H_theta with q' = dH/dp, p' = -dH/dq conserves H_theta exactly under the flow` |
| 1120 | `e60969f6` | `Rule` | `Lipschitz Constraint for Neural ODE Invertibility` | `f Lipschitz in h => flow map is a homeomorphism; contractive residual blocks (Lip < 1) invertible by fixed-point iteration` |
| 1121 | `518649e6` | `Rule` | `Linear Time-Invariant System Solution` | `x' = A*x + B*u, x(0) = x_0 => y(t) = C*e**(A*t)*x_0 + int_0^t C*e**(A*(t - s))*B*u(s) ds + D*u(t)` |
| 1122 | `59bd8cfa` | `Rule` | `Transfer Function` | `G(s) = C*(s*I - A)**(-1)*B + D; poles are eigenvalues of A (for minimal realizations)` |
| 1123 | `34e8caed` | `Rule` | `Controllability Matrix` | `C_ctrl = [B, A*B, ..., A**(n-1)*B]; (A, B) controllable iff rank C_ctrl = n (Kalman)` |
| 1124 | `cfd2b223` | `Rule` | `Observability Matrix` | `O = [C; C*A; ...; C*A**(n-1)]; (A, C) observable iff rank O = n` |
| 1125 | `2f7d478d` | `Rule` | `PBH Test` | `(A, B) controllable iff rank [lambda*I - A, B] = n for every eigenvalue lambda of A` |
| 1126 | `ab31371d` | `Rule` | `Controllability Gramian` | `W_c(T) = int_0^T e**(A*t)*B*B**T*e**(A**T*t) dt; invertible iff controllable; minimum-energy control u(t) = B**T*e**(A**T*(T - t))*W_c(T)**(-1)*(x_1 - e**(A*T)*x_0)` |
| 1127 | `3f5d02d8` | `Rule` | `Lyapunov Equation for Gramians` | `A*W_c + W_c*A**T + B*B**T = 0 (A Hurwitz); A**T*W_o + W_o*A + C**T*C = 0` |
| 1128 | `4e43460d` | `Rule` | `Pole Placement (Ackermann)` | `u = -K*x with K = [0, ..., 0, 1]*C_ctrl**(-1)*p(A), p desired characteristic polynomial (single input)` |
| 1129 | `2cacb256` | `Rule` | `Luenberger Observer` | `xhat' = A*xhat + B*u + L*(y - C*xhat); error e' = (A - L*C)*e; separation principle for K and L` |
| 1130 | `1fb273f0` | `Rule` | `Algebraic Riccati Equation (LQR)` | `A**T*P + P*A - P*B*R**(-1)*B**T*P + Q = 0; optimal u = -R**(-1)*B**T*P*x; cost x_0**T*P*x_0` |
| 1131 | `90f7a86b` | `Rule` | `Kalman-Bucy Filter` | `P' = A*P + P*A**T - P*C**T*V**(-1)*C*P + W; gain K = P*C**T*V**(-1)` |
| 1132 | `46fa0dbc` | `Rule` | `Hamilton-Jacobi-Bellman for Control` | `-V_t = min_u [l(x, u) + grad V . f(x, u)]; LQR has V = x**T*P(t)*x` |
| 1133 | `1f100312` | `Rule` | `Pontryagin Maximum Principle` | `optimal (x, p): x' = dH/dp, p' = -dH/dx, u* maximizes/minimizes H(x, p, u); H constant for autonomous problems` |
| 1134 | `a149527d` | `Rule` | `Bang-Bang Control` | `time-optimal linear system with bounded control \|u\| <= 1 has switching function p**T*B changing sign at most n - 1 times (real eigenvalues)` |
| 1135 | `abf5d92b` | `Rule` | `Double Integrator Time-Optimal` | `x'' = u, abs(u) <= 1: switching curve x_1 = -x_2*abs(x_2)/2` |
| 1136 | `ecb5ba82` | `Rule` | `Bode/Nyquist Stability` | `closed loop stable iff the Nyquist plot of L(s) encircles -1 counterclockwise as many times as L has right-half-plane poles` |
| 1137 | `3ee4e2f6` | `Rule` | `Routh-Hurwitz Array` | `number of sign changes in the first column equals the number of right-half-plane roots` |
| 1138 | `6911458f` | `Rule` | `Stability Margins` | `gain margin 1/abs(L(i*w_pc)), phase margin pi + arg L(i*w_gc)` |
| 1139 | `34825d3a` | `Rule` | `PID Controller` | `u = K_p*e + K_i*int e dt + K_d*e'; Ziegler-Nichols tuning from ultimate gain K_u and period P_u: K_p = 0.6*K_u, T_i = P_u/2, T_d = P_u/8` |
| 1140 | `01ea347b` | `Rule` | `Second-Order System Specs` | `overshoot M_p = e**(-pi*zeta/sqrt(1 - zeta**2)); settling time 4/(zeta*w_n) (2%); rise time ~ 1.8/w_n` |
| 1141 | `45c50d2c` | `Rule` | `Lyapunov Stability in Control` | `V = x**T*P*x with A**T*P + P*A < 0; Lur'e systems: circle and Popov criteria for sector nonlinearities` |
| 1142 | `7c4571c3` | `Rule` | `Describing Function` | `for N(a) memoryless nonlinearity, limit cycle predicted when 1 + N(a)*G(i*w) = 0` |
| 1143 | `2cd8227a` | `Rule` | `Input-Output Stability` | `small-gain theorem: feedback of systems with gains g_1*g_2 < 1 is stable` |
| 1144 | `05e13491` | `Rule` | `Passivity` | `V' <= u**T*y; passive systems in negative feedback are stable (Kalman-Yakubovich-Popov lemma for linear case)` |
| 1145 | `760381f8` | `Rule` | `Model Predictive Control` | `solve finite-horizon optimal control from the current state at each sampling time (receding horizon)` |
| 1146 | `6356d3cc` | `Rule` | `Heat Conduction Lumped Capacitance` | `C*T' = -hA*(T - T_inf) => T = T_inf + (T_0 - T_inf)*e**(-t*hA/C), Biot number Bi < 0.1 validity` |
| 1147 | `71a9486e` | `Rule` | `Mass-Spring-Damper Transfer Function` | `G(s) = 1/(m*s**2 + c*s + k); DC gain 1/k` |
| 1148 | `e8e1c149` | `Rule` | `Kalman Filter Discrete Riccati` | `P_(k\|k-1) = F*P_(k-1\|k-1)*F**T + Q; K = P*H**T*(H*P*H**T + R)**(-1)` |


# 17. REGENERATION
Rebuild `.vode` from `ode.md` whenever the embedded SHA-256 (§16.3) changes.
