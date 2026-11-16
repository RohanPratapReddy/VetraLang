# DIVERGENCE TREE CONTAINER — `DivergenceTree` (`$std::tree::divergence`) : A FROZEN, ASYNC-ACCESSIBLE FLUX, CODIFFERENTIAL & INFORMATION-DIVERGENCE TREE OVER `divergence.md`

- **NOTE**: New **sub-namespace member** `$std::tree::divergence` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc` tree suite.
- **NOTE**: Its leaves are **exactly the 832 entries** of [`divergence.md`](./divergence.md) (364 table rows + 468 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a vector field, tensor field, Riemannian manifold field, graph flow, or probability pair `(P, Q)`, what is `nabla . F` / `div_g(X)` / `D_f(P || Q)`, which Gauss/Reynolds/Liouville/FVM theorem applies, and is the field solenoidal (`nabla . F = 0`)?"*

```mermaid
flowchart LR
    CAT["divergence.md<br/>(832 entries)"] --> BLD["DivergenceTreeBuilder"] --> VDIV[".vdiv (mmap, CRC32C)"] --> TREE["DivergenceTree"] --> EMIT["DivergenceEmitter / FVMConservation"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **9 Parts**, **35 Chapters**, **39 Groups**, **832 Leaves** (468 rules + 364 rows), **84 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **13966 B (~13.6 KiB)**; Cold (Tier 4) = 16N: 13312 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: DivergenceKind : u8 { CartesianND = 0, VectorIdentity = 1, GaussFlux = 2, CoordinateCurvilinear = 3, SingularDelta = 4, RiemannianVossWeyl = 5, TensorStress = 6, InfoGeomFDivergence = 7, DiscreteFVM = 8 }
$struct: DivLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DivBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DivLeafCold { u32 expr_str_off; u32 div_str_off; u32 source_line; u16 flags; u8 coord_sys; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, CODIFFERENTIAL/FVM EMISSION & `.vdiv` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`DivEpochGuard`); `.vdiv` magic `"VDIV"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8241..E8248`)
```vetra
$struct: $state_divtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_divtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_divtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_divtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_divtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_divtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_divtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "divergence_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_divtree_empty;
    $transition: ($from <- &$state_divtree_empty,          $to <- &$state_divtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_divtree_ingesting; }
    $transition: ($from <- &$state_divtree_ingesting,      $to <- &$state_divtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_divtree_canonicalizing; }
    $transition: ($from <- &$state_divtree_canonicalizing, $to <- &$state_divtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_divtree_phf_building; }
    $transition: ($from <- &$state_divtree_phf_building,   $to <- &$state_divtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_divtree_frozen_ready; }
    $transition: ($from <- &$state_divtree_empty,          $to <- &$state_divtree_mmap_readonly,  $guard <- (vdiv_opened == true))            { $current_state <- &$state_divtree_mmap_readonly; }
    $transition: ($from <- &$state_divtree_mmap_readonly,  $to <- &$state_divtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_divtree_corrupted; }
}
$struct: DivRuleNotFound        { u32 code <- 8241u; str error_id <- "E8241"; str head; str message; }
$struct: DivSupportMismatch     { u32 code <- 8242u; str error_id <- "E8242"; str detail; str message; }
$struct: DivCatalogCorruptError { u32 code <- 8248u; str error_id <- "E8248"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, DivergenceKind },
    $struct: { DivLeafHot, DivBranchRecord, DivLeafCold,
               $state_divtree_empty, $state_divtree_ingesting, $state_divtree_canonicalizing, $state_divtree_phf_building, $state_divtree_frozen_ready, $state_divtree_mmap_readonly, $state_divtree_corrupted,
               DivRuleNotFound, DivSupportMismatch, DivCatalogCorruptError },
    $stmac:  { divergence_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`derivatives.md`](../grad/derivatives.md), [`curl.md`](../curl/curl.md), [`divergence.md`](./divergence.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (nD Divergence, Identities, Gauss Theorem, Curvilinear Coordinates)** | 0 | 36 | 36 |
| P01.C01 | Core Divergence Definitions, Identities & Integral Theorems | 0 | 12 | 12 |
| P01.C02 | Divergence Table | 12 | 36 | 24 |
| **P02** | **MANIFOLD, TENSOR, DISTRIBUTIONAL, INFORMATION-GEOMETRIC, AND DISCRETE DIVERGENCE** | 36 | 58 | 22 |
| P02.C01 | Advanced Divergence Theorems | 36 | 44 | 8 |
| P02.C02 | Advanced Divergence Table | 44 | 58 | 14 |
| **P03** | **DIVERGENCE DEFINITIONS AND COORDINATE FORMULAS IN ALL STANDARD ORTHOGONAL SYSTEMS** | 58 | 147 | 89 |
| P03.C01 | Divergence Definitions and Forms | 58 | 77 | 19 |
| P03.C02 | Index Notation and Tensor Identities | 77 | 102 | 25 |
| P03.C03 | Orthogonal Curvilinear Divergence Formulas | 102 | 129 | 27 |
| P03.C04 | General Curvilinear and Riemannian Divergence | 129 | 147 | 18 |
| **P04** | **DIVERGENCE IDENTITIES AND SECOND-ORDER OPERATORS** | 147 | 228 | 81 |
| P04.C01 | Product Rules and First-Order Identities | 147 | 178 | 31 |
| P04.C02 | Laplacian Identities | 178 | 228 | 50 |
| **P05** | **DISTRIBUTIONAL DIVERGENCE, SOBOLEV SPACES AND THEOREMS** | 228 | 310 | 82 |
| P05.C01 | Distributional and Weak Divergence | 228 | 262 | 34 |
| P05.C02 | Divergence Theorem and Integral Identities | 262 | 310 | 48 |
| **P06** | **LARGE TABLE OF DIVERGENCES OF STANDARD FIELDS** | 310 | 441 | 131 |
| P06.C01 | Divergences of Polynomial, Linear and Elementary Fields | 310 | 371 | 61 |
| P06.C02 | Divergences of Fluid, Vortex and Source Fields | 371 | 409 | 38 |
| P06.C03 | Divergences of Electromagnetic and Other Physical Fields | 409 | 441 | 32 |
| **P07** | **PHYSICAL LAWS, CONSERVATION LAWS AND PDES IN DIVERGENCE FORM** | 441 | 510 | 69 |
| P07.C01 | Continuity, Transport and Conservation Laws | 441 | 510 | 69 |
| **P08** | **NUMERICAL DIVERGENCE, FINITE VOLUME, MIXED ELEMENTS AND PROJECTION METHODS** | 510 | 598 | 88 |
| P08.C01 | Finite Difference, Finite Volume and Staggered Grids | 510 | 543 | 33 |
| P08.C02 | Mixed Finite Elements and Divergence-Conforming Spaces | 543 | 575 | 32 |
| P08.C03 | Projection Methods, Divergence Cleaning and Constraints | 575 | 598 | 23 |
| **P09** | **DIVERGENCE IN MACHINE LEARNING, FLOWS AND PROBABILITY** | 598 | 832 | 234 |
| P09.C01 | Divergence in Normalizing Flows and Dynamics | 598 | 681 | 83 |
| P09.C02 | Diagnosis, Method Selection And Cost Of Divergence Without A Closed Form | 681 | 693 | 12 |
| P09.C03 | Finite Difference Divergence On Structured Grids | 693 | 703 | 10 |
| P09.C04 | Curvilinear, Metric And Conservation Forms | 703 | 708 | 5 |
| P09.C05 | Finite Volume And Gauss-Theorem Evaluation | 708 | 717 | 9 |
| P09.C06 | Spectral, Chebyshev And Fourier Differentiation | 717 | 728 | 11 |
| P09.C07 | Automatic Differentiation And Stochastic Divergence Estimators | 728 | 740 | 12 |
| P09.C08 | Divergence Of Neural And Learned Fields | 740 | 748 | 8 |
| P09.C09 | Noisy And Scattered Data: Regularised Divergence | 748 | 760 | 12 |
| P09.C10 | Enforcing Divergence-Free Constraints | 760 | 777 | 17 |
| P09.C11 | Helmholtz-Hodge And Potential-Based Divergence Splitting Numerics | 777 | 787 | 10 |
| P09.C12 | Finite Element Recovery Of Divergence And Error Estimation | 787 | 794 | 7 |
| P09.C13 | Surfaces, Level Sets And Manifolds | 794 | 800 | 6 |
| P09.C14 | Diagnostics, Error Laws And Failure Modes | 800 | 808 | 8 |
| P09.C15 | Fluid, Electromagnetic And Transport Uses Of Computed Divergence | 808 | 819 | 11 |
| P09.C16 | Further Numerical Variants And Failure Cases | 819 | 832 | 13 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `divergence.md`, 989 lines, SHA-256 `c6f701fcfa0cfeb297a723e3f5760baa7af1b5793490e70dda9119b38b2aae13` |
| Table rows parsed | 364 |
| Rule lines parsed | 468 |
| **Leaves emitted below** | **832** |
| Source pipe-lines accounted for | 394 = 364 rows + 468 rule rows + 12 header rows + 12 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 832 of 832 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (nD Divergence, Identities, Gauss Theorem, Curvilinear Coordinates)  (leaves 0..35)


#### P01.C01 Core Divergence Definitions, Identities & Integral Theorems  (leaves 0..11, 12 leaves)

> Scope: Exhaustive catalog of mathematical divergence: nD Cartesian, Einstein summation, coordinate-free flux-per-volume limit, algebraic & second-order identities, Gauss-Ostrogradsky theorem, solenoidal criterion, cylindrical/spherical/curvilinear coordinates, inverse-square & singular fields, Riemannian Voss-Weyl, codifferential *d*, tensor/stress divergence, distributional/Rankine-Hugoniot jump, Liouville phase-space, information-geometric divergences (KL, JS, Bregman, Renyi), neural score/Hutchinson trace, and discrete FVM/DEC divergence. Expanded coverage: definitions (flux density, Jacobian trace, Lie derivative of volume form) and index notation; divergence and Laplacian formulas in Cartesian, polar, cylindrical, spherical, parabolic/elliptic cylindrical, prolate/oblate spheroidal, toroidal, bipolar, bispherical, paraboloidal, general curvilinear (1/J d_i(J F^i)) and Riemannian forms; full identity tables (products, Laplacian of products and compositions, vector Laplacian, Bochner, Euler homogeneity, tensor/stress divergence, dyads); distributional divergence (Coulomb and 2D log sources), H(div) and normal traces, Bogovskii and Helmholtz-Leray theory; Gauss/Green/Stokes-Cartan/Reynolds/Leibniz/Pohozaev/Rellich/Noether theorems; large tables of divergences of standard polynomial, radial, fluid, source and electromagnetic fields; physical conservation laws (continuity, Gauss laws, Navier-Stokes, Euler, shallow water, Fokker-Planck, Liouville, Vlasov, MHD, elasticity, Rankine-Hugoniot); numerical divergence (finite difference, finite volume, MAC grids, DEC, Raviart-Thomas/BDM, projection methods, divergence cleaning); and machine-learning uses (continuous normalizing flows, Hutchinson estimators, probability-flow ODEs, score matching, Stein identities, divergence-free networks, dissipativity).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `412a7ff5` | `Rule` | `Cartesian nD Divergence` | `nabla . F = sum_(i=1..n) dF_i / dx_i (= dF_x/dx + dF_y/dy + dF_z/dz in 3D)` |
| 1 | `5d851055` | `Rule` | `Einstein Summation Form` | `nabla . F = d_i F_i (trace of Jacobian J_F = tr(nabla F))` |
| 2 | `68ac45a8` | `Rule` | `Flux-Per-Volume Definition` | `(nabla . F)(p) = lim_(vol(V)->0) (1 / vol(V)) * iint_(dV) F . n dS` |
| 3 | `9350a62f` | `Rule` | `Linearity of Divergence` | `nabla . (a*F + b*G) = a*(nabla . F) + b*(nabla . G) (constants a, b)` |
| 4 | `2d1113f8` | `Rule` | `Scalar-Vector Product Rule` | `nabla . (phi * F) = phi * (nabla . F) + (nabla phi) . F` |
| 5 | `9048b329` | `Rule` | `Divergence of Cross Product` | `nabla . (F x G) = G . (nabla x F) - F . (nabla x G)` |
| 6 | `3e55bffe` | `Rule` | `Divergence of Gradient (Laplacian)` | `nabla . (nabla phi) = nabla**2 phi = Delta phi` |
| 7 | `9288f5b7` | `Rule` | `Divergence of Curl (Solenoidal Identity)` | `nabla . (nabla x F) = 0 (for C**2 vector field F)` |
| 8 | `5b60194a` | `Rule` | `Solenoidal / Vector Potential Criterion` | `nabla . F = 0 on contractible domain <=> F = nabla x A (in 3D, closed 2-form)` |
| 9 | `3fffca83` | `Rule` | `Gauss-Ostrogradsky Divergence Theorem` | `iiint_V (nabla . F) dV = iint_(dV) F . n dS` |
| 10 | `779b7b98` | `Rule` | `Green's First Identity (Integration by Parts)` | `iiint_V (phi * Delta psi + nabla phi . nabla psi) dV = iint_(dV) phi * (nabla psi . n) dS` |
| 11 | `4aeac907` | `Rule` | `Continuity Equation / Reynolds Transport` | `d/dt int_(V(t)) rho dV = int_(V(t)) (d rho/dt + nabla . (rho*v)) dV` |


#### P01.C02 Divergence Table  (leaves 12..35, 24 leaves)

| ord | key | kind | expression | divergence (nabla . F) |
|---:|:---|:---|:---|:---|
| | | | **Basic Cartesian & Polynomial Fields** | |
| 12 | `1207c64b` | `Row` | `Constant field (c_1, ..., c_n)` | `0` |
| 13 | `51a48a89` | `Row` | `Position vector r = (x_1, ..., x_n) in R**n` | `n (3 in 3D, 2 in 2D)` |
| 14 | `95936a35` | `Row` | `Radial power field r**p * r_vec in R**n` | `(p + n) * r**p (r > 0; 0 when p = -n)` |
| 15 | `03c2d7e4` | `Row` | `Linear matrix field A * x` | `tr(A) = sum_i A_(ii)` |
| 16 | `3359f296` | `Row` | `Rigid-body rotation omega x r` | `0 (incompressible)` |
| 17 | `4043fa95` | `Row` | `Pure shear (a*y, 0, 0)` | `0` |
| 18 | `b8d3745b` | `Row` | `Anisotropic stretch (a*x, b*y, c*z)` | `a + b + c` |
| 19 | `842106c3` | `Row` | `Polynomial monomial (x**a * y**b, y**c * z**d, z**e * x**f)` | `a*x**(a-1)*y**b + c*y**(c-1)*z**d + e*z**(e-1)*x**f` |
| | | | **Central, Inverse-Square & Singular Fields** | |
| 20 | `345df2a1` | `Row` | `Central radial field f(r) * r_hat in R**n` | `f'(r) + ((n - 1) / r) * f(r) (r > 0)` |
| 21 | `1de8aa5c` | `Row` | `3D Coulomb / Newtonian r_vec / r**3` | `0 on R**3 \ {0}; 4*pi * delta**3(r) distributionally` |
| 22 | `c34cfd01` | `Row` | `nD Newtonian kernel r_vec / r**n` | `0 on R**n \ {0}; area(S**(n-1)) * delta**n(r) distributionally` |
| 23 | `2ed1fc3b` | `Row` | `2D logarithmic source (x, y) / (x**2 + y**2)` | `0 on R**2 \ {0}; 2*pi * delta**2(r) distributionally` |
| 24 | `5acc5298` | `Row` | `Yukawa / screened potential field e**(-m*r) * r_vec / r**3` | `-m * e**(-m*r) / r**2 (r > 0) + 4*pi * delta**3(r)` |
| | | | **Cylindrical, Spherical & Curvilinear Coordinates** | |
| 25 | `52fbdac4` | `Row` | `Cylindrical F = (F_rho, F_phi, F_z)` | `(1/rho)*d(rho*F_rho)/drho + (1/rho)*dF_phi/dphi + dF_z/dz` |
| 26 | `cdc8db6d` | `Row` | `Cylindrical purely radial F = f(rho) * e_rho` | `f'(rho) + f(rho)/rho` |
| 27 | `9b80ad0f` | `Row` | `Cylindrical purely azimuthal F = f(rho) * e_phi` | `0` |
| 28 | `8487d4fc` | `Row` | `Spherical F = (F_r, F_theta, F_phi)` | `(1/r**2)*d(r**2*F_r)/dr + (1/(r*sin(theta)))*d(F_theta*sin(theta))/dtheta + (1/(r*sin(theta)))*dF_phi/dphi` |
| 29 | `221a1f5f` | `Row` | `Spherical radial field F = f(r) * e_r` | `f'(r) + (2/r)*f(r)` |
| 30 | `b4d5572a` | `Row` | `Orthogonal curvilinear (h_1, h_2, h_3)` | `(1/(h_1*h_2*h_3)) * (d_1(h_2*h_3*F_1) + d_2(h_1*h_3*F_2) + d_3(h_1*h_2*F_3))` |
| | | | **Trigonometric, Exponential, Fluid & Neural/ML Fields** | |
| 31 | `c9090af8` | `Row` | `Plane wave A * e**(i*(k . r - w*t))` | `i * (k . A) * e**(i*(k . r - w*t)) (0 if transverse k . A = 0)` |
| 32 | `d638570c` | `Row` | `Taylor-Green 2D vortex (sin x * cos y, -cos x * sin y, 0)` | `0 (incompressible)` |
| 33 | `6712bcb5` | `Row` | `Gaussian radial field e**(-r**2 / 2) * r_vec in R**n` | `(n - r**2) * e**(-r**2 / 2)` |
| 34 | `e2d178c0` | `Row` | `Hyvarinen score field s(x) = nabla_x ln p(x)` | `Delta_x ln p(x) (used in score matching loss)` |
| 35 | `5554933d` | `Row` | `Softmax / log-sum-exp gradient field nabla LSE(x)` | `sum_i p_i*(1 - p_i) = 1 - sum_i p_i**2 (p = softmax(x))` |


### Part P02 — MANIFOLD, TENSOR, DISTRIBUTIONAL, INFORMATION-GEOMETRIC, AND DISCRETE DIVERGENCE  (leaves 36..57)


#### P02.C01 Advanced Divergence Theorems  (leaves 36..43, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 36 | `433e7bd6` | `Rule` | `Riemannian Voss-Weyl Divergence` | `div_g(X) = (1 / sqrt(abs(det g))) * d_i (sqrt(abs(det g)) * X^i) = nabla_i X^i` |
| 37 | `18a4ab1a` | `Rule` | `Exterior Calculus Codifferential Form` | `div(X) = * d * (X^flat) = -delta(X^flat) on an oriented Riemannian 3-manifold (delta = -* d * on 1-forms in dimension 3; in general div X = -delta X^flat)` |
| 38 | `94e39a9c` | `Rule` | `2-Tensor / Stress Divergence` | `(div T)_i = d_j T_(ij) (Cartesian) or nabla_j T^(ij) (manifold; Cauchy momentum rho*(dv/dt) = div(sigma) + f)` |
| 39 | `b8005473` | `Rule` | `Distributional (Weak) Divergence` | `<nabla . F, phi> = -<F, nabla phi> for all test functions phi in C_c**infty(R**n)` |
| 40 | `08ead6f4` | `Rule` | `Graph / Network Divergence` | `(div_G f)(v) = sum_(u ~ v) w_(uv) * f_(uv) (negative adjoint of graph gradient)` |
| 41 | `680e7662` | `Rule` | `Liouville's Theorem (Hamiltonian Phase Space)` | `div(X_H) = sum_i (d/dq_i(dH/dp_i) + d/dp_i(-dH/dq_i)) = 0 (volume-preserving)` |
| 42 | `897907d2` | `Rule` | `Discrete Finite-Volume (FVM) Divergence` | `(div_h F)_K = (1 / vol(K)) * sum_(e in dK) F_e . n_(K,e) * area(e)` |
| 43 | `226cdaa9` | `Rule` | `Statistical f-Divergence Framework` | `D_f(P \|\| Q) = int f(dP / dQ) dQ for convex f with f(1) = 0 (non-negative by Jensen)` |


#### P02.C02 Advanced Divergence Table  (leaves 44..57, 14 leaves)

| ord | key | kind | expression | formula / condition |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 44 | `91672f76` | `Row` | `Piecewise smooth F with jump across surface S` | `H(g)*(nabla . F) + delta(g)*([F] . nabla g) (Rankine-Hugoniot normal flux jump)` |
| 45 | `5428542c` | `Row` | `Gauss's law in electrostatics` | `nabla . E = rho / eps_0` |
| 46 | `cdde7d72` | `Row` | `Gauss's law for magnetism (no monopoles)` | `nabla . B = 0` |
| 47 | `4ad1aa35` | `Row` | `Einstein tensor divergence (contracted Bianchi)` | `nabla_mu G^(mu nu) = 0 (local energy-momentum conservation)` |
| 48 | `df7515a8` | `Row` | `Kullback-Leibler (KL) divergence D_KL(P \|\| Q)` | `sum p(x) * ln(p(x) / q(x)) >= 0 (Gibbs' inequality; asymmetric)` |
| 49 | `5176f5b2` | `Row` | `Jensen-Shannon (JS) divergence D_JS(P \|\| Q)` | `(1/2)*D_KL(P \|\| M) + (1/2)*D_KL(Q \|\| M), M = (P + Q)/2 (symmetric, bounded in [0, ln 2])` |
| 50 | `2ce56fb0` | `Row` | `Total Variation (TV) distance` | `(1/2) * sum abs(p(x) - q(x)) (f(t) = (1/2)*abs(t - 1))` |
| 51 | `13f3f6e1` | `Row` | `Squared Hellinger distance H**2(P, Q)` | `(1/2) * int (sqrt(dP) - sqrt(dQ))**2 (symmetric, in [0, 1])` |
| 52 | `759fbf53` | `Row` | `Pearson Chi-Square divergence` | `int ((dP - dQ)**2 / dQ) (f(t) = (t - 1)**2)` |
| 53 | `1a10b12c` | `Row` | `Bregman divergence D_F(p, q)` | `F(p) - F(q) - <nabla F(q), p - q> (strictly convex F)` |
| 54 | `f8a8ecda` | `Row` | `Renyi alpha-divergence D_alpha(P \|\| Q)` | `(1 / (alpha - 1)) * ln(sum p(x)**alpha * q(x)**(1 - alpha)) (lim_(alpha->1) = D_KL)` |
| 55 | `de944004` | `Row` | `Hutchinson stochastic trace estimator (Neural ODE)` | `nabla . f(x) = E_(v ~ N(0,I)) [v^T * J_f(x) * v]` |
| 56 | `98fab29f` | `Row` | `Discrete FVM Gauss conservation` | `sum_K vol(K) * (div_h F)_K = sum_(boundary e) F_e . n_e * area(e)` |
| 57 | `b0c4ccb1` | `Row` | `Discrete DEC divergence-of-curl exactness` | `d_2 * d_1 = 0 identically on any simplicial or cubical mesh` |


### Part P03 — DIVERGENCE DEFINITIONS AND COORDINATE FORMULAS IN ALL STANDARD ORTHOGONAL SYSTEMS  (leaves 58..146)


#### P03.C01 Divergence Definitions and Forms  (leaves 58..76, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 58 | `d22bb83f` | `Rule` | `Component Form Definition` | `nabla . F = sum_(i=1..n) d F_i/d x_i for F = (F_1, ..., F_n) in C**1 on an open subset of R**n` |
| 59 | `5fc04b65` | `Rule` | `Flux Density Limit` | `(nabla . F)(p) = lim_(V->p) (1 / vol(V)) * iint_(dV) F . n dS, with V shrinking to p and n the outward unit normal (coordinate-free definition)` |
| 60 | `d52fe4b8` | `Rule` | `Divergence as Trace of Jacobian` | `nabla . F = tr(J_F) with J_F the matrix (d F_i / d x_j), invariant under orthogonal changes of Cartesian coordinates` |
| 61 | `dad85f1b` | `Rule` | `Divergence as Jacobian Determinant Rate` | `d/dt det(D phi_t) = (div v)(phi_t) det(D phi_t) for the flow phi_t of x' = v(x) (Liouville formula)` |
| 62 | `ad6a3730` | `Rule` | `Divergence as Volume Expansion Rate: (1/vol(V(t))) d vol(V(t))/dt` | `(nabla . v)(p) as V(t) shrinks to p, for material volumes transported by v` |
| 63 | `eb0abd72` | `Rule` | `Divergence as Lie Derivative` | `L_X vol = (div X) vol, with vol the Riemannian (or Euclidean) volume form and X a vector field` |
| 64 | `7ffdaf25` | `Rule` | `Divergence Operator Notation` | `div F = nabla . F = F_(i,i) = d_i F_i with summation over repeated indices` |
| 65 | `005b9696` | `Rule` | `Divergence of Vector Field Units` | `if F has units [F] and length scale L then div F has units [F]/L` |
| 66 | `895ca20b` | `Rule` | `Divergence Is a Scalar: under orthogonal x` | `Q x with Q in O(n), (nabla . F')(x') = (nabla . F)(x) for F'(x') = Q F(x) (invariant scalar, no pseudo-scalar sign)` |
| 67 | `14d3795c` | `Rule` | `Divergence Under Scaling` | `if G(x) = F(a*x) with constant a then (div G)(x) = a * (div F)(a*x)` |
| 68 | `4a7e30a2` | `Rule` | `Divergence Under Translation` | `div[F(x - x0)] = (div F)(x - x0)` |
| 69 | `2df22c5a` | `Rule` | `Divergence of Constant Coefficient Linear Combinations` | `div(a F + b G) = a div F + b div G` |
| 70 | `1c6aba4f` | `Rule` | `Divergence Symbol` | `the symbol of div is sigma(xi) F = i xi . F, surjective for xi != 0 with kernel the hyperplane xi-perp` |
| 71 | `f9782f54` | `Rule` | `Divergence Kernel on R3` | `ker(div) on smooth fields = {curl A} (every solenoidal field has a vector potential on R**3)` |
| 72 | `8133bbba` | `Rule` | `Divergence Adjoint Gradient` | `integral(phi div F dV) = -integral(F . nabla phi dV) for phi F compactly supported (div and -grad are formal adjoints)` |
| 73 | `f9c2a8cc` | `Rule` | `Divergence of Vector Field in nD Cartesian` | `div F = d_1 F_1 + ... + d_n F_n (n = 1: F'(x); n = 2: planar divergence; n = 3: spatial)` |
| 74 | `3e5c57c9` | `Rule` | `Divergence in 1D` | `div F = dF/dx and the divergence theorem reduces to the fundamental theorem of calculus: integral(a..b) F' dx = F(b) - F(a)` |
| 75 | `c37c7fbd` | `Rule` | `Sphere Flux Form` | `(nabla . F)(p) = lim_(r->0) (1/vol(B_r)) * oint_(S_r(p)) F . n dS with balls B_r(p) (special case of the flux density limit)` |
| 76 | `981ac53d` | `Rule` | `Normal Component Flux Meaning` | `F . n is the volumetric flow rate per unit area of the field F crossing a surface with normal n` |


