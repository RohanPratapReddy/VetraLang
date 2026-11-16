# ODE TREE CONTAINER — `ODETree` (`$std::tree::ode`) : A FROZEN, ASYNC-ACCESSIBLE ORDINARY DIFFERENTIAL EQUATION & SOLUTION TREE OVER `ode.md`

- **NOTE**: New **sub-namespace member** `$std::tree::ode` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc/calculus/differential-equations` tree suite.
- **NOTE**: Its leaves are **exactly the 1406 entries** of [`ode.md`](./ode.md) (585 table rows + 821 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given an ordinary differential equation (1st-order, linear n-th order, Frobenius/special-function, system, nonlinear/chaotic, WKBJ, SDE, or fractional), what are its general, particular, and singular solutions, and which existence/stability theorem governs it?"*

```mermaid
flowchart LR
    CAT["ode.md<br/>(1406 entries)"] --> BLD["ODETreeBuilder"] --> VODE[".vode (mmap, CRC32C)"] --> TREE["ODETree"] --> EMIT["ODESolver / FrobeniusEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **13 Parts**, **46 Chapters**, **73 Groups**, **1406 Leaves** (821 rules + 585 rows), **133 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **23458 B (~22.9 KiB)**; Cold (Tier 4) = 16N: 22496 B.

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
| **P13** | **ODES IN MACHINE LEARNING, CONTROL AND ENGINEERING** | 1089 | 1406 | 317 |
| P13.C01 | ML and Control Rules | 1089 | 1150 | 61 |
| P13.C02 | Problem classification and solver selection | 1150 | 1165 | 15 |
| P13.C03 | Explicit Runge-Kutta embedded pairs | 1165 | 1182 | 17 |
| P13.C04 | Stiff solvers and linearly implicit methods | 1182 | 1201 | 19 |
| P13.C05 | Exponential integrators for stiff semilinear problems | 1201 | 1208 | 7 |
| P13.C06 | Multirate, multistep and Adams methods | 1208 | 1215 | 7 |
| P13.C07 | Geometric, symplectic and energy-preserving integrators | 1215 | 1231 | 16 |
| P13.C08 | Boundary value problems and continuation | 1231 | 1249 | 18 |
| P13.C09 | Delay and neutral differential equations | 1249 | 1256 | 7 |
| P13.C10 | Differential-algebraic equations | 1256 | 1264 | 8 |
| P13.C11 | Stochastic differential equations | 1264 | 1274 | 10 |
| P13.C12 | Taylor-series, Lie-series and automatic differentiation methods | 1274 | 1285 | 11 |
| P13.C13 | Parallel-in-time and iterative methods | 1285 | 1295 | 10 |
| P13.C14 | Validated and rigorous integration | 1295 | 1301 | 6 |
| P13.C15 | Asymptotic and perturbation methods | 1301 | 1308 | 7 |
| P13.C16 | Normal forms, resummation and power-series numerics | 1308 | 1322 | 14 |
| P13.C17 | Linear algebra, Floquet and invariant objects | 1322 | 1330 | 8 |
| P13.C18 | Error estimation, tolerance proportionality and verification | 1330 | 1340 | 10 |
| P13.C19 | Event detection, dense output and discontinuity handling | 1340 | 1346 | 6 |
| P13.C20 | Method of lines, fractional and special problem classes | 1346 | 1358 | 12 |
| P13.C21 | Reference problem and selection checks (diagnostics catalog) | 1358 | 1374 | 16 |
| P13.C22 | Additional high-performance variants and implementation details | 1374 | 1406 | 32 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `ode.md`, 1587 lines, SHA-256 `442f5608471384e6dd349c93633c0feef267782ec45d8cf3da156c825bacfea8` |
| Table rows parsed | 585 |
| Rule lines parsed | 821 |
| **Leaves emitted below** | **1406** |
| Source pipe-lines accounted for | 644 = 585 rows + 821 rule rows + 11 header rows + 11 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1406 of 1406 |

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


### Part P13 — ODES IN MACHINE LEARNING, CONTROL AND ENGINEERING  (leaves 1089..1405)


#### P13.C01 ML and Control Rules  (leaves 1089..1149, 61 leaves)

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
| 1149 | `da2787ef` | `Rule` | `==== FALLBACK AND APPROXIMATION METHODS` | `ODE ====` |


#### P13.C02 Problem classification and solver selection  (leaves 1150..1164, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1150 | `28f6625d` | `Rule` | `Solver selection by stiffness ratio` | `estimate S = max\|Re lambda\|/min\|Re lambda\| over the spectrum of the Jacobian (power or Arnoldi iteration on J, or the Gershgorin bound); an explicit method is step-limited by h*rho(J) <= about 3.3 (real-axis limit of RK4 is 2.785, of DP5 about 3.3), so if h_accuracy*rho(J) > 3 for the requested tolerance the problem is stiff for that tolerance and an implicit method is cheaper; the test is tolerance dependent, not intrinsic.` |
| 1151 | `15b66dfb` | `Rule` | `Stiffness detection by step-size rejection pattern` | `for an explicit embedded pair, a step size pinned at h about 3.3/rho(J) with error estimate far below tolerance and an oscillating accept-reject sequence is the signature of stability-limited stepping; the cheap diagnostic is the ratio h_used/h_accuracy-predicted (below 0.1 means switch to a stiff solver); DP45 stiffness detection (Shampine) uses h*\|k7-k6\|/\|y5-y4\| as a dominant-eigenvalue estimate against the stability boundary.` |
| 1152 | `8793cf9b` | `Rule` | `Automatic stiffness switching (LSODA, Petzold)` | `Adams-Moulton PECE up to order 12 while non-stiff, BDF up to order 5 when the estimated step ratio shows stability limiting; switching test compares the step sizes the two families would take under the same tolerance; cost of a wrong choice is a factor 10 to 1000 in function evaluations.` |
| 1153 | `91c2327c` | `Rule` | `Solver selection by oscillation` | `highly oscillatory nonstiff y'' = -w**2 y + g with w*h > 1 is not stiff in the damping sense; explicit RK needs about 10 steps per period at 1e-6 (order 5), a Gautschi or Filon-type exponential method allows w*h of order 1 independent of w, and multiple scales or averaging replaces the integration if the amplitude equations are slow.` |
| 1154 | `1bb11eaa` | `Rule` | `Solver selection by conservation structure: Hamiltonian, reversible or constrained flow with long horizon T >> 1/h` | `symplectic or symmetric composition; energy drift of a nonsymplectic order-p method grows linearly in t while a symplectic one is bounded O(h**p) over times exp(c/h) for analytic H; short horizon with tight tolerance -> a high-order Taylor or RK method wins despite drift.` |
| 1155 | `7bf57d1b` | `Rule` | `Solver selection by dimension` | `n <= 10 dense Jacobian and direct LU (cost n**3/3 per factorization, reused for several steps); n up to 1e4 sparse direct LU with coloured finite-difference Jacobian (n_colors extra f-evaluations); n >= 1e5 matrix-free Newton-Krylov (GMRES) with an approximate-factorization or block preconditioner, or an exponential/IMEX method that avoids implicit solves; time-parallel methods only when n is small and the number of steps large.` |
| 1156 | `a89bd1d6` | `Rule` | `Solver selection by accuracy target: tol 1e-3..1e-5` | `order 3 to 5 embedded RK (BS23, DP5) or ROS34PW for stiff; tol 1e-6..1e-10 -> order 7 to 9 (Verner 7/8/9, Tsitouras-style 9(8)) or variable-order BDF/Adams to order 12; tol below 1e-12 -> Taylor method with order 20 to 40 or extrapolation with 8 to 16 columns, or multiprecision; work per digit grows slowly with order, so the cost-optimal order scales roughly as log(1/tol).` |
| 1157 | `ce7d1181` | `Rule` | `Solver selection by dense-output demand` | `if many output times or events are required use a pair with a continuous extension of the same order as the method (DP5 with 4th order Hermite-type interpolant, Verner pairs with order 6 and 8 interpolants); using cubic Hermite on a 5th order method caps the interpolation error at O(h**4) and spoils event location accuracy.` |
| 1158 | `10635eb9` | `Rule` | `Solver selection by discontinuity` | `a discontinuity in f (switching, friction, impacts) at an unknown time destroys the order of any method that steps across it (local error O(h) at the step containing it); use event location and restart, or a switching-detection method (Stewart, Mannshardt) on a smoothed indicator; do not shrink tolerance to compensate.` |
| 1159 | `d5107396` | `Rule` | `Solver selection by delay or memory` | `constant or state-dependent delays require dense output history and discontinuity tracking; integro-differential and fractional memory require quadrature rules for the convolution (Lubich convolution quadrature, order p from a BDF generating function) and cost O(N**2) unless fast (Fourier, sum-of-exponentials) evaluation reduces it to O(N log N) or O(N log**2 N).` |
| 1160 | `9bc48c63` | `Rule` | `Solver selection by DAE index: index 1 (semi-explicit with regular algebraic Jacobian)` | `BDF, Radau, ROS with mass matrix; index 2 -> Radau IIA, projection methods or index reduction; index 3 (mechanical constraints) -> GGL stabilization, Baumgarte not recommended, or reduce to index 1 by Pantelides plus dummy derivatives; the index sets the local error scaling: BDF variable-step on index 3 loses all accuracy in the algebraic variables unless error control is restricted to the differential components.` |
| 1161 | `77aa9f39` | `Rule` | `Solver selection by noise` | `stochastic differential equations need strong order (pathwise) versus weak order (moments) decision; Euler-Maruyama has strong 0.5 and weak 1, Milstein strong 1 with a commutativity condition for systems; adaptive step choice must be driven by a bounded-increment Brownian bridge to avoid bias.` |
| 1162 | `8b18ec11` | `Rule` | `Solver selection by parameter sweep or ensemble: thousands of small independent problems` | `batched (GPU) fixed-step or per-trajectory adaptive kernels with lock-step masking; the divergence penalty of per-trajectory adaptivity on SIMD hardware is the ratio of max to mean step count.` |
| 1163 | `b049efa5` | `Rule` | `Complexity decision table for linear problems y' = A y: dense A small` | `scaling-and-squaring Pade matrix exponential; large sparse -> Krylov action expm(tA)v with m=20 to 60 (error about exp(-m**2/(5 rho t)) for rho t >> m); constant-coefficient with many time points -> eigendecomposition or Chebyshev polynomial of A.` |
| 1164 | `acd4d7bf` | `Rule` | `Failure signature table for ODE solvers: solution drifting along a constraint manifold` | `use projection or symplectic; step size collapse to machine precision -> finite-time blow-up, singularity or a non-Lipschitz right-hand side (y' = y**(1/3)); error estimator always far below tolerance with huge steps -> underresolved fast mode skipped by an implicit method (L-stability damps it, which is correct only if the mode is truly transient); different solvers disagree beyond tolerance -> chaos or an ill-posed IVP; check by repeating with tolerance divided by 100.` |


#### P13.C03 Explicit Runge-Kutta embedded pairs  (leaves 1165..1181, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1165 | `ef3d6534` | `Rule` | `Dormand-Prince DP5(4) (RKDP)` | `7 stages, 6 effective with FSAL, local order 5 propagated solution (local extrapolation) and 4th order embedded; the coefficients c = (0,1/5,3/10,4/5,8/9,1,1), last row b5 = (35/384,0,500/1113,125/192,-2187/6784,11/84,0) and embedded b4 = (5179/57600,0,7571/16695,393/640,-92097/339200,187/2100,1/40); minimizes the 6th order error constants (principal error norm about 1e-3 smaller than Fehlberg 4(5)); measured empirical order 5.9 for the 5th order local-extrapolated global error on y' = -y + sin t with a step sequence, consistent with order 5 when the error constant is small (a cancellation can make the measured order read high); stability real-axis interval about [-3.3, 0].` |
| 1166 | `d0fcc9f4` | `Rule` | `Cash-Karp 5(4) (fallback)` | `6 stages without FSAL, embedded 4th order with the property that the 5th order formula has small error constants; chosen when the error estimate must stay valid for stiff-ish components, since the lower order estimate has a larger stability interval; costs 6 stages per step versus 6 effective for DP5, so DP5 is usually preferred.` |
| 1167 | `b8eee250` | `Rule` | `Bogacki-Shampine BS3(2)` | `4 stages with FSAL (3 effective), order 3 with embedded order 2, error constants small enough for tolerances 1e-2 to 1e-4; the default non-stiff low-order pair in ode23; cost 3 f-evaluations per step; use when f is cheap and accuracy modest or when the solution is only moderately smooth.` |
| 1168 | `cdd8b715` | `Rule` | `Fehlberg RKF45 and RKF78` | `the first embedded pairs; local error control on the lower order formula while advancing with it (no local extrapolation in the original), which makes the global error behave like order 4 rather than 5; RKF7(8) coefficient tables are 13 stages with a large error constant; superseded by DP and Verner pairs, listed to diagnose legacy results.` |
| 1169 | `e801e6e5` | `Rule` | `Verner efficient pairs 6(5), 7(6), 8(7), 9(8)` | `stage counts 9, 10 (or 10 with FSAL variants), 13 (12 effective) and 16 (plus dense output extension 21); designed with minimal principal error norms and robust variants with larger stability regions; use for tolerances 1e-8 to 1e-14 where DP5 needs too many steps; dense output of the same order costs extra stages (for order 8 about 5 additional evaluations per output interval).` |
| 1170 | `01386024` | `Rule` | `Tsitouras 5(4) (2011)` | `7 stages with FSAL, coefficients optimized by numerical search rather than derived; about 10 to 20 percent fewer function evaluations than DP5 at tolerances 1e-6 to 1e-8 across test suites; free 4th order interpolant; the default in DifferentialEquations.jl Tsit5; failure case: its stability region is somewhat smaller than DP5 in the imaginary direction, so near-undamped oscillators need a smaller tolerance for the same phase fidelity.` |
| 1171 | `7ac5cf7d` | `Rule` | `Tsitouras-Papakostas and Papakostas-Tsitouras high order pairs` | `9(8) and 8(7) optimized with 16 stages (RK9 variants); minimal error coefficients; compared against Verner 9(8) on the Hull-Enright-Fellen-Sedgwick problems the difference is within 20 percent in total evaluations.` |
| 1172 | `546c3c57` | `Rule` | `Feagin RK10, RK12, RK14` | `explicit methods of orders 10, 12 and 14 with 17, 25 and 35 stages and embedded error estimators of order 8, 10 and 12; used for tolerances 1e-14 to 1e-30 in long-term celestial mechanics with extended precision; the stage counts rise faster than order so cost per unit of log accuracy is only competitive above about 1e-15; failure case: roundoff accumulation of the many stages in double precision makes order 12 pointless above 1e-13.` |
| 1173 | `806d4e78` | `Rule` | `Runge-Kutta-Nystrom for y'' = f(t,y)` | `RKN pairs of order 4(3) to 12(10) (Dormand-El-Mikkawy-Prince, Brankin-Gladwell-Dormand-Houwen-Prince) use fewer function evaluations than first order system RK for the same order (about half the stages beyond order 5); cost per step is the stage count with no velocity right-hand-side evaluation; use for orbital mechanics and N-body without velocity-dependent forces; failure case: velocity dependent forces need generalized RKN which is not fully specialized.` |
| 1174 | `c1dd99a7` | `Rule` | `Butcher order conditions and counts` | `number of rooted trees up to order p gives the order conditions: 1, 2, 4, 8, 17, 37, 85, 200, 486, 1205 for p = 1..10; an s-stage explicit method reaches order p <= s for p <= 4, and the minimum stages for orders 5 to 10 are 6, 7, 9, 11, 17 (order 8 requires 11, order 10 at least 17); beyond order 4 order p needs more than p stages, which is the structural reason low-order methods win at moderate tolerance.` |
| 1175 | `e8fba502` | `Rule` | `Local extrapolation versus lower-order propagation` | `propagating the higher order solution (extrapolation mode) gives global error about the same order as the high formula though the estimate controls the lower; error per step (EPS) controls local error, error per unit step (EPUS) scales by 1/h and gives global error proportional to tolerance for decreasing tolerance, which matches users' expectation of tolerance proportionality; choose EPUS for problems where global error is the target and EPS for long-time integration where steps naturally become huge.` |
| 1176 | `736bc2d0` | `Rule` | `Step-size control by proportional-integral (PI) and PID controllers (Gustafsson, Soderlind)` | `h_new = h*(tol/err_n)**(a/p) * (tol/err_(n-1))**(b/p) with a about 0.7, b about -0.4 for a method of order p; reduces step-size oscillation and rejection rate compared with the elementary controller h*(tol/err)**(1/(p+1)); measured on a stiff Van der Pol, the number of rejected steps falls by 30 to 60 percent; H211b digital filter controller gives smoother steps with parameter b = 4.` |
| 1177 | `71eefb5a` | `Rule` | `Safety factor and step ratio limits` | `standard values h_new = h*min(facmax, max(facmin, 0.9*(tol/err)**(1/(p+1)))) with facmin 0.2 and facmax 5 (10 after rejection forbidden); after a rejected step set facmax = 1; for implicit methods keep h constant if the ratio is within [1, 1.2] to avoid refactoring the iteration matrix.` |
| 1178 | `c386e94d` | `Rule` | `Initial step selection (Hairer-Norsett-Wanner)` | `d0 = \|\|y0\|\|, d1 = \|\|f(t0,y0)\|\|, h0 = 0.01*d0/d1, take one explicit Euler step, estimate d2 = \|\|f(t0+h0, y1) - f(t0,y0)\|\|/h0, then h1 = (0.01/max(d1,d2))**(1/(p+1)) and h = min(100*h0, h1); costs 2 f-evaluations and avoids a catastrophic first step on stiff or fast-start problems.` |
| 1179 | `0a0f96fd` | `Rule` | `Error norm for mixed scale systems` | `weighted RMS norm sqrt((1/n) sum (e_i/(atol_i + rtol*max(\|y_i\|,\|ynew_i\|)))**2) rather than max norm; the RMS version makes the step independent of dimension n for homogeneous errors, the max norm is safer for sparse localized errors; use atol_i per component for variables crossing zero (a scalar atol of 1e-6 on a concentration of 1e-12 produces garbage).` |
| 1180 | `247abdfa` | `Rule` | `Dense output for explicit RK (continuous extension)` | `Hermite-type interpolant built from stage values with free parameters; a continuous extension of order q <= p-1 costs zero extra stages (DP5 has 4th order from existing stages) while uniform order p needs extra stages (Owren-Zennaro: order 5 interpolants need 2 extra stages); a dense output of lower order than the method breaks event location accuracy and DDE solutions (which use history values).` |
| 1181 | `fa79322d` | `Rule` | `Event location and root finding in dense output` | `monitor g(t,y(t)) sign change over each step, then solve g(t, u(t)) = 0 with a bracketing method (Brent or Illinois) on the continuous extension, tolerance well below the integration tolerance; handle simultaneous events, grazing (double root, missed by the sign test: use derivative sign change of g or step-size cap) and chattering (Zeno); after the event restart the solver with a fresh history because multistep methods and FSAL stages are invalid across a discontinuity.` |


#### P13.C04 Stiff solvers and linearly implicit methods  (leaves 1182..1200, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1182 | `6e4d4a03` | `Rule` | `Rosenbrock-W methods (ROS34PW2, ROS34PW3, Rodas5P)` | `linearly implicit Runge-Kutta where the Jacobian is allowed to be inexact (W-methods) so the same LU factorization (I - gamma*h*J) can be reused over several steps; stage equations (I - gamma*h*J)k_i = h*f(y + sum a_ij k_j) + h*J*sum gamma_ij k_j with the extra order conditions of W-theory; stiffly accurate versions (Rodas5P order 5(4), 8 stages) damp parasitic modes; failure: order reduction near order 2 on PDE semidiscretizations with time-dependent boundary conditions.` |
| 1183 | `8238c55e` | `Rule` | `Rosenbrock-Euler step verification` | `the linearly implicit Euler step y1 = y0 + (I - h*J)^(-1) h*f(y0) is exact for linear problems with exact J and has order 1; a pure-Python Rosenbrock-type test on y' = -50(y - cos t) showed first-order error ratios near 2 when h halves from 0.05 to 0.025 for a variant without the df/dt term; a two-stage Rosenbrock with gamma = 1 + 1/sqrt(2) (ROS2, Verwer) achieves order 2 and L-stability with a single LU per step and two linear solves; it must include the df/dt term for non-autonomous problems or the order drops to 1.` |
| 1184 | `5bf9aedc` | `Rule` | `Rosenbrock-method Jacobian reuse policy` | `refactor when the step size changes by more than 20 percent or when the contraction of the error estimate worsens; for W-methods the order is kept for any J approximation, but the stage coefficients assume that the error estimate remains valid only when \|\|J - J_exact\|\| h stays below about 1; exact Jacobian methods (Rodas) lose order when the J is approximated by finite differences with relative perturbation above sqrt(eps).` |
| 1185 | `dd0b643b` | `Rule` | `Radau IIA with decoupled Newton (RADAU5, Hairer-Wanner)` | `3-stage, order 5, stiffly accurate, L-stable, algebraically stable; the 3n x 3n Newton matrix I - h*A kron J is decoupled by transforming A**(-1) to a real eigenvalue gamma and a complex pair (alpha +/- i beta), so the cost is one real LU of order n and one complex LU of order n (about 5 real LU equivalents) instead of 27 n**3/3; convergence criterion: Newton rate theta = \|\|dz_(k+1)\|\|/\|\|dz_k\|\| < 0.8 else reduce h; variable-order version RADAU (orders 5, 9, 13 with 3, 5, 7 stages) available.` |
| 1186 | `ada5f380` | `Rule` | `Radau IIA tableau constants (3-stage): c = ((4 - sqrt 6)/10, (4 + sqrt 6)/10, 1); the real eigenvalue of A**(-1) is gamma = 3.637834 (6 digits); the complex pair is 2.681083 +/- 3.050430 i; stage order is 3 which is why the error constant for stiff problems behaves like order 3 until the limiting stiff accuracy is reached (order reduction on very stiff problems measured by Prothero-Robinson test y' = lambda(y - g(t)) + g'(t) with lambda` | `-infinity).` |
| 1187 | `a127630f` | `Rule` | `Prothero-Robinson order-reduction test: y' = lambda*(y - g(t)) + g'(t) with large negative lambda shows the effective order min(p, q+1) with stage order q for z = h*lambda` | `-infinity; Radau IIA shows order s+1 for s stages; Gauss methods show order s; BDF show the full order; use it to choose a stiff method when stage order matters (nonlinear PDE semidiscretizations with boundary-induced stiffness).` |
| 1188 | `7a768ba2` | `Rule` | `SDIRK (singly diagonally implicit) methods` | `lower triangular A with constant diagonal gamma, so the same iteration matrix I - h*gamma*J is used for all stages and for factorization reuse; SDIRK4 (Hairer-Wanner) 5 stages order 4 L-stable with gamma = 1/4; ESDIRK variants with an explicit first stage keep stage order 2 and FSAL-like reuse; TR-BDF2 (gamma = 2 - sqrt 2) is a second-order L-stable ESDIRK widely used in circuit simulation; cost: s Newton solves per step but only one factorization.` |
| 1189 | `fd05278b` | `Rule` | `TR-BDF2 (Bank et al.)` | `trapezoid step to t + gamma*h followed by BDF2 using the points t, t+gamma*h and t+h with gamma = 2 - sqrt(2) giving equal Newton matrix for both stages and L-stability; the stability function is L-stable with R(infinity) = 0; error constant about 0.04 hence a good default for semiconductor and circuit problems with modest tolerance.` |
| 1190 | `a71e0028` | `Rule` | `Variable-order variable-step BDF (DASSL, CVODE BDF, VODE)` | `orders 1 to 5 in Nordsieck or fixed-leading-coefficient form; order selection compares error estimates at orders q-1, q, q+1 and chooses the one allowing the largest step; stability: BDF1 and BDF2 are A-stable, BDF3 to 5 are A(alpha) with alpha = 86.0, 73.3, 51.8 degrees, BDF6 is unstable (0-unstable); error constants of order 1 to 5: 1/2, 2/9, 3/22, 12/125, 10/137; the modified Newton iteration reuses the Jacobian up to 20 steps unless convergence rate exceeds about 0.9.` |
| 1191 | `a0c9cd43` | `Rule` | `Numerical differentiation formulas NDF (Shampine-Reichelt, ode15s): BDF with an additional term kappa*gamma_k*(y_(n+1) - y_(n+1)^(0)) with kappa in {-0.1850, -1/9, -0.0823, -0.0415, 0} for orders 1 to 5 reduces the error constants by 26 percent at order 1 and slightly improves the efficiency at the price of a smaller A(alpha) angle (order 3: 80` | `66 degrees).` |
| 1192 | `da653996` | `Rule` | `Variable step multistep consistency` | `variable-step BDF2 is zero-stable for step ratios r_n = h_n/h_(n-1) < 1 + sqrt(2) = 2.414 (Grigorieff); BDF3 for r < 1.28 and BDF4 for r < 1.1; hence keep changes of step ratios within [0.5, 2] for BDF2 and limit for higher orders; fixed-coefficient (Nordsieck) implementations interpolate the history instead and avoid the restriction at the cost of a stability drop.` |
| 1193 | `4c639963` | `Rule` | `Nordsieck vector representation` | `stores scaled derivatives z_j = h**j y^(j)/j! for j = 0 to q with prediction by the Pascal triangle matrix multiplication and correction by adding l*e (l a vector of method coefficients); changing step size is a diagonal scaling by (h_new/h)**j; used in LSODE, CVODE and Gear's original code, giving O(q n) work per step for the predictor.` |
| 1194 | `7a034833` | `Rule` | `Gear predictor-corrector with Newton` | `predictor via Taylor extrapolation of Nordsieck array, corrector solves y - gamma*h*f(t,y) = rhs by modified Newton with J updated rarely; convergence test uses the rate-based estimate \|\|delta_m\|\| * rho/(1 - rho) < 0.33*tolerance; reducing the step by 4 on Newton failure and forced Jacobian reevaluation; cost per step for dense n is dominated by the n**3/3 LU only on refactorization.` |
| 1195 | `a76277dd` | `Rule` | `IMEX additive Runge-Kutta ARK4(3)6L[2]SA (Kennedy-Carpenter)` | `six-stage additive pair with an ESDIRK implicit part and explicit part, order 4 with embedded 3, stage order 2, L-stable in the implicit part; used in reaction-diffusion and convection-diffusion where the stiff linear diffusion is treated implicitly and advection explicitly; the splitting accuracy needs the coupled order conditions, so mixing arbitrary explicit and implicit methods yields only order 2.` |
| 1196 | `55a4cbd0` | `Rule` | `IMEX multistep (SBDF, Ascher-Ruuth-Wetton)` | `SBDF2 (3 y_(n+1) - 4 y_n + y_(n-1))/(2h) = f_I(y_(n+1)) + 2 f_E(y_n) - f_E(y_(n-1)); order 2 stable when the explicit part is bounded by a fraction of the implicit damping (CFL times viscosity condition); cost one implicit solve per step and no extra explicit evaluations; failure: if the explicit part is stiff the scheme is unstable regardless of order.` |
| 1197 | `e940081f` | `Rule` | `Rosenbrock-Krylov and exponential Rosenbrock methods (EXPRB32, EXPRB43, Hochbruck-Ostermann)` | `exponential integrators that linearize y' = f(y) around y_n to get y' = J y + g(y) with g quasi-small, using phi functions phi_k(hJ) applied through Krylov projections; EXPRB43 stage order 4; cost per step m Arnoldi steps per stage (m = 10 to 50) of sparse J times vector; efficient when J is large with eigenvalues on a negative real segment or a long imaginary axis.` |
| 1198 | `2b691844` | `Rule` | `Extrapolation methods (Gragg-Bulirsch-Stoer and GBS-AEM, SEULEX)` | `Gragg modified-midpoint with smoothing and harmonic sequence n_j = 2j (2, 4, 6, 8, 10, 12); column k of the extrapolation tableau gives order 2k with error expansion in h**2 only; for stiff problems use the linearly implicit Euler with the sequence n_j = j (1, 2, 3, 4, 5, 6, 7, 8 in SEULEX, extrapolation of order k in column k); order and step size control by work per unit step; parallelism: the k sequences are independent so the speedup is near k in wall time; for tolerances 1e-12 and smooth problems GBS is competitive with the best Taylor methods.` |
| 1199 | `ea55a4df` | `Rule` | `Gragg-Bulirsch-Stoer step formulae` | `with step H and n_j substeps, y_1 = y_0 + h f(y_0), y_(i+1) = y_(i-1) + 2h f(y_i), then smoothing in the form S = (y_(n-1) + 2 y_n + y_(n+1))/4; the error series in h**2 allows Aitken-Neville extrapolation T_(k,j) = T_(k,j-1) + (T_(k,j-1) - T_(k-1,j-1))/((n_k/n_(k-j+1))**2 - 1).` |
| 1200 | `b98f47d8` | `Rule` | `Dense output for extrapolation methods (Hairer-Ostermann)` | `derivative values at the substep points give a polynomial of degree 2k with continuous order 2k - 3 or so, requiring extra function evaluations (in practice reuse of substep derivatives); needed for event location with GBS since step sizes are very large (up to 10 to 100 times RK).` |


#### P13.C05 Exponential integrators for stiff semilinear problems  (leaves 1201..1207, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1201 | `16f57f43` | `Rule` | `Exponential time differencing ETD and exponential Runge-Kutta` | `for u' = L u + N(u), with L stiff linear and N smooth, treat L exactly via phi functions phi_1(z) = (e**z - 1)/z, phi_2(z) = (e**z - 1 - z)/z**2, phi_3(z) = (e**z - 1 - z - z**2/2)/z**3; exponential Euler u_(n+1) = e**(hL) u_n + h phi_1(hL) N(u_n) is first order and exact for N constant; cost per step is the cost of phi_k(hL)*vector.` |
| 1202 | `7edb4f80` | `Rule` | `ETDRK4 (Cox-Matthews)` | `order 4 with stages a = e**(hL/2) u + (hL)^(-1)(e**(hL/2) - I) N(u), b analogous, c = e**(hL/2) a + (hL)^(-1)(e**(hL/2) - I)(2 N(b) - N(u)); the formula suffers cancellation when hL has eigenvalues near zero (error about eps/\|hL\|**3 for the phi_3-type coefficients); Kassam-Trefethen fix evaluates the coefficient functions by a contour integral (1/(2 pi i)) integral over a circle of radius at least 1 around each element (32 to 64 points) and restores full accuracy.` |
| 1203 | `cddca7f5` | `Rule` | `Lawson (integrating factor) methods` | `substitute v = e**(-tL) u so that v' = e**(-tL) N(e**(tL) v) and apply any explicit RK to v, order is the RK order but the exact stiff part is lost for non-diagonal L (stage order 1 and non-preservation of fixed points); preferable to ETD only when the nonlinear term is small and the frequency separation is huge; failure: it does not preserve steady states (fixed point of u' = L u + N is not fixed under Lawson RK).` |
| 1204 | `d07dfe21` | `Rule` | `Krylov-based action of phi functions` | `phi_k(hA)b ~ V_m phi_k(hH_m) e_1 \|\|b\|\| with Arnoldi (nonsymmetric) or Lanczos (symmetric) basis; error behaves like exp(-m**2/(5 rho h)) in the superlinear regime m >= sqrt(rho h) and like exp(-m) beyond it; augmented-Krylov trick: phi_k of order up to p evaluated at once with extended matrix [[A, b, 0..],[0, 0, I..]] (Sidje EXPOKIT, Niesen-Wright), cost one Krylov subspace for all phi_1 to phi_p; restarting with m = 30 and a posteriori error estimate beta*h_(m+1,m)*\|e_m^T phi_1(h H_m) e_1\|.` |
| 1205 | `11fd1c46` | `Rule` | `Scaling-and-squaring with Pade for small dense expm(A) (Higham 2005 and Al-Mohy-Higham 2009)` | `choose degree 3, 5, 7, 9 or 13 Pade and scaling s so that \|\|A\|\|/2**s <= theta_m with theta_13 = 5.37; backward error is below unit roundoff by design; cost for degree 13 about 6 matrix multiplications plus one solve plus s squarings; used for exponential integrators on n <= 1000 and for linear constant-coefficient IVPs.` |
| 1206 | `be0fa458` | `Rule` | `Leja-point interpolation of phi_k(hA)v` | `polynomial interpolation in Leja points of the field-of-values estimate, avoiding inner products (no orthogonalization, good for parallel GPUs); error decays like (rho h/(4 m))**m style once m exceeds rho h, cost m sparse mat-vec only; used for exponential propagation in quantum dynamics, with a degree adaptivity to a local tolerance.` |
| 1207 | `b18f4b91` | `Rule` | `Chebyshev expansion of e**(tA) v (Tal-Ezer and Kosloff)` | `e**(t A) = sum_k c_k T_k(A scaled to [-1,1]) with c_k = (2 - delta_k0) i**k J_k(t R) for a Hamiltonian spectrum scaled to [-R, R], with Bessel coefficients decaying superexponentially after k > t R; three-term recurrence costs 1 matvec per term; the number of terms is about t R + 10 for 1e-10 accuracy; used for quantum propagation and heat flow without any linear solves.` |


#### P13.C06 Multirate, multistep and Adams methods  (leaves 1208..1214, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1208 | `09c7565a` | `Rule` | `Adams-Bashforth-Moulton PECE in variable-step variable-order form (DE/STEP, Shampine-Gordon)` | `divided-difference form of Adams formulas with orders 1 to 12, predictor from Adams-Bashforth and corrector from Adams-Moulton evaluated once (PECE) with local extrapolation; tolerance proportional behavior for nonstiff smooth problems with expensive f since cost is 2 evaluations per step regardless of order (RK of order 8 needs 13); stability region shrinks with order (the order 12 real interval is below 0.1 in length), so Adams loses to RK as soon as stiffness appears.` |
| 1209 | `fcaa551f` | `Rule` | `Adams stability interval versus order` | `absolute stability intervals on the negative real axis of Adams-Bashforth orders 1 to 4 are 2, 1, 6/11, 3/10; Adams-Moulton orders 3 and above are 6, 3, 90/251; the PECE intervals are larger than AB with same order; because of the small intervals Adams codes cannot be used above mild stiffness.` |
| 1210 | `521727bb` | `Rule` | `Milne-Simpson and instability` | `the explicit Milne-Simpson methods are weakly unstable for h*lambda negative (the parasitic root of modulus above 1 exceeds the principal root); do not use as a general purpose method; the Dahlquist second barrier (A-stable linear multistep order at most 2, smallest error constant for trapezoidal) explains why high order stiff solvers use BDF A(alpha) or implicit RK.` |
| 1211 | `61c56fc8` | `Rule` | `Dahlquist barriers` | `first barrier -- a zero-stable k-step linear multistep method has order at most k+2 (k even), k+1 (k odd), k for explicit; second barrier -- an A-stable linear multistep method has order at most 2 and the trapezoidal rule has the smallest error constant 1/12; Dahlquist's equivalence theorem: convergence = consistency + zero-stability; these bounds select BDF (A(alpha)) over A-stable multistep for orders above 2.` |
| 1212 | `fd514ec0` | `Rule` | `Second derivative multistep (Enright 1974, SD-BDF)` | `BDF using f' to reach A-stability up to order 4 (and order 5 with A(alpha) of 80 degrees) with cost of the second derivative via Jacobian times f; useful when J*f is cheap (matrix-free Jacobian-vector product); error constants about 3 to 10 times smaller than BDF.` |
| 1213 | `ef6b5694` | `Rule` | `Multirate Runge-Kutta (Kvaerno, Gunther-Sandu, Sandu MRI-GARK)` | `fast components stepped with micro steps h/m inside macro steps with coupling by interpolation or an MIS/MRI corrected forcing; order up to 4 achieved by MRI-GARK with stability for the slow-fast coupling; cost per macro step is s_slow slow evaluations and m*s_fast fast evaluations, a speedup of about the ratio of timescales for 2 scale problems; failure: coupling interpolation error limits to order 2 in naive "slowest-first" schemes.` |
| 1214 | `42ff2975` | `Rule` | `Local time stepping (LTS) and Adams-Bashforth multirate` | `in the discontinuous Galerkin and finite volume contexts, Grote-Mitkova leap-frog LTS makes the cost scale with the local rather than global refinement; for semidiscretized wave equations with a small cell cluster the speedup is the ratio of the global CFL step to the weighted-average local step.` |


#### P13.C07 Geometric, symplectic and energy-preserving integrators  (leaves 1215..1230, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1215 | `3bf4629d` | `Rule` | `Symplectic composition and splitting methods` | `Yoshida triple jump S4 = S2(g1 h) S2(g0 h) S2(g1 h) with g1 = 1/(2 - 2**(1/3)) = 1.3512071919596578 and g0 = -2**(1/3)/(2 - 2**(1/3)) = -1.7024143839193153 gives order 4 from the second order Stormer-Verlet; Suzuki fractal 5-fold composition uses g = 1/(4 - 4**(1/3)) and order 4; efficient high orders 6 and 8 by Kahan-Li and McLachlan with 9 or 17 stages of reduced error constants versus Yoshida's 7 and 15; negative substeps are the failure mode for dissipative or stiff problems.` |
| 1216 | `c3b682ae` | `Rule` | `Blanes-Moan optimized splitting for H = A + B with small B` | `order 4 method of 6 stages and error constants about 1/100 of Yoshida's; Runge-Kutta-Nystrom symplectic variants SRKN6B and the Blanes-Moan 11-stage 6th order give the lowest cost per unit accuracy for planetary N-body at tolerance 1e-8 to 1e-12 (energy error floor from roundoff).` |
| 1217 | `31633a1c` | `Rule` | `Wisdom-Holman mapping for N-body` | `H = H_Kepler + eps*H_interaction, step = exp(h/2 B) exp(h A) exp(h/2 B) with A solved exactly by Kepler (universal variable) and B by kicks; energy error is O(eps*h**2) instead of O(h**2) so the step can be 1/20 of the shortest period; failure: close encounters (eps*H_interaction large) need symplectic correctors or switching (Mercury hybrid integrator, MERCURIUS).` |
| 1218 | `d550ed25` | `Rule` | `Symplectic correctors and processing (Wisdom, Blanes)` | `the conjugated method Phi_h = chi_h o Phi~_h o chi_h^(-1) with kernel Phi~ cheaper and processor chi applied only at output times lowering error constants by 1 to 2 orders of magnitude at no cost per step; cost is a one-time processor application at output.` |
| 1219 | `b1d9d545` | `Rule` | `Gauss collocation implicit symplectic RK with fixed-point iteration for non-stiff Hamiltonian problems` | `Gauss s=3 order 6 symplectic and symmetric, nodes c = (1/2 - sqrt(15)/10, 1/2, 1/2 + sqrt(15)/10); use fixed-point iteration (with extrapolated starting values from the previous step) converging when h*L < 1/\|\|A\|\|, so cost is about 3 to 8 function evaluations per stage; iteration to roundoff is mandatory (stopping at tolerance destroys symplecticity through drift of the invariants).` |
| 1220 | `29675572` | `Rule` | `Backward error analysis and modified Hamiltonian` | `a symplectic method of order p applied to analytic H with step h is exactly the flow of H~ = H + h**p H_p + h**(p+1) H_(p+1) (truncated series) up to exponentially small error exp(-c/h) when truncated at optimal order N ~ 1/h; consequences: energy oscillates with amplitude O(h**p) and no secular drift for time up to exp(c/h); detecting loss: if the observed energy error grows linearly the iteration tolerance or step size changes violated symplecticity (adaptive step sizes destroy symplectic behavior unless time-reversible adaptive schemes are used).` |
| 1221 | `a1e85be3` | `Rule` | `Reversible adaptive step size (Hut-Makino-McMillan, Huang-Leimkuhler)` | `use a Poincare time transformation dt = g(q,p) ds with g chosen from a monitor function, and a symmetric integrator in the fictitious time s (the Hamiltonian (H - E0)*g is a new Hamiltonian); retains long-time energy behavior and permits variable steps for eccentric orbits; the explicit version works only for separable cases in extended phase space with the Preto-Tremaine splitting.` |
| 1222 | `15231fc3` | `Rule` | `Discrete gradient and average-vector-field (AVF) methods` | `y_(n+1) = y_n + h S * integral_0^1 grad H(y_n + s*(y_(n+1) - y_n)) ds preserves H exactly for y' = S grad H with skew S, order 2, symmetric, cost one implicit solve; the integral is exact for polynomial H (Gauss quadrature of matching degree); Gonzalez midpoint discrete gradient is an alternative; measured for the Kepler problem the energy error is at roundoff while the phase error is order 2.` |
| 1223 | `bc9efeac` | `Rule` | `Projection methods for invariants` | `after each step project y_(n+1) onto {g(y) = g(y_0)} by y~ = y + J^T lambda with J = g'(y), solving J(y~) J(y)^T lambda = g0 - g(y) by Newton (typically 1 or 2 iterations, with reuse of J LU); preserves invariants to roundoff and order is maintained; the projection symmetric variants preserve reversibility (Hairer); failure: conserved quantities are preserved but symplecticity and phase quality are not.` |
| 1224 | `47a2590c` | `Rule` | `Lie group integrators (Crouch-Grossman, Munthe-Kaas)` | `for y' = A(t,y) y on matrix group G with Lie algebra g, RKMK method computes in the algebra via dexp inverse series truncated at order p - 2 and advances with the exponential map; preserves orthogonality, unitarity or determinant; cost is the matrix exponential per stage (Cayley or quasi-Cayley approximations for orthogonal groups with n**3 flops instead of expm); failure: dexp**(-1) series needs a Lie bracket depth that is expensive unless commutator-free (CF) variants are used.` |
| 1225 | `93ba9db7` | `Rule` | `Magnus expansion for linear y' = A(t) y` | `y(t+h) = exp(Omega(h)) y(t), Omega = integral A + (1/2) integral integral [A(s1), A(s2)] ds2 ds1 (first two terms; higher terms add nested commutators); the 4th order scheme with Gauss-Legendre nodes c = 1/2 -/+ sqrt(3)/6 reads Omega = (h/2)(A1 + A2) - (sqrt(3) h**2/12) [A1, A2]; preserves unitarity, order 6 variant with 3 Gauss nodes and 3 commutators; convergence requires integral \|\|A\|\| ds < pi; used for time-dependent Schrodinger equations with highly oscillatory potentials (Filon-Magnus).` |
| 1226 | `cd73bda1` | `Rule` | `Fer expansion and Zassenhaus splitting` | `the Fer expansion y = e**(F1) e**(F2) e**(F3) and Zassenhaus exp(A+B) = e**A e**B e**(C2) e**(C3) with nested-commutator exponents C_k; used when a product form of the flow is preferable to a single exponential; Zassenhaus is used for splitting with pre-computed commutators to speed the exponential of sums of sparse operators.` |
| 1227 | `68804bcb` | `Rule` | `Variational (discrete Lagrangian) integrators` | `discrete Euler-Lagrange equations from a discrete action sum with symplectic, momentum-preserving structure by Noether (a discrete symmetry yields a conserved discrete momentum); variational integrators with time adaptive step require the Hamiltonian extension (Kane-Marsden-Ortiz) to keep the energy near constant; see Discrete Euler-Lagrange equations in the discrete-variational-calculus catalog for the derivation.` |
| 1228 | `8eaacdf7` | `Rule` | `Multisymplectic and structure preserving PDE semi-discretizations` | `for conservation PDEs (KdV, NLS) the Preissman box scheme and the Fourier-Galerkin Hamiltonian truncation reduce to canonical Hamiltonian ODEs for which symplectic ODE integrators apply directly; for wave problems with high frequencies use trigonometric integrators (Gautschi/Deuflhard methods) whose error is independent of the frequency in the amplitude but needs step restrictions on resonances (h*omega away from multiples of pi).` |
| 1229 | `83dcef7c` | `Rule` | `Trigonometric and Gautschi-type integrators for y'' + Omega**2 y = g(y)` | `y_(n+1) - 2 y_n cos(h Omega) + y_(n-1) = h**2 sinc**2(h Omega/2) g(y_n) (Gautschi with filter psi = sinc**2); second order with error independent of the size of Omega in the sense of step size restrictions (h*omega can be larger than 1), but resonances at h*omega = k*pi require mollified versions (Hairer-Lubich: g(Phi y) with Phi = sinc(h Omega)); errors at the 1e-6 level with 4 steps per period.` |
| 1230 | `a3581858` | `Rule` | `Heterogeneous multiscale and Filon-type methods for highly oscillatory ODE` | `for y' = i w y + g(t, y) with fast phase use the modulated Fourier expansion: y(t) = sum_k z_k(t) e**(i k w t), where z_k satisfy slowly varying equations; exploits invariants (energy near conservation) and permits h >> 1/w; Filon-type quadrature replaces highly oscillatory integrals with error O(1/w**(s+1)) using s nodes with derivatives, so the cost is independent of w.` |


#### P13.C08 Boundary value problems and continuation  (leaves 1231..1248, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1231 | `0a4fb54f` | `Rule` | `Single shooting conditioning` | `for y' = f(t,y), g(y(a), y(b)) = 0 the shooting map F(s) = g(s, y(b; s)) has Jacobian condition number growing like exp(L*(b-a)) with L the largest Lyapunov-type growth rate of the linearization; if exp(L(b-a)) exceeds 1/eps the shooting fails in double precision even for well-conditioned BVPs (tested widely for y'' = lambda**2 y with lambda*(b-a) > 20); the diagnostic is the growth of the fundamental matrix norm.` |
| 1232 | `45b74c98` | `Rule` | `Multiple shooting (Bock, Deuflhard-Bader)` | `partition into m subintervals, unknowns s_0..s_(m-1), matching conditions y(t_(j+1); s_j) = s_(j+1), the Jacobian is block bidiagonal with a boundary row, and the growth factor drops to exp(L*(b-a)/m); the structured linear system is solved by condensing (Gauss on the blocks) with cost O(m n**3) or by stable compactification (Gauss-Jordan on the blocks) and the method becomes stable if m >= L*(b-a)/ln(1/eps) roughly.` |
| 1233 | `9fa3e6e3` | `Rule` | `Riccati and stable-compactification solvers for linear BVPs` | `a continuous orthogonalization (Godunov, Davey) integrates an orthonormal basis of the solution space keeping vectors independent, so that the growing mode does not swamp the decaying one; cost about 2 to 3 times the plain IVP integration; used in the Sturm-Liouville and hydrodynamic stability problems (Orr-Sommerfeld) where shooting loses accuracy.` |
| 1234 | `9a686b1c` | `Rule` | `Collocation for BVPs with Gauss points and monomial basis (COLSYS, COLNEW, Ascher-Christiansen-Russell)` | `piecewise polynomials of degree k+m-1 for an order m ODE on each mesh interval, collocation at k Gauss-Legendre points; global error O(h**(k+m)) at mesh points (superconvergence order 2k at nodes) and O(h**(k+m)) uniformly; mesh selection by equidistribution of an a posteriori error estimate obtained by comparing solutions on h and h/2 meshes; cost per Newton iteration O(N k**2 m**2 n**3) with sparse almost-block-diagonal structure.` |
| 1235 | `7efd4ba4` | `Rule` | `Almost block diagonal (ABD) linear algebra for collocation` | `the Newton matrix has bandwidth about (k+m)*n and is solved by alternating row-column elimination (Diaz, Fairweather, Keast; COLROW) with fill-in confined to the blocks; cost O(N*(k+m)**3 n**3), memory linear in N, better than banded LU by a factor of about 2.` |
| 1236 | `40bff80a` | `Rule` | `Lobatto IIIA and boundary value codes of Cash-Wright (TWPBVP, TWPBVPC)` | `mono-implicit Runge-Kutta formulas (order 4 to 6, MIRK) in a deferred correction framework; the deferred correction solves a low order problem exactly then corrects with high order residuals; error estimate by two-term difference; very robust for singular perturbations with thin layers and automatic conditioning monitoring.` |
| 1237 | `4a7fa92b` | `Rule` | `Mono-implicit Runge-Kutta (MIRK) formulas for BVP` | `stage values Y_i = (1 - v_i) y_n + v_i y_(n+1) + h sum_j z_ij f(Y_j); method requires only the unknowns at the mesh points; MIRK4 with 3 stages and MIRK6 with 4 stages are the usual orders; a dense continuous extension of order p-1 (or p with extra stages) is needed for defect control (BVP4C solves with a C1 cubic Hermite and 4th order Lobatto IIIA).` |
| 1238 | `7280f71e` | `Rule` | `Defect control for BVP codes` | `the residual (defect) of the continuous solution d(t) = z'(t) - f(t, z(t)) is controlled instead of the global error (Enright, Muir; BVP_SOLVER); small defect implies the solution is the exact solution of a nearby problem with perturbation of the same size, which gives a backward-error guarantee; the norm used is max of the defect scaled by 1 + \|f\| per component.` |
| 1239 | `6f0104e2` | `Rule` | `Finite difference BVP on nonuniform meshes` | `second order central scheme for y'' = f with a mesh of size h_i gives error O(h**2) only on smooth meshes (h_(i+1)/h_i = 1 + O(h)); on sharply graded meshes the truncation error is O(h) locally but the global error still second order (supraconvergence, Kreiss-Manteuffel-Swartz-Wendroff-White); use compact fourth order Numerov y_(i+1) - 2y_i + y_(i-1) = (h**2/12)(f_(i+1) + 10 f_i + f_(i-1)) for y'' = f(t,y) with nodes uniform and order 4.` |
| 1240 | `075e702f` | `Rule` | `Numerov method verification` | `for y'' = -k**2 y the Numerov recursion has phase error per step O((k h)**6)/240 versus (k h)**4/12 for central difference: measured order 4 for general f and with only 3 points per stencil; the matrix from Numerov is tridiagonal so the solution cost is O(N) per Newton step; failure: nonuniform meshes degrade it to order 3.` |
| 1241 | `6fe50701` | `Rule` | `Chebyshev spectral collocation for BVP (Trefethen, Weideman-Reddy, Boyd)` | `unknowns at N+1 Chebyshev-Gauss-Lobatto points x_j = cos(j pi/N), the differentiation matrix D has entries D_ij = (c_i/c_j)(-1)**(i+j)/(x_i - x_j) and D_ii = -sum_(j != i) D_ij; error decays geometrically (rho**(-N), rho from the Bernstein ellipse of analyticity) for analytic solutions; cost O(N**2) per matrix action and O(N**3) to solve dense systems; conditioning of D**2 grows like N**4 which limits N to about 10**3 in double precision without preconditioning.` |
| 1242 | `12eb44ff` | `Rule` | `Spectral BVP with sparse ultraspherical or Olver-Townsend method` | `represent the solution in Chebyshev T basis and the derivative in the ultraspherical C^(k) basis so the operators are banded (differentiation upper triangular with one superdiagonal, multiplication by a function banded with the bandwidth of its Chebyshev degree); the linear system is almost banded, solved with cost O(N) (adaptive QR), condition number of order N**0 to N**2 instead of N**4; the method behind Chebfun's chebop.` |
| 1243 | `058b8a6e` | `Rule` | `Chebyshev-tau, Galerkin and Chebop adaptive solvers` | `boundary conditions are imposed by replacing the highest rows (tau) or by basis recombination (Galerkin, Shen), preserving a banded structure; the result at tolerance 1e-13 uses typically 50 to 300 coefficients for smooth coefficients; stopping criterion: trailing coefficients below tol times the max coefficient for 17 consecutive entries (plateau detection).` |
| 1244 | `101996e1` | `Rule` | `Continuation (homotopy) for nonlinear BVP` | `embed the problem in a parameter family F(y, lambda) = 0 and track the solution branch using a predictor (tangent via the bordered system) and corrector (Newton) with pseudo-arclength constraint (y - y_old)^T t + (lambda - lambda_old) t_lambda = ds, so that folds (limit points where F_y is singular) are passed; step size ds control by Newton iteration count (halve if more than 6, double if fewer than 3); software AUTO, MATCONT, BVP continuation in BVP_SOLVER.` |
| 1245 | `0dcd83ae` | `Rule` | `Bordered system and fold detection` | `a limit point is flagged when det F_y changes sign along the branch while the bordered matrix [[F_y, F_lambda],[t^T]] stays nonsingular; a branch point is detected by test functions (bialternate products of the Jacobian for Hopf: det(2 J circ I) sign changes), followed by branch switching using the Lyapunov-Schmidt reduced algebraic bifurcation equation.` |
| 1246 | `1aee9f6b` | `Rule` | `Newton-Kantorovich and quasilinearization for BVP` | `replace the nonlinear ODE by the sequence of linear BVPs y_(k+1)'' = f(y_k) + f_y(y_k)(y_(k+1) - y_k) with quadratic convergence under the Kantorovich conditions and a good starting profile; a damping parameter (Armijo line search on the natural monotonicity test of Deuflhard) avoids divergence; initial profiles from continuation in a small parameter or from the asymptotic outer solution.` |
| 1247 | `7cbec68c` | `Rule` | `Singular and layer BVP fallback` | `singular perturbation y'' eps = f has boundary layers of width eps**(1/2): use Shishkin or Bakhvalov meshes (piecewise uniform with transition point min(1/2, sigma eps ln N / beta)) giving uniform error O(N**(-1) ln N) for upwind or O(N**(-2) ln**2 N) for central schemes independent of eps; on a standard uniform mesh the error is O(1) when h > eps.` |
| 1248 | `24ad34c8` | `Rule` | `Eigenvalue BVP by shooting and Prufer transformation (Sturm-Liouville)` | `theta' = (1/p) cos**2 theta + (lambda w - q) sin**2 theta counts zeros so the n-th eigenvalue is found by bisection on the oscillation count; Matslise-style constant perturbation methods with piecewise constant coefficient approximations give eigenvalues of high index with error O(h**(2q)) uniform in the index n; used when a spectral matrix method would deliver unreliable high eigenvalues.` |


#### P13.C09 Delay and neutral differential equations  (leaves 1249..1255, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1249 | `6e33f60e` | `Rule` | `Method of steps for DDE y'(t) = f(t, y(t), y(t - tau))` | `on each interval [k tau, (k+1) tau] the delayed term is the known previous solution, so the problem becomes an ODE; discontinuities in derivatives of order k propagate: a jump in y' at t = 0 appears in y'' at t = tau, in y''' at 2 tau (for retarded DDE the solution smooths by one derivative per delay), so the integrator must stop at these breaking points or lose order.` |
| 1250 | `5e8dea8c` | `Rule` | `Continuous Runge-Kutta for DDE (Bellen-Zennaro, Shampine-Thompson dde23)` | `an embedded pair with a continuous extension of the same order as the method (order 4 or 5) evaluated at delayed times; lower order interpolation of the history gives global order of the interpolant; breaking point tracking with ddesd-like state-dependent delays tau(t,y) found by event location of t - tau(t, y(t)) hitting a previous breaking point.` |
| 1251 | `4bd849b0` | `Rule` | `State-dependent delays and vanishing delays: tau(t,y)` | `0 introduces a neutral-like singularity (e.g., pantograph y' = a y(t) + b y(q t) with 0 < q < 1) where the delayed argument approaches t at t = 0; the solution of the pantograph equation is analytic but not entire for q < 1, with the convergence of the Dirichlet series sum a_n(q) t**n and the step-size cannot grow geometrically for q < 1 in explicit codes.` |
| 1252 | `fac256fe` | `Rule` | `Neutral DDE y'(t) = f(t, y, y(t - tau), y'(t - tau))` | `discontinuities do not smooth (a jump in y' propagates as a jump in y' at every multiple of tau); the integrator must treat the history derivative accurately: use RADAR5 (Radau IIA, order 5, handles neutral and state-dependent delays with implicit step) or DDE23 (Shampine-Thompson) extension, and require the neutral stability condition \|d f/d y'(t - tau)\| < 1 else the problem is ill-posed.` |
| 1253 | `21c5307e` | `Rule` | `Stability of DDE numerics (P-stability, GP-stability)` | `a method is P-stable if it preserves the asymptotic stability of y' = a y(t) + b y(t - tau) for all step sizes with tau = m h and a, b stable; implicit RK methods with continuous extensions of Gauss and Radau type are GP-stable for linear scalar DDE; the stability region of the exact DDE is the set \|b\| < -a (for a < 0, real coefficients) union a rotation parameter region characterized by sin(w tau) curves.` |
| 1254 | `634f49ae` | `Rule` | `Characteristic roots of linear DDE (Breda-Maset-Vermiglio, DDE-BIFTOOL)` | `the infinitesimal generator of the solution semigroup is discretized by Chebyshev pseudospectral collocation (N about 10 to 20 points), giving eigenvalues approximating the rightmost characteristic roots with spectral accuracy: error O(N**(-N)) times a constant; used to compute stability charts and Hopf bifurcation points of delay systems.` |
| 1255 | `7f906662` | `Rule` | `Lambert W for scalar linear DDE` | `y'(t) = a y(t) + b y(t - tau) has characteristic roots s_k = (1/tau) W_k(b tau e**(-a tau)) + a, k an integer; the rightmost root comes from the principal or the 0 and -1 branch; stability holds iff the real part of the rightmost root is negative; each root is a solution of the characteristic equation s - a - b e**(-s tau) = 0, which can be verified by direct substitution.` |


#### P13.C10 Differential-algebraic equations  (leaves 1256..1263, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1256 | `f039d4ec` | `Rule` | `DAE index and Pantelides structural analysis` | `build the bipartite equation-variable graph, find a maximal matching, and differentiate the equations in an alternating-path set until the matching is perfect; the number of differentiations gives the structural index (at most the differentiation index) and the dummy derivative method (Mattsson-Soderlind) chooses states to remove drift; Pantelides fails on problems where the structural index differs from the true index (symbolic cancellation in a Jacobian, signature matrix of Pryce delivering exact results).` |
| 1257 | `b8c4d04a` | `Rule` | `Pryce's structure method and Sigma-method` | `signature matrix Sigma with sigma_ij the highest derivative order of variable j in equation i, solve an assignment problem for offsets c_i and d_j with c_i >= 0; the system Jacobian J_ij = d f_i / d x_j^(d_j - c_i) must be nonsingular for the method to apply; the index equals max c_i + (1 if some d_j equals 0); Taylor-series DAE solvers (DAETS) use this to propagate Taylor coefficients order by order.` |
| 1258 | `5f34321f` | `Rule` | `Semi-explicit index 1 DAE solved by BDF or Radau` | `y' = f(y,z), 0 = g(y,z) with g_z nonsingular; the algebraic variables inherit the order of the method for BDF at variable step with constant error, and for Radau IIA order 2s-1 in both; the implicit system with mass matrix M = diag(I, 0) is solved by the modified Newton, with the algebraic component excluded from the error norm for index 2 and 3 problems (scaled by h**(index-1)).` |
| 1259 | `b38fdee3` | `Rule` | `Index 2 problems (Hessenberg index 2) y' = f(y,z), 0 = g(y)` | `Radau IIA yields order 2s-1 in y and s in z for index 2 (at least s in z), BDF variable-step with step ratio restrictions attains order k in y and k in z; in Newton iterations for index 2 the error estimator should be multiplied by h to avoid scaling by 1/h of the algebraic part (Hairer-Wanner h-scaling).` |
| 1260 | `12a37662` | `Rule` | `Index 3 mechanical systems (GGL formulation)` | `q' = v - G(q)^T mu, M v' = F - G^T lambda, 0 = g(q), 0 = G(q) v; stabilized by the Gear-Gupta-Leimkuhler formulation to index 2 with algebraic variables lambda and mu; the Newton matrix is solved by block elimination; the Baumgarte stabilization with parameters (alpha, beta) has no robust choice and is not recommended for long time or stiff cases.` |
| 1261 | `22cbf298` | `Rule` | `Projection methods for constrained mechanics (SHAKE, RATTLE, Rattle with velocity constraints)` | `RATTLE is the symmetric symplectic Verlet scheme on the constraint manifold, second order for q and v with both position and velocity constraints enforced exactly at each step; each step solves a nonlinear system for lambda by the iterative SHAKE sweep (Gauss-Seidel on the constraints) with typical tolerance 1e-10 relative; cost O(n_constraints) for chain molecules and O(n**3) for general.` |
| 1262 | `4b82c17f` | `Rule` | `Rosenbrock for DAE (RODAS, GRK4A) and Radau for DAE with mass matrix` | `handle M y' = f(y) with singular M by writing the stage equations with the mass matrix in the iteration matrix (M - gamma h J); Rodas order 4(3) works for index 1; the extension to index 2 requires specialized coefficients; the methods produce derivative information for the algebraic part by the transformation when stiffly accurate.` |
| 1263 | `db4324c7` | `Rule` | `Consistent initialization of DAEs` | `compute y(t0) and y'(t0) that satisfy g(y, y', t) = 0 and all hidden constraints; the BDF startup requires consistent derivative; the Brenan-Campbell-Petzold DAEs initializer solves the system with a pseudo-timestep (BDF1 with tiny h) and Newton; failure: inconsistent initial conditions produce a huge first residual and a step size of order roundoff; the diagnostic is the residual of the differentiated constraints.` |


#### P13.C11 Stochastic differential equations  (leaves 1264..1273, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1264 | `6269be62` | `Rule` | `Euler-Maruyama convergence laws` | `for dX = a dt + b dW with globally Lipschitz coefficients strong order 1/2 (E\|X_T - X_N\|**2)**(1/2) <= C h**(1/2), weak order 1 (\|E phi(X_T) - E phi(X_N)\| <= C h) for smooth phi; the strong order is sharp (additive noise gives order 1); with superlinear drift the explicit scheme diverges in L2 (Hutzenthaler-Jentzen-Kloeden) while the tamed Euler scheme (a/(1 + h\|a\|)) converges with strong order 1/2.` |
| 1265 | `5405d6cd` | `Rule` | `Milstein scheme` | `X_(n+1) = X_n + a h + b dW + (1/2) b b' (dW**2 - h), strong order 1 under Lipschitz-differentiable b; for multidimensional noise with non-commuting diffusion fields it requires Levy areas A_ij = (1/2) integral (W_i dW_j - W_j dW_i), whose simulation costs O(1/h) per step (Gaines-Lyons, Wiktorsson), so use the commutative-noise or diagonal-noise cases or derivative-free versions; weak order 1 same as Euler.` |
| 1266 | `74460cce` | `Rule` | `Stochastic Runge-Kutta (Roessler SRK, Kloeden-Platen)` | `derivative-free SRK schemes with strong order 1 or 1.5 (additive noise) or weak order 2, 3 with only O(1) evaluations per step; SRA1, SRA3 (additive noise, strong order 1.5) and SRI (strong order 1.5) as in Roessler; adaptive time stepping (Burrage, Lamba) using the difference between embedded Euler and Heun estimates.` |
| 1267 | `7c567f93` | `Rule` | `Stiff SDE solvers` | `drift-implicit Euler with strong order 1/2; the exact test equation dX = lambda X dt + mu X dW is mean-square stable iff 2 Re(lambda) + \|mu\|**2 < 0 and drift-implicit Euler (theta = 1) preserves this for all h; the implicit midpoint (theta = 1/2) is not stable for stiff noise; use split-step backward Euler (SSBE) or a balanced implicit method (Milstein-Platen-Schurz).` |
| 1268 | `f3179a39` | `Rule` | `Mean-square stability of the stochastic theta method` | `for the test dX = lambda X dt + mu X dW the discrete mean square factor is E\|R\|**2 = ((1 + (1 - theta) h lambda)**2 + h mu**2)/(1 - theta h lambda)**2; for lambda = -10, mu = 3 at theta = 1 and h = 0.1 this equals ((1 - 0)**2 + 0.9)/4 = 0.475 < 1, stable (checked by direct arithmetic); for real lambda the method is mean-square stable for all h when theta >= 1/2 and 2 lambda + mu**2 < 0.` |
| 1269 | `e3c674e6` | `Rule` | `Multilevel Monte Carlo for SDE (Giles)` | `estimator sum over levels l of E[P_l - P_(l-1)] with Euler on step h_l = 2**(-l) T and coupling of Brownian increments between levels; variance of the level difference is O(h_l) for Euler and O(h_l**2) for Milstein, giving total cost O(eps**(-2)) for Milstein versus O(eps**(-3)) for plain Monte Carlo with Euler at accuracy eps in the RMS error; levels allocated by N_l proportional to sqrt(V_l h_l).` |
| 1270 | `d58d5fea` | `Rule` | `Quasi-Monte Carlo with Brownian bridge for path functionals` | `the Brownian bridge or PCA construction orders the Gaussian increments by importance and lowers the effective dimension, restoring the near O(1/N) convergence of Sobol points (instead of N**(-1/2)) for smooth payoffs with effective dimension about 5 to 10; Owen scrambling gives an unbiased error estimate by independent randomizations.` |
| 1271 | `869a4a08` | `Rule` | `Fokker-Planck and the moment closures as an alternative to path simulation` | `the density p(x,t) satisfies d_t p = -d_x(a p) + (1/2) d_xx(b**2 p); finite volume with Chang-Cooper scheme preserves positivity and the equilibrium for Ornstein-Uhlenbeck at any h; only viable for dimension at most 3 and fails beyond 4 where Monte Carlo or sparse grid is required; moment closure (Gaussian or cumulant truncation) is unbounded in error for multimodal densities.` |
| 1272 | `0743305f` | `Rule` | `Exact and bridge simulation` | `for geometric Brownian motion and the Ornstein-Uhlenbeck process the Gaussian transition density gives exact simulation at any step; the Cox-Ingersoll-Ross process uses the noncentral chi-squared exact sampler or the quadratic-exponential (Andersen) scheme which keeps positivity with weak error O(h) when the Feller condition fails; Euler for CIR requires truncation (full truncation scheme) to remain defined.` |
| 1273 | `0482a4ff` | `Rule` | `Stochastic simulation of chemical kinetics (Gillespie SSA, tau-leaping)` | `SSA exact with cost proportional to the number of reaction events; tau-leaping advances by Poisson jumps K_j = P(a_j tau) with tau chosen so that propensities change by at most epsilon (Cao-Gillespie-Petzold, epsilon about 0.03); the explicit tau-leap has weak order 1 and can produce negative populations (binomial tau-leaping fixes it); hybrid (chemical Langevin or deterministic ODE) for fast partitions.` |


#### P13.C12 Taylor-series, Lie-series and automatic differentiation methods  (leaves 1274..1284, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1274 | `d7022203` | `Rule` | `Taylor series ODE method of order p` | `with the recurrence of Taylor coefficients (Moore, Barton, Jorba-Zou): for y' = f(y) with elementary operations the coefficients c_(k+1) = (1/(k+1)) [f(y(t))]_k obtained by the automatic differentiation of the expression with cost O(p**2) per step (convolutions) and error h**(p+1) times the next coefficient; pure-Python check on y' = y**2, y(0) = 1: with h = 0.3 error 3.5e-3 at p = 4, 2.8e-5 at p = 8, 1.8e-9 at p = 16 (exact c_k = 1, remainder 0.3**(p+1)/(1 - 0.3)), matching the predicted geometric law.` |
| 1275 | `6bda6148` | `Rule` | `Optimal Taylor order and step size (Jorba-Zou)` | `for tolerance eps choose p = -0.5 ln(eps) + 1 and h = rho/e**2 with rho the estimated radius of convergence from the last two coefficients (rho = min((\|\|c_p\|\|)**(-1/p), \|\|c_(p-1)\|\|**(-1/(p-1)))); at eps = 1e-16 the order is about 19 to 20 and the cost per step O(p**2) f-operations; high order Taylor beats RK above 1e-10 for expensive f-structures when f is a composition of elementary functions.` |
| 1276 | `487d6f4c` | `Rule` | `TIDES and Taylor code generation (Abad-Barrio-Blesa-Rodriguez)` | `translates an ODE system to a sequence of elementary operations (rational, exponential, trigonometric, powers) via a code generator that produces C or Fortran code evaluating all Taylor coefficients up to order p; speed advantage over RK of order 8 of factor 2 to 10 for 1e-14 accuracy; supports multiple precision (MPFR) for accuracy beyond double; the step size uses the convergence radius estimate with an extra safety factor.` |
| 1277 | `2a7c5aec` | `Rule` | `Taylor methods in the Floating-point jet formalism (taylor package by Jorba and Zou; ODE.jl TaylorIntegration)` | `store the jets as truncated polynomial arrays of order p and overloaded arithmetic; cost for multiplication is O(p**2), for exp and trigonometric O(p**2) by the recurrence (e.g., u = exp(v): u_(k) = (1/k) sum_(j=1..k) j v_j u_(k-j)); transcendental arguments inside f are the standard failure to be checked: functions without a recurrence (non-D-finite) require preceding differential representation.` |
| 1278 | `1cd18873` | `Rule` | `Taylor coefficients of elementary functions by ODE recurrence` | `u = exp v gives u' = v' u, so k u_k = sum_(j=1..k) j v_j u_(k-j); u = ln v gives v u' = v', u_k = (v_k - (1/k) sum_(j=1..k-1) j u_j v_(k-j))/v_0; sine and cosine need a coupled recurrence k s_k = sum j v_j c_(k-j) and k c_k = -sum j v_j s_(k-j); u = v**a gives v u' = a u v', k v_0 u_k = sum_(j=1..k) (a j - (k - j)) v_j u_(k-j); all are checked algebraic identities.` |
| 1279 | `6670d6b9` | `Rule` | `Taylor models and the Berz-Makino arithmetic` | `a Taylor model is a pair (P, I) of polynomial P of order n and an interval remainder I with f(x) in P(x) + I over the domain; arithmetic closes with remainder bounds and the wrapping effect is reduced by higher order (the dependence problem decays with order, the overestimation is O(w**(n+1)) for domain width w); used for validated integration and global optimization.` |
| 1280 | `a921094d` | `Rule` | `Lie series method` | `y(t+h) = sum_(k=0..p) (h**k/k!) (D**k) y(t) with D = f . grad the Lie derivative, which for polynomial vector fields yields the same coefficients as the Taylor recurrence but term by term via the recursion D**(k+1) y = D(D**k y); symbolic Lie series of high order are expensive (expression swell) unless using the recurrences of coefficient arrays (Grobner-Knapp); applied to celestial mechanics with exact N-body in the Kepler variables.` |
| 1281 | `14f8f686` | `Rule` | `Automatic differentiation of the ODE solution for sensitivities` | `forward sensitivity S' = f_y S + f_p requires solving n*(n_p + 1) equations (cost about (1 + n_p)x per step), adjoint sensitivity requires a backward integration with checkpointing (revolve or binomial) with cost independent of n_p; the adjoint of an explicit RK step is the RK step with transposed tableau (discretize-then-optimize) giving exact discrete gradients but not the continuous adjoint accuracy.` |
| 1282 | `26749279` | `Rule` | `Adjoint sensitivity analysis with checkpointing (CVODES, Revolve)` | `forward solve stores c checkpoints, backward integration of the adjoint system lambda' = -f_y^T lambda - g_y^T from T to 0 recomputes forward segments from checkpoints; extra memory c*n and extra work factor about log(N)/log(c+1) of the forward cost under the binomial schedule (Griewank-Walther); the continuous adjoint can fail to match the gradient of the discretized objective by O(h**p).` |
| 1283 | `232b5a96` | `Rule` | `Stiff sensitivities and variational equations` | `for stiff problems the sensitivity system inherits the stiffness and must be integrated implicitly together with the state (staggered corrector shares the Newton matrix, simultaneous corrector doubles size); error control should include the sensitivities in the norm (sensitivity error control) else the parameter gradients lose accuracy by factors of 10 to 1000.` |
| 1284 | `bd044b72` | `Rule` | `Neural ODE and continuous adjoint with reversible solvers` | `the memory-free reverse integration of the state in the adjoint is unstable for dissipative flows (reverse solution diverges like exp(\|lambda\| T)); use checkpointed or asynchronous leapfrog reversible solver (ALF, MALI) to get exact gradient with O(1) memory at order 2; failure: backsolve with plain dopri5 gives gradients with relative error above 1e-2 for stiff or chaotic flows.` |


#### P13.C13 Parallel-in-time and iterative methods  (leaves 1285..1294, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1285 | `c8411022` | `Rule` | `Parareal (Lions-Maday-Turinici)` | `U_(n+1)^(k+1) = G(U_n^(k+1)) + F(U_n^k) - G(U_n^k) with coarse G and fine F propagators; converges after at most N iterations and superlinearly in k for the linear case with error bound proportional to (C T)**k/k! at finite k; speedup at most N/K where K is the number of iterations and N the number of time slices, with efficiency below 1/K; for hyperbolic and oscillatory problems the iteration count grows with the wave number and parareal is ineffective.` |
| 1286 | `cd9318c1` | `Rule` | `Parareal speedup and efficiency formula` | `with cost ratio c = cost(G)/cost(F) per slice, the total time is K (N cost(G) + cost(F)) and sequential time N cost(F), so speedup = N/(K (1 + N c)) (K iterations); for N = 100, K = 5, c = 0.01 the speedup is 100/(5*2) = 10; the speedup cannot exceed 1/c and tends to saturate.` |
| 1287 | `aed6e1f4` | `Rule` | `PFASST (Emmett-Minion)` | `parallel full approximation scheme in space and time, combining spectral deferred correction (SDC) sweeps on each time slice with FAS coarsening in space and in the quadrature nodes; parallel efficiency 40 to 60 percent, better than parareal (about 1/K) for diffusion type problems since the SDC sweeps are cheap with hierarchy; used for PDE with space-time parallelism on 10**5 cores.` |
| 1288 | `383ec8a6` | `Rule` | `Spectral deferred correction (Dutt-Greengard-Rokhlin)` | `solves the Picard integral equation y(t) = y0 + integral f at Gauss-Lobatto nodes by repeated low-order sweeps (Euler) on the residual equation; each sweep raises the order by 1 up to the quadrature order 2M - 2, so M nodes and K sweeps give order min(K, 2M - 2); stability region shrinks for implicit or explicit SDC with numbers of sweeps and stiffness (order reduction for stiff problems).` |
| 1289 | `0a502305` | `Rule` | `Multigrid reduction in time (MGRIT, Falgout et al., XBraid)` | `parallel-in-time multigrid with F- and C-relaxation on a time grid of coarsening factor m; convergence factor independent of N for parabolic problems (about 0.1 to 0.3), cost per cycle about (1 + 2/m) fine propagations; speedup of order N/(K (1 + 2/m)) where the multilevel hierarchy replaces parareal's sequential coarse solve; nonlinear problems use FAS version.` |
| 1290 | `df893de4` | `Rule` | `Space-time multigrid and ParaExp` | `ParaExp (Gander-Giraldo) for linear problems with an inhomogeneity y' = A y + g(t): split the time interval into slices where the homogeneous problem (propagator exp(A tau), costing Krylov action) is propagated in parallel and the inhomogeneous particular solution with zero initial value is solved with any ODE method; the total parallelism is perfect with N processes and cost about twice sequential (two solves); used for wave equations where parareal fails.` |
| 1291 | `bd653d32` | `Rule` | `Waveform relaxation (Picard-Lindelof iteration and Jacobi/Gauss-Seidel waveform relaxation)` | `for y' = f(t, y) the iterate y^(k+1)' = f(t, y^(k+1), y^(k)) in decoupled blocks converges superlinearly on finite intervals, with the bound \|\|y - y^(k)\|\| <= (L T)**k/k! \|\|y - y^(0)\|\|; windowing is needed for stiff or unstable problems; used for circuit simulation (Lelarasmee, Ruehli, Sangiovanni-Vincentelli); the acceleration by multigrid in time (MGWR) removes the dependence on window length.` |
| 1292 | `cd88eb10` | `Rule` | `Picard iteration verification` | `for y' = y, y(0) = 1 the Picard iterates are the truncated exponential series sum (t**j/j!) up to j = k; the error after k iterations on [0, T] is bounded by e**T T**(k+1)/(k+1)!; for T = 1 and k = 10 the bound is 6.8e-8, consistent with the 1/(k+1)! law; Chebyshev-Picard iteration (Bai-Junkins) on Chebyshev nodes allows parallel evaluation of f at all nodes and the integral by a fixed matrix, giving machine precision with about 20 iterations for smooth nonstiff problems.` |
| 1293 | `f9395a58` | `Rule` | `Anderson acceleration of fixed-point and Newton-Krylov in implicit stages` | `apply Anderson mixing with depth m = 3 to 5 on the implicit stage equation (Walker-Ni) instead of Newton for large systems or with matrix-free; convergence resembles GMRES on linear problems; failure: stagnation without line search for strongly nonlinear problems; stop when \|\|residual\|\| is below 0.1 times the local truncation error tolerance (inexact Newton with the forcing term eta ~ 0.1).` |
| 1294 | `7b3e8295` | `Rule` | `Inexact Newton-Krylov in implicit time stepping (Brown-Hindmarsh, SUNDIALS KINSOL, CVODE)` | `solve the Newton correction by GMRES with the Jacobian-vector product approximated J v = (f(y + sigma v) - f(y))/sigma with sigma = sqrt(eps)*(1 + \|\|y\|\|)/\|\|v\|\|, forcing eta from the Eisenstat-Walker choice; preconditioner from the approximate Jacobian (diagonal blocks, ILU, or operator splitting) is essential, since the GMRES iteration count grows like the stiffness ratio unpreconditioned.` |


#### P13.C14 Validated and rigorous integration  (leaves 1295..1300, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1295 | `1132dfb0` | `Rule` | `Validated integration with interval Taylor (Moore, Lohner AWA, VNODE-LP)` | `enclose the flow by a priori bounds from the Picard-Lindelof operator on a rough enclosure (Banach fixed point test) then advance the Taylor series with a remainder interval from the (p+1)-st Taylor coefficient on the enclosure; wrapping effect is controlled by QR (parallelepiped) or Lohner's coordinate transformation, with a ellipsoid or Taylor model alternative; guaranteed width growth bound exp(lambda t) for linearization of unstable flows.` |
| 1296 | `a87dc63f` | `Rule` | `Lohner QR method for wrapping effect` | `represent the reachable set as y_n + A_n r_n + [-e, e] with A_(n+1) = Q_(n+1) from QR decomposition of the propagated interval matrix; reduces the exponential overestimation of the parallelepiped method for rotating flows; the interval method without it grows by factor sqrt(2) per rotation by 45 degrees (the harmonic oscillator blows up as 2**(t/pi) with naive interval step).` |
| 1297 | `de009e91` | `Rule` | `CAPD library (Kapela, Zgliczynski, Wilczak)` | `C1 Lohner method and Taylor models with rigorous bounds on the Poincare maps; used for computer-assisted proofs of periodic orbits, the Lorenz attractor (Tucker 2002) and chaos in the Rossler system; the enclosure width grows like exp(lambda_1 t) so the usable horizon is about ln(1/eps_machine)/lambda_1 Lyapunov times (about 36 in double precision, less with wrapping).` |
| 1298 | `9037477a` | `Rule` | `Taylor model integration (Berz-Makino COSY INFINITY) with shrink wrapping` | `global polynomial enclosure of the flow as a function of the initial condition with the remainder small (order 10 to 20) so that the set image remains accurate for several Lyapunov times; the shrink-wrap method absorbs the remainder into the polynomial coefficients; fails for long-time chaotic flows because of exponential growth of the nonlinear terms.` |
| 1299 | `40a48456` | `Rule` | `Interval Newton and Krawczyk for BVP and periodic orbits` | `apply the Krawczyk operator K(X) = c - Y F(c) + (I - Y F'(X))(X - c) to a Poincare map; if K(X) is a subset of the interior of X then a unique solution exists in X, certifying periodic orbits; precondition Y as the inverse of the midpoint Jacobian, with shift to the near root; the contraction test requires \|\|I - Y F'(X)\|\| < 1 (checked in the rigorous arithmetic).` |
| 1300 | `1c052371` | `Rule` | `Radii polynomial approach and rigorous continuation (van den Berg, Lessard)` | `validate a Newton-like operator T on a Banach space of Fourier or Chebyshev coefficients by constructing radii polynomials p(r) with p(r) < 0 for some r in (0, r_max) certifying a unique zero within radius r; computer-assisted proofs of existence of periodic orbits, homoclinic and heteroclinic connections in ODEs and PDEs.` |


#### P13.C15 Asymptotic and perturbation methods  (leaves 1301..1307, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1301 | `49112a51` | `Rule` | `Regular perturbation and secular terms` | `for y' = f(y, eps) with a smooth dependence on eps the expansion y = y_0 + eps y_1 + eps**2 y_2 holds uniformly on t = O(1) but secular terms (t sin t) in y_1 make it fail for t = O(1/eps); the diagnostic is a growth in the linearized variational solution; the cure is multiple scales, averaging or renormalization group methods (Chen-Goldenfeld-Oono).` |
| 1302 | `139e77ea` | `Rule` | `Multiple scales analysis (Bender-Orszag, Kevorkian-Cole)` | `for x'' + x + eps h(x, x') = 0 introduce the slow time T = eps t and the ansatz x = A(T) e**(it) + c.c.; removing secular terms yields amplitude equations 2 i A' = -<h> (resonant average); for Duffing eps x**3 gives frequency shift omega = 1 + (3/8) eps a**2 where a is the amplitude, checked by RK4 integration at eps = 0.1 and a = 1: measured omega = 1.03672 versus first order 1.0375, and the second order value 1 + (3/8) eps a**2 - (21/256) eps**2 a**4 = 1.03668 matches to 4e-5.` |
| 1303 | `9113ab52` | `Rule` | `Method of averaging (Krylov-Bogoliubov, Sanders-Verhulst-Murdock)` | `x' = eps f(x, t) with periodic dependence, the averaged system y' = eps <f>(y) with <f> = (1/T) integral_0^T f dt keeps \|x - y\| = O(eps) on the time scale 1/eps; second order averaging gives O(eps**2) on 1/eps; for the hyperbolic fixed points the error holds uniformly in time; the KAM approach is needed for the integrable case on exponentially long times.` |
| 1304 | `af21a293` | `Rule` | `Poincare-Lindstedt method` | `rescale time tau = omega t with omega = omega_0 + eps omega_1 + eps**2 omega_2 (truncated series) choosing the omega_k to remove the secular terms in each order; for the Duffing oscillator x'' + x + eps x**3 = 0 with x(0) = a, the first order gives omega = 1 + (3/8) eps a**2; for the Van der Pol limit cycle, the amplitude is 2 and omega = 1 - eps**2/16 + O(eps**4); breaks down near separatrices (frequency goes to 0 logarithmically).` |
| 1305 | `f77a7213` | `Rule` | `Matched asymptotic expansions for singular perturbation` | `eps y'' + a(x) y' + b(x) y = 0 with a > 0 has a boundary layer at x = 0 of thickness eps/a(0); outer solution y_o solves the reduced equation a y' + b y = 0, inner variable xi = x/eps, matching by Van Dyke's rule (the m-term inner expansion of the n-term outer equals the n-term outer expansion of the m-term inner); the uniform composite y_c = y_o + y_i - common part is accurate to O(eps); failure: turning point with a(x0) = 0 or interior layers need nonstandard scalings.` |
| 1306 | `2ddfc47e` | `Rule` | `Boundary-layer width diagnostic` | `layers for eps y'' + a y' + b y = 0 have width eps/\|a\|, shock layers for u u' = eps u'' have width eps, corner layers at the matching of two outer solutions; a uniform mesh with h larger than the layer width produces oscillations of amplitude O(1) for central differences; the Peclet number a h/(2 eps) < 1 guarantees monotone solutions.` |
| 1307 | `9d3ea8a0` | `Rule` | `WKB approximation (Liouville-Green)` | `for eps**2 y'' = Q(x) y the leading terms y ~ Q**(-1/4) exp(+/- (1/eps) integral sqrt(Q) dx) with relative error O(eps) away from turning points, bounded by the variation of the error control function F = integral Q**(-1/4) (d**2/dx**2)(Q**(-1/4)) dx (Olver); at turning points use the Airy connection formula giving the Bohr-Sommerfeld condition integral_a^b p dx = (n + 1/2) pi eps with error O(eps**2) per level for smooth wells (the exact for harmonic oscillator).` |


#### P13.C16 Normal forms, resummation and power-series numerics  (leaves 1308..1321, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1308 | `7ac38381` | `Rule` | `Birkhoff and Poincare-Dulac normal forms for numerics` | `near an equilibrium remove nonresonant monomials order by order via near-identity changes of variable solving the homological equation L_A h = g (with eigenvalue denominators lambda.m - lambda_j that are small divisors near resonance); truncating at order N gives the dynamics with remainder O(r**(N+1)) and for Hamiltonian elliptic points the action variables are conserved to exp(-c/r) times (Nekhoroshev); use for the reduced slow dynamics and bifurcation analysis (center manifold, Hopf coefficient).` |
| 1309 | `e683dc65` | `Rule` | `Center manifold reduction numerics` | `compute h(u) in x = u + h(u), invariance equation Dh(u)(A u + f) = B h + g, solved as a power series in u by the homological equation, or by collocation (Chebyshev) for the unique smooth manifold; reduces a n-dimensional problem to dimension of the critical eigenspace; first Lyapunov coefficient l1 = Re(c1)/omega computed to find the Hopf type; checked on Van der Pol (l1 < 0 supercritical).` |
| 1310 | `5094e3ab` | `Rule` | `Frobenius series numerics` | `near a regular singular point x0 with indicial exponents r1, r2, the series y = (x - x0)**r sum a_k (x - x0)**k with a_k from the recurrence P(r + k) a_k = -sum_(j=1..k) Q_j(r + k - j) a_(k-j); when r1 - r2 is a positive integer the second solution has a logarithm term, and the recurrence for the first solution breaks down for r2 (the division by P(r2 + N) = 0): compute the log coefficient from the limit; radius of convergence equal to the distance to the nearest other singularity.` |
| 1311 | `a7699ef8` | `Rule` | `Power series evaluation, analytic continuation by stepping` | `the series solution at x0 with radius R is re-expanded at x1 = x0 + 0.5*R after evaluating y and y' there, giving analytic continuation along a path with cost O(N**2) per Taylor re-expansion for linear D-finite ODE with polynomial coefficients (N terms), or O(N) via the three-term recurrence; with error control by the tail estimate of the geometric ratio; used by the Chudnovsky-Chudnovsky/Mezzarobba method and in arbitrary precision (arb) with rigorous bounds.` |
| 1312 | `9601aabd` | `Rule` | `Numerical analytic continuation of D-finite functions (Mezzarobba, Chudnovsky-Chudnovsky, van der Hoeven)` | `bit-burst algorithm evaluates y at a point z by splitting z into pieces z_k of 2**k bits and binary splitting of the Taylor series between consecutive points, reaching the quasi-optimal cost O(M(n) log**2 n) for n bits of precision; rigorous tail bounds by majorant series (Cauchy majorants for the recurrence); basis of the arb function evaluation of hypergeometric functions.` |
| 1313 | `a00392d6` | `Rule` | `Pade and Pade-Hermite approximants for ODE solutions` | `the [L/M] Pade approximant of a power series solution resums beyond the radius of convergence and locates poles (singularities) of the solution (poles of the Pade approximant converge to poles of the function; spurious pole-zero pairs (Froissart doublets) have residue below the noise level and are detected by that); the convergence in capacity (Stahl, Nuttall-Pommerenke) holds for meromorphic or algebraic branch cuts; Hermite-Pade type extends to algebraic ODE with branch points; compute by the QD algorithm or the robust SVD-based method (Gonnet-Guettel-Trefethen).` |
| 1314 | `e02f84b2` | `Rule` | `Singularity location by Taylor series ratio and Domb-Sykes plots` | `for a solution with nearest singularity at t_* of type (t_* - t)**(-alpha) the coefficients obey c_(k+1)/c_k = (1/t_*) (1 - (1 - alpha)/(k+1)) approximately, so the plot of c_(k+1)/c_k versus 1/k is a straight line with intercept 1/t_* and slope -(1-alpha)/t_*; used to detect blow-up time for y' = y**2, y(0) = 1: c_k = 1, t_* = 1, alpha = 1 exactly (the line is flat at intercept 1).` |
| 1315 | `3e5242ab` | `Rule` | `Blow-up and finite-time singularity continuation` | `for y' = y**p with p > 1 the solution y = (y0**(1-p) - (p-1) t)**(-1/(p-1)) blows up at t_* = y0**(1-p)/(p-1) so a fixed step integrator fails; use the arclength reparametrization ds = dt/(1 + \|\|f(y)\|\|) or the change of variables u = 1/y**(p-1) that makes the singularity linear and finite; the reparametrized integral reaches t_* with the monotone speed, and t_* estimate is by the extrapolation of u(s) to zero.` |
| 1316 | `2cc10dfb` | `Rule` | `Borel-Pade summation for divergent series solutions` | `for a formal series sum a_k x**k with a_k ~ k! A**(-k) (Gevrey 1), the Borel transform B(t) = sum a_k t**k/k! has radius A, the Laplace integral integral_0^infinity e**(-t) B(x t) dt is evaluated using the Pade continuation of B, valid when no singularity lies on the integration ray; on a Stokes line (singularity on the ray) use lateral summation (average of the two lateral integrals gives the median sum) and the exponentially small jump; checked on the Euler series sum (-1)**k k! x**k whose Borel sum is e**(1/x) E1(1/x)/x.` |
| 1317 | `add03812` | `Rule` | `Optimal truncation and error of asymptotic series solutions` | `truncate the divergent series at the smallest term k_opt about 1/(A x), the error is of order e**(-1/(A x)) times powers of x; for the Euler series at x = 0.1 the smallest term is at k = 10 with size 10!*1e-10 = 3.6e-4 (exact arithmetic: 3628800e-10), which bounds the achievable accuracy of the unresummed series; hyperasymptotics (Berry-Howls, Olde Daalhuis) continues past the smallest term for improved accuracy.` |
| 1318 | `067ac262` | `Rule` | `Stokes phenomenon in ODE asymptotics` | `solutions of linear ODE with irregular singular point (Airy, Bessel at infinity) have an asymptotic expansion that is valid only in a sector; the subdominant exponential switches on across the Stokes line with the multiplier S (Airy: Stokes multiplier i); numerics: connect by integrating along rays in the complex plane avoiding the Stokes lines (steepest path) for stable evaluation; verified for Airy by direct integration comparing with the e**(-(2/3) z**(3/2)) leading behavior.` |
| 1319 | `d9566653` | `Rule` | `Exact WKB and Voros resurgence` | `for eps**2 psi'' = Q psi the Borel-summed WKB series and Stokes graphs of the quadratic differential Q dx**2 give exact quantization conditions with exponentially small corrections; Delabaere-Dillinger-Pham formula for quartic potentials; numerics: Pade-Borel resummation of the Voros symbols; used to resolve the tunneling splittings that standard WKB cannot give.` |
| 1320 | `6a4e6d8b` | `Rule` | `Newton polygon and dominant balance for local behavior` | `for an ODE near a singularity or at infinity find the power of the leading behaviors y ~ C (x - x0)**r by testing dominant balances among the terms (Bender-Orszag); if the exponents are irrational or the leading coefficient must be a free constant, the Painleve test (Kovalevskaya exponents with resonance conditions) decides whether the solutions are single valued (Painleve property); used to diagnose the non-integrability of a system and to select the algorithm for blow-up.` |
| 1321 | `00bcfb10` | `Rule` | `Painleve test (Ablowitz-Ramani-Segur)` | `substitute y ~ a (x - x0)**p, determine p and a by dominant balance, find the resonances r (the exponents at which arbitrary constants enter) from the linearization, and verify compatibility conditions (no logarithms); passing the test indicates integrability by the inverse scattering approach, failing indicates movable branch points (ODE solutions with branch points after the continuation) and a global tool such as Pade needs care.` |


#### P13.C17 Linear algebra, Floquet and invariant objects  (leaves 1322..1329, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1322 | `c035bcad` | `Rule` | `Matrix exponential and fundamental matrix for periodic systems (Floquet)` | `the monodromy matrix M = Phi(T) from integrating the variational equation over one period yields multipliers mu_i = eigenvalues of M and Floquet exponents lambda_i = ln mu_i/T; the stability of the periodic orbit requires \|mu_i\| < 1 for all nontrivial multipliers; for Hill's equation use the Hill determinant (Hill-Whittaker) or the Floquet-Fourier (harmonic balance) with Toeplitz matrix of order 2N + 1; the numerical conditioning of M is exp(sum of the positive exponents), losing digits for strongly unstable orbits, remedied by multiple shooting monodromy (periodic Schur decomposition, Lust 2001).` |
| 1323 | `75b61673` | `Rule` | `Lyapunov exponents by QR and the Benettin algorithm` | `integrate the variational equation with an orthonormal frame, re-orthonormalize with QR every tau, and accumulate lambda_i = (1/(N tau)) sum_k ln R_(ii)^(k); the convergence is O(1/sqrt(T)) (statistical) and O(1/T) for the finite-time; discrete QR on the stable and unstable manifolds converge the exponents; check by the sum of the exponents equal to the mean divergence of the flow (Lorenz: lambda_1 + lambda_2 + lambda_3 = -(sigma + 1 + beta) = -13.667 for sigma = 10, beta = 8/3).` |
| 1324 | `ec87f8df` | `Rule` | `Finite-size and covariant Lyapunov vectors (Ginelli, Wolfe-Samelson)` | `backward-forward algorithm yields covariant vectors from the Gram-Schmidt vectors by solving upper triangular systems with R factors recorded; cost 3 to 4 times the exponent computation and memory proportional to the stored R-matrices; used for hyperbolicity tests (angle between stable and unstable directions).` |
| 1325 | `a2fd0816` | `Rule` | `Harmonic balance and Galerkin for periodic solutions` | `substitute x(t) = sum_(\|k\| <= N) c_k e**(i k w t) and solve the algebraic system for c_k and w (with phase condition), with spectral accuracy for analytic solutions; the Jacobian is a block Toeplitz-plus-diagonal matrix with condition proportional to N**(2m) for an order m ODE; used in nonlinear circuit simulation, rotordynamics, and continuation (MANLAB, HarmonicBalance.jl).` |
| 1326 | `183b913e` | `Rule` | `Periodic orbit continuation via collocation (AUTO, MATCONT)` | `orbit y(t) on the scaled interval [0,1] with period T unknown, collocation with Gauss points (ntst = 20 to 40 intervals, ncol = 4) and the integral phase condition integral y_old'^T y dt = 0; Floquet multipliers from the collocation system by the structure (condensation of parameters); detect period doubling (mu = -1), torus (complex pair) and fold (mu = 1) bifurcations.` |
| 1327 | `3bfa78c5` | `Rule` | `Shooting-free invariant manifolds (Krauskopf-Osinga, parametrization method of Cabre-Fontich-de la Llave)` | `compute stable and unstable manifolds by solving the invariance equation K(lambda theta) = phi_t(K(theta)) with Taylor coefficients and a homological equation of order k with the nonresonance condition lambda**k != mu_j (the denominators), providing the manifold with a rigorous error a posteriori; reaching large globalization by continuation of orbit segments (growth of geodesic circles).` |
| 1328 | `37254742` | `Rule` | `Koopman operator and DMD as data-driven fallbacks` | `for a system with no closed form but observed snapshots, dynamic mode decomposition fits a linear operator A with X' = A X by SVD truncation (rank r), the eigenvalues approximate the Koopman spectrum for the observables used, with the error governed by the span of the dictionary (EDMD); fails for systems with continuous spectrum or strong transients without delay embedding (Hankel DMD with window larger than twice the number of modes).` |
| 1329 | `a9231d4d` | `Rule` | `Model reduction for large ODE (POD-Galerkin, balanced truncation, DEIM)` | `linear time-invariant systems use balanced truncation with the error bound \|\|G - G_r\|\|_infinity <= 2 sum_(k>r) sigma_k (Hankel singular values); nonlinear systems use POD of snapshots with the discrete empirical interpolation for the nonlinearity (cost then independent of full dimension); the failure modes are the Kolmogorov n-width barrier for advection dominated systems and the instability of the Galerkin projection (fixes: least-squares Petrov-Galerkin).` |


#### P13.C18 Error estimation, tolerance proportionality and verification  (leaves 1330..1339, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1330 | `db4e357c` | `Rule` | `Global error estimation by Richardson (step doubling)` | `run with h and h/2, global error of the finer approximately (y_(h/2) - y_h)/(2**p - 1) and local extrapolation gives the order p+1 value y_(h/2) + (y_(h/2) - y_h)/(2**p - 1); cost 3 times a single run for the two-fold redundancy but the estimate is asymptotic; for p = 4 the factor is 1/15, checked: RK4 on y' = -y + sin t over [0,1] errors 4.17, 4.09, 4.04 empirical orders for h = 0.2, 0.1, 0.05.` |
| 1331 | `73ba8e1a` | `Rule` | `Global error by solving the adjoint problem (a posteriori for ODE, Estep, Cao-Petzold)` | `the error at time T satisfies e(T) = sum over steps of local residual weighted by the solution of the adjoint equation, e(T) ~ integral z(t)^T r(t) dt with the dual z' = -f_y^T z, z(T) = psi (the quantity of interest); the numerical cost is a backward adjoint solve of the same order, giving the goal oriented error indicators for step size adaption on the quantity of interest.` |
| 1332 | `f0896ba0` | `Rule` | `Global error by the tolerance proportionality test` | `a code is tolerance proportional if the global error scales linearly with the tolerance; compute at tol, tol/10, tol/100: log10 of the achieved error against log10 of the tolerance should have slope 1 (a slope of about 0.8 to 1.2 is considered acceptable for Runge-Kutta with EPUS control, and 0.5 to 0.7 for Gear-type under error per step); a slope below 0.5 signals a stability limit, above 1.5 an overly conservative estimator.` |
| 1333 | `4d7e4ede` | `Rule` | `Defect (residual) based verification` | `continuous extension u(t), compute the defect delta(t) = u'(t) - f(t, u(t)) at sample points; the true error satisfies \|\|e\|\| <= integral exp(L(t - s)) \|\|delta(s)\|\| ds (Gronwall with the logarithmic norm in place of L reduces overestimation); for the logarithmic norm negative (contractive flow) the bound is \|\|e\|\| <= max\|\|delta\|\|/\|mu\|; use as an independent check of the dense output rather than the step estimator.` |
| 1334 | `7e024590` | `Rule` | `Backward error view of ODE solvers` | `a numerical solution is the exact solution of y' = f(y) + delta(t) with \|\|delta\|\| <= defect bound; for the condition of the problem the forward error is bounded by the condition number of the flow (exp(L T) in general; polynomial for the neutrally stable flows), so the judgement of accuracy is based on the sensitivity: compute the finite-time Lyapunov exponent to say whether a tolerance of 1e-10 can deliver 1e-6 at the final time.` |
| 1335 | `8f443780` | `Rule` | `Two-solver comparison and reference solutions` | `compare two methods of different families (DP5 versus a BDF or Taylor) at tol and 0.01 tol; agreement within the larger tolerance times a factor 10 supports the claim; use the high order Taylor or extrapolated reference at 1e-14 in multiprecision (arbitrary precision Taylor series, TIDES) to generate the benchmark for the work-precision diagram (log tolerance versus log function evaluations or cpu time).` |
| 1336 | `4f14bf29` | `Rule` | `Work-precision diagram methodology` | `plot the achieved error versus cost for tolerances from 1e-3 down to 1e-12 in decades as a log-log curve for each method; the curves of order p methods are straight lines of slope about -1/p in log error versus log cost (cost per step constant); the cross-over between methods (BS3, DP5, Verner 8, Taylor 20) gives the tolerance ranges of optimality; ensure the same norm and initial step to remove bias.` |
| 1337 | `909ca609` | `Rule` | `Roundoff error and compensated summation in long integrations` | `the roundoff in stepping y_(n+1) = y_n + h*phi accumulates like sqrt(N) eps in random-walk behavior or N eps in biased accumulation (Brouwer's law for the energy in the N-body Hamiltonian problems: error grows like t**(1/2) for random roundoff); use Kahan compensated summation or the incremental form (store y_n and the correction term as a double-double pair) for the accumulation of the solution updates; this reduces the secular error by 2 to 3 orders for N > 1e6 steps.` |
| 1338 | `278c97b7` | `Rule` | `Brouwer's law and the limit of precision` | `for long-term symplectic integration with step h and roundoff eps, the energy error grows like eps*sqrt(N) (Brouwer 1937) with N the steps, so a method of order p cannot reach below that, hence the choice of h is the balance of truncation error C h**p versus the roundoff eps/h*sqrt(T): the optimal step h* = (eps sqrt(T)/(p C T))**(1/(p+1)) minimizing the sum.` |
| 1339 | `2ecdd0ec` | `Rule` | `Verification by manufactured solutions and order tests` | `choose any smooth u(t) and set the source term g = u' - f(t, u) so that the exact solution is known; verify the empirical order log2(e_h/e_(h/2)) approaches the nominal order within 0.1 on a sequence of at least 4 refinement levels, staying outside the roundoff plateau (e > 100 eps) and verifying the stiffness order reduction with a Prothero-Robinson variant: BDF2 measured order 2.0, RK4 order 4.0 to 4.2, DP5 order about 5 on y' = -y + sin t.` |


#### P13.C19 Event detection, dense output and discontinuity handling  (leaves 1340..1345, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1340 | `9948f218` | `Rule` | `Event location with Hermite interpolation of the root function` | `on a step with g(t_n) g(t_(n+1)) < 0 find the root by Brent's method on the cubic Hermite interpolant of g using g and its derivative g' = g_t + g_y f at the ends, accuracy limited by the interpolant (order 4); a post event step refines by the single Newton iteration on the integrator output (the local method, see Shampine-Gladwell-Brankin, event location for ODE); failure: several roots in one step missed if g oscillates inside the step, mitigated by the bound on \|g''\| h**2 < \|g\| at the end points.` |
| 1341 | `c3f99dc0` | `Rule` | `Impact and Zeno behavior` | `for a bouncing ball with restitution e < 1 the sequence of event times accumulates at t_Z = (1 + e)/(1 - e) times the time of the first fall; the integrator will never pass t_Z by event restart; the remedy is an event counter with a switch to a sticking/contact-resting mode (Moreau time stepping, event-capturing) or a regularization by the minimum time between events.` |
| 1342 | `f0516e87` | `Rule` | `Time-stepping for nonsmooth mechanics (Moreau-Jean, event-capturing)` | `impact and friction handled as measure differential inclusions, M dv = F dt + R di with the complementarity condition 0 <= lambda perp g(q) >= 0; first order in energy but robust to the accumulation of the events; the error is O(sqrt h) in the velocities for nonlinear impacts and O(h) for the positions; used when the number of events per unit time is huge (granular media, Zeno).` |
| 1343 | `f9aebae3` | `Rule` | `Filippov systems and sliding modes` | `for x' = f_+ if h(x) > 0 and f_- if h(x) < 0 the crossing is sliding if both f_+ and f_- point toward the surface; the sliding vector field is the convex combination f_s = (1 - alpha) f_- + alpha f_+ with alpha = n.f_-/(n.(f_- - f_+)) that is tangent to the surface; the explicit method chatters around h = 0 with amplitude O(h); the switching-aware solver (Dieci-Lopez) detects the sliding and integrates f_s on the surface.` |
| 1344 | `87ae2be6` | `Rule` | `Discontinuity tracking for the right-hand side with time-dependent forcing` | `the step across a breakpoint t_b (a step input or a piecewise forcing) loses to order 1 error h**(p+1) times jump; provide breakpoints to the solver (tstops, d_discontinuities) so that steps end exactly at them and the FSAL and multistep history are reset; the multistep codes require restart at order 1 after a discontinuity.` |
| 1345 | `3b97cb90` | `Rule` | `Dense output for multistep and BDF` | `the Nordsieck array provides the interpolant of degree q with order q + 1 for free at output times (no extra function evaluations), and for Adams codes the interpolating polynomial through past values (divided differences); evaluation cost O(q) per output; after the variable order step the derivative continuity is C0 (not C1) which matters for the event root polishing.` |


#### P13.C20 Method of lines, fractional and special problem classes  (leaves 1346..1357, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1346 | `cc175a34` | `Rule` | `Method of lines (MOL) for PDEs as ODE` | `semidiscretize in space (finite differences, finite volume, spectral, discontinuous Galerkin) to obtain a stiff or nonstiff system of dimension N_x; the diffusion eigenvalues scale like -4 nu/h**2 so explicit stability needs dt < h**2/(2 nu), making implicit or exponential time integrators advantageous when N_x is large; hyperbolic problems with eigenvalues on the imaginary axis need RK with a stability region reaching the imaginary axis (SSP methods or RK4/DP5 with limit about 2.8 and 3.1 on the imaginary axis).` |
| 1347 | `91d06ee3` | `Rule` | `Strong stability preserving (SSP) Runge-Kutta (Shu-Osher)` | `convex combinations of forward Euler steps preserve any norm bound valid for Euler under dt <= dt_FE; SSPRK(3,3) y1 = y + dt F(y), y2 = (3/4) y + (1/4)(y1 + dt F(y1)), y_(n+1) = (1/3) y + (2/3)(y2 + dt F(y2)) with SSP coefficient 1; the optimal 10-stage SSPRK(10,4) has SSP coefficient 6 (effective 0.6 per stage); the SSP coefficient of explicit methods of order greater than 4 does not exist (Ruuth-Spiteri) for linear multi-step methods of order 5 or higher with positive coefficients (barrier).` |
| 1348 | `ff5a9f58` | `Rule` | `Order barriers for SSP` | `explicit SSP RK methods have order at most 4 (no order 5 with positive coefficients) and an explicit SSP multistep of order p > 4 does not exist; implicit SSP RK methods have order at most 6 and SSP coefficient at most 2 for implicit methods with order over 1 (the implicit midpoint rule has the optimal coefficient 2); this makes SSP methods inappropriate for high accuracy smooth problems.` |
| 1349 | `e3a8e25e` | `Rule` | `Rosenbrock-type methods for index 1 PDE (MOL with boundary conditions as algebraic constraints)` | `the boundary values as algebraic variables produce a DAE of index 1 or 2, the numerics suffer order reduction because the stage order is limited; use W-methods with stiffly accurate coefficients or treat the Dirichlet conditions by lifting the data (subtract an extension) so that the semidiscrete problem is an ODE with homogeneous conditions.` |
| 1350 | `02928bb0` | `Rule` | `Fractional ODE of order alpha (Caputo)` | `D**alpha y = f(t, y) with the Volterra form y(t) = sum_(k<m) y0_k t**k/k! + (1/Gamma(alpha)) integral_0^t (t - s)**(alpha-1) f(s, y(s)) ds; the solutions are nonsmooth at t = 0 (behaves like t**alpha), hence uniform-mesh product integration (Diethelm-Ford-Freed predictor-corrector) has order min(2, 1 + alpha) only for smooth data and order alpha otherwise; graded meshes t_j = T (j/N)**r with r = (p)/alpha restore the order; cost O(N**2) without fast convolution.` |
| 1351 | `2970b2e7` | `Rule` | `Fractional linear multistep and convolution quadrature (Lubich)` | `approximate the Riemann-Liouville integral by weights from the power series of the generating function delta(zeta)**(-alpha) with delta the characteristic function of a BDF method of order p <= 6, preserving order p for sufficiently smooth data with the correction terms at the singular start; the Gruenwald-Letnikov first order form has weights w_k = (-1)**k binom(alpha, k) computed by the recurrence w_k = w_(k-1) (1 - (alpha + 1)/k).` |
| 1352 | `dd27eeec` | `Rule` | `Fast evaluation of memory terms (Jiang-Zhang-Zhang-Zhang, Li)` | `approximate the kernel (t - s)**(-alpha-1) by a sum of exponentials with about 20 to 40 terms over [dt, T] with a relative error 1e-8 (the error uniform in the interval), converting the history sum into recursion with O(N log(T/dt)) cost and O(log) memory; failure when the interval spans too many scales and the number of exponentials grows like log(T/dt) log(1/eps).` |
| 1353 | `23a40311` | `Rule` | `Integro-differential and Volterra equations (Runge-Kutta collocation, Brunner)` | `y(t) = g(t) + integral_0^t K(t, s, y(s)) ds solved by the collocation in the piecewise polynomial space with the Gauss points; the order is s at the grid points for the general collocation and the superconvergence 2 s at mesh points for the Gauss points holds only for the classical (non-Volterra) problems; the local superconvergence at the mesh points of order 2s, global s + 1, with the singularity at the origin reducing order for weakly singular kernels (Abel equations) unless the graded mesh is used.` |
| 1354 | `6d02a81c` | `Rule` | `Hybrid and impulsive systems` | `impulses at fixed times t_k with jumps y(t_k+) = y(t_k-) + J_k handled by integrating the continuous flow between impulses with the tstops at t_k; for state-triggered impulses use the event location and treat the jump by the post event restart (the condition on the order is the same as for discontinuities); the impulsive system of Lyapunov stability needs the dwell-time condition for the stability.` |
| 1355 | `87e5c7bd` | `Rule` | `ODE with parameters and uncertainty (polynomial chaos, intrusive and nonintrusive)` | `expand y(t, xi) = sum_k y_k(t) Psi_k(xi) with orthonormal polynomials of the random inputs, Galerkin projection leads to a coupled ODE system of size P = binom(d + p, p) for total degree p in d variables; spectral convergence for smooth dependence but the long-time integration of the stochastic Galerkin system suffers a secular growth of the polynomial degree needed (loss of accuracy in time for the oscillators: Wiener-Askey breakdown), remedied by the time dependent bases or the multi-element.` |
| 1356 | `107f2487` | `Rule` | `Physics-informed neural ODE solvers with error control` | `minimize the residual of the network u_theta(t) in the collocation points together with the initial condition (hard constraint u = y0 + t N_theta(t) enforces the data exactly); the empirical error is not controlled by the loss, but the a posteriori bound \|\|e\|\| <= integral exp(L (t - s)) \|\|residual(s)\|\| ds (Gronwall) gives a certificate; PINN typically attains only 1e-3 to 1e-5 relative error on nonstiff problems, far worse than the classical RK, so use only for parametric families, inverse problems or high dimension.` |
| 1357 | `cd565493` | `Rule` | `Neural operator and surrogate for a parametric ODE family` | `train the map from parameters and initial data to the trajectory on samples generated by an accurate solver; the generalization error is O(N_samples**(-1/2)) times the Rademacher complexity (data dependent) and no guarantee beyond the training distribution; the validity monitor compares the surrogate residual defect against the solver tolerance on a small random sample, falling back to the classical solver when the defect exceeds the tolerance.` |


#### P13.C21 Reference problem and selection checks (diagnostics catalog)  (leaves 1358..1373, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1358 | `74565b4e` | `Rule` | `Stiff benchmark selection` | `the Robertson problem (y1' = -0.04 y1 + 1e4 y2 y3, y2' = 0.04 y1 - 1e4 y2 y3 - 3e7 y2**2, y3' = 3e7 y2**2) with the eigenvalue ratio about 1e11 at t of order 1e2 to 1e11; explicit DP5 needs more than 1e9 steps in 0 <= t <= 1e11 while BDF or Radau needs under 200 steps; an unmistakable test that a stiff solver is in place, with the conservation y1 + y2 + y3 = 1 as the linear invariant that all Runge-Kutta and linear multistep methods preserve to roundoff.` |
| 1359 | `050972ea` | `Rule` | `Linear invariants and quadratic invariants of ODE solvers` | `every Runge-Kutta and linear multistep method preserves linear invariants exactly; Runge-Kutta methods preserve quadratic invariants y^T C y iff they satisfy the algebraic stability relation b_i a_ij + b_j a_ji = b_i b_j (Cooper), which Gauss and Lobatto IIIA-IIIB pairs satisfy and explicit methods never do (so the explicit methods drift in the norm for the rotating flows, for the harmonic oscillator RK4 with h = 0.1 has \|R(i h)\| - 1 = -h**6/144 = -6.9e-9 per step, measured -6.94e-9).` |
| 1360 | `6d9bb5c1` | `Rule` | `Van der Pol mu = 1000 as the stiff oscillator test` | `relaxation oscillation with the period about 1.6 mu; the explicit solver requires step sizes limited to about 1e-3 by the stiffness with 1e6 steps, BDF solver takes about 600 steps at 1e-6; the Jacobian eigenvalues alternate between -1000-type and O(1) during the slow phase and reach a change of sign at the jump, requiring the Jacobian refresh.` |
| 1361 | `02af525a` | `Rule` | `Hairer-Wanner stiff detection by the dominant eigenvalue estimate` | `for the explicit Runge-Kutta with stages k_i, the stiffness indicator rho = \|\|k_s - k_(s-1)\|\|/\|\|g_s - g_(s-1)\|\| with g the stage arguments approximates the dominant Jacobian eigenvalue \|lambda\|; the stiffness is flagged if h rho > the boundary of the stability region (3.3 for DP5) for 10 consecutive steps (Shampine-Hiebert); the cost is zero as the stages are available.` |
| 1362 | `967effbc` | `Rule` | `Choosing the Newton tolerance and error control for the implicit stages` | `the nonlinear iteration is stopped when the estimated increment is below 0.01 to 0.1 of the integration tolerance (kappa tol with kappa about 0.1 for BDF, 0.03 for Radau), so that the nonlinear iteration error does not pollute the local error estimate; use the Jacobian from the last successful step while the convergence rate is below 0.8.` |
| 1363 | `a7d8fb27` | `Rule` | `Selecting between Radau and BDF in practice` | `for tolerances below 1e-6 and smooth solutions or when the stiff problem has strong oscillatory modes (imaginary eigenvalues), Radau IIA order 5 (or 9) beats BDF (A(alpha) angle up to 73 degrees at order 3 and 52 at order 5 hence BDF is poor for oscillatory stiff); for loose tolerances (1e-3 to 1e-4) and large dimension BDF is cheaper per step since only a single real LU and no stage coupling.` |
| 1364 | `6807833a` | `Rule` | `Selecting an IMEX or exponential integrator in practice` | `use IMEX when the stiff linear part is cheap to invert (diffusion on a regular grid, FFT diagonalizable) and the nonlinear part is moderate, giving cost of one FFT pair per stage; use ETDRK4 when the stiff linear part is diagonal (spectral) and accurate resolution of the exponentially decaying modes needs no step restriction; use a fully implicit method only if the nonlinearity is itself stiff.` |
| 1365 | `1ecbc43d` | `Rule` | `Kuramoto-Sivashinsky verification case` | `u_t = -u u_x - u_xx - u_xxxx on a periodic domain with N = 128 Fourier modes and L = 32 pi; with ETDRK4 (Kassam-Trefethen contour coefficient evaluation) the step h = 0.25 reproduces the chaotic attractor, while IFRK4 and explicit RK require h below 1e-3 to remain stable, a factor of 250 in the number of steps; the stiffness ratio is about 1e6 due to the k**4 term.` |
| 1366 | `d290fe88` | `Rule` | `Brusselator and Oregonator as nonlinear stiff oscillation tests` | `the dimensionless Oregonator with eps = 4e-2 and 1e-4 shows relaxation oscillations with the stiffness increasing with decreasing eps, a standard workload for the Rosenbrock and Radau codes; the number of steps scales like eps**(-1/2) in the explicit stability limit and as O(1) for the L-stable codes.` |
| 1367 | `3828dfce` | `Rule` | `Diagnosing nonstiff failure from chaotic or sensitive flows` | `the Lorenz or the three-body problem integrated to T = 100 Lyapunov times produce solutions that no tolerance can certify beyond the horizon ln(1/tol)/lambda_1; the diagnostic is the comparison of two precision levels (double against 100-digit Taylor integration) showing the divergence time; do not assert a trajectory beyond the horizon, only statistics (invariant measures, shadowing lemma guarantees a nearby true orbit).` |
| 1368 | `f05d1e60` | `Rule` | `Shadowing and statistical validity for chaos` | `the shadowing lemma implies that a numerical orbit with one-step error delta lies within epsilon of a true orbit for hyperbolic systems; the computed long-time averages of smooth observables converge (the invariant measure) though the individual trajectories do not; the least squares shadowing sensitivity (Wang) fails for the adjoint sensitivity (diverging like exp(lambda_1 T)) and gives well-defined derivatives of the long time averages.` |
| 1369 | `715b0c78` | `Rule` | `Linear multistep error constants` | `for the order p method with the characteristic polynomials rho and sigma, the local error is C_(p+1) h**(p+1) y**(p+1) with C_(p+1) = (1/(p+1)!) (sum_j alpha_j j**(p+1) - (p+1) sum_j beta_j j**p); Adams-Moulton orders 1 to 5 have constants -1/2, -1/12, -1/24, -19/720, -3/160; Adams-Bashforth orders 1 to 5 have 1/2, 5/12, 3/8, 251/720, 95/288; the table is used to compare the methods.` |
| 1370 | `c06c7559` | `Rule` | `Stage order, stiff accuracy and L-stability` | `the stage order q (the largest q with sum_j a_ij c_j**(k-1) = c_i**k/k for all i and k <= q) determines the order reduction on stiff problems to q + 1 in the limit h*lambda to -infinity (for the problems with a stiff component forced by the time dependent boundary data); stiffly accurate means that the last row of A equals b, so y_(n+1) = Y_s and R(infinity) = 0 (L-stability); the Radau IIA has q = s, DIRK has q = 1, ESDIRK q = 2.` |
| 1371 | `fe04683d` | `Rule` | `Order of accuracy and stability function check` | `an s-stage method has the stability function R(z) = 1 + z b^T (I - zA)**(-1) 1 and R(z) = e**z + O(z**(p+1)) exactly for order p; checked for the Radau IIA 2-stage, R(z) = (1 + z/3)/(1 - 2z/3 + z**2/6), whose series agrees with e**z through z**3 with R(z) - e**z = -z**4/72 + O(z**5) (measured ratio -0.0148 at z = 0.05 tending to -1/72 = -0.0139); the L-stability is the limit R(infinity) = 0.` |
| 1372 | `d5d7e63c` | `Rule` | `Scaling and units to control stiffness artifacts` | `nondimensionalize variables so that components are O(1) before choosing atol and norms, and scale algebraic or conserved variables to avoid the mixed-scale norms (the iteration then declares convergence early for the small components); in chemical kinetics with concentrations spanning 1e-20 to 1, use log-variable or a component-wise atol of 1e-3 times the smallest relevant magnitude to avoid positivity violation.` |
| 1373 | `22d6fde0` | `Rule` | `Positivity and bound-preserving integration` | `positivity for y' = P(y) - D(y) y (production-destruction systems) is preserved by Patankar-type schemes (modified Patankar-Runge-Kutta, Burchard-Deleersnijder-Meister) of order 2 or 3 which are unconditionally positive and conservative by weighting the destruction terms with y_(n+1)/y_n, costing a linear solve per stage; classical RK of order above 1 cannot be unconditionally positive (Bolley-Crouzeix barrier).` |


#### P13.C22 Additional high-performance variants and implementation details  (leaves 1374..1405, 32 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1374 | `7c3e859c` | `Rule` | `Local error estimator for Radau IIA with the embedded formula` | `the raw difference is replaced by the filtered form err = (I - h gamma0 J)**(-1) (gamma0 h f(t_n, y_n) + e1 Z1 + e2 Z2 + e3 Z3) with the stage increments Z_i and constants e_i = (-13 - 7 sqrt 6, -13 + 7 sqrt 6, -1)/3 and gamma0 = 1/gamma (Hairer-Wanner), which removes the stiff components from the raw difference and makes the estimator reliable for stiff problems; cost one extra solve with the already available LU.` |
| 1375 | `3df18f2d` | `Rule` | `Simplified Newton iteration for Radau starting values` | `extrapolate the stage values from the previous step's collocation polynomial (Z_i^(0) = q(t_n + c_i h) - y_n), which reduces the Newton iterations from about 4 to 2 per step for smooth solutions; with the default Newton tolerance 0.03 times the integration tolerance and the Jacobian reuse threshold on theta < 0.001 hold the Jacobian, and the iteration matrix is refactored after a change in h greater than 20 percent.` |
| 1376 | `a162c1ef` | `Rule` | `Order selection in variable-order BDF (Brayton-Gustavson-Hachtel, Shampine)` | `estimate the local error for the orders q - 1, q, q + 1 from the backward differences nabla**(q+1) y, and choose the order that maximizes the predicted step size h_q = h (tol/err_q)**(1/(q+1)); order change allowed only after q + 1 steps with the constant step (to let the differences settle); increases are blocked if the last step was rejected; the combined policy keeps the efficiency for the problems with varying smoothness.` |
| 1377 | `e588a573` | `Rule` | `Fixed leading coefficient BDF (Jackson-Sacks-Davis, DASSL)` | `the corrector coefficients are kept constant (alpha_s = -1/(sum 1/j)) while the history is interpolated to the new step size on every change; this permits Jacobian reuse with only mild degradation of the stability (zero-stability margin is lost for ratio above 2) and avoids the variable-coefficient cost O(q**2) per step; DASSL implements it for DAE of index at most 1.` |
| 1378 | `8f89ae22` | `Rule` | `Error control for index 2 and 3 DAEs` | `exclude the algebraic components from the error test or scale the error in the algebraic variables by h**(index - 1) factors; otherwise the error estimate of order O(h**(-(index-1))) in the constraint forces step size to collapse; the DASSL option to exclude algebraic variables is documented for the index 2 and index 3 problems; check the rejection ratio as the diagnostic of mis-scaling.` |
| 1379 | `5ac3180b` | `Rule` | `Matrix-free Jacobian-vector products by complex step or forward mode AD` | `J v computed to machine precision as Im(f(y + i eps v))/eps with eps = 1e-20 (complex step, requires analytic f with the complex arithmetic) or by the forward mode with directional derivative in one extra f cost; removes the finite difference truncation error O(sigma) and the cancellation error O(eps/sigma) of the (f(y + sigma v) - f(y))/sigma formula, whose optimum error is about sqrt(eps) = 1.5e-8.` |
| 1380 | `48d7768b` | `Rule` | `Sparse Jacobian by graph coloring (Curtis-Powell-Reid, Coleman-More)` | `columns of J that are structurally orthogonal share a color; the Jacobian evaluates in n_colors directional derivatives instead of n; for the banded J of bandwidth b: n_colors = 2b + 1; for 2D 5-point stencils n_colors is 5 independent of n; the symmetric structure uses the star coloring and the substitution or direct recovery with potentially fewer colors; implemented as a pre-processing step (SparseDiffTools, ColPack).` |
| 1381 | `9695f454` | `Rule` | `Jacobian-free exponential propagation versus implicit Newton cost comparison` | `the implicit step with Newton-GMRES costs N_newton times N_gmres (about 2 to 10 times about 10 to 100) operator applications, while the Krylov exponential step costs m (20 to 60) applications and no nonlinear iteration; the exponential integrator wins when the stiff part is nearly linear and the spectrum is nearly real negative or imaginary; it loses when nonlinear stiffness (chemistry) dominates.` |
| 1382 | `119de27b` | `Rule` | `Adaptive Krylov dimension and restarted phi-function evaluation` | `choose m from the a posteriori error estimate err_m = beta h_(m+1,m) \|e_m^T phi_1(h H_m) e_1\| and enlarge m by 1.5 until err_m below 0.1 tol, or restart by time substepping (Niesen-Wright adaptive scheme uses the correction on the substep tau = h/2 when the dimension exceeds m_max); the happy breakdown h_(m+1,m) = 0 signals the exact result (invariant subspace); implemented in EXPOKIT and phipm.` |
| 1383 | `01392669` | `Rule` | `Exponential multistep and ETD Adams-Bashforth` | `ETD-AB(k) integrates the exact linear flow and the polynomial extrapolation of N(u) by the last k values: u_(n+1) = e**(hL) u_n + h sum_j beta_j(hL) N_(n-j) with beta_j combinations of phi_1 to phi_k; one N evaluation per step (cost advantage over ETDRK4 with 4 per step) but a smaller stability region than ETDRK4 (the order 4 has a small stability disk for the reaction terms), and the multistep start requires the self-starting RK.` |
| 1384 | `640ebb15` | `Rule` | `Stiff order conditions for exponential integrators (Hochbruck-Ostermann)` | `the classical order conditions are insufficient; the stiff order conditions on the stage order (the stage of order 1 limits convergence unless the quantities of the ODE are smooth), e.g., ETDRK4 of Cox-Matthews has the stiff order only 3 for the parabolic problem while the Krogstad scheme (ETDRK4-B) and Hochbruck-Ostermann EXPRK5s8 reach stiff order 4 and 5 (the last with the 8 stages); the order reduction is seen in the semilinear heat equation with nonhomogeneous boundary data.` |
| 1385 | `31aa37a3` | `Rule` | `Runge-Kutta order conditions via B-series and Butcher trees` | `the B-series Phi(y0) = y0 + sum_t (h**\|t\|/sigma(t)) a(t) F(t)(y0) expands the numerical flow; the method has order p iff the elementary weights Phi(t) = 1/gamma(t) for all trees t with \|t\| <= p; the number of the trees (1, 1, 2, 4, 9, 20, 48, 115, 286, 719) for each order 1 to 10 counts the nonplanar trees while the order conditions total over RK is the cumulative sum (1, 2, 4, 8, 17, 37, 85, 200, 486, 1205); the B-series framework analyzes also the symplecticity, the energy preservation, and the composition methods (Hairer-Lubich-Wanner).` |
| 1386 | `a22de2c2` | `Rule` | `Energy-preserving B-series methods (Quispel, Celledoni et al.)` | `a method preserves the energy for all Hamiltonian systems if it is a B-series with the specific structure; the average vector field method is the unique B-series energy preserving (the AVF), no RK method can preserve the energy of all polynomial Hamiltonians exactly (Celledoni-McLachlan-McLaren-Owren-Quispel-Wright), though the Hamiltonian boundary value methods (HBVM) of the degree s achieve the arbitrary high order with the energy error O(h**(2k)) with k Gauss nodes in the integral.` |
| 1387 | `6d5b3fd3` | `Rule` | `Hamiltonian boundary value methods (HBVM(k,s), Brugnano-Iavernaro-Trigiante)` | `a class of energy-conserving high order methods based on the continuous stage Runge-Kutta: the polynomial of degree s approximating the vector field is integrated with the quadrature of k nodes, k >= s; for the polynomial Hamiltonian of degree nu and k >= nu s / 2 the energy is conserved exactly; the order is 2s; the Newton system dimension is s times the problem dimension, while the cost of the quadrature is carried by the function evaluations at k nodes.` |
| 1388 | `52afd2c6` | `Rule` | `Multirate and subcycling with energy conserving splitting` | `for H = H_fast + H_slow with the slow forces integrated with the large step (Verlet-I/r-RESPA: velocity kicks with the slow forces at the outer step, inner time step h/m for the fast): reversible and symplectic with the resonance instability when m h omega_fast approaches multiples of pi (Mollified impulse (MOLLY, Izaguirre-Reich-Skeel) and the Garcia-Archilla-Sanz-Serna-Skeel average the slow force to fix; about 2 to 4 times speedup in the molecular dynamics.` |
| 1389 | `2c2590e1` | `Rule` | `Sundman and regularization transformations for singular flows: near collisions in the Kepler problem the Levi-Civita transformation in the plane (z` | `w**2, ds = dt/r) transforms the equation of the motion to the harmonic oscillator and the Kustaanheimo-Stiefel transformation in 3D (4D oscillator); a fixed step in the fictitious time s resolves the close encounters, and combined with the time-transformed symmetric method reduces the energy error by orders of magnitude for the eccentricity e > 0.9; the failure of the plain adaptive RK is the spiralling error when r approaches 0.` |
| 1390 | `8d7400e0` | `Rule` | `Spectral and pseudospectral time evolution for the linear constant coefficient ODE` | `for y' = A y with A diagonalizable by the unitary transform U, the exact solution y(t) = U exp(t Lambda) U* y0 is applicable at arbitrary time without stepping (cost 2 transforms); the Fourier spectral discretization of periodic PDEs gives a diagonal A; the error is that of the spatial discretization alone and the aliasing control uses the 3/2 rule or the 2/3 dealiasing for the quadratic nonlinearity.` |
| 1391 | `0936e87d` | `Rule` | `Collocation polynomial approach with the continuous output` | `the s-stage collocation method defines a polynomial u of degree s with u(t_n) = y_n and u'(t_n + c_i h) = f(t_n + c_i h, u(t_n + c_i h)); the continuous output has the order s (collocation order) and the uniform error order s + 1 only for the Gauss and Radau nodes with the defect-free; for the quadrature nodes of order p the stage order equals s and the global order p; one verifies the collocation condition by evaluating the defect at the nodes (zero at the collocation points to roundoff).` |
| 1392 | `6f4d36d1` | `Rule` | `Piecewise Chebyshev (Clenshaw-Curtis in time) and Chebyshev-Picard path approximation` | `the solution on the interval of length H is represented by the Chebyshev series with N + 1 coefficients computed by the iteration of the integration operator; the number of Picard iterations needed is about the Lipschitz number L H times the factor; the stepping with the interval length chosen H L about 1 to 2 with N about 20 gives 1e-13 accuracy for smooth problems; the method is parallel over the N nodes; implemented in Chebfun's ode113-like solvers (chebfun.ode) and in the astrodynamics (MCPI).` |
| 1393 | `162c60cb` | `Rule` | `Sparse Tau and operator-based time stepping` | `the ultraspherical spectral method applied to the time variable gives the space-time global approach where the discretization is a banded Kronecker system, solved by the generalized Sylvester equation (Townsend-Olver) with cost O(N**2 M) vs the stepping; the global in time spectral method is stable for the long intervals when the problem is linear and the cost is moderate (the dense Sylvester solves in 2D).` |
| 1394 | `f94d3187` | `Rule` | `Rigorous enclosure of the dissipative ODE by the logarithmic norm and the differential inequalities` | `mu(J) < 0 on a convex region implies contraction with rate \|mu\|, giving the error bound e(t) <= e0 exp(mu t) + (delta/\|mu\|)(1 - exp(mu t)) for the defect delta; the one-sided Lipschitz constant is the right tool for the stiff problems since the Lipschitz constant L can be 1e6 while the mu is negative: the Gronwall estimate with L overestimates the global error by exp(L T), the logarithmic norm estimate does not.` |
| 1395 | `6b7200cb` | `Rule` | `Dahlquist test equation extended and nonlinear stability (B-stability, algebraic stability)` | `the B-stability: the contractivity of the numerical solutions for the problems with the one-sided Lipschitz constant nu <= 0 (< f(y) - f(z), y - z > <= 0) is guaranteed by the algebraic stability (b_i >= 0 and M = (b_i a_ij + b_j a_ji - b_i b_j) positive semidefinite); the Gauss, Radau IIA, Lobatto IIIC methods are algebraically stable; the A-stable methods like the SDIRK with the nonnegative weights and the Rosenbrock ones are not necessarily B-stable, hence the failure for the nonlinear stiff problems.` |
| 1396 | `f5c9bbdc` | `Rule` | `Nonlinear convergence for the stiff systems (B-convergence, Frank-Schneid-Ueberhuber)` | `the error bound C h**q uniform in the stiffness for the problems with the one-sided Lipschitz constant, with the B-convergence order q usually equals the stage order or the stage order plus 1 (Radau IIA: s on the nonlinear B-convergence, for the linear case 2s - 1); thus the observed order reduction on the nonlinear stiff problems as the one-sided Lipschitz nu is a model (the Kaps problem tests the order reduction for the nonstiff and the stiff limit).` |
| 1397 | `6d89e98c` | `Rule` | `Kaps problem for the order reduction` | `y1' = -(eps**(-1) + 2) y1 + eps**(-1) y2**2, y2' = y1 - y2 - y2**2 with y(0) = (1, 1) and exact solution y1 = exp(-2t), y2 = exp(-t); for eps = 1e-6 the BDF methods retain the order while the Radau IIA 3-stage has the observed order 3 (stage order) or 4 instead of 5 and the Rosenbrock methods reduce to the order 2 to 3; the exact solution allows the direct error computation, a standard check for the methods.` |
| 1398 | `593262e1` | `Rule` | `Initial value for the second order ODE reduction` | `the system y'' = f(t, y, y') rewritten as the first order of twice the dimension is safe for the RK; for the conservative f(t, y) the RKN methods and the Verlet use half the memory and the evaluations; for the highly oscillatory f the preferable exponential Gautschi-type; for the singular perturbation (eps y'' = f(t, y, y')) rewrite as the Lienard variables to the first order system with the stiff relaxation.` |
| 1399 | `78cf3bae` | `Rule` | `Linear stability check by direct root finding of the discrete characteristic polynomial` | `for the multistep method the stability polynomial rho(xi) - z sigma(xi) = 0 with the parasitic roots must be tracked: all the roots must lie inside or on the unit circle for z in the target region with the simple roots on the circle; the boundary locus method z(theta) = rho(e**(i theta))/sigma(e**(i theta)) draws the stability region boundary for theta in [0, 2 pi] (BDF2: z(theta) = 3/2 - 2 e**(-i theta) + (1/2) e**(-2 i theta), whose real part is nonnegative on the whole circle hence A-stable); verified by evaluating the real part on a grid.` |
| 1400 | `d692908a` | `Rule` | `Fixed-point and contraction diagnostics for implicit stages` | `the simple iteration Z^(k+1) = h (A kron I) F(Z^(k)) converges iff h L \|\|A\|\| < 1, so for the stiff problems with L h >> 1 the fixed-point loop diverges and the Newton method is mandatory; the diagnostic ratio theta_k = \|\|dZ_k\|\|/\|\|dZ_(k-1)\|\| above 0.9 for two iterations means abort and reduce h.` |
| 1401 | `1a821a26` | `Rule` | `Verlet energy error constant check on the harmonic oscillator` | `with q'' = -q and step h the Stormer-Verlet scheme conserves the modified energy H~ = (p**2 + q**2 (1 - h**2/4))/2 exactly, so the energy error is bounded by about h**2/8 times q**2 and oscillates without drift (checked algebraically: the one-step map has determinant 1 and trace 2 - h**2); the phase error per unit time is h**2/24 to leading order.` |
| 1402 | `2206cccb` | `Rule` | `Order of the Magnus method versus the Gauss collocation for linear time-dependent systems` | `the Magnus integrator of order 4 requires 2 evaluations of A(t) and 1 commutator per step plus one matrix exponential; the Gauss collocation of the same order needs the solution of a 2n x 2n linear system per step; for the unitary evolution only the Magnus keeps the exact unitarity (to the accuracy of the exponential), the Gauss keeps it too for the algebraically stable linear problems.` |
| 1403 | `95335d75` | `Rule` | `Event-free alternative for threshold crossing, the smoothed switch` | `replace a step function by tanh((g)/delta) with delta of order of the target accuracy times the local scale; the stiffness grows as 1/delta and the order is lost for delta of the order h; a regularization is acceptable only when the exact switching is not required, otherwise event location with the restart is the correct fallback.` |
| 1404 | `bd3740b7` | `Rule` | `Choosing h for the explicit Euler baseline versus the advanced method` | `the baseline error C h on y' = -y + sin t needs h = 1e-8 for the 1e-8 accuracy (1e8 steps) while DP5 achieves the same with about 100 steps at tol 1e-8 (7 stages, about 700 function evaluations) and a Taylor method of order 20 with about 10 steps; this comparison fixes the cost-order law log(cost) ~ log(1/tol)/p.` |
| 1405 | `a8e014ce` | `Rule` | `Implicit versus explicit on a stiff test, measured` | `for y' = -1000 (y - cos t), y(0) = 1, h = 0.05, 20 steps, explicit Euler gives -1.5e29 at t = 1 (amplification factor \|1 - 50\| = 49 per step), while implicit Euler gives 0.5411 versus the exact cos(1) = 0.5403 within the first order error 8e-4; implicit Euler is unconditionally stable and L-stable, which is the reason it tracks the slow manifold.` |


# 17. REGENERATION
Rebuild `.vode` from `ode.md` whenever the embedded SHA-256 (§16.3) changes.
