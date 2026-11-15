# DISCRETE VECTOR CALCULUS TREE CONTAINER — `DvcTree` (`$std::tree::dvc`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-vector-calculus.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dvc` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1017 entries** of [`discrete-vector-calculus.md`](./discrete-vector-calculus.md) (176 table rows + 841 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16381..E16388` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"discrete vector calculus: grid, graph and complex operators, Hodge theory and fallbacks"*

```mermaid
flowchart LR
    CAT["discrete-vector-calculus.md<br/>(1017 entries)"] --> BLD["DvcTreeBuilder"] --> V[".vdvc (mmap, CRC32C)"] --> TREE["DvcTree"] --> EMIT["DvcEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **14 Parts**, **104 Chapters**, **130 Groups**, **1017 Leaves** (841 rules + 176 rows), **249 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **19410 B (~19.0 KiB)**; Cold (Tier 4) = 16N: 16272 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DvcLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DvcBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DvcLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdvc` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DvcEpochGuard`); `.vdvc` magic `"VDVC"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16381..E16388`)
```vetra
$struct: $state_dvctree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dvctree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dvctree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dvctree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dvctree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dvctree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dvctree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dvc_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dvctree_empty;
    $transition: ($from <- &$state_dvctree_empty,          $to <- &$state_dvctree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dvctree_ingesting; }
    $transition: ($from <- &$state_dvctree_ingesting,      $to <- &$state_dvctree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dvctree_canonicalizing; }
    $transition: ($from <- &$state_dvctree_canonicalizing, $to <- &$state_dvctree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dvctree_phf_building; }
    $transition: ($from <- &$state_dvctree_phf_building,   $to <- &$state_dvctree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dvctree_frozen_ready; }
    $transition: ($from <- &$state_dvctree_empty,          $to <- &$state_dvctree_mmap_readonly,  $guard <- (vdvc_opened == true))            { $current_state <- &$state_dvctree_mmap_readonly; }
    $transition: ($from <- &$state_dvctree_mmap_readonly,  $to <- &$state_dvctree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dvctree_corrupted; }
}
$struct: DvcRuleNotFound        { u32 code <- 16381u; str error_id <- "E16381"; str head; str message; }
$struct: DvcOutsideValidity     { u32 code <- 16382u; str error_id <- "E16382"; u32 leaf; str validity_note; str message; }
$struct: DvcCatalogCorruptError { u32 code <- 16388u; str error_id <- "E16388"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DvcLeafHot, DvcBranchRecord, DvcLeafCold,
               $state_dvctree_empty, $state_dvctree_ingesting, $state_dvctree_canonicalizing, $state_dvctree_phf_building, $state_dvctree_frozen_ready, $state_dvctree_mmap_readonly, $state_dvctree_corrupted,
               DvcRuleNotFound, DvcOutsideValidity, DvcCatalogCorruptError },
    $stmac:  { dvc_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-vector-calculus.md`](./discrete-vector-calculus.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **STRUCTURED GRIDS: COLLOCATED AND STAGGERED OPERATORS** | 0 | 75 | 75 |
| P01.C01 | Grid Conventions and Basic Operators | 0 | 10 | 10 |
| P01.C02 | Collocated Central Operators: Exact Identities And Failure Modes | 10 | 20 | 10 |
| P01.C03 | Staggered (MAC) Grid: Operators And Adjointness | 20 | 35 | 15 |
| P01.C04 | Cubical Complex View Of The Grid (DEC On A Uniform Grid) | 35 | 43 | 8 |
| P01.C05 | Yee Scheme And Discrete Maxwell Equations | 43 | 53 | 10 |
| P01.C06 | Fourier Symbols And Modified Wavenumbers Of Grid Operators (theta_j = h*k_j) | 53 | 67 | 14 |
| P01.C07 | Cubical Torus Computed Data (Exact Rank And Eigenvalue Checks) | 67 | 75 | 8 |
| **P02** | **GRAPH CALCULUS: INCIDENCE, GRADIENT, DIVERGENCE, CURL AND CUT-CYCLE SPACES** | 75 | 151 | 76 |
| P02.C01 | Definitions On An Oriented Weighted Graph | 75 | 91 | 16 |
| P02.C02 | Identities And Integral Theorems On Graphs | 91 | 107 | 16 |
| P02.C03 | Edge Flows, Curl And Helmholtz Decomposition On Clique Complexes | 107 | 121 | 14 |
| P02.C04 | Isoperimetric Inequalities And Cheeger Theory On Graphs (Calculus Form) | 121 | 145 | 24 |
| P02.C05 | Nonlinear Graph Calculus: p-Laplacian, Total Variation And Eikonal | 145 | 151 | 6 |
| **P03** | **SIMPLICIAL AND CELL COMPLEXES: CHAINS, COCHAINS AND HODGE THEORY** | 151 | 207 | 56 |
| P03.C01 | Simplicial Complexes, Chains And Boundary Operators | 151 | 174 | 23 |
| P03.C02 | Computed Hodge Data Of Named Complexes (Exact Ranks, Jacobi Eigenvalues To 1e-13) | 174 | 190 | 16 |
| P03.C03 | Cup Product, Cell Complexes And Duality At Cochain Level | 190 | 207 | 17 |
| **P04** | **DISCRETE EXTERIOR CALCULUS ON SIMPLICIAL MESHES** | 207 | 267 | 60 |
| P04.C01 | Primal And Dual Complexes | 207 | 217 | 10 |
| P04.C02 | Hodge Star, Codifferential And Laplace-de Rham Operator | 217 | 232 | 15 |
| P04.C03 | Triangle Cotangent And Dual Share Table (Computed, h-Free) | 232 | 243 | 11 |
| P04.C04 | Wedge Product, Interior Product, Flat And Sharp, Lie Derivative | 243 | 259 | 16 |
| P04.C05 | Quality, Convergence And Failure Modes Of DEC | 259 | 267 | 8 |
| **P05** | **WHITNEY FORMS AND FINITE ELEMENT EXTERIOR CALCULUS** | 267 | 339 | 72 |
| P05.C01 | Barycentric Coordinates And Simplex Integrals | 267 | 276 | 9 |
| P05.C02 | Whitney Forms (Definition And Properties) | 276 | 289 | 13 |
| P05.C03 | Local Matrices (Exact, Rational) | 289 | 298 | 9 |
| P05.C04 | Spaces P_r Lambda^k And P_r^- Lambda^k (Arnold-Falk-Winther) | 298 | 310 | 12 |
| P05.C05 | Dimension Tables For n = 2 And n = 3 (r = 1, 2, 3, 4, 5, Exact) | 310 | 324 | 14 |
| P05.C06 | Finite Element Exterior Calculus Theory | 324 | 339 | 15 |
| **P06** | **MIMETIC AND COMPATIBLE DISCRETISATIONS** | 339 | 378 | 39 |
| P06.C01 | Principles Of Mimetic Discretisation | 339 | 356 | 17 |
| P06.C02 | Mimetic Finite Differences On Staggered 1D Grids (Castillo-Grone Second Order) | 356 | 363 | 7 |
| P06.C03 | Compatible Spectral And Isogeometric Complexes | 363 | 371 | 8 |
| P06.C04 | Mimetic Boundary And Consistency Table (Exact Rational Checks, N = 6, h = 1/6) | 371 | 378 | 7 |
| **P07** | **COTANGENT LAPLACIAN AND MESH OPERATORS** | 378 | 439 | 61 |
| P07.C01 | Cotangent Formula And Equivalent Derivations | 378 | 391 | 13 |
| P07.C02 | Mass Matrices And Vertex Areas | 391 | 401 | 10 |
| P07.C03 | Mean Curvature, Fairing And Flows | 401 | 408 | 7 |
| P07.C04 | Delaunay Triangulations, Positivity And Intrinsic Delaunay | 408 | 421 | 13 |
| P07.C05 | Convergence Results, Obstructions And Counterexamples | 421 | 430 | 9 |
| P07.C06 | Applications Of The Cotan Laplacian | 430 | 439 | 9 |
| **P08** | **DISCRETE CURVATURE** | 439 | 505 | 66 |
| P08.C01 | Angle Defect And Discrete Gauss-Bonnet | 439 | 450 | 11 |
| P08.C02 | Regular And Semiregular Polyhedra (Exact Defects) | 450 | 470 | 20 |
| P08.C03 | Mean Curvature Of Polyhedra, Steiner Formula And Dihedral Estimates | 470 | 481 | 11 |
| P08.C04 | Curves, Polygons And Total Curvature | 481 | 488 | 7 |
| P08.C05 | Regge Calculus (Curvature On Simplicial Manifolds) | 488 | 495 | 7 |
| P08.C06 | Curvature Of Graphs And Discrete Spaces | 495 | 505 | 10 |
| **P09** | **DISCRETE IDENTITIES, GREEN IDENTITIES AND HELMHOLTZ-HODGE DECOMPOSITION** | 505 | 558 | 53 |
| P09.C01 | Exactness Of The Fundamental Identities And Conditions | 505 | 518 | 13 |
| P09.C02 | Discrete Green And Stokes Identities | 518 | 526 | 8 |
| P09.C03 | Discrete Helmholtz-Hodge Decomposition | 526 | 541 | 15 |
| P09.C04 | Vector Calculus Identities And Their Discrete Status | 541 | 558 | 17 |
| **P10** | **NETWORKS, TRANSPORT, IMAGES, FLUIDS AND VECTOR FIELDS ON MESHES** | 558 | 600 | 42 |
| P10.C01 | Electrical Networks, Response Matrices And Kron Reduction | 558 | 571 | 13 |
| P10.C02 | Optimal Transport And Flows On Graphs | 571 | 577 | 6 |
| P10.C03 | Image Gradient Operators And Total Variation On Grids | 577 | 585 | 8 |
| P10.C04 | Fluids, Projection Methods And Geophysical Grids | 585 | 594 | 9 |
| P10.C05 | Vector Field Design And Connections On Meshes | 594 | 600 | 6 |
| **P11** | **CURVILINEAR GRIDS, GRAPH SPECTRAL FACTS, TOPOLOGY OF MESHES AND HOMOLOGY COMPUTATIONS** | 600 | 732 | 132 |
| P11.C01 | Curvilinear And Non-Uniform Grids, Geometric Conservation Law | 600 | 613 | 13 |
| P11.C02 | Spectral Facts About Graph Laplacians (Calculus Form) | 613 | 624 | 11 |
| P11.C03 | Planar Graphs, Duality And Cycle Bases | 624 | 630 | 6 |
| P11.C04 | Chip-Firing And The Critical Group | 630 | 635 | 5 |
| P11.C05 | Subdivision, Links, Stars And Surface Combinatorics | 635 | 644 | 9 |
| P11.C06 | Integral Homology And Smith Normal Form Examples (Exact) | 644 | 650 | 6 |
| P11.C07 | Persistent Homology And Persistent Laplacians | 650 | 658 | 8 |
| P11.C08 | Tetrahedral Cotangent Formula And Three-Dimensional Mesh Operators | 658 | 669 | 11 |
| P11.C09 | Anisotropic And Tensor-Weighted Laplacians | 669 | 674 | 5 |
| P11.C10 | Edge Elements, Maxwell And Hodge Problems | 674 | 685 | 11 |
| P11.C11 | Spectral Tables Of Hodge Laplacians On Named Graphs (Computed, Edge Laplacian B**T B Without Triangles) | 685 | 693 | 8 |
| P11.C12 | Cotangent Laplacian Spectra Of Icosphere Meshes And Torus Closed Forms (Computed) | 693 | 700 | 7 |
| P11.C13 | Triangulated Torus Closed Forms And Computed Spectra | 700 | 703 | 3 |
| P11.C14 | Betti Numbers Of Clique Complexes Of Named Graphs (Exact) | 703 | 717 | 14 |
| P11.C15 | Bilinear And Cubical Elements On The Unit Square (Exact Local Matrices) | 717 | 721 | 4 |
| P11.C16 | Polyhedra, Volumes And Discrete Green's Theorem | 721 | 727 | 6 |
| P11.C17 | Circle Packings And Discrete Conformal Structures | 727 | 732 | 5 |
| **P12** | **LATTICE GAUGE THEORY, DIRAC-KAEHLER OPERATORS AND HIGHER-DIMENSIONAL SPECTRAL CRITERIA** | 732 | 847 | 115 |
| P12.C01 | Lattice Gauge Theory As Discrete Exterior Calculus (U(1)) | 732 | 741 | 9 |
| P12.C02 | Dirac-Kaehler And Staggered Fermions | 741 | 745 | 4 |
| P12.C03 | Local-To-Global Spectral Criteria And Higher Matrix-Tree Theorems | 745 | 752 | 7 |
| P12.C04 | Operator Dictionary For Triangle And Tetrahedron Meshes | 752 | 763 | 11 |
| P12.C05 | Conventions Cross-Walk Of Vector Calculus And Exterior Calculus | 763 | 777 | 14 |
| P12.C06 | Simplex Geometry Formulas For Duals And Stars (All Checked On Random Triangles And Tetrahedra) | 777 | 788 | 11 |
| P12.C07 | Discrete Maximum Principle, Positivity And Time Stepping | 788 | 795 | 7 |
| P12.C08 | Relative Complexes, Boundary Conditions And Dirichlet-Neumann Harmonic Fields (Computed) | 795 | 804 | 9 |
| P12.C09 | Magnetic Laplacians, Local Coefficients And Twisted Cohomology | 804 | 812 | 8 |
| P12.C10 | Eigenvalue Bounds And Integrality For Hodge Laplacians Of Complexes | 812 | 819 | 7 |
| P12.C11 | Flow Decomposition And Circulation Theory | 819 | 824 | 5 |
| P12.C12 | Verified Spectral Pairing Examples (Nonzero Spectrum Of L_1 Equals Nonzero L_0 Plus Nonzero L_2 Without Harmonic Edge Flows) | 824 | 831 | 7 |
| P12.C13 | Refinement And Counting Rules For Meshes | 831 | 838 | 7 |
| P12.C14 | Total Variation And Level Sets On Meshes | 838 | 843 | 5 |
| P12.C15 | Nonuniform Rectangular Grids In Exterior Calculus | 843 | 847 | 4 |
| **P13** | **RANDOM TREES, REFERENCE SPECTRA, LATTICE OPERATORS, GEOMETRY PROCESSING AND POLYGONAL MESHES** | 847 | 906 | 59 |
| P13.C01 | Random Spanning Trees, Gaussian Free Field And Determinantal Structure | 847 | 855 | 8 |
| P13.C02 | Continuous Reference Spectra For Convergence Checks | 855 | 863 | 8 |
| P13.C03 | Regular Triangular And Honeycomb Lattice Operators | 863 | 868 | 5 |
| P13.C04 | Geometry Processing Applications Of The Cotangent Laplacian | 868 | 876 | 8 |
| P13.C05 | Operators On Polygonal And Polyhedral Meshes | 876 | 882 | 6 |
| P13.C06 | Cotangent Laplacian Spectra Of Platonic Triangulations (Computed, Unit Circumsphere) | 882 | 887 | 5 |
| P13.C07 | Cubical Torus Spectra From The Closed Form (Exact Multiplicities Of Lambda(m) = 4*sum sin(pi*m_j/N)**2) | 887 | 892 | 5 |
| P13.C08 | Wedge Product On A Single Triangle (Antisymmetrised Cup, Exact) | 892 | 896 | 4 |
| P13.C09 | Discrete Morse Theory Of Vertex Functions On Triangulated Surfaces (Banchoff) | 896 | 901 | 5 |
| P13.C10 | Whitney Reconstruction Of Vector Fields (Flat And Sharp On A Triangle) | 901 | 906 | 5 |
| **P14** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE VECTOR CALCULUS** | 906 | 1017 | 111 |
| P14.C01 | Diagnosis And Method Selection For Hodge And Mesh-Operator Problems | 906 | 913 | 7 |
| P14.C02 | Mesh Repair For Positive Cotangent Weights | 913 | 928 | 15 |
| P14.C03 | Mimetic Corrections When Exact Compatibility Is Unavailable | 928 | 940 | 12 |
| P14.C04 | Solvers For Edge And Hodge Systems (Hiptmair Smoother, Auxiliary Space And Algebraic Multigrid) | 940 | 958 | 18 |
| P14.C05 | Direct, FFT And Structured Solvers | 958 | 965 | 7 |
| P14.C06 | Stochastic And Randomized Spectral Methods For Hodge Laplacians | 965 | 976 | 11 |
| P14.C07 | Eigenproblem Methods For Hodge Laplacians | 976 | 986 | 10 |
| P14.C08 | Cohomology Generators, Gauge Fixing And Topological Corrections | 986 | 994 | 8 |
| P14.C09 | Extrapolation, Error Control And Certification | 994 | 1004 | 10 |
| P14.C10 | Approximation By Simpler Functions And Learned Operators | 1004 | 1010 | 6 |
| P14.C11 | Standard Routine Descriptions And Failure Cases | 1010 | 1017 | 7 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-vector-calculus.md`, 1433 lines, SHA-256 `43c168873c15e8683da20fdba15103efd990c147e489a49f00ed6703a737e149` |
| Table rows parsed | 176 |
| Rule lines parsed | 841 |
| **Leaves emitted below** | **1017** |
| Source pipe-lines accounted for | 249 = 176 rows + 841 rule rows + 16 header rows + 16 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1017 of 1017 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — STRUCTURED GRIDS: COLLOCATED AND STAGGERED OPERATORS  (leaves 0..74)


#### P01.C01 Grid Conventions and Basic Operators  (leaves 0..9, 10 leaves)

> Scope: Discrete vector calculus: gradient, divergence, curl and Laplacian on structured grids (collocated central and staggered MAC/Yee layouts, exact identities, checkerboard modes, Fourier symbols, cubical complexes, Yee/Maxwell stability), on graphs (oriented incidence matrices, graph gradient, divergence, curl, Laplacian, cut and cycle spaces, Green identities, co-area formula, edge Hodge decomposition, Cheeger and isoperimetric inequalities, spanning trees, p-Laplacians), on simplicial and cell complexes (chains, cochains, boundary and coboundary, Euler characteristic, Betti numbers over fields, Hodge Laplacians with computed spectra, cup product, discrete Morse theory), discrete exterior calculus (primal and circumcentric dual complexes, diagonal Hodge star, codifferential, Laplace-de Rham, wedge, interior product, flat and sharp, discrete Stokes theorem), Whitney forms and finite element exterior calculus (barycentric forms, local mass and stiffness matrices, spaces P_r Lambda^k and P_r^- Lambda^k with dimension tables, Hilbert complexes, Hodge-Laplace problems, Nedelec, Raviart-Thomas, BDM), mimetic and compatible discretisations (mimetic finite differences, support operators, covolume, compatible spectral and isogeometric complexes), the cotangent Laplacian and mesh operators (cotan formula, mass matrices, Voronoi and mixed areas, mean curvature normal, Delaunay and intrinsic Delaunay, convergence and counterexamples, other discrete Laplacians, heat method), discrete curvature (angle defect, discrete Gauss-Bonnet, polyhedra tables, dihedral mean curvature and Steiner formula, Regge calculus, normal cycle, Forman and Ollivier curvature), discrete identities (div curl = 0, curl grad = 0 with exactness conditions), discrete Green identities and discrete Helmholtz-Hodge decomposition with computed examples, applications, and a final part of fallback and approximation methods (intrinsic Delaunay repair of cotan weights, mimetic corrections, Hiptmair-Xu and algebraic multigrid for Hodge solves, stochastic and randomized spectral methods, tree-cotree gauges, error control).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `a75ef056` | `Rule` | `Uniform Periodic Grid` | `nodes x_m = h*m (m in Z_N**d, h = L/N) with shift operators (E_i u)(m) = u(m + e_i); every operator below is a polynomial in the commuting shifts E_1..E_d, so all identities that follow from commutativity (div curl = 0, curl grad = 0, curl curl = grad div - Laplacian) hold exactly` |
| 1 | `d8410017` | `Rule` | `Forward Backward And Central Differences` | `D_i^+ = (E_i - 1)/h, D_i^- = (1 - E_i**(-1))/h, D_i^c = (E_i - E_i**(-1))/(2*h) = (D_i^+ + D_i^-)/2 with Fourier symbols (e**(i*theta) - 1)/h, (1 - e**(-i*theta))/h, i*sin(theta)/h (theta = h*k_i); see the finite-difference catalogue for stencils and orders` |
| 2 | `b5b6e50d` | `Rule` | `Collocated Gradient` | `(grad_h u) = (D_1^c u, ..., D_d^c u) at the nodes, second order, symbol i*sin(theta_j)/h in component j; the symbol vanishes at theta_j = 0 and theta_j = pi` |
| 3 | `cecfcadf` | `Rule` | `Collocated Divergence` | `(div_h w) = sum_(j=1..d) D_j^c w_j, second order, symbol i*sum_j sin(theta_j)*w_j_hat/h` |
| 4 | `76a13477` | `Rule` | `Collocated Curl In 3D` | `(curl_h w)_1 = D_2^c w_3 - D_3^c w_2, (curl_h w)_2 = D_3^c w_1 - D_1^c w_3, (curl_h w)_3 = D_1^c w_2 - D_2^c w_1, second order, symbol i/h * (sin(theta) x w_hat) with sin(theta) = (sin(theta_1), sin(theta_2), sin(theta_3))` |
| 5 | `9368b8e6` | `Rule` | `Scalar Curl In 2D` | `for w = (w_1, w_2) the scalar curl is D_1^c w_2 - D_2^c w_1 and the rotated gradient of a stream function psi is (D_2^c psi, -D_1^c psi) (so that the divergence of the rotated gradient is D_1^c D_2^c psi - D_2^c D_1^c psi = 0)` |
| 6 | `be4dfcae` | `Rule` | `Staggered (MAC) Layout In 2D` | `scalars (pressure) at cell centres (i + 1/2, j + 1/2)*h, the first velocity component at the centres of vertical faces (i, j + 1/2)*h, the second component at the centres of horizontal faces (i + 1/2, j)*h, and scalar vorticity at the vertices (i, j)*h (Harlow-Welch marker-and-cell layout)` |
| 7 | `f2bcf99b` | `Rule` | `Staggered Layout In 3D` | `pressure at cell centres, velocity component j at the centres of the faces normal to e_j (unknown count 3*N**3 on the periodic grid), vorticity components at the edge midpoints, so that vorticity and velocity are related by a curl from faces to edges` |
| 8 | `2b0f3e75` | `Rule` | `Edge Face Cell Counts On The Periodic Cubical Grid` | `N**d cells of dimension k times C(d,k) orientations, so d = 3 has N**3 vertices, 3*N**3 edges, 3*N**3 faces and N**3 cubes (Euler characteristic 1 - 3 + 3 - 1 = 0 as for the 3-torus)` |
| 9 | `92053284` | `Rule` | `Convention Of This Catalogue` | `gradient is the transpose of the signed incidence matrix (grad f)(e) = f(head) - f(tail), divergence is minus the incidence matrix (net outflow), curl is the signed face-edge incidence, and the Laplacian L = -div grad is positive semidefinite (the continuous Laplacian is -L scaled by h**(-2))` |


#### P01.C02 Collocated Central Operators: Exact Identities And Failure Modes  (leaves 10..19, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 10 | `62c2a096` | `Rule` | `Discrete Div Curl Is Zero (Collocated)` | `div_h curl_h w = 0 exactly for every periodic grid function w in 3D because the three central differences commute (each term D_i D_j w_k appears twice with opposite signs); checked exactly in integer arithmetic for the 2D rotated gradient on a 5 x 5 periodic grid` |
| 11 | `1cf551c9` | `Rule` | `Discrete Curl Grad Is Zero (Collocated)` | `curl_h grad_h u = 0 exactly for the same reason (D_i D_j u - D_j D_i u = 0); the identities hold for any set of commuting difference operators, central or not, and are lost when the operators do not commute (variable-coefficient grids, one-sided boundary closures, curvilinear metrics)` |
| 12 | `33ad6c13` | `Rule` | `Discrete Vector Identity curl curl` | `curl_h curl_h w = grad_h div_h w - (sum_j (D_j^c)**2) w componentwise exactly, with (D_j^c)**2 the wide second difference (E_j**2 - 2 + E_j**(-2))/(4*h**2) of symbol -sin(theta_j)**2/h**2` |
| 13 | `6ac6792a` | `Rule` | `Wide Versus Compact Laplacian` | `div_h grad_h = sum_j (D_j^c)**2 uses the stencil [1, 0, -2, 0, 1]/(4*h**2) per direction (spacing 2h, so the 2d + 1 point star at distance 2h) with symbol -sum_j sin(theta_j)**2/h**2, whereas the compact Laplacian (D_j^+ D_j^-) has symbol -4*sum_j sin(theta_j/2)**2/h**2; the ratio per direction is cos(theta_j/2)**2` |
| 14 | `22575795` | `Rule` | `Odd-Even Decoupling (Checkerboard)` | `the central derivative on the periodic grid with N even has a two-dimensional kernel (the constants and the alternating mode (-1)**m; rank 6 for N = 8) and the 2D central gradient has a four-dimensional kernel for even N (rank 32 of 36 for N = 6; verified by exact rank), so the wide Poisson operator div_h grad_h has 2**d null modes and pressure checkerboards are invisible to it` |
| 15 | `69fa6da9` | `Rule` | `Odd N Has No Checkerboard Mode` | `for N odd the periodic central derivative has a one-dimensional kernel (constants only; rank 8 for N = 9), so decoupling needs even N or Dirichlet-type boundaries` |
| 16 | `e39d6ca3` | `Rule` | `Pressure Decoupling Consequence` | `a collocated pressure-velocity scheme with central gradient and central divergence admits spurious pressure modes with zero discrete gradient and zero residual; remedies are staggering, Rhie-Chow momentum interpolation, or stabilised (Brezzi-Pitkaranta) pressure terms` |
| 17 | `4bbecef9` | `Rule` | `Rhie-Chow Interpolation` | `replacing the face value of the central pressure gradient by the compact face difference adds the third-difference term (compact face gradient minus the average of the two nodal central gradients equals -(p_(i+2) - 3*p_(i+1) + 3*p_i - p_(i-1))/(4*h), verified algebraically), turning the wide Laplacian symbol -sin(theta)**2/h**2 into the compact one -4*sin(theta/2)**2/h**2 and removing the theta = pi null mode` |
| 18 | `534c5a10` | `Rule` | `Approximate Projection (Almgren-Bell-Szymczak)` | `projecting a collocated velocity with the wide operator div_h grad_h makes div_h u = 0 to rounding (about 1e-13 on a 16 x 16 periodic test field) but leaves the compact cell-centred divergence nonzero (computed maximum 22.7 for N = 8 and 8.2 for N = 16 on a smooth field of amplitude about 6, decreasing under refinement), unlike an exact staggered projection` |
| 19 | `b32ef835` | `Rule` | `Boundary Closures Break The Identities` | `replacing central differences near a boundary by one-sided stencils makes the difference operators non-commuting, so div curl is only O(h**p) at boundary nodes; compatible boundary closures (mimetic or SBP, see the mimetic part) are required to keep exactness` |


#### P01.C03 Staggered (MAC) Grid: Operators And Adjointness  (leaves 20..34, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 20 | `51d6eb3a` | `Rule` | `MAC Divergence` | `(D w) at the cell (i + 1/2, j + 1/2) is (u_(i+1,j+1/2) - u_(i,j+1/2))/h + (v_(i+1/2,j+1) - v_(i+1/2,j))/h, the net face flux divided by the cell volume (compact, second order, symbol i*(2/h)*sin(theta_j/2)*e**(i*theta_j/2) per direction)` |
| 21 | `27807a98` | `Rule` | `MAC Gradient` | `(G p) at the vertical face (i, j + 1/2) is (p_(i+1/2,j+1/2) - p_(i-1/2,j+1/2))/h and analogously for the horizontal faces; second order, compact (cell-to-face differences)` |
| 22 | `8cfe96c0` | `Rule` | `MAC Adjointness` | `G = -D**T when velocity and pressure unknowns carry the same weight h**d (all face and cell volumes equal on a uniform grid); this is the discrete form of integration by parts, sum_cells p*(D w) = -sum_faces (G p).w, verified through the incidence matrices of the cubical torus` |
| 23 | `517699cd` | `Rule` | `MAC Laplacian` | `D G is the compact 2d + 1 point Laplacian (stencil [1, -2, 1]/h**2 per direction, symbol -4*sum_j sin(theta_j/2)**2/h**2) and is symmetric negative semidefinite with one-dimensional nullspace (constants) on the periodic grid` |
| 24 | `af8a6295` | `Rule` | `MAC Has No Checkerboard Null Modes` | `because G is a compact cell-to-face difference its kernel on the periodic grid is spanned by constants only, so the pressure Poisson equation D G p = D w determines p up to a constant (contrast with the wide collocated operator)` |
| 25 | `38c8ddcd` | `Rule` | `MAC Compatibility Condition` | `D G p = f is solvable on the periodic or fully Neumann grid iff sum_cells f = 0 (the range of D G is the orthogonal complement of the constants); for a divergence right-hand side D w this holds automatically on a closed domain because the sum of net face fluxes over all cells is zero` |
| 26 | `b1ac331f` | `Rule` | `Exact Staggered Projection` | `for any face field w solve D G p = D w and set w_new = w - G p; then D w_new = 0 exactly (to the accuracy of the linear solve), the projection P = I - G (D G)**(-1) D is the orthogonal projector in the face inner product onto ker D (checked exactly on the 3 x 3 periodic cubical torus: dimensions 8 for gradients, 8 for curls, 2 harmonic)` |
| 27 | `6418713a` | `Rule` | `Staggered Curl For Stream Function` | `u = (psi_(i,j+1) - psi_(i,j))/h on vertical faces and v = -(psi_(i+1,j) - psi_(i,j))/h on horizontal faces give D w = 0 exactly for any vertex-centred psi (discrete div curl = 0 with vertex-to-face curl)` |
| 28 | `991bcfb7` | `Rule` | `Staggered Curl In 3D` | `the curl maps edge circulation unknowns (tangential components at edge midpoints) to face flux unknowns and is the transpose of the face-to-edge operator used for the vorticity transport; curl grad = 0 and div curl = 0 hold exactly with cell-face-edge-vertex incidence structure` |
| 29 | `5e5ff3eb` | `Rule` | `Vorticity Streamfunction Dimension Count` | `on the 2D periodic MAC torus the face-velocity space has dimension 2*N**2 = (N**2 - 1) gradient dimensions + (N**2 - 1) curl dimensions + 2 harmonic dimensions (constant mean flows), verified exactly for N = 3 (18 = 8 + 8 + 2)` |
| 30 | `d71c3233` | `Rule` | `Harmonic Part Of A Periodic Face Field` | `the L2 projection of a periodic face field onto the harmonic subspace is its mean per direction (verified on the 3 x 3 torus: constant per direction), so mean flow is untouched by any projection` |
| 31 | `49a748d7` | `Rule` | `Boundary Conditions On MAC` | `for no-penetration walls the normal velocity faces on the boundary are known, the pressure gradient on those faces is not needed, and D G becomes the Neumann Laplacian with symmetric reflection at the wall; pressure needs no boundary condition and the compatibility condition is sum of normal wall flux = 0` |
| 32 | `775ae478` | `Rule` | `Mixed Boundary Conditions` | `outflow faces with Dirichlet pressure remove the nullspace; the matrix -D G with at least one Dirichlet pressure cell is symmetric positive definite` |
| 33 | `64f7819d` | `Rule` | `Cut Cells And Embedded Boundaries` | `with embedded boundaries the face apertures a_f in [0,1] and cell volumes V_c replace h**d and the operators become D = V**(-1) * A_f * S and G = -(S**T * A_f) V**(-1) weighted so that adjointness is preserved (Cartesian cut-cell finite volume); small cells (V_c << h**d) cause stiffness, treated by flux redistribution or cell merging` |
| 34 | `f9c9b796` | `Rule` | `Density Jump And Variable Coefficients` | `for a variable coefficient the face value of beta uses the harmonic mean for fluxes beta*grad p, D diag(beta_f) G stays symmetric and the projection becomes the beta-weighted projection (Poisson with variable density, ghost-fluid method at interfaces)` |


#### P01.C04 Cubical Complex View Of The Grid (DEC On A Uniform Grid)  (leaves 35..42, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 35 | `1d1b6411` | `Rule` | `Cubical Torus As A Cochain Complex` | `the periodic N**d grid is a cell complex with C(d,k)*N**d cells of dimension k, coboundaries d_k (signed face incidences, +-1) with d_(k+1) d_k = 0, the structure behind the staggered operators (d_0 = grad, d_1 = curl, d_(d-1) = -div up to the sign convention); verified exactly for (N, d) = (3,2), (4,2), (3,3)` |
| 36 | `df94fd55` | `Rule` | `Betti Numbers Of The Cubical Torus` | `beta_k = C(d,k) (computed exactly as dimension of the cohomology of the cubical torus for (N, d) = (3,2): 1,2,1; (4,2): 1,2,1; (3,3): 1,3,3,1)` |
| 37 | `99fa7caa` | `Rule` | `Hodge Laplacian Spectrum Of The Cubical Torus` | `the spectrum of L_k = d_(k-1) d_(k-1)**T + d_k**T d_k is the multiset {lambda(m) : m in Z_N**d} repeated C(d,k) times with lambda(m) = (4/h**2)*sum_j sin(pi*m_j/N)**2 (maximum error 1e-13 against Jacobi eigenvalues for (N, d) = (3,2), (4,2), (3,3), k = 0..d)` |
| 38 | `9f807db3` | `Rule` | `Zero Modes Of The Cubical Torus` | `each L_k has exactly C(d,k) zero eigenvalues (harmonic cochains = constants times the coordinate k-forms dx_I), matching beta_k` |
| 39 | `fcd684b1` | `Rule` | `Uniform Cubical Hodge Star` | `for a cube grid with the standard dual grid every star is diagonal with entries h**(d - 2*k) (dual cell volume over primal cell volume), so the DEC operators are the staggered finite difference operators without any metric factors` |
| 40 | `a22d1962` | `Rule` | `Kronecker Structure Of The Cubical Complex: the complex is the tensor product of d circle complexes C_N` | `C_N (vertices to edges, circulant first difference), d_k acts as a signed sum of Kronecker products I x ... x Delta x ... x I and all L_k are simultaneously diagonalised by the d-dimensional DFT, so the Hodge decomposition on a periodic grid costs O(N**d log N)` |
| 41 | `ed3af588` | `Rule` | `Component Decoupling Of The Vector Laplacian` | `on the periodic cubical complex L_1 = (L_0 on each Cartesian component of the face/edge field) after the identification of edges with components, so the vector Laplacian acts componentwise as the compact scalar Laplacian` |
| 42 | `1f12f9bf` | `Rule` | `Cubical Poincare Duality` | `with the dual grid being the grid shifted by half a cell, a k-cell is dual to a (d-k)-cell and the Hodge star maps L_k to L_(d-k); the spectra of L_k and L_(d-k) coincide (checked for d = 2: L_0 and L_2 give the same multiset)` |


#### P01.C05 Yee Scheme And Discrete Maxwell Equations  (leaves 43..52, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 43 | `04239b74` | `Rule` | `Yee Grid Layout` | `electric field components at the midpoints of edges (tangential), magnetic flux components at the centres of faces (normal), charge at vertices, current on edges; the curl maps edges to faces for E and faces to edges (via the transpose) for H, a leapfrog in time at half-integer steps` |
| 44 | `78c41371` | `Rule` | `Discrete Faraday And Ampere` | `B**(n+1/2) = B**(n-1/2) - dt * curl_h E**n and E**(n+1) = E**n + (dt/eps) * curl_h**T (B**(n+1/2)/mu) - dt*J/eps, with curl_h the face-edge incidence over h; second order in space and time (Yee 1966)` |
| 45 | `f8474259` | `Rule` | `Divergence Preservation` | `div_h B is invariant in time because div_h curl_h = 0 exactly, so a divergence-free initial B stays divergence-free to rounding forever (no divergence cleaning needed)` |
| 46 | `31c90bb7` | `Rule` | `Discrete Charge Conservation` | `if the current obeys the discrete continuity equation (rho**(n+1) - rho**n)/dt + div_h J = 0 (Villasenor-Buneman, Esirkepov), then Gauss law div_h(eps E) = rho holds for all time provided it holds initially` |
| 47 | `a89d6172` | `Rule` | `Yee Dispersion Relation 3D: (1/(c*dt))**2 * sin(omega*dt/2)**2 = sum_(j=1..3) sin(k_j*h_j/2)**2/h_j**2 (isotropic for dt` | `0, h -> 0 only; numerical dispersion is direction-dependent)` |
| 48 | `65c6e7a6` | `Rule` | `Courant Condition` | `the Yee scheme on a uniform cubic grid is stable iff c*dt <= h/sqrt(d) (since the right side of the dispersion relation reaches d/h**2 at theta = pi in every direction and sin(omega*dt/2)**2 <= 1 is required)` |
| 49 | `1bf6bd76` | `Rule` | `Courant Number One In 1D` | `with S = c*dt/h = 1 the 1D Yee leapfrog is exact for travelling waves ('magic time step'), but the highest wavenumber mode is marginal (Jordan block) and a general initial condition shows energy growing like t**2 (energy ratios 3.7e5, 1.5e6, 5.9e6 at 1000, 2000, 4000 steps from a random periodic start; ratio 4 per doubling), while S = 0.99 stays bounded and S = 1.01 blows up` |
| 50 | `246197f7` | `Rule` | `Yee Boundedness For S < 1` | `the leapfrog update is neutrally stable (all amplification eigenvalues of modulus one, so amplitudes stay bounded; computed total energy sum of E**2 + H**2 stays between 12.2 and 12.4 for S = 0.5 over 4000 steps from a random 32-cell periodic start, and oscillates between 22 and 33 for S = 0.99), and the exactly conserved quantity of the normalised 1D update (H += S*(E_(i+1) - E_i), E += S*(H_i - H_(i-1))) is sum_i (E_i**n)**2 + H_i**(n-1/2)*H_i**(n+1/2) (constant to 1e-14 over 6 steps, S = 0.7)` |
| 51 | `83d1ca99` | `Rule` | `Yee 1D Numerical Phase Velocity` | `v_num/c = 2*arcsin(S*sin(k*h/2))/(S*k*h) = 1 + (k*h)**2*(S**2 - 1)/24 + O((k*h)**4) (error constant checked numerically for S = 0.5, k*h = 0.05, 0.1, 0.2); the scheme is exact at S = 1 and lags (v_num < c) for S < 1` |
| 52 | `4111711b` | `Rule` | `Yee As Lowest-Order Cubical Complex Scheme` | `the Yee update is the lowest order edge/face Whitney (cubical) discretisation with mass-lumped diagonal Hodge stars (eps, mu on dual and primal cells), so the same exactness and energy structure carries over to unstructured Delaunay/Voronoi meshes (Bossavit-Kettunen, Marrone)` |


#### P01.C06 Fourier Symbols And Modified Wavenumbers Of Grid Operators (theta_j = h*k_j)  (leaves 53..66, 14 leaves)

| ord | key | kind | expression | Symbol and truncation behaviour |
|---:|:---|:---|:---|:---|
| | | | **First-derivative operators** | |
| 53 | `19960778` | `Row` | `Forward difference D^+` | `(e**(i*theta) - 1)/h = i*k*e**(i*theta/2)*(sin(theta/2)/(theta/2)), first order, phase factor e**(i*theta/2)` |
| 54 | `1d1e8020` | `Row` | `Backward difference D^-` | `(1 - e**(-i*theta))/h, first order, phase factor e**(-i*theta/2)` |
| 55 | `4473cfe0` | `Row` | `Central difference D^c` | `i*sin(theta)/h = i*k*(1 - theta**2/6 + ...), relative error -theta**2/6 (checked at theta = 0.1: -0.001666), zero at theta = pi` |
| 56 | `ff50fca3` | `Row` | `Staggered difference (half-step)` | `(2/h)*i*sin(theta/2) = i*k*(1 - theta**2/24 + ...), relative error -theta**2/24, four times smaller than central; resolves theta up to pi` |
| | | | **Second-derivative and Laplacian operators** | |
| 57 | `be789581` | `Row` | `Compact second difference D^+ D^-` | `-4*sin(theta/2)**2/h**2 = -k**2*(1 - theta**2/12 + ...), relative error -theta**2/12` |
| 58 | `ac744879` | `Row` | `Wide second difference (D^c)**2` | `-sin(theta)**2/h**2 = -k**2*(1 - theta**2/3 + ...), relative error -theta**2/3, vanishes at theta = pi` |
| 59 | `5f186b79` | `Row` | `5-point Laplacian (2D)` | `-(4/h**2)*(sin(theta_1/2)**2 + sin(theta_2/2)**2) = -\|k\|**2 + (h**2/12)*(k_1**4 + k_2**4) + O(h**4)` |
| 60 | `ba28d4b3` | `Row` | `9-point Laplacian (2D, weights 4 on edges, 1 on corners, -20 centre, divided by 6*h**2)` | `-(4/h**2)*(a + b) + (8/(3*h**2))*a*b with a = sin(theta_1/2)**2, b = sin(theta_2/2)**2; equals -\|k\|**2 + (h**2/12)*\|k\|**4 + O(h**4), so L9 = Laplacian + (h**2/12)*Laplacian**2 (rotationally invariant error)` |
| 61 | `bdac8106` | `Row` | `L9 in terms of L5` | `L9 = L5 + (h**2/6)*D_xx D_yy symbol-wise (checked at 100 random angles)` |
| 62 | `d8f4e4f2` | `Row` | `Wide Laplacian div_h grad_h` | `-sum_j sin(theta_j)**2/h**2, kernel at every theta_j in {0, pi} (2**d modes)` |
| 63 | `b8e2a984` | `Row` | `MAC Laplacian D G` | `-4*sum_j sin(theta_j/2)**2/h**2 (equals the compact Laplacian; kernel only theta = 0)` |
| | | | **Vector operators** | |
| 64 | `2c01edcd` | `Row` | `Collocated curl (3D)` | `i/h*(sin(theta) x w_hat), annihilated by sin(theta) (curl grad = 0)` |
| 65 | `450388ab` | `Row` | `Collocated vector Laplacian` | `componentwise wide or compact symbol, curl curl = grad div - L_wide holds exactly in the wide form` |
| 66 | `2470e0bf` | `Row` | `Staggered divergence` | `(2/h)*i*sum_j sin(theta_j/2)*e**(i*theta_j/2)*w_hat_j (face to cell)` |


#### P01.C07 Cubical Torus Computed Data (Exact Rank And Eigenvalue Checks)  (leaves 67..74, 8 leaves)

| ord | key | kind | expression | Cell counts f_k, Betti numbers, verified spectrum statement |
|---:|:---|:---|:---|:---|
| | | | **Computed cubical tori** | |
| 67 | `7e38cc06` | `Row` | `N = 3, d = 2` | `f = (9, 18, 9), Betti (1, 2, 1), L_k spectrum = {lambda(m)} with multiplicity C(2,k), lambda(m) = 4*sin(pi*m_1/3)**2 + 4*sin(pi*m_2/3)**2` |
| 68 | `fdcaaa9f` | `Row` | `N = 4, d = 2` | `f = (16, 32, 16), Betti (1, 2, 1), spectrum values 0, 4*sin(pi/4)**2 = 2 (4 times), 4, 6, 8 for lambda(m), checked against Jacobi eigenvalues to 2.4e-14` |
| 69 | `7f38cd99` | `Row` | `N = 3, d = 3` | `f = (27, 81, 81, 27), Betti (1, 3, 3, 1), spectrum {lambda(m)} with multiplicity C(3,k), k = 0..3, checked to 1.1e-13` |
| 70 | `d42fb3fc` | `Row` | `Euler characteristic of the cubical d-torus` | `chi = sum_k (-1)**k*C(d,k)*N**d = 0 for d >= 1 (so f_0 - f_1 + f_2 = 0 for d = 2)` |
| 71 | `b8186a30` | `Row` | `Number of zero eigenvalues of L_k` | `C(d,k) for every N >= 3` |
| 72 | `1088f203` | `Row` | `Second smallest eigenvalue of L_0` | `4*sin(pi/N)**2 (multiplicity 2*d, one per coordinate cosine and sine direction)` |
| 73 | `783c6e26` | `Row` | `Largest eigenvalue of L_0` | `4*d for N even (at m = (N/2,...,N/2)) and 4*d*cos(pi/(2*N))**2 for N odd` |
| 74 | `793c6fb9` | `Row` | `Largest eigenvalue of L_1` | `the same as L_0 (spectral equality on the cubical torus), so the CFL limit of curl-curl wave schemes is dt <= 2/(c*sqrt(lambda_max))` |


### Part P02 — GRAPH CALCULUS: INCIDENCE, GRADIENT, DIVERGENCE, CURL AND CUT-CYCLE SPACES  (leaves 75..150)


#### P02.C01 Definitions On An Oriented Weighted Graph  (leaves 75..90, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 75 | `f43e2aa7` | `Rule` | `Oriented Graph` | `G = (V, E) finite with n = number of vertices, m = number of edges, each edge e given an orientation (tail t(e), head s(e)); weights w_e > 0 on edges and optionally masses mu_v > 0 on vertices; all results of this part are independent of the chosen orientation (reversing an edge flips the sign of its coordinate in every edge function)` |
| 76 | `94630fee` | `Rule` | `Vertex And Edge Functions` | `C_0 = R**V (0-cochains) and C_1 = R**E (1-cochains, antisymmetric edge functions, i.e. flows) with inner products <f, g>_V = sum_v mu_v*f_v*g_v and <x, y>_E = sum_e x_e*y_e/w_e (the combinatorial case is mu = 1, w = 1)` |
| 77 | `3e61ef78` | `Rule` | `Incidence Matrix` | `B in {-1, 0, 1}**(V x E) with B_(v,e) = +1 if v is the head of e, -1 if v is the tail, 0 otherwise (each column has one +1 and one -1); B is totally unimodular for every graph (every square submatrix has determinant -1, 0 or 1)` |
| 78 | `ae2ec4b8` | `Rule` | `Graph Gradient: (grad f)(e) = f(head) - f(tail), i.e. grad = B**T on C_0` | `C_1 (coboundary d_0), the discrete analogue of the directional derivative along an edge multiplied by the edge length` |
| 79 | `f9882445` | `Rule` | `Graph Divergence` | `(div x)(v) = sum_(e out of v) x_e - sum_(e into v) x_e (net outflow, the negative of B x), the adjoint of the gradient up to sign: <grad f, x>_E = -<f, div x>_V in the unweighted case` |
| 80 | `1cfcb874` | `Rule` | `Graph Laplacian` | `L = -div grad = B B**T = D - A with D the degree matrix and A the adjacency matrix (symmetric positive semidefinite, (L f)(v) = sum_(u ~ v) (f_v - f_u)); the sign is opposite to the continuous Laplacian, so Delta_graph = div grad = -L` |
| 81 | `185d0969` | `Rule` | `Weighted Graph Laplacian` | `L_w = B W B**T with W = diag(w_e), quadratic form f**T L_w f = sum_e w_e*(f_head - f_tail)**2 (Dirichlet energy), and L_w mu**(-1) with vertex masses gives the random-walk or Markov generator form` |
| 82 | `d137b2bb` | `Rule` | `Triangle And Curl: for an oriented triangle t = (a, b, c) of a clique complex the curl maps an edge flow to circulation (curl x)(t) = x_(ab) + x_(bc) + x_(ca) with every edge taken in the orientation of the triangle, i.e. curl = d_1 : C_1` | `C_2 the coboundary of the clique complex` |
| 83 | `ca769f29` | `Rule` | `Chain Complex Of A Graph: C_1` | `C_0 by B is the boundary of the 1-dimensional complex, the complex 0 -> C_0 -> C_1 -> 0 has homology H_0 = R**(components) and H_1 = cycle space of dimension m - n + c (c = number of connected components)` |
| 84 | `a89a285c` | `Rule` | `Rank Of The Incidence Matrix` | `rank(B) = n - c over every field (the oriented incidence matrix is unimodular), and ker B**T = functions constant on components (verified by exact rank on K4, C6, Q3, K3,3: rank n - 1 for each)` |
| 85 | `2b252c00` | `Rule` | `Cut Space And Cycle Space` | `the cut space im(B**T) of dimension n - c is the orthogonal complement of the cycle space ker(B) of dimension m - n + c in R**E (every flow decomposes uniquely into a gradient and a divergence-free part)` |
| 86 | `e7cb9222` | `Rule` | `Cycle Space Basis From A Spanning Tree` | `each non-tree edge closes a unique fundamental cycle, giving m - n + c independent circulations that span ker B; the matrix of fundamental cycles has a unit lower-triangular structure, so ker B has a +-1 integral basis` |
| 87 | `d2e6e699` | `Rule` | `Bipartite Double And Signed Laplacians` | `for a signed graph the signed incidence uses both +1 and +1 (or -1 and -1) in a column of a negative edge and gives the signed Laplacian L = D - A_signed, whose kernel is the balanced (switching-equivalent to all positive) structure; the signless Laplacian D + A corresponds to all edges negative` |
| 88 | `18087041` | `Rule` | `Degree And Handshake Identities` | `sum_v deg(v) = 2*m, trace(L) = 2*m for unit weights, 1**T L = 0 and L 1 = 0, and every off-diagonal entry of L is non-positive (Z-matrix) with diagonal dominance` |
| 89 | `fa05a9c7` | `Rule` | `Directional Weights Convention` | `the gradient with edge length l_e is (f_head - f_tail)/l_e, the divergence divides by the vertex volume, and the weighted Laplacian is L = V**(-1) B diag(1/l_e) B**T (a Riemannian metric on a one-dimensional complex)` |
| 90 | `7f1cd870` | `Rule` | `Magnetic Laplacian` | `for a unit complex phase U on oriented edges (a U(1) connection) L_U = D - A_U with (A_U)_(ab) = U_(ab), Hermitian positive semidefinite, whose spectrum detects the flux through cycles (holonomy), a discrete gauge-theoretic Laplacian` |


#### P02.C02 Identities And Integral Theorems On Graphs  (leaves 91..106, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 91 | `13cf09dd` | `Rule` | `Divergence Theorem On A Graph` | `sum_(v in S) (div x)(v) = flux out of S through the boundary edges (signed count of edges leaving S), and for S = V the total divergence is zero (every flow has sum_v div x(v) = 0; verified by incidence matrix columns summing to zero)` |
| 92 | `2684e649` | `Rule` | `Discrete Integration By Parts` | `<grad f, x>_E = -<f, div x>_V, so grad and -div are adjoint, hence ker(grad) = (im div)**perp and L = grad**T grad is self-adjoint and nonnegative` |
| 93 | `6ff0bd02` | `Rule` | `Dirichlet Energy And Rayleigh Quotient` | `f**T L f = sum_e (grad f)_e**2 and lambda_2(L) = min over f perpendicular to 1 of (f**T L f)/(f**T f) (Fiedler), lambda_max(L) <= 2*d_max with equality iff the graph has a bipartite regular component` |
| 94 | `e5dc0c36` | `Rule` | `Graph Green First Identity` | `sum_v g(v)*(L f)(v) = sum_e w_e*(grad f)_e*(grad g)_e (finite graph, no boundary term) and with a vertex subset S: sum_(v in S) g*(L f) = sum_e w_e (grad f)_e (grad g)_e restricted to edges meeting S plus boundary flux terms` |
| 95 | `8ef51de0` | `Rule` | `Graph Green Second Identity` | `sum_v (g*(L f) - f*(L g)) = 0 on a finite graph without boundary, because L is symmetric` |
| 96 | `997cc150` | `Rule` | `Graph Product Rule` | `for edge e = (a, b) the discrete Leibniz rule is grad(f*g)(e) = f_b*g_b - f_a*g_a = (grad f)_e*mean(g)_e + mean(f)_e*(grad g)_e with mean(g)_e = (g_a + g_b)/2 (exact algebraic identity, the gradient obeys the Leibniz rule only with averaging)` |
| 97 | `27382f87` | `Rule` | `Co-Area Formula On Graphs` | `sum_(e = (a,b)) w_e*abs(f_a - f_b) = integral over t in R of cut(S_t) dt with S_t = {v : f_v > t} and cut(S) = sum of weights of edges leaving S (verified exactly for 50 random integer functions on random 6-vertex graphs)` |
| 98 | `98d846f2` | `Rule` | `Poincare Inequality On Connected Graphs` | `sum_v (f_v - mean f)**2 <= (1/lambda_2) sum_e w_e (grad f)_e**2 with lambda_2 the algebraic connectivity (equality for the Fiedler vector)` |
| 99 | `73f77741` | `Rule` | `Dirichlet Poincare Inequality` | `with a nonempty Dirichlet set B the smallest eigenvalue of the principal submatrix L_(II) is positive and f**T f <= (1/lambda_min(L_II)) f**T L f for f supported on the interior I` |
| 100 | `3b1fcb1e` | `Rule` | `Laplacian Spectrum And Components` | `dim ker L = c, lambda_2 > 0 iff the graph is connected, and 0 <= lambda_i <= n with lambda_max = n iff the complement graph is disconnected (Fiedler 1973)` |
| 101 | `109f3b01` | `Rule` | `Matrix-Tree Theorem` | `every cofactor of L equals the number of spanning trees tau(G) = (1/n)*product of the nonzero eigenvalues (weighted: the sum of products of edge weights over spanning trees); verified exactly for K4 (16), C6 (6), P5 (1), Q3 (384), Petersen (2000) and Cayley's formula n**(n-2) for K_n, n = 3..7` |
| 102 | `c413a2ed` | `Rule` | `Kirchhoff Laws As Chain Complex` | `current flows x in R**E obey Kirchhoff current law B x = 0 (x in the cycle space ker B) and voltages obey Kirchhoff voltage law x_V = grad f (curl-free); Ohm's law x = W grad f yields L_w f = injected current, the discrete Poisson problem` |
| 103 | `5b03ca03` | `Rule` | `Effective Resistance` | `R_eff(a, b) = (e_a - e_b)**T L**+ (e_a - e_b) is a metric on the vertices, R_eff <= graph distance, and sum_e w_e*R_eff(e) = n - c (Foster's theorem; proof: w_e*R_eff(e) is the diagonal entry of the orthogonal projection onto the cut space, whose trace is its rank n - c)` |
| 104 | `4997845b` | `Rule` | `Dirichlet Principle (Graphs)` | `the potential minimising the energy f**T L f with prescribed boundary values is the harmonic extension (L f = 0 on the interior), unique and satisfying the maximum principle min_B f <= f <= max_B f` |
| 105 | `7ee77afd` | `Rule` | `Thomson Principle` | `among unit flows from a to b the one minimising sum_e x_e**2/w_e is the electrical current flow grad-induced by the potential, with minimum energy R_eff(a, b)` |
| 106 | `fac96b30` | `Rule` | `Rayleigh Monotonicity` | `increasing an edge weight (adding a conductance) cannot increase any effective resistance, and cutting an edge cannot decrease it` |


#### P02.C03 Edge Flows, Curl And Helmholtz Decomposition On Clique Complexes  (leaves 107..120, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 107 | `824da68d` | `Rule` | `Curl Grad Is Zero On Graphs` | `for the clique complex d_1 d_0 = 0 (the circulation of a gradient flow around any triangle is zero because the potential differences telescope); checked exactly on K4, K5, wheel W5 with all triangles` |
| 108 | `03c852ec` | `Rule` | `Edge Hodge Laplacian` | `L_1 = B**T B + C**T C on C_1 (down Laplacian gradient part, up Laplacian curl part, with C the triangle-edge incidence), symmetric positive semidefinite, nonzero spectrum = nonzero spectrum of B B**T together with the nonzero spectrum of C C**T` |
| 109 | `9fb63c2e` | `Rule` | `Helmholtz Decomposition Of Edge Flows` | `C_1 = im(B**T) (+) im(C**T) (+) ker(L_1) orthogonal, with im(B**T) = ker(C) (curl-free = gradient flows only when beta_1 = 0) and im(C**T) = ker(B) minus the harmonic part; verified exactly on K4, K5, wheel, K3,3, C6, Q3 (all three components pairwise orthogonal with rational projections)` |
| 110 | `2df6daae` | `Rule` | `Betti Number Beta1 Of The Clique Complex` | `beta_1 = m - rank(B) - rank(C) = m - n + c - rank(C): K4 has beta_1 = 0 (rank grad 3, rank curl 3, 6 edges), K5 has beta_1 = 0 (4 + 6 = 10 edges), wheel W5 has beta_1 = 0 (8 edges = 4 + 4), K3,3 has beta_1 = 4 (9 - 5 - 0), Q3 has beta_1 = 5 (12 - 7), C6 has beta_1 = 1` |
| 111 | `714672a8` | `Rule` | `Harmonic Edge Flows` | `ker L_1 = ker B cap ker C (divergence-free and curl-free), of dimension beta_1 (the number of independent holes in the clique complex); every circulation around a chordless cycle of length at least 4 is harmonic if the cycle bounds no triangles` |
| 112 | `e7710c16` | `Rule` | `Square With Diagonal: for the graph with edges (01), (12), (23), (03), (02) the unit circulation 0` | `1 -> 2 -> 3 -> 0 decomposes as pure curl (grad part 0, harmonic part 0) because both triangles fill the hole (computed exactly)` |
| 113 | `c2b42f49` | `Rule` | `Four-Cycle Without Diagonal` | `the unit circulation around the 4-cycle (no triangles) is purely harmonic (grad part 0, curl part 0), the discrete analogue of the vortex flow around a hole` |
| 114 | `4d89b361` | `Rule` | `Filled Triangle` | `the unit circulation on a filled triangle is purely curl (a 'boundary of a 2-chain'), grad = harmonic = 0` |
| 115 | `320b8925` | `Rule` | `Ranking On A Triangle (HodgeRank)` | `pairwise comparison flow Y_(12) = 1, Y_(23) = 1, Y_(13) = 3 on the triangle graph has least squares scores s = (0, 4/3, 8/3) (grad part (4/3, 4/3, 8/3), curl residual (-1/3, -1/3, 1/3), harmonic part 0): a consistency measure is the ratio norm(curl part)/norm(Y) (Jiang-Lim-Yao-Ye statistical ranking)` |
| 116 | `334eff32` | `Rule` | `Mixed Example On K4 Minus An Edge` | `the flow x = (2, 0, 1, -1, 3) on edges (01), (02), (12), (13), (23) decomposes exactly into the gradient part (3/2, 1/2, -1, 1/2, 3/2) and the curl part (1/2, -1/2, 2, -3/2, 3/2) (both triangles 012 and 123 present, harmonic part 0, orthogonality checked in exact fractions)` |
| 117 | `b62c5715` | `Rule` | `Least Squares Potentials` | `the gradient component of a flow Y is grad s* with s* = L**+ div(-Y) (in the sign of this catalogue s* solves L s = -div Y), obtained from one Laplacian solve; residual Y - grad s* is divergence free` |
| 118 | `c0ddb742` | `Rule` | `Divergence-Free Flows And Circulations` | `ker B is spanned by cycle indicator flows, and every flow decomposes uniquely as potential flow plus circulation (the discrete Helmholtz decomposition is the orthogonal decomposition C_1 = cut space (+) cycle space, valid on any graph)` |
| 119 | `19ffff95` | `Rule` | `Graph Beautiful Mind Problem` | `a curl-free flow need not be a gradient when beta_1 > 0 (example: unit circulation on a chordless cycle); it is a gradient iff its harmonic component vanishes` |
| 120 | `3ddbc65f` | `Rule` | `Cohomology Of Graphs` | `H**1 = ker(d_1)/im(d_0) = R**(beta_1) for the graph itself (no triangles) and is the cycle space, the flow equivalent (Lim 2020, Hodge Laplacians on graphs)` |


#### P02.C04 Isoperimetric Inequalities And Cheeger Theory On Graphs (Calculus Form)  (leaves 121..144, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 121 | `627cf677` | `Rule` | `Edge Expansion (Cheeger Constant)` | `h_E(G) = min over nonempty S with abs(S) <= n/2 of abs(boundary edges of S)/abs(S), positive iff G is connected; by the co-area formula h_E = min over nonconstant f of (sum_e abs(grad f_e))/(min over c of sum_v abs(f_v - c)), because min over c of the l1 distance of the indicator 1_S to constants is min(abs(S), n - abs(S)) (the second eigenvalue of the graph 1-Laplacian)` |
| 122 | `4202a62a` | `Rule` | `Discrete Cheeger Inequalities (Edge Form)` | `lambda_2/2 <= h_E <= sqrt(lambda_2*(2*d_max - lambda_2)) for connected graphs with L = D - A (Alon-Milman lower bound; Mohar upper bound; checked by exhaustive set enumeration on 233 random connected graphs with 4 to 9 vertices and on the table below)` |
| 123 | `d926e6c7` | `Rule` | `Cheeger Lower Bound Is Sharp` | `equality h_E = lambda_2/2 holds for the hypercubes Q3, Q4 (h_E = 1, lambda_2 = 2), for K4 (h_E = 2, lambda_2 = 4), and for the Petersen graph (h_E = 1, lambda_2 = 2), computed by enumeration` |
| 124 | `2c1a37f6` | `Rule` | `Cheeger Upper Bound Order` | `the square root is necessary: cycles C_n have h_E = 2/floor(n/2) (computed values C6: 2/3, C8: 1/2) while lambda_2 = 2 - 2*cos(2*pi/n) is of order 1/n**2, so h_E is of order sqrt(lambda_2); paths P_n have h_E = 1/floor(n/2) (P5: 1/2, P8: 1/4)` |
| 125 | `8906a64c` | `Rule` | `Vertex Expansion And Conductance` | `vertex expansion min abs(N(S) minus S)/abs(S) is bounded below in terms of the spectral gap (Tanner 1984, Alon-Milman 1985): a larger gap forces larger vertex expansion; conductance and the normalised Laplacian Cheeger inequality are in the graph-signal catalogue` |
| 126 | `d24f2ac8` | `Rule` | `Expander Mixing Lemma` | `for a d-regular graph with second largest absolute adjacency eigenvalue lambda, abs(e(S, T) - d*abs(S)*abs(T)/n) <= lambda*sqrt(abs(S)*abs(T)*(1 - abs(S)/n)*(1 - abs(T)/n)) for all vertex sets S, T (Alon-Chung)` |
| 127 | `98e0f4d1` | `Rule` | `Cheeger Table K3,3` | `n = 6, m = 9, lambda_2 = 3, h_E = 5/3, Cheeger interval [1.5, 3.0] (both bounds computed from L)` |
| 128 | `3fa9561e` | `Rule` | `Cheeger Table K5` | `n = 5, m = 10, lambda_2 = 5, h_E = 3, interval [2.5, 3.873]` |
| 129 | `3cbcd91d` | `Rule` | `Cheeger Table C8` | `n = 8, lambda_2 = 0.585786 = 2 - sqrt(2), h_E = 1/2, interval [0.293, 1.414]` |
| 130 | `3ce9f8bb` | `Rule` | `Cheeger Table Q4` | `n = 16, m = 32, lambda_2 = 2, h_E = 1, interval [1, 3.464] (lower bound attained)` |
| 131 | `813052c2` | `Rule` | `Cheeger Table Grid 3x3` | `n = 9, m = 12, lambda_2 = 1, h_E = 1, interval [0.5, 2.646]` |
| 132 | `4891992a` | `Rule` | `Cheeger Table Grid 4x4` | `n = 16, m = 24, lambda_2 = 0.585786, h_E = 1/2, interval [0.293, 2.084]` |
| 133 | `b2e6e0e6` | `Rule` | `Cheeger Table P8` | `n = 8, lambda_2 = 0.152241, h_E = 1/4, interval [0.076, 0.765]` |
| 134 | `d539cc15` | `Rule` | `Cheeger Table Star K1,5` | `n = 6, lambda_2 = 1, h_E = 1, interval [0.5, 3.0]` |
| 135 | `b056ba82` | `Rule` | `Cheeger Table Wheel W6 (hub plus C5)` | `n = 6, m = 10, lambda_2 = 2.381966, h_E = 5/3, interval [1.191, 4.260]` |
| 136 | `52b439ef` | `Rule` | `Cheeger Table Barbell (two K4 joined by one edge)` | `n = 8, m = 13, lambda_2 = 0.354249, h_E = 1/4 (cutting the bridge), interval [0.177, 1.646]` |
| 137 | `bad331f7` | `Rule` | `Cheeger Table K4 C6 P5 Q3 Petersen` | `K4: lambda_2 = 4, h_E = 2; C6: lambda_2 = 1, h_E = 2/3; P5: lambda_2 = 0.381966, h_E = 1/2; Q3: lambda_2 = 2, h_E = 1; Petersen: lambda_2 = 2, h_E = 1 (all computed by exact enumeration of subsets up to size n/2)` |
| 138 | `1c502b07` | `Rule` | `Edge Isoperimetric Inequality On The Hypercube (Harper-Bernstein)` | `for every nonempty vertex set A of Q_d the edge boundary satisfies abs(boundary of A) >= abs(A)*(d - log_2 abs(A)), with equality for subcubes (checked over all 255 subsets of Q3 and all 65535 subsets of Q4; the minimum boundary of a half-cube set is 4 for Q3 and 8 for Q4)` |
| 139 | `d6831bd1` | `Rule` | `Edge Isoperimetric Inequality On Z**2` | `every finite A has edge boundary at least 4*sqrt(abs(A)) (equality for squares; verified over all 65535 subsets of a 4 x 4 window)` |
| 140 | `28839ce7` | `Rule` | `Edge Isoperimetric Inequality On Z**d` | `abs(boundary of A) >= 2*d*abs(A)**((d-1)/d) for finite A in Z**d (Loomis-Whitney), the discrete analogue of the isoperimetric inequality; equality for cubes` |
| 141 | `644e588c` | `Rule` | `Discrete Sobolev And Faber-Krahn` | `on Z**d the isoperimetric profile gives a discrete Faber-Krahn inequality lambda_1(D) >= c_d*abs(D)**(-2/d) for the Dirichlet Laplacian on a finite set D (Dirichlet eigenvalue and Cheeger constants of balls)` |
| 142 | `607d6006` | `Rule` | `Dirichlet Cheeger Constant` | `h_D = min over S in V minus B of abs(boundary of S)/abs(S) (boundary measured including edges to B), with lambda_min(L_II)/2 <= h_D <= sqrt(2*d_max*lambda_min(L_II)) (Dirichlet Cheeger inequality)` |
| 143 | `afde7ad1` | `Rule` | `Higher-Order Cheeger And Multiway Partition` | `see Lee-Oveis Gharan-Trevisan in the graph-signal catalogue; the calculus statement is the bound for the k-way expansion in terms of lambda_k` |
| 144 | `f2ae6c96` | `Rule` | `Buser And Cheeger Duality` | `on Riemannian manifolds Cheeger gives h**2/4 <= lambda_1 and Buser gives lambda_1 <= 2*sqrt((n-1)*kappa)*h + 10*h**2 when Ric >= -(n-1)*kappa on a closed n-manifold; the graph analogue is lambda_2/2 <= h_E and h_E <= sqrt(2*d_max*lambda_2), with the second inequality being the discrete counterpart of Buser (Ledoux)` |


#### P02.C05 Nonlinear Graph Calculus: p-Laplacian, Total Variation And Eikonal  (leaves 145..150, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 145 | `d04bcbee` | `Rule` | `Graph p-Laplacian: (Delta_p f)(v) = sum_(u ~ v) w_(vu)*abs(f_v - f_u)**(p-2)*(f_v - f_u) for p > 1, the gradient of (1/p)*sum_e w_e*abs(grad f_e)**p, equal to L for p = 2 and nonlinear for p different from 2; p` | `1 gives the total variation and the 1-Laplacian eigenvalue equals the Cheeger constant (Hein-Buhler, Chang)` |
| 146 | `a064b4bc` | `Rule` | `Graph Total Variation` | `TV(f) = sum_e w_e*abs(grad f_e) is the l1 norm of the gradient, convex and piecewise linear, with the co-area formula TV(f) = integral of cut(S_t) dt; used in TV denoising on graphs and the Rudin-Osher-Fatemi model sum_v (f_v - g_v)**2/2 + lambda*TV(f)` |
| 147 | `eaa95344` | `Rule` | `Graph Infinity-Laplacian: Delta_infty f(v) = (max_(u ~ v) (f_u - f_v) + min_(u ~ v) (f_u - f_v))/2 (zero for absolutely minimal Lipschitz extensions on graphs, solved by tug-of-war games), the limit p` | `infinity of the p-Laplacian` |
| 148 | `c6f6ee77` | `Rule` | `Discrete Eikonal Equation On A Graph` | `max_(u ~ v) (f_v - f_u)/w_(vu) = 1 with f = 0 on a seed set, solved by Dijkstra's algorithm in O(m + n*log n) and by fast marching on meshes (upwind, first order)` |
| 149 | `4a4f5749` | `Rule` | `Graph Laplacian Of A Cartesian Product` | `L(G box H) = L(G) kron I + I kron L(H), spectrum {lambda_i + mu_j}; the 2D 5-point Laplacian on an n x m grid is the Laplacian of the product of two paths (spectrum 4*sin(pi*j/(2*n))**2 + 4*sin(pi*k/(2*m))**2 for the free-end paths, see the PDE catalogue)` |
| 150 | `11e2b239` | `Rule` | `Discrete Harmonic Functions Via Random Walks` | `a function with L f = 0 on the interior and boundary data g equals f(v) = E_v[g(X_tau)] with X the simple random walk stopped at the boundary hitting time tau, the discrete Kakutani correspondence (see the partial-difference-equation catalogue for lattice Green functions)` |


### Part P03 — SIMPLICIAL AND CELL COMPLEXES: CHAINS, COCHAINS AND HODGE THEORY  (leaves 151..206)


#### P03.C01 Simplicial Complexes, Chains And Boundary Operators  (leaves 151..173, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 151 | `528dbd48` | `Rule` | `Abstract Simplicial Complex` | `a finite family K of nonempty finite sets (simplices) closed under taking nonempty subsets; a k-simplex has k + 1 vertices, f_k = number of k-simplices, f = (f_0, f_1, ..., f_d) the f-vector, d = dimension; the geometric realisation is the union of the convex hulls of the simplices in R**N (any d-complex embeds in R**(2d+1))` |
| 152 | `aba5031c` | `Rule` | `Oriented Simplices` | `an orientation of a k-simplex is an equivalence class of orderings of its vertices under even permutations; [v_0, ..., v_k] = -[v_1, v_0, v_2, ..., v_k]; an ordered vertex list of K (for example by index) orients every simplex consistently, as used in every computation below` |
| 153 | `90205c6e` | `Rule` | `Chain Groups` | `C_k(K; R) is the free module on oriented k-simplices with coefficients in a ring R (Z, a field F_p, Q or R); C_k is isomorphic to R**(f_k) and the coefficients determine which homology (free part, torsion) is seen` |
| 154 | `1883250c` | `Rule` | `Boundary Operator: partial_k [v_0, ..., v_k] = sum_(i=0..k) (-1)**i [v_0, ..., (v_i omitted), ..., v_k], a map C_k` | `C_(k-1), with the coboundary (transpose) matrix as the discrete exterior derivative d_(k-1) = partial_k**T` |
| 155 | `e13b69a9` | `Rule` | `Boundary Of A Boundary Is Zero` | `partial_(k-1) partial_k = 0 for every k (each (k-2)-face appears twice with opposite signs), checked as an exact integer matrix identity on all complexes of the table below` |
| 156 | `ef244c0e` | `Rule` | `Cochains And Coboundary` | `C**k = Hom(C_k, R) identified with R**(f_k) via the dual basis; the coboundary (delta c)(sigma) = c(partial sigma) = sum_i (-1)**i c(face_i sigma) and delta delta = 0; for k = 0 this is the gradient, for k = 1 on a 2-complex the curl, for k = 2 in a 3-complex the divergence of face fluxes` |
| 157 | `c0c34154` | `Rule` | `Homology And Cohomology` | `H_k = ker partial_k / im partial_(k+1), H**k = ker delta_k / im delta_(k-1); over a field H**k is the dual of H_k and has the same dimension (universal coefficients), over Z cohomology of a finite complex has the same free rank and the torsion of H**k equals the torsion of H_(k-1)` |
| 158 | `ed63a143` | `Rule` | `Betti Numbers` | `beta_k(K; F) = dim H_k(K; F) = f_k - rank partial_k - rank partial_(k+1) (ranks over F); beta_0 = number of connected components, beta_k for k > d vanishes` |
| 159 | `ab4d9057` | `Rule` | `Euler Characteristic` | `chi(K) = sum_k (-1)**k f_k = sum_k (-1)**k beta_k(K; F) for every field F (Euler-Poincare formula, checked for every complex of the table over Q, F_2 and F_3)` |
| 160 | `58dd09ee` | `Rule` | `Euler Characteristic Rules` | `chi(K union L) = chi(K) + chi(L) - chi(K intersect L), chi of a Cartesian product of complexes is the product of the chi's, chi(S**d) = 1 + (-1)**d, chi(torus) = 0, chi(RP**2) = 1, chi(Klein bottle) = 0, chi(closed orientable surface of genus g) = 2 - 2*g, chi(closed non-orientable surface with k crosscaps) = 2 - k` |
| 161 | `ede085b2` | `Rule` | `Triangulated Closed Surface Counts` | `for a closed triangulated surface 3*f_2 = 2*f_1 and f_0 - f_1 + f_2 = chi, so f_1 = 3*(f_0 - chi), f_2 = 2*(f_0 - chi); the 6-vertex RP**2 has f = (6, 15, 10) and the 3 x 3 torus has f = (9, 27, 18), both consistent` |
| 162 | `45da4b37` | `Rule` | `Heawood-Type Vertex Bound` | `a simplicial triangulation of a closed surface with Euler characteristic chi has f_0 >= (7 + sqrt(49 - 24*chi))/2 vertices (Heawood bound from 3*(f_0 - chi) <= f_0*(f_0 - 1)/2); minimal vertex numbers: 4 for S**2, 6 for RP**2, 7 for the torus, and 8 for the Klein bottle (an exception to the bound, Franklin 1934)` |
| 163 | `0ef9c48a` | `Rule` | `Hodge Laplacian On Chains` | `L_k = partial_k**T partial_k + partial_(k+1) partial_(k+1)**T (down plus up) is symmetric positive semidefinite on C_k with respect to the standard inner product; with positive simplex weights W_k (Horak-Jost) the up and down parts are rescaled so that L_k stays self-adjoint in the W_k-weighted inner product and all statements below hold with the weighted inner product` |
| 164 | `3434df23` | `Rule` | `Hodge Decomposition On A Complex` | `C_k = im partial_(k+1) (+) im delta_(k-1) (+) ker L_k as an orthogonal sum (boundaries, coboundaries, harmonic chains) with ker L_k = ker partial_k cap ker delta_k isomorphic to H_k(K; R); no analytic input is needed, only partial partial = 0 (Eckmann 1944)` |
| 165 | `949ba0ab` | `Rule` | `Nonzero Spectrum Pairing` | `for any matrices with A B = 0 the nonzero spectrum of L_k equals the union of the nonzero spectra of the down part partial_k**T partial_k and of the up part partial_(k+1) partial_(k+1)**T, and the nonzero spectrum of partial_(k+1) partial_(k+1)**T equals that of partial_(k+1)**T partial_(k+1) (singular values of the boundary), so the nonzero eigenvalues of L_k are those of L_(k-1)'s up part together with L_k's up part` |
| 166 | `7169a299` | `Rule` | `Spectrum Of The Full Simplex (Computed)` | `for the full simplex Delta^n on n + 1 vertices L_0 = (n + 1)*I - J (eigenvalues 0 and (n + 1)**n) and L_k = (n + 1)*I for 1 <= k <= n; verified for n = 1..4 (Delta^4: L_1 and L_2 equal 5*I of sizes 10 and 10, L_3 = 5*I of size 5, L_4 = 5)` |
| 167 | `152c3132` | `Rule` | `Spectrum Of The Boundary Of A Simplex` | `for the sphere S^(n-1) = boundary of Delta^n all L_k equal (n + 1)*I except for the harmonic classes (L_0 has the zero eigenvalue and L_(n-1) has one zero eigenvalue), verified for n = 2, 3, 4` |
| 168 | `a5056fe9` | `Rule` | `Supertrace And Heat Trace` | `sum_k (-1)**k trace(exp(-t*L_k)) = chi(K) for every t >= 0 (the McKean-Singer type identity; nonzero eigenvalues cancel in pairs between L_k and L_(k-1)), so chi can be estimated by stochastic heat-trace methods` |
| 169 | `051b72b0` | `Rule` | `Dirac Operator Of A Complex` | `D = partial + partial**T acting on the direct sum of all chain spaces satisfies D**2 = direct sum of L_k, so its eigenvalues are plus and minus the square roots of the nonzero Hodge eigenvalues and zero on the harmonic space of dimension sum_k beta_k` |
| 170 | `a034cdd2` | `Rule` | `Rank And Kernel Dimension Checks` | `kernel dimension of L_k counted by eigenvalue (Jacobi) equals f_k - rank partial_k - rank partial_(k+1) computed exactly with fractions, for all 16 complexes of the table` |
| 171 | `42b20571` | `Rule` | `Torsion And Field Dependence` | `p-torsion in H_(k-1)(K; Z) raises both beta_(k-1)(K; F_p) and beta_k(K; F_p) above the rational Betti numbers; RP**2 has H_1 = Z/2 so beta over F_2 is (1, 1, 1) but over Q is (1, 0, 0) (computed), and the Klein bottle has H_1 = Z + Z/2 so Q gives (1, 1, 0) while F_2 gives (1, 2, 1)` |
| 172 | `f1291309` | `Rule` | `Smith Normal Form Of The Boundary` | `the invariant factors of partial_k over Z give H_(k-1) = Z**beta + sum Z/d_i, computed in polynomial time (Kannan-Bachem); Hodge Laplacian eigenvalues over R see only the free part` |
| 173 | `07623789` | `Rule` | `Cohomology Rank By Triangulated Surface Formula` | `for an orientable closed surface beta_1 = 2*g, for a non-orientable surface of crosscap number k beta_1(Q) = k - 1 and beta_1(F_2) = k, beta_2(Q) = 0 versus beta_2(F_2) = 1 (Klein bottle k = 2: Q (1,1,0), F_2 (1,2,1))` |


#### P03.C02 Computed Hodge Data Of Named Complexes (Exact Ranks, Jacobi Eigenvalues To 1e-13)  (leaves 174..189, 16 leaves)

| ord | key | kind | expression | Data: f-vector, Euler characteristic, Betti numbers, nonzero spectra as value**multiplicity |
|---:|:---|:---|:---|:---|
| | | | **Simplices and spheres** | |
| 174 | `ce2c31e8` | `Row` | `Full simplex Delta^1 (an edge)` | `f = (2,1), chi = 1, Betti over Q = (1,0), spectra (eigenvalue**multiplicity) L0: 0, 2; L1: 2` |
| 175 | `6aa36fcb` | `Row` | `Full simplex Delta^2 (filled triangle)` | `f = (3,3,1), chi = 1, Betti over Q = (1,0,0), spectra (eigenvalue**multiplicity) L0: 0, 3**2; L1: 3**3; L2: 3` |
| 176 | `d96c41cf` | `Row` | `Full simplex Delta^3 (solid tetrahedron)` | `f = (4,6,4,1), chi = 1, Betti over Q = (1,0,0,0), spectra (eigenvalue**multiplicity) L0: 0, 4**3; L1: 4**6; L2: 4**4; L3: 4` |
| 177 | `3b590f5e` | `Row` | `Full simplex Delta^4` | `f = (5,10,10,5,1), chi = 1, Betti over Q = (1,0,0,0,0), spectra (eigenvalue**multiplicity) L0: 0, 5**4; L1: 5**10; L2: 5**10; L3: 5**5; L4: 5` |
| 178 | `11a5548b` | `Row` | `Circle S^1 as boundary of Delta^2 (3-cycle)` | `f = (3,3), chi = 0, Betti over Q = (1,1), spectra (eigenvalue**multiplicity) L0: 0, 3**2; L1: 0, 3**2` |
| 179 | `fe138641` | `Row` | `2-sphere as boundary of Delta^3 (tetrahedron surface)` | `f = (4,6,4), chi = 2, Betti over Q = (1,0,1), spectra (eigenvalue**multiplicity) L0: 0, 4**3; L1: 4**6; L2: 0, 4**3` |
| 180 | `84f448c5` | `Row` | `3-sphere as boundary of Delta^4` | `f = (5,10,10,5), chi = 0, Betti over Q = (1,0,0,1), spectra (eigenvalue**multiplicity) L0: 0, 5**4; L1: 5**10; L2: 5**10; L3: 0, 5**4` |
| 181 | `7c4449bf` | `Row` | `Octahedron surface` | `f = (6,12,8), chi = 2, Betti over Q = (1,0,1), spectra (eigenvalue**multiplicity) L0: 0, 4**3, 6**2; L1: 2**3, 4**6, 6**3; L2: 0, 2**3, 4**3, 6` |
| 182 | `da614ac1` | `Row` | `Icosahedron surface` | `f = (12,30,20), chi = 2, Betti over Q = (1,0,1), spectra (eigenvalue**multiplicity) L0: 0, 2.76393**3, 6**5, 7.23607**3; L1: 0.76393**3, 2**5, 2.76393**3, 3**4, 5**4, 5.23607**3, 6**5, 7.23607**3; L2: 0, 0.76393**3, 2**5, 3**4, 5**4, 5.23607**3` |
| | | | **Surfaces with other topology** | |
| 183 | `6e1b3434` | `Row` | `Real projective plane (6-vertex)` | `f = (6,15,10), chi = 1, Betti over Q = (1,0,0), over F2 = (1,1,1), spectra (eigenvalue**multiplicity) L0: 0, 6**5; L1: 0.76393**3, 3**4, 5.23607**3, 6**5; L2: 0.76393**3, 3**4, 5.23607**3` |
| 184 | `4e506f58` | `Row` | `Torus triangulated 3 x 3` | `f = (9,27,18), chi = 0, Betti over Q = (1,2,1), spectra (eigenvalue**multiplicity) L0: 0, 6**6, 9**2; L1: 0**2, 1.26795**6, 3**4, 4.73205**6, 6**7, 9**2; L2: 0, 1.26795**6, 3**4, 4.73205**6, 6` |
| 185 | `2be86b10` | `Row` | `Torus triangulated 4 x 4` | `f = (16,48,32), chi = 0, Betti over Q = (1,2,1), spectra (eigenvalue**multiplicity) L0: 0, 4**6, 8**9; L1: 0**2, 0.76393**6, 2**9, 4**15, 5.23607**6, 6, 8**9; L2: 0, 0.76393**6, 2**9, 4**9, 5.23607**6, 6` |
| 186 | `21654069` | `Row` | `Klein bottle triangulated 4 x 3` | `f = (12,36,24), chi = 0, Betti over Q = (1,1,0), over F2 = (1,2,1), spectra (eigenvalue**multiplicity) L0: 0, 3.17157, 4.58579**2, 6**2, 7.41421**2, 8**3, 8.82843; L1: 0, 0.35425**2, 0.58579, 0.899**2, 1.74072**2, 2**4, 2.58579, 3.17157, 3.41421, 4**4, 4.25928**2, 4.58579**2, 5.101**2, 5.41421, 5.64575**2, 6**2, 7.41421**2, 8**3, 8.82843; L2: 0.35425**2, 0.58579, 0.899**2, 1.74072**2, 2**4, 2.58579, 3.41421, 4**4, 4.25928**2, 5.101**2, 5.41421, 5.64575**2` |
| | | | **Surfaces with boundary** | |
| 187 | `dc661c85` | `Row` | `Annulus 3 x 1` | `f = (6,12,6), chi = 0, Betti over Q = (1,1,0), spectra (eigenvalue**multiplicity) L0: 0, 4**3, 6**2; L1: 0, 1, 2**2, 4**5, 5, 6**2; L2: 1, 2**2, 4**2, 5` |
| 188 | `424635c1` | `Row` | `Annulus 4 x 2` | `f = (12,28,16), chi = 0, Betti over Q = (1,1,0), spectra (eigenvalue**multiplicity) L0: 0, 2, 2.76393**2, 4**2, 6**3, 7.23607**2, 8; L1: 0, 0.43845, 1**2, 1.43845, 2**4, 2.76393**2, 3**2, 4**5, 4.56155, 5**2, 5.56155, 6**3, 7.23607**2, 8; L2: 0.43845, 1**2, 1.43845, 2**3, 3**2, 4**3, 4.56155, 5**2, 5.56155` |
| 189 | `599990b3` | `Row` | `Moebius strip 5 x 1` | `f = (10,20,10), chi = 0, Betti over Q = (1,1,0), spectra (eigenvalue**multiplicity) L0: 0, 1.63853, 1.88509, 3.83255, 4.2541, 5**2, 5.86081, 6, 6.52892; L1: 0, 1.09789**2, 1.63853, 1.82443**2, 1.88509, 3**2, 3.83255, 4.17557**2, 4.2541, 4.90211**2, 5**2, 5.86081, 6, 6.52892; L2: 1.09789**2, 1.82443**2, 3**2, 4.17557**2, 4.90211**2` |


#### P03.C03 Cup Product, Cell Complexes And Duality At Cochain Level  (leaves 190..206, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 190 | `1706ec3d` | `Rule` | `Alexander-Whitney Cup Product` | `for ordered simplices sigma = [v_0, ..., v_(p+q)] and cochains alpha in C**p, beta in C**q, (alpha cup beta)(sigma) = alpha([v_0..v_p]) * beta([v_p..v_(p+q)]), the discrete wedge product at the cochain level (associative, unit the constant 0-cochain 1)` |
| 191 | `eb5bdf21` | `Rule` | `Leibniz Rule For The Cup Product` | `delta(alpha cup beta) = delta alpha cup beta + (-1)**p alpha cup delta beta exactly, checked on random integer cochains of the 4 x 4 triangulated torus for degree pairs (0,1), (1,0), (0,0), (1,1)` |
| 192 | `e17fb8b5` | `Rule` | `Cup Product Is Not Graded Commutative On Cochains` | `alpha cup beta differs from (-1)**(p*q) beta cup alpha already for random 1-cochains on the triangulated torus (checked); graded commutativity holds only up to a coboundary (cup-1 product), hence on cohomology, which is why discrete wedge products lose antisymmetry unless other (Whitney, Hirani) products are used` |
| 193 | `7de48fdc` | `Rule` | `Cohomology Ring Of The Torus: H*(T**2; Z) (total cohomology) is the exterior algebra on two degree-one generators a, b with a cup b = -b cup a generating H**2 and a cup a = 0; the cup product pairing H**1 x H**1` | `H**2 is the intersection form (Poincare duality)` |
| 194 | `2717d168` | `Rule` | `Poincare Duality On Triangulated Manifolds` | `for a closed oriented n-manifold triangulation the barycentric dual cell complex has k-cells dual to (n - k)-simplices and the dual boundary matrices are transposes of the primal ones up to signs (the boundary of the dual cell star of a vertex is the dual of the link), so H_k = H**(n-k) as vector spaces (beta_k = beta_(n-k): checked for the sphere, torus and cubical 3-torus Betti sequences (1,3,3,1))` |
| 195 | `81dda819` | `Rule` | `Regular Cell Complex` | `a finite complex of closed cells whose attaching maps are homeomorphisms onto subcomplexes; incidence numbers [sigma : tau] in {-1, 0, 1} satisfy partial partial = 0 and the Hodge theory of this catalogue applies unchanged (quadrilateral, hexahedral, polygonal and cubical meshes)` |
| 196 | `fe348e90` | `Rule` | `Cubical And Product Complexes` | `the product of cell complexes has chain complex the tensor product of the chain complexes (Kunneth theorem), beta_n(K x L) = sum_(i+j=n) beta_i(K) beta_j(L) over a field; the cubical d-torus has beta = C(d,k) as the product of d circles` |
| 197 | `c67a0ea1` | `Rule` | `Dual Of A Primal-Dual Pair` | `if (K, K*) is a primal-dual pair of cell complexes of a closed oriented n-manifold then C_k(K) and C_(n-k)(K*) have equal dimension f_k and the dual coboundary d_(n-k-1) on K* is the transpose of the primal boundary d_k**T up to signs, so the primal Hodge Laplacian L_k and the dual one L_(n-k) are related by the star` |
| 198 | `2468aa41` | `Rule` | `Nerve And Cech Complex` | `the nerve of a cover has simplices for finite subfamilies with nonempty intersection; if all nonempty intersections are contractible then the nerve is homotopy equivalent to the cover union (nerve theorem), which underlies persistent Hodge Laplacians of point clouds` |
| 199 | `e3f27a8e` | `Rule` | `Collapse And Simple Homotopy` | `removing a free face with its coface (elementary collapse) preserves homotopy type, hence all Betti numbers and chi; a complex collapsing to a point has all beta_k = 0 for k > 0, e.g. every full simplex` |
| 200 | `ca7b8fe9` | `Rule` | `Discrete Morse Function (Forman 1998)` | `f on the simplices with, for each simplex sigma, at most one face tau (of codimension one) with f(tau) >= f(sigma) and at most one coface with f <= f(sigma); the pairing of such cells is a gradient vector field and unpaired cells are critical` |
| 201 | `ecf248ab` | `Rule` | `Discrete Morse Inequalities` | `with m_k the number of critical k-cells, m_k >= beta_k(K; F) for every field F (weak Morse inequalities) and sum_k (-1)**k m_k = chi(K); the strong inequalities are sum_(i=0..k) (-1)**(k-i) m_i >= sum_(i=0..k) (-1)**(k-i) beta_i` |
| 202 | `c482c9d7` | `Rule` | `Morse Complex` | `K is homotopy equivalent to a CW complex with m_k cells of dimension k, whose boundary matrices are computed by summing signed gradient paths between critical cells (Forman); algorithms: coreduction and reduction by acyclic matchings (Harker-Mischaikow-Mrozek-Nanda), giving near-linear time homology of large complexes` |
| 203 | `b3d5d8b2` | `Rule` | `Acyclic Matching And Cycles` | `a matching on the Hasse diagram of K is a discrete gradient vector field iff it has no closed V-path (directed cycles in the modified Hasse diagram), tested in linear time by a depth first search` |
| 204 | `29f4cb75` | `Rule` | `Tree-Cotree Decomposition` | `for a connected cell complex that is a 2-manifold with spanning tree T of the primal graph and spanning tree C* of the dual edges not in T, the remaining 2*g edges generate H_1 (Eppstein), so a homology basis is obtained in O(n) time; the same tree-cotree edges give a gauge for edge-based Poisson problems on surfaces` |
| 205 | `460d3ef0` | `Rule` | `Graph Clique Complex` | `the clique complex of a graph has a k-simplex for each (k + 1)-clique; for K4 it is the full 3-simplex (f = (4, 6, 4, 1)) with all Betti numbers zero beyond beta_0, for K3,3 it equals the graph (beta_1 = 4)` |
| 206 | `acc42fc5` | `Rule` | `Vietoris-Rips Complex` | `the clique complex of the proximity graph at scale r; its Hodge Laplacians and persistent versions (Wang-Nguyen-Wei, Memoli-Wan-Wang persistent Laplacians) give spectral summaries beyond Betti numbers, with eigenvalue lower bounds controlling the stability of homology classes` |


### Part P04 — DISCRETE EXTERIOR CALCULUS ON SIMPLICIAL MESHES  (leaves 207..266)


#### P04.C01 Primal And Dual Complexes  (leaves 207..216, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 207 | `a91b599d` | `Rule` | `Discrete Differential Form` | `a discrete k-form is a k-cochain, i.e. the real values alpha(sigma) = integral of the smooth k-form over each oriented k-simplex sigma (the de Rham map); it lives on the primal complex K or on the dual cell complex *K, giving primal and dual forms (Hirani 2003, Desbrun-Hirani-Leok-Marsden)` |
| 208 | `e80d7529` | `Rule` | `Discrete Exterior Derivative` | `d_k is the coboundary (transpose of the boundary matrix), <d alpha, sigma> = <alpha, partial sigma>; d d = 0, d commutes with the de Rham map exactly, and the same incidence matrix serves every metric (d is topological)` |
| 209 | `b492fa51` | `Rule` | `Discrete Stokes Theorem` | `for any chain c in C_(k+1), <d alpha, c> = <alpha, partial c> holds exactly by definition of d (the discrete Stokes theorem is an identity, not an approximation); metric information enters only through the Hodge star` |
| 210 | `03d9c936` | `Rule` | `Circumcentric Dual Complex` | `the dual cell *sigma of a k-simplex sigma of an n-dimensional complex is the convex (n - k)-dimensional cell spanned by the circumcenters of the simplices containing sigma (the Voronoi cell for k = 0, the segment joining the two circumcenters of adjacent triangles for an interior edge in 2D); *sigma meets sigma orthogonally at the circumcentric points` |
| 211 | `b0df3cab` | `Rule` | `Barycentric Dual Complex` | `the same construction with barycentres instead of circumcenters (medial-axis style dual); it is always contained in the simplices but is not orthogonal to the primal edges, so the diagonal Hodge star loses its consistency` |
| 212 | `91a0653b` | `Rule` | `Well-Centred Complex` | `every simplex of K contains its circumcenter in its interior (all triangle angles acute in 2D, all tetrahedra well-centred in 3D); then all dual volumes are positive, the dual is a genuine cell complex and the diagonal star is positive definite (Hirani 2003, VanderZee-Hirani-Guoy-Ramos)` |
| 213 | `80178eb9` | `Rule` | `Delaunay Mesh` | `circumcenters can lie outside their triangles (obtuse triangles), the dual edge lengths are signed (negative if the two circumcenters are crossed relative to the edge normal), the star_1 coefficient (cot a + cot b)/2 is nonnegative iff the two angles opposite the edge sum to at most pi, which is exactly the Delaunay edge condition` |
| 214 | `6d7c62d7` | `Rule` | `Dual Cell Orientation` | `the dual cell *sigma carries the orientation induced by the orientation of sigma and the ambient orientation such that sigma followed by *sigma has the orientation of the manifold; reapplying duality gives **sigma = (-1)**(k*(n-k)) sigma (Hirani Equation 3.1)` |
| 215 | `ea7c38ba` | `Rule` | `Weighted Delaunay And Power Duals` | `with positive vertex weights the weighted circumcenter (power diagram) gives a dual orthogonal to K with positive volumes whenever K is a regular (weighted Delaunay) triangulation; weights can fix negative dual edge lengths without moving vertices (Mullen-Memari-de Goes-Desbrun, HOT; Mercat)` |
| 216 | `81027917` | `Rule` | `Dual Complex Boundary Operator` | `the boundary of dual cells is the transpose of the primal coboundary (up to sign), partial *sigma^(k) = sum of the *(k+1)-cofaces; hence the dual exterior derivative d* on dual forms is the transpose of the primal boundary matrix, so no new incidence matrices are needed` |


#### P04.C02 Hodge Star, Codifferential And Laplace-de Rham Operator  (leaves 217..231, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 217 | `9eda45e8` | `Rule` | `Diagonal Discrete Hodge Star` | `(star alpha)(*sigma)/abs(*sigma) = alpha(sigma)/abs(sigma), i.e. the star maps the primal k-cochain alpha to the dual (n - k)-cochain with entries (abs(*sigma)/abs(sigma))*alpha(sigma); on primal indexing the matrix star_k = diag(abs(*sigma)/abs(sigma)) (Hirani Definition 6.1)` |
| 218 | `129dd8b8` | `Rule` | `Star Of Vertex Edge And Face In 2D` | `star_0 = area of the circumcentric dual cell (Voronoi area), star_1 = abs(dual edge)/abs(edge) = (cot alpha + cot beta)/2 for an interior edge (boundary edges: half the cot of the single angle for the clipped dual), star_2 = 1/area of the triangle (dual vertex is a point)` |
| 219 | `bf540495` | `Rule` | `Star In 3D` | `star_0 = Voronoi cell volume, star_1 = area of the dual face over edge length, star_2 = length of the dual edge over face area, star_3 = 1/volume of the tetrahedron` |
| 220 | `86877876` | `Rule` | `Star Applied Twice` | `the primal-to-dual star followed by the dual-to-primal star acts on k-forms as (-1)**(k*(n-k)) (Hirani Lemma 6.1), which is -1 on 1-forms in 2D and +1 on every degree in 3D (k*(3-k) is even)` |
| 221 | `facef589` | `Rule` | `Star Positivity` | `all diagonal entries are positive iff every simplex pair has positive primal and dual volumes (well-centred); for Delaunay but not well-centred meshes star_0 stays positive for 2D Delaunay (Voronoi areas are nonnegative) while star_1 is nonnegative` |
| 222 | `b0b8c59c` | `Rule` | `DEC Codifferential` | `delta = (-1)**(n*k + 1) star d star on (k+1)-forms (Hirani Definition 6.2, equivalent to the smooth Riemannian formula) and the discrete adjoint matrix delta_k = star_(k-1)**(-1) d_(k-1)**T star_k on primal k-forms, which is the adjoint of d_(k-1) in the star-weighted inner product <alpha, beta>_k = alpha**T star_k beta` |
| 223 | `64dd441e` | `Rule` | `Discrete Inner Product And Adjointness` | `<alpha, beta>_k = alpha**T star_k beta (diagonal weights); then <d alpha, beta>_(k+1) = <alpha, delta beta>_k holds exactly for the matrix delta_(k+1) = star_k**(-1) d_k**T star_(k+1)` |
| 224 | `3b642309` | `Rule` | `DEC Laplace-de Rham` | `Delta_k = d_(k-1) delta_k + delta_(k+1) d_k = d_(k-1) star_(k-1)**(-1) d_(k-1)**T star_k + star_k**(-1) d_k**T star_(k+1) d_k, self-adjoint and positive semidefinite in the star inner product, with L_k = star_k Delta_k symmetric positive semidefinite` |
| 225 | `bf1c88ea` | `Rule` | `DEC Laplacian On Functions` | `Delta_0 = star_0**(-1) d_0**T star_1 d_0, so (Delta_0 f)_i = (1/A_i) sum_(j ~ i) w_ij (f_i - f_j) with w_ij = star_1(ij) = (cot alpha_ij + cot beta_ij)/2 and A_i the circumcentric dual cell area, the cotan formula (positive sign convention)` |
| 226 | `e7feb989` | `Rule` | `DEC Dual Edge Length Equals Cot Weight` | `the signed distance between the circumcenters of two triangles sharing an edge, divided by the edge length, equals (cot alpha + cot beta)/2 (checked on 76 interior edges of a random planar Delaunay mesh, maximum difference 1e-13), so the DEC and finite element stiffness matrices agree` |
| 227 | `bacf787b` | `Rule` | `Dual Cell Area Equals Meyer Formula` | `the circumcentric (Voronoi) cell area of a vertex equals the sum over incident triangles of (abs(PR)**2*cot Q + abs(PQ)**2*cot R)/8 (checked on interior vertices of the same mesh to 5e-15), with signed contributions if a triangle is obtuse` |
| 228 | `69f20e94` | `Rule` | `Hodge Laplacian On 1-Forms (2D)` | `Delta_1 = d_0 star_0**(-1) d_0**T star_1 + star_1**(-1) d_1**T star_2 d_1, its two terms being the gradient-divergence part (exact forms) and the curl-curl part (coexact forms) of the Helmholtz decomposition of edge flows` |
| 229 | `fdcf2331` | `Rule` | `Primal Edge Gradient And Curl Operators` | `grad f = d_0 f (primal edge circulations), curl alpha = star_2 d_1 alpha (face circulation divided by the face area, a dual 0-form in 2D), div beta = star_0**(-1) d_0**T star_1 beta (net dual flux through the boundary of the dual cell divided by the dual cell area)` |
| 230 | `69c7dd9f` | `Rule` | `DEC Dual Divergence` | `for a primal 1-form beta the divergence is (div beta)_i = (1/A_i) sum_(j ~ i) w_ij beta_ij with beta_ij the edge circulation and w_ij the cot weights, the net flux of the rotated field through the boundary of the dual cell` |
| 231 | `7460c7a3` | `Rule` | `Hodge Star Is Metric Dependent` | `only star depends on the edge lengths (through the intrinsic geometry); changing the embedding without changing edge lengths leaves every DEC operator unchanged (isometry invariance of the DEC Laplacian, Hirani Section 6)` |


#### P04.C03 Triangle Cotangent And Dual Share Table (Computed, h-Free)  (leaves 232..242, 11 leaves)

| ord | key | kind | expression | cot of the three angles, circumcentric dual area shares per vertex, mixed-area shares |
|---:|:---|:---|:---|:---|
| | | | **Triangles with angles all at most 90 degrees** | |
| 232 | `6daa0801` | `Row` | `Equilateral (60, 60, 60)` | `cot = 0.577350 (each), Voronoi shares = 1/3 each, mixed = 1/3 each, sum of cot = sqrt(3) = 1.732051 (the minimum over all triangles)` |
| 233 | `61c3acdb` | `Row` | `Right isosceles (45, 45, 90)` | `cot = 1, 1, 0, Voronoi shares = 0.25, 0.25, 0.5, mixed same, sum of cot = 2` |
| 234 | `065aa0f7` | `Row` | `Right 30-60-90` | `cot = 1.732051, 0.577350, 0, Voronoi shares = 0.25, 0.25, 0.5, sum of cot = 2.309401` |
| 235 | `1fe0a59a` | `Row` | `Acute isosceles (50, 50, 80)` | `cot = 0.839100, 0.839100, 0.176327, Voronoi shares = 0.286989, 0.286989, 0.426022, sum of cot = 1.854526` |
| 236 | `b21801c4` | `Row` | `Scalene acute (45, 60, 75)` | `cot = 1, 0.577350, 0.267949, Voronoi shares = 0.288675, 0.316987, 0.394338, sum of cot = 1.845299` |
| | | | **Triangles with an obtuse angle** | |
| 237 | `0ac25c55` | `Row` | `Isosceles (40, 40, 100)` | `cot = 1.191754, 1.191754, -0.176327, Voronoi shares = 0.197465, 0.197465, 0.605069 (still positive), mixed shares = 0.25, 0.25, 0.5, sum of cot = 2.207180` |
| 238 | `6084ff79` | `Row` | `Isosceles (30, 30, 120)` | `cot = 1.732051, 1.732051, -0.577350, Voronoi shares = 0, 0, 1 (the two acute vertices get zero Voronoi area), mixed shares = 0.25, 0.25, 0.5, sum of cot = 2.886751` |
| | | | **Identities valid for every triangle (checked on 1000 random triangles)** | |
| 239 | `fdf23df9` | `Row` | `Sum of cotangents` | `cot A + cot B + cot C = (a**2 + b**2 + c**2)/(4*Area) >= sqrt(3) (Weitzenboeck/Hadwiger-Finsler type inequality)` |
| 240 | `0d9c64dd` | `Row` | `Cotangent product identity` | `cot A*cot B + cot B*cot C + cot C*cot A = 1` |
| 241 | `c90b0be4` | `Row` | `Cotangent from side lengths` | `cot A = (b**2 + c**2 - a**2)/(4*Area) with a opposite A` |
| 242 | `5c57cb89` | `Row` | `Voronoi shares sum to the area` | `the three shares (abs(PR)**2*cot Q + abs(PQ)**2*cot R)/(8*Area) sum to 1 exactly, even for an obtuse triangle (for an isosceles triangle the share of each acute vertex is positive for obtuse angle below 120 degrees, zero at 120 and negative above: -0.0155 at 121, -0.1999 at 130, -1.366 at 150)` |


#### P04.C04 Wedge Product, Interior Product, Flat And Sharp, Lie Derivative  (leaves 243..258, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 243 | `37146624` | `Rule` | `Discrete Wedge Product (Antisymmetrised Cup)` | `(alpha wedge beta)(sigma) = (1/(k+l+1)!) sum over permutations pi of the vertices of sgn(pi)*alpha([v_pi(0..k)])*beta([v_pi(k..k+l)]) is graded commutative (alpha wedge beta = (-1)**(k*l) beta wedge alpha) and satisfies d(alpha wedge beta) = d alpha wedge beta + (-1)**k alpha wedge d beta, but it is not associative; all three properties verified on random rational cochains of the 4 x 4 torus (associativity fails already for the degrees (0,0,1) and (0,1,1))` |
| 244 | `2d655559` | `Rule` | `Hirani Primal-Primal Wedge` | `a weighted sum of products of the two cochains over the (k+l)-simplex with weights from the volumes of circumcentric subdivision pieces; it reduces to the vertexwise product on 0-forms and is graded antisymmetric with the Leibniz rule, but associativity fails (Hirani 2003, Chapter 8)` |
| 245 | `425c2edf` | `Rule` | `Obstruction For Cochain Products` | `on simplicial cochains the cup product is associative and obeys Leibniz but is not graded commutative, while the antisymmetrised cup is graded commutative and obeys Leibniz but is not associative (both verified on the torus); a product with all properties exists only up to homotopy (E-infinity structure; Sullivan's piecewise polynomial forms are an exact commutative model over Q)` |
| 246 | `12625313` | `Rule` | `Whitney Wedge` | `the wedge product of the Whitney interpolants followed by the de Rham map, R(W alpha wedge W beta), satisfies the Leibniz rule exactly (because W and R commute with d) but is not associative` |
| 247 | `ebbd77db` | `Rule` | `Discrete Vector Field` | `a primal vertex-based or edge-based vector reconstruction (a piecewise constant vector per simplex) or a dual one; flat maps a vector field to a 1-form by edge integration (flat X)(e) = integral of X.t over e (midpoint rule (flat X)(e) = X(midpoint).(v_2 - v_1)) and sharp maps a 1-form back by a local reconstruction (Whitney, barycentric or primal-dual averaging, Hirani Section 7)` |
| 248 | `4f2321e9` | `Rule` | `Sharp Of A Constant Edge Field (Whitney)` | `the Whitney reconstruction of the edge circulation values of a constant vector field is exact on the triangle, so sharp flat X = X for constant X (and for linear fields, flat is exact and Whitney sharp has first-order error), the reason the Whitney sharp is preferred in the DEC Navier-Stokes solvers on surfaces` |
| 249 | `872efa88` | `Rule` | `Interior Product (Contraction) In DEC` | `i_X alpha for a discrete vector field X and a primal k-form is built from flat/sharp and wedge or from the discrete Cartan identity; the identities i_X i_X = 0 and i_X(alpha wedge beta) = i_X alpha wedge beta + (-1)**k alpha wedge i_X beta hold only up to the truncation error of the wedge (Hirani, Mohamed et al.)` |
| 250 | `69347385` | `Rule` | `Discrete Lie Derivative` | `L_X alpha = i_X d alpha + d i_X alpha (Cartan), implemented in DEC for incompressible Navier-Stokes on surface meshes (Mohamed-Hirani-Samtaney 2016); by construction it preserves the exactness structure d L_X = L_X d, which leads to a discrete Kelvin theorem for the convective term` |
| 251 | `b3f2b662` | `Rule` | `Circulation Preserving Fluids` | `the Euler equations in the Lie-derivative (vorticity) form partial_t u + L_u u = -dp with a circulation-conserving semi-Lagrangian pull-back of the 1-form along flow lines conserve circulation around every edge cycle exactly (Elcott-Tong-Kanso-Schroder-Desbrun, 2007), because pullback commutes with d and the stream function projection keeps du = vorticity` |
| 252 | `66307a1d` | `Rule` | `Discrete Conservation Of Vorticity` | `for the DEC advection step with exact pull-back the circulation around every closed edge loop is preserved to the accuracy of the characteristic tracing (since the pull-back of cochains along a flow map commutes with the coboundary)` |
| 253 | `9e0a987b` | `Rule` | `Discrete Helmholtz Projection In DEC` | `u = d phi + star**(-1) d**T (star psi) + harmonic with phi solved from Delta_0 phi = delta u and the coexact part from the dual Poisson problem; two sparse symmetric positive (semi)definite solves, each of the cotan type` |
| 254 | `6d6ae091` | `Rule` | `Poisson Equation In DEC Form` | `d star d u = star f (Crane): the left side is the integral of the Laplacian over each dual cell (conformal Laplacian on surfaces), the right side the integral of f; the resulting matrix is the cotan stiffness matrix C, so C u = star_0 f (positive convention C u = -star_0 f_laplace)` |
| 255 | `744baae9` | `Rule` | `Darcy Flow In DEC (Hirani-Nakshatrala-Chaudhry)` | `the pressure p (primal 0-form) and the flux u (dual 1-form) with u = -k grad p discretised as star_1-weighted and div u = f as a dual coboundary give the mixed Darcy system whose solution is exactly flux-conservative on every dual cell` |
| 256 | `3068a06b` | `Rule` | `DEC Navier-Stokes On Surfaces` | `Mohamed-Hirani-Samtaney discretise incompressible Navier-Stokes over surface simplicial meshes with vertex pressure and dual edge velocity cochains and a Lie-derivative treatment of the convective term, with numerical convergence studies on structured and unstructured surface meshes` |
| 257 | `3599ee16` | `Rule` | `DEC Maxwell Equations` | `with E a primal 1-form, B a primal 2-form (or dual-primal), d E = -partial_t B, d star H = partial_t D + J, constitutive laws via the Hodge stars; star of the permittivity and permeability give the Yee scheme on Cartesian grids and Delaunay-Voronoi generalisations (Bossavit-Kettunen, Teixeira, Stern et al.)` |
| 258 | `0a721cfa` | `Rule` | `Hodge Decomposition By DEC Solves` | `for a 1-form u on a closed surface solve L_0 phi = delta u and L_2 psi = d u (star scalings), then u = d phi + star d psi + h with h harmonic of dimension 2g, computed by projection of the remainder onto ker L_1 (cohomology basis) which needs 2g additional solves or tree-cotree generators` |


#### P04.C05 Quality, Convergence And Failure Modes Of DEC  (leaves 259..266, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 259 | `372adf8f` | `Rule` | `Pointwise Truncation Of The Cotan Laplacian (Measured)` | `on the unit square with the right-triangle (regular) mesh and f = sin(2*x)*cos(3*y), the maximum error of the DEC/Meyer-area Laplacian at interior vertices is 0.1167, 0.0309, 0.0079 for n = 8, 16, 32 (ratios 3.77, 3.94, second order), identical for one or alternating diagonal directions` |
| 260 | `56c792cf` | `Rule` | `Cotan Laplacian On Jittered Meshes (Measured)` | `the same test with interior vertices jittered randomly by 0.2*h gives maximum errors 2.10, 3.26, 3.36 (no convergence) and with jitter 0.5*h**2 gives 0.703, 0.417, 0.255 (ratios 1.7 and 1.6, between first and second order), so pointwise consistency needs near-symmetric (parallelogram-type) vertex patterns` |
| 261 | `2b2d8124` | `Rule` | `Convergence In Weak Norms` | `despite the pointwise failure, Dirichlet and Poisson solutions of the cotan Laplacian converge in the energy norm and in L2 for shape-regular meshes (finite element equivalence for the stiffness matrix with lumped or consistent mass), the effective mechanism being averaging over many vertices` |
| 262 | `77bfd2c1` | `Rule` | `DEC Convergence Theory` | `for DEC discretisations of Poisson problems on well-centred shape regular meshes the discrete solutions converge to the continuous one in discrete H**1-type norms under extra regularity or symmetry assumptions on the mesh (Schulz-Tsogtgerel, Discrete Comput Geom 63, 2020), while pointwise Laplacian consistency is only first order or worse on generic meshes` |
| 263 | `e992c225` | `Rule` | `Dependence On Mesh Quality: if a vertex has a triangle with angle near pi the cot weights blow up as 1/sin(angle) (cot` | `-inf for angle -> pi), the Laplacian matrix loses the M-matrix structure, and negative weights make the discrete maximum principle fail (see the cotangent part and the fallback methods)` |
| 264 | `db97635a` | `Rule` | `Non-Well-Centred Meshes` | `for obtuse triangles the circumcentric dual has negative signed volumes if star_1 or star_0 is evaluated naively; fixes are mixed area, weighted duals (power diagram), local remeshing to Delaunay or intrinsic Delaunay, or clamping with loss of linear precision (computed: clamping the negative cotan weights of a non-Delaunay planar mesh raises the linear-precision error at interior vertices from 6e-15 to 1.6)` |
| 265 | `27df8620` | `Rule` | `Lumping And Non-Diagonal Stars` | `the Galerkin Hodge star (Whitney mass matrices M_k) is symmetric positive definite for every shape-regular triangulation but not diagonal; its inverse is dense, so the codifferential delta = M**(-1) d**T M would need a solve; lumped (diagonal) stars make delta sparse and are consistent for Delaunay or well-centred meshes (Hiptmair 2001, Discrete Hodge operators)` |
| 266 | `b1cbeb47` | `Rule` | `Diagonal Star Failure On Anisotropic Meshes` | `a diagonal star requires primal-dual orthogonality; on strongly anisotropic or highly stretched meshes the lumped star is inconsistent for the 1-form Laplace and the Whitney mass matrix (or a Galerkin star with inverse approximated by a sparse approximate inverse) should replace it` |


### Part P05 — WHITNEY FORMS AND FINITE ELEMENT EXTERIOR CALCULUS  (leaves 267..338)


#### P05.C01 Barycentric Coordinates And Simplex Integrals  (leaves 267..275, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 267 | `b2f6fc06` | `Rule` | `Barycentric Coordinates` | `for an n-simplex T with vertices x_0..x_n the coordinates lambda_i are the affine functions with lambda_i(x_j) = delta_ij, sum_i lambda_i = 1, so sum_i grad lambda_i = 0 and sum_i lambda_i*x_i = x` |
| 268 | `8b4dc96c` | `Rule` | `Gradients Of Barycentric Coordinates` | `grad lambda_i is normal to the face opposite x_i and points toward x_i with length 1/h_i (h_i the height from x_i); in 2D grad lambda_i = J*(x_(i+2) - x_(i+1))/(2*Area) with J the counterclockwise rotation by 90 degrees (indices cyclic)` |
| 269 | `fc77bdad` | `Rule` | `Cross Product Of Gradients In 2D` | `grad lambda_i x grad lambda_j = 1/(2*Area) for (i, j, k) a counterclockwise cyclic triple (checked exactly on a random rational triangle)` |
| 270 | `81f4190d` | `Rule` | `Gradient Dot Products In 2D` | `Area*grad lambda_i . grad lambda_j = -(1/2)*cot theta_k for i different from j (theta_k the angle at the vertex opposite the edge ij), and Area*abs(grad lambda_i)**2 = (cot theta_j + cot theta_k)/2: the stiffness matrix of P1 elements is the cotan matrix` |
| 271 | `e87ab50e` | `Rule` | `Simplex Monomial Integrals` | `integral over T of lambda_0**a_0 ... lambda_n**a_n = n!*abs(T)*a_0! ... a_n!/(n + a_0 + ... + a_n)!, exact (used to compute all local matrices with rational arithmetic)` |
| 272 | `5ed72ac7` | `Rule` | `P1 Mass Matrix` | `M_ij = integral lambda_i*lambda_j = abs(T)*(1 + delta_ij)/((n + 1)*(n + 2)), i.e. abs(T)/12*(1 + delta_ij) in 2D and abs(T)/20*(1 + delta_ij) in 3D (row sums abs(T)/(n + 1), the lumped mass)` |
| 273 | `293bf331` | `Rule` | `P1 Stiffness On The Reference Triangle And Tetrahedron` | `reference triangle (0,0), (1,0), (0,1) has K = [[1, -1/2, -1/2], [-1/2, 1/2, 0], [-1/2, 0, 1/2]]; reference tetrahedron (0, e_1, e_2, e_3) has 6*K = [[3, -1, -1, -1], [-1, 1, 0, 0], [-1, 0, 1, 0], [-1, 0, 0, 1]] (each row sums to zero, computed exactly)` |
| 274 | `0a63ef41` | `Rule` | `P1 Mass On The Reference Tetrahedron` | `120*M = [[2,1,1,1],[1,2,1,1],[1,1,2,1],[1,1,1,2]] (volume 1/6, from the monomial formula)` |
| 275 | `d647630c` | `Rule` | `Affine Maps And Piola Transforms: with F(x) = B x + b mapping the reference simplex to T the covariant Piola map u` | `B**(-T) u_ref preserves tangential traces (curl-conforming, 1-forms) and the contravariant Piola map u -> (1/det B) B u_ref preserves normal traces (div-conforming, (n-1)-forms); Whitney forms transform by pull-back, W_sigma on T equals F pulled back from W_sigma on the reference simplex` |


#### P05.C02 Whitney Forms (Definition And Properties)  (leaves 276..288, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 276 | `eaa32eb5` | `Rule` | `Whitney Form Of A Simplex` | `for sigma = [i_0, ..., i_k] the Whitney k-form is W_sigma = k! * sum_(r=0..k) (-1)**r lambda_(i_r) d lambda_(i_0) wedge ... (omit d lambda_(i_r)) ... wedge d lambda_(i_k) (Whitney 1957, Geometric Integration Theory); W_i = lambda_i for vertices` |
| 277 | `f5754de5` | `Rule` | `Whitney 1-Form` | `W_(ij) = lambda_i d lambda_j - lambda_j d lambda_i, vector proxy lambda_i grad lambda_j - lambda_j grad lambda_i (the lowest-order Nedelec edge element); its tangential component along the edge ij is the constant 1/length and its tangential trace vanishes on every edge not containing both i and j` |
| 278 | `a2594b82` | `Rule` | `Whitney 2-Form` | `W_(ijk) = 2*(lambda_i d lambda_j wedge d lambda_k + lambda_j d lambda_k wedge d lambda_i + lambda_k d lambda_i wedge d lambda_j), vector proxy 2*(lambda_i grad lambda_j x grad lambda_k + cyclic) (the lowest-order Raviart-Thomas face element on tetrahedra)` |
| 279 | `b494f443` | `Rule` | `Whitney 3-Form` | `W_(ijkl) = dvol/abs(T) (piecewise constant), with integral 1 over its tetrahedron` |
| 280 | `037074af` | `Rule` | `Whitney Duality With The De Rham Map` | `R W = identity on cochains, i.e. the integral over the simplex tau of W_sigma is delta_(sigma tau) (checked exactly: W_(01) has circulation 1, 0, 0 on the three edges of a random rational triangle, and the analogous statements for W_(12), W_(02))` |
| 281 | `ddee0de8` | `Rule` | `Whitney Map Commutes With d` | `d W = W d on cochains (exactness of the Whitney complex), because d W_sigma = sum over cofaces; hence W R = projection onto Whitney forms commuting with d and the discrete complex is the cochain complex of K` |
| 282 | `65f239cf` | `Rule` | `Whitney Space Dimension` | `the space of Whitney k-forms has dimension f_k = C(n + 1, k + 1) per simplex and equals P_1^- Lambda^k(T), the first family of FEEC at lowest order` |
| 283 | `527ed7f2` | `Rule` | `Whitney Forms Conformity` | `W_sigma has continuous tangential trace across k-faces (so lies in H(d) of the mesh), enabling global H(curl)-conforming (1-forms in 3D) and H(div)-conforming (2-forms in 3D) discretisations with one degree of freedom per k-simplex` |
| 284 | `d11646f0` | `Rule` | `Curl Of A Whitney Edge Function` | `curl W_(ij) = 2 grad lambda_i x grad lambda_j is constant on the element; in 2D the scalar curl of W_(ij) equals 1/abs(T) for a counterclockwise edge (its circulation around the triangle is 1)` |
| 285 | `17a61e5c` | `Rule` | `Divergence Of A Whitney Face Function` | `div W_(ijk) = +-1/abs(T) (sign by orientation relative to the outward normal of the face ijk), computed for the four faces of the reference tetrahedron: +6, -6, +6, -6 = +-1/V` |
| 286 | `660fb0c1` | `Rule` | `Whitney Space Contains Constants` | `every constant k-form lies in the Whitney space P_1^- Lambda^k; the Whitney 1-forms in 3D are the fields a + b x r with a, b in R**3 (dimension 6), in 2D the fields a + c*J*r (dimension 3), exactly the lowest order Nedelec and rotated Raviart-Thomas spaces` |
| 287 | `c3c3088b` | `Rule` | `Sum Rules Of Whitney Forms` | `sum_i W_i = 1 (partition of unity), sum over edges of W_(ij) * (value difference f_j - f_i) = Whitney interpolant of grad f equals grad of the P1 interpolant of f (exactness: W(d f) = d(W f))` |
| 288 | `1b9a59d2` | `Rule` | `Dodziuk-Patodi Convergence` | `eigenvalues and eigenforms of the Hodge Laplacian built from Whitney forms (Dodziuk-Patodi 1976, Dodziuk 1976) converge to those of the smooth Hodge Laplacian under mesh refinement with bounded aspect ratio, the first convergence theory of discrete Hodge theory` |


#### P05.C03 Local Matrices (Exact, Rational)  (leaves 289..297, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 289 | `86e24c49` | `Rule` | `Whitney 1-Form Mass Formula` | `integral W_(ij).W_(kl) = M_ik*g_jl - M_il*g_jk - M_jk*g_il + M_jl*g_ik with M_ab = integral lambda_a*lambda_b and g_ab = grad lambda_a.grad lambda_b, valid in every dimension (verified by exact quadrature on a random rational triangle and by direct monomial integration on the tetrahedron)` |
| 290 | `e4b62f18` | `Rule` | `Whitney Edge Mass On The Unit Right Triangle` | `for edges (01), (12), (20): [[1/3, 0, -1/6], [0, 1/6, 0], [-1/6, 0, 1/3]] (exact)` |
| 291 | `0096fc54` | `Rule` | `Whitney Curl-Curl On A Triangle` | `the scalar curl of W_e is 1/abs(T) for ccw edges, so the local curl-curl matrix is (1/abs(T))*s s**T with s = (1, 1, 1) for edges oriented counterclockwise (rank one)` |
| 292 | `c788f587` | `Rule` | `Whitney Edge Mass On The Reference Tetrahedron` | `with edges ordered (01), (02), (03), (12), (13), (23), 120 times the mass matrix is the block matrix with the 3 x 3 block [[10, 5, 5], [5, 10, 5], [5, 5, 10]] for the edges at vertex 0 and the block [[4, 1, -1], [1, 4, 1], [-1, 1, 4]] for the edges (12), (13), (23), zero off the blocks (positive definite, rank 6; matches direct integration of the barycentric monomials)` |
| 293 | `050b1b36` | `Rule` | `Whitney Edge Curl-Curl On The Reference Tetrahedron` | `6 times the curl-curl matrix has rows (8, -4, -4, 4, 4, 0), (-4, 8, -4, -4, 0, 4), (-4, -4, 8, 0, -4, -4), (4, -4, 0, 4, 0, 0), (4, 0, -4, 0, 4, 0), (0, 4, -4, 0, 0, 4), with rank 3 = dimension of the image of curl = number of vertices minus 1 (the kernel is the gradient space of dimension 3)` |
| 294 | `1c500b66` | `Rule` | `Kernel Of The Curl-Curl Matrix` | `on a mesh with V vertices, dim ker(curl-curl) on the Whitney edge space equals V - 1 + beta_1 (gradients of P1 functions plus harmonic classes), so the shifted matrix curl-curl + tau*M has a large near-nullspace requiring special solvers (Hiptmair-Xu, AMS)` |
| 295 | `221531a6` | `Rule` | `Whitney Face Mass On The Triangle (Scalar 2-Form)` | `the 2-form basis W_(012) = 1/abs(T) gives mass integral W**2 = 1/abs(T) (the star_2 of the diagonal DEC star, exactly)` |
| 296 | `7058e5dd` | `Rule` | `Lumped Whitney Mass Versus Circumcentric Star` | `row-sum lumping of the Whitney 1-form mass matrix on the reference right triangle gives the positive diagonal (1/6, 1/6, 1/6), whereas the circumcentric DEC weights (cot/2 per triangle) are (1/2, 0, 1/2) for the legs and hypotenuse; the two diagonal operators are different and the relationship of lumped Galerkin and diagonal DEC stars is studied by Hiptmair (Discrete Hodge operators, 2001)` |
| 297 | `083ca564` | `Rule` | `Whitney Mass Matrix Positivity` | `for a nondegenerate simplex all Whitney mass matrices are symmetric positive definite (Gram matrices of linearly independent forms), with condition numbers growing as the aspect ratio squared` |


#### P05.C04 Spaces P_r Lambda^k And P_r^- Lambda^k (Arnold-Falk-Winther)  (leaves 298..309, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 298 | `845f406d` | `Rule` | `Polynomial Differential Forms` | `P_r Lambda^k(T) = k-forms on the n-simplex T with polynomial coefficients of degree at most r, dimension C(r + n, n)*C(n, k); the two families of FEEC are P_r Lambda^k and P_r^- Lambda^k with P_(r-1) Lambda^k subset P_r^- Lambda^k subset P_r Lambda^k` |
| 299 | `e5d6ca5a` | `Rule` | `Koszul Differential` | `kappa omega = i_x omega (contraction with the position vector field x), mapping homogeneous (k+1)-forms of degree s to homogeneous k-forms of degree s + 1; with H_s Lambda^k the homogeneous polynomial forms, P_r^- Lambda^k = P_(r-1) Lambda^k + kappa H_(r-1) Lambda^(k+1) (direct sum)` |
| 300 | `6d5b11c2` | `Rule` | `Dimension Of P_r^- Lambda^k` | `dim = C(r + n, n - k)*C(r + k - 1, k), verified by brute-force rank of the explicit spanning set (P_(r-1) Lambda^k and kappa of the homogeneous (r-1)-degree (k+1)-forms) for n = 1, 2, 3 and r = 1, 2, 3 and all k` |
| 301 | `66beec52` | `Rule` | `Degrees Of Freedom Of P_r^- Lambda^k` | `on each d-face f (d >= k) the moments integral over f of (trace of u) wedge q with q in P_(r+k-d-1) Lambda^(d-k)(f), total count sum_(d=k..n) C(n + 1, d + 1)*dim P_(r+k-d-1) Lambda^(d-k)(R**d) = dim P_r^- Lambda^k (verified for n <= 4, r <= 5, all k)` |
| 302 | `e7ebc4db` | `Rule` | `Degrees Of Freedom Of P_r Lambda^k` | `on each d-face f (d >= k) the moments with q in P_(r+k-d)^- Lambda^(d-k)(f), total sum_d C(n + 1, d + 1)*dim P_(r+k-d)^- Lambda^(d-k)(R**d) = dim P_r Lambda^k (verified for n <= 4, r <= 5, all k)` |
| 303 | `42bc1376` | `Rule` | `Complex Property: d maps P_r^- Lambda^k into P_r^- Lambda^(k+1) and P_r Lambda^k into P_(r-1) Lambda^(k+1); both sequences are exact on a simplex (contractible), P_r^- Lambda^0` | `P_r^- Lambda^1 -> ... -> P_r^- Lambda^n -> 0 with kernel of the first map the constants` |
| 304 | `9da3f2d1` | `Rule` | `Euler Characteristic Of The Polynomial Complexes` | `sum_(k=0..n) (-1)**k dim P_r^- Lambda^k = 1 and sum_k (-1)**k dim P_(r-k) Lambda^k = 1 for the exact complexes (checked from the tables: n = 3, r = 1: 4 - 6 + 4 - 1 = 1, r = 2: 10 - 20 + 15 - 4 = 1, r = 3: 20 - 45 + 36 - 10 = 1)` |
| 305 | `143a8299` | `Rule` | `Identification With Classical Elements n = 3` | `P_r^- Lambda^0 = Lagrange P_r, P_r^- Lambda^1 = Nedelec first kind degree r (r = 1 lowest, dimension 6), P_r^- Lambda^2 = Raviart-Thomas degree r (r = 1 is RT_0 of dimension 4), P_r^- Lambda^3 = discontinuous P_(r-1); P_r Lambda^1 = Nedelec second kind degree r (dimension 12 for r = 1), P_r Lambda^2 = Brezzi-Douglas-Marini degree r (BDM_1 dimension 12)` |
| 306 | `38555ccc` | `Rule` | `Identification n = 2` | `P_r^- Lambda^1 = Raviart-Thomas (rotated Nedelec first kind) with dimension 3, 8, 15 for r = 1, 2, 3; P_r Lambda^1 = BDM (rotated Nedelec second kind) with dimension 6, 12, 20; P_r^- Lambda^2 = P_(r-1) discontinuous (1, 3, 6)` |
| 307 | `8fcfb7a5` | `Rule` | `Global Degrees Of Freedom Of Lowest Order` | `the global dimension equals the number of k-simplices f_k of the mesh; for a tetrahedral mesh with V vertices, E edges, F faces, T tets the Whitney spaces have dimensions V, E, F, T (so lowest order Nedelec edge element has E unknowns)` |
| 308 | `c6935fc4` | `Rule` | `Nedelec First Kind Per-Entity DOFs (n = 3, k = 1)` | `r unknowns per edge, 2*C(r,2) = r*(r - 1) per face, 3*C(r,3) per interior, so degree 2 has 6*2 + 4*2 = 20 unknowns per tetrahedron (verified by the global formula)` |
| 309 | `5ec60ab5` | `Rule` | `Raviart-Thomas Per-Entity DOFs (n = 3, k = 2)` | `per face C(r + 1, 2) normal moments, per interior 3*C(r + 1, 3), with degree 1: 4 face unknowns, degree 2: 4*3 + 3 = 15 per tetrahedron (matches dim P_2^- Lambda^2 = 15)` |


#### P05.C05 Dimension Tables For n = 2 And n = 3 (r = 1, 2, 3, 4, 5, Exact)  (leaves 310..323, 14 leaves)

| ord | key | kind | expression | dimension for r = 1, 2, 3, 4, 5 on one simplex |
|---:|:---|:---|:---|:---|
| | | | **n = 2, full polynomial forms P_r Lambda^k** | |
| 310 | `588f9997` | `Row` | `P_r Lambda^0 (Lagrange)` | `3, 6, 10, 15, 21` |
| 311 | `df648187` | `Row` | `P_r Lambda^1 (BDM-type)` | `6, 12, 20, 30, 42` |
| 312 | `61f7c9a9` | `Row` | `P_r Lambda^2` | `3, 6, 10, 15, 21` |
| | | | **n = 2, trimmed polynomial forms P_r^- Lambda^k** | |
| 313 | `2b6d8ea6` | `Row` | `P_r^- Lambda^0` | `3, 6, 10, 15, 21` |
| 314 | `44c9399c` | `Row` | `P_r^- Lambda^1 (RT type)` | `3, 8, 15, 24, 35` |
| 315 | `296d8b80` | `Row` | `P_r^- Lambda^2` | `1, 3, 6, 10, 15` |
| | | | **n = 3, full polynomial forms P_r Lambda^k** | |
| 316 | `5ff7c683` | `Row` | `P_r Lambda^0` | `4, 10, 20, 35, 56` |
| 317 | `8ce8c843` | `Row` | `P_r Lambda^1 (Nedelec second kind)` | `12, 30, 60, 105, 168` |
| 318 | `3c3026a3` | `Row` | `P_r Lambda^2 (BDM)` | `12, 30, 60, 105, 168` |
| 319 | `60f7c816` | `Row` | `P_r Lambda^3` | `4, 10, 20, 35, 56` |
| | | | **n = 3, trimmed polynomial forms P_r^- Lambda^k** | |
| 320 | `2b6d8ea6` | `Row` | `P_r^- Lambda^0` | `4, 10, 20, 35, 56` |
| 321 | `3793fb10` | `Row` | `P_r^- Lambda^1 (Nedelec first kind)` | `6, 20, 45, 84, 140` |
| 322 | `7ec1e11f` | `Row` | `P_r^- Lambda^2 (Raviart-Thomas)` | `4, 15, 36, 70, 120` |
| 323 | `2a6d8d13` | `Row` | `P_r^- Lambda^3` | `1, 4, 10, 20, 35` |


#### P05.C06 Finite Element Exterior Calculus Theory  (leaves 324..338, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 324 | `59b103e3` | `Rule` | `Hilbert Complex` | `a sequence of Hilbert spaces W^k with closed densely defined operators d^k and ran d^k subset ker d^(k+1); the de Rham complex L2 Lambda^k with domain H Lambda^k (forms with d omega in L2) is the model, with H Lambda^0 = H1, H Lambda^1 = H(curl), H Lambda^2 = H(div), H Lambda^3 = L2 in 3D` |
| 325 | `194202f7` | `Rule` | `Closed Range And Poincare Inequality` | `if ran d^k is closed then there is C_P with norm(u) <= C_P*norm(d u) for u in the orthogonal complement of ker d (Z^k perp), true for the de Rham complex on bounded Lipschitz domains; this inequality and the compactness of the embedding give the Hodge decomposition and discrete spectrum` |
| 326 | `75349335` | `Rule` | `Abstract Hodge Decomposition` | `W^k = B^k (+) H^k (+) (Z^k)^perp with B^k = ran d^(k-1), Z^k = ker d^k = B^k (+) H^k and harmonic space H^k = Z^k cap ker d^*, whose dimension for the de Rham complex equals the k-th Betti number of the domain` |
| 327 | `c482743e` | `Rule` | `Abstract Hodge Laplacian Problem` | `find (sigma, u, p) in V^(k-1) x V^k x H^k with <sigma, tau> - <u, d tau> = 0, <d sigma, v> + <d u, d v> + <p, v> = <f, v>, <u, q> = 0 for all (tau, v, q), whose solution exists and is unique with stability constants controlled by the Poincare constant (Arnold-Falk-Winther 2006)` |
| 328 | `4b245895` | `Rule` | `Stability Of Mixed Hodge-Laplace Discretisation` | `if subspaces V_h^k subset V^k form a subcomplex (d V_h^k subset V_h^(k+1)) with bounded cochain projections pi_h^k commuting with d (uniformly in h), then the discrete mixed problem is stable and quasi-optimal: norm(sigma - sigma_h) + norm(u - u_h) + norm(p - p_h) + norm(d(sigma - sigma_h)) + norm(d(u - u_h)) <= C*(inf errors of the four spaces) (Arnold-Falk-Winther 2006)` |
| 329 | `3a8d14b9` | `Rule` | `Bounded Cochain Projections` | `Christiansen-Winther smoothed projections are L2-bounded and commute with d; they give the needed projections without extra regularity; Schoberl's projections give the same for non-uniform meshes` |
| 330 | `3512126b` | `Rule` | `Approximation Of Forms By P_r^- Lambda^k` | `for omega in H^s Lambda^k, 1 <= s <= r the L2 error of the best approximation is O(h**s), for d omega in H^s, 0 <= s <= r the error of d omega is O(h**s) (so the k-form converges at order r and its exterior derivative at order r); P_r Lambda^k converges one order higher in L2 (O(h**(r+1)) for omega in H^(r+1)) and order r for d omega` |
| 331 | `069348f3` | `Rule` | `Optimal Mixed Convergence (k = n, Poisson In Mixed Form)` | `with P_r^- Lambda^(n-1) = RT_(r-1) type spaces the flux converges at O(h**r) in L2 and the divergence O(h**r), the scalar variable O(h**r) (L2 error equal to the order of the P_(r-1) space), while P_r Lambda^(n-1) (BDM) gives flux O(h**(r+1))` |
| 332 | `7d3329e7` | `Rule` | `Hodge Laplacian Eigenvalue Problem` | `for a subcomplex with commuting bounded projections the discrete eigenvalues converge, with eigenvalue error of the order of the square of the eigenfunction approximation error (Boffi; Arnold-Falk-Winther), the property equivalent to absence of spurious modes` |
| 333 | `4d0cb9fa` | `Rule` | `Spurious Modes Of Nodal Maxwell Discretisations` | `Lagrange vector elements for curl curl u = lambda u produce spurious eigenvalues unrelated to the true spectrum; Nedelec edge elements have exact discrete kernel (gradients of P_r Lagrange) and no spurious modes by discrete compactness (Kikuchi 1987, Boffi 2000)` |
| 334 | `07f77ba6` | `Rule` | `Discrete Hodge Decomposition In FEEC` | `V_h^k = d V_h^(k-1) (+) harmonic_h (+) (d V_h^k adjoint complement) with dim harmonic_h = beta_k of the domain independent of h (for subcomplexes with the correct topology), so Betti numbers of a mesh equal those of the domain exactly` |
| 335 | `cc14473f` | `Rule` | `Commuting Interpolation Diagram` | `canonical interpolants (nodal for P_r, edge tangential moments for Nedelec, face normal moments for RT, L2 projection for P_(r-1) discontinuous) commute with d on smooth enough forms, e.g. div (RT interpolant) = L2 projection of div u onto P_(r-1) (the fact behind mass-conservative mixed methods)` |
| 336 | `58363018` | `Rule` | `Hybridisation Of FEEC` | `the mixed Hodge-Laplace problem can be hybridised with Lagrange multipliers on facets (Awanou-Fabien-Guzman-Stern), reducing the saddle point system to a symmetric positive definite system for the facet unknowns with local elimination of the interior unknowns` |
| 337 | `6fb9d64a` | `Rule` | `Poincare Lemma At Discrete Level` | `on a contractible mesh every cochain with d alpha = 0 is d beta (exactness of the Whitney complex), and a discrete primitive is computed by tree-based path integration or by a Hodge solve; for non-contractible meshes closed forms differ from exact by a harmonic class of dimension beta_k` |
| 338 | `3208e3d6` | `Rule` | `Higher Order Edge Elements` | `hierarchical basis functions (Webb 1999, Demkowicz hp) use gradients of higher order Lagrange basis functions in the span, so that the curl kernel is explicitly the gradient space (useful for Hiptmair smoothers)` |


### Part P06 — MIMETIC AND COMPATIBLE DISCRETISATIONS  (leaves 339..377)


#### P06.C01 Principles Of Mimetic Discretisation  (leaves 339..355, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 339 | `63bef001` | `Rule` | `Mimetic Principle` | `discretise grad, div and curl by matrices that satisfy exactly the structural identities of the continuous operators (exactness div curl = 0 and curl grad = 0, adjointness grad = -div**T in discrete inner products, Stokes and Green theorems, conservation laws, symmetry and positivity of the Laplacian) rather than only consistency of the truncation error (Bochev-Hyman 2006; Lipnikov-Manzini-Shashkov 2014)` |
| 340 | `f50453db` | `Rule` | `Prime And Derived Operators` | `choose the prime operator (usually DIV, from the exact Gauss theorem on cells) and define the derived operator GRAD = -DIV* as its adjoint with respect to the discrete inner products, which makes the discrete Laplacian DIV(K GRAD) symmetric negative semidefinite for any symmetric positive definite tensor K (support-operator method of Samarskii-Tishkin-Favorskii-Shashkov 1982 and Shashkov-Steinberg 1996)` |
| 341 | `c801546e` | `Rule` | `Discrete Inner Products` | `scalar inner product <p, q>_C = sum_cells V_c*p_c*q_c and flux inner product <u, v>_F = u**T M_F v with M_F symmetric positive definite local face-flux mass matrices, the discrete counterparts of the L2 products; adjointness is relative to these products` |
| 342 | `f13cfb43` | `Rule` | `Consistency And Stability Conditions (Brezzi-Lipnikov-Shashkov)` | `the local flux inner product M_E on a cell E must satisfy consistency M_E N_E = R_E (exact for the fluxes of linear pressures; N_E holds the face fluxes of the gradients of linear functions and R_E their cell-integrated values) and stability (v**T M_E v uniformly equivalent to the squared L2 norm of a Raviart-Thomas-type reconstruction of the flux v, with constants independent of the mesh), giving optimal order convergence for flux and pressure on polygonal and polyhedral meshes` |
| 343 | `a3070513` | `Rule` | `Mimetic Finite Difference Family` | `for the diffusion problem M_E = M_E^cons + M_E^stab where M_E^cons is built from N_E and R_E (exact on linear fluxes) and M_E^stab is a symmetric positive semidefinite stabilisation with M_E^stab N_E = 0 and spectrally equivalent scaling, so there is a whole family of methods with the same consistency and different stability matrices (Brezzi-Lipnikov-Simoncini 2005, M3AS)` |
| 344 | `c7a059c1` | `Rule` | `Mimetic Nodal Methods` | `the nodal (primal) mimetic methods place scalar unknowns at vertices and construct local stiffness matrices with consistency for linear functions and positive semidefinite stability terms (Brezzi-Buffa-Lipnikov 2009), the nodal counterpart of the face-flux mixed type; both are presented in a common framework in the review On low order mimetic finite difference methods` |
| 345 | `2d04757c` | `Rule` | `Equivalence With Mixed Finite Elements` | `on simplices the mimetic mixed method with the Raviart-Thomas mass matrix reproduces the lowest order RT0 mixed finite element exactly, and on rectangles the RT0 element with trapezoidal quadrature in the mass matrix becomes the 5-point cell-centred finite difference (Russell-Wheeler 1983, Weiser-Wheeler 1988)` |
| 346 | `6c5b89dc` | `Rule` | `Two-Point Flux Approximation (TPFA)` | `the finite volume flux T_ij*(p_j - p_i) between two cells with T_ij = abs(face)/dist(x_i, x_j) is consistent only on K-orthogonal admissible meshes (Eymard-Gallouet-Herbin, the segment joining the cell centres is orthogonal to the face); on a Delaunay-Voronoi dual mesh with circumcenters as cell centres it equals the DEC cotangent weights` |
| 347 | `f02931fb` | `Rule` | `Multipoint Flux Approximations` | `MPFA O, L and G methods and the Aavatsmark family reconstruct the full flux in non-orthogonal grids with a local interaction region system; they are consistent but not symmetric in general, whereas the mimetic and mixed families preserve symmetry` |
| 348 | `cc0e4c05` | `Rule` | `Covolume Methods` | `Nicolaides (1992, direct discretisation of planar div-curl problems) places vector components as normal fluxes on the primal edges and tangential circulations on the dual edges of an orthogonal primal-dual (Delaunay-Voronoi) pair, giving a discrete div-curl system with exact discrete analogues of div curl = 0 and curl grad = 0 and the same structure as DEC with a diagonal star` |
| 349 | `0f4a5747` | `Rule` | `Discrete Vector Field Reconstruction` | `mimetic methods keep the degrees of freedom as fluxes and circulations; collocated vector fields are recovered by local reconstruction (Whitney, Raviart-Thomas, or least squares) when needed for nonlinear terms, at the price of losing exact identities for the reconstructed field` |
| 350 | `4cb9d595` | `Rule` | `Local Conservation` | `mimetic divergence is the sum of face fluxes (exact discrete Gauss theorem), so mass is conserved cell by cell regardless of the accuracy of the flux (a requirement for conservation laws; false for continuous finite element gradients, which are conservative only in the mixed or finite volume sense)` |
| 351 | `191b95f1` | `Rule` | `Arakawa Jacobian As A Mimetic Operator` | `the 9-point Jacobian J = (J^(++) + J^(+x) + J^(x+))/3 for the barotropic vorticity equation conserves the sum of the vorticity, the energy (sum of psi*J) and the enstrophy (sum of omega*J), while J^(++) alone conserves neither energy nor enstrophy, J^(+x) conserves only the enstrophy and J^(x+) only the energy (checked exactly in rational arithmetic on a random 6 x 6 periodic field: sums 0 for all three conserved quantities of J, and for J^(+x) the energy sum is 874, for J^(x+) the enstrophy sum is -2923/4)` |
| 352 | `93ac6693` | `Rule` | `Mimetic Energy Conservation For Wave Equations` | `staggered leapfrog/Yee-type schemes conserve a discrete energy because D and G are adjoint; with a time-centred update the conserved quantity is quadratic and exactly preserved (see the Yee chapter), for variable coefficients the adjointness uses mass matrices of density and compressibility` |
| 353 | `5687e844` | `Rule` | `Mimetic Discretisation Of The Curl` | `edge-based (E) and face-based (B) cochains with curl as the face-edge incidence over lengths give Stokes theorem exactly; the dual curl (face to edge) is the incidence transpose, and the two together give the discrete curl-curl operator curl_h**T M curl_h which is symmetric and positive semidefinite with kernel the gradients` |
| 354 | `27c67415` | `Rule` | `Hodge Star Matrices In Mimetic Methods` | `mimetic discretisations choose symmetric positive definite M_k (flux, circulation and mass matrices); the discrete Laplacian of Hodge type is M_(k-1)**(-1) d**T M_k d (where M_(k-1)**(-1) must be sparse for locality, one of the reasons for lumping)` |
| 355 | `a94798f7` | `Rule` | `Compatible Boundary Conditions` | `essential conditions (e.g. tangential E = 0) are imposed by removing the boundary cochains and natural conditions by the form of the adjoint; the boundary terms in the discrete Green identity then reproduce the continuous boundary integrals (integral over the boundary of the flux times the trace)` |


#### P06.C02 Mimetic Finite Differences On Staggered 1D Grids (Castillo-Grone Second Order)  (leaves 356..362, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 356 | `6d7aa27b` | `Rule` | `Staggered Mimetic Grid` | `boundary nodes x_0 = 0 and x_(N+1) = 1 together with cell centres x_i = (i - 1/2)*h, i = 1..N (h = 1/N), face (flux) points at 0, h, ..., 1; D acts on the N + 1 face values and G on the N + 2 centre-plus-boundary values` |
| 357 | `931ef65b` | `Rule` | `Mimetic Divergence D` | `(D v)_i = (v_i - v_(i-1))/h for the face values v_0..v_N and cells i = 1..N (two-point difference of the fluxes through the two faces of a cell), exact for linear v and equal to the exact Gauss theorem for the cell` |
| 358 | `3d2eb7bb` | `Rule` | `Mimetic Gradient G (Second Order)` | `rows 1..N-1 are (u_(j+1) - u_j)/h and the boundary rows use three points, (-8/3*u_0 + 3*u_1 - 1/3*u_2)/h at x = 0 and the mirror image (8/3*u_(N+1) - 3*u_N + 1/3*u_(N-1))/h at x = 1 (Castillo-Grone 2003 order 2)` |
| 359 | `82ff1760` | `Rule` | `Boundary Row Is Exact For Quadratics` | `the boundary row (-8/3, 3, -1/3)/h applied to the values of 1, x, x**2 at (0, h/2, 3*h/2) returns exactly 0, 1, 0 (exact rational check on N = 6), so G is exact for polynomials up to degree 2 on the whole grid` |
| 360 | `af7fcac8` | `Rule` | `Boundary Row Truncation Error` | `Taylor expansion of the boundary row gives (-8/3*u_0 + 3*u_1 - 1/3*u_2)/h = f'(0) - (1/8)*h**2*f'''(0) + O(h**3) (the coefficients of f and f'' cancel exactly), confirmed by the computed error -(3/4)*h**2 for f = x**3 (f''' = 6)` |
| 361 | `cd6a1ea0` | `Rule` | `Mimetic Higher Order (Castillo-Grone, Corbino-Castillo)` | `operators of order 4, 6 and 8 are obtained by solving for boundary rows that keep adjointness in a weighted inner product and exactness for polynomials up to the order, with boundary stencils growing in width with the order (Castillo-Grone 2003; Corbino-Castillo, J. Comput. Appl. Math. 2020)` |
| 362 | `692089d5` | `Rule` | `Method Of Lines With Mimetic Operators` | `with mimetic D and G of adjoint type the semidiscrete scalar wave and diffusion equations inherit the discrete energy identity and the sign structure of the Laplacian D G, so explicit time stepping is limited by the largest eigenvalue of D G on the actual grid including boundary rows` |


#### P06.C03 Compatible Spectral And Isogeometric Complexes  (leaves 363..370, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 363 | `b434aa56` | `Rule` | `Mimetic Spectral Elements` | `on each element the degrees of freedom of 0-forms are values at Gauss-Lobatto nodes and of 1-forms integrals over edge segments between the nodes (histopolation), so that d is the exact incidence matrix and the discrete Stokes theorem holds at all orders, with the metric only in the Hodge star mass matrices (Gerritsma, Kreeft-Palha-Gerritsma 2011); spectral convergence for smooth solutions` |
| 364 | `60abba98` | `Rule` | `B-Spline De Rham Complex (Buffa-Rivas-Sangalli-Vazquez 2011)` | `in 1D the derivative maps the spline space S^p_alpha (degree p, regularity alpha) onto S^(p-1)_(alpha-1), so grad S^(p,q) subset S^(p-1,q) x S^(p,q-1) and curl of the latter lies in S^(p-1,q-1) in 2D (spline de Rham sequence on tensor product knots), an isogeometric analogue of Whitney complexes with arbitrary smoothness` |
| 365 | `cc7fc628` | `Rule` | `Dimension Count For B-Splines: in 1D with open knot vector and n basis functions of degree p the derivative space has n - 1 functions of degree p - 1, so the 2D complex S^(p,q)` | `S^(p-1,q) x S^(p,q-1) -> S^(p-1,q-1) has dimensions n_1*n_2, (n_1 - 1)*n_2 + n_1*(n_2 - 1), (n_1 - 1)*(n_2 - 1) with alternating sum 1 (the exact complex)` |
| 366 | `8e3a5e07` | `Rule` | `Discrete Gradient Of Splines` | `the gradient of the B-spline coefficient vector is the first difference of the coefficients scaled by the knot spacings, c_i' = p*(c_i - c_(i-1))/(t_(i+p) - t_i), so the incidence matrix of the spline complex is the bidiagonal difference matrix (exactness div curl = 0 holds at the coefficient level)` |
| 367 | `87243f46` | `Rule` | `Mass Matrix Cost In Compatible Spectral Methods` | `compatible spectral elements keep d exact but the Hodge (mass) matrices of the histopolation basis are not diagonal; dual basis functions or dual spaces give diagonal or sparse inverse Hodge operators at the price of weakened exactness for the dual operators` |
| 368 | `f58d3d7f` | `Rule` | `Discrete Differential Forms On Cubes` | `Q_r^- Lambda^k (Arnold-Boffi-Falk) tensor product spaces form a subcomplex on cubical meshes; for r = 1 they give the Yee/Nedelec brick elements with dimension 8, 12, 6, 1 per cube for k = 0..3 (nodes, edges, faces, cell)` |
| 369 | `2b55a886` | `Rule` | `Serendipity Finite Element Differential Forms` | `serendipity spaces S_r Lambda^k reduce the number of interior degrees of freedom of Q_r^- Lambda^k while retaining the approximation order (Arnold-Awanou 2014), the exact sequence on cubes with fewer unknowns` |
| 370 | `43665011` | `Rule` | `Polytopal Exterior Calculus` | `virtual element spaces (Beirao da Veiga-Brezzi-Dassi-Marini-Russo) and polyhedral discrete de Rham sequences (Di Pietro-Droniou) build complexes on general polyhedral meshes with local projections replacing the unknown local basis, exactness of d and consistent stabilisation; they generalise the mimetic finite difference method` |


#### P06.C04 Mimetic Boundary And Consistency Table (Exact Rational Checks, N = 6, h = 1/6)  (leaves 371..377, 7 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Gradient G applied to powers of x (boundary row included)** | |
| 371 | `77e6cb3a` | `Row` | `G x**0` | `0 at every face (exact)` |
| 372 | `56d0e67a` | `Row` | `G x` | `1 at every face (exact)` |
| 373 | `75e6c814` | `Row` | `G x**2` | `exact derivative 2x at every face (exact)` |
| 374 | `76e6c9a7` | `Row` | `G x**3` | `maximum error 0.0208333 = (3/4)*h**2 at the two boundary faces; interior faces have error h**2/4 = 0.006944 (centred difference at a face midpoint, f'''*h**2/24 with f''' = 6)` |
| | | | **Weights and structural identities** | |
| 375 | `35a5e6a4` | `Row` | `Row sum of the boundary row` | `-8/3 + 3 - 1/3 = 0 (constants map to zero)` |
| 376 | `4543647f` | `Row` | `First moment of the boundary row` | `3*(1/2) - (1/3)*(3/2) = 1 (linear functions differentiate exactly)` |
| 377 | `03651e5b` | `Row` | `Second moment of the boundary row` | `3*(1/4) - (1/3)*(9/4) = 0 (quadratics differentiate exactly)` |


### Part P07 — COTANGENT LAPLACIAN AND MESH OPERATORS  (leaves 378..438)


#### P07.C01 Cotangent Formula And Equivalent Derivations  (leaves 378..390, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 378 | `16d89e7e` | `Rule` | `Cotangent Laplacian (Positive Convention)` | `for a triangle mesh with vertex area A_i the operator (L f)_i = (1/(2*A_i)) * sum_(j ~ i) (cot alpha_ij + cot beta_ij)*(f_i - f_j) with alpha_ij and beta_ij the two angles opposite the edge ij (Pinkall-Polthier 1993, Meyer-Desbrun-Schroeder-Barr 2003); the matrix form is C f = M L f with C_ij = -(cot alpha_ij + cot beta_ij)/2 for i different from j, C_ii = -sum_(j != i) C_ij and M = diag(A_i)` |
| 379 | `12f573f3` | `Rule` | `Edge Weights From Side Lengths` | `the weight (cot alpha + cot beta)/2 of an interior edge ij with opposite vertices k, l equals (l_ik**2 + l_jk**2 - l_ij**2)/(8*Area(ijk)) + (l_il**2 + l_jl**2 - l_ij**2)/(8*Area(ijl)), so the operator depends only on the intrinsic edge lengths and Heron's formula, not on the embedding` |
| 380 | `cfb29b7c` | `Rule` | `Four Derivations Of The Same Matrix` | `the cotangent stiffness matrix equals the P1 Galerkin stiffness matrix (integral grad phi_i . grad phi_j), the gradient of the discrete Dirichlet energy, the DEC operator d**T star_1 d with circumcentric duals, and the finite volume flux balance over Voronoi cells (all checked: Galerkin energy f**T C f equals the sum over triangles of area times gradient squared to 1e-14 on a random Delaunay mesh)` |
| 381 | `40dfa9e1` | `Rule` | `P1 Stiffness Entries` | `for a triangle the local stiffness entry between vertices i and j is -(1/2)*cot theta_k with theta_k the angle at the third vertex k, and the diagonal entry is (cot theta_j + cot theta_k)/2 (exact; derived from Area*grad lambda_i . grad lambda_j and checked on the reference right triangle)` |
| 382 | `c68ca027` | `Rule` | `Area Gradient Is The Cotan Sum` | `the gradient of the total surface area with respect to a vertex position x_i is (1/2)*sum_(j ~ i) (cot alpha_ij + cot beta_ij)*(x_i - x_j) = A_i * 2*H*n in the smooth analogy (first variation of area; maximum difference to a central finite difference of the total area at four vertices of a perturbed icosphere with 162 vertices: 8e-10)` |
| 383 | `b2590c9d` | `Rule` | `Weights On Regular Triangulations` | `on the square grid cut into right isosceles triangles every grid edge has weight 1/2 + 1/2 = 1 (two opposite angles of 45 degrees, cot 1, each contributes 1/2) and the diagonal has weight 0 (opposite angles 90 degrees), giving exactly the 5-point stencil divided by the dual area h**2; on the equilateral triangular lattice every weight is 1/sqrt(3) and A_i = (sqrt(3)/2)*h**2, the operator (2/(3*h**2))*sum over 6 neighbours of (f_j - f_i), consistent with the Laplacian` |
| 384 | `e15c1db3` | `Rule` | `Weights For Boundary Edges` | `a boundary edge has a single opposite angle, weight (1/2)*cot alpha, and a boundary vertex's dual cell is clipped by the boundary; Dirichlet conditions remove boundary rows and columns, Neumann conditions keep the clipped cells` |
| 385 | `01e1fee9` | `Rule` | `Symmetric Positive Semidefinite` | `C is symmetric, has zero row sums, kernel the constants on a connected mesh and quadratic form f**T C f = integral of the squared gradient of the P1 interpolant of f, hence positive semidefinite and positive definite after fixing a Dirichlet vertex (checked: smallest eigenvalue -6.7e-16, second 0.367 on a 18-vertex random Delaunay mesh)` |
| 386 | `fc57fa48` | `Rule` | `Linear Precision In The Plane` | `on any planar triangulation (L x)_i = 0 and (L y)_i = 0 at every interior vertex (the integral of a constant gradient against a hat function vanishes), so x_i = sum_j (w_ij/sum_k w_ik) x_j holds at interior vertices even with some negative weights (checked at 14 interior vertices of a random Delaunay mesh to 1e-11 and on a non-Delaunay triangulation of 29 points to 6e-15)` |
| 387 | `4c311cd3` | `Rule` | `Mean Curvature Normal Property` | `for a surface mesh (C x)_i = 2*A_i*H_i*n_i up to sign and discretisation error (the cotan Laplacian applied to the coordinates gives the mean curvature vector, the first variation of area), so the left side is zero on every planar mesh interior vertex and measures the normal curvature otherwise` |
| 388 | `67b98f4e` | `Rule` | `Non-Intrinsic Alternatives` | `the uniform (umbrella) Laplacian (L_u f)_i = (1/deg_i) sum_(j ~ i) (f_i - f_j) has positive weights but depends on the mesh connectivity, not geometry (an irregular triangulation of a flat plane gives a nonzero tangential displacement), and the Tutte embedding of a planar triangulation with convex boundary and positive weights is a planar embedding (Tutte 1963, Floater 2003)` |
| 389 | `885c4fb6` | `Rule` | `Mean Value Weights` | `w_ij = (tan(gamma_ij/2) + tan(delta_ij/2))/norm(x_i - x_j) with gamma and delta the two angles at x_i adjacent to the edge ij in the incident triangles (Floater 2003), positive whenever all these angles are below pi (star-shaped one-ring), giving injective parametrisations for convex boundaries, but not equal to the gradient of the Dirichlet energy` |
| 390 | `ee0b5edf` | `Rule` | `Wachspress And Harmonic Coordinates` | `barycentric coordinates of polygons: Wachspress (rational, positive on convex polygons), mean value (positive on star-shaped), harmonic (solving Laplace equation inside the polygon), each defining a different polygonal Laplacian by the induced piecewise-linear-like interpolation` |


#### P07.C02 Mass Matrices And Vertex Areas  (leaves 391..400, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 391 | `8e1afadc` | `Rule` | `Consistent Mass Matrix` | `M_ij = integral phi_i*phi_j, assembled from local matrices A_T*(1 + delta_ij)/12, symmetric positive definite with row sums equal to the barycentric area A_i^bary = (1/3) * sum of the areas of incident triangles` |
| 392 | `a86221e8` | `Rule` | `Barycentric Lumped Mass` | `M_ii = (1/3)*sum_(T containing i) Area(T), always positive and tiling the surface (total sum equals the surface area, verified on icosphere meshes to 1e-15); first order accurate vertex area` |
| 393 | `fd3fc018` | `Rule` | `Voronoi Area` | `A_i^Vor = (1/8) * sum_(j ~ i) (cot alpha_ij + cot beta_ij)*norm(x_i - x_j)**2 equals the area of the Voronoi cell for acute (more generally Delaunay) triangulations and is signed (can be negative or exceed the triangle) if a triangle is obtuse` |
| 394 | `1b62aa9e` | `Rule` | `Mixed Area (Meyer)` | `A_i^mixed adds the Voronoi share of each non-obtuse triangle and, for an obtuse triangle, half of its area at the obtuse vertex and a quarter at each other vertex; the cells tile the surface (sum of areas equals the surface area), the area is positive, and the formulas are used as the denominator in the cotan Laplacian and the Gaussian curvature estimates` |
| 395 | `48478ba8` | `Rule` | `Mixed Shares Of Typical Triangles` | `the (40, 40, 100) triangle receives mixed shares (0.25, 0.25, 0.5) while its Voronoi shares are (0.197, 0.197, 0.605); the (30, 30, 120) triangle receives mixed (0.25, 0.25, 0.5) but Voronoi (0, 0, 1)` |
| 396 | `94d64576` | `Rule` | `Dual Area Choices And Accuracy` | `with barycentric, Voronoi or mixed areas the discrete Laplacian converges (weakly) at the same rate; mixed area is recommended by Meyer et al. for irregular meshes, barycentric is cheapest, Voronoi is exactly dual to the cotan weights` |
| 397 | `16b45c8b` | `Rule` | `Mass Lumping And Spectral Error (1D Exact)` | `for the P1 discretisation of -u'' on a uniform grid, plane waves e**(i*k*x) give eigenvalues k**2*(1 + theta**2/12 + ...) with the consistent mass matrix (6*(1 - cos theta)/(h**2*(2 + cos theta)), overestimate) and k**2*(1 - theta**2/12 + ...) with the lumped mass matrix (4*sin(theta/2)**2/h**2, underestimate); the average of the two has error O(theta**4) (checked numerically at theta = 0.1 and 0.3)` |
| 398 | `c6b6be9d` | `Rule` | `Eigenvalue Bounds From Consistent Mass` | `on a polygonal domain with conforming P1 elements and consistent mass the discrete Dirichlet eigenvalues lie above the exact ones (Rayleigh-Ritz), while lumped mass can give values below the exact ones (1D formulas above)` |
| 399 | `26077751` | `Rule` | `Generalised Eigenproblem` | `C phi = lambda M phi with M-orthonormal eigenvectors phi_k^T M phi_l = delta_kl; the mesh Fourier transform f_hat = Phi^T M f is orthogonal in the M inner product (see the graph-signal catalogue for manifold harmonics)` |
| 400 | `3bda0777` | `Rule` | `Heat Kernel Of The Mesh` | `exp(-t M**(-1) C) acting on f is computed by Krylov or Chebyshev methods; the implicit time step (M + dt*C) u_(n+1) = M u_n is unconditionally stable and preserves the mean (sum M u constant), the basis of implicit fairing (Desbrun-Meyer-Schroeder-Barr 1999)` |


#### P07.C03 Mean Curvature, Fairing And Flows  (leaves 401..407, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 401 | `37a9c983` | `Rule` | `Discrete Mean Curvature Normal` | `K(x_i) = (1/(2*A_i^mixed)) sum_(j ~ i) (cot alpha_ij + cot beta_ij)*(x_i - x_j) with kappa_H = norm(K)/2 and normal K/norm(K) (Meyer et al. 2003); for the unit sphere meshes obtained by subdividing the icosahedron the computed norm(K) equals 2 to within 0.0003 (levels 2 and 3 with 162 and 642 vertices), exact at the symmetric icosahedron level` |
| 402 | `1813283e` | `Rule` | `Laplace-Beltrami Of Coordinates` | `Delta x = -2*H*n for the smooth sphere radius 1 gives -2*x, so the discrete mean curvature vector -(1/A_i) sum_j w_ij (x_j - x_i) has magnitude 2 on the unit sphere (H = 1) and 2/R on a sphere of radius R` |
| 403 | `5a800cec` | `Rule` | `Implicit Mean Curvature Flow` | `(M - dt*C) x_(n+1) = M x_n smooths the surface (shrinking spheres with radius dropping as sqrt(R0**2 - 2*t*(d - 1)) for the smooth flow in R**d, d = 3 giving sqrt(R0**2 - 4*t)), with the cotan weights recomputed each step (Desbrun et al.) or fixed (Taubin-type linearisations)` |
| 404 | `9f22c05f` | `Rule` | `Taubin Smoothing: alternate a positive step lambda with a negative step mu, x` | `(1 - mu*L)(1 - lambda*L) x with lambda about 0.63 and mu about -0.67 so that the pass-band frequency 1/lambda + 1/mu is about 0.1 (computed 1/0.6307 + 1/(-0.6732) = 0.1001), reducing the shrinkage of Laplacian smoothing (Taubin 1995)` |
| 405 | `3eec886d` | `Rule` | `Willmore Flow And Bilaplacian` | `the discrete Willmore energy sum_i A_i*H_i**2 is minimised by the bilaplacian flow with the cotan Laplacian squared, or via conformal invariant discretisations (Bobenko 2005, Crane et al. 2013); the bilaplacian matrix C M**(-1) C is the standard fourth order operator on meshes` |
| 406 | `5453f6bb` | `Rule` | `Minimal Surfaces (Pinkall-Polthier): iterating x` | `argmin of the discrete Dirichlet energy of x with the Laplace matrix of the current metric converges to a discrete minimal surface (stationary area), with area gradient equal to the cotan sum` |
| 407 | `985ad68a` | `Rule` | `Discrete Harmonic Maps` | `minimising E(u) = (1/2) u**T C u under boundary constraints is the Dirichlet problem; for a disk-type surface with a convex boundary map the harmonic map with cotan weights can fail to be injective if weights are negative, which is the failure mode that mean value or Delaunay weights avoid` |


#### P07.C04 Delaunay Triangulations, Positivity And Intrinsic Delaunay  (leaves 408..420, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 408 | `43e8ea71` | `Rule` | `Delaunay Condition` | `a triangulation is Delaunay iff every triangle's circumdisk contains no other vertex, equivalently (Lawson 1977) iff for every interior edge the sum of the two opposite angles is at most pi; the local edge condition implies the global empty-circle property` |
| 409 | `2d1925de` | `Rule` | `Cotan Weight Positivity Equals Delaunay` | `the weight (cot alpha + cot beta)/2 is nonnegative iff alpha + beta <= pi, since cot alpha + cot beta = sin(alpha + beta)/(sin alpha sin beta), so all weights are nonnegative exactly for Delaunay triangulations and then C is a (singular) M-matrix with the discrete maximum principle` |
| 410 | `ecce7cf3` | `Rule` | `Cotan Sum Identity` | `cot alpha + cot beta = sin(alpha + beta)/(sin(alpha)*sin(beta)) so the sign of an edge weight is the sign of sin(alpha + beta), zero at alpha + beta = pi (cocircular points, degenerate flip)` |
| 411 | `00d4c42f` | `Rule` | `Lawson Flip Algorithm` | `repeatedly flip any interior edge with alpha + beta > pi; the algorithm terminates in at most O(n**2) flips in the plane (Lawson 1977; Theta(n**2) flips can be necessary, Hurtado-Noy-Urrutia 1999) and returns a Delaunay triangulation (random trial: 32 flips from a start with 16 negative-weight edges on 34 points, final triangulation equal to the brute-force Delaunay)` |
| 412 | `2cadf6cf` | `Rule` | `Flips Reduce The Dirichlet Energy (Rippa): flipping an edge with negative weight decreases the Dirichlet energy f**T C f of the P1 interpolant of any fixed vertex data f, and Delaunay triangulations minimise it over all triangulations of the point set (Rippa 1990; verified: energy decreased monotonically 111.3` | `70.8 across the 32 flips, and the Delaunay energy was at most that of each of 200 random triangulations of the same 34 points)` |
| 413 | `fcd2a508` | `Rule` | `Delaunay Maximises The Minimum Angle` | `among all triangulations of a fixed planar point set the Delaunay triangulation maximises the minimum angle (Sibson 1978) and lexicographically the sorted angle vector; this is why it gives well-conditioned cotan weights` |
| 414 | `6082ab6a` | `Rule` | `Intrinsic Delaunay Triangulation (IDT)` | `for a triangle mesh surface, the edge condition alpha + beta <= pi is imposed using the intrinsic (edge length) geometry and edges are flipped by replacing the two triangles with the other diagonal of the unfolded quadrilateral (new length by the law of cosines), without moving vertices; the IDT exists, is unique except for degenerate cocircular cases, and the flip algorithm terminates (Rivin 1994, Indermitte et al. 2001, Bobenko-Springborn 2007, Fisher et al. 2007)` |
| 415 | `46be3cba` | `Rule` | `Intrinsic Flip Update` | `unfold the two triangles sharing the edge ij into the plane; the new edge kl joins the two opposite vertices and its length follows from the cosine rule (the flip is allowed only if the unfolded quadrilateral is strictly convex), after which the cotan weights are recomputed from the new lengths` |
| 416 | `c03eeac7` | `Rule` | `Intrinsic Delaunay Gives Positive Weights` | `the cotan weights computed from the intrinsic edge lengths of the IDT are nonnegative, the discrete Laplace-Beltrami operator of Bobenko-Springborn is independent of the ambient embedding and satisfies the discrete maximum principle` |
| 417 | `24afda77` | `Rule` | `Signpost Data Structure` | `Sharp-Soliman-Crane (ACM TOG 2019) store an intrinsic triangulation as edge lengths plus signpost angles at vertices on top of the original mesh, supporting flips, refinement by circumcenter insertion (Chew, Ruppert) and tracing of points and curves back to the input surface` |
| 418 | `14afdd53` | `Rule` | `Refinement For Angle Bounds` | `Chew's second algorithm guarantees a 30-degree minimum angle and Ruppert's algorithm about 20.7 degrees on planar domains without small input angles; applied intrinsically the same vertex insertion bounds each cotan weight by cot(minimum angle) (1.73 for 30 degrees)` |
| 419 | `e52c11a3` | `Rule` | `Weighted Delaunay (Regular) Triangulation` | `with vertex weights the regular triangulation is the dual of the power diagram; weights can make every edge weight nonnegative or enforce well-centredness without moving vertices, the basis of the weighted DEC (Mullen et al. HOT)` |
| 420 | `35af64bf` | `Rule` | `Cocircular Degenerate Cases` | `for four cocircular vertices (alpha + beta = pi) either diagonal is Delaunay, the weight of the diagonal is exactly zero, and the cotan Laplacian is the same for both choices (e.g. the unit square grid with either diagonal)` |


#### P07.C05 Convergence Results, Obstructions And Counterexamples  (leaves 421..429, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 421 | `40e3c420` | `Rule` | `Schwarz Lantern: the inscribed polyhedral surfaces of a cylinder of radius 1 and height 1 with m layers of n-gons (each layer rotated by pi/n against the previous) have area 2*n*m*sin(pi/n)*sqrt(1/m**2 + (1 - cos(pi/n))**2), which tends to 2*pi (the cylinder area) if m/n**2` | `0, to 2*pi*sqrt(1 + (c*pi**2/2)**2) if m = c*n**2 (c = 1 gives 31.636, computed 30.87, 31.44, 31.59 for n = 10, 20, 40) and diverges if m/n**2 -> infinity (m = n**3 gives 302.6, 616.3, 1238.4)` |
| 422 | `f1901cc6` | `Rule` | `Normal Convergence Is Required` | `Hausdorff convergence of polyhedral surfaces to a smooth surface does not imply convergence of area, mean curvature or Laplacian; convergence of the normals (and of the metric) does (Hildebrandt-Polthier-Wardetzky 2006), and then the Laplace-Beltrami and mean curvature vector converge weakly` |
| 423 | `b0ae29b0` | `Rule` | `Pointwise Convergence Of The Cotan Laplacian` | `valid on meshes with valence-6 'parallelogram' symmetric vertex neighbourhoods (second order error), in general only weak convergence; measured: second order on a regular grid, no convergence for random 0.2h vertex jitter (see the DEC chapter)` |
| 424 | `a786c20b` | `Rule` | `Convergence Of The Dirichlet Problem` | `for shape-regular meshes the P1 FEM solution of the Laplace-Beltrami equation on a polyhedral approximation with vertices on the surface converges with O(h) in H**1 and O(h**2) in L2 (Dziuk 1988), pointwise accuracy needing quasi-uniform meshes` |
| 425 | `b0a5317d` | `Rule` | `Eigenvalue Convergence` | `the eigenvalues of C phi = lambda M phi converge to those of the Laplace-Beltrami operator under uniform refinement of shape-regular meshes (Dziuk-Elliott 2013 review), with error O(h**2) for a fixed eigenvalue index for P1 elements and consistent mass` |
| 426 | `cb58970d` | `Rule` | `Wardetzky's No Free Lunch` | `no discrete Laplace operator on arbitrary polyhedral meshes simultaneously satisfies (i) symmetry, (ii) locality (support on one ring), (iii) linear precision and (iv) nonnegative weights; the cotan Laplacian satisfies (i)-(iii), mean value weights satisfy (ii)-(iv), and both give up one property (Wardetzky-Mathur-Kaelberer-Grinspun 2007)` |
| 427 | `d1e53c1e` | `Rule` | `Cotan Laplacian Of A Non-Manifold Mesh` | `the tufted cover of Sharp-Crane (2020) is built from two oppositely oriented copies of every triangle and carries an intrinsic Delaunay Laplacian that is symmetric, local and positive for non-manifold, non-orientable and disconnected meshes` |
| 428 | `1c016132` | `Rule` | `Graph Laplacian Approximation (Belkin-Niyogi): the weighted graph Laplacian of a point cloud sampled from a d-manifold with Gaussian weights exp(-norm(x - y)**2/(4*t)) and scaling 1/(t*(4*pi*t)**(d/2)) converges pointwise to the Laplace-Beltrami operator as the sample size grows and t` | `0 at a suitable rate (Belkin-Niyogi 2008, Hein-Audibert-von Luxburg 2005); rates depend on d and on the smoothness of the density and function` |
| 429 | `89b82863` | `Rule` | `Polygonal Mesh Laplacians` | `Alexa-Wardetzky (2011) define a Laplacian on a polygonal mesh by a virtual vertex per face with weights minimising the polygon's Dirichlet energy, and de Goes-Butts-Desbrun (2020) give a positive semidefinite DEC Laplacian for polygon meshes with linear precision` |


#### P07.C06 Applications Of The Cotan Laplacian  (leaves 430..438, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 430 | `1ba8ed81` | `Rule` | `Heat Method For Geodesic Distance` | `solve (M - t*C) u = M delta_gamma (one backward Euler step of heat flow from the source set gamma), compute the normalised gradient field X = -grad u/norm(grad u) face by face, then solve C phi = M div X for the distance phi up to a constant (Crane-Weischedel-Wardetzky 2013); t = m*h**2 with h the mean edge length (m = 1 recommended); after sparse Cholesky factorisation each new source costs two back-substitutions, O(n**(1.5)) for planar-like meshes in total factorisation cost` |
| 431 | `ec578ec5` | `Rule` | `Varadhan Formula Behind The Heat Method: lim_(t` | `0) sqrt(-4*t*log k_t(x, y)) = d(x, y) for the heat kernel k_t of a compact Riemannian manifold, so short time heat flow encodes the geodesic distance direction while the Poisson solve restores the distance from the normalised gradient` |
| 432 | `3626b675` | `Rule` | `Vector Heat Method` | `parallel transport and logarithmic maps on meshes via the connection Laplacian L_nabla (the Laplace matrix with complex rotations along edges in a local frame) and the same diffuse-normalise-solve scheme (Sharp-Soliman-Crane 2019)` |
| 433 | `f1dbedb5` | `Rule` | `Discrete Conformal Parametrisation: least squares conformal maps (Levy-Petitjean-Ray-Maillot 2002) and discrete conformal equivalence (Springborn-Schroder-Pinkall 2008, edge length scaling l_ij` | `exp((u_i + u_j)/2)*l_ij) lead to convex energies whose Hessian is the cotan Laplacian of the current metric, solved by Newton iteration with the cotan matrix, converging quadratically near the optimum` |
| 434 | `bfb7474b` | `Rule` | `Spectral Conformal Parametrisation` | `the eigenvector of the second smallest eigenvalue of the conformal energy matrix (cotan-based) gives a boundary-free spectral parametrisation (Mullen-Tong-Alliez-Desbrun 2008)` |
| 435 | `009149d0` | `Rule` | `Heat Kernel Signature` | `HKS(x, t) = sum_k exp(-lambda_k*t)*phi_k(x)**2 with the mesh eigenpairs is an isometry-invariant multi-scale point descriptor (Sun-Ovsjanikov-Guibas 2009), and the wave kernel signature uses spectral band filters (Aubry-Schlickewei-Cremers 2011)` |
| 436 | `6e12c07b` | `Rule` | `Shape DNA` | `the first eigenvalues of the cotan Laplacian (Reuter-Wolter-Peinecke 2006) form an isometry-invariant fingerprint that distinguishes non-isometric shapes in practice but not provably (there exist isospectral non-isometric surfaces)` |
| 437 | `ee623207` | `Rule` | `Mesh Interpolation And Smoothing` | `smoothness energy x**T C M**(-1) C x (bilaplacian) with interpolation constraints gives smooth (C**1-like) fairing of surfaces, solved as a sparse symmetric positive definite system; minimising x**T C x yields minimal surface type (harmonic) fairing` |
| 438 | `00ec6d16` | `Rule` | `Geodesic Distance Versus Graph Distance` | `Dijkstra on the edge graph of a regular grid overestimates the Euclidean distance by a factor that does not vanish under refinement (sqrt(2) = 1.4142 in the worst direction for 4-neighbour grids, 1/cos(pi/8) = 1.0824 for 8-neighbour grids), while fast marching (first order upwind eikonal) converges at first order and the heat method has error of the order of the mesh edge length` |


### Part P08 — DISCRETE CURVATURE  (leaves 439..504)


#### P08.C01 Angle Defect And Discrete Gauss-Bonnet  (leaves 439..449, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 439 | `139584b9` | `Rule` | `Angle Defect` | `for an interior vertex v of a polyhedral surface d(v) = 2*pi - sum over the faces f containing v of the interior angle of f at v; it is the discrete Gaussian curvature concentrated at v (the area of the spherical polygon of the face normals around v equals d(v), Crane's DDG notes Exercise 5.9) and depends only on the edge lengths (isometry invariant, a discrete Theorema Egregium)` |
| 440 | `1c87d01f` | `Rule` | `Boundary Vertex Defect (Turning Angle)` | `d(v) = pi - sum of the interior angles at a boundary vertex, the discrete geodesic curvature of the boundary` |
| 441 | `a81bcb97` | `Rule` | `Discrete Gauss-Bonnet (Closed Surfaces)` | `sum_(v in V) d(v) = 2*pi*chi (Descartes' theorem on total angular defect for polyhedra); proof: the angle sum of a triangulated closed surface is pi*f_2 and 3*f_2 = 2*f_1 so sum d = 2*pi*f_0 - pi*f_2 = 2*pi*(f_0 - f_1 + f_2); verified on 18 Platonic and Archimedean solids (all total defects exactly 4*pi), on 4 levels of icosphere subdivision (sum/2*pi = 2.000000000000), and on an embedded torus with 108 vertices (sum -2.3e-14)` |
| 442 | `d6983b19` | `Rule` | `General Faces Gauss-Bonnet` | `with polygon faces the angle sum of a p-gon is (p - 2)*pi and the identity sum_v d(v) = 2*pi*(f_0 - f_1 + f_2) = 2*pi*chi holds for any polyhedral surface (all faces simple polygons)` |
| 443 | `aea36151` | `Rule` | `Gauss-Bonnet With Boundary` | `sum over interior vertices of d(v) plus sum over boundary vertices of (pi - sum of angles) equals 2*pi*chi, so a planar triangulated disc has zero interior defect and boundary turning angles summing to 2*pi (checked on a random Delaunay disc of 34 vertices: interior defect at most 9e-16, boundary sum 1.000000000000 times 2*pi, chi = 1)` |
| 444 | `f6afed78` | `Rule` | `Pointwise Curvature Estimate` | `K_i is estimated by d(v_i)/A_i with A_i the Voronoi or mixed area; on icosphere meshes obtained from the icosahedron the maximum relative error of d/A against the exact value 1 is 0.3125, 0.0798, 0.0203, 0.0055 at levels 0..3 (ratios 3.9, 3.9, 3.7, second order for these nearly regular meshes)` |
| 445 | `d78b764f` | `Rule` | `Convergence Of Angle Defect` | `pointwise convergence of d(v)/A holds at second order on regular valence-six meshes with parallelogram symmetry and can fail on generic meshes (Xu 2006 counterexamples), while the discrete Gauss curvature measures converge weakly to the smooth measure under Hausdorff convergence with normal convergence (Cohen-Steiner-Morvan 2003)` |
| 446 | `12179401` | `Rule` | `Angle Defect And Total Curvature` | `the total defect is topological (2*pi*chi), so any local error redistributes curvature without changing the sum; this makes the defect a sound measure (additive set function) rather than a pointwise function, the source of its weak convergence` |
| 447 | `0a2dece5` | `Rule` | `Spherical Excess Analogue` | `a geodesic triangle on a polyhedral surface has angle sum pi + (total defect inside) for a simply connected region without holes (the discrete Gauss-Bonnet for geodesic triangles), the discrete form of area-defect equations of non-Euclidean geometry` |
| 448 | `66a7c06e` | `Rule` | `Discrete Parallel Transport And Holonomy` | `transporting a tangent vector around a closed loop on a polyhedral surface rotates it by the sum of the defects of the enclosed vertices (mod 2*pi), a discrete holonomy equal to the integral of Gaussian curvature over the enclosed region; this is the origin of vertex-based connections on meshes (Crane et al., Knoeppel et al.)` |
| 449 | `2a3e4044` | `Rule` | `Dependence On Triangulation` | `the defect is intrinsic, but its pointwise values change under edge flips of the same intrinsic metric; the total over a region bounded by a path of unflipped edges does not change (flips redistribute defect only among the four vertices of the flipped quadrilateral)` |


#### P08.C02 Regular And Semiregular Polyhedra (Exact Defects)  (leaves 450..469, 20 leaves)

| ord | key | kind | expression | Computed data (vertex configuration, V, E, F, chi, defect per vertex, total) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 450 | `d1e006ff` | `Rule` | `Platonic Solid {p, q}` | `faces regular p-gons, q at each vertex; defect per vertex pi*(2*p - q*(p - 2))/p, vertex count V = 4*p/(2*p + 2*q - p*q) and V*defect = 4*pi ({3,3}: V = 12/3 = 4, {3,5}: V = 12/1 = 12, {5,3}: V = 20/1 = 20, all agreeing with the table below)` |
| 451 | `a133f782` | `Rule` | `Combinatorial Curvature (Higuchi)` | `Phi(v) = 1 - deg(v)/2 + sum over faces f at v of 1/deg(f); for polyhedra with regular faces d(v) = 2*pi*Phi(v) and in general sum_v Phi(v) = f_0 - f_1 + f_2 = chi (cube: Phi = 1 - 3/2 + 3/4 = 1/4 per vertex, 8 vertices, total 2)` |
| | | | **Platonic solids** | |
| 452 | `826b7cd7` | `Row` | `Tetrahedron` | `vertex configuration 3.3.3, V = 4, E = 6, F = 4, chi = 2, defect per vertex = (1)*pi = 180.00 degrees, total defect = 4*pi` |
| 453 | `ee388640` | `Row` | `Cube` | `vertex configuration 4.4.4, V = 8, E = 12, F = 6, chi = 2, defect per vertex = (1/2)*pi = 90.00 degrees, total defect = 4*pi` |
| 454 | `cc98cdc4` | `Row` | `Octahedron` | `vertex configuration 3.3.3.3, V = 6, E = 12, F = 8, chi = 2, defect per vertex = (2/3)*pi = 120.00 degrees, total defect = 4*pi` |
| 455 | `18c6b5c3` | `Row` | `Dodecahedron` | `vertex configuration 5.5.5, V = 20, E = 30, F = 12, chi = 2, defect per vertex = (1/5)*pi = 36.00 degrees, total defect = 4*pi` |
| 456 | `e5395a32` | `Row` | `Icosahedron` | `vertex configuration 3.3.3.3.3, V = 12, E = 30, F = 20, chi = 2, defect per vertex = (1/3)*pi = 60.00 degrees, total defect = 4*pi` |
| | | | **Archimedean solids** | |
| 457 | `6f55e5ab` | `Row` | `Truncated tetrahedron` | `vertex configuration 3.6.6, V = 12, E = 18, F = 8, chi = 2, defect per vertex = (1/3)*pi = 60.00 degrees, total defect = 4*pi` |
| 458 | `571d2f84` | `Row` | `Cuboctahedron` | `vertex configuration 3.4.3.4, V = 12, E = 24, F = 14, chi = 2, defect per vertex = (1/3)*pi = 60.00 degrees, total defect = 4*pi` |
| 459 | `bcdef0e4` | `Row` | `Truncated cube` | `vertex configuration 3.8.8, V = 24, E = 36, F = 14, chi = 2, defect per vertex = (1/6)*pi = 30.00 degrees, total defect = 4*pi` |
| 460 | `2b364af8` | `Row` | `Truncated octahedron` | `vertex configuration 4.6.6, V = 24, E = 36, F = 14, chi = 2, defect per vertex = (1/6)*pi = 30.00 degrees, total defect = 4*pi` |
| 461 | `9f01f699` | `Row` | `Rhombicuboctahedron` | `vertex configuration 3.4.4.4, V = 24, E = 48, F = 26, chi = 2, defect per vertex = (1/6)*pi = 30.00 degrees, total defect = 4*pi` |
| 462 | `e3c86e98` | `Row` | `Truncated cuboctahedron` | `vertex configuration 4.6.8, V = 48, E = 72, F = 26, chi = 2, defect per vertex = (1/12)*pi = 15.00 degrees, total defect = 4*pi` |
| 463 | `72cdadc6` | `Row` | `Snub cube` | `vertex configuration 3.3.3.3.4, V = 24, E = 60, F = 38, chi = 2, defect per vertex = (1/6)*pi = 30.00 degrees, total defect = 4*pi` |
| 464 | `d817a4b0` | `Row` | `Icosidodecahedron` | `vertex configuration 3.5.3.5, V = 30, E = 60, F = 32, chi = 2, defect per vertex = (2/15)*pi = 24.00 degrees, total defect = 4*pi` |
| 465 | `38acaf87` | `Row` | `Truncated dodecahedron` | `vertex configuration 3.10.10, V = 60, E = 90, F = 32, chi = 2, defect per vertex = (1/15)*pi = 12.00 degrees, total defect = 4*pi` |
| 466 | `d9d1df86` | `Row` | `Truncated icosahedron` | `vertex configuration 5.6.6, V = 60, E = 90, F = 32, chi = 2, defect per vertex = (1/15)*pi = 12.00 degrees, total defect = 4*pi` |
| 467 | `707d7876` | `Row` | `Rhombicosidodecahedron` | `vertex configuration 3.4.5.4, V = 60, E = 120, F = 62, chi = 2, defect per vertex = (1/15)*pi = 12.00 degrees, total defect = 4*pi` |
| 468 | `87704b04` | `Row` | `Truncated icosidodecahedron` | `vertex configuration 4.6.10, V = 120, E = 180, F = 62, chi = 2, defect per vertex = (1/30)*pi = 6.00 degrees, total defect = 4*pi` |
| 469 | `b2b504d5` | `Row` | `Snub dodecahedron` | `vertex configuration 3.3.3.3.5, V = 60, E = 150, F = 92, chi = 2, defect per vertex = (1/15)*pi = 12.00 degrees, total defect = 4*pi` |


#### P08.C03 Mean Curvature Of Polyhedra, Steiner Formula And Dihedral Estimates  (leaves 470..480, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 470 | `9e1e6e77` | `Rule` | `Integrated Mean Curvature Of A Convex Polyhedron` | `M = integral H dA = (1/2) * sum over edges e of l_e*theta_e with l_e the edge length and theta_e = pi - (interior dihedral angle) the exterior dihedral angle (the mean curvature being (k_1 + k_2)/2 so that the unit sphere has M = 4*pi); the mean width is b = M/(2*pi)` |
| 471 | `187d5d39` | `Rule` | `Steiner Formula For Polytopes` | `the volume of the parallel body at distance rho is V(rho) = V + A*rho + M*rho**2 + (4*pi/3)*rho**3 with surface area A and M as above; for the unit cube V(rho) = 1 + 6*rho + 3*pi*rho**2 + (4*pi/3)*rho**3 (6 slabs, 12 quarter cylinders of total volume 12*(pi/4)*rho**2, 8 octants of a ball), giving M = 3*pi = (1/2)*12*1*(pi/2)` |
| 472 | `596d26bb` | `Rule` | `Mean Curvature Of The Regular Tetrahedron` | `with unit edge the exterior dihedral angle is pi - arccos(1/3) = 109.47 degrees = 1.9106 rad, M = (1/2)*6*1.9106 = 5.7319 and the mean width 0.91226 (computed)` |
| 473 | `7fdce2c5` | `Rule` | `Dihedral Mean Curvature Per Vertex` | `the estimate H(v)*A_v = (1/4)*sum over edges at v of l_e*theta_e (each edge assigns half of its integrated curvature (1/2)*l_e*theta_e to each endpoint), summing to M over all vertices, theta_e positive for convex edges and negative for concave edges` |
| 474 | `393103d7` | `Rule` | `Cotan Mean Curvature Vector` | `the cotan formula gives the vector 2*A_i*H_i*n_i (see the cotangent part), exactly the first variation of the area; it differs pointwise from the dihedral-angle estimate (the former is isotropic around the vertex, the latter uses edge lengths and turning angles) and both estimate the mean curvature measure weakly on approximating meshes` |
| 475 | `dbb67bc4` | `Rule` | `Principal Curvature Estimates From The Cotan Matrix` | `the curvature tensor can be estimated from the dihedral edge tensor sum_e l_e*theta_e*(e_hat tensor e_hat)/A_v (Cohen-Steiner-Morvan normal cycle), whose eigenvalues give principal curvatures (stable under Hausdorff perturbation in the weak sense)` |
| 476 | `76911760` | `Rule` | `Normal Cycle Curvature Measures` | `the Gaussian and mean curvature measures of a polyhedral surface are the push-forward of the normal cycle to R**3 with the weights d(v) at vertices and l_e*theta_e/2 at edges; Cohen-Steiner-Morvan prove weak convergence for polyhedral surfaces approximating a smooth surface (Hausdorff distance and normals)` |
| 477 | `203fd31c` | `Rule` | `Federer Curvature Measures And Stability` | `Gaussian and mean curvature measures of the offset of a compact set A are defined from the tube volume; they are stable under Hausdorff perturbation with Hoelder exponent 1/2 (Chazal-Cohen-Steiner-Lieutier-Thibert 2009), and the Voronoi covariance measure gives a stable, robust curvature estimator on point clouds with noise (Merigot-Ovsjanikov-Guibas 2011)` |
| 478 | `9fe48114` | `Rule` | `Osculating Jets` | `fitting a polynomial of degree n to local samples gives differential quantities of order k with accuracy O(h**(n - k + 1)) (Cazals-Pouget 2005), so a degree 4 jet gives curvature (k = 2) with O(h**3) and the Weingarten map; it needs at least (n + 1)(n + 2)/2 points and is non-mesh based` |
| 479 | `a4bce390` | `Rule` | `Curvature From The Gauss Map` | `for a convex polyhedron the Gauss map sends a vertex to the spherical polygon of its face normals with area equal to the angle defect, edges to geodesic arcs of length theta_e and faces to points; area of the Gauss image equals the total Gaussian curvature 4*pi` |
| 480 | `68b2b75a` | `Rule` | `Discrete Total Mean Curvature And Willmore Energy` | `W = sum_v A_v*H_v**2 approximates integral H**2 dA with H = (k_1 + k_2)/2; the minimum over closed surfaces is 4*pi (round sphere) and the Willmore conjecture (minimum 2*pi**2 for tori, Marques-Neves 2014) bounds the smooth energy of tori` |


#### P08.C04 Curves, Polygons And Total Curvature  (leaves 481..487, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 481 | `45123509` | `Rule` | `Polygon Turning Angle` | `for a closed polygon the turning angle at a vertex is the angle between consecutive edge directions, and the sum of signed turning angles of a simple closed planar polygon is 2*pi (rotation index 1); computed boundary sum of a Delaunay disc 2*pi` |
| 482 | `697bf2ca` | `Rule` | `Total Curvature Of Closed Polygons (Fenchel)` | `the sum of the unsigned turning angles of a closed polygon in R**n is at least 2*pi with equality iff the polygon is a planar convex curve (discrete Fenchel theorem)` |
| 483 | `2f61ebd3` | `Rule` | `Fary-Milnor (Polygons)` | `a closed polygon in R**3 whose total curvature is at most 4*pi is unknotted, so every knotted polygon has total curvature greater than 4*pi (discrete Fary-Milnor theorem)` |
| 484 | `fa54827e` | `Rule` | `Discrete Curve Shortening` | `the averaging step y_i = (1 - lambda)*x_i + lambda*(x_(i-1) + x_(i+1))/2 with 0 < lambda <= 1 maps each new edge vector to a convex combination of three old edge vectors (weights 1 - lambda, lambda/2, lambda/2), so the total length of the closed polygon does not increase (convexity of the norm), the discrete analogue of curve shortening flow` |
| 485 | `b56b08f8` | `Rule` | `Menger Curvature Of A Polygon Vertex` | `the curvature of three consecutive vertices is 1/R with R the circumradius of the triangle, 1/R = 4*Area/(a*b*c) = 2*sin(angle)/(opposite chord); a regular n-gon of circumradius R has Menger curvature exactly 1/R at every vertex` |
| 486 | `4e0ee872` | `Rule` | `Turning Angle Sum Of A Regular Polygon` | `the n vertices of a regular polygon have turning angle 2*pi/n each, summing to 2*pi; the exterior angle theorem and the discrete Gauss-Bonnet for the disc (chi = 1)` |
| 487 | `ecf2425e` | `Rule` | `Discrete Frenet And Bishop Frames` | `along a polygonal space curve the discrete curvature is the turning angle and the discrete torsion the dihedral angle between consecutive osculating planes; the Bishop (parallel transport) frame avoids the undefined Frenet frame at zero-curvature vertices (inflection points or straight segments)` |


#### P08.C05 Regge Calculus (Curvature On Simplicial Manifolds)  (leaves 488..494, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 488 | `1d569084` | `Rule` | `Deficit Angle` | `on an n-dimensional piecewise flat simplicial manifold the curvature is concentrated on the codimension-2 hinges h with deficit angle epsilon_h = 2*pi - sum over n-simplices at h of the dihedral angle at h (interior hinges; pi - sum for boundary hinges); in 2D hinges are vertices and epsilon is the angle defect` |
| 489 | `4bd23b1a` | `Rule` | `Deficit Angle Example` | `five regular tetrahedra around an edge have dihedral angle arccos(1/3) = 70.5288 degrees each so that the deficit is 360 - 352.644 = 7.356 degrees = 0.12839 rad; six around an edge would overlap (deficit -63.17 degrees), so a flat tiling of R**3 by regular tetrahedra does not exist` |
| 490 | `fbdb120b` | `Rule` | `Regge Action` | `S_R = sum over hinges of epsilon_h*Volume_(n-2)(h) approximates (1/2)*integral over the manifold of the scalar curvature R dV (in 2D S_R = sum_v epsilon_v = 2*pi*chi, the discrete Gauss-Bonnet theorem; Regge 1961), and its variation with respect to edge lengths gives the Einstein equations in the continuum limit (Cheeger-Mueller-Schrader 1984)` |
| 491 | `c79b4fea` | `Rule` | `Regge Metric Variables` | `a Regge metric is given by the squared edge lengths satisfying triangle inequalities on each simplex, carrying exactly the intrinsic metric; the Regge finite elements (Christiansen 2011) are piecewise constant symmetric tensors with continuous tangential-tangential components, approximating Riemannian curvature by distributions` |
| 492 | `fbcf4a57` | `Rule` | `Regge Finite Element Of Lowest Order` | `the space of symmetric matrix fields that are constant on each simplex with continuous tangent-tangent component along every edge (one degree of freedom per edge in 2D, six per tetrahedron), the matrix analogue of the Whitney 1-form; interpolation of the metric tensor onto this space yields the length-based Regge discretisation (Christiansen 2011, Li 2018)` |
| 493 | `08272724` | `Rule` | `Convergence Of Regge Curvature` | `for a smooth metric interpolated on shape-regular triangulations the Gaussian curvature measure of the Regge metric converges to the smooth one in negative Sobolev norms as the mesh is refined (Christiansen 2011), consistently with the weak convergence of the angle defect` |
| 494 | `63245afc` | `Rule` | `Curvature Of A Cone Of Flat Pieces` | `gluing flat triangles around a vertex gives total angle 2*pi - epsilon, a cone point with Gaussian curvature measure epsilon*delta_v, the elementary building block for cone metrics, discrete conformal factors and Alexandrov spaces of curvature bounded below` |


#### P08.C06 Curvature Of Graphs And Discrete Spaces  (leaves 495..504, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 495 | `ff99caec` | `Rule` | `Forman-Ricci Curvature (Graphs)` | `for an unweighted graph the Forman curvature of the edge e = (u, v) is F(e) = 4 - deg(u) - deg(v), and the augmented version counting triangles is F#(e) = 4 - deg(u) - deg(v) + 3*t(e) with t(e) the number of triangles containing e (Forman 2003, Sreejith et al., Samal et al.); for K_n it is 6 - 2*n and the augmented value is n` |
| 496 | `f9728311` | `Rule` | `Ollivier-Ricci Curvature` | `kappa(x, y) = 1 - W_1(m_x, m_y)/d(x, y) with m_x the uniform measure on the neighbours of x (possibly lazy, m_x^alpha = alpha*delta_x + (1 - alpha)*uniform) and W_1 the Wasserstein distance with the graph metric (Ollivier 2009); positive curvature implies spectral gap and diameter bounds (Bonnet-Myers analogue: diameter <= 2/kappa for kappa > 0)` |
| 497 | `d4177a71` | `Rule` | `Lin-Lu-Yau Curvature: kappa_LLY(x, y) = lim over alpha` | `1 of kappa_alpha(x, y)/(1 - alpha), computable as 2*kappa_(1/2)(x, y) because kappa_alpha is linear on [1/2, 1] (Lin-Lu-Yau 2011, Bourne et al. 2018); it is the discrete analogue of the Ricci curvature in direction of the edge, with exact values below` |
| 498 | `fb098226` | `Rule` | `LLY Curvature Of Complete Graphs` | `kappa_LLY(K_n) = n/(n - 1) for every edge (computed by exact transport optimisation: K3 3/2, K4 4/3, K5 5/4, K6 6/5)` |
| 499 | `7f6aac73` | `Rule` | `LLY Curvature Of Cycles` | `kappa_LLY(C_3) = 3/2, kappa_LLY(C_4) = 1, kappa_LLY(C_5) = 1/2 and kappa_LLY(C_n) = 0 for n >= 6 (computed for n = 3..7)` |
| 500 | `d62ee63d` | `Rule` | `LLY Curvature Of Trees` | `for an edge of a tree kappa_LLY(x, y) = 2/deg(x) + 2/deg(y) - 2 (path edge between two degree-2 vertices: 0, leaf edge of a path: 1, centre-leaf edge of the star K_(1,4): 1/2; computed)` |
| 501 | `eed50ff7` | `Rule` | `LLY Curvature Of Hypercubes And Complete Bipartite Graphs` | `kappa_LLY(Q_n) = 2/n (Q3: 2/3 computed) and kappa_LLY(K_(n,n)) = 2/n (K3,3: 2/3 computed); the Petersen graph has curvature 0 on every edge (computed)` |
| 502 | `c9235ba6` | `Rule` | `Bakry-Emery Curvature On Graphs` | `the Gamma-calculus Gamma(f, g) = (1/2)*(L(fg) - f*Lg - g*Lf) and Gamma_2(f) = (1/2)*(L(Gamma(f)) - 2*Gamma(f, Lf)) define curvature dimension inequalities CD(K, N): Gamma_2(f) >= K*Gamma(f) + (1/N)*(Lf)**2; Cheeger-type and Li-Yau gradient estimates follow for K >= 0 (Lin-Yau, Bauer-Horn-Lin-Lippner-Mangoubi-Yau 2015)` |
| 503 | `63a4683d` | `Rule` | `Curvature Of Planar Tilings` | `for a plane graph with face degrees the combinatorial curvature Phi(v) = 1 - deg(v)/2 + sum over faces 1/deg(f) is nonnegative on regular tilings (positive on the Platonic solids, zero for the square, triangular and hexagonal lattices) and the total curvature of an infinite planar graph with nonnegative curvature is at most 2 (Higuchi's conjecture, Devos-Mohar 2007)` |
| 504 | `b2dd33fa` | `Rule` | `Zero Curvature Of Lattices` | `for the square lattice every vertex has Phi = 1 - 4/2 + 4/4 = 0, for the triangular lattice 1 - 6/2 + 6/3 = 0, for the hexagonal lattice 1 - 3/2 + 3/6 = 0, the discrete flat planes` |


### Part P09 — DISCRETE IDENTITIES, GREEN IDENTITIES AND HELMHOLTZ-HODGE DECOMPOSITION  (leaves 505..557)


#### P09.C01 Exactness Of The Fundamental Identities And Conditions  (leaves 505..517, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 505 | `0263fe24` | `Rule` | `Algebraic Origin Of Exactness` | `div curl = 0 and curl grad = 0 are the statements d_(k+1) d_k = 0; they hold exactly for any discretisation whose operators are (up to diagonal scalings on the left or right) incidence matrices of a cell complex or products of mutually commuting difference operators, regardless of the metric, mesh quality or the accuracy of the scalings` |
| 506 | `efafc887` | `Rule` | `Exactness Condition (Commuting Operators)` | `if A_1, A_2 are difference operators that commute, A_1 A_2 = A_2 A_1, then the discrete curl-type antisymmetric combination vanishes: D_1 D_2 f - D_2 D_1 f = 0; on tensor product grids with arbitrary non-uniform spacing each D_i acts along one axis only, so the identities remain exact` |
| 507 | `9d207824` | `Rule` | `Exactness Fails Without Compatibility` | `on curvilinear or skewed grids a central difference scheme with metric terms violates div curl = 0 unless the geometric conservation law (metric identities, sum of discrete metric derivatives vanishing) is imposed; on unstructured collocated grids with least squares gradients both identities fail at the level of the truncation error` |
| 508 | `85963401` | `Rule` | `Exactness Under Diagonal Scaling` | `for a diagonal Hodge star matrices W_k the operators d_k are unchanged and the scaled adjoint delta_k = W_(k-1)**(-1) d_(k-1)**T W_k satisfies delta_(k-1) delta_k = 0 as well (the codifferential squares to zero), so any positive diagonal metric preserves both identities` |
| 509 | `36a19344` | `Rule` | `Exactness On Boundaries` | `if the boundary operator ignores boundary chains consistently (relative complex: chains modulo boundary or cochains vanishing on the boundary) the identities remain exact; imposing boundary conditions by row replacement can destroy exactness unless done on a subcomplex` |
| 510 | `7d15b8bf` | `Rule` | `Discrete Poincare Lemma` | `on a contractible simplicial complex every closed cochain is exact: d alpha = 0 implies alpha = d beta; a primitive is obtained by integration along a spanning tree (k = 1) or by the cone construction (cochain homotopy h with d h + h d = identity minus the augmentation) in general` |
| 511 | `7f441bb4` | `Rule` | `Cone Construction For Primitives` | `for a complex that is a cone over a vertex v_0 the operator (h alpha)(sigma) = alpha(v_0 sigma) (joining sigma to the apex) satisfies d h + h d = id on k-cochains k >= 1, giving an explicit discrete Poincare homotopy (the standard proof that the full simplex Delta^n, whose Betti numbers vanish, is acyclic)` |
| 512 | `4db814ea` | `Rule` | `Cohomology Obstructs Primitives` | `on a complex with nonzero beta_k a closed k-cochain is exact iff all its periods (values on a basis of the cycle space modulo boundaries, i.e. its pairing with H_k) vanish; the number of independent period conditions is beta_k (cubical torus: beta_1 = d)` |
| 513 | `9198e014` | `Rule` | `Discrete Div Grad Versus Laplacian` | `div_h grad_h is the compact Laplacian on the MAC grid and the wide one on a collocated grid; the DEC identity Delta_0 = delta_1 d_0 holds exactly for the codifferential built from the star; there is no exact identity Delta = div grad for a pair of collocated central operators that equals the compact stencil` |
| 514 | `e38e1988` | `Rule` | `Discrete Vector Laplacian Identity` | `curl curl = grad div - Laplacian holds exactly for commuting central operators (wide stencils), and in DEC form the Hodge Laplacian on 1-forms is d delta + delta d = grad div (up to sign) + curl curl exactly by definition` |
| 515 | `3d9c0111` | `Rule` | `Discrete Product Rules Require Averaging` | `D^c(f*g) = ((E + E**(-1))/2 f)*D^c g + ((E + E**(-1))/2 g)*D^c f exactly for the central difference (algebraic identity), and on the MAC grid D(f_face*A) = f_cell*(D A) + (1/2)*sum over the faces of the cell of A_face*(f_neighbour - f_cell)/h (face value by arithmetic average), so Leibniz holds only with averaged coefficients` |
| 516 | `e6d45aa6` | `Rule` | `Divergence Of A Cross Product` | `div(u x v) = v . curl u - u . curl v holds exactly in integrated form for compatible primal-dual pairs (the discrete integration by parts sum <du, v> = <u, delta v> on closed complexes), but pointwise only up to the truncation error of the averaging that pairs primal and dual fields` |
| 517 | `fafc22e8` | `Rule` | `Exactness Of The Discrete Hodge Decomposition` | `the orthogonal decomposition into exact, coexact and harmonic parts is exact in any finite complex with positive definite inner products, with dimensions rank d_(k-1), rank d_k and f_k - rank d_(k-1) - rank d_k; there is no algebraic error, the discretisation error lies entirely in the choice of metric (star)` |


#### P09.C02 Discrete Green And Stokes Identities  (leaves 518..525, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 518 | `8f5981bc` | `Rule` | `Scalar Green First Identity (Cotan)` | `sum_i v_i*(C u)_i = sum_(edges ij) w_ij*(u_i - u_j)*(v_i - v_j) for the cotan matrix C (weights w_ij = (cot alpha_ij + cot beta_ij)/2), the discrete form of integral v*(-Delta u) = integral grad v . grad u; no boundary term on a closed mesh, and on a mesh with boundary the boundary terms equal the discrete normal flux` |
| 519 | `4e44f442` | `Rule` | `Scalar Green Second Identity` | `sum_i (v_i*(C u)_i - u_i*(C v)_i) = 0 on a closed mesh since C is symmetric; the weighted (mass-lumped) version needs M u: sum_i A_i*(v_i*(L u)_i - u_i*(L v)_i) = 0 with L = M**(-1) C` |
| 520 | `8ef63054` | `Rule` | `Vector Green Identity (Curl Form)` | `sum over faces of <curl a, b> - <a, curl b> = boundary term in the continuum; for discrete complexes <d_1 a, b>_2 = <a, delta_2 b>_1 holds exactly with no boundary term on closed complexes, and the boundary term equals the sum over boundary edges of the tangential trace times the face circulation pairing for relative complexes` |
| 521 | `18e44174` | `Rule` | `Green Identity For The Hodge Laplacian` | `<Delta_k alpha, beta> = <d alpha, d beta> + <delta alpha, delta beta> for alpha, beta compactly supported (closed complex), so Delta_k is symmetric positive semidefinite with kernel the harmonic cochains (the abstract Bochner formula's discrete counterpart)` |
| 522 | `5b0c46fc` | `Rule` | `Discrete Stokes Theorem On A Chain` | `<d alpha, c> = <alpha, partial c> exactly for every cochain alpha and chain c; for a closed surface chain partial c = 0 and <d alpha, c> = 0 (every exact 2-cochain integrates to zero on a closed surface chain), with the sphere and torus as the standard cases` |
| 523 | `c3482328` | `Rule` | `Discrete Divergence Theorem` | `for a primal 1-form (flux) u and a dual cell *v the divergence (D u)_v integrates the flux over the boundary of the dual cell: sum over cells *v of (D u)_v*abs(*v) = net flux through the boundary of the domain (zero on closed meshes), exactly` |
| 524 | `8b6639da` | `Rule` | `Green Identity With Boundary (Mixed)` | `the discrete integration by parts for the pair (d, delta) with Dirichlet or Neumann conditions reads <d alpha, beta>_Omega - <alpha, delta beta>_Omega = boundary pairing of the traces; imposing alpha = 0 on the boundary cochains (Dirichlet) or beta = 0 on the dual boundary (Neumann) kills it exactly` |
| 525 | `35b5d274` | `Rule` | `Poincare Inequality For Cochains` | `for alpha perpendicular to ker d_k (i.e. in the coexact part) norm(alpha) <= lambda_min,+(L_k)**(-1/2)*norm(d_k alpha) with lambda_min,+ the smallest nonzero eigenvalue of the up Laplacian; the cubical torus has lambda_min,+ = 4*sin(pi/N)**2 for k = 0, 1, 2 (exact)` |


#### P09.C03 Discrete Helmholtz-Hodge Decomposition  (leaves 526..540, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 526 | `4e962e6f` | `Rule` | `Helmholtz Decomposition On A Closed Complex (Discrete)` | `every k-cochain alpha decomposes uniquely as alpha = d beta + delta gamma + h with h harmonic (d h = 0 = delta h), d beta in the exact subspace, delta gamma in the coexact subspace, mutually orthogonal in the star inner product; dimensions rank d_(k-1), rank d_k and beta_k` |
| 527 | `1161f1f7` | `Rule` | `Helmholtz Decomposition Of Edge Flows On The Torus` | `for the 3 x 3 cubical torus an arbitrary integer edge flow (18 edges) splits exactly into a gradient part of dimension 8, a curl part of dimension 8 and a harmonic part of dimension 2 (constant flow per direction), with the gradient part computed from the Poisson problem L_0 p = div u and verified to have zero curl and the remainder zero divergence (exact rational arithmetic)` |
| 528 | `525097b6` | `Rule` | `Computation Of The Exact Part` | `solve L_0 phi = delta alpha with L_0 = delta_1 d_0 (symmetric positive semidefinite, kernel the constants on each component; fix by a pinned vertex or mean-zero constraint), then alpha_exact = d_0 phi (one Poisson solve)` |
| 529 | `6dc24294` | `Rule` | `Computation Of The Coexact Part` | `alpha_coexact solves d_1 alpha_coexact = d_1 alpha and delta alpha_coexact = 0, equivalently alpha_coexact = delta_2 psi with L_2 psi = d_1 alpha in 3D mixed Hodge form; in 2D one scalar Poisson solve on the dual graph (stream function)` |
| 530 | `279238c3` | `Rule` | `Harmonic Projection` | `alpha_harmonic = alpha - alpha_exact - alpha_coexact lies in a space of dimension beta_k and is determined either by the remainder or by solving the L_k nullspace problem with a basis of cohomology generators (cuts, tree-cotree)` |
| 531 | `c183fa4d` | `Rule` | `Stream Function And Potential In 2D` | `u = grad phi + rot psi + h with phi and psi solving two scalar Poisson problems (primal and dual, or both on the primal with the mass-weighted Hodge star) and h in the 2*g-dimensional harmonic space of the surface of genus g (g = 1: 2 mean flows)` |
| 532 | `0ab7483b` | `Rule` | `Hodge Decomposition On A Domain With Boundary` | `for bounded Omega in R**3 with L2 vector fields u: (a) u = grad p + w with p in H^1(Omega) and w in H(div 0) with w.n = 0, (b) u = grad q + z with q in H^1_0(Omega) and div z = 0 (no normal trace condition); the harmonic Neumann fields {curl h = 0, div h = 0, h.n = 0} have dimension beta_1(Omega) and the Dirichlet fields {curl h = 0, div h = 0, h x n = 0} have dimension beta_2(Omega) (number of boundary components minus 1 for connected Omega)` |
| 533 | `5f15fd6b` | `Rule` | `Discrete Boundary Conditions For The Decomposition` | `the discrete counterpart uses the relative complex (cochains vanishing on the boundary) for Dirichlet and the dual relative complex for Neumann conditions; the harmonic space dimension is the relative or absolute Betti number, e.g. a triangulated annulus has beta_1 = 1 (absolute) and relative beta_1 = 1 (absolute Betti numbers (1,1,0) computed above; the relative beta_1 = 1 follows from Lefschetz duality H**1(X, boundary) = H_1(X))` |
| 534 | `09a26035` | `Rule` | `Uniqueness And Gauge` | `the potential in u = curl A is determined up to a gradient (gauge freedom of dimension number of vertices minus components); gauge conditions are the Coulomb condition delta A = 0 (a saddle point system) or tree gauge (A = 0 on a spanning tree of edges), which yields a regular system with poor conditioning for iterative solvers` |
| 535 | `0db95470` | `Rule` | `Tree-Cotree Gauge (Albanese-Rubinacci)` | `fixing A_e = 0 on the edges of a spanning tree leaves n_edges - n_vertices + 1 independent unknowns (the dimension of the cycle space of edges), making the curl-curl matrix nonsingular for a given divergence-free source at the price of reduced sparsity-friendly conditioning` |
| 536 | `562884ad` | `Rule` | `Biot-Savart Discretely` | `for a divergence-free current J (face flux, d J = 0) the magnetic flux density B = curl A with A solving the curl-curl equation in a gauge, and B is divergence-free to rounding because curl is an incidence matrix and div curl = 0 exactly` |
| 537 | `52a426a7` | `Rule` | `Helmholtz Decomposition By Fourier Methods On A Periodic Grid` | `with the wide central symbols a = i*sin(theta)/h the projection onto the divergence-free part is P_hat = I - a a^*/norm(a)**2 (zero on a = 0 modes, including the checkerboard theta = pi modes where the projection leaves the field unchanged); with the staggered symbols b = (2/h)*i*sin(theta/2)*phase the projection removes the exact gradient with no null modes except theta = 0` |
| 538 | `7a2c8b4d` | `Rule` | `Orthogonality And Energy Splitting` | `norm(alpha)**2 = norm(alpha_exact)**2 + norm(alpha_coexact)**2 + norm(alpha_harm)**2 in the star inner product, a discrete Pythagoras identity; for the ranking flow Y = (1, 1, 3) on the triangle the gradient part has energy 32/3, the curl part 1/3 and the total is 11 (exact fractions)` |
| 539 | `863582f7` | `Rule` | `Discrete Hodge Theory Of Edge Flows On K4` | `every flow is exact plus curl: the 6 edges split into gradient dimension 3 and curl dimension 3, no harmonic (beta_1 = 0)` |
| 540 | `64e6edc0` | `Rule` | `Sampling Of Helmholtz Terms On Surfaces` | `the exact potential and the stream function are obtained with the cotan matrix of the surface; a tangent vector field on a genus-g mesh needs 2*g additional cohomology generators (tree-cotree) to represent its harmonic part, a standard step in vector field design on meshes (Fisher et al. 2007, Knoeppel et al.)` |


#### P09.C04 Vector Calculus Identities And Their Discrete Status  (leaves 541..557, 17 leaves)

| ord | key | kind | expression | Discrete status (exact, conditional or approximate) |
|---:|:---|:---|:---|:---|
| | | | **Second derivative identities** | |
| 541 | `91aa3e27` | `Row` | `div curl = 0` | `exact on collocated central grids (commuting shifts), on MAC and Yee grids, in DEC and Whitney complexes; approximate (truncation order) for unstructured least squares gradients` |
| 542 | `bd04c90a` | `Row` | `curl grad = 0` | `exact whenever the operators are incidence matrices or commute; fails on curvilinear grids unless the geometric conservation law holds` |
| 543 | `7e2d7004` | `Row` | `div grad = Laplacian` | `exact definition on MAC (compact 5-point), wide 9-point-like stencil on collocated grids (not the compact Laplacian), DEC: delta d by definition` |
| 544 | `2fb26891` | `Row` | `curl curl = grad div - Laplacian (vector)` | `exact for commuting central operators (wide Laplacian), exact by definition of Hodge Laplacian in DEC; the componentwise compact Laplacian satisfies it only up to O(h**2)` |
| | | | **Integral theorems** | |
| 545 | `be434113` | `Row` | `Divergence theorem on a cell` | `exact on MAC and finite volume (sum of face fluxes), only up to truncation on collocated central grids` |
| 546 | `de3a8a79` | `Row` | `Stokes theorem on a face` | `exact for Yee and Whitney edge cochains (sum of edge circulations equals the face curl times area)` |
| 547 | `54b9fc30` | `Row` | `Fundamental theorem for gradients` | `exact: sum of edge differences along a path telescopes to f(end) - f(start)` |
| | | | **Product rules and algebra** | |
| 548 | `78e37d83` | `Row` | `grad(f g) = f grad g + g grad f` | `exact with arithmetic averages: D(fg) = mean(f) Dg + mean(g) Df; pointwise Leibniz without averaging fails` |
| 549 | `5ca424f5` | `Row` | `div(f A) = grad f . A + f div A` | `exact on MAC with face-averaged f; otherwise O(h**2)` |
| 550 | `ef8aba5c` | `Row` | `div(u x v) = v . curl u - u . curl v` | `exact only in integrated (summation by parts) form on compatible complexes` |
| 551 | `77195981` | `Row` | `wedge product Leibniz d(a wedge b) = da wedge b + (-1)**k a wedge db` | `exact for cup and antisymmetrised cup (verified), associativity fails for the antisymmetrised version, graded commutativity fails for the cup` |
| | | | **Spectral and structural identities** | |
| 552 | `45f51da6` | `Row` | `Green identities (scalar, cotan, graph)` | `exact with symmetric weights (G = -D**T, cotan symmetry)` |
| 553 | `6d43213b` | `Row` | `Hodge decomposition (exact + coexact + harmonic)` | `exact orthogonal decomposition of any finite complex with positive definite inner products` |
| 554 | `36f7b5a3` | `Row` | `Poincare lemma on contractible complexes` | `exact (cone homotopy or spanning tree integration)` |
| 555 | `eb02f5b3` | `Row` | `Hodge star involution (star star = (-1)**(k*(n-k)))` | `exact for diagonal stars with the primal-dual-primal sign convention` |
| 556 | `5b539843` | `Row` | `Maximum principle` | `needs nonnegative cotan weights (Delaunay or intrinsic Delaunay) or M-matrix structure; fails for obtuse triangulations` |
| 557 | `ba1f616f` | `Row` | `Energy conservation for Yee wave schemes` | `exact discrete energy (E**2 + H**(n-1/2) H**(n+1/2)) for S < 1` |


### Part P10 — NETWORKS, TRANSPORT, IMAGES, FLUIDS AND VECTOR FIELDS ON MESHES  (leaves 558..599)


#### P10.C01 Electrical Networks, Response Matrices And Kron Reduction  (leaves 558..570, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 558 | `7396998d` | `Rule` | `Response (Dirichlet-To-Neumann) Matrix` | `for boundary vertex set B and interior I the Schur complement Lambda = L_BB - L_BI L_II**(-1) L_IB maps boundary potentials to boundary currents; it is symmetric, has zero row sums and nonpositive off-diagonal entries, i.e. it is itself the Laplacian of a weighted graph on B (Kron reduction), verified exactly for 50 random weighted graphs on 7 vertices with 3 vertices kept` |
| 559 | `cd60a1bf` | `Rule` | `Kron Reduction Preserves Resistances` | `eliminating interior vertices leaves the effective resistance between any two kept vertices unchanged, because the potentials solving L f = injected current on the kept set are those of the reduced network (Dorfler-Bullo)` |
| 560 | `62eeb69f` | `Rule` | `Star-Mesh Transform` | `eliminating a vertex v with conductances c_1, ..., c_d to its neighbours creates an edge of conductance c_i*c_j/(c_1 + ... + c_d) between every pair of neighbours i, j (one Gaussian elimination step on the Laplacian; for d = 3 it is the Y-Delta transform with Delta conductances c_i*c_j/(c_1 + c_2 + c_3))` |
| 561 | `6aed426b` | `Rule` | `Circular Planar Networks (Curtis-Ingerman-Morrow)` | `the conductances of a well-connected circular planar network are uniquely determined by the response matrix, the discrete analogue of the Calderon problem; the Dirichlet-to-Neumann map of a 2D discretised Laplace problem determines the interior conductances for critical circular planar graphs` |
| 562 | `0d94328c` | `Rule` | `Commute Time Identity` | `for a connected graph with m unit-weight edges E_a[T_b] + E_b[T_a] = 2*m*R_eff(a, b) (Chandra et al.), verified exactly in rational arithmetic on 20 random graphs with 6 vertices (hitting times from a linear system, resistances from the Laplacian pseudo-inverse)` |
| 563 | `247f09fc` | `Rule` | `Hitting Times From The Laplacian` | `with T the hitting time of vertex b the vector t_v = E_v[T_b] solves (I - P) t = 1 off b and t_b = 0 with P = D**(-1) A (a Dirichlet Poisson problem on the non-absorbing vertices with right-hand side 1)` |
| 564 | `27be5b89` | `Rule` | `Kirchhoff Index` | `Kf(G) = sum over vertex pairs of R_eff = n * sum over nonzero eigenvalues of 1/lambda_i; exact values: K4: 3, C6: 35/2, P5: 20 (a path of n vertices gives sum k(n - k)), Q3: 58/3, Petersen: 33 (computed with exact fractions via pseudo-inverse solves)` |
| 565 | `e98a5252` | `Rule` | `Determinant Of The Reduced Laplacian: the product of the nonzero eigenvalues of L is n*tau(G) (matrix-tree theorem), e.g. K4: 4**3 = 64 = 4*16 and spanning tree entropy (1/n) log tau is a spectral quantity of the lattice limit (log tau/n` | `4*G/pi = 1.1662 for Z**2 with G Catalan's constant)` |
| 566 | `0b41d2c9` | `Rule` | `DC Power Flow` | `with susceptances b_e the real power injections P satisfy B_w theta = P where B_w = A diag(b_e) A**T is a weighted Laplacian (A the incidence matrix), line flows are f = diag(b_e) A**T theta, and the PTDF matrix diag(b) A**T B_w**+ gives the flow sensitivity to injections; the reduced problem fixes one reference angle theta_ref = 0` |
| 567 | `81d42ad0` | `Rule` | `Network Laplacian Dynamics` | `x' = -L x is consensus dynamics converging to the mean at rate lambda_2 (algebraic connectivity) and with L = B B**T the contraction of the disagreement x - mean(x) is exactly exp(-lambda_2*t) in the slowest mode (the Fiedler vector)` |
| 568 | `6b5e19ac` | `Rule` | `Eigenvalue Interlacing For Edge Addition` | `adding one edge to a graph changes the Laplacian by a rank one positive semidefinite term and gives lambda_i <= lambda_i' <= lambda_(i+1) (and lambda_max' <= lambda_max + 2), verified on 50 random graphs` |
| 569 | `0dfcab2b` | `Rule` | `Line Graph Identity` | `with the unsigned incidence matrix B_u one has B_u**T B_u = A_line + 2*I (verified), and for the signed incidence matrix the nonzero spectra of B**T B (edge down-Laplacian) and B B**T (vertex Laplacian) coincide (checked on a random graph with 6 vertices)` |
| 570 | `ab667eb6` | `Rule` | `Weighted Cut Duality` | `the maximum flow value from s to t equals the minimum weight of an s-t cut (Ford-Fulkerson) and is the discrete duality between a divergence-constrained flow and a potential-difference constrained cut; the max-flow problem max flow s.t. div f = (value) at s, -(value) at t, abs(f_e) <= c_e is dual to min of sum c_e*abs(grad phi_e) with phi(t) - phi(s) = 1 (the co-area formula for the graph total variation)` |


#### P10.C02 Optimal Transport And Flows On Graphs  (leaves 571..576, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 571 | `358da213` | `Rule` | `Beckmann Form Of Graph Wasserstein-1` | `W_1(mu, nu) = min over edge flows f with div f = mu - nu of sum_e w_e*abs(f_e) (a minimum-cost flow, integral for integral data because the incidence matrix is totally unimodular), with Kantorovich-Rubinstein dual max of sum phi*(mu - nu) subject to abs(grad phi_e) <= w_e` |
| 572 | `51959f1f` | `Rule` | `Wasserstein-1 Of Two Dirac Masses` | `W_1(delta_a, delta_b) is the weighted shortest path distance and the optimal flow is a shortest path; the Ollivier-Ricci curvature is the contraction ratio of W_1 between neighbour measures (computed with a successive shortest path min-cost flow on 5 x 5 supports for all curvature values in this catalogue)` |
| 573 | `7c23c291` | `Rule` | `Graph Wasserstein-2 (Maas, Chow-Huang-Li-Zhou)` | `the dynamical formulation with continuity equation rho' + div(rho*v) = 0 and the logarithmic mean of rho_i, rho_j on edges makes the heat flow of the graph Laplacian the gradient flow of the entropy, giving a Riemannian structure on the probability simplex` |
| 574 | `b0585d7b` | `Rule` | `Reversibility And Curl-Free Flux` | `an irreducible Markov chain with stationary law pi is reversible iff its edge flux f_ij = pi_i P_ij - pi_j P_ji vanishes identically, equivalently iff the probability current is the zero element of the flow space; Kolmogorov's criterion (cycle products of P equal for both directions) is the condition that the log-ratio flow has zero circulation` |
| 575 | `31a67374` | `Rule` | `Probability Current Decomposition` | `the net current of a stationary chain is divergence-free (sum of net current into each state is zero), so it lies in the cycle space ker B and its Hodge decomposition has no gradient part, the discrete statement behind stochastic thermodynamics (entropy production = sum over cycles of the current times the cycle affinity)` |
| 576 | `b7f14b48` | `Rule` | `Traffic Equilibrium And Potentials` | `user equilibrium flows with link cost functions c_e(f_e) minimise the Beckmann potential sum_e integral of c_e over [0, f_e] (subject to divergence = demand), the flow minimiser of a convex energy on the graph (Beckmann-McGuire-Winsten)` |


#### P10.C03 Image Gradient Operators And Total Variation On Grids  (leaves 577..584, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 577 | `067ea288` | `Rule` | `Forward-Difference Gradient And Backward-Difference Divergence` | `with Neumann boundary (u_(i+1,j) - u_(i,j) with zero at the last row/column) the gradient grad u = (u_(i+1,j) - u_(i,j), u_(i,j+1) - u_(i,j)) and the divergence div p = p^1_(i,j) - p^1_(i-1,j) + p^2_(i,j) - p^2_(i,j-1) (with boundary conventions) satisfy <grad u, p> = -<u, div p> exactly (Chambolle 2004)` |
| 578 | `d2679b94` | `Rule` | `Operator Norm Of The Image Gradient: norm(grad)**2 = lambda_max(-div grad) <= 8 for unit spacing (Chambolle), with lambda_max of the N x N Neumann grid Laplacian equal to 6.8284, 7.6955, 7.9231 for N = 4, 8, 16 (computed) and tending to 8 = 4 + 4 as N` | `infinity, which fixes the step-size bound tau*sigma*norm(grad)**2 < 1 of primal-dual (Chambolle-Pock) algorithms at tau*sigma < 1/8` |
| 579 | `7005bdae` | `Rule` | `Chambolle Projection Algorithm Step` | `the dual iteration p^(k+1) = (p^k + tau*grad(div p^k - g/lambda))/(1 + tau*abs(grad(div p^k - g/lambda))) converges for tau <= 1/8 (proved), in practice for tau <= 1/4, solving the isotropic total variation denoising problem min TV(u) + (1/(2*lambda))*norm(u - g)**2` |
| 580 | `674c6e63` | `Rule` | `Anisotropic Versus Isotropic Total Variation` | `TV_aniso(u) = sum (abs(u_(i+1,j) - u_(i,j)) + abs(u_(i,j+1) - u_(i,j))) measures perimeter in the l1 metric (favouring axis-aligned edges), TV_iso(u) = sum sqrt((D_x u)**2 + (D_y u)**2) measures the Euclidean perimeter up to grid metrication errors; both satisfy the co-area formula` |
| 581 | `6624d4b5` | `Rule` | `Discrete Co-Area Formula For TV` | `TV_aniso(u) = integral over t of the l1-perimeter of the level set {u > t} dt (the graph co-area formula with unit weights on the grid graph, verified in exact integers for random level functions on small graphs)` |
| 582 | `38c3a693` | `Rule` | `Poisson Image Editing` | `seamless cloning solves Delta f = div v inside a region with f = f* on the boundary (v the guidance gradient field), i.e. the 5-point Laplacian system L f = D v with Dirichlet data, a single sparse symmetric positive definite solve (Perez-Gangnet-Blake 2003)` |
| 583 | `48e1b9bd` | `Rule` | `Integration Of A Gradient Field (Shape From Shading)` | `the least squares solution of grad z = (p, q) solves L z = -div (p, q) with Neumann conditions; the residual has zero divergence and equals the curl part of (p, q) (non-integrability), the Hodge projection onto the exact part (Frankot-Chellappa for periodic fields via the DFT of the symbols)` |
| 584 | `4ef70b85` | `Rule` | `Gradient Domain Methods` | `the discrete Poisson system obtained from the image gradient field is solved by FFT (O(N**2 log N) for an N x N image), multigrid or conjugate gradients; the condition number of the N x N Dirichlet 5-point Laplacian is cot(pi/(2*(N + 1)))**2 (about 4*(N + 1)**2/pi**2)` |


#### P10.C04 Fluids, Projection Methods And Geophysical Grids  (leaves 585..593, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 585 | `8ce3f9b7` | `Rule` | `Chorin Projection Step` | `u* = u^n + dt*(convection and diffusion), solve D G p = D u*/dt, u^(n+1) = u* - dt*G p; on a MAC grid D u^(n+1) = 0 exactly and the nullspace is the constants (compatibility: sum of boundary fluxes of u* equals zero), the discrete Helmholtz projection with no spurious modes` |
| 586 | `c2999106` | `Rule` | `Accuracy Of Projection Methods` | `Chorin's non-incremental projection is first order in time for the velocity (Rannacher 1992) with a numerical boundary layer in the pressure near the wall; incremental pressure-correction and rotational forms (Timmermans-Minev-van de Vosse, Guermond-Shen) give improved pressure accuracy` |
| 587 | `b406ea6d` | `Rule` | `MAC Inf-Sup Stability` | `the MAC scheme for Stokes satisfies a discrete inf-sup condition between the staggered velocity and cell pressure (Nicolaides-Wu 1996, Han-Wu), the discrete counterpart of the compatibility of the pair (H(div)-type velocity with L2 pressure) and the reason for the absence of spurious pressure modes` |
| 588 | `8e151bbe` | `Rule` | `Arakawa Grids` | `the A grid (all variables collocated) has a computational mode in the geostrophic adjustment, the B grid (velocity components at vertices, mass at cell centres), the E grid (rotated B) and the C grid (normal velocity at faces, the MAC layout) differ in gravity-wave dispersion; the C grid gives the best representation when the Rossby radius of deformation is larger than the grid spacing, while the B and E grids suit small radii (Arakawa-Lamb 1977, Randall 1994)` |
| 589 | `d84fa1a3` | `Rule` | `TRiSK Scheme On Hexagonal And Voronoi C-Grids` | `Thuburn-Ringler-Skamarock-Klemp (2009) design a staggered C-grid shallow water scheme on arbitrary orthogonal Voronoi meshes with exact discrete curl grad = 0, mass conservation, and energy and potential enstrophy conservation from the mimetic Coriolis-type operator, used in the MPAS model; its operators are the DEC operators with diagonal circumcentric stars` |
| 590 | `bba7f1ea` | `Rule` | `Pressure-Robust Methods` | `velocity fields of H(div)-conforming discretisations (RT, BDM) are exactly divergence-free in the discrete sense (div V_h = Q_h), so the velocity error of a Stokes problem does not depend on the pressure or on gradient forces (Linke 2014); Scott-Vogelius pairs P_k-P_(k-1)^disc on barycentric refinements (Guzman-Neilan) and HDG methods (Lehrenfeld-Schoeberl) provide the same property` |
| 591 | `9e722d69` | `Rule` | `Vorticity Streamfunction Formulation In DEC` | `omega = d u (dual face circulation per area), u = star d psi, Delta psi = -omega with psi a primal 0-form; for planar flows this decouples into two scalar Poisson problems, the discretisation preserving mean vorticity exactly and energy/enstrophy with an Arakawa-type Jacobian` |
| 592 | `5ab05422` | `Rule` | `Geophysical Spherical And Polar Grids` | `the conservative discrete divergence on a polar grid is (1/(r_i*dr))*(r_(i+1/2)*u_(i+1/2) - r_(i-1/2)*u_(i-1/2)) + (1/(r_i*dtheta))*(v_(j+1/2) - v_(j-1/2)), exact Gauss theorem per annular cell; the pole is treated with a half-cell or a polar cap to avoid the singularity and the time step restriction from the convergence of meridians` |
| 593 | `36a89909` | `Rule` | `Cubed-Sphere And Icosahedral Grids` | `cubed-sphere grids use equiangular gnomonic maps with a discrete metric and edge treatments that keep the geometric conservation law, icosahedral (geodesic) grids use hexagonal Voronoi cells with 12 pentagons, the only defects: the dual triangulation has 12 vertices of valence 5 in an otherwise valence-6 mesh with angle defect pi/3 each (equilateral case), total 4*pi = 2*pi*chi` |


#### P10.C05 Vector Field Design And Connections On Meshes  (leaves 594..599, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 594 | `28ad20e1` | `Rule` | `Discrete Poincare-Hopf Theorem` | `a tangent vector field on a closed triangulated surface with isolated singularities has index sum chi (2 - 2*g), the discrete analogue of the Gauss-Bonnet theorem and of d(v) summing to 2*pi*chi; indices are defined by the winding of the field around each vertex relative to the parallel transport` |
| 595 | `130af013` | `Rule` | `Trivial Connection (Crane-Desbrun-Schroeder 2010)` | `given target indices k_v with sum k_v = chi the angle holonomy around each vertex must equal 2*pi*k_v - d(v); solving a graph Laplacian-type linear system for the connection one-form on dual edges gives a smooth direction field with prescribed singularities, with 2*g extra cycle conditions on the harmonic part` |
| 596 | `ce9a17ca` | `Rule` | `Connection Laplacian` | `the complex-valued Laplacian L_nabla f_i = sum_j w_ij*(f_i - r_ij f_j) with r_ij the unit complex rotation aligning the tangent frames of i and j (transport along the edge) is Hermitian positive semidefinite, whose smallest eigenvector gives the smoothest tangent vector field (Knoeppel-Crane-Pinkall-Schroeder 2013, globally optimal direction fields) and whose spectrum encodes the holonomy (curvature) of the surface` |
| 597 | `0eb269ec` | `Rule` | `n-Direction Fields` | `replacing r_ij by r_ij**n gives smooth n-RoSy symmetric fields (n = 2 line fields, n = 4 cross fields) and singularities of index multiples of 1/n; the eigenproblem is again a Hermitian sparse problem solved by inverse iteration with one prefactorisation` |
| 598 | `365ad6d7` | `Rule` | `Discrete Hodge Decomposition Of Tangent Fields` | `on a genus-g mesh a tangent field splits into a curl-free part d phi, a divergence-free part star d psi and a harmonic part of dimension 2*g, with phi and psi from two cotan Poisson solves (Fisher et al. 2007, Polthier-Preuss 2003)` |
| 599 | `04f9ae11` | `Rule` | `Streamlines Of Divergence-Free Fields` | `for a divergence-free field on the dual complex the flux stream function psi satisfies d psi = star u and streamlines are level sets of psi, extracted by marching triangles on the piecewise linear interpolant of psi` |


### Part P11 — CURVILINEAR GRIDS, GRAPH SPECTRAL FACTS, TOPOLOGY OF MESHES AND HOMOLOGY COMPUTATIONS  (leaves 600..731)


#### P11.C01 Curvilinear And Non-Uniform Grids, Geometric Conservation Law  (leaves 600..612, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 600 | `6fe2a991` | `Rule` | `Tensor-Product Non-Uniform Grids` | `with spacing h_i varying along each axis the staggered operators D v = (v_(i+1/2) - v_(i-1/2))/h_i and G p = (p_(i+1) - p_i)/(h_(i+1/2)) remain exact incidence matrices up to diagonal scaling, so div curl = 0 and curl grad = 0 stay exact and G = -W**(-1) D**T W with W the cell and face volume weights` |
| 601 | `8acd10c0` | `Rule` | `Collocated Central Differences On Non-Uniform Grids` | `the 3-point formula (h_-**2 f_+ - h_+**2 f_- + (h_+**2 - h_-**2) f_0)/(h_+ h_-(h_+ + h_-)) with h_+ = x_+ - x_0, h_- = x_0 - x_- is exact for quadratics and has error (approximation minus exact) h_+ h_- f'''/6, second order for any ratio h_+/h_- (checked: ratio 1:3 gives -3.97e-3, -3.84e-5, -3.83e-7 for h_+ = 0.1, 0.01, 0.001), while the corresponding second-derivative formula is only first order unless the ratio is 1 + O(h)` |
| 602 | `d7f9b154` | `Rule` | `Curvilinear Coordinates` | `with a coordinate map x(xi) and Jacobian J = det(dx/dxi) the divergence of a vector field u in conservative form is (1/J) d/d xi^j (J u^j) with contravariant components u^j = (d xi^j/dx).u; the discrete version is exact (Gauss theorem per cell) if the face fluxes use the area vectors of the cell faces` |
| 603 | `8023b426` | `Rule` | `Geometric Conservation Law (GCL)` | `the discrete metric terms must satisfy sum over the faces of a cell of the face area vectors = 0 (closed polyhedral cells) and in the time dependent case the volume change equals the swept volume; violation of the GCL makes a constant flow field non-constant after one step (free-stream preservation fails), a key requirement for curvilinear and moving meshes (Thomas-Lombard 1979, Farhat et al.)` |
| 604 | `6cea9839` | `Rule` | `Metric Identities For High-Order Curvilinear Schemes` | `sum_(j) d/d xi^j (J d xi^j/dx_i) = 0 (i = 1..3) must hold discretely; computing J d xi/dx by the conservative curl form (cross product of tangent vectors differentiated) ensures it for all orders on SBP-type operators (Vinokur-Yee, Kopriva)` |
| 605 | `b917d098` | `Rule` | `Skewed Cell Faces In Staggered Grids` | `when the face normal is not aligned with the line joining adjacent cell centres the two-point flux T*(p_j - p_i) is inconsistent (error O(1) for anisotropic or skewed meshes); non-orthogonal correction terms (deferred correction with the transverse gradient) or multipoint flux approximations restore consistency` |
| 606 | `244a135b` | `Rule` | `Orthogonal Meshes` | `for a mesh with orthogonal primal-dual pairing (Voronoi-Delaunay, rectangular, or well-centred simplicial meshes) the diagonal stars are exact in the sense of consistency (second order for the Hodge star on smooth fields in symmetric patterns) and no non-orthogonal correction is needed` |
| 607 | `c0ab8418` | `Rule` | `Cell-Centred Versus Vertex-Centred Finite Volume` | `on a triangle mesh the cell-centred scheme with circumcentre at the cell centre yields the same two-point flux as the vertex-centred (Voronoi) scheme on the dual mesh: T_ij = abs(dual edge)/abs(edge) = (cot alpha + cot beta)/2` |
| 608 | `652da017` | `Rule` | `Hexagonal And Triangular Staggering` | `the staggered C-grid on a hexagonal-pentagonal Voronoi mesh uses cells as hexagons, normal velocity at edges, vorticity at the triangular vertices; the operators are exactly the DEC d_0, d_1 with diagonal stars (primal triangle edges lengths l_e, dual edge lengths d_e)` |
| 609 | `323bc9cf` | `Rule` | `Exact Commutation Of Interpolation` | `on a staggered grid the two-point face average S commutes with differences in the sense D S = S D in the interior of the periodic uniform grid (the averaging and difference operators share the shift algebra), the identity behind the product rules above` |
| 610 | `2d55f5d6` | `Rule` | `Time Dependent Grids And Fluxes` | `for a moving mesh the cell volume V^(n+1) - V^n equals the sum over faces of the swept volumes (space conservation law), and the discrete advection operator needs fluxes through the moving faces equal to the face velocity times the area vector to preserve constants` |
| 611 | `980251b4` | `Rule` | `Grid Anisotropy In Dispersion` | `for the 3D Yee scheme with Courant number S = c*dt/h and propagation direction n (unit vector) the numerical phase velocity is v_num/c = 1 + (k*h)**2*(S**2 - sum_j n_j**4)/24 + O((k*h)**4) (checked numerically for axis, face-diagonal and body-diagonal directions), so the error vanishes along the body diagonal at S = 1/sqrt(3), is -(1 - S**2)*(k*h)**2/24 along a coordinate axis and is anisotropic for every S < 1` |
| 612 | `6a7488cb` | `Rule` | `4th-Order Staggered Difference` | `(-1/24, 9/8, -9/8, 1/24)/h at offsets (3/2, 1/2, -1/2, -3/2) differentiates polynomials up to degree 4 exactly (checked in exact fractions) with error of magnitude 3*h**4*abs(f^(5))/640 (approximation minus exact equals -3*h**4*f^(5)/640, computed from x**5), about seven times smaller than the 1/30 constant of the central 4th-order stencil, and modified wavenumber (9/8)*2*sin(theta/2) - (1/24)*2*sin(3*theta/2) over h` |


#### P11.C02 Spectral Facts About Graph Laplacians (Calculus Form)  (leaves 613..623, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 613 | `2d174c47` | `Rule` | `Fiedler Lower Bound` | `every connected graph on n vertices has lambda_2(L) >= 2*(1 - cos(pi/n)) with equality for the path P_n (Fiedler 1973; checked on 156 random connected graphs)` |
| 614 | `e345eb4f` | `Rule` | `Largest Eigenvalue Bounds` | `lambda_max(L) <= n and lambda_max(L) <= max over edges (u, v) of (deg u + deg v) (Anderson-Morley), both verified on 156 random connected graphs, with lambda_max = n iff the complement graph is disconnected` |
| 615 | `2696083c` | `Rule` | `Vertex Connectivity Bound` | `lambda_2 <= (n/(n - 1))*delta_min with delta_min the minimum degree (checked on 156 graphs) and lambda_2 <= kappa(G) for non-complete graphs (Fiedler), the vertex connectivity` |
| 616 | `e2822db2` | `Rule` | `Diameter And Algebraic Connectivity` | `lambda_2 >= 4/(n*D) for a connected graph on n vertices with diameter D (Mohar 1991), a spectral form of the isoperimetric inequality` |
| 617 | `82a9c6fe` | `Rule` | `Laplacian Spectrum Of A Path And A Cycle` | `P_n: 2 - 2*cos(pi*k/n), k = 0..n-1 (eigenvectors cos(pi*k*(j + 1/2)/n)); C_n: 2 - 2*cos(2*pi*k/n), k = 0..n-1 (eigenvectors the Fourier modes); the cycle edge Laplacian B**T B has the same nonzero spectrum with edge Fourier eigenvectors` |
| 618 | `3e539e57` | `Rule` | `Edge Laplacian Of The Cycle` | `the signed edge Laplacian B**T B of C_n for a cyclically oriented cycle is the circulant tridiagonal matrix with diagonal 2 and off-diagonal -1 (indices mod n), eigenvalues 2 - 2*cos(2*pi*k/n), the zero eigenvalue belonging to the constant circulation (the harmonic flow beta_1 = 1)` |
| 619 | `727906a9` | `Rule` | `Interlacing Of Edge Addition` | `lambda_i <= lambda_i' <= lambda_(i+1) after adding an edge (verified on 50 random graphs); equivalently the Laplacian spectrum is monotone in the edge set, the discrete Rayleigh monotonicity` |
| 620 | `e9de46e9` | `Rule` | `Spectral Embedding Of The Hypercube` | `Q_d has Laplacian eigenvalues 2*k with multiplicity C(d, k), k = 0..d (Q3: 0, 2**3, 4**3, 6); the Fiedler eigenspace has dimension d and the lower Cheeger bound lambda_2/2 = 1 equals h_E(Q_d) = 1 exactly` |
| 621 | `0e403638` | `Rule` | `Trace Identities` | `trace(L) = 2*m for unit weights, trace(L**2) = sum_v deg(v)**2 + 2*m, the sum of the squares of the Laplacian eigenvalues; for the Petersen graph 0 + 5*4 + 4*25 = 120 = 10*9 + 30` |
| 622 | `b73eba26` | `Rule` | `Kemeny Constant` | `for the simple random walk with eigenvalues mu_i of P, K = sum over i >= 2 of 1/(1 - mu_i) equals the expected hitting time of a stationary-distributed target and is independent of the start; for a d-regular graph mu_i = 1 - lambda_i/d so K = d * sum over i >= 2 of 1/lambda_i` |
| 623 | `d1dff0bf` | `Rule` | `Heat Trace And Zeta Of A Graph` | `Z(t) = trace(exp(-t*L)) = sum_i exp(-t*lambda_i) with Z(0) = n, Z(infinity) = number of components and the zeta determinant det'(L) = product of the nonzero eigenvalues = n*tau(G)` |


#### P11.C03 Planar Graphs, Duality And Cycle Bases  (leaves 624..629, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 624 | `4c8d3e55` | `Rule` | `Planar Duality` | `the cycle space of a connected plane graph G equals the cut space of its planar dual G*, the Laplacian of G* is related to G by exchanging edges for dual edges, and the spanning trees of G correspond bijectively to complements of spanning trees of G*, so tau(G) = tau(G*) (verified: the cube Q3 and its dual octahedron both have 384 spanning trees)` |
| 625 | `d1aaf528` | `Rule` | `Faces As A Cycle Basis (MacLane)` | `a 2-connected planar graph's facial cycles minus one form a basis of the cycle space (dimension m - n + 1 = f_2 - 1 by Euler); the clique complex with all triangular faces filled has beta_1 = 0 for the triangulated sphere (octahedron: beta_1 = 0, computed)` |
| 626 | `4e1fe59f` | `Rule` | `Minimum Cycle Basis` | `a basis of the cycle space of minimum total length can be computed in polynomial time (Horton 1987 in O(m**3*n), later improved to O(m**omega) by Amaldi-Iuliano-Jurkiewicz-Mehlhorn-Rizzi), giving the sparsest representation of divergence-free flows; for a 2-connected planar graph all faces but one form a cycle basis (MacLane)` |
| 627 | `44171066` | `Rule` | `Fundamental Cycle Basis Of A Spanning Tree` | `the m - n + 1 fundamental cycles (one per non-tree edge) form a basis of the cycle space whose matrix has an identity block on the non-tree edges, hence it is a unimodular integral basis; a breadth-first tree gives cycles of length at most 2*D + 1 with D the diameter` |
| 628 | `7cb8bf41` | `Rule` | `Duality Of Flows And Potentials` | `a flow on a plane graph G is divergence-free iff it is the dual potential's difference on dual edges (stream function), so incompressible planar flows have the stream function on the dual vertices (faces); for the 2D MAC grid the stream function lives on vertices and the pressure on cells exactly in this sense` |
| 629 | `06272122` | `Rule` | `Euler Formula For Planar Graphs` | `n - m + f = 1 + c (f counts the outer face), with m <= 3*n - 6 for simple planar graphs with n >= 3 and m <= 2*n - 4 for bipartite planar graphs; the number of independent KVL loops is f - 1 = m - n + 1 for connected planar graphs` |


#### P11.C04 Chip-Firing And The Critical Group  (leaves 630..634, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 630 | `c994a99f` | `Rule` | `Chip-Firing Dynamics` | `firing a vertex v sends one chip along each incident edge, which in vector form is subtracting the column L_v of the Laplacian from the configuration; the reduced Laplacian L~ (sink row and column removed) governs stabilisation of sandpiles` |
| 631 | `2b162495` | `Rule` | `Critical Group (Sandpile Group)` | `the abelian group Z**(n-1)/(L~ Z**(n-1)) (cokernel of the reduced Laplacian), isomorphic to the torsion part of Z**n/(L Z**n), has order tau(G) (number of spanning trees) and is independent of the chosen sink (Biggs, Dhar, Cori-Rossin)` |
| 632 | `5474299c` | `Rule` | `Critical Group Of Complete Graphs` | `the critical group of K_n is (Z/n)**(n-2), of order n**(n-2) (Cayley), and the critical group of the cycle C_n is Z/n` |
| 633 | `0753fe6f` | `Rule` | `Burning Algorithm And Recurrent Configurations` | `a stable configuration is recurrent iff it passes Dhar's burning test; the recurrent configurations form a torsor over the critical group and are in bijection with spanning trees` |
| 634 | `fd1afbe8` | `Rule` | `Riemann-Roch For Graphs (Baker-Norine)` | `the divisor theory on a graph with the Laplacian as the principal divisor map satisfies the Riemann-Roch formula r(D) - r(K - D) = deg(D) + 1 - g with g = m - n + 1 and canonical divisor K = sum (deg(v) - 2) v, the discrete analogue of the classical theorem (here g equals beta_1, the cycle space dimension)` |


#### P11.C05 Subdivision, Links, Stars And Surface Combinatorics  (leaves 635..643, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 635 | `f4f9c2a4` | `Rule` | `Barycentric Subdivision` | `the simplices of the barycentric subdivision of K are the chains sigma_0 < sigma_1 < ... < sigma_k of simplices of K; it preserves the topological type (same homology), triangulated torus 3 x 3 (f = (9, 27, 18)) becomes f = (54, 162, 108), RP**2 (6, 15, 10) becomes (31, 90, 60), the octahedron (6, 12, 8) becomes (26, 72, 48) with chi = 0, 1, 2 unchanged and Betti numbers unchanged (computed with exact ranks, including the F_2 Betti numbers (1,1,1) of RP**2)` |
| 636 | `b99051c1` | `Rule` | `Subdivision Counts For Surfaces` | `for a closed triangulated surface barycentric subdivision gives f_0' = f_0 + f_1 + f_2, f_2' = 6*f_2 and f_1' = 3*f_2'/2 = 9*f_2; for the 3 x 3 torus 9 + 27 + 18 = 54 vertices, 108 triangles and 162 edges (checked by computation)` |
| 637 | `d46aef5c` | `Rule` | `Link And Star Of A Vertex` | `the star of v is the union of simplices containing v and the link is the subcomplex of faces of the star not containing v; in a closed triangulated surface the link of every vertex is a cycle of length deg(v) (valence), and the angle defect depends only on the star` |
| 638 | `724c86de` | `Rule` | `Pseudomanifold And Manifold Conditions` | `a pure 2-complex is a pseudomanifold if each edge lies in exactly two triangles and strongly connected; it is a closed surface if additionally all vertex links are single cycles; orientable iff the triangles can be oriented consistently, equivalently beta_2(F_2) = beta_2(Q) = 1 for the connected closed case` |
| 639 | `9d064d5c` | `Rule` | `Dehn-Sommerville For 2-Spheres` | `a simplicial 2-sphere with f_0 vertices has f_1 = 3*f_0 - 6 and f_2 = 2*f_0 - 4 (octahedron: 6, 12, 8; icosahedron: 12, 30, 20), exactly the combinatorics of chi = 2` |
| 640 | `dd51c6fd` | `Rule` | `Diagonal Of The Hodge Laplacians On Surface Triangulations` | `for a closed 2-manifold triangulation L_0 has diagonal entries deg(v), L_1 has diagonal entries 4 (each edge has 2 vertices and lies in 2 triangles) and L_2 has diagonal entries 3 (three edges per triangle); verified on the 4 x 4 triangulated torus (L_0 diagonal 6, L_1 diagonal 4, L_2 diagonal 3)` |
| 641 | `1c782813` | `Rule` | `Trace Of The Hodge Laplacians` | `trace L_0 = 2*f_1, trace L_1 = 2*f_1 + 3*f_2 = 4*f_1, trace L_2 = 3*f_2 = 2*f_1 on a closed surface triangulation (the traces of the up and down parts equal sums of vertex counts per face and per edge)` |
| 642 | `392cfbc8` | `Rule` | `Euler Characteristic From Vertex Valences` | `chi = f_0 - f_1 + f_2 = sum over vertices (1 - deg(v)/6) for a closed triangulated surface (since f_1 = sum deg/2 and f_2 = sum deg/3); regular valence 6 everywhere forces chi = 0 (torus, Klein bottle), and the icosahedron (valence 5) has chi = 12*(1/6) = 2` |
| 643 | `c610ccb6` | `Rule` | `Valence And Angle Defect` | `for an equilateral triangulation the angle defect of a vertex of valence d is 2*pi - d*pi/3 = pi*(6 - d)/3, so valence 6 is flat, valence 5 has positive curvature pi/3 and valence 7 has negative curvature -pi/3; total 2*pi*chi = (pi/3) * sum (6 - d)` |


#### P11.C06 Integral Homology And Smith Normal Form Examples (Exact)  (leaves 644..649, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 644 | `5b5680bf` | `Rule` | `Smith Normal Form Of The RP**2 Boundary` | `for the 6-vertex RP**2 the boundary matrix partial_2 (15 x 10) has invariant factors nine 1's and one 2, while partial_1 (6 x 15) has five 1's, so H_1(RP**2; Z) = Z/2 and H_2 = 0, matching the F_2 Betti number (1, 1, 1) and the rational Betti number (1, 0, 0) (computed by integer Smith reduction)` |
| 645 | `387e5254` | `Rule` | `Smith Normal Form Of The Klein Bottle` | `partial_2 of the 4 x 3 triangulation (36 x 24) has twenty-three 1's and one 2, partial_1 (12 x 36) has eleven 1's, so H_1 = Z + Z/2, H_2 = 0, H_0 = Z (Betti Q (1,1,0), F_2 (1,2,1))` |
| 646 | `546e0c44` | `Rule` | `Smith Normal Form Of The Torus And Octahedron` | `for the 3 x 3 torus partial_1 has eight 1's and partial_2 has seventeen 1's (no torsion, H_1 = Z**2), and for the octahedron partial_1 has five 1's and partial_2 seven 1's (H_1 = 0, H_2 = Z)` |
| 647 | `b66c39ca` | `Rule` | `Universal Coefficients In Practice` | `the F_p Betti numbers equal the rational ones plus the p-torsion contributions; checking beta_k(F_2) > beta_k(Q) (for example RP**2, Klein bottle) is the cheapest torsion test, with beta_k(F_p) computed by Gaussian elimination mod p` |
| 648 | `a7914785` | `Rule` | `Torsion And Orientability` | `H_(n-1)(M; Z) of a closed connected n-manifold has torsion Z/2 iff M is non-orientable, and H_n(M; Z) = Z iff orientable; RP**2 (H_1 = Z/2) and the Klein bottle (H_1 = Z + Z/2) illustrate this` |
| 649 | `a23afdd9` | `Rule` | `Computing Homology` | `the standard Smith normal form algorithm over Z is polynomial (Kannan-Bachem, Storjohann improved to O(m**omega log ...)); in practice persistent-homology-style sparse column reduction mod p is used, near-linear in the size for typical filtrations` |


#### P11.C07 Persistent Homology And Persistent Laplacians  (leaves 650..657, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 650 | `ba59bc5b` | `Rule` | `Filtration And Persistence Module` | `a nested family K_0 subset K_1 subset ... of complexes gives homology groups H_k(K_i) linked by inclusion maps; the barcode is the multiset of intervals [birth, death) for the indecomposable summands (Zomorodian-Carlsson 2005), independent of the choice of field up to torsion` |
| 651 | `850ddb93` | `Rule` | `Stability Theorem (Cohen-Steiner-Edelsbrunner-Harer 2007)` | `for tame functions f, g the bottleneck distance of their persistence diagrams is at most the sup-norm distance norm(f - g)_infty, so barcodes of sublevel set filtrations are stable under perturbation` |
| 652 | `0bcb0c0d` | `Rule` | `Persistence Algorithm` | `column reduction of the boundary matrix in the filtration order takes at most O(m**3) time (m the number of simplices) and is near-linear in practice; the clearing (twist) optimisation (Chen-Kerber), cohomology computation (de Silva-Morozov-Vejdemo-Johansson) and implicit coboundary storage (Bauer, Ripser) reduce the cost dramatically on Vietoris-Rips filtrations` |
| 653 | `0559612e` | `Rule` | `Cech Versus Rips Interleaving` | `Cech_r subset Rips_(2r) subset Cech_(2r) for balls of radius r (hence interleaved filtrations and the same persistent homology up to factor 2), and in Euclidean R**d Rips_(2r) is contained in Cech_(r*sqrt(2*d/(d + 1))) (Jung's theorem, de Silva-Ghrist)` |
| 654 | `78ddbca9` | `Rule` | `Alpha Complex` | `the subcomplex of the Delaunay triangulation of a point set consisting of simplices whose circumscribed (smallest empty) spheres have radius at most alpha, homotopy equivalent to the union of alpha-balls, with size O(n**ceil(d/2)) in R**d (O(n) in the plane), the efficient replacement of the Cech complex` |
| 655 | `56ec3a46` | `Rule` | `Persistent Laplacian (Wang-Nguyen-Wei 2020, Memoli-Wan-Wang 2022)` | `for K subset L the up-persistent Laplacian L_k^(K,L) is the Schur-complement-type positive semidefinite operator built from the boundary matrices of K and L; its kernel dimension equals the persistent Betti number beta_k^(K,L) exactly and its smallest positive eigenvalue carries additional (stability) information beyond the barcode` |
| 656 | `89dd3fa7` | `Rule` | `Hodge Laplacian Gap And Homology Stability` | `the smallest nonzero eigenvalue of L_k separates the harmonic subspace from the rest of the spectrum; a large gap means harmonic (homology) representatives are robust to perturbation of the cochain, the spectral analogue of long persistence` |
| 657 | `4575f2f6` | `Rule` | `Euler Characteristic Curve` | `chi(K_t) as a function of the filtration parameter is the alternating sum of the persistent Betti numbers and is computed in linear time from simplex counts, a coarse but cheap topological descriptor` |


#### P11.C08 Tetrahedral Cotangent Formula And Three-Dimensional Mesh Operators  (leaves 658..668, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 658 | `4586ee7c` | `Rule` | `Tetrahedral Cotangent Formula` | `the P1 stiffness entry of a tetrahedron between vertices i and j is K_ij = V*grad lambda_i . grad lambda_j = -(1/6)*l_kl*cot(theta_kl) with kl the edge opposite to ij and theta_kl the dihedral angle at kl between the faces (k, l, i) and (k, l, j) (maximum error 1.9e-10 against direct gradients over 200 random tetrahedra); the assembled 3D cotan matrix sums these contributions over all tetrahedra containing the edge ij` |
| 659 | `50a9c835` | `Rule` | `Face-Area Form Of The Stiffness` | `K_ij = -abs(F_i)*abs(F_j)*cos(phi_ij)/(9*V) with F_i the face opposite vertex i and phi_ij the dihedral angle between the faces F_i and F_j (equal to the dihedral angle at the opposite edge kl), verified to 5.7e-13 on 200 random tetrahedra; the diagonal entry follows from the zero row sums` |
| 660 | `073af35c` | `Rule` | `P1 Stiffness And Mass On A Tetrahedron` | `stiffness K_ij for i different from j is nonpositive iff the dihedral angle at the opposite edge is at most pi/2, so a mesh of nonobtuse tetrahedra (all dihedral angles at most pi/2) gives an M-matrix and the discrete maximum principle (Ciarlet-Raviart 1973, Krizek); the P1 mass matrix is V*(1 + delta_ij)/20` |
| 661 | `28e1db01` | `Rule` | `Delaunay In 3D Is Not Enough` | `in R**3 a Delaunay tetrahedralisation (empty circumspheres) can contain slivers (four nearly coplanar, nearly cocircular points) with obtuse dihedral angles, and then positive off-diagonal stiffness entries occur, so the 2D equivalence of Delaunay and nonnegative weights has no 3D analogue for P1; positivity needs nonobtuse dihedral angles` |
| 662 | `e7e3f6d5` | `Rule` | `Tetrahedron Quality Measures` | `the radius ratio 3*r_in/R_circ (inscribed to circumscribed radius) is at most 1 with equality exactly for the regular tetrahedron (computed 1.0), the radius-edge ratio R_circ/l_min bounds Delaunay refinement quality, and slivers have good radius-edge ratio but tiny volume and so poor conditioning` |
| 663 | `a61fd596` | `Rule` | `Sliver Removal` | `Delaunay refinement guarantees a bounded radius-edge ratio (a bound of 2 in 3D, Shewchuk) but no dihedral angle bound; slivers are removed by sliver exudation (Cheng-Dey-Edelsbrunner-Facello-Teng 2000, using vertex weights) or by perturbation, with a theoretical minimum dihedral angle that is only a few degrees` |
| 664 | `befb8a3f` | `Rule` | `Conditioning Of The P1 Stiffness Matrix` | `for a quasi-uniform mesh with mesh size h the condition number of the P1 stiffness matrix with Dirichlet conditions is O(h**(-2)); on non-uniform meshes it grows with the ratio of the largest to smallest element size and with poor element shape (small angles enlarge the largest eigenvalue relative to the diagonal)` |
| 665 | `fdd773e3` | `Rule` | `Volume And Gradient Formulas` | `V = abs(det(x_1 - x_0, x_2 - x_0, x_3 - x_0))/6, grad lambda_i = -n_i*abs(F_i)/(3*V) with n_i the outward unit normal of the face opposite i, so abs(grad lambda_i) = 1/h_i (the height) and sum_i grad lambda_i = 0` |
| 666 | `7031c790` | `Rule` | `Dihedral Angles Of Regular And Kuhn Tetrahedra` | `the regular tetrahedron has dihedral angle arccos(1/3) = 70.5288 degrees at all six edges; the Kuhn (path) tetrahedron with vertices (0,0,0), (1,0,0), (1,1,0), (1,1,1), six of which tile the unit cube around a diagonal, has dihedral angles 90, 90, 90, 60, 45, 45 degrees (computed), all at most 90 so the P1 stiffness is an M-matrix` |
| 667 | `81b5bb07` | `Rule` | `Whitney Complex In 3D Counts` | `the lowest-order complex has V, E, F, T unknowns for 0-, 1-, 2-, 3-forms; for a tetrahedralised ball chi = V - E + F - T = 1 (hence E = V + F - T - 1) and for a closed 3-manifold chi = 0` |
| 668 | `c5f5761c` | `Rule` | `Euler Relations For Tetrahedral Meshes Of A Ball` | `V - E + F - T = 1 with 4*T = 2*F_int + F_bd and F_bd = 2*V_bd - 4 for the triangulated boundary sphere; for Delaunay tetrahedralisations of large random (Poisson) point sets the mean ratios are T/V about 6.77 and E/V about 7.77 (mean vertex degree 48*pi**2/35 + 2 = 15.54)` |


#### P11.C09 Anisotropic And Tensor-Weighted Laplacians  (leaves 669..673, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 669 | `d4f9a832` | `Rule` | `Anisotropic P1 Stiffness On A Triangle` | `for a symmetric positive definite tensor K constant on the triangle, K_ij = (1/(4*Area)) * (J e_i)**T K (J e_j) with e_i the edge opposite vertex i (e_i = x_(i+2) - x_(i+1)) and J the rotation by 90 degrees, which reduces to the cotan matrix for K = I (K_ij = -(1/2) cot theta_k)` |
| 670 | `7e1f9ce7` | `Rule` | `Metric-Dependent Delaunay Condition` | `the off-diagonal entries of the anisotropic stiffness matrix are nonpositive iff the triangulation is Delaunay with respect to the metric induced by K**(-1) (angles measured in the metric K**(-1/2)), so maximum principle needs metric-adapted meshes when the anisotropy is strong` |
| 671 | `7278043a` | `Rule` | `Variable Scalar Coefficient` | `a piecewise constant coefficient a_T gives K_ij = sum over triangles T of a_T*(-(1/2) cot theta_k^T) (harmonic averaging of a at interfaces corresponds to the exactly conservative flux), and the total energy is sum_T a_T*Area*abs(grad f)**2` |
| 672 | `106d4a27` | `Rule` | `Diffusion Tensors On Surfaces` | `the anisotropic Laplace-Beltrami operator with tensor field in the tangent plane gives local stiffness (1/(4*Area)) (J e_i)**T K_T (J e_j) with K_T a 2 x 2 tensor in the face frame (Andreux et al. 2014, Boscaini et al. 2016 anisotropic spectral descriptors)` |
| 673 | `8981595f` | `Rule` | `Edge-Based Weights And Nonnegativity` | `an edge ij of a triangle mesh has a nonnegative weight with respect to the tensor field iff the sum of the two opposite angles measured in the metric K**(-1) is at most pi; strongly anisotropic fields require edge flips w.r.t. the field metric (anisotropic intrinsic Delaunay)` |


#### P11.C10 Edge Elements, Maxwell And Hodge Problems  (leaves 674..684, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 674 | `240a828f` | `Rule` | `Curl-Curl Problem: the time-harmonic Maxwell equation curl(mu**(-1) curl E) - omega**2*eps*E = i*omega*J discretised with Whitney or Nedelec edge elements gives (K - omega**2*M) e = f with K the curl-curl matrix (positive semidefinite, kernel the discrete gradients) and M the edge mass matrix; the problem is indefinite and in the low frequency limit omega` | `0 becomes singular` |
| 675 | `3eb3e68c` | `Rule` | `Dimension Of The Curl Kernel With Boundary` | `for the lowest-order Nedelec space with vanishing tangential trace (perfect conductor) the curl kernel on a contractible domain has dimension equal to the number of interior vertices (computed on a Delaunay mesh with 22 vertices, 14 interior and 8 on the boundary: 47 interior edges, 34 triangles, curl rank 33, kernel dimension 14); with all edges free the kernel dimension is V - 1 = 21` |
| 676 | `365b8307` | `Rule` | `Discrete Helmholtz Decomposition Of Edge Functions` | `e = e_0 + G phi with G the discrete gradient and e_0 satisfying the discrete divergence condition G**T M e_0 = 0; the curl-curl matrix annihilates G phi, so e_0 alone carries the physics, and the constraint is solved by Lagrange multiplier or by gauge (tree-cotree)` |
| 677 | `9e729abf` | `Rule` | `Low-Frequency Breakdown: for omega` | `0 the system matrix K - omega**2*M has an almost singular block on the gradient subspace (eigenvalues -omega**2*lambda_(M-weighted)) while the physical part has eigenvalues of size one; the stabilisation is to solve the Helmholtz-regularised or Hodge-split system with the discrete continuity equation imposed (Hiptmair 2002, Dular et al.)` |
| 678 | `6eb27770` | `Rule` | `Discrete Compactness` | `the Nedelec edge elements satisfy the discrete compactness property (Kikuchi 1987, Monk-Demkowicz 2001) which guarantees convergence of the nonzero eigenvalues of curl-curl without spurious modes, while the zero eigenspace (gradients) is exactly represented` |
| 679 | `7f99572f` | `Rule` | `Mass-Lumped Edge Elements And FIT` | `replacing the edge mass matrix M and the face mass matrix by diagonal matrices with entries eps*abs(dual face)/abs(edge) and (1/mu)*abs(dual edge)/abs(face) on a Delaunay-Voronoi pair gives the Finite Integration Technique (Weiland 1977) and the Yee scheme on Cartesian grids, the Maxwell grid equations C e = -d/dt b, C~ h = d/dt d + j with exact div-curl` |
| 680 | `f3fee0ed` | `Rule` | `Cell Method (Tonti)` | `Tonti's cell method organises physical variables as cochains on primal and dual cells (global variables) with topological balance laws (d) and constitutive Hodge-type laws, the physical formulation of DEC; it classifies the quantities (circulations on edges, fluxes on faces, densities on cells)` |
| 681 | `a06bc753` | `Rule` | `Edge Element Time Stepping` | `the explicit leapfrog for M e'' = -K e with lumped diagonal M is stable iff dt <= 2/sqrt(lambda_max(M**(-1) K)), with lambda_max bounded by 4*d*c**2/h_min**2-type quantities (4*d/h**2 for the cubical grid) so that dt <= h/(c*sqrt(d)) recovers the Courant condition of the Yee scheme` |
| 682 | `2990ab2c` | `Rule` | `Rectangular Waveguide Cutoffs` | `the TE_mn and TM_mn modes of a rectangular waveguide a x b have cutoff frequencies f_c = (c/2)*sqrt((m/a)**2 + (n/b)**2) (the eigenvalues of the 2D Laplacian with Neumann or Dirichlet conditions), a standard exact benchmark for edge element eigensolvers` |
| 683 | `e459c8fb` | `Rule` | `Spurious Modes Of Nodal Elements` | `with continuous nodal vector Lagrange elements and PEC boundary conditions the curl-curl eigenproblem has nonphysical eigenvalues (spurious modes) in non-convex domains because the discrete space does not contain the gradient space (the discrete kernel is smaller), whereas edge elements represent the gradient kernel exactly` |
| 684 | `25f5db38` | `Rule` | `Whitney Forms And FIT Equivalence` | `the edge element Maxwell scheme with Whitney basis and the FIT scheme share the same incidence matrices (curl) and differ only in the mass matrices (consistent versus diagonal lumped), so every topological property (div B conservation, charge conservation) coincides` |


#### P11.C11 Spectral Tables Of Hodge Laplacians On Named Graphs (Computed, Edge Laplacian B**T B Without Triangles)  (leaves 685..692, 8 leaves)

| ord | key | kind | expression | Spectrum of L_1 as value**multiplicity (nonzero part equals the nonzero vertex Laplacian spectrum) |
|---:|:---|:---|:---|:---|
| | | | **Computed edge Laplacian spectra** | |
| 685 | `674c76e0` | `Row` | `Cycle C6` | `0, 1**2, 3**2, 4 (beta_1 = 1, nonzero part = nonzero spectrum of L(C6) = 2 - 2*cos(2*pi*k/6))` |
| 686 | `64355dd0` | `Row` | `Cube Q3` | `0**5, 2**3, 4**3, 6 (beta_1 = 12 - 8 + 1 = 5)` |
| 687 | `e5301ecf` | `Row` | `Petersen graph` | `0**6, 2**5, 5**4 (beta_1 = 15 - 10 + 1 = 6)` |
| 688 | `7eee0895` | `Row` | `Complete bipartite K3,3` | `0**4, 3**4, 6 (beta_1 = 9 - 6 + 1 = 4)` |
| | | | **Closed forms** | |
| 689 | `dd4dd23b` | `Row` | `Path P_n` | `L_1 = B**T B has eigenvalues 2 - 2*cos(pi*k/n), k = 1..n-1 (no zero eigenvalue, beta_1 = 0)` |
| 690 | `2dc41cdf` | `Row` | `Cycle C_n` | `2 - 2*cos(2*pi*k/n), k = 0..n-1 (zero eigenvalue once)` |
| 691 | `16c72e4c` | `Row` | `Hypercube Q_d` | `L_1 nonzero spectrum 2*k with multiplicity C(d, k), k = 1..d, and zero with multiplicity 2**(d-1)*d - 2**d + 1` |
| 692 | `65e737a8` | `Row` | `Complete bipartite K_(a,b)` | `nonzero spectrum a + b (once, from the vector Laplacian eigenvalue), a (b - 1 times) and b (a - 1 times), zeros a*b - a - b + 1` |


#### P11.C12 Cotangent Laplacian Spectra Of Icosphere Meshes And Torus Closed Forms (Computed)  (leaves 693..699, 7 leaves)

| ord | key | kind | expression | Computed spectrum (value**multiplicity), generalised eigenproblem C phi = lambda M phi with mixed-area mass for the sphere meshes |
|---:|:---|:---|:---|:---|
| | | | **Unit sphere icosphere meshes (exact sphere spectrum 0, 2**3, 6**5, 12**7, 20**9)** | |
| 693 | `f35afe99` | `Row` | `Level 0 (icosahedron, 12 vertices)` | `0, 2**3, 4.3416**5, 5.2361**3` |
| 694 | `40c79964` | `Row` | `Level 1 (42 vertices)` | `0, 2**3, 5.4880**5, 9.2833**3, 9.8330**4, 13.1978**4, 13.2453**5, 14.8803**5` |
| 695 | `46b21b58` | `Row` | `Level 2 (162 vertices)` | `0, 2**3, 5.8653**5, 11.2340**3, 11.4146**4, 18.0043**5, 18.0931**4, 24.9983**5` |
| | | | **Interpretation** | |
| 696 | `fe4ab975` | `Row` | `Degree l = 1` | `the coordinate functions x, y, z are eigenfunctions with eigenvalue 2.0000 (three-fold) on every level to the printed accuracy` |
| 697 | `fb4ab4bc` | `Row` | `Degree l = 2` | `five-fold eigenvalue 4.3416, 5.4880, 5.8653 at levels 0, 1, 2 against the exact 6 (errors 1.658, 0.512, 0.135, ratios 3.2 and 3.8: second order)` |
| 698 | `fc4ab64f` | `Row` | `Degree l = 3` | `the exact 7-fold eigenvalue 12 splits into 3 + 4 under the icosahedral symmetry: (9.2833, 9.8330) at level 1 and (11.2340, 11.4146) at level 2 converging toward 12` |
| 699 | `f94ab196` | `Row` | `Degree l = 4` | `the exact 9-fold eigenvalue 20 splits into 5 + 4: (13.2453, 13.1978) at level 1 and (18.0043, 18.0931) at level 2` |


#### P11.C13 Triangulated Torus Closed Forms And Computed Spectra  (leaves 700..702, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 700 | `c5fdf28a` | `Rule` | `L0 Of The Triangulated Torus` | `for the m x n periodic square grid with one diagonal per square (diagonal direction (1,1)) the graph Laplacian eigenvalues are 6 - 2*cos(2*pi*a/m) - 2*cos(2*pi*b/n) - 2*cos(2*pi*(a/m + b/n)) for a = 0..m-1, b = 0..n-1 (verified against Jacobi eigenvalues for (m, n) = (3,3), (4,4), (5,4), (6,6) to 1e-13; (3,3) gives 0, 6**6, 9**2)` |
| 701 | `6cbe3da2` | `Rule` | `Smallest Nonzero Eigenvalues Of The Triangulated Torus` | `5 x 5: L0: 0, 2.76393**5; L1: 0**2, 0.50279**6; L2: 0, 0.50279**6, 1.38197; 6 x 6: L0: 0, 2**5; L1: 0**2, 0.35425**6; L2: 0, 0.35425**6, 1 (computed, Betti (1,2,1)); the first nonzero eigenvalues of L_1 and L_2 coincide (nonzero spectrum pairing)` |
| 702 | `2d3fee8a` | `Rule` | `Euler Characteristic Of The Torus Triangulations` | `f_0 = m*n, f_1 = 3*m*n, f_2 = 2*m*n so chi = m*n - 3*m*n + 2*m*n = 0 for all (m, n) (valence 6 everywhere, angle defect zero everywhere)` |


#### P11.C14 Betti Numbers Of Clique Complexes Of Named Graphs (Exact)  (leaves 703..716, 14 leaves)

| ord | key | kind | expression | Clique complex f-vector, Betti numbers over Q, Euler characteristic |
|---:|:---|:---|:---|:---|
| | | | **Triangle-free graphs (clique complex = the graph)** | |
| 703 | `1715d272` | `Row` | `K3,3` | `f = (6, 9), beta = (1, 4), chi = -3` |
| 704 | `332fae68` | `Row` | `K2,4` | `f = (6, 8), beta = (1, 3), chi = -2` |
| 705 | `35368902` | `Row` | `K4,4` | `f = (8, 16), beta = (1, 9), chi = -8` |
| 706 | `64355dd0` | `Row` | `Cube Q3` | `f = (8, 12), beta = (1, 5), chi = -4` |
| 707 | `e5301ecf` | `Row` | `Petersen graph` | `f = (10, 15), beta = (1, 6), chi = -5` |
| 708 | `674c76e0` | `Row` | `Cycle C6` | `f = (6, 6), beta = (1, 1), chi = 0` |
| 709 | `c088e622` | `Row` | `General complete bipartite K_(a,b)` | `beta = (1, (a - 1)*(b - 1)), chi = a + b - a*b` |
| | | | **Graphs with triangles or higher cliques** | |
| 710 | `761507f3` | `Row` | `Triangle C3` | `f = (3, 3, 1), beta = (1, 0, 0), chi = 1 (the cycle is filled)` |
| 711 | `0a7c7149` | `Row` | `Wheel (hub plus 4-cycle)` | `f = (5, 8, 4), beta = (1, 0, 0), chi = 1 (a disc)` |
| 712 | `69e51021` | `Row` | `Octahedron graph K2,2,2` | `f = (6, 12, 8), beta = (1, 0, 1), chi = 2 (the 2-sphere)` |
| 713 | `2b76966a` | `Row` | `Icosahedron graph` | `f = (12, 30, 20), beta = (1, 0, 1), chi = 2 (the 2-sphere)` |
| 714 | `a63cada2` | `Row` | `Complete graph K5` | `f = (5, 10, 10, 5, 1), beta = (1, 0, 0, 0, 0), chi = 1 (full 4-simplex)` |
| 715 | `bccfdae6` | `Row` | `Cross-polytope graph K2,2,2,2 (16-cell)` | `f = (8, 24, 32, 16), beta = (1, 0, 0, 1), chi = 0 (the 3-sphere)` |
| 716 | `bc0c6316` | `Row` | `Cross-polytope graph K2,...,2 (d parts)` | `clique complex is the boundary of the d-dimensional cross-polytope, the (d - 1)-sphere: beta = (1, 0, ..., 0, 1), chi = 1 + (-1)**(d-1)` |


#### P11.C15 Bilinear And Cubical Elements On The Unit Square (Exact Local Matrices)  (leaves 717..720, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 717 | `594a25b7` | `Rule` | `Q1 Nodal Element` | `on the unit square with nodes (0,0), (1,0), (1,1), (0,1) the stiffness matrix times 6 is [[4, -1, -2, -1], [-1, 4, -1, -2], [-2, -1, 4, -1], [-1, -2, -1, 4]] (the 9-point stencil weights 8/3 centre, -1/3 on the 8 neighbours after assembly) and the mass matrix times 36 is [[4, 2, 1, 2], [2, 4, 2, 1], [1, 2, 4, 2], [2, 1, 2, 4]] (computed with 2 x 2 Gauss quadrature, exact for bilinear products)` |
| 718 | `31ee7a21` | `Rule` | `Q1 Minus Edge Element On The Unit Square` | `the four edge functions (1 - y, 0), (y, 0) on the bottom and top edges and (0, 1 - x), (0, x) on the left and right edges (oriented in the positive axis direction) have mass blocks [[1/3, 1/6], [1/6, 1/3]] for the pair of x-edges and the same for the pair of y-edges (exact, integral of (1 - y)**2 = 1/3, of (1 - y)*y = 1/6), and curl values (+1, -1, -1, +1) for (bottom, top, left, right)` |
| 719 | `43b1e0a7` | `Rule` | `Q1 Minus Face Element (Rectangular Raviart-Thomas)` | `the face functions (1 - x, 0), (x, 0), (0, 1 - y), (0, y) have the same mass blocks [[1/3, 1/6], [1/6, 1/3]] and divergences (-1, +1, -1, +1); the curl-curl and grad-div matrices are rank one in each square and the lumped masses are 1/2 per function (the Yee face and edge weights on a square cell)` |
| 720 | `4086eab9` | `Rule` | `Lowest Order Cubical Complex On A Cube` | `Q1 minus Lambda^k has dimensions 8, 12, 6, 1 (nodes, edges, faces, cell) with Euler characteristic 8 - 12 + 6 - 1 = 1 of a ball, the same incidence structure as the Yee cell` |


#### P11.C16 Polyhedra, Volumes And Discrete Green's Theorem  (leaves 721..726, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 721 | `ed9b0602` | `Rule` | `Shoelace Formula (Discrete Green)` | `the area of a simple polygon with vertices (x_i, y_i) in counterclockwise order is A = (1/2)*sum_i (x_i*y_(i+1) - x_(i+1)*y_i), the discrete form of A = (1/2)*closed integral (x dy - y dx) (rectangle 4 x 3 gives 12)` |
| 722 | `91c82d53` | `Rule` | `Polyhedron Volume By The Divergence Theorem` | `for a closed oriented triangulated surface the enclosed volume is V = (1/6)*sum over triangles (a, b, c) of the determinant det(a, b, c) (sum of signed tetrahedron volumes with the origin as apex), exact for polyhedra; the unit cube triangulated by 12 triangles gives 1 (computed)` |
| 723 | `a712b575` | `Rule` | `Centroid And Moments From Boundary Sums` | `the first moment of a polyhedron is sum over boundary triangles of the volume of the cone from the origin times the centroid of the cone (a + b + c)/4, again an exact discrete Stokes application` |
| 724 | `60a76645` | `Rule` | `Discrete Isoperimetric Inequality For Polygons: among polygons with n sides and perimeter P the regular n-gon maximises the area A = (P**2/(4*n))*cot(pi/n) (equals the shoelace area of the regular polygon); the discrete analogue of A <= P**2/(4*pi) with limit as n` | `infinity` |
| 725 | `d0e19d5a` | `Rule` | `Pick Theorem And Lattice Polygons` | `for a lattice polygon A = I + B/2 - 1 with I interior and B boundary lattice points (provable from Euler's formula for the unimodular triangulation of the polygon, each triangle having area 1/2)` |
| 726 | `b6e95152` | `Rule` | `Mean Value Property And Discrete Harmonic Functions On Meshes` | `a function with C f = 0 on interior vertices of a planar triangulation with nonnegative weights is a weighted average of its neighbours (mean value property), the discrete maximum principle for f and the uniqueness of the Dirichlet problem (mesh Laplacian harmonicity is the discrete counterpart of harmonicity)` |


#### P11.C17 Circle Packings And Discrete Conformal Structures  (leaves 727..731, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 727 | `04ace397` | `Rule` | `Koebe-Andreev-Thurston Theorem` | `for every triangulation of the sphere there is a circle packing in the sphere with tangency graph the triangulation, unique up to Mobius transformations (Koebe 1936, Andreev 1970, Thurston 1985); the radii r_i satisfy at each interior vertex that the angles of the surrounding triangles of the tangent triangle with sides r_i + r_j sum to 2*pi` |
| 728 | `d8c05a0d` | `Rule` | `Rodin-Sullivan Convergence` | `hexagonal circle packings of simply connected regions with vanishing mesh converge to the Riemann map (Rodin-Sullivan 1987), in the C-infinity sense by He-Schramm (1998), the first discrete analogue of the Riemann mapping theorem` |
| 729 | `9e78d5eb` | `Rule` | `Discrete Conformal Equivalence Of Triangle Meshes` | `two metrics l and l~ on the same triangulation are discretely conformally equivalent if l~_ij = exp((u_i + u_j)/2)*l_ij for a function u on the vertices (Luo 2004, Springborn-Schroder-Pinkall 2008); the Gauss curvature (angle defect) of l~ is the gradient of a convex functional of u and the Laplacian is given by the cotan weights of l~` |
| 730 | `c081a8ee` | `Rule` | `Discrete Uniformization` | `given target defects K*_i with total 2*pi*chi, Newton iteration on the convex functional computes the conformal factor u with prescribed curvature (flat metric with cone singularities for K* = 0); keeping the mesh intrinsic Delaunay by edge flips during the iteration restores existence and global convergence (Gu-Luo-Sun-Wu 2018, Springborn 2020)` |
| 731 | `99e11d35` | `Rule` | `Combinatorial Ricci Flow (Chow-Luo 2003)` | `the flow du_i/dt = K*_i - K_i on circle packing metrics with the angle defect K_i converges exponentially to the packing of constant curvature, giving a constructive uniformization of surfaces` |


### Part P12 — LATTICE GAUGE THEORY, DIRAC-KAEHLER OPERATORS AND HIGHER-DIMENSIONAL SPECTRAL CRITERIA  (leaves 732..846)


#### P12.C01 Lattice Gauge Theory As Discrete Exterior Calculus (U(1))  (leaves 732..740, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 732 | `b7a5d6b7` | `Rule` | `Link Variables And Plaquettes` | `a compact U(1) gauge field on a hypercubic lattice is a 1-cochain theta on the links (angles mod 2*pi), the field strength is the plaquette angle F = d theta (wrapped to (-pi, pi]), and the Wilson action S = beta*sum over plaquettes (1 - cos F) is the lattice analogue of the Maxwell action (1/2)*integral F**2 with beta = 1/e**2` |
| 733 | `82d83240` | `Rule` | `Gauge Transformations: theta` | `theta + d lambda (lambda a 0-cochain) leaves every plaquette angle invariant (checked: maximum difference 2.2e-15 on a 4**3 lattice with random links, after wrapping), the discrete statement d d = 0` |
| 734 | `2b9ca6dd` | `Rule` | `Bianchi Identity With Monopoles` | `for real-valued links d F = 0 exactly (sum of the six oriented plaquette angles of a cube vanishes); with plaquette angles wrapped to (-pi, pi] the sum around a cube is 2*pi*n_c with an integer n_c, n_c is at most 2 in absolute value because the sum has modulus below 6*pi (checked on a 4**3 torus with random links: n_c takes the values -1, 0, 1, 2, nonzero in 26 of 64 cubes) and the DeGrand-Toussaint monopole charge sum over all cubes of the torus is zero (checked: total 0)` |
| 735 | `a8296497` | `Rule` | `Flux Quantisation On A Torus` | `the sum of wrapped plaquette angles over a closed two-dimensional section of a periodic lattice is 2*pi times an integer (the first Chern number of the discrete U(1) bundle), computed 0 for a random configuration; non-zero values require non-smooth (large-plaquette) configurations` |
| 736 | `7d919c73` | `Rule` | `Wilson Loop And Stokes Theorem` | `the product of link phases around a closed loop equals the exponential of i times the sum of enclosed plaquette angles (non-abelian version needs path ordering), the discrete Stokes theorem exp(i * circulation of theta) = exp(i * flux of F) for U(1)` |
| 737 | `808e2c6a` | `Rule` | `Gauss Law And Charge Conservation` | `the Hamiltonian lattice formulation (Kogut-Susskind) has electric field E on links and the Gauss law constraint (div E)(x) = rho(x) at every site, preserved by the dynamics because div curl = 0 (the lattice analogue of the Yee charge conservation)` |
| 738 | `39b02ef8` | `Rule` | `Hodge Decomposition Of A Gauge Field` | `a link cochain splits into the pure gauge part d lambda, a coexact part (carrying the plaquette fluxes) and a harmonic part (the constant holonomies around the d non-contractible loops of the torus); the gauge-invariant content is the coexact part, seen through the plaquette angles, and the harmonic part, seen through the Polyakov loops` |
| 739 | `9560ee03` | `Rule` | `Gauge Fixing On The Lattice` | `Coulomb gauge delta theta = 0 (a Poisson problem) or temporal and axial gauge (theta = 0 on a maximal tree of links, the tree gauge of the graph chapter); the residual gauge freedom is the constant 0-cochain, trivial after gauge fixing` |
| 740 | `056c3ce4` | `Rule` | `Hypercubic Lattice Cochain Counts` | `the periodic d-dimensional lattice has C(d, k)*N**d k-cells, with beta_k = C(d, k) and total cochain dimension 2**d*N**d; the Dirac-Kaehler operator D = d + delta on all cochains has eigenvalues plus and minus sqrt(lambda(m)) with lambda(m) = (4/h**2)*sum_j sin(pi*m_j/N)**2 for the nonzero modes (a doubling of 2**d tastes per site)` |


#### P12.C02 Dirac-Kaehler And Staggered Fermions  (leaves 741..744, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 741 | `b75693e9` | `Rule` | `Dirac-Kaehler Operator` | `D = d + delta on the direct sum of all cochain spaces satisfies D**2 = Delta (Hodge Laplacian), so its spectrum is {+-sqrt(lambda)}; on the hypercubic lattice with the cubical complex the operator is the staggered (Kogut-Susskind) Dirac operator in the Kaehler-Dirac representation (Becher-Joos 1982), the cochain space having 2**d components per site which carry the spinor and taste indices` |
| 742 | `15899bcb` | `Rule` | `Staggered Fermion Doubling` | `the naive lattice Dirac operator has 2**d doublers (zeros of sin(theta_j) at theta_j = 0 and pi in every direction), reduced to 2**(d/2) tastes in the staggered form (4 tastes in d = 4), the same checkerboard kernel as the collocated central difference above; Wilson fermions remove the doublers by adding a second difference term that breaks chiral symmetry (Nielsen-Ninomiya theorem)` |
| 743 | `9885b423` | `Rule` | `Chirality Operator And Index` | `the grading operator (-1)**k on cochains anticommutes with D and the index sum_k (-1)**k dim ker L_k equals chi(K) on a closed complex (the discrete Atiyah-Singer, equivalently the Euler-Poincare formula), the staggered counterpart of chiral zero modes` |
| 744 | `283544c5` | `Rule` | `Dirac-Kaehler On A Simplicial Mesh` | `with DEC stars the operator D = d + delta (delta = star**(-1) d**T star) is self-adjoint in the star inner product and squares to the DEC Hodge Laplacian, giving a Dirac operator on arbitrary simplicial meshes without a spin structure (Kaehler-Dirac, Dirac-Kaehler fermions on a lattice, Kogut-Susskind); the index theorem and the doubling are inherited from the algebra` |


#### P12.C03 Local-To-Global Spectral Criteria And Higher Matrix-Tree Theorems  (leaves 745..751, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 745 | `47d071e5` | `Rule` | `Garland's Method (Local To Global)` | `for a connected pure 2-dimensional simplicial complex all of whose vertex links are connected graphs with second smallest normalised Laplacian eigenvalue greater than 1/2, the real cohomology H**1(K; R) vanishes (Garland 1973, Zuk 1996, Oppenheim 2018), a spectral criterion that reduces a global topological statement to local graph spectra` |
| 746 | `3222849c` | `Rule` | `Zuk Criterion` | `if the second eigenvalue of the normalised Laplacian of the link graph of every vertex exceeds 1/2 then the group acting properly cocompactly on such a complex has Kazhdan property (T) (Zuk, Ballmann-Swiatkowski), the origin of the 1/2 threshold` |
| 747 | `fd4e5e98` | `Rule` | `Kalai's Higher Matrix-Tree Theorem` | `for the complete (k)-skeleton on n vertices the weighted number of spanning k-trees, sum over T of abs(H_(k-1)(T; Z))**2, equals n**C(n-2, k) (Kalai 1983); k = 1 is Cayley's formula n**(n-2) (verified exactly for n = 3..7 above) and for k = 2, n = 4 the four spanning 2-trees (three of the four triangles each) give 4**C(2,2) = 4` |
| 748 | `4b48ca92` | `Rule` | `Higher Laplacian Determinant` | `the product of the nonzero eigenvalues of the up Laplacian of a complex relates to the weighted count of spanning trees of the complex times the torsion groups (Duval-Klivans-Martin), generalising the graph identity that the product of nonzero Laplacian eigenvalues equals n*tau(G)` |
| 749 | `593008f9` | `Rule` | `Eigenvalue Of The Complete Complex` | `the up Laplacian of the full k-skeleton of the n-simplex has the single nonzero eigenvalue n with multiplicity C(n - 1, k), so the spectrum is flat and the spectral gap of L_k^up is n; for n = 5, k = 1 the up part has the eigenvalue 5 six times (product 5**6), consistent with the computed spectrum 5**10 of L_1 of Delta^4 (6 up and 4 down eigenvalues)` |
| 750 | `abffd3a1` | `Rule` | `Coboundary Expansion (Linial-Meshulam, Gromov)` | `the Cheeger constant h_k of a complex is the minimum over non-exact cochains of the ratio of the size of the coboundary to the distance of the cochain from the exact cochains; a spectral lower bound is h_k >= lambda_min,+^up(L_k) up to normalisation, and the complete complex has the largest possible spectral gap n` |
| 751 | `1eab60e5` | `Rule` | `Random Complexes (Linial-Meshulam)` | `for the random 2-complex Y_2(n, p) the first Betti number vanishes with high probability iff p >= (2*log n + omega(1))/n, the exact threshold analogue of the connectivity threshold p = log(n)/n of random graphs (Linial-Meshulam 2006, Meshulam-Wallach 2009)` |


#### P12.C04 Operator Dictionary For Triangle And Tetrahedron Meshes  (leaves 752..762, 11 leaves)

| ord | key | kind | expression | Matrix size, sparsity and algebraic properties |
|---:|:---|:---|:---|:---|
| | | | **Triangle mesh (V vertices, E edges, F triangles)** | |
| 752 | `a6dac317` | `Row` | `d_0 (gradient)` | `E x V, two nonzeros per row (-1, +1), rank V - c` |
| 753 | `e6cf5776` | `Row` | `d_1 (curl)` | `F x E, three nonzeros per row (+-1), at most two per column, d_1 d_0 = 0` |
| 754 | `18f0d21b` | `Row` | `star_0, star_1, star_2` | `diagonal, sizes V, E, F, entries dual cell area, (cot alpha + cot beta)/2 (signed in general), 1/triangle area` |
| 755 | `518ba16b` | `Row` | `delta_1 = star_0**(-1) d_0**T star_1` | `V x E (divergence of edge flows)` |
| 756 | `bbebc777` | `Row` | `delta_2 = star_1**(-1) d_1**T star_2` | `E x F (rotated gradient of face scalars)` |
| 757 | `df04c946` | `Row` | `L_0 = delta_1 d_0` | `V x V, symmetric after star_0 scaling, nonzeros per row = valence + 1` |
| 758 | `b3c47e23` | `Row` | `L_1 = d_0 delta_1 + delta_2 d_1` | `E x E, harmonic kernel of dimension beta_1` |
| 759 | `fd9a004e` | `Row` | `L_2 = d_1 delta_2` | `F x F, nonzeros per row at most 4 (the triangle and its 3 neighbours)` |
| | | | **Tetrahedral mesh (V, E, F, T)** | |
| 760 | `b67dff65` | `Row` | `d_0, d_1, d_2` | `E x V (2 per row), F x E (3 per row), T x F (4 per row, at most 2 per column), d_1 d_0 = 0 and d_2 d_1 = 0` |
| 761 | `7afd94cc` | `Row` | `star_0 .. star_3` | `diagonal: Voronoi cell volume, dual face area/edge length, dual edge length/face area, 1/tetrahedron volume` |
| 762 | `11588fae` | `Row` | `Torus example (4 x 4 triangulated torus)` | `d_0: 48 x 16 (96 nonzeros), d_1: 32 x 48 (96 nonzeros), L_0 diagonal 6, L_1 diagonal 4, L_2 diagonal 3, Betti (1, 2, 1)` |


#### P12.C05 Conventions Cross-Walk Of Vector Calculus And Exterior Calculus  (leaves 763..776, 14 leaves)

| ord | key | kind | expression | Exterior calculus and discrete form |
|---:|:---|:---|:---|:---|
| | | | **Operators in 3D** | |
| 763 | `bf4672ed` | `Row` | `grad f` | `d f (1-cochain on edges), matrix d_0 = B**T` |
| 764 | `796f80ae` | `Row` | `curl A` | `star d A (2-cochain on faces, then vector proxy), matrix d_1` |
| 765 | `245340be` | `Row` | `div B` | `d B (3-cochain on cells) from a face flux 2-cochain, matrix d_2` |
| 766 | `6cde3619` | `Row` | `Laplacian (scalar)` | `delta d f = -star d star d f with a sign convention, matrix L_0 = star_0**(-1) d_0**T star_1 d_0` |
| 767 | `29600483` | `Row` | `vector Laplacian` | `(d delta + delta d) on 1-forms, grad div - curl curl` |
| | | | **Operators in 2D** | |
| 768 | `bf4672ed` | `Row` | `grad f` | `d f; rotated gradient J grad f = star d f` |
| 769 | `338cb2bc` | `Row` | `scalar curl w` | `star d w^flat, matrix star_2 d_1 on edge cochains` |
| 770 | `5953942d` | `Row` | `div w` | `delta w = star d star w^flat, matrix star_0**(-1) d_0**T star_1` |
| | | | **Integral theorems** | |
| 771 | `54b9fc30` | `Row` | `Fundamental theorem for gradients` | `<d f, edge> = f(head) - f(tail)` |
| 772 | `defb9140` | `Row` | `Stokes theorem` | `<d A, face> = sum of edge circulations = <A, boundary of face>` |
| 773 | `a8cbc8a9` | `Row` | `Divergence theorem` | `<d B, cell> = sum of face fluxes = <B, boundary of cell>` |
| | | | **Identities** | |
| 774 | `bd04c90a` | `Row` | `curl grad = 0` | `d d = 0 on 0-forms` |
| 775 | `91aa3e27` | `Row` | `div curl = 0` | `d d = 0 on 1-forms` |
| 776 | `be9ab441` | `Row` | `Helmholtz decomposition` | `Hodge decomposition: exact + coexact + harmonic` |


#### P12.C06 Simplex Geometry Formulas For Duals And Stars (All Checked On Random Triangles And Tetrahedra)  (leaves 777..787, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 777 | `3f6cde16` | `Rule` | `Circumradius And Area` | `for a triangle with sides a, b, c and area A, R = a*b*c/(4*A) and Heron's formula A = sqrt(s*(s - a)*(s - b)*(s - c)) with s = (a + b + c)/2; the inradius is r = A/s and Euler's inequality R >= 2*r holds with equality iff the triangle is equilateral (maximum deviation 2e-15 for Heron over 500 random triangles, no violation of R >= 2*r)` |
| 778 | `57616033` | `Rule` | `Circumcentre In Barycentric Coordinates` | `the circumcentre of a triangle has unnormalised barycentric coordinates (a**2*(b**2 + c**2 - a**2), b**2*(c**2 + a**2 - b**2), c**2*(a**2 + b**2 - c**2)) whose sum is 16*A**2 (checked: equidistance to the vertices to 1e-13); the circumcentre lies inside iff the triangle is acute (all three coordinates positive), on a side iff right-angled` |
| 779 | `19b78ec7` | `Rule` | `Orthocentre And Euler Distance` | `the orthocentre H = 3*G - 2*O (G centroid, O circumcentre) satisfies OH**2 = 9*R**2 - (a**2 + b**2 + c**2) (Euler line relation, checked to 1e-11) and the Euler line contains O, G, H with OG:GH = 1:2` |
| 780 | `c8fac35f` | `Rule` | `Voronoi Edge Fractions In A Triangle` | `the circumcentre projects onto the midpoint of each edge, and the signed distance from the midpoint of edge ij to the circumcentre along the inner normal is (1/2)*l_ij*cot theta_k (positive for acute angle theta_k opposite), the origin of the cot/2 weights and of the Voronoi area shares` |
| 781 | `57a85579` | `Rule` | `Tetrahedron Circumcentre` | `with edge vectors a, b, c from vertex x_0 the circumcentre is x_0 + (abs(a)**2 (b x c) + abs(b)**2 (c x a) + abs(c)**2 (a x b))/(2 a.(b x c)) (equidistance spread 1.4e-14 on 300 random tetrahedra); it lies inside iff the tetrahedron is well-centred` |
| 782 | `4e28e6b1` | `Rule` | `Well-Centred Tetrahedra` | `a tetrahedron has its circumcentre strictly inside iff all four circumcentric barycentric coordinates are positive; this does not imply that its faces are well-centred, so well-centredness of a mesh is defined for every simplex of every dimension (VanderZee-Hirani-Guoy-Ramos), and regular or near-regular tetrahedra satisfy it while a Delaunay tetrahedralisation need not` |
| 783 | `8cd4967f` | `Rule` | `Obtuse Triangle And Voronoi Area` | `for an obtuse triangle the circumcentre lies outside across the longest side and one dual vertex of the incident cells has negative signed area contribution, as in the Voronoi share table; the sum over a closed Delaunay cell remains the true Voronoi area` |
| 784 | `1a0ef682` | `Rule` | `Cayley-Menger Determinant` | `the volume V of a simplex of dimension n with squared edge lengths d_ij**2 satisfies (-1)**(n+1)*2**n*(n!)**2*V**2 = det of the (n + 2) x (n + 2) bordered matrix [[0, 1, ..., 1], [1, 0, d_ij**2...]]; for n = 2 it is Heron's formula, and for n = 3 it gives the tetrahedron volume from six edge lengths (used for intrinsic flips and Regge calculus)` |
| 785 | `2f28646a` | `Rule` | `Triangle Inequality And Intrinsic Triangulations` | `a Regge (intrinsic) triangulation is valid iff each triangle satisfies the strict triangle inequalities (positive area by Cayley-Menger) and after an intrinsic edge flip the new diagonal must also satisfy them in both new triangles; the flip is possible iff the quadrilateral unfolded in the plane is strictly convex` |
| 786 | `ae0f55b8` | `Rule` | `Angle Sum And Dihedral Formulas` | `the angles of a triangle satisfy A + B + C = pi, and the sum of dihedral angles of a tetrahedron lies between 2*pi and 3*pi; the solid angle at a vertex of a tetrahedron follows from the dihedral angles by Omega = phi_1 + phi_2 + phi_3 - pi, so the regular tetrahedron has vertex solid angle 3*arccos(1/3) - pi = 0.5513 sr` |
| 787 | `ac76e203` | `Rule` | `Law Of Cosines For Flips` | `for the interior edge ij shared by triangles (i, j, k) and (j, i, l) the unfolded quadrilateral has angle at i equal to the sum of the angles at i of the two triangles, so the new diagonal has length**2 = l_ik**2 + l_il**2 - 2*l_ik*l_il*cos(angle_i(ijk) + angle_i(jil)), valid (strictly convex quadrilateral) when this angle sum and the corresponding sum at j are both below pi` |


#### P12.C07 Discrete Maximum Principle, Positivity And Time Stepping  (leaves 788..794, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 788 | `ccc5108c` | `Rule` | `Discrete Maximum Principle (Mesh)` | `if all off-diagonal weights of C are nonpositive (nonnegative cotan weights), all vertex areas are positive and the mesh is connected, then C u <= 0 at every interior vertex (u subharmonic) implies that the maximum of u over all vertices is attained on the boundary, and the inverse of the Dirichlet matrix has nonnegative entries (M-matrix)` |
| 789 | `5e7c957a` | `Rule` | `Violation Of The Maximum Principle` | `a negative weight (an edge with alpha + beta > pi) destroys the M-matrix property and permits discrete harmonic functions with interior overshoot beyond the boundary data, so obtuse meshes should be repaired by intrinsic Delaunay flips before solving` |
| 790 | `0c935fd2` | `Rule` | `Explicit Euler Stability With Mass Matrix: the explicit scheme M u_(n+1) = (M - dt*C) u_n is stable iff dt <= 2/lambda_max(M**(-1) C); in 1D with spacing h lumped mass gives lambda_max = 4/h**2 and dt <= h**2/2, and consistent mass gives lambda_max = 12/h**2 (the limit of 6*(1 - cos theta)/(h**2*(2 + cos theta)) at theta` | `pi) and dt <= h**2/6` |
| 791 | `18942aa1` | `Rule` | `Positivity Of The Explicit Step` | `with lumped mass the explicit update has nonnegative coefficients iff dt <= min_i A_i/(sum_j w_ij) (the discrete maximum principle for the time step), the same as the stability limit in 1D (h**2/2) and generally more restrictive on irregular meshes` |
| 792 | `e2b19d49` | `Rule` | `Backward Euler With Consistent Mass` | `the matrix M + dt*C has nonpositive off-diagonals only if dt*w_ij >= (consistent mass off-diagonal entry), in 1D h/6 - dt/h <= 0 i.e. dt >= h**2/6 (Fujii, Thomee), so the discrete maximum principle for the implicit scheme with consistent mass requires a lower bound on the time step (the opposite of the explicit restriction), while lumped mass gives the maximum principle for every dt` |
| 793 | `0c9e019c` | `Rule` | `Crank-Nicolson Positivity` | `the maximum principle for Crank-Nicolson with lumped mass holds under dt <= 2*min_i A_i/(sum_j w_ij) (twice the explicit bound), not unconditionally, which is why monotone schemes use implicit Euler or special time integrators` |
| 794 | `e2421e0c` | `Rule` | `Spectral Radius Of The Mesh Laplacian: Gershgorin applied to M**(-1) C gives lambda_max <= 2*max_i (sum_j w_ij)/A_i; for the regular grid of right isosceles triangles sum_j w_ij = 4 and A_i = h**2 so the bound is 8/h**2 (which is attained as N` | `infinity, consistent with the image gradient norm**2 = 8) and explicit diffusion needs dt <= 2/lambda_max = h**2/4 in 2D` |


#### P12.C08 Relative Complexes, Boundary Conditions And Dirichlet-Neumann Harmonic Fields (Computed)  (leaves 795..803, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 795 | `f66ef2be` | `Rule` | `Relative Chain Complex` | `for a subcomplex A of K the relative chains C_k(K, A) = C_k(K)/C_k(A) with the induced boundary; its cochains are the cochains of K that vanish on A (Dirichlet conditions), and the relative Betti numbers beta_k(K, A) count Dirichlet harmonic fields; Neumann fields are counted by the absolute beta_k(K)` |
| 796 | `001a346c` | `Rule` | `Relative Betti Numbers Of Surfaces With Boundary` | `computed with exact ranks of the relative boundary matrices (boundary simplices removed) for the triangulated surfaces with boundary below, with A the boundary subcomplex` |
| 797 | `f512753a` | `Rule` | `Disc (Single Triangle Or 2 x 2 Grid)` | `absolute Betti (1, 0, 0), relative Betti (0, 0, 1) (Lefschetz duality beta_k(K, bd K) = beta_(2-k)(K) for an orientable 2-manifold with boundary)` |
| 798 | `9d7d6fdd` | `Rule` | `Annulus (3 x 1 And 4 x 2 Triangulations)` | `absolute Betti (1, 1, 0), relative Betti (0, 1, 1), so a Dirichlet harmonic 1-form (vanishing tangential part on the boundary) and a Dirichlet harmonic 2-form exist, while a Neumann harmonic 1-form is the circulation around the hole` |
| 799 | `71fe028d` | `Rule` | `Moebius Strip` | `absolute Betti (1, 1, 0) over Q and relative Betti (0, 0, 0) over Q (non-orientable, Lefschetz duality fails over Q without orientation), computed on the 5 x 1 triangulation` |
| 800 | `04c03d3e` | `Rule` | `Lefschetz Duality For Orientable Manifolds With Boundary` | `beta_k(K, bd K) = beta_(n-k)(K) for a compact orientable n-manifold with boundary, and beta_k(K) = beta_(n-k)(K, bd K); the Dirichlet harmonic k-forms are Hodge-star images of Neumann harmonic (n - k)-forms` |
| 801 | `0c29ffd9` | `Rule` | `Dirichlet And Neumann Hodge Laplacians` | `the Dirichlet Laplacian on k-cochains vanishing on the boundary is the principal submatrix of L_k on interior simplices (including the up part only through interior cofaces), positive definite when beta_k(K, bd K) = 0, and the Neumann Laplacian is L_k itself (natural boundary conditions)` |
| 802 | `8ab2787d` | `Rule` | `Poincare Inequality With Boundary Conditions` | `for cochains vanishing on the boundary with beta_k(K, bd K) = 0 the smallest eigenvalue lambda_min of the Dirichlet Hodge Laplacian is positive and norm(alpha)**2 <= (norm(d alpha)**2 + norm(delta alpha)**2)/lambda_min, so the Dirichlet problem for the Hodge Laplacian is uniquely solvable in exactly those degrees` |
| 803 | `14587f7d` | `Rule` | `Harmonic Fields With Boundary` | `the space of Dirichlet harmonic fields (closed, coclosed, vanishing on the boundary) has dimension beta_k(K, bd K) and the space of Neumann harmonic fields has dimension beta_k(K) (the values computed above), the algebraic content of the Hodge-Morrey-Friedrichs decomposition of the cochain space into exact, coexact and harmonic parts adapted to boundary conditions` |


#### P12.C09 Magnetic Laplacians, Local Coefficients And Twisted Cohomology  (leaves 804..811, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 804 | `71dbe886` | `Rule` | `U(1) Connection On A Graph` | `a unit complex phase U_e on each oriented edge with U_(-e) = conj(U_e) defines the magnetic (connection) Laplacian (L_U f)(v) = sum_(u ~ v) (f(v) - U_(vu)*f(u)), Hermitian positive semidefinite, with the field strength (holonomy) around each cycle the product of the phases` |
| 805 | `711a3a37` | `Rule` | `Gauge Invariance Of The Magnetic Laplacian` | `replacing U_(vu) by conj(g(v))*U_(vu)*g(u) for a unit-modulus function g conjugates L_U by diag(g) and leaves the spectrum unchanged; only the holonomies of cycles (the flux) matter` |
| 806 | `01cad44a` | `Rule` | `Magnetic Cycle Spectrum (Exact)` | `for the cycle C_n with total holonomy exp(i*phi) the spectrum of L_U is 2 - 2*cos((2*pi*k + phi)/n), k = 0..n-1 (verified against Hermitian eigenvalues for (n, phi) = (6, 0), (6, 1), (6, pi), (7, 2) to 1e-14), so the lowest eigenvalue is positive iff phi is not a multiple of 2*pi and equals 2 - 2*cos(phi/n) for phi in [-pi, pi] (0.0277 for n = 6, phi = 1; 0.2679 for n = 6, phi = pi)` |
| 807 | `4d805a76` | `Rule` | `Aharonov-Bohm Spectral Flow` | `as the flux phi increases from 0 to 2*pi the eigenvalues of the cycle flow continuously and the k-th eigenvalue becomes the (k+1)-th, a closed spectral flow of the whole spectrum (the discrete Aharonov-Bohm effect; the spectrum is 2*pi-periodic in phi)` |
| 808 | `1fbc7325` | `Rule` | `Twisted Cohomology Of The Circle` | `H**0(C_n; U) = C if the holonomy is trivial and 0 otherwise, H**1 has the same dimension, so the twisted Euler characteristic is still 0 while the Betti numbers jump to (0, 0) for nontrivial holonomy (the discrete twisted de Rham theorem for flat line bundles)` |
| 809 | `62c633ce` | `Rule` | `Zero Modes Of The Magnetic Laplacian` | `on a connected graph the kernel of L_U is nonzero iff the phases are gauge equivalent to all ones, i.e. all cycle holonomies are trivial (then it is one-dimensional); the lowest eigenvalue of L_U measures the frustration of the connection (Lieb-Loss 1993)` |
| 810 | `dc8323f4` | `Rule` | `Hodge Laplacian With Flat Coefficients` | `for a complex with a flat local system (a unitary representation of the fundamental group) the twisted cochain complex has Hodge Laplacians L_k^rho, positive semidefinite with kernel of dimension the twisted Betti number, and the Ray-Singer analytic torsion log T = (1/2)*sum_k (-1)**(k+1)*k*log det'(L_k^rho) equals the Reidemeister torsion (Cheeger 1979, Mueller 1978 for the smooth theorem)` |
| 811 | `886211e0` | `Rule` | `Lattice Magnetic Hamiltonian (Hofstadter)` | `the 2D square lattice Laplacian with U(1) phases of flux 2*pi*p/q per plaquette has a spectrum consisting of q bands (Hofstadter butterfly) in the continuum limit approximating Landau levels, a standard display of the magnetic Laplacian (Harper equation 2*cos(2*pi*(p/q)*m + k) psi_m + psi_(m+1) + psi_(m-1) = E psi_m)` |


#### P12.C10 Eigenvalue Bounds And Integrality For Hodge Laplacians Of Complexes  (leaves 812..818, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 812 | `1103ced7` | `Rule` | `Duval-Reiner Bound` | `for a simplicial complex on n vertices every eigenvalue of the up Laplacian partial_(k+1) partial_(k+1)**T is at most n (verified on 30 random 2-complexes on 7 vertices for the triangle up Laplacian and for the graph Laplacian of the edge sets), with the complete skeleton attaining n` |
| 813 | `aaa31c8d` | `Rule` | `Shifted Complexes Have Integer Spectrum` | `for a shifted simplicial complex (closed under replacing a vertex by a smaller one) the Laplacian spectrum consists of integers (Duval-Reiner 2002), e.g. the cone over K4 with triangles (0,a,b) has up Laplacian spectrum 0**4, 1**3, 5**3 and adding the triangle (1,2,3) (a shifted complex) gives 0**4, 1**2, 4, 5**3 (computed)` |
| 814 | `2658692b` | `Rule` | `Spectral Gap Of The Full Skeleton` | `the up Laplacian of the full k-skeleton on n vertices has the single nonzero eigenvalue n, so its spectral gap is n, the largest possible by the Duval-Reiner bound` |
| 815 | `62cc7ea0` | `Rule` | `Eigenvalue Interlacing Under Simplex Deletion` | `deleting a (k+1)-simplex subtracts the rank-one positive semidefinite term b*b**T (b the corresponding column of the boundary matrix) from the up Laplacian, so the eigenvalues interlace (lambda_i' <= lambda_i <= lambda_(i+1)') and the trace drops by exactly k + 2` |
| 816 | `90186b14` | `Rule` | `Trace Of The Up Laplacian` | `trace(partial_(k+1) partial_(k+1)**T) = (k + 2)*f_(k+1) (each (k+1)-simplex has k + 2 faces), so for the complete 2-skeleton on n vertices trace = 3*C(n,3) = n*C(n - 1, 2) (equal to the single eigenvalue n times its multiplicity C(n - 1, 2))` |
| 817 | `15209a1d` | `Rule` | `Graph Laplacian Nodal Domains` | `eigenvectors of the path P_n have exactly k sign changes (k + 1 nodal domains) for the k-th eigenvalue (Sturm oscillation, computed for n = 7), and for general connected graphs the k-th eigenvector (eigenvalue lambda_k of multiplicity r) has at most k + r - 1 strong nodal domains and k weak ones (discrete Courant nodal domain theorem, Davies-Gladwell-Leydold-Stadler 2001)` |
| 818 | `a3656508` | `Rule` | `Fiedler Nodal Theorem` | `for an eigenvector f of the second Laplacian eigenvalue of a connected graph the subgraph induced by the vertices with f >= 0 is connected (Fiedler 1975), the justification of spectral bisection by the sign of the Fiedler vector` |


#### P12.C11 Flow Decomposition And Circulation Theory  (leaves 819..823, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 819 | `08c779b8` | `Rule` | `Flow Decomposition Theorem` | `every circulation (flow with zero divergence at all vertices) with nonnegative entries on a directed graph is a nonnegative combination of at most m - n + c directed cycle flows (at most m in general decompositions including paths), and every s-t flow decomposes into at most m path and cycle flows (Ford-Fulkerson, Gallai)` |
| 820 | `7778426d` | `Rule` | `Cycle Space And Potentials` | `the real cycle space ker B has dimension m - n + c and the cut space of potential differences im B**T has dimension n - c, which add to m by rank-nullity and are mutually orthogonal complements in R**E` |
| 821 | `7af0683f` | `Rule` | `Eulerian Circuits And The Balance Condition` | `a connected directed graph with in-degree equal to out-degree at every vertex has an Eulerian circuit (the unit flow on all arcs is a circulation, divergence zero), and the number of Eulerian circuits equals t_w(G) * product of (deg(v) - 1)! (BEST theorem, with t_w the number of arborescences from the Laplacian cofactor)` |
| 822 | `c0e11ed2` | `Rule` | `Arborescences And The Directed Matrix-Tree Theorem` | `the number of spanning arborescences rooted at r equals the cofactor of the out-degree Laplacian L_out = D_out - A with row and column r deleted (Tutte 1948), generalising the Kirchhoff theorem to directed graphs` |
| 823 | `9a206c9e` | `Rule` | `Network Simplex And Flows As Hodge Problems` | `a minimum cost flow problem min c.f s.t. B f = b is a linear program over the cycle-space coset f_0 + ker B, and basic feasible solutions correspond to spanning trees (the spanning tree basis structure of the incidence matrix, total unimodularity)` |


#### P12.C12 Verified Spectral Pairing Examples (Nonzero Spectrum Of L_1 Equals Nonzero L_0 Plus Nonzero L_2 Without Harmonic Edge Flows)  (leaves 824..830, 7 leaves)

| ord | key | kind | expression | Spectral pairing check (all spectra computed with Jacobi eigenvalues; value**multiplicity) |
|---:|:---|:---|:---|:---|
| | | | **Spheres (beta_1 = 0)** | |
| 824 | `cc98cdc4` | `Row` | `Octahedron` | `L_0 nonzero: 4**3, 6**2; L_2 nonzero: 2**3, 4**3, 6; union: 2**3, 4**6, 6**3 equals the computed L_1 spectrum exactly` |
| 825 | `e5395a32` | `Row` | `Icosahedron` | `L_0 nonzero: 2.76393**3, 6**5, 7.23607**3; L_2 nonzero: 0.76393**3, 2**5, 3**4, 5**4, 5.23607**3; union equals the 30 eigenvalues of L_1 (0.76393**3, 2**5, 2.76393**3, 3**4, 5**4, 5.23607**3, 6**5, 7.23607**3)` |
| 826 | `37526729` | `Row` | `Tetrahedron boundary` | `L_0 nonzero: 4**3; L_2 nonzero: 4**3; L_1 = 4**6 (the union)` |
| | | | **Surfaces with other topology** | |
| 827 | `bf3f3caf` | `Row` | `Real projective plane over Q` | `L_0 nonzero: 6**5; L_2: 0.76393**3, 3**4, 5.23607**3; union equals L_1 = 0.76393**3, 3**4, 5.23607**3, 6**5 (beta = (1, 0, 0), no zero eigenvalue in L_1 or L_2)` |
| 828 | `06cf8286` | `Row` | `Torus 3 x 3` | `L_0 nonzero: 6**6, 9**2; L_2 nonzero: 1.26795**6, 3**4, 4.73205**6, 6; L_1 nonzero: 1.26795**6, 3**4, 4.73205**6, 6**7, 9**2 (the union), with the 2-dimensional harmonic kernel of L_1 in addition` |
| 829 | `bcef955e` | `Row` | `Torus 4 x 4` | `L_0 nonzero: 4**6, 8**9; L_2 nonzero: 0.76393**6, 2**9, 4**9, 5.23607**6, 6; L_1 nonzero: the union with the 2-dimensional zero eigenspace` |
| | | | **Symmetry remark** | |
| 830 | `9f3ee459` | `Row` | `Icosahedron multiplicities` | `the multiplicities 1, 3, 4, 5 occurring in the spectra above are the dimensions of the irreducible representations of the rotation group A_5 of the icosahedron (1, 3, 3', 4, 5)` |


#### P12.C13 Refinement And Counting Rules For Meshes  (leaves 831..837, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 831 | `f28d69d5` | `Rule` | `Red Refinement Of A Triangle Mesh (Uniform 1-To-4): V' = V + E, E' = 2*E + 3*F, F' = 4*F preserve chi = V - E + F (checked on the icosahedron: 12, 30, 20` | `42, 120, 80 -> 162, 480, 320 -> 642, 1920, 1280, all chi = 2), and the new vertices have valence 6 so the 12 original valence-5 vertices remain the only extraordinary vertices` |
| 832 | `b2da2beb` | `Rule` | `Icosphere Counts` | `after L uniform refinements of the icosahedron V = 10*4**L + 2, E = 30*4**L, F = 20*4**L (L = 0..3 gives 12, 42, 162, 642 vertices), the edge length drops by about a factor 2 per level and the area deficit 4*pi - area of the inscribed polyhedron by about a factor 4 (areas 9.5745, 11.6659, 12.3298, 12.5065 for L = 0..3 against 4*pi = 12.5664, deficit ratios 3.3, 3.8, 3.9)` |
| 833 | `73de9d13` | `Rule` | `Red Refinement Of A Tetrahedral Mesh (Bey): V' = V + E, E' = 2*E + 3*F + T, F' = 4*F + 8*T, T' = 8*T, with Euler characteristic V - E + F - T preserved (single tetrahedron: (4, 6, 4, 1)` | `(10, 25, 24, 8) -> (35, 130, 160, 64), chi = 1 each); the 8 children are not all similar to the parent but repeated refinement produces at most three similarity classes of tetrahedra (Bey 1995, Freudenthal)` |
| 834 | `43375b04` | `Rule` | `Degrees Of Freedom Growth` | `each uniform refinement multiplies the number of unknowns of any fixed Whitney or FEEC space by about 4 in 2D and 8 in 3D asymptotically (the leading terms of the V', E', F', T' counts); sparse direct factorisation with nested dissection costs O(N**(3/2)) flops in 2D and O(N**2) in 3D (fill-in O(N log N) and O(N**(4/3))), while multigrid stays O(N)` |
| 835 | `44ddd85b` | `Rule` | `Newest Vertex Bisection` | `adaptive refinement by bisecting the longest or newest-vertex edge of triangles keeps the minimum angle above a fixed bound (Mitchell, Stevenson, Kossaczky) with shape regularity constants independent of the refinement depth, and each bisection splits a triangle into two similar-class children` |
| 836 | `18995444` | `Rule` | `Barycentric Division Of A Triangle (1-To-6): with new vertices at edge midpoints and face centres V' = V + E + F, E' = 6*E (= 9*F on a closed surface) and F' = 6*F (the 3 x 3 torus: 27 edges` | `162, 18 triangles -> 108), producing vertices of valence 4 at the old edge midpoints and 6 at the centres` |
| 837 | `d21bfecf` | `Rule` | `Quad-To-Four Refinement And Cubical Meshes` | `a grid cell split into 4 (2D) or 8 (3D) children gives N**d scaling with the same Cartesian complex structure, so the incidence matrices of the refined complex are the Kronecker structure of the coarse ones with refined 1D complexes` |


#### P12.C14 Total Variation And Level Sets On Meshes  (leaves 838..842, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 838 | `5b164109` | `Rule` | `Total Variation Of A P1 Function` | `TV(u) = sum over triangles T of Area(T)*norm(grad u_T) (the integral of the gradient magnitude of the piecewise linear interpolant), convex in the vertex values and piecewise linear in the gradient norm, computed as an exact sum over triangles` |
| 839 | `afa40c5c` | `Rule` | `Co-Area Formula On A Mesh` | `TV(u) = integral over t of the length of the level curve {u = t} dt for a P1 function (the smooth co-area formula for piecewise linear functions), verified on a random Delaunay mesh with 24 vertices: TV = 2.976906 and the numerical integral of the level set lengths over 4000 levels equals 2.976906` |
| 840 | `b4a81d47` | `Rule` | `Graph Versus Mesh Total Variation` | `the graph TV sum_e w_e*abs(u_i - u_j) with cotan weights approximates the anisotropic TV (a norm of the gradient in a mesh-dependent metric), whereas the mesh TV sum_T A_T*norm(grad u_T) is the isotropic one (Euclidean norm of the gradient vector in each triangle)` |
| 841 | `133bb572` | `Rule` | `Isotropic TV Minimisation On Meshes` | `the ROF problem min over u of TV(u) + (lambda/2)*sum A_i*(u_i - f_i)**2 is solved by primal-dual iteration with one dual vector per triangle (the P0 gradient field) and step sizes tau*sigma*norm(G)**2 < 1, where the operator norm of the face gradient operator G depends on the mesh shape` |
| 842 | `37e6d0a7` | `Rule` | `Perimeter And Cheeger Cuts On Meshes` | `the minimiser of TV(u) subject to a volume constraint is the characteristic function of a minimal perimeter set (Cheeger set); the discrete perimeter of a vertex set is the weighted length of its cut edges and shows grid-type metrication bias unless the mesh is isotropic` |


#### P12.C15 Nonuniform Rectangular Grids In Exterior Calculus  (leaves 843..846, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 843 | `521d5329` | `Rule` | `DEC Stars On A Tensor Grid` | `for a rectilinear grid with cell widths dx_i, dy_j the circumcentric duals are the staggered grid cells and star_0 = (dual width)*(dual height), star_1 (x-edge) = dual height/dx, star_1 (y-edge) = dual width/dy, star_2 = 1/(dx*dy); the DEC Laplacian is the standard finite volume 5-point stencil (the flux difference divided by the dual cell area), second order on smoothly stretched grids` |
| 844 | `890f42d3` | `Rule` | `Stretching Ratio And Accuracy` | `the 5-point stencil on a rectilinear grid has local truncation error O(h) at a stretching ratio jump and O(h**2) when the ratio is 1 + O(h) (smooth stretching), as in the central difference of a non-uniform grid; the maximum principle always holds (all weights positive)` |
| 845 | `9bd8a6b7` | `Rule` | `Dual Edge Lengths In Staggered Rectilinear Grids` | `the dual edge connecting two adjacent cell centres has length (dx_i + dx_(i+1))/2, so the discrete gradient between cell centres is (u_(i+1) - u_i)/((dx_i + dx_(i+1))/2), a first-order approximation of the derivative at the face when dx_i differs from dx_(i+1) (error proportional to the width difference)` |
| 846 | `2a9a61b7` | `Rule` | `Supraconvergence` | `finite difference schemes of conservative form on smoothly non-uniform grids with only first order local truncation error can still converge at second order because the error is a discrete derivative of a smooth function (Kreiss et al. 1986), which is why DEC and finite volume Laplacians on smoothly graded meshes are second order globally` |


### Part P13 — RANDOM TREES, REFERENCE SPECTRA, LATTICE OPERATORS, GEOMETRY PROCESSING AND POLYGONAL MESHES  (leaves 847..905)


#### P13.C01 Random Spanning Trees, Gaussian Free Field And Determinantal Structure  (leaves 847..854, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 847 | `f63440cd` | `Rule` | `Kirchhoff Edge Probabilities` | `in a uniform random spanning tree of a connected unit-weight graph the probability that edge e belongs to the tree equals its effective resistance R_eff(e) (weighted case w_e*R_eff(e)); verified by exact counting of spanning trees with and without the edge: K4: 1/2, C6: 5/6, Q3: 7/12, Petersen: 3/5, and their sum over the edges equals n - 1 (Foster's theorem)` |
| 848 | `75b4ff07` | `Rule` | `Transfer Current Theorem (Burton-Pemantle)` | `the indicator variables of the edges of a uniform spanning tree form a determinantal point process with kernel the transfer current matrix Y = B**T L**+ B (entry Y(e, f) the current through f when a unit current is sent along e), so P(e_1, ..., e_k in T) = det(Y(e_i, e_j)) and the diagonal Y(e, e) = R_eff(e) recovers the Kirchhoff probabilities` |
| 849 | `be946078` | `Rule` | `Wilson's Algorithm` | `sample a uniform spanning tree by running loop-erased random walks from vertices not yet in the tree until they hit the tree (root chosen arbitrarily), exact for every connected graph, with expected number of steps equal to the mean commute time between the root and a stationary-distributed vertex (Wilson 1996), far faster than the Aldous-Broder cover-time algorithm` |
| 850 | `7b04f890` | `Rule` | `Spanning Forests And Boundary Conditions` | `the determinant of the Dirichlet Laplacian det(L_II) counts the spanning forests of the graph rooted at the boundary set B (each tree containing exactly one boundary vertex), the matrix-tree theorem with boundary, and det L_II/ det of a smaller minor gives the ratios used in the Gaussian free field and loop-erased walk statistics` |
| 851 | `2f4927f4` | `Rule` | `Gaussian Free Field On A Graph` | `the field with density proportional to exp(-(1/2) phi**T L phi) and phi = 0 on the boundary set B has covariance the Green function L_II**(-1) (Dirichlet), variance at v equal to the effective resistance from v to B, and for the infinite lattices Z**d with d >= 3 has bounded variance while in d = 2 the variance grows like (1/(2*pi))*log of the distance (logarithmically correlated field)` |
| 852 | `806b620f` | `Rule` | `Uniform Spanning Forests On Lattices` | `the free and wired uniform spanning forests of Z**d coincide and are a single tree almost surely for d <= 4, and have infinitely many components for d >= 5 (Pemantle 1991), the discrete counterpart of the recurrence of Brownian motion up to dimension 4 for loop-erased walk; on Z**2 every edge belongs to the tree with probability 1/2 (by symmetry and Foster's identity average degree 4)` |
| 853 | `33cf35a9` | `Rule` | `Marginals From Resistances On Lattices` | `on Z**2 the effective resistance across an edge is 1/2 and between diagonal neighbours 2/pi (classical results), so the transfer current kernel at lattice spacing one is Y(e, e) = 1/2, giving determinantal formulas for local patterns of uniform spanning trees (Kenyon-Wilson)` |
| 854 | `6892022a` | `Rule` | `Matrix-Tree Theorem With Edge Weights: the weighted number of spanning trees is the sum over trees of the product of edge weights, equal to any cofactor of the weighted Laplacian; the probability of a given tree under the weighted measure is the product of weights over the tree divided by this cofactor, the Boltzmann measure of the Potts model at q` | `0 (Fortuin-Kasteleyn)` |


#### P13.C02 Continuous Reference Spectra For Convergence Checks  (leaves 855..862, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 855 | `ae5e9782` | `Rule` | `Reference Spectra Table` | `the circle S**1 of length 2*pi has eigenvalues k**2 with multiplicity 2 (k >= 1) and 0 once on functions, the same values on 1-forms plus the one-dimensional harmonic space; the unit sphere S**2 has l*(l + 1) with multiplicity 2*l + 1 (l >= 0) on functions and 2-forms (one harmonic 2-form) and l*(l + 1) with multiplicity 2*(2*l + 1) (l >= 1) on 1-forms, with no harmonic 1-forms; the flat torus of side 2*pi has m_1**2 + m_2**2 on functions and 2-forms and the same values with doubled multiplicity on 1-forms plus two harmonic 1-forms` |
| 856 | `9266f04b` | `Rule` | `Sphere Laplace Spectrum In Higher Dimension` | `the unit sphere S**3 has eigenvalues l*(l + 2) with multiplicity (l + 1)**2, and the unit S**d has l*(l + d - 1) with multiplicity (2*l + d - 1)*(l + d - 2)!/(l!*(d - 1)!) (Betti numbers of the 3-sphere 1, 0, 0, 1)` |
| 857 | `ce9a2c2f` | `Rule` | `Weyl Law For Surfaces` | `the counting function of Laplace eigenvalues of a closed surface of area A satisfies N(lambda) = (A/(4*pi))*lambda + O(sqrt(lambda)), consistent with the sphere (area 4*pi, N = (L + 1)**2 for lambda about L**2)` |
| 858 | `2c5cedfc` | `Rule` | `Mesh Weyl Check On The Level-2 Icosphere: the first 25 computed eigenvalues of the 162-vertex cotan Laplacian have multiplicities 1, 3, 5, 3 + 4, 5 + 4 (the l = 0, 1, 2, 3, 4 shells 1, 3, 5, 7, 9 of sum 25 = (4 + 1)**2), each shell split only by the icosahedral symmetry (7` | `3 + 4, 9 -> 5 + 4), so the discrete spectrum reproduces the shell structure of the sphere up to this symmetry breaking` |
| 859 | `fb9896fc` | `Rule` | `Eigenvalue Underestimation By Coarse Meshes` | `the discrete eigenvalues of the inscribed icosphere lie below the sphere eigenvalues at low levels (4.34 versus 6 for l = 2 at level 0, 5.49 at level 1, 5.87 at level 2), consistent with the smaller area and edge-length effects of the inscribed polyhedron, converging at second order as computed above` |
| 860 | `b8328e29` | `Rule` | `Real Projective Plane Spectrum` | `functions on RP**2 are the even-degree spherical harmonics, eigenvalues l*(l + 1) with multiplicity 2*l + 1 for l = 0, 2, 4, ... (0, 6**5, 20**9, 42**13), and there are no harmonic 1-forms over R (Betti numbers 1, 0, 0), matching the zero eigenvalue structure of L_1 over Q for the 6-vertex triangulation` |
| 861 | `c98e0d32` | `Rule` | `Heat Trace Asymptotics` | `for a closed surface the heat trace has the expansion sum_k exp(-t*lambda_k) = A/(4*pi*t) + chi/6 + O(t) (Minakshisundaram-Pleijel, the constant term from the Gauss-Bonnet theorem), the combinatorial counterpart being the identity sum_k (-1)**k tr exp(-t*L_k) = chi` |
| 862 | `3487ebc7` | `Rule` | `Discrete Weyl Law For Graphs On Lattices` | `the eigenvalue counting function of the Laplacian of the N x N periodic square grid converges (after scaling by h**(-2)) to the counting function of the continuous torus, with error governed by the modified wavenumber (4/h**2)*sin(theta/2)**2 = k**2*(1 - theta**2/12 + ...) (relative error -theta**2/12 at wavenumber k)` |


#### P13.C03 Regular Triangular And Honeycomb Lattice Operators  (leaves 863..867, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 863 | `d3368ba6` | `Rule` | `Equilateral Triangular Lattice Laplacian` | `with lattice vectors e_1 = h*(1, 0), e_2 = h*(1/2, sqrt(3)/2) and plane wave exp(i*k.x) the cotan (and DEC) Laplacian has symbol (2/(3*h**2))*(6 - 2*cos(a) - 2*cos(b) - 2*cos(b - a)) with a = k.e_1, b = k.e_2, equal to abs(k)**2 + O(h**2*abs(k)**4) (isotropic at leading order, checked at three random small wavevectors to relative error 2e-4), since every weight is 1/sqrt(3) and the vertex area is (sqrt(3)/2)*h**2` |
| 864 | `54338cbe` | `Rule` | `Honeycomb Lattice Spectrum` | `the adjacency operator of the honeycomb graph has eigenvalues plus and minus abs(1 + exp(i*a) + exp(i*b)) and the Laplacian L = 3*I - A has eigenvalues 3 -+ abs(1 + exp(i*a) + exp(i*b)) in [0, 6], with Dirac points at (a, b) = (2*pi/3, -2*pi/3) where the two bands touch at the value 3 with a linear (conical) dispersion; the honeycomb graph is bipartite so the top eigenvalue is 6` |
| 865 | `e419c872` | `Rule` | `Triangle Lattice Versus Square Lattice Anisotropy` | `the 5-point stencil has symbol error (h**2/12)*(k_x**4 + k_y**4) that depends on the direction, while for the triangular lattice the h**2 error term is exactly isotropic (the sum of fourth powers of the projections on three directions at 60 degrees is (9/8)*abs(k)**4 times a constant, checked at three random wavevectors), the first anisotropy appearing at order h**4 with cos(6*phi) dependence` |
| 866 | `d2563eb3` | `Rule` | `Combinatorial And Geometric Laplacians Coincide On Regular Lattices` | `for lattices with all triangles congruent the cotan Laplacian is a constant multiple of the combinatorial graph Laplacian L = D - A with the multiplier 1/(sqrt(3)*A_i) for equilateral triangles (valence 6) and 1/h**2 for right isosceles triangles with weights 1 on grid edges and 0 on diagonals, so geometric corrections are absent exactly on these lattices` |
| 867 | `6a812b3e` | `Rule` | `Quadrilateral Meshes And The Q1 Laplacian` | `on the uniform square grid the bilinear stiffness stencil (8/3 at the centre, -1/3 at the 8 neighbours) has symbol s_1 + s_2 - s_1*s_2/3 and the consistent mass stencil has symbol (1 - s_1/6)*(1 - s_2/6) with s_j = 4*sin(theta_j/2)**2 (verified at random angles), so the generalised eigenvalue is abs(k)**2 + (h**2/12)*(k_x**4 + k_y**4) + O(h**4), an overestimate with the same anisotropic error pattern as the 5-point stencil but with the opposite sign` |


#### P13.C04 Geometry Processing Applications Of The Cotangent Laplacian  (leaves 868..875, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 868 | `fe730105` | `Rule` | `Laplacian Mesh Editing` | `differential coordinates delta_i = (M**(-1) C x)_i (Lipman et al. 2004, Sorkine et al. 2004) are preserved under editing by minimising sum_i norm(L x'_i - T_i delta_i)**2 plus soft handle constraints, a sparse least squares problem with the cotan Laplacian whose solution is obtained from one prefactored normal-equation matrix per mesh` |
| 869 | `8019ea17` | `Rule` | `As-Rigid-As-Possible Deformation (Sorkine-Alexa 2007)` | `minimise sum_i sum_(j ~ i) w_ij*norm((p'_i - p'_j) - R_i*(p_i - p_j))**2 over positions p' and rotations R_i by alternating the local step (R_i from the SVD of the covariance sum_j w_ij*(p_i - p_j)*(p'_i - p'_j)**T) and the global step (a Laplace system with the cotan matrix), the energy decreasing monotonically at every half-step` |
| 870 | `293e2c14` | `Rule` | `Biharmonic Weights (Jacobson et al. 2011)` | `the minimiser of the discrete bilaplacian energy sum x**T C M**(-1) C x subject to interpolation constraints gives smooth, shape-aware skinning weights; the original method adds nonnegativity and partition-of-unity constraints (a quadratic program) with the matrix C M**(-1) C` |
| 871 | `9dcafe45` | `Rule` | `Boundary First Flattening` | `conformal flattening with free boundary uses the Dirichlet-to-Neumann map of the cotan Laplacian (Schur complement onto the boundary) and the relation between the boundary curvature and the boundary scale factor, so either target boundary curvature or target boundary lengths can be prescribed with one Poisson solve and one dense boundary matrix operation (Sawhney-Crane 2017)` |
| 872 | `9906f363` | `Rule` | `Functional Maps` | `a map between two shapes is represented by a small matrix C acting on the first k eigenfunctions of their cotan Laplacians, and an isometry commutes with the Laplacian so C is diagonal (up to sign for simple eigenvalues) (Ovsjanikov et al. 2012); the discrete Laplacian eigenvalues are only approximately isometry invariant, which limits correspondences at higher frequencies` |
| 873 | `fd82a36b` | `Rule` | `Spectral Mesh Compression And Filtering` | `projecting the coordinate functions onto the first k eigenvectors of C phi = lambda M phi (manifold harmonics) is a low-pass filter whose approximation error decays with the smoothness of the shape (Karni-Gotsman 2000); the cost is the eigendecomposition of an n x n sparse matrix, replaced by Chebyshev filtering when k is large` |
| 874 | `22deb0ba` | `Rule` | `Dirichlet Energy Minimisation And Harmonic Interpolation` | `minimising x**T C x with boundary constraints gives the discrete harmonic extension (Pinkall-Polthier), whereas minimising x**T C M**(-1) C x gives a smoother (C**1-like) interpolation at the price of a larger stencil, the two cases being the harmonic and biharmonic interpolation used in mesh fairing` |
| 875 | `5ad124d2` | `Rule` | `Mean Curvature Flow Time Step` | `the backward Euler mean curvature flow (M - dt*C) x_(n+1) = M x_n with the matrices recomputed each step is unconditionally stable for the linearised problem but can develop singularities (neck pinching) for non-convex shapes, where remeshing with intrinsic Delaunay flips and conformal energies is needed` |


#### P13.C05 Operators On Polygonal And Polyhedral Meshes  (leaves 876..881, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 876 | `4dc01528` | `Rule` | `Virtual Element Stiffness Matrix` | `the lowest-order virtual element method on a polygon E has local stiffness K_E = (Pi_nabla)**T G (Pi_nabla) + s(I - Pi)**T (I - Pi) with Pi the projection on linear polynomials, the first term consistent for linear functions and the second a stabilisation scaled like the diagonal of the first; for triangles it reduces to the P1 cotan stiffness matrix (Beirao da Veiga-Brezzi-Cangiani-Manzini-Marini-Russo 2013), with optimal order O(h) in H**1 and O(h**2) in L2 under shape regularity assumptions on the polygons` |
| 877 | `b3989907` | `Rule` | `Polygon Laplacian With Virtual Vertex` | `Alexa-Wardetzky (2011) add a virtual vertex per polygon with weights chosen to minimise the Dirichlet energy of the polygon, yielding a symmetric, local, positive semidefinite operator with linear precision on arbitrary polygon meshes; the choice of virtual vertex weights (minimal area or minimal energy) controls the trade-off between smoothness and sparsity` |
| 878 | `25c29eeb` | `Rule` | `Voronoi Meshes And Diagonal Stars` | `on a polygonal mesh that is the Voronoi dual of a Delaunay triangulation (the primal being the dual of the polygons) the DEC star_1 is the ratio of lengths of the polygon edge and the segment joining adjacent seed points, so the DEC Laplacian equals the two-point flux finite volume scheme and has positive weights; polygon edges are the dual edges and the seeds are the primal vertices` |
| 879 | `e510b2ea` | `Rule` | `Polyhedral Cells And Facial Stars` | `for a polyhedral mesh with polygonal faces the DEC operators use dual cells built from face and cell centroids when circumcentres are unavailable, giving a non-orthogonal primal-dual pair, a non-diagonal Hodge star and reduced consistency of the Laplacian; the mimetic finite difference method with its stability parameter is the consistent alternative` |
| 880 | `713f68ce` | `Rule` | `Discrete Differential Operators On Polygonal Meshes (de Goes-Butts-Desbrun 2020)` | `the DEC discretisation on polygonal meshes with a choice of dual (circumcentric or incenter-based) and a Hodge star that is a symmetric positive definite 2-point block matrix gives a Laplacian with linear precision and positive weights under a mild geometric condition, extending the cotan formula to all planar polygons` |
| 881 | `2aab33d0` | `Rule` | `Harmonic And Mean Value Coordinates On Polygons` | `the barycentric coordinates of a polygon give shape functions phi_i(x) with sum phi_i = 1, linear reproduction sum phi_i x_i = x, positivity (Wachspress on convex polygons, mean value on star-shaped ones) or harmonicity; a polygonal finite element built from them has stiffness matrix of an interpolated discrete Laplacian, convergent at optimal order for convex polygons with bounded aspect ratio` |


#### P13.C06 Cotangent Laplacian Spectra Of Platonic Triangulations (Computed, Unit Circumsphere)  (leaves 882..886, 5 leaves)

| ord | key | kind | expression | Spectrum of the generalised problem C phi = lambda M phi with mixed area mass |
|---:|:---|:---|:---|:---|
| | | | **Vertex-transitive triangulations with equilateral faces** | |
| 882 | `32b26b33` | `Row` | `Tetrahedron (edge sqrt(8/3), 4 vertices)` | `0, 2**3 (graph Laplacian 0, 4**3 times the factor 1/2)` |
| 883 | `b271aaec` | `Row` | `Octahedron (edge sqrt(2), 6 vertices)` | `0, 2**3, 3**2 (graph Laplacian 0, 4**3, 6**2 times the factor 1/2)` |
| 884 | `c2e70242` | `Row` | `Icosahedron (edge 1.0515, 12 vertices)` | `0, 2**3, 4.3416**5, 5.2361**3 (graph Laplacian 0, 2.7639**3, 6**5, 7.2361**3 times the factor 0.7236)` |
| | | | **General rule** | |
| 885 | `f595f5c7` | `Row` | `Equilateral vertex-transitive mesh` | `every weight is 1/sqrt(3) and every vertex area is the same A_v, so the eigenvalues are (1/(sqrt(3)*A_v)) times the graph Laplacian eigenvalues: the factor is 1/2 for the tetrahedron and octahedron (A_v = 2*sqrt(3)/3) and 0.7236 for the icosahedron (A_v = 0.7977)` |
| 886 | `8e1e6467` | `Row` | `First nonzero eigenvalue` | `exactly 2 with multiplicity 3 for all three (the coordinate functions x, y, z are eigenfunctions by symmetry, matching the sphere eigenvalue l*(l + 1) = 2 at l = 1)` |


#### P13.C07 Cubical Torus Spectra From The Closed Form (Exact Multiplicities Of Lambda(m) = 4*sum sin(pi*m_j/N)**2)  (leaves 887..891, 5 leaves)

| ord | key | kind | expression | Cell counts and L_0 spectrum as value**multiplicity (L_k repeats the same list C(d,k) times) |
|---:|:---|:---|:---|:---|
| | | | **Two-dimensional tori** | |
| 887 | `ba3c0b00` | `Row` | `N = 5, d = 2` | `cells (25, 50, 25), L_0: 0, 1.38197**4, 2.76393**4, 3.61803**4, 5**8, 7.23607**4 (6 distinct values)` |
| 888 | `726c09d1` | `Row` | `N = 6, d = 2` | `cells (36, 72, 36), L_0: 0, 1**4, 2**4, 3**4, 4**10, 5**4, 6**4, 7**4, 8 (9 distinct values, maximum 8 once)` |
| 889 | `f64671ab` | `Row` | `N = 8, d = 2` | `cells (64, 128, 64), L_0: 0, 0.58579**4, 1.17157**4, 2**4, 2.58579**8, 3.41421**4, 4**14, 4.58579**4, ... (13 distinct values, maximum 8 once)` |
| | | | **Higher-dimensional tori** | |
| 890 | `bb3c0c93` | `Row` | `N = 5, d = 3` | `cells (125, 375, 375, 125), L_0: 0, 1.38197**6, 2.76393**12, 3.61803**6, 4.1459**8, 5**24, 6.38197**24, 7.23607**12, ... (10 distinct values, maximum 10.8541 with multiplicity 8)` |
| 891 | `8038cf2c` | `Row` | `N = 3, d = 4` | `cells (81, 324, 486, 324, 81), L_0: 0, 3**8, 6**24, 9**32, 12**16 (5 distinct values, a power of the 1D spectrum (0, 3, 3))` |


#### P13.C08 Wedge Product On A Single Triangle (Antisymmetrised Cup, Exact)  (leaves 892..895, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 892 | `d980b1ae` | `Rule` | `Wedge Of A 0-Form And A k-Form` | `(f wedge alpha)(sigma) = (mean of f over the vertices of sigma)*alpha(sigma) for the antisymmetrised cup product, e.g. (f wedge alpha)([i, j]) = ((f_i + f_j)/2)*alpha_ij on an edge, since permuting the vertices only changes the sign of alpha and of the permutation together` |
| 893 | `911b7227` | `Rule` | `Wedge Of Two 1-Forms On A Triangle` | `(alpha wedge beta)([0, 1, 2]) = (1/6)*[(alpha_01*beta_12 - alpha_12*beta_01) + (alpha_01*beta_02 - alpha_02*beta_01) + (alpha_02*beta_12 - alpha_12*beta_02)] (matrix of the bilinear form with entries 0, 1/6, 1/6; -1/6, 0, -1/6; -1/6, 1/6, 0 in the edge order 01, 12, 02, computed from the six permutations), antisymmetric as required of a 1-form wedge` |
| 894 | `64dd3050` | `Rule` | `Wedge Of A Form With Itself` | `alpha wedge alpha = 0 for every 1-cochain alpha on a triangle by the antisymmetry of the bilinear form above (the same holds for odd-degree forms in general), whereas the cup product alpha cup alpha does not vanish at cochain level` |
| 895 | `57a7c765` | `Rule` | `Exact Forms And The Wedge` | `for alpha = d f and beta = d g (so alpha_02 = alpha_01 + alpha_12) the three bracketed terms of the triangle formula are equal and (d f wedge d g)([0, 1, 2]) = (1/2)*[(f_1 - f_0)*(g_2 - g_0) - (f_2 - f_0)*(g_1 - g_0)], which is exactly the integral over the triangle of d(If) wedge d(Ig) for the P1 interpolants If, Ig (reference triangle (0,0), (1,0), (0,1), area 1/2), so the antisymmetrised cup wedge of exact 1-forms is exact` |


#### P13.C09 Discrete Morse Theory Of Vertex Functions On Triangulated Surfaces (Banchoff)  (leaves 896..900, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 896 | `38593189` | `Rule` | `Vertex Index Of A Function On A Surface Mesh` | `for a function f on the vertices of a triangulated closed surface with distinct values the index of a vertex v is 1 - s/2 where s is the number of sign changes of f(u) - f(v) around the cyclic link of v (s = 0: local minimum or maximum, index +1; s = 2: regular point, index 0; s = 4: saddle, index -1; s = 6: monkey saddle, index -2)` |
| 897 | `3084678a` | `Rule` | `Banchoff Index Theorem` | `the sum of the indices of all vertices of a generic vertex function equals the Euler characteristic chi of the surface (the discrete Poincare-Hopf and Morse relation, minima minus saddles plus maxima equals chi), verified on the 162-vertex icosphere for five random functions (index counts such as 51 minima or maxima, 63 regular points, 47 saddles and 1 monkey saddle, sum of indices 2 each time) and for the height function (index counts 160 regular and 2 extrema, sum 2)` |
| 898 | `95793b0d` | `Rule` | `Sign Changes Around A Vertex Are Even` | `the number of sign changes of f(u) - f(v) along a closed cyclic link is even, so the index is an integer, and for a vertex of valence d the number of sign changes is at most d (d even) or d - 1 (d odd), so a valence-5 vertex has index 1 or 0 or -1` |
| 899 | `6e06a5c0` | `Rule` | `Morse Inequalities For Vertex Functions` | `with m_0 local minima, m_1 saddles (counting monkey saddles with multiplicity 2) and m_2 maxima one has m_0 - m_1 + m_2 = chi, m_0 >= beta_0 = 1 and the strong inequality m_1 - m_0 >= beta_1 - beta_0, giving at least 2*g saddles on a surface of genus g (a sphere needs no saddle, a torus at least 2)` |
| 900 | `de09b152` | `Rule` | `Height Function Of A Mesh As A Test` | `the height function of the icosphere in a generic direction has exactly one minimum and one maximum (verified: indices 160 regular, 2 extrema), the two critical points being the lowest and highest vertex, consistent with the sphere having beta = (1, 0, 1) and no saddles` |


#### P13.C10 Whitney Reconstruction Of Vector Fields (Flat And Sharp On A Triangle)  (leaves 901..905, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 901 | `85aefc42` | `Rule` | `Whitney Value At The Centroid` | `W_ij(centroid) = (1/3)*(grad lambda_j - grad lambda_i) since lambda_i = lambda_j = 1/3 there, so the three edge functions at the centroid are the three edge vectors rotated and scaled, and the vector sum of the three counterclockwise Whitney functions at the centroid vanishes (the sum of grad lambda_j - grad lambda_i over the cyclic triple is zero)` |
| 902 | `7268a212` | `Rule` | `Sharp Of Flat Reproduces Constants` | `for a constant vector X the Whitney reconstruction sum over edges (ij) of (X.(x_j - x_i))*W_ij equals X at every point of the triangle (verified at random points of three random triangles to 1e-15), because the Whitney space contains the constants and the edge circulations are its degrees of freedom` |
| 903 | `b0baa877` | `Rule` | `Linear Fields Are Not Reproduced` | `for a linear field with the midpoint flat (exact for linear fields) the Whitney sharp reproduces it only at first order, with error proportional to the triangle diameter times the field gradient (computed errors 0.62, 0.29, 2.6 for random linear fields of unit gradient on random triangles of size about 1); the Whitney space is P_0 Lambda^1 plus the Koszul part, not P_1 Lambda^1` |
| 904 | `f475e4ec` | `Rule` | `Gradient Fields And The Whitney Map` | `for a P1 function f the Whitney interpolation of the edge differences sum over edges (f_j - f_i)*W_ij equals grad f exactly (a constant field is in the Whitney space), the content of W d = d W for the pair (P1, Whitney 1-forms), so no reconstruction error arises for gradients of P1 functions` |
| 905 | `ee916377` | `Rule` | `Piecewise Constant Versus Whitney Reconstruction` | `the barycentric (P0) reconstruction of a 1-cochain is discontinuous across edges in both components, while the Whitney reconstruction has continuous tangential components across edges and discontinuous normal components, the correct continuity class for circulation-like data` |


### Part P14 — FALLBACK AND APPROXIMATION METHODS: DISCRETE VECTOR CALCULUS  (leaves 906..1016)


#### P14.C01 Diagnosis And Method Selection For Hodge And Mesh-Operator Problems  (leaves 906..912, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 906 | `984f11e2` | `Rule` | `Diagnosis Of A Mesh Operator Problem` | `before choosing a method compute cheap invariants: the count of edges with negative cotan weight (alpha + beta > pi), the minimum and maximum triangle angles, the Euler characteristic and Betti numbers (rank mod 2 and mod p), the sum of angle defects (must equal 2*pi*chi to rounding), the ratio of largest to smallest edge length and the largest weight magnitude; negative weights point to the mesh repair chapter, a wrong defect sum to a topology or orientation error, nonzero beta_k to cohomology handling` |
| 907 | `70406db6` | `Rule` | `Selection Table By Structure: periodic or box grid with constant coefficients` | `FFT/DST Hodge projection (O(N log N)); structured grid with variable coefficients -> multigrid or CG with the MAC operators; unstructured scalar Laplacian -> AMG-preconditioned CG; H(curl) or H(div) systems -> Hiptmair smoother or Hiptmair-Xu auxiliary space preconditioning; saddle-point Hodge-Laplace -> block-diagonal preconditioned MINRES; very large eigenproblems -> LOBPCG with AMG or Chebyshev filtered subspace iteration; trace and kernel dimension estimates -> stochastic Lanczos quadrature` |
| 908 | `2437caa0` | `Rule` | `Exactness Versus Approximation Triage` | `if the identity d d = 0 must hold exactly (conservation, div-free flow, discrete Kelvin theorem) keep the incidence matrices and change only the stars; if positivity (maximum principle) is the requirement repair the mesh (intrinsic Delaunay) before the stars; if only smoothness of the solution matters a weak-form (finite element) operator suffices and pointwise consistency can be ignored` |
| 909 | `f8ff550a` | `Rule` | `Diagnostic For Pointwise Versus Weak Accuracy` | `apply the operator to a smooth test function (for example sin(2*x)*cos(3*y) in the plane or a low-degree spherical harmonic) and compare the maximum error at vertices, which should scale like h**2 on regular meshes; no decrease with refinement (measured: error 3.4 for 0.2*h jitter) means rely on weak (energy, eigenvalue, solution-norm) convergence only` |
| 910 | `9e34582f` | `Rule` | `Cost Thresholds For Direct Versus Iterative` | `sparse Cholesky with nested dissection costs O(N**(3/2)) flops in 2D and O(N**2) in 3D with fill-in growing like N log N and N**(4/3), so million-unknown 3D problems usually need iterative solvers, while AMG-preconditioned CG costs O(N) per solve with a mesh-independent iteration count; use a direct factorisation when many right-hand sides (heat method, vector heat method, Hodge decomposition of many fields) share one matrix` |
| 911 | `4e9a4fb6` | `Rule` | `Singular Systems` | `L_k has the harmonic kernel of dimension beta_k; solve L_k x = b only for b orthogonal to the kernel (project out harmonic fields, for k = 0 the constants), or pin a vertex for k = 0 on a connected mesh; CG applied to a consistent singular symmetric positive semidefinite system converges in exact arithmetic but rounding adds kernel components so the iterate should be projected periodically` |
| 912 | `75eaae08` | `Rule` | `When The Cotan Operator Fails To Converge Pointwise` | `use weak formulations (Galerkin), eigenvalue extrapolation on nested meshes, or replace the operator by a heat-kernel based Laplacian (Belkin-Niyogi) when the geometry is a point cloud; do not use pointwise mean curvature from the cotan vector on jittered meshes without smoothing` |


#### P14.C02 Mesh Repair For Positive Cotangent Weights  (leaves 913..927, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 913 | `54a670c7` | `Rule` | `Intrinsic Delaunay Flip Algorithm` | `repeat: find an interior edge ij with cot(alpha) + cot(beta) < 0, flip it (new length from the cosine rule in the unfolded quadrilateral), recompute the weights of the four edges of the quadrilateral and of its four neighbours, push them into a priority queue keyed by weight; stops when all weights are nonnegative; each flip needs only the edge lengths, the vertices stay in place, area and angle defects are unchanged` |
| 914 | `75e7cec0` | `Rule` | `Flip Always Possible` | `if cot alpha + cot beta < 0 then alpha + beta > pi and the angles of the quadrilateral at i and j sum to less than pi, so each is below pi and the quadrilateral is strictly convex (the flip cannot produce an invalid triangle); this is why the intrinsic Delaunay flip algorithm never gets stuck on a geometric obstruction` |
| 915 | `2c8f84fb` | `Rule` | `Measured Flip Experiments (Level-1 Icosphere, 42 Vertices, Anisotropic Scaling): for scalings (1, 1, 1) and (1, 1, 0.5) no edge has negative weight (minimum weights 0.482 and 0.0237, minimum angles 55.6 and 32.2 degrees), for (1, 1, 0.3) there are 16 negative weights, 16 flips remove them (minimum weight afterwards 0.0164, Dirichlet energy of a random vertex function 13.839` | `12.965, area 6.8679 and all angle defects unchanged to 2e-15), for (1, 0.5, 0.25) again 16 negative weights and 16 flips (minimum weight 0.0846 afterwards, minimum angle 22.9 -> 26.1 degrees, energy 13.117 -> 10.186)` |
| 916 | `726b6388` | `Rule` | `Termination And Flip Count` | `the intrinsic flip algorithm terminates on every closed surface (Indermitte-Liebling-Troyanov-Clemencon 2001, Bobenko-Springborn 2007); every flip of a negative-weight edge lowers the Dirichlet energy of the interpolant of any fixed vertex function (verified at each of the 16 flips in each experiment above); the worst case for planar Lawson flips is O(n**2), a polynomial bound on general surfaces is not established in the cited references, and the measured counts equalled the numbers of initially negative edges (16 and 16)` |
| 917 | `1d3c248c` | `Rule` | `Robust Predicate For The Flip Test` | `the sign of cot alpha + cot beta equals the sign of an expression polynomial in the squared edge lengths and the two areas; evaluate it with a floating point filter and fall back to exact rational arithmetic (Shewchuk-style adaptive predicates) when the filter is inconclusive, because near-cocircular quadrilaterals produce both possible flips and rounding can cause cycling between them` |
| 918 | `18948990` | `Rule` | `Flip Cycling Guard` | `for exactly cocircular quadrilaterals (weight zero) both diagonals are Delaunay; flip only when the weight is below minus a tolerance (1e-12 times the largest weight) so that the loop cannot oscillate, which is harmless because the cotan matrix is the same for both choices` |
| 919 | `41e72c54` | `Rule` | `Intrinsic Triangulation With Signpost Data` | `store for every vertex the outgoing edge directions as angles in the original tangent plane (signpost) so that points, curves and functions can be transferred between the input mesh and the flipped triangulation after flips, and so that the Laplacian of the intrinsic Delaunay triangulation acts on functions defined on the input vertices (Sharp-Soliman-Crane 2019)` |
| 920 | `d224849a` | `Rule` | `Delaunay Refinement For Bounded Weights` | `inserting circumcentres of triangles with minimum angle below a threshold (Chew's second algorithm 30 degrees, Ruppert 20.7 degrees) after the flips bounds every cotan weight by cot(minimum angle) (1.73 for 30 degrees) and the condition number of the Laplacian by the usual shape-regularity constant; insertions may add vertices not present in the input mesh, requiring interpolation of the data` |
| 921 | `0ebdd9a9` | `Rule` | `Clamping Is Not A Repair` | `setting negative weights to zero preserves symmetry and positivity but destroys linear precision: on a non-Delaunay planar mesh of 29 points the error of the Laplacian applied to the coordinate function x at interior vertices rises from 6e-15 (original cotan) to 1.605 (clamped), so clamped operators cannot reproduce harmonic functions; use flips instead` |
| 922 | `08edab67` | `Rule` | `Edge Collapse For Degenerate Triangles: a triangle with an angle near pi has cot` | `-infinity and one with an angle near zero has weight -> +infinity (cot grows like 1/angle); collapsing the short edge or flipping the long edge removes the singularity, and tolerance values should be set relative to the average edge length (for example angles below 1 degree)` |
| 923 | `1d9fa5c6` | `Rule` | `Three-Dimensional Repair` | `tetrahedral meshes with obtuse dihedral angles use 2-to-3 and 3-to-2 flips to restore the Delaunay condition (Joe 1991), sliver exudation (weights) to remove slivers, and constrained optimisation of dihedral angles to reach the nonobtuse condition only when the geometry permits (for example the Kuhn subdivision of cubes has all dihedral angles at most 90 degrees)` |
| 924 | `e7d421f5` | `Rule` | `Weighted Delaunay As A Repair` | `choosing vertex weights (heights in the lifted paraboloid) gives a regular triangulation whose power dual is orthogonal and well-centred whenever possible, so the diagonal DEC stars become nonnegative without moving vertices (Mullen-Memari-de Goes-Desbrun, Hodge-optimised triangulations); the weights solve a convex optimisation problem` |
| 925 | `aa75e806` | `Rule` | `Tufted Cover For Nonmanifold Input` | `the tufted cover of Sharp-Crane builds two oppositely oriented copies of each triangle and glues them along edges into a pseudo-manifold, on which the intrinsic Delaunay flip algorithm yields a Laplacian with positive weights for nonmanifold, non-orientable or disconnected meshes` |
| 926 | `e8c1c117` | `Rule` | `Anisotropic Repair` | `for tensor-weighted Laplacians flip edges by the metric-aware condition (sum of opposite angles in the metric K**(-1) at most pi), and compute lengths in that metric; mesh adaptation to the metric (Hessian-based) also reduces the number of negative weights` |
| 927 | `b596bf4b` | `Rule` | `Bounding The Condition Number After Repair` | `the eigenvalues of M**(-1) C lie in [lambda_min, c*max_i sum_j w_ij/A_i] by Gershgorin; the largest eigenvalue is controlled by cot(min angle) and the smallest nonzero by the Cheeger constant of the weighted graph, so the iteration count of CG scales like sqrt(kappa) and improves with the minimum angle` |


#### P14.C03 Mimetic Corrections When Exact Compatibility Is Unavailable  (leaves 928..939, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 928 | `5257df15` | `Rule` | `Rhie-Chow Correction For Collocated Fields` | `replace the face velocity by the average of cell velocities plus the difference between the compact face pressure gradient and the average of the nodal central gradients (a third-difference dissipative term), so that the Poisson operator becomes the compact Laplacian whose kernel is the constants only (the wide-stencil kernel dimension 2**d is removed); the consistency order stays second` |
| 929 | `e09af613` | `Rule` | `Approximate Versus Exact Projection` | `the collocated approximate projection with the wide operator zeroes the central divergence to rounding (3.8e-13 at N = 16) but leaves a nonzero cell-centred compact divergence (22.7 at N = 8, 8.2 at N = 16 for a smooth test field), so mass conservation fails by an O(h**2) amount; the exact staggered projection reduces it to the solver tolerance; use approximate projection only when collocation is mandatory` |
| 930 | `ee88a6ee` | `Rule` | `Nitsche And Penalty Closures For Non-Compatible Boundaries` | `when a boundary closure breaks d d = 0 impose the trace conditions weakly (Nitsche with a penalty parameter gamma >= C_inv*h**(-1) for the stiffness part) or with Lagrange multipliers, accepting an O(h) consistency perturbation limited to the boundary layer while keeping the interior incidence structure` |
| 931 | `9baa1567` | `Rule` | `Non-Orthogonal Correction For Two-Point Fluxes` | `on skewed meshes write the face flux as the two-point term plus the transverse correction T_ij*(p_j - p_i) + (K n - T_ij*d_ij).grad p evaluated with a least squares or Green-Gauss gradient and treated by deferred correction (a fixed point iteration that converges when the skewness is moderate); multipoint flux approximation (MPFA) avoids the iteration at the price of a larger stencil and loss of symmetry for the O-method` |
| 932 | `70383965` | `Rule` | `MFD Stabilisation Scaling` | `in the mimetic finite difference method choose the stability matrix S_E = (trace(M_cons)/dim)*I on the complement of the range of the consistency space so that the condition number of the local matrix stays bounded independently of the polygon shape; poorly scaled stabilisation causes a loss of accuracy through spurious modes or stiffness` |
| 933 | `a02d16a3` | `Rule` | `Hodge Star By Galerkin Mass Matrix` | `use the Whitney mass matrix M_k as the star when diagonal stars are inconsistent (anisotropic or non-well-centred meshes); on the regular right-triangle torus the Whitney 1-form mass matrix has eigenvalues in [1/3, 1] with condition number exactly 3 for N = 4, 6, 8 (computed), so M_1**(-1) is applied by Chebyshev iteration with contraction (sqrt(3) - 1)/(sqrt(3) + 1) = 0.268 per step (10 steps give 1.9e-6) instead of forming a dense inverse` |
| 934 | `74a94758` | `Rule` | `Sparse Approximate Inverse Of A Hodge Star` | `with the diagonal D of the Galerkin star M the Neumann series M**(-1) = sum_k (I - D**(-1) M)**k D**(-1) converges iff the spectrum of D**(-1) M lies in (0, 2) (check by Gershgorin; otherwise damp with omega = 2/(lambda_min + lambda_max)), and a few terms give a banded approximation of the dense inverse used in delta = M**(-1) d**T M, at the price of exact adjointness (which only the full inverse has)` |
| 935 | `3c9d77ed` | `Rule` | `Lumping Consistency Check` | `the row-sum lumped Whitney mass is positive but consistent for the 1-form Laplacian only on Delaunay or well-centred meshes; test a candidate star by applying L_0 = delta d_0 to linear functions (exactly zero at interior vertices of planar meshes) and to quadratics (the constant Laplacian to second order); d_1 d_0 = 0 holds for every star since d is metric-free and therefore does not test the star` |
| 936 | `d0e48259` | `Rule` | `Arakawa-Type Compatible Advection` | `when the nonlinear convective term cannot be written with exact cochain products, use skew-symmetric (energy conserving) splitting of the convective operator (u.grad u = (1/2)(u.grad u + div(u u)) in discrete form) or an Arakawa-type Jacobian; verified exactly in rational arithmetic that the nine-point Jacobian conserves the mean, energy and enstrophy while its three components conserve only subsets` |
| 937 | `2d934912` | `Rule` | `Tree-Cotree Gauge For Singular Edge Systems` | `curl-curl systems with kernel dimension V - 1 + beta_1 are made nonsingular by setting the unknowns on a spanning tree to zero (n_edges - n_vertices + 1 unknowns remain), correct for the divergence-free sources but with a poor condition number; combine with the Hiptmair smoother or the auxiliary space preconditioner of the next chapter rather than using plain Jacobi or incomplete factorisations` |
| 938 | `d8341498` | `Rule` | `Compatible Upwinding On Meshes` | `for transport of cochains use upwind weights on the dual edges, which give a conservative flux form with nonnegative coefficients (maximum principle, first order); higher order reconstruction needs limiters acting on cochain values rather than on pointwise values` |
| 939 | `1737691b` | `Rule` | `Energy-Stable Boundary Closures` | `summation-by-parts closures (see the finite-difference catalogue, SBP operators) with simultaneous approximation terms keep the discrete energy estimate and compatibility for boundary conditions on structured grids; for unstructured meshes use the mimetic MFD or DEC boundary form with the relative complex` |


#### P14.C04 Solvers For Edge And Hodge Systems (Hiptmair Smoother, Auxiliary Space And Algebraic Multigrid)  (leaves 940..957, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 940 | `07f040cf` | `Rule` | `Failure Of Standard Smoothers On Curl-Curl` | `for A = curl**T curl + tau*I on edges, gradient fields g = d_0 phi satisfy A g = tau*g so they are almost in the kernel and cannot be damped by point relaxation: damped Jacobi (omega = 0.4) on the 8 x 8 cubical torus with tau = 0.01 has spectral radius 0.99801 = 1 - omega*tau/(2 + tau) (computed, matching the prediction), independent of the grid size, so the smoothing factor of multigrid with Jacobi or Gauss-Seidel is 1 - O(tau) and not 1/2 as for the Laplacian` |
| 941 | `4365d810` | `Rule` | `Hiptmair Hybrid Smoother` | `after the edge relaxation add a correction in the range of the discrete gradient, x <- x + G (G**T A G)**(-1) G**T (b - A x) with G**T A G = tau*L_0 the scalar Laplacian (since curl G = 0), approximately solved by one multigrid cycle; on the 8 x 8 torus with the two harmonic fields excluded the spectral radius drops from 0.99801 to 0.88144 (computed, exact nodal solve), the remainder being low-frequency solenoidal modes that the coarse grid corrects` |
| 942 | `9cc79770` | `Rule` | `Harmonic Fields And The Coarse Space` | `harmonic (cohomology) fields on a non-contractible domain are neither damped by the edge smoother nor reached by the nodal correction (the Jacobi radius 0.99801 was reached on the 2-dimensional harmonic space of the torus), so the coarse space or the nodal space must contain them; for contractible domains no harmonic fields exist` |
| 943 | `a90028b6` | `Rule` | `Hiptmair-Xu Auxiliary Space Preconditioner (H(curl))` | `B**(-1) = S + P_Pi (A_Pi)**(-1) P_Pi**T + G (A_G)**(-1) G**T with S a smoother (Gauss-Seidel), Pi the interpolation from vector P1 (three scalar nodal spaces) to the edge space, A_Pi and A_G the corresponding Galerkin matrices (vector Laplacian-type and scalar Laplacian-type), the condition number of B A is bounded independently of h and of the shift (Hiptmair-Xu 2007), the three auxiliary solves are scalar AMG problems` |
| 944 | `85375de2` | `Rule` | `Hiptmair-Xu For H(div)` | `B**(-1) = S + Pi_RT (A_vec)**(-1) Pi_RT**T + curl (A_curl)**(-1) curl**T, with the auxiliary space the vector P1 and the H(curl) space (curl maps onto the divergence-free kernel), h-independent condition number for the regularised problem div div + alpha*I (Hiptmair-Xu 2007, Kolev-Vassilevski 2012 implementation)` |
| 945 | `a6f2a7df` | `Rule` | `AMS And ADS Implementation Data` | `the algebraic realisations of the auxiliary space method for H(curl) (AMS) and H(div) (ADS) in the hypre library need the discrete gradient G (edges x vertices incidence), for ADS also the discrete curl C, and the vertex coordinates to build the lowest-order interpolation Pi (constants and linear fields) and scale with problem coefficients` |
| 946 | `3feac51b` | `Rule` | `Edge AMG With Commuting Prolongation (Reitzinger-Schoberl)` | `construct the edge prolongation P_e from the nodal aggregation P_n such that d_0 P_n = P_e d_0^c holds (d_0 the fine and d_0^c the coarse gradient, the commuting diagram), preserving the gradient kernel on every level so that the coarse operators remain curl-curl plus shift; smoothed aggregation versions (Bochev-Hu-Siefert-Tuminaro 2008, compatible gauge reformulation) give a convergence factor independent of mesh size for moderate shifts` |
| 947 | `5ec00f51` | `Rule` | `Compatible Gauge AMG` | `Bochev et al. reformulate curl-curl A e = f as a regularised form with Lagrange multiplier or Helmholtz penalty so that one applies scalar AMG V-cycles to the nodal part, and a standard vector AMG to the remaining part, giving mesh independent iteration counts for gauged systems` |
| 948 | `6058d547` | `Rule` | `Multigrid In H(div) And H(curl) With Schwarz Smoothers (Arnold-Falk-Winther 2000)` | `multigrid with additive or multiplicative overlapping Schwarz smoothers over vertex stars (the stars of vertices) converges with a rate independent of h for the Hodge-Laplace operators d delta + I on edge and face spaces, since each local problem contains the gradient (or curl) kernel of the patch` |
| 949 | `0acdf5be` | `Rule` | `Block Preconditioners For The Mixed Hodge-Laplace System` | `for the saddle point system [[M, -D**T], [D, 0]] a block diagonal preconditioner with the H(div) Riesz map R = M + D**T M_c**(-1) D on the flux block and the cell mass M_c on the multiplier block gives MINRES convergence with an iteration count independent of h (Arnold-Falk-Winther 2006, Mardal-Winther 2011), the R block being solved by the auxiliary space method above` |
| 950 | `1ad6e386` | `Rule` | `Schur Complement Solves` | `the primal Schur complement D M**(-1) D**T = the DEC Laplacian when M is lumped (diagonal) and the inverse is exact, which reduces the saddle point problem to one Poisson-type solve per Hodge component (conservative flux recovered by postprocessing); with consistent mass use the lumped Schur complement as a preconditioner` |
| 951 | `d269ed7f` | `Rule` | `Conjugate Gradient Iteration Counts (Measured)` | `CG on the 5-point Dirichlet Laplacian with unit right-hand side and tolerance 1e-8 needs 10, 28 and 59 iterations for N = 8, 16, 32 (kappa = cot(pi/(2*(N+1)))**2 = 32.2, 116.5, 440.7; bound (sqrt(kappa)/2)*ln(2/eps) gives 55, 104, 201), iterations growing linearly with N, i.e. like sqrt(kappa), and the bound is loose by a factor 2 to 5 in practice because of clustering of eigenvalues` |
| 952 | `60050cc4` | `Rule` | `Chebyshev Semi-Iteration` | `with spectral bounds [lambda_min, lambda_max] of the (preconditioned) matrix the error is reduced by (sqrt(kappa) - 1)/(sqrt(kappa) + 1) per step without inner products (suited to GPUs and as an AMG smoother), but failure of the bounds (underestimated lambda_max) makes it diverge; lambda_max is estimated by a few Lanczos or power steps with a safety factor of 1.1` |
| 953 | `9a112194` | `Rule` | `Smoothed Aggregation For Scalar Poisson Parts` | `the nodal Laplacian L_0 appearing in the Hodge decomposition and in the Hiptmair smoother is solved by smoothed aggregation AMG (Vanek-Mandel-Brezina) with O(N) set-up and cost per V-cycle and a convergence factor roughly independent of N for shape-regular meshes; the rigid body modes needed for vector problems are replaced here by the constant` |
| 954 | `d2a98841` | `Rule` | `Incomplete Factorisation With Shift` | `IC(0) or ILUT preconditioning of the curl-curl plus shift may break down (negative pivot) for semi-definite matrices; use a shifted incomplete Cholesky (Manteuffel) with shift alpha chosen as the smallest value giving positive pivots, or apply the incomplete factorisation to the gauged (tree-cotree) system` |
| 955 | `e96fb332` | `Rule` | `Deflation Of The Harmonic Space` | `for A = L_k with known orthonormal harmonic basis H (cohomology representatives), solve in the complement by CG with projections P = I - H H**T applied to the residual (deflated CG), at the cost of beta_k extra dot products per iteration and one Poisson solve per generator for the set-up` |
| 956 | `02aa773f` | `Rule` | `Hodge Decomposition By Two Scalar Solves Instead Of One Edge Solve` | `for a 1-form u on a closed surface solve L_0 phi = delta u (scalar) and L_2 psi = d u (scalar on faces, or the dual vertex Laplacian), then u_exact = d phi, u_coexact = delta psi and the harmonic part by subtraction; this replaces the poorly conditioned edge system L_1 by two well-conditioned scalar AMG solves of sizes V and F` |
| 957 | `2d38d2b3` | `Rule` | `Condition Of The Mass-Scaled Gradient` | `the nonzero singular values of the weighted gradient star_1**(1/2) d_0 star_0**(-1/2) are the square roots of the eigenvalues of L_0, so the condition number of the Hodge projection onto exact fields is sqrt(lambda_max/lambda_2) and Chebyshev acceleration with the bounds from Gershgorin and the Fiedler bound has contraction (sqrt(kappa) - 1)/(sqrt(kappa) + 1)` |


#### P14.C05 Direct, FFT And Structured Solvers  (leaves 958..964, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 958 | `510e1b5d` | `Rule` | `Periodic Hodge Projection By FFT` | `on the periodic cubical grid all L_k are diagonal in the Fourier basis with eigenvalues (4/h**2)*sum_j sin(pi*m_j/N)**2 (compact symbols) so the Helmholtz projection of a face field costs d FFTs forward and backward, O(N**d log N); the wide-symbol variant leaves the 2**d checkerboard modes untouched and must not be used for the exact projection` |
| 959 | `1734702d` | `Rule` | `Fast Poisson Solvers On Rectangles` | `DST in one direction decouples the problem into tridiagonal systems solved in O(N) each (total O(N**2 log N) for an N x N grid), or cyclic reduction (Buneman) with O(N**2 log N) operations; for Neumann or periodic conditions use DCT or FFT; singular modes (zero eigenvalue) are fixed by pinning the mean` |
| 960 | `4d2a9155` | `Rule` | `Sparse Cholesky With Nested Dissection` | `for 2D meshes the flops are O(N**(3/2)) with O(N log N) storage and for 3D meshes O(N**2) flops and O(N**(4/3)) storage (George 1973, Lipton-Rose-Tarjan 1979), with the separators of a regular mesh of size sqrt(N) (2D) and N**(2/3) (3D); approximate minimum degree orderings are used for irregular meshes` |
| 961 | `40e23a62` | `Rule` | `Low-Rank Compressed Direct Solvers` | `nested dissection multifrontal factorisations with hierarchically semiseparable (HSS) or H-matrix compression of the dense fronts reduce the cost to about O(N) in 2D and O(N**(4/3)) in 3D for Poisson-like operators when the off-diagonal ranks grow slowly (Xia-Chandrasekaran-Gu-Li; Ho-Ying hierarchical interpolative factorisation), usable as a preconditioner with tolerance 1e-2 to 1e-4` |
| 962 | `86bcd781` | `Rule` | `Mixed Precision And Iterative Refinement` | `factorise the (single precision) cotan matrix once and apply iterative refinement with double precision residuals (Higham), reaching double accuracy in a few steps when kappa*eps_single < 1, a common practice in geometry processing libraries to halve the memory of the heat method factorisation` |
| 963 | `4444b0d7` | `Rule` | `Prefactored Heat Method` | `factor M - t*C and C once (Cholesky), then each new source set needs two back-substitutions and a per-triangle gradient normalisation; the time step t = h**2 (h mean edge length) is the default, and larger t smooths the distance field (error of order t) while smaller t is limited by the conditioning of M - t*C close to M` |
| 964 | `67916c32` | `Rule` | `Exact Cohomology Solves With Dense Small Parts` | `for the harmonic projection use a dense QR or SVD of the 2g generator vectors (g small) after the Poisson solves, costing O(g**2 * n) and storing 2g harmonic fields of the mesh` |


#### P14.C06 Stochastic And Randomized Spectral Methods For Hodge Laplacians  (leaves 965..975, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 965 | `e1b02e2f` | `Rule` | `Hutchinson Trace Estimator` | `tr(A) is estimated by (1/m)*sum z_i**T A z_i with Rademacher z, unbiased with variance (1/m)*2*(norm_F(A)**2 - sum_i a_ii**2) for one probe (verified by exact enumeration over all 64 sign vectors for a symmetric 6 x 6 integer matrix: variance 364 = 2*(norm_F**2 - sum diag**2), mean equal to the trace), Gaussian probes have variance 2*norm_F(A)**2 per probe; for symmetric positive semidefinite A the relative error is eps with m = O(eps**(-2) log(1/delta)) probes` |
| 966 | `ae53a1c5` | `Rule` | `Hutch++ Variance Reduction` | `sketch the dominant range with k/3 probes, take Q from the QR of A S, compute tr(Q**T A Q) exactly and apply Hutchinson to the deflated matrix (I - Q Q**T) A (I - Q Q**T) with the remaining probes, giving relative error eps with O(1/eps) matrix-vector products for positive semidefinite A (Meyer-Musco-Musco-Woodruff 2021); measured on exp(-3*L) of a 60-vertex graph the mean relative error is 0.112, 0.076, 0.056 for Hutchinson versus 0.072, 0.028, 0.0085 for Hutch++ at 12, 24, 48 matrix-vector products` |
| 967 | `530be1b4` | `Rule` | `When Hutch++ Does Not Help` | `for a flat spectrum (the heat kernel exp(-0.5*L) of the same graph has eigenvalues spread over [0.062, 1]) the deflation removes little and the extra cost of the QR makes Hutch++ worse: mean relative errors 0.029, 0.022, 0.016 for Hutchinson versus 0.050, 0.031, 0.019 for Hutch++ at 12, 24, 48 products; choose Hutch++ only when the trace is dominated by a few eigenvalues` |
| 968 | `e4bfd4d7` | `Rule` | `Stochastic Lanczos Quadrature (Ubaru-Chen-Saad)` | `tr f(L) is approximated by (n/n_v)*sum over probes of e_1**T f(T_k) e_1, with T_k the k-step Lanczos matrix started at the normalised probe z/norm(z); the quadrature is exact for polynomials of degree 2k - 1 (verified: relative difference 4e-16 for degrees 0..7 and 8e-5, 4e-4 for degrees 8, 9 with k = 4 on a 30-vertex Laplacian), so for analytic f the Lanczos error decays like the best degree 2k - 1 polynomial error of f on the spectrum` |
| 969 | `37ab9dd5` | `Rule` | `Heat Trace And Euler Characteristic Check` | `the supertrace sum_k (-1)**k tr exp(-t*L_k) equals chi for every t (verified: 0 for the torus, 1 for RP**2, 2 for the octahedron at t = 0.1 and 0.7), so an estimator of each heat trace by SLQ can be validated by checking that the alternating sum of the estimates reproduces the known chi within the combined sampling error` |
| 970 | `9456d2c6` | `Rule` | `Betti Number Estimation By Spectral Filtering` | `beta_k = dim ker L_k = tr(h(L_k)) with h an approximation of the indicator of [0, delta] where delta is below the smallest nonzero eigenvalue; Jackson-Chebyshev approximation of degree m evaluated with stochastic probes gives the estimate with variance reduced by the trace being close to an integer; measured for L_1 of the 4 x 4 cubical torus (spectrum 0**2, 2**8, 4**12, 6**8, 8**2, delta = 1, lambda_max = 8) the exact filtered trace is 3.19, 2.19, 2.019, 2.0018, 2.0003 for degrees 8, 16, 32, 64, 128, so a degree of a few times lambda_max/gap resolves the integer` |
| 971 | `682ef24a` | `Rule` | `Randomized Range Finder And SVD (Halko-Martinsson-Tropp)` | `with a Gaussian sketch Omega of k + p columns (p = 5 to 10), Q = orth(A Omega), the Gaussian error satisfies E norm(A - Q Q**T A)_2 <= (1 + sqrt(k/(p - 1)))*sigma_(k+1) + (e*sqrt(k + p)/p)*(sum_(j > k) sigma_j**2)**(1/2); power iterations (A A**T)**q A Omega sharpen the decay to sigma_(k+1)**(2*q+1) in the leading term at the price of 2q + 1 passes, for fast spectral decay (boundary operators of smooth data, harmonic projectors) it gives near-optimal low-rank approximations in O(m*n*(k + p)) flops (textbook statement, not machine-checked here)` |
| 972 | `f0d57870` | `Rule` | `Effective Resistance By Johnson-Lindenstrauss (Spielman-Srivastava)` | `R_eff(i, j) = norm(W**(1/2) B**T L**+ (e_i - e_j))**2 and a random projection Q of dimension O(log n/eps**2) gives all pairwise resistances within 1 +- eps from O(log n/eps**2) Laplacian solves; the exact values for K4, C6, P5, Q3, Petersen (Kirchhoff index 3, 35/2, 20, 58/3, 33) provide test cases (the projection step itself was not machine-checked)` |
| 973 | `23c778ed` | `Rule` | `Random Walk And Walk-On-Spheres Estimators` | `harmonic extensions and Dirichlet-Poisson solutions u(v) = E[g(X_tau)] are estimated by Monte Carlo walks with error O(1/sqrt(M)) independent of the mesh size and of the dimension, useful for pointwise values on huge meshes and for geometry with complex boundaries (walk on spheres/walk on stars need no mesh)` |
| 974 | `45ccb294` | `Rule` | `Nystrom And Landmark Approximations` | `low-rank approximation of the heat kernel or resolvent from m landmark vertices (K_nm K_mm**(-1) K_mn) with error governed by the eigenvalue tail beyond m, used for spectral descriptors on large meshes; the landmark selection by farthest point sampling or ridge leverage scores gives near-optimal error bounds` |
| 975 | `ca614fad` | `Rule` | `Sparse Sketching For Hodge Projections` | `apply a Chebyshev low-pass filter of degree m (cost m matrix-vector products with L_k) to a Gaussian block of q columns to approximate the projector onto the smallest eigenspace, then Rayleigh-Ritz; the angle to the true eigenspace decreases like 1/T_m((lambda_max + delta)/(lambda_max - delta))` |


#### P14.C07 Eigenproblem Methods For Hodge Laplacians  (leaves 976..985, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 976 | `942ba0f2` | `Rule` | `Lanczos Convergence (Kaniel-Paige-Saad)` | `the smallest Ritz value after k steps satisfies theta_1 - lambda_1 <= (lambda_n - lambda_1)*tan(angle)**2/T_(k-1)(1 + 2*gamma)**2 with gamma = (lambda_2 - lambda_1)/(lambda_n - lambda_2), so convergence is fast when the gap is large relative to the spectral width; for L_k with beta_k > 0 the cluster of zero eigenvalues is found together and the nonzero gap controls the approach` |
| 977 | `18a35380` | `Rule` | `Shift-And-Invert For The Smallest Nonzero Eigenvalues` | `factor L_k - sigma*I (sigma slightly below the smallest nonzero eigenvalue; indefinite) once and run Lanczos on the inverse; each iteration costs two triangular solves, and a handful of iterations gives the lowest eigenpairs of the Hodge Laplacian, the standard way to compute manifold harmonics with prefactored Cholesky of C + shift*M` |
| 978 | `875a77a9` | `Rule` | `LOBPCG With Multigrid Preconditioning` | `locally optimal block preconditioned CG (Knyazev 2001) with an AMG preconditioner for L_0 computes the smallest k eigenpairs in O(N*k) per iteration with iteration counts independent of mesh size; for L_1 the preconditioner must be the auxiliary space preconditioner, otherwise the gradient kernel causes stagnation` |
| 979 | `0f8c53a7` | `Rule` | `Thick-Restart Lanczos And ARPACK` | `implicitly restarted Lanczos (Sorensen 1992) or thick restart (Wu-Simon 2000) keep k + p vectors and purge unwanted Ritz values, with memory O(n*(k + p)); full reorthogonalisation costs O(n*m**2) for m basis vectors and prevents ghost eigenvalues, selective reorthogonalisation (Parlett-Scott) reduces the cost` |
| 980 | `99a9706e` | `Rule` | `Chebyshev Filtered Subspace Iteration` | `apply p_m(L) = T_m((L - c)/e) with the damping interval [a, b] containing the unwanted spectrum (c = (a + b)/2, e = (b - a)/2) to a block, orthonormalise and Rayleigh-Ritz; the damping of the unwanted interval relative to an eigenvalue lambda_1 = 0.2 below [1, 10] is 1/T_m((lambda_1 - c)/e) = 0.189 for m = 4 and 0.0182 for m = 8 (computed), so each iteration costs m matrix-vector products per block vector` |
| 981 | `92c04479` | `Rule` | `FEAST And Contour Integral Eigensolvers` | `the projector onto the eigenspace inside a contour is the contour integral of the resolvent (z*I - L)**(-1), approximated by N_e quadrature nodes (typically 8 to 16 for Gauss-Legendre or trapezoid on a circle); each iteration applies the rational filter to a block of vectors using N_e linear solves with shifted matrices, and the error per iteration reduces by max over outside eigenvalues of abs(f(lambda)) divided by min over inside eigenvalues (Polizzi 2009, Sakurai-Sugiura)` |
| 982 | `e715ea91` | `Rule` | `Interior Eigenvalue Windows` | `for the part of the spectrum of L_1 between two values (for example the first nonzero modes separating gradient-type from curl-type fields) use spectrum slicing with the Sylvester inertia count (LDL**T factorisations count the eigenvalues below each shift exactly) to divide the interval into slices with a balanced number of eigenvalues` |
| 983 | `fb596657` | `Rule` | `Harmonic Ritz Values` | `for interior eigenvalues, with a shift sigma inside the spectrum, use the harmonic Rayleigh-Ritz projection, which gives reliable approximations of the eigenvalues closest to sigma where the standard Rayleigh-Ritz projection produces spurious interior Ritz values` |
| 984 | `667b12eb` | `Rule` | `Kernel Basis Of L_k` | `the harmonic space is obtained as the nullspace of [d_k; delta_(k-1)] by a rank-revealing sparse QR or by solving a few eigenproblems with shift-and-invert at sigma = 0 after pinning, with beta_k known beforehand from exact rank computations mod p to set the number of vectors` |
| 985 | `1a036257` | `Rule` | `Persistent Laplacian Eigenproblems` | `the smallest eigenvalues of the up-persistent Laplacian are computed by inverse iteration on the Schur complement of the pair (K, L) (a sparse matrix assembled from the boundary matrices), with cost dominated by one sparse Cholesky of the larger complex block` |


#### P14.C08 Cohomology Generators, Gauge Fixing And Topological Corrections  (leaves 986..993, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 986 | `05f1b163` | `Rule` | `Tree-Cotree Algorithm` | `take a spanning tree T of the primal graph, then a spanning tree C* of the dual graph restricted to the dual edges whose primal edges are not in T; the remaining edges (not in T and not in C*) number E - (V - 1) - (F - 1) = 2*g for an orientable closed surface and the fundamental loops through T of these edges generate H_1, in O(E) time` |
| 987 | `88dc9efd` | `Rule` | `Tree-Cotree Computed Counts` | `the leftover edge counts equal E - (V - 1) - (F - 1): octahedron 0 (12 - 5 - 7), icosahedron 0 (30 - 11 - 19), 4 x 4 torus 2 (48 - 15 - 31), 6-vertex RP**2 1 (15 - 5 - 9), 4 x 3 Klein bottle 2 (36 - 11 - 23), the number of independent generators beta_1(F_2) (twice the genus for orientable surfaces, the number of crosscaps for non-orientable ones)` |
| 988 | `2c80fd91` | `Rule` | `Independence Of The Tree-Cotree Loops` | `adding the 2 fundamental loops of the leftover edges of the 4 x 4 torus to the 31 independent boundary columns raises the rank from 31 to 33 (computed with exact ranks), confirming that they are independent generators of H_1 modulo boundaries` |
| 989 | `fd40d244` | `Rule` | `Harmonic Representative Of A Closed Cochain` | `given a closed 1-cochain z (d z = 0) with prescribed periods, the harmonic representative is h = z - d_0 phi with L_0 phi = delta z (one scalar Poisson solve per generator, 2g solves in total), orthogonal to all exact fields and closed by d d = 0` |
| 990 | `b638ee9a` | `Rule` | `Cohomology Basis From Cuts` | `a dual cut graph with respect to the tree-cotree generators gives closed cochains with unit periods on the generators (the primal edges crossing the cuts), the standard input for the harmonic basis computation on a surface mesh; the number of cochains is beta_1` |
| 991 | `d4eaa977` | `Rule` | `Gauge Choice And Conditioning` | `tree gauge (A = 0 on a spanning tree) is exact and cheap but can give a much worse conditioned matrix than the Coulomb gauge; the Coulomb gauge via a saddle point formulation or a penalty term (curl curl + eps*G G**T) combines with the Hiptmair-Xu preconditioner` |
| 992 | `b09b8982` | `Rule` | `Torsion And Coefficient Choice` | `ranks computed over F_2 and F_3 detect torsion cheaply (beta_k(F_p) exceeds the rational value), whereas Smith normal form gives the invariant factors; when the Hodge Laplacian over R is used the torsion is invisible, so for non-orientable surfaces report both ranks` |
| 993 | `38b1aa1b` | `Rule` | `Remeshing To A Valid Complex` | `before cohomology computations ensure the complex is a simplicial complex (no duplicate or degenerate simplices, every edge with two distinct endpoints); a mesh with non-manifold edges (more than two triangles per edge) is a pseudomanifold-violating complex whose H_2 and H_1 differ from the surface expectation` |


#### P14.C09 Extrapolation, Error Control And Certification  (leaves 994..1003, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 994 | `ca91dfe0` | `Rule` | `Richardson Extrapolation Of Mesh Eigenvalues` | `with errors of the form c*h**2 on nested uniformly refined meshes (mesh sizes halved) the extrapolated value is lambda_L + (lambda_L - lambda_(L-1))/3; for the five-fold l = 2 eigenvalue of the icosphere (exact 6) the values 4.3416, 5.4880, 5.8653 at levels 0, 1, 2 give 5.9911 from levels 1 and 2 (error 0.009 against the raw error 0.135) and 5.8701 from levels 0 and 1` |
| 995 | `40488062` | `Rule` | `Aitken Extrapolation When The Order Is Unknown` | `from three levels the observed ratio of successive differences (5.4880 - 4.3416)/(5.8653 - 5.4880) = 3.038 (observed order 1.60, not yet asymptotic at these coarse levels) gives the Aitken limit 5.8653 + 0.3773**2/(1.1464 - 0.3773) = 6.0504 (error 0.050), so checking the observed ratio before applying Richardson with a fixed ratio is essential` |
| 996 | `70a07142` | `Rule` | `Limits Of Extrapolation` | `Richardson extrapolation needs an asymptotic expansion in powers of h, which exists for regular subdivision of fixed shape and for smooth solutions, but does not exist for pointwise cotan Laplacian values on randomly jittered meshes (the error does not decay), nor for eigenvalues with multiplicity splitting that changes with the level (compare each cluster average)` |
| 997 | `033419ed` | `Rule` | `Prager-Synge Hypercircle Identity` | `for the Poisson problem -u'' = f any flux sigma with sigma' = -f satisfies the exact identity norm(sigma - u_h')**2 = norm(u' - u_h')**2 + norm(sigma - u')**2, so norm(u' - u_h') <= norm(sigma - u_h') is a guaranteed upper bound for any equilibrated flux (verified in 1D: with sigma = u' + c the left side equals the energy error squared 0.001701 plus c**2 for c = 0, 0.3, -1.1, giving 0.001701, 0.091701, 1.211701)` |
| 998 | `cf82bb65` | `Rule` | `Equilibrated Flux Reconstruction` | `computing sigma_h in a RT or DEC flux space with div sigma_h = f by solving local patch problems on vertex stars (Braess-Schoeberl, Ern-Vohralik) gives a guaranteed a posteriori bound with constant 1 for the energy error of conforming P1 solutions and the cotan Poisson problem, at the cost of one local solve per vertex` |
| 999 | `9cd7d724` | `Rule` | `Residual Estimators For Edge Elements` | `the residual estimator of Beck-Hiptmair-Hoppe-Wohlmuth for the curl-curl problem sums element residuals (curl-curl of the discrete solution against the source, the divergence of the source) and tangential jump terms across faces, reliable and efficient up to constants depending on the mesh shape and domain, and is the driver of adaptive refinement for edge element Maxwell solvers` |
| 1000 | `b04ecba2` | `Rule` | `Conservation And Orthogonality Residuals` | `after a discrete Hodge decomposition the checks norm(delta u_coexact) and norm(d u_exact) must vanish to the solver tolerance, the pairwise inner products in the star inner product vanish exactly in exact arithmetic (since d d = 0 and delta delta = 0 hold exactly), so the residuals measure only the linear solve and are the quantities to monitor` |
| 1001 | `0964aef3` | `Rule` | `Combinatorial Certificates` | `the sum of angle defects equals 2*pi*chi to rounding error (observed: 2e-14 for an embedded torus), the Euler characteristic equals the alternating sum of the Betti numbers (rank checks over several fields) and the supertrace of the heat kernel is constant in t; any violation indicates mesh errors or solver error rather than discretisation error` |
| 1002 | `444cc704` | `Rule` | `Two-Method Comparison` | `compare the cotan, DEC and FEM operators (identical stiffness matrices, different mass) on the same mesh and the finite difference operator on a regular sub-mesh; the difference between lumped and consistent mass eigenvalues (relative +-theta**2/12 in 1D) brackets the true eigenvalue, and half the sum cancels the leading error (average error O(theta**4), checked in 1D)` |
| 1003 | `7a42f581` | `Rule` | `Interval And Exact Arithmetic For Predicates` | `signs of cotan weights, circumcentre location, and orientation tests decide topology changes (flips, Delaunay insertions); evaluate them with interval arithmetic or adaptive exact predicates, because a wrong sign near degeneracy can cause cycling or an invalid mesh, while the numerical values of the Laplacian are insensitive to such rounding` |


#### P14.C10 Approximation By Simpler Functions And Learned Operators  (leaves 1004..1009, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1004 | `50eadef0` | `Rule` | `Rational Filters For Spectral Projectors` | `step and sign functions of the Hodge Laplacian (low-pass projectors, Helmholtz-type filters) are best approximated by Zolotarev rational functions and Chebyshev-Pade approximants of low degree (see the functional-approx catalogue chapter Rational Minimax, Chebyshev-Pade, CF and Zolotarev Approximation), each pole costing one shifted sparse solve` |
| 1005 | `26c20f2a` | `Rule` | `Exponential Sums For Separable Solves` | `the Green function 1/x of the Laplacian on tensor grids is approximated by a short exponential sum so that the inverse becomes a sum of Kronecker products of one-dimensional operators (see the part Exponential Sums of the functional-approx catalogue), giving a Poisson solver of linear complexity in the number of grid points for separable domains` |
| 1006 | `060785b7` | `Rule` | `Kernel Methods For Point-Cloud Laplacians` | `when only a point cloud is available use RBF-FD or kernel (RKHS) differentiation matrices (see the part Radial Basis Functions and Reproducing Kernel Hilbert Spaces) or the Belkin-Niyogi graph Laplacian; they approximate the Laplace-Beltrami operator pointwise without a mesh at the cost of parameter tuning (bandwidth, number of neighbours)` |
| 1007 | `ef0e352a` | `Rule` | `Learned Exterior Calculus` | `data-driven exterior calculus learns the Hodge star (and hence the constitutive law) from data on a fixed topological complex while the incidence matrices remain exact, so conservation laws are preserved by construction (Trask-Huang-Hu 2022); the approach cannot repair a wrong topology` |
| 1008 | `0a1d0196` | `Rule` | `DiffusionNet And Learned Diffusion` | `the learned heat-diffusion layers of DiffusionNet (Sharp-Attaiki-Crane-Ovsjanikov 2022) use the cotan Laplacian spectrum (truncated eigenbasis) and a learned diffusion time per channel, which makes the network robust to mesh resolution and triangulation; the discretisation independence is inherited from the intrinsic Laplacian used inside` |
| 1009 | `c962d97b` | `Rule` | `Solenoidal Parametrisation For Exactness` | `for a neural or low-rank model of a divergence-free field parametrise u = curl(psi) with psi the network output (the stream function in 2D, the vector potential in 3D), so that div u = 0 holds exactly through div curl = 0 whatever the weights are; the same applies to u = d(phi) for curl-free fields (neural operators in the part Neural Operators Koopman And Kernel Transforms of the functional-approx catalogue)` |


#### P14.C11 Standard Routine Descriptions And Failure Cases  (leaves 1010..1016, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1010 | `ef01c2da` | `Rule` | `Dense Symmetric Eigensolver` | `Householder tridiagonalisation (4/3 n**3 flops) followed by implicit QL or divide-and-conquer on the tridiagonal matrix gives all eigenpairs of L_k in about 9 n**3 flops; practical up to a few thousand simplices, used for validation (all spectra in this catalogue were computed with a Jacobi sweep method, quadratic convergence, O(n**3) per sweep)` |
| 1011 | `f9603a83` | `Rule` | `Sparse Cholesky (CHOLMOD-Type)` | `symbolic analysis with approximate minimum degree or nested dissection, supernodal numeric factorisation; failure when the matrix is semi-definite (zero pivot) or indefinite, remedied by pinning, shifting or switching to LDL**T with Bunch-Kaufman pivoting for saddle point systems` |
| 1012 | `7efdf219` | `Rule` | `Krylov Method Selection` | `CG for symmetric positive (semi)definite systems (Hodge Laplacians, cotan matrices), MINRES for symmetric indefinite saddle point systems, GMRES or BiCGStab for nonsymmetric systems (upwinded advection, non-reciprocal fluxes); CG fails (breakdown) on indefinite matrices such as the Helmholtz-type K - omega**2*M` |
| 1013 | `59810118` | `Rule` | `Lanczos Ghost Eigenvalues` | `in floating point the Lanczos vectors lose orthogonality as Ritz values converge, producing copies (ghosts) of converged eigenvalues; use full or selective reorthogonalisation (all spectra of the Lanczos quadrature experiment above used full reorthogonalisation) or avoid counting eigenvalue multiplicities from a single Lanczos run` |
| 1014 | `731a4e4e` | `Rule` | `AMG Failure On Edge Problems` | `classical algebraic multigrid designed for M-matrices (strength of connection by negative off-diagonal entries) fails on curl-curl operators because the matrix has both signs and the near-kernel is the gradient space; use the compatible AMG constructions with the discrete gradient (AMS-type) or the Hiptmair smoother` |
| 1015 | `40ee2cb9` | `Rule` | `Negative Weights In Iterative Solvers` | `with a few negative cotan weights the matrix stays positive semidefinite (it is a Gram matrix of gradients) so CG and Cholesky work, but incomplete Cholesky may break down, smoothers such as Gauss-Seidel lose the monotone convergence, and the discrete maximum principle is lost; repair the mesh rather than adapting the solver` |
| 1016 | `7a1f0525` | `Rule` | `Singular Triangles` | `a zero-area triangle gives an infinite cotangent and a NaN stiffness entry; detect with a threshold on the area relative to the squared edge lengths (for example area < 1e-12 times the square of the longest edge) and collapse the shortest edge or flip before assembling` |


# 17. REGENERATION
Rebuild `.vdvc` from `discrete-vector-calculus.md` whenever the embedded SHA-256 (§16.3) changes.