#### P03.C02 Index Notation and Tensor Identities  (leaves 77..101, 25 leaves)

| ord | key | kind | expression | value / identity |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 77 | `141982a2` | `Row` | `Divergence in index notation` | `d_i F_i (sum over i)` |
| 78 | `8a966fe9` | `Row` | `Divergence of row-convention tensor T` | `(div T)_i = d_j T_(ij) (divergence on the last index, rows are vectors)` |
| 79 | `31db332f` | `Row` | `Divergence of column-convention tensor T` | `(div T)_j = d_i T_(ij) (divergence on the first index)` |
| 80 | `f08b9644` | `Row` | `Divergence of symmetric tensor` | `div T = (d_j T_(ij)) independent of convention when T = T**T` |
| 81 | `4d8e129b` | `Row` | `Div of phi I` | `div(phi I) = nabla phi` |
| 82 | `388df18c` | `Row` | `Div of phi T` | `div(phi T) = phi div T + T nabla phi (row convention, T nabla phi = T_(ij) d_j phi)` |
| 83 | `d2074e75` | `Row` | `Div of dyad a (x) b (row convention)` | `div(a (x) b) = a (nabla . b) + (b . nabla) a with (a (x) b)_(ij) = a_i b_j` |
| 84 | `a731332d` | `Row` | `Div of dyad b (x) a (row convention)` | `(div (b (x) a))_i = d_j (b_i a_j) = b_i (nabla . a) + (a . nabla) b_i` |
| 85 | `d035e4b8` | `Row` | `Div of position dyad` | `div(x (x) x) = (n + 1) x in R**n (row convention)` |
| 86 | `6259eb87` | `Row` | `Div of identity` | `div I = 0` |
| 87 | `07b596fc` | `Row` | `Div of A x with constant matrix A` | `div(A x) = tr(A)` |
| 88 | `0e63f278` | `Row` | `Div of quadratic form times constant vector` | `div((x**T A x) c) = c . (A + A**T) x for constant A and constant vector c` |
| 89 | `382e7cd0` | `Row` | `Div of Hessian` | `div(nabla**2 u) = nabla (Delta u) (row convention, C**3 u)` |
| 90 | `1ad3c5fc` | `Row` | `Div of cofactor of Hessian` | `div(cof(D**2 u)) = 0 (Piola-type identity for gradients)` |
| 91 | `631473f1` | `Row` | `Divergence form of Monge-Ampere` | `det(D**2 u) = (1/n) div(cof(D**2 u) nabla u)` |
| 92 | `aa8f05a7` | `Row` | `Div of gradient dyad` | `div(nabla u (x) nabla u) = (Delta u) nabla u + nabla (abs(nabla u)**2 / 2)` |
| 93 | `0c9873d7` | `Row` | `Stress-energy of scalar field` | `div(nabla u (x) nabla u - (1/2) abs(nabla u)**2 I) = (Delta u) nabla u` |
| 94 | `f80f6893` | `Row` | `Div of Maxwell stress (electric)` | `div(eps_0 (E (x) E - (1/2) abs(E)**2 I)) = eps_0 (div E) E - eps_0 E x (curl E) = rho E for curl E = 0` |
| 95 | `992b29db` | `Row` | `Levi-Civita and divergence` | `d_i (eps_(ijk) d_j F_k) = 0` |
| 96 | `07036660` | `Row` | `Divergence of cross product (index)` | `d_i (eps_(ijk) F_j G_k) = eps_(ijk) (d_i F_j) G_k + eps_(ijk) F_j d_i G_k` |
| 97 | `33b00c73` | `Row` | `Trace of product of Jacobians` | `tr(J_F J_G) = d_i F_j d_j G_i` |
| 98 | `aa06ea91` | `Row` | `Trace of Jacobian square` | `tr(J**2) = d_i F_j d_j F_i = norm(S)_F**2 - norm(Omega)_F**2 (S, Omega symmetric and skew parts of J)` |
| 99 | `0be610c7` | `Row` | `Jacobian Frobenius split` | `norm(J)_F**2 = norm(S)_F**2 + norm(Omega)_F**2` |
| 100 | `e5a7435e` | `Row` | `Divergence and strain trace` | `div F = tr(S) (the antisymmetric part of J has zero trace)` |
| 101 | `bea9c54a` | `Row` | `Deviatoric strain` | `S_dev = S - (1/n)(div F) I (traceless part of symmetric gradient)` |


#### P03.C03 Orthogonal Curvilinear Divergence Formulas  (leaves 102..128, 27 leaves)

| ord | key | kind | expression | divergence formula (physical components F_i, scale factors h_i) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 102 | `f8be6deb` | `Row` | `General orthogonal (q_1,q_2,q_3)` | `nabla . F = (1/(h_1 h_2 h_3)) (d(h_2 h_3 F_1)/dq_1 + d(h_3 h_1 F_2)/dq_2 + d(h_1 h_2 F_3)/dq_3)` |
| 103 | `a6c09538` | `Row` | `Gradient in orthogonal coordinates` | `nabla phi = sum_i (1/h_i) (d phi/dq_i) e_i` |
| 104 | `a574e5b9` | `Row` | `Laplacian in orthogonal coordinates` | `Delta phi = (1/(h_1 h_2 h_3)) sum_i d/dq_i ((h_1 h_2 h_3/h_i**2) d phi/dq_i)` |
| 105 | `b8bd8bff` | `Row` | `Cartesian (x,y,z)` | `d_x F_x + d_y F_y + d_z F_z` |
| 106 | `c7eae563` | `Row` | `2D Polar (r,theta), h = (1, r)` | `div F = (1/r) d(r F_r)/dr + (1/r) d F_theta/d theta = d F_r/dr + F_r/r + (1/r) d F_theta/d theta` |
| 107 | `cc47fc1a` | `Row` | `2D Polar Laplacian` | `Delta u = u_rr + u_r/r + u_(theta theta)/r**2` |
| 108 | `a84b60f8` | `Row` | `Cylindrical (rho,phi,z)` | `div F = (1/rho) d(rho F_rho)/d rho + (1/rho) d F_phi/d phi + d F_z/dz` |
| 109 | `8c7730ec` | `Row` | `Cylindrical Laplacian` | `Delta u = (1/rho) d/d rho (rho d u/d rho) + (1/rho**2) d**2 u/d phi**2 + d**2 u/dz**2` |
| 110 | `1f21c9e8` | `Row` | `Spherical (r,theta,phi), theta polar` | `div F = (1/r**2) d(r**2 F_r)/dr + (1/(r sin theta)) d(sin theta F_theta)/d theta + (1/(r sin theta)) d F_phi/d phi` |
| 111 | `719930cd` | `Row` | `Spherical Laplacian` | `Delta u = (1/r**2) d/dr (r**2 du/dr) + (1/(r**2 sin theta)) d/d theta (sin theta du/d theta) + (1/(r**2 sin(theta)**2)) d**2 u/d phi**2` |
| 112 | `9230a454` | `Row` | `Parabolic cylindrical (sigma,tau,z), h_sigma = h_tau = h = sqrt(sigma**2 + tau**2), h_z = 1` | `div F = (1/h**2) (d(h F_sigma)/d sigma + d(h F_tau)/d tau) + d F_z/dz` |
| 113 | `55261805` | `Row` | `Parabolic cylindrical Laplacian` | `Delta u = (1/(sigma**2 + tau**2)) (u_(sigma sigma) + u_(tau tau)) + u_zz` |
| 114 | `7b1b9313` | `Row` | `Elliptic cylindrical (mu,nu,z), h = a sqrt(sinh(mu)**2 + sin(nu)**2), h_z = 1` | `div F = (1/h**2) (d(h F_mu)/d mu + d(h F_nu)/d nu) + d F_z/dz` |
| 115 | `229aacba` | `Row` | `Elliptic cylindrical Laplacian` | `Delta u = (1/(a**2 (sinh(mu)**2 + sin(nu)**2))) (u_(mu mu) + u_(nu nu)) + u_zz` |
| 116 | `ad599c01` | `Row` | `Prolate spheroidal (xi,eta,phi), h_xi = h_eta = h = a sqrt(sinh(xi)**2 + sin(eta)**2), h_phi = a sinh xi sin eta` | `div F = (1/(h**2 h_phi)) (d(h h_phi F_xi)/d xi + d(h h_phi F_eta)/d eta + d(h**2 F_phi)/d phi)` |
| 117 | `3bc84e2e` | `Row` | `Oblate spheroidal (xi,eta,phi), h = a sqrt(sinh(xi)**2 + sin(eta)**2), h_phi = a cosh xi cos eta` | `div F = (1/(h**2 h_phi)) (d(h h_phi F_xi)/d xi + d(h h_phi F_eta)/d eta + d(h**2 F_phi)/d phi)` |
| 118 | `a0209998` | `Row` | `Toroidal (sigma,tau,phi), h = a/(cosh tau - cos sigma), h_phi = a sinh tau/(cosh tau - cos sigma)` | `div F = (1/(h**2 h_phi)) (d(h h_phi F_sigma)/d sigma + d(h h_phi F_tau)/d tau + d(h**2 F_phi)/d phi)` |
| 119 | `f40dee8f` | `Row` | `Bipolar cylindrical (sigma,tau,z), h = a/(cosh tau - cos sigma), h_z = 1` | `div F = (1/h**2) (d(h F_sigma)/d sigma + d(h F_tau)/d tau) + d F_z/dz` |
| 120 | `842567f7` | `Row` | `Bispherical (sigma,tau,phi), h = a/(cosh tau - cos sigma), h_phi = a sin sigma/(cosh tau - cos sigma)` | `div F = (1/(h**2 h_phi)) (d(h h_phi F_sigma)/d sigma + d(h h_phi F_tau)/d tau + d(h**2 F_phi)/d phi)` |
| 121 | `27e530c6` | `Row` | `Paraboloidal (sigma,tau,phi), h = sqrt(sigma**2 + tau**2), h_phi = sigma tau` | `div F = (1/(h**2 h_phi)) (d(h h_phi F_sigma)/d sigma + d(h h_phi F_tau)/d tau + d(h**2 F_phi)/d phi)` |
| 122 | `7a4fa8f9` | `Row` | `Conformal planar coordinates (u,v) with h_u = h_v = h = abs(f'(w))` | `div F = (1/h**2) (d(h F_u)/du + d(h F_v)/dv) and Delta u = (1/h**2)(u_uu + u_vv)` |
| 123 | `c3c217be` | `Row` | `Axisymmetric (rho,z) swirl-free field` | `div F = (1/rho) d(rho F_rho)/d rho + d F_z/dz (stream function Psi: F_rho = -(1/rho) d Psi/dz, F_z = (1/rho) d Psi/d rho gives div F = 0)` |
| 124 | `f5366b50` | `Row` | `Spherical axisymmetric (r,theta)` | `div F = (1/r**2) d(r**2 F_r)/dr + (1/(r sin theta)) d(sin theta F_theta)/d theta` |
| 125 | `05ae0954` | `Row` | `Spherical radial-only F = f(r) e_r` | `div F = f' + 2 f/r = (1/r**2) (r**2 f)'` |
| 126 | `e322e93d` | `Row` | `n-sphere radial field in R**n` | `div(f(r) e_r) = f' + (n - 1) f/r = r**(1-n) (r**(n-1) f)'` |
| 127 | `fe0f1968` | `Row` | `Radial Laplacian in R**n` | `Delta u(r) = u'' + ((n - 1)/r) u' = r**(1-n) (r**(n-1) u')'` |
| 128 | `0faebcf8` | `Row` | `Hyperspherical angular divergence` | `div on S**(n-1) of tangential field X: (1/sqrt(g)) d_i (sqrt(g) X**i), with Laplace-Beltrami Delta_S = (1/sqrt g) d_i (sqrt g g**(ij) d_j)` |


#### P03.C04 General Curvilinear and Riemannian Divergence  (leaves 129..146, 18 leaves)

| ord | key | kind | expression | formula |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 129 | `9ae43a73` | `Row` | `Curvilinear coordinates q**i with Jacobian J = abs(det(dx/dq))` | `div F = (1/J) d_i (J F**i) with contravariant components F**i = F . grad q**i` |
| 130 | `f14bd658` | `Row` | `Riemannian manifold (M,g)` | `div_g X = (1/sqrt(abs(det g))) d_i (sqrt(abs(det g)) X**i) = nabla_i X**i` |
| 131 | `ced21c2a` | `Row` | `Christoffel form` | `nabla_i X**i = d_i X**i + Gamma**i_(ik) X**k with Gamma**i_(ik) = d_k ln sqrt(abs(det g))` |
| 132 | `e3ace23b` | `Row` | `Divergence of covector` | `div(alpha) = g**(ij) nabla_i alpha_j` |
| 133 | `4b990e66` | `Row` | `Laplace-Beltrami operator` | `Delta_g u = div_g(grad_g u) = (1/sqrt g) d_i (sqrt g g**(ij) d_j u)` |
| 134 | `a820670d` | `Row` | `Cylindrical metric volume` | `sqrt(g) = rho giving div F = (1/rho) d_i (rho F**i) (contravariant components)` |
| 135 | `cd7d6a6e` | `Row` | `Spherical metric volume` | `sqrt(g) = r**2 sin theta` |
| 136 | `6ae57186` | `Row` | `Divergence of tensor on manifold` | `(div T)**i = nabla_j T**(ij) = d_j T**(ij) + Gamma**i_(jk) T**(kj) + Gamma**j_(jk) T**(ik)` |
| 137 | `eef0fa97` | `Row` | `Divergence of symmetric tensor via sqrt g` | `(div T)**i = (1/sqrt g) d_j (sqrt g T**(ij)) + Gamma**i_(jk) T**(jk) (symmetric T)` |
| 138 | `8db039f8` | `Row` | `Divergence of antisymmetric tensor` | `nabla_j A**(ij) = (1/sqrt g) d_j (sqrt g A**(ij)) (Christoffel terms cancel)` |
| 139 | `c9a38c4c` | `Row` | `Divergence of a density vector` | `for a vector density X with weight 1, div X = d_i X**i without any metric factors` |
| 140 | `0b4e0156` | `Row` | `Divergence theorem on manifold with boundary` | `integral_M div_g X dvol = integral_(dM) g(X, n) d sigma` |
| 141 | `825144af` | `Row` | `Hodge star and divergence` | `div X = *d*(X^flat) with sign: (div X) = -delta(X^flat) where delta is the codifferential` |
| 142 | `4651888a` | `Row` | `Divergence in Minkowski space` | `d_mu J**mu = (1/c) d(c rho)/dt + nabla . J, continuity of 4-current` |
| 143 | `4352045f` | `Row` | `Divergence on a 2-surface` | `div_S X = (1/sqrt g) d_a (sqrt g X**a) for tangent X on surface with metric g_(ab)` |
| 144 | `40350eac` | `Row` | `Surface divergence of normal field` | `div_S n = 2 H = kappa_1 + kappa_2 (sum of principal curvatures, outward normal convention)` |
| 145 | `01307d69` | `Row` | `Tangential divergence on sphere of radius R` | `div_S X = (1/(R sin theta)) (d(sin(theta) X_theta)/d theta + d X_phi/d phi) for physical components` |
| 146 | `2875881d` | `Row` | `Divergence of time-dependent flow map` | `d/dt ln J(t,x) = (div v)(t, phi_t(x)) for Jacobian determinant J of the flow map` |


### Part P04 — DIVERGENCE IDENTITIES AND SECOND-ORDER OPERATORS  (leaves 147..227)


#### P04.C01 Product Rules and First-Order Identities  (leaves 147..177, 31 leaves)

| ord | key | kind | expression | statement (smooth fields, Cartesian) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 147 | `3b68eb97` | `Row` | `Divergence of scalar times vector` | `nabla . (phi F) = phi (nabla . F) + (nabla phi) . F` |
| 148 | `dac87c9c` | `Row` | `Divergence of curl` | `nabla . (nabla x F) = 0 (F in C**2)` |
| 149 | `7be5a8e9` | `Row` | `Divergence of cross product` | `nabla . (F x G) = G . (nabla x F) - F . (nabla x G)` |
| 150 | `0e294277` | `Row` | `Divergence of phi grad psi` | `nabla . (phi nabla psi) = nabla phi . nabla psi + phi Delta psi` |
| 151 | `8ba827a0` | `Row` | `Divergence of antisymmetrised gradient` | `nabla . (phi nabla psi - psi nabla phi) = phi Delta psi - psi Delta phi` |
| 152 | `d9fbde8a` | `Row` | `Divergence of grad cross grad` | `nabla . (nabla phi x nabla psi) = 0` |
| 153 | `17e17934` | `Row` | `Divergence of constant cross F` | `nabla . (a x F) = -a . (nabla x F) (a constant)` |
| 154 | `c168d8d8` | `Row` | `Divergence of F cross constant` | `nabla . (F x a) = a . (nabla x F) (a constant)` |
| 155 | `58cf2ba2` | `Row` | `Divergence of r cross F` | `nabla . (r x F) = -r . (nabla x F)` |
| 156 | `91203cfb` | `Row` | `Divergence of r cross grad phi` | `nabla . (r x nabla phi) = 0 (angular momentum operator is divergence-free)` |
| 157 | `19cd46b4` | `Row` | `Divergence of convective term` | `nabla . ((F . nabla) G) = (F . nabla)(nabla . G) + tr(J_F J_G) = (F . nabla)(nabla . G) + (d_i F_j)(d_j G_i)` |
| 158 | `74c65d5b` | `Row` | `Divergence of self-convection` | `nabla . ((F . nabla) F) = (F . nabla)(nabla . F) + (d_i F_j)(d_j F_i)` |
| 159 | `23d052ce` | `Row` | `Divergence of F times its divergence` | `nabla . (F (nabla . F)) = (nabla . F)**2 + F . nabla (nabla . F)` |
| 160 | `129f792e` | `Row` | `Divergence of (F . nabla) F for solenoidal F` | `nabla . ((F . nabla) F) = d_i F_j d_j F_i = norm(S)_F**2 - (1/2) abs(nabla x F)**2` |
| 161 | `1f1a3201` | `Row` | `Divergence of Lamb vector` | `nabla . (omega x v) = v . (nabla x omega) - omega . omega = v . (nabla x omega) - abs(omega)**2 (omega = curl v)` |
| 162 | `f1ed505d` | `Row` | `Divergence of position times scalar` | `nabla . (phi r) = n phi + r . nabla phi (n = dimension)` |
| 163 | `7fa97603` | `Row` | `Euler's identity for homogeneous functions` | `r . nabla f = k f for f homogeneous of degree k (f(t x) = t**k f(x)), hence nabla . (f r) = (n + k) f` |
| 164 | `5223461c` | `Row` | `Euler's identity for homogeneous vector fields` | `(r . nabla) F = k F for F homogeneous of degree k` |
| 165 | `1cccf0d8` | `Row` | `Divergence of homogeneous radial field` | `nabla . (f(r) r_vec) = n f + r f' (f differentiable, r > 0)` |
| 166 | `d38bcabb` | `Row` | `Divergence of r**p r_vec` | `nabla . (r**p r_vec) = (n + p) r**p` |
| 167 | `1b0c8a88` | `Row` | `Divergence of r**p r_hat` | `nabla . (r**p r_hat) = (n + p - 1) r**(p-1)` |
| 168 | `0743d2c7` | `Row` | `Divergence of r**p a` | `nabla . (r**p a) = p r**(p-2) (a . r_vec) (a constant)` |
| 169 | `d856de7f` | `Row` | `Divergence of a cross r` | `nabla . (a x r) = 0 (a constant)` |
| 170 | `bd94ba3c` | `Row` | `Divergence of g(r) (a x r)` | `nabla . (g(r) (a x r)) = 0 (rotation field times radial function has zero divergence)` |
| 171 | `573e3229` | `Row` | `Divergence of constant matrix field` | `nabla . (A x) = tr(A)` |
| 172 | `dedb1a3c` | `Row` | `Divergence of normalised field` | `nabla . (r/abs(r)) = (n - 1)/r` |
| 173 | `3e4f1b4a` | `Row` | `Divergence of unit vector field n = nabla u/abs(nabla u)` | `nabla . (nabla u/abs(nabla u)) = (n - 1) * (mean curvature of level sets) = (Delta u - n . (nabla**2 u) n)/abs(nabla u)` |
| 174 | `9e345ac1` | `Row` | `Mean curvature operator` | `nabla . (nabla u / sqrt(1 + abs(nabla u)**2)) = sum of principal curvatures of the graph of u (minimal surface equation when set to 0, domain in R**n)` |
| 175 | `be9ce147` | `Row` | `p-Laplacian` | `Delta_p u = nabla . (abs(nabla u)**(p-2) nabla u) (p = 2 gives Delta u, p = 1 gives mean curvature operator)` |
| 176 | `b00a4705` | `Row` | `Divergence of sum` | `nabla . (F + G) = nabla . F + nabla . G` |
| 177 | `0de6417b` | `Row` | `Divergence of J_F**T F` | `nabla . (J_F**T F) = Delta (abs(F)**2/2) since J_F**T F = nabla (abs(F)**2/2) with (J_F)_(ij) = d_j F_i` |


#### P04.C02 Laplacian Identities  (leaves 178..227, 50 leaves)

