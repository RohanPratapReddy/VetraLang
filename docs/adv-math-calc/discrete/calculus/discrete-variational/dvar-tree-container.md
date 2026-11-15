# DISCRETE VARIATIONAL CALCULUS TREE CONTAINER — `DvarTree` (`$std::tree::dvar`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-variational-calculus.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dvar` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 577 entries** of [`discrete-variational-calculus.md`](./discrete-variational-calculus.md) (94 table rows + 483 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16401..E16408` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"discrete variational calculus: variational integrators, discrete gradients, optimal control and fallbacks"*

```mermaid
flowchart LR
    CAT["discrete-variational-calculus.md<br/>(577 entries)"] --> BLD["DvarTreeBuilder"] --> V[".vdvar (mmap, CRC32C)"] --> TREE["DvarTree"] --> EMIT["DvarEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **14 Parts**, **73 Chapters**, **85 Groups**, **577 Leaves** (483 rules + 94 rows), **173 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **11526 B (~11.3 KiB)**; Cold (Tier 4) = 16N: 9232 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DvarLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DvarBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DvarLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdvar` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DvarEpochGuard`); `.vdvar` magic `"VDVAR"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16401..E16408`)
```vetra
$struct: $state_dvartree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dvartree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dvartree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dvartree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dvartree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dvartree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dvartree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dvar_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dvartree_empty;
    $transition: ($from <- &$state_dvartree_empty,          $to <- &$state_dvartree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dvartree_ingesting; }
    $transition: ($from <- &$state_dvartree_ingesting,      $to <- &$state_dvartree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dvartree_canonicalizing; }
    $transition: ($from <- &$state_dvartree_canonicalizing, $to <- &$state_dvartree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dvartree_phf_building; }
    $transition: ($from <- &$state_dvartree_phf_building,   $to <- &$state_dvartree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dvartree_frozen_ready; }
    $transition: ($from <- &$state_dvartree_empty,          $to <- &$state_dvartree_mmap_readonly,  $guard <- (vdvar_opened == true))            { $current_state <- &$state_dvartree_mmap_readonly; }
    $transition: ($from <- &$state_dvartree_mmap_readonly,  $to <- &$state_dvartree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dvartree_corrupted; }
}
$struct: DvarRuleNotFound        { u32 code <- 16401u; str error_id <- "E16401"; str head; str message; }
$struct: DvarOutsideValidity     { u32 code <- 16402u; str error_id <- "E16402"; u32 leaf; str validity_note; str message; }
$struct: DvarCatalogCorruptError { u32 code <- 16408u; str error_id <- "E16408"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DvarLeafHot, DvarBranchRecord, DvarLeafCold,
               $state_dvartree_empty, $state_dvartree_ingesting, $state_dvartree_canonicalizing, $state_dvartree_phf_building, $state_dvartree_frozen_ready, $state_dvartree_mmap_readonly, $state_dvartree_corrupted,
               DvarRuleNotFound, DvarOutsideValidity, DvarCatalogCorruptError },
    $stmac:  { dvar_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-variational-calculus.md`](./discrete-variational-calculus.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **DISCRETE ACTION AND DISCRETE EULER-LAGRANGE EQUATIONS** | 0 | 66 | 66 |
| P01.C01 | Discrete Lagrangian and Discrete Action | 0 | 16 | 16 |
| P01.C02 | Standard Discrete Lagrangians and the Maps They Generate (m = 1, L = v**2/2 - V(q), h step) | 16 | 24 | 8 |
| P01.C03 | Variational Error Analysis and the Exact Discrete Lagrangian | 24 | 33 | 9 |
| P01.C04 | Galerkin and Collocation Variational Integrators | 33 | 46 | 13 |
| P01.C05 | Discrete Field Theory and Multisymplectic Integrators | 46 | 54 | 8 |
| P01.C06 | Discrete Calculus of Variations for Sum Functionals (y_k, k = 0..N; Delta y_k = y_(k+1) - y_k) | 54 | 66 | 12 |
| **P02** | **DISCRETE NOETHER THEOREMS, MOMENTUM MAPS AND CONSERVATION LAWS** | 66 | 99 | 33 |
| P02.C01 | Discrete Noether Theorem and Momentum Maps | 66 | 76 | 10 |
| P02.C02 | Momentum Conservation in Practice (verified) | 76 | 82 | 6 |
| P02.C03 | Energy Conservation No-Go and Time-Adaptive Escapes | 82 | 87 | 5 |
| P02.C04 | Quadratic Invariants and Cooper's Theorem | 87 | 94 | 7 |
| P02.C05 | Discrete Conservation Laws for Fields | 94 | 99 | 5 |
| **P03** | **SYMPLECTIC INTEGRATORS: CONDITIONS, FAMILIES, ORDER AND LONG-TIME BEHAVIOUR** | 99 | 190 | 91 |
| P03.C01 | Symplecticity Definitions and Conditions | 99 | 112 | 13 |
| P03.C02 | Gauss-Legendre Collocation (s stages, order 2s, A-stable, symplectic, symmetric) | 112 | 124 | 12 |
| P03.C03 | Lobatto IIIA-IIIB and Other Symplectic Pairs | 124 | 131 | 7 |
| P03.C04 | Splitting and Composition Methods (separable H = T(p) + V(q)) | 131 | 147 | 16 |
| P03.C05 | Stoermer-Verlet Family Facts | 147 | 155 | 8 |
| P03.C06 | Linear Oscillator Analysis of Integrators (y'' = -w**2 y, h w = 0.1 and the stability probes; all verified) | 155 | 163 | 8 |
| P03.C07 | Measured Behaviour on the Pendulum (H = p**2/2 - cos q, q(0) = 2, p(0) = 0, h = 0.1, T = 1000 unless stated) | 163 | 173 | 10 |
| P03.C08 | Modified Hamiltonians and Backward Error Analysis | 173 | 184 | 11 |
| P03.C09 | Non-Separable and Constrained Hamiltonians | 184 | 190 | 6 |
| **P04** | **DISCRETE GRADIENT METHODS AND ENERGY-PRESERVING INTEGRATORS** | 190 | 236 | 46 |
| P04.C01 | Discrete Gradient Definitions | 190 | 197 | 7 |
| P04.C02 | Named Discrete Gradients (bar-grad H(x,y); Delta = y - x) | 197 | 203 | 6 |
| P04.C03 | Average Vector Field Method (AVF) | 203 | 213 | 10 |
| P04.C04 | Energy Dissipation, Gradient Flows and Convex Splitting | 213 | 225 | 12 |
| P04.C05 | Measured Behaviour of Discrete Gradient Methods (Henon-Heiles H = (p1**2+p2**2+q1**2+q2**2)/2 + q1**2 q2 - q2**3/3, z_0 = (0.1, 0.2, 0.3, 0.1), h = 0.1, 2000 steps) | 225 | 230 | 5 |
| P04.C06 | Kahan and Hirota-Kimura Discretisations of Quadratic Vector Fields | 230 | 234 | 4 |
| P04.C07 | Linear-Implicit Energy-Preserving Methods | 234 | 236 | 2 |
| **P05** | **DISCRETE HAMILTON-JACOBI THEORY AND GENERATING FUNCTIONS** | 236 | 247 | 11 |
| P05.C01 | Discrete Hamilton-Jacobi Equation and Generating Functions | 236 | 247 | 11 |
| **P06** | **DISCRETE MECHANICS ON LIE GROUPS, ROTATIONS AND LIE GROUP INTEGRATORS** | 247 | 281 | 34 |
| P06.C01 | Exponential and Cayley Maps on SO(3) (hat map: v -> hat(v), hat(v) w = v x w) | 247 | 254 | 7 |
| P06.C02 | Discrete Rigid Body (Moser-Veselov) | 254 | 260 | 6 |
| P06.C03 | Lie Group Integrators for Ordinary Differential Equations | 260 | 273 | 13 |
| P06.C04 | Summary Table of Lie-Group Methods (verified where marked) | 273 | 281 | 8 |
| **P07** | **SUMMATION-BY-PARTS OPERATORS, ENERGY STABILITY AND DISCRETE MAXIMUM PRINCIPLES** | 281 | 314 | 33 |
| P07.C01 | Summation-by-Parts Calculus (pointers to C01 and C04 for operator matrices and boundary conditions) | 281 | 286 | 5 |
| P07.C02 | GLL Nodes and Weights (checked against the SBP identity and by comparing with the closed forms) | 286 | 291 | 5 |
| P07.C03 | GLL Nodes, Weights and SBP Differentiation Matrices (exact or to 10 digits; checked by H D + D^T H = diag(-1,0,...,0,1)) | 291 | 296 | 5 |
| P07.C04 | Energy Methods, SAT and Stability | 296 | 305 | 9 |
| P07.C05 | Discrete Maximum Principles (DMP) (see C04 for the lattice Laplacian maximum principle) | 305 | 314 | 9 |
| **P08** | **DISCRETE OPTIMAL CONTROL, DYNAMIC PROGRAMMING AND BELLMAN EQUATIONS** | 314 | 395 | 81 |
| P08.C01 | Discrete Pontryagin Principle and Lagrange Multipliers | 314 | 325 | 11 |
| P08.C02 | Linear-Quadratic Regulator and Riccati Recursion | 325 | 338 | 13 |
| P08.C03 | Dynamic Programming and the Bellman Equation | 338 | 349 | 11 |
| P08.C04 | Markov Decision Processes: Value and Policy Iteration (verified example) | 349 | 357 | 8 |
| P08.C05 | Optimal Stopping and the Secretary Problem (exact) | 357 | 360 | 3 |
| P08.C06 | Secretary Problem Optimal Values (exact for small n, DP equals threshold rule for every n listed) | 360 | 374 | 14 |
| P08.C07 | Shortest Paths, Viterbi and Combinatorial Dynamic Programming | 374 | 382 | 8 |
| P08.C08 | Discrete Mechanics and Optimal Control (DMOC), Differential Dynamic Programming, MPC | 382 | 389 | 7 |
| P08.C09 | Discretised Hamilton-Jacobi-Bellman Equations | 389 | 395 | 6 |
| **P09** | **DISCRETE CALCULUS OF VARIATIONS ON GRAPHS** | 395 | 434 | 39 |
| P09.C01 | Dirichlet Energy, Harmonic Functions and Electrical Networks | 395 | 409 | 14 |
| P09.C02 | Total Variation, Coarea Formula and Cuts | 409 | 418 | 9 |
| P09.C03 | p-Laplacian and Other Graph Energies | 418 | 429 | 11 |
| P09.C04 | Variational Problems on Graphs: Computational Facts | 429 | 434 | 5 |
| **P10** | **ORDER THEORY, SYMMETRY AND ADJOINT METHODS FOR GEOMETRIC INTEGRATION** | 434 | 451 | 17 |
| P10.C01 | Adjoint, Symmetric and Reversible Methods | 434 | 442 | 8 |
| P10.C02 | Order Conditions, Trees and Counts | 442 | 451 | 9 |
| **P11** | **MEASURED CASE STUDIES: KEPLER, CONSTRAINED PENDULUM, SPLIT-STEP SCHRODINGER** | 451 | 467 | 16 |
| P11.C01 | Kepler Problem (a = 1, e = 0.5, GM = 1, period 2 pi; initial point at pericentre; 50 orbits) | 451 | 461 | 10 |
| P11.C02 | Constrained Pendulum with RATTLE (spherical pendulum, q in S**2, V = q_z, h = 0.05, T = 1000) | 461 | 463 | 2 |
| P11.C03 | Split-Step Fourier Method for the Cubic Nonlinear Schrodinger Equation (i u_t = -u_xx/2 + abs(u)**2 u, periodic 2 pi, 16 modes) | 463 | 467 | 4 |
| **P12** | **CONTROL-THEORETIC COMPLEMENTS: GRAMIANS, MINIMUM ENERGY, DUALITY AND STOPPING** | 467 | 481 | 14 |
| P12.C01 | Controllability, Observability and Minimum Energy | 467 | 475 | 8 |
| P12.C02 | Optimal Stopping and Sequential Decision Examples (exact) | 475 | 478 | 3 |
| P12.C03 | Energy-Preserving Collocation and Hamiltonian Boundary Value Methods | 478 | 481 | 3 |
| **P13** | **FURTHER STRUCTURE-PRESERVING FACTS: REVERSIBILITY, DISSIPATION, MAGNETIC FIELDS, EXACT CHAINS** | 481 | 507 | 26 |
| P13.C01 | Reversibility Residuals (step h = 0.2 then step -h on the pendulum from (q, p) = (1, 0.4); residual = distance from the start) | 481 | 488 | 7 |
| P13.C02 | Conformal Symplectic and Dissipative Hamiltonian Systems | 488 | 491 | 3 |
| P13.C03 | Charged Particle in a Magnetic Field (Boris Method) | 491 | 495 | 4 |
| P13.C04 | Exact Discrete Euler Equation Examples | 495 | 500 | 5 |
| P13.C05 | Time-Dependent Systems and Extended Phase Space | 500 | 503 | 3 |
| P13.C06 | Discrete Field Theory and Noether (arXiv 1709.04788 Discrete field theory: symmetries and conservation laws) | 503 | 507 | 4 |
| **P14** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE VARIATIONAL CALCULUS AND GEOMETRIC INTEGRATION** | 507 | 577 | 70 |
| P14.C01 | Diagnosis and Selection of a Structure-Preserving Method | 507 | 516 | 9 |
| P14.C02 | Projection and Relaxation Methods | 516 | 523 | 7 |
| P14.C03 | Backward Error Analysis and Modified Hamiltonians as Tools | 523 | 530 | 7 |
| P14.C04 | Implicit Solve Cost Control | 530 | 541 | 11 |
| P14.C05 | Splitting and Force-Gradient Methods beyond the Standard Sets | 541 | 547 | 6 |
| P14.C06 | Long-Time Behaviour, Rounding and Adaptivity | 547 | 554 | 7 |
| P14.C07 | Optimal Control and Dynamic Programming Fallbacks | 554 | 561 | 7 |
| P14.C08 | Graph Variational Problems: Large-Scale and Certified Methods | 561 | 570 | 9 |
| P14.C09 | Certification, Diagnostics and Validated Checks of Structure Preservation | 570 | 577 | 7 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-variational-calculus.md`, 871 lines, SHA-256 `0199ad82fa64a9f3f41fcb37c223c632f1797e3783f11d824d6cf1456837604d` |
| Table rows parsed | 94 |
| Rule lines parsed | 483 |
| **Leaves emitted below** | **577** |
| Source pipe-lines accounted for | 139 = 94 rows + 483 rule rows + 12 header rows + 12 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 577 of 577 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — DISCRETE ACTION AND DISCRETE EULER-LAGRANGE EQUATIONS  (leaves 0..65)


#### P01.C01 Discrete Lagrangian and Discrete Action  (leaves 0..15, 16 leaves)

> Scope: Discrete variational calculus and geometric integration, the discrete counterpart of the calculus of variations, Hamiltonian mechanics and optimal control: discrete Lagrangians, discrete action and discrete Euler-Lagrange equations (Legendre transforms, exact discrete Lagrangian, variational error analysis, Galerkin variational integrators, forces and constraints, discrete field theory), discrete Noether theorems and momentum maps with exact conservation statements, symplectic integrators (symplectic Runge-Kutta conditions, Gauss and Lobatto families, Stoermer-Verlet, splitting and composition coefficient tables, modified Hamiltonians and backward error analysis, long-time energy behaviour, non-separable and constrained systems), discrete gradient and energy-preserving methods (Gonzalez midpoint, Itoh-Abe, average vector field, Kahan, dissipative gradient flows, convex splitting), discrete Hamilton-Jacobi theory and generating functions, discrete mechanics on Lie groups (Moser-Veselov rigid body, exponential and Cayley maps, Lie-Euler, Runge-Kutta-Munthe-Kaas, commutator-free and Lie-Poisson methods), summation-by-parts operators and energy stability (GLL nodes, skew-symmetric splittings, SAT, discrete maximum principles), discrete optimal control (discrete Pontryagin principle, LQR and Riccati, dynamic programming and Bellman equations, Markov decision processes, optimal stopping, shortest paths, DMOC, discretised HJB), the discrete calculus of variations for sum functionals and on graphs (Dirichlet and Thomson principles, coarea formula, p-Laplacian, total variation), with a final part of fallback and approximation methods (projection, backward error and modified Hamiltonians, energy-drift bounds, implicit-solve cost control, splitting for non-separable Hamiltonians, order conditions, step-size control, structure-preserving PDE time stepping, certification).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `f7252098` | `Rule` | `Discrete Lagrangian` | `a function L_d(q_k, q_(k+1); h) on Q x Q (Q the configuration manifold, h the time step) approximating the action over one step, L_d(q_k, q_(k+1); h) ~ integral(0..h) L(q(t), q'(t)) dt along the solution with q(0) = q_k, q(h) = q_(k+1) (Marsden-West)` |
| 1 | `3f70a0ea` | `Rule` | `Discrete Action Sum: S_d(q_0, ..., q_N)` | `sum_(k=0..N-1) L_d(q_k, q_(k+1); h); a discrete trajectory is a critical point of S_d over all variations of q_1..q_(N-1) with fixed end points q_0 and q_N (discrete Hamilton principle)` |
| 2 | `ae416222` | `Rule` | `Discrete Hamilton Principle: delta S_d = 0 for all variations delta q_k (k = 1..N-1) with delta q_0 = delta q_N = 0` | `the discrete Euler-Lagrange equations D_2 L_d(q_(k-1), q_k) + D_1 L_d(q_k, q_(k+1)) = 0 for k = 1..N-1 (D_i = partial derivative with respect to the i-th slot)` |
| 3 | `2ffe79f2` | `Rule` | `Discrete Variation Computation` | `delta S_d = sum_(k=0..N-1) (D_1 L_d(q_k, q_(k+1)) delta q_k + D_2 L_d(q_k, q_(k+1)) delta q_(k+1)); summation by parts (discrete integration by parts) moves the shift onto the multiplier and leaves the boundary terms D_1 L_d(q_0,q_1) delta q_0 + D_2 L_d(q_(N-1),q_N) delta q_N` |
| 4 | `10f52513` | `Rule` | `Discrete Lagrangian with Step Dependence` | `L_d may depend on h and on the time level t_k (non-autonomous systems, variable steps h_k); the discrete Euler-Lagrange equations keep the same form with L_d(q_k, q_(k+1); h_k)` |
| 5 | `6dd24e3c` | `Rule` | `Discrete Phase Space: the discrete analogue of the tangent bundle TQ is Q x Q (pairs of consecutive points); the discrete Lagrangian flow is the map F_(L_d): Q x Q` | `Q x Q, (q_(k-1), q_k) -> (q_k, q_(k+1)) defined implicitly by the discrete Euler-Lagrange equations` |
| 6 | `7f247092` | `Rule` | `Regular Discrete Lagrangian` | `L_d is regular if the mixed Hessian D_1 D_2 L_d(q_0, q_1) is nonsingular (invertible); then the discrete Euler-Lagrange equations define q_(k+1) locally and uniquely from (q_(k-1), q_k) by the implicit function theorem` |
| 7 | `6a9ec6f5` | `Rule` | `Discrete Lagrangian and Euler-Lagrange Limit: for L_d(q_0,q_1;h) = h L((q_0+q_1)/2, (q_1-q_0)/h), letting h` | `0 in the discrete Euler-Lagrange equations (with q_k = q(k*h)) recovers the continuous Euler-Lagrange equation d/dt (dL/dv) - dL/dq = 0` |
| 8 | `a3b694b7` | `Rule` | `Discrete Lagrangian Gauge Freedom` | `L_d(q_0, q_1) and L_d(q_0, q_1) + g(q_1) - g(q_0) generate the same discrete Euler-Lagrange equations and the same discrete flow F_(L_d) (a null Lagrangian, the discrete total difference), since the added terms telescope in S_d` |
| 9 | `17dd129d` | `Rule` | `Discrete Momenta` | `the two Legendre-type transforms are p_k^- = -D_1 L_d(q_k, q_(k+1)) (momentum at the start of step k) and p_(k+1)^+ = D_2 L_d(q_k, q_(k+1)) (momentum at its end); the discrete Euler-Lagrange equations state exactly p_k^+ = p_k^-, i.e. the momentum is single-valued along a trajectory` |
| 10 | `71d0404b` | `Rule` | `Discrete Legendre Transforms: F^-L_d(q_0, q_1) = (q_0, -D_1 L_d(q_0, q_1)) and F^+L_d(q_0, q_1) = (q_1, D_2 L_d(q_0, q_1)) map Q x Q to T*Q; the Hamiltonian-side map (q_0, p_0)` | `(q_1, p_1) is F^+ composed with the inverse of F^-` |
| 11 | `44a54438` | `Rule` | `Position-Momentum Form of the Discrete Lagrangian Flow: given (q_0, p_0), solve p_0 = -D_1 L_d(q_0, q_1) for q_1 (needs regularity), then set p_1 = D_2 L_d(q_0, q_1); the map (q_0,p_0)` | `(q_1,p_1) is the discrete Hamiltonian flow \tilde F_(L_d)` |
| 12 | `536b8cfc` | `Rule` | `Equivalence of the Two Forms` | `the sequence q_k from the discrete Euler-Lagrange equations coincides with the position components of the iterates of \tilde F_(L_d) started at (q_0, -D_1 L_d(q_0, q_1))` |
| 13 | `06f8d261` | `Rule` | `Discrete Symplectic Form` | `Omega_(L_d) = D_1 D_2 L_d(q_0, q_1) dq_0 wedge dq_1 (sum over index pairs, = (F^+L_d)^* omega_can = (F^-L_d)^* omega_can); the discrete flow preserves it: (F_(L_d))^* Omega_(L_d) = Omega_(L_d)` |
| 14 | `7d7bf687` | `Rule` | `Symplecticity of Variational Integrators: the discrete Hamiltonian flow (q_0,p_0)` | `(q_1,p_1) of any L_d is a symplectic map of T*Q (preserves dq wedge dp); this follows from d(S_d) = p_N dq_N - p_0 dq_0 on solutions, whose exterior derivative gives the preservation (Marsden-West Theorem 1.3.1)` |
| 15 | `a675df1f` | `Rule` | `Discrete Lagrangian as Generating Function: L_d(q_0, q_1) is a type-1 generating function of the symplectic map (q_0,p_0)` | `(q_1,p_1): p_0 = -D_1 L_d, p_1 = D_2 L_d; every symplectic map near the identity with nonzero mixed derivative arises this way from some L_d` |


#### P01.C02 Standard Discrete Lagrangians and the Maps They Generate (m = 1, L = v**2/2 - V(q), h step)  (leaves 16..23, 8 leaves)

| ord | key | kind | expression | generated one-step map and its properties |
|---:|:---|:---|:---|:---|
| | | | **Natural-mechanical-system choices** | |
| 16 | `e4fea659` | `Row` | `h*((q_1-q_0)/h)**2/2 - h*V(q_0)` | `p_1 = p_0 - h V'(q_0), q_1 = q_0 + h p_1 (symplectic Euler, order 1; the recursion q_(k+1) - 2 q_k + q_(k-1) = -h**2 V'(q_k) is Stoermer-Verlet; checked to 1e-10 on the pendulum)` |
| 17 | `c5b5980b` | `Row` | `h*((q_1-q_0)/h)**2/2 - h*(V(q_0)+V(q_1))/2 (trapezoid)` | `velocity Verlet: p_0 = (q_1-q_0)/h + h V'(q_0)/2, p_1 = (q_1-q_0)/h - h V'(q_1)/2; order 2, symmetric; checked equal to the kick-drift-kick Verlet step to 1e-11` |
| 18 | `38fff79c` | `Row` | `h*((q_1-q_0)/h)**2/2 - h*V((q_0+q_1)/2) (midpoint)` | `order 2; p_0 = (q_1-q_0)/h + (h/2) V'((q_0+q_1)/2), p_1 = (q_1-q_0)/h - (h/2) V'((q_0+q_1)/2), hence p_1 - p_0 = -h V'(q_mid) and q_1 - q_0 = h (p_0+p_1)/2: exactly the implicit midpoint rule for q' = p, p' = -V'(q) (checked for the pendulum to 1e-10)` |
| | | | **Exact and high-order choices** | |
| 19 | `6e2d89ae` | `Row` | `exact L_d^E(q_0,q_1;h) = integral(0..h) L(q,q') dt along the true solution` | `generates the exact flow of the Hamiltonian system (the discrete Euler-Lagrange equations are then exact); not computable in closed form except for linear/special systems` |
| 20 | `21bc12ae` | `Row` | `Harmonic oscillator, L = v**2/2 - w**2 q**2/2` | `L_d^E(q_0,q_1;h) = w/(2 sin(w h)) * ((q_0**2+q_1**2) cos(w h) - 2 q_0 q_1) (verified against Simpson quadrature of the true action to 1e-16); the equations give q_(k+1) - 2 cos(w h) q_k + q_(k-1) = 0, the exact solution` |
| 21 | `ac3d97aa` | `Row` | `Free particle, L = m v**2/2` | `L_d^E = m (q_1-q_0)**2/(2 h) (exact, all h)` |
| 22 | `9e196321` | `Row` | `Particle in uniform field, L = m v**2/2 - m g q` | `L_d^E = m (q_1-q_0)**2/(2h) - m g h (q_0+q_1)/2 - m g**2 h**3/24 (exact; the constant term does not affect the equations)` |
| | | | **Quadratic-form gauge** | |
| 23 | `ad6910a3` | `Row` | `L_d + g(q_1) - g(q_0)` | `same discrete Euler-Lagrange equations and the same discrete flow for any smooth g (discrete null Lagrangian); both momenta shift: p_0 -> p_0 + g'(q_0), p_1 -> p_1 + g'(q_1) (a canonical transformation, also the discrete form of adding a total derivative)` |


#### P01.C03 Variational Error Analysis and the Exact Discrete Lagrangian  (leaves 24..32, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 24 | `772e5b01` | `Rule` | `Exact Discrete Lagrangian` | `L_d^E(q_0, q_1; h) = ext integral(0..h) L(q, q') dt over curves with q(0) = q_0, q(h) = q_1 (ext = stationary curve, local); it exists for h small enough that the boundary value problem has a unique solution (no conjugate points)` |
| 25 | `2b559a3f` | `Rule` | `Exact Discrete Lagrangian Gives the Exact Flow` | `the discrete Lagrangian flow of L_d^E is the time-h flow of the Euler-Lagrange equations, because the action of a concatenation of two exact solutions is the sum of the actions (composition property)` |
| 26 | `e42e660a` | `Rule` | `Composition Property of the Exact Discrete Lagrangian` | `L_d^E(q_0, q_2; h_1 + h_2) = ext over q_1 of [L_d^E(q_0,q_1;h_1) + L_d^E(q_1,q_2;h_2)] (checked for the oscillator to 1e-15); this is a Bellman principle of optimality for the action and links to discrete Hamilton-Jacobi theory` |
| 27 | `5e186d88` | `Rule` | `Variational Order Theorem (Marsden-West Theorem 2.3.1)` | `if L_d(q(0), q(h); h) - L_d^E(q(0), q(h); h) = O(h**(r+1)) for sufficiently smooth solutions q(t), then the discrete Hamiltonian map has order r (the map agrees with the time-h flow up to O(h**(r+1)))` |
| 28 | `2a06b94c` | `Rule` | `Order of the Standard Choices` | `L_d = h L(q_0, (q_1-q_0)/h) has order 1 (L_d error O(h**2)); trapezoid and midpoint rules for the action have order 2 (L_d error O(h**3)); measured on the oscillator along true solutions: error ratios 2**1.85-1.94, 2**3.3-3.4, 2**2.99 per halving of h (symplectic Euler form, trapezoid, midpoint)` |
| 29 | `367a350c` | `Rule` | `Variational Integrators Are Not Energy Preserving in General` | `fixed-step variational integrators conserve a modified energy up to exponentially small terms but not the Hamiltonian; see the no-go theorem (Ge-Marsden) in the Noether part` |
| 30 | `e4b6e965` | `Rule` | `Convergence Rate Equals Variational Order` | `a regular L_d of order r gives a one-step method of order r with global error O(h**r) on bounded time intervals; the same rate holds for the two-step position recursion with consistent starting values` |
| 31 | `20ee9d42` | `Rule` | `Symmetric Discrete Lagrangian Gives a Symmetric Integrator` | `if L_d(q_0, q_1; h) = L_d(q_1, q_0; h) the generated one-step map is symmetric (reversible), hence of even order; the trapezoid and midpoint discrete Lagrangians are symmetric (reversibility residual 0.0 in the table of the structure-preserving chapter) while the one-sided choice h L(q_0, (q_1-q_0)/h) is not (residual 3.5e-2 at h = 0.2)` |
| 32 | `7bef91a5` | `Rule` | `Adjoint of a Variational Integrator` | `the adjoint method has the discrete Lagrangian L_d^*(q_0, q_1; h) = L_d(q_1, q_0; h); for L_d = h((q_1-q_0)/h)**2/2 - h V(q_0) this gives the version with V(q_1), i.e. symplectic Euler with the roles of q and p exchanged (p_1 = p_0 - h V'(q_1), q_1 = q_0 + h p_0)` |


#### P01.C04 Galerkin and Collocation Variational Integrators  (leaves 33..45, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 33 | `71360b88` | `Rule` | `Galerkin Variational Integrator (Marsden-West)` | `choose an s-degree polynomial q_h(t) on [0,h] through the control points q^0 = q_0, ..., q^s = q_1 (nodes c_0..c_s) and a quadrature (b_i, c_i) of the action: L_d = h sum_i b_i L(q_h(c_i h), q_h'(c_i h)); the discrete Euler-Lagrange equations in the interior control points q^1..q^(s-1) give the integrator` |
| 34 | `59cb55b5` | `Rule` | `Gauss-Lobatto Quadrature Gives Lobatto IIIA-IIIB` | `using Lobatto nodes both as quadrature points and as control-point nodes yields the partitioned Runge-Kutta pair Lobatto IIIA-IIIB of order 2s - 2 (s = number of stages = control points)` |
| 35 | `50c48011` | `Rule` | `Gauss Quadrature with Interior Nodes Gives Gauss Collocation` | `with quadrature nodes the s Gauss points (and control points chosen accordingly) the variational integrator is the s-stage Gauss-Legendre Runge-Kutta method of order 2s when the Lagrangian is of the form kinetic minus potential` |
| 36 | `8b3f1313` | `Rule` | `Spectral Variational Integrators` | `high-degree polynomials with Gauss-Lobatto quadrature give geometric convergence for analytic Lagrangians (Hall-Leok); the cost per step is an s-point nonlinear system whose size scales with the degree` |
| 37 | `a736a775` | `Rule` | `Symmetry Inheritance of Galerkin Variational Integrators` | `if the continuous Lagrangian is invariant under a Lie group action and the control points transform by that action, every Galerkin L_d (any quadrature) is invariant, so the discrete Noether theorem gives exactly conserved momentum maps (linear and angular momentum for rotation-invariant potentials)` |
| 38 | `2b799e7f` | `Rule` | `Discrete Lagrangian from a Runge-Kutta Method` | `a symplectic partitioned Runge-Kutta method with b_i a_ij + b_j a_ji = b_i b_j is variational: its discrete Lagrangian is L_d = h sum_i b_i L(Q_i, Qdot_i) at the stages with the discrete Euler-Lagrange equations in the stage values (Sanz-Serna, Suris, Reich)` |
| 39 | `f986ca68` | `Rule` | `Equivalence Variational and Symplectic RK` | `for Lagrangians quadratic in velocity every symplectic partitioned RK method is variational and vice versa (Marsden-West Theorem 2.6.1); the correspondence is a one-to-one map of coefficient sets` |
| 40 | `8c311aa8` | `Rule` | `Lagrange-d'Alembert Principle in Discrete Form` | `with forces F, the discrete forced equations D_2 L_d(q_(k-1), q_k) + D_1 L_d(q_k, q_(k+1)) + F_d^+(q_(k-1),q_k) + F_d^-(q_k,q_(k+1)) = 0, F_d^+/- discrete force pairs approximating integral F dq over the step (Marsden-West)` |
| 41 | `08382329` | `Rule` | `Variational Integrators for Nonholonomic Systems` | `discrete Lagrange-d'Alembert with discrete constraint distributions D_d and constraint functions; the integrators preserve the discrete nonholonomic momentum when the symmetry is compatible (Cortes-Martinez, McLachlan-Perlmutter) but are not symplectic (the nonholonomic bracket is not symplectic)` |
| 42 | `342ff0cf` | `Rule` | `Holonomic Constraints` | `with constraints g(q) = 0 the augmented discrete Lagrangian L_d(q_k, q_(k+1)) - h lambda_k g(q_k)... yields SHAKE (position form) and RATTLE (velocity form); both are symplectic on the constraint manifold and second order, with exact conservation of g = 0 (up to the solver tolerance)` |
| 43 | `216e8c64` | `Rule` | `Discrete Lagrange Multipliers and RATTLE` | `RATTLE steps p_(1/2) = p_0 - (h/2) (V'(q_0) + G(q_0)^T lambda), q_1 = q_0 + h p_(1/2), g(q_1) = 0, p_1 = p_(1/2) - (h/2)(V'(q_1) + G(q_1)^T mu), G(q_1) p_1 = 0 (G = Jacobian of g); order 2, symplectic and reversible on the constraint manifold` |
| 44 | `7ed4461f` | `Rule` | `Hamilton-Pontryagin Principle` | `the variational principle S = integral [ L(q,v) + p (qdot - v) ] dt with independent q, v, p; its discretisation gives integrators that treat degenerate or singular Lagrangians and Lie groups without a separate Legendre transform (Leok-Ohsawa)` |
| 45 | `65313b47` | `Rule` | `Time-Adaptive Variational Integrators` | `making the step a dynamic variable (extended Lagrangian, Kane-Marsden-Ortiz) gives asynchronous variational integrators whose discrete energy is exactly conserved (with a modified step equation), and the method stays symplectic in the extended space` |


#### P01.C05 Discrete Field Theory and Multisymplectic Integrators  (leaves 46..53, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 46 | `3506ee02` | `Rule` | `Discrete Lagrangian Density on a Lattice` | `L_d(u_(i,j), u_(i+1,j), u_(i,j+1), u_(i+1,j+1)) on each cell of a 2D (space-time) lattice, S_d = sum over cells; critical points under compactly supported variations give the discrete field Euler-Lagrange equations (Marsden-Patrick-Shkoller)` |
| 47 | `cafe9b06` | `Rule` | `Multisymplectic Conservation Law` | `for a Lagrangian field theory with fields u(x,t) the identity d_t omega + d_x kappa = 0 holds for the presymplectic 2-forms omega, kappa evaluated on pairs of solutions of the variational equations; multisymplectic integrators satisfy the lattice version exactly (the sum of the discrete 2-forms across cell boundaries vanishes)` |
| 48 | `dce0ad92` | `Rule` | `Box Scheme as Multisymplectic Integrator` | `the Preissman box scheme applied to a first-order multisymplectic form of the wave equation conserves the discrete multisymplectic conservation law exactly and is the lattice analogue of the implicit midpoint rule (Bridges-Reich)` |
| 49 | `597d0883` | `Rule` | `Wave Equation Variational Integrator` | `S_d = sum_(i,j) dx dt [ ((u_(i,j+1)-u_(i,j))/dt)**2/2 - ((u_(i+1,j)-u_(i,j))/dx)**2/2 ] gives u_(i,j+1) - 2u_(i,j) + u_(i,j-1) = (dt/dx)**2 (u_(i+1,j) - 2u_(i,j) + u_(i-1,j)), the leapfrog scheme (second order, CFL dt <= dx)` |
| 50 | `7199ce17` | `Rule` | `Discrete Noether for Fields` | `a lattice symmetry of S_d yields a conserved discrete current obtained by summation by parts in each lattice index; see the Noether part for the cochain formulation of Discrete field theory (arXiv 1709.04788: new discrete Noether theorem, exact energy-momentum conservation for lattice electrodynamics and gauge theory)` |
| 51 | `7abdcdc8` | `Rule` | `Lattice Electrodynamics as Cochain Variational Principle` | `the discrete Maxwell action S_d = (1/2) (dA, dA) on a cochain complex gives the discrete Maxwell equations d*dA = 0 exactly, with an exactly conserved charge and the Bianchi identity dF = 0 satisfied by construction (see C05 for the complex)` |
| 52 | `de40c124` | `Rule` | `Variational Integrators for PDE as Spatial Discretisation Plus Time Variational Integrator` | `the method of lines applied to a Lagrangian PDE gives a Lagrangian ODE system (semidiscrete), then a variational time integrator yields a fully discrete multisymplectic scheme on structured grids when the spatial discretisation is itself variational` |
| 53 | `f0d2f88e` | `Rule` | `Stochastic Variational Integrators` | `for Hamiltonian systems with noise the stochastic Hamilton principle can be discretised with a stochastic discrete Lagrangian (Bou-Rabee-Owhadi and, on Lie groups, the arXiv work on variational integrators for stochastic Hamiltonian systems on Lie groups); the resulting schemes preserve the symplectic form pathwise` |


#### P01.C06 Discrete Calculus of Variations for Sum Functionals (y_k, k = 0..N; Delta y_k = y_(k+1) - y_k)  (leaves 54..65, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 54 | `2ca8c51d` | `Rule` | `Discrete Variational Problem` | `minimise J(y) = sum_(k=0..N-1) L(k, y_k, Delta y_k) over sequences with fixed y_0 and y_N; L is a function of the index, the value and the forward difference (Bohner, Kelley-Peterson, Gelfand-Fomin Chapter on difference problems)` |
| 55 | `a5c578d9` | `Rule` | `Discrete Euler Equation` | `a critical sequence satisfies L_y(k, y_k, Delta y_k) - Delta [ L_v(k-1, y_(k-1), Delta y_(k-1)) ] = 0 for k = 1..N-1, i.e. L_y(k) + L_v(k-1) - L_v(k) = 0 (v = Delta y; verified by Newton minimisation for L = sqrt(1+v**2) + 0.1 (k+1) y**2, residual 2.5e-10)` |
| 56 | `0ac9b0fc` | `Rule` | `Discrete Fundamental Lemma (du Bois-Reymond for sums)` | `if sum_(k=1..N-1) f_k eta_k = 0 for all sequences eta with eta_0 = eta_N = 0 then f_k = 0 for all k = 1..N-1 (take eta = delta sequences); the Delta analogue states that sum f_k Delta eta_k = 0 for all eta with fixed ends forces Delta f = 0, f constant` |
| 57 | `064a4c58` | `Rule` | `Discrete Euler Equation Is a Second-Order Difference Equation` | `for L_vv nonsingular the equation can be solved for y_(k+1) from (y_(k-1), y_k) (regular case); it is exactly the discrete Euler-Lagrange equation D_2 L_d + D_1 L_d = 0 for L_d(y_k, y_(k+1)) = L(k, y_k, y_(k+1) - y_k)` |
| 58 | `2e4759cf` | `Rule` | `Discrete Second Variation` | `for a critical y, delta**2 J(eta) = sum_k [ L_yy eta_k**2 + 2 L_yv eta_k Delta eta_k + L_vv (Delta eta_k)**2 ] (all evaluated on y) with eta_0 = eta_N = 0; the Hessian of J is the (N-1) x (N-1) tridiagonal symmetric matrix of this quadratic form` |
| 59 | `d8dad86a` | `Rule` | `Discrete Legendre Necessary Condition` | `for a local minimum of J at y, taking eta equal to the lattice delta at j gives L_yy(j) - 2 L_yv(j) + L_vv(j) + L_vv(j-1) >= 0 for j = 1..N-1 (all derivatives evaluated on y, index shift as in the Euler equation); positive definiteness of the whole second-variation form is the sufficient condition` |
| 60 | `42e8c659` | `Rule` | `Discrete Jacobi Condition` | `positivity of the tridiagonal Hessian is equivalent to the Jacobi accessory difference equation having no conjugate point in (0, N], i.e. a solution eta of the linearised equation with eta_0 = 0 not vanishing at a later grid point or sign change (Sturm-type argument as in C03)` |
| 61 | `066e81d9` | `Rule` | `Convex Case Gives a Unique Minimiser` | `if L(k, y, v) is jointly convex in (y, v) for every k then J is convex on the affine space of sequences with fixed ends, and a critical sequence (solution of the discrete Euler equation) is a global minimiser, unique if L is strictly convex` |
| 62 | `b02d6be7` | `Rule` | `Quadratic Case Closed Form` | `for L = (a_k (Delta y)**2 + b_k y**2)/2 the Euler equation is the tridiagonal linear system a_(k-1) Delta y_(k-1) - a_k Delta y_k + b_k y_k = 0 (discrete Sturm-Liouville equation, the matrix of C03 Jacobi type)` |
| 63 | `64fd8042` | `Rule` | `Discrete Geodesics: minimising sum_k sqrt(1 + (Delta y_k)**2) over sequences with fixed ends gives L_v = Delta y_k/sqrt(1+(Delta y_k)**2) constant, hence Delta y constant (the function t` | `t/sqrt(1+t**2) is strictly increasing): the straight lattice line (shortest polygonal graph over the grid)` |
| 64 | `ddd272b3` | `Rule` | `Discrete Natural Boundary Conditions` | `with y_N free the stationarity in y_N gives L_v(N-1, y_(N-1), Delta y_(N-1)) = 0; with y_0 free it gives L_y(0, y_0, Delta y_0) - L_v(0, y_0, Delta y_0) = 0 (boundary terms of the discrete variation formula)` |
| 65 | `ce6ecc30` | `Rule` | `Translation Invariance of Sum Functionals: if L does not depend on y (invariance under y_k` | `y_k + eps) the Euler equation reduces to L_v(k, Delta y_k) = L_v(k-1, Delta y_(k-1)), so the discrete momentum L_v is constant along a critical sequence (discrete Noether theorem for the translation symmetry)` |


### Part P02 — DISCRETE NOETHER THEOREMS, MOMENTUM MAPS AND CONSERVATION LAWS  (leaves 66..98)


#### P02.C01 Discrete Noether Theorem and Momentum Maps  (leaves 66..75, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 66 | `9732e44d` | `Rule` | `Discrete Symmetry Group Action` | `a Lie group G acts on Q (g.q); the action on Q x Q is diagonal, g.(q_0, q_1) = (g.q_0, g.q_1); L_d is G-invariant if L_d(g.q_0, g.q_1) = L_d(q_0, q_1) for all g` |
| 67 | `672d1a05` | `Rule` | `Discrete Infinitesimal Generator` | `for xi in the Lie algebra g, xi_Q(q) = d/d eps exp(eps xi).q at eps = 0 is the infinitesimal generator vector field on Q` |
| 68 | `05965804` | `Rule` | `Discrete Momentum Maps: J_(L_d)^+(q_0, q_1) . xi = <D_2 L_d(q_0, q_1), xi_Q(q_1)> and J_(L_d)^-(q_0, q_1) . xi = <-D_1 L_d(q_0, q_1), xi_Q(q_0)> (two maps Q x Q` | `g*, the end-point and start-point momenta contracted with the generator)` |
| 69 | `38a91b42` | `Rule` | `Discrete Noether Theorem (Marsden-West)` | `if L_d is G-invariant then J^+ = J^- (call it J_(L_d)), and J_(L_d)(q_k, q_(k+1)) is constant along every solution of the discrete Euler-Lagrange equations; proof: differentiate L_d(exp(eps xi).q_0, exp(eps xi).q_1) = L_d(q_0,q_1) in eps at 0 and use the equations` |
| 70 | `86a2cd6d` | `Rule` | `Discrete Noether in Hamiltonian Form: J_(L_d)(q_0, p_0) = <p_0, xi_Q(q_0)> is conserved by the discrete Hamiltonian map (q_0,p_0)` | `(q_1,p_1) when L_d is G-invariant, and it equals the continuous momentum map of the cotangent lifted action` |
| 71 | `da9d3eff` | `Rule` | `Momentum Preserved Exactly in Exact Arithmetic` | `conservation holds up to the solver tolerance of the implicit equations and to rounding error in the explicit ones; unlike energy it holds for every step size h and every system size` |
| 72 | `9a315072` | `Rule` | `Linear Momentum` | `for L_d translation invariant, L_d(q_0+a, q_1+a) = L_d(q_0,q_1) for all a in R**n, the conserved quantity is p_k = D_2 L_d(q_(k-1), q_k) = -D_1 L_d(q_k, q_(k+1)) (the full discrete momentum)` |
| 73 | `fed0e666` | `Rule` | `Angular Momentum: for L_d invariant under q` | `R q with R in SO(n) (rotation-invariant potential) the conserved discrete momentum is the antisymmetric matrix q_k p_k^T - p_k q_k^T (in 3D the vector q_k x p_k) with p_k = D_2 L_d(q_(k-1), q_k) = -D_1 L_d(q_k, q_(k+1)); this holds for every rotation-invariant L_d (Verlet, midpoint, trapezoid, Galerkin)` |
| 74 | `9296f85b` | `Rule` | `Discrete Noether for Time Translation Fails` | `L_d(q_0, q_1; h) does not depend on t for autonomous L, but the discrete time shift is not a continuous symmetry (the grid is fixed), so no Noether quantity corresponds to energy; energy is only conserved up to a modified-energy quantity (see backward error analysis)` |
| 75 | `3b5c518e` | `Rule` | `Noether Correspondence on Graphs and Lattices` | `lattice symmetries (translations, rotations of Z**d in the discrete rotation group, global gauge shifts) give conserved discrete currents for lattice Lagrangians; the conserved flux through the boundary of a region equals the change in the charge inside by summation by parts` |


#### P02.C02 Momentum Conservation in Practice (verified)  (leaves 76..81, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 76 | `6c8968f6` | `Rule` | `Verlet Conserves Angular Momentum of Central Force` | `the kick-drift-kick Verlet step (and the position Verlet recursion) conserves q x p exactly for any central force F(q) parallel to q because each kick preserves q x p (F parallel to q) and each drift preserves it ((q+h p) x p = q x p); checked for Kepler (h = 0.01, 20000 steps): change -6e-15 while the energy oscillates at the 1e-4 level` |
| 77 | `e2c8e32a` | `Rule` | `Verlet Conserves Total Momentum of Pair Forces` | `for pair forces F_i = -F_j (Newton third law) sum_i p_i is invariant under each kick and each drift (drifts translate positions only); checked for a 3-body spring chain, 5000 steps: change 1e-14` |
| 78 | `487ce271` | `Rule` | `Explicit Euler Does Not Conserve Angular Momentum` | `for central force F = f(q) q the step q' = q + h p, p' = p + h F gives q' x p' = (1 - h**2 f(q)) q x p (exact algebra: the cross terms h q x F, h p x p vanish and h**2 p x F = -h**2 f q x p), so L is multiplied by 1 + h**2 abs(f) per step for attractive forces (f < 0): explicit Euler spirals outward` |
| 79 | `e84c5d1d` | `Rule` | `Rotation-Invariant Quadratic Invariants` | `Gauss collocation and the midpoint rule conserve the angular momentum q x p of a central force exactly (it is a quadratic invariant of the Hamiltonian system, see Cooper)` |
| 80 | `c8106550` | `Rule` | `Linear Momentum for Variational Integrators on Periodic Lattices` | `for lattice Lagrangians with translation invariance, the discrete momentum sum_i p_i is conserved by every variational integrator and by every symmetric splitting that treats all particles identically` |
| 81 | `7bd98a30` | `Rule` | `Discrete Energy Is Not Noether` | `energy and the symplectic structure are conserved quantities of different type: symplecticity is exact for all variational integrators, momentum exact for G-invariant L_d, energy only approximately (exponentially long near-conservation)` |


#### P02.C03 Energy Conservation No-Go and Time-Adaptive Escapes  (leaves 82..86, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 82 | `da6ac4ac` | `Rule` | `Ge-Marsden Theorem` | `a fixed-step symplectic integrator that is also energy-preserving for every Hamiltonian (of a given class, e.g. for all smooth H on R**2n) must reproduce the exact flow up to time reparametrisation (Ge-Marsden 1988, Zhong-Marsden); in particular no Runge-Kutta method (and no variational integrator of finite order) can be both` |
| 83 | `1069932c` | `Rule` | `Energy-Momentum Methods` | `methods that conserve energy and momentum exactly (Simo-Gonzalez-Tarnow, Gonzalez discrete gradient, Lewis-Simo) give up symplecticity; for a given system they conserve both for every step size but are not covered by the symplectic backward-error theory` |
| 84 | `4dba4778` | `Rule` | `Asynchronous Variational Integrators (Lew-Marsden-Ortiz-West)` | `spatial elements advance with their own time steps (a space-time tessellation of the action); the integrators are symplectic-momentum preserving in the extended sense and have bounded energy error over exponentially long times` |
| 85 | `57873b01` | `Rule` | `Variational Integrator with Variable Time Step (Kane-Marsden-Ortiz)` | `treat the time step as a dynamic variable with an extended Lagrangian and a discrete Euler equation in the time variable, giving exact discrete energy conservation with a symplectic extended map; the physical time is obtained as a dependent variable` |
| 86 | `13c0d901` | `Rule` | `Fixed Step Needed for Long-Time Symplectic Behaviour` | `naive step-size adaptation based on the current state (h_n = h(q_n,p_n)) destroys the long-time energy behaviour of a symplectic method (Calvo-Sanz-Serna, Hairer-Soederlind); reversible step-size functions applied to symmetric methods (Stoffer, Hairer-Soederlind) and Sundman-type transformations of the Hamiltonian restore it` |


#### P02.C04 Quadratic Invariants and Cooper's Theorem  (leaves 87..93, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 87 | `c11cc1c1` | `Rule` | `Cooper Theorem` | `a Runge-Kutta method with coefficients (A, b) conserves every quadratic invariant y^T C y (C symmetric) of every ODE y' = f(y) that has one iff M = diag(b) A + A^T diag(b) - b b^T = 0 (algebraic stability matrix zero); the same condition is the symplecticity condition` |
| 88 | `1bc8b3f3` | `Rule` | `Partitioned Cooper Condition` | `for a PRK method with b = bhat and b_i ahat_ij + b_j a_ji = b_i b_j every quadratic invariant of the form q^T C p of a partitioned system is conserved, in addition to symplecticity (the same condition)` |
| 89 | `1aea061a` | `Rule` | `Gauss Methods Conserve Quadratic Invariants` | `Gauss-Legendre s stages: M = 0 (verified exactly for s = 1..5, entries 0 to 6e-16); so the oscillator invariant p**2 + q**2 is conserved to roundoff by midpoint and Gauss methods of any order` |
| 90 | `1ec2a2e6` | `Rule` | `Rigid-Body Quadratic Invariants` | `Euler equations m' = m x I**(-1) m have the quadratic invariants m.m and m.I**(-1) m; Gauss and midpoint methods conserve both exactly while explicit RK drift (RK4: 3.7e-9 in m.m after 2000 steps of size 0.1; Lie-Euler conserves m.m to 4e-16 but not the energy: change 0.18)` |
| 91 | `695eded5` | `Rule` | `Linear Invariants Are Conserved by All RK Methods` | `if d^T y is constant for the ODE then d^T y_n is constant for any RK method and any linear multistep method with sum b_i = 1 (consistency)` |
| 92 | `42196d9c` | `Rule` | `Radau and Lobatto IIIA Do Not Conserve Quadratic Invariants` | `M = diag(b) A + A^T diag(b) - b b^T has largest entry 0.0625 for two-stage Radau IIA (checked) and 0.0278 for three-stage Lobatto IIIA (checked), so neither is symplectic nor conserves y^T C y` |
| 93 | `37ea8f92` | `Rule` | `Algebraic Stability` | `a RK method with b_i >= 0 and M positive semidefinite is B-stable (contractive for dissipative problems, Burrage-Butcher); Gauss, Radau IA/IIA, Lobatto IIIC are algebraically stable, Lobatto IIIA is not` |


#### P02.C05 Discrete Conservation Laws for Fields  (leaves 94..98, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 94 | `951c7c3e` | `Rule` | `Discrete Divergence Form` | `a lattice conservation law reads (rho_i^(n+1) - rho_i^n)/dt + (F_(i+1/2) - F_(i-1/2))/dx = 0 and gives exact conservation of sum_i rho_i dx for periodic or no-flux boundaries; every flux-form scheme is conservative in this sense` |
| 95 | `9f603896` | `Rule` | `Discrete Energy Conservation for the Wave Equation` | `for the leapfrog scheme u_i^(n+1) - 2u_i^n + u_i^(n-1) = nu**2 (u_(i+1)^n - 2u_i^n + u_(i-1)^n) the quantity E^n = sum_i [ ((u_i^(n+1)-u_i^n)/dt)**2 + (c**2) (u_(i+1)^n - u_i^n)(u_(i+1)^(n+1) - u_i^(n+1))/dx**2 ] is exactly conserved on a periodic lattice (nu = c dt/dx)` |
| 96 | `741480c6` | `Rule` | `Energy-Conserving Skew-Symmetric Form` | `for u_t + u u_x = 0 the semidiscrete form u_t = -(1/3)(D(u**2) + u D u) with D skew-symmetric (periodic central difference) satisfies sum u_i (rhs)_i = 0 exactly (checked: 6e-18; the conservative form -D(u**2)/2 gives -0.20 on the same random data, aliasing error); the implicit midpoint rule in time conserves sum u_i**2 to 9e-16 over 200 steps` |
| 97 | `8d5c7fda` | `Rule` | `Entropy Stable Flux Differencing` | `Tadmor's condition (v_(i+1) - v_i)^T F*_(i+1/2) = psi_(i+1) - psi_i with entropy variables v and potential psi gives a semidiscrete entropy-conservative flux; adding dissipation proportional to jumps of v gives entropy stability, and the SBP version needs only the SBP property (see the SBP part)` |
| 98 | `ce470ffd` | `Rule` | `Discrete Gauss and Charge Conservation` | `Yee-type schemes conserve div B = 0 and the discrete Gauss law exactly for all steps because curl and div are exact complexes (div curl = 0 as matrices, C05); the discrete charge is conserved by a variational (charge-conserving) current deposition` |


### Part P03 — SYMPLECTIC INTEGRATORS: CONDITIONS, FAMILIES, ORDER AND LONG-TIME BEHAVIOUR  (leaves 99..189)


#### P03.C01 Symplecticity Definitions and Conditions  (leaves 99..111, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 99 | `7b09bbfe` | `Rule` | `Symplectic Map` | `a diffeomorphism phi on R**(2n) is symplectic if phi'(z)^T J phi'(z) = J with J = [[0, I],[-I, 0]]; equivalently it preserves the 2-form dq wedge dp and all Poincare integral invariants` |
| 100 | `b8d0d57d` | `Rule` | `Flow of a Hamiltonian System Is Symplectic` | `if z' = J grad H(z) with H smooth then the flow phi_t is symplectic for all t (Poincare); for n = 1 this is area preservation, the Jacobian determinant is 1` |
| 101 | `c80f9c79` | `Rule` | `Symplectic Method` | `a one-step method z_(n+1) = Phi_h(z_n) is symplectic if Phi_h is symplectic for every Hamiltonian H and every h small enough (a property of the method, not of a given problem)` |
| 102 | `d2051ae0` | `Rule` | `Area Preservation in One Degree of Freedom` | `for n = 1 a method is symplectic iff det(d z_(n+1)/d z_n) = 1; measured on the pendulum at h = 0.2: \|det - 1\| < 3e-10 (finite-difference noise) for symplectic Euler, Verlet, midpoint, Gauss 2, Forest-Ruth, Suzuki 4, Yoshida 6; 6.5e-8 for RK4 and 2.2e-2 for explicit Euler` |
| 103 | `9029ce81` | `Rule` | `Explicit Euler Determinant` | `for the harmonic oscillator, explicit Euler has Jacobian determinant 1 + (h w)**2 per step (areas grow), implicit Euler 1/(1 + (h w)**2) (areas shrink); symplectic Euler has determinant exactly 1` |
| 104 | `43974b16` | `Rule` | `Symplectic Runge-Kutta Condition (Lasagni, Sanz-Serna, Suris)` | `a RK method (A, b) is symplectic for all Hamiltonian systems if b_i a_ij + b_j a_ji = b_i b_j for all i, j (M = 0), and this is necessary for irreducible methods` |
| 105 | `8af0290b` | `Rule` | `Symplectic Partitioned Runge-Kutta Condition` | `a PRK method with tableaux (A, b) for q and (Ahat, bhat) for p is symplectic if b_i = bhat_i and b_i ahat_ij + b_j a_ji = b_i b_j for all i, j (Sanz-Serna, Suris)` |
| 106 | `dbe9cff1` | `Rule` | `Explicit RK Methods Are Never Symplectic` | `M_ii = -b_i**2 + 2 b_i a_ii with a_ii = 0 for explicit methods gives M_ii = -b_i**2 <= 0, and M = 0 forces all b_i = 0, a contradiction with consistency` |
| 107 | `8ac5baa9` | `Rule` | `Symplectic Euler` | `p_(n+1) = p_n - h H_q(p_(n+1), q_n), q_(n+1) = q_n + h H_p(p_(n+1), q_n) (explicit for H = T(p) + V(q)); order 1, symplectic, with the adjoint (q first then p) also symplectic; the two are the Lie-Trotter splittings of T and V` |
| 108 | `f1ba14ae` | `Rule` | `Symplectic Euler Conserved Quadratic Form for the Oscillator` | `for H = p**2/2 + w**2 q**2/2 the step matrix has determinant 1 and trace 2 - (h w)**2; the quadratic form p**2/2 + w**2 q**2/2 - (h w**2/2) q p is conserved exactly (stable iff h w < 2)` |
| 109 | `a65b0f70` | `Rule` | `Stoermer-Verlet Method` | `kick-drift-kick p_(1/2) = p_n - (h/2) V'(q_n), q_(n+1) = q_n + h T'(p_(1/2)), p_(n+1) = p_(1/2) - (h/2) V'(q_(n+1)); order 2, symplectic, symmetric (time reversible); one force evaluation per step (reusing the last kick)` |
| 110 | `333032ec` | `Rule` | `Implicit Midpoint Rule` | `z_(n+1) = z_n + h J grad H((z_n + z_(n+1))/2); order 2, symplectic, symmetric, conserves all quadratic invariants and linear invariants; works for non-separable H; cost per step is one implicit nonlinear system (dimension 2n)` |
| 111 | `09bbb8fa` | `Rule` | `Symplectic Is Preserved Under Composition: the composition of symplectic maps is symplectic, and so is the adjoint (inverse with h` | `-h) of a symplectic method; this is why composition and splitting methods are symplectic by construction` |


#### P03.C02 Gauss-Legendre Collocation (s stages, order 2s, A-stable, symplectic, symmetric)  (leaves 112..123, 12 leaves)

| ord | key | kind | expression | tableau data (c = nodes, b = weights) and verified properties |
|---:|:---|:---|:---|:---|
| | | | **Nodes and weights, computed and checked** | |
| 112 | `dcdb5e86` | `Row` | `Gauss-Legendre s = 1 (implicit midpoint)` | `order 2; c = 1/2; b = 1; M = 0` |
| 113 | `def82719` | `Row` | `Gauss-Legendre s = 2` | `order 4; c = 1/2 -+ sqrt(3)/6 = 0.2113248654, 0.7886751346; b = 1/2, 1/2; A = [[1/4, 1/4 - sqrt(3)/6],[1/4 + sqrt(3)/6, 1/4]]; M = 0` |
| 114 | `ddf82586` | `Row` | `Gauss-Legendre s = 3` | `order 6; c = 1/2 - sqrt(15)/10, 1/2, 1/2 + sqrt(15)/10 = 0.1127016654, 0.5, 0.8872983346; b = 5/18, 4/9, 5/18; a_11 = 5/36, a_12 = 2/9 - sqrt(15)/15, a_13 = 5/36 - sqrt(15)/30, a_21 = 5/36 + sqrt(15)/24, a_32 = 2/9 + sqrt(15)/15 (all verified to 1e-16); M = 0 to 8e-17` |
| 115 | `e0f82a3f` | `Row` | `Gauss-Legendre s = 4` | `order 8; c = 0.0694318442, 0.3300094782, 0.6699905218, 0.9305681558; b = 0.1739274226, 0.3260725774, 0.3260725774, 0.1739274226; M = 0 to 6e-16` |
| 116 | `dff828ac` | `Row` | `Gauss-Legendre s = 5` | `order 10; c = 0.0469100770, 0.2307653449, 0.5, 0.7692346551, 0.9530899230; b = 0.1184634425, 0.2393143352, 0.2844444444, 0.2393143352, 0.1184634425; M = 0 to 4e-16` |
| | | | **Structural properties (verified for s = 1..5)** | |
| 117 | `166f272f` | `Row` | `quadrature order` | `sum_i b_i c_i**(k-1) = 1/k for k = 1..2s (and fails for k = 2s+1): order 2s` |
| 118 | `c9f1b60e` | `Row` | `simplifying assumptions` | `C(s): sum_j a_ij c_j**(k-1) = c_i**k / k for k <= s (row sums a_ij = c_i verified to 1e-16); B(2s), D(s) hold` |
| 119 | `488fc0d0` | `Row` | `stability function` | `R(z) = diagonal (s,s) Pade approximant of e**z; abs(R(i y)) = 1 for real y, A-stable, R(inf) = (-1)**s (no damping of stiff modes)` |
| 120 | `364c59bf` | `Row` | `stage order` | `s (the internal stages are accurate only to order s: order reduction for stiff problems and DAEs)` |
| 121 | `f894b1fd` | `Row` | `cost per step` | `s*n unknowns (n = system dimension); with the transformed simplified Newton iteration (diagonalise A, real and complex-pair blocks of size n) one LU factorisation of up to s complex blocks per Jacobian refresh, about s times the cost of an implicit Euler step` |
| | | | **Order and measured error on the pendulum (h = 0.1 and 0.05, T = 1)** | |
| 122 | `786d2bf9` | `Row` | `Gauss 2 (midpoint stage), measured order` | `4.0008 (errors 7.7e-8, 4.8e-9); symplectic and exactly reversible` |
| 123 | `0ef686cc` | `Row` | `Implicit midpoint (s = 1), measured order` | `1.9994 (errors 4.6e-4, 1.15e-4)` |


#### P03.C03 Lobatto IIIA-IIIB and Other Symplectic Pairs  (leaves 124..130, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 124 | `5d27b5e0` | `Rule` | `Lobatto IIIA-IIIB Pair` | `the partitioned method with the Lobatto IIIA tableau for q and Lobatto IIIB for p has order 2s - 2, is symplectic (b_i a_ij + b_j ahat_ji = b_i b_j verified exactly for s = 2 and 3, residual below 1.4e-17) and is explicit for separable Hamiltonians when the first stage is trivial; for s = 2 it is the Stoermer-Verlet method` |
| 125 | `03450cf8` | `Rule` | `Lobatto IIIA s = 2 and IIIB s = 2 Tableaux` | `IIIA: A = [[0, 0],[1/2, 1/2]], b = (1/2, 1/2); IIIB: Ahat = [[1/2, 0],[1/2, 0]], bhat = (1/2, 1/2); the pair is the velocity-Verlet / trapezoid-rule discrete Lagrangian` |
| 126 | `56cc3cc8` | `Rule` | `Lobatto IIIA s = 3 and IIIB s = 3 Tableaux` | `IIIA: A = [[0,0,0],[5/24, 1/3, -1/24],[1/6, 2/3, 1/6]], b = (1/6, 2/3, 1/6); IIIB: Ahat = [[1/6, -1/6, 0],[1/6, 1/3, 0],[1/6, 5/6, 0]]; order 4 for the pair (symplectic, 1e-17), each member alone has order 2s - 2 = 4 but IIIA alone is not symplectic (M = 0.0278 nonzero)` |
| 127 | `20c7a235` | `Rule` | `Radau IIA Is Not Symplectic` | `two-stage Radau IIA, A = [[5/12, -1/12],[3/4, 1/4]], b = (3/4, 1/4): M = 0.0625 (checked), so the method is L-stable and algebraically stable but dissipative, not conservative` |
| 128 | `ffaa27bb` | `Rule` | `Symplectic Partitioned RK for Separable Hamiltonians` | `explicit methods exist (Verlet, Ruth, Forest-Ruth, Yoshida) because the p-stage uses only q and the q-stage uses only p; they are splitting methods in disguise (Sanz-Serna 1992)` |
| 129 | `039cda19` | `Rule` | `Runge-Kutta-Nystroem Symplectic Methods` | `for q'' = f(q) the composition methods above are symplectic RKN methods; the Forest-Ruth/Okunbor-Skeel order-4 method needs 3 force evaluations, and optimised order-4 methods of Blanes-Moan type reach smaller error constants with more stages` |
| 130 | `0908321d` | `Rule` | `Generating-Function Symplectic Methods (Feng Kang)` | `truncating the Hamilton-Jacobi power series of the type-2 generating function S(q, P; h) = q.P + h H(q, P) + O(h**2) yields symplectic methods of any order, implicit in the new momentum P and requiring higher derivatives of H` |


#### P03.C04 Splitting and Composition Methods (separable H = T(p) + V(q))  (leaves 131..146, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 131 | `bc2e9abd` | `Rule` | `Operator Splitting Formulation` | `exp(h(D_T + D_V)) is approximated by products of exp(a_i h D_T) and exp(b_i h D_V); D_T**2 z = 0 and D_V**2 z = 0 hold for z = (q,p), so exp(a D_T) is the drift (q += a T'(p)) and exp(b D_V) the kick (p -= b V'(q)) (exactly computable maps)` |
| 132 | `0f39c8ac` | `Rule` | `Lie-Trotter Splitting` | `exp(h D_V) exp(h D_T) (order 1) is the symplectic Euler method; its adjoint exp(h D_T) exp(h D_V) is the other order-1 variant` |
| 133 | `649ad4cc` | `Rule` | `Strang Splitting` | `S(h) = exp(h D_V/2) exp(h D_T) exp(h D_V/2) is order 2, symmetric, and equals the kick-drift-kick Verlet method; the dual drift-kick-drift version is the position Verlet method` |
| 134 | `3d541841` | `Rule` | `BCH Expansion of Strang Splitting` | `for S(h) = exp(hB/2) exp(hA) exp(hB/2) one has log S(h) = h(A+B) + h**3 ( [A,[A,B]]/12 - [B,[B,A]]/24 ) + O(h**5) with [X,Y] = XY - YX (checked on random 3 x 3 matrices: the error with this truncation falls by 32 per halving of h, the swapped assignment of the two commutators only by 8)` |
| 135 | `e1de186f` | `Rule` | `Symmetric Composition Method` | `Psi_h = S(gamma_1 h) S(gamma_2 h) ... S(gamma_s h) with a symmetric second-order S and gamma_(s+1-i) = gamma_i, sum gamma_i = 1; order 4 requires sum gamma_i**3 = 0 (and order 6 more conditions)` |
| 136 | `3cf4a3a0` | `Rule` | `Triple Jump (Creutz-Gocksch, Yoshida, Suzuki)` | `Psi_h^(p+2) = Psi_(g1 h) Psi_(g2 h) Psi_(g1 h) with g1 = 1/(2 - 2**(1/(p+1))), g2 = -2**(1/(p+1)) / (2 - 2**(1/(p+1))) lifts an order p symmetric method to order p + 2; for p = 2: g1 = 1.3512071919596578, g2 = -1.7024143839193153 (sum 1, sum of cubes 0)` |
| 137 | `61c2bae6` | `Rule` | `Forest-Ruth Fourth-Order Method (published 1990)` | `the triple jump on Verlet: c_1 = c_4 = 1/(2(2 - 2**(1/3))) = 0.6756035959798289, c_2 = c_3 = (1 - 2**(1/3))/(2(2 - 2**(1/3))) = -0.1756035959798288, d_1 = d_3 = 1/(2 - 2**(1/3)) = 1.3512071919596578, d_2 = -2**(1/3)/(2 - 2**(1/3)) = -1.7024143839193153, d_4 = 0; 3 force evaluations per step, measured order 4.002 on the pendulum` |
| 138 | `e9622f37` | `Rule` | `Ruth Third-Order Method (1983)` | `c = (7/24, 3/4, -1/24), d = (2/3, -2/3, 1); 3 stages, order 3, symplectic but not symmetric; measured order 2.988 on the pendulum` |
| 139 | `74a29a2a` | `Rule` | `Suzuki Fractal Fourth-Order Composition` | `five Verlet substeps with weights s, s, 1 - 4 s, s, s, s = 1/(4 - 4**(1/3)) = 0.4144907717943757 (central weight -0.6579630871775028); 5 force evaluations (4 effective with FSAL reuse), measured order 4.0002, smaller error constant than the triple jump in the test` |
| 140 | `32e94625` | `Rule` | `Yoshida Sixth-Order Composition (solution A of Yoshida 1990)` | `symmetric sequence of 7 Verlet substeps with weights w_3, w_2, w_1, w_0, w_1, w_2, w_3, w_1 = -1.17767998417887, w_2 = 0.235573213359357, w_3 = 0.784513610477560, w_0 = 1 - 2(w_1 + w_2 + w_3) = 1.3151863206839063; measured order 5.998 on the pendulum, energy fluctuation 1e-8 at h = 0.1 over T = 1000` |
| 141 | `9c2a81a4` | `Rule` | `Yoshida Eighth-Order Composition (solution D)` | `15 Verlet substeps with weights w_1..w_7 = 0.311790812418427, -1.55946803821447, -1.67896928259640, 1.66335809963315, -1.06458714789183, 1.36934946416871, 0.629030650210433 (and w_0 = 1 - 2 sum w_i = 1.65899088454396); measured order 7.98` |
| 142 | `950bd6eb` | `Rule` | `Optimised Splitting Methods` | `Blanes-Moan (2002), McLachlan (1995) and Kahan-Li families minimise the leading error coefficient for a given number of substeps and order; compare candidates by the error constants of the leading error terms at equal cost per unit time (the triple jump and Suzuki sequences have comparatively large constants)` |
| 143 | `58d975f6` | `Rule` | `Substeps versus Order` | `iterating the triple jump on Verlet gives 3 substeps for order 4, 9 for order 6 and 27 for order 8; optimised sequences are shorter (Yoshida 6 uses 7, Yoshida 8 uses 15); each substep is one force evaluation (the last kick of one substep and first of the next merge, so about s + 1 force evaluations per step for s substeps)` |
| 144 | `1b51f21d` | `Rule` | `Negative Substeps Warning` | `a splitting or composition method of order > 2 with real coefficients must contain negative weights (Sheng, Suzuki), so it cannot be applied to dissipative parts (negative time steps of a parabolic flow are unstable); complex coefficients with positive real part (Castella-Chartier-Descombes-Vilmart) or order <= 2 are used there` |
| 145 | `91481975` | `Rule` | `Splitting for H = T(p) + V(q) + W(q,p) with Three Exactly Solvable Parts` | `Strang-type palindromic compositions exp(a D_1/2) exp(b D_2/2) exp(c D_3) exp(b D_2/2) exp(a D_1/2) have order 2 and are symplectic when each flow is Hamiltonian (e.g. Kepler plus perturbation: Wisdom-Holman method)` |
| 146 | `c04dffda` | `Rule` | `Wisdom-Holman Map` | `for H = H_Kepler + eps H_pert the Strang splitting with the exactly solved Kepler flow has error O(eps h**2) rather than O(h**2) (small perturbations integrate with large steps), symplectic and used in N-body planetary dynamics (Wisdom-Holman 1991)` |


#### P03.C05 Stoermer-Verlet Family Facts  (leaves 147..154, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 147 | `54b11308` | `Rule` | `Verlet Position Recursion` | `x_(n+1) = 2 x_n - x_(n-1) + h**2 A(x_n) (acceleration A) is the central difference scheme; local truncation error O(h**4) (odd terms cancel), global error O(h**2); it is the Euler-Lagrange equation of the discrete Lagrangian h((x_(n+1)-x_n)/h)**2/2 - h V(x_n)` |
| 148 | `4fccd14c` | `Rule` | `Velocity Verlet` | `x_(n+1) = x_n + h v_n + h**2 A(x_n)/2, v_(n+1) = v_n + h (A(x_n) + A(x_(n+1)))/2; equivalent to kick-drift-kick; velocity is second-order accurate and needs one new force per step` |
| 149 | `1a04809f` | `Rule` | `Leapfrog (Staggered Velocity)` | `v_(n+1/2) = v_(n-1/2) + h A(x_n), x_(n+1) = x_n + h v_(n+1/2); equivalent to Verlet with velocities defined at half steps; the half-step kick form needs the initial half-step start (Euler half step, local error O(h**3) once)` |
| 150 | `480aa3cd` | `Rule` | `Verlet Time Reversibility` | `replacing h by -h returns the initial point exactly (in exact arithmetic) since the method is symmetric; also true for implicit midpoint and Gauss methods` |
| 151 | `fed7f402` | `Rule` | `Verlet Phase and Amplitude on the Oscillator` | `x_(n+1) - 2 (1 - (h w)**2/2) x_n + x_(n-1) = 0 gives x_n = cos(n theta) with theta = 2 arcsin(h w/2); relative phase error theta/(h w) - 1 = (h w)**2/24 + ... (0.01072 vs (hw)**2/24 = 0.01042 at h w = 0.5); amplitude exact (modulus 1 eigenvalues) for h w < 2` |
| 152 | `8e3b17b1` | `Rule` | `Verlet Stability Limit` | `h w < 2 for the harmonic oscillator (at h w = 2 the roots coincide at -1, secular growth; for h w > 2 one root exceeds 1 in modulus: energy 4e76 after 200 steps at h w = 2.05); the numerical rotation angle is theta = 2 arcsin(h w/2), so a resonance m*theta = 2 pi k occurs at h w = 2 sin(pi k/m): m = 4 gives sqrt(2) (the practical limit h < sqrt(2)/w quoted for molecular dynamics) and m = 3 gives sqrt(3)` |
| 153 | `0577efa1` | `Rule` | `Verlet Constant of Motion for Linear Force` | `for a = -w**2 x the quantity E~ = v**2/2 + (w**2/2)(1 - w**2 h**2/4) x**2 is conserved exactly by the kick-drift-kick step with v at integer steps (verified over 10**4 steps at h w = 0.52 to 2e-15), a modified energy whose deviation from H is O(h**2)` |
| 154 | `2d7b47f8` | `Rule` | `Verlet for Constrained Systems` | `SHAKE solves the quadratic constraint equations with Newton or iterative relaxation (cost O(number of constraints) per iteration); RATTLE adds velocity constraints; both symplectic on the constraint manifold with order 2` |


#### P03.C06 Linear Oscillator Analysis of Integrators (y'' = -w**2 y, h w = 0.1 and the stability probes; all verified)  (leaves 155..162, 8 leaves)

| ord | key | kind | expression | exact properties on the harmonic oscillator |
|---:|:---|:---|:---|:---|
| | | | **Eigenvalue modulus per step** | |
| 155 | `1318fa4e` | `Row` | `explicit Euler` | `amplitude factor sqrt(1 + (h w)**2) per step, unconditionally unstable (energy 1e16 after 4000 steps at h w = 0.1)` |
| 156 | `af90a88f` | `Row` | `implicit Euler` | `amplitude factor 1/sqrt(1 + (h w)**2): numerical damping (energy 0.495 after 4000 steps at h w = 0.1)` |
| 157 | `b9f3f149` | `Row` | `symplectic Euler` | `modulus 1 and conserved quadratic form for h w < 2, unstable for h w > 2 (energy 2e78 after 200 steps at h w = 2.05); near the limit the energy oscillation is large: max energy 100 for E_0 = 0.5 at h w = 1.99` |
| 158 | `b1756a25` | `Row` | `Stoermer-Verlet` | `modulus 1 for h w < 2 (double root -1 with linear growth at h w = 2); the modified quadratic form is conserved exactly; energy oscillation O((h w)**2)` |
| 159 | `56f837ba` | `Row` | `implicit midpoint` | `modulus 1 for every h (Cayley transform of the generator): energy 0.5 at h w = 0.1, 1.99 and 2.05; no stability limit but phase error` |
| | | | **Phase error per unit time** | |
| 160 | `63c94931` | `Row` | `midpoint` | `step angle theta = 2 arctan(h w/2) (Cayley transform), numerical frequency (2/h) arctan(h w/2): relative phase error -(h w)**2/12 + ... (numerical wave slower than exact)` |
| 161 | `77d0012b` | `Row` | `Verlet` | `numerical frequency (2/h) arcsin(h w/2): relative error +(h w)**2/24 (faster than exact)` |
| 162 | `b63ed997` | `Row` | `Gauss s` | `relative phase error of order (h w)**(2s) (R(z) is the diagonal Pade approximant, so the local phase error is O((h w)**(2s+1)) per step)` |


#### P03.C07 Measured Behaviour on the Pendulum (H = p**2/2 - cos q, q(0) = 2, p(0) = 0, h = 0.1, T = 1000 unless stated)  (leaves 163..172, 10 leaves)

| ord | key | kind | expression | measured maximum energy error |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 163 | `1318fa4e` | `Row` | `explicit Euler` | `48.3 (energy grows exponentially, 10**4 steps)` |
| 164 | `b9f3f149` | `Row` | `symplectic Euler` | `6.0e-2 (bounded, O(h))` |
| 165 | `b1756a25` | `Row` | `Stoermer-Verlet` | `2.7e-3 (bounded, O(h**2))` |
| 166 | `e7f1c7aa` | `Row` | `RK4` | `1.0e-4 at T = 1e3 but growing linearly: dH = -1.0e-3 at T = 1e4 and -2.0e-3 at T = 2e4 (secular drift)` |
| 167 | `56f837ba` | `Row` | `implicit midpoint` | `8.4e-4 (bounded, O(h**2))` |
| 168 | `753e7344` | `Row` | `Gauss 2` | `2.3e-7 (bounded, O(h**4))` |
| 169 | `a6853102` | `Row` | `Forest-Ruth` | `1.1e-5 (bounded)` |
| 170 | `e9c08b5c` | `Row` | `Yoshida 6` | `1.1e-8 (bounded)` |
| 171 | `05ad591f` | `Row` | `Stoermer-Verlet at T = 1e3, 1e4, 2e4` | `energy error -2.1e-3, +5.9e-5, -2.6e-3 (no drift: bounded fluctuation)` |
| 172 | `8ef4893b` | `Row` | `Projected RK4 (orthogonal projection onto H = H_0)` | `1.7e-16 at T = 1000, order 3.97 (errors 6.4e-7, 4.0e-8 at h = 0.1, 0.05) versus 3.99 unprojected: projection keeps the order but destroys symplecticity` |


#### P03.C08 Modified Hamiltonians and Backward Error Analysis  (leaves 173..183, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 173 | `58b5a3b0` | `Rule` | `Backward Error Analysis` | `the numerical map Phi_h of a method of order p is, up to terms O(h**N), the exact time-h flow of a modified ODE z' = f(z) + h**p f_(p+1)(z) + h**(p+1) f_(p+2)(z) + ... (formal series, generally divergent)` |
| 174 | `8c13971c` | `Rule` | `Modified Equation Is Hamiltonian for Symplectic Methods` | `if Phi_h is symplectic and H is analytic then the modified vector field is Hamiltonian, H~ = H + h**p H_(p+1) + h**(p+1) H_(p+2) + ... (Hairer-Lubich-Wanner Chapter IX); truncating at N terms gives H~_N conserved up to O(h**(N+... ))` |
| 175 | `19c3e07a` | `Rule` | `Modified Hamiltonian of Stoermer-Verlet (kick-drift-kick, H = p**2/2 + V(q))` | `H~ = H + h**2 ( V''(q) p**2/12 - V'(q)**2/24 ) + O(h**4); verified on the pendulum: spread of H~ over T = 20 falls by a factor 16.0 when h is halved (spread of H falls by 4)` |
| 176 | `e6f47c3a` | `Rule` | `Modified Hamiltonian of Symplectic Euler (p updated first with V'(q_n), then q with the new p)` | `H~ = H - (h/2) V'(q) p + (h**2/12) (V'(q)**2 + V''(q) p**2) + O(h**3); verified: spread of H - h V' p/2 falls by 4.0 and with the h**2 term by 8.0 per halving (the opposite sign of the h term gives no decay)` |
| 177 | `191e40c0` | `Rule` | `Exact Modified Quantity for Linear Problems` | `Verlet applied to H = p**2/2 + w**2 q**2/2 conserves E~ = p**2/2 + (w**2/2)(1 - (h w)**2/4) q**2 exactly (no truncation); a symplectic Euler version conserves p**2/2 + w**2 q**2/2 - (h w**2/2) q p exactly` |
| 178 | `e6d62e08` | `Rule` | `Long-Time Energy Bound (Benettin-Giorgilli, Hairer-Lubich, Reich)` | `for a symplectic method of order p applied to analytic H, truncating the modified series at optimal N ~ 1/h gives H~_N conserved over time exp(c/h) up to O(exp(-c/h)); consequently the energy error is O(h**p) over exponentially long time intervals` |
| 179 | `02d86c5b` | `Rule` | `Energy Error Bound over Long Times` | `for a symplectic method of order p, analytic H and compact energy level sets, H(z_n) - H(z_0) = O(h**p) for n h <= exp(c/h) with c depending on the method and the analyticity of H (Hairer-Lubich-Wanner, chapter on backward error analysis)` |
| 180 | `1de915e1` | `Rule` | `KAM Setting and Linear Error Growth` | `for integrable Hamiltonian systems and symplectic methods (with non-resonant step size) the global error grows linearly, O(t h**p), versus O(t**2 h**p) for non-symplectic methods, and the action variables are conserved up to O(h**p) over exponentially long times (Hairer-Lubich-Wanner, KAM chapter)` |
| 181 | `85f2fb58` | `Rule` | `Resonances and Step-Size Restrictions` | `the modified-Hamiltonian expansion fails when h times a frequency of the system is near a rational multiple of 2 pi (small denominators), producing numerical parametric resonance and energy blow-up for nonlinear problems; choose h so that h w_max stays below the lowest resonance (sqrt(2) for Verlet)` |
| 182 | `b2ce7b87` | `Rule` | `Non-Symplectic Methods Drift` | `for a non-symplectic method (Euler, RK4) the energy changes linearly or exponentially in time; measured: RK4 dH = -1.0e-3 at T = 1e4, -2.0e-3 at T = 2e4 (secular), versus bounded Verlet fluctuation` |
| 183 | `e23ac41d` | `Rule` | `Reversible Methods Share Near-Conservation` | `symmetric (reversible) methods applied to reversible integrable systems also conserve first integrals up to O(h**p) over long times (reversible KAM theory in Hairer-Lubich-Wanner), though they are not symplectic` |


#### P03.C09 Non-Separable and Constrained Hamiltonians  (leaves 184..189, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 184 | `eebd5e4a` | `Rule` | `Symplectic Methods for Non-Separable H` | `implicit midpoint and Gauss methods are symplectic for all H; explicit splitting is not available directly; the generalised leapfrog (Hairer-Lubich-Wanner Chapter VI) needs two implicit solves per step and is symmetric and symplectic` |
| 185 | `218a6139` | `Rule` | `Tao Explicit Symplectic Method for Non-Separable H` | `duplicate phase space H-bar(q,p,x,y) = H(q,y) + H(x,p) + omega ( \|q-x\|**2 + \|p-y\|**2 )/2, split into three exactly solvable pieces (H(q,y) updates x and p; H(x,p) updates q and y; the coupling term is a rotation of (q-x, p-y) by angle 2 omega t with q+x and p+y fixed), and compose in a Strang pattern; second order with measured order 1.87 at omega = 10; for large omega * h the error is not monotone in h (omega = 50, h = 0.02 and 0.01: 1.2e-4, 4.2e-4), so omega should be moderate relative to 1/h` |
| 186 | `01a04413` | `Rule` | `Hamilton-Jacobi Generating Functions` | `if S_h(q,P) solves the Hamilton-Jacobi equation dS/dh = H(q, dS/dq) then the map p = dS/dq, Q = dS/dP is the exact flow; truncating S_h in powers of h gives symplectic methods of arbitrary order (Feng, Channell-Scovel)` |
| 187 | `464f400e` | `Rule` | `Symplectic Maps from Poisson Splitting` | `for H = H_1 + H_2 + ... with exactly integrable H_i (e.g. rigid body: kinetic energy split by principal axes, each part a free rotation about an axis) compose the exact flows in a symmetric pattern for a second-order Lie-Poisson integrator (McLachlan, Reich)` |
| 188 | `dc6c6ff5` | `Rule` | `Implicit Midpoint on Constraint Manifolds` | `for constraints use the RATTLE/Lobatto IIIA-IIIB-type DAE integrators (order 2 for RATTLE, order 2s - 2 for Lobatto IIIA-IIIB) that are symplectic on the manifold and satisfy g(q) = 0 and the hidden constraint G(q) v = 0 exactly` |
| 189 | `8e4663c5` | `Rule` | `Variable Mass and Time-Transformed Hamiltonians: Poincare transformations H` | `g(q,p) (H - E) turn variable time steps into fixed ones in a fictive time; applied to symplectic methods they retain long-time behaviour (Zare-Szebehely, Reich, Hairer): useful for Kepler problems of high eccentricity` |


### Part P04 — DISCRETE GRADIENT METHODS AND ENERGY-PRESERVING INTEGRATORS  (leaves 190..235)


#### P04.C01 Discrete Gradient Definitions  (leaves 190..196, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 190 | `05df1d8b` | `Rule` | `Discrete Gradient: a map bar-grad H: R**n x R**n` | `R**n is a discrete gradient of H if H(y) - H(x) = bar-grad H(x,y) . (y - x) for all x, y (mean value property) and bar-grad H(x,x) = grad H(x) (consistency) (Gonzalez 1996, McLachlan-Quispel-Robidoux 1999)` |
| 191 | `b49121e3` | `Rule` | `Discrete Gradient Scheme for Skew Structure` | `for x' = S grad H(x) with S skew-symmetric (S = J for canonical Hamiltonian systems, constant or x-dependent) the scheme (y - x)/h = S(x,y) bar-grad H(x,y), with S(x,y) skew, conserves H exactly: H(y) - H(x) = bar-grad H . (y - x) = h bar-grad H . S bar-grad H = 0` |
| 192 | `30b3a596` | `Rule` | `Discrete Gradient Scheme for Dissipative Structure` | `for x' = -M grad H(x) with M symmetric positive semidefinite the scheme (y - x)/h = -M(x,y) bar-grad H(x,y) satisfies H(y) - H(x) = -h bar-grad H^T M bar-grad H <= 0 for every h (unconditional discrete energy decay)` |
| 193 | `a57ab19c` | `Rule` | `Discrete Gradient Is Not Unique` | `the set of discrete gradients of a given H is an affine space (add any vector orthogonal to y - x that vanishes at y = x); the methods differ in order, symmetry, cost and structure preservation` |
| 194 | `4c6373b8` | `Rule` | `Order and Symmetry of Discrete Gradient Schemes` | `every consistent discrete gradient scheme has order at least 1; if bar-grad H(x,y) = bar-grad H(y,x) and S is evaluated at the midpoint (x+y)/2 the method is time-reversible and of order 2 (Gonzalez midpoint and AVF with midpoint S; McLachlan-Quispel-Robidoux)` |
| 195 | `b53e2f69` | `Rule` | `Energy-Preserving Does Not Imply Symplectic` | `discrete gradient methods conserve H to rounding error (verified below: max energy deviation 2.4e-15, 2.8e-15, 4.1e-15 over 2000 steps on Henon-Heiles for AVF, Gonzalez, Itoh-Abe) but are not symplectic in general; AVF is symplectic only for quadratic H (where it coincides with the midpoint rule)` |
| 196 | `5b815e1f` | `Rule` | `Poisson and Lie-Poisson Systems` | `for x' = S(x) grad H(x) with state-dependent skew S satisfying the Jacobi identity, a discrete gradient scheme with S evaluated at the midpoint conserves H, but Casimirs are conserved only if the discretisation is built for them (for constant S all linear Casimirs c^T x with c^T S = 0 are conserved exactly, since c^T (y - x) = 0)` |


#### P04.C02 Named Discrete Gradients (bar-grad H(x,y); Delta = y - x)  (leaves 197..202, 6 leaves)

| ord | key | kind | expression | formula and properties |
|---:|:---|:---|:---|:---|
| | | | **Classical choices** | |
| 197 | `3dfd3055` | `Row` | `Gonzalez (midpoint) discrete gradient` | `bar-grad H = grad H((x+y)/2) + ( H(y) - H(x) - grad H((x+y)/2) . Delta ) / norm(Delta)**2 * Delta (when Delta != 0); symmetric, second-order (error ratio 4.0 per step halving, order 2.01 measured), requires one gradient and two H evaluations; cost O(n) beyond the nonlinear solve` |
| 198 | `8353df72` | `Row` | `Average vector field (AVF) discrete gradient` | `bar-grad H = integral(0..1) grad H(x + xi Delta) d xi; symmetric, second order (measured 2.01), exact (no quadrature) for polynomial H; the scheme (y-x)/h = S integral(0..1) grad H(x + xi (y-x)) d xi preserves H exactly because the integral of a gradient along a segment telescopes` |
| 199 | `838b71e1` | `Row` | `Itoh-Abe (coordinate increment) discrete gradient` | `component i: ( H(y_1..y_i, x_(i+1)..x_n) - H(y_1..y_(i-1), x_i..x_n) ) / (y_i - x_i); first order only (measured 0.98), not symmetric, needs n+1 H evaluations and no gradients (derivative-free); the scheme preserves H for any skew S` |
| 200 | `c7f5e98e` | `Row` | `Midpoint with a quadratic Hamiltonian` | `for H(x) = x^T A x/2 + b^T x the midpoint discrete gradient, the AVF discrete gradient and the implicit midpoint rule coincide (grad H is linear: AVF = grad H at the midpoint)` |
| | | | **Computation at the mean value** | |
| 201 | `ff5eee48` | `Row` | `mean value property check` | `H(y) - H(x) - bar-grad H . Delta = 0.0 exactly for Gonzalez, AVF and Itoh-Abe (verified on Henon-Heiles at random pairs; identity holds to rounding)` |
| 202 | `1a04d649` | `Row` | `consistency check` | `bar-grad H(x, x + 1e-9 e_1) agrees with grad H(x) to about 1e-9 for all three` |


#### P04.C03 Average Vector Field Method (AVF)  (leaves 203..212, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 203 | `91562729` | `Rule` | `AVF Method` | `(y - x)/h = integral(0..1) f(x + xi (y - x)) d xi for x' = f(x); second order, symmetric, equal to the implicit midpoint rule when f is linear, and conserving H exactly when f = S grad H with S constant skew-symmetric (the integral of grad H along the segment equals the increment of H)` |
| 204 | `ae522f75` | `Rule` | `AVF as Runge-Kutta Method for Polynomial H` | `if grad H has degree d - 1 in x (H polynomial of degree d) the xi-integral is exact for an s-point Gauss-Legendre rule with 2 s - 1 >= d - 1, and then AVF is the RK method with a_ij = b_j (all rows equal) at the Gauss nodes; verified on cubic Henon-Heiles (d = 3): s = 2 gives energy error 3.1e-15 over 2000 steps while s = 1 (the midpoint rule) gives 4.2e-5; minimal-stage energy-preserving RK for polynomial H coincide with AVF (arXiv 1203.3252)` |
| 205 | `9efa04cf` | `Rule` | `No Runge-Kutta Method Is Energy Preserving for All H` | `only for polynomial Hamiltonians of bounded degree is an RK method (AVF) energy preserving, with the stage count growing with the degree (arXiv 1203.3252); for general smooth H quadrature error makes the energy error small but nonzero unless enough nodes are used` |
| 206 | `576532f1` | `Rule` | `AVF Is Not Symplectic in General` | `it conserves energy but is symplectic only for quadratic H, where it coincides with the implicit midpoint rule` |
| 207 | `28788986` | `Rule` | `B-Series and Order of AVF` | `AVF is a B-series method (an RK method with finite stages only for polynomial H) of order 2; a sixth-order energy-preserving extension of AVF built from B-series substitution laws for trees up to order 5 exists (arXiv 1412.5346)` |
| 208 | `7950d173` | `Rule` | `AVF for Gradient Systems` | `for x' = -grad H(x) the AVF scheme gives H(y) - H(x) = -h norm((y-x)/h)**2 <= 0, an exact discrete dissipation law (an exact discrete version of dH/dt = -norm(x')**2)` |
| 209 | `d14c6551` | `Rule` | `AVF for Poisson Systems with Constant S` | `for x' = S grad H(x) with S constant skew-symmetric, the AVF scheme conserves H and all Casimirs that are linear in x; for polynomial H it is an energy-preserving B-series method` |
| 210 | `1eb8f26e` | `Rule` | `Total Energy-Preserving Methods for Highly Oscillatory Problems` | `AVF-type methods for q'' + Omega**2 q = g(q) conserve the total energy exactly and nearly conserve the oscillatory energy over long times (arXiv 1807.01044)` |
| 211 | `b2707524` | `Rule` | `Cost of AVF` | `for non-polynomial H an s-point Gauss rule gives s gradient evaluations per iteration, so the cost per Newton step is about s times that of the implicit midpoint rule; a s-term rule reproduces polynomial H up to degree 2s exactly` |
| 212 | `415a4bd4` | `Rule` | `AVF versus Gauss Collocation` | `AVF (order 2) conserves energy but is not symplectic; two-stage Gauss (order 4) is symplectic but not exactly energy preserving for non-quadratic H (max energy error 2.3e-7 on the pendulum at h = 0.1); a method that is both symplectic and energy-preserving for all H must be the exact flow (Ge-Marsden)` |


#### P04.C04 Energy Dissipation, Gradient Flows and Convex Splitting  (leaves 213..224, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 213 | `10fb3730` | `Rule` | `Gradient Flow Discrete Energy Decay` | `for x' = -grad H(x) the Gonzalez scheme (y - x)/h = -bar-grad H(x,y) gives H(y) - H(x) = -h norm(bar-grad H)**2 <= 0 for all h; verified on the coupled double well H = (x**2-1)**2/4 + (y**2-1)**2/4 + 0.3 x y with h = 0.5, 1.0, 1.5: monotone decay up to roundoff 1e-14, converging to the minimiser (1.1402, -1.1402), H = -0.345` |
| 214 | `0fec21b0` | `Rule` | `Explicit Euler Instability for Gradient Flows` | `x_(n+1) = x_n - h (x_n**3 - x_n) from x_0 = 3 diverges already for h = 0.5 (sequence -9, 351, -2.2e7, ...) although the minimiser x = 1 is locally stable for h < 1; the global requirement h <= 2/L with L = max (3 x**2 - 1) over the region visited is what controls decay` |
| 215 | `56475cac` | `Rule` | `Convex Splitting (Eyre)` | `write H = H_c - H_e with H_c and H_e convex; the scheme (y - x)/h = -(grad H_c(y) - grad H_e(x)) is first order, uniquely solvable and unconditionally energy decaying: H(y) <= H(x) for every h > 0 (Eyre 1998); verified for H = (x**2-1)**2/4 with H_c = x**4/4 + 1/4, H_e = x**2/2 at h = 0.1, 10, 1000 (monotone, converging to x = 1)` |
| 216 | `1696b79a` | `Rule` | `Convex-Concave Splitting Order` | `first order in time with stability independent of h; the implicit part is a strictly convex minimisation solvable by Newton; second-order variants need extra stabilisation and are proved stable only for modified energies` |
| 217 | `ab3835bb` | `Rule` | `Stabilised Semi-Implicit Schemes` | `add S (y - x) with S >= L/2 to the implicit part: (y - x)/h = -grad H(x) - S (y - x) is unconditionally energy decaying when S >= L/2 (L Lipschitz constant of grad H, Xu-Tang, Shen-Yang); the stabilisation costs accuracy O(h S)` |
| 218 | `ddd29fc5` | `Rule` | `Scalar Auxiliary Variable (SAV) Method` | `for H(u) = (1/2)(u, Lu) + E_1(u) with E_1 bounded below set r = sqrt(E_1 + C); the linear scheme (u^(n+1) - u^n)/h = -G (L u^(n+1) + (r^(n+1)/sqrt(E_1(u^n)+C)) E_1'(u^n)), r^(n+1) - r^n = (1/2) (E_1'(u^n)/sqrt(E_1(u^n)+C), u^(n+1) - u^n) satisfies a modified energy decay unconditionally with only linear solves with constant coefficients per step (Shen-Xu-Yang); higher order via BDF2 or Crank-Nicolson variants` |
| 219 | `e48459b8` | `Rule` | `Invariant Energy Quadratisation (IEQ)` | `for E_1 = integral F(u) introduce the pointwise auxiliary field q = sqrt(F(u) + C) and evolve it linearly, giving a linear scheme with a modified energy that decays unconditionally; the coupled system has variable coefficients each step (compare SAV with constant coefficients)` |
| 220 | `75ba92af` | `Rule` | `Discrete Gradient for Cahn-Hilliard and Allen-Cahn` | `apply a discrete gradient to the semidiscrete energy E_h(u) = h sum_i ( eps**2 ((D u)_i)**2/2 + F(u_i) ) with M = I (Allen-Cahn) or M = -discrete Laplacian (Cahn-Hilliard); the scheme decays E_h unconditionally and for Cahn-Hilliard conserves sum_i u_i exactly since 1^T M = 0` |
| 221 | `f0451d8c` | `Rule` | `Implicit Euler Energy Decay (Minimising Movement): the implicit Euler step is the proximal map y = argmin_z [ H(z) + norm(z - x)**2/(2h) ] (De Giorgi minimising movement scheme); it is unconditionally energy decaying, H(y) + norm(y - x)**2/(2h) <= H(x), first order, and converges to the gradient flow as h` | `0 (also in metric spaces, with Wasserstein distance: JKO scheme)` |
| 222 | `35e96abc` | `Rule` | `JKO Scheme: for energies on probability measures the step rho_(k+1) = argmin_rho [ H(rho) + W_2(rho, rho_k)**2/(2 tau) ] discretises the Wasserstein gradient flow of H (Jordan-Kinderlehrer-Otto 1998); convergence to Fokker-Planck as tau` | `0` |
| 223 | `a10dffa0` | `Rule` | `Mirror Descent` | `x_(k+1) = argmin_z [ eta <grad H(x_k), z> + D_phi(z, x_k) ] (Bregman divergence D_phi) is the explicit Euler step theta_(k+1) = theta_k - eta grad H(x_k) in the dual variable theta = grad phi(x), the discretisation of the Hessian-Riemannian (mirror) flow` |
| 224 | `fbf655e6` | `Rule` | `Gradient Descent as Explicit Euler` | `x_(k+1) = x_k - eta grad H(x_k) decreases a smooth H monotonically iff eta < 2/L (descent lemma: H(y) <= H(x) - eta (1 - eta L/2) norm(grad H)**2); the implicit (proximal) version has no step limit` |


#### P04.C05 Measured Behaviour of Discrete Gradient Methods (Henon-Heiles H = (p1**2+p2**2+q1**2+q2**2)/2 + q1**2 q2 - q2**3/3, z_0 = (0.1, 0.2, 0.3, 0.1), h = 0.1, 2000 steps)  (leaves 225..229, 5 leaves)

| ord | key | kind | expression | measured result |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 225 | `c9765e99` | `Row` | `AVF (8-point Gauss for the integral)` | `max energy deviation 2.4e-15; error at T = 1 against a tiny-step reference: 1.3e-4 (h = 0.05), 3.3e-5 (h = 0.025), observed order 2.01` |
| 226 | `2c03c269` | `Row` | `Gonzalez midpoint` | `max energy deviation 2.8e-15; same errors 1.33e-4, 3.31e-5, order 2.01` |
| 227 | `495d9a70` | `Row` | `Itoh-Abe` | `max energy deviation 4.1e-15; errors 1.37e-3, 7.0e-4, order 0.98 (first order only)` |
| 228 | `b0faaec4` | `Row` | `Kahan (q' = p, p' = -q - q**2)` | `reversible (applying the step with -h to the result returns the initial point, residual 1e-16), second order (measured 2.00)` |
| 229 | `2e72c9ad` | `Row` | `Eyre convex splitting, x' = -(x**3 - x)` | `monotone energy decay at h = 0.1, 10, 1000` |


#### P04.C06 Kahan and Hirota-Kimura Discretisations of Quadratic Vector Fields  (leaves 230..233, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 230 | `83f14501` | `Rule` | `Kahan Method` | `for x' = Q(x) + B x + c with Q a quadratic form, the scheme (y - x)/h = Q(x, y) + B (x + y)/2 + c, with Q(x,y) the symmetric bilinear form (Q(x,x) = Q(x)), is linear in y: a single linear solve per step; second order, symmetric (reversible: the scheme with -h is the inverse map), and a birational map (rational, with rational inverse)` |
| 231 | `b15e1c57` | `Rule` | `Hirota-Kimura Method` | `the Kahan discretisation of the Euler top and of Lotka-Volterra-type systems (Hirota-Kimura); for the Euler top it preserves two integrals and is integrable (Petrera-Pfadler-Suris 2009)` |
| 232 | `9057ad34` | `Rule` | `Kahan Method on Hamiltonian Quadratic Vector Fields` | `in the plane, for quadratic vector fields with a cubic Hamiltonian, Kahan's map is integrable: it preserves a modified rational energy and a modified invariant measure (Celledoni-McLachlan-Owren-Quispel 2013); stated from the literature, not machine-checked here` |
| 233 | `20143064` | `Rule` | `Kahan Order and Cost` | `one linear system of size n per step (n = dimension), second order, no iterations; but nonlinear stability and the existence of the update require det(I - h (Q(x,.) + B/2)) != 0 for step existence` |


#### P04.C07 Linear-Implicit Energy-Preserving Methods  (leaves 234..235, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 234 | `0d09d4d1` | `Rule` | `Energy-Preserving Fourier-Galerkin Schemes` | `for Hamiltonian PDE u_t = S delta H/delta u with periodic boundary the Fourier-Galerkin semidiscretisation u_t = S grad H_h(u) is Hamiltonian with H_h the discretised energy; applying a discrete gradient method to it conserves H_h exactly for any h and any number of modes (aliasing error aside)` |
| 235 | `f8399436` | `Rule` | `Average Vector Field Method for PDE` | `AVF applied to Hamiltonian PDE semidiscretisations (KdV, NLS, wave and Camassa-Holm equations written as u_t = S delta H/delta u) conserves the discrete energy exactly for every step size` |


### Part P05 — DISCRETE HAMILTON-JACOBI THEORY AND GENERATING FUNCTIONS  (leaves 236..246)


#### P05.C01 Discrete Hamilton-Jacobi Equation and Generating Functions  (leaves 236..246, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 236 | `67233459` | `Rule` | `Discrete Hamilton-Jacobi Equation` | `a sequence of functions S_k(q) satisfies S_(k+1)(q_(k+1)) - S_k(q_k) = L_d(q_k, q_(k+1)) along the discrete flow with p_k = dS_k/dq (q_k); equivalently S_(k+1)(q') = ext_q [ S_k(q) + L_d(q, q') ] (Elnatanov-Schiff 1996, Ohsawa-Bloch-Leok)` |
| 237 | `ec7b4fb6` | `Rule` | `Discrete Hamilton-Jacobi as Bellman Recursion` | `for L_d with a unique minimiser the equation S_(k+1)(q') = min_q [ S_k(q) + L_d(q, q') ] is exactly the dynamic programming recursion for the cost sum_k L_d(q_k, q_(k+1)) with value function S_k (cost-to-come); the optimal q_k is the discrete trajectory` |
| 238 | `5c203676` | `Rule` | `Momentum from the Discrete Value Function` | `p_k = dS_k/dq (q_k) = D_2 L_d(q_(k-1), q_k), i.e. the gradient of the cost-to-come equals the end momentum; for the exact discrete Lagrangian of the harmonic oscillator with S_3 = L_d^E(q_0, q; 3h) the check dS_3/dq = D_2 L_d(q_2, q_3) holds to 3e-11 (finite difference noise)` |
| 239 | `a87c25c8` | `Rule` | `Composition of Exact Discrete Lagrangians as Hamilton-Jacobi` | `S_k(q) = L_d^E(q_0, q; k h) for the exact discrete Lagrangian solves the discrete Hamilton-Jacobi equation exactly (verified for the oscillator by recursion: 0.46586755540672 versus closed form 0.46586755540672); L_d^E obeys the continuous Hamilton-Jacobi equation dS/dt + H(q, dS/dq) = 0 in t` |
| 240 | `2c63f3eb` | `Rule` | `Hamilton-Jacobi Equation (Continuous Reference)` | `the action S(q,t) = ext integral_0^t L satisfies dS/dt + H(q, dS/dq) = 0 with p = dS/dq; the discrete equation is its time-discretisation with the generating function L_d replacing the infinitesimal flow` |
| 241 | `1281fe8f` | `Rule` | `Type-1 Generating Function: a symplectic map (q_0,p_0)` | `(q_1,p_1) with det(dq_1/dp_0) != 0 is generated by F_1(q_0,q_1): p_0 = -dF_1/dq_0, p_1 = dF_1/dq_1; the discrete Lagrangian L_d is exactly such a function` |
| 242 | `0b691816` | `Rule` | `Other Generating Function Types` | `F_2(q_0, p_1) with p_0 = dF_2/dq_0, q_1 = dF_2/dp_1; F_3(p_0, q_1) and F_4(p_0, p_1) analogously; a symplectic map near the identity can be written with any of them (type 2 is the natural one for the Hamilton-Jacobi series q.P + h H + ..., type 1 is the discrete Lagrangian)` |
| 243 | `e7bb0ccd` | `Rule` | `Discrete Hamilton-Jacobi in Optimal Control Form` | `for a deterministic control problem with stage cost c(x,u) and dynamics x' = f(x,u) the cost-to-go satisfies V_k(x) = min_u [ c(x,u) + V_(k+1)(f(x,u)) ], the Bellman equation (see the optimal control part)` |
| 244 | `692d459f` | `Rule` | `Poincare Invariants and Symplecticity` | `the symplectic map generated by L_d preserves the integral invariants of Poincare-Cartan (sum_i dp_i wedge dq_i and its exterior powers), so phase-space volume is exactly preserved, Liouville theorem holds for the discrete flow` |
| 245 | `a5f5e454` | `Rule` | `Hamilton-Jacobi Equation and Viscosity Solutions` | `the continuous Hamilton-Jacobi-Bellman equation of optimal control has viscosity solutions (Crandall-Lions); discrete Bellman recursions on state grids are monotone, stable, consistent schemes whose solutions converge to the viscosity solution (Barles-Souganidis), see the optimal control part` |
| 246 | `f4add910` | `Rule` | `Hamilton-Jacobi Numerical Schemes (Reference)` | `Lax-Friedrichs, ENO and WENO, and semi-Lagrangian schemes are the standard consistent monotone discretisations of dS/dt + H(x, grad S) = 0; semi-Lagrangian is the discrete Bellman recursion with a one-step characteristic` |


### Part P06 — DISCRETE MECHANICS ON LIE GROUPS, ROTATIONS AND LIE GROUP INTEGRATORS  (leaves 247..280)


#### P06.C01 Exponential and Cayley Maps on SO(3) (hat map: v -> hat(v), hat(v) w = v x w)  (leaves 247..253, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 247 | `ab869c6f` | `Rule` | `Hat Map and Rodrigues Formula` | `exp(hat(v)) = I + (sin th/th) hat(v) + ((1 - cos th)/th**2) hat(v)**2 with th = norm(v); orthogonal with determinant 1; the inverse (logarithm) is v = (th/(2 sin th)) (R_32 - R_23, R_13 - R_31, R_21 - R_12), th = arccos((tr R - 1)/2) (valid for th < pi)` |
| 248 | `61840926` | `Rule` | `Cayley Transform` | `cay(hat(v)) = (I - hat(v)/2)**(-1) (I + hat(v)/2) is orthogonal with det 1 for every skew matrix (checked: orthogonality error 2e-16, determinant 1 + 2e-16 for norm(v) = 2.5); rational (no trigonometric functions); cay(hat(v)) = exp(hat(w)) with w = 2 arctan(norm(v)/2) v/norm(v)` |
| 249 | `8cd19da0` | `Rule` | `Exponential versus Cayley Accuracy` | `cay(A) = exp(A) + O(norm(A)**3) (measured: error ratio 8.07, 8.04 on halving norm(v), i.e. O(norm(v)**3): 7.9e-5, 9.8e-6, 1.2e-6 for scales 0.2, 0.1, 0.05); both are second order approximations of the exponential on the Lie algebra` |
| 250 | `77203ef4` | `Rule` | `Orthogonality Is Exact for Any Lie-Group Method Built from exp or cay` | `each step multiplies by an exact group element, so R_n^T R_n = I holds to rounding error for any number of steps (Lie-Euler on the rigid body: orthogonality error 5e-15 after 2000 steps)` |
| 251 | `03983059` | `Rule` | `Baker-Campbell-Hausdorff on so(3)` | `log(exp X exp Y) = X + Y + [X,Y]/2 + ([X,[X,Y]] + [Y,[Y,X]])/12 - [Y,[X,[X,Y]]]/24 + ...; checked on random so(3) vectors: truncation after the second-order term has error O(norm**3) (error 1.9e-2, 2.3e-3, 2.9e-4 at scales 1, 1/2, 1/4), after the third-order term O(norm**4)` |
| 252 | `6ffa7187` | `Rule` | `Derivative of the Exponential Map` | `d/d eps exp(X + eps Y) at 0 equals dexp_X(Y) exp(X) with dexp_X(Y) = sum_(k>=0) ad_X**k(Y)/(k+1)! = (e**ad_X - 1)/ad_X (Y) (convergent for norm(ad_X) < 2 pi); the inverse is dexp**(-1)_X = ad_X/(e**ad_X - 1) = sum_(k>=0) B_k ad_X**k/k! (B_0 = 1, B_1 = -1/2, B_2 = 1/6, B_3 = 0), the correction used in Runge-Kutta-Munthe-Kaas methods` |
| 253 | `c36665bb` | `Rule` | `Cayley Differential` | `d/d eps cay(X + eps Y) at 0 equals dcay_X(Y) cay(X) with dcay_X(Y) = (I - X/2)**(-1) Y (I + X/2)**(-1) and dcay**(-1)_X(Y) = (I - X/2) Y (I + X/2): finite expressions, no series (derivation: differentiate (I - X/2)**(-1)(I + X/2))` |


#### P06.C02 Discrete Rigid Body (Moser-Veselov)  (leaves 254..259, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 254 | `abe00507` | `Rule` | `Discrete Rigid Body Lagrangian` | `with R_k in SO(3) the discrete configuration, the Moser-Veselov discrete Lagrangian L_d = -(1/h) tr(R_k J R_(k+1)^T) (J = diag(J_i) the Moser-Veselov inertia, J_1 = (I_2+I_3-I_1)/2 and cyclic, I_i the principal moments) derives from a discretisation of the kinetic energy tr(R' J R'^T)/2` |
| 255 | `9fdcf39e` | `Rule` | `Discrete Euler Equations` | `with W_k = R_k^T R_(k+1) the discrete Euler-Lagrange equations read W_k J - J W_k^T = J W_(k-1) - W_(k-1)^T J, a skew-symmetric matrix equation (3 equations) for W_k given W_(k-1); solved by Newton on the rotation vector (residual 3e-17 per step in tests)` |
| 256 | `d8a1be82` | `Rule` | `Discrete Angular Momentum` | `M_k = W_k J - J W_k^T (skew, body frame) with the spatial momentum R_k M_k R_k^T constant along solutions (verified: change 1e-15 per component over 2000 steps with h = 0.1, I = (1,2,3)); the Euclidean norm of M_k is also constant (0.2346862608091862 to 1e-15), the discrete counterpart of conservation of the spatial angular momentum and its norm` |
| 257 | `94962daa` | `Rule` | `Discrete Rigid Body Is Symplectic: the map M_k` | `M_(k+1) is a symplectic map of the coadjoint orbit (the discrete Euler-Poincare equations preserve the Lie-Poisson structure), and the scheme is reversible and second order (Moser-Veselov 1991, Marsden-Pekarsky-Shkoller, McLachlan-Zanna)` |
| 258 | `bb5f1d24` | `Rule` | `Discrete Rigid Body Cost` | `one 3 x 3 nonlinear system per step (Newton on the rotation vector, warm-started from the previous step); the Moser-Veselov inertia J follows from the physical inertia by J_i = (sum of the other two I - I_i)/2, and any positive J with the triangle inequalities on I gives a physical I` |
| 259 | `6602a48a` | `Rule` | `Lie-Poisson Integrators (McLachlan, Reich)` | `a Lie-Poisson integrator applied to the free rigid body conserves the Casimir \|m\|**2 exactly and the energy approximately; splitting the kinetic energy into the three axis terms and composing the exact flows (each a rotation about a fixed body axis) is a second-order Lie-Poisson method with two Casimir-preserving halves` |


#### P06.C03 Lie Group Integrators for Ordinary Differential Equations  (leaves 260..272, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 260 | `cfa7c1f0` | `Rule` | `Lie-Euler Method` | `for y' = f(y) y... on a Lie group (y' = A(y) y with A in the Lie algebra) y_(n+1) = exp(h A(y_n)) y_n; first order; keeps y in the group exactly (orthogonal for so(n)); measured on the rigid body: order 1.0007, \|m\|**2 conserved to 4e-16 after 2000 steps, energy changes by 0.18 (not conserved)` |
| 261 | `c536fadf` | `Rule` | `Lie-Midpoint (RKMK2) Method` | `y* = exp(h A(y_n)/2) y_n, y_(n+1) = exp(h A(y*)) y_n; second order explicit Runge-Kutta-Munthe-Kaas method of the midpoint family (measured order 1.9995 on the rigid body); no dexp corrections are needed at order 2` |
| 262 | `15440b59` | `Rule` | `Runge-Kutta-Munthe-Kaas (RKMK)` | `write y = exp(Omega(t)) y_0 and solve the ODE for Omega in the Lie algebra, Omega' = dexp**(-1)_Omega (A(exp(Omega) y_0)), by any classical RK method; the result is exp(Omega_1) y_0, a method of the same order as the RK scheme, truncating dexp**(-1) after order p - 2 commutators for order p` |
| 263 | `9e11383c` | `Rule` | `Crouch-Grossman Methods` | `generalise RK to Lie groups with stages Y_i = exp(h a_(i,i-1) F_(i-1)) ... exp(h a_i1 F_1) y_n and final exp(h b_s F_s) ... exp(h b_1 F_1) y_n; the order conditions contain commutator corrections beyond the classical ones; explicit methods up to order 4 are known (Owren-Marthinsen)` |
| 264 | `cbd1c090` | `Rule` | `Commutator-Free Lie Group Methods (Celledoni-Marthinsen-Owren)` | `the stage and final exponentials are products of exponentials of linear combinations of vector fields (no commutators), e.g. a third-order method with 3 stages; the cost is the number of exponentials per step` |
| 265 | `2f4b4ce8` | `Rule` | `Magnus Methods (pointer)` | `for linear y' = A(t) y the Magnus expansion Omega(t) = integral A + (1/2) integral integral [A(t_1), A(t_2)] + ... gives y = exp(Omega) y_0; see the matrix-series entries (Magnus, BCH, Dyson) in the series catalog; truncated Magnus methods are exactly Lie-group preserving (Omega stays in the Lie algebra)` |
| 266 | `ba63f196` | `Rule` | `Magnus Order 4 Two-Point Gauss Formula` | `Omega_4 = (h/2)(A_1 + A_2) - (sqrt(3) h**2/12) [A_1, A_2] with A_i = A(t_n + c_i h), c = 1/2 -+ sqrt(3)/6; one commutator per step; exact group preservation` |
| 267 | `de275274` | `Rule` | `Lie Group Methods with the Cayley Map` | `any local coordinate map psi with psi'(0) = identity can replace exp in the RKMK construction (Munthe-Kaas); the Cayley map gives rational operations (one linear solve instead of trigonometric functions), a finite dcay**(-1) with no series, and exact orthogonality in SO(n); the order is that of the base RK method when dcay**(-1) is used consistently` |
| 268 | `95fcd828` | `Rule` | `Lie Group Integrators on Homogeneous Spaces: for a Lie group action G x M` | `M a Lie group integrator uses y_(n+1) = exp(h Omega) . y_n with Omega in the Lie algebra, with isotropy subtleties that change the order theory (Celledoni-Marthinsen-Owren survey, arXiv 1207.0069, 1601.04664 and 1807.11829 for global error estimates)` |
| 269 | `dd1e5ac4` | `Rule` | `Isotropy and Order Theory` | `order conditions of Lie group integrators on homogeneous spaces depend on the isotropy group action and are not those of classical RK; the arXiv survey notes this is not fully understood and gives global error estimates via local error and Lie-Butcher theory (arXiv 1807.11829)` |
| 270 | `6a15bb8f` | `Rule` | `Variational Integrators on Lie Groups (Discrete Euler-Poincare)` | `for L_d(g_k, g_(k+1)) = l_d(g_k**(-1) g_(k+1)) invariant under left translation, reduction to f_k = g_k**(-1) g_(k+1) gives the discrete Euler-Poincare equations, a momentum update along a coadjoint orbit that preserves the Lie-Poisson structure (Marsden-Pekarsky-Shkoller); the Moser-Veselov scheme is the SO(3) case` |
| 271 | `edc493c8` | `Rule` | `Lie Group Variational Integrators for Mechanical Systems` | `for constrained rigid-body systems (SO(3), SE(3), products) the discrete Euler-Poincare with Lagrange-d'Alembert forces gives structure-preserving schemes for attitude control, multibody systems and underwater vehicles (arXiv 2102.12778 survey)` |
| 272 | `ffbe8682` | `Rule` | `Kinematic Reconstruction` | `given the reduced momenta M_k, the attitude is R_(k+1) = R_k W_k with W_k from the same Newton solve, so orthogonality of R holds to rounding error (5e-15 after 2000 steps) without a separate projection or reorthogonalisation` |


#### P06.C04 Summary Table of Lie-Group Methods (verified where marked)  (leaves 273..280, 8 leaves)

| ord | key | kind | expression | order and properties |
|---:|:---|:---|:---|:---|
| | | | **One-step exponential methods** | |
| 273 | `96f550a5` | `Row` | `Lie-Euler` | `order 1, group-preserving, one exponential per step (verified: order 1.0007)` |
| 274 | `55609a67` | `Row` | `Lie-midpoint RKMK2` | `order 2, two exponentials, no commutators (verified: order 1.9995)` |
| 275 | `fbde88e3` | `Row` | `RKMK4 (classical RK4 on the dexp-inverse equation)` | `order 4, four stages, dexp**(-1) truncated after ad**2` |
| 276 | `dadf680a` | `Row` | `Magnus 2 / Magnus 4` | `order 2 with 1 sample, order 4 with 2 Gauss samples and 1 commutator; for linear systems only` |
| 277 | `eaa7ba76` | `Row` | `Cayley-RKMK` | `order of the base RK method with the consistent dcay inverse, rational operations, exactly orthogonal` |
| | | | **Rigid body** | |
| 278 | `faa441f6` | `Row` | `Moser-Veselov` | `second order, reversible, symplectic on coadjoint orbits, exactly conserves spatial angular momentum (verified to 1e-15)` |
| 279 | `7539257a` | `Row` | `Splitting (axis rotations)` | `second order Lie-Poisson method, exact Casimir; the exact flows are rotations about body axes` |
| 280 | `96f550a5` | `Row` | `Lie-Euler` | `first order, exact Casimir, energy not conserved (0.18 change in 2000 steps)` |


### Part P07 — SUMMATION-BY-PARTS OPERATORS, ENERGY STABILITY AND DISCRETE MAXIMUM PRINCIPLES  (leaves 281..313)


#### P07.C01 Summation-by-Parts Calculus (pointers to C01 and C04 for operator matrices and boundary conditions)  (leaves 281..285, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 281 | `0a5991f9` | `Rule` | `SBP Operators Defined in C01` | `the operators D = H**(-1) Q with H symmetric positive definite and Q + Q^T = diag(-1, 0, ..., 0, 1), the accuracy pairs and the explicit 2nd and 4th order matrices are in the finite-difference catalog (chapter Summation-by-Parts Operators and SBP Operator Matrices); the SBP-SAT energy method for advection is in the partial-difference catalog (chapter on boundary stability); this part adds the variational, time-integrator and nonlinear aspects` |
| 282 | `365984e4` | `Rule` | `SBP Operator as Discrete Integration by Parts` | `for sequences u, v the identity (D u, v)_H + (u, D v)_H = u_N v_N - u_0 v_0 is the exact discrete analogue of integral(u' v + u v') dx = [u v], valid for the weighted inner product (u,v)_H = u^T H v; the periodic version is summation by parts without boundary terms (Abel's lemma, sum f_k Delta g_k = -sum g_(k+1) Delta f_k on a circle)` |
| 283 | `aa971aac` | `Rule` | `Abel Summation Formula` | `sum_(k=m..n) f_k (g_(k+1) - g_k) = f_(n+1) g_(n+1) - f_m g_m - sum_(k=m..n) g_(k+1) (f_(k+1) - f_k), the algebraic identity behind SBP and the discrete Leibniz rule; symmetric form sum (f_k Delta g_k + g_k nabla f_k) = f_n g_(n+1) - f_(m-1) g_m; valid over any field` |
| 284 | `9a482a26` | `Rule` | `SBP Quadrature Interpretation` | `H defines a quadrature rule and 1^T H D u = u_N - u_0 for every grid function u (telescoping); for the second-order operator (trapezoid H, D exact for linear functions) the identity (D u, v)_H + (u, D v)_H = u_N v_N - u_0 v_0 holds for all grid functions, and for polynomials it reproduces integral(u' v + u v') = [u v] exactly whenever H integrates the product u' v + u v' exactly` |
| 285 | `79ee1c21` | `Rule` | `Gauss-Lobatto-Legendre (GLL) Differentiation Matrix Is an SBP Operator` | `on the N+1 GLL nodes x_0 = -1 < x_1 < ... < x_N = 1 (roots of (1-x**2) P_N'(x)) with weights w_j = 2/(N (N+1) P_N(x_j)**2), the Lagrange differentiation matrix D_ij = P_N(x_i)/(P_N(x_j) (x_i - x_j)) (i != j), D_00 = -N(N+1)/4, D_NN = N(N+1)/4 and D_ii = 0 otherwise, satisfies H D + D^T H = diag(-1,0,...,0,1) with H = diag(w) (checked N = 2,3,4,5,8: residual up to 2.2e-16) and D x**N = N x**(N-1) exactly (error up to 6.2e-15 at N = 8)` |


#### P07.C02 GLL Nodes and Weights (checked against the SBP identity and by comparing with the closed forms)  (leaves 286..290, 5 leaves)

| ord | key | kind | expression | nodes in [-1,1] and weights |
|---:|:---|:---|:---|:---|
| | | | **Closed forms** | |
| 286 | `3eaf9082` | `Row` | `N = 2` | `nodes -1, 0, 1; weights 1/3, 4/3, 1/3 (Simpson rule); exact to degree 3` |
| 287 | `3faf9215` | `Row` | `N = 3` | `nodes -1, -1/sqrt(5), 1/sqrt(5), 1; weights 1/6, 5/6, 5/6, 1/6; exact to degree 5` |
| 288 | `38af8710` | `Row` | `N = 4` | `nodes -1, -sqrt(3/7), 0, sqrt(3/7), 1 (sqrt(3/7) = 0.6546536707); weights 1/10, 49/90, 32/45, 49/90, 1/10 (checked: 0.1, 0.5444444444, 0.7111111111); exact to degree 7` |
| 289 | `72e4d4c7` | `Row` | `N general` | `quadrature exact for polynomials of degree <= 2N - 1; the weights sum to 2; the SBP differentiation matrix is exact for degree N; GLL points cluster as 1 - x_j ~ (j pi/N)**2/2 near the ends` |
| | | | **Accuracy bookkeeping** | |
| 290 | `b28c6eff` | `Row` | `2N-th degree test (not exact)` | `absolute quadrature error for x**(2N) (value minus 2/(2N+1)): 0.267 (N = 2), 0.061 (N = 3), 0.0145 (N = 4), 3.5e-3 (N = 5), 5.2e-5 (N = 8)` |


#### P07.C03 GLL Nodes, Weights and SBP Differentiation Matrices (exact or to 10 digits; checked by H D + D^T H = diag(-1,0,...,0,1))  (leaves 291..295, 5 leaves)

| ord | key | kind | expression | values |
|---:|:---|:---|:---|:---|
| | | | **Further nodes and weights (positive half; the rest by symmetry)** | |
| 291 | `78c4f81d` | `Row` | `N = 5 (6 points)` | `nodes 0.2852315165, 0.7650553239, 1; weights 0.5548583770, 0.3784749563, 1/15 = 0.0666666667` |
| 292 | `5ced6c67` | `Row` | `N = 6 (7 points)` | `nodes 0, 0.4688487935, 0.8302238963, 1; weights 256/525 = 0.4876190476, 0.4317453812, 0.2768260474, 1/21 = 0.0476190476` |
| | | | **Differentiation matrices D_ij** | |
| 293 | `648b508d` | `Row` | `N = 2 (nodes -1, 0, 1)` | `rows (-3/2, 2, -1/2), (-1/2, 0, 1/2), (1/2, -2, 3/2) (the second-order SBP operator with Simpson norm diag(1/3, 4/3, 1/3))` |
| 294 | `499f71eb` | `Row` | `N = 3 (nodes -1, -1/sqrt(5), 1/sqrt(5), 1)` | `row 0: (-3, 5(1+sqrt(5))/4, -5(sqrt(5)-1)/4, 1/2) = (-3, 4.0450849719, -1.5450849719, 0.5); row 1: (-(1+sqrt(5))/4, 0, sqrt(5)/2, -(sqrt(5)-1)/4) = (-0.8090169944, 0, 1.1180339887, -0.3090169944); rows 2, 3 by the antisymmetry D_(N-i,N-j) = -D_(ij)` |
| 295 | `0b7f8bb0` | `Row` | `corner entries` | `D_00 = -N(N+1)/4 and D_NN = N(N+1)/4 for all N (-3 and 3 at N = 3, -3/2 and 3/2 at N = 2)` |


#### P07.C04 Energy Methods, SAT and Stability  (leaves 296..304, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 296 | `198c4a23` | `Rule` | `SBP-SAT Energy Estimate` | `for u_t + u_x = 0 on [0,1] with inflow u(0,t) = g(t), the semidiscretisation u_t = -D u - tau H**(-1) e_0 (u_0 - g) gives d/dt norm(u)_H**2 = -u_N**2 + (1 - 2 tau) u_0**2 + 2 tau u_0 g (tau = 1 gives -u_N**2 - u_0**2 + 2 u_0 g <= g**2 - u_N**2); stable for tau >= 1/2 with no condition on the stencil interior` |
| 297 | `268b8224` | `Rule` | `SAT Penalty Parameters` | `the penalty tau ranges over [1/2, inf) for inflow boundary treatment of first-order problems; tau = 1 is the characteristic choice (upwind-like); for diffusion (u_xx) the penalty parameters are bounded below by a multiple of the trace-inequality constant of the SBP operator` |
| 298 | `115a23a0` | `Rule` | `Energy Method for Time Integration` | `applying the implicit midpoint rule or Gauss collocation to a semidiscrete SBP system u_t = A u with H A + A^T H <= 0 gives discrete energy norm(u_(n+1))_H <= norm(u_n)_H (energy stability for all steps h); Runge-Kutta methods that are algebraically stable (Gauss, Radau IIA) preserve the monotone energy; RK4 only conditionally` |
| 299 | `b7f51695` | `Rule` | `SBP in Time (Nordstrom-Lundquist)` | `applying SBP operators with weak (SAT) initial conditions in the time direction gives implicit time integrators related to collocation Runge-Kutta methods, with energy stability for the whole space-time system (Nordstrom-Lundquist 2013, Lundquist-Nordstrom 2014)` |
| 300 | `d9aee9e8` | `Rule` | `Skew-Symmetric Splitting for Nonlinear Conservation Laws` | `for u_t + (u**2/2)_x = 0 the semidiscrete form u_t = -(1/3) D(u**2) - (1/3) u D u (D skew-symmetric or SBP with diagonal H) satisfies d/dt sum H_ii u_i**2 = -(2/3)(u, D u**2)_H - (2/3)(u**2, D u)_H = 0 on periodic domains and with appropriate SATs on bounded ones; verified: u^T rhs = 6e-18 on random data versus -0.20 for the conservative form with aliasing` |
| 301 | `d21e63e5` | `Rule` | `Summation-by-Parts Properties for Variable Coefficients` | `for u_t = (a(x) u_x)_x with a >= 0 the SBP second-derivative operator D_2 = H**(-1)(-M + B S) with M >= 0 gives d/dt norm(u)_H**2 = -2 u^T M u + boundary terms; the compact narrow stencils have M = D^T H C D (C positive diagonal)` |
| 302 | `4f111248` | `Rule` | `Entropy Stability on SBP Grids` | `with the flux differencing form u_t = -2 sum_j (D o F_s)(...) where F_s is a symmetric entropy-conservative flux (Tadmor/Chandrashekar) and o is the entrywise product, the semidiscrete scheme conserves the entropy sum_i H_ii eta(u_i) exactly in the interior (entropy conservation), and adding upwind dissipation makes it entropy stable (Fisher-Carpenter, Gassner)` |
| 303 | `b0ca001f` | `Rule` | `Discontinuous Galerkin Spectral Element Method as SBP` | `DG spectral element methods with GLL nodes are SBP-SAT schemes with diagonal norm H = diag(w); the Gassner skew-symmetric split form with the GLL nodes gives entropy-stable DGSEM for nonlinear systems (Gassner 2013, Carpenter-Fisher-Nielsen-Frankel)` |
| 304 | `1c833662` | `Rule` | `Multi-Dimensional and Curvilinear SBP` | `tensor-product SBP operators D_x = D (x) I, D_y = I (x) D inherit SBP and for curvilinear grids the metric terms must satisfy the discrete geometric conservation law (freestream preservation) for conservation to hold; non-tensor (triangle, tetrahedral) SBP operators (Hicken-Fernandez-Zingg) exist with different quadrature structures` |


#### P07.C05 Discrete Maximum Principles (DMP) (see C04 for the lattice Laplacian maximum principle)  (leaves 305..313, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 305 | `b9551225` | `Rule` | `Discrete Maximum Principle for M-Matrices` | `a nonsingular M-matrix A (a_ii > 0, a_ij <= 0 for i != j, A**(-1) >= 0 entrywise) is inverse positive: A u >= 0 implies u >= 0, the discrete comparison principle; strict diagonal dominance (or irreducible weak dominance with strict dominance in one row) with the sign pattern is sufficient` |
| 306 | `592416de` | `Rule` | `Explicit Heat Scheme DMP Condition` | `u_j^(n+1) = u_j^n + r (u_(j+1)^n - 2 u_j^n + u_(j-1)^n) satisfies min u^n <= u^(n+1) <= max u^n iff r <= 1/2 (the centre coefficient 1 - 2r must be >= 0); verified: for a unit delta initial datum the new minimum is 0.0 at r = 0.4, 0.5 and -0.2 at r = 0.6` |
| 307 | `281e6956` | `Rule` | `Crank-Nicolson DMP Condition` | `the Crank-Nicolson scheme (1 + r) u_j^(n+1) - (r/2)(u_(j+1)^(n+1) + u_(j-1)^(n+1)) = (1 - r) u_j^n + (r/2)(u_(j+1)^n + u_(j-1)^n) is positivity preserving if r <= 1 (the right-hand side coefficient 1 - r >= 0 and the left matrix is an M-matrix); verified by a unit delta datum: min = 3.0e-8 at r = 0.5, 2.0e-6 at r = 1, -0.106 at r = 2, -0.397 at r = 5` |
| 308 | `276156f3` | `Rule` | `Backward Euler DMP Unconditional` | `(I - r D_2) u^(n+1) = u^n with the M-matrix I - r D_2 satisfies the DMP for every r > 0 (verified: min 0.0040 > 0 at r = 50 for a unit delta datum); the price is first order accuracy in time` |
| 309 | `c5e7b7f0` | `Rule` | `Godunov Barrier for Linear Schemes` | `a linear monotone (positivity-preserving) scheme for advection is at most first order accurate (Godunov 1959); second order monotone schemes must be nonlinear (limiters, TVD)` |
| 310 | `6d5806cb` | `Rule` | `P1 Finite Element DMP and Acute Triangulations` | `the P1 stiffness off-diagonal entry for an interior edge is -(cot alpha + cot beta)/2 with alpha, beta the angles opposite the edge in its two triangles; it is nonpositive iff alpha + beta <= pi (Delaunay condition), and with all off-diagonals nonpositive the stiffness matrix is an M-matrix and the DMP holds (all angles non-obtuse is sufficient); verified on a rhombus over the edge (0,0)-(1,0) with apex heights 0.1, 0.5, 0.8: K = +2.4 (angle sum 315 degrees, DMP fails), 0 (sum 180) and -0.4875 (sum 128), identical to direct assembly of gradients` |
| 311 | `751cfc9a` | `Rule` | `Mass Lumping and Positivity of Parabolic FEM` | `the consistent mass matrix has positive entries but its inverse is not nonnegative, which violates positivity of the heat equation solution on coarse meshes; mass lumping plus the acute-angle condition restores the DMP for backward Euler` |
| 312 | `70ae5fdf` | `Rule` | `Discrete Maximum Principle for Elliptic Schemes` | `for the five-point Laplacian with Dirichlet data on a connected grid the solution lies between the minimum and maximum of the boundary data, and an interior extremum forces a constant (strong DMP); the same holds for any stencil with positive centre and nonpositive off-diagonals (diagonally dominant); see C04 for the lattice statements` |
| 313 | `ebc7c193` | `Rule` | `Weighted Maximum Principle for Variational Problems on Graphs` | `minimisers of the Dirichlet energy sum_(ij) w_ij (u_i - u_j)**2 with fixed boundary values satisfy min boundary <= u_i <= max boundary (harmonic functions of the graph Laplacian); the same holds for the p-Laplacian energy sum w_ij abs(u_i - u_j)**p for every p > 1 by truncation of u at the boundary extrema (truncation does not increase the energy)` |


### Part P08 — DISCRETE OPTIMAL CONTROL, DYNAMIC PROGRAMMING AND BELLMAN EQUATIONS  (leaves 314..394)


#### P08.C01 Discrete Pontryagin Principle and Lagrange Multipliers  (leaves 314..324, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 314 | `a0e4b718` | `Rule` | `Discrete Optimal Control Problem` | `minimise J = Phi(x_N) + sum_(k=0..N-1) L(x_k, u_k) subject to x_(k+1) = f(x_k, u_k), x_0 given, u_k in U (stage cost L, terminal cost Phi, dynamics f)` |
| 315 | `cdbb7fbe` | `Rule` | `Discrete Hamiltonian` | `H_k(x, u, lambda) = L(x, u) + lambda^T f(x, u) with the costate (adjoint) lambda_k; the adjoint variable is a Lagrange multiplier for the dynamics constraint x_(k+1) = f(x_k, u_k)` |
| 316 | `74101702` | `Rule` | `Discrete Necessary Conditions (Smooth Interior Case)` | `along an optimal pair, lambda_k = L_x(x_k, u_k) + f_x(x_k, u_k)^T lambda_(k+1) (backward adjoint recursion), lambda_N = Phi_x(x_N) (terminal transversality), and the stationarity L_u(x_k, u_k) + f_u(x_k, u_k)^T lambda_(k+1) = 0 for interior controls` |
| 317 | `81777ca8` | `Rule` | `Discrete Maximum Principle (Halkin, Holtzman, Boltyanskii)` | `for minimisation with u_k in a closed set U the minimum condition H_k(x_k, u_k, lambda_(k+1)) <= H_k(x_k, u, lambda_(k+1)) for all u in U holds if the set {(L(x,u), f(x,u)): u in U} is convex for each x (directional convexity); without convexity the discrete maximum principle can fail (Butkovskii, Halkin), unlike the continuous-time principle` |
| 318 | `452a999b` | `Rule` | `Discrete Gradient of the Cost` | `dJ/du_k = L_u(x_k, u_k) + f_u(x_k, u_k)^T lambda_(k+1) (a single backward adjoint sweep gives the full gradient at cost of about one forward plus one backward simulation, independent of the number of controls)` |
| 319 | `30ed3a64` | `Rule` | `Adjoint Method as Reverse-Mode Differentiation` | `the backward recursion for lambda_k is reverse-mode automatic differentiation through the time-stepper (checkpointing for memory); the discrete adjoint is the exact gradient of the discretised cost, the "discretise then optimise" gradient, which differs from the discretisation of the continuous adjoint by O(h**p)` |
| 320 | `a8f3d758` | `Rule` | `Second-Order Conditions and Riccati` | `the second variation of J along the optimal path is the quadratic form of the discrete Hessian H_uu with the Riccati-type recursion P_k = H_xx + f_x^T P_(k+1) f_x - (H_xu + f_x^T P_(k+1) f_u)(H_uu + f_u^T P_(k+1) f_u)**(-1)(...)^T (differential dynamic programming, Jacobson-Mayne); J has a strict local minimum if H_uu + f_u^T P_(k+1) f_u > 0 for all k` |
| 321 | `8ebaaf9c` | `Rule` | `State Constraints and the Discrete KKT System` | `for constraints g(x_k) <= 0 add multipliers mu_k >= 0 with complementarity mu_k^T g(x_k) = 0 and lambda_k = L_x + f_x^T lambda_(k+1) + g_x^T mu_k; the discrete problem is a nonlinear program with block-banded KKT matrix` |
| 322 | `76011598` | `Rule` | `Direct Transcription` | `a continuous optimal control problem is converted to a nonlinear program in (x_k, u_k) by quadrature of the cost and a one-step method for the dynamics (Euler, trapezoid, Hermite-Simpson, Gauss-Lobatto collocation); the KKT conditions of the NLP are a discretisation of Pontryagin's conditions that is consistent for suitable schemes (covector mapping principle)` |
| 323 | `3fcd0133` | `Rule` | `Covector Mapping Principle (Hager, Ross-Fahroo)` | `for a Runge-Kutta discretisation with positive weights b_i the KKT multipliers of the direct problem obey the adjoint scheme with coefficients a*_ij = b_j a_ji / b_i (again a RK method); they are consistent approximations of the continuous costate with an order determined by the order conditions of the pair (RK, adjoint RK) (Hager 2000)` |
| 324 | `76a3849f` | `Rule` | `Symplectic Adjoint` | `the state-costate system produced by a RK discretisation of the optimal control problem together with its adjoint scheme is a symplectic partitioned Runge-Kutta method (Sanz-Serna 2016), which conserves the bilinear form lambda^T delta x between a variation of the state and the costate (the basis of exact discrete adjoint gradients)` |


#### P08.C02 Linear-Quadratic Regulator and Riccati Recursion  (leaves 325..337, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 325 | `737874c8` | `Rule` | `Discrete LQ Problem` | `minimise (1/2) sum_(k=0..N-1)(x_k^T Q x_k + u_k^T R u_k) + (1/2) x_N^T Q_f x_N subject to x_(k+1) = A x_k + B u_k with Q >= 0, Q_f >= 0, R > 0; the optimal control is linear state feedback u_k = -K_k x_k` |
| 326 | `9e69bb73` | `Rule` | `Backward Riccati Recursion` | `P_N = Q_f, K_k = (R + B^T P_(k+1) B)**(-1) B^T P_(k+1) A, P_k = Q + A^T P_(k+1) A - A^T P_(k+1) B (R + B^T P_(k+1) B)**(-1) B^T P_(k+1) A; the optimal cost is x_0^T P_0 x_0/2` |
| 327 | `b741e4a4` | `Rule` | `Optimal Costate for LQ` | `lambda_k = P_k x_k (the gradient of the cost-to-go is linear in the state), satisfying the adjoint recursion lambda_k = Q x_k + A^T lambda_(k+1) and the stationarity R u_k + B^T lambda_(k+1) = 0; verified exactly with rationals for A = 6/5, B = 1/2, Q = 1, R = 2, Q_f = 3, N = 5, x_0 = 2: residuals 0 (exact)` |
| 328 | `95c5ff22` | `Rule` | `Worked LQ Example (scalar a = 6/5, b = 1/2, q = 1, r = 2, q_f = 3, N = 5)` | `P_5 = 3, P_4 = 1139/275 = 4.1418, P_3 = 45723/9275 = 4.9297, P_2 = 5.3922, P_1 = 5.6384, P_0 = 5.7626; gains K_4..K_0 = 0.6545, 0.8187, 0.9150, 0.9663, 0.9922; optimal cost for x_0 = 2 is 438273363718/38027351075 = P_0 x_0**2/2 exactly; random perturbations of the optimal control increased the cost (minimum increase 2.5e-3 over 200 samples)` |
| 329 | `e05fc1ec` | `Rule` | `Discrete Algebraic Riccati Equation (DARE)` | `P = Q + A^T P A - A^T P B (R + B^T P B)**(-1) B^T P A; for (A,B) stabilisable and (Q**(1/2), A) detectable the stabilising solution P >= 0 is unique and the closed loop A - B K_inf (K_inf = (R + B^T P B)**(-1) B^T P A) is Schur stable; scalar example above: P = 5.88044, K = 1.01676, closed-loop pole 0.6916` |
| 330 | `8162fa97` | `Rule` | `Riccati Recursion Convergence: for stabilisable and detectable data P_k` | `P (the DARE solution) as N - k -> infinity, at a geometric rate set by the spectral radius of the closed-loop matrix squared; the finite-horizon feedback converges to the infinite-horizon one` |
| 331 | `ad311935` | `Rule` | `Riccati Recursion Convergence Rate Measured` | `for the scalar example (a = 6/5, b = 1/2, q = 1, r = 2) the error ratios (P_(k+1) - P)/(P_k - P) of the backward recursion started from P = 3 are 0.547, 0.514, 0.496, 0.487, 0.482, 0.480, 0.479, 0.479, approaching the closed-loop pole squared 0.6916**2 = 0.4783` |
| 332 | `044c47eb` | `Rule` | `Hewer Iteration Measured` | `starting from the stabilising gain K_0 = 0.8 the scalar example gives P_K = 6.3333, 5.892463, 5.8804515, 5.88044196198, 5.880441961971 (errors 0.45, 1.2e-2, 9.5e-6, 6.0e-12, 2.7e-15): quadratic convergence of the policy iteration for LQR to the DARE solution 5.880441961971` |
| 333 | `64b363c0` | `Rule` | `Discrete LQR as a Variational Problem on Sequences` | `the cost is a quadratic functional of the control sequence, J(u) = (1/2) u^T H_N u + g^T u + c, with H_N = blockdiag(R) + Gamma^T blockdiag(Q, ..., Q, Q_f) Gamma (Gamma = the lower block-triangular impulse-response map from controls to states); the Riccati recursion is equivalent to a block-banded factorisation (LDL^T) of the KKT system of this problem, exploiting its stage structure` |
| 334 | `fd505140` | `Rule` | `Cost of the LQ Solution` | `the Riccati recursion costs O(N (n**3 + n**2 m + n m**2 + m**3)) flops for n states and m inputs, linear in the horizon N; an unstructured dense solve of the KKT system would cost O((N (n + m))**3)` |
| 335 | `d0c80005` | `Rule` | `Fixed-Gain Cost and Lyapunov Equation` | `the infinite-horizon cost of a fixed stabilising feedback u = -K x is x_0^T P_K x_0/2 with P_K the solution of the discrete Lyapunov equation P_K = Q + K^T R K + (A - B K)^T P_K (A - B K); the DARE solution minimises P_K (in the semidefinite order) over all stabilising K` |
| 336 | `59c5ce63` | `Rule` | `Hewer Policy Iteration for LQR` | `alternate P_i from the Lyapunov equation of the gain K_i and K_(i+1) = (R + B^T P_i B)**(-1) B^T P_i A; the iteration converges quadratically to the DARE solution from any stabilising initial K_0 with monotonically decreasing P_i (Hewer 1971)` |
| 337 | `455d65b4` | `Rule` | `Receding Horizon (MPC) and LQR` | `model predictive control solves the finite-horizon problem at every step and applies the first control; with terminal cost Q_f = P (the DARE solution) and no active constraint the receding horizon feedback equals the infinite-horizon LQR gain (Bitmead-Gevers-Wertz, Mayne et al.)` |


#### P08.C03 Dynamic Programming and the Bellman Equation  (leaves 338..348, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 338 | `b7050e0e` | `Rule` | `Principle of Optimality (Bellman)` | `an optimal policy has the property that whatever the initial state and first decision, the remaining decisions are optimal for the state resulting from the first decision; mathematically the value function satisfies the recursion V_k(x) = min_u [ L(x,u) + V_(k+1)(f(x,u)) ] with V_N = Phi` |
| 339 | `11704edb` | `Rule` | `Backward Induction` | `V_N = Phi, then for k = N-1 down to 0 compute V_k(x) = min_(u in U(x)) [ L(x,u) + V_(k+1)(f(x,u)) ] on the whole state space (or a grid) and record the minimising u*_k(x); the optimal path follows by forward simulation` |
| 340 | `cd37a982` | `Rule` | `Bellman Equation for Discounted Infinite Horizon` | `V(x) = max_(u in Gamma(x)) { F(x,u) + beta V(T(x,u)) } for V(x_0) = max sum_(t>=0) beta**t F(x_t, u_t) with x_(t+1) = T(x_t, u_t) and 0 <= beta < 1` |
| 341 | `9edbc0e9` | `Rule` | `Bellman Operator Is a Contraction` | `for 0 <= beta < 1 and bounded F the operator (T V)(x) = max_u { F(x,u) + beta V(T(x,u)) } is a beta-contraction in the sup norm, so V is its unique fixed point and value iteration V_(n+1) = T V_n converges geometrically: norm(V_n - V)_inf <= beta**n norm(V_0 - V)_inf` |
| 342 | `7ab5c92a` | `Rule` | `Monotonicity of the Bellman Operator` | `V <= W componentwise implies T V <= T W; with the contraction property this gives a monotone convergence of value iteration from sub- and supersolutions (bounds V_n <= V_(n+1) <= V when started from a subsolution)` |
| 343 | `a4e623ff` | `Rule` | `Curse of Dimensionality` | `grid based dynamic programming needs M**d states for M points per dimension in dimension d (times the number of controls per state), which confines direct tabulated DP to roughly d <= 5 or 6 and motivates approximate DP, DDP/iLQR, reinforcement learning and sparse-grid or neural value function approximation` |
| 344 | `98e257b3` | `Rule` | `Deterministic Finite Horizon DP Verified by Enumeration` | `for the 5-state, 3-action, horizon-6 problem with stage cost abs(s - 2) + abs(u)/2, terminal cost 3 abs(s - 3) and clipped dynamics s' = min(max(s + u, 0), 4), the DP value function V_0(s) = (9/2, 2, 1/2, 2, 9/2) for s = 0..4 equals the minimum over all 3**6 = 729 control sequences for every initial state (checked exactly in rationals)` |
| 345 | `1340ea96` | `Rule` | `Bellman Optimality for Stochastic Systems` | `V_k(x) = min_u [ L(x,u) + E[ V_(k+1)(x_(k+1)) ] ] with x_(k+1) = f(x,u,w), w random; for finite state Markov chains with transition matrices P_u the expectation is sum_y P_u(x,y) V_(k+1)(y), and the optimal policy is Markov (depends on x and k only) for additive costs` |
| 346 | `95736578` | `Rule` | `Q-Function (Action-Value) Form` | `Q(x,u) = L(x,u) + E V(x_next), V(x) = min_u Q(x,u); the Bellman optimality equation Q(x,u) = L(x,u) + E[ min_u' Q(x_next, u') ] is the fixed point equation solved by Q-learning (stochastic approximation of the contraction, Watkins-Dayan convergence under visiting and step-size conditions)` |
| 347 | `700347b7` | `Rule` | `Linear Programming Form` | `the optimal value function of a discounted finite MDP is the smallest V satisfying V(x) >= F(x,u) + beta sum_y P(y\|x,u) V(y) for all (x,u) (for maximisation take the componentwise smallest majorant): the LP min sum_x V(x) subject to these constraints (d'Epenoux)` |
| 348 | `ff50e392` | `Rule` | `Reward Shaping and Potential Functions` | `replacing the stage reward F(x,u,x') by F + beta Phi(x') - Phi(x) leaves optimal policies unchanged (Ng-Harada-Russell) and shifts the value function by -Phi(x), a discrete gauge transformation` |


#### P08.C04 Markov Decision Processes: Value and Policy Iteration (verified example)  (leaves 349..356, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 349 | `30050379` | `Rule` | `Value Iteration` | `V_(n+1) = T V_n converges to V* with norm(V_n - V*)_inf <= beta**n norm(V_0 - V*)_inf; a posteriori norm(V_(n+1) - V*)_inf <= (beta/(1 - beta)) norm(V_(n+1) - V_n)_inf, and the greedy policy pi_n of V_n satisfies norm(V^(pi_n) - V*)_inf <= (2 beta/(1 - beta)) norm(V_(n+1) - V_n)_inf (stopping criteria)` |
| 350 | `723dc268` | `Rule` | `Policy Iteration (Howard)` | `evaluate V^pi by solving (I - beta P_pi) V = r_pi, improve pi'(x) = argmax_u [ r(x,u) + beta sum_y P(y\|x,u) V^pi(y) ]; terminates after finitely many iterations (at most the number of deterministic policies) with monotone improvement V^(pi_(n+1)) >= V^(pi_n)` |
| 351 | `9897854c` | `Rule` | `Policy Iteration as Newton Method` | `the Bellman optimality equation F(V) = T V - V = 0 is piecewise affine; policy iteration is Newton's method for it (Puterman-Brumelle), converging superlinearly; the number of iterations is typically tiny (here 3) compared with the 400 value-iteration sweeps to machine precision` |
| 352 | `a0f2aa7d` | `Rule` | `Value Iteration Contraction Rate Measured` | `for the 3-state, 2-action discounted example (beta = 9/10) the error ratio per sweep is 0.872, 0.892, 0.891, 0.900, 0.898 (<= beta = 0.9), converging as beta**n` |
| 353 | `210829d6` | `Rule` | `Exact Solution of the 3-State Example: states 0,1,2 with action 0 transitions [[1/2,1/2,0],[0,1/2,1/2],[1/3,1/3,1/3]], rewards (1, 0, 2) and action 1 transitions (0` | `2, 1 -> 0, 2 -> 1) with rewards (0, 3, 1); the optimal policy is (0, 1, 0) with V* = (470/29, 510/29, 3520/203) = (16.2069, 17.5862, 17.3399), obtained by policy iteration in 3 iterations and equal to the 400-sweep value iteration limit to 8e-18; the Bellman residual of V* is exactly 0` |
| 354 | `a2013d1d` | `Rule` | `Policy Gradient Contrast` | `V^pi as a function of pi is not concave in general, but the performance difference lemma V^pi'(x) - V^pi(x) = (1/(1 - beta)) E_(y ~ d^pi'_x) [ A^pi(y, pi') ] holds exactly (A = advantage); direct policy search lacks the contraction structure of the Bellman equation` |
| 355 | `fa71d1f6` | `Rule` | `Average Cost and Relative Value Iteration` | `for ergodic MDPs the average-cost optimality equation g + h(x) = min_u [ c(x,u) + sum_y P(y\|x,u) h(y) ] defines gain g and bias h (h unique up to a constant); relative value iteration subtracts h_n(x_ref) each step to keep the iterates bounded` |
| 356 | `d3c25ccc` | `Rule` | `Computational Cost of Policy and Value Iteration` | `for S states and A actions one value iteration sweep costs O(S**2 A) (dense P), a policy evaluation O(S**3) by LU (or O(S**2) per Gauss-Seidel sweep); iteration counts of value iteration grow as log(1/eps)/(1 - beta)` |


#### P08.C05 Optimal Stopping and the Secretary Problem (exact)  (leaves 357..359, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 357 | `0bc0aa39` | `Rule` | `Snell Envelope / Optimal Stopping Bellman` | `V_n = max( g(X_n), E[ V_(n+1) \| F_n ] ) with V_N = g(X_N); the optimal stopping time is the first n with g(X_n) >= V_n (Snell envelope: the smallest supermartingale dominating g)` |
| 358 | `d63b39cb` | `Rule` | `Secretary Problem Dynamic Program` | `candidates arrive in uniform random order, n total; after rejecting i candidates the value is W_i = (1/(i+1)) max((i+1)/n, W_(i+1)) + (i/(i+1)) W_(i+1), W_n = 0; stop at relatively best candidate j iff j/n >= W_j; the win probability of the optimal policy is W_0` |
| 359 | `d1567968` | `Rule` | `Secretary Threshold Rule: reject the first r - 1 candidates then accept the first one better than all previous, win probability P(n, r) = ((r-1)/n) sum_(j=r..n) 1/(j-1) for r >= 2 and 1/n for r = 1; the maximiser r* equals the smallest r with sum_(j=r+1..n) 1/(j-1) <= 1, r*/n` | `1/e and P -> 1/e = 0.36788 as n -> infinity` |


#### P08.C06 Secretary Problem Optimal Values (exact for small n, DP equals threshold rule for every n listed)  (leaves 360..373, 14 leaves)

| ord | key | kind | expression | optimal r* (first accepted candidate index) and success probability |
|---:|:---|:---|:---|:---|
| | | | **Exact fractions** | |
| 360 | `340ca71c` | `Row` | `1` | `r* = 1, P = 1` |
| 361 | `370cabd5` | `Row` | `2` | `r* = 1 (tied with r = 2), P = 1/2` |
| 362 | `360caa42` | `Row` | `3` | `r* = 2, P = 1/2` |
| 363 | `310ca263` | `Row` | `4` | `r* = 2, P = 11/24 = 0.45833` |
| 364 | `300ca0d0` | `Row` | `5` | `r* = 3, P = 13/30 = 0.43333` |
| 365 | `330ca589` | `Row` | `6` | `r* = 3, P = 77/180 = 0.42778` |
| 366 | `320ca3f6` | `Row` | `7` | `r* = 3, P = 29/70 = 0.41429` |
| 367 | `3d0cb547` | `Row` | `8` | `r* = 4, P = 459/1120 = 0.40982` |
| | | | **Decimal values** | |
| 368 | `3c0cb3b4` | `Row` | `9` | `r* = 4, P = 0.405952` |
| 369 | `1beb2a44` | `Row` | `10` | `r* = 4, P = 0.398690` |
| 370 | `8df2997f` | `Row` | `20` | `r* = 8, P = 0.384209` |
| 371 | `83e140a0` | `Row` | `50` | `r* = 19, P = 0.374275` |
| 372 | `6733d49c` | `Row` | `100` | `r* = 38, P = 0.371043` |
| 373 | `43ad5579` | `Row` | `infinity` | `r*/n -> 1/e = 0.367879, P -> 1/e` |


#### P08.C07 Shortest Paths, Viterbi and Combinatorial Dynamic Programming  (leaves 374..381, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 374 | `b4b10aaf` | `Rule` | `Bellman-Ford Equation for Shortest Paths` | `the distance d(v) from a source satisfies d(s) = 0, d(v) = min_(u: (u,v) in E) ( d(u) + w(u,v) ); Bellman-Ford iterates this relaxation n - 1 times in O(n m) and detects negative cycles by a further improving sweep (negative cycle iff the n-th sweep changes some d); checked on a 5-node digraph: d = (0, 3, 1, 4, 7) equals brute-force enumeration of all simple paths` |
| 375 | `d38abf40` | `Rule` | `Dijkstra Algorithm` | `for nonnegative weights settle vertices in increasing distance order with a priority queue, O(m + n log n) with a Fibonacci heap (O((n + m) log n) with a binary heap); a label-setting version of the same Bellman equation` |
| 376 | `c614e7d0` | `Rule` | `Floyd-Warshall` | `D^(k)(i,j) = min(D^(k-1)(i,j), D^(k-1)(i,k) + D^(k-1)(k,j)) over intermediate vertices 1..k gives all-pairs shortest paths in O(n**3); the min-plus matrix product structure gives APSP by repeated squaring in O(n**3 log n)` |
| 377 | `d6894933` | `Rule` | `Viterbi Algorithm` | `for an HMM with transition a_ij and emission b_j(o_t), delta_t(j) = max_i delta_(t-1)(i) a_ij b_j(o_t) gives the most likely state sequence in O(T S**2) by dynamic programming (the dynamic programming principle for the max-product semiring); stable in the log domain` |
| 378 | `48ac76aa` | `Rule` | `Edit Distance Recursion` | `D(i,j) = min( D(i-1,j) + 1, D(i,j-1) + 1, D(i-1,j-1) + [a_i != b_j] ) computes Levenshtein distance in O(m n) time and O(min(m,n)) space (rolling rows); Hirschberg gives O(m n) time with linear space for the alignment itself` |
| 379 | `281f62be` | `Rule` | `Knapsack and Resource Allocation DP` | `V(i, c) = max( V(i-1, c), v_i + V(i-1, c - w_i) ) solves 0/1 knapsack in O(n C) pseudo-polynomial time (the problem is NP-hard in the bit length of C); the optimal substructure is the Bellman principle for sequential decisions on the remaining capacity` |
| 380 | `14a20a00` | `Rule` | `Optimal Control as Shortest Path on the State-Time Graph` | `a finite-horizon deterministic control problem on a state grid is a shortest path problem on a layered graph with edge costs L(x,u); backward DP is the Bellman-Ford recursion on the DAG (O(number of edges), no negative cycle issue)` |
| 381 | `e83b8783` | `Rule` | `Semiring View of Dynamic Programming` | `shortest path (min,+), widest path (max,min), Viterbi (max,x), counting paths (+,x) and forward-backward probabilities (+,x) are the same dynamic programme in different commutative semirings; the discrete Bellman equation is the linear equation x = A x + b in the tropical semiring` |


#### P08.C08 Discrete Mechanics and Optimal Control (DMOC), Differential Dynamic Programming, MPC  (leaves 382..388, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 382 | `c9eb7803` | `Rule` | `DMOC (Junge-Marsden-Ober-Blobaum)` | `discretise the Lagrange-d'Alembert principle for a controlled mechanical system, delta sum_k L_d(q_k, q_(k+1)) + sum_k (F_d^-(q_k, q_(k+1), u_k) delta q_k + F_d^+ delta q_(k+1)) = 0, and minimise sum_k C_d(q_k, q_(k+1), u_k) subject to the resulting discrete forced Euler-Lagrange equations; the constraint inherits symplecticity and momentum preservation (with forcing), so energy and momentum behave correctly under control` |
| 383 | `cf9dca18` | `Rule` | `DMOC Consistency` | `the dynamic constraint is satisfied exactly by a variational integrator (symplectic-momentum preserving with forces), and the KKT system of the resulting nonlinear program is a consistent discretisation of the continuous necessary conditions with a covector mapping principle (Ober-Blobaum, Junge, Marsden 2011)` |
| 384 | `68b92a95` | `Rule` | `Iterative LQR (iLQR) and DDP` | `at the current trajectory linearise f and quadraticise the cost, solve the LQ backward recursion for a feedforward k_t and feedback K_t, update u_t <- u_t + alpha k_t + K_t (x_t - x_t_old) with a line search over alpha; iLQR drops the second derivatives of f that DDP keeps; DDP converges quadratically near a minimiser (Murray-Yakowitz), iLQR as a Gauss-Newton-type method linearly to superlinearly (Jacobson-Mayne, Li-Todorov, Tassa)` |
| 385 | `c33081ec` | `Rule` | `Cost and Regularisation of iLQR/DDP` | `one iteration costs O(N (n**3 + n**2 m + n m**2 + m**3)), linear in the horizon; regularise Q_uu + mu I (Levenberg-Marquardt style) to keep the backward pass positive definite; failure mode: an indefinite Q_uu without regularisation gives non-descent steps` |
| 386 | `1e19bf52` | `Rule` | `Model Predictive Control Optimality` | `for a stabilising terminal cost V_f and terminal set X_f with V_f(f(x, kappa(x))) - V_f(x) <= -L(x, kappa(x)) the finite-horizon value function is a Lyapunov function of the closed loop and constraints are recursively feasible (Mayne-Rawlings-Rao-Scokaert); sub-optimality for horizon N decays as the horizon grows (turnpike or exponential sensitivity assumptions)` |
| 387 | `cb591974` | `Rule` | `Pseudospectral Optimal Control` | `Legendre-Gauss-Lobatto collocation of the state and control gives an NLP whose KKT multipliers approximate the costate with spectral accuracy for smooth problems (Elnagar-Kazemi-Razzaghi, Fahroo-Ross, Garg-Rao); the differentiation matrix is the SBP GLL matrix above` |
| 388 | `531d1f1b` | `Rule` | `Direct Single versus Multiple Shooting` | `single shooting optimises over u only and is sensitive (unstable for unstable dynamics); multiple shooting adds node states with continuity constraints, giving a banded NLP that is stable and parallelisable (Bock-Plitt); both converge to the same optimum for exact integrators` |


#### P08.C09 Discretised Hamilton-Jacobi-Bellman Equations  (leaves 389..394, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 389 | `2b50a594` | `Rule` | `Semi-Lagrangian Discretisation of HJB: for the discounted problem with rate lambda the scheme V(x) = min_u [ h L(x,u) + e**(-lambda h) V(x + h f(x,u)) ] (interpolated off-grid) is monotone and consistent; its fixed point converges to the viscosity solution as h` | `0 with rate O(sqrt(h)) in general and O(h) for semiconcave data (Falcone-Ferretti)` |
| 390 | `60551e1e` | `Rule` | `Kushner-Dupuis Markov Chain Approximation` | `upwind finite differences for the HJB give transition probabilities of a discrete controlled Markov chain with the correct local mean and variance; the chain's dynamic programming equation is the finite-difference scheme, so convergence follows from weak convergence of the chain` |
| 391 | `84d99ee2` | `Rule` | `Barles-Souganidis Convergence Theorem` | `a scheme that is monotone, stable and consistent converges locally uniformly to the viscosity solution of a second order degenerate elliptic or parabolic equation that has a strong comparison principle; for fully nonlinear problems the convergence rates of monotone schemes are known in general only as fractional powers of h (Krylov, Barles-Jakobsen)` |
| 392 | `99eef28f` | `Rule` | `Policy Iteration for HJB` | `alternate linear PDE solve for fixed control and pointwise minimisation of the Hamiltonian; for the discretised problem policy iteration is Newton's method with global monotone convergence (Bokanowski-Maroso-Zidani)` |
| 393 | `cf1314d0` | `Rule` | `Discretisation of the Pontryagin and HJB Views` | `the discrete costate lambda_k = dV_k/dx (x_k) along an optimal path, so the costate recursion is the differentiated Bellman equation; this identity holds exactly for smooth V_k (envelope theorem)` |
| 394 | `8a90bf66` | `Rule` | `Envelope Theorem for the Value Function` | `dV_k/dx = L_x(x, u*) + f_x(x,u*)^T dV_(k+1)/dx (x_(k+1)) at an optimal interior control u*, since the derivative of the minimand with respect to u vanishes; this reproduces the adjoint recursion and the LQ relation lambda_k = P_k x_k` |


### Part P09 — DISCRETE CALCULUS OF VARIATIONS ON GRAPHS  (leaves 395..433)


#### P09.C01 Dirichlet Energy, Harmonic Functions and Electrical Networks  (leaves 395..408, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 395 | `9888b3b9` | `Rule` | `Weighted Graph Variational Setting: G = (V, E, w) with edge weights (conductances) w_ij >= 0; for u: V` | `R the Dirichlet energy is E(u) = (1/2) sum_(i,j) w_ij (u_i - u_j)**2 = u^T L u with L = D - W the graph Laplacian (each unordered edge counted once in u^T L u = sum_(edges) w_ij (u_i - u_j)**2); see C05 for L and the incidence matrix` |
| 396 | `7af58ca0` | `Rule` | `Discrete Dirichlet Principle` | `with u fixed on a boundary set B, the minimiser of E over the interior values is the unique harmonic extension (L u)_i = 0 for i not in B (connected graph, B nonempty); the minimum is u_B^T S u_B with S = L_BB - L_BI L_II**(-1) L_IB the Schur complement (Dirichlet-to-Neumann map); verified on K4 with potentials 1 and 0 at two nodes: energy 2 = 1/R_eff and random perturbations never lower it` |
| 397 | `fc3c638c` | `Rule` | `Effective Resistance by Dirichlet Principle` | `1/R_eff(a,b) = min { sum_(edges) w_ij (u_i - u_j)**2 : u_a = 1, u_b = 0 } (conductance form of the Dirichlet principle); R_eff(a,b) = (e_a - e_b)^T L^+ (e_a - e_b) with L^+ the pseudoinverse` |
| 398 | `7ee77afd` | `Rule` | `Thomson Principle` | `R_eff(a,b) = min { sum_(edges) r_ij f_ij**2 : f a unit flow from a to b } over flows satisfying Kirchhoff's current law, with r_ij = 1/w_ij; the minimiser is the electrical flow f_ij = w_ij (u_i - u_j) from the potential u; verified on the triangle (unit resistors): min flow energy 2/3 = R_eff over a grid of flow splits` |
| 399 | `d7f588ea` | `Rule` | `Dirichlet and Thomson Are Dual (Lagrange Duality)` | `the potential problem (min over u with u_a - u_b = 1) and the flow problem (min over unit flows) are convex dual quadratic programs with equal optimal values, 1/R_eff and R_eff respectively scaled; strong duality gives the equality of the minima` |
| 400 | `fac96b30` | `Rule` | `Rayleigh Monotonicity` | `increasing any conductance w_e never increases any effective resistance R_eff(a,b); verified on a weighted 5-vertex graph by doubling one edge conductance: R_eff(0,3) decreases from 263/571 = 0.4606 to 407/905 = 0.4497` |
| 401 | `ee8febb0` | `Rule` | `Effective Resistance Values (exact rationals)` | `path with unit resistors R_eff(0, n-1) = n - 1 (R_eff = 5 for six vertices); cycle C_n with unit resistors R_eff(0,k) = k (n - k)/n (R_eff(0,3) = 3/2 and R_eff(0,1) = 5/6 for n = 6); complete graph K_n unit resistors R_eff = 2/n (K4: 1/2); all checked by exact solves` |
| 402 | `b1df8010` | `Rule` | `Foster's Theorem` | `sum over the edges of w_e R_eff(e) = n - 1 for any connected weighted graph with n vertices; verified exactly on K4 (6 * 1/2 = 3) and on a weighted 5-vertex graph with 7 edges (sum 4 = n - 1)` |
| 403 | `aff80c06` | `Rule` | `Effective Resistance Is a Metric` | `R_eff(a,c) <= R_eff(a,b) + R_eff(b,c) and it is the squared Euclidean distance of the embedding x_i = L^(+1/2) e_i; commute time for the random walk is 2 W R_eff(a,b) with W = total weight (Chandra et al.)` |
| 404 | `4891408e` | `Rule` | `Maximum Principle for Harmonic Functions` | `a function harmonic at all interior vertices of a connected finite graph attains its extrema on the boundary; uniqueness of the Dirichlet problem and the maximum principle follow from the M-matrix structure of L_II (see the DMP chapter)` |
| 405 | `ef2c8735` | `Rule` | `Discrete Laplace Equation as Euler-Lagrange Equation` | `the first variation of E(u) = u^T L u gives L u = 0; with a source f the Poisson equation L u = f is the Euler equation of E(u) - 2 f^T u (solvable iff sum f_i = 0 on a connected graph without boundary)` |
| 406 | `450fc7b3` | `Rule` | `Discrete Green Identity` | `u^T L v = sum_(edges) w_ij (u_i - u_j)(v_i - v_j) = v^T L u, so u^T L u >= 0 with equality iff u is constant on each connected component (the discrete integration by parts for the graph gradient and divergence, see C05)` |
| 407 | `af5f8df3` | `Rule` | `Courant-Fischer and Poincare Inequality` | `lambda_2(L) = min { u^T L u / u^T u : u orthogonal to constants }; the Poincare inequality norm(u - mean u)**2 <= (1/lambda_2) u^T L u is the variational characterisation of the spectral gap` |
| 408 | `5ef4b6ec` | `Rule` | `Variational Characterisation of Eigenvalues` | `lambda_k(L) = min over k-dimensional subspaces of max Rayleigh quotient (Courant-Fischer); the eigenvalues are critical values of the Dirichlet energy on the unit sphere with orthogonality constraints (basis of spectral clustering and graph Fourier transforms)` |


#### P09.C02 Total Variation, Coarea Formula and Cuts  (leaves 409..417, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 409 | `b4bbea68` | `Rule` | `Graph Total Variation: TV_w(u) = sum_(edges) w_ij abs(u_i - u_j) (anisotropic, edge-based); it is convex, positively homogeneous, invariant under u` | `u + c and the l1 analogue of the Dirichlet energy` |
| 410 | `f0120b45` | `Rule` | `Discrete Coarea Formula` | `TV_w(u) = integral_(-inf..inf) Cut_w({u > t}) dt with Cut_w(S) = sum_(i in S, j not in S) w_ij the weight of the cut (exact for every u, proved by integrating the indicator of t between u_i and u_j); verified in exact rationals on a 4-vertex graph: TV = 32 = integral of the cut weights` |
| 411 | `a72731b8` | `Rule` | `Cut Weights and Minimal Surfaces` | `minimising Cut_w(S) subject to terminal constraints (s in S, t not in S) is the minimum cut problem, dual to maximum flow (max-flow min-cut theorem, Ford-Fulkerson); with the coarea formula the minimisers of TV-based energies with a fidelity term are obtained by thresholding (Chambolle-Darbon)` |
| 412 | `0184b3da` | `Rule` | `Total Variation Denoising on a Graph` | `minimise (1/2) sum_i (u_i - y_i)**2 + lambda TV_w(u); strictly convex with a unique minimiser; for two vertices joined by a unit edge and y = (0, 2), lambda = 1/2 the minimiser is (lambda, 2 - lambda) = (1/2, 3/2) (verified by grid search), and for lambda >= 1 it is the mean (1, 1)` |
| 413 | `b65a6438` | `Rule` | `Level-Set Decomposition of TV Denoising` | `the minimiser of the TV denoising problem with data y satisfies, for each threshold t, that its level sets {u > t} minimise the cut-plus-fidelity energy Cut_w(S) + (1/lambda) sum_(i in S)(t - y_i) (Chambolle, Darbon-Sigelle); this reduces TV denoising to a parametric max-flow` |
| 414 | `25ab9947` | `Rule` | `Taut String and 1D Total Variation Denoising` | `on a path graph the TV denoising solution is the derivative of the taut string through the corridor of width lambda around the cumulative sums of y (Davies-Kovac, Condat); a linear-time exact algorithm exists` |
| 415 | `97415fc5` | `Rule` | `Graph Cuts and Ising Energies` | `the energy sum_i D_i(x_i) + sum_(ij) V_ij(x_i, x_j) on binary labels is minimisable exactly by a minimum s-t cut iff each pairwise term is submodular (V(0,0) + V(1,1) <= V(0,1) + V(1,0)) (Kolmogorov-Zabih); multi-label with convex V by Ishikawa, with expansion moves giving factor 2 approximations for metric V` |
| 416 | `33476653` | `Rule` | `Isoperimetric and Cheeger Constants on Graphs` | `h(G) = min_S Cut(S)/min(vol S, vol(V - S)) and the Cheeger inequality lambda_2/2 <= h <= sqrt(2 lambda_2) (normalised Laplacian); the Cheeger constant is the discrete isoperimetric problem, with the coarea formula relating the l1 and l2 Rayleigh quotients (the proof of the hard direction): see C05` |
| 417 | `3a6b36c0` | `Rule` | `Graph Cut Via Coarea for Spectral Relaxation` | `relaxing 1_S to a real vector gives the Rayleigh quotient u^T L u/(u^T D u); thresholding the Fiedler vector at the best sweep cut gives a set of conductance at most sqrt(2 lambda_2) (Cheeger sweep)` |


#### P09.C03 p-Laplacian and Other Graph Energies  (leaves 418..428, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 418 | `c0eaa6fd` | `Rule` | `Graph p-Laplacian Energy` | `E_p(u) = (1/p) sum_(ij) w_ij abs(u_i - u_j)**p for p >= 1 (the case p = 2 is the Dirichlet energy, p = 1 is total variation); for p > 1 strictly convex modulo constants; the Euler-Lagrange equation is (Delta_p u)_i = sum_j w_ij abs(u_i - u_j)**(p-2)(u_i - u_j) = 0 at interior vertices` |
| 419 | `abb49e45` | `Rule` | `Infinity Harmonic Extension: as p` | `infinity the minimisers of E_p with Dirichlet data converge to absolutely minimal Lipschitz extensions (infinity-harmonic functions: u_i = (max_j u_j + min_j u_j)/2 over neighbours on the graph, Lazarus-Loeb-Propp-Ullman tug-of-war game values, on graphs not quite unique without strict conditions)` |
| 420 | `6a2a92f9` | `Rule` | `Tug-of-War Games and Infinity Laplacian` | `the value of the discrete tug-of-war game u(x) = (max_(y ~ x) u(y) + min_(y ~ x) u(y))/2 is the unique solution of the discrete infinity Laplace equation with given boundary data on a finite connected graph (Peres-Schramm-Sheffield-Wilson in the continuum limit)` |
| 421 | `b26933ad` | `Rule` | `Laplacian Regularisation and Semi-Supervised Learning` | `minimise sum_(labelled) (u_i - y_i)**2 + mu u^T L u (Zhu-Ghahramani-Lafferty, Belkin-Niyogi); for hard constraints u_i = y_i this is the harmonic extension; the solution at unlabeled points is the random walk hitting probability average of the labels (C04 random walk correspondence)` |
| 422 | `fdfa041e` | `Rule` | `Continuum Limit of Graph Dirichlet Energy: for points sampled from density rho on a domain with kernel weights w_ij = eta_eps(x_i - x_j), (1/(n eps**(d+2))) u^T L u` | `sigma_eta integral norm(grad u)**2 rho**2 dx (in the sense of Gamma-convergence) when eps -> 0 with eps n**(1/d) -> infinity (Garcia Trillos-Slepcev); the graph p-Laplacian and total variation have analogous Gamma-limits (Garcia Trillos-Slepcev, arXiv 2211.15223 for nonlocal perimeters)` |
| 423 | `fcb47eca` | `Rule` | `Ginzburg-Landau on Graphs: E_eps(u) = (eps/2) u^T L u + (1/(4 eps)) sum_i (u_i**2 - 1)**2 Gamma-converges to the graph cut (times a constant) as eps` | `0 for binary labelling (Bertozzi-Flenner, van Gennip-Bertozzi); gradient flow with the discrete gradient or convex splitting discretisations decays E_eps unconditionally` |
| 424 | `0938abf6` | `Rule` | `MBO Threshold Dynamics on Graphs: alternate heat diffusion u <- e**(-tau L) u and thresholding u` | `sign(u) to approximate motion by mean curvature (graph mean curvature flow) for graphs (Merkurjev-Kostic-Bertozzi); each step is a spectral truncation of exp(-tau L)` |
| 425 | `c9cc02ca` | `Rule` | `Random Walk Dirichlet Problem` | `the harmonic extension u_i = E_i[ u(X_tau) ] with tau the hitting time of B for the random walk with transition probabilities w_ij/d_i (the probabilistic form of the Dirichlet principle, see C04)` |
| 426 | `6b392d13` | `Rule` | `Graph Wave and Schrodinger Equations as Variational Principles` | `the action S = (1/2) integral ( norm(u')**2 - u^T L u ) dt on a graph has Euler-Lagrange equation u'' = -L u (the graph wave equation); the discrete-time variational integrator is the leapfrog u_(n+1) - 2u_n + u_(n-1) = -h**2 L u_n, stable iff h**2 lambda_max(L) <= 4 (hence h <= 2/sqrt(lambda_max))` |
| 427 | `9e899f48` | `Rule` | `Leapfrog Stability on Graphs` | `with eigenvalues lambda_k of L the leapfrog modes satisfy theta_k = 2 arcsin(h sqrt(lambda_k)/2); the scheme is stable iff h sqrt(lambda_max) <= 2; lambda_max <= 2 d_max (maximum degree d_max, Gershgorin) gives the sufficient step h <= sqrt(2/d_max)` |
| 428 | `237d3b2c` | `Rule` | `Discrete Minimal Surfaces and Mean Curvature Flow (Pointer)` | `the cotangent Laplacian of a triangle mesh is the gradient of the area functional (Pinkall-Polthier: grad A(x)_i = (1/2) sum_j (cot alpha_ij + cot beta_ij)(x_i - x_j)); the discrete Dirichlet energy of a map equals the area for conformal maps; details and curvature in C05` |


#### P09.C04 Variational Problems on Graphs: Computational Facts  (leaves 429..433, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 429 | `c0f5e4da` | `Rule` | `Dirichlet Problem Solve Cost` | `solving L_II u_I = -L_IB u_B costs O(n**1.5) flops for planar graphs by nested dissection, O(n log n) expected with near-linear-time Laplacian solvers (Spielman-Teng) and O(n) memory for conjugate gradients with multigrid or graph preconditioners; the condition number of L_II is bounded by the effective-resistance diameter` |
| 430 | `29103c76` | `Rule` | `Conjugate Gradient on Graph Laplacians` | `iteration count to reduce the error by a factor eps is O(sqrt(kappa) log(1/eps)) with kappa = lambda_max/lambda_min of L_II; for grid graphs kappa ~ N**2 giving O(N) iterations; preconditioners (incomplete Cholesky, algebraic multigrid) reduce it to O(1) iterations for well-structured graphs` |
| 431 | `6cce154b` | `Rule` | `Variational Characterisation of PageRank` | `the PageRank vector x solves min (1 - alpha) norm(x - s)**2... in the symmetric case the personalised PageRank minimises (1-alpha)/alpha norm(x - s)**2_(D**(-1)) + x^T (I - D**(-1/2) W D**(-1/2)) x (Zhou-Scholkopf style regularisation); the linear system (I - alpha P) x = (1 - alpha) s is its Euler-Lagrange equation` |
| 432 | `1c257397` | `Rule` | `Total Variation Minimisation Algorithms` | `for graphs the primal-dual hybrid gradient (Chambolle-Pock) iteration with dual variable on edges converges as O(1/k) for the ergodic gap (O(1/k**2) with strong convexity), each iteration O(number of edges); the exact parametric max-flow solution costs O(n m log(n**2/m)) with push-relabel` |
| 433 | `d19d2c23` | `Rule` | `Graph Cut Algorithms` | `Edmonds-Karp O(V E**2), Dinic O(V**2 E), push-relabel O(V**3) (highest label O(V**2 sqrt(E))), Boykov-Kolmogorov (practical on vision graphs); the min cut equals the max flow (strong duality of the cut LP)` |


### Part P10 — ORDER THEORY, SYMMETRY AND ADJOINT METHODS FOR GEOMETRIC INTEGRATION  (leaves 434..450)


#### P10.C01 Adjoint, Symmetric and Reversible Methods  (leaves 434..441, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 434 | `368a111d` | `Rule` | `Adjoint Method` | `the adjoint of a one-step method Phi_h is Phi_h^* = Phi_(-h)**(-1); a method is symmetric (time-reversible) if Phi_h^* = Phi_h, equivalently Phi_h o Phi_(-h) = identity (Hairer-Lubich-Wanner Section on symmetric methods)` |
| 435 | `899fed01` | `Rule` | `Symmetric Methods Have Even Order: the order of a symmetric one-step method is even (the leading error term must be invariant under h` | `-h combined with inversion, which odd powers of h violate); this agrees with the measured orders 2, 4, 6, 8 of Verlet, Suzuki 4, Yoshida 6, Yoshida 8` |
| 436 | `018044a3` | `Rule` | `Composition with the Adjoint` | `Phi_(h/2) o Phi_(h/2)^* is symmetric with order at least that of Phi (second order if Phi is first order): symplectic Euler composed with its adjoint gives Verlet (kick-drift-kick or drift-kick-drift depending on the order)` |
| 437 | `36b2f32a` | `Rule` | `Adjoint of Common Methods` | `the adjoint of explicit Euler is implicit Euler (y_(n+1) = y_n + h f(y_(n+1))); the adjoint of symplectic Euler (p first) is symplectic Euler with q first; the implicit midpoint rule, the trapezoid rule, Gauss collocation and Lobatto IIIA, IIIB are self-adjoint` |
| 438 | `452e279e` | `Rule` | `Reversible Differential Equations` | `y' = f(y) is rho-reversible if f(rho y) = -rho f(y) for an involution rho; mechanical systems with H(q,p) = H(q,-p) are reversible with rho(q,p) = (q,-p); a symmetric method Phi_h satisfies rho Phi_h rho = Phi_h**(-1) (it is rho-reversible)` |
| 439 | `39d540d2` | `Rule` | `Reversible Methods and Long-Time Behaviour` | `for integrable reversible systems symmetric methods have linear error growth and near-conservation of the integrals over long times, similar to symplectic methods (reversible KAM theory, Hairer-Lubich-Wanner)` |
| 440 | `520aeadd` | `Rule` | `Symmetric Composition of Order Increase` | `composing the symmetric method Phi_h as Phi_(gamma_1 h) ... Phi_(gamma_s h) with palindromic coefficients preserves symmetry and raises the order by 2 with the triple jump; the Suzuki fractal uses five factors with the 1/(4 - 4**(1/3)) weight and gives order 4 from order 2` |
| 441 | `06c27e6e` | `Rule` | `Time Transformation and Symmetry: an h-dependent time rescaling t` | `tau with dt = g(y) dtau preserves reversibility if g is an even function of the reversing variables; combined with a symmetric method it keeps the long-time structure with adaptive steps (Hairer-Soderlind, Stoffer)` |


#### P10.C02 Order Conditions, Trees and Counts  (leaves 442..450, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 442 | `c0ca1054` | `Rule` | `Rooted Trees by Order` | `the number of rooted trees with p vertices is 1, 1, 2, 4, 9, 20, 48, 115, 286, 719, 1842, 4766 for p = 1..12 (OEIS A000081, computed by the recurrence a(n+1) = (1/n) sum_(k=1..n) (sum_(d\|k) d a(d)) a(n-k+1))` |
| 443 | `ce65c2be` | `Rule` | `Number of Runge-Kutta Order Conditions` | `a Runge-Kutta method has order p iff one condition per rooted tree with at most p vertices holds: the cumulative counts are 1, 2, 4, 8, 17, 37, 85, 200, 486 for p = 1..9 (sums of the rooted-tree numbers); for explicit methods the minimal stage counts are 1, 2, 3, 4, 6, 7, 9, 11 for p = 1..8 (Butcher barriers)` |
| 444 | `88cda7fd` | `Rule` | `Free Lie Algebra Dimensions (Witt Formula)` | `the number of independent order conditions of splitting methods for two operators at degree n equals the dimension of the degree-n part of the free Lie algebra on two generators, 1/n sum_(d\|n) mu(d) 2**(n/d): 2, 1, 2, 3, 6, 9, 18, 30 for n = 1..8 (computed); on three generators 3, 3, 8, 18, 48, 116 for n = 1..6` |
| 445 | `bcfbf537` | `Rule` | `Order Conditions for Symmetric Composition` | `for symmetric compositions of a symmetric second-order method the nonzero conditions occur at odd degrees only: order 4 needs sum gamma_i = 1 and sum gamma_i**3 = 0, order 6 adds conditions on sum gamma_i**5 and mixed terms (the number of conditions grows as the dimension of the odd part of the free Lie algebra)` |
| 446 | `af7a5a75` | `Rule` | `Symplectic Order Conditions Are Fewer` | `for a symplectic RK method the order conditions of two rooted trees that are re-rootings of the same free tree are equivalent (Sanz-Serna-Abia, Calvo-Sanz-Serna), so the number of independent conditions is smaller than the number of rooted trees` |
| 447 | `401d6671` | `Rule` | `Stage Order and Order Reduction` | `a collocation method with s stages has stage order s and classical order 2s (Gauss); on stiff problems and DAEs the observed order can fall toward the stage order (order reduction, Hairer-Lubich-Roche)` |
| 448 | `dab37f82` | `Rule` | `Nystrom Order Conditions for q'' = f(q)` | `the order conditions for RKN methods are indexed by special rooted trees (Nystrom trees) and are fewer than for the equivalent first-order system; symmetric RKN methods have even order and are symplectic when the Nystrom symplecticity condition on the coefficients holds` |
| 449 | `f9a92386` | `Rule` | `B-Series and Elementary Differentials` | `the numerical solution of a RK or splitting method has a B-series expansion y_1 = sum_(tau) h**abs(tau) a(tau) F(tau)(y_0)/sigma(tau); the exact flow has a(tau) = 1/gamma(tau), and order p means a(tau) = 1/gamma(tau) for abs(tau) <= p (Butcher group formalism)` |
| 450 | `acba2dfc` | `Rule` | `Modified Equation as B-Series` | `the backward error vector field is itself a B-series f~ = sum_tau h**(abs(tau)-1) b(tau) F(tau)/sigma(tau), with b obtained from the method's coefficients a by the logarithm in the Butcher group; for a method of order p, b(tau) = 0 for 1 < abs(tau) <= p (and b = 1 for the single vertex)` |


### Part P11 — MEASURED CASE STUDIES: KEPLER, CONSTRAINED PENDULUM, SPLIT-STEP SCHRODINGER  (leaves 451..466)


#### P11.C01 Kepler Problem (a = 1, e = 0.5, GM = 1, period 2 pi; initial point at pericentre; 50 orbits)  (leaves 451..460, 10 leaves)

| ord | key | kind | expression | measured invariants and pericentre direction drift |
|---:|:---|:---|:---|:---|
| | | | **h = 0.01 and h = 0.005** | |
| 451 | `121b34e5` | `Row` | `symplectic Euler, h = 0.01` | `max abs energy error 7.4e-3; angular momentum change 1e-14; Runge-Lenz magnitude change -1.0e-2; pericentre angle drift 1.3e-3 rad` |
| 452 | `54d1eb25` | `Row` | `symplectic Euler, h = 0.005` | `max energy error 3.6e-3 (halved: first order); Lz change 5e-15; Runge-Lenz magnitude -2.2e-3; pericentre drift -3.9e-3 rad` |
| 453 | `565a43d1` | `Row` | `Stoermer-Verlet, h = 0.01` | `max energy error 1.4e-4; Lz change 1.6e-14 (exact conservation); Runge-Lenz magnitude change 4.0e-5; pericentre drift -1.96e-2 rad` |
| 454 | `6815f751` | `Row` | `Stoermer-Verlet, h = 0.005` | `max energy error 3.4e-5 (factor 4: second order); Lz change 1.5e-14; Runge-Lenz change 6.8e-7; pericentre drift -4.9e-3 rad (factor 4)` |
| 455 | `c391e134` | `Row` | `RK4, h = 0.01` | `max energy error 8.1e-8; Lz change -2.0e-8 (not conserved); Runge-Lenz change -7.9e-8; pericentre drift 2.6e-6 rad` |
| 456 | `63a842f6` | `Row` | `RK4, h = 0.005` | `max energy error 2.7e-9 (reduced by a factor 30 from h = 0.01); Lz change -6.3e-10; pericentre drift 1.6e-7 rad` |
| | | | **Rules** | |
| 457 | `61e2e820` | `Rule` | `Verlet Apsidal Precession` | `a symplectic method gives a closed-to-O(h**p) rosette with a slow rotation of the orbit; for Stoermer-Verlet on e = 0.5 the pericentre advances by -3.78 h**2, -3.90 h**2, -3.94 h**2 radians per orbit for h = 0.02, 0.01, 0.005 (retrograde, O(h**2), constant ratio checked on 10 orbits)` |
| 458 | `1d6553e1` | `Rule` | `Kepler Angular Momentum Is Exact` | `Verlet-based methods (Verlet, Forest-Ruth, Yoshida) and symplectic Euler conserve L_z = q x p to rounding error (each kick and drift preserves it), and Gauss/midpoint methods conserve it because q x p is a quadratic invariant (Cooper); RK4 conserves it only to O(h**4) with a secular error (2e-8 after 50 orbits at h = 0.01)` |
| 459 | `579f905a` | `Rule` | `Energy Error Scaling for Kepler` | `max energy error scales as h (symplectic Euler), h**2 (Verlet), h**4 (RK4 before secular growth); the symplectic methods are bounded over all times while the RK4 error grows linearly with the number of orbits (secular drift)` |
| 460 | `d82d138d` | `Rule` | `Eccentric Orbits Need Smaller Steps: near pericentre the dynamical time scale is of order sqrt(r_min**3/GM), so fixed-step Verlet needs h much smaller than that and fails as e` | `1; time transformations (Sundman) and Kustaanheimo-Stiefel regularisation remove the singularity` |


#### P11.C02 Constrained Pendulum with RATTLE (spherical pendulum, q in S**2, V = q_z, h = 0.05, T = 1000)  (leaves 461..462, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 461 | `0a3b46d6` | `Rule` | `RATTLE Measured Behaviour` | `max energy error 2.5e-4 (bounded), constraint violation max abs(q.q - 1) = 4.4e-16, hidden constraint abs(q.p) <= 1.2e-16, vertical angular momentum change 3.9e-14 (Noether quantity for rotation about the vertical axis, exact up to the solver tolerance)` |
| 462 | `8b27095d` | `Rule` | `RATTLE Order Measured` | `global error at T = 3 against a tiny-step reference decreases with order 2.003 (h = 0.02 vs 0.01); one scalar quadratic equation (lambda) and one linear equation (mu) per step for a single constraint` |


#### P11.C03 Split-Step Fourier Method for the Cubic Nonlinear Schrodinger Equation (i u_t = -u_xx/2 + abs(u)**2 u, periodic 2 pi, 16 modes)  (leaves 463..466, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 463 | `dc69049a` | `Rule` | `Splitting Into Exactly Solvable Flows: the linear part has the exact Fourier flow u_hat_k` | `u_hat_k exp(-i k**2 t/2); the nonlinear part has the exact pointwise flow u -> u exp(-i abs(u)**2 t) (abs(u) is invariant); both preserve the L2 norm exactly` |
| 464 | `60a38a3f` | `Rule` | `Lie and Strang Split-Step Orders` | `Lie-Trotter composition has measured order 0.9999 and Strang composition 2.003 (error against a reference with 2000 steps); the L2 norm drift of Strang is 5e-13 over 100 steps (rounding of the 16-point transforms), and the scheme is symplectic as a splitting of two Hamiltonian flows` |
| 465 | `f9f23925` | `Rule` | `Split-Step Stability and Resonances` | `the splitting preserves the L2 norm for every step size, but for the nonlinear problem numerical instabilities occur at specific combinations of h and wavenumber where the linear phase factor resonates with the nonlinear modulation (Weideman-Herbst 1986)` |
| 466 | `6023baed` | `Rule` | `Split-Step Cost` | `one FFT pair per step after merging adjacent half steps of the nonlinear flow, O(N log N) per step; spectral in space and second order in time; higher-order symplectic compositions (Yoshida, Blanes-Moan) raise the order at the cost of negative substeps` |


### Part P12 — CONTROL-THEORETIC COMPLEMENTS: GRAMIANS, MINIMUM ENERGY, DUALITY AND STOPPING  (leaves 467..480)


#### P12.C01 Controllability, Observability and Minimum Energy  (leaves 467..474, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 467 | `ab31371d` | `Rule` | `Controllability Gramian` | `W_N = sum_(k=0..N-1) A**k B B^T (A^T)**k for x_(k+1) = A x_k + B u_k; the system is controllable in N steps iff W_N is positive definite iff rank [B, A B, ..., A**(N-1) B] = n (Kalman rank condition); N = n steps suffice by Cayley-Hamilton` |
| 468 | `777fc24d` | `Rule` | `Minimum-Energy Transfer` | `the control of minimum energy sum norm(u_k)**2 driving x_0 to x_N = x_f is u_k = B^T (A^T)**(N-1-k) W_N**(-1) (x_f - A**N x_0), with minimum energy (x_f - A**N x_0)^T W_N**(-1) (x_f - A**N x_0); verified exactly (rationals) for the double integrator A = [[1,1],[0,1]], B = (0,1)^T, N = 4, x_0 = (1,2) to x_f = 0: W_4 = [[14,6],[6,4]], u = (-23/10, -11/10, 1/10, 13/10), energy 41/5 equals the formula and the state ends exactly at 0` |
| 469 | `44c87bce` | `Rule` | `Observability Gramian and Duality` | `the pair (C, A) is observable iff (A^T, C^T) is controllable; the observability Gramian sum (A^T)**k C^T C A**k replaces W_N in the dual statements (Kalman duality)` |
| 470 | `73cd98f9` | `Rule` | `LQR-Kalman Filter Duality: the filter Riccati recursion P_(k+1) = A P A^T + Q_w - A P C^T (R_v + C P C^T)**(-1) C P A^T equals the control Riccati recursion with (A, B, Q, R)` | `(A^T, C^T, Q_w, R_v); verified in the scalar case a = 1.2: both DAREs give 5.8804419620 for (b, q, r) = (c, Q_w, R_v) = (0.5, 1, 2)` |
| 471 | `2c98e43c` | `Rule` | `Deadbeat Control` | `for a controllable system the feedback u = -K x placing all closed-loop eigenvalues at zero drives any state to 0 in at most n steps (finite-step nilpotent closed loop A - B K, (A - B K)**n = 0), at the price of large gains for ill-conditioned Gramians` |
| 472 | `ee74bfbb` | `Rule` | `Ackermann Formula for Pole Placement` | `for single input K = [0 ... 0 1] [B, A B, ..., A**(n-1) B]**(-1) p(A) with p the desired characteristic polynomial; numerically ill conditioned for large n (use Schur-based methods)` |
| 473 | `a160f47c` | `Rule` | `Discrete Lyapunov Equation as Variational Characterisation` | `P = sum_(k>=0) (A^T)**k Q A**k solves P - A^T P A = Q for Schur A, with x^T P x = sum_k x_k^T Q x_k the energy-like cost of the free response; stability is certified by any P > 0 with P - A^T P A > 0` |
| 474 | `edf340cb` | `Rule` | `Optimal Cost-to-Go as Lyapunov Function` | `for the infinite-horizon LQR the value function V(x) = x^T P x/2 satisfies V(A_cl x) - V(x) = -(1/2)(x^T Q x + u^T R u) <= 0, so it is a Lyapunov function for the closed loop (strict for Q > 0)` |


#### P12.C02 Optimal Stopping and Sequential Decision Examples (exact)  (leaves 475..477, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 475 | `47beacce` | `Rule` | `House-Selling (Moser) Problem` | `with n independent draws of uniform [0,1] offers and optimal stopping, the expected payoff satisfies V_(m+1) = (1 + V_m**2)/2, V_0 = 0 (threshold for accepting an offer with m draws left is V_m): V_1 = 1/2, V_2 = 5/8, V_3 = 89/128 = 0.69531, V_4 = 24305/32768, V_5 = 0.77508, V_6 = 0.80038, V_7 = 0.82030; a Monte Carlo check with n = 3 gave 0.6952 against 0.6953 (400000 trials)` |
| 476 | `1b1ed67d` | `Rule` | `Moser Asymptotics: V_m` | `1 and 1 - V_m ~ 2/m asymptotically (Moser, Gilbert-Mosteller) with the Bellman recursion x_(m+1) = (1 + x_m**2)/2 approaching the double fixed point x = 1 like a parabolic fixed point` |
| 477 | `c17455e7` | `Rule` | `Moser Recursion for General Offer Distributions` | `V_m = E max(X, V_(m-1)) = V_(m-1) F(V_(m-1)) + integral_(V_(m-1)..inf) x dF(x) for offers with distribution function F (accept the first offer at least V_(m-1) when m draws remain)` |


#### P12.C03 Energy-Preserving Collocation and Hamiltonian Boundary Value Methods  (leaves 478..480, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 478 | `d5d78896` | `Rule` | `Hamiltonian Boundary Value Methods (HBVM)` | `HBVM(k, s) (Brugnano-Iavernaro-Trigiante) is an energy-preserving continuous-stage collocation method: the degree-s polynomial on a step is the L2 projection of the vector field onto an orthonormal polynomial basis with integrals evaluated by a k-point Gauss rule; its order is 2s and it conserves energy exactly for polynomial Hamiltonians of degree nu when k >= nu s/2; k = s gives Gauss collocation and s = 1 gives AVF (stated from the literature, not machine-checked here)` |
| 479 | `55d57747` | `Rule` | `Energy-Preserving Collocation (Hairer 2010)` | `continuous-stage Runge-Kutta variants of collocation methods are energy preserving for all Hamiltonians with order 2s (s = number of collocation points) but are not symplectic; the lowest member is the AVF method (Quispel-McLaren 2008)` |
| 480 | `851b48e7` | `Rule` | `Projection on the Energy Surface` | `any one-step method followed by a (symmetric or orthogonal) projection onto {H = H_0} conserves energy exactly and keeps the order (verified for RK4 on the pendulum: energy error 1.7e-16 at T = 1000, orders 3.97 versus 3.99); projection destroys symplecticity but not reversibility when done symmetrically` |


### Part P13 — FURTHER STRUCTURE-PRESERVING FACTS: REVERSIBILITY, DISSIPATION, MAGNETIC FIELDS, EXACT CHAINS  (leaves 481..506)


#### P13.C01 Reversibility Residuals (step h = 0.2 then step -h on the pendulum from (q, p) = (1, 0.4); residual = distance from the start)  (leaves 481..487, 7 leaves)

| ord | key | kind | expression | residual after Phi_(-h)(Phi_h(z)) |
|---:|:---|:---|:---|:---|
| | | | **Symmetric methods** | |
| 481 | `b1756a25` | `Row` | `Stoermer-Verlet` | `0.0 (symmetric)` |
| 482 | `56f837ba` | `Row` | `implicit midpoint` | `0.0 (to the solver tolerance)` |
| 483 | `7b4aa413` | `Row` | `Gauss 2 stages` | `0.0 (to the solver tolerance)` |
| 484 | `69f1c38f` | `Row` | `Forest-Ruth (palindromic composition)` | `2.2e-16` |
| | | | **Non-symmetric methods** | |
| 485 | `b9f3f149` | `Row` | `symplectic Euler` | `3.5e-2 (the adjoint is the other Euler variant; residual O(h**2))` |
| 486 | `1318fa4e` | `Row` | `explicit Euler` | `3.5e-2 (the inverse of explicit Euler is implicit Euler)` |
| 487 | `e7f1c7aa` | `Row` | `RK4` | `2.7e-7 (O(h**5), not exactly reversible)` |


#### P13.C02 Conformal Symplectic and Dissipative Hamiltonian Systems  (leaves 488..490, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 488 | `2e6ef329` | `Rule` | `Conformal Symplectic Flow` | `for q' = p, p' = -V'(q) - gamma p the flow contracts the symplectic form exactly, phi_t^* omega = e**(-gamma t) omega; in one degree of freedom the Jacobian determinant is e**(-gamma t)` |
| 489 | `4b28ad8b` | `Rule` | `Conformal Symplectic Splitting (McLachlan-Perlmutter): composing the exact damping map p` | `e**(-gamma h/2) p, the Verlet step and the damping again gives a second-order method with exactly the right contraction of phase-space volume; verified on the pendulum with gamma = 0.3, h = 0.2: Jacobian determinant 0.94176453346 versus e**(-0.06) = 0.94176453358 (finite difference noise)` |
| 490 | `60400635` | `Rule` | `Contact Variational Integrators` | `for Hamiltonian systems with dissipation of contact type (Herglotz variational principle) discrete contact Lagrangians give integrators preserving the contact structure (arXiv 1902.00436 Contact variational integrators)` |


#### P13.C03 Charged Particle in a Magnetic Field (Boris Method)  (leaves 491..494, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 491 | `2808da6f` | `Rule` | `Boris Pusher` | `v^- = v_n + (q E/m)(h/2), t = (q B/m)(h/2), s = 2 t/(1 + norm(t)**2), v' = v^- + v^- x t, v^+ = v^- + v' x s, v_(n+1) = v^+ + (q E/m)(h/2) followed by x_(n+1) = x_n + h v_(n+1); explicit, second order, time-symmetric, volume preserving (Qin et al.), not symplectic in general` |
| 492 | `c2c9e8bf` | `Rule` | `Boris Gyration Is Exact in Norm` | `for a constant magnetic field and E = 0 the speed is conserved exactly (verified: change 2e-16 for omega = 2, h = 0.4) because each rotation is orthogonal; the rotation angle per step is 2 arctan(omega h/2) (verified to 1e-16), which equals the exact omega h to O((omega h)**3)` |
| 493 | `115ee3eb` | `Rule` | `Boris Phase Error` | `the numerical gyrofrequency (2/h) arctan(omega h/2) lags the exact omega by the relative amount (omega h)**2/12; the method is second order, exact in speed in a pure magnetic field, and has good long-time energy behaviour because it is volume preserving and time-symmetric (Qin et al. 2013)` |
| 494 | `8488c656` | `Rule` | `Variational Integrator for Charged Particles` | `the discrete Lagrangian L_d = h [ (q_1 - q_0)**2/(2 h**2) + A((q_0 + q_1)/2) . (q_1 - q_0)/h - phi((q_0 + q_1)/2) ] gives a symplectic integrator that conserves the discrete momentum of any translational symmetry of A and phi` |


#### P13.C04 Exact Discrete Euler Equation Examples  (leaves 495..499, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 495 | `b8d0e3fb` | `Rule` | `Hanging Elastic Chain` | `minimising sum_(k=0..N-1) (kappa/2)(y_(k+1) - y_k)**2 + g sum_k y_k with y_0, y_N fixed gives kappa (2 y_k - y_(k-1) - y_(k+1)) + g = 0 and the exact parabolic solution y_k = y_0 + (y_N - y_0) k/N + (g/(2 kappa)) k (k - N); verified in rationals for N = 6, kappa = 3, g = 2, y_0 = 1, y_N = -1: all five interior gradients vanish exactly` |
| 496 | `2f0575e6` | `Rule` | `Discrete Poisson Equation on a Path as a Variational Problem` | `minimising sum_k (Delta y_k)**2/2 - sum_k f_k y_k with fixed ends gives the second difference equation -Delta**2 y_(k-1) = f_k (the standard three-point scheme); the minimiser exists and is unique since the Hessian is the positive definite tridiagonal matrix tridiag(-1, 2, -1) (eigenvalues 4 sin(j pi/(2N))**2)` |
| 497 | `b5542d3d` | `Rule` | `Matrix-Chain Multiplication as Optimal Control` | `m[i][j] = min_(i<=k<j) ( m[i][k] + m[k+1][j] + p_(i-1) p_k p_j ) with m[i][i] = 0 is a Bellman recursion on parenthesisations; for dimensions (10, 20, 30, 40, 30) the optimum is 30000 scalar multiplications (computed), found in O(n**3) time` |
| 498 | `ceef7afd` | `Rule` | `Principle of Optimality Failure Without Additivity` | `the recursion requires that the cost is additive over stages (or separable monotone); a cost such as the variance of stage rewards has no Bellman equation in the original state and needs state augmentation (running sum and sum of squares)` |
| 499 | `b624d536` | `Rule` | `State Augmentation` | `a problem with delays, time-dependent coefficients or non-Markov costs becomes Markov by enlarging the state (x_k, x_(k-1), ..., k, running statistics); dynamic programming cost then scales as M**(augmented dimension), the curse of dimensionality` |


#### P13.C05 Time-Dependent Systems and Extended Phase Space  (leaves 500..502, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 500 | `d2d8ce99` | `Rule` | `Extended Phase Space for Non-Autonomous Hamiltonians` | `H(q, p, t) is converted to an autonomous Hamiltonian K(q, p, t, E) = H(q, p, t) + E on the phase space with the pair (t, E); a symplectic method for K updates t exactly and keeps the symplectic structure of the extended system` |
| 501 | `f2476214` | `Rule` | `Discrete Lagrangian with Time Dependence` | `in the extended discrete Lagrangian L_d(t_k, q_k, t_(k+1), q_(k+1)) the discrete Euler-Lagrange equation with respect to the time variable t_k is a discrete energy balance, which gives exact discrete energy conservation for autonomous L (Kane-Marsden-Ortiz)` |
| 502 | `5b71504c` | `Rule` | `Non-Autonomous Forcing and Verlet` | `for q'' = -V'(q) + F(t) the symmetric treatment is kick with F(t_n), drift, kick with F(t_(n+1)) (Strang splitting of the extended autonomous Hamiltonian, which advances t exactly); the method is second order, symmetric and symplectic in the extended phase space` |


#### P13.C06 Discrete Field Theory and Noether (arXiv 1709.04788 Discrete field theory: symmetries and conservation laws)  (leaves 503..506, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 503 | `ba83189b` | `Rule` | `Discrete Noether Theorem for Lattice Fields` | `for the discretisation of a field theory from a Lagrangian by a general algorithm in terms of coboundary and products of cochains, symmetries of the discrete action give exactly conserved discrete currents (lattice electrodynamics and gauge theory), and an energy conservation theorem holds that does not rely on a symmetry (read from the abstract of arXiv 1709.04788)` |
| 504 | `d8baa10f` | `Rule` | `Conserved Discrete Energy-Momentum Tensor` | `the construction yields a discrete energy-momentum tensor that approximates the continuum one at least for free fields, conserved exactly by the lattice equations of motion (abstract of arXiv 1709.04788)` |
| 505 | `c0a841bc` | `Rule` | `Discrete Symmetries in Field Theory` | `discrete (non-continuous) symmetries such as charge conjugation or a cyclic symmetry have conserved quantities obtained by a Noether-type construction that works for the discrete group action (arXiv 1405.1409), distinct from the continuous-group discrete Noether theorem for variational integrators` |
| 506 | `2873b031` | `Rule` | `Noether-Type Quantities from Finite Element Approximations` | `finite element approximations of a variational problem with a symmetry that the discretisation respects have exact discrete conserved quantities of Noether type (arXiv 1207.7188)` |


### Part P14 — FALLBACK AND APPROXIMATION METHODS: DISCRETE VARIATIONAL CALCULUS AND GEOMETRIC INTEGRATION  (leaves 507..576)


#### P14.C01 Diagnosis and Selection of a Structure-Preserving Method  (leaves 507..515, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 507 | `0633fcf2` | `Rule` | `Structure Checklist` | `classify the problem before choosing a method: Hamiltonian (separable or not), Lagrangian with symmetry, reversible, gradient or dissipative, Poisson or Lie group, constrained, oscillatory/stiff, PDE; the method is chosen to preserve the first structure that governs the long-time behaviour (symplecticity or reversibility for conservative problems, energy decay for dissipative ones, group membership for Lie group problems)` |
| 508 | `ffc6876d` | `Rule` | `Selector Separable Hamiltonian` | `for H = T(p) + V(q) use Stoermer-Verlet (order 2, 1 force evaluation per step) for moderate accuracy, Yoshida 6 or an optimised order-6/8 composition for high accuracy at about 7 to 15 substeps, or Gauss collocation only if implicitness is already needed (e.g. very stiff force constants); measured pendulum energy error at h = 0.1, T = 1000: Verlet 2.7e-3, Forest-Ruth 1.1e-5, Yoshida 6 1.1e-8, Gauss 2 2.3e-7` |
| 509 | `f36b364f` | `Rule` | `Selector Non-Separable Hamiltonian` | `implicit midpoint (order 2) or Gauss collocation (order 2s) for general H; Tao's explicit extended phase space splitting (order 2, moderate coupling omega) when implicit solves are too costly; generalised leapfrog (two implicit solves) when symmetry and exact symplecticity are required` |
| 510 | `b038f7ec` | `Rule` | `Selector Dissipative and Gradient Systems` | `for x' = -grad H use implicit Euler (minimising movement, order 1), discrete gradient (order 2, unconditional decay) or convex splitting/SAV (linear solves, unconditional modified decay); never explicit Euler without the step bound h <= 2/L; for conformal Hamiltonian systems use the conformal splitting` |
| 511 | `5a9303bf` | `Rule` | `Selector Energy-Preserving Versus Symplectic` | `if the invariant is exactly required (energy balance) and symplecticity is not, use AVF or a discrete gradient (second order, exact H); if the long-time qualitative behaviour (phase, KAM tori, adiabatic invariants) matters, use a symplectic or symmetric method (modified energy conserved exponentially long); both together is impossible for fixed-step methods (Ge-Marsden)` |
| 512 | `25eab2c6` | `Rule` | `Selector Lie Group and Constrained Problems` | `use RKMK, Crouch-Grossman, commutator-free or Cayley-based methods when the state lives on a group; Moser-Veselov for rigid bodies with conserved spatial momentum; RATTLE (order 2) or Lobatto IIIA-IIIB (order 2s - 2) for holonomic constraints; for general manifolds without group structure use projection onto the manifold after any base method` |
| 513 | `738e1e38` | `Rule` | `Break-Even Between Symplectic and Non-Symplectic Methods` | `for a non-symplectic method of order p the energy error grows like C_p h**p t while a symplectic method of order q has bounded error C_q h**q; for the pendulum at h = 0.1 RK4 drifts 1.0e-7 per unit time against a bounded Verlet error 2.7e-3, so the two energy errors cross near t = 2.6e4 time units (the symplectic advantage grows linearly in t and RK4 additionally costs 4 force evaluations per step)` |
| 514 | `f7f6d7a2` | `Rule` | `Cost per Unit Accuracy Rule` | `choose the order from the accuracy target eps: the step satisfying C h**p = eps is h = (eps/C)**(1/p), the cost is (number of force evaluations s)/h per unit time; for smooth problems orders 4 to 8 compositions or Gauss collocation of order 6 to 10 minimise the cost for eps < 1e-6, while Verlet is optimal for eps near 1e-2 to 1e-3` |
| 515 | `6bdc2a22` | `Rule` | `Error Constant Estimation` | `compare methods by measured error at two step sizes, p_est = log2(e(h)/e(h/2)) and C_est = e(h)/h**p_est (Richardson on the global error); measured on the pendulum: symplectic Euler p = 1.000, Verlet 2.001, Forest-Ruth 4.002, Suzuki 4.000, Yoshida 6 5.998 (the order-6 error constant is small enough that h = 0.1 gives 1e-9 at T = 1)` |


#### P14.C02 Projection and Relaxation Methods  (leaves 516..522, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 516 | `974e8ac9` | `Rule` | `Orthogonal Projection onto the Energy Surface: after any base step y` | `y~ replace y~ by y~ - lambda grad H(y~) with the scalar lambda solving H(y~ - lambda grad H(y~)) = H_0 (Newton, 1 to 3 iterations); the method keeps the order of the base method (measured order 3.97 for RK4 on the pendulum) and conserves H to rounding error (1.7e-16 at T = 1000), but is neither symplectic nor reversible` |
| 517 | `a316828f` | `Rule` | `Symmetric Projection (Hairer)` | `with a symmetric base method Phi_h, set y^_n = y_n + G(y_n)^T mu, y~_(n+1) = Phi_h(y^_n), y_(n+1) = y~_(n+1) + G(y_(n+1))^T mu with g(y_(n+1)) = 0 and G = g'; the projection is applied symmetrically so that the composite map is reversible, restoring long-time behaviour for reversible problems (cost: a nonlinear system for mu of the dimension of the number of invariants)` |
| 518 | `cb0c6655` | `Rule` | `Projection onto Several Invariants` | `for invariants g(y) = 0 of dimension m solve the m x m Newton system G(y~) G(y~)^T lambda = g(y~) per iteration (Gram matrix of gradients); the cost is O(m**2 n + m**3) per iteration; failure mode: nearly dependent gradients make the Gram matrix ill conditioned` |
| 519 | `1ce98d92` | `Rule` | `Newton-Schulz Re-Orthogonalisation` | `for X near a rotation (X^T X = I + E with norm(E) < 1) the iteration X <- X (3 I - X^T X)/2 converges quadratically to the orthogonal polar factor with two matrix products per step; measured on a perturbed 3 x 3 rotation: orthogonality deviation 5.4e-3, 3.6e-5, 1.2e-9, 2e-16 after 0 to 3 iterations; preferable to Gram-Schmidt for drift correction of rotation matrices` |
| 520 | `95fc5976` | `Rule` | `Relaxation Runge-Kutta Methods (Ketcheson)` | `replace y_(n+1) by y_n + gamma_n (y_(n+1) - y_n) with the scalar gamma_n solving eta(y_n + gamma (y_(n+1) - y_n)) = eta(y_n) (conservation) or the prescribed entropy change; gamma_n = 1 + O(h**(p-1)); with the time advanced by gamma_n h the method keeps order p; measured for RK4 on the pendulum: energy error 5.6e-17 at T = 1000, max gamma - 1 = 1.9e-5, 2.4e-6, 3.0e-7 for h = 0.1, 0.05, 0.025 (factor 8, i.e. O(h**3)); without the time shift the fixed-time accuracy drops to order 3 (errors 1.4e-5, 1.8e-6, 2.3e-7)` |
| 521 | `b32bf06d` | `Rule` | `Relaxation Versus Projection` | `relaxation moves along the secant of the step (one scalar unknown, an extra H evaluation per Newton iteration, no gradient) while orthogonal projection moves along the gradient (one gradient per iteration); both fix the invariant to rounding, neither is symplectic; relaxation preserves linear invariants of the base method` |
| 522 | `e85200ff` | `Rule` | `Failure Modes of Projection` | `projection changes the phase of the solution (energy-exact but wrong frequency), can cross into a different connected component of the level set when h is large, and may fail to converge when grad H = 0 on the energy surface (separatrix, equilibria); check by monitoring norm(grad H) at the projected point` |


#### P14.C03 Backward Error Analysis and Modified Hamiltonians as Tools  (leaves 523..529, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 523 | `0576d721` | `Rule` | `Modified Hamiltonian Order Diagnostic` | `evaluate the truncated modified Hamiltonian H~ along the numerical trajectory; its fluctuation must decrease faster with h than that of H itself; verified for Verlet on the pendulum: spread of H over T = 20 is 1.06e-3, 2.65e-4, 6.6e-5 for h = 0.1, 0.05, 0.025 (factor 4) while the spread of H + h**2 (V'' p**2/12 - V'**2/24) is 1.8e-6, 1.1e-7, 7.1e-9 (factor 16)` |
| 524 | `2f0deff1` | `Rule` | `Shadow Hamiltonian Monitoring` | `in molecular dynamics the drift of the shadow Hamiltonian H~ (computed from the trajectory with finite-difference approximations of the modified terms, Verlet: fourth-order shadow from the trajectory history) is the correct measure of integration quality rather than the energy fluctuation of H itself; statements from the literature (Skeel-Hardy), not machine-checked here` |
| 525 | `0436524e` | `Rule` | `Choice of Step by Resonance and Phase Error` | `with Verlet the relative phase error of a mode with frequency w is (h w)**2/24 (stable only for h w < 2, practical limit sqrt(2) for nonlinear resonances); for a target phase error eps the step is h = sqrt(24 eps)/w_max (eps = 1e-3 gives h w = 0.155)` |
| 526 | `9013d8ec` | `Rule` | `Truncation of the Modified Series` | `the modified series for analytic H diverges but optimal truncation at N ~ 1/(c h) gives an exponentially small remainder O(exp(-c'/h)); the energy error of a symplectic method of order p is then O(h**p) for times up to exp(c'/h) (Benettin-Giorgilli, Hairer-Lubich, Reich); failures: non-analytic or discontinuous forces (contacts, cutoffs) destroy the exponential bound and cause energy drift` |
| 527 | `56dda620` | `Rule` | `Energy Drift from Non-Smooth Forces` | `when the force is only continuous or has cutoffs the modified Hamiltonian expansion breaks down after the first terms and a symplectic integrator shows systematic energy drift (cutoff schemes cause systematic energy errors in molecular dynamics); remedies are switching functions of higher smoothness and smoothed potentials` |
| 528 | `e88ef1c4` | `Rule` | `Gragg-Bulirsch-Stoer Extrapolation of Symmetric Methods` | `the Stoermer (Gragg) leapfrog has an asymptotic error expansion in powers of h**2 only, so Richardson extrapolation over the step sequence n_j = 2, 4, 6, ... gives order 2k after k columns at a cost of sum_j n_j (= k (k + 1) for n_j = 2 j) substeps; it is explicit and of high order but not symplectic, so it is advisable only on finite intervals with tolerance control` |
| 529 | `212740ea` | `Rule` | `Processing (Effective Order) Methods` | `a processed method Phi_h = pi_h o K_h o pi_h**(-1) uses a cheap kernel K_h of lower conventional order and a processor pi_h so that the composed n-step method reaches a higher effective order at output times (the processor errors cancel); stage counts are smaller than for conventional methods of the same order and the processor is applied only at output (Blanes-Casas-Murua); stated from the literature` |


#### P14.C04 Implicit Solve Cost Control  (leaves 530..540, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 530 | `6d733bb3` | `Rule` | `Fixed-Point Iteration Limit for Midpoint` | `for the implicit midpoint rule on q'' = -w**2 q the fixed-point map contracts with factor h w/2, so it converges iff h w < 2 and needs about ln(tol)/ln(h w/2) iterations; measured to tolerance 1e-12: 21 iterations at h w = 0.5 (predicted 19.9), 41 at h w = 1 (39.9), 99 at h w = 1.5 (96.0), no convergence at h w = 1.9 within 500 iterations and divergence at h w = 2.1` |
| 531 | `9c218ca0` | `Rule` | `Newton versus Fixed Point` | `use Newton (or simplified Newton with a Jacobian frozen for several steps) when h L >= 1 (L the Lipschitz constant of the vector field), fixed point only for h L < 1; the Newton iteration converges quadratically (2 to 4 iterations per step with a good predictor), each iteration solving a linear system of size n (midpoint) or s n (Gauss s stages)` |
| 532 | `c3474e5f` | `Rule` | `Predictor for Implicit Starting Values` | `predict the stage values of Gauss collocation from the dense output (collocation polynomial) of the previous step, and the midpoint stage by linear extrapolation of the last two steps (O(h**2) initial error); a better predictor reduces the number of Newton iterations per step at no extra cost` |
| 533 | `e7784ec7` | `Rule` | `Transformed Newton for Gauss and Radau Methods` | `diagonalise A**(-1) = T Lambda T**(-1) so the s n x s n Newton matrix splits into one real n x n system (real eigenvalue) and complex pair blocks (Butcher, Bickart); the cost per step is about s/2 complex-block LU factorisations instead of one dense (s n)**3 factorisation; standard in Radau5 and implicit RK codes` |
| 534 | `3768355e` | `Rule` | `Iteration Count Budget` | `the nonlinear solver tolerance must be well below the local truncation error of the method; for geometric integrators the iteration must in addition be converged to the tolerance required of the invariants, since symplecticity, reversibility and energy conservation degrade in proportion to the iteration residual` |
| 535 | `c51aeef4` | `Rule` | `Linearly Implicit Alternatives` | `Rosenbrock-type or linearly implicit one-step methods avoid nonlinear solves but are generally not symplectic; Kahan's method is linearly implicit, second order, reversible and exactly integrable for some cubic Hamiltonians (see the discrete gradient part)` |
| 536 | `bf25b3c2` | `Rule` | `Trigonometric (Gautschi) Integrators for Oscillatory Problems` | `for q'' = -Omega**2 q + g(q) use q_(n+1) - 2 cos(h Omega) q_n + q_(n-1) = h**2 sinc(h Omega/2)**2 g(q_n) (sinc(x) = sin(x)/x): exact for constant g (verified: error 7e-16 for omega = 3, h = 0.37, g = 1.7) and for the linear part for any h, so the step is limited by the accuracy of g only; resonances at h omega = k pi must be avoided, mollified versions (Hairer-Lubich, Garcia-Archilla-Sanz-Serna-Skeel) fix this` |
| 537 | `c07df929` | `Rule` | `Impulse and Multiple-Time-Stepping (r-RESPA) Resonance` | `splitting a fast force with n_s inner substeps of size h/n_s and an outer slow kick every h is symplectic and cheap but has numerical resonance instabilities when h w_fast is near a multiple of pi (Biesiadecki-Skeel 1993); mollified impulse methods average the slow force along the fast flow to push the instability to larger steps` |
| 538 | `1293cf0c` | `Rule` | `Krylov Evaluation of Exponential Propagators` | `for exp(tau A) v with A symmetric negative semidefinite and norm(tau A) <= 4 rho, the Lanczos approximation with m steps has error at most 10 exp(-m**2/(5 rho)) for sqrt(4 rho) <= m <= 2 rho and at most (10/rho) exp(-rho) (e rho/m)**m for m >= 2 rho (Hochbruck-Lubich 1997, stated from the literature); for Hermitian H the Lanczos approximation of exp(-i t H) v preserves the norm of v exactly (the small matrix exponential is unitary)` |
| 539 | `e32c013b` | `Rule` | `Chebyshev Propagator (Tal-Ezer-Kosloff)` | `exp(-i H t) = sum_k (2 - delta_(k0)) (-i)**k J_k(tau) T_k(H~) with H~ scaled to [-1,1], tau = t * half-width; terms needed: \|J_k(tau)\| < 1e-12 for k >= 31 at tau = 10 and k >= 84 at tau = 50 (computed from the power series), i.e. about tau plus O(tau**(1/3)) terms; cost one matrix-vector product per term with error independent of the spectral distribution` |
| 540 | `3117b4e8` | `Rule` | `Cayley Transform Propagator for Schrodinger` | `(I + i h H/2)**(-1) (I - i h H/2) is exactly unitary for Hermitian H, second order (Crank-Nicolson), unconditionally stable, with phase error (h w)**2/12 like the midpoint rule; costs one sparse linear solve per step (banded or multigrid) and conserves the discrete L2 norm to solver tolerance` |


#### P14.C05 Splitting and Force-Gradient Methods beyond the Standard Sets  (leaves 541..546, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 541 | `a78fd096` | `Rule` | `Positive-Coefficient Fourth-Order Splitting with Force Gradient (Chin 4A)` | `the symmetric composition kick(h/6) drift(h/2) kick*(2h/3) drift(h/2) kick(h/6) with the modified middle kick using the force F~ = F + (h**2/48) grad(norm(F)**2) (unit mass) is order 4 with all coefficients positive: measured order 4.008 on the pendulum (errors 1.2e-6 and 7.6e-8 at h = 0.2 and 0.1) whereas the sign-reversed gradient term or its omission gives order 2; one force-gradient evaluation (second derivative of the potential contracted with the force) is the price` |
| 542 | `183252a3` | `Rule` | `Why Force-Gradient Methods` | `Sheng-Suzuki prove order above 2 requires negative coefficients for pure A-B splitting; force-gradient terms [V,[T,V]] evade the barrier, giving positive substeps that are usable for dissipative parts, for stochastic differential equations and with small error constants (Chin, Omelyan-Mryglod-Folk, Blanes-Casas-Ros); cost: Hessian-vector product per step` |
| 543 | `39d0c84e` | `Rule` | `Modified Potential Form of the Force-Gradient Kick` | `in the tested Chin 4A scheme the middle kick uses the force of the modified potential V - (h**2/48) norm(grad V)**2, i.e. F + (h**2/48) grad(norm(F)**2) (the term is proportional to the double commutator [V,[T,V]] of the Strang error); higher-order force-gradient compositions follow the same pattern (Chin-Chen, Omelyan-Mryglod-Folk)` |
| 544 | `304adf8d` | `Rule` | `Wisdom-Holman and Near-Integrable Splitting` | `for H = H_A + eps H_B with H_A exactly solvable (Kepler), Strang composition has error O(eps h**2) with step size set by the perturbation time scale rather than the fast period; the method fails for close encounters (use democratic heliocentric or regularised variants)` |
| 545 | `14cb6a65` | `Rule` | `Hamiltonian Splitting Order Table` | `measured position errors on the pendulum at h = 0.1, T = 1: Verlet 6.1e-4 (order 2.001), Forest-Ruth 2.9e-6 (4.002), Suzuki 4 1.2e-7 (4.000), Yoshida 6 1.2e-9 (5.998), Yoshida 8 2.0e-7 at h = 0.2 (7.98); number of Verlet substeps per step: 1, 3, 5, 7, 15 (each substep needs one force evaluation, one more after merging adjacent kicks)` |
| 546 | `e8b04bd3` | `Rule` | `Operator Splitting for Dissipative Problems` | `for u_t = A u + B(u) with dissipative A use Strang splitting with the exact exponential of A and a stable integrator for B, order 2 for smooth data; the order reduces for nonsmooth data (Hansen-Ostermann), and negative substeps must be avoided` |


#### P14.C06 Long-Time Behaviour, Rounding and Adaptivity  (leaves 547..553, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 547 | `e6e115d6` | `Rule` | `Rounding Error Accumulation in Symplectic Integration` | `roundoff in each step acts as a non-symplectic perturbation; energy error from rounding grows like sqrt(n) (random walk) while position errors grow like n**(3/2) (Brouwer's law), versus linear growth of truncation drift for non-symplectic methods; stated from the literature (Brouwer 1937, Hairer-Lubich-Wanner), not machine-checked here` |
| 548 | `e5a4d3bc` | `Rule` | `Compensated Summation for Long Runs` | `accumulate the position update q_(n+1) = q_n + dq_n with Kahan or Neumaier compensated summation and form the increments dq_n = h p without cancellation; this removes the dominant rounding contribution to the n**(3/2) phase error growth at a cost of a few extra flops per coordinate` |
| 549 | `9874433a` | `Rule` | `Exactly Reversible Integration` | `integer-lattice (fixed-point) implementations of reversible methods (Rannou 1974, Levesque-Verlet) are exactly reversible in floating or fixed point arithmetic because every update is an invertible integer map; useful for chaotic long-time reproducibility, at the cost of lattice-scale errors` |
| 550 | `8e24575b` | `Rule` | `Adaptive Time Steps with Symmetry` | `use Sundman-type time transformations dt = rho(q,p) dtau applied to the Hamiltonian K = rho (H - E) and a symmetric method, or reversible step-size functions (Hairer-Soederlind, Stoffer): the method stays symmetric/reversible and keeps the long-time energy behaviour, in contrast to naive adaptation h_n = h(z_n) which destroys it (Calvo-Sanz-Serna 1993)` |
| 551 | `627bc2fa` | `Rule` | `Regularisation for Close Encounters: Kustaanheimo-Stiefel and Levi-Civita transformations map the Kepler problem to a harmonic oscillator in fictive time; applied with a symplectic integrator they yield uniform accuracy for e` | `1, at the price of augmented phase space dimension (4 to 8 for KS)` |
| 552 | `4005da9b` | `Rule` | `Energy Drift Diagnostic` | `fit H(t_n) - H(0) by a line over a long run; for a symplectic integrator with smooth H the slope is zero within the bounded fluctuation (measured Verlet pendulum: -2.1e-3, +5.9e-5, -2.6e-3 at T = 1e3, 1e4, 2e4), for RK4 the slope is -1.0e-7 per unit time (dH = -1.0e-3 at T = 1e4, -2.0e-3 at T = 2e4); a nonzero slope signals non-smooth forces, an implicit solver tolerance too loose, or a non-symplectic method` |
| 553 | `e27630e6` | `Rule` | `Sensitive Dependence and Meaning of Trajectories` | `for chaotic systems individual trajectories of every integrator separate exponentially (Lyapunov time) from the exact one, but a symplectic integrator follows a nearby Hamiltonian flow (backward error), so statistical quantities (invariant measures, Lyapunov spectra, thermodynamic averages) are approximately preserved; verify by comparing statistics at two step sizes` |


#### P14.C07 Optimal Control and Dynamic Programming Fallbacks  (leaves 554..560, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 554 | `f8752b2f` | `Rule` | `Fitted Value Iteration Error Bound` | `for approximate value iteration with sup-norm error eps per sweep the greedy policy after k sweeps satisfies limsup norm(V^(pi_k) - V*)_inf <= 2 beta eps/(1 - beta)**2 (Bertsekas-Tsitsiklis), so approximation errors are amplified by 1/(1-beta)**2; averagers (kernel, linear interpolation with nonnegative weights) preserve the contraction property (Gordon), arbitrary regressors do not` |
| 555 | `443a0baa` | `Rule` | `Approximate Policy Iteration Bound` | `with policy evaluation error eps and improvement error delta the limsup of norm(V^(pi_k) - V*) is at most (delta + 2 beta eps)/(1 - beta)**2 (Bertsekas-Tsitsiklis); policy iteration based on LSTD or fitted evaluation can fail to converge but stays within this neighbourhood` |
| 556 | `1f31ebf6` | `Rule` | `Rollout and One-Step Lookahead` | `for a base policy pi the rollout policy that minimises L + E V^pi(next) at each state has V^(rollout) <= V^pi (policy improvement property); the m-step lookahead policy with terminal approximation V~ satisfies norm(V^(mu_m) - V*)_inf <= (2 beta**m/(1 - beta)) norm(V~ - V*)_inf (Bertsekas), the structure of model predictive control` |
| 557 | `5e62f9f5` | `Rule` | `Differential Dynamic Programming versus Direct Methods` | `iLQR/DDP exploits the Markov structure (cost O(N (n + m)**3) per iteration, quadratic convergence for DDP near a minimiser) but is a local method; direct multiple shooting with a structured interior-point or SQP solver handles constraints with the same cost scaling and uses Riccati-based factorisation of the KKT system; failure of iLQR: non-convex Q_uu needs Levenberg-Marquardt regularisation and a line search on the true cost` |
| 558 | `42c7da77` | `Rule` | `Riccati-Based Interior-Point Solves` | `for control problems with inequality constraints each interior-point iteration solves a block-tridiagonal KKT system with cost O(N (n + m)**3) by a Riccati recursion (Rao-Wright-Rawlings, Frison); a dense solve is O((N (n + m))**3), a factor N**2 more` |
| 559 | `c2acc4d4` | `Rule` | `Low-Rank and Sparse Representations of Value Functions` | `for smooth value functions on moderate dimensions sparse-grid or tensor-train dynamic programming reduces the M**d storage to O(M d r**2) (r = rank) for low-rank structure, with convergence in the contraction norm provided the projection is nonexpansive; no guarantee of low rank for general problems (stated from the literature)` |
| 560 | `5820df41` | `Rule` | `Monotone Scheme Requirement for HJB` | `for fully nonlinear HJB equations only monotone, stable and consistent schemes are guaranteed to converge to the viscosity solution (Barles-Souganidis); higher-order non-monotone schemes (ENO, WENO, DG) can converge to a wrong solution at nonsmooth points, so a monotone fallback or a limiter is needed near kinks` |


#### P14.C08 Graph Variational Problems: Large-Scale and Certified Methods  (leaves 561..569, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 561 | `5a640c5b` | `Rule` | `Laplacian Solvers at Scale` | `Dirichlet and Poisson problems on graphs with m edges are solved in near-linear time (Spielman-Teng, Cohen-Kyng-Miller-Peebles-Peng-Rao-Xu, O(m log**c n log(1/eps))) in theory; in practice conjugate gradients with algebraic multigrid or incomplete Cholesky preconditioning (O(m) per iteration, condition number independent of the mesh size) is used; CG iteration count O(sqrt(kappa) log(1/eps))` |
| 562 | `4f587d52` | `Rule` | `Spectral Sparsification` | `sampling edges with probability proportional to w_e R_eff(e) (and reweighting) yields a graph with O(n log n/eps**2) edges whose quadratic form is within a factor 1 +- eps of the original for all vectors (Spielman-Srivastava 2008), so Dirichlet-type variational problems on dense graphs can be solved on a sparse proxy with controlled error` |
| 563 | `11993f8f` | `Rule` | `Effective Resistances by Random Projection` | `all effective resistances can be approximated within 1 + eps using O(log n/eps**2) Laplacian solves (Spielman-Srivastava, Johnson-Lindenstrauss projection of the incidence matrix); each solve costs near-linear time; exact values need one pseudoinverse (O(n**3)) or Cholesky of the grounded Laplacian` |
| 564 | `cf73b470` | `Rule` | `Duality-Gap Certificates for Total Variation` | `for the TV denoising problem min (1/2) norm(u - y)**2 + lambda TV(u) the dual is max over edge variables with abs(p_e) <= lambda w_e of -(1/2) norm(y - div p)**2 + ..., and the duality gap G(u,p) bounds the error norm(u - u*)**2 <= 2 G(u,p) (strong convexity of the data term); stop primal-dual iterations (Chambolle-Pock O(1/k) ergodic, O(1/k**2) accelerated) when G < tol` |
| 565 | `78ace7b6` | `Rule` | `Parametric Max-Flow for Exact TV` | `the level sets of the TV-denoising solution are minimum cuts of a parametric family, so all of them are obtained by a single parametric push-relabel computation in the time of one max-flow (Gallo-Grigoriadis-Tarjan, Chambolle-Darbon, Hochbaum); exact up to the quantisation of the data and parallelisable` |
| 566 | `132d45ac` | `Rule` | `IRLS and Newton for the p-Laplacian: for p in (1, 2) iterate u <- argmin sum w_ij r_ij (u_i - u_j)**2 with r_ij = abs(u_i - u_j)**(p-2) smoothed by epsilon (iteratively reweighted least squares); convergence is linear and slows as p` | `1; for p > 2 Newton with line search or the Kaczanov iteration converges globally; for p -> infinity use the tug-of-war iteration u(x) = (max + min)/2 of neighbours (value iteration of the game)` |
| 567 | `d862fa0a` | `Rule` | `Spectral Methods with Guarantees` | `the Fiedler vector by Lanczos or LOBPCG costs O(m) per iteration with convergence governed by the gap lambda_3/lambda_2; Cheeger sweep cuts give conductance at most sqrt(2 lambda_2) and the true optimum is at least lambda_2/2, bracketing the isoperimetric problem within a quadratic factor (certificate via the pair of bounds)` |
| 568 | `3dd761b8` | `Rule` | `Max-Flow Algorithms for Cuts` | `Boykov-Kolmogorov (augmenting trees, practical on grid vision graphs with unknown worst case O(m n**2 \|C\|)), push-relabel with global relabelling and gap heuristic (O(n**2 sqrt(m)) highest-label), Dinic with blocking flows (O(n**2 m), O(m min(n**(2/3), m**(1/2))) on unit capacity); the exact cut certificate is the saturated residual cut` |
| 569 | `89c1ce72` | `Rule` | `Submodularity Check and Move-Making Fallbacks` | `if some pairwise term violates V(0,0) + V(1,1) <= V(0,1) + V(1,0) the binary energy is not graph-cut solvable; use roof duality (QPBO: persistent partial labelling), alpha-expansion for metric multi-label energies (factor 2 for the Potts model, 2 max V/min V for general metrics), or tree-reweighted message passing with a lower bound as optimality certificate` |


#### P14.C09 Certification, Diagnostics and Validated Checks of Structure Preservation  (leaves 570..576, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 570 | `10f723fc` | `Rule` | `Numerical Symplecticity Check` | `form the Jacobian M of the one-step map by finite differences (central, step 1e-6) or by propagating the variational equations and verify norm(M^T J M - J) at the expected level; measured on the pendulum determinant error for symplectic Euler, Verlet, midpoint, Gauss 2, Forest-Ruth, Suzuki 4, Yoshida 6 is below 3e-10 (finite-difference noise), for RK4 6.5e-8 and for explicit Euler 2.2e-2 at h = 0.2` |
| 571 | `a30aac3d` | `Rule` | `Log-Log Slope Test of Invariants` | `the maximum energy error versus h on a log-log plot has slope p for a symplectic method of order p (measured on the pendulum: symplectic Euler 1.0, Verlet 2.0), and slope p for the maximum over a fixed interval for non-symplectic methods; a smaller slope signals a non-smooth force, an inconsistent starting procedure, or a loose implicit tolerance` |
| 572 | `52eef6af` | `Rule` | `Starting Procedures for Multistep Position Recursions` | `the two-step Verlet recursion needs q_1 = q_0 + h v_0 + h**2 A(q_0)/2 (error O(h**3)); a first-order start (Euler) degrades the global order to 1 in the position phase; use the one-step Verlet or the initial momentum relation p_0 = -D_1 L_d(q_0, q_1) to get a consistent q_1 with order 2` |
| 573 | `867bc97f` | `Rule` | `Two-Method Comparison for Certification` | `run two independent integrators of different structure (e.g. Verlet and Gauss 2) at two step sizes each; agreement of the four results within the claimed order laws is an inexpensive posteriori check; disagreement beyond C h**p flags a bug, a resonance or a non-smoothness` |
| 574 | `3a45b580` | `Rule` | `Validated Enclosures of Hamiltonian Flows` | `Taylor-model and Lohner-type interval integrators (COSY, VNODE, CAPD) enclose the exact flow rigorously for finite time, but the enclosures grow exponentially (wrapping effect), are not symplectic, and are therefore used for finite-time certification (periodic orbits, KAM verification by computer-assisted proofs) rather than long runs; stated from the literature` |
| 575 | `89933ebd` | `Rule` | `Checklist of Failure Cases` | `symplectic integrators lose their long-time behaviour with discontinuous forces, state-based step-size adaptation, h w beyond the resonance limit (sqrt(2)/w_max for Verlet), implicit tolerances looser than the required invariant tolerance and, in very long runs, rounding accumulation; projection fails at stationary points of H; discrete gradient and Gauss schemes fail when the nonlinear solver fails (fixed-point divergence at h w >= 2); Moser-Veselov and Lie methods fail (Newton or the logarithm) when the rotation angle per step approaches pi, where the Rodrigues inverse is singular` |
| 576 | `e3dd006a` | `Rule` | `/bin/bash` | `line 1: unalias: unsetenv: not found` |


# 17. REGENERATION
Rebuild `.vdvar` from `discrete-variational-calculus.md` whenever the embedded SHA-256 (§16.3) changes.
