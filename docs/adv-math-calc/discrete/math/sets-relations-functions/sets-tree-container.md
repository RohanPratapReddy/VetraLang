# SETS RELATIONS AND FUNCTIONS TREE CONTAINER — `SetsTree` (`$std::tree::sets`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `sets-relations-functions.md`

- **NOTE**: New **sub-namespace member** `$std::tree::sets` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1104 entries** of [`sets-relations-functions.md`](./sets-relations-functions.md) (1104 table rows + 0 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16431..E16438` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"sets, relations and functions: identities, orders, lattices, cardinality and approximate set structures"*

```mermaid
flowchart LR
    CAT["sets-relations-functions.md<br/>(1104 entries)"] --> BLD["SetsTreeBuilder"] --> V[".vsets (mmap, CRC32C)"] --> TREE["SetsTree"] --> EMIT["SetsEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **11 Parts**, **51 Chapters**, **97 Groups**, **1104 Leaves** (0 rules + 1104 rows), **160 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **19306 B (~18.9 KiB)**; Cold (Tier 4) = 16N: 17664 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: SetsLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: SetsBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: SetsLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vsets` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`SetsEpochGuard`); `.vsets` magic `"VSETS"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16431..E16438`)
```vetra
$struct: $state_setstree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_setstree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_setstree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_setstree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_setstree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_setstree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_setstree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "sets_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_setstree_empty;
    $transition: ($from <- &$state_setstree_empty,          $to <- &$state_setstree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_setstree_ingesting; }
    $transition: ($from <- &$state_setstree_ingesting,      $to <- &$state_setstree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_setstree_canonicalizing; }
    $transition: ($from <- &$state_setstree_canonicalizing, $to <- &$state_setstree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_setstree_phf_building; }
    $transition: ($from <- &$state_setstree_phf_building,   $to <- &$state_setstree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_setstree_frozen_ready; }
    $transition: ($from <- &$state_setstree_empty,          $to <- &$state_setstree_mmap_readonly,  $guard <- (vsets_opened == true))            { $current_state <- &$state_setstree_mmap_readonly; }
    $transition: ($from <- &$state_setstree_mmap_readonly,  $to <- &$state_setstree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_setstree_corrupted; }
}
$struct: SetsRuleNotFound        { u32 code <- 16431u; str error_id <- "E16431"; str head; str message; }
$struct: SetsOutsideValidity     { u32 code <- 16432u; str error_id <- "E16432"; u32 leaf; str validity_note; str message; }
$struct: SetsCatalogCorruptError { u32 code <- 16438u; str error_id <- "E16438"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { SetsLeafHot, SetsBranchRecord, SetsLeafCold,
               $state_setstree_empty, $state_setstree_ingesting, $state_setstree_canonicalizing, $state_setstree_phf_building, $state_setstree_frozen_ready, $state_setstree_mmap_readonly, $state_setstree_corrupted,
               SetsRuleNotFound, SetsOutsideValidity, SetsCatalogCorruptError },
    $stmac:  { sets_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`sets-relations-functions.md`](./sets-relations-functions.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **SET THEORY FOUNDATIONS AND SET ALGEBRA** | 0 | 139 | 139 |
| P01.C01 | Set Operations And Notation | 0 | 18 | 18 |
| P01.C02 | Set Algebra Identities | 18 | 50 | 32 |
| P01.C03 | Products Indexed Families And Images | 50 | 70 | 20 |
| P01.C04 | Naive Set Theory And Paradoxes | 70 | 81 | 11 |
| P01.C05 | Zermelo-Fraenkel Axioms With Choice | 81 | 105 | 24 |
| P01.C06 | Ordinals And Constructions Of Number Systems | 105 | 120 | 15 |
| P01.C07 | Cumulative Hierarchy And Hereditarily Finite Sets | 120 | 130 | 10 |
| P01.C08 | Pairing Functions And Bijective Encodings | 130 | 139 | 9 |
| **P02** | **CARDINALITY AND COUNTABILITY** | 139 | 240 | 101 |
| P02.C01 | Cardinality Basics And Comparison | 139 | 157 | 18 |
| P02.C02 | Cardinal Arithmetic | 157 | 180 | 23 |
| P02.C03 | Beth Numbers Continuum Hypothesis And Independence | 180 | 197 | 17 |
| P02.C04 | Countability Results | 197 | 221 | 24 |
| P02.C05 | Ordinal Arithmetic And Cofinality | 221 | 240 | 19 |
| **P03** | **RELATIONS AND EQUIVALENCE RELATIONS** | 240 | 368 | 128 |
| P03.C01 | Binary Relation Definitions And Properties | 240 | 272 | 32 |
| P03.C02 | Counts Of Relations On Small Sets | 272 | 292 | 20 |
| P03.C03 | Closures Of Relations And Composition Algebra | 292 | 319 | 27 |
| P03.C04 | Equivalence Relations And Partitions | 319 | 348 | 29 |
| P03.C05 | Preorders Topologies And Special Relation Classes | 348 | 368 | 20 |
| **P04** | **ORDER THEORY AND POSETS** | 368 | 489 | 121 |
| P04.C01 | Posets Hasse Diagrams And Special Elements | 368 | 396 | 28 |
| P04.C02 | Chains Antichains And Extremal Poset Theorems | 396 | 416 | 20 |
| P04.C03 | Counts Of Posets And Dedekind Numbers | 416 | 435 | 19 |
| P04.C04 | Mobius Functions And Incidence Algebras | 435 | 461 | 26 |
| P04.C05 | Order Structures Completions And Domains | 461 | 489 | 28 |
| **P05** | **LATTICES** | 489 | 571 | 82 |
| P05.C01 | Lattice Definitions And Laws | 489 | 509 | 20 |
| P05.C02 | Modular Distributive Complemented And Boolean Lattices | 509 | 542 | 33 |
| P05.C03 | Partition And Subspace Lattices | 542 | 571 | 29 |
| **P06** | **GALOIS CONNECTIONS CLOSURE OPERATORS AND FIXED POINTS** | 571 | 657 | 86 |
| P06.C01 | Galois Connections And Adjunctions | 571 | 596 | 25 |
| P06.C02 | Closure Operators And Moore Families | 596 | 616 | 20 |
| P06.C03 | Formal Concept Analysis | 616 | 630 | 14 |
| P06.C04 | Fixed-Point Theorems | 630 | 657 | 27 |
| **P07** | **FUNCTIONS** | 657 | 754 | 97 |
| P07.C01 | Function Definitions And Basic Properties | 657 | 687 | 30 |
| P07.C02 | Counting Functions Between Finite Sets | 687 | 709 | 22 |
| P07.C03 | Permutations As Functions And Transformation Monoids | 709 | 735 | 26 |
| P07.C04 | Floor Ceiling And Related Functions | 735 | 754 | 19 |
| **P08** | **ZORN CHOICE FILTERS AND ULTRAFILTERS** | 754 | 820 | 66 |
| P08.C01 | Axiom Of Choice And Equivalents | 754 | 785 | 31 |
| P08.C02 | Filters Ideals And Ultrafilters | 785 | 820 | 35 |
| **P09** | **MULTISETS FUZZY SETS AND ROUGH SETS** | 820 | 889 | 69 |
| P09.C01 | Multisets And Bags | 820 | 843 | 23 |
| P09.C02 | Fuzzy Sets And Fuzzy Relations | 843 | 876 | 33 |
| P09.C03 | Rough Sets And Soft Sets | 876 | 889 | 13 |
| **P10** | **SET DATA STRUCTURES AND SET-OPERATION COSTS** | 889 | 932 | 43 |
| P10.C01 | Exact Set Representations | 889 | 908 | 19 |
| P10.C02 | Compressed Bitmaps And Succinct Sets | 908 | 921 | 13 |
| P10.C03 | Exact Cardinality And Set-Operation Costs | 921 | 932 | 11 |
| **P11** | **FALLBACK AND APPROXIMATION METHODS: SETS RELATIONS AND FUNCTIONS** | 932 | 1104 | 172 |
| P11.C01 | Diagnosis And Method Selection | 932 | 949 | 17 |
| P11.C02 | Bloom Filter Family | 949 | 967 | 18 |
| P11.C03 | Cuckoo Quotient Xor And Ribbon Filters | 967 | 988 | 21 |
| P11.C04 | Cardinality Estimation Sketches | 988 | 1012 | 24 |
| P11.C05 | Similarity Sketches And Locality-Sensitive Hashing | 1012 | 1035 | 23 |
| P11.C06 | Frequency Sketches Sampling And Heavy Hitters | 1035 | 1057 | 22 |
| P11.C07 | Approximating Relations Closures And Combinatorial Counts | 1057 | 1079 | 22 |
| P11.C08 | Certification Diagnostics And Failure Analysis | 1079 | 1096 | 17 |
| P11.C09 | Substitute Representations And Related Catalogs | 1096 | 1104 | 8 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `sets-relations-functions.md`, 1481 lines, SHA-256 `41bc20f745288001fe7fac298316743d95f3c8d299da3635f3657c2264e6d3f4` |
| Table rows parsed | 1104 |
| Rule lines parsed | 0 |
| **Leaves emitted below** | **1104** |
| Source pipe-lines accounted for | 1303 = 1104 rows + 0 rule rows + 51 header rows + 51 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1104 of 1104 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — SET THEORY FOUNDATIONS AND SET ALGEBRA  (leaves 0..138)


#### P01.C01 Set Operations And Notation  (leaves 0..17, 18 leaves)

> Scope: Exhaustive discrete-mathematics catalog of sets, relations and functions: naive and axiomatic set theory (ZF, ZFC, NBG, Morse-Kelley, NF, constructive variants), set algebra identities and Boolean-ring form, power sets, products, indexed families, von Neumann ordinals and constructions of the number systems, the cumulative hierarchy and hereditarily finite sets, pairing functions; cardinality, countability, Cantor and Cantor-Schroeder-Bernstein, cardinal and ordinal arithmetic, cofinality, Konig, CH/GCH and independence statements; relations (properties, composition, inverse, closures, Warshall, relation algebra, counts on small sets), equivalence relations, partitions, kernels, quotients, Bell and Stirling numbers, congruences, preorders and finite topologies, tolerance and difunctional relations; order theory (posets, Hasse diagrams, chains and antichains, Dilworth, Mirsky, Sperner, LYM, Greene-Kleitman, Erdos-Szekeres, linear extensions, dimension, interval orders and semiorders, well-orders, Mobius functions and incidence algebras, Dedekind numbers, Birkhoff duality, completions, domains); lattices (modular, distributive, complemented, Boolean, Heyting, complete, congruence and free lattices, partition and subspace lattices, counts), Galois connections and adjunctions, closure operators, Moore families, formal concept analysis, fixed-point theorems (Knaster-Tarski, Kleene, Bourbaki-Witt, Abian-Brown); functions (injective, surjective, bijective counts, composition, inverses, image and preimage laws, characteristic functions, permutations, cycle structure, idempotents, functional graphs, transformation monoids, floor and ceiling adjunctions); Zorn and choice equivalents and weak forms, filters, ideals and ultrafilters, ultraproducts; multisets, fuzzy sets and t-norms, rough sets, set data structures (bitsets, sorted arrays, hash sets, trees, union-find, compressed bitmaps, set-operation costs); and a final part of fallback and approximation methods for when exact set operations are infeasible (Bloom, blocked, counting, cuckoo, quotient, xor, binary-fuse and ribbon filters, perfect hashing, HyperLogLog and its variants, linear counting, KMV/theta sketches, MinHash and b-bit MinHash, LSH families, SimHash, count-min and count sketches, heavy hitters, reservoir and distinct sampling, capture-recapture and species estimators, error laws, costs, constants, failure modes and diagnostics).

| ord | key | kind | expression | definition and basic facts |
|---:|:---|:---|:---|:---|
| | | | **Membership and inclusion** | |
| 0 | `3646f4b7` | `Row` | `x in A` | `membership; A = B iff for all x (x in A <-> x in B) (extensionality)` |
| 1 | `b5899d6e` | `Row` | `A subseteq B` | `for all x (x in A -> x in B); reflexive, antisymmetric, transitive (a partial order on any family of sets)` |
| 2 | `7309935d` | `Row` | `A subset B (proper)` | `A subseteq B and A != B; strict order, irreflexive, transitive` |
| 3 | `30d73ef6` | `Row` | `Empty set` | `no element; unique by extensionality; empty set subseteq A for every A; \|P(empty set)\| = 1` |
| 4 | `fba7f7e3` | `Row` | `Singleton and pair` | `{a} = {x : x = a}; {a,b} = {x : x = a or x = b}; {a,a} = {a}` |
| | | | **Binary operations** | |
| 5 | `819a4894` | `Row` | `Union` | `A cup B = {x : x in A or x in B}` |
| 6 | `1b05fce8` | `Row` | `Intersection` | `A cap B = {x : x in A and x in B}; disjoint iff A cap B = empty set` |
| 7 | `81a75162` | `Row` | `Difference` | `A setminus B = {x in A : x not in B}` |
| 8 | `1ba9b1ab` | `Row` | `Complement (relative to universe U)` | `A^c = U setminus A; (A^c)^c = A` |
| 9 | `a4c82dd3` | `Row` | `Symmetric difference` | `A triangle B = (A setminus B) cup (B setminus A) = (A cup B) setminus (A cap B); x in A triangle B iff exactly one of x in A, x in B` |
| 10 | `8e05b894` | `Row` | `Generalized union` | `cup F = {x : exists A in F, x in A}; cup empty set = empty set` |
| 11 | `149ccce8` | `Row` | `Generalized intersection` | `cap F = {x : for all A in F, x in A}; defined as a set only for F nonempty (relative to a universe it is U for F empty)` |
| 12 | `30dda22f` | `Row` | `Indexed union and intersection` | `cup_(i in I) A_i = {x : exists i, x in A_i}; cap_(i in I) A_i = {x : for all i, x in A_i} (I nonempty)` |
| 13 | `0a19e31e` | `Row` | `Power set` | `P(A) = {B : B subseteq A}; \|P(A)\| = 2**\|A\| for finite A` |
| 14 | `b4cf2ee4` | `Row` | `Cartesian product` | `A x B = {(a,b) : a in A, b in B}; \|A x B\| = \|A\|*\|B\|; A x empty set = empty set` |
| 15 | `82a37850` | `Row` | `Disjoint union` | `A + B = ({0} x A) cup ({1} x B); \|A + B\| = \|A\| + \|B\|` |
| 16 | `36fabed9` | `Row` | `Function space` | `B**A = set of all functions A -> B; \|B**A\| = \|B\|**\|A\| (finite)` |
| 17 | `2ffee900` | `Row` | `Quotient set` | `A/~ = set of equivalence classes of an equivalence relation ~ on A` |


#### P01.C02 Set Algebra Identities  (leaves 18..49, 32 leaves)

| ord | key | kind | expression | name and conditions |
|---:|:---|:---|:---|:---|
| | | | **Lattice laws** | |
| 18 | `7e58f84b` | `Row` | `A cup B = B cup A, A cap B = B cap A` | `commutativity` |
| 19 | `bd594ba1` | `Row` | `(A cup B) cup C = A cup (B cup C), same for cap` | `associativity` |
| 20 | `536d6e8f` | `Row` | `A cup A = A, A cap A = A` | `idempotence` |
| 21 | `da4ba4b3` | `Row` | `A cup (A cap B) = A, A cap (A cup B) = A` | `absorption` |
| 22 | `303383d7` | `Row` | `A cup empty set = A, A cap U = A` | `identity elements (U the universe)` |
| 23 | `285dd537` | `Row` | `A cup U = U, A cap empty set = empty set` | `domination` |
| | | | **Distributive and De Morgan** | |
| 24 | `bc387fbe` | `Row` | `A cap (B cup C) = (A cap B) cup (A cap C)` | `distributivity of cap over cup` |
| 25 | `e86dd39a` | `Row` | `A cup (B cap C) = (A cup B) cap (A cup C)` | `distributivity of cup over cap` |
| 26 | `c84fbf67` | `Row` | `(A cup B)^c = A^c cap B^c, (A cap B)^c = A^c cup B^c` | `De Morgan laws (finite and arbitrary families: (cup A_i)^c = cap A_i^c)` |
| 27 | `b360420f` | `Row` | `A cup A^c = U, A cap A^c = empty set` | `complement laws (set algebra is a Boolean algebra, see boolean algebra M06)` |
| 28 | `d851005d` | `Row` | `A setminus B = A cap B^c` | `difference by complement` |
| 29 | `78816259` | `Row` | `A setminus (B cup C) = (A setminus B) cap (A setminus C), A setminus (B cap C) = (A setminus B) cup (A setminus C)` | `De Morgan for differences` |
| 30 | `2180b87a` | `Row` | `A setminus (B setminus C) = (A setminus B) cup (A cap C)` | `difference of difference` |
| 31 | `ee6498d8` | `Row` | `(A setminus B) setminus C = A setminus (B cup C)` | `iterated difference` |
| 32 | `6180c271` | `Row` | `(A cup B) setminus C = (A setminus C) cup (B setminus C), (A cap B) setminus C = (A setminus C) cap (B setminus C)` | `difference distributes on the left` |
| 33 | `c1d0706e` | `Row` | `A cap (B setminus C) = (A cap B) setminus C = (A cap B) setminus (A cap C)` | `intersection with a difference` |
| | | | **Subset characterisations** | |
| 34 | `e0dda3fd` | `Row` | `A subseteq B iff A cup B = B iff A cap B = A iff A setminus B = empty set iff B^c subseteq A^c` | `equivalent forms of inclusion (contraposition)` |
| 35 | `64e2c819` | `Row` | `A subseteq C and B subseteq C iff (A cup B) subseteq C` | `union is the least upper bound` |
| 36 | `8c621945` | `Row` | `C subseteq A and C subseteq B iff C subseteq (A cap B)` | `intersection is the greatest lower bound` |
| 37 | `7186cb96` | `Row` | `A subseteq B implies A cup C subseteq B cup C and A cap C subseteq B cap C` | `monotonicity` |
| | | | **Symmetric difference (Boolean ring)** | |
| 38 | `cbaa4f4b` | `Row` | `A triangle B = B triangle A, (A triangle B) triangle C = A triangle (B triangle C)` | `commutative, associative` |
| 39 | `c8d7cc17` | `Row` | `A triangle empty set = A, A triangle A = empty set` | `identity and self-inverse (P(U) with triangle is an elementary abelian 2-group)` |
| 40 | `42112df0` | `Row` | `A cap (B triangle C) = (A cap B) triangle (A cap C)` | `cap distributes over triangle: (P(U), triangle, cap) is a commutative ring with unit U, A cap A = A (Boolean ring)` |
| 41 | `27ed74ce` | `Row` | `A cup B = A triangle B triangle (A cap B)` | `union in ring form` |
| 42 | `bf1b0dd7` | `Row` | `A triangle B = empty set iff A = B` | `zero iff equal; \|A triangle B\| is a metric on finite sets (Hamming distance of indicator vectors)` |
| 43 | `92ff54c3` | `Row` | `A triangle B subseteq (A triangle C) cup (C triangle B)` | `triangle inequality for sets` |
| 44 | `89cbb00c` | `Row` | `(A triangle B)^c = A^c triangle B = A triangle B^c` | `complement and triangle` |
| | | | **Counting of finite unions** | |
| 45 | `f968ab3d` | `Row` | `\|A cup B\| = \|A\| + \|B\| - \|A cap B\|` | `inclusion-exclusion for two finite sets` |
| 46 | `dd2dc320` | `Row` | `\|A cup B cup C\| = \|A\|+\|B\|+\|C\| - \|A cap B\| - \|A cap C\| - \|B cap C\| + \|A cap B cap C\|` | `three sets` |
| 47 | `8787e60e` | `Row` | `\|cup_(i=1..n) A_i\| = sum_(empty set != S subseteq [n]) (-1)**(\|S\|+1) \|cap_(i in S) A_i\|` | `inclusion-exclusion principle (finite sets; see combinatorics M03 for applications)` |
| 48 | `96bb5689` | `Row` | `\|A triangle B\| = \|A\| + \|B\| - 2*\|A cap B\|` | `size of symmetric difference` |
| 49 | `1b7ee4a8` | `Row` | `Bonferroni inequalities` | `truncating inclusion-exclusion after an odd (even) number of terms gives an upper (lower) bound for \|cup A_i\|` |


#### P01.C03 Products Indexed Families And Images  (leaves 50..69, 20 leaves)

| ord | key | kind | expression | conditions |
|---:|:---|:---|:---|:---|
| | | | **Image and preimage laws** | |
| 50 | `5f0e95f5` | `Row` | `f(A cup B) = f(A) cup f(B)` | `any function f` |
| 51 | `7b132d6f` | `Row` | `f(A cap B) subseteq f(A) cap f(B), equality for all A, B iff f injective` | `images preserve union only` |
| 52 | `4e07da8d` | `Row` | `f**(-1)(A cup B) = f**(-1)(A) cup f**(-1)(B), f**(-1)(A cap B) = f**(-1)(A) cap f**(-1)(B)` | `preimages preserve all set operations` |
| 53 | `36d34eff` | `Row` | `f**(-1)(B^c) = (f**(-1)(B))^c` | `preimage commutes with complement` |
| 54 | `27d4a0fa` | `Row` | `f(f**(-1)(B)) = B cap f(X), so B subseteq f(f**(-1)(B)) iff B subseteq image of f` | `surjective f gives equality` |
| 55 | `19736ec3` | `Row` | `A subseteq f**(-1)(f(A)), equality for all A iff f injective` | `injective characterisation` |
| 56 | `f308292f` | `Row` | `f(A) setminus f(B) subseteq f(A setminus B), equality for all A, B iff f injective` | `images of differences` |
| | | | **Products** | |
| 57 | `811f8900` | `Row` | `(A cup B) x C = (A x C) cup (B x C)` | `product distributes over union` |
| 58 | `a66cd73a` | `Row` | `(A cap B) x (C cap D) = (A x C) cap (B x D)` | `product and intersection` |
| 59 | `75cb3077` | `Row` | `(A x B) cup (C x D) subseteq (A cup C) x (B cup D), generally strict` | `products are not closed under union` |
| 60 | `4b52cb81` | `Row` | `A x B subseteq C x D iff A subseteq C and B subseteq D, or A x B = empty set` | `product inclusion (empty case excluded)` |
| 61 | `1ec34c0d` | `Row` | `(A x B) setminus (C x D) = ((A setminus C) x B) cup ((A cap C) x (B setminus D))` | `difference of products` |
| 62 | `591d4409` | `Row` | `\|A**B\| = \|A\|**\|B\|, A**(B + C) is in bijection with A**B x A**C, (A**B)**C is in bijection with A**(B x C)` | `exponent laws for set functions (currying)` |
| | | | **Indexed families** | |
| 63 | `b66cff5f` | `Row` | `(cup_i A_i) cap B = cup_i (A_i cap B), (cap_i A_i) cup B = cap_i (A_i cup B)` | `infinite distributive laws (I nonempty for the second)` |
| 64 | `82ad25ba` | `Row` | `(cup_i A_i) x (cup_j B_j) = cup_((i,j)) (A_i x B_j)` | `product of unions` |
| 65 | `767ed788` | `Row` | `lim sup A_n = cap_(m) cup_(n>=m) A_n, lim inf A_n = cup_(m) cap_(n>=m) A_n` | `limit superior and inferior of a set sequence (lim inf subseteq lim sup; complements swap them)` |
| 66 | `e5f6e724` | `Row` | `x in lim sup A_n iff x in A_n for infinitely many n; x in lim inf A_n iff x in A_n for all but finitely many n` | `pointwise meaning` |
| 67 | `216e827d` | `Row` | `Partition of a set` | `family of nonempty pairwise-disjoint sets with union A; correspond bijectively to equivalence relations on A` |
| 68 | `4b96f540` | `Row` | `Cover and refinement` | `a cover has union A; a refinement of a cover has each member inside a member of the cover` |
| 69 | `e20851c4` | `Row` | `Characteristic function` | `chi_A(x) = 1 if x in A else 0; chi_(A cap B) = chi_A*chi_B, chi_(A cup B) = chi_A + chi_B - chi_A*chi_B, chi_(A triangle B) = chi_A + chi_B mod 2, chi_(A^c) = 1 - chi_A` |


#### P01.C04 Naive Set Theory And Paradoxes  (leaves 70..80, 11 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Naive foundations** | |
| 70 | `f2c5808d` | `Row` | `Unrestricted comprehension` | `for every property P there is a set {x : P(x)}; inconsistent (Russell)` |
| 71 | `2061749c` | `Row` | `Russell's paradox` | `R = {x : x not in x} gives R in R iff R not in R; shows unrestricted comprehension is contradictory in classical logic` |
| 72 | `7158eae5` | `Row` | `Cantor's paradox` | `the set of all sets V would satisfy \|P(V)\| > \|V\| yet P(V) subseteq V` |
| 73 | `552c3014` | `Row` | `Burali-Forti paradox` | `the set of all ordinals would be an ordinal larger than all its members` |
| 74 | `f24abda6` | `Row` | `Grelling-Nelson paradox` | `the adjective heterological applied to itself is contradictory (semantic version of Russell)` |
| 75 | `a8234490` | `Row` | `Berry and Richard paradoxes` | `semantic paradoxes about definability; not set-theoretic theorems, motivate the object/meta distinction` |
| 76 | `fc1e8706` | `Row` | `Frege's Basic Law V` | `the extension of F equals the extension of G iff F and G coextensive; inconsistent by Russell's argument` |
| 77 | `9b3d8be2` | `Row` | `Resolution strategies` | `restrict comprehension (Zermelo, separation), stratify (type theory, NF), or separate sets from proper classes (NBG, MK)` |
| | | | **Naive operations that survive** | |
| 78 | `89b202f5` | `Row` | `Separation` | `for set A and property P, {x in A : P(x)} is a set; gives A cap B, A setminus B without a universe` |
| 79 | `c3e52685` | `Row` | `No universal set` | `in ZF there is no set V with every set an element (from separation and foundation or Russell)` |
| 80 | `6529b471` | `Row` | `Proper class` | `a collection {x : P(x)} that is not a set, such as V, the class of ordinals, the class of cardinals` |


#### P01.C05 Zermelo-Fraenkel Axioms With Choice  (leaves 81..104, 24 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **The axioms of ZFC** | |
| 81 | `c0c853a9` | `Row` | `Extensionality` | `for all x, y: (for all z, z in x <-> z in y) -> x = y` |
| 82 | `43620a75` | `Row` | `Empty set (from existence)` | `there is a set with no elements (follows from infinity plus separation)` |
| 83 | `0026084f` | `Row` | `Pairing` | `for all a, b there is a set {a,b}` |
| 84 | `819a4894` | `Row` | `Union` | `for every set F there is cup F` |
| 85 | `0a19e31e` | `Row` | `Power set` | `for every set A there is P(A)` |
| 86 | `e740d999` | `Row` | `Infinity` | `there is a set I containing the empty set and closed under x -> x cup {x}; the least such is omega` |
| 87 | `3a48c746` | `Row` | `Separation schema` | `for every formula P and set A there is {x in A : P(x)}; one axiom per formula` |
| 88 | `6e98eac8` | `Row` | `Replacement schema` | `if a formula defines a function on a set A, its image is a set; one axiom per formula; implies separation (given empty set)` |
| 89 | `084ad237` | `Row` | `Foundation (Regularity)` | `every nonempty set x has y in x with y cap x = empty set; no set is a member of itself and there are no membership cycles` |
| 90 | `e299f47d` | `Row` | `Choice (AC)` | `every family of nonempty pairwise-disjoint sets has a choice set; equivalently every set of nonempty sets has a choice function` |
| | | | **Finite axiomatisability and consequences** | |
| 91 | `38c8bfb3` | `Row` | `ZF is not finitely axiomatisable` | `by the reflection principle; the schemas of separation and replacement are essential` |
| 92 | `19f433c4` | `Row` | `Zermelo set theory Z` | `extensionality, pairing, union, power set, infinity, separation (no replacement, no foundation needed); cannot prove V_(omega+omega) exists` |
| 93 | `bc99f198` | `Row` | `ZFC consistency and incompleteness` | `if ZFC is consistent it cannot prove its own consistency (Goedel second theorem); it has no recursively axiomatised complete consistent extension` |
| 94 | `1a56e959` | `Row` | `Skolem's paradox` | `if ZFC has a model it has a countable model (Lowenheim-Skolem) although it proves uncountable sets exist; resolved by relativity of countability` |
| 95 | `6fc8ac17` | `Row` | `AC independence` | `Goedel 1938: ZF consistent implies ZFC consistent (constructible universe L); Cohen 1963: ZF consistent implies ZF + not AC consistent (forcing)` |
| 96 | `ed4341f2` | `Row` | `Axiom of dependent choice (DC)` | `for every nonempty set X with a relation R with no terminal element there is an infinite sequence x_(n) R x_(n+1); implies countable choice, strictly weaker than AC` |
| 97 | `b83fa93f` | `Row` | `Axiom of countable choice (CC)` | `every countable family of nonempty sets has a choice function` |
| 98 | `2551c5eb` | `Row` | `Axiom of determinacy (AD)` | `every two-player game of length omega on naturals is determined; contradicts AC; holds in L(R) under large-cardinal hypotheses` |
| 99 | `709dea88` | `Row` | `Von Neumann-Bernays-Goedel (NBG)` | `classes as objects with class comprehension for formulas quantifying only over sets; conservative extension of ZFC for statements about sets` |
| 100 | `a8d463b9` | `Row` | `Morse-Kelley (MK)` | `class comprehension with quantification over classes; strictly stronger than ZFC, proves Con(ZFC)` |
| 101 | `1c248cea` | `Row` | `Quine's New Foundations (NF)` | `extensionality + stratified comprehension; has a universal set; refutes AC (Specker); the consistency of NF was a long-open problem, while the variant NFU with urelements is consistent (Jensen 1969)` |
| 102 | `d2daa930` | `Row` | `Tarski-Grothendieck set theory` | `ZFC plus an axiom of universes (every set lies in a Grothendieck universe); used for category theory` |
| 103 | `d79c4196` | `Row` | `Constructive set theory (CZF, IZF)` | `intuitionistic logic with restricted separation; replacement replaced by collection; avoids excluded middle` |
| 104 | `827ec0a8` | `Row` | `Anti-foundation axiom (AFA)` | `every accessible pointed graph has a unique decoration; allows non-well-founded sets such as x = {x}` |


#### P01.C06 Ordinals And Constructions Of Number Systems  (leaves 105..119, 15 leaves)

| ord | key | kind | expression | definition and facts |
|---:|:---|:---|:---|:---|
| | | | **Von Neumann ordinals** | |
| 105 | `5bae9f62` | `Row` | `Ordinal` | `a transitive set well-ordered by membership; 0 = empty set, n+1 = n cup {n}, omega = {0,1,2,...}` |
| 106 | `7f46615b` | `Row` | `Successor and limit ordinals` | `alpha + 1 = alpha cup {alpha}; a nonzero non-successor ordinal is a limit ordinal; omega is the least limit ordinal` |
| 107 | `33baa184` | `Row` | `Order on ordinals` | `alpha < beta iff alpha in beta; any set of ordinals is well-ordered; every well-ordered set is isomorphic to a unique ordinal` |
| 108 | `e8845a95` | `Row` | `Transfinite induction` | `if for every alpha (for all beta < alpha, P(beta)) -> P(alpha) then P holds for all ordinals` |
| 109 | `16d56926` | `Row` | `Transfinite recursion` | `for G defined on all sequences there is a unique F on ordinals with F(alpha) = G(F restricted to alpha)` |
| 110 | `9d4a962a` | `Row` | `Hartogs number` | `for every set X there is a least ordinal not injectable into X (no choice needed); the least cardinal not injectable into X is aleph(X)` |
| | | | **Number systems** | |
| 111 | `8b02c5b0` | `Row` | `Natural numbers` | `N = omega with successor S(n) = n cup {n}; Peano axioms provable in ZF from infinity` |
| 112 | `3b8e9522` | `Row` | `Integers` | `Z = (N x N)/~ with (a,b) ~ (c,d) iff a + d = b + c; (a,b) represents a - b` |
| 113 | `03d68300` | `Row` | `Rationals` | `Q = (Z x (Z setminus {0}))/~ with (a,b) ~ (c,d) iff a*d = b*c; ordered field` |
| 114 | `5e353e6c` | `Row` | `Reals by Dedekind cuts` | `R = set of nonempty proper downward-closed subsets of Q with no maximum; complete ordered field unique up to isomorphism` |
| 115 | `587628f2` | `Row` | `Reals by Cauchy sequences` | `R = Cauchy sequences of Q modulo sequences tending to 0` |
| 116 | `121b1e17` | `Row` | `Kuratowski pair` | `(a,b) = {{a},{a,b}}; (a,b) = (c,d) iff a = c and b = d` |
| 117 | `5a016fa1` | `Row` | `Wiener pair` | `(a,b) = {{empty set,{a}},{{b}}}; historical first pair` |
| 118 | `99fb8e0c` | `Row` | `Ordered n-tuples` | `(a_1,...,a_(n+1)) = ((a_1,...,a_n), a_(n+1)); a function on n is a tuple in the sequence sense` |
| 119 | `093274f7` | `Row` | `Function as set` | `f subseteq A x B with each a in A in exactly one pair (a,b); f(a) = b` |


#### P01.C07 Cumulative Hierarchy And Hereditarily Finite Sets  (leaves 120..129, 10 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Von Neumann hierarchy** | |
| 120 | `864d68b4` | `Row` | `V_0 = empty set, V_(alpha+1) = P(V_alpha), V_lambda = cup_(alpha<lambda) V_alpha` | `cumulative hierarchy; V = union over all ordinals (equals the universe under foundation)` |
| 121 | `61ca961b` | `Row` | `Sizes of V_n` | `\|V_0\|, \|V_1\|, \|V_2\|, \|V_3\|, \|V_4\|, \|V_5\| = 0, 1, 2, 4, 16, 65536; \|V_(n+1)\| = 2**\|V_n\| (tower of twos); V_6 has 2**65536 elements` |
| 122 | `2cc97d47` | `Row` | `Rank` | `rank(x) = least alpha with x in V_(alpha+1) = sup of (rank(y)+1) for y in x; rank(A) = 0 for A empty` |
| 123 | `4d7985da` | `Row` | `Hereditarily finite sets HF = V_omega` | `finite sets all of whose elements are hereditarily finite; countable; model of ZFC minus infinity` |
| 124 | `150898fd` | `Row` | `Ackermann coding` | `n -> {m : bit m of n is 1} (recursively) is a bijection N -> HF; the code of {} is 0, of {{}} is 1, of {{{}}} is 2` |
| 125 | `b4d57bf5` | `Row` | `Hereditarily countable sets` | `HC = hereditarily countable sets; model of ZFC minus power set` |
| 126 | `6e486e38` | `Row` | `Reflection principle` | `for every formula there is a V_alpha reflecting it; yields non-finite-axiomatisability of ZF` |
| 127 | `3c536533` | `Row` | `Transitive closure` | `TC(x) = smallest transitive set containing x; transitive iff TC(x) = x; exists in ZF via replacement and infinity` |
| 128 | `f9756c16` | `Row` | `Mostowski collapse` | `every well-founded extensional relation on a set is isomorphic to membership on a unique transitive set` |
| 129 | `997eaa1c` | `Row` | `Cardinality of V_(omega+alpha)` | `beth_alpha (the beth numbers) for the first levels beyond V_omega` |


#### P01.C08 Pairing Functions And Bijective Encodings  (leaves 130..138, 9 leaves)

| ord | key | kind | expression | formula and conditions |
|---:|:---|:---|:---|:---|
| | | | **Pairings on N** | |
| 130 | `35e7862e` | `Row` | `Cantor pairing` | `pi(x,y) = (x+y)*(x+y+1)/2 + y; bijection N x N -> N enumerating anti-diagonals; inverse: w = floor((sqrt(8z+1)-1)/2), y = z - w*(w+1)/2, x = w - y` |
| 131 | `cc01a8f3` | `Row` | `Szudzik elegant pairing` | `s(x,y) = y**2 + x if x < y else x**2 + x + y; bijection N x N -> N enumerating square shells` |
| 132 | `48215648` | `Row` | `Cantor n-tuples` | `iterate pi: pi_k(x_1..x_k) = pi(pi_(k-1)(x_1..x_(k-1)), x_k); bijection N**k -> N` |
| 133 | `ef5740bc` | `Row` | `Godel sequence numbering` | `(a_1,...,a_k) -> p_1**(a_1+1)*...*p_k**(a_k+1), injective N* -> N by unique factorisation` |
| 134 | `3b06f161` | `Row` | `Bijective base-k numeration` | `strings over k digits {1..k} correspond to N bijectively (no leading-zero ambiguity)` |
| 135 | `a0504674` | `Row` | `Ackermann bit coding` | `HF sets <-> N by n -> {m : bit m of n = 1}` |
| 136 | `ab909df3` | `Row` | `Calkin-Wilf enumeration` | `next(x) = 1/(2*floor(x) + 1 - x) from 1 lists every positive rational exactly once` |
| 137 | `56c4d710` | `Row` | `Stern-Brocot enumeration` | `mediant tree lists every positive rational exactly once, in lowest terms` |
| 138 | `a2ce929a` | `Row` | `Hilbert curve and Morton order` | `bit-interleaving (Morton) is a bijection of N**d (finite precision) to N; locality-preserving variants (Hilbert) use state machines` |


### Part P02 — CARDINALITY AND COUNTABILITY  (leaves 139..239)


#### P02.C01 Cardinality Basics And Comparison  (leaves 139..156, 18 leaves)

| ord | key | kind | expression | content and conditions |
|---:|:---|:---|:---|:---|
| | | | **Cardinality definitions** | |
| 139 | `805e6a9d` | `Row` | `Equinumerous` | `\|A\| = \|B\| iff there is a bijection A -> B; an equivalence relation on sets (a proper class of classes)` |
| 140 | `ced78f34` | `Row` | `Dominated` | `\|A\| <= \|B\| iff there is an injection A -> B; reflexive, transitive` |
| 141 | `1700eb35` | `Row` | `Strictly smaller` | `\|A\| < \|B\| iff \|A\| <= \|B\| and not \|B\| <= \|A\|` |
| 142 | `8b76215e` | `Row` | `Finite set` | `equinumerous to some n in omega; Dedekind-finite and finite coincide under (countable) choice` |
| 143 | `dc8f03e6` | `Row` | `Dedekind-infinite` | `a set with a bijection onto a proper subset (equivalently containing a copy of omega); every Dedekind-infinite set is infinite, the converse needs choice` |
| 144 | `153c0eaf` | `Row` | `Cardinal number (with AC)` | `the least ordinal equinumerous to the set (initial ordinal); aleph_0 = omega, aleph_(alpha+1) = Hartogs number of aleph_alpha` |
| 145 | `6dd0f8e3` | `Row` | `Pigeonhole principle` | `if \|A\| > \|B\| are finite there is no injection A -> B; every function from a larger finite set to a smaller finite set repeats a value` |
| | | | **Core theorems** | |
| 146 | `fedfdef3` | `Row` | `Cantor-Schroeder-Bernstein` | `\|A\| <= \|B\| and \|B\| <= \|A\| imply \|A\| = \|B\| (provable in ZF without choice)` |
| 147 | `627cd1d4` | `Row` | `Cantor's theorem` | `\|A\| < \|P(A)\| for every set A: injection a -> {a}; no surjection A -> P(A) by the diagonal set {x : x not in f(x)}` |
| 148 | `b5eb6d70` | `Row` | `Tower of cardinals` | `\|A\| < 2**\|A\| < 2**2**\|A\| < ... strictly increasing; no largest cardinal` |
| 149 | `91ee413a` | `Row` | `Trichotomy (AC)` | `for any sets A, B either \|A\| <= \|B\| or \|B\| <= \|A\|; equivalent to AC (Hartogs 1915)` |
| 150 | `597bb435` | `Row` | `Well-ordering of cardinals (AC)` | `every set can be well-ordered, so cardinals are the alephs; \|A\| = aleph_alpha for unique alpha when A is infinite` |
| 151 | `242244a9` | `Row` | `Every infinite set has a countable subset (DC or CC)` | `\|omega\| <= \|A\| for every infinite A requires some choice (CC suffices); fails in some ZF models` |
| 152 | `a949f620` | `Row` | `Dedekind: infinite iff Dedekind-infinite (AC)` | `under countable choice an infinite set has a proper subset in bijection with itself` |
| 153 | `d7a86d83` | `Row` | `A x A equinumerous with A for infinite A (AC)` | `\|A x A\| = \|A\| for every infinite set A (Hessenberg); equivalent to AC (Tarski)` |
| 154 | `fa053853` | `Row` | `Konig's theorem` | `if \|A_i\| < \|B_i\| for all i in I then \|sum_(i in I) A_i\| < \|prod_(i in I) B_i\| (AC)` |
| 155 | `3a771198` | `Row` | `Hartogs and Lindenbaum-Tarski` | `Hartogs: aleph(A) exists without AC; Lindenbaum-Tarski: AC is equivalent to comparability of all cardinals` |
| 156 | `25df3ace` | `Row` | `Schroeder-Bernstein, constructive proof` | `build f-orbits and take the A-side image on orbits that start in A, g-inverse on the rest; gives an explicit bijection` |


#### P02.C02 Cardinal Arithmetic  (leaves 157..179, 23 leaves)

| ord | key | kind | expression | statement and conditions |
|---:|:---|:---|:---|:---|
| | | | **Operations** | |
| 157 | `7c0c1cd0` | `Row` | `Sum and product` | `kappa + lambda = \|A + B\|; kappa*lambda = \|A x B\|; well defined on cardinals` |
| 158 | `7338d8a6` | `Row` | `Exponentiation` | `kappa**lambda = \|kappa**lambda set of functions\|; 2**kappa = \|P(kappa)\|` |
| 159 | `50aae49f` | `Row` | `Finite cardinals` | `agree with ordinary arithmetic of N` |
| 160 | `d76b994f` | `Row` | `Commutativity, associativity, distributivity` | `kappa + lambda = lambda + kappa, kappa*(lambda + mu) = kappa*lambda + kappa*mu, kappa**(lambda + mu) = kappa**lambda * kappa**mu, kappa**(lambda*mu) = (kappa**lambda)**mu` |
| 161 | `3d056169` | `Row` | `Monotonicity` | `kappa <= lambda implies kappa + mu <= lambda + mu, kappa*mu <= lambda*mu, kappa**mu <= lambda**mu, mu**kappa <= mu**lambda (mu nonzero)` |
| | | | **Infinite cardinals (AC)** | |
| 162 | `22679610` | `Row` | `Absorption` | `if kappa is infinite and 0 < lambda <= kappa then kappa + lambda = kappa and kappa*lambda = kappa = max(kappa, lambda) for lambda >= 1` |
| 163 | `de651209` | `Row` | `Hessenberg` | `kappa*kappa = kappa for every infinite cardinal kappa` |
| 164 | `8b51294d` | `Row` | `Subtraction and division fail` | `aleph_0 + 1 = aleph_0 + aleph_0 = aleph_0; no cancellation law` |
| 165 | `bc516774` | `Row` | `Union of a family` | `\|cup_(i in I) A_i\| <= \|I\| * sup \|A_i\|; a countable union of countable sets is countable (CC needed)` |
| 166 | `ba239f1f` | `Row` | `Exponent absorption` | `for 2 <= lambda <= 2**kappa: lambda**kappa = 2**kappa` |
| 167 | `375f1217` | `Row` | `Hausdorff formula` | `aleph_(alpha+1)**aleph_beta = aleph_(alpha+1) * aleph_alpha**aleph_beta` |
| 168 | `3e67f596` | `Row` | `Shelah bound` | `if aleph_omega is a strong limit cardinal then 2**aleph_omega < aleph_(omega_4); the singular case of cardinal exponentiation needs pcf theory` |
| 169 | `7f6c04bb` | `Row` | `Singular cardinal hypothesis (SCH)` | `for every singular strong limit kappa, 2**kappa = kappa**+; Silver 1974: a singular strong limit of uncountable cofinality cannot be the least failure of SCH; Solovay: SCH holds above a strongly compact cardinal; SCH can fail given large cardinals (Magidor)` |
| | | | **Specific values** | |
| 170 | `6529d449` | `Row` | `aleph_0 + aleph_0 = aleph_0*aleph_0 = aleph_0` | `countable sums and finite products of countable sets are countable` |
| 171 | `7e81584c` | `Row` | `2**aleph_0 = c` | `cardinality of R; c = \|P(N)\| = \|R\| = \|R**n\| = \|C\| = \|sequences of naturals\| = \|continuous functions R -> R\|` |
| 172 | `99c8941b` | `Row` | `aleph_0**aleph_0 = c` | `N**N has cardinality continuum (Baire space); c**aleph_0 = c` |
| 173 | `fb6ebacc` | `Row` | `c**c = 2**c = \|R**R\|` | `all functions R -> R; strictly larger than c` |
| 174 | `9f8c5224` | `Row` | `Number of subsets of N of each size` | `finite subsets: aleph_0; infinite subsets: c; countably infinite subsets: c` |
| 175 | `203ec205` | `Row` | `Number of ultrafilters on N` | `2**c (Pospisil); the existence of a non-principal ultrafilter on N is not provable in ZF` |
| 176 | `0bbdeebf` | `Row` | `Number of sigma-algebras / Borel sets on R` | `Borel sets: c; Lebesgue measurable sets: 2**c; open sets: c; closed sets: c` |
| 177 | `99e9f5de` | `Row` | `Number of well-orders on N` | `c; there are aleph_1 countable ordinals, which are the order types of the countable well-orders` |
| 178 | `fd066661` | `Row` | `Number of non-isomorphic countable linear orders` | `c; countable dense linear orders without endpoints: 1 (Cantor, isomorphic to Q)` |
| 179 | `2e182273` | `Row` | `Number of group structures on a countable set` | `c (and c non-isomorphic countable groups)` |


#### P02.C03 Beth Numbers Continuum Hypothesis And Independence  (leaves 180..196, 17 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Beth and aleph hierarchy** | |
| 180 | `9213ec15` | `Row` | `beth_0 = aleph_0, beth_(alpha+1) = 2**beth_alpha, beth_lambda = sup beth_alpha` | `beth numbers; beth_1 = c` |
| 181 | `36a5a3ed` | `Row` | `aleph_(alpha) <= beth_(alpha)` | `for all alpha (AC)` |
| 182 | `36d59f1f` | `Row` | `Continuum hypothesis (CH)` | `2**aleph_0 = aleph_1 (beth_1 = aleph_1)` |
| 183 | `70933877` | `Row` | `Generalized CH (GCH)` | `2**aleph_alpha = aleph_(alpha+1) for all alpha; implies AC (Sierpinski) and SCH` |
| 184 | `797f8436` | `Row` | `Goedel 1938` | `CH and GCH hold in L, so ZF + CH and ZFC + GCH are consistent if ZF is` |
| 185 | `0d3625a3` | `Row` | `Cohen 1963` | `ZFC + not CH is consistent if ZFC is (forcing); c can be aleph_2 or much larger` |
| 186 | `7eb863e1` | `Row` | `Easton's theorem` | `for regular cardinals the function kappa -> 2**kappa can be any non-decreasing function with cf(2**kappa) > kappa (consistent with ZFC)` |
| 187 | `d92d8b41` | `Row` | `Konig cofinality of the continuum` | `cf(2**kappa) > kappa; in particular cf(c) > aleph_0, so c is not aleph_omega` |
| 188 | `d715f7e1` | `Row` | `Martin's axiom (MA)` | `for ccc posets and fewer than c dense sets there is a generic filter; MA + not CH consistent; implies 2**kappa = c for kappa < c` |
| 189 | `bae1b125` | `Row` | `Proper forcing axiom (PFA)` | `implies c = aleph_2` |
| 190 | `0f2de0b6` | `Row` | `Suslin's problem` | `whether every complete dense linear order without endpoints satisfying ccc is separable (R); independent of ZFC (MA + not CH implies yes, V = L implies no)` |
| 191 | `ec94fd27` | `Row` | `Whitehead problem` | `is every Whitehead group free: independent of ZFC (Shelah)` |
| 192 | `040b1eb9` | `Row` | `Banach-Tarski paradox (AC)` | `a solid ball in R**3 is equidecomposable with two copies of itself using five pieces; relies on a free subgroup of SO(3) and non-measurable sets` |
| 193 | `c37ec39b` | `Row` | `Vitali set (AC)` | `a subset of [0,1] meeting each coset of Q in exactly one point; not Lebesgue measurable` |
| 194 | `65a28ebf` | `Row` | `Solovay model` | `ZF + DC + every set of reals is Lebesgue measurable is consistent relative to an inaccessible cardinal` |
| 195 | `449e021c` | `Row` | `Large cardinal hierarchy (statements only)` | `inaccessible, Mahlo, weakly compact, measurable, strong, Woodin, supercompact, huge with strictly increasing consistency strength; Kunen: there is no nontrivial elementary embedding V -> V in ZFC` |
| 196 | `4a38186c` | `Row` | `Inaccessible cardinal` | `uncountable regular strong limit cardinal kappa; V_kappa is a model of ZFC; existence not provable in ZFC` |


#### P02.C04 Countability Results  (leaves 197..220, 24 leaves)

| ord | key | kind | expression | statement and conditions |
|---:|:---|:---|:---|:---|
| | | | **Countable sets** | |
| 197 | `fb659f2c` | `Row` | `Countable` | `finite or equinumerous to N; countably infinite: aleph_0` |
| 198 | `6d6d4d37` | `Row` | `Subsets and images` | `every subset of a countable set is countable; the image of a countable set under any function is countable` |
| 199 | `fca166aa` | `Row` | `Finite products` | `N**k, Z**k, Q**k are countable (Cantor pairing)` |
| 200 | `41e3ec05` | `Row` | `Countable unions (CC)` | `a countable union of countable sets is countable; needs countable choice in general (ZF alone is consistent with R being a countable union of countable sets)` |
| 201 | `678a723c` | `Row` | `Finite sequences` | `N* = union of N**k is countable; the set of finite strings over a countable alphabet is countable` |
| 202 | `cf0ad10d` | `Row` | `Finite subsets` | `the set of finite subsets of a countable set is countable (HF is countable)` |
| 203 | `bb80a534` | `Row` | `Z, Q, algebraic numbers` | `countable: Q by Calkin-Wilf or Cantor pairing; algebraic numbers as roots of integer polynomials (countable many polynomials, finitely many roots each)` |
| 204 | `088490e1` | `Row` | `Computable numbers and definable reals` | `countable: only countably many Turing machines or formulas` |
| 205 | `aeeda47c` | `Row` | `Integer-coefficient polynomials` | `Z[x] and Z[x_1,...,x_n] countable` |
| 206 | `2ca283be` | `Row` | `Countable ordinals` | `the set of countable ordinals is of cardinality aleph_1 and is itself well-ordered, not countable` |
| 207 | `4981ffdc` | `Row` | `Closed intervals and open intervals` | `[0,1], (0,1), and R are all of cardinality c via explicit bijections` |
| 208 | `0efebe2e` | `Row` | `Countable dense subsets` | `R has Q; R**n is separable; any separable metric space has cardinality at most c` |
| | | | **Uncountable sets** | |
| 209 | `10971371` | `Row` | `Cantor diagonal proof` | `(0,1) is uncountable: given a list of expansions build x differing from the n-th at the n-th digit (avoid 0/9 tails)` |
| 210 | `0d9664f6` | `Row` | `Binary sequences` | `2**N = {0,1}**N has cardinality c; the Cantor set is in bijection with 2**N so has cardinality c, measure 0` |
| 211 | `db808c26` | `Row` | `P(N) is uncountable` | `by Cantor's theorem; P(N) is in bijection with R` |
| 212 | `c8ddaddb` | `Row` | `Irrationals and transcendentals` | `R setminus Q and the transcendental numbers have cardinality c (as complements of countable sets in a set of size c)` |
| 213 | `eb7c035f` | `Row` | `Cantor set properties` | `uncountable, perfect, nowhere dense, compact, totally disconnected, Lebesgue measure 0, homeomorphic to 2**N` |
| 214 | `b3516e7f` | `Row` | `Functions N -> N` | `N**N has cardinality c; continuous functions R -> R are determined by values on Q so have cardinality c` |
| 215 | `ece9a3eb` | `Row` | `Number of functions R -> R` | `2**c > c` |
| 216 | `abb52ff6` | `Row` | `Binary relations on N` | `2**(aleph_0**2) = c` |
| 217 | `4df354b6` | `Row` | `Set of all Turing machines/programs` | `countable; set of all functions N -> N: c, so most functions are not computable` |
| | | | **Ordering of countable sets** | |
| 218 | `d806bcf7` | `Row` | `Cantor theorem on dense orders` | `any two countable dense linear orders without endpoints are order-isomorphic (back-and-forth); the unique such order is (Q,<)` |
| 219 | `ae9f1f10` | `Row` | `Countable orders embed in Q` | `every countable linear order embeds into (Q,<) (Cantor), hence every countable ordinal is isomorphic to a well-ordered subset of Q` |
| 220 | `92a9c959` | `Row` | `Aronszajn tree` | `an uncountable tree with no uncountable branch and countable levels; exists in ZFC` |


#### P02.C05 Ordinal Arithmetic And Cofinality  (leaves 221..239, 19 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Ordinal operations** | |
| 221 | `ceaeb009` | `Row` | `Addition` | `alpha + 0 = alpha, alpha + (beta + 1) = (alpha + beta) + 1, alpha + lambda = sup_(beta<lambda)(alpha + beta) (lambda limit); order type of alpha followed by beta` |
| 222 | `3f527113` | `Row` | `Multiplication` | `alpha*0 = 0, alpha*(beta + 1) = alpha*beta + alpha, alpha*lambda = sup_(beta<lambda) alpha*beta (lambda limit); alpha*beta is the order type of beta copies of alpha laid end to end` |
| 223 | `7338d8a6` | `Row` | `Exponentiation` | `alpha**0 = 1, alpha**(beta+1) = alpha**beta * alpha, alpha**lambda = sup_(beta<lambda) alpha**beta (alpha > 0)` |
| 224 | `8bee0284` | `Row` | `Non-commutativity` | `1 + omega = omega != omega + 1; 2*omega = omega != omega*2 = omega + omega; omega**2 != 2**omega = omega` |
| 225 | `e36a4330` | `Row` | `Associativity and left distributivity` | `(alpha+beta)+gamma = alpha+(beta+gamma), (alpha*beta)*gamma = alpha*(beta*gamma), alpha*(beta+gamma) = alpha*beta + alpha*gamma; right distributivity fails: (1+1)*omega = omega != omega + omega` |
| 226 | `148c89cc` | `Row` | `Left cancellation and monotonicity` | `alpha + beta = alpha + gamma implies beta = gamma; beta < gamma implies alpha + beta < alpha + gamma; on the right only beta <= gamma implies beta + alpha <= gamma + alpha (weak)` |
| 227 | `1555e001` | `Row` | `Subtraction` | `if alpha <= beta there is a unique gamma with alpha + gamma = beta` |
| 228 | `be32cd59` | `Row` | `Division with remainder` | `for beta > 0 every alpha = beta*gamma + delta with delta < beta uniquely` |
| 229 | `b1d86fbb` | `Row` | `Cantor normal form` | `every alpha > 0 is uniquely omega**b_1 * c_1 + ... + omega**b_k * c_k with alpha >= b_1 > ... > b_k and positive integers c_i` |
| 230 | `00446ad1` | `Row` | `Epsilon numbers` | `solutions of omega**eps = eps; eps_0 = sup{omega, omega**omega, omega**omega**omega, ...} is the proof-theoretic ordinal of Peano arithmetic` |
| 231 | `47fb3d44` | `Row` | `Natural (Hessenberg) sum` | `commutative, associative, strictly monotone sum from adding Cantor normal form coefficients` |
| 232 | `7cb394f2` | `Row` | `Ordinal sums of order types` | `order type of A + B is alpha + beta; of lexicographic B x A is alpha*beta` |
| | | | **Cofinality and regularity** | |
| 233 | `709cd683` | `Row` | `Cofinality` | `cf(alpha) = least order type of a cofinal subset; cf(alpha + 1) = 1; cf of a limit ordinal is a regular cardinal` |
| 234 | `d3b0838d` | `Row` | `Regular and singular` | `kappa regular iff cf(kappa) = kappa; aleph_0 and every successor cardinal (AC) are regular; aleph_omega is singular with cf = omega` |
| 235 | `8988a675` | `Row` | `Konig's cofinality theorem` | `cf(2**kappa) > kappa and kappa**cf(kappa) > kappa` |
| 236 | `001eb386` | `Row` | `Weakly and strongly inaccessible` | `regular limit cardinal > aleph_0 (weak); regular strong limit (strong)` |
| 237 | `f1014fa2` | `Row` | `Aleph and beth fixed points` | `aleph_alpha = alpha for some alpha (the first is a limit of aleph_0, aleph_aleph_0, ...); same for beth` |
| 238 | `ee87218f` | `Row` | `Goodstein theorem` | `every Goodstein sequence terminates; unprovable in Peano arithmetic, provable by induction up to eps_0` |
| 239 | `9e1ca909` | `Row` | `Hydra game` | `every Hercules strategy terminates by ordinal measure below eps_0; same independence as Goodstein` |


### Part P03 — RELATIONS AND EQUIVALENCE RELATIONS  (leaves 240..367)


#### P03.C01 Binary Relation Definitions And Properties  (leaves 240..271, 32 leaves)

| ord | key | kind | expression | definition |
|---:|:---|:---|:---|:---|
| | | | **Basic objects** | |
| 240 | `6fda1998` | `Row` | `Binary relation` | `R subseteq A x B; write a R b for (a,b) in R; relation on A when B = A` |
| 241 | `867583fc` | `Row` | `Domain, range, field` | `dom R = {a : exists b, aRb}; ran R = {b : exists a, aRb}; field = dom cup ran` |
| 242 | `cbe6f5af` | `Row` | `Inverse (converse)` | `R**(-1) = {(b,a) : aRb}; (R**(-1))**(-1) = R` |
| 243 | `3a40fc3d` | `Row` | `Complement` | `R^c = (A x B) setminus R` |
| 244 | `fd454f0d` | `Row` | `Identity (diagonal)` | `I_A = {(a,a) : a in A}` |
| 245 | `5760a90d` | `Row` | `Universal and empty relations` | `A x B and the empty set` |
| 246 | `8a93ad99` | `Row` | `Composition` | `R;S = {(a,c) : exists b, aRb and bSc} (diagrammatic); S o R is the same set in functional order; associative, identity I` |
| 247 | `6d3e53cb` | `Row` | `Image of a set under a relation` | `R[X] = {b : exists a in X, aRb}; R**(-1)[Y] is the preimage` |
| 248 | `9db32ccd` | `Row` | `Restriction` | `R\|_X = R cap (X x B)` |
| 249 | `1474fb61` | `Row` | `Matrix representation` | `for finite A, B the Boolean matrix M_R with entry 1 iff aRb; M_(R;S) = M_R * M_S over the Boolean semiring (or, M_R and M_S as 0/1 matrices, the support of the integer product)` |
| 250 | `a1e42382` | `Row` | `Number of relations` | `there are 2**(\|A\|*\|B\|) relations from A to B; 2**(n**2) on an n-set` |
| | | | **Properties of a relation R on A** | |
| 251 | `cea209fb` | `Row` | `Reflexive` | `for all a: aRa; diagonal contained in R` |
| 252 | `2e6a5a6e` | `Row` | `Irreflexive` | `for all a: not aRa` |
| 253 | `fbf42700` | `Row` | `Symmetric` | `aRb implies bRa; R = R**(-1)` |
| 254 | `6fc021b8` | `Row` | `Antisymmetric` | `aRb and bRa imply a = b; R cap R**(-1) subseteq I` |
| 255 | `4e346bef` | `Row` | `Asymmetric` | `aRb implies not bRa; equivalent to irreflexive and antisymmetric` |
| 256 | `c1b40112` | `Row` | `Transitive` | `aRb and bRc imply aRc; R;R subseteq R` |
| 257 | `892e021a` | `Row` | `Total (connex, strongly connected)` | `for all a, b: aRb or bRa (hence reflexive)` |
| 258 | `bd1c24bf` | `Row` | `Trichotomous` | `for all a != b exactly one of aRb, bRa, and not aRa` |
| 259 | `93471898` | `Row` | `Connected (semiconnex)` | `for all a != b: aRb or bRa` |
| 260 | `a206a1c7` | `Row` | `Euclidean` | `aRb and aRc imply bRc` |
| 261 | `53cb1350` | `Row` | `Dense` | `aRb implies there is c with aRc and cRb` |
| 262 | `92de620c` | `Row` | `Serial (left-total)` | `for all a there is b with aRb` |
| 263 | `e16c8177` | `Row` | `Functional and right-unique` | `aRb and aRc imply b = c; a relation of this kind is a partial function` |
| 264 | `907dc08f` | `Row` | `Difunctional` | `aRb, cRb, cRd imply aRd; equivalently R;R**(-1);R subseteq R; equivalently R is a disjoint union of rectangles B_i x C_i with the B_i pairwise disjoint and the C_i pairwise disjoint` |
| 265 | `990a3541` | `Row` | `Well-founded` | `every nonempty subset has an R-minimal element; no infinite descending R-chain (with dependent choice)` |
| 266 | `13bfcd9e` | `Row` | `Idempotent` | `R;R = R; holds for every reflexive and transitive relation (preorder), and for every equivalence relation` |
| 267 | `ccfe3e19` | `Row` | `Alternative characterisations` | `R reflexive iff I subseteq R; symmetric iff R subseteq R**(-1); transitive iff R;R subseteq R; antisymmetric iff R cap R**(-1) subseteq I` |
| 268 | `54010a33` | `Row` | `Relations between properties` | `asymmetric = irreflexive + antisymmetric; strict order = irreflexive + transitive (hence asymmetric); symmetric + transitive + serial = equivalence relation; symmetric + transitive relations are partial equivalence relations` |
| 269 | `8938b068` | `Row` | `Orders as combinations` | `preorder: reflexive + transitive; partial order: preorder + antisymmetric; strict partial order: irreflexive + transitive; total preorder: preorder + total; total order: partial order + total; equivalence: preorder + symmetric` |
| 270 | `a9941d8c` | `Row` | `Tolerance relation` | `reflexive and symmetric (similarity); maximal cliques are preclasses; not transitive in general` |
| 271 | `c84b3567` | `Row` | `Quasi-order` | `synonym for preorder` |


#### P03.C02 Counts Of Relations On Small Sets  (leaves 272..291, 20 leaves)

| ord | key | kind | expression | count and checked values |
|---:|:---|:---|:---|:---|
| | | | **Closed formulas** | |
| 272 | `7fb89fe9` | `Row` | `All relations` | `2**(n**2): 1, 2, 16, 512, 65536 for n = 0..4` |
| 273 | `2ad86068` | `Row` | `Reflexive (or irreflexive)` | `2**(n**2 - n): 1, 1, 4, 64, 4096` |
| 274 | `fbf42700` | `Row` | `Symmetric` | `2**(n*(n+1)/2): 1, 2, 8, 64, 1024` |
| 275 | `6fc021b8` | `Row` | `Antisymmetric` | `2**n * 3**(n*(n-1)/2): 1, 2, 12, 216, 11664` |
| 276 | `4e346bef` | `Row` | `Asymmetric` | `3**(n*(n-1)/2): 1, 1, 3, 27, 729` |
| 277 | `da1c765b` | `Row` | `Connex (total)` | `3**(n*(n-1)/2): 1, 1, 3, 27, 729 (diagonal forced)` |
| 278 | `e168c074` | `Row` | `Total orders` | `n!: 1, 1, 2, 6, 24` |
| 279 | `5197e951` | `Row` | `Functions A -> A` | `n**n: 1, 1, 4, 27, 256` |
| | | | **Sequences without a simple closed form** | |
| 280 | `acafd633` | `Row` | `Transitive relations` | `1, 2, 13, 171, 3994, 154303, 9415189 (n = 0..6)` |
| 281 | `8dee17b0` | `Row` | `Equivalence relations (Bell numbers)` | `1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147, 115975 for n = 0..10` |
| 282 | `babd1a1a` | `Row` | `Preorders (labelled; equals labelled finite topologies)` | `1, 1, 4, 29, 355, 6942, 209527 (n = 0..6); n <= 4 checked by enumeration` |
| 283 | `d16eefd5` | `Row` | `Partial orders (labelled)` | `1, 1, 3, 19, 219, 4231, 130023, 6129859 (n = 0..7); n <= 4 checked` |
| 284 | `44571ece` | `Row` | `Strict partial orders (labelled)` | `same as partial orders: 1, 1, 3, 19, 219, 4231` |
| 285 | `ea5e9b25` | `Row` | `Total preorders (weak orders; Fubini numbers)` | `1, 1, 3, 13, 75, 541, 4683, 47293; n <= 4 checked; = sum_k k!*S(n,k)` |
| 286 | `460f8965` | `Row` | `Symmetric and transitive (partial equivalence relations)` | `Bell(n+1): 1, 2, 5, 15, 52 for n = 0..4 (checked)` |
| 287 | `3b08928c` | `Row` | `Reflexive and symmetric (tolerance relations)` | `2**(n*(n-1)/2) = number of labelled graphs: 1, 1, 2, 8, 64` |
| 288 | `5d4f4ab7` | `Row` | `Total preorders unlabelled` | `compositions of n: 2**(n-1) for n >= 1: 1, 2, 4, 8, 16` |
| 289 | `4b6003f3` | `Row` | `Unlabelled preorders (finite topologies up to homeomorphism)` | `1, 3, 9, 33, 139, 718 for n = 1..6; n <= 4 checked` |
| 290 | `ebb94089` | `Row` | `Unlabelled posets` | `1, 1, 2, 5, 16, 63, 318, 2045, 16999, 183231, 2567284 (n = 0..10); n <= 6 checked` |
| 291 | `fe8e8332` | `Row` | `Unlabelled lattices` | `1, 1, 1, 2, 5, 15, 53, 222, 1078, 5994, 37622 (n = 1..11); n <= 6 checked` |


#### P03.C03 Closures Of Relations And Composition Algebra  (leaves 292..318, 27 leaves)

| ord | key | kind | expression | conditions |
|---:|:---|:---|:---|:---|
| | | | **Closure operations** | |
| 292 | `3f0d65f4` | `Row` | `Reflexive closure` | `r(R) = R cup I_A` |
| 293 | `ee79ea75` | `Row` | `Symmetric closure` | `s(R) = R cup R**(-1)` |
| 294 | `3c536533` | `Row` | `Transitive closure` | `R+ = union_(k>=1) R**k (powers under composition); for \|A\| = n, union over k <= n suffices` |
| 295 | `c78ba6dd` | `Row` | `Reflexive transitive closure` | `R* = I cup R+` |
| 296 | `7b412140` | `Row` | `Equivalence closure` | `(R cup R**(-1) cup I)+ = smallest equivalence relation containing R; also equal to t(s(r(R)))` |
| 297 | `153cfc98` | `Row` | `Order of closures` | `r commutes with s and with t; t(s(R)) is symmetric and transitive but s(t(R)) need not be transitive, so the equivalence closure is t(s(r(R)))` |
| 298 | `5ce56781` | `Row` | `Closure as an operator` | `each closure is extensive, monotone and idempotent (a closure operator on P(A x A)); closed sets are the relations with the property` |
| 299 | `9fc69fd2` | `Row` | `Warshall algorithm` | `transitive closure of a Boolean n x n matrix in n**3 bit operations: for k, for i with A[i][k], for j: A[i][j] \|= A[k][j]; correct by induction on the allowed intermediate vertices` |
| 300 | `3100793e` | `Row` | `Warshall bitset form` | `row OR gives O(n**3/w) word operations (w word size)` |
| 301 | `53f7f86d` | `Row` | `Transitive closure by matrix multiplication` | `O(M(n)) with fast Boolean matrix multiplication M(n) = O(n**omega), omega < 2.372; transitive closure and Boolean matrix product are equivalent (Fischer-Meyer)` |
| 302 | `27b5b306` | `Row` | `Closure of a DAG` | `transitive closure of a DAG with n nodes and m edges in O(n*m) by reverse topological bitset propagation` |
| 303 | `71debdd6` | `Row` | `Floyd-Warshall form` | `shortest paths use the same triple loop with min and plus; transitive closure is the Boolean-semiring case` |
| 304 | `af680acf` | `Row` | `Transitive reduction` | `for a finite DAG (strict partial order) the unique minimal relation with the same transitive closure is the set of covering pairs (Hasse diagram edges); computable in the time of transitive closure (Aho-Garey-Ullman)` |
| 305 | `3dd8bbf6` | `Row` | `Transitive closure is a left adjoint` | `transitive closure is left adjoint to the inclusion of transitive relations into relations, ordered by inclusion` |
| | | | **Composition and converse laws** | |
| 306 | `4f2dba8b` | `Row` | `Associativity` | `(R;S);T = R;(S;T)` |
| 307 | `7e03a97a` | `Row` | `Converse of a composition` | `(R;S)**(-1) = S**(-1);R**(-1)` |
| 308 | `2271b6e0` | `Row` | `Distribution over union` | `R;(S cup T) = R;S cup R;T and (R cup S);T = R;T cup S;T (also infinite unions)` |
| 309 | `5476a972` | `Row` | `Over intersection` | `R;(S cap T) subseteq R;S cap R;T, equality when R is a functional relation (a function)` |
| 310 | `890880c2` | `Row` | `Monotone` | `R subseteq R' implies R;S subseteq R';S` |
| 311 | `c1d755e9` | `Row` | `Dedekind modular law` | `R;S cap T subseteq (R cap T;S**(-1));(S cap R**(-1);T)` |
| 312 | `a16f06d9` | `Row` | `Schroeder equivalences` | `R;S subseteq T iff R**(-1);T^c subseteq S^c iff T^c;S**(-1) subseteq R^c (with ^c the complement)` |
| 313 | `1960e5d7` | `Row` | `Residuals (right and left division)` | `T/S = largest R with R;S subseteq T; R backslash T = largest S with R;S subseteq T (Galois-connection structure of relation algebra)` |
| 314 | `da8ee25d` | `Row` | `Powers and nilpotence` | `R is nilpotent (R**k = empty set) iff the relation is acyclic as a digraph on finite A` |
| 315 | `87f5ce8b` | `Row` | `Number of paths` | `entry (i,j) of the integer matrix power M**k is the number of directed walks of length k from i to j; the Boolean power gives existence` |
| 316 | `2fad8764` | `Row` | `Relation algebra (Tarski)` | `Boolean algebra with composition, converse and identity; the full relation algebra on a set is representable; not every abstract relation algebra is representable (Lyndon)` |
| 317 | `d10322d6` | `Row` | `Representable relation algebras` | `the class RRA is not finitely axiomatisable (Monk); equational theory undecidable (Tarski-Givant)` |
| 318 | `22b53f2c` | `Row` | `Relational Kleene algebra` | `relations on A form a Kleene algebra with star R* = reflexive transitive closure; the equational theory of Kleene algebra (no converse) equals the identities of regular languages (Kozen, Krob)` |


#### P03.C04 Equivalence Relations And Partitions  (leaves 319..347, 29 leaves)

| ord | key | kind | expression | content and conditions |
|---:|:---|:---|:---|:---|
| | | | **Fundamental theorem** | |
| 319 | `e465d39f` | `Row` | `Equivalence relation` | `reflexive, symmetric, transitive; classes [a] = {b : a ~ b}` |
| 320 | `407d4e7e` | `Row` | `Classes partition the set` | `any two classes are equal or disjoint, and their union is A` |
| 321 | `71f9aa9a` | `Row` | `Partition gives an equivalence` | `a ~ b iff a and b lie in the same block; this is a bijection between equivalence relations on A and partitions of A` |
| 322 | `51267760` | `Row` | `Number of equivalence relations` | `Bell number B(n) = number of partitions of an n-set: 1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147, 115975 (n = 0..10; checked by restricted-growth strings for n <= 7)` |
| 323 | `cdce477f` | `Row` | `Partitions into k blocks` | `Stirling number of the second kind S(n,k) = (1/k!) sum_(j=0..k) (-1)**(k-j) C(k,j) j**n` |
| 324 | `a96f70cb` | `Row` | `Stirling recurrence` | `S(n,k) = k*S(n-1,k) + S(n-1,k-1), S(0,0) = 1; B(n) = sum_k S(n,k)` |
| 325 | `e7990060` | `Row` | `S(n,k) table n = 1..8` | `n=1: 1; n=2: 1 1; n=3: 1 3 1; n=4: 1 7 6 1; n=5: 1 15 25 10 1; n=6: 1 31 90 65 15 1; n=7: 1 63 301 350 140 21 1; n=8: 1 127 966 1701 1050 266 28 1` |
| 326 | `bf4ec1bc` | `Row` | `Special values of S` | `S(n,1) = 1, S(n,2) = 2**(n-1) - 1, S(n,n-1) = C(n,2), S(n,n) = 1` |
| 327 | `226e6cd3` | `Row` | `Bell recurrence and triangle` | `B(n+1) = sum_(k=0..n) C(n,k) B(k); Bell triangle with a(0,0) = 1 and each row starting with the last entry of the previous row` |
| 328 | `91e57810` | `Row` | `Dobinski formula` | `B(n) = (1/e) sum_(k>=0) k**n / k!` |
| 329 | `4d5aad28` | `Row` | `Exponential generating function` | `sum B(n) x**n/n! = exp(exp(x) - 1)` |
| 330 | `29dbe062` | `Row` | `Touchard congruence` | `B(p+n) = B(n) + B(n+1) mod p for prime p (checked p <= 13)` |
| 331 | `cef5a973` | `Row` | `Ordered Bell (Fubini) numbers` | `number of weak orders on n labelled elements = sum_k k!*S(n,k): 1, 1, 3, 13, 75, 541, 4683, 47293` |
| 332 | `97c7fc18` | `Row` | `Growth of Bell numbers` | `B(n) < (0.792*n/ln(n+1))**n (Berend-Tassa); B(n) ~ (1/sqrt(n)) (n/W(n))**(n+1/2) exp(n/W(n) - n - 1) with W the Lambert function; ln B(n)/n = ln n - ln ln n - 1 + o(1)` |
| 333 | `f652102c` | `Row` | `Falling factorial expansion` | `sum_k S(n,k) * x*(x-1)*...*(x-k+1) = x**n (checked), expressing powers through falling factorials` |
| | | | **Quotient constructions** | |
| 334 | `c162683b` | `Row` | `Canonical surjection` | `pi: A -> A/~, a -> [a]; pi(a) = pi(b) iff a ~ b` |
| 335 | `30a19a00` | `Row` | `Kernel of a function` | `ker f = {(a,b) : f(a) = f(b)} is an equivalence relation; every equivalence relation is the kernel of its canonical surjection` |
| 336 | `d34b13e1` | `Row` | `First isomorphism theorem for sets` | `every function f: A -> B factors uniquely as A -> A/ker f -> f(A) -> B: surjection, bijection, injection` |
| 337 | `2002511c` | `Row` | `Universal property of the quotient` | `f: A -> B constant on classes of ~ factors uniquely through A/~` |
| 338 | `149de63d` | `Row` | `Lattice of equivalence relations` | `Eq(A) ordered by inclusion is a complete lattice; meet = intersection; join = transitive closure of the union (the union of the alternating compositions E;F;E;...)` |
| 339 | `08b21372` | `Row` | `Shape of the partition lattice` | `Eq(A) is isomorphic to the partition lattice Pi(A) under refinement; for \|A\| = n: rank n-1, C(n,2) atoms, 2**(n-1) - 1 coatoms` |
| 340 | `2d566871` | `Row` | `Commuting equivalences` | `join of E and F equals E;F iff E;F = F;E; permutable congruences in Mal'cev varieties` |
| 341 | `4de69079` | `Row` | `Orbit equivalence` | `the orbits of a group action partition the set: a ~ b iff b = g(a) for some group element g` |
| 342 | `91479638` | `Row` | `Congruence on an algebra` | `an equivalence relation compatible with the operations; quotient algebra A/theta; the lattice Con(A) is algebraic` |
| 343 | `4e81b672` | `Row` | `Equivalence relation versus partial equivalence` | `a symmetric transitive relation is an equivalence relation on its field; counted by Bell(n+1) on an n-set (extra choice of the field)` |
| 344 | `63bff0a9` | `Row` | `Setoid` | `a set with an equivalence relation, used in type theory and constructive mathematics as quotient substitute` |
| 345 | `42fedc1b` | `Row` | `Choice of representatives` | `a transversal (one element per class) exists for every equivalence relation under AC; equivalent to AC (for sets of nonempty disjoint sets)` |
| 346 | `fec23bf8` | `Row` | `Vitali equivalence` | `x ~ y iff x - y in Q on [0,1] has uncountably many classes; a transversal is a non-measurable set (AC)` |
| 347 | `28b9e88a` | `Row` | `Hamel basis` | `R as a vector space over Q has a basis under AC, of cardinality c` |


#### P03.C05 Preorders Topologies And Special Relation Classes  (leaves 348..367, 20 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Preorders and finite topologies** | |
| 348 | `9f9c95a2` | `Row` | `Preorder to poset` | `preorder R induces equivalence a ~ b iff aRb and bRa; the quotient A/~ is a poset (Alexandroff)` |
| 349 | `3833723c` | `Row` | `Alexandrov topology` | `on a finite set, preorders correspond bijectively to topologies (open sets = up-sets); T0 topologies correspond to partial orders` |
| 350 | `86c813a5` | `Row` | `Counts` | `labelled topologies on n points: 1, 4, 29, 355, 6942, 209527 (n = 1..6); T0 topologies: labelled posets 1, 3, 19, 219, 4231, 130023` |
| 351 | `253b83b7` | `Row` | `Specialisation order` | `x <= y iff x in closure of {y}; a topology is T0 iff its specialisation order is antisymmetric` |
| 352 | `183c4e66` | `Row` | `Total preorder` | `ranking with ties; equals an ordered set partition; counted by Fubini numbers` |
| 353 | `31f22c64` | `Row` | `Strict weak order` | `irreflexive, transitive, incomparability is transitive; equals the strict part of a total preorder` |
| 354 | `c4c8aa63` | `Row` | `Linear (total) order` | `total, antisymmetric, transitive; n! orders on an n-set` |
| 355 | `a035d4c4` | `Row` | `Well-order` | `total order where every nonempty subset has a least element; order types are ordinals (see ordinal arithmetic)` |
| | | | **Other relation classes** | |
| 356 | `5effae65` | `Row` | `Semiorder` | `strict partial order with no induced 2+2 or 3+1: Catalan many unlabelled on n points: 1, 2, 5, 14, 42, 132 (n = 1..6, checked)` |
| 357 | `03e78410` | `Row` | `Interval order` | `strict partial order with no induced 2+2; unlabelled counts are the Fishburn numbers 1, 2, 5, 15, 53, 217, 1014, 5335 (n = 1..8; checked to n = 6); realisable as intervals of a line (Fishburn)` |
| 358 | `fbda2c98` | `Row` | `Forest order` | `a poset in which every principal down-set is a chain (each element has at most one lower cover); a tree order adds a least element` |
| 359 | `5a69c101` | `Row` | `Ferrers relations` | `R is Ferrers iff aRb and cRd imply aRd or cRb (no induced 2+2); a strict partial order is an interval order iff it is a Ferrers relation` |
| 360 | `30b4339b` | `Row` | `Functions as relations` | `a total functional relation; composition of relations restricts to composition of functions` |
| 361 | `81a07867` | `Row` | `Partial functions` | `functional relations; the monoid of partial functions on n points has (n+1)**n elements` |
| 362 | `5e120c58` | `Row` | `Binary relation as bipartite graph` | `R subseteq A x B is a bipartite graph; as a digraph when A = B (see graph theory M04)` |
| 363 | `30dbcf45` | `Row` | `Hypergraph dual` | `the relation R**(-1) exchanges vertices and edges of the associated hypergraph` |
| 364 | `3fae0f01` | `Row` | `Relation as a Boolean matrix and as a formal context` | `the pair (objects, attributes, incidence) used in formal concept analysis` |
| 365 | `916f7b07` | `Row` | `Cofinal and directed sets` | `a directed set (preorder where any two elements have an upper bound) indexes nets; cofinal subsets` |
| 366 | `86f89542` | `Row` | `Well-founded relation and recursion` | `on a well-founded relation recursion defines a unique function; basis of structural induction and termination proofs` |
| 367 | `a1c65c65` | `Row` | `Weighted relations` | `relations valued in a semiring (fuzzy, probabilistic, tropical) with matrix product in place of composition` |


### Part P04 — ORDER THEORY AND POSETS  (leaves 368..488)


#### P04.C01 Posets Hasse Diagrams And Special Elements  (leaves 368..395, 28 leaves)

| ord | key | kind | expression | definition and facts |
|---:|:---|:---|:---|:---|
| | | | **Basic definitions** | |
| 368 | `4e60b824` | `Row` | `Partially ordered set (poset)` | `(P, <=) with <= reflexive, antisymmetric, transitive; strict order < is irreflexive and transitive` |
| 369 | `9f51b451` | `Row` | `Comparable and incomparable` | `x, y comparable iff x <= y or y <= x; x \|\| y otherwise` |
| 370 | `3fd624ec` | `Row` | `Covering relation` | `x covered by y (x -< y) iff x < y and no z with x < z < y; in a finite poset the reflexive-transitive closure of covers is <=` |
| 371 | `6287377c` | `Row` | `Hasse diagram` | `the graph of covering pairs drawn with larger elements higher; determines the poset for finite P; no directed triangles of the form x -< y -< z with x -< z` |
| 372 | `1ab2084e` | `Row` | `Dual poset` | `P**op reverses the order; every statement has a dual (swap <=, meet/join, min/max)` |
| 373 | `4c64ca44` | `Row` | `Product order` | `(a,b) <= (c,d) iff a <= c and b <= d; direct product of posets` |
| 374 | `fb11122f` | `Row` | `Lexicographic order` | `(a,b) < (c,d) iff a < c or (a = c and b < d); total if both factors are total` |
| 375 | `0dbc6191` | `Row` | `Disjoint union and ordinal sum` | `P + Q has no relations between the parts (parallel composition); P (+) Q puts every element of P below every element of Q (series composition)` |
| 376 | `7ae11fcd` | `Row` | `Subposet and induced order` | `restriction of <= to a subset` |
| 377 | `7bb29e9f` | `Row` | `Order-preserving (monotone) map` | `x <= y implies f(x) <= f(y); order-embedding: x <= y iff f(x) <= f(y) (injective); isomorphism: bijective embedding` |
| 378 | `6abdf105` | `Row` | `Antitone map` | `x <= y implies f(y) <= f(x)` |
| 379 | `dba13998` | `Row` | `Interval` | `[a,b] = {x : a <= x <= b}; locally finite poset: all intervals finite` |
| 380 | `19a90be8` | `Row` | `Down-set (order ideal) and up-set (filter)` | `down-set D: x in D, y <= x imply y in D; principal down-set below x = {y : y <= x}` |
| | | | **Special elements** | |
| 381 | `384a78fe` | `Row` | `Minimal and maximal` | `m minimal iff no x < m; M maximal iff no x > M; every finite nonempty poset has both` |
| 382 | `d3718f11` | `Row` | `Least (minimum) and greatest` | `least = unique element below all; implies minimal; a poset has at most one` |
| 383 | `f6a5b780` | `Row` | `Upper bound, lower bound` | `for S subseteq P: u upper bound iff s <= u for all s in S` |
| 384 | `a38165f2` | `Row` | `Supremum (join) and infimum (meet)` | `least upper bound and greatest lower bound when they exist; unique` |
| 385 | `791e237a` | `Row` | `Atom and coatom` | `atom covers the least element 0; coatom is covered by the greatest 1` |
| 386 | `8257470f` | `Row` | `Join-irreducible and meet-irreducible` | `join-irreducible j != 0 iff j = a join b implies j = a or j = b (in finite lattices: exactly one lower cover)` |
| 387 | `65a03824` | `Row` | `Rank and graded poset` | `rank function r with r(y) = r(x) + 1 whenever x -< y; Jordan-Dedekind chain condition: all maximal chains of an interval have equal length` |
| 388 | `991d3cf5` | `Row` | `Height and width` | `height = size of the longest chain; width = size of the largest antichain` |
| 389 | `b8544208` | `Row` | `Dimension (Dushnik-Miller)` | `least number of linear orders whose intersection is the order; dimension 1 iff chain; dimension <= 2 iff the incomparability graph is a comparability graph` |
| 390 | `d82fba00` | `Row` | `Dimension of Boolean lattices and standard examples` | `the Boolean lattice B_n has dimension n (Komm); the standard example S_n (a_i < b_j iff i != j, n >= 2) has dimension n` |
| 391 | `b3ca59e9` | `Row` | `Hiraguchi bound` | `dim P <= \|P\|/2 for every poset with \|P\| >= 4` |
| 392 | `31b277cf` | `Row` | `Szpilrajn extension theorem` | `every partial order extends to a linear order, and the intersection of all its linear extensions is the order itself; for infinite P it follows from the Boolean prime ideal theorem and is weaker than AC` |
| 393 | `979e021a` | `Row` | `Linear extensions` | `number of linear extensions e(P); chain: 1; antichain on n points: n!; B_3: 48 (checked; B_0..B_3: 1, 1, 2, 48)` |
| 394 | `64858f61` | `Row` | `Order polynomial` | `Omega(P,m) = number of order-preserving maps P -> chain of m elements; polynomial in m of degree \|P\|, leading coefficient e(P)/\|P\|! (Stanley)` |
| 395 | `8ca7f6cb` | `Row` | `Permutation posets` | `a poset has dimension at most 2 iff it is isomorphic to {(i, sigma(i))} under the product order for a permutation sigma` |


#### P04.C02 Chains Antichains And Extremal Poset Theorems  (leaves 396..415, 20 leaves)

| ord | key | kind | expression | statement and conditions |
|---:|:---|:---|:---|:---|
| | | | **Decomposition theorems** | |
| 396 | `65e0b608` | `Row` | `Dilworth's theorem` | `in a finite poset the maximum size of an antichain equals the minimum number of chains covering the poset; checked on all 405 unlabelled posets with up to 6 points` |
| 397 | `b0845896` | `Row` | `Mirsky's theorem` | `in a finite poset the maximum chain length equals the minimum number of antichains covering the poset (dual of Dilworth, elementary: level by height); checked` |
| 398 | `1fd55c12` | `Row` | `Dilworth via Konig` | `the minimum chain cover equals n minus the maximum matching of the bipartite graph of the strict order (transitively closed); polynomial algorithm` |
| 399 | `0f101a39` | `Row` | `Greene-Kleitman theorem` | `for each k the maximum size of a union of k antichains (k chains) equals the sum of the first k entries of a partition lambda (lambda'); gives a pair of conjugate partitions of \|P\|` |
| 400 | `465fc297` | `Row` | `Erdos-Szekeres theorem` | `any sequence of rs + 1 distinct reals has an increasing subsequence of length r + 1 or a decreasing one of length s + 1 (Dilworth/Mirsky on the order (i, a_i); checked exhaustively for all r, s with r*s + 1 <= 8)` |
| 401 | `eaa3b985` | `Row` | `Chain and antichain corollaries` | `a finite poset with no chain of size r + 1 is a union of r antichains (Mirsky); one with no antichain of size s + 1 is a union of s chains (Dilworth)` |
| 402 | `e6894d98` | `Row` | `Infinite Dilworth (de Bruijn-Erdos compactness)` | `if every finite subposet of P can be covered by k chains then so can P (uses the ultrafilter lemma)` |
| | | | **Sperner theory** | |
| 403 | `3f722838` | `Row` | `Sperner's theorem` | `the largest antichain in the Boolean lattice B_n (subsets of an n-set ordered by inclusion) has size C(n, floor(n/2)); checked n <= 4` |
| 404 | `05503046` | `Row` | `LYM inequality` | `for an antichain F in B_n: sum_(A in F) 1/C(n,\|A\|) <= 1 (checked on random families up to n = 7); implies Sperner` |
| 405 | `daa7cdc3` | `Row` | `Equality in Sperner` | `equality holds iff F is all floor(n/2)-subsets or (n odd) all ceil(n/2)-subsets` |
| 406 | `75cf9bc6` | `Row` | `Normalized matching property` | `B_n has the normalised matching property; any poset with the LYM property is Sperner` |
| 407 | `0a9e0b32` | `Row` | `Symmetric chain decomposition (de Bruijn-Tengbergen-Kruyswijk)` | `B_n partitions into C(n, floor(n/2)) chains, each symmetric about the middle rank; gives Sperner` |
| 408 | `eeeb2d5b` | `Row` | `Sperner property` | `a ranked poset whose largest antichain equals its largest rank level; B_n, divisor lattices and subspace lattices are Sperner; the partition lattices Pi_n are not Sperner for large n (Canfield)` |
| 409 | `75eb50fa` | `Row` | `Bollobas inequality (set-pair)` | `for pairs (A_i,B_i) with A_i cap B_i = empty set and A_i cap B_j != empty set for i != j: sum 1/C(a_i+b_i, a_i) <= 1` |
| 410 | `1a23ee80` | `Row` | `Erdos-Ko-Rado` | `a family of k-subsets of [n], n >= 2k, pairwise intersecting has at most C(n-1,k-1) members; extremal families are stars (n > 2k)` |
| 411 | `ebd862c7` | `Row` | `Kruskal-Katona` | `for m = C(a_k,k) + C(a_(k-1),k-1) + ... + C(a_t,t) (cascade, a_k > ... > a_t >= t >= 1) every family of m k-subsets has at least C(a_k,k-1) + ... + C(a_t,t-1) (k-1)-subsets in its shadow; colex initial segments are extremal` |
| 412 | `e7df9ad0` | `Row` | `Macaulay theorem` | `the Hilbert functions of standard graded algebras are exactly the sequences with h(d+1) <= h(d) raised to the d-th Macaulay power; combinatorial form: lex initial segments minimise the shadow of monomials` |
| 413 | `b91cbb18` | `Row` | `Unimodality and log-concavity` | `rank sizes C(n,k) of B_n are symmetric, unimodal and log-concave; the Stirling numbers S(n,k) and c(n,k) are log-concave in k` |
| 414 | `089750c9` | `Row` | `Width of a divisor lattice` | `the largest antichain in the divisors of n (a product of chains, ordered by division) has the size of the largest rank level (de Bruijn-Tengbergen-Kruyswijk)` |
| 415 | `173f2308` | `Row` | `Divisibility order on 1..N` | `the maximum antichain has ceil(N/2) elements (for example floor(N/2)+1..N), and the sets {m*2**i} with m odd are ceil(N/2) chains covering 1..N; checked N <= 40 by Dilworth matching` |


#### P04.C03 Counts Of Posets And Dedekind Numbers  (leaves 416..434, 19 leaves)

| ord | key | kind | expression | values and conditions |
|---:|:---|:---|:---|:---|
| | | | **Number of posets** | |
| 416 | `853c60ce` | `Row` | `Labelled posets` | `1, 1, 3, 19, 219, 4231, 130023, 6129859 (n = 0..7); n <= 4 checked` |
| 417 | `26f26384` | `Row` | `Unlabelled posets (up to isomorphism)` | `1, 1, 2, 5, 16, 63, 318, 2045, 16999, 183231, 2567284 (n = 0..10); n <= 6 checked by canonical extension` |
| 418 | `0ab259c8` | `Row` | `Asymptotics of posets` | `almost all posets are 3-layer posets (Kleitman-Rothschild): number of labelled posets on n points is 2**(n**2/4 + 3n/2 + o(n))` |
| 419 | `32346d8f` | `Row` | `Connected posets (unlabelled)` | `1, 1, 3, 10, 44, 238, 1650 (n = 1..7); n <= 6 checked` |
| 420 | `fe8e8332` | `Row` | `Unlabelled lattices` | `unlabelled lattices 1, 1, 1, 2, 5, 15, 53, 222, 1078, 5994, 37622 (n = 1..11); n <= 6 checked` |
| 421 | `924bb4c4` | `Row` | `Distributive lattices unlabelled` | `1, 1, 1, 2, 3, 5, 8, 15, 26, 47 (n = 1..10); n <= 6 checked: 1, 1, 1, 2, 3, 5` |
| 422 | `ebd35c82` | `Row` | `Modular lattices unlabelled` | `1, 1, 1, 2, 4, 8, 16, 34 (n = 1..8); n <= 6 checked, with the N5-free characterisation checked` |
| 423 | `f41e6a88` | `Row` | `Total orders and weak orders` | `n! labelled total orders; Fubini numbers weak orders` |
| 424 | `d21cbfc5` | `Row` | `Interval orders and semiorders unlabelled` | `Fishburn numbers 1, 2, 5, 15, 53, 217; Catalan 1, 2, 5, 14, 42, 132 (both checked n <= 6)` |
| | | | **Monotone Boolean functions and Dedekind numbers** | |
| 425 | `078ac293` | `Row` | `Dedekind numbers M(n)` | `2, 3, 6, 20, 168, 7581, 7828354, 2414682040998, 56130437228687557907788, 286386577668298411128469151667598498812366 for n = 0..9; n <= 6 checked by pair recursion` |
| 426 | `8ede53e8` | `Row` | `Meanings of M(n)` | `number of monotone Boolean functions of n variables = antichains in the Boolean lattice B_n = down-sets of B_n = elements of the free distributive lattice on n generators (with 0 and 1) = abstract simplicial complexes on n labelled vertices plus one` |
| 427 | `e84b98e3` | `Row` | `Recursion by pairs` | `a monotone function of n variables is a pair (f0, f1) of monotone functions of n-1 variables with f0 <= f1 pointwise (used for the machine check n <= 6)` |
| 428 | `2d2c5028` | `Row` | `Bounds` | `C(n, floor(n/2)) <= log2 M(n) <= C(n, floor(n/2)) (1 + O(log n / n)) (Kleitman); Korshunov: asymptotic M(n) ~ 2**C(n,n/2) exp(a(n))` |
| 429 | `b9a077ea` | `Row` | `Hansel's theorem` | `the number of monotone functions is at most 3**C(n, floor(n/2)); proof by symmetric chain decomposition` |
| 430 | `34b17fa9` | `Row` | `Free distributive lattice` | `FD(n) has M(n) - 2 elements without 0 and 1: 1, 4, 18, 166, 7579 for n = 1..5` |
| 431 | `ce3aa2f8` | `Row` | `Number of antichains of a poset` | `equals the number of down-sets (order ideals) of that poset; equals the number of elements of its Birkhoff lattice` |
| 432 | `fbab606a` | `Row` | `Counting down-sets` | `#down-sets of the n-chain = n + 1; of the n-antichain = 2**n; of the product of chains [a] x [b] = C(a+b,a)` |
| 433 | `6cdd4c72` | `Row` | `Dedekind problem` | `the exact value of M(n) for n >= 10 is unknown at the time of writing; M(9) was computed in 2023` |
| 434 | `5cd7a60d` | `Row` | `Linear extension counts` | `e(chain) = 1, e(antichain_n) = n!, e(B_3) = 48; counting linear extensions is #P-complete (Brightwell-Winkler)` |


#### P04.C04 Mobius Functions And Incidence Algebras  (leaves 435..460, 26 leaves)

| ord | key | kind | expression | content and conditions |
|---:|:---|:---|:---|:---|
| | | | **Incidence algebra** | |
| 435 | `5821364d` | `Row` | `Incidence algebra I(P)` | `functions f(x,y) on pairs x <= y of a locally finite poset with convolution (f*g)(x,y) = sum_(x<=z<=y) f(x,z) g(z,y); associative, identity delta` |
| 436 | `cdad68ff` | `Row` | `Zeta function` | `zeta(x,y) = 1 for x <= y; counts: zeta**2(x,y) = number of elements in the interval, zeta**k counts multichains of length k` |
| 437 | `989f3168` | `Row` | `Mobius function` | `mu = zeta**(-1): mu(x,x) = 1, mu(x,y) = - sum_(x<=z<y) mu(x,z) for x < y` |
| 438 | `06d41b2a` | `Row` | `Mobius inversion (down)` | `g(x) = sum_(y<=x) f(y) for all x iff f(x) = sum_(y<=x) mu(y,x) g(y) (finite or locally finite posets bounded below)` |
| 439 | `712f4275` | `Row` | `Mobius inversion (up)` | `g(x) = sum_(y>=x) f(y) iff f(x) = sum_(y>=x) mu(x,y) g(y)` |
| 440 | `cd9f97c4` | `Row` | `Hall's theorem` | `mu(x,y) = sum over chains x = x_0 < x_1 < ... < x_k = y of (-1)**k` |
| 441 | `f0d52095` | `Row` | `Philip Hall theorem on Euler characteristic` | `mu(x,y) = reduced Euler characteristic of the order complex of the open interval (x,y)` |
| 442 | `de3620c8` | `Row` | `Rota's cross-cut theorem` | `mu(0,1) of a lattice = sum over k of (-1)**k times the number of k-subsets of atoms (cross-cut) whose join is 1` |
| 443 | `000fda92` | `Row` | `Weisner theorem` | `for a lattice and a != 0, sum_(x : x join a = 1) mu(0,x) = 0` |
| 444 | `18ae06fc` | `Row` | `Product theorem` | `mu_(P x Q)((p,q),(p',q')) = mu_P(p,p') mu_Q(q,q')` |
| 445 | `f93f4595` | `Row` | `Mobius function of the dual poset` | `mu_(P**op)(x,y) = mu_P(y,x)` |
| | | | **Values of mu** | |
| 446 | `08ec1176` | `Row` | `Chain` | `mu(i,i) = 1, mu(i,i+1) = -1, mu(i,j) = 0 for j >= i + 2` |
| 447 | `f0e7fe5a` | `Row` | `Boolean lattice B_n` | `mu(S,T) = (-1)**(\|T\| - \|S\|) for S subseteq T; gives inclusion-exclusion; checked n <= 4` |
| 448 | `5998d9ed` | `Row` | `Divisor lattice` | `mu(a,b) = mu_number(b/a) the number-theoretic Mobius function (0 if b/a has a square factor, (-1)**k if b/a is a product of k distinct primes); checked for divisors up to 60` |
| 449 | `0b9bfc47` | `Row` | `Partition lattice Pi_n` | `mu(0-hat, 1-hat) = (-1)**(n-1) (n-1)!; checked n <= 5; interval [pi, sigma] is a product of partition lattices, mu is product of these values` |
| 450 | `e17e2d71` | `Row` | `Subspace lattice of GF(q)**n` | `mu(0, V) = (-1)**n q**(n(n-1)/2); sum_k [n choose k]_q (-1)**k q**(k(k-1)/2) = 0 (checked q = 2..5, n <= 5)` |
| 451 | `32523951` | `Row` | `Eulerian posets and face lattices` | `in an Eulerian poset mu(x,y) = (-1)**(r(y) - r(x)); face lattices of convex polytopes are Eulerian` |
| 452 | `baa13d0d` | `Row` | `Lattice of subgroups of cyclic group C_n` | `isomorphic to the divisor lattice of n: mu(1,d) = mu_number(d)` |
| 453 | `499dd1b1` | `Row` | `Geometric lattices` | `mu(0,1) of a geometric lattice of rank r has sign (-1)**r and the characteristic polynomial chi(t) = sum_x mu(0,x) t**(r - r(x)) has alternating coefficients (Rota); see matroids in discrete geometry M13` |
| 454 | `25b0068f` | `Row` | `Mobius function of N under division and of the usual order` | `divisibility poset of N: mu(a,b) = mu_number(b/a) for a divides b; N with the usual order is a chain so mu(i,i+1) = -1` |
| 455 | `91acbbb7` | `Row` | `Dirichlet convolution as incidence algebra` | `Dirichlet convolution is the convolution of the reduced incidence algebra of the divisor poset; the multiplicative functions form a subgroup` |
| 456 | `5d73b6f0` | `Row` | `Chromatic polynomial via Mobius` | `chi_G(q) = sum over flats of the bond lattice mu(0,F) q**(number of components); Whitney's theorem (see graph theory M04)` |
| 457 | `2b0834c5` | `Row` | `Mobius inversion for set functions` | `g(S) = sum_(T subseteq S) f(T) iff f(S) = sum_(T subseteq S) (-1)**(\|S\|-\|T\|) g(T) (checked for random f on B_4)` |
| 458 | `82bd5155` | `Row` | `Euler characteristic of an order complex` | `chi(Delta(P)) with Hall's theorem relating mu to topology; Cohen-Macaulay posets have homology concentrated in top degree` |
| 459 | `9c34a965` | `Row` | `Whitney numbers` | `first kind w_k = sum_(rank x = k) mu(0,x); second kind W_k = number of elements of rank k; for Pi_n: signed Stirling numbers of the first kind and Stirling numbers of the second kind` |
| 460 | `3b854dcc` | `Row` | `Characteristic polynomial of a ranked poset` | `chi_P(t) = sum_x mu(0,x) t**(r(P) - r(x))` |


#### P04.C05 Order Structures Completions And Domains  (leaves 461..488, 28 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Down-sets and representation** | |
| 461 | `8437812b` | `Row` | `Birkhoff's representation theorem` | `finite distributive lattices L correspond bijectively to finite posets P: L is isomorphic to the lattice of down-sets of the poset of join-irreducibles of L; P from L by taking J(L)` |
| 462 | `18ba9a82` | `Row` | `Counting by Birkhoff` | `distributive lattices with m elements correspond to posets P with exactly m down-sets; the unlabelled counts for m = 1..8 are 1, 1, 1, 2, 3, 5, 8, 15 (first six checked)` |
| 463 | `cb1c18cd` | `Row` | `Poset of down-sets` | `D(P) = (down-sets, subseteq) is a distributive lattice; antichains of P correspond to its elements` |
| 464 | `2b42e04a` | `Row` | `Stone duality (finite case)` | `finite Boolean algebras correspond to finite sets: B <-> atoms; B is isomorphic to P(atoms)` |
| 465 | `93c1fdd2` | `Row` | `Priestley duality` | `bounded distributive lattices correspond to Priestley spaces (compact totally order-disconnected spaces)` |
| 466 | `0054b60f` | `Row` | `Stone representation` | `every Boolean algebra is isomorphic to a field of subsets of its ultrafilter space (needs the Boolean prime ideal theorem)` |
| 467 | `6e86c3f5` | `Row` | `Alexandroff duality` | `posets correspond to Alexandrov topologies (up-sets open), a duality for finite or all posets and Alexandrov spaces` |
| | | | **Completions** | |
| 468 | `9f5ffac4` | `Row` | `Dedekind-MacNeille completion` | `smallest complete lattice containing P as a join-dense and meet-dense subposet; its elements are the subsets A with A equal to the set of lower bounds of its set of upper bounds (normal ideals)` |
| 469 | `e517d318` | `Row` | `Ideal completion` | `the poset of ideals (directed down-sets) of P, ordered by inclusion; the free directed-complete poset (dcpo) over P` |
| 470 | `fc6db1f6` | `Row` | `Down-set completion` | `free complete join-semilattice over P: the down-sets under inclusion` |
| 471 | `764b7e87` | `Row` | `Uniqueness of the MacNeille completion` | `any complete lattice in which P is both join-dense and meet-dense is isomorphic to the MacNeille completion of P over P` |
| 472 | `26079c3a` | `Row` | `Rational and real line` | `Q has MacNeille completion [-inf, +inf] of R (cut completion); N has completion N + {top}` |
| | | | **Domains and fixed-point structures** | |
| 473 | `7b75139f` | `Row` | `Directed-complete partial order (dcpo)` | `every directed subset has a supremum; a pointed dcpo (cpo) also has a least element` |
| 474 | `0df64028` | `Row` | `Scott-continuous` | `monotone and preserves directed suprema: f(sup D) = sup f(D)` |
| 475 | `88501cb1` | `Row` | `Scott topology` | `opens are up-sets inaccessible by directed suprema; continuous maps = Scott-continuous maps for dcpos` |
| 476 | `d74b8c94` | `Row` | `Way-below relation` | `x << y iff for every directed D with y <= sup D there is d in D with x <= d; compact elements: x << x` |
| 477 | `af7c3bbe` | `Row` | `Continuous and algebraic domains` | `continuous: every element is the directed sup of the elements way below it; algebraic: of compact elements below it` |
| 478 | `fe40af48` | `Row` | `Scott domain` | `bounded-complete algebraic cpo; basis of denotational semantics (Scott, Plotkin)` |
| 479 | `29ecd3e8` | `Row` | `Examples of domains` | `flat domain {bottom, true, false}; powerset P(N) under inclusion (algebraic, compacts are the finite sets); the interval domain of closed real intervals under reverse inclusion (continuous, not algebraic)` |
| 480 | `36fabed9` | `Row` | `Function space` | `the continuous functions [D -> E] between cpos form a cpo under pointwise order; Cartesian closed category of cpos (Scott)` |
| 481 | `887074fb` | `Row` | `Lattice of Scott-open sets` | `forms a complete Heyting algebra; sober spaces correspond to spatial locales (Stone duality for frames)` |
| 482 | `77177e63` | `Row` | `Frames and locales` | `a frame is a complete lattice with a meet (sup S) = sup of (a meet s) for s in S; frame morphisms preserve finite meets and arbitrary joins; locales are frames viewed as spaces` |
| 483 | `2014f907` | `Row` | `Well partial orders` | `wqo: every infinite sequence has x_i <= x_j with i < j; equivalent: no infinite descending chains and no infinite antichains` |
| 484 | `4ff4b67d` | `Row` | `Higman's lemma` | `words over a wqo alphabet under the subsequence (embedding) order form a wqo` |
| 485 | `0326b40a` | `Row` | `Kruskal's tree theorem` | `finite trees under homeomorphic embedding form a wqo; independent of Peano arithmetic and ATR_0 (Friedman)` |
| 486 | `866fe7b6` | `Row` | `Robertson-Seymour theorem` | `finite graphs under the minor relation form a wqo (graph minors, see graph theory M04)` |
| 487 | `e4d37dc2` | `Row` | `Dickson's lemma` | `N**k under the product order is a wqo; every antichain is finite` |
| 488 | `40068a19` | `Row` | `Increasing subsequences in a wqo` | `every infinite sequence in a wqo has an infinite non-decreasing subsequence (by Ramsey for pairs)` |


### Part P05 — LATTICES  (leaves 489..570)


#### P05.C01 Lattice Definitions And Laws  (leaves 489..508, 20 leaves)

| ord | key | kind | expression | definition and facts |
|---:|:---|:---|:---|:---|
| | | | **Order and algebraic definitions** | |
| 489 | `a9f9d9ce` | `Row` | `Lattice (order form)` | `poset in which every pair has a join (supremum) and meet (infimum)` |
| 490 | `c614b6b6` | `Row` | `Lattice (algebraic form)` | `(L, join, meet) with commutative, associative, idempotent operations and absorption a join (a meet b) = a = a meet (a join b); order recovered by a <= b iff a meet b = a iff a join b = b` |
| 491 | `bc867254` | `Row` | `Bounded lattice` | `has least element 0 and greatest element 1; every finite nonempty lattice is bounded` |
| 492 | `1c635473` | `Row` | `Semilattice` | `poset with all binary joins (join-semilattice) or all binary meets` |
| 493 | `2fb3fe3c` | `Row` | `Complete lattice` | `every subset has a join and a meet; every finite lattice and every complete join-semilattice with 0 is complete` |
| 494 | `09c818c3` | `Row` | `Conditionally complete lattice` | `every nonempty bounded subset has join and meet (R, Z)` |
| 495 | `21b1ed9d` | `Row` | `Sublattice and complete sublattice` | `closed under binary (arbitrary) joins and meets; a subposet that is a lattice need not be a sublattice (e.g. N5 inside B_3 changes joins)` |
| 496 | `f452dfe5` | `Row` | `Lattice homomorphism` | `preserves join and meet; bijective homomorphism = isomorphism; order isomorphisms of lattices are lattice isomorphisms` |
| 497 | `85a0df0b` | `Row` | `Order-preserving versus homomorphism` | `every lattice homomorphism is monotone, the converse fails` |
| 498 | `197576bf` | `Row` | `Ideals and filters` | `ideal: nonempty down-set closed under join; filter: nonempty up-set closed under meet; principal ideal (a] = {x : x <= a}` |
| 499 | `291f0845` | `Row` | `Prime ideal` | `proper ideal I with a meet b in I implies a in I or b in I; in distributive lattices prime ideals are complements of prime filters` |
| 500 | `e01754fb` | `Row` | `Product, dual, interval` | `L x M with componentwise operations; dual lattice swaps join and meet; every interval [a,b] is a sublattice` |
| | | | **Basic lattice laws** | |
| 501 | `3f47e9a7` | `Row` | `Isotone laws` | `a <= b implies a join c <= b join c and a meet c <= b meet c` |
| 502 | `fbfe5558` | `Row` | `Distributive inequalities` | `a meet (b join c) >= (a meet b) join (a meet c) and a join (b meet c) <= (a join b) meet (a join c) in every lattice` |
| 503 | `e6b3d2ae` | `Row` | `Modular inequality` | `a <= c implies a join (b meet c) <= (a join b) meet c` |
| 504 | `dfd416c1` | `Row` | `Self-duality of the axioms` | `the lattice axioms are invariant under swapping join and meet and reversing the order (principle of duality)` |
| 505 | `ed3b3f2a` | `Row` | `Semilattice completions` | `a meet-semilattice with a top in which every subset has a meet is a complete lattice (join of S = meet of the upper bounds of S); a finite meet-semilattice with a top is a lattice` |
| 506 | `73bad4bd` | `Row` | `Free lattices on three generators` | `the free lattice on 3 generators is infinite (Whitman); the free modular lattice on 3 generators has 28 elements (Dedekind); the free distributive lattice on 3 generators has 18 elements without 0 and 1` |
| 507 | `016390f8` | `Row` | `Free modular lattice on 4 generators` | `infinite (Birkhoff 1945)` |
| 508 | `5c2990ae` | `Row` | `Free lattice word problem` | `decidable (Whitman's condition (W): a meet b <= c join d implies a meet b <= c or <= d or a <= c join d or b <= c join d)` |


#### P05.C02 Modular Distributive Complemented And Boolean Lattices  (leaves 509..541, 33 leaves)

| ord | key | kind | expression | definition and characterisation |
|---:|:---|:---|:---|:---|
| | | | **Lattice varieties** | |
| 509 | `62ea2ef1` | `Row` | `Modular lattice` | `a <= c implies a join (b meet c) = (a join b) meet c; characterised by no sublattice isomorphic to the pentagon N5 (Dedekind); checked on all lattices up to 6 elements` |
| 510 | `1ce19e4b` | `Row` | `Distributive lattice` | `a meet (b join c) = (a meet b) join (a meet c) (equivalently dual law); characterised by no sublattice N5 or M3 (Birkhoff); checked up to 6 elements` |
| 511 | `c91cc9e3` | `Row` | `Pentagon N5 and diamond M3` | `the five-element non-modular lattice N5 (chain of 2 plus chain of 3 sharing 0 and 1) and the five-element modular non-distributive lattice M3 (three atoms)` |
| 512 | `e5cc528e` | `Row` | `Complemented lattice` | `bounded lattice where every a has a' with a meet a' = 0 and a join a' = 1; complements need not be unique` |
| 513 | `6a24efc4` | `Row` | `Uniquely complemented` | `every element has exactly one complement; a distributive complemented lattice is uniquely complemented; non-distributive uniquely complemented lattices exist (Dilworth)` |
| 514 | `d08d5e8e` | `Row` | `Orthocomplemented lattice` | `complement a' with a'' = a, antitone, a meet a' = 0: orthomodular lattices model quantum logic (closed subspaces of a Hilbert space)` |
| 515 | `ff3ac5b2` | `Row` | `Boolean lattice (algebra)` | `complemented distributive lattice with 0 and 1; finite Boolean lattices are exactly the power sets P(S), size 2**n; atoms n; rank function = cardinality` |
| 516 | `d0822693` | `Row` | `Relatively complemented` | `every interval [a,b] is complemented; modular relatively complemented lattices of finite length are complemented` |
| 517 | `eb1cfa58` | `Row` | `Geometric lattice` | `atomistic semimodular lattice of finite length; lattice of flats of a matroid (see discrete geometry M13)` |
| 518 | `840d3f13` | `Row` | `Semimodular lattice` | `upper semimodular: a covers a meet b implies a join b covers b; a finite lattice is upper semimodular iff it is graded with rank function satisfying r(a) + r(b) >= r(a join b) + r(a meet b)` |
| 519 | `b867cecd` | `Row` | `Modular rank identity` | `in a modular lattice of finite length r(a join b) + r(a meet b) = r(a) + r(b); isomorphism theorems: [a meet b, a] is isomorphic to [b, a join b]` |
| 520 | `9e1703ed` | `Row` | `Chain condition in modular lattices` | `all maximal chains between a and b in a modular lattice have the same length (Jordan-Dedekind condition) when one is finite` |
| 521 | `1bf59708` | `Row` | `Complemented modular lattice` | `a complemented modular lattice of finite length is a finite direct product of 2-element chains and subspace lattices of projective geometries (Birkhoff, Frink)` |
| 522 | `a28bd985` | `Row` | `Lattice of subspaces` | `submodules of a module form a modular lattice; subspaces of a vector space form a complemented modular lattice (not distributive for dimension >= 2)` |
| 523 | `a566030f` | `Row` | `Lattice of normal subgroups` | `forms a modular lattice (the subgroup lattice generally is not modular)` |
| 524 | `5b9e507a` | `Row` | `Lattice of ideals of a commutative ring` | `modular; distributive for Dedekind domains and for Prufer domains` |
| 525 | `08ec1176` | `Row` | `Chain` | `totally ordered set; a chain is a distributive lattice; of 2 elements the Boolean lattice B_1` |
| 526 | `8883fa16` | `Row` | `Divisor lattice D_n` | `divisors under division with gcd and lcm; distributive; Boolean iff n is squarefree; isomorphic to a product of chains with e_i + 1 elements for n = prod p_i**e_i` |
| 527 | `ed90448e` | `Row` | `Number of divisors` | `tau(n) = prod (e_i + 1) elements of D_n; rank of n = Omega(n)` |
| | | | **Counts and structural facts** | |
| 528 | `c772f6b3` | `Row` | `Characterisation of M3 and N5 as obstructions` | `a lattice is modular iff it omits N5; distributive iff it omits N5 and M3; both checked on all unlabelled lattices up to 6 points` |
| 529 | `fb2ed782` | `Row` | `Distributive lattice facts` | `in a distributive lattice complements are unique when they exist; a join-irreducible is join-prime; the lattice has the cancellation law a meet x = a meet y and a join x = a join y imply x = y` |
| 530 | `b9eb31a0` | `Row` | `Huntington axioms` | `Boolean algebras are axiomatised by commutativity, distributivity, identity elements and complement laws (Huntington 1904)` |
| 531 | `385ff217` | `Row` | `Boolean ring correspondence` | `Boolean algebras correspond to Boolean rings (idempotent rings, 1+1 = 0) via a + b = (a meet b') join (a' meet b), a * b = a meet b` |
| 532 | `ec914a98` | `Row` | `Number of Boolean functions` | `2**(2**n) functions of n variables form the free Boolean algebra on n generators with 2**(2**n) elements (see boolean algebra M06)` |
| 533 | `7eed314f` | `Row` | `Heyting algebra` | `bounded lattice with a relative pseudo-complement a -> b = greatest x with x meet a <= b; open sets of a topology form a complete Heyting algebra; models intuitionistic propositional logic` |
| 534 | `49bbe5b9` | `Row` | `Heyting versus Boolean` | `a Heyting algebra is Boolean iff a join (a -> 0) = 1 for all a (excluded middle)` |
| 535 | `852dab99` | `Row` | `Pseudo-complement and Stone algebras` | `a* = a -> 0; Stone algebra satisfies a* join a** = 1; the regular elements form a Boolean algebra` |
| 536 | `06e51623` | `Row` | `Co-Heyting (Brouwer) algebra` | `the dual of a Heyting algebra, with subtraction a - b = least x with a <= b join x; the closed sets of a topological space form a co-Heyting algebra` |
| 537 | `3c95bcd7` | `Row` | `Residuated lattice` | `lattice with a monoid product and left and right residuals; the algebraic semantics of substructural logics; MV-algebras and BL-algebras are special cases` |
| 538 | `edb28667` | `Row` | `MV-algebra` | `models Lukasiewicz logic; [0,1] with x (+) y = min(1, x + y), complement 1 - x is the standard example` |
| 539 | `675d251d` | `Row` | `Congruences of a lattice` | `Con L is a distributive algebraic lattice (Funayama-Nakayama); every finite distributive lattice is isomorphic to Con L for a finite lattice (Dilworth); not every distributive algebraic lattice is a lattice congruence lattice (Wehrung)` |
| 540 | `9b084a0c` | `Row` | `Simple lattices` | `a lattice with only the trivial congruences; M3 is simple, N5 is not (collapsing the 2-chain is a congruence)` |
| 541 | `946aad92` | `Row` | `Subdirectly irreducible distributive lattices` | `only the 2-element chain, so the variety of distributive lattices is generated by the 2-element chain` |


#### P05.C03 Partition And Subspace Lattices  (leaves 542..570, 29 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Partition lattice Pi_n** | |
| 542 | `9c2b883f` | `Row` | `Elements and order` | `partitions of [n] ordered by refinement (fine < coarse); Bell(n) elements: 1, 2, 5, 15, 52, 203 for n = 1..6` |
| 543 | `53a45290` | `Row` | `Rank and Whitney numbers` | `rank r(pi) = n - number of blocks; rank sizes S(n, n - k) (second kind); Whitney numbers of the first kind are signed Stirling numbers c(n, n-k)*(-1)**k` |
| 544 | `b791acf9` | `Row` | `Join and meet` | `meet = common refinement (blocks A cap B); join = finest common coarsening (connected components of the union of the two graphs)` |
| 545 | `eb1cfa58` | `Row` | `Geometric lattice` | `Pi_n is the lattice of flats of the graphic matroid of the complete graph K_n; semimodular, atomistic` |
| 546 | `989f3168` | `Row` | `Mobius function` | `mu(0,1) = (-1)**(n-1) (n-1)!; mu over intervals [pi, 1] is the product over the blocks` |
| 547 | `6c8020b9` | `Row` | `Characteristic polynomial of Pi_n` | `chi(t) = sum_x mu(0,x) t**(n-1-r(x)) = (t-1)*(t-2)*...*(t-n+1); the chromatic polynomial of the complete graph K_n is t*chi(t) = t*(t-1)*...*(t-n+1)` |
| 548 | `a3aeb0e5` | `Row` | `Non-modularity` | `Pi_n is not modular for n >= 4 (not distributive for n >= 3; Pi_3 = M3)` |
| 549 | `c3e93ecd` | `Row` | `Failure of the Sperner property` | `Pi_n is not Sperner for large n (Canfield 1978: the middle rank is not a maximum antichain), although its rank sizes are log-concave and hence unimodal` |
| 550 | `f7f95544` | `Row` | `Automorphisms` | `the automorphism group of Pi_n is the symmetric group S_n for n >= 3` |
| 551 | `cc64d510` | `Row` | `Embedding of lattices` | `every finite lattice embeds into some partition lattice (Whitman); every lattice embeds in Eq(X) for some X` |
| 552 | `706697f6` | `Row` | `Dowling lattices` | `generalise Pi_n for a finite group; Pi_n is the Dowling lattice of the trivial group (with n+1 points)` |
| 553 | `ec32400c` | `Row` | `Noncrossing partition lattice` | `NC_n, partitions without crossing blocks, ordered by refinement; a lattice with Catalan(n) elements: 1, 2, 5, 14, 42; Mobius mu(0,1) = (-1)**(n-1) Catalan(n-1); self-dual` |
| 554 | `c579eb85` | `Row` | `Ordered set partitions` | `the faces of the (n-1)-dimensional permutohedron correspond to ordered set partitions of [n]; their number is the Fubini number` |
| | | | **Subspace lattice L_n(q)** | |
| 555 | `b269d6ef` | `Row` | `Elements and rank` | `subspaces of GF(q)**n; rank = dimension; rank sizes Gaussian binomial [n choose k]_q; number of elements 2, 5, 16, 67 for q = 2, n = 1..4` |
| 556 | `da1b0a6f` | `Row` | `Modularity` | `complemented modular, hence relatively complemented, with Mobius function mu(0,V) = (-1)**k q**(k(k-1)/2) for dim V = k` |
| 557 | `074e690e` | `Row` | `Total number of subspaces` | `sum_k [n choose k]_q (Galois numbers): 1, 2, 5, 16, 67, 374 for q = 2; q-analogue of the Boolean lattice (q -> 1 gives B_n)` |
| 558 | `e195cb8d` | `Row` | `Gaussian binomial recurrence` | `[n choose k]_q = [n-1 choose k-1]_q + q**k [n-1 choose k]_q` |
| 559 | `a9e13e26` | `Row` | `Counting bases and flags` | `number of ordered bases = prod_(i=0..n-1) (q**n - q**i); number of complete flags = [n]_q!` |
| 560 | `eeeb2d5b` | `Row` | `Sperner property` | `L_n(q) is Sperner (rank-symmetric, unimodal, strongly Sperner)` |
| 561 | `ddd841d4` | `Row` | `Projective geometry` | `L_n(q) is the lattice of subspaces of PG(n-1,q); Desargues holds for n >= 4; coordinatisation (von Neumann)` |
| | | | **Other named lattices** | |
| 562 | `dd65aa13` | `Row` | `Young lattice` | `partitions ordered by diagram inclusion; distributive, graded by size; rank sizes p(n) partition numbers; differential poset (up and down operators satisfy DU - UD = I)` |
| 563 | `4afe06d3` | `Row` | `Fibonacci lattice` | `the Fibonacci differential poset, rank sizes Fibonacci numbers` |
| 564 | `00ddaae2` | `Row` | `Lattice of order ideals` | `J(P) distributive; L(m,n) = J([m] x [n]) with C(m+n, m) elements` |
| 565 | `4d8e480f` | `Row` | `Weak and strong Bruhat order` | `weak Bruhat order on S_n is a lattice (Guilbaud-Rosenstiehl); strong Bruhat order is a graded poset, not a lattice for n >= 3` |
| 566 | `5cd8b20d` | `Row` | `Tamari lattice` | `bracketings of n+1 factors under rotation: a lattice with Catalan(n) elements; Hasse diagram is the associahedron graph` |
| 567 | `264cb6bd` | `Row` | `Congruence lattice of Z` | `the congruences nZ ordered by inclusion form the dual of the divisibility lattice (mZ is contained in nZ iff n divides m)` |
| 568 | `685e6eee` | `Row` | `Lattice of subgroups of Z_n` | `isomorphic to the divisor lattice D_n` |
| 569 | `569a92f9` | `Row` | `Lattice of subsets of a topology (opens, closed sets)` | `open sets form a frame (complete Heyting); closed sets a coframe; regular open sets a complete Boolean algebra` |
| 570 | `d970147f` | `Row` | `Lattice of closed subspaces of a Hilbert space` | `complete orthomodular lattice, not distributive for dimension >= 2 (quantum logic)` |


### Part P06 — GALOIS CONNECTIONS CLOSURE OPERATORS AND FIXED POINTS  (leaves 571..656)


#### P06.C01 Galois Connections And Adjunctions  (leaves 571..595, 25 leaves)

| ord | key | kind | expression | content and conditions |
|---:|:---|:---|:---|:---|
| | | | **Galois connection definitions** | |
| 571 | `1074a66b` | `Row` | `Monotone Galois connection (adjunction)` | `monotone maps f: P -> Q, g: Q -> P with f(x) <= y iff x <= g(y) for all x in P, y in Q; f lower (left) adjoint, g upper (right) adjoint; written f -\| g` |
| 572 | `fbfc8728` | `Row` | `Antitone Galois connection` | `antitone maps F: P -> Q, G: Q -> P with y <= F(x) iff x <= G(y); equivalent to a monotone connection between P and the dual of Q` |
| 573 | `09f9a412` | `Row` | `Unit and counit form` | `f -\| g iff x <= g(f(x)) and f(g(y)) <= y for all x, y with f and g monotone` |
| 574 | `0c17895d` | `Row` | `Uniqueness` | `the adjoint is unique: g(y) = max {x : f(x) <= y}, f(x) = min {y : x <= g(y)}` |
| | | | **Properties** | |
| 575 | `8e964634` | `Row` | `Preservation of joins and meets` | `a lower adjoint preserves all existing joins (f(sup S) = sup f(S)) and f(0) = 0; an upper adjoint preserves all existing meets and g(1) = 1` |
| 576 | `c10268f4` | `Row` | `Adjoint functor theorem for posets` | `for complete lattices a monotone f has an upper adjoint iff f preserves all joins, and a lower adjoint iff f preserves all meets` |
| 577 | `e22054c6` | `Row` | `Idempotence` | `g f g = g and f g f = f; hence gf is a closure operator on P and fg is an interior (kernel) operator on Q` |
| 578 | `3d7cebfe` | `Row` | `Antitone case idempotence` | `G F is a closure operator on P and F G a closure operator on Q; F G F = F and G F G = G` |
| 579 | `8a93ad99` | `Row` | `Composition` | `adjunctions compose: if f -\| g and f' -\| g' then f' f -\| g g'` |
| 580 | `e874c5ec` | `Row` | `Closed elements` | `the fixed points of gf form a poset isomorphic to the fixed points of fg via f and g (closed elements dual-isomorphic in the antitone case)` |
| 581 | `02ed8780` | `Row` | `Residuation` | `f is residuated iff f has an upper adjoint (residual); residuated maps: join-preserving between complete lattices` |
| | | | **Examples** | |
| 582 | `6841c6a1` | `Row` | `Image and preimage` | `for h: X -> Y: image h[A] and preimage h**(-1)[B] satisfy h[A] subseteq B iff A subseteq h**(-1)[B]; and preimage -\| forall_h (forall_h(A) = {y : h**(-1)(y) subseteq A}); checked on random maps` |
| 583 | `68d39da7` | `Row` | `Polarity of a relation` | `R subseteq X x Y induces A -> A' = {y : for all x in A, xRy}, B -> B' = {x : for all y in B, xRy}; B subseteq A' iff A subseteq B' (antitone); checked on random relations` |
| 584 | `7df22155` | `Row` | `Floor and ceiling` | `for integer k and real x: k <= x iff k <= floor(x), and ceil(x) <= k iff x <= k (inclusion Z -> R is lower adjoint to floor, upper adjoint to ceiling); checked` |
| 585 | `be32cd59` | `Row` | `Division with remainder` | `for positive b: a*b <= c iff a <= floor(c/b) (multiplication by b is lower adjoint to floor division); checked` |
| 586 | `f4cd946a` | `Row` | `gcd and lcm` | `d divides gcd(a,b) iff d divides a and d divides b; lcm(a,b) divides d iff a and b divide d; checked (meet and join in the divisibility lattice as adjoints of the diagonal)` |
| 587 | `4a2e8184` | `Row` | `Currying` | `functions A x B -> C correspond bijectively to functions A -> C**B: product with B is left adjoint to exponentiation by B (cartesian closure of sets)` |
| 588 | `f3a765c0` | `Row` | `Join and meet as adjoints of the diagonal` | `join(x,y) <= z iff (x,y) <= (z,z) and (z,z) <= (x,y) iff z <= meet(x,y): join -\| diagonal -\| meet` |
| 589 | `ac289f18` | `Row` | `Heyting implication` | `x meet a <= b iff x <= (a -> b): meet with a is lower adjoint to a -> (-) in a Heyting algebra` |
| 590 | `9fdc86d5` | `Row` | `Interior as a right adjoint` | `the inclusion of the open sets O(X) into P(X) is a lower adjoint and the interior operator is its upper adjoint: U subseteq A iff U subseteq int(A)` |
| 591 | `cb6534f0` | `Row` | `Existence quantifiers` | `exists_h -\| h**(-1) -\| forall_h (Lawvere): quantifiers as adjoints of substitution` |
| 592 | `e1acfc61` | `Row` | `Abstraction and concretisation` | `abstract interpretation: alpha: C -> A and gamma: A -> C with alpha(c) <= a iff c <= gamma(a) (Cousot and Cousot)` |
| 593 | `d55576e8` | `Row` | `Galois connection from a closure operator` | `every closure operator c on P arises from the adjunction between P and its poset of closed elements (inclusion -\| closure)` |
| 594 | `ae44a845` | `Row` | `Galois theory of fields` | `subgroups of Gal(L/K) and intermediate fields form an antitone Galois connection, a bijection for a finite Galois extension L/K (fundamental theorem; see algebraic structures M10)` |
| 595 | `acbe9ac1` | `Row` | `Galois insertion` | `for f -\| g: f g = id iff f is surjective iff g is injective (an order embedding); then the closure gf on P has image isomorphic to Q (used in abstract interpretation to remove redundant abstract values)` |


#### P06.C02 Closure Operators And Moore Families  (leaves 596..615, 20 leaves)

| ord | key | kind | expression | content and conditions |
|---:|:---|:---|:---|:---|
| | | | **Closure operators** | |
| 596 | `b3ff2885` | `Row` | `Closure operator on a poset` | `c: P -> P extensive (x <= c(x)), monotone, idempotent (c(c(x)) = c(x)); closed elements = fixed points; closure system = set of fixed points` |
| 597 | `50a77a05` | `Row` | `Interior (kernel) operator` | `dual: contractive (k(x) <= x), monotone, idempotent` |
| 598 | `c6b46303` | `Row` | `Moore family` | `a family F of subsets of X with X in F and closed under arbitrary (nonempty) intersections; the closed sets of a closure operator` |
| 599 | `9e70fb44` | `Row` | `Closure operator and Moore family correspond` | `c -> {closed sets} and F -> c_F(A) = cap {B in F : A subseteq B} are mutually inverse bijections (checked on random Moore families on 4 points)` |
| 600 | `9b405984` | `Row` | `Counting` | `number of closure operators (Moore families) on an n-set: 1, 2, 7, 61, 2480, 1385552 for n = 0..5; n <= 4 checked by exhaustive enumeration; direct check n = 2: 7` |
| 601 | `9ee48430` | `Row` | `Closed elements form a complete lattice` | `in a complete lattice the closed elements form a complete lattice with meets inherited and join c(sup S); every complete lattice arises this way` |
| 602 | `5e43209b` | `Row` | `Algebraic (finitary) closure operator` | `c(A) = union of c(F) over finite subsets F of A; closed sets form an algebraic lattice (compact elements = closures of finite sets)` |
| 603 | `6540e0d9` | `Row` | `Lattice of closed sets and algebraic lattices` | `every algebraic lattice is isomorphic to the lattice of closed sets of an algebraic closure operator` |
| 604 | `1ba014d4` | `Row` | `Closure under a family of operations` | `the closure of A under finitary operations is a finitary closure operator: subgroup generation, subspace span, convex hull (not finitary in general), ideal generation` |
| 605 | `1b6129a5` | `Row` | `Closure operators in topology` | `Kuratowski axioms: c(empty set) = empty set, A subseteq c(A), c(c(A)) = c(A), c(A cup B) = c(A) cup c(B); Kuratowski 14-set theorem: closure and complement applied to one set give at most 14 distinct sets, and 14 is attained` |
| 606 | `47dcecb9` | `Row` | `Convex hull` | `the convex hull is a finitary closure operator on subsets of a real vector space (Caratheodory: the hull of A is the union of hulls of finite subsets); anti-exchange closure operators are convex geometries; see discrete geometry M13` |
| 607 | `673ad8e4` | `Row` | `Matroid closure` | `cl satisfies exchange: x in cl(A + y) setminus cl(A) implies y in cl(A + x); matroids are exactly the finitary closure operators with exchange` |
| 608 | `3c536533` | `Row` | `Transitive closure` | `closure operator on relations; reflexive and symmetric closures too (closed relations: transitive, reflexive, symmetric)` |
| 609 | `e61ffa16` | `Row` | `Kleene star as closure` | `L -> L* is extensive, monotone and idempotent on the lattice of languages, so a closure operator` |
| 610 | `3027d32b` | `Row` | `Consequence operators` | `a finitary Tarski consequence operator Cn on sets of sentences is an algebraic closure operator; closed sets are the theories` |
| 611 | `c6662343` | `Row` | `Hull operators on graphs` | `geodesic and monophonic convexity: closure of vertex sets; Helly number` |
| 612 | `169a2bf0` | `Row` | `Closure of a binary relation under rules (Datalog, Horn)` | `least fixed point of the immediate consequence operator: the closure of facts under rules` |
| 613 | `b699b2ea` | `Row` | `Algebraic closure systems` | `a Moore family is the closure system of a finitary closure operator iff it is closed under unions of directed subfamilies` |
| 614 | `f3e11537` | `Row` | `Dedekind-MacNeille via closure` | `the normal ideals are the closed sets of the Galois connection upper bounds / lower bounds` |
| 615 | `6df752a5` | `Row` | `Interior systems` | `a family closed under arbitrary unions and containing the empty set is the set of fixed points of an interior operator; the open sets of a topology are such a family that is also closed under finite intersections` |


#### P06.C03 Formal Concept Analysis  (leaves 616..629, 14 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Formal context definitions** | |
| 616 | `23aaca25` | `Row` | `Formal context` | `K = (G, M, I) with objects G, attributes M, incidence I subseteq G x M` |
| 617 | `29d3fc6d` | `Row` | `Derivation operators` | `A' = {m : for all g in A, gIm}, B' = {g : for all m in B, gIm} (the polarity above)` |
| 618 | `6384563a` | `Row` | `Formal concept` | `pair (A, B) with A' = B and B' = A; A the extent, B the intent` |
| 619 | `d518cd83` | `Row` | `Concept lattice` | `concepts ordered by (A1,B1) <= (A2,B2) iff A1 subseteq A2 (iff B2 subseteq B1); complete lattice B(K) with meet (A1 cap A2, (B1 cup B2)'') and join ((A1 cup A2)'', B1 cap B2)` |
| 620 | `860e9ace` | `Row` | `Basic theorem of FCA (Wille)` | `B(K) is a complete lattice, and every complete lattice L is isomorphic to B(L, L, <=); the join-dense/meet-dense subsets give a context` |
| 621 | `62cc5e3c` | `Row` | `Number of concepts` | `at most 2**min(\|G\|,\|M\|); the contranominal scale (gIm iff g != m) on n elements has exactly 2**n concepts (checked n <= 5)` |
| 622 | `29762bcd` | `Row` | `Standard context of a lattice` | `(J(L), M(L), <=) with J the join-irreducibles and M the meet-irreducibles: g I m iff g <= m; its concept lattice is isomorphic to L for finite L` |
| 623 | `312825c7` | `Row` | `Implication and attribute logic` | `A -> B holds iff B subseteq A''; Duquenne-Guigues basis: the minimal (stem) base of implications built from pseudo-intents` |
| 624 | `f610eaec` | `Row` | `Pseudo-intent` | `a set P != P'' such that Q'' subseteq P for each pseudo-intent Q properly contained in P` |
| 625 | `c0d3b17b` | `Row` | `Algorithms` | `NextClosure (Ganter) enumerates all closed sets in lectic order with polynomial delay O(\|G\| \|M\|**2) per closed set; no output-polynomial algorithm for pseudo-intents is known; counting concepts is #P-complete` |
| 626 | `220e68fb` | `Row` | `Relation to Dedekind-MacNeille` | `the concept lattice of (P, P, <=) is the Dedekind-MacNeille completion of the poset P` |
| 627 | `661b68c9` | `Row` | `Reduction and clarification` | `a context is clarified when no duplicate rows or columns; reduced when additionally no row or column is an intersection of others` |
| 628 | `efc0d2f8` | `Row` | `Attribute exploration` | `interactive procedure with an expert completing the implication base` |
| 629 | `a53ab3e6` | `Row` | `Triadic and fuzzy extensions` | `triadic concept analysis (Lehmann-Wille) uses a ternary relation; fuzzy concept lattices use residuated lattices as truth values` |


#### P06.C04 Fixed-Point Theorems  (leaves 630..656, 27 leaves)

| ord | key | kind | expression | statement and conditions |
|---:|:---|:---|:---|:---|
| | | | **Order-theoretic fixed points** | |
| 630 | `149adbf2` | `Row` | `Knaster-Tarski theorem` | `for a monotone f: L -> L on a complete lattice L the set Fix(f) is nonempty and is a complete lattice; lfp f = meet {x : f(x) <= x} (prefixed points) and gfp f = join {x : x <= f(x)} (postfixed points); checked on 200 random monotone maps on B_5` |
| 631 | `e110d26b` | `Row` | `Structure of the fixed-point lattice` | `Fix(f) is a complete lattice under the induced order, but its meets and joins need not agree with those of L (it is not a sublattice in general)` |
| 632 | `6a0cf90a` | `Row` | `Converse (Davis)` | `a lattice in which every monotone map has a fixed point is complete` |
| 633 | `e1461856` | `Row` | `Kleene fixed-point theorem` | `on a cpo (pointed dcpo) with Scott-continuous f: lfp f = sup_(n>=0) f**n(bottom); on a finite lattice the Kleene chain stabilises in at most height(L) steps` |
| 634 | `c8c096d9` | `Row` | `Kleene iteration cost` | `at most height(L) - 1 strict increases, so at most height(L) evaluations of f; in B_n at most n strict increases from the bottom (checked: the Kleene iterate equals the least fixed point on random monotone maps of B_5)` |
| 635 | `c11bb3db` | `Row` | `Knaster-Tarski for the powerset` | `if f: P(X) -> P(X) is monotone then A = union {B : B subseteq f(B)} is a fixed point (the proof of Schroeder-Bernstein uses f(B) = X setminus g(Y setminus h(B)))` |
| 636 | `a643bae5` | `Row` | `Bourbaki-Witt theorem` | `every inflationary self-map (x <= f(x)) of a nonempty chain-complete poset (every chain has a supremum) has a fixed point` |
| 637 | `c3688219` | `Row` | `Abian-Brown theorem` | `every monotone self-map of a chain-complete poset has a least fixed point, reached as f**alpha(bottom) at the first ordinal alpha where the transfinite iteration stabilises` |
| 638 | `790d29a2` | `Row` | `Pataraia theorem` | `every monotone self-map of a pointed dcpo has a least fixed point, with a constructive proof that needs neither transfinite recursion nor choice` |
| 639 | `623bdbe0` | `Row` | `Fixed points of antitone maps` | `an antitone map f on a complete lattice need not have a fixed point (complement on B_n has none, checked); f**2 is monotone and has fixed points` |
| 640 | `1b82c79d` | `Row` | `Number of fixed points of a monotone map` | `on B_n a monotone map has between 1 (for example a constant map) and 2**n (the identity) fixed points` |
| 641 | `aae1d8f8` | `Row` | `Least and greatest fixed points in logic` | `mu-calculus: mu X. phi(X) and nu X. phi(X) with phi positive in X; the Knaster-Tarski theorem gives their existence; CTL operators EG, AU as fixed points` |
| 642 | `ceead19e` | `Row` | `Park induction and coinduction` | `lfp f <= x if f(x) <= x (induction rule); x <= gfp f if x <= f(x) (coinduction rule)` |
| 643 | `b2b84ef3` | `Row` | `Fixed-point semantics` | `recursion in domain theory interpreted as lfp of a continuous functional; Datalog semantics as lfp of the immediate-consequence operator` |
| 644 | `59e9e4f9` | `Row` | `Kleene vs Knaster-Tarski` | `Kleene gives the constructive iteration for continuous maps, Knaster-Tarski the existence for all monotone maps on complete lattices; the iteration may need transfinite steps beyond omega for noncontinuous monotone maps` |
| 645 | `5127d31f` | `Row` | `Prefixed points` | `the prefixed points {x : f(x) <= x} are closed under arbitrary meets; the least of them is lfp f` |
| | | | **Metric and topological fixed points (statements)** | |
| 646 | `5a522f3e` | `Row` | `Banach contraction principle` | `a contraction on a complete metric space has a unique fixed point; Picard iteration converges geometrically with rate q (0 <= q < 1): d(x_n, x*) <= q**n/(1 - q) d(x_1, x_0)` |
| 647 | `f467922e` | `Row` | `Brouwer fixed-point theorem` | `every continuous self-map of a compact convex subset of R**n has a fixed point; in dimension 1 it is the intermediate value theorem; fails for non-convex or non-compact sets` |
| 648 | `89925075` | `Row` | `Sperner's lemma and Brouwer` | `Sperner's colouring lemma on a triangulated simplex (an odd number of fully-coloured cells) implies Brouwer; combinatorial proof (distinct from Sperner's antichain theorem)` |
| 649 | `1d78f81f` | `Row` | `Kakutani` | `upper hemicontinuous convex-valued correspondence on a compact convex set has a fixed point; yields Nash equilibria` |
| 650 | `ebf61d99` | `Row` | `Schauder and Lefschetz` | `Schauder: continuous self-map of a compact convex subset of a Banach space; Lefschetz: nonzero Lefschetz number implies a fixed point on compact triangulable spaces` |
| 651 | `a1bd0076` | `Row` | `Fixed points of permutations` | `a permutation of a finite set with an odd number of points and of order 2 has a fixed point; Burnside counts orbits as the average of fixed point counts (see combinatorics M03)` |
| 652 | `281ceb03` | `Row` | `Fixed points of a function on a finite set` | `a function f: [n] -> [n] has at least one cycle; the number of f with no fixed point is (n-1)**n` |
| 653 | `dafe74a9` | `Row` | `Pigeonhole principle and fixed points` | `a function from a finite set to itself that is injective is bijective and decomposes into cycles` |
| 654 | `98484138` | `Row` | `Cantor-Bernstein via fixed points` | `the bijection is built from the least fixed point of a monotone map on P(A)` |
| 655 | `8de9ebd6` | `Row` | `Recursion theorem (Kleene)` | `for every computable total f there is n with phi_n = phi_f(n); self-reference by fixed points` |
| 656 | `2afdc790` | `Row` | `Lawvere fixed-point theorem` | `in a cartesian closed category, if there is a point-surjective A -> B**A then every endomorphism of B has a fixed point; unifies Cantor, Russell, Tarski, Goedel diagonal arguments` |


### Part P07 — FUNCTIONS  (leaves 657..753)


#### P07.C01 Function Definitions And Basic Properties  (leaves 657..686, 30 leaves)

| ord | key | kind | expression | definition and facts |
|---:|:---|:---|:---|:---|
| | | | **Function definitions** | |
| 657 | `8c71050f` | `Row` | `Function f: A -> B` | `a relation f subseteq A x B with exactly one b for each a; A domain, B codomain, f(A) image (range)` |
| 658 | `3bd4b374` | `Row` | `Graph of f` | `{(a, f(a)) : a in A}; two functions are equal iff same domain, codomain (for surjectivity questions) and values` |
| 659 | `cde8422e` | `Row` | `Partial function` | `functional relation not necessarily defined on all of A; domain of definition dom f` |
| 660 | `425af7c1` | `Row` | `Total function` | `defined everywhere; the set of all total functions A -> B is B**A with \|B\|**\|A\| elements` |
| 661 | `655c50f7` | `Row` | `Restriction and extension` | `f\|_C for C subseteq A; g extends f iff f subseteq g` |
| 662 | `706aa61c` | `Row` | `Inclusion, identity, constant, projection` | `i: C -> A, id_A, c_b, pi_1, pi_2 on A x B` |
| 663 | `8a93ad99` | `Row` | `Composition` | `(g o f)(a) = g(f(a)); associative; id is the identity; not commutative` |
| 664 | `6841c6a1` | `Row` | `Image and preimage` | `f(S) = {f(a) : a in S}; f**(-1)(T) = {a : f(a) in T}; laws in the set-operations tables` |
| 665 | `a6b869eb` | `Row` | `Fibre` | `f**(-1)({b}); the fibres partition A (kernel partition)` |
| 666 | `e20851c4` | `Row` | `Characteristic function` | `chi_S: A -> {0,1}; P(A) is in bijection with {0,1}**A` |
| 667 | `ec0c939e` | `Row` | `Indexed family` | `a function I -> X written (x_i); a sequence is a function from N or an initial segment` |
| 668 | `4a2e8184` | `Row` | `Currying` | `(A x B) -> C and A -> (B -> C) correspond bijectively` |
| 669 | `4252627f` | `Row` | `Evaluation map` | `ev: B**A x A -> B, (f, a) -> f(a); universal property of exponentials` |
| 670 | `f4049534` | `Row` | `Graph versus function (extensional equality)` | `functions are equal iff they agree on every argument (funext); the set-theoretic function includes its codomain in categorical treatments` |
| 671 | `4dee16d3` | `Row` | `Orbit and iterates` | `f**n defined by composition; orbit of a: {f**n(a) : n >= 0}; fixed point f(a) = a; periodic point f**n(a) = a` |
| | | | **Injective, surjective, bijective** | |
| 672 | `b4d8ab84` | `Row` | `Injective (one-to-one)` | `f(a) = f(a') implies a = a'; equivalently a left inverse exists (A nonempty)` |
| 673 | `7ced96dc` | `Row` | `Surjective (onto)` | `f(A) = B; equivalently a right inverse exists (needs choice for infinite fibres)` |
| 674 | `f1fdc768` | `Row` | `Bijective` | `injective and surjective; f**(-1) is a function B -> A; sets in bijection are equinumerous` |
| 675 | `b3e6bd40` | `Row` | `Left inverse and retraction` | `g o f = id_A; exists iff f injective and (A nonempty or B empty)` |
| 676 | `ea8d4e53` | `Row` | `Right inverse and section` | `f o g = id_B; exists iff f surjective (axiom of choice for general families)` |
| 677 | `7412c31f` | `Row` | `Two-sided inverse` | `exists iff bijective, and is unique` |
| 678 | `c6ac060e` | `Row` | `Monomorphism and epimorphism in Set` | `monic = injective; epic = surjective (cancellation properties: f g = f h implies g = h, g f = h f implies g = h)` |
| 679 | `91a72844` | `Row` | `Composition rules` | `injective o injective is injective; surjective o surjective is surjective; g o f injective implies f injective; g o f surjective implies g surjective` |
| 680 | `b7f639d7` | `Row` | `Finite sets` | `for \|A\| = \|B\| finite: injective iff surjective iff bijective` |
| 681 | `270628be` | `Row` | `Cancellation` | `f o g = f o h with f injective gives g = h; g o f = h o f with f surjective gives g = h` |
| 682 | `ab9e7e39` | `Row` | `Inverse of a composition` | `(g o f)**(-1) = f**(-1) o g**(-1) for bijections` |
| 683 | `f69b587b` | `Row` | `Factorisation` | `every function factors f = i o b o p with p the quotient surjection A -> A/ker f, b a bijection onto f(A), i the inclusion (epi-mono factorisation)` |
| 684 | `285639b9` | `Row` | `Hilbert hotel` | `N -> N, n -> n+1 is injective not surjective; a set is Dedekind-infinite iff such an injection into itself exists` |
| 685 | `4eb4349f` | `Row` | `Monotone functions` | `f: P -> Q monotone, antitone, strictly monotone; monotone bijection of chains is an order isomorphism` |
| 686 | `99479014` | `Row` | `Eventually constant and almost injective` | `finitely supported functions; f has finite fibres: finite-to-one` |


#### P07.C02 Counting Functions Between Finite Sets  (leaves 687..708, 22 leaves)

| ord | key | kind | expression | formula and checked values (m = \|domain\|, n = \|codomain\|) |
|---:|:---|:---|:---|:---|
| | | | **Basic counts** | |
| 687 | `0ad4004d` | `Row` | `All functions` | `n**m; m = n: 1, 1, 4, 27, 256, 3125 for n = 0..5 (0**0 = 1)` |
| 688 | `d43fd28f` | `Row` | `Injective functions` | `n!/(n-m)! = falling factorial (n)_m = n(n-1)...(n-m+1), zero for m > n; checked for m, n <= 5` |
| 689 | `d64bbb78` | `Row` | `Surjective functions` | `n!*S(m,n) = sum_(j=0..n) (-1)**j C(n,j) (n-j)**m; checked m, n <= 5 and m <= 6 for the inclusion-exclusion form` |
| 690 | `bb94bbd4` | `Row` | `Bijections (m = n)` | `n! permutations` |
| 691 | `29aba660` | `Row` | `Functions with image of size k` | `C(n,k)*k!*S(m,k); checked m = n <= 5` |
| 692 | `414fac94` | `Row` | `Order-preserving maps between chains` | `weakly increasing maps from an m-chain to an n-chain: C(n+m-1, m); strictly increasing: C(n, m)` |
| 693 | `afbb4b2c` | `Row` | `Functions with no fixed point on [n]` | `(n-1)**n` |
| 694 | `408e7864` | `Row` | `Functions A -> B with prescribed fibres` | `multinomial: m!/(m_1! ... m_n!) functions with fibre sizes m_1, ..., m_n` |
| 695 | `a377c2c9` | `Row` | `Relations versus functions` | `functions are n**m of the 2**(m*n) relations; partial functions (n+1)**m; injective partial functions: sum_k C(m,k) (n)_k` |
| 696 | `5f87c2e4` | `Row` | `Idempotent maps on [n]` | `f o f = f: sum_k C(n,k) k**(n-k) = 1, 1, 3, 10, 41, 196, 1057 for n = 0..6 (checked by enumeration)` |
| 697 | `2481334c` | `Row` | `Involutions (permutations with p o p = id)` | `1, 1, 2, 4, 10, 26, 76, 232 for n = 0..7 (checked); recurrence I(n) = I(n-1) + (n-1) I(n-2)` |
| 698 | `058421c0` | `Row` | `Derangements` | `D(n) = n! sum_(k=0..n) (-1)**k/k!: 1, 0, 1, 2, 9, 44, 265, 1854, 14833 for n = 0..8 (checked); D(n) = round(n!/e) for n >= 1` |
| 699 | `3f31a4c7` | `Row` | `Cyclic permutations` | `(n-1)! permutations with exactly one cycle (checked n <= 7)` |
| 700 | `3354193d` | `Row` | `Functional graphs: connected functions` | `number of functions [n] -> [n] whose functional graph is connected: 1, 3, 17, 142, 1569, 21576 for n = 1..6 (checked by enumeration)` |
| 701 | `55bb6a51` | `Row` | `Number of endofunctions by number of cyclic points` | `endofunctions of [n] with k cyclic points: C(n,k)*k!*k*n**(n-k-1) (sum over k gives n**n)` |
| 702 | `e43c3885` | `Row` | `Acyclic (rooted forest) functions` | `functions with a unique fixed point and no other cycle correspond to rooted labelled trees: n**(n-1) (Cayley)` |
| 703 | `de7e0659` | `Row` | `Epimorphisms of finite sets and ordered set partitions` | `surjections [m] -> [n] correspond to ordered set partitions into n blocks; sum over n gives the Fubini number` |
| 704 | `78d27105` | `Row` | `Counting by Stirling` | `sum_k S(m,k) (n)_k = n**m (partition of the domain into fibres then injection of fibres) checked` |
| 705 | `cf07fe36` | `Row` | `Counting relations of the product order` | `number of monotone maps from B_k to the 2-chain is the Dedekind number M(k)` |
| 706 | `cd298c48` | `Row` | `Set of bijections as a group` | `Sym(n) of order n!; permutation matrices form its faithful representation of dimension n` |
| 707 | `17c04adf` | `Row` | `Number of functions modulo permutations of domain (multisets)` | `functions [m] -> [n] up to permuting the domain correspond to multisets: C(n+m-1, m)` |
| 708 | `f4f0ae41` | `Row` | `Injections up to reordering the domain` | `injective maps [m] -> [n] counted up to permuting the domain correspond to m-subsets of the codomain: C(n,m)` |


#### P07.C03 Permutations As Functions And Transformation Monoids  (leaves 709..734, 26 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Permutations** | |
| 709 | `e9ee2a63` | `Row` | `Symmetric group` | `Sym(X) = bijections X -> X under composition; order n! for \|X\| = n` |
| 710 | `e564604c` | `Row` | `Cycle decomposition` | `every permutation is a product of disjoint cycles, unique up to order; cycle type is a partition of n; two permutations are conjugate iff same cycle type` |
| 711 | `1d8d44b7` | `Row` | `Order of a permutation` | `lcm of cycle lengths; Landau function g(n) = maximum order: g(1..8) = 1, 2, 3, 4, 6, 6, 12, 15 (checked)` |
| 712 | `05120b0a` | `Row` | `Number of permutations with cycle type` | `n!/prod_k (k**(c_k) c_k!) where c_k cycles of length k` |
| 713 | `8d1d0578` | `Row` | `Stirling numbers of first kind` | `c(n,k) = number of permutations of n with k cycles; c(n,k) = (n-1) c(n-1,k) + c(n-1,k-1); sum_k c(n,k) = n! (checked for n <= 9)` |
| 714 | `a0ff0568` | `Row` | `Sign (parity)` | `sign(p) = (-1)**(n - number of cycles); sign(pq) = sign(p) sign(q) (checked all pairs in Sym(4)); alternating group A_n of index 2` |
| 715 | `16a9a0bf` | `Row` | `Transpositions` | `every permutation is a product of transpositions; minimal number = n - number of cycles` |
| 716 | `8f0785f9` | `Row` | `Fixed points and Burnside` | `the number of orbits of a group G on X equals the average of the fixed-point counts \|G\|**(-1) sum_g \|Fix(g)\|` |
| 717 | `0e69789e` | `Row` | `Derangement probability` | `D(n)/n! -> 1/e as n -> infinity, with error less than 1/(n+1)!` |
| 718 | `945d9343` | `Row` | `Inversions` | `inversion number of p counts pairs i < j with p(i) > p(j); equals the length in the Coxeter generators (adjacent transpositions); generating function prod_(k=1..n) (1 + q + ... + q**(k-1))` |
| 719 | `abb895e9` | `Row` | `Longest increasing subsequence` | `any permutation of rs + 1 elements has an increasing subsequence of length r + 1 or a decreasing one of length s + 1 (Erdos-Szekeres, checked); RSK correspondence gives the shape` |
| 720 | `a8e60338` | `Row` | `Cayley's theorem` | `every group G embeds in Sym(G) by left translations` |
| 721 | `36eb6760` | `Row` | `Permutation as a bijection of positions` | `the composition convention (p o q)(i) = p(q(i)) is used throughout; matrix of p has entry 1 at (p(i), i)` |
| | | | **Transformation monoids** | |
| 722 | `1d15b534` | `Row` | `Full transformation monoid T_n` | `all n**n functions [n] -> [n] under composition; contains Sym(n) as its group of units` |
| 723 | `791dd45f` | `Row` | `Generators of T_n` | `T_n is generated by Sym(n) together with any one map of rank n-1; three generators suffice (two for Sym(n) plus one rank n-1 idempotent)` |
| 724 | `2cc97d47` | `Row` | `Rank` | `rank f = \|f([n])\|; rank(g o f) <= min(rank g, rank f)` |
| 725 | `a4991ffe` | `Row` | `Regular elements` | `T_n is a regular semigroup: for each f there is g with f g f = f` |
| 726 | `d9fd6581` | `Row` | `Green's relations in T_n` | `the D-classes (equal to the J-classes) are the sets of maps of equal rank; the R- and L-classes correspond to equal kernel and equal image (which is which depends on the composition convention)` |
| 727 | `3c91177d` | `Row` | `Number of idempotents in T_n` | `sum_(k=1..n) C(n,k) k**(n-k): 1, 3, 10, 41, 196, 1057 for n = 1..6 (checked)` |
| 728 | `ecf889c5` | `Row` | `Nilpotent elements` | `f with f**k = constant map: rooted forests structure of the functional graph` |
| 729 | `47091788` | `Row` | `Partial transformation monoid PT_n` | `(n+1)**n elements; symmetric inverse monoid I_n: partial injective maps, sum_k C(n,k)**2 k! elements` |
| 730 | `f233841a` | `Row` | `Order-preserving maps O_n` | `the monoid of monotone self-maps of the chain [n] has C(2n-1, n-1) elements` |
| 731 | `26dcab1d` | `Row` | `Catalan monoid C_n` | `order-preserving and extensive maps of [n] (f(i) >= i): Catalan(n) elements` |
| 732 | `066575c1` | `Row` | `Rees quotients and ideals` | `the ideals I_k = {f : rank f <= k} form a chain of ideals of T_n; the quotient I_k/I_(k-1) is a 0-simple semigroup` |
| 733 | `af7d4bcd` | `Row` | `Brauer and Temperley-Lieb` | `diagram monoids that generalise permutations (see algebraic structures M10)` |
| 734 | `e7b7d370` | `Row` | `Monoid of binary relations` | `B_n of all 2**(n**2) relations under composition contains T_n and PT_n` |


#### P07.C04 Floor Ceiling And Related Functions  (leaves 735..753, 19 leaves)

| ord | key | kind | expression | formula and conditions |
|---:|:---|:---|:---|:---|
| | | | **Floor and ceiling on the reals** | |
| 735 | `0d4aaec0` | `Row` | `Definition` | `floor(x) = max {k in Z : k <= x}, ceil(x) = min {k in Z : k >= x}; frac(x) = x - floor(x) in [0,1)` |
| 736 | `d269fe98` | `Row` | `Adjunction (Galois)` | `k <= x iff k <= floor(x); x <= k iff ceil(x) <= k (checked on rationals)` |
| 737 | `f8dfa12a` | `Row` | `Basic inequalities` | `x - 1 < floor(x) <= x <= ceil(x) < x + 1; ceil(x) = -floor(-x); floor(x + k) = floor(x) + k for integer k` |
| 738 | `5c176e46` | `Row` | `Floor of a quotient` | `floor(floor(x)/n) = floor(x/n) for positive integer n; floor((n + m - 1)/m) = ceil(n/m) for positive integers n, m` |
| 739 | `753f817f` | `Row` | `Nested floor division` | `floor(floor(x/a)/b) = floor(x/(a*b)) for real x and positive integers a, b` |
| 740 | `9bf00e7f` | `Row` | `Hermite identity` | `sum_(k=0..n-1) floor(x + k/n) = floor(n*x) for positive integer n` |
| 741 | `8aad687d` | `Row` | `Legendre formula` | `the exponent of the prime p in n! is sum_(k>=1) floor(n/p**k) = (n - s_p(n))/(p - 1), s_p digit sum` |
| 742 | `fdb51cc9` | `Row` | `Floor sums` | `for coprime positive integers a, b: sum_(k=1..b-1) floor(k*a/b) = (a-1)(b-1)/2` |
| 743 | `e00ad9e4` | `Row` | `Beatty sequences` | `floor(n*alpha) and floor(n*beta) partition the positive integers iff alpha, beta > 1 irrational with 1/alpha + 1/beta = 1 (Rayleigh-Beatty theorem)` |
| 744 | `f55ac071` | `Row` | `Counting multiples` | `the number of multiples of d in 1..n is floor(n/d); number of integers in [a, b] divisible by d: floor(b/d) - floor((a-1)/d)` |
| 745 | `b51f4a56` | `Row` | `Rounding functions` | `round-half-up round(x) = floor(x + 1/2); round-half-even (banker's rounding) differs only on ties x = k + 1/2` |
| 746 | `c9da467d` | `Row` | `Modular function` | `a mod n = a - n*floor(a/n) in [0, n-1] for n > 0; the remainder of division (Euclidean)` |
| 747 | `fc849333` | `Row` | `Absolute value, sign, max and min` | `max(a,b) = (a + b + \|a - b\|)/2; min(a,b) = (a + b - \|a - b\|)/2` |
| 748 | `bbb3979a` | `Row` | `Number of integer points` | `the number of integers in the real interval [x, y] is floor(y) - ceil(x) + 1 when nonnegative` |
| 749 | `fb38384d` | `Row` | `Floor function discontinuity` | `floor is right-continuous, piecewise constant with jumps at integers; ceil is left-continuous` |
| 750 | `a231ffb3` | `Row` | `Characteristic functions of integer sets` | `the indicator of the integers can be written 1 - (ceil(x) - floor(x))` |
| 751 | `344baf98` | `Row` | `Euclidean division` | `for integers a and b > 0 there are unique q = floor(a/b) and r in [0, b-1] with a = b*q + r` |
| 752 | `77a6f05f` | `Row` | `Digit extraction` | `the k-th digit of n in base b is floor(n/b**k) mod b; number of digits floor(log_b(n)) + 1 for n >= 1` |
| 753 | `3a4226dd` | `Row` | `Divisor-sum swaps` | `sum_(k=1..n) floor(n/k) = sum_(m=1..n) d(m) (number of lattice points under the hyperbola)` |


### Part P08 — ZORN CHOICE FILTERS AND ULTRAFILTERS  (leaves 754..819)


#### P08.C01 Axiom Of Choice And Equivalents  (leaves 754..784, 31 leaves)

| ord | key | kind | expression | content and conditions |
|---:|:---|:---|:---|:---|
| | | | **Equivalents of AC over ZF** | |
| 754 | `e0ddad72` | `Row` | `Axiom of choice (AC)` | `every set of nonempty sets has a choice function f with f(A) in A for every A` |
| 755 | `1030846c` | `Row` | `Zorn's lemma` | `a nonempty poset in which every chain has an upper bound has a maximal element` |
| 756 | `ac863781` | `Row` | `Well-ordering theorem (Zermelo)` | `every set can be well-ordered` |
| 757 | `5d07818c` | `Row` | `Hausdorff maximal principle` | `every chain in a poset is contained in a maximal chain` |
| 758 | `6939d51c` | `Row` | `Teichmuller-Tukey lemma` | `every family of finite character has a maximal element under inclusion` |
| 759 | `4f662ccf` | `Row` | `Tarski's cardinal comparability` | `for all sets A, B: \|A\| <= \|B\| or \|B\| <= \|A\|` |
| 760 | `bd379e70` | `Row` | `Tarski's theorem on A x A` | `\|A x A\| = \|A\| for every infinite set A` |
| 761 | `260f1579` | `Row` | `Tychonoff's theorem` | `any product of compact spaces is compact` |
| 762 | `47f3fa62` | `Row` | `Every vector space has a basis` | `equivalent to AC over ZF (Blass 1984); the invariance of the cardinality of bases is a separate theorem that also needs choice for infinite dimension` |
| 763 | `e16f58d7` | `Row` | `Every surjection has a right inverse` | `choice for every family of nonempty fibres` |
| 764 | `0d152310` | `Row` | `Cartesian product of nonempty sets is nonempty` | `the product prod_(i in I) A_i of nonempty sets is nonempty` |
| 765 | `1162eaa6` | `Row` | `Every commutative ring with 1 has a maximal ideal` | `equivalent to AC over ZF (Hodges 1979)` |
| 766 | `ac2e21ac` | `Row` | `Every connected graph has a spanning tree` | `equivalent to AC` |
| 767 | `3674a81c` | `Row` | `Every equivalence relation has a transversal` | `a set meeting each class exactly once; equivalent to AC` |
| 768 | `e4c57a6e` | `Row` | `Banach-Alaoglu theorem` | `provable from the Boolean prime ideal theorem (ultrafilter lemma); not provable in ZF` |
| 769 | `323c272d` | `Row` | `Baire category theorem for complete metric spaces` | `equivalent to dependent choice (Blair 1977)` |
| | | | **Weaker choice principles** | |
| 770 | `ee497ed6` | `Row` | `Countable choice (CC)` | `choice for countable families; not provable in ZF; enough for the countable union of countable sets being countable and for sequential continuity` |
| 771 | `38e774df` | `Row` | `Dependent choice (DC)` | `stated above; DC implies CC and is strictly weaker than AC; equivalent to the Baire category theorem for complete metric spaces` |
| 772 | `2800ca0f` | `Row` | `Boolean prime ideal theorem (BPI)` | `every Boolean algebra has a prime ideal; equivalent to the ultrafilter lemma, to the compactness theorem for propositional (and first-order) logic, and to the Stone representation theorem; strictly weaker than AC` |
| 773 | `e367a311` | `Row` | `Ultrafilter lemma` | `every filter on a set extends to an ultrafilter; equivalent to BPI over ZF` |
| 774 | `cc474c5c` | `Row` | `Hahn-Banach theorem` | `follows from BPI (ultrafilter lemma); strictly weaker than AC but not provable in ZF` |
| 775 | `711b6c62` | `Row` | `Banach-Tarski paradox` | `follows from the Hahn-Banach theorem (Pawlikowski) and hence from BPI; not provable in ZF` |
| 776 | `8e9b7c05` | `Row` | `Axiom of multiple choice` | `every family of nonempty sets has a family of finite nonempty subsets choosing from each; equivalent to AC over ZF` |
| 777 | `66802d36` | `Row` | `Rado selection lemma and compactness` | `consequences of BPI` |
| 778 | `be056027` | `Row` | `Existence of a nonprincipal ultrafilter on N` | `not provable in ZF; implies a non-measurable set of reals` |
| 779 | `57e26edb` | `Row` | `Existence of a non-Lebesgue-measurable set` | `not provable in ZF + DC: Solovay built a model of ZF + DC where every set of reals is Lebesgue measurable, from an inaccessible cardinal` |
| 780 | `a0d45eb5` | `Row` | `Finite choice` | `choice for a finite family of nonempty sets is provable in ZF (induction on the size); for a countable family of 2-element sets it is not provable in ZF` |
| 781 | `6dffeea0` | `Row` | `Choice with a well-ordered union` | `if the union of the family is well-ordered a choice function is definable (take least elements), so no choice is needed` |
| 782 | `e0d0c677` | `Row` | `Consistency results` | `AC is consistent with ZF (Goedel, L) and independent (Cohen); Fraenkel-Mostowski permutation models show independence of AC in ZFA` |
| 783 | `6ee9d7a0` | `Row` | `Russell's socks` | `infinitely many pairs of socks need choice, pairs of shoes do not; there are countable families of pairs without choice function (Russell)` |
| 784 | `2740c061` | `Row` | `Diaconescu theorem` | `in constructive set theory AC implies the law of excluded middle` |


#### P08.C02 Filters Ideals And Ultrafilters  (leaves 785..819, 35 leaves)

| ord | key | kind | expression | content and conditions |
|---:|:---|:---|:---|:---|
| | | | **Filter definitions** | |
| 785 | `13d92d25` | `Row` | `Filter on a set X` | `nonempty F subseteq P(X) with: A in F and A subseteq B imply B in F; A, B in F imply A cap B in F; proper if empty set not in F` |
| 786 | `6e8b65bc` | `Row` | `Ideal (dual notion)` | `nonempty down-closed family closed under finite unions; complements of a filter form an ideal` |
| 787 | `b00686bb` | `Row` | `Principal filter` | `F_A = {B : A subseteq B} for a nonempty A; principal at a point if A = {x}` |
| 788 | `68d41ea6` | `Row` | `Cofinite (Frechet) filter` | `{A subseteq X : X setminus A finite}; nonprincipal for X infinite` |
| 789 | `e75c2502` | `Row` | `Filter base and generated filter` | `a family closed under finite intersections that avoids the empty set generates the filter of its supersets` |
| 790 | `b8c96147` | `Row` | `Ultrafilter` | `a proper filter U such that for every A, either A in U or X setminus A in U; equivalently a maximal proper filter` |
| 791 | `4bb1eb67` | `Row` | `Prime filter property` | `U ultrafilter iff for all A, B: A cup B in U implies A in U or B in U (and U proper)` |
| 792 | `3d2b8a0c` | `Row` | `Ultrafilter as a finitely additive 0-1 measure` | `mu(A) = 1 iff A in U gives a finitely additive measure on P(X)` |
| 793 | `bce83482` | `Row` | `Ultrafilter as a Boolean homomorphism` | `U corresponds to a homomorphism P(X) -> {0,1}` |
| 794 | `5b7a3324` | `Row` | `Ultrafilter convergence` | `x_n -> L along U if for each neighbourhood V of L, {n : x_n in V} in U; every sequence in a compact space has a U-limit` |
| | | | **Theorems** | |
| 795 | `d7f110f0` | `Row` | `Extension of proper filters` | `every proper filter is contained in an ultrafilter and equals the intersection of the ultrafilters containing it; ZF + BPI proves it, ZF alone does not` |
| 796 | `707fdb1d` | `Row` | `Principal ultrafilters on a finite set` | `on a finite X every ultrafilter is principal at a point; there are exactly \|X\| ultrafilters (checked n <= 4)` |
| 797 | `a68b0c75` | `Row` | `Number of filters on a finite set` | `the proper filters on an n-set are principal filters F_A for nonempty A: 2**n - 1; including the improper filter 2**n (checked n <= 4)` |
| 798 | `9d1a7dfb` | `Row` | `Nonprincipal ultrafilters` | `exist on every infinite set under the ultrafilter lemma and contain the Frechet filter; cannot be explicitly defined (no ZF proof of existence)` |
| 799 | `b1164d46` | `Row` | `Number of ultrafilters on an infinite set` | `2**(2**\|X\|) ultrafilters on X (Pospisil, Hausdorff); beta N has cardinality 2**c` |
| 800 | `3efb378d` | `Row` | `Stone-Cech compactification` | `beta X = set of ultrafilters on X with basis of clopens {U : A in U}; the Stone space of the Boolean algebra P(X)` |
| 801 | `7f2376f4` | `Row` | `Stone space` | `ultrafilters of a Boolean algebra B with clopen basis; compact Hausdorff totally disconnected; B is isomorphic to the algebra of clopen sets` |
| 802 | `b58085b1` | `Row` | `Countably complete ultrafilter` | `closed under countable intersections; the least cardinality of a set carrying a nonprincipal countably complete ultrafilter is a measurable cardinal (Ulam)` |
| 803 | `3e394ffb` | `Row` | `Rudin-Keisler order` | `U <=_RK V iff there is f with f(V) = U (the image ultrafilter); preorder on ultrafilters` |
| 804 | `52583c6b` | `Row` | `Ramsey ultrafilter (selective)` | `for every partition of [N]**2 into two classes there is a homogeneous set in U; exists under CH or MA, consistently none exist (Kunen)` |
| 805 | `0a70abb8` | `Row` | `P-point` | `a nonprincipal ultrafilter on N in which every countable subfamily has a pseudo-intersection in U; exist under CH or MA, consistently none exist (Shelah)` |
| 806 | `5f519e7a` | `Row` | `Ultrafilter and Ramsey theory` | `Hindman's theorem: for any finite colouring of N some colour class contains all finite sums of an infinite set (via idempotent ultrafilters in beta N)` |
| 807 | `a94fbd72` | `Row` | `Idempotent ultrafilter` | `U + U = U in the semigroup (beta N, +); exist by Ellis-Numakura lemma; proof of Hindman` |
| 808 | `738d4202` | `Row` | `Arrow theorem and ultrafilters` | `on an infinite set of voters nonprincipal ultrafilters give dictator-free social welfare functions (Kirman-Sondermann)` |
| 809 | `ee31228a` | `Row` | `Filter convergence in topology` | `a filter converges to x if it contains the neighbourhood filter of x; a space is compact iff every ultrafilter converges` |
| 810 | `d96d38ae` | `Row` | `Compactness theorem from ultrafilters` | `for propositional logic via the ultrafilter lemma: a set of formulas is satisfiable iff finitely satisfiable (see logic M01)` |
| 811 | `a88b0708` | `Row` | `Boolean algebra counting` | `the number of ultrafilters on a Boolean algebra B equals the number of homomorphisms B -> 2` |
| 812 | `0c8cd5df` | `Row` | `Filter lattice` | `the filters of a lattice form a complete lattice under inclusion; the filters of P(X) form an algebraic lattice` |
| 813 | `e4ad45dc` | `Row` | `Ultraproduct` | `for structures M_i (i in I) and an ultrafilter U on I the ultraproduct prod M_i / U has elements = functions modulo agreement on a set in U` |
| 814 | `45045e29` | `Row` | `Los's theorem` | `a first-order sentence holds in the ultraproduct iff the set of indices where it holds is in U` |
| 815 | `3f7f2efb` | `Row` | `Ultrapowers and hyperreals` | `the ultrapower R**N / U for a nonprincipal ultrafilter U on N is a real closed field containing R and infinitesimals (nonstandard analysis)` |
| 816 | `d562882c` | `Row` | `Ultraproduct of finite structures` | `an ultraproduct of finite structures of unbounded size is infinite; finite sets: if U is principal the ultraproduct is the component structure` |
| 817 | `c6e8e138` | `Row` | `Principal ultraproduct` | `for U principal at i the ultraproduct is isomorphic to M_i` |
| 818 | `250c092c` | `Row` | `Cardinality of an ultraproduct` | `the ultrapower of N by a nonprincipal ultrafilter on N has cardinality c` |
| 819 | `49a5852c` | `Row` | `Saturation of ultrapowers` | `ultraproducts over countably incomplete ultrafilters are aleph_1-saturated` |


### Part P09 — MULTISETS FUZZY SETS AND ROUGH SETS  (leaves 820..888)


#### P09.C01 Multisets And Bags  (leaves 820..842, 23 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Definitions and operations** | |
| 820 | `2b708562` | `Row` | `Multiset` | `a pair (A, m) with multiplicity function m: A -> N; equivalent to a function m: universe -> N with finite support` |
| 821 | `d51b601f` | `Row` | `Cardinality` | `\|m\| = sum_x m(x) counting multiplicity; support set supp(m) = {x : m(x) > 0}` |
| 822 | `cd4ff32b` | `Row` | `Sub-multiset` | `m <= m' iff m(x) <= m'(x) for all x` |
| 823 | `56ecbc29` | `Row` | `Union (maximum)` | `(m cup m')(x) = max(m(x), m'(x)); lattice join` |
| 824 | `de924f7f` | `Row` | `Intersection (minimum)` | `(m cap m')(x) = min(m(x), m'(x)); lattice meet` |
| 825 | `43e7eede` | `Row` | `Sum (additive union)` | `(m + m')(x) = m(x) + m'(x); commutative monoid, cancellative` |
| 826 | `81a75162` | `Row` | `Difference` | `(m - m')(x) = max(0, m(x) - m'(x)); not the inverse of sum` |
| 827 | `f66f6d64` | `Row` | `Scalar product` | `(k*m)(x) = k*m(x)` |
| 828 | `7ce770fc` | `Row` | `Multiset lattice` | `multisets bounded by a multiplicity function form a distributive lattice isomorphic to a product of chains (divisor lattice for m(p) = exponent)` |
| 829 | `7af8269b` | `Row` | `Identities` | `m cup m' + m cap m' = m + m' (maximum plus minimum equals sum); gcd(a,b)*lcm(a,b) = a*b as the multiset case on prime exponents` |
| 830 | `458d008d` | `Row` | `Free commutative monoid` | `multisets over X form the free commutative monoid N**(X); prime factorisations are multisets of primes` |
| | | | **Counting** | |
| 831 | `ffb7fc3f` | `Row` | `Multisets of size k from n types` | `C(n+k-1, k) (stars and bars); checked n <= 5, k <= 5` |
| 832 | `71ea8000` | `Row` | `Multisets with each multiplicity at least 1` | `C(k-1, n-1) compositions of k into n positive parts` |
| 833 | `26035580` | `Row` | `Number of sub-multisets of m` | `prod_x (m(x) + 1) (number of divisors for exponent multiset)` |
| 834 | `3fb97fe3` | `Row` | `Number of multisets of size k bounded by m_i` | `coefficient of x**k in prod_i (1 + x + ... + x**(m_i))` |
| 835 | `4b26767b` | `Row` | `Permutations of a multiset` | `k!/prod_i m_i! words with multiplicities m_i (multinomial coefficient)` |
| 836 | `4fe328cd` | `Row` | `Multichoose identity` | `multiset coefficient ((n choose k)) = C(n+k-1,k) = (-1)**k C(-n, k)` |
| 837 | `7747941a` | `Row` | `Euler transform` | `the number of multisets of connected structures: if a_n counts connected objects then sum_n b_n x**n = prod_n (1 - x**n)**(-a_n) counts multisets of them` |
| 838 | `92645ebe` | `Row` | `Partitions as multisets` | `an integer partition of n is a multiset of positive integers with sum n; the number p(n) is 1, 1, 2, 3, 5, 7, 11, 15, 22, 30 for n = 0..9` |
| 839 | `99c982f5` | `Row` | `Bags in databases` | `SQL tables without DISTINCT are multisets; UNION ALL is additive union, UNION is set union; multiset semantics of relational algebra` |
| 840 | `78136500` | `Row` | `Multiset ordering (Dershowitz-Manna)` | `the multiset extension of a well-founded order is well-founded; used in termination proofs` |
| 841 | `f7a63367` | `Row` | `Multiset in logic and linear logic` | `contexts of sequents in linear logic are multisets (no contraction, weakening)` |
| 842 | `4865b05b` | `Row` | `Hypergraph vs multigraph` | `multigraphs allow multisets of edges (see graph theory M04)` |


#### P09.C02 Fuzzy Sets And Fuzzy Relations  (leaves 843..875, 33 leaves)

| ord | key | kind | expression | content and conditions |
|---:|:---|:---|:---|:---|
| | | | **Fuzzy set definitions** | |
| 843 | `79203d49` | `Row` | `Fuzzy set` | `membership function mu_A: X -> [0,1]; crisp sets are the {0,1}-valued ones` |
| 844 | `7f3dbf22` | `Row` | `Support, core, height` | `supp = {x : mu(x) > 0}; core = {x : mu(x) = 1}; height = sup mu; normal if height = 1` |
| 845 | `b25cbbe2` | `Row` | `Alpha-cut` | `A_alpha = {x : mu(x) >= alpha}; strong cut A_alpha+ = {x : mu(x) > alpha}; cuts are nested decreasing in alpha (checked)` |
| 846 | `28758a1d` | `Row` | `Resolution identity (decomposition theorem)` | `mu_A(x) = sup_(alpha in [0,1]) min(alpha, chi_(A_alpha)(x)) (checked on grids)` |
| 847 | `b21eaa96` | `Row` | `Zadeh standard operations` | `(A cup B)(x) = max(mu_A, mu_B); (A cap B)(x) = min(mu_A, mu_B); complement 1 - mu_A` |
| 848 | `bb14fb69` | `Row` | `Laws that fail` | `A cap A^c != empty set and A cup A^c != X in general (excluded middle and non-contradiction fail); idempotence, absorption, distributivity and De Morgan hold for max/min with standard complement` |
| 849 | `a7b41af5` | `Row` | `Inclusion` | `A subseteq B iff mu_A <= mu_B pointwise; fuzzy sets form a complete distributive lattice (an MV-algebra under Lukasiewicz operations)` |
| 850 | `a832f0bd` | `Row` | `Cardinality of a fuzzy set` | `sigma-count: sum_x mu(x); relative cardinality sigma-count divided by \|X\|` |
| 851 | `99686ee4` | `Row` | `Fuzzy number and convex fuzzy set` | `a convex normal upper semicontinuous fuzzy set on R with bounded support; arithmetic by the extension principle or by alpha-cut interval arithmetic` |
| 852 | `aaac42f2` | `Row` | `Triangular and trapezoidal membership` | `triangular (a, b, c): rising on [a,b], falling on [b,c], peak 1 at b; trapezoidal (a,b,c,d) with plateau [b,c]` |
| 853 | `29b0bd2e` | `Row` | `Zadeh extension principle` | `for f: X -> Y, mu_(f(A))(y) = sup_(f(x) = y) mu_A(x) (sup over the empty set is 0); image of a fuzzy set` |
| | | | **Triangular norms** | |
| 854 | `77232b34` | `Row` | `t-norm` | `T: [0,1]**2 -> [0,1] commutative, associative, monotone with T(a,1) = a; generalises intersection` |
| 855 | `1f215042` | `Row` | `t-conorm` | `S(a,b) = 1 - T(1-a, 1-b) is the dual; commutative, associative, monotone with S(a,0) = a` |
| 856 | `24b93c46` | `Row` | `Minimum (Goedel)` | `T_M(a,b) = min(a,b); the largest t-norm; idempotent; only idempotent t-norm` |
| 857 | `529c60cc` | `Row` | `Product` | `T_P(a,b) = a*b; strict Archimedean; dual S_P = a + b - a*b` |
| 858 | `d2f1b720` | `Row` | `Lukasiewicz` | `T_L(a,b) = max(0, a + b - 1); nilpotent Archimedean; dual S_L = min(1, a + b)` |
| 859 | `79d18311` | `Row` | `Drastic` | `T_D(a,b) = b if a = 1, a if b = 1, 0 otherwise; the smallest t-norm` |
| 860 | `8b3e32db` | `Row` | `Ordering of the basic t-norms` | `T_D <= T_L <= T_P <= T_M pointwise (checked on a grid of eighths); every t-norm lies between T_D and T_M` |
| 861 | `63f003c8` | `Row` | `Nilpotent minimum and Hamacher family` | `T_nM(a,b) = min(a,b) if a + b > 1 else 0; Hamacher product T(a,b) = ab/(a + b - ab); Frank, Yager, Sugeno-Weber and Dombi families` |
| 862 | `87eda529` | `Row` | `Ling's theorem` | `continuous Archimedean t-norms are of the form T(a,b) = g**(-1)(g(a) + g(b)) with additive generator g (pseudo-inverse)` |
| 863 | `e37b833c` | `Row` | `Mostert-Shields theorem` | `a continuous t-norm is an ordinal sum of copies of T_M, T_P and T_L` |
| 864 | `afe79861` | `Row` | `Residuum (implication)` | `a ->_T b = sup {c : T(a,c) <= b}; residuation T(a,c) <= b iff c <= (a ->_T b) (a Galois connection) for left-continuous T` |
| 865 | `15f93dc3` | `Row` | `Goedel and Lukasiewicz implications` | `a -> b = 1 if a <= b else b (Goedel); min(1, 1 - a + b) (Lukasiewicz)` |
| 866 | `d5850cc1` | `Row` | `Strong negation` | `involutive decreasing n: n(n(a)) = a; standard n(a) = 1 - a; Sugeno n_lambda(a) = (1-a)/(1+lambda a)` |
| 867 | `d7da72fe` | `Row` | `De Morgan triple` | `(T, S, n) with S(a,b) = n(T(n(a), n(b))); for the four basic t-norms the t-norm axioms (commutativity, associativity, monotonicity, unit 1) were checked on a grid of eighths` |
| 868 | `91edbc63` | `Row` | `Fuzzy relation` | `R: X x Y -> [0,1]; matrix with entries in [0,1]` |
| 869 | `aaaaf402` | `Row` | `Max-min composition` | `(R o S)(x,z) = max_y min(R(x,y), S(y,z)); associative (checked on random 4 x 4 matrices), distributes over union` |
| 870 | `932e741b` | `Row` | `Fuzzy equivalence (similarity) relation` | `reflexive, symmetric, max-min transitive; its alpha-cuts are equivalence relations (hierarchy of partitions); T-equivalence for a t-norm T` |
| 871 | `60406f5f` | `Row` | `Fuzzy preorder and order` | `reflexive and T-transitive; fuzzy orderings by antisymmetry with respect to a T-equivalence` |
| 872 | `ea84fc74` | `Row` | `Fuzzy closure` | `transitive closure of a fuzzy relation is max over k of the max-min powers R**k` |
| 873 | `90bb7a17` | `Row` | `Fuzzy logic connection` | `the truth degrees of propositional fuzzy logics BL, Lukasiewicz and Goedel logic are the algebras above (see logic M01)` |
| 874 | `c0de9505` | `Row` | `Type-2 and intuitionistic fuzzy sets` | `type-2: membership degrees are fuzzy sets; intuitionistic (Atanassov): pairs (mu, nu) with mu + nu <= 1` |
| 875 | `fa9e97f5` | `Row` | `Possibility theory` | `possibility measure Pi(A) = sup_(x in A) pi(x), necessity N(A) = 1 - Pi(A^c); max-decomposable rather than additive` |


#### P09.C03 Rough Sets And Soft Sets  (leaves 876..888, 13 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Rough sets (Pawlak)** | |
| 876 | `fa4b7146` | `Row` | `Approximation space` | `(U, R) with an equivalence relation R (indiscernibility) partitioning U into granules [x]_R` |
| 877 | `6b08b7ed` | `Row` | `Lower approximation` | `R_*(X) = {x : [x]_R subseteq X} = union of granules inside X (interior operator)` |
| 878 | `5c42fa16` | `Row` | `Upper approximation` | `R**(X) = {x : [x]_R cap X != empty set} = union of granules meeting X (closure operator)` |
| 879 | `7f39ad35` | `Row` | `Boundary and accuracy` | `BN(X) = R**(X) setminus R_*(X); accuracy alpha_R(X) = \|R_*(X)\|/\|R**(X)\| in [0,1]; X is definable (exact) iff BN(X) = empty set` |
| 880 | `81c809fc` | `Row` | `Properties` | `R_*(X) subseteq X subseteq R**(X); R_*(X cap Y) = R_*(X) cap R_*(Y); R**(X cup Y) = R**(X) cup R**(Y); R_*(X)^c = R**(X^c); R_* and R** are idempotent` |
| 881 | `9bc46672` | `Row` | `Rough membership` | `mu_X(x) = \|[x]_R cap X\|/\|[x]_R\| (a fuzzy-like value); x in R_*(X) iff mu_X(x) = 1, x in R**(X) iff mu_X(x) > 0` |
| 882 | `82436082` | `Row` | `Interior and closure view` | `in the Alexandrov topology whose clopen sets are the unions of granules the lower approximation is the interior and the upper approximation is the closure` |
| 883 | `f09aaf3e` | `Row` | `Generalised rough sets` | `for an arbitrary relation R with R(x) = {y : xRy}: lower L_R(X) = {x : R(x) subseteq X}, upper U_R(X) = {x : R(x) cap X != empty set}; U_R(X) subseteq Y iff X subseteq L_(R**(-1))(Y), a Galois connection between upper approximation of R and lower approximation of the converse` |
| 884 | `8e37ece9` | `Row` | `Reducts and core` | `minimal attribute subsets preserving the indiscernibility partition; core = intersection of all reducts; finding a minimum reduct is NP-hard` |
| 885 | `d5cc66ba` | `Row` | `Soft sets (Molodtsov)` | `a map F: parameters -> P(U); soft union, intersection and complement defined parameterwise` |
| 886 | `c8107ba2` | `Row` | `Orthopairs and three-way decisions` | `(lower, complement of upper) pairs of disjoint sets; accept, reject, defer regions` |
| 887 | `3bdb4476` | `Row` | `Interval sets and shadowed sets` | `approximations of fuzzy sets by 0, 1 and [0,1] regions` |
| 888 | `5ce3ad77` | `Row` | `Vague sets and neutrosophic sets` | `extensions with truth, falsity and indeterminacy memberships (definition level)` |


### Part P10 — SET DATA STRUCTURES AND SET-OPERATION COSTS  (leaves 889..931)


#### P10.C01 Exact Set Representations  (leaves 889..907, 19 leaves)

| ord | key | kind | expression | operations and costs |
|---:|:---|:---|:---|:---|
| | | | **Direct representations** | |
| 889 | `44874a55` | `Row` | `Bitset (bit vector) over universe U` | `membership O(1); union, intersection, difference, symmetric difference in U/w word operations (w = 64 for machine words); cardinality by popcount in U/w; space U bits; best when density exceeds about 1/64` |
| 890 | `24014985` | `Row` | `Sorted array` | `membership O(log n); union, intersection by merge O(m + n); space 32 or 64 bits per element; best for small static sets` |
| 891 | `b187f7fa` | `Row` | `Hash set (open addressing or chaining)` | `expected O(1) membership, insert and delete under universal hashing; union, intersection O(min) or O(m + n); load factor below about 0.5 to 0.9; no order` |
| 892 | `68ca13c5` | `Row` | `Balanced search tree (AVL, red-black, B-tree, treap)` | `O(log n) membership, insert, delete; ordered iteration, predecessor and successor O(log n)` |
| 893 | `a8076ba3` | `Row` | `Join-based balanced trees (Blelloch-Ferizovic-Sun)` | `union, intersection and difference of sets of sizes m <= n in O(m log(n/m + 1)) work and O(log m log n) depth; optimal in the comparison model` |
| 894 | `115885de` | `Row` | `Skip list` | `expected O(log n) membership, insert, delete; probabilistic balance with p = 1/2 or 1/4` |
| 895 | `8e975ce4` | `Row` | `Trie and binary trie (radix tree)` | `O(k) for keys of k symbols independent of the number of keys; supports prefix sets and ordered traversal` |
| 896 | `3de04664` | `Row` | `van Emde Boas tree` | `membership, insert, delete, predecessor, successor in O(log log U); space O(U) (reduced to O(n) by hashing or y-fast tries)` |
| 897 | `6a7eed31` | `Row` | `x-fast and y-fast trie` | `x-fast: O(log log U) queries with O(n log U) space; y-fast: expected O(log log U) with O(n) space` |
| 898 | `9b4f1e8d` | `Row` | `Fusion tree` | `predecessor in O(log n / log w) for w-bit words, so O(sqrt(log n)) combined with other bounds` |
| 899 | `cc08b8b7` | `Row` | `Interval set (run-length)` | `a set of integers stored as sorted disjoint intervals; union and intersection by merge O(m + n) in the number of intervals` |
| 900 | `09fd2b19` | `Row` | `Bit-parallel and SIMD set intersection` | `vectorised comparisons of sorted blocks (SIMD merge, shuffling) reach several elements per cycle on 128/256/512-bit registers` |
| 901 | `6f4fb0e3` | `Row` | `Union-find (disjoint-set forest)` | `MakeSet, Find, Union with union by rank and path compression: amortised O(alpha(n)) per operation (Tarjan), alpha the inverse Ackermann function; Tarjan A_0..A_3(1) = 2, 3, 7, 2047 so alpha(n) <= 4 for all practical n (checked)` |
| 902 | `cdc6fcf9` | `Row` | `Persistent sets` | `path copying gives O(log n) per update and structural sharing; functional AVL or red-black trees and hash array mapped tries` |
| 903 | `7efa7355` | `Row` | `Intersection of sorted lists` | `merge costs m + n comparisons; galloping (exponential then binary search) costs O(m log(n/m + 1)); on m = 100, n = 100000 measured 100092 versus 1862 comparisons, on m = 1000, n = 100000 100661 versus 11713` |
| 904 | `a334d11a` | `Row` | `Multi-way merging and k-way intersection` | `small-adaptive and adaptive algorithms cost O(sum of log of gaps) (Demaine-Lopez-Ortiz-Munro)` |
| 905 | `28461cee` | `Row` | `Bloom-free exact membership by perfect hashing` | `a static set of n keys can be stored with O(1) worst-case lookups: FKS two-level hashing uses O(n) space and expected O(n) construction` |
| 906 | `2ab12765` | `Row` | `Minimal perfect hash function` | `maps n keys bijectively to [0, n-1]; information-theoretic lower bound log2(e) = 1.4427 bits per key; practical constructions (CHD, BBHash, PTHash, RecSplit) trade construction time against 1.6 to 4 bits per key` |
| 907 | `ef66986b` | `Row` | `Cuckoo hashing` | `two or more hash positions per key; worst-case O(1) lookup, expected amortised O(1) insert; load up to 50 percent for two choices and 91 percent for three choices with one slot per bucket (higher with buckets of size b)` |


#### P10.C02 Compressed Bitmaps And Succinct Sets  (leaves 908..920, 13 leaves)

| ord | key | kind | expression | space and operations |
|---:|:---|:---|:---|:---|
| | | | **Compressed bitmaps** | |
| 908 | `e1bad4bc` | `Row` | `Information-theoretic lower bound` | `an n-subset of a universe of size U needs ceil(log2 C(U, n)) bits, about n*log2(e*U/n) for n << U; checked: U = 2**20, n = 2**10 needs 11710 bits` |
| 909 | `b02d4c91` | `Row` | `Elias-Fano encoding` | `monotone sequence of n integers below U in n*(2 + ceil(log2(U/n))) bits (12288 bits for U = 2**20, n = 2**10, checked), constant-time access with a select structure, successor in O(1 + log(U/n))` |
| 910 | `4392314f` | `Row` | `Run-length bitmaps (WAH, EWAH, Concise)` | `word-aligned run-length encoding of the bit vector; operations proportional to compressed size; sequential access only` |
| 911 | `1d0641c8` | `Row` | `Roaring bitmap` | `32-bit integers partitioned by the high 16 bits into chunks; each chunk stored as a sorted array of 16-bit values (up to 4096 values, 8 KB), a 65536-bit bitmap (8 KB) or runs; the 4096-value threshold equalises the two sizes` |
| 912 | `0a9158a9` | `Row` | `Roaring operations` | `union and intersection by chunk: array-array merge or galloping, bitmap-bitmap by word operations, array-bitmap by membership tests; typically several times faster than WAH-type formats and smaller on many real data sets` |
| 913 | `774a3c64` | `Row` | `Compressed sets with rank and select` | `a bit vector of n bits supports rank (number of ones before a position) and select (position of the k-th one) in O(1) using o(n) extra bits (Jacobson, Clark, Munro)` |
| 914 | `d7a1e951` | `Row` | `Wavelet tree` | `a sequence over an alphabet of size sigma stored in n*log2(sigma) (1 + o(1)) bits supports access, rank, select in O(log sigma)` |
| 915 | `3ace04ae` | `Row` | `Succinct trees and LOUDS` | `an ordinal tree with n nodes in 2n + o(n) bits with navigation in O(1)` |
| 916 | `e4732555` | `Row` | `Zero-suppressed decision diagrams (ZDD)` | `canonical DAG representation of a family of sets; union, intersection, difference polynomial in the diagram size; used for sparse families of subsets` |
| 917 | `b9d860c5` | `Row` | `Binary decision diagrams for set families` | `the family of subsets as the satisfying assignments of a Boolean function; sizes depend on the variable order (see boolean algebra M06)` |
| 918 | `9e1e2970` | `Row` | `Inverted indexes` | `each term maps to a sorted posting list (set of document ids); Boolean queries are set operations on posting lists; compression by delta coding with Elias-Fano, Simple-8b or PForDelta` |
| 919 | `9c4eb564` | `Row` | `Interval trees and segment trees` | `stabbing queries on sets of intervals: O(log n + k) for k reported intervals; used for union of intervals and measure` |
| 920 | `a6ed2a9d` | `Row` | `Set similarity joins` | `AllPairs and PPJoin prefix filtering find all pairs with Jaccard similarity at least t by indexing short prefixes ordered by global frequency; exact` |


#### P10.C03 Exact Cardinality And Set-Operation Costs  (leaves 921..931, 11 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Exact counts** | |
| 921 | `20a72d63` | `Row` | `Exact distinct count in a stream` | `any streaming algorithm that outputs the exact number of distinct elements needs Omega(min(U, n)) bits, even with randomisation; a deterministic constant-factor approximation also needs Omega(n) bits (Alon-Matias-Szegedy), which is why randomised sketches are used` |
| 922 | `1649f0f8` | `Row` | `Set disjointness` | `deterministic communication cost n bits for n-element subsets of an n-element universe (trivial upper bound), randomized Theta(n) bits (Kalyanasundaram-Schnitger, Razborov); quantum Theta(sqrt(n))` |
| 923 | `2a43a634` | `Row` | `Set equality and membership testing` | `randomized equality testing of two sets by fingerprints (sum of hash values or polynomial evaluation) uses O(log n) bits with one-sided error` |
| 924 | `0270c5c6` | `Row` | `Counting satisfying subsets` | `#P-complete problems such as counting independent sets, subset sums, and set covers; no polynomial exact counting unless P = #P` |
| 925 | `78084296` | `Row` | `Subset sum exactness` | `pseudo-polynomial dynamic programming O(n*S) with a bitset in O(n*S/w); meet-in-the-middle O(2**(n/2)); Schroeppel-Shamir O(2**(n/2)) time and O(2**(n/4)) space` |
| 926 | `61a40d0d` | `Row` | `Union-of-sets size` | `by inclusion-exclusion with 2**n - 1 terms; exact computation of the size of a union of n sets given as DNF is #P-complete, motivating the Karp-Luby estimator` |
| 927 | `a2092a29` | `Row` | `Exact intersection size of large sets` | `requires reading both sets or sorting; communication lower bound Omega(n) for exact two-party intersection size` |
| 928 | `68384170` | `Row` | `Set cover and hitting set` | `NP-hard; greedy gives H(n) = 1 + 1/2 + ... + 1/n approximation, tight up to lower order unless P = NP (Feige); see discrete optimization M15` |
| 929 | `58b77f3a` | `Row` | `Orbit counting` | `the number of inequivalent sets under a group action is Burnside's average of fixed-point counts (see combinatorics M03)` |
| 930 | `3d657b13` | `Row` | `Transitive closure sizes` | `the number of pairs in the transitive closure can reach n**2, so output size alone dominates; reachability queries use labelling schemes (2-hop, interval labels)` |
| 931 | `575def7a` | `Row` | `Dynamic sets and amortisation` | `rebuilds amortised by doubling: table doubling gives O(1) amortised insertion; incremental rehash and global rebuilding for worst-case bounds` |


### Part P11 — FALLBACK AND APPROXIMATION METHODS: SETS RELATIONS AND FUNCTIONS  (leaves 932..1103)


#### P11.C01 Diagnosis And Method Selection  (leaves 932..948, 17 leaves)

| ord | key | kind | expression | decision and consequence |
|---:|:---|:---|:---|:---|
| | | | **When exact set operations are infeasible** | |
| 932 | `a097b42c` | `Row` | `Size beyond memory` | `exact membership needs about n*log2(U/n) + O(n) bits (information-theoretic bound log2 C(U,n)); if n keys of 64 bits do not fit, use a filter at log2(1/eps) + 0.1 to 0.5 bits per key` |
| 933 | `5cc39fa8` | `Row` | `Streaming or one-pass data` | `exact distinct counting needs Omega(min(U, n)) bits; use a mergeable sketch (HyperLogLog, KMV) with O(1) update` |
| 934 | `c608a8a9` | `Row` | `Question type: membership` | `approximate membership filter (Bloom, cuckoo, xor, ribbon, quotient): one-sided error, false positives only` |
| 935 | `9840ddaf` | `Row` | `Question type: cardinality` | `HyperLogLog or KMV (relative error about 1/sqrt(m)); linear counting for small ranges; sampling estimators when only a sample is available` |
| 936 | `c5310226` | `Row` | `Question type: similarity` | `MinHash (Jaccard), b-bit minwise, one-permutation hashing, SimHash (angle), weighted/consistent sampling, odd sketches` |
| 937 | `48d32ad0` | `Row` | `Question type: frequency or heavy hitters` | `count-min (one-sided, eps*N), count sketch (two-sided, eps*\|\|f\|\|_2), Misra-Gries and SpaceSaving (deterministic counters)` |
| 938 | `63e715f5` | `Row` | `Question type: nearest neighbour or join` | `locality-sensitive hashing with banding; prefix filtering for exact set similarity joins` |
| 939 | `07e51d08` | `Row` | `Question type: relation or closure too large` | `sketch the reachability sets (min-hash over random ranks) instead of materialising the transitive closure` |
| 940 | `b29f8f4d` | `Row` | `Deletions required` | `counting Bloom (4-bit counters), cuckoo, quotient and counting quotient filters; static filters (xor, ribbon, binary fuse) cannot delete or insert` |
| 941 | `0478f926` | `Row` | `Static versus dynamic keys` | `static key set known in advance: xor, binary fuse, ribbon filters (about 1.08 to 1.23 times the lower bound); dynamic: cuckoo, quotient, Bloom` |
| 942 | `54301db9` | `Row` | `Mergeability (distributed data)` | `Bloom filters merge by bitwise OR, HyperLogLog by register-wise max, count-min by addition, KMV by union of k minima, MinHash by element-wise min; cuckoo and xor filters do not merge` |
| 943 | `f3c72b6a` | `Row` | `Error asymmetry` | `filters: no false negatives; count-min: never underestimates; Misra-Gries: never overestimates; HyperLogLog and MinHash: unbiased up to small bias, two-sided error` |
| 944 | `2ccd1ec5` | `Row` | `Cost model` | `Bloom lookup touches k memory words (cache misses), blocked Bloom one cache line, cuckoo at most 2 buckets, xor exactly 3 positions; choose by memory accesses per lookup` |
| 945 | `a99bbf70` | `Row` | `Pointwise guarantee versus average guarantee` | `filters guarantee error per query for a random non-member (false positive rate), not for adversarially chosen queries; adaptive adversaries need keyed or adaptive filters` |
| 946 | `06a79aac` | `Row` | `Exact fallback and verification` | `answer positives of an approximate filter by an exact lookup (the standard Bloom-in-front-of-disk pattern); expected exact lookups per negative query equal the false positive rate` |
| 947 | `832c4fc7` | `Row` | `Sizing from a target error` | `pick eps, delta first, then derive parameters: Bloom m = -n ln(eps)/(ln 2)**2, count-min w = ceil(e/eps) and d = ceil(ln(1/delta)), HyperLogLog m = (1.04/eps)**2 registers, MinHash k = 1/eps**2` |
| 948 | `ea423e21` | `Row` | `Fixed point of a monotone map on a huge lattice` | `Kleene iteration from the bottom costs up to height(L) evaluations (d*N on the grid [N]**d); binary-search algorithms for Tarski fixed points on grids need only about log N per coordinate, O(log**d N) value-oracle queries in the componentwise order (Chang-Lyuu-Ti, Deng-Qi-Ye), while deciding whether a given fixed point is unique is computationally hard` |


#### P11.C02 Bloom Filter Family  (leaves 949..966, 18 leaves)

| ord | key | kind | expression | formulas, constants and failure modes |
|---:|:---|:---|:---|:---|
| | | | **Standard Bloom filter** | |
| 949 | `7ba81e16` | `Row` | `False positive probability` | `with m bits, k hash functions and n inserted keys p = (1 - (1 - 1/m)**(k*n))**k, approximately (1 - exp(-k*n/m))**k; measured m = 100000, n = 10000, k = 7: 0.00813 versus formula 0.00819` |
| 950 | `7a7bfcbe` | `Row` | `Optimal k and size` | `k = (m/n) ln 2 minimises p, giving p = 2**(-k) with half the bits set; m = -n ln(p)/(ln 2)**2 = 1.4427*n*log2(1/p) bits, i.e. 9.585 bits per key for p = 1 percent, 14.38 for 0.1 percent, 28.76 for 1e-6` |
| 951 | `015fcbfe` | `Row` | `Gap to the lower bound` | `any filter needs at least log2(1/eps) bits per key; a Bloom filter uses 1.4427 times that (44 percent overhead), the main reason to move to cuckoo, xor and ribbon filters` |
| 952 | `1f1c2534` | `Row` | `Independence assumption` | `the formula assumes independent bit positions; the exact probability is slightly larger (Bose et al. 2008) and the difference matters only for small m` |
| 953 | `72d06378` | `Row` | `Cardinality estimate from fill` | `n_hat = -(m/k) ln(1 - X/m) where X is the number of set bits (measured 9993 for true 10000)` |
| 954 | `eaf7f598` | `Row` | `Union and intersection` | `filters built with the same m, k, hash functions: OR of the bit arrays equals the filter of the union exactly (checked); AND is a superset of the filter of the intersection and has a higher false positive rate` |
| 955 | `55f163da` | `Row` | `Saturation diagnostic` | `if the fraction of set bits exceeds 1/2 the filter is past its design load; the effective false positive rate is (fill)**k` |
| 956 | `70122f19` | `Row` | `Double hashing (Kirsch-Mitzenmacher)` | `positions g_i = h1 + i*h2 mod m for i = 0..k-1 with h2 odd or in 1..m-1 give the same asymptotic false positive rate with two hash computations; measured 0.00807 versus 0.00819 for m = 200000, n = 20000, k = 7` |
| 957 | `0886c93c` | `Row` | `Blocked Bloom filter` | `all k bits inside one 512-bit cache line chosen by a first hash; one memory access per lookup; false positive rate higher than standard at the same space (measured 0.00961 versus 0.00826 for 10 bits per key, k = 7) because block loads fluctuate (Poisson)` |
| 958 | `1f41601c` | `Row` | `Register-blocked and sectorized variants` | `64-bit word blocks and per-sector bit selection restore SIMD-friendly lookups at a small further loss; Putze-Sanders-Singler Bloom-1 and Bloom-2 style trade accuracy for speed` |
| 959 | `ddc90bb5` | `Row` | `Partitioned Bloom filter` | `k disjoint slices of m/k bits, one hash each; same asymptotic rate, easier parallel lookup` |
| 960 | `5159d391` | `Row` | `Counting Bloom filter` | `m counters of 4 bits support deletion; with optimal k the probability that any counter overflows is about 1.4e-15 per counter-position (Fan et al.), negligible; space 4 times the plain filter` |
| 961 | `6a068b7a` | `Row` | `Spectral Bloom filter` | `counters give multiset frequencies with the minimum-selection estimator; it behaves like a count-min sketch whose rows share one array` |
| 962 | `8959e467` | `Row` | `Scalable Bloom filter` | `add filters of geometrically growing size with false positive rates p0, p0*r, p0*r**2, ... (r in (0,1)); total error at most p0/(1 - r), growth without knowing n in advance` |
| 963 | `206189e3` | `Row` | `Stable Bloom filter` | `duplicate detection on unbounded streams by decrementing random counters; bounded false positive and false negative rates` |
| 964 | `7b0f9059` | `Row` | `Bloomier filter (Chazelle et al.)` | `static associative array returning arbitrary values for keys in the set (and arbitrary for others); constructed by peeling, space about 1.23 n values` |
| 965 | `52db6af9` | `Row` | `Learned Bloom filter` | `a classifier predicts membership with a backup Bloom filter for the false negatives of the model; reduces space only when the model is accurate and queries follow the training distribution; sandwiched variant adds an initial filter` |
| 966 | `397bc9c4` | `Row` | `Cache-efficient and SIMD layouts` | `block size equal to a cache line or vector register; the false positive penalty is quantified by the Poisson mixture over block loads` |


#### P11.C03 Cuckoo Quotient Xor And Ribbon Filters  (leaves 967..987, 21 leaves)

| ord | key | kind | expression | formulas, constants and failure modes |
|---:|:---|:---|:---|:---|
| | | | **Fingerprint filters** | |
| 967 | `80e79283` | `Row` | `Fingerprint collision law` | `storing f-bit fingerprints of n keys in a structure that compares against about c candidate slots gives a false positive rate near c*n_slots/2**f, i.e. 2**(-f) per compared slot` |
| 968 | `1501a1db` | `Row` | `Cuckoo filter` | `buckets of b fingerprints of f bits, key x in buckets i1 = hash(x) and i2 = i1 xor hash(fingerprint(x)); false positive rate at most 2*b/2**f (b/2**(f-1)), bound requires f >= log2(1/eps) + log2(2b); measured b = 4, f = 8, load 0.93: 0.0297 versus bound 0.03125` |
| 969 | `ccc491d7` | `Row` | `Cuckoo filter space` | `(log2(1/eps) + 1 + log2 b)/alpha bits per key at load factor alpha; b = 4 reaches alpha about 0.95 (95 percent); beats a Bloom filter below about 3 percent false positive rate` |
| 970 | `dd0d14ce` | `Row` | `Cuckoo filter insertion failure` | `insertion runs up to a maximum kick count (e.g. 500) and fails near load 0.95 for b = 4; on failure the evicted fingerprint is lost unless kept in a victim slot, so a failed insert can create a false negative; always keep the victim or rebuild` |
| 971 | `5e3e810d` | `Row` | `Cuckoo filter deletion hazard` | `deleting a key that was never inserted but collides with a stored fingerprint removes another key's fingerprint and creates a false negative; delete only previously inserted keys` |
| 972 | `aa6ea8bb` | `Row` | `Cuckoo duplicates` | `the same key can occupy at most 2*b slots; more than 2b copies cannot be inserted` |
| 973 | `797e263f` | `Row` | `Vacuum and Morton filters` | `improve the load factor and cache behaviour of cuckoo filters (vacuum: alternate buckets chosen inside chunks; Morton: compressed block-structured buckets)` |
| 974 | `5ff3fc22` | `Row` | `Quotient filter` | `stores the remainder r = f - q bits of an f-bit fingerprint in a table of 2**q slots with 3 metadata bits per slot (is_occupied, is_continuation, is_shifted); false positive rate about alpha*2**(-r) at load alpha; supports deletion, merging by linear scan and resizing` |
| 975 | `5f1556bb` | `Row` | `Counting quotient filter` | `stores variable-size counters inside runs, so skewed multiset data is handled in place; keeps deletion, merging and resizing` |
| 976 | `af599bb8` | `Row` | `Xor filter` | `3 hash positions h0, h1, h2 in three segments of an array B of f-bit entries (about 1.23*n entries plus a constant); lookup tests B[h0] xor B[h1] xor B[h2] == fingerprint(x); false positive rate 2**(-f); construction by peeling degree-1 vertices succeeds with high probability while the load n/size stays below the 3-hypergraph threshold about 0.818 (1/1.22)` |
| 977 | `c5c7872a` | `Row` | `Xor filter measured values` | `n = 20000: 1.232 slots per key, construction succeeded at the first seed, f = 8 false positive rate 0.00394 versus 2**(-8) = 0.00391; 9.84 bits per key at 0.39 percent versus 11.5 bits for a Bloom filter at the same rate` |
| 978 | `3001f5a1` | `Row` | `Xor filter failure mode` | `construction fails (peeling stalls) with probability that decreases with n; retry with a new seed; duplicate keys must be removed first because they make the hypergraph unpeelable` |
| 979 | `331b297b` | `Row` | `Binary fuse filter` | `segment-based construction (Graf-Lemire) with overhead about 1.125 for 3 hash functions and about 1.075 for 4 (reported space overheads), faster to build than xor filters and no fall-back for large n; same 2**(-f) false positive law` |
| 980 | `a48cea3b` | `Row` | `Ribbon filter` | `static filter by solving a banded linear system over GF(2) (band width w of 32 to 128 bits); space overhead is tunable down to a few percent over the log2(1/f) lower bound at some build-time cost; the paper states existing practical filters need at least 20 percent overhead for false positive rates 2**(-4) and above` |
| 981 | `69b55be6` | `Row` | `Homogeneous Ribbon and standard Ribbon` | `homogeneous variant never fails to construct (for every key set) by allowing a solution of a homogeneous system; standard uses retries` |
| 982 | `446a72fb` | `Row` | `Space comparison per key at false positive rate eps` | `lower bound log2(1/eps); ribbon about (1.01 to 1.1)*log2(1/eps); binary fuse about 1.13*log2(1/eps); xor 1.23*log2(1/eps); cuckoo about (log2(1/eps) + 3)/0.95; Bloom 1.44*log2(1/eps)` |
| 983 | `23b103ef` | `Row` | `Perfect hash plus fingerprints` | `storing an f-bit fingerprint at the minimal perfect hash position of each key gives a static filter with false positive rate 2**(-f) and space f + 1.56 bits per key (RecSplit-style hash)` |
| 984 | `0b11f27c` | `Row` | `Choosing between filters` | `read-heavy static sets: binary fuse or ribbon; dynamic sets with deletion: cuckoo or quotient; very low false positive rates (below 1e-6): xor or binary fuse; bandwidth bound: blocked Bloom` |
| 985 | `63bef9b1` | `Row` | `Hash function requirements` | `filters analysed under fully random hashing; practical choices: 64-bit multiply-xorshift mixers (splitmix64), tabulation hashing, or keyed SipHash; weak hashes or structured keys inflate the false positive rate and can make xor construction fail` |
| 986 | `13f7b1f0` | `Row` | `Adversarial inputs` | `an adaptive adversary can find false positives and replay them (Naor-Yogev); defences: keyed hashing with secret seed, adaptive cuckoo filters that repair false positives, or exact fallback with caching of confirmed negatives` |
| 987 | `32f4ae21` | `Row` | `Filter in front of an exact store` | `a Bloom or cuckoo filter before an exact table or disk read reduces the expected exact lookups per negative query to the false positive rate` |


#### P11.C04 Cardinality Estimation Sketches  (leaves 988..1011, 24 leaves)

| ord | key | kind | expression | formulas, constants and failure modes |
|---:|:---|:---|:---|:---|
| | | | **Small and medium ranges** | |
| 988 | `5dd580a9` | `Row` | `Linear counting (Whang et al.)` | `hash n items into m bits, V = number of zero bits, n_hat = -m ln(V/m); relative standard error sqrt(m*(e**t - t - 1))/n with t = n/m (measured 0.0125 versus 0.0115 for m = 5000, n = 4000); fails when V = 0 (m too small, need m of order n)` |
| 989 | `29d9ff5b` | `Row` | `Probabilistic counting with stochastic averaging (Flajolet-Martin PCSA)` | `m bitmaps, estimate m*2**(mean position of the first zero bit)/0.77351; relative standard error about 0.78/sqrt(m); costs about log2(n) bits per bitmap` |
| 990 | `e59b5488` | `Row` | `LogLog and SuperLogLog (Durand-Flajolet)` | `m registers holding the maximum rank, estimate 0.39701*m*2**(mean register); standard error about 1.30/sqrt(m) (LogLog), 1.05/sqrt(m) after discarding the 30 percent largest registers (SuperLogLog); superseded by HyperLogLog` |
| | | | **HyperLogLog** | |
| 991 | `9945210a` | `Row` | `Algorithm` | `hash to 64 bits; the first p bits choose register j (m = 2**p), rho = position of the first 1-bit in the remaining 64-p bits; register j = max(register j, rho); estimate E = alpha_m*m**2/(sum_j 2**(-register_j))` |
| 992 | `4e212363` | `Row` | `Constant alpha_m` | `alpha_m = (m * integral(0..inf) (log2((2+u)/(1+u)))**m du)**(-1); alpha_16 = 0.673, alpha_32 = 0.697, alpha_64 = 0.709, alpha_m = 0.7213/(1 + 1.079/m) for m >= 128 (numerical integration gave 0.67310, 0.69712, 0.70921, 0.71527 for m = 16, 32, 64, 128)` |
| 993 | `c759999f` | `Row` | `Error law` | `relative standard error 1.04/sqrt(m) (asymptotic, from the harmonic mean of the registers); measured rms 0.0319 for m = 1024 at n = 10000 versus 1.04/32 = 0.0325` |
| 994 | `58f879ce` | `Row` | `Memory` | `6 bits per register suffice for 64-bit hashes (ranks up to 64): m = 2**14 registers take 12288 bytes (12 KB) with relative standard error 0.81 percent, independent of n up to about 1e18` |
| 995 | `37f98bf8` | `Row` | `Small-range correction` | `for E <= 2.5*m with V zero registers use linear counting m ln(m/V) (measured rms 0.022 at n = 100 for m = 1024, no visible bias); without it the raw estimate is biased high` |
| 996 | `5e86d000` | `Row` | `Large-range correction` | `with a 32-bit hash the estimate saturates near 2**32/30 and is corrected by -2**32 ln(1 - E/2**32); with a 64-bit hash no large-range correction is needed` |
| 997 | `8c99150f` | `Row` | `Merge (union)` | `register-wise maximum gives exactly the sketch of the union (checked); cost O(m); requires identical m and hash function` |
| 998 | `34d1ebf0` | `Row` | `HyperLogLog++ (Heule-Nunkesser-Hall)` | `64-bit hash, empirical bias correction table for the range between linear counting and HyperLogLog, sparse representation (sorted list of (index, rho) pairs at a higher precision p' up to 25) converted to dense when larger` |
| 999 | `d2133650` | `Row` | `Improved estimators (Ertl)` | `the improved raw estimator removes the small- and large-range bias without empirical tables; the maximum-likelihood estimator is unbiased and also estimates unions, intersections and differences of two sketches with smaller error than inclusion-exclusion` |
| 1000 | `9753cdf2` | `Row` | `Streaming (martingale or HIP) estimator` | `for a single stream, keep a running estimate updated when a register changes (historic inverse probability); reduces the memory needed for a given error by about 36 percent and is optimal for duplicate-insensitive sketches; not mergeable` |
| 1001 | `a14de767` | `Row` | `Memory-reduced variants` | `HLL-TailCut+ uses about 45 percent less memory than HLL but depends on insertion order and is not mergeable; sliding-window and tail-cut variants trade mergeability for space` |
| 1002 | `0598576c` | `Row` | `Intersection by inclusion-exclusion` | `\|A cap B\| = \|A\| + \|B\| - \|A cup B\| has error of the order of the union error times the ratio \|A cup B\|/\|A cap B\|; measured p = 12, \|A\| = \|B\| = 200000, true intersection 10000: standard deviation 4151 (41 percent of the answer)` |
| 1003 | `b9e4eb24` | `Row` | `Failure modes of HyperLogLog` | `poor hash (low entropy bits) inflates variance; adversarial or sorted-hash data can bias registers; sketches of different precision cannot be merged without downgrading; deletion unsupported` |
| 1004 | `482e40df` | `Row` | `Hash collisions at high cardinality` | `with b-bit hashes n distinct items produce about M*(1 - exp(-n/M)) distinct values (M = 2**b); measured 4988.1 expected versus 4988.25 for n = 5000, b = 20; b = 64 removes collisions up to about 2**32 items` |
| | | | **Order-statistics sketches** | |
| 1005 | `0436e1ad` | `Row` | `KMV (k minimum values) and bottom-k` | `keep the k smallest hash values u_(1) < ... < u_(k) in [0,1]; estimate n_hat = (k-1)/u_(k) (unbiased); relative standard error 1/sqrt(k-2) (measured 0.0510 versus 0.0501 for k = 400)` |
| 1006 | `2b3efc15` | `Row` | `Theta sketches (set expressions)` | `KMV with a common threshold theta supports union, intersection and difference of sketches by operations on the retained hashes below the minimum theta; error relative to the result size grows with the union-to-result ratio` |
| 1007 | `eeed3b20` | `Row` | `Bottom-k Jaccard estimate` | `take the k smallest hashes of the union of two sketches and count those present in both; unbiased for Jaccard with variance J(1-J)/k (measured mean 0.6007 for true 0.6000, sd 0.0230 versus 0.0245)` |
| 1008 | `95dc65f7` | `Row` | `HyperLogLog versus KMV` | `HyperLogLog gives 1.04/sqrt(m) with 5 to 6 bits per register; KMV needs 64 bits per retained hash but supports exact set algebra on the retained sample and weighted variants` |
| 1009 | `41cb4ea0` | `Row` | `Optimal distinct-element sketch` | `Kane-Nelson-Woodruff: O(1/eps**2 + log n) bits for a (1 +- eps) estimate with constant probability, matching the lower bound; HyperLogLog is the practical near-optimal constant-factor variant` |
| 1010 | `f9e1523b` | `Row` | `Karp-Luby union estimator` | `for a union of n sets with known sizes s_i and uniform sampling: draw i with probability s_i/S (S = sum s_i), draw x uniformly in S_i, score 1 if i is the smallest index containing x; estimate S times the mean score; unbiased, needs O(n/eps**2 log(1/delta)) samples (FPRAS for DNF counting); measured 987 for true 982 over 30 sets` |
| 1011 | `8d2b575f` | `Row` | `Morris approximate counter` | `store c, increment with probability (1 + 1/a)**(-c), estimate a*((1 + 1/a)**c - 1); unbiased with relative standard deviation about sqrt(1/(2a)) (measured 0.129 for a = 30), log log n bits` |


#### P11.C05 Similarity Sketches And Locality-Sensitive Hashing  (leaves 1012..1034, 23 leaves)

| ord | key | kind | expression | formulas, constants and failure modes |
|---:|:---|:---|:---|:---|
| | | | **MinHash family** | |
| 1012 | `1a443127` | `Row` | `MinHash` | `for random hash h and sets A, B: Pr[min h(A) = min h(B)] = J(A,B) = \|A cap B\|/\|A cup B\| (exact for a min-wise independent permutation); with k independent hashes the estimate y/k is unbiased with variance J(1-J)/k, so k = O(1/eps**2); k = 400 gives expected error at most 0.05` |
| 1013 | `a5bcb3e1` | `Row` | `Min-wise independence cost` | `exactly min-wise independent families need Omega(n) bits per function (lcm(1..n) >= e**(n - o(n)) permutations); Indyk: k-wise independent hashing with k = O(log(1/eps)) is eps-approximately min-wise independent; in practice a 64-bit mixer or tabulation hashing` |
| 1014 | `40f20062` | `Row` | `Bottom-k MinHash` | `one hash, keep the k smallest values; estimate Jaccard by sampling without replacement from the union; same O(1/sqrt(k)) error with a single hash pass` |
| 1015 | `8877171e` | `Row` | `One-permutation hashing with densification` | `one hash splits the universe into k bins, keep the minimum per bin; empty bins are filled by rotation (densification) from non-empty neighbours; update cost O(1) per element instead of O(k); measured k = 200 bins: mean 0.4965, sd 0.0358 versus minwise sd 0.0354 for J = 0.5` |
| 1016 | `89d39d32` | `Row` | `b-bit minwise hashing (Li-Konig)` | `store only the lowest b bits of each minimum; P(match) = J + (1-J)/2**b for large universes, unbiased estimator J_hat = (P_b - 2**(-b))/(1 - 2**(-b)); b = 1 or 2 gives 10 to 30 times the storage saving at the cost of a larger variance (checked unbiased, b = 2)` |
| 1017 | `8f9b91be` | `Row` | `Odd sketch` | `XOR-parity bit array of a set; the Hamming weight of the XOR of two odd sketches estimates the symmetric difference size and hence Jaccard; more accurate than b-bit minwise at high similarity for the same space` |
| 1018 | `132db115` | `Row` | `Weighted Jaccard and consistent weighted sampling` | `J_W(x,y) = sum min(x_i,y_i)/sum max(x_i,y_i); Ioffe's ICWS draws r, c ~ Gamma(2,1), beta ~ U(0,1) per key, t = floor(ln(x_i)/r + beta), a = c/(exp(r*(t - beta) + r)), samples the key with minimal a and the integer t; collision probability equals J_W (measured 0.6127 versus 0.6114 over 20000 samples)` |
| 1019 | `5d9fb42b` | `Row` | `Probability Jaccard similarity` | `J_P(x,y) = sum over i with x_i,y_i > 0 of 1/(sum_j max(x_j/x_i, y_j/y_i)); sampled by exponential-race (P-MinHash/DartMinHash) with the collision probability equal to J_P` |
| 1020 | `46954a02` | `Row` | `Containment and set inclusion` | `\|A cap B\|/\|A\| by MinHash containment estimator or HyperLogLog union; asymmetric sizes make Jaccard estimates poor, prefer containment for small-versus-large sets` |
| 1021 | `595ee7cc` | `Row` | `Estimating set intersection size` | `from MinHash: \|A cap B\| = J*(\|A\| + \|B\|)/(1 + J) given sizes; error is amplified when the sets are very unequal in size` |
| | | | **LSH framework and banding** | |
| 1022 | `511c5fa5` | `Row` | `(r1, r2, p1, p2)-sensitive family` | `Pr[h(x) = h(y)] >= p1 when d(x,y) <= r1 and <= p2 when d(x,y) >= r2 = c*r1; query time about n**rho with rho = ln(1/p1)/ln(1/p2) < 1 and space n**(1+rho)` |
| 1023 | `51530286` | `Row` | `Banding (AND-OR amplification)` | `k = r*b MinHash values split into b bands of r rows; two sets collide in some band with probability 1 - (1 - s**r)**b for Jaccard s; the threshold is about (1/b)**(1/r) (r = 5, b = 20: 0.549, P(0.8) = 0.99964, P(0.4) = 0.186)` |
| 1024 | `0a9b1c5c` | `Row` | `Tuning bands and rows` | `choose r*b = k and minimise weighted false positive and false negative areas under the S-curve; the steepness grows with r*b; verify on a labelled sample` |
| 1025 | `a61624dc` | `Row` | `Bit sampling for Hamming distance` | `pick random coordinates; p = 1 - d/dim; rho = 1/c for approximation factor c` |
| 1026 | `a218aa2b` | `Row` | `p-stable LSH (Datar et al.)` | `h(x) = floor((a.x + b)/w) with a from a p-stable distribution (Gaussian for L2, Cauchy for L1); rho about 1/c for both norms` |
| 1027 | `d8d7fff6` | `Row` | `Optimal data-independent LSH for L2` | `ball carving (Andoni-Indyk) reaches rho = 1/c**2 + o(1), which is optimal for data-independent hashing; cross-polytope LSH (Andoni et al.) attains the same exponent with a practical, fast rotation-based implementation` |
| 1028 | `682163ee` | `Row` | `Data-dependent LSH` | `Andoni-Razenshteyn: rho = 1/(2c**2 - 1) for Euclidean space, optimal for data-dependent hashing; lower bounds show no better exponent` |
| 1029 | `6a7b639a` | `Row` | `SimHash (random hyperplanes, Charikar)` | `h(x) = sign(g.x) with Gaussian g gives Pr[h(x) = h(y)] = 1 - theta(x,y)/pi for angle theta (measured 0.8843 versus 0.8836); Hamming distance between signatures estimates the angle with error O(1/sqrt(bits))` |
| 1030 | `92cfc24f` | `Row` | `Sign random projections and cosine` | `cosine = cos(pi*(1 - agreement fraction)); b bits give standard deviation about sqrt(p(1-p)/b) on the agreement` |
| 1031 | `2122853e` | `Row` | `LSH failure modes` | `too many candidates when the similarity distribution is concentrated near the threshold, heavy items collide in every band, and skewed set sizes make Jaccard LSH inefficient; diagnose with the candidate count versus true neighbours and the empirical S-curve` |
| 1032 | `d9bd5a2c` | `Row` | `Exact alternatives` | `prefix filtering (AllPairs, PPJoin) is exact for Jaccard threshold joins and often faster than LSH for high thresholds; verify candidates exactly` |
| 1033 | `15c312c0` | `Row` | `Graph-based nearest neighbour search` | `navigable small-world graphs (HNSW) give high recall in practice without worst-case guarantees; use as a candidate generator and verify exactly` |
| 1034 | `f0da5d44` | `Row` | `Sketching sets for set relations` | `Jaccard, Dice, Hamming and containment estimators from sketches determine similarity relations (tolerance relations), whose transitive closure by union-find gives approximate clusters` |


#### P11.C06 Frequency Sketches Sampling And Heavy Hitters  (leaves 1035..1056, 22 leaves)

| ord | key | kind | expression | formulas, constants and failure modes |
|---:|:---|:---|:---|:---|
| | | | **Frequency sketches** | |
| 1035 | `a91b2e11` | `Row` | `Count-min sketch` | `d rows of w counters, point query min_j count[j][h_j(x)] never underestimates; with w = ceil(e/eps) and d = ceil(ln(1/delta)) the overcount is at most eps*N with probability 1 - delta (N = total count); measured w = 272, d = 5: no estimate above the bound, max overcount 30 versus 1000` |
| 1036 | `e5e510a5` | `Row` | `Count-min refinements` | `conservative update (increment only counters equal to the current minimum) reduces overcount without breaking the one-sided guarantee; count-mean-min subtracts the expected noise for skew-free data; dyadic count-min answers range and quantile queries with log U sketches` |
| 1037 | `bb0bc31e` | `Row` | `Count-min inner product` | `min over rows of the row inner products never underestimates and is at most a.b + eps*\|\|a\|\|_1*\|\|b\|\|_1 with probability 1 - delta` |
| 1038 | `66cb597d` | `Row` | `Count sketch (Charikar-Chen-Farach-Colton)` | `each row adds a random sign s_j(x)*update at bucket h_j(x); the median over d rows of s_j(x)*count[j][h_j(x)] is unbiased with error eps*\|\|f\|\|_2 using w = O(1/eps**2) and d = O(log(1/delta)); measured w = 1199, d = 7: max error 342 against eps*\|\|f\|\|_2 = 1925 for eps = 0.05` |
| 1039 | `5cf4de5a` | `Row` | `Count-min versus count sketch` | `count-min: error eps*\|\|f\|\|_1, one-sided, better for nonnegative streams with heavy tail only through \|\|f\|\|_1; count sketch: error eps*\|\|f\|\|_2 which is much smaller for skewed distributions, supports negative updates (turnstile)` |
| 1040 | `d1fbccdb` | `Row` | `AMS second-moment sketch` | `Z = sum_i f_i*s(i) with 4-wise independent signs; Z**2 is an unbiased estimator of F2 = sum f_i**2 with variance at most 2*F2**2; median of means with O(1/eps**2 log(1/delta)) counters gives a (1 +- eps) estimate (a median of 5 means of 40 estimators gave 1.11 times F2 on a Zipf stream prefix of 5000 items)` |
| 1041 | `2ee5e03b` | `Row` | `F_p moments` | `for p > 2 the space lower bound is Omega(n**(1 - 2/p)) and optimal sketches match it (Indyk-Woodruff); p in (0,2] uses p-stable projections (Indyk)` |
| 1042 | `16697d31` | `Row` | `Misra-Gries (frequent)` | `k counters; each element undercounts by at most N/(k+1); keeps every item of frequency above N/(k+1); measured k = 50: max undercount 2806 versus N/51 = 3922` |
| 1043 | `864d7b69` | `Row` | `SpaceSaving (Metwally et al.)` | `k counters; replace the minimum counter and inherit its count plus one; overestimates by at most N/k, counters sum to N (checked: max over 861 versus N/k = 1200 for k = 50)` |
| 1044 | `860c8daf` | `Row` | `Lossy counting and sticky sampling` | `epsilon-deficient synopsis with O(1/eps log(eps*N)) entries (lossy counting) and expected O(2/eps log(1/(s*delta))) (sticky sampling)` |
| 1045 | `26cd8d48` | `Row` | `Heavy-hitter recovery` | `find all items with frequency above phi*N and none below (phi - eps)*N using count-min with a heap, or dyadic group testing with O(1/phi log U) update time` |
| 1046 | `63a4d484` | `Row` | `Quantile sketches` | `GK summary (Greenwald-Khanna) O(1/eps log(eps*N)) tuples, deterministic; KLL sketch (Karnin-Lang-Liberty) O((1/eps) log log(1/delta)) items, randomised, mergeable, optimal; t-digest gives relative accuracy at the tails without a worst-case guarantee` |
| 1047 | `36e52857` | `Row` | `L0 and distinct sampling` | `L0 sampling draws a uniform element of the support under insertions and deletions in O(log**2 n) bits; distinct sampling (Gibbons) retains a uniform sample of the distinct values for set expressions` |
| | | | **Sampling and estimation** | |
| 1048 | `0d0531fb` | `Row` | `Reservoir sampling (Algorithm R)` | `keep the first k; replace a random slot j with probability k/i for item i; every item is retained with probability k/N (measured 0.40 for k = 2, N = 5); cost O(N) random numbers` |
| 1049 | `a31103ff` | `Row` | `Skip-based reservoir (Algorithm L)` | `skip counts generated from a geometric-like law reduce random numbers to O(k(1 + log(N/k))) expected` |
| 1050 | `6b26df84` | `Row` | `Weighted reservoir (A-Res, Efraimidis-Spirakis)` | `key u**(1/w) with u uniform, keep the k largest keys; inclusion follows successive sampling proportional to weight, one pass` |
| 1051 | `4f156d1b` | `Row` | `Priority sampling (Duffield-Lund-Thorup)` | `priority q_i = w_i/u_i, keep the k+1 largest, weight estimate max(w_i, tau) with tau the (k+1)-th priority; unbiased subset sums with near-optimal variance` |
| 1052 | `e394367e` | `Row` | `Horvitz-Thompson estimator` | `for inclusion probabilities pi_i the estimator sum_(i in sample) x_i/pi_i is unbiased for the population total; variance requires joint inclusion probabilities; Poisson sampling is the simplest design` |
| 1053 | `d3004585` | `Row` | `Sampling-based distinct estimation` | `no estimator based on r sampled rows of N can achieve better than ratio error Omega(sqrt(N/r)) in the worst case (Charikar et al.); GEE = sqrt(N/r)*f1 + sum_(j>=2) f_j matches the bound (measured 5244 for true 4938 on a Zipf column with r = 4000 of 200000 rows)` |
| 1054 | `937641ff` | `Row` | `Chao1 and Good-Turing` | `Chao1 lower bound S_obs + f1**2/(2*f2) for the number of species and Good-Turing missing mass about f1/n (measured missing mass 0.200 against 0.190 for a Zipf sample of 3000); Chao1 gave 2214 against about 4900 species present, so it is only a lower bound when rare species dominate` |
| 1055 | `f2e742f2` | `Row` | `Capture-recapture (Lincoln-Petersen, Chapman)` | `N_hat = n1*n2/m and the less biased Chapman form (n1+1)(n2+1)/(m+1) - 1 for independent samples of sizes n1, n2 with m overlap (measured mean 9912 for true 10000)` |
| 1056 | `fab15923` | `Row` | `Two-sample size estimation by hashing` | `the intersection of hash-sampled subsets (keep items with hash below a threshold q) estimates the intersection size by dividing by q; unbiased with variance proportional to 1/q` |


#### P11.C07 Approximating Relations Closures And Combinatorial Counts  (leaves 1057..1078, 22 leaves)

| ord | key | kind | expression | formulas, constants and failure modes |
|---:|:---|:---|:---|:---|
| | | | **Large relations and closures** | |
| 1057 | `69dd08e7` | `Row` | `Reachability-set size estimation (Cohen)` | `assign each node a random rank in [0,1] and keep for every node the k smallest ranks among the nodes it reaches, by processing nodes in rank order with pruned traversals; the bottom-k estimator (k-1)/u_(k) gives every reachable-set size within relative error about 1/sqrt(k-2) in time O(k*m) up to logarithmic factors instead of O(n*m)` |
| 1058 | `45dc7da5` | `Row` | `All-distances sketches` | `for each node store the bottom-k ranks by distance order; size O(k log n) per node; support neighbourhood-size and closeness estimates (estimates with HIP weights have relative error about 1/sqrt(2(k-1)))` |
| 1059 | `ceee529c` | `Row` | `Reachability labels (2-hop cover, interval labelling)` | `exact reachability queries answered from per-node labels (two nodes are connected iff their label sets intersect); use when approximate reachability is not acceptable and the closure is too large to store` |
| 1060 | `9ea598f4` | `Row` | `Transitive closure by bitsets` | `for DAGs: process nodes in reverse topological order OR-ing successor bitsets, O(n*m/w); memory n**2 bits, so sketches or labelling are needed above n about 1e5` |
| 1061 | `9e17cdab` | `Row` | `Approximate transitive closure by sampling` | `sample source nodes, compute reachability by BFS, estimate the closure size as (n/s)*sum of the reached counts; relative error O(1/sqrt(s)) when reach sizes are not too skewed` |
| 1062 | `39e6bc31` | `Row` | `Equivalence closure at scale` | `exact by union-find in near-linear time (alpha(n) per operation), streaming and parallel via label propagation or connected-components algorithms; no approximation needed` |
| 1063 | `ec93be8e` | `Row` | `Approximate partitions from similarity relations` | `single-linkage clusters equal connected components of the thresholded similarity graph (transitive closure of the tolerance relation), computed by union-find over LSH candidate pairs; the chaining effect merges distinct clusters, so use complete linkage or density thresholds when clusters must be compact` |
| 1064 | `8c2c8611` | `Row` | `Fuzzy and soft relations` | `when a crisp relation is unknown, a weighted relation with max-min or sum-product composition gives graded closures (see fuzzy relation entries); thresholding by alpha-cuts returns crisp relations` |
| 1065 | `e2d8af7a` | `Row` | `Estimating relation sizes by sampling` | `for R subseteq A x B with a membership oracle, Horvitz-Thompson over uniformly sampled pairs gives \|R\| = \|A\|\|B\|*(hits/samples) with relative error sqrt((1-rho)/(rho*samples)) for density rho; fails for very sparse R (use importance sampling over rows)` |
| | | | **Counting and enumeration approximations** | |
| 1066 | `c0833a05` | `Row` | `FPRAS for linear extensions` | `the number of linear extensions e(P) is #P-complete (Brightwell-Winkler) but has a fully polynomial randomised approximation scheme by Markov chain sampling (Karzanov-Khachiyan, Dyer-Frieze-Kannan, Bubley-Dyer)` |
| 1067 | `4187f99f` | `Row` | `Counting independent sets, antichains, ideals` | `#P-complete; exact by dynamic programming over a tree decomposition in O(2**w * n) for treewidth w; approximate counting by MCMC (Glauber dynamics) mixes in polynomial time only below a degree-dependent activity threshold` |
| 1068 | `3a581b64` | `Row` | `Asymptotics for Dedekind numbers` | `for even n (Korshunov) M(n) = (1 + o(1)) 2**C(n, n/2) exp(C(n, n/2 - 1)(2**(-n/2) + n**2 2**(-n-5) - n 2**(-n-4))); ratio estimate to true value 1.0991, 1.1023, 1.0413, 0.9670 for n = 2, 4, 6, 8 (computed), matching the published 9.8, 10.2, 4.1 and -3.3 percent errors` |
| 1069 | `faa89b6a` | `Row` | `Rough bounds for Dedekind numbers` | `C(n, floor(n/2)) <= log2 M(n) <= C(n, floor(n/2))*(1 + O(log n/n)) (Kleitman-Markowsky); checked log2 M(n) = 22.900 versus C(6,3) = 20 and 137.717 versus C(9,4) = 126` |
| 1070 | `605a5503` | `Row` | `Asymptotics for the number of posets` | `Kleitman-Rothschild: almost all posets have three levels, log2(number of labelled posets) = n**2/4 + 3n/2 + o(n); a random poset sampler uses the 3-layer model` |
| 1071 | `ce5e1db9` | `Row` | `Bell numbers (Dobinski, saddle point)` | `B(n) = (1/e) sum_k k**n/k!, with the saddle at k = W(n) (Lambert); Lovasz form B(n) ~ (1/sqrt(n))(n/W(n))**(n+1/2) exp(n/W(n) - n - 1) (ratio of approximation to true value 1.28, 1.22, 1.19 at n = 10, 20, 30, converging slowly); ln B(n)/n = ln n - ln ln n - 1 + o(1); use Dobinski summation for exact values` |
| 1072 | `c5784601` | `Row` | `Stirling numbers of the second kind` | `S(n,k) ~ k**n/k! for n >> k (ratio 0.99998 at (30,3), 0.99934 at (40,5), 0.99735 at (60,8)); uniform asymptotics in k via saddle point of (e**x - 1)**k/k!` |
| 1073 | `9eea5258` | `Row` | `Counting functions with properties` | `surjections n!*S(m,n) ~ n**m for m >> n log n; the probability that a random function [m] -> [n] is injective is prod (1 - i/n) ~ exp(-m**2/(2n)) (birthday bound)` |
| 1074 | `0bcb054f` | `Row` | `Birthday and occupancy bounds` | `the probability that m random hash values in a range of size M all differ is about exp(-m(m-1)/(2M)); expected collisions about m**2/(2M) (measured 11.92 predicted for m = 5000, M = 2**20)` |
| 1075 | `bd1da120` | `Row` | `Coupon collector and occupancy` | `the expected number of draws to see all n coupons is n*H(n) ~ n ln n + 0.5772*n; the number of empty bins after m throws into n bins is about n*exp(-m/n)` |
| 1076 | `0889da7c` | `Row` | `Monte Carlo counting of subsets` | `sample proportion estimators with Chernoff bounds need O(1/(rho*eps**2) log(1/delta)) samples for density rho, so exponentially small densities need importance sampling or MCMC (Jerrum-Valiant-Vazirani self-reducibility)` |
| 1077 | `720096e7` | `Row` | `Estimating the number of equivalence classes` | `the number of classes of a large population is a species estimation problem (Chao1, GEE); the Bell number gives only the count of possible structures` |
| 1078 | `182f2f90` | `Row` | `Probabilistic method for existence` | `when no explicit set, function or order with a property is known, random constructions with expected value bounds prove existence (see combinatorics M03); derandomisation by conditional expectations gives a deterministic algorithm` |


#### P11.C08 Certification Diagnostics And Failure Analysis  (leaves 1079..1095, 17 leaves)

| ord | key | kind | expression | procedure and guarantee |
|---:|:---|:---|:---|:---|
| | | | **Error control and validation** | |
| 1079 | `0f660253` | `Row` | `Measuring a false positive rate` | `test with q keys known to be absent; the estimate p_hat = fp/q has binomial standard error sqrt(p(1-p)/q); for zero observed false positives the 95 percent upper bound is 3/q (rule of three); use q at least 100/p for 10 percent relative error` |
| 1080 | `13a667f5` | `Row` | `Confidence amplification` | `median of d independent copies turns a constant success probability 2/3 into 1 - exp(-d/18) (Chernoff); mean of k copies reduces variance by k; median of means combines both` |
| 1081 | `639e24c4` | `Row` | `Multiplicative Chernoff bounds for sketches` | `for a sum of independent 0/1 variables with mean mu: Pr[X >= (1+eps)mu] <= exp(-eps**2*mu/3) and Pr[X <= (1-eps)mu] <= exp(-eps**2*mu/2); used to size MinHash k and HyperLogLog registers` |
| 1082 | `3c34df14` | `Row` | `Hoeffding bound for MinHash` | `Pr[\|J_hat - J\| >= eps] <= 2*exp(-2*k*eps**2); k = ln(2/delta)/(2*eps**2) hash functions give additive error eps with probability 1 - delta (k = 1060 for eps = 0.05 and delta = 0.01); the variance J(1-J)/k needs fewer for J away from 1/2` |
| 1083 | `7ea8fe22` | `Row` | `Hash quality test` | `chi-square test of bucket counts on the real key distribution, avalanche test of the mixer, and comparison of the measured fill of a filter with the predicted 1 - exp(-k*n/m)` |
| 1084 | `a616f644` | `Row` | `Two-method comparison` | `run the sketch and an exact computation on a random sample or a prefix of the data; check that the observed relative error is within 2 to 3 times the theoretical standard error across many seeds` |
| 1085 | `23a20841` | `Row` | `Seed variation test` | `rerun with several hash seeds; the spread of the estimates must match 1.04/sqrt(m) for HyperLogLog, 1/sqrt(k-2) for KMV and sqrt(J(1-J)/k) for MinHash; a larger spread signals a weak hash or dependent hash functions` |
| 1086 | `ee19fb58` | `Row` | `Sanity monitors` | `HyperLogLog register histogram (should follow the geometric law), maximum register (about log2(n/m) + 1), fraction of zero registers (cross-check against linear counting); Bloom fill fraction (about 1/2 at design load)` |
| 1087 | `e2c040be` | `Row` | `Merge consistency tests` | `merge of sketches of A and B must equal the sketch of A union B exactly for Bloom, HyperLogLog, count-min, KMV and MinHash (checked for Bloom OR, HyperLogLog max and Bloom intersection superset)` |
| 1088 | `b583615f` | `Row` | `Failure and fallback rules` | `if a static filter construction fails retry with a new seed (bounded retries then add capacity); if a cuckoo insertion fails resize or keep a stash; if a Bloom filter saturates rebuild from the key set` |
| 1089 | `8b8e41ad` | `Row` | `Reproducibility` | `serialise m, k, hash function identifier, seed and version with the sketch; sketches from different libraries or seeds are not mergeable even with the same parameters` |
| | | | **Adversarial and robustness issues** | |
| 1090 | `7b60c74a` | `Row` | `Adaptive adversaries` | `classical sketches and filters give guarantees only for oblivious inputs; adversarial streams adapted to previous answers can force large errors; robust constructions use sketch switching or differential-privacy tricks (Ben-Eliezer et al., Hassidim et al.) at a polylogarithmic or square-root cost` |
| 1091 | `183144e1` | `Row` | `Hash flooding` | `chained or open-addressing hash sets degrade to O(n) with colliding keys; defend with keyed hashes (SipHash) or randomised universal families` |
| 1092 | `d90f48d2` | `Row` | `Heavy tails in count-min` | `rows share counters with heavy items, so low-frequency queries have error eps*N even when their true frequency is tiny; count sketch or heavy-hitter separation (store top items exactly) reduces this` |
| 1093 | `e2d4f046` | `Row` | `Cardinality skew in MinHash` | `tiny sets give high-variance Jaccard estimates; use exact small-set handling below a threshold and sketches only above it` |
| 1094 | `4b9cf69a` | `Row` | `Small-range and sparse cases` | `for n < m all sketches degrade or are biased (HyperLogLog needs linear counting, KMV with fewer than k items is exact); implement the exact regime explicitly` |
| 1095 | `acd95c18` | `Row` | `Overflow and counter saturation` | `4-bit counters, 8-bit counters in count-min, and 6-bit HyperLogLog registers need saturating arithmetic; document the saturation behaviour and monitor it` |


#### P11.C09 Substitute Representations And Related Catalogs  (leaves 1096..1103, 8 leaves)

| ord | key | kind | expression | recommended substitute |
|---:|:---|:---|:---|:---|
| | | | **Pointers to sibling catalogs** | |
| 1096 | `29fb8621` | `Row` | `Approximating a function over a continuous domain` | `polynomial, rational, spline, kernel or neural approximation: see the functional-approx catalog (math/functional-approx); here the function is discrete and a lookup table, minimal perfect hash or learned index replaces it` |
| 1097 | `2e17ca70` | `Row` | `Counting identities and exact combinatorial numbers` | `Stirling, Bell, inclusion-exclusion, Burnside and Polya: see combinatorics M03; this catalog keeps only the relation-theoretic meanings` |
| 1098 | `af0e12dd` | `Row` | `Boolean functions, circuits and decision diagrams` | `monotone Boolean function counts and BDD structure: see boolean algebra M06; Dedekind numbers appear here only as counts of antichains` |
| 1099 | `6aa116c4` | `Row` | `Logical foundations behind choice and compactness` | `see logic and proof M01 for compactness, completeness and model-theoretic ultraproduct statements` |
| 1100 | `2a7b0dcb` | `Row` | `Graph algorithms behind closures, matchings and Dilworth` | `see graph theory M04 and discrete optimization M15 (bipartite matching gives minimum chain covers)` |
| 1101 | `e18d0f6f` | `Row` | `Hash and probabilistic algorithms` | `analysis of expected costs: see discrete probability M08 and algorithm complexity M12` |
| 1102 | `6fc30dc0` | `Row` | `Finite-field and coding views of filters` | `xor and ribbon filters as linear systems over GF(2): see discrete linear algebra M14 and coding theory M11` |
| 1103 | `5d4a9ef4` | `Row` | `Recurrence solving for counts` | `exact counting sequences as recurrences and generating functions: see recurrences and generating functions M09` |


# 17. REGENERATION
Rebuild `.vsets` from `sets-relations-functions.md` whenever the embedded SHA-256 (§16.3) changes.