| ord | key | kind | expression | identity |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 178 | `33559d6f` | `Row` | `Laplacian definition` | `Delta f = nabla . (nabla f) = sum_i d**2 f/d x_i**2` |
| 179 | `36a4e292` | `Row` | `Product rule` | `Delta (f g) = f Delta g + 2 nabla f . nabla g + g Delta f` |
| 180 | `af42b870` | `Row` | `Laplacian of square` | `Delta (f**2) = 2 f Delta f + 2 abs(nabla f)**2` |
| 181 | `857be01f` | `Row` | `Laplacian of composition` | `Delta (phi(u)) = phi'(u) Delta u + phi''(u) abs(nabla u)**2` |
| 182 | `f0e934e7` | `Row` | `Laplacian of log` | `Delta ln u = Delta u/u - abs(nabla u)**2/u**2 (u > 0)` |
| 183 | `16b7da9a` | `Row` | `Laplacian of exponential` | `Delta e**u = e**u (Delta u + abs(nabla u)**2)` |
| 184 | `7e0ec218` | `Row` | `Laplacian of power` | `Delta u**p = p u**(p-1) Delta u + p (p - 1) u**(p-2) abs(nabla u)**2` |
| 185 | `6324b3d5` | `Row` | `Laplacian of radial power` | `Delta r**p = p (p + n - 2) r**(p-2) in R**n` |
| 186 | `9bfc7ca6` | `Row` | `Harmonic radial functions` | `r**(2-n) (n >= 3), ln r (n = 2), r (n = 1, as piecewise linear) are harmonic for r > 0` |
| 187 | `bd64a3f4` | `Row` | `Laplacian of radial function` | `Delta f(r) = f'' + ((n - 1)/r) f' = r**(1-n) (r**(n-1) f')'` |
| 188 | `b7fa85e2` | `Row` | `Laplacian of squared radius` | `Delta r**2 = 2 n` |
| 189 | `ee0eb15e` | `Row` | `Laplacian of linear function` | `Delta (a . x) = 0` |
| 190 | `dda58f05` | `Row` | `Laplacian of quadratic form` | `Delta (x**T A x) = 2 tr(A) for any constant square matrix A` |
| 191 | `94543f2d` | `Row` | `Laplacian of x . F` | `Delta (x . F) = x . Delta F + 2 nabla . F` |
| 192 | `a06e7b5b` | `Row` | `Bochner formula flat` | `(1/2) Delta abs(nabla u)**2 = norm(nabla**2 u)_F**2 + nabla u . nabla (Delta u)` |
| 193 | `aac8d964` | `Row` | `Bochner formula for vector field` | `(1/2) Delta abs(F)**2 = norm(nabla F)_F**2 + F . Delta F` |
| 194 | `761d7fba` | `Row` | `Bochner formula Riemannian` | `(1/2) Delta_g abs(nabla u)**2 = abs(nabla**2 u)**2 + <nabla u, nabla Delta u> + Ric(nabla u, nabla u)` |
| 195 | `a8a3bff4` | `Row` | `Bochner formula for 1-form harmonic` | `on a compact manifold with Ric >= 0, harmonic 1-forms are parallel (Bochner theorem)` |
| 196 | `ed06b39e` | `Row` | `Vector Laplacian componentwise` | `Delta F = (Delta F_x, Delta F_y, Delta F_z) in Cartesian coordinates` |
| 197 | `93431579` | `Row` | `Vector Laplacian general` | `Delta F = nabla (nabla . F) - nabla x (nabla x F)` |
| 198 | `43d6e8e2` | `Row` | `Divergence of vector Laplacian` | `nabla . (Delta F) = Delta (nabla . F)` |
| 199 | `caf53036` | `Row` | `Curl of vector Laplacian` | `nabla x (Delta F) = Delta (nabla x F)` |
| 200 | `626956ab` | `Row` | `Biharmonic operator` | `Delta**2 u = Delta (Delta u) = nabla . (nabla (Delta u))` |
| 201 | `691c0012` | `Row` | `Laplacian of div` | `Delta (div F) = div (Delta F)` |
| 202 | `9d8686bf` | `Row` | `Laplacian in cylindrical for vector (radial)` | `(Delta F)_rho = Delta F_rho - F_rho/rho**2 - (2/rho**2) d F_phi/d phi` |
| 203 | `9a574d8f` | `Row` | `Laplacian in cylindrical for vector (azimuthal)` | `(Delta F)_phi = Delta F_phi - F_phi/rho**2 + (2/rho**2) d F_rho/d phi` |
| 204 | `c3f59228` | `Row` | `Laplacian of vector in spherical (radial)` | `(Delta F)_r = Delta F_r - 2 F_r/r**2 - (2/(r**2 sin theta)) (d(sin theta F_theta)/d theta + d F_phi/d phi)` |
| 205 | `5f77f2b0` | `Row` | `Divergence of gradient of harmonic function` | `nabla . (nabla u) = 0 if Delta u = 0` |
| 206 | `5b539843` | `Row` | `Maximum principle` | `if Delta u >= 0 in bounded connected U then max over closure of U is attained on the boundary (subharmonic functions)` |
| 207 | `2d989f90` | `Row` | `Mean value property` | `Delta u = 0 in B_r(x) implies u(x) = (1/vol(B_r)) integral_(B_r(x)) u dV = (1/area(S_r)) oint_(S_r(x)) u dS` |
| 208 | `337a225a` | `Row` | `Mean value expansion` | `(1/area(S_r)) oint_(S_r(x)) u dS = u(x) + (r**2/(2 n)) Delta u(x) + O(r**4)` |
| 209 | `93ceaf70` | `Row` | `Laplacian as limit of averages` | `Delta u(x) = lim_(r->0) (2 n/r**2) ((1/area(S_r)) oint_(S_r(x)) u dS - u(x))` |
| 210 | `99a1a657` | `Row` | `Laplacian eigenfunctions on interval` | `Delta u = -k**2 u with u = sin(k x), cos(k x); Dirichlet [0,L]: k = m pi/L, m = 1, 2, ...` |
| 211 | `e4fbe486` | `Row` | `Laplacian eigenvalues on torus` | `on R**n/(2 pi Z)**n eigenfunctions e**(i k . x) with eigenvalue -abs(k)**2, k in Z**n` |
| 212 | `d57a8282` | `Row` | `Laplacian eigenvalues on unit disc` | `Dirichlet: lambda = -j_(m,s)**2 with eigenfunctions J_m(j_(m,s) r) e**(i m theta), j_(m,s) the s-th zero of J_m` |
| 213 | `7ce8666c` | `Row` | `Laplacian eigenvalues on sphere` | `Delta_S Y_(lm) = -l (l + 1) Y_(lm) on the unit 2-sphere, multiplicity 2 l + 1` |
| 214 | `761e28f4` | `Row` | `Weyl law` | `N(lambda) ~ (omega_n vol(U)/(2 pi)**n) lambda**(n/2) for Dirichlet Laplacian eigenvalues counting function as lambda -> inf, omega_n volume of unit n-ball` |
| 215 | `b6177287` | `Row` | `Fourier symbol of Laplacian` | `Delta -> -abs(k)**2, nabla . -> i k . , nabla -> i k` |
| 216 | `21aab80a` | `Row` | `Helmholtz operator` | `(Delta + k**2) u = 0 with fundamental solution e**(i k r)/(4 pi r) (outgoing, 3D, e**(-i w t) convention)` |
| 217 | `f1c824d6` | `Row` | `Modified Helmholtz / Yukawa` | `(Delta - m**2) G = delta gives G = -e**(-m r)/(4 pi r) in 3D` |
| 218 | `4a409aeb` | `Row` | `Poisson problem` | `-Delta u = f in U, u = 0 on boundary has unique solution u = integral G(x,y) f(y) dy with Green's function G` |
| 219 | `d389cc43` | `Row` | `Divergence form elliptic operator` | `L u = -nabla . (A(x) nabla u) with A symmetric positive definite (conductivity, diffusion tensor)` |
| 220 | `b0ce75f6` | `Row` | `Divergence form with lower order` | `L u = -nabla . (A nabla u) + b . nabla u + c u` |
| 221 | `26c57ca3` | `Row` | `Non-divergence form` | `L u = -a_(ij) d_i d_j u + b_i d_i u + c u, relation: -nabla . (A nabla u) = -a_(ij) d_ij u - (d_j a_(ij)) d_i u` |
| 222 | `a07fcec1` | `Row` | `Heat equation` | `d u/dt = nabla . (kappa nabla u) = kappa Delta u for constant kappa` |
| 223 | `18731682` | `Row` | `Wave equation` | `d**2 u/dt**2 = c**2 Delta u = c**2 nabla . (nabla u)` |
| 224 | `1551a81a` | `Row` | `Schrodinger Laplacian` | `i hbar d psi/dt = -(hbar**2/(2 m)) Delta psi + V psi` |
| 225 | `b018c299` | `Row` | `Vector Laplacian split` | `Delta F = nabla (nabla . F) - nabla x nabla x F separates the longitudinal and transverse parts of Delta F` |
| 226 | `2fdfa2c1` | `Row` | `Green's function in R**n` | `Phi(x) = -1/((n - 2) omega_(n-1) abs(x)**(n-2)) (n >= 3) and Phi(x) = (1/(2 pi)) ln abs(x) (n = 2) satisfy Delta Phi = delta` |
| 227 | `227b8b9b` | `Row` | `Surface area of unit sphere` | `omega_(n-1) = 2 pi**(n/2)/Gamma(n/2) (area of S**(n-1), omega_1 = 2 pi, omega_2 = 4 pi)` |


### Part P05 — DISTRIBUTIONAL DIVERGENCE, SOBOLEV SPACES AND THEOREMS  (leaves 228..309)


#### P05.C01 Distributional and Weak Divergence  (leaves 228..261, 34 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 228 | `0cd3d275` | `Rule` | `Distributional Divergence Definition` | `<div F, phi> = -<F, nabla phi> for F in L**1_loc(R**n; R**n) and test functions phi in C_c**infty` |
| 229 | `918ad430` | `Rule` | `Coulomb Distribution Identity` | `div (r_vec/r**3) = 4 pi delta**3(r) in R**3 (equivalently Delta (1/r) = -4 pi delta**3(r))` |
| 230 | `3c92f0d1` | `Rule` | `Newtonian Kernel nD` | `div (r_vec/r**n) = omega_(n-1) delta**n(r) in R**n with omega_(n-1) = 2 pi**(n/2)/Gamma(n/2) the area of the unit sphere S**(n-1)` |
| 231 | `fdce249c` | `Rule` | `Logarithmic Source in 2D` | `div (r_vec/r**2) = 2 pi delta**2(r) in R**2 (Delta ln r = 2 pi delta)` |
| 232 | `aaa5de83` | `Rule` | `Fundamental Solution of Laplacian` | `Delta Phi = delta with Phi = -1/(4 pi r) in 3D and Phi = (1/(2 pi)) ln r in 2D` |
| 233 | `5b5dfed8` | `Rule` | `1D Fundamental Solution` | `d**2/dx**2 (abs(x)/2) = delta(x), div in 1D of H(x) is delta(x)` |
| 234 | `56ac5b86` | `Rule` | `Divergence of Heaviside Field` | `div (H(x_1) e_1) = delta(x_1) in R**n` |
| 235 | `0765bdbd` | `Rule` | `Divergence of Vector with Jump` | `for F = F_+ on side n.x > c and F_- on the other side, div F = {div F} + [F . n] delta(n . x - c) with jump [F . n] = (F_+ - F_-) . n` |
| 236 | `50112a8d` | `Rule` | `Surface Delta Convention` | `delta_S defined by <delta_S, phi> = integral_S phi dS, and div(F H(g)) = H(g) div F + (F . nabla g) delta(g)` |
| 237 | `c49ee06b` | `Rule` | `Dipole Layer Divergence` | `div (p delta(r - r_0)) = -(p . nabla) delta(r - r_0) (gives the electric dipole charge density rho = -p . nabla delta)` |
| 238 | `b8cf6143` | `Rule` | `Point Source Flow 3D` | `v = (Q/(4 pi)) r_vec/r**3 has div v = Q delta**3(r) (volume source of strength Q per unit time)` |
| 239 | `9accf372` | `Rule` | `Point Source Flow 2D` | `v = (Q/(2 pi)) r_vec/r**2 has div v = Q delta**2(r) (source of strength Q per unit length)` |
| 240 | `b586bfb5` | `Rule` | `Line Source 3D` | `v = (q/(2 pi rho)) e_rho (line source along z) has div v = q delta**2(rho)` |
| 241 | `b3edae71` | `Rule` | `Dipole Source Flow` | `velocity v = nabla phi with phi = -(p . nabla)(1/(4 pi r)) (a source-sink dipole of moment p) satisfies div v = Delta phi = (p . nabla) delta**3(r) in D' (and div v = 0 for r > 0)` |
| 242 | `30733940` | `Rule` | `Dipole Charge Density` | `an ideal electric dipole p at the origin has charge density rho = -p . nabla delta**3(r), so div E = rho/eps_0 distributionally` |
| 243 | `e70b574e` | `Rule` | `Weak Divergence Definition` | `G in L**2 is the weak divergence of F in L**2 if integral(G phi dV) = -integral(F . nabla phi dV) for all phi in C_c**infty` |
| 244 | `032c01d7` | `Rule` | `H(div) Space` | `H(div; U) = {F in L**2(U; R**n): div F in L**2(U)} with graph norm norm(F)**2 + norm(div F)**2` |
| 245 | `8af154f0` | `Rule` | `Normal Trace Theorem: the map F` | `F . n\|_(dU) extends from C**infty(closure U) to a bounded surjection H(div; U) -> H**(-1/2)(dU) for Lipschitz U` |
| 246 | `93f5eb6f` | `Rule` | `Green Formula in H(div)` | `integral_U (div F) q dV + integral_U F . nabla q dV = <F . n, q>_(dU) for F in H(div; U), q in H**1(U)` |
| 247 | `9c54dda8` | `Rule` | `Normal Continuity` | `piecewise smooth F is in H(div) iff the normal component F . n is continuous across interfaces (tangential component may jump)` |
| 248 | `ab562391` | `Rule` | `H0(div)` | `closure of C_c**infty in H(div), equal to {F in H(div): F . n = 0 on dU}` |
| 249 | `15c59ca5` | `Rule` | `Divergence is Onto L2: for bounded Lipschitz U, div: H(div; U)` | `L**2(U) is surjective, and onto L**2_0(U) (zero mean) from H**1_0(U; R**n) (Bogovskii operator)` |
| 250 | `698dc43a` | `Rule` | `Bogovskii Operator` | `for f in L**2_0(U) there exists v in H**1_0(U; R**n) with div v = f and norm(v)_(H**1) <= C norm(f)_(L**2) (C depends on U)` |
| 251 | `f93ea719` | `Rule` | `Inf-Sup (LBB) Condition` | `inf_(q in L**2_0) sup_(v in H**1_0) integral(q div v dV)/(norm(q)_(L**2) norm(v)_(H**1)) >= beta > 0 on bounded Lipschitz domains (Necas, Bogovskii)` |
| 252 | `75999848` | `Rule` | `Sobolev Space of Divergence-Free Fields` | `H_div = closure of {v in C_c**infty: div v = 0} in L**2, equal to {v in L**2: div v = 0, v . n = 0}` |
| 253 | `b0251717` | `Rule` | `Helmholtz-Weyl Decomposition` | `L**2(U; R**n) = H_div (+) {nabla p: p in H**1(U)} (Leray, orthogonal)` |
| 254 | `1900b55c` | `Rule` | `Leray Projector: P: L**2` | `H_div defined by P F = F - nabla p where Delta p = div F in U with d p/d n = F . n on dU` |
| 255 | `cce432f2` | `Rule` | `Divergence-Free Extension by Zero` | `if div F = 0 in U then the extension of F by zero is divergence-free in R**n (in D') iff F . n = 0 on the boundary` |
| 256 | `86919203` | `Rule` | `Distribution Derivative Commutes` | `curl and div commute with convolution: div(F * rho) = (div F) * rho for mollifiers rho` |
| 257 | `12365e61` | `Rule` | `Div-Curl Regularity` | `on a smooth bounded domain, F in L**p with div F in L**p, curl F in L**p and F . n = 0 (or n x F = 0) satisfies F in W**(1,p) for 1 < p < inf` |
| 258 | `57f853d8` | `Rule` | `Div-Curl Lemma (Compensated Compactness): if F_k` | `F weakly in L**2, G_k -> G weakly in L**2, with div F_k and curl G_k bounded in L**2 (or compact in H**(-1)) then F_k . G_k -> F . G in the sense of distributions (Murat-Tartar)` |
| 259 | `ed80fc80` | `Rule` | `Weak Continuity of Determinant: det(nabla u_k)` | `det(nabla u) in D' for u_k -> u weakly in W**(1,p), p > n, from the divergence structure of det` |
| 260 | `90c6cbbf` | `Rule` | `Div-Curl Estimate` | `norm(F)_(H**1) <= C (norm(div F)_(L**2) + norm(curl F)_(L**2) + norm(F . n)_(H**(1/2)(dU)) + norm(F)_(L**2)) for F in H**1(U) on a smooth bounded domain` |
| 261 | `3bf38790` | `Rule` | `Gaffney Inequality` | `norm(nabla F)_(L**2)**2 <= C (norm(div F)**2 + norm(curl F)**2 + norm(F)**2) for F . n = 0 or n x F = 0 on boundary` |


#### P05.C02 Divergence Theorem and Integral Identities  (leaves 262..309, 48 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 262 | `d97776f8` | `Rule` | `Gauss-Ostrogradsky Divergence Theorem Statement` | `for a bounded domain V in R**n with piecewise C**1 boundary and outward unit normal n, and F in C**1(closure V; R**n), integral_V div F dV = oint_(dV) F . n dS` |
| 263 | `4ae3b3c5` | `Rule` | `Divergence Theorem Lipschitz Domain` | `holds for F in W**(1,1)(V; R**n) with trace on Lipschitz boundary` |
| 264 | `8934a3eb` | `Rule` | `Divergence Theorem Unbounded Domain` | `integral_(R**n) div F dV = 0 if abs(F) = o(r**(1-n)) at infinity (F in C**1)` |
| 265 | `e0ea936e` | `Rule` | `Divergence Theorem with Point Singularities: if F is C**1 except at points x_k in V then integral over V minus small balls of div F dV = oint_(dV) F . n dS - sum_k oint_(S_eps(x_k)) F . n dS (spheres S_eps(x_k) oriented with outward normal from x_k), with the limit eps` | `0 taken` |
| 266 | `9b022744` | `Rule` | `Divergence Theorem in 2D` | `iint_D div F dA = oint_(dD) F . n ds with n the outward normal (equivalent to Green's theorem for the 90-degree rotated field)` |
| 267 | `63888a2f` | `Rule` | `Gradient Theorem Volume Form` | `integral_V nabla phi dV = oint_(dV) phi n dS` |
| 268 | `fb68070d` | `Rule` | `Curl Theorem Volume Form` | `integral_V nabla x F dV = oint_(dV) n x F dS` |
| 269 | `6749489e` | `Rule` | `Integration by Parts Scalar-Vector` | `integral_V phi div F dV = oint_(dV) phi F . n dS - integral_V F . nabla phi dV` |
| 270 | `b00f332a` | `Rule` | `Tensor Divergence Theorem` | `integral_V div T dV = oint_(dV) T n dS (row convention (div T)_i = d_j T_(ij))` |
| 271 | `e3fdbfd6` | `Rule` | `Divergence Theorem for Dyad` | `integral_V (a (nabla . b) + (b . nabla) a) dV = oint_(dV) a (b . n) dS` |
| 272 | `135cd9ce` | `Rule` | `Green's First Identity` | `integral_V (phi Delta psi + nabla phi . nabla psi) dV = oint_(dV) phi (d psi/d n) dS` |
| 273 | `14b658d8` | `Rule` | `Green's Second Identity` | `integral_V (phi Delta psi - psi Delta phi) dV = oint_(dV) (phi d psi/d n - psi d phi/d n) dS` |
| 274 | `7d5f01a1` | `Rule` | `Green's Third Identity` | `for u in C**2(closure V) and x in V, u(x) = integral_V Phi(x - y) Delta u(y) dV_y + oint_(dV) (u d Phi/d n_y - Phi d u/d n_y) dS_y with Phi the fundamental solution of Delta` |
| 275 | `3581b85a` | `Rule` | `Green's Representation Formula (Poisson Problem)` | `u(x) = integral_V G(x,y) (-Delta u)(y) dV_y - oint_(dV) u (d G/d n_y) dS_y for Dirichlet Green's function G (G = 0 on boundary, -Delta G = delta)` |
| 276 | `2ae8df6d` | `Rule` | `Gauss Law for Gravity` | `oint_(dV) g . n dS = -4 pi G M_(enc) for g = -nabla Phi with Delta Phi = 4 pi G rho` |
| 277 | `10c9f0bd` | `Rule` | `Newton Shell Theorem from Gauss` | `for spherical symmetry g(r) = -G M(r)/r**2 and zero field inside a thin uniform shell` |
| 278 | `2010a251` | `Rule` | `Gauss Law Electrostatics` | `oint_(dV) E . n dS = Q_(enc)/eps_0` |
| 279 | `27c167c3` | `Rule` | `Mean Value Theorem from Divergence Theorem` | `for harmonic u, d/dr ((1/area(S_r)) oint_(S_r) u dS) = (1/area(S_r)) oint_(S_r) d u/d n dS = (1/area(S_r)) integral_(B_r) Delta u dV = 0` |
| 280 | `07c6fe60` | `Rule` | `Neumann Compatibility Condition` | `Delta u = f in V with d u/d n = g on dV is solvable only if integral_V f dV = oint_(dV) g dS (Fredholm alternative, solution unique up to a constant)` |
| 281 | `ee1db207` | `Rule` | `Fredholm Alternative for Poisson Neumann` | `kernel of the Neumann Laplacian is the constants, so solvability requires f orthogonal to constants in the compatible sense above` |
| 282 | `040f243a` | `Rule` | `Dirichlet Uniqueness from Green's First Identity` | `Delta u = 0, u = 0 on dV gives integral(abs(nabla u)**2) = 0 so u = 0` |
| 283 | `1e1f5cf0` | `Rule` | `Robin Condition Energy` | `-Delta u = f, d u/d n + alpha u = 0 (alpha > 0) gives integral abs(nabla u)**2 + alpha oint u**2 = integral f u` |
| 284 | `f41b055e` | `Rule` | `Energy Identity for Heat Equation` | `d/dt (1/2) integral u**2 dV = -kappa integral abs(nabla u)**2 dV + oint kappa u d u/d n dS` |
| 285 | `a8f0f096` | `Rule` | `Maximum Principle from Green` | `if Delta u = 0 and u in C**2, Hopf lemma at boundary maximum gives d u/d n > 0 unless u is constant` |
| 286 | `994a26aa` | `Rule` | `Reynolds Transport Theorem` | `d/dt integral_(V(t)) f dV = integral_(V(t)) (d f/dt + nabla . (f v)) dV = integral_(V(t)) d f/dt dV + oint_(dV(t)) f v . n dS for V(t) moving with velocity v` |
| 287 | `3859c6ac` | `Rule` | `Reynolds Transport (Material Form)` | `d/dt integral_(V(t)) rho phi dV = integral_(V(t)) rho D phi/Dt dV when d rho/dt + nabla . (rho v) = 0 (material volume)` |
| 288 | `a882abd1` | `Rule` | `Leibniz Integral Rule 1D` | `d/dt integral_(a(t))^(b(t)) f(x,t) dx = f(b,t) b'(t) - f(a,t) a'(t) + integral_(a(t))^(b(t)) d f/dt dx` |
| 289 | `3a3cd875` | `Rule` | `Leibniz Rule Surface Form` | `d/dt integral_(V(t)) f dV = integral_V d f/dt dV + oint_(dV) f w . n dS with w the boundary velocity` |
| 290 | `bcc8c69b` | `Rule` | `Euler Expansion Formula` | `D J/Dt = J nabla . v for the Jacobian J = det(dx/dX) of the material map (Lagrangian volume ratio)` |
| 291 | `bbb63172` | `Rule` | `Piola Identity` | `nabla_X . (J F**(-T)) = 0 for the deformation gradient F = nabla_X x (cofactor divergence-free)` |
| 292 | `8b46b038` | `Rule` | `Nanson Formula` | `n da = J F**(-T) N dA relating deformed and reference oriented area elements` |
| 293 | `cb9358bf` | `Rule` | `Helmholtz Decomposition Theorem` | `F = nabla phi + nabla x A with phi = -(1/(4 pi)) integral(div F(y)/abs(x - y) dV_y) (+ boundary terms) and A = (1/(4 pi)) integral(curl F(y)/abs(x - y) dV_y) for decaying F` |
| 294 | `aeab1c89` | `Rule` | `Helmholtz Decomposition Scalar Potential` | `Delta phi = div F, with phi = integral Phi(x - y) div F(y) dV_y, Phi = -1/(4 pi r)` |
| 295 | `63eb3b73` | `Rule` | `Hodge Decomposition of 1-Forms` | `alpha = d f + delta beta + h with h harmonic on a compact manifold (div-free part delta beta, curl-free part d f)` |
| 296 | `62c39978` | `Rule` | `Hodge Decomposition Bounded Domain` | `F = nabla p + curl A + h with h in the finite-dimensional space of harmonic fields (div h = 0, curl h = 0, tangential boundary conditions)` |
| 297 | `08b32f86` | `Rule` | `Stokes-Cartan Theorem` | `integral_M d omega = integral_(dM) omega for oriented compact M with boundary and omega a smooth (n-1)-form` |
| 298 | `b3f1ffde` | `Rule` | `Divergence Theorem from Stokes-Cartan` | `apply to omega = i_X vol: d omega = (div X) vol and omega restricted to dM = (X . n) dsigma` |
| 299 | `1b585310` | `Rule` | `Divergence Theorem as FTC` | `n = 1, V = (a,b): integral(a..b) F' dx = F(b) - F(a)` |
| 300 | `c662fece` | `Rule` | `Weighted Divergence Theorem` | `integral_V div(w F) dV = oint_(dV) w F . n dS for a density w, so integral_V w div F dV = oint w F . n dS - integral_V F . nabla w dV` |
| 301 | `1d86e4a1` | `Rule` | `Pohozaev Identity` | `for -Delta u = f(u) in bounded star-shaped V with u = 0 on dV and F(s) = integral(0..s) f, n integral_V F(u) dV - ((n - 2)/2) integral_V u f(u) dV = (1/2) oint_(dV) (x . n) (d u/d n)**2 dS` |
| 302 | `b79751ea` | `Rule` | `Rellich Identity` | `for u in H**2 with u = 0 on dV, integral_V Delta u (x . nabla u) dV = ((n - 2)/2) integral_V abs(nabla u)**2 dV + (1/2) oint_(dV) (x . n) (d u/d n)**2 dS` |
| 303 | `bcd3f6fa` | `Rule` | `Rellich Identity with Constant Field` | `for harmonic u in V, oint_(dV) ((h . nabla u)(d u/d n) - (1/2)(h . n) abs(nabla u)**2) dS = 0 for every constant vector h (since div((h . nabla u) nabla u - (1/2) abs(nabla u)**2 h) = (h . nabla u) Delta u)` |
| 304 | `b20f8806` | `Rule` | `Noether Current Conservation` | `a continuous symmetry of the action gives a current j**mu with d_mu j**mu = 0 on shell, hence dQ/dt = 0 for Q = integral(j**0 d**3 x) with vanishing flux at infinity` |
| 305 | `2de31067` | `Rule` | `Energy-Momentum Conservation` | `d_mu T**(mu nu) = 0 on shell for translation-invariant field theories (divergence-free stress-energy tensor)` |
| 306 | `dadc3fd9` | `Rule` | `Local Charge Conservation` | `d rho/dt + nabla . J = 0 follows from Maxwell equations since nabla . (nabla x H) = 0` |
| 307 | `7c7607e7` | `Rule` | `Conservation Laws General` | `any equation d u/dt + nabla . F(u) = 0 has d/dt integral_V u dV = -oint F . n dS (conserved quantity when flux vanishes)` |
| 308 | `21ada3f5` | `Rule` | `Level Set Flux Derivative` | `by the coarea formula d/dc integral_(g < c) h dV = integral_(g = c) h/abs(nabla g) dS for smooth g with nabla g != 0 on the level set` |
| 309 | `d2d7349c` | `Rule` | `Coarea Formula` | `integral_(R**n) f abs(nabla g) dV = integral_R (integral_(g = c) f dS) dc (smooth g, f integrable)` |


### Part P06 — LARGE TABLE OF DIVERGENCES OF STANDARD FIELDS  (leaves 310..440)


#### P06.C01 Divergences of Polynomial, Linear and Elementary Fields  (leaves 310..370, 61 leaves)

