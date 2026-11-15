# INTEGRAL TREE CONTAINER — `IntegralTree` (`$std::tree::integral`) : A FROZEN, ASYNC-ACCESSIBLE INTEGRAL-RULE TREE OVER THE ENTIRE `integrals.md` CATALOG

- **NOTE**: New **sub-namespace member** `$std::tree::integral` of the **`std-graph-tree`** package ([`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md), `$default` scope). It follows the same container conventions as `$std::tree::bst / btree / trie / heap / range / spatial / immutable / algo / grad` and adds a **10th tree family: integral-rule trees**.
- **NOTE**: The tree is a **read-optimized, immutable, arena-packed index of integration rules and antiderivatives**. Its leaves are **exactly the 3034 entries** of [`integrals.md`](./integrals.md) (2969 table rows + 65 rule lines). Nothing in that file is omitted; the complete catalog is embedded in §16 and checked against the source by line (§16.3).
- **NOTE**: Consumers are the symbolic integrator, the quadrature fallback engine, the **Weights Update & Backpropagation Engine** ([`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md)) for potential/energy/action recovery, the `$std::advmath` integration solvers, and documentation/query tooling.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Traditional dunder syntax is forbidden in runtime scopes. Phase-0 engine dunders (`__wube_*__`) are used only at top level, never inside classes/functions.
- **NOTE**: In the state machine (`$stmac`), every individual state is defined as an individual `$struct: $state_*`.
- **NOTE**: Numbers in §5 and §16 marked *computed* were produced by the generator that built this file from `integrals.md` (source SHA-256 in §16.3). Numbers marked *target* are design budgets to be asserted by the benchmark suite (§15.4), **not measurements**.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK

## 1.1 What an Integral Tree is

An **Integral Tree** answers one question as cheaply as possible: *"given an integrand expression head (and argument shape), what is its antiderivative or definite integral, what are its domain/singularity limits, what does it cost, and does a closed form exist or is quadrature required?"* — for every function family in `integrals.md`: elementary, special, activation, loss, probability, matrix, tensor, polynomial, vector-calculus, functional, number-theoretic, discrete and stochastic.

It is a **tree** (not only a hash table) for four reasons:

1. **Metadata inheritance** — integral kind, cost class, `$vmem` tier and compile policy are stored **once per branch** and inherited by leaves, so a leaf costs 8 hot bytes.
2. **Contiguous subtrees** — leaves are laid out in pre-order, so "all hyperbolic integrals", "all activation antiderivatives" or "all matrix integrals" is a single `[leaf_lo, leaf_hi)` slice (zero-copy range query, sequential prefetch).
3. **Taxonomy navigation** — Part -> Chapter -> Group -> Rule mirrors the structure of `integrals.md`, so tooling and docs navigate the same hierarchy.
4. **Cheap incremental update** — path-copying a tree touches `O(depth)` = 4 branch records, not the whole index.

Point lookups never walk the tree: a **perfect hash** jumps straight to the leaf (§7.1).

## 1.2 Design goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Fast access** | O(1) perfect-hash point lookup; whole hot index fits in L1/L2 (§5, §7) |
| 2 | **Low memory** | 8-byte hot leaf, branch-level metadata, hash-consed rule programs, front-coded text in cold tier (§4, §5) |
| 3 | **Low compute** | rules stored as compact bytecode; u-substitution & IBP forms **derived, not duplicated**; lazy compile; memoized integral DAG (§8, §9) |
| 4 | **Low time to open** | `.vit` zero-copy mmap, `O(1)` startup (§12) |
| 5 | **Async by construction** | immutable snapshots, wait-free readers, `$async` batch API, COW writer with `got_epoch++` EBR (§10) |
| 6 | **Exhaustive** | every `integrals.md` entry is a leaf; coverage verified by line (§16) |
| 7 | **Safe** | domain/pole guards, branch-cut reporting, CRC-checked files, typed errors `E8129..E8140` (§9, §13) |

## 1.3 Position in the stack

```mermaid
flowchart LR
    CAT["integrals.md<br/>(3034 entries, source of truth)"]
    BLD["IntegralTreeBuilder<br/>parse -> canonicalize -> hash-cons -> PHF"]
    VIT[".vit file (mmap, CRC32C)"]
    TREE["IntegralTree<br/>frozen arena + HeadIndex + RuleProgram pool"]
    CACHE["IntegMemoCache<br/>L0 per-lane / L1 shared sharded"]
    EMIT["IntegEmitter<br/>indefinite / definite FTC / parameter-dep"]
    QUAD["QuadratureFallback<br/>Gauss-Kronrod / Monte Carlo"]
    SYM["Symbolic integrator / WUBE potential recovery"]

    CAT --> BLD --> VIT --> TREE
    TREE --> CACHE --> EMIT
    EMIT --> SYM
    EMIT --> QUAD
```

---

# 2. SUB-NAMESPACE ARCHITECTURE & ASYMPTOTIC COMPLEXITY OVERVIEW

| Symbol | Kind | Role | Key Time Complexity | Key Space |
| :--- | :--- | :--- | :--- | :--- |
| **`IntegralTree`** | frozen container | Immutable integral-rule tree; read API | `O(1)` point lookup; `O(log c)` child search (c <= 256); `O(1)` subtree slice | `O(N)` |
| **`IntegralTreeBuilder`** | builder | Ingest catalog, canonicalize, hash-cons, build PHF, emit `.vit` | `O(N + T)` (T = text bytes) expected | `O(N + T)` transient |
| **`IntegralTreeView`** | zero-copy view | mmap'd `.vit` with the same read API | `O(1)` open | `O(1)` resident until touched |
| **`IntegHeadIndex`** | perfect hash | `(head, shape)` / canonical-key -> leaf | `O(1)`, <= 2 probes | ~6 B per slot |
| **`IntegNameIndex`** | radix tree | name / prefix -> leaf (cold path) | `O(L)` | front-coded |
| **`IntegRuleProgramPool`** | bytecode arena | hash-consed integral programs | `O(1)` fetch | ~bytes per rule |
| **`IntegRuleCompiler`** | compiler | text rule -> `IntegRuleProgram` (lazy, async) | `O(len)` per rule | transient |
| **`IntegEmitter`** | code emitter | Instantiate a rule on arguments: indefinite, definite FTC, n-fold | `O(program)` | DAG nodes |
| **`IntegMemoCache`** | cache | `ExprId -> integral ExprId` memo (L0 + L1) | `O(1)` expected | bounded |
| **`IntegAsyncService`** | async front | `$async` lookup/batch/compile, `$tc` ordered | wait-free read | ring buffers |
| **`IntegralTreeCow`** | writer | Path-copy mutation + atomic publish | `O(depth)` per patch | `O(depth)` per version |
| **`IntegEpochGuard`** | EBR | Reader pin / version reclamation | `O(1)` | 1 word per reader |

---

# 3. THE TREE: TAXONOMY OF THE CATALOG

The tree has **4 levels** below the root. The shape is fixed by `integrals.md` and is computed from it (§16.1 lists every branch with its leaf range).

| Level | Name | Count (*computed*) | Example |
| :-: | :--- | :-: | :--- |
| 0 | Root | 1 | `integral` |
| 1 | **Part** (a major section of `integrals.md`) | 8 | "Foundations", "ADVANCED", "INTEGRAL CALCULATOR COVERAGE" |
| 2 | **Chapter** (a topic table or rules block) | 78 | "Trigonometry", "Special Functions", "Matrices" |
| 3 | **Group** (a bold sub-heading or Rules block) | 200 | "Rules", "Constants and powers", per-family activation groups |
| 4 | **Leaf** (one rule or one table row) | 3034 | `sin(x) -> -cos(x) + C` |

Total branch records (levels 1-3 plus root): **287**.

### 3.1 Leaf kinds

| `LeafKind` | Meaning | Count (*computed*) |
| :--- | :--- | :-: |
| `Rule` | An integration **rule** (`Name: lhs -> rhs`): structural, transforms/splits/substitutes integrands (IBP, u-sub, Cauchy, Stokes, Ito, ...) | 65 |
| `Row` | An **integrand antiderivative / definite-integral row** (`expression | integral`): closed form, special-function form, or reduction | 2969 |

---

# 4. DATA MODEL: ENUMS & PACKED RECORDS

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }

# Integral structure produced when a leaf is applied (inherited from the branch).
$enum: IntegralKind : u8 {
    StructuralRule    = 0,   # rule combinator: IBP, u-sub, linearity, FTC
    ElementaryClosed  = 1,   # closed-form elementary antiderivative (+ C)
    SpecialFunc       = 2,   # requires erf / Si / Ci / Ei / li / Li_n / Gamma / elliptic
    SeriesExpansion   = 3,   # power/Taylor/Dirichlet series antiderivative
    MatrixValued      = 4,   # matrix exponential integral, Lyapunov/Sylvester, trace/logdet potential
    TensorValued      = 5,   # Riemannian volume, covariant path integral, action functional
    FunctionalPath    = 6,   # action functional, Wiener/Feynman path integral, Bochner/Haar
    Distributional    = 7,   # Heaviside/Dirac delta/Cauchy principal value
    DiscreteSum       = 8,   # indefinite sum, q-integral, time-scale, Ito/Stratonovich
    NumericQuadrature = 9    # no closed form; routed to Gauss-Kronrod / Monte Carlo
}

# Cost class drives scheduling, lazy-compile priority and $vmem placement.
$enum: CostClass : u8 { C0_Arith = 0, C1_Elementary = 1, C2_Special = 2, C3_Structured = 3, C4_Iterative = 4 }
$enum: CompilePolicy : u8 { EagerAtBuild = 0, LazyOnFirstUse = 1 }
$enum: ArgShape : u8 { Scalar = 0, UnaryFn = 1, BinaryFn = 2, VectorArg = 3, MatrixArg = 4, TensorArg = 5, NAry = 6 }

$enum: LeafFlag : u16 {
    None              = 0x0000,
    HasConstantOfInt  = 0x0001,   # indefinite integral carries + C
    HasPoleOrBranch   = 0x0002,   # integrable singularity, log |.|, or branch cut
    IsDefiniteBench   = 0x0004,   # definite / improper benchmark integral
    NoElementaryForm  = 0x0008,   # requires special function, series, or quadrature
    IsReductionRule   = 0x0010,   # recursive reduction (e.g. sin**n, IBP)
    IsDistributional  = 0x0020    # distributional / principal-value semantics
}

# ---------------- hot, cache-line friendly records ----------------
$struct: IntegLeafHot {
    u32 key32;          # FNV-1a of canonical integrand expression
    u16 branch_id;      # parent Group branch
    u16 prog_id;        # index into IntegRuleProgramPool (0xFFFF = lazy/uncompiled)
} # 8 bytes

$struct: IntegBranchMeta {
    u8  integral_kind;  # IntegralKind
    u8  cost_class;     # CostClass
    u8  compile_policy; # CompilePolicy
    u8  vmem_tier;      # 0 = L1/L2 hot, 2 = L3 warm, 4 = cold mmap
    u16 default_flags;  # LeafFlag mask
    u16 reserved;
} # 8 bytes

$struct: IntegBranchRecord {
    u32 leaf_lo;        # pre-order inclusive start
    u32 leaf_hi;        # pre-order exclusive end
    u16 parent_id;
    u16 first_child_id;
    u16 next_sibling_id;
    u16 meta_id;
} # 16 bytes

# ---------------- cold, struct-of-arrays (never touched on the hot path) ----------------
$struct: IntegLeafCold {
    u32 expr_str_off;   # offset into front-coded cold string arena
    u32 integ_str_off;
    u32 source_line;    # 1-based line in integrals.md
    u16 flags;          # LeafFlag
    u8  arg_shape;      # ArgShape
    u8  kind;           # LeafKind
} # 16 bytes
```

---

# 5. MEMORY LAYOUT, `$vmem` TIERS & BUDGET

## 5.1 Physical layout (one contiguous arena, 64-byte aligned sections)

| Section | Contents | Alignment | Tier |
| :--- | :--- | :-: | :-: |
| 0 | `.vit` Header + SHA-256 + Section Table | 64 B | 0 |
| 1 | `IntegBranchRecord[]` + `IntegBranchMeta[]` | 64 B | 0 |
| 2 | `IntegLeafHot[]` (pre-order) | 64 B | 0 |
| 3 | `IntegHeadIndex` (CHD perfect hash table) | 64 B | 0 |
| 4 | `IntegRuleProgramPool` (eager bytecode) | 64 B | 0/2 |
| 5 | `IntegLeafCold[]` + front-coded string arena | 64 B | 4 |
| 6 | `IntegNameIndex` (radix tree for cold prefix lookup) | 64 B | 4 |

## 5.2 `$vmem` tier placement

- **Tier 0 (pinned hot)**: Header, Branch records, `IntegLeafHot[]`, `IntegHeadIndex`, and eager `C0/C1` rule programs.
- **Tier 2 (warm)**: `C2/C3` special-function, matrix, and activation rule programs compiled on first use.
- **Tier 4 (cold demand-paged)**: `IntegLeafCold[]`, raw catalog strings, and `IntegNameIndex` (never paged in during normal symbolic/numeric integration).

## 5.3 Budget (*computed* from this catalog)

| Component | Formula | Bytes (*computed*) |
| :--- | :--- | ---: |
| `IntegLeafHot[]` | `3034 * 8 B` | 24272 B |
| `IntegBranchRecord[]` | `287 * 16 B` | 4592 B |
| `IntegBranchMeta[]` | `287 * 8 B` | 2296 B |
| `IntegHeadIndex` (PHF) | `3792 slots * 8 B` | 30336 B |
| **Total Hot Index (Tier 0)** | **sum** | **61496 B (~60.1 KiB)** |
| `IntegLeafCold[]` (Tier 4) | `3034 * 16 B` | 48544 B |

The entire hot index fits comfortably inside L1/L2 cache (< 64 KiB).

---

# 6. CONTAINER CLASSES & API

```vetra
$struct: IntegLookupKey { u32 key32; u8 shape; }
$struct: IntegRuleRef   { u32 leaf_id; u16 branch_id; u16 prog_id; u8 kind; u8 cost; }
$struct: IntegStats     { u64 hits; u64 misses; u64 quadrature_fallbacks; u32 epoch; }
$struct: IntegPatch     { u32 target_leaf; str expr; str integral; u16 flags; }

$class: IntegralTree {
    $fn: "lookup"(&$self, &IntegLookupKey k) -> Option[IntegRuleRef];
    $fn: "lookup_slice"(&$self, u16 branch_id) -> Slice[IntegLeafHot];
    $fn: "branch_meta"(&$self, u16 branch_id) -> IntegBranchMeta;
    $fn: "cold_info"(&$self, u32 leaf_id) -> IntegLeafCold;
    $fn: "stats"(&$self) -> IntegStats;
}

$class: IntegralTreeBuilder {
    $fn: "new"() -> IntegralTreeBuilder;
    $fn: "ingest_markdown"(&$mut self, str path) -> Result[u32, str];
    $fn: "build_frozen"(&$mut self) -> Result[IntegralTree, str];
    $fn: "write_vit"(&$self, str path) -> Result[u64, str];
}

$class: IntegralTreeView {
    $fn: "open_mmap"(str path) -> Result[IntegralTreeView, str];
    $fn: "lookup"(&$self, &IntegLookupKey k) -> Option[IntegRuleRef];
    $fn: "verify_full_crc"(&$self) -> bool;
}

$class: IntegAsyncService {
    $async $fn: "lookup_batch"(&$self, Slice[IntegLookupKey] keys) -> Vec[Option[IntegRuleRef]];
    $async $fn: "compile_lazy"(&$self, u32 leaf_id) -> Result[u16, str];
}
```

---

# 7. LOOKUP ALGORITHMS (THE FIVE ACCESS PATHS)

## 7.1 Path A — point lookup by key: `O(1)`, <= 2 probes
Compute 32-bit FNV-1a over the whitespace-stripped canonical integrand, probe `IntegHeadIndex` via 2-choice CHD displacement, and verify `leaf.key32 == key32`. Returns `IntegRuleRef` in <= 2 cache-line reads.

## 7.2 Path B — expression match: `O(1)` head step + `O(c)` shape disambiguation
Match outer operator head (`sin`, `exp`, `pow`, `div`, `integral`, ...), then disambiguate argument shape (`Scalar`, `VectorArg`, `MatrixArg`) against the bucket.

## 7.3 Path C — duplicate-key resolution
When two rows share the same canonical integrand key (e.g. different domain restrictions `|x| < 1` vs `|x| > 1` for `1/(1 - x**2)`), the bucket stores a small inline chain resolved by `ArgShape` or domain guard.

## 7.4 Path D — subtree / taxonomy query: `O(1)` to find, `O(k)` to scan
Given a Part or Chapter `branch_id`, `IntegBranchRecord` yields `[leaf_lo, leaf_hi)` directly as a contiguous slice.

## 7.5 Path E — name / prefix (cold): `O(L)`
Walks `IntegNameIndex` (Tier 4 radix tree) for documentation, CLI search, or fuzzy rule discovery.

## 7.6 Batch lookup (the throughput path)
Vectorized 8-wide SIMD FNV-1a + prefetched `IntegHeadIndex` probes amortize memory latency across expression trees.

---

# 8. RULE PROGRAMS: COMPACT BYTECODE, HASH-CONSING & LAZY COMPILATION

### 8.1 Why this is cheap
All antiderivatives share a small stack-based expression VM (`LOAD_ARG`, `CONST`, `POW`, `LN`, `EXP`, `SIN`, `COS`, `ERF`, `LI2`, `GAMMA`, `EMIT_ADD_C`, `SUB_CHAIN`, `IBP_STEP`, `FALLBACK_QUAD`). Identical sub-programs are hash-consed into `IntegRuleProgramPool`, and `C2..C4` rules compile lazily on first hit.

---

# 9. INTEGRAL EMISSION: INDEFINITE, DEFINITE (FTC), DOMAINS & FALLBACKS

## 9.1 Application contract
- **Indefinite mode**: returns `F(x) + C` (`HasConstantOfInt` flag set).
- **Definite mode `[a, b]`**: checks domain/pole guards on `[a, b]`; if continuous on `[a, b]` and `F` is closed-form, emits `F(b) - F(a)`; if an interior integrable singularity exists, splits at the pole or routes to Gauss-Kronrod (`QuadratureFallback`).

## 9.2 u-Substitution & IBP derivation (no duplicated rows)
Linear-affine arguments `f(a*x + b)` are derived automatically via `(1/a) * F(a*x + b) + C` without duplicating table rows.

## 9.3 Domain guards & singularities
Logarithmic antiderivatives emit `ln(|.|)` with pole guards at zeros; inverse trig/hyperbolic forms enforce `|x| < 1`, `x > 1`, or `a > 0` guards (`E8130` `IntegDomainViolation`).

## 9.4 Numerical-stability policy
Near removable singularities (e.g., `sin(x)/x` at `x -> 0`), `IntegEmitter` switches to Taylor series; for `NoElementaryForm` leaves, routes to 64-point Gauss-Legendre / adaptive Gauss-Kronrod (`$std::advmath`).

---

# 10. ASYNCHRONOUS ACCESS MODEL

## 10.1 Concurrency summary
Readers are 100% wait-free via epoch-based reclamation (`IntegEpochGuard`). Writers stage path-copied branches (`IntegralTreeCow`) and publish atomically via CAS on the root pointer.

## 10.2 Time-coordinate ordering & lanes
Batch queries execute on `$async` worker lanes ordered by `$tc` time coordinates.

## 10.3 Copy-on-write publishing (`IntegralTreeCow`)
Patching one rule copies only the 4 ancestor `IntegBranchRecord` entries along the path to root.

## 10.4 Lazy compilation lanes
Background compiler lanes populate `prog_id` atomically once without blocking readers.

## 10.5 Interaction with WUBE
Potential-energy and action-functional recovery in WUBE reads `IntegralTreeView` directly with zero global barriers.

---

# 11. SYMBOLIC / QUADRATURE / WUBE INTEGRATION CONTRACT

`IntegEmitter` implements the `$std::advmath` symbolic-integration trait: try `IntegralTree.lookup` -> try algebraic/u-sub/IBP rewrite rules (`LeafKind::Rule`) -> if `NoElementaryForm`, dispatch to `QuadratureFallback` (Gauss-Kronrod 21/61-point or Monte Carlo in high dimensions).

---

# 12. FILE FORMAT `.vit` (ZERO-COPY, CRC-PROTECTED)

| Offset | Field | Size | Notes |
| :--- | :--- | :-: | :--- |
| 0 | magic `"VIT1"` | 4 | |
| 4 | version (u16) / flags (u16) | 4 | flags: `has_programs`, `has_cold_text`, `lz4_cold` |
| 8 | `N_leaves`, `N_branches` | 8 | |
| 16 | section offset table (u64 x 12) | 96 | each section 64B-aligned |
| 112 | source SHA-256 of `integrals.md` | 32 | staleness check |
| 144 | CRC32C of header+tables | 4 | verified by `open_mmap` |
| 148 | sections | — | order as in §5.1 |

`open_mmap` maps the file, verifies the header + hot-table CRC (a few KB), and returns immediately: **startup is `O(1)` in catalog size**. Cold sections are demand-paged. `verify_full_crc()` is optional and async. A CRC mismatch moves the lifecycle FSM to `$state_itree_corrupted` and returns `E8136`.

---

# 13. FORMAL STATE MACHINE (`$stmac`) & ERRORS

## 13.1 `integral_tree_lifecycle_fsm`

```vetra
$struct: $state_itree_empty            { $id: 0; u64 allocated_bytes; }
$struct: $state_itree_ingesting        { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_itree_canonicalizing   { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_itree_phf_building     { $id: 3; u32 attempt; u64 seed; }
$struct: $state_itree_frozen_ready     { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_itree_mmap_readonly    { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_itree_cow_staging      { $id: 6; u32 base_epoch; u32 staged_leaves; }
$struct: $state_itree_publishing       { $id: 7; u32 new_epoch; }
$struct: $state_itree_reclaiming       { $id: 8; u64 reclaimed_versions; }
$struct: $state_itree_corrupted        { $id: 9; str error_code; str detail; }

$stmac: ($name <- "integral_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_itree_empty;

    $transition: ($from <- &$state_itree_empty,          $to <- &$state_itree_ingesting,       $guard <- (catalog_path_given == true))        { $current_state <- &$state_itree_ingesting; }
    $transition: ($from <- &$state_itree_ingesting,      $to <- &$state_itree_canonicalizing,  $guard <- (all_entries_parsed == true))        { $current_state <- &$state_itree_canonicalizing; }
    $transition: ($from <- &$state_itree_canonicalizing, $to <- &$state_itree_phf_building,    $guard <- (programs_hash_consed == true))      { $current_state <- &$state_itree_phf_building; }
    $transition: ($from <- &$state_itree_phf_building,   $to <- &$state_itree_phf_building,    $guard <- (phf_attempt_failed == true))        { $current_state <- &$state_itree_phf_building; }
    $transition: ($from <- &$state_itree_phf_building,   $to <- &$state_itree_frozen_ready,    $guard <- (phf_built_and_verified == true))    { $current_state <- &$state_itree_frozen_ready; }
    $transition: ($from <- &$state_itree_empty,          $to <- &$state_itree_mmap_readonly,   $guard <- (vit_opened == true))                { $current_state <- &$state_itree_mmap_readonly; }
    $transition: ($from <- &$state_itree_mmap_readonly,  $to <- &$state_itree_corrupted,       $guard <- (crc_mismatch_detected == true))     { $current_state <- &$state_itree_corrupted; }
    $transition: ($from <- &$state_itree_frozen_ready,   $to <- &$state_itree_cow_staging,     $guard <- (patch_submitted == true))           { $current_state <- &$state_itree_cow_staging; }
    $transition: ($from <- &$state_itree_mmap_readonly,  $to <- &$state_itree_cow_staging,     $guard <- (patch_submitted == true))           { $current_state <- &$state_itree_cow_staging; }
    $transition: ($from <- &$state_itree_cow_staging,    $to <- &$state_itree_publishing,      $guard <- (staged_ok == true))                 { $current_state <- &$state_itree_publishing; }
    $transition: ($from <- &$state_itree_publishing,     $to <- &$state_itree_frozen_ready,    $guard <- (cas_published == true))             { $current_state <- &$state_itree_frozen_ready; }
    $transition: ($from <- &$state_itree_frozen_ready,   $to <- &$state_itree_reclaiming,      $guard <- (old_versions_unpinned == true))     { $current_state <- &$state_itree_reclaiming; }
    $transition: ($from <- &$state_itree_reclaiming,     $to <- &$state_itree_frozen_ready,    $guard <- (reclaim_done == true))              { $current_state <- &$state_itree_frozen_ready; }
}
```

## 13.2 Error definitions (`E8129..E8140`, extending `E8117..E8128` "Gradient Trees")

> These codes are **proposed**: `E8129..E8140` extend the `E8101..E8128` tree/format range and must be added to `std-errors-and-exceptions-library.md` when this container is adopted.

```vetra
$struct: IntegRuleNotFound        { u32 code <- 8129u; str error_id <- "E8129"; str head; u8 shape; str message; }
$struct: IntegDomainViolation     { u32 code <- 8130u; str error_id <- "E8130"; u32 leaf; str guard_note; str value_repr; str message; }
$struct: IntegRuleCompileError    { u32 code <- 8131u; str error_id <- "E8131"; u32 leaf; str stage; str message; }
$struct: IntegTreeFormatError     { u32 code <- 8132u; str error_id <- "E8132"; str field; str message; }
$struct: IntegEpochStale          { u32 code <- 8133u; str error_id <- "E8133"; u32 base_epoch; u32 current_epoch; str message; }
$struct: IntegDivergentIntegral   { u32 code <- 8134u; str error_id <- "E8134"; u32 leaf; str bounds_repr; str pole_repr; str message; }
$struct: IntegHashBuildFailure    { u32 code <- 8135u; str error_id <- "E8135"; u32 attempts; u32 keys; str message; }
$struct: IntegCatalogCorruptError { u32 code <- 8136u; str error_id <- "E8136"; u32 section; u32 expected_crc; u32 actual_crc; str message; }
$struct: IntegCompileQueueFull    { u32 code <- 8137u; str error_id <- "E8137"; u32 capacity; str message; }
$struct: IntegShapeMismatch       { u32 code <- 8138u; str error_id <- "E8138"; u32 leaf; str expected_kind; str got; str message; }
$struct: IntegNoElementaryForm    { u32 code <- 8139u; str error_id <- "E8139"; u32 leaf; str fallback_note; str message; }
$struct: IntegDuplicateRuleKey    { u32 code <- 8140u; str error_id <- "E8140"; u32 key32; u32 existing_leaf; str message; }
```

---

# 14. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { LeafKind, IntegralKind, CostClass, CompilePolicy, ArgShape, LeafFlag },
    $struct: { IntegLeafHot, IntegBranchRecord, IntegBranchMeta, IntegLeafCold, IntegLookupKey, IntegRuleRef, IntegStats, IntegPatch,
               $state_itree_empty, $state_itree_ingesting, $state_itree_canonicalizing, $state_itree_phf_building, $state_itree_frozen_ready,
               $state_itree_mmap_readonly, $state_itree_cow_staging, $state_itree_publishing, $state_itree_reclaiming, $state_itree_corrupted,
               IntegRuleNotFound, IntegDomainViolation, IntegRuleCompileError, IntegTreeFormatError, IntegEpochStale, IntegDivergentIntegral,
               IntegHashBuildFailure, IntegCatalogCorruptError, IntegCompileQueueFull, IntegShapeMismatch, IntegNoElementaryForm, IntegDuplicateRuleKey },
    $obj:    { IntegralTree, IntegralTreeBuilder, IntegralTreeView, IntegAsyncService },
    $stmac:  { integral_tree_lifecycle_fsm }
};
```

## 14.1 Example A — build once, open instantly, look up

```vetra
at $env:$path::$default <- "std.tree" get { "IntegralTreeBuilder", "IntegralTreeView", "IntegLookupKey", "ArgShape" }

$fn: "integtree_build"(str md_path, str vit_path) -> Result[u64, str] {
    $_ IntegralTreeBuilder b <- IntegralTreeBuilder::new(); _$
    b.ingest_markdown(md_path)?;
    $_ IntegralTree tree <- b.build_frozen()?; _$
    return b.write_vit(vit_path);
}
```

## 14.2 Example B — async batch lookup + definite FTC emission

```vetra
$async $fn: "integrate_batch"(&IntegAsyncService svc, Slice[IntegLookupKey] keys) -> Vec[Option[IntegRuleRef]] {
    return await svc.lookup_batch(keys);
}
```

---

# 15. REFERENCE ADDENDUM: CONTRACTS, EDGE CASES, TESTS, PERFORMANCE

## 15.1 Container contract matrix
- Thread-safe wait-free reads; single-writer COW publish; `O(1)` point lookup; deterministic `.vit` layout.

## 15.2 Cross-library parity map
Complements `GradientTree` (`$std::tree::grad`) and replaces ad-hoc Risch/Rubi lookup tables across `$std::advmath`.

## 15.3 Edge cases & invariants
- `n == -1` in `x**n` routes to `ln(|x|) + C` rather than dividing by `n + 1 = 0`.
- Non-elementary integrands (`e**(x**2)`, `sin(x)/x`) emit special functions (`erfi`, `Si`) or set `NoElementaryForm` for Gauss-Kronrod quadrature.

## 15.4 Test & benchmark plan
- *Target*: point lookup < 15 ns; `.vit` `open_mmap` < 50 us; 100% round-trip verification: `d/dx (integral f(x) dx) == f(x)` on all closed-form leaves.

## 15.5 Cross-links
- Gradient Tree: [`gradient-tree-container.md`](../grad/gradient-tree-container.md)
- Source catalog: [`integrals.md`](./integrals.md)

---

# 16. THE COMPLETE CATALOG TREE (EVERY `integrals.md` ENTRY AS A LEAF)

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves | integral_kind | cost | compile | tier |
|:---|:---|---:|---:|---:|:---|:---|:---|:---|
| **P01** | **Foundations** | 0 | 176 | 176 |  |  |  |  |
| P01.C01 | Core rules | 0 | 20 | 20 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P01.C02 | Integrals Table | 20 | 166 | 146 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P01.C03 | Higher-order patterns (n-fold repeated integral) | 166 | 176 | 10 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| **P02** | **ADVANCED** | 176 | 373 | 197 |  |  |  |  |
| P02.C01 | Advanced Integration Rules | 176 | 209 | 33 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P02.C02 | Activation Functions (machine learning) | 209 | 250 | 41 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P02.C03 | Softmax Family (vector z, s = softmax(z), s_i = e**(z_i) / sum_k e**(z_k)) | 250 | 258 | 8 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P02.C04 | Loss Functions | 258 | 277 | 19 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P02.C05 | Statistics and Probability | 277 | 299 | 22 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P02.C06 | Special Functions | 299 | 352 | 53 | SpecialFunc | C2_Special | LazyOnFirstUse | 2 |
| P02.C07 | Vector and Matrix Calculus (antiderivatives and scalar potentials) | 352 | 373 | 21 | MatrixValued | C3_Structured | LazyOnFirstUse | 2 |
| **P03** | **INTEGRAL CALCULATOR COVERAGE** | 373 | 543 | 170 |  |  |  |  |
| P03.C01 | Core Integration Rules (explicit forms) | 373 | 383 | 10 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P03.C02 | Basic and Algebraic | 383 | 413 | 30 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P03.C03 | Exponentials and Logarithms | 413 | 434 | 21 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P03.C04 | Trigonometry (u = u(x)) | 434 | 460 | 26 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P03.C05 | Inverse Trigonometry | 460 | 472 | 12 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P03.C06 | Hyperbolic | 472 | 488 | 16 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P03.C07 | Inverse Hyperbolic | 488 | 497 | 9 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P03.C08 | Error Functions (erf family; z = z(x)) | 497 | 507 | 10 | SpecialFunc | C2_Special | LazyOnFirstUse | 2 |
| P03.C09 | Gamma and Beta (u = u(x)) | 507 | 515 | 8 | SpecialFunc | C2_Special | LazyOnFirstUse | 2 |
| P03.C10 | Lambert W, Polygamma | 515 | 520 | 5 | SpecialFunc | C2_Special | LazyOnFirstUse | 2 |
| P03.C11 | Integral Functions (Fresnel, Polylogarithm, Si/Ci/Shi/Chi) and Definite Benchmarks | 520 | 543 | 23 | SpecialFunc | C2_Special | LazyOnFirstUse | 2 |
| **P04** | **SENTINEL ACTIVATION LIBRARY (deep_learning/activations)** | 543 | 861 | 318 |  |  |  |  |
| P04.C01 | Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants) | 543 | 630 | 87 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P04.C02 | Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families | 630 | 693 | 63 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P04.C03 | Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup) | 693 | 767 | 74 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P04.C04 | Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units | 767 | 861 | 94 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| **P05** | **POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND** | 861 | 977 | 116 |  |  |  |  |
| P05.C01 | Polynomial Space | 861 | 877 | 16 | ElementaryClosed | C1_Elementary | EagerAtBuild | 0 |
| P05.C02 | Vector Space and Vector Calculus (Euclidean R**n unless noted) | 877 | 898 | 21 | MatrixValued | C3_Structured | LazyOnFirstUse | 2 |
| P05.C03 | Function Spaces and Functional Integrals (Calculus of Variations, Distributions) | 898 | 914 | 16 | FunctionalPath | C4_Iterative | LazyOnFirstUse | 4 |
| P05.C04 | Tensors (index notation, Einstein summation; T, S tensors, g = metric) | 914 | 924 | 10 | TensorValued | C3_Structured | LazyOnFirstUse | 4 |
| P05.C05 | Matrices (scalar functions and matrix-valued functions; X is n x n unless stated) | 924 | 941 | 17 | MatrixValued | C3_Structured | LazyOnFirstUse | 2 |
| P05.C06 | Number Theory and Discrete Structures | 941 | 953 | 12 | DiscreteSum | C3_Structured | LazyOnFirstUse | 4 |
| P05.C07 | Discrete, q-, Time-Scale and Stochastic Calculus | 953 | 977 | 24 | DiscreteSum | C3_Structured | LazyOnFirstUse | 4 |
| **P06** | **INDEFINITE INTEGRAL HANDBOOK (GRADSHTEYN-RYZHIK STYLE EXTENSION)** | 977 | 1498 | 521 |  |  |  |  |
| P06.C01 | Core Rules | 977 | 978 | 1 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C02 | Rational Functions and Partial-Fraction Cases (extension) | 978 | 1028 | 50 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C03 | Radicals - sqrt(a**2 +- x**2), sqrt(x**2 - a**2), Euler Substitutions, Chebyshev Binomial Differentials (extension) | 1028 | 1099 | 71 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C04 | General Quadratic Radicals R = a*x**2 + b*x + c (all sign cases) and Euler/Chebyshev Rules | 1099 | 1136 | 37 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C05 | Trigonometric and Hyperbolic Antiderivatives (extension) | 1136 | 1274 | 138 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C06 | Exponential-Trigonometric, Inverse-Function and Logarithmic Antiderivatives (extension) | 1274 | 1389 | 115 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C07 | Reduction Formulas (extension) | 1389 | 1438 | 49 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C08 | Non-Elementary Integrals and Their Special-Function Forms, Risch and Liouville (extension) | 1438 | 1498 | 60 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| **P07** | **DEFINITE INTEGRAL HANDBOOK (GAUSSIAN, BETA-GAMMA, LOG-TRIG, ZETA-TYPE; EXTENSION)** | 1498 | 2690 | 1192 |  |  |  |  |
| P07.C01 | Core Rules | 1498 | 1499 | 1 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C02 | Gaussian Integrals and Moments (extension) | 1499 | 1541 | 42 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C03 | Wallis, Trigonometric Beta and Periodic Definite Integrals (extension) | 1541 | 1566 | 25 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C04 | Beta, Gamma, Frullani and Logarithmic Definite Integrals (extension) | 1566 | 1603 | 37 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C05 | Logarithmic, Zeta-Type, Bose-Fermi and Catalan Integrals (extension) | 1603 | 1662 | 59 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C06 | Euler Log-Trigonometric, Dirichlet, Fresnel and Oscillatory Definite Integrals (extension) | 1662 | 1735 | 73 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C07 | Named Integral Theorems and Evaluation Techniques (extension) | 1735 | 1767 | 32 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C08 | Orthogonality, Normalization and Weighted Integrals of Special Functions (extension) | 1767 | 1821 | 54 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C09 | Elliptic Integrals, AGM, Selberg, Mehta, Dixon-Anderson and Barnes Lemmas (extension) | 1821 | 1870 | 49 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C10 | Contour-Derived Integrals, Cauchy Principal Values and Hadamard Finite Parts (extension) | 1870 | 1934 | 64 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C11 | Improper Integrals and Convergence Tests (extension) | 1934 | 1982 | 48 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C12 | Multiple Integrals - Fubini, Jacobians, Volumes, Moments and Normalizations (extension) | 1982 | 2130 | 148 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C13 | Line, Surface and Volume Integrals, Vector-Calculus Theorems (extension) | 2130 | 2186 | 56 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C14 | Numerical Integration - Quadrature Rules, Nodes, Weights and Error Terms (extension) | 2186 | 2276 | 90 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C15 | Measure-Theoretic, Generalized and Stochastic Integrals (extension) | 2276 | 2338 | 62 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C16 | Integral Inequalities (extension) | 2338 | 2389 | 51 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C17 | Integral Representations of Special Functions (extension) | 2389 | 2441 | 52 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C18 | Probability, Statistics and Information-Theory Integrals (extension) | 2441 | 2512 | 71 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C19 | Machine-Learning Integrals - Activations, Kernels, Neural-Network Gaussian Expectations (extension) | 2512 | 2560 | 48 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C20 | Statistical-Mechanics and Physics Integrals (extension) | 2560 | 2608 | 48 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C21 | Integral Equations (extension) | 2608 | 2642 | 34 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C22 | Fractional Integrals, q-Integrals and Lattice Sums (extension) | 2642 | 2690 | 48 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| **P08** | **FALLBACK AND APPROXIMATION METHODS: INTEGRALS** | 2690 | 3034 | 344 |  |  |  |  |
| P08.C01 | Fallback Diagnosis - Which Method Fills Which Rung When No Closed Form Matches (checked in pure Python) | 2690 | 2715 | 25 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C02 | Fallback Double-Exponential and Sinc Quadrature - Implementation Details and Failure Modes (checked in pure Python) | 2715 | 2737 | 22 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C03 | Fallback Adaptive Kronrod, Nested Rules and Epsilon-Algorithm Extrapolation (QUADPACK-style, checked in pure Python) | 2737 | 2763 | 26 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C04 | Fallback Generalized Gauss Rules, Moment-Based Construction and Singular Weights (checked in pure Python) | 2763 | 2782 | 19 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C05 | Fallback Highly Oscillatory Integrals - Levin, Filon-Type, Steepest Descent and Extrapolation (checked in pure Python) | 2782 | 2807 | 25 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C06 | Fallback Cauchy Principal Value, Hadamard Finite Part, Weak and Near Singularities (checked in pure Python) | 2807 | 2827 | 20 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C07 | Fallback Multidimensional Deterministic Cubature - Embedded Rules, Simplex, Sparse Grids and Spherical Products (checked in pure Python) | 2827 | 2851 | 24 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C08 | Fallback Quasi-Monte Carlo, Lattice Rules, Variance Reduction and Multilevel Estimators (checked in pure Python) | 2851 | 2879 | 28 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C09 | Fallback Periodic, Euler-Maclaurin and Endpoint-Corrected Rules, Series Integration and Convolution Quadrature (checked in pure Python) | 2879 | 2897 | 18 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C10 | Fallback Tabulated, Noisy and Black-Box Integrands - Irregular Grids, Spline, Bayesian and Kernel Quadrature (checked in pure Python) | 2897 | 2917 | 20 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C11 | Fallback Symbolic Extensions - Special-Function Reduction, Mellin-Barnes, Meijer G, Risch Decisions and Certified Enclosures (checked in pure Python) | 2917 | 2950 | 33 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C12 | Fallback Contour, Surface and Integral-Equation Evaluation (checked in pure Python) | 2950 | 2969 | 19 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C13 | Fallback Floating-Point Kernels for Quadrature - Summation, Stable Evaluation and Vectorized Loops (checked in pure Python) | 2969 | 2984 | 15 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C14 | Fallback Counterexamples - Where Each Method Fails and the Stable Alternative (checked in pure Python) | 2984 | 3008 | 24 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C15 | Fallback Adaptive Monte Carlo Families, Pade-Borel Resummation of Integral Series and Multivariate Laplace Asymptotics (checked in pure Python) | 3008 | 3021 | 13 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P08.C16 | Fallback Integration as an ODE, Nested Sparse Counts, Spectral Antiderivatives and Stochastic Integrals (checked in pure Python) | 3021 | 3034 | 13 | StructuralRule | C0_Arith | EagerAtBuild | 0 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `integrals.md`, 3617 lines, SHA-256 `ed698502b48de3ca8410afe3408e33e9d1591a57b9c11b4e7fc7114dc7d7a4a9` |
| Table rows parsed | 2969 |
| Rule lines parsed | 65 |
| **Leaves emitted below** | **3034** |
| Source pipe-lines accounted for | 3286 = 2969 rows + 65 rule rows + 73 header rows + 73 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 3034 of 3034 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations  (leaves 0..175)


#### P01.C01 Core rules  (leaves 0..19, 20 leaves)

> Scope: antiderivatives (indefinite integrals) and Fundamental Theorem opposites of all 318 Sentinel activation families from derivatives.md. Format: | RegistryName: formula | integral and notes |

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `c5c64a78` | `Rule` | `Constant Multiple Rule: integral(c * f(x) dx)` | `c * integral(f(x) dx)` |
| 1 | `df907670` | `Rule` | `Sum Rule: integral((f(x) + g(x)) dx)` | `integral(f(x) dx) + integral(g(x) dx)` |
| 2 | `23d21b48` | `Rule` | `Difference Rule: integral((f(x) - g(x)) dx)` | `integral(f(x) dx) - integral(g(x) dx)` |
| 3 | `b7ac0ab2` | `Rule` | `Integration by Parts (Product Opposite): integral(f(x) * g'(x) dx)` | `f(x) * g(x) - integral(f'(x) * g(x) dx)` |
| 4 | `fedbf3f9` | `Rule` | `Quotient Integration by Parts: integral(f'(x) / g(x) dx)` | `f(x) / g(x) + integral(f(x) * g'(x) / g(x)**2 dx)` |
| 5 | `897511bf` | `Rule` | `Reciprocal Derivative Rule: integral(-f'(x) / (f(x)**2) dx)` | `1 / f(x) + C` |
| 6 | `82c47f6f` | `Rule` | `Inverse Function Integration (Laisant): integral(f**(-1)(y) dy)` | `y * f**(-1)(y) - F(f**(-1)(y)) + C, where F' = f` |
| 7 | `c5d6775d` | `Rule` | `u-Substitution (Chain Rule Opposite): integral(f'(g(x)) * g'(x) dx)` | `f(g(x)) + C` |
| 8 | `5807fb37` | `Rule` | `Power Rule (n != -1): integral(f(x)**n * f'(x) dx)` | `f(x)**(n+1) / (n+1) + C` |
| 9 | `794c09e3` | `Rule` | `Logarithmic Rule (n = -1): integral(f'(x) / f(x) dx)` | `ln(\|f(x)\|) + C` |
| 10 | `fd646047` | `Rule` | `Exponential Chain Opposite: integral(f'(x) * e**f(x) dx)` | `e**f(x) + C` |
| 11 | `f0d6e205` | `Rule` | `Triple Integration by Parts: integral(f' * g * h dx)` | `f * g * h - integral(f * g' * h dx) - integral(f * g * h' dx)` |
| 12 | `d60be414` | `Rule` | `Repeated Integration by Parts (Tabular / Bernoulli): integral(u * v^(n) dx)` | `sum(k=0..n-1) (-1)**k * u^(k) * v^(n-1-k) + (-1)**n * integral(u^(n) * v dx)` |
| 13 | `adc70fea` | `Rule` | `Sum Rule (n terms): integral((f1 + f2 + ... + fn) dx)` | `integral(f1 dx) + integral(f2 dx) + ... + integral(fn dx)` |
| 14 | `1843f9bb` | `Rule` | `Linearity: integral((a*f(x) + b*g(x)) dx)` | `a * integral(f(x) dx) + b * integral(g(x) dx)` |
| 15 | `5ae83aef` | `Rule` | `Parametric Integration: integral(y dx)` | `integral(y(t) * x'(t) dt)` |
| 16 | `e9fb96f6` | `Rule` | `Exact Differential (Implicit Opposite): integral(M dx + N dy)` | `F(x, y) + C, when dM/dy = dN/dx (dF/dx = M, dF/dy = N)` |
| 17 | `1cad4d7c` | `Rule` | `Fundamental Theorem Part 1: integral(a..x) f'(t) dt` | `f(x) - f(a)` |
| 18 | `75d04e05` | `Rule` | `Fundamental Theorem Part 2 (Newton-Leibniz): integral(a..b) f'(x) dx` | `f(b) - f(a)` |
| 19 | `30eafaf7` | `Rule` | `Leibniz Integral Rule Opposite (Feynman's Trick): d/da integral(c..d) F(a, x) dx = integral(c..d) (dF/da) dx` | `integrate wrt a to recover integral(c..d) F(a, x) dx` |


#### P01.C02 Integrals Table  (leaves 20..165, 146 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **Constants and powers** | |
| 20 | `350ca8af` | `Row` | `0` | `C` |
| 21 | `340ca71c` | `Row` | `1` | `x + C` |
| 22 | `aacb5bf5` | `Row` | `k (constant)` | `k * x + C` |
| 23 | `fd0c5087` | `Row` | `x` | `x**2 / 2 + C` |
| 24 | `f2d10daf` | `Row` | `x**2` | `x**3 / 3 + C` |
| 25 | `f1d10c1c` | `Row` | `x**3` | `x**4 / 4 + C` |
| 26 | `4465d0a8` | `Row` | `x**n (n != -1)` | `x**(n+1) / (n+1) + C` |
| 27 | `2944bc23` | `Row` | `1 / x` | `ln(\|x\|) + C` |
| 28 | `164b6273` | `Row` | `1 / x**2` | `-1 / x + C` |
| 29 | `4c84bd99` | `Row` | `1 / x**n (n != 1)` | `-1 / ((n-1) * x**(n-1)) + C` |
| 30 | `73c2b14a` | `Row` | `sqrt(x)` | `(2/3) * x**(3/2) + C` |
| 31 | `fdfc39dd` | `Row` | `cbrt(x)` | `(3/4) * x**(4/3) + C` |
| 32 | `a3790f0c` | `Row` | `x**(1/n)` | `(n / (n+1)) * x**((n+1)/n) + C` |
| 33 | `51a4799e` | `Row` | `1 / sqrt(x)` | `2 * sqrt(x) + C` |
| 34 | `f58df98e` | `Row` | `1 / x**(2/3)` | `3 * cbrt(x) + C` |
| 35 | `6273c8a6` | `Row` | `1 / x**(3/2)` | `-2 / sqrt(x) + C` |
| | | | **Exponentials** | |
| 36 | `18f5668c` | `Row` | `e**x` | `e**x + C` |
| 37 | `6ab6ca32` | `Row` | `e**(k*x)` | `e**(k*x) / k + C` |
| 38 | `0f7e3818` | `Row` | `e**(-x)` | `-e**(-x) + C` |
| 39 | `1d883737` | `Row` | `x * e**(x**2)` | `(1/2) * e**(x**2) + C` |
| 40 | `10c3e445` | `Row` | `e**(x**2)` | `(sqrt(pi)/2) * erfi(x) + C` |
| 41 | `1b293671` | `Row` | `f'(x) * e**f(x)` | `e**f(x) + C` |
| 42 | `5450a046` | `Row` | `a**x (a > 0, a != 1)` | `a**x / ln(a) + C` |
| 43 | `e74f50b6` | `Row` | `a**(k*x)` | `a**(k*x) / (k * ln(a)) + C` |
| 44 | `4c9b303d` | `Row` | `f'(x) * a**f(x)` | `a**f(x) / ln(a) + C` |
| 45 | `a431a246` | `Row` | `x * e**x` | `(x - 1) * e**x + C` |
| 46 | `ffe277db` | `Row` | `(x + 1) * e**x` | `x * e**x + C` |
| 47 | `a30a9107` | `Row` | `x**x * (ln(x) + 1)` | `x**x + C` |
| 48 | `bcd0b8ad` | `Row` | `x**x` | `no elementary closed form; series sum_(n=0..inf) integral(x**n * ln(x)**n / n! dx)` |
| | | | **Logarithms** | |
| 49 | `29453cfa` | `Row` | `ln(x)` | `x * ln(x) - x + C` |
| 50 | `4c21ebda` | `Row` | `ln(\|x\|)` | `x * ln(\|x\|) - x + C` |
| 51 | `51430fe3` | `Row` | `ln(k*x)` | `x * ln(k*x) - x + C` |
| 52 | `9b03d5b6` | `Row` | `ln(x) + 1` | `x * ln(x) + C` |
| 53 | `ebcb7a2f` | `Row` | `f'(x) / f(x)` | `ln(\|f(x)\|) + C` |
| 54 | `45419cb6` | `Row` | `ln(x**n)` | `n * (x * ln(x) - x) + C` |
| 55 | `c1fc6563` | `Row` | `log_b(x)` | `(x * ln(x) - x) / ln(b) + C` |
| 56 | `a64d9f73` | `Row` | `1 / (x * ln(b))` | `log_b(\|x\|) + C` |
| 57 | `ce82a2bb` | `Row` | `log10(x)` | `(x * ln(x) - x) / ln(10) + C` |
| 58 | `80606378` | `Row` | `log2(x)` | `(x * ln(x) - x) / ln(2) + C` |
| 59 | `dfb56e75` | `Row` | `1 / (x * ln(x))` | `ln(\|ln(x)\|) + C` |
| 60 | `c55c80f9` | `Row` | `ln(ln(x))` | `x * ln(ln(x)) - li(x) + C` |
| 61 | `6b90ea14` | `Row` | `x * ln(x)` | `(x**2 / 2) * ln(x) - x**2 / 4 + C` |
| 62 | `2d779f94` | `Row` | `ln(x)**2` | `x * ln(x)**2 - 2*x*ln(x) + 2*x + C` |
| | | | **Trigonometric** | |
| 63 | `3e55e6c4` | `Row` | `sin(x)` | `-cos(x) + C` |
| 64 | `b642425f` | `Row` | `cos(x)` | `sin(x) + C` |
| 65 | `b63d5643` | `Row` | `tan(x)` | `-ln(\|cos(x)\|) + C = ln(\|sec(x)\|) + C` |
| 66 | `939f8a68` | `Row` | `cot(x)` | `ln(\|sin(x)\|) + C` |
| 67 | `dea669d1` | `Row` | `sec(x)` | `ln(\|sec(x) + tan(x)\|) + C` |
| 68 | `1d11583b` | `Row` | `csc(x)` | `-ln(\|csc(x) + cot(x)\|) + C = ln(\|tan(x/2)\|) + C` |
| 69 | `662724d9` | `Row` | `sec(x)**2` | `tan(x) + C` |
| 70 | `b44d23fb` | `Row` | `csc(x)**2` | `-cot(x) + C` |
| 71 | `29a2984f` | `Row` | `sec(x) * tan(x)` | `sec(x) + C` |
| 72 | `dbd672ae` | `Row` | `csc(x) * cot(x)` | `-csc(x) + C` |
| 73 | `b5e5a9c5` | `Row` | `sin(k*x)` | `-cos(k*x) / k + C` |
| 74 | `d5372c92` | `Row` | `cos(k*x)` | `sin(k*x) / k + C` |
| 75 | `e001e986` | `Row` | `tan(k*x)` | `-ln(\|cos(k*x)\|) / k + C` |
| 76 | `7d846400` | `Row` | `f'(x) * cos(f(x))` | `sin(f(x)) + C` |
| 77 | `999249d1` | `Row` | `f'(x) * sin(f(x))` | `-cos(f(x)) + C` |
| 78 | `1f0c4cb4` | `Row` | `f'(x) * sec(f(x))**2` | `tan(f(x)) + C` |
| 79 | `670f4b36` | `Row` | `sin(x)**2` | `x/2 - sin(2*x)/4 + C` |
| 80 | `96974817` | `Row` | `cos(x)**2` | `x/2 + sin(2*x)/4 + C` |
| 81 | `c1cdb22c` | `Row` | `sin(2*x)` | `-cos(2*x) / 2 + C = sin(x)**2 + C` |
| | | | **Inverse trigonometric** | |
| 82 | `1131f40d` | `Row` | `asin(x)` | `x * asin(x) + sqrt(1 - x**2) + C` |
| 83 | `f8e42b9a` | `Row` | `acos(x)` | `x * acos(x) - sqrt(1 - x**2) + C` |
| 84 | `67f041ba` | `Row` | `atan(x)` | `x * atan(x) - (1/2) * ln(1 + x**2) + C` |
| 85 | `5e07e0cd` | `Row` | `acot(x)` | `x * acot(x) + (1/2) * ln(1 + x**2) + C` |
| 86 | `3a9db620` | `Row` | `asec(x)` | `x * asec(x) - sign(x) * ln(\|x + sqrt(x**2 - 1)\|) + C` |
| 87 | `3078618e` | `Row` | `acsc(x)` | `x * acsc(x) + sign(x) * ln(\|x + sqrt(x**2 - 1)\|) + C` |
| 88 | `dae06884` | `Row` | `1 / sqrt(1 - x**2)` | `asin(x) + C` |
| 89 | `20aa65d1` | `Row` | `-1 / sqrt(1 - x**2)` | `acos(x) + C` |
| 90 | `5c65fa6c` | `Row` | `1 / (1 + x**2)` | `atan(x) + C` |
| 91 | `c72d22bd` | `Row` | `-1 / (1 + x**2)` | `acot(x) + C` |
| 92 | `29719dcb` | `Row` | `1 / (\|x\| * sqrt(x**2 - 1))` | `asec(x) + C` |
| 93 | `030f728a` | `Row` | `-1 / (\|x\| * sqrt(x**2 - 1))` | `acsc(x) + C` |
| 94 | `6582a972` | `Row` | `f'(x) / sqrt(1 - f(x)**2)` | `asin(f(x)) + C` |
| 95 | `ad23006a` | `Row` | `f'(x) / (1 + f(x)**2)` | `atan(f(x)) + C` |
| | | | **Hyperbolic** | |
| 96 | `2f1d363a` | `Row` | `sinh(x)` | `cosh(x) + C` |
| 97 | `4f4be8df` | `Row` | `cosh(x)` | `sinh(x) + C` |
| 98 | `07e35f5b` | `Row` | `tanh(x)` | `ln(cosh(x)) + C` |
| 99 | `5d172816` | `Row` | `coth(x)` | `ln(\|sinh(x)\|) + C` |
| 100 | `f980fdb5` | `Row` | `sech(x)` | `atan(sinh(x)) + C = 2 * atan(e**x) + C` |
| 101 | `25876633` | `Row` | `csch(x)` | `ln(\|tanh(x/2)\|) + C` |
| 102 | `773ad335` | `Row` | `sech(x)**2` | `tanh(x) + C` |
| 103 | `a5bacd03` | `Row` | `csch(x)**2` | `-coth(x) + C` |
| 104 | `a34b0123` | `Row` | `sech(x) * tanh(x)` | `-sech(x) + C` |
| 105 | `1d8596f0` | `Row` | `csch(x) * coth(x)` | `-csch(x) + C` |
| 106 | `14e396a3` | `Row` | `sinh(k*x)` | `cosh(k*x) / k + C` |
| 107 | `80857712` | `Row` | `cosh(k*x)` | `sinh(k*x) / k + C` |
| 108 | `e2094ee8` | `Row` | `f'(x) * cosh(f(x))` | `sinh(f(x)) + C` |
| 109 | `a518e1c7` | `Row` | `f'(x) * sinh(f(x))` | `cosh(f(x)) + C` |
| 110 | `9f6fa558` | `Row` | `f'(x) * sech(f(x))**2` | `tanh(f(x)) + C` |
| | | | **Inverse hyperbolic** | |
| 111 | `d4c040c9` | `Row` | `asinh(x)` | `x * asinh(x) - sqrt(x**2 + 1) + C` |
| 112 | `858a0fcc` | `Row` | `acosh(x)` | `x * acosh(x) - sqrt(x**2 - 1) + C, x > 1` |
| 113 | `b59148ec` | `Row` | `atanh(x)` | `x * atanh(x) + (1/2) * ln(1 - x**2) + C, \|x\| < 1` |
| 114 | `e7fb4489` | `Row` | `acoth(x)` | `x * acoth(x) + (1/2) * ln(x**2 - 1) + C, \|x\| > 1` |
| 115 | `53f0d4ee` | `Row` | `asech(x)` | `x * asech(x) + asin(x) + C, 0 < x < 1` |
| 116 | `09184c98` | `Row` | `acsch(x)` | `x * acsch(x) + sign(x) * asinh(x) + C, x != 0` |
| 117 | `b9ae38b6` | `Row` | `1 / sqrt(x**2 + 1)` | `asinh(x) + C = ln(x + sqrt(x**2 + 1)) + C` |
| 118 | `c3656e08` | `Row` | `1 / sqrt(x**2 - 1)` | `acosh(x) + C = ln(\|x + sqrt(x**2 - 1)\|) + C` |
| 119 | `3fd8c286` | `Row` | `1 / (1 - x**2)` | `atanh(x) + C (\|x\| < 1); acoth(x) + C (\|x\| > 1); (1/2)*ln(\|(1+x)/(1-x)\|) + C` |
| 120 | `6ca763cf` | `Row` | `1 / (x * sqrt(1 - x**2))` | `-asech(x) + C, 0 < x < 1` |
| 121 | `d236e6cd` | `Row` | `1 / (\|x\| * sqrt(1 + x**2))` | `-acsch(x) + C, x != 0` |
| | | | **Absolute value, sign, rounding** | |
| 122 | `a841c6e7` | `Row` | `\|x\|` | `x * \|x\| / 2 + C = (1/2) * sign(x) * x**2 + C` |
| 123 | `50e59907` | `Row` | `sign(x)` | `\|x\| + C` |
| 124 | `a09eaed0` | `Row` | `x / \|x\|` | `\|x\| + C` |
| 125 | `5cfd6714` | `Row` | `floor(x)` | `x * floor(x) - floor(x) * (floor(x) + 1) / 2 + C` |
| 126 | `54385933` | `Row` | `ceil(x)` | `x * ceil(x) - ceil(x) * (ceil(x) - 1) / 2 + C` |
| 127 | `44c6adde` | `Row` | `round(x)` | `piecewise linear antiderivative on half-integer intervals` |
| 128 | `48a49765` | `Row` | `frac(x) = x - floor(x)` | `x**2 / 2 - x * floor(x) + floor(x) * (floor(x) + 1) / 2 + C` |
| | | | **Special functions** | |
| 129 | `46f0769b` | `Row` | `erf(x)` | `x * erf(x) + e**(-x**2) / sqrt(pi) + C` |
| 130 | `f3898c68` | `Row` | `erfc(x)` | `x * erfc(x) - e**(-x**2) / sqrt(pi) + C` |
| 131 | `13c3b58e` | `Row` | `(2 / sqrt(pi)) * e**(-x**2)` | `erf(x) + C` |
| 132 | `c91d10ab` | `Row` | `sin(x) / x` | `Si(x) + C` |
| 133 | `51b660f8` | `Row` | `cos(x) / x` | `Ci(x) + C` |
| 134 | `76d73833` | `Row` | `e**x / x` | `Ei(x) + C` |
| 135 | `7c6d6a66` | `Row` | `1 / ln(x)` | `li(x) + C` |
| 136 | `2bfb4056` | `Row` | `Gamma(x) * psi(x)` | `Gamma(x) + C` |
| 137 | `a2d955f9` | `Row` | `psi(x) (digamma)` | `ln(Gamma(x)) + C` |
| 138 | `806bab3b` | `Row` | `psi_1(x) (trigamma)` | `psi(x) + C` |
| 139 | `e5a0989c` | `Row` | `W(x) (Lambert W)` | `x * (W(x) - 1 + 1/W(x)) + C = (W(x)**2 - W(x) + 1) * e**(W(x)) + C` |
| 140 | `b5a19446` | `Row` | `W'(x)` | `W(x) + C` |
| | | | **Common combinations** | |
| 141 | `50cbf7ca` | `Row` | `x**n * e**x` | `e**x * sum_(k=0..n) (-1)**k * n!/(n-k)! * x**(n-k) + C (n >= 0 integer); -(-1)**(-n) * Gamma(n+1, -x) + C` |
| 142 | `9f31ae29` | `Row` | `(n * x**(n-1) + x**n) * e**x` | `x**n * e**x + C` |
| 143 | `52e0ad0b` | `Row` | `e**x * sin(x)` | `e**x * (sin(x) - cos(x)) / 2 + C` |
| 144 | `b9d04bec` | `Row` | `e**x * cos(x)` | `e**x * (sin(x) + cos(x)) / 2 + C` |
| 145 | `071d7dc6` | `Row` | `x * sin(x)` | `sin(x) - x * cos(x) + C` |
| 146 | `01da38d5` | `Row` | `x * cos(x)` | `cos(x) + x * sin(x) + C` |
| 147 | `2730a734` | `Row` | `tan(x) / x` | `no elementary closed form; series sum_(n=1..inf) (-1)**(n-1) * 2**(2n)*(2**(2n)-1)*B_(2n) * x**(2n-1) / ((2n-1)*(2n)!) + C` |
| 148 | `ec0d4f95` | `Row` | `ln(x) / x` | `ln(x)**2 / 2 + C` |
| 149 | `3a623cae` | `Row` | `1 / (x + 1)**2` | `-1 / (x + 1) + C = x / (x + 1) + C'` |
| 150 | `0440dad3` | `Row` | `x / (x + 1)` | `x - ln(\|x + 1\|) + C` |
| 151 | `8483248e` | `Row` | `1 / (1 + x**2)**2` | `x / (2*(1 + x**2)) + (1/2) * atan(x) + C` |
| 152 | `5ddf27d3` | `Row` | `x / sqrt(x**2 + 1)` | `sqrt(x**2 + 1) + C` |
| 153 | `1916420a` | `Row` | `sqrt(x**2 + 1)` | `(x/2) * sqrt(x**2 + 1) + (1/2) * asinh(x) + C` |
| 154 | `ee38cad8` | `Row` | `-x / sqrt(1 - x**2)` | `sqrt(1 - x**2) + C` |
| 155 | `b4ae4e40` | `Row` | `sqrt(1 - x**2)` | `(x/2) * sqrt(1 - x**2) + (1/2) * asin(x) + C` |
| 156 | `58bf766b` | `Row` | `f'(x) / (2 * sqrt(f(x)))` | `sqrt(f(x)) + C` |
| 157 | `c4a3e68d` | `Row` | `1 / (sin(x) * cos(x))` | `ln(\|tan(x)\|) + C` |
| 158 | `0fed0b44` | `Row` | `1 / (1 + e**(-x)) (sigmoid)` | `ln(1 + e**x) + C = softplus(x) + C` |
| 159 | `bf3308d4` | `Row` | `s(x) * (1 - s(x))` | `s(x) + C` |
| 160 | `7d079354` | `Row` | `ln(1 + e**x) (softplus)` | `-Li_2(-e**x) + C` |
| 161 | `dff72e31` | `Row` | `1 - tanh(x)**2` | `tanh(x) + C` |
| 162 | `d910606e` | `Row` | `1 / (a**2 + x**2)` | `(1/a) * atan(x/a) + C` |
| 163 | `fa6a08f2` | `Row` | `1 / (x**2 - a**2)` | `(1/(2*a)) * ln(\|(x - a)/(x + a)\|) + C` |
| 164 | `617ebb2a` | `Row` | `1 / sqrt(a**2 - x**2)` | `asin(x/a) + C` |
| 165 | `59e68fbe` | `Row` | `sqrt(a**2 - x**2)` | `(x/2) * sqrt(a**2 - x**2) + (a**2 / 2) * asin(x/a) + C` |


#### P01.C03 Higher-order patterns (n-fold repeated integral)  (leaves 166..175, 10 leaves)

| ord | key | kind | expression | n-fold integral (I^n f)(x) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 166 | `0fe72aaa` | `Row` | `Cauchy repeated integral formula` | `I^n f(x) = (1 / (n-1)!) * integral(a..x) (x - t)**(n-1) * f(t) dt` |
| 167 | `a7d0979e` | `Row` | `x**m` | `m! / (m+n)! * x**(m+n) + polynomial of degree n-1` |
| 168 | `6ab6ca32` | `Row` | `e**(k*x)` | `e**(k*x) / k**n + polynomial of degree n-1` |
| 169 | `818565da` | `Row` | `C**x` | `C**x / ln(C)**n + polynomial of degree n-1` |
| 170 | `29453cfa` | `Row` | `ln(x)` | `x**n / n! * (ln(x) - H_n) + polynomial of degree n-1` |
| 171 | `beba7e81` | `Row` | `1 / x (for n >= 1)` | `x**(n-1) / (n-1)! * (ln(\|x\|) - H_(n-1)) + polynomial of degree n-1` |
| 172 | `3e55e6c4` | `Row` | `sin(x)` | `sin(x - n*pi/2) + polynomial of degree n-1` |
| 173 | `b642425f` | `Row` | `cos(x)` | `cos(x - n*pi/2) + polynomial of degree n-1` |
| 174 | `2f1d363a` | `Row` | `sinh(x)` | `sinh(x) for even n, cosh(x) for odd n (+ polynomial of degree n-1)` |
| 175 | `4f4be8df` | `Row` | `cosh(x)` | `cosh(x) for even n, sinh(x) for odd n (+ polynomial of degree n-1)` |


### Part P02 — ADVANCED  (leaves 176..372)


#### P02.C01 Advanced Integration Rules  (leaves 176..208, 33 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 176 | `07a949b2` | `Rule` | `Second Integration by Parts (n=2): integral(f(x) * g''(x) dx)` | `f(x) * g'(x) - f'(x) * g(x) + integral(f''(x) * g(x) dx)` |
| 177 | `144941ce` | `Rule` | `Cauchy Formula for Repeated Integration (Faa di Bruno Opposite): I^n f(x)` | `(1/(n-1)!) * integral(a..x) (x - t)**(n-1) * f(t) dt` |
| 178 | `c5682317` | `Rule` | `Taylor Theorem with Integral Remainder: f(x) - sum_(k=0..n) f^(k)(a)/k! * (x-a)**k` | `(1/n!) * integral(a..x) (x - t)**n * f^(n+1)(t) dt` |
| 179 | `7c3bb79f` | `Rule` | `Inverse Function Integral (Laisant / Young): integral(a..b) f(x) dx + integral(f(a)..f(b)) f**(-1)(y) dy` | `b*f(b) - a*f(a)` |
| 180 | `d1d1f317` | `Rule` | `Parametric Arc-Length & Area` | `L = integral(t0..t1) sqrt(x'(t)**2 + y'(t)**2) dt; Area = integral(t0..t1) y(t) * x'(t) dt` |
| 181 | `526103dd` | `Rule` | `Multivariable Change of Variables (Jacobian Opposite): integral_D f(x) dx` | `integral_U f(g(u)) * \|det(J_g(u))\| du` |
| 182 | `f38f29ef` | `Rule` | `Fubini-Tonelli Theorem: integral_(X x Y) f(x, y) d(x, y)` | `integral_X (integral_Y f(x, y) dy) dx = integral_Y (integral_X f(x, y) dx) dy` |
| 183 | `dca99a05` | `Rule` | `Line Integral of Gradient (Fundamental Theorem for Line Integrals): integral_C grad f(r) . dr` | `f(r(b)) - f(r(a))` |
| 184 | `ad4c15d4` | `Rule` | `Line Integral (Scalar Field): integral_C f(r) ds` | `integral(a..b) f(r(t)) * \|\|r'(t)\|\| dt` |
| 185 | `30051ae4` | `Rule` | `Green's Theorem (2D): oint_dD (P dx + Q dy)` | `iint_D (dQ/dx - dP/dy) dx dy` |
| 186 | `abd941cb` | `Rule` | `Stokes' Theorem (3D): oint_dS F . dr` | `iint_S (curl F) . dS` |
| 187 | `a47804e8` | `Rule` | `Gauss Divergence Theorem: iiint_V (div F) dV` | `oiint_dV F . dS` |
| 188 | `363b7303` | `Rule` | `Reynolds Transport Theorem (Integral Form): d/dt integral_Omega(t) f dV` | `integral_Omega(t) (df/dt) dV + integral_dOmega(t) f * (v_b . n) dS` |
| 189 | `b4d53fe6` | `Rule` | `Differentiation Under the Integral Sign (Feynman's Trick): d/da integral(c..d) F(a, x) dx` | `integral(c..d) (dF/da) dx` |
| 190 | `6f8b2710` | `Rule` | `Jacobi's Formula Opposite (Log-Det Integral): integral(0..t) tr(A(s)**(-1) * A'(s)) ds` | `ln(det(A(t)) / det(A(0)))` |
| 191 | `d33ea1bb` | `Rule` | `Matrix Exponential Integral: integral(0..t) e**(s*A) ds` | `A**(-1) * (e**(t*A) - I) (invertible A); sum_(k=0..inf) t**(k+1)/(k+1)! * A**k (general)` |
| 192 | `ef0d72bd` | `Rule` | `Trace Linearity of Integral: integral tr(A(t)) dt` | `tr(integral A(t) dt)` |
| 193 | `923690ee` | `Rule` | `Kronecker & Hadamard Integral Linearity: integral (A ⊗ B(t)) dt` | `A ⊗ integral B(t) dt; integral (A ⊙ B(t)) dt -> A ⊙ integral B(t) dt` |
| 194 | `3bc61a10` | `Rule` | `Logarithmic Derivative Integration: integral (f'/f) dx` | `ln(\|f(x)\|) + C` |
| 195 | `d2d7b40b` | `Rule` | `Log-Sum Product Derivative Integration: integral sum_i (fi'/fi) dx` | `ln(\|f1 * ... * fn\|) + C` |
| 196 | `8a793d31` | `Rule` | `Fractional Integral (Riemann-Liouville, order a > 0): I**a f(x)` | `(1 / Gamma(a)) * integral(0..x) (x - t)**(a-1) * f(t) dt` |
| 197 | `f8bb38b4` | `Rule` | `Fractional Power Rule (Riemann-Liouville): I**a x**n` | `Gamma(n+1) / Gamma(n+a+1) * x**(n+a)` |
| 198 | `6e0fda88` | `Rule` | `Complex Contour Integral (Cauchy Integral Theorem): oint_C f(z) dz` | `0 (f holomorphic on and inside C)` |
| 199 | `bb37f4dd` | `Rule` | `Cauchy Integral Formula: f(z0)` | `(1 / (2*pi*i)) * oint_C f(z) / (z - z0) dz` |
| 200 | `7cb99eed` | `Rule` | `Residue Theorem: oint_C f(z) dz` | `2 * pi * i * sum_k Res(f, z_k)` |
| 201 | `bfccc225` | `Rule` | `Wirtinger / Green-Pompeiu Formula: f(z0)` | `(1/(2*pi*i)) * (oint_dD f(z)/(z-z0) dz - iint_D (df/dz_conj)/(z-z0) dz_conj ^ dz)` |
| 202 | `19c0df70` | `Rule` | `Ito Stochastic Integral Opposite: integral(0..T) ((f_t + mu*f_x + 0.5*sigma**2*f_xx) dt + sigma*f_x dW_t)` | `f(T, X_T) - f(0, X_0)` |
| 203 | `0d1ea6e9` | `Rule` | `Ito Isometry: E[(integral(0..T) H_t dW_t)**2]` | `E[integral(0..T) H_t**2 dt]` |
| 204 | `7337b7ab` | `Rule` | `Stratonovich Integral (Chain Rule Preserved): integral(0..T) f'(X_t) o dX_t` | `f(X_T) - f(X_0)` |
| 205 | `59d30c84` | `Rule` | `Gauss-Legendre Quadrature (n-point): integral(-1..1) f(x) dx` | `sum_(i=1..n) w_i * f(x_i), exact for deg <= 2n-1` |
| 206 | `e2a2728b` | `Rule` | `Simpson's Rule (Composite): integral(a..b) f(x) dx` | `(h/3) * (f(x0) + 4*sum_odd f(x_i) + 2*sum_even f(x_i) + f(xn)), error O(h**4)` |
| 207 | `f3959f5f` | `Rule` | `Trapezoidal Rule (Composite): integral(a..b) f(x) dx` | `h * (0.5*f(a) + sum_(i=1..n-1) f(x_i) + 0.5*f(b)), error O(h**2)` |
| 208 | `ac266ed1` | `Rule` | `Monte Carlo Integration: integral_V f(x) dx` | `(Vol(V)/N) * sum_(i=1..N) f(x_i), std error O(1/sqrt(N))` |


#### P02.C02 Activation Functions (machine learning)  (leaves 209..249, 41 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 209 | `82ddb140` | `Row` | `sigmoid s(x) = 1/(1+e**(-x))` | `ln(1 + e**x) + C = softplus(x) + C` |
| 210 | `bf3308d4` | `Row` | `s(x) * (1 - s(x))` | `s(x) + C` |
| 211 | `07e35f5b` | `Row` | `tanh(x)` | `ln(cosh(x)) + C` |
| 212 | `18d5f3b8` | `Row` | `1 - tanh(x)**2 = sech(x)**2` | `tanh(x) + C` |
| 213 | `d76b12d0` | `Row` | `ReLU(x) = max(0, x)` | `(1/2) * max(0, x)**2 + C` |
| 214 | `3aac7106` | `Row` | `H(x) (Heaviside step, ReLU')` | `max(0, x) + C` |
| 215 | `eda57194` | `Row` | `LeakyReLU(x) = x if x>0 else a*x` | `(1/2)*x**2 if x>0 else (a/2)*x**2 + C` |
| 216 | `510c4192` | `Row` | `ELU(x) = x if x>0 else a*(e**x - 1)` | `x**2/2 if x>=0 else a*(e**x - x - 1) + C` |
| 217 | `430a48e0` | `Row` | `SELU(x) = lambda * ELU(x, alpha)` | `lambda * (x**2/2 if x>=0 else alpha*(e**x - x - 1)) + C` |
| 218 | `32dd0ab1` | `Row` | `CELU(x) = max(0,x) + min(0, a*(e**(x/a)-1))` | `x**2/2 if x>=0 else a**2 * e**(x/a) - a*x - a**2 + C` |
| 219 | `91977a14` | `Row` | `GELU(x) = x * Phi(x)` | `(1/2)*(x**2 - 1)*Phi(x) + (x/2)*phi(x) + C` |
| 220 | `d27fd4bf` | `Row` | `SiLU / Swish(x) = x * s(x)` | `x * ln(1 + e**x) + Li_2(-e**x) + C` |
| 221 | `f3c8981c` | `Row` | `Swish-beta(x) = x * s(beta*x)` | `(x/beta)*ln(1 + e**(beta*x)) + Li_2(-e**(beta*x))/beta**2 + C` |
| 222 | `f9514081` | `Row` | `Mish(x) = x * tanh(softplus(x))` | `no elementary closed form; numeric quadrature` |
| 223 | `c57aa92d` | `Row` | `Softplus(x) = ln(1 + e**x)` | `-Li_2(-e**x) + C` |
| 224 | `ad9504a2` | `Row` | `Softsign(x) = x / (1 + \|x\|)` | `\|x\| - ln(1 + \|x\|) + C` |
| 225 | `e7fd44de` | `Row` | `1 / (1 + \|x\|)**2` | `x / (1 + \|x\|) + C` |
| 226 | `75f92d91` | `Row` | `Hardtanh(x) = clip(x, -1, 1)` | `-x - 1/2 (x<-1); x**2/2 (-1<=x<=1); x - 1/2 (x>1) + C` |
| 227 | `e3f9397e` | `Row` | `Hardsigmoid(x) = clip((x+3)/6, 0, 1)` | `0 (x<-3); (x+3)**2/12 (-3<=x<=3); x (x>3) + C` |
| 228 | `54929f6c` | `Row` | `Hardswish(x) = x * Hardsigmoid(x)` | `0 (x<-3); x**3/18 + x**2/4 + 3/4 (-3<=x<=3); x**2/2 (x>3) + C` |
| 229 | `5e890f94` | `Row` | `ReLU6(x) = clip(x, 0, 6)` | `0 (x<0); x**2/2 (0<=x<=6); 6*x - 18 (x>6) + C` |
| 230 | `967bdd95` | `Row` | `ISRU(x) = x / sqrt(1 + a*x**2)` | `sqrt(1 + a*x**2) / a + C` |
| 231 | `64084556` | `Row` | `ISRLU(x) = x if x>=0 else x/sqrt(1+a*x**2)` | `x**2/2 if x>=0 else (sqrt(1+a*x**2)-1)/a + C` |
| 232 | `4cb0cc92` | `Row` | `SQNL(x) = clip(2*x - sign(x)*x**2, -1, 1)` | `piecewise cubic on [-2, 2], linear outside + C` |
| 233 | `9c3f5704` | `Row` | `BentIdentity(x) = (sqrt(x**2+1)-1)/2 + x` | `(x*sqrt(x**2+1) + asinh(x))/4 - x/2 + x**2/2 + C` |
| 234 | `5ed32c95` | `Row` | `ArcTan(x) = atan(x)` | `x * atan(x) - (1/2)*ln(1 + x**2) + C` |
| 235 | `3a028f09` | `Row` | `Gaussian(x) = e**(-x**2)` | `(sqrt(pi)/2) * erf(x) + C` |
| 236 | `c12ab10f` | `Row` | `Quadratic(x) = a*x**2 + b*x + c` | `(a/3)*x**3 + (b/2)*x**2 + c*x + C` |
| 237 | `a815417c` | `Row` | `Sinusoid(x) = sin(x)` | `-cos(x) + C` |
| 238 | `1d8d0a2a` | `Row` | `Sinc(x) = sin(x) / x` | `Si(x) + C` |
| 239 | `2dddfaa2` | `Row` | `Cosine(x) = cos(x)` | `sin(x) + C` |
| 240 | `eec1349a` | `Row` | `Absolute(x) = \|x\|` | `(1/2) * x * \|x\| + C` |
| 241 | `16e3b7a4` | `Row` | `LogSigmoid(x) = -softplus(-x)` | `-Li_2(-e**(-x)) + C` |
| 242 | `b7790c18` | `Row` | `Tanhshrink(x) = x - tanh(x)` | `x**2 / 2 - ln(cosh(x)) + C` |
| 243 | `92668ace` | `Row` | `Softshrink(x, l) = sign(x)*max(\|x\|-l, 0)` | `sign(x)*(max(\|x\|-l, 0)**2)/2 + C` |
| 244 | `8667f93f` | `Row` | `Hardshrink(x, l) = x if \|x\|>l else 0` | `x**2/2 if \|x\|>l else 0 (up to jump constants) + C` |
| 245 | `a36fdec6` | `Row` | `Threshold(x, th, val)` | `x**2/2 if x>th else val*x + C` |
| 246 | `9850ba86` | `Row` | `RReLU(x)` | `x**2/2 if x>=0 else (a/2)*x**2 + C` |
| 247 | `b6f1339f` | `Row` | `GLU(a, b) = a * s(b)` | `wrt a: (a**2/2)*s(b) + C; wrt b: a*ln(1+e**b) + C` |
| 248 | `ecce7757` | `Row` | `SwiGLU(a, b) = a * swish(b)` | `wrt a: (a**2/2)*swish(b) + C; wrt b: a*(b*ln(1+e**b) + Li_2(-e**b)) + C` |
| 249 | `25e0897f` | `Row` | `GeGLU(a, b) = a * GELU(b)` | `wrt a: (a**2/2)*GELU(b) + C; wrt b: a*((b**2-1)*Phi(b)/2 + b*phi(b)/2) + C` |


#### P02.C03 Softmax Family (vector z, s = softmax(z), s_i = e**(z_i) / sum_k e**(z_k))  (leaves 250..257, 8 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 250 | `c1be99c3` | `Row` | `softmax(z) (vector field wrt z)` | `LogSumExp(z) + C = ln(sum_k e**(z_k)) + C` |
| 251 | `6b819aee` | `Row` | `line integral integral_C softmax(z) . dz` | `ln(sum_k e**(z_k(b))) - ln(sum_k e**(z_k(a)))` |
| 252 | `7dc671f4` | `Row` | `s_i * (delta_ij - s_j) (softmax Jacobian wrt z_j)` | `s_i(z) + C` |
| 253 | `9dfde0b2` | `Row` | `softmax(z / T) (temperature T)` | `T * ln(sum_k e**(z_k / T)) + C` |
| 254 | `0f1bda16` | `Row` | `sparsemax(z)` | `(1/2) * (\|\|z\|\|**2 - \|\|z - sparsemax(z)\|\|**2) + C (convex conjugate potential)` |
| 255 | `fb45ee3c` | `Row` | `entmax_alpha(z)` | `Tsallis entropy conjugate Omega_alpha*(z) + C` |
| 256 | `85736234` | `Row` | `log_softmax(z)_i = z_i - logsumexp(z)` | `line integral wrt z_i: z_i**2/2 - integral logsumexp(z) dz_i` |
| 257 | `9fada742` | `Row` | `s_i - y_i (cross-entropy gradient wrt z)` | `CE(y, s(z)) + C = -sum_i y_i * z_i + logsumexp(z) + C` |


#### P02.C04 Loss Functions  (leaves 258..276, 19 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 258 | `d4375815` | `Row` | `2 * (y_hat - y) (MSE gradient)` | `(y_hat - y)**2 + C` |
| 259 | `e504c539` | `Row` | `(y_hat - y)**2 (MSE)` | `(y_hat - y)**3 / 3 + C` |
| 260 | `7f0ced36` | `Row` | `sign(y_hat - y) (MAE subgradient)` | `\|y_hat - y\| + C` |
| 261 | `fce95a34` | `Row` | `\|y_hat - y\| (MAE)` | `(y_hat - y) * \|y_hat - y\| / 2 + C` |
| 262 | `1a14ba31` | `Row` | `Huber'(e, d) = e if \|e\|<=d else d*sign(e)` | `Huber(e, d) + C = (e**2/2 if \|e\|<=d else d*(\|e\| - d/2)) + C` |
| 263 | `98030167` | `Row` | `Huber(e, d)` | `e**3/6 (\|e\|<=d); sign(e)*d*(e**2/2 - d*\|e\|/2 + d**2/6) (\|e\|>d) + C` |
| 264 | `39d93ae4` | `Row` | `tanh(e) (LogCosh gradient)` | `ln(cosh(e)) + C` |
| 265 | `93eed0c9` | `Row` | `ln(cosh(e)) (LogCosh)` | `(1/2)*e**2 - e*ln(2) + (1/2)*Li_2(-e**(-2*e)) + C (e >= 0)` |
| 266 | `74f10f76` | `Row` | `s(z) - y (BCE with logits gradient)` | `-(y*z - ln(1 + e**z)) + C` |
| 267 | `9f6d019f` | `Row` | `-(y/p - (1-y)/(1-p)) (BCE gradient)` | `-(y*ln(p) + (1-y)*ln(1-p)) + C` |
| 268 | `79a21db1` | `Row` | `-(y/p) (Cross-Entropy gradient wrt p)` | `-y * ln(p) + C` |
| 269 | `a94004f1` | `Row` | `ln(p / q) + 1 (KL(p\|\|q) gradient wrt p)` | `p * ln(p / q) + C` |
| 270 | `bc93f1b1` | `Row` | `-q / p (KL(q\|\|p) gradient wrt p)` | `-q * ln(p) + C` |
| 271 | `922b06ad` | `Row` | `Hinge(y, z) = max(0, 1 - y*z)` | `-(1 - y*z)**2 / (2*y) if 1 - y*z > 0 else 0 + C` |
| 272 | `82454346` | `Row` | `SquaredHinge(y, z) = max(0, 1 - y*z)**2` | `-(1 - y*z)**3 / (3*y) if 1 - y*z > 0 else 0 + C` |
| 273 | `1b83768f` | `Row` | `Wasserstein-1 (1D empirical)` | `integral(-inf..inf) \|F_P(x) - F_Q(x)\| dx` |
| 274 | `292d1f68` | `Row` | `Wasserstein-p (1D)` | `(integral(0..1) \|F_P**(-1)(u) - F_Q**(-1)(u)\|**p du)**(1/p)` |
| 275 | `78714408` | `Row` | `Cosine similarity loss 1 - <u,v>/(\|\|u\|\| \|\|v\|\|)` | `gradient integral wrt u recovers 1 - cos_sim(u, v) + C` |
| 276 | `8cbe1573` | `Row` | `Charbonnier sqrt(e**2 + eps**2)` | `(e/2)*sqrt(e**2 + eps**2) + (eps**2/2)*asinh(e/eps) + C` |


#### P02.C05 Statistics and Probability  (leaves 277..298, 22 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 277 | `f138d8a2` | `Row` | `phi(x) = e**(-x**2/2) / sqrt(2*pi) (std normal PDF)` | `Phi(x) + C = (1/2)*(1 + erf(x/sqrt(2))) + C` |
| 278 | `7cc419c1` | `Row` | `integral(-inf..inf) e**(-a*x**2) dx (a > 0)` | `sqrt(pi / a)` |
| 279 | `6c0ca670` | `Row` | `integral(-inf..inf) e**(-a*x**2 + b*x + c) dx (a > 0)` | `sqrt(pi / a) * e**(b**2/(4*a) + c)` |
| 280 | `85293e35` | `Row` | `integral(-inf..inf) x**(2n) * phi(x) dx (even moment)` | `(2n - 1)!! = (2n)! / (2**n * n!)` |
| 281 | `75d06ad6` | `Row` | `integral(-inf..inf) x**(2n+1) * phi(x) dx (odd moment)` | `0` |
| 282 | `99de8364` | `Row` | `Normal(mu, sigma) PDF` | `(1/2) * (1 + erf((x - mu)/(sigma * sqrt(2)))) + C` |
| 283 | `dd4bd0c2` | `Row` | `Exponential(lambda) PDF = lambda*e**(-lambda*x)` | `1 - e**(-lambda*x) + C (x >= 0)` |
| 284 | `b3587c9f` | `Row` | `Gamma(alpha, beta) PDF` | `gamma_inc(alpha, beta*x) / Gamma(alpha) + C (x >= 0)` |
| 285 | `b8578d40` | `Row` | `Beta(alpha, beta) PDF` | `I_x(alpha, beta) + C = B(x; alpha, beta) / B(alpha, beta) + C` |
| 286 | `0b4eb12c` | `Row` | `Cauchy(x0, gamma) PDF = 1/(pi*gamma*(1 + ((x-x0)/gamma)**2))` | `(1/pi) * atan((x - x0)/gamma) + 1/2 + C` |
| 287 | `525b47d6` | `Row` | `Laplace(mu, b) PDF = (1/(2b))*e**(-\|x-mu\|/b)` | `1/2 + (1/2)*sign(x-mu)*(1 - e**(-\|x-mu\|/b)) + C` |
| 288 | `85162f31` | `Row` | `Logistic(mu, s) PDF` | `1 / (1 + e**(-(x - mu)/s)) + C` |
| 289 | `4fe46e50` | `Row` | `Weibull(k, lambda) PDF` | `1 - e**(-(x/lambda)**k) + C (x >= 0)` |
| 290 | `de776e7a` | `Row` | `Pareto(xm, alpha) PDF = alpha*xm**alpha / x**(alpha+1)` | `1 - (xm/x)**alpha + C (x >= xm)` |
| 291 | `30163410` | `Row` | `LogNormal(mu, sigma) PDF` | `(1/2)*(1 + erf((ln(x) - mu)/(sigma*sqrt(2)))) + C (x > 0)` |
| 292 | `ad26cedd` | `Row` | `Student-t(nu) PDF` | `(1/2) + x*Gamma((nu+1)/2)/(sqrt(nu*pi)*Gamma(nu/2)) * 2F1(1/2, (nu+1)/2; 3/2; -x**2/nu) + C` |
| 293 | `dc35ab23` | `Row` | `Differential entropy: -integral p(x)*ln(p(x)) dx` | `Normal: (1/2)*ln(2*pi*e*sigma**2); Exp: 1 - ln(lambda); Uniform(a,b): ln(b-a)` |
| 294 | `4ac847aa` | `Row` | `Moment Generating Function M_X(t)` | `integral(-inf..inf) e**(t*x) * f_X(x) dx` |
| 295 | `6b701cbf` | `Row` | `Characteristic Function phi_X(t)` | `integral(-inf..inf) e**(i*t*x) * f_X(x) dx` |
| 296 | `80bffbe4` | `Row` | `Expectation E[g(X)]` | `integral(-inf..inf) g(x) * dF_X(x)` |
| 297 | `01f912b4` | `Row` | `KL Divergence D_KL(P \|\| Q)` | `integral p(x) * ln(p(x) / q(x)) dx` |
| 298 | `9251d840` | `Row` | `Fisher Information I(theta)` | `integral ((d/dtheta ln p(x\|theta))**2) * p(x\|theta) dx` |


#### P02.C06 Special Functions  (leaves 299..351, 53 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 299 | `2bfb4056` | `Row` | `Gamma(x) * psi(x)` | `Gamma(x) + C` |
| 300 | `87e2f4b0` | `Row` | `ln(Gamma(x))` | `integral(0..x) ln(Gamma(t)) dt = Barnes G-function relation: (x-1)*ln(Gamma(x)) - ln(G(x)) + ...` |
| 301 | `a2d955f9` | `Row` | `psi(x) (digamma)` | `ln(Gamma(x)) + C` |
| 302 | `297716ab` | `Row` | `psi_m(x) (polygamma m >= 1)` | `psi_(m-1)(x) + C` |
| 303 | `60ab8eb0` | `Row` | `Gamma(a, x) (upper incomplete gamma)` | `x * Gamma(a, x) - Gamma(a+1, x) + C` |
| 304 | `35fb0b81` | `Row` | `gamma(a, x) (lower incomplete gamma)` | `x * gamma(a, x) - gamma(a+1, x) + C` |
| 305 | `f4196da5` | `Row` | `B(x, y) (integral rep)` | `integral(0..1) t**(x-1) * (1-t)**(y-1) dt` |
| 306 | `38a4af47` | `Row` | `B(x; a, b) (incomplete beta)` | `integral(0..x) t**(a-1) * (1-t)**(b-1) dt` |
| 307 | `46f0769b` | `Row` | `erf(x)` | `x * erf(x) + e**(-x**2) / sqrt(pi) + C` |
| 308 | `f3898c68` | `Row` | `erfc(x)` | `x * erfc(x) - e**(-x**2) / sqrt(pi) + C` |
| 309 | `7c4b0f1e` | `Row` | `erfi(x)` | `x * erfi(x) - e**(x**2) / sqrt(pi) + C` |
| 310 | `058c7947` | `Row` | `Dawson F(x) = e**(-x**2) * integral(0..x) e**(t**2) dt` | `integral(0..x) F(t) dt = (x**2/2) * 2F2(1,1; 3/2,2; -x**2)` |
| 311 | `533e73fc` | `Row` | `J_0(x) (Bessel 1st kind order 0)` | `x*J_0(x) + (pi*x/2)*(J_1(x)*H_0(x) - J_0(x)*H_1(x)) + C (H_n = Struve)` |
| 312 | `4997cdec` | `Row` | `J_1(x)` | `-J_0(x) + C` |
| 313 | `3049892e` | `Row` | `x**n * J_(n-1)(x)` | `x**n * J_n(x) + C` |
| 314 | `d2cff4de` | `Row` | `x**(-n) * J_(n+1)(x)` | `-x**(-n) * J_n(x) + C` |
| 315 | `7106726a` | `Row` | `Y_1(x) (Bessel 2nd kind)` | `-Y_0(x) + C` |
| 316 | `f16b3eb5` | `Row` | `I_1(x) (Modified Bessel 1st kind)` | `I_0(x) + C` |
| 317 | `47bd757b` | `Row` | `K_1(x) (Modified Bessel 2nd kind)` | `-K_0(x) + C` |
| 318 | `7287f925` | `Row` | `x**n * I_(n-1)(x)` | `x**n * I_n(x) + C` |
| 319 | `2912535b` | `Row` | `x**n * K_(n-1)(x)` | `-x**n * K_n(x) + C` |
| 320 | `3b3453c8` | `Row` | `Ai(x) (Airy)` | `pi*(Ai(x)*Gi'(x) - Ai'(x)*Gi(x)) + C (Scorer Gi); integral(0..inf) Ai(t) dt = 1/3` |
| 321 | `c295c473` | `Row` | `Ai'(x)` | `Ai(x) + C` |
| 322 | `e27acf38` | `Row` | `Bi'(x)` | `Bi(x) + C` |
| 323 | `d9fedaf0` | `Row` | `x * Ai(x)` | `Ai'(x) + C` |
| 324 | `8cfc1c31` | `Row` | `x * Bi(x)` | `Bi'(x) + C` |
| 325 | `fe41df92` | `Row` | `P_n(x) (Legendre)` | `(P_(n+1)(x) - P_(n-1)(x)) / (2*n + 1) + C (n >= 1)` |
| 326 | `b973f05b` | `Row` | `T_n(x) (Chebyshev 1st kind)` | `(T_(n+1)(x)/(n+1) - T_(n-1)(x)/(n-1)) / 2 + C (n >= 2)` |
| 327 | `359f7912` | `Row` | `U_n(x) (Chebyshev 2nd kind)` | `T_(n+1)(x) / (n + 1) + C` |
| 328 | `e15a462c` | `Row` | `H_n(x) (physicist Hermite)` | `H_(n+1)(x) / (2*(n + 1)) + C` |
| 329 | `b9dfbbb0` | `Row` | `He_n(x) (probabilist Hermite)` | `He_(n+1)(x) / (n + 1) + C` |
| 330 | `0769a27d` | `Row` | `L_n(x) (Laguerre)` | `L_n(x) - L_(n+1)(x) + C` |
| 331 | `b830f2a7` | `Row` | `1 / sqrt((1 - x**2)*(1 - k**2*x**2))` | `F(asin(x), k) + C (elliptic integral 1st kind)` |
| 332 | `3b01ccf3` | `Row` | `sqrt(1 - k**2*x**2) / sqrt(1 - x**2)` | `E(asin(x), k) + C (elliptic integral 2nd kind)` |
| 333 | `7a79cd22` | `Row` | `K(k) (complete elliptic 1st kind)` | `integral(0..pi/2) dtheta / sqrt(1 - k**2 * sin(theta)**2)` |
| 334 | `089eda40` | `Row` | `E(k) (complete elliptic 2nd kind)` | `integral(0..pi/2) sqrt(1 - k**2 * sin(theta)**2) dtheta` |
| 335 | `5c68dc05` | `Row` | `Li_n(x) / x` | `Li_(n+1)(x) + C` |
| 336 | `5ff39b87` | `Row` | `ln(1 - x) / x` | `-Li_2(x) + C` |
| 337 | `be795733` | `Row` | `Li_2(x) (dilogarithm)` | `x * Li_2(x) - (1 - x) * ln(1 - x) - x + C` |
| 338 | `cb905370` | `Row` | `Si(x)` | `x * Si(x) + cos(x) + C` |
| 339 | `cbea9ae0` | `Row` | `Ci(x)` | `x * Ci(x) - sin(x) + C` |
| 340 | `75eef3ac` | `Row` | `Shi(x)` | `x * Shi(x) - cosh(x) + C` |
| 341 | `95aa193c` | `Row` | `Chi(x)` | `x * Chi(x) - sinh(x) + C` |
| 342 | `6536372e` | `Row` | `Ei(x)` | `x * Ei(x) - e**x + C` |
| 343 | `843dca2d` | `Row` | `li(x)` | `x * li(x) - Ei(2*ln(x)) + C` |
| 344 | `aee2f942` | `Row` | `S(x) (Fresnel sine)` | `x * S(x) + cos(pi*x**2/2) / pi + C` |
| 345 | `8e3ca438` | `Row` | `C(x) (Fresnel cosine)` | `x * C(x) - sin(pi*x**2/2) / pi + C` |
| 346 | `ec96435c` | `Row` | `sin(pi*x**2 / 2)` | `S(x) + C` |
| 347 | `60ea9fbf` | `Row` | `cos(pi*x**2 / 2)` | `C(x) + C` |
| 348 | `f5343efb` | `Row` | `2F1(a, b; c; x)` | `((c - 1) / ((a - 1)*(b - 1))) * 2F1(a-1, b-1; c-1; x) + C` |
| 349 | `fea7fe7b` | `Row` | `1F1(a; b; x)` | `((b - 1) / (a - 1)) * 1F1(a-1; b-1; x) + C` |
| 350 | `2a1afdcd` | `Row` | `zeta(s) wrt s` | `no elementary closed form; s - sum_(n=2..inf) 1/(n**s * ln(n)) + C (s > 1)` |
| 351 | `e5a0989c` | `Row` | `W(x) (Lambert W)` | `x * (W(x) - 1 + 1/W(x)) + C` |


#### P02.C07 Vector and Matrix Calculus (antiderivatives and scalar potentials)  (leaves 352..372, 21 leaves)

| ord | key | kind | expression | integral / potential |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 352 | `cc752317` | `Row` | `a (constant vector field wrt x)` | `a^T * x + C` |
| 353 | `1e944c7b` | `Row` | `2 * x (wrt x)` | `x^T * x + C = \|\|x\|\|_2**2 + C` |
| 354 | `4a0fc8a1` | `Row` | `x / \|\|x\|\|_2 (wrt x)` | `\|\|x\|\|_2 + C` |
| 355 | `c8ad48e8` | `Row` | `p * \|\|x\|\|_2**(p-2) * x (wrt x)` | `\|\|x\|\|_2**p + C` |
| 356 | `73a4cba3` | `Row` | `sign(x) (wrt x)` | `\|\|x\|\|_1 + C` |
| 357 | `8859c909` | `Row` | `(A + A^T) * x (wrt x)` | `x^T * A * x + C` |
| 358 | `60e92ce5` | `Row` | `A * y (wrt x)` | `x^T * A * y + C` |
| 359 | `5fd4f079` | `Row` | `A^T * (A*x - b) (wrt x)` | `(1/2) * \|\|A*x - b\|\|_2**2 + C` |
| 360 | `92938a82` | `Row` | `-(x - a) / \|\|x - a\|\|_2**3 (wrt x)` | `1 / \|\|x - a\|\|_2 + C (Newtonian potential)` |
| 361 | `0bcdfcd1` | `Row` | `x / \|\|x\|\|_2**2 (wrt x)` | `ln(\|\|x\|\|_2) + C` |
| 362 | `d5fc5de9` | `Row` | `A^T (constant matrix wrt X)` | `tr(A * X) + C` |
| 363 | `7d06f19f` | `Row` | `A (constant matrix wrt X)` | `tr(X^T * A) + C` |
| 364 | `aa897049` | `Row` | `(A + A^T) * X (wrt X)` | `tr(X^T * A * X) + C` |
| 365 | `7819e130` | `Row` | `A^T * B^T (wrt X)` | `tr(A * X * B) + C` |
| 366 | `81839839` | `Row` | `2 * X^T (wrt X)` | `tr(X**2) + C` |
| 367 | `34382875` | `Row` | `n * (X^T)**(n-1) (wrt X)` | `tr(X**n) + C` |
| 368 | `4623eaa5` | `Row` | `X**(-T) (wrt X, det(X) > 0)` | `ln(det(X)) + C = tr(ln(X)) + C` |
| 369 | `bbe79a6f` | `Row` | `det(X) * X**(-T) (wrt X)` | `det(X) + C` |
| 370 | `4c9e9653` | `Row` | `(e**X)^T (wrt X)` | `tr(e**X) + C` |
| 371 | `3a10cf88` | `Row` | `e**(t*A) (wrt t)` | `A**(-1) * (e**(t*A) - I) + C (invertible A)` |
| 372 | `e955d7c7` | `Row` | `integral(0..inf) e**(s*A) * Q * e**(s*A^T) ds` | `P solving Lyapunov A*P + P*A^T + Q = 0 (Hurwitz A)` |


### Part P03 — INTEGRAL CALCULATOR COVERAGE  (leaves 373..542)


#### P03.C01 Core Integration Rules (explicit forms)  (leaves 373..382, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 373 | `df48bf85` | `Rule` | `Constant Factor Rule: integral(c * u dx)` | `c * integral(u dx)` |
| 374 | `1f6a2230` | `Rule` | `Sum Rule: integral((u + v) dx)` | `integral(u dx) + integral(v dx)` |
| 375 | `6ca3a9e4` | `Rule` | `Difference Rule: integral((u - v) dx)` | `integral(u dx) - integral(v dx)` |
| 376 | `9272200c` | `Rule` | `Integration by Parts: integral(u * dv)` | `u * v - integral(v * du)` |
| 377 | `d97a625d` | `Rule` | `u-Substitution: integral(f(u(x)) * u'(x) dx)` | `F(u(x)) + C, where F' = f` |
| 378 | `da0fc1ff` | `Rule` | `Partial Fractions Decomposition: integral(P(x)/Q(x) dx)` | `polynomial + sum A_i/(x-r_i)**k + sum (B_j*x + C_j)/(x**2 + p_j*x + q_j)**m` |
| 379 | `84efaea9` | `Rule` | `Trigonometric Substitution: sqrt(a**2-x**2)` | `x=a*sin(t); sqrt(a**2+x**2) -> x=a*tan(t); sqrt(x**2-a**2) -> x=a*sec(t)` |
| 380 | `9e5252d8` | `Rule` | `Weierstrass (Half-Angle) Substitution: t = tan(x/2)` | `sin(x)=2t/(1+t**2), cos(x)=(1-t**2)/(1+t**2), dx=2/(1+t**2) dt` |
| 381 | `818df6e5` | `Rule` | `Negation: integral(-u dx)` | `-integral(u dx)` |
| 382 | `903d9ff1` | `Rule` | `Symmetry on [-a, a]: even f(-x)=f(x)` | `2*integral(0..a) f(x) dx; odd f(-x)=-f(x) -> 0` |


#### P03.C02 Basic and Algebraic  (leaves 383..412, 30 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 383 | `350ca8af` | `Row` | `0` | `C` |
| 384 | `74ed90b3` | `Row` | `a (constant)` | `a * x + C` |
| 385 | `fd0c5087` | `Row` | `x` | `x**2 / 2 + C` |
| 386 | `c9d15617` | `Row` | `a * x + b` | `a * x**2 / 2 + b * x + C` |
| 387 | `4465d0a8` | `Row` | `x**n (n != -1)` | `x**(n+1) / (n+1) + C` |
| 388 | `9d5607a3` | `Row` | `(a*x + b)**n (n != -1)` | `(a*x + b)**(n+1) / (a * (n+1)) + C` |
| 389 | `e40df34c` | `Row` | `1 / (a*x + b)` | `ln(\|a*x + b\|) / a + C` |
| 390 | `f0d4f718` | `Row` | `1 / (a*x + b)**n (n != 1)` | `-1 / (a * (n-1) * (a*x + b)**(n-1)) + C` |
| 391 | `15cc42d4` | `Row` | `1 / (x**2 + a**2)` | `(1/a) * atan(x/a) + C` |
| 392 | `fa6a08f2` | `Row` | `1 / (x**2 - a**2)` | `(1/(2*a)) * ln(\|(x - a)/(x + a)\|) + C` |
| 393 | `f59d9854` | `Row` | `1 / (a**2 - x**2)` | `(1/(2*a)) * ln(\|(a + x)/(a - x)\|) + C` |
| 394 | `dc3f3f2b` | `Row` | `x / (x**2 + a**2)` | `(1/2) * ln(x**2 + a**2) + C` |
| 395 | `25d8306d` | `Row` | `x / (x**2 - a**2)` | `(1/2) * ln(\|x**2 - a**2\|) + C` |
| 396 | `22602083` | `Row` | `1 / ((x - a)*(x - b)) (a != b)` | `(1/(a - b)) * ln(\|(x - a)/(x - b)\|) + C` |
| 397 | `4019dbc6` | `Row` | `1 / (x**2 + a**2)**2` | `x / (2*a**2*(x**2 + a**2)) + (1/(2*a**3)) * atan(x/a) + C` |
| 398 | `1b124dfa` | `Row` | `sqrt(a*x + b)` | `(2 / (3*a)) * (a*x + b)**(3/2) + C` |
| 399 | `664b76de` | `Row` | `1 / sqrt(a*x + b)` | `(2/a) * sqrt(a*x + b) + C` |
| 400 | `617ebb2a` | `Row` | `1 / sqrt(a**2 - x**2)` | `asin(x/a) + C (a > 0)` |
| 401 | `9075e326` | `Row` | `1 / sqrt(x**2 + a**2)` | `asinh(x/a) + C = ln(x + sqrt(x**2 + a**2)) + C` |
| 402 | `bbb49500` | `Row` | `1 / sqrt(x**2 - a**2)` | `ln(\|x + sqrt(x**2 - a**2)\|) + C` |
| 403 | `59e68fbe` | `Row` | `sqrt(a**2 - x**2)` | `(x/2) * sqrt(a**2 - x**2) + (a**2 / 2) * asin(x/a) + C` |
| 404 | `e0f59282` | `Row` | `sqrt(x**2 + a**2)` | `(x/2) * sqrt(x**2 + a**2) + (a**2 / 2) * ln(x + sqrt(x**2 + a**2)) + C` |
| 405 | `82513324` | `Row` | `sqrt(x**2 - a**2)` | `(x/2) * sqrt(x**2 - a**2) - (a**2 / 2) * ln(\|x + sqrt(x**2 - a**2)\|) + C` |
| 406 | `4dd72ff3` | `Row` | `1 / (x * sqrt(x**2 - a**2))` | `(1/a) * asec(\|x\|/a) + C` |
| 407 | `728ac5c1` | `Row` | `1 / (x * sqrt(a**2 - x**2))` | `-(1/a) * ln((a + sqrt(a**2 - x**2))/\|x\|) + C` |
| 408 | `32807c05` | `Row` | `1 / (x * sqrt(x**2 + a**2))` | `-(1/a) * ln((a + sqrt(x**2 + a**2))/\|x\|) + C` |
| 409 | `607e85df` | `Row` | `u'(x) * u(x)**n (n != -1)` | `u(x)**(n+1) / (n+1) + C` |
| 410 | `a90c1567` | `Row` | `u'(x) / u(x)` | `ln(\|u(x)\|) + C` |
| 411 | `5884918a` | `Row` | `u'(x) / sqrt(u(x))` | `2 * sqrt(u(x)) + C` |
| 412 | `a30a9107` | `Row` | `x**x * (ln(x) + 1)` | `x**x + C` |


#### P03.C03 Exponentials and Logarithms  (leaves 413..433, 21 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 413 | `18f5668c` | `Row` | `e**x` | `e**x + C` |
| 414 | `b8aec5ab` | `Row` | `e**(a*x + b)` | `e**(a*x + b) / a + C` |
| 415 | `2b636bd0` | `Row` | `a**x` | `a**x / ln(a) + C` |
| 416 | `e74f50b6` | `Row` | `a**(k*x)` | `a**(k*x) / (k * ln(a)) + C` |
| 417 | `d53cccdb` | `Row` | `u'(x) * e**u(x)` | `e**u(x) + C` |
| 418 | `11c37cd7` | `Row` | `u'(x) * a**u(x)` | `a**u(x) / ln(a) + C` |
| 419 | `d8c7bef2` | `Row` | `x * e**(a*x)` | `(a*x - 1) * e**(a*x) / a**2 + C` |
| 420 | `ffaa699a` | `Row` | `x**2 * e**(a*x)` | `(a**2*x**2 - 2*a*x + 2) * e**(a*x) / a**3 + C` |
| 421 | `146c4626` | `Row` | `x**n * e**(a*x)` | `e**(a*x) * sum_(k=0..n) (-1)**k * n!/((n-k)! * a**(k+1)) * x**(n-k) + C` |
| 422 | `5f8ca2df` | `Row` | `e**(a*x) * sin(b*x)` | `e**(a*x) * (a*sin(b*x) - b*cos(b*x)) / (a**2 + b**2) + C` |
| 423 | `87213484` | `Row` | `e**(a*x) * cos(b*x)` | `e**(a*x) * (a*cos(b*x) + b*sin(b*x)) / (a**2 + b**2) + C` |
| 424 | `4ef8305d` | `Row` | `1 / (1 + e**x)` | `x - ln(1 + e**x) + C` |
| 425 | `5c40280f` | `Row` | `1 / (a + b*e**(c*x))` | `x/a - ln(\|a + b*e**(c*x)\|)/(a*c) + C` |
| 426 | `29453cfa` | `Row` | `ln(x)` | `x * ln(x) - x + C` |
| 427 | `2ef271aa` | `Row` | `ln(a*x + b)` | `((a*x + b)/a) * ln(a*x + b) - x + C` |
| 428 | `de6527d5` | `Row` | `x**n * ln(x) (n != -1)` | `x**(n+1) / (n+1) * (ln(x) - 1/(n+1)) + C` |
| 429 | `ec0d4f95` | `Row` | `ln(x) / x` | `ln(x)**2 / 2 + C` |
| 430 | `b84959bc` | `Row` | `ln(x)**n / x (n != -1)` | `ln(x)**(n+1) / (n+1) + C` |
| 431 | `dfb56e75` | `Row` | `1 / (x * ln(x))` | `ln(\|ln(x)\|) + C` |
| 432 | `c1fc6563` | `Row` | `log_b(x)` | `(x * ln(x) - x) / ln(b) + C` |
| 433 | `5177d840` | `Row` | `ln(x)**n` | `x * sum_(k=0..n) (-1)**k * n!/(n-k)! * ln(x)**(n-k) + C` |


#### P03.C04 Trigonometry (u = u(x))  (leaves 434..459, 26 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 434 | `3e55e6c4` | `Row` | `sin(x)` | `-cos(x) + C` |
| 435 | `b642425f` | `Row` | `cos(x)` | `sin(x) + C` |
| 436 | `b63d5643` | `Row` | `tan(x)` | `-ln(\|cos(x)\|) + C` |
| 437 | `939f8a68` | `Row` | `cot(x)` | `ln(\|sin(x)\|) + C` |
| 438 | `dea669d1` | `Row` | `sec(x)` | `ln(\|sec(x) + tan(x)\|) + C` |
| 439 | `1d11583b` | `Row` | `csc(x)` | `-ln(\|csc(x) + cot(x)\|) + C` |
| 440 | `662724d9` | `Row` | `sec(x)**2` | `tan(x) + C` |
| 441 | `b44d23fb` | `Row` | `csc(x)**2` | `-cot(x) + C` |
| 442 | `29a2984f` | `Row` | `sec(x) * tan(x)` | `sec(x) + C` |
| 443 | `dbd672ae` | `Row` | `csc(x) * cot(x)` | `-csc(x) + C` |
| 444 | `670f4b36` | `Row` | `sin(x)**2` | `x/2 - sin(2*x)/4 + C` |
| 445 | `96974817` | `Row` | `cos(x)**2` | `x/2 + sin(2*x)/4 + C` |
| 446 | `69eff213` | `Row` | `tan(x)**2` | `tan(x) - x + C` |
| 447 | `167522a2` | `Row` | `cot(x)**2` | `-cot(x) - x + C` |
| 448 | `65272346` | `Row` | `sec(x)**3` | `(1/2) * (sec(x)*tan(x) + ln(\|sec(x) + tan(x)\|)) + C` |
| 449 | `b34d2268` | `Row` | `csc(x)**3` | `-(1/2) * (csc(x)*cot(x) + ln(\|csc(x) + cot(x)\|)) + C` |
| 450 | `2ee3a256` | `Row` | `sin(x)**n (reduction)` | `-(1/n)*sin(x)**(n-1)*cos(x) + ((n-1)/n)*integral(sin(x)**(n-2) dx)` |
| 451 | `4a9a49dd` | `Row` | `cos(x)**n (reduction)` | `(1/n)*cos(x)**(n-1)*sin(x) + ((n-1)/n)*integral(cos(x)**(n-2) dx)` |
| 452 | `5f385139` | `Row` | `tan(x)**n (reduction)` | `tan(x)**(n-1)/(n-1) - integral(tan(x)**(n-2) dx)` |
| 453 | `5edf1f1b` | `Row` | `sec(x)**n (reduction)` | `sec(x)**(n-2)*tan(x)/(n-1) + ((n-2)/(n-1))*integral(sec(x)**(n-2) dx)` |
| 454 | `6219fdbd` | `Row` | `sin(a*x) * cos(b*x) (a != +-b)` | `-cos((a+b)*x)/(2*(a+b)) - cos((a-b)*x)/(2*(a-b)) + C` |
| 455 | `4920ce9a` | `Row` | `sin(a*x) * sin(b*x) (a != +-b)` | `sin((a-b)*x)/(2*(a-b)) - sin((a+b)*x)/(2*(a+b)) + C` |
| 456 | `88bc4284` | `Row` | `cos(a*x) * cos(b*x) (a != +-b)` | `sin((a-b)*x)/(2*(a-b)) + sin((a+b)*x)/(2*(a+b)) + C` |
| 457 | `a3bed6c1` | `Row` | `u'(x) * sin(u(x))` | `-cos(u(x)) + C` |
| 458 | `dff9a9bc` | `Row` | `u'(x) * cos(u(x))` | `sin(u(x)) + C` |
| 459 | `acd7f08c` | `Row` | `u'(x) * sec(u(x))**2` | `tan(u(x)) + C` |


#### P03.C05 Inverse Trigonometry  (leaves 460..471, 12 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 460 | `1131f40d` | `Row` | `asin(x)` | `x * asin(x) + sqrt(1 - x**2) + C` |
| 461 | `f8e42b9a` | `Row` | `acos(x)` | `x * acos(x) - sqrt(1 - x**2) + C` |
| 462 | `67f041ba` | `Row` | `atan(x)` | `x * atan(x) - (1/2) * ln(1 + x**2) + C` |
| 463 | `5e07e0cd` | `Row` | `acot(x)` | `x * acot(x) + (1/2) * ln(1 + x**2) + C` |
| 464 | `3a9db620` | `Row` | `asec(x)` | `x * asec(x) - sign(x) * ln(\|x + sqrt(x**2 - 1)\|) + C` |
| 465 | `3078618e` | `Row` | `acsc(x)` | `x * acsc(x) + sign(x) * ln(\|x + sqrt(x**2 - 1)\|) + C` |
| 466 | `6c68abe5` | `Row` | `asin(x/a)` | `x * asin(x/a) + sqrt(a**2 - x**2) + C (a > 0)` |
| 467 | `439cb706` | `Row` | `atan(x/a)` | `x * atan(x/a) - (a/2) * ln(a**2 + x**2) + C` |
| 468 | `8ffc614c` | `Row` | `x * atan(x)` | `((x**2 + 1)/2) * atan(x) - x/2 + C` |
| 469 | `0caeca7b` | `Row` | `x * asin(x)` | `((2*x**2 - 1)/4) * asin(x) + (x/4) * sqrt(1 - x**2) + C` |
| 470 | `3d64dc74` | `Row` | `u'(x) / sqrt(1 - u(x)**2)` | `asin(u(x)) + C` |
| 471 | `2eb6e62c` | `Row` | `u'(x) / (1 + u(x)**2)` | `atan(u(x)) + C` |


#### P03.C06 Hyperbolic  (leaves 472..487, 16 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 472 | `2f1d363a` | `Row` | `sinh(x)` | `cosh(x) + C` |
| 473 | `4f4be8df` | `Row` | `cosh(x)` | `sinh(x) + C` |
| 474 | `07e35f5b` | `Row` | `tanh(x)` | `ln(cosh(x)) + C` |
| 475 | `5d172816` | `Row` | `coth(x)` | `ln(\|sinh(x)\|) + C` |
| 476 | `f980fdb5` | `Row` | `sech(x)` | `atan(sinh(x)) + C = 2*atan(e**x) + C` |
| 477 | `25876633` | `Row` | `csch(x)` | `ln(\|tanh(x/2)\|) + C` |
| 478 | `773ad335` | `Row` | `sech(x)**2` | `tanh(x) + C` |
| 479 | `a5bacd03` | `Row` | `csch(x)**2` | `-coth(x) + C` |
| 480 | `a34b0123` | `Row` | `sech(x) * tanh(x)` | `-sech(x) + C` |
| 481 | `1d8596f0` | `Row` | `csch(x) * coth(x)` | `-csch(x) + C` |
| 482 | `56856554` | `Row` | `sinh(x)**2` | `sinh(2*x)/4 - x/2 + C` |
| 483 | `c2d68f97` | `Row` | `cosh(x)**2` | `sinh(2*x)/4 + x/2 + C` |
| 484 | `7a9e6e1b` | `Row` | `tanh(x)**2` | `x - tanh(x) + C` |
| 485 | `ae9be9d8` | `Row` | `coth(x)**2` | `x - coth(x) + C` |
| 486 | `03b14449` | `Row` | `u'(x) * sinh(u(x))` | `cosh(u(x)) + C` |
| 487 | `8f1f4afe` | `Row` | `u'(x) * cosh(u(x))` | `sinh(u(x)) + C` |


#### P03.C07 Inverse Hyperbolic  (leaves 488..496, 9 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 488 | `d4c040c9` | `Row` | `asinh(x)` | `x * asinh(x) - sqrt(x**2 + 1) + C` |
| 489 | `858a0fcc` | `Row` | `acosh(x)` | `x * acosh(x) - sqrt(x**2 - 1) + C (x > 1)` |
| 490 | `b59148ec` | `Row` | `atanh(x)` | `x * atanh(x) + (1/2) * ln(1 - x**2) + C (\|x\| < 1)` |
| 491 | `e7fb4489` | `Row` | `acoth(x)` | `x * acoth(x) + (1/2) * ln(x**2 - 1) + C (\|x\| > 1)` |
| 492 | `53f0d4ee` | `Row` | `asech(x)` | `x * asech(x) + asin(x) + C (0 < x < 1)` |
| 493 | `09184c98` | `Row` | `acsch(x)` | `x * acsch(x) + sign(x) * asinh(x) + C (x != 0)` |
| 494 | `e7b5d2ca` | `Row` | `u'(x) / sqrt(u(x)**2 + 1)` | `asinh(u(x)) + C` |
| 495 | `2a876b34` | `Row` | `u'(x) / sqrt(u(x)**2 - 1)` | `acosh(u(x)) + C` |
| 496 | `4073893a` | `Row` | `u'(x) / (1 - u(x)**2)` | `atanh(u(x)) + C (\|u\| < 1)` |


#### P03.C08 Error Functions (erf family; z = z(x))  (leaves 497..506, 10 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 497 | `05fe6c40` | `Row` | `e**(-x**2)` | `(sqrt(pi)/2) * erf(x) + C` |
| 498 | `10c3e445` | `Row` | `e**(x**2)` | `(sqrt(pi)/2) * erfi(x) + C` |
| 499 | `41eda2d7` | `Row` | `e**(-a*x**2) (a > 0)` | `(1/2) * sqrt(pi/a) * erf(sqrt(a)*x) + C` |
| 500 | `4abdad0a` | `Row` | `e**(-a*x**2 - b*x - c) (a > 0)` | `(1/2)*sqrt(pi/a)*e**(b**2/(4*a) - c)*erf(sqrt(a)*(x + b/(2*a))) + C` |
| 501 | `46f0769b` | `Row` | `erf(x)` | `x * erf(x) + e**(-x**2) / sqrt(pi) + C` |
| 502 | `f3898c68` | `Row` | `erfc(x)` | `x * erfc(x) - e**(-x**2) / sqrt(pi) + C` |
| 503 | `7c4b0f1e` | `Row` | `erfi(x)` | `x * erfi(x) - e**(x**2) / sqrt(pi) + C` |
| 504 | `1907a6a5` | `Row` | `x * erf(x)` | `((2*x**2 - 1)/4)*erf(x) + (x/(2*sqrt(pi)))*e**(-x**2) + C` |
| 505 | `bf70f337` | `Row` | `erf(a*x + b)` | `(x + b/a)*erf(a*x + b) + e**(-(a*x + b)**2)/(a*sqrt(pi)) + C` |
| 506 | `4aefa233` | `Row` | `z'(x) * e**(-z(x)**2)` | `(sqrt(pi)/2) * erf(z(x)) + C` |


#### P03.C09 Gamma and Beta (u = u(x))  (leaves 507..514, 8 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 507 | `2bfb4056` | `Row` | `Gamma(x) * psi(x)` | `Gamma(x) + C` |
| 508 | `cf219d02` | `Row` | `psi(x)` | `ln(Gamma(x)) + C` |
| 509 | `f07a4e9e` | `Row` | `psi_1(x)` | `psi(x) + C` |
| 510 | `b4e8d488` | `Row` | `psi_n(x) (n >= 1)` | `psi_(n-1)(x) + C` |
| 511 | `509777c1` | `Row` | `u'(x) * Gamma(u(x)) * psi(u(x))` | `Gamma(u(x)) + C` |
| 512 | `ff52526b` | `Row` | `u'(x) * psi(u(x))` | `ln(Gamma(u(x))) + C` |
| 513 | `62882f43` | `Row` | `integral(0..inf) t**(x-1) * e**(-t) dt` | `Gamma(x) (Re(x) > 0)` |
| 514 | `f3f7097b` | `Row` | `integral(0..1) t**(x-1) * (1-t)**(y-1) dt` | `B(x, y) = Gamma(x)*Gamma(y)/Gamma(x+y)` |


#### P03.C10 Lambert W, Polygamma  (leaves 515..519, 5 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 515 | `ff46e1fd` | `Row` | `W(x)` | `x * (W(x) - 1 + 1/W(x)) + C = (W(x)**2 - W(x) + 1) * e**(W(x)) + C` |
| 516 | `c3553daa` | `Row` | `W(x) / x` | `W(x) + W(x)**2 / 2 + C` |
| 517 | `e93ae555` | `Row` | `1 / (x * (1 + W(x)))` | `ln(W(x)) + C` |
| 518 | `8411f442` | `Row` | `W(e**x)` | `W(e**x) + W(e**x)**2 / 2 + C` |
| 519 | `0a03d3be` | `Row` | `psi_m(a*x + b) (m >= 1)` | `psi_(m-1)(a*x + b) / a + C` |


#### P03.C11 Integral Functions (Fresnel, Polylogarithm, Si/Ci/Shi/Chi) and Definite Benchmarks  (leaves 520..542, 23 leaves)

| ord | key | kind | expression | integral |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 520 | `c91d10ab` | `Row` | `sin(x) / x` | `Si(x) + C` |
| 521 | `51b660f8` | `Row` | `cos(x) / x` | `Ci(x) + C` |
| 522 | `30ebd455` | `Row` | `sinh(x) / x` | `Shi(x) + C` |
| 523 | `fd04ab78` | `Row` | `cosh(x) / x` | `Chi(x) + C` |
| 524 | `76d73833` | `Row` | `e**x / x` | `Ei(x) + C` |
| 525 | `7c6d6a66` | `Row` | `1 / ln(x)` | `li(x) + C` |
| 526 | `ec96435c` | `Row` | `sin(pi*x**2 / 2)` | `S(x) + C (Fresnel S)` |
| 527 | `60ea9fbf` | `Row` | `cos(pi*x**2 / 2)` | `C(x) + C (Fresnel C)` |
| 528 | `c6e94101` | `Row` | `S(x)` | `x * S(x) + cos(pi*x**2/2) / pi + C` |
| 529 | `84749d11` | `Row` | `C(x)` | `x * C(x) - sin(pi*x**2/2) / pi + C` |
| 530 | `5c68dc05` | `Row` | `Li_n(x) / x` | `Li_(n+1)(x) + C` |
| 531 | `5ff39b87` | `Row` | `ln(1 - x) / x` | `-Li_2(x) + C` |
| 532 | `3cf229d6` | `Row` | `integral(0..inf) sin(x)/x dx (Dirichlet)` | `pi / 2` |
| 533 | `43bc0438` | `Row` | `integral(0..inf) (sin(x)/x)**2 dx` | `pi / 2` |
| 534 | `b07cad98` | `Row` | `integral(0..inf) e**(-x**2) dx (Gaussian)` | `sqrt(pi) / 2` |
| 535 | `00f12a74` | `Row` | `integral(0..inf) sin(x**2) dx (Fresnel)` | `sqrt(pi / 8)` |
| 536 | `1647aa97` | `Row` | `integral(0..inf) cos(x**2) dx (Fresnel)` | `sqrt(pi / 8)` |
| 537 | `baf14217` | `Row` | `integral(0..inf) (f(a*x) - f(b*x))/x dx (Frullani)` | `(f(inf) - f(0)) * ln(a / b)` |
| 538 | `82728e58` | `Row` | `integral(0..pi/2) sin(x)**n dx (Wallis)` | `sqrt(pi)/2 * Gamma((n+1)/2) / Gamma(n/2 + 1)` |
| 539 | `d88457ac` | `Row` | `integral(0..inf) x**(s-1) / (e**x - 1) dx` | `Gamma(s) * zeta(s) (Re(s) > 1)` |
| 540 | `8aa658c2` | `Row` | `integral(0..inf) x**(s-1) / (e**x + 1) dx` | `(1 - 2**(1-s)) * Gamma(s) * zeta(s) (Re(s) > 0)` |
| 541 | `0cde92ef` | `Row` | `integral(0..1) x**(-x) dx (Sophomore's dream)` | `sum_(n=1..inf) n**(-n)` |
| 542 | `44895d4f` | `Row` | `integral(0..1) x**x dx (Sophomore's dream 2)` | `sum_(n=1..inf) (-1)**(n-1) * n**(-n)` |


### Part P04 — SENTINEL ACTIVATION LIBRARY (deep_learning/activations)  (leaves 543..860)


#### P04.C01 Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants)  (leaves 543..629, 87 leaves)

| ord | key | kind | expression | integral and notes |
|---:|:---|:---|:---|:---|
| | | | **ReLU family (z = ai*x+bi; derivatives are wrt x; Parametric* variants identical with per-channel ai,bi)** | |
| 543 | `c50324ea` | `Row` | `ReLU (=ReLUActivation): max(0,z); z=ai*x+bi` | `(1/ai) * (0.5*z**2 if z>0 else 0) + C; inverse FTC: integral(f'(x) dx) = ReLU(x) + C` |
| 544 | `6fa8574d` | `Row` | `ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi` | `(1/ai) * (0.5*z**2 if z>=0 else (exp(z)-z-1)/a) + C; inverse FTC: integral(f'(x) dx) = ELU(x) + C` |
| 545 | `ab080964` | `Row` | `SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi` | `(1/ai) * (0.5*a*z**2 if z>=0 else -b*Li_2(-exp(z))-c*z) + C; inverse FTC: integral(f'(x) dx) = SLU(x) + C` |
| 546 | `e3ea7aa0` | `Row` | `ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi` | `(1/ai) * (0.5*a*z**2+z*log(2) if z>=0 else -Li_2(-exp(z))) + C; inverse FTC: integral(f'(x) dx) = ReSP(x) + C` |
| 547 | `7ccd9557` | `Row` | `PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi` | `(1/ai) * (0.5*z**2 - a*((z+1)*log(z+1)-z) if z>=0 else 0) + C; inverse FTC: integral(f'(x) dx) = PReNU(x) + C` |
| 548 | `55d1a66e` | `Row` | `NLReLU: log(a*max(0,z)+1); z=ai*x+bi` | `(1/ai) * (((a*z+1)*log(a*z+1)-a*z)/a if z>0 else 0) + C; inverse FTC: integral(f'(x) dx) = NLReLU(x) + C` |
| 549 | `327f9f23` | `Row` | `SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi` | `(1/ai) * (0.5*z**2 if z>=0 else -a*(cos(z)+sin(z))) + C; inverse FTC: integral(f'(x) dx) = SineReLU(x) + C` |
| 550 | `99606f23` | `Row` | `MinSin: sin(z) if z>=0 else z; z=ai*x+bi` | `(1/ai) * (-cos(z) if z>=0 else 0.5*z**2) + C; inverse FTC: integral(f'(x) dx) = MinSin(x) + C` |
| 551 | `ce8d6934` | `Row` | `VLU: max(0,z)+a*sin(b*z); z=ai*x+bi` | `(1/ai) * ((0.5*z**2 if z>0 else 0) - (a/b)*cos(b*z)) + C; inverse FTC: integral(f'(x) dx) = VLU(x) + C` |
| 552 | `7887d6f5` | `Row` | `SoftModT: z*tanh(z/a); z=ai*x+bi` | `(1/ai) * (z*a*log(cosh(z/a)) - integral(a*log(cosh(z/a)) dz)) + C; series/quadrature; inverse FTC: integral(f'(x) dx) = SoftModT(x) + C` |
| 553 | `f810f3f4` | `Row` | `SigLU: z if z>=0 else tanh(z); z=ai*x+bi` | `(1/ai) * (0.5*z**2 if z>=0 else log(cosh(z))) + C; inverse FTC: integral(f'(x) dx) = SigLU(x) + C` |
| 554 | `8577f267` | `Row` | `SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi` | `(1/ai) * (0.5*z**2 if z>=0 else integral(z/(1+a*exp(-b*z)) dz)) + C; polylog/quadrature for z<0; inverse FTC: integral(f'(x) dx) = SaRa(x) + C` |
| 555 | `88edda0f` | `Row` | `REU: z if z>=0 else a*z*exp(z); z=ai*x+bi` | `(1/ai) * (0.5*z**2 if z>=0 else a*(z-1)*exp(z)) + C; inverse FTC: integral(f'(x) dx) = REU(x) + C` |
| 556 | `303c089d` | `Row` | `ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi` | `(1/ai) * (-exp(-a*z+b)/a if z>=0 else 0) + C; inverse FTC: integral(f'(x) dx) = ADA(x) + C` |
| 557 | `42d6b672` | `Row` | `LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi` | `(1/ai) * (-exp(-a*z+b)/a if z>=0 else 0.5*c*z**2) + C; inverse FTC: integral(f'(x) dx) = LADA(x) + C` |
| 558 | `6a20bd3b` | `Row` | `OAF: max(0,z)+z*sigma(z); z=ai*x+bi` | `(1/ai) * ((0.5*z**2 if z>0 else 0) + z*log(1+exp(z)) + Li_2(-exp(z))) + C; inverse FTC: integral(f'(x) dx) = OAF(x) + C` |
| 559 | `8bd6dbbf` | `Row` | `FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi` | `(1/ai) * ((z*log(1+exp(z)) + Li_2(-exp(z)) + T*z) if z>0 else T*z) + C; inverse FTC: integral(f'(x) dx) = FlattedTSwish(x) + C` |
| 560 | `3df478e2` | `Row` | `RePU: z**p if z>=0 else 0; z=ai*x+bi` | `(1/ai) * (z**(p+1)/(p+1) if z>=0 else 0) + C (p != -1); inverse FTC: integral(f'(x) dx) = RePU(x) + C` |
| 561 | `39d65668` | `Row` | `LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage)` | `sign(x) * ((1+\|x\|)*log(1+\|x\|) - \|x\|) + C; inverse FTC: integral(f'(x) dx) = LogLU(x) + C` |
| | | | **Sigmoid family** | |
| 562 | `b487bf3e` | `Row` | `Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta)` | `gain * beta * log(1 + exp((x-alpha)/beta)) + C; inverse FTC: integral(f'(x) dx) = Sigmoid(x) + C` |
| 563 | `0f5533c4` | `Row` | `GainSigmoidActivation: gain/(1+alpha*exp(-beta*x))` | `(gain/beta) * log(alpha + exp(beta*x)) + C; inverse FTC: integral(f'(x) dx) = GainSigmoidActivation(x) + C` |
| 564 | `b6cbe483` | `Row` | `Tanh / TanhActivation: gain*tanh(a*x+b)` | `(gain/a) * log(cosh(a*x+b)) + C; inverse FTC: integral(f'(x) dx) = Tanh(x) + C` |
| 565 | `e7c6f520` | `Row` | `ArcTanActivation: gain*atan(a*x+b)` | `(gain/a) * ((a*x+b)*atan(a*x+b) - 0.5*log(1+(a*x+b)**2)) + C; inverse FTC: integral(f'(x) dx) = ArcTanActivation(x) + C` |
| 566 | `fbb9d173` | `Row` | `SigmoidAlgebraic: sigma(t)` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = SigmoidAlgebraic(x) + C` |
| 567 | `4684012b` | `Row` | `TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TripleStateSigmoidActivation(x) + C` |
| 568 | `946149a6` | `Row` | `SRSActivation: x/(x/a+exp(-x/b))` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SRSActivation(x) + C` |
| 569 | `6072473f` | `Row` | `SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a` | `(-Li_2(-exp(a*x)) + Li_2(-exp(a*(x-b)))) / a**2 + C; inverse FTC: integral(f'(x) dx) = SCActivation(x) + C` |
| 570 | `4da73a96` | `Row` | `HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1)` | `-c*(d*exp(-x/d)+x) if x<0 else a*(b*exp(-x/b)+x) + C; inverse FTC: integral(f'(x) dx) = HexpoActivation(x) + C` |
| 571 | `f8e7f1a6` | `Row` | `SincSigmoid: sin(sigma(x))/sigma(x)` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = SincSigmoid(x) + C` |
| 572 | `480e38c3` | `Row` | `SigmoidGumbelActivation: sigma(x)*exp(-exp(-x))` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SigmoidGumbelActivation(x) + C` |
| 573 | `2c919d0e` | `Row` | `NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x))` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = NewSigmoidActivation(x) + C` |
| 574 | `d71081c3` | `Row` | `RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x)))` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = RootASigmoidActivation(x) + C` |
| 575 | `ade36a50` | `Row` | `LogLogActivation / Gompertz: exp(-exp(-x))` | `-Ei(-exp(-x)) + C (Gompertz integral); inverse FTC: integral(f'(x) dx) = LogLogActivation(x) + C` |
| 576 | `f40d3b4c` | `Row` | `CLogLogActivation: 1-exp(-exp(-x))` | `x + Ei(-exp(-x)) + C; inverse FTC: integral(f'(x) dx) = CLogLogActivation(x) + C` |
| 577 | `c4d8e356` | `Row` | `CLogLogMActivation: 1-sc*exp(-pw*exp(-x))` | `x + sc * Ei(-pw*exp(-x)) + C; inverse FTC: integral(f'(x) dx) = CLogLogMActivation(x) + C` |
| 578 | `fb9d21cd` | `Row` | `SechSigActivation: (x+1/cosh(x))*sigma(x)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SechSigActivation(x) + C` |
| 579 | `4f20a033` | `Row` | `PSechSigActivation: (x+a/cosh(x+a))*sigma(x)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PSechSigActivation(x) + C` |
| 580 | `b462c1d3` | `Row` | `TanhSigActivation: (x+tanh(x))*sigma(x)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhSigActivation(x) + C` |
| 581 | `6d3bb0bc` | `Row` | `PTanhSigActivation: (x+a*tanh(x+a))*sigma(x)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PTanhSigActivation(x) + C` |
| 582 | `bacee60b` | `Row` | `MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3)` | `a*x + sum_(i=1..3) log(1+exp(x-b_i)) + C; inverse FTC: integral(f'(x) dx) = MSAF(x) + C` |
| 583 | `9b2c6ff8` | `Row` | `RootSigActivation: a*x/(1+sqrt(1+(a*x)**2))` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = RootSigActivation(x) + C` |
| 584 | `01c90c94` | `Row` | `VariantRootSigActivation: x/(abs(x)+a)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = VariantRootSigActivation(x) + C` |
| 585 | `b8d7db2c` | `Row` | `StretchedExponential: exp(-abs(x)**beta)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = StretchedExponential(x) + C` |
| 586 | `3dcfa161` | `Row` | `BetaSoftplus: log(1+exp(bb*x))/bb` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = BetaSoftplus(x) + C` |
| 587 | `434f0353` | `Row` | `AlgebraicSigmoid: x/sqrt(1+x**2)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = AlgebraicSigmoid(x) + C` |
| 588 | `53a704ec` | `Row` | `S3: sigma(x) if x<0 else x/(1+abs(x))` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = S3(x) + C` |
| 589 | `34e62113` | `Row` | `S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = S4(x) + C` |
| | | | **Weighted sigmoid family (z = a*x+b; derivatives wrt x)** | |
| 590 | `cd833ab6` | `Row` | `SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SILU(x) + C` |
| 591 | `5d77c771` | `Row` | `GainSILUActivation: x*gain/(1+alpha*exp(-beta*x))` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GainSILUActivation(x) + C` |
| 592 | `e498aae9` | `Row` | `GELU / GELUActivation (erf): x*Phi(u)` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = GELU(x) + C` |
| 593 | `9bf1270f` | `Row` | `GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3)))` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GELUActivation(x) + C` |
| 594 | `a30c225d` | `Row` | `GELUActivation (sigmoid approx): x*sigma(1.702*x)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GELUActivation(x) + C` |
| 595 | `a8e959b9` | `Row` | `SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2)))` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SGELUActivation(x) + C` |
| 596 | `1ae350e0` | `Row` | `CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = CaLUActivation(x) + C` |
| 597 | `9b803142` | `Row` | `LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LaLUActivation(x) + C` |
| 598 | `1b1121af` | `Row` | `CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = CoLUActivation(x) + C` |
| 599 | `249a122f` | `Row` | `TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TripleStateSwishActivation(x) + C` |
| 600 | `e2327bbc` | `Row` | `GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GeneralizedSwishActivation(x) + C` |
| 601 | `f3914cb5` | `Row` | `ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ExponentialSwishActivation(x) + C` |
| 602 | `7887e1b3` | `Row` | `DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = DerivativeSigmoidActivation(x) + C` |
| 603 | `42a5cb23` | `Row` | `GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GiSHActivation(x) + C` |
| 604 | `bef8f88c` | `Row` | `LogishActivation: z*log(1+sigma(z)); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LogishActivation(x) + C` |
| 605 | `6bdf9173` | `Row` | `LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LogLogishActivation(x) + C` |
| 606 | `b545fe9b` | `Row` | `ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ExpExpishActivation(x) + C` |
| 607 | `e7a7a499` | `Row` | `SelfArctanActivation: z*atan(z); z=a*x+b` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SelfArctanActivation(x) + C` |
| 608 | `2a2506ff` | `Row` | `PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PLogishActivation(x) + C` |
| 609 | `7414b825` | `Row` | `PhishActivation: z*tanh(z*Phi(z)); z=a*x+b` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PhishActivation(x) + C` |
| 610 | `f30370d6` | `Row` | `SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SuishActivation(x) + C` |
| 611 | `e160a41a` | `Row` | `TSReLUActivation: z*tanh(sigma(z)); z=a*x+b` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = TSReLUActivation(x) + C` |
| 612 | `3b3f2bf3` | `Row` | `TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = TBSReLUActivation(x) + C` |
| 613 | `b7c61748` | `Row` | `LogSigmoidActivation: log(sigma(z)); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LogSigmoidActivation(x) + C` |
| 614 | `d38fa248` | `Row` | `dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = dSiLUActivation(x) + C` |
| 615 | `1763f46d` | `Row` | `DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = DoubleSiLUActivation(x) + C` |
| 616 | `88fe3eb6` | `Row` | `MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = MSiLUActivation(x) + C` |
| 617 | `43b8d0b4` | `Row` | `TSiLUActivation: tanh(z*sigma(z)); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TSiLUActivation(x) + C` |
| 618 | `d6dc3af6` | `Row` | `ASiLUActivation: atan(z*sigma(z)); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ASiLUActivation(x) + C` |
| 619 | `2f5a287f` | `Row` | `SwATActivation: z*sigma(atan(z)); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SwATActivation(x) + C` |
| 620 | `89973ba7` | `Row` | `RSechActivation: z/cosh(z); z=a*x+b` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = RSechActivation(x) + C` |
| 621 | `587b5377` | `Row` | `LiSHTActivation: z*tanh(z); z=a*x+b` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LiSHTActivation(x) + C` |
| 622 | `936839e5` | `Row` | `SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SoftPlusActivation(x) + C` |
| 623 | `2b48317f` | `Row` | `SmishActivation: a*zz*tanh(log(1+sigma(b*zz)))` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SmishActivation(x) + C` |
| 624 | `6290bbe1` | `Row` | `MishActivation: z*tanh(log(1+exp(z))); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = MishActivation(x) + C` |
| 625 | `93fa341d` | `Row` | `TanhExpActivation: z*tanh(exp(z)); z=a*x+b` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhExpActivation(x) + C` |
| 626 | `e1d4818c` | `Row` | `SerfActivation: z*erf(log(1+exp(z))); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SerfActivation(x) + C` |
| 627 | `3f194fcf` | `Row` | `EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EANAFActivation(x) + C` |
| 628 | `09c883d9` | `Row` | `SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = SinSigActivation(x) + C` |
| 629 | `6346050e` | `Row` | `SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SiELUActivation(x) + C` |


#### P04.C02 Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families  (leaves 630..692, 63 leaves)

| ord | key | kind | expression | integral and notes |
|---:|:---|:---|:---|:---|
| | | | **MaxSig family (x := ai*x+bi pre-affine; d/dx_in = ai * d/dx)** | |
| 630 | `6ba1bd3b` | `Row` | `MaxSig: max(x, sigma(x))` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = MaxSig(x) + C` |
| 631 | `f8c54598` | `Row` | `ThLU: x if x >= 0 else tanh(x/2)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ThLU(x) + C` |
| 632 | `f79882cd` | `Row` | `DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x))` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = DiffELU(x) + C` |
| 633 | `67089433` | `Row` | `SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SELU(x) + C` |
| 634 | `bdc43086` | `Row` | `RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = RSigELU(x) + C` |
| 635 | `88ff18f7` | `Row` | `RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = RSigELUD(x) + C` |
| 636 | `126fa2c3` | `Row` | `HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = HardReLUE(x) + C` |
| 637 | `204cada7` | `Row` | `ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ELiSH(x) + C` |
| 638 | `19ae4ffa` | `Row` | `HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = HardELiSH(x) + C` |
| 639 | `5cd5e651` | `Row` | `LSReLU: x/(1+\|x\|) for x <= 0; x for 0 < x < b; log(a*x+1) + \|log(a*b+1) - b\| for x >= b` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = LSReLU(x) + C` |
| 640 | `56014e4f` | `Row` | `EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \|a\|**x))` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EACU(x) + C` |
| 641 | `32b5ab62` | `Row` | `LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = LReLU(x) + C` |
| 642 | `28ae7d4c` | `Row` | `IpLU: x for x >= 0 else 1/(1+\|x\|**a)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = IpLU(x) + C` |
| 643 | `dafabffa` | `Row` | `PoLU: x for x >= 0 else (1-x)**(-a)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = PoLU(x) + C` |
| | | | **Softmax family (Jacobians; p = softmax output over dim; s = support indicator)** | |
| 644 | `a2624c0a` | `Row` | `SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k)` | `LogSumExp-type convex potential F(x) with grad F = SoftmaxActivation(x) (or line integral along path); inverse FTC: integral(J dx) = SoftmaxActivation(x) + C` |
| 645 | `74c429c8` | `Row` | `BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k)` | `LogSumExp-type convex potential F(x) with grad F = BetaSoftmaxActivation(x) (or line integral along path); inverse FTC: integral(J dx) = BetaSoftmaxActivation(x) + C` |
| 646 | `8a487082` | `Row` | `SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map` | `LogSumExp-type convex potential F(x) with grad F = SoftMax2d(x) (or line integral along path); inverse FTC: integral(J dx) = SoftMax2d(x) + C` |
| 647 | `773c1b36` | `Row` | `SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k)` | `LogSumExp-type convex potential F(x) with grad F = SoftMin(x) (or line integral along path); inverse FTC: integral(J dx) = SoftMin(x) + C` |
| 648 | `249b0490` | `Row` | `LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x)` | `LogSumExp-type convex potential F(x) with grad F = LogSumExp(x) (or line integral along path); inverse FTC: integral(J dx) = LogSumExp(x) + C` |
| 649 | `51df8f45` | `Row` | `Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\|S\|, S = {i: 1 + k*x_(k) > sum_{j<=k} x_(j)}` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Sparsemax(x) + C` |
| 650 | `04e185ec` | `Row` | `Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = Entmax1_5(x) + C` |
| 651 | `844e5414` | `Row` | `EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection)` | `LogSumExp-type convex potential F(x) with grad F = EntmaxBisect(x) (or line integral along path); inverse FTC: integral(J dx) = EntmaxBisect(x) + C` |
| | | | **Square-based family** | |
| 652 | `2c9b7f6f` | `Row` | `SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SQMAX(x) + C` |
| | | | **Misc: exp/log/special/pow** | |
| 653 | `b5c61947` | `Row` | `SoftPlus: ln(1 + e**x)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SoftPlus(x) + C` |
| 654 | `3d83777d` | `Row` | `Exponential: e**(-x)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = Exponential(x) + C` |
| 655 | `efa9cd71` | `Row` | `ETanh: a*e**x*tanh(x)` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ETanh(x) + C` |
| 656 | `3995cc7b` | `Row` | `Symexp: sign(x)*(e**\|x\| - 1)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Symexp(x) + C` |
| 657 | `5b07592d` | `Row` | `LAF: 1 + sign(x)*ln(\|x\|)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = LAF(x) + C` |
| 658 | `f3cd4cdb` | `Row` | `LogCosh: ln(cosh(x))` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = LogCosh(x) + C` |
| 659 | `103642a3` | `Row` | `GudermannianFunction: (2/pi)*atan(sinh(x))` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = GudermannianFunction(x) + C` |
| 660 | `09448a76` | `Row` | `Arctid: atan(x)**2 - x` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Arctid(x) + C` |
| 661 | `05b2ae1d` | `Row` | `CombHSine: sinh(a*x) + asinh(a*x)` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = CombHSine(x) + C` |
| 662 | `1fb47ce1` | `Row` | `ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\|x\|)` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = ModifiedArcSinh(x) + C` |
| 663 | `a06f3132` | `Row` | `HyperSinh: sinh(x)/3 for x > 0 else x**3/4` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = HyperSinh(x) + C` |
| 664 | `d1da9e33` | `Row` | `HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = HcLSH(x) + C` |
| 665 | `455e2c79` | `Row` | `HybridReLUSigmoid: relu(x) + x*sigma(x)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = HybridReLUSigmoid(x) + C` |
| 666 | `d92156c1` | `Row` | `Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = Snake(x) + C` |
| 667 | `799dffc6` | `Row` | `SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SBAF(x) + C` |
| 668 | `23cf9004` | `Row` | `PUAF: \|x\|**a for x > c; \|x\|**a*g(x) for -c <= x <= c, g = (c+x)**b/((c+x)**b + (c-x)**b); 0 for x < -c` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = PUAF(x) + C` |
| 669 | `981e844e` | `Row` | `ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ArandaOrdaz(x) + C` |
| 670 | `2a20a05f` | `Row` | `PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PMAF(x) + C` |
| 671 | `5992204b` | `Row` | `PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \|x\| > a else exp(-(x/b)**2)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PRBF(x) + C` |
| 672 | `cdb5b8aa` | `Row` | `Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = Polyexp(x) + C` |
| 673 | `df187fa1` | `Row` | `Wave: (1 - x**2)*e**(-a*x**2)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = Wave(x) + C` |
| 674 | `68d1225b` | `Row` | `NCU: x - x**3` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = NCU(x) + C` |
| 675 | `c810ee7f` | `Row` | `SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = SPOCU(x) + C` |
| | | | **Misc: probability / inverse special functions** | |
| 676 | `0d92a0fb` | `Row` | `Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = Probit(x) + C` |
| 677 | `6e66d835` | `Row` | `Logit: ln(x/(1-x))` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Logit(x) + C` |
| | | | **Misc: sigmoid/softplus-based** | |
| 678 | `ed360f3b` | `Row` | `SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SmoothHardTanh(x) + C` |
| 679 | `e4f21795` | `Row` | `NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = NIPUNA(x) + C` |
| | | | **Misc: trig / Sinc / wavelets / RBF** | |
| 680 | `40af62ce` | `Row` | `Sinc: sin(pi*x)/(pi*x), f(0)=1` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = Sinc(x) + C` |
| 681 | `4cb1584f` | `Row` | `MexicanHatTanh: tanh(x)*cos(omega*x)` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = MexicanHatTanh(x) + C` |
| 682 | `61892c5a` | `Row` | `WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t)` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = WaveletActivation(x) + C` |
| 683 | `0166e819` | `Row` | `UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u}` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = UniversalQuantumActivation(x) + C` |
| 684 | `ce136f3d` | `Row` | `MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e]` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = MultiQuadratic(x) + C` |
| 685 | `7ae7df3b` | `Row` | `InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e]` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = InverseMultiQuadratic(x) + C` |
| | | | **Misc: chaotic maps** | |
| 686 | `63ca6734` | `Row` | `ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ChaoticActivations(x) + C` |
| 687 | `8b5cf819` | `Row` | `ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim)` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = ChaoticActivations(x) + C` |
| 688 | `59d2413a` | `Row` | `ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim)` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = ChaoticActivations(x) + C` |
| 689 | `5fd8b70b` | `Row` | `ECTR: mode regular: max(tanh(ln(\|x\|+eps)), relu(x)) = x for x > 0; (x**2-1)/(x**2+1) for x < -1; 0 for -1 <= x <= 0; mode lstm: a*(tanh(x**2) + relu(x))` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ECTR(x) + C` |
| | | | **Misc: KDAC / kWTA / reductions** | |
| 690 | `c90e243c` | `Row` | `KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = KDAC(x) + C` |
| 691 | `14a946ca` | `Row` | `kWTA: x_i if i in topk(x, k, dim) else 0` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = kWTA(x) + C` |
| 692 | `5a781962` | `Row` | `VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim)` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = VBAF(x) + C` |


#### P04.C03 Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup)  (leaves 693..766, 74 leaves)

| ord | key | kind | expression | integral and notes |
|---:|:---|:---|:---|:---|
| | | | **Adaptive/ComplexActivations: sums of learned units, maxout-style, kernel** | |
| 693 | `1923aa5e` | `Row` | `VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = VAFSplineInterpolationAF(x) + C` |
| 694 | `f41fd9b5` | `Row` | `DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = DY_ReLU(x) + C` |
| 695 | `11a1c5af` | `Row` | RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \|\|x-b\|\|_2 over dim (keepdim); step: y = 1[a*x+b<=0]; mod: y = sqrt(r**2 + b**2), r = \|\|x-a\|\|_2 | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = RandNNAcT(x) + C` |
| 696 | `3b1742d1` | `Row` | `KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = KernelAcT(x) + C` |
| | | | **Adaptive/EIS: exponential-integral-style rational/softplus family** | |
| 697 | `b8b253da` | `Row` | `EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EIS_General(x) + C` |
| 698 | `4b310d2f` | `Row` | `EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EIS1(x) + C` |
| 699 | `ede7f93b` | `Row` | `EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EIS2(x) + C` |
| 700 | `be690ed2` | `Row` | `EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EIS3(x) + C` |
| | | | **Adaptive/FractionallyAdaptive: Grunwald-Letnikov fractional derivatives (Gamma-weighted)** | |
| 701 | `ddd05a12` | `Row` | `FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 702 | `cf1cd1a1` | `Row` | `FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z))` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 703 | `f830e659` | `Row` | `FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z)` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 704 | `df43e4ee` | `Row` | `FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0)` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 705 | `aa94f7ff` | `Row` | `FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z)` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 706 | `0dae45df` | `Row` | `FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2)))` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 707 | `f31cd6ff` | `Row` | `FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z)` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 708 | `f6df012e` | `Row` | `FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1)` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 709 | `1028f0f3` | `Row` | `FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 710 | `86eb9338` | `Row` | `FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = FractionalReLU(x) + C` |
| 711 | `07260ada` | `Row` | `FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = FractionalLReLU(x) + C` |
| 712 | `18247cbf` | `Row` | `FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = FractionalPReLU(x) + C` |
| 713 | `ad416c79` | `Row` | `ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| | | | **Adaptive/LocallyAdaptive: base wrapper** | |
| 714 | `8edd042c` | `Row` | `LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = LAAF(x) + C` |
| | | | **Adaptive/NeuronAdaptive: multi-term per-element learned** | |
| 715 | `0ae4d30d` | `Row` | `NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = NeuronAdaptiveAF(x) + C` |
| 716 | `39afee57` | `Row` | `SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = SpecialNAF(x) + C` |
| | | | **Adaptive/Piecewise: piecewise-linear, lookup tables, maxout** | |
| 717 | `45efac17` | `Row` | `MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = MTLU(x) + C` |
| 718 | `d8dd46a2` | `Row` | `CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = CPN(x) + C` |
| 719 | `377bf2e1` | `Row` | `Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = Variant_CPN(x) + C` |
| 720 | `ea70af05` | `Row` | `LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = LuTU(x) + C` |
| 721 | `f3454a7e` | `Row` | `Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = Variant_LuTU(x) + C` |
| 722 | `576bb78f` | `Row` | `Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Maxout(x) + C` |
| 723 | `3c760189` | `Row` | `Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = Maxout_(x) + C` |
| | | | **Adaptive/Mixture: ensembles of base activations f_i (frozen), N terms** | |
| 724 | `546ea3e7` | `Row` | `ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = ABU(x) + C` |
| 725 | `fe58b5a5` | `Row` | `MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = MoGU_(x) + C` |
| 726 | `2a957a21` | `Row` | `MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a` | `LogSumExp-type convex potential F(x) with grad F = MinMaxABU(x) (or line integral along path); inverse FTC: integral(J dx) = MinMaxABU(x) + C` |
| 727 | `dd842d87` | `Row` | `TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TCA(x) + C` |
| 728 | `4230835d` | `Row` | `TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i` | `LogSumExp-type convex potential F(x) with grad F = TCAv2(x) (or line integral along path); inverse FTC: integral(J dx) = TCAv2(x) + C` |
| 729 | `208d7ec4` | `Row` | `APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = APAF(x) + C` |
| 730 | `62f9e234` | `Row` | `GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GABU(x) + C` |
| 731 | `48273a63` | `Row` | `DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = DeepKroneckerNN(x) + C` |
| 732 | `d1e45d95` | `Row` | `RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = RowdyAF(x) + C` |
| 733 | `ca39ccaf` | `Row` | SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SLAF(x) + C` |
| 734 | `0ffc5359` | `Row` | `ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = ChPAF(x) + C` |
| 735 | `ec6903cd` | `Row` | `LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = LPAF(x) + C` |
| 736 | `01e33bf2` | `Row` | `HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = HPAF(x) + C` |
| 737 | `c7ddfd28` | `Row` | `MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = MoGU(x) + C` |
| 738 | `61969e89` | `Row` | `FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency)` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = FourierSeries(x) + C` |
| 739 | `6b8e05fb` | `Row` | `PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = PAU(x) + C` |
| 740 | `6592f41d` | `Row` | `SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i))` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SafePAU(x) + C` |
| 741 | `98b4e0f6` | `Row` | `RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = RPAU(x) + C` |
| 742 | `cfd9fb2f` | `Row` | `ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator)` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = ERA(x) + C` |
| 743 | `1562d25f` | `Row` | `OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i)` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = OPAU(x) + C` |
| 744 | `bee24fb8` | `Row` | `SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SafeOPAU(x) + C` |
| | | | **Adaptive/Misc: special-function, spline, RBF, kernel and iterative units** | |
| 745 | `f733301b` | `Row` | `ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ARBF(x) + C` |
| 746 | `41cae831` | `Row` | `PGELU: y = x*Phi(x/a), per-element a` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = PGELU(x) + C` |
| 747 | `33a11211` | `Row` | `GEU: y = Phi(x/a), per-element a (Gaussian error unit)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = GEU(x) + C` |
| 748 | `368a4100` | `Row` | `SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 749 | `93f254c4` | `Row` | `MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = MeLU(x) + C` |
| 750 | `c4068a19` | `Row` | `APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = APLU(x) + C` |
| 751 | `b3ab6dca` | `Row` | `APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = APALU(x) + C` |
| 752 | `087d130a` | `Row` | `SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SPLASH(x) + C` |
| 753 | `513c7cbb` | `Row` | `MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = MBA(x) + C` |
| 754 | `bc570e4e` | `Row` | `SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SIAF(x) + C` |
| 755 | `5bc7e6c3` | `Row` | `SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SplineInterpolationAF(x) + C` |
| 756 | `7517709a` | `Row` | `TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TruG(x) + C` |
| 757 | `90b8f9b4` | `Row` | `ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ARiA(x) + C` |
| 758 | `9ac927c8` | `Row` | `MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d` | `Riemann-Liouville / Grunwald-Letnikov fractional integral I**a f(x) (Gamma-weighted); inverse FTC: I**a D**a f = f` |
| 759 | `0dd16f4d` | `Row` | `ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered)` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = ExpCos(x) + C` |
| 760 | `1450737a` | `Row` | `AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = AdaptiveGabor(x) + C` |
| 761 | `de083375` | `Row` | `IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = IterativeRefractoryReLU(x) + C` |
| 762 | `605b3ee3` | `Row` | `RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = RefractoryReLU(x) + C` |
| 763 | `2e17e1e2` | `Row` | `OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear` | `LogSumExp-type convex potential F(x) with grad F = OGAB(x) (or line integral along path); inverse FTC: integral(J dx) = OGAB(x) + C` |
| 764 | `a674e759` | `Row` | `RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant)` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = RationalTanh5_4(x) + C` |
| 765 | `7088d0de` | `Row` | `AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0)` | `LogSumExp-type convex potential F(x) with grad F = AdACT(x) (or line integral along path); inverse FTC: integral(J dx) = AdACT(x) + C` |
| 766 | `b5dccec1` | `Row` | `MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = MetaACON(x) + C` |


#### P04.C04 Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units  (leaves 767..860, 94 leaves)

| ord | key | kind | expression | integral and notes |
|---:|:---|:---|:---|:---|
| | | | **Adaptive/Relu** | |
| 767 | `48f4ad4c` | `Row` | `PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = PReLU(x) + C` |
| 768 | `1c7ba8dc` | `Row` | `FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = FunPReLU(x) + C` |
| 769 | `bd1568c5` | `Row` | `SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SAU(x) + C` |
| 770 | `eb9fb6e7` | `Row` | `SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SMU(x) + C` |
| 771 | `9b3292dc` | `Row` | `ErfReLU: x if x>=0 else a*erf(x)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = ErfReLU(x) + C` |
| 772 | `95e91b2b` | `Row` | `RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = RMAF(x) + C` |
| 773 | `3ad9c402` | `Row` | `PVLU: relu(x) + a*sin(b*x)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = PVLU(x) + C` |
| 774 | `6626e7f6` | `Row` | `HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = HexaReLU(x) + C` |
| 775 | `4b64d5da` | `Row` | `NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = NParameterSplineReLU(x) + C` |
| 776 | `34f3685c` | `Row` | `SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SoftExponential(x) + C` |
| 777 | `4743d635` | `Row` | `PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = PDELU(x) + C` |
| 778 | `3c068c4c` | `Row` | `EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = EDELU(x) + C` |
| 779 | `fb12342c` | `Row` | `PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = PELU(x) + C` |
| 780 | `9b138e0f` | `Row` | `AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = AdaptiveCombinationReLU(x) + C` |
| 781 | `6492c43e` | `Row` | `RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = RePSKU(x) + C` |
| 782 | `75370517` | `Row` | `RePSHU: 2*x - RePSKU(x) if x>=b else 0` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = RePSHU(x) + C` |
| 783 | `40e047c7` | `Row` | `RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = RePSU(x) + C` |
| 784 | `b6191f68` | `Row` | `PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = PFPLUS(x) + C` |
| 785 | `4942b1c1` | `Row` | `ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5]` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ReLTanh(x) + C` |
| 786 | `4c65b799` | `Row` | `BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1)` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = BLU(x) + C` |
| 787 | `3eafb4e7` | `Row` | `ReBLU: BLU(x) if x>0 else 0` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = ReBLU(x) + C` |
| 788 | `f7d774cf` | `Row` | `AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = AOAF(x) + C` |
| 789 | `ace4850d` | `Row` | `DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = DReLU(x) + C` |
| 790 | `6414dbf5` | `Row` | `ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = ChaoticReLU(x) + C` |
| 791 | `a7f5858a` | `Row` | `AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = AELU(x) + C` |
| | | | **Adaptive/SAVEInspiredActivations** | |
| 792 | `76540b7a` | `Row` | `SAVEInspiredSin: a*sin(b*x+c)` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = SAVEInspiredSin(x) + C` |
| 793 | `7824bb18` | `Row` | `SAVEInspiredExp: a*e**(b*x)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = SAVEInspiredExp(x) + C` |
| 794 | `2fddb97e` | `Row` | `SAVEInspiredPow: a*x**(1-b)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = SAVEInspiredPow(x) + C` |
| 795 | `0654913a` | `Row` | `SAVEInspiredPowReLU: a*relu(x)**b` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SAVEInspiredPowReLU(x) + C` |
| 796 | `02684b69` | `Row` | `SAVEInspiredExpSig: e**x/(1+e**(-a*x))` | `orthogonal-basis / rational partial-fraction antiderivative (exact closed form); inverse FTC: integral(f'(x) dx) = SAVEInspiredExpSig(x) + C` |
| 797 | `804b5b16` | `Row` | `SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d))` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SAVEInspiredLinDiv(x) + C` |
| 798 | `87c57db3` | `Row` | `SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SAVEInspiredFuncReLU(x) + C` |
| 799 | `98223b50` | `Row` | `SAVEInspiredReluFunc: relu(f_1(x)*f_2(x))` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SAVEInspiredReluFunc(x) + C` |
| | | | **Adaptive/Sigmoid** | |
| 800 | `38cfe177` | `Row` | `AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = AdaptiveSigmoid(x) + C` |
| 801 | `5dc437cf` | `Row` | `ASSF: sigma(a*x)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ASSF(x) + C` |
| 802 | `c1817123` | `Row` | `TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped)` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhSoft(x) + C` |
| 803 | `c88e7eb1` | `Row` | `TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhSoft1(x) + C` |
| 804 | `d52765f6` | `Row` | `TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhSoft2(x) + C` |
| 805 | `129b0277` | `Row` | `TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = TanhSoft3(x) + C` |
| 806 | `be025651` | `Row` | `PSF: sigma(x)**m` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PSF(x) + C` |
| 807 | `25e672df` | `Row` | `GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = GRA(x) + C` |
| | | | **Adaptive/Softmax** | |
| 808 | `4db7f5a4` | `Row` | `TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x)` | `LogSumExp-type convex potential F(x) with grad F = TunedSoftmax(x) (or line integral along path); inverse FTC: integral(J dx) = TunedSoftmax(x) + C` |
| 809 | `2687b7c1` | `Row` | `LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim` | `LogSumExp-type convex potential F(x) with grad F = LNORM(x) (or line integral along path); inverse FTC: integral(J dx) = LNORM(x) + C` |
| 810 | `eca7303c` | `Row` | `GLSoftmax: softmax(LNORM(x)) over dim` | `LogSumExp-type convex potential F(x) with grad F = GLSoftmax(x) (or line integral along path); inverse FTC: integral(J dx) = GLSoftmax(x) + C` |
| 811 | `f080347f` | `Row` | `PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = PNORM(x) + C` |
| 812 | `2a92e0e4` | `Row` | `GPSoftmax: softmax(PNORM(x)) over dim` | `LogSumExp-type convex potential F(x) with grad F = GPSoftmax(x) (or line integral along path); inverse FTC: integral(J dx) = GPSoftmax(x) + C` |
| 813 | `2ef8cef5` | `Row` | `FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8)` | `LogSumExp-type convex potential F(x) with grad F = FunctionalSoftMax(x) (or line integral along path); inverse FTC: integral(J dx) = FunctionalSoftMax(x) + C` |
| | | | **Adaptive/SquareRoot** | |
| 814 | `add10158` | `Row` | `MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus)` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = MSRF(x) + C` |
| 815 | `f24d2f15` | `Row` | `StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus)` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = StepPlus(x) + C` |
| 816 | `18e1d21b` | `Row` | `BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus)` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = BipolarPlus(x) + C` |
| 817 | `c6b733d8` | `Row` | `SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SReLUPlus(x) + C` |
| 818 | `36c5a6bf` | `Row` | `TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = TSAFPlus(x) + C` |
| 819 | `1bc69050` | `Row` | `HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = HardShrinkPlus(x) + C` |
| 820 | `d2ab82f9` | `Row` | `MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = MeLUPlus(x) + C` |
| 821 | `65f42911` | `Row` | `ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = ELUPlus(x) + C` |
| 822 | `e9d6b35d` | `Row` | `SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SignReLU(x) + C` |
| 823 | `40cb2185` | `Row` | `SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps)` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = SignReLUPlus(x) + C` |
| 824 | `27a92e69` | `Row` | `MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps)` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = MishPlus(x) + C` |
| | | | **Adaptive/WeightedSigmoid** | |
| 825 | `62c8a9d8` | `Row` | `AdaptiveSwish: x*sigma(a*x) (uses ASSF)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = AdaptiveSwish(x) + C` |
| 826 | `32921c6c` | `Row` | `ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ACON_B(x) + C` |
| 827 | `e0f05695` | `Row` | `ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ACORN_C(x) + C` |
| 828 | `ed5a6b44` | `Row` | `PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PATS(x) + C` |
| 829 | `ab38bbf6` | `Row` | `AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = AQuLU(x) + C` |
| 830 | `a0135082` | `Row` | `SinLU: (x + a*sin(b*x))*sigma(x)` | `termwise trigonometric antiderivative (-cos(k*w*x)/(k*w), sin(k*w*x)/(k*w)); inverse FTC: integral(f'(x) dx) = SinLU(x) + C` |
| 831 | `be8b568f` | `Row` | `ErfAct: x*erf(a*e**(b*x))` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ErfAct(x) + C` |
| 832 | `75f23e79` | `Row` | `PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded)` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = PSerf(x) + C` |
| 833 | `7acdeb6a` | `Row` | `Swim: 0.5*x*(1 + a*x/sqrt(1+x**2))` | `radical / asinh / asin / algebraic antiderivative; inverse FTC: integral(f'(x) dx) = Swim(x) + C` |
| | | | **Complex** | |
| 834 | `b65d40d6` | `Row` | `ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexActivation(x) + C` |
| 835 | `e2e25b99` | `Row` | `ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = ModReLU(x) + C` |
| 836 | `54602546` | `Row` | `zReLU: z if 0<=arg(z)<=pi/2 else 0` | `piecewise polynomial / spline antiderivative (exact on each knot interval, C^1 across knots); inverse FTC: integral(f'(x) dx) = zReLU(x) + C` |
| 837 | `0fd8b3cc` | `Row` | `ComplexSigmoid: 1/(1+e**(-z)) (holomorphic)` | `log(1 + exp(z)) + C (holomorphic branch); inverse FTC: integral(f'(x) dx) = ComplexSigmoid(x) + C` |
| 838 | `db66d0cb` | `Row` | `ComplexTanh: sinh(z)/cosh(z) (holomorphic)` | `log(cosh(z)) + C (holomorphic branch); inverse FTC: integral(f'(x) dx) = ComplexTanh(x) + C` |
| 839 | `ebf85b27` | `Row` | `ComplexSiLU: z*sigma(z) (holomorphic)` | `z * log(1 + exp(z)) + Li_2(-exp(z)) + C (holomorphic); inverse FTC: integral(f'(x) dx) = ComplexSiLU(x) + C` |
| 840 | `0c810d14` | `Row` | `ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexSoftplus(x) + C` |
| 841 | `2673051e` | `Row` | `ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexMish(x) + C` |
| 842 | `1e6767a3` | `Row` | `ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option)` | `log(cosh(.)) / series / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexGELU(x) + C` |
| 843 | `b37f8e0b` | `Row` | `ComplexSoftsign: z/(1+abs(z))` | `erf / Ei / exponential-polynomial / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexSoftsign(x) + C` |
| 844 | `a3c16639` | `Row` | `ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b)` | `log(1+exp(.)) / Li_2(-exp(.)) / Gauss-Kronrod quadrature antiderivative; inverse FTC: integral(f'(x) dx) = ComplexGLU(x) + C` |
| 845 | `de458c87` | `Row` | `ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log)` | `-Li_2(-exp(-z)) + C (holomorphic); inverse FTC: integral(f'(x) dx) = ComplexLogSigmoid(x) + C` |
| 846 | `0d24aa47` | `Row` | `ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire)` | `Si(pi*z) / pi + C (entire); inverse FTC: integral(f'(x) dx) = ComplexSinc(x) + C` |
| 847 | `667084ca` | `Row` | `ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept)` | `logsumexp(\|z\|) potential in magnitude; phase-preserving; inverse FTC: integral(f'(x) dx) = ComplexSoftmax(x) + C` |
| 848 | `2513842e` | `Row` | `ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0)` | `line integral wrt \|z\|; logsumexp(\|z\|) potential; inverse FTC: integral(f'(x) dx) = ComplexLogSoftmax(x) + C` |
| 849 | `57e4e393` | `Row` | `ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k` | `complex contour / Wirtinger antiderivative (path-independent if d f/dz* = 0); inverse FTC: integral(f'(z) dz) = ComplexCustomStringActivationLayer(z) + C` |
| | | | **ConvolutionActivations** | |
| 850 | `24bf4a25` | `Row` | `ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = ConvolutionActivation(x) + C` |
| | | | **GatedLinearUnits** | |
| 851 | `da28baa9` | `Row` | `GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f)` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = GatedLinearUnits(x) + C` |
| 852 | `54ec00ad` | `Row` | `GLUActivation: f1(x1)*f2(x2)` | `wrt x1: F1(x1)*f2(x2) + C; wrt x2: f1(x1)*F2(x2) + C (F_i' = f_i); inverse FTC: integral(f'(x) dx) = GLUActivation(x) + C` |
| 853 | `81bff786` | `Row` | `GTUActivation: tanh(x1)*sigma(x2)` | `wrt x1: log(cosh(x1))*sigma(x2) + C; wrt x2: tanh(x1)*log(1+exp(x2)) + C; inverse FTC: integral(f'(x) dx) = GTUActivation(x) + C` |
| 854 | `5d57f164` | `Row` | `ReGLUActivation: x1*relu(x2)` | `wrt x1: 0.5*x1**2*relu(x2) + C; wrt x2: x1*0.5*max(0,x2)**2 + C; inverse FTC: integral(f'(x) dx) = ReGLUActivation(x) + C` |
| 855 | `9c28e371` | `Row` | `GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable)` | `wrt x1: 0.5*x1**2*GELU(x2) + C; wrt x2: x1*(0.5*(x2**2-1)*Phi(x2)+0.5*x2*phi(x2)) + C; inverse FTC: integral(f'(x) dx) = GEGLUActivation(x) + C` |
| 856 | `787cb36c` | `Row` | `SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable)` | `wrt x1: 0.5*x1**2*x2*sigma(x2) + C; wrt x2: x1*(x2*log(1+exp(x2))+Li_2(-exp(x2))) + C; inverse FTC: integral(f'(x) dx) = SwiGLUActivation(x) + C` |
| 857 | `744c595a` | `Row` | `EGLUActivation: x1*e**(-x2**2)` | `wrt x1: 0.5*x1**2*exp(-x2**2) + C; wrt x2: 0.5*sqrt(pi)*x1*erf(x2) + C; inverse FTC: integral(f'(x) dx) = EGLUActivation(x) + C` |
| 858 | `06716918` | `Row` | `LiGLUActivation: x1*x2 (bilinear)` | `wrt x1: 0.5*x1**2*x2 + C; wrt x2: 0.5*x1*x2**2 + C; inverse FTC: integral(f'(x) dx) = LiGLUActivation(x) + C` |
| 859 | `dc3de436` | `Row` | `SEGLUActivation: sigma(x1)*e**(x2)` | `wrt x1: log(1+exp(x1))*exp(x2) + C; wrt x2: sigma(x1)*exp(x2) + C; inverse FTC: integral(f'(x) dx) = SEGLUActivation(x) + C` |
| 860 | `7ce07ea3` | `Row` | `CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k` | `antiderivative F(x) via Gauss-Kronrod quadrature / symbolic reduction; inverse FTC: integral(f'(x) dx) = CustomStringActivationLayer(x) + C` |


### Part P05 — POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND  (leaves 861..976)


#### P05.C01 Polynomial Space  (leaves 861..876, 16 leaves)

| ord | key | kind | expression | integral / analogue |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 861 | `41e1da60` | `Row` | `p(x) = sum_(k=0..n) a_k * x**k` | `sum_(k=0..n) (a_k / (k+1)) * x**(k+1) + C` |
| 862 | `55aaa8ad` | `Row` | `p(x) in Horner form` | `x * (a_0 + x*(a_1/2 + x*(a_2/3 + ...))) + C` |
| 863 | `f34af2fc` | `Row` | `p(x) in Taylor basis sum a_k (x-c)**k` | `sum_(k=0..n) (a_k / (k+1)) * (x - c)**(k+1) + C` |
| 864 | `b3a78cab` | `Row` | `Bernstein basis B_(i,n)(t) on [0, 1]` | `integral(0..1) B_(i,n)(t) dt = 1 / (n + 1); indefinite: (1/(n+1)) * sum_(j=i+1..n+1) B_(j,n+1)(t) + C` |
| 865 | `d3abf199` | `Row` | `Legendre P_n(x)` | `(P_(n+1)(x) - P_(n-1)(x)) / (2*n + 1) + C (n >= 1); integral(-1..1) P_m(x)*P_n(x) dx = 2*delta_mn / (2*n + 1)` |
| 866 | `ae2bbae6` | `Row` | `Chebyshev 1st kind T_n(x)` | `(T_(n+1)(x)/(n+1) - T_(n-1)(x)/(n-1)) / 2 + C (n >= 2); integral(-1..1) T_m*T_n / sqrt(1-x**2) dx = (pi/2)*delta_mn (pi for m=n=0)` |
| 867 | `71c5f363` | `Row` | `Chebyshev 2nd kind U_n(x)` | `T_(n+1)(x) / (n + 1) + C; integral(-1..1) U_m*U_n * sqrt(1-x**2) dx = (pi/2)*delta_mn` |
| 868 | `4c00ccbc` | `Row` | `Hermite H_n(x) (physicist)` | `H_(n+1)(x) / (2*(n + 1)) + C; integral(-inf..inf) H_m*H_n * e**(-x**2) dx = sqrt(pi) * 2**n * n! * delta_mn` |
| 869 | `d85bdf1c` | `Row` | `Laguerre L_n(x)` | `L_n(x) - L_(n+1)(x) + C; integral(0..inf) L_m*L_n * e**(-x) dx = delta_mn` |
| 870 | `52054252` | `Row` | `Jacobi P_n^(alpha, beta)(x)` | `2*(n+alpha+beta) / ((n+alpha+beta+1)*(2n+alpha+beta)) ... via Rodrigues / raising` |
| 871 | `4a62d16e` | `Row` | `Gauss-Legendre / Clenshaw-Curtis quadrature` | `exact for all polynomials up to degree 2n-1 (Gauss) or n (Clenshaw-Curtis)` |
| 872 | `431047e8` | `Row` | `Multivariate monomial x**alpha = prod x_i**a_i over simplex Delta_n` | `prod(a_i!) / (n + sum a_i)!` |
| 873 | `4b122471` | `Row` | `Multivariate monomial x**(2*a) over unit sphere S**(n-1)` | `2 * prod Gamma(a_i + 1/2) / Gamma(sum a_i + n/2)` |
| 874 | `8e6b640d` | `Row` | `Multivariate monomial x**(2*a) over unit ball B**n` | `2 * prod Gamma(a_i + 1/2) / ((n + 2*sum a_i) * Gamma(sum a_i + n/2))` |
| 875 | `d38705bd` | `Row` | `Rational function P(x) / Q(x) (Hermite reduction)` | `rational part R(x) + transcendental logarithmic part sum c_j * ln(x - r_j) + C` |
| 876 | `3e020f6e` | `Row` | `Symmetric power sum p_k(x) = sum x_i**k` | `partial integral wrt x_i: x_i**(k+1)/(k+1) + C` |


#### P05.C02 Vector Space and Vector Calculus (Euclidean R**n unless noted)  (leaves 877..897, 21 leaves)

| ord | key | kind | expression | integral / analogue |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 877 | `f97d7f59` | `Row` | `Linear map L(x) = A x` | `line integral along r(t): integral(0..1) (A*r(t)) . r'(t) dt; potential (1/2)*x^T*A*x if A symmetric` |
| 878 | `4c646c57` | `Row` | `Conservative vector field F = grad phi` | `integral_C F . dr = phi(b) - phi(a) (path-independent); phi(x) = integral(0..1) F(t*x) . x dt` |
| 879 | `c0ad10d0` | `Row` | `Exactness / Poincare lemma (star-shaped domain)` | `dF_i/dx_j = dF_j/dx_i (curl F = 0 in R**3) <=> F = grad phi` |
| 880 | `14b93208` | `Row` | `Arc length of curve r(t), t in [a, b]` | `L = integral(a..b) \|\|r'(t)\|\| dt` |
| 881 | `ecdfb918` | `Row` | `Scalar line integral integral_C f ds` | `integral(a..b) f(r(t)) * \|\|r'(t)\|\| dt` |
| 882 | `0489d0b8` | `Row` | `Vector line integral (work / circulation) integral_C F . dr` | `integral(a..b) F(r(t)) . r'(t) dt` |
| 883 | `e31470ec` | `Row` | `Surface area of r(u, v) over D` | `iint_D \|\|r_u x r_v\|\| du dv` |
| 884 | `39e072d5` | `Row` | `Scalar surface integral iint_S f dS` | `iint_D f(r(u, v)) * \|\|r_u x r_v\|\| du dv` |
| 885 | `f120d61e` | `Row` | `Vector flux integral iint_S F . dS` | `iint_D F(r(u, v)) . (r_u x r_v) du dv` |
| 886 | `bb19f9db` | `Row` | `Green's Theorem (2D)` | `oint_dD (P dx + Q dy) = iint_D (dQ/dx - dP/dy) dx dy` |
| 887 | `291a0ec3` | `Row` | `Green's Area Formula` | `Area(D) = (1/2) * oint_dD (x dy - y dx) = oint_dD x dy = -oint_dD y dx` |
| 888 | `37ecb69d` | `Row` | `Stokes' Theorem (3D)` | `oint_dS F . dr = iint_S (curl F) . dS` |
| 889 | `bdbf3cb3` | `Row` | `Gauss Divergence Theorem (R**n)` | `iiint_V (div F) dV = oiint_dV F . n dS` |
| 890 | `135cd9ce` | `Row` | `Green's First Identity` | `iiint_V (u * Laplacian v + grad u . grad v) dV = oiint_dV u * (grad v . n) dS` |
| 891 | `14b658d8` | `Row` | `Green's Second Identity` | `iiint_V (u * Laplacian v - v * Laplacian u) dV = oiint_dV (u * dv/dn - v * du/dn) dS` |
| 892 | `5d4419dc` | `Row` | `Helmholtz Decomposition (decaying F in R**3)` | `F = -grad phi + curl A, where phi(x) = (1/(4*pi)) * iiint div F(y)/\|\|x-y\|\| dV, A(x) = (1/(4*pi)) * iiint curl F(y)/\|\|x-y\|\| dV` |
| 893 | `6336dc01` | `Row` | `Biot-Savart Law (inverse of curl B = mu_0 J)` | `B(x) = (mu_0/(4*pi)) * iiint (J(y) x (x-y)) / \|\|x-y\|\|**3 dV` |
| 894 | `40250785` | `Row` | `Newtonian / Coulomb Potential (inverse of Laplacian phi = -rho)` | `phi(x) = (1/(4*pi)) * iiint rho(y) / \|\|x-y\|\| dV (in R**3)` |
| 895 | `db96e1f2` | `Row` | `Generalized Stokes' Theorem (differential forms)` | `integral_M d omega = integral_(dM) omega` |
| 896 | `247b106a` | `Row` | `Spherical coordinates Jacobian` | `dV = r**2 * sin(theta) dr dtheta dphi` |
| 897 | `d014e4a7` | `Row` | `Cylindrical coordinates Jacobian` | `dV = r dr dtheta dz` |


#### P05.C03 Function Spaces and Functional Integrals (Calculus of Variations, Distributions)  (leaves 898..913, 16 leaves)

| ord | key | kind | expression | integral / analogue |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 898 | `f7ae29c0` | `Row` | `Euler-Lagrange inverse (from ODE to action)` | `S[q] = integral(t0..t1) L(t, q, q') dt where dL/dq - d/dt(dL/dq') = 0` |
| 899 | `1e415da7` | `Row` | `Dirichlet energy (inverse of -Laplacian u = f)` | `J[u] = integral_Omega ((1/2)*\|\|grad u\|\|**2 - f*u) dx` |
| 900 | `6c0a11f4` | `Row` | `p-Laplacian energy (inverse of -div(\|grad u\|^(p-2) grad u))` | `J_p[u] = (1/p) * integral_Omega \|\|grad u\|\|**p dx` |
| 901 | `52a296b7` | `Row` | `Total variation functional` | `TV(u) = integral_Omega \|\|grad u\|\| dx (or sup integral u div phi dx, \|\|phi\|\|_inf <= 1)` |
| 902 | `f59f28e7` | `Row` | `Dirac delta delta(x)` | `antiderivative: H(x) + C (Heaviside step); integral(-inf..inf) f(x)*delta(x - a) dx = f(a)` |
| 903 | `ea3cc586` | `Row` | `Heaviside step H(x)` | `antiderivative: max(0, x) + C = x * H(x) + C` |
| 904 | `f5907e19` | `Row` | `delta'(x) (distributional derivative of delta)` | `antiderivative: delta(x) + C; integral f(x)*delta'(x-a) dx = -f'(a)` |
| 905 | `49731ac5` | `Row` | `delta^(n)(x)` | `antiderivative: delta^(n-1)(x) + C; integral f(x)*delta^(n)(x-a) dx = (-1)**n * f^(n)(a)` |
| 906 | `a9d8a7a0` | `Row` | `1 / x (Cauchy principal value)` | `P.V. integral(-a..b) f(x)/x dx = lim_(eps->0+) (integral(-a..-eps) + integral(eps..b)) f(x)/x dx` |
| 907 | `b4976a9e` | `Row` | `Hilbert Transform H[f](x)` | `(1/pi) * P.V. integral(-inf..inf) f(t) / (x - t) dt` |
| 908 | `b3300ca8` | `Row` | `Weak antiderivative in Sobolev space W**(1,p)` | `u(x) = u(a) + integral(a..x) u'(t) dt (absolutely continuous representative)` |
| 909 | `da34b1ab` | `Row` | `Lebesgue integral integral f d mu` | `sup { sum c_i * mu(E_i) : 0 <= sum c_i * 1_(E_i) <= f }` |
| 910 | `8e229428` | `Row` | `Bochner integral (Banach-space valued)` | `limit of integrals of simple Banach-valued functions; \|\|integral f d mu\|\| <= integral \|\|f\|\| d mu` |
| 911 | `4e07287d` | `Row` | `Haar integral on compact group G` | `unique left-invariant Radon probability measure integral_G f(g*x) d mu(x) = integral_G f(x) d mu(x)` |
| 912 | `a4c624ae` | `Row` | `Wiener path integral` | `integral_(C[0,T]) F(w) dW(w) (Brownian bridge / Feynman-Kac formula)` |
| 913 | `6a735ac0` | `Row` | `Feynman path integral (formal)` | `integral D[q] exp((i/hbar) * S[q])` |


#### P05.C04 Tensors (index notation, Einstein summation; T, S tensors, g = metric)  (leaves 914..923, 10 leaves)

| ord | key | kind | expression | integral / analogue |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 914 | `bc7192d1` | `Row` | `Riemannian volume integral` | `integral_M f * sqrt(\|det g\|) d^n x` |
| 915 | `69de0702` | `Row` | `Divergence theorem on Riemannian manifold` | `integral_M (nabla_i V^i) sqrt(\|det g\|) d^n x = integral_(dM) V^i n_i dS` |
| 916 | `2320fb7e` | `Row` | `Gauss-Bonnet Theorem (2D closed surface M)` | `integral_M K dA = 2 * pi * chi(M) (K = Gaussian curvature, chi = Euler characteristic)` |
| 917 | `f2d17fd1` | `Row` | `Einstein-Hilbert Action` | `S_EH[g] = (1/(16*pi*G)) * integral_M (R - 2*Lambda) * sqrt(-det g) d^4 x` |
| 918 | `2cac57d4` | `Row` | `Yang-Mills Action` | `S_YM[A] = -(1/4) * integral tr(F_(mu nu) F^(mu nu)) * sqrt(-det g) d^4 x` |
| 919 | `f3f901ef` | `Row` | `Chern-Simons Action (3D)` | `S_CS[A] = (k/(4*pi)) * integral_M tr(A ^ dA + (2/3) A ^ A ^ A)` |
| 920 | `8820ec6b` | `Row` | `Geodesic length functional` | `L[gamma] = integral(0..1) sqrt(g_ij(gamma) * gamma'^i * gamma'^j) dt` |
| 921 | `7c600df9` | `Row` | `Covariant antiderivative along curve gamma(t)` | `parallel transport P_(t0->t) + integral(t0..t) P_(s->t)(nabla_t T(s)) ds` |
| 922 | `4ba8b836` | `Row` | `Contraction commutes with integral` | `integral C(T) d mu = C(integral T d mu)` |
| 923 | `198575a5` | `Row` | `Tensor-product linearity` | `integral (A ⊗ T(t)) dt = A ⊗ integral T(t) dt` |


#### P05.C05 Matrices (scalar functions and matrix-valued functions; X is n x n unless stated)  (leaves 924..940, 17 leaves)

| ord | key | kind | expression | integral / analogue |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 924 | `53907500` | `Row` | `I (identity map wrt X)` | `X + C` |
| 925 | `c6fdea91` | `Row` | `e**(t*A) wrt t` | `A**(-1) * (e**(t*A) - I) + C (invertible A); sum_(k=0..inf) t**(k+1)/(k+1)! * A**k + C` |
| 926 | `9de9f926` | `Row` | `X * e**(t*X) wrt t` | `e**(t*X) + C` |
| 927 | `20f5f94a` | `Row` | `integral(0..1) e**(s*X) * E * e**((1-s)*X) ds` | `Frechet derivative L_exp(X)[E] (Duhamel's formula)` |
| 928 | `9b2d1f3f` | `Row` | `integral(0..inf) (X + s*I)**(-1) * E * (X + s*I)**(-1) ds` | `Frechet derivative L_log(X)[E]` |
| 929 | `e955d7c7` | `Row` | `integral(0..inf) e**(s*A) * Q * e**(s*A^T) ds` | `Lyapunov solution P (A*P + P*A^T + Q = 0, Hurwitz A)` |
| 930 | `01bf8ce8` | `Row` | `integral(0..inf) e**(s*A) * C * e**(s*B) ds` | `Sylvester solution X (A*X + X*B + C = 0)` |
| 931 | `9d9bd71a` | `Row` | `tr(X**(n-1))^T wrt X` | `tr(X**n) / n + C` |
| 932 | `1b72c491` | `Row` | `A^T * B^T wrt X` | `tr(A * X * B) + C` |
| 933 | `a81a00b2` | `Row` | `X**(-T) wrt X` | `ln(det(X)) + C = tr(ln(X)) + C` |
| 934 | `de586ef6` | `Row` | `det(X) * X**(-T) wrt X` | `det(X) + C` |
| 935 | `29b5ea78` | `Row` | `e**(X^T) wrt X` | `tr(e**X) + C` |
| 936 | `ccc24da6` | `Row` | `f'(X)^T wrt X` | `tr(f(X)) + C` |
| 937 | `c12376dc` | `Row` | `Magnus expansion (solution of Y' = A(t)*Y)` | `Y(t) = exp(Omega(t)) * Y(0), Omega_1 = integral(0..t) A(s) ds, Omega_2 = (1/2)*integral(0..t) ds1 integral(0..s1) [A(s1), A(s2)] ds2` |
| 938 | `7076c41a` | `Row` | `Dyson series (time-ordered exponential)` | `T exp(integral(0..t) A(s) ds) = I + sum_(n=1..inf) integral(0..t) dt1 ... integral(0..t_(n-1)) A(t1)...A(tn) dtn` |
| 939 | `d7b30aae` | `Row` | `Haar integral on U(n) / O(n) (Weingarten calculus)` | `integral_U(n) U_i1j1 ... U*_k1l1 dU via Weingarten functions Wg(sigma, n)` |
| 940 | `8205f1d4` | `Row` | `Gaussian Unitary Ensemble (GUE) matrix integral` | `Z_N = integral exp(-(N/2)*tr(H**2)) dH` |


#### P05.C06 Number Theory and Discrete Structures  (leaves 941..952, 12 leaves)

| ord | key | kind | expression | integral / analogue |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 941 | `d6a09c1e` | `Row` | `Indefinite sum (discrete opposite of Delta f(x))` | `sum f(x) = F(x) + C where Delta F(x) = F(x+1) - F(x) = f(x)` |
| 942 | `16b82f29` | `Row` | `Abel Summation (Summation by Parts)` | `sum_(k=m..n) a_k * b_k = A_n * b_n - A_(m-1) * b_m - sum_(k=m..n-1) A_k * (b_(k+1) - b_k)` |
| 943 | `7dc18dd4` | `Row` | `Euler-Maclaurin Summation Formula` | `sum_(k=a+1..b) f(k) = integral(a..b) f(x) dx + sum_(k=1..p) (B_k/k!)*(f^(k-1)(b) - f^(k-1)(a)) + R_p` |
| 944 | `8c580a4c` | `Row` | `Dirichlet series antiderivative wrt s: -a_n * ln(n) * n**(-s)` | `a_n * n**(-s) + C (termwise)` |
| 945 | `ab5a98c6` | `Row` | `Dirichlet series integral wrt s (n >= 2)` | `integral sum_(n>=2) a_n * n**(-s) ds = -sum_(n>=2) a_n / (ln(n) * n**s) + C` |
| 946 | `f3576711` | `Row` | `zeta(s) Mellin integral representation` | `zeta(s) = (1 / Gamma(s)) * integral(0..inf) x**(s-1) / (e**x - 1) dx (Re(s) > 1)` |
| 947 | `4b850b7e` | `Row` | `Perron's Formula (summatory function from Dirichlet series)` | `sum_(n<=x) a_n = (1/(2*pi*i)) * integral(c-i*inf..c+i*inf) F(s) * x**s / s ds` |
| 948 | `40add4eb` | `Row` | `Mellin Transform M[f](s)` | `integral(0..inf) x**(s-1) * f(x) dx` |
| 949 | `29064dae` | `Row` | `Inverse Mellin Transform` | `(1/(2*pi*i)) * integral(c-i*inf..c+i*inf) x**(-s) * M[f](s) ds` |
| 950 | `27f92779` | `Row` | `Volkenborn p-adic integral` | `integral_(Z_p) f(x) dx = lim_(n->inf) p**(-n) * sum_(j=0..p**n-1) f(j)` |
| 951 | `3e032112` | `Row` | `Cauchy Coefficient Extraction integral` | `[z**n] f(z) = (1/(2*pi*i)) * oint f(z) / z**(n+1) dz` |
| 952 | `97c4ed77` | `Row` | `Mobius Inversion (discrete integral/derivative pair)` | `g(n) = sum_(d\|n) f(d) <=> f(n) = sum_(d\|n) mu(d) * g(n/d)` |


#### P05.C07 Discrete, q-, Time-Scale and Stochastic Calculus  (leaves 953..976, 24 leaves)

| ord | key | kind | expression | integral / analogue |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 953 | `705c7954` | `Row` | `Fundamental Theorem of Sum Calculus` | `sum_(k=a..b-1) Delta f(k) = f(b) - f(a)` |
| 954 | `cc219361` | `Row` | `x**(n falling) discrete antiderivative` | `x**((n+1) falling) / (n + 1) + C (n != -1)` |
| 955 | `939eee86` | `Row` | `a**x discrete antiderivative` | `a**x / (a - 1) + C (a != 1)` |
| 956 | `f4826819` | `Row` | `2**x discrete antiderivative` | `2**x + C` |
| 957 | `cb1b8f98` | `Row` | `C(x, k) discrete antiderivative` | `C(x, k + 1) + C` |
| 958 | `b928ddf2` | `Row` | `1 / (x + 1) discrete antiderivative` | `H_x + C (harmonic number)` |
| 959 | `7cb3f9e4` | `Row` | `ln(x) discrete antiderivative` | `ln(Gamma(x)) + C` |
| 960 | `c06d31aa` | `Row` | `x * x! discrete antiderivative` | `x! + C` |
| 961 | `665251a5` | `Row` | `sin(a*x) discrete antiderivative` | `-cos(a*(x - 1/2)) / (2 * sin(a/2)) + C` |
| 962 | `7e80ee62` | `Row` | `cos(a*x) discrete antiderivative` | `sin(a*(x - 1/2)) / (2 * sin(a/2)) + C` |
| 963 | `860384d4` | `Row` | `Jackson q-integral` | `integral(0..x) f(t) d_q t = (1 - q) * x * sum_(k=0..inf) q**k * f(q**k * x)` |
| 964 | `7f6d6c7b` | `Row` | `q-power antiderivative: x**n` | `x**(n+1) / [n+1]_q + C, [n]_q = (1 - q**n)/(1 - q)` |
| 965 | `f1980aaf` | `Row` | `Time-scale delta integral` | `integral(a..b) f^Delta(t) Delta t = f(b) - f(a)` |
| 966 | `8d291b53` | `Row` | `Time-scale nabla integral` | `integral(a..b) f^nabla(t) nabla t = f(b) - f(a)` |
| 967 | `f7c95ec4` | `Row` | `Ito stochastic integral` | `I_T(H) = integral(0..T) H_t dW_t = lim sum H_(t_i) * (W_(t_(i+1)) - W_(t_i))` |
| 968 | `9a808a60` | `Row` | `Ito integral of W_t dW_t` | `(1/2) * (W_T**2 - T)` |
| 969 | `4362b123` | `Row` | `Stratonovich integral of W_t o dW_t` | `(1/2) * W_T**2` |
| 970 | `3caaa22b` | `Row` | `Skorokhod integral` | `adjoint of Malliavin derivative D: E[F * delta(u)] = E[<DF, u>_H]` |
| 971 | `0b1e7cd5` | `Row` | `Riemann-Liouville fractional integral I**a f(x)` | `(1 / Gamma(a)) * integral(0..x) (x - t)**(a-1) * f(t) dt` |
| 972 | `36c95ef8` | `Row` | `Weyl fractional integral W**(-a) f(x)` | `(1 / Gamma(a)) * integral(x..inf) (t - x)**(a-1) * f(t) dt` |
| 973 | `e7f3be0f` | `Row` | `Lebesgue-Stieltjes integral` | `integral f(x) dg(x)` |
| 974 | `276597cb` | `Row` | `Choquet integral (non-additive capacity mu)` | `integral(0..inf) mu({x : f(x) >= t}) dt` |
| 975 | `23168283` | `Row` | `Sugeno integral (fuzzy measure mu)` | `sup_(alpha in [0,1]) min(alpha, mu({x : f(x) >= alpha}))` |
| 976 | `f2f3b341` | `Row` | `Kantorovich dual integral (optimal transport)` | `sup_(phi + psi <= c) (integral phi d mu + integral psi d nu)` |


### Part P06 — INDEFINITE INTEGRAL HANDBOOK (GRADSHTEYN-RYZHIK STYLE EXTENSION)  (leaves 977..1497)


#### P06.C01 Core Rules  (leaves 977..977, 1 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 977 | `a113d79b` | `Rule` | `Extension part` | `additional indefinite-integral families (partial-fraction cases, radicals, Euler and Chebyshev substitutions, trig/hyperbolic powers and products, reduction formulas, inverse functions, logs, x**n times transcendental functions, quadratic radicals in all sign cases), each with the domain on which the antiderivative is valid (all results + C; a, b, c, p, q, m, n are constants, a > 0 unless stated).` |


#### P06.C02 Rational Functions and Partial-Fraction Cases (extension)  (leaves 978..1027, 50 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Quadratic denominators by discriminant** | |
| 978 | `3f6a9c91` | `Row` | `1 / (x**2 + a*x + b) (4*b > a**2)` | `(2/sqrt(4*b - a**2)) * atan((2*x + a)/sqrt(4*b - a**2)) + C` |
| 979 | `21ccfb45` | `Row` | `1 / (x**2 + a*x + b) (a**2 > 4*b)` | `(1/sqrt(a**2 - 4*b)) * ln(\|(2*x + a - sqrt(a**2 - 4*b))/(2*x + a + sqrt(a**2 - 4*b))\|) + C` |
| 980 | `484ec0c0` | `Row` | `1 / (x**2 + a*x + b) (a**2 = 4*b)` | `-2 / (2*x + a) + C` |
| 981 | `dc888d79` | `Row` | `1 / (a*x**2 + b*x + c) (4*a*c > b**2)` | `(2/sqrt(4*a*c - b**2)) * atan((2*a*x + b)/sqrt(4*a*c - b**2)) + C` |
| 982 | `c17e8d42` | `Row` | `(p*x + q) / (x**2 + a**2)` | `(p/2) * ln(x**2 + a**2) + (q/a) * atan(x/a) + C` |
| 983 | `f218ee93` | `Row` | `(p*x + q) / (x**2 + a*x + b) (4*b > a**2)` | `(p/2) * ln(x**2 + a*x + b) + ((2*q - a*p)/sqrt(4*b - a**2)) * atan((2*x + a)/sqrt(4*b - a**2)) + C` |
| 984 | `e220b2d3` | `Row` | `(p*x + q) / (x**2 + a*x + b)**2 (4*b > a**2)` | `-p/(2*(x**2 + a*x + b)) + ((2*q - a*p)/(4*b - a**2)) * ((2*x + a)/(x**2 + a*x + b) + (4/sqrt(4*b - a**2)) * atan((2*x + a)/sqrt(4*b - a**2))) / 2 + C` |
| | | | **Powers of x**2 + a**2 and x**2 - a**2** | |
| 985 | `4119dd59` | `Row` | `1 / (x**2 + a**2)**3` | `x / (4*a**2*(x**2 + a**2)**2) + 3*x / (8*a**4*(x**2 + a**2)) + 3*atan(x/a) / (8*a**5) + C` |
| 986 | `0ad9052b` | `Row` | `x / (x**2 + a**2)**2` | `-1 / (2*(x**2 + a**2)) + C` |
| 987 | `c37cb293` | `Row` | `x**2 / (x**2 + a**2)**2` | `-x / (2*(x**2 + a**2)) + atan(x/a) / (2*a) + C` |
| 988 | `c27cb100` | `Row` | `x**2 / (x**2 + a**2)**3` | `-x / (4*(x**2 + a**2)**2) + x / (8*a**2*(x**2 + a**2)) + atan(x/a) / (8*a**3) + C` |
| 989 | `cd90565c` | `Row` | `1 / (x**2 - a**2)**2` | `-x / (2*a**2*(x**2 - a**2)) - (1/(4*a**3)) * ln(\|(x - a)/(x + a)\|) + C` |
| 990 | `28e92925` | `Row` | `x**2 / (x**2 - a**2)**2` | `-x / (2*(x**2 - a**2)) + (1/(4*a)) * ln(\|(x - a)/(x + a)\|) + C` |
| 991 | `4219deec` | `Row` | `1 / (x**2 + a**2)**4` | `x/(6*a**2*(x**2 + a**2)**3) + 5*x/(24*a**4*(x**2 + a**2)**2) + 5*x/(16*a**6*(x**2 + a**2)) + 5*atan(x/a)/(16*a**7) + C` |
| 992 | `c846b3a7` | `Row` | `I_n = integral(dx/(x**2 + a**2)**n) (recurrence, n >= 2)` | `I_n = x / (2*(n-1)*a**2*(x**2 + a**2)**(n-1)) + ((2*n - 3)/(2*(n-1)*a**2)) * I_(n-1), I_1 = atan(x/a)/a` |
| 993 | `62412a42` | `Row` | `J_n = integral(dx/(x**2 - a**2)**n) (recurrence, n >= 2)` | `J_n = -x / (2*(n-1)*a**2*(x**2 - a**2)**(n-1)) - ((2*n - 3)/(2*(n-1)*a**2)) * J_(n-1), J_1 = (1/(2*a)) * ln(\|(x - a)/(x + a)\|)` |
| | | | **Simple poles, double poles and mixed denominators** | |
| 994 | `dc2d6f17` | `Row` | `1 / (x*(x + a))` | `(1/a) * ln(\|x/(x + a)\|) + C` |
| 995 | `2a09a40f` | `Row` | `1 / (x**2*(x + a))` | `-1/(a*x) + (1/a**2) * ln(\|(x + a)/x\|) + C` |
| 996 | `fa7539cd` | `Row` | `1 / (x*(x + a)**2)` | `1/(a*(x + a)) + (1/a**2) * ln(\|x/(x + a)\|) + C` |
| 997 | `6e5ad7af` | `Row` | `1 / (x*(x**2 + a**2))` | `(1/(2*a**2)) * ln(x**2/(x**2 + a**2)) + C` |
| 998 | `27dc7047` | `Row` | `1 / (x**2*(x**2 + a**2))` | `-1/(a**2*x) - atan(x/a)/a**3 + C` |
| 999 | `f316a2e7` | `Row` | `1 / (x*(x**2 - a**2)) (x > a)` | `(1/(2*a**2)) * ln(\|(x**2 - a**2)/x**2\|) + C` |
| 1000 | `ea3aecc1` | `Row` | `1 / (x**2*(x**2 - a**2))` | `1/(a**2*x) + (1/(2*a**3)) * ln(\|(x - a)/(x + a)\|) + C` |
| 1001 | `6fd5effd` | `Row` | `1 / ((x - a)**2*(x - b)) (a != b)` | `-1/((a - b)*(x - a)) - (1/(a - b)**2) * ln(\|(x - a)/(x - b)\|) + C` |
| 1002 | `89ced20b` | `Row` | `1 / ((x + a)*(x + b)*(x + c)) (a, b, c distinct, x > 0)` | `ln(x + a)/((b - a)*(c - a)) + ln(x + b)/((a - b)*(c - b)) + ln(x + c)/((a - c)*(b - c)) + C` |
| 1003 | `c6c6383c` | `Row` | `x / ((x + a)*(x + b)) (a != b)` | `(a*ln(\|x + a\|) - b*ln(\|x + b\|))/(a - b) + C` |
| 1004 | `a8f8d5e4` | `Row` | `(a*x + b) / (c*x + d) (c != 0)` | `(a/c)*x + ((b*c - a*d)/c**2) * ln(\|c*x + d\|) + C` |
| 1005 | `73d936f1` | `Row` | `1 / (x*(x**3 + a)) (a > 0; general n: (1/(n*a)) * ln(x**n/(x**n + a)))` | `(1/(3*a)) * ln(x**3/(x**3 + a)) + C` |
| 1006 | `08c68c35` | `Row` | `x**2 / (x**3 + a**3)` | `(1/3) * ln(x**3 + a**3) + C` |
| 1007 | `a3283300` | `Row` | `x**3 / (x**4 + a**4)` | `(1/4) * ln(x**4 + a**4) + C` |
| 1008 | `2feddee5` | `Row` | `(2*x + a) / (x**2 + a*x + b)` | `ln(\|x**2 + a*x + b\|) + C` |
| | | | **Cubic and quartic denominators** | |
| 1009 | `c603af22` | `Row` | `1 / (x**3 + a**3)` | `(1/(6*a**2)) * ln((x + a)**2/(x**2 - a*x + a**2)) + (1/(sqrt(3)*a**2)) * atan((2*x - a)/(sqrt(3)*a)) + C` |
| 1010 | `c730ec84` | `Row` | `1 / (x**3 - a**3) (x > a)` | `(1/(6*a**2)) * ln((x - a)**2/(x**2 + a*x + a**2)) - (1/(sqrt(3)*a**2)) * atan((2*x + a)/(sqrt(3)*a)) + C` |
| 1011 | `4e2c051d` | `Row` | `x / (x**3 + a**3)` | `(1/(6*a)) * ln((x**2 - a*x + a**2)/(x + a)**2) + (1/(sqrt(3)*a)) * atan((2*x - a)/(sqrt(3)*a)) + C` |
| 1012 | `12f239a9` | `Row` | `x / (x**3 - a**3) (x > a)` | `(1/(6*a)) * ln((x - a)**2/(x**2 + a*x + a**2)) + (1/(sqrt(3)*a)) * atan((2*x + a)/(sqrt(3)*a)) + C` |
| 1013 | `2860de00` | `Row` | `1 / (x**4 + a**4)` | `(1/(4*sqrt(2)*a**3)) * ln((x**2 + sqrt(2)*a*x + a**2)/(x**2 - sqrt(2)*a*x + a**2)) + (1/(2*sqrt(2)*a**3)) * (atan(sqrt(2)*x/a + 1) + atan(sqrt(2)*x/a - 1)) + C` |
| 1014 | `829cfb6b` | `Row` | `x**2 / (x**4 + a**4)` | `(1/(4*sqrt(2)*a)) * ln((x**2 - sqrt(2)*a*x + a**2)/(x**2 + sqrt(2)*a*x + a**2)) + (1/(2*sqrt(2)*a)) * (atan(sqrt(2)*x/a + 1) + atan(sqrt(2)*x/a - 1)) + C` |
| 1015 | `f224b333` | `Row` | `x / (x**4 + a**4)` | `atan(x**2/a**2) / (2*a**2) + C` |
| 1016 | `c315eb3e` | `Row` | `1 / (x**4 - a**4)` | `(1/(4*a**3)) * ln(\|(x - a)/(x + a)\|) - atan(x/a)/(2*a**3) + C` |
| 1017 | `1245e895` | `Row` | `x**2 / (x**4 - a**4)` | `(1/(4*a)) * ln(\|(x - a)/(x + a)\|) + atan(x/a)/(2*a) + C` |
| 1018 | `2e7e2ca0` | `Row` | `(x**2 + 1) / (x**4 + 1) (x > 0 (add pi/sqrt(2) across x = 0))` | `(1/sqrt(2)) * atan((x**2 - 1)/(sqrt(2)*x)) + C` |
| 1019 | `155d8ae0` | `Row` | `(x**2 - 1) / (x**4 + 1)` | `(1/(2*sqrt(2))) * ln((x**2 - sqrt(2)*x + 1)/(x**2 + sqrt(2)*x + 1)) + C` |
| 1020 | `38a7b1f9` | `Row` | `1 / (x**4 + x**2 + 1)` | `(1/4) * ln((x**2 + x + 1)/(x**2 - x + 1)) + (1/(2*sqrt(3))) * (atan((2*x + 1)/sqrt(3)) + atan((2*x - 1)/sqrt(3))) + C` |
| 1021 | `947a8c54` | `Row` | `1 / (x**4 + 1)**2` | `x/(4*(x**4 + 1)) + (3/4) * (1/(4*sqrt(2))) * ln((x**2 + sqrt(2)*x + 1)/(x**2 - sqrt(2)*x + 1)) + (3/4) * (1/(2*sqrt(2))) * (atan(sqrt(2)*x + 1) + atan(sqrt(2)*x - 1)) + C` |
| 1022 | `a3cbbeb2` | `Row` | `(x**4 + 1) / (x**6 + 1)` | `atan(x) + atan(x**3)/3 + C` |
| 1023 | `e629b298` | `Row` | `1 / (x**6 + 1)` | `(1/3)*atan(x) + (1/(4*sqrt(3)))*ln((x**2 + sqrt(3)*x + 1)/(x**2 - sqrt(3)*x + 1)) + (1/6)*(atan(2*x + sqrt(3)) + atan(2*x - sqrt(3))) + C` |
| 1024 | `4a4f3bbc` | `Row` | `1 / (x**3 + x)` | `ln(x) - ln(x**2 + 1)/2 + C` |
| 1025 | `4fb77f2a` | `Row` | `1 / (x**5 + x)` | `ln(x)/1 - ln(x**4 + 1)/4 + C` |
| 1026 | `271cd8cd` | `Row` | `1 / (x**2*(x**2 + 1)**2)` | `-1/x - 3*atan(x)/2 - x/(2*(x**2 + 1)) + C` |
| 1027 | `43031f61` | `Row` | `(x**2 + 2) / (x**2 + 1)**2` | `(3/2)*atan(x) + x/(2*(x**2 + 1)) + C` |


#### P06.C03 Radicals - sqrt(a**2 +- x**2), sqrt(x**2 - a**2), Euler Substitutions, Chebyshev Binomial Differentials (extension)  (leaves 1028..1098, 71 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Basic radical forms (three sign cases; valid on 0 < x < a for a**2 - x**2, x > a for x**2 - a**2)** | |
| 1028 | `490bbab4` | `Row` | `sqrt(a**2 - x**2) (\|x\| < a)` | `(x/2)*sqrt(a**2 - x**2) + (a**2/2)*asin(x/a) + C` |
| 1029 | `6b640364` | `Row` | `sqrt(a**2 + x**2)` | `(x/2)*sqrt(a**2 + x**2) + (a**2/2)*asinh(x/a) + C` |
| 1030 | `7728030c` | `Row` | `sqrt(x**2 - a**2) (x > a)` | `(x/2)*sqrt(x**2 - a**2) - (a**2/2)*ln(x + sqrt(x**2 - a**2)) + C` |
| 1031 | `a79c4340` | `Row` | `1 / sqrt(a**2 - x**2) (\|x\| < a)` | `asin(x/a) + C` |
| 1032 | `9d513148` | `Row` | `1 / sqrt(a**2 + x**2) (equals ln(x + sqrt(x**2 + a**2)) - ln(a))` | `asinh(x/a) + C` |
| 1033 | `4215cc18` | `Row` | `1 / sqrt(x**2 - a**2) (x > a)` | `ln(x + sqrt(x**2 - a**2)) + C` |
| 1034 | `f3ce8acd` | `Row` | `x / sqrt(a**2 - x**2) (\|x\| < a)` | `-sqrt(a**2 - x**2) + C` |
| 1035 | `f4c90277` | `Row` | `x / sqrt(a**2 + x**2)` | `sqrt(a**2 + x**2) + C` |
| 1036 | `8207dcfd` | `Row` | `x / sqrt(x**2 - a**2) (x > a)` | `sqrt(x**2 - a**2) + C` |
| 1037 | `6ac412d5` | `Row` | `x**2 / sqrt(a**2 - x**2) (\|x\| < a)` | `-(x/2)*sqrt(a**2 - x**2) + (a**2/2)*asin(x/a) + C` |
| 1038 | `12ef648f` | `Row` | `x**2 / sqrt(a**2 + x**2)` | `(x/2)*sqrt(a**2 + x**2) - (a**2/2)*asinh(x/a) + C` |
| 1039 | `af7d2c85` | `Row` | `x**2 / sqrt(x**2 - a**2) (x > a)` | `(x/2)*sqrt(x**2 - a**2) + (a**2/2)*ln(x + sqrt(x**2 - a**2)) + C` |
| 1040 | `fc119f68` | `Row` | `x**3 / sqrt(a**2 + x**2)` | `(x**2 - 2*a**2)*sqrt(a**2 + x**2)/3 + C` |
| 1041 | `53fde240` | `Row` | `x**3 / sqrt(a**2 - x**2) (\|x\| < a)` | `-(x**2 + 2*a**2)*sqrt(a**2 - x**2)/3 + C` |
| 1042 | `3af9818e` | `Row` | `x * sqrt(a**2 - x**2) (\|x\| < a)` | `-(a**2 - x**2)**(3/2)/3 + C` |
| 1043 | `f7431bd6` | `Row` | `x * sqrt(a**2 + x**2)` | `(a**2 + x**2)**(3/2)/3 + C` |
| 1044 | `6eb46cb6` | `Row` | `x**2 * sqrt(a**2 - x**2) (\|x\| < a)` | `(x/8)*(2*x**2 - a**2)*sqrt(a**2 - x**2) + (a**4/8)*asin(x/a) + C` |
| 1045 | `cca865ce` | `Row` | `x**2 * sqrt(a**2 + x**2)` | `(x/8)*(2*x**2 + a**2)*sqrt(a**2 + x**2) - (a**4/8)*asinh(x/a) + C` |
| 1046 | `e7316d12` | `Row` | `x**2 * sqrt(x**2 - a**2) (x > a)` | `(x/8)*(2*x**2 - a**2)*sqrt(x**2 - a**2) - (a**4/8)*ln(x + sqrt(x**2 - a**2)) + C` |
| | | | **Three-halves powers** | |
| 1047 | `b4c9816b` | `Row` | `(a**2 - x**2)**(3/2) (\|x\| < a)` | `(x/8)*(5*a**2 - 2*x**2)*sqrt(a**2 - x**2) + (3*a**4/8)*asin(x/a) + C` |
| 1048 | `c6eecdb9` | `Row` | `(a**2 + x**2)**(3/2)` | `(x/8)*(2*x**2 + 5*a**2)*sqrt(a**2 + x**2) + (3*a**4/8)*asinh(x/a) + C` |
| 1049 | `a7cf82b3` | `Row` | `(x**2 - a**2)**(3/2) (x > a)` | `(x/8)*(2*x**2 - 5*a**2)*sqrt(x**2 - a**2) + (3*a**4/8)*ln(x + sqrt(x**2 - a**2)) + C` |
| 1050 | `1e7178bf` | `Row` | `1 / (a**2 - x**2)**(3/2) (\|x\| < a)` | `x / (a**2*sqrt(a**2 - x**2)) + C` |
| 1051 | `ff83acf5` | `Row` | `1 / (a**2 + x**2)**(3/2)` | `x / (a**2*sqrt(a**2 + x**2)) + C` |
| 1052 | `d3a6d6d7` | `Row` | `1 / (x**2 - a**2)**(3/2) (x > a)` | `-x / (a**2*sqrt(x**2 - a**2)) + C` |
| 1053 | `8a08fabc` | `Row` | `x / (a**2 - x**2)**(3/2) (\|x\| < a)` | `1 / sqrt(a**2 - x**2) + C` |
| 1054 | `8c05179c` | `Row` | `x / (a**2 + x**2)**(3/2)` | `-1 / sqrt(a**2 + x**2) + C` |
| 1055 | `abb12a34` | `Row` | `x**2 / (a**2 + x**2)**(3/2)` | `-x/sqrt(a**2 + x**2) + asinh(x/a) + C` |
| 1056 | `b7916aa4` | `Row` | `x**2 / (a**2 - x**2)**(3/2) (\|x\| < a)` | `x/sqrt(a**2 - x**2) - asin(x/a) + C` |
| 1057 | `4132c153` | `Row` | `1 / (a**2 + x**2)**(5/2)` | `x/(3*a**2*(a**2 + x**2)**(3/2)) + 2*x/(3*a**4*sqrt(a**2 + x**2)) + C` |
| | | | **Radical over x and x**2** | |
| 1058 | `2a298c7d` | `Row` | `sqrt(a**2 - x**2) / x (0 < x < a)` | `sqrt(a**2 - x**2) - a*ln((a + sqrt(a**2 - x**2))/x) + C` |
| 1059 | `13fe0744` | `Row` | `sqrt(a**2 + x**2) / x (x > 0)` | `sqrt(a**2 + x**2) - a*ln((a + sqrt(a**2 + x**2))/x) + C` |
| 1060 | `0d1e94d1` | `Row` | `sqrt(x**2 - a**2) / x (x > a)` | `sqrt(x**2 - a**2) - a*acos(a/x) + C` |
| 1061 | `45d58bc5` | `Row` | `sqrt(a**2 - x**2) / x**2 (0 < x < a)` | `-sqrt(a**2 - x**2)/x - asin(x/a) + C` |
| 1062 | `f138a6c4` | `Row` | `sqrt(a**2 + x**2) / x**2 (x > 0)` | `-sqrt(a**2 + x**2)/x + asinh(x/a) + C` |
| 1063 | `5b1cf3d1` | `Row` | `sqrt(x**2 - a**2) / x**2 (x > a)` | `-sqrt(x**2 - a**2)/x + ln(x + sqrt(x**2 - a**2)) + C` |
| 1064 | `5917b5e0` | `Row` | `sqrt(a**2 - x**2) / x**3 (0 < x < a)` | `-sqrt(a**2 - x**2)/(2*x**2) + (1/(2*a))*ln((a + sqrt(a**2 - x**2))/x) + C` |
| 1065 | `a25f7bfd` | `Row` | `sqrt(a**2 + x**2) / x**3 (x > 0)` | `-sqrt(a**2 + x**2)/(2*x**2) - (1/(2*a))*ln((a + sqrt(a**2 + x**2))/x) + C` |
| 1066 | `5279d7dd` | `Row` | `1 / (x*sqrt(a**2 - x**2)) (0 < x < a)` | `-(1/a)*ln((a + sqrt(a**2 - x**2))/x) + C` |
| 1067 | `2d77d5d4` | `Row` | `1 / (x*sqrt(a**2 + x**2)) (x > 0)` | `-(1/a)*ln((a + sqrt(a**2 + x**2))/x) + C` |
| 1068 | `7faec649` | `Row` | `1 / (x*sqrt(x**2 - a**2)) (x > a)` | `(1/a)*acos(a/x) + C` |
| 1069 | `55d5eff5` | `Row` | `1 / (x**2*sqrt(a**2 - x**2)) (0 < x < a)` | `-sqrt(a**2 - x**2)/(a**2*x) + C` |
| 1070 | `e6f487dc` | `Row` | `1 / (x**2*sqrt(a**2 + x**2)) (x > 0)` | `-sqrt(a**2 + x**2)/(a**2*x) + C` |
| 1071 | `5f172bd1` | `Row` | `1 / (x**2*sqrt(x**2 - a**2)) (x > a)` | `sqrt(x**2 - a**2)/(a**2*x) + C` |
| 1072 | `1aeb4eb6` | `Row` | `1 / (x**3*sqrt(x**2 - a**2)) (x > a)` | `sqrt(x**2 - a**2)/(2*a**2*x**2) + acos(a/x)/(2*a**3) + C` |
| 1073 | `2ab5ff56` | `Row` | `1 / (x**4*sqrt(a**2 + x**2)) (x > 0)` | `(2*x**2 - a**2)*sqrt(a**2 + x**2)/(3*a**4*x**3) + C` |
| | | | **Radical times rational factor** | |
| 1074 | `152fdcc2` | `Row` | `sqrt(a**2 - x**2) / (a**2 + x**2) (\|x\| < a)` | `-asin(x/a) + sqrt(2)*atan(sqrt(2)*x/sqrt(a**2 - x**2)) + C` |
| 1075 | `a56fef6d` | `Row` | `1 / ((x**2 + a**2)*sqrt(x**2 + b**2)) (b > a > 0)` | `atan(x*sqrt(b**2 - a**2)/(a*sqrt(x**2 + b**2)))/(a*sqrt(b**2 - a**2)) + C` |
| 1076 | `a6b719de` | `Row` | `1 / ((x**2 + a**2)*sqrt(x**2 - a**2)) (x > a)` | `-(1/(2*sqrt(2)*a**2))*ln((sqrt(2)*x/sqrt(x**2 - a**2) - 1)/(sqrt(2)*x/sqrt(x**2 - a**2) + 1)) + C` |
| 1077 | `70940b95` | `Row` | `sqrt(x + a) (x > -a)` | `(2/3)*(x + a)**(3/2) + C` |
| 1078 | `f29add63` | `Row` | `x * sqrt(x + a) (x > -a)` | `(2/15)*(3*x - 2*a)*(x + a)**(3/2) + C` |
| 1079 | `dfbbbd06` | `Row` | `x / sqrt(x + a) (x > -a)` | `(2/3)*(x - 2*a)*sqrt(x + a) + C` |
| 1080 | `bff853d8` | `Row` | `sqrt(x) / (x + a) (x >= 0)` | `2*sqrt(x) - 2*sqrt(a)*atan(sqrt(x/a)) + C` |
| 1081 | `c7176189` | `Row` | `1 / (sqrt(x) * (x + a)) (x > 0)` | `(2/sqrt(a))*atan(sqrt(x/a)) + C` |
| 1082 | `348cdeac` | `Row` | `1 / (sqrt(x + a) + sqrt(x + b)) (a != b)` | `(2/(3*(a - b)))*((x + a)**(3/2) - (x + b)**(3/2)) + C` |
| 1083 | `c788b47e` | `Row` | `1 / (x*sqrt(1 + x)) (x > 0)` | `ln((sqrt(1 + x) - 1)/(sqrt(1 + x) + 1)) + C` |
| 1084 | `9ce9b0a1` | `Row` | `1 / (x*sqrt(x - 1)) (x > 1)` | `2*atan(sqrt(x - 1)) + C` |
| 1085 | `94da6f24` | `Row` | `1 / (1 + sqrt(x)) (x > 0)` | `2*sqrt(x) - 2*ln(1 + sqrt(x)) + C` |
| 1086 | `aac0695f` | `Row` | `1 / (x + sqrt(x)) (x > 0)` | `2*ln(1 + sqrt(x)) + C` |
| 1087 | `43ffcec7` | `Row` | `1 / (1 + cbrt(x)) (x > 0)` | `3*(cbrt(x)**2/2 - cbrt(x) + ln(1 + cbrt(x))) + C` |
| 1088 | `4c4b531a` | `Row` | `sqrt(1 + sqrt(x)) (x > 0)` | `(4/5)*(1 + sqrt(x))**(5/2) - (4/3)*(1 + sqrt(x))**(3/2) + C` |
| 1089 | `95b47141` | `Row` | `1 / (sqrt(x) + cbrt(x)) (x > 0)` | `2*sqrt(x) - 3*cbrt(x) + 6*x**(1/6) - 6*ln(1 + x**(1/6)) + C` |
| 1090 | `be5343e1` | `Row` | `sqrt((a + x)/(a - x)) (\|x\| < a)` | `a*asin(x/a) - sqrt(a**2 - x**2) + C` |
| 1091 | `089f84c9` | `Row` | `sqrt((a - x)/(a + x)) (\|x\| < a)` | `a*asin(x/a) + sqrt(a**2 - x**2) + C` |
| 1092 | `d36fec33` | `Row` | `sqrt((x - a)/(x + a)) (x > a)` | `sqrt(x**2 - a**2) - a*ln(x + sqrt(x**2 - a**2)) + C` |
| 1093 | `cf3f8dce` | `Row` | `1 / sqrt(x*(x + a)) (x > 0)` | `2*ln(sqrt(x) + sqrt(x + a)) + C` |
| 1094 | `f5cc01ff` | `Row` | `1 / sqrt(x*(a - x)) (0 < x < a)` | `2*asin(sqrt(x/a)) + C` |
| 1095 | `4beddabb` | `Row` | `sqrt(x*(a - x)) (0 < x < a)` | `((x - a/2)/2)*sqrt(x*(a - x)) + (a**2/8)*asin((2*x - a)/a) + C` |
| 1096 | `b1000d72` | `Row` | `sqrt(x/(a - x)) (0 < x < a)` | `a*asin(sqrt(x/a)) - sqrt(x*(a - x)) + C` |
| 1097 | `afcabe26` | `Row` | `sqrt(x/(a + x))` | `sqrt(x*(a + x)) - a*ln(sqrt(x) + sqrt(x + a)) + C` |
| 1098 | `70a7bb63` | `Row` | `x * sqrt((a - x)/(a + x)) (\|x\| < a)` | `(x/2 - a)*sqrt(a**2 - x**2) - (a**2/2)*asin(x/a) + C` |


#### P06.C04 General Quadratic Radicals R = a*x**2 + b*x + c (all sign cases) and Euler/Chebyshev Rules  (leaves 1099..1135, 37 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Standard integrals of 1/sqrt(R) and sqrt(R)** | |
| 1099 | `e1f597c8` | `Row` | `1 / sqrt(a*x**2 + b*x + c) (a > 0, R > 0)` | `(1/sqrt(a))*ln(2*sqrt(a*(a*x**2 + b*x + c)) + 2*a*x + b) + C` |
| 1100 | `472decb8` | `Row` | `1 / sqrt(a*x**2 + b*x + c) (a < 0, b**2 > 4*a*c, R > 0)` | `-(1/sqrt(-a))*asin((2*a*x + b)/sqrt(b**2 - 4*a*c)) + C` |
| 1101 | `e8986ac6` | `Row` | `1 / sqrt(a*x**2 + b*x + c) (a > 0, 4*a*c > b**2)` | `(1/sqrt(a))*asinh((2*a*x + b)/sqrt(4*a*c - b**2)) + C` |
| 1102 | `b024fa92` | `Row` | `1 / sqrt(a*x**2 + b*x + c) (a > 0, b**2 > 4*a*c, 2*a*x + b > sqrt(b**2 - 4*a*c))` | `(1/sqrt(a))*acosh((2*a*x + b)/sqrt(b**2 - 4*a*c)) + C` |
| 1103 | `92c26d2a` | `Row` | `sqrt(a*x**2 + b*x + c) (a > 0, 4*a*c > b**2)` | `((2*a*x + b)/(4*a))*sqrt(a*x**2 + b*x + c) + ((4*a*c - b**2)/(8*a**(3/2)))*asinh((2*a*x + b)/sqrt(4*a*c - b**2)) + C` |
| 1104 | `3cc98a3c` | `Row` | `sqrt(a*x**2 + b*x + c) (a < 0, b**2 > 4*a*c, R > 0)` | `((2*a*x + b)/(4*a))*sqrt(a*x**2 + b*x + c) + ((4*a*c - b**2)/(8*(-a)**(3/2)))*asin((2*a*x + b)/sqrt(b**2 - 4*a*c)) + C` |
| 1105 | `01acabc7` | `Row` | `x / sqrt(a*x**2 + b*x + c) (a > 0, 4*a*c > b**2)` | `sqrt(a*x**2 + b*x + c)/a - (b/(2*a))*asinh((2*a*x + b)/sqrt(4*a*c - b**2))/sqrt(a) + C` |
| 1106 | `b0758f15` | `Row` | `x / sqrt(a*x**2 + b*x + c) (a < 0, R > 0)` | `sqrt(a*x**2 + b*x + c)/a + (b/(2*a*sqrt(-a)))*asin((2*a*x + b)/sqrt(b**2 - 4*a*c)) + C` |
| 1107 | `662945ba` | `Row` | `x**2 / sqrt(x**2 + b*x + c) (4*c > b**2)` | `((2*x - 3*b)/4)*sqrt(x**2 + b*x + c) + ((3*b**2 - 4*c)/8)*asinh((2*x + b)/sqrt(4*c - b**2)) + C` |
| 1108 | `11466724` | `Row` | `1 / (a*x**2 + b*x + c)**(3/2) (4*a*c != b**2, R > 0)` | `2*(2*a*x + b)/((4*a*c - b**2)*sqrt(a*x**2 + b*x + c)) + C` |
| 1109 | `35dd5b47` | `Row` | `(a*x**2 + b*x + c)**(3/2) (a > 0, 4*a*c > b**2)` | `((2*a*x + b)*(8*a*(a*x**2 + b*x + c) + 3*(4*a*c - b**2))/(64*a**2))*sqrt(a*x**2 + b*x + c) + (3*(4*a*c - b**2)**2/(128*a**(5/2)))*asinh((2*a*x + b)/sqrt(4*a*c - b**2)) + C` |
| 1110 | `32daa23d` | `Row` | `1 / (x*sqrt(a*x**2 + b*x + c)) (c > 0, x > 0)` | `-(1/sqrt(c))*ln((2*c + b*x + 2*sqrt(c)*sqrt(a*x**2 + b*x + c))/x) + C` |
| 1111 | `0b2f3a27` | `Row` | `1 / (x*sqrt(a*x**2 + b*x + c)) (c < 0, b**2 > 4*a*c, x > 0)` | `(1/sqrt(-c))*asin((b*x + 2*c)/(abs(x)*sqrt(b**2 - 4*a*c))) + C` |
| 1112 | `bfcad115` | `Row` | `1 / ((x + p)*sqrt(x**2 + a**2)) (x + p > 0)` | `-(1/sqrt(p**2 + a**2))*ln((a**2 - p*x + sqrt(p**2 + a**2)*sqrt(x**2 + a**2))/(x + p)) + C` |
| 1113 | `d64d3c0e` | `Row` | `(a*x + b)/sqrt(x**2 + c) (c > 0)` | `a*sqrt(x**2 + c) + b*asinh(x/sqrt(c)) + C` |
| | | | **Euler substitutions for integral R(x, sqrt(a*x**2 + b*x + c)) dx (R rational)** | |
| 1114 | `b15bd303` | `Row` | `Euler substitution 1 (a > 0) : sqrt(a*x**2 + b*x + c) = t - sqrt(a)*x` | `x = (t**2 - c)/(b + 2*sqrt(a)*t), dx = 2*(sqrt(a)*t**2 + b*t + sqrt(a)*c)/(b + 2*sqrt(a)*t)**2 dt, integrand becomes rational in t` |
| 1115 | `59cf5d90` | `Row` | `Euler substitution 2 (c > 0) : sqrt(a*x**2 + b*x + c) = x*t + sqrt(c)` | `x = (2*sqrt(c)*t - b)/(a - t**2), integrand becomes rational in t` |
| 1116 | `e0874225` | `Row` | `Euler substitution 3 (real roots x1, x2 of a*x**2 + b*x + c) : sqrt(a*(x - x1)*(x - x2)) = t*(x - x1)` | `x = (a*x2 - x1*t**2)/(a - t**2), integrand becomes rational in t` |
| 1117 | `6a6717c6` | `Row` | `Trigonometric substitution for sqrt(a**2 - x**2)` | `x = a*sin(t), sqrt = a*cos(t), dx = a*cos(t) dt (\|t\| <= pi/2)` |
| 1118 | `86f44fac` | `Row` | `Trigonometric substitution for sqrt(a**2 + x**2)` | `x = a*tan(t) or x = a*sinh(t), sqrt = a*sec(t) or a*cosh(t)` |
| 1119 | `0a9f18ac` | `Row` | `Trigonometric substitution for sqrt(x**2 - a**2)` | `x = a*sec(t) or x = a*cosh(t), sqrt = a*tan(t) or a*sinh(t) (x > a)` |
| 1120 | `7008820a` | `Row` | `Completion of the square` | `a*x**2 + b*x + c = a*((x + b/(2*a))**2 + (4*a*c - b**2)/(4*a**2)), reduces any quadratic radical to one of the three basic forms` |
| 1121 | `6a1cf33c` | `Row` | `Rationalization of linear fractional radical` | `integral R(x, ((a*x + b)/(c*x + d))**(1/n)) dx: t**n = (a*x + b)/(c*x + d) gives a rational integrand` |
| 1122 | `85ed030d` | `Row` | `Rationalization of fractional powers` | `integral R(x, x**(p1/q1), ..., x**(pk/qk)) dx: x = t**N with N = lcm(q1..qk) gives a rational integrand` |
| | | | **Chebyshev binomial differentials integral x**m * (a + b*x**n)**p dx (m, n, p rational)** | |
| 1123 | `55fe4828` | `Row` | `Chebyshev theorem (1853)` | `integral x**m*(a + b*x**n)**p dx is elementary if and only if at least one of p, (m+1)/n, (m+1)/n + p is an integer (a, b != 0, n != 0)` |
| 1124 | `2e45d343` | `Row` | `Case p integer` | `substitution x = t**N, N = denominator of m and n (after expanding if p >= 0): rational integrand` |
| 1125 | `0f78cd8a` | `Row` | `Case (m+1)/n integer` | `substitution a + b*x**n = t**s, s = denominator of p: rational integrand` |
| 1126 | `3e9478b3` | `Row` | `Case (m+1)/n + p integer` | `substitution a*x**(-n) + b = t**s, s = denominator of p: rational integrand` |
| 1127 | `0f9e34f1` | `Row` | `Beta-function form of binomial differential` | `integral x**m*(1 - x**n)**p dx over [0,1] = (1/n)*Beta((m+1)/n, p+1) (m > -1, n > 0, p > -1)` |
| 1128 | `dcf340db` | `Row` | `x**3 * sqrt(1 + x**2) (m = 3, n = 2, p = 1/2: (m+1)/n = 2 integer)` | `(3*x**2 - 2)*(1 + x**2)**(3/2)/15 + C` |
| 1129 | `8be0c578` | `Row` | `x**5 / sqrt(1 + x**3) ((m+1)/n = 2 integer)` | `(2/9)*(1 + x**3)**(3/2) - (2/3)*sqrt(1 + x**3) + C` |
| 1130 | `f35331af` | `Row` | `1 / (x*sqrt(1 + x**3)) (m = -1, n = 3, p = -1/2: (m+1)/n = 0)` | `(1/3)*ln((sqrt(1 + x**3) - 1)/(sqrt(1 + x**3) + 1)) + C` |
| 1131 | `8d642b04` | `Row` | `1 / (x**2*(1 + x**2)**(3/2)) ((m+1)/n + p = -1/2 - 3/2 = -2 integer)` | `-(1 + 2*x**2)/(x*sqrt(1 + x**2)) + C` |
| 1132 | `8db7f9bd` | `Row` | `1 / (x**4*sqrt(1 + x**2)) ((m+1)/n + p = -3/2 - 1/2 = -2 integer)` | `(2*x**2 - 1)*sqrt(1 + x**2)/(3*x**3) + C` |
| 1133 | `081a9b3b` | `Row` | `1 / sqrt(1 + x**(1/2)) (m = 0, n = 1/2, p = -1/2: (m+1)/n = 2 integer)` | `(4/3)*(sqrt(x) - 2)*sqrt(1 + sqrt(x)) + C` |
| 1134 | `b9ded8dd` | `Row` | `x**(1/3) / (1 + x**(2/3)) (x > 0)` | `(3/2)*(x**(2/3) - ln(1 + x**(2/3))) + C` |
| 1135 | `91ea3bf8` | `Row` | `x**(-2/3) / (1 + x**(2/3))**(1/2) (x > 0)` | `3*asinh(x**(1/3)) + C` |


#### P06.C05 Trigonometric and Hyperbolic Antiderivatives (extension)  (leaves 1136..1273, 138 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Powers of sin and cos** | |
| 1136 | `680f4cc9` | `Row` | `sin(x)**3` | `-cos(x) + cos(x)**3/3 + C` |
| 1137 | `95974684` | `Row` | `cos(x)**3` | `sin(x) - sin(x)**3/3 + C` |
| 1138 | `690f4e5c` | `Row` | `sin(x)**4` | `3*x/8 - sin(2*x)/4 + sin(4*x)/32 + C` |
| 1139 | `949744f1` | `Row` | `cos(x)**4` | `3*x/8 + sin(2*x)/4 + sin(4*x)/32 + C` |
| 1140 | `6a0f4fef` | `Row` | `sin(x)**5` | `-cos(x) + 2*cos(x)**3/3 - cos(x)**5/5 + C` |
| 1141 | `9397435e` | `Row` | `cos(x)**5` | `sin(x) - 2*sin(x)**3/3 + sin(x)**5/5 + C` |
| 1142 | `6b0f5182` | `Row` | `sin(x)**6` | `5*x/16 - 15*sin(2*x)/64 + 3*sin(4*x)/64 - sin(6*x)/192 + C` |
| 1143 | `929741cb` | `Row` | `cos(x)**6` | `5*x/16 + 15*sin(2*x)/64 + 3*sin(4*x)/64 + sin(6*x)/192 + C` |
| 1144 | `6c0f5315` | `Row` | `sin(x)**7` | `-cos(x) + cos(x)**3 - 3*cos(x)**5/5 + cos(x)**7/7 + C` |
| 1145 | `8bc3b06c` | `Row` | `sin(x)**2 * cos(x)**2` | `x/8 - sin(4*x)/32 + C` |
| 1146 | `6a5e098b` | `Row` | `sin(x)**3 * cos(x)**2` | `-cos(x)**3/3 + cos(x)**5/5 + C` |
| 1147 | `8cc3b1ff` | `Row` | `sin(x)**2 * cos(x)**3` | `sin(x)**3/3 - sin(x)**5/5 + C` |
| 1148 | `695e07f8` | `Row` | `sin(x)**3 * cos(x)**3` | `sin(x)**4/4 - sin(x)**6/6 + C` |
| 1149 | `289cdfbe` | `Row` | `sin(x)**4 * cos(x)**2` | `x/16 - sin(2*x)/64 - sin(4*x)/64 + sin(6*x)/192 + C` |
| 1150 | `89c3ad46` | `Row` | `sin(x)**2 * cos(x)**4` | `x/16 + sin(2*x)/64 - sin(4*x)/64 - sin(6*x)/192 + C` |
| 1151 | `d381f524` | `Row` | `sin(x) * cos(x)` | `sin(x)**2/2 + C` |
| 1152 | `1d318660` | `Row` | `sin(x)**5 * cos(x) (general: sin(x)**n * cos(x) -> sin(x)**(n+1)/(n+1), n != -1)` | `sin(x)**6/6 + C` |
| 1153 | `77e515b3` | `Row` | `cos(x)**4 * sin(x) (general: cos(x)**n * sin(x) -> -cos(x)**(n+1)/(n+1), n != -1)` | `-cos(x)**5/5 + C` |
| | | | **Tangent, cotangent, secant, cosecant powers** | |
| 1154 | `d4c30b42` | `Row` | `tan(x) (\|x\| < pi/2)` | `-ln(cos(x)) + C` |
| 1155 | `68eff080` | `Row` | `tan(x)**3` | `tan(x)**2/2 + ln(cos(x)) + C` |
| 1156 | `6feffb85` | `Row` | `tan(x)**4` | `tan(x)**3/3 - tan(x) + x + C` |
| 1157 | `6eeff9f2` | `Row` | `tan(x)**5` | `tan(x)**4/4 - tan(x)**2/2 - ln(cos(x)) + C` |
| 1158 | `23ac261e` | `Row` | `cot(x) (0 < x < pi)` | `ln(sin(x)) + C` |
| 1159 | `17752435` | `Row` | `cot(x)**3` | `-cot(x)**2/2 - ln(sin(x)) + C` |
| 1160 | `709db918` | `Row` | `sec(x) (\|x\| < pi/2)` | `ln(sec(x) + tan(x)) + C` |
| 1161 | `682727ff` | `Row` | `sec(x)**4` | `tan(x) + tan(x)**3/3 + C` |
| 1162 | `6727266c` | `Row` | `sec(x)**5` | `sec(x)**3*tan(x)/4 + (3/8)*sec(x)*tan(x) + (3/8)*ln(sec(x) + tan(x)) + C` |
| 1163 | `84ea9097` | `Row` | `sec(x)**2 * tan(x)` | `sec(x)**2/2 + C` |
| 1164 | `5f5f46b2` | `Row` | `sec(x)**3 * tan(x)` | `sec(x)**3/3 + C` |
| 1165 | `358777c7` | `Row` | `sec(x) * tan(x)**2` | `(sec(x)*tan(x) - ln(sec(x) + tan(x)))/2 + C` |
| 1166 | `7618cfff` | `Row` | `sec(x)**2 * tan(x)**2` | `tan(x)**3/3 + C` |
| 1167 | `89c2b8b5` | `Row` | `csc(x) (0 < x < pi)` | `ln(tan(x/2)) + C` |
| 1168 | `b12dc1ee` | `Row` | `csc(x)**2 * cot(x)` | `-csc(x)**2/2 + C` |
| 1169 | `ba4d2d6d` | `Row` | `csc(x)**4` | `-cot(x) - cot(x)**3/3 + C` |
| 1170 | `d628a57d` | `Row` | `1 / (sin(x)**2 * cos(x)**2)` | `tan(x) - cot(x) + C` |
| 1171 | `cd5e43c3` | `Row` | `1 / (sin(x) * cos(x)**2)` | `sec(x) + ln(tan(x/2)) + C` |
| 1172 | `ebc7d107` | `Row` | `1 / (sin(x)**2 * cos(x))` | `-csc(x) + ln(sec(x) + tan(x)) + C` |
| 1173 | `402d0f01` | `Row` | `cos(x)**2 / sin(x)` | `ln(tan(x/2)) + cos(x) + C` |
| 1174 | `97f066e1` | `Row` | `sin(x)**2 / cos(x)` | `ln(sec(x) + tan(x)) - sin(x) + C` |
| 1175 | `cca9d3ac` | `Row` | `sin(x)**3 / cos(x)` | `-sin(x)**2/2 - ln(cos(x)) + C` |
| 1176 | `84d75368` | `Row` | `cos(x)**3 / sin(x)` | `cos(x)**2/2 + ln(sin(x)) + C` |
| | | | **Product-to-sum integrals with distinct frequencies (a != +-b)** | |
| 1177 | `d5b9d9ea` | `Row` | `sin(a*x) * sin(b*x)` | `sin((a - b)*x)/(2*(a - b)) - sin((a + b)*x)/(2*(a + b)) + C` |
| 1178 | `c6bf3864` | `Row` | `cos(a*x) * cos(b*x)` | `sin((a - b)*x)/(2*(a - b)) + sin((a + b)*x)/(2*(a + b)) + C` |
| 1179 | `07de186d` | `Row` | `sin(a*x) * cos(b*x)` | `-cos((a + b)*x)/(2*(a + b)) - cos((a - b)*x)/(2*(a - b)) + C` |
| 1180 | `2eedb633` | `Row` | `sin(a*x)**2` | `x/2 - sin(2*a*x)/(4*a) + C` |
| 1181 | `7b53521e` | `Row` | `cos(a*x)**2` | `x/2 + sin(2*a*x)/(4*a) + C` |
| 1182 | `af5ff43a` | `Row` | `sin(a*x) * cos(a*x)` | `-cos(2*a*x)/(4*a) + C` |
| 1183 | `d40805d7` | `Row` | `sin(x) * sin(2*x) * sin(3*x)` | `-cos(2*x)/8 - cos(4*x)/16 + cos(6*x)/24 + C` |
| 1184 | `89c6faf6` | `Row` | `cos(x) * cos(2*x) * cos(3*x)` | `x/4 + sin(2*x)/8 + sin(4*x)/16 + sin(6*x)/24 + C` |
| | | | **Linear fractions of sin and cos** | |
| 1185 | `33a6add4` | `Row` | `1 / (1 + cos(x))` | `tan(x/2) + C` |
| 1186 | `ed22937e` | `Row` | `1 / (1 - cos(x))` | `-cot(x/2) + C` |
| 1187 | `85abc0dd` | `Row` | `1 / (1 + sin(x))` | `tan(x/2 - pi/4) + C` |
| 1188 | `f88f5ff3` | `Row` | `1 / (1 - sin(x))` | `tan(x/2 + pi/4) + C` |
| 1189 | `f3c54940` | `Row` | `1 / (sin(x) + cos(x))` | `ln(tan(x/2 + pi/8))/sqrt(2) + C` |
| 1190 | `c47715d5` | `Row` | `1 / (a + b*cos(x)) (a > \|b\|, \|x\| < pi)` | `(2/sqrt(a**2 - b**2))*atan(sqrt((a - b)/(a + b))*tan(x/2)) + C` |
| 1191 | `2f308508` | `Row` | `1 / (a + b*cos(x)) (b > a > 0)` | `(1/sqrt(b**2 - a**2))*ln((sqrt(b + a) + sqrt(b - a)*tan(x/2))/(sqrt(b + a) - sqrt(b - a)*tan(x/2))) + C` |
| 1192 | `fde9dcd8` | `Row` | `1 / (a + b*sin(x)) (a > \|b\|, \|x\| < pi)` | `(2/sqrt(a**2 - b**2))*atan((a*tan(x/2) + b)/sqrt(a**2 - b**2)) + C` |
| 1193 | `07f0c593` | `Row` | `sin(x) / (a + b*cos(x)) (a + b*cos(x) > 0)` | `-ln(a + b*cos(x))/b + C` |
| 1194 | `6abd5b42` | `Row` | `cos(x) / (a + b*sin(x)) (a + b*sin(x) > 0)` | `ln(a + b*sin(x))/b + C` |
| 1195 | `b7c07b54` | `Row` | `1 / (a**2*sin(x)**2 + b**2*cos(x)**2) (\|x\| < pi/2)` | `atan(a*tan(x)/b)/(a*b) + C` |
| 1196 | `024e3535` | `Row` | `1 / (a**2*cos(x)**2 - b**2*sin(x)**2) (a > b*tan(x))` | `ln((a + b*tan(x))/(a - b*tan(x)))/(2*a*b) + C` |
| 1197 | `d84838d2` | `Row` | `1 / (1 + sin(x)**2) (\|x\| < pi/2)` | `atan(sqrt(2)*tan(x))/sqrt(2) + C` |
| 1198 | `8c08d3b1` | `Row` | `1 / (1 + cos(x)**2) (\|x\| < pi/2)` | `atan(tan(x)/sqrt(2))/sqrt(2) + C` |
| 1199 | `e452741b` | `Row` | `1 / (1 + 3*sin(x)**2) (\|x\| < pi/2)` | `atan(2*tan(x))/2 + C` |
| 1200 | `9e8a81f2` | `Row` | `(a*sin(x) + b*cos(x)) / (c*sin(x) + d*cos(x)) (c*sin(x) + d*cos(x) > 0)` | `((a*c + b*d)*x + (b*c - a*d)*ln(c*sin(x) + d*cos(x)))/(c**2 + d**2) + C` |
| 1201 | `6d117a4c` | `Row` | `1 / (a + b*tan(x)) (a*cos(x) + b*sin(x) > 0)` | `(a*x + b*ln(a*cos(x) + b*sin(x)))/(a**2 + b**2) + C` |
| 1202 | `0762c345` | `Row` | `sin(x) / (1 + sin(x))` | `x - tan(x/2 - pi/4) + C` |
| 1203 | `b7330cad` | `Row` | `cos(x) / (1 + cos(x))` | `x - tan(x/2) + C` |
| 1204 | `aa0b1448` | `Row` | `1 / (1 + tan(x))` | `(x + ln(cos(x) + sin(x)))/2 + C` |
| 1205 | `7d172a2a` | `Row` | `1 / sqrt(1 + sin(x)) (\|x\| < pi/2)` | `sqrt(2)*ln(tan(x/4 + pi/8)) + C` |
| 1206 | `83f310f0` | `Row` | `1 / sqrt(1 + cos(x)) (\|x\| < pi)` | `sqrt(2)*ln(tan(x/4 + pi/4)) + C` |
| 1207 | `ebcdccc2` | `Row` | `sqrt(1 - cos(x)) (0 < x < 2*pi)` | `-2*sqrt(2)*cos(x/2) + C` |
| 1208 | `9898e634` | `Row` | `sqrt(1 + cos(x)) (\|x\| < pi)` | `2*sqrt(2)*sin(x/2) + C` |
| 1209 | `538d27d6` | `Row` | `sqrt(1 + sin(x)) (\|x\| < pi/2)` | `-2*sqrt(1 - sin(x)) + C` |
| 1210 | `a5dbabc0` | `Row` | `sqrt(1 - sin(x)) (\|x\| < pi/2)` | `2*sqrt(1 + sin(x)) + C` |
| | | | **Hyperbolic powers and products** | |
| 1211 | `578566e7` | `Row` | `sinh(x)**3` | `cosh(x)**3/3 - cosh(x) + C` |
| 1212 | `c1d68e04` | `Row` | `cosh(x)**3` | `sinh(x) + sinh(x)**3/3 + C` |
| 1213 | `5485622e` | `Row` | `sinh(x)**4` | `sinh(4*x)/32 - sinh(2*x)/4 + 3*x/8 + C` |
| 1214 | `c0d68c71` | `Row` | `cosh(x)**4` | `sinh(4*x)/32 + sinh(2*x)/4 + 3*x/8 + C` |
| 1215 | `7378dcc0` | `Row` | `sinh(x)*cosh(x)` | `sinh(x)**2/2 + C` |
| 1216 | `7e689904` | `Row` | `sinh(x)**2 * cosh(x)**2` | `sinh(4*x)/32 - x/8 + C` |
| 1217 | `799e6c88` | `Row` | `tanh(x)**3` | `ln(cosh(x)) - tanh(x)**2/2 + C` |
| 1218 | `17981b73` | `Row` | `coth(x) (x > 0)` | `ln(sinh(x)) + C` |
| 1219 | `72c4ca9d` | `Row` | `coth(x)**2 (x > 0)` | `x - coth(x) + C` |
| 1220 | `6365d58a` | `Row` | `1 / cosh(x) (equals 2*atan(tanh(x/2)) = gd(x), the Gudermannian)` | `atan(sinh(x)) + C` |
| 1221 | `d7f34a03` | `Row` | `1 / cosh(x)**2` | `tanh(x) + C` |
| 1222 | `d6f34870` | `Row` | `1 / cosh(x)**3` | `(sinh(x)/cosh(x)**2 + atan(sinh(x)))/2 + C` |
| 1223 | `bb28b3ab` | `Row` | `1 / sinh(x) (x > 0)` | `ln(tanh(x/2)) + C` |
| 1224 | `662ff965` | `Row` | `1 / sinh(x)**2 (x > 0)` | `-coth(x) + C` |
| 1225 | `fb672361` | `Row` | `sinh(x) / cosh(x)**2` | `-1/cosh(x) + C` |
| 1226 | `282d469e` | `Row` | `cosh(x) / sinh(x)**2 (x > 0)` | `-1/sinh(x) + C` |
| 1227 | `096e9b92` | `Row` | `1 / (sinh(x)*cosh(x)) (x > 0)` | `ln(tanh(x)) + C` |
| 1228 | `4d7c6728` | `Row` | `1 / (1 + cosh(x))` | `tanh(x/2) + C` |
| 1229 | `64e5d63b` | `Row` | `1 / (cosh(x) - 1) (x > 0)` | `-coth(x/2) + C` |
| 1230 | `895b9cad` | `Row` | `1 / (1 + sinh(x)) (x > 0.3)` | `ln((exp(x) + 1 - sqrt(2))/(exp(x) + 1 + sqrt(2)))/sqrt(2) + C` |
| 1231 | `8cea662b` | `Row` | `sinh(x)**2 / cosh(x)` | `sinh(x) - atan(sinh(x)) + C` |
| 1232 | `72d1455d` | `Row` | `1 / (a + b*cosh(x)) (a > b >= 0)` | `(2/sqrt(a**2 - b**2))*atanh(sqrt((a - b)/(a + b))*tanh(x/2)) + C` |
| 1233 | `695e6b47` | `Row` | `1 / (a + b*cosh(x)) (b > a > -b)` | `(2/sqrt(b**2 - a**2))*atan(sqrt((b - a)/(b + a))*tanh(x/2)) + C` |
| 1234 | `4dbb3675` | `Row` | `1 / (a + b*sinh(x)) (a != 0)` | `(1/sqrt(a**2 + b**2))*ln(\|(a*tanh(x/2) - b + sqrt(a**2 + b**2))/(a*tanh(x/2) - b - sqrt(a**2 + b**2))\|) + C` |
| 1235 | `0fc81aae` | `Row` | `1 / (cosh(x) + sinh(x))` | `-exp(-x) + C` |
| 1236 | `dadeead2` | `Row` | `cosh(x) / (a + b*sinh(x)) (a + b*sinh(x) > 0)` | `ln(a + b*sinh(x))/b + C` |
| 1237 | `681177f3` | `Row` | `sinh(x) / (a + b*cosh(x)) (a + b*cosh(x) > 0)` | `ln(a + b*cosh(x))/b + C` |
| 1238 | `4fd428ba` | `Row` | `sinh(a*x) * sinh(b*x) (a != +-b)` | `sinh((a + b)*x)/(2*(a + b)) - sinh((a - b)*x)/(2*(a - b)) + C` |
| 1239 | `6e3477aa` | `Row` | `cosh(a*x) * cosh(b*x) (a != +-b)` | `sinh((a + b)*x)/(2*(a + b)) + sinh((a - b)*x)/(2*(a - b)) + C` |
| 1240 | `eab5c8bb` | `Row` | `sinh(a*x) * cosh(b*x) (a != +-b)` | `cosh((a + b)*x)/(2*(a + b)) + cosh((a - b)*x)/(2*(a - b)) + C` |
| 1241 | `21e7e239` | `Row` | `sinh(x) * sin(x)` | `(cosh(x)*sin(x) - sinh(x)*cos(x))/2 + C` |
| 1242 | `c926d32d` | `Row` | `cosh(x) * cos(x)` | `(sinh(x)*cos(x) + cosh(x)*sin(x))/2 + C` |
| 1243 | `53446ab6` | `Row` | `sinh(x) * cos(x)` | `(cosh(x)*cos(x) + sinh(x)*sin(x))/2 + C` |
| 1244 | `53999dae` | `Row` | `cosh(x) * sin(x)` | `(sinh(x)*sin(x) - cosh(x)*cos(x))/2 + C` |
| | | | **Hyperbolic and trigonometric functions times x**n** | |
| 1245 | `beb8fb30` | `Row` | `x * sinh(x)` | `x*cosh(x) - sinh(x) + C` |
| 1246 | `ccfa1bf1` | `Row` | `x * cosh(x)` | `x*sinh(x) - cosh(x) + C` |
| 1247 | `98fab588` | `Row` | `x**2 * sinh(x)` | `x**2*cosh(x) - 2*x*sinh(x) + 2*cosh(x) + C` |
| 1248 | `24fecaf9` | `Row` | `x**2 * cosh(x)` | `x**2*sinh(x) - 2*x*cosh(x) + 2*sinh(x) + C` |
| 1249 | `acc9d373` | `Row` | `x**3 * sinh(x)` | `x**3*cosh(x) - 3*x**2*sinh(x) + 6*x*cosh(x) - 6*sinh(x) + C` |
| 1250 | `f708bfef` | `Row` | `x * sinh(a*x)` | `x*cosh(a*x)/a - sinh(a*x)/a**2 + C` |
| 1251 | `87da95f5` | `Row` | `x * tanh(x)**2` | `x**2/2 - x*tanh(x) + ln(cosh(x)) + C` |
| 1252 | `11e2f722` | `Row` | `x / cosh(x)**2` | `x*tanh(x) - ln(cosh(x)) + C` |
| 1253 | `eb6bdf96` | `Row` | `x / sinh(x)**2 (x > 0)` | `-x*coth(x) + ln(sinh(x)) + C` |
| 1254 | `f3bff5de` | `Row` | `x**2 * sin(x)` | `2*x*sin(x) + (2 - x**2)*cos(x) + C` |
| 1255 | `3ad1b59d` | `Row` | `x**2 * cos(x)` | `2*x*cos(x) + (x**2 - 2)*sin(x) + C` |
| 1256 | `6ee48e7b` | `Row` | `x**3 * sin(x)` | `-x**3*cos(x) + 3*x**2*sin(x) + 6*x*cos(x) - 6*sin(x) + C` |
| 1257 | `dccd9d9c` | `Row` | `x**3 * cos(x)` | `x**3*sin(x) + 3*x**2*cos(x) - 6*x*sin(x) - 6*cos(x) + C` |
| 1258 | `c801ba80` | `Row` | `x**4 * sin(x)` | `-x**4*cos(x) + 4*x**3*sin(x) + 12*x**2*cos(x) - 24*x*sin(x) - 24*cos(x) + C` |
| 1259 | `ceebf571` | `Row` | `x * sin(a*x)` | `sin(a*x)/a**2 - x*cos(a*x)/a + C` |
| 1260 | `7968026e` | `Row` | `x * cos(a*x)` | `cos(a*x)/a**2 + x*sin(a*x)/a + C` |
| 1261 | `fa99f2d9` | `Row` | `x**2 * sin(a*x)` | `(2*x/a**2)*sin(a*x) + (2/a**3 - x**2/a)*cos(a*x) + C` |
| 1262 | `fdeb3766` | `Row` | `x**2 * cos(a*x)` | `(2*x/a**2)*cos(a*x) + (x**2/a - 2/a**3)*sin(a*x) + C` |
| 1263 | `291fe108` | `Row` | `x * sin(x)**2` | `x**2/4 - x*sin(2*x)/4 - cos(2*x)/8 + C` |
| 1264 | `a58522d5` | `Row` | `x * cos(x)**2` | `x**2/4 + x*sin(2*x)/4 + cos(2*x)/8 + C` |
| 1265 | `1ccc5f72` | `Row` | `x * sin(x) * cos(x)` | `sin(2*x)/8 - x*cos(2*x)/4 + C` |
| 1266 | `7bf74123` | `Row` | `x / sin(x)**2 (0 < x < pi)` | `-x*cot(x) + ln(sin(x)) + C` |
| 1267 | `a3e9da3d` | `Row` | `x / cos(x)**2 (\|x\| < pi/2)` | `x*tan(x) + ln(cos(x)) + C` |
| 1268 | `d7fd720c` | `Row` | `x * sec(x) * tan(x) (\|x\| < pi/2)` | `x*sec(x) - ln(sec(x) + tan(x)) + C` |
| 1269 | `aee4fb1b` | `Row` | `x / (1 + cos(x)) (\|x\| < pi)` | `x*tan(x/2) + 2*ln(cos(x/2)) + C` |
| 1270 | `cc7b5709` | `Row` | `x / (1 - cos(x)) (0 < x < 2*pi)` | `-x*cot(x/2) + 2*ln(sin(x/2)) + C` |
| 1271 | `f47b0191` | `Row` | `x * cos(x) / sin(x)**2 (0 < x < pi)` | `-x/sin(x) + ln(tan(x/2)) + C` |
| 1272 | `5e1b03c0` | `Row` | `x * sin(x) / cos(x)**2 (\|x\| < pi/2)` | `x/cos(x) - ln(sec(x) + tan(x)) + C` |
| 1273 | `7175d524` | `Row` | `sin(x) / x**2 (x > 0)` | `-sin(x)/x + Ci(x) + C` |


#### P06.C06 Exponential-Trigonometric, Inverse-Function and Logarithmic Antiderivatives (extension)  (leaves 1274..1388, 115 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Exponential times trigonometric/hyperbolic** | |
| 1274 | `f1f5a9fb` | `Row` | `e**(a*x) * sin(x)**2` | `e**(a*x)/(2*a) - e**(a*x)*(a*cos(2*x) + 2*sin(2*x))/(2*(a**2 + 4)) + C` |
| 1275 | `fdbc14be` | `Row` | `e**(a*x) * cos(x)**2` | `e**(a*x)/(2*a) + e**(a*x)*(a*cos(2*x) + 2*sin(2*x))/(2*(a**2 + 4)) + C` |
| 1276 | `df473929` | `Row` | `e**(a*x) * sin(x) * cos(x)` | `e**(a*x)*(a*sin(2*x) - 2*cos(2*x))/(2*(a**2 + 4)) + C` |
| 1277 | `f0f5a868` | `Row` | `e**(a*x) * sin(x)**3` | `e**(a*x)*(3*(a*sin(x) - cos(x))/(a**2 + 1) - (a*sin(3*x) - 3*cos(3*x))/(a**2 + 9))/4 + C` |
| 1278 | `269e179d` | `Row` | `e**x * (cos(x) - sin(x))` | `e**x*cos(x) + C` |
| 1279 | `d30d7989` | `Row` | `e**x * (sin(x) + cos(x))` | `e**x*sin(x) + C` |
| 1280 | `d3d7d127` | `Row` | `e**(-x) * sin(x)` | `-e**(-x)*(sin(x) + cos(x))/2 + C` |
| 1281 | `f881a7c8` | `Row` | `e**(-x) * cos(x)` | `e**(-x)*(sin(x) - cos(x))/2 + C` |
| 1282 | `ad72c35d` | `Row` | `x * e**(a*x) * sin(b*x)` | `e**(a*x)*(x*(a*sin(b*x) - b*cos(b*x))/(a**2 + b**2) - ((a**2 - b**2)*sin(b*x) - 2*a*b*cos(b*x))/(a**2 + b**2)**2) + C` |
| 1283 | `62a14b88` | `Row` | `e**x * tan(x) + e**x * sec(x)**2` | `e**x*tan(x) + C` |
| 1284 | `8500bda7` | `Row` | `e**(a*x) * sinh(b*x) (a != +-b)` | `e**(a*x)*(a*sinh(b*x) - b*cosh(b*x))/(a**2 - b**2) + C` |
| 1285 | `1124f44a` | `Row` | `e**(a*x) * cosh(b*x) (a != +-b)` | `e**(a*x)*(a*cosh(b*x) - b*sinh(b*x))/(a**2 - b**2) + C` |
| 1286 | `72f1faad` | `Row` | `e**x / (1 + e**x)` | `ln(1 + e**x) + C` |
| 1287 | `7157e4cb` | `Row` | `1 / (1 - e**x)` | `x - ln(\|1 - e**x\|) + C` |
| 1288 | `ef66d769` | `Row` | `1 / (e**x + e**(-x))` | `atan(e**x) + C` |
| 1289 | `e7e57ac3` | `Row` | `1 / (e**x - e**(-x))` | `ln(\|(e**x - 1)/(e**x + 1)\|)/2 + C` |
| 1290 | `b4c518e4` | `Row` | `e**x / (e**(2*x) + a**2)` | `atan(e**x/a)/a + C` |
| 1291 | `71a97dbe` | `Row` | `1 / (a + b*e**(c*x)) (a != 0, a + b*e**(c*x) > 0)` | `(x - ln(a + b*e**(c*x))/c)/a + C` |
| 1292 | `bf01549a` | `Row` | `1 / (e**(2*x) - 1)` | `ln(\|1 - e**(-2*x)\|)/2 + C` |
| 1293 | `aa8604d9` | `Row` | `1 / sqrt(e**x - 1)` | `2*atan(sqrt(e**x - 1)) + C` |
| 1294 | `4e7097a3` | `Row` | `1 / sqrt(1 + e**x)` | `ln((sqrt(1 + e**x) - 1)/(sqrt(1 + e**x) + 1)) + C` |
| 1295 | `c3bb2a6f` | `Row` | `sqrt(1 + e**x)` | `2*sqrt(1 + e**x) + ln((sqrt(1 + e**x) - 1)/(sqrt(1 + e**x) + 1)) + C` |
| 1296 | `0d0a24fc` | `Row` | `e**x * sqrt(1 + e**x)` | `(2/3)*(1 + e**x)**(3/2) + C` |
| 1297 | `f227e37a` | `Row` | `e**x * (x - 1) / x**2` | `e**x / x + C` |
| 1298 | `a295cee8` | `Row` | `e**x * (1 + x*ln(x)) / x (x > 0)` | `e**x*ln(x) + C` |
| 1299 | `adc7c6a2` | `Row` | `e**x * (x**2 + 1)/(x + 1)**2 (x != -1)` | `e**x*(x - 1)/(x + 1) + C` |
| | | | **Exponential times powers of x** | |
| 1300 | `aac7081b` | `Row` | `x**3 * e**(a*x)` | `e**(a*x)*(a**3*x**3 - 3*a**2*x**2 + 6*a*x - 6)/a**4 + C` |
| 1301 | `5f3e03e8` | `Row` | `x**4 * e**(a*x)` | `e**(a*x)*(a**4*x**4 - 4*a**3*x**3 + 12*a**2*x**2 - 24*a*x + 24)/a**5 + C` |
| 1302 | `3b4749c7` | `Row` | `x**5 * e**(-x)` | `-e**(-x)*(x**5 + 5*x**4 + 20*x**3 + 60*x**2 + 120*x + 120) + C` |
| 1303 | `872112ef` | `Row` | `x * e**(-a*x**2)` | `-e**(-a*x**2)/(2*a) + C` |
| 1304 | `12bcc24f` | `Row` | `x**3 * e**(-x**2)` | `-e**(-x**2)*(x**2 + 1)/2 + C` |
| 1305 | `3e6f45bd` | `Row` | `x**5 * e**(-x**2)` | `-e**(-x**2)*(x**4 + 2*x**2 + 2)/2 + C` |
| 1306 | `e44af0fe` | `Row` | `x**2 * e**(-x**2)` | `-x*e**(-x**2)/2 + sqrt(pi)*erf(x)/4 + C` |
| 1307 | `5f1e90ff` | `Row` | `x**2 * e**(x**2)` | `x*e**(x**2)/2 - sqrt(pi)*erfi(x)/4 + C` |
| 1308 | `d26bfaae` | `Row` | `e**(-x**2/2) (Gaussian CDF kernel: Phi(x) = 1/2 + erf(x/sqrt(2))/2)` | `sqrt(pi/2)*erf(x/sqrt(2)) + C` |
| 1309 | `1bf2f1dd` | `Row` | `e**(x) / x (x > 0)` | `Ei(x) + C` |
| 1310 | `dc9ad29a` | `Row` | `e**(-x) / x (x > 0 (Ei(-x) = -E1(x)))` | `Ei(-x) + C` |
| 1311 | `b8e0ebe3` | `Row` | `e**(a*x) / x (x > 0, a > 0)` | `Ei(a*x) + C` |
| 1312 | `653f7b0c` | `Row` | `e**x / x**2 (x > 0)` | `-e**x/x + Ei(x) + C` |
| 1313 | `15291bc5` | `Row` | `e**x / x**3 (x > 0)` | `-e**x/(2*x**2) - e**x/(2*x) + Ei(x)/2 + C` |
| 1314 | `71eac06c` | `Row` | `e**(x) / (x + a) (x + a > 0)` | `e**(-a)*Ei(x + a) + C` |
| 1315 | `9845bf86` | `Row` | `1 / ln(x) (x > 1)` | `li(x) + C` |
| 1316 | `efe20e0b` | `Row` | `x / ln(x) (x > 1)` | `li(x**2) + C` |
| 1317 | `c118a9d2` | `Row` | `x**(a - 1) / ln(x) (x > 1, a > 0)` | `li(x**a) + C` |
| 1318 | `c2baf813` | `Row` | `1 / (x*ln(x)) (x > 1)` | `ln(ln(x)) + C` |
| 1319 | `06c35591` | `Row` | `1 / (x*ln(x)**2) (x > 1)` | `-1/ln(x) + C` |
| 1320 | `3dfba7de` | `Row` | `1 / (x*ln(x)**3) (x > 1; general n != 1: 1/(x*ln(x)**n) -> -1/((n - 1)*ln(x)**(n - 1)))` | `-1/(2*ln(x)**2) + C` |
| | | | **Inverse trigonometric functions (x in (-1, 1) where needed)** | |
| 1321 | `18485ecd` | `Row` | `asin(x/a) (\|x\| < a)` | `x*asin(x/a) + sqrt(a**2 - x**2) + C` |
| 1322 | `8ed2556c` | `Row` | `acos(x/a) (\|x\| < a)` | `x*acos(x/a) - sqrt(a**2 - x**2) + C` |
| 1323 | `7a97d99c` | `Row` | `x * acos(x)` | `(x**2/2 - 1/4)*acos(x) - x*sqrt(1 - x**2)/4 + C` |
| 1324 | `a637e663` | `Row` | `x**2 * asin(x)` | `x**3*asin(x)/3 + (x**2 + 2)*sqrt(1 - x**2)/9 + C` |
| 1325 | `61e3fc14` | `Row` | `x**2 * acos(x)` | `x**3*acos(x)/3 - (x**2 + 2)*sqrt(1 - x**2)/9 + C` |
| 1326 | `b0ca1664` | `Row` | `x**2 * atan(x)` | `x**3*atan(x)/3 - x**2/6 + ln(1 + x**2)/6 + C` |
| 1327 | `173c2267` | `Row` | `x**3 * atan(x)` | `(x**4 - 1)*atan(x)/4 - x**3/12 + x/4 + C` |
| 1328 | `922d63bd` | `Row` | `asin(x)**2` | `x*asin(x)**2 + 2*sqrt(1 - x**2)*asin(x) - 2*x + C` |
| 1329 | `bfed3a34` | `Row` | `acos(x)**2` | `x*acos(x)**2 - 2*sqrt(1 - x**2)*acos(x) - 2*x + C` |
| 1330 | `e8e9b9f4` | `Row` | `asin(x) / x**2` | `-asin(x)/x - ln((1 + sqrt(1 - x**2))/x) + C` |
| 1331 | `c5da73d5` | `Row` | `atan(x) / x**2` | `-atan(x)/x + ln(x) - ln(1 + x**2)/2 + C` |
| 1332 | `12754082` | `Row` | `atan(x) / (1 + x**2)` | `atan(x)**2/2 + C` |
| 1333 | `93c95e07` | `Row` | `asin(x) / sqrt(1 - x**2)` | `asin(x)**2/2 + C` |
| 1334 | `35c59d16` | `Row` | `acos(x) / sqrt(1 - x**2)` | `-acos(x)**2/2 + C` |
| 1335 | `7d557d61` | `Row` | `x * asin(x) / sqrt(1 - x**2)` | `x - sqrt(1 - x**2)*asin(x) + C` |
| 1336 | `4e1cdf30` | `Row` | `asin(x) / (1 - x**2)**(3/2)` | `x*asin(x)/sqrt(1 - x**2) + ln(1 - x**2)/2 + C` |
| 1337 | `05577169` | `Row` | `atan(x) / (1 + x**2)**(3/2)` | `(x*atan(x) + 1)/sqrt(1 + x**2) + C` |
| 1338 | `e62dd890` | `Row` | `asin(sqrt(x)) (0 < x < 1)` | `(x - 1/2)*asin(sqrt(x)) + sqrt(x*(1 - x))/2 + C` |
| 1339 | `5f2472da` | `Row` | `atan(sqrt(x)) (x > 0)` | `(x + 1)*atan(sqrt(x)) - sqrt(x) + C` |
| 1340 | `c4da7242` | `Row` | `atan(x) / x**3` | `-atan(x)/(2*x**2) - 1/(2*x) - atan(x)/2 + C` |
| 1341 | `6980b13e` | `Row` | `x * atan(x) / (1 + x**2)**2` | `-atan(x)/(2*(1 + x**2)) + x/(4*(1 + x**2)) + atan(x)/4 + C` |
| 1342 | `39dd7ebb` | `Row` | `atan(1/x) (x > 0)` | `x*atan(1/x) + ln(1 + x**2)/2 + C` |
| 1343 | `e99ab51b` | `Row` | `asin(1/x) (x > 1)` | `x*asin(1/x) + ln(x + sqrt(x**2 - 1)) + C` |
| 1344 | `d3b5e713` | `Row` | `acot(x) (acot(x) = pi/2 - atan(x))` | `x*acot(x) + ln(1 + x**2)/2 + C` |
| 1345 | `e9c492c5` | `Row` | `acos(1/x) (x > 1 (asec x = acos(1/x)))` | `x*acos(1/x) - ln(x + sqrt(x**2 - 1)) + C` |
| 1346 | `9e42f20c` | `Row` | `asin(1/x) / x**2 (x > 1)` | `-asin(1/x)/x - sqrt(1 - 1/x**2) + C` |
| | | | **Inverse hyperbolic functions** | |
| 1347 | `95aeb654` | `Row` | `acosh(x) (x > 1)` | `x*acosh(x) - sqrt(x**2 - 1) + C` |
| 1348 | `cb4032ce` | `Row` | `atanh(x) (\|x\| < 1)` | `x*atanh(x) + ln(1 - x**2)/2 + C` |
| 1349 | `c8118a17` | `Row` | `acoth(x) (\|x\| > 1)` | `x*acoth(x) + ln(x**2 - 1)/2 + C` |
| 1350 | `b91b3368` | `Row` | `asech(x) (0 < x < 1)` | `x*asech(x) + asin(x) + C` |
| 1351 | `e046cb5d` | `Row` | `acsch(x) (x > 0)` | `x*acsch(x) + asinh(x) + C` |
| 1352 | `12264773` | `Row` | `x * asinh(x)` | `((2*x**2 + 1)*asinh(x) - x*sqrt(1 + x**2))/4 + C` |
| 1353 | `ad3c9b62` | `Row` | `x * acosh(x) (x > 1)` | `((2*x**2 - 1)*acosh(x) - x*sqrt(x**2 - 1))/4 + C` |
| 1354 | `d4f8abb8` | `Row` | `x * atanh(x) (\|x\| < 1)` | `(x**2 - 1)*atanh(x)/2 + x/2 + C` |
| 1355 | `3091dafb` | `Row` | `x**2 * asinh(x)` | `x**3*asinh(x)/3 - (x**2 - 2)*sqrt(1 + x**2)/9 + C` |
| 1356 | `7bf32969` | `Row` | `asinh(x) / sqrt(1 + x**2)` | `asinh(x)**2/2 + C` |
| 1357 | `396dbf10` | `Row` | `acosh(x) / sqrt(x**2 - 1) (x > 1)` | `acosh(x)**2/2 + C` |
| 1358 | `1f0b7ccc` | `Row` | `atanh(x) / (1 - x**2) (\|x\| < 1)` | `atanh(x)**2/2 + C` |
| 1359 | `9bc50690` | `Row` | `asinh(x) / x**2` | `-asinh(x)/x - ln((1 + sqrt(1 + x**2))/x) + C` |
| 1360 | `15e478e1` | `Row` | `asinh(x)**2` | `x*asinh(x)**2 - 2*sqrt(1 + x**2)*asinh(x) + 2*x + C` |
| 1361 | `9fac4623` | `Row` | `atanh(x) / x**2 (0 < x < 1)` | `-atanh(x)/x + ln(x) - ln(1 - x**2)/2 + C` |
| | | | **Logarithms and powers of logarithms** | |
| 1362 | `2e77a127` | `Row` | `ln(x)**3` | `x*(ln(x)**3 - 3*ln(x)**2 + 6*ln(x) - 6) + C` |
| 1363 | `2b779c6e` | `Row` | `ln(x)**4` | `x*(ln(x)**4 - 4*ln(x)**3 + 12*ln(x)**2 - 24*ln(x) + 24) + C` |
| 1364 | `aa351a45` | `Row` | `ln(a*x)` | `x*ln(a*x) - x + C` |
| 1365 | `3a769c87` | `Row` | `ln(a*x + b) (a*x + b > 0)` | `(a*x + b)*ln(a*x + b)/a - x + C` |
| 1366 | `19b3fff6` | `Row` | `ln(x) / x (x > 0)` | `ln(x)**2/2 + C` |
| 1367 | `ddb269d4` | `Row` | `ln(x)**2 / x (x > 0)` | `ln(x)**3/3 + C` |
| 1368 | `6f17d876` | `Row` | `ln(x) / x**2 (x > 0)` | `-(ln(x) + 1)/x + C` |
| 1369 | `efa8de7d` | `Row` | `ln(x) / sqrt(x) (x > 0)` | `2*sqrt(x)*ln(x) - 4*sqrt(x) + C` |
| 1370 | `4184929c` | `Row` | `x**2 * ln(x)` | `x**3*ln(x)/3 - x**3/9 + C` |
| 1371 | `bf1f5a8f` | `Row` | `x**3 * ln(x)` | `x**4*ln(x)/4 - x**4/16 + C` |
| 1372 | `da517f58` | `Row` | `x**5 * ln(x) (x > 0; general n != -1: x**n * ln(x) -> x**(n+1) * (ln(x)/(n+1) - 1/(n+1)**2))` | `x**6*ln(x)/6 - x**6/36 + C` |
| 1373 | `a5289b86` | `Row` | `x * ln(x)**2` | `x**2*ln(x)**2/2 - x**2*ln(x)/2 + x**2/4 + C` |
| 1374 | `3e4e207e` | `Row` | `x**2 * ln(x)**2` | `x**3*ln(x)**2/3 - 2*x**3*ln(x)/9 + 2*x**3/27 + C` |
| 1375 | `6b20bf40` | `Row` | `x**(-1/2) * ln(x)**2` | `2*sqrt(x)*(ln(x)**2 - 4*ln(x) + 8) + C` |
| 1376 | `fb33ebe9` | `Row` | `ln(x) / (1 + x)**2 (x > 0)` | `x*ln(x)/(1 + x) - ln(1 + x) + C` |
| 1377 | `131895bd` | `Row` | `ln(1 + x) (x > -1)` | `(1 + x)*ln(1 + x) - x + C` |
| 1378 | `f35a5cba` | `Row` | `ln(1 - x) (x < 1)` | `-(1 - x)*ln(1 - x) - x + C` |
| 1379 | `4a64dd92` | `Row` | `ln(1 + x**2)` | `x*ln(1 + x**2) - 2*x + 2*atan(x) + C` |
| 1380 | `e5c35ad4` | `Row` | `ln(a**2 + x**2)` | `x*ln(a**2 + x**2) - 2*x + 2*a*atan(x/a) + C` |
| 1381 | `d1baf144` | `Row` | `ln(a**2 - x**2) (\|x\| < a)` | `x*ln(a**2 - x**2) - 2*x + a*ln((a + x)/(a - x)) + C` |
| 1382 | `3638ef9c` | `Row` | `ln(x**2 - a**2) (x > a)` | `x*ln(x**2 - a**2) - 2*x + a*ln((x + a)/(x - a)) + C` |
| 1383 | `f92b927e` | `Row` | `ln(x + sqrt(1 + x**2))` | `x*asinh(x) - sqrt(1 + x**2) + C` |
| 1384 | `5837ed9c` | `Row` | `ln(x + sqrt(x**2 - 1)) (x > 1)` | `x*acosh(x) - sqrt(x**2 - 1) + C` |
| 1385 | `4612bf19` | `Row` | `ln(sqrt(1 + x))` | `((1 + x)*ln(1 + x) - x)/2 + C` |
| 1386 | `cc1098aa` | `Row` | `ln(1 + sqrt(x)) (x > 0)` | `(x - 1)*ln(1 + sqrt(x)) - x/2 + sqrt(x) + C` |
| 1387 | `58f9d340` | `Row` | `x * ln(1 + x**2)` | `(x**2 + 1)*ln(1 + x**2)/2 - x**2/2 + C` |
| 1388 | `e08a1f1f` | `Row` | `x * ln((1 + x)/(1 - x)) (\|x\| < 1)` | `((x**2 - 1)/2)*ln((1 + x)/(1 - x)) + x + C` |


#### P06.C07 Reduction Formulas (extension)  (leaves 1389..1437, 49 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Trigonometric and hyperbolic reduction formulas** | |
| 1389 | `93e88a38` | `Row` | `integral sin(x)**n dx (n >= 2)` | `-sin(x)**(n-1)*cos(x)/n + ((n-1)/n) * integral sin(x)**(n-2) dx` |
| 1390 | `c874b49d` | `Row` | `integral cos(x)**n dx (n >= 2)` | `cos(x)**(n-1)*sin(x)/n + ((n-1)/n) * integral cos(x)**(n-2) dx` |
| 1391 | `41638991` | `Row` | `integral tan(x)**n dx (n >= 2)` | `tan(x)**(n-1)/(n-1) - integral tan(x)**(n-2) dx` |
| 1392 | `96b8664c` | `Row` | `integral cot(x)**n dx (n >= 2)` | `-cot(x)**(n-1)/(n-1) - integral cot(x)**(n-2) dx` |
| 1393 | `1a57fb83` | `Row` | `integral sec(x)**n dx (n >= 2)` | `sec(x)**(n-2)*tan(x)/(n-1) + ((n-2)/(n-1)) * integral sec(x)**(n-2) dx` |
| 1394 | `5224b119` | `Row` | `integral csc(x)**n dx (n >= 2)` | `-csc(x)**(n-2)*cot(x)/(n-1) + ((n-2)/(n-1)) * integral csc(x)**(n-2) dx` |
| 1395 | `7ed1bcbd` | `Row` | `integral sin(x)**m * cos(x)**n dx (m + n != 0), raising sin` | `-sin(x)**(m-1)*cos(x)**(n+1)/(m+n) + ((m-1)/(m+n)) * integral sin(x)**(m-2)*cos(x)**n dx` |
| 1396 | `30f16bbc` | `Row` | `integral sin(x)**m * cos(x)**n dx (m + n != 0), lowering cos` | `sin(x)**(m+1)*cos(x)**(n-1)/(m+n) + ((n-1)/(m+n)) * integral sin(x)**m*cos(x)**(n-2) dx` |
| 1397 | `74b5210a` | `Row` | `integral sin(x)**m / cos(x)**n dx (n != 1)` | `sin(x)**(m+1)/((n-1)*cos(x)**(n-1)) - ((m-n+2)/(n-1)) * integral sin(x)**m/cos(x)**(n-2) dx` |
| 1398 | `6f7cd5ad` | `Row` | `integral dx / sin(x)**n (n >= 2)` | `-cos(x)/((n-1)*sin(x)**(n-1)) + ((n-2)/(n-1)) * integral dx/sin(x)**(n-2)` |
| 1399 | `c8a56bb4` | `Row` | `integral dx / cos(x)**n (n >= 2)` | `sin(x)/((n-1)*cos(x)**(n-1)) + ((n-2)/(n-1)) * integral dx/cos(x)**(n-2)` |
| 1400 | `0c7e33d2` | `Row` | `integral sinh(x)**n dx (n >= 2)` | `sinh(x)**(n-1)*cosh(x)/n - ((n-1)/n) * integral sinh(x)**(n-2) dx` |
| 1401 | `54bde29d` | `Row` | `integral cosh(x)**n dx (n >= 2)` | `cosh(x)**(n-1)*sinh(x)/n + ((n-1)/n) * integral cosh(x)**(n-2) dx` |
| 1402 | `2b19bac9` | `Row` | `integral tanh(x)**n dx (n >= 2)` | `-tanh(x)**(n-1)/(n-1) + integral tanh(x)**(n-2) dx` |
| 1403 | `60e1f697` | `Row` | `integral sech(x)**n dx (n >= 2)` | `sech(x)**(n-2)*tanh(x)/(n-1) + ((n-2)/(n-1)) * integral sech(x)**(n-2) dx` |
| | | | **Exponential, polynomial and logarithmic reduction formulas** | |
| 1404 | `eea9e2d2` | `Row` | `integral x**n * e**(a*x) dx` | `x**n*e**(a*x)/a - (n/a) * integral x**(n-1)*e**(a*x) dx (a != 0)` |
| 1405 | `118fc39f` | `Row` | `closed form of integral x**n * e**(a*x) dx` | `e**(a*x) * sum_(k=0..n) (-1)**(n-k) * n!/k! * x**k / a**(n-k+1) (a != 0, n integer >= 0)` |
| 1406 | `c4ab4aa9` | `Row` | `integral x**n * sin(a*x) dx` | `-x**n*cos(a*x)/a + (n/a) * integral x**(n-1)*cos(a*x) dx` |
| 1407 | `f417a896` | `Row` | `integral x**n * cos(a*x) dx` | `x**n*sin(a*x)/a - (n/a) * integral x**(n-1)*sin(a*x) dx` |
| 1408 | `58723147` | `Row` | `integral x**n * sinh(a*x) dx` | `x**n*cosh(a*x)/a - (n/a) * integral x**(n-1)*cosh(a*x) dx` |
| 1409 | `483b4102` | `Row` | `integral x**n * cosh(a*x) dx` | `x**n*sinh(a*x)/a - (n/a) * integral x**(n-1)*sinh(a*x) dx` |
| 1410 | `08305859` | `Row` | `integral e**(a*x) * sin(x)**n dx (n >= 2)` | `e**(a*x)*sin(x)**(n-1)*(a*sin(x) - n*cos(x))/(a**2 + n**2) + (n*(n-1)/(a**2 + n**2)) * integral e**(a*x)*sin(x)**(n-2) dx` |
| 1411 | `a0a73260` | `Row` | `integral e**(a*x) * cos(x)**n dx (n >= 2)` | `e**(a*x)*cos(x)**(n-1)*(a*cos(x) + n*sin(x))/(a**2 + n**2) + (n*(n-1)/(a**2 + n**2)) * integral e**(a*x)*cos(x)**(n-2) dx` |
| 1412 | `fde9c934` | `Row` | `integral ln(x)**n dx` | `x*ln(x)**n - n * integral ln(x)**(n-1) dx` |
| 1413 | `2e722465` | `Row` | `integral x**m * ln(x)**n dx (m != -1)` | `x**(m+1)*ln(x)**n/(m+1) - (n/(m+1)) * integral x**m*ln(x)**(n-1) dx` |
| 1414 | `27150430` | `Row` | `integral ln(x)**n / x dx (n != -1)` | `ln(x)**(n+1)/(n+1)` |
| 1415 | `d6e88f40` | `Row` | `integral x**n * e**(-x**2) dx (n >= 2)` | `-x**(n-1)*e**(-x**2)/2 + ((n-1)/2) * integral x**(n-2)*e**(-x**2) dx` |
| 1416 | `2d16f531` | `Row` | `integral (asin x)**n dx (n >= 2)` | `x*(asin x)**n + n*sqrt(1 - x**2)*(asin x)**(n-1) - n*(n-1) * integral (asin x)**(n-2) dx` |
| 1417 | `eeb6af82` | `Row` | `integral (acos x)**n dx (n >= 2)` | `x*(acos x)**n - n*sqrt(1 - x**2)*(acos x)**(n-1) - n*(n-1) * integral (acos x)**(n-2) dx` |
| 1418 | `d517f868` | `Row` | `integral x**n * asin(x) dx (n != -1)` | `x**(n+1)*asin(x)/(n+1) - (1/(n+1)) * integral x**(n+1)/sqrt(1 - x**2) dx` |
| 1419 | `a8943e01` | `Row` | `integral x**n * atan(x) dx (n != -1)` | `x**(n+1)*atan(x)/(n+1) - (1/(n+1)) * integral x**(n+1)/(1 + x**2) dx` |
| | | | **Algebraic reduction formulas** | |
| 1420 | `4906b0b8` | `Row` | `integral (x**2 + a**2)**p dx (p != -1/2)` | `x*(x**2 + a**2)**p/(2*p + 1) + (2*p*a**2/(2*p + 1)) * integral (x**2 + a**2)**(p-1) dx` |
| 1421 | `371ca490` | `Row` | `integral (a**2 - x**2)**p dx (p != -1/2)` | `x*(a**2 - x**2)**p/(2*p + 1) + (2*p*a**2/(2*p + 1)) * integral (a**2 - x**2)**(p-1) dx` |
| 1422 | `df6b3f31` | `Row` | `integral x**m * (a + b*x**n)**p dx (reduce m)` | `x**(m-n+1)*(a + b*x**n)**(p+1)/(b*(m + n*p + 1)) - (a*(m - n + 1)/(b*(m + n*p + 1))) * integral x**(m-n)*(a + b*x**n)**p dx` |
| 1423 | `fb4f94c8` | `Row` | `integral x**m * (a + b*x**n)**p dx (reduce p)` | `x**(m+1)*(a + b*x**n)**p/(m + n*p + 1) + (a*n*p/(m + n*p + 1)) * integral x**m*(a + b*x**n)**(p-1) dx` |
| 1424 | `3e1c3507` | `Row` | `integral x**n / sqrt(1 - x**2) dx (n >= 2)` | `-x**(n-1)*sqrt(1 - x**2)/n + ((n-1)/n) * integral x**(n-2)/sqrt(1 - x**2) dx` |
| 1425 | `3f5c135b` | `Row` | `integral x**n / sqrt(x**2 + a**2) dx (n >= 2)` | `x**(n-1)*sqrt(x**2 + a**2)/n - (a**2*(n-1)/n) * integral x**(n-2)/sqrt(x**2 + a**2) dx` |
| 1426 | `d943f218` | `Row` | `integral dx / (x**n * sqrt(x**2 + a**2)) dx (n >= 2)` | `-sqrt(x**2 + a**2)/(a**2*(n-1)*x**(n-1)) - ((n-2)/(a**2*(n-1))) * integral dx/(x**(n-2)*sqrt(x**2 + a**2))` |
| 1427 | `ee98462c` | `Row` | `integral (a*x**2 + b*x + c)**(n + 1/2) dx` | `(2*a*x + b)*R**(n + 1/2)/(4*a*(n + 1)) + ((2*n + 1)*(4*a*c - b**2)/(8*a*(n + 1))) * integral R**(n - 1/2) dx, R = a*x**2 + b*x + c` |
| 1428 | `bfaef813` | `Row` | `integral dx / (x**2 + a**2)**n (n >= 2)` | `x/(2*(n-1)*a**2*(x**2 + a**2)**(n-1)) + ((2*n-3)/(2*(n-1)*a**2)) * integral dx/(x**2 + a**2)**(n-1)` |
| 1429 | `06686fca` | `Row` | `Ostrogradsky method` | `integral P(x)/Q(x) dx = A(x)/B(x) + integral C(x)/D(x) dx where B = gcd(Q, Q'), D = Q/B, deg A < deg B, deg C < deg D (algebraic part found by solving a linear system)` |
| 1430 | `f93eb646` | `Row` | `Hermite reduction` | `any rational integrand is reduced by Hermite reduction to a rational part plus a log part with squarefree denominator (rational part algebraic, computable by gcd only)` |
| 1431 | `45ca1277` | `Row` | `Rothstein-Trager` | `the logarithmic part of integral A/D dx (D squarefree, deg A < deg D) is sum over roots c_i of R(z) = resultant_x(D, A - z*D') of c_i * ln(gcd(D, A - c_i*D'))` |
| 1432 | `56db9aec` | `Row` | `Lazard-Rioboo-Trager` | `computes the same logarithmic part using subresultant polynomial remainder sequences, with output in the smallest algebraic extension needed` |
| | | | **Linear first-order and parameter reductions** | |
| 1433 | `47a5d51f` | `Row` | `integral e**(a*x) * P(x) dx (P polynomial of degree n)` | `e**(a*x) * sum_(k=0..n) (-1)**k * P^(k)(x)/a**(k+1) (a != 0)` |
| 1434 | `5b4754a6` | `Row` | `integral P(x) * sin(a*x) dx` | `-cos(a*x) * sum_(k=0..) (-1)**k*P^(2k)(x)/a**(2k+1) + sin(a*x) * sum_(k=0..) (-1)**k*P^(2k+1)(x)/a**(2k+2) (a != 0)` |
| 1435 | `51c0696d` | `Row` | `integral P(x) * cos(a*x) dx` | `sin(a*x) * sum_(k=0..) (-1)**k*P^(2k)(x)/a**(2k+1) + cos(a*x) * sum_(k=0..) (-1)**k*P^(2k+1)(x)/a**(2k+2) (a != 0)` |
| 1436 | `8550e4b2` | `Row` | `integral P(x) * ln(x) dx (P polynomial, Q' = P, Q(0) = 0)` | `Q(x)*ln(x) - integral Q(x)/x dx` |
| 1437 | `47ca0a58` | `Row` | `Method of undetermined coefficients (exponential-polynomial)` | `integral e**(a*x)*P(x) dx = e**(a*x)*Q(x) with deg Q = deg P and a*Q + Q' = P` |


#### P06.C08 Non-Elementary Integrals and Their Special-Function Forms, Risch and Liouville (extension)  (leaves 1438..1497, 60 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Integrals defining special functions (all verified by differentiation)** | |
| 1438 | `82bfa252` | `Row` | `sin(x**2) (S_F(z) = integral(0..z) sin(pi*t**2/2) dt (Fresnel S))` | `sqrt(pi/2)*S_F(x*sqrt(2/pi)) + C` |
| 1439 | `8c4c89a8` | `Row` | `cos(x**2) (C_F(z) = integral(0..z) cos(pi*t**2/2) dt (Fresnel C))` | `sqrt(pi/2)*C_F(x*sqrt(2/pi)) + C` |
| 1440 | `405e837d` | `Row` | `x**2 * erf(x)` | `(x**3/3)*erf(x) + (x**2 + 1)*e**(-x**2)/(3*sqrt(pi)) + C` |
| 1441 | `4b5c0232` | `Row` | `erf(x) * e**(-x**2)` | `sqrt(pi)*erf(x)**2/4 + C` |
| 1442 | `144d1e9c` | `Row` | `(e**x - 1) / x (x > 0 (plus constant gamma_E for the entire function Ein form))` | `Ei(x) - ln(x) + C` |
| 1443 | `b8ed8c8f` | `Row` | `sinh(x) / x (Shi(x) = integral(0..x) sinh(t)/t dt)` | `Shi(x) + C` |
| 1444 | `522c3c3c` | `Row` | `cosh(x) / x (x > 0, Chi(x) = gamma_E + ln(x) + integral(0..x) (cosh(t) - 1)/t dt)` | `Chi(x) + C` |
| 1445 | `2994a5d2` | `Row` | `cos(x) / x (x > 0, Ci(x) = gamma_E + ln(x) + integral(0..x) (cos(t) - 1)/t dt)` | `Ci(x) + C` |
| 1446 | `7c08ca67` | `Row` | `(cos(x) - 1) / x (x > 0 (Cin(x) = -(this)))` | `Ci(x) - ln(x) - gamma_E + C` |
| 1447 | `01a9b1dd` | `Row` | `sin(x) / x**3 (x > 0)` | `-sin(x)/(2*x**2) - cos(x)/(2*x) - Si(x)/2 + C` |
| 1448 | `5650b7e8` | `Row` | `sin(x) / x (Si(x) = integral(0..x) sin(t)/t dt, odd entire function, Si(inf) = pi/2)` | `Si(x) + C` |
| 1449 | `2e1674df` | `Row` | `cos(x) / x**2 (x > 0)` | `-cos(x)/x - Si(x) + C` |
| 1450 | `05380313` | `Row` | `x / (e**x - 1) (x > 0)` | `x*ln(1 - e**(-x)) - Li2(e**(-x)) + C` |
| 1451 | `9688e5e3` | `Row` | `ln(1 - x) / x (\|x\| < 1)` | `-Li2(x) + C` |
| 1452 | `980676ba` | `Row` | `ln(1 + x) / x (x > -1)` | `-Li2(-x) + C` |
| 1453 | `6e3031b6` | `Row` | `ln(x) / (1 - x) (0 < x < 1)` | `-ln(x)*ln(1 - x) - Li2(x) + C` |
| 1454 | `d293c23c` | `Row` | `ln(x) / (1 + x) (0 < x < 1)` | `ln(x)*ln(1 + x) + Li2(-x) + C` |
| 1455 | `9a7f2761` | `Row` | `ln(1 + x) / (1 + x) (elementary, shown for contrast)` | `ln(1 + x)**2/2 + C` |
| 1456 | `4ac3e2fa` | `Row` | `atan(x) / x (inverse tangent integral Ti2(x) = integral(0..x) atan(t)/t dt = (Li2(i*x) - Li2(-i*x))/(2*i))` | `Ti2(x) + C` |
| 1457 | `951b25ef` | `Row` | `integral dx / sqrt(1 - k**2 * sin(x)**2)` | `F(x \| m) = integral(0..x) dt/sqrt(1 - m*sin(t)**2), m = k**2 (incomplete elliptic integral of the first kind)` |
| 1458 | `4b5bcbd4` | `Row` | `integral sqrt(1 - k**2 * sin(x)**2) dx` | `E(x \| m) = integral(0..x) sqrt(1 - m*sin(t)**2) dt (second kind)` |
| 1459 | `e2ac1c5c` | `Row` | `integral dx / ((1 - n*sin(x)**2) * sqrt(1 - m*sin(x)**2))` | `Pi(n; x \| m) (third kind)` |
| 1460 | `946148b4` | `Row` | `integral dx / sqrt((1 - t**2)*(1 - m*t**2))` | `F(asin(t) \| m), t = sin(x) (Legendre form, \|t\| < 1)` |
| 1461 | `c6e57209` | `Row` | `integral dx / sqrt(1 - x**4)` | `F(asin(x) \| -1) = (1/sqrt(2)) * F(acos((1 - x**2)/(1 + x**2)) \| 1/2), lemniscatic, \|x\| < 1` |
| 1462 | `19f590b3` | `Row` | `integral dx / sqrt(1 + x**4)` | `(1/2) * F(2*atan(x) \| 1/2) (x real)` |
| 1463 | `c6d8a616` | `Row` | `integral dx / sqrt(1 - x**3)` | `elliptic (equianharmonic case, modulus k = sin(75 deg) or sin(15 deg) according to the reduction used), no elementary antiderivative` |
| 1464 | `70c5e0bd` | `Row` | `integral dx / sqrt(a*x**3 + b*x**2 + c*x + d)` | `elliptic integral of the first kind via the Weierstrass substitution x = P(u) form (cubic under the root, no elementary antiderivative)` |
| 1465 | `6843298b` | `Row` | `integral sqrt(sin(x)) dx` | `-2*E(pi/4 - x/2 \| 2)` |
| 1466 | `86f67b90` | `Row` | `integral dx / sqrt(sin(x))` | `-2*F(pi/4 - x/2 \| 2)` |
| 1467 | `95a3c4e1` | `Row` | `integral x**x dx` | `no elementary or standard special-function antiderivative; integral(0..1) x**x dx = sum_(n>=1) (-1)**(n+1) / n**n = 0.78343...` |
| 1468 | `81397b50` | `Row` | `integral tan(x)/x dx` | `non-elementary, no standard name; series sum_(n>=1) 2**(2n)*(2**(2n)-1)*abs(B_(2n))*x**(2n-1)/((2n-1)*(2n)!) for \|x\| < pi/2` |
| 1469 | `d70906fa` | `Row` | `integral x**(s-1) * e**(-x) dx` | `-Gamma(s, x) + C, Gamma(s, x) = integral(x..inf) t**(s-1)*e**(-t) dt (upper incomplete gamma, x > 0)` |
| 1470 | `965f1039` | `Row` | `integral(0..x) t**(s-1) * e**(-t) dt` | `gamma(s, x) (lower incomplete gamma, Re(s) > 0); gamma(s,x) + Gamma(s,x) = Gamma(s)` |
| 1471 | `adaf2098` | `Row` | `integral(0..x) t**(a-1) * (1-t)**(b-1) dt` | `B(x; a, b) (incomplete beta, 0 <= x <= 1, a, b > 0); regularized I_x(a,b) = B(x; a, b)/B(a, b)` |
| 1472 | `8b8cd70c` | `Row` | `integral x**n * J_n(x) dx with n = 0` | `integral x*J_0(x) dx = x*J_1(x); in general integral x**(n+1)*J_n(x) dx = x**(n+1)*J_(n+1)(x)` |
| 1473 | `2b06372a` | `Row` | `integral x**(-n) * J_(n+1)(x) dx` | `-x**(-n)*J_n(x), since d/dx[x**(-n)*J_n(x)] = -x**(-n)*J_(n+1)(x)` |
| 1474 | `29caa94d` | `Row` | `integral J_0(x) dx` | `x*J_0(x) + (pi*x/2)*(J_1(x)*H_0(x) - J_0(x)*H_1(x)) with H_n the Struve functions (non-elementary in Bessel functions alone)` |
| 1475 | `bcf50e08` | `Row` | `integral J_1(x) dx` | `-J_0(x)` |
| 1476 | `711913de` | `Row` | `integral J_(n+1)(x) dx` | `integral J_(n-1)(x) dx - 2*J_n(x), since J_(n-1) - J_(n+1) = 2*J_n'(x)` |
| 1477 | `74ecdddf` | `Row` | `Airy function integrals` | `integral x*Ai(x) dx = Ai'(x) (since Ai'' = x*Ai); integral(0..inf) Ai(t) dt = 1/3, integral(-inf..0) Ai(t) dt = 2/3, integral(-inf..inf) Ai(t) dt = 1` |
| 1478 | `a7c6a485` | `Row` | `integral K_0(x) dx (x > 0)` | `(pi*x/2)*(K_0(x)*L_(-1)(x) + K_1(x)*L_0(x)) with L_n modified Struve functions` |
| 1479 | `effb162f` | `Row` | `integral e**x/x**n dx (n >= 2 integer)` | `-e**x/((n-1)*x**(n-1)) + (1/(n-1)) * integral e**x/x**(n-1) dx, base case integral e**x/x dx = Ei(x)` |
| 1480 | `212651af` | `Row` | `integral(-inf..x) e**t/t dt (x < 0)` | `Ei(x) = -E_1(-x); for x > 0 the integral is the Cauchy principal value` |
| 1481 | `8df697ae` | `Row` | `Exponential integral E_n` | `E_n(x) = integral(1..inf) e**(-x*t)/t**n dt = x**(n-1)*Gamma(1-n, x) (x > 0, n = 0,1,2,...)` |
| 1482 | `b30124c8` | `Row` | `Logarithmic integral` | `li(x) = PV integral(0..x) dt/ln(t) = Ei(ln(x)) (x > 1); li(2) = 1.0451637801...; Li(x) = li(x) - li(2)` |
| 1483 | `cd37a771` | `Row` | `Dilogarithm` | `Li2(x) = -integral(0..x) ln(1 - t)/t dt = sum_(k>=1) x**k/k**2 (\|x\| <= 1); Li2(1) = pi**2/6, Li2(-1) = -pi**2/12` |
| 1484 | `02d359d6` | `Row` | `Polylogarithm` | `Li_s(x) = (1/Gamma(s)) * integral(0..inf) t**(s-1)/(e**t/x - 1) dt (Re(s) > 0, x not in [1, inf)); d/dx Li_s(x) = Li_(s-1)(x)/x` |
| | | | **Liouville theorem, Risch algorithm and decision procedures** | |
| 1485 | `83368e2e` | `Row` | `Liouville theorem (1835)` | `if f in a differential field K has an elementary antiderivative then integral f dx = v0 + sum_i c_i*ln(v_i) with v_i in K, c_i constants, v0 in K (K contains all constants)` |
| 1486 | `e61a03d4` | `Row` | `Liouville criterion for f(x)*e**g(x)` | `integral f*e**g dx is elementary (f, g rational, g nonconstant) iff there is a rational h with h' + g'*h = f; then the integral equals h*e**g` |
| 1487 | `0396b748` | `Row` | `Application: erf` | `integral e**(-x**2) dx is not elementary: h' - 2*x*h = 1 has no rational solution h (degree comparison)` |
| 1488 | `d3807223` | `Row` | `Application: Ei` | `integral e**x/x dx is not elementary: h' + h = 1/x has no rational solution` |
| 1489 | `0c370fa3` | `Row` | `Application: sin(x)/x` | `integral sin(x)/x dx is not elementary: write sin x = Im e**(i*x), Liouville criterion on e**(i*x)/x fails` |
| 1490 | `3f3cbfa8` | `Row` | `Application: x**x, ln(ln x), 1/ln x` | `integral 1/ln(x) dx = li(x) is not elementary (exponential tower x = e**t reduces to integral e**t/t dt)` |
| 1491 | `a44292f1` | `Row` | `Risch algorithm (1969)` | `decides in finite steps whether an elementary function in a tower of exp, log, algebraic extensions has an elementary antiderivative and computes it; transcendental case via Risch differential equation y' + f*y = g` |
| 1492 | `ea152bb9` | `Row` | `Risch differential equation` | `y' + f*y = g (f, g in the base field) is solved by degree bounds (Bronstein) and the Rothstein-Trager / Hermite reduction on the base field; no solution implies non-elementary` |
| 1493 | `067894d7` | `Row` | `Rational (Hermite + Rothstein-Trager) case` | `every rational function has an elementary antiderivative = rational part + sum c_i*ln(v_i) (c_i algebraic)` |
| 1494 | `99ef8d28` | `Row` | `Risch-Norman heuristic` | `parallel ansatz method (used in Maple/Mathematica fallback): integral f dx = sum over a finite basis of unknown-coefficient terms, solved as a linear system; incomplete for algebraic cases` |
| 1495 | `4e2f7f2d` | `Row` | `Trager algorithm` | `integration of algebraic functions via divisors on the curve y**n = f(x); elementary iff a multiple of the logarithmic divisor is principal (torsion test on the Jacobian)` |
| 1496 | `8dc632ab` | `Row` | `Rubi / table-driven integration` | `rule-based integrator: applies pattern rules for integrand forms (binomial, trinomial, trig, exponential) in a fixed order of precedence` |
| 1497 | `fb92b517` | `Row` | `Meijer G-function integration` | `in suitable parameter ranges the integral of a product of Meijer G-functions is again a Meijer G-function (Mellin-Barnes / Slater); used by computer algebra for definite integrals` |


### Part P07 — DEFINITE INTEGRAL HANDBOOK (GAUSSIAN, BETA-GAMMA, LOG-TRIG, ZETA-TYPE; EXTENSION)  (leaves 1498..2689)


#### P07.C01 Core Rules  (leaves 1498..1498, 1 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1498 | `a113d79b` | `Rule` | `Extension part` | `definite integrals with closed forms (parameters a, b, c, s, n as stated), checked numerically where an absolutely convergent quadrature is possible; oscillatory conditionally convergent integrals are stated with their convergence conditions.` |


#### P07.C02 Gaussian Integrals and Moments (extension)  (leaves 1499..1540, 42 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Basic Gaussian integrals (a > 0)** | |
| 1499 | `3ecc33cd` | `Row` | `integral(0..inf) e**(-a*x**2) (a > 0)` | `sqrt(pi/a)/2` |
| 1500 | `b54b99dd` | `Row` | `integral(-inf..inf) e**(-a*x**2) (a > 0)` | `sqrt(pi/a)` |
| 1501 | `309b293b` | `Row` | `integral(-inf..inf) x**2 * e**(-a*x**2) (a > 0)` | `sqrt(pi)/(2*a**(3/2))` |
| 1502 | `212b6399` | `Row` | `integral(-inf..inf) x**4 * e**(-a*x**2) (a > 0)` | `3*sqrt(pi)/(4*a**(5/2))` |
| 1503 | `c8b58d6f` | `Row` | `integral(-inf..inf) x**6 * e**(-a*x**2) (a > 0)` | `15*sqrt(pi)/(8*a**(7/2))` |
| 1504 | `7f1996dd` | `Row` | `integral(0..inf) x**6 * e**(-a*x**2) (a > 0, general: integral(0..inf) x**(2n)*e**(-a*x**2) dx = Gamma(n + 1/2)/(2*a**(n + 1/2)))` | `Gamma(7/2)/(2*a**(7/2))` |
| 1505 | `5030f664` | `Row` | `integral(0..inf) x**(s-1) * e**(-a*x**2) (Re(s) > 0, a > 0)` | `Gamma(s/2)/(2*a**(s/2))` |
| 1506 | `44de3ab3` | `Row` | `integral(0..inf) x * e**(-a*x**2) (a > 0)` | `1/(2*a)` |
| 1507 | `a6a04c90` | `Row` | `integral(0..inf) x**3 * e**(-a*x**2) (a > 0)` | `1/(2*a**2)` |
| 1508 | `be36937e` | `Row` | `integral(0..inf) x**5 * e**(-x**2) (integral(0..inf) x**(2n+1)*e**(-x**2) dx = n!/2, here n = 2)` | `1` |
| 1509 | `5a74cbad` | `Row` | `integral(-inf..inf) e**(-x**2/2) (normalization of the standard normal density)` | `sqrt(2*pi)` |
| 1510 | `cc6a241b` | `Row` | `integral(-inf..inf) x**2 * e**(-x**2/2) (unit variance)` | `sqrt(2*pi)` |
| 1511 | `b82432d9` | `Row` | `integral(-inf..inf) x**4 * e**(-x**2/2) (fourth moment 3 of the standard normal)` | `3*sqrt(2*pi)` |
| 1512 | `34148530` | `Row` | `integral(-inf..inf) e**(-a*x**2 + b*x) (a > 0, b real (or complex))` | `sqrt(pi/a)*e**(b**2/(4*a))` |
| 1513 | `baa4acac` | `Row` | `integral(-inf..inf) x * e**(-a*x**2 + b*x) (a > 0)` | `(b/(2*a))*sqrt(pi/a)*e**(b**2/(4*a))` |
| 1514 | `6ef910f4` | `Row` | `integral(-inf..inf) x**2 * e**(-a*x**2 + b*x) (a > 0)` | `sqrt(pi/a)*e**(b**2/(4*a))*(1/(2*a) + b**2/(4*a**2))` |
| 1515 | `88bd8daf` | `Row` | `integral(-inf..inf) e**(-a*x**2) * cos(b*x) (a > 0 (Gaussian is its own Fourier transform))` | `sqrt(pi/a)*e**(-b**2/(4*a))` |
| 1516 | `13fb5a1f` | `Row` | `integral(0..inf) e**(-a*x**2) * cos(b*x) (a > 0)` | `sqrt(pi/a)*e**(-b**2/(4*a))/2` |
| 1517 | `38659154` | `Row` | `integral(0..inf) x * e**(-a*x**2) * sin(b*x) (a > 0)` | `(b/(4*a))*sqrt(pi/a)*e**(-b**2/(4*a))` |
| 1518 | `b6d1a4b9` | `Row` | `integral(0..inf) x**2 * e**(-a*x**2) * cos(b*x) (a > 0)` | `sqrt(pi)*(2*a - b**2)*e**(-b**2/(4*a))/(8*a**(5/2))` |
| 1519 | `74cfa694` | `Row` | `integral(0..inf) e**(-a*x**2) * ln(x) (a > 0)` | `-(sqrt(pi/a)/4)*(gamma_E + ln(4*a))` |
| 1520 | `f28dfaff` | `Row` | `integral(0..inf) e**(-x**2) * ln(x) (a = 1)` | `-(sqrt(pi)/4)*(gamma_E + 2*ln(2))` |
| 1521 | `4537134e` | `Row` | `integral(0..inf) e**(-x**2) / (x**2 + a**2) (a > 0)` | `(pi/(2*a))*e**(a**2)*erfc(a)` |
| 1522 | `c8e12096` | `Row` | `integral(0..inf) e**(-a*x**2 - b/x**2) (a, b > 0 (Cauchy-Schlomilch))` | `(1/2)*sqrt(pi/a)*e**(-2*sqrt(a*b))` |
| 1523 | `43f10996` | `Row` | `integral(0..inf) e**(-(x - a/x)**2) (a > 0 (Cauchy-Schlomilch substitution))` | `sqrt(pi)/2` |
| 1524 | `eae1cd11` | `Row` | `integral(0..inf) e**(-x**2 - a**2/x**2) (a > 0)` | `(sqrt(pi)/2)*e**(-2*a)` |
| 1525 | `82f01b1b` | `Row` | `integral(0..inf) x * e**(-x**2) * erf(a*x) (a real)` | `a/(2*sqrt(1 + a**2))` |
| 1526 | `0ab427dd` | `Row` | `integral(-inf..inf) erf(a*x) * e**(-x**2) (odd integrand)` | `0` |
| 1527 | `13d52a4d` | `Row` | `integral(0..inf) e**(-x**2) * erf(a*x) (a real)` | `atan(a)/sqrt(pi)` |
| 1528 | `1380f1d1` | `Row` | `integral(0..inf) e**(-a*x) / sqrt(x) (a > 0)` | `sqrt(pi/a)` |
| 1529 | `8fdf8eae` | `Row` | `integral(0..inf) e**(-a*x) * x**(s-1) (Re(s) > 0, a > 0)` | `Gamma(s)/a**s` |
| 1530 | `8313e7a2` | `Row` | `integral(0..inf) e**(-a*sqrt(x)) (a > 0)` | `2/a**2` |
| 1531 | `d6b00695` | `Row` | `integral(0..inf) e**(-x) / sqrt(x) (Gamma(1/2))` | `sqrt(pi)` |
| 1532 | `cb9ed7ab` | `Row` | `integral(0..inf) e**(-x**2) * cosh(a*x) (a real)` | `sqrt(pi)*e**(a**2/4)/2` |
| 1533 | `0d60c573` | `Row` | `integral(0..inf) e**(-a*x**2) * x**2 (a > 0)` | `sqrt(pi)/(4*a**(3/2))` |
| 1534 | `3527359f` | `Row` | `integral(0..inf) e**(-x**4) (= Gamma(1/4)/4)` | `Gamma(5/4)` |
| 1535 | `ff166d5d` | `Row` | `integral(0..inf) e**(-x**n) (n > 0, here n = 3)` | `Gamma(1 + 1/n)` |
| 1536 | `e9b55d7b` | `Row` | `integral(-inf..inf) 1 / (1 + x**2) (Cauchy density normalization)` | `pi` |
| 1537 | `9d181085` | `Row` | `integral(-inf..inf) 1 / (1 + x**2)**(3/2)` | `2` |
| 1538 | `e05a69fd` | `Row` | `integral(-inf..inf) 1 / (1 + x**2)**n (n > 1/2, here n = 3)` | `sqrt(pi)*Gamma(n - 1/2)/Gamma(n)` |
| 1539 | `8c3c4d66` | `Row` | `integral(0..inf) 1 / (a**2 + x**2)**2 (a > 0)` | `pi/(4*a**3)` |
| 1540 | `84ed8139` | `Row` | `integral(0..inf) 1 / (x**2 + a**2)**(n+1) (a > 0, here n = 3)` | `sqrt(pi)*Gamma(n + 1/2)/(2*Gamma(n + 1)*a**(2*n + 1))` |


#### P07.C03 Wallis, Trigonometric Beta and Periodic Definite Integrals (extension)  (leaves 1541..1565, 25 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Wallis integrals and trigonometric Beta forms** | |
| 1541 | `8e7df3ab` | `Row` | `integral(0..pi/2) sin(x)**2` | `pi/4` |
| 1542 | `947dfd1d` | `Row` | `integral(0..pi/2) sin(x)**4` | `3*pi/16` |
| 1543 | `927df9f7` | `Row` | `integral(0..pi/2) sin(x)**6` | `5*pi/32` |
| 1544 | `887dea39` | `Row` | `integral(0..pi/2) sin(x)**8` | `35*pi/256` |
| 1545 | `8d7df218` | `Row` | `integral(0..pi/2) sin(x)**3` | `2/3` |
| 1546 | `937dfb8a` | `Row` | `integral(0..pi/2) sin(x)**5` | `8/15` |
| 1547 | `917df864` | `Row` | `integral(0..pi/2) sin(x)**7` | `16/35` |
| 1548 | `877de8a6` | `Row` | `integral(0..pi/2) sin(x)**9` | `128/315` |
| 1549 | `da1eae66` | `Row` | `integral(0..pi/2) sin(x)**n (n > -1, here n = 3.4 interpolating Wallis)` | `(sqrt(pi)/2)*Gamma((n + 1)/2)/Gamma(n/2 + 1)` |
| 1550 | `621a6ac0` | `Row` | `integral(0..pi/2) sin(x)**p * cos(x)**q (p, q > -1, here p = 1.4, q = 2.2)` | `Gamma((p + 1)/2)*Gamma((q + 1)/2)/(2*Gamma((p + q)/2 + 1))` |
| 1551 | `15ecd8d3` | `Row` | `integral(0..pi/2) sin(x)**(2*a - 1) * cos(x)**(2*b - 1) (a, b > 0 (trigonometric Beta form))` | `Beta(a, b)/2` |
| 1552 | `3e4a0144` | `Row` | `integral(0..pi) sin(x)**(2*n) (n integer, here n = 3 (Wallis over [0, pi]))` | `pi*binom(2*n, n)/4**n` |
| 1553 | `1b2b1b20` | `Row` | `integral(0..pi) sin(x)**4` | `3*pi/8` |
| 1554 | `fb940883` | `Row` | `integral(0..pi) cos(x)**2` | `pi/2` |
| 1555 | `3aa0bb28` | `Row` | `integral(0..2*pi) sin(x)**2 * cos(x)**2` | `pi/4` |
| 1556 | `35dd71b3` | `Row` | `integral(0..2*pi) cos(x)**(2*n) (n integer, here n = 3)` | `2*pi*binom(2*n, n)/4**n` |
| 1557 | `c2a06842` | `Row` | `integral(0..pi) 1 / (a + b*cos(x)) (a > \|b\|)` | `pi/sqrt(a**2 - b**2)` |
| 1558 | `fe315e90` | `Row` | `integral(0..2*pi) 1 / (a + b*cos(x))**2 (a > \|b\|)` | `2*pi*a/(a**2 - b**2)**(3/2)` |
| 1559 | `4cf26e0d` | `Row` | `integral(0..2*pi) 1 / (a + b*sin(x)) (a > \|b\|)` | `2*pi/sqrt(a**2 - b**2)` |
| 1560 | `e5d08bf4` | `Row` | `integral(0..pi) 1 / (1 + a*cos(x)) (\|a\| < 1)` | `pi/sqrt(1 - a**2)` |
| 1561 | `375952a0` | `Row` | `integral(0..pi/2) 1 / (a**2 * cos(x)**2 + b**2 * sin(x)**2) (a, b > 0)` | `pi/(2*a*b)` |
| 1562 | `43a5a097` | `Row` | `integral(0..2*pi) 1 / (a**2 * cos(x)**2 + b**2 * sin(x)**2) (a, b > 0)` | `2*pi/(a*b)` |
| 1563 | `43453aad` | `Row` | `integral(0..pi/2) cos(x) / sqrt(1 - a**2*sin(x)**2) (0 < a < 1)` | `asin(a)/a` |
| 1564 | `c99fbddb` | `Row` | `integral(0..pi/2) sin(x) / sqrt(1 - a**2*cos(x)**2) (0 < a < 1)` | `asin(a)/a` |
| 1565 | `11afc072` | `Row` | `integral(0..pi) x * sin(x) / (a + b*cos(x)) (a > b > 0)` | `(pi/b)*ln((a + sqrt(a**2 - b**2))/(2*(a - b)))` |


#### P07.C04 Beta, Gamma, Frullani and Logarithmic Definite Integrals (extension)  (leaves 1566..1602, 37 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Beta and Gamma integrals** | |
| 1566 | `981fcba3` | `Row` | `integral(0..1) x**(a-1) * (1-x)**(b-1) (a, b > 0)` | `Beta(a, b)` |
| 1567 | `3a6f65fa` | `Row` | `integral(0..inf) x**(a-1) / (1 + x)**(a + b) (a, b > 0)` | `Beta(a, b)` |
| 1568 | `5682677a` | `Row` | `integral(0..inf) x**(s-1) / (1 + x) (0 < s < 1)` | `pi/sin(pi*s)` |
| 1569 | `748b013d` | `Row` | `integral(0..inf) x**(s-1) / (1 + x**n) (0 < s < n, here s = 1.5, n = 3)` | `pi/(n*sin(pi*s/n))` |
| 1570 | `c6056198` | `Row` | `integral(0..inf) 1 / (1 + x**n) (n > 1, here n = 3)` | `(pi/n)/sin(pi/n)` |
| 1571 | `c7f0d52e` | `Row` | `integral(0..inf) 1 / (1 + x**2)` | `pi/2` |
| 1572 | `abffb3a4` | `Row` | `integral(0..inf) 1 / (1 + x**4)` | `pi/(2*sqrt(2))` |
| 1573 | `4ffaa5a2` | `Row` | `integral(0..inf) 1 / (1 + x**6)` | `pi/3` |
| 1574 | `387cf1e1` | `Row` | `integral(0..inf) x**2 / (1 + x**4)` | `pi/(2*sqrt(2))` |
| 1575 | `6fead77f` | `Row` | `integral(0..inf) x**(s-1) / (1 + x)**2 (0 < s < 2, s != 1, here s = 0.4)` | `(1 - s)*pi/sin(pi*s)` |
| 1576 | `a51894b1` | `Row` | `integral(0..inf) x**(s-1) / (x**2 + 2*x*cos(t) + 1) (0 < s < 2, 0 < t < pi)` | `pi*sin((1 - s)*t)/(sin(pi*s)*sin(t))` |
| 1577 | `cc2483d9` | `Row` | `integral(0..1) 1 / sqrt(1 - x**n) (n > 0, here n = 3)` | `sqrt(pi)*Gamma(1 + 1/n)/Gamma(1/2 + 1/n)` |
| 1578 | `2ab6edfa` | `Row` | `integral(0..1) 1 / sqrt(1 - x**4) (lemniscate constant varpi/2 = 1.31102877...)` | `Gamma(1/4)**2/(4*sqrt(2*pi))` |
| 1579 | `db47ed40` | `Row` | `integral(0..inf) 1 / sqrt(1 + x**4) (= 1.85407467730...)` | `Gamma(1/4)**2/(4*sqrt(pi))` |
| 1580 | `9d981133` | `Row` | `integral(0..1) (1 - x**a)**b (a > 0, b > -1)` | `Beta(1/a, b + 1)/a` |
| 1581 | `7fc9c0d2` | `Row` | `integral(0..1) x**(a-1) * (ln(1/x))**(s-1) (a > 0, s > 0)` | `Gamma(s)/a**s` |
| 1582 | `2d961f89` | `Row` | `integral(0..1) (ln(1/x))**(s-1) (s > 0)` | `Gamma(s)` |
| 1583 | `b798c79c` | `Row` | `integral(0..1) (-ln(x))**n (n = 3 integer: n!)` | `fact(3)` |
| 1584 | `106314a1` | `Row` | `integral(0..1) x**a * (-ln(x))**s (a > -1, s > -1)` | `Gamma(s + 1)/(a + 1)**(s + 1)` |
| 1585 | `3baa277d` | `Row` | `integral(0..1) x**x dx (sophomore's dream)` | `sum_(n>=1) (-1)**(n+1)/n**n = 0.7834305107...` |
| 1586 | `94629310` | `Row` | `integral(0..1) (1 - x)**(a-1) * x**(b-1) * x**c (a, b + c > 0)` | `Beta(a, b + c)` |
| 1587 | `bdcd2335` | `Row` | `integral(0..1) sqrt(x*(1 - x))` | `pi/8` |
| 1588 | `032962c1` | `Row` | `integral(0..1) x**(a-1) * (1 - x)**(b-1) / (x + c)**(a + b) (a, b > 0, c > 0)` | `Beta(a, b)/((1 + c)**a * c**b)` |
| 1589 | `51fdde31` | `Row` | `integral(0..inf) (x**(a-1) + x**(b-1)) / (1 + x)**(a + b) (a, b > 0)` | `2*Beta(a, b)` |
| 1590 | `e5bc988c` | `Row` | `integral(0..1) (x**(a-1) + x**(b-1)) / (1 + x)**(a + b) (a, b > 0 (half-range of the symmetric form))` | `Beta(a, b)` |
| 1591 | `f2bf9dc9` | `Row` | `integral(0..1) 1 / (sqrt(x) * sqrt(1 - x)) (arcsine law normalization)` | `pi` |
| 1592 | `c5960f3b` | `Row` | `integral(0..inf) x**(s-1) * ln(x) * e**(-x) (Re(s) > 0 (derivative of Gamma(s) wrt s))` | `Gamma(s)*psi(s)` |
| 1593 | `79dc4263` | `Row` | `integral(0..inf) x**(s-1) * ln(x)**2 * e**(-x) (Re(s) > 0)` | `Gamma(s)*(psi(s)**2 + psi1(s))` |
| 1594 | `9c565c3b` | `Row` | `integral(0..inf) x**(s-1) * ln(x) / (1 + x) (0 < s < 1)` | `-pi**2*cos(pi*s)/sin(pi*s)**2` |
| 1595 | `c18b1ba4` | `Row` | `integral(0..inf) e**(-x) * ln(x) (Gamma'(1))` | `-gamma_E` |
| 1596 | `86d1edbf` | `Row` | `integral(0..inf) e**(-x) * ln(x)**2 (Gamma''(1))` | `gamma_E**2 + pi**2/6` |
| 1597 | `5b972c4b` | `Row` | `integral(0..inf) x**2 * e**(-x) * ln(x) (Gamma'(3) = 2*psi(3))` | `3 - 2*gamma_E` |
| | | | **Frullani integrals** | |
| 1598 | `852694ef` | `Row` | `integral(0..inf) (e**(-a*x) - e**(-b*x))/x (a, b > 0)` | `ln(b/a)` |
| 1599 | `73f2de4f` | `Row` | `integral(0..inf) (atan(a*x) - atan(b*x))/x (a, b > 0)` | `(pi/2)*ln(a/b)` |
| 1600 | `6bbb56b2` | `Row` | `integral(0..inf) (1/(1 + a*x) - 1/(1 + b*x))/x (a, b > 0; f(0) = 1, f(inf) = 0)` | `ln(b/a)` |
| 1601 | `d889ab0b` | `Row` | `integral(0..inf) (e**(-a*x**2) - e**(-b*x**2))/x (a, b > 0)` | `ln(b/a)/2` |
| 1602 | `89b0bdb6` | `Row` | `integral(0..inf) e**(-x) * (1 - e**(-a*x))/x (a > -1)` | `ln(1 + a)` |


#### P07.C05 Logarithmic, Zeta-Type, Bose-Fermi and Catalan Integrals (extension)  (leaves 1603..1661, 59 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Logarithm integrals on [0, 1]** | |
| 1603 | `544242f6` | `Row` | `integral(0..1) ln(x)/(1 - x)` | `-pi**2/6` |
| 1604 | `13eb138c` | `Row` | `integral(0..1) ln(x)/(1 + x)` | `-pi**2/12` |
| 1605 | `a44d29ff` | `Row` | `integral(0..1) ln(1 + x)/x` | `pi**2/12` |
| 1606 | `ca54bafd` | `Row` | `integral(0..1) ln(1 - x)/x` | `-pi**2/6` |
| 1607 | `93d1a5f1` | `Row` | `integral(0..1) ln(x)*ln(1 - x)` | `2 - pi**2/6` |
| 1608 | `eb65b616` | `Row` | `integral(0..1) ln(x)**2/(1 + x)` | `3*zeta(3)/2` |
| 1609 | `2894e72c` | `Row` | `integral(0..1) ln(x)**2/(1 - x)` | `2*zeta(3)` |
| 1610 | `3998bf43` | `Row` | `integral(0..1) ln(x)**3/(1 - x) (= -6*zeta(4))` | `-pi**4/15` |
| 1611 | `b20bae85` | `Row` | `integral(0..1) ln(x)**3/(1 + x) (= -6*eta(4))` | `-7*pi**4/120` |
| 1612 | `7878b436` | `Row` | `integral(0..1) ln(x)/(1 - x**2)` | `-pi**2/8` |
| 1613 | `fdcd5d1f` | `Row` | `integral(0..1) ln(x)/(1 + x**2) (G = Catalan's constant 0.9159655941...)` | `-G` |
| 1614 | `d1253657` | `Row` | `integral(0..1) ln(1 + x**2)/x` | `pi**2/24` |
| 1615 | `305285bb` | `Row` | `integral(0..1) atan(x)/x` | `G` |
| 1616 | `7a0bc740` | `Row` | `integral(0..1) ln(1 + x)/(1 + x**2)` | `pi*ln(2)/8` |
| 1617 | `7843951c` | `Row` | `integral(0..inf) ln(1 + x)/(1 + x**2)` | `pi*ln(2)/4 + G` |
| 1618 | `d55d1852` | `Row` | `integral(0..1) ln(1 - x)/(1 + x)` | `(ln(2)**2)/2 - pi**2/12` |
| 1619 | `ddb8909a` | `Row` | `integral(0..1) ln(1 + x)*ln(1 - x)/x` | `-5*zeta(3)/8` |
| 1620 | `bbe81305` | `Row` | `integral(0..1) ln(1 + x)**2/x` | `zeta(3)/4` |
| 1621 | `6c2c0653` | `Row` | `integral(0..1) ln(1 - x)**2/x` | `2*zeta(3)` |
| 1622 | `a6b43e6e` | `Row` | `integral(0..1) ln(x)**2` | `2` |
| 1623 | `2b916997` | `Row` | `integral(0..1) ln(x)**n (n = 3 integer: (-1)**n * n!)` | `(-1)**3*fact(3)` |
| 1624 | `19e929ab` | `Row` | `integral(0..1) x**a * ln(x) (a > -1)` | `-1/(a + 1)**2` |
| 1625 | `31c2f958` | `Row` | `integral(0..1) ln(x)**n/(1 - x) (n = 3: (-1)**n * n! * zeta(n + 1))` | `(-1)**3*fact(3)*zeta(4)` |
| 1626 | `823698b0` | `Row` | `integral(0..1) ln(x)**n/(1 + x) (n = 3: (-1)**n * n! * eta(n + 1))` | `(-1)**3*fact(3)*eta(4)` |
| 1627 | `58f876a2` | `Row` | `integral(0..1) ln(ln(1/x)) (Gamma'(1))` | `-gamma_E` |
| 1628 | `54872c06` | `Row` | `integral(0..1) 1/sqrt(ln(1/x)) (Gamma(1/2))` | `sqrt(pi)` |
| 1629 | `0f2b942c` | `Row` | `integral(0..1) ln(1/(1 - x)) / x` | `pi**2/6` |
| 1630 | `d07e3d2d` | `Row` | `integral(0..1) x**(a-1)/(1 + x) (a > 0)` | `(psi((a + 1)/2) - psi(a/2))/2` |
| 1631 | `3d305ca6` | `Row` | `integral(0..1) (1 - x**(a-1))/(1 - x) (a > 0 (digamma integral representation))` | `psi(a) + gamma_E` |
| | | | **Integrals over [0, inf) giving zeta, eta and Dirichlet beta values** | |
| 1632 | `6aa8f2f8` | `Row` | `integral(0..inf) x/(e**x - 1)` | `pi**2/6` |
| 1633 | `26269220` | `Row` | `integral(0..inf) x**2/(e**x - 1)` | `2*zeta(3)` |
| 1634 | `37fb9ce9` | `Row` | `integral(0..inf) x**3/(e**x - 1)` | `pi**4/15` |
| 1635 | `789b67ff` | `Row` | `integral(0..inf) x**5/(e**x - 1)` | `8*pi**6/63` |
| 1636 | `ac6e3931` | `Row` | `integral(0..inf) x**(s-1)/(e**x - 1) (Re(s) > 1)` | `Gamma(s)*zeta(s)` |
| 1637 | `9faf4074` | `Row` | `integral(0..inf) x**(s-1)/(e**x + 1) (Re(s) > 0, eta(s) = (1 - 2**(1-s))*zeta(s))` | `Gamma(s)*eta(s)` |
| 1638 | `ded54db3` | `Row` | `integral(0..inf) 1/(e**x + 1)` | `ln(2)` |
| 1639 | `e0f0f426` | `Row` | `integral(0..inf) x/(e**x + 1)` | `pi**2/12` |
| 1640 | `bc6ec5ae` | `Row` | `integral(0..inf) x**2/(e**x + 1)` | `3*zeta(3)/2` |
| 1641 | `3accd093` | `Row` | `integral(0..inf) x**3/(e**x + 1)` | `7*pi**4/120` |
| 1642 | `2e8da85f` | `Row` | `integral(0..inf) x**(s-1)*e**x/(e**x - 1)**2 (Re(s) > 2)` | `Gamma(s)*zeta(s - 1)` |
| 1643 | `86d2bc5a` | `Row` | `integral(0..inf) x**(s-1)*e**x/(e**x + 1)**2 (Re(s) > 1)` | `Gamma(s)*eta(s - 1)` |
| 1644 | `95bb7bf2` | `Row` | `integral(0..inf) x**2*e**x/(e**x - 1)**2 (Debye / Einstein kernel)` | `pi**2/3` |
| 1645 | `97d4e029` | `Row` | `integral(0..inf) x**2*e**x/(e**x + 1)**2` | `pi**2/6` |
| 1646 | `45ea0132` | `Row` | `integral(0..inf) x**4*e**x/(e**x - 1)**2 (specific heat of a photon gas kernel)` | `4*pi**4/15` |
| 1647 | `0ea3e37b` | `Row` | `integral(0..inf) x/sinh(x)` | `pi**2/4` |
| 1648 | `179629ec` | `Row` | `integral(0..inf) x**(s-1)/sinh(x) (Re(s) > 1)` | `2*(1 - 2**(-s))*Gamma(s)*zeta(s)` |
| 1649 | `ed9bcfc3` | `Row` | `integral(0..inf) x**2/sinh(x)**2` | `pi**2/6` |
| 1650 | `90b0d12a` | `Row` | `integral(0..inf) x/cosh(x)` | `2*G` |
| 1651 | `f3579095` | `Row` | `integral(0..inf) 1/cosh(x)` | `pi/2` |
| 1652 | `60191815` | `Row` | `integral(0..inf) 1/cosh(x)**2` | `1` |
| 1653 | `6cfc7b5c` | `Row` | `integral(0..inf) x**2/cosh(x)**2` | `pi**2/12` |
| 1654 | `4dd16291` | `Row` | `integral(0..inf) x/(cosh(x) + 1)` | `2*ln(2)` |
| 1655 | `5db257f2` | `Row` | `integral(0..inf) x**2/cosh(x)` | `pi**3/8` |
| 1656 | `b3d465c8` | `Row` | `integral(0..inf) 1/(e**x + e**(-x) + 2*cos(t)) (0 < t < pi)` | `t/(2*sin(t))` |
| 1657 | `deaa4350` | `Row` | `integral(0..inf) x/(e**x - e**(-x))` | `pi**2/8` |
| 1658 | `96a89e67` | `Row` | `integral(0..inf) 1/(cosh(x) + cos(t)) (0 < t < pi)` | `t/sin(t)` |
| 1659 | `ee192d9c` | `Row` | `integral(0..inf) sin(x)*e**(-x)/x` | `pi/4` |
| 1660 | `b832917b` | `Row` | `integral(0..inf) x/(e**(2*pi*x) - 1) (Binet / Ramanujan form, B_2/4)` | `1/24` |
| 1661 | `5aa401ae` | `Row` | `integral(0..inf) x**3/(e**(2*pi*x) - 1) (\|B_4\|/8)` | `1/240` |


#### P07.C06 Euler Log-Trigonometric, Dirichlet, Fresnel and Oscillatory Definite Integrals (extension)  (leaves 1662..1734, 73 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Euler log-sine and log-cosine integrals** | |
| 1662 | `e745d75c` | `Row` | `integral(0..pi/2) ln(sin(x))` | `-pi*ln(2)/2` |
| 1663 | `db6725b9` | `Row` | `integral(0..pi/2) ln(cos(x))` | `-pi*ln(2)/2` |
| 1664 | `4c1fbc5b` | `Row` | `integral(0..pi) ln(sin(x))` | `-pi*ln(2)` |
| 1665 | `fafbc899` | `Row` | `integral(0..pi/2) ln(tan(x))` | `0` |
| 1666 | `b038a5a6` | `Row` | `integral(0..pi) ln(1 + cos(x))` | `-pi*ln(2)` |
| 1667 | `dd94d01c` | `Row` | `integral(0..pi) ln(1 - cos(x))` | `-pi*ln(2)` |
| 1668 | `d7a3420b` | `Row` | `integral(0..pi/4) ln(1 + tan(x))` | `pi*ln(2)/8` |
| 1669 | `357f84be` | `Row` | `integral(0..pi/2) ln(sin(x))**2` | `(pi/2)*(ln(2)**2 + pi**2/12)` |
| 1670 | `1d52be09` | `Row` | `integral(0..pi/2) ln(sin(x))*ln(cos(x))` | `(pi/2)*ln(2)**2 - pi**3/48` |
| 1671 | `90bccb99` | `Row` | `integral(0..pi/2) sin(x)*ln(sin(x))` | `ln(2) - 1` |
| 1672 | `7249eebc` | `Row` | `integral(0..pi/2) cos(x)*ln(sin(x))` | `-1` |
| 1673 | `b5479e99` | `Row` | `integral(0..pi/2) sin(x)**2*ln(sin(x))` | `(pi/8)*(1 - 2*ln(2))` |
| 1674 | `47051329` | `Row` | `integral(0..pi) x*ln(sin(x))` | `-pi**2*ln(2)/2` |
| 1675 | `02a5b5ea` | `Row` | `integral(0..pi/2) x*ln(sin(x))` | `(7/16)*zeta(3) - (pi**2/8)*ln(2)` |
| 1676 | `2736ed9d` | `Row` | `integral(0..pi/2) x/tan(x)` | `pi*ln(2)/2` |
| 1677 | `6c8b507e` | `Row` | `integral(0..pi/2) x**2/sin(x)**2` | `pi*ln(2)` |
| 1678 | `0ca0318a` | `Row` | `integral(0..pi/2) x/sin(x)` | `2*G` |
| 1679 | `5131c313` | `Row` | `integral(0..pi/2) x/(1 + sin(x))` | `ln(2)` |
| 1680 | `7bcdfb58` | `Row` | `integral(0..pi/2) ln(a**2*sin(x)**2 + b**2*cos(x)**2) (a, b > 0)` | `pi*ln((a + b)/2)` |
| 1681 | `324e4c0a` | `Row` | `integral(0..pi) ln(a + b*cos(x)) (a >= \|b\|, here a = 3, b = 1.2)` | `pi*ln((a + sqrt(a**2 - b**2))/2)` |
| 1682 | `34ea3181` | `Row` | `integral(0..pi) ln(1 - 2*a*cos(x) + a**2) (\|a\| <= 1)` | `0` |
| 1683 | `c13eccdc` | `Row` | `integral(0..pi) ln(1 - 2*a*cos(x) + a**2) (a > 1)` | `2*pi*ln(a)` |
| 1684 | `46e4b4f5` | `Row` | `integral(0..pi/2) ln(1 + a*cos(x))/cos(x) (\|a\| <= 1)` | `(pi**2/8) - acos(a)**2/2` |
| 1685 | `17036447` | `Row` | `integral(0..pi/2) ln(1 + a*sin(x)**2) (a > -1)` | `pi*ln((1 + sqrt(1 + a))/2)` |
| 1686 | `ec6fb078` | `Row` | `integral(0..inf) ln(x)/(1 + x**2)` | `0` |
| 1687 | `b609d5d2` | `Row` | `integral(0..inf) ln(x)/(x**2 - 1) dx` | `pi**2/4 (twice the [0,1] value pi**2/8, by x -> 1/x)` |
| 1688 | `274ff404` | `Row` | `integral(0..inf) ln(x)/(x**2 + a**2) (a > 0)` | `pi*ln(a)/(2*a)` |
| 1689 | `e1bc5d5a` | `Row` | `integral(0..inf) ln(x)**2/(1 + x**2)` | `pi**3/8` |
| 1690 | `e75c106a` | `Row` | `integral(0..inf) ln(x)/(1 + x)**2` | `0` |
| 1691 | `83cc9d79` | `Row` | `integral(0..inf) ln(x)/(x**2 + x + 1)` | `0` |
| 1692 | `3a23482c` | `Row` | `integral(0..inf) ln(1 + x**2)/(1 + x**2)` | `pi*ln(2)` |
| 1693 | `3caa1333` | `Row` | `integral(0..inf) ln(1 + x**2)/x**2` | `pi` |
| 1694 | `532e942b` | `Row` | `integral(0..inf) atan(x)/(x*(1 + x**2))` | `pi*ln(2)/2` |
| 1695 | `836a7122` | `Row` | `integral(0..inf) atan(x)/x**(3/2)` | `pi*sqrt(2)` |
| | | | **Dirichlet, Fresnel and related conditionally convergent integrals (convergence conditions stated)** | |
| 1696 | `3c65cf01` | `Row` | `integral(0..inf) sin(x)/x dx` | `pi/2 (conditionally convergent, Dirichlet integral; not absolutely convergent)` |
| 1697 | `54d5288e` | `Row` | `integral(0..inf) sin(a*x)/x dx` | `(pi/2)*sign(a) (a real, a != 0)` |
| 1698 | `08b9e5b1` | `Row` | `integral(-inf..inf) sin(x)/x dx` | `pi (principal value at infinity, symmetric limit)` |
| 1699 | `d49f390f` | `Row` | `integral(0..inf) sin(x)**2/x**2 dx` | `pi/2 (absolutely convergent)` |
| 1700 | `40914a9c` | `Row` | `integral(0..inf) sin(x)**3/x dx` | `pi/4` |
| 1701 | `4dbf454d` | `Row` | `integral(0..inf) sin(x)**4/x**2 dx` | `pi/4` |
| 1702 | `37db0779` | `Row` | `integral(0..inf) sin(x)**3/x**3 dx` | `3*pi/8` |
| 1703 | `768bf072` | `Row` | `integral(0..inf) (sin(x)/x)**4 dx` | `pi/3` |
| 1704 | `76aa7a5a` | `Row` | `integral(0..inf) (sin(x)/x)**n dx (n >= 2)` | `pi/(2*(n-1)!) * sum_(k=0..floor(n/2)) (-1)**k * binom(n,k) * (n/2 - k)**(n-1)` |
| 1705 | `3631ceaf` | `Row` | `integral(0..inf) sin(a*x)*sin(b*x)/x**2 dx` | `(pi/2)*min(a, b) (a, b > 0)` |
| 1706 | `0046e710` | `Row` | `integral(0..inf) sin(a*x)*cos(b*x)/x dx` | `pi/2 if a > b >= 0; pi/4 if a = b; 0 if 0 <= a < b` |
| 1707 | `356fe2e3` | `Row` | `integral(0..inf) (cos(a*x) - cos(b*x))/x dx` | `ln(b/a) (a, b > 0, Frullani with oscillating f)` |
| 1708 | `325385fb` | `Row` | `integral(0..inf) (cos(a*x) - cos(b*x))/x**2 dx` | `(pi/2)*(b - a) (a, b > 0)` |
| 1709 | `b1845bff` | `Row` | `integral(0..inf) (1 - cos(x))/x**2 dx` | `pi/2` |
| 1710 | `625791a0` | `Row` | `integral(0..inf) (1 - cos(a*x))/x**2 dx` | `pi*a/2 (a > 0)` |
| 1711 | `41773f4a` | `Row` | `integral(0..inf) x*sin(a*x)/(x**2 + b**2) dx` | `(pi/2)*e**(-a*b) (a, b > 0, conditionally convergent)` |
| 1712 | `19c95b5b` | `Row` | `integral(0..inf) cos(a*x)/(x**2 + b**2) dx` | `(pi/(2*b))*e**(-a*b) (a >= 0, b > 0)` |
| 1713 | `56476235` | `Row` | `integral(0..inf) sin(a*x)/(x*(x**2 + b**2)) dx` | `(pi/(2*b**2))*(1 - e**(-a*b)) (a >= 0, b > 0)` |
| 1714 | `9d27005c` | `Row` | `integral(0..inf) cos(a*x)/(1 + x**2)**n dx` | `sqrt(pi)*(a/2)**(n - 1/2)*K_(n - 1/2)(a)/Gamma(n) (a > 0, n > 0), K Macdonald function` |
| 1715 | `69df0c1e` | `Row` | `integral(0..inf) sin(x**2) dx` | `sqrt(pi/8) (Fresnel, conditionally convergent)` |
| 1716 | `602ec903` | `Row` | `integral(0..inf) cos(x**2) dx` | `sqrt(pi/8) (Fresnel)` |
| 1717 | `912716bf` | `Row` | `integral(0..inf) sin(a*x**2) dx` | `(1/2)*sqrt(pi/(2*a)) (a > 0)` |
| 1718 | `9260a496` | `Row` | `integral(0..inf) cos(a*x**2) dx` | `(1/2)*sqrt(pi/(2*a)) (a > 0)` |
| 1719 | `3d0fad43` | `Row` | `integral(-inf..inf) e**(i*a*x**2) dx` | `sqrt(pi/\|a\|)*e**(i*pi*sign(a)/4) (a real, a != 0, Fresnel-Gauss)` |
| 1720 | `a0e329dc` | `Row` | `integral(0..inf) x**(s-1)*sin(x) dx` | `Gamma(s)*sin(pi*s/2) (-1 < Re(s) < 1)` |
| 1721 | `92ce2bbf` | `Row` | `integral(0..inf) x**(s-1)*cos(x) dx` | `Gamma(s)*cos(pi*s/2) (0 < Re(s) < 1)` |
| 1722 | `780511c4` | `Row` | `integral(0..inf) sin(x)/sqrt(x) dx` | `sqrt(pi/2)` |
| 1723 | `167edbb7` | `Row` | `integral(0..inf) cos(x)/sqrt(x) dx` | `sqrt(pi/2)` |
| 1724 | `34dc7b88` | `Row` | `integral(0..inf) sin(x**p) dx` | `Gamma(1 + 1/p)*sin(pi/(2*p)) (p > 1)` |
| 1725 | `d64e606d` | `Row` | `integral(0..inf) cos(x**p) dx` | `Gamma(1 + 1/p)*cos(pi/(2*p)) (p > 1)` |
| 1726 | `673b361e` | `Row` | `integral(0..inf) sin(x)/x**s dx` | `Gamma(1 - s)*cos(pi*s/2) (0 < s < 2, s != 1)` |
| 1727 | `221a3e6f` | `Row` | `integral(0..inf) e**(-a*x)*sin(b*x)/x dx` | `atan(b/a) (a > 0, b real)` |
| 1728 | `dc8985f5` | `Row` | `integral(0..inf) e**(-a*x)*(1 - cos(b*x))/x dx` | `(1/2)*ln(1 + b**2/a**2) (a > 0)` |
| 1729 | `7421785f` | `Row` | `integral(0..inf) e**(-a*x)*cos(b*x) dx` | `a/(a**2 + b**2) (a > 0)` |
| 1730 | `5aa1cd18` | `Row` | `integral(0..inf) e**(-a*x)*sin(b*x) dx` | `b/(a**2 + b**2) (a > 0)` |
| 1731 | `a6c595ae` | `Row` | `integral(0..inf) x*e**(-a*x)*sin(b*x) dx` | `2*a*b/(a**2 + b**2)**2 (a > 0)` |
| 1732 | `57af9fd1` | `Row` | `integral(0..inf) x*e**(-a*x)*cos(b*x) dx` | `(a**2 - b**2)/(a**2 + b**2)**2 (a > 0)` |
| 1733 | `76495309` | `Row` | `integral(0..inf) x**(s-1)*e**(-a*x)*cos(b*x) dx` | `Gamma(s)*cos(s*atan(b/a))/(a**2 + b**2)**(s/2) (a > 0, Re(s) > 0)` |
| 1734 | `e7c13856` | `Row` | `integral(0..inf) x**(s-1)*e**(-a*x)*sin(b*x) dx` | `Gamma(s)*sin(s*atan(b/a))/(a**2 + b**2)**(s/2) (a > 0, Re(s) > -1)` |


#### P07.C07 Named Integral Theorems and Evaluation Techniques (extension)  (leaves 1735..1766, 32 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Master theorems and classical named integrals** | |
| 1735 | `b2f9a53a` | `Row` | `Glasser master theorem` | `integral(-inf..inf) F(x - sum_(k=1..n) a_k/(x - b_k)) dx = integral(-inf..inf) F(x) dx (a_k > 0, b_k real, F integrable)` |
| 1736 | `78c244f9` | `Row` | `Glasser theorem, one-term case` | `integral(-inf..inf) F(x - a/x) dx = integral(-inf..inf) F(x) dx (a > 0); e.g. F = e**(-x**2) gives integral e**(-(x - a/x)**2) dx = sqrt(pi)` |
| 1737 | `8223aa74` | `Row` | `Cauchy-Schlomilch transformation` | `integral(0..inf) F((x - a/x)**2) dx = integral(0..inf) F(x**2) dx (a > 0)` |
| 1738 | `d8874f02` | `Row` | `Ahmed integral` | `integral(0..1) atan(sqrt(x**2 + 2))/((x**2 + 1)*sqrt(x**2 + 2)) dx = 5*pi**2/96` |
| 1739 | `8ccb196a` | `Row` | `Borwein integrals (sinc products)` | `integral(0..inf) prod_(k=0..n) sinc(x/(2k+1)) dx = pi/2 for n = 0..6 (denominators 1, 3, ..., 13); for n = 7 (denominator 15) it equals pi/2 - 6.9e-11*pi (not pi/2)` |
| 1740 | `a18059cc` | `Row` | `Borwein condition` | `integral(0..inf) prod_(k=0..n) sinc(a_k*x) dx = pi/(2*a_0) holds as long as sum_(k>=1) a_k <= a_0 (a_k > 0)` |
| 1741 | `5ad754ce` | `Row` | `Ramanujan master theorem` | `if f(x) = sum_(k>=0) phi(k)*(-x)**k/k! then integral(0..inf) x**(s-1)*f(x) dx = Gamma(s)*phi(-s) (0 < Re(s) < delta, with growth conditions on phi)` |
| 1742 | `11c81410` | `Row` | `Ramanujan master theorem example` | `f(x) = 1/(1 + x) = sum (-x)**k, phi(k) = k!, giving integral(0..inf) x**(s-1)/(1 + x) dx = Gamma(s)*Gamma(1 - s) = pi/sin(pi*s)` |
| 1743 | `b04af933` | `Row` | `Mellin-Barnes representation` | `(1 + x)**(-a) = (1/(2*pi*i)) * integral(c-i*inf..c+i*inf) Gamma(s)*Gamma(a - s)/Gamma(a) * x**(-s) ds (0 < c < Re(a))` |
| 1744 | `8ccfa82e` | `Row` | `Feynman differentiation under the integral sign` | `d/dt integral(a(t)..b(t)) f(x, t) dx = f(b, t)*b'(t) - f(a, t)*a'(t) + integral(a(t)..b(t)) (df/dt)(x, t) dx` |
| 1745 | `308540c1` | `Row` | `Feynman trick example 1` | `I(t) = integral(0..inf) e**(-x**2)*cos(t*x) dx: I'(t) = -(t/2)*I(t), I(0) = sqrt(pi)/2, hence I(t) = (sqrt(pi)/2)*e**(-t**2/4)` |
| 1746 | `2d853c08` | `Row` | `Feynman trick example 2` | `I(t) = integral(0..inf) sin(x)/x * e**(-t*x) dx: I'(t) = -1/(1 + t**2), I(inf) = 0, hence I(t) = pi/2 - atan(t) and I(0) = pi/2` |
| 1747 | `2e853d9b` | `Row` | `Feynman trick example 3` | `I(t) = integral(0..1) (x**t - 1)/ln(x) dx: I'(t) = 1/(t + 1), I(0) = 0, hence I(t) = ln(1 + t) (t > -1)` |
| 1748 | `3385457a` | `Row` | `Feynman trick example 4` | `I(t) = integral(0..pi/2) ln(1 + t*cos(x))/cos(x) dx: I'(t) = integral dx/(1 + t*cos x) = acos(t)/sqrt(1 - t**2), so I(t) = pi**2/8 - acos(t)**2/2` |
| 1749 | `bbb6bfd6` | `Row` | `Leibniz rule validity` | `differentiation under the integral sign is valid if f and df/dt are continuous, or dominated by an integrable g(x) uniformly in t (dominated convergence)` |
| 1750 | `3a22a722` | `Row` | `Laplace's integral for Legendre` | `P_n(x) = (1/pi) * integral(0..pi) (x + sqrt(x**2 - 1)*cos(t))**n dt (n = 0, 1, 2, ...; x complex off [-1, 1])` |
| 1751 | `1360702f` | `Row` | `Schlafli integral for P_n` | `P_n(z) = (1/(2*pi*i)) * oint (t**2 - 1)**n/(2**n*(t - z)**(n+1)) dt (contour around z)` |
| 1752 | `cd8af10d` | `Row` | `Poisson integral for Bessel` | `J_nu(x) = (x/2)**nu/(sqrt(pi)*Gamma(nu + 1/2)) * integral(-1..1) (1 - t**2)**(nu - 1/2)*e**(i*x*t) dt (Re(nu) > -1/2)` |
| 1753 | `00c95f86` | `Row` | `Bessel integral (integer order)` | `J_n(x) = (1/pi) * integral(0..pi) cos(n*t - x*sin(t)) dt (n integer)` |
| 1754 | `1f1d1e0a` | `Row` | `Jacobi-Anger expansion` | `e**(i*x*sin(t)) = sum_(n=-inf..inf) J_n(x)*e**(i*n*t)` |
| 1755 | `79c3e931` | `Row` | `Sonine-Gegenbauer / Weber` | `integral(0..inf) e**(-a**2*x**2)*J_nu(b*x)*x**(nu+1) dx = b**nu/(2*a**2)**(nu+1) * e**(-b**2/(4*a**2)) (a > 0, Re(nu) > -1)` |
| 1756 | `142062fa` | `Row` | `Weber exponential-Bessel integral` | `integral(0..inf) e**(-a*x)*J_0(b*x) dx = 1/sqrt(a**2 + b**2) (a > 0, b real)` |
| 1757 | `f6b77274` | `Row` | `Laplace transform of J_nu` | `integral(0..inf) e**(-a*x)*J_nu(b*x) dx = b**(-nu)*(sqrt(a**2 + b**2) - a)**nu/sqrt(a**2 + b**2) (a > 0, b > 0, Re(nu) > -1)` |
| 1758 | `13518c68` | `Row` | `Sonine first finite integral` | `integral(0..pi/2) J_mu(z*sin(t))*sin(t)**(mu+1)*cos(t)**(2*nu+1) dt = 2**nu*Gamma(nu + 1)*z**(-nu-1)*J_(mu+nu+1)(z) (Re(mu) > -1, Re(nu) > -1)` |
| 1759 | `df380b96` | `Row` | `Weber-Schafheitlin discontinuous integral (a > b > 0)` | `integral(0..inf) J_mu(a*t)*J_nu(b*t)*t**(-lambda) dt = b**nu*Gamma((mu + nu - lambda + 1)/2)/(2**lambda*a**(nu - lambda + 1)*Gamma((mu - nu + lambda + 1)/2)*Gamma(nu + 1)) * 2F1((nu + mu - lambda + 1)/2, (nu - mu - lambda + 1)/2; nu + 1; b**2/a**2) (Re(mu + nu + 1) > Re(lambda) > -1; the case a < b follows by swapping (mu, a) with (nu, b))` |
| 1760 | `31aa53f4` | `Row` | `Weber-Schafheitlin, lambda = 1 case` | `integral(0..inf) J_nu(a*t)*J_nu(b*t)/t dt = 1/(2*nu) * (b/a)**nu for 0 < b < a, 1/(2*nu)*(a/b)**nu for 0 < a < b, 1/(2*nu) for a = b (Re(nu) > 0)` |
| 1761 | `e2b418c5` | `Row` | `Hankel's repeated integral (orthogonality of Bessel)` | `integral(0..inf) x*J_nu(a*x)*J_nu(b*x) dx = delta(a - b)/a (a, b > 0, Re(nu) > -1/2, delta Dirac)` |
| 1762 | `fdd1ab7f` | `Row` | `Mehler-Dirichlet formula` | `P_n(cos(theta)) = (sqrt(2)/pi) * integral(0..theta) cos((n + 1/2)*phi)/sqrt(cos(phi) - cos(theta)) dphi (0 < theta < pi)` |
| 1763 | `7c3dcccb` | `Row` | `Mehler-Dirichlet, second form` | `P_n(cos(theta)) = (sqrt(2)/pi) * integral(theta..pi) sin((n + 1/2)*phi)/sqrt(cos(theta) - cos(phi)) dphi (0 < theta < pi)` |
| 1764 | `09360332` | `Row` | `Mehler-Fock transform` | `f(x) = integral(0..inf) tau*tanh(pi*tau)*P_(-1/2+i*tau)(x)*F(tau) dtau, F(tau) = integral(1..inf) f(x)*P_(-1/2+i*tau)(x) dx (conical functions)` |
| 1765 | `55ae4e6d` | `Row` | `Mehler formula for Hermite` | `sum_(n>=0) H_n(x)*H_n(y)*(w/2)**n/n! = (1 - w**2)**(-1/2) * exp((2*x*y*w - (x**2 + y**2)*w**2)/(1 - w**2)) (\|w\| < 1)` |
| 1766 | `41238be6` | `Row` | `Hardy-Hille formula (Laguerre)` | `sum_(n>=0) n!/Gamma(n + alpha + 1) * L_n^(alpha)(x)*L_n^(alpha)(y)*w**n = (x*y*w)**(-alpha/2)/(1 - w) * exp(-(x + y)*w/(1 - w)) * I_alpha(2*sqrt(x*y*w)/(1 - w)) (\|w\| < 1, alpha > -1)` |


#### P07.C08 Orthogonality, Normalization and Weighted Integrals of Special Functions (extension)  (leaves 1767..1820, 54 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Verified normalization integrals (n fixed numerically in the integrand)** | |
| 1767 | `9453799d` | `Row` | `integral(0..1) atan(sqrt(x**2 + 2))/((x**2 + 1)*sqrt(x**2 + 2)) (Ahmed's integral)` | `5*pi**2/96` |
| 1768 | `5f66a528` | `Row` | `integral(-1..1) LegendreP(3, x)**2 (integral P_n**2 = 2/(2n+1), n = 3)` | `2/7` |
| 1769 | `52029845` | `Row` | `integral(-1..1) LegendreP(2, x)*LegendreP(4, x) (orthogonality of Legendre polynomials)` | `0` |
| 1770 | `2bb4f940` | `Row` | `integral(-1..1) LegendreP(4, x)**2 (n = 4)` | `2/9` |
| 1771 | `deeb6edd` | `Row` | `integral(-1..1) x*LegendreP(3, x)*LegendreP(4, x) (recurrence: x*P_n = ((n+1)*P_(n+1) + n*P_(n-1))/(2n+1), integral = 2*(n+1)/((2n+1)*(2n+3)) for n = 3)` | `8/63` |
| 1772 | `1bef109d` | `Row` | `integral(-1..1) x**2*LegendreP(2, x) (moment of P_2)` | `4/15` |
| 1773 | `fd6faf11` | `Row` | `integral(-1..1) (1 - x**2)*LegendreP(3, x)**2 (integral(1 - x**2)*P_n**2 = 4*(n**2 + n - 1)/((2n-1)*(2n+1)*(2n+3)), here n = 3)` | `44/315` |
| 1774 | `3672b26f` | `Row` | `integral(-inf..inf) HermiteH(3, x)**2*e**(-x**2) (integral H_n**2*e**(-x**2) = 2**n*n!*sqrt(pi), n = 3)` | `2**3*fact(3)*sqrt(pi)` |
| 1775 | `e4982690` | `Row` | `integral(-inf..inf) HermiteH(2, x)*HermiteH(4, x)*e**(-x**2) (orthogonality of Hermite polynomials (physicists))` | `0` |
| 1776 | `73f00fa2` | `Row` | `integral(-inf..inf) x*HermiteH(3, x)*HermiteH(4, x)*e**(-x**2) (from x*H_n = H_(n+1)/2 + n*H_(n-1))` | `2**4*fact(4)*sqrt(pi)/2` |
| 1777 | `c113d25c` | `Row` | `integral(0..inf) LaguerreL(3, x)**2*e**(-x) (Laguerre normalization, n = 3)` | `1` |
| 1778 | `1974f804` | `Row` | `integral(0..inf) LaguerreL(2, x)*LaguerreL(4, x)*e**(-x)` | `0` |
| 1779 | `86b266c8` | `Row` | `integral(0..inf) x*LaguerreL(3, x)**2*e**(-x) (integral x*L_n**2*e**(-x) = 2n + 1 for n = 3)` | `7` |
| 1780 | `f3234db1` | `Row` | `integral(-1..1) ChebyshevT(3, x)**2/sqrt(1 - x**2) (Chebyshev T_n: pi/2 (n >= 1), pi (n = 0))` | `pi/2` |
| 1781 | `95e86198` | `Row` | `integral(-1..1) ChebyshevT(2, x)*ChebyshevT(5, x)/sqrt(1 - x**2)` | `0` |
| 1782 | `f06cb015` | `Row` | `integral(-1..1) ChebyshevU(3, x)**2*sqrt(1 - x**2) (Chebyshev U_n normalization)` | `pi/2` |
| 1783 | `e6b37a53` | `Row` | `integral(-1..1) ChebyshevT(4, x)/sqrt(1 - x**2)` | `0` |
| 1784 | `6a44cc17` | `Row` | `integral(-1..1) x**2/sqrt(1 - x**2)` | `pi/2` |
| 1785 | `bb5bf711` | `Row` | `integral(-1..1) x**4/sqrt(1 - x**2)` | `3*pi/8` |
| 1786 | `f87ffb4e` | `Row` | `integral(-1..1) sqrt(1 - x**2)` | `pi/2` |
| 1787 | `a7cf4f37` | `Row` | `integral(-1..1) (1 - x**2)**(3/2)` | `3*pi/8` |
| 1788 | `fe245bc6` | `Row` | `integral(-1..1) (1 - x**2)**(n - 1/2) (n > -1/2, here n = 3)` | `sqrt(pi)*Gamma(n + 1/2)/Gamma(n + 1)` |
| 1789 | `c05023dd` | `Row` | `integral(-1..1) (1 - x)**a * (1 + x)**b (a, b > -1 (Jacobi weight total mass))` | `2**(a + b + 1)*Beta(a + 1, b + 1)` |
| 1790 | `8919553a` | `Row` | `integral(-1..1) (1 - x**2)**(a - 1/2) (a > -1/2 (Gegenbauer weight total mass))` | `sqrt(pi)*Gamma(a + 1/2)/Gamma(a + 1)` |
| 1791 | `72c74246` | `Row` | `integral(0..inf) BesselJ(0, x)*e**(-a*x) (a > 0, Bessel J_0 (b = 1))` | `1/sqrt(a**2 + 1)` |
| 1792 | `a312ef7e` | `Row` | `integral(0..40) BesselJ(1, x) (integral(0..X) J_1 = 1 - J_0(X), here X = 40)` | `1 - BesselJ(0, 40)` |
| 1793 | `df6de0db` | `Row` | `integral(0..5) BesselJ(0, x)*x (integral(0..X) x*J_0 = X*J_1(X))` | `5*BesselJ(1, 5)` |
| 1794 | `4df8e391` | `Row` | `integral(0..4) x*BesselJ(2, x)**2 (integral(0..X) x*J_nu**2 = (X**2/2)*(J_nu**2 - J_(nu-1)*J_(nu+1)), nu = 2, X = 4)` | `8*(BesselJ(2, 4)**2 - BesselJ(1, 4)*BesselJ(3, 4))` |
| 1795 | `e4d84e7b` | `Row` | `integral(0..3) BesselJ(0, x)**2*x (integral(0..X) x*J_0**2 = (X**2/2)*(J_0**2 + J_1**2))` | `(9/2)*(BesselJ(0, 3)**2 + BesselJ(1, 3)**2)` |
| | | | **Orthogonality and normalization relations (general n, m)** | |
| 1796 | `37bb18da` | `Row` | `Legendre P_n` | `integral(-1..1) P_m(x)*P_n(x) dx = 2/(2*n + 1) * delta_mn; integral(-1..1) x*P_n*P_(n+1) dx = 2*(n+1)/((2n+1)*(2n+3))` |
| 1797 | `f43fd8d7` | `Row` | `Associated Legendre P_l^m` | `integral(-1..1) P_l^m(x)*P_k^m(x) dx = 2*(l + m)!/((2*l + 1)*(l - m)!) * delta_lk` |
| 1798 | `1211e9cc` | `Row` | `Spherical harmonics` | `integral(0..2*pi) integral(0..pi) conj(Y_l^m(theta, phi))*Y_(l')^(m')(theta, phi)*sin(theta) dtheta dphi = delta_(l l')*delta_(m m')` |
| 1799 | `c438af6a` | `Row` | `Hermite H_n (physicists)` | `integral(-inf..inf) H_m(x)*H_n(x)*e**(-x**2) dx = sqrt(pi)*2**n*n! * delta_mn` |
| 1800 | `bb6019c0` | `Row` | `Hermite He_n (probabilists)` | `integral(-inf..inf) He_m(x)*He_n(x)*e**(-x**2/2) dx = sqrt(2*pi)*n! * delta_mn` |
| 1801 | `66e129b2` | `Row` | `Hermite functions` | `integral(-inf..inf) psi_m(x)*psi_n(x) dx = delta_mn for psi_n(x) = (2**n*n!*sqrt(pi))**(-1/2)*H_n(x)*e**(-x**2/2) (harmonic oscillator eigenfunctions)` |
| 1802 | `7f4d4ae5` | `Row` | `Laguerre L_n` | `integral(0..inf) L_m(x)*L_n(x)*e**(-x) dx = delta_mn` |
| 1803 | `abaf799c` | `Row` | `Generalized Laguerre L_n^(alpha)` | `integral(0..inf) x**alpha*e**(-x)*L_m^(alpha)(x)*L_n^(alpha)(x) dx = Gamma(n + alpha + 1)/n! * delta_mn (alpha > -1)` |
| 1804 | `621da673` | `Row` | `Hydrogen radial normalization` | `integral(0..inf) r**2*R_(nl)(r)**2 dr = 1 with R_(nl) ~ (2r/(n*a0))**l*e**(-r/(n*a0))*L_(n-l-1)^(2l+1)(2r/(n*a0)), using integral x**(2l+2)*e**(-x)*(L_(n-l-1)^(2l+1))**2 dx = 2n*(n+l)!/(n-l-1)!` |
| 1805 | `27cc3681` | `Row` | `Chebyshev T_n` | `integral(-1..1) T_m*T_n/sqrt(1 - x**2) dx = pi if m = n = 0; pi/2 if m = n >= 1; 0 if m != n` |
| 1806 | `7255d346` | `Row` | `Chebyshev U_n` | `integral(-1..1) U_m*U_n*sqrt(1 - x**2) dx = (pi/2)*delta_mn` |
| 1807 | `a22a8325` | `Row` | `Chebyshev of third and fourth kind` | `integral(-1..1) V_m*V_n*sqrt((1 + x)/(1 - x)) dx = pi*delta_mn; integral(-1..1) W_m*W_n*sqrt((1 - x)/(1 + x)) dx = pi*delta_mn` |
| 1808 | `a65cc057` | `Row` | `Jacobi P_n^(alpha, beta)` | `integral(-1..1) (1 - x)**alpha*(1 + x)**beta*P_m^(alpha, beta)*P_n^(alpha, beta) dx = 2**(alpha + beta + 1)*Gamma(n + alpha + 1)*Gamma(n + beta + 1)/((2*n + alpha + beta + 1)*n!*Gamma(n + alpha + beta + 1)) * delta_mn (alpha, beta > -1)` |
| 1809 | `54705074` | `Row` | `Gegenbauer C_n^(lambda)` | `integral(-1..1) (1 - x**2)**(lambda - 1/2)*C_m^(lambda)*C_n^(lambda) dx = pi*2**(1 - 2*lambda)*Gamma(n + 2*lambda)/(n!*(n + lambda)*Gamma(lambda)**2) * delta_mn (lambda > -1/2, lambda != 0)` |
| 1810 | `d684a9ee` | `Row` | `Bessel J_nu orthogonality (Fourier-Bessel)` | `integral(0..1) x*J_nu(j_(nu,k)*x)*J_nu(j_(nu,l)*x) dx = (1/2)*J_(nu+1)(j_(nu,k))**2 * delta_kl (j_(nu,k) the k-th positive zero of J_nu, nu > -1)` |
| 1811 | `de665dff` | `Row` | `Lommel integral` | `integral x*J_nu(a*x)*J_nu(b*x) dx = x*(b*J_nu(a*x)*J_(nu-1)(b*x) - a*J_(nu-1)(a*x)*J_nu(b*x))/(a**2 - b**2) (a != b)` |
| 1812 | `c7fd7abe` | `Row` | `Lommel integral (a = b)` | `integral x*J_nu(a*x)**2 dx = (x**2/2)*(J_nu(a*x)**2 - J_(nu-1)(a*x)*J_(nu+1)(a*x))` |
| 1813 | `c8681226` | `Row` | `Trigonometric system` | `integral(-pi..pi) cos(m*x)*cos(n*x) dx = pi*delta_mn (m, n >= 1), 2*pi for m = n = 0; integral(-pi..pi) sin(m*x)*sin(n*x) dx = pi*delta_mn; integral(-pi..pi) sin(m*x)*cos(n*x) dx = 0` |
| 1814 | `7efde55b` | `Row` | `Complex exponentials` | `integral(0..2*pi) e**(i*m*x)*e**(-i*n*x) dx = 2*pi*delta_mn` |
| 1815 | `663fa5dd` | `Row` | `Walsh and Haar systems` | `integral(0..1) w_m(x)*w_n(x) dx = delta_mn (Walsh), Haar functions h_(j,k) orthonormal on [0, 1]` |
| 1816 | `4eb8025e` | `Row` | `Zernike polynomials` | `integral(0..2*pi) integral(0..1) Z_n^m*Z_(n')^(m') rho drho dphi = pi*(1 + delta_(m0))/(2*(n + 1)) * delta_(nn')*delta_(mm') (unit disk; with normalization R_n^m(1) = 1)` |
| 1817 | `9b9e4ae5` | `Row` | `Sturm-Liouville orthogonality` | `integral(a..b) w(x)*y_m(x)*y_n(x) dx = 0 for distinct eigenvalues of -(p*y')' + q*y = lambda*w*y with self-adjoint boundary conditions` |
| 1818 | `0fc3666c` | `Row` | `Rodrigues formula (Legendre)` | `P_n(x) = (1/(2**n*n!)) * d**n/dx**n (x**2 - 1)**n` |
| 1819 | `67d2067a` | `Row` | `Rodrigues formulas (Hermite, Laguerre)` | `H_n(x) = (-1)**n*e**(x**2)*d**n/dx**n e**(-x**2); L_n(x) = (e**x/n!)*d**n/dx**n (x**n*e**(-x))` |
| 1820 | `5f85637e` | `Row` | `Generating functions` | `sum P_n(x)*t**n = (1 - 2*x*t + t**2)**(-1/2); sum H_n(x)*t**n/n! = e**(2*x*t - t**2); sum L_n(x)*t**n = e**(-x*t/(1 - t))/(1 - t); sum T_n(x)*t**n = (1 - x*t)/(1 - 2*x*t + t**2)` |


#### P07.C09 Elliptic Integrals, AGM, Selberg, Mehta, Dixon-Anderson and Barnes Lemmas (extension)  (leaves 1821..1869, 49 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Complete elliptic integrals (parameter m = k**2; K(m) = integral(0..pi/2) dt/sqrt(1 - m*sin(t)**2), E(m) = integral(0..pi/2) sqrt(1 - m*sin(t)**2) dt)** | |
| 1821 | `b194ab2d` | `Row` | `integral(0..pi/2) 1/sqrt(1 - m*sin(x)**2) (0 <= m < 1)` | `K(m)` |
| 1822 | `18901338` | `Row` | `integral(0..pi/2) sqrt(1 - m*sin(x)**2) (0 <= m <= 1)` | `Ecomp(m)` |
| 1823 | `f153967c` | `Row` | `integral(0..1) 1/sqrt((1 - x**2)*(1 - m*x**2)) (0 <= m < 1 (Legendre form))` | `K(m)` |
| 1824 | `0488597b` | `Row` | `integral(0..1) sqrt((1 - m*x**2)/(1 - x**2)) (0 <= m <= 1)` | `Ecomp(m)` |
| 1825 | `dc88d173` | `Row` | `integral(0..1) 1/sqrt(1 - x**4) (lemniscate constant: = Gamma(1/4)**2/(4*sqrt(2*pi)))` | `K(1/2)/sqrt(2)` |
| 1826 | `b14df2d4` | `Row` | `integral(0..pi/2) 1/sqrt(a**2*cos(x)**2 + b**2*sin(x)**2) (a, b > 0 (Gauss))` | `pi/(2*AGM(a, b))` |
| 1827 | `ef5884d1` | `Row` | `integral(0..inf) 1/sqrt((x**2 + a**2)*(x**2 + b**2)) (a, b > 0 (Gauss, second form))` | `pi/(2*AGM(a, b))` |
| 1828 | `6808f98b` | `Row` | `integral(-inf..inf) 1/sqrt((a**2 + x**2)*(b**2 + x**2)) (a, b > 0)` | `pi/AGM(a, b)` |
| 1829 | `ac50065f` | `Row` | `integral(0..1) K(x**2) (integral(0..1) K(k) dk = 2*G (G = Catalan))` | `2*G` |
| 1830 | `537f452a` | `Row` | `integral(0..1) Ecomp(x**2) (integral(0..1) E(k) dk = 1/2 + G)` | `1/2 + G` |
| 1831 | `b6c09bf1` | `Row` | `integral(0..1) x*K(x**2) (integral(0..1) k*K(k) dk = 1)` | `1` |
| 1832 | `4bcf7c57` | `Row` | `integral(0..1) x*Ecomp(x**2) (integral(0..1) k*E(k) dk = 2/3)` | `2/3` |
| 1833 | `dfc1642b` | `Row` | `integral(0..1) K(x**2)/(1 + x) (integral(0..1) K(k)/(1 + k) dk)` | `pi**2/8` |
| 1834 | `1a618404` | `Row` | `integral(0..1) pi/(2*AGM(1, x)) (integral(0..1) K'(k) dk with K'(k) = K(sqrt(1 - k**2)) = pi/(2*AGM(1, k)))` | `pi**2/4` |
| 1835 | `1f173d06` | `Row` | `Elliptic K, E as series` | `K(m) = (pi/2) * sum_(n>=0) (binom(2n,n)/4**n)**2 * m**n; E(m) = (pi/2) * sum_(n>=0) (binom(2n,n)/4**n)**2 * m**n/(1 - 2n) (\|m\| < 1)` |
| 1836 | `daa5c680` | `Row` | `Elliptic K, E special values` | `K(0) = E(0) = pi/2; K(1/2) = Gamma(1/4)**2/(4*sqrt(pi)) = 1.8540746773; E(1/2) = pi**(3/2)/Gamma(1/4)**2 + Gamma(1/4)**2/(8*sqrt(pi)) = 1.3506438810 (m = k**2 = 1/2)` |
| 1837 | `8c976341` | `Row` | `Legendre relation` | `E(m)*K(1 - m) + E(1 - m)*K(m) - K(m)*K(1 - m) = pi/2 (0 < m < 1)` |
| 1838 | `3637358b` | `Row` | `Landen / AGM relation` | `K(m) = pi/(2*AGM(1, sqrt(1 - m))); E(m) = K(m)*(1 - sum_(n>=0) 2**(n-1)*c_n**2) with c_0**2 = m, c_(n+1) = (a_n - b_n)/2` |
| 1839 | `77eb8c30` | `Row` | `Gauss constant and lemniscate` | `1/AGM(1, sqrt(2)) = 0.8346268... (Gauss constant G_c = varpi/pi), varpi = 2*integral(0..1) dt/sqrt(1 - t**4) = 2.6220575543` |
| 1840 | `d9df929d` | `Row` | `AGM definition` | `a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n), AGM(a, b) = lim a_n = lim b_n; quadratic convergence; AGM(a, b) = pi/(2 * integral(0..pi/2) dt/sqrt(a**2*cos(t)**2 + b**2*sin(t)**2))` |
| 1841 | `4796908c` | `Row` | `AGM and logarithm (Gauss-Brent-Salamin)` | `pi/(2*AGM(1, 4/s)) = ln(s) + O(s**(-2)*ln(s)) as s -> inf; ln(s) is computed by choosing s*2**m large and subtracting m*ln(2)` |
| 1842 | `e671ed7f` | `Row` | `Gauss-Legendre-Salamin pi algorithm` | `a_0 = 1, b_0 = 1/sqrt(2), t_0 = 1/4, p_0 = 1; a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n), t_(n+1) = t_n - p_n*(a_n - a_(n+1))**2, p_(n+1) = 2*p_n; pi ~ (a_(n+1) + b_(n+1))**2/(4*t_(n+1))` |
| 1843 | `b4378284` | `Row` | `Perimeter of an ellipse` | `P = 4*a*E(e**2), e = sqrt(1 - b**2/a**2) (semi-axes a >= b); Ramanujan approx P ~ pi*(3*(a + b) - sqrt((3*a + b)*(a + 3*b)))` |
| 1844 | `1be9f37e` | `Row` | `Period of the pendulum` | `T = 4*sqrt(L/g)*K(sin(theta0/2)**2) (amplitude theta0, m = sin(theta0/2)**2); small-amplitude T ~ 2*pi*sqrt(L/g)*(1 + theta0**2/16 + ...)` |
| 1845 | `85be64c7` | `Row` | `Addition theorem for sn` | `sn(u + v) = (sn(u)*cn(v)*dn(v) + sn(v)*cn(u)*dn(u))/(1 - m*sn(u)**2*sn(v)**2), hence F(phi1 \| m) + F(phi2 \| m) = F(phi3 \| m) with phi3 = am(u + v) (Euler addition theorem)` |
| 1846 | `1f90f888` | `Row` | `Jacobi elliptic functions from F` | `u = F(phi \| m) = integral(0..phi) dt/sqrt(1 - m*sin(t)**2); sn(u) = sin(phi), cn(u) = cos(phi), dn(u) = sqrt(1 - m*sin(phi)**2)` |
| 1847 | `33caa35f` | `Row` | `Jacobi sn period` | `sn(u + 4*K) = sn(u), cn(u + 4*K) = cn(u), dn(u + 2*K) = dn(u), sn(u + 2*i*K') = sn(u) (K = K(m), K' = K(1 - m))` |
| 1848 | `97d61163` | `Row` | `Complete elliptic integral of the third kind` | `Pi(n \| m) = integral(0..pi/2) dt/((1 - n*sin(t)**2)*sqrt(1 - m*sin(t)**2)) (n < 1); Pi(0 \| m) = K(m), Pi(m \| m) = E(m)/(1 - m)` |
| 1849 | `d98706cd` | `Row` | `Heuman Lambda and Jacobi Zeta` | `Z(phi \| m) = E(phi \| m) - (E(m)/K(m))*F(phi \| m); Z is odd and has period pi; Lambda_0(phi \| m) = (2/pi)*(K(m)*E(phi \| 1 - m) - (K(m) - E(m))*F(phi \| 1 - m))` |
| 1850 | `d851f889` | `Row` | `Derivatives of K and E` | `dK/dm = (E(m) - (1 - m)*K(m))/(2*m*(1 - m)); dE/dm = (E(m) - K(m))/(2*m)` |
| 1851 | `8e139927` | `Row` | `Elliptic integral hypergeometric forms` | `K(m) = (pi/2)*2F1(1/2, 1/2; 1; m); E(m) = (pi/2)*2F1(-1/2, 1/2; 1; m)` |
| 1852 | `7ae26634` | `Row` | `Nome and theta functions` | `q = e**(-pi*K(1-m)/K(m)); K(m) = (pi/2)*theta_3(0, q)**2; sqrt(m) = theta_2(0, q)**2/theta_3(0, q)**2` |
| | | | **Selberg, Mehta, Dixon-Anderson, Aomoto and Barnes** | |
| 1853 | `39ce3755` | `Row` | `Selberg integral` | `S_n(alpha, beta, gamma) = integral over [0,1]**n of prod_i x_i**(alpha-1)*(1 - x_i)**(beta-1) * prod_(i<j) \|x_i - x_j\|**(2*gamma) dx = prod_(j=0..n-1) Gamma(alpha + j*gamma)*Gamma(beta + j*gamma)*Gamma(1 + (j+1)*gamma)/(Gamma(alpha + beta + (n + j - 1)*gamma)*Gamma(1 + gamma)) (Re(alpha) > 0, Re(beta) > 0, Re(gamma) > -min(1/n, Re(alpha)/(n-1), Re(beta)/(n-1)))` |
| 1854 | `e28f7885` | `Row` | `Selberg integral, n = 1` | `S_1(alpha, beta, gamma) = Gamma(alpha)*Gamma(beta)/Gamma(alpha + beta) = B(alpha, beta)` |
| 1855 | `df8f73cc` | `Row` | `Selberg integral, n = 2` | `S_2(alpha, beta, gamma) = Gamma(alpha)*Gamma(beta)*Gamma(alpha + gamma)*Gamma(beta + gamma)*Gamma(1 + gamma)*Gamma(1 + 2*gamma)/(Gamma(alpha + beta + gamma)*Gamma(alpha + beta + 2*gamma)*Gamma(1 + gamma)**2)` |
| 1856 | `e0312464` | `Row` | `Aomoto integral` | `integral over [0,1]**n of prod_(i=1..k) x_i * (Selberg integrand) dx = S_n(alpha, beta, gamma) * prod_(j=1..k) (alpha + (n - j)*gamma)/(alpha + beta + (2*n - j - 1)*gamma)` |
| 1857 | `bca2e833` | `Row` | `Mehta integral (Gaussian Selberg limit)` | `(2*pi)**(-n/2) * integral over R**n of prod_(i<j) \|x_i - x_j\|**(2*gamma) * e**(-sum_i x_i**2/2) dx = prod_(j=1..n) Gamma(1 + j*gamma)/Gamma(1 + gamma)` |
| 1858 | `486de3d9` | `Row` | `Mehta integral, GOE/GUE/GSE` | `gamma = 1/2, 1, 2 give the normalization of the joint eigenvalue densities of GOE, GUE, GSE: Z_n(gamma) = (2*pi)**(n/2) * prod_(j=1..n) Gamma(1 + j*gamma)/Gamma(1 + gamma)` |
| 1859 | `1826e9e7` | `Row` | `Laguerre-Selberg integral` | `integral over [0,inf)**n of prod_i x_i**(alpha-1)*e**(-x_i) * prod_(i<j) \|x_i - x_j\|**(2*gamma) dx = prod_(j=0..n-1) Gamma(alpha + j*gamma)*Gamma(1 + (j+1)*gamma)/Gamma(1 + gamma)` |
| 1860 | `55d5c2f4` | `Row` | `Dyson circular integral (constant term identity)` | `(1/(2*pi)**n) * integral over [0,2*pi]**n of prod_(i<j) \|e**(i*t_i) - e**(i*t_j)\|**(2*gamma) dt = Gamma(1 + n*gamma)/Gamma(1 + gamma)**n (Dyson's constant term identity, CUE: gamma = 1 gives n!)` |
| 1861 | `8c7fbc18` | `Row` | `Dixon-Anderson integral` | `for a_1 < ... < a_n and interlacing t_1, ..., t_(n-1) (a_i < t_i < a_(i+1)): integral prod_(i<j) \|t_i - t_j\| * prod_(i,j) \|t_i - a_j\|**(s_j - 1) dt = prod_j Gamma(s_j)/Gamma(sum_j s_j) * prod_(i<j) (a_j - a_i)**(s_i + s_j - 1) (s_j > 0)` |
| 1862 | `8461b21e` | `Row` | `Barnes first lemma` | `(1/(2*pi*i)) * integral(-i*inf..i*inf) Gamma(a + s)*Gamma(b + s)*Gamma(c - s)*Gamma(d - s) ds = Gamma(a + c)*Gamma(a + d)*Gamma(b + c)*Gamma(b + d)/Gamma(a + b + c + d) (contour separates the poles of Gamma(a+s)Gamma(b+s) from those of Gamma(c-s)Gamma(d-s))` |
| 1863 | `8116a6e8` | `Row` | `Barnes second lemma` | `(1/(2*pi*i)) * integral Gamma(a + s)*Gamma(b + s)*Gamma(c + s)*Gamma(d - s)*Gamma(e - s)/Gamma(a + b + c + d + e + s) ds = Gamma(a + d)*Gamma(a + e)*Gamma(b + d)*Gamma(b + e)*Gamma(c + d)*Gamma(c + e)/(Gamma(a + b + d + e)*Gamma(a + c + d + e)*Gamma(b + c + d + e))` |
| 1864 | `1e0f4021` | `Row` | `de Branges-Wilson integral` | `(1/(4*pi)) * integral(-inf..inf) \|Gamma(a + i*x)*Gamma(b + i*x)*Gamma(c + i*x)*Gamma(d + i*x)/Gamma(2*i*x)\|**2 dx = Gamma(a + b)*Gamma(a + c)*Gamma(a + d)*Gamma(b + c)*Gamma(b + d)*Gamma(c + d)/Gamma(a + b + c + d) (Re of a, b, c, d > 0)` |
| 1865 | `22f1540e` | `Row` | `Ramanujan beta integral` | `integral(-inf..inf) dx/(Gamma(a + x)*Gamma(b + x)*Gamma(c - x)*Gamma(d - x)) = Gamma(a + b + c + d - 3)/(Gamma(a + c - 1)*Gamma(a + d - 1)*Gamma(b + c - 1)*Gamma(b + d - 1)) (Re(a + b + c + d) > 3)` |
| 1866 | `e400655e` | `Row` | `Dirichlet integral (simplex)` | `integral over {x_i >= 0, sum x_i <= 1} of prod_i x_i**(a_i - 1) dx = prod_i Gamma(a_i)/Gamma(1 + sum_i a_i)` |
| 1867 | `6f090a60` | `Row` | `integral(-inf..inf) 1/(Gamma(2 + x)*Gamma(2 + x)*Gamma(2 - x)*Gamma(2 - x)) (Ramanujan beta integral with a = b = c = d = 2)` | `Gamma(5)/(Gamma(3)**4)` |
| 1868 | `628961a1` | `Row` | `integral(-inf..inf) (1 if x == 0 else (pi*x/sinh(pi*x))**2)/(2*pi) (Barnes first lemma with a = b = c = d = 1 (integrand is the value at x = 0: 1/(2*pi)))` | `1/6` |
| 1869 | `b2a93f95` | `Row` | `Selberg S_2(alpha, beta, gamma) at alpha = 3/2, beta = 2, gamma = 1 (numerical check of the n = 2 formula)` | `S_2 = Gamma(alpha)*Gamma(beta)*Gamma(alpha + gamma)*Gamma(beta + gamma)*Gamma(1 + 2*gamma)/(Gamma(alpha + beta + gamma)*Gamma(alpha + beta + 2*gamma)*Gamma(1 + gamma))` |


#### P07.C10 Contour-Derived Integrals, Cauchy Principal Values and Hadamard Finite Parts (extension)  (leaves 1870..1933, 64 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Residue-theorem evaluations (checked numerically where absolutely convergent)** | |
| 1870 | `e8792145` | `Row` | `integral(-inf..inf) 1/(x**2 + a**2) (a > 0 (residue at i*a))` | `pi/a` |
| 1871 | `3b2eadc4` | `Row` | `integral(-inf..inf) 1/(x**2 + a**2)**2 (a > 0)` | `pi/(2*a**3)` |
| 1872 | `d8374c78` | `Row` | `integral(-inf..inf) 1/(x**4 + 1)` | `pi/sqrt(2)` |
| 1873 | `9d8a7716` | `Row` | `integral(-inf..inf) 1/(x**4 + a**4) (a > 0)` | `pi/(sqrt(2)*a**3)` |
| 1874 | `0e28199a` | `Row` | `integral(-inf..inf) 1/(x**6 + 1)` | `2*pi/3` |
| 1875 | `b59a7d13` | `Row` | `integral(-inf..inf) 1/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0)` | `pi/(a*b*(a + b))` |
| 1876 | `a63db1ea` | `Row` | `integral(-inf..inf) x**2/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0)` | `pi/(a + b)` |
| 1877 | `2c861559` | `Row` | `integral(-inf..inf) 1/(x**2 + 2*x*cos(t) + 1) (0 < t < pi)` | `pi/sin(t)` |
| 1878 | `9449e886` | `Row` | `integral(-inf..inf) 1/(x**2 - 2*x + 5) (poles at 1 +- 2i)` | `pi/2` |
| 1879 | `3ad32fa8` | `Row` | `integral(-inf..inf) cos(k*x)/(x**2 + a**2) dx` | `pi*e**(-k*a)/a (a > 0, k real, conditionally evaluated by closing the contour in the upper half-plane for k >= 0)` |
| 1880 | `776e6721` | `Row` | `integral(-inf..inf) cos(x)/(x**4 + 1)` | `(pi/sqrt(2))*e**(-1/sqrt(2))*(cos(1/sqrt(2)) + sin(1/sqrt(2)))` |
| 1881 | `edcb27b1` | `Row` | `integral(-inf..inf) x*sin(k*x)/(x**2 + a**2) dx` | `pi*e**(-k*a) (a > 0, k > 0; conditionally convergent, equals -d/dk of the cosine formula)` |
| 1882 | `7be64ac5` | `Row` | `integral(-inf..inf) 1/cosh(x)` | `pi` |
| 1883 | `311a6c55` | `Row` | `integral(-inf..inf) cos(k*x)/cosh(x) (k real)` | `pi/cosh(pi*k/2)` |
| 1884 | `8aa5bb8a` | `Row` | `integral(-inf..inf) cos(k*x)/cosh(x)**2 (k real, k != 0)` | `pi*k/sinh(pi*k/2)` |
| 1885 | `cbdb7bff` | `Row` | `integral(0..inf) sin(k*x)/sinh(x) (k real)` | `(pi/2)*tanh(pi*k/2)` |
| 1886 | `4579bef7` | `Row` | `integral(-inf..inf) cos(k*x)/(e**x + e**(-x) + 2*cos(t)) (0 < t < pi, k > 0)` | `pi*sinh(k*t)/(sin(t)*sinh(pi*k))` |
| 1887 | `35a9d5a6` | `Row` | `integral(-inf..inf) e**(a*x)/(1 + e**x) (0 < a < 1)` | `pi/sin(pi*a)` |
| 1888 | `0e0341f8` | `Row` | `integral(-inf..inf) e**(a*x)/cosh(x) (\|a\| < 1)` | `pi/cos(pi*a/2)` |
| 1889 | `a47face3` | `Row` | `integral(-inf..inf) 1 if x == 0 else x/sinh(x) (integrand equals 1 at x = 0)` | `pi**2/2` |
| | | | **Keyhole, rectangular and sector contour results** | |
| 1890 | `03290bd5` | `Row` | `Keyhole contour for x**(s-1)/(1 + x)` | `integral(0..inf) x**(s-1)/(1 + x) dx = pi/sin(pi*s) (0 < Re(s) < 1)` |
| 1891 | `b0e0e431` | `Row` | `Keyhole contour for R(x)*ln(x)` | `integral(0..inf) R(x) dx = -sum Res[R(z)*log(z)] (log branch with arg in (0, 2*pi), R rational with no poles on the positive axis and decay faster than 1/x)` |
| 1892 | `b3b8cbd8` | `Row` | `Keyhole contour for x**a/(x**2 + 1)` | `integral(0..inf) x**a/(1 + x**2) dx = pi/(2*cos(pi*a/2)) (\|a\| < 1)` |
| 1893 | `d5267c42` | `Row` | `Keyhole contour for x**a/(1 + x)**2` | `integral(0..inf) x**a/(1 + x)**2 dx = pi*a/sin(pi*a) (-1 < a < 1; value 1 at a = 0 by continuity)` |
| 1894 | `680495f5` | `Row` | `Indented contour (Dirichlet)` | `integral(-inf..inf) e**(i*x)/x dx (principal value) = i*pi, hence integral(0..inf) sin(x)/x dx = pi/2` |
| 1895 | `7d475bd7` | `Row` | `Rectangular contour (Gauss/Mordell)` | `integral(-inf..inf) e**(a*x)/cosh(pi*x) dx = 1/cos(a/2) (\|a\| < pi)` |
| 1896 | `eb94eeb8` | `Row` | `Fresnel via sector contour` | `integral(0..inf) e**(i*x**2) dx = (sqrt(pi)/2)*e**(i*pi/4)` |
| 1897 | `ec5c19d8` | `Row` | `Gaussian via contour shift` | `integral(-inf..inf) e**(-(x + i*b)**2) dx = sqrt(pi) for all real b, giving integral e**(-x**2)*cos(2*b*x) dx = sqrt(pi)*e**(-b**2)` |
| 1898 | `5f9055cf` | `Row` | `Jordan's lemma` | `if f(z) -> 0 uniformly on the upper semicircle C_R, then lim_(R->inf) integral over C_R of f(z)*e**(i*a*z) dz = 0 for a > 0` |
| 1899 | `fd16df1f` | `Row` | `Estimation lemma (ML inequality)` | `\|integral_C f(z) dz\| <= max_C \|f\| * length(C)` |
| 1900 | `4b9abb56` | `Row` | `Residue theorem` | `oint_C f(z) dz = 2*pi*i * sum_k Res(f, z_k) (z_k inside C, f meromorphic, C positively oriented simple closed)` |
| 1901 | `1e42ab5a` | `Row` | `Residue at a simple pole` | `Res(f, z0) = lim_(z->z0) (z - z0)*f(z); for f = g/h with simple zero of h: Res = g(z0)/h'(z0)` |
| 1902 | `6993bc72` | `Row` | `Residue at a pole of order m` | `Res(f, z0) = (1/(m-1)!) * lim_(z->z0) d**(m-1)/dz**(m-1) [(z - z0)**m*f(z)]` |
| 1903 | `4b569fbf` | `Row` | `Residue at infinity` | `Res(f, inf) = -Res((1/z**2)*f(1/z), 0); sum of all residues including infinity = 0` |
| 1904 | `1d165b5a` | `Row` | `Argument principle` | `(1/(2*pi*i)) * oint f'(z)/f(z) dz = N - P (zeros minus poles inside C, counted with multiplicity)` |
| 1905 | `b786024b` | `Row` | `Rouche theorem` | `if \|f - g\| < \|g\| on C then f and g have the same number of zeros inside C` |
| 1906 | `cb8b573c` | `Row` | `Cauchy integral formula` | `f(a) = (1/(2*pi*i)) * oint f(z)/(z - a) dz; f**(n)(a) = n!/(2*pi*i) * oint f(z)/(z - a)**(n+1) dz` |
| 1907 | `5f121269` | `Row` | `Trigonometric integrals by z = e**(i*t)` | `integral(0..2*pi) R(cos t, sin t) dt = oint R((z + 1/z)/2, (z - 1/z)/(2*i)) dz/(i*z) over \|z\| = 1` |
| 1908 | `56bbb686` | `Row` | `Contour evaluation: sum of series` | `sum_(n=-inf..inf) f(n) = -sum Res[pi*cot(pi*z)*f(z)] over the poles of f (f decays faster than 1/z)` |
| 1909 | `fe5441c0` | `Row` | `Contour evaluation: alternating sums` | `sum_(n=-inf..inf) (-1)**n*f(n) = -sum Res[pi*csc(pi*z)*f(z)] over the poles of f` |
| 1910 | `10f1986a` | `Row` | `Abel-Plana formula` | `sum_(n=0..inf) f(n) = integral(0..inf) f(x) dx + f(0)/2 + i*integral(0..inf) (f(i*t) - f(-i*t))/(e**(2*pi*t) - 1) dt (f analytic in Re z >= 0 with growth conditions)` |
| | | | **Cauchy principal values and Plemelj-Sokhotski** | |
| 1911 | `ea92cbf9` | `Row` | `Cauchy principal value (definition)` | `PV integral(a..b) f(x) dx = lim_(eps->0+) [integral(a..c-eps) f dx + integral(c+eps..b) f dx] for a < c < b, f singular at c` |
| 1912 | `716b2ab3` | `Row` | `Principal value at infinity` | `PV integral(-inf..inf) f(x) dx = lim_(R->inf) integral(-R..R) f(x) dx` |
| 1913 | `4727effa` | `Row` | `PV of 1/x` | `PV integral(-1..1) dx/x = 0; PV integral(-a..b) dx/x = ln(b/a) (a, b > 0)` |
| 1914 | `cab9d2eb` | `Row` | `PV of 1/(x - a)` | `PV integral(c..d) dx/(x - a) = ln((d - a)/(a - c)) (c < a < d)` |
| 1915 | `d64d9c6a` | `Row` | `PV of x**(s-1)/(1 - x)` | `PV integral(0..inf) x**(s-1)/(1 - x) dx = pi*cot(pi*s) (0 < Re(s) < 1)` |
| 1916 | `8c348b60` | `Row` | `PV of an odd rational function` | `PV integral(-inf..inf) dx/(x*(x**2 + 1)) = 0 (odd integrand)` |
| 1917 | `9b41ca04` | `Row` | `PV with the semicircle` | `PV integral(-1..1) sqrt(1 - x**2)/(x - a) dx = -pi*a (\|a\| < 1)` |
| 1918 | `04196391` | `Row` | `PV with the Chebyshev weight` | `PV integral(-1..1) dx/((x - a)*sqrt(1 - x**2)) = 0 (\|a\| < 1); PV integral(-1..1) T_n(x)/((x - a)*sqrt(1 - x**2)) dx = pi*U_(n-1)(a) (n >= 1, \|a\| < 1)` |
| 1919 | `15e11957` | `Row` | `PV with the second-kind weight` | `PV integral(-1..1) sqrt(1 - x**2)*U_(n-1)(x)/(x - a) dx = -pi*T_n(a) (n >= 1, \|a\| < 1)` |
| 1920 | `fa17ee10` | `Row` | `PV Cauchy kernel with logarithm` | `PV integral(0..inf) ln(x)/(x**2 - 1) dx = pi**2/4 (no singularity at x = 1: removable)` |
| 1921 | `764a4f02` | `Row` | `PV of sin/cos kernels` | `PV integral(-inf..inf) cos(a*x)/x dx = 0; PV integral(-inf..inf) sin(a*x)/x dx = pi*sign(a)` |
| 1922 | `da471c85` | `Row` | `PV of exponential` | `PV integral(-inf..inf) e**(i*a*x)/(x - b) dx = i*pi*sign(a)*e**(i*a*b)` |
| 1923 | `e6def314` | `Row` | `Plemelj-Sokhotski formula` | `lim_(eps->0+) 1/(x - a +- i*eps) = PV 1/(x - a) -+ i*pi*delta(x - a) (distributions)` |
| 1924 | `aa0f8a82` | `Row` | `Plemelj formulas for Cauchy integrals` | `Phi(z) = (1/(2*pi*i)) * integral_Gamma phi(t)/(t - z) dt: Phi_+(t0) - Phi_-(t0) = phi(t0), Phi_+(t0) + Phi_-(t0) = (1/(pi*i)) * PV integral_Gamma phi(t)/(t - t0) dt` |
| 1925 | `16da93ff` | `Row` | `Hilbert transform` | `(H f)(y) = (1/pi) * PV integral(-inf..inf) f(x)/(y - x) dx; H(cos) = sin, H(sin) = -cos, H(1/(1 + x**2)) = x/(1 + x**2), H(sin(x)/x) = (1 - cos(x))/x` |
| 1926 | `82944516` | `Row` | `Hilbert transform properties` | `H(H f) = -f; H is an isometry on L2(R) (Plancherel), multiplier -i*sign(xi) in Fourier space; Kramers-Kronig: Re chi(w) = (1/pi) PV integral Im chi(w')/(w' - w) dw'` |
| 1927 | `c5113f67` | `Row` | `Finite Hilbert transform inversion (Tricomi)` | `if (1/pi) PV integral(-1..1) f(t)/(t - x) dt = g(x) then f(x) = -(1/(pi*sqrt(1 - x**2))) PV integral(-1..1) sqrt(1 - t**2)*g(t)/(t - x) dt + C/(sqrt(1 - x**2))` |
| 1928 | `8b060130` | `Row` | `Hadamard finite part (power singularity)` | `f.p. integral(0..1) x**s dx = 1/(s + 1) for s != -1 (analytic continuation in s)` |
| 1929 | `4e6a2df0` | `Row` | `Hadamard finite part examples` | `f.p. integral(0..1) dx/x**2 = -1; f.p. integral(0..1) x**(-3/2) dx = -2; f.p. integral(-1..1) dx/x**2 = -2` |
| 1930 | `ad95b22f` | `Row` | `Hadamard finite part with a pole of order 2` | `f.p. integral(-1..1) dx/(x - a)**2 = -2/(1 - a**2) (\|a\| < 1), obtained as d/da PV integral(-1..1) dx/(x - a)` |
| 1931 | `3350547e` | `Row` | `Hadamard finite part definition` | `f.p. integral(a..b) f(x)/(x - c)**(n+1) dx = lim_(eps->0) [integral over \|x - c\| > eps - divergent terms in eps**(-k)] (a < c < b)` |
| 1932 | `5eedd83d` | `Row` | `Hadamard / Cauchy relation` | `f.p. integral(a..b) f(x)/(x - c)**2 dx = d/dc PV integral(a..b) f(x)/(x - c) dx (f smooth, a < c < b)` |
| 1933 | `c645489b` | `Row` | `Finite part and analytic regularization` | `integral(0..inf) x**(s-1)*f(x) dx continued analytically in s to Re(s) < 0 equals the Hadamard finite part with poles at s = -k of residue f^(k)(0)/k! (Mellin transform of f smooth at 0)` |


#### P07.C11 Improper Integrals and Convergence Tests (extension)  (leaves 1934..1981, 48 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Definitions and basic convergence tests** | |
| 1934 | `1e990dea` | `Row` | `Improper integral, infinite interval` | `integral(a..inf) f(x) dx = lim_(b->inf) integral(a..b) f(x) dx (f locally Riemann integrable); converges iff the limit exists and is finite` |
| 1935 | `2bba1daf` | `Row` | `Improper integral, singular endpoint` | `integral(a..b) f(x) dx = lim_(c->a+) integral(c..b) f(x) dx when f is unbounded near a` |
| 1936 | `d27a83a1` | `Row` | `Cauchy criterion` | `integral(a..inf) f converges iff for every eps > 0 there is M with \|integral(u..v) f\| < eps for all v > u > M` |
| 1937 | `5b87ab80` | `Row` | `Comparison test` | `if 0 <= f <= g on [a, inf) and integral g converges then integral f converges; if integral f diverges then integral g diverges` |
| 1938 | `00037035` | `Row` | `Limit comparison test` | `f, g > 0 with lim f(x)/g(x) = L in (0, inf) as x -> inf: integral f and integral g converge or diverge together` |
| 1939 | `b33854eb` | `Row` | `p-test at infinity` | `integral(1..inf) dx/x**p converges iff p > 1 (value 1/(p-1))` |
| 1940 | `5ed2e4dd` | `Row` | `p-test at zero` | `integral(0..1) dx/x**p converges iff p < 1 (value 1/(1-p))` |
| 1941 | `b0a23f17` | `Row` | `Logarithmic p-test` | `integral(2..inf) dx/(x*(ln x)**p) converges iff p > 1 (value (ln 2)**(1-p)/(p-1)); integral(0..1/2) dx/(x*\|ln x\|**p) converges iff p > 1` |
| 1942 | `fed58d0c` | `Row` | `Bertrand integral at infinity` | `integral(e..inf) dx/(x**a*(ln x)**b) converges iff a > 1, or a = 1 and b > 1` |
| 1943 | `d10a9ad6` | `Row` | `Exponential decay test` | `if \|f(x)\| <= C*e**(-c*x) (c > 0) for large x then integral(a..inf) f converges absolutely` |
| 1944 | `3a2c61f7` | `Row` | `Absolute convergence implies convergence` | `if integral \|f\| converges then integral f converges and \|integral f\| <= integral \|f\|` |
| 1945 | `661c70e8` | `Row` | `Conditional convergence` | `integral converges but integral \|f\| diverges, e.g. integral(1..inf) sin(x)/x dx converges conditionally (integral \|sin x\|/x diverges like (2/pi) ln b)` |
| 1946 | `99aba229` | `Row` | `Dirichlet test` | `if F(x) = integral(a..x) f is bounded and g is monotone decreasing to 0 (g' continuous or g monotone), then integral(a..inf) f(x)*g(x) dx converges` |
| 1947 | `fa9ffbb7` | `Row` | `Abel test` | `if integral(a..inf) f converges and g is bounded and monotone, then integral(a..inf) f(x)*g(x) dx converges` |
| 1948 | `e5ff36bd` | `Row` | `Dirichlet test example` | `integral(1..inf) sin(x)/x**p dx converges for p > 0 (absolutely for p > 1, conditionally for 0 < p <= 1); same for cos(x)/x**p` |
| 1949 | `50664ed1` | `Row` | `Fresnel convergence` | `integral(0..inf) sin(x**2) dx converges (substitution u = x**2 gives integral sin(u)/(2*sqrt(u)) du, Dirichlet test), but sin(x**2) does not tend to 0 as x -> inf` |
| 1950 | `47990cf9` | `Row` | `Convergence without f -> 0` | `convergence of integral(a..inf) f does not imply f(x) -> 0 (e.g. sin(x**2)) nor boundedness (tall narrow spikes with summable areas); for uniformly continuous f convergence does imply f -> 0` |
| 1951 | `dff4550b` | `Row` | `Gamma function convergence` | `integral(0..inf) x**(s-1)*e**(-x) dx converges iff Re(s) > 0` |
| 1952 | `9234fac4` | `Row` | `Beta function convergence` | `integral(0..1) x**(a-1)*(1-x)**(b-1) dx converges iff Re(a) > 0 and Re(b) > 0` |
| 1953 | `3e1942b0` | `Row` | `Mellin transform of 1/(1 + x)` | `integral(0..inf) x**(s-1)/(1 + x) dx converges iff 0 < Re(s) < 1` |
| 1954 | `d9c44e25` | `Row` | `Integral test for series` | `for f >= 0 decreasing, sum_(n>=1) f(n) converges iff integral(1..inf) f converges; remainder bound integral(N+1..inf) f <= sum_(n>N) f(n) <= integral(N..inf) f` |
| 1955 | `a3e9eb15` | `Row` | `Euler-Maclaurin / Cauchy integral estimate` | `sum_(n=1..N) f(n) = integral(1..N) f dx + (f(1) + f(N))/2 + integral(1..N) (frac(x) - 1/2)*f'(x) dx` |
| 1956 | `a727743e` | `Row` | `Improper versus Lebesgue integrals` | `for f >= 0 the improper (Riemann) integral and the Lebesgue integral agree; for sign-changing f, Lebesgue integrability requires absolute convergence of the improper integral` |
| 1957 | `05353be0` | `Row` | `Frullani integral conditions` | `integral(0..inf) (f(a*x) - f(b*x))/x dx = (f(0) - f(inf))*ln(b/a) if f is continuous with limits f(0), f(inf) (a, b > 0); if f(inf) does not exist the formula can fail` |
| 1958 | `c1a140fa` | `Row` | `Cauchy-Schlomilch convergence` | `integral(0..inf) f((x - 1/x)**2) dx = integral(0..inf) f(x**2) dx whenever the right side converges` |
| 1959 | `4bdc85a4` | `Row` | `Abel-Dini theorem` | `if sum a_n diverges (a_n > 0) with partial sums s_n then sum a_n/s_n diverges and sum a_n/s_n**2 converges; integral analogue integral f/F and integral f/F**2` |
| 1960 | `3f79f6b4` | `Row` | `Cesaro-type integral mean` | `if f(x) -> L as x -> inf then (1/X) integral(0..X) f(x) dx -> L (integral average converges to the limit)` |
| 1961 | `2742579e` | `Row` | `Riemann-Lebesgue lemma` | `if f is in L1(R) then integral f(x)*e**(i*k*x) dx -> 0 as \|k\| -> inf` |
| 1962 | `4255fe40` | `Row` | `Monotone integrand and its derivative` | `if f >= 0 is decreasing and integral(a..inf) f converges then x*f(x) -> 0 as x -> inf` |
| 1963 | `42c3a085` | `Row` | `Integration of a power series term by term (Abel)` | `if sum a_n converges then integral(0..1) sum a_n*x**n dx = sum a_n/(n+1) (Abel's theorem at the endpoint)` |
| 1964 | `621e9242` | `Row` | `Improper multiple integrals` | `for f >= 0, integral over R**n converges iff the limit along any exhaustion by compact sets converges; for sign-changing f only absolute convergence is exhaustion-independent` |
| 1965 | `e745554d` | `Row` | `Radial test in R**n` | `integral over \|x\| > 1 of dx/\|x\|**p converges iff p > n; integral over \|x\| < 1 of dx/\|x\|**p converges iff p < n` |
| 1966 | `de8ec119` | `Row` | `Riemann-Stieltjes improper` | `integral(a..inf) f dg = lim_(b->inf) integral(a..b) f dg, convergence tests analogous with g of bounded variation` |
| 1967 | `eb954c39` | `Row` | `Convergence of Fourier-type integrals` | `integral(0..inf) cos(x**a) dx and integral(0..inf) sin(x**a) dx converge for a > 1 (substitution u = x**a and the Dirichlet test), and for 0 < a <= 1 they diverge` |
| 1968 | `1482b379` | `Row` | `Convergence of Euler integrals` | `integral(0..inf) sin(x)/(x**a) dx converges for 0 < a < 2 (at 0 requires a < 2; at infinity requires a > 0)` |
| 1969 | `fa39a3eb` | `Row` | `Bounded variation and oscillation` | `if f is of bounded variation on [a, inf) with f -> 0 then integral(a..inf) f(x)*sin(x) dx converges` |
| 1970 | `3f6a35cd` | `Row` | `Hadamard finite-part convergence` | `integrals integral f/x**(n+1) with f smooth diverge for f(0) != 0 but admit a finite part (see Hadamard finite parts); PV exists for f Holder continuous (alpha > 0) near 0` |
| | | | **Standard divergent and borderline examples** | |
| 1971 | `0ec2e0e3` | `Row` | `Divergent: 1/x` | `integral(1..inf) dx/x = inf; integral(0..1) dx/x = inf (logarithmic divergences both sides)` |
| 1972 | `751d7741` | `Row` | `Divergent: sin and cos` | `integral(0..inf) sin(x) dx and integral(0..inf) cos(x) dx diverge (oscillate), but are Abel-summable: lim_(e->0) integral(0..inf) e**(-e*x)*sin(x) dx = 1, lim integral e**(-e*x)*cos(x) dx = 0` |
| 1973 | `02d4bd18` | `Row` | `Abel (regularized) integral` | `integral(0..inf) f(x) dx := lim_(e->0+) integral(0..inf) e**(-e*x)*f(x) dx assigns finite values to divergent oscillating integrals` |
| 1974 | `e5b54afe` | `Row` | `Cauchy PV is not an improper integral` | `PV integral(-1..1) dx/x = 0 but integral(-1..1) dx/x diverges as an improper integral (both one-sided limits infinite)` |
| 1975 | `2e18bd9d` | `Row` | `Borderline: ln(x)/x` | `integral(1..inf) ln(x)/x dx = inf; integral(1..inf) ln(x)/x**2 dx = 1; integral(1..inf) ln(x)/x**p dx = 1/(p-1)**2 (p > 1)` |
| 1976 | `b32ef80d` | `Row` | `Borderline: 1/(x*ln(x))` | `integral(2..inf) dx/(x*ln(x)) = inf; integral(2..inf) dx/(x*ln(x)**2) = 1/ln(2)` |
| 1977 | `cb92a166` | `Row` | `Borderline: e**(-x**p)` | `integral(0..inf) e**(-x**p) dx = Gamma(1 + 1/p) for p > 0; converges for every p > 0` |
| 1978 | `0e206a1b` | `Row` | `Borderline: x**a*e**(-x)` | `integral(0..inf) x**a*e**(-x) dx = Gamma(a + 1) for a > -1; diverges at 0 for a <= -1` |
| 1979 | `905d3cb9` | `Row` | `Borderline: sin(x)/sqrt(x) and sin(x)*sqrt(x)` | `integral(1..inf) sin(x)/sqrt(x) dx converges conditionally; integral(1..inf) sin(x)*sqrt(x) dx diverges in the improper sense (but is Abel summable)` |
| 1980 | `5280b2d1` | `Row` | `Sophomore-type singular integral` | `integral(0..1) x**(-x) dx = sum_(n>=1) 1/n**n = 1.2912859971` |
| 1981 | `6eaec3b5` | `Row` | `Euler's constant as improper integrals` | `gamma_E = -integral(0..inf) e**(-x)*ln(x) dx = integral(0..1) (1 - e**(-x) - e**(-1/x))/x dx = integral(0..inf) (1/(1 + x) - e**(-x))/x dx` |


#### P07.C12 Multiple Integrals - Fubini, Jacobians, Volumes, Moments and Normalizations (extension)  (leaves 1982..2129, 148 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Fubini-Tonelli and change of variables** | |
| 1982 | `af79e0c8` | `Row` | `Tonelli theorem` | `for measurable f >= 0 on X x Y (sigma-finite measures): integral_(X x Y) f d(mu x nu) = integral_X (integral_Y f dnu) dmu = integral_Y (integral_X f dmu) dnu (values in [0, inf])` |
| 1983 | `422c4e4c` | `Row` | `Fubini theorem` | `if integral_(X x Y) \|f\| < inf then both iterated integrals exist, are finite and equal the double integral` |
| 1984 | `9815a8de` | `Row` | `Fubini counterexample` | `f(x, y) = (x**2 - y**2)/(x**2 + y**2)**2 on [0,1]**2: integral(0..1) integral(0..1) f dy dx = pi/4 but integral(0..1) integral(0..1) f dx dy = -pi/4 (f not absolutely integrable)` |
| 1985 | `c96da37d` | `Row` | `Change of variables (Jacobian)` | `integral_(g(U)) f(x) dx = integral_U f(g(u)) \|det Dg(u)\| du (g injective C1 diffeomorphism, det Dg != 0)` |
| 1986 | `eed610a6` | `Row` | `Inverse Jacobian` | `det D(g**(-1))(x) = 1/det Dg(g**(-1)(x)); chain rule det D(g o h) = det Dg(h) * det Dh` |
| 1987 | `cd970ee6` | `Row` | `Linear change of variables` | `integral f(A*u + b) du = (1/\|det A\|) * integral f(x) dx (A invertible)` |
| 1988 | `9d6e99ee` | `Row` | `Polar coordinates` | `x = r*cos(t), y = r*sin(t): dx dy = r dr dt (r >= 0, 0 <= t < 2*pi)` |
| 1989 | `0da269ee` | `Row` | `Generalized polar coordinates` | `x = a*r*cos(t), y = b*r*sin(t): dx dy = a*b*r dr dt (ellipse x**2/a**2 + y**2/b**2 <= 1 maps to r <= 1)` |
| 1990 | `d259abb6` | `Row` | `Cylindrical coordinates` | `x = r*cos(t), y = r*sin(t), z = z: dV = r dr dt dz` |
| 1991 | `df6b6030` | `Row` | `Spherical coordinates (physics: theta polar, phi azimuth)` | `x = r*sin(theta)*cos(phi), y = r*sin(theta)*sin(phi), z = r*cos(theta): dV = r**2*sin(theta) dr dtheta dphi (0 <= theta <= pi, 0 <= phi < 2*pi)` |
| 1992 | `789ddcb4` | `Row` | `Hyperspherical coordinates in R**n` | `x_1 = r*cos(p_1), x_2 = r*sin(p_1)*cos(p_2), ..., x_(n-1) = r*prod_(k<n-1) sin(p_k)*cos(p_(n-1)), x_n = r*prod_(k<=n-1) sin(p_k): dV = r**(n-1)*sin(p_1)**(n-2)*sin(p_2)**(n-3)*...*sin(p_(n-2)) dr dp_1 ... dp_(n-1) (p_k in [0, pi] for k < n-1, p_(n-1) in [0, 2*pi))` |
| 1993 | `ed69b8f0` | `Row` | `Polar integration formula in R**n` | `integral_(R**n) f(x) dx = integral(0..inf) r**(n-1) * (integral_(S**(n-1)) f(r*w) dS(w)) dr; for radial f: = S_(n-1) * integral(0..inf) f(r)*r**(n-1) dr with S_(n-1) = 2*pi**(n/2)/Gamma(n/2)` |
| 1994 | `3aea4543` | `Row` | `Elliptic coordinates (2D)` | `x = a*cosh(u)*cos(v), y = a*sinh(u)*sin(v): dx dy = a**2*(sinh(u)**2 + sin(v)**2) du dv = a**2*(cosh(2*u) - cos(2*v))/2 du dv` |
| 1995 | `7f1cff36` | `Row` | `Parabolic coordinates (2D)` | `x = (s**2 - t**2)/2, y = s*t: dx dy = (s**2 + t**2) ds dt` |
| 1996 | `64440b0c` | `Row` | `Parabolic coordinates (3D, rotational)` | `x = s*t*cos(p), y = s*t*sin(p), z = (t**2 - s**2)/2: dV = s*t*(s**2 + t**2) ds dt dp` |
| 1997 | `6e3b997a` | `Row` | `Prolate spheroidal coordinates` | `x = a*sinh(m)*sin(n)*cos(p), y = a*sinh(m)*sin(n)*sin(p), z = a*cosh(m)*cos(n): dV = a**3*sinh(m)*sin(n)*(sinh(m)**2 + sin(n)**2) dm dn dp` |
| 1998 | `c050c5d6` | `Row` | `Oblate spheroidal coordinates` | `x = a*cosh(m)*cos(n)*cos(p), y = a*cosh(m)*cos(n)*sin(p), z = a*sinh(m)*sin(n): dV = a**3*cosh(m)*cos(n)*(sinh(m)**2 + sin(n)**2) dm dn dp` |
| 1999 | `96a74c0e` | `Row` | `Toroidal coordinates` | `x = a*sinh(tau)*cos(p)/(cosh(tau) - cos(s)), y = a*sinh(tau)*sin(p)/(cosh(tau) - cos(s)), z = a*sin(s)/(cosh(tau) - cos(s)): dV = a**3*sinh(tau)/(cosh(tau) - cos(s))**3 dtau ds dp` |
| 2000 | `f09a854e` | `Row` | `Bispherical coordinates` | `x = a*sin(s)*cos(p)/(cosh(tau) - cos(s)), y = a*sin(s)*sin(p)/(cosh(tau) - cos(s)), z = a*sinh(tau)/(cosh(tau) - cos(s)): dV = a**3*sin(s)/(cosh(tau) - cos(s))**3 dtau ds dp` |
| 2001 | `5ca7bcab` | `Row` | `Orthogonal curvilinear coordinates` | `dV = h_1*h_2*h_3 du1 du2 du3 with scale factors h_i = \|dr/du_i\|; gradient (1/h_i) d/du_i; Laplacian = (1/(h1*h2*h3)) sum_i d/du_i (h1*h2*h3/h_i**2 * d/du_i)` |
| 2002 | `e087bbf0` | `Row` | `Matrix change of variables (symmetric)` | `for S = L*L^T (Cholesky, L lower triangular with positive diagonal) in the space of n x n symmetric positive definite matrices: dS = 2**n * prod_(i=1..n) l_ii**(n - i + 1) dL` |
| 2003 | `18f9f662` | `Row` | `Eigenvalue decomposition Jacobian` | `for symmetric X = Q*diag(l)*Q^T: dX = prod_(i<j) \|l_i - l_j\| dl (Q**T dQ) (Haar measure on O(n)); for Hermitian: prod (l_i - l_j)**2; for quaternionic: prod \|l_i - l_j\|**4` |
| 2004 | `50b20684` | `Row` | `Polar decomposition and SVD Jacobians` | `for real m x n X = U*diag(s)*V^T (m >= n): dX = prod_(i<j) (s_i**2 - s_j**2) * prod_i s_i**(m - n) ds (U^T dU)(V^T dV)` |
| 2005 | `22deecb7` | `Row` | `Inverse matrix Jacobian` | `d(X**(-1)) = \|det X\|**(-2n) dX (general n x n), \|det X\|**(-(n+1)) dX (symmetric n x n)` |
| 2006 | `7e31948f` | `Row` | `Linear map on matrices` | `for Y = A*X*B (X m x n): dY = \|det A\|**n * \|det B\|**m dX; for symmetric Y = A*X*A^T: dY = \|det A\|**(n+1) dX` |
| 2007 | `64cd040d` | `Row` | `Moment map substitutions` | `for Gamma-type integrals use x_i = t*u_i with sum u_i = 1: prod dx_i = t**(n-1) dt du_1...du_(n-1)` |
| | | | **Volumes, areas, Gamma-function formulas** | |
| 2008 | `2de018d9` | `Row` | `Volume of the unit n-ball V_n (n = 5 check)` | `V_n = pi**(n/2)/Gamma(n/2 + 1): V_1 = 2, V_2 = pi, V_3 = 4*pi/3, V_4 = pi**2/2, V_5 = 8*pi**2/15, V_6 = pi**3/6, V_7 = 16*pi**3/105, V_8 = pi**4/24` |
| 2009 | `e587e19e` | `Row` | `Volume of the unit 7-ball` | `V_7 = 16*pi**3/105 = 4.7247659704` |
| 2010 | `10cede29` | `Row` | `Surface area of the unit sphere S**(n-1) in R**n (n = 6)` | `S_(n-1) = 2*pi**(n/2)/Gamma(n/2) = n*V_n: S_1 = 2*pi, S_2 = 4*pi, S_3 = 2*pi**2, S_4 = 8*pi**2/3, S_5 = pi**3` |
| 2011 | `9b83d270` | `Row` | `Surface area of the unit 3-sphere S**3 (n = 4)` | `S_3 = 2*pi**2` |
| 2012 | `6d0d1501` | `Row` | `Relation V_n = S_(n-1)/n (n = 4)` | `V_4 = pi**2/2` |
| 2013 | `947e12c3` | `Row` | `Ball of radius R` | `V_n(R) = V_n*R**n, S_(n-1)(R) = n*V_n*R**(n-1); dV_n/dR = S_(n-1)(R)` |
| 2014 | `f1d084e6` | `Row` | `Maximum of the unit ball volume` | `V_n is maximal at n = 5 (V_5 = 5.2638...); V_n -> 0 superexponentially; S_(n-1) maximal at n = 7 (S_6 = 33.0734...)` |
| 2015 | `a20c2495` | `Row` | `Ball of the l_p norm` | `Vol{x in R**n: sum \|x_i\|**p <= 1} = (2*Gamma(1 + 1/p))**n/Gamma(1 + n/p) (p > 0); p = 2 gives V_n, p = 1 gives 2**n/n!, p -> inf gives 2**n` |
| 2016 | `e2ff5afe` | `Row` | `Ellipsoid` | `Vol{x**2/a_1**2 + ... + x_n**2/a_n**2 <= 1} = V_n * a_1 * ... * a_n; in R**3: (4/3)*pi*a*b*c` |
| 2017 | `090107a5` | `Row` | `Simplex` | `Vol{x_i >= 0, sum x_i <= 1} = 1/n!; regular simplex with edge a: Vol = a**n * sqrt(n + 1)/(n! * 2**(n/2))` |
| 2018 | `d272fd22` | `Row` | `Cross-polytope and cube` | `Vol(cross-polytope sum \|x_i\| <= 1) = 2**n/n!; Vol([-1, 1]**n) = 2**n; Vol(unit cube) = 1; ratio ball/cube V_n/2**n -> 0` |
| 2019 | `4925dfad` | `Row` | `Cone and pyramid` | `V = (1/n) * base area * height (in R**n: base (n-1)-volume times height divided by n); circular cone V = pi*r**2*h/3, lateral area pi*r*sqrt(r**2 + h**2)` |
| 2020 | `cb6567ac` | `Row` | `Frustum of a cone` | `V = pi*h*(R**2 + R*r + r**2)/3, lateral area pi*(R + r)*sqrt((R - r)**2 + h**2)` |
| 2021 | `186b0993` | `Row` | `Spherical cap and zone` | `cap of height h: V = pi*h**2*(3*R - h)/3, curved area 2*pi*R*h; zone between planes at distance h: area 2*pi*R*h (Archimedes hat-box)` |
| 2022 | `ffc09014` | `Row` | `Spherical sector and segment` | `sector with cap height h: V = 2*pi*R**2*h/3; ball segment between parallel planes: V = pi*h*(3*a**2 + 3*b**2 + h**2)/6 (a, b radii of the plane sections)` |
| 2023 | `43a06bd2` | `Row` | `Torus` | `V = 2*pi**2*R*r**2, surface area 4*pi**2*R*r (R distance from axis to tube center, r tube radius; Pappus)` |
| 2024 | `ea6ce612` | `Row` | `Paraboloid of revolution` | `V = pi*R**2*h/2 for the solid under z = h*(1 - rho**2/R**2); lateral area (pi*R/(6*h**2))*((R**2 + 4*h**2)**(3/2) - R**3)` |
| 2025 | `e0516376` | `Row` | `Steinmetz solids` | `two cylinders of radius r with perpendicular axes: V = 16*r**3/3, surface 16*r**2; three mutually perpendicular: V = 8*(2 - sqrt(2))*r**3, surface 24*(2 - sqrt(2))*r**2` |
| 2026 | `ab775dd3` | `Row` | `Lens and spherical wedge` | `spherical wedge of dihedral angle a: V = (2/3)*a*R**3, area 2*a*R**2` |
| 2027 | `e9a890e7` | `Row` | `Ellipse and ellipsoid areas` | `ellipse area pi*a*b; ellipsoid surface area has no elementary closed form (elliptic integrals; for spheroids closed forms with asin/ln)` |
| 2028 | `6d9adbd6` | `Row` | `Surface of a spheroid` | `prolate (a > c): S = 2*pi*c**2*(1 + (a/(c*e))*asin(e)), e**2 = 1 - c**2/a**2; oblate (a < c): S = 2*pi*c**2*(1 + ((1 - e**2)/e)*atanh(e)), e**2 = 1 - a**2/c**2 (c equatorial semi-axis)` |
| 2029 | `620d3830` | `Row` | `Gaussian volume / surface integral` | `integral(R**n) e**(-\|x\|**2) dx = pi**(n/2); derivation of V_n: pi**(n/2) = S_(n-1) * integral(0..inf) r**(n-1)*e**(-r**2) dr = S_(n-1)*Gamma(n/2)/2` |
| | | | **Moments of inertia (mass M, uniform density) and centroids** | |
| 2030 | `ccca33a0` | `Row` | `Solid sphere radius R, axis through center` | `I = (2/5)*M*R**2` |
| 2031 | `c6d39607` | `Row` | `Thin spherical shell radius R` | `I = (2/3)*M*R**2` |
| 2032 | `3b586787` | `Row` | `Solid cylinder radius R, height h` | `about the symmetry axis I = M*R**2/2; about a transverse axis through the center I = M*(3*R**2 + h**2)/12` |
| 2033 | `86c4aca1` | `Row` | `Hollow cylinder (inner R1, outer R2)` | `about the axis I = M*(R1**2 + R2**2)/2; thin ring I = M*R**2` |
| 2034 | `e0881ecd` | `Row` | `Thin rod length L` | `about the center (perpendicular) I = M*L**2/12; about an end I = M*L**2/3` |
| 2035 | `533bfc18` | `Row` | `Disk radius R` | `about the axis I = M*R**2/2; about a diameter I = M*R**2/4` |
| 2036 | `47a8dd4a` | `Row` | `Rectangular plate a x b` | `about the perpendicular axis through the center I = M*(a**2 + b**2)/12; about a central in-plane axis parallel to side b: I = M*a**2/12` |
| 2037 | `73c55dd7` | `Row` | `Rectangular cuboid a x b x c` | `about the central axis parallel to c: I = M*(a**2 + b**2)/12` |
| 2038 | `a939144c` | `Row` | `Solid cone radius R, height h` | `about the axis I = 3*M*R**2/10; about a transverse axis through the apex I = 3*M*(R**2/4 + h**2)/5; about a transverse axis through the center of mass I = 3*M*(R**2 + h**2/4)/20` |
| 2039 | `4efe8b55` | `Row` | `Solid ellipsoid semi-axes a, b, c` | `about the a-axis I = M*(b**2 + c**2)/5` |
| 2040 | `9435e4d1` | `Row` | `Solid torus (R center radius, r tube radius)` | `about the symmetry axis I = M*(R**2 + 3*r**2/4); about a diameter I = M*(R**2/2 + 5*r**2/8)` |
| 2041 | `82234b50` | `Row` | `Solid hemisphere radius R` | `about the symmetry axis and about any diameter of the flat face I = (2/5)*M*R**2; about a parallel axis through the center of mass (distance 3*R/8 from the flat face) I = (83/320)*M*R**2` |
| 2042 | `f4e391c2` | `Row` | `Parallel axis theorem (Steiner)` | `I = I_cm + M*d**2 (d distance between parallel axes)` |
| 2043 | `11f5f97a` | `Row` | `Perpendicular axis theorem` | `for a planar lamina I_z = I_x + I_y` |
| 2044 | `1b399320` | `Row` | `Inertia tensor` | `I_ij = integral rho(r)*(\|r\|**2*delta_ij - x_i*x_j) dV; principal axes diagonalize it; I_n = n^T I n for an axis direction n` |
| 2045 | `1f94f781` | `Row` | `Radius of gyration` | `k = sqrt(I/M)` |
| 2046 | `bd807a88` | `Row` | `Centroid of a semicircular lamina` | `at distance 4*R/(3*pi) from the diameter; semicircular arc: 2*R/pi` |
| 2047 | `e5e61381` | `Row` | `Centroid of a circular sector (half-angle a)` | `at distance 2*R*sin(a)/(3*a) from the center; circular arc: R*sin(a)/a` |
| 2048 | `2605b9b7` | `Row` | `Centroid of a triangle` | `at one third of the height from each side (intersection of medians); of a trapezoid with parallel sides a, b: h*(a + 2*b)/(3*(a + b)) from side a` |
| 2049 | `e635f91d` | `Row` | `Centroid of a solid hemisphere / hemispherical shell` | `3*R/8 and R/2 from the flat face` |
| 2050 | `0528710f` | `Row` | `Centroid of a solid cone / lateral surface of a cone` | `h/4 and h/3 from the base (height h)` |
| 2051 | `679553c0` | `Row` | `Centroid of a circular segment (half-angle a)` | `at distance 4*R*sin(a)**3/(3*(2*a - sin(2*a))) from the center` |
| 2052 | `b91f295c` | `Row` | `Centroid of the parabolic region under y = x**2 on [0, 1]` | `(3/4, 3/10); area 1/3` |
| 2053 | `d9be1067` | `Row` | `Pappus centroid theorem (first)` | `surface of revolution area = 2*pi*rbar*L where rbar is the distance of the centroid of the generating curve (length L) from the axis` |
| 2054 | `a9dca731` | `Row` | `Pappus centroid theorem (second)` | `volume of revolution V = 2*pi*rbar*A (A area of the plane region, rbar distance of its centroid from the axis not crossing the region)` |
| 2055 | `843c2e9d` | `Row` | `Cavalieri principle` | `two solids with equal cross-sectional areas at every height have equal volume; V = integral(a..b) A(z) dz` |
| 2056 | `d9be587c` | `Row` | `Shell and washer methods` | `V = pi*integral(a..b) (f(x)**2 - g(x)**2) dx (washers); V = 2*pi*integral(a..b) x*\|f(x)\| dx (shells, 0 <= a < b)` |
| 2057 | `8873d5bb` | `Row` | `Steiner formula (convex bodies)` | `Vol(K + r*B) = sum_(j=0..n) binom(n, j)*W_j(K)*r**j (quermassintegrals W_j), e.g. in the plane A(K + r*B) = A + P*r + pi*r**2` |
| 2058 | `1c7dc1cd` | `Row` | `Steiner formula in R**3` | `Vol(K + r*B) = V + S*r + M*r**2 + (4*pi/3)*r**3 (S surface area, M integral of mean curvature)` |
| 2059 | `6e349345` | `Row` | `Cauchy surface-area formula` | `mean projected area of a convex body in R**3 = S/4; mean width relates to the integral of mean curvature M = 2*pi*w` |
| 2060 | `c9fe9bc3` | `Row` | `Isoperimetric inequality` | `L**2 >= 4*pi*A in the plane (equality for the disk); S**3 >= 36*pi*V**2 in R**3; in R**n: S**n >= n**n*V_n*V**(n-1)` |
| 2061 | `2b394a4c` | `Row` | `Gaussian moments of a ball` | `(1/V_n) integral over the unit ball of x_1**2 dx = 1/(n + 2); integral over the unit ball of \|x\|**2 dx = n*V_n/(n + 2)` |
| 2062 | `56929380` | `Row` | `Mean distance integrals` | `mean distance between two random points in the unit disk: 128/(45*pi) = 0.9054; in the unit square: (2 + sqrt(2) + 5*ln(1 + sqrt(2)))/15 = 0.5214; in a unit ball: 36/35` |
| | | | **Dirichlet, Liouville and Gaussian multivariate integrals** | |
| 2063 | `5a846647` | `Row` | `Dirichlet integral (simplex Sigma x_i <= 1)` | `integral prod_i x_i**(a_i - 1) dx_1 ... dx_n over {x_i >= 0, sum x_i <= 1} = prod_(i=1..n) Gamma(a_i)/Gamma(1 + sum_i a_i) (a_i > 0)` |
| 2064 | `0b85acff` | `Row` | `Dirichlet integral (hyperplane sum = 1)` | `integral prod_(i=1..n) x_i**(a_i - 1) over {x_i >= 0, sum x_i = 1} (surface measure dx_1 ... dx_(n-1)) = prod_i Gamma(a_i)/Gamma(sum_i a_i)` |
| 2065 | `c16d5cbe` | `Row` | `Liouville integral` | `integral over {x_i >= 0, sum x_i <= 1} of f(sum x_i)*prod x_i**(a_i - 1) dx = (prod_i Gamma(a_i)/Gamma(sum_i a_i)) * integral(0..1) f(t)*t**(sum a_i - 1) dt` |
| 2066 | `f964044c` | `Row` | `Liouville integral on the orthant` | `integral over x_i >= 0 of f(sum x_i)*prod x_i**(a_i - 1) dx = (prod_i Gamma(a_i)/Gamma(sum_i a_i)) * integral(0..inf) f(t)*t**(sum a_i - 1) dt` |
| 2067 | `c062bf22` | `Row` | `Monomial integrals over the sphere` | `integral_(S**(n-1)) x_1**(2*k_1)*...*x_n**(2*k_n) dS = 2*prod_i Gamma(k_i + 1/2)/Gamma(sum_i k_i + n/2) (k_i >= 0; odd powers integrate to 0)` |
| 2068 | `10710edb` | `Row` | `Second moments on the sphere` | `integral_(S**(n-1)) x_i*x_j dS = delta_ij * S_(n-1)/n; fourth moments: integral x_i*x_j*x_k*x_l dS = S_(n-1)/(n*(n+2)) * (delta_ij*delta_kl + delta_ik*delta_jl + delta_il*delta_jk)` |
| 2069 | `7e55482f` | `Row` | `Gaussian integral with a quadratic form` | `integral_(R**n) e**(-x^T A x/2 + b^T x) dx = (2*pi)**(n/2)*det(A)**(-1/2)*e**(b^T A**(-1) b/2) (A symmetric positive definite)` |
| 2070 | `d5b87949` | `Row` | `Gaussian integral, complex symmetric` | `integral_(R**n) e**(-x^T A x/2 + i*b^T x) dx = (2*pi)**(n/2)*det(A)**(-1/2)*e**(-b^T A**(-1) b/2) (Re A positive definite)` |
| 2071 | `99cf9ac1` | `Row` | `Gaussian moments (Isserlis / Wick theorem)` | `E[x_(i1)*...*x_(i2k)] = sum over pairings of prod E[x_a*x_b] for x ~ N(0, Sigma); odd moments vanish; E[x**4] = 3*sigma**4` |
| 2072 | `0672cfc2` | `Row` | `Gaussian expectation of exponential of a quadratic` | `E[e**(x^T B x/2)] = det(I - B*Sigma)**(-1/2) for x ~ N(0, Sigma) when I - Sigma**(1/2) B Sigma**(1/2) > 0` |
| 2073 | `ec161642` | `Row` | `Gaussian integral over a ball` | `P(\|x\|**2 <= r**2) for x ~ N(0, I_n) = gamma(n/2, r**2/2)/Gamma(n/2) (regularized lower incomplete gamma; chi-square cdf)` |
| 2074 | `0a8a4304` | `Row` | `Wishart normalization` | `integral over symmetric positive definite S of \|S\|**((nu - p - 1)/2)*e**(-tr(Sigma**(-1) S)/2) dS = 2**(nu*p/2)*Gamma_p(nu/2)*\|Sigma\|**(nu/2) (nu > p - 1)` |
| 2075 | `45bdc6af` | `Row` | `Multivariate Gamma function` | `Gamma_p(a) = integral over S > 0 of e**(-tr S)*\|S\|**(a - (p+1)/2) dS = pi**(p*(p-1)/4)*prod_(j=1..p) Gamma(a + (1 - j)/2) (Re(a) > (p - 1)/2)` |
| 2076 | `fb3f6293` | `Row` | `Inverse-Wishart normalization` | `integral over S > 0 of \|S\|**(-(nu + p + 1)/2)*e**(-tr(Psi*S**(-1))/2) dS = 2**(nu*p/2)*Gamma_p(nu/2)*\|Psi\|**(-nu/2)` |
| 2077 | `fbde5f97` | `Row` | `Matrix-variate beta integral` | `integral over 0 < S < I of \|S\|**(a - (p+1)/2)*\|I - S\|**(b - (p+1)/2) dS = Gamma_p(a)*Gamma_p(b)/Gamma_p(a + b)` |
| 2078 | `7cf7b3a8` | `Row` | `Dirichlet distribution normalization` | `integral over the simplex of prod x_i**(alpha_i - 1) dx = prod Gamma(alpha_i)/Gamma(alpha_0), alpha_0 = sum alpha_i; mean alpha_i/alpha_0, variance alpha_i*(alpha_0 - alpha_i)/(alpha_0**2*(alpha_0 + 1))` |
| 2079 | `9559cb1c` | `Row` | `Multivariate beta function` | `B(alpha_1, ..., alpha_n) = prod Gamma(alpha_i)/Gamma(sum alpha_i)` |
| 2080 | `53e101d5` | `Row` | `Multivariate Student-t normalization` | `integral_(R**p) (1 + x^T x/nu)**(-(nu + p)/2) dx = (pi*nu)**(p/2)*Gamma(nu/2)/Gamma((nu + p)/2) (nu > 0)` |
| 2081 | `fd9c0e28` | `Row` | `Stable integral over R**n` | `integral_(R**n) (1 + \|x\|**2)**(-s) dx = pi**(n/2)*Gamma(s - n/2)/Gamma(s) (s > n/2)` |
| 2082 | `3b864735` | `Row` | `Riesz potential kernel integral` | `integral_(\|x\| < 1) \|x\|**(-a) dx = S_(n-1)/(n - a) (a < n); Newtonian kernel a = n - 2` |
| 2083 | `db2d400c` | `Row` | `Convolution of Gaussians` | `N(m1, s1**2) * N(m2, s2**2) = N(m1 + m2, s1**2 + s2**2): integral e**(-(x-y-m1)**2/(2*s1**2))*e**(-(y-m2)**2/(2*s2**2)) dy/(2*pi*s1*s2) = e**(-(x-m1-m2)**2/(2*(s1**2 + s2**2)))/sqrt(2*pi*(s1**2 + s2**2))` |
| 2084 | `d86d5f77` | `Row` | `Product of Gaussians` | `N(x; a, A)*N(x; b, B) = N(a; b, A + B)*N(x; c, C) with C = (A**(-1) + B**(-1))**(-1), c = C*(A**(-1)*a + B**(-1)*b)` |
| 2085 | `4bc1d4c3` | `Row` | `Gaussian marginalization` | `integral N(x; m, S)*N(y; A*x + c, T) dx = N(y; A*m + c, T + A*S*A^T)` |
| | | | **Feynman and Schwinger parameter formulas, loop integrals** | |
| 2086 | `924f6e04` | `Row` | `Feynman parameters (two factors)` | `1/(A*B) = integral(0..1) dx/(x*A + (1 - x)*B)**2 (A, B > 0 or on the same side of 0)` |
| 2087 | `1607fba8` | `Row` | `Feynman parameters (generalized two factors)` | `1/(A**a*B**b) = (Gamma(a + b)/(Gamma(a)*Gamma(b))) * integral(0..1) x**(a-1)*(1 - x)**(b-1)/(x*A + (1 - x)*B)**(a + b) dx (Re a, Re b > 0)` |
| 2088 | `506fc0d8` | `Row` | `Feynman parameters (n factors)` | `1/(A_1*...*A_n) = (n - 1)! * integral over the simplex x_i >= 0, sum x_i = 1 of dx/(x_1*A_1 + ... + x_n*A_n)**n` |
| 2089 | `dabc4c58` | `Row` | `Feynman parameters (n factors, powers)` | `1/prod_i A_i**(a_i) = (Gamma(sum a_i)/prod_i Gamma(a_i)) * integral over the simplex of prod_i x_i**(a_i - 1)/(sum_i x_i*A_i)**(sum a_i) dx` |
| 2090 | `01b8c675` | `Row` | `Schwinger parametrization` | `1/A**s = (1/Gamma(s)) * integral(0..inf) t**(s-1)*e**(-t*A) dt (Re s > 0, Re A > 0)` |
| 2091 | `458431fc` | `Row` | `Schwinger parametrization of products` | `1/(A_1*...*A_n) = integral over t_i >= 0 of e**(-sum t_i*A_i) dt_1...dt_n` |
| 2092 | `3b027045` | `Row` | `Euclidean loop integral` | `integral d**d k/(2*pi)**d * 1/(k**2 + D)**n = Gamma(n - d/2)/((4*pi)**(d/2)*Gamma(n)) * D**(d/2 - n)` |
| 2093 | `966e8c68` | `Row` | `Euclidean loop integral with k**2` | `integral d**d k/(2*pi)**d * k**2/(k**2 + D)**n = (d/2)*Gamma(n - d/2 - 1)/((4*pi)**(d/2)*Gamma(n)) * D**(d/2 - n + 1)` |
| 2094 | `1bcef382` | `Row` | `Euclidean loop integral with k_mu k_nu` | `integral d**d k/(2*pi)**d * k_mu*k_nu/(k**2 + D)**n = (delta_(mu nu)/2)*Gamma(n - d/2 - 1)/((4*pi)**(d/2)*Gamma(n)) * D**(d/2 - n + 1)` |
| 2095 | `a880f21d` | `Row` | `Massless one-loop bubble in d dimensions` | `integral d**d k/(2*pi)**d * 1/(k**2*(k + p)**2) = Gamma(2 - d/2)*Gamma(d/2 - 1)**2/((4*pi)**(d/2)*Gamma(d - 2)) * (p**2)**(d/2 - 2)` |
| 2096 | `fa828cd8` | `Row` | `General massless one-loop (G-function)` | `integral d**d k/(pi**(d/2)) * 1/(k**2)**a/((k - p)**2)**b = (p**2)**(d/2 - a - b) * Gamma(d/2 - a)*Gamma(d/2 - b)*Gamma(a + b - d/2)/(Gamma(a)*Gamma(b)*Gamma(d - a - b))` |
| 2097 | `827a9bc5` | `Row` | `Dimensional regularization of scale-free integrals` | `integral d**d k * (k**2)**(-s) = 0 (formally); integral d**d k e**(-a*k**2) = (pi/a)**(d/2)` |
| 2098 | `2df924e8` | `Row` | `Gamma-function pole expansion` | `Gamma(eps) = 1/eps - gamma_E + O(eps); (4*pi)**eps*Gamma(eps) = 1/eps - gamma_E + ln(4*pi) + O(eps) (MS-bar subtractions)` |
| 2099 | `b4c7f7cd` | `Row` | `Wick rotation` | `integral d**d k_M * 1/(k_M**2 - m**2 + i*eps)**n = i*(-1)**n * integral d**d k_E * 1/(k_E**2 + m**2)**n (k0 = i*k_E0)` |
| 2100 | `f0f7f546` | `Row` | `Radial Gaussian-type loop integral` | `integral(0..inf) k**(d-1)/(k**2 + D)**n dk = (D**(d/2 - n)/2)*Gamma(d/2)*Gamma(n - d/2)/Gamma(n)` |
| | | | **Potentials and fields of standard bodies (G gravitational constant, k = 1/(4*pi*eps0))** | |
| 2101 | `c6a59166` | `Row` | `Potential of a point mass or charge` | `phi(r) = -G*M/r (gravity) or k*q/r (Coulomb); field g = -G*M/r**2 r_hat, E = k*q/r**2 r_hat` |
| 2102 | `51138f81` | `Row` | `Thin spherical shell (radius R, mass M)` | `potential -G*M/r for r >= R, constant -G*M/R for r <= R; field zero inside (Newton shell theorem), G*M/r**2 outside` |
| 2103 | `1715b791` | `Row` | `Solid uniform sphere (radius R, mass M)` | `potential -G*M/r for r >= R; -G*M*(3*R**2 - r**2)/(2*R**3) for r <= R; field magnitude G*M*r/R**3 inside; gravitational binding energy 3*G*M**2/(5*R)` |
| 2104 | `419a21e9` | `Row` | `Uniformly charged sphere` | `E = k*Q*r/R**3 (r < R), k*Q/r**2 (r > R); potential k*Q*(3*R**2 - r**2)/(2*R**3) inside, k*Q/r outside; electrostatic energy 3*k*Q**2/(5*R)` |
| 2105 | `091e45de` | `Row` | `Infinite line charge/mass (density lambda)` | `field magnitude 2*k*lambda/r (E) or 2*G*lambda/r (g); potential -2*k*lambda*ln(r/r0)` |
| 2106 | `135ce4ce` | `Row` | `Infinite plane sheet (density sigma)` | `E = sigma/(2*eps0) on each side; parallel plate capacitor E = sigma/eps0 between the plates, C = eps0*A/d` |
| 2107 | `826ac0b5` | `Row` | `Thin ring (radius a) on the axis` | `potential -G*M/sqrt(a**2 + z**2) (or k*Q/sqrt(a**2 + z**2)); axial field magnitude G*M*z/(a**2 + z**2)**(3/2)` |
| 2108 | `f6dedb6e` | `Row` | `Thin disk (radius a, surface density sigma) on the axis` | `potential 2*pi*G*sigma*(\|z\| - sqrt(z**2 + a**2)); axial field 2*pi*G*sigma*(1 - \|z\|/sqrt(z**2 + a**2)) toward the disk` |
| 2109 | `59dbedad` | `Row` | `Finite line segment (length L, density lambda)` | `potential at perpendicular distance d from the midpoint: -G*lambda*ln((sqrt(L**2/4 + d**2) + L/2)/(sqrt(L**2/4 + d**2) - L/2))` |
| 2110 | `93d87e13` | `Row` | `Solid cylinder on the axis` | `field of a cylinder (radius a, length L, density rho) at axial distance z from the near end follows by integrating the disk field: g = 2*pi*G*rho*(L + sqrt(z**2 + a**2) - sqrt((z + L)**2 + a**2))` |
| 2111 | `75db9c53` | `Row` | `Electric dipole` | `phi = p*cos(theta)/(4*pi*eps0*r**2); E_r = 2*p*cos(theta)/(4*pi*eps0*r**3), E_theta = p*sin(theta)/(4*pi*eps0*r**3)` |
| 2112 | `a21baff5` | `Row` | `Multipole expansion` | `1/\|r - r'\| = sum_(l>=0) (r'**l/r**(l+1))*P_l(cos(gamma)) for r > r'; phi(r) = sum_(l,m) (4*pi/(2*l+1))*q_lm*Y_lm(theta, phi)/r**(l+1)` |
| 2113 | `e99b923e` | `Row` | `Poisson equation and Green function` | `nabla**2 phi = -rho/eps0 has solution phi(r) = (1/(4*pi*eps0)) * integral rho(r')/\|r - r'\| dV'; Green function in R**3: G = 1/(4*pi*\|r - r'\|), in R**2: -ln\|r - r'\|/(2*pi), in R**n: 1/((n - 2)*S_(n-1)*\|r - r'\|**(n-2))` |
| 2114 | `04149024` | `Row` | `Coulomb self-energy of a continuous charge` | `U = (1/2) integral rho*phi dV = (eps0/2) integral \|E\|**2 dV` |
| 2115 | `fd3d5ce6` | `Row` | `Gauss law` | `oint E . dA = Q_enc/eps0; gravitational form: oint g . dA = -4*pi*G*M_enc` |
| 2116 | `083e5987` | `Row` | `Biot-Savart law` | `B(r) = (mu0/(4*pi)) * integral I dl' x (r - r')/\|r - r'\|**3` |
| 2117 | `f369395d` | `Row` | `Straight finite wire` | `B = mu0*I*(sin(a2) - sin(a1))/(4*pi*d) at perpendicular distance d, angles a1, a2 to the ends; infinite wire B = mu0*I/(2*pi*d)` |
| 2118 | `04c0f909` | `Row` | `Circular current loop on its axis` | `B_z = mu0*I*a**2/(2*(a**2 + z**2)**(3/2)); at the center B = mu0*I/(2*a)` |
| 2119 | `ccb201a6` | `Row` | `Solenoid` | `B = mu0*n*I inside an infinite solenoid (n turns per unit length); finite solenoid on the axis B = (mu0*n*I/2)*(cos(a1) + cos(a2))` |
| 2120 | `f4398619` | `Row` | `Helmholtz coil` | `two loops radius a separated by a: B at the midpoint = (4/5)**(3/2)*mu0*I/a = 0.7155*mu0*I/a (uniform to O(z**4))` |
| 2121 | `efed58db` | `Row` | `Ampere law` | `oint B . dl = mu0*I_enc` |
| 2122 | `b9bcea2e` | `Row` | `Magnetic vector potential` | `A(r) = (mu0/(4*pi)) * integral J(r')/\|r - r'\| dV'; B = curl A; Coulomb gauge div A = 0` |
| 2123 | `c7bae9e6` | `Row` | `Poisson kernel for the disk` | `u(r, t) = (1/(2*pi)) * integral(0..2*pi) (1 - r**2)/(1 - 2*r*cos(t - s) + r**2) f(s) ds solves the Laplace equation in the unit disk with boundary value f (r < 1)` |
| 2124 | `b9e5925f` | `Row` | `Poisson kernel for the upper half-plane` | `u(x, y) = (1/pi) * integral(-inf..inf) y/((x - s)**2 + y**2) f(s) ds (y > 0)` |
| 2125 | `14dbdeb1` | `Row` | `Poisson kernel for the ball in R**n` | `u(x) = ((1 - \|x\|**2)/S_(n-1)) * integral_(S**(n-1)) f(w)/\|x - w\|**n dS(w) (\|x\| < 1)` |
| 2126 | `817ff57f` | `Row` | `Poisson kernel integrates to 1` | `(1/(2*pi)) * integral(0..2*pi) (1 - r**2)/(1 - 2*r*cos(t) + r**2) dt = 1 (0 <= r < 1)` |
| 2127 | `b9010481` | `Row` | `Newton's theorem on spheres` | `average of 1/\|x - w\| over the unit sphere S**2 equals 1/max(\|x\|, 1)` |
| 2128 | `2d989f90` | `Row` | `Mean value property` | `harmonic u: u(x) = (1/\|S_r\|) integral_(S_r(x)) u dS = (1/V(B_r)) integral_(B_r(x)) u dV` |
| 2129 | `c98c37fa` | `Row` | `Poisson kernel numeric check (r = 0.6)` | `(1/(2*pi)) * integral(0..2*pi) P_r(t) dt = 1` |


#### P07.C13 Line, Surface and Volume Integrals, Vector-Calculus Theorems (extension)  (leaves 2130..2185, 56 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Arc length, area and curve integrals (numerically verified where marked)** | |
| 2130 | `08d8ffd8` | `Row` | `integral(0..1) sqrt(1 + 4*x**2) (arc length of y = x**2 on [0, 1])` | `(2*sqrt(5) + asinh(2))/4` |
| 2131 | `5c25c12d` | `Row` | `integral(0..1) sqrt(1 + (e**x - e**(-x))**2/4) (catenary y = cosh(x), arc length on [0, 1])` | `sinh(1)` |
| 2132 | `1c14b1d6` | `Row` | `integral(0..1) sqrt(1 + (9/4)*x) (semicubical parabola y = x**(3/2), arc length on [0, 1])` | `(8/27)*((13/4)**(3/2) - 1)` |
| 2133 | `dc28d407` | `Row` | `integral(0..2*pi) 2*abs(sin(x/2)) (cycloid x = t - sin t, y = 1 - cos t, one arch: length 8 (8*a for radius a), area 3*pi*a**2)` | `8` |
| 2134 | `fcf29007` | `Row` | `integral(0..pi) 2*cos(x/2) (half of the cardioid r = 1 + cos(t) (0 <= t <= pi); full length 8*a, full area 3*pi*a**2/2)` | `4` |
| 2135 | `bd22c5e1` | `Row` | `integral(0..2*pi) (1/2)*(1 + cos(x))**2 (cardioid area (1/2) integral r**2 dt)` | `3*pi/2` |
| 2136 | `9cfa2418` | `Row` | `integral(0..pi/2) 3*sin(x)*cos(x) (one quarter of the astroid x = cos(t)**3, y = sin(t)**3; full length 6*a)` | `3/2` |
| 2137 | `5034b4f9` | `Row` | `integral(0..2*pi) 3*sin(x)**2*cos(x)**4 (astroid area = 3*pi*a**2/8 (integral of x dy))` | `3*pi/8` |
| 2138 | `c9fde30c` | `Row` | `integral(0..2*pi) a*sqrt(1 + x**2) (Archimedean spiral r = a*t, arc length on [0, 2*pi])` | `a*(pi*sqrt(1 + 4*pi**2) + asinh(2*pi)/2)` |
| 2139 | `c8937f20` | `Row` | `integral(0..2*pi) sqrt(1 + b**2)*a*e**(b*x) (logarithmic spiral r = a*e**(b*t), arc length on [0, 2*pi])` | `a*sqrt(1 + b**2)*(e**(2*pi*b) - 1)/b` |
| 2140 | `46245fda` | `Row` | `integral(0..2*pi) sqrt(a**2 + b**2) (helix (a*cos t, a*sin t, b*t), one turn)` | `2*pi*sqrt(a**2 + b**2)` |
| 2141 | `2f9321e6` | `Row` | `integral(0..pi/4) 4/sqrt(cos(2*x)) (lemniscate r**2 = cos(2*t) (a = 1): total length 4*integral(0..pi/4) dt/sqrt(cos 2t) = 2*varpi = 5.2441151)` | `2*K(1/2)*sqrt(2)` |
| 2142 | `6463d3f6` | `Row` | `integral(0..pi/4) cos(2*x) (lemniscate area: (1/2) integral r**2 dt over one loop = a**2/2, total a**2)` | `1/2` |
| 2143 | `bf1accf1` | `Row` | `integral(0..2*pi) sqrt(a**2*sin(x)**2 + b**2*cos(x)**2) (ellipse perimeter (semi-axes a, b) = 4*max(a, b)*E(m), m = 1 - (min/max)**2)` | `4*max(a, b)*Ecomp(1 - min(a, b)**2/max(a, b)**2)` |
| 2144 | `9900f4a6` | `Row` | `integral(0..1) 2*pi*x*sqrt(1 + 4*x**2) (paraboloid z = x**2 + y**2 over the unit disk: area (surface of revolution of y = x**2))` | `(pi/6)*(5*sqrt(5) - 1)` |
| 2145 | `8924910f` | `Row` | `integral(-1..1) 2*pi*sqrt(1 - x**2)*(1/sqrt(1 - x**2)) (unit sphere area as surface of revolution 2*pi*y*sqrt(1 + y'**2) with y = sqrt(1 - x**2))` | `4*pi` |
| 2146 | `b95a8ba1` | `Row` | `integral(0..1) pi*x**2 (cone volume pi*r**2*h/3 with r = x, h = 1 (disk method))` | `pi/3` |
| 2147 | `5ff03081` | `Row` | `integral(1..inf) pi*(1/x)**2 (Gabriel's horn volume (y = 1/x, x >= 1))` | `pi` |
| 2148 | `e6a878b7` | `Row` | `Arc length of a graph` | `L = integral(a..b) sqrt(1 + f'(x)**2) dx; parametric L = integral sqrt(x'(t)**2 + y'(t)**2) dt; polar L = integral sqrt(r**2 + r'(t)**2) dt; space curve L = integral \|r'(t)\| dt` |
| 2149 | `51f5d4ad` | `Row` | `Curvature and torsion` | `kappa = \|r' x r''\|/\|r'\|**3; plane graph kappa = \|f''\|/(1 + f'**2)**(3/2); torsion tau = (r' . (r'' x r'''))/\|r' x r''\|**2` |
| 2150 | `7518ad48` | `Row` | `Total curvature (Fenchel)` | `integral kappa ds >= 2*pi for closed space curves, = 2*pi for plane convex curves; Gauss-Bonnet for plane: integral kappa ds = 2*pi*(turning number)` |
| 2151 | `18383064` | `Row` | `Area enclosed by a plane curve` | `A = (1/2) oint (x dy - y dx) = oint x dy = -oint y dx; polar A = (1/2) integral r**2 dt` |
| 2152 | `47527c71` | `Row` | `Shoelace formula` | `polygon area A = (1/2) \|sum_(i=1..n) (x_i*y_(i+1) - x_(i+1)*y_i)\| (vertices in order, indices mod n)` |
| 2153 | `686ebc79` | `Row` | `Area of a surface of revolution` | `about the x-axis S = 2*pi*integral(a..b) f(x)*sqrt(1 + f'(x)**2) dx; parametric S = 2*pi*integral y(t)*sqrt(x'**2 + y'**2) dt` |
| 2154 | `240247c1` | `Row` | `Surface area of a graph` | `S = double integral sqrt(1 + f_x**2 + f_y**2) dx dy; parametric S = double integral \|r_u x r_v\| du dv; implicit F(x, y, z) = 0: S = double integral \|grad F\|/\|F_z\| dx dy` |
| 2155 | `869be5a5` | `Row` | `Surface area of a sphere and torus (parametric)` | `sphere \|r_theta x r_phi\| = R**2*sin(theta), S = 4*pi*R**2; torus \|r_u x r_v\| = r*(R + r*cos(u)), S = 4*pi**2*R*r` |
| 2156 | `4c7435ea` | `Row` | `Helicoid and catenoid` | `helicoid r(u, v) = (u*cos v, u*sin v, c*v): \|r_u x r_v\| = sqrt(u**2 + c**2); catenoid x = c*cosh(v/c): both minimal surfaces (H = 0), local isometry between them` |
| 2157 | `3f9b023c` | `Row` | `Surface area of the cone` | `lateral S = pi*r*sqrt(r**2 + h**2) = pi*r*l; sector unrolling angle 2*pi*r/l` |
| 2158 | `9f60f4e3` | `Row` | `Scalar line integral` | `integral_C f ds = integral(a..b) f(r(t))*\|r'(t)\| dt, independent of parametrization and orientation` |
| 2159 | `72f03670` | `Row` | `Vector line integral (work)` | `integral_C F . dr = integral(a..b) F(r(t)) . r'(t) dt, changes sign under reversal of orientation` |
| 2160 | `46884108` | `Row` | `Scalar surface integral` | `double integral_S f dS = double integral_D f(r(u, v))*\|r_u x r_v\| du dv` |
| 2161 | `903bc272` | `Row` | `Flux integral` | `double integral_S F . n dS = double integral_D F(r(u, v)) . (r_u x r_v) du dv (orientation from r_u x r_v)` |
| 2162 | `1d751523` | `Row` | `Volume integral` | `triple integral_V f dV = integral integral integral f(x(u))*\|det(dx/du)\| du` |
| 2163 | `e61c5d72` | `Row` | `Fundamental theorem for line integrals` | `integral_C grad(phi) . dr = phi(r(b)) - phi(r(a)); closed curves give 0` |
| 2164 | `6bca116c` | `Row` | `Conservative field test` | `F = (P, Q) on a simply connected domain is conservative iff dP/dy = dQ/dx; in R**3 iff curl F = 0; then phi(x, y) = integral(x0..x) P(s, y0) ds + integral(y0..y) Q(x, t) dt` |
| 2165 | `671eb0b8` | `Row` | `Green theorem (circulation form)` | `oint_(dD) (P dx + Q dy) = double integral_D (dQ/dx - dP/dy) dA (D bounded by a positively oriented piecewise smooth simple closed curve)` |
| 2166 | `15778a78` | `Row` | `Green theorem (flux form)` | `oint_(dD) (P dy - Q dx) = double integral_D (dP/dx + dQ/dy) dA, i.e. oint F . n ds = double integral div F dA` |
| 2167 | `1171f71e` | `Row` | `Green identities` | `integral_V (u*laplacian(v) + grad u . grad v) dV = oint_(dV) u*(dv/dn) dS; integral_V (u*laplacian(v) - v*laplacian(u)) dV = oint_(dV) (u*dv/dn - v*du/dn) dS` |
| 2168 | `defb9140` | `Row` | `Stokes theorem` | `oint_(dS) F . dr = double integral_S (curl F) . n dS (oriented compatibly: right-hand rule)` |
| 2169 | `ad7c9ec4` | `Row` | `Gauss divergence theorem` | `oint_(dV) F . n dS = triple integral_V div F dV (outward normal, V bounded with piecewise smooth boundary)` |
| 2170 | `da5f50a0` | `Row` | `Generalized Stokes theorem` | `integral_(dM) omega = integral_M d(omega) (oriented compact manifold M with boundary, omega smooth (n-1)-form)` |
| 2171 | `4f687d94` | `Row` | `Kelvin-Stokes, Gauss, Green as special cases` | `k = 1 (n = 2, 3): Stokes/Green; k = 2: divergence theorem; k = 0: fundamental theorem of calculus` |
| 2172 | `9d90320a` | `Row` | `Cauchy-Riemann links` | `f = u + i*v analytic iff u_x = v_y, u_y = -v_x; then oint f dz = oint (u dx - v dy) + i*oint (v dx + u dy) = 0 by Green's theorem on simply connected domains` |
| 2173 | `8a8e52a5` | `Row` | `Cauchy theorem from Green` | `oint f dz = 2*i * double integral (df/dz_bar) dA (Pompeiu formula form), zero for analytic f (df/dz_bar = 0)` |
| 2174 | `20a232ad` | `Row` | `Complex line integral` | `integral_C f(z) dz = integral(a..b) f(gamma(t))*gamma'(t) dt; oint_(\|z - a\| = r) (z - a)**n dz = 2*pi*i if n = -1, else 0 (integer n)` |
| 2175 | `edcfc324` | `Row` | `Divergence and curl in curvilinear coordinates` | `cylindrical div F = (1/r) d(r*F_r)/dr + (1/r) dF_t/dt + dF_z/dz; spherical div F = (1/r**2) d(r**2*F_r)/dr + (1/(r*sin(theta))) d(sin(theta)*F_theta)/dtheta + (1/(r*sin(theta))) dF_phi/dphi` |
| 2176 | `3a3eba8a` | `Row` | `Flux of the radial field through a sphere` | `oint r_hat/r**2 . n dS = 4*pi (solid angle of the full sphere); flux through any closed surface enclosing the origin is 4*pi, and 0 if the origin is outside` |
| 2177 | `effe145f` | `Row` | `Flux of position vector` | `oint_(dV) r . n dS = 3*Vol(V) (divergence 3); circulation of F = (-y, x)/2 around a plane curve = area enclosed` |
| 2178 | `1fe4e791` | `Row` | `Circulation of a rigid rotation` | `F = omega x r: curl F = 2*omega, circulation around a loop of area A with normal n is 2*omega.n*A` |
| 2179 | `168bb2aa` | `Row` | `Flux of a constant field` | `oint F . n dS = 0 over closed surfaces for constant F (div F = 0); flux through a flat surface of area A with normal n is F . n * A` |
| 2180 | `be9ab441` | `Row` | `Helmholtz decomposition` | `F = -grad(phi) + curl(A) with phi = (1/(4*pi)) integral div F(r')/\|r - r'\| dV', A = (1/(4*pi)) integral curl F(r')/\|r - r'\| dV' (F decaying at infinity)` |
| 2181 | `9430bfaf` | `Row` | `Solid angle` | `Omega = double integral_S (r . n)/\|r\|**3 dS; for a cone of half-angle a: 2*pi*(1 - cos(a)); full sphere 4*pi; a small disk of area A at distance d on axis: A/d**2; a rectangle a x b at height h over its corner: atan(a*b/(h*sqrt(a**2 + b**2 + h**2)))` |
| 2182 | `faa1e5b9` | `Row` | `Gauss-Bonnet theorem` | `integral_M K dA + integral_(dM) k_g ds = 2*pi*chi(M); for closed surfaces integral K dA = 2*pi*chi (sphere 4*pi, torus 0)` |
| 2183 | `1a57f827` | `Row` | `Gaussian curvature of standard surfaces` | `sphere K = 1/R**2; cylinder 0; torus K = cos(u)/(r*(R + r*cos(u))); pseudosphere K = -1/a**2; hyperboloid of one sheet K < 0` |
| 2184 | `402b543c` | `Row` | `Coarea formula` | `integral_(R**n) f \|grad u\| dx = integral_R (integral_(u = t) f dH**(n-1)) dt (u Lipschitz)` |
| 2185 | `14cd5e1a` | `Row` | `Divergence theorem for a ball` | `integral_(B_r) laplacian(u) dV = oint_(S_r) du/dn dS; d/dr (mean value of u on S_r) = (1/(S_(n-1) r**(n-1))) integral_(B_r) laplacian(u) dV` |


#### P07.C14 Numerical Integration - Quadrature Rules, Nodes, Weights and Error Terms (extension)  (leaves 2186..2275, 90 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Newton-Cotes rules (h = (b - a)/n) with error terms** | |
| 2186 | `c0e08b73` | `Row` | `Rectangle / left-right rule` | `integral(a..b) f ~ h*sum_(i=0..n-1) f(a + i*h); error (b - a)*h*f'(xi)/2 (first order)` |
| 2187 | `995f13e7` | `Row` | `Midpoint rule` | `M = h*sum_(i=0..n-1) f(a + (i + 1/2)*h); integral - M = (b - a)*h**2*f''(xi)/24` |
| 2188 | `bc6e2645` | `Row` | `Trapezoid rule` | `T = h*(f_0/2 + f_1 + ... + f_(n-1) + f_n/2); integral - T = -(b - a)*h**2*f''(xi)/12` |
| 2189 | `6668e6a3` | `Row` | `Simpson rule (n even)` | `S = (h/3)*(f_0 + 4*f_1 + 2*f_2 + 4*f_3 + ... + 4*f_(n-1) + f_n); integral - S = -(b - a)*h**4*f''''(xi)/180` |
| 2190 | `2a6d6d60` | `Row` | `Simpson 3/8 rule` | `(3*h/8)*(f_0 + 3*f_1 + 3*f_2 + f_3) on [a, a + 3h]; error -(3/80)*h**5*f''''(xi)` |
| 2191 | `204941b6` | `Row` | `Boole rule` | `(2*h/45)*(7*f_0 + 32*f_1 + 12*f_2 + 32*f_3 + 7*f_4) on [a, a + 4h]; error -(8/945)*h**7*f**(6)(xi)` |
| 2192 | `887891a5` | `Row` | `Newton-Cotes closed rules, weights` | `n = 1: 1/2, 1/2; n = 2: 1/6, 4/6, 1/6; n = 3: 1/8, 3/8, 3/8, 1/8; n = 4: 7/90, 32/90, 12/90, 32/90, 7/90; n = 5: 19/288, 75/288, 50/288, 50/288, 75/288, 19/288 (times b - a)` |
| 2193 | `5704cde0` | `Row` | `Newton-Cotes degree of exactness` | `closed rule with n + 1 points is exact for degree n (n odd) or n + 1 (n even); weights have mixed signs for n >= 8 (unstable)` |
| 2194 | `2d5b6814` | `Row` | `Newton-Cotes open rules` | `midpoint: integral(x0..x2) f = 2*h*f_1 + h**3*f''(xi)/3; two-point: integral(x0..x3) f = (3*h/2)*(f_1 + f_2) + (3/4)*h**3*f''(xi); Milne: integral(x0..x4) f = (4*h/3)*(2*f_1 - f_2 + 2*f_3) + (14/45)*h**5*f''''(xi)` |
| 2195 | `03a8fc9d` | `Row` | `Composite trapezoid error (Euler-Maclaurin)` | `T_h - integral = sum_(k=1..m) B_(2k)*h**(2k)/(2k)! * (f**(2k-1)(b) - f**(2k-1)(a)) + R_m, B_2 = 1/6, B_4 = -1/30, B_6 = 1/42` |
| 2196 | `381b5d1b` | `Row` | `Euler-Maclaurin formula` | `sum_(i=a..b) f(i) = integral(a..b) f dx + (f(a) + f(b))/2 + sum_(k=1..m) B_(2k)/(2k)! * (f**(2k-1)(b) - f**(2k-1)(a)) + R_m, with \|R_m\| <= (2*zeta(2m)/(2*pi)**(2m)) * integral(a..b) \|f**(2m)(x)\| dx` |
| 2197 | `c547f818` | `Row` | `Trapezoid for periodic functions` | `if f is analytic and periodic then T_n converges geometrically: error = O(e**(-a*n)) in a strip of half-width a; for f in C**k periodic: O(n**(-k-1))` |
| 2198 | `45377a31` | `Row` | `Trapezoid on the real line for analytic f` | `integral(-inf..inf) f dx - h*sum_(n) f(n*h) = O(e**(-2*pi*d/h)) for f analytic and integrable in the strip \|Im z\| < d` |
| 2199 | `e6e2cf92` | `Row` | `Richardson extrapolation` | `if A(h) = A + c_1*h**p + c_2*h**(2p) + ... then (2**p*A(h/2) - A(h))/(2**p - 1) = A + O(h**(2p)) (p the order of the leading error)` |
| 2200 | `13416b77` | `Row` | `Romberg integration` | `R(k, 0) = trapezoid with 2**k panels; R(k, m) = (4**m*R(k, m-1) - R(k-1, m-1))/(4**m - 1); R(k, 1) = Simpson, R(k, 2) = Boole; error O(h**(2m+2))` |
| 2201 | `f1ba89ce` | `Row` | `Aitken delta-squared / Bulirsch-Stoer` | `extrapolation in h**2 (or h) from sequence A(h_i) by rational or polynomial extrapolation to h = 0` |
| 2202 | `b8f0f342` | `Row` | `Adaptive Simpson` | `accept the interval if \|S(a, c) + S(c, b) - S(a, b)\| <= 15*eps; error estimate (S_2 - S_1)/15 gives Richardson-improved value S_2 + (S_2 - S_1)/15` |
| 2203 | `1a919dfc` | `Row` | `Adaptive Gauss-Kronrod` | `error estimate \|G_n - K_(2n+1)\|, bisect the interval with the largest error until total error < tolerance (QUADPACK qags with epsilon-algorithm extrapolation)` |
| | | | **Gauss-Legendre rule: nodes x_i (roots of P_n), weights w_i = 2/((1 - x_i**2)*P_n'(x_i)**2) on [-1, 1]** | |
| 2204 | `9517a2a3` | `Row` | `Gauss-Legendre n = 1` | `node 0, weight 2 (midpoint rule); exact to degree 1` |
| 2205 | `9617a436` | `Row` | `Gauss-Legendre n = 2` | `nodes +-1/sqrt(3) = +-0.5773502692, weights 1, 1; exact to degree 3` |
| 2206 | `9717a5c9` | `Row` | `Gauss-Legendre n = 3` | `nodes 0, +-sqrt(3/5) = +-0.7745966692, weights 8/9, 5/9; exact to degree 5` |
| 2207 | `9817a75c` | `Row` | `Gauss-Legendre n = 4` | `nodes +-0.3399810436, +-0.8611363116, weights 0.6521451549, 0.3478548451 (= (18 +- sqrt(30))/36); exact to degree 7` |
| 2208 | `9917a8ef` | `Row` | `Gauss-Legendre n = 5` | `nodes 0, +-0.5384693101, +-0.9061798459, weights 0.5688888889 (= 128/225), 0.4786286705, 0.2369268851; exact to degree 9` |
| 2209 | `577d53a5` | `Row` | `Gauss-Legendre error` | `integral - G_n = (b - a)**(2n+1)*(n!)**4/((2n + 1)*((2n)!)**3) * f**(2n)(xi); general interval x = (a + b)/2 + (b - a)*t/2, weights scale by (b - a)/2` |
| 2210 | `c03abc00` | `Row` | `Check: Gauss-Legendre n = 3, integral x**4 over [-1, 1]` | `2/5 (exact: rule integrates x**4 exactly, 4 <= 5)` |
| 2211 | `c5e7e995` | `Row` | `Check: Gauss-Legendre n = 4, integral x**6 over [-1, 1]` | `2/7 (exact since 6 <= 7)` |
| 2212 | `4471d616` | `Row` | `Check: Gauss-Legendre n = 5, integral x**8 over [-1, 1]` | `2/9 (exact since 8 <= 9)` |
| 2213 | `b6dac253` | `Row` | `Gauss-Chebyshev (first kind)` | `integral(-1..1) f(x)/sqrt(1 - x**2) dx ~ (pi/n)*sum_(k=1..n) f(cos((2k - 1)*pi/(2n))); error pi*f**(2n)(xi)/(2**(2n-1)*(2n)!)` |
| 2214 | `9411393d` | `Row` | `Gauss-Chebyshev (second kind)` | `integral(-1..1) f(x)*sqrt(1 - x**2) dx ~ (pi/(n + 1))*sum_(k=1..n) sin(k*pi/(n + 1))**2*f(cos(k*pi/(n + 1)))` |
| 2215 | `e7394d33` | `Row` | `Gauss-Jacobi` | `integral(-1..1) (1 - x)**a*(1 + x)**b*f(x) dx ~ sum w_i*f(x_i), x_i roots of P_n^(a, b); handles endpoint singularities of algebraic type (a, b > -1)` |
| 2216 | `fd2b69c4` | `Row` | `Gauss-Laguerre` | `integral(0..inf) e**(-x)*x**a*f(x) dx ~ sum w_i*f(x_i), x_i roots of L_n^(a); n = 2: nodes 2 - sqrt(2), 2 + sqrt(2), weights (2 + sqrt(2))/4, (2 - sqrt(2))/4` |
| 2217 | `7062519e` | `Row` | `Gauss-Laguerre n = 3` | `nodes 0.4157745568, 2.2942803603, 6.2899450829; weights 0.7110930099, 0.2785177336, 0.0103892565 (a = 0)` |
| 2218 | `c8f1fb8d` | `Row` | `Gauss-Hermite` | `integral(-inf..inf) e**(-x**2)*f(x) dx ~ sum w_i*f(x_i), x_i roots of H_n; n = 2: +-1/sqrt(2), weights sqrt(pi)/2; n = 3: 0, +-sqrt(3/2), weights 2*sqrt(pi)/3, sqrt(pi)/6; n = 4: +-0.5246476233, +-1.6506801239, weights 0.8049140900, 0.0813128354` |
| 2219 | `dc592c9a` | `Row` | `Gauss-Hermite (probabilists)` | `integral f(x)*e**(-x**2/2) dx/sqrt(2*pi) ~ sum w_i*f(x_i) with He_n roots; n = 2: +-1, weights 1/2; n = 3: 0, +-sqrt(3), weights 2/3, 1/6` |
| 2220 | `543fc925` | `Row` | `Check: Gauss-Hermite n = 3, integral x**4*e**(-x**2) = 3*sqrt(pi)/4` | `3*sqrt(pi)/4 (exact since 4 <= 5)` |
| 2221 | `bc862b6a` | `Row` | `Check: Gauss-Laguerre n = 2, integral x**3*e**(-x) = 6` | `6 (exact since 3 <= 3)` |
| 2222 | `abc8b5f2` | `Row` | `Check: Gauss-Laguerre n = 3, integral x**5*e**(-x) = 120` | `120 (exact since 5 <= 5)` |
| 2223 | `2f35e6ef` | `Row` | `Gauss-Lobatto (endpoints included)` | `n points exact to degree 2n - 3; n = 3: nodes -1, 0, 1, weights 1/3, 4/3, 1/3 (Simpson); n = 4: +-1, +-1/sqrt(5), weights 1/6, 5/6; n = 5: 0, +-sqrt(3/7), +-1, weights 32/45, 49/90, 1/10` |
| 2224 | `3811055a` | `Row` | `Gauss-Radau (one endpoint)` | `n points exact to degree 2n - 2; n = 2 (endpoint -1): nodes -1, 1/3, weights 1/2, 3/2; n = 3: nodes -1, (1 - sqrt(6))/5, (1 + sqrt(6))/5, weights 2/9, (16 + sqrt(6))/18, (16 - sqrt(6))/18` |
| 2225 | `40c665ff` | `Row` | `Check: Gauss-Radau n = 2 exact for x**2 on [-1, 1]` | `2/3 (exact since 2 <= 2)` |
| 2226 | `b7d7de79` | `Row` | `Check: Gauss-Lobatto n = 4 exact for x**4` | `2/5 (exact since 4 <= 5)` |
| 2227 | `0ab38fe2` | `Row` | `Gauss-Kronrod G7-K15` | `15-point Kronrod rule (nodes 0, +-0.2077849550, +-0.4058451514, +-0.5860872355, +-0.7415311856, +-0.8648644234, +-0.9491079123, +-0.9914553711) reuses the 7 Gauss nodes; the Gauss-Kronrod difference estimates the error` |
| 2228 | `b114b961` | `Row` | `Gauss-Kronrod G3-K7` | `K7 nodes 0, +-0.4342437493, +-0.7745966692, +-0.9604912687, weights 0.4509165387, 0.4013974148, 0.2684880899, 0.1046562260; the 3-point Gauss rule (nodes 0, +-0.7745966692) is embedded` |
| 2229 | `9ff90e8a` | `Row` | `Check: Kronrod K7 integrates x**10 over [-1, 1] exactly` | `2/11 (degree of exactness is at least 3n + 1 = 10 for n = 3, in fact 3n + 2 = 11 for odd n)` |
| 2230 | `5b512495` | `Row` | `Gauss-Kronrod degree of exactness` | `K_(2n+1) is exact to degree 3n + 1 (n even) or 3n + 2 (n odd)` |
| 2231 | `7d04081f` | `Row` | `Patterson nested rules` | `sequence of nested Gauss-Kronrod-type extensions with 1, 3, 7, 15, 31, 63, 127, 255 points; the 255-point rule is exact for degree 383; each step reuses all previous nodes` |
| 2232 | `ec1bee19` | `Row` | `Clenshaw-Curtis rule` | `nodes x_k = cos(k*pi/n), k = 0..n; weights from the discrete cosine expansion w_k = (c_k/n)*(1 - sum_(j=1..floor(n/2)) b_j*cos(2*j*k*pi/n)/(4*j**2 - 1)) with b_j = 1 (j = n/2), 2 otherwise, c_k = 1 (k = 0, n), 2 otherwise; exact to degree n; n = 2: weights 1/3, 4/3, 1/3` |
| 2233 | `87127fa1` | `Row` | `Clenshaw-Curtis vs Gauss` | `for analytic f the error is comparable to Gauss-Legendre with about half the points (Trefethen); nested under n -> 2n; FFT-computable in O(n log n)` |
| 2234 | `6698e508` | `Row` | `Fejer rules` | `first rule: nodes x_k = cos((2k - 1)*pi/(2n)), weights w_k = (2/n)*(1 - 2*sum_(j=1..floor(n/2)) cos(j*(2k - 1)*pi/n)/(4*j**2 - 1)); second rule: nodes cos(k*pi/n), k = 1..n-1 (interior of Clenshaw-Curtis); all weights positive` |
| 2235 | `6f60ba5a` | `Row` | `Check: Clenshaw-Curtis n = 4 exact for x**4` | `2/5 (weights 1/15, 8/15, 4/5, 8/15, 1/15 at nodes 1, cos(pi/4), 0, -cos(pi/4), -1)` |
| 2236 | `32d42d0b` | `Row` | `Double-exponential (tanh-sinh)` | `x = tanh((pi/2)*sinh(t)), dx/dt = (pi/2)*cosh(t)/cosh((pi/2)*sinh(t))**2; integral(-1..1) f dx = h*sum_k w_k*f(x_k) with doubly exponential decay of weights: error O(e**(-c*n/ln n)); handles endpoint singularities` |
| 2237 | `dd7824d9` | `Row` | `Exp-sinh and sinh-sinh` | `[0, inf): x = exp((pi/2)*sinh(t)); (-inf, inf): x = sinh((pi/2)*sinh(t)); Gauss-type convergence for integrands analytic in the interior and algebraic/exponential decay` |
| 2238 | `fe2bb66b` | `Row` | `IMT / variable transformation` | `x = phi(t) = integral_0^t exp(-1/(s(1-s))) ds / const makes all endpoint derivatives vanish, giving fast trapezoid convergence for integrands with endpoint singularities` |
| 2239 | `75bc2909` | `Row` | `Gauss quadrature via eigenvalues (Golub-Welsch)` | `nodes are the eigenvalues of the Jacobi matrix with diagonal a_k and off-diagonal sqrt(b_k) from the three-term recurrence p_(k+1) = (x - a_k)*p_k - b_k*p_(k-1); weights w_i = mu_0*v_(i1)**2 (first component of the normalized eigenvector)` |
| 2240 | `2e495b3a` | `Row` | `Modified moments / Stieltjes procedure` | `recurrence coefficients of orthogonal polynomials for a weight w follow from discretized Stieltjes or Chebyshev algorithm; Gautschi software for non-classical weights` |
| | | | **Oscillatory, singular, multidimensional and stochastic quadrature** | |
| 2241 | `dfadc2d5` | `Row` | `Filon quadrature` | `integral(a..b) f(x)*cos(w*x) dx with f replaced by a piecewise quadratic interpolant on 2n panels: h*(alpha*(f_b*sin(w*b) - f_a*sin(w*a)) + beta*C_even + gamma*C_odd), theta = w*h, alpha = (theta**2 + theta*sin(theta)*cos(theta) - 2*sin(theta)**2)/theta**3, beta = 2*(theta*(1 + cos(theta)**2) - 2*sin(theta)*cos(theta))/theta**3, gamma = 4*(sin(theta) - theta*cos(theta))/theta**3` |
| 2242 | `cfde5ee1` | `Row` | `Filon limit theta -> 0` | `alpha -> 0, beta -> 2/3, gamma -> 4/3 (Simpson weights), so Filon reduces to Simpson for small w*h` |
| 2243 | `b0862d9c` | `Row` | `Levin collocation` | `integral f(x)*e**(i*w*x) dx = [p(x)*e**(i*w*x)] with p solving p' + i*w*g'*p = f by collocation; error decreases as w grows (cost independent of frequency)` |
| 2244 | `deabd314` | `Row` | `Levin-type and steepest descent` | `for integral f(x)*e**(i*w*g(x)) dx, deformation into the complex plane gives O(w**(-1/2)) stationary-point contributions and O(w**(-k)) endpoint contributions; Filon-Clenshaw-Curtis combines exactness for the oscillator with CC nodes` |
| 2245 | `4bee1d26` | `Row` | `Method of stationary phase` | `integral f(x)*e**(i*w*g(x)) dx ~ sqrt(2*pi/(w*\|g''(x0)\|))*f(x0)*e**(i*w*g(x0) + i*pi*sign(g''(x0))/4) (w -> inf, g'(x0) = 0)` |
| 2246 | `9b0c5884` | `Row` | `Laplace method` | `integral e**(-w*h(x)) f(x) dx ~ f(x0)*e**(-w*h(x0))*sqrt(2*pi/(w*h''(x0))) (h has a unique interior minimum at x0, h''(x0) > 0, w -> inf)` |
| 2247 | `c40fbbc7` | `Row` | `Watson lemma` | `integral(0..inf) e**(-w*t)*t**(a-1)*f(t) dt ~ sum_(n>=0) f**(n)(0)*Gamma(a + n)/(n!*w**(a + n)) (w -> inf, a > 0)` |
| 2248 | `4558d9af` | `Row` | `Endpoint singularities by substitution` | `for f(x) = x**a*g(x) on [0, 1] use x = t**(1/(a+1)) (or Gauss-Jacobi); for logarithmic singularities use x = t**m with m large or product integration` |
| 2249 | `62375ce0` | `Row` | `Duffy transformation` | `singularity at the corner of a triangle is removed by (x, y) = (u, u*v) with Jacobian u; for 1/\|x\| kernels in 2D: integral over the triangle 0 <= y <= x <= 1 of g(x, y)/sqrt(x**2 + y**2) dy dx = integral(0..1) integral(0..1) g(u, u*v)/sqrt(1 + v**2) du dv` |
| 2250 | `5c1d267d` | `Row` | `Cauchy principal value quadrature` | `PV integral f(x)/(x - c) dx via subtraction: integral (f(x) - f(c))/(x - c) dx + f(c)*ln((b - c)/(c - a)); Gauss-Chebyshev with the weight 1/sqrt(1 - x**2) handles PV of Chebyshev-weighted integrals exactly (Hunter, Gauss-Kronrod-Patterson for PV)` |
| 2251 | `0c3b6e5b` | `Row` | `Hadamard finite part quadrature` | `f.p. integral f(x)/(x - c)**2 dx by differentiating the PV rule (Kutt, Hunter) or product integration with splines` |
| 2252 | `f2aca86e` | `Row` | `Product integration` | `integral w(x)*f(x) dx ~ sum w_i*f(x_i) with weights from exact integration of the interpolation polynomial against w (singular w, oscillatory w)` |
| 2253 | `074bc604` | `Row` | `Tensor-product rule` | `Q_d(f) = (Q_1 x ... x Q_1)(f) uses n**d points; error O(n**(-r)) per direction but cost exponential in d (curse of dimensionality)` |
| 2254 | `b20a4641` | `Row` | `Smolyak sparse grid` | `A(q, d) = sum_(q-d+1 <= \|i\| <= q) (-1)**(q - \|i\|)*binom(d - 1, q - \|i\|)*(Q_(i_1) x ... x Q_(i_d)); N = O(2**q*q**(d-1)) points; error O(N**(-r)*(log N)**((d-1)*(r+1))) for mixed smoothness r` |
| 2255 | `c5541f13` | `Row` | `Cubature (Gauss product / Stroud / Genz-Malik)` | `degree-m exact formulas on the simplex, cube, ball and sphere with positive weights; Genz-Malik degree-7 rule uses 2**d + 2*d**2 + 2*d + 1 points` |
| 2256 | `066f30df` | `Row` | `Lebedev quadrature on the sphere` | `octahedral-symmetry rules with N points exact for spherical harmonics up to degree L (e.g. 26 points to L = 7, 302 points to L = 29)` |
| 2257 | `7c33af57` | `Row` | `Spherical designs` | `a spherical t-design is a point set with (1/N) sum f(x_i) = (1/S) integral f dS for all polynomials of degree <= t (icosahedron vertices form a 5-design on S**2)` |
| 2258 | `5061ed39` | `Row` | `Monte Carlo integration` | `I ~ (V/N) sum f(x_i), x_i uniform in a region of volume V; unbiased, standard error sigma_f*V/sqrt(N), independent of dimension (central limit theorem)` |
| 2259 | `ece35521` | `Row` | `Quasi-Monte Carlo` | `Koksma-Hlawka inequality \|I - (1/N) sum f(x_i)\| <= V_HK(f)*D*_N(x_1, ..., x_N); low-discrepancy sequences (Halton, Sobol, Faure, Niederreiter) have D*_N = O((log N)**d/N)` |
| 2260 | `68294744` | `Row` | `Discrepancy of van der Corput` | `N*D*_N <= ln(N)/(3*ln(2)) + 1 for the base-2 van der Corput sequence; radical inverse phi_b(n) = sum_k d_k*b**(-k-1) for n = sum_k d_k*b**k` |
| 2261 | `4930a857` | `Row` | `Halton and Sobol sequences` | `Halton uses distinct prime bases (2, 3, 5, ...) per coordinate; Sobol uses base 2 with direction numbers from primitive polynomials; both extensible, Sobol satisfies property A/A' in low dimension` |
| 2262 | `2cc39853` | `Row` | `Randomized QMC` | `random shifts (Cranley-Patterson), digital shifts and Owen scrambling give unbiased estimators with error variance O(N**(-3)*(log N)**(d-1)) for smooth f (Owen)` |
| 2263 | `4e2a978b` | `Row` | `Rank-1 lattice rule` | `Q(f) = (1/N) sum_(k=0..N-1) f(frac(k*z/N)), z in Z**d generating vector; Korobov z = (1, a, a**2, ...) mod N; worst-case error in the Korobov space of smoothness alpha: O(N**(-alpha/2 + eps)); component-by-component (CBC) construction` |
| 2264 | `15ba9656` | `Row` | `Importance sampling` | `I = integral f(x)*p(x) dx = E_q[f(X)*p(X)/q(X)] with X ~ q; optimal q* proportional to \|f\|*p with variance zero for f >= 0 (needs the answer); weights w = p/q, effective sample size (sum w)**2/(sum w**2)` |
| 2265 | `574931d3` | `Row` | `Control variates` | `I ~ (1/N) sum (f(x_i) - c*(g(x_i) - E g)), optimal c = Cov(f, g)/Var(g), variance reduced by the factor 1 - rho(f, g)**2` |
| 2266 | `10076589` | `Row` | `Antithetic variates` | `(1/(2N)) sum (f(x_i) + f(1 - x_i)) has variance (1 + rho)*Var(f)/(2N), rho = Corr(f(U), f(1 - U)) <= 0 for monotone f` |
| 2267 | `85515689` | `Row` | `Stratified sampling` | `split the domain into K strata with probabilities p_k, sample n_k points each: variance sum p_k**2*sigma_k**2/n_k, minimized by n_k proportional to p_k*sigma_k (Neyman allocation); never worse than plain MC` |
| 2268 | `9ea85165` | `Row` | `Latin hypercube sampling` | `one sample per stratum in every coordinate; Var(LHS) <= (N/(N - 1))*Var(plain MC) (Owen) and the additive part of f is integrated with variance o(1/N)` |
| 2269 | `84b09738` | `Row` | `Multilevel Monte Carlo` | `E[P_L] = E[P_0] + sum_(l=1..L) E[P_l - P_(l-1)]; with level variances V_l ~ 2**(-b*l) and cost C_l ~ 2**(c*l), total cost O(eps**(-2)) when b > c (Giles)` |
| 2270 | `67f51f86` | `Row` | `Markov chain Monte Carlo` | `Metropolis-Hastings accepts a proposal x' ~ q(x'\|x) with probability min(1, pi(x')*q(x\|x')/(pi(x)*q(x'\|x))); estimator variance sigma**2*tau_int/N with tau_int the integrated autocorrelation time` |
| 2271 | `72991e54` | `Row` | `Nested sampling and bridge sampling` | `evidence Z = integral L(theta)*pi(theta) dtheta = integral(0..1) L(X) dX with X the prior mass above a likelihood level; bridge sampling Z_1/Z_0 = E_(p_0)[alpha*q_1]/E_(p_1)[alpha*q_0] for any weight function alpha (unnormalized densities q_i, normalized p_i)` |
| 2272 | `02141931` | `Row` | `Spectral integration` | `integral(-1..1) f dx = sum_k a_k*I_k with Chebyshev coefficients f = sum a_k*T_k and I_k = 0 (k odd), 2/(1 - k**2) (k even); integral of T_k over [-1,1]: (1 + (-1)**k)/(1 - k**2)` |
| 2273 | `8c17ebc5` | `Row` | `Chebyshev antiderivative` | `integral T_n dx = T_(n+1)/(2*(n + 1)) - T_(n-1)/(2*(n - 1)) (n >= 2), integral T_0 dx = T_1, integral T_1 dx = T_2/4 + C (spectral integration matrix)` |
| 2274 | `baa2d7a3` | `Row` | `Interpolatory error constant` | `for polynomial interpolation at the Chebyshev-Lobatto points, \|f - p_n\|_inf <= (2/pi*ln(n) + 1)*dist(f, P_n); quadrature error <= 4*dist(f, P_(n)) when weights are positive` |
| 2275 | `5fe0543f` | `Row` | `Bernstein-ellipse convergence` | `for f analytic in the ellipse E_rho (foci +-1, semi-axes sum rho) with \|f\| <= M, Gauss and Clenshaw-Curtis errors are O(M*rho**(-2n)) and O(M*rho**(-n)) respectively` |


#### P07.C15 Measure-Theoretic, Generalized and Stochastic Integrals (extension)  (leaves 2276..2337, 62 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Riemann, Darboux, Stieltjes, Lebesgue and generalized integrals** | |
| 2276 | `84360499` | `Row` | `Riemann integral` | `f is Riemann integrable on [a, b] iff for every eps there is a partition P with U(f, P) - L(f, P) < eps iff f is bounded and its discontinuity set has Lebesgue measure zero (Lebesgue criterion)` |
| 2277 | `f76d6d5a` | `Row` | `Darboux sums` | `L(f, P) = sum m_i*(x_i - x_(i-1)), U(f, P) = sum M_i*(x_i - x_(i-1)); lower integral = sup_P L, upper integral = inf_P U; integrable iff equal` |
| 2278 | `8a5fd9b5` | `Row` | `Riemann-Stieltjes integral` | `integral f dg = lim sum f(t_i)*(g(x_i) - g(x_(i-1))); exists for f continuous and g of bounded variation; = integral f*g' dx if g is C1; integration by parts integral f dg + integral g df = f*g\|_a^b` |
| 2279 | `464164d6` | `Row` | `Riemann-Stieltjes with a step function` | `if g = sum c_k*H(x - a_k) then integral f dg = sum c_k*f(a_k) (f continuous at a_k); with g = floor: integral(0..n) f d(floor x) = sum_(k=1..n) f(k)` |
| 2280 | `b6f7253f` | `Row` | `Lebesgue integral (simple functions)` | `integral s dmu = sum a_k*mu(A_k) for s = sum a_k*1_(A_k) >= 0; integral f dmu = sup over simple 0 <= s <= f; integral f = integral f+ - integral f- when one is finite` |
| 2281 | `360fa17a` | `Row` | `Lebesgue vs Riemann` | `every Riemann integrable function is Lebesgue integrable with the same value; the Dirichlet function 1_Q is Lebesgue integrable (integral 0) but not Riemann integrable` |
| 2282 | `d30d09a9` | `Row` | `Monotone convergence theorem` | `0 <= f_n increasing to f pointwise a.e. implies integral f_n dmu increases to integral f dmu` |
| 2283 | `71d0b390` | `Row` | `Fatou lemma` | `for f_n >= 0: integral liminf f_n dmu <= liminf integral f_n dmu; reverse Fatou with an integrable dominator: limsup integral f_n <= integral limsup f_n` |
| 2284 | `f7751983` | `Row` | `Dominated convergence theorem` | `f_n -> f a.e. and \|f_n\| <= g with integral g < inf implies integral f_n -> integral f and integral \|f_n - f\| -> 0` |
| 2285 | `a8cb909f` | `Row` | `Vitali convergence theorem` | `f_n -> f a.e. with (f_n) uniformly integrable and tight implies f_n -> f in L1; equivalent to uniform integrability on finite measure spaces` |
| 2286 | `f9d8a2e1` | `Row` | `Scheffe lemma` | `f_n -> f a.e., f_n, f >= 0 with integral f_n -> integral f < inf implies f_n -> f in L1 (convergent densities converge in total variation)` |
| 2287 | `2cfdf002` | `Row` | `Fubini-Tonelli` | `see multiple integrals; Tonelli for f >= 0 measurable w.r.t. product sigma-algebra, Fubini for f in L1(mu x nu)` |
| 2288 | `0e063bd1` | `Row` | `Radon-Nikodym theorem` | `if nu << mu (both sigma-finite) there is f >= 0 with nu(A) = integral_A f dmu; f = dnu/dmu; chain rule dnu/dlambda = (dnu/dmu)*(dmu/dlambda); change of measure E_nu[X] = E_mu[X*dnu/dmu]` |
| 2289 | `716eae4a` | `Row` | `Lebesgue decomposition` | `every sigma-finite nu decomposes uniquely as nu = nu_a + nu_s with nu_a << mu and nu_s perpendicular to mu` |
| 2290 | `2aed0134` | `Row` | `Change of variables for pushforward measures` | `integral g d(T_# mu) = integral g(T(x)) dmu(x); for T a diffeomorphism of R**n: T_# (f dx) has density f(T**(-1)(y))*\|det D(T**(-1))(y)\|` |
| 2291 | `f3c3eaa8` | `Row` | `Layer-cake representation` | `integral f dmu = integral(0..inf) mu({f > t}) dt (f >= 0); E[X] = integral(0..inf) P(X > t) dt; integral f**p = p*integral(0..inf) t**(p-1)*mu({f > t}) dt` |
| 2292 | `55cc0151` | `Row` | `Integration by parts in measure form` | `for right-continuous BV functions F, G: F(b)*G(b) - F(a)*G(a) = integral_((a,b]) F(t-) dG(t) + integral_((a,b]) G(t) dF(t); for continuous F or G this is the usual formula` |
| 2293 | `65f259d2` | `Row` | `Bochner integral` | `for f: X -> B (Banach) strongly measurable, f is Bochner integrable iff integral \|f\| dmu < inf; integral f dmu = lim integral s_n dmu for simple s_n with \|s_n\| <= 2\|f\|; \|integral f\| <= integral \|f\|; bounded operators commute with the integral` |
| 2294 | `e659ad02` | `Row` | `Pettis integral` | `f is Pettis integrable if x*(f) is integrable for all x* in the dual and there is x_E with x*(x_E) = integral_E x*(f) dmu; weaker than Bochner, equal for separable Banach spaces when integral \|f\| < inf` |
| 2295 | `84fc521e` | `Row` | `Henstock-Kurzweil (gauge) integral` | `f is HK-integrable on [a, b] with value I if for every eps there is a gauge delta(t) > 0 such that \|sum f(t_i)*(x_i - x_(i-1)) - I\| < eps for all delta-fine tagged partitions; every derivative F' is HK-integrable with integral F'\|_a^b = F(b) - F(a)` |
| 2296 | `5460d7d5` | `Row` | `Henstock-Kurzweil vs Lebesgue` | `f is Lebesgue integrable iff f and \|f\| are HK integrable; the improper Dirichlet integral of sin(x)/x on [0, inf) is HK-integrable but not Lebesgue integrable` |
| 2297 | `b19cc242` | `Row` | `Daniell integral` | `start with a vector lattice L of functions and a positive linear functional I on L with I(f_n) -> 0 whenever f_n decreases to 0; extend to the Daniell-integrable class by monotone limits; equivalent to Lebesgue integration w.r.t. the induced measure (Stone-Daniell)` |
| 2298 | `e26306d2` | `Row` | `Riesz-Markov-Kakutani` | `every positive linear functional on C_c(X) (X locally compact Hausdorff) is integral f dmu for a unique regular Borel measure mu` |
| 2299 | `210630ec` | `Row` | `Choquet integral` | `integral f dc = integral(0..inf) c({f > t}) dt for a monotone set function (capacity) c; coincides with Lebesgue integral when c is additive; comonotone additive` |
| 2300 | `766a77b6` | `Row` | `Sugeno integral` | `integral f d mu = sup_(t in [0, 1]) min(t, mu({f >= t})) for fuzzy measure mu (non-additive, max-min analogue of the Lebesgue integral)` |
| 2301 | `f3615a4d` | `Row` | `Kolmogorov extension theorem` | `consistent finite-dimensional distributions on a Polish space define a unique probability measure on the product space (basis for the existence of stochastic processes)` |
| 2302 | `71091a3a` | `Row` | `Lp spaces and integration norms` | `\|f\|_p = (integral \|f\|**p dmu)**(1/p) (1 <= p < inf), \|f\|_inf = ess sup \|f\|; L**p complete (Riesz-Fischer); simple functions are dense for p < inf` |
| 2303 | `84bb7751` | `Row` | `Absolute continuity and the fundamental theorem for Lebesgue integrals` | `F is absolutely continuous on [a, b] iff F(x) = F(a) + integral(a..x) F' dt with F' in L1 (F' exists a.e.)` |
| 2304 | `d2ec0ca4` | `Row` | `Lebesgue differentiation theorem` | `for f in L1_loc(R**n): lim_(r->0) (1/\|B_r(x)\|) integral_(B_r(x)) f dy = f(x) for almost every x` |
| 2305 | `c1b23b1c` | `Row` | `Egorov and Lusin theorems` | `Egorov: a.e. convergence on a finite-measure space is uniform off sets of arbitrarily small measure; Lusin: a measurable function is continuous on a closed set of measure > b - a - eps` |
| 2306 | `c7f9406e` | `Row` | `Product measure and Lebesgue measure scaling` | `lambda_n(A*T) = \|det T\|*lambda_n(A) for linear T; lambda_n(r*A) = r**n*lambda_n(A); Cantor set has Lebesgue measure 0, Hausdorff dimension ln 2/ln 3` |
| 2307 | `7080899d` | `Row` | `Disintegration (conditional measures)` | `mu(dx, dy) = mu_x(dy)*mu_1(dx) with regular conditional probabilities; E[f(X, Y)] = integral (integral f(x, y) mu_x(dy)) mu_1(dx)` |
| 2308 | `14fdd2b5` | `Row` | `Convolution and Young inequality` | `(f * g)(x) = integral f(x - y)*g(y) dy; \|f * g\|_r <= \|f\|_p*\|g\|_q for 1/p + 1/q = 1 + 1/r (1 <= p, q, r <= inf)` |
| | | | **Stochastic integrals and path integrals** | |
| 2309 | `5e77617d` | `Row` | `Wiener integral` | `for deterministic f in L2[0, T]: integral(0..T) f(t) dW_t ~ N(0, integral f**2 dt); Cov(integral f dW, integral g dW) = integral f*g dt` |
| 2310 | `6ad6ce99` | `Row` | `Ito integral (definition)` | `integral(0..T) H_t dW_t = L2-lim sum H_(t_i)*(W_(t_(i+1)) - W_(t_i)) (left endpoint) for adapted H with E integral H**2 dt < inf; martingale with zero mean` |
| 2311 | `27a6ade5` | `Row` | `Ito isometry` | `E[(integral(0..T) H_t dW_t)**2] = E[integral(0..T) H_t**2 dt]; polarized: E[integral H dW * integral K dW] = E[integral H*K dt]` |
| 2312 | `25043c94` | `Row` | `Ito integral of W dW` | `integral(0..T) W_t dW_t = (W_T**2 - T)/2 (note the Ito correction -T/2 relative to the Newton-Leibniz value W_T**2/2)` |
| 2313 | `b205fb16` | `Row` | `Ito integral of W**2 dW and t dW` | `integral(0..T) W_t**2 dW_t = W_T**3/3 - integral(0..T) W_t dt; integral(0..T) t dW_t = T*W_T - integral(0..T) W_t dt` |
| 2314 | `0ea065c2` | `Row` | `Quadratic variation` | `[W, W]_t = t, [W, t] = 0, [t, t] = 0 (multiplication table dW*dW = dt, dW*dt = 0, dt*dt = 0); [X, X]_t = integral sigma**2 ds for dX = mu dt + sigma dW` |
| 2315 | `470072c5` | `Row` | `Ito formula` | `for dX = mu dt + sigma dW and f in C**(1,2): df(t, X) = (f_t + mu*f_x + sigma**2*f_xx/2) dt + sigma*f_x dW; multi-dimensional: df = f_t dt + grad f . dX + (1/2) sum (sigma sigma^T)_ij f_(x_i x_j) dt` |
| 2316 | `7e1214d3` | `Row` | `Ito formula for geometric Brownian motion` | `dS = mu*S dt + sigma*S dW gives S_t = S_0*exp((mu - sigma**2/2)*t + sigma*W_t); E[S_t] = S_0*e**(mu*t); ln S_t ~ N(ln S_0 + (mu - sigma**2/2)*t, sigma**2*t)` |
| 2317 | `f298fb17` | `Row` | `Stratonovich integral` | `integral H o dW = lim sum (H_(t_i) + H_(t_(i+1)))/2 * (W_(t_(i+1)) - W_(t_i)) = integral H dW + (1/2)*[H, W]; integral W o dW = W_T**2/2 (ordinary calculus rules hold)` |
| 2318 | `0d72d2b6` | `Row` | `Ito-Stratonovich conversion` | `for dX = sigma(X) o dW the Ito equation is dX = (1/2)*sigma*sigma' dt + sigma dW; for time-dependent noise integrals add the covariation term (1/2) d[sigma(X), W]` |
| 2319 | `93d47aa9` | `Row` | `Malliavin integration by parts` | `E[<DF, h>] = E[F*integral h dW]; Clark-Ocone formula F = E[F] + integral E[D_t F \| F_t] dW_t` |
| 2320 | `c6982248` | `Row` | `Wiener chaos expansion` | `F in L2(Omega) = sum_(n>=0) I_n(f_n) with multiple Wiener-Ito integrals I_n and symmetric kernels f_n; I_n(h**(otimes n)) = \|h\|**n*H_n(W(h)/\|h\|) (Hermite polynomials); E[I_n(f)*I_m(g)] = n!*<f, g>*delta_nm` |
| 2321 | `f4a00788` | `Row` | `Burkholder-Davis-Gundy inequality` | `c_p*E[[M]_T**(p/2)] <= E[sup_(t<=T) \|M_t\|**p] <= C_p*E[[M]_T**(p/2)] for continuous local martingales and p > 0` |
| 2322 | `bc566960` | `Row` | `Girsanov theorem` | `if Z_t = exp(-integral theta dW - (1/2) integral theta**2 dt) is a martingale then under dQ = Z_T dP the process W_t + integral(0..t) theta ds is a Brownian motion; Novikov condition E[exp((1/2) integral theta**2)] < inf` |
| 2323 | `945d857c` | `Row` | `Martingale representation` | `every square-integrable martingale of the Brownian filtration is M_t = M_0 + integral(0..t) H dW for a unique predictable H in L2` |
| 2324 | `f5565d51` | `Row` | `Doob-Meyer and Ito integral against semimartingales` | `X = M + A (local martingale + finite variation); integral H dX = integral H dM + integral H dA for predictable locally bounded H; integration by parts X_t Y_t = X_0 Y_0 + integral X_- dY + integral Y_- dX + [X, Y]` |
| 2325 | `c3a36fb8` | `Row` | `Ito integral against Poisson / Levy noise` | `dX = integral z*N~(dt, dz); Ito formula includes the jump term f(X_- + z) - f(X_-) - f'(X_-)*z with Levy measure nu(dz)` |
| 2326 | `d9535189` | `Row` | `Feynman-Kac formula` | `u(t, x) = E[g(X_T) * exp(integral(t..T) c(X_s) ds) \| X_t = x] solves u_t + mu*u_x + (sigma**2/2)*u_xx + c*u = 0 with u(T, x) = g(x) (dX = mu dt + sigma dW)` |
| 2327 | `a59b768b` | `Row` | `Feynman-Kac for the heat equation` | `u_t = (1/2)*u_xx + V(x)*u, u(0, x) = g(x): u(t, x) = E_x[g(W_t)*exp(integral(0..t) V(W_s) ds)]` |
| 2328 | `794601ea` | `Row` | `Black-Scholes via Feynman-Kac` | `V(t, S) = e**(-r*(T - t)) * E^Q[payoff(S_T)] with dS = r*S dt + sigma*S dW^Q; the Black-Scholes PDE V_t + (sigma**2*S**2/2)*V_SS + r*S*V_S - r*V = 0` |
| 2329 | `d12e9a3e` | `Row` | `Feynman path integral (definition)` | `K(x_b, t_b; x_a, t_a) = integral D[x] exp(i*S[x]/hbar) with S = integral (m*xdot**2/2 - V(x)) dt = lim (m/(2*pi*i*hbar*eps))**(N/2) integral prod dx_k exp((i/hbar) sum eps*(m*((x_(k+1) - x_k)/eps)**2/2 - V))` |
| 2330 | `94a18dd1` | `Row` | `Free-particle propagator` | `K(x_b, t; x_a, 0) = sqrt(m/(2*pi*i*hbar*t))*exp(i*m*(x_b - x_a)**2/(2*hbar*t)) (one dimension); in d dimensions power d/2` |
| 2331 | `98f2fd1d` | `Row` | `Harmonic-oscillator propagator (Mehler kernel)` | `K(x_b, t; x_a, 0) = sqrt(m*omega/(2*pi*i*hbar*sin(omega*t))) * exp(i*m*omega*((x_a**2 + x_b**2)*cos(omega*t) - 2*x_a*x_b)/(2*hbar*sin(omega*t)))` |
| 2332 | `7d2f2c4f` | `Row` | `Euclidean (imaginary-time) harmonic oscillator kernel` | `K_E(x_b, x_a; tau) = sqrt(m*omega/(2*pi*hbar*sinh(omega*tau))) * exp(-m*omega*((x_a**2 + x_b**2)*cosh(omega*tau) - 2*x_a*x_b)/(2*hbar*sinh(omega*tau))); trace Z = sum_n e**(-beta*hbar*omega*(n + 1/2)) = 1/(2*sinh(beta*hbar*omega/2))` |
| 2333 | `6640b1f5` | `Row` | `Gaussian path integral` | `integral D[x] exp(-(1/2)*<x, A x> + <J, x>) = det(A)**(-1/2)*exp((1/2)*<J, A**(-1) J>) (zeta-regularized determinant); Wick's theorem for correlation functions <x(t)x(s)> = A**(-1)(t, s)` |
| 2334 | `420e2f9a` | `Row` | `Killed Brownian motion in an interval (method of images)` | `heat kernel p_t(x, y) = (2*pi*t)**(-1/2)*exp(-(x - y)**2/(2*t)); transition density of Brownian motion killed outside [a, b]: sum_n (p_t(x, y + 2*n*(b - a)) - p_t(x, 2*b - y + 2*n*(b - a)))` |
| 2335 | `e7a834bb` | `Row` | `Gaussian measures` | `mu = N(m, C) on a separable Hilbert space with trace-class covariance C: characteristic functional exp(i<m, h> - <C h, h>/2); Cameron-Martin space = C**(1/2) H; shifts by non-Cameron-Martin elements give mutually singular measures (Feldman-Hajek)` |
| 2336 | `6924ac26` | `Row` | `Cameron-Martin theorem` | `for h in the Cameron-Martin space, d mu_h/d mu (x) = exp(<h, x>_(CM) - \|h\|**2_(CM)/2) (Wiener measure shifted by a deterministic path with finite energy)` |
| 2337 | `d05a4835` | `Row` | `Schilder theorem (large deviations)` | `P(sqrt(eps)*W in A) ~ exp(-(1/eps)*inf_(phi in A) (1/2) integral phi'**2 dt) as eps -> 0 (rate function = half the Dirichlet energy)` |


#### P07.C16 Integral Inequalities (extension)  (leaves 2338..2388, 51 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Classical integral inequalities (all on a measure space unless stated)** | |
| 2338 | `88be5e61` | `Row` | `Cauchy-Schwarz` | `\|integral f*g dmu\|**2 <= (integral \|f\|**2 dmu)*(integral \|g\|**2 dmu); equality iff f, g linearly dependent a.e.` |
| 2339 | `1b5629af` | `Row` | `Holder` | `integral \|f*g\| dmu <= \|f\|_p*\|g\|_q for 1/p + 1/q = 1, 1 <= p, q <= inf; generalized: \|prod f_i\|_r <= prod \|f_i\|_(p_i) for sum 1/p_i = 1/r` |
| 2340 | `c061e0c3` | `Row` | `Minkowski` | `\|f + g\|_p <= \|f\|_p + \|g\|_p (1 <= p <= inf); reverse for 0 < p < 1 with f, g >= 0; integral Minkowski (integral \|integral F(x, y) dy\|**p dx)**(1/p) <= integral (integral \|F(x, y)\|**p dx)**(1/p) dy` |
| 2341 | `8afba6c4` | `Row` | `Jensen` | `for convex phi and probability measure: phi(integral f dmu) <= integral phi(f) dmu; for concave reversed; equality iff f is constant a.e. (strictly convex phi)` |
| 2342 | `3296be1a` | `Row` | `Jensen consequences` | `AM-GM exp(integral ln f) <= integral f; exp(E[X]) <= E[e**X]; (E\|X\|)**2 <= E[X**2]; ln E[X] >= E[ln X]` |
| 2343 | `b7cbe086` | `Row` | `Lyapunov inequality` | `(E\|X\|**r)**(1/r) <= (E\|X\|**s)**(1/s) for 0 < r < s (probability measure); log-convexity of s -> ln integral \|f\|**s` |
| 2344 | `c740c1eb` | `Row` | `Chebyshev integral inequality` | `if f, g are both increasing (or both decreasing) on [a, b]: (1/(b-a))*integral f*g >= ((1/(b-a))*integral f)*((1/(b-a))*integral g); reversed if one increases and the other decreases` |
| 2345 | `fa64a788` | `Row` | `Chebyshev sum inequality` | `for a_1 <= ... <= a_n and b_1 <= ... <= b_n: (1/n) sum a_i*b_i >= ((1/n) sum a_i)*((1/n) sum b_i)` |
| 2346 | `28aacc36` | `Row` | `Markov inequality` | `mu({\|f\| >= t}) <= (1/t) integral \|f\| dmu (t > 0); Chebyshev: P(\|X - E X\| >= t) <= Var(X)/t**2` |
| 2347 | `71919953` | `Row` | `Young inequality (products)` | `a*b <= a**p/p + b**q/q for a, b >= 0, 1/p + 1/q = 1; equality iff a**p = b**q` |
| 2348 | `439dce32` | `Row` | `Young inequality (functions, Legendre)` | `a*b <= integral(0..a) f + integral(0..b) f**(-1) for continuous strictly increasing f with f(0) = 0 (equality iff b = f(a))` |
| 2349 | `cf98a6fc` | `Row` | `Young convolution inequality` | `\|f * g\|_r <= C*\|f\|_p*\|g\|_q for 1/p + 1/q = 1 + 1/r; sharp constant (Beckner, Brascamp-Lieb) C = (A_p*A_q/A_r)**n with A_p = (p**(1/p)/p'**(1/p'))**(1/2)` |
| 2350 | `e241e1a8` | `Row` | `Hardy inequality` | `integral(0..inf) (F(x)/x)**p dx <= (p/(p - 1))**p * integral(0..inf) f(x)**p dx for F(x) = integral(0..x) f, p > 1, f >= 0; the constant (p/(p-1))**p is sharp` |
| 2351 | `8f8ec06e` | `Row` | `Hardy inequality (derivative form)` | `integral(0..inf) \|u(x)/x\|**2 dx <= 4 * integral(0..inf) \|u'(x)\|**2 dx for u(0) = 0, u in H1; in R**n: integral \|u\|**2/\|x\|**2 dx <= (4/(n - 2)**2) integral \|grad u\|**2 dx (n >= 3)` |
| 2352 | `3c0f5ac0` | `Row` | `Hardy-Littlewood-Polya (Schur-Hilbert type)` | `if K(x, y) >= 0 is symmetric and homogeneous of degree -1 and kappa = integral(0..inf) K(1, t)*t**(-1/p) dt < inf then integral integral f(x)*g(y)*K(x, y) dx dy <= kappa*\|f\|_p*\|g\|_q (1/p + 1/q = 1); K = 1/(x + y) gives kappa = pi/sin(pi/p) (Hilbert's inequality for p = 2)` |
| 2353 | `5b566fae` | `Row` | `Hilbert inequality` | `sum_(m,n>=1) a_m*b_n/(m + n) <= pi*(sum a_m**2)**(1/2)*(sum b_n**2)**(1/2); integral version integral integral f(x)*g(y)/(x + y) dx dy <= pi*\|f\|_2*\|g\|_2 (constant pi sharp)` |
| 2354 | `15645607` | `Row` | `Hardy-Littlewood maximal inequality` | `\|Mf\|_p <= C_(n,p)*\|f\|_p for p > 1 and weak type (1,1): \|{Mf > t}\| <= (3**n/t)*\|f\|_1` |
| 2355 | `d8b77a15` | `Row` | `Hardy-Littlewood-Sobolev inequality` | `\|I_a f\|_q <= C*\|f\|_p with 1/q = 1/p - a/n (0 < a < n, 1 < p < q < inf) for the Riesz potential I_a f = integral f(y)/\|x - y\|**(n - a) dy` |
| 2356 | `6de130c8` | `Row` | `Sobolev inequality` | `\|u\|_(p*) <= C*\|grad u\|_p for u in W**(1,p)(R**n), 1 <= p < n, p* = n*p/(n - p); sharp (Aubin-Talenti) constant with extremals u = (1 + \|x\|**2)**(-(n-2)/2) for p = 2` |
| 2357 | `3d727045` | `Row` | `Gagliardo-Nirenberg inequality` | `\|u\|_q <= C*\|grad u\|_p**theta*\|u\|_r**(1 - theta) for 1/q = theta*(1/p - 1/n) + (1 - theta)/r (0 <= theta <= 1)` |
| 2358 | `32355b65` | `Row` | `Poincare inequality` | `\|u - u_Omega\|_(L2(Omega)) <= C_P*\|grad u\|_(L2(Omega)) with u_Omega the mean (Omega bounded connected Lipschitz); sharp constant C_P = 1/sqrt(mu_2) with mu_2 the first nonzero Neumann eigenvalue; interval of length L: C_P = L/pi` |
| 2359 | `3f08e85f` | `Row` | `Poincare-Friedrichs inequality` | `\|u\|_(L2(Omega)) <= C_F*\|grad u\|_(L2(Omega)) for u in H1_0(Omega), C_F = 1/sqrt(lambda_1) (first Dirichlet eigenvalue); interval of length L: C_F = L/pi` |
| 2360 | `894c3c1d` | `Row` | `Wirtinger inequality` | `integral(0..2*pi) f**2 <= integral(0..2*pi) f'**2 for 2*pi-periodic f with integral f = 0 (equality for a*cos(x) + b*sin(x)); Dirichlet version integral(0..pi) f**2 <= integral(0..pi) f'**2 for f(0) = f(pi) = 0` |
| 2361 | `9dfa643f` | `Row` | `Opial inequality` | `integral(0..h) \|f*f'\| dx <= (h/4)*integral(0..h) f'**2 dx for f absolutely continuous with f(0) = 0 (constant h/4 sharp); with f(0) = f(h) = 0: integral \|f*f'\| <= (h/4)*integral f'**2 as well` |
| 2362 | `80fdbdbf` | `Row` | `Hermite-Hadamard inequality` | `for convex f on [a, b]: f((a + b)/2) <= (1/(b - a))*integral(a..b) f dx <= (f(a) + f(b))/2; reversed for concave f` |
| 2363 | `5d693253` | `Row` | `Hermite-Hadamard for example f = e**x` | `e**((a + b)/2) <= (e**b - e**a)/(b - a) <= (e**a + e**b)/2 (logarithmic mean between the geometric and arithmetic means of e**a, e**b)` |
| 2364 | `cfdbf339` | `Row` | `Jensen-Steffensen inequality` | `for convex phi and monotone x_1 <= ... <= x_n with weights w_i satisfying 0 <= W_k <= W_n (partial sums): phi(sum w_i*x_i/W_n) <= sum w_i*phi(x_i)/W_n (weights need not be nonnegative)` |
| 2365 | `831d0677` | `Row` | `Steffensen inequality` | `if f decreasing on [a, b] with 0 <= g <= 1 and L = integral g: integral(b-L..b) f <= integral(a..b) f*g <= integral(a..a+L) f` |
| 2366 | `729b59cd` | `Row` | `Markov-Bernstein inequalities` | `for a polynomial p of degree n: \|p'\|_inf <= n**2*\|p\|_inf on [-1, 1] (Markov); \|p'(x)\| <= n*\|p\|_inf/sqrt(1 - x**2) (Bernstein); equality for Chebyshev polynomials T_n` |
| 2367 | `d0603346` | `Row` | `Gruss inequality` | `if m <= f <= M and p <= g <= P on [a, b]: \|(1/(b - a))*integral f*g - (1/(b - a))*integral f * (1/(b - a))*integral g\| <= (M - m)*(P - p)/4 (constant 1/4 sharp)` |
| 2368 | `b24cb0d0` | `Row` | `Gronwall inequality (differential form)` | `if u' <= beta(t)*u + alpha(t) then u(t) <= u(a)*exp(integral(a..t) beta) + integral(a..t) alpha(s)*exp(integral(s..t) beta) ds` |
| 2369 | `4017038b` | `Row` | `Gronwall inequality (integral form)` | `if u(t) <= alpha(t) + integral(a..t) beta(s)*u(s) ds with beta >= 0 then u(t) <= alpha(t) + integral(a..t) alpha(s)*beta(s)*exp(integral(s..t) beta) ds; for constant alpha: u(t) <= alpha*exp(integral(a..t) beta); for nondecreasing alpha: u(t) <= alpha(t)*exp(integral(a..t) beta)` |
| 2370 | `a2e3ddf2` | `Row` | `Bihari-LaSalle inequality` | `if u(t) <= c + integral(a..t) beta(s)*w(u(s)) ds with w > 0 nondecreasing, then G(u(t)) <= G(c) + integral(a..t) beta with G(r) = integral(r0..r) ds/w(s)` |
| 2371 | `34fdb165` | `Row` | `Bellman-Gronwall for discrete sums` | `u_n <= a + sum_(k<n) b_k*u_k implies u_n <= a*prod_(k<n) (1 + b_k) <= a*exp(sum_(k<n) b_k)` |
| 2372 | `5c17e61f` | `Row` | `Minkowski determinant / Brunn-Minkowski` | `Vol(A + B)**(1/n) >= Vol(A)**(1/n) + Vol(B)**(1/n) for nonempty compact A, B in R**n; Prekopa-Leindler: if h((1-t)x + t*y) >= f(x)**(1-t)*g(y)**t then integral h >= (integral f)**(1-t)*(integral g)**t` |
| 2373 | `0f42351e` | `Row` | `Logarithmic Sobolev inequality (Gross)` | `integral f**2 ln(f**2) dgamma - (integral f**2 dgamma) ln(integral f**2 dgamma) <= 2*integral \|grad f\|**2 dgamma for the standard Gaussian measure gamma (dimension-free)` |
| 2374 | `806d7522` | `Row` | `Gaussian Poincare inequality` | `Var_gamma(f) <= integral \|grad f\|**2 dgamma for the standard Gaussian measure; Efron-Stein: Var(f(X_1, ..., X_n)) <= (1/2) sum E[(f - f_i')**2]` |
| 2375 | `7064dcfa` | `Row` | `Pinsker inequality` | `\|P - Q\|_TV <= sqrt(KL(P \|\| Q)/2); Csiszar-Kullback-Pinsker: integral \|p - q\| <= sqrt(2*KL)` |
| 2376 | `173313a4` | `Row` | `Entropy and information inequalities` | `KL(p \|\| q) = integral p*ln(p/q) >= 0 (Gibbs, from Jensen); data processing KL(Tp \|\| Tq) <= KL(p \|\| q); Shannon entropy power inequality N(X + Y) >= N(X) + N(Y)` |
| 2377 | `3974c1fc` | `Row` | `Bernstein and Chernoff bounds` | `P(X >= t) <= inf_(s>0) e**(-s*t)*E[e**(s*X)]; Hoeffding: P(S_n - E S_n >= t) <= exp(-2*t**2/sum (b_i - a_i)**2)` |
| 2378 | `74632fe9` | `Row` | `Bessel and Parseval inequalities` | `for an orthonormal system e_k: sum \|<f, e_k>\|**2 <= \|f\|**2, equality (Parseval) iff the system is complete` |
| 2379 | `001841fc` | `Row` | `Isoperimetric (Wirtinger proof)` | `for a closed plane curve of length L enclosing area A: L**2 >= 4*pi*A (equality for a circle)` |
| 2380 | `d3c15011` | `Row` | `Trace and Sobolev trace inequality` | `\|u\|_(L2(dOmega))**2 <= C*\|u\|_(L2(Omega))*\|u\|_(H1(Omega)) for bounded Lipschitz Omega` |
| 2381 | `395387da` | `Row` | `Agmon inequality` | `\|u\|_(L_inf)**2 <= C*\|u\|_(L2)*\|u\|_(H1) in one dimension (u in H1(R))` |
| 2382 | `26e25908` | `Row` | `Ladyzhenskaya inequality` | `\|u\|_(L4(R**2))**2 <= C*\|u\|_(L2)*\|grad u\|_(L2) (2D); \|u\|_(L4(R**3))**4 <= C*\|u\|_(L2)*\|grad u\|_(L2)**3` |
| 2383 | `40532eed` | `Row` | `Hausdorff-Young inequality` | `\|f^\|_(p') <= \|f\|_p for 1 <= p <= 2 and 1/p + 1/p' = 1 (Fourier transform); sharp constant (Beckner) (p**(1/p)/p'**(1/p'))**(n/2)` |
| 2384 | `1e057eb9` | `Row` | `Plancherel and Parseval for Fourier transform` | `\|f^\|_2 = \|f\|_2 (unitary normalization); integral f*conj(g) = integral f^*conj(g^)` |
| 2385 | `bd5901d3` | `Row` | `Riesz-Thorin interpolation` | `if T is bounded L**(p0) -> L**(q0) with norm M0 and L**(p1) -> L**(q1) with norm M1 then T is bounded L**(p_t) -> L**(q_t) with norm <= M0**(1-t)*M1**t, 1/p_t = (1-t)/p0 + t/p1` |
| 2386 | `4aebe2ff` | `Row` | `Marcinkiewicz interpolation` | `if T is weak-type (p0, q0) and (p1, q1) (sublinear) then T is strong type (p_t, q_t) for 0 < t < 1 (p_t <= q_t)` |
| 2387 | `5dc7e60a` | `Row` | `Schur test` | `integral operator Tf(x) = integral K(x, y) f(y) dy is bounded on L**2 if integral \|K(x, y)\| dy <= A and integral \|K(x, y)\| dx <= B: \|T\| <= sqrt(A*B)` |
| 2388 | `772bb5b2` | `Row` | `Weighted Cauchy-Schwarz example` | `(integral(0..1) f)**2 <= integral(0..1) f**2; (integral(a..b) f)**2 <= (b - a) integral(a..b) f**2; (integral f*g)**2 <= integral w*f**2 * integral g**2/w for w > 0` |


#### P07.C17 Integral Representations of Special Functions (extension)  (leaves 2389..2440, 52 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Gamma, Beta, zeta and related (numerically checked rows marked in the expression column)** | |
| 2389 | `ee4cf30b` | `Row` | `integral(0..inf) x**(s-1)*e**(-x) (Euler integral of the second kind, Re(s) > 0)` | `Gamma(s)` |
| 2390 | `79d071ae` | `Row` | `integral(0..1) x**(a-1)*(1-x)**(b-1) (Euler integral of the first kind, Re(a), Re(b) > 0)` | `Gamma(a)*Gamma(b)/Gamma(a + b)` |
| 2391 | `9f13a27c` | `Row` | `integral(0..inf) x**(s-1)/(e**x - 1) (Riemann integral for zeta, Re(s) > 1)` | `Gamma(s)*zeta(s)` |
| 2392 | `5ea0d8bc` | `Row` | `integral(0..inf) x**(s-1)/(e**x + 1) (Dirichlet eta, Re(s) > 0)` | `Gamma(s)*eta(s)` |
| 2393 | `2ae4d5ae` | `Row` | `integral(0..inf) (1/(1 + x) - e**(-x))/x (Euler constant)` | `gamma_E` |
| 2394 | `638b0529` | `Row` | `integral(0..inf) (e**(-x) - e**(-s*x)) / (1 - e**(-x)) (psi(s) = -gamma_E + integral(0..inf) (e**(-x) - e**(-s*x))/(1 - e**(-x)) dx (Gauss), s = 2.5)` | `psi(s) + gamma_E` |
| 2395 | `4d4d1c4b` | `Row` | `integral(0..inf) x*e**(-s*x)/(1 - e**(-x)) (trigamma psi_1(s) = integral(0..inf) x*e**(-s*x)/(1 - e**(-x)) dx)` | `psi1(s)` |
| 2396 | `aaeab703` | `Row` | `integral(0..inf) x**(s-1)*e**(-x)*ln(x) (dGamma/ds)` | `Gamma(s)*psi(s)` |
| 2397 | `687cbf82` | `Row` | `integral(0..1) (1 - x)**(a-1)*x**(b-1)*ln(x) (dB/db)` | `Beta(a, b)*(psi(b) - psi(a + b))` |
| 2398 | `7b538e85` | `Row` | `integral(0..inf) x**(s-1)/(1 + x)**(s + t) (Beta function, second form)` | `Gamma(s)*Gamma(t)/Gamma(s + t)` |
| 2399 | `2edbeabd` | `Row` | `integral(0..pi/2) sin(x)**(2*s-1)*cos(x)**(2*t-1) (trigonometric Beta form)` | `Gamma(s)*Gamma(t)/(2*Gamma(s + t))` |
| 2400 | `ed830d22` | `Row` | `integral(-1..1) (1 - x**2)**(s-1) (Re(s) > 0)` | `sqrt(pi)*Gamma(s)/Gamma(s + 1/2)` |
| | | | **Bessel, Airy, error function, elliptic, hypergeometric (checked by quadrature)** | |
| 2401 | `d0360063` | `Row` | `integral(0..pi) cos(n*x - s*sin(x)) (Bessel's integral: J_n(x) = (1/pi) integral(0..pi) cos(n*t - x*sin t) dt, n = 3, x = s = 2.5)` | `pi*BesselJ(3, s)` |
| 2402 | `9c4aa075` | `Row` | `integral(0..pi) cos(s*cos(x)) (J_0(x) = (1/pi) integral(0..pi) cos(x*cos t) dt, x = s = 2.5)` | `pi*BesselJ(0, s)` |
| 2403 | `53a9f1db` | `Row` | `integral(0..pi) e**(s*cos(x))*cos(n*x) (modified Bessel I_n(x) = (1/pi) integral(0..pi) e**(x*cos t)*cos(n*t) dt)` | `pi*BesselI(3, s)` |
| 2404 | `65b35fe5` | `Row` | `integral(0..inf) e**(-s*cosh(x))*cosh(n*x) (K_n(x) = integral(0..inf) e**(-x*cosh t)*cosh(n*t) dt (x > 0))` | `BesselK(3, s)` |
| 2405 | `134a992f` | `Row` | `integral(-1..1) (1 - x**2)**(n - 1/2)*cos(s*x) (Poisson integral for J_n (n = 3 here), (x/2)**n J_n form)` | `sqrt(pi)*Gamma(n + 1/2)*(2/s)**n*BesselJ(n, s)` |
| 2406 | `be82e588` | `Row` | `integral(0..s) e**(-x**2) (erf(z) = (2/sqrt(pi)) integral(0..z) e**(-t**2) dt)` | `sqrt(pi)*erf(s)/2` |
| 2407 | `d06a8ffe` | `Row` | `integral(0..1) e**(-s**2*(1 + x**2))/(1 + x**2) (erf(z)**2 = 1 - (4/pi) integral(0..1) e**(-z**2*(1 + t**2))/(1 + t**2) dt (z = s = 2.5))` | `(pi/4)*(1 - erf(s)**2)` |
| 2408 | `86b08980` | `Row` | `integral(0..pi/2) e**(-s**2/(2*sin(x)**2)) (Craig formula: Q(s) = (1/pi) integral(0..pi/2) e**(-s**2/(2*sin(t)**2)) dt = erfc(s/sqrt(2))/2 (s > 0))` | `(pi/2)*erfc(s/sqrt(2))` |
| 2409 | `eb3cde38` | `Row` | `integral(0..pi/2) 1/sqrt(1 - m*sin(x)**2) (m = 0.4)` | `K(m)` |
| 2410 | `ef08bf28` | `Row` | `integral(0..pi/2) sqrt(1 - m*sin(x)**2) (m = 0.4)` | `Ecomp(m)` |
| 2411 | `56dba21a` | `Row` | `Hankel contour for 1/Gamma` | `1/Gamma(s) = (1/(2*pi*i)) * integral_H e**t*t**(-s) dt (H: from -inf below the negative axis, around 0, back to -inf above; entire in s)` |
| 2412 | `1fd6bc85` | `Row` | `Binet formula for ln Gamma` | `ln Gamma(z) = (z - 1/2)*ln(z) - z + ln(2*pi)/2 + 2*integral(0..inf) arctan(t/z)/(e**(2*pi*t) - 1) dt (Re z > 0)` |
| 2413 | `7f07ad9b` | `Row` | `Binet first formula` | `ln Gamma(z) = (z - 1/2)*ln(z) - z + ln(2*pi)/2 + integral(0..inf) (1/2 - 1/t + 1/(e**t - 1))*e**(-z*t)/t dt (Re z > 0)` |
| 2414 | `17abc387` | `Row` | `Malmsten / Raabe integrals` | `integral(0..1) ln Gamma(x) dx = ln(2*pi)/2; integral(a..a+1) ln Gamma(x) dx = a*ln(a) - a + ln(2*pi)/2 (a >= 0, Raabe)` |
| 2415 | `f6c7573e` | `Row` | `Hermite integral for the Hurwitz zeta` | `zeta(s, a) = a**(-s)/2 + a**(1-s)/(s - 1) + 2*integral(0..inf) sin(s*arctan(t/a))/((a**2 + t**2)**(s/2)*(e**(2*pi*t) - 1)) dt (Re a > 0)` |
| 2416 | `848fbb2f` | `Row` | `Zeta via Mellin transform of theta` | `pi**(-s/2)*Gamma(s/2)*zeta(s) = 1/(s*(s - 1)) + integral(1..inf) (x**(s/2 - 1) + x**(-s/2 - 1/2))*psi(x) dx with psi(x) = sum_(n>=1) e**(-pi*n**2*x); xi(s) = s*(s - 1)*pi**(-s/2)*Gamma(s/2)*zeta(s)/2 satisfies xi(s) = xi(1 - s)` |
| 2417 | `d9599fc0` | `Row` | `Hurwitz zeta` | `zeta(s, a) = (1/Gamma(s)) * integral(0..inf) t**(s-1)*e**(-a*t)/(1 - e**(-t)) dt (Re s > 1, Re a > 0)` |
| 2418 | `35219d3c` | `Row` | `Polygamma` | `psi**(m)(z) = (-1)**(m+1)*integral(0..inf) t**m*e**(-z*t)/(1 - e**(-t)) dt (m >= 1, Re z > 0)` |
| 2419 | `552ea976` | `Row` | `Dirichlet beta and Catalan` | `beta(s) = (1/Gamma(s)) * integral(0..inf) x**(s-1)*e**(-x)/(1 + e**(-2*x)) dx (Re s > 0); G = beta(2) = integral(0..1) atan(x)/x dx = -integral(0..1) ln(x)/(1 + x**2) dx = 0.9159655942` |
| 2420 | `edce3f36` | `Row` | `Lerch transcendent` | `Phi(z, s, a) = (1/Gamma(s)) * integral(0..inf) t**(s-1)*e**(-a*t)/(1 - z*e**(-t)) dt (Re a > 0, Re s > 0, z not in [1, inf))` |
| 2421 | `7a36e4ef` | `Row` | `Hypergeometric Euler integral` | `2F1(a, b; c; z) = (Gamma(c)/(Gamma(b)*Gamma(c - b))) * integral(0..1) t**(b-1)*(1 - t)**(c-b-1)*(1 - z*t)**(-a) dt (Re c > Re b > 0, z not in [1, inf))` |
| 2422 | `fa890f66` | `Row` | `Confluent hypergeometric` | `1F1(a; b; z) = (Gamma(b)/(Gamma(a)*Gamma(b - a))) * integral(0..1) e**(z*t)*t**(a-1)*(1 - t)**(b-a-1) dt (Re b > Re a > 0); U(a, b, z) = (1/Gamma(a)) * integral(0..inf) e**(-z*t)*t**(a-1)*(1 + t)**(b-a-1) dt (Re a > 0, Re z > 0)` |
| 2423 | `46df01ff` | `Row` | `Whittaker functions` | `W_(k, m)(z) = (z**(m + 1/2)*e**(-z/2)/Gamma(1/2 + m - k)) * integral(0..inf) e**(-z*t)*t**(m - k - 1/2)*(1 + t)**(m + k - 1/2) dt (Re(m - k) > -1/2, Re z > 0)` |
| 2424 | `c61e1b6e` | `Row` | `Legendre functions` | `P_nu(cos(theta)) = (1/pi) * integral(0..pi) (cos(theta) + i*sin(theta)*cos(t))**nu dt; P_n(x) = (1/pi) * integral(0..pi) (x + sqrt(x**2 - 1)*cos(t))**n dt; Q_n(x) = (1/2) * integral(-1..1) P_n(t)/(x - t) dt (Neumann formula, x outside [-1, 1])` |
| 2425 | `98ed632b` | `Row` | `Legendre second kind` | `Q_nu(x) = integral(0..inf) dt/(x + sqrt(x**2 - 1)*cosh(t))**(nu + 1) (x > 1, Re nu > -1)` |
| 2426 | `4d240523` | `Row` | `Hermite and Laguerre integral representations` | `H_n(x) = (2**n/sqrt(pi)) * integral(-inf..inf) (x + i*t)**n*e**(-t**2) dt; L_n(x) = (1/(2*pi*i)) * oint e**(-x*t/(1 - t))/((1 - t)*t**(n+1)) dt` |
| 2427 | `ebb559f7` | `Row` | `Airy functions` | `Ai(x) = (1/pi) * integral(0..inf) cos(t**3/3 + x*t) dt = (1/(2*pi*i)) * integral_(contour) e**(t**3/3 - x*t) dt; Bi(x) = (1/pi) * integral(0..inf) (e**(-t**3/3 + x*t) + sin(t**3/3 + x*t)) dt; Ai(0) = 3**(-2/3)/Gamma(2/3) = 0.3550280539` |
| 2428 | `bbca0712` | `Row` | `Airy function as an oscillatory integral` | `integral(-inf..inf) e**(i*(t**3/3 + x*t)) dt = 2*pi*Ai(x); asymptotics Ai(x) ~ e**(-(2/3)*x**(3/2))/(2*sqrt(pi)*x**(1/4)) as x -> +inf` |
| 2429 | `80bcdd89` | `Row` | `Error function representations` | `erf(x) = (2/sqrt(pi)) integral(0..x) e**(-t**2) dt; Craig: erfc(x) = (2/pi) integral(0..pi/2) e**(-x**2/sin(t)**2) dt (x >= 0); erfc(x) = (2*e**(-x**2)/pi) integral(0..inf) e**(-x**2*t**2)/(1 + t**2) dt (x >= 0)` |
| 2430 | `49b2f195` | `Row` | `Fresnel integrals` | `S(x) = integral(0..x) sin(pi*t**2/2) dt, C(x) = integral(0..x) cos(pi*t**2/2) dt; S(inf) = C(inf) = 1/2; the Cornu (Euler) spiral (C(t), S(t)) has arc length t and curvature pi*t` |
| 2431 | `38f611df` | `Row` | `Exponential integral E_1` | `E_1(x) = integral(x..inf) e**(-t)/t dt = integral(1..inf) e**(-x*t)/t dt = integral(0..inf) e**(-t)/(t + x) dt (x > 0); E_1(x) = -gamma_E - ln(x) - sum_(k>=1) (-x)**k/(k*k!)` |
| 2432 | `ab7fd143` | `Row` | `Sine/cosine integrals` | `Si(x) = integral(0..x) sin(t)/t dt, Ci(x) = -integral(x..inf) cos(t)/t dt = gamma_E + ln(x) + integral(0..x) (cos(t) - 1)/t dt; Si(inf) = pi/2, auxiliary functions f(x) = integral(0..inf) sin(t)/(t + x) dt, g(x) = integral(0..inf) cos(t)/(t + x) dt` |
| 2433 | `0b34662a` | `Row` | `Dilogarithm special values` | `Li_2(1) = pi**2/6, Li_2(-1) = -pi**2/12, Li_2(1/2) = pi**2/12 - ln(2)**2/2, Li_2(i) real part -pi**2/48, imaginary part G (Catalan)` |
| 2434 | `14355b06` | `Row` | `Clausen function` | `Cl_2(t) = -integral(0..t) ln(2*sin(x/2)) dx = sum_(k>=1) sin(k*t)/k**2; Cl_2(pi/2) = G; max at pi/3: Cl_2(pi/3) = 1.0149416064` |
| 2435 | `2dd70617` | `Row` | `Lambert W` | `W(x) solves W*e**W = x; integral W(x) dx = x*(W(x) - 1 + 1/W(x)) + C; integral(0..e) W(x) dx = e - 1` |
| 2436 | `45c27aef` | `Row` | `Beta incomplete and hypergeometric link` | `B(x; a, b) = (x**a/a)*2F1(a, 1 - b; a + 1; x); regularized I_x(a, b) is the binomial cdf: I_p(k + 1, n - k) = P(Bin(n, p) >= k + 1)` |
| 2437 | `1341b38a` | `Row` | `Incomplete gamma` | `gamma(s, x) = integral(0..x) t**(s-1)*e**(-t) dt, Gamma(s, x) = integral(x..inf) t**(s-1)*e**(-t) dt; chi-square cdf F(x; k) = gamma(k/2, x/2)/Gamma(k/2); Gamma(n + 1, x) = n!*e**(-x)*sum_(j=0..n) x**j/j! (n integer)` |
| 2438 | `b4c2582b` | `Row` | `Struve and Anger functions` | `H_nu(x) = (2*(x/2)**nu/(sqrt(pi)*Gamma(nu + 1/2))) * integral(0..pi/2) sin(x*cos(t))*sin(t)**(2*nu) dt (Re nu > -1/2); Anger J_nu(x) = (1/pi) integral(0..pi) cos(nu*t - x*sin(t)) dt` |
| 2439 | `e94a7f37` | `Row` | `Theta function and Jacobi transformation` | `theta_3(0, e**(-pi*t)) = sum_n e**(-pi*n**2*t) satisfies theta_3(0, e**(-pi/t)) = sqrt(t)*theta_3(0, e**(-pi*t)); Poisson summation sum_n f(n) = sum_k f^(k)` |
| 2440 | `575d1121` | `Row` | `Barnes G and Gauss multiplication` | `Gamma(n*z) = (2*pi)**((1 - n)/2)*n**(n*z - 1/2)*prod_(k=0..n-1) Gamma(z + k/n); Legendre duplication Gamma(z)*Gamma(z + 1/2) = 2**(1 - 2*z)*sqrt(pi)*Gamma(2*z)` |


#### P07.C18 Probability, Statistics and Information-Theory Integrals (extension)  (leaves 2441..2511, 71 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Expectations, moments and characteristic functions (checked by quadrature)** | |
| 2441 | `3fdcb63f` | `Row` | `integral(-inf..inf) exp(-x**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (normal density normalization (sigma > 0))` | `1` |
| 2442 | `0489f060` | `Row` | `integral(-inf..inf) x**2*exp(-(x - mu)**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (second moment of N(mu, sigma**2))` | `mu**2 + sigma**2` |
| 2443 | `97a1c412` | `Row` | `integral(-inf..inf) exp(t*x)*exp(-x**2/2)/sqrt(2*pi) (moment generating function of N(0, 1))` | `exp(t**2/2)` |
| 2444 | `5faf7c55` | `Row` | `integral(-inf..inf) cos(t*x)*exp(-x**2/2)/sqrt(2*pi) (characteristic function of N(0, 1))` | `exp(-t**2/2)` |
| 2445 | `b1be269e` | `Row` | `integral(0..inf) cos(t*x)*lam*exp(-lam*x) (real part of the exponential characteristic function lam/(lam - i*t))` | `lam**2/(lam**2 + t**2)` |
| 2446 | `be0c7c0f` | `Row` | `integral(0..inf) sin(t*x)*lam*exp(-lam*x) (imaginary part of lam/(lam - i*t))` | `lam*t/(lam**2 + t**2)` |
| 2447 | `1248b292` | `Row` | `integral(0..inf) exp(t*x)*lam*exp(-lam*x) (MGF of Exp(lam), t < lam)` | `lam/(lam - t)` |
| 2448 | `127d6cfa` | `Row` | `integral(0..inf) x**(k-1)*exp(-x/theta)/(Gamma(k)*theta**k) (Gamma(k, theta) density normalization (k = 2.5, theta = 0.5))` | `1` |
| 2449 | `5af2d583` | `Row` | `integral(0..inf) x*x**(k-1)*exp(-x/theta)/(Gamma(k)*theta**k) (mean of Gamma(k, theta))` | `k*theta` |
| 2450 | `8cf4dcd4` | `Row` | `integral(0..1) x**(a-1)*(1-x)**(b-1)/Beta(a, b) (Beta(a, b) density normalization)` | `1` |
| 2451 | `1915edd5` | `Row` | `integral(0..1) x*x**(a-1)*(1-x)**(b-1)/Beta(a, b) (mean of Beta(a, b))` | `a/(a + b)` |
| 2452 | `24a10520` | `Row` | `integral(0..1) (x - a/(a + b))**2*x**(a-1)*(1-x)**(b-1)/Beta(a, b) (variance of Beta(a, b))` | `a*b/((a + b)**2*(a + b + 1))` |
| 2453 | `ea204e5e` | `Row` | `integral(0..inf) exp(-(log(x) - mu)**2/(2*sigma**2))/(x*sigma*sqrt(2*pi)) (lognormal density normalization)` | `1` |
| 2454 | `4d3371fc` | `Row` | `integral(0..inf) x*exp(-(log(x) - mu)**2/(2*sigma**2))/(x*sigma*sqrt(2*pi)) (lognormal mean)` | `exp(mu + sigma**2/2)` |
| 2455 | `2f8b7eab` | `Row` | `integral(-inf..inf) 1/(pi*(1 + x**2)) (standard Cauchy density normalization; the mean does not exist (integral x/(pi*(1 + x**2)) diverges logarithmically))` | `1` |
| 2456 | `9aeb02b9` | `Row` | `integral(-inf..inf) cos(t*x)/(pi*(1 + x**2)) dx` | `e**(-\|t\|) (characteristic function of the standard Cauchy distribution; conditionally evaluated by residues)` |
| 2457 | `dbb35bde` | `Row` | `integral(-inf..inf) Gamma((nu + 1)/2)/(sqrt(nu*pi)*Gamma(nu/2))*(1 + x**2/nu)**(-(nu + 1)/2) (Student t density normalization (nu = 3.4))` | `1` |
| 2458 | `fc7aa967` | `Row` | `integral(-inf..inf) x**2*Gamma((nu + 1)/2)/(sqrt(nu*pi)*Gamma(nu/2))*(1 + x**2/nu)**(-(nu + 1)/2) (variance of Student t (nu > 2; nu = 3.4))` | `nu/(nu - 2)` |
| 2459 | `f87b94cf` | `Row` | `integral(0..inf) x**(k/2 - 1)*exp(-x/2)/(2**(k/2)*Gamma(k/2)) (chi-square density normalization (k = 3 here))` | `1` |
| 2460 | `6806cdec` | `Row` | `integral(-inf..inf) exp(-x)*exp(-exp(-x)) (Gumbel density normalization)` | `1` |
| 2461 | `6ce2b7d5` | `Row` | `integral(-inf..inf) x*exp(-x)*exp(-exp(-x)) (mean of the standard Gumbel distribution)` | `gamma_E` |
| 2462 | `7e420928` | `Row` | `integral(0..inf) (k/lam)*(x/lam)**(k-1)*exp(-(x/lam)**k) (Weibull density normalization (k = 1.4, lam = 1.2))` | `1` |
| 2463 | `48de4528` | `Row` | `integral(0..inf) x*(k/lam)*(x/lam)**(k-1)*exp(-(x/lam)**k) (Weibull mean)` | `lam*Gamma(1 + 1/k)` |
| 2464 | `c505956a` | `Row` | `integral(0..inf) exp(-x/b)/(2*b) (half of the Laplace density e**(-\|x\|/b)/(2*b) (b = 1.3), total mass 1)` | `1/2` |
| 2465 | `a1b2890d` | `Row` | `integral(-inf..inf) exp(-x)/(1 + exp(-x))**2 (logistic density normalization)` | `1` |
| 2466 | `4494e2a4` | `Row` | `integral(-inf..inf) x**2*exp(-x)/(1 + exp(-x))**2 (variance of the standard logistic distribution)` | `pi**2/3` |
| 2467 | `87eb490c` | `Row` | `integral(-inf..inf) (1/2)*(1 + erf(x/sqrt(2)))*exp(-x**2/2)/sqrt(2*pi) (E[Phi(Z)] = 1/2 for Z ~ N(0, 1))` | `1/2` |
| 2468 | `dd862f79` | `Row` | `integral(-inf..inf) (1/2)*(1 + erf(x/sqrt(2)))*exp(-(x - mu)**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (probit integral: E[Phi(X)] = Phi(mu/sqrt(1 + sigma**2)) for X ~ N(mu, sigma**2))` | `(1/2)*(1 + erf(mu/sqrt(1 + sigma**2)/sqrt(2)))` |
| 2469 | `2ae7f6cc` | `Row` | `integral(-inf..inf) (1/(1 + exp(-x)))*exp(-x**2/2)/sqrt(2*pi) (E[sigmoid(Z)] = 1/2 by symmetry)` | `1/2` |
| 2470 | `2af811e3` | `Row` | `Moments of the normal distribution` | `E[Z**(2k)] = (2k - 1)!! = (2k)!/(2**k*k!), E[Z**(2k+1)] = 0; E\|Z\|**p = 2**(p/2)*Gamma((p + 1)/2)/sqrt(pi)` |
| 2471 | `47cd4517` | `Row` | `Moments of the lognormal` | `E[X**n] = exp(n*mu + n**2*sigma**2/2); Var = (e**(sigma**2) - 1)*e**(2*mu + sigma**2); the lognormal is not determined by its moments` |
| 2472 | `4d92786c` | `Row` | `Moments of Gamma, Beta, chi-square` | `Gamma(k, theta): E[X**n] = theta**n*Gamma(k + n)/Gamma(k); Beta(a, b): E[X**n] = B(a + n, b)/B(a, b); chi-square(k): E[X**n] = 2**n*Gamma(k/2 + n)/Gamma(k/2)` |
| 2473 | `f089fb61` | `Row` | `Student t moments` | `E\|T\|**r = nu**(r/2)*Gamma((r + 1)/2)*Gamma((nu - r)/2)/(sqrt(pi)*Gamma(nu/2)) for r < nu; infinite for r >= nu` |
| 2474 | `385c0230` | `Row` | `Characteristic functions (table)` | `N(mu, s**2): e**(i*mu*t - s**2*t**2/2); Exp(lam): lam/(lam - i*t); Gamma(k, theta): (1 - i*theta*t)**(-k); uniform(a, b): (e**(i*b*t) - e**(i*a*t))/(i*(b - a)*t); Poisson(lam): exp(lam*(e**(i*t) - 1)); Cauchy: e**(-gamma*\|t\|); Laplace(b): 1/(1 + b**2*t**2); chi-square(k): (1 - 2*i*t)**(-k/2); binomial(n, p): (1 - p + p*e**(i*t))**n` |
| 2475 | `18ce5283` | `Row` | `Inversion and Levy continuity` | `f(x) = (1/(2*pi)) integral phi(t)*e**(-i*t*x) dt if phi in L1; Gil-Pelaez: F(x) = 1/2 - (1/pi) integral(0..inf) Im(e**(-i*t*x)*phi(t))/t dt; Levy: phi_n -> phi pointwise with phi continuous at 0 implies weak convergence` |
| 2476 | `f4f8b7f2` | `Row` | `Moment generating function and cumulants` | `M(t) = E[e**(t*X)], K(t) = ln M(t), cumulants kappa_n = K**(n)(0); N(mu, s**2): kappa_1 = mu, kappa_2 = s**2, kappa_n = 0 (n >= 3); Poisson(lam): kappa_n = lam; Exp(lam): kappa_n = (n - 1)!/lam**n` |
| 2477 | `07e40fab` | `Row` | `Convolution identities` | `sum of independent N(m_i, s_i**2) is N(sum m_i, sum s_i**2); Gamma(k_1, theta) + Gamma(k_2, theta) = Gamma(k_1 + k_2, theta); chi-square(k_1) + chi-square(k_2) = chi-square(k_1 + k_2); Cauchy(a_1) + Cauchy(a_2) = Cauchy(a_1 + a_2)` |
| 2478 | `23d4221c` | `Row` | `Order statistics density` | `f_(k:n)(x) = (n!/((k - 1)!*(n - k)!))*F(x)**(k-1)*(1 - F(x))**(n-k)*f(x); E[U_(k:n)] = k/(n + 1) for uniform samples (Beta(k, n - k + 1))` |
| 2479 | `1117f720` | `Row` | `Transformations of densities` | `if Y = g(X) monotone: f_Y(y) = f_X(g**(-1)(y))*\|d g**(-1)/dy\|; Box-Muller: (sqrt(-2*ln U_1)*cos(2*pi*U_2), sqrt(-2*ln U_1)*sin(2*pi*U_2)) are independent N(0, 1)` |
| 2480 | `94f0d8e0` | `Row` | `Bayes theorem for densities` | `p(theta \| x) = p(x \| theta)*p(theta)/integral p(x \| theta')*p(theta') dtheta'; evidence Z = integral p(x \| theta)*p(theta) dtheta` |
| 2481 | `8d1f0acb` | `Row` | `Conjugate evidence: Gaussian-Gaussian` | `integral N(y; theta, s**2)*N(theta; m, t**2) dtheta = N(y; m, s**2 + t**2); posterior N(theta; (y/s**2 + m/t**2)/(1/s**2 + 1/t**2), (1/s**2 + 1/t**2)**(-1))` |
| 2482 | `e0937b9a` | `Row` | `Conjugate evidence: Beta-Binomial` | `integral binom(n, k)*p**k*(1 - p)**(n-k)*Beta_pdf(p; a, b) dp = binom(n, k)*B(a + k, b + n - k)/B(a, b); posterior Beta(a + k, b + n - k)` |
| 2483 | `9117ca34` | `Row` | `Conjugate evidence: Dirichlet-Multinomial` | `integral multinomial(n; p)*Dir(p; alpha) dp = (n!/prod n_i!)*Gamma(alpha_0)/Gamma(alpha_0 + n)*prod Gamma(alpha_i + n_i)/Gamma(alpha_i)` |
| 2484 | `2537479d` | `Row` | `Conjugate evidence: Gamma-Poisson` | `integral Poisson(k; lam)*Gamma(lam; a, b) dlam = Gamma(k + a)/(Gamma(a)*k!)*(b/(1 + b))**a*(1/(1 + b))**k (negative binomial)` |
| 2485 | `f7013da4` | `Row` | `Conjugate evidence: Normal-Inverse-Gamma` | `marginal likelihood of n Gaussian observations with unknown mean and variance is a multivariate Student t; integral N(y; mu, sigma**2)*N(mu; m, sigma**2/kappa)*InvGamma(sigma**2; a, b) = t_(2a)(y; m, (b/a)*(1 + 1/kappa))` |
| 2486 | `44cffb0c` | `Row` | `Laplace approximation` | `integral exp(-n*f(theta)) dtheta ~ exp(-n*f(theta0))*(2*pi/n)**(d/2)*\|H\|**(-1/2) with H = Hessian of f at its minimum theta0; relative error O(1/n); Bayesian evidence ln Z ~ ln p(x \| theta_MAP) + ln p(theta_MAP) + (d/2) ln(2*pi) - (1/2) ln\|H_A\|` |
| 2487 | `e42efdfd` | `Row` | `BIC from the Laplace approximation` | `ln Z ~ ln p(x \| theta_hat) - (d/2)*ln(n) + O(1) (unit-information prior); BIC = -2*ln p(x \| theta_hat) + d*ln(n)` |
| 2488 | `3dc05ac0` | `Row` | `Laplace approximation with Stirling` | `n! = integral(0..inf) t**n*e**(-t) dt ~ sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12*n) + ...)` |
| 2489 | `82f2280a` | `Row` | `Evidence lower bound (ELBO)` | `ln p(x) = ELBO(q) + KL(q(z) \|\| p(z \| x)), ELBO = E_q[ln p(x, z)] - E_q[ln q(z)] = E_q[ln p(x \| z)] - KL(q(z) \|\| p(z)); ELBO <= ln p(x)` |
| 2490 | `5d4d3678` | `Row` | `ELBO with Gaussian posterior and standard normal prior` | `KL(N(mu, diag(s**2)) \|\| N(0, I)) = (1/2) sum_j (mu_j**2 + s_j**2 - 1 - ln s_j**2) (VAE regularizer)` |
| 2491 | `385361f9` | `Row` | `Gaussian expected log-likelihood` | `E_(z ~ N(m, s**2))[ln N(x; z, v)] = -(1/2)*ln(2*pi*v) - ((x - m)**2 + s**2)/(2*v)` |
| 2492 | `7a3177f5` | `Row` | `Reparameterization gradient` | `grad_phi E_(z ~ q_phi)[f(z)] = E_(eps ~ N(0, I))[grad_phi f(mu_phi + sigma_phi*eps)]; score-function (REINFORCE) estimator E[f(z)*grad ln q_phi(z)]` |
| 2493 | `4afa8a2e` | `Row` | `KL between Gaussians` | `KL(N(m_1, s_1**2) \|\| N(m_2, s_2**2)) = ln(s_2/s_1) + (s_1**2 + (m_1 - m_2)**2)/(2*s_2**2) - 1/2; multivariate: (1/2)*(tr(S_2**(-1)*S_1) + (m_2 - m_1)^T*S_2**(-1)*(m_2 - m_1) - d + ln(det S_2/det S_1))` |
| 2494 | `175f2859` | `Row` | `Differential entropies` | `Gaussian (1/2)*ln(2*pi*e*s**2); multivariate (1/2)*ln((2*pi*e)**d*det S); exponential 1 - ln(lam); uniform(a, b) ln(b - a); Laplace(b) 1 + ln(2*b); logistic(s) ln(s) + 2; Cauchy(gamma) ln(4*pi*gamma); Gamma(k, theta) k + ln(theta) + ln Gamma(k) + (1 - k)*psi(k); Beta(a, b) ln B(a, b) - (a - 1)*psi(a) - (b - 1)*psi(b) + (a + b - 2)*psi(a + b)` |
| 2495 | `045cc738` | `Row` | `Maximum-entropy distributions` | `given mean and variance on R: Gaussian; on [0, inf) with given mean: exponential; on a bounded interval: uniform; given E ln X and E X on (0, inf): gamma` |
| 2496 | `9a7cfafd` | `Row` | `Mutual information of a bivariate Gaussian` | `I(X; Y) = -(1/2)*ln(1 - rho**2) (rho the correlation); I(X; Y) = H(X) + H(Y) - H(X, Y) = KL(p_(XY) \|\| p_X*p_Y)` |
| 2497 | `69ab2b11` | `Row` | `Jensen-Shannon divergence and Renyi entropy` | `JSD(P, Q) = (1/2)*KL(P \|\| M) + (1/2)*KL(Q \|\| M), M = (P + Q)/2, bounded by ln 2; Renyi H_a(p) = (1/(1 - a))*ln integral p**a dx, a -> 1 gives Shannon; Gaussian: H_a = (1/2)*ln(2*pi*s**2) + ln(a)/(2*(a - 1))` |
| 2498 | `ef01514c` | `Row` | `Fisher information and Cramer-Rao` | `I(theta) = E[(d ln p/d theta)**2] = -E[d**2 ln p/d theta**2]; N(theta, s**2): 1/s**2; Poisson(lam): 1/lam; Bernoulli(p): 1/(p*(1 - p)); Var(estimator) >= 1/(n*I(theta)); Fisher metric on Gaussians` |
| 2499 | `01666d29` | `Row` | `Exponential family log-partition` | `p(x \| theta) = h(x)*exp(theta^T*T(x) - A(theta)), A(theta) = ln integral h(x)*exp(theta^T*T(x)) dx; grad A = E[T], Hessian A = Cov[T]; Gaussian A = mu**2/(2*s**2) + ln s; Poisson A = e**theta; Bernoulli A = ln(1 + e**theta); Gamma A = ln Gamma(k) - k*ln(-theta)` |
| 2500 | `5f9fe7e8` | `Row` | `Exponential-family KL` | `KL(p_theta1 \|\| p_theta2) = A(theta2) - A(theta1) - (theta2 - theta1)^T*grad A(theta1) (Bregman divergence of the log-partition)` |
| 2501 | `8e489f6a` | `Row` | `Cross-entropy of Gaussians` | `H(p, q) = -integral p*ln q = ln(s_q*sqrt(2*pi)) + (s_p**2 + (m_p - m_q)**2)/(2*s_q**2)` |
| 2502 | `9b6a700a` | `Row` | `Wasserstein distance between Gaussians` | `W_2**2(N(m_1, S_1), N(m_2, S_2)) = \|m_1 - m_2\|**2 + tr(S_1 + S_2 - 2*(S_2**(1/2)*S_1*S_2**(1/2))**(1/2)); 1D W_2**2 = (m_1 - m_2)**2 + (s_1 - s_2)**2` |
| 2503 | `ccf6361f` | `Row` | `Hellinger and Bhattacharyya` | `BC(p, q) = integral sqrt(p*q); Gaussians: BC = sqrt(2*s_1*s_2/(s_1**2 + s_2**2))*exp(-(m_1 - m_2)**2/(4*(s_1**2 + s_2**2))); H**2 = 1 - BC` |
| 2504 | `8f841fa4` | `Row` | `Chernoff information and large deviations` | `C(P, Q) = -min_(0 <= s <= 1) ln integral p**s*q**(1-s) dx; Cramer theorem P(S_n/n >= a) ~ exp(-n*I(a)), I(a) = sup_t (t*a - K(t))` |
| 2505 | `0ae1706c` | `Row` | `Characteristic function of the sum and Fourier` | `phi_(X+Y) = phi_X*phi_Y for independent X, Y; density of the sum is the convolution f_X * f_Y; Fourier transform of a product is a convolution` |
| 2506 | `f4068944` | `Row` | `Expected maximum of Gaussians` | `E[max(Z_1, ..., Z_n)] ~ sqrt(2*ln n) - (ln ln n + ln(4*pi))/(2*sqrt(2*ln n)); E[max(Z_1, Z_2)] = 1/sqrt(pi); E[max(0, Z)] = 1/sqrt(2*pi)` |
| 2507 | `a4a7c7f5` | `Row` | `Gaussian tail integrals` | `integral(a..inf) e**(-x**2/2) dx/sqrt(2*pi) = Q(a) = erfc(a/sqrt(2))/2 <= e**(-a**2/2)/2 (a >= 0); Mills ratio bounds a/(1 + a**2)*phi(a) < Q(a) < phi(a)/a (a > 0)` |
| 2508 | `22b9032b` | `Row` | `Truncated normal moments` | `for Z ~ N(0, 1) truncated to (a, b): E = (phi(a) - phi(b))/(Phi(b) - Phi(a)); Var = 1 + (a*phi(a) - b*phi(b))/(Phi(b) - Phi(a)) - ((phi(a) - phi(b))/(Phi(b) - Phi(a)))**2` |
| 2509 | `798dce16` | `Row` | `Stein lemma` | `E[(Z - mu)*g(Z)] = sigma**2*E[g'(Z)] for Z ~ N(mu, sigma**2); E[Z*g(Z)] = E[g'(Z)] for Z ~ N(0, 1)` |
| 2510 | `ccc8a9f6` | `Row` | `Bivariate normal orthant probability` | `P(X > 0, Y > 0) = 1/4 + asin(rho)/(2*pi); E[sign(X)*sign(Y)] = (2/pi)*asin(rho) (Sheppard)` |
| 2511 | `5bc2bf8b` | `Row` | `Owen T and bivariate normal` | `T(h, a) = (1/(2*pi)) integral(0..a) exp(-h**2*(1 + x**2)/2)/(1 + x**2) dx; Phi_2(h, k; rho) tabulated via Owen T` |


#### P07.C19 Machine-Learning Integrals - Activations, Kernels, Neural-Network Gaussian Expectations (extension)  (leaves 2512..2559, 48 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Antiderivatives of activation functions (differentiation-checked)** | |
| 2512 | `3c2b39c9` | `Row` | `1/(1 + e**(-x)) (sigmoid -> softplus)` | `ln(1 + e**x) + C` |
| 2513 | `ad4e0da8` | `Row` | `(1/(1 + e**(-x)))**2 (sigmoid squared)` | `ln(1 + e**x) - 1/(1 + e**(-x)) + C` |
| 2514 | `c9a170d6` | `Row` | `e**(-x)/(1 + e**(-x))**2 (sigmoid derivative s(x)*(1 - s(x)))` | `1/(1 + e**(-x)) + C` |
| 2515 | `689b133e` | `Row` | `tanh(x) (tanh -> log-cosh)` | `ln(cosh(x)) + C` |
| 2516 | `1037c0e5` | `Row` | `1 - tanh(x)**2 (sech**2)` | `tanh(x) + C` |
| 2517 | `f8882164` | `Row` | `ln(1 + e**x) (softplus antiderivative, x < 0 (series region); Li2(z) dilogarithm)` | `-Li2(-e**x) + C` |
| 2518 | `1531f2f4` | `Row` | `x/(1 + e**(-x)) (SiLU/Swish antiderivative, x < 0)` | `x*ln(1 + e**x) + Li2(-e**x) + C` |
| 2519 | `1366034d` | `Row` | `x*(1/(1 + e**(-x)))*(1 - 1/(1 + e**(-x))) (x*s'(x))` | `x/(1 + e**(-x)) - ln(1 + e**x) + C` |
| 2520 | `2ad0548f` | `Row` | `(1/2)*x*(1 + erf(x/sqrt(2))) (GELU(x) = x*Phi(x) exactly)` | `((x**2 - 1)/4)*(1 + erf(x/sqrt(2))) + x*e**(-x**2/2)/(2*sqrt(2*pi)) + C` |
| 2521 | `0ad42cd9` | `Row` | `(1/2)*(1 + erf(x/sqrt(2))) (Phi(x) antiderivative = x*Phi(x) + phi(x))` | `(x/2)*(1 + erf(x/sqrt(2))) + e**(-x**2/2)/sqrt(2*pi) + C` |
| 2522 | `41b71585` | `Row` | `x*e**(-x**2/2)/sqrt(2*pi) (x*phi(x))` | `-e**(-x**2/2)/sqrt(2*pi) + C` |
| 2523 | `07435d0c` | `Row` | `erf(x) (erf activation antiderivative)` | `x*erf(x) + e**(-x**2)/sqrt(pi) + C` |
| | | | **Gaussian expectations of activations (z ~ N(0, s2), checked by quadrature with sigma = 1.3, s = sigma)** | |
| 2524 | `b1f37527` | `Row` | `integral(0..inf) x*exp(-x**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (E[ReLU(z)] = integral(0..inf) z*density for z ~ N(0, sigma**2))` | `sigma/sqrt(2*pi)` |
| 2525 | `ec445dbd` | `Row` | `integral(-inf..inf) max(0, x)**2*exp(-x**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (E[ReLU(z)**2] = sigma**2/2)` | `sigma**2/2` |
| 2526 | `d09fc92e` | `Row` | `integral(-inf..inf) x*(1/2)*(1 + erf(x/sqrt(2)))*exp(-x**2/2)/sqrt(2*pi) (E[GELU(z)] for z ~ N(0, 1): by Stein's lemma E[z*Phi(z)] = E[phi(z)] = 1/(2*sqrt(pi)))` | `1/(2*sqrt(pi))` |
| 2527 | `fbd7884a` | `Row` | `integral(-inf..inf) erf(x)**2*exp(-x**2/(2*sigma**2))/(sqrt(2*pi)*sigma) (E[erf(z)**2] for z ~ N(0, sigma**2): NNGP kernel of erf networks)` | `(2/pi)*asin(2*sigma**2/(1 + 2*sigma**2))` |
| 2528 | `1f5025ac` | `Row` | `integral(-inf..inf) (1/(1 + exp(-x)))*exp(-x**2/2)/sqrt(2*pi) (E[sigmoid(z)] = 1/2 by symmetry)` | `1/2` |
| 2529 | `96788dea` | `Row` | `integral(-inf..inf) (1/(1 + exp(-(a*x))))*exp(-x**2/2)/sqrt(2*pi) (E[sigmoid(a*z)] = 1/2 for any a)` | `1/2` |
| 2530 | `5806f42d` | `Row` | `integral(-inf..inf) (1/2)*(1 + erf(a*x/sqrt(2)))*exp(-x**2/2)/sqrt(2*pi) (E[Phi(a*z)] = 1/2)` | `1/2` |
| 2531 | `4e312eec` | `Row` | `integral(-inf..inf) exp(x)*exp(-x**2/2)/sqrt(2*pi) (E[e**z] (lognormal mean))` | `exp(1/2)` |
| 2532 | `6ad3913c` | `Row` | `integral(a..inf) (x - a)*exp(-x**2/2)/sqrt(2*pi) (E[(z - a)_+] = phi(a) - a*(1 - Phi(a)) (hinge / Black-Scholes expected payoff, a = 1.7))` | `exp(-a**2/2)/sqrt(2*pi) - a*(1 - (1/2)*(1 + erf(a/sqrt(2))))` |
| 2533 | `e17c0757` | `Row` | `integral(0..inf) 2*x*exp(-x**2/2)/sqrt(2*pi) (E\|z\| = 2*integral(0..inf) z*phi(z) dz = sqrt(2/pi))` | `sqrt(2/pi)` |
| 2534 | `ea1093fb` | `Row` | `integral(-inf..inf) max(0, x)*x*exp(-x**2/2)/sqrt(2*pi) (E[z*ReLU(z)] = E[ReLU'(z)] = P(z > 0) = 1/2 (Stein lemma))` | `1/2` |
| | | | **Arc-cosine, NNGP, NTK, Gaussian-process and attention kernels** | |
| 2535 | `a2c42c86` | `Row` | `Arc-cosine kernel of degree 0 (step activation)` | `k_0(x, y) = E_w[H(w.x)*H(w.y)] = (pi - theta)/(2*pi), theta = angle(x, y), w ~ N(0, I)` |
| 2536 | `4499ab65` | `Row` | `Arc-cosine kernel of degree 1 (ReLU)` | `E_w[relu(w.x)*relu(w.y)] = (1/(2*pi))*\|x\|*\|y\|*(sin(theta) + (pi - theta)*cos(theta)), w ~ N(0, I); theta = arccos(x.y/(\|x\|\|y\|)) (Cho-Saul)` |
| 2537 | `0abd3b51` | `Row` | `Arc-cosine kernel of degree 2` | `E_w[relu(w.x)**2*relu(w.y)**2] = (1/(2*pi))*\|x\|**2*\|y\|**2*(3*sin(theta)*cos(theta) + (pi - theta)*(1 + 2*cos(theta)**2))` |
| 2538 | `8628ee90` | `Row` | `Arc-cosine kernel, general degree` | `k_n(x, y) = 2*E_w[Theta(w.x)*Theta(w.y)*(w.x)**n*(w.y)**n] = (1/pi)*\|x\|**n*\|y\|**n*J_n(theta) with J_n(theta) = (-1)**n*(sin(theta))**(2n+1)*((1/sin(theta))*d/dtheta)**n ((pi - theta)/sin(theta)); J_0 = pi - theta, J_1 = sin(theta) + (pi - theta)*cos(theta), J_2 = 3*sin(theta)*cos(theta) + (pi - theta)*(1 + 2*cos(theta)**2)` |
| 2539 | `05636fd8` | `Row` | `ReLU NNGP / NTK recursion` | `for a depth-L fully connected ReLU network with weight variance sigma_w**2 and bias variance sigma_b**2: K^(l+1)(x, y) = sigma_b**2 + (sigma_w**2/(2*pi))*sqrt(K^l(x, x)*K^l(y, y))*(sin(theta^l) + (pi - theta^l)*cos(theta^l)); NTK Theta^(l+1) = K^(l+1) + sigma_w**2*Theta^l*E[relu'(u)*relu'(v)], E[relu'*relu'] = (pi - theta^l)/(2*pi)` |
| 2540 | `cf99780a` | `Row` | `erf NNGP kernel` | `E[erf(u)*erf(v)] = (2/pi)*arcsin(2*K_12/sqrt((1 + 2*K_11)*(1 + 2*K_22))) for (u, v) ~ N(0, K) (Williams 1997)` |
| 2541 | `90a67961` | `Row` | `Probit (Phi) NNGP kernel` | `E[Phi(u)*Phi(v)] = 1/4 + (1/(2*pi))*arcsin(K_12/sqrt((1 + K_11)*(1 + K_22))) for (u, v) ~ N(0, K)` |
| 2542 | `0c1e67df` | `Row` | `Heaviside correlation (Sheppard)` | `E[sign(u)*sign(v)] = (2/pi)*arcsin(rho) for unit-variance bivariate normal (u, v) with correlation rho` |
| 2543 | `7779f252` | `Row` | `Gaussian expectation of a product of linear/ReLU` | `E[relu(u)*v] = Cov(u, v)/2 for jointly Gaussian zero-mean (u, v) (Stein: E[v*relu(u)] = Cov(u, v)*E[relu'(u)] = Cov(u, v)/2)` |
| 2544 | `de7e5fb2` | `Row` | `Mean-field Gaussian integral for networks` | `q^(l+1) = sigma_w**2 * integral Dz phi(sqrt(q^l)*z)**2 + sigma_b**2 with Dz = e**(-z**2/2) dz/sqrt(2*pi); correlation map c^(l+1) = (sigma_w**2 * integral Dz_1 Dz_2 phi(u_1)*phi(u_2) + sigma_b**2)/q^(l+1), u_1 = sqrt(q)*z_1, u_2 = sqrt(q)*(c*z_1 + sqrt(1 - c**2)*z_2) (Poole et al, Schoenholz et al)` |
| 2545 | `e6402360` | `Row` | `Gaussian-process kernel from Bochner` | `k(tau) = integral e**(i*omega*tau)*S(omega) domega (Bochner theorem: stationary positive definite kernels are Fourier transforms of nonnegative measures); RBF k = e**(-tau**2/(2*l**2)) has S = N(0, 1/l**2)` |
| 2546 | `d4262107` | `Row` | `Matern kernel spectral density` | `k_nu(r) = (2**(1 - nu)/Gamma(nu))*(sqrt(2*nu)*r/l)**nu*K_nu(sqrt(2*nu)*r/l); spectral density S(omega) proportional to (2*nu/l**2 + omega**2)**(-(nu + d/2)); nu = 1/2: exponential e**(-r/l); nu = 3/2: (1 + sqrt(3)*r/l)*e**(-sqrt(3)*r/l); nu -> inf: RBF` |
| 2547 | `f1758a2d` | `Row` | `Random Fourier features` | `k(x - y) = E_(omega ~ S, b ~ U[0, 2*pi])[2*cos(omega.x + b)*cos(omega.y + b)]; approximation error O(1/sqrt(D)) in D features (Rahimi-Recht)` |
| 2548 | `7e42ed65` | `Row` | `Performer / positive random features` | `exp(q.k) = E_(w ~ N(0, I))[exp(w.q - \|q\|**2/2)*exp(w.k - \|k\|**2/2)]; softmax attention kernel exp(q.k/sqrt(d)) = exp(\|q\|**2/(2*sqrt(d)))*exp(\|k\|**2/(2*sqrt(d)))*exp(-\|q - k\|**2/(2*sqrt(d)))` |
| 2549 | `0eb36388` | `Row` | `Softmax attention as a kernel smoother` | `out(q) = sum_i K(q, k_i)*v_i/sum_i K(q, k_i) with K = exp(q.k/sqrt(d)) is the Nadaraya-Watson estimator; the continuous limit is out(q) = integral K(q, k)*v(k) dmu(k)/integral K(q, k) dmu(k)` |
| 2550 | `3f361102` | `Row` | `Attention with Gaussian keys` | `if keys k ~ N(m, S) and values v(k) = A*k: E[softmax-weighted v] with weights exp(q.k) equals A*(m + S*q) (exponential tilting of a Gaussian)` |
| 2551 | `4e7a8fdd` | `Row` | `Log-sum-exp and softmax integrals` | `integral exp(x.t) dN(t; m, S) = exp(x.m + x^T*S*x/2); softmax normalizer Z(x) = sum e**(x_i), log Z convex with grad = softmax, Hessian = diag(p) - p*p^T` |
| 2552 | `b7988d2b` | `Row` | `Gumbel-max trick` | `argmax_i (x_i + G_i) with G_i iid standard Gumbel has distribution softmax(x); E[max_i (x_i + G_i)] = ln sum e**(x_i) + gamma_E` |
| 2553 | `069ac229` | `Row` | `Integral probability metrics` | `MMD**2(P, Q) = E[k(x, x')] - 2*E[k(x, y)] + E[k(y, y')] with kernel mean embeddings; Gaussian kernel with P = N(m_1, s_1**2), Q = N(m_2, s_2**2) in 1D: E k(x, y) = sqrt(h**2/(h**2 + s_1**2 + s_2**2))*exp(-(m_1 - m_2)**2/(2*(h**2 + s_1**2 + s_2**2)))` |
| 2554 | `8cdb6008` | `Row` | `Optimal transport duality` | `W_c(mu, nu) = inf_pi integral c dpi = sup_(phi(x) + psi(y) <= c(x, y)) (integral phi dmu + integral psi dnu) (Kantorovich); W_1 dual with 1-Lipschitz f: sup (E_mu f - E_nu f)` |
| 2555 | `7be8e9a1` | `Row` | `Diffusion models and score matching integrals` | `denoising score matching: E[\|s_theta(x_t, t) + eps/sigma_t\|**2] with x_t = alpha_t*x_0 + sigma_t*eps; Gaussian marginals p_t = N(alpha_t*m, alpha_t**2*S + sigma_t**2*I); reverse SDE drift f - g**2*grad ln p_t` |
| 2556 | `8758e028` | `Row` | `Gaussian-mixture integrals` | `integral N(x; m_1, S_1)*N(x; m_2, S_2) dx = N(m_1; m_2, S_1 + S_2) (overlap); entropy of a mixture has no closed form but bounded by the Gaussian-overlap (Kolchinsky-Tracey) bounds` |
| 2557 | `6e78a8d6` | `Row` | `Dropout / noise expectations` | `E[(x*z/p)**2] = x**2/p for z ~ Bernoulli(p); Gaussian dropout x*(1 + sqrt((1 - p)/p)*eps) preserves the mean; expected loss under input noise eps ~ N(0, s**2) adds the Tikhonov term s**2*\|grad f\|**2/2` |
| 2558 | `b7b64d56` | `Row` | `Cross-entropy and logistic loss integrals` | `E_(x ~ N(mu, s**2))[ln(1 + e**(-y*x))] has no closed form; bound by Jensen ln(1 + e**(-y*mu + s**2/2)); the probit approximation sigma(x) ~ Phi(lam*x) with lam = sqrt(pi/8) gives E[sigma(x)] ~ sigma(mu/sqrt(1 + pi*s**2/8))` |
| 2559 | `58d7b59e` | `Row` | `Positional encoding and Fourier features` | `inner product of sinusoidal encodings sum_k cos(omega_k*(t - s)) = Re sum e**(i*omega_k*(t - s)): kernel depends only on t - s; for omega_k log-spaced it approximates a stationary kernel (Bochner)` |


#### P07.C20 Statistical-Mechanics and Physics Integrals (extension)  (leaves 2560..2607, 48 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Planck, Stefan-Boltzmann, Wien, Debye, Bose and Fermi integrals (numerically checked)** | |
| 2560 | `e40de3dd` | `Row` | `integral(0..inf) x**3/(e**x - 1) (Planck energy-density integral: u = (pi**2*k**4/(15*hbar**3*c**3))*T**4)` | `pi**4/15` |
| 2561 | `0fa7115d` | `Row` | `integral(0..inf) x**2/(e**x - 1) (photon number density n = (2*zeta(3)/pi**2)*(k*T/(hbar*c))**3)` | `2*zeta(3)` |
| 2562 | `24ebeff8` | `Row` | `integral(0..inf) x**4*e**x/(e**x - 1)**2 (photon-gas heat capacity kernel (d u/d T))` | `4*pi**4/15` |
| 2563 | `6abb0fd6` | `Row` | `integral(0..inf) x**5/(e**x - 1) (Wien-type moment for the photon number flux)` | `8*pi**6/63` |
| 2564 | `fdd09c21` | `Row` | `integral(0..inf) x**3/(e**x + 1) (fermionic analogue: (7/8)*pi**4/15)` | `7*pi**4/120` |
| 2565 | `ae2426b5` | `Row` | `integral(0..inf) x**2/(e**x + 1) (fermion number integral (3/4)*2*zeta(3))` | `3*zeta(3)/2` |
| 2566 | `58ec6184` | `Row` | `integral(0..inf) x**4*e**x/(e**x - 1)**2 (Debye low-temperature limit: C_V = (12*pi**4/5)*N*k*(T/theta_D)**3 = 9*N*k*(T/theta_D)**3 * (4*pi**4/15))` | `4*pi**4/15` |
| 2567 | `b55ad47a` | `Row` | `integral(0..inf) 4*pi*x**2*(a/(2*pi))**(3/2)*exp(-a*x**2/2) (Maxwell-Boltzmann speed distribution normalization (a = m/(k*T) = 1.7))` | `1` |
| 2568 | `b5c3e18e` | `Row` | `integral(0..inf) x*4*pi*x**2*(a/(2*pi))**(3/2)*exp(-a*x**2/2) (mean speed sqrt(8*k*T/(pi*m)))` | `sqrt(8/(pi*a))` |
| 2569 | `c8f80db9` | `Row` | `integral(0..inf) x**2*4*pi*x**2*(a/(2*pi))**(3/2)*exp(-a*x**2/2) (mean square speed 3*k*T/m)` | `3/a` |
| 2570 | `2aad8337` | `Row` | `integral(0..pi) (1 + cos(x)**2)/2*sin(x)*2*pi (Thomson cross-section in units of r_e**2: sigma_T = 8*pi*r_e**2/3)` | `8*pi/3` |
| 2571 | `03b73909` | `Row` | `integral(-inf..inf) (gamma/2)**2/((x - e0)**2 + (gamma/2)**2) (Breit-Wigner / Lorentzian line: integral = pi*Gamma/2 (peak 1 at E = E0))` | `pi*gamma/2` |
| 2572 | `7fb98919` | `Row` | `integral(0..inf) x**2/sinh(x)**2 (Fermi-gas / Sommerfeld kernel)` | `pi**2/6` |
| 2573 | `57e5ab56` | `Row` | `integral(0..inf) x**2*e**x/(e**x + 1)**2 (Sommerfeld expansion second-order coefficient: integral x**2*(-f'(x)) = pi**2/6)` | `pi**2/6` |
| 2574 | `c634e25a` | `Row` | `integral(-inf..inf) e**x/(e**x + 1)**2 (integral of -df/dE over all E (Fermi function step-width kernel))` | `1` |
| 2575 | `f7e7ac54` | `Row` | `integral(-inf..inf) x**2*e**x/(e**x + 1)**2 (integral over the full line of x**2*(-f') = pi**2/3)` | `pi**2/3` |
| 2576 | `c8a04021` | `Row` | `integral(0..inf) x**(1/2)/(e**x + 1) (3D Fermi gas density integral, eta(3/2) = (1 - 2**(-1/2))*zeta(3/2))` | `Gamma(3/2)*eta(3/2)` |
| 2577 | `61e6a764` | `Row` | `integral(0..inf) x**(1/2)/(e**x - 1) (Bose-Einstein condensation: n*lambda_T**3 = zeta(3/2) = 2.612 at T_c)` | `Gamma(3/2)*zeta(3/2)` |
| 2578 | `c8d05d5b` | `Row` | `integral(0..inf) x**(3/2)/(e**x - 1) (energy integral of an ideal Bose gas)` | `Gamma(5/2)*zeta(5/2)` |
| | | | **Partition functions, thermodynamic and scattering integrals** | |
| 2579 | `bed5ba02` | `Row` | `Classical ideal gas partition function` | `Z_1 = (1/h**3) integral d**3 q d**3 p exp(-beta*p**2/(2*m)) = V/lambda**3 with thermal wavelength lambda = h/sqrt(2*pi*m*k*T); Z_N = Z_1**N/N!; free energy F = -N*k*T*(ln(V/(N*lambda**3)) + 1)` |
| 2580 | `3f64f39f` | `Row` | `Harmonic oscillator partition functions` | `classical: Z = k*T/(hbar*omega); quantum: Z = 1/(2*sinh(beta*hbar*omega/2)); mean energy U = (hbar*omega/2)*coth(beta*hbar*omega/2); heat capacity C = k*(x/(2*sinh(x/2)))**2 with x = hbar*omega/(k*T)` |
| 2581 | `80422aba` | `Row` | `Einstein and Debye solids` | `Einstein C_V = 3*N*k*x**2*e**x/(e**x - 1)**2; Debye C_V = 9*N*k*(T/theta_D)**3*integral(0..theta_D/T) x**4*e**x/(e**x - 1)**2 dx; low T: (12*pi**4/5)*N*k*(T/theta_D)**3; high T: 3*N*k (Dulong-Petit)` |
| 2582 | `a28a0b30` | `Row` | `Planck law` | `spectral energy density u(nu) = (8*pi*h*nu**3/c**3)/(e**(h*nu/(k*T)) - 1); total u = (8*pi**5*k**4/(15*h**3*c**3))*T**4 = a*T**4; Stefan-Boltzmann sigma = a*c/4 = pi**2*k**4/(60*hbar**3*c**2) = 5.670e-8 W m**-2 K**-4` |
| 2583 | `1dbe646f` | `Row` | `Wien displacement law` | `maximum of x**3/(e**x - 1) at x = 4.96511 solving x = 5*(1 - e**(-x)); lambda_max*T = hc/(4.96511*k) = 2.8978e-3 m K; in frequency 2.82144*k*T/h` |
| 2584 | `0ae135a4` | `Row` | `Rayleigh-Jeans and Wien limits` | `u(nu) ~ 8*pi*nu**2*k*T/c**3 for h*nu << k*T; u(nu) ~ (8*pi*h*nu**3/c**3)*e**(-h*nu/(k*T)) for h*nu >> k*T` |
| 2585 | `0c70cf76` | `Row` | `Fermi-Dirac integral` | `F_j(eta) = (1/Gamma(j + 1)) integral(0..inf) t**j/(e**(t - eta) + 1) dt = -Li_(j+1)(-e**eta) (j > -1); F_0(eta) = ln(1 + e**eta); F_j(eta) -> e**eta (eta -> -inf), eta**(j+1)/Gamma(j + 2) (eta -> +inf)` |
| 2586 | `6ef20c14` | `Row` | `Sommerfeld expansion` | `integral(0..inf) H(e)*f(e) de = integral(0..mu) H(e) de + (pi**2/6)*(k*T)**2*H'(mu) + (7*pi**4/360)*(k*T)**4*H'''(mu) + ... (f the Fermi function, H smooth with H(0) = 0)` |
| 2587 | `6bfe4d0f` | `Row` | `Fermi gas (3D)` | `N = (V/(2*pi**2))*(2*m/hbar**2)**(3/2)*integral(0..inf) e**(1/2)/(e**((e - mu)/(k*T)) + 1) de; T = 0: E_F = (hbar**2/(2*m))*(3*pi**2*n)**(2/3), energy U = (3/5)*N*E_F, pressure P = (2/5)*n*E_F; electronic heat capacity C = (pi**2/2)*N*k*(k*T/E_F)` |
| 2588 | `d0d74855` | `Row` | `Bose-Einstein integrals` | `g_s(z) = Li_s(z) = (1/Gamma(s)) integral(0..inf) t**(s-1)/(e**t/z - 1) dt; BEC critical temperature k*T_c = (2*pi*hbar**2/m)*(n/zeta(3/2))**(2/3); condensate fraction N_0/N = 1 - (T/T_c)**(3/2)` |
| 2589 | `bfc054f0` | `Row` | `Photon gas` | `U = (pi**2/15)*V*(k*T)**4/(hbar*c)**3, P = U/(3*V), S = (4/3)*U/T, F = -U/3; radiation pressure P = (4*sigma/(3*c))*T**4` |
| 2590 | `30e84ca2` | `Row` | `Canonical partition function as a Laplace transform` | `Z(beta) = integral g(E)*e**(-beta*E) dE with density of states g(E); g(E) = Laplace inverse; microcanonical-to-canonical via steepest descent: ln Z ~ S(E*)/k - beta*E*, E* solving 1/T = dS/dE` |
| 2591 | `b6401d54` | `Row` | `Quartic integral` | `integral(-inf..inf) exp(-a*x**2 - b*x**4) dx = (1/2)*sqrt(a/b)*exp(a**2/(8*b))*K_(1/4)(a**2/(8*b)) (a > 0, b > 0)` |
| 2592 | `5377212e` | `Row` | `Ising model transfer matrix` | `Z_N = lambda_+**N + lambda_-**N with lambda_pm = e**(beta*J)*cosh(beta*h) +- sqrt(e**(2*beta*J)*sinh(beta*h)**2 + e**(-2*beta*J)); free energy per site f = -k*T*ln(lambda_+)` |
| 2593 | `0a723d27` | `Row` | `Onsager critical temperature` | `sinh(2*J/(k*T_c)) = 1, i.e. k*T_c = 2*J/ln(1 + sqrt(2)) = 2.269185*J; free energy f = -k*T*(ln 2 + (1/(2*pi**2)) integral(0..pi) integral(0..pi) ln(cosh(2*K)**2 - sinh(2*K)*(cos(t) + cos(s))) dt ds)` |
| 2594 | `af24cf8e` | `Row` | `Virial coefficients` | `B_2(T) = -(1/2) integral (e**(-beta*u(r)) - 1) d**3 r = -2*pi*integral(0..inf) (e**(-beta*u(r)) - 1) r**2 dr; hard spheres B_2 = 2*pi*sigma**3/3; Lennard-Jones via the Gamma function and Kummer series` |
| 2595 | `1cc1fe9c` | `Row` | `Rutherford scattering` | `dsigma/dOmega = (Z_1*Z_2*e**2/(4*E))**2/sin(theta/2)**4 (Gaussian units with e**2 -> e**2/(4*pi*eps0)); total cross-section diverges for the unscreened Coulomb potential (integral dOmega/sin**4(theta/2) diverges at theta -> 0)` |
| 2596 | `b8d73025` | `Row` | `Scattering by a hard sphere` | `low energy sigma = 4*pi*a**2 (s-wave); high energy sigma -> 2*pi*a**2 (geometric plus diffraction); partial wave sigma = (4*pi/k**2) sum_l (2*l + 1)*sin(delta_l)**2` |
| 2597 | `54b4cd11` | `Row` | `Born approximation` | `f(theta) = -(m/(2*pi*hbar**2)) integral V(r)*e**(i*(k - k').r) d**3 r; Yukawa V = g*e**(-mu*r)/r: f = -2*m*g/(hbar**2*(mu**2 + q**2)), q = 2*k*sin(theta/2); screened Coulomb Rutherford limit mu -> 0` |
| 2598 | `299220a5` | `Row` | `Optical theorem` | `sigma_tot = (4*pi/k)*Im f(0); unitarity of the S-matrix; partial-wave unitarity \|S_l\| = 1 for elastic scattering` |
| 2599 | `6fd9d720` | `Row` | `Thomson and Klein-Nishina cross sections` | `Thomson: dsigma/dOmega = (r_e**2/2)*(1 + cos(theta)**2), sigma_T = 8*pi*r_e**2/3 = 6.652e-29 m**2; Klein-Nishina total sigma = 2*pi*r_e**2*((1 + k)/k**2*(2*(1 + k)/(1 + 2*k) - ln(1 + 2*k)/k) + ln(1 + 2*k)/(2*k) - (1 + 3*k)/(1 + 2*k)**2), k = h*nu/(m*c**2)` |
| 2600 | `577c22f2` | `Row` | `Cross section and rate integrals` | `N = L * sigma (events = integrated luminosity times cross-section); sigma = integral (dsigma/dOmega) dOmega = 2*pi*integral(0..pi) (dsigma/dOmega) sin(theta) dtheta for azimuthal symmetry` |
| 2601 | `d079e9eb` | `Row` | `Two-body phase space` | `Phi_2 = integral d**3 p_1/((2*pi)**3*2*E_1) d**3 p_2/((2*pi)**3*2*E_2) (2*pi)**4*delta**4(P - p_1 - p_2) = \|p*\|/(4*pi*sqrt(s)) = (1/(8*pi))*sqrt(1 - 4*m**2/s) for equal masses m, \|p*\| the momentum in the CM frame` |
| 2602 | `d11b57c0` | `Row` | `Density of states` | `free particle in d dimensions: g(E) = (V*S_(d-1)/(2*(2*pi)**d))*(2*m/hbar**2)**(d/2)*E**(d/2 - 1); 3D: g(E) = (V/(4*pi**2))*(2*m/hbar**2)**(3/2)*sqrt(E); 2D constant m*A/(2*pi*hbar**2); photon g(omega) = V*omega**2/(pi**2*c**3)` |
| 2603 | `9e18dac5` | `Row` | `Poisson kernel and Green function in electrostatics` | `potential in the unit ball with boundary data f: u(x) = integral_(S**2) (1 - \|x\|**2)/(4*pi*\|x - w\|**3) f(w) dS(w) (n = 3); Dirichlet Green function by the method of images G = 1/(4*pi)(1/\|x - y\| - R/(\|y\|*\|x - R**2*y/\|y\|**2\|))` |
| 2604 | `47fe6889` | `Row` | `Quantum expectation integrals` | `hydrogen <r> = (3*n**2 - l*(l + 1))*a0/2 for state (n, l); <1/r> = 1/(n**2*a0); ground state <r> = 3*a0/2, <r**2> = 3*a0**2; integral(0..inf) r**n*e**(-2*r/a0) dr = n!*(a0/2)**(n+1)` |
| 2605 | `e2fd8f04` | `Row` | `Harmonic oscillator expectation values` | `<x**2> = (hbar/(2*m*omega))*(2*n + 1), <x**4> = (hbar/(2*m*omega))**2*(6*n**2 + 6*n + 3), <p**2> = (m*hbar*omega/2)*(2*n + 1); matrix element <n\|x\|n+1> = sqrt((n + 1)*hbar/(2*m*omega))` |
| 2606 | `18a6eb5d` | `Row` | `Particle in a box integrals` | `psi_n = sqrt(2/L)*sin(n*pi*x/L): <x> = L/2, <x**2> = L**2*(1/3 - 1/(2*n**2*pi**2)), integral(0..L) psi_m*psi_n dx = delta_mn` |
| 2607 | `d933e897` | `Row` | `Casimir effect (zeta regularization)` | `ideal parallel plates separation a: energy per area E/A = -pi**2*hbar*c/(720*a**3), force per area F/A = -pi**2*hbar*c/(240*a**4) (attractive); from (1/2) sum_n omega_n with the Riemann value zeta(-3) = 1/120` |


#### P07.C21 Integral Equations (extension)  (leaves 2608..2641, 34 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Volterra, Fredholm, Abel, Wiener-Hopf, singular and resolvent kernels** | |
| 2608 | `3394f7a4` | `Row` | `Volterra equation of the second kind` | `u(x) = f(x) + lambda*integral(a..x) K(x, t)*u(t) dt; unique continuous solution for continuous K, f for every lambda; Neumann series u = sum_(n>=0) lambda**n*K**n f, converging absolutely` |
| 2609 | `192954d6` | `Row` | `Volterra equation of the first kind` | `f(x) = integral(a..x) K(x, t)*u(t) dt, f(a) = 0; if K(x, x) != 0 differentiate: f'(x) = K(x, x)*u(x) + integral(a..x) K_x(x, t)*u(t) dt (second kind)` |
| 2610 | `02d60237` | `Row` | `Volterra with difference kernel (convolution)` | `u(x) = f(x) + lambda*integral(0..x) k(x - t)*u(t) dt: Laplace transform gives U(s) = F(s)/(1 - lambda*K(s)) (Laplace convolution theorem)` |
| 2611 | `a3ca0a6e` | `Row` | `Volterra example: exponential kernel` | `u(x) = 1 + integral(0..x) u(t) dt has solution u = e**x; u(x) = 1 + lambda*integral(0..x) e**(x - t)*u(t) dt has solution u = (1 + lambda*e**((1 + lambda)*x))/(1 + lambda) (lambda != -1), from u' = (1 + lambda)*u - 1, u(0) = 1` |
| 2612 | `a3e022a9` | `Row` | `Volterra to ODE` | `u(x) = f(x) + integral(0..x) (x - t)*u(t) dt is equivalent to u'' = f'' + u, u(0) = f(0), u'(0) = f'(0) with solution u = f + integral(0..x) sinh(x - t)*f(t) dt` |
| 2613 | `2f85baec` | `Row` | `Resolvent kernel (Volterra)` | `u = f + lambda*integral R(x, t; lambda)*f(t) dt with R = sum_(n>=1) lambda**(n-1)*K_n(x, t), K_1 = K, K_(n+1)(x, t) = integral(t..x) K(x, s)*K_n(s, t) ds (iterated kernels); K = 1: R = e**(lambda*(x - t))` |
| 2614 | `07611cd6` | `Row` | `Fredholm equation of the second kind` | `u(x) = f(x) + lambda*integral(a..b) K(x, t)*u(t) dt; Fredholm alternative: either unique solution for every f, or lambda is an eigenvalue and solvability requires f orthogonal to the null space of the adjoint kernel` |
| 2615 | `6f3e6a84` | `Row` | `Fredholm determinant and resolvent` | `D(lambda) = exp(-sum_(n>=1) lambda**n*tr(K**n)/n), R(x, t; lambda) = D(x, t; lambda)/D(lambda), u = f + lambda*integral R(x, t; lambda)*f(t) dt (zeros of D are the characteristic values)` |
| 2616 | `5f82cbac` | `Row` | `Neumann series` | `u = sum_(n>=0) lambda**n*K**n f converges in L2 for \|lambda\|*\|K\|_(HS) < 1, \|K\|_(HS)**2 = integral integral \|K\|**2; error after N terms <= (\|lambda\|*\|K\|)**N*\|f\|/(1 - \|lambda\|*\|K\|)` |
| 2617 | `4b8d789c` | `Row` | `Degenerate (separable) kernel` | `K(x, t) = sum_(i=1..n) a_i(x)*b_i(t): u(x) = f(x) + lambda*sum c_i*a_i(x) with the linear system (I - lambda*A)*c = F, A_ij = integral b_i*a_j, F_i = integral b_i*f` |
| 2618 | `15c14932` | `Row` | `Fredholm example (separable)` | `u(x) = x + lambda*integral(0..1) x*t*u(t) dt: u(x) = x/(1 - lambda/3) for lambda != 3 (characteristic value 3); homogeneous solution u = x at lambda = 3` |
| 2619 | `d6d2a6f0` | `Row` | `Hilbert-Schmidt theorem` | `for symmetric L2 kernel: K(x, t) = sum_n mu_n*phi_n(x)*phi_n(t) (Mercer for continuous positive kernels, uniform convergence), eigenfunctions phi_n orthonormal; u = sum <f, phi_n>/(1 - lambda*mu_n) phi_n` |
| 2620 | `f7a45185` | `Row` | `Mercer theorem` | `continuous symmetric positive semidefinite K on a compact set: K(x, t) = sum mu_n*phi_n(x)*phi_n(t) uniformly with mu_n >= 0, sum mu_n = integral K(x, x) dx (trace); basis of kernel methods and Karhunen-Loeve expansion` |
| 2621 | `945c0a04` | `Row` | `Karhunen-Loeve expansion` | `for a centered process with covariance K: X(t) = sum sqrt(mu_n)*xi_n*phi_n(t), xi_n uncorrelated unit variance; Brownian motion on [0, 1]: K = min(s, t), mu_n = 1/((n - 1/2)*pi)**2, phi_n = sqrt(2)*sin((n - 1/2)*pi*t)` |
| 2622 | `745b9e20` | `Row` | `Eigenvalues of the min kernel` | `integral(0..1) min(x, t)*phi(t) dt = mu*phi(x): phi'' = -phi/mu, phi(0) = 0, phi'(1) = 0 gives mu_n = 1/((n - 1/2)*pi)**2; sum mu_n = integral(0..1) x dx = 1/2` |
| 2623 | `6e6d45d8` | `Row` | `Fredholm equation of the first kind` | `f(x) = integral K(x, t)*u(t) dt is ill-posed (compact operator): solution exists iff the Picard condition sum \|<f, psi_n>\|**2/sigma_n**2 < inf; regularization (Tikhonov u_alpha = (K*K + alpha*I)**(-1)*K*f, truncated SVD)` |
| 2624 | `11de0f45` | `Row` | `Abel integral equation` | `f(x) = integral(0..x) u(t)/(x - t)**alpha dt (0 < alpha < 1) has the solution u(x) = (sin(pi*alpha)/pi)*d/dx integral(0..x) f(t)/(x - t)**(1 - alpha) dt (f(0) = 0)` |
| 2625 | `ccd462e1` | `Row` | `Abel equation (alpha = 1/2)` | `f(x) = integral(0..x) u(t)/sqrt(x - t) dt gives u(x) = (1/pi)*d/dx integral(0..x) f(t)/sqrt(x - t) dt (f(0) = 0)` |
| 2626 | `759c0dc5` | `Row` | `Abel equation example` | `integral(0..x) u(t)/sqrt(x - t) dt = x**m (m > 0) has solution u(x) = (Gamma(m + 1)/(sqrt(pi)*Gamma(m + 1/2)))*x**(m - 1/2); for m = 1: u = (2/pi)*sqrt(x)` |
| 2627 | `8620fe49` | `Row` | `Abel inversion (tomography)` | `for radially symmetric f(r): projection F(y) = 2*integral(y..inf) f(r)*r/sqrt(r**2 - y**2) dr has inverse f(r) = -(1/pi)*integral(r..inf) F'(y)/sqrt(y**2 - r**2) dy` |
| 2628 | `ffa65acb` | `Row` | `Generalized Abel / Riemann-Liouville inversion` | `I**a u = f with I**a u(x) = (1/Gamma(a))*integral(0..x) (x - t)**(a-1)*u(t) dt has the solution u = D**a f = d/dx I**(1-a) f` |
| 2629 | `8e0ed431` | `Row` | `Wiener-Hopf equation` | `u(x) = f(x) + integral(0..inf) k(x - t)*u(t) dt (x > 0): factorize 1 - K^(xi) = Phi_+(xi)*Phi_-(xi) with Phi_pm analytic in the upper/lower half-plane; u^ = Phi_+**(-1)*[Phi_-**(-1) f^]_+ (Wiener-Hopf factorization via Cauchy integrals)` |
| 2630 | `e87caaae` | `Row` | `Wiener-Hopf factor by Cauchy integral` | `ln Phi_+(xi) = (1/(2*pi*i)) integral ln(1 - K^(s))/(s - xi) ds over a contour in Im s = 0+ (Phi_+ analytic and nonzero in Im xi > 0); index (winding number) must vanish for solvability` |
| 2631 | `02e07348` | `Row` | `Singular integral equation of Cauchy type` | `a*u(x) + (b/(pi*i))*PV integral(Gamma) u(t)/(t - x) dt = f(x): with a**2 - b**2 != 0 a regularizing operator reduces it to a Fredholm equation of the second kind (Noether theory, index kappa)` |
| 2632 | `b9fec3e7` | `Row` | `Airfoil equation` | `(1/pi) PV integral(-1..1) u(t)/(t - x) dt = f(x), -1 < x < 1: general solution u(x) = -(1/(pi*sqrt(1 - x**2))) PV integral(-1..1) sqrt(1 - t**2) f(t)/(t - x) dt + C/sqrt(1 - x**2) (Tricomi); bounded solution requires integral f(t)/sqrt(1 - t**2) dt = 0` |
| 2633 | `c70fa1b8` | `Row` | `Carleman equation` | `a*u(x) + (b/pi) PV integral(-inf..inf) u(t)/(t - x) dt = f(x) solved by the Hilbert transform: Fourier multiplier a + i*b*sign(xi)` |
| 2634 | `df601eaa` | `Row` | `Hammerstein equation` | `u(x) = f(x) + integral(a..b) K(x, t)*g(t, u(t)) dt; existence by Schauder/Banach fixed point when g is Lipschitz in u with small constant relative to \|K\|` |
| 2635 | `d1825f79` | `Row` | `Urysohn and nonlinear Volterra` | `u(x) = f(x) + integral(a..x) F(x, t, u(t)) dt: unique local solution if F Lipschitz in u (Picard iteration), global if linear growth; example u(x) = 1 + integral(0..x) u(t)**2 dt has solution u = 1/(1 - x) on x < 1` |
| 2636 | `e3385993` | `Row` | `Integro-differential equation example` | `u'(x) = f(x) + integral(0..x) K(x - t)*u(t) dt (Volterra type): Laplace transform s*U - u(0) = F + K^*U gives U = (F + u(0))/(s - K^(s))` |
| 2637 | `68aab971` | `Row` | `Renewal equation` | `m(t) = F(t) + integral(0..t) m(t - s) dF(s) (renewal function of a renewal process): Laplace-Stieltjes m^(s) = F^(s)/(1 - F^(s)); for exponential F: m(t) = lambda*t` |
| 2638 | `350dffe9` | `Row` | `Lippmann-Schwinger equation` | `psi(x) = phi(x) + integral G_0(x, x')*V(x')*psi(x') dx' (Fredholm of the second kind); Born series psi = sum (G_0 V)**n phi; G_0 = e**(i*k*r)/(4*pi*r) up to constants in 3D` |
| 2639 | `388e552b` | `Row` | `Love equation (circular plate capacitor)` | `u(x) - (1/pi)*integral(-1..1) (d/(d**2 + (x - t)**2))*u(t) dt = 1 for -1 <= x <= 1 (d = plate separation / radius), solved by a convergent Neumann series since the kernel norm is below 1` |
| 2640 | `f73d274b` | `Row` | `Green function solution of BVPs` | `boundary value problem -u'' = f, u(0) = u(1) = 0 is equivalent to u(x) = integral(0..1) G(x, t)*f(t) dt with G(x, t) = x*(1 - t) for x <= t, t*(1 - x) for x >= t (compact symmetric positive kernel, eigenvalues 1/(n*pi)**2)` |
| 2641 | `ae70622b` | `Row` | `Integral equation for eigenvalue problems` | `Sturm-Liouville problem L y = lambda*w*y with Green function G of L: y(x) = lambda*integral G(x, t)*w(t)*y(t) dt (Fredholm homogeneous equation); eigenvalues 1/mu_n of the compact integral operator` |


#### P07.C22 Fractional Integrals, q-Integrals and Lattice Sums (extension)  (leaves 2642..2689, 48 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Fractional integrals and derivatives (a > 0, Re alpha > 0)** | |
| 2642 | `b23c036e` | `Row` | `Riemann-Liouville fractional integral` | `(I_a+**alpha f)(x) = (1/Gamma(alpha)) integral(a..x) (x - t)**(alpha - 1) f(t) dt; semigroup I**alpha I**beta = I**(alpha + beta); I**1 = ordinary integral` |
| 2643 | `131acc9c` | `Row` | `Riemann-Liouville integral of a power` | `I_0+**alpha x**beta = (Gamma(beta + 1)/Gamma(beta + alpha + 1)) x**(beta + alpha) (beta > -1); I**alpha 1 = x**alpha/Gamma(alpha + 1)` |
| 2644 | `b7a92d7f` | `Row` | `Riemann-Liouville integral of exponential` | `I_(-inf)+**alpha e**(lambda*x) = lambda**(-alpha)*e**(lambda*x) (Re lambda > 0): the Weyl-type fractional integral of e**(lambda*x)` |
| 2645 | `79c8c98b` | `Row` | `Riemann-Liouville fractional derivative` | `D_a+**alpha f = (d/dx)**n I_a+**(n - alpha) f, n = ceil(alpha); D**alpha x**beta = (Gamma(beta + 1)/Gamma(beta - alpha + 1)) x**(beta - alpha); D**alpha 1 = x**(-alpha)/Gamma(1 - alpha) != 0` |
| 2646 | `3d0b3bf5` | `Row` | `Caputo fractional derivative` | `(C D_a+**alpha f)(x) = I_a+**(n - alpha) f**(n) = (1/Gamma(n - alpha)) integral(a..x) (x - t)**(n - alpha - 1) f**(n)(t) dt, n = ceil(alpha); C D**alpha 1 = 0; C D**alpha x**beta = (Gamma(beta + 1)/Gamma(beta - alpha + 1)) x**(beta - alpha) for beta > n - 1` |
| 2647 | `ef532dc0` | `Row` | `Riemann-Liouville vs Caputo` | `C D**alpha f = D**alpha (f - sum_(k<n) f**(k)(a)*(x - a)**k/k!); they agree when f**(k)(a) = 0 for k < n` |
| 2648 | `55801983` | `Row` | `Caputo derivative of the exponential and Mittag-Leffler` | `C D_0+**alpha E_alpha(lambda*x**alpha) = lambda*E_alpha(lambda*x**alpha) with E_alpha(z) = sum_(k>=0) z**k/Gamma(alpha*k + 1); E_1 = e**z, E_2(z) = cosh(sqrt(z)); solution of C D**alpha y = lambda*y, y(0) = 1` |
| 2649 | `c66a0f25` | `Row` | `Mittag-Leffler function integrals` | `E_(alpha, beta)(z) = sum_(k>=0) z**k/Gamma(alpha*k + beta); integral(0..inf) e**(-s*t)*t**(beta - 1)*E_(alpha, beta)(lambda*t**alpha) dt = s**(alpha - beta)/(s**alpha - lambda) (Re s > \|lambda\|**(1/alpha))` |
| 2650 | `5ec2533f` | `Row` | `Weyl fractional integral` | `(W**(-alpha) f)(x) = (1/Gamma(alpha)) integral(x..inf) (t - x)**(alpha - 1) f(t) dt (right-sided); for periodic f with zero mean the Weyl integral acts on Fourier modes as (i*k)**(-alpha)` |
| 2651 | `60c495f9` | `Row` | `Liouville left-sided fractional integral on R` | `I_+**alpha f(x) = (1/Gamma(alpha)) integral(-inf..x) (x - t)**(alpha - 1) f(t) dt; Fourier symbol (i*xi)**(-alpha)` |
| 2652 | `e6f176c8` | `Row` | `Riesz potential` | `(I_alpha f)(x) = (1/gamma_(n, alpha)) integral_(R**n) f(y)/\|x - y\|**(n - alpha) dy with gamma_(n, alpha) = pi**(n/2)*2**alpha*Gamma(alpha/2)/Gamma((n - alpha)/2) (0 < alpha < n); Fourier symbol \|xi\|**(-alpha); I_2 = (-Laplacian)**(-1) (Newtonian potential)` |
| 2653 | `91a602ff` | `Row` | `Riesz fractional derivative and fractional Laplacian` | `(-Delta)**(s) f = F**(-1)[\|xi\|**(2s) f^]; singular integral form (-Delta)**s f(x) = c_(n, s) PV integral (f(x) - f(y))/\|x - y\|**(n + 2*s) dy with c_(n, s) = 4**s*Gamma(n/2 + s)/(pi**(n/2)*\|Gamma(-s)\|)` |
| 2654 | `8e681e22` | `Row` | `Hadamard fractional integral` | `(J_0+**alpha f)(x) = (1/Gamma(alpha)) integral(0..x) (ln(x/t))**(alpha - 1) f(t) dt/t (alpha > 0); J_0+**alpha x**beta = beta**(-alpha)*x**beta (beta > 0); generates fractional powers of the dilation operator x*d/dx` |
| 2655 | `124c8b07` | `Row` | `Erdelyi-Kober integral` | `(I_(eta, alpha) f)(x) = (x**(-alpha - eta)/Gamma(alpha)) integral(0..x) (x - t)**(alpha - 1)*t**eta*f(t) dt (alpha > 0, eta real); I_(eta, alpha) x**beta = (Gamma(eta + beta + 1)/Gamma(eta + beta + alpha + 1)) x**beta` |
| 2656 | `c91face4` | `Row` | `Erdelyi-Kober operator (power-scaled form)` | `(I**(eta, alpha)_(sigma) f)(x) = (sigma/Gamma(alpha)) x**(-sigma*(eta + alpha)) integral(0..x) (x**sigma - t**sigma)**(alpha - 1)*t**(sigma*eta + sigma - 1)*f(t) dt; composition law I**(eta, alpha) I**(eta + alpha, beta) = I**(eta, alpha + beta)` |
| 2657 | `98105672` | `Row` | `Fractional integral by Mellin transform` | `Mellin transform M[I_0+**alpha f](s) = (Gamma(1 - alpha - s)/Gamma(1 - s)) M[f](s + alpha) (Re(s + alpha) < 1); Riemann-Liouville integral is a Mellin multiplier` |
| 2658 | `7b6e3211` | `Row` | `Fractional integral of a Gaussian` | `(1/Gamma(alpha)) integral(0..inf) u**(alpha - 1)*e**(-(x - u)**2) du is a parabolic-cylinder (Hermite/Weber) function of order -alpha (non-elementary for general alpha); alpha = 1: (sqrt(pi)/2)*(1 + erf(x))` |
| 2659 | `c4c63ee3` | `Row` | `Fractional calculus of the Gamma function / beta integrals` | `integral(0..x) (x - t)**(a - 1)*t**(b - 1) dt = B(a, b)*x**(a + b - 1) (Re a, Re b > 0): the Beta integral underlies the RL power rule` |
| 2660 | `3a36f263` | `Row` | `Fractional Fundamental theorem` | `D_a+**alpha I_a+**alpha f = f; I_a+**alpha D_a+**alpha f = f - sum_(k=1..n) ((x - a)**(alpha - k)/Gamma(alpha - k + 1)) * (D**(alpha - k) f)(a+) (n = ceil(alpha))` |
| 2661 | `ed3fbdf3` | `Row` | `Fractional Taylor/Leibniz formula` | `D**alpha (f*g) = sum_(k>=0) binom(alpha, k) D**(alpha - k) f * g**(k) (Leibniz for fractional order); generalized Taylor series f(x) = sum_k c_k (x - a)**(k*alpha) (Caputo / Mittag-Leffler type)` |
| 2662 | `3cb6b68b` | `Row` | `Grunwald-Letnikov derivative` | `D**alpha f(x) = lim_(h->0) h**(-alpha) sum_(k=0..floor((x - a)/h)) (-1)**k*binom(alpha, k)*f(x - k*h); coincides with Riemann-Liouville for f in C**n (weights binom(alpha, k) via Gamma(k - alpha)/(Gamma(-alpha)*k!))` |
| 2663 | `625cff44` | `Row` | `Fractional diffusion kernel` | `u_t = D_alpha (-Laplacian)**(alpha/2) u has the Fourier solution u^(xi, t) = e**(-D*\|xi\|**alpha*t) (symmetric alpha-stable Levy kernel, 0 < alpha <= 2, alpha = 2: Gaussian, alpha = 1: Cauchy)` |
| 2664 | `77a32474` | `Row` | `Fractional integral and Hardy-Littlewood-Sobolev` | `I_alpha: L**p(R**n) -> L**q(R**n) bounded for 1/q = 1/p - alpha/n, 1 < p < n/alpha (Hardy-Littlewood-Sobolev, fractional integration theorem)` |
| 2665 | `5510de6e` | `Row` | `Abel integral equation as fractional integral` | `the Abel equation integral(0..x) u(t)/(x - t)**(1 - alpha) dt = f(x) is I**alpha u = f/Gamma(alpha); solution u = Gamma(alpha)*D**alpha f` |
| | | | **Jackson q-integral and q-calculus** | |
| 2666 | `36399ecf` | `Row` | `Jackson q-integral (0, x]` | `integral(0..x) f(t) d_q t = (1 - q)*x*sum_(k=0..inf) q**k*f(q**k*x) (0 < q < 1); integral(0..1) f d_q t -> integral(0..1) f dt as q -> 1` |
| 2667 | `5d63c074` | `Row` | `Jackson q-integral (a, b]` | `integral(a..b) f(t) d_q t = integral(0..b) f d_q t - integral(0..a) f d_q t; infinite range integral(0..inf) f(t) d_q t = (1 - q)*sum_(k=-inf..inf) q**k*f(q**k)` |
| 2668 | `2b60ce7a` | `Row` | `q-derivative` | `D_q f(x) = (f(x) - f(q*x))/((1 - q)*x) (x != 0); D_q x**n = [n]_q*x**(n - 1) with [n]_q = (1 - q**n)/(1 - q); q -> 1 recovers d/dx` |
| 2669 | `42f194c7` | `Row` | `Fundamental theorem of q-calculus` | `integral(0..x) D_q f(t) d_q t = f(x) - f(0+) (f continuous at 0); D_q integral(0..x) f d_q t = f(x)` |
| 2670 | `3e1de270` | `Row` | `q-integral of powers` | `integral(0..x) t**n d_q t = x**(n + 1)/[n + 1]_q, [n + 1]_q = (1 - q**(n + 1))/(1 - q) (n != -1)` |
| 2671 | `8b7ab6aa` | `Row` | `q-integral of the q-exponential` | `e_q(x) = sum x**n/[n]_q! = prod_(k>=0) 1/(1 - (1 - q)*q**k*x) (\|x\| < 1/(1 - q)); D_q e_q(a*x) = a*e_q(a*x); integral(0..x) e_q(t) d_q t = e_q(x) - 1 (with a = 1)` |
| 2672 | `c535e11c` | `Row` | `q-integration by parts` | `integral(a..b) f(t)*D_q g(t) d_q t = [f*g]_a^b - integral(a..b) D_q f(t)*g(q*t) d_q t` |
| 2673 | `dac00579` | `Row` | `q-Beta integral` | `B_q(a, b) = integral(0..1) t**(a - 1)*(q*t; q)_inf/(q**b*t; q)_inf d_q t = Gamma_q(a)*Gamma_q(b)/Gamma_q(a + b) with Gamma_q(z) = (q; q)_inf*(1 - q)**(1 - z)/(q**z; q)_inf` |
| 2674 | `bdc0e4b0` | `Row` | `q-Gamma function` | `Gamma_q(z + 1) = [z]_q*Gamma_q(z); Gamma_q(n + 1) = [n]_q!; Gamma_q(z) -> Gamma(z) as q -> 1^-; q-Gamma integral Gamma_q(z) = integral(0..1/(1 - q)) t**(z - 1)*E_q(-q*t) d_q t` |
| 2675 | `971825e2` | `Row` | `q-Binomial theorem` | `sum_(n>=0) ((a; q)_n/(q; q)_n) x**n = (a*x; q)_inf/(x; q)_inf (\|x\| < 1, \|q\| < 1); Euler: e_q(x) = 1/(((1 - q)*x; q)_inf), E_q(x) = ((-(1 - q)*x; q)_inf)` |
| 2676 | `7333daf3` | `Row` | `Askey-Wilson integral` | `(1/(2*pi)) integral(0..pi) (e**(2*i*t), e**(-2*i*t); q)_inf/prod_(j=1..4) (a_j*e**(i*t), a_j*e**(-i*t); q)_inf dt = (a_1*a_2*a_3*a_4; q)_inf/((q; q)_inf*prod_(j<k) (a_j*a_k; q)_inf) (\|a_j\| < 1, \|q\| < 1)` |
| 2677 | `4d612568` | `Row` | `Discrete (sum) calculus` | `Delta f(x) = f(x + 1) - f(x), sum_(k=a..b-1) Delta f(k) = f(b) - f(a); Delta x**(n falling) = n*x**((n - 1) falling); summation by parts sum f*Delta g = [f*g] - sum Delta f(k)*g(k + 1)` |
| | | | **Lattice and Madelung sums as integrals (sums over Z**n excluding the origin)** | |
| 2678 | `e018742d` | `Row` | `Epstein zeta and theta representation` | `Z(s) = sum'_(n in Z**d) \|n\|**(-2*s) = (pi**s/Gamma(s)) integral(0..inf) t**(s - 1)*(theta(t)**d - 1) dt with theta(t) = sum_(n in Z) e**(-pi*n**2*t); theta(1/t) = sqrt(t)*theta(t)` |
| 2679 | `1e7663f0` | `Row` | `Two-dimensional lattice sum` | `sum'_((m, n) in Z**2) 1/(m**2 + n**2)**s = 4*zeta(s)*beta(s) (Re s > 1); s = 2: 4*zeta(2)*G = 6.0268120396 (G = Catalan)` |
| 2680 | `d12de50f` | `Row` | `Alternating 2D lattice sum (2D Madelung)` | `sum'_((m, n)) (-1)**(m + n)/(m**2 + n**2)**s = -4*eta(s)*beta(s) (s > 1/2); s = 1/2: -1.6155426267 (2D square-lattice Madelung constant)` |
| 2681 | `fd00ac3b` | `Row` | `Three-dimensional Madelung constants` | `sum'_((i, j, k) in Z**3) (-1)**(i + j + k)/sqrt(i**2 + j**2 + k**2) = -1.7475645946 (NaCl); CsCl lattice 1.7626747731 (nearest-neighbour units); zincblende 1.6380550533; wurtzite 1.6413` |
| 2682 | `4f620941` | `Row` | `One-dimensional Madelung sum` | `sum'_(n in Z) (-1)**n/\|n\| = -2*ln(2) (alternating chain; conditionally convergent: Evjen grouping)` |
| 2683 | `c881ac26` | `Row` | `Sum over the integers` | `sum_(n in Z) 1/(n**2 + a**2) = (pi/a)*coth(pi*a) (a > 0); sum_(n in Z) 1/(n + a)**2 = pi**2/sin(pi*a)**2; sum_(n in Z) (-1)**n/(n**2 + a**2) = pi/(a*sinh(pi*a))` |
| 2684 | `89709517` | `Row` | `Poisson summation formula` | `sum_(n in Z) f(n) = sum_(k in Z) f^(k) with f^(k) = integral f(x)*e**(-2*pi*i*k*x) dx; sum_(n in Z) e**(-pi*t*n**2) = t**(-1/2)*sum_(k in Z) e**(-pi*k**2/t)` |
| 2685 | `dd4ba0ba` | `Row` | `Poisson summation applied to a Gaussian lattice sum` | `sum_(n in Z) e**(-(n + x)**2/(2*s**2)) = sqrt(2*pi)*s*sum_(k in Z) e**(-2*pi**2*s**2*k**2)*e**(2*pi*i*k*x)` |
| 2686 | `7fe99657` | `Row` | `Ewald summation` | `sum_R 1/\|r + R\| = sum_R erfc(sqrt(alpha)*\|r + R\|)/\|r + R\| + (4*pi/V) sum_(G != 0) e**(-G**2/(4*alpha) + i*G.r)/G**2 - pi/(V*alpha) (real-space plus reciprocal-space sums with a neutralizing background; uses 1/r = erfc(sqrt(alpha)*r)/r + erf(sqrt(alpha)*r)/r and Poisson summation; V the cell volume, R direct lattice, G reciprocal lattice)` |
| 2687 | `2a2fb41f` | `Row` | `Lattice Green function (simple cubic)` | `G(0) = (1/(2*pi)**3) integral over [-pi, pi]**3 d**3 k/(3 - cos(kx) - cos(ky) - cos(kz)) = W/3 = 0.5054620197 with W the Watson integral below; Polya return probability of the 3D simple random walk p = 1 - 1/W = 0.3405373296; the 2D square-lattice analogue diverges logarithmically (recurrent walk)` |
| 2688 | `d61a87ee` | `Row` | `Watson integrals` | `(1/pi**3) integral(0..pi)**3 d**3 k/(1 - (cos kx + cos ky + cos kz)/3) = 1.516386059 (simple cubic); Polya random walk return probability p = 1 - 1/1.516386 = 0.3405373296 in 3D; closed form (sqrt(6)/(32*pi**3))*Gamma(1/24)*Gamma(5/24)*Gamma(7/24)*Gamma(11/24)` |
| 2689 | `a1561e61` | `Row` | `Bloch/Brillouin zone average` | `(1/V_BZ) integral_BZ f(k) d**d k over the first Brillouin zone; density of states g(E) = (1/V_BZ) integral delta(E - E(k)) d**d k; tight-binding chain E = -2*t*cos(k): g(E) = 1/(pi*sqrt(4*t**2 - E**2))` |


### Part P08 — FALLBACK AND APPROXIMATION METHODS: INTEGRALS  (leaves 2690..3033)


#### P08.C01 Fallback Diagnosis - Which Method Fills Which Rung When No Closed Form Matches (checked in pure Python)  (leaves 2690..2714, 25 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Feature probes (one pass, shared samples)** | |
| 2690 | `791f8d16` | `Row` | `Chebyshev-coefficient degree probe` | `sample f at the 2**k+1 Chebyshev-Lobatto points (k = 3..9), DCT to coefficients a_j, accept when the last three coefficients are below tol*max\|a\|; measured degree needed for 1e-14: e**x 13 (n=16), 1/(1+x**2) 36 (n=64), sin(20x) 47 (n=64), 1/(1+25x**2) 164 (n=256); \|x\| and sqrt(1.0001+x) never converge by n=512 (cost 2n+1 evaluations per level, nested, O(n log n) with an FFT)` |
| 2691 | `34bb73e7` | `Row` | `Coefficient decay law reads the singularity` | `a_j ~ C*rho**(-j) geometric: analytic, rho = nearest-singularity Bernstein-ellipse parameter (Runge 1/(1+25x**2): poles at +-i/5, rho = 0.2 + sqrt(1.04) = 1.2198); a_j ~ j**(-k-1) algebraic: derivative of order k has a jump or cusp (\|x\|: a_j ~ j**(-2), even j only); no decay below 1e-3: oscillatory or discontinuous, use the oscillation/discontinuity probes` |
| 2692 | `653ac987` | `Row` | `Gauss-Legendre error rate from the same rho` | `error ~ rho**(-2n) (Runge: 8 -> 16 points error 4.1e-2 -> 1.8e-3, ratio per 8 points 23 against rho**(-16) = 0.042 predicted); so the points needed are n = ln(1/tol)/(2 ln rho)` |
| 2693 | `2b59ac2a` | `Row` | `Endpoint-exponent probe` | `on the dyadic ladder of panels [2**-k, 2**-(k-1)] the panel integrals of f = x**a satisfy I_(k+1)/I_k = 2**-(a+1) exactly; for f = x**a*g(x) the ratio tends to it, so a = -1 - log2(I_(k+1)/I_k) selects Gauss-Jacobi, a power substitution or a double-exponential rule` |
| 2694 | `f6a24817` | `Row` | `Interior-singularity probe` | `the panel of the adaptive tree whose local error estimate stays largest under bisection locates the point c; split there and treat c as an endpoint. Tanh-sinh through an interior singularity fails (abs(x-1/3)**(-1/2) on [0,1]: errors 2.6e-1, 1.8, 3.5e-1 at levels 3, 5, 7) while the split at 1/3 gives 2.7e-15` |
| 2695 | `c3c5f7ef` | `Row` | `Oscillation count probe` | `count sign changes of f (or of omega*g') on a fine grid; N_osc = omega*(b - a)/(2*pi) cycles for e**(i*omega*g) with g = x; measured for cos(w*x) on [0,1] with Gauss-Legendre: error below 1e-10 needs n = 25 for w = 50 and n = 41 for w = 100 (n about w/2 for 1e-16), while n = w/pi + 4 (about 2 points per cycle) gives only 2.3e-5 and 8.2e-7; rule of thumb n >= w/2 + 10 per unit length` |
| 2696 | `ddbe1bc4` | `Row` | `Tail-decay probe on infinite range` | `fit log\|f\| against x, log x: linear (exponential, rate c) selects exp-sinh or Gauss-Laguerre (scale x/c); against log x with slope -p selects algebraic transform x = tan t or x = (1+t)/(1-t); Gauss-Laguerre on 1/(1+x**2) has error 6.1e-2, 2.8e-2, 1.4e-2, 6.6e-3, 3.2e-3 for n = 5..80 (half per doubling: algebraic tail defeats it)` |
| 2697 | `82ec8680` | `Row` | `Cancellation probe` | `compute I+ = integral(max(f, 0)) and I- = integral(max(-f, 0)) with the same rule; condition kappa = (I+ + I-)/abs(I+ - I-); expected loss log10(kappa) digits: switch to a positive-weight rule (Gauss, tanh-sinh) or to the analytic rewriting (Filon/Levin) when kappa > 1e6` |
| 2698 | `4cd2615f` | `Row` | `Conditioning of the rule itself` | `condition number = sum of absolute weights / (b - a): Gauss and Clenshaw-Curtis 1.0 (all weights positive), closed Newton-Cotes n = 8: 2.90, n = 14: 40.7, n = 20: 1088, n = 30: 4.2e5, n = 40: 2.2e8; any rule with condition above 1e4 is excluded from the ladder` |
| | | | **Selection table: feature -> method (fills the rung)** | |
| 2699 | `1f145736` | `Row` | `Smooth analytic, finite interval` | `N2 Gauss-Legendre or Clenshaw-Curtis with the degree from the Chebyshev probe; cost n evaluations, error rho**(-2n)` |
| 2700 | `2f3bdb0b` | `Row` | `Analytic periodic or on the whole line` | `trapezoid rule (not a Gauss rule): error exp(-2*pi*d/h) for strip half-width d; nothing beats it per node` |
| 2701 | `be8a12eb` | `Row` | `Endpoint algebraic or logarithmic singularity` | `tanh-sinh (N4) or Gauss-Jacobi/Gauss-log product rule with exact singular weight; measured 49 nodes give 1e-13 for ln x, x**-0.9` |
| 2702 | `0fed6e78` | `Row` | `Singularity exponent below -0.98` | `double-exponential truncation fails (see the truncation entry); substitute x = t**m with m = 1/(a+1) first, or integrate the singular part analytically (Frobenius expansion)` |
| 2703 | `a21ce389` | `Row` | `Many mild singularities or unknown structure` | `N3 global adaptive Gauss-Kronrod 7-15 with epsilon-algorithm (QAGS) and a priority queue on the local error estimate` |
| 2704 | `ee4b0fe4` | `Row` | `Oscillatory finite interval` | `Levin collocation or Filon-type with endpoint-derivative moments; cost independent of omega` |
| 2705 | `ec33c5cf` | `Row` | `Oscillatory semi-infinite` | `integrate between zeros and extrapolate (Wynn epsilon or Levin u), or rotate the contour (numerical steepest descent)` |
| 2706 | `a7cf2a36` | `Row` | `Principal value` | `Hunter Gauss rule (exact to degree 2n) or singularity subtraction; Hadamard finite part by differentiating the PV rule or subtracting two Taylor terms` |
| 2707 | `bbee1b3f` | `Row` | `Dimension 2 to 7, smooth` | `Genz-Malik degree-7 embedded rule with fourth-difference axis selection; simplex: Grundmann-Moller` |
| 2708 | `eb9c7e3b` | `Row` | `Dimension above 7, smooth and low effective dimension` | `rank-1 lattice (CBC) or Sobol with Brownian-bridge/PCA ordering; anisotropic Smolyak up to about d = 10` |
| 2709 | `283eab28` | `Row` | `Dimension above 7, rough or probabilistic` | `MC with importance sampling or MLMC; seed stated and standard error reported` |
| 2710 | `a9634071` | `Row` | `Only samples available` | `spline/Gregory corrected trapezoid (known grid) or Bayesian quadrature (expensive evaluations, noise)` |
| 2711 | `cc57e1b1` | `Row` | `Rigorous bound requested` | `Taylor-model or derivative-enclosure Gauss error bound; floating-point answers are stamped Quadrature with err_is_rigorous = 0` |
| | | | **Stopping and stamp rules** | |
| 2712 | `c2746c2c` | `Row` | `Two-method comparison stop` | `accept only when two independent rules (different node sets) agree within tol: e.g. G7 against K15 on the same panel, or tanh-sinh level L against L-1; the second-difference estimate is honest only after convergence is observed (digits roughly double per DE level)` |
| 2713 | `6023bae1` | `Row` | `Digit-doubling check` | `DE level difference e_L = abs(T_L - T_(L-1)) must satisfy e_L ~ e_(L-1)**2 in the converged regime; if the ratio of log e stalls (~1) the rule is not in its asymptotic regime: refine or change rule` |
| 2714 | `73773321` | `Row` | `False-convergence guard` | `a rule that samples a function only at points where it is almost zero reports success with a wrong value (adaptive Simpson on exp(-1e4*(x-0.3)**2) over [0,1]: returns 4.9e-12, true 1.772e-2); require a minimum of 2 levels beyond the first agreement and a random-offset check point (two shifted copies of the rule must agree)` |


#### P08.C02 Fallback Double-Exponential and Sinc Quadrature - Implementation Details and Failure Modes (checked in pure Python)  (leaves 2715..2736, 22 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Tanh-sinh implementation** | |
| 2715 | `27149c95` | `Row` | `Tanh-sinh nodes and weights in complementary form` | `x(t) = 1/(1 + exp(-pi*sinh t)), 1 - x(t) = 1/(1 + exp(pi*sinh t)) computed separately, weight w(t) = pi*cosh(t)*x*(1 - x); I = h*sum_k w(k*h)*f(x_k, 1 - x_k) on [0, 1]; the integrand receives both x and 1 - x` |
| 2716 | `b8b734f7` | `Row` | `Why the complement is mandatory` | `forming 1 - x in floating point returns exactly 0 for t above about 3.2 and gives a division by zero or nan for f = 1/sqrt(x*(1 - x)); with the complement the same rule returns pi to 1e-15 from level 2 (49 nodes)` |
| 2717 | `375462c9` | `Row` | `Measured digits per level (h = 2**-L, 13 -> 781 nodes)` | `ln x: errors 2.4e-2, 1.0e-5, 1.5e-13, 0 for L = 0..3; x**-0.9: 2.5e-3, 3.2e-7, 3.6e-15 (L = 2, 49 nodes); sqrt(x): 2.0e-2, 8.1e-6, 1.7e-13, 2e-16; ln x/sqrt(1 - x): 5.1e-3, 1.8e-6, 1.2e-14; the digit count roughly doubles per level (e_L ~ e_(L-1)**2)` |
| 2718 | `7b24002c` | `Row` | `Node count law` | `nodes = 2*t_max/h + 1 with t_max about 6.5 for double precision (x reaches 1e-300); h halving doubles the nodes and doubles the correct digits: error O(exp(-c*N/ln N)) for f analytic on the open interval` |
| 2719 | `dbb1aecf` | `Row` | `Truncation range and the exponent limit` | `the sum is cut when exp(-pi*sinh t) underflows (u = pi*sinh t above 700); the omitted mass for f = x**a is about (e**-700)**(a+1)/(a+1): for a = -0.99 it is 100*e**-7 = 9.1e-2 (measured error 9.0e-2 at every level); for a = -0.9 it is 1e-30 (invisible)` |
| 2720 | `7de05515` | `Row` | `Fix for exponents near -1` | `integrate in the variable s = x**(a+1) (the substitution maps x**a dx to ds/(a+1)), or add the analytic tail 100*x_min**0.01 for the cut part` |
| 2721 | `a52557e6` | `Row` | `Interior singularity or kink` | `the double-exponential decay is at the endpoints only; a singularity inside the interval is a failure (errors up to 1.8 above): split at it so it becomes an endpoint` |
| 2722 | `a3cec470` | `Row` | `Oscillatory integrand` | `tanh-sinh sums 2**L*13 values of a function with many sign changes: error stays at the cancellation level; use Filon/Levin or Ooura-Mori` |
| 2723 | `56355f4f` | `Row` | `Nested levels reuse` | `level L+1 adds only the odd nodes: total cost of a level sequence equals the cost of the finest level plus 0 recomputation; the level-to-level difference is the error estimate (conservative by one level)` |
| 2724 | `5523ae73` | `Row` | `Weights positive, no cancellation` | `all weights are positive so the rule has condition number 1 and loses no digits to the weights` |
| | | | **Exp-sinh and sinh-sinh implementation** | |
| 2725 | `2e8ac37f` | `Row` | `Exp-sinh on [0, inf)` | `x = exp((pi/2)*sinh t), dx = (pi/2)*cosh(t)*x dt; for integrands decaying like exp(-x): int e**-x/sqrt(x) = sqrt(pi) with errors 1.3e-4, 3.4e-6, 2.5e-11, 9e-16 at levels 1..4; 1/(1+x**2): 1e-8 at level 1, 4e-16 at level 2` |
| 2726 | `7ab20a1e` | `Row` | `Exp-sinh with slow algebraic decay` | `(1+x)**-1.1 on [0, inf) (exact value 10): error 5e-8 at level 1 then 1e-14, 2e-14, 6e-14, 1e-13 at levels 2..5: slow decay needs x up to e**(pi/2*sinh 6) so weights times values reach the cancellation floor of 1e-13; rescale x = s*u with s the decay scale` |
| 2727 | `480c2cb5` | `Row` | `Exp-sinh with exponential decay rate c` | `for f ~ e**(-c*x) the scale x = (1/c)*exp(...) should be used; otherwise the nodes sit at the wrong magnitude and levels are wasted` |
| 2728 | `765c5561` | `Row` | `Sinh-sinh on (-inf, inf)` | `x = sinh((pi/2)*sinh t), weight (pi/2)*cosh(t)*cosh((pi/2)*sinh t); e**(-x**2) -> sqrt(pi) with errors 5.6e-2, 3.8e-5, 3.6e-7, 1.5e-12, 2e-16 at levels 1..5; 1/(1+x**2) -> pi: 2e-8 at level 1, 4e-16 at level 2` |
| 2729 | `a0659cd6` | `Row` | `Cost versus Gauss-Hermite on the line` | `for e**(-x**2) Gauss-Hermite with 20 points is exact to 1e-14 (degree 39), sinh-sinh needs 2*4/2**-5 = 257 nodes for 1e-16: DE is the safe default for unknown decay, Gauss-Hermite the cheap rule for a known Gaussian weight` |
| | | | **Trapezoid on the real line and Sinc** | |
| 2730 | `dcad2fea` | `Row` | `Trapezoid on R error law` | `integral over R minus h*sum f(k*h) = O(exp(-2*pi*d/h)) for f analytic in the strip abs(Im z) < d with integrable boundary values; for the Gaussian the leading error is 2*sqrt(pi)*exp(-pi**2/h**2): measured 1.834e-4 (h = 1), 6.34e-9 (h = 0.7), predicted equal to 4 digits` |
| 2731 | `79c9e3af` | `Row` | `Step choice from the strip` | `h = 2*pi*d/ln(1/tol) gives the error tol; for the Gaussian the formula is replaced by exp(-pi**2/h**2) and h = 0.5 already reaches 1e-16 (2 nodes per unit length; measured 2.2e-16)` |
| 2732 | `98521f75` | `Row` | `Single versus double exponential, same integrand` | `for int_0^1 ln x dx with x = 1/(1+exp(-t)) (single exponential, Sinc): 21, 41, 81, 161 nodes give 1.1e-2, 1.5e-3, 3.0e-7, 2.7e-15; tanh-sinh gives 1.5e-13 with 49 nodes and below 1e-16 with 97: error exp(-c*sqrt(N)) against exp(-c*N/ln N)` |
| 2733 | `6eff1c23` | `Row` | `Sinc error exponent` | `for f analytic in the strip of half-width d with endpoint algebraic behaviour exponent alpha: Sinc error exp(-sqrt(pi*d*alpha*N)) with h = sqrt(pi*d/(alpha*N)); double-exponential error exp(-c*N/ln N) (Stenger; Takahasi-Mori, Sugihara)` |
| 2734 | `3df348c5` | `Row` | `Ooura-Mori transform for Fourier integrals` | `int_0^inf f(x)*sin(omega*x) dx with x = M*psi(t)/omega with a double-exponentially saturating psi (psi(t) -> t for t -> +inf and -> 0 double-exponentially for t -> -inf), M = pi/h: nodes approach the zeros of sin double-exponentially so the alternating tail terms are weighted away; convergence O(exp(-c*N/ln N)) for f algebraically decaying and analytic (textbook statement, Ooura-Mori 1999)` |
| 2735 | `9a640879` | `Row` | `Ogata Hankel quadrature with Bessel zeros` | `int_0^inf f(x)*J_nu(x) dx ~ pi*sum_k w_k*f(pi*psi(h*xi_k)/h)*J_nu(pi*psi(h*xi_k)/h)*psi'(h*xi_k), xi_k = j_(nu,k)/pi, w_k = Y_nu(pi*xi_k)/J_(nu+1)(pi*xi_k), psi(t) = t*tanh((pi/2)*sinh t); for nu = 1/2 (closed-form Bessel) and f = x**(3/2)/(1+x**2): errors 2.3e-2, 1.1e-2, 5.6e-4, 3.0e-5 for h = 0.2, 0.1, 0.05, 0.025 (converging, not yet in the geometric regime at these h)` |
| 2736 | `8920e2ed` | `Row` | `Ogata weights at nu = 1/2` | `w_k = 1 for every k (Y_(1/2)(k*pi)/J_(3/2)(k*pi) = 1): a closed-form check of an implementation before using nu = 0` |


#### P08.C03 Fallback Adaptive Kronrod, Nested Rules and Epsilon-Algorithm Extrapolation (QUADPACK-style, checked in pure Python)  (leaves 2737..2762, 26 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Gauss-Kronrod panel and error estimate** | |
| 2737 | `67fd3d05` | `Row` | `G7-K15 panel arithmetic` | `K15 nodes x_j (8 values, x_7 = 0) and weights from the Kronrod table, G7 embedded on the 7 odd-indexed nodes; 15 evaluations per panel give both values; verified exactness of K15 to degree 22 (x**22 error 4e-17) and failure at degree 24 (error 5.7e-9 on [-1, 1])` |
| 2738 | `9ae296f0` | `Row` | `QUADPACK error scaling` | `raw estimate e = abs(K15 - G7)*h; reported error = resasc*min(1, (200*e/resasc)**1.5) with resasc = h*sum w_j*abs(f_j - mean): the 1.5 power encodes that the Gauss error is much smaller than e when e is small (superlinear estimate), and the min() keeps the cap at resasc for unresolved panels` |
| 2739 | `9a68eb43` | `Row` | `Higher-order Kronrod panels` | `G10-K21 (QAGS default), G15-K31, G20-K41, G25-K51, G30-K61: select by key = 1..6; use G7-K15 for oscillatory or singular integrands (more panels), K61 for smooth ones (fewer panels); cost 2n+1 per panel` |
| 2740 | `2ab8e799` | `Row` | `Kronrod extension existence` | `the 2n+1 point Kronrod extension of an n-point Gauss rule has real interior nodes and positive weights for Legendre and Gegenbauer weights; for Gauss-Hermite and Gauss-Laguerre weights the extension fails for n large (Kahaner-Monegato), so adaptive error estimation on infinite ranges uses the transformed finite-interval rule (QAGI)` |
| 2741 | `c704d0b5` | `Row` | `Patterson nested sequence` | `add 2n+2 nodes to a (2n+1)-point Gauss-Kronrod rule repeatedly: 1, 3, 7, 15, 31, 63, 127, 255, 511 points with degrees of exactness 1, 5, 11, 23, 47, 95, 191, 383, 767 (QNG uses the 21, 43, 87-point members); all nodes of a member are reused by the next member` |
| | | | **Global adaptive loop (QAG)** | |
| 2742 | `ada47131` | `Row` | `Priority-queue bisection` | `keep the interval list ordered by local error; bisect the worst panel, recompute both halves with the same rule, update total = total - old + left + right and err = err - old_err + left_err + right_err; stop when err <= max(abs_tol, rel_tol*abs(total)); cost O(log m) per step with a heap and 30 evaluations per bisection with K15` |
| 2743 | `af084d7f` | `Row` | `Measured cost on endpoint singularities` | `x**-0.9 on [0, 1]: 6015 evaluations (200 bisections) for 1e-6 and 11535 (384 bisections) for 1e-10: bisection halves toward the singularity, one panel per factor 2**-0.1, geometrically many panels; ln x/sqrt(x): 1305 and 2205 evaluations; sqrt(x): 195 and 465` |
| 2744 | `5b33d0bd` | `Row` | `True error versus estimate` | `measured true/estimate ratios: sqrt(x) 2.6e-8 true against 4.5e-7 estimated; ln x/sqrt(x) 6.2e-7 against 8.8e-7; x**-0.9 4.7e-6 against 9.5e-7 (estimate below the true error by 5x): the estimate is only a heuristic when a singularity dominates, which is why QAGS adds the extrapolation test below` |
| 2745 | `fb8eac20` | `Row` | `Adaptive Simpson failure` | `3-sample start accepts a narrow peak as zero: exp(-1e4*(x-0.3)**2) on [0, 1] returns 4.9e-12 with the 15*tol test passed, true value sqrt(pi)/100 = 1.7725e-2; the same integrand on adaptive G7-K15 returns 1.7725e-2 (195 evaluations): 15 samples per panel are the minimum sampling for a peak of width 1e-2` |
| 2746 | `d3c82eb3` | `Row` | `Peak narrower than the panel sampling` | `a Gaussian of width 1e-3 inside one K15 panel is found only because its weight shows in a node; guarantee requires either a known scale (initial panelization at the scale) or two random shifts of the initial panels` |
| | | | **Epsilon algorithm extrapolation (QAGS)** | |
| 2747 | `d13acdc7` | `Row` | `Wynn epsilon recurrence` | `eps_(-1)^(n) = 0, eps_0^(n) = S_n, eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)); the even columns eps_(2k)^(n) are the Shanks transforms e_k(S_n): exact for sequences S_n = S + sum_(i=1..k) a_i*r_i**n (k geometric terms); cost O(m**2) for m terms, 3 flops per entry` |
| 2748 | `2b7b860c` | `Row` | `Why it fits endpoint singularities` | `the integrals over [2**-j, 1] of x**-0.9 form a geometric sequence in j: 12 dyadic K15 panels (180 evaluations) give raw error 4.35 and eps_2 error 8e-14; for ln x/sqrt(x) the same ladder gives 3.2e-1 raw, 3.1e-2 at eps_2, 5e-14 at eps_4: the 180 evaluations replace the 6015 of plain bisection` |
| 2749 | `89bea903` | `Row` | `QAGS bookkeeping` | `after each bisection level the sum of the large intervals (those not yet small enough to be in the tail class) is appended to the extrapolation table; the table holds 50 entries; extrapolation is used only if the extrapolated change is smaller than the unextrapolated estimate in the last three steps (roundoff and divergence tests)` |
| 2750 | `413ed975` | `Row` | `Noise amplification` | `the denominator eps_k^(n+1) - eps_k^(n) is a difference of noisy values: noise of size delta in S_n produces noise delta/(difference)**2 in the next column; stop at the column of smallest successive change (measured on sin(x)/x cycle sums: eps columns reach 1e-12 then stagnate) and guard 1/0 by returning the previous column` |
| 2751 | `a2836dd6` | `Row` | `Levin u-transform alternative` | `T_k^(n) = sum_(j=0..k) (-1)**j*binom(k, j)*((n + j + beta)/(n + k + beta))**(k-1)*S_(n+j)/omega_(n+j) divided by the same sum without S, omega_n = (n + beta)*(S_n - S_(n-1)); on the 16 half-cycle partial integrals of sin(x)/x (value pi/2): k = 4, 8, 10, 12 give 3.2e-5, 2.8e-10, 5.4e-14, 8.9e-16 (better than Wynn for alternating series with unknown rate)` |
| 2752 | `2b99d22d` | `Row` | `Sidi mW and W transforms` | `for integrals int_0^inf f(x)*e**(i*omega*x) dx with f algebraic at infinity the partial integrals between zeros obey an asymptotic form A(x_n) = I + x_n*sum_k beta_k/x_n**k; the W transform solves for I exactly using the integrand value at x_n and is the standard fallback when Levin stagnates (textbook statement, Sidi)` |
| 2753 | `147c122e` | `Row` | `Euler transformation of alternating tails` | `repeated averaging of consecutive partial sums (binomial) gains a constant factor per averaging for smooth alternating terms: use it only as a cheap baseline against Wynn on sign-alternating cycle integrals` |
| | | | **Clenshaw-Curtis and Fejer rules** | |
| 2754 | `c51d0d2e` | `Row` | `CC weights by cosine sums` | `n even, nodes cos(k*pi/n): w_k = (c_k/n)*sum_(j=0..n/2) b_j/(1 - 4*j**2)*cos(2*j*k*pi/n), c = 1 at the ends, 2 inside, b_j = 1 at j = 0, n/2, 2 elsewhere; weights all positive, minimum 1.59e-2 (n = 8), 2.44e-4 (n = 64)` |
| 2755 | `d646cc9d` | `Row` | `CC weights by FFT (Waldvogel)` | `the same weights from one real FFT of length n in O(n log n); Fejer-1 and Fejer-2 weights by the same trick; usable for n above 1e5 where the O(n**2) sum is too slow` |
| 2756 | `d2ebcf2a` | `Row` | `CC degree of exactness` | `n+1 nodes integrate degree n exactly (n = 16: x**16 error 4e-17, x**17 5e-17, x**18 3.1e-8); for analytic f the worst case is Gauss with about half the nodes (degree 2n-1 against n); measured on e**x: CC with 9 points 2.0e-11 against Gauss with 5 points 8.2e-10, both 4.4e-16 at 17 and 9 points` |
| 2757 | `572207b9` | `Row` | `CC on non-smooth integrands` | `CC is better than Gauss for abs(x): error 6.45e-3, 1.61e-3, 4.0e-4, 1.0e-4 at n = 16, 32, 64, 128 (O(n**-2)); Trefethen: for integrands with limited smoothness CC and Gauss are equal, the 2n-degree advantage of Gauss exists only for analytic f` |
| 2758 | `20a0eca0` | `Row` | `Nested doubling` | `CC node sets for n and 2n share all nodes of n: the error estimate by n against 2n costs only n new evaluations; Gauss-Legendre sets are never nested` |
| | | | **Gauss node computation costs** | |
| 2759 | `ea6a3084` | `Row` | `Newton on Legendre nodes` | `initial guess x_i = cos(pi*(i - 1/4)/(n + 1/2)), then Newton with the three-term recurrence: measured mean 3.8, 3.24, 3.01 iterations for n = 10, 50, 200 (maximum 4), cost O(n) per iteration per node, total O(n**2)` |
| 2760 | `da117c47` | `Row` | `Glaser-Liu-Rokhlin and Bogaert` | `GLR O(n) via Taylor stepping of the Legendre ODE from the origin; Bogaert (2014) asymptotic expansions give each node and weight in O(1) with 1e-16 accuracy for n above about 100: use for very large n` |
| 2761 | `20f4af9a` | `Row` | `Romberg diagonal on smooth and singular integrands` | `exp(x) on [0, 1]: diagonal errors 1.4e-1, 5.8e-4, 8.6e-7, 3.4e-10, 3.3e-14, 2.2e-16 (k = 0..5, 2**k panels); sqrt(x): 1.7e-1, 2.9e-2, 8.9e-3, 3.1e-3, 1.1e-3, 3.8e-4, 1.3e-4, 4.7e-5, 1.7e-5: ratio 2.8 per row = order 1.5, Richardson with the h**2 assumption never improves it` |
| 2762 | `2de7e5d4` | `Row` | `Richardson with the correct exponent` | `for f = sqrt(x) the trapezoid error expansion starts at h**1.5 (coefficient zeta(-1/2) = -0.207886, measured (T - I)/h**1.5 = -0.1975, -0.2027, -0.2053 for n = 16, 64, 256); eliminating h**1.5 gives 2.6e-5, 6.5e-6, 1.6e-6 against 4.5e-4, 1.6e-4, 5.6e-5 for the wrong exponent 2 and 1.1e-3, 4.0e-4, 1.4e-4 raw` |


#### P08.C04 Fallback Generalized Gauss Rules, Moment-Based Construction and Singular Weights (checked in pure Python)  (leaves 2763..2781, 19 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Jacobi-matrix construction (Golub-Welsch)** | |
| 2763 | `bc5fee51` | `Row` | `Eigenvalue construction` | `nodes = eigenvalues of the symmetric tridiagonal Jacobi matrix J_n (diagonal alpha_k, off-diagonal sqrt(beta_k)), weights w_i = mu_0*(first component of the i-th normalized eigenvector)**2; implemented with implicit QL (tqli) in O(n**2) with only the first eigenvector row tracked; reproduces the Newton-computed Legendre n = 8 weights to 4e-16` |
| 2764 | `67d2b069` | `Row` | `Recurrence coefficients verified` | `Legendre alpha_k = 0, beta_k = k**2/(4*k**2 - 1), mu_0 = 2; Hermite alpha_k = 0, beta_k = k/2, mu_0 = sqrt(pi); Laguerre(a) alpha_k = 2k + 1 + a, beta_k = k*(k + a), mu_0 = Gamma(a + 1); Jacobi(a, b) alpha_0 = (b - a)/(a + b + 2), alpha_k = (b**2 - a**2)/((2k + a + b)*(2k + a + b + 2)), beta_k = 4*k*(k + a)*(k + b)*(k + a + b)/((2k + a + b)**2*(2k + a + b + 1)*(2k + a + b - 1)), mu_0 = 2**(a+b+1)*Gamma(a+1)*Gamma(b+1)/Gamma(a+b+2); each checked by exact integration of monomials to degree 2n - 1` |
| 2765 | `8fd94dfe` | `Row` | `Gauss-Hermite n = 20` | `extreme node 5.387480890011, smallest weight 2.2294e-13, sum of weights equals sqrt(pi) to 2e-16, exact to degree 2n - 1 = 39 (x**38 checked, relative error 1e-14); weights underflow double precision for n of a few hundred: carry w_i*exp(x_i**2) instead and divide the integrand by the Gaussian` |
| 2766 | `11c14337` | `Row` | `Gauss-Laguerre n = 15` | `weights sum to 1 within 1e-15, exact for x**29*exp(-x) to 4e-15; for large n the smallest weights underflow (use scaled weights w*exp(x))` |
| 2767 | `322bf2a6` | `Row` | `Gauss-Jacobi for endpoint singularities` | `weight (1 - x)**a*(1 + x)**b with a = -0.9, b = 0: error for cos(x)*(1 - x)**-0.9 on [-1, 1] (reference 6.62139333914629): n = 4: 5.7e-7, n = 6: 3.0e-12, n = 8: 1.8e-15; plain Gauss-Legendre with 8, 16, 64, 256 points leaves errors 3.3, 2.9, 2.2, 1.7 (order n**(-(2(a+1))) = n**-0.2)` |
| 2768 | `2b6476f1` | `Row` | `Error law of Gauss rules with a weight` | `n-point rule, f analytic in the Bernstein ellipse of parameter rho: error O(rho**(-2n)) independent of the singular weight; for f with an endpoint singularity of its own (not in the weight) the order drops to n**(-2(alpha+1))` |
| | | | **Orthogonal polynomials from moments** | |
| 2769 | `cadd9a65` | `Row` | `Chebyshev algorithm (ordinary moments)` | `from moments m_0..m_(2n-1) the recurrence coefficients: sigma_(k,l) = sigma_(k-1,l+1) - alpha_(k-1)*sigma_(k-1,l) - beta_(k-1)*sigma_(k-2,l), alpha_k = sigma_(k,k+1)/sigma_(k,k) - sigma_(k-1,k)/sigma_(k-1,k-1), beta_k = sigma_(k,k)/sigma_(k-1,k-1); exact in rational arithmetic` |
| 2770 | `1f75f35a` | `Row` | `Gauss rule for the weight -ln x on (0, 1)` | `moments m_k = 1/(k + 1)**2 give 6 nodes 0.021634, 0.129583, 0.314020, 0.538657, 0.756915, 0.922669; exact for x**k, k <= 11 (errors 1e-17), fails at k = 12 (4.1e-8); int_0^1 (-ln x) e**x dx: errors 1.8e-4, 3.7e-7, 4.1e-10, 8.9e-16 for n = 2, 3, 4, 6, while plain 6-point Gauss-Legendre has 1.5e-2 and 24 points 1.1e-3 (the logarithm limits Gauss-Legendre to O(n**-2))` |
| 2771 | `d37fe3e0` | `Row` | `Ill-conditioning of ordinary moments` | `the map from moments to recurrence coefficients is exponentially ill-conditioned (Gautschi): in double precision the Chebyshev algorithm on m_k = 1/(k+1)**2 has coefficient error 3e-11 (n = 6), 1.4e-5 (n = 10), 2.5 (n = 14), 4.1 (n = 18): do not use it above n = 8 in floating point` |
| 2772 | `0c2adb33` | `Row` | `Stable replacements` | `modified Chebyshev algorithm with modified moments (Legendre or Chebyshev polynomial moments, error growth only polynomial), discretized Stieltjes procedure, or the Lanczos/RKPW algorithm on a discrete measure built by a fine composite Gauss rule; costs O(n*N) with N discrete points` |
| 2773 | `d5fcbbb3` | `Row` | `Product (Gaussian) rule for logarithmic weights` | `weight -ln x on (0, 1), weight x**a*(-ln x)**b or ln(1/x)*x**a: generalized Gaussian rules (Gautschi, Ma-Rokhlin-Wandzura, Yarvin-Rokhlin) for singularities of type x**a*ln x use about n = 8..30 nodes for 1e-15 independent of the singularity` |
| 2774 | `f82d3ac1` | `Row` | `Generalized Gaussian quadrature for singular functions` | `nodes and weights chosen to integrate a Chebyshev system (x**a_k and x**b_k*ln x) exactly: n nodes integrate 2n of them on [0, 1]; precomputed tables for log, x**a and x**a*ln x are the fast path of boundary-integral solvers` |
| 2775 | `332bd919` | `Row` | `Alpert and Kapur-Rokhlin end corrections` | `trapezoid with end-correction weights for integrands with x**a or ln x singularities at an endpoint: Alpert hybrid rules of order 2, 4, 6, 8.. add a few to a few tens of auxiliary nodes near the singular end and leave the uniform interior grid untouched; Kapur-Rokhlin corrections for log singularities have order 2, 6, 10 (textbook statements)` |
| 2776 | `bbf3f9ba` | `Row` | `Telles and polynomial endpoint transformations` | `x = t**m with m >= (p + 1)/(a + 1) turns x**a dx into t**(m*(a+1) - 1) dt, an integrand of class C**p; Telles cubic transform for a near-singularity concentrates nodes near the singular point (use when the singular point lies just outside the interval)` |
| | | | **Gauss rules on unbounded ranges** | |
| 2777 | `33f91727` | `Row` | `Adaptive (Laplace-centered) Gauss-Hermite` | `substitute x = mu + sqrt(2)*sigma*t with mu the integrand mode and sigma**-2 = -(ln f)''(mu): for exp(-50*(x-3)**2) plain 20-point Gauss-Hermite returns 5.99e-2 against the exact 0.2506628 (centered at 0 the nodes miss the peak), the adaptive rule returns 0.2506628275 (exact to 10 digits)` |
| 2778 | `a8a61af3` | `Row` | `Hermite on non-smooth integrands` | `integral of abs(x)*exp(-x**2) = 1: errors 4.3e-2, 2.1e-2, 1.0e-2, 5.2e-3 for n = 10, 20, 40, 80 (order n**-1): a kink defeats Gauss: split at the kink (here int_0^inf x*exp(-x**2) dx = 1/2 is one Gauss-Laguerre node after u = x**2)` |
| 2779 | `c40d2dba` | `Row` | `Laguerre on algebraic tails` | `int_0^inf 1/(1+x**2): error 6.1e-2, 2.8e-2, 1.4e-2, 6.6e-3, 3.2e-3 (n = 5..80) because the integrand times exp(x) is not a polynomial-like function; the substitution x = tan t turns it into a constant and Gauss-Legendre is exact (2e-16) with 5 nodes` |
| 2780 | `9021483b` | `Row` | `Gaussian expectations in d dimensions` | `E[g(Z)] for Z standard normal in R**d with tensor Gauss-Hermite uses n**d points: exact to degree 2n - 1 per coordinate; use sparse Smolyak-Gauss-Hermite or QMC with the inverse normal map above d = 4` |
| 2781 | `5aefa176` | `Row` | `Gauss rules for matrix functions` | `u**T*f(A)*u = sum_i w_i*f(theta_i) with theta_i the eigenvalues of the Lanczos tridiagonal T_k (k steps on A and u) and w_i the squared first eigenvector components times norm(u)**2: exact for polynomials of degree 2k - 1 in A; error estimate by the Gauss-Radau rule (prescribed node at an eigenvalue bound) bracketing the value (Golub-Meurant)` |


#### P08.C05 Fallback Highly Oscillatory Integrals - Levin, Filon-Type, Steepest Descent and Extrapolation (checked in pure Python)  (leaves 2782..2806, 25 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Failure of fixed rules** | |
| 2782 | `1ea9b407` | `Row` | `Gauss-Legendre against the frequency` | `int_0^1 e**x*e**(i*w*x) dx (exact (e**(1+i*w) - 1)/(1 + i*w)): 20 points give 6.3e-16 at w = 10 but 6.3e-1 at w = 100 and 2.1e-1 at w = 1000; 60 points give 1e-15 at w = 100 and still 2.3e-1 at w = 1000: the node count must grow like w/2 (cost O(w), error independent of smoothness)` |
| 2783 | `ef564965` | `Row` | `Cost model of the fallback family` | `Levin and Filon-type cost O(1) or O(log w) in w and their error decreases with w (see rows below); steepest descent likewise; generic quadrature costs O(w) evaluations` |
| | | | **Levin collocation implementation** | |
| 2784 | `98a2c750` | `Row` | `Method` | `int_a^b f(x)*e**(i*w*g(x)) dx = [p(x)*e**(i*w*g(x))]_a^b with p solving p' + i*w*g'(x)*p = f; expand p in n Chebyshev polynomials T_j on the interval and collocate at the n Chebyshev-Lobatto points: one dense complex solve of size n (cost O(n**3), n = 4..12)` |
| 2785 | `cb628bf2` | `Row` | `Measured errors, g = x, f = e**x` | `n = 4: 3.1e-4 (w = 10), 2.6e-6 (100), 2.3e-8 (1000), 4.8e-11 (10000); n = 8: 3.8e-10, 1.3e-11, 1.2e-13, 2.4e-16; n = 12: 0 to 3.5e-18 for w = 10..10000: error falls as w grows (p is smooth, about f/(i*w*g'))` |
| 2786 | `b8469d80` | `Row` | `Nonlinear phase` | `g = x**2 + x, f = e**x, n = 10 nodes: errors 6.1e-8 (w = 50) and 7.4e-10 (w = 500) against a 1500-point reference` |
| 2787 | `443118a9` | `Row` | `Failure at stationary points` | `when g' has a zero in [a, b] the ODE for p is singular there: int_(-1)^1 e**(i*w*x**2) dx with Levin n = 14 has errors 3.8e-1, 1.8e-1, 8.9e-2 for w = 20, 100, 400: split at the stationary point and use an endpoint expansion plus the stationary term, or the steepest-descent rule` |
| 2788 | `bd631ff3` | `Row` | `Collocation system` | `the matrix is (2/(b - a))*D + i*w*diag(g'(x_k)) with D the Chebyshev differentiation matrix: for small w it degenerates to differentiation (which annihilates constants), so use a plain Gauss rule below w of order n and Levin above; solve with pivoted complex LU` |
| 2789 | `b7b046f3` | `Row` | `Levin-type for Bessel and vector kernels` | `for kernels y' = A(x)*y (e.g. Bessel pairs, Airy) the Levin ODE becomes a vector system p' + A**T p = f with collocation of a vector p; applicable to oscillators with known first-order system (Olver)` |
| | | | **Filon-type and asymptotic endpoint expansions** | |
| 2790 | `e0eed684` | `Row` | `Endpoint asymptotic series` | `int_0^1 f*e**(i*w*x) dx ~ sum_(m=0..M) (-1)**m/(i*w)**(m+1)*(f**(m)(1)*e**(i*w) - f**(m)(0)): error O(w**(-M-2)); f = e**x measured: w = 50: M = 0: 7.1e-4, 1: 1.4e-5, 2: 2.8e-7, 4: 1.1e-10, 8: 2.0e-17; w = 10 needs M = 8 to reach 3.6e-10 (asymptotic: do not take M above w)` |
| 2791 | `df5c2e5e` | `Row` | `Filon-type (Iserles-Norsett)` | `replace f by the Hermite interpolant matching f, f', ..., f**(s-1) at both endpoints (and optional interior nodes) and integrate the polynomial times e**(i*w*g) exactly via moments: error O(w**(-s-1)), independent of the number of oscillations; the moments mu_k = int x**k*e**(i*w*x) dx are computed by the recurrence mu_k = (e**(i*w) - k*mu_(k-1))/(i*w)` |
| 2792 | `cb7e8aee` | `Row` | `Moment recurrence stability` | `forward moment recurrence mu_k = (e**(i*w) - k*mu_(k-1))/(i*w) amplifies error by k/w per step: stable for w above k, unstable for w below the degree: use Oliver backward recurrence for Chebyshev moments or switch to Levin there` |
| 2793 | `7c332538` | `Row` | `Classical Filon (Simpson-based)` | `int f*cos(w*x) with f replaced by a quadratic over each pair of panels, weights alpha, beta, gamma functions of theta = w*h; for theta -> 0 reduces to Simpson; error O(h**4*f'''') independent of w for fixed theta; for abs(theta) below about 1/6 the weights alpha, beta, gamma must be evaluated by their Taylor series to avoid cancellation (catalog: Filon quadrature)` |
| 2794 | `984c32fc` | `Row` | `Filon-Clenshaw-Curtis` | `f interpolated at Chebyshev points (Dominguez-Graham-Smyshlyaev), modified moments int T_j(x)*e**(i*w*x) dx by a stable three-term recurrence; error O(w**-2) at fixed n and exponentially small in n for analytic f; cost O(n log n + moments)` |
| | | | **Numerical steepest descent** | |
| 2795 | `fcd540be` | `Row` | `Contour deformation for amplitude f analytic` | `int_0^1 f(x)*e**(i*w*x) dx = int_0^(i*inf) - int_1^(1+i*inf): both pieces are exponentially decaying: (i/w)*int_0^inf f(i*p/w)*e**-p dp - e**(i*w)*(i/w)*int_0^inf f(1 + i*p/w)*e**-p dp, each by n-point Gauss-Laguerre; cost 2n evaluations independent of w` |
| 2796 | `49419f8d` | `Row` | `Measured accuracy for f = 1/(1+x)` | `n = 8 and 16 Gauss-Laguerre nodes: errors 9.4e-8 and 6.0e-11 at w = 5; 1.5e-14 and 3.5e-17 at w = 20; 1.2e-16 at w = 100 and 1.7e-15 at w = 1000: accuracy improves with w (the pole at x = -1 is far from the steepest-descent paths in scaled variable)` |
| 2797 | `11660743` | `Row` | `Airy function by contour` | `Ai(x) = (1/(2*pi*i))*int exp(t**3/3 - x*t) dt over the contour from infinity*exp(-i*pi/3) to infinity*exp(i*pi/3), parametrized t = r*exp(+-i*pi/3) so that t**3 = -r**3: 120-point Gauss-Legendre on r in [0, 7] gives Ai(0) = 0.355028053887817, Ai(1) = 0.135292416312881 (to 1e-15) and Ai(-2) = 0.22740742820169, where the real-line oscillatory integral is conditionally convergent` |
| 2798 | `c67273a5` | `Row` | `Coalescing stationary points (uniform asymptotics)` | `int exp(i*w*(t**3/3 + a*t)) dt = 2*pi*w**(-1/3)*Ai(a*w**(2/3)): near-degenerate stationary points (a -> 0) need the Airy-type uniform expansion (Bleistein-Handelsman); the plain stationary-phase sum has terms 1/sqrt(abs(g'')) blowing up as a -> 0` |
| 2799 | `301af157` | `Row` | `Stationary point plus endpoints` | `int_(-1)^1 e**(i*w*x**2) dx ~ sqrt(pi/w)*e**(i*pi/4) + e**(i*w)/(i*w): errors 5.0e-2, 1.0e-2, 2.5e-3 with the stationary term alone (O(1/w)) and 1.2e-3, 5.0e-5, 3.1e-6 with the endpoint term added (O(w**-2)) at w = 20, 100, 400` |
| 2800 | `94688af3` | `Row` | `Path choice rule` | `from each endpoint or stationary point follow the steepest-descent path of Re(i*g): the path along which Im(g) = const gives a monotone integrand and Gauss-Laguerre in the variable s = Re(i*g) - Re(i*g(point)); poles crossed during deformation contribute their residues (add by Cauchy)` |
| | | | **Extrapolation on oscillatory infinite integrals** | |
| 2801 | `fcd24596` | `Row` | `Wynn on half-period integrals (QAWF-like)` | `int_0^inf cos(x)/(1 + x**2) dx = pi/(2e) = 0.57786367489546: partial integrals over [(k - 1/2)*pi, (k + 1/2)*pi] (16-point Gauss each) have error 4.2e-4 after 16 cycles; the Wynn epsilon table gives 1.1e-6, 1.2e-8, 3.5e-10, 2.3e-11, 3.3e-12, 9.3e-13, 5.1e-13 for even columns (roundoff floor 1e-13)` |
| 2802 | `070d508e` | `Row` | `Wynn on sin(x)/x` | `partial integrals over [k*pi, (k+1)*pi]: 16 cycles give 2.0e-2 error; eps columns 2.3e-5, 1.5e-7, 2.7e-9, 1.3e-10, 1.3e-11, 2.8e-12, 1.2e-12 (value pi/2); the Levin u-transform with k = 12 reaches 8.9e-16` |
| 2803 | `c80a8e55` | `Row` | `Choice of cycle boundaries` | `integrate between consecutive zeros (or half-periods of the phase) so the partial sums alternate with a smooth envelope: a regular alternating sequence is exactly what Shanks and Levin accelerate` |
| 2804 | `d74a39d3` | `Row` | `Fourier integrals of nonsmooth amplitude` | `an amplitude with an algebraic endpoint singularity x**a gives terms w**(-a-1)*Gamma(a+1)*e**(i*pi*(a+1)/2): handle with a Gauss-Jacobi Filon rule (weight x**a) and endpoint expansions with half-integer powers` |
| 2805 | `dd7b49cb` | `Row` | `Bessel-kernel integrals at large argument` | `int f(x)*J_nu(w*x) dx: write J_nu = (H1 + H2)/2 and rotate each Hankel part to the upper and lower half plane (exponential decay), or use Ogata with the Bessel zeros (see double-exponential chapter) or FFTLog (log-spaced FFT of the Mellin-convolution form) for transforms over many decades` |
| 2806 | `a7110609` | `Row` | `Quasi-discrete Hankel transform` | `sampling at x_k = j_(nu,k)/S and k-space points with the Bessel-zero Fourier-Bessel matrix gives an orthogonal N x N transform for band-limited f (Guizar-Sicairos and Gutierrez-Vega); cost O(N**2) (or FFT-based O(N log N) variants), no oscillatory quadrature` |


#### P08.C06 Fallback Cauchy Principal Value, Hadamard Finite Part, Weak and Near Singularities (checked in pure Python)  (leaves 2807..2826, 20 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Principal value rules** | |
| 2807 | `c05e28a0` | `Row` | `Hunter PV Gauss rule` | `PV int_(-1)^1 f(x)/(x - lambda) dx ~ sum_i w_i*f(x_i)/(x_i - lambda) - 2*f(lambda)*Q_n(lambda)/P_n(lambda), Q_n the Legendre function of the second kind (Q_0 = (1/2)*ln((1 + lambda)/(1 - lambda)), Q_1 = lambda*Q_0 - 1, (k + 1)*Q_(k+1) = (2k + 1)*lambda*Q_k - k*Q_(k-1)), P_n the Legendre polynomial; follows from PV int P_n/(x - lambda) dx = -2*Q_n(lambda); the n-point rule is exact for polynomials of degree up to 2n (n = 5: errors 1e-16 through x**10, 2.9e-3 at x**11)` |
| 2808 | `814878b9` | `Row` | `Hunter rule measured` | `f = e**x, lambda = 0.3: n = 2, 4, 6, 8 give errors 1.6e-3, 3.4e-8, 1.2e-13, 5.8e-15 (the singularity-subtraction rule below gives the same values); for lambda = 0.9, 0.99, 0.999 the 8-point rule has 1.1e-14, 1.2e-14, 3.6e-15: no loss when lambda approaches an endpoint` |
| 2809 | `5df48216` | `Row` | `Singularity subtraction` | `PV int f/(x - lambda) = int (f(x) - f(lambda))/(x - lambda) dx + f(lambda)*ln((1 - lambda)/(1 + lambda)); the first integrand is smooth (value f'(lambda) at the node) so any Gauss rule applies; error equals that of Gauss on the divided difference; nodes must not coincide with lambda (replace the removable point by f'(lambda))` |
| 2810 | `abcdaaf4` | `Row` | `Symmetric pairing` | `PV int_(-1)^1 f(x)/x dx = int_0^1 (f(x) - f(-x))/x dx: for f = e**x equals 2*Shi(1) = 2.1145017508; integrand smooth, use Gauss-Legendre (checked)` |
| 2811 | `02614756` | `Row` | `Gauss rule failure on a PV integrand` | `applying n-point Gauss directly to f(x)/(x - lambda) with lambda not a node returns an error of size w_i*f/(x_i - lambda) for the nearest node: never use plain Gauss on the pole kernel (the Hunter correction term is the missing piece)` |
| 2812 | `20b84502` | `Row` | `PV on a contour (complex pole)` | `pole at lambda on the path: integrate f(z)/(z - lambda) by subtraction as above plus i*pi*f(lambda) for the half residue when deforming around the pole (small semicircle, sign by orientation)` |
| 2813 | `c2bf8316` | `Row` | `PV over a half-line` | `PV int_0^inf f(x)/(x - lambda) dx: split at 2*lambda, subtract, map the tail by x = 1/t; for f = x**(a-1) closed form -pi*lambda**(a-1)*cot(pi*a) (0 < a < 1) is the check` |
| | | | **Hadamard finite part** | |
| 2814 | `df7b67bf` | `Row` | `Definition and rule` | `f.p. int_(-1)^1 f(x)/(x - lambda)**2 dx = d/dlambda PV int f/(x - lambda) dx; computed by subtracting f(lambda) + f'(lambda)*(x - lambda): = int (f - f(lambda) - f'(lambda)*(x - lambda))/(x - lambda)**2 dx + f'(lambda)*ln((1 - lambda)/(1 + lambda)) - f(lambda)*(1/(1 - lambda) + 1/(1 + lambda))` |
| 2815 | `cd83c727` | `Row` | `Hadamard finite part measured` | `f = e**x, lambda = 0.3: finite part -2.5459299161 against the derivative of the PV rule by central difference -2.5459299562 (4e-8 difference from the finite-difference step); the divided-difference integrand must use the analytic limit f''(lambda)/2 at the node` |
| 2816 | `cbac376b` | `Row` | `Power-type finite part` | `f.p. int_0^1 x**(-3/2) dx = -2 (drop the divergent term epsilon**(-1/2)); generally f.p. int_0^1 x**(-p) dx = 1/(1 - p) for non-integer p > 1 by analytic continuation; integer p needs the logarithmic term` |
| 2817 | `0237310b` | `Row` | `Hypersingular kernels in BEM` | `1/r**3 kernels on surface patches: Sauter-Schwab regularizing transformations map the four-dimensional singular integral to a smooth integrand times analytic Jacobian factors; use Gauss-Jacobi in the radial Duffy variable` |
| | | | **Weakly singular kernels** | |
| 2818 | `74b00bd1` | `Row` | `Kress quadrature for the periodic log kernel` | `int_0^(2*pi) ln(4*sin(((t - s)/2))**2)*f(s) ds ~ sum_(j=0..2n-1) R_j(t)*f(t_j), t_j = j*pi/n, R_j(t) = -(2*pi/n)*sum_(m=1..n-1) cos(m*(t - t_j))/m - (pi/n**2)*cos(n*(t - t_j)): for f = e**(cos s), t = 0.3 errors 8.1e-4, 2.2e-9, 1.8e-15 at n = 4, 8, 16 (spectral); the naive trapezoid rule on the same kernel at 32, 128, 512 points has errors 7.1e-1, 9.7e-2, 4.3e-2` |
| 2819 | `ebafa941` | `Row` | `Duffy transformation (corner singularity on a simplex)` | `triangle 0 < y < x < 1 with (x, y) = (u, u*v), Jacobian u: int 1/sqrt(x**2 + y**2) = asinh(1) = 0.881373587; Gauss-Legendre in (u, v): errors 1.6e-6, 4.8e-12, 2.2e-16 for n = 4, 8, 16 (the radial singularity cancels against the Jacobian); a midpoint cell sum on the original triangle has 1.3e-2, 3.1e-3, 7.9e-4 at n = 16, 64, 256 (O(h))` |
| 2820 | `70f65347` | `Row` | `Duffy in d dimensions` | `corner singularity r**(-alpha) of the simplex with alpha < d: map by the collapsed coordinates, Jacobian r**(d-1) times a smooth angular part; the integrand becomes r**(d-1-alpha) times smooth: Gauss-Jacobi in r with weight r**(d-1-alpha) is exact for polynomial angular dependence` |
| 2821 | `4e7d7c8a` | `Row` | `Polar and spherical coordinates` | `disk singularity 1/r: in polar coordinates the Jacobian r cancels it exactly (int_(disk) 1/r dA = 2*pi); ball r**-2 singularity in R**3: Jacobian r**2 gives a constant radial weight; the angular integral uses the spherical product rule` |
| 2822 | `15b178ff` | `Row` | `Product integration for a weakly singular kernel` | `int_a^b k(x, y)*f(y) dy with k(x, y) = ln abs(x - y) or abs(x - y)**(-s): interpolate f by piecewise polynomial of degree p and integrate the kernel times each Lagrange basis function exactly (analytic moments); error O(h**(p+1)) uniformly in x; the Nystrom matrix entries are the moments` |
| 2823 | `32f957a0` | `Row` | `Cauchy and near-singular line integrals` | `evaluation point at distance d above a boundary panel: product integration with Taylor or log moments is exact in the analytic case; Gauss-Legendre degrades from rho**(-2n) with rho = d/L + sqrt((d/L)**2 + 1) (conformal image of the pole): subdivide the panel until the ellipse parameter is large enough for the target tolerance` |
| 2824 | `a3b265bf` | `Row` | `Near-singular transformations` | `Telles, Sidi and sinh transformations cluster nodes near the near-singularity; the error constant depends on the distance as above: cost n(d) = ln(1/tol)/(2*ln(rho))` |
| 2825 | `635d6d0f` | `Row` | `Kernel subtraction on the whole line` | `int f(x)/sqrt(abs(x - c)) dx: subtract f(c) times the exactly known integral of the kernel over the interval, apply Gauss to the difference (order n**-3 for Lipschitz f) or use the substitution x - c = +-t**2` |
| 2826 | `cb93a876` | `Row` | `Interior algebraic singularity` | `split at c and use the endpoint rules on both sides; abs(x - 1/3)**(-1/2) over [0, 1] exact 2*(sqrt(1/3) + sqrt(2/3)) = 2.3775: tanh-sinh after the split gives 2.7e-15 (without the split the error is O(1))` |


#### P08.C07 Fallback Multidimensional Deterministic Cubature - Embedded Rules, Simplex, Sparse Grids and Spherical Products (checked in pure Python)  (leaves 2827..2850, 24 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Genz-Malik embedded degree-7/5 rule** | |
| 2827 | `111190d8` | `Row` | `Point set and weights (cube [-1, 1]**d, volume-normalized to 1)` | `lambda_2 = sqrt(9/70), lambda_3 = lambda_4 = sqrt(9/10), lambda_5 = sqrt(9/19); points: centre (weight w1 = (12824 - 9120*d + 400*d**2)/19683), 2d points +-lambda_2*e_i (w2 = 980/6561), 2d points +-lambda_3*e_i (w3 = (1820 - 400*d)/19683), 2d*(d-1) points +-lambda_4*(+-e_i +-e_j) (w4 = 200/19683), 2**d vertices +-lambda_5 (w5 = 6859/(19683*2**d)); total 2**d + 2*d**2 + 2*d + 1 points (17, 33, 93 for d = 2, 3, 5); weights sum to 1 to 1e-12` |
| 2828 | `f56ffcab` | `Row` | `Embedded degree-5 rule` | `same points except the 2**d vertices, weights v1 = (729 - 950*d + 50*d**2)/729, v2 = 245/486, v3 = (265 - 100*d)/1458, v4 = 25/729; verified on all monomials of total degree <= 8 for d = 3: degree-7 rule exact through degree 7 (errors 0 at degree 5 and 7, 1.4e-17 at 6), fails at degree 8 (4.7e-3); degree-5 rule exact through 5, fails at 6 (3.7e-2)` |
| 2829 | `4a64bc35` | `Row` | `Negative centre weight` | `w1 = -0.194 (d = 2), -0.556 (d = 3), -1.157 (d = 5): the centre weight (and for d >= 5 also w3 = (1820 - 400*d)/19683) is negative; the sum of absolute weights (roundoff amplification) is 1.39, 2.11, 3.50, 5.59 for d = 2, 3, 5, 7: acceptable for adaptive use but it grows with d` |
| 2830 | `f8c70d6c` | `Row` | `Error estimate and conservative bias` | `f = 1/(1 + 3*r**2) on [-1, 1]**3 (reference by a 24**3 Gauss rule): degree-7 error -7.2e-2, degree-5 error -3.8e-1, estimate abs(Q7 - Q5) = 3.1e-1 (overestimates the Q7 error by 4x, which is the safe direction)` |
| 2831 | `4ee4bcae` | `Row` | `Subdivision axis by fourth differences` | `for each axis i compute D_i = abs(f(c + lambda_3*e_i) + f(c - lambda_3*e_i) - 2*f(c) - (lambda_3/lambda_2)**2*(f(c + lambda_2*e_i) + f(c - lambda_2*e_i) - 2*f(c))) with (lambda_3/lambda_2)**2 = 7: the second-difference cancels and D_i measures the fourth derivative along i; bisect the axis of largest D_i: this makes the adaptive subdivision anisotropic (cost per region 2**d + 2*d**2 + 2*d + 1 evaluations)` |
| 2832 | `521df922` | `Row` | `Range of use` | `d from 2 to about 7: for d > 7 the 2**d vertex nodes dominate (d = 10: 1245 points per region); switch to Smolyak, lattice or MC for larger d; for d = 1 use Gauss-Kronrod` |
| | | | **Simplex rule (Grundmann-Moller)** | |
| 2833 | `aa3897fd` | `Row` | `Formula` | `degree 2*s + 1 on the d-simplex (volume 1/d!): Q = sum_(i=0..s) (-1)**i*2**(-2*s)*(d + 2*s - 2*i + 1)**(2*s+1)/(i!*(d + 2*s - i + 1)!) * sum over beta in N**(d+1), sum beta = s - i, of f(((2*beta_1 + 1)/(d + 2*s - 2*i + 1), ..., (2*beta_d + 1)/(d + 2*s - 2*i + 1)))` |
| 2834 | `4fa1fc0a` | `Row` | `Verified exactness and point counts` | `d = 2: s = 0..3 use 1, 4, 10, 20 points (binomial(s + d + 1, d + 1)), integrate 1 exactly and every monomial of degree <= 2*s + 1 to 7e-18, fail at degree 2*s + 2 (2.8e-2, 2.2e-3, 1.9e-4, 1.7e-5); d = 3: 1, 5, 15, 35 points with errors 6.3e-3, 4.2e-4, 3.4e-5, 2.9e-6 at degree 2*s + 2` |
| 2835 | `81c809fc` | `Row` | `Properties` | `weights alternate in sign (i odd negative), points interior to the simplex, nested in s only through the family; dimension-independent construction: use in d = 2..10 where tensor Gauss-Jacobi would need n**d points` |
| 2836 | `7605f857` | `Row` | `Collapsed-coordinate (Stroud conical) alternative` | `map the simplex to the cube by (x_1, ..., x_d) from the Duffy (collapsed) coordinates and apply Gauss-Jacobi in each collapsed variable with weights (1 - u_k)**(d-k): n**d points, exact degree 2n - 1, positive weights, preferred when positive weights are required` |
| | | | **Smolyak sparse grids** | |
| 2837 | `76785eba` | `Row` | `Combination formula` | `A(q, d) = sum_(q-d+1 <= abs(i) <= q) (-1)**(q - abs(i))*binomial(d - 1, q - abs(i))*(Q_(i_1) x ... x Q_(i_d)) with i_k >= 1; using Gauss-Legendre rules of 2**i - 1 points (verified), points counted without merging: d = 5: q = 5: 1, q = 6: 16, q = 7: 141, q = 8: 906 points` |
| 2838 | `4b293312` | `Row` | `Measured convergence` | `f = exp(x_1 + x_2/2 + ... + x_5/5) on [0, 1]**5 (exact product of k*(e**(1/k) - 1), k = 1..5): errors 2.0e-1 (1 point), 2.9e-3 (16), 1.6e-5 (141), 3.7e-8 (906); the tensor Gauss rule with 2, 3, 4 points per direction needs 32, 243, 1024 points for degrees 3, 5, 7 per coordinate` |
| 2839 | `c6955660` | `Row` | `Degree of exactness` | `with 2**i - 1 point Gauss levels in d = 4: q = 5, 6, 7 integrate every monomial of total degree <= 3, 5, 7 exactly (13, 95, 515 points): total degree 2*(q - d) + 1; the sparse grid reproduces the polynomial space of total degree, tensor reproduces the full tensor space` |
| 2840 | `c759999f` | `Row` | `Error law` | `for mixed smoothness r (all mixed derivatives to order r bounded) error O(N**-r*(ln N)**((d-1)*(r+1))) with N = O(2**q*q**(d-1)/(d-1)!) points; for analytic f exponential in N**(1/d) at best: curse removed only for functions with small effective (ANOVA superposition) dimension` |
| 2841 | `d37a89d4` | `Row` | `Nested versus non-nested level sets` | `Clenshaw-Curtis or Gauss-Patterson levels are nested (points shared between levels, fewer distinct evaluations at equal q); Gauss-Legendre levels are not nested but have higher exactness per point` |
| 2842 | `78a5f27a` | `Row` | `Dimension-adaptive Smolyak` | `Gerstner-Griebel: grow the index set one multi-index at a time by the largest local error indicator (surplus norm) with an admissibility check (all backward neighbours present): finds the active dimensions automatically; cost grows only with effective dimension` |
| 2843 | `d5f51e33` | `Row` | `Anisotropic weights` | `levels weighted by w_k (sum w_k*i_k <= q): w_k proportional to the decay rate of the integrand in direction k (from the ANOVA first-order terms); the dimension of the active index set becomes the effective dimension` |
| 2844 | `9ebea125` | `Row` | `High-dimensional model representation (HDMR)` | `f = f_0 + sum f_i + sum f_ij + ...; anchored (cut-HDMR) terms cost about binomial(d, k)*m**k evaluations for truncation order k with m points per axis; effective dimension in the superposition sense is the order k capturing 99% of the variance` |
| | | | **Spherical and radial products** | |
| 2845 | `3b83eb16` | `Row` | `Gauss-trapezoid product on S**2` | `Gauss-Legendre in z with n nodes times trapezoid in phi with m = 2*n nodes: exact for polynomials of total degree 2*n - 1 on the sphere; verified on x**p: n = 3 (18 points) exact through x**4, fails at x**6 (8e-3); n = 4 (32 points) through x**6; n = 5 (50 points) through x**8, errors 4e-4 at x**10 (even moments x**p average 1/(p+1))` |
| 2846 | `6b423abf` | `Row` | `Lebedev against product rules` | `Lebedev (octahedral symmetry) reaches degree L with about (L + 1)**2/3 points against (L + 1)**2/2 for the Gauss-trapezoid product: use Lebedev for rotational averages up to degree 131` |
| 2847 | `060a3183` | `Row` | `Ball by spherical coordinates` | `integral over the unit ball in R**d = int_0^1 r**(d-1) (int over S**(d-1)) dr: Gauss-Jacobi in r with weight r**(d-1) and the spherical rule: exact degree min of the two rules; polynomials times Gaussian weights use the Gauss-Laguerre in r**2` |
| 2848 | `bf7303f2` | `Row` | `Standard normal in R**d` | `E g(Z) = (radial chi_d variable) x (uniform direction): for rotation-symmetric g one-dimensional Gauss-Laguerre in r**2 with a = d/2 - 1 (Gauss-Laguerre with parameter) is exact for polynomial radial profiles` |
| 2849 | `53a0a9c0` | `Row` | `Tensor cost accounting` | `n**d points; d = 6 with 8 points per direction needs 262144 evaluations: choose the Smolyak, Genz-Malik or QMC (any N) alternative beyond 1e5 evaluations` |
| 2850 | `0d5f44d2` | `Row` | `Nested 1D loops` | `an adaptive one-dimensional rule nested d times costs (n**d) and its errors multiply: tolerance of the innermost rules must be tol/(d*(b - a)**(d-1)) (useful only for d <= 3)` |


#### P08.C08 Fallback Quasi-Monte Carlo, Lattice Rules, Variance Reduction and Multilevel Estimators (checked in pure Python)  (leaves 2851..2878, 28 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Digital nets (Sobol)** | |
| 2851 | `95e44a6d` | `Row` | `Direction numbers and Gray-code update` | `x_k^(j) = x_(k-1)^(j) XOR v_c^(j) with c the index of the lowest zero bit of k - 1, v_i = m_i*2**(bits - i); dimension 1: m_i = 1 (van der Corput); dimension 2 (primitive polynomial x + 1, degree s = 1, m_1 = 1): m_i = m_(i-1) XOR 2*m_(i-1): 1, 3, 5, 15, 17, 51, ...; first points (0, 0), (0.5, 0.5), (0.75, 0.25), (0.25, 0.75), (0.375, 0.375), (0.875, 0.875) (verified); higher dimensions use tabulated Joe-Kuo direction numbers; one XOR per point and per dimension` |
| 2852 | `434940e3` | `Row` | `Net property check` | `the first 2**m Sobol points in dimension 2 form a (0, m, 2)-net: every elementary interval 2**-i by 2**-(m-i) holds exactly one point (verified for m = 2..6): quality parameter t = 0, which is why N must be a power of 2 for the full stratification` |
| 2853 | `b9c4c1d3` | `Row` | `Measured rate` | `f = x*e**x*y*e**y on [0, 1]**2 (exact 1): Sobol errors 3.7e-2, 1.0e-2, 2.7e-3, 6.4e-4, 1.4e-4 for N = 64, 256, 1024, 4096, 16384 (order N**-1, plain MC N**-1/2); indicator of the quarter disk (exact pi/4): errors 7.6e-3, 4.9e-4, 4.8e-5 for N = 2**8, 2**12, 2**16 (rate between N**-0.8 and N**-1; for indicator functions randomized nets guarantee only O(N**-(1/2 + 1/(2d))))` |
| 2854 | `e449fa5a` | `Row` | `Randomization` | `digital random shift (XOR with a fixed random word) or Owen scrambling gives unbiased estimators with an a posteriori standard error from m independent replicates (m = 8..32); Owen scrambling gives variance O(N**-3*(ln N)**(d-1)) for smooth integrands (gain of N**-1.5 in the error); never report the unrandomized QMC error as a confidence interval` |
| 2855 | `e2582de1` | `Row` | `Effective dimension and path construction` | `for Gaussian paths with n steps the standard (time-step) construction gives the first normal only 1/4 of Var W(1/2) while the Brownian-bridge construction W(1) = z_0, midpoints by conditioning gives 1/2 (verified: covariance min(t_i, t_j) reproduced to 0.0 for n = 8); PCA construction puts the largest eigenvalue first (optimal by variance explained); use bridge or PCA with QMC whenever d > 20` |
| 2856 | `1aca7a51` | `Row` | `Direction numbers and projections` | `the two-dimensional projections of Sobol points with the original direction numbers can be poor for higher index pairs: use Joe-Kuo numbers (optimized for the quality of two-dimensional projections) or weighted-discrepancy criteria when only a few dimension groups matter` |
| | | | **Rank-1 lattice rules with CBC construction** | |
| 2857 | `b7cc6449` | `Row` | `Rule and error criterion` | `Q(f) = (1/N)*sum_(k=0..N-1) f(frac(k*z/N)), N prime, f in the weighted Korobov space with smoothness alpha = 2 and weights gamma_j: shift-averaged worst-case error e**2(z) = -1 + (1/N)*sum_k prod_j (1 + gamma_j*2*pi**2*B_2(frac(k*z_j/N))), B_2(x) = x**2 - x + 1/6` |
| 2858 | `acfc932e` | `Row` | `CBC algorithm` | `choose z_1 = 1, then z_2 .. z_d one at a time minimizing e**2 over z_j in {1..N-1} with the previous components fixed; naive cost O(N**2*d), fast CBC (FFT of a circulant matrix, Nuyens-Cools) O(N*d*ln N); the resulting rule has e = O(N**(-1 + delta)) (rate alpha/2 for smoothness alpha) with a constant independent of d for product weights with sufficiently fast decay (Sloan-Wozniakowski)` |
| 2859 | `962c2d16` | `Row` | `Measured (d = 6, gamma_j = 1/j**2, f = prod(1 + 3*B_2(x_j)/j))` | `N = 127: z = (1, 98, 54, 22, 13, 46), worst-case e = 1.7e-1; N = 251: 1.0e-1; N = 509: 6.1e-2; N = 1021: z = (1, 374, 428, 453, 240, 251), e = 3.6e-2; actual errors: unshifted 1.8e-3, 7.0e-4, 2.0e-4, 7.3e-5; mean over 10 random shifts 1.9e-5, 1.8e-5, 1.3e-6, 6.4e-7; plain MC at N = 127, 509, 1021: 1.9e-2, 1.3e-2, 9.8e-3` |
| 2860 | `b6540788` | `Row` | `Reading the numbers` | `the proven worst-case e overestimates the actual error by 10**3 on this smooth integrand; the rate in the pre-asymptotic range is about N**-0.75 against the asymptotic N**-1` |
| 2861 | `be6d445c` | `Row` | `Periodization` | `lattice and trapezoid-type rules need periodic integrands: apply the tent transform phi(x) = 1 - abs(2*x - 1) (preserves the integral, rate N**-1 for alpha = 1 smoothness) or the polynomial/sine transforms x -> x**3*(10 - 15*x + 6*x**2) for smooth non-periodic f` |
| 2862 | `2725b112` | `Row` | `Embedded and extensible lattices` | `extensible lattice sequences (Hickernell-Hong-L'Ecuyer-Lemieux) provide nested point sets for N, 2N, 4N, ... with one generating vector; combine with a random shift to get an error estimate at each doubling` |
| 2863 | `61f80ebd` | `Row` | `Higher-order digital nets` | `Dick interlacing of Sobol nets achieves error O(N**-alpha*(ln N)**(alpha*d)) for alpha-smooth f with a modified construction; use when f has more than one derivative (textbook statement)` |
| | | | **Plain Monte Carlo variance reduction (measured)** | |
| 2864 | `2b6626f4` | `Row` | `Importance sampling for a rare event` | `P(Z > 4) = 3.167124e-5: shifted Gaussian proposal N(4, 1) with weight exp(-4*x + 8): N = 2e5 gives 3.1649e-5 with relative standard error 4.7e-3 against plain MC 3.0e-5 with relative error about 0.4 (sqrt(1/(N*p))); gain in variance about 7000` |
| 2865 | `446c558b` | `Row` | `Optimal shift` | `relative standard error for shifts mu = 2, 3, 4, 5 at N = 1e5: 2.3e-2, 9.7e-3, 6.7e-3, 8.4e-3: minimum near the threshold (exponential tilting with mu = threshold, the cross-entropy optimum for the Gaussian family is mu = E[Z given Z > 4] = 4.22)` |
| 2866 | `1deb4303` | `Row` | `Self-normalized importance weights and effective sample size` | `I ~ sum w_i*f(x_i)/sum w_i with w = p/q known up to a constant: bias O(1/N), variance reduced when w is bounded; effective sample size N_eff = (sum w_i)**2/sum w_i**2 and the estimator is unusable when N_eff < 30` |
| 2867 | `05126f3e` | `Row` | `Defensive mixture` | `q = (1 - epsilon)*q_0 + epsilon*p guarantees w <= 1/epsilon and a finite variance even when the tails of q_0 are lighter than p` |
| 2868 | `5d4e8ee7` | `Row` | `Antithetic and control variates` | `I = int_0^1 e**x dx with N = 4000: standard deviation of the estimator 7.8e-3 (plain), 1.5e-3 (antithetic u, 1 - u), 1.1e-3 (control variate g(u) = u with the estimated coefficient c = Cov(f, g)/Var(g)); variance gains 27x (antithetic) and 50x (control variate); the antithetic gain at equal evaluation count is 1/(1 + rho) with rho = Corr(f(U), f(1 - U)) = -0.968 for e**u, predicted 31` |
| 2869 | `ce0e2ab9` | `Row` | `Stratification with Neyman allocation` | `strata of probability p_k with within-stratum standard deviations sigma_k: allocate n_k proportional to p_k*sigma_k; variance (sum p_k*sigma_k)**2/N, never above the plain MC variance` |
| 2870 | `40d9b422` | `Row` | `Sample size from a pilot run` | `N = (z_(1 - alpha/2)*sigma_hat/epsilon)**2 from a pilot of 1000 samples; the cost to halve the error is 4x for MC, 2x for QMC (smooth), constant for the lattice at the next prime` |
| 2871 | `6a621f46` | `Row` | `Multilevel Monte Carlo estimator` | `E[P_L] = E[P_0] + sum_(l=1..L) E[P_l - P_(l-1)] with coupled fine and coarse samples (same Brownian increments); Euler discretization of dS = S*(0.05 dt + 0.2 dW), payoff max(S_T - 1, 0): V_l = var(P_l - P_(l-1)) = 1.8e-2 (l = 0), 2.7e-4, 1.4e-4, 7.3e-5, 4.0e-5, 2.0e-5, 1.0e-5 (l = 1..6): halves per level (beta = 1) while the cost doubles (gamma = 1)` |
| 2872 | `1f355cbf` | `Row` | `MLMC complexity theorem (Giles)` | `with E[P_l - P] = O(2**(-alpha*l)), V_l = O(2**(-beta*l)), cost C_l = O(2**(gamma*l)), alpha >= min(beta, gamma)/2: total cost O(eps**-2) if beta > gamma, O(eps**-2*(ln eps)**2) if beta = gamma (this example, plain MC would cost O(eps**-3)), O(eps**(-2 - (gamma - beta)/alpha)) if beta < gamma` |
| 2873 | `2fe8e320` | `Row` | `Optimal level samples` | `N_l = ceil(2*eps**-2*sqrt(V_l/C_l)*sum_k sqrt(V_k*C_k)): estimated from 100 pilot samples per level; bias controlled by the weak-error extrapolation to choose L: stop when abs(mean(P_L - P_(L-1))) < eps/sqrt(2)*(2**alpha - 1)` |
| 2874 | `04e4f6f1` | `Row` | `Multilevel QMC and quasi-MLMC` | `replace the plain samples at each level by randomized Sobol or lattice points: when the level differences are smooth the cost exponent improves from eps**-2 toward eps**-1 (Giles-Waterhouse)` |
| | | | **Gaussian probabilities and normal-orthant integrals** | |
| 2875 | `cf1b77b1` | `Row` | `Genz transformation (separation of variables)` | `P(a < X < b) for X ~ N(0, Sigma) with the Cholesky factor L: x_i = L_ii*Phi**-1(w_i*(e_i - d_i) + d_i) sequentially, the integrand f(w) = prod (e_i - d_i) on the unit cube of dimension n - 1; apply a (randomized) QMC rule and variable reordering (smallest probability interval first)` |
| 2876 | `fc6cc5b4` | `Row` | `Orthant probability measured` | `equicorrelated trivariate orthant probability rho = 0.5 (exact 1/4): single-replicate absolute errors for N = 100, 400, 1600: Richtmyer-lattice QMC 2.8e-4, 4.3e-4, 8.3e-5; plain MC 6.6e-3, 2.0e-3, 9.4e-5 (the QMC advantage is visible at small N and needs replicates to measure)` |
| 2877 | `d8abb501` | `Row` | `Reordering and early exits` | `sort variables by increasing conditional probability (Gibson-Glasbey-Elston) so the first integration variable carries the largest variance; Genz-Bretz also uses the rank-1 lattice with a random shift and error estimate by replicates` |
| 2878 | `1fd5d933` | `Row` | `Seed and reproducibility rule` | `every Monte Carlo or randomized-QMC result is stamped with its seed, generator and number of replicates; counter-based generators (Philox, Threefry) give independent streams per task without sequence overlap` |


#### P08.C09 Fallback Periodic, Euler-Maclaurin and Endpoint-Corrected Rules, Series Integration and Convolution Quadrature (checked in pure Python)  (leaves 2879..2896, 18 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Trapezoid in its optimal regime** | |
| 2879 | `9f3aed03` | `Row` | `Geometric convergence on periodic analytic integrands` | `int_0^(2*pi) e**(cos x) dx = 2*pi*I_0(1) = 7.95492652: errors 3.4e-2, 2.8e-4, 1.3e-6, 3.5e-9, 6.5e-12, 0 for n = 4, 6, 8, 10, 12, 16 (about 3 digits per 2 nodes); e**(10*cos x): 2.1e-5 at n = 16 then 7e-16 at n = 32: n must exceed the effective bandwidth (about 10 + a few)` |
| 2880 | `2d432ab0` | `Row` | `Ellipse perimeter as a diagnostic` | `periodic integrand sqrt(4*sin(t)**2 + cos(t)**2) over [0, 2*pi] (perimeter 9.688448220547675): trapezoid errors 8.8e-3, 3.6e-5, 1.9e-9, 0 for n = 8, 16, 32, 64: geometric with ratio rho**-n, rho set by the complex singularities where 4*sin**2 + cos**2 = 0` |
| 2881 | `81ae7292` | `Row` | `Non-smooth periodic integrand` | `abs(sin t) over a period (exact 4): errors 2.1e-1, 5.2e-2, 1.3e-2, 3.2e-3, 8.0e-4 for n = 8..128 (order n**-2): the kinks at the zeros must coincide with nodes or be split` |
| 2882 | `7c5a8cf3` | `Row` | `Rule` | `for periodic or whole-line analytic integrands the trapezoid rule is optimal (error exp(-2*pi*d/h)) and positive-weight; do not use Simpson (weights 4/3, 2/3 destroy the geometric convergence: order stays 4) or Gauss there` |
| | | | **Euler-Maclaurin corrections** | |
| 2883 | `59bd6e29` | `Row` | `Endpoint-corrected trapezoid with exact derivatives` | `T_h - h**2/12*(f'(b) - f'(a)) + h**4/720*(f'''(b) - f'''(a)) - ...: f = exp(sin x) on [0, 2]: errors 2.65e-3 (T), 1.25e-6 (one correction), 2.1e-9 (two corrections) at n = 16 with measured orders 2.00, 4.00, 6.00 over n = 16, 32, 64` |
| 2884 | `5b2c47d0` | `Row` | `Gregory rule (derivative-free endpoint correction)` | `T_h + h*sum_(j=1..k) c_j*(nabla**j f_n + (-1)**j*Delta**j f_0), c = (-1/12, -1/24, -19/720, -3/160, -863/60480): measured errors on exp(sin x) over [0, 2], n = 16, 32, 64: k = 0: 2.65e-3, 6.6e-4, 1.65e-4 (order 2.00); k = 1: 8.1e-5, 9.3e-6, 1.1e-6 (3.1); k = 2: 2.2e-5, 1.4e-6, 9.1e-8 (3.95); k = 3: 2.1e-6, 4.7e-8, 1.2e-9 (5.4); k = 4: 5.1e-7, 1.2e-8, 2.1e-10 (5.4 to 5.8)` |
| 2885 | `a4541493` | `Row` | `Gregory use` | `for tabulated data on a uniform grid with no derivative information: order about min(k + 2, 6) in practice, cost k end differences; the correction weights have mixed sign and grow with k (use k <= 4)` |
| 2886 | `609ca246` | `Row` | `Euler-Maclaurin tail of a series` | `sum_(k=N..inf) 1/k**2 = 1/N + 1/(2*N**2) + sum_j B_(2j)/N**(2j+1): with N = 10 errors in zeta(2): 1.7e-4 (two terms), 3.3e-7, 2.3e-9, 3.3e-11, 7.3e-13 (adding B_2 .. B_8 terms)` |
| 2887 | `cfefd777` | `Row` | `Navot expansion for endpoint singularities` | `for f = x**a*g(x) the trapezoid error expands in powers h**(a + k + 1) with coefficients zeta(-a - k)*g^(k)(0)/k!: a = 1/2: leading coefficient zeta(-1/2) = -0.207886 (measured -0.1975, -0.2027, -0.2053 at n = 16, 64, 256); Richardson must eliminate the exponents h**1.5, h**2, h**2.5 ... in turn (see Richardson with the correct exponent)` |
| | | | **Series and termwise integration** | |
| 2888 | `15885ca9` | `Row` | `Termwise integration conditions` | `int sum f_k = sum int f_k holds if the series converges uniformly on [a, b], or if sum int abs(f_k) < infinity (Fubini-Tonelli), or by monotone convergence for f_k >= 0; failing that, use a power series within the radius of convergence only` |
| 2889 | `606279cb` | `Row` | `Alternating series tail bound` | `for monotone decreasing terms the error is below the first omitted term: Si(1) = int_0^1 sin(x)/x dx = sum (-1)**k/((2k+1)*(2k+1)!) = 0.946083070367183: after 1..6 terms the error 5.39e-2, 1.64e-3, 2.80e-5, 3.04e-7, 2.27e-9, 1.23e-11 is bracketed by the next terms 5.56e-2, 1.67e-3, 2.83e-5, 3.06e-7, 2.28e-9, 1.24e-11 (bound sharp to 1%)` |
| 2890 | `228ea7a4` | `Row` | `Sophomore series` | `int_0^1 x**x dx = sum_(n>=1) (-1)**(n+1)*n**-n = 0.7834305107121: 11 terms give 1.1e-13, the next term 1.1e-13 is the bound` |
| 2891 | `e6c50f00` | `Row` | `Series versus quadrature crossover` | `termwise Taylor integration costs one flop per term but needs radius of convergence above the interval half-length; the number of terms needed grows like ln(1/tol)/ln(R/h_int) and diverges as the interval half-length h_int approaches the radius R: then subdivide (re-expand at the panel centres) or switch to Gauss` |
| 2892 | `0e1193f1` | `Row` | `Asymptotic series integration` | `termwise integration of an asymptotic (divergent) series is valid to the optimal truncation only (smallest term index about the large parameter): e**w*E_1(w) = int_0^inf e**(-w*t)/(1 + t) dt with w = 10 (value 0.0915633339): terms (-1)**k*k!/w**(k+1) are smallest at k = 9 and the truncation error 1.8e-5 is below that term 3.6e-5` |
| 2893 | `e2d9664e` | `Row` | `Stirling-corrected Laplace method` | `Gamma(n + 1) = sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12*n) + 1/(288*n**2) + ...): relative error of the leading term 1.65e-2, 8.3e-3, 4.2e-3 at n = 5, 10, 20 (equal to 1/(12*n)); with the first correction 1.2e-4, 3.2e-5, 8.3e-6; with both 2.1e-5, 2.7e-6, 3.4e-7: Laplace-method accuracy by adding order terms (series in 1/n)` |
| | | | **Convolution quadrature and fractional integrals** | |
| 2894 | `88255592` | `Row` | `Lubich convolution quadrature` | `(I**alpha f)(t_n) = h**alpha*sum_(j=0..n) omega_(n-j)*f(t_j) with omega_k the Taylor coefficients of (delta(zeta))**(-alpha), delta the generating polynomial of a stable linear multistep method (delta = 1 - zeta backward Euler order 1; delta = 3/2 - 2*zeta + zeta**2/2 BDF2 order 2); coefficients by the recurrence k*d_0*g_k = sum_(j=1..min(k,2)) (-alpha*j - (k - j))*d_j*g_(k-j)` |
| 2895 | `00a862e0` | `Row` | `Measured orders` | `I**(1/2) t at t = 1 (exact 1/Gamma(5/2) = 0.752253): BDF2 CQ errors 1.9e-4, 4.7e-5, 1.2e-5, 2.9e-6 for h = 1/16..1/128 (order 2.0), backward Euler 1.75e-2, 8.8e-3, 4.4e-3, 2.2e-3 (order 1.0); for f(t) = 1 (f(0) not zero) BDF2 drops to order 1: 1.7e-2, 8.8e-3, 4.4e-3, 2.2e-3 against exact 1/Gamma(3/2) = 1.128379: correction terms t**(alpha-1) must be added for non-vanishing f(0) (Lubich starting weights)` |
| 2896 | `ba1c5c94` | `Row` | `Use` | `Volterra convolution integral equations with weakly singular kernels (fractional derivatives, memory kernels): cost O(N**2) direct, O(N log**2 N) by the fast FFT-based CQ (Hairer-Lubich-Schlichtmann)` |


#### P08.C10 Fallback Tabulated, Noisy and Black-Box Integrands - Irregular Grids, Spline, Bayesian and Kernel Quadrature (checked in pure Python)  (leaves 2897..2916, 20 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Irregular-grid rules** | |
| 2897 | `50b8dd01` | `Row` | `Three-point non-uniform Simpson` | `on [x_0, x_2] with h_0 = x_1 - x_0, h_1 = x_2 - x_1: (h_0 + h_1)/6*((2 - h_1/h_0)*f_0 + (h_0 + h_1)**2/(h_0*h_1)*f_1 + (2 - h_0/h_1)*f_2); exact for degree 2 (errors 1e-16 through x**2, 5.5e-2 at x**3 on [0, 1.1] with the middle node at 0.3)` |
| 2898 | `89761fcc` | `Row` | `Measured on random grids` | `f = exp(sin(2x)) on [0, 2], uniform random nodes, mean of 30 grids: trapezoid 2.0e-2, 4.0e-3, 1.2e-3, 2.8e-4, 5.0e-5 and non-uniform Simpson 5.6e-3, 8.4e-4, 1.2e-4, 1.4e-5, 1.1e-6 for n = 20, 40, 80, 160, 320 (trapezoid order 2, Simpson order about 3 because of the largest gap, uniform grids give 4)` |
| 2899 | `9b97e949` | `Row` | `Cubic Hermite (derivative-corrected) trapezoid` | `sum_i h_i*(f_i + f_(i+1))/2 - h_i**2/12*(f'_(i+1) - f'_i): local error O(h**5), global O(h**4) when derivatives are supplied; with derivatives estimated by finite differences the correction is only as accurate as the difference formula (use order-4 stencils or the Gregory rule instead)` |
| 2900 | `91454a3c` | `Row` | `Gaps and outliers` | `local irregularity (a gap larger than 5 median spacings) dominates the error: report the per-interval contribution h_i**3*abs(f'') estimate to find where more samples are needed` |
| 2901 | `98e89c9e` | `Row` | `Cubic spline integration` | `integrate the not-a-knot or complete cubic spline interpolant exactly panel by panel: sum h_i*(f_i + f_(i+1))/2 - h_i**3*(M_i + M_(i+1))/24 with M_i the spline second derivatives (solved by a tridiagonal system, O(n)); global error O(h**4) on smooth data and the spline end conditions affect only the end panels` |
| 2902 | `28a177a9` | `Row` | `Monotone interpolants (PCHIP, Akima)` | `integrate the shape-preserving cubic exactly: preserves monotonicity and positivity and avoids spline overshoot on sharp transitions; the order is reduced at local extrema where the slope is set to zero` |
| 2903 | `6c008338` | `Row` | `Smoothing splines and noisy data` | `Reinsch penalized spline with the smoothing parameter chosen by generalized cross-validation, then integrate the fitted spline exactly: trades noise variance against smoothing bias` |
| | | | **Noise propagation** | |
| 2904 | `d0f85675` | `Row` | `Variance of a quadrature sum` | `for independent noise of standard deviation sigma on every sample the integral has variance sigma**2*sum w_i**2: trapezoid on n panels h = (b - a)/n gives std sigma*h*sqrt(n - 1/2) (measured 6.1e-2, 2.0e-2, 6.5e-3 against 6.2e-2, 2.0e-2, 6.3e-3 for sigma = 0.1, n = 10, 100, 1000): decays like n**(-1/2): noise is averaged, not amplified, by positive-weight rules` |
| 2905 | `b50145b0` | `Row` | `Rules with negative weights` | `variance sigma**2*sum w_i**2 grows with the weight magnitudes: closed Newton-Cotes n = 20 has sum abs(w) = 1088 so one noisy sample dominates: use only positive-weight rules on noisy data` |
| 2906 | `93669d2b` | `Row` | `Numerical differentiation counterpart` | `integration smooths noise, differentiation amplifies it by 1/h: integrate rather than differentiate whenever the target quantity allows it (cumulative integrals, weak formulations)` |
| | | | **Bayesian and kernel quadrature** | |
| 2907 | `9efd0da7` | `Row` | `Bayesian quadrature estimate` | `Gaussian-process prior with kernel k: I_hat = z**T*K**-1*f(x), z_i = int k(x, x_i) dmu(x) (the kernel mean), variance int int k dmu dmu - z**T*K**-1*z; the weights w = K**-1*z are the optimal worst-case weights in the RKHS; cost O(n**3) for the solve, kernel mean closed-form for Gaussian kernels with uniform or Gaussian measure` |
| 2908 | `e5fef00d` | `Row` | `Kernel mean for the Gaussian kernel, uniform measure on [0, 1]` | `z_i = l*sqrt(pi/2)*(erf((1 - x_i)/(l*sqrt(2))) + erf(x_i/(l*sqrt(2)))) for k(x, y) = exp(-(x - y)**2/(2*l**2))` |
| 2909 | `9f33413d` | `Row` | `Gaussian-kernel BQ measured` | `f = exp(x)*sin(3x) on [0, 1] (exact (e*(sin 3 - 3*cos 3) + 3)/10), midpoint nodes, l = 0.3: n = 4, 6, 8, 10 errors 1.5e-2, 3.3e-3, 5.6e-4, 7.5e-5 (weights positive, sum of absolute weights 0.99-1.00); n = 12: 8.1e-6 at l = 0.3, 1.1e-3 at l = 0.1, 1.5e-1 at l = 0.03 (lengthscale below the node spacing 1/12: the posterior collapses to zero away from nodes)` |
| 2910 | `b9143d07` | `Row` | `Instability for large lengthscale` | `n = 12, l = 1.0: error 2.9e-7 but sum abs(w) = 9.0; l = 3.0: error 1.2e-5 and sum abs(w) = 14: the kernel matrix is numerically singular and weights oscillate; a nugget 1e-10 restores sum abs(w) = 1.00 at the price of a larger error (4.1e-6, 4.1e-5)` |
| 2911 | `9d78301d` | `Row` | `Hyperparameters` | `set the lengthscale by maximizing the marginal likelihood on the pilot samples (or cross-validation), and normalize f to zero mean and unit variance; the posterior variance is only meaningful when the model fits` |
| 2912 | `1ef792c7` | `Row` | `Kernel herding and sequential Bayesian quadrature` | `choose the next point x_(n+1) = argmax of the (weighted) kernel-mean embedding discrepancy, which gives error O(1/n) in finite-dimensional RKHS and O(n**-1/2) in general; sequential BQ picks the point that reduces the posterior variance of I most per evaluation` |
| 2913 | `981ac6cd` | `Row` | `Stein control functionals and Stein kernels` | `with a Stein-operator kernel the kernel mean is zero (no integration over mu needed): exact quadrature for a density known up to a constant using only samples and score evaluations (Oates-Girolami-Chopin); use when the measure is a posterior` |
| 2914 | `51c29692` | `Row` | `Nystrom and low-rank BQ for large n` | `replace K by a rank-m approximation (m = 100..1000 pivots) to reduce the O(n**3) cost to O(n*m**2); the variance bound is only upper (conservative)` |
| 2915 | `832053b7` | `Row` | `When BQ wins` | `expensive integrands, budget of order 100 evaluations, smooth integrand with known length scale, or noise present: BQ is beaten by Gauss and QMC when evaluations are cheap (they do not pay O(n**3))` |
| 2916 | `97692a8a` | `Row` | `Black-box integrands with discrete outputs` | `integrand available only through a simulator: use QMC with a randomized shift if the dependence on the random inputs is continuous, plain or importance-sampled MC if not; stamp the seed` |


#### P08.C11 Fallback Symbolic Extensions - Special-Function Reduction, Mellin-Barnes, Meijer G, Risch Decisions and Certified Enclosures (checked in pure Python)  (leaves 2917..2949, 33 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Elliptic reduction with Carlson symmetric forms** | |
| 2917 | `42158792` | `Row` | `Carlson forms definitions` | `R_F(x, y, z) = (1/2)*int_0^inf dt/sqrt((t + x)*(t + y)*(t + z)); R_D(x, y, z) = (3/2)*int_0^inf dt/((t + z)**(3/2)*sqrt((t + x)*(t + y))); R_J(x, y, z, p) and R_C(x, y) are the other two kernels; every integral of a rational function of x and the square root of a cubic or quartic reduces to R_F, R_D, R_J, R_C (no Legendre normal form or modulus transformation needed)` |
| 2918 | `b5832e30` | `Row` | `Duplication algorithm` | `x, y, z <- (x + lam)/4, (y + lam)/4, (z + lam)/4 with lam = sqrt(x*y) + sqrt(y*z) + sqrt(z*x), until X = 1 - x/mu, Y, Z (mu the mean) are below (tol)**(1/6); then R_F = (1 - E2/10 + E3/14 + E2**2/24 - 3*E2*E3/44)/sqrt(mu) with E2 = X*Y - Z**2, E3 = X*Y*Z (X + Y + Z = 0): the arguments approach their mean by a factor 4 each iteration (linear, ratio 1/4) and the series truncation error is O(max(abs X)**6)` |
| 2919 | `a8a480c4` | `Row` | `Carlson K(m) measured` | `K(m) = R_F(0, 1 - m, 1): m = 0.5, 0.9, 0.99, 0.999999 give 1.854074677301372, 2.578092113348173, 3.695637362989875, 8.294051463601063 in 5, 6, 6, 7 iterations (AGM pi/(2*AGM(1, sqrt(1 - m))) agrees to 2e-15; Gauss quadrature of the defining integral 1.8540746773013719); near m = 1 K ~ ln(4/sqrt(1 - m)) = 8.29405 for m = 1 - 1e-6` |
| 2920 | `4ec7ee27` | `Row` | `Complete E and R_D` | `E(m) = R_F(0, 1 - m, 1) - (m/3)*R_D(0, 1 - m, 1): m = 0.5 gives 1.3506438810476757 (reference 1.350643881047675); R_D(0.2, 0.7, 0.5) = 3.239852176 by duplication against 3.239852178 by 400-point Gauss quadrature (the quadrature is limited by the algebraic tail)` |
| 2921 | `98da418b` | `Row` | `AGM and Landen alternatives` | `AGM gives K and the arc length of an ellipse in about 5 iterations for double precision (quadratic convergence); Landen/Gauss transformations descending or ascending the modulus; use the Carlson forms for incomplete integrals and complex arguments (no branch problems for positive reals)` |
| 2922 | `44dd22f9` | `Row` | `Reduction of hyperelliptic and higher genus` | `integrals on a curve of genus g > 1 do not reduce to elliptic integrals in general (Abel): evaluate by contour integrals of the holomorphic differentials with the period matrix by Gauss rules on well-chosen paths (Riemann surfaces numerics)` |
| | | | **Hypergeometric and Meijer G representations** | |
| 2923 | `37baa2f4` | `Row` | `Euler integral for 2F1` | `2F1(a, b; c; z) = Gamma(c)/(Gamma(b)*Gamma(c - b))*int_0^1 t**(b-1)*(1 - t)**(c-b-1)*(1 - z*t)**(-a) dt for Re c > Re b > 0, z not in [1, inf): a = 1/2, b = 1, c = 5/2, z = 0.7: quadrature 0.808794 and beta times series 0.808793 (agree to the quadrature limit 1e-6 caused by the (1 - t)**(1/2) endpoint; Gauss-Jacobi removes it)` |
| 2924 | `fbb6d61c` | `Row` | `Matching an integrand to a hypergeometric` | `an integral int t**(b-1)*(1 - t)**(c-b-1)*(1 - z*t)**(-a) dt over [0, 1] is B(b, c - b)*2F1(a, b; c; z); powers of linear factors over a finite interval map to Euler's integral by an affine change of variable: the reduction replaces numerical quadrature by the series, evaluated by the convergence regions z in [-1, 1) (series), z -> 1 - z, 1/z, z/(z - 1) transformations otherwise` |
| 2925 | `d37fa4d1` | `Row` | `Meijer G definition` | `G^(m,n)_(p,q)(x\| a; b) = (1/(2*pi*i))*int_L prod_(j=1..m) Gamma(b_j - s)*prod_(j=1..n) Gamma(1 - a_j + s)/(prod_(j=m+1..q) Gamma(1 - b_j + s)*prod_(j=n+1..p) Gamma(a_j - s)) x**s ds; examples e**-x = G^(1,0)_(0,1)(x\| ; 0), (1 + x)**-a = (1/Gamma(a))*G^(1,1)_(1,1)(x\| 1 - a; 0), sin x = sqrt(pi)*G^(1,0)_(0,2)(x**2/4\| ; 1/2, 0)` |
| 2926 | `88ad03a2` | `Row` | `Numerical evaluation of Meijer G by the Mellin-Barnes line` | `trapezoid on the vertical line s = c + i*t with h = 0.02, T = 40: e**-x = (1/(2*pi*i))*int Gamma(s)*x**(-s) ds gives errors 2.2e-16, 5.0e-16, 1.5e-16 for x = 0.5, 1, 3 (line Re s = 1): the integrand decays like exp(-delta*pi*abs(t)) with delta = m + n - (p + q)/2 (delta = 1/2 here), so the line is truncated at T = ln(1/tol)/(delta*pi) and the trapezoid converges geometrically in 1/h; complex gamma by the Lanczos formula (g = 7, 9 coefficients)` |
| 2927 | `c95c598a` | `Row` | `Mellin Parseval` | `int_0^inf f(x)*g(x) dx = (1/(2*pi*i))*int F(s)*G(1 - s) ds: f = e**-x, g = 1/(1 + x), F = Gamma(s), G(1 - s) = pi/sin(pi*s) on Re s = 1/2 gives 0.5963473623231933 (exact e*E_1(1) = 0.596347362323194): the integral of a product turns into a single line integral of known gamma functions` |
| 2928 | `9a740ef6` | `Row` | `Mellin convolution` | `h(z) = int_0^inf f(x)*g(z/x) dx/x has Mellin transform F(s)*G(s): evaluate by the product of two table transforms and one numerical inverse (Meijer G or the line integral above)` |
| 2929 | `adb1e9ca` | `Row` | `Slater's theorem` | `closing the contour on the poles of Gamma(b_j - s) gives G as a sum of generalized hypergeometric series sum_j (residue series): valid when the series converge (abs(x) < 1 for p = q or all x for p < q); gives exact series for the fallback value` |
| 2930 | `a7a2aa86` | `Row` | `Fox H function` | `the same with arbitrary positive powers A_j, B_j in the gamma arguments: arises for products of power-law kernels with different exponents; evaluate by the Mellin-Barnes line with the same trapezoid, and by residue series when A_j = B_j = 1` |
| | | | **Differentiation under the integral and parameter integrals** | |
| 2931 | `f3de89ac` | `Row` | `Feynman trick (checked)` | `I(a) = int_0^1 (x**a - 1)/ln x dx; dI/da = int x**a dx = 1/(1 + a), so I(a) = ln(1 + a): Gauss quadrature at a = 1 gives 0.69314728 against ln 2 = 0.69314718 (1e-7 from the log endpoint) and the finite-difference derivative 0.5000000004 against the quadrature of the derivative integrand 0.5` |
| 2932 | `08550ccc` | `Row` | `Leibniz rule with variable limits` | `d/dt int_(a(t))^(b(t)) f(x, t) dx = f(b, t)*b' - f(a, t)*a' + int partial_t f dx: F(t) = int_0^(t**2) sin(x*t)/x dx at t = 1.3: formula 1.86982676837 against central difference 1.86982676762` |
| 2933 | `957a2ef0` | `Row` | `Validity condition` | `differentiation under the integral requires partial_t f continuous and dominated by an integrable g(x) uniformly in t (dominated convergence); failure example: F(t) = int_0^inf (1/t)*exp(-x/t) dx = 1 for t > 0 while f(x, t) -> 0 pointwise as t -> 0+ (F(1e-3) = 1.000): the limit and the integral cannot be interchanged` |
| 2934 | `68aedb97` | `Row` | `Differentiating a quadrature` | `for fixed nodes the derivative of the rule equals the rule applied to the derivative integrand (the operations commute); for rules whose nodes depend on the parameter (double-exponential with a parameter-dependent scale, adaptive subdivision) differentiate the integrand and re-run the rule, never differentiate through the adaptive decisions` |
| 2935 | `bcca21d9` | `Row` | `Holonomic integrals (creative telescoping)` | `I(t) = int F(x, t) dx with F holonomic satisfies a linear ODE in t with polynomial coefficients (Zeilberger-Almkvist algorithm, Chyzak): the ODE plus initial values give I(t) by series or rigorous numerical analytic continuation (Mezzarobba) to thousands of digits` |
| 2936 | `a7d5c951` | `Row` | `Asymptotic parameter regimes` | `large parameter: Laplace/stationary phase/Watson; small parameter: Taylor in the parameter inside the integral (regular) or matched splitting at the boundary-layer scale (singular); double expansions by a Mellin-Barnes split of the integrand` |
| | | | **Decision statements for elementary integrals** | |
| 2937 | `bed1cf59` | `Row` | `Liouville criterion for exponential amplitudes` | `if f in a differential field K has an elementary antiderivative then f = v_0' + sum c_i*v_i'/v_i with v_i in K (constants c_i): the necessary and sufficient form for elementary integrability; for f = r(x)*e**g(x) with r, g rational: the integral is elementary iff the Risch equation y' + g'*y = r has a rational solution y (then the integral equals y*e**g)` |
| 2938 | `03227f41` | `Row` | `Verified example` | `(1 + 2*x**2)*e**(x**2): y = x solves y' + 2*x*y = 1 + 2*x**2, integral x*e**(x**2) (quadrature on [0, 1.2] 5.064834980396 against 1.2*e**1.44 = 5.064834980396); for e**(x**2) alone y' + 2*x*y = 1 has no rational solution (degree argument: a polynomial solution of degree k gives left side of degree k + 1 > 0) so the integral is non-elementary (erfi)` |
| 2939 | `0fac3775` | `Row` | `Hermite reduction and Rothstein-Trager` | `rational f = A/B: Hermite reduction splits int A/B = P/Q + int C/D with D squarefree; Rothstein-Trager gives the logarithmic part as sum over the roots of R(z) = resultant_x(C - z*D', D): int 1/(x**2 - 2) = (1/(2*sqrt(2)))*ln abs((x - sqrt 2)/(x + sqrt 2)), 0.15634507541 by quadrature on [3, 5] against 0.15634507541 closed form; Hermite check int_0^2 1/(x**2 + 1)**2 = [x/(2*(x**2 + 1)) + atan(x)/2] = 0.75357435890 (both)` |
| 2940 | `ebf3ce16` | `Row` | `Lazard-Rioboo-Trager subresultant form` | `avoid algebraic number fields by computing the subresultant chain: the log terms are expressed with factors of the squarefree resultant and gcds from the subresultants: smaller coefficient swell than the naive splitting field` |
| 2941 | `f5f38300` | `Row` | `Risch algorithm structure` | `transcendental tower: integrate by recursion on the top generator (logarithmic: polynomial part and Liouville log terms; exponential: Risch differential equation y' + f*y = g with degree bounds); algebraic extensions: Trager/Bronstein with divisor torsion test; decision is complete for elementary functions (integral exists in finite terms or proof of none)` |
| 2942 | `4cdc43a2` | `Row` | `Risch-Norman and parallel Risch heuristics` | `ansatz with unknown coefficients for the polynomial/log/exp structure and linear algebra over the constants: finds elementary antiderivatives fast but never proves non-elementarity; use as the fast path before the full decision procedure` |
| 2943 | `f831b8ad` | `Row` | `Non-elementary special-function reductions` | `the standard outputs of the non-elementary decision: erf/erfi (e**(+-x**2)), Si/Ci (sin x/x, cos x/x), Ei/li (e**x/x, 1/ln x), Fresnel (e**(i*x**2)), incomplete gamma (x**a*e**-x), incomplete beta, polylogarithms (ln(1 - x)/x), elliptic integrals (algebraic with a cubic or quartic), x**x and x**(1/x) (no closed form, series sum (-1)**(n+1)*n**-n)` |
| | | | **Validated numerics** | |
| 2944 | `ee2f57c8` | `Row` | `Taylor-model enclosure of an integral` | `e**(-x**2) = sum (-1)**k*x**(2k)/k! integrated exactly on [0, 1] with a remainder bound: [lower, upper] = sum_(k<=N) (-1)**k/(k!*(2k+1)) +- 1/((N+1)!*(2N+3)): widths 9.3e-3, 2.6e-5, 2.6e-8, 1.2e-11 for N = 3, 6, 9, 12, each interval containing int_0^1 e**(-x**2) = 0.746824132812427 (rational arithmetic, no rounding)` |
| 2945 | `7766f076` | `Row` | `Monotone interval Riemann sum` | `for monotone f: h*sum f(x_(i+1)) <= I <= h*sum f(x_i): width h*abs(f(a) - f(b)): 6.32e-2, 6.32e-3, 6.32e-4 for n = 10, 100, 1000 on e**(-x**2): first order only: use only as a last-resort certificate` |
| 2946 | `06b7a79e` | `Row` | `Gauss error bound (Peano-Davis)` | `n-point Gauss on [-1, 1]: abs(error) <= 2**(2n+1)*(n!)**4/((2n + 1)*((2n)!)**3)*max abs(f**(2n)) with the 2n-th derivative enclosed by automatic differentiation on intervals: f = e**x, n = 5: bound 2.2e-9, actual 8.3e-10 (ratio 2.7); rigorous when the derivative enclosure and the arithmetic are outward-rounded` |
| 2947 | `0b668e8a` | `Row` | `Bernstein-ellipse bound` | `f analytic and bounded by M on the ellipse E_rho: abs(I - G_n) <= 64*M/(15*(rho**2 - 1)*rho**(2n)) for Gauss (Trefethen, ATAP Theorem 19.3): the basis of rigorous adaptive Gauss-Legendre in ball arithmetic (Petras; Johansson): choose n and the subdivision from rho and M, with the integrand evaluated in ball arithmetic` |
| 2948 | `794b5553` | `Row` | `Dependency problem` | `the natural interval extension of x - x on [0, 1] is [-1, 1]: interval quadrature of a sum with repeated variables overestimates; Taylor models (Makino-Berz) and affine arithmetic cancel the first-order dependency; Lohner QR wrapping control matters for ODE-based enclosures` |
| 2949 | `a6238700` | `Row` | `Rigorous floating-point` | to certify a floating-point result use directed rounding on every operation (or ball arithmetic Arb), not the two-method comparison: two agreeing methods remain a numerical stamp (`Quadrature`, err_is_rigorous = 0) |


#### P08.C12 Fallback Contour, Surface and Integral-Equation Evaluation (checked in pure Python)  (leaves 2950..2968, 19 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Numerical contour integrals** | |
| 2950 | `588567f9` | `Row` | `Trapezoid on a circle` | `(1/(2*pi*i))*oint g(z) dz over abs(z - c) = R with g analytic in an annulus: error O(rho**-N) with rho the ratio of the nearest singularities across the circle; zero-counting integral N(g) = (1/(2*pi*i))*oint g'/g dz for g = (z - 0.3 - 0.2i)(z + 0.4 - 0.1i)(z - 0.1 + 0.5i)(z - 2.5), R = 1: errors 3.7e-3, 2.2e-5, 4.4e-10, 8.9e-16 for N = 8, 16, 32, 64 (rate 0.51**N set by the root nearest the circle); round to the nearest integer once the error is below 0.1` |
| 2951 | `258f2bdd` | `Row` | `Root recovery from contour moments` | `s_k = (1/(2*pi*i))*oint z**k*g'(z)/g(z) dz = sum of z_j**k over the roots inside (k = 0, 1, 2, 3 with N = 64): Newton identities e_1 = s_1, e_2 = (e_1*s_1 - s_2)/2, e_3 = (e_2*s_1 - e_1*s_2 + s_3)/3 give the polynomial whose roots (Durand-Kerner, 60 iterations) agree with the true roots to 1e-12; for m roots the first m moments suffice, for multiple roots use the Hankel-pencil (Kravanja-Van Barel) or Beyn contour eigen-solver (see Fallback eigenproblem methods)` |
| 2952 | `4400fdef` | `Row` | `Contour derivatives (Cauchy)` | `f**(n)(0) = n!/(2*pi*i)*oint f(z)/z**(n+1) dz = n!/N*sum_j f(z_j)/z_j**n with N nodes: needs N > n (aliasing otherwise: n = 10, N = 8 error 1.8e6); e**z, n = 10, R = 1: errors 9.3e-11 (N = 16) and 1.4e-9 (N = 32) from roundoff n!*eps*max abs f/R**n` |
| 2953 | `7df5c29d` | `Row` | `Radius selection for Cauchy derivatives` | `roundoff amplification n!*max_(abs z = R) abs f/R**n: for f = e**z the bound e**R/R**n is minimal at R = n; too small R = 1e-3 returns -3.8e20 for the tenth derivative and R = 50 returns 6.1e9 (cancellation): choose R by minimizing max abs f/R**n on the circle` |
| 2954 | `44166af2` | `Row` | `Real integrals by closing contours numerically` | `for int over R of a meromorphic function decaying faster than 1/abs(z) close in the half plane and sum 2*pi*i*Res; numerically: integrate on a large semicircle only if the decay is not enough, and compute residues by small-circle trapezoid (the same Cauchy formula with N = 16)` |
| 2955 | `00e0ab26` | `Row` | `Inverse Laplace transforms` | `Talbot, Weeks and de Hoog contour methods are numerical Bromwich integrals (see the Laplace transform catalog), accurate to 10-12 digits with 20-40 evaluations when the transform is analytic off the negative real axis` |
| | | | **Curves, surfaces and manifolds** | |
| 2956 | `7a548fba` | `Row` | `Closed analytic curves` | `parametrize periodically and use the trapezoid rule in the parameter: arc length of the ellipse a = 2, b = 1 (9.688448220547675) with errors 8.8e-3, 3.6e-5, 1.9e-9, 0 for n = 8, 16, 32, 64; Gauss on a non-periodic parametrization loses the geometric rate` |
| 2957 | `c919ff75` | `Row` | `Surface of revolution and parametric surfaces` | `area = int int sqrt(E*G - F**2) du dv with E, F, G the first fundamental form: sphere: Gauss-Legendre in the polar angle times trapezoid in azimuth is exact (4*pi to 1e-15 with 6 x 12 points); the apparent pole singularity sin(theta) is a smooth factor in theta` |
| 2958 | `b93e9e72` | `Row` | `Polyhedral approximation of area` | `the inscribed triangulation of the unit sphere (n latitude x 2n longitude bands) has relative area deficit 3.18e-2, 8.0e-3, 2.0e-3 for n = 8, 16, 32: O(h**2) from below (ratio 4 per doubling); one Richardson step (4*A_2n - A_n)/3 gives deficits 7.9e-5 and 5.2e-6 (order 4)` |
| 2959 | `5027c644` | `Row` | `Sampling uniform on a manifold` | `S**(d-1): normalized Gaussian vector; ball: direction times r = U**(1/d); surfaces by rejection with the area density or by the parametrization with a density correction sqrt(E*G - F**2): Monte Carlo error O(N**-1/2) independent of the embedding dimension` |
| 2960 | `3b4c09c6` | `Row` | `Implicit surfaces and level sets` | `delta-function smoothing int f*delta_eps(phi)*abs(grad phi) dx with width eps proportional to h is first-order accurate; a cut-cell or marching-simplex surface reconstruction gives O(h**2); an exact parametrization is preferred when available` |
| 2961 | `ef772b07` | `Row` | `Stokes and divergence as certificates` | `verify a computed flux by the divergence theorem: int_V div F dV against oint F.n dS computed with independent quadratures on the volume and surface: agreement to 1e-10 is a strong check of both discretizations` |
| | | | **Integral equations (evaluation level)** | |
| 2962 | `1825dbf6` | `Row` | `Nystrom method` | `replace int k(x, y)*u(y) dy by sum w_j*k(x, x_j)*u(x_j) and solve the linear system (I - lambda*K_w)*u = f at the nodes; error equals the quadrature error for k*u; rank-1 kernel k = x*y on [0, 1] with u = 1 + int k*u: 2, 3, 5-point Gauss reproduce u = 1 + 3*x/4 to 4e-16` |
| 2963 | `9479cbf4` | `Row` | `Kernel with a kink` | `k = min(x, y) (Brownian covariance): the top eigenvalue 4/pi**2 computed by Nystrom with symmetric weight scaling sqrt(w_i)*k*sqrt(w_j): errors 1.9e-3, 5.0e-4, 1.3e-4 for n = 8, 16, 32 (order 2, not the Gauss order): split the interval at the diagonal or use panel-wise Gauss (kink at the panel boundary)` |
| 2964 | `03e06755` | `Row` | `Fredholm determinant` | `det(I - lambda*K) ~ det(delta_ij - lambda*sqrt(w_i)*k(x_i, x_j)*sqrt(w_j)) with Gauss weights (Bornemann): analytic kernel exp(-(x - y)**2), lambda = 0.7: errors 1.7e-6, 4.4e-10, 4.3e-14, 5.6e-17 for n = 4, 6, 8, 10 (exponential); rank-1 xy: exact 2/3; kink kernel min(x, y), lambda = 1 (exact cos 1): 8.0e-4, 2.1e-4, 5.5e-5, 1.4e-5 for n = 8..64 (order 2)` |
| 2965 | `e063ea23` | `Row` | `Volterra equations of the second kind` | `trapezoid product rule u_i = (f_i + h*(u_0/2 + sum_(j=1..i-1) u_j))/(1 - h*k_(ii)/2): for u(x) = 1 + int_0^x u dt (exact e**x): errors 8.9e-4, 2.2e-4, 5.5e-5, 1.4e-5 for n = 16..128 (order 2); weakly singular Volterra kernels use convolution quadrature (previous chapter)` |
| 2966 | `7b5f65cc` | `Row` | `First kind and ill-posed equations` | `int k(x, y)*u(y) dy = f(x) is ill-posed (Picard criterion: coefficients of f must decay faster than the singular values of k): Tikhonov (K**T*K + alpha*I) u = K**T*f with alpha chosen by the discrepancy principle or the L-curve; truncated SVD; the condition number of the Nystrom matrix grows without bound with n` |
| 2967 | `740c268a` | `Row` | `Fast evaluation of the matrix-vector products` | `N x N Nystrom systems solved by GMRES need O(N**2) per iteration: use the fast multipole method, hierarchical matrices (H-matrix) or butterfly compression for oscillatory kernels to reach O(N log N)` |
| 2968 | `5246998f` | `Row` | `Collocation versus Galerkin` | `collocation: unknowns at nodes, matrix entries need one singular integral each; Galerkin: double integral per entry (more expensive, symmetric positive definite for symmetric kernels and giving optimal norm convergence)` |


#### P08.C13 Fallback Floating-Point Kernels for Quadrature - Summation, Stable Evaluation and Vectorized Loops (checked in pure Python)  (leaves 2969..2983, 15 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Summation of the weighted sample values** | |
| 2969 | `a0dea7a4` | `Row` | `Error bounds by method` | `naive recursive sum: abs error <= (n - 1)*u*sum abs(x_i); pairwise (cascade) sum: <= ceil(log2 n)*u*sum abs(x_i); Kahan: (2*u + O(n*u**2))*sum abs(x_i); Neumaier: <= u*abs(sum) + O(n**2*u**2)*sum abs(x_i) (u = 2**-53); doubled precision double-double: O(u**2)` |
| 2970 | `75d68065` | `Row` | `Neumaier step` | `t = s + x; if abs(s) >= abs(x): c += (s - t) + x else c += (x - t) + s; s = t; result s + c: handles the case where the new term exceeds the running sum (Kahan's original loses it); cost 4 extra flops per term, no extra memory` |
| 2971 | `186612d8` | `Row` | `Measured on mixed-scale data` | `1e5 values random sign, magnitudes 1e-8..1e8 (condition sum abs/abs sum = 2.6e2): naive error 4.8e-5, pairwise 1.2e-6, Neumaier 0.0 (exact to the last bit); 1e6 additions of 0.1: naive error 1.33e-6 (worst-case bound (n - 1)*u*sum = 1.1e-5), pairwise 0, Neumaier 0` |
| 2972 | `cd2fec76` | `Row` | `Which to use in a quadrature loop` | `pairwise (blocks of 8..64 then a binary tree) costs the same as naive and is vectorizable; Neumaier when the condition exceeds 1e4 (oscillatory integrals, tanh-sinh tails summed from 1e-300 upwards); sum the panel results in ascending magnitude or in a fixed tree so the result is reproducible across thread counts` |
| 2973 | `88916ac7` | `Row` | `Deterministic parallel reduction` | `fixed block size and fixed combination tree: the result is bitwise identical for any number of threads; atomic floating-point accumulation is not deterministic and breaks the stamp comparison between two runs` |
| | | | **Stable evaluation of integrands near their singular points** | |
| 2974 | `fbb33e76` | `Row` | `Cancellation near a removable point` | `(1 - cos x)/x**2 at x = 1e-8 evaluates to 0.0 in double precision; 2*sin(x/2)**2/x**2 gives 0.5; at x = 1e-5 the naive form has error 4.1e-8 against 4.2e-12 for the stable form: the endpoint nodes of double-exponential rules sit at 1e-300 so integrands must be written in cancellation-free forms` |
| 2975 | `287e721d` | `Row` | `expm1 and log1p forms` | `(e**x - 1)/x at 1e-8: 0.9999999939 against 1.0000000050 with expm1(x)/x; ln(1 + 1e-17) = 0.0 against 1e-17 with log1p: apply to integrands such as (x**a - 1)/ln x, ln(1 + x)/x, (1 - e**-x)/x` |
| 2976 | `6ff7fc19` | `Row` | `Complementary variable` | `pass 1 - x as a second argument computed from the transformation (see tanh-sinh): integrands with sqrt(1 - x), (1 - x)**a, ln(1 - x) near x = 1 lose all digits otherwise` |
| 2977 | `96561108` | `Row` | `Argument reduction for periodic integrands` | `evaluate sin, cos of (omega*x) after reducing omega*x mod 2*pi in extended precision (Cody-Waite) when omega*x > 1e5: the relative error of the argument omega*x*u becomes an absolute phase error omega*x*u in the integrand` |
| | | | **Fast evaluation of the interpolants used by integrators** | |
| 2978 | `4da68f1a` | `Row` | `Barycentric Lagrange` | `p(x) = sum w_k*f_k/(x - x_k) divided by sum w_k/(x - x_k) with weights (-1)**k (halved at the ends) at Chebyshev-Lobatto points: O(n) per evaluation, forward-stable (Higham): degree 200 interpolant of 1/(1 + 25*x**2) has maximum error 1.8e-15 on 7 test points; no Vandermonde system, no Runge instability at Chebyshev nodes` |
| 2979 | `6c624e4a` | `Row` | `Clenshaw recurrence for Chebyshev sums` | `b_k = 2*x*b_(k+1) - b_(k+2) + a_k, p = x*b_1 - b_2 + a_0 for sum a_j*T_j(x): 2 multiplications per coefficient, backward-stable; degree 59 sum agrees with the cosine form to 0.0; use the modified (Reinsch) recurrence near x = +-1 where the 2x factor makes the plain form lose digits` |
| 2980 | `8d97cb67` | `Row` | `Integral of a Chebyshev series` | `int_(-1)^1 sum a_j*T_j = sum_(j even) 2*a_j/(1 - j**2): for e**x with n = 16 the result has error 4.4e-16; integration of the series is a dot product with fixed weights (Clenshaw-Curtis in coefficient space), cost O(n) after the O(n log n) DCT` |
| 2981 | `b13d8c13` | `Row` | `Vectorization and batching` | `evaluate the integrand over a whole panel as one array call (SIMD width 4 for AVX2 doubles, 8 for AVX-512): 15 nodes of a K15 panel = 4 AVX2 vectors (padded to 16) or 2 AVX-512 vectors; nodes and weights are precomputed constant tables per rule (struct of arrays); the adaptive loop works on batches of 8-32 panels per iteration to amortize the vector call overhead` |
| 2982 | `99018477` | `Row` | `Table reuse across levels` | `tanh-sinh and Clenshaw-Curtis tables are nested by level: store only the new nodes of each level (about half of the 781 nodes of level 6 are new); Gauss-Legendre tables are keyed by n and computed once (Newton cost O(n**2) or Bogaert O(n))` |
| 2983 | `2b8e1f45` | `Row` | `Precision of the integrand` | `when the integrand is evaluated in single precision, the quadrature error floor is 6e-8 times sum abs(w_i*f_i): accumulate in double and use a single-precision rule only when the requested tolerance is above 1e-5` |


#### P08.C14 Fallback Counterexamples - Where Each Method Fails and the Stable Alternative (checked in pure Python)  (leaves 2984..3007, 24 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Polynomial interpolatory rules** | |
| 2984 | `4d73e455` | `Row` | `Newton-Cotes divergence (Runge)` | `closed Newton-Cotes with n intervals on int_(-1)^1 1/(1 + 25*x**2) dx = (2/5)*atan(5) = 0.5493603: errors -7.5e-2, -2.5e-1, 3.9e-1, 1.0, -5.9, 1.5e2, -4.9e3 for n = 4, 8, 10, 14, 20, 30, 40: divergence with oscillating sign, because the weights grow (sum abs(w) = 2.0, 2.9, 6.1, 40.7, 1088, 4.2e5, 2.2e8) and the interpolating polynomial diverges at the ends; fix: composite low order, Gauss, or Clenshaw-Curtis` |
| 2985 | `01c79803` | `Row` | `Gauss against composite Simpson on the same integrand` | `Gauss-Legendre with 8, 16, 32, 64, 128 points: 4.1e-2, 1.8e-3, 3.1e-6, 9.3e-12, 0 (geometric, rho = 1.2198); composite Simpson with 16, 32, 64, 128, 256 panels: 2.7e-3, 1.8e-5, 9.1e-9, 5.2e-10, 3.3e-11 (order 4 asymptotically, ratio 16 from 128 to 256 panels): Gauss reaches 9.3e-12 with 64 points where Simpson needs more than 256 panels` |
| 2986 | `f0a4e11d` | `Row` | `Gauss on an endpoint power singularity` | `f = x**a on [0, 1]: errors n**(-2*(a + 1)): a = -1/2: 1.0e-1, 5.3e-2, 2.7e-2, 1.3e-2 for n = 8..64 (order 1); a = 1/2: 1.7e-4 .. 3.8e-7 (order 2.9); a = 3/2: 1.9e-6 .. 7.4e-11 (order 4.9): the singular order is read off the slope, and the fix is Gauss-Jacobi or a power substitution` |
| 2987 | `e946e08c` | `Row` | `Gauss on a discontinuity` | `step at 0.1 on [-1, 1] (exact 0.9): errors 1.0e-1, 5.3e-2, 2.3e-2, 1.7e-2 for n = 10, 20, 40, 80 (order about 1, no monotone decay: depends on node position); kink abs(x - 0.1): 2.5e-3, 8.7e-4, 7.3e-6, 1.6e-4 (erratic): split at the discontinuity (located by the adaptive error estimate)` |
| 2988 | `1b317a67` | `Row` | `Termwise integration outside the radius of convergence` | `int_0^2 1/(1 + x**2) dx = atan 2 = 1.1071: termwise partial sums of sum (-1)**k*2**(2k+1)/(2k+1) are 2.0, -0.667, 5.733, -12.55, 44.34, -141.8 (radius of convergence 1 < 2): divergent; re-expand about the panel centre (x = 1: radius sqrt 2) or integrate numerically` |
| | | | **Extrapolation and series acceleration** | |
| 2989 | `7ef3a3c5` | `Row` | `Epsilon algorithm on a logarithmically convergent sequence` | `S_n = sum_(k<=n) 1/k**2 (limit pi**2/6, error ~1/n): the Wynn even columns for n = 1..16 give errors 6.1e-2 (raw), 3.2e-2, 2.3e-2, 1.8e-2, 1.6e-2, 1.4e-2, 1.4e-2, 1.3e-2: no acceleration (the sequence is not a sum of geometric terms); Levin u-transform with k = 2, 4, 6, 8, 10, 12 gives 6.0e-3, 2.0e-5, 3.2e-8, 3.1e-9, 5.0e-11, 7.9e-12: select the transform by the convergence type (geometric -> Wynn, logarithmic or algebraic -> Levin u or Richardson in 1/n)` |
| 2990 | `5368dda3` | `Row` | `Richardson with a wrong exponent` | `trapezoid on sqrt(x) with the h**2 assumption: error 4.5e-4 (against 1.1e-3 raw), improvement 2.5x instead of the 40x of the correct exponent 1.5: determine the exponents from the endpoint-exponent probe first` |
| 2991 | `29da7fc4` | `Row` | `Romberg on singular integrands` | `sqrt(x): 1.7e-5 after 9 rows (513 evaluations, order 1.5 only) against exp(x): 2.2e-16 after 6 rows (33 evaluations)` |
| | | | **Singular and oscillatory integrals** | |
| 2992 | `3aa18aa1` | `Row` | `Tanh-sinh with exponent below -0.98` | `int_0^1 x**-0.99 dx = 100: result 99.91 (error 9.0e-2) at every level because the cut mass 100*e**-7 is dropped; the cure is the substitution x = u**100 or adding the analytic tail` |
| 2993 | `57b942f8` | `Row` | `Tanh-sinh through an interior singularity` | `abs(x - 1/3)**-0.5 on [0, 1]: errors 2.6e-1, 1.8, 3.5e-1 (random with the node alignment); split gives 2.7e-15` |
| 2994 | `44e61f8f` | `Row` | `Levin at a stationary point` | `int_(-1)^1 e**(i*w*x**2) dx: 14-node Levin error 3.8e-1, 1.8e-1, 8.9e-2 at w = 20, 100, 400 (error decays only like w**-1/2 because the collocation of a singular ODE is wrong near x = 0); fix: split and use the stationary-phase term plus endpoint terms (errors 1.2e-3, 5.0e-5, 3.1e-6)` |
| 2995 | `2e3cf62a` | `Row` | `Gauss-Laguerre and Hermite on slowly decaying or non-smooth integrands` | `see the generalized-Gauss chapter: algebraic tails and kinks give O(n**-1) errors (6.1e-2 to 3.2e-3 for n = 5..80)` |
| 2996 | `f4874edb` | `Row` | `Fixed Gauss at high frequency` | `20 and 60 points on int_0^1 e**x*e**(i*w*x) dx at w = 1000: errors 2.1e-1 and 2.3e-1 (fewer than 2 points per cycle gives no information): the cost is O(w)` |
| | | | **Stochastic methods** | |
| 2997 | `b1f85ad8` | `Row` | `Infinite-variance integrand in plain MC` | `int_0^1 x**-0.75 dx = 4: the variance integral of x**-1.5 diverges; median absolute errors 4.3e-1, 3.5e-1, 1.1e-1 for N = 1e3, 1e4, 1e5 (not the N**-1/2 law: the central limit theorem fails); the substitution x = u**4 makes the integrand the constant 4 (zero variance): inspect the integrand's tail exponent before choosing MC` |
| 2998 | `119dff9a` | `Row` | `Unrandomized QMC error bars` | `a single unshifted lattice or Sobol set has no error estimate and its error is not typical: N = 1021 unshifted 7.3e-5 against 6.4e-7 averaged over random shifts: report the standard deviation over randomized replicates` |
| 2999 | `bb403239` | `Row` | `Plain MLMC when the payoff is discontinuous` | `for an indicator payoff with Euler coupling the level variance decays only like 2**(-l/2) (beta = 1/2 < gamma = 1): complexity eps**(-2.5) instead of eps**-2: smooth the payoff (conditional expectation) or use a multilevel method with adaptive refinement near the discontinuity` |
| 3000 | `24ec62bc` | `Row` | `Importance sampling with the wrong tail` | `proposal with lighter tails than the integrand gives infinite variance (weights p/q unbounded): check that p/q is bounded or use the defensive mixture` |
| | | | **Multidimensional** | |
| 3001 | `2e57e8b8` | `Row` | `Tensor product in high dimension` | `n**d points: 5 points per direction in d = 10 needs 9.8e6 evaluations; Genz-Malik with d = 10 needs 1245 points per region; Smolyak or QMC for d above 7` |
| 3002 | `ba637d4a` | `Row` | `Genz-Malik outside its range` | `the center weight is negative and the 2**d vertex nodes dominate for d above 7; the embedded error estimate is conservative (4x on the test above) and not a bound` |
| 3003 | `8d295887` | `Row` | `Duffy without the Jacobian` | `applying the collapsed coordinates but forgetting the Jacobian u (or the singularity exponent in Gauss-Jacobi) gives an integrand that is still singular and a rule converging at O(h) instead of exponentially (midpoint on the original triangle: 1.3e-2, 3.1e-3, 7.9e-4)` |
| | | | **Data and certification** | |
| 3004 | `83816e1d` | `Row` | `Negative-weight rules on noisy data` | `closed Newton-Cotes n = 20 has sum abs(w) = 1088 on 21 points (total weight 2): the largest weight is at least 52, so noise sigma on one sample becomes at least 52*sigma in the integral; use positive-weight rules` |
| 3005 | `bbf7506a` | `Row` | `Bayesian quadrature with a poor lengthscale` | `l = 0.03 on 12 nodes at spacing 1/12: error 1.5e-1 and the posterior mean falls to zero between nodes; l = 3: weights with sum abs(w) = 14: choose by marginal likelihood` |
| 3006 | `092d3a78` | `Row` | `Cauchy-integral derivative` | `N <= n nodes alias (n = 10, N = 8: 1.8e6 error); radius too small or too large amplifies roundoff by 1e20 or 1e10` |
| 3007 | `47f85cf6` | `Row` | `Floating-point agreement is not a proof` | `two agreeing quadratures can both be wrong when the integrand has a feature narrower than both samplings (adaptive Simpson returned 4.9e-12 for 1.77e-2; only a rigorous bound such as the Taylor-model or Gauss-derivative enclosure certifies)` |


#### P08.C15 Fallback Adaptive Monte Carlo Families, Pade-Borel Resummation of Integral Series and Multivariate Laplace Asymptotics (checked in pure Python)  (leaves 3008..3020, 13 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Adaptive Monte Carlo integrators (Cuba family)** | |
| 3008 | `b42d4a94` | `Row` | `VEGAS adaptive importance sampling` | `separable density g(x) = prod_k g_k(x_k) piecewise constant on nb bins per axis; per iteration accumulate d_i = sum (f*J)**2 per bin, smooth, compress with ((d_i/D - 1)/ln(d_i/D))**alpha (alpha = 1.5 damping) and redraw the bin edges to equalize the damped weights; combine iterations by inverse-variance weights discarding the first (warm-up); cost O(N*d) per iteration, memory O(d*nb)` |
| 3009 | `c603a375` | `Row` | `VEGAS measured` | `f = 100*exp(-100*((x - 0.3)**2 + (y - 0.6)**2))/pi on [0, 1]**2 (integral 1): plain MC with N = 1e5: 0.9996 with standard error 1.2e-2; VEGAS 50 bins, 6 iterations of N = 2e4: iteration standard errors 2.7e-2, 3.7e-3, 2.3e-3, 2.2e-3, 2.4e-3, 2.3e-3 and the combined result 1.002 +- 1.1e-3 (variance gain about 120 at equal evaluations)` |
| 3010 | `3fe39c7b` | `Row` | `Where VEGAS fails` | `non-separable structure (a ridge along a diagonal, or several well-separated peaks in distinct coordinate combinations): the product density cannot follow it and the variance stalls; use a multi-channel mapping, Suave (VEGAS in recursively subdivided regions with importance by the region's variance) or Divonne (stratification by partitioning, then cubature in regions)` |
| 3011 | `e9e14e6e` | `Row` | `Cuhre` | `deterministic: globally adaptive subdivision with degree-7/5 (d = 2), 9/7 (d = 3 or higher by Genz-Malik) embedded rules (see the Genz-Malik entry); preferred for smooth integrands with d <= 5` |
| 3012 | `03d0bfe6` | `Row` | `Choice among Cuba routines` | `Cuhre: smooth, d <= 5; Vegas: high dimension with a separable peak; Suave: mixed; Divonne: peaked or discontinuous with a known number of peaks; the error estimate of MC routines is a statistical one (report the chi-square per degree of freedom across iterations: above 2 means the estimate is unreliable)` |
| | | | **Pade and Borel resummation of divergent integral series** | |
| 3013 | `9d6b1be5` | `Row` | `Pade for a Stieltjes series` | `the divergent series e**w*E_1(w) ~ sum (-1)**k*k!/w**(k+1) is a Stieltjes series (moments of a positive measure): its diagonal Pade approximants [n/n] converge to the integral for every w > 0: at w = 1 (best truncation error of the asymptotic series 4.0e-1) the [n/n] approximants of sum (-1)**k*k!*t**k give errors 1.9e-2, 2.5e-3, 4.7e-4, 1.1e-4, 3.2e-5, 9.9e-6 for n = 2, 4, 6, 8, 10, 12 (exact e*E_1(1) = 0.5963473623)` |
| 3014 | `b2468616` | `Row` | `Borel-Laplace summation of factorial series` | `for a_k ~ k! write B(s) = sum a_k*s**k/k! (convergent near s = 0), then f = int_0^inf e**-s*B(s*t) ds: for sum (-1)**k*k!*t**k, B(s) = 1/(1 + s) and f(t) = int_0^inf e**-s/(1 + s*t) ds reproduces the function exactly; singularities of B on the positive real axis (renormalon-type) make the sum ambiguous by an imaginary part exp(-1/t)` |
| 3015 | `589653e5` | `Row` | `Borel-Pade and conformal Borel maps` | `continue B(s) beyond its radius of convergence by Pade (or by a conformal map of the cut plane) before the Laplace integral: needed when B has a finite radius and the series is long (tens of terms); numerical stability needs extended precision for the Pade solve (Hankel conditioning)` |
| 3016 | `18618f7c` | `Row` | `Optimal truncation and superasymptotics` | `truncate at the smallest term (index about the large parameter, term size e**-w*sqrt(2*pi/w)) and then resum the remainder by Berry's smoothing (error function in the term index) to reach exponentially small accuracy beyond all orders` |
| | | | **Multivariate Laplace and saddle-point integrals** | |
| 3017 | `4eb9dfd3` | `Row` | `Laplace formula in d dimensions` | `int e**(-w*h(x)) f(x) d**d x ~ (2*pi/w)**(d/2)*f(x_0)*e**(-w*h(x_0))/sqrt(det H(x_0)) for h with a unique nondegenerate interior minimum x_0 and Hessian H; relative correction O(1/w) with an explicit second term from the third and fourth derivatives of h and the second derivative of f` |
| 3018 | `99a98c47` | `Row` | `Degenerate and boundary maxima` | `quartic minimum h ~ x**4: factor Gamma(1/4)/(2*(w*c)**(1/4)) in place of the Gaussian; boundary minimum with h'(a) > 0 gives half the Gaussian factor and a different power of w; handle by the substitution that makes h linear (Watson lemma)` |
| 3019 | `89e4902f` | `Row` | `Adaptive Gauss-Hermite as the numerical Laplace method` | `center at the mode and scale by the Hessian (the entry in the generalized Gauss chapter): 20-point rule recovers the Gaussian to 1e-10 where the uncentered rule has 76% error; in d dimensions a tensor or sparse rule on the whitened variables (Hessian Cholesky)` |
| 3020 | `1e654c9a` | `Row` | `Integrals with several saddle points` | `sum contributions of every contributing saddle (those through which the steepest-descent path passes); Stokes phenomena switch contributions on and off across Stokes lines: after crossing a line a subdominant saddle can appear with a smoothly switched-on coefficient (erfc smoothing, Berry)` |


#### P08.C16 Fallback Integration as an ODE, Nested Sparse Counts, Spectral Antiderivatives and Stochastic Integrals (checked in pure Python)  (leaves 3021..3033, 13 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Quadrature through an embedded Runge-Kutta pair on y' = f(x)** | |
| 3021 | `84f5cfcb` | `Row` | `Dormand-Prince 5(4) as a quadrature rule` | `nodes c = (0, 1/5, 3/10, 4/5, 8/9, 1, 1), order-5 weights b = (35/384, 0, 500/1113, 125/192, -2187/6784, 11/84, 0) and embedded order-4 weights b_hat = (5179/57600, 0, 7571/16695, 393/640, -92097/339200, 187/2100, 1/40): verified exact rational arithmetic: b integrates x**0..x**4 exactly (degree 4, error 1.9e-4 at x**5), b_hat through x**3 (2.6e-4 at x**4); FSAL (c_7 = 1 and the seventh stage is the first of the next step) gives 6 evaluations per step; the sum of absolute weights is 1.645` |
| 3022 | `4aefaf53` | `Row` | `Step controller` | `accept if abs(q5 - q4) <= tol*h/(b - a); new step h*min(5, max(0.2, 0.9*(tol_h/err)**(1/5))); measured on f = e**x: tol 1e-6: 4 steps (24 evaluations) with true error 1.6e-8; tol 1e-10: 24 steps (156 evaluations), error 3.7e-13` |
| 3023 | `1a71e184` | `Row` | `Cost against Gauss-Kronrod` | `sqrt(x) on [0, 1]: tol 1e-10 needs 188 steps, 34 rejected, 1332 evaluations (error 1.4e-12) against 465 evaluations for adaptive G7-K15; sin(30x): 539 steps and 3360 evaluations (error 4e-14): a degree-4 rule per 6 evaluations is far less efficient than degree 22 per 15: use the RK pair only when the integral is one component of an ODE system (dense output, event location, shared stepping)` |
| 3024 | `203ebfb5` | `Row` | `Gauss collocation equivalence` | `the s-stage Gauss-Legendre implicit Runge-Kutta method applied to y' = f(x) reproduces the s-point Gauss rule (order 2s) and the Radau IIA and Lobatto IIIA families reproduce Radau and Lobatto quadrature: stage values give the antiderivative at the nodes at no extra cost` |
| 3025 | `c52df6cb` | `Row` | `Integrals depending on a parameter as ODE systems` | `append the integral to the state: y' = f(x, p), s' = df/dp (variational equations) to get the sensitivity of the integral by the same step sequence: cost 2x for one parameter (forward) or the adjoint for many (see the derivative-methods catalog)` |
| | | | **Nested sparse grids (Clenshaw-Curtis levels 2**l + 1 points)** | |
| 3026 | `bb69fb31` | `Row` | `Unique point counts (level 0..4)` | `d = 1: 1, 3, 5, 9, 17; d = 2: 1, 5, 13, 29, 65; d = 3: 1, 7, 25, 69, 177; d = 4: 1, 9, 41, 137, 401 (verified by set union of the nested Smolyak index set); the full tensor grid at level 4 has 289, 4913, 83521 points for d = 2, 3, 4: sparse is 4.4x, 28x, 208x smaller` |
| 3027 | `62e309da` | `Row` | `Genz-Keister nested Gauss-Hermite` | `nested extension of the Hermite rule with 1, 3, 9, 19, 35 points for degrees of exactness 1, 5, 15, 29, 51 (textbook table values): the standard ingredient of sparse grids on R**d with the Gaussian weight` |
| 3028 | `8d1ac9c5` | `Row` | `Gauss-Patterson in sparse grids` | `nested 1, 3, 7, 15, 31, 63 points with degrees 1, 5, 11, 23, 47, 95 (about 1.5 times the number of points against 2 for Gauss): fewer distinct points than Clenshaw-Curtis levels at equal degree, check the sign of the weights of the member used when positivity is needed` |
| | | | **Spectral antiderivative and cumulative integrals** | |
| 3029 | `735d1cc0` | `Row` | `Chebyshev antiderivative coefficient recurrence` | `from f = sum a_j*T_j: int f dx = sum b_j*T_j with b_j = (a_(j-1) - a_(j+1))/(2*j) for j >= 2, b_1 = a_0 - a_2/2, and b_0 fixed so that the antiderivative vanishes at -1; for e**x with n = 16 the cumulative integral has maximum error 1.7e-16 over the interval (cost O(n log n)); the cumulative trapezoid is only O(h**2)` |
| 3030 | `a051abaa` | `Row` | `Chebfun-style splitting` | `non-smooth f is split at detected breakpoints and each piece resolved by its own Chebyshev expansion (degree from the plateau test); the integral is the sum of the piecewise weighted coefficient sums` |
| | | | **Stochastic integrals (evaluation level)** | |
| 3031 | `758ada6d` | `Row` | `Ito versus Stratonovich Riemann sums` | `int_0^1 W dW: left-point sums (Ito) equal (W_1**2 - 1)/2 + error with rms 1.81e-1, 9.0e-2, 4.3e-2, 2.3e-2 for N = 16, 64, 256, 1024 (predicted sqrt(h/2) = 1.77e-1, 8.8e-2, 4.4e-2, 2.2e-2: half-order); the midpoint sums converge to the Stratonovich value W_1**2/2 to 1e-15 for every N (the difference is the quadratic variation correction (1 - sum dW**2)/2 removed exactly)` |
| 3032 | `5b4d212a` | `Row` | `Strong order of Euler and Milstein` | `geometric Brownian motion dX = 0.5*X dt + X dW over [0, 1], mean absolute error against the exact solution (4000 paths): Euler 3.3e-1, 2.3e-1, 1.7e-1, 1.2e-1, 7.8e-2 for N = 8, 16, 32, 64, 128 (order 1/2); Milstein 9.7e-2, 4.8e-2, 2.7e-2, 1.4e-2, 6.7e-3 (order 1): the iterated integral int W dW supplies the missing second-order term 0.5*sigma*sigma'*(dW**2 - h)` |
| 3033 | `ae220386` | `Row` | `Multidimensional iterated integrals` | `Milstein in several driving noises needs the Levy areas int (W_i dW_j - W_j dW_i): not exactly computable from increments in d >= 2 unless the diffusion fields commute (commutative noise) or the areas are simulated (Gaines-Lyons, Wiktorsson); use the Euler or the derivative-free Platen scheme otherwise` |


# 17. REGENERATION

`integtree_build` (§14.1) regenerates the `.vit` from `integrals.md`. The embedded SHA-256 (§16.3) lets a loader detect that the catalog changed since this document was generated; when it does, rebuild and re-publish the tree through `IntegralTreeCow` (§10.3) instead of editing leaves by hand.
