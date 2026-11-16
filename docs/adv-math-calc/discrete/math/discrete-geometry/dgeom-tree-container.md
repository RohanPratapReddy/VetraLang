# DISCRETE GEOMETRY AND MATROIDS TREE CONTAINER — `DgeomTree` (`$std::tree::dgeom`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-geometry-matroids.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dgeom` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1105 entries** of [`discrete-geometry-matroids.md`](./discrete-geometry-matroids.md) (227 table rows + 878 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16541..E16548` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"discrete geometry, matroids and topology: polytopes, lattices, packings, arrangements and geometric fallbacks"*

```mermaid
flowchart LR
    CAT["discrete-geometry-matroids.md<br/>(1105 entries)"] --> BLD["DgeomTreeBuilder"] --> V[".vdgeom (mmap, CRC32C)"] --> TREE["DgeomTree"] --> EMIT["DgeomEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **10 Parts**, **53 Chapters**, **70 Groups**, **1105 Leaves** (878 rules + 227 rows), **134 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **18906 B (~18.5 KiB)**; Cold (Tier 4) = 16N: 17680 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DgeomLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DgeomBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DgeomLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdgeom` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DgeomEpochGuard`); `.vdgeom` magic `"VDGEOM"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16541..E16548`)
```vetra
$struct: $state_dgeomtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dgeomtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dgeomtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dgeomtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dgeomtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dgeomtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dgeomtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dgeom_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dgeomtree_empty;
    $transition: ($from <- &$state_dgeomtree_empty,          $to <- &$state_dgeomtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dgeomtree_ingesting; }
    $transition: ($from <- &$state_dgeomtree_ingesting,      $to <- &$state_dgeomtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dgeomtree_canonicalizing; }
    $transition: ($from <- &$state_dgeomtree_canonicalizing, $to <- &$state_dgeomtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dgeomtree_phf_building; }
    $transition: ($from <- &$state_dgeomtree_phf_building,   $to <- &$state_dgeomtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dgeomtree_frozen_ready; }
    $transition: ($from <- &$state_dgeomtree_empty,          $to <- &$state_dgeomtree_mmap_readonly,  $guard <- (vdgeom_opened == true))            { $current_state <- &$state_dgeomtree_mmap_readonly; }
    $transition: ($from <- &$state_dgeomtree_mmap_readonly,  $to <- &$state_dgeomtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dgeomtree_corrupted; }
}
$struct: DgeomRuleNotFound        { u32 code <- 16541u; str error_id <- "E16541"; str head; str message; }
$struct: DgeomOutsideValidity     { u32 code <- 16542u; str error_id <- "E16542"; u32 leaf; str validity_note; str message; }
$struct: DgeomCatalogCorruptError { u32 code <- 16548u; str error_id <- "E16548"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DgeomLeafHot, DgeomBranchRecord, DgeomLeafCold,
               $state_dgeomtree_empty, $state_dgeomtree_ingesting, $state_dgeomtree_canonicalizing, $state_dgeomtree_phf_building, $state_dgeomtree_frozen_ready, $state_dgeomtree_mmap_readonly, $state_dgeomtree_corrupted,
               DgeomRuleNotFound, DgeomOutsideValidity, DgeomCatalogCorruptError },
    $stmac:  { dgeom_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-geometry-matroids.md`](./discrete-geometry-matroids.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **LATTICE POINTS: PICK, EHRHART AND GEOMETRY OF NUMBERS** | 0 | 90 | 90 |
| P01.C01 | Pick Theorem And Planar Lattice Polygons | 0 | 14 | 14 |
| P01.C02 | Ehrhart Theory Core | 14 | 58 | 44 |
| P01.C03 | Gauss Circle And Lattice Counts In Balls | 58 | 76 | 18 |
| P01.C04 | Frobenius Coin Problem | 76 | 90 | 14 |
| **P02** | **CONVEX POLYTOPES: FACES, F-VECTORS AND EULER RELATION** | 90 | 380 | 290 |
| P02.C01 | Polytope Definitions And Face Lattice | 90 | 106 | 16 |
| P02.C02 | Euler Relation | 106 | 144 | 38 |
| P02.C03 | Euclidean Platonic And Archimedean Data | 144 | 180 | 36 |
| P02.C04 | Platonic Solid Data Table | 180 | 185 | 5 |
| P02.C05 | Archimedean Solid Data Table | 185 | 198 | 13 |
| P02.C06 | Catalan Solid Data Table | 198 | 211 | 13 |
| P02.C07 | Standard Polytope F-Vector Table | 211 | 232 | 21 |
| P02.C08 | Cyclic Polytope F-Vector Table | 232 | 260 | 28 |
| P02.C09 | Gauss Circle Count Table | 260 | 285 | 25 |
| P02.C10 | Sum Of Two Squares Count Table | 285 | 326 | 41 |
| P02.C11 | Regions Of Generic Hyperplane Arrangements | 326 | 356 | 30 |
| P02.C12 | Frobenius Number Table | 356 | 371 | 15 |
| P02.C13 | Cube Ehrhart h-star Table | 371 | 380 | 9 |
| **P03** | **POLYTOPE COMBINATORICS: DEHN-SOMMERVILLE, BOUND THEOREMS AND SPECIAL POLYTOPES** | 380 | 464 | 84 |
| P03.C01 | H-Vector And Dehn-Sommerville | 380 | 417 | 37 |
| P03.C02 | Polytope Zonotope And Permutahedron | 417 | 447 | 30 |
| P03.C03 | Polytope Volume Formulas | 447 | 464 | 17 |
| **P04** | **CONVEXITY THEOREMS, COMBINATORIAL GEOMETRY AND GEOMETRIC GRAPHS** | 464 | 540 | 76 |
| P04.C01 | Classical Convexity Theorems | 464 | 527 | 63 |
| P04.C02 | Rigidity Theory | 527 | 534 | 7 |
| P04.C03 | Unit Disk Graphs And Packings | 534 | 540 | 6 |
| **P05** | **PACKINGS, KISSING NUMBERS, LATTICES AND TILINGS** | 540 | 611 | 71 |
| P05.C01 | Sphere Packing And Kissing Numbers | 540 | 577 | 37 |
| P05.C02 | Tilings And Aperiodicity | 577 | 611 | 34 |
| **P06** | **ARRANGEMENTS, VORONOI, DELAUNAY AND CONVEX HULL COMPLEXITY** | 611 | 706 | 95 |
| P06.C01 | Hyperplane And Line Arrangements | 611 | 631 | 20 |
| P06.C02 | Characteristic Polynomial | 631 | 663 | 32 |
| P06.C03 | Voronoi Diagrams And Delaunay Triangulations | 663 | 691 | 28 |
| P06.C04 | Convex Hull Complexity And Algorithms | 691 | 706 | 15 |
| **P07** | **SIMPLICIAL AND CELL COMPLEXES: EULER CHARACTERISTIC, HOMOLOGY AND TOPOLOGICAL COMBINATORICS** | 706 | 796 | 90 |
| P07.C01 | Simplicial Complex Basics | 706 | 731 | 25 |
| P07.C02 | Betti Numbers From Boundary Matrices | 731 | 760 | 29 |
| P07.C03 | Computed Betti Number Tables | 760 | 769 | 9 |
| P07.C04 | Betti Numbers And Euler Characteristic Table | 769 | 783 | 14 |
| P07.C05 | Tutte Polynomial Table (Computed By Subset Expansion) | 783 | 796 | 13 |
| **P08** | **MATROIDS: AXIOMS, CRYPTOMORPHISMS, OPERATIONS AND EXAMPLES** | 796 | 927 | 131 |
| P08.C01 | Axiom Systems | 796 | 815 | 19 |
| P08.C02 | Matroid Duality And Minors | 815 | 831 | 16 |
| P08.C03 | Matroid Representability | 831 | 865 | 34 |
| P08.C04 | Matroid Rank And Lattice Of Flats | 865 | 873 | 8 |
| P08.C05 | Matroid Counts And Small Matroids | 873 | 882 | 9 |
| P08.C06 | Matroid Greedy Algorithm And Optimization | 882 | 902 | 20 |
| P08.C07 | Tutte Polynomial And Matroid Invariants | 902 | 927 | 25 |
| **P09** | **ORIENTED MATROIDS, POLYMATROIDS AND RELATED STRUCTURES** | 927 | 992 | 65 |
| P09.C01 | Oriented Matroid Axioms | 927 | 952 | 25 |
| P09.C02 | Polymatroids And Submodular Systems | 952 | 992 | 40 |
| **P10** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE GEOMETRY AND MATROIDS** | 992 | 1105 | 113 |
| P10.C01 | Diagnosis And Method Selection | 992 | 997 | 5 |
| P10.C02 | Robust Predicates And Exact Geometric Computation | 997 | 1012 | 15 |
| P10.C03 | Randomized Incremental And Sampling Methods | 1012 | 1036 | 24 |
| P10.C04 | Coresets And Sketching | 1036 | 1048 | 12 |
| P10.C05 | Approximate Nearest Neighbour And Search | 1048 | 1062 | 14 |
| P10.C06 | Approximate Convex Hull And Polytope Approximation | 1062 | 1070 | 8 |
| P10.C07 | Approximate Counting And Matroid-Specific Fallbacks | 1070 | 1078 | 8 |
| P10.C08 | Lattice Points And Geometry Of Numbers Fallbacks | 1078 | 1086 | 8 |
| P10.C09 | Topological And Homology Fallbacks | 1086 | 1093 | 7 |
| P10.C10 | Certification And Error Control | 1093 | 1105 | 12 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-geometry-matroids.md`, 1256 lines, SHA-256 `e37ffaf489782055a697ea28487092c0ee3064a5c3f29575b13875631801b5c9` |
| Table rows parsed | 227 |
| Rule lines parsed | 878 |
| **Leaves emitted below** | **1105** |
| Source pipe-lines accounted for | 279 = 227 rows + 878 rule rows + 12 header rows + 12 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1105 of 1105 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — LATTICE POINTS: PICK, EHRHART AND GEOMETRY OF NUMBERS  (leaves 0..89)


#### P01.C01 Pick Theorem And Planar Lattice Polygons  (leaves 0..13, 14 leaves)

> Scope: Discrete geometry, matroids and combinatorial topology: lattice points (Pick, Ehrhart, h*-vectors, Minkowski, Blichfeldt, Gauss circle, Frobenius coins), convex polytopes (faces, Euler relation, f-vectors, Platonic/Archimedean/Catalan/regular-polytope data, Dehn-Sommerville, Upper and Lower Bound Theorems, cyclic polytopes, Gale diagrams, zonotopes, permutahedra, associahedra, polytope counts), Helly/Caratheodory/Radon/Tverberg/Caratheodory-type theorems, tilings, packings and coverings (Kepler, Thue, kissing numbers, lattices, wallpaper and frieze groups, Penrose and aperiodic tilings), hyperplane and line arrangements (region counts, characteristic polynomials, Zaslavsky, Orlik-Solomon), Voronoi and Delaunay structures, triangulations and geometric graphs (crossing number, Szemeredi-Trotter, Erdos distinct distances, Sylvester-Gallai, happy ending, art gallery), simplicial and cell complexes (Euler characteristic, Betti numbers, homology of surfaces and small complexes, nerve lemma, Sperner, Borsuk-Ulam, Kneser), matroids (axioms, cryptomorphisms, rank, circuits, closure, duality, minors, representability, greedy, intersection and union, Tutte polynomial, counts, named matroids), oriented matroids and chirotopes, and a final part on fallback and approximation methods for geometry that cannot be computed exactly (robust predicates, exact geometric computation, randomized incremental construction, epsilon-nets, coresets, approximate nearest neighbour, volume and Ehrhart estimation).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `1627d388` | `Rule` | `Pick Theorem` | `a simple polygon with integer vertices has area A = I + B/2 - 1 (I interior and B boundary lattice points)` |
| 1 | `ef80058d` | `Rule` | `Pick Boundary Count` | `B = sum over edges of gcd(abs(dx),abs(dy)) for a lattice polygon` |
| 2 | `66056db5` | `Rule` | `Pick Converse Failure` | `Pick formula needs a simple lattice polygon; it fails for self-intersecting polygons and has no analogue for the same form in 3D (Reeve tetrahedra)` |
| 3 | `310cbee9` | `Rule` | `Pick Via Euler` | `triangulate into unimodular triangles of area 1/2; T = 2I + B - 2 triangles, giving Pick from V - E + F = 2` |
| 4 | `e6c7adf8` | `Rule` | `Pick Unimodular Triangle` | `a lattice triangle has area exactly 1/2 iff it contains no lattice point other than its vertices` |
| 5 | `46a7b1fd` | `Rule` | `Pick Equation Count` | `lattice polygon of area A has 2A = 2I + B - 2 (twice-area is an integer)` |
| 6 | `be0faf3e` | `Rule` | `Reeve Tetrahedron` | `T_r with vertices (0,0,0),(1,0,0),(0,1,0),(1,1,r) has volume r/6 and only four lattice points for every r >= 1` |
| 7 | `869c1dcd` | `Rule` | `Reeve Counterexample Consequence` | `volume is not determined by I and B in dimension 3; Ehrhart needs the full polynomial L(t)` |
| 8 | `790f629a` | `Rule` | `Lattice Polygon Area Formula` | `shoelace A = (1/2)*abs(sum_(i) (x_i*y_(i+1) - x_(i+1)*y_i)) is an integer multiple of 1/2 for lattice vertices` |
| 9 | `d059a91d` | `Rule` | `Lattice Width Of A Polygon` | `width_Z(P) = min over primitive integer u of (max_P u.x - min_P u.x); interior-point-free convex lattice bodies have bounded width (flatness)` |
| 10 | `b01884eb` | `Rule` | `Polygon Lattice Equivalence` | `lattice polygons are equivalent under unimodular affine maps GL_2(Z) x Z**2; 16 equivalence classes of reflexive polygons (exactly one interior point)` |
| 11 | `bea56793` | `Rule` | `Reflexive Polygon Boundary Law` | `for a reflexive polygon B + B* = 12 where B* is the boundary count of the polar polygon (12-theorem)` |
| 12 | `b18d281c` | `Rule` | `Jarnik Arc` | `strictly convex lattice curve of length L contains at most about 3*(2*pi)**(-1/3) * L**(2/3) lattice points (Jarnik 1926)` |
| 13 | `caa4ff0e` | `Rule` | `Lagarias-Ziegler Finiteness` | `lattice d-polytopes with k >= 1 interior points form finitely many unimodular equivalence classes` |


#### P01.C02 Ehrhart Theory Core  (leaves 14..57, 44 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 14 | `b535ec43` | `Rule` | `Lattice Point Enumerator` | `for a lattice polytope P in R**d, L_P(t) = #(t*P intersect Z**d) for integer t >= 1` |
| 15 | `a95e6911` | `Rule` | `Ehrhart Theorem` | `for a lattice polytope P of dimension d, L_P(t) is a polynomial in t of degree d` |
| 16 | `c5049258` | `Rule` | `Ehrhart Leading Coefficient` | `coefficient of t**d in L_P is the normalized relative volume vol_d(P)` |
| 17 | `09bccdb0` | `Rule` | `Ehrhart Second Coefficient` | `coefficient of t**(d-1) is half the sum of the relative normalized volumes of the facets (boundary lattice measure over 2)` |
| 18 | `d1544629` | `Rule` | `Ehrhart Constant Term` | `L_P(0) = 1 (Euler characteristic of the polytope)` |
| 19 | `6895ce15` | `Rule` | `Ehrhart Quasi-Polynomial` | `for a rational polytope with denominator D, L_P(t) is a quasi-polynomial of period dividing D with constant leading coefficient` |
| 20 | `87e8b915` | `Rule` | `Ehrhart Period Collapse Example` | `a rational polytope can have period smaller than the denominator of its vertices (period collapse) but never larger than the lcm of denominators` |
| 21 | `85149a3e` | `Rule` | `Ehrhart Reciprocity` | `for a lattice polytope P, L_P(-t) = (-1)**d * #(t*interior(P) intersect Z**d) for integer t >= 1` |
| 22 | `82272e66` | `Rule` | `Ehrhart Series` | `Ehr_P(z) = sum_(t>=0) L_P(t)*z**t = h*(z)/(1 - z)**(d+1) with h*(z) a polynomial of degree at most d` |
| 23 | `bfcf8cc7` | `Rule` | `Ehrhart h-star Vector` | `h*_0 = 1, h*_1 = #(P intersect Z**d) - d - 1, and the entries are nonnegative integers (Stanley)` |
| 24 | `207c2fe3` | `Rule` | `Ehrhart h-star Sum` | `h*(1) = sum_i h*_i = d! * vol_d(P) (normalized volume)` |
| 25 | `c24415a8` | `Rule` | `Ehrhart h-star Degree` | `deg h* = d + 1 - (smallest integer t >= 1 with interior(t*P) containing a lattice point) (Stanley reciprocity)` |
| 26 | `df8f09ac` | `Rule` | `Ehrhart h-star Last Entry` | `h*_d = # interior lattice points of P` |
| 27 | `2198464c` | `Rule` | `Ehrhart h-star From Counts` | `h*(z) = (1 - z)**(d+1) * sum_(t>=0) L_P(t) z**t, i.e. h*_k = sum_(j=0..k) (-1)**(k-j) * C(d+1,k-j) * L_P(j)` |
| 28 | `f7e884f8` | `Rule` | `Ehrhart Inversion` | `L_P(t) = sum_(k=0..d) h*_k * C(t + d - k, d)` |
| 29 | `3d14e333` | `Rule` | `Ehrhart Unimodular Simplex` | `standard simplex Delta_d = conv(0,e_1..e_d): L(t) = C(t+d,d), h*(z) = 1` |
| 30 | `35ad5218` | `Rule` | `Ehrhart Unit Cube` | `[0,1]**d has L(t) = (t+1)**d and h*(z) = Eulerian polynomial A_d(z) = sum_(k) A(d,k) z**k (number of permutations of d with k descents)` |
| 31 | `fe95ced4` | `Rule` | `Ehrhart Cross-Polytope` | `conv(+-e_i) in R**d has h*(z) = (1 + z)**d, L(t) = sum_(k=0..d) 2**k * C(d,k) * C(t,k)` |
| 32 | `80707f36` | `Rule` | `Ehrhart Product Law` | `L_(P x Q)(t) = L_P(t) * L_Q(t) and h* of a product follows from multiplying the Ehrhart series` |
| 33 | `c51b3c58` | `Rule` | `Ehrhart Free Sum Law` | `for lattice polytopes P and Q with the origin as relative interior lattice point, h*_(P (+) Q)(z) = h*_P(z) * h*_Q(z)` |
| 34 | `67b8e277` | `Rule` | `Ehrhart Pyramid Law` | `for a lattice pyramid over P, the h*-vector of the pyramid equals that of the base P` |
| 35 | `5a315fa4` | `Rule` | `Ehrhart Dilate Law` | `L_(mP)(t) = L_P(m*t)` |
| 36 | `64418bab` | `Rule` | `Ehrhart Unimodular Invariance` | `L_P is invariant under unimodular affine maps and under lattice translations` |
| 37 | `e6b229fd` | `Rule` | `Ehrhart Dimension Two` | `L_P(t) = A*t**2 + (B/2)*t + 1 with A the area and B the boundary lattice count (equivalent to Pick)` |
| 38 | `b47f80c7` | `Rule` | `Ehrhart Dimension Three` | `L_P(t) = V*t**3 + (S/2)*t**2 + c_1*t + 1 with V volume, S half-sum of normalized facet areas, c_1 undetermined by V and S` |
| 39 | `ea5987da` | `Rule` | `Ehrhart Gorenstein Criterion` | `h* is symmetric (h*_i = h*_(d-s-i)) iff P is Gorenstein of index s (reflexive when s = 0 after translation) (Stanley, Hibi)` |
| 40 | `b1cc179f` | `Rule` | `Reflexive Polytope Counts` | `number of reflexive polytopes up to unimodular equivalence by dimension d=1..4: 1, 16, 4319, 473800776` |
| 41 | `fa511253` | `Rule` | `Ehrhart IDP Property` | `P has the integer decomposition property if every lattice point of t*P is a sum of t lattice points of P; implies normal semigroup algebra` |
| 42 | `1b0cb95d` | `Rule` | `Ehrhart Normality Chain` | `unimodular triangulation => IDP (normal) => Cohen-Macaulay semigroup ring; converses fail in dimension >= 5` |
| 43 | `8531344e` | `Rule` | `Ehrhart Non-Negativity Of L Coefficients` | `coefficients of L_P need not be nonnegative for d >= 3 (Reeve tetrahedron r >= 13 has negative t-coefficient)` |
| 44 | `a37e378e` | `Rule` | `Ehrhart Reeve Polynomial` | `L_(T_r)(t) = (r/6)*t**3 + t**2 + (2 - r/6)*t + 1` |
| 45 | `b5046f83` | `Rule` | `Ehrhart Triangle` | `triangle conv((0,0),(a,0),(0,b)) with a,b integers has L(t) = a*b*t**2/2 + (a + b + gcd(a,b))*t/2 + 1` |
| 46 | `5dfec336` | `Rule` | `Ehrhart Simplex Of Lattice Volume` | `a lattice d-simplex with normalized volume m has h*(1) = m and h*_i in {0..m}` |
| 47 | `cda65364` | `Rule` | `Ehrhart Stapledon Inequalities` | `h*_(d) + h*_(d-1) + ... + h*_(d-i) <= h*_1 + ... + h*_(i+1) for 0 <= i <= floor((d-1)/2)` |
| 48 | `4df362b2` | `Rule` | `Ehrhart Mixed Version` | `the lattice-point count of t_1*P_1 + ... + t_k*P_k is a polynomial in t_1..t_k of total degree d (Bernstein-Kushnirenko)` |
| 49 | `fd1f8b26` | `Rule` | `Ehrhart Weighted Version` | `sum over lattice points of t*P of a polynomial f of degree m is a polynomial of degree d + m in t (Euler-Maclaurin for polytopes)` |
| 50 | `8a14c70b` | `Rule` | `Brion Theorem` | `sum_(x in P cap Z**d) exp(<x,xi>) = sum over vertices v of exp(<v,xi>) * (cone generating function of the tangent cone at v), as rational functions` |
| 51 | `64021fba` | `Rule` | `Barvinok Algorithm` | `counts lattice points of a rational polytope in fixed dimension in polynomial time by signed decomposition of cones into unimodular cones` |
| 52 | `8eea2fe8` | `Rule` | `Barvinok Cost` | `time polynomial in the input size for fixed d; the number of signed unimodular cones is O(n**(d))*(log D)**d` |
| 53 | `13f15097` | `Rule` | `Ehrhart Computation By Interpolation` | `L_P is determined by L_P(1..d) (d values besides L(0)=1) via Newton forward-difference interpolation` |
| 54 | `ac5cdb5f` | `Rule` | `Ehrhart Coefficient Formula Via Todd` | `L_P(t) = sum over faces F of P of vol(F)*t**dim(F) * (Todd/Euler-Maclaurin angle weights) (Berline-Vergne local formula)` |
| 55 | `100f2278` | `Rule` | `Ehrhart Faces Weights` | `Berline-Vergne local formula gives L_P(t) = sum_(F) alpha(F,P)*vol(F)*t**dim F with rational angle-like weights alpha invariant under symmetries and additive under tilings` |
| 56 | `554d43cf` | `Rule` | `McMullen Local Formula` | `weights depend only on the tangent cone of each face; they exist, are not unique in general for d >= 4 beyond the Berline-Vergne choice` |
| 57 | `f3ce3a61` | `Rule` | `Ehrhart Ring` | `the Ehrhart ring of an IDP polytope is the normal affine semigroup ring k[C_P cap Z**(d+1)] with Hilbert series Ehr_P(z)` |


#### P01.C03 Gauss Circle And Lattice Counts In Balls  (leaves 58..75, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 58 | `430ea7ad` | `Rule` | `Gauss Circle Problem` | `N(r) = #{(x,y) in Z**2 : x**2 + y**2 <= r**2} = pi*r**2 + E(r)` |
| 59 | `60cc84b1` | `Rule` | `Gauss Circle Error Bounds` | `E(r) = O(r**(2/3)) (Sierpinski, van der Corput); best known exponent about r**(131/208) (Huxley 2003)` |
| 60 | `06461e6e` | `Rule` | `Sum Of Two Squares Count` | `r_2(n) = 4*(d_1(n) - d_3(n)) with d_j(n) the number of divisors congruent to j mod 4 (Jacobi)` |
| 61 | `0834f112` | `Rule` | `Sum Of Four Squares Count` | `r_4(n) = 8*sum_(d \| n, 4 not dividing d) d (Jacobi)` |
| 62 | `a87069ba` | `Rule` | `Sum Of Two Squares Mean` | `sum_(n<=x) r_2(n) = pi*x + O(x**(1/3)) and the average of r_2(n) is pi` |
| 63 | `bc307c78` | `Rule` | `Dirichlet Divisor Problem` | `D(x) = sum_(n<=x) d(n) = x*log x + (2*gamma - 1)*x + Delta(x), Delta(x) = O(x**(131/416)) (Huxley), conjecture O(x**(1/4+eps))` |
| 64 | `b8f5373d` | `Rule` | `Lattice Points In A Ball` | `number of Z**d points in a radius-r ball is vol(B_d)*r**d + O(r**(d-2)) for d >= 5, and is O(r**(d-2)) tight for d >= 5; d=3 error O(r**(21/16)) (Heath-Brown), d=4 error O(r**2 log r)` |
| 65 | `af38177c` | `Rule` | `Minkowski Convex Body Theorem` | `a convex body K in R**d symmetric about the origin with vol(K) > 2**d contains a nonzero lattice point of Z**d; compact K needs vol(K) >= 2**d` |
| 66 | `e257e40d` | `Rule` | `Minkowski Lattice Version` | `for a lattice Lambda of determinant det(Lambda), symmetric convex K with vol(K) > 2**d * det(Lambda) contains a nonzero point of Lambda` |
| 67 | `cd21c05d` | `Rule` | `Minkowski Second Theorem` | `successive minima lambda_1 <= ... <= lambda_d of K with respect to Lambda satisfy (2**d / d!) * det(Lambda) <= lambda_1*...*lambda_d * vol(K) <= 2**d * det(Lambda)` |
| 68 | `7ccea9a1` | `Rule` | `Minkowski Linear Forms` | `\|L_i(x)\| <= c_i, with prod c_i >= abs(det A), has a nonzero integer solution x for a real matrix A` |
| 69 | `1116f0a2` | `Rule` | `Minkowski Dirichlet Approximation` | `for real alpha and N >= 1 there are integers p, q with 1 <= q <= N and abs(q*alpha - p) < 1/N` |
| 70 | `b0c3441b` | `Rule` | `Minkowski Hermite Constant` | `gamma_d = sup over lattices (lambda_1(Lambda)**2 / det(Lambda)**(2/d)); gamma_d <= 4/pi * Gamma(2 + d/2)**(2/d) (Minkowski)` |
| 71 | `3aaba685` | `Rule` | `Hermite Constants Known` | `gamma_1 = 1, gamma_2**2 = 4/3, gamma_3**3 = 2, gamma_4**4 = 4, gamma_5**5 = 8, gamma_6**6 = 64/3, gamma_7**7 = 64, gamma_8 = 2, gamma_24 = 4 (Korkine-Zolotarev, Blichfeldt, Cohn-Kumar)` |
| 72 | `12607390` | `Rule` | `Blichfeldt Theorem` | `a measurable set S in R**d with vol(S) > 1 contains two distinct points whose difference is in Z**d; more generally vol(S) > m gives m+1 points with pairwise integer differences` |
| 73 | `9b140bcf` | `Rule` | `Van Der Corput Convex Set Version` | `a convex body symmetric about the origin with volume > m*2**d contains at least m pairs +-x of nonzero lattice points` |
| 74 | `7464d8ff` | `Rule` | `Flatness Dimension Two` | `planar convex lattice-free bodies have lattice width at most 1 + 2/sqrt(3) = 2.1547 (Hurkens)` |
| 75 | `a8178ecb` | `Rule` | `Lenstra Algorithm` | `integer programming in fixed dimension is polynomial time via LLL basis reduction and flatness (Lenstra 1983)` |


#### P01.C04 Frobenius Coin Problem  (leaves 76..89, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 76 | `877b2706` | `Rule` | `Frobenius Number Definition` | `g(a_1..a_n) is the largest integer not representable as a nonnegative integer combination of coprime a_i` |
| 77 | `c0661b96` | `Rule` | `Frobenius Two Generators` | `g(a,b) = a*b - a - b for coprime a,b, and exactly (a-1)(b-1)/2 positive integers are not representable` |
| 78 | `318c5010` | `Rule` | `Frobenius Three Generators` | `no closed polynomial formula; Selmer-Beyer and Rodseth give continued-fraction algorithms (Euclid-like) in time O(log a_1)` |
| 79 | `5b6753b7` | `Rule` | `Frobenius Sylvester Genus` | `number of gaps of a numerical semigroup S = <a,b> is (a-1)(b-1)/2 and g = 2*(genus) - 1 for symmetric semigroups` |
| 80 | `5e546a8d` | `Rule` | `Frobenius Arithmetic Progression` | `g(a, a+d, ..., a+s*d) = (floor((a-2)/s) + 1)*a + (d-1)*(a-1) - 1 (Roberts) for gcd(a,d)=1` |
| 81 | `74ea04d6` | `Rule` | `Frobenius Bound` | `g(a_1<...<a_n) <= (a_1 - 1)*(a_n - 1) - 1 (Schur) and g <= 2*a_(n-1)*floor(a_n/n) - a_n (Erdos-Graham)` |
| 82 | `ab430d4a` | `Rule` | `Frobenius Aliasing With Ehrhart` | `the count of representations of m by (a_1..a_n) is a quasi-polynomial of degree n-1 in m, with leading term m**(n-1)/((n-1)!*prod a_i) (Popoviciu for n=2)` |
| 83 | `bb19df07` | `Rule` | `Popoviciu Formula` | `number of solutions of a*x + b*y = m in nonnegative integers is m/(a*b) - {b**(-1)*m/a} - {a**(-1)*m/b} + 1 with {.} fractional part, inverses mod a and mod b` |
| 84 | `68b3f812` | `Rule` | `Frobenius NP Hardness` | `computing g(a_1..a_n) is NP-hard for variable n (Ramirez-Alfonsin), polynomial for fixed n (Kannan, Barvinok-Woods)` |
| 85 | `bcca008f` | `Rule` | `Flatness Theorem` | `a convex body K in R**d with no interior lattice point has lattice width at most f(d); f(d) = Omega(d) and f(d) = O(d*log(d)**8) (Reis-Rothvoss), earlier O(d**(4/3)*polylog d)` |
| 86 | `bec4a916` | `Rule` | `Ehrhart Hibi Inequality` | `if h*_d > 0 then h*_1 <= h*_i for 2 <= i <= d-1 (Hibi lower bound theorem)` |
| 87 | `ac961438` | `Rule` | `Ehrhart Stanley Inequality` | `with s = deg h*, h*_0 + h*_1 + ... + h*_i <= h*_s + h*_(s-1) + ... + h*_(s-i) for 0 <= i <= floor(s/2)` |
| 88 | `d1c70c56` | `Rule` | `Ehrhart Reflexive Palindromy` | `P (translated to have the origin interior) is reflexive iff h*_i = h*_(d-i) for all i, and then L_P(t-1) = (-1)**d * L_P(-t)` |
| 89 | `6783adab` | `Rule` | `Polygon Lattice Class Counts` | `lattice polygons with exactly one interior lattice point form 16 unimodular classes (the reflexive polygons), with boundary counts B between 3 and 9` |


### Part P02 — CONVEX POLYTOPES: FACES, F-VECTORS AND EULER RELATION  (leaves 90..379)


#### P02.C01 Polytope Definitions And Face Lattice  (leaves 90..105, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 90 | `6910b3cd` | `Rule` | `H-V Representation` | `a polytope is the convex hull of finitely many points (V-polytope) equivalently a bounded intersection of finitely many halfspaces (H-polytope) (Minkowski-Weyl)` |
| 91 | `6370d525` | `Rule` | `Face Definition` | `a face of P is P intersected with a supporting hyperplane, or P itself, or the empty set; dimensions -1..d` |
| 92 | `31465f37` | `Rule` | `Faces Names` | `vertices (0-faces), edges (1-faces), ridges ((d-2)-faces), facets ((d-1)-faces)` |
| 93 | `817428b6` | `Rule` | `Face Lattice` | `faces ordered by inclusion form a graded atomic and coatomic lattice of length d+1 (Eulerian lattice)` |
| 94 | `7bfac78d` | `Rule` | `Combinatorial Equivalence` | `two polytopes are combinatorially equivalent iff their face lattices are isomorphic` |
| 95 | `8e2d450d` | `Rule` | `Polytope Duality` | `the polar polytope P* = {y : <x,y> <= 1 for all x in P} (origin interior) has the face lattice reversed; (P*)* = P` |
| 96 | `2a70f449` | `Rule` | `Dual f-vector` | `f_i(P*) = f_(d-1-i)(P)` |
| 97 | `b7afcdcb` | `Rule` | `Simple Polytope` | `every vertex lies on exactly d facets (equivalently in exactly d edges); the dual of a simplicial polytope` |
| 98 | `cafa1a8a` | `Rule` | `Simplicial Polytope` | `every facet is a simplex; every proper face is a simplex` |
| 99 | `c01ea07b` | `Rule` | `Neighbourly Polytope` | `a simplicial d-polytope is k-neighbourly if every k vertices form a face; a (floor(d/2))-neighbourly polytope is neighbourly` |
| 100 | `b81c09be` | `Rule` | `Neighbourly Property` | `a neighbourly d-polytope with d >= 4 has complete graph K_n skeleton (d=4: every pair of vertices is an edge)` |
| 101 | `9cfca4b5` | `Rule` | `Polytope Graph Steinitz` | `the graph of a 3-polytope is exactly a 3-connected planar graph (Steinitz theorem)` |
| 102 | `0ebab7cc` | `Rule` | `Balinski Theorem` | `the graph of a d-polytope is d-connected` |
| 103 | `b6a985f2` | `Rule` | `Blind-Mani Kalai Theorem` | `the graph of a simple polytope determines its face lattice (Blind-Mani, Kalai's simple proof)` |
| 104 | `c96117b4` | `Rule` | `Ziegler Universality` | `realization spaces of 4-polytopes are universal in the sense of Mnev (Richter-Gebert)` |
| 105 | `6ceaa3b6` | `Rule` | `Polytope Dimension Of Affine Hull` | `dim P = dim of its affine hull; f_(-1) = 1 (empty face) and f_d = 1 (P itself) are sometimes counted` |


#### P02.C02 Euler Relation  (leaves 106..143, 38 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 106 | `7c2f561a` | `Rule` | `Euler Polyhedron Formula` | `V - E + F = 2 for every convex 3-polytope (and every connected planar graph)` |
| 107 | `2fcbbe56` | `Rule` | `Euler-Poincare Relation` | `sum_(i=0..d-1) (-1)**i * f_i = 1 - (-1)**d for a d-polytope` |
| 108 | `9bcadad8` | `Rule` | `Euler Relation Dimension Two` | `V - E = 0 (polygon has equally many vertices and edges)` |
| 109 | `06bd442a` | `Rule` | `Euler Relation Dimension Four` | `f_0 - f_1 + f_2 - f_3 = 0` |
| 110 | `bed5dd92` | `Rule` | `Euler Relation Dimension Five` | `f_0 - f_1 + f_2 - f_3 + f_4 = 2` |
| 111 | `8d7b5df8` | `Rule` | `Euler Characteristic Sphere Boundary` | `boundary of a d-polytope is homeomorphic to S**(d-1) with Euler characteristic 1 + (-1)**(d-1)` |
| 112 | `5625b7fd` | `Rule` | `Steinitz Inequalities Three Dimensions` | `f_0 <= 2*f_2 - 4 and f_2 <= 2*f_0 - 4 for every 3-polytope; 3-polytopes exist for all (f_0,f_2) satisfying them` |
| 113 | `ab2cc337` | `Rule` | `Steinitz Edge Bounds` | `(3/2)*f_0 <= f_1 <= 3*f_0 - 6 for 3-polytopes (simple for the lower, simplicial for the upper)` |
| 114 | `68351b61` | `Rule` | `Steinitz Face Edge Bound` | `(3/2)*f_2 <= f_1 <= 3*f_2 - 6` |
| 115 | `958431d8` | `Rule` | `Three-Polytope Excluded Counts` | `there is no 3-polytope with exactly 7 edges; f_1 = 6 and 8, 9, 10, ... all occur` |
| 116 | `a80af9a7` | `Rule` | `Polytope Counts By Vertices` | `combinatorial 3-polytopes with n vertices, n=4..12: 1, 2, 7, 34, 257, 2606, 32300, 440564, 6384634 (OEIS A000944)` |
| 117 | `397e97d6` | `Rule` | `Simplicial Polytope Counts` | `simplicial 3-polytopes with n vertices, n=4..12: 1, 1, 2, 5, 14, 50, 233, 1249, 7595 (OEIS A000109)` |
| 118 | `b8d36fa0` | `Rule` | `Eberhard Theorem` | `given p_3..p_k numbers of polygonal faces with sum (6-i)*p_i = 12 there is a simple 3-polytope with those face counts after adjusting p_6` |
| 119 | `bd438519` | `Rule` | `Dimension Four Polytope Existence` | `the set of (f_0,f_1) pairs of 4-polytopes is exactly 10 <= 2*f_0 <= f_1 <= f_0*(f_0-1)/2 minus the pairs (6,12),(7,14),(8,17),(10,20) (Grunbaum)` |
| 120 | `5033d7b6` | `Rule` | `Gale Evenness Condition` | `facets of the cyclic polytope C(n,d) are exactly the d-subsets of {1..n} such that every two non-members are separated by an even number of members` |
| 121 | `501f041b` | `Rule` | `Gale Diagram` | `a d-polytope with n = d + k + 1 vertices has a Gale diagram of n points (or vectors) in R**k; faces correspond to complements whose relative interior contains the origin in their convex hull` |
| 122 | `b8117835` | `Rule` | `Polytope With d+2 Vertices` | `simplicial d-polytopes with d+2 vertices are the free sums of two simplices T_a (+) T_b with a + b = d, a,b >= 1 (floor(d/2) types)` |
| 123 | `d1911f5e` | `Rule` | `Free Sum Of Simplices` | `(T_a (+) T_b) has f_(k) vertices count a + b + 2 and facets (a+1)*(b+1)` |
| 124 | `ee402ca4` | `Rule` | `Polytope With d+2 Vertices Count` | `combinatorial types of d-polytopes with d+2 vertices number floor(d**2/4) (Grunbaum)` |
| 125 | `d24a91ac` | `Rule` | `Polytope With d+1 Vertices` | `the d-simplex is the only d-polytope with d+1 vertices` |
| 126 | `b9b75229` | `Rule` | `Polytope Prism And Pyramid` | `pyramid over a (d-1)-polytope Q has f_k = f_k(Q) + f_(k-1)(Q) for k >= 1 and f_0 = f_0(Q) + 1; prism has f_k(Q x I) = 2*f_k(Q) + f_(k-1)(Q)` |
| 127 | `47fccdd6` | `Rule` | `Product Of Polytopes` | `f-polynomial f_(P x Q)(x) = f_P(x)*f_Q(x) with f_P(x) = sum_(i) f_i x**i over proper faces and P included` |
| 128 | `b4bbca50` | `Rule` | `Bipyramid And Prism Duality` | `bipyramid over Q is dual to the prism over Q*` |
| 129 | `9c95c1d8` | `Rule` | `Truncation Of A Vertex` | `truncating a vertex of a simple d-polytope adds d-1 vertices (net) and 1 facet (the vertex figure)` |
| 130 | `b005c843` | `Rule` | `Stellar Subdivision` | `stellar subdivision of a facet adds one vertex and d-1 net facets (a facet replaced by d new facets)` |
| 131 | `57e97e67` | `Rule` | `Vertex Figure` | `the vertex figure of v in a polytope is the intersection with a hyperplane just below v; its faces correspond to faces containing v` |
| 132 | `4a093c15` | `Rule` | `Polytope Diameter Hirsch` | `the Hirsch conjecture (diameter <= f - d for polytope with f facets) is false in general (Santos 2010, counterexample with d=43, f=86, diameter >= 44)` |
| 133 | `1a8b0e64` | `Rule` | `Polynomial Hirsch Conjecture` | `diameter of a d-polytope with f facets is polynomial in f and d; best upper bound f**(log2 d + 1) (Kalai-Kleitman), improved to (f-d)**(log2 O(d/log d)) variants (Sukegawa) and O(f**(log d)) hierarchy` |
| 134 | `77ba6c35` | `Rule` | `Diameter Lower Bound Santos` | `the Santos prismatoid has diameter >= f - d + 1 for d = 43, f = 86` |
| 135 | `96603af1` | `Rule` | `Klee-Walkup Theorem` | `the Hirsch bound is true for 3-polytopes and fails for unbounded polyhedra: 4-dimensional unbounded polyhedron with 8 facets has diameter 5 > 4` |
| 136 | `32b630b5` | `Rule` | `Polytopal Realization Of Graph Theory` | `a graph is the graph of a d-polytope for each of d connectivity conditions; Steinitz needs d=3 only` |
| 137 | `17cdbea0` | `Rule` | `Valuation Euler Characteristic` | `the Euler characteristic chi(P) = 1 for a convex polytope is a valuation; the Dehn invariant is a valuation in 3D` |
| 138 | `b38a7ce1` | `Rule` | `Dehn Invariant Definition` | `D(P) = sum over edges of length(e) tensor (dihedral angle(e)/pi) in R tensor_Q (R/Qpi); invariant under scissors congruence` |
| 139 | `4dabf080` | `Rule` | `Dehn Theorem` | `a cube and a regular tetrahedron of equal volume are not scissors congruent since D(cube) = 0 and D(tetrahedron) != 0; (Hilbert's third problem)` |
| 140 | `550b626e` | `Rule` | `Sydler Theorem` | `two polyhedra in R**3 are scissors congruent iff they have equal volume and equal Dehn invariant` |
| 141 | `85dd26a1` | `Rule` | `Bolyai-Gerwien Theorem` | `any two polygons of equal area are scissors congruent (planar)` |
| 142 | `72d306a7` | `Rule` | `Cauchy Rigidity` | `convex 3-polytopes with congruent corresponding faces are congruent (Cauchy 1813)` |
| 143 | `8891891b` | `Rule` | `Alexandrov Theorem` | `every metric on S**2 of non-negative curvature is the metric of a unique convex polyhedron (possibly degenerate)` |


#### P02.C03 Euclidean Platonic And Archimedean Data  (leaves 144..179, 36 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 144 | `9c16b59b` | `Rule` | `Platonic Existence` | `exactly five convex regular polyhedra: tetrahedron {3,3}, cube {4,3}, octahedron {3,4}, dodecahedron {5,3}, icosahedron {3,5}` |
| 145 | `a8db66ec` | `Rule` | `Schlafli Symbol Condition` | `{p,q} is a convex regular polyhedron iff (p-2)*(q-2) < 4 with p,q >= 3` |
| 146 | `31e4790d` | `Rule` | `Platonic Counts` | `for {p,q}: V = 4*p/(4 - (p-2)*(q-2)), E = 2*p*q/(4 - (p-2)*(q-2)), F = 4*q/(4 - (p-2)*(q-2))` |
| 147 | `c185462a` | `Rule` | `Platonic Symmetry Orders` | `full symmetry group orders are 24 (tetrahedron, S_4), 48 (cube and octahedron, S_4 x C_2), 120 (dodecahedron and icosahedron, A_5 x C_2); rotation groups 12, 24, 60` |
| 148 | `7bac4a97` | `Rule` | `Platonic Vertex Degree And Face Sides` | `tetrahedron (3,3), cube (3 at each vertex, 4-gon faces), octahedron (4,3), dodecahedron (3,5), icosahedron (5,3), as (vertex degree q, face sides p)` |
| 149 | `3dd3cba9` | `Rule` | `Archimedean Count` | `exactly 13 Archimedean solids (vertex-transitive convex uniform polyhedra with regular faces, excluding prisms, antiprisms), plus the pseudo-rhombicuboctahedron (elongated square gyrobicupola) as the non-vertex-transitive extra` |
| 150 | `9aeffb1c` | `Rule` | `Catalan Count` | `the 13 Catalan solids are duals of Archimedean solids, face-transitive, with rhombic dodecahedron and triacontahedron among them` |
| 151 | `36eb4d5c` | `Rule` | `Prism And Antiprism Families` | `n-gonal prism has (2n, 3n, n+2) and antiprism (2n, 4n, 2n+2) for n >= 3 as (V,E,F)` |
| 152 | `2c6c12e4` | `Rule` | `Johnson Solids` | `exactly 92 convex polyhedra with regular faces that are not Platonic, Archimedean, prisms or antiprisms (Johnson 1966, Zalgaller 1969)` |
| 153 | `c415163a` | `Rule` | `Deltahedra Count` | `exactly 8 strictly convex deltahedra (equilateral triangle faces): faces 4, 6, 8, 10, 12, 14, 16, 20 (Freudenthal-van der Waerden)` |
| 154 | `321a12af` | `Rule` | `Polytope Truncation Archimedean` | `Archimedean solids come from truncation (T), rectification (R) and cantellation or omnitruncation (Wythoff construction) of Platonic solids plus snub forms` |
| 155 | `e91d3e23` | `Rule` | `Wythoff Construction` | `uniform polyhedra arise from a Wythoff symbol p\|q r with Coxeter group generated by reflections; 75 uniform polyhedra non-prismatic in total (Skilling, 75 with the great dirhombicosidodecahedron)` |
| 156 | `373c22b2` | `Rule` | `Uniform Polyhedra Count` | `75 non-prismatic uniform polyhedra (including 5 Platonic and 13 Archimedean, 4 Kepler-Poinsot) plus the two infinite families prisms and antiprisms` |
| 157 | `aeaeaa97` | `Rule` | `Kepler-Poinsot Polyhedra` | `exactly four regular star polyhedra: small stellated dodecahedron {5/2,5}, great dodecahedron {5,5/2}, great stellated dodecahedron {5/2,3}, great icosahedron {3,5/2}` |
| 158 | `bacb5c29` | `Rule` | `Kepler-Poinsot Euler Characteristic` | `chi = V - E + F equals -6 for the small stellated dodecahedron and great dodecahedron, 2 for the great stellated dodecahedron and great icosahedron` |
| 159 | `b34b5c34` | `Rule` | `Kepler-Poinsot V E F` | `small stellated dodecahedron (12,30,12), great dodecahedron (12,30,12), great stellated dodecahedron (20,30,12), great icosahedron (12,30,20)` |
| 160 | `b3d26bd7` | `Rule` | `Regular Polytopes Counts By Dimension` | `convex regular polytopes: infinitely many polygons in d=2, 5 in d=3, 6 in d=4 (including 120-cell, 600-cell and 24-cell), 3 in each d >= 5 (simplex, cube, cross-polytope)` |
| 161 | `0df80c40` | `Rule` | `Regular Polytopes 4D Data` | `{3,3,3} 5-cell (5,10,10,5), {4,3,3} tesseract (16,32,24,8), {3,3,4} 16-cell (8,24,32,16), {3,4,3} 24-cell (24,96,96,24), {5,3,3} 120-cell (600,1200,720,120), {3,3,5} 600-cell (120,720,1200,600) as (f0,f1,f2,f3)` |
| 162 | `db483a3b` | `Rule` | `Regular Polytopes 4D Symmetry Orders` | `5-cell 120, tesseract and 16-cell 384, 24-cell 1152, 120-cell and 600-cell 14400` |
| 163 | `cc845e6c` | `Rule` | `Regular Star Polytopes Four-Dimensional` | `10 Schlafli-Hess regular star 4-polytopes (Schlafli 1852, Hess 1883)` |
| 164 | `f0781aff` | `Rule` | `Exceptional Regular Dimension Four` | `24-cell is self-dual with {3,4,3} and has no analogue in other dimensions; its vertices form the D4 root system` |
| 165 | `fc987e9e` | `Rule` | `Regular Polytope Dimension Higher` | `in d >= 5 the only regular convex polytopes are the simplex, hypercube and cross-polytope (Schlafli)` |
| 166 | `b3f56e65` | `Rule` | `Hypercube Face Counts` | `f_k(cube_d) = C(d,k)*2**(d-k); total faces 3**d including itself` |
| 167 | `8c687edf` | `Rule` | `Cross-Polytope Face Counts` | `f_k(cross_d) = 2**(k+1) * C(d,k+1)` |
| 168 | `235cbd10` | `Rule` | `Simplex Face Counts` | `f_k(simplex_d) = C(d+1,k+1)` |
| 169 | `f1ef4230` | `Rule` | `Hypercube Volume And Diameter` | `unit d-cube has volume 1, long diagonal sqrt(d), circumradius sqrt(d)/2, inradius 1/2` |
| 170 | `cbdf61d8` | `Rule` | `Cross-Polytope Volume` | `the L1 unit ball of R**d has volume 2**d / d!` |
| 171 | `cb674e29` | `Rule` | `Regular Simplex Volume` | `a regular d-simplex of edge a has volume a**d * sqrt(d+1) / (d! * 2**(d/2)); circumradius a*sqrt(d/(2*(d+1)))` |
| 172 | `681dc5dc` | `Rule` | `Regular Simplex Dihedral` | `dihedral angle of the regular d-simplex is arccos(1/d)` |
| 173 | `472dade2` | `Rule` | `Simplex Centroid Distance` | `centroid-to-vertex over centroid-to-facet ratio is d for any simplex` |
| 174 | `20b5fb6d` | `Rule` | `Platonic Dihedral Angle` | `the dihedral angle theta of {p,q} satisfies sin(theta/2) = cos(pi/q)/sin(pi/p)` |
| 175 | `fdf17dd4` | `Rule` | `Cross-Polytope Dihedral Angle` | `the dihedral angle of the cross-polytope in R**d is arccos(-(d-2)/d) (90 degrees d=2, 109.47 degrees d=3, 120 degrees d=4)` |
| 176 | `16809563` | `Rule` | `Zonohedron Face Count` | `a zonohedron generated by n segments in general position (no three coplanar) has n*(n-1) faces, 2*n*(n-1) edges and n*(n-1)+2 vertices` |
| 177 | `c1e1bd99` | `Rule` | `Polytope Rational Realization` | `every 3-polytope has a realization with rational coordinates (Steinitz); in dimension 4 there are polytopes with no rational realization (Richter-Gebert)` |
| 178 | `f88c1f55` | `Rule` | `Simple Polytope Dual Counts` | `simple 3-polytopes with n faces are the duals of simplicial ones with n vertices, with the same counts 1, 1, 2, 5, 14, 50, 233` |
| 179 | `d4eaa571` | `Rule` | `Truncation Net Change` | `truncating a vertex of a simple 3-polytope adds 2 vertices, 3 edges and 1 face, preserving V - E + F` |


#### P02.C04 Platonic Solid Data Table  (leaves 180..184, 5 leaves)

| ord | key | kind | expression | (V, E, F), dual, rotation group order, faces |
|---:|:---|:---|:---|:---|
| | | | **Platonic solids** | |
| 180 | `d6c9429f` | `Row` | `tetrahedron {3,3}` | `(4, 6, 4), dual self-dual, rotation group order 12, triangles` |
| 181 | `59614279` | `Row` | `cube {4,3}` | `(8, 12, 6), dual octahedron, rotation group order 24, squares` |
| 182 | `fa0ea26d` | `Row` | `octahedron {3,4}` | `(6, 12, 8), dual cube, rotation group order 24, triangles` |
| 183 | `a3648ec1` | `Row` | `dodecahedron {5,3}` | `(20, 30, 12), dual icosahedron, rotation group order 60, pentagons` |
| 184 | `77fd6fb2` | `Row` | `icosahedron {3,5}` | `(12, 30, 20), dual dodecahedron, rotation group order 60, triangles` |


#### P02.C05 Archimedean Solid Data Table  (leaves 185..197, 13 leaves)

| ord | key | kind | expression | (V, E, F) and dual Catalan solid |
|---:|:---|:---|:---|:---|
| | | | **Truncations and rectifications** | |
| 185 | `d49cc390` | `Row` | `truncated tetrahedron 3.6.6` | `(12, 18, 8), dual triakis tetrahedron` |
| 186 | `afc1ea5a` | `Row` | `cuboctahedron 3.4.3.4` | `(12, 24, 14), dual rhombic dodecahedron` |
| 187 | `ee4cc7b5` | `Row` | `truncated cube 3.8.8` | `(24, 36, 14), dual triakis octahedron` |
| 188 | `6fcbeebc` | `Row` | `truncated octahedron 4.6.6` | `(24, 36, 14), dual tetrakis hexahedron` |
| 189 | `1234be8e` | `Row` | `icosidodecahedron 3.5.3.5` | `(30, 60, 32), dual rhombic triacontahedron` |
| 190 | `312982e2` | `Row` | `truncated dodecahedron 3.10.10` | `(60, 90, 32), dual triakis icosahedron` |
| 191 | `8ab14469` | `Row` | `truncated icosahedron 5.6.6` | `(60, 90, 32), dual pentakis dodecahedron` |
| | | | **Cantellations and omnitruncations** | |
| 192 | `05ac1db4` | `Row` | `rhombicuboctahedron 3.4.4.4` | `(24, 48, 26), dual deltoidal icositetrahedron` |
| 193 | `226c1fce` | `Row` | `truncated cuboctahedron 4.6.8` | `(48, 72, 26), dual disdyakis dodecahedron` |
| 194 | `75cf9e46` | `Row` | `rhombicosidodecahedron 3.4.5.4` | `(60, 120, 62), dual deltoidal hexecontahedron` |
| 195 | `3e8597d7` | `Row` | `truncated icosidodecahedron 4.6.10` | `(120, 180, 62), dual disdyakis triacontahedron` |
| | | | **Snub solids** | |
| 196 | `776bd98e` | `Row` | `snub cube 3.3.3.3.4` | `(24, 60, 38), dual pentagonal icositetrahedron` |
| 197 | `76089d88` | `Row` | `snub dodecahedron 3.3.3.3.5` | `(60, 150, 92), dual pentagonal hexecontahedron` |


#### P02.C06 Catalan Solid Data Table  (leaves 198..210, 13 leaves)

| ord | key | kind | expression | (V, E, F) and face type |
|---:|:---|:---|:---|:---|
| | | | **Catalan solids** | |
| 198 | `d7b529ae` | `Row` | `triakis tetrahedron (dual of truncated tetrahedron)` | `(8, 18, 12)` |
| 199 | `6880a12e` | `Row` | `rhombic dodecahedron (dual of cuboctahedron)` | `(14, 24, 12)` |
| 200 | `ed35736c` | `Row` | `triakis octahedron (dual of truncated cube)` | `(14, 36, 24)` |
| 201 | `4a8e997d` | `Row` | `tetrakis hexahedron (dual of truncated octahedron)` | `(14, 36, 24)` |
| 202 | `8bdf7487` | `Row` | `rhombic triacontahedron (dual of icosidodecahedron)` | `(32, 60, 30)` |
| 203 | `a8bfe971` | `Row` | `triakis icosahedron (dual of truncated dodecahedron)` | `(32, 90, 60)` |
| 204 | `0caf12b1` | `Row` | `pentakis dodecahedron (dual of truncated icosahedron)` | `(32, 90, 60)` |
| 205 | `bb39661e` | `Row` | `deltoidal icositetrahedron (dual of rhombicuboctahedron)` | `(26, 48, 24)` |
| 206 | `62306f9b` | `Row` | `disdyakis dodecahedron (dual of truncated cuboctahedron)` | `(26, 72, 48)` |
| 207 | `284ccad1` | `Row` | `deltoidal hexecontahedron (dual of rhombicosidodecahedron)` | `(62, 120, 60)` |
| 208 | `90185306` | `Row` | `disdyakis triacontahedron (dual of truncated icosidodecahedron)` | `(62, 180, 120)` |
| 209 | `6307dc18` | `Row` | `pentagonal icositetrahedron (dual of snub cube)` | `(38, 60, 24)` |
| 210 | `9ef2fad1` | `Row` | `pentagonal hexecontahedron (dual of snub dodecahedron)` | `(92, 150, 60)` |


#### P02.C07 Standard Polytope F-Vector Table  (leaves 211..231, 21 leaves)

| ord | key | kind | expression | (f_0, f_1, ..., f_(d-1)) |
|---:|:---|:---|:---|:---|
| | | | **Dimension 2** | |
| 211 | `057d83d8` | `Row` | `simplex Delta_2` | `(3, 3)` |
| 212 | `a5a62a7b` | `Row` | `cube [0,1]**2` | `(4, 4)` |
| 213 | `ce5236c9` | `Row` | `cross-polytope in R**2` | `(4, 4)` |
| | | | **Dimension 3** | |
| 214 | `067d856b` | `Row` | `simplex Delta_3` | `(4, 6, 4)` |
| 215 | `a4a628e8` | `Row` | `cube [0,1]**3` | `(8, 12, 6)` |
| 216 | `cd523536` | `Row` | `cross-polytope in R**3` | `(6, 12, 8)` |
| | | | **Dimension 4** | |
| 217 | `0b7d8d4a` | `Row` | `simplex Delta_4` | `(5, 10, 10, 5)` |
| 218 | `aba633ed` | `Row` | `cube [0,1]**4` | `(16, 32, 24, 8)` |
| 219 | `d05239ef` | `Row` | `cross-polytope in R**4` | `(8, 24, 32, 16)` |
| | | | **Dimension 5** | |
| 220 | `0c7d8edd` | `Row` | `simplex Delta_5` | `(6, 15, 20, 15, 6)` |
| 221 | `aaa6325a` | `Row` | `cube [0,1]**5` | `(32, 80, 80, 40, 10)` |
| 222 | `cf52385c` | `Row` | `cross-polytope in R**5` | `(10, 40, 80, 80, 32)` |
| | | | **Dimension 6** | |
| 223 | `097d8a24` | `Row` | `simplex Delta_6` | `(7, 21, 35, 35, 21, 7)` |
| 224 | `a9a630c7` | `Row` | `cube [0,1]**6` | `(64, 192, 240, 160, 60, 12)` |
| 225 | `d2523d15` | `Row` | `cross-polytope in R**6` | `(12, 60, 160, 240, 192, 64)` |
| | | | **Dimension 7** | |
| 226 | `0a7d8bb7` | `Row` | `simplex Delta_7` | `(8, 28, 56, 70, 56, 28, 8)` |
| 227 | `a8a62f34` | `Row` | `cube [0,1]**7` | `(128, 448, 672, 560, 280, 84, 14)` |
| 228 | `d1523b82` | `Row` | `cross-polytope in R**7` | `(14, 84, 280, 560, 672, 448, 128)` |
| | | | **Dimension 8** | |
| 229 | `ff7d7a66` | `Row` | `simplex Delta_8` | `(9, 36, 84, 126, 126, 84, 36, 9)` |
| 230 | `9fa62109` | `Row` | `cube [0,1]**8` | `(256, 1024, 1792, 1792, 1120, 448, 112, 16)` |
| 231 | `d452403b` | `Row` | `cross-polytope in R**8` | `(16, 112, 448, 1120, 1792, 1792, 1024, 256)` |


#### P02.C08 Cyclic Polytope F-Vector Table  (leaves 232..259, 28 leaves)

| ord | key | kind | expression | (f_0, ..., f_(d-1)) from the h-vector h_i = C(n-d-1+i, i) |
|---:|:---|:---|:---|:---|
| | | | **Cyclic polytopes in dimension 3** | |
| 232 | `445b0c12` | `Row` | `C(4,3)` | `(4, 6, 4)` |
| 233 | `6a1ee39f` | `Row` | `C(5,3)` | `(5, 9, 6)` |
| 234 | `eceee4ac` | `Row` | `C(6,3)` | `(6, 12, 8)` |
| 235 | `c3659861` | `Row` | `C(7,3)` | `(7, 15, 10)` |
| 236 | `29e91456` | `Row` | `C(8,3)` | `(8, 18, 12)` |
| 237 | `788b7a43` | `Row` | `C(9,3)` | `(9, 21, 14)` |
| 238 | `689492dd` | `Row` | `C(10,3)` | `(10, 24, 16)` |
| | | | **Cyclic polytopes in dimension 4** | |
| 239 | `821ccad0` | `Row` | `C(5,4)` | `(5, 10, 10, 5)` |
| 240 | `e4dd8ef3` | `Row` | `C(6,4)` | `(6, 15, 18, 9)` |
| 241 | `c358cc6e` | `Row` | `C(7,4)` | `(7, 21, 28, 14)` |
| 242 | `29f5e049` | `Row` | `C(8,4)` | `(8, 28, 40, 20)` |
| 243 | `809ccffc` | `Row` | `C(9,4)` | `(9, 36, 54, 27)` |
| 244 | `089c4a82` | `Row` | `C(10,4)` | `(10, 45, 70, 35)` |
| 245 | `11b0d7a7` | `Row` | `C(11,4)` | `(11, 55, 88, 44)` |
| | | | **Cyclic polytopes in dimension 5** | |
| 246 | `08e00636` | `Row` | `C(6,5)` | `(6, 15, 20, 15, 6)` |
| 247 | `9f56552b` | `Row` | `C(7,5)` | `(7, 21, 34, 30, 12)` |
| 248 | `0df7f2cc` | `Row` | `C(8,5)` | `(8, 28, 52, 50, 20)` |
| 249 | `5c9a58b9` | `Row` | `C(9,5)` | `(9, 36, 74, 75, 30)` |
| 250 | `e499d33f` | `Row` | `C(10,5)` | `(10, 45, 100, 105, 42)` |
| 251 | `75b3b3aa` | `Row` | `C(11,5)` | `(11, 55, 130, 140, 56)` |
| 252 | `6d78fd61` | `Row` | `C(12,5)` | `(12, 66, 164, 180, 72)` |
| | | | **Cyclic polytopes in dimension 6** | |
| 253 | `3f5e0cd0` | `Row` | `C(7,6)` | `(7, 21, 35, 35, 21, 7)` |
| 254 | `adf09fe7` | `Row` | `C(8,6)` | `(8, 28, 56, 68, 48, 16)` |
| 255 | `8498591a` | `Row` | `C(9,6)` | `(9, 36, 84, 117, 90, 30)` |
| 256 | `64a15884` | `Row` | `C(10,6)` | `(10, 45, 120, 185, 150, 50)` |
| 257 | `8db61809` | `Row` | `C(11,6)` | `(11, 55, 165, 275, 231, 77)` |
| 258 | `f57601e2` | `Row` | `C(12,6)` | `(12, 66, 220, 390, 336, 112)` |
| 259 | `587be4ef` | `Row` | `C(13,6)` | `(13, 78, 286, 533, 468, 156)` |


#### P02.C09 Gauss Circle Count Table  (leaves 260..284, 25 leaves)

| ord | key | kind | expression | N(r) = number of integer points with x**2+y**2 <= r**2, and pi*r**2 |
|---:|:---|:---|:---|:---|
| | | | **Radii r = 1..20** | |
| 260 | `340ca71c` | `Row` | `1` | `N = 5, pi*r**2 = 3.142, error 1.858` |
| 261 | `370cabd5` | `Row` | `2` | `N = 13, pi*r**2 = 12.566, error 0.434` |
| 262 | `360caa42` | `Row` | `3` | `N = 29, pi*r**2 = 28.274, error 0.726` |
| 263 | `310ca263` | `Row` | `4` | `N = 49, pi*r**2 = 50.265, error -1.265` |
| 264 | `300ca0d0` | `Row` | `5` | `N = 81, pi*r**2 = 78.540, error 2.460` |
| 265 | `330ca589` | `Row` | `6` | `N = 113, pi*r**2 = 113.097, error -0.097` |
| 266 | `320ca3f6` | `Row` | `7` | `N = 149, pi*r**2 = 153.938, error -4.938` |
| 267 | `3d0cb547` | `Row` | `8` | `N = 197, pi*r**2 = 201.062, error -4.062` |
| 268 | `3c0cb3b4` | `Row` | `9` | `N = 253, pi*r**2 = 254.469, error -1.469` |
| 269 | `1beb2a44` | `Row` | `10` | `N = 317, pi*r**2 = 314.159, error 2.841` |
| 270 | `1ceb2bd7` | `Row` | `11` | `N = 377, pi*r**2 = 380.133, error -3.133` |
| 271 | `1deb2d6a` | `Row` | `12` | `N = 441, pi*r**2 = 452.389, error -11.389` |
| 272 | `1eeb2efd` | `Row` | `13` | `N = 529, pi*r**2 = 530.929, error -1.929` |
| 273 | `17eb23f8` | `Row` | `14` | `N = 613, pi*r**2 = 615.752, error -2.752` |
| 274 | `18eb258b` | `Row` | `15` | `N = 709, pi*r**2 = 706.858, error 2.142` |
| 275 | `19eb271e` | `Row` | `16` | `N = 797, pi*r**2 = 804.248, error -7.248` |
| 276 | `1aeb28b1` | `Row` | `17` | `N = 901, pi*r**2 = 907.920, error -6.920` |
| 277 | `13eb1dac` | `Row` | `18` | `N = 1009, pi*r**2 = 1017.876, error -8.876` |
| 278 | `14eb1f3f` | `Row` | `19` | `N = 1129, pi*r**2 = 1134.115, error -5.115` |
| 279 | `8df2997f` | `Row` | `20` | `N = 1257, pi*r**2 = 1256.637, error 0.363` |
| | | | **Radii r = 50, 100, 200, 500, 1000** | |
| 280 | `83e140a0` | `Row` | `50` | `N = 7845, error -8.982` |
| 281 | `6733d49c` | `Row` | `100` | `N = 31417, error 1.073` |
| 282 | `c3e7575d` | `Row` | `200` | `N = 125629, error -34.706` |
| 283 | `2b98a2b0` | `Row` | `500` | `N = 785349, error -49.163` |
| 284 | `2297cac4` | `Row` | `1000` | `N = 3141549, error -43.654` |


#### P02.C10 Sum Of Two Squares Count Table  (leaves 285..325, 41 leaves)

| ord | key | kind | expression | r_2(n) (ordered signed representations) |
|---:|:---|:---|:---|:---|
| | | | **n = 0..40** | |
| 285 | `350ca8af` | `Row` | `0` | `1` |
| 286 | `340ca71c` | `Row` | `1` | `4` |
| 287 | `370cabd5` | `Row` | `2` | `4` |
| 288 | `360caa42` | `Row` | `3` | `0` |
| 289 | `310ca263` | `Row` | `4` | `4` |
| 290 | `300ca0d0` | `Row` | `5` | `8` |
| 291 | `330ca589` | `Row` | `6` | `0` |
| 292 | `320ca3f6` | `Row` | `7` | `0` |
| 293 | `3d0cb547` | `Row` | `8` | `4` |
| 294 | `3c0cb3b4` | `Row` | `9` | `4` |
| 295 | `1beb2a44` | `Row` | `10` | `8` |
| 296 | `1ceb2bd7` | `Row` | `11` | `0` |
| 297 | `1deb2d6a` | `Row` | `12` | `0` |
| 298 | `1eeb2efd` | `Row` | `13` | `8` |
| 299 | `17eb23f8` | `Row` | `14` | `0` |
| 300 | `18eb258b` | `Row` | `15` | `0` |
| 301 | `19eb271e` | `Row` | `16` | `4` |
| 302 | `1aeb28b1` | `Row` | `17` | `8` |
| 303 | `13eb1dac` | `Row` | `18` | `4` |
| 304 | `14eb1f3f` | `Row` | `19` | `0` |
| 305 | `8df2997f` | `Row` | `20` | `8` |
| 306 | `8cf297ec` | `Row` | `21` | `0` |
| 307 | `8ff29ca5` | `Row` | `22` | `0` |
| 308 | `8ef29b12` | `Row` | `23` | `0` |
| 309 | `89f29333` | `Row` | `24` | `0` |
| 310 | `88f291a0` | `Row` | `25` | `12` |
| 311 | `8bf29659` | `Row` | `26` | `8` |
| 312 | `8af294c6` | `Row` | `27` | `0` |
| 313 | `95f2a617` | `Row` | `28` | `0` |
| 314 | `94f2a484` | `Row` | `29` | `8` |
| 315 | `87f05176` | `Row` | `30` | `0` |
| 316 | `88f05309` | `Row` | `31` | `0` |
| 317 | `85f04e50` | `Row` | `32` | `4` |
| 318 | `86f04fe3` | `Row` | `33` | `0` |
| 319 | `8bf057c2` | `Row` | `34` | `8` |
| 320 | `8cf05955` | `Row` | `35` | `0` |
| 321 | `89f0549c` | `Row` | `36` | `4` |
| 322 | `8af0562f` | `Row` | `37` | `8` |
| 323 | `8ff05e0e` | `Row` | `38` | `0` |
| 324 | `90f05fa1` | `Row` | `39` | `0` |
| 325 | `89e388a9` | `Row` | `40` | `8` |


#### P02.C11 Regions Of Generic Hyperplane Arrangements  (leaves 326..355, 30 leaves)

| ord | key | kind | expression | regions = sum_(i=0..d) C(n,i) |
|---:|:---|:---|:---|:---|
| | | | **Dimension 2** | |
| 326 | `59e6f94f` | `Row` | `n = 1` | `2` |
| 327 | `5ae6fae2` | `Row` | `n = 2` | `4` |
| 328 | `5be6fc75` | `Row` | `n = 3` | `7` |
| 329 | `54e6f170` | `Row` | `n = 4` | `11` |
| 330 | `55e6f303` | `Row` | `n = 5` | `16` |
| 331 | `56e6f496` | `Row` | `n = 6` | `22` |
| 332 | `57e6f629` | `Row` | `n = 7` | `29` |
| 333 | `60e70454` | `Row` | `n = 8` | `37` |
| 334 | `61e705e7` | `Row` | `n = 9` | `46` |
| 335 | `059ac2ed` | `Row` | `n = 10` | `56` |
| | | | **Dimension 3** | |
| 336 | `59e6f94f` | `Row` | `n = 1` | `2` |
| 337 | `5ae6fae2` | `Row` | `n = 2` | `4` |
| 338 | `5be6fc75` | `Row` | `n = 3` | `8` |
| 339 | `54e6f170` | `Row` | `n = 4` | `15` |
| 340 | `55e6f303` | `Row` | `n = 5` | `26` |
| 341 | `56e6f496` | `Row` | `n = 6` | `42` |
| 342 | `57e6f629` | `Row` | `n = 7` | `64` |
| 343 | `60e70454` | `Row` | `n = 8` | `93` |
| 344 | `61e705e7` | `Row` | `n = 9` | `130` |
| 345 | `059ac2ed` | `Row` | `n = 10` | `176` |
| | | | **Dimension 4** | |
| 346 | `59e6f94f` | `Row` | `n = 1` | `2` |
| 347 | `5ae6fae2` | `Row` | `n = 2` | `4` |
| 348 | `5be6fc75` | `Row` | `n = 3` | `8` |
| 349 | `54e6f170` | `Row` | `n = 4` | `16` |
| 350 | `55e6f303` | `Row` | `n = 5` | `31` |
| 351 | `56e6f496` | `Row` | `n = 6` | `57` |
| 352 | `57e6f629` | `Row` | `n = 7` | `99` |
| 353 | `60e70454` | `Row` | `n = 8` | `163` |
| 354 | `61e705e7` | `Row` | `n = 9` | `256` |
| 355 | `059ac2ed` | `Row` | `n = 10` | `386` |


#### P02.C12 Frobenius Number Table  (leaves 356..370, 15 leaves)

| ord | key | kind | expression | g (largest non-representable integer) |
|---:|:---|:---|:---|:---|
| | | | **Two generators g = ab - a - b** | |
| 356 | `4dd33f05` | `Row` | `(2, 3)` | `1` |
| 357 | `304d6e2f` | `Row` | `(3, 4)` | `5` |
| 358 | `144f80b2` | `Row` | `(3, 5)` | `7` |
| 359 | `7a4e4f85` | `Row` | `(4, 5)` | `11` |
| 360 | `1fa75986` | `Row` | `(5, 7)` | `23` |
| 361 | `1b582725` | `Row` | `(6, 7)` | `29` |
| 362 | `8942fe49` | `Row` | `(7, 11)` | `59` |
| 363 | `15b19e26` | `Row` | `(11, 13)` | `119` |
| | | | **Three generators by direct search** | |
| 364 | `9f361ad9` | `Row` | `(3, 5, 7)` | `4` |
| 365 | `927bed17` | `Row` | `(4, 6, 9)` | `11` |
| 366 | `7c1a9efa` | `Row` | `(5, 7, 11)` | `13` |
| 367 | `44573c71` | `Row` | `(6, 9, 20)` | `43` |
| 368 | `df319419` | `Row` | `(3, 7, 10)` | `11` |
| 369 | `078c8bdd` | `Row` | `(5, 8, 13)` | `27` |
| | | | **Chicken McNugget (6,9,20)** | |
| 370 | `44573c71` | `Row` | `(6, 9, 20)` | `43 is the largest non-representable count` |


#### P02.C13 Cube Ehrhart h-star Table  (leaves 371..379, 9 leaves)

| ord | key | kind | expression | h*-vector (Eulerian numbers A(d,k)), normalized volume d! |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 371 | `24e45d21` | `Row` | `d = 1` | `[1], sum = 1` |
| 372 | `21e45868` | `Row` | `d = 2` | `[1, 1], sum = 2` |
| 373 | `22e459fb` | `Row` | `d = 3` | `[1, 4, 1], sum = 6` |
| 374 | `27e461da` | `Row` | `d = 4` | `[1, 11, 11, 1], sum = 24` |
| 375 | `28e4636d` | `Row` | `d = 5` | `[1, 26, 66, 26, 1], sum = 120` |
| 376 | `25e45eb4` | `Row` | `d = 6` | `[1, 57, 302, 302, 57, 1], sum = 720` |
| 377 | `26e46047` | `Row` | `d = 7` | `[1, 120, 1191, 2416, 1191, 120, 1], sum = 5040` |
| 378 | `1be44ef6` | `Row` | `d = 8` | `[1, 247, 4293, 15619, 15619, 4293, 247, 1], sum = 40320` |
| 379 | `1ce45089` | `Row` | `d = 9` | `[1, 502, 14608, 88234, 156190, 88234, 14608, 502, 1], sum = 362880` |


### Part P03 — POLYTOPE COMBINATORICS: DEHN-SOMMERVILLE, BOUND THEOREMS AND SPECIAL POLYTOPES  (leaves 380..463)


#### P03.C01 H-Vector And Dehn-Sommerville  (leaves 380..416, 37 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 380 | `15cd5c7b` | `Rule` | `Simplicial h-Vector Definition` | `for a simplicial d-polytope P, sum_(i=0..d) h_i * x**(d-i) = sum_(i=0..d) f_(i-1) * (x-1)**(d-i) with f_(-1) = 1` |
| 381 | `563b1d20` | `Rule` | `Simplicial h From f` | `h_k = sum_(i=0..k) (-1)**(k-i) * C(d-i, k-i) * f_(i-1)` |
| 382 | `9e0435f0` | `Rule` | `Simplicial f From h` | `f_(j-1) = sum_(i=0..j) C(d-i, j-i) * h_i` |
| 383 | `b8be9afb` | `Rule` | `Dehn-Sommerville Equations` | `h_i = h_(d-i) for 0 <= i <= d for simplicial d-polytopes (and simplicial spheres)` |
| 384 | `1c1b1b53` | `Rule` | `Dehn-Sommerville Count` | `the equations leave floor(d/2) + 1 free parameters: the f-vector of a simplicial d-polytope lies in an affine space of dimension floor(d/2)` |
| 385 | `5b8e9ab8` | `Rule` | `Dehn-Sommerville Dimension Three` | `f_1 = 3*f_0 - 6 and f_2 = 2*f_0 - 4 for simplicial 3-polytopes` |
| 386 | `10653abc` | `Rule` | `Dehn-Sommerville Dimension Four` | `f_2 = 2*f_1 - 2*f_0 and f_3 = f_1 - f_0 for simplicial 4-polytopes` |
| 387 | `741ba928` | `Rule` | `Dehn-Sommerville Simple Form` | `for a simple polytope h_i counts vertices with in-degree i with respect to a generic linear functional, and h_i = h_(d-i)` |
| 388 | `1f16c8e9` | `Rule` | `Eulerian Sphere Version` | `Dehn-Sommerville holds for Eulerian posets and for homology manifolds with Euler characteristic of the sphere; for general manifolds it picks up a term (1 - (-1)**d)*chi correction (Klee)` |
| 389 | `3688dbef` | `Rule` | `Klee Equations` | `for a simplicial (d-1)-dimensional homology manifold h_(d-i) - h_i = (-1)**i * C(d,i) * (chi - chi(S**(d-1))) for 0 <= i <= d` |
| 390 | `77c75a0e` | `Rule` | `Simplicial h-Vector Positivity` | `h_i >= 0 and in fact h_i counts the number of facets with i "backward" edges in a line shelling` |
| 391 | `40fbb525` | `Rule` | `Shellability` | `the boundary complex of every polytope is shellable (Bruggesser-Mani), which gives nonnegativity and Dehn-Sommerville` |
| 392 | `91abfefc` | `Rule` | `Kalai Rigidity` | `g_i = h_i - h_(i-1) is nonnegative for 1 <= i <= floor(d/2) (g-theorem necessary part), with g_0 = 1` |
| 393 | `5db9876f` | `Rule` | `g-Theorem` | `(h_0..h_d) is the h-vector of a simplicial d-polytope iff h symmetric, g_i >= 0 for i <= d/2 and the g-vector is an M-sequence (Billera-Lee sufficiency, Stanley necessity 1980)` |
| 394 | `65109d4f` | `Rule` | `M-Sequence Definition` | `g_0 = 1, g_(i+1) <= g_i^(<i>) where a^(<i>) is the i-th Macaulay upper pseudo-power of a` |
| 395 | `7a7f2fc5` | `Rule` | `Macaulay Representation` | `a = C(a_i,i) + C(a_(i-1),i-1) + ... + C(a_j,j) with a_i > ... > a_j >= j >= 1; then a^(<i>) = C(a_i+1,i+1) + ... + C(a_j+1,j+1)` |
| 396 | `d94f1153` | `Rule` | `Upper Bound Theorem` | `among simplicial d-polytopes with n vertices the cyclic polytope C(n,d) simultaneously maximizes every f_i (McMullen 1970)` |
| 397 | `07363af1` | `Rule` | `Upper Bound Facets` | `f_(d-1)(P) <= C(n - ceil(d/2), floor(d/2)) + C(n - floor(d/2) - 1, ceil(d/2) - 1) for any d-polytope with n vertices` |
| 398 | `308531d5` | `Rule` | `Upper Bound Facets Dimension Three` | `f_2 <= 2n - 4 and f_1 <= 3n - 6` |
| 399 | `727de0a3` | `Rule` | `Upper Bound Facets Dimension Four` | `f_3 <= n*(n-3)/2 and f_2 <= n*(n-3) for 4-polytopes with n vertices` |
| 400 | `25766907` | `Rule` | `Upper Bound Even Dimension Formula` | `for d = 2m the number of facets of C(n,d) is n/(n-m) * C(n-m,m)` |
| 401 | `5cf746e0` | `Rule` | `Upper Bound Odd Dimension Formula` | `for d = 2m+1 the number of facets of C(n,d) is 2*C(n-m-1,m)` |
| 402 | `9b58877c` | `Rule` | `Upper Bound Asymptotic` | `facets of C(n,d) grow as Theta(n**floor(d/2)), the maximum possible for n points in R**d; fixed d gives O(n**floor(d/2)) bound for every convex hull` |
| 403 | `9c1c6d87` | `Rule` | `Dual Upper Bound` | `a simple d-polytope with m facets has at most C(m - ceil(d/2), floor(d/2)) + C(m - floor(d/2) - 1, ceil(d/2) - 1) vertices` |
| 404 | `a7592d06` | `Rule` | `Lower Bound Theorem` | `a simplicial d-polytope with n vertices has f_k >= phi_k(n,d) with equality for stacked polytopes (Barnette 1971, 1973)` |
| 405 | `ef425260` | `Rule` | `Lower Bound Edges` | `f_1 >= d*n - C(d+1,2) for simplicial d-polytopes (d >= 3) with n vertices (Barnette)` |
| 406 | `ba53eac2` | `Rule` | `Lower Bound Facets` | `f_(d-1) >= (d-1)*n - (d+1)*(d-2) for simplicial d-polytopes (Barnette)` |
| 407 | `e08cad2a` | `Rule` | `Stacked Polytope` | `obtained from a d-simplex by repeatedly gluing a simplex onto a facet; has f_0 = n, f_(d-1) = (d-1)*n - (d+1)*(d-2)` |
| 408 | `5d42db43` | `Rule` | `Stacked Polytope Characterization` | `a simplicial d-polytope (d >= 3) is stacked iff its dual graph is a tree and iff equality holds in the Lower Bound Theorem for facets (Kalai)` |
| 409 | `f3535127` | `Rule` | `Stanley g-Theorem g1` | `g_1 = n - d - 1 where n is the number of vertices; g_1 = 0 iff P is a simplex` |
| 410 | `48c2a36f` | `Rule` | `Stanley Reisner Ring` | `the face ring k[Delta] of a simplicial complex Delta has Hilbert series sum_(i) f_(i-1) x**i/(1-x)**i = h(x)/(1-x)**d` |
| 411 | `e3a5e28d` | `Rule` | `Cohen-Macaulay Reisner Criterion` | `k[Delta] is Cohen-Macaulay iff reduced homology of the links of all faces vanishes below top dimension (Reisner 1976); polytope boundaries and shellable complexes satisfy it` |
| 412 | `042ab9d1` | `Rule` | `Neighbourly Polytope Existence` | `neighbourly simplicial polytopes exist for all n >= d+1 when d is even (cyclic polytopes), and also for d odd ones, but the count is huge; Shemer sewing yields exponentially many in n` |
| 413 | `57c64fcb` | `Rule` | `Cyclic Polytope Construction` | `C(n,d) = conv(gamma(t_1),...,gamma(t_n)) for the moment curve gamma(t) = (t, t**2, ..., t**d) and distinct reals t_i (combinatorial type independent of t_i)` |
| 414 | `177a8151` | `Rule` | `Cyclic Polytope Neighbourliness` | `C(n,d) is floor(d/2)-neighbourly` |
| 415 | `a6e56a74` | `Rule` | `Cyclic Polytope Edges` | `C(n,4) has all C(n,2) edges, C(n,2k) is k-neighbourly with complete (k-1)-skeleton` |
| 416 | `5fb3d973` | `Rule` | `Polytope Minimal And Maximal Types` | `among simplicial d-polytopes with n vertices the cyclic ones maximize and stacked ones minimize all face numbers` |


#### P03.C02 Polytope Zonotope And Permutahedron  (leaves 417..446, 30 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 417 | `83395c26` | `Rule` | `Zonotope Definition` | `a zonotope is a Minkowski sum of finitely many segments; equivalently an affine projection of a cube` |
| 418 | `96808963` | `Rule` | `Zonotope Faces` | `a zonotope generated by n vectors spanning R**d has faces in bijection with covectors of the vector configuration (oriented matroid)` |
| 419 | `bd5195ec` | `Rule` | `Zonotope Vertex Count` | `a zonotope Z(n,d) in general position has 2*sum_(i=0..d-1) C(n-1,i) vertices` |
| 420 | `877e83c4` | `Rule` | `Zonotope Zonotopal Tiling` | `zonotopal tilings of a 2n-gon correspond to elements of the higher Bruhat order B(n,2) (single-element extensions of the cyclic arrangement)` |
| 421 | `f7128d0b` | `Rule` | `Zonotope Rhombic Tilings Of 2n-gon` | `number of rhombus tilings of a regular 2n-gon with n(n-1)/2 rhombi is 1, 2, 8, 62, 908, 24698 for n = 2..7 (OEIS A006245)` |
| 422 | `f0b7e1a1` | `Rule` | `Permutahedron` | `Pi_n = conv of all permutations of (1..n) in R**n has dimension n-1, n! vertices, n!*(n-1)/2 edges and 2**n - 2 facets` |
| 423 | `613fbb21` | `Rule` | `Permutahedron Faces` | `the faces of Pi_n correspond to ordered set partitions of {1..n}; f_k counts ordered partitions into n-k blocks with k = 0..n-1` |
| 424 | `c582b1b7` | `Rule` | `Permutahedron Zonotope` | `Pi_n is the Minkowski sum of the segments [e_i, e_j] for i < j` |
| 425 | `e01ea8b9` | `Rule` | `Permutahedron Dimension Table` | `Pi_3 hexagon (6 vertices), Pi_4 truncated octahedron (24 vertices, 36 edges, 14 faces)` |
| 426 | `c98d6da1` | `Rule` | `Associahedron Diameter` | `the diameter of the d-dimensional associahedron is 2d - 6 for d >= 11 (Pournin 2014)` |
| 427 | `6a242f73` | `Rule` | `Associahedron Flip Graph` | `flip graph of triangulations of a convex n-gon has Catalan(n-2) vertices and degree n-3` |
| 428 | `d8242217` | `Rule` | `Cyclohedron` | `the cyclohedron W_n has C(2n-2,n-1) vertices and is the graph associahedron of the n-cycle` |
| 429 | `22cd4344` | `Rule` | `Graph Associahedron` | `for a graph G the nestohedron of tubings has vertices equal to maximal tubings; for a path of n nodes it is the associahedron and for the complete graph the permutahedron` |
| 430 | `0cd6f14a` | `Rule` | `Birkhoff Polytope` | `B_n = doubly stochastic n x n matrices, dimension (n-1)**2, n! vertices, n**2 facets for n >= 3` |
| 431 | `edefe35a` | `Rule` | `Birkhoff Theorem` | `the extreme points of B_n are the permutation matrices (Birkhoff-von Neumann)` |
| 432 | `f618e3a0` | `Rule` | `Birkhoff Volume` | `normalized volume of B_n: 1, 1, 3, 352, 4718075 for n=1..5 (OEIS A037302 starting at B_2=1)` |
| 433 | `3d659b95` | `Rule` | `Birkhoff Diameter` | `the graph of B_n has diameter 2 for n >= 4 (two permutation matrices are adjacent iff they differ by a cycle)` |
| 434 | `5584fa37` | `Rule` | `Transportation Polytope` | `nonnegative matrices with given row and column sums; vertices correspond to spanning forests of K_(m,n); nondegenerate ones have m*n - m - n + 1 dimension` |
| 435 | `1b668ea7` | `Rule` | `Marginal Polytope Counting` | `number of m x n nonnegative integer matrices with given margins is the Ehrhart quasi-polynomial of the transportation polytope` |
| 436 | `a20ed7be` | `Rule` | `Matching Polytope` | `conv of incidence vectors of matchings of G; facets for bipartite graphs described by x >= 0 and degree constraints (Birkhoff), non-bipartite adds odd-set constraints (Edmonds)` |
| 437 | `cc08fa8b` | `Rule` | `Spanning Tree Polytope` | `dimension \|E\| - 1 for connected G; vertices are the spanning trees; defined by the matroid base polytope facets (Edmonds)` |
| 438 | `da699703` | `Rule` | `Order Polytope` | `O(P) of a poset P = order-preserving maps to [0,1]; its volume is e(P)/n! (linear extensions) and Ehrhart polynomial counts order-preserving maps to {0..t} (order polynomial)` |
| 439 | `b96b0042` | `Rule` | `Chain Polytope` | `C(P) shares the volume e(P)/n! with O(P) (Stanley transfer); both have Ehrhart polynomial equal to the order polynomial in some form` |
| 440 | `02c5f989` | `Rule` | `Hypersimplex` | `Delta(k,n) = conv of 0/1 vectors with exactly k ones, dimension n-1, C(n,k) vertices, facets 2n for 2 <= k <= n-2; normalized volume is the Eulerian number A(n-1,k-1)` |
| 441 | `8bf6fbe3` | `Rule` | `Hypersimplex Volume` | `normalized volume of Delta(k,n) = A(n-1,k-1) the Eulerian number (Stanley)` |
| 442 | `b4d8336d` | `Rule` | `Fiber Polytope: Billera-Sturmfels fiber polytope of a projection of polytopes has vertices from coherent subdivisions; secondary polytope is the fiber polytope of simplex` | `point configuration` |
| 443 | `a62eef2d` | `Rule` | `Secondary Polytope` | `for n points in R**d the secondary polytope has dimension n - d - 1 and vertices indexed by regular triangulations (Gelfand-Kapranov-Zelevinsky)` |
| 444 | `c9d50696` | `Rule` | `Secondary Polytope Of Polygon` | `for n points in convex position in R**2 the secondary polytope is the associahedron of dimension n-3 with Catalan(n-2) vertices` |
| 445 | `0d3bfd9c` | `Rule` | `Lawrence Polytope` | `Lawrence extension of a polytope gives a centrally symmetric polytope with the same Gale diagram doubled; used for universality constructions` |
| 446 | `51126e77` | `Rule` | `Zonotope Hyperplane Duality` | `the zonotope Z generated by normals of a central arrangement A has faces dual to the faces of A, Z's vertices correspond to regions of A` |


#### P03.C03 Polytope Volume Formulas  (leaves 447..463, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 447 | `9f273742` | `Rule` | `Simplex Volume Determinant` | `volume of conv(v_0..v_d) = abs(det(v_1 - v_0, ..., v_d - v_0)) / d!` |
| 448 | `6aa3f84e` | `Rule` | `Polytope Volume Triangulation` | `vol(P) = sum over simplices of any triangulation of P; the sum is independent of the triangulation` |
| 449 | `af6d48be` | `Rule` | `Lasserre Recursion` | `vol(P) = (1/d) * sum over facets F of dist(0, aff F) * vol_(d-1)(F)` |
| 450 | `95e84b5c` | `Rule` | `Lawrence Volume Formula` | `for a simple polytope vol(P) = (1/d!) * sum over vertices v of (c.v + c0)**d / (prod_i (gamma_i(v)) * \|det A_v\|) (Lawrence 1991)` |
| 451 | `1a0ef682` | `Rule` | `Cayley-Menger Determinant` | `vol(simplex)**2 = ((-1)**(d+1) / (2**d * d!**2)) * det(CM) with CM the bordered (d+2) x (d+2) squared-distance matrix` |
| 452 | `0cb97693` | `Rule` | `Cayley-Menger Triangle` | `d=2: 16*A**2 = 2a**2b**2 + 2b**2c**2 + 2c**2a**2 - a**4 - b**4 - c**4 (Heron)` |
| 453 | `6f65a67d` | `Rule` | `Cayley-Menger Tetrahedron` | `288*V**2 = det(CM) for d = 3 with squared edge lengths` |
| 454 | `e6fd5da5` | `Rule` | `Hyperbolic Polytope Volumes` | `finite volume hyperbolic polytopes are rigid (Mostow-Prasad) and volumes include 2.0298832 for the regular ideal tetrahedron (Lobachevsky function 3*Lambda(pi/3))` |
| 455 | `6279920a` | `Rule` | `Polytope Monotone Path: monotone path polytope is the fiber polytope of projection P` | `segment; vertices of the normal fan relate to coherent monotone paths` |
| 456 | `44839828` | `Rule` | `Ball Cube Section` | `every central hyperplane section of the unit cube [0,1]**d (through the centre) has (d-1)-volume between 1 and sqrt(2) (Hensley, Ball)` |
| 457 | `bd924fe5` | `Rule` | `Brunn-Minkowski` | `vol(A + B)**(1/d) >= vol(A)**(1/d) + vol(B)**(1/d) for compact nonempty A and B in R**d` |
| 458 | `1cf5fd12` | `Rule` | `Isoperimetric Inequality In Plane` | `perimeter**2 >= 4*pi*area, equality for the disc` |
| 459 | `59e94121` | `Rule` | `Steiner Formula` | `vol(K + t*B) = sum_(i=0..d) C(d,i)*W_i(K)*t**i (quermassintegrals) with W_0 = vol K and W_d = vol(B)` |
| 460 | `b211957a` | `Rule` | `Mixed Volume` | `V(K_1..K_d) symmetric multilinear with vol(sum t_i K_i) = sum over i_1..i_d t_(i_1)...t_(i_d) V(K_(i_1)..K_(i_d))` |
| 461 | `3c0fcdc3` | `Rule` | `Bernstein-Kushnirenko Theorem` | `the number of isolated solutions in (C*)**d of a generic sparse polynomial system with Newton polytopes P_i equals the mixed volume MV(P_1..P_d) (normalized so MV(P,...,P) = d! vol(P))` |
| 462 | `1f2f04ac` | `Rule` | `Minkowski Sum Of Polygons` | `the Minkowski sum of convex polygons with m and n edges has at most m+n edges and can be computed in O(m+n) by merging edge sequences` |
| 463 | `3a308453` | `Rule` | `Minkowski Sum Complexity Polytopes` | `Minkowski sum of two 3-polytopes has complexity O(m*n) and vertices up to Theta(m*n) (Gritzmann-Sturmfels)` |


### Part P04 — CONVEXITY THEOREMS, COMBINATORIAL GEOMETRY AND GEOMETRIC GRAPHS  (leaves 464..539)


#### P04.C01 Classical Convexity Theorems  (leaves 464..526, 63 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 464 | `bd219ff4` | `Rule` | `Caratheodory Theorem` | `a point in conv(S), S in R**d, lies in the convex hull of at most d+1 points of S` |
| 465 | `afd7fb54` | `Rule` | `Caratheodory Conic Version` | `a point of the cone generated by S in R**d is a nonnegative combination of at most d linearly independent vectors of S` |
| 466 | `07eabad1` | `Rule` | `Steinitz Theorem Convex Hull` | `if a point lies in the interior of conv(S) then it lies in the interior of conv of at most 2d points of S` |
| 467 | `93f9398f` | `Rule` | `Radon Theorem` | `any d+2 points of R**d can be partitioned into two sets whose convex hulls intersect` |
| 468 | `f7a21f4c` | `Rule` | `Radon Point Count` | `the Radon partition of d+2 points in general position is unique` |
| 469 | `b6523ddb` | `Rule` | `Helly Theorem` | `a finite family of at least d+1 convex sets in R**d with every d+1 intersecting has a common point` |
| 470 | `2b866d37` | `Rule` | `Helly Infinite Version` | `an infinite family of compact convex sets in R**d in which every d+1 intersect has nonempty intersection` |
| 471 | `53f4984a` | `Rule` | `Helly Fractional Version` | `if at least alpha*C(n,d+1) of the (d+1)-subfamilies of n convex sets in R**d intersect then some beta(alpha,d)*n of them have a common point, beta = 1 - (1-alpha)**(1/(d+1)) (Kalai)` |
| 472 | `b2c757cb` | `Rule` | `Helly Colorful` | `if convex sets in R**d are colored with d+1 colors and every rainbow (d+1)-choice intersects then some color class has a common point (Lovasz)` |
| 473 | `545956a4` | `Rule` | `Helly Quantitative Volume` | `if every d+1 of convex sets in R**d have intersection of volume >= 1 then the whole family has intersection of volume >= c_d with c_d >= d**(-2*d) (Barany-Katchalski-Pach)` |
| 474 | `6aa19388` | `Rule` | `Helly Number` | `the Helly number of a convexity space is the smallest h such that h-wise intersection implies intersection; Z**d convexity has Helly number 2**d (Doignon)` |
| 475 | `86d2ebb5` | `Rule` | `Doignon Theorem` | `if every 2**d (or fewer) of a finite family of convex sets in R**d has an integer point in common then the whole family has (Doignon 1973, Bell, Scarf)` |
| 476 | `86b87142` | `Rule` | `Tverberg Theorem` | `any (r-1)*(d+1) + 1 points in R**d can be partitioned into r sets whose convex hulls have a common point` |
| 477 | `e50ada18` | `Rule` | `Tverberg Radon Case` | `r = 2 gives Radon d+2; for r = 3, d = 2 the bound is 7 points` |
| 478 | `e862eb50` | `Rule` | `Tverberg Optimal Bound` | `(r-1)*(d+1)+1 is tight and is the smallest number guaranteeing the partition for all point sets in general position` |
| 479 | `4a2965e7` | `Rule` | `Topological Tverberg` | `for prime powers r any continuous map of the (r-1)(d+1)-simplex to R**d identifies r points from pairwise disjoint faces (Barany-Shlosman-Szucs, Ozaydin)` |
| 480 | `d74de29d` | `Rule` | `Topological Tverberg Counterexample` | `fails for r not a prime power (Frick 2015, building on Mabillard-Wagner and Ozaydin) for d >= 3r+1` |
| 481 | `54456bd7` | `Rule` | `Tverberg Centerpoint Link` | `every set of n points in R**d has a centerpoint with depth at least n/(d+1) (Helly applied to halfspaces)` |
| 482 | `4a40cf86` | `Rule` | `Centerpoint Theorem` | `for n points in R**d there is a point such that every closed halfspace containing it contains at least ceil(n/(d+1)) of the points` |
| 483 | `ecf89f2f` | `Rule` | `Centerpoint Algorithm Plane` | `a centerpoint in the plane can be found in O(n) time (Matousek, Jadhav-Mukhopadhyay); a depth-n/3 centerpoint in the plane exists by Helly` |
| 484 | `c542a3bc` | `Rule` | `Ham Sandwich Theorem` | `d measurable sets in R**d can be simultaneously bisected by one hyperplane (Stone-Tukey)` |
| 485 | `492ded39` | `Rule` | `Ham Sandwich Algorithm Plane` | `bisecting two point sets in the plane by a line in O(n) time (Lo-Matousek-Steiger) using ham-sandwich cut via duality and prune-and-search` |
| 486 | `f6911be1` | `Rule` | `Borsuk-Ulam Theorem: any continuous map f: S**n` | `R**n has a point x with f(x) = f(-x)` |
| 487 | `b5dcb48b` | `Rule` | `Lusternik-Schnirelmann` | `S**n cannot be covered by n+1 closed sets none of which contains antipodal points` |
| 488 | `3bddde6b` | `Rule` | `Kneser Conjecture` | `the Kneser graph K(n,k) with n >= 2k has chromatic number n - 2k + 2 (Lovasz 1978)` |
| 489 | `8b6b64ad` | `Rule` | `Kneser Graph Data` | `K(5,2) is the Petersen graph with chromatic number 3; K(n,k) has C(n,k) vertices and degree C(n-k,k)` |
| 490 | `d53f4039` | `Rule` | `Erdos-Szekeres Convex Position` | `any set of C(2k-4,k-2)+1 points in general position in the plane contains k points in convex position; conjecture 2**(k-2) + 1 (proved by Suk up to 2**(k+o(k)))` |
| 491 | `56171996` | `Rule` | `Erdos-Szekeres Small Values` | `ES(3) = 3, ES(4) = 5, ES(5) = 9, ES(6) = 17 (Szekeres-Peters 2006); 17 points always contain a convex hexagon` |
| 492 | `81cee319` | `Rule` | `Happy Ending Problem` | `any 5 points in general position in the plane contain 4 in convex position; 9 points contain a convex pentagon` |
| 493 | `38a15c65` | `Rule` | `Sylvester-Gallai Theorem` | `a finite non-collinear set of points in the plane determines at least one line through exactly two of them (Kelly)` |
| 494 | `5d34db9b` | `Rule` | `Orchard Problem` | `the maximum number of 3-point lines among n points in the plane is floor(n*(n-3)/6) + 1 (Green-Tao for large n)` |
| 495 | `3f9554fe` | `Rule` | `De Bruijn-Erdos Theorem` | `n non-collinear points in the plane determine at least n distinct lines (equality for near-pencil)` |
| 496 | `23c0aef2` | `Rule` | `Beck Theorem` | `n points in the plane with at most n-k on a line determine at least c*n*k lines (Beck 1983)` |
| 497 | `05ff2a8a` | `Rule` | `Szemeredi-Trotter Theorem` | `the number of incidences of n points and m lines in the plane is O(n**(2/3)*m**(2/3) + n + m)` |
| 498 | `359bfb51` | `Rule` | `Szemeredi-Trotter Tightness` | `the bound is tight up to constants for all n, m with m in suitable ranges; lattice-based constructions achieve it` |
| 499 | `9f794189` | `Rule` | `Szemeredi-Trotter Circles Analogue` | `n points and m unit circles have O(n**(2/3)*m**(2/3) + n + m) incidences; arbitrary circles have O(n**(3/5)*m**(4/5) + n + m)  (Clarkson et al.)` |
| 500 | `19706180` | `Rule` | `Erdos Distinct Distances` | `n points in the plane determine at least c*n/sqrt(log n) distinct distances (Guth-Katz 2010: Omega(n/log n)); the lattice gives O(n/sqrt(log n))` |
| 501 | `82c183ba` | `Rule` | `Erdos Unit Distances` | `the maximum number of unit distances among n points in the plane is at least n**(1+c/log log n) and at most O(n**(4/3)) (Spencer-Szemeredi-Trotter)` |
| 502 | `a1bb990d` | `Rule` | `Erdos Unit Distance Upper Bound` | `u(n) = O(n**(4/3)) via crossing lemma; lower bound by lattice constructions n*exp(c*log n/log log n)` |
| 503 | `1b4315d4` | `Rule` | `Unit Distances High Dimensions` | `in R**3 unit distances are O(n**(3/2)) bounded (Kaplan-Matousek-Safernova-Sharir) with lower bound n**(4/3) log log n` |
| 504 | `e5903836` | `Rule` | `Erdos-Anning Theorem` | `an infinite set of points with all mutual distances integers must be collinear` |
| 505 | `deb69969` | `Rule` | `Moser Worm And Kakeya` | `Kakeya set needle in plane rotated through 360 degrees has area arbitrarily small (Besicovitch) and Hausdorff dimension 2 in the plane (Davies)` |
| 506 | `0fdaf7c4` | `Rule` | `Art Gallery Theorem` | `floor(n/3) guards are always sufficient and sometimes necessary to guard a simple polygon with n vertices (Chvatal, Fisk proof)` |
| 507 | `c235189b` | `Rule` | `Art Gallery Fisk Proof` | `triangulate the polygon, 3-colour the vertices of the triangulation and pick the least frequent colour class (size at most floor(n/3))` |
| 508 | `e59665d3` | `Rule` | `Art Gallery Orthogonal` | `floor(n/4) guards for orthogonal polygons with n vertices (Kahn-Klawe-Kleitman)` |
| 509 | `ed8fb01e` | `Rule` | `Art Gallery Hardness` | `minimum guards for a simple polygon is NP-hard and in fact existential theory of the reals complete (Abrahamsen-Adamaszek-Miltzow)` |
| 510 | `c0bc0abb` | `Rule` | `Polygon Triangulation Count` | `number of triangulations of a convex n-gon is the Catalan number C_(n-2): 1, 2, 5, 14, 42, 132 for n = 4..9` |
| 511 | `fa43bad8` | `Rule` | `Polygon Triangulation Diagonals` | `any triangulation of an n-gon uses n-3 diagonals and has n-2 triangles` |
| 512 | `20b54c91` | `Rule` | `Polygon Triangulation Algorithm` | `simple polygon triangulation in O(n) time (Chazelle 1991); practical ear-clipping runs in O(n**2) and sweep-line monotone partition in O(n log n)` |
| 513 | `2c6fcabc` | `Rule` | `Two Ears Theorem` | `every simple polygon with n >= 4 vertices has at least two non-overlapping ears (Meisters)` |
| 514 | `6bdfea76` | `Rule` | `Rectilinear Crossing Number` | `cr-bar(K_n) for n = 5..12: 1, 3, 9, 19, 36, 62, 102, 153 (Aichholzer et al.); n = 5 gives 1, n = 6 gives 3` |
| 515 | `6538f7fb` | `Rule` | `Crossing Number Of Complete Graph Guess` | `Hill conjecture cr(K_n) = (1/4)*floor(n/2)*floor((n-1)/2)*floor((n-2)/2)*floor((n-3)/2), known for n <= 12` |
| 516 | `851d91e7` | `Rule` | `Crossing Number Of Bipartite` | `Zarankiewicz conjecture cr(K_(m,n)) = floor(m/2)*floor((m-1)/2)*floor(n/2)*floor((n-1)/2), proven for min(m,n) <= 6 and for K_(7,7..10)` |
| 517 | `d1281833` | `Rule` | `Crossing Lemma` | `a graph with n vertices and e >= 4n edges has cr(G) >= e**3/(64*n**2) (Ajtai-Chvatal-Newborn-Szemeredi, Leighton); best constant e**3/(29*n**2) (Pach-Toth, Ackerman: 1/29 for e >= 6.95n)` |
| 518 | `d5c54f1a` | `Rule` | `Crossing Lemma Simple Corollary` | `cr(G) >= e - 3n + 6 for simple planar-excess counts; the base inequality of the lemma` |
| 519 | `c9e706dd` | `Rule` | `Thrackle Conjecture` | `a graph drawable with every pair of edges meeting exactly once has at most as many edges as vertices (Conway thrackle conjecture); known for e <= 1.4n` |
| 520 | `9c5ab822` | `Rule` | `Planar Point Set Triangulation Counts` | `maximum number of triangulations of n points is at most 30**n (Sharir-Sheffer) and at least Omega(8.65**n) (Dumitrescu et al.); a convex n-gon has Catalan(n-2) ~ 4**n` |
| 521 | `77f4999c` | `Rule` | `Minimal Triangulation Lengths` | `the minimum weight triangulation of a point set is NP-hard (Mulzer-Rote) and approximable but exactly solved by DP for convex polygons in O(n**3)` |
| 522 | `3af0ac03` | `Rule` | `Fary Theorem` | `every simple planar graph has a straight-line planar embedding; grid size O(n)xO(n) suffices (de Fraysseix-Pach-Pollack, Schnyder)` |
| 523 | `8f5b3e54` | `Rule` | `Schnyder Embedding` | `Schnyder woods give a planar straight-line embedding in an (n-2) x (n-2) grid in linear time` |
| 524 | `c433d6b9` | `Rule` | `Koebe-Andreev-Thurston` | `every planar graph is the contact graph of interior-disjoint discs (circle packing theorem), unique up to Mobius transformations for triangulations` |
| 525 | `4ba54971` | `Rule` | `Circle Packing Rigidity` | `a triangulation of the sphere has a unique circle packing up to Mobius maps (Thurston, Rodin-Sullivan convergence to Riemann map)` |
| 526 | `12f5b7b2` | `Rule` | `Tutte Embedding` | `the barycentric embedding of a 3-connected planar graph with outer face fixed convexly is planar, found by solving a linear system (Tutte 1963)` |


#### P04.C02 Rigidity Theory  (leaves 527..533, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 527 | `d78a860e` | `Rule` | `Laman Theorem` | `a graph with n >= 2 vertices is generically minimally rigid in the plane iff it has 2n - 3 edges and every k-vertex subgraph has at most 2k - 3 edges` |
| 528 | `2f51e3ac` | `Rule` | `Rigidity Generic Maxwell Count` | `a generically rigid framework in R**d on n >= d vertices needs at least d*n - C(d+1,2) edges` |
| 529 | `1c7c34e0` | `Rule` | `Cauchy Arm Lemma` | `bending a convex polygon chain to increase the angles between consecutive edges strictly increases the closing distance (used for convex polyhedra rigidity)` |
| 530 | `438ce707` | `Rule` | `Dehn Infinitesimal Rigidity` | `convex polyhedra are infinitesimally rigid (Dehn 1916)` |
| 531 | `3754f6cd` | `Rule` | `Bricard Octahedra` | `flexible octahedra exist (Bricard types); Connelly constructed a flexible non-convex 3D polyhedron; Bellows conjecture: the volume of a flexible polyhedron is constant (Sabitov, Connelly-Sabitov-Walz)` |
| 532 | `036d2ba7` | `Rule` | `Carpenter Rule Theorem` | `a simple planar polygonal chain can be straightened by continuous motion without self-intersection (Connelly-Demaine-Rote)` |
| 533 | `fbaa00d3` | `Rule` | `Maxwell-Cremona Correspondence` | `planar frameworks equilibrium stresses correspond to polyhedral liftings of the plane graph` |


#### P04.C03 Unit Disk Graphs And Packings  (leaves 534..539, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 534 | `c34c341e` | `Rule` | `Unit Disk Graph` | `vertices are points in the plane, edges join pairs at distance at most 1; recognition is existential-theory-of-the-reals complete` |
| 535 | `1c3f9758` | `Rule` | `Planar Separator Theorem` | `every planar graph with n vertices has a separator of size at most sqrt(8*n) splitting into parts of at most 2n/3 vertices (Lipton-Tarjan)` |
| 536 | `3ac84f07` | `Rule` | `Geometric Separator Theorem` | `for n disjoint balls in R**d with ply k there is a sphere separator intersecting O(k**(1/d)*n**(1-1/d)) balls (Miller-Teng-Thurston-Vavasis)` |
| 537 | `41999189` | `Rule` | `Delaunay Spanner Constant` | `the Delaunay triangulation has stretch factor at most 1.998 (Xia) and at least 1.5846 (Xia-Zhang)` |
| 538 | `c844610b` | `Rule` | `Euclidean MST Subgraph` | `the minimum spanning tree is a subgraph of the Delaunay triangulation; EMST in the plane in O(n log n)` |
| 539 | `907711f2` | `Rule` | `Gabriel Graph Hierarchy` | `nearest neighbor graph in relative neighbourhood graph in Gabriel graph in Delaunay triangulation, EMST in RNG` |


### Part P05 — PACKINGS, KISSING NUMBERS, LATTICES AND TILINGS  (leaves 540..610)


#### P05.C01 Sphere Packing And Kissing Numbers  (leaves 540..576, 37 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 540 | `aec89fe9` | `Rule` | `Packing Density Definition` | `delta_d = sup over packings of (volume of spheres)/(volume of space)` |
| 541 | `30ceb4bb` | `Rule` | `Sphere Packing Dimension One` | `delta_1 = 1 (intervals tile the line)` |
| 542 | `f00c14dd` | `Rule` | `Thue Theorem` | `delta_2 = pi/sqrt(12) = 0.9069 for equal discs in the plane, attained by the hexagonal lattice (Thue 1890, Fejes Toth 1940)` |
| 543 | `4af01e1a` | `Rule` | `Kepler Conjecture` | `delta_3 = pi/sqrt(18) = 0.7405 attained by fcc and hcp packings (Hales 1998, formal proof Flyspeck 2014)` |
| 544 | `b44b5051` | `Rule` | `Viazovska Theorem` | `delta_8 = pi**4/384 = 0.2537 attained by the E8 lattice (Viazovska 2016)` |
| 545 | `3da7b0b7` | `Rule` | `Cohn-Kumar-Miller-Radchenko-Viazovska` | `delta_24 = pi**12/12! = 0.001930 attained by the Leech lattice (2016)` |
| 546 | `3ff40eb8` | `Rule` | `Densest Lattice Packing Known Dimensions` | `lattice packing optimal in d = 1..8 and d = 24 (Korkine-Zolotarev, Blichfeldt, Cohn-Kumar): A_2, A_3 = D_3, D_4, D_5, E_6, E_7, E_8, Leech` |
| 547 | `aae162a8` | `Rule` | `Packing Density Dimension Table` | `delta_2 = 0.9069, delta_3 = 0.7405, delta_4 >= 0.6169 (D_4, pi**2/16), delta_5 >= 0.4653 (D_5), delta_6 >= 0.3729 (E_6), delta_7 >= 0.2953 (E_7), delta_8 = 0.2537` |
| 548 | `1d04f30c` | `Rule` | `Center Density` | `delta = (center density) * vol(B_d); D_4 center density 1/8, E_8 center density 1/16, Leech center density 1` |
| 549 | `78ae4136` | `Rule` | `Ball Volume` | `vol(B_d) = pi**(d/2)/Gamma(d/2 + 1); d = 2..8: pi, 4*pi/3, pi**2/2, 8*pi**2/15, pi**3/6, 16*pi**3/105, pi**4/24` |
| 550 | `55f3477a` | `Rule` | `Minkowski-Hlawka Bound` | `delta_d >= zeta(d)/2**(d-1) for lattice packings exists (Hlawka 1943); improved by Ball to (d-1)*zeta(d)/2**(d-1) and Venkatesh to c*d*log log d/2**d` |
| 551 | `e360acb9` | `Rule` | `Kabatiansky-Levenshtein Bound` | `delta_d <= 2**(-0.599*d*(1+o(1))); Cohn-Elkies LP bound gives delta_8 and delta_24 exactly` |
| 552 | `8610dd9c` | `Rule` | `Cohn-Elkies Linear Program` | `if f radial Schwartz with f(0) = hat f(0) > 0, f(x) <= 0 for abs(x) >= r and hat f >= 0 then delta_d <= vol(B_(d))*(r/2)**d` |
| 553 | `5f69c841` | `Rule` | `Voronoi Lattice Cell` | `the Voronoi cell of a lattice point has at most 2*(2**d - 1) facets, and exactly that many for generic lattices (parallelohedron)` |
| 554 | `36418caa` | `Rule` | `Parallelohedron Count` | `Voronoi cells of lattices: d=2 hexagon or rectangle, d=3 five types (cube, hexagonal prism, rhombic dodecahedron, elongated dodecahedron, truncated octahedron) (Fedorov), d=4 52 combinatorial types (Delaunay-Sandier)` |
| 555 | `3f2621b0` | `Rule` | `Fedorov Parallelohedra` | `five three-dimensional parallelohedra: cube, hexagonal prism, rhombic dodecahedron, elongated dodecahedron, truncated octahedron` |
| 556 | `2759ded5` | `Rule` | `Voronoi Conjecture` | `every parallelohedron is an affine image of a Voronoi cell of a lattice (proved for primitive ones by Voronoi, true for d<=5 by Delaunay, Ordine, Zhitomirskii, Dutour-Sikiric, Garber)` |
| 557 | `1e15c875` | `Rule` | `Kissing Number Definition` | `tau_d = maximum number of non-overlapping unit balls tangent to a central unit ball` |
| 558 | `220f1dfb` | `Rule` | `Kissing Number Known` | `tau_1 = 2, tau_2 = 6, tau_3 = 12 (Schutte-van der Waerden 1953), tau_4 = 24 (Musin 2003), tau_8 = 240 (Odlyzko-Sloane, Levenshtein), tau_24 = 196560` |
| 559 | `3db2b9e0` | `Rule` | `Kissing Number Table` | `d = 1..24 best known: 2, 6, 12, 24, 40, 72, 126, 240, 306, 500, 582, 840, 1154, 1606, 2564, 4320, 5346, 7398, 10668, 17400, 27720, 49896, 93150, 196560 (lower bounds except d = 1,2,3,4,8,24)` |
| 560 | `a6d21451` | `Rule` | `Kissing Number Upper Bounds` | `tau_5 <= 44, tau_6 <= 78, tau_7 <= 134, tau_9 <= 363, tau_10 <= 553 (Delsarte LP and semidefinite bounds)` |
| 561 | `f360bbc3` | `Rule` | `Kissing Number Dimension 3 Gap` | `the 12 spheres around a central sphere in R**3 do not touch each other and leave room (the Newton-Gregory problem resolved: cannot add a 13th)` |
| 562 | `0457eac1` | `Rule` | `Kissing Number E8 Lattice` | `the 240 minimal vectors of E8: 112 of the form (+-1,+-1,0^6) and 128 of the form (+-1/2)^8 with even number of minus signs` |
| 563 | `92a9ed52` | `Rule` | `Leech Lattice Kissing` | `196560 minimal vectors of norm 4: 1104 of shape (+-2,+-2,0^22)/sqrt8, 97152 of shape (+-1^8,0^16) with Golay code support, 98304 of shape (-3,+-1^23)` |
| 564 | `2ede2e8e` | `Rule` | `Kissing Number Asymptotics` | `tau_d >= 2**(0.2075*d*(1+o(1))) (Wyner); tau_d <= 2**(0.401*d*(1+o(1))) (Kabatiansky-Levenshtein)` |
| 565 | `0971fbaa` | `Rule` | `Lattice Kissing In Dimension` | `lattice kissing numbers dimension 1..8: 2, 6, 12, 24, 40, 72, 126, 240 attained by A_1, A_2, A_3, D_4, D_5, E_6, E_7, E_8` |
| 566 | `ee72d8a5` | `Rule` | `Root Lattice Data` | `A_n has n(n+1) minimal vectors, D_n has 2n(n-1), E_6 has 72, E_7 has 126, E_8 has 240 roots` |
| 567 | `2a3038b9` | `Rule` | `Lattice Determinants: det of Gram matrix: A_n` | `n+1, D_n -> 4, E_6 -> 3, E_7 -> 2, E_8 -> 1` |
| 568 | `ecf99d12` | `Rule` | `Lattice Theta Series` | `Theta_L(q) = sum_(x in L) q**(x.x/2); E8 theta series = E_4(q) = 1 + 240 sum sigma_3(n) q**n; Leech theta = E_12 - 65520/691 * Delta` |
| 569 | `029780aa` | `Rule` | `E8 Theta Coefficients` | `1, 240, 2160, 6720, 17520, 30240, 60480 (240*sigma_3(n) for n=1..6)` |
| 570 | `d275d468` | `Rule` | `Leech Theta Coefficients` | `1, 0, 196560, 16773120, 398034000 (no vectors of norm 2)` |
| 571 | `2af148ec` | `Rule` | `Niemeier Lattices` | `exactly 24 even unimodular lattices of rank 24, the Leech lattice being the unique one with no roots (Niemeier 1973)` |
| 572 | `51faa6ad` | `Rule` | `Unimodular Lattice Counts` | `even unimodular lattices exist only for d = 0 mod 8: 1 in dimension 8 (E8), 2 in dimension 16 (E8**2 and D16+), 24 in dimension 24, more than 10**7 in dimension 32 (King, Serre mass)` |
| 573 | `456f51c7` | `Rule` | `Lattice Packing Algorithm Hardness` | `shortest vector problem in lattices is NP-hard under randomised reductions (Ajtai, Micciancio) for L2 norm` |
| 574 | `798f25df` | `Rule` | `Covering Problem` | `covering density theta_d = inf (total ball volume)/(space volume); theta_2 = 2*pi/sqrt(27) = 1.2092 (Kershner), theta_3 lattice best A_3* (bcc) 1.4635` |
| 575 | `5ee8996c` | `Rule` | `Covering Density Dimension Three` | `best lattice covering in R**3 is the body-centred cubic lattice A_3* with density 5*sqrt(5)*pi/24 = 1.4635 (Bambah)` |
| 576 | `d677157b` | `Rule` | `Thinnest Covering Low Dimension` | `thinnest lattice coverings are known for d = 1..5: A_d* for d <= 5 (Ryshkov-Baranovskii, Schurmann-Vallentin)` |


#### P05.C02 Tilings And Aperiodicity  (leaves 577..610, 34 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 577 | `a6631f6b` | `Rule` | `Regular Tilings Of The Plane` | `exactly three regular tilings by one regular polygon: triangles {3,6}, squares {4,4}, hexagons {6,3}` |
| 578 | `2744025b` | `Rule` | `Semiregular Tilings` | `exactly eight semiregular (Archimedean, vertex-uniform) plane tilings by regular polygons: 3.3.3.3.6, 3.3.3.4.4, 3.3.4.3.4, 3.4.6.4, 3.6.3.6, 3.12.12, 4.6.12, 4.8.8` |
| 579 | `2b5537f1` | `Rule` | `Vertex Configuration Angle Sum` | `regular polygons at a vertex of a plane tiling have interior angles summing to 360 degrees; 21 combinations exist of which 11 give uniform tilings` |
| 580 | `a92992a0` | `Rule` | `Uniform Tilings Count` | `11 uniform tilings of the Euclidean plane by regular polygons (3 regular, 8 semiregular)` |
| 581 | `4815b006` | `Rule` | `Hyperbolic Regular Tilings` | `{p,q} with (p-2)*(q-2) > 4 tiles the hyperbolic plane; {7,3} and {3,7}, {4,5}, {5,4}, {3,8}, {8,3}` |
| 582 | `308988f9` | `Rule` | `Triangle Group Condition` | `the triangle group (p,q,r) is spherical if 1/p+1/q+1/r > 1, Euclidean if = 1 and hyperbolic if < 1` |
| 583 | `5476b973` | `Rule` | `Euclidean Triangle Groups` | `the three Euclidean triangle groups (2,3,6), (2,4,4), (3,3,3)` |
| 584 | `81862f7f` | `Rule` | `Monohedral Convex Polygon Tilings` | `every triangle and every quadrilateral tiles the plane; there are exactly 15 families of convex pentagons that tile (Rao 2017 completes classification, last found 2015 by Mann-McLoud-Von Derau)` |
| 585 | `e314f45a` | `Rule` | `Convex Hexagon Tilings` | `exactly three types of convex hexagons tile the plane (Reinhardt 1918, Vaughan 1978)` |
| 586 | `ab744440` | `Rule` | `Convex Polygon Tile Bound` | `no convex polygon with 7 or more sides tiles the plane monohedrally` |
| 587 | `8817177f` | `Rule` | `Wang Tiles` | `a Wang tile set tiles the plane iff there is a tiling; the tiling problem is undecidable (Berger 1966)` |
| 588 | `af3b3651` | `Rule` | `Wang Tiles Aperiodic Minimum` | `the smallest known aperiodic Wang tile set has 11 tiles on 4 colours (Jeandel-Rao 2015)` |
| 589 | `cc2a9935` | `Rule` | `Penrose Tilings` | `aperiodic tilings with kites and darts or two rhombi (thin 36 degrees and thick 72 degrees); ratio of thick to thin tiles tends to the golden ratio phi = 1.618` |
| 590 | `cf74506e` | `Rule` | `Penrose Properties` | `Penrose tilings have five-fold symmetry in diffraction, are repetitive, quasi-periodic and obtained by inflation with factor phi or by cut-and-project from Z**5` |
| 591 | `7f8c6a8d` | `Rule` | `Einstein Hat Tile` | `the hat polykite (13-sided) is a single aperiodic monotile (Smith-Myers-Kaplan-Goodman-Strauss 2023); the spectre tile is a strictly chiral aperiodic monotile` |
| 592 | `34d493d9` | `Rule` | `Cut And Project` | `quasicrystal from lattice L in R**(m+n) projected to the physical space using a window W in the internal space; density = vol(W)/det(L)` |
| 593 | `18b79d3f` | `Rule` | `Chair Tiling And Substitution` | `substitution tilings with Pisot inflation factor have pure point diffraction spectrum (Pisot substitution conjecture open in dimension > 1)` |
| 594 | `3318c01a` | `Rule` | `Fibonacci Tiling: one-dimensional quasicrystal from the substitution a` | `ab, b -> a, with letter frequencies 1/phi and 1/phi**2` |
| 595 | `f466bf89` | `Rule` | `Wallpaper Groups` | `exactly 17 crystallographic plane groups (Fedorov 1891, Polya 1924)` |
| 596 | `0705700e` | `Rule` | `Frieze Groups` | `exactly 7 discrete groups of isometries of the plane with translations in one direction only` |
| 597 | `a7aaf71a` | `Rule` | `Crystallographic Restriction` | `a lattice rotation has order 1, 2, 3, 4 or 6 in the plane (and 1,2,3,4,6 in 3D); in dimension d the allowed orders n satisfy phi(n) <= d` |
| 598 | `4855acad` | `Rule` | `Space Groups` | `exactly 230 crystallographic space groups in 3D (219 up to orientation-preserving affine conjugacy, 230 counting enantiomorphic pairs)` |
| 599 | `119c97a2` | `Rule` | `Crystallographic Group Counts By Dimension` | `2, 17, 219 (230), 4783 (4894 with chiral pairs), 222018 (222097), 28927922 for dimensions 1..6 (Bieberbach finiteness; Brown-Bulow-Neubuser-Wondratschek-Zassenhaus; Plesken-Schulz)` |
| 600 | `1aa8c96a` | `Rule` | `Bravais Lattices` | `5 in 2D (oblique, rectangular, centred rectangular, hexagonal, square) and 14 in 3D` |
| 601 | `a3353241` | `Rule` | `Point Groups` | `10 crystallographic point groups in 2D, 32 in 3D` |
| 602 | `c4545f0a` | `Rule` | `Bieberbach Theorem` | `a crystallographic group has a finite-index translation subgroup Z**d, finitely many isomorphism classes in each dimension (Bieberbach 1911)` |
| 603 | `5b3a4136` | `Rule` | `Space Filling Polyhedra` | `the cube, truncated octahedron (Kelvin), rhombic dodecahedron, hexagonal prism, elongated dodecahedron tile R**3; regular tetrahedra do not tile (Aristotle error)` |
| 604 | `4e7eb4fa` | `Rule` | `Tetrahedron Packing Density` | `regular tetrahedra pack with density at least 4000/4671 = 0.856347 (Chen-Engel-Glotzer 2010), upper bound 1 - 2.6e-25` |
| 605 | `9d56d765` | `Rule` | `Ellipsoid And Cube Packing` | `unit cubes pack with density 1; superball and ellipsoid packings reach 0.7707 (Donev-Stillinger-Chaikin-Torquato)` |
| 606 | `3563a81d` | `Rule` | `Circle Packing In A Square` | `the n-circle packing optimum is known for n <= 30 and n = 36 (Graham-Lubachevsky, Nurmela-Ostergard)` |
| 607 | `95d05789` | `Rule` | `Square Packing In Square` | `s(n) = side of smallest square containing n unit squares: s(2) = s(3) = s(4) = 2, s(5) = 2 + 1/sqrt(2) = 2.7071, s(10) = 3 + 1/sqrt(2) = 3.7071 (Stenlund)` |
| 608 | `265aff87` | `Rule` | `Tammes Problem` | `place n points on S**2 to maximize minimal distance; optimal known for n <= 14 and n = 24; n=12 is the icosahedron` |
| 609 | `1b656b0a` | `Rule` | `Thomson Problem` | `minimum Coulomb energy of n electrons on S**2; E(2) = 0.5, E(3) = 1.7321, E(4) = 3.6742, E(5) = 6.4747, E(6) = 9.9853, E(12) = 49.165` |
| 610 | `20422fb9` | `Rule` | `Coxeter Cube Packing` | `Keller's conjecture (every cube tiling has a pair of cubes sharing a complete facet) is true iff d <= 7 (Mackey 2002, Lagarias-Shor false for d >= 10, Corradi-Szabo)` |


### Part P06 — ARRANGEMENTS, VORONOI, DELAUNAY AND CONVEX HULL COMPLEXITY  (leaves 611..705)


#### P06.C01 Hyperplane And Line Arrangements  (leaves 611..630, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 611 | `691c1026` | `Rule` | `Arrangement Definition` | `a hyperplane arrangement A is a finite set of affine hyperplanes in R**d; faces are the connected pieces of the strata, regions (chambers) the d-dimensional faces` |
| 612 | `662d7105` | `Rule` | `Arrangement Lines Count` | `n lines in general position in the plane give C(n,2) vertices, n**2 edges, 1 + n + C(n,2) regions (faces)` |
| 613 | `f0f62a02` | `Rule` | `Arrangement Generic Region Formula` | `n hyperplanes in general position in R**d give sum_(i=0..d) C(n,i) regions (Steiner, Schlafli)` |
| 614 | `0b6f045d` | `Rule` | `Arrangement Bounded Regions` | `n generic hyperplanes in R**d have C(n-1,d) bounded regions` |
| 615 | `397c5ec9` | `Rule` | `Arrangement Face Count` | `n generic hyperplanes in R**d have f_k = C(n,d-k) * sum_(i=0..k) C(n-d+k,i) k-faces` |
| 616 | `816656eb` | `Rule` | `Arrangement Max Faces` | `the maximum number of k-faces of n hyperplanes in R**d is attained by general position (Buck)` |
| 617 | `e494bae7` | `Rule` | `Arrangement Complexity Total` | `the complexity (total number of faces) of an arrangement of n hyperplanes in R**d is O(n**d), computed in O(n**d) time (Edelsbrunner-O'Rourke-Seidel)` |
| 618 | `ca534f59` | `Rule` | `Zone Theorem` | `the total complexity of all faces of an arrangement of n hyperplanes in R**d meeting a given hyperplane is O(n**(d-1)) (Edelsbrunner-Seidel-Sharir)` |
| 619 | `4fdf2a58` | `Rule` | `Levels In Arrangements` | `the complexity of the (<= k)-level of n lines is O(n*k) (Clarkson-Shor) and the exact k-level of n lines is O(n*k**(1/3)) (Dey 1998)` |
| 620 | `45cc7472` | `Rule` | `k-Level Lower Bound` | `the complexity of the k-level of n lines can be Omega(n*exp(sqrt(log k))) (Toth, Nivasch)` |
| 621 | `add2db82` | `Rule` | `k-Set Problem` | `the number of k-sets of n points in the plane is O(n*k**(1/3)) and Omega(n*exp(c*sqrt(log k)))` |
| 622 | `f826fa37` | `Rule` | `Davenport-Schinzel Sequences` | `lambda_s(n) is the maximum length of an (n,s)-DS sequence; lambda_1(n) = n, lambda_2(n) = 2n - 1, lambda_3(n) = Theta(n*alpha(n)) (Hart-Sharir)` |
| 623 | `9043e3a0` | `Rule` | `DS Sequence Bounds` | `lambda_s(n) is nearly linear: Theta(n*alpha(n)) for s=3 and n*2**(alpha(n)**t) forms for s >= 4 (Agarwal-Sharir-Shor, Nivasch)` |
| 624 | `aa85f828` | `Rule` | `Lower Envelope Segments` | `the lower envelope of n segments in the plane has complexity Theta(n*alpha(n)) (Wiernik-Sharir)` |
| 625 | `946fcae7` | `Rule` | `Lower Envelope Surfaces Triangles` | `the lower envelope of n triangles in R**3 has complexity O(n**2*alpha(n)) and Omega(n**2*alpha(n)) (Sharir et al.)` |
| 626 | `9c7dcfef` | `Rule` | `Arrangement Of Circles` | `n circles in the plane have at most n*(n-1) + 2 faces (vertices up to n*(n-1)) with equality when all pairs cross twice` |
| 627 | `c4426e1e` | `Rule` | `Arrangement Stretchability` | `not every pseudoline arrangement is stretchable (Pappus-type configurations; Ringel's non-Pappus; Shor proved stretchability is NP-hard, Mnev universality)` |
| 628 | `12faf9f3` | `Rule` | `Sweep Of Arrangements` | `topological sweep of an arrangement of n lines runs in O(n**2) time and O(n) space (Edelsbrunner-Guibas)` |
| 629 | `a732de7b` | `Rule` | `Arrangement Duality` | `points (a,b) map to lines y = a*x - b; incidence and above/below order are preserved, vertical lines excluded` |
| 630 | `6a347c6c` | `Rule` | `Arrangement Faces Counting Char Polynomial Link` | `number of regions r(A) = (-1)**d * chi_A(-1) and bounded regions b(A) = (-1)**rank * chi_A(1) (Zaslavsky)` |


#### P06.C02 Characteristic Polynomial  (leaves 631..662, 32 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 631 | `a49be753` | `Rule` | `Characteristic Polynomial Definition` | `chi_A(t) = sum over X in L(A) of mu(R^d, X) * t**dim X with L(A) the intersection poset ordered by reverse inclusion and mu the Mobius function` |
| 632 | `989a051a` | `Rule` | `Characteristic Polynomial Whitney Form` | `chi_A(t) = sum over subsets B of A with nonempty intersection of (-1)**abs(B) * t**(d - rank B)` |
| 633 | `f5241753` | `Rule` | `Zaslavsky Theorem` | `for a real arrangement the number of regions is r(A) = (-1)**d * chi_A(-1) and the number of bounded regions is b(A) = abs(chi_A(1))` |
| 634 | `b2e4c8aa` | `Rule` | `Characteristic Polynomial Finite Field Method` | `for an arrangement defined over Z, chi_A(q) = number of points of F_q**d off all the hyperplanes mod q for large primes q (Athanasiadis)` |
| 635 | `bcd35b7f` | `Rule` | `Characteristic Polynomial Deletion-Restriction` | `chi_A(t) = chi_(A - H)(t) - chi_(A^H)(t) with A^H the restriction to H` |
| 636 | `000de561` | `Rule` | `Characteristic Polynomial Product` | `chi_(A1 x A2)(t) = chi_(A1)(t)*chi_(A2)(t) for products (direct sums)` |
| 637 | `adafa002` | `Rule` | `Characteristic Polynomial Coning` | `for the cone cA of A, chi_(cA)(t) = (t - 1)*chi_A(t)` |
| 638 | `f533789b` | `Rule` | `Characteristic Polynomial Generic` | `n generic hyperplanes in R**d: chi(t) = sum_(i=0..d) (-1)**i * C(n,i) * t**(d-i)` |
| 639 | `0d6d27f0` | `Rule` | `Poincare Polynomial` | `pi_A(t) = (-t)**d * chi_A(-1/t) is the Poincare polynomial of the complement of the complexified arrangement (Orlik-Solomon), with nonnegative coefficients (Betti numbers)` |
| 640 | `ba301eda` | `Rule` | `Orlik-Solomon Algebra` | `cohomology ring of the complement of a complex arrangement, generated by classes e_H subject to e_H1...e_Hk = 0 on dependent sets and the boundary relations` |
| 641 | `ad1c214a` | `Rule` | `Orlik-Terao Algebra` | `algebra of reciprocals of linear forms; Hilbert series pi_A(t/(1-t)) (Terao 2002)` |
| 642 | `9030c516` | `Rule` | `Free Arrangements` | `A is free if its module of logarithmic derivations is free; then chi_A(t) = prod_(i=1..d) (t - e_i) with exponents e_i (Terao factorization)` |
| 643 | `0b4a217e` | `Rule` | `Terao Addition Deletion` | `for arrangements A, A' = A - H, A'' = A^H any two of (A free with exponents (e_1..e_d), A' free with (e_1..e_(d-1), e_d - 1), A'' free with (e_1..e_(d-1))) imply the third` |
| 644 | `260aeb35` | `Rule` | `Supersolvable Arrangements` | `supersolvable arrangements are free with exponents from the modular chain; the braid arrangement is supersolvable (Stanley, Jambu-Terao)` |
| 645 | `b4ef91ea` | `Rule` | `Characteristic Polynomial Coefficient Sign` | `coefficients of chi_A(t) alternate in sign and are the Whitney numbers of the first kind of the intersection lattice` |
| 646 | `0fc5c726` | `Rule` | `Whitney Numbers Second Kind Arrangements` | `w_k = number of flats of rank k; for the braid arrangement these are Stirling numbers of the second kind` |
| 647 | `9e95b67a` | `Rule` | `Coxeter Arrangement Factorization` | `the reflection arrangement of a finite Coxeter group W has chi(t) = prod_(i=1..l) (t - m_i) with m_i the exponents (Shephard-Todd, Solomon, Orlik-Solomon, Terao)` |
| 648 | `38abbb8b` | `Rule` | `Coxeter Arrangement Exponents` | `A_n: 1, 2, ..., n; B_n: 1, 3, 5, ..., 2n-1; D_n: 1, 3, ..., 2n-3, n-1; E_6: 1, 4, 5, 7, 8, 11; E_7: 1, 5, 7, 9, 11, 13, 17; E_8: 1, 7, 11, 13, 17, 19, 23, 29; F_4: 1, 5, 7, 11; G_2: 1, 5; H_3: 1, 5, 9; H_4: 1, 11, 19, 29; I_2(m): 1, m-1` |
| 649 | `4cc57df6` | `Rule` | `Coxeter Arrangement Regions` | `number of regions equals the group order \|W\| (A_n gives (n+1)!, B_n gives 2**n*n!, D_n gives 2**(n-1)*n!)` |
| 650 | `6e4fd283` | `Rule` | `Coxeter Group Orders` | `\|W(E_6)\| = 51840, \|W(E_7)\| = 2903040, \|W(E_8)\| = 696729600, \|W(F_4)\| = 1152, \|W(H_3)\| = 120, \|W(H_4)\| = 14400, \|W(G_2)\| = 12` |
| 651 | `4e2bdcb5` | `Rule` | `Coxeter Number Hyperplane Count` | `number of reflecting hyperplanes = sum of exponents = number of positive roots: A_n n(n+1)/2, B_n n**2, D_n n(n-1), E_6 36, E_7 63, E_8 120, F_4 24, H_3 15, H_4 60` |
| 652 | `cd99043b` | `Rule` | `Shi Arrangement` | `x_i - x_j = 0, 1 for 1 <= i < j <= n has chi(t) = t*(t-n)**(n-1) and (n+1)**(n-1) regions (Shi, Stanley)` |
| 653 | `ea5c9783` | `Rule` | `Catalan Arrangement` | `x_i - x_j = -1, 0, 1 has chi(t) = t*(t-n-1)*(t-n-2)*...*(t-2n+1) and n! * C_n regions (Catalan-type, Athanasiadis)` |
| 654 | `b4879574` | `Rule` | `Threshold Arrangement` | `x_i + x_j = 0 has chi related to the number of threshold graphs; regions count equal to sum counts of threshold graphs` |
| 655 | `20c6ccb1` | `Rule` | `Graphic Arrangement` | `for a graph G the arrangement x_i = x_j for edges ij has chi_A(t) equal to the chromatic polynomial chi_G(t) and regions equal acyclic orientations (Stanley 1973)` |
| 656 | `04b7117c` | `Rule` | `Graphic Arrangement Acyclic Orientations` | `number of regions = abs(chi_G(-1)) = number of acyclic orientations of G` |
| 657 | `1c8f7995` | `Rule` | `Resonance Arrangement` | `x_S sums of subset-weights hyperplanes; regions equal 2, 6, 32, 370, 11292, 1066044, 347326352 for n = 1..7` |
| 658 | `5eb19bc4` | `Rule` | `Braid Arrangement Regions` | `n! regions for the arrangement x_i = x_j in R**n; chi(t) = t*(t-1)*...*(t-n+1)` |
| 659 | `7e253475` | `Rule` | `Boolean Arrangement` | `coordinate hyperplanes x_i = 0 in R**n: chi(t) = (t-1)**n, 2**n regions` |
| 660 | `cf972d4d` | `Rule` | `Hyperplane Arrangements Computed Table` | `braid A_2: chi = t(t-1)(t-2) with 6 regions; A_3: t(t-1)(t-2)(t-3), 24 regions; boolean B_2: (t-1)**2, 4 regions` |
| 661 | `ddd2534c` | `Rule` | `Toric And Elliptic Arrangements` | `the number of regions of a toric arrangement is counted by the arithmetic Tutte polynomial of a list of vectors (Moci)` |
| 662 | `b62deb8f` | `Rule` | `Arithmetic Tutte Polynomial` | `M(x,y) = sum_(A subset) m(A)*(x-1)**(r - r(A))*(y-1)**(abs(A) - r(A)) with multiplicity m(A) of the lattice index (Moci, Brandenburger-Moci)` |


#### P06.C03 Voronoi Diagrams And Delaunay Triangulations  (leaves 663..690, 28 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 663 | `4b2a0bdc` | `Rule` | `Voronoi Cell Definition` | `Vor(p) = {x : d(x,p) <= d(x,q) for all q in S}; convex polyhedron (intersection of halfspaces)` |
| 664 | `e0c8c0c3` | `Rule` | `Delaunay Triangulation` | `dual of the Voronoi diagram; triangulation in which no point is inside the circumcircle of any triangle (empty circle property)` |
| 665 | `ec433954` | `Rule` | `Delaunay Planar Counts` | `for n points in the plane with h on the convex hull, the Delaunay triangulation has 2n - 2 - h triangles and 3n - 3 - h edges (general position)` |
| 666 | `7e7ad29d` | `Rule` | `Voronoi Planar Counts` | `Voronoi diagram of n sites has at most 2n - 5 vertices and 3n - 6 edges (n >= 3); average number of Voronoi edges per cell is below 6` |
| 667 | `a6292250` | `Rule` | `Voronoi Unbounded Cells` | `cells are unbounded iff the site is on the convex hull of the set` |
| 668 | `b81b5f3f` | `Rule` | `Delaunay Lifting Map` | `Delaunay triangulation of points in R**d is the projection of the lower convex hull of the lifted points (x, abs(x)**2) in R**(d+1) (Edelsbrunner-Seidel)` |
| 669 | `8c13ade4` | `Rule` | `Delaunay Complexity Dimension d` | `the Delaunay triangulation of n points in R**d has complexity Theta(n**ceil(d/2)) worst case; Theta(n) for random or well-spread points` |
| 670 | `6f35d208` | `Rule` | `Delaunay Expected Planar` | `uniformly random points give expected degree of Voronoi cell 6 and expected Voronoi vertices count 2n` |
| 671 | `b9cca1ad` | `Rule` | `Delaunay Angle Optimality` | `the Delaunay triangulation maximizes the minimum angle among all triangulations of the point set (Lawson, Sibson)` |
| 672 | `a965bbec` | `Rule` | `Delaunay Flip Algorithm` | `Lawson flips from any triangulation terminate in O(n**2) flips with the Delaunay triangulation in the plane; not guaranteed to terminate in R**3` |
| 673 | `a7486b33` | `Rule` | `Delaunay Divide And Conquer` | `planar Delaunay in O(n log n) worst case (Guibas-Stolfi, Lee-Schachter); lower bound Omega(n log n) in algebraic decision tree via sorting` |
| 674 | `b94a51d8` | `Rule` | `Fortune Sweepline` | `Voronoi diagram of n points in O(n log n) time and O(n) space (Fortune 1987)` |
| 675 | `44b14fb9` | `Rule` | `Randomized Incremental Delaunay` | `expected O(n log n) in the plane and O(n**ceil(d/2)) in R**d (Clarkson-Shor, Guibas-Knuth-Sharir)` |
| 676 | `417d5ebd` | `Rule` | `Bowyer-Watson Algorithm` | `insert a point by deleting all triangles whose circumcircle contains it and re-triangulating the hole; expected O(n log n) with random insertion` |
| 677 | `34fc6cb6` | `Rule` | `Constrained Delaunay` | `constrained Delaunay triangulation of a planar straight-line graph with n vertices is computed in O(n log n) (Chew)` |
| 678 | `5a3ec1d9` | `Rule` | `Delaunay Refinement Ruppert` | `Ruppert's algorithm yields a mesh with minimum angle about 20.7 degrees (circumradius to shortest edge ratio sqrt(2)) and size within constant of optimal (local feature size)` |
| 679 | `13602952` | `Rule` | `Delaunay Refinement Chew` | `circumradius-to-shortest-edge bound B >= 1 gives min angle arcsin(1/(2B)); B = sqrt(2) in Ruppert gives 20.7 degrees (practice about 30 degrees)` |
| 680 | `08bda434` | `Rule` | `Higher Order Voronoi` | `order-k Voronoi diagram has O(k*(n-k)) cells (Lee) and complexity O(k*n)` |
| 681 | `1c1ccf86` | `Rule` | `Farthest Point Voronoi` | `farthest point Voronoi diagram is a tree with O(n) complexity, computable in O(n log n)` |
| 682 | `10c85e17` | `Rule` | `Power Diagram` | `weighted Voronoi diagram with power distance abs(x-p)**2 - w_p; its dual is the regular (weighted Delaunay) triangulation` |
| 683 | `78ddbca9` | `Rule` | `Alpha Complex` | `alpha shape of a point set is the subcomplex of the Delaunay triangulation of simplices with empty circumsphere radius at most alpha; filtration gives persistent homology` |
| 684 | `ede8224b` | `Rule` | `Voronoi Cell Area Sum` | `sum of the areas of cells equals the area of the domain; the first moment sum_p int_(Vor p) abs(x-p)**2 dx is the quantization energy minimized by centroidal Voronoi tessellations (Lloyd)` |
| 685 | `7db850d0` | `Rule` | `Lloyd Algorithm` | `alternates assigning points to Voronoi cells and moving sites to centroids; convergence to a critical point of the quantization energy (Du-Faber-Gunzburger)` |
| 686 | `5a3c99e5` | `Rule` | `Centroidal Voronoi Optimal In 2D` | `the optimal quantizer for uniform density in the plane is the hexagonal lattice (Fejes Toth, Newman) with second-moment constant 5/(36*sqrt3) = 0.0801875` |
| 687 | `d0d3ee29` | `Rule` | `Quantizer Constants` | `normalized second moment G of lattice quantizers: Z: 1/12 = 0.08333, A_2: 0.080188, A_3*: 0.078543, D_4: 0.076603, E_8: 0.071682, Leech: 0.065771` |
| 688 | `632df49b` | `Rule` | `Nearest Neighbor Search Planar` | `point location in a Voronoi diagram answers nearest-neighbour queries in O(log n) with O(n) space after O(n log n) preprocessing` |
| 689 | `4de6daea` | `Rule` | `Voronoi Of Segments` | `Voronoi diagram of n disjoint segments has O(n) complexity with parabolic arcs and is computed in O(n log n)` |
| 690 | `af66316c` | `Rule` | `Medial Axis` | `the medial axis of a simple polygon with n vertices is the Voronoi diagram of its boundary, a tree with O(n) arcs and computed in O(n log n) or O(n) (Chin-Snoeyink-Wang)` |


#### P06.C04 Convex Hull Complexity And Algorithms  (leaves 691..705, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 691 | `c249e64e` | `Rule` | `Convex Hull Plane Lower Bound` | `Omega(n log n) in the algebraic decision tree model; output-sensitive O(n log h) (Kirkpatrick-Seidel, Chan)` |
| 692 | `f4d635aa` | `Rule` | `Graham Scan` | `convex hull of n points in the plane in O(n log n) time after sorting by angle` |
| 693 | `1cac3277` | `Rule` | `Jarvis March` | `gift wrapping in O(n*h) time with h hull vertices` |
| 694 | `0725d52e` | `Rule` | `Chan Algorithm` | `planar convex hull in O(n log h) time by combining grouping (size m) with Jarvis wrapping and the squaring trick m = 2**(2**t)` |
| 695 | `6e3ed2eb` | `Rule` | `Quickhull` | `expected O(n log n), worst case O(n**2); Barber-Dobkin-Huhdanpaa generalization to d dimensions` |
| 696 | `260f852e` | `Rule` | `Convex Hull 3D` | `convex hull of n points in R**3 in O(n log n) (Preparata-Hong divide and conquer) and O(n log h) (Chazelle-Matousek, Chan)` |
| 697 | `028abfbf` | `Rule` | `Convex Hull High Dimension` | `convex hull of n points in R**d takes Theta(n**floor(d/2)) worst case output and Chazelle's algorithm O(n log n + n**floor(d/2)) is optimal` |
| 698 | `7d9b8d9c` | `Rule` | `Convex Hull Expected Size` | `for n uniform random points in a convex polygon the hull has expected Theta(log n) vertices; in a disc Theta(n**(1/3)); in a ball of R**d Theta(n**((d-1)/(d+1)))` |
| 699 | `3e67c30d` | `Rule` | `Dual Hull Intersection` | `convex hull in the plane dual to intersection of halfplanes; halfspace intersection in R**d equal complexity by polarity` |
| 700 | `6b5c6edf` | `Rule` | `Linear Programming Fixed Dimension` | `Seidel's randomized incremental algorithm runs in expected O(d!*n); Clarkson and Matousek-Sharir-Welzl give subexponential bound O(d*n + exp(O(sqrt(d*log n))))` |
| 701 | `f7952f57` | `Rule` | `Smallest Enclosing Ball` | `Welzl's randomized algorithm computes the smallest enclosing ball in expected O((d+1)!*n) time; an LP-type problem of combinatorial dimension d+1` |
| 702 | `d21714c8` | `Rule` | `LP-Type Problems` | `problems with monotonicity and locality; combinatorial dimension delta; solved in expected O(delta**2*n + e**(O(sqrt(delta*log n)))) (Matousek-Sharir-Welzl)` |
| 703 | `9d1f8e8d` | `Rule` | `Diameter Of Planar Set` | `the diameter of n points in the plane in O(n log n) by rotating calipers on the hull; in R**3 O(n log n) randomized (Clarkson-Shor), Omega(n log n) lower bound` |
| 704 | `4017bb3e` | `Rule` | `Rotating Calipers` | `antipodal pairs of a convex n-gon computed in O(n); used for diameter, width, minimum bounding rectangle (Shamos, Toussaint)` |
| 705 | `76df0ba0` | `Rule` | `Closest Pair` | `closest pair of n points in R**d in O(n log n) deterministic and O(n) expected time with hashing (Rabin, Khuller-Matias), Omega(n log n) in algebraic decision tree` |


### Part P07 — SIMPLICIAL AND CELL COMPLEXES: EULER CHARACTERISTIC, HOMOLOGY AND TOPOLOGICAL COMBINATORICS  (leaves 706..795)


#### P07.C01 Simplicial Complex Basics  (leaves 706..730, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 706 | `528dbd48` | `Rule` | `Abstract Simplicial Complex` | `a family Delta of finite sets closed under taking subsets; dimension is max size minus 1; f_i counts i-dimensional faces` |
| 707 | `7193176e` | `Rule` | `Geometric Realization` | `\|Delta\| is the union of geometric simplices; every abstract d-complex embeds in R**(2d+1)` |
| 708 | `1041f8b2` | `Rule` | `Euler Characteristic Of Complex` | `chi(Delta) = sum_(i>=0) (-1)**i * f_i = sum_(i) (-1)**i * b_i (Euler-Poincare); Euler characteristic is independent of the field of coefficients` |
| 709 | `49ec78ab` | `Rule` | `Reduced Euler Characteristic` | `reduced chi = chi - 1 = -f_(-1) + f_0 - f_1 + ..., equals sum (-1)**i * reduced b_i` |
| 710 | `826b9b62` | `Rule` | `Euler Characteristic Of Graph` | `chi(G) = V - E = b_0 - b_1, with b_1 = E - V + c the cyclomatic number (see Cycle Space in graph-theory)` |
| 711 | `19d49f9c` | `Rule` | `Euler Characteristic Of Spheres` | `chi(S**n) = 1 + (-1)**n; of the torus 0; of RP**2 1; of the Klein bottle 0; of the closed orientable surface of genus g is 2 - 2g; non-orientable genus k gives 2 - k` |
| 712 | `7673d96c` | `Rule` | `Surface Classification` | `every closed connected surface is S**2, the connected sum of g tori, or the connected sum of k projective planes (Dyck-Mobius)` |
| 713 | `c57d5bf5` | `Rule` | `Surface Triangulation Edge Count` | `a triangulation of a closed surface with V vertices has E = 3*(V - chi), F = 2*(V - chi) so f_1 = 3*(f_0 - chi) and f_2 = 2*(f_0 - chi)` |
| 714 | `61dbad30` | `Rule` | `Heawood Bound` | `a triangulated closed surface with V vertices needs V >= (7 + sqrt(49 - 24*chi))/2 vertices (equality gives K_V embedding triangulation)` |
| 715 | `90d0d6b2` | `Rule` | `Heawood Formula` | `chromatic number of the surface of Euler characteristic chi < 2 is at most floor((7 + sqrt(49 - 24*chi))/2); equality except for the Klein bottle (Ringel-Youngs, Franklin) which needs 6` |
| 716 | `fd978fa6` | `Rule` | `Csaszar Polyhedron` | `the 7-vertex triangulation of the torus has all 21 edges and 14 triangles, the Szilassi polyhedron is its dual with 7 mutually adjacent hexagonal faces` |
| 717 | `98b73c37` | `Rule` | `Szilassi Polyhedron` | `a toroidal polyhedron with 7 faces, each pair adjacent, V = 14, E = 21, F = 7` |
| 718 | `c60c1026` | `Rule` | `Sperner Lemma` | `any Sperner labeling of a triangulated n-simplex (labels in {0..n}, vertices on faces labelled from face vertices) has an odd number of fully labeled cells` |
| 719 | `84c4cacb` | `Rule` | `Sperner To Brouwer` | `Sperner lemma implies Brouwer's fixed point theorem for the simplex by subdividing and compactness` |
| 720 | `bb22564a` | `Rule` | `KKM Lemma` | `if closed sets C_0..C_n cover the n-simplex and each face is covered by the corresponding C_i then the C_i have a common point` |
| 721 | `647d6b35` | `Rule` | `Nerve Theorem` | `for a finite cover of a space by closed convex sets (or contractible sets with contractible intersections) the nerve is homotopy equivalent to the union` |
| 722 | `933a94c7` | `Rule` | `Cech And Vietoris-Rips Complexes` | `Cech complex of balls radius r has simplices for subsets with common ball intersection; Rips complex has simplices for pairwise distance <= 2r; Rips(r) in Cech(r) in Rips(2r)` |
| 723 | `05cae171` | `Rule` | `Jung Theorem` | `a set of diameter D in R**d lies in a ball of radius D*sqrt(d/(2*(d+1)))` |
| 724 | `9c12a3bb` | `Rule` | `Collapsibility` | `a complex that collapses to a point is contractible; the converse fails (Bing house, dunce hat)` |
| 725 | `374e5149` | `Rule` | `Discrete Morse Theory` | `a discrete gradient pairs faces; critical cells number at least the sum of Betti numbers (weak Morse inequalities) and chi equals alternating count of critical cells (Forman)` |
| 726 | `d945195b` | `Rule` | `Shellable Complex` | `a pure complex shellable when facets can be ordered with each F_j cap (earlier facets) pure of codimension 1; shellable implies homotopy equivalent to wedge of spheres` |
| 727 | `9dbb2e9e` | `Rule` | `Vertex Decomposable Chain` | `vertex decomposable => shellable => sequentially Cohen-Macaulay; all strictly implied (Provan-Billera, Bjorner-Wachs)` |
| 728 | `037051e4` | `Rule` | `Cohen-Macaulay Complex` | `Delta is CM over k when reduced homology of every link vanishes below top dimension; boundary of a polytope and matroid complexes are CM` |
| 729 | `ea5cc365` | `Rule` | `Matroid Complex Shellable` | `the independence complex of any matroid is shellable (Bjorner), with h-vector (h_0,...,h_r) given by the Tutte polynomial coefficients: sum h_i x**(r-i) = T(x,1)-type relation (Brylawski)` |
| 730 | `4bcdbbb1` | `Rule` | `Matroid Complex h-Vector` | `sum_(i) h_i * x**(r-i) = T_M(x,1) for the independence complex of M of rank r (Bjorner, Brylawski)` |


#### P07.C02 Betti Numbers From Boundary Matrices  (leaves 731..759, 29 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 731 | `e7d37ea7` | `Rule` | `Betti Number Definition: b_k = dim ker(d_k) - dim im(d_(k+1)) with boundary matrices d_k: C_k` | `C_(k-1)` |
| 732 | `e16a8741` | `Rule` | `Betti Rank Formula` | `b_k = f_k - rank(d_k) - rank(d_(k+1)) over a field` |
| 733 | `1304829f` | `Rule` | `Torsion Example` | `RP**2 has H_1 = Z/2, so b_1 = 0 over Q but b_1 = 1 over GF(2)` |
| 734 | `71a8bc0e` | `Rule` | `Homology Of Spheres` | `H_k(S**n) = Z for k = 0, n and 0 otherwise` |
| 735 | `35bfc491` | `Rule` | `Homology Of Torus` | `H_0 = Z, H_1 = Z**2, H_2 = Z` |
| 736 | `8fe81b11` | `Rule` | `Homology Of Klein Bottle` | `H_0 = Z, H_1 = Z + Z/2, H_2 = 0` |
| 737 | `118514fe` | `Rule` | `Homology Of Genus g Surface` | `orientable: Z, Z**(2g), Z; non-orientable genus k: Z, Z**(k-1) + Z/2, 0` |
| 738 | `5983e352` | `Rule` | `Homology Of Projective Spaces` | `H_*(RP**n; Z): Z, Z/2, 0, Z/2, ..., top Z if n odd, 0 if n even` |
| 739 | `1864ddc1` | `Rule` | `Homology Of Complex Projective Space` | `H_(2k)(CP**n) = Z for 0 <= k <= n, zero in odd degrees; chi(CP**n) = n+1` |
| 740 | `4da4fc50` | `Rule` | `Homology Of Wedge` | `reduced homology of a wedge sum is the direct sum of reduced homologies` |
| 741 | `0be8038b` | `Rule` | `Homology Of Product` | `Kunneth: H_n(X x Y; F) = sum_(i+j=n) H_i(X;F) tensor H_j(Y;F) over a field F` |
| 742 | `eaf487a9` | `Rule` | `Homology Of Complete Graph` | `K_n has b_1 = C(n-1,2) and chi = n - n(n-1)/2` |
| 743 | `e2155e22` | `Rule` | `Homology Of Full Skeleton` | `the full k-skeleton of the n-simplex has b_k = C(n,k+1) and b_0 = 1 (all other Betti zero)` |
| 744 | `4838ca00` | `Rule` | `Homology Of Simplex Boundary` | `boundary of the n-simplex is S**(n-1): b_0 = 1 and b_(n-1) = 1` |
| 745 | `b84e1f87` | `Rule` | `Homology Of Cross-Polytope` | `boundary complex of the d-dimensional cross-polytope is S**(d-1)` |
| 746 | `a37e4be9` | `Rule` | `Euler Characteristic Of Product` | `chi(X x Y) = chi(X)*chi(Y); chi of a connected sum of closed n-manifolds M # N is chi(M) + chi(N) - 2 for n even` |
| 747 | `1de6f189` | `Rule` | `Euler Characteristic Inclusion Exclusion` | `chi(A union B) = chi(A) + chi(B) - chi(A cap B)` |
| 748 | `1db9ebc7` | `Rule` | `Euler Characteristic Of Covering` | `chi of an m-sheeted cover is m*chi` |
| 749 | `b9ca6d39` | `Rule` | `Gauss-Bonnet Combinatorial` | `for a triangulated closed surface sum over vertices of (6 - deg v) = 6*chi; discrete curvature sum 2*pi*chi` |
| 750 | `0e8d3072` | `Rule` | `Descartes Angle Deficit` | `for a convex 3-polytope the sum over vertices of (2*pi - sum of face angles at v) = 4*pi` |
| 751 | `1c0a0538` | `Rule` | `Betti Of Independence Complex Of Graphs` | `independence complex of the cycle C_n has homotopy type S**(k-1) wedge S**(k-1) for n = 3k and S**(k-1) for n = 3k+-1 (Kozlov)` |
| 752 | `7dc75dd3` | `Rule` | `Betti Of Matching Complex` | `the matching complex of K_(2m) has torsion in H_*; homology of M_n known (Bjorner-Lovasz-Vrecica-Zivaljevic)` |
| 753 | `3107147f` | `Rule` | `Homotopy Type Of Complete Bipartite Matching` | `chessboard complex M_(m,n) is (nu-2)-connected for nu = min(m, n, floor((m+n+1)/3)) (Bjorner et al.)` |
| 754 | `c705f6a6` | `Rule` | `Order Complex Of Boolean Lattice` | `the order complex of the proper part of B_n is the barycentric subdivision of the boundary of the (n-1)-simplex, homeomorphic to S**(n-2)` |
| 755 | `4de43e8d` | `Rule` | `Mobius Function And Homology` | `for a bounded poset mu(0,1) = reduced chi of the order complex of the open interval (P. Hall)` |
| 756 | `47bfc313` | `Rule` | `Mobius Function Of Boolean Lattice` | `mu(A,B) = (-1)**(abs(B) - abs(A)) for A subset B` |
| 757 | `dab62605` | `Rule` | `Mobius Function Of Partition Lattice` | `mu(0,1) of Pi_n is (-1)**(n-1)*(n-1)!` |
| 758 | `847ba591` | `Rule` | `Mobius Function Of Subspace Lattice` | `mu(0,V) of the lattice of subspaces of F_q**n is (-1)**n*q**C(n,2)` |
| 759 | `811cd769` | `Rule` | `Mobius Function Of Divisor Lattice` | `mu(1,n) = (-1)**k if n is a product of k distinct primes, 0 if n has a square factor` |


#### P07.C03 Computed Betti Number Tables  (leaves 760..768, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 760 | `b323b08a` | `Rule` | `Borsuk Ulam Combinatorial` | `Tucker lemma, any antipodal triangulation labelling with +-1..+-n has a complementary edge (Tucker 1946), equivalent to Borsuk-Ulam` |
| 761 | `264856db` | `Rule` | `Ham Sandwich By Tucker` | `the ham sandwich theorem for point sets is equivalent to a Tucker-type labeling statement` |
| 762 | `2cca427b` | `Rule` | `Alon Necklace Theorem` | `for q thieves (q-1)*k cuts suffice and are necessary (Alon 1987, topological proof using Borsuk-Ulam generalizations)` |
| 763 | `1c3c2ff0` | `Rule` | `Fair Division Cake Theorem` | `envy-free division of the cake among 3 agents with 2 cuts exists (Stromquist, Su via Sperner)` |
| 764 | `8f18f773` | `Rule` | `Rental Harmony` | `for n tenants and n rooms an envy-free assignment with rent split exists (Su, Sperner-based)` |
| 765 | `2400e056` | `Rule` | `Hex Theorem` | `exactly one player wins on a filled Hex board; equivalent to Brouwer in dimension 2 (Gale)` |
| 766 | `acd887ee` | `Rule` | `Goldberg Coxeter Triangulation` | `geodesic polyhedra from Goldberg-Coxeter construction GC(a,b) have 10*(a**2 + a*b + b**2) + 2 vertices, 30*(a**2 + a*b + b**2) edges and 20*(a**2+a*b+b**2) faces for icosahedral T = a**2 + a*b + b**2` |
| 767 | `909d3889` | `Rule` | `Goldberg Polyhedra Data` | `the dual pentagon/hexagon polyhedron with T = a**2+a*b+b**2 has 10*T+2 faces (12 pentagons, 10*(T-1) hexagons), 30*T edges and 20*T vertices (Goldberg 1937)` |
| 768 | `e6b31dab` | `Rule` | `Fullerene Counts` | `a fullerene C_n has exactly 12 pentagons and n/2 - 10 hexagons; isomer counts for n = 20, 24, 26, 28, 30, 32, 34, 36 are 1, 1, 1, 2, 3, 6, 6, 15 (OEIS A007894)` |


#### P07.C04 Betti Numbers And Euler Characteristic Table  (leaves 769..782, 14 leaves)

| ord | key | kind | expression | f-vector, Betti numbers over Q (b0,b1,...), over GF(2), Euler characteristic chi |
|---:|:---|:---|:---|:---|
| | | | **Spheres and skeleta** | |
| 769 | `0a1cd361` | `Row` | `5-vertex 1-sphere (pentagon)` | `f = (5, 5), b over Q = (1, 1), b over GF(2) = (1, 1), chi = 0` |
| 770 | `411dc69e` | `Row` | `boundary of tetrahedron (S2)` | `f = (4, 6, 4), b over Q = (1, 0, 1), b over GF(2) = (1, 0, 1), chi = 2` |
| 771 | `73e46f0c` | `Row` | `boundary of 4-simplex (S3)` | `f = (5, 10, 10, 5), b over Q = (1, 0, 0, 1), b over GF(2) = (1, 0, 0, 1), chi = 0` |
| 772 | `ffa4a61c` | `Row` | `boundary of 5-simplex (S4)` | `f = (6, 15, 20, 15, 6), b over Q = (1, 0, 0, 0, 1), b over GF(2) = (1, 0, 0, 0, 1), chi = 2` |
| 773 | `fd20778a` | `Row` | `octahedron boundary (S2)` | `f = (6, 12, 8), b over Q = (1, 0, 1), b over GF(2) = (1, 0, 1), chi = 2` |
| | | | **Surfaces and graphs** | |
| 774 | `7f7b1889` | `Row` | `7-vertex torus (Csaszar-Mobius triangulation)` | `f = (7, 21, 14), b over Q = (1, 2, 1), b over GF(2) = (1, 2, 1), chi = 0` |
| 775 | `b7403c67` | `Row` | `6-vertex real projective plane` | `f = (6, 15, 10), b over Q = (1, 0, 0), b over GF(2) = (1, 1, 1), chi = 1` |
| 776 | `6822c2e5` | `Row` | `K4 graph (1-skeleton of tetrahedron)` | `f = (4, 6), b over Q = (1, 3), b over GF(2) = (1, 3), chi = -2` |
| 777 | `b2cac40f` | `Row` | `K5 graph` | `f = (5, 10), b over Q = (1, 6), b over GF(2) = (1, 6), chi = -5` |
| 778 | `d5e50c5e` | `Row` | `K_(3,3) graph` | `f = (6, 9), b over Q = (1, 4), b over GF(2) = (1, 4), chi = -3` |
| 779 | `6a74cb5a` | `Row` | `full 2-skeleton of 4-simplex` | `f = (5, 10, 10), b over Q = (1, 0, 4), b over GF(2) = (1, 0, 4), chi = 5` |
| 780 | `9b19ae06` | `Row` | `full 3-skeleton of 5-simplex` | `f = (6, 15, 20, 15), b over Q = (1, 0, 0, 5), b over GF(2) = (1, 0, 0, 5), chi = -4` |
| 781 | `3146d853` | `Row` | `two filled triangles sharing a vertex` | `f = (5, 6, 2), b over Q = (1, 0, 0), b over GF(2) = (1, 0, 0), chi = 1` |
| 782 | `776b050a` | `Row` | `two triangles sharing a vertex (edges only)` | `f = (5, 6), b over Q = (1, 2), b over GF(2) = (1, 2), chi = -1` |


#### P07.C05 Tutte Polynomial Table (Computed By Subset Expansion)  (leaves 783..795, 13 leaves)

| ord | key | kind | expression | T(x,y), number of bases T(1,1), independent sets T(2,1), spanning sets T(1,2), T(2,2) |
|---:|:---|:---|:---|:---|
| | | | **Named and graphic matroids** | |
| 783 | `0dc28e84` | `Row` | `uniform U_(2,4)` | `T = x**2 + y**2 + 2*x + 2*y; bases 6, independent sets 11, spanning sets 11` |
| 784 | `a9bfb281` | `Row` | `uniform U_(2,5)` | `T = y**3 + x**2 + 2*y**2 + 3*x + 3*y; bases 10, independent sets 16, spanning sets 26` |
| 785 | `a17079d4` | `Row` | `uniform U_(3,5)` | `T = x**3 + 2*x**2 + y**2 + 3*x + 3*y; bases 10, independent sets 26, spanning sets 16` |
| 786 | `2168f48f` | `Row` | `uniform U_(3,6)` | `T = x**3 + y**3 + 3*x**2 + 3*y**2 + 6*x + 6*y; bases 20, independent sets 42, spanning sets 42` |
| 787 | `3c97325a` | `Row` | `uniform U_(4,8)` | `T = x**4 + y**4 + 4*x**3 + 4*y**3 + 10*x**2 + 10*y**2 + 20*x + 20*y; bases 70, independent sets 163, spanning sets 163` |
| 788 | `a75c0a7d` | `Row` | `M(K3) triangle` | `T = x**2 + x + y; bases 3, independent sets 7, spanning sets 4` |
| 789 | `bd71c3f2` | `Row` | `M(K4)` | `T = x**3 + y**3 + 3*x**2 + 4*x*y + 3*y**2 + 2*x + 2*y; bases 16, independent sets 38, spanning sets 38` |
| 790 | `d96fb16f` | `Row` | `M(K5)` | `T = y**6 + 4*y**5 + x**4 + 5*x*y**3 + 10*y**4 + 6*x**3 + 10*x**2*y + 15*x*y**2 + 15*y**3 + 11*x**2 + 20*x*y + 15*y**2 + 6*x + 6*y; bases 125, independent sets 291, spanning sets 728` |
| 791 | `167f3184` | `Row` | `M(K_(3,3))` | `T = x**5 + 4*x**4 + y**4 + 10*x**3 + 9*x**2*y + 6*x*y**2 + 5*y**3 + 11*x**2 + 15*x*y + 9*y**2 + 5*x + 5*y; bases 81, independent sets 328, spanning sets 205` |
| 792 | `637a49ed` | `Row` | `M(C5) cycle on 5 edges` | `T = x**4 + x**3 + x**2 + x + y; bases 5, independent sets 31, spanning sets 6` |
| 793 | `e8a99796` | `Row` | `Fano matroid F7` | `T = y**4 + x**3 + 3*y**3 + 4*x**2 + 7*x*y + 6*y**2 + 3*x + 3*y; bases 28, independent sets 57, spanning sets 92` |
| 794 | `4c5a4c63` | `Row` | `non-Fano matroid F7-` | `T = y**4 + x**3 + 3*y**3 + 4*x**2 + 6*x*y + 6*y**2 + 4*x + 4*y; bases 29, independent sets 58, spanning sets 93` |
| 795 | `855800f1` | `Row` | `Vamos matroid V8` | `T = x**4 + y**4 + 4*x**3 + 4*y**3 + 10*x**2 + 5*x*y + 10*y**2 + 15*x + 15*y; bases 65, independent sets 158, spanning sets 158` |


### Part P08 — MATROIDS: AXIOMS, CRYPTOMORPHISMS, OPERATIONS AND EXAMPLES  (leaves 796..926)


#### P08.C01 Axiom Systems  (leaves 796..814, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 796 | `a8c9e76a` | `Rule` | `Independent Set Axioms` | `a family I of subsets of E is the independent sets of a matroid iff (I1) empty set in I, (I2) subsets of members are in I, (I3) if A, B in I with abs(A) < abs(B) then some x in B - A has A + x in I` |
| 797 | `cee05129` | `Rule` | `Base Axioms` | `a nonempty family B is the bases of a matroid iff for A, B in B and x in A - B there is y in B - A with (A - x) + y in B (basis exchange)` |
| 798 | `a3e00b5e` | `Rule` | `Strong Base Exchange` | `for bases A, B and x in A - B there is y in B - A with both (A - x) + y and (B - y) + x bases (symmetric exchange, Brualdi)` |
| 799 | `1d54d8f5` | `Rule` | `Circuit Axioms` | `a family C of nonempty subsets is the circuits of a matroid iff no member contains another (C2) and for distinct C1, C2 in C and e in C1 cap C2, C1 union C2 - e contains a circuit (C3, circuit elimination)` |
| 800 | `db358a4a` | `Rule` | `Strong Circuit Elimination` | `for circuits C1 != C2, e in C1 cap C2 and f in C1 - C2 there is a circuit C with f in C subset C1 union C2 - e` |
| 801 | `4732d8ed` | `Rule` | `Rank Axioms: r: 2**E` | `Z>=0 is a matroid rank function iff r(empty) = 0, r(A) <= r(A + x) <= r(A) + 1 (unit increase) and submodular r(A cup B) + r(A cap B) <= r(A) + r(B)` |
| 802 | `2c4c0bb3` | `Rule` | `Rank Submodular Equivalent` | `matroid rank is the unique integer submodular, monotone, normalized function with r(A) <= abs(A)` |
| 803 | `2b20f923` | `Rule` | `Closure Axioms: cl: 2**E` | `2**E is a matroid closure iff A subset cl(A), cl(cl(A)) = cl(A), A subset B => cl(A) subset cl(B), and exchange: x not in cl(A), x in cl(A + y) imply y in cl(A + x)` |
| 804 | `5aa7b4e3` | `Rule` | `Flat Axioms` | `a family F of subsets is the flats of a matroid iff E in F, F closed under intersection, and for F in F the sets covering F partition E - F` |
| 805 | `1fa89c70` | `Rule` | `Hyperplane Axioms` | `a family H of proper subsets is the hyperplanes iff no member contains another and for H1 != H2 in H and e not in H1 union H2 there is H3 in H with (H1 cap H2) + e subset H3` |
| 806 | `f3b96298` | `Rule` | `Spanning Set Axioms` | `spanning sets are the supersets of bases; a set is spanning iff its closure is E` |
| 807 | `569e22be` | `Rule` | `Greedy Algorithm Axiom` | `a hereditary family I is a matroid independence system iff the greedy algorithm finds a max weight independent set for every nonnegative weight function (Rado-Edmonds)` |
| 808 | `522ce8de` | `Rule` | `Matroid Rank Value` | `r(M) = size of every basis; r(A) = max abs(I) over independent I subset A` |
| 809 | `511e4225` | `Rule` | `Cryptomorphism Counts` | `independent sets, bases, circuits, rank, closure, flats, hyperplanes, spanning sets, open sets, cocircuits, and the greedy axiom are cryptomorphic descriptions of the same object` |
| 810 | `5a0bf05c` | `Rule` | `Loop And Coloop` | `loop is an element in no basis (a circuit of size 1); coloop (isthmus) is an element in every basis` |
| 811 | `435a4b1b` | `Rule` | `Parallel Elements` | `two non-loop elements are parallel if they form a circuit of size 2; parallelism is an equivalence relation on non-loops` |
| 812 | `7911d539` | `Rule` | `Simple Matroid` | `no loops and no parallel pairs; every matroid has a simplification (delete loops, keep one element per parallel class) with the same lattice of flats` |
| 813 | `d7243828` | `Rule` | `Matroid Connectivity` | `M is connected if every pair of elements lies in a common circuit; every matroid is a direct sum of connected components` |
| 814 | `90fd376f` | `Rule` | `Direct Sum` | `M1 + M2 has independent sets I1 union I2 with Ii independent in Mi; rank is additive` |


#### P08.C02 Matroid Duality And Minors  (leaves 815..830, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 815 | `7476b359` | `Rule` | `Dual Matroid` | `M* has bases {E - B : B a basis of M}; rank r*(A) = abs(A) - r(M) + r(E - A); (M*)* = M` |
| 816 | `eab3fbb7` | `Rule` | `Dual Circuits` | `circuits of M* are the cocircuits of M (minimal sets meeting every basis, complements of hyperplanes)` |
| 817 | `2480193d` | `Rule` | `Dual Rank` | `r(M) + r(M*) = abs(E)` |
| 818 | `73c33413` | `Rule` | `Planar Graph Duality` | `for a connected planar graph G with plane dual G*, M(G*) = M(G)* (Whitney)` |
| 819 | `bd72fbeb` | `Rule` | `Whitney Planarity` | `a graph is planar iff its cycle matroid has a graphic dual (equivalently the dual of M(G) is graphic)` |
| 820 | `bf40c974` | `Rule` | `Deletion And Contraction` | `M \ e has independent sets of M avoiding e; M / e has independent sets I with I + e independent (for non-loop e); (M \ e)* = M* / e` |
| 821 | `d12ae54e` | `Rule` | `Minor` | `a minor is obtained by sequence of deletions and contractions in any order` |
| 822 | `aaf82775` | `Rule` | `Excluded Minor U_(2,4)` | `a matroid is binary iff it has no U_(2,4)-minor (Tutte 1958)` |
| 823 | `8c695d1b` | `Rule` | `Excluded Minors Regular` | `a matroid is regular (representable over every field) iff it has no U_(2,4), F7 or F7*-minor (Tutte)` |
| 824 | `57c4aa97` | `Rule` | `Excluded Minors Graphic` | `a matroid is graphic iff it has none of U_(2,4), F7, F7*, M*(K5), M*(K_(3,3)) as a minor (Tutte 1959)` |
| 825 | `67ea35b9` | `Rule` | `Excluded Minors Cographic` | `cographic iff none of U_(2,4), F7, F7*, M(K5), M(K_(3,3)) as a minor` |
| 826 | `d306f2ac` | `Rule` | `Excluded Minors Ternary` | `a matroid is representable over GF(3) iff no U_(2,5), U_(3,5), F7 or F7* as a minor (Reid, Bixby, Seymour)` |
| 827 | `ea2b6b73` | `Rule` | `Excluded Minors GF(4)` | `exactly 7 excluded minors for GF(4) representability (Geelen-Gerards-Kapoor 2000): U_(2,6), U_(4,6), P_6, F7-, (F7-)*, P_8, P_8''` |
| 828 | `0e2de2b6` | `Rule` | `Excluded Minors GF(5)` | `conjecture finitely many (Rota's conjecture) known for GF(4), proven for all finite fields by Geelen-Gerards-Whittle (announced, 2014, not fully published)` |
| 829 | `719c1e81` | `Rule` | `Rota Conjecture` | `for each finite field F there are only finitely many excluded minors for F-representability (Geelen-Gerards-Whittle)` |
| 830 | `7f36c5d9` | `Rule` | `Excluded Minors Real` | `representability over the reals has infinitely many excluded minors (including non-Pappus, Vamos); no finite characterization` |


#### P08.C03 Matroid Representability  (leaves 831..864, 34 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 831 | `2a91b7c5` | `Rule` | `Linear Representation` | `M[A] on the columns of a matrix A over a field F with independent sets the linearly independent column sets` |
| 832 | `822fecf3` | `Rule` | `Representable Matroid Dual` | `if M is represented by [I \| D] then M* is represented by [-D^T \| I]` |
| 833 | `e9f4b39c` | `Rule` | `Binary Matroid` | `representable over GF(2); circuit space is the cycle space; symmetric difference of circuits is a disjoint union of circuits` |
| 834 | `f46d407e` | `Rule` | `Binary Characterizations` | `M binary iff no U_(2,4)-minor iff the symmetric difference of two circuits contains a circuit iff every circuit meets every cocircuit in an even number of elements` |
| 835 | `5fc8a1f0` | `Rule` | `Ternary Matroid Uniqueness` | `a ternary matroid has at most one representation over GF(3) up to projective equivalence (Brylawski-Lucas)` |
| 836 | `82067bd9` | `Rule` | `Binary Representation Uniqueness` | `a binary matroid has a unique representation over GF(2) up to row operations (Brylawski-Lucas)` |
| 837 | `d3699e51` | `Rule` | `Regular Matroid` | `representable over all fields; equivalent to totally unimodular matrix representation (Tutte)` |
| 838 | `8fe2e23b` | `Rule` | `Totally Unimodular Matrix` | `every square submatrix has determinant 0, +1 or -1; network matrices, incidence matrices of bipartite graphs and directed graphs are examples` |
| 839 | `b16cab6a` | `Rule` | `Seymour Decomposition` | `every regular matroid is built from graphic, cographic and the exceptional matroid R10 by 1-, 2- and 3-sums (Seymour 1980)` |
| 840 | `19ce4774` | `Rule` | `R10 Matroid` | `the regular matroid on 10 elements rank 5 with automorphism group of order 320 (not graphic or cographic)` |
| 841 | `e8c5ef5d` | `Rule` | `Graphic Matroid` | `cycle matroid M(G) with E as edges, independent sets the forests, rank r(A) = abs(V) - number of components of (V,A), circuits the cycles` |
| 842 | `0488699f` | `Rule` | `Graphic Matroid Rank` | `r(M(G)) = n - c(G) for a graph with n vertices and c components` |
| 843 | `8cf88939` | `Rule` | `Graphic Matroid Duality` | `bonds (minimal cuts) are the circuits of the dual (cographic matroid)` |
| 844 | `5caae47b` | `Rule` | `Cographic Matroid` | `M*(G) with circuits the bonds; independent sets are edge sets whose removal leaves G connected` |
| 845 | `90d1a497` | `Rule` | `Bicircular Matroid` | `independent sets are edge sets each component with at most one cycle; rank is n minus the number of acyclic components` |
| 846 | `bea4b982` | `Rule` | `Frame Matroid` | `gain-graph matroids including signed-graphic matroid (Zaslavsky), with independent sets balanced-cycle-free ones` |
| 847 | `57bd1db6` | `Rule` | `Transversal Matroid` | `independent sets of E that are partial transversals (matched into) of a set system A_1..A_m; rank given by the deficiency form of Hall's theorem (Edmonds-Fulkerson)` |
| 848 | `ba3c5d9d` | `Rule` | `Gammoid` | `independent sets are the sets linkable by vertex-disjoint paths from a fixed set S in a digraph; duals of transversal matroids are strict gammoids` |
| 849 | `13cfeac8` | `Rule` | `Strict Gammoid Duality` | `strict gammoids are exactly the duals of transversal matroids (Ingleton-Piff, Mason)` |
| 850 | `95aa2667` | `Rule` | `Laminar Matroid` | `independent sets I with abs(I cap A) <= c(A) on a laminar family; includes partition matroid` |
| 851 | `583c5dd7` | `Rule` | `Partition Matroid` | `independent sets are subsets with at most k_i elements from each block of a partition, a direct sum of uniform matroids` |
| 852 | `64131d25` | `Rule` | `Uniform Matroid` | `U_(r,n) has all subsets of size at most r independent; bases C(n,r); circuits are the (r+1)-subsets` |
| 853 | `7d87abee` | `Rule` | `Uniform Matroid Rank Duals` | `U_(r,n)* = U_(n-r,n); U_(n,n) free matroid (all elements coloops), U_(0,n) loops` |
| 854 | `f3cf3527` | `Rule` | `Uniform Matroid Minors` | `U_(r,n) \ e = U_(r,n-1) and U_(r,n) / e = U_(r-1,n-1) for 0 < r < n` |
| 855 | `0a297d2d` | `Rule` | `Free Matroid` | `all subsets independent; r(A) = abs(A)` |
| 856 | `c75b2305` | `Rule` | `Binary Uniform Matroids` | `U_(0,n), U_(n,n), U_(1,n) (n>=1), U_(n-1,n) and U_(2,3) are binary; U_(2,4) is the smallest non-binary matroid (excluded minor)` |
| 857 | `d578e41d` | `Rule` | `Algebraic Matroid` | `independent sets are algebraically independent sets of elements of a field extension; linear matroids over char 0 are algebraic` |
| 858 | `e92eaf37` | `Rule` | `Vamos Matroid` | `rank 4 on 8 elements, 65 bases (70 four-sets minus 5 circuit-hyperplanes), not representable over any field (Ingleton inequality fails)` |
| 859 | `90af9176` | `Rule` | `Fano Matroid F7` | `rank 3 on 7 points, 7 three-point lines, 28 bases; binary representable but over GF(2) only and over fields of characteristic 2` |
| 860 | `875bdaa3` | `Rule` | `Non-Fano Matroid F7-` | `Fano with one line relaxed, representable over every field except characteristic 2; 29 bases` |
| 861 | `caf3c45e` | `Rule` | `Pappus Matroid` | `rank 3 on 9 points with 9 lines; representable over every field with a commutative structure, non-Pappus is not representable over any field` |
| 862 | `672fa3ac` | `Rule` | `Non-Pappus Matroid` | `Pappus matroid with one 3-point line relaxed; representable only over skew fields (division rings noncommutative)` |
| 863 | `2e9e4570` | `Rule` | `Desargues Matroid` | `rank 3 on 10 points with 10 lines of 3 points; representable over every field and division ring, not over projective planes failing Desargues` |
| 864 | `8ef52dd2` | `Rule` | `Perles Configuration Matroid` | `rank 3 on 9 points forming a configuration representable only with irrational coordinates (involving sqrt 5)` |


#### P08.C04 Matroid Rank And Lattice Of Flats  (leaves 865..872, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 865 | `ba741eb8` | `Rule` | `Geometric Lattice` | `the lattice of flats of a simple matroid; finite atomistic semimodular lattice (equivalently a geometric lattice)` |
| 866 | `7553fd6a` | `Rule` | `Geometric Lattice Rank Function` | `rank of a flat is its matroid rank; semimodular r(x) + r(y) >= r(x meet y) + r(x join y)` |
| 867 | `4e8a86df` | `Rule` | `Whitney Numbers First Kind` | `w_k = sum over flats F of rank k of mu(0,F); signs alternate; the characteristic polynomial chi_M(t) = sum_k w_k * t**(r - k)` |
| 868 | `f794e51d` | `Rule` | `Whitney Numbers Second Kind Matroid` | `W_k = number of flats of rank k; Dowling-Wilson top-heavy bound W_k <= W_(r-k) for 0 <= k <= r/2` |
| 869 | `8dfedc1e` | `Rule` | `Heron-Rota-Welsh Conjecture` | `the coefficients of the characteristic polynomial of a matroid, in absolute value, form a log-concave sequence (Adiprasito-Huh-Katz 2018 via Hodge theory for matroids)` |
| 870 | `054c4386` | `Rule` | `Rota Top-Heavy Conjecture` | `the Whitney numbers of the second kind of a geometric lattice are unimodal (Huh-Wang for representable ones; general: Braden-Huh-Matherne-Proudfoot-Wang 2020)` |
| 871 | `e304ee9a` | `Rule` | `Matroid Basis Exchange Graph` | `bases adjacent when they differ by one exchange; connected with diameter r*(n - r) at most and the basis graph of a matroid is Hamiltonian (Holzmann-Harary)` |
| 872 | `9be1a010` | `Rule` | `Basis Graph Diameter` | `the diameter of the basis graph of a matroid equals max over bases pairs of abs(B1 - B2)` |


#### P08.C05 Matroid Counts And Small Matroids  (leaves 873..881, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 873 | `6285f455` | `Rule` | `Matroid Count Labelled` | `number of matroids on a labelled ground set of size n = 0..5: 1, 2, 5, 16, 68, 406 (OEIS A058673), n = 6: 3807, n = 7: 75164` |
| 874 | `101739d6` | `Rule` | `Matroid Count Unlabelled` | `number of matroids on n = 0..9 elements up to isomorphism: 1, 2, 4, 8, 17, 38, 98, 306, 1724, 383172 (OEIS A055545; Mayhew-Royle 2008 for n = 9)` |
| 875 | `c120c09c` | `Rule` | `Simple Matroid Count Unlabelled` | `simple matroids on n = 0..9 elements: 1, 1, 1, 2, 4, 9, 26, 101, 950, 376467 (OEIS A002773 variant; n=9: 376467)` |
| 876 | `96c893a4` | `Rule` | `Knuth Lower Bound` | `number of matroids on n elements is at least 2**(C(n,n/2)/n) (Knuth 1974); upper bound doubly exponential 2**(O(C(n,n/2)*log n/n)) (Bansal-Pendavingh-van der Pol)` |
| 877 | `f23b8364` | `Rule` | `Paving Matroid` | `all circuits of size at least r (every (r-1)-subset independent); sparse paving: also the circuit-hyperplanes pairwise intersect in at most r-2 elements` |
| 878 | `c45ac263` | `Rule` | `Sparse Paving Relaxation` | `relaxing a circuit-hyperplane of a matroid yields a matroid with one more basis; Vamos and F7- are relaxations of rank-4/3 matroids` |
| 879 | `37aab0fd` | `Rule` | `Johnson Graph Paving` | `sparse paving matroids of rank r on n elements correspond to independent sets of the Johnson graph J(n,r); Graham-Sloane bound C(n,r)/n for packing` |
| 880 | `0733870f` | `Rule` | `Circuit Hyperplane Relaxation` | `M relaxing a circuit-hyperplane H gives M' with bases B(M) + H; Tutte polynomial T_M' = T_M - xy + x + y` |
| 881 | `9951930a` | `Rule` | `Tutte Polynomial Relaxation Formula` | `relaxing a circuit-hyperplane changes T by x + y - x*y (Merino-de Mier-Noy)` |


#### P08.C06 Matroid Greedy Algorithm And Optimization  (leaves 882..901, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 882 | `effc0e1a` | `Rule` | `Greedy Algorithm Matroid` | `sort elements by weight descending and add each if independence is preserved; returns a maximum weight basis; cost O(m log m + m * oracle)` |
| 883 | `959f1f25` | `Rule` | `Greedy Optimality Theorem` | `the greedy algorithm solves max weight independent set for every weight function iff the system is a matroid (Rado, Edmonds)` |
| 884 | `8bbffa68` | `Rule` | `Kruskal As Greedy` | `minimum spanning tree is the greedy algorithm on the graphic matroid, O(m log n) with union-find` |
| 885 | `11e86142` | `Rule` | `Matroid Base Polytope` | `conv of incidence vectors of bases = {x : x(A) <= r(A) for all A, x(E) = r(E), x >= 0} (Edmonds); vertices are the bases and edges are basis exchanges` |
| 886 | `898f7991` | `Rule` | `Matroid Independence Polytope` | `P_I = {x >= 0 : x(A) <= r(A) for all A subset E} has integer vertices (the independent set incidence vectors)` |
| 887 | `a5a4450f` | `Rule` | `Matroid Polytope Facets` | `facets of the base polytope of a connected matroid correspond to flats F with M\|F and M/F connected plus coloop-free constraints (Feichtner-Sturmfels)` |
| 888 | `938e4842` | `Rule` | `Matroid Intersection Theorem` | `max abs(I) over common independent sets I of M1, M2 equals min over A subset E of r1(A) + r2(E - A) (Edmonds)` |
| 889 | `d7473293` | `Rule` | `Matroid Intersection Algorithm` | `augmenting path in the exchange graph; O(n*r**1.5)-type oracle calls with the Cunningham approach, O(n*r**2) with Edmonds` |
| 890 | `16a842dd` | `Rule` | `Weighted Matroid Intersection` | `max weight common independent set found by weight-splitting or shortest augmenting paths (Frank)` |
| 891 | `c8c5cb52` | `Rule` | `Matroid Intersection Polytope` | `P_I(M1) intersect P_I(M2) is integral (Edmonds), a total dual integrality statement` |
| 892 | `d1eec096` | `Rule` | `Matroid Union Theorem` | `M1 v M2 with independent sets I1 union I2 is a matroid with rank r(A) = min over B subset A of (r1(B) + r2(B) + abs(A - B)) (Nash-Williams, Edmonds)` |
| 893 | `bd0c7d73` | `Rule` | `Rado Theorem` | `a family of sets A_1..A_m has an independent transversal iff for every J subset {1..m}, r(union_(j in J) A_j) >= abs(J)` |
| 894 | `ea544fbf` | `Rule` | `Matroid Partition` | `ground set partitioned into k independent sets iff abs(A) <= k*r(A) for all A (Edmonds); graph arboricity via Nash-Williams` |
| 895 | `72df60ba` | `Rule` | `Nash-Williams Arboricity` | `the minimum number of forests covering the edges of G is max over subgraphs H of ceil(e(H)/(v(H) - 1))` |
| 896 | `1affa38d` | `Rule` | `Nash-Williams Tutte Tree Packing` | `G has k edge-disjoint spanning trees iff for every partition P of V the number of edges between parts is at least k*(abs(P) - 1) (Tutte 1961, Nash-Williams 1961)` |
| 897 | `738d3bf4` | `Rule` | `Matroid Base Packing Covering` | `a matroid has k disjoint bases iff abs(E - A) >= k*(r(M) - r(A)) for all A (Edmonds)` |
| 898 | `97797ee3` | `Rule` | `Submodular Function Minimization` | `matroid polytope membership reduces to min over A of r(A) - x(A) (polynomial by Grotschel-Lovasz-Schrijver or combinatorial Schrijver/Iwata-Fleischer-Fujishige)` |
| 899 | `77d7fbee` | `Rule` | `Matroid Secretary Problem` | `online selection from a matroid with random order; constant competitive algorithm known for graphic, transversal, laminar; general matroids O(log log r) competitive (Lachish, Feldman-Svensson-Zenklusen)` |
| 900 | `2b7266a6` | `Rule` | `Matroid Parity` | `given pairs of elements, find the largest set of pairs whose union is independent; polynomial for linear matroids (Lovasz 1980) and exponential in the oracle model (Jensen-Korte)` |
| 901 | `696dde77` | `Rule` | `Matroid Parity Cost` | `Lovasz matroid parity for linear matroids in O(m*r**omega) via algebraic algorithms (Gabow-Stallmann, Cheung-Lau-Leung)` |


#### P08.C07 Tutte Polynomial And Matroid Invariants  (leaves 902..926, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 902 | `34322a3e` | `Rule` | `Tutte Polynomial Definition` | `T_M(x,y) = sum over A subset E of (x-1)**(r(E) - r(A)) * (y-1)**(abs(A) - r(A))` |
| 903 | `96bfbb6c` | `Rule` | `Tutte Polynomial Deletion-Contraction` | `T_M = T_(M\e) + T_(M/e) for e neither loop nor coloop; T_M = x*T_(M/e) for a coloop e; T_M = y*T_(M\e) for a loop e (Tutte-Grothendieck)` |
| 904 | `0262b38b` | `Rule` | `Tutte Polynomial Recipe Theorem` | `any function satisfying the deletion-contraction with a, b parameters is an evaluation of the Tutte polynomial (Brylawski)` |
| 905 | `ee6cb513` | `Rule` | `Tutte Polynomial Duality` | `T_(M*)(x,y) = T_M(y,x)` |
| 906 | `6b3cc74d` | `Rule` | `Tutte Polynomial Direct Sum` | `T_(M1+M2) = T_M1 * T_M2` |
| 907 | `21a12987` | `Rule` | `Tutte Polynomial Bases` | `T_M(1,1) = number of bases; T_M(2,1) = number of independent sets; T_M(1,2) = number of spanning sets; T_M(2,2) = 2**abs(E)` |
| 908 | `ec2caf97` | `Rule` | `Tutte Polynomial Forests` | `T_G(2,1) = number of forests of G, T_G(1,2) = number of connected spanning subgraphs, T_G(1,1) = number of spanning trees` |
| 909 | `e7a2e17e` | `Rule` | `Tutte Polynomial Acyclic Orientations` | `T_G(2,0) = number of acyclic orientations; T_G(0,2) = number of totally cyclic orientations; T_G(1,0) = acyclic orientations with unique fixed source` |
| 910 | `8d4d7813` | `Rule` | `Tutte Polynomial Chromatic` | `chromatic polynomial chi_G(t) = (-1)**(n-c) * t**c * T_G(1-t, 0)` |
| 911 | `26050589` | `Rule` | `Tutte Polynomial Flow Polynomial` | `flow polynomial F_G(t) = (-1)**(e-n+c) * T_G(0, 1-t)` |
| 912 | `84c79edd` | `Rule` | `Tutte Polynomial Reliability` | `all-terminal reliability R(p) = (1-p)**(n-1)*p**(e-n+1) * T_G(1, 1/p)` |
| 913 | `974cace8` | `Rule` | `Tutte Polynomial Jones Polynomial` | `Jones polynomial of an alternating knot is T_G(-t, -1/t) up to a monomial, G the Tait graph (Thistlethwaite)` |
| 914 | `a28a9b17` | `Rule` | `Tutte Polynomial Complexity` | `evaluating the Tutte polynomial of a graph is #P-hard except along (x-1)(y-1) = 1 and at (1,1), (-1,-1), (0,-1), (-1,0), (i,-i), (j, j**2), (j**2, j) (Jaeger-Vertigan-Welsh)` |
| 915 | `162cf580` | `Rule` | `Crapo Beta Invariant` | `beta(M) = t_(1,0) = t_(0,1); beta = 0 iff M disconnected or a loop or coloop; beta(M) = 1 iff M is series-parallel` |
| 916 | `d1d609a1` | `Rule` | `Series-Parallel Matroids` | `a connected matroid with beta = 1 is exactly a series-parallel network matroid; no U_(2,4), M(K4) minor (Brylawski)` |
| 917 | `80ac1989` | `Rule` | `Tutte Activity Expansion` | `T_M(x,y) = sum over bases B of x**i(B) * y**e(B) with internal and external activity (Tutte, Crapo)` |
| 918 | `669af6c2` | `Rule` | `Tutte Polynomial Of Uniform` | `T_(U_(r,n))(x,y) = sum_(i=1..r) C(n-i-1,r-i)*x**i + sum_(j=1..n-r) C(n-j-1,n-r-j)*y**j for 0 < r < n` |
| 919 | `37ffd848` | `Rule` | `Tutte Polynomial Of Cycle` | `T_(C_n)(x,y) = x**(n-1) + x**(n-2) + ... + x + y` |
| 920 | `682bceec` | `Rule` | `Matroid Characteristic Polynomial` | `chi_M(t) = (-1)**r(M) * T_M(1-t, 0) = sum over A subset E of (-1)**abs(A) * t**(r(M) - r(A))` |
| 921 | `4297dea7` | `Rule` | `Matroid Characteristic Polynomial Factor` | `(t - 1) divides chi_M(t) for a matroid with at least one element and no loops` |
| 922 | `742ddf62` | `Rule` | `Matroid Characteristic Polynomial Free` | `supersolvable (modular chain) lattices factor chi(t) = prod (t - e_i) with positive integer roots (Stanley)` |
| 923 | `50385166` | `Rule` | `Orlik-Solomon Matroid Link` | `Poincare polynomial of an arrangement complement is the characteristic polynomial pi(t) = (-t)**r * chi(-1/t) of the matroid of normals` |
| 924 | `b87c4487` | `Rule` | `Matroid Broken Circuit Complex` | `the broken circuit complex has f-vector given by abs(Whitney numbers of the first kind) (Whitney, Rota, Wilf)` |
| 925 | `1b0a5065` | `Rule` | `Broken Circuit Theorem` | `chi_M(t) = sum_(k) (-1)**k * (number of k-subsets of E containing no broken circuit) * t**(r - k) (Whitney)` |
| 926 | `7de80d00` | `Rule` | `Bjorner NBC Basis` | `nbc bases (bases with no broken circuit) count abs(T_M(1,0)) equal the number of regions beyond the bounded count` |


### Part P09 — ORIENTED MATROIDS, POLYMATROIDS AND RELATED STRUCTURES  (leaves 927..991)


#### P09.C01 Oriented Matroid Axioms  (leaves 927..951, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 927 | `3cf3ef52` | `Rule` | `Chirotope Definition: chi: E**r` | `{-1, 0, +1} is the chirotope of a rank r oriented matroid if it is alternating, not identically zero, and satisfies the 3-term Grassmann-Plucker relations (and the underlying support defines a matroid)` |
| 928 | `b4c77580` | `Rule` | `Chirotope Of Vector Configuration` | `chi(i_1..i_r) = sign det(v_(i_1), ..., v_(i_r)) for vectors v_i in R**r` |
| 929 | `e087e8f5` | `Rule` | `Signed Circuits` | `circuits C = (C+, C-) with C = -C allowed; elimination for oriented circuits and symmetry axioms (Bland-Las Vergnas, Folkman-Lawrence)` |
| 930 | `7bd5d25d` | `Rule` | `Covectors And Topes` | `covectors are sign vectors of linear functionals on the vector configuration; topes are the maximal covectors (regions of the central arrangement)` |
| 931 | `055e4357` | `Rule` | `Topes Count` | `the number of topes of a rank r oriented matroid of n elements in general position is 2*sum_(i=0..r-1) C(n-1,i) (Cover, Buck)` |
| 932 | `8fe95c9d` | `Rule` | `Folkman-Lawrence Topological Representation` | `every oriented matroid is represented by an arrangement of pseudospheres in S**(r-1) (Folkman-Lawrence 1978)` |
| 933 | `2b3eb66d` | `Rule` | `Euclidean Oriented Matroid` | `pseudoline arrangement in the plane corresponds to a rank 3 oriented matroid with a distinguished element at infinity` |
| 934 | `6c1caa5f` | `Rule` | `Realizable Oriented Matroids` | `non-realizable examples: rank 3 non-Pappus and Ringel configuration with 9 pseudolines; every rank 3 oriented matroid with at most 8 elements is realizable (Goodman-Pollack)` |
| 935 | `cbc447e3` | `Rule` | `Smallest Non-Realizable Oriented Matroid` | `the smallest non-realizable (simple) rank 3 oriented matroid has 9 elements (non-Pappus)` |
| 936 | `5301f1de` | `Rule` | `Mnev Universality` | `realization spaces of rank 3 oriented matroids can be homotopy equivalent to any primary semialgebraic set over Z (Mnev 1988)` |
| 937 | `806b3500` | `Rule` | `Realizability Complexity` | `deciding realizability of an oriented matroid is complete for the existential theory of the reals (Mnev, Shor, Richter-Gebert)` |
| 938 | `756047db` | `Rule` | `Oriented Matroid Duality` | `the dual of an oriented matroid has chirotope chi*(i_1..i_(n-r)) = sign(sigma) chi(complement); vectors and covectors interchange` |
| 939 | `debaa853` | `Rule` | `Sign Vector Composition` | `X o Y has X_e if X_e != 0 else Y_e; covectors are closed under composition` |
| 940 | `3582c610` | `Rule` | `Oriented Matroid Elimination` | `for covectors X, Y and e with X_e = -Y_e != 0 there is a covector Z with Z_e = 0 and Z_f = (X o Y)_f where X_f != -Y_f` |
| 941 | `ef21649e` | `Rule` | `Oriented Matroid Bland Lemma` | `the signed circuits meet the covectors orthogonally (orthogonality: supports meeting in a nonempty set have sign agreeing and disagreeing elements)` |
| 942 | `50155b0f` | `Rule` | `Oriented Matroid Linear Programming` | `the simplex pivot rule of Bland (smallest index) terminates without cycling for any oriented matroid program` |
| 943 | `397639c2` | `Rule` | `Bland Rule` | `choose the lowest index entering and leaving variable among eligible; guarantees finite termination of the simplex method on degenerate problems` |
| 944 | `3f0e3d2b` | `Rule` | `Oriented Matroid Programming Hirsch` | `oriented matroid programming with the simplex method has exponential diameter-type lower bounds under arbitrary pivots; the combinatorial analog of Hirsch fails (Santos)` |
| 945 | `87eef8b0` | `Rule` | `Oriented Matroid Higher Bruhat` | `single-element extensions of the alternating oriented matroid correspond to elements of the higher Bruhat order B(n, k) (Manin-Schechtman, Ziegler)` |
| 946 | `5e7e7a11` | `Rule` | `Zonotopal Tilings And Oriented Matroids` | `fine zonotopal tilings of a zonotope Z(V) are in bijection with single-element liftings of the oriented matroid of V (Bohne-Dress theorem)` |
| 947 | `f37644eb` | `Rule` | `Bohne-Dress Theorem` | `zonotopal tilings of the zonotope Z(V) correspond bijectively to one-element liftings of the oriented matroid of V` |
| 948 | `72948fd4` | `Rule` | `Oriented Matroid Higher Order` | `positroids are oriented matroids whose maximal minors are all nonnegative; they stratify the totally nonnegative Grassmannian (Postnikov)` |
| 949 | `bf2cdf5a` | `Rule` | `Totally Nonnegative Grassmannian` | `Gr(k,n) with all Plucker coordinates >= 0; cells indexed by Le-diagrams (Postnikov) and cluster structure of Gr(2,n) triangulations` |
| 950 | `f2fa74b1` | `Rule` | `Gr(2,n) Cluster Algebra` | `cluster variables correspond to diagonals of the n-gon; clusters to triangulations (Catalan(n-2) clusters)` |
| 951 | `40a1a895` | `Rule` | `Amplituhedron` | `image of the totally nonnegative Grassmannian under positive linear map; geometric formulation of scattering amplitudes (Arkani-Hamed-Trnka)` |


#### P09.C02 Polymatroids And Submodular Systems  (leaves 952..991, 40 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 952 | `9f3e2c08` | `Rule` | `Polymatroid: f: 2**E` | `R>=0 with f(empty) = 0, monotone and submodular; polymatroid polytope P_f = {x >= 0 : x(A) <= f(A)}` |
| 953 | `5623ba05` | `Rule` | `Polymatroid Greedy` | `max c.x over P_f solved by the greedy algorithm sorting c decreasingly; vertices are integral for integer f (Edmonds)` |
| 954 | `99129d9c` | `Rule` | `Polymatroid Intersection` | `max x(E) over P_f cap P_g equals min over A of f(A) + g(E - A) (Edmonds)` |
| 955 | `c0abe47f` | `Rule` | `Submodular Polyhedron` | `P(f) = {x : x(A) <= f(A) for all A}; base polyhedron B(f) = P(f) cap {x(E) = f(E)} has vertices from greedy chains (Edmonds-Lovasz-Fujishige)` |
| 956 | `f6c5f29d` | `Rule` | `Lovasz Extension` | `f^(x) = sum_i x_(pi(i)) * (f(S_i) - f(S_(i-1))) is convex iff f is submodular; minimization of submodular f equals minimization of f^ over [0,1]**n` |
| 957 | `b0407e1d` | `Rule` | `Submodular Minimization Algorithms` | `Grotschel-Lovasz-Schrijver ellipsoid, Iwata-Fleischer-Fujishige and Schrijver combinatorial algorithms in O(n**5*EO + n**6); Lee-Sidford-Wong cutting plane O(n**3*log**2 n*EO + n**4*polylog)` |
| 958 | `f3a3978d` | `Rule` | `Submodular Maximization Greedy` | `monotone submodular maximization under a cardinality constraint is approximated within 1 - 1/e by greedy (Nemhauser-Wolsey-Fisher), tight unless P = NP (Feige)` |
| 959 | `50af660c` | `Rule` | `Submodular Matroid Constraint` | `continuous greedy plus pipage/swap rounding gives 1 - 1/e for monotone submodular maximization over a matroid (Calinescu-Chekuri-Pal-Vondrak)` |
| 960 | `5da1c1a4` | `Rule` | `Delta-Matroid` | `family of feasible sets F with symmetric exchange: for A, B in F and x in A delta B there is y in A delta B with A delta {x,y} in F (Bouchet)` |
| 961 | `8d00ec2b` | `Rule` | `Delta-Matroid Examples` | `even delta-matroids include the skew-symmetric matrix principal-minor delta-matroid and the matchable-sets delta-matroid of a graph (sets of vertices coverable by matching)` |
| 962 | `a08e2662` | `Rule` | `Greedoid` | `set system (E,F) with accessibility and exchange; includes matroids, antimatroids (convex geometries) and branching greedoids (Korte-Lovasz)` |
| 963 | `8f1a5fb3` | `Rule` | `Antimatroid` | `greedoid closed under union; equivalent to convex geometry with the anti-exchange closure; examples: convex sets of points, shelling of posets` |
| 964 | `d1c0821e` | `Rule` | `Convex Geometry` | `closure with the anti-exchange property; extreme points and Krein-Milman type properties; Caratheodory number` |
| 965 | `8d8c9779` | `Rule` | `Valuated Matroid` | `function omega on bases satisfying valuated exchange; tropical Plucker vectors (Dress-Wenzel)` |
| 966 | `89691e32` | `Rule` | `Tropical Linear Space` | `tropicalization of a linear space is a polyhedral complex dual to a regular matroid subdivision of the matroid polytope (Speyer, Kapranov)` |
| 967 | `0e370f40` | `Rule` | `Matroid Subdivision` | `regular subdivisions of the matroid base polytope into matroid polytopes correspond to tropical linear spaces; Dressian Dr(k,n) contains the tropical Grassmannian Gr(k,n)` |
| 968 | `73d58a2d` | `Rule` | `Dressian And Grassmannian` | `for Gr(2,n) the tropical Grassmannian equals the space of phylogenetic trees with n leaves, a fan with (2n-5)!! maximal cones` |
| 969 | `2dc7ee84` | `Rule` | `Phylogenetic Trees Count` | `number of binary unrooted trees with n labelled leaves is (2n-5)!! = 1, 3, 15, 105, 945 for n = 3..7` |
| 970 | `472fc1f8` | `Rule` | `Matroid Bergman Fan` | `the Bergman fan of a matroid M is the support of the tropical linear space; dimension r - 1 and of pure type (Ardila-Klivans)` |
| 971 | `b0238878` | `Rule` | `Lorentzian Polynomials` | `homogeneous polynomials with nonnegative coefficients whose Hessians have exactly one positive eigenvalue; basis generating polynomials of matroids are Lorentzian (Branden-Huh)` |
| 972 | `23e3571e` | `Rule` | `Mason Ultra Log-Concavity` | `the numbers I_k of independent sets of size k of a matroid on n elements satisfy I_k**2 >= (1 + 1/k)*(1 + 1/(n-k))*I_(k-1)*I_(k+1) (Mason conjecture; Anari-Liu-Oveis Gharan-Vinzant, Branden-Huh)` |
| 973 | `bbfb4179` | `Rule` | `Dowling-Wilson Top-Heavy` | `the numbers W_k of rank-k flats of a rank r geometric lattice satisfy W_k <= W_(r-k) for 0 <= k <= r/2 (Dowling-Wilson 1974-75)` |
| 974 | `9461f3b9` | `Rule` | `Matroid Counts Simple Unlabelled` | `simple matroids on n = 0..9 elements up to isomorphism: 1, 1, 1, 2, 4, 9, 26, 101, 950, 376467` |
| 975 | `fe273b71` | `Rule` | `Simple Pseudoline Arrangement Counts` | `simple arrangements of n pseudolines in the projective plane (reorientation classes of simple rank 3 oriented matroids) for n = 3..11: 1, 1, 1, 4, 11, 135, 4382, 312356, 41848591` |
| 976 | `2b2bbeb7` | `Rule` | `Realizable Order Types` | `numbers of order types of n points in general position in the plane realizable by points for n = 3..10: 1, 2, 3, 16, 135, 3315, 158817, 14309547 (Aichholzer-Aurenhammer-Krasser)` |
| 977 | `0e736a64` | `Rule` | `Neighbourly 4-Polytope Counts` | `combinatorial types of neighbourly 4-polytopes with 8 vertices: 3; with 9 vertices: 23 (Altshuler-Steinberg)` |
| 978 | `ee0ecc37` | `Rule` | `Tutte Polynomial Potts Link` | `the partition function of the q-state Potts model on G is Z_G(q,v) = q**c * v**(n-c) * T_G(1 + q/v, 1 + v) (Fortuin-Kasteleyn)` |
| 979 | `35f9e58d` | `Rule` | `Tutte Polynomial Coefficient Sign` | `all coefficients of T_M(x,y) are nonnegative integers (Crapo, via the activity expansion)` |
| 980 | `9be748e1` | `Rule` | `Cube Section Volume` | `every central hyperplane section of the unit cube [-1/2,1/2]**d has (d-1)-volume between 1 and sqrt(2) (Hensley, Ball)` |
| 981 | `a8e49742` | `Rule` | `Weaire-Phelan Foam` | `the Weaire-Phelan structure of an irregular dodecahedron and a tetrakaidecahedron partitions space into equal-volume cells with about 0.3 percent less surface area than Kelvin's truncated-octahedron foam` |
| 982 | `95113695` | `Rule` | `Delaunay Triangulation Three-Dimensional` | `Delaunay triangulation of n points in R**3 has O(n**2) tetrahedra worst case and Theta(n) for random points (expected about 6.77 n tetrahedra for Poisson points)` |
| 983 | `79d20008` | `Rule` | `Reduced Euler Characteristic Value` | `reduced chi = chi - 1 = sum_(i >= -1) (-1)**i * f_i with f_(-1) = 1 counting the empty face, equal to the alternating sum of reduced Betti numbers` |
| 984 | `4c55fda8` | `Rule` | `Euler Characteristic Of Join Formula` | `reduced chi(A * B) = - reduced chi(A) * reduced chi(B)` |
| 985 | `7802fa17` | `Rule` | `Hull Of Random Points In A Polygon` | `the expected number of hull vertices of n uniform random points in a convex k-gon is (2k/3)*log n + O(1) (Renyi-Sulanke)` |
| 986 | `0d15754e` | `Rule` | `Hull Of Random Points In A Disc` | `the expected number of hull vertices of n uniform random points in a disc grows as c*n**(1/3) (Renyi-Sulanke)` |
| 987 | `f0fe9138` | `Rule` | `Delaunay Spanner Ratio` | `the Delaunay triangulation of a planar point set has stretch factor at most 1.998 (Xia) and at least 1.5846 (Xia-Zhang)` |
| 988 | `04feb512` | `Rule` | `Spanner Greedy Theorem` | `the greedy t-spanner for t = 1 + eps has O(n/eps**d) edges for points in R**d and total weight O(weight of MST/eps**d)` |
| 989 | `a3a16af8` | `Rule` | `Sylvester-Gallai Ordinary Lines` | `n non-collinear points in the plane determine at least 3n/7 ordinary lines (Kelly-Moser) and at least n/2 for large even n (Green-Tao)` |
| 990 | `40391310` | `Rule` | `Lenstra Integer Programming Cost` | `Lenstra 1983 gives integer programming in fixed dimension d in polynomial time; Kannan improves the dimension dependence to d**(O(d))` |
| 991 | `78eac57d` | `Rule` | `Heesch Number Record` | `the largest known Heesch number of a polygonal tile is 6 (Bojarski) and the question whether any finite value exceeds it is open` |


### Part P10 — FALLBACK AND APPROXIMATION METHODS: DISCRETE GEOMETRY AND MATROIDS  (leaves 992..1104)


#### P10.C01 Diagnosis And Method Selection  (leaves 992..996, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 992 | `3eaaae05` | `Rule` | `Fallback Decision By Task` | `exact combinatorial structure (face lattice, Delaunay, arrangement cells) needs robust predicates or exact arithmetic; counting (lattice points, volume, regions) needs Barvinok-type exact or sampling estimates; nearest neighbour or range problems in high dimension need approximate structures; matroid optimisation needs only an independence oracle` |
| 993 | `532afaa9` | `Rule` | `Fallback Dimension Switch` | `output size of hulls, Delaunay and arrangements grows as n**floor(d/2), n**ceil(d/2) and n**d, so for d above about 4 to 6 switch from exact structure to sampling, sketching or approximate answers` |
| 994 | `90e81f47` | `Rule` | `Fallback Predicate Degeneracy` | `when inputs are integers or have repeated structure (cocircular, collinear), floating predicates return wrong signs; use exact or adaptive predicates plus symbolic perturbation, not tolerance epsilons` |
| 995 | `e19a1bbd` | `Rule` | `Fallback Output Sensitivity` | `prefer output-sensitive methods (Chan O(n log h), Clarkson-Shor expected bounds) when h or the output k is much smaller than the worst case` |
| 996 | `377c7566` | `Rule` | `Fallback Oracle Model` | `for matroids given by an independence or rank oracle, all polynomial algorithms (greedy, intersection, union, parity for linear) use O(poly(n,r)) oracle calls; when only a representation matrix is available, rank computation is O(r**omega) per oracle` |


#### P10.C02 Robust Predicates And Exact Geometric Computation  (leaves 997..1011, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 997 | `31f96442` | `Rule` | `Orientation Predicate` | `orient2d(a,b,c) = sign((a_x - c_x)*(b_y - c_y) - (a_y - c_y)*(b_x - c_x)); in double precision the plain evaluation has relative error up to about 3*eps*(abs(detleft) + abs(detright)) with eps = 2**-53` |
| 998 | `11b280d5` | `Rule` | `Shewchuk Static Filter` | `if abs(det) > (3 + 16*eps)*eps*(abs(detleft) + abs(detright)) the floating sign is correct (Shewchuk orient2d stage A bound); otherwise escalate` |
| 999 | `09acc6e1` | `Rule` | `Shewchuk Adaptive Predicates` | `orient2d, orient3d, incircle, insphere evaluated in stages A, B, C, D with expansion arithmetic; the exact result is returned and most inputs exit at stage A with about 2 to 3 times the cost of the naive evaluation` |
| 1000 | `679f5cc5` | `Rule` | `Floating Point Expansions` | `a number is represented as an unevaluated sum of nonoverlapping doubles (Priest, Shewchuk); two-sum and two-product (error-free transforms) give exact sums and products with 6 and 17 flops (or 2 with fma)` |
| 1001 | `c5e60f64` | `Rule` | `Two-Sum And Two-Product` | `two-sum(a,b) = (s, e) with s + e = a + b exactly in 6 flops (Knuth/Moller); two-product(a,b) = (p, e) with p + e = a*b exactly in 2 flops with fma (or 17 without, Dekker-Veltkamp splitting)` |
| 1002 | `ac40664a` | `Rule` | `Interval Filter` | `evaluate the predicate with interval arithmetic (rounded up and down); if the interval excludes zero the sign is certified; failure rate is tiny for random inputs; cost about 3 to 4 times plain floating (Bronnimann-Burnikel-Pion, Bronnimann)` |
| 1003 | `87a69b2a` | `Rule` | `Semi-Static Filter` | `precomputed bound c*eps*max(abs(input))**k on the determinant error with c from a rounding analysis; branch-free and faster than interval filters when inputs are bounded` |
| 1004 | `5c7b0480` | `Rule` | `Lazy Exact Number Types` | `Lazy_exact_nt (CGAL style) stores an interval approximation and a DAG of the exact expression; exact evaluation only when the interval is inconclusive` |
| 1005 | `0bb96079` | `Rule` | `Exact Geometric Computation Paradigm` | `all predicate outcomes are exact (Yap), constructions may be approximate if later predicates use the exact representation; guarantees combinatorial correctness of the output` |
| 1006 | `ffbc129c` | `Rule` | `Exact Predicates Rational Arithmetic` | `orient3d with rational coordinates of b bits needs integers of about 3b+3 bits; incircle3 needs about 4b+5 bits; use fixed-size big integers with static bit bounds` |
| 1007 | `30332c0e` | `Rule` | `Simulation Of Simplicity` | `Edelsbrunner-Mucke symbolic perturbation replaces coordinate x_ij by x_ij + eps**(2**(i*d - j)) so all degeneracies resolve to a consistent sign; cost small; output corresponds to a perturbed (not original) input` |
| 1008 | `6cdc1262` | `Rule` | `Perturbation Failure Modes` | `symbolic perturbation changes the topology of degenerate inputs (e.g. cocircular points get a specific Delaunay triangulation) so the output must be interpreted accordingly` |
| 1009 | `053ef2b5` | `Rule` | `Snap Rounding` | `round arrangement vertices to grid cell centres and reroute segments through hot pixels; yields a robust arrangement with small Hausdorff displacement at most half a pixel diagonal (Hobby, Greene-Yao, Guibas-Marimont)` |
| 1010 | `714068f6` | `Rule` | `Robust Boolean Operations` | `exact Boolean operations on polyhedra via Nef polyhedra or exact plane-based representations (plane-based BSP with exact predicates); cost grows with bit-length growth in cascaded operations` |
| 1011 | `1e0c265e` | `Rule` | `Sign Of Determinant Fast` | `exact sign of an n x n integer determinant by modular residues plus floating-point filter in O(n**3) with early exit; Clarkson's method iterates a low precision Gram-Schmidt for orientation predicates in higher dimensions` |


#### P10.C03 Randomized Incremental And Sampling Methods  (leaves 1012..1035, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1012 | `4398362d` | `Rule` | `Randomized Incremental Construction` | `insert objects in random order; backward analysis gives expected O(n log n) for planar Delaunay and trapezoidal maps, O(n**floor(d/2)) for hulls in R**d (Clarkson-Shor 1989, Seidel 1991)` |
| 1013 | `7ba9072a` | `Rule` | `Backward Analysis Principle` | `the expected work of inserting the k-th object equals the average over the k objects of the work of removing one, yielding sums of O(1/k)-type probabilities` |
| 1014 | `b91a237d` | `Rule` | `Conflict Graph` | `maintain for each uncreated face the list of unprocessed points seeing it and for each point the list of faces it sees; expected total update cost O(n log n) (d=2,3), the engine of Clarkson-Shor hull` |
| 1015 | `80d0f6e5` | `Rule` | `History DAG` | `point-location structure recording all created triangles with pointers to children; expected O(log n) query and O(n) space for random insertion order` |
| 1016 | `baed9e9b` | `Rule` | `Clarkson-Shor Technique` | `random sample R of size r from n objects has expected conflict-list size O(n/r) per configuration with defining set of constant size; used to bound k-sets, levels, and arrangement complexity` |
| 1017 | `18333cd0` | `Rule` | `Clarkson-Shor Bound Use` | `the number of at most k-level vertices of an arrangement of n hyperplanes in R**d is O(n**floor(d/2) * k**ceil(d/2))` |
| 1018 | `e5822ccd` | `Rule` | `Epsilon-Net Theorem` | `for a range space of VC dimension d a random sample of size O((d/eps)*log(1/eps)) is an eps-net with constant probability (Haussler-Welzl); size O(d/eps * log(d/eps) + 1/eps*log(1/delta)) for failure delta` |
| 1019 | `2732a977` | `Rule` | `Epsilon-Approximation` | `a random sample of size O((d + log(1/delta))/eps**2) is an eps-approximation (relative counts within eps) of the range space with probability at least 1 - delta (Vapnik-Chervonenkis, Talagrand)` |
| 1020 | `9bfe470b` | `Rule` | `Epsilon-Net Sizes` | `halfspaces in R**3 and pseudodisks admit eps-nets of size O(1/eps) (Matousek-Seidel-Welzl, Pyrga-Ray); for general VC dimension the O(1/eps*log(1/eps)) is tight (Komlos-Pach-Woeginger)` |
| 1021 | `fdccdae8` | `Rule` | `Cuttings` | `a (1/r)-cutting of n hyperplanes in R**d is a partition into O(r**d) simplices each crossed by at most n/r hyperplanes; exists with O(r**d) cells and computed in O(n*r**(d-1)) (Chazelle-Friedman, Chazelle)` |
| 1022 | `cecf1c09` | `Rule` | `Hierarchical Cuttings` | `constructing geometrically decreasing cuttings gives optimal partition trees for simplex range searching with O(n) space and O(n**(1-1/d)) query time (Matousek 1992)` |
| 1023 | `dc474271` | `Rule` | `Simplex Range Searching Lower Bound` | `any structure with storage m answers simplex range queries in Omega(n/m**(1/d)) time (Chazelle); partition trees are optimal up to polylog` |
| 1024 | `e083af25` | `Rule` | `Random Sampling For LP-Type Problems` | `Clarkson's algorithm solves an LP-type problem with n constraints and combinatorial dimension delta in expected O(delta*n + (delta**delta)*sqrt(n)) via iterative reweighting` |
| 1025 | `52c19480` | `Rule` | `Iterative Reweighting Clarkson` | `double the weights of violated constraints each round; terminates in O(delta*log n) rounds with sample size O(delta**2) (Clarkson 1995, Welzl)` |
| 1026 | `72aa4b5b` | `Rule` | `Sampling Estimate For Polytope Volume` | `hit-and-run or Gibbs random walk from a well-rounded body has mixing O*(d**3); volume computed with O*(d**4) membership oracle calls (Lovasz-Vempala), O*(d**3) with simulated annealing and Cousins-Vempala` |
| 1027 | `ce7d5173` | `Rule` | `Multiphase Volume Estimator` | `vol(K) = vol(K_0)*prod_(i=1..m) vol(K_i)/vol(K_(i-1)) with K_i = K intersect 2**(i/d)*B and m = O(d log d) phases; each ratio estimated by sampling uniform points in K_i` |
| 1028 | `66deb671` | `Rule` | `Volume Hardness` | `deterministic polynomial-time volume approximation within factor (c*d/log d)**d is impossible (Elekes, Barany-Furedi); randomized FPRAS exists (Dyer-Frieze-Kannan)` |
| 1029 | `5b80d0a0` | `Rule` | `Hit-and-Run Mixing` | `starting from a distribution with density bounded by M the walk in a convex body K with R-ball containment reaches total variation eps in O*(d**2*R**2/r**2) steps (Lovasz-Vempala)` |
| 1030 | `89ab221e` | `Rule` | `Counting Lattice Points Approximately` | `for rational polytopes in fixed dimension Barvinok is exact; in growing dimension use MCMC on contingency-type polytopes or sequential importance sampling (Chen-Diaconis-Holmes-Liu) with variance control by effective sample size` |
| 1031 | `977189a4` | `Rule` | `Ehrhart Estimation By Sampling` | `estimate L_P(t) by sampling uniform points from t*P cap Z**d via rejection from a bounding box; relative error eps with N = O(1/(eps**2*p)) samples where p is the lattice-point density of the box` |
| 1032 | `c83b97f6` | `Rule` | `Approximate Ehrhart Leading Terms` | `the leading coefficient vol(P) and half the boundary measure determine L_P(t) to within O(t**(d-2)); for large t the approximation vol(P)*t**d + (boundary)/2 * t**(d-1) gives relative error O(1/t**2) for smooth-enough dilates` |
| 1033 | `b8f2480f` | `Rule` | `Euler-Maclaurin For Lattice Points` | `sum_(x in tP cap Z**d) f(x) = integral over tP of f + boundary corrections with Berline-Vergne weights; truncating after k terms gives error O(t**(d - k))` |
| 1034 | `2c2f77a2` | `Rule` | `Fast Barvinok Practical` | `LattE integrale and Normaliz compute Ehrhart (quasi)polynomials of rational polytopes in dimension 10 to 20 via triangulation, signed unimodular cone decomposition and lattice-point by Brion; cost grows like (number of vertices)*(log of determinants)**d` |
| 1035 | `83b8d8c1` | `Rule` | `Dual Approach Coefficients Interpolation` | `the d+1 coefficients of L_P are recovered from L_P(0), ..., L_P(d) by solving a Vandermonde system; for quasi-polynomials of period q recover each residue class from d+1 values at t = r mod q, requiring q*(d+1) counts` |


#### P10.C04 Coresets And Sketching  (leaves 1036..1047, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1036 | `3537af5f` | `Rule` | `Coreset Definition` | `a coreset for a measure mu is a small weighted subset whose measure approximates mu(P) within (1 +- eps) for every query (shape, direction, center set)` |
| 1037 | `465d9072` | `Rule` | `Extent Coreset` | `a subset of size O(1/eps**((d-1)/2)) approximates the width of a point set in all directions within factor 1 + eps (Agarwal-Har-Peled-Varadarajan)` |
| 1038 | `156a24a3` | `Rule` | `Minimum Enclosing Ball Coreset` | `Badoiu-Clarkson greedy iteration x_(i+1) = x_i + (p_far - x_i)/(i+1) converges to a (1+eps)-approximation after O(1/eps**2) steps; a coreset of size ceil(1/eps) suffices (Badoiu-Clarkson 2003, Kumar-Mitchell-Yildirim)` |
| 1039 | `ee197e40` | `Rule` | `Epsilon Kernel` | `eps-kernel of size O(1/eps**((d-1)/2)) from an eps**(1/2)-grid and extremes along canonical directions; the size is tight for the unit sphere (Agarwal-Har-Peled-Varadarajan, Chan, Arya-da Fonseca-Mount)` |
| 1040 | `dbeb86e6` | `Rule` | `k-Means Coreset` | `size O(k*eps**(-2)*min(k, eps**(-2))) independent of n and d for sensitivity sampling (Cohen-Addad-Larsen-Saulpic-Schwiegelshohn); k-median size O(k*eps**(-2)*min(...))` |
| 1041 | `a6789da1` | `Rule` | `Sensitivity Sampling` | `sample points with probability proportional to sensitivity s(p) = max over centre sets of cost(p)/cost(P), with weights 1/(m*prob); total sensitivity bounds the sample size m = O(S*(d_VC + log(1/delta))/eps**2) (Feldman-Langberg)` |
| 1042 | `9934e7bb` | `Rule` | `Coreset Streaming Merge-And-Reduce` | `coresets compose (union of coresets of parts is a coreset of the union, coreset of a coreset has error compounding); merge-and-reduce gives streaming with O(log n) levels and eps' = eps/log n` |
| 1043 | `8cee51d1` | `Rule` | `Johnson-Lindenstrauss Dimension Reduction` | `random projection to m = O(eps**(-2)*log n) dimensions preserves all pairwise distances within 1 +- eps with high probability (Johnson-Lindenstrauss, Achlioptas, Ailon-Chazelle fast JL)` |
| 1044 | `4350dad8` | `Rule` | `JL Lower Bound` | `dimension Omega(eps**(-2)*log n / log(1/eps)) is necessary (Larsen-Nelson 2017, tight)` |
| 1045 | `fef2316f` | `Rule` | `Fast JL Transform` | `Hadamard times diagonal sign times sparse projection gives O(d log d + eps**(-2)*log n*...) per vector (Ailon-Chazelle 2006)` |
| 1046 | `bab16d03` | `Rule` | `Sparse JL` | `sparse projections with s = O(eps**(-1)*log n) nonzeros per column suffice (Kane-Nelson 2014)` |
| 1047 | `ff811b95` | `Rule` | `Johnson-Lindenstrauss Counting` | `m >= 4*ln(n)/(eps**2/2 - eps**3/3) guarantees all n**2 distances within 1 +- eps with positive probability (Dasgupta-Gupta); for n = 10**6, eps = 0.1: m about 5920` |


#### P10.C05 Approximate Nearest Neighbour And Search  (leaves 1048..1061, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1048 | `69c69b7c` | `Rule` | `Approximate NN Definition` | `given eps, return a point within (1+eps)*(distance to the true nearest neighbour)` |
| 1049 | `55a039e9` | `Rule` | `Kd-Tree Approximate NN` | `kd-tree with balanced splitting answers (1+eps)-NN in O(1/eps**d * log n) time and O(n) space (Arya-Mount-Netanyahu-Silverman-Wu), with priority search ordering` |
| 1050 | `23792fef` | `Rule` | `BBD Tree` | `balanced box-decomposition tree with fat boxes gives (1+eps)-NN in O(c_(d,eps)*log n) with c_(d,eps) = d*ceil(1 + 6d/eps)**d (Arya-Mount)` |
| 1051 | `67742f3c` | `Rule` | `Locality Sensitive Hashing` | `a (r, cr, p1, p2) family gives (c)-approximate NN with query time O(n**rho) and space O(n**(1+rho)), rho = ln(1/p1)/ln(1/p2) (Indyk-Motwani)` |
| 1052 | `083e246a` | `Rule` | `LSH L1 And L2` | `Euclidean LSH achieves rho = 1/c**2 + O(log log n/log**(1/3) n) (Andoni-Indyk) and rho = 1/(2*c**2 - 1) data-dependent (Andoni-Razenshteyn), matching lower bounds` |
| 1053 | `a2e9caad` | `Rule` | `Cross-Polytope LSH` | `random rotation then nearest of the 2d vertices of a cross-polytope; achieves rho = 1/c**2 asymptotically with practical speed (Andoni et al. 2015)` |
| 1054 | `a76e1bca` | `Rule` | `Approximate Nearest Neighbour Graph Methods` | `navigable small-world graphs (HNSW) offer empirically O(log n) search with recall near 1; no worst-case guarantees in high intrinsic dimension` |
| 1055 | `a5f71cd7` | `Rule` | `Navigable Graph Theory` | `greedy routing in a navigable graph with degree O(log n) works for doubling metrics; worst-case lower bounds exist for general metrics` |
| 1056 | `76340109` | `Rule` | `Doubling Dimension Methods` | `cover trees and navigating nets answer exact NN in O(c**12*log n) time with doubling constant c (Beygelzimer-Kakade-Langford, Krauthgamer-Lee)` |
| 1057 | `6153a3e3` | `Rule` | `Approximate Range Counting` | `eps-approximate counting for halfspaces with O(n*eps**(-2)*log(1/delta)) space and O(log n) query via sampling or Haussler-Welzl nets` |
| 1058 | `1d32fbd6` | `Rule` | `Well-Separated Pair Decomposition` | `for s > 0 a WSPD of n points has O(s**d*n) pairs and gives (1+eps)-spanners with O(n/eps**d) edges, approximate closest pair and MST in O(n log n) (Callahan-Kosaraju)` |
| 1059 | `ace3ba41` | `Rule` | `Fair Split Tree` | `balanced-aspect-ratio hierarchy built in O(n log n) used for WSPD, all nearest neighbours and k-nearest in O(n log n)` |
| 1060 | `f7987289` | `Rule` | `Theta Graph` | `partition the plane around each point into k cones and connect to the point whose projection on the cone bisector is nearest; stretch at most 1/(cos(2*pi/k) - sin(2*pi/k)) for k >= 9 (Ruppert-Seidel, Narasimhan-Smid)` |
| 1061 | `c6cbf572` | `Rule` | `Yao Graph And Greedy Spanner` | `greedy spanner by edge-length order achieves lightness O(1/eps**d) of MST weight and degree O(1/eps**(d-1)) (Althofer et al., Narasimhan-Smid)` |


#### P10.C06 Approximate Convex Hull And Polytope Approximation  (leaves 1062..1069, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1062 | `8e4ba983` | `Rule` | `Approximate Hull Size` | `any convex body in R**d can be approximated within Hausdorff distance eps*diam by a polytope with O(1/eps**((d-1)/2)) vertices or facets (Dudley 1974, Bronshteyn-Ivanov), tight for the ball` |
| 1063 | `a0e75e41` | `Rule` | `Dudley Construction` | `take a maximal eps-separated subset of the sphere of directions, or the eps-net on the surface projected to the body; yields O(eps**(-(d-1)/2)) vertices by Hausdorff-distance bound for smooth convex bodies` |
| 1064 | `fce70a19` | `Rule` | `Macbeath Regions` | `caps with doubling property give optimal approximate polytope membership queries in O(log(1/eps)) time with O(1/eps**((d-1)/2)) space (Arya-da Fonseca-Mount)` |
| 1065 | `c9394941` | `Rule` | `Approximate Polytope Membership` | `preprocess polytope P with n facets to answer (1+eps) membership: distinct answer allowed in the eps-boundary strip; query O(log 1/eps) with space O(1/eps**((d-1)/2)) (Arya-Mount)` |
| 1066 | `72fa3792` | `Rule` | `Approximate Minkowski Sum` | `a (1+eps)-approximate Minkowski sum of convex bodies is the sum of their eps-kernels with size O(1/eps**((d-1)/2)) summands; cost independent of vertex counts` |
| 1067 | `3f6e9d3a` | `Rule` | `Approximate Diameter Width` | `width and diameter approximated within 1 +- eps in O(n + 1/eps**(d-1)) via eps-kernels (Chan)` |
| 1068 | `fc52b1f4` | `Rule` | `Approximate Smallest Enclosing Shapes` | `smallest bounding box, ellipsoid, cylinder approximated through coresets in O(n + poly(1/eps)); Khachiyan barycentric algorithm for minimum volume enclosing ellipsoid converges at (1+eps) in O(n*d**3/eps) arithmetic operations` |
| 1069 | `71247001` | `Rule` | `Khachiyan MVEE Iteration` | `Frank-Wolfe on the dual weights u: pick the point of maximal Mahalanobis norm and move weight toward it with step (kappa - d - 1)/((d+1)*(kappa - 1)); linear convergence after the initial phase` |


#### P10.C07 Approximate Counting And Matroid-Specific Fallbacks  (leaves 1070..1077, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1070 | `07a87fe6` | `Rule` | `Matroid Basis Counting` | `counting bases of a matroid is #P-hard in general (graphic: spanning trees count by Kirchhoff in O(n**omega); for binary and general matroids exact counting is hard) but MCMC basis exchange walk mixes in O(r*log(r)) steps (Anari-Liu-Oveis Gharan-Vinzant 2019, using log-concavity)` |
| 1071 | `98d1d94b` | `Rule` | `Basis Exchange Walk Mixing` | `the down-up walk on bases of a matroid has spectral gap at least 1/r and mixing time O(r*log(n/eps)) steps, optimal for sampling uniform bases (ALOV, Cryan-Guo-Mousa)` |
| 1072 | `9aed2879` | `Rule` | `Counting Bases Approximation` | `FPRAS for the number of bases of any matroid given an independence oracle via the basis exchange walk and telescoping product (Anari-Liu-Oveis Gharan-Vinzant, Cryan-Guo-Mousa)` |
| 1073 | `ad66fc64` | `Rule` | `Tutte Polynomial Hardness And Fallback` | `exact Tutte evaluation is #P-hard except on special points; use deletion-contraction with memoisation exponential in treewidth (Noble, Andrzejak) or Jerrum-Sinclair FPRAS on the positive Potts range for ferromagnetic points` |
| 1074 | `385d87f3` | `Rule` | `Matroid Oracle Cost Fallbacks` | `for linear matroids replace independence oracle by rank via rank-one update of an LU decomposition; each oracle call costs O(r**2) amortised after an O(r**3) setup; for graphic matroids use union-find` |
| 1075 | `90bccfd3` | `Rule` | `Submodular Maximization Fast` | `lazy greedy (Minoux) maintains a priority queue of stale marginal gains, typically performing O(n) rather than O(n*k) oracle calls for monotone submodular objectives; stochastic greedy samples (n/k)*ln(1/eps) elements per step for a 1 - 1/e - eps guarantee` |
| 1076 | `361000ca` | `Rule` | `Matroid Parity And Matching Randomised` | `matroid parity for linear matroids in O(m*r**omega) via Lovasz's algebraic randomised rank algorithm over a large field (random substitution into the Pfaffian-like determinant, Schwartz-Zippel error at most deg/field size)` |
| 1077 | `5e9735c7` | `Rule` | `Rank Of Linear Matroid Fast` | `rank of a representation matrix over GF(q) by randomized sparse projection: O(nnz*r + r**omega) with Wiedemann Krylov for sparse over finite fields` |


#### P10.C08 Lattice Points And Geometry Of Numbers Fallbacks  (leaves 1078..1085, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1078 | `fb83a9ad` | `Rule` | `LLL Reduction For Closest Vector` | `Babai nearest plane after LLL gives CVP approximation factor 2**(d/2); LLL runs in O(d**4*log B) for integer bases with entries below B (Lenstra-Lenstra-Lovasz), practical delta = 0.99` |
| 1079 | `47a15061` | `Rule` | `BKZ Reduction` | `block size beta gives SVP approximation roughly gamma_beta**((d-1)/(beta-1)); cost 2**(O(beta)) per block via sieving/enumeration; used to approximate shortest vectors beyond LLL` |
| 1080 | `839db82d` | `Rule` | `Kannan Enumeration` | `exact shortest vector via enumeration with pruning in d**(d/(2e) + o(d)) time (Fincke-Pohst, Kannan, Hanrot-Stehle); sieving in 2**(0.292*d + o(d)) time and 2**(0.208*d) space (Becker-Ducas-Gama-Laarhoven)` |
| 1081 | `256874d4` | `Rule` | `Integer Programming Fallback` | `in dimension above about 10 use branch-and-bound with LP relaxation or cutting planes rather than Lenstra; Kannan-Lenstra complexity d**(O(d)) is theoretical` |
| 1082 | `adedb648` | `Rule` | `Lattice Point Counting In Large Balls` | `for r large compute N(r) = sum_(x) (2*floor(sqrt(r**2 - x**2)) + 1) in O(r), or in O(r**(2/3)) via the Voronoi/Van der Corput divide (Sierpinski-type summation, Lagarias-Odlyzko style via hyperbola method for the divisor problem in O(n**(1/3)))` |
| 1083 | `37867510` | `Rule` | `Dirichlet Hyperbola Method` | `D(x) = sum_(n <= x) d(n) = 2*sum_(k <= sqrt x) floor(x/k) - floor(sqrt x)**2 in O(sqrt x), improved to O(x**(1/3)) by Voronoi/Lagarias-Odlyzko analytic methods` |
| 1084 | `bb054832` | `Rule` | `Frobenius Number Computation` | `Roundtable (Bocker-Liptak) and Dijkstra-type residue-class graph computations give g(a_1..a_n) in O(n*a_1) time and O(a_1) space; for fixed n Kannan polynomial and Barvinok-Woods generating-function methods` |
| 1085 | `2f695473` | `Rule` | `Roundtable Algorithm Residue` | `set n_r = smallest representable number congruent to r mod a_1 via shortest paths in a circulant graph; then g = max_r n_r - a_1 (Bocker-Liptak)` |


#### P10.C09 Topological And Homology Fallbacks  (leaves 1086..1092, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1086 | `f39914e9` | `Rule` | `Persistent Homology Reduction` | `the standard column reduction of the boundary matrix over GF(2) costs O(m**3) in the worst case but is nearly linear on typical filtrations; clearing, twist and cohomology (Chen-Kerber, de Silva-Morozov-Vejdemo-Johansson) give large practical speedups; Ripser computes Vietoris-Rips persistence with implicit coboundaries and apparent pairs` |
| 1087 | `67d968eb` | `Rule` | `Persistence Stability` | `the bottleneck distance between persistence diagrams of tame functions is at most the sup norm of the difference (Cohen-Steiner-Edelsbrunner-Harer)` |
| 1088 | `4feccf11` | `Rule` | `Discrete Morse Reduction` | `compute an acyclic matching with a coreduction heuristic to shrink a complex by orders of magnitude before computing homology; homology of the Morse complex equals the original (Forman, Mischaikow-Nanda)` |
| 1089 | `2574bb17` | `Rule` | `Alpha Complex Instead Of Cech` | `for low dimension use the alpha complex (subcomplex of Delaunay) of size O(n**ceil(d/2)) instead of the Cech or Rips complex of size O(n**(k+1)) at dimension k` |
| 1090 | `a6a3ad0e` | `Rule` | `Witness Complex And Landmarks` | `choose m landmarks (maxmin sampling) and use the witness complex for homology of a manifold sample; size controlled by m not n (de Silva-Carlsson)` |
| 1091 | `b7b1407b` | `Rule` | `Smith Normal Form Over Z` | `homology with torsion from Smith normal form of integer boundary matrices in O(n**3) with modular Storjohann/Kannan-Bachem methods, or sparse elimination for sparse boundary matrices` |
| 1092 | `edb2197a` | `Rule` | `Homology Over Fields` | `Betti numbers over Q by rank over a large prime GF(p) agree with rational ranks except at the finitely many primes dividing torsion; run two primes to detect p-torsion` |


#### P10.C10 Certification And Error Control  (leaves 1093..1104, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1093 | `f8b95221` | `Rule` | `Hull Certificate` | `a computed convex hull is verified by checking local convexity at every ridge and the Euler relation f_0 - f_1 + f_2 = 2 (d = 3) plus that all input points lie on the inner side of all facet planes (O(n*f) with exact predicates)` |
| 1094 | `c613a10b` | `Rule` | `Delaunay Certificate` | `verify that every edge is locally Delaunay (empty circle test across each edge) and the triangulation covers the hull; local Delaunay implies global Delaunay in the plane` |
| 1095 | `522b983a` | `Rule` | `Arrangement Certificate` | `check the Euler relation V - E + F = 1 + number of connected components for planar arrangements and the Zaslavsky count of regions for hyperplane arrangements` |
| 1096 | `816a24da` | `Rule` | `Matroid Certificate` | `verify the basis exchange axiom on random pairs for an alleged matroid; to certify an optimization result use the dual weight-splitting certificate in matroid intersection (min-max with A subset E)` |
| 1097 | `efb95336` | `Rule` | `Cross-Check Two Methods` | `compute lattice-point counts both by Barvinok and by direct enumeration for small t; compute volumes by triangulation and by the Lawrence formula and compare; disagreement flags overflow or degeneracy` |
| 1098 | `2e88ebd7` | `Rule` | `Interval Certified Volume` | `bound the volume of a polytope by sum of volumes of simplices with interval arithmetic; the width of the result is the certified error` |
| 1099 | `640134e6` | `Rule` | `Approximation Pointers` | `for approximating smooth bodies by polytopes, point sets by lattices and bodies by simpler shapes see the approximation chapters of the functional-approx catalog by name (piecewise-linear and spline approximation), and for sampling and Monte Carlo variance reduction see discrete-probability` |
| 1100 | `d5cb2722` | `Rule` | `Tutte Polynomial Treewidth Transfer` | `for graphs of treewidth w the Tutte polynomial is computed by transfer matrices over set partitions of the bag with Bell(w+1) states (Noble), practical for w up to about 10 to 12` |
| 1101 | `65b15769` | `Rule` | `Diameter Approximation Grid` | `a (1 - eps)-approximation of the diameter of n points in R**d in O(n + eps**(-(d-1))) time by extreme points over a grid of O(eps**(-(d-1)/2)) directions (Chan); a trivial 1/2-approximation comes from one farthest-point scan in O(n)` |
| 1102 | `29023c20` | `Rule` | `Floating Orientation Failure Mode` | `when abs(det) is below the rounding bound 3.3e-16*(abs(detleft) + abs(detright)) the double-precision sign of orient2d can be wrong, producing hulls that are not convex or triangulations with inverted triangles; the cure is the filtered exact predicate` |
| 1103 | `c32eadf1` | `Rule` | `Chow Ring Of Matroid` | `the Chow ring A(M) of a loopless matroid satisfies Poincare duality, the hard Lefschetz theorem and the Hodge-Riemann relations (Adiprasito-Huh-Katz), implying log-concavity of the characteristic polynomial coefficients` |
| 1104 | `12788957` | `Rule` | `MDS Conjecture Uniform` | `U_(r,n) with 2 <= r <= n-2 is representable over GF(q) only if n <= q + 1 except for q even and r in {3, q-1} where n <= q + 2 (MDS conjecture, proved for q prime by Ball)` |


# 17. REGENERATION
Rebuild `.vdgeom` from `discrete-geometry-matroids.md` whenever the embedded SHA-256 (§16.3) changes.