| ord | key | kind | expression | divergence |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 310 | `be9db50c` | `Row` | `F = (x, y, z)` | `3` |
| 311 | `0a414a49` | `Row` | `F = (x, y) in R**2` | `2` |
| 312 | `e5804eaf` | `Row` | `F = (x, 0, 0)` | `1` |
| 313 | `25ae2992` | `Row` | `F = (y, 0, 0)` | `0` |
| 314 | `c39dfced` | `Row` | `F = (x, -y, 0)` | `0 (hyperbolic stagnation flow)` |
| 315 | `0b55dbff` | `Row` | `F = (x, y, -2 z)` | `0 (axisymmetric stagnation flow)` |
| 316 | `747a71d7` | `Row` | `F = (a x, a y, a z)` | `3 a` |
| 317 | `d04c5166` | `Row` | `F = (x**2, y**2, z**2)` | `2 (x + y + z)` |
| 318 | `4e1a7dc7` | `Row` | `F = (x y, y z, z x)` | `x + y + z` |
| 319 | `93e0d731` | `Row` | `F = (y z, z x, x y)` | `0` |
| 320 | `9efa43b1` | `Row` | `F = (x**2 y, y**2 z, z**2 x)` | `2 x y + 2 y z + 2 z x` |
| 321 | `62d80a5d` | `Row` | `F = (x**3, y**3, z**3)` | `3 (x**2 + y**2 + z**2)` |
| 322 | `a228b794` | `Row` | `F = (y**2, z**2, x**2)` | `0` |
| 323 | `09c14ad4` | `Row` | `F = (sin x, sin y, sin z)` | `cos x + cos y + cos z` |
| 324 | `0bb5930b` | `Row` | `F = (e**x, e**y, e**z)` | `e**x + e**y + e**z` |
| 325 | `781b9ab1` | `Row` | `F = (sin y, cos z, sin x)` | `0` |
| 326 | `d85da294` | `Row` | `F = (x e**y, y e**z, z e**x)` | `e**y + e**z + e**x` |
| 327 | `42d20dcd` | `Row` | `F = (cos x cos y, sin x sin y, 0)` | `-sin x cos y + sin x cos y = 0` |
| 328 | `e894f6ca` | `Row` | `F = (x, y, z)/(1 + r**2)` | `(3 + r**2)/(1 + r**2)**2` |
| 329 | `7141b587` | `Row` | `F = (x, y, z) e**(-r**2)` | `(3 - 2 r**2) e**(-r**2)` |
| 330 | `816a25ec` | `Row` | `F = (x, y, z) e**(-r**2/2) in R**3` | `(3 - r**2) e**(-r**2/2)` |
| 331 | `74ecdce9` | `Row` | `F = x/abs(x) in R**n` | `(n - 1)/r (unit radial field)` |
| 332 | `770af263` | `Row` | `F = (x, y, z) abs(r)**p` | `(3 + p) r**p` |
| 333 | `fef344e6` | `Row` | `F = (x, y, z)/r**3` | `0 for r > 0, 4 pi delta**3(r) in D'` |
| 334 | `82435ee0` | `Row` | `F = (x, y)/r**2 in R**2` | `0 for r > 0, 2 pi delta**2(r) in D'` |
| 335 | `13f03b3d` | `Row` | `F = (x, y, z)/r in R**3` | `2/r` |
| 336 | `fff34679` | `Row` | `F = (x, y, z)/r**2` | `1/r**2` |
| 337 | `b44126d5` | `Row` | `F = f(r) r_hat in R**3` | `f' + 2 f/r` |
| 338 | `5f1a6045` | `Row` | `F = r_hat/r**2` | `0 (r > 0)` |
| 339 | `3d5e4c85` | `Row` | `F = r_hat/r` | `1/r**2` |
| 340 | `d5100b26` | `Row` | `F = r_hat r**p in R**3` | `(p + 2) r**(p-1)` |
| 341 | `668b0a33` | `Row` | `F = A x with constant matrix A` | `tr(A)` |
| 342 | `f212e42a` | `Row` | `F = A x with A skew` | `0` |
| 343 | `8b706075` | `Row` | `F = A x with A symmetric trace-free` | `0` |
| 344 | `72046005` | `Row` | `F = omega x r` | `0 (rigid rotation is incompressible)` |
| 345 | `0138eb23` | `Row` | `F = grad u` | `Delta u` |
| 346 | `9c3ca194` | `Row` | `F = grad u with u = x**2 + y**2 + z**2` | `6` |
| 347 | `9db2343a` | `Row` | `F = grad (x y z)` | `0 (Delta of x y z is 0)` |
| 348 | `43579628` | `Row` | `F = grad (r**2/2)` | `n` |
| 349 | `1ad8ad2b` | `Row` | `F = grad(e**x sin y)` | `0 (harmonic u = e**x sin y)` |
| 350 | `35edd7e0` | `Row` | `F = grad (ln r) in R**2` | `0 for r > 0, 2 pi delta**2` |
| 351 | `f99b3c51` | `Row` | `F = grad (1/r) in R**3` | `0 for r > 0, -4 pi delta**3` |
| 352 | `c3a90355` | `Row` | `F = curl A` | `0` |
| 353 | `45a78cc3` | `Row` | `F = grad phi x grad psi` | `0` |
| 354 | `4573bd9d` | `Row` | `F = a x r` | `0` |
| 355 | `bc80a859` | `Row` | `F = (-y, x, 0)/(x**2 + y**2)` | `0 for (x,y) != 0 (vortex field is solenoidal)` |
| 356 | `8ad6ebc4` | `Row` | `F = (-y, x, 0) f(x**2 + y**2)` | `0 for any C**1 f (swirl fields)` |
| 357 | `df6e2984` | `Row` | `F = f(rho) e_phi in cylindrical` | `0` |
| 358 | `0515f818` | `Row` | `F = f(rho) e_rho in cylindrical` | `f' + f/rho` |
| 359 | `06d02f27` | `Row` | `F = f(z) e_z` | `f'(z)` |
| 360 | `d4f0b2c0` | `Row` | `F = f(rho, z) e_z` | `d f/dz` |
| 361 | `5b297e68` | `Row` | `F = f(r, theta) e_phi in spherical` | `0` |
| 362 | `2ac721b5` | `Row` | `F = f(r) e_theta in spherical` | `(cot theta/r) f(r)` |
| 363 | `81da5a32` | `Row` | `F = f(r) e_phi` | `0` |
| 364 | `5e39989a` | `Row` | `F = (g(theta)/r**2) e_r in spherical (axisymmetric)` | `0 for r > 0 (the radial term (1/r**2) d(g)/dr vanishes)` |
| 365 | `5e2783a3` | `Row` | `F = (u(y), 0, 0) shear` | `0` |
| 366 | `afacd757` | `Row` | `F = (U, V, W) constant` | `0` |
| 367 | `e2ebde76` | `Row` | `F = (y, -x)/r (unit swirl)` | `0` |
| 368 | `ba26dc5d` | `Row` | `F = (x z, y z, -z**2)` | `0` |
| 369 | `3c54778b` | `Row` | `F = (x z, y z, -(x**2 + y**2)/2)` | `2 z` |
| 370 | `1afbcc1a` | `Row` | `F = (x, y, 0) in R**3` | `2` |


#### P06.C02 Divergences of Fluid, Vortex and Source Fields  (leaves 371..408, 38 leaves)

| ord | key | kind | expression | divergence |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 371 | `c1236fc6` | `Row` | `Uniform flow (U, V, W)` | `0` |
| 372 | `e93a81c0` | `Row` | `Couette flow (U y/h, 0, 0)` | `0` |
| 373 | `f61f61cd` | `Row` | `Plane Poiseuille flow (G (h**2 - y**2)/(2 mu), 0, 0)` | `0` |
| 374 | `b3184b62` | `Row` | `Pipe Poiseuille flow (0, 0, w_0 (1 - rho**2/R**2))` | `0` |
| 375 | `281d6484` | `Row` | `Solid-body rotation (-Omega y, Omega x, 0)` | `0` |
| 376 | `f2914162` | `Row` | `Free vortex (Gamma/(2 pi rho)) e_phi` | `0 for rho > 0` |
| 377 | `9fa75d54` | `Row` | `Rankine vortex (purely azimuthal)` | `0` |
| 378 | `f6daa97e` | `Row` | `Lamb-Oseen vortex` | `0` |
| 379 | `8f31a562` | `Row` | `Burgers vortex velocity (-a x/2, -a y/2, a z) plus swirl` | `0 (radial part gives -a, axial part +a)` |
| 380 | `9c05b84a` | `Row` | `Stagnation flow (a x, -a y)` | `0` |
| 381 | `7c5d8fa7` | `Row` | `Plane stagnation point flow (a x, a y)` | `2 a (source-like expansion, not incompressible)` |
| 382 | `fc517f70` | `Row` | `Axisymmetric stagnation (a x, a y, -2 a z)` | `0` |
| 383 | `aee64e0c` | `Row` | `Taylor-Green 2D (sin x cos y, -cos x sin y)` | `0` |
| 384 | `39c1f671` | `Row` | `Taylor-Green 3D (sin x cos y cos z, -cos x sin y cos z, 0)` | `0` |
| 385 | `8275cd3e` | `Row` | `Kolmogorov flow (sin(k y), 0, 0)` | `0` |
| 386 | `99684932` | `Row` | `ABC flow (A sin z + C cos y, B sin x + A cos z, C sin y + B cos x)` | `0` |
| 387 | `ab5b4a5c` | `Row` | `Ekman spiral (u(z), v(z), 0)` | `0` |
| 388 | `ee1168ab` | `Row` | `Hill's vortex interior velocity` | `0 (stream-function velocity field)` |
| 389 | `60e00936` | `Row` | `Stokes stream function velocity v_rho = -(1/rho) d Psi/dz, v_z = (1/rho) d Psi/d rho` | `0 identically` |
| 390 | `2c5d96ba` | `Row` | `Planar field (d psi/dy, -d psi/dx)` | `0` |
| 391 | `783f6c54` | `Row` | `Point source flow in 3D (Q/(4 pi)) r_hat/r**2` | `0 for r > 0, Q delta**3(r)` |
| 392 | `e4a001b1` | `Row` | `Point source flow in 2D (Q/(2 pi)) r_hat/r` | `0 for r > 0, Q delta**2(r)` |
| 393 | `665c20df` | `Row` | `Line source (q/(2 pi rho)) e_rho` | `0 for rho > 0, q delta**2(rho)` |
| 394 | `77ed15e9` | `Row` | `Point sink (-Q/(4 pi)) r_hat/r**2` | `-Q delta**3(r)` |
| 395 | `72a8cdd7` | `Row` | `Source-sink doublet potential flow (nabla of p . r/(4 pi r**3) type)` | `0 for r > 0 (gradient of a harmonic function)` |
| 396 | `7a636da9` | `Row` | `Uniform flow plus source (Rankine half-body)` | `U e_x + (Q/(4 pi)) r_hat/r**2: div = Q delta**3(r)` |
| 397 | `50e67a0d` | `Row` | `Flow past sphere (potential)` | `div v = 0 for r > a (grad of harmonic potential)` |
| 398 | `7b9d49b5` | `Row` | `Potential vortex pair` | `0 away from vortices` |
| 399 | `db99d3c3` | `Row` | `Radial expansion (Hubble flow) H r_vec` | `3 H` |
| 400 | `33409cdb` | `Row` | `Cosmological expansion in R**n` | `H r_vec has divergence n H` |
| 401 | `df89713b` | `Row` | `Shear plus axial strain (a y, 0, b z)` | `b (not incompressible unless b = 0)` |
| 402 | `05123c75` | `Row` | `Swirl field (-y, x)/(1 + r**2)` | `0` |
| 403 | `4aae8e35` | `Row` | `Gaussian blob velocity grad e**(-r**2)` | `Delta e**(-r**2) = (4 r**2 - 2 n) e**(-r**2) in R**n` |
| 404 | `25f2ae08` | `Row` | `Heat flux q = -k grad T with T the 3D heat kernel (4 pi kappa t)**(-3/2) e**(-r**2/(4 kappa t))` | `div q = -k Delta T = -(k/kappa) d T/dt (kappa = k/(rho c))` |
| 405 | `3e3ed90b` | `Row` | `Heat kernel flux q = -k grad G_t with G_t the heat kernel of d u/dt = kappa Delta u` | `div q = -k Delta G_t = -(k/kappa) d G_t/dt` |
| 406 | `75397129` | `Row` | `Darcy flow v = -(K/mu) nabla p, p = -(Q mu/(2 pi K h)) ln r` | `0 for r > 0 (radial well flow), Q/h delta**2 at the well` |
| 407 | `037c9682` | `Row` | `Gravitational field g = -G M r_vec/r**3` | `0 outside mass, -4 pi G M delta**3(r)` |
| 408 | `a4bdec2d` | `Row` | `Gravitational field inside uniform sphere g = -(4 pi G rho/3) r_vec` | `-4 pi G rho` |


#### P06.C03 Divergences of Electromagnetic and Other Physical Fields  (leaves 409..440, 32 leaves)

| ord | key | kind | expression | divergence |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 409 | `54e30990` | `Row` | `Point charge E = q r_vec/(4 pi eps_0 r**3)` | `(q/eps_0) delta**3(r)` |
| 410 | `8c430392` | `Row` | `Uniformly charged ball field E = rho_0 r_vec/(3 eps_0) inside` | `rho_0/eps_0` |
| 411 | `6f86f3f9` | `Row` | `Uniformly charged ball field outside E = Q r_vec/(4 pi eps_0 r**3)` | `0 for r > R` |
| 412 | `8a0fb73d` | `Row` | `Infinite line charge E = (lambda/(2 pi eps_0 rho)) e_rho` | `(lambda/eps_0) delta**2(rho)` |
| 413 | `e44a0182` | `Row` | `Infinite plane charge E = (sigma/(2 eps_0)) sign(z) e_z` | `(sigma/eps_0) delta(z)` |
| 414 | `3641c87d` | `Row` | `Electric dipole field E = (1/(4 pi eps_0)) (3 (p . r_hat) r_hat - p)/r**3` | `0 for r > 0 (distributionally div E = -(p . nabla) delta**3/eps_0 plus the contact term of the dipole)` |
| 415 | `d06a6898` | `Row` | `Parallel-plate capacitor field E = (sigma/eps_0) e_z between plates` | `0 between plates, (sigma/eps_0) delta(z - z_plate) jumps on the plates` |
| 416 | `91e94beb` | `Row` | `Magnetic field of wire (mu_0 I/(2 pi rho)) e_phi` | `0` |
| 417 | `3c5e0bcf` | `Row` | `Magnetic dipole field B (with the contact term (2 mu_0/3) m delta**3(r))` | `0 everywhere in D' (div B = 0)` |
| 418 | `ef462de0` | `Row` | `Uniform magnetic field B_0` | `0` |
| 419 | `9deb33cf` | `Row` | `Magnetic field of solenoid` | `0 (inside uniform field, outside zero, no monopoles)` |
| 420 | `80aa6d91` | `Row` | `Dirac monopole field g r_hat/r**2` | `4 pi g delta**3(r) (violates div B = 0; requires the string)` |
| 421 | `ccc7945b` | `Row` | `Electric field of plane wave E_0 e**(i (k . r - w t))` | `i (k . E_0) e**(...) = 0 for transverse waves k . E_0 = 0` |
| 422 | `cf348d77` | `Row` | `Poynting vector S = E x H` | `H . (curl E) - E . (curl H) = -H . dB/dt - E . dD/dt - E . J (Poynting theorem)` |
| 423 | `ee595346` | `Row` | `Time-averaged Poynting vector of a lossless plane wave` | `0 (uniform, div S = 0)` |
| 424 | `29b9801c` | `Row` | `Displacement field D = eps E` | `rho_free (Gauss law in media)` |
| 425 | `dc7b4487` | `Row` | `Polarization P` | `-rho_bound = div P` |
| 426 | `f43d0427` | `Row` | `Bound current J_b = curl M` | `div J_b = 0` |
| 427 | `7b6bdcc8` | `Row` | `Gradient of potential for harmonic V` | `div(-grad V) = 0 where Delta V = 0` |
| 428 | `3a0870bf` | `Row` | `Poisson electrostatics` | `div(-eps grad V) = rho_free` |
| 429 | `6de9953b` | `Row` | `Navier-Stokes viscous stress div` | `div(2 mu S) = mu Delta v + mu grad(div v) (constant mu, S symmetric gradient)` |
| 430 | `eedf7f75` | `Row` | `Divergence of viscous stress incompressible` | `div(2 mu S) = mu Delta v (div v = 0)` |
| 431 | `9504780e` | `Row` | `Cauchy stress equilibrium` | `div sigma + f = 0` |
| 432 | `e4f17f5a` | `Row` | `Linear elasticity Navier operator` | `div(C : eps(u)) = (lambda + mu) grad(div u) + mu Delta u (isotropic homogeneous)` |
| 433 | `8fa4f2ed` | `Row` | `Divergence of strain tensor symmetric gradient` | `div(sym nabla u) = (1/2)(Delta u + nabla (div u))` |
| 434 | `8ac73b0c` | `Row` | `Maxwell stress tensor T_M (electric plus magnetic parts)` | `div T_M = rho E + J x B + eps_0 mu_0 dS/dt with S = E x H (force density on charges plus field momentum rate)` |
| 435 | `86126654` | `Row` | `Stress-energy of electromagnetism` | `d_mu T**(mu nu) = -F**(nu lambda) J_lambda (Lorentz force density; overall sign depends on the signature convention)` |
| 436 | `4e00561f` | `Row` | `Einstein tensor divergence` | `nabla_mu G**(mu nu) = 0 (contracted Bianchi identity)` |
| 437 | `143fc069` | `Row` | `Divergence of Ricci tensor` | `nabla_mu R**(mu nu) = (1/2) nabla**nu R (contracted Bianchi)` |
| 438 | `77277f77` | `Row` | `Metric compatibility` | `nabla_mu g**(mu nu) = 0` |
| 439 | `bb58091e` | `Row` | `Killing vector divergence` | `nabla_mu K**mu = 0 for Killing K (isometries preserve volume)` |
| 440 | `30084914` | `Row` | `Conformal Killing vector K with L_K g = 2 phi g` | `nabla . K = n phi` |


### Part P07 — PHYSICAL LAWS, CONSERVATION LAWS AND PDES IN DIVERGENCE FORM  (leaves 441..509)


#### P07.C01 Continuity, Transport and Conservation Laws  (leaves 441..509, 69 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 441 | `e11e8ec1` | `Rule` | `Continuity Equation Mass` | `d rho/dt + nabla . (rho v) = 0 (conservation of mass for density rho and velocity v)` |
| 442 | `3ecdcaa3` | `Rule` | `Continuity Equation Material Derivative Form` | `D rho/Dt + rho nabla . v = 0 with D/Dt = d/dt + v . nabla` |
| 443 | `f052a649` | `Rule` | `Incompressibility Condition` | `nabla . v = 0 iff D rho/Dt = 0 (volume-preserving flow); constant density implies nabla . v = 0` |
| 444 | `bb8ebe94` | `Rule` | `Charge Conservation` | `d rho_e/dt + nabla . J = 0` |
| 445 | `e740ec41` | `Rule` | `Probability Conservation` | `d rho/dt + nabla . j = 0 with j = (hbar/m) Im(psi* nabla psi) and rho = abs(psi)**2 (Schrodinger)` |
| 446 | `7a029c3a` | `Rule` | `Energy Conservation Poynting` | `d u/dt + nabla . S = -J . E with u = (1/2)(eps_0 E**2 + B**2/mu_0) and S = E x B/mu_0` |
| 447 | `53c659d9` | `Rule` | `Momentum Conservation Cauchy` | `d(rho v)/dt + nabla . (rho v (x) v - sigma) = rho g (sigma Cauchy stress, row convention)` |
| 448 | `c3f57730` | `Rule` | `Momentum Equation Non-Conservative Form` | `rho (d v/dt + (v . nabla) v) = nabla . sigma + rho g` |
| 449 | `28535339` | `Rule` | `Energy Equation Fluid` | `d E/dt + nabla . ((E + p) v) = nabla . (sigma_v v) + nabla . (k nabla T) + rho g . v with E = rho (e + abs(v)**2/2)` |
| 450 | `62945519` | `Rule` | `Heat Equation Divergence Form` | `rho c d T/dt = nabla . (k nabla T) + q (q volumetric source, Fourier law q_flux = -k nabla T)` |
| 451 | `ba754509` | `Rule` | `Fourier Law` | `q_flux = -k nabla T and the energy balance d(rho e)/dt + nabla . q_flux = q` |
| 452 | `2ec12a38` | `Rule` | `Fick's Law and Diffusion` | `J = -D nabla c, d c/dt = nabla . (D nabla c) + R` |
| 453 | `e48fbe0d` | `Rule` | `Convection-Diffusion Equation` | `d c/dt + nabla . (v c - D nabla c) = s (conservative form), equivalent to d c/dt + v . nabla c = nabla . (D nabla c) + s for nabla . v = 0` |
| 454 | `ce87613a` | `Rule` | `Advection Form vs Conservative Form` | `d c/dt + v . nabla c = d c/dt + nabla . (v c) - c nabla . v` |
| 455 | `d2758be4` | `Rule` | `Darcy Flow` | `v = -(K/mu) nabla p with nabla . v = q gives the elliptic equation -nabla . ((K/mu) nabla p) = q` |
| 456 | `e25dd9eb` | `Rule` | `Richards Equation` | `d theta/dt = nabla . (K(theta) nabla (psi + z)) (unsaturated flow, conservative form)` |
| 457 | `0b135e28` | `Rule` | `Poisson-Boltzmann` | `-nabla . (eps nabla phi) = rho_f + sum_i q_i n_i e**(-q_i phi/(k T))` |
| 458 | `51a9f161` | `Rule` | `Gauss Law Electric` | `nabla . E = rho/eps_0 and nabla . D = rho_free` |
| 459 | `1397e2d0` | `Rule` | `Gauss Law Magnetic` | `nabla . B = 0 (no magnetic monopoles)` |
| 460 | `4d70ec1c` | `Rule` | `Gauss Law Gravity` | `nabla . g = -4 pi G rho with g = -nabla Phi and Delta Phi = 4 pi G rho` |
| 461 | `bfcbb6cd` | `Rule` | `Poisson Equation Electrostatics` | `Delta V = -rho/eps_0` |
| 462 | `5b7f27b3` | `Rule` | `Poisson Equation in Media` | `nabla . (eps nabla V) = -rho_free` |
| 463 | `a1970cf4` | `Rule` | `Magnetostatics Constraint` | `nabla . B = 0 with Coulomb gauge nabla . A = 0, Delta A = -mu_0 J` |
| 464 | `ed543a2f` | `Rule` | `Navier-Stokes Incompressible` | `d v/dt + (v . nabla) v = -(1/rho) nabla p + nu Delta v + g with nabla . v = 0` |
| 465 | `808f2eac` | `Rule` | `Navier-Stokes Compressible` | `d(rho v)/dt + nabla . (rho v (x) v + p I - tau) = rho g with tau = mu (nabla v + nabla v**T) + lambda (nabla . v) I` |
| 466 | `812bb14f` | `Rule` | `Stokes Equations` | `-mu Delta v + nabla p = f, nabla . v = 0 (creeping flow)` |
| 467 | `0d1a92b5` | `Rule` | `Poisson Pressure Equation` | `for incompressible Navier-Stokes without body force, taking the divergence of the momentum equation gives Delta p = -rho d_i v_j d_j v_i = rho (abs(omega)**2/2 - norm(S)_F**2)` |
| 468 | `d796d789` | `Rule` | `Pressure Poisson Q-Form` | `Delta p = 2 rho Q with Q = (1/2)(norm(Omega)_F**2 - norm(S)_F**2) for incompressible flow without body force divergence` |
| 469 | `df03c949` | `Rule` | `Neumann Pressure Boundary Condition` | `d p/d n = rho (nu Delta v + g - d v/dt) . n on rigid boundary from the momentum equation` |
| 470 | `48407de7` | `Rule` | `Compatibility Condition Incompressible Flow` | `oint_(dV) v . n dS = 0 for boundary data in incompressible flow (total in/out flux zero)` |
| 471 | `0cd61487` | `Rule` | `Euler Equations 1D Conservative Form` | `d U/dt + d F(U)/dx = 0 with U = (rho, rho u, E), F = (rho u, rho u**2 + p, (E + p) u)` |
| 472 | `3e0e22f0` | `Rule` | `Euler Equations nD Conservative Form` | `d U/dt + nabla . F(U) = 0 with fluxes F_i = (rho v_i, rho v v_i + p e_i, (E + p) v_i)` |
| 473 | `d5b09fc4` | `Rule` | `Ideal Gas Closure` | `p = (gamma - 1)(E - (1/2) rho abs(v)**2) and sound speed c = sqrt(gamma p/rho)` |
| 474 | `9ffda9f5` | `Rule` | `Hyperbolic Conservation Law: d u/dt + nabla . f(u) = 0 (scalar, f: R` | `R**n flux, entropy solutions via Kruzhkov)` |
| 475 | `3910742f` | `Rule` | `Burgers Equation` | `d u/dt + d(u**2/2)/dx = 0 (conservative), characteristic speed u` |
| 476 | `7dc4e856` | `Rule` | `Rankine-Hugoniot Condition` | `a shock x = s(t) of d u/dt + d f(u)/dx = 0 satisfies s [u] = [f(u)], i.e. s = (f(u_R) - f(u_L))/(u_R - u_L)` |
| 477 | `bf53f52a` | `Rule` | `Rankine-Hugoniot for Burgers` | `s = (u_L + u_R)/2 with Lax admissibility u_L > u_R` |
| 478 | `1e662403` | `Rule` | `Rankine-Hugoniot Multi-D` | `for a discontinuity across a surface moving with normal speed s, s [U] = [F . n] (jump of flux normal component)` |
| 479 | `a42a9f8a` | `Rule` | `Rankine-Hugoniot Euler Mass` | `s [rho] = [rho u], momentum s [rho u] = [rho u**2 + p], energy s [E] = [(E + p) u]` |
| 480 | `54ac7c74` | `Rule` | `Lax Entropy Condition` | `f'(u_L) > s > f'(u_R) for a genuine shock of a convex scalar flux` |
| 481 | `d18d7368` | `Rule` | `Oleinik Entropy Condition` | `(u(x+h,t) - u(x,t))/h <= C/t for convex flux (one-sided Lipschitz bound)` |
| 482 | `32904cf9` | `Rule` | `Entropy Inequality` | `d eta(u)/dt + nabla . q(u) <= 0 for convex entropy eta with entropy flux q, q' = eta' f'` |
| 483 | `af6f55a9` | `Rule` | `Shallow Water Equations` | `d h/dt + nabla . (h u) = 0, d (h u)/dt + nabla . (h u (x) u + (g/2) h**2 I) = -g h nabla b (bed topography b)` |
| 484 | `1fca9d1e` | `Rule` | `Shallow Water Energy Balance` | `for flat bed and smooth solutions d/dt (h abs(u)**2/2 + g h**2/2) + nabla . (u (h abs(u)**2/2 + g h**2)) = 0` |
| 485 | `ded11d1f` | `Rule` | `Traffic Flow LWR` | `d rho/dt + d(rho v(rho))/dx = 0 (conservation of cars, flux q = rho v(rho))` |
| 486 | `a258d129` | `Rule` | `Fokker-Planck Equation` | `d p/dt = -nabla . (f p) + (1/2) d_i d_j (D_(ij) p) = -nabla . (f p - (1/2) nabla . (D p))` |
| 487 | `42eda921` | `Rule` | `Fokker-Planck as Continuity` | `d p/dt + nabla . (p v_eff) = 0 with effective velocity v_eff = f - (1/2) D nabla log p (for constant isotropic D)` |
| 488 | `9d7b1e8c` | `Rule` | `Liouville Equation` | `d f/dt + nabla_x . (v f) + nabla_p . (F f) = 0 (phase-space density continuity)` |
| 489 | `127f25d2` | `Rule` | `Liouville Theorem` | `for Hamiltonian flow div_z(X_H) = d/dq (d H/dp) - d/dp (d H/dq) = 0 so density is conserved along trajectories, D f/Dt = 0` |
| 490 | `31a1e2b4` | `Rule` | `Vlasov Equation` | `d f/dt + v . nabla_x f + (q/m)(E + v x B) . nabla_v f = 0 and nabla_v . (v x B) = 0 so the force term is divergence-free in velocity space` |
| 491 | `357859c1` | `Rule` | `Vlasov-Poisson System` | `d f/dt + v . nabla_x f - nabla_x phi . nabla_v f = 0, Delta phi = integral f dv - rho_b` |
| 492 | `7aa254f8` | `Rule` | `Boltzmann Equation` | `d f/dt + v . nabla_x f + (F/m) . nabla_v f = Q(f, f) with collision conservation of mass, momentum, energy` |
| 493 | `4ed94e26` | `Rule` | `Kramers-Moyal Expansion` | `d p/dt = sum_(k>=1) ((-1)**k/k!) d**k (D_k p)/d x**k in 1D (conservative form, D_k the k-th jump moment rate)` |
| 494 | `d0527db8` | `Rule` | `Continuity Equation for Gradient Flow` | `d rho/dt = nabla . (rho nabla (delta F/delta rho)) (Wasserstein gradient flow)` |
| 495 | `b436f032` | `Rule` | `Porous Medium Equation` | `d u/dt = Delta (u**m) = nabla . (m u**(m-1) nabla u)` |
| 496 | `3ef0e255` | `Rule` | `Allen-Cahn / Cahn-Hilliard` | `d u/dt = Delta u - W'(u) (nonconserved) and d u/dt = Delta (W'(u) - eps**2 Delta u) = nabla . (M nabla mu) (conserved)` |
| 497 | `d9f2f544` | `Rule` | `Reaction-Diffusion` | `d u/dt = nabla . (D nabla u) + R(u) (flux form with sources)` |
| 498 | `e77c47c7` | `Rule` | `Linear Elasticity Equilibrium` | `nabla . sigma + f = 0 with sigma = C : eps(u), eps = sym nabla u` |
| 499 | `43c865cf` | `Rule` | `Elastodynamics` | `rho d**2 u/dt**2 = nabla . sigma + f` |
| 500 | `8f86a06a` | `Rule` | `Lame-Navier Equation` | `(lambda + mu) nabla (nabla . u) + mu Delta u + f = rho d**2 u/dt**2` |
| 501 | `d973eb7d` | `Rule` | `Beltrami-Michell Equations` | `in elastostatics with constant Poisson ratio nu and constant body force, Delta sigma + (1/(1 + nu)) nabla nabla (tr sigma) = 0` |
| 502 | `c3df5959` | `Rule` | `Hydrostatic Equilibrium` | `nabla p = rho g, taking the divergence: Delta p = nabla . (rho g)` |
| 503 | `fd30c3d6` | `Rule` | `Ideal MHD Magnetic Field Constraint` | `nabla . B = 0 preserved by dB/dt = nabla x (v x B) since nabla . (nabla x ...) = 0` |
| 504 | `302f7221` | `Rule` | `MHD Momentum Conservative Form` | `d(rho v)/dt + nabla . (rho v v + (p + B**2/(2 mu_0)) I - B B/mu_0) = 0` |
| 505 | `e09cb476` | `Rule` | `Resistive MHD` | `d B/dt = nabla x (v x B) - nabla x (eta nabla x B) with nabla . B = 0 preserved` |
| 506 | `02fd7aa0` | `Rule` | `Maxwell Wave Divergence Conditions` | `nabla . E = 0 and nabla . B = 0 (free space, no charges) imply transverse plane waves k . E_0 = 0` |
| 507 | `5afe78c3` | `Rule` | `Divergence of Current Density Steady` | `nabla . J = 0 in steady conduction, J = sigma E, so nabla . (sigma nabla V) = 0` |
| 508 | `940ca193` | `Rule` | `Complex Permittivity Divergence` | `nabla . ((eps + i sigma/w) E) = 0 for time-harmonic fields in a conducting medium without free charge` |
| 509 | `8189cc89` | `Rule` | `Kinetic Moments` | `taking moments of a kinetic equation (Boltzmann, Vlasov) over velocity yields balance laws d_t U + nabla . F(U) = source in divergence form` |


### Part P08 — NUMERICAL DIVERGENCE, FINITE VOLUME, MIXED ELEMENTS AND PROJECTION METHODS  (leaves 510..597)


#### P08.C01 Finite Difference, Finite Volume and Staggered Grids  (leaves 510..542, 33 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 510 | `23ab355b` | `Rule` | `Central Difference Divergence` | `(div F)_(i,j,k) approx (F_x(i+1,j,k) - F_x(i-1,j,k))/(2 dx) + (F_y(i,j+1,k) - F_y(i,j-1,k))/(2 dy) + (F_z(i,j,k+1) - F_z(i,j,k-1))/(2 dz), truncation error O(h**2)` |
| 511 | `edf7f95b` | `Rule` | `Staggered (MAC) Divergence` | `(div u)_(i,j) = (u_(i+1/2,j) - u_(i-1/2,j))/dx + (v_(i,j+1/2) - v_(i,j-1/2))/dy with face-centred velocities (second-order, compact)` |
| 512 | `6d8d945e` | `Rule` | `MAC Grid Layout` | `pressure at cell centres, u at vertical faces (i+-1/2,j), v at horizontal faces (i,j+-1/2) (Harlow-Welch), avoids pressure checkerboarding` |
| 513 | `724cf5af` | `Rule` | `Collocated Grid Checkerboard Problem` | `central div-grad on a collocated grid decouples odd and even points (null space of wide stencil Laplacian); fixed by Rhie-Chow interpolation` |
| 514 | `7ab2bb9a` | `Rule` | `Fourth-Order Divergence Stencil` | `(-f(x+2h) + 8 f(x+h) - 8 f(x-h) + f(x-2h))/(12 h) per direction, error O(h**4)` |
| 515 | `c5ed7e0a` | `Rule` | `Finite Volume Divergence` | `(div_h F)_K = (1/vol(K)) sum_(e in dK) F_e . n_(K,e) area(e)` |
| 516 | `dfed5205` | `Rule` | `Finite Volume Conservation` | `sum_K vol(K) (div_h F)_K = sum_(boundary faces e) F_e . n_e area(e) (interior fluxes telescope)` |
| 517 | `ecb97e19` | `Rule` | `Finite Volume Update` | `u_K**(n+1) = u_K**n - (dt/vol(K)) sum_(e in dK) F_(K,e)**n area(e) for d u/dt + nabla . F(u) = 0` |
| 518 | `63b3b2ae` | `Rule` | `Numerical Flux Consistency` | `F_(K,e)(u,u) = F(u) . n_e and conservation F_(K,e)(u,v) = -F_(L,e)(v,u) across face e between cells K, L` |
| 519 | `f746df3f` | `Rule` | `Lax-Friedrichs Flux` | `F_(i+1/2) = (1/2)(f(u_i) + f(u_(i+1))) - (dx/(2 dt)) (u_(i+1) - u_i), stable under CFL, first order, monotone` |
| 520 | `23797477` | `Rule` | `Local Lax-Friedrichs (Rusanov) Flux` | `F_(i+1/2) = (1/2)(f(u_i) + f(u_(i+1))) - (1/2) a_max (u_(i+1) - u_i) with a_max = max abs(f'(u)) over the two states` |
| 521 | `f9a179ac` | `Rule` | `Upwind Flux for Linear Advection` | `F_(i+1/2) = a u_i for a > 0 and a u_(i+1) for a < 0 (first order, monotone)` |
| 522 | `329f8634` | `Rule` | `Godunov Flux` | `F_(i+1/2) = f(u*(0; u_i, u_(i+1))) with u* the exact Riemann solution at x/t = 0` |
| 523 | `a2f47fd6` | `Rule` | `Roe Flux` | `F_(i+1/2) = (1/2)(f(u_L) + f(u_R)) - (1/2) abs(A_roe) (u_R - u_L) with Roe-averaged Jacobian A_roe satisfying f(u_R) - f(u_L) = A_roe (u_R - u_L)` |
| 524 | `681cb220` | `Rule` | `HLL Flux` | `F = (s_R f_L - s_L f_R + s_L s_R (u_R - u_L))/(s_R - s_L) for s_L < 0 < s_R (two-wave approximation)` |
| 525 | `0296c905` | `Rule` | `CFL Condition` | `dt max(abs(a))/dx <= 1 for explicit upwind schemes in 1D, and sum_i dt abs(a_i)/dx_i <= 1 for multi-D unsplit upwind` |
| 526 | `f79cdce8` | `Rule` | `Lax-Wendroff Theorem` | `if a consistent conservative scheme has solutions bounded in L**inf and converging a.e. to u then u is a weak solution of the conservation law` |
| 527 | `1a98fdce` | `Rule` | `Lax Equivalence Theorem` | `for a well-posed linear initial value problem, consistency and stability of a finite difference scheme are equivalent to convergence` |
| 528 | `d294a41f` | `Rule` | `Total Variation Diminishing` | `TV(u**(n+1)) <= TV(u**n) for monotone and TVD (Harten) schemes; Godunov theorem: linear monotone schemes are at most first order` |
| 529 | `fa38e55f` | `Rule` | `MUSCL Reconstruction` | `piecewise linear slope-limited reconstruction (minmod, van Leer, MC) gives second-order accuracy in smooth regions and TVD` |
| 530 | `396dc10a` | `Rule` | `WENO Reconstruction` | `fifth-order weighted ENO reconstruction by nonlinear combination of three third-order stencils` |
| 531 | `77fd9f1d` | `Rule` | `Discontinuous Galerkin Divergence` | `integral_K (div F_h) v dV = -integral_K F_h . nabla v dV + oint_(dK) F_hat . n v dS with numerical flux F_hat` |
| 532 | `413a83a1` | `Rule` | `Summation by Parts` | `discrete operators with H D + D**T H = B (boundary matrix) mimic integral(u v_x dx) + integral(u_x v dx) = [u v], giving energy stability` |
| 533 | `43a3555d` | `Rule` | `Mimetic Divergence` | `div_h = -grad_h**T (adjoint pair on staggered grids) preserving the discrete Gauss theorem` |
| 534 | `853c7f27` | `Rule` | `Discrete Divergence-Curl Exactness` | `div_h curl_h = 0 and curl_h grad_h = 0 exactly on mimetic and DEC discretisations` |
| 535 | `af43a473` | `Rule` | `Spectral Divergence` | `(div F)^(k) = i k . F^(k) with exponential accuracy for smooth periodic fields; Orszag 2/3 dealiasing for nonlinear terms` |
| 536 | `6b91dec1` | `Rule` | `Divergence via Chebyshev Differentiation` | `collocation differentiation matrix D_N, (div F)_(ij) = (D_N F_x)_(ij) + (F_y D_N**T)_(ij)` |
| 537 | `2f83177b` | `Rule` | `Divergence Operator on Unstructured Mesh` | `(div_h F)_T = (1/vol(T)) sum_(f in dT) (F_f . n_f) area(f) with F_f interpolated to face centres` |
| 538 | `0a3fb00a` | `Rule` | `Least-Squares Gradient and Divergence` | `Green-Gauss gradient (1/vol) sum_f phi_f n_f area_f and least-squares gradient, both second-order on regular meshes` |
| 539 | `b40c6dbc` | `Rule` | `Green-Gauss Gradient` | `(nabla phi)_K = (1/vol(K)) sum_(f in dK) phi_f n_f area(f), exact for linear phi if phi_f is exact face value` |
| 540 | `dadcde93` | `Rule` | `Discrete Divergence Theorem on Graph` | `sum_v (div_G f)(v) = 0 for antisymmetric edge flows (total net outflow vanishes, each edge counted twice with opposite signs)` |
| 541 | `f9882445` | `Rule` | `Graph Divergence` | `(div_G f)(v) = sum_(u ~ v) w_(uv) f_(vu) for antisymmetric edge flows f (net outflow convention f_(vu) = flow from v to u), equal to minus the adjoint of the graph gradient (grad_G g)_(uv) = g(v) - g(u)` |
| 542 | `1cfcb874` | `Rule` | `Graph Laplacian` | `L = D - A = grad_G**T W grad_G (combinatorial), positive semidefinite, kernel = constants on each connected component, and div_G grad_G g = -L g in the outflow convention` |


#### P08.C02 Mixed Finite Elements and Divergence-Conforming Spaces  (leaves 543..574, 32 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 543 | `f6c99807` | `Row` | `Raviart-Thomas RT_k on triangle (k >= 0)` | `dimension (k + 1)(k + 3), P_k**2 + x P_k homogeneous, div RT_k = P_k (discontinuous), normal components continuous` |
| 544 | `722b3693` | `Row` | `Raviart-Thomas RT_k on tetrahedron (k >= 0)` | `dimension (k + 1)(k + 2)(k + 4)/2 (RT_0: 4), div RT_k = P_k` |
| 545 | `7861ae9e` | `Row` | `Lowest-order RT_0 on triangle` | `F = a + b x with a in R**2, b in R: 3 degrees of freedom (normal fluxes through edges), constant divergence 2 b` |
| 546 | `4cbc1806` | `Row` | `Brezzi-Douglas-Marini BDM_k on triangle (k >= 1)` | `dimension (k + 1)(k + 2), full P_k**2, div BDM_k = P_(k-1)` |
| 547 | `001d2b75` | `Row` | `BDM_k on tetrahedron (k >= 1)` | `dimension (k + 1)(k + 2)(k + 3)/2 (BDM_1: 12), div BDM_k = P_(k-1)` |
| 548 | `b100250a` | `Row` | `Brezzi-Douglas-Fortin-Marini BDFM_k` | `intermediate space between RT_(k-1) and BDM_k with normal components in P_k on edges and divergence in P_(k-1)` |
| 549 | `7b644e83` | `Row` | `Nedelec H(div) on cubes (RTN)` | `Raviart-Thomas-Nedelec on hexahedra with normal component continuity, lowest order has 6 face dofs` |
| 550 | `c1cdf3c8` | `Row` | `Degrees of freedom of RT` | `normal moments on faces/edges against P_k and interior moments against P_(k-1)**n` |
| 551 | `8cd808f3` | `Row` | `Fortin interpolation` | `commuting property div Pi_h F = P_h div F (L**2 projection of div F onto the discrete divergence space)` |
| 552 | `d4a9bdbd` | `Row` | `Commuting diagram` | `H(curl) --curl--> H(div) --div--> L**2 with interpolants Pi_h**curl, Pi_h**div, P_h satisfying div Pi_h**div = P_h div` |
| 553 | `e9cb67e6` | `Row` | `Exact discrete sequence` | `P1 --grad--> Nedelec --curl--> RT --div--> P0 with exactness on contractible domains` |
| 554 | `188a84da` | `Row` | `Mixed Poisson problem` | `find (sigma, u) in H(div) x L**2: (sigma, tau) - (u, div tau) = 0 and (div sigma, v) = (-f, v) (sigma = grad u, flux formulation)` |
| 555 | `c194c2b2` | `Row` | `Brezzi inf-sup (BB) conditions` | `coercivity of a(.,.) on ker(B) and inf_q sup_tau b(tau, q)/(norm(tau) norm(q)) >= beta (saddle point well-posedness)` |
| 556 | `1ea2d3f7` | `Row` | `Error estimate RT_k` | `norm(sigma - sigma_h)_(H(div)) <= C h**(k+1) (abs(sigma)_(H**(k+1)) + abs(div sigma)_(H**(k+1))) and norm(u - u_h) <= C h**(k+1)` |
| 557 | `f7aa0704` | `Row` | `Hybridised mixed method` | `Lagrange multiplier on facets enforces normal continuity and permits static condensation; equals mixed method up to postprocessing` |
| 558 | `9fd19935` | `Row` | `Stokes LBB condition` | `the velocity-pressure pair (V_h, Q_h) is stable if inf_(q_h) sup_(v_h) (q_h, div v_h)/(norm(q_h) norm(v_h)_(H**1)) >= beta > 0 independent of h` |
| 559 | `c3bf87ff` | `Row` | `Taylor-Hood P2-P1` | `continuous quadratic velocity, continuous linear pressure; LBB stable, convergence O(h**2) in H**1 (velocity), O(h**2) in L**2 (pressure)` |
| 560 | `a7968234` | `Row` | `P1-P1 on same mesh` | `not LBB-stable (checkerboard pressures), needs stabilisation (Brezzi-Pitkaranta, PSPG)` |
| 561 | `26058092` | `Row` | `MINI element` | `P1 plus bubble velocity with P1 pressure, LBB-stable at lowest order` |
| 562 | `7b0bb05b` | `Row` | `Crouzeix-Raviart P1 nonconforming-P0` | `nonconforming P1 velocity (edge midpoint continuity) with piecewise constant pressure, LBB-stable and locally mass conserving` |
| 563 | `87c2b946` | `Row` | `Scott-Vogelius P_k-P_(k-1)disc` | `exactly divergence-free velocities on barycentric-refined (Powell-Sabin or Clough-Tocher) meshes for k >= d` |
| 564 | `af3420b4` | `Row` | `Discretely divergence-free subspace` | `Z_h = {v_h in V_h: (q_h, div v_h) = 0 for all q_h}, Z_h subset of the exactly div-free space only for Scott-Vogelius and H(div)-conforming spaces with div V_h subset Q_h` |
| 565 | `0e265e43` | `Row` | `H(div)-conforming DG for Navier-Stokes` | `exact divergence-free velocity with pressure-robust estimates (Cockburn, Kanschat, Schotzau; Lehrenfeld-Schoeberl)` |
| 566 | `07760a80` | `Row` | `Pressure robustness` | `velocity error independent of pressure (and viscosity) when div V_h subset Q_h so that discrete gradient fields are orthogonal to Z_h (Linke)` |
| 567 | `c11d46d2` | `Row` | `Divergence-free spline spaces` | `B-spline discrete de Rham sequence (Buffa, de Falco, Sangalli): div of compatible spline velocity spaces gives exactly divergence-free fields` |
| 568 | `e0fb5b21` | `Row` | `Divergence stabilisation grad-div` | `add gamma (div u_h, div v_h) to enforce discrete mass conservation (Olshanskii, Reusken)` |
| 569 | `2e025860` | `Row` | `Discrete Helmholtz-Hodge decomposition` | `u_h = z_h + grad p_h with z_h in Z_h and p_h in Q_h solves a Poisson problem (L**2 projection)` |
| 570 | `426ae6af` | `Row` | `Divergence of a piecewise polynomial` | `for piecewise smooth F_h with continuous normal components, div F_h in L**2 equals the elementwise div (no delta contributions across faces)` |
| 571 | `889c2d11` | `Row` | `Saddle point system` | `[A B**T; B 0] [u; p] = [f; 0] with B the discrete divergence matrix and Schur complement S = B A**(-1) B**T` |
| 572 | `4698c874` | `Row` | `Uzawa iteration` | `p**(k+1) = p**k + omega (B u**k - g) with u**k = A**(-1)(f - B**T p**k)` |
| 573 | `6aa6a0cb` | `Row` | `Block preconditioner for Stokes` | `diag(A, M_p) with M_p pressure mass matrix, eigenvalues bounded independent of h by the LBB constant` |
| 574 | `360fb84f` | `Row` | `Augmented Lagrangian` | `A + gamma B**T M_p**(-1) B penalises the discrete divergence (Fortin-Glowinski)` |


#### P08.C03 Projection Methods, Divergence Cleaning and Constraints  (leaves 575..597, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 575 | `65b71ec8` | `Rule` | `Chorin Projection Method` | `u* = u**n + dt(-(u**n . nabla) u**n + nu Delta u**n + g), solve Delta phi = (1/dt) nabla . u*, u**(n+1) = u* - dt nabla phi (enforces nabla . u**(n+1) = 0, phi approximates pressure/rho)` |
| 576 | `6b2cb6eb` | `Rule` | `Projection Step Poisson Equation` | `Delta phi = (nabla . u*)/dt with Neumann condition d phi/d n = (u* - u_boundary) . n/dt (consistent boundary conditions)` |
| 577 | `5385b5a9` | `Rule` | `Helmholtz-Hodge Projection` | `P u* = u* - nabla Delta**(-1) nabla . u* is the L**2 orthogonal projector onto divergence-free fields with zero normal component` |
| 578 | `5c975608` | `Rule` | `Incremental Pressure Correction` | `u* from the momentum equation with grad p**n then solve Delta (p**(n+1) - p**n) = (rho/dt) nabla . u*, accuracy second order in velocity (Van Kan, Goda)` |
| 579 | `804b7ab3` | `Rule` | `Kim-Moin Scheme` | `fractional step using the intermediate velocity with exact boundary treatment, second order in time` |
| 580 | `264c5b2e` | `Rule` | `Fractional Step Splitting Error` | `velocity-correction schemes with Neumann pressure boundary conditions develop a numerical boundary layer limiting pressure accuracy near walls` |
| 581 | `45628594` | `Rule` | `Pressure-Poisson Compatibility` | `discrete Poisson problem D G p = D u*/dt (D discrete divergence, G discrete gradient) solvable iff D u* integrates to the boundary flux of u_boundary` |
| 582 | `b241e4f4` | `Rule` | `Approximate Projection` | `using a collocated approximation L approx D G gives velocities div-free only to O(h**2) (Almgren-Bell-Crutchfield)` |
| 583 | `1c81dd5c` | `Rule` | `SIMPLE Algorithm` | `semi-implicit pressure-linked iteration for steady incompressible flow: solve momentum for u*, solve a pressure-correction Poisson equation derived from the discrete continuity equation, update p = p* + alpha_p p' and u = u* + u' (underrelaxation alpha_p)` |
| 584 | `14fdf1a7` | `Rule` | `Artificial Compressibility: d p/dt + c**2 nabla . u = 0 (Chorin 1967), driving nabla . u` | `0 for steady problems` |
| 585 | `dd1c117c` | `Rule` | `Penalty Method Incompressibility: nabla . u = -p/lambda with lambda` | `inf, reducing to a viscous operator div(2 mu S) + lambda grad(div u)` |
| 586 | `b05c0195` | `Rule` | `Divergence Cleaning Projection (MHD)` | `B_clean = B - nabla phi with Delta phi = nabla . B (Brackbill-Barnes) applied periodically` |
| 587 | `6522b975` | `Rule` | `Powell Eight-Wave Source Terms` | `add -(nabla . B) (0, B, v, v . B) to the MHD equations to make the system Galilean invariant and advect divergence errors with the flow` |
| 588 | `0ad4742d` | `Rule` | `Dedner Hyperbolic Divergence Cleaning` | `d B/dt + ... + nabla psi = 0, d psi/dt + c_h**2 nabla . B = -(c_h**2/c_p**2) psi propagates and damps nabla . B errors (GLM formulation)` |
| 589 | `09d9eea0` | `Rule` | `Constrained Transport` | `face-centred B updated by discrete Stokes theorem with edge-centred electromotive force, preserving div_h B = 0 to round-off because d_2 d_1 = 0` |
| 590 | `60a9ee25` | `Rule` | `Vector Potential Update` | `evolve A with dA/dt = -E (temporal gauge) and set B = curl_h A: divergence-free by construction` |
| 591 | `6b96806b` | `Rule` | `Discrete Gauss Law Preservation` | `Yee scheme preserves div_h(eps E) = rho_h if charge continuity is satisfied discretely (charge-conserving current deposition, Villasenor-Buneman, Esirkepov)` |
| 592 | `b6a1e671` | `Rule` | `Charge-Conserving Current Deposition` | `J_h computed so that (rho_h**(n+1) - rho_h**n)/dt + div_h J_h = 0 exactly on the grid` |
| 593 | `5e70c6d0` | `Rule` | `Divergence Constraint in Maxwell Evolution` | `d(div B)/dt = 0 follows from Faraday, d(div E - rho/eps_0)/dt = 0 follows from Ampere-Maxwell and continuity` |
| 594 | `c7283041` | `Rule` | `Incompressibility Constraint on Particles` | `SPH / MPM enforce div v = 0 through pressure projection or density invariance conditions` |
| 595 | `998fb94b` | `Rule` | `Divergence-Free Wavelets` | `wavelets psi_(j,k) = curl of scalar wavelet (Urban, Lemarie-Rieusset) provide bases for solenoidal fields in L**2` |
| 596 | `762c482a` | `Rule` | `Divergence-Free Interpolation` | `radial basis function interpolation with matrix-valued kernel (-Delta I + nabla nabla**T) phi gives exactly solenoidal interpolants (Narcowich-Ward)` |
| 597 | `cb7ae28b` | `Rule` | `Automatic Differentiation Divergence` | `(div F)(x) = sum_i d F_i/d x_i computed with n JVPs (or n VJPs) of unit vectors, cost O(n) times the cost of F` |


### Part P09 — DIVERGENCE IN MACHINE LEARNING, FLOWS AND PROBABILITY  (leaves 598..831)


#### P09.C01 Divergence in Normalizing Flows and Dynamics  (leaves 598..680, 83 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 598 | `b2dcb24d` | `Rule` | `Instantaneous Change of Variables` | `for the ODE dx/dt = f(x(t), t) the density satisfies d log p(x(t), t)/dt = -tr(d f/d x) = -(nabla . f)(x(t), t) (neural ODE, Chen et al. 2018)` |
| 599 | `6447ee59` | `Rule` | `Log-Density Along a Trajectory` | `log p(x(T)) = log p(x(0)) - integral(0..T) (nabla . f)(x(t), t) dt` |
| 600 | `4961e8e3` | `Rule` | `Liouville Formula for Flow Map` | `det(D phi_t(x)) = exp(integral(0..t) (nabla . f)(phi_s(x), s) ds)` |
| 601 | `62b9a1e4` | `Rule` | `Continuous Normalizing Flow Likelihood` | `log p_1(x_1) = log p_0(x_0) - integral(0..1) tr(d f/d x) dt with x_0 = phi_1**(-1)(x_1) (change of variables for CNFs)` |
| 602 | `1d820450` | `Rule` | `Discrete Change of Variables` | `log p_X(x) = log p_Z(g(x)) + log abs(det(d g/d x)) (compare: continuous time replaces log det by integral of divergence)` |
| 603 | `7f0ae3f8` | `Rule` | `Residual Flow Determinant: for x` | `x + g(x) with Lip(g) < 1, log det(I + J_g) = sum_(k>=1) ((-1)**(k+1)/k) tr(J_g**k) (Behrmann et al. 2019)` |
| 604 | `e1b02e2f` | `Rule` | `Hutchinson Trace Estimator` | `tr(A) = E[v**T A v] for random v with E[v] = 0 and E[v v**T] = I (Gaussian or Rademacher), so nabla . f(x) = E[v**T J_f(x) v]` |
| 605 | `18f29a2e` | `Rule` | `Hutchinson via VJP` | `v**T J_f(x) v computed by one reverse-mode pass (v**T J_f, a vector-Jacobian product) followed by a dot product with v, cost O(cost of f)` |
| 606 | `27058cc8` | `Rule` | `Skilling-Hutchinson Estimator` | `unbiased single-sample divergence estimator used in FFJORD (Grathwohl et al. 2019), with noise vector v fixed during the ODE solve` |
| 607 | `877938d6` | `Rule` | `Hutchinson Variance Gaussian` | `for symmetric part A_s = (J + J**T)/2, Var(v**T J v) = 2 norm(A_s)_F**2 for v ~ N(0, I)` |
| 608 | `8d372401` | `Rule` | `Hutchinson Variance Rademacher` | `Var(v**T J v) = 2 (norm(A_s)_F**2 - sum_i (A_s)_(ii)**2) for v_i = +-1 with equal probability (zero for diagonal J)` |
| 609 | `4dfa4117` | `Rule` | `Hutchinson++ and Variance Reduction` | `low-rank deflation of top eigen-directions reduces variance to O(1/m) for m matrix-vector products (Meyer et al. 2021)` |
| 610 | `9a14a41e` | `Rule` | `Exact Divergence by Coordinates` | `nabla . f = sum_i d f_i/d x_i requires n JVPs or n VJPs (cost O(n) evaluations of f)` |
| 611 | `24d285fa` | `Rule` | `Triangular Jacobian Trace` | `if f_i depends only on x_1, ..., x_i (autoregressive/triangular) then J_f is lower triangular and tr(J_f) = sum_i d f_i/d x_i uses only diagonal entries computed in one pass` |
| 612 | `19cfd01b` | `Rule` | `Exact Trace via Structured Networks` | `with f(x) = W_2 sigma(W_1 x) one has tr(J) = sum_k sigma'(z_k) (W_1)_k . (W_2)_(.,k) = tr(W_2 diag(sigma'(W_1 x)) W_1)` |
| 613 | `6e15eb2e` | `Rule` | `Probability Flow ODE` | `for the SDE dx = f dt + g dw the deterministic flow dx/dt = f - (1/2) g**2 nabla log p_t(x) has the same marginals p_t (Song et al. 2021)` |
| 614 | `6a9f7bc7` | `Rule` | `Fokker-Planck as Continuity Equation` | `d p_t/dt + nabla . (p_t v_t) = 0 with v_t = f - (1/2) g**2 nabla log p_t for scalar diffusion coefficient g` |
| 615 | `01c1d226` | `Rule` | `Probability Flow Likelihood` | `log p_0(x_0) = log p_T(x_T) + integral(0..T) (nabla . f_tilde)(x_t, t) dt with f_tilde = f - (1/2) g**2 nabla log p_t (divergence of the probability flow)` |
| 616 | `faf17976` | `Rule` | `Divergence of Score in Probability Flow` | `nabla . f_tilde = nabla . f - (1/2) g**2 Delta log p_t (drift divergence minus half squared diffusion times Laplacian of log density)` |
| 617 | `d5745f79` | `Rule` | `Reverse-Time SDE` | `dx = [f - g**2 nabla log p_t] dt + g d w_bar (Anderson 1982) with the score as the only learned quantity` |
| 618 | `33f05f15` | `Rule` | `Flow Matching Continuity Condition` | `a velocity field u_t generates the path p_t iff d p_t/dt + nabla . (p_t u_t) = 0 (Lipman et al. 2023)` |
| 619 | `b0140a2c` | `Rule` | `Conditional Flow Matching Marginalisation` | `u_t(x) = E[u_t(x \| z) \| x_t = x] = integral(u_t(x \| z) p_t(x \| z) q(z) dz)/p_t(x) satisfies the continuity equation of the marginal path` |
| 620 | `4a315c58` | `Rule` | `Rectified Flow Continuity` | `straight path x_t = (1 - t) x_0 + t x_1 has velocity E[x_1 - x_0 \| x_t] and continuity equation preserved` |
| 621 | `d7c63661` | `Rule` | `Optimal Transport Dynamic Form` | `minimise integral(0..1) integral(p_t abs(v_t)**2 dx) dt subject to d p_t/dt + nabla . (p_t v_t) = 0 (Benamou-Brenier formulation of W_2**2)` |
| 622 | `055ee171` | `Rule` | `Wasserstein Gradient Flow` | `d p/dt = nabla . (p nabla (delta F/delta p)) with F[p] = integral p log p dx giving the heat equation d p/dt = Delta p` |
| 623 | `ff7b0baf` | `Rule` | `Langevin Dynamics Stationary Density` | `Fokker-Planck flux J = p nabla U + nabla p = 0 gives p proportional to e**(-U) (zero-flux stationary state, divergence of flux vanishes)` |
| 624 | `6740b3d4` | `Rule` | `Detailed Balance and Zero Divergence` | `stationary solutions with nonzero divergence-free probability current exist for non-reversible dynamics (irreversible Langevin, Hamiltonian MCMC)` |
| 625 | `6a45ca77` | `Rule` | `Hamiltonian Monte Carlo Volume Preservation` | `leapfrog integrator is symplectic so its Jacobian determinant is 1, equivalent to divergence-free Hamiltonian vector field` |
| 626 | `08424566` | `Rule` | `Hamiltonian Vector Field Divergence` | `for X_H = (d H/d p, -d H/d q) div X_H = d**2 H/(d q d p) - d**2 H/(d p d q) = 0` |
| 627 | `da4485bb` | `Rule` | `Dissipative System Volume Contraction` | `for x' = f(x) with nabla . f < 0 phase-space volume shrinks at rate exp(integral div f dt) (Lorenz system: div = -(sigma + 1 + beta))` |
| 628 | `431377aa` | `Rule` | `Lorenz System Divergence` | `for (sigma(y - x), x(rho - z) - y, x y - beta z), div = -sigma - 1 - beta < 0 (volume contraction, attractor of zero volume)` |
| 629 | `1a4b42bd` | `Rule` | `Lyapunov Exponent Sum` | `sum_i lambda_i = time average of nabla . f along trajectories (sum of Lyapunov exponents equals mean divergence)` |
| 630 | `a007978a` | `Rule` | `Dissipativity Condition` | `x . f(x) <= -alpha abs(x)**2 + beta implies absorbing ball and bounded trajectories` |
| 631 | `8abb418c` | `Rule` | `One-Sided Lipschitz Condition` | `(f(x) - f(y)) . (x - y) <= L abs(x - y)**2 gives abs(phi_t(x) - phi_t(y)) <= e**(L t) abs(x - y); L < 0 means contraction` |
| 632 | `2dbe85a1` | `Rule` | `Logarithmic Norm and Divergence` | `mu_2(J) = lambda_max((J + J**T)/2) >= tr(J)/n, hence nabla . f <= n mu_2(J) pointwise` |
| 633 | `04c9eb04` | `Rule` | `Lipschitz Bound on Divergence` | `if f is L-Lipschitz in Euclidean norm then abs(nabla . f) = abs(tr J) <= n L (and <= sqrt(n) norm(J)_F)` |
| 634 | `1a03a4d1` | `Rule` | `Spectral Norm Bound` | `abs(tr J) <= n * norm(J)_2 for every matrix J (used with spectral normalisation in invertible networks)` |
| 635 | `c9ee3d67` | `Rule` | `Neural ODE Volume Conservation` | `if f_theta is divergence-free, the flow is volume-preserving and log-density is conserved along trajectories (no log det term, e.g., symplectic networks)` |
| 636 | `142be910` | `Rule` | `Divergence-Free Neural Field via Antisymmetric Potential` | `F_i = sum_j d_j A_(ij) (A_(ij) = -A_(ji)) has div F = 0 identically (n = 3: F = curl a for vector potential a)` |
| 637 | `9aec1958` | `Rule` | `Divergence-Free 2D Network` | `F = (d psi/dy, -d psi/dx) from a scalar neural stream function psi_theta (exactly solenoidal)` |
| 638 | `aa557822` | `Rule` | `Divergence-Free 3D Network from Vector Potential` | `F = nabla x A_theta, evaluated by automatic differentiation; div F = 0 to machine precision` |
| 639 | `24a93b3b` | `Rule` | `Mass-Conserving Physics-Informed Networks` | `parametrise velocity by a stream function or vector potential, or add the penalty lambda E[(nabla . u_theta)**2] to the loss` |
| 640 | `7582680f` | `Rule` | `Continuity Residual Loss` | `L_cont = E[(d rho_theta/dt + nabla . (rho_theta u_theta))**2] for networks representing density and velocity fields (PINN residual)` |
| 641 | `9d5450a4` | `Rule` | `Neumann Compatibility in PINNs` | `boundary data must satisfy oint g dS = integral f dV for Delta u = f with Neumann data g, otherwise no solution exists` |
| 642 | `01a7fd75` | `Rule` | `Conservative Neural Flux Closure` | `learning F_theta(u) in d_t u + div F_theta(u) = 0 (conservative form) preserves global mass by telescoping of interface fluxes (Conservative neural PDE solvers)` |
| 643 | `0e8c10a2` | `Rule` | `Finite-Volume Neural Network` | `update u_K <- u_K - (dt/vol K) sum_(e) F_theta(u_K, u_L) . n_e area(e) with antisymmetric numerical flux F_theta(u_K,u_L) = -F_theta(u_L,u_K) guaranteeing conservation` |
| 644 | `8bdd168a` | `Rule` | `Graph Neural Network Message Passing as Divergence` | `sum_(u ~ v) f(h_u, h_v) with antisymmetric edge function f(h_u,h_v) = -f(h_v,h_u) conserves total node mass (discrete divergence structure)` |
| 645 | `32b5575f` | `Rule` | `Equivariant Divergence-Free Vector Fields` | `for rotation-equivariant networks, div F is an invariant scalar field: div[Q F(Q**T x)](x) = (div F)(Q**T x) for Q in O(n)` |
| 646 | `289676a4` | `Rule` | `Divergence-Free Convolution Kernels` | `convolution with kernel Phi = (-Delta I + nabla nabla**T) phi (matrix-valued) maps vector fields to solenoidal fields` |
| 647 | `8cdb0b1b` | `Rule` | `Gaussian Process with Divergence-Free Kernel` | `F ~ GP(0, (-Delta I + nabla nabla**T) k) has div F = 0 almost surely; curl-free analogue uses -nabla nabla**T k` |
| 648 | `4b057f61` | `Rule` | `Gaussian Process Divergence Observation` | `observing div F or flux integrals (linear functionals of a GP) gives GP regression with kernel derivatives d_(x_i) d_(x'_i) k` |
| 649 | `f0d015ae` | `Rule` | `Stein Operator` | `(A_p f)(x) = f(x) . nabla log p(x) + nabla . f(x) (vector-valued f), with E_p[A_p f] = 0 when f p vanishes at infinity (Stein identity from the divergence theorem)` |
| 650 | `09e70679` | `Rule` | `Stein's Identity Gaussian` | `E[(x - mu) g(x)] = Sigma E[nabla g(x)] for x ~ N(mu, Sigma) and smooth g of moderate growth` |
| 651 | `61c69718` | `Rule` | `Stein's Lemma Scalar` | `E[(x - mu) g(x)] = sigma**2 E[g'(x)] for x ~ N(mu, sigma**2)` |
| 652 | `1e06edad` | `Rule` | `Stein Discrepancy` | `S(q, p) = sup over f in F of E_q[f . nabla log p + nabla . f] vanishing iff q = p (kernel Stein discrepancy with RKHS unit ball)` |
| 653 | `ac76868e` | `Rule` | `Kernelized Stein Discrepancy` | `KSD**2 = E_(x,x' ~ q)[u_p(x, x')] with u_p(x,x') = s_p(x)**T k s_p(x') + s_p(x)**T nabla_(x') k + nabla_x k**T s_p(x') + tr(nabla_x nabla_(x') k)` |
| 654 | `6301eb3c` | `Rule` | `Stein Variational Gradient Descent` | `x_i <- x_i + eps phi(x_i) with phi(x) = (1/m) sum_j (k(x_j, x) nabla log p(x_j) + nabla_(x_j) k(x_j, x)) (divergence term acts as repulsion)` |
| 655 | `79ead087` | `Rule` | `Hyvarinen Score Matching Objective` | `J(theta) = E_p[(1/2) abs(s_theta(x))**2 + nabla . s_theta(x)] + const equals (1/2) E_p abs(s_theta - nabla log p)**2 minus a constant (integration by parts, Hyvarinen 2005)` |
| 656 | `2e2e2059` | `Rule` | `Score Matching Integration by Parts` | `E_p[s_theta . nabla log p] = integral(s_theta . nabla p dx) = -integral(p nabla . s_theta dx) (boundary terms vanish for decaying p)` |
| 657 | `9722b244` | `Rule` | `Sliced Score Matching` | `E_v E_x[v**T J_(s_theta) v + (1/2)(v . s_theta)**2] with random projections v, replacing the full divergence by directional derivative (Song et al. 2019)` |
| 658 | `1bcfc06e` | `Rule` | `Denoising Score Matching Identity` | `E_(x ~ p_sigma) abs(s_theta(x) - nabla log p_sigma(x))**2 differs from E abs(s_theta(x) - nabla log p_sigma(x \| x_0))**2 by a constant independent of theta (Vincent 2011)` |
| 659 | `54e96b50` | `Rule` | `Tweedie's Formula` | `E[x_0 \| x] = x + sigma**2 nabla log p_sigma(x) for x = x_0 + sigma eps, connecting score and posterior mean` |
| 660 | `97f882f1` | `Rule` | `Divergence of Gaussian Score` | `for p = N(mu, Sigma), s(x) = -Sigma**(-1)(x - mu) and nabla . s = -tr(Sigma**(-1))` |
| 661 | `a1235f54` | `Rule` | `Divergence of Mixture Score` | `nabla . nabla log p = Delta log p = (Delta p)/p - abs(nabla p)**2/p**2` |
| 662 | `88606ed0` | `Rule` | `Divergence of Log-Sum-Exp Gradient` | `nabla . nabla LSE(x) = sum_i p_i (1 - p_i) = 1 - sum_i p_i**2 (p = softmax(x))` |
| 663 | `99d404a6` | `Rule` | `Divergence of Softmax Map` | `nabla . softmax(x) = sum_i p_i (1 - p_i) (trace of Jacobian diag(p) - p p**T)` |
| 664 | `5aac7776` | `Rule` | `Divergence of Gradient of Neural Network` | `Delta f_theta(x) = tr(Hessian of f_theta), computed by Hutchinson Hessian-vector products v**T H v` |
| 665 | `fbcedf47` | `Rule` | `Laplacian Regularisation` | `penalise Delta f_theta(x) or E abs(Delta f)**2 (smoothness), eikonal and Laplacian losses in implicit surfaces` |
| 666 | `ec2ac231` | `Rule` | `Eikonal Equation and Divergence` | `a signed distance function d has abs(nabla d) = 1 and Delta d = sum of principal curvatures of its level sets (away from the medial axis, sign by normal convention)` |
| 667 | `a7da66f3` | `Rule` | `Poisson Surface Reconstruction` | `indicator function chi solves Delta chi = nabla . V with V the smoothed oriented point normal field (Kazhdan et al. 2006)` |
| 668 | `cf83caee` | `Rule` | `Helmholtz-Hodge Decomposition in Learning` | `any vector field V = nabla phi + nabla x A + h; divergence-free part obtained by solving Delta phi = nabla . V` |
| 669 | `096d6887` | `Rule` | `Divergence-Free Flow Fields in Graphics` | `velocity = curl of a noise potential gives incompressible procedural fluids (curl noise, Bridson 2007)` |
| 670 | `12c763d8` | `Rule` | `Graph Divergence in Learning` | `(div f)(v) = sum_u w_(vu) f_(vu) used in graph signal processing, flow-based ranking and total variation on graphs` |
| 671 | `a4d8560f` | `Rule` | `Graph Total Variation and Divergence` | `total variation min_u norm(grad u - g)**2 dual problem involves div of a bounded flow field p with abs(p) <= 1 (Chambolle dual)` |
| 672 | `57b936bf` | `Rule` | `Chambolle Projection` | `for TV denoising the dual variable p satisfies u = f - lambda div p with abs(p_(i,j)) <= 1 (divergence is the adjoint of -gradient)` |
| 673 | `7bf98e35` | `Rule` | `Adjoint Relation Gradient-Divergence` | `<grad u, p> = -<u, div p> on a grid with consistent boundary conditions (used in TV-regularised inverse problems and primal-dual algorithms)` |
| 674 | `e67658ed` | `Rule` | `Optical Flow Divergence` | `div w of the image flow measures expansion (looming); for approach along the optical axis to a fronto-parallel plane div w = 2/tau with tau the time to contact` |
| 675 | `67e6102d` | `Rule` | `Neural Transport Maps Jacobian` | `for T = nabla phi (Brenier map) the Monge-Ampere equation det(D**2 phi) = p_0/p_1(nabla phi) relates the Hessian determinant to the density ratio` |
| 676 | `c2c361f7` | `Rule` | `Brenier-Monge-Ampere Divergence Structure` | `det(D**2 phi) = (1/n) nabla . (cof(D**2 phi) nabla phi)` |
| 677 | `8fcb1a6b` | `Rule` | `Fokker-Planck Residual Loss` | `physics-informed loss E[(d p/dt + nabla . (f p) - (1/2) Delta (g**2 p))**2] for stochastic dynamics` |
| 678 | `0b9f0e5c` | `Rule` | `Reinforcement Learning Mass Flow` | `occupancy measure d_pi satisfies the flow conservation constraint sum_a d(s,a) = (1 - gamma) mu_0(s) + gamma sum_(s',a') P(s \| s',a') d(s',a') (divergence of state-action flow)` |
| 679 | `896e80d0` | `Rule` | `Network Flow Conservation` | `sum_(e out of v) f_e - sum_(e into v) f_e = b_v (graph divergence equals supply), the discrete form of nabla . f = source` |
| 680 | `da2787ef` | `Rule` | `==== FALLBACK AND APPROXIMATION METHODS` | `DIVERGENCE ====` |


#### P09.C02 Diagnosis, Method Selection And Cost Of Divergence Without A Closed Form  (leaves 681..692, 12 leaves)

| ord | key | kind | expression | method and law |
|---:|:---|:---|:---|:---|
| | | | **Field type** | |
| 681 | `29ac1634` | `Row` | `Analytic code F(x) of d inputs` | `automatic differentiation: div F = trace J exactly; cost d JVP passes (forward) or d VJP passes (reverse), or 1 pass with Hutchinson (unbiased, variance law in the Hutchinson entry); complex-step gives machine precision with d complex evaluations` |
| 682 | `67cb3893` | `Row` | `Samples on a structured grid` | `smooth and periodic -> Fourier (error decays like the field spectrum, N=16 gives 1.8e-7 and N=24 gives 9.7e-13 for exp(sin x) in the checked 1D derivative); smooth non-periodic -> Chebyshev or Fourier continuation; rough or shocked -> FV flux form or WENO, never pointwise high order` |
| 683 | `4dd3eff0` | `Row` | `Samples on scattered points or an unstructured mesh` | `Green-Gauss on cells (conservative, first order inexact on skewed meshes), weighted least-squares gradient rows (exact for linear fields on any mesh), RBF-FD or MLS (order set by polynomial degree), SPH with kernel-gradient correction` |
| 684 | `ecb0f98c` | `Row` | `Noisy samples` | `never difference directly: white noise of standard deviation sigma gives a central-difference noise of sigma/(sqrt(2)*h) per partial derivative, growing as h shrinks; use Savitzky-Golay, Tikhonov, TV, Kalman or a Gauss-theorem loop integral (flux averaging)` |
| 685 | `ce5b7253` | `Row` | `Field must satisfy div = 0` | `project (Helmholtz or Chorin), clean (GLM, Powell), or construct (curl of a potential, stream function, div-free kernels): the choice follows the Constraint entries below` |
| 686 | `f6cde358` | `Row` | `Field lives on a surface or manifold` | `surface divergence by tangential projection, closest-point extension, level-set band, or DEC: see Discrete Helmholtz-Hodge Decomposition and Quality, Convergence And Failure Modes Of DEC in the discrete vector calculus catalog` |
| | | | **Cost orders (d dimensions, N unknowns, n stencil points)** | |
| 687 | `8d0e286f` | `Row` | `Pointwise stencil` | `O(d*n) per point, memory O(1); compact Pade adds one tridiagonal solve per line, O(N) total` |
| 688 | `028e59ec` | `Row` | `Spectral on N^d grid` | `O(N^d log N) with FFT (3 transforms per field for gradient, 1 inverse per output)` |
| 689 | `19436f03` | `Row` | `Chebyshev dense matrix per line` | `O(N^2) per line, O(d*N^(d+1)) total; rounding error grows like N^2*eps for a first derivative` |
| 690 | `abf91515` | `Row` | `RBF-FD per node` | `build O(n^3) (dense local solve, n about 2*binom(p+d,d)), apply O(n)` |
| 691 | `021b9f27` | `Row` | `Helmholtz or Chorin projection` | `one Poisson solve: FFT/DCT O(N log N), multigrid O(N), preconditioned CG O(N^(1+1/d))` |
| 692 | `301f9372` | `Row` | `Hutchinson` | `M JVP or VJP passes, error ~ \|\|J_sym\|\|_F/sqrt(M)` |


#### P09.C03 Finite Difference Divergence On Structured Grids  (leaves 693..702, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 693 | `8f62d3ef` | `Rule` | `Central difference divergence order law: (F(x+h)-F(x-h))/(2h)` | `F' + (h**2/6)*F''' + O(h**4) per component; measured error ratio h=0.1 to h=0.05 is 4.00 for sin at x=1 (checked), so the divergence error is second order with constant sum_i (h_i**2/6)*d3F_i/dx_i3.` |
| 694 | `6f004726` | `Rule` | `Staggered (half-cell) difference divergence order law: (F(x+h/2)-F(x-h/2))/h` | `F' + (h**2/24)*F''' ; leading constant is 4 times smaller than the central difference of the same h (measured ratio central/staggered error 3.9985 at h=0.1, checked); the MAC divergence of face fluxes is therefore both more accurate and free of the 2h checkerboard null space.` |
| 695 | `d6ee3bd5` | `Rule` | `Fourth-order central divergence stencil` | `(F(-2h)-8F(-h)+8F(h)-F(2h))/(12h) with error (h**4/30)*F^(5); cost 4 reads per component; use when the field is smooth over 5 points and the grid has no boundary within 2 cells.` |
| 696 | `83fec4ac` | `Rule` | `Fourth-order staggered divergence stencil` | `(27*(F(h/2)-F(-h/2)) - (F(3h/2)-F(-3h/2)))/(24h) with error (3*h**4/640)*F^(5); the constant is smaller than the collocated fourth-order stencil by a factor 21 and the stencil has width 3 cells.` |
| 697 | `3c48c907` | `Rule` | `Compact Pade divergence (Lele)` | `(1/3)*f'(i-1)+f'(i)+(1/3)*f'(i+1) = (14/9)*(f(i+1)-f(i-1))/(2h) + (1/9)*(f(i+2)-f(i-2))/(4h) is sixth order; alpha=1/4,a=3/2,b=0 is the fourth-order scheme; cost one tridiagonal (periodic cyclic) solve per grid line, spectral-like resolution up to about 0.6*pi of the Nyquist wavenumber.` |
| 698 | `1f2c2843` | `Rule` | `One-sided boundary closures` | `a boundary divergence closure one order lower than the interior is allowed only if the interior is order p and the closure order is at least p-1 (global order p for hyperbolic problems, Gustafsson-Kreiss-Oliger, and p-2 for parabolic ones); otherwise use summation-by-parts closures with simultaneous approximation terms to keep energy stability.` |
| 699 | `9d38d6bb` | `Rule` | `Summation-by-parts divergence operator` | `D = H**(-1)*Q with H a positive diagonal norm and Q + Q**T = B (boundary matrix); discretely mimics integration by parts, so the discrete divergence theorem sum(H*D*F) = boundary flux holds exactly; interior order 2p with boundary order p (diagonal norm) or 2p-1 (block norm).` |
| 700 | `27f6f1f8` | `Rule` | `Collocated divergence checkerboard failure` | `central divergence with step 2h annihilates the mode (-1)**(i+j), so a pressure projection on a collocated grid with the 2h Laplacian decouples odd and even points; fix by the compact 5-point Laplacian (div of face-interpolated gradients), Rhie-Chow interpolation or the approximate projection.` |
| 701 | `d652942c` | `Rule` | `Floating-point optimum step of a divergence difference` | `total error of a central difference is eps*\|F\|/h + (h**2/6)*\|F'''\| with minimum at h = (3*eps*\|F\|/\|F'''\|)**(1/3), about 6e-6 relative in double giving 1e-11 accuracy: use complex-step or AD instead when F is evaluable by code.` |
| 702 | `608180f2` | `Rule` | `Non-uniform grid divergence with smooth stretching` | `map x = x(xi) with uniform xi, div = (1/x_xi)*dF/dxi ; keep smooth stretching ratio under 1.1 to 1.2 per cell since the leading error constant changes to (h_l*h_r/6)*F''' with a first-order term (h_r-h_l)/2*F'' for non-centred points.` |


#### P09.C04 Curvilinear, Metric And Conservation Forms  (leaves 703..707, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 703 | `787fbb8f` | `Rule` | `Strong conservation form of the divergence on a curvilinear grid` | `div F = (1/J)*sum_i d/dxi_i (J*grad(xi_i).F); the discrete metric terms must satisfy the metric identity sum_i d/dxi_i (J*grad(xi_i)) = 0 or a constant field acquires a spurious divergence of the size of the metric error.` |
| 704 | `e6c270cf` | `Rule` | `Geometric conservation law metric evaluation` | `compute the cofactors J*xi_x in the conservative curl form (Thomas-Lombard) so that the discrete identity holds to rounding for any grid; naive cross-product metrics break it on twisted grids in 3D; see Curvilinear And Non-Uniform Grids, Geometric Conservation Law in the discrete vector calculus catalog.` |
| 705 | `352be80c` | `Rule` | `Covariant versus contravariant components for the divergence` | `div F = (1/sqrt(g))*d(sqrt(g)*F^i)/dx^i uses the contravariant components F^i and metric determinant g; using physical components needs the scale factors h_i with div = (1/(h1 h2 h3))*sum d(h2 h3 F1)/du1; the coordinate singularity on an axis needs a staggered radial grid not containing r=0.` |
| 706 | `8e2b798a` | `Rule` | `Polar axis treatment` | `with cell-centred radial points the axis flux vanishes (area 0) so the divergence at the first ring uses (r_1/2 flux)/(r_1**2/2*dtheta-area), which is finite and second order; collocated r=0 points need special averaging and cause a time-step limit by the angular cell size.` |
| 707 | `9272b3f9` | `Rule` | `Cut-cell finite volume divergence` | `divergence from face fluxes weighted by open face area fractions needs flux redistribution or cell merging below volume fraction 0.5 to keep the explicit CFL; consistency drops to first order in cut cells but the global solution stays second order (Berger-Colella, Pember).` |


#### P09.C05 Finite Volume And Gauss-Theorem Evaluation  (leaves 708..716, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 708 | `ee9cab43` | `Rule` | `Finite volume Gauss divergence` | `div F ~ (1/V)*sum_f (F_f.n_f)*A_f exact for any F when F_f is the exact face-average flux, second order when F_f is the face-midpoint value of a field with smooth second derivative; the sum telescopes so total divergence over a region equals the boundary flux to rounding, which finite differences do not guarantee.` |
| 709 | `5fb00000` | `Rule` | `Green-Gauss cell gradient of the components (divergence needs only the trace)` | `grad phi ~ (1/V)*sum_f phi_f*S_f is exact for linear phi only when phi_f is linearly interpolated at true face centroids and the cell closes (sum S_f = 0); face interpolation by cell-centre average on skewed meshes is not second order (error proportional to skewness, can be first order or inconsistent).` |
| 710 | `c67aaaed` | `Rule` | `Weighted least-squares gradient for divergence` | `minimise sum_j w_j*(phi_j - phi_0 - g.(x_j-x_0))**2 with w_j = 1/\|x_j-x_0\|**q; exact for linear fields on any neighbour set with rank d, order 2 for the gradient with error O(h) on arbitrary stencils (second order on symmetric stencils); condition number grows with stencil anisotropy so use QR and scaled coordinates.` |
| 711 | `c82135be` | `Rule` | `Node-based Green-Gauss on dual cells` | `median-dual control volumes make the node gradient exact for linear fields on triangles and tetrahedra and equal to the P1 finite-element gradient average; cost one pass over edges, 2 flux updates per edge.` |
| 712 | `478f5459` | `Rule` | `Divergence on Voronoi meshes` | `the two-point flux uses (F_j-F_i)/\|x_j-x_i\| consistent only when the primal and Voronoi edges are orthogonal (Delaunay-Voronoi); for non-orthogonal meshes add the deferred-correction cross-diffusion term or use a multi-point stencil (MPFA) to avoid O(1) inconsistency.` |
| 713 | `578d2491` | `Rule` | `Flux limiting of divergence reconstructions` | `when F has jumps use the face flux from monotone reconstruction (MUSCL, WENO5 with order 5 smooth and 3 at critical points); the divergence is a conservative difference of numerical fluxes, convergent to the weak solution by Lax-Wendroff theorem if consistent and the scheme converges.` |
| 714 | `cd8694ae` | `Rule` | `Gauss-law flux evaluation by surface quadrature` | `a closed surface integral of F.n over a smooth periodic parameterisation converges geometrically with the trapezoid rule, and over triangles with Gauss-Dunavant rules of degree q at O(h**(q+1)) per triangle; the enclosed divergence integral is the exact volume integral for sampled fields only if F is continuous across the surface.` |
| 715 | `e0a4eeb4` | `Rule` | `Monte Carlo flux for noisy samples` | `estimate the enclosed divergence as flux through random points on a closed surface, error sigma/sqrt(M) with M points, reduced to O(M**(-1+eps)) by a lattice or Sobol rule on a smooth parameterisation; use as an independent check of a grid divergence field.` |
| 716 | `7ed2f232` | `Rule` | `Differentiation by integration (Lanczos)` | `the central derivative at 0 is f'(0) ~ (3/(2*h**3))*integral_{-h}^{h} t*f(t) dt with error O(h**2); for divergence apply per component or use the flux form over a ball.` |


#### P09.C06 Spectral, Chebyshev And Fourier Differentiation  (leaves 717..727, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 717 | `5e8b6969` | `Rule` | `Fourier divergence` | `div F = IFFT(i*k.F_hat) with Nyquist-mode derivative set to zero for odd order to keep the result real; for analytic F the error is O(rho**(-N)) (measured max error 4.3e-3 at N=8, 1.8e-7 at N=16, 9.7e-13 at N=24 for exp(sin x)); cost 1 forward plus 1 inverse per component and dimension.` |
| 718 | `b4c74070` | `Rule` | `Dealiasing of nonlinear divergence terms` | `the divergence of a quadratic flux u_i*u_j computed pseudo-spectrally aliases wavenumbers above 2N/3 unless the 2/3 truncation rule or 3/2 padding is used; padding by 3/2 costs a factor 3.4 in 2D and 3.4 times more memory in 3D relative to unpadded.` |
| 719 | `68d74f27` | `Rule` | `Gibbs failure of spectral divergence` | `a field with a jump gives O(1) oscillations and O(1) error in the divergence away from the jump (convergence only O(1/N) at distance); apply exponential filter sigma(eta)=exp(-alpha*eta**p) with alpha=36 for p of 8 to 16 or switch to WENO/FV.` |
| 720 | `85302aa0` | `Rule` | `Chebyshev differentiation matrix` | `D_ij = (c_i/c_j)*(-1)**(i+j)/(x_i-x_j) for i different j and D_ii = -sum_(j different i) D_ij (negative-sum trick, reduces rounding); error for analytic F decays like rho**(-N) with rho the Bernstein ellipse parameter; spectral radius N**2 so explicit stability needs dt = O(N**(-2)).` |
| 721 | `75592152` | `Rule` | `Chebyshev divergence rounding law` | `the first-derivative matrix has norm O(N**2) so eps-level data errors appear amplified to O(N**2*eps) (about 1e-12 for N=100); higher derivatives grow like N**(2m); use barycentric or negative-sum form and the recurrence on coefficients.` |
| 722 | `4ceacc47` | `Rule` | `Fourier continuation for non-periodic spectral divergence (FC-Gram, Bruno-Lyon)` | `extend F to a larger periodic interval by a precomputed blending of boundary Gram polynomials; accuracy O(h**(d-1)) with d matching points and cost O(N log N); alternative is Fourier extension with an oversampled least-squares frame (condition up to 1e16 yet accuracy stable by regularised SVD).` |
| 723 | `a9901d45` | `Rule` | `Legendre-Gauss-Lobatto spectral element divergence` | `tensor GLL points of degree p per element, differentiation matrix D with exactness for polynomials degree p; global conforming divergence through continuity of normal flux; error O(h**(min(p+1,s))) in H1-like norm for field smoothness s; use mass-lumped GLL for explicit schemes.` |
| 724 | `f13fd5bc` | `Rule` | `Radial basis function differentiation with global kernels` | `the divergence of an RBF interpolant sum(c_j*phi(\|x-x_j\|)) gives spectral accuracy for Gaussian or multiquadric kernels with shape parameter epsilon small, at the price of condition number up to 1e20; stable algorithms RBF-QR or Contour-Pade or the flat-limit polynomial limit restore accuracy.` |
| 725 | `d7fd7e25` | `Rule` | `RBF-FD divergence weights` | `for each node solve the local augmented system [Phi P; P**T 0][w;l] = [L phi; L p] with polyharmonic phi=r**3 (or r**5) plus polynomials of degree p; order O(h**(p+1-1)) = h**p for a first-order operator, stencil n about 2*binom(p+d,d) (p=3,d=2 gives n=20), cost O(n**3) per node setup; hyperviscosity needed in time-dependent problems for the spurious eigenvalues.` |
| 726 | `cf9f4b36` | `Rule` | `Moving least squares divergence` | `MLS fit of degree p with weight w(r/h) gives derivative error O(h**(p+1-1)) and is exact for polynomials of degree p, with cost one small (n by dim P) weighted solve per evaluation; derivatives of the shape functions must be computed from the full weighted normal equations, not by dropping the derivative of the moment matrix (inconsistent diffusion-derivative).` |
| 727 | `794948d6` | `Rule` | `Smoothed particle hydrodynamics divergence with gradient correction` | `difference form (div F)_i = sum_j V_j*(F_j-F_i).grad_i W_ij is exact for constant F but only O(h) consistent for linear F; multiplying grad W by the correction matrix L_i = (sum_j V_j*(x_j-x_i) tensor grad_i W_ij)**(-1) restores exactness for linear fields (Randles-Libersky); symmetric form needed for momentum conservation.` |


#### P09.C07 Automatic Differentiation And Stochastic Divergence Estimators  (leaves 728..739, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 728 | `2e603c77` | `Rule` | `Exact divergence by forward mode` | `div F(x) = sum_i d F_i/dx_i computed from d JVPs with seed e_i extracting the diagonal J_ii; cost d times the cost of F, memory 2 times; best for d under about 8 or when J is sparse with a small chromatic number.` |
| 729 | `6234a86c` | `Rule` | `Exact divergence by reverse mode` | `d VJPs with seed e_i extracts rows of J then the diagonal; cost d*(3 to 5 times cost of F) with tape memory O(cost of F); preferable when F has fewer outputs than inputs, which is not the case here, so forward mode is usually cheaper for divergence (square Jacobian, forward-over-nothing).` |
| 730 | `f20bb7fe` | `Rule` | `Hutchinson divergence estimator` | `div F = E_z[z.(J z)] for E[z z**T]=I; with Rademacher z the variance is 2*(\|\|J_sym\|\|_F**2 - sum_i J_ii**2) and with Gaussian z it is 2*\|\|J_sym\|\|_F**2, J_sym=(J+J**T)/2 (checked: measured variance 16.35 over 4e4 draws against 16.51 predicted for a random 6 by 6 matrix); one JVP or VJP per sample.` |
| 731 | `00153995` | `Rule` | `Hutchinson standard error and sample count` | `error ~ sqrt(2)*\|\|J_sym\|\|_F/sqrt(M) so relative accuracy delta needs M ~ 2*\|\|J_sym\|\|_F**2/(delta*\|div F\|)**2; the estimator is hopeless when div F is much smaller than \|\|J\|\|_F (nearly solenoidal fields) since the variance does not shrink with div F.` |
| 732 | `fb1e0fe3` | `Rule` | `Hutchinson variance reduction by diagonal control variate` | `using Rademacher already kills the diagonal term; subtracting a cheap Jacobian-trace model div_hat (low-rank, finite difference on a coarse set) and estimating only the residual divergence gives variance 2*\|\|(J-J_hat)_sym\|\|_F**2.` |
| 733 | `c1230329` | `Rule` | `Hutch++ divergence estimator` | `sketch k=m/3 columns S (Gaussian), QR Q=orth(J S), exact trace on the range tr(Q**T J Q) plus Hutchinson on the deflated residual (I-QQ**T) J (I-QQ**T); for PSD J_sym error eps*tr with O(1/eps) products instead of Hutchinson's O(1/eps**2) (Meyer-Musco-Musco-Woodruff); for indefinite divergence Jacobians the bound is in terms of \|\|J_sym - J_k\|\|_F, still beneficial when the spectrum decays.` |
| 734 | `f8706387` | `Rule` | `XTrace and Na-Hutch++ variants` | `leave-one-out exchangeable sketch (XTrace, Epperly-Tropp-Webber) gives an unbiased estimator with the Hutch++ rate using the same m products and improved constants, costing m JVP plus O(m**2*d) flops for the reconstruction.` |
| 735 | `bac23db7` | `Rule` | `Structured exact trace by coloured probing` | `if J has bandwidth b (stencil local or autoregressive structure), a distance-b colouring with c colours needs only c JVPs with probe vectors the sum of the colour indicators to give the exact divergence, since cross terms vanish; for lower-triangular Jacobians (autoregressive flows) 1 pass of a masked network gives the diagonal exactly.` |
| 736 | `28263db1` | `Rule` | `Stein-lemma divergence from function values only` | `E[z.F(x+sigma z)] = sigma*E[div F(x+sigma z)] for z Gaussian, so a gradient-free unbiased estimate of the Gaussian-smoothed divergence needs M evaluations of F (error ~ \|\|F\|\|/(sigma*sqrt(M))); antithetic pairs z, -z halve the leading error when F is smooth.` |
| 737 | `d768f2ba` | `Rule` | `Directional finite-difference version of Hutchinson` | `(z.(F(x+h*z)-F(x-h*z)))/(2h) with Rademacher z replaces the JVP by a central difference when no AD is available, with bias O(h**2*third-derivative) and noise in ratio eps/h.` |
| 738 | `ba9a1a00` | `Rule` | `Taylor-mode or complex-step divergence` | `complex-step F(x+i*h*e_k) with h=1e-20 gives J_kk to machine precision (Im part divided by h), so div F costs d complex evaluations with no subtractive cancellation; requires an analytic code path (no abs, comparison on complex values, conjugation).` |
| 739 | `4a327bce` | `Rule` | `Jacobian sparsity colouring for divergence` | `for sparse J (PDE stencil), CPR colouring with c colours gives the full J in c JVPs, c about the stencil size (5 for 2D, 7 for 3D standard cross), cutting d JVPs to c; star colouring exploits symmetry (J_sym) and requires fewer colours than distance-2.` |


#### P09.C08 Divergence Of Neural And Learned Fields  (leaves 740..747, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 740 | `af458a37` | `Rule` | `Autodiff divergence of an implicit neural field F_theta(x)` | `sum_i d F_i/dx_i via d JVPs or Hutchinson (continuous normalising flows use 1 VJP with Rademacher noise per ODE step, FFJORD, variance as above); exact divergence needs a network with structured Jacobian (triangular or low-rank plus diagonal) to cost 1 pass.` |
| 741 | `e77b4e2b` | `Rule` | `Divergence-free by construction: in 2D u = (d psi/dy, -d psi/dx) from a scalar network psi, in 3D u = curl A_theta (gauge freedom A` | `A + grad lambda) so div u = 0 holds to the AD precision (rounding of second derivatives, around 1e-7 in float32), independent of training loss.` |
| 742 | `a6e3e326` | `Rule` | `Soft div loss (physics-informed constraint) failure mode` | `penalising \|\|div F_theta\|\|_2**2 on collocation points does not bound div between points nor in the L-infinity norm; convergence rate of the true residual depends on the network smoothness and sampling; validate on a denser independent grid.` |
| 743 | `c670d41b` | `Rule` | `Spectral bias of coordinate networks for derivatives` | `ReLU networks have a piecewise-constant gradient, so the divergence is a measure and AD gives wrong (zero or constant) values; use smooth activations (SIREN sine, softplus, GELU) and Sobolev training with derivative data to bound the derivative error.` |
| 744 | `fc5c271e` | `Rule` | `Fourier neural operator divergence` | `a field represented on a grid with FFT layers gives the divergence by the spectral formula with the layer truncation modes; the learned operator error in L2 does not bound the derivative error; check with the spectral energy of the high-wavenumber residual.` |
| 745 | `dd7124f7` | `Rule` | `Divergence-free kernel interpolation (matrix-valued RBF)` | `K_df = (Delta*I - grad grad**T) phi(r) gives divergence-free interpolants of scattered vector data (Narcowich-Ward), curl-free uses -grad grad**T phi; interpolant exact div-free everywhere, native-space error O(h**(m)) for a kernel of smoothness m, condition number of the dense Gram matrix O(N**3) cost and ill-conditioning like a scalar kernel.` |
| 746 | `046c516d` | `Rule` | `Divergence-free Gaussian process regression` | `place a GP on a potential or use K_df of the squared exponential kernel; posterior mean and variance of div F is exactly zero, and the predictive derivative covariance is the second derivative of the kernel, cost O(N**3 d**3) dense or O(N*d) with inducing points.` |
| 747 | `663ac02c` | `Rule` | `Divergence-free wavelet bases` | `the divergence of the Lemarie-Rieusset (or Urban) wavelets is again a biorthogonal wavelet, so the projection onto solenoidal fields is a coefficient filter with O(N) cost and nearly diagonal compression of a smooth field.` |


#### P09.C09 Noisy And Scattered Data: Regularised Divergence  (leaves 748..759, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 748 | `e96df9e1` | `Rule` | `Savitzky-Golay derivative filter for divergence components` | `local polynomial fit of degree k over 2m+1 points, first-derivative weights for k=2 or 3 are w_j = j/sum_i i**2 = 3*j/(m*(m+1)*(2*m+1)), derivative = sum_j w_j*f_j/h; noise standard deviation sigma*sqrt(3/(m*(m+1)*(2*m+1)))/h; for m=2 the weights are (-2,-1,0,1,2)/10; bias O(h**k m**k f^(k+1)).` |
| 749 | `1dd51a35` | `Rule` | `Savitzky-Golay order and window choice` | `derivative bias grows like (m*h)**k*\|f^(k+1)\|/(k+1)! while noise falls like m**(-3/2); choose m near (sigma/(h*\|f^(k+1)\|))**(2/(2*k+3)) by cross-validation; polynomial degree 3 for the first derivative is as good as degree 2 for the same window in noise but removes the leading odd-order bias.` |
| 750 | `53bd9f4b` | `Rule` | `Tikhonov-regularised differentiation of noisy components` | `minimise \|\|A u - f\|\|**2 + alpha*\|\|L u\|\|**2 with A integration, L = d/dx or d**2/dx**2; alpha by L-curve, generalised cross-validation or discrepancy principle alpha with \|\|A u - f\|\| = delta*sqrt(n); gives error O(delta**(1/2)) for the first derivative when u'' is bounded (the optimal rate for this smoothness).` |
| 751 | `7a6e334b` | `Rule` | `Total-variation regularised differentiation (Chartrand)` | `minimise \|\|A u - f\|\|**2 + alpha*TV(u) with lagged diffusivity or ADMM, keeps jumps of the derivative (piecewise-smooth divergence such as a shock-bounded source); cost O(N) per iteration with tridiagonal solves, 20 to 50 iterations; staircasing of u is the failure mode.` |
| 752 | `4d5dee32` | `Rule` | `Kalman-smoother differentiation` | `model the component as an integrated random walk (state (x, x'), process noise q), Rauch-Tung-Striebel smoother gives x' with variance from the Riccati recursion; equal to a cubic smoothing spline with smoothing parameter q/sigma**2; cost O(N) and works on irregular time samples.` |
| 753 | `76123461` | `Rule` | `Smoothing spline derivative` | `minimise sum (f_i-s(x_i))**2 + lam*int s''**2 gives a cubic spline with O(N) banded solve; the derivative has error O(h**(1/2)) pointwise bound at the optimal lam (L2 rate n**(-2/5) for the function and n**(-1/5) for the first derivative for a class with two derivatives, m=2), automatic lam by generalised cross-validation.` |
| 754 | `fa4eea3f` | `Rule` | `Wavelet thresholded divergence` | `transform each component with wavelets of vanishing moments above the derivative order, soft threshold at sigma*sqrt(2*ln N) (universal), differentiate in the wavelet basis; adaptive to local regularity with near minimax rate N**(-(s-1)/(2*s+1)); costs O(N).` |
| 755 | `a344a976` | `Rule` | `Divergence from noisy velocity by flux averaging` | `average the Gauss-theorem flux over a box of side L instead of differencing; noise of the divergence estimate ~ sigma/(L*sqrt(number of boundary samples)) falls with L while bias grows as L**2*(nabla**2 div)/24; choose L from a bias-variance table before any pointwise differencing.` |
| 756 | `283d9ea3` | `Rule` | `Gaussian-process or kriging divergence for scattered noisy samples` | `GP derivative posterior uses cov(F_i, dF_j/dx_j) = d k/dx; divergence mean = sum_i d/dx_i of the posterior mean, with hyperparameters by marginal likelihood; cost O(N**3) or O(N*m**2) with m inducing points; the kernel must be smooth (squared exponential or Matern with smoothness above 2).` |
| 757 | `749478e1` | `Rule` | `Mollified or weak divergence of discontinuous data` | `for BV fields the divergence is a measure; evaluate integral of div F against a smooth test function psi as -integral F.grad psi (weak form), which needs no pointwise derivative and converges at the quadrature order of the integral; singular part carries the jump [F.n] across surfaces (Rankine-Hugoniot).` |
| 758 | `55176b7d` | `Rule` | `Divergence from particle or point-cloud velocity` | `build a kernel density estimate and use div(rho u) = continuity residual, or Voronoi cell volume change rate: (d V_i/dt)/V_i = div u at particle i exactly in the Lagrangian cell, error from the tessellation tracking, cost O(N log N) per frame.` |
| 759 | `7683bad8` | `Rule` | `Divergence and compressibility from experimental PIV planes` | `only du/dx + dv/dy is measured in the plane; use mass conservation integrated across the plane (stereo PIV w_z) or assume incompressibility to estimate dw/dz = -(du/dx + dv/dy) as a quality check on the data; random error of du/dx is about sigma_u/(h*sqrt(2)) for central differences.` |


#### P09.C10 Enforcing Divergence-Free Constraints  (leaves 760..776, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 760 | `50058828` | `Rule` | `Chorin projection (exact on a MAC grid)` | `u* from the momentum step, solve D G p = D u*/dt with D the discrete divergence and G = -D**T, then u = u* - dt*G p; the new divergence is the Poisson residual (machine precision for a direct solve, tolerance tol of the iterative one); cost one Poisson solve per step.` |
| 761 | `d242a8c1` | `Rule` | `Approximate projection on collocated grids (Almgren-Bell-Colella-Howell-Welcome)` | `the Poisson operator is the compact L = D_face G_face, but the collocated gradient is applied afterwards, so div of the final cell-centred field is O(h**2)*(third derivative) rather than rounding; the projection is not idempotent and not a true orthogonal projection, which causes mild numerical dissipation.` |
| 762 | `afe3fcb0` | `Rule` | `Projection boundary conditions` | `the Neumann problem for the pressure has compatibility sum(div u*)*V = boundary flux; with outflow boundary the solvability is automatic, with closed domains remove the mean (null space of the singular Poisson matrix) and keep the solution up to a constant.` |
| 763 | `5aae17bb` | `Rule` | `Pressure-correction splitting error (Chorin vs rotational incremental form, Timmermans-Minev-van de Vosse)` | `the standard non-incremental projection is first order in time with a numerical pressure boundary layer; the incremental rotational form is second order for velocity and improves the pressure to about O(dt**(3/2)) in L2.` |
| 764 | `b860cbfb` | `Rule` | `Grad-div stabilisation` | `add gamma*(div u, div v) with gamma about 1 to the Stokes or Navier-Stokes weak form (Olshanskii-Reusken); reduces the discrete divergence error of non-conforming pairs (Taylor-Hood) by a factor growing with gamma and improves pressure robustness while worsening the linear-system conditioning like gamma.` |
| 765 | `ec94e71c` | `Rule` | `Scott-Vogelius and divergence-conforming pairs` | `Raviart-Thomas or BDM with discontinuous pressure yields exactly div-free discrete velocity (div V_h = Q_h by the commuting diagram, polynomial degree k to k-1), with divergence-conforming DG (Cockburn-Kanschat-Schotzau) adding upwind tangential jumps for the viscous term.` |
| 766 | `1c6002c6` | `Rule` | `Pressure-robust reconstruction (Linke)` | `apply an H(div)-conforming reconstruction operator to the test functions of the right-hand side (BDM reconstruct), making the velocity error independent of the pressure norm and of the Reynolds number 1/nu; one reconstruct per step, local cost O(p**d) per cell.` |
| 767 | `7f98161a` | `Rule` | `Divergence cleaning in MHD with projection (Brackbill-Barnes)` | `solve L phi = div B each step, B = B - grad phi; exact to the tolerance and conservation of momentum is lost since the magnetic energy is changed; cost one Poisson solve per step.` |
| 768 | `d7678ac1` | `Rule` | `Hyperbolic divergence cleaning (GLM-Dedner)` | `dB/dt + grad psi = 0 and d psi/dt + c_h**2*div B = -(c_h**2/c_p**2)*psi with c_h the largest wave speed and c_p**2 = c_r*c_h with the common choice c_r = 0.18; divergence errors are transported at speed c_h and damped at rate c_h**2/c_p**2; costs one extra scalar field and a CFL-limited wave speed.` |
| 769 | `721e21f2` | `Rule` | `Powell eight-wave source terms for divergence` | `add -div B*(0, B, u, u.B) to the induction and energy equations so div B errors are advected with the flow; non-conservative (violates exact momentum conservation of order the div B error) but stable and very cheap, zero extra fields.` |
| 770 | `1228ea2d` | `Rule` | `Constrained transport (Evans-Hawley)` | `store the magnetic flux density on faces and the electric field on edges; B update B_f -= dt*(oint E.dl)/A makes the discrete divergence of B a sum of cancelling edge terms, so div B stays at the initial value to rounding; upwind CT (Gardiner-Stone) averages Godunov face fluxes to edge EMFs with a second order accurate mix.` |
| 771 | `41cd98fe` | `Rule` | `Staggered Yee update as constrained transport` | `the Yee curl-curl update leaves the discrete divergence of B unchanged for any dt, and charge-conserving current deposition (Villasenor-Buneman, Esirkepov) keeps div E = rho/eps0 for all steps; non-conserving deposition requires a Marder correction.` |
| 772 | `262ca08c` | `Rule` | `Marder divergence correction` | `add d*grad(div E - rho/eps0) to the E update, equivalent to diffusing the Gauss-law error epsilon with coefficient d; explicit stability needs d*dt <= h**2/(2*dim); multiple passes per step (3 to 5) suffice for PIC.` |
| 773 | `a74b9610` | `Rule` | `Divergence-free initialisation by stream function or vector potential` | `u = curl A on a staggered mesh with A on edges gives div u = 0 to rounding by the discrete identity div curl = 0 (Whitney 1-form edges, 2-form faces); in 2D u = (psi_y, -psi_x) at faces using node values of psi.` |
| 774 | `4d97b2c8` | `Rule` | `Divergence-free procedural turbulence (curl noise, Bridson)` | `u = curl of vector noise potential, boundary-modulated by the ramp function of the distance to obstacles so that u.n = 0; exactly div-free analytically and with compatible finite differences to rounding; cost 1 curl per sample.` |
| 775 | `6c7af955` | `Rule` | `Divergence-free interpolation on a MAC grid` | `interpolate face fluxes with the Raviart-Thomas (Whitney) basis, which gives piecewise-linear normal components and exact div-free interpolation of a div-free discrete field, while bilinear component interpolation does not preserve div = 0.` |
| 776 | `32a4e2dd` | `Rule` | `Augmented Lagrangian (Uzawa) for strict incompressibility` | `iterate u_(k+1) solving (A + r*B**T B) u = f + r*B**T B u_k - B**T p_k, then p_(k+1) = p_k - r*B u_(k+1); the divergence residual contracts faster for larger r (a factor of order nu/(nu+r) per iteration), at the price of worse conditioning of A + r*B**T B.` |


#### P09.C11 Helmholtz-Hodge And Potential-Based Divergence Splitting Numerics  (leaves 777..786, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 777 | `07326b9b` | `Rule` | `Periodic Helmholtz projection by FFT` | `P u_hat(k) = u_hat - k*(k.u_hat)/\|k\|**2 for k different 0; the post-projection spectral divergence is round-off (maximum 2.9e-14 on a 16 by 16 random periodic field, checked); the mean mode k=0 is kept; cost 2*d FFTs.` |
| 778 | `8c97540d` | `Rule` | `Nyquist handling in projection` | `set the Nyquist component of the projected field and its wavenumber derivative to zero (or use symmetric wavenumber 0 at k=N/2) so that the real field has an exactly zero discrete divergence and the projection is a true real projection.` |
| 779 | `37c546e7` | `Rule` | `Poisson solve for the scalar potential on a bounded box (Neumann or Dirichlet)` | `L phi = div u with DCT-I or DST by separability costs O(N log N); multigrid O(N) with red-black Gauss-Seidel smoothing and convergence factor about 0.1 per V-cycle; conjugate gradients with incomplete Cholesky preconditioning O(N**(1+1/d)).` |
| 780 | `14e4cecf` | `Rule` | `Natural Helmholtz-Hodge decomposition on bounded domains (Bhatia-Norgard-Pascucci-Bremer)` | `u = grad D + curl R + h with boundary conditions n.curl R = 0 on the boundary, tangential flux zero for D, harmonic remainder h; computed by two Poisson problems and a least-squares projection for h; uniqueness requires the boundary condition choice.` |
| 781 | `7b85b392` | `Rule` | `Vector-potential recovery in 3D (u div-free to A)` | `solve curl curl A = curl u with Coulomb gauge div A = 0 by the three-component Poisson (-Delta A = omega) on periodic boxes or with the tree-cotree gauge (set A=0 on the edges of a spanning tree) on edge-element meshes; Biot-Savart integral direct cost O(N**2) or O(N) with FMM.` |
| 782 | `ef85633b` | `Rule` | `Biot-Savart from vorticity (field reconstruction)` | `u(x) = (1/(4*pi))*integral omega(y) x (x-y)/\|x-y\|**3 dy; the regularised kernel K_delta = (1/4pi) (x-y)/(\|x-y\|**2+delta**2)**(3/2) gives error O(delta**2) smoothing plus O((h/delta)**m) quadrature, converging when delta = h**q with q<1 (Beale-Majda); cost with FMM O(N), treecode O(N log N).` |
| 783 | `428d7448` | `Rule` | `Vortex blob divergence consistency` | `blob velocity fields u = sum Gamma_j*K_delta(x-x_j) are exactly div-free (K is a curl) for any set of weights; the fidelity of omega = curl u needs gamma_j*(blob overlap) controlled so that the smoothed vorticity interpolation error O((h/delta)**m + delta**p) holds, redistribute or remesh particles periodically.` |
| 784 | `07585a09` | `Rule` | `Fast multipole for div-free reconstruction` | `far-field truncated multipole with p terms has relative error about theta**(p+1) with theta the opening angle (about 0.5 for p=8 giving 1e-3 to 1e-4 in 3D), cost O(N) and the potential-derived velocity is exactly div-free by differentiating a potential expansion.` |
| 785 | `dd263764` | `Rule` | `Helmholtz decomposition on triangular meshes` | `solve L phi = div_V u (cotangent Laplacian, vertex area) and L_dual psi = curl_dual u, remainder harmonic; both are Poisson problems of O(N) with multigrid; see Edge Flows, Curl And Helmholtz Decomposition On Clique Complexes and Discrete Helmholtz-Hodge Decomposition in the discrete vector calculus catalog.` |
| 786 | `d6e40d8a` | `Rule` | `Divergence-free projection by least-squares (mass-conserving interpolation, Sherman)` | `minimise int \|u - u0\|**2 subject to div u = 0 by Lagrange multiplier lambda with Laplace(lambda) = -div u0; used for wind-field and ocean-flow adjustment; one Poisson solve and one gradient, which makes the corrected field the L2-nearest div-free field.` |


#### P09.C12 Finite Element Recovery Of Divergence And Error Estimation  (leaves 787..793, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 787 | `55d27201` | `Rule` | `H(div) recovery commuting identity` | `for Raviart-Thomas RT_k (or BDM_(k+1)) the divergence maps onto discontinuous P_k exactly (div V_h = W_h), so the finite element divergence is the L2 projection of div u with order k+1 and no recovery needed (Arnold-Falk-Winther); see Spaces P_r Lambda^k And P_r^- Lambda^k (Arnold-Falk-Winther) in the discrete catalog.` |
| 788 | `afd02936` | `Rule` | `Superconvergent patch recovery (Zienkiewicz-Zhu SPR)` | `least-squares fit of a polynomial of the same degree as the element to the Gauss-point (superconvergent) values over each nodal patch; recovered gradient (and divergence by summation) converges at O(h**(p+1)) on uniform meshes versus O(h**p) raw, constant effectivity of the error estimator tends to 1; fails near boundaries and on very irregular meshes.` |
| 789 | `3d038dbf` | `Rule` | `Zienkiewicz-Zhu error estimator effectivity` | `eta = \|\|sigma* - sigma_h\|\| with sigma* recovered; effectivity index theta = eta/\|\|e\|\| tends to 1 under superconvergence, 0.9 to 1.2 typical on smooth problems, drops below 0.5 on singular problems without graded meshes.` |
| 790 | `352d913e` | `Rule` | `Equilibrated flux recovery (Prager-Synge, Braess-Schoberl)` | `construct a div-conforming flux sigma* with div sigma* = f in each element, then \|\|grad(u-u_h)\|\| <= \|\|sigma* + grad u_h\|\| guaranteed (constant free) with local patchwise mixed problems; cost O(N) with small patches of size n_patch.` |
| 791 | `ad8634ca` | `Rule` | `Recovery by averaging (Clement or nodal averaging) of divergence of non-conforming fields` | `nodal average of element divergences is O(h) at nodes for P1 elements, O(h**2) superconvergent only on symmetric (parallelogram) patches.` |
| 792 | `5706802f` | `Rule` | `Residual a posteriori divergence estimator` | `eta_K**2 = h_K**2*\|\|f - div(sigma_h)\|\|**2 + sum_(edges) h_e*\|\|[sigma_h.n]\|\|**2, reliable and efficient up to mesh-independent constants for H(div) problems; used for adaptive refinement with Dorfler marking theta about 0.5.` |
| 793 | `a518031f` | `Rule` | `Div recovery with Nedelec edge elements` | `curl N_k = RT_k, so in 3D a div-free flux u = curl A_h is exactly div-free in the space of RT faces (div curl = 0 as an identity of the exact sequence), and the local divergence error of u_h arises only from the nonconformity of the data.` |


#### P09.C13 Surfaces, Level Sets And Manifolds  (leaves 794..799, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 794 | `3d26b4ff` | `Rule` | `Surface divergence by tangential projection` | `div_Gamma F = tr((I - n n**T)*grad F) = div F - n.(grad F) n for a field extended off the surface; the extension is irrelevant when F is tangent only and the normal is smooth; error is the normal-derivative term n.(dF/dn) if F is extended with non-constant normal behaviour.` |
| 795 | `fb54d7bb` | `Rule` | `Closest point method for divergence on a surface` | `extend F constantly in the normal direction by F(cp(x)), compute the divergence with standard finite differences in a band of half-width of order (p+2)*h*sqrt(d)/2 for Lagrange interpolation degree p and interpolate; high-order accuracy with Lagrange interpolation of degree p; vector fields need the rotation of components at the closest point.` |
| 796 | `77eb5681` | `Rule` | `Level-set surface divergence` | `with signed distance phi, normal n = grad phi/\|grad phi\| and P = I - n n**T, evaluate div_Gamma by finite differences on the narrow band; accuracy O(h**2) away from the medial axis and degrades at curvature radius below 2h; cost O(N_band).` |
| 797 | `eee5f547` | `Rule` | `Surface finite element divergence` | `tangential vector fields in Raviart-Thomas elements transported by the contravariant Piola map on a flat triangulation approximating Gamma: geometric consistency error O(h**2) with piecewise linear surfaces plus the discretisation error; the divergence theorem on closed surfaces integral div_Gamma F dA = 0 holds exactly for tangent fields.` |
| 798 | `13f14262` | `Rule` | `Discrete exterior calculus divergence on triangle meshes` | `divergence as the dual boundary of the star of 1-cochains, vertex value = (1/A_v)*sum over incident edges of (cotan weight form flux); exact discrete Stokes holds for any mesh, convergence only for regular or Delaunay meshes; see Hodge Star, Codifferential And Laplace-de Rham Operator and Convergence Results, Obstructions And Counterexamples in the discrete vector calculus catalog.` |
| 799 | `ca854b76` | `Rule` | `Spherical divergence with spectral harmonics` | `expand the vector field in vector spherical harmonics (or the pair (div, vorticity) scalar potentials), div = -Laplace_S Psi with spectral accuracy in degree L; transform cost O(L**3) per field with fast transforms and the pole singularity avoided by the double-Fourier-sphere method.` |


#### P09.C14 Diagnostics, Error Laws And Failure Modes  (leaves 800..807, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 800 | `2fd7ed3f` | `Rule` | `Divergence residual norms` | `report \|\|div u_h\|\|_(L2), \|\|div u_h\|\|_(L inf) and the flux closure error max over random cells of \|sum_f u.n A\|/(V*\|u\|/h); exact conservation shows the closure error at the rounding level (1e-15 relative), second order schemes show 1e-3 at h=0.1.` |
| 801 | `1411bdb0` | `Rule` | `Convergence order from a grid sequence (Richardson)` | `p ~ log2(e_h/e_(h/2)) and extrapolated divergence d_h + (d_h-d_(2h))/(2**p-1); grid convergence index GCI = 1.25*\|d_(h/2)-d_h\|/(2**p-1)/\|d_(h/2)\| gives a 95 percent bound for three grids with safety factor 1.25.` |
| 802 | `e5b7058c` | `Rule` | `Test of div curl = 0` | `compute div(curl A) for random A; compatible staggered or mimetic operators give 1e-16, collocated central stencils give exactly 0 only on periodic uniform grids, FD on curvilinear grids give O(h**2) metric error unless the GCL form is used.` |
| 803 | `fca4f06f` | `Rule` | `Test for hidden nonzero mean flux` | `sum over the periodic domain of the divergence must be exactly 0 for any periodic field; a nonzero sum signals an inconsistent boundary closure or dropped metric terms.` |
| 804 | `30739b0f` | `Rule` | `Pre-asymptotic failure at under-resolved fields` | `central divergence of sin(k*x) has relative error (k*h)**2/6 so error 1 percent at 10 points per wavelength and 50 percent at 3.5 points per wavelength, where the spectral and compact schemes are 1e-4 and 1e-3 respectively; a mode with k*h above pi/2 for the central stencil gives amplitude below 64 percent.` |
| 805 | `92e253e6` | `Rule` | `Modified wavenumber table` | `central difference k_eff*h = sin(k*h), staggered k_eff*h = 2*sin(k*h/2), fourth-order central = (4/3)*sin(k*h) - (1/6)*sin(2*k*h), Lele sixth-order Pade k_eff*h = (a*sin(k*h) + (b/2)*sin(2*k*h))/(1 + 2*alpha*cos(k*h)); see Fourier Symbols And Modified Wavenumbers Of Grid Operators in the discrete catalog.` |
| 806 | `98d67506` | `Rule` | `Interval or certified check of a div-free claim` | `with rational or interval arithmetic evaluate div F symbolically at test points and the Lipschitz bound of div F on a box; to certify \|div F\|<tol on a box use a Taylor model of order 2 with remainder bound, cost grows exponentially with dimension d.` |
| 807 | `9990687a` | `Rule` | `Two-method comparison rule` | `compare spectral and finite-volume divergence on the same data; difference larger than the estimated truncation error of the cheaper method signals under-resolution or a discontinuity; an agreement to the cheaper method's predicted error is the acceptance test.` |


#### P09.C15 Fluid, Electromagnetic And Transport Uses Of Computed Divergence  (leaves 808..818, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 808 | `8485e49f` | `Rule` | `Compressibility and dilatation from data` | `the dilatation Theta = div u of a measured or simulated flow identifies compression regions (large negative values) and shocklets; evaluate it with the conservative FV divergence and use the Ducros switch s = Theta**2/(Theta**2+omega**2+1e-30) to blend central and upwind fluxes.` |
| 809 | `6d859734` | `Rule` | `Continuity residual as a data-quality diagnostic` | `for incompressible data the RMS of div u divided by the RMS of \|grad u\| (dimensionless) should be below the PIV random error level of about sigma_u/(h*\|grad u\|*sqrt(2)); values of order 1 flag registration or out-of-plane errors.` |
| 810 | `1f8d9e2c` | `Rule` | `Mass-conserving interpolation from scattered wind or ocean data` | `minimise the L2 distance to the observations subject to div u = 0 with boundary flux constraints (Sasaki variational adjustment), one Poisson solve with Neumann data, residual divergence at the Poisson tolerance; the adjustment size gives the quality indicator.` |
| 811 | `0723f0dd` | `Rule` | `Gauss-law charge from computed fields` | `Q_enc = eps0*integral div E dV = eps0*closed-surface flux; with a charge-conserving staggered scheme the discrete Gauss law holds to rounding for all t if it holds initially, and the error from other schemes grows linearly in time and is measured by max\|div E - rho/eps0\|.` |
| 812 | `96c926fb` | `Rule` | `Electrostatic field of scattered charges without grids` | `direct sum div E = rho/eps0 is trivial, but solving E = -grad phi by P3M or particle-mesh gives E with force error O(h**2) (CIC) and O(h**4) for TSC with Ewald splitting; cost O(N log N); the divergence of the mesh-interpolated field differs from rho by the assignment error.` |
| 813 | `528301e9` | `Rule` | `Divergence of the Poynting vector and energy balance check` | `sum over cells (div S) + d u/dt + J.E must vanish to O(dt**2, h**2) for a second-order Yee scheme and to rounding for the discrete Poynting theorem of the staggered leapfrog; use as an invariant monitor.` |
| 814 | `98127686` | `Rule` | `Kinematic mass conservation on the free surface` | `depth-averaged continuity d h/dt + div(h u) = 0 with well-balanced hydrostatic reconstruction (Audusse) that preserves the lake at rest to rounding while the plain flux difference creates a divergence of order g*h*(bed slope error).` |
| 815 | `36afb242` | `Rule` | `Lagrangian transport from div u` | `the Jacobian of the flow map obeys d ln J/dt = div u along trajectories, so the volume change of a material region is computed by integrating div u along the path (error from the ODE integrator, order 4 with RK4) or by the determinant of the flow-map gradient; the two agree to the interpolation error and test incompressibility.` |
| 816 | `e224f7ff` | `Rule` | `Particle-in-cell divergence of the current` | `charge continuity d rho/dt + div J = 0 requires J deposited from the particle displacement across cell faces (Esirkepov second order or Umeda zigzag) and holds to rounding at the face level, while J = q*v*S interpolation violates it at small but accumulating levels, corrected by Marder.` |
| 817 | `11d5ceae` | `Rule` | `Smoothed-particle divergence of velocity for density` | `the continuity density d rho_i/dt = rho_i*sum_j V_j*(u_i-u_j).grad_i W_ij needs the symmetric pair form for mass conservation; consistency O(h**2) after kernel normalisation Shepard filtering every 20 to 30 steps removes the density noise.` |
| 818 | `387360a5` | `Rule` | `Smoothed-particle hyperbolic divergence cleaning` | `the GLM cleaning of Dedner extended to SPH uses a scalar psi on particles with the SPH divergence of B and damping time scale tau = h/(sigma*c_h); constrained versions (Tricco-Price) conserve the energy of the magnetic field better than Powell source terms.` |


#### P09.C16 Further Numerical Variants And Failure Cases  (leaves 819..831, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 819 | `e031a89f` | `Rule` | `Dispersion-relation-preserving (DRP) divergence stencil (Tam-Webb)` | `choose the coefficients of a seven-point central stencil to minimise integral \|k_eff*h - k*h\|**2 over (0, 1.1) instead of maximising the Taylor order; gives 4th order formal accuracy with resolution of about 5 points per wavelength at 0.4 percent error; coefficients a1..a3 = 0.77088238, -0.16670590, 0.02084314 (standard; unchecked here).` |
| 820 | `6fff7f39` | `Rule` | `Optimised compact scheme with spectral filtering (Visbal-Gaitonde)` | `sixth-order compact divergence plus a tridiagonal filter alpha_f*(f_(i-1)+f_(i+1)) + f_i with alpha_f in (-0.5, 0.5) (0.45 typical) applied every step to remove grid-to-grid oscillations without noticeable damping below k*h of 0.5*pi.` |
| 821 | `9fad54aa` | `Rule` | `Weighted essentially non-oscillatory (WENO5) numerical flux divergence` | `smooth data order 5, drop to order 3 at a critical point (WENO-Z restores order 5) and 1 at a shock; cost about 3 times a linear 5th-order flux due to the smoothness indicators; the divergence is the conservative flux difference, F(i+1/2)-F(i-1/2) over h.` |
| 822 | `0a653463` | `Rule` | `Discontinuous Galerkin divergence in an element` | `modal basis degree p with weak form of div and numerical flux on faces gives hp-convergence O(h**(p+1)) for L2 and cost O(p**(d+1)) per element for sum-factorisation tensor elements; the local divergence is not continuous across faces, which matters for post-processing.` |
| 823 | `0d7e7666` | `Rule` | `Residual distribution or flux-vector splitting derivative on hexahedral cells with the face-averaged Gauss form` | `use Gauss-quadrature face points of order higher than the polynomial degree to avoid aliasing in the product of metric and flux (under-integration instabilities in SEM and DG).` |
| 824 | `4469f24f` | `Rule` | `Rounding structure of the FV divergence on very different cells` | `summing six face fluxes of magnitude F_big with a difference of order epsilon_rel yields absolute rounding error of order 6*eps*F_big/V, so for nearly uniform fields subtract a reference value F_0 from all faces first (exactly cancelling sum(S_f) = 0) to eliminate the bias.` |
| 825 | `5eeb993a` | `Rule` | `Failure of the pointwise divergence on non-smooth coefficients` | `a field F = k(x)*grad u with a jump in k has a continuous normal flux but a discontinuous grad u, so the pointwise divergence of the interpolated gradient is wrong near the jump; use harmonic averages of k at faces for the flux (second order in the sense of the flux).` |
| 826 | `92c813aa` | `Rule` | `Adaptive mesh refinement divergence at coarse-fine boundaries` | `the flux matching (reflux) step makes the composite divergence conservative; without it a spurious source of order (h_c-h_f)/h_c times the flux appears at the interface (Berger-Colella reflux).` |
| 827 | `3e81dbd2` | `Rule` | `Tensor-product low-rank compression of the divergence on high-dimensional data (d above 4)` | `represent F in tensor-train format with ranks r; derivative in each direction acts on one core at cost O(d*n*r**2), so the divergence rank is at most 2r, and rounding with SVD truncation threshold eps controls error to eps*\|\|F\|\|.` |
| 828 | `f081b38a` | `Rule` | `Sparse-grid divergence` | `on a sparse grid of level n with combination technique, the first derivative converges at O(h_n**2*log(1/h_n)**(d-1)) for mixed second derivatives of bounded variation, with N ~ h_n**(-1)*log(1/h_n)**(d-1) points instead of h**(-d); divergence evaluation costs O(N*d).` |
| 829 | `3706451d` | `Rule` | `Differentiation in the frequency domain for irregular samples (NUFFT)` | `non-uniform FFT of type 1 and 2 with kernel width w gives the Fourier divergence of scattered data with relative error about 10**(-w+1) and cost O(N log N + M*w**d); accuracy depends on the oversampling factor 2 and on the data being band-limited.` |
| 830 | `86c7c89e` | `Rule` | `Stability of the Fourier divergence for aliased input: if the field has content above N/2 the computed divergence has aliased modes folded to low k with the wrong sign for odd derivatives (k` | `k - N), error of the order of the field amplitude in these modes times k*h, not small.` |
| 831 | `5316a6e8` | `Rule` | `Tolerance policy in the divergence fallback ladder` | `use the exact AD or symbolic divergence if F is available as code, the structured FV or spectral divergence if sampled, a regularised estimator if noisy (Savitzky-Golay with m chosen by the bias-variance rule), a Gauss-flux average for discontinuous data, and verify any result by the two-method comparison and the flux closure check of the diagnostics chapter.` |


# 17. REGENERATION
Rebuild `.vdiv` from `divergence.md` whenever the embedded SHA-256 (§16.3) changes.
